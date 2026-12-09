#!/usr/bin/env bash
# The VM user (ADR-0001: unprivileged account with sudo INSIDE the VM only).
# It MUST take the stock user's uid (1000): virtiofs Reference mounts pass host
# uid through, and host files are owned by the host's uid-1000 user — a VM user
# at any other uid could not read its own mounts. The stock `ubuntu` user is
# removed; the image has exactly one user: azh. (docker.sh runs first — the
# `docker` group must exist.)
set -euo pipefail

if id ubuntu >/dev/null 2>&1; then
  userdel -r ubuntu
fi
if ! id azh >/dev/null 2>&1; then
  useradd -m -u 1000 -s /bin/bash azh
fi
echo "azh ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/90-azh
chmod 0440 /etc/sudoers.d/90-azh
usermod -aG docker azh
