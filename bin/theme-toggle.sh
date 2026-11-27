#!/usr/bin/env bash
# theme-toggle -- cycle the cfg dev stack between the two health-oriented
# palettes: "dark" (e-ink charcoal; easy in a dim room) and "light"
# (e-ink grey paper; easy in a bright room / daytime). Both are
# plugin-free / import-free; this script just repoints symlinks and re-applies
# a few live colours. Bound to Ctrl+Shift+B (alacritty bindings-*.toml).
#
# Touches, in one shot:  the shared state file, Alacritty base config, tmux
# status, running Neovim instances (selection bg), the lazygit config
# symlink, and the Claude Code theme. Shells (zsh) need a restart to pick
# up terminal colours; running lazygit needs a restart too.
#
# Shared state:  ~/.config/cfg-theme   ("dark" | "light"; default dark)
# WSL only: the Alacritty config lives on the Windows side.
set -uo pipefail

STATE_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/cfg-theme"
RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
# Resolve the repo root from this script's real location (follow symlinks, so a
# symlinked install in ~/.local/bin still finds the repo). Falls back to the
# known checkout path so a copied install works too. Configs always deploy under
# ~/.config and point into the repo -- never under ~/.local.
CFG_DIR=""
_self="${BASH_SOURCE[0]:-$0}"
if [ -L "$_self" ]; then
  _dir="$(cd "$(dirname "$(readlink -f "$_self")")/.." && pwd)"
  [ -d "$_dir/alacritty" ] && [ -d "$_dir/tmux" ] && CFG_DIR="$_dir"
fi
if [ -z "$CFG_DIR" ]; then
  for _cand in "$HOME/dev/cfg" "$HOME/cfg"; do
    if [ -d "$_cand/alacritty" ] && [ -d "$_cand/tmux" ]; then CFG_DIR="$_cand"; break; fi
  done
fi
[ -n "$CFG_DIR" ] || { echo "theme-toggle: cannot locate the cfg repo (looked via script path + ~/dev/cfg, ~/cfg)." >&2; exit 1; }
# --- locate the live Alacritty dir (Windows side) ------------------------------
winuser="$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r\n')"
ALA_DIR="/mnt/c/Users/${winuser}/AppData/Roaming/alacritty"

# --- decide target theme from the shared state file ----------------------------
current="$(cat "$STATE_FILE" 2>/dev/null || true)"
if [ "$current" = "light" ]; then
  theme="dark"
else
  theme="light"
fi

# --- 1) persist shared state (read by fresh shells + nvim/tmux at startup) ----
mkdir -p "$(dirname "$STATE_FILE")"
printf '%s\n' "$theme" > "$STATE_FILE"

# --- 2) Alacritty: the deployed base.toml is a copy -> overwrite it from the chosen repo file.
if [ -d "$ALA_DIR" ]; then
  src="$CFG_DIR/alacritty/base.toml"
  [ "$theme" = "light" ] && src="$CFG_DIR/alacritty/base-light.toml"
  cp -f "$src" "$ALA_DIR/base.toml"
  cp -f "$CFG_DIR/alacritty/base-light.toml" "$ALA_DIR/base-light.toml" 2>/dev/null || true
fi

# --- 3) tmux: re-source .tmux.conf; its if-shell branch picks the right status
#        fragment (~/.tmux-dark.conf | ~/.tmux-light.conf) and repaints live. ---
if tmux info >/dev/null 2>&1; then
  tmux source-file "$HOME/.tmux.conf" >/dev/null 2>&1 || true
  tmux display-message "theme: ${theme}" 2>/dev/null || true
fi

# --- 4) Neovim: call CfgSetTheme() (nvim/lua/lbobc/core/options.lua), which
#        flips `background` and re-applies the transparency + float/selection
#        colours. Instances started before CfgSetTheme existed still get the
#        `background` flip. Fresh nvim reads the state file at startup. ---------
shopt -s nullglob
nvim_expr="execute('lua if CfgSetTheme then CfgSetTheme(\"${theme}\") else vim.o.background = \"${theme}\" end')"
for sock in "$RUNTIME_DIR"/nvim.*; do
  [ -S "$sock" ] || continue
  timeout 2 nvim --server "$sock" --remote-expr "$nvim_expr" >/dev/null 2>&1 || true
done

# --- 5) lazygit: repoint the deployed config symlink. Running lazygit keeps its
#        old colours; next launch picks up the new one. -------------------------
LG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/lazygit"
mkdir -p "$LG_DIR" 2>/dev/null || true
lg_src="$CFG_DIR/lazygit/config.yml"
[ "$theme" = "light" ] && lg_src="$CFG_DIR/lazygit/config-light.yml"
ln -sfn "$lg_src" "$LG_DIR/config.yml" 2>/dev/null || true

# --- 6) Claude Code: pin the matching ANSI theme. Its "auto" theme asks the
#        terminal for the background colour, and the answer does not come
#        back through tmux + ConPTY, so it falls back to dark. ----------------
CC_SETTINGS="$HOME/.claude/settings.json"
cc_theme="${theme}-ansi"
if [ -f "$CC_SETTINGS" ] && command -v jq >/dev/null 2>&1; then
  cc_tmp="$(mktemp)"
  if jq --arg t "$cc_theme" '.theme = $t' "$CC_SETTINGS" > "$cc_tmp"; then
    cat "$cc_tmp" > "$CC_SETTINGS"
  fi
  rm -f "$cc_tmp"
fi

echo "Switched to ${theme}."
echo "  state file:  ${STATE_FILE}"
echo "  alacritty:   ${ALA_DIR}/base.toml -> $([ "$theme" = light ] && echo base-light.toml || echo base.toml)"
echo "  lazygit:     ${lg_src}"
echo "  claude code: ${cc_theme} (restart running sessions)"
echo "  note: start a new shell + restart lazygit for the new palette to fully apply."