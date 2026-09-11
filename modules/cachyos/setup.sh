#!/usr/bin/env bash
# Runs once after this module's packages are installed and its files are linked.
set -euo pipefail

sudo systemctl enable ananicy-cpp.service bpftune.service dmemcg-booster-system.service cachyos-rate-mirrors.timer
systemctl --user enable dmemcg-booster-user.service
