#!/usr/bin/env bash
# Start the remote relay once: local HTTP server + one cloudflared quick tunnel.
# Usage: bash relay.sh <slug>
# Serves /tmp/<slug>/remote/scripts/*.sh, stores reports in /tmp/<slug>/remote/reports/.
set -uo pipefail

SLUG="${1:?usage: relay.sh <slug>}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE="/tmp/$SLUG/remote"
PORT="${PORT:-$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1])')}"
TOKEN="${TOKEN:-$(python3 -c 'import secrets;print(secrets.token_urlsafe(12))')}"

[ -e "/tmp/$SLUG" ] && [ ! -O "/tmp/$SLUG" ] && { echo "/tmp/$SLUG not owned by $USER"; exit 1; }
mkdir -p "$BASE/scripts" "$BASE/reports" && chmod 700 "/tmp/$SLUG" "$BASE"
command -v cloudflared >/dev/null || { echo "cloudflared not found"; exit 1; }

cleanup() {
  kill "${RELAY_PID:-}" "${TUNNEL_PID:-}" 2>/dev/null
  rm -f "$BASE/url"
  command -v notify-send >/dev/null && notify-send "$SLUG relay" "stopped"
}
trap cleanup EXIT INT TERM

python3 "$HERE/relay.py" "$BASE" "$PORT" "$TOKEN" &
RELAY_PID=$!

cloudflared tunnel --no-autoupdate --url "http://127.0.0.1:$PORT" >"$BASE/tunnel.log" 2>&1 &
TUNNEL_PID=$!

URL=""
for _ in $(seq 1 60); do
  URL=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$BASE/tunnel.log" | head -n1)
  [ -n "$URL" ] && break
  sleep 1
done
[ -z "$URL" ] && { echo "no tunnel URL; see $BASE/tunnel.log"; exit 1; }

echo "$URL/$TOKEN" > "$BASE/url"
if [ -s "/tmp/$SLUG/key" ]; then
if [ -t 1 ]; then B=$'\e[1m' L=$'\e[36m' X=$'\e[32m' W=$'\e[1;31m' D=$'\e[2m' N=$'\e[0m'; else B= L= X= W= D= N=; fi
cat <<EOF

${B}Relay up (ENCRYPTED mode)${N}  ${D}sealed: $BASE/scripts   reports: $BASE/reports${N}

${B}1. Here${N}, in another terminal (${W}never send the key through the tunnel${N}):
  ${L}cat /tmp/$SLUG/key${N}

${B}2. On the remote${N}, typed by hand (VNC / SSH), once:
  ${X}R=$URL/$TOKEN${N}
  ${X}read -rs K${N}        ${D}# type the key, Enter (nothing is echoed)${N}
  ${X}f=\$(mktemp); curl -fsS \$R/s/rrun | gpg --batch -q --pinentry-mode loopback --passphrase-file <(printf %s "\$K") -d >\$f && . \$f; rm -f \$f${N}
  ${D}# loads rrun, sealed with the key: a tampered copy fails to decrypt and is not loaded${N}

${B}3. Then per script${N} ${D}(list sealed now; later scripts: type ${N}${X}rrun${N}${D} alone)${N}:
$(for f in /tmp/$SLUG/plain/*.sh; do
  [ -e "$f" ] || continue
  n=$(basename "$f" .sh)
  d=$(sed -n '2s/^# *\('"$n"': *\)\{0,1\}//p' "$f")
  printf '  %s%-24s%s %s# %s%s\n' "$X" "rrun $n" "$N" "$D" "$d" "$N"
  grep -q 'MODE" = fix' "$f" && printf '  %s%-24s%s %s# MODE=fix: mutates%s\n' "$W" "rrun $n fix" "$N" "$D" "$N"
done)

${W}Do NOT use \$R/run/<name> in this mode.${N} Ctrl-C here stops the relay.
EOF
else
cat <<EOF

Relay up. Scripts: $BASE/scripts   Reports: $BASE/reports

On the remote, once:
  R=$URL/$TOKEN

Then per script (only the name changes):
  curl -fsSL \$R/run/<name> | bash

List available scripts:
  curl -fsSL \$R/

Ctrl-C here stops the relay.
EOF
fi

wait "$RELAY_PID"
