#!/usr/bin/env bash
#
# Removes the Host wall (ADR-0002): deletes the nftables table, the persisted
# ruleset and the include line. The bridge returns to its stock posture — every
# VM can reach host services and the LAN again.
#
#   scripts/wall-remove.sh         (asks for sudo)
#
set -euo pipefail
source "$(dirname "$0")/lib.sh"

sudo nft list table inet sandbox-wall >/dev/null 2>&1 && sudo nft delete table inet sandbox-wall
if sudo grep -q 'sandbox-wall.nft' /etc/nftables.conf 2>/dev/null; then
  sudo sed -i '/sandbox-wall.nft/d' /etc/nftables.conf
fi
sudo rm -f /etc/sandbox-wall.nft
echo "» wall removed — VMs can reach host services and the LAN again"
