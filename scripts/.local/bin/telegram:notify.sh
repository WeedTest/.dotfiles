#!/bin/bash
# Send a Telegram message through a bot.
#   telegram:notify.sh "text"          send the text
#   ... | telegram:notify.sh           Claude Code hook: read the hook JSON on stdin,
#                                      then wait for a reply (telegram:listen.sh)
# Credentials live outside the repo, in ~/.config/telegram/env:
#   TELEGRAM_BOT_TOKEN=123:abc
#   TELEGRAM_CHAT_ID=123456789

source "$(dirname "$(readlink -f "$0")")/library:log.sh"

env_file="${XDG_CONFIG_HOME:-$HOME/.config}/telegram/env"
[ -r "$env_file" ] && source "$env_file"
if [ -z "$TELEGRAM_BOT_TOKEN" ] || [ -z "$TELEGRAM_CHAT_ID" ]; then
    print_message error "TELEGRAM_BOT_TOKEN or TELEGRAM_CHAT_ID missing in $env_file"
    exit 1
fi

if [ $# -gt 0 ]; then
    text="$*"
else
    input=$(cat)
    title=$(jq -r '"✅ \(.cwd | split("/") | last) — \(.hook_event_name // "done")"' <<<"$input")
    body=$(jq -r '.last_assistant_message // .message // ""' <<<"$input")
    # Haiku turns the full answer into a short summary in the style of ai/style.md.
    # Hooks off in the child, or its own Stop hook would loop. Raw text if it fails.
    style="$HOME/.dotfiles/ai/style.md"
    summary=$(cd "$HOME" && printf 'Résume ce message en 3 lignes au plus, pour une notification Telegram. Donne seulement le résumé.\n\n---\n%s' "$body" \
        | timeout 60 claude -p --model haiku --no-session-persistence \
            --settings '{"disableAllHooks":true}' \
            --append-system-prompt "$(cat "$style" 2>/dev/null)" 2>/dev/null)
    text="$title"$'\n\n'"${summary:-${body:0:3000}}"$'\n\n'"↩️ Réponds : /full pour le détail, ou une instruction."
    session_id=$(jq -r '.session_id // empty' <<<"$input")
fi

response=$(curl -fsS --max-time 10 \
    "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
    --data-urlencode "chat_id=${TELEGRAM_CHAT_ID}" \
    --data-urlencode "text=${text}") \
    || { print_message error "Telegram send failed"; exit 1; }

# Hook mode: keep the full answer for /full, then wait for a reply to this message.
if [ -n "$session_id" ]; then
    dir="${XDG_RUNTIME_DIR:-/tmp}/telegram-listen"
    mkdir -p "$dir"
    printf '%s' "$body" >"$dir/$session_id.txt"
    exec "$(dirname "$(readlink -f "$0")")/telegram:listen.sh" \
        "$(jq -r '.result.message_id' <<<"$response")" "$session_id"
fi
