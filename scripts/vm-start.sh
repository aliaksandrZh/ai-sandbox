#!/usr/bin/env bash
# Starts a Sandbox VM.  scripts/vm-start.sh <name>
set -euo pipefail
source "$(dirname "$0")/lib.sh"
NAME="${1:-}"
require_vm "$NAME"
require_incus
incus start "$NAME"
echo "» $NAME started — waiting for its address…"
wait_ip=0
until [ -n "$(vm_ip "$NAME")" ]; do
  sleep 2
  wait_ip=$((wait_ip + 2))
  [ "$wait_ip" -lt 120 ] || die "the VM did not acquire an IPv4 in 120s — check: incus list $NAME"
done
echo "» $NAME is up (ip: $(vm_ip "$NAME"))"
