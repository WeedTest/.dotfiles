#!/usr/bin/env bash
# Slice: browse — fzf folder navigator. Sourced by the entry script, and executed
# by fzf key bindings as a tiny callback CLI: list | header | toggle | decide | hint.

BROWSE_SELF="$(readlink -f -- "${BASH_SOURCE[0]}")"

browse_list() { # $1 = folder prefix ("" or "src/"); prints: path <TAB> display <TAB> kind
  local prefix="$1" covered=0 m
  local -A marked=()
  while IFS= read -r m; do
    if [[ -n "$m" ]]; then marked["$m"]=1; fi
  done < "$TRAWL_MARKS_FILE"
  if [[ -n "$prefix" ]]; then
    if [[ -n "${marked[$prefix]:-}" ]] || [[ -n "$(marks_ancestor "$prefix")" ]]; then
      covered=1
    fi
    printf '..\t\033[2m↑ ..\033[0m\tup\n'
  fi
  local type path name tick
  while IFS=$'\t' read -r type path name; do
    [[ -n "$path" ]] || continue
    if [[ -n "${marked[$path]:-}" ]]; then
      tick=$'\033[32m✓\033[0m'
    elif (( covered )); then
      tick=$'\033[2;32m✓\033[0m'
    else
      tick=' '
    fi
    if [[ "$type" == tree ]]; then
      printf '%s\t%s \033[36m▸\033[0m %s/\tdir\n' "$path" "$tick" "$name"
    else
      printf '%s\t%s \033[2m·\033[0m %s\tfile\n' "$path" "$tick" "$name"
    fi
  done < <(jq -r --arg p "$prefix" '
      [ .tree[]
        | select(.type == "tree" or (.type == "blob" and .mode != "120000"))
        | select(.path | startswith($p))
        | { type, path, name: .path[($p|length):] }
        | select(.name != "" and (.name | contains("/") | not)) ]
      | sort_by([(if .type == "tree" then 0 else 1 end), (.path | ascii_downcase)])
      | .[] | [.type, .path, .name] | @tsv' "$TRAWL_TREE_JSON")
}

browse_header() { # $1 = folder prefix; two-line header: status, then hint or keys
  local files
  files="$(marks_files | grep -c . || true)"
  printf ' %s @ %s   folder /%s   marked: %s path(s) = %s file(s)\n' \
    "$TRAWL_SLUG" "$TRAWL_REF" "$1" "$(marks_count)" "$files"
  if [[ -s "$TRAWL_HINT_FILE" ]]; then
    printf ' ! %s\n' "$(<"$TRAWL_HINT_FILE")"
  else
    printf ' Tab mark · Enter/→ open folder · ← up · Ctrl-D finish · Esc cancel · type to filter\n'
  fi
}

browse_decide() { # $1 = kind, $2 = enter | right; prints the fzf actions to run
  case "$1:$2" in
    file:enter) printf 'execute-silent(bash %q toggle {1})+transform-header(bash %q header)+reload(bash %q list)' "$BROWSE_SELF" "$BROWSE_SELF" "$BROWSE_SELF" ;;
    dir:*|up:*) printf 'accept' ;;
    *) printf 'execute-silent(bash %q hint)+transform-header(bash %q header)' "$BROWSE_SELF" "$BROWSE_SELF" ;;
  esac
}

browse_loop() {
  local prefix="" out rc kind path _display leaving tick_act enter_act right_act focus="" pos
  local -a lines=() pos_bind=()
  export TRAWL_BROWSE="$BROWSE_SELF"
  # shellcheck disable=SC2016 # $TRAWL_BROWSE must expand inside fzf callbacks, not here
  tick_act='execute-silent(bash "$TRAWL_BROWSE" toggle {1})+transform-header(bash "$TRAWL_BROWSE" header)+reload(bash "$TRAWL_BROWSE" list)'
  # shellcheck disable=SC2016
  enter_act='enter:transform(bash "$TRAWL_BROWSE" decide {3} enter)'
  # shellcheck disable=SC2016
  right_act='right:transform(bash "$TRAWL_BROWSE" decide {3} right)'
  while true; do
    pos=""
    if [[ -n "$focus" ]]; then
      pos="$(TRAWL_PREFIX="$prefix" browse_list "$prefix" | cut -f1 | grep -nxF -- "$focus" | cut -d: -f1 || true)"
    fi
    pos_bind=()
    if [[ -n "$pos" ]]; then pos_bind=(--bind "load:pos($pos)"); fi
    rc=0
    out="$(TRAWL_PREFIX="$prefix" fzf \
        --ansi --no-sort --layout=reverse --border=rounded \
        --delimiter=$'\t' --with-nth=2 --id-nth=1 --track \
        --pointer='❯' --prompt=" ${TRAWL_NAME}/$prefix ❯ " \
        --header="$(TRAWL_PREFIX="$prefix" browse_header "$prefix")" \
        --bind "ctrl-i:$tick_act" \
        --bind "btab:$tick_act" \
        --bind "$enter_act" \
        --bind "$right_act" "${pos_bind[@]}" \
        --bind 'left:print(up)+accept' \
        --bind 'ctrl-d:print(finish)+accept' \
        --bind 'alt-up:print(up)+accept' \
        < <(TRAWL_PREFIX="$prefix" browse_list "$prefix"))" || rc=$?

    mapfile -t lines <<<"$out"
    kind=""
    case "${lines[0]:-}" in
      finish)
        if [[ -z "$(marks_files)" ]]; then printf 'nothing marked yet — press Tab on a file or folder first\n' > "$TRAWL_HINT_FILE"; continue; fi
        return 0 ;;
      up)
        kind=up ;;
      '')
        if (( rc != 0 )); then
          print_message warning 'Cancelled — nothing downloaded.'
          return 1
        fi ;;
      *)
        IFS=$'\t' read -r path _display kind <<<"${lines[0]}" ;;
    esac

    case "$kind" in
      up)
        if [[ -z "$prefix" ]]; then
          printf 'already at the repository root\n' > "$TRAWL_HINT_FILE"
        else
          leaving="${prefix%/}"; prefix="$leaving"
          if [[ "$prefix" == */* ]]; then prefix="${prefix%/*}/"; else prefix=""; fi
          focus="$leaving"; : > "$TRAWL_HINT_FILE"
        fi ;;
      dir)
        prefix="$path/"; focus=""
        : > "$TRAWL_HINT_FILE" ;;
      '')
        print_message error 'Unexpected selection — nothing downloaded.'
        return 1 ;;
    esac
  done
}

trawl_browse() { browse_loop; }

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  set -euo pipefail
  # shellcheck source=/dev/null
  source "$(dirname -- "$BROWSE_SELF")/marks.sh"
  # shellcheck source=/dev/null
  source "$(dirname -- "$(dirname -- "$BROWSE_SELF")")/../bin/library:log.sh"
  case "${1:-}" in
    list)   browse_list "${TRAWL_PREFIX:-}" ;;
    header) browse_header "${TRAWL_PREFIX:-}" ;;
    toggle) marks_toggle "${2:-}" ;;
    decide) browse_decide "${2:-}" "${3:-}" ;;
    hint) printf 'use Tab or Enter to mark this file — the right arrow only opens folders\n' > "$TRAWL_HINT_FILE" ;;
    *) print_message error "browse.sh: unknown callback: ${1:-}"; exit 2 ;;
  esac
  exit 0
fi
