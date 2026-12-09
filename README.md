# coding-virtual-machine

Sandbox Incus VMs for running the **Pi coding agent** isolated from the host
machine (ADR-0001): the agent runs **inside** a per-project VM with its own Docker
daemon; you connect over SSH and drive it like a normal session. The host never
runs agent code, and a host-side firewall (the **Host wall**, ADR-0002) keeps the
VM away from host services and the LAN.

Language: `GLOSSARY.md`. Decisions: `docs/adr/`.

## The boundary, in one screen

- **Inside the VM**: Pi, your code (cloned from the remote), builds, containers,
  Pi authentication (`pi` setup) — all done by you inside the VM, like on any
  machine.
- **Across the boundary** (only these): SSH (you → VM), a **Reference mount**
  (readonly, declared in `config.json`, never over secrets), a **staging copy**
  (one-shot `vm-copy`), ordinary internet egress.
- **Everything else is blocked or absent**: no host bind mounts of the workspace,
  no host sockets, no credentials delivered by provisioning, no VM→host/LAN
  network access once the wall is applied.

## One-time setup

```sh
scripts/image-build.sh     # build the Base image (a few minutes, ADR-0003)
scripts/wall-apply.sh      # the Host wall (sudo; ADR-0002)
```

## Optional: tune a VM in `config.json`

`scripts/vm-new.sh <name>` works with just a name — the name is recorded in
`config.json` with defaults automatically. To change sizes or add mounts/copies,
edit the VM's block (defaults come from `.defaults`; per-VM keys override):

```json
"vms": {
  "project-a": {
    "cpu": 8, "memory": "12GiB", "disk": "64GiB",
    "mounts": [{ "host": "/home/azh/Documents/Projects/shared-refs", "vm": "/refs" }],
    "copies": []
  }
}
```

## Daily use

```sh
scripts/vm-new.sh project-a            # provision: create + mounts + key + start
scripts/vm-ssh.sh project-a            # in: run `pi`, clone, work
scripts/vm-stop.sh project-a
scripts/vm-start.sh project-a
scripts/vm-delete.sh project-a         # wholesale removal (asks to confirm by name)
```

Once off-provisioning:

```sh
scripts/vm-mount.sh project-a /host/dir /vm/dir [--save]   # attach a readonly mount now
scripts/vm-copy.sh project-a /host/file-or-dir /vm/path    # one-shot copy in
```

No snapshots (see ADR-0001): a VM is reproducible via `vm-delete` + `vm-new`, and
code safety comes from git push.

The Host wall:

```sh
scripts/wall-status.sh     # inspect
scripts/wall-apply.sh      # (re)apply from config.json — idempotent
scripts/wall-remove.sh     # back to the stock bridge
```

## Reference mount, the two rules (ADR-0001)

1. **Never** a secrets-bearing path (`~/.ssh`, dotfiles, tokens) — the agent can
   read and exfiltrate whatever the mount shows; mount a specific project
   directory only.
2. **Never build on a mount** — virtiofs shares break mmap-dependent builds
   (`dotnet build/test`); build on the VM-internal clone.

## Script set

| script | does |
|---|---|
| `image-build.sh` | builds the Base image via a throwaway build VM |
| `vm-new.sh` | provisions a VM from its `config.json` declaration (also generates the VM's SSH identity — take the printed public key and add it where needed) |
| `vm-start.sh` / `vm-stop.sh` | start / stop |
| `vm-ssh.sh` | SSH in as the VM user |
| `vm-mount.sh` | attach a readonly mount to an existing VM (`--save` records it) |
| `vm-copy.sh` | one-shot staging copy into the VM |
| `vm-delete.sh` | delete a VM and all its data |
| `wall-apply.sh` / `wall-remove.sh` / `wall-status.sh` | the Host wall |

Plain bash, no `task`/go-task (ADR-0001, consequences); config is JSON read by
`scripts/cfg.py` (stdlib python3, no extra dependencies).
