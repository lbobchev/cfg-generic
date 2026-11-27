---
name: library-source-clones
description: Read the source of in-house libraries from their clones under ~/dev before you decompile NuGet packages
metadata:
  type: feedback
---

The user keeps clones of the in-house library repositories under `~/dev`, next to the application repositories.

**Why:** Decompiling a package (`ilspycmd` on `~/.nuget/packages/...`) works, but it is slower and has no comments. The clones have the real source.

**How to apply:** Search the clones in `~/dev` first. If a symbol is not in any clone, ask the user which repository builds that package before you decompile it.
