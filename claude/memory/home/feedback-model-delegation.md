---
name: model-delegation-strategy
description: "The strongest model does analysis, research and planning and writes a spec; cheaper models (Sonnet) write the code and the HTML/MD files"
metadata:
  type: feedback
---

The user wants the reasoning in the strongest model and the mechanical writing in a cheaper model.

**Why:** The strongest model is the expensive tier. When the decisions are made, writing code to a precise spec, or writing HTML or Markdown, is mechanical.

**How to apply:**
- In the main session: do the analysis, research and design. Then write a spec that a subagent can do without decisions of its own: exact files and paths, signatures, names, exact strings where they matter, a do-not-touch list, the comment rule from [[no-change-narration-comments]], and the exact verification commands with expected counts.
- Start an `Agent` with `model: "sonnet"` to write the code or the HTML/MD files.
- Keep verification, diff review, commit, push, and PR or artifact publishing in the main session.
- In workflows: split each stage into an analysis agent that writes short notes and a `model: "sonnet"` writer agent that makes the final JSON or HTML file.
