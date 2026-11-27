# cfg - personal dotfiles

Config files for my dev environment on **Windows 11 + WSL Debian**.
Alacritty runs as a Windows app and opens `tmux` sessions in WSL.
Neovim, tmux, zsh, lazygit and Claude Code run inside WSL.

The installer **`setup.sh`** at the repo root wires everything. Run it in Debian bash inside WSL.

## Layout

| Path              | What it is                                              | Docs                          |
|-------------------|---------------------------------------------------------|-------------------------------|
| `setup.sh`        | WSL installer                                           | (header of the script)        |
| `alacritty/`      | Windows terminal: `base.toml`, `base-light.toml`, `bindings-wsl.toml`, `bell-wsl.toml` | see below |
| `bin/`            | Helper scripts: `open-alacritty-config.sh`, `theme-toggle.sh`, `bell-toggle.sh`, `tmux-claude-save`, `claude-restore`, `tmux-snapshot-save`, `tmux-snapshot-restore`, `pr-review-open`, `pr-review-clean` | -                             |
| `zsh/`            | Oh My Zsh supplement (`~/.zshrc` sources it)            | -                             |
| `lazygit/`        | LazyGit config (symlinked)                              | -                             |
| `claude/`         | Claude Code: global `CLAUDE.md`, general memory, `settings.json`, hooks, `settings-snippet.json` | see *Claude Code* below |
| `tmux/`           | `.tmux.conf`: prefix `Alt+Space`, truecolor, transparent background, **tmux-resurrect** and **tmux-continuum**, `clip.exe` clipboard | - |
| `nvim/`           | Neovim config: lazy.nvim, native `vim.lsp`, C#/.NET first | [`nvim/README.md`](nvim/README.md), [`nvim/SETUP.md`](nvim/SETUP.md) |

## New machine setup

Do the steps in this order. `setup.sh` does not install packages. It checks the prerequisites and stops if one is missing.

1. In Windows, install the terminal, the font and the Azure CLI.
   - Run `winget install Alacritty.Alacritty`.
   - Install the Cascadia Mono font. It ships with Windows Terminal and Visual Studio. You can also download it from https://github.com/microsoft/cascadia-code/releases.
   - Run `winget install Microsoft.AzureCLI`. WSL calls the Azure CLI for Windows.
2. Create the Windows launchers. Each launcher gets its own taskbar icon.
   - Copy `C:\Program Files\Alacritty\alacritty.exe` to `nvim.exe` and to `claude-dev.exe` in the same folder.
   - Pin a shortcut with this target: `"C:\Program Files\Alacritty\nvim.exe" -e wsl.exe -d Debian --cd ~ -- tmux new -A -s dev`
   - Pin a second shortcut with this target: `"C:\Program Files\Alacritty\claude-dev.exe" -e wsl.exe -d Debian --cd ~ -- tmux new -A -s claude`
3. In WSL Debian, install the packages.
   - Run `sudo apt install -y tmux zsh ripgrep fzf jq xsel git curl unzip build-essential lazygit`.
   - Install Neovim 0.11 or newer from the upstream tarball into `/usr/local`. The apt version is too old.
   - If your network uses a TLS-intercepting proxy, install its root CA. Copy the `.crt` file to `/usr/local/share/ca-certificates/`. Then run `sudo update-ca-certificates`.
4. Install zsh and Oh My Zsh.
   - Run the Oh My Zsh install script: `sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"`.
   - Run `chsh -s /usr/bin/zsh`. Log out and in again.
   - `setup.sh` adds the supplement line to `~/.zshrc` and clones the two plugins.
   - In `~/.zshrc`, set `plugins=(git sudo extract z zsh-autosuggestions zsh-syntax-highlighting)`.
5. Install the toolchains.
   - .NET: use `dotnet-install.sh` to install channels 9.0 and 10.0 into `~/.dotnet`.
   - Node: install nvm, then Node 24.
   - GitHub CLI: install `gh`, then run `gh auth login`.
   - Claude Code: run `curl -fsSL https://claude.ai/install.sh | bash`.
6. Configure git.
   - Run `git config --global user.name "<name>"` and `git config --global user.email "<email>"`.
   - Set a credential helper.
7. Clone the repo and run the installer: `git clone https://github.com/lbobchev/cfg-generic ~/cfg && ~/cfg/setup.sh`.
8. Optional: copy a custom bell sound to `%APPDATA%\alacritty\bell.wav`.

What `setup.sh` does:
- stops with an error if the kernel is not WSL
- clones the tmux plugins to `~/.local/share/tmux/plugins/{tmux-resurrect,tmux-continuum}`
- copies the helper scripts in `bin/` to `~/.local/bin`
- links `~/.config/nvim`, `~/.tmux.conf` and the lazygit config into the repo
- appends a `source` line for `zsh/.zshrc` to `~/.zshrc`, and clones `zsh-autosuggestions` and `zsh-syntax-highlighting` into the Oh My Zsh plugin folder
- copies `base.toml`, `base-light.toml`, `bindings-wsl.toml` and `bell-wsl.toml` to `%APPDATA%\alacritty`, because Windows Alacritty cannot follow Linux symlinks
- generates the top-level `alacritty.toml`, which imports `base.toml`, `bindings-wsl.toml` and `bell-wsl.toml`
- links `~/.claude/CLAUDE.md` and the hooks in `~/.claude/hooks/`, copies the memory files and `settings.json` (only if missing), and merges `claude/settings-snippet.json` into `~/.claude/settings.json` with `jq`
- bootstraps the Neovim plugins (`nvim --headless +Lazy!sync`)
- prints the remaining manual steps

## How the Alacritty config is split

Two full Alacritty configs drift apart. This repo uses small files and a generated entry point. Alacritty `import` merges the files in order, and arrays replace.

- `alacritty/base.toml`: shared settings (font Cascadia Mono, cursor, `startup_mode="Fullscreen"`, `opacity=0.85`). It has no `[keyboard]` section and no theme import.
- `alacritty/base-light.toml`: the light variant of `base.toml`. `bin/theme-toggle.sh` copies the active variant to `%APPDATA%\alacritty\base.toml`.
- `alacritty/bindings-wsl.toml`: the `[keyboard]` section. It uses `wsl -d debian -- bash -lc "..."`.
- `alacritty/bell-wsl.toml`: on a terminal bell, flash the window and play the Windows notification sound. It plays `%APPDATA%\alacritty\bell.wav` if that file exists, otherwise `Windows Proximity Notification.wav`. For a custom sound, copy a WAV file to that path (`Media.SoundPlayer` plays WAV only). **Ctrl+Shift+M** (`bin/bell-toggle.sh`) turns the sound off or on: while the flag file `%APPDATA%\alacritty\bell-muted` exists, the bell only flashes. Do not override `bell.command` in another file: Alacritty appends the `args` arrays of imported files, and the merged command fails.
- The generated `alacritty.toml` has only `[general] import = [base, bindings-wsl, bell-wsl]`. There is no theme import, so Alacritty uses its built-in default colors.

## Notable design choices

- **Alacritty** starts fullscreen with 0.85 opacity and built-in default colors. The config-edit hotkeys (`Ctrl+,`, `Ctrl+.` and `Ctrl+/`) open the alacritty and tmux configs in new tmux nvim windows through `bin/open-alacritty-config.sh`.
- **tmux** uses **tmux-resurrect** and **tmux-continuum** for session restore. See *Session restore* below. It also has truecolor passthrough and a transparent window background. Copy mode sends the yank to the Windows clipboard with `clip.exe`. The prefix `C-v` pastes it with `xsel`.
- **Neovim** uses **lazy.nvim** and the **native `vim.lsp`** API (no `nvim-lspconfig`). It is **C#/.NET first** (Roslyn, .NET 10, netcoredbg DAP). It also covers TypeScript, React, Angular, HTML, CSS, YAML, Bicep and Terraform. The leader key is `<Space>`. **telescope-fzf-native** adds the fzf operators `^ $ ' !` in the finders, and `<leader>fS` runs a glob grep. See [`nvim/SEARCH.md`](nvim/SEARCH.md).
- **Claude Code** rings the terminal bell when it stops and no background agent still runs (a `Stop` hook reads `background_tasks`; background shells do not count), and on permission prompts (`preferredNotifChannel: terminal_bell`). tmux marks the window, and Alacritty flashes and plays a sound. `bin/theme-toggle.sh` also sets the Claude Code theme to `light-ansi` or `dark-ansi`, because its `auto` detection gets no answer through tmux and ConPTY.
- **zsh** uses Oh My Zsh. `zsh/.zshrc` sets the editor, vim mode, the prompt, the .NET and Node environment, and the CA bundle for Node.

See [`nvim/README.md`](nvim/README.md) for the editor dependencies (.NET 10 SDK, Node.js and others).

## Claude Code

| Path | Live location | How it is kept in sync |
|---|---|---|
| `claude/CLAUDE.md` | `~/.claude/CLAUDE.md` | Symlink (`setup.sh`). Edits go straight to the repo. |
| `claude/hooks/claude-bell.sh` | `~/.claude/hooks/claude-bell.sh` | Symlink (`setup.sh`). |
| `claude/hooks/tmux-window-name.sh` | `~/.claude/hooks/tmux-window-name.sh` | Symlink (`setup.sh`). |
| `claude/memory/home/` | `~/.claude/projects/<key of $HOME>/memory/` | Copy. `setup.sh` copies the files and keeps files that exist. |
| `claude/memory/nvim-config/` | `~/.claude/projects/<key of ~/.config/nvim>/memory/` | Copy, as above. |
| `claude/settings.json` | `~/.claude/settings.json` | Copy. `setup.sh` uses it only when the live file does not exist, then merges `settings-snippet.json`. |

**Window names:** the `UserPromptSubmit` hook `tmux-window-name.sh` names the tmux window after the first prompt of a Claude Code session, in 2 to 5 kebab-case words (for example `fix-login-timeout`). It runs in the background, so the prompt is not delayed. `claude -p --model haiku` makes the name, with no hooks, no tools and no saved session. If the answer is not a kebab-case name, the hook uses the first words of the prompt. The hook renames only a window that tmux still names automatically (`automatic-rename` on). A window that you named, or that an earlier prompt named, keeps its name. Prompts that start with `/` do not name the window.

**Memory:** Claude Code keeps memory per project folder. The key is the folder path with `/` and `.` changed to `-`, for example `-home-<user>--config-nvim`. The repo has only general memories. Put rules that must apply in all folders into `claude/CLAUDE.md`. Never put secrets or company data in this repo: it is public.

Not in the repo:
- Credentials, history, sessions, caches and telemetry under `~/.claude`.
- `settings.local.json`: one-off permission rules for this machine.
- Plugins and marketplaces of a company. Add them to `~/.claude/settings.json` on that machine only.

## PR review windows

When any Claude Code session creates a pull request that you authored, a tmux window opens for the review. This applies to `az repos pr create` and `gh pr create` in any repository, and to MCP tools that create a PR. The session does not have to run inside tmux. It opens in the `dev` session, and its name is the Claude Code session name plus `-review`. If the session has no name, the window is `<work item>-<repo>-review`, for example `12345-api-review`.

How it works:
1. The `PostToolUse` hook `claude/hooks/pr-review-hook.py` sees the create command. Text that only mentions the command, for example in a heredoc or a commit message, does not count. The hook returns at once and starts a background worker.
2. The worker finds the new PR from the command output, or from your PRs created in the last 10 minutes, also when they are merged already. It gets the repository from the command flags, or from the git remote of the folder where the command ran. It skips PRs by other authors and CI runs (`BUILD_BUILDID`, `GITHUB_ACTIONS`).
3. `bin/pr-review-open` fetches the PR branch and the target branch. It uses the first full clone of the repository: `~/dev/<repo>`, then the folder where the PR was raised, then a partial clone of its own in `~/review/.clones/<repo>`. It creates two detached worktrees: `~/review/<repo>-pr<id>` and `~/review/<repo>-<target>`. It links `node_modules` from the clone, if present.
4. Neovim opens Diffview with the PR changes against the merge base. The PR side is a real file, so `gd`, `gr` and `K` work.

Keys in the review window:
- `<leader>ro`: open the target-branch file and the PR file side by side in a new tab. Both are real files, so LSP works on both sides.
- Diffview keys: `g?` shows them.

To review any PR by hand:

```bash
pr-review-open https://dev.azure.com/<org>/<project>/_git/<repo>/pullrequest/<id> [window-name]
pr-review-open https://github.com/<owner>/<repo>/pull/<n> [window-name] [local-repo]
```

Settings (environment variables): `PR_REVIEW_SRC` (clones, default `~/dev`), `PR_REVIEW_DIR` (worktrees, default `~/review`), `PR_REVIEW_SESSION` (default `dev`). The hook also reads `PR_REVIEW_ADO_ORG`, `PR_REVIEW_ADO_PROJECT`, `PR_REVIEW_ADO_REPOS` and `PR_REVIEW_GH_REPOS` (used only when the command and the git remote do not give the repository; empty by default), and `PR_REVIEW_REPO_SHORT` (short names for window names, for example `My.Backend=be My.Frontend=fe`). The log is `~/.local/state/pr-review/log`.

Cleanup: `bin/pr-review-clean` removes the review of each merged PR (ADO `completed`, GitHub `MERGED`). It closes the `-review` window and removes the PR worktree. It also removes a target-branch worktree that no review uses. A worktree with local changes stays.
- It runs in the background when a Claude Code session starts (`SessionStart` hook) and when a tmux client attaches. It runs at most every 5 minutes.
- To run it now: `pr-review-clean --force-now`.
- `pr-review-open` records each review in `~/.local/state/pr-review/worktrees/`. The cleanup uses only these records.

## Session restore

When the tmux server starts, for example after a reboot, `bin/tmux-snapshot-restore` restores the last snapshot. tmux-continuum has its own restore, but it skips the restore when two tmux clients start together, for example the `dev` and the `claude` Alacritty windows. So `@continuum-restore` is `off`. Both the `dev` and the `claude` sessions come back with their windows, panes and layouts.

- **Snapshots:** tmux-continuum saves every 10 minutes. A `client-detached` hook saves when a terminal window closes. Both run `bin/tmux-snapshot-save` (`@resurrect-save-script-path`). It skips the save while the tmux server is less than 2 minutes old, so a new, empty server does not replace the snapshot that it restores. It also lets only one save run at a time: two saves in the same second write to the same file, and tmux-resurrect then does not start the programs of the panes. `bin/tmux-snapshot-restore` removes duplicate lines from the snapshot before it restores.
- **Neovim:** tmux-resurrect starts plain `nvim` in each pane that ran Neovim. The `auto-session` plugin then opens the session of that folder: buffers, splits and tabs. It saves on exit, when a file opens or is written, when Neovim loses focus (`focus-events on` in tmux), and every minute. It does not save when only an empty buffer is open. Two Neovim panes in the same folder share one session.
- **Claude Code:** each save runs `bin/tmux-claude-save`. It writes the Claude Code session ID of each pane to `<snapshot>.claude.tsv`, next to the snapshot file. `claude-restore` reads the map of the snapshot that `last` points to. It reads the ID from `~/.claude/sessions/<pid>.json`, which Claude Code does not document. On restore, `bin/claude-restore` runs `claude --resume <id>`. If the pane has no ID, it runs `claude --continue` in a folder with old conversations, and plain `claude` otherwise.
- **Auto-save fix:** tmux-continuum adds its save call to `status-right` only when it sees one tmux client. It does not add it again when a running tmux sources the config (for example `theme-toggle.sh`). A `run-shell` line after `continuum.tmux` adds the call if it is missing. `run-shell` expands formats, so the line writes `##(`. Do not put the call in `status-right` directly.
- **PATH:** the tmux server does not read `.zshrc`, so `~/.local/bin` is not on its PATH. `tmux-claude-save` adds it, because `jq` can be there.

## Zsh setup

`zsh/.zshrc` is sourced from `~/.zshrc`. It sets `EDITOR` and `VISUAL`, enables vim mode with `KEYTIMEOUT=1`, and sets the prompt and the machine environment.

Make sure tmux uses zsh as the default shell. `tmux/.tmux.conf` sets `default-shell /usr/bin/zsh`. To apply it to a running server, run `tmux set -g default-shell /usr/bin/zsh`.
