#!/bin/bash
# mariadb:sandbox.sh
# Description: Runs a private MariaDB server whose data lives inside the project
#              (default: <git root>/trash/mariadb) and creates databases in it. No sudo.

set -eo pipefail

source "$HOME/.local/bin/library:log.sh" 2>/dev/null \
    || print_message() { printf '%-9s %s\n' "${1^^}:" "$2"; }

print_usage() {
    cat <<EOF
Usage: $(basename "$0") <command> [options] [database...]

Commands:
  up                 Start the server (initialises the data folder on first run).
  create [name...]   Create databases (default: DB_DATABASE of the env file) and grant
                     them to its DB_USERNAME / DB_PASSWORD. Several names allowed.
  status             Show whether it runs, where, and its databases.
  shell              Open a root client on the server.
  down               Stop the server. The data stays.

Options:
  -d, --dir <path>   Server folder (default: <git root>/trash/mariadb).
  -p, --port <port>  TCP port on 127.0.0.1 (default: the last one used, else 3307).
  -e, --env <file>   Env file to read the user from (default: .env.testing).
  -h, --help         Show this help.

Examples:
  $(basename "$0") up && $(basename "$0") create
  $(basename "$0") create app_test app_dev -e .env
  DB_PORT=3307 php artisan test
EOF
}

command="" directory="" port="" env_file=".env.testing" names=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        up|create|status|shell|down) command="$1"; shift ;;
        -d|--dir)  directory="$2"; shift 2 ;;
        -p|--port) port="$2"; shift 2 ;;
        -e|--env)  env_file="$2"; shift 2 ;;
        -h|--help) print_usage; exit 0 ;;
        -*) print_message error "Unknown option: $1"; print_usage; exit 1 ;;
        *)  names+=("$1"); shift ;;
    esac
done
[[ -n "$command" ]] || { print_usage; exit 1; }

root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
directory="$(realpath -m "${directory:-$root/trash/mariadb}")"
socket="$directory/mysqld.sock"
port="${port:-$(cat "$directory/port" 2>/dev/null || echo 3307)}"
[[ "$port" =~ ^[0-9]+$ ]] || { print_message error "Port must be a number: $port"; exit 1; }

client() { mariadb --no-defaults --socket="$socket" -u root "$@"; }
running() { mariadb-admin --no-defaults --socket="$socket" -u root ping >/dev/null 2>&1; }

# Reads KEY from the env file, without surrounding quotes.
env_value() {
    local value
    value="$(rg --no-filename -o --replace '$1' "^$1=(.*)$" "$root/$env_file" 2>/dev/null | tail -1)"
    value="${value%\"}"; value="${value#\"}"; value="${value%\'}"; echo "${value#\'}"
}

# Debian's AppArmor profile confines /usr/sbin/mariadbd to /var/lib/mysql for every user.
fail() {
    print_message error "Failed, see $1"
    rg -q 'Errcode: 13' "$1" 2>/dev/null || exit 1
    print_message warning "AppArmor blocks the folder. Allow trash/mariadb sandboxes once with:"
    print_message info "printf 'owner @{HOME}/**/trash/mariadb/ rw,\\nowner @{HOME}/**/trash/mariadb/** rwk,\\n' | sudo tee -a /etc/apparmor.d/local/mariadbd"
    print_message info "sudo apparmor_parser -r /etc/apparmor.d/mariadbd"
    exit 1
}

start() {
    if running; then print_message info "Already running on 127.0.0.1:$port ($directory)"; return; fi
    mkdir -p "$directory"
    if [[ ! -d "$directory/data/mysql" ]]; then
        print_message info "Initialising $directory/data..."
        mariadb-install-db --no-defaults --datadir="$directory/data" \
            --auth-root-authentication-method=normal --skip-test-db >"$directory/install.log" 2>&1 || fail "$directory/install.log"
    fi
    # mariadbd lives in /usr/sbin on Debian, outside a normal user's PATH.
    local daemon; daemon="$(command -v mariadbd || echo /usr/sbin/mariadbd)"
    "$daemon" --no-defaults --datadir="$directory/data" --socket="$socket" \
        --port="$port" --bind-address=127.0.0.1 --pid-file="$directory/mysqld.pid" \
        --log-error="$directory/error.log" >/dev/null 2>&1 &
    for _ in $(seq 60); do running && break; sleep 0.5; done
    running || fail "$directory/error.log"
    echo "$port" >"$directory/port"
    print_message success "Running on 127.0.0.1:$port (data: $directory/data)"
}

create() {
    running || { print_message error "Not running. Start it with: $(basename "$0") up"; exit 1; }
    local user password sql="" name host
    user="$(env_value DB_USERNAME)"; password="$(env_value DB_PASSWORD)"
    [[ ${#names[@]} -gt 0 ]] || names=("$(env_value DB_DATABASE)")
    [[ -n "$user" && -n "${names[0]}" ]] \
        || { print_message error "DB_USERNAME or DB_DATABASE missing in $root/$env_file"; exit 1; }
    [[ "$user" =~ ^[A-Za-z0-9_]+$ ]] || { print_message error "Invalid user name: $user"; exit 1; }
    password="${password//\\/\\\\}"; password="${password//\'/\'\'}"
    # Laravel connects over TCP; both hosts cover name resolution on or off.
    for host in localhost 127.0.0.1; do
        sql+="CREATE USER IF NOT EXISTS '$user'@'$host';"
        sql+="ALTER USER '$user'@'$host' IDENTIFIED BY '$password';"
    done
    for name in "${names[@]}"; do
        [[ "$name" =~ ^[A-Za-z0-9_]+$ ]] || { print_message error "Invalid database name: $name"; exit 1; }
        sql+="CREATE DATABASE IF NOT EXISTS \`$name\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
        for host in localhost 127.0.0.1; do sql+="GRANT ALL PRIVILEGES ON \`$name\`.* TO '$user'@'$host';"; done
    done
    client <<<"$sql"
    print_message success "Ready for $user: ${names[*]} on 127.0.0.1:$port"
}

status() {
    if ! running; then print_message warning "Not running ($directory)"; return; fi
    print_message success "Running on 127.0.0.1:$port, socket $socket"
    client -N -e "SHOW DATABASES" | rg -v '^(information_schema|mysql|performance_schema|sys)$' || true
}

stop() {
    if ! running; then print_message info "Not running."; return; fi
    mariadb-admin --no-defaults --socket="$socket" -u root shutdown
    print_message success "Stopped. Data kept in $directory/data"
}

case "$command" in
    up) start ;;
    create) create ;;
    status) status ;;
    shell) client ;;
    down) stop ;;
esac
