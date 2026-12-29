#!/usr/bin/env bash
# lazydocker — pinned GitHub release from build.lazydocker_version ('' = latest),
# checksum-verified. __LAZYDOCKER_VERSION__ is rendered by image-build.sh.
set -euo pipefail

VERSION="__LAZYDOCKER_VERSION__"
case "$(dpkg --print-architecture)" in
  amd64) ARCH=x86_64 ;;
  arm64) ARCH=arm64 ;;
  *) echo "unsupported architecture for lazydocker" >&2; exit 1 ;;
esac

if [ -z "$VERSION" ]; then
  # releases/latest redirects to /releases/tag/vX.Y.Z — the tag without
  # touching the GitHub API (rate-limited on CI runners).
  VERSION=$(curl -fsSL -o /dev/null -w '%{url_effective}' \
    https://github.com/jesseduffield/lazydocker/releases/latest \
    | grep -oP 'tag/v\K[0-9.]+')
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
ASSET="lazydocker_${VERSION}_Linux_${ARCH}.tar.gz"
curl -fsSL "https://github.com/jesseduffield/lazydocker/releases/download/v${VERSION}/${ASSET}" -o "$TMP/$ASSET"
curl -fsSL "https://github.com/jesseduffield/lazydocker/releases/download/v${VERSION}/checksums.txt" -o "$TMP/checksums.txt"
grep " ${ASSET}\$" "$TMP/checksums.txt" | (cd "$TMP" && sha256sum -c -)
tar -xzf "$TMP/$ASSET" -C /usr/local/bin lazydocker
lazydocker --version
