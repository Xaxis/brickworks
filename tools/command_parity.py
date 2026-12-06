#!/usr/bin/env python3
"""Hold the app's commands to one name each and lose none of them.

    tools/command_parity.py AFTER.json [BEFORE.json]

Each JSON is src/dev/command_parity_probe.gd's (--places=FILE): every menu
row, toolbar button, right-click menu row, Find a command entry, key, phone
bar button and More tile of a running app, by the command each runs.

With one file, it fails on any command shown under two names: a menu's row,
a toolbar button's tooltip, a right-click row, Find a command and the
phone's More saying one command two ways (the "…" a row has for a command
that asks first, and a command's own short word on the phone's bar, are the
same name). "Select the same part" on a part and "Same part" in Edit › Select
by were one command under two names (cmdregistry, 2026-12-06).

With BEFORE too, it also fails on any command lost: one a surface had before
and no surface has after, or one a surface had before and that surface has
no more (the toolbar, the menus, Find a command, the keys); and on any key
that is not where it was. It prints both trees' counts and every place of
every command, and exits 1 on a fault.
"""

from __future__ import annotations

import json
import sys
from collections import defaultdict
from pathlib import Path

SURFACES = ("menus", "toolbar", "palette", "keys", "context", "more_tiles")


def load(path: str) -> dict:
    return json.loads(Path(path).read_text(encoding="utf-8"))


def plain(name: str) -> str:
    """A name as a person reads it: without the "…" of a row that asks."""
    return name.strip().removesuffix("…").strip()


def places(dump: dict) -> dict[str, dict[str, set[str]]]:
    """Each surface's commands, each with the names it shows them under."""
    out: dict[str, dict[str, set[str]]] = {s: defaultdict(set) for s in SURFACES}
    for row in dump.get("menus", []):
        out["menus"][row["id"]].add(plain(row["name"]))
    for row in dump.get("toolbar", []):
        out["toolbar"][row["id"]].add(plain(row["name"]))
    for row in dump.get("palette", []):
        out["palette"][row["id"]].add(plain(row["name"]))
    for row in dump.get("keys", []):
        out["keys"][row["id"]].add(row["words"])
    for kind, rows in dump.get("context", {}).items():
        for row in rows:
            out["context"][row["id"]].add(plain(row["name"]))
    for row in dump.get("more_tiles", []):
        out["more_tiles"][row["id"]].add(plain(row["name"]))
    return out


# The toolbar's items that are no command: by the name a test presses them by.
NOT_COMMANDS = {"history", "select", "snap", "turn", "recent"}


def two_names(dump: dict) -> list[str]:
    """Each command shown under more than one name, with every place it is."""
    shown = places(dump)
    names: dict[str, dict[str, set[str]]] = defaultdict(lambda: defaultdict(set))
    for surface in ("menus", "toolbar", "palette", "context", "more_tiles"):
        for command, said in shown[surface].items():
            if command in NOT_COMMANDS:
                continue
            for name in said:
                names[command][name].add(surface)
    faults = []
    for command, said in sorted(names.items()):
        if len(said) > 1:
            ways = "; ".join(f"{n!r} in {', '.join(sorted(s))}" for n, s in sorted(said.items()))
            faults.append(f"{command} is shown under {len(said)} names: {ways}")
    # The phone's bar says the short word of the command each button stands
    # for, where the tree's records say which (the registry's).
    records = dump.get("commands", [])
    if any("phone" in c for c in records):
        shorts = {c.get("short") for c in records if c.get("phone") == "bar"}
        for row in dump.get("phone_bar", []):
            if row["id"] != "more" and row["name"] not in shorts:
                faults.append(f"the phone's {row['id']} says {row['name']!r}, no command's short word")
    return faults


def lost(before: dict, after: dict) -> list[str]:
    """Each command a surface had before and has no more, and any key moved."""
    was, now = places(before), places(after)
    faults = []
    anywhere_now = set().union(*(set(now[s]) for s in SURFACES))
    for surface in ("menus", "toolbar", "palette", "keys"):
        for command in sorted(set(was[surface]) - set(now[surface])):
            where = "nowhere" if command not in anywhere_now else "not here"
            faults.append(f"{command} was in the {surface} and is {where} now")
    for command in sorted(set(was["context"]) - set(now["context"])):
        faults.append(f"{command} was on the right-click menu and is not now")
    keys_was = {k["id"]: k["key"] for k in before.get("keys", [])}
    keys_now = {k["id"]: k["key"] for k in after.get("keys", [])}
    for action, key in sorted(keys_was.items()):
        if action in keys_now and keys_now[action] != key:
            faults.append(f"the key for {action} was {key} and is {keys_now[action]}")
    return faults


def counts(dump: dict) -> str:
    shown = places(dump)
    parts = [f"{len(dump.get('commands', []))} commands"]
    parts += [f"{len(shown[s])} in {s}" for s in SURFACES]
    parts.append(f"{len(dump.get('context', {}))} right-click menus")
    return ", ".join(parts)


def main(argv: list[str]) -> int:
    if not 2 <= len(argv) <= 3:
        print(__doc__)
        return 2
    after = load(argv[1])
    before = load(argv[2]) if len(argv) == 3 else None
    faults = two_names(after)
    if before is not None:
        print(f"before: {counts(before)}")
        old = two_names(before)
        print(f"before: {len(old)} commands under two names")
        for fault in old:
            print(f"  (before) {fault}")
        faults += lost(before, after)
    print(f"after:  {counts(after)}")
    for row in after.get("commands", []):
        where = [w for w in (row.get("menu"), row.get("bar") and f"Toolbar › {row['bar']}") if w]
        where += [f"menu on a {k}" for k in row.get("on", [])]
        if row.get("phone"):
            where.append(f"phone {row['phone']}")
        print(f"  {row['id']:<22} {row['words']!r:<44} {', '.join(where) or 'a key or Find a command only'}")
    for fault in faults:
        print(f"FAIL  {fault}")
    print(f"command parity: {'all well' if not faults else f'{len(faults)} faults'}")
    return 1 if faults else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
