# The Base image: built inside a throwaway build VM

Every Sandbox VM boots from one Base image (`sandbox-base`: Ubuntu 24.04 with
docker-ce, Node.js 26 (system-wide, straight from the NodeSource repo — no nvm:
nvm is per-user and a login-shell artifact, which made image-build checks
fragile; a user who wants a private toolchain installs nvm inside their VM),
git, htop, nano, yazi, and the unprivileged **VM user** `azh` with passwordless sudo and
Docker group rights — all baked). We decided to build it the
way ai-worker-01 builds `azh-run-base` (its ADR-0010): launch a stock
`images:ubuntu/24.04` build VM, run the install script inside it over the network,
verify, stop, publish, dispose the build VM — zero host-side dependencies beyond
the incus CLI; rebuilt deliberately and rarely.

Considered options:

- **Stock cloud image + per-VM cloud-init** — rejected: every new VM pays a
  minutes-long setup tax and the provisioning scripts grow a second brain.
- **Baking the agent's credentials into the image** — rejected (ADR-0001): auth is
  the User's business inside each VM, never the image's.

Deliberately **not** carried over from the reference: no local registry mirror, no
Docker TCP listener (nothing provisions containers from outside the VM), no pinned
lazydocker. `build.docker_ce_version` in `config.json` optionally pins docker-ce;
otherwise the build installs current docker-ce and records the live version in the
published image description.
