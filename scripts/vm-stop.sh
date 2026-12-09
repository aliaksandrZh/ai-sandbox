#!/usr/bin/env bash
# Stops a Sandbox VM.  scripts/vm-stop.sh <name>
set -euo pipefail
source "$(dirname "$0")/lib.sh"
NAME="${1:-}"
require_vm "$NAME"
require_incus
incus stop "$NAME" --timeout 120
echo "» $NAME stopped"
