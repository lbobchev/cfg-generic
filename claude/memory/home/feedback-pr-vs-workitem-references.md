---
name: ado-pr-vs-workitem-id-references
description: "In Azure DevOps #id links to a work item and !id links to a PR; never reference a PR with #id"
metadata:
  type: feedback
---

In Azure DevOps, `#<id>` links to a work item and `!<id>` links to a pull request. Work items and PRs share one number space.

**Why:** A PR description that wrote `#<pr-id>` linked to an unrelated work item with the same number. A completed PR description cannot be edited (TF401181), so the wrong link stayed.

**How to apply:** Reference a PR with `!<id>` or the full PR URL. Use `#<id>` only for work items, and make sure that the number is a work item first. Avoid stray `#1` or `#2` in prose. The same rule is in the global CLAUDE.md.
