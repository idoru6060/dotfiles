#!/usr/bin/env bash
# install.sh — symlink configs from this repo into ~/.config.
# Idempotent: re-running updates symlinks in place. Pre-existing real files
# get moved to <path>.bak.<timestamp> rather than overwritten.

set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
STAMP="$(date +%Y%m%d-%H%M%S)"

# src (relative to repo)    →    dest (absolute)
LINKS=(
    "emacs/init.el           $CONFIG/emacs/init.el"
    "emacs/early-init.el     $CONFIG/emacs/early-init.el"
    "emacs/my-functions.el   $CONFIG/emacs/my-functions.el"
    "emacs/themes            $CONFIG/emacs/themes"
    "fish/config.fish        $CONFIG/fish/config.fish"
    "starship/starship.toml  $CONFIG/starship.toml"
    "tmux/tmux.conf          $CONFIG/tmux/tmux.conf"
    "kak/kakrc               $CONFIG/kak/kakrc"
    "niri/cfg/keybinds.kdl   $CONFIG/niri/keybinds.kdl"
    "mango/keybindings.conf  $CONFIG/mango/keybindings.conf"
    "zsh/zshrc               $HOME/.zshrc"
    "zsh/zshrc_local         $HOME/.zshrc_local"
    "sbcl/sbclrc             $HOME/.sbclrc"
    "scripts/bandcamp-play   $HOME/.local/bin/bandcamp-play"
    "scripts/bandcamp-sort   $HOME/.local/bin/bandcamp-sort"
    "scripts/bandcamp-unpack $HOME/.local/bin/bandcamp-unpack"
    "scripts/isolate         $HOME/.local/bin/isolate"
)

link_one() {
    local src="$DOTFILES/$1"
    local dest="$2"

    if [[ ! -e $src ]]; then
        echo "  skip   $1 (missing in repo)"
        return
    fi

    mkdir -p "$(dirname "$dest")"

    if [[ -L $dest ]]; then
        local current
        current="$(readlink "$dest")"
        if [[ $current == "$src" ]]; then
            echo "  ok     $dest"
            return
        fi
        echo "  relink $dest (was → $current)"
        ln -sfn "$src" "$dest"
        return
    fi

    if [[ -e $dest ]]; then
        local backup="$dest.bak.$STAMP"
        echo "  backup $dest → $backup"
        mv "$dest" "$backup"
    fi

    echo "  link   $dest → $src"
    ln -s "$src" "$dest"
}

echo "Installing dotfiles from $DOTFILES into $CONFIG"
for entry in "${LINKS[@]}"; do
    # shellcheck disable=SC2086
    set -- $entry
    link_one "$1" "$2"
done
echo "Done."
