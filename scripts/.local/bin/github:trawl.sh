#!/usr/bin/env bash
# github:trawl.sh — deep-dive a GitHub repository folder by folder like yazi,
# mark files/folders with Tab, then download only those into <destination>/<repo>/.
# Usage: github:trawl.sh [options] <owner>/<repository>
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: github:trawl.sh [options] <owner>/<repository> [repository-path ...]

Browse a GitHub repository one folder at a time and download what you mark.
Give one or more repository paths (files or folders) to download them directly
without opening the browser. The destination is the root, like rsync:
files are written to <destination>/<path-inside-repository>

Options:
  -r, --reference <name>     branch, tag, or commit to browse (default: repository default branch)
  -d, --destination <path>   folder to write into directly (skips the destination prompt)
  -n, --dry-run              show the download plan without writing any files
  -p, --preview              show the download plan and ask before writing any files
  -h, --help                 show this help

Keys inside the browser:
  Tab         mark or unmark the highlighted file or folder (whole subtree)
  Enter       open the highlighted folder; on a file it marks/unmarks like Tab
  →           open the highlighted folder
  ←           move up to the parent folder (same as Enter on the "↑ .." row)
  ↑ (..)      go to the parent folder (the "↑ .." row, or Alt-↑)
  type        filter the current folder as you type
  Ctrl-D      finish marking, review, choose destination, download
  Esc         cancel without downloading

Notes:
  Marking a folder covers every downloadable file inside it. Submodules and
  symlinks are not shown because they cannot be downloaded as plain files.
  Repository paths are relative to the repository root, e.g. src/main.c or docs
  The destination is used as-is: repo weed/.dotfiles + -d ~/.dotfiles writes
  ~/.dotfiles/vim/.vimrc, not ~/.dotfiles/.dotfiles/vim/.vimrc
EOF
}

die() { print_message error "$*"; exit 2; }

SELF="$(readlink -f -- "${BASH_SOURCE[0]}")"
LIB_DIR="$(dirname -- "$(dirname -- "$SELF")")/lib/trawl"
LOG_LIB="$(dirname -- "$SELF")/library:log.sh"
[[ -f "$LOG_LIB" ]] || { printf 'github:trawl.sh: missing required library %s\n' "$LOG_LIB" >&2; exit 2; }
# shellcheck source=/dev/null
source "$LOG_LIB"

REPO="" REFERENCE="" DESTINATION="" DRY_RUN=0 PREVIEW=0
SELECTED=()
while (( $# )); do
  case "$1" in
    -r|--reference)
      (( $# >= 2 )) && [[ -n "$2" ]] || die "$1 needs a branch, tag, or commit"
      REFERENCE="$2"; shift 2 ;;
    --reference=*) REFERENCE="${1#*=}"; [[ -n "$REFERENCE" ]] || die "--reference needs a value"; shift ;;
    -d|--destination)
      (( $# >= 2 )) || die "$1 needs a folder path"
      DESTINATION="$2"; shift 2 ;;
    --destination=*) DESTINATION="${1#*=}"; shift ;;
    -n|--dry-run) DRY_RUN=1; shift ;;
    -p|--preview) PREVIEW=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; break ;;
    -*) die "unknown option '$1' (see --help)" ;;
    *)
      if [[ -z "$REPO" ]]; then REPO="$1"; else SELECTED+=("$1"); fi
      shift ;;
  esac
done
if [[ -z "$REPO" && $# -gt 0 ]]; then REPO="$1"; shift; fi
if (( $# > 0 )); then SELECTED+=("$@"); fi
[[ -n "$REPO" ]] || { usage >&2; exit 2; }
[[ "$REPO" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*/[A-Za-z0-9._-]+$ ]] \
  || die "expected <owner>/<repository> like junegunn/fzf (got '$REPO')"

for tool in fzf jq curl; do
  command -v "$tool" >/dev/null 2>&1 || die "missing required tool '$tool'"
done

for slice in source marks browse deliver; do
  [[ -f "$LIB_DIR/$slice.sh" ]] || die "missing slice '$LIB_DIR/$slice.sh' (keep scripts/.local/lib/trawl next to scripts/.local/bin)"
done

TRAWL_STATE="$(mktemp -d "${TMPDIR:-/tmp}/github-trawl.XXXXXX")"
export TRAWL_STATE
cleanup() { rm -rf -- "$TRAWL_STATE"; }
trap cleanup EXIT
export TRAWL_TREE_JSON="$TRAWL_STATE/tree.json"
export TRAWL_MARKS_FILE="$TRAWL_STATE/marks"
export TRAWL_HINT_FILE="$TRAWL_STATE/hint"
: > "$TRAWL_MARKS_FILE"
: > "$TRAWL_HINT_FILE"

for slice in source marks browse deliver; do
  # shellcheck source=/dev/null
  source "$LIB_DIR/$slice.sh"
done

trawl_load "$REPO" "$REFERENCE" || exit 1
if (( ${#SELECTED[@]} > 0 )); then
  marks_select_paths "${SELECTED[@]}" || exit 1
else
  trawl_browse || exit 1
fi
deliver_run "$DESTINATION" "$DRY_RUN" "$PREVIEW"
