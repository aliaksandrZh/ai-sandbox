#!/usr/bin/env python3
"""Reads config.json for the sandbox scripts (the only config reader — scripts
never parse JSON themselves). Called by scripts/lib.sh, not by humans.

Usage: cfg.py <command> [args]

  get <dotted.path> [default]   print a scalar (dicts/lists print as JSON);
                                with a default, print it when the path is absent
  vm <name>                     print the VM's merged block (defaults underneath)
  mounts <name>                 one "host<TAB>vm" line per declared mount
  copies <name>                 one "host<TAB>vm" line per declared copy
  wall                          print wall values as shell eval lines
"""
import json
import sys


def die(msg: str) -> None:
    print(msg, file=sys.stderr)
    sys.exit(1)


def load() -> dict:
    try:
        with open("config.json") as f:
            return json.load(f)
    except FileNotFoundError:
        die("config.json not found — run from the repo root")
    except json.JSONDecodeError as e:
        die(f"config.json is not valid JSON: {e}")


def get(d: dict, path: str):
    cur = d
    for part in path.split("."):
        if isinstance(cur, dict) and part in cur:
            cur = cur[part]
        else:
            return None
    return cur


def merged_vm(name: str) -> dict:
    cfg = load()
    defaults = get(cfg, "defaults") or {}
    vm = get(cfg, f"vms.{name}")
    if vm is None:
        die(f"VM '{name}' is not declared in config.json (under .vms)")
    out = dict(defaults)
    out.update(vm)
    return out


def main() -> None:
    if len(sys.argv) < 2:
        die(__doc__)
    cmd, args = sys.argv[1], sys.argv[2:]

    if cmd == "get":
        if not args:
            die("usage: cfg.py get <dotted.path> [default]")
        val = get(load(), args[0])
        if val is None or val == "":
            if len(args) > 1:
                print(args[1])
            else:
                die(f"config key '{args[0]}' is missing")
        elif isinstance(val, (dict, list)):
            print(json.dumps(val))
        else:
            print(val)

    elif cmd == "vm":
        if not args:
            die("usage: cfg.py vm <name>")
        print(json.dumps(merged_vm(args[0])))

    elif cmd in ("mounts", "copies"):
        if not args:
            die(f"usage: cfg.py {cmd} <name>")
        for item in merged_vm(args[0]).get(cmd) or []:
            host, to = item.get("host"), item.get("vm")
            if not host or not to:
                die(f"malformed {cmd} entry: {item}")
            print(f"{host}\t{to}")

    elif cmd == "wall":
        cfg = load()
        wall = get(cfg, "wall") or {}
        print(f"SANDBOX_BRIDGE={wall.get('bridge', 'incusbr0')}")
        print(f"SANDBOX_ALLOW_LAN={'true' if wall.get('allow_lan') else 'false'}")
        ports = wall.get("allow_host_ports") or []
        print(f"SANDBOX_ALLOW_PORTS={' '.join(str(p) for p in ports)}")

    else:
        die(f"unknown command '{cmd}'")


if __name__ == "__main__":
    main()
