# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

source /usr/share/cachyos-zsh-config/cachyos-config.zsh

# ---- plan9port ------------------------------------------------------------
# $PLAN9 and $PATH are already set system-wide by /etc/profile.d/plan9.sh.

# oh-my-zsh's directories.zsh aliases 1-9 to `cd -N` for the directory stack,
# which shadows plan9port's `9` wrapper. That wrapper is how you reach the Plan 9
# versions of tools whose names collide with GNU ones: `9 grep`, `9 sed`, `9 ls`,
# `9 mk`. Take the name back; the dirstack alias is the less useful of the two.
unalias 9 2>/dev/null

# sam and 9term read $font through libdraw's initdraw(). acme does NOT: it hands
# libdraw its own compiled-in defaults (lucsans/euro.8, lucm/unicode.9), so the
# `p9` wrapper passes -f/-F to acme explicitly to keep this the one place to set
# the face. libdraw resolves /mnt/font paths by spawning fontsrv on demand, so
# nothing needs mounting - see fontsrv(4).
# Bump the number to resize: 20a is smaller, 28a larger.
export font=/mnt/font/GoMono/24a/font

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Go dev env
export PATH=$PATH:/usr/local/go/bin
export GOPATH=$HOME/go
export PATH=$PATH:$GOPATH/bin
