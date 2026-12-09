#!/usr/bin/env bash
#
# One-off staging copy of host material into a running VM (ADR-0001: no standing
# host↔VM channel — the copy lands on the VM's own disk and the host side of it
# can change freely afterwards).
#
#   scripts/vm-copy.sh <name> <host-path> <vm-path>
#
set -euo pipefail
source "$(dirname "$0")/lib.sh"

[ $# -eq 3 ] || die "usage: vm-copy.sh <name> <host-path> <vm-path>"
NAME="$1" HOST_PATH="$2" VM_PATH="$3"

require_vm "$NAME"
ensure_declared_vm "$NAME"
[ -e "$HOST_PATH" ] || die "host path '$HOST_PATH' does not exist"
incus list --format csv -c ns "$NAME" | grep -q ",RUNNING" || die "VM '$NAME' is not running"

echo "» copying $HOST_PATH → $NAME:$VM_PATH"
vm_copy_in "$NAME" "$(python3 scripts/cfg.py get defaults.user azh)" "$HOST_PATH" "$VM_PATH"
echo "» done"
