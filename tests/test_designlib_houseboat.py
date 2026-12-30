"""BrickManBill's houseboat whose roof lifts (tools/designlib/houseboat.py; showcase17, February's "Tiny homes").

Built and looked at in modules. Module 1, the hull, the water and the bank: the hull is one line round its rounded
ends (its 4 x 4 corner-round bricks, the deck's corner-round plate whose white edge is the sheer line, and the
gunwale's and deck's nested corner-round tiles all share their arc's centre; the deck plate covers the whole hull),
the water meets the hull all round (footing plates under its shell, flush with the water's tiles) with white
ripples touching its sides, and the bank, staithe and reeds are one piece with it. Module 2, the walls: one board a
course from corner post to corner post, each on a side stud, the boards' joints off the bricks' and the course
under's, nothing open across the walls' height (check_design's seam rule). The physical proof is the audit
(src/dev/roof_audit.gd) and the app's renders (bench/results/showcase17-2026-12-30/FINDINGS.txt).
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import houseboat  # noqa: E402
import lib2  # noqa: E402
import signalbox  # noqa: E402

_BUILT = {}


def _module(n):
    if n not in _BUILT:
        _BUILT[n] = houseboat.module1() if n == 1 else houseboat.module2()
    return _BUILT[n]


def _parts(m, note):
    return [p for p in m.parts if p["note"] == note]


def _cells(p):
    lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
    return {(x, z) for x in range(int(lo[0] // lib2.STUD), int((hi[0] - 0.5) // lib2.STUD) + 1)
            for z in range(int(lo[2] // lib2.STUD), int((hi[2] - 0.5) // lib2.STUD) + 1)}


def test_each_module_has_no_problem_and_no_seam() -> None:
    for n in (1, 2):
        m, _ = _module(n)
        assert m.problems == [], (n, m.problems[:3])
        assert signalbox.seams(m) == [], n


def test_the_ends_rounds_share_one_centre_course_by_course() -> None:
    m, _ = _module(1)
    for (cx, cz), _q in houseboat.corners(houseboat.FULL_L, ("round", "round")):
        centre = (cx * lib2.STUD, cz * lib2.STUD)
        # 48092, 27507 and 79393 have their origin on their arc's centre
        for note, part, n in (("hull round", "48092", 2), ("gunwale round", "27507", 1), ("deck round", "79393", 1)):
            at = [p for p in _parts(m, note) if p["part"] == part
                  and abs(p["origin"][0] - centre[0]) < 0.01 and abs(p["origin"][2] - centre[1]) < 0.01]
            assert len(at) == n, (note, part, centre, len(at))


def test_the_deck_plate_covers_the_whole_hull_so_its_edge_runs_unbroken() -> None:
    m, _ = _module(1)
    covered = set()
    for p in m.parts:
        lo, _hi = lib2.box_of(p["part"], p["M"], p["origin"])
        if p["note"] in ("deck plate", "deck round") and abs(lo[1] - houseboat.Y_DECK * lib2.PLATE) < 0.01:
            covered |= _cells(p)
    assert covered >= houseboat.hull_cells(houseboat.FULL_L, ("round", "round"))


def test_the_water_meets_the_hull_all_round_and_ripples_touch_its_sides() -> None:
    m, info = _module(1)
    hull = houseboat.hull_cells(houseboat.FULL_L, ("round", "round"))
    level = houseboat.Y_WATER * lib2.PLATE
    at_level = set()
    for p in m.parts:
        lo, _hi = lib2.box_of(p["part"], p["M"], p["origin"])
        if abs(lo[1] - level) < 0.01:
            at_level |= _cells(p)
    # every cell round the hull holds a water-level part: no gap shows the base
    ring = {(x + dx, z + dz) for (x, z) in hull for dx in (-1, 0, 1) for dz in (-1, 0, 1)} - hull
    assert ring <= at_level, sorted(ring - at_level)[:5]
    ripples = _parts(m, "ripple")
    assert len(ripples) >= 8
    for p in ripples:
        assert any((x + dx, z + dz) in hull for (x, z) in _cells(p) for dx in (-1, 0, 1) for dz in (-1, 0, 1))


def test_every_board_sits_on_a_side_stud_and_each_row_runs_corner_to_corner() -> None:
    m, info = _module(2)
    x0, xr = houseboat.CAB
    studs = {}
    for p in m.parts:
        if p["note"] == "wall" and p["part"] in houseboat.SIDES.values():
            lo, _hi = lib2.box_of(p["part"], p["M"], p["origin"])
            studs.setdefault(round(lo[1]), set()).update(_cells(p))
    boards = _parts(m, "board")
    assert boards
    rows = {}
    for p in boards:
        lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
        # a course's board: 20 tall, its foot 4 over the course's foot (the shadow line), 8 proud of the wall
        assert abs((hi[1] - lo[1]) - 20) < 0.01 and abs(lo[1] % 24 - (houseboat.Y_WALL * 8 + 4) % 24) < 0.01
        depth = min(hi[0] - lo[0], hi[2] - lo[2])
        assert abs(depth - 8) < 0.01
        # on a stud: a side-stud brick of its course in a cell behind it
        course_y = lo[1] - 4
        behind = {(x, z) for (x, z) in _cells(p)} | {(x + dx, z + dz) for (x, z) in _cells(p)
                                                    for dx in (-1, 0, 1) for dz in (-1, 0, 1)}
        assert any(abs(y - course_y) < 0.5 and behind & cs for y, cs in studs.items()), p
        rows.setdefault((round(lo[1]), round(lo[0]) if hi[0] - lo[0] < 9 else round(lo[2])), []).append(
            (lo, hi))
    # the front's rows: from the post's arm to the other's, broken only by the windows
    holes = {a + k for (w, a) in houseboat.WINDOWS if w == "front" for k in (0, 1)}
    for c in range(houseboat.COURSES):
        y = (houseboat.Y_WALL + 3 * c) * 8 + 4
        front = [(lo, hi) for (lo, hi) in (lib2.box_of(p["part"], p["M"], p["origin"]) for p in boards)
                 if abs(lo[1] - y) < 0.01 and abs(lo[2] - (houseboat.ZF + 1) * lib2.STUD) < 0.01]
        cells = {x for (lo, hi) in front for x in range(int(lo[0] // 20), int((hi[0] - 0.5) // 20) + 1)}
        want = set(range(x0 + 1, xr)) - (holes if c else set())
        assert cells == want, (c, sorted(want - cells), sorted(cells - want))


def test_no_side_stud_shows_where_no_board_covers_it() -> None:
    m, _ = _module(2)
    x0, xr = houseboat.CAB
    covered = set()
    for p in _parts(m, "board"):
        lo, _hi = lib2.box_of(p["part"], p["M"], p["origin"])
        covered |= {(round(lo[1] - 4), c) for c in _cells(p)}
    sides = [p for p in m.parts if p["note"] == "wall" and p["part"] in houseboat.SIDES.values()]
    assert sides
    for p in sides:
        lo, _hi = lib2.box_of(p["part"], p["M"], p["origin"])
        for (x, z) in _cells(p):
            # the stud's cell: one out from the brick's own, through the wall's face
            out = ((x, z + 1) if z == houseboat.ZF else (x, z - 1) if z == houseboat.Z0
                   else (x - 1, z) if x == x0 else (x + 1, z))
            assert (round(lo[1]), out) in covered, (p["part"], (x, z), lo[1])
