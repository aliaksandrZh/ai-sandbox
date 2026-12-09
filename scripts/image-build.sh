#!/usr/bin/env bash
#
# Builds and imports the Base image (ADR-0003): launches a stock
# images:ubuntu/24.04 build VM, runs scripts/image-install.sh inside it,
# verifies, stops, publishes as sandbox-base, disposes the build VM.
# Zero host-side dependencies beyond the incus CLI. Rebuilt deliberately
# and rarely.
#
# Optional pin: build.docker_ce_version in config.json (null = current
# docker-ce; the live version is recorded in the published description either way).
#
set -euo pipefail
source "$(dirname "$0")/lib.sh"
source scripts/cfg.env 2>/dev/null || true

BUILD_VM=sandbox-image-build
ALIAS="$(python3 scripts/cfg.py get defaults.image sandbox-base)"
DOCKER_PIN="$(python3 scripts/cfg.py get build.docker_ce_version '')"

require_incus

# The pin, if set, must look like an apt version (never a shell fragment).
if [ -n "$DOCKER_PIN" ]; then
  echo "$DOCKER_PIN" | grep -qE '^[0-9A-Za-z.+~:-]+$' \
    || die "build.docker_ce_version ('$DOCKER_PIN') contains characters an apt version cannot"
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Render the placeholders — the committed install script never carries config values.
sed -e "s/__DOCKER_PIN__/$DOCKER_PIN/g" scripts/image-install.sh > "$TMP/install.sh"

incus delete "$BUILD_VM" --force 2>/dev/null || true

echo "» launching build VM $BUILD_VM (images:ubuntu/24.04)"
incus launch images:ubuntu/24.04 "$BUILD_VM" --vm

echo "» waiting for the guest to boot…"
boot_wait=0
until [ "$(incus exec "$BUILD_VM" -- systemctl is-system-running 2>/dev/null || true)" = "running" ]; do
  sleep 5
  boot_wait=$((boot_wait + 5))
  [ "$boot_wait" -lt 300 ] || {
    echo "the build VM did not finish booting in 300s — console: incus console $BUILD_VM --show-log" >&2
    trap - EXIT
    exit 1
  }
done

echo "» installing docker-ce, node 26, git and the VM user (a few minutes over the network)…"
if ! incus exec "$BUILD_VM" -- bash -s < "$TMP/install.sh"; then
  echo "install failed inside the build VM — kept for inspection (incus exec $BUILD_VM -- bash)" >&2
  trap - EXIT
  exit 1
fi

echo "» verifying"
DOCKER_VER=$(incus exec "$BUILD_VM" -- docker version --format '{{.Server.Version}}') \
  || { echo "docker does not answer inside the build VM" >&2; trap - EXIT; exit 1; }
NODE_VER=$(incus exec "$BUILD_VM" -- node --version) \
  || { echo "node does not run inside the build VM" >&2; trap - EXIT; exit 1; }
incus exec "$BUILD_VM" -- git --version >/dev/null \
  || { echo "git is missing inside the build VM" >&2; trap - EXIT; exit 1; }
incus exec "$BUILD_VM" -- id azh >/dev/null \
  || { echo "the VM user azh is missing" >&2; trap - EXIT; exit 1; }
incus exec "$BUILD_VM" -- bash -c "sudo -n true" \
  || { echo "azh does not have passwordless sudo" >&2; trap - EXIT; exit 1; }

echo "» stopping and publishing as $ALIAS"
incus stop "$BUILD_VM" --timeout 120
incus publish "$BUILD_VM" \
  --alias "$ALIAS" \
  --reuse \
  description="Sandbox base (ADR-0003): Ubuntu 24.04, docker-ce $DOCKER_VER, node $NODE_VER, user azh + sudo (built $(date -u +%Y-%m-%dT%H:%MZ))"

incus delete "$BUILD_VM" --force 2>/dev/null || true

FP=$(incus image list --format csv -c f "$ALIAS" | head -n1)
echo "» done. Image fingerprint: $FP"
