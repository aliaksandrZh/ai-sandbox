#!/usr/bin/env bash
# SSH into a Sandbox VM as its VM user.  scripts/vm-ssh.sh <name> [extra ssh args…]
set -euo pipefail
source "$(dirname "$0")/lib.sh"
NAME="${1:-}"
require_vm "$NAME"
require_incus
shift
IP=$(vm_ip "$NAME")
[ -n "$IP" ] || die "VM '$NAME' has no IPv4 — is it running? (scripts/vm-start.sh $NAME)"
exec ssh -o StrictHostKeyChecking=accept-new "$@" "$(python3 scripts/cfg.py get defaults.user azh)@$IP"
