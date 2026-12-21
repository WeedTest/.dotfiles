#!/usr/bin/env bash
# Slice: deliver — ask where to write, confirm conflicts, then download the
# selected files in parallel into <destination>/<repo-name>/<repo-relative-path>.

deliver_tilde() {
  case "$1" in
    "~") printf '%s\n' "$HOME" ;;
    \~/*) printf '%s/%s\n' "$HOME" "${1#\~/}" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

deliver_progress() { # $1 = finished, $2 = total
  if [[ -t 1 ]]; then
    printf '\r\033[K  downloading %d/%d file(s)' "$1" "$2"
  fi
  return 0
}

deliver_fetch() { # $1 index, $2 encoded path, $3 target, $4 result file, $5 error file
  local i="$1" enc="$2" target="$3" res="$4" err="$5" part="$TRAWL_STATE/part.$1"
  if curl -fsSL --retry 2 -o "$part" \
      "https://raw.githubusercontent.com/$TRAWL_SLUG/$TRAWL_COMMIT/$enc" 2>"$err" \
      && mv -f -- "$part" "$target"; then
    printf 'ok\n' > "$res"
  else
    rm -f -- "$part"
    printf 'fail\t%s\n' "$(head -c 200 "$err" 2>/dev/null | tr '\n' ' ')" > "$res"
  fi
  return 0
}

deliver_confirm() { # $1 = prompt; succeeds only on y/yes
  local reply=""
  read -r -p "$1" reply || return 1
  case "$reply" in
    [yY]|[yY][eE][sS]) return 0 ;;
    *) return 1 ;;
  esac
}

deliver_run() { # $1 = destination argument (empty = ask), $2 = dry run, $3 = preview (0|1)
  local dest_arg="${1:-}" dry="${2:-0}" preview="${3:-0}" dest="" root="" reply="" rel enc target res err
  local ok=0 i running=0 finished=0
  local -a files=() existing=() failed=()
  mapfile -t files < <(marks_files)
  local total="${#files[@]}"
  if (( total == 0 )); then
    print_message warning 'Nothing to download — no files are covered by the current marks.'
    return 1
  fi

  if [[ -n "$dest_arg" ]]; then
    dest="$(deliver_tilde "$dest_arg")"
  else
    if [[ ! -t 0 ]]; then
      print_message error 'No terminal to ask for a destination — pass --destination <path>.'
      return 1
    fi
    read -r -p "Destination folder [$PWD/$TRAWL_NAME]: " dest || return 1
    dest="$(deliver_tilde "${dest:-$PWD/$TRAWL_NAME}")"
  fi
  if [[ -e "$dest" && ! -d "$dest" ]]; then
    print_message error "Destination is not a folder: $dest"
    return 1
  fi
  root="$(realpath -m -- "$dest")"; if [[ "$root" != "/" ]]; then root="${root%/}"; fi

  print_message info "Source:      $TRAWL_SLUG @ $TRAWL_REF"
  print_message info "Selections:  $(marks_count) marked path(s) -> $total file(s)"
  print_message info "Target root: $root"

  if (( dry )); then
    printf 'Dry run — nothing will be written:\n'
    printf '  %s\n' "${files[@]/#/$root/}"
    return 0
  fi

  if (( preview )); then
    printf 'Preview — nothing written yet:\n'
    printf '  %s\n' "${files[@]/#/$root/}"
    if [[ ! -t 0 ]]; then
      print_message error 'Cannot ask for confirmation without a terminal — rerun without --preview, or use --dry-run.'
      return 1
    fi
    if ! deliver_confirm "Download these $total file(s)? [y/N] "; then
      print_message warning 'Cancelled — nothing written.'; return 1
    fi
  fi

  for rel in "${files[@]}"; do
    if [[ -e "$root/$rel" || -L "$root/$rel" ]]; then existing+=("$rel"); fi
  done
  if (( ${#existing[@]} > 0 )); then
    if [[ ! -t 0 ]]; then
      print_message error "${#existing[@]} file(s) already exist under $root — remove them or pick another destination."
      return 1
    fi
    if ! deliver_confirm "${#existing[@]} file(s) already exist in $root — overwrite? [y/N] "; then
      print_message warning 'Cancelled — nothing written.'; return 1
    fi
  fi

  mkdir -p -- "$root" || { print_message error "Cannot create $root"; return 1; }
  for rel in "${files[@]}"; do
    mkdir -p -- "$root/$(dirname -- "$rel")" || return 1
  done

  for i in "${!files[@]}"; do
    rel="${files[$i]}"
    enc="$(jq -rn --arg p "$rel" '$p | split("/") | map(@uri) | join("/")')"
    target="$root/$rel"
    res="$TRAWL_STATE/result.$i"
    err="$TRAWL_STATE/error.$i"
    deliver_fetch "$i" "$enc" "$target" "$res" "$err" &
    running=$((running + 1))
    if (( running >= 8 )); then
      wait -n || true
      running=$((running - 1))
      finished=$((finished + 1))
      deliver_progress "$finished" "$total"
    fi
  done
  while (( running > 0 )); do
    wait -n || true
    running=$((running - 1))
    finished=$((finished + 1))
    deliver_progress "$finished" "$total"
  done
  if [[ -t 1 ]]; then printf '\r\033[K'; fi

  for i in "${!files[@]}"; do
    res="$(cat -- "$TRAWL_STATE/result.$i" 2>/dev/null || printf 'fail\tno result')"
    if [[ "$res" == ok ]]; then
      ok=$((ok + 1))
    else
      failed+=("${files[$i]}: ${res#fail	}")
    fi
  done
  local level=success; (( ok == total )) || level=warning
  print_message "$level" "Downloaded $ok/$total file(s) into $root"
  if (( ${#failed[@]} > 0 )); then
    print_message error "Failed ${#failed[@]} file(s):"
    printf '  - %s\n' "${failed[@]}" >&2
    return 1
  fi
  return 0
}
