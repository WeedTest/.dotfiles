---
name: diagnose
description: >-
  Write a self-contained diagnostic (or gated fix) bash script to /tmp that the user runs in their own terminal — for anything needing sudo, a real TTY, or a reboot in between. Tees every step live to their terminal, notifies the desktop on completion, and archives per-step logs plus exit codes to a timestamped folder Claude reads back afterward. Remote mode: one cloudflared relay serves every script to a remote box (`curl $R/run/<name> | bash`) and collects each output with the script that produced it. Encrypted remote mode (seal.sh / rrun / open.sh): the tunnel only carries gpg blobs, and a script changed in transit refuses to run.
argument-hint: "[slug] [problem description]"
disable-model-invocation: true
allowed-tools: Write, Read, Bash(chmod:*), Bash(ls:*)
---

# Diagnostic Script Writer

For tasks needing commands Claude cannot run in-session, where the user
still wants Claude to see the results — without pasting output back by hand.

## Write scope

Claude writes exactly two paths and nothing else:
- `/tmp/<slug>.sh`
- `/tmp/<slug>/` (created by the script, not by Claude)

The script itself writes only under `$OUT`, except for mutations that are
the explicit point of a `MODE=fix` run.

## Naming

Short task slug: `dmar-diag`, `network-diag`, `disk-diag`.

## Script shape

```bash
#!/usr/bin/env bash
set -uo pipefail

MODE="${MODE:-diag}"                      # diag (default) | fix
BASE=/tmp/<slug>
OUT="$BASE/$(date +%Y%m%d-%H%M%S)"

# Colors (auto-disabled if not a tty or NO_COLOR is set)
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_BLUE=$'\033[34m'
  C_MAGENTA=$'\033[35m'
  C_CYAN=$'\033[36m'
else
  C_RESET='' C_BOLD='' C_DIM='' C_RED='' C_GREEN='' C_YELLOW='' C_BLUE='' C_MAGENTA='' C_CYAN=''
fi

notify_user() {
  local exit_code=$?
  local title="<slug> ($MODE)"
  local msg="Run finished with exit code $exit_code. Logs: $OUT"

  if command -v notify-send >/dev/null 2>&1; then
    notify-send "$title" "$msg"
    return
  fi

  if command -v osascript >/dev/null 2>&1; then
    osascript -e "display notification \"$msg\" with title \"$title\""
    return
  fi
}
trap notify_user EXIT

# refuse a pre-existing dir we don't own (sticky /tmp hazard)
[ -e "$BASE" ] && [ ! -O "$BASE" ] && { echo "${C_RED}${C_BOLD}[ERROR]${C_RESET} $BASE not owned by $USER" >&2; exit 1; }
mkdir -p "$OUT" && chmod 700 "$BASE" "$OUT"
ln -sfn "$OUT" "$BASE/latest"

sudo -v || exit 1                         # one clean prompt, before any output

printf "${C_BLUE}${C_BOLD}=== [%s] Starting (%s) ===${C_RESET}\n" "<slug>" "$MODE" | tee -a "$OUT/run.log"

run_step() {                              # run_step <name> <cmd...>
  local name=$1; shift
  printf "\n${C_CYAN}${C_BOLD}--- [%s] ---${C_RESET} ${C_DIM}%s${C_RESET}\n" "$name" "$*" | tee -a "$OUT/run.log"
  "$@" 2>&1 | tee "$OUT/$name.log"
  local code=${PIPESTATUS[0]}
  printf '%s\t%s\n' "$name" "$code" >> "$OUT/status.tsv"
  if [ "$code" -eq 0 ]; then
    printf "${C_GREEN}${C_BOLD}  ✓ [%s] OK${C_RESET}\n" "$name" | tee -a "$OUT/run.log"
  else
    printf "${C_RED}${C_BOLD}  ✗ [%s] FAILED (exit %s)${C_RESET}\n" "$name" "$code" | tee -a "$OUT/run.log"
  fi
}

run_step env sh -c 'date; hostname; uname -a; cat /etc/os-release'
run_step <step> sudo <command>

if [ "$MODE" = fix ]; then
  printf "\n${C_YELLOW}${C_BOLD}⚠️  MUTATING: <list every change>${C_RESET}\n" | tee -a "$OUT/run.log"
  cp <file> "$OUT/x.before"
  run_step apply sudo <mutating command>
  cp <file> "$OUT/x.after"
  diff -u "$OUT/x.before" "$OUT/x.after" | tee "$OUT/x.diff"
fi

printf "\n${C_GREEN}${C_BOLD}✔ Complete. Logs saved to: %s${C_RESET}\n" "$OUT" | tee -a "$OUT/run.log"
```

Rules:
- Every command goes through `run_step` — live output via `tee`, plus a
  recorded exit code. Never bare `> file` for output the user needs now.
- `${PIPESTATUS[0]}` is mandatory: with `tee` in the pipe, `$?` is tee's.
- Timestamped run dir + `latest` symlink. Never truncate a previous run.
- Colorful output: Use ANSI color variables (respecting TTY and `NO_COLOR`) to distinguish step starts (cyan/blue), success (`✓ [OK]` in green), failure (`✗ [FAIL]` in bold red), mutations (`⚠️ MUTATING` in yellow), and log paths.
- Default `MODE=diag` is strictly read-only. All mutation lives behind
  `MODE=fix` and prints its full manifest before executing.
- Idempotent and re-runnable.
- Never log secrets: no bare `env`, no `.env`, no private keys, no
  `journalctl` greps likely to surface tokens. Redact at the source.
- OS Notification on exit: Always include a `trap notify_user EXIT` function
  using early returns (`notify-send` for Linux, `osascript` for macOS) to notify
  the user when the script finishes, whether it succeeds or fails.

## Handoff

The user runs it in their own terminal:

```
bash /tmp/<slug>.sh
```

`bash <path>`, not `./<path>` — `/tmp` is `noexec` on hardened systems.

**Execution rule:** The LLM must **never** run or execute the script itself, even if `sudo` is not required, even if there are no privileged commands, or even if passwordless `sudo` is configured. The script must always be executed by the user in their own terminal.

## Read-back

In order, stopping as soon as the answer is clear:
1. `/tmp/<slug>/latest/status.tsv` — which steps failed
2. `/tmp/<slug>/latest/run.log` — step sequence
3. Only the individual step logs that are non-zero or directly relevant.
   `tail -n 200` anything large rather than reading it whole.

Comparing runs: diff `status.tsv` across two timestamped dirs first.

## Remote mode (one tunnel, many scripts)

Use this when the target machine is not the user's local one: a VPS reached
only through VNC or a web console, a box with no SSH yet. One relay runs
for the whole session. Claude adds or rewrites scripts on the local disk.
On the remote, only the script name in the URL changes. Every run posts its
output back, together with the exact script that produced it.

Pieces (in this skill's folder):
- `scripts/relay.sh <slug>` starts `relay.py` on 127.0.0.1 and one
  `cloudflared` quick tunnel, then prints `R=<url>/<token>`. It keeps
  running until Ctrl-C.
- `scripts/relay.py` serves `/tmp/<slug>/remote/scripts/<name>.sh` and reads
  it from disk on every request, so an edit takes effect without a restart.

Endpoints, all under the random token, so a guessed tunnel URL returns
nothing:

| Endpoint | Returns |
| --- | --- |
| `GET $R/` | the names of the available scripts |
| `GET $R/s/<name>` | the raw script |
| `GET $R/run/<name>` | a wrapper that fetches the script, runs it with `tee`, and POSTs a tar.gz of `script.sh` + `output.log` + `meta.txt` (rc, date, host, user, uname) |
| `POST $R/report` | stores the report and echoes its tail in the relay terminal |

Write scope in remote mode: `/tmp/<slug>/remote/scripts/<name>.sh` only.
The relay creates and owns everything else under `/tmp/<slug>/remote/`.

Handoff, once:

```
bash ~/.dotfiles/ai/skills/diagnose/scripts/relay.sh <slug>   # local terminal
R=https://<sub>.trycloudflare.com/<token>                    # remote shell
```

Then for each new or updated script, Claude only gives the name:

```
curl -fsSL $R/run/<name> | bash
```

Remote script rules:
- Same shape as above (`run_step`, `MODE`, PIPESTATUS), but `BASE` lives on
  the remote (`/tmp/<slug>`). The posted `output.log` is what Claude reads.
- Drop `sudo -v` and `notify-send` when the remote shell is already root and
  headless. The relay terminal already shows each report as it arrives.
- `MODE=fix` passes through: `curl -fsSL $R/run/<name> | MODE=fix bash`.
- Name scripts by intent and version them by name when the old output must
  stay comparable: `ssh-diag`, `ssh-fix`, `ssh-diag2`.
- The URL is a live channel into a root shell. Never serve secrets, and stop
  the relay when the session ends.

Read-back in remote mode:
1. `/tmp/<slug>/remote/reports/index.tsv`, one line per run:
   dir, name, rc, script sha, host.
2. `/tmp/<slug>/remote/reports/latest/output.log`, then `meta.txt`.
3. `script.sh` in the same dir. It is the exact version that ran, and
   its sha ties the output to the edit that produced it.
4. The relay URL, while the relay is up: `/tmp/<slug>/remote/url`.

## Encrypted remote mode (do not trust the tunnel)

Use it when the user does not trust Cloudflare, or when the scripts or their output
touch anything sensitive. In plain remote mode the tunnel sees every script and every
output. It could also rewrite a script before root runs it. In this mode the relay
only carries gpg symmetric blobs (AES256, with an integrity check): if a script was
changed in transit it fails to decrypt and does not run.

Pieces (in `scripts/`):
- `seal.sh <slug>` encrypts `/tmp/<slug>/plain/*.sh` into
  `/tmp/<slug>/remote/scripts/`. On its first run it creates the key
  `/tmp/<slug>/key` (0600).
- `open.sh <slug> [report-dir]` decrypts a report's `output.log` (the default is
  `latest`).
- `rrun.sh` holds the `rrun` function. `seal.sh` seals it too, so the remote
  fetches it as `$R/s/rrun` and only loads it if it decrypts.

Write scope: Claude writes plaintext only to `/tmp/<slug>/plain/<name>.sh`,
then runs `bash scripts/seal.sh <slug>`. Never write plaintext into
`remote/scripts/`.

Handoff, once:
1. Local: `bash ~/.dotfiles/ai/skills/diagnose/scripts/relay.sh <slug>`.
2. The user reads the key in their own terminal (`cat /tmp/<slug>/key`). Never
   print it in the conversation, never send it through the tunnel.
3. Remote, typed by hand through VNC or SSH: `R=<url>`, `read -rs K`, then the
   bootstrap line that `relay.sh` prints (curl `$R/s/rrun`, decrypt with `K`,
   source only on success). The banner is colored: cyan runs locally, green
   runs on the remote.

Then for each script: `rrun <name>` or `rrun <name> fix`. `rrun` alone lists the
scripts the relay serves. The banner lists each one with its description, taken from
line 2 of the plain script (`# <name>: <what it does>`), and adds a red `fix` line
when the script has a `MODE" = fix` branch.

Rules:
- Do not use `$R/run/<name>` in this mode. That wrapper arrives in clear, and
  the tunnel could rewrite it to steal `K`.
- `rrun` sets `MODE` itself, from its second argument.
- The posted report holds `output.log` (encrypted) and `meta.txt`
  (`name`, `rc`, `enc=1`, in clear). There is no `script.sh`: the sealed
  copy in `remote/scripts/` is the version that ran.
- The remote needs `gpg` (it is in the base system on Debian and Ubuntu) and bash.

Read-back: `index.tsv` (rc), then `bash scripts/open.sh <slug>`.

## Cleanup

Scratch artifacts. `rm -rf /tmp/<slug>*` once resolved (the relay removes
its `url` file on exit).
