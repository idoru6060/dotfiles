#!/usr/bin/env bash
# Runs once after this module's packages are installed and its files are linked.
set -euo pipefail

systemctl --user enable pipewire.socket pipewire-pulse.socket wireplumber.service
