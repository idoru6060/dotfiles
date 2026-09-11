#!/usr/bin/env bash
# Runs once after this module's packages are installed and its files are linked.
set -euo pipefail

sudo systemctl enable docker.socket
sudo usermod -aG docker "$USER"
systemctl --user enable docker-desktop.service
