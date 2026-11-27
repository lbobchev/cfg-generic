---
name: windows-alacritty-fonts
description: "Windows Alacritty gotchas: DirectWrite font family names differ from Linux names, fonts load only at process start, imported files do not live-reload, and bell.command must stay in one file"
metadata:
  type: project
---

Alacritty runs on the Windows side (`%APPDATA%\alacritty\alacritty.toml`).

1. **Font family names differ per OS.** Nerd Fonts show a short name to Windows DirectWrite, for example `JetBrainsMono NF`. The long name `JetBrainsMono Nerd Font` works only with fontconfig on Linux.
2. **Alacritty loads the font list once, at process start.** A font installed while Alacritty runs stays invisible, also after a config reload. Restart the process.
3. **Imported files do not live-reload (Alacritty 0.16.1).** After you change an imported file, `touch` the top-level `alacritty.toml`.
4. **Never set `bell.command` in more than one file.** Alacritty merges imports by appending arrays, so the `args` join and the bell command fails silently.

The current font is Cascadia Mono, set in `alacritty/base.toml` and `base-light.toml`. A per-user font install needs no admin rights: copy the TTF files to `%LOCALAPPDATA%\Microsoft\Windows\Fonts` and add string values under `HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts`.

Related: [[cfg-repo-layout]]
