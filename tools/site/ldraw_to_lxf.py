#!/usr/bin/env python3
"""An LDraw model as an LDD .lxf, by Brickworks' own LDD table run backwards.

    tools/site/ldraw_to_lxf.py MODEL.ldr OUT.lxf     write it; say what had no LDD part
    tools/site/ldraw_to_lxf.py MODEL.ldr --count     only say how many map

Brickworks reads LDD files (src/parts/ldd_lxf.gd) and writes none. The file
pages' pictures (web/open-lxf.html, filepages) show one of the house's own
models opening from an .lxf, so the .lxf is made here from that model's
LDraw file with the same table the reader uses (assets/ldraw/ldd.json:
ldraw.xml's names, origins and colours), each placement the reader's
undone: the reader's LDraw line for each part comes back as the line it was
made from. A part or a colour the table has no LDD twin for is left out and
counted; sub-models are not followed (LDD has none), so the model must be
one file of parts.
"""

from __future__ import annotations

import io
import json
import math
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
TABLE = json.loads((ROOT / "assets/ldraw/ldd.json").read_text(encoding="utf-8"))
LDU = 25.0  # LDraw units in one of LDD's (ldd_lxf.gd LDU)
FLIP = [[1, 0, 0], [0, -1, 0], [0, 0, -1]]


def mul(a, b):
    return [[sum(a[r][k] * b[k][c] for k in range(3)) for c in range(3)] for r in range(3)]


def apply(a, v):
    return [sum(a[r][k] * v[k] for k in range(3)) for r in range(3)]


def axis_angle(axis, angle):
    """Godot's Basis(axis, angle): a right-handed turn by angle about axis."""
    n = math.sqrt(sum(x * x for x in axis))
    x, y, z = (a / n for a in axis)
    c, s, t = math.cos(angle), math.sin(angle), 1 - math.cos(angle)
    return [[t * x * x + c, t * x * y - s * z, t * x * z + s * y],
            [t * x * y + s * z, t * y * y + c, t * y * z - s * x],
            [t * x * z - s * y, t * y * z + s * x, t * z * z + c]]


def designs() -> dict[str, str]:
    """An LDraw part's LDD design number: the table's renames read backwards, else its own."""
    back = {}
    for design, ldraw in TABLE["parts"].items():
        back.setdefault(str(ldraw).lower(), design)
    return back


def materials() -> dict[int, str]:
    back = {}
    for material, code in TABLE["colours"].items():
        back.setdefault(int(code), material)
    return back


def convert(text: str):
    back, colours, origins = designs(), materials(), TABLE["origins"]
    bricks, missing = [], {}
    for line in text.splitlines():
        bits = line.split()
        if len(bits) < 15 or bits[0] != "1":
            continue
        name = bits[14].lower().removesuffix(".dat")
        code = int(bits[1])
        design = back.get(name, name)
        origin = origins.get(name)
        material = colours.get(code)
        if origin is None or material is None or not design.replace("-", "").isalnum():
            missing[name] = missing.get(name, 0) + 1
            continue
        p = [float(v) for v in bits[2:5]]
        rows = [float(v) for v in bits[5:14]]
        matrix = [rows[0:3], rows[3:6], rows[6:9]]
        # The reader: matrix = F m F, position = F (at - m move) LDU, m = bone turn.
        m = mul(mul(FLIP, matrix), FLIP)
        move = origin[0:3]
        axis, angle = origin[3:6], origin[6]
        turn_back = axis_angle(axis, angle) if math.hypot(*axis) > 1e-12 and abs(angle) > 1e-12 \
            else [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
        bone = mul(m, turn_back)
        at = [a + b for a, b in zip(apply(FLIP, [v / LDU for v in p]), apply(m, move))]
        # An LXFML bone is its axes as columns, then where it is.
        numbers = [bone[r][c] for c in range(3) for r in range(3)] + at
        bricks.append((design, material, ",".join(f"{v:.6f}".rstrip("0").rstrip(".") or "0" for v in numbers)))
    return bricks, missing


def lxfml(bricks, name: str) -> str:
    out = ['<?xml version="1.0" encoding="UTF-8" standalone="no" ?>',
           f'<LXFML versionMajor="5" versionMinor="0" name="{name}">',
           '  <Meta>', '    <Application name="LEGO Digital Designer" versionMajor="4" versionMinor="3"/>',
           '    <Brand name="LDD"/>', '    <BrickSet version="2670"/>', '  </Meta>', '  <Bricks>']
    for n, (design, material, bone) in enumerate(bricks):
        out += [f'    <Brick refID="{n}" designID="{design}">',
                f'      <Part refID="{n}" designID="{design}" materials="{material}">',
                f'        <Bone refID="{n}" transformation="{bone}">', '        </Bone>',
                '      </Part>', '    </Brick>']
    out += ['  </Bricks>', '</LXFML>', '']
    return "\n".join(out)


def main() -> int:
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    model = Path(sys.argv[1])
    bricks, missing = convert(model.read_text(encoding="utf-8", errors="replace"))
    left = sum(missing.values())
    print(f"ldraw_to_lxf: {len(bricks)} parts with an LDD twin, {left} without"
          + (f" ({', '.join(f'{k} x{v}' for k, v in sorted(missing.items())[:8])})" if missing else ""))
    if sys.argv[2] == "--count":
        return 0
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w", zipfile.ZIP_DEFLATED) as zipped:
        zipped.writestr("IMAGE100.LXFML", lxfml(bricks, model.stem))
    Path(sys.argv[2]).write_bytes(buffer.getvalue())
    return 0


if __name__ == "__main__":
    sys.exit(main())
