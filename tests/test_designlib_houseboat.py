"""BrickManBill's houseboat whose roof lifts (tools/designlib/houseboat.py; showcase17, February's "Tiny homes").

Built and looked at in modules, then joined. Module 1, the hull, the water and the bank: the hull is one line round
its rounded ends (its 4 x 4 corner-round bricks, the deck's corner-round plate whose white edge is the sheer line, and
the gunwale's and deck's nested corner-round tiles all share their arc's centre; the deck plate covers the whole
hull), the water meets the hull all round (footing plates under its shell, flush with the water's tiles) with a
white line of ripples touching its sides. Module 2, the walls: weatherboard of 1-wide plates, a plate a board, from
corner post to corner post, white posts, frames and sills flush in it, one white tile for the wall plate, nothing
open across the walls' height (check_design's seam rule). The whole: the rooms inside, the life on deck and ashore,
the roof on its hinges with its lift. The physical proof is the audit (src/dev/roof_audit.gd) and the app's renders
(bench/results/showcase17-2026-12-30/FINDINGS.txt).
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
        _BUILT[n] = {1: houseboat.module1, 2: houseboat.module2, 3: houseboat.full}[n]()
    return _BUILT[n]


def _parts(m, note):
    return [p for p in m.parts if p["note"] == note]


def _cells(p):
    lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
    return {(x, z) for x in range(int(lo[0] // lib2.STUD), int((hi[0] - 0.5) // lib2.STUD) + 1)
            for z in range(int(lo[2] // lib2.STUD), int((hi[2] - 0.5) // lib2.STUD) + 1)}


def _layers(p):
    lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
    return range(round(lo[1] / lib2.PLATE), round(hi[1] / lib2.PLATE))


def test_each_module_and_the_whole_have_no_problem_and_no_seam() -> None:
    for n in (1, 2, 3):
        m, _ = _module(n)
        assert m.problems == [], (n, m.problems[:3])
        assert signalbox.seams(m) == [], n


def test_the_whole_is_within_the_part_bound() -> None:
    m, _ = _module(3)
    assert 400 <= len(m.parts) <= 1100, len(m.parts)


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


def test_the_water_meets_the_hull_all_round_and_white_ripples_touch_its_sides() -> None:
    m, _ = _module(3)
    hull = houseboat.hull_cells(houseboat.FULL_L, ("round", "round"))
    level = houseboat.Y_WATER * lib2.PLATE
    at_level = set()
    for p in m.parts:
        lo, _hi = lib2.box_of(p["part"], p["M"], p["origin"])
        if abs(lo[1] - level) < 0.01:
            at_level |= _cells(p)
    # every cell round the hull holds a water-level part (water, ripple, footing, reed foot, a duckling's
    # water): no gap shows the base
    ring = {(x + dx, z + dz) for (x, z) in hull for dx in (-1, 0, 1) for dz in (-1, 0, 1)} - hull
    ring -= set(houseboat.DUCKLINGS)
    assert ring <= at_level, sorted(ring - at_level)[:5]
    ripples = _parts(m, "ripple")
    assert len(ripples) >= 12
    # medium azure and clear, no solid white (white dashes read as a road's lane line: the lead's look)
    assert {p["colour"] for p in ripples} <= {houseboat.AZURE, lib2.TRANS_CLEAR}
    # each on the row touching the hull or the next one out, most touching it
    near = range(-2, 3)
    for p in ripples:
        assert any((x + dx, z + dz) in hull for (x, z) in _cells(p) for dx in near for dz in near), p["origin"]
    assert sum(1 for p in ripples if any((x + dx, z + dz) in hull for (x, z) in _cells(p)
                                         for dx in (-1, 0, 1) for dz in (-1, 0, 1))) >= len(ripples) // 2
    # the shallows: trans light blue round the hull, dark blue beyond
    shallows = _parts(m, "water shallows")
    assert shallows and all(p["colour"] == houseboat.TLB for p in shallows)
    assert all(p["colour"] == houseboat.BASE for p in _parts(m, "water"))
    # no ripple is a round blob: every ripple is a plain straight tile
    assert {p["part"] for p in _parts(m, "ripple")} <= set(lib2.TILE1.values())


def test_every_wall_cell_is_closed_by_a_board_post_frame_sill_or_door() -> None:
    m, _ = _module(2)
    x0, xr = houseboat.CAB
    wall_cells = ({(x, z) for x in range(x0, xr + 1) for z in (houseboat.Z0, houseboat.ZF)} |
                  {(x, z) for x in (x0, xr) for z in range(houseboat.Z0, houseboat.ZF + 1)})
    filled = set()
    for p in m.parts:
        if p["note"] in ("board", "board (turns in)", "corner post", "sill", "window", "door", "hinge corbel"):
            for c in _cells(p) & wall_cells:
                filled |= {(c, k) for k in _layers(p)}
    want = {(c, houseboat.Y_WALL + k) for c in wall_cells for k in range(houseboat.LAYERS)}
    assert want <= filled, sorted(want - filled)[:5]


def test_the_boards_are_plates_a_stud_thick_in_the_walls_colour_and_the_trim_is_flush_white() -> None:
    m, _ = _module(2)
    boards = _parts(m, "board")
    assert len(boards) > 100
    for p in boards:
        lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
        assert abs((hi[1] - lo[1]) - lib2.PLATE) < 0.01, p["part"]
        assert abs(min(hi[0] - lo[0], hi[2] - lo[2]) - lib2.STUD) < 0.01, p["part"]
        assert p["colour"] == houseboat.WALL
    # the wall plate: one white tile course, no studs
    band = _parts(m, "wall plate")
    assert band and all(p["part"] in lib2.TILE1.values() and p["colour"] == houseboat.TRIM for p in band)
    for note in ("corner post", "sill", "window"):
        assert all(p["colour"] == houseboat.TRIM for p in _parts(m, note)), note
    # windows 2 wide and 3 high on the long sides, at least two a side
    for wall in ("front", "back"):
        assert sum(1 for (w, _a) in houseboat.WINDOWS if w == wall) >= 2
    assert {p["part"] for p in _parts(m, "window")} >= {"60593"}


def test_the_sitting_room_stands_where_the_hero_sees_in_over_the_near_wall() -> None:
    m, info = _module(3)
    x0, xr = houseboat.CAB
    # the stove, the armchair and the table in the far half of the room, at its stern end
    for note in ("stove", "armchair", "table top"):
        ps = _parts(m, note)
        assert ps, note
        for p in ps:
            lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
            assert hi[2] <= 6 * lib2.STUD + 0.5, (note, hi[2])
            assert lo[0] >= (xr - 6) * lib2.STUD - 0.5, (note, lo[0])
    # the flue reaches up to the chimney's cell under the crown
    assert info["roof"]["chimney"]


def test_the_roof_lifts_on_its_hinges_and_everything_over_the_walls_is_in_it() -> None:
    m, info = _module(3)
    roof = set(info["roof"]["parts"])
    assert info["roof"]["hinge_top"] in roof
    lines = houseboat.lift_lines(m, info["roof"]["hinge_top"])
    assert any("MOTION_KEY" in ln and ln.rstrip().endswith("EASE") for ln in lines)
    top = houseboat.Y_BAND + 1
    for i, p in enumerate(m.parts):
        lo, _hi = lib2.box_of(p["part"], p["M"], p["origin"])
        x0, xr = houseboat.CAB
        over_cabin = x0 - 1 <= lo[0] / lib2.STUD <= xr + 1 and 0 <= lo[2] / lib2.STUD < houseboat.W
        if over_cabin and lo[1] >= top * lib2.PLATE - 0.5 and p["note"] not in ("fisherman", "fishing rod"):
            assert i in roof, (p["part"], p["note"])


def test_the_shore_and_decks_are_lived_in() -> None:
    m, _ = _module(3)
    for note in ("fisherman", "fishing rod", "tiller", "mooring line", "bench seat", "water butt",
                 "duckling", "frog", "gull", "teapot", "kettle", "bed", "chest of drawers"):
        assert _parts(m, note), note
