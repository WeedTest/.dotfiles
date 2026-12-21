# rrun: sealed by seal.sh and served as $R/s/rrun. The remote loads it with the
# bootstrap line printed by relay.sh; a tampered copy fails to decrypt and is not loaded.
# It decrypts a sealed script (refuses to run it if tampered), runs it, and posts the
# output encrypted. Needs: R (relay URL) and K (key, typed with `read -rs K`).
# Usage on the remote: rrun <name> [diag|fix]   (no name: list the scripts)
rrun() {
  [ -n "${1:-}" ] || { curl -fsS "$R/" | grep -vx rrun; return; }
  local t rc; t=$(mktemp -d) || return 1
  if ! curl -fsS "$R/s/$1" | gpg --batch -q --pinentry-mode loopback --passphrase-file <(printf %s "$K") -d > "$t/s.sh"; then
    printf '\e[1;31mDECRYPT REFUSED: %s not run\e[0m\n' "$1"; rm -rf "$t"; return 1
  fi
  MODE="${2:-diag}" bash "$t/s.sh" 2>&1 | tee "$t/o.log"; rc=${PIPESTATUS[0]}
  gpg --batch -q --pinentry-mode loopback --passphrase-file <(printf %s "$K") --symmetric --cipher-algo AES256 -o "$t/output.log" "$t/o.log"
  printf 'name=%s\nrc=%s\nenc=1\n' "$1" "$rc" > "$t/meta.txt"
  tar czf - -C "$t" output.log meta.txt | curl -fsS -X POST --data-binary @- "$R/report"
  printf '\e[1;%sm=== %s rc=%s (report sent encrypted) ===\e[0m\n' "$([ "$rc" = 0 ] && echo 32 || echo 33)" "$1" "$rc"
  rm -rf "$t"
}
