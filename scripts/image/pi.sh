#!/usr/bin/env bash
# Pi agent — the internals are the User's (ADR-0001: the agent, its version and
# its auth are the User's business inside each VM, never baked by this repo).
# Runs as root inside the build VM; if the install must land in azh's home,
# use `sudo -u azh …`.
set -euo pipefail

azh() { sudo -u azh env HOME=/home/azh bash -lc "$*"; }

azh 'setsid sh -c "curl -fsSL https://pi.dev/install.sh | sh" </dev/null'
azh 'echo "export PATH=/home/azh/.pi/agent/bin:\$PATH" >> /home/azh/.profile'

azh pi install npm:modern-web-guidance
azh pi install npm:pi-subagents
azh pi install npm:pi-web-access