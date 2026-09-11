#!/usr/bin/env bash
# Runs once after this module's packages are installed and its files are linked.
set -euo pipefail

sudo systemctl enable fstrim.timer systemd-timesyncd.service systemd-oomd.service
xdg-user-dirs-update
