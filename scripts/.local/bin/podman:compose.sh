#!/bin/bash
# podman:compose.sh
# Description: Runs a project's Docker Compose stack on rootless Podman without touching the
#              committed files. The Podman-only override lives in <git root>/trash/podman
#              (git-ignored), so the team keeps using Docker. No sudo.

set -eo pipefail

source "$HOME/.local/bin/library:log.sh" 2>/dev/null \
    || print_message() { printf '%-9s %s\n' "${1^^}:" "$2"; }

print_usage() {
    cat <<EOF
Usage: $(basename "$0") <command> [options] [-- command...]

Commands:
  setup          Start the Podman socket and link a "docker compose" plugin. Run once per machine.
  init           Write the Podman override for this project (services with "user:" get
                 userns_mode: keep-id, so bind mounts stay writable).
  run <cmd...>   Run any command against Podman: make, docker compose, a project script.
  env            Print the exports, for: eval "\$($(basename "$0") env)"
  status         Show the socket, the compose plugin, the override and the containers.

Options:
  -d, --dir <path>   Override folder (default: <git root>/trash/podman).
  -f, --file <file>  Base compose file (default: the first compose file at the git root).
  -h, --help         Show this help.

Examples:
  $(basename "$0") setup && $(basename "$0") init
  $(basename "$0") run make up
  $(basename "$0") run docker compose ps
EOF
}

command="" directory="" base="" rest=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        setup|init|env|status) command="$1"; shift ;;
        run) command="run"; shift; [[ "$1" == "--" ]] && shift; rest=("$@"); break ;;
        -d|--dir)  directory="$2"; shift 2 ;;
        -f|--file) base="$2"; shift 2 ;;
        -h|--help) print_usage; exit 0 ;;
        *) print_message error "Unknown argument: $1"; print_usage; exit 1 ;;
    esac
done
[[ -n "$command" ]] || { print_usage; exit 1; }

root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
directory="$(realpath -m "${directory:-$root/trash/podman}")"
override="$directory/compose.podman.yml"
socket="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/podman/podman.sock"
plugin="$HOME/.docker/cli-plugins/docker-compose"

if [[ -z "$base" ]]; then
    for name in compose.yaml compose.yml docker-compose.yaml docker-compose.yml; do
        [[ -f "$root/$name" ]] && { base="$root/$name"; break; }
    done
fi
base="$(realpath -m "${base:-$root/docker-compose.yml}")"

# The exports every compose call needs. COMPOSE_FILE adds the override only when it exists.
exports() {
    echo "export DOCKER_HOST=unix://$socket"
    if [[ -f "$override" ]]; then
        echo "export COMPOSE_FILE=$base:$override"
    else
        echo "export COMPOSE_FILE=$base"
    fi
}

socket_ready() { [[ -S "$socket" ]] && curl -sf --unix-socket "$socket" http://d/_ping >/dev/null; }
compose_ready() { docker compose version >/dev/null 2>&1; }

need_ready() {
    socket_ready  || { print_message error "Podman socket is down. Run: $(basename "$0") setup"; exit 1; }
    compose_ready || { print_message error "No \"docker compose\" plugin. Run: $(basename "$0") setup"; exit 1; }
}

setup() {
    command -v podman >/dev/null || { print_message error "Podman is not installed."; exit 1; }
    if socket_ready; then
        print_message info "Podman socket already running ($socket)"
    else
        systemctl --user enable --now podman.socket
        print_message success "Podman socket started ($socket)"
    fi
    if compose_ready; then
        print_message info "Compose plugin present: $(docker compose version --short)"
    elif command -v docker-compose >/dev/null; then
        mkdir -p "$(dirname "$plugin")"
        ln -sf "$(command -v docker-compose)" "$plugin"
        print_message success "Linked $(command -v docker-compose) as the \"docker compose\" plugin"
    else
        print_message warning "No compose binary found. Install one, then run setup again:"
        print_message info "nix profile install nixpkgs#docker-compose"
        exit 1
    fi
}

init() {
    need_ready
    [[ -f "$base" ]] || { print_message error "No compose file at $base"; exit 1; }
    local services
    services="$(DOCKER_HOST="unix://$socket" docker compose -f "$base" config --format json \
        | jq -r '.services | to_entries[] | select(.value.user != null) | .key')"
    mkdir -p "$directory"
    {
        echo "# Podman override, written by $(basename "$0"). Local only: never commit it."
        echo "# Rootless Podman maps the host UID 1:1 into these services (they set \"user:\")."
        if [[ -z "$services" ]]; then
            echo "services: {}"
        else
            echo "services:"
            while read -r name; do printf '  %s:\n    userns_mode: keep-id\n' "$name"; done <<<"$services"
        fi
    } >"$override"
    git -C "$root" check-ignore -q "$override" 2>/dev/null \
        || print_message warning "$override is NOT git-ignored. Add trash/ to your git exclude."
    local list="${services//$'\n'/, }"
    print_message success "Wrote $override (keep-id: ${list:-none})"
}

run() {
    [[ ${#rest[@]} -gt 0 ]] || { print_message error "Nothing to run. Example: $(basename "$0") run make up"; exit 1; }
    need_ready
    [[ -f "$override" ]] || print_message warning "No override yet. Run: $(basename "$0") init"
    eval "$(exports)"
    exec "${rest[@]}"
}

status() {
    socket_ready && print_message success "Socket: $socket" || print_message warning "Socket: down"
    compose_ready && print_message success "Compose: $(docker compose version --short)" \
        || print_message warning "Compose: no plugin"
    [[ -f "$override" ]] && print_message success "Override: $override" \
        || print_message warning "Override: missing ($override)"
    if socket_ready && compose_ready; then eval "$(exports)"; docker compose ps; fi
}

case "$command" in
    setup) setup ;;
    init) init ;;
    run) run ;;
    env) exports ;;
    status) status ;;
esac
