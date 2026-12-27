"""The gingerbread house (tools/designlib/ginger.py): its techniques and the build made of them.

The physical proof is src/dev/roof_audit.gd --gate on the build's file (bench/results/showcase12-2026-12-27/build):
AUDIT PASS, one piece, stands. These hold the generator to what that check passed and to what the lead's look at
the module asked: real parts in colours they are made in, nothing through another by lib2's boxes, nothing with
nothing under it, the same every run, a set's size, and each technique laid as asked: icing piped on side studs
(a bead on every side stud, quarter-round lobes in pairs) with a piped course at sill height and at the eave,
casements four wide with latticed panes and a lit room behind, a thin iced ridge a plate over the roof, thin
white verges with scallops hung under them, a gable closed up the rake with a round window in it, candy on the
roof, a tower with candy-stick corners, and calm ground.
"""

from __future__ import annotations

import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import ginger  # noqa: E402
import lib2  # noqa: E402


def _build():
    m = lib2.Model("t")
    info = ginger.gingerbread_house(m)
    return m, info


def _notes(m):
    return Counter(p["note"] for p in m.parts)


def test_build_is_clean_and_a_sets_size() -> None:
    m, info = _build()
    assert m.problems == [], m.problems[:5]
    assert m.floating() == [], [m.parts[i]["note"] for i in m.floating()[:5]]
    assert 500 <= m.count() <= 1200, m.count()
    for p in m.parts:
        assert p["part"] in lib2.catalogue(), p["part"]
        assert lib2.made_in(p["part"], p["colour"]), (p["part"], p["colour"], p["note"])


def test_build_is_the_same_twice() -> None:
    assert _build()[0].ldr_lines() == _build()[0].ldr_lines()


def test_icing_is_piped_on_side_studs() -> None:
    m, _ = _build()
    snot = [p for p in m.parts if p["part"] in ginger.SIDE_STUDS and "band" in p["note"]]
    # every side stud of the eave course, and the odd 1 x 1 a scallop course ends a run with, carries a bead
    studs = sum(len(ginger.SIDE_STUDS[p["part"]]) for p in snot if "dots" in p["note"])
    studs += sum(1 for p in snot if "scallop" in p["note"] and p["part"] == "87087")
    beads = [p for p in m.parts if p["part"] == "98138" and p["note"] == "wall band bead"]
    assert beads and studs == len(beads), (studs, len(beads))           # a bead on every side stud at the eave
    lobes = [p for p in snot if "scallop" in p["note"] and p["part"] == "11211"]
    quarters = [p for p in m.parts if p["part"] == "25269" and p["note"] == "wall band scallop"]
    assert lobes and len(quarters) == 2 * len(lobes)                    # the sill-height course: lobes in pairs
    corners = [p for p in m.parts if p["note"] == "wall corner bead"]
    assert len({(round(p["lo"][0]), round(p["lo"][2])) for p in corners}) == 4


def test_casements_door_and_gable_window() -> None:
    m, _ = _build()
    n = _notes(m)
    frames = [p for p in m.parts if p["part"] == "60594"]
    panes = [p for p in m.parts if p["part"] == "60607"]
    assert len(frames) == 4 and len(panes) == 8                         # four wide, two latticed panes each
    assert n["wall window arch"] == 4 and n["wall lit room"] == 12           # an arch over each, a lit fanlight
    assert all(p["colour"] == ginger.LIT for p in m.parts if "lit" in p["note"])
    assert [p["part"] for p in m.parts].count("60596") == 1 and [p["part"] for p in m.parts].count("60623") == 1
    sticks = Counter(p["colour"] for p in m.parts if p["note"] == "wall candy stick")
    assert sticks[lib2.RED] == sticks[lib2.WHITE] == 18
    assert n["gable round window"] == 1 and n["gable window lattice"] == 1


def test_roof_is_dressed_thin_at_the_ridge_and_the_verges() -> None:
    m, info = _build()
    n = _notes(m)
    for note in ("ginger eave icing", "ginger eave candy", "ginger drip", "ginger scallop", "ginger peppermint",
                 "ginger chocolate", "ginger ridge bead", "ginger ridge candy"):
        assert n[note] > 0, note
    # the ridge: the halves at a 2 x 1 slope's own pitch, so the white cap of such slopes carries the planes on
    # through the ridge, the same at both gables; piped rounds on its top studs a plate over it
    assert info["roof"]["pitch"] == (50.2, 50.2), info["roof"]["pitch"]
    cap = [p for p in m.parts if p["note"] == "ridge cap"]
    assert cap and all(p["colour"] == ginger.ICING and p["part"] == "3040b" for p in cap)
    kb = info["roof"]["beam"][0]
    beads = [p for p in m.parts if p["note"] in ("ginger ridge bead", "ginger ridge candy")]
    assert beads and all(abs(p["lo"][1] - (kb + 5 + 2) * 8) < 0.5 for p in beads), {p["lo"][1] for p in beads}
    # the bargeboards: two plates and a tile, white, a thin line of icing on the roof's edge (a plate alone fails
    # the audit's ridge, as TECHNIQUES.md says); no drips hung under the rakes (they read as stray parts: c4)
    boards = [p for p in m.parts if p["note"] == "bargeboard"]
    assert boards and all(p["colour"] == ginger.ICING for p in boards)
    assert not any(p["part"] in ("3010", "3622", "3004", "3009", "6111", "6112", "3008") for p in boards)
    assert n["ginger rake drip"] == 0
    hinges = [p for p in m.parts if p["part"] in ("3937", "3938")]
    assert hinges and all(p["colour"] in (ginger.WALL, ginger.CHOC) for p in hinges)


def test_gables_are_closed_up_the_rake() -> None:
    _, info = _build()
    for g in info["gables"]:
        assert g["courses"] >= 3
    assert info["gables"][1]["window"] is not None


def test_tower_link_chimney_and_calm_ground() -> None:
    m, info = _build()
    n = _notes(m)
    corners = Counter(p["colour"] for p in m.parts if p["note"] == "tower candy corner")
    assert corners[lib2.RED] > 0 and corners[lib2.WHITE] > 0            # candy-stick trim
    assert n["tower window"] == 4 and n["tower spire needle"] == 9 and n["tower spire roof"] == 4
    assert n["tower band scallop"] == 2 * n["tower band"] > 0                 # lobes, not pairs of beads
    assert n["link"] > 0 and n["snow bank"] == 0
    assert n["gumdrop"] <= 3 and n["tree"] <= 3 and n["candy path"] <= 3   # at most a couple of pieces by the door
    assert len({p["colour"] for p in m.parts if "candy" in p["note"] and p["part"] in ("98138", "6141")}) >= 4
    assert info["tower"]["top"] > info["roof"]["top"]


def test_other_roof_styles_untouched() -> None:
    assert "dress" not in lib2.ROOF_STYLES["slate"] and "cap" not in lib2.ROOF_STYLES["slate"]
    assert "verge_runs" not in lib2.ROOF_STYLES["slate"]
    assert callable(lib2.ROOF_STYLES["ginger"]["dress"])
