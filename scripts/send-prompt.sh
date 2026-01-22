#!/usr/bin/env bash
#
# send-prompt.sh - Send a prompt to a specific Claude agent
#
# Usage: ./send-prompt.sh <agent-number> "Your prompt here"
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../config/settings.conf" 2>/dev/null || true

SESSION_PREFIX=${SESSION_PREFIX:-"claude-agent"}

show_usage() {
    echo "Usage: $0 <agent-number> \"<prompt>\""
    echo ""
    echo "Send a prompt to a specific Claude agent session."
    echo ""
    echo "Arguments:"
    echo "  agent-number    The agent number (1, 2, 3, etc.)"
    echo "  prompt          The text to send to the agent"
    echo ""
    echo "Examples:"
    echo "  $0 1 \"Implement user authentication with JWT\""
    echo "  $0 2 \"Create unit tests for the API endpoints\""
    echo "  $0 3 \"Review and fix any linting errors\""
}

main() {
    local agent_num="${1:-}"
    local prompt="${2:-}"

    if [[ -z "$agent_num" ]] || [[ -z "$prompt" ]]; then
        show_usage
        exit 1
    fi

    local session_name="${SESSION_PREFIX}-${agent_num}"

    # Check if session exists
    if ! tmux has-session -t "$session_name" 2>/dev/null; then
        echo "Error: Session $session_name does not exist"
        echo ""
        echo "Active sessions:"
        tmux list-sessions -F "  #{session_name}" 2>/dev/null | grep "^  ${SESSION_PREFIX}" || echo "  None"
        exit 1
    fi

    echo "Sending prompt to $session_name..."
    echo "Prompt: $prompt"
    echo ""

    # Send the prompt
    tmux send-keys -t "$session_name" "$prompt" Enter

    echo "Prompt sent successfully"
    echo ""
    echo "Attach to session: tmux attach -t $session_name"
}

main "$@"
