#!/usr/bin/env bash
#
# monitor.sh - View status of all running Claude agent sessions
#
# Usage: ./monitor.sh [--split | --list | --status]
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../config/settings.conf" 2>/dev/null || true

SESSION_PREFIX=${SESSION_PREFIX:-"claude-agent"}
MONITOR_SESSION="claude-monitor"

show_usage() {
    echo "Usage: $0 [--split | --list | --status]"
    echo ""
    echo "Options:"
    echo "  --split   Create a split-pane view of all agents (default)"
    echo "  --list    List all active agent sessions"
    echo "  --status  Show brief status of each agent"
    echo ""
    echo "In split view:"
    echo "  Ctrl+b, arrow keys  - Navigate between panes"
    echo "  Ctrl+b, z           - Zoom current pane"
    echo "  Ctrl+b, d           - Detach from monitor"
}

list_sessions() {
    echo "Active Claude Agent Sessions:"
    echo ""

    local sessions
    sessions=$(tmux list-sessions -F "#{session_name}" 2>/dev/null | grep "^${SESSION_PREFIX}" || true)

    if [[ -z "$sessions" ]]; then
        echo "  No active agent sessions found"
        echo ""
        echo "  Start agents with: ./scripts/launch-agents.sh <project-path>"
        return 1
    fi

    while IFS= read -r session; do
        local created
        created=$(tmux display-message -t "$session" -p "#{session_created}" 2>/dev/null)
        local created_time
        created_time=$(date -d "@$created" "+%Y-%m-%d %H:%M:%S" 2>/dev/null || date -r "$created" "+%Y-%m-%d %H:%M:%S" 2>/dev/null || echo "unknown")

        local window_count
        window_count=$(tmux list-windows -t "$session" 2>/dev/null | wc -l)

        echo "  $session"
        echo "    Created: $created_time"
        echo "    Windows: $window_count"
        echo ""
    done <<< "$sessions"
}

show_status() {
    echo "Agent Status Summary"
    echo "===================="
    echo ""

    local sessions
    sessions=$(tmux list-sessions -F "#{session_name}" 2>/dev/null | grep "^${SESSION_PREFIX}" || true)

    if [[ -z "$sessions" ]]; then
        echo "No active agent sessions"
        return 1
    fi

    printf "%-20s %-10s %-30s\n" "SESSION" "STATUS" "WORKING DIR"
    printf "%-20s %-10s %-30s\n" "-------" "------" "-----------"

    while IFS= read -r session; do
        local pane_pid
        pane_pid=$(tmux display-message -t "$session" -p "#{pane_pid}" 2>/dev/null)

        local status="active"
        local cwd
        cwd=$(tmux display-message -t "$session" -p "#{pane_current_path}" 2>/dev/null || echo "unknown")
        cwd=$(basename "$cwd")

        printf "%-20s %-10s %-30s\n" "$session" "$status" "$cwd"
    done <<< "$sessions"
}

create_split_view() {
    local sessions
    sessions=$(tmux list-sessions -F "#{session_name}" 2>/dev/null | grep "^${SESSION_PREFIX}" | sort || true)

    if [[ -z "$sessions" ]]; then
        echo "No active agent sessions to monitor"
        echo "Start agents with: ./scripts/launch-agents.sh <project-path>"
        exit 1
    fi

    local session_array
    readarray -t session_array <<< "$sessions"
    local count=${#session_array[@]}

    echo "Creating split view for $count agent(s)..."

    # Kill existing monitor session if it exists
    tmux kill-session -t "$MONITOR_SESSION" 2>/dev/null || true

    # Create new monitor session linked to first agent
    tmux new-session -d -s "$MONITOR_SESSION" -t "${session_array[0]}"

    # If we have multiple sessions, we need a different approach
    # Create a new window that shows all sessions
    if [[ $count -gt 1 ]]; then
        # Start fresh with a new window
        tmux new-window -t "$MONITOR_SESSION"

        # Link to first session
        tmux send-keys -t "$MONITOR_SESSION" "tmux attach -t ${session_array[0]}" Enter

        # Split and link remaining sessions
        for ((i=1; i<count; i++)); do
            if [[ $((i % 2)) -eq 1 ]]; then
                tmux split-window -t "$MONITOR_SESSION" -h
            else
                tmux split-window -t "$MONITOR_SESSION" -v
            fi
            tmux send-keys -t "$MONITOR_SESSION" "tmux attach -t ${session_array[$i]}" Enter
        done

        # Balance the layout
        tmux select-layout -t "$MONITOR_SESSION" tiled
    fi

    # Attach to monitor session
    echo "Attaching to monitor session..."
    echo ""
    echo "Controls:"
    echo "  Ctrl+b, arrow keys  - Navigate panes"
    echo "  Ctrl+b, z           - Zoom/unzoom pane"
    echo "  Ctrl+b, d           - Detach"
    echo ""

    tmux attach -t "$MONITOR_SESSION"
}

main() {
    local mode="split"

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --split)
                mode="split"
                shift
                ;;
            --list)
                mode="list"
                shift
                ;;
            --status)
                mode="status"
                shift
                ;;
            --help|-h)
                show_usage
                exit 0
                ;;
            *)
                echo "Unknown option: $1"
                show_usage
                exit 1
                ;;
        esac
    done

    case "$mode" in
        list)
            list_sessions
            ;;
        status)
            show_status
            ;;
        split)
            create_split_view
            ;;
    esac
}

main "$@"
