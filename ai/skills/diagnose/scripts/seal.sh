#!/usr/bin/env bash
# Encrypt every /tmp/<slug>/plain/<name>.sh into /tmp/<slug>/remote/scripts/<name>.sh.
# Creates the key /tmp/<slug>/key (0600) on first run. Re-run after each script edit.
# Usage: bash seal.sh <slug>
set -euo pipefail
SLUG="${1:?usage: seal.sh <slug>}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
D="/tmp/$SLUG"
[ -e "$D" ] && [ ! -O "$D" ] && { echo "$D not owned by $USER"; exit 1; }
umask 077
mkdir -p "$D/plain" "$D/remote/scripts"
[ -s "$D/key" ] || { openssl rand -hex 16 > "$D/key"; echo "new key: cat $D/key (type it on the remote, never send it through the tunnel)"; }
shopt -s nullglob
# rrun.sh is sealed too: the remote fetches it with the bootstrap line (see relay.sh).
for f in "$D"/plain/*.sh "$HERE/rrun.sh"; do
  gpg --batch -q --yes --pinentry-mode loopback --passphrase-file "$D/key" \
      --symmetric --cipher-algo AES256 --armor -o "$D/remote/scripts/$(basename "$f")" "$f"
  echo "sealed $(basename "$f")"
done
