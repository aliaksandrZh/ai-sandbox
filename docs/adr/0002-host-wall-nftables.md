# The Host wall: nftables on the host

On the default NAT bridge a VM can still connect to every service listening on the
host and to the LAN — one `curl` from a prompt-injected agent away. We decided the
Host wall is an **nftables ruleset applied on the host** (never inside the VM: the
guest cannot enforce a wall against itself): VM→host and VM→LAN traffic is
dropped, VM→WAN egress, DNS/DHCP to the bridge's dnsmasq, SSH (User→VM) and
VM→VM traffic stay allowed. The rules are generated from `config.json`
(`wall.bridge`, `wall.allow_lan`, `wall.allow_host_ports`), applied and persisted
by `scripts/wall-apply.sh`, removable by `scripts/wall-remove.sh`.

Considered options:

- **Stock bridge, isolation by config only** — rejected: host services and LAN stay
  reachable; "the agent must not know about the host" needs the network wall.
- **Egress allowlists (github.com, package registries only)** — rejected for now:
  high maintenance, breaks constantly; a project can tighten it later via
  `wall.allow_lan`/`allow_host_ports` extensions.

Consequences: the wall is additive to Incus's own firewall (own nft table,
priority after the base filter chains — a drop wins regardless of Incus's accepts).
VM→VM stays open by design: every peer on the bridge is itself a sandbox. DNS from
guests must keep working: port 53/67 to the bridge address is explicitly allowed
before the drop.
