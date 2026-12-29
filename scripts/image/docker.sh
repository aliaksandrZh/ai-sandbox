#!/usr/bin/env bash
# The VM's own private Docker daemon (ADR-0001). __DOCKER_PIN__ ('' = no pin)
# is rendered by image-build.sh, never committed.
set -euo pipefail

apt-get update -qq
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo $VERSION_CODENAME) stable" > /etc/apt/sources.list.d/docker.list
apt-get update -qq

SPECS="docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin"
# __DOCKER_PIN__ is a placeholder rendered to '' or a quoted pin by
# image-build.sh before this script ever runs.
# shellcheck disable=SC2157
if [ -n "__DOCKER_PIN__" ]; then
  SPECS="${SPECS//docker-ce/docker-ce=__DOCKER_PIN__}"
  SPECS="${SPECS//docker-ce-cli/docker-ce-cli=__DOCKER_PIN__}"
fi
apt-get install -y -qq $SPECS

systemctl enable docker.service >/dev/null 2>&1
