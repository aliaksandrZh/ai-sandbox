#!/usr/bin/env bash
# Shows the Host wall's live ruleset (ADR-0002).  scripts/wall-status.sh
set -euo pipefail
source "$(dirname "$0")/lib.sh"
if ! sudo nft list table inet sandbox-wall >/dev/null 2>&1; then
  echo "no wall table — the bridge is stock (run scripts/wall-apply.sh to apply)"
  exit 0
fi
sudo nft list table inet sandbox-wall
