#!/usr/bin/env bash
#
# init-worktrees.sh - Create git worktrees for parallel Claude development
#
# Usage: ./init-worktrees.sh <project-path> [num-worktrees]
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../config/settings.conf" 2>/dev/null || true

# Defaults
DEFAULT_COUNT=${AGENT_COUNT:-3}
WORKTREE_SUFFIX=${WORKTREE_SUFFIX:-"worktree"}

show_usage() {
    echo "Usage: $0 <project-path> [num-worktrees]"
    echo ""
    echo "Arguments:"
    echo "  project-path    Path to the git repository"
    echo "  num-worktrees   Number of worktrees to create (default: $DEFAULT_COUNT)"
    echo ""
    echo "Example:"
    echo "  $0 ~/myproject 3"
}

main() {
    local project_path="${1:-}"
    local count="${2:-$DEFAULT_COUNT}"

    if [[ -z "$project_path" ]]; then
        show_usage
        exit 1
    fi

    # Resolve to absolute path
    project_path="$(cd "$project_path" && pwd)"

    # Verify it's a git repository
    if [[ ! -d "$project_path/.git" ]]; then
        echo "Error: $project_path is not a git repository"
        exit 1
    fi

    echo "Initializing $count worktrees for: $project_path"
    echo ""

    cd "$project_path"

    # Get the main branch name
    local main_branch
    main_branch=$(git symbolic-ref --short HEAD 2>/dev/null || echo "main")

    # Ensure we have a clean state
    if [[ -n "$(git status --porcelain)" ]]; then
        echo "Warning: Working directory has uncommitted changes"
        echo "Consider committing or stashing before creating worktrees"
        read -p "Continue anyway? [y/N] " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi

    # Create worktrees
    for i in $(seq 1 "$count"); do
        local worktree_path="${project_path}-${WORKTREE_SUFFIX}-${i}"
        local branch_name="agent-${i}"

        echo "Creating worktree $i..."
        echo "  Path: $worktree_path"
        echo "  Branch: $branch_name"

        # Check if worktree already exists
        if [[ -d "$worktree_path" ]]; then
            echo "  Worktree already exists, skipping..."
            continue
        fi

        # Check if branch exists
        if git show-ref --verify --quiet "refs/heads/$branch_name"; then
            # Branch exists, use it
            git worktree add "$worktree_path" "$branch_name"
        else
            # Create new branch from current HEAD
            git worktree add -b "$branch_name" "$worktree_path"
        fi

        echo "  Created successfully"
        echo ""
    done

    echo "Worktree setup complete!"
    echo ""
    echo "Current worktrees:"
    git worktree list
    echo ""
    echo "Next steps:"
    echo "  1. Run: ./scripts/launch-agents.sh $project_path"
    echo "  2. Monitor with: ./scripts/monitor.sh"
}

main "$@"
