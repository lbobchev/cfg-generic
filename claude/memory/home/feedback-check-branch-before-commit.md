---
name: feedback-check-branch-before-commit
description: In a shared working copy, check the current branch in the same command as every commit or push; other sessions can switch branches
metadata:
  type: feedback
---

Before each commit or push in a working copy that other sessions also use, check the current branch in the same command. Push an explicit ref (`<branch>:<branch>`), never `HEAD:<other-branch>`.

**Why:** Another Claude Code session switched the branch of a shared working copy during a session. A commit went to the wrong branch, and a push of `HEAD:<branch>` added unrelated commits to an open PR. The repair needed a reset, a cherry-pick and a force push.

**How to apply:** Run `test "$(git branch --show-current)" = "<expected>" || exit 1` before the commit. When other sessions can use the working copy, do branch work in a temporary `git worktree`.
