---
name: cfg-repo-layout
description: "How the cfg-generic dotfiles repo maps to the live configs (symlinks vs copies) and how to change it safely"
metadata:
  type: project
---

The dotfiles repo is cloned at `~/cfg`. `setup.sh` links or copies its files into place:

- **Symlinks into the repo:** `~/.config/nvim`, `~/.tmux.conf`, `~/.tmux-dark.conf`, `~/.tmux-light.conf`, `~/.config/lazygit/config.yml`, `~/.claude/CLAUDE.md` and the hooks in `~/.claude/hooks/`. A live edit is a repo edit.
- **Copies:** the Alacritty files in `%APPDATA%\alacritty\` (Windows Alacritty cannot follow Linux symlinks), the scripts in `~/.local/bin`, `~/.claude/settings.json` (only when it did not exist) and the memory files.
- `~/.zshrc` is local (Oh My Zsh). It sources `~/cfg/zsh/.zshrc`, which holds the machine environment (.NET, nvm, `NODE_*`).
- The theme state file is `~/.config/cfg-theme` (`dark` or `light`). `bin/theme-toggle.sh` (Ctrl+Shift+B) changes Alacritty, tmux, Neovim, lazygit and the Claude Code theme together.

**Branch-switch gotcha:** the symlinks point into the working tree, so `git switch` in `~/cfg` changes the live config. Base topic branches on `main`, and after a switch make sure that `test -e ~/.claude/hooks/claude-bell.sh` passes.

**How to apply:** Change Neovim, tmux and Claude files in `~/cfg` directly. After a change to an Alacritty file, copy it to `%APPDATA%\alacritty\` and `touch` the top-level `alacritty.toml`, because Alacritty 0.16 does not reload changed imported files by itself. See [[nvim-machine-scope]] and [[pr-review-windows]].
