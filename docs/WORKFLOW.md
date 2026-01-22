# Parallel Claude Workflow Guide

This document provides detailed guidance on running multiple Claude Code instances in parallel for accelerated development.

## The Core Idea

Instead of having one Claude agent work on tasks sequentially, you can run multiple agents simultaneously, each working on independent tasks. This is similar to having multiple developers on a team, each working on their own feature branch.

## Prerequisites

### 1. Install tmux

tmux is a terminal multiplexer that allows you to run multiple terminal sessions that persist even when disconnected.

```bash
# Ubuntu/Debian
sudo apt install tmux

# macOS
brew install tmux

# Verify installation
tmux -V
```

### 2. Install Claude Code

Follow the [official installation guide](https://docs.anthropic.com/en/docs/claude-code) to install and authenticate Claude Code.

```bash
# Verify installation
claude --version
```

### 3. Install GitHub CLI (optional, for PR workflows)

```bash
# Ubuntu/Debian
sudo apt install gh

# macOS
brew install gh

# Authenticate
gh auth login
```

## Understanding Git Worktrees

Git worktrees allow you to have multiple working directories attached to the same repository. Each worktree can have a different branch checked out.

```
main-repo/
├── .git/              # Shared git database
├── src/
└── ...

main-repo-worktree-1/  # Separate working directory
├── src/               # Branch: agent-1
└── ...

main-repo-worktree-2/  # Separate working directory
├── src/               # Branch: agent-2
└── ...
```

### Key Benefits

- **Isolation**: Each agent works in its own directory, no file conflicts
- **Shared History**: All worktrees share the same git history
- **Easy Merging**: Standard git merge/rebase workflow
- **Disk Efficient**: Only one copy of the git database

## Workflow Patterns

### Pattern 1: Feature Parallelization

Split a large feature into independent sub-features:

```
Agent 1: Backend API endpoints
Agent 2: Frontend components
Agent 3: Database migrations and tests
```

### Pattern 2: Test Parallelization

Run tests and fixes in parallel:

```
Agent 1: Fix unit test failures
Agent 2: Fix integration test failures
Agent 3: Fix linting errors
```

### Pattern 3: Implementation Comparison

Try multiple approaches simultaneously:

```
Agent 1: Implement with approach A
Agent 2: Implement with approach B
Agent 3: Implement with approach C
```

Then compare and merge the best solution.

### Pattern 4: Code Review + Implementation

```
Agent 1: Implement new feature
Agent 2: Review and test Agent 1's changes
Agent 3: Write documentation
```

## Task Planning

Before launching parallel agents, plan your tasks:

### Good Task Boundaries

- Different files/directories
- Different layers (frontend/backend)
- Different concerns (feature/tests/docs)
- Different modules

### Bad Task Boundaries

- Same files
- Tightly coupled code
- Sequential dependencies
- Shared state

## Managing Agent Output

### Review Bandwidth

The bottleneck in parallel workflows is human review time. Tips:

1. **Start small**: Begin with 2 agents
2. **Review as you go**: Don't let changes pile up
3. **Use clear commit messages**: Makes review easier
4. **Checkpoint frequently**: Small, focused commits

### Merge Strategy

1. **Sequential merging**: Merge agents one at a time, resolving conflicts
2. **Rebase workflow**: Rebase later agents onto earlier ones
3. **Feature flags**: Merge all behind flags, then enable

## tmux Cheatsheet

### Session Management

```bash
# List sessions
tmux list-sessions

# Attach to session
tmux attach -t claude-agent-1

# Detach from session
Ctrl+b, d

# Kill session
tmux kill-session -t claude-agent-1
```

### Pane Navigation

```bash
# Split horizontally
Ctrl+b, "

# Split vertically
Ctrl+b, %

# Navigate panes
Ctrl+b, arrow keys

# Zoom pane (toggle)
Ctrl+b, z

# Close pane
Ctrl+b, x
```

### Window Management

```bash
# New window
Ctrl+b, c

# Next window
Ctrl+b, n

# Previous window
Ctrl+b, p

# Select window by number
Ctrl+b, 0-9
```

## Troubleshooting

### Worktree Conflicts

If you get errors about worktrees:

```bash
# List all worktrees
git worktree list

# Remove stale entries
git worktree prune

# Force remove a worktree
git worktree remove /path/to/worktree --force
```

### Session Issues

```bash
# Kill all Claude sessions
tmux kill-session -t claude-agent-1
tmux kill-session -t claude-agent-2
# etc.

# Or kill entire tmux server (nuclear option)
tmux kill-server
```

### Claude Not Responding

If an agent seems stuck:

1. Attach to the session: `tmux attach -t claude-agent-N`
2. Press `Ctrl+C` to interrupt
3. Start fresh: `claude`

## Best Practices

1. **Clear task descriptions**: Give each agent a specific, well-defined task
2. **Independent tasks**: Ensure tasks don't conflict
3. **Regular checkpoints**: Commit working changes frequently
4. **Monitor progress**: Check on agents periodically
5. **Review carefully**: AI-generated code needs human review
6. **Clean up**: Remove worktrees and sessions when done
