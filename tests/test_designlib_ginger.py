"""The gingerbread house techniques (tools/designlib/ginger.py).

The physical proof is src/dev/roof_audit.gd --gate on the module's file (bench/results/showcase12-2026-12-27/module):
AUDIT PASS, one piece, stands. These hold the generator to what that check passed: real parts in colours they are
made in, nothing through another by lib2's boxes, nothing with nothing under it, the same every run, and each
technique laid as the module says: icing piped on side studs (round tiles on every side stud, quarter-round lobes
in pairs), candy glass in its frame, a door between candy sticks under an arch, the roof's courses dressed with
the eave's icing and drips, scallops and peppermints, white verges and bargeboards.
"""

from __future__ import annotations

import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import ginger  # noqa: E402
import lib2  # noqa: E402


def _module():
    m = lib2.Model("t")
    info = ginger.module(m)
    return m, info


def test_module_is_clean() -> None:
    m, info = _module()
    assert m.problems == [], m.problems[:5]
    assert m.floating() == [], [m.parts[i]["note"] for i in m.floating()[:5]]
    assert 600 <= m.count() <= 1200, m.count()
    for p in m.parts:
        assert p["part"] in lib2.catalogue(), p["part"]
        assert lib2.made_in(p["part"], p["colour"]), (p["part"], p["colour"], p["note"])
    assert all(40 <= a <= 60 for a in info["roof"]["pitch"]), info["roof"]["pitch"]   # a gingerbread house's steep roof


def test_module_is_the_same_twice() -> None:
    assert _module()[0].ldr_lines() == _module()[0].ldr_lines()


def test_icing_is_piped_on_side_studs() -> None:
    m, _ = _module()
    snot = [p for p in m.parts if p["part"] in ginger.SIDE_STUDS]
    studs = sum(len(ginger.SIDE_STUDS[p["part"]]) for p in snot if "scallop" not in p["note"])
    beads = [p for p in m.parts if p["part"] == "98138" and ("bead" in p["note"])]
    scallops = [p for p in m.parts if p["part"] == "25269" and "sill" in p["note"]]
    lobes = [p for p in snot if "scallop" in p["note"] and p["part"] == "11211"]
    assert beads and studs == len(beads), (studs, len(beads))          # a bead on every side stud
    assert lobes and len(scallops) == 2 * len(lobes)                    # two quarter rounds a lobe
    assert all(p["colour"] == ginger.ICING for p in beads + scallops)
    corners = [p for p in m.parts if "corner bead" in p["note"]]
    assert len({(round(p["lo"][0]), round(p["lo"][2])) for p in corners}) == 4


def test_windows_doors_and_candy_sticks() -> None:
    m, _ = _module()
    frames = [p for p in m.parts if p["part"] == "60592"]
    glass = [p for p in m.parts if p["part"] == "60601"]
    crowns = [p for p in m.parts if p["part"] == "6091" and "crown" in p["note"]]
    assert len(frames) == len(glass) == len(crowns) == 7
    assert all(g["colour"] == lib2.TRANS_YELLOW for g in glass)
    assert [p["part"] for p in m.parts].count("60596") == 1 and [p["part"] for p in m.parts].count("60623") == 1
    sticks = Counter(p["colour"] for p in m.parts if "candy stick" in p["note"])
    assert sticks[lib2.RED] == sticks[lib2.WHITE] == 18          # two sticks of 18 plates, striped
    arch = [p for p in m.parts if p["part"] == "15254"]
    assert len(arch) == 1 and round(arch[0]["lo"][1]) == (2 + 18) * 8   # its feet on the sticks' tops


def test_roof_is_dressed_and_outlined_in_icing() -> None:
    m, _ = _module()
    notes = Counter(p["note"] for p in m.parts)
    assert notes["ginger eave icing"] > 0 and notes["ginger drip"] > 0
    assert notes["ginger scallop"] > 0 and notes["ginger peppermint"] > 0 and notes["ginger chocolate"] > 0
    boards = [p for p in m.parts if p["note"] == "bargeboard"]
    assert boards and all(p["colour"] == ginger.ICING for p in boards)        # the gable outlined in icing
    assert all(p["colour"] == ginger.ICING for p in m.parts if p["note"] in ("ridge cap", "ridge icing"))
    hinges = [p for p in m.parts if p["part"] in ("3937", "3938")]
    assert hinges and all(p["colour"] in (ginger.WALL, ginger.CHOC) for p in hinges)
    # every dressed part is tipped with its half (none left flat on the grid)
    dressed = ("ginger eave icing", "ginger drip", "ginger scallop", "ginger peppermint", "ginger chocolate")
    for p in m.parts:
        if p["note"] in dressed:
            assert abs(p["M"][1][1]) < 0.99, p["note"]


def test_other_roof_styles_untouched() -> None:
    # the dressing hook is used only by a style that brings one
    assert "dress" not in lib2.ROOF_STYLES["slate"] and callable(lib2.ROOF_STYLES["ginger"]["dress"])
