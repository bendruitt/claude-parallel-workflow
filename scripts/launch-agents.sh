#!/usr/bin/env bash
#
# launch-agents.sh - Start tmux sessions with Claude Code in each worktree
#
# Usage: ./launch-agents.sh <project-path> [--attach]
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../config/settings.conf" 2>/dev/null || true

# Defaults
SESSION_PREFIX=${SESSION_PREFIX:-"claude-agent"}
WORKTREE_SUFFIX=${WORKTREE_SUFFIX:-"worktree"}

show_usage() {
    echo "Usage: $0 <project-path> [--attach]"
    echo ""
    echo "Arguments:"
    echo "  project-path    Path to the main git repository"
    echo "  --attach        Attach to monitor view after launching"
    echo ""
    echo "Example:"
    echo "  $0 ~/myproject"
    echo "  $0 ~/myproject --attach"
}

launch_agent() {
    local worktree_path="$1"
    local agent_num="$2"
    local session_name="${SESSION_PREFIX}-${agent_num}"

    # Check if session already exists
    if tmux has-session -t "$session_name" 2>/dev/null; then
        echo "  Session $session_name already exists, skipping..."
        return 0
    fi

    echo "  Launching $session_name in $worktree_path"

    # Create new detached tmux session
    tmux new-session -d -s "$session_name" -c "$worktree_path"

    # Set up the environment
    tmux send-keys -t "$session_name" "cd '$worktree_path'" Enter

    # Display welcome message
    tmux send-keys -t "$session_name" "echo ''" Enter
    tmux send-keys -t "$session_name" "echo '===================================='" Enter
    tmux send-keys -t "$session_name" "echo ' Claude Agent $agent_num'" Enter
    tmux send-keys -t "$session_name" "echo ' Worktree: $worktree_path'" Enter
    tmux send-keys -t "$session_name" "echo ' Branch: $(cd "$worktree_path" && git branch --show-current)'" Enter
    tmux send-keys -t "$session_name" "echo '===================================='" Enter
    tmux send-keys -t "$session_name" "echo ''" Enter

    # Launch Claude Code
    tmux send-keys -t "$session_name" "claude" Enter

    echo "  Session $session_name started"
}

main() {
    local project_path="${1:-}"
    local attach_after=false

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --attach)
                attach_after=true
                shift
                ;;
            -*)
                echo "Unknown option: $1"
                show_usage
                exit 1
                ;;
            *)
                if [[ -z "$project_path" ]]; then
                    project_path="$1"
                fi
                shift
                ;;
        esac
    done

    if [[ -z "$project_path" ]]; then
        show_usage
        exit 1
    fi

    # Resolve to absolute path
    project_path="$(cd "$project_path" && pwd)"

    echo "Launching Claude agents for: $project_path"
    echo ""

    # Find all worktrees
    local worktree_count=0
    local parent_dir
    parent_dir="$(dirname "$project_path")"
    local project_name
    project_name="$(basename "$project_path")"

    for worktree_dir in "${parent_dir}/${project_name}-${WORKTREE_SUFFIX}-"*; do
        if [[ -d "$worktree_dir" ]]; then
            # Extract agent number from directory name
            local agent_num
            agent_num=$(echo "$worktree_dir" | grep -oE '[0-9]+$')

            if [[ -n "$agent_num" ]]; then
                launch_agent "$worktree_dir" "$agent_num"
                ((worktree_count++))
            fi
        fi
    done

    if [[ $worktree_count -eq 0 ]]; then
        echo "No worktrees found!"
        echo "Run init-worktrees.sh first to create worktrees."
        exit 1
    fi

    echo ""
    echo "Launched $worktree_count agent(s)"
    echo ""
    echo "Active sessions:"
    tmux list-sessions 2>/dev/null | grep "^${SESSION_PREFIX}" || echo "  None"
    echo ""
    echo "Commands:"
    echo "  Attach to agent:  tmux attach -t ${SESSION_PREFIX}-1"
    echo "  Monitor all:      ./scripts/monitor.sh"
    echo "  Send prompt:      ./scripts/send-prompt.sh 1 'Your task here'"
    echo "  Broadcast:        ./scripts/broadcast.sh 'Message to all agents'"

    if $attach_after; then
        echo ""
        echo "Attaching to monitor view..."
        "${SCRIPT_DIR}/monitor.sh"
    fi
}

main "$@"
