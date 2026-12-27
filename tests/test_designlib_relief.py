"""Walls with relief (tools/designlib/relief.py) and the vignette that shows them under the closed gable.

showcase11 lost as "compact and plain" and showcase12 as "plain walls": their trim was flush, a change of colour.
These hold each treatment to standing off the wall's face as far as the official sets' do (a stud for piers, plinths,
surrounds; 8 LDU for tiles on side studs: never under half a plate), the wall to clean parts for any length, height,
colour and openings, nothing proud under an eave, and the vignette to one small house under 400 parts whose roof
measures closed. The physical proof is src/dev/roof_audit.gd --gate (bench/results/techridge-2026-12-27/FINDINGS.txt).
"""

from __future__ import annotations

import random
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import lib2  # noqa: E402
import relief  # noqa: E402
from gallery import Opening  # noqa: E402

FACE = 2 * 20        # demo(): the wall's row is z = 1, its face at z = 2 studs


def _proud(m):
    """How far each treatment's parts stand off the wall's face, LDU (the most of each)."""
    out = defaultdict(float)
    groups = {"plinth": "plinth", "water table": "plinth", "pier": "piers", "pier tie": "piers", "quoin": "quoins",
              "string course": "string", "jamb": "surrounds", "sill": "surrounds", "lintel": "surrounds",
              "lintel drip": "surrounds", "sill slope": "surrounds", "cornice": "cornice", "cornice tile": "cornice"}
    for p in m.parts:
        g = groups.get(p["note"])
        if g:
            out[g] = max(out[g], p["hi"][2] - FACE)
    return out


def test_each_treatment_stands_proud_of_the_face() -> None:
    m = relief.demo(relief.TREATMENTS, "all")
    proud = _proud(m)
    for t in relief.TREATMENTS:
        assert proud[t] >= 4, (t, proud[t])                       # half a plate at least: real depth, not paint
        assert abs(proud[t] - relief.PROUD[t]) < 0.5, (t, proud[t], relief.PROUD[t])
    piers = relief.demo(("plinth", "piers", "cornice"), "piers", bays=".p..w..p..w..p.")
    assert _proud(piers)["piers"] == 20
    walls = [p for p in m.parts if p["note"] == "wall"]
    assert walls and max(p["hi"][2] for p in walls) == FACE        # the wall itself flat in its row


def test_walls_are_clean_for_any_length_height_colour_and_openings() -> None:
    for (bays, courses, colour, trim) in (("q.w.p.d.p.w.q", 8, lib2.TAN, lib2.WHITE),
                                          ("q.c..w.q", 7, lib2.MEDIUM_NOUGAT, lib2.WHITE),
                                          (".p..w..p.", 6, lib2.DARK_TAN, lib2.LBG)):
        m = relief.demo(relief.TREATMENTS, "t", bays=bays, courses=courses, colour=colour, trim=trim)
        assert m.problems == [], (bays, m.problems[:5])
        assert m.floating() == [], (bays, [m.parts[i]["note"] for i in m.floating()[:5]])
        for p in m.parts:
            assert lib2.made_in(p["part"], p["colour"]), (p["part"], p["colour"], p["note"])
        n_open = bays.count("w") + bays.count("c") + bays.count("d")
        frames = [p for p in m.parts if p["part"] in ("60592", "60594", "60596")]
        assert len(frames) == n_open, (bays, len(frames))
        jambs = [p for p in m.parts if p["note"] == "jamb"]
        assert jambs, bays
    assert relief.demo().ldr_lines() == relief.demo().ldr_lines()


def test_nothing_stands_proud_under_an_eave() -> None:
    m = lib2.Model("t")
    lib2.woven(m, {(i, k) for i in range(14) for k in range(4)}, 0, lib2.DBG, random.Random(1), note="base")
    ops = [Opening("front", 3, 4, 2 + 6, 2 + 12, "window")]
    info = relief.wall(m, 1, 2, 1, 12, 6, openings=ops, eave=1, seed=2)
    top = (2 + 3 * 5) * 8                                          # the top course's foot, LDU
    # over its first plate (where a lintel's drip may lie, two plates under a 45-degree eave's underside there)
    proud = [p for p in m.parts if p["hi"][1] > top + 8 + 0.5 and p["hi"][2] > FACE + 0.5]
    assert proud == [], [(p["part"], p["note"]) for p in proud]
    assert info["top"] == 2 + 3 * 6                                # no cornice: the roof's overhang is the top


def test_the_vignette_is_one_small_closed_house() -> None:
    m, info = relief.vignette()
    assert m.count() < 400, m.count()
    assert m.problems == [], m.problems[:5]
    assert m.floating() == [], [m.parts[i]["note"] for i in m.floating()[:5]]
    g = info["gaps"]
    assert g["closed"], (g["gable_lo"], g["gable_hi"], g["ridge"], g["apex_step"])
    notes = {p["note"] for p in m.parts}
    for n in ("plinth", "water table", "quoin", "jamb", "sill", "lintel", "verge stripe", "gable top"):
        assert n in notes, n
