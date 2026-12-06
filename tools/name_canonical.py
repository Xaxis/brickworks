#!/usr/bin/env python3
"""Write data/name_canonical.txt: Unicode's canonical decompositions and
combining classes, which NameKey (src/parts/name_key.gd) reads to give two
names one key when they are one file's name on some disk the app runs on
("é" and "e" + U+0301: macOS opens either's file for the other).

  python3 tools/name_canonical.py           writes data/name_canonical.txt
  python3 tools/name_canonical.py --check   exits 1 if the file is stale

Godot has no Unicode normalisation of its own; Python's unicodedata is the
source. Hangul syllables are left out: NameKey decomposes them by Unicode's
own arithmetic.
"""
import sys
import unicodedata
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "data" / "name_canonical.txt"


def table() -> str:
    lines = [
        "# Canonical decompositions and combining classes, from Unicode %s" % unicodedata.unidata_version,
        "# (Python's unicodedata), for NameKey. Written by tools/name_canonical.py: do not edit.",
        "# d CODE PARTS...: the code point's whole canonical decomposition (NFD), hexadecimal.",
        "# c FIRST LAST CLASS: each code point from FIRST to LAST has that combining class.",
    ]
    classes = []
    for code in range(0x110000):
        if 0xD800 <= code <= 0xDFFF:
            continue
        character = chr(code)
        kind = unicodedata.combining(character)
        if kind:
            if classes and classes[-1][1] == code - 1 and classes[-1][2] == kind:
                classes[-1][1] = code
            else:
                classes.append([code, code, kind])
        if 0xAC00 <= code <= 0xD7A3:
            continue
        said = unicodedata.decomposition(character)
        if not said or said.startswith("<"):
            continue
        parts = unicodedata.normalize("NFD", character)
        lines.append("d %X %s" % (code, " ".join("%X" % ord(part) for part in parts)))
    for first, last, kind in classes:
        lines.append("c %X %X %d" % (first, last, kind))
    return "\n".join(lines) + "\n"


def main() -> int:
    made = table()
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != made:
            print("name_canonical: data/name_canonical.txt is stale: run tools/name_canonical.py")
            return 1
        print("name_canonical: current")
        return 0
    OUT.write_text(made, encoding="utf-8")
    print("name_canonical: wrote %s (%d lines)" % (OUT, made.count("\n")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
