#!/usr/bin/env bash
# Runs INSIDE the build VM (incus exec, fed via stdin by image-build.sh):
# installs docker-ce, Node.js 26, git and the VM user (azh, passwordless sudo).
# Nothing else is baked — no credentials, no registry mirror, no TCP listener
# (ADR-0003); Pi and its auth are the User's business inside each VM (ADR-0001).
#
# Placeholder (rendered by the outer script, never committed):
#   __DOCKER_PIN__ — the optional apt docker-ce version pin ('' = no pin)
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y -qq ca-certificates curl git openssh-server htop

# --- docker-ce (the VM's own private daemon; ADR-0001) ---
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo $VERSION_CODENAME) stable" > /etc/apt/sources.list.d/docker.list
apt-get update -qq

DOCKER_SPECS="docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin"
if [ -n "__DOCKER_PIN__" ]; then
  DOCKER_SPECS="${DOCKER_SPECS//docker-ce/docker-ce=__DOCKER_PIN__}"
  DOCKER_SPECS="${DOCKER_SPECS//docker-ce-cli/docker-ce-cli=__DOCKER_PIN__}"
fi
apt-get install -y -qq $DOCKER_SPECS

# --- the VM user (ADR-0001: unprivileged account with sudo INSIDE the VM only) ---
# The VM user MUST take the stock user's uid (1000): virtiofs Reference mounts
# pass host uid through, and host files are owned by the host's uid-1000 user —
# a VM user at any other uid could not read its own mounts. The stock `ubuntu`
# user is removed; this image has exactly one user: azh.
if id ubuntu >/dev/null 2>&1; then
  userdel -r ubuntu
fi
if ! id azh >/dev/null 2>&1; then
  useradd -m -u 1000 -s /bin/bash azh
fi
echo "azh ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/90-azh
chmod 0440 /etc/sudoers.d/90-azh
usermod -aG docker azh

systemctl enable ssh >/dev/null 2>&1 || true
systemctl enable docker.service >/dev/null 2>&1

# --- Node.js 26 ---
curl -fsSL https://deb.nodesource.com/setup_26.x | bash - >/dev/null
apt-get install -y -qq nodejs

# --- self-check: everything the VM contract promises answers before publishing ---
docker version --format "server {{.Server.Version}}"
node --version
git --version
[ "$(id -u azh)" = 1000 ] || { echo "azh must own uid 1000 (virtiofs mount ownership)" >&2; exit 1; }
sudo -u azh sudo -n true
