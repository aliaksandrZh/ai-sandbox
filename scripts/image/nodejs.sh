#!/usr/bin/env bash
# Node.js — major version from build.node_major_version ('' = 26).
# __NODE_MAJOR__ is rendered by image-build.sh, never committed.
set -euo pipefail

curl -fsSL https://deb.nodesource.com/setup___NODE_MAJOR__.x | bash - >/dev/null
apt-get install -y -qq nodejs
