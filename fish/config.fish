source /usr/share/cachyos-fish-config/cachyos-config.fish

if command -q starship
    starship init fish | source
end
