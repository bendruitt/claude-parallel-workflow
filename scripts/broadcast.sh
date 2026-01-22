#!/usr/bin/env bash
#
# broadcast.sh - Send the same prompt to all active Claude agents
#
# Usage: ./broadcast.sh "Your prompt here"
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../config/settings.conf" 2>/dev/null || true

SESSION_PREFIX=${SESSION_PREFIX:-"claude-agent"}

show_usage() {
    echo "Usage: $0 \"<prompt>\""
    echo ""
    echo "Send the same prompt/message to all active Claude agent sessions."
    echo ""
    echo "Arguments:"
    echo "  prompt    The text to send to all agents"
    echo ""
    echo "Examples:"
    echo "  $0 \"Run the test suite\""
    echo "  $0 \"Commit your changes with a descriptive message\""
    echo "  $0 \"What files have you modified?\""
}

main() {
    local prompt="${1:-}"

    if [[ -z "$prompt" ]]; then
        show_usage
        exit 1
    fi

    local sessions
    sessions=$(tmux list-sessions -F "#{session_name}" 2>/dev/null | grep "^${SESSION_PREFIX}" | sort || true)

    if [[ -z "$sessions" ]]; then
        echo "No active agent sessions found"
        echo "Start agents with: ./scripts/launch-agents.sh <project-path>"
        exit 1
    fi

    echo "Broadcasting to all agents..."
    echo "Prompt: $prompt"
    echo ""

    local count=0
    while IFS= read -r session; do
        echo "  Sending to $session..."

        # Send the prompt text followed by Enter
        tmux send-keys -t "$session" "$prompt" Enter

        ((count++))
    done <<< "$sessions"

    echo ""
    echo "Broadcast sent to $count agent(s)"
    echo ""
    echo "Monitor progress with: ./scripts/monitor.sh"
}

main "$@"
