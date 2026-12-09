#!/usr/bin/env bash
#
# Attaches a readonly Reference mount to an existing VM (ADR-0001: grant-read
# into host files — declare it deliberately, never over secrets-bearing paths;
# builds happen on the VM-internal clone, not on the mount).
#
#   scripts/vm-mount.sh <name> <host-path> <vm-path> [--save]
#
# The device attaches immediately (hot-added to a running VM; if the hot-add
# fails, stop and start the VM). Without --save it is a one-off attach;
# with --save the declaration joins config.json so future provisioning
# reproduces it.
#
set -euo pipefail
source "$(dirname "$0")/lib.sh"

SAVE=false
ARGS=()
for a in "$@"; do
  case "$a" in
    --save) SAVE=true ;;
    *) ARGS+=("$a") ;;
  esac
done
[ "${#ARGS[@]}" -eq 3 ] || die "usage: vm-mount.sh <name> <host-path> <vm-path> [--save]"
NAME="${ARGS[0]}" HOST_PATH="${ARGS[1]}" VM_PATH="${ARGS[2]}"

require_vm "$NAME"
ensure_declared_vm "$NAME"
[ -e "$HOST_PATH" ] || die "host path '$HOST_PATH' does not exist"
case "$HOST_PATH" in
  "$HOME" | "$HOME/.*") die "refusing to mount the home directory or its hidden entries — mount a specific project directory" ;;
esac

DEV="mnt_$(sanitize_device_name "$(basename "$HOST_PATH")")"
incus config device list "$NAME" | grep -q "^$DEV:" && die "device '$DEV' already exists on $NAME"

echo "» attaching $HOST_PATH → $VM_PATH on $NAME (readonly)"
incus config device add "$NAME" "$DEV" disk source="$HOST_PATH" path="$VM_PATH" readonly=true \
  || die "hot-add failed — run: scripts/vm-stop.sh $NAME && scripts/vm-start.sh $NAME (the device is attached and appears at boot)"

if $SAVE; then
  python3 - "$NAME" "$HOST_PATH" "$VM_PATH" <<'PY'
import json, sys
name, host, vm = sys.argv[1:4]
cfg = json.load(open("config.json"))
cfg.setdefault("vms", {}).setdefault(name, {}).setdefault("mounts", [])
if {"host": host, "vm": vm} not in cfg["vms"][name]["mounts"]:
    cfg["vms"][name]["mounts"].append({"host": host, "vm": vm})
json.dump(cfg, open("config.json", "w"), indent=2, ensure_ascii=False)
open("config.json", "a").write("\n")
print(f"» saved to config.json (.vms.{name}.mounts)")
PY
else
  echo "» attached for this session only (use --save to record it in config.json)"
fi
