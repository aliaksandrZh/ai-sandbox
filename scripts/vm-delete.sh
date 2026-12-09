#!/usr/bin/env bash
# Deletes a Sandbox VM and everything on it.  scripts/vm-delete.sh <name>
set -euo pipefail
source "$(dirname "$0")/lib.sh"
NAME="${1:-}"
require_vm "$NAME"
require_incus
echo "» deleting VM '$NAME' and ALL its data (no confirmation)"
read -r -p "type the VM name to confirm: " CONFIRM
[ "$CONFIRM" = "$NAME" ] || die "confirmation does not match — nothing deleted"
incus delete "$NAME" --force
echo "» $NAME deleted"
