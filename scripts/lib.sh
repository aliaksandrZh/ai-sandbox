#!/usr/bin/env bash
# Shared helpers for the sandbox scripts. Sourced, never executed:
#   source "$(dirname "$0")/lib.sh"
# Callers run from any directory: lib.sh cd's to the repo root (config.json and
# scripts/ live there) — ADR-0001.

cd_to_repo_root() {
  cd "$(dirname "${BASH_SOURCE[1]}")/.." || {
    echo "cannot find the repo root" >&2
    exit 1
  }
}
cd_to_repo_root

die() {
  echo "error: $*" >&2
  exit 1
}

require_incus() {
  command -v incus >/dev/null 2>&1 || die "incus is not installed"
  incus info >/dev/null 2>&1 || die "the incus daemon is unreachable (initialized? group membership?)"
}

require_vm() {
  [ -n "${1:-}" ] || die "usage: $0 <vm-name>"
  incus list --format csv -c n | grep -qx "$1" || die "VM '$1' does not exist (see: incus list)"
}

# The name IS what the User gives to vm-new — no separate declaration step: an
# undeclared name is recorded into config.json with an empty block (pure defaults)
# so the declaration always exists before any other script runs.
ensure_declared_vm() {
  [ -n "${1:-}" ] || die "usage: $0 <vm-name>"
  if ! python3 scripts/cfg.py vm "$1" >/dev/null 2>&1; then
    python3 - "$1" <<'PY'
import json, sys
cfg = json.load(open("config.json"))
cfg.setdefault("vms", {})[sys.argv[1]] = {}
json.dump(cfg, open("config.json", "w"), indent=2, ensure_ascii=False)
open("config.json", "a").write("\n")
PY
    echo "» '$1' declared in config.json (defaults: $(python3 scripts/cfg.py get defaults.cpu) cpu, $(python3 scripts/cfg.py get defaults.memory), disk $(python3 scripts/cfg.py get defaults.disk))"
  fi
}

vm_ip() {
  # incus's ipv4 column carries an interface annotation: "10.154.34.77 (enp5s0)"
  incus list --format csv -c ns4 "$1" | cut -d, -f4 | cut -d' ' -f1 | grep -v '^$' || true
}

# The User's public key to inject into a VM (ADR-0001: fail closed, never generate).
ssh_pub_key() {
  for f in ~/.ssh/id_ed25519.pub ~/.ssh/id_rsa.pub; do
    if [ -f "$f" ]; then
      cat "$f"
      return 0
    fi
  done
  die "no SSH public key found (~/.ssh/id_ed25519.pub or ~/.ssh/id_rsa.pub) — create one first (ssh-keygen), this script will not generate one"
}

sanitize_device_name() {
  echo "$1" | tr -c 'a-zA-Z0-9' '_' | cut -c1-40
}

# Copies host material into a VM so it lands EXACTLY at vm_path (regardless of
# the source's basename): incus file push -r preserves the source's basename and
# joins the target as <instance>/<path> (':' is reserved for remotes), so push
# into the target's parent and rename afterwards.
#   vm_copy_in <vm> <user> <host-path> <vm-path>
vm_copy_in() {
  local VM="$1" USER_="$2" HOST_PATH="$3" VM_PATH="$4"
  local VM_PARENT VM_BASE
  VM_PARENT=$(dirname "$VM_PATH")
  VM_BASE=$(basename "$HOST_PATH")
  incus exec "$VM" -- mkdir -p "$VM_PARENT"
  incus file push -r "$HOST_PATH" "$VM$VM_PARENT/"
  incus exec "$VM" -- mv "$VM_PARENT/$VM_BASE" "$VM_PATH"
  incus exec "$VM" -- chown -R "$USER_:$USER_" "$VM_PATH"
}
