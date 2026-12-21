#!/usr/bin/env python3
"""Relay for remote diagnostics: serve scripts, collect reports.

Usage: relay.py <base-dir> <port> <token>

  GET  /<token>/            list of servable scripts
  GET  /<token>/s/<name>    raw script  <base>/scripts/<name>.sh
  GET  /<token>/run/<name>  wrapper: fetch script, run it, tee output, POST back
  POST /<token>/report      tar.gz {script.sh, output.log, meta.txt}

Reports land in <base>/reports/<ts>-<name>/ with a `latest` symlink and one
line per run appended to <base>/reports/index.tsv.
Scripts are read from disk on every request: edit them, no restart.
"""
import hashlib
import http.server
import io
import os
import re
import sys
import tarfile
import time
import urllib.parse

BASE, PORT, TOKEN = sys.argv[1], int(sys.argv[2]), sys.argv[3]
SCRIPTS = os.path.join(BASE, "scripts")
REPORTS = os.path.join(BASE, "reports")
NAME = re.compile(r"^[A-Za-z0-9._-]{1,64}$")
ALLOWED = {"script.sh", "output.log", "meta.txt"}
MAX_BODY = 8 * 1024 * 1024

WRAPPER = r"""#!/usr/bin/env bash
# relay wrapper for {name}: everything inside main() so bash parses it whole
main() {
  set -uo pipefail
  local R='{origin}' N='{name}' tmp rc
  tmp=$(mktemp -d) || exit 1
  curl -fsSL "$R/s/$N" -o "$tmp/script.sh" || { echo "fetch failed: $N"; return 1; }
  echo "=== $N ($(sha256sum "$tmp/script.sh" | cut -c1-12)) on $(hostname) ==="
  if [ -r /dev/tty ]; then
    bash "$tmp/script.sh" </dev/tty 2>&1 | tee "$tmp/output.log"; rc=${PIPESTATUS[0]}
  else
    bash "$tmp/script.sh" </dev/null 2>&1 | tee "$tmp/output.log"; rc=${PIPESTATUS[0]}
  fi
  {
    echo "name=$N"
    echo "rc=$rc"
    echo "date=$(date -Is)"
    echo "host=$(hostname)"
    echo "user=$(id -un)"
    echo "uname=$(uname -a)"
    echo "cwd=$PWD"
  } > "$tmp/meta.txt"
  if tar czf - -C "$tmp" script.sh output.log meta.txt \
      | curl -fsS -X POST --data-binary @- "$R/report"; then
    rm -rf "$tmp"
  else
    echo "report upload failed; kept in $tmp"
  fi
  echo "=== $N exit $rc ==="
}
main "$@"
"""


class Handler(http.server.BaseHTTPRequestHandler):
    def _send(self, code, body, ctype="text/plain; charset=utf-8"):
        data = body.encode() if isinstance(body, str) else body
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def _route(self):
        parts = urllib.parse.urlparse(self.path).path.strip("/").split("/")
        if not parts or parts[0] != TOKEN:
            return None
        return parts[1:]

    def _origin(self):
        host = self.headers.get("X-Forwarded-Host") or self.headers.get("Host")
        proto = self.headers.get("X-Forwarded-Proto") or (
            "https" if "trycloudflare.com" in (host or "") else "http")
        return f"{proto}://{host}/{TOKEN}"

    def do_GET(self):
        route = self._route()
        if route is None:
            return self._send(404, "not found\n")
        if route in ([], [""]):
            names = sorted(f[:-3] for f in os.listdir(SCRIPTS) if f.endswith(".sh"))
            return self._send(200, "".join(f"{n}\n" for n in names))
        if len(route) == 2 and route[0] in ("s", "run") and NAME.match(route[1]):
            path = os.path.join(SCRIPTS, route[1] + ".sh")
            if not os.path.isfile(path):
                return self._send(404, f"echo 'no script: {route[1]}'; exit 1\n")
            if route[0] == "s":
                with open(path, "rb") as fh:
                    return self._send(200, fh.read())
            body = WRAPPER.replace("{origin}", self._origin()).replace("{name}", route[1])
            return self._send(200, body)
        return self._send(404, "not found\n")

    def do_POST(self):
        route = self._route()
        if route != ["report"]:
            return self._send(404, "not found\n")
        length = int(self.headers.get("Content-Length") or 0)
        if length <= 0 or length > MAX_BODY:
            return self._send(413, "bad size\n")
        files = {}
        try:
            with tarfile.open(fileobj=io.BytesIO(self.rfile.read(length)), mode="r:gz") as tar:
                for m in tar.getmembers():
                    if m.isfile() and m.name in ALLOWED:
                        files[m.name] = tar.extractfile(m).read()
        except (tarfile.TarError, OSError) as err:
            return self._send(400, f"bad archive: {err}\n")
        meta = dict(
            line.split("=", 1) for line in files.get("meta.txt", b"").decode(errors="replace").splitlines()
            if "=" in line)
        name = meta.get("name", "unknown")
        name = name if NAME.match(name) else "unknown"
        out = os.path.join(REPORTS, f"{time.strftime('%Y%m%d-%H%M%S')}-{name}")
        os.makedirs(out, mode=0o700, exist_ok=True)
        for fname, data in files.items():
            with open(os.path.join(out, fname), "wb") as fh:
                fh.write(data)
        sha = hashlib.sha256(files.get("script.sh", b"")).hexdigest()[:12]
        tmp_link = os.path.join(REPORTS, ".latest")
        if os.path.lexists(tmp_link):
            os.remove(tmp_link)
        os.symlink(out, tmp_link)
        os.replace(tmp_link, os.path.join(REPORTS, "latest"))
        with open(os.path.join(REPORTS, "index.tsv"), "a") as fh:
            fh.write(f"{os.path.basename(out)}\t{name}\trc={meta.get('rc', '?')}\t"
                     f"sha={sha}\thost={meta.get('host', '?')}\n")
        print(f"\n### report {name} rc={meta.get('rc', '?')} sha={sha} -> {out}", flush=True)
        if meta.get("enc") == "1":
            print("(encrypted: bash open.sh <slug>)", flush=True)
        else:
            sys.stdout.write(files.get("output.log", b"").decode(errors="replace")[-4000:])
        sys.stdout.flush()
        return self._send(200, f"saved {os.path.basename(out)}\n")

    def log_message(self, fmt, *args):
        sys.stderr.write(f"[relay] {self.command} {self.path.replace(TOKEN, '<token>')} "
                         f"{args[1] if len(args) > 1 else ''}\n")


if __name__ == "__main__":
    os.makedirs(SCRIPTS, mode=0o700, exist_ok=True)
    os.makedirs(REPORTS, mode=0o700, exist_ok=True)
    http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
