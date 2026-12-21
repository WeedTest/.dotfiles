#!/bin/bash
# Wait for a Telegram reply to one notification and hand it to its Claude session.
#   telegram:listen.sh <message_id> <session_id>   poll; on a reply print it, exit 2
#   ... | telegram:listen.sh stop                  Claude Code hook: stop the poller of
#                                                  the session_id in the hook JSON
# Started by telegram:notify.sh from a Stop hook with asyncRewake: exit 2 wakes Claude.
# A reply "/full" sends the full last answer and keeps polling.
# Never passes offset to getUpdates: that would confirm, and so delete, the replies
# other sessions still wait for. Each poller only reads.
# ponytail: no ack, Telegram keeps updates 24h and returns 100 at most; ack scheme if traffic grows

source "$(dirname "$(readlink -f "$0")")/library:log.sh"

dir="${XDG_RUNTIME_DIR:-/tmp}/telegram-listen"
mkdir -p "$dir"

stop_session() {
    local pid_file="$dir/$1.pid"
    [ -r "$pid_file" ] && kill "$(cat "$pid_file")" 2>/dev/null
    rm -f "$pid_file"
}

if [ "$1" = "stop" ]; then
    session_id=$(jq -r '.session_id // empty')
    [ -n "$session_id" ] && stop_session "$session_id"
    exit 0
fi

message_id="$1"
session_id="$2"
if [ -z "$message_id" ] || [ -z "$session_id" ]; then
    print_message error "usage: telegram:listen.sh <message_id> <session_id> | stop"
    exit 1
fi

env_file="${XDG_CONFIG_HOME:-$HOME/.config}/telegram/env"
[ -r "$env_file" ] && source "$env_file"
if [ -z "$TELEGRAM_BOT_TOKEN" ] || [ -z "$TELEGRAM_CHAT_ID" ]; then
    print_message error "TELEGRAM_BOT_TOKEN or TELEGRAM_CHAT_ID missing in $env_file"
    exit 1
fi

stop_session "$session_id"
pid_file="$dir/$session_id.pid"
echo $$ >"$pid_file"
# Remove only our own pidfile: a newer poller of this session may own it already.
trap '[ "$(cat "$pid_file" 2>/dev/null)" = "$$" ] && rm -f "$pid_file"' EXIT
trap 'exit 0' TERM INT

notify="$(dirname "$(readlink -f "$0")")/telegram:notify.sh"
api="https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}"
seen=0
delay=10

send_full() {
    local file="$dir/$session_id.txt" text
    [ -r "$file" ] || { "$notify" "Pas de réponse complète enregistrée."; return; }
    text=$(cat "$file")
    while [ -n "$text" ]; do
        "$notify" "${text:0:4000}"
        text="${text:4000}"
    done
}

while true; do
    # Only a reply to our notification, from our chat: the text becomes a prompt.
    reply=$(curl -fsS --max-time 20 "${api}/getUpdates?timeout=0" | jq -c \
        --argjson message_id "$message_id" --argjson seen "$seen" \
        --arg chat_id "$TELEGRAM_CHAT_ID" \
        '[.result[] | select(.update_id > $seen)
          | select(.message.chat.id | tostring == $chat_id)
          | select(.message.reply_to_message.message_id == $message_id)
          | {update_id, text: .message.text}] | first // empty' 2>/dev/null)

    if [ -z "$reply" ]; then
        sleep "$delay" & wait $!   # wait, so a TERM from "stop" acts at once
        delay=$((delay * 2 > 300 ? 300 : delay * 2))
        continue
    fi

    seen=$(jq -r '.update_id' <<<"$reply")
    text=$(jq -r '.text // ""' <<<"$reply")
    if [ "$text" = "/full" ]; then
        send_full
        delay=10
        continue
    fi
    [ -z "$text" ] && continue

    "$notify" "📥 reçu"
    printf 'Telegram reply: %s\n' "$text" >&2
    exit 2
done
