# Glossary

Language of the sandbox-VM system: persistent Incus VMs that host an interactive
Pi coding agent, walled off from the host machine.

## Language

### The boundary

**Sandbox VM**:
The Incus virtual machine provisioned for one project (or one sandbox purpose): a
full-kernel-boundary environment in which the Pi agent runs and does all its work.
It is persistent — created once per project, kept across sessions, started and
stopped by the User, deleted wholesale when the project dies.
_Avoid_: guest, container, box, worker VM

**The Host**:
The User's physical machine — where the User's terminal, files, and this repository
live. Everything the Sandbox VM must not reach except what is explicitly granted.
_Avoid_: local machine, laptop

**Host wall**:
The host-side nftables rule set that blocks the Sandbox VM from reaching Host (and
LAN) services, while leaving the VM's ordinary internet egress and the User's
SSH path inward untouched. It lives and is configured **on the Host** (from this
repository) — never inside the VM: the guest cannot be trusted to enforce its own
wall. The only sanctioned Host↔VM channels are: SSH (User→VM) and what the User
explicitly mounts or copies.
_Avoid_: firewall chaos, blocking rules (informal)

**Reference mount**:
A read-only disk device declared in a VM's **VM config** and applied at Provision:
it binds a Host directory into the Sandbox VM transparently. Grant-read, not
grant-write: it gives the agent sight of Host files, so it is declared
deliberately and never covers secrets-bearing paths. Builds run on the VM-internal
clone, not on the mount.
_Avoid_: shared folder, bind mount (informal), staging copy

### Provisioning

**Base image**:
The VM image every Sandbox VM boots from: Ubuntu LTS with Docker (its own daemon),
Node.js, nano, yazi, and the Pi launcher preinstalled. Built deliberately and rarely.
_Avoid_: golden image (informal), template

**Provision**:
The scripted creation of a new Sandbox VM: launch from the Base image, inject the
User's SSH key, start the VM. One command. Everything else — including the Pi
agent's authentication — the User does inside the VM, like on any normal machine.
_Avoid_: bootstrap (that is the Host's one-time setup), deploy

### Identity & access

**VM user**:
The unprivileged account inside a Sandbox VM that both the User (over SSH) and the
Pi agent operate as. It has Docker rights and sudo *inside the VM only* — none of
it grants anything on the Host.
_Avoid_: agent account, root

**Agent auth material**:
The credential bundle (Pi's `auth.json` — provider API keys) the Pi agent needs to
reach its model providers. The User authenticates inside the Sandbox VM directly;
nothing is baked into the Base image and nothing is delivered by provisioning.
_Avoid_: API key (singular — there may be several), token

### Operations

**Pi session**:
One interactive Pi agent run inside a Sandbox VM, driven by the User over SSH. All
tools the agent invokes execute inside the VM; the Host only renders the terminal.
_Avoid_: run (that is the orchestrator-world term), job

## Roles

**User**:
The human owner of the Host. Drives Pi over SSH, commands provisioning, decides
what crosses the boundary.
