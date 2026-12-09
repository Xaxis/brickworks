#!/usr/bin/env python3
"""Settle a merge conflict in docs-site/img/shots.lock from the pictures the merge kept.

shots.lock holds a line a docs picture: its name, the sha256 of its pixels, its width, height and the bytes of its
.webp (tools/docs_shots.py writes it). Two branches that each retake pictures conflict there at every merge (docshots2
and captions after the 12-08 retake), and git has already chosen each .webp: the line to keep for a picture is the one
whose byte count is the .webp now in the tree. A picture whose .webp matches neither side's line stays a conflict.

    python3 tools/release/resolve_shots_lock.py [docs-site/img/shots.lock]
Exit 0 when every conflicted block is settled (the file is written), 1 when one is not (the file is left as it was).
"""
from __future__ import annotations

import os
import re
import sys

BLOCK = re.compile(r"<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n", re.S)


def settle(text: str, img_dir: str) -> tuple[str, list[str]]:
    unsettled: list[str] = []

    def pick(m: re.Match) -> str:
        lines = [l for l in (m.group(1) + m.group(2)).splitlines() if l.strip()]
        names = list(dict.fromkeys(l.split()[0] for l in lines))
        out = []
        for name in names:
            webp = os.path.join(img_dir, name + ".webp")
            size = os.path.getsize(webp) if os.path.exists(webp) else -1
            match = [l for l in lines if l.split()[0] == name and l.split()[-1] == str(size)]
            if not match:
                unsettled.append(name)
                return m.group(0)
            out.append(match[0])
        return "\n".join(out) + "\n"

    return BLOCK.sub(pick, text), unsettled


def main(argv: list[str]) -> int:
    path = argv[1] if len(argv) > 1 else "docs-site/img/shots.lock"
    text = open(path, encoding="utf-8").read()
    settled, unsettled = settle(text, os.path.dirname(path))
    if unsettled:
        print(f"resolve_shots_lock: no line matches the merged .webp of {', '.join(unsettled)}")
        return 1
    open(path, "w", encoding="utf-8").write(settled)
    print(f"resolve_shots_lock: {path} settled from the merged pictures")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
