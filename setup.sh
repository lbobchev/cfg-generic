#!/usr/bin/env bash
#
# setup.sh - config installer for the cfg dotfiles repo (WSL only).
# Run this script in Debian bash inside WSL on Windows 11.
#
# It links the Neovim, tmux, lazygit and Claude Code configs into the home
# folder, copies the Alacritty configs to the Windows side, clones the tmux and
# zsh plugins, installs the helper scripts, and bootstraps the Neovim plugins.
#
# Install the prerequisites by hand first. This script does not install packages.
# It checks them and stops with a clear message if one is missing.
#   sudo apt install -y tmux zsh ripgrep fzf jq xsel git curl unzip build-essential lazygit
#   winget install Alacritty.Alacritty            (in Windows)
#   Neovim >= 0.11 from the upstream tarball      (apt on trixie is too old)
#
# Clone the repo, then run the script:
#   git clone https://github.com/lbobchev/cfg-generic ~/cfg
#   ~/cfg/setup.sh
#
# Usage:  ./setup.sh           (CFG_DIR = the directory of this script)
#         CFG_DIR=/path ./setup.sh
#
set -euo pipefail

CFG_DIR="${CFG_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
PLUGINS_DIR="$HOME/.local/share/tmux/plugins"
LOCAL_BIN="$HOME/.local/bin"
NVIM_CONFIG="$HOME/.config/nvim"

red()   { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
bold()  { printf '\033[1m%s\033[0m\n' "$*"; }
info()  { printf '[setup] %s\n' "$*"; }
die()   { red "[setup] error: $*"; exit 1; }

# --- repo + OS sanity -----------------------------------------------------------
grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null \
  || die "this script supports only WSL (Windows 11 + Debian). /proc/version shows no WSL kernel."
[ -d "$CFG_DIR/alacritty" ] && [ -d "$CFG_DIR/nvim" ] && [ -d "$CFG_DIR/tmux" ] \
  || die "CFG_DIR ($CFG_DIR) doesn't look like the cfg repo (missing alacritty/nvim/tmux)."
[ -f "$CFG_DIR/setup.sh" ] || die "run setup.sh from inside the cfg repo (or set CFG_DIR=)."
bold "Detected: WSL (Windows 11 + Debian Trixie)."

# --- prerequisite checks (fail fast; manual install expected) -------------------
need() {
  command -v "$1" >/dev/null 2>&1 || { red "[setup] MISSING prerequisite: $1 — install it first (see header of this script)."; MISSING=1; }
}
MISSING=0
for tool in tmux zsh rg fzf jq xsel git curl make cc nvim lazygit python3; do need "$tool"; done
if ! command -v nvim >/dev/null 2>&1 || ! nvim --version | head -1 | grep -qE '0\.1[1-9]|[1-9]\.'; then
  red "[setup] Neovim >= 0.11 required (uses native vim.lsp). Install the upstream tarball."
  MISSING=1
fi
command -v alacritty.exe >/dev/null 2>&1 || ls /mnt/c/Users/*/AppData/Local/Microsoft/WindowsApps/alacritty.exe >/dev/null 2>&1 \
  || { red "[setup] Alacritty not found on Windows (winget install Alacritty.Alacritty)."; MISSING=1; }
[ "$MISSING" = 0 ] || die "one or more prerequisites missing (see above). Install them and re-run."
green "prerequisites present."

# --- directories ----------------------------------------------------------------
STATE_FILE="$HOME/.config/cfg-theme"
mkdir -p "$PLUGINS_DIR" "$LOCAL_BIN" "$HOME/.config/lazygit" "$(dirname "$STATE_FILE")"

# --- shared cfg-theme state file (default dark; bin/theme-toggle.sh flips it) --
if [ ! -f "$STATE_FILE" ]; then
  printf 'dark\n' > "$STATE_FILE"
  info "wrote default $STATE_FILE (dark)"
fi

# --- tmux plugins (clone if missing) -------------------------------------------
clone_plugin() { # <repo-url> <dir-name>
  local url="$1" name="$2" dest="$PLUGINS_DIR/$2"
  if [ -d "$dest/.git" ]; then info "tmux plugin present: $name"; else
    info "cloning tmux plugin: $name ..."
    git clone --depth 1 "$url" "$dest" || die "failed to clone $url"
  fi
}
clone_plugin https://github.com/tmux-plugins/tmux-resurrect tmux-resurrect
clone_plugin https://github.com/tmux-plugins/tmux-continuum tmux-continuum

# --- Debian-side configs: symlink into the repo ---------------
link() { # <target> <link-path>
  local tgt="$1" l="$2"
  mkdir -p "$(dirname "$l")"
  if [ -e "$l" ] && [ ! -L "$l" ]; then
    local bk="$l.bak.$(date +%Y%m%d-%H%M%S)"
    mv "$l" "$bk"; info "backed up existing $l -> $bk"
  fi
  ln -sfn "$tgt" "$l"
  info "symlinked $l -> $tgt"
}
link "$CFG_DIR/nvim" "$NVIM_CONFIG"
link "$CFG_DIR/tmux/.tmux.conf" "$HOME/.tmux.conf"
link "$CFG_DIR/claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"

# --- zsh: source the repo zshrc from ~/.zshrc; add the oh-my-zsh plugins -------
if [ -f "$HOME/.zshrc" ] && ! grep -q "cfg/zsh/.zshrc" "$HOME/.zshrc"; then
  printf '\n# Settings from the cfg repo\nsource "%s/zsh/.zshrc"\n' "$CFG_DIR" >> "$HOME/.zshrc"
  info "appended the cfg zsh supplement to ~/.zshrc"
fi
if [ -d "$HOME/.oh-my-zsh" ]; then
  ZSH_PLUGINS_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins"
  mkdir -p "$ZSH_PLUGINS_DIR"
  for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
    if [ -d "$ZSH_PLUGINS_DIR/$plugin" ]; then info "zsh plugin present: $plugin"; else
      info "cloning zsh plugin: $plugin ..."
      git clone --depth 1 "https://github.com/zsh-users/$plugin" "$ZSH_PLUGINS_DIR/$plugin" || die "failed to clone $plugin"
    fi
  done
fi

# --- install helper scripts to ~/.local/bin ------------------------------------
install_bin() { # <src>
  local name; name="$(basename "$1")"
  cp -f "$1" "$LOCAL_BIN/$name" && chmod +x "$LOCAL_BIN/$name"
  info "installed $LOCAL_BIN/$name"
}
install_bin "$CFG_DIR/bin/open-alacritty-config.sh"
install_bin "$CFG_DIR/bin/theme-toggle.sh"
install_bin "$CFG_DIR/bin/bell-toggle.sh"
install_bin "$CFG_DIR/bin/tmux-claude-save"
install_bin "$CFG_DIR/bin/claude-restore"
install_bin "$CFG_DIR/bin/tmux-snapshot-save"
install_bin "$CFG_DIR/bin/tmux-snapshot-restore"
install_bin "$CFG_DIR/bin/pr-review-open"
install_bin "$CFG_DIR/bin/pr-review-clean"

# --- tmux status fragments (dark/light), sourced by .tmux.conf on cfg-theme ----
link "$CFG_DIR/tmux/.tmux-dark.conf" "$HOME/.tmux-dark.conf"
link "$CFG_DIR/tmux/.tmux-light.conf" "$HOME/.tmux-light.conf"

# --- lazygit config (symlinked; theme-toggle.sh repoints this between
#     config.yml (dark) and config-light.yml based on cfg-theme) ---------------
LG_CFG_NAME="config.yml"
[ "$(cat "$STATE_FILE" 2>/dev/null)" = "light" ] && LG_CFG_NAME="config-light.yml"
link "$CFG_DIR/lazygit/${LG_CFG_NAME}" "$HOME/.config/lazygit/config.yml"

# --- Alacritty config (Windows side) --------------------------------------------
# Both dark (base.toml) and light (base-light.toml) bases are deployed; the
# active one follows the cfg-theme state file (bin/theme-toggle.sh flips it).
# Alacritty runs on Windows and cannot follow Linux symlinks, so the files are copies.
winuser="$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r\n')"
ALA_DIR="/mnt/c/Users/${winuser}/AppData/Roaming/alacritty"
mkdir -p "$ALA_DIR"
cp -f "$CFG_DIR/alacritty/base-light.toml" "$ALA_DIR/base-light.toml"
ALA_BASE_SRC="$CFG_DIR/alacritty/base.toml"
[ "$(cat "$STATE_FILE" 2>/dev/null)" = "light" ] && ALA_BASE_SRC="$CFG_DIR/alacritty/base-light.toml"
cp -f "$ALA_BASE_SRC" "$ALA_DIR/base.toml"
cp -f "$CFG_DIR/alacritty/bindings-wsl.toml" "$ALA_DIR/bindings-wsl.toml"
cp -f "$CFG_DIR/alacritty/bell-wsl.toml" "$ALA_DIR/bell-wsl.toml"
info "copied base/bindings/bell files to $ALA_DIR (active: $(basename "$ALA_BASE_SRC"))"

# Alacritty expands ~ to %USERPROFILE%; the paths use backslashes.
ALA_TOP="$ALA_DIR/alacritty.toml"
cat > "$ALA_TOP" <<'EOF'
# Generated by setup.sh. Edits here are live and not tracked by git.
[general]
import = [
  "~\\AppData\\Roaming\\alacritty\\base.toml",
  "~\\AppData\\Roaming\\alacritty\\bindings-wsl.toml",
  "~\\AppData\\Roaming\\alacritty\\bell-wsl.toml",
]
EOF
info "generated $ALA_TOP"

# --- Claude Code: bell hook (rings when no background agent runs) and the ANSI
#     theme that matches cfg-theme (bin/theme-toggle.sh keeps it in sync) ------
CC_SETTINGS="$HOME/.claude/settings.json"
link "$CFG_DIR/claude/hooks/claude-bell.sh" "$HOME/.claude/hooks/claude-bell.sh"
link "$CFG_DIR/claude/hooks/pr-review-hook.py" "$HOME/.claude/hooks/pr-review-hook.py"
link "$CFG_DIR/claude/hooks/tmux-window-name.sh" "$HOME/.claude/hooks/tmux-window-name.sh"
# Memory and settings.json are copies. Files that exist already stay unchanged.
# claude/memory/home goes to the Claude Code project of $HOME, and
# claude/memory/nvim-config to the project of ~/.config/nvim.
cc_project() { printf '%s' "$1" | sed 's|[/.]|-|g'; }
for pair in "home:$HOME" "nvim-config:$NVIM_CONFIG"; do
  mem="$CFG_DIR/claude/memory/${pair%%:*}"
  [ -d "$mem" ] || continue
  cc_mem="$HOME/.claude/projects/$(cc_project "${pair#*:}")/memory"
  mkdir -p "$cc_mem" && cp -n "$mem"/*.md "$cc_mem/" 2>/dev/null || true
done
info "restored Claude Code memory into ~/.claude/projects (existing files kept)"
[ -f "$CC_SETTINGS" ] || cp "$CFG_DIR/claude/settings.json" "$CC_SETTINGS"
if command -v jq >/dev/null 2>&1; then
  [ -f "$CC_SETTINGS" ] || printf '{}\n' > "$CC_SETTINGS"
  cc_theme="$(cat "$STATE_FILE" 2>/dev/null || echo dark)-ansi"
  cc_tmp="$(mktemp)"
  if jq --arg t "$cc_theme" --slurpfile snip "$CFG_DIR/claude/settings-snippet.json" '
      $snip[0] as $s
      | .theme = $t
      | .preferredNotifChannel = $s.preferredNotifChannel
      | reduce ($s.hooks | to_entries[]) as $e (.;
          [$e.value[].hooks[].command] as $cmds
          | .hooks[$e.key] = ([(.hooks[$e.key] // [])[] | select(any(.hooks[]?; .command as $c | $cmds | index($c)) | not)] + $e.value))
    ' "$CC_SETTINGS" > "$cc_tmp"; then
    cat "$cc_tmp" > "$CC_SETTINGS"
    info "merged claude/settings-snippet.json into $CC_SETTINGS (theme: $cc_theme)"
  else
    info "could not parse $CC_SETTINGS — left it unchanged."
  fi
  rm -f "$cc_tmp"
else
  info "note: jq not on PATH — skipped merging claude/settings-snippet.json into $CC_SETTINGS."
fi

# --- nvim plugin bootstrap (lazy.nvim installs plugins + builds fzf-native) ---
info "installing nvim plugins at the versions in lazy-lock.json ..."
nvim --headless "+Lazy! restore" +qa 2>/dev/null || info "nvim headless restore returned non-zero — run :Lazy restore inside nvim if plugins look absent."

# --- remaining manual steps ----------------------------------------------------
bold "WSL setup complete. Remaining MANUAL steps:"
echo "  1. (Re)start Alacritty on Windows; it reads %APPDATA%\\alacritty\\alacritty.toml."
echo "  2. In a WSL tmux session: tmux source-file ~/.tmux.conf  (to pick up the prefix)."
echo "  3. Open nvim once and run :Lazy sync if the checks complained."
echo "  4. In ~/.zshrc set: plugins=(git sudo extract z zsh-autosuggestions zsh-syntax-highlighting)"

bold "Done. Verify:"
echo "  tmux ls                       # tmux sessions (after first launch)"
echo "  tmux show -g prefix           # expect: M-Space"
echo "  readlink ~/.config/nvim ~/.tmux.conf  # -> points into the cfg repo"