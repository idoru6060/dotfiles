#!/usr/bin/env bash
# Runs once after this module's packages are installed and its files are linked.
set -euo pipefail

sudo systemctl enable NetworkManager.service systemd-resolved.service avahi-daemon.service ufw.service tailscaled.service sshd.service
echo "ufw: your old rules are in modules/system-etc/root/etc/ufw/ — review before 'sudo ufw enable'."
echo "tailscale: run 'sudo tailscale up' to log this machine in."
