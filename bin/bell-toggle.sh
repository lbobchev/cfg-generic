#!/usr/bin/env bash
# bell-toggle -- turn the sound of the terminal bell on or off. The window flash
# stays. Bound to Ctrl+Shift+M (alacritty/bindings-wsl.toml).
#
# WSL only: the bell command in alacritty/bell-wsl.toml plays no sound while
# the flag file %APPDATA%\alacritty\bell-muted exists.
set -uo pipefail

if ! grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
  echo "bell-toggle: the bell sound is set up only for WSL." >&2
  exit 1
fi

winuser="$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r\n')"
flag="/mnt/c/Users/${winuser}/AppData/Roaming/alacritty/bell-muted"

if [ -e "$flag" ]; then
  rm -f "$flag"
  state="on"
else
  : > "$flag"
  state="off"
fi

if tmux info >/dev/null 2>&1; then
  tmux display-message "bell sound: ${state}" 2>/dev/null || true
fi
echo "Bell sound: ${state}."
