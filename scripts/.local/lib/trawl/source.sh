#!/usr/bin/env bash
# Slice: source — resolve <owner>/<repo>@<reference> and cache the full git tree as JSON.

source_fail() { # message; also shows the tail of the last API error
  print_message error "$1"
  if [[ -s "$TRAWL_STATE/api.err" ]]; then
    tail -n 3 "$TRAWL_STATE/api.err" | sed 's/^/  /' >&2
  fi
  return 1
}

source_api() { # GET GitHub API path $1 -> JSON on stdout (gh when available, else curl)
  local path="$1" body err="$TRAWL_STATE/api.err" token=""
  if command -v gh >/dev/null 2>&1; then
    if body="$(gh api "$path" 2>"$err")"; then
      printf '%s' "$body"
      return 0
    fi
  fi
  local -a headers=(-H 'Accept: application/vnd.github+json' -H 'User-Agent: github:trawl.sh')
  if [[ -n "${GITHUB_TOKEN:-}" ]]; then
    headers+=(-H "Authorization: Bearer $GITHUB_TOKEN")
  elif command -v gh >/dev/null 2>&1; then
    token="$(gh auth token 2>/dev/null || true)"
    if [[ -n "$token" ]]; then headers+=(-H "Authorization: Bearer $token"); fi
  fi
  if body="$(curl -fsSL "${headers[@]}" "https://api.github.com/$path" 2>"$err")"; then
    printf '%s' "$body"
    return 0
  fi
  return 1
}

trawl_load() { # $1 = owner/repo, $2 = reference (optional); exports TRAWL_* and writes TRAWL_TREE_JSON
  local slug="$1" ref="$2" meta enc commit tree_sha
  export TRAWL_SLUG="$slug" TRAWL_OWNER="${slug%%/*}" TRAWL_NAME="${slug#*/}"

  if [[ -z "$ref" ]]; then
    if ! meta="$(source_api "repos/$slug")"; then
      source_fail "could not read $slug — check the spelling, or run 'gh auth login' for private repositories"
      return 1
    fi
    ref="$(jq -r '.default_branch // empty' <<<"$meta")"
    if [[ -z "$ref" ]]; then
      source_fail "could not find the default branch of $slug"
      return 1
    fi
  fi

  enc="$(jq -rn --arg r "$ref" '$r | @uri')"
  if ! commit="$(source_api "repos/$slug/commits/$enc")"; then
    source_fail "could not read $slug at reference '$ref' — check the spelling, or run 'gh auth login' for private repositories"
    return 1
  fi
  tree_sha="$(jq -r '.commit.tree.sha // empty' <<<"$commit")"
  if [[ -z "$tree_sha" ]]; then
    source_fail "could not resolve $slug at reference '$ref' to a commit"
    return 1
  fi

  if ! source_api "repos/$slug/git/trees/$tree_sha?recursive=1" > "$TRAWL_TREE_JSON"; then
    source_fail "could not read the file tree of $slug at reference '$ref'"
    return 1
  fi
  if jq -e '.truncated == true' "$TRAWL_TREE_JSON" >/dev/null 2>&1; then
    source_fail "GitHub truncated the file tree of $slug at reference '$ref' (over 100,000 entries); refusing to show a partial tree"
    return 1
  fi
  if ! jq -e '.tree | type == "array"' "$TRAWL_TREE_JSON" >/dev/null 2>&1; then
    source_fail "GitHub returned an unexpected file tree for $slug at reference '$ref'"
    return 1
  fi

  TRAWL_REF="$ref"
  TRAWL_COMMIT="$(jq -r '.sha' <<<"$commit")"
  export TRAWL_REF TRAWL_COMMIT
  return 0
}
