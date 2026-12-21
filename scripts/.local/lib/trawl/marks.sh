#!/usr/bin/env bash
# Slice: marks — the selection set. One repo-relative path per line.
# A marked folder covers its whole subtree; marks inside a marked folder are not stored.

marks_count() {
  grep -c . "$TRAWL_MARKS_FILE" 2>/dev/null || true
}

marks_has() {
  grep -Fxq -- "$1" "$TRAWL_MARKS_FILE" 2>/dev/null
}

marks_ancestor() { # nearest marked ancestor folder of $1, or empty
  [[ -s "$TRAWL_MARKS_FILE" ]] || return 0
  jq -r -n --arg p "$1" --rawfile marks "$TRAWL_MARKS_FILE" '
    $marks | split("\n") | map(select(length > 0))
    | map(select(. as $m | $p | startswith($m + "/")))
    | sort_by(length) | last // empty'
}

marks_files() { # selected files (folders expanded, symlinks skipped), one per line
  [[ -s "$TRAWL_MARKS_FILE" ]] || return 0
  jq -r --rawfile marks "$TRAWL_MARKS_FILE" '
    ($marks | split("\n") | map(select(length > 0))) as $m
    | .tree[]
    | select(.type == "blob" and .mode != "120000")
    | select(.path as $p | any($m[]; . as $mark | $p == $mark or ($p | startswith($mark + "/"))))
    | .path' "$TRAWL_TREE_JSON" | LC_ALL=C sort
}

marks_toggle() { # $1 = repo-relative path; updates the marks file and the hint file
  local path="$1" type ancestor tmp="$TRAWL_MARKS_FILE.tmp"
  type="$(jq -r --arg p "$path" 'first(.tree[] | select(.path == $p) | .type) // empty' "$TRAWL_TREE_JSON")"
  if [[ -z "$type" ]]; then
    printf 'nothing to mark on this row\n' > "$TRAWL_HINT_FILE"
    return 0
  fi

  if marks_has "$path"; then
    { grep -Fxv -- "$path" "$TRAWL_MARKS_FILE" || true; } > "$tmp"
    mv -f -- "$tmp" "$TRAWL_MARKS_FILE"
    : > "$TRAWL_HINT_FILE"
    return 0
  fi

  ancestor="$(marks_ancestor "$path")"
  if [[ -n "$ancestor" ]]; then
    printf '%s/ is already marked as a folder — unmark that folder to change files inside it\n' "$ancestor" > "$TRAWL_HINT_FILE"
    return 0
  fi

  case "$type" in
    tree)
      { grep -Fv -- "$path/" "$TRAWL_MARKS_FILE" || true; } > "$tmp"
      printf '%s\n' "$path" >> "$tmp"
      LC_ALL=C sort -u -o "$tmp" "$tmp"
      mv -f -- "$tmp" "$TRAWL_MARKS_FILE"
      ;;
    blob)
      printf '%s\n' "$path" >> "$TRAWL_MARKS_FILE"
      ;;
    *)
      printf 'submodules cannot be downloaded — pick files or folders instead\n' > "$TRAWL_HINT_FILE"
      return 0
      ;;
  esac
  : > "$TRAWL_HINT_FILE"
}

marks_select_paths() { # $@ = repo-relative files/folders to mark directly (no browser)
  local raw path type mode
  local -a want=()
  for raw in "$@"; do
    path="${raw#./}"
    while [[ "$path" == /* ]]; do path="${path#/}"; done
    path="${path%/}"
    if [[ -z "$path" ]]; then
      print_message error 'Empty path in selection — pass a file or folder path inside the repository.'
      return 1
    fi
    want+=("$path")
  done
  for path in "${want[@]}"; do
    read -r type mode <<<"$(jq -r --arg p "$path" 'first(.tree[] | select(.path == $p) | "\(.type) \(.mode)") // empty' "$TRAWL_TREE_JSON")"
    if [[ -z "$type" ]]; then
      print_message error "No such path in $TRAWL_SLUG @ $TRAWL_REF: $path"
      return 1
    fi
    if [[ "$mode" == 120000 || "$type" == commit ]]; then
      print_message error "Not downloadable as a plain file: $path (symlink or submodule)"
      return 1
    fi
    if marks_has "$path"; then continue; fi
    if [[ -n "$(marks_ancestor "$path")" ]]; then continue; fi
    marks_toggle "$path"
  done
}
