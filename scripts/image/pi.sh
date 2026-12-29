#!/usr/bin/env bash
# Pi agent — the internals are the User's (ADR-0001: the agent, its version and
# its auth are the User's business inside each VM, never baked by this repo).
# Runs as root inside the build VM; if the install must land in azh's home,
# use `sudo -u azh …`.
set -euo pipefail

# The function is invoked locally; only its body goes through sudo.
# shellcheck disable=SC2032,SC2033
azh() { sudo -u azh env HOME=/home/azh bash -lc "$*"; }

azh 'setsid sh -c "curl -fsSL https://pi.dev/install.sh | sh" </dev/null'
azh 'echo "export PATH=/home/azh/.pi/agent/bin:\$PATH" >> /home/azh/.profile'

azh pi install npm:modern-web-guidance
azh pi install npm:pi-subagents
azh pi install npm:pi-web-access
azh pi install npm:pi-playwright
azh pi install npm:pi-hermes-memory

azh 'npx -y playwright install chromium </dev/null'

# Engineering skills (vercel-labs/skills CLI, headless): all skills from
# mattpocock/skills/skills/engineering into ~/.agents/skills/ (Agent Skills
# global path, which pi reads). -g = user-level, -y = skip prompts, npx -y =
# skip the "install package?" prompt. Requires node >= 22.20 in azh's PATH.
azh 'npx -y skills@latest add mattpocock/skills/skills/engineering -a pi -g -s "*" -y'

# Angular skills (angular/skills: angular-developer, angular-new-app).
azh 'npx -y skills@latest add https://github.com/angular/skills -a pi -g -s "*" -y'

# AGENTS.md and user extensions come from the User's pi repo (agent/AGENTS.md,
# agent/extensions/*) instead of being baked here. AGENTS.md is only written
# if absent — the file (and everything else in ~/.pi) is the User's.
PI_SRC=$(mktemp -d)
trap 'rm -rf "$PI_SRC"' EXIT
git clone -q --depth 1 https://github.com/aliaksandrZh/pi "$PI_SRC/pi" \
  || { echo "could not clone aliaksandrZh/pi" >&2; exit 1; }

if [ ! -e /home/azh/.pi/agent/AGENTS.md ]; then
  cp "$PI_SRC/pi/agent/AGENTS.md" /home/azh/.pi/agent/AGENTS.md \
    || { echo "AGENTS.md is missing in aliaksandrZh/pi" >&2; exit 1; }
  chown azh:azh /home/azh/.pi/agent/AGENTS.md
fi

mkdir -p /home/azh/.pi/agent/extensions
cp "$PI_SRC/pi/agent/extensions/"* /home/azh/.pi/agent/extensions/
chown -R azh:azh /home/azh/.pi/agent/extensions

