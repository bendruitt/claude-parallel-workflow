#!/usr/bin/env bash
#
# cleanup.sh - Remove worktrees and kill tmux sessions
#
# Usage: ./cleanup.sh <project-path> [--force]
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../config/settings.conf" 2>/dev/null || true

SESSION_PREFIX=${SESSION_PREFIX:-"claude-agent"}
WORKTREE_SUFFIX=${WORKTREE_SUFFIX:-"worktree"}

show_usage() {
    echo "Usage: $0 <project-path> [--force] [--sessions-only] [--worktrees-only]"
    echo ""
    echo "Clean up agent sessions and worktrees."
    echo ""
    echo "Arguments:"
    echo "  project-path      Path to the main git repository"
    echo ""
    echo "Options:"
    echo "  --force           Skip confirmation prompts"
    echo "  --sessions-only   Only kill tmux sessions, keep worktrees"
    echo "  --worktrees-only  Only remove worktrees, keep sessions"
    echo ""
    echo "Examples:"
    echo "  $0 ~/myproject"
    echo "  $0 ~/myproject --force"
    echo "  $0 ~/myproject --sessions-only"
}

kill_sessions() {
    echo "Killing Claude agent sessions..."

    local sessions
    sessions=$(tmux list-sessions -F "#{session_name}" 2>/dev/null | grep "^${SESSION_PREFIX}" || true)

    if [[ -z "$sessions" ]]; then
        echo "  No active sessions found"
        return 0
    fi

    while IFS= read -r session; do
        echo "  Killing $session..."
        tmux kill-session -t "$session" 2>/dev/null || true
    done <<< "$sessions"

    # Also kill monitor session if it exists
    tmux kill-session -t "claude-monitor" 2>/dev/null || true

    echo "  Sessions killed"
}

remove_worktrees() {
    local project_path="$1"
    local force="$2"

    echo "Removing worktrees..."

    cd "$project_path"

    local parent_dir
    parent_dir="$(dirname "$project_path")"
    local project_name
    project_name="$(basename "$project_path")"

    local worktrees_found=false

    for worktree_dir in "${parent_dir}/${project_name}-${WORKTREE_SUFFIX}-"*; do
        if [[ -d "$worktree_dir" ]]; then
            worktrees_found=true
            local worktree_name
            worktree_name=$(basename "$worktree_dir")

            # Check for uncommitted changes
            if [[ -n "$(cd "$worktree_dir" && git status --porcelain 2>/dev/null)" ]]; then
                echo "  Warning: $worktree_name has uncommitted changes"

                if [[ "$force" != "true" ]]; then
                    read -p "  Remove anyway? [y/N] " -n 1 -r
                    echo
                    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                        echo "  Skipping $worktree_name"
                        continue
                    fi
                fi
            fi

            echo "  Removing $worktree_name..."
            git worktree remove "$worktree_dir" --force 2>/dev/null || {
                echo "  Force removing directory..."
                rm -rf "$worktree_dir"
                git worktree prune
            }
        fi
    done

    if [[ "$worktrees_found" == "false" ]]; then
        echo "  No worktrees found"
    fi

    # Clean up any stale worktree references
    git worktree prune 2>/dev/null || true

    echo "  Worktrees removed"
}

remove_branches() {
    local project_path="$1"

    echo "Cleaning up agent branches..."

    cd "$project_path"

    local branches
    branches=$(git branch --list "agent-*" 2>/dev/null || true)

    if [[ -z "$branches" ]]; then
        echo "  No agent branches found"
        return 0
    fi

    while IFS= read -r branch; do
        branch=$(echo "$branch" | tr -d ' *')
        if [[ -n "$branch" ]]; then
            echo "  Deleting branch: $branch"
            git branch -D "$branch" 2>/dev/null || echo "  Could not delete $branch (may be checked out)"
        fi
    done <<< "$branches"
}

main() {
    local project_path=""
    local force=false
    local sessions_only=false
    local worktrees_only=false

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --force|-f)
                force=true
                shift
                ;;
            --sessions-only)
                sessions_only=true
                shift
                ;;
            --worktrees-only)
                worktrees_only=true
                shift
                ;;
            --help|-h)
                show_usage
                exit 0
                ;;
            -*)
                echo "Unknown option: $1"
                show_usage
                exit 1
                ;;
            *)
                project_path="$1"
                shift
                ;;
        esac
    done

    if [[ -z "$project_path" ]] && [[ "$sessions_only" == "false" ]]; then
        show_usage
        exit 1
    fi

    # Resolve to absolute path if provided
    if [[ -n "$project_path" ]]; then
        project_path="$(cd "$project_path" && pwd)"
    fi

    echo "Claude Parallel Workflow Cleanup"
    echo "================================="
    echo ""

    if [[ "$force" != "true" ]] && [[ "$sessions_only" == "false" ]]; then
        echo "This will:"
        if [[ "$worktrees_only" == "false" ]]; then
            echo "  - Kill all Claude agent tmux sessions"
        fi
        echo "  - Remove all worktrees for: $project_path"
        echo "  - Delete agent-* branches"
        echo ""
        read -p "Continue? [y/N] " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "Cancelled"
            exit 0
        fi
        echo ""
    fi

    # Kill sessions
    if [[ "$worktrees_only" == "false" ]]; then
        kill_sessions
        echo ""
    fi

    # Remove worktrees and branches
    if [[ "$sessions_only" == "false" ]] && [[ -n "$project_path" ]]; then
        remove_worktrees "$project_path" "$force"
        echo ""
        remove_branches "$project_path"
        echo ""
    fi

    echo "Cleanup complete!"
}

main "$@"
