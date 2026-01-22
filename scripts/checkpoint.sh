#!/usr/bin/env bash
#
# checkpoint.sh - Commit and push changes from a specific agent's worktree
#
# Usage: ./checkpoint.sh <agent-number> "commit message"
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../config/settings.conf" 2>/dev/null || true

WORKTREE_SUFFIX=${WORKTREE_SUFFIX:-"worktree"}

show_usage() {
    echo "Usage: $0 <agent-number> \"<commit-message>\" [--push] [--pr]"
    echo ""
    echo "Commit changes from a specific agent's worktree."
    echo ""
    echo "Arguments:"
    echo "  agent-number     The agent number (1, 2, 3, etc.)"
    echo "  commit-message   The commit message"
    echo ""
    echo "Options:"
    echo "  --push    Push changes to remote after commit"
    echo "  --pr      Create a pull request (implies --push)"
    echo ""
    echo "Examples:"
    echo "  $0 1 \"feat: add user authentication\""
    echo "  $0 2 \"fix: resolve login bug\" --push"
    echo "  $0 3 \"feat: add API tests\" --pr"
}

find_worktree() {
    local agent_num="$1"
    local project_path="$2"

    local worktree_path="${project_path}-${WORKTREE_SUFFIX}-${agent_num}"

    if [[ -d "$worktree_path" ]]; then
        echo "$worktree_path"
        return 0
    fi

    return 1
}

main() {
    local agent_num=""
    local commit_msg=""
    local do_push=false
    local create_pr=false
    local project_path=""

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --push)
                do_push=true
                shift
                ;;
            --pr)
                create_pr=true
                do_push=true
                shift
                ;;
            --project)
                project_path="$2"
                shift 2
                ;;
            -*)
                echo "Unknown option: $1"
                show_usage
                exit 1
                ;;
            *)
                if [[ -z "$agent_num" ]]; then
                    agent_num="$1"
                elif [[ -z "$commit_msg" ]]; then
                    commit_msg="$1"
                fi
                shift
                ;;
        esac
    done

    if [[ -z "$agent_num" ]] || [[ -z "$commit_msg" ]]; then
        show_usage
        exit 1
    fi

    # Try to find the worktree
    # First, check current directory
    if [[ -z "$project_path" ]]; then
        local current_dir
        current_dir="$(pwd)"

        # Check if current dir looks like a worktree
        if [[ "$current_dir" =~ -${WORKTREE_SUFFIX}-[0-9]+$ ]]; then
            # Get the base project path
            project_path=$(echo "$current_dir" | sed "s/-${WORKTREE_SUFFIX}-[0-9]*$//")
        elif [[ -d ".git" ]]; then
            project_path="$current_dir"
        else
            echo "Error: Could not determine project path"
            echo "Run from within a project directory or use --project flag"
            exit 1
        fi
    fi

    local worktree_path
    worktree_path=$(find_worktree "$agent_num" "$project_path") || {
        echo "Error: Could not find worktree for agent $agent_num"
        echo "Expected: ${project_path}-${WORKTREE_SUFFIX}-${agent_num}"
        exit 1
    }

    echo "Checkpointing agent $agent_num"
    echo "Worktree: $worktree_path"
    echo ""

    cd "$worktree_path"

    # Show status
    echo "Changes to commit:"
    git status --short
    echo ""

    # Check if there are changes to commit
    if [[ -z "$(git status --porcelain)" ]]; then
        echo "No changes to commit"
        exit 0
    fi

    # Stage all changes
    git add -A

    # Commit
    echo "Committing: $commit_msg"
    git commit -m "$commit_msg"
    echo ""

    # Push if requested
    if $do_push; then
        local branch
        branch=$(git branch --show-current)
        echo "Pushing to origin/$branch..."
        git push -u origin "$branch"
        echo ""
    fi

    # Create PR if requested
    if $create_pr; then
        echo "Creating pull request..."
        if command -v gh &> /dev/null; then
            gh pr create --fill
        else
            echo "GitHub CLI (gh) not found. Install it to create PRs automatically."
            echo "Manual PR URL: $(git remote get-url origin | sed 's/\.git$//')/compare/$(git branch --show-current)"
        fi
    fi

    echo "Checkpoint complete!"
}

main "$@"
