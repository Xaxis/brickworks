"""BrickManBill's houseboat whose roof lifts (tools/designlib/houseboat.py; showcase17, February's "Tiny homes").

The hull is one line round a rounded bow: its 4 x 4 corner-round bricks, the deck's corner-round plate (its white
edge the sheer line) and the gunwale's and deck's nested corner-round tiles all share their arc's centre, and the
deck's plate covers the whole hull. The roof is one lid on tilting hinges along its far eave: the file's motion
turns a hinge top, the lid swings clear of everything that stays, nothing inside stands into the ceiling it closes
onto, and the water by the bow's arc keeps off it. The physical proof is the audit (src/dev/roof_audit.gd) of the
model shut, half lifted, lifted and with the roof off, and the app's play_motion both ways
(bench/results/showcase17-2026-12-30/FINDINGS.txt).
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import houseboat  # noqa: E402
import lib2  # noqa: E402
import lorry  # noqa: E402
import signalbox  # noqa: E402

_BUILD = {}


def _build():
    if not _BUILD:
        _BUILD["m"], _BUILD["info"] = houseboat.closeup()
    return _BUILD["m"], _BUILD["info"]


def _parts(m, note):
    return [p for p in m.parts if p["note"] == note]


def test_the_close_up_has_no_problem_and_no_seam() -> None:
    m, _ = _build()
    assert m.problems == []
    assert signalbox.seams(m) == []


def test_the_bow_rounds_share_one_centre_course_by_course() -> None:
    m, _ = _build()
    for (cx, cz), _q in houseboat.corners(houseboat.CLOSE_L, ("round", "cut")):
        centre = (cx * lib2.STUD, cz * lib2.STUD)
        # 48092, 27507 and 79393 have their origin on their arc's centre
        for note, part, n in (("hull round", "48092", 2), ("gunwale round", "27507", 1), ("deck round", "79393", 1)):
            at = [p for p in _parts(m, note) if p["part"] == part
                  and abs(p["origin"][0] - centre[0]) < 0.01 and abs(p["origin"][2] - centre[1]) < 0.01]
            assert len(at) == n, (note, part, centre, len(at))


def test_the_deck_plate_covers_the_whole_hull_so_its_edge_runs_unbroken() -> None:
    m, _ = _build()
    covered = set()
    for p in m.parts:
        if p["note"] not in ("deck plate", "deck round"):
            continue
        lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
        if abs(lo[1] - houseboat.Y_DECK * lib2.PLATE) > 0.01:
            continue
        for x in range(int(lo[0] // lib2.STUD), int((hi[0] - 0.5) // lib2.STUD) + 1):
            for z in range(int(lo[2] // lib2.STUD), int((hi[2] - 0.5) // lib2.STUD) + 1):
                covered.add((x, z))
    assert covered >= houseboat.hull_cells(houseboat.CLOSE_L, ("round", "cut"))


def test_the_motion_turns_a_hinge_top_and_the_lid_swings_clear() -> None:
    m, info = _build()
    top = info["roof"]["hinge_top"]
    assert m.parts[top]["part"] == "3938"
    lines = houseboat.lift_lines(m, top)
    assert lines[1].endswith(lorry._ref(m, top)) and " TURN " in lines[1]
    assert lines[-1].split()[-2] == lib2._num(houseboat.LIFT)
    assert lorry.turn_sweep(m, info["roof"]["parts"], houseboat.PIN, houseboat.STILL * houseboat.LIFT) == []
    # and the sweep finds what would stop it: a part standing on the far eave's line
    m2, info2 = houseboat.closeup()
    x0, _ = houseboat.CLOSE_CAB
    m2.add("3005", lib2.WHITE, x0 + 4, houseboat.Y_ROOF + 4, 0, note="in the way")
    assert lorry.turn_sweep(m2, info2["roof"]["parts"], houseboat.PIN, houseboat.STILL * houseboat.LIFT) != []


def test_nothing_inside_stands_into_the_ceiling() -> None:
    m, info = _build()
    lid = set(info["roof"]["parts"])
    ceiling = (houseboat.Y_ROOF - 1) * lib2.PLATE
    x0, xr = houseboat.CLOSE_CAB
    for i, p in enumerate(m.parts):
        if i in lid:
            continue
        lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
        # the room: inside the walls
        inside = ((x0 + 1) * lib2.STUD < hi[0] - 0.5 and lo[0] + 0.5 < xr * lib2.STUD
                  and (houseboat.Z0 + 1) * lib2.STUD < hi[2] - 0.5 and lo[2] + 0.5 < houseboat.ZF * lib2.STUD)
        if inside:
            assert hi[1] <= ceiling + 0.01, (p["note"], p["part"], hi[1], ceiling)


def test_the_water_by_the_bow_keeps_off_the_arc() -> None:
    m, _ = _build()
    for p in _parts(m, "water by the bow"):
        lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
        mid = ((lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2)
        k = houseboat.in_corner((int(mid[0] // lib2.STUD), int(mid[1] // lib2.STUD)), houseboat.CLOSE_L,
                                ("round", "cut"))
        assert k is not None
        (cx, cz), _q = k
        d = math.hypot(mid[0] - cx * lib2.STUD, mid[1] - cz * lib2.STUD)
        assert d > houseboat.R * lib2.STUD, (p["part"], d)


def test_the_lids_underside_is_finished_but_over_its_hinges() -> None:
    m, info = _build()
    tiles = {(int(p["origin"][0] // lib2.STUD), int(p["origin"][2] // lib2.STUD))
             for p in m.parts if p["part"] == "11203"}
    x0, xr = houseboat.CLOSE_CAB
    blocks = (xr - x0 + 3) // 2 * (houseboat.W // 2)
    # every 2 x 2 block under the lid but the hinge's and the two back corners'
    assert len(tiles) == blocks - 3
    assert all(p["colour"] == houseboat.CEILING for p in m.parts if p["note"] == "ceiling")
