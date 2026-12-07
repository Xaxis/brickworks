"""Every property read through an accessor is one DocRebind's walk never reads.

A switch of document tabs walks the window's objects and reads each script
variable that may hold an object (DocRebind._names_of). A property declared
with a get accessor runs code when read, and most of the app's make what they
give the first time (Main's _assistant, Shell's pattern_dialog: Later.make).
Read by the walk, the window's first switch made every lazy panel there was,
held the window 1.7 to 2.8 s (editrev5 F8), and once the walk was warmed at the
start Pattern's fields stood over the model (docedit8, fit_check at 1600).
Godot's reflection cannot tell such a property from a plain one, so the walk
skips those DocRebind.READ_THROUGH names; this keeps that list whole: every
`var NAME: Type:` with a `get` under it in src/ (src/dev aside), whose type
can hold an object, is in it.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DECL = re.compile(r"^(?:static\s+)?var\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?::\s*([A-Za-z0-9_.\[\]]+))?\s*(?:=[^:]*)?:\s*(?:#.*)?$")
# Types a walk never reads: no object in them.
PLAIN = {"String", "StringName", "int", "float", "bool", "Vector2", "Vector2i", "Vector3", "Vector3i", "Color",
         "Rect2", "Rect2i", "Transform3D", "Transform2D", "Basis", "AABB", "NodePath", "RID", "Quaternion", "Plane"}


def accessors() -> set[tuple[str, str]]:
    """(res:// path, name) of each object-typed property with a get accessor."""
    out: set[tuple[str, str]] = set()
    for path in sorted((ROOT / "src").rglob("*.gd")):
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith("src/dev/"):
            continue
        lines = path.read_text(encoding="utf-8", errors="replace").split("\n")
        for n, line in enumerate(lines):
            m = DECL.match(line)
            if not m:
                continue
            body = []
            for later in lines[n + 1:n + 12]:
                if not later.strip() or not later.startswith("\t"):
                    break
                body.append(later.strip())
            if not any(b.startswith("get") for b in body):
                continue
            kind = m.group(2) or ""
            if kind in PLAIN or kind.startswith("Packed") or kind.startswith("Array"):
                continue
            out.add((f"res://{rel}", m.group(1)))
    return out


def listed() -> set[tuple[str, str]]:
    """DocRebind.READ_THROUGH as (path, name) pairs."""
    text = (ROOT / "src/parts/doc_rebind.gd").read_text(encoding="utf-8")
    block = text.split("const READ_THROUGH: Dictionary = {", 1)[1].split("\n}", 1)[0]
    out: set[tuple[str, str]] = set()
    for path, names in re.findall(r'"(res://[^"]+)":\s*\[([^\]]*)\]', block, re.S):
        for name in re.findall(r'&"([A-Za-z_][A-Za-z0-9_]*)"', names):
            out.add((path, name))
    return out


def test_every_accessor_is_skipped():
    missing = sorted(accessors() - listed())
    assert not missing, ("a property read through an accessor that DocRebind's walk would read, and "
                         "with it make what it gives: add it to DocRebind.READ_THROUGH: "
                         + ", ".join(f"{p} {n}" for p, n in missing))


def test_the_list_names_only_accessors():
    stale = sorted(listed() - accessors())
    assert not stale, "DocRebind.READ_THROUGH names a property with no accessor now: " + ", ".join(
        f"{p} {n}" for p, n in stale)


def test_the_list_is_read():
    # The parse above found the list at all: an empty set passes both checks.
    assert len(listed()) >= 40
