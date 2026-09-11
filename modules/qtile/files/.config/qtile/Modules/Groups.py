"""Workspaces (qtile calls them groups) and their switch/move bindings."""

from libqtile.config import Group, Key
from libqtile.lazy import lazy

from Modules.Settings import mod

groups = [Group(str(i)) for i in range(1, 10)]

group_keys = []
for group in groups:
    group_keys.extend(
        [
            Key(
                [mod],
                group.name,
                lazy.group[group.name].toscreen(),
                desc=f"Switch to workspace {group.name}",
            ),
            Key(
                [mod, "shift"],
                group.name,
                lazy.window.togroup(group.name, switch_group=True),
                desc=f"Move window to workspace {group.name}",
            ),
        ]
    )
