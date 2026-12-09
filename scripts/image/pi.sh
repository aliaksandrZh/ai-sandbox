#!/usr/bin/env bash
# Pi agent — the internals are the User's (ADR-0001: the agent, its version and
# its auth are the User's business inside each VM, never baked by this repo).
# Runs as root inside the build VM; if the install must land in azh's home,
# use `sudo -u azh …`.
set -euo pipefail

azh() { sudo -u azh env HOME=/home/azh bash -lc "$*"; }

azh 'setsid sh -c "curl -fsSL https://pi.dev/install.sh | sh" </dev/null'
azh 'echo "export PATH=/home/azh/.pi/agent/bin:\$PATH" >> /home/azh/.profile'

azh pi install npm:modern-web-guidance
azh pi install npm:pi-subagents
azh pi install npm:pi-web-access
azh pi install npm:pi-playwright

azh 'npx -y playwright install chromium </dev/null'

# Engineering skills (vercel-labs/skills CLI, headless): all skills from
# mattpocock/skills/skills/engineering into ~/.agents/skills/ (Agent Skills
# global path, which pi reads). -g = user-level, -y = skip prompts, npx -y =
# skip the "install package?" prompt. Requires node >= 22.20 in azh's PATH.
azh 'npx -y skills@latest add mattpocock/skills/skills/engineering -a pi -g -s "*" -y'

# Angular skills (angular/skills: angular-developer, angular-new-app).
azh 'npx -y skills@latest add https://github.com/angular/skills -a pi -g -s "*" -y'

# A place for the User's global instructions: <agent-dir>/AGENTS.md. Create the
# stub only if absent — the file (and everything else in ~/.pi) is the User's.
if [ ! -e /home/azh/.pi/agent/AGENTS.md ]; then
  cat > /home/azh/.pi/agent/AGENTS.md <<'EOF'
## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.
EOF
  chown azh:azh /home/azh/.pi/agent/AGENTS.md
fi