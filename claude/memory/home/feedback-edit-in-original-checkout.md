---
name: feedback-edit-in-original-checkout
description: "When the PR branch is checked out in the user's main project folder, edit there, not in a worktree; the user reviews and comments there in the IDE"
metadata:
  type: feedback
---

When the PR branch is checked out in the user's main project folder, make all edits in that folder, not in a worktree.

**Why:** The user reads the code and writes review comments in that folder in the IDE. Edits in a worktree do not show for them.

**How to apply:** Before an edit, make sure that the PR branch is checked out in that folder. Before you change a file, look at `git diff` for uncommitted comments from the user. If the user says they wrote comments but the disk shows none, ask them to save the files in the IDE first.
