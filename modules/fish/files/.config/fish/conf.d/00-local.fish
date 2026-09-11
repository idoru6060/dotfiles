# Local overrides — kept OUTSIDE hobbyist-dotfiles so repo pulls never clobber them.
# Real file: ~/.config/fish-local.fish, symlinked into the rice's fish/conf.d/.

export PATH="$HOME/.local/bin:$PATH"

alias "ec=emacsclient -nw"

# inferno-os (386)
fish_add_path /home/winter/projects/inferno/inferno-os/Linux/386/bin
# inferno64 (amd64) — must win over the old 386 tree above
fish_add_path --prepend --move /home/winter/inferno64/Linux/amd64/bin
