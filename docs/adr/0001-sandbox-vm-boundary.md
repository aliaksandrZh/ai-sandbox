# The Sandbox VM boundary

The Pi coding agent currently runs on the host and can reach every host file,
credential and service. We decided to run the agent **inside a per-project Incus
VM** (full kernel boundary) that the User drives over SSH: all tools, builds,
containers and secrets the agent touches live inside the VM; the host only renders
a terminal. The VM is persistent per project (not ephemeral), code enters by git
clone from the remote — never by host bind mounts of the workspace.

Considered options:

- **Agent on host, executing in the VM via SSH** — rejected: the agent process would
  still hold the host session, env and keys; a softer line around exactly what we
  protect.
- **Mounting the host `docker.sock` / DinD** — rejected (as in ai-worker-01
  ADR-0010): root-equivalent host access; VM keeps its own private daemon instead.
- **Incus system container instead of a VM** — rejected by owner decision: shares
  the host kernel; the VM's kernel boundary is the isolation the owner asked for.
- **Readonly reference mounts as the primary code path** — rejected: a readonly
  mount is still a standing read channel into host files (the exfiltration
  direction), and virtiofs shares break mmap-dependent builds (ai-worker-01
  ADR-0010 amendment). Cloning from the remote is the default; a mount is a
  deliberate, declared-in-config grant for reading only.

Consequences: everything the agent needs — including **Pi authentication — the User
does inside the VM**, like on any normal machine; provisioning delivers no
credentials and bakes none into the image. VM sizing (CPU/memory/disk) is declared
per VM in `config.json` and is not the host's concern. Maintenance, updates and
support of a running VM belong to its User — the scripts only initialize. **No VM
snapshots at all**: the VM is reproducible from an init script (re-provision from
the Base image), so a snapshot mechanism was first kept as manual-only and then —
after Incus VM snapshots turned out to be broken on this host (Ubuntu 26.04 ships
rust-uutils `dd`, whose `iflag=direct` fails with "Invalid input", which Incus's
dir-pool snapshot path calls) — removed entirely; recovery means re-provisioning,
and code safety comes from git push. The command surface is plain bash scripts
(go-task was rejected: for ~10 scripts the dependency and indirection layer buys
less than it costs).
