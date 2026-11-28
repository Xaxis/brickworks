"""The product look's plastic colours (src/render/plastic_colour.gd, photoreal37).

One table says what each colour is as a camera photographs it, and the Cycles reference render
(tools/photoreal/cycles/render.py) draws the same albedos, or a Cycles picture beside ours
measures the tables' difference, not the tracers'. The table's own colours are linear albedos a
plastic can have (none above 1, none at 0: black plastic still reflects its coat), and black is
drawn without the blue the palette's #1B2A34 has, which photoreal37 measured in no photograph.
"""

from __future__ import annotations

import ast
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TABLE = ROOT / "src" / "render" / "plastic_colour.gd"
CYCLES = ROOT / "tools" / "photoreal" / "cycles" / "render.py"


def _table() -> dict[tuple[int, int, int], tuple[float, float, float]]:
    text = TABLE.read_text(encoding="utf-8")
    body = text[text.index("const ALBEDO"):]
    body = body[:body.index("\n}")]
    found = {}
    for key, rgb in re.findall(r'"(\d+,\d+,\d+)":\s*Color\(([^)]*)\)', body):
        found[tuple(int(x) for x in key.split(","))] = tuple(float(x) for x in rgb.split(","))
    return found


def _cycles() -> dict[tuple[int, int, int], tuple[float, float, float]]:
    tree = ast.parse(CYCLES.read_text(encoding="utf-8"))
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(
                isinstance(t, ast.Name) and t.id == "FITTED" for t in node.targets):
            return ast.literal_eval(node.value)
    raise AssertionError("render.py has no FITTED")


def test_cycles_draws_the_same_table():
    table = _table()
    assert len(table) >= 6, table
    assert _cycles() == table


def test_albedos_are_plastic():
    for key, rgb in _table().items():
        assert all(0.0 < c <= 1.0 for c in rgb), (key, rgb)


def test_black_has_no_blue_cast():
    r, g, b = _table()[(27, 42, 52)]
    assert b <= r * 1.05 and b <= g * 1.05, (r, g, b)
