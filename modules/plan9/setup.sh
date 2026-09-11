#!/usr/bin/env bash
# Runs once after this module's packages are installed and its files are linked.
set -euo pipefail

here="$(dirname "$0")"
sudo install -Dm644 "$here/root/etc/udev/rules.d/72-acme-mouse.rules" /etc/udev/rules.d/72-acme-mouse.rules
sudo udevadm control --reload && sudo udevadm trigger
systemctl --user daemon-reload && systemctl --user enable --now acme-mouse.service
echo "sshd drop-in for 9front is in $here/root/etc/ssh/ — copy it over if you still need it."
