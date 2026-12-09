#!/usr/bin/env bash
# Node.js 26
set -euo pipefail

curl -fsSL https://deb.nodesource.com/setup_26.x | bash - >/dev/null
apt-get install -y -qq nodejs
