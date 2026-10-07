# CachyOS ships a base fish config; skip it on other distros (e.g. Gentoo)
if test -f /usr/share/cachyos-fish-config/cachyos-config.fish
    source /usr/share/cachyos-fish-config/cachyos-config.fish
end

# Default editor for git, sudoedit, systemd, etc.
set -gx EDITOR kak
set -gx VISUAL kak

# uv
fish_add_path "$HOME/.local/bin"

if command -q starship
    starship init fish | source
end
