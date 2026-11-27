---
name: nvim-machine-scope
description: "Neovim covers only C#/.NET, TS/Angular/HTML/CSS, Lua, YAML/Bicep/Terraform and Markdown; C/C++/Go/Rust were removed on purpose"
metadata:
  type: project
---

The user removed C, C++, Go and Rust support from the Neovim config on purpose.

Languages kept: C#/.NET (Roslyn, netcoredbg DAP), TypeScript/Angular/HTML/CSS, Lua, YAML/Bicep/Terraform and Markdown. The whole `nvim/lazy-lock.json` is tracked, and `setup.sh` runs `Lazy! restore`. When you add a plugin, commit its entry in the lock file.

**Why:** The goal is a setup that is the same on each new Windows + WSL machine.

**How to apply:** Do not add C, C++, Go or Rust tooling back unless the user asks. See [[cfg-repo-layout]].
