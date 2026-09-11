#!/usr/bin/env bash
# Runs once after this module's packages are installed and its files are linked.
set -euo pipefail

command -v fish >/dev/null && sudo chsh -s "$(command -v fish)" "$USER"
