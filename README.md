# Claude Parallel Workflow

A toolkit for managing multiple parallel Claude Code instances for accelerated development work.

## Overview

This project implements the "parallel Claude workflow" pattern - running multiple AI coding agents simultaneously, each working on independent tasks in isolated environments. This approach can dramatically increase development throughput when you have multiple independent tasks.

### Key Concepts

- **Git Worktrees**: Each Claude instance operates in its own worktree, providing complete filesystem isolation while sharing the same git repository
- **tmux Sessions**: Persistent terminal sessions that survive disconnects, allowing long-running agent tasks to continue in the background
- **Task Independence**: The workflow works best when tasks can be cleanly separated (different features, different files, different branches)

### When to Use Parallel Agents

**Good candidates for parallelization:**
- Independent feature development
- Writing tests for different modules
- Documentation for separate components
- Bug fixes in unrelated areas
- Implementation comparisons (try multiple approaches)

**Poor candidates:**
- Tasks with file conflicts
- Sequential dependencies
- Shared state modifications

## Prerequisites

- [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code) installed and authenticated
- `tmux` installed (`apt install tmux` or `brew install tmux`)
- `git` with worktree support (Git 2.5+)
- GitHub CLI (`gh`) for PR workflows (optional)

## Quick Start

```bash
# Clone and setup
git clone https://github.com/YOUR_USERNAME/claude-parallel-workflow.git
cd claude-parallel-workflow

# Make scripts executable
chmod +x scripts/*.sh

# Initialize worktrees for your project
./scripts/init-worktrees.sh /path/to/your/project 3

# Launch parallel Claude sessions
./scripts/launch-agents.sh /path/to/your/project

# Monitor all sessions
./scripts/monitor.sh

# Send a prompt to all agents
./scripts/broadcast.sh "Run the test suite and fix any failures"

# Clean up when done
./scripts/cleanup.sh /path/to/your/project
```

## Scripts

| Script | Description |
|--------|-------------|
| `init-worktrees.sh` | Create git worktrees for parallel development |
| `launch-agents.sh` | Start tmux sessions with Claude Code in each worktree |
| `monitor.sh` | View status of all running agent sessions |
| `broadcast.sh` | Send the same prompt to all active agents |
| `checkpoint.sh` | Commit and push changes from a specific agent |
| `cleanup.sh` | Remove worktrees and kill tmux sessions |

## Configuration

Edit `config/settings.conf` to customize:

```bash
# Number of parallel agents (default: 3)
AGENT_COUNT=3

# tmux session prefix
SESSION_PREFIX="claude-agent"

# Worktree directory suffix
WORKTREE_SUFFIX="worktree"

# Auto-commit interval (seconds, 0 to disable)
AUTO_COMMIT_INTERVAL=0
```

## Workflow Example

### 1. Plan Your Tasks

Before launching parallel agents, identify independent tasks:

```
Agent 1: Implement user authentication API
Agent 2: Create frontend login component
Agent 3: Write integration tests for auth flow
```

### 2. Initialize Environment

```bash
# Create 3 worktrees from your main project
./scripts/init-worktrees.sh ~/myproject 3
```

This creates:
- `~/myproject-worktree-1` (branch: `agent-1`)
- `~/myproject-worktree-2` (branch: `agent-2`)
- `~/myproject-worktree-3` (branch: `agent-3`)

### 3. Launch Agents

```bash
./scripts/launch-agents.sh ~/myproject
```

### 4. Assign Tasks

```bash
# Send specific prompts to each agent
./scripts/send-prompt.sh 1 "Implement user authentication API with JWT tokens"
./scripts/send-prompt.sh 2 "Create a React login component with form validation"
./scripts/send-prompt.sh 3 "Write integration tests for the auth endpoints"
```

### 5. Monitor Progress

```bash
# Watch all agents in a split view
./scripts/monitor.sh

# Or attach to a specific agent
tmux attach -t claude-agent-1
```

### 6. Review and Merge

```bash
# Create PRs from each agent's branch
./scripts/checkpoint.sh 1 "feat: add authentication API"
./scripts/checkpoint.sh 2 "feat: add login component"
./scripts/checkpoint.sh 3 "test: add auth integration tests"
```

## Tips for Success

1. **Start small**: Begin with 2 agents until you understand your review bandwidth
2. **Plan task boundaries**: Ensure tasks don't modify the same files
3. **Review promptly**: AI-generated code needs human review - don't let it pile up
4. **Use descriptive branches**: Makes it easier to track what each agent is doing
5. **Checkpoint frequently**: Commit working changes to avoid losing progress

## Troubleshooting

### tmux session won't start
```bash
# Check if tmux server is running
tmux list-sessions

# Kill zombie sessions
tmux kill-server
```

### Worktree conflicts
```bash
# List existing worktrees
git worktree list

# Remove a problematic worktree
git worktree remove /path/to/worktree --force
```

### Claude Code not found
Ensure Claude Code is in your PATH:
```bash
which claude
# Should output path to claude binary
```

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      tmux Server                            │
├─────────────────┬─────────────────┬─────────────────────────┤
│   Session 1     │   Session 2     │   Session 3             │
│ claude-agent-1  │ claude-agent-2  │ claude-agent-3          │
├─────────────────┼─────────────────┼─────────────────────────┤
│   Worktree 1    │   Worktree 2    │   Worktree 3            │
│   branch:       │   branch:       │   branch:               │
│   agent-1       │   agent-2       │   agent-3               │
├─────────────────┴─────────────────┴─────────────────────────┤
│                    Main Git Repository                      │
│                    (shared .git directory)                  │
└─────────────────────────────────────────────────────────────┘
```

## Related Projects

- [claude-squad](https://github.com/smtg-ai/claude-squad) - Manage multiple AI terminal agents
- [uzi](https://github.com/context-labs/uzi) - CLI for parallel AI coding agents

## License

MIT License - See [LICENSE](LICENSE) for details.

## Contributing

Contributions welcome! Please read the contributing guidelines before submitting PRs.
