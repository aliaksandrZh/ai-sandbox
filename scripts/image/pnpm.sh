#!/usr/bin/env bash
# pnpm — pinned GitHub release from build.pnpm_version ('' = latest), installed
# for azh into $PNPM_HOME (the PATH entry is baked by zsh.sh, so the whole
# layout is declared in the repo, not produced by an installer's rc edits).
# The tarball carries a static launcher plus its runtime (dist/) — no Node
# needed. pnpm publishes no checksums.txt for these assets — the pin is the
# reproducibility mechanism, as for yazi. Runs after user.sh (azh must exist).
# __PNPM_VERSION__ is rendered by image-build.sh, never committed.
set -euo pipefail

VERSION="__PNPM_VERSION__"
PNPM_HOME=/home/azh/.local/share/pnpm

case "$(dpkg --print-architecture)" in
  amd64) ASSET=pnpm-linux-x64.tar.gz ;;
  arm64) ASSET=pnpm-linux-arm64.tar.gz ;;
  *) echo "unsupported architecture for pnpm" >&2; exit 1 ;;
esac

# An unpinned build takes the latest release straight from the stable
# /releases/latest/download/ URL — no GitHub API, no rate limit.
if [ -z "$VERSION" ]; then
  URL="https://github.com/pnpm/pnpm/releases/latest/download/${ASSET}"
else
  URL="https://github.com/pnpm/pnpm/releases/download/v${VERSION}/${ASSET}"
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
curl -fsSL "$URL" -o "$TMP/pnpm.tar.gz"
install -d -o azh -g azh -m 0755 "$PNPM_HOME/bin"
tar -xzf "$TMP/pnpm.tar.gz" -C "$TMP"
install -m 0755 -o azh -g azh "$TMP/pnpm" "$PNPM_HOME/pnpm"
rm -rf "$PNPM_HOME/dist"
cp -a "$TMP/dist" "$PNPM_HOME/dist"
chown -R azh:azh "$PNPM_HOME/dist"
ln -sfn ../pnpm "$PNPM_HOME/bin/pnpm"
sudo -u azh env HOME=/home/azh "$PNPM_HOME/bin/pnpm" --version
