---
name: no-change-narration-comments
description: "Never add inline comments that describe or justify the change (work-item citations, \"moved from\", \"pre-change behaviour\", notes for the reviewer) unless the user asks for them"
metadata:
  type: feedback
---

The user said: "never add inline comments that describe the change unless asked for it". They had a whole PR cleaned of such comments.

**Why:** A comment that describes the change, cites a work item, or argues correctness talks to the reviewer, not to the next reader. It becomes noise when the change merges. The commit message and the PR description are the correct place for the rationale.

**How to apply:**
- Default to no comment. Match the comment density and style of the surrounding code.
- A comment may only state a constraint that the code cannot show. Keep it to one short line.
- Never write work-item citations as rationale, "moved from X", "was removed", "pre-change behaviour", "unchanged", "instead of", or long `<remarks>` essays.
- Keep XML doc headers short and factual. Trim them; do not delete them when the build needs them.
- Give this rule to implementation subagents too.
