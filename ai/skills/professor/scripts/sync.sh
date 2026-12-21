#!/usr/bin/env bash
# Copy the decisions listed in keep.txt, and grain §3 (named by STK-010), into this plugin,
# so the plugin folder stands alone when it is shared.
set -euo pipefail

SRC="$HOME/.dotfiles/ai"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$HERE/shared/decisions"
KEEP="$HERE/keep.txt"

[[ -d "$SRC/decisions/systems" ]] || { echo "sync: $SRC/decisions not found. The bundle stays as it is." >&2; exit 1; }

rm -rf "$DEST"
mkdir -p "$DEST"
rows=()
while read -r id; do
  [[ -z "$id" || "$id" == \#* ]] && continue
  src="$(fd -t f "^$id-.*\.md$" "$SRC/decisions/systems" | head -n1)"
  [[ -n "$src" ]] || { echo "sync: $id not found in the base" >&2; exit 1; }
  rel="${src#"$SRC/decisions/systems/"}"
  mkdir -p "$DEST/$(dirname "$rel")"
  cp "$src" "$DEST/$rel"
  field() { rg -m1 "^$1 = \"(.*)\"" -r '$1' "$src"; }
  rows+=("| [$id]($rel) | $(field title) | $(field system) | $(field status) |")
  for need in $(rg -m1 '^requires = ' "$src" | rg -o '[A-Z]+-[0-9]{3}'); do
    rg -qx "$need" "$KEEP" || echo "sync: warning: $id requires $need, which is not in keep.txt" >&2
  done
done < "$KEEP"

# Grain §3 only: the part STK-010 adopts.
awk '/^## §3\./{on=1} /^## §4\./{on=0} on' "$SRC/skills/grain/shared/convention.md" \
  > "$HERE/shared/convention.md"

# Point the absolute links at the bundled copy.
while IFS= read -r file; do
  rel="$(realpath --relative-to="$(dirname "$file")" "$HERE/shared/convention.md")"
  sd -F '~/.dotfiles/ai/skills/grain/shared/convention.md' "$rel" "$file"
done < <(rg -l -F '~/.dotfiles/ai/skills/grain/shared/convention.md' "$DEST" || true)

{
  echo "# Decisions"
  echo
  echo "A chosen subset of a shared decision base, bundled with this plugin."
  echo "A decision is never edited; a change is a new decision that supersedes it."
  echo "Ids mentioned inside a decision but absent here are context only."
  echo
  echo "| Id | Decision | System | Status |"
  echo "|---|---|---|---|"
  printf '%s\n' "${rows[@]}"
} > "$DEST/README.md"

commit="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
printf 'commit = "%s"\ndate = %s\n' "$commit" "$(date +%F)" > "$DEST/SOURCE"

echo "sync: ${#rows[@]} decisions copied from $commit"
left="$(rg -l '\.dotfiles' "$HERE/shared" || true)"
[[ -z "$left" ]] || { echo "sync: machine paths left in:" >&2; echo "$left" >&2; exit 1; }
