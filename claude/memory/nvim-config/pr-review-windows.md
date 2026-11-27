---
name: pr-review-windows
description: "A PostToolUse hook opens a tmux window <claude session name>-review with Diffview when Claude Code creates the user's PR; pr-review-open <url> does it by hand"
metadata:
  type: project
---

`claude/hooks/pr-review-hook.py` (PostToolUse, matcher `Bash|mcp__.*`) reacts to `az repos pr create`, `gh pr create`, and MCP tools whose name has pull or pr with create. It returns at once. A detached worker finds the PR, makes sure that the user is the author, skips CI runs, and runs `bin/pr-review-open <url> <name>`.

- The repository comes from the command flags or from the git remote of the folder where the command ran. Without these, the hook uses `PR_REVIEW_ADO_ORG`, `PR_REVIEW_ADO_PROJECT`, `PR_REVIEW_ADO_REPOS` and `PR_REVIEW_GH_REPOS`. `PR_REVIEW_REPO_SHORT` (`Repo=short ...`) sets short repo names for window names.
- `pr-review-open` fetches into `~/dev/<repo>` and makes detached worktrees `~/review/<repo>-pr<id>` and `~/review/<repo>-<target>`. It opens a window in the tmux session `dev` and starts `nvim` through `$SHELL -ic`, because plain tmux commands do not have `DOTNET_ROOT` and Roslyn then fails.
- Neovim opens Diffview against the merge base. `<leader>ro` opens the target file and the PR file side by side, with LSP on both.
- The window name is the Claude Code session name plus `-review`. Without a session name, it is `<work item>-<repo>-review`.
- `bin/pr-review-clean` removes the review of a merged PR: the window, the PR worktree, and target worktrees that no review uses. It does not touch worktrees with local changes. It runs from the Claude `SessionStart` hook and the tmux `client-attached` hook, at most every 5 minutes; `--force-now` runs it at once.
- The log is `~/.local/state/pr-review/log`.

Related: [[cfg-repo-layout]]
