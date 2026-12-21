#!/usr/bin/env bash
# Build recap when a source is newer than the binary, then run it with the given arguments.
set -euo pipefail

src="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
bin="${XDG_CACHE_HOME:-$HOME/.cache}/recap/recap"

if [[ ! -x $bin ]] || [[ -n $(find "$src" -name '*.nim' -newer "$bin" -print -quit) ]]; then
  mkdir -p "$(dirname "$bin")"
  nim c -d:release --hints:off --warnings:off --verbosity:0 \
    --nimcache:"$(dirname "$bin")/nimcache" -o:"$bin" "$src/recap.nim" >&2
fi

exec "$bin" "$@"
