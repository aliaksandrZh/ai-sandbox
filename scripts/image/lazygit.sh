#!/usr/bin/env bash
# lazygit — pinned GitHub release from build.lazygit_version ('' = latest),
# checksum-verified. __LAZYGIT_VERSION__ is rendered by image-build.sh.
set -euo pipefail

VERSION="__LAZYGIT_VERSION__"
case "$(dpkg --print-architecture)" in
  amd64) ARCH=x86_64 ;;
  arm64) ARCH=arm64 ;;
  *) echo "unsupported architecture for lazygit" >&2; exit 1 ;;
esac

if [ -z "$VERSION" ]; then
  VERSION=$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest \
    | grep -oP '"tag_name":\s*"v\K[0-9.]+')
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
# lazygit names its assets lowercase (linux_x86_64) — unlike lazydocker (Linux_x86_64)
ASSET="lazygit_${VERSION}_linux_${ARCH}.tar.gz"
curl -fsSL "https://github.com/jesseduffield/lazygit/releases/download/v${VERSION}/${ASSET}" -o "$TMP/$ASSET"
curl -fsSL "https://github.com/jesseduffield/lazygit/releases/download/v${VERSION}/checksums.txt" -o "$TMP/checksums.txt"
grep " ${ASSET}\$" "$TMP/checksums.txt" | (cd "$TMP" && sha256sum -c -)
tar -xzf "$TMP/$ASSET" -C /usr/local/bin lazygit
lazygit --version
