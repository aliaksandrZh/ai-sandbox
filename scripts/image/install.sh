#!/usr/bin/env bash
# Runs INSIDE the build VM (pushed and invoked by image-build.sh). Orchestrates
# the per-dependency scripts next to it — one file, one dependency — then
# verifies the VM contract before the image is published (ADR-0003).
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
cd "$(dirname "$0")"

echo "» base packages"
apt-get update -qq
apt-get install -y -qq ca-certificates curl git openssh-server htop nano unzip

for step in docker.sh user.sh zsh.sh ssh.sh nodejs.sh pnpm.sh lazygit.sh lazydocker.sh yazi.sh gh.sh gitconfig.sh pi.sh; do
  echo "» ${step%.sh}"
  bash "./$step"
done

echo "» verifying"
docker version --format "server {{.Server.Version}}"
node --version
sudo -u azh env HOME=/home/azh /home/azh/.local/share/pnpm/bin/pnpm --version
lazygit --version
lazydocker --version
yazi --version
ya --version
nano --version
gh --version
git --version
[ "$(id -u azh)" = 1000 ] || { echo "azh must own uid 1000 (virtiofs mount ownership)" >&2; exit 1; }
sudo -u azh sudo -n true
systemctl is-enabled --quiet ssh
sudo -u azh env "XDG_RUNTIME_DIR=/run/user/$(id -u azh)" \
  systemctl --user is-active --quiet ssh-agent.service
[ -S "/run/user/$(id -u azh)/ssh-agent.socket" ] \
  || { echo "ssh-agent socket is missing" >&2; exit 1; }
