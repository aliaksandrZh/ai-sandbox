#!/usr/bin/env bash
#
# Provisions a Sandbox VM from its declaration in config.json (ADR-0001):
# create from the Base image with declared limits, apply mounts and copies,
# start, wait for the agent, inject the User's SSH key, run the declared
# copies. Idempotent about nothing: it refuses to touch an existing VM.
#
#   scripts/vm-new.sh <name>
#
set -euo pipefail
source "$(dirname "$0")/lib.sh"

NAME="${1:-}"
ensure_declared_vm "$NAME"
require_incus
incus list --format csv -c n | grep -qx "$NAME" && die "VM '$NAME' already exists — delete it first (scripts/vm-delete.sh)"

USER=$(python3 scripts/cfg.py vm "$NAME" | python3 -c 'import json,sys; print(json.load(sys.stdin)["user"])')
IMAGE=$(python3 scripts/cfg.py vm "$NAME" | python3 -c 'import json,sys; print(json.load(sys.stdin)["image"])')
CPU=$(python3 scripts/cfg.py vm "$NAME" | python3 -c 'import json,sys; print(json.load(sys.stdin)["cpu"])')
MEM=$(python3 scripts/cfg.py vm "$NAME" | python3 -c 'import json,sys; print(json.load(sys.stdin)["memory"])')
DISK=$(python3 scripts/cfg.py vm "$NAME" | python3 -c 'import json,sys; print(json.load(sys.stdin)["disk"])')
# image list has its own column set: 'f' (fingerprint) — unlike instance list's 'n'.
[ -n "$(incus image list --format csv -c f "$IMAGE" | head -n1)" ] || die "image '$IMAGE' not found — build it first (scripts/image-build.sh)"

echo "» creating $NAME ($IMAGE, ${CPU} cpu, $MEM, disk $DISK)"
incus create "$IMAGE" "$NAME" --vm \
  -c limits.cpu="$CPU" \
  -c limits.memory="$MEM" \
  -d root,size="$DISK"

# Mounts are applied while the VM is still stopped (no hot-plug questions).
while IFS=$'\t' read -r HOST_PATH VM_PATH; do
  [ -d "$HOST_PATH" ] || { echo "warning: mount source '$HOST_PATH' does not exist — skipped" >&2; continue; }
  DEV="mnt_$(sanitize_device_name "$(basename "$HOST_PATH")")"
  echo "» mount: $HOST_PATH → $VM_PATH (readonly, device $DEV)"
  incus config device add "$NAME" "$DEV" disk source="$HOST_PATH" path="$VM_PATH" readonly=true
done < <(python3 scripts/cfg.py mounts "$NAME")

echo "» starting"
incus start "$NAME"

echo "» waiting for the guest agent…"
boot_wait=0
until [ "$(incus exec "$NAME" -- systemctl is-system-running 2>/dev/null || true)" = "running" ]; do
  sleep 5
  boot_wait=$((boot_wait + 5))
  [ "$boot_wait" -lt 300 ] || die "the VM did not finish booting in 300s — console: incus console $NAME --show-log"
done

PUB=$(ssh_pub_key)
echo "» injecting the SSH key into ~$USER/.ssh/authorized_keys"
incus exec "$NAME" -- sh -c "mkdir -p /home/$USER/.ssh && chmod 700 /home/$USER/.ssh && cat >> /home/$USER/.ssh/authorized_keys" <<< "$PUB"
incus exec "$NAME" -- chown -R "$USER:$USER" "/home/$USER/.ssh"

while IFS=$'\t' read -r HOST_PATH VM_PATH; do
  [ -e "$HOST_PATH" ] || { echo "warning: copy source '$HOST_PATH' does not exist — skipped" >&2; continue; }
  echo "» copy: $HOST_PATH → $VM_PATH"
  vm_copy_in "$NAME" "$USER" "$HOST_PATH" "$VM_PATH"
done < <(python3 scripts/cfg.py copies "$NAME")

echo "» done. Connect with: scripts/vm-ssh.sh $NAME  (or ssh $USER@$(vm_ip "$NAME"))"
