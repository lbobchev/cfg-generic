export EDITOR='nvim'
export VISUAL='nvim'

export KEYTIMEOUT=1
bindkey -v

# Tab accepts the inline autosuggestion (zsh-autosuggestions) when one is
# visible; otherwise falls back to completion (fzf's if loaded — source this
# file AFTER `eval "$(fzf --zsh)"` so this binding owns Tab).
tab-accept-or-complete() {
  if [[ -n "$POSTDISPLAY" ]]; then
    zle autosuggest-accept
  elif (( $+widgets[fzf-completion] )); then
    zle fzf-completion
  else
    zle expand-or-complete
  fi
}
zle -N tab-accept-or-complete
bindkey '^I' tab-accept-or-complete
# Keep zsh-autosuggestions from wrapping this widget — its wrapper clears
# POSTDISPLAY before invoking the original, making the check above always false.
ZSH_AUTOSUGGEST_IGNORE_WIDGETS+=(tab-accept-or-complete)

# In the fzf Ctrl+R history popup, Tab accepts the highlighted entry
# (fzf's default Tab there is multi-select toggle, which does nothing useful).
export FZF_CTRL_R_OPTS="--bind=tab:accept"

# Monochrome prompt: current dir + git branch + dirty marker + prompt char.
ZSH_THEME_GIT_PROMPT_PREFIX=" ("
ZSH_THEME_GIT_PROMPT_SUFFIX=")"
ZSH_THEME_GIT_PROMPT_DIRTY="*"
ZSH_THEME_GIT_PROMPT_CLEAN=""
PROMPT='%~$(git_prompt_info) %# '
RPROMPT=''

# Remove all remaining colors from the shell. Both plugins are loaded by
# oh-my-zsh (plugins=() in ~/.zshrc) BEFORE this file runs, but they re-read
# their state at paint time, so overriding here neutralises them:
#  - zsh-syntax-highlighting: stop painting commands green/red/etc.
ZSH_HIGHLIGHT_HIGHLIGHTERS=()
#  - zsh-autosuggestions: dim grey (bright-black) inline suggestions instead of
#    stark plain white, matching the soft-neutral-gray terminal palette.
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'

# Disable ls/dir listing colors (oh-my-zsh aliases ls to `ls --color=tty`),
# so directories and files no longer show purple/colored.
unalias ls 2>/dev/null || true
alias ls='ls --color=never'
unset LS_COLORS

# .NET SDK in ~/.dotnet (dotnet-install.sh) and user scripts in ~/.local/bin
export DOTNET_ROOT=$HOME/.dotnet
export PATH="$HOME/.local/bin:$PATH:$HOME/.dotnet"
export SSL_CERT_DIR="$HOME/.aspnet/dev-certs/trust:/usr/lib/ssl/certs"

# Node through nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

# Raise the Node heap limit for large frontend builds
export NODE_OPTIONS=--max-old-space-size=8192

# Let Node trust the system CA bundle (needed behind a TLS-intercepting proxy)
export NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt

