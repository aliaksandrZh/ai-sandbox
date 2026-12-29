#!/usr/bin/env bash
# pnpm — pinned standalone release from build.pnpm_version ('' = latest),
# installed for azh into $PNPM_HOME (the PATH entry is baked by zsh.sh, so the
# whole layout is declared in the repo, not produced by an installer's rc
# edits). The standalone static binary needs no Node. pnpm publishes no
# checksums.txt for the standalone assets — the pin is the reproducibility
# mechanism, as for yazi. Runs after user.sh (azh must exist).
# __PNPM_VERSION__ is rendered by image-build.sh, never committed.
set -euo pipefail

VERSION="__PNPM_VERSION__"
PNPM_HOME=/home/azh/.local/share/pnpm

case "$(dpkg --print-architecture)" in
  amd64) ASSET=pnpm-linuxstatic-x64 ;;
  arm64) ASSET=pnpm-linuxstatic-arm64 ;;
  *) echo "unsupported architecture for pnpm" >&2; exit 1 ;;
esac

if [ -z "$VERSION" ]; then
  VERSION=$(curl -fsSL https://api.github.com/repos/pnpm/pnpm/releases/latest \
    | grep -oP '"tag_name":\s*"v\K[0-9.]+')
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
curl -fsSL "https://github.com/pnpm/pnpm/releases/download/v${VERSION}/${ASSET}" -o "$TMP/pnpm"
install -d -o azh -g azh -m 0755 "$PNPM_HOME/bin"
install -m 0755 -o azh -g azh "$TMP/pnpm" "$PNPM_HOME/pnpm"
ln -sfn ../pnpm "$PNPM_HOME/bin/pnpm"
"$PNPM_HOME/bin/pnpm" --version
