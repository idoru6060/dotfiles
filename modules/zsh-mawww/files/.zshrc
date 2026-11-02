# ~/.zshrc — base shell setup. Plugins, completion and tool integrations
# live in ~/.zshrc_local, which is sourced at the end.

# Paths
export PATH="${HOME}/.local/bin:${HOME}/local/bin:${PATH}"
export MANPATH="${HOME}/local/share/man:${MANPATH}"
export LD_LIBRARY_PATH="${HOME}/local/lib:${LD_LIBRARY_PATH}"
export PYTHONPATH="${HOME}/local/lib/python:${PYTHONPATH}"

# Editor / pager
export EDITOR="emacsclient -nw"
export VISUAL="$EDITOR"
export PAGER=less
export LESS='-R -F -X -i -M'
command -v bat >/dev/null && export MANPAGER="sh -c 'col -bx | bat -l man -p'"

# Shell options
setopt EXTENDED_GLOB
unsetopt NO_MATCH          # unmatched globs pass through (like bash)
setopt AUTO_CD             # `foo/` cds into foo
setopt AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT   # `cd -N` / `dirs -v` stack
setopt INTERACTIVE_COMMENTS
setopt NO_BEEP
setopt LONG_LIST_JOBS NO_HUP NO_CHECK_JOBS
setopt PROMPT_SUBST

# Keybindings (emacs style)
bindkey -e
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^x^e' edit-command-line                  # edit the line in $EDITOR
bindkey '^[[1;5C' forward-word                    # ctrl-right
bindkey '^[[1;5D' backward-word                   # ctrl-left
bindkey '^[[H'  beginning-of-line                 # home
bindkey '^[[F'  end-of-line                       # end
bindkey '^[[3~' delete-char                       # delete
bindkey '^[[3;5~' kill-word                       # ctrl-delete
bindkey '^[[Z'  reverse-menu-complete             # shift-tab
# Make ctrl-w stop at path separators instead of eating the whole path
WORDCHARS=${WORDCHARS//[\/.-]/}

# LS_COLORS (used by completion colors, lsd, eza)
command -v dircolors >/dev/null && eval "$(dircolors -b)"

# Aliases
if command -v lsd >/dev/null; then
  alias ls='lsd'
  alias ll='lsd -l'
  alias la='lsd -lA'
  alias lt='lsd --tree --depth 2'
fi
command -v bat >/dev/null && alias cat='bat --paging=never'
alias grep='grep --color=auto'
alias ..='cd ..'
alias ...='cd ../..'
alias mkdir='mkdir -p'
alias kk='kitten quick-access-terminal'

# Suffix aliases
alias -s -- pdf=zathura
alias -s -- git='git clone'

[ -f ~/.zshrc_local ] && source ~/.zshrc_local
