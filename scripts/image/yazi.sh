#!/usr/bin/env bash
# yazi — pinned GitHub release from build.yazi_version ('' = latest).
# yazi publishes no checksums.txt — the pin is the reproducibility mechanism
# (an unpinned build takes whatever the latest release ships at build time).
# __YAZI_VERSION__ is rendered by image-build.sh.
set -euo pipefail

VERSION="__YAZI_VERSION__"
case "$(dpkg --print-architecture)" in
  amd64) TRIPLE=x86_64-unknown-linux-gnu ;;
  arm64) TRIPLE=aarch64-unknown-linux-gnu ;;
  *) echo "unsupported architecture for yazi" >&2; exit 1 ;;
esac

if [ -z "$VERSION" ]; then
  # releases/latest redirects to /releases/tag/vX.Y.Z — the tag without
  # touching the GitHub API (rate-limited on CI runners).
  VERSION=$(curl -fsSL -o /dev/null -w '%{url_effective}' \
    https://github.com/sxyazi/yazi/releases/latest \
    | grep -oP 'tag/v\K[0-9.]+')
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
ASSET="yazi-${TRIPLE}.zip"
curl -fsSL "https://github.com/sxyazi/yazi/releases/download/v${VERSION}/${ASSET}" -o "$TMP/$ASSET"
unzip -q "$TMP/$ASSET" -d "$TMP"
install -m 755 "$TMP/yazi-${TRIPLE}/yazi" "$TMP/yazi-${TRIPLE}/ya" /usr/local/bin/
yazi --version
ya --version
