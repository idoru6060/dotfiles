#!/bin/bash
# mango session autostart.
#
# One rule here: noctalia owns the desktop. Bar, wallpaper, notifications,
# OSD, idle/lock, night light and the polkit agent all come from it, and are
# configured in ~/.config/noctalia/config.toml -- not here. Upstream's stack
# (waybar, swaync, swaybg, wlsunset, swayosd, xfce-polkit, blueman-applet,
# nm-applet, cliphist) was starting a second copy of every one of those, so
# it has been removed. Before adding any of them back, turn off the noctalia
# equivalent first -- two notification daemons race for the D-Bus name and
# two wallpaper daemons fight over the same output.

set +e

# Restart the portal so it doesn't inherit a stale session's state. The
# explicit -wlr launch is upstream's workaround for environments that don't
# activate it on their own; noctalia's screen recorder needs it up.
systemctl --user restart xdg-desktop-portal &
/usr/lib/xdg-desktop-portal-wlr >/dev/null 2>&1 &

# The desktop itself. Previously launched by hand every session, which is why
# a fresh login used to come up with upstream's bar and no noctalia.
noctalia -d >/dev/null 2>&1 &

# Input method.
fcitx5 --replace -d >/dev/null 2>&1 &

# Keep clipboard contents alive after the source window closes. This
# complements noctalia's clipboard history rather than duplicating it --
# noctalia stores what was copied, this stops the offer dying with the app.
wl-clip-persist --clipboard regular --reconnect-tries 0 >/dev/null 2>&1 &

# Don't blank or lock while audio is playing. noctalia's caffeine toggle is
# the manual half of this; this is the automatic half.
sway-audio-idle-inhibit >/dev/null 2>&1 &

# XWayland DPI. eDP-1 is 3200x2000 driven at scale 1, so X clients -- acme,
# mainly -- need this to come out legible. Matches QT_WAYLAND_FORCE_DPI in
# env.conf; change both together.
echo "Xft.dpi: 140" | xrdb -merge
