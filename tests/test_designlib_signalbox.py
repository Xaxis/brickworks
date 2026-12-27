"""The signal box (tools/designlib/signalbox.py): bargeboards that read as one board and hide the roof's underside,
walls of three depths, and walls with no seam.

The lead's look at techridge's vignette: the verge read as a stair of plate edges, the far half's underside showed
rows of plate tubes from the Hero, the surrounds were heavy blocks, and the walls' corners were laid apart
(check_design: a seam 14 plates). These hold the box to the answers: each board a run of 2-wide tiles standing past
the panel's edge and hanging under it, deep enough that no ray from the Hero reaches the panel's underside behind
it, its eave end the quarter-round tile; sills a door-rail plate, piers and plinth a stud proud and nothing
prouder; no line nothing crosses for six plates (check_design's own rule, re-read here); and the roof closed from
every camera. The physical proof is src/dev/roof_audit.gd --gate (bench/results/showcase13-2026-12-27/FINDINGS.txt).
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import lib2  # noqa: E402
import ridgegap  # noqa: E402
import signalbox  # noqa: E402

HERO = ridgegap.VIEWS["hero"]
_MODULE = {}


def _module():
    if not _MODULE:
        _MODULE["m"], _MODULE["info"] = signalbox.module()
    return _MODULE["m"], _MODULE["info"]


def test_the_roof_is_closed_and_every_verge_has_a_board_with_a_shaped_end() -> None:
    m, info = _module()
    g = info["gaps"]
    assert g["closed"], g
    assert g["gable_lo"] <= 2 and g["gable_hi"] <= 2 and g["ridge"] <= 2 and g["apex_step"] <= 2, g
    boards = [p for p in m.parts if p["note"] == "bargeboard"]
    tails = [p for p in boards if p["part"] == "27925"]
    assert len(tails) == 4, len(tails)                     # each half's two verges end in the quarter round
    # the two boards of a gable are one mirrored pair whose top corners meet at the apex (the front's board once ran
    # on past it over the ridge's lap and stood over the back's like a slab: the lead's look at m4)
    for gable_end in (min, max):
        edge = gable_end(p["lo"][0] for p in boards)
        tiles = [p for p in boards if p["lo"][0] == edge and p["part"] != "36841"]
        ends = [p for p in tiles if p["part"] == "27925"]
        apex = (min(lib2.box_of(p["part"], p["M"], p["origin"])[0][2] for p in ends)
                + max(lib2.box_of(p["part"], p["M"], p["origin"])[1][2] for p in ends)) / 2
        boxes = [(p["part"], lib2.box_of(p["part"], p["M"], p["origin"])) for p in tiles]
        back = sorted((round(apex - hi[2]), round(apex - lo[2]), part) for part, (lo, hi) in boxes
                      if hi[2] <= apex + 1)
        front = sorted((round(lo[2] - apex), round(hi[2] - apex), part) for part, (lo, hi) in boxes
                       if lo[2] >= apex - 1)
        assert len(back) + len(front) == len(tiles), (edge, boxes)
        assert back == front, (edge, back, front)
        assert back[0][0] == 0, (edge, back)                # the top pieces meet at the apex
    # every tile is held: a bracket under it (the audit's held check is the proof; here at least one each)
    assert info["boards"]["brackets"] >= info["boards"]["tiles"], info["boards"]


def test_a_board_stands_past_the_panel_and_hangs_deep_enough_to_hide_the_underside_from_the_hero() -> None:
    m, info = _module()
    x_wall = 2 * 20                                         # the -x gable wall's outer face (module x0 = 2)
    verge = x_wall - 20                                     # the verge column's outer edge (one stud of overhang)
    near = [p for p in m.parts if p["note"] == "bargeboard" and p["hi"][0] <= verge]
    assert near
    for p in near:
        assert abs(p["hi"][0] - (verge - 4)) < 0.5 and abs(p["lo"][0] - (verge - 12)) < 0.5, (p["lo"], p["hi"])
    # in each half's own frame the board runs from 20 under the panel to 20 over it, its face 12 past the panel's
    # edge. A Hero ray leaving the panel's underside toward the camera drops (along the half's normal) by the
    # Hero's share per LDU it travels toward -x: from the verge column's far edge (32 LDU behind the board's face)
    # it must still meet the board; a bracket's plate (8 under the panel) is behind its own upright, 16 back
    hx, hy, hz = HERO
    a = math.radians(45)
    for nz in (math.sin(a), -math.sin(a)):                 # the two halves' undersides' normals, toward z
        n = (0.0, -math.cos(a), nz)
        drop = (n[0] * hx + n[1] * hy + n[2] * hz) / abs(hx)
        if drop <= 0:
            continue                                        # that half's underside faces away from the Hero
        assert drop * (20 + 12) < 20, drop
        assert 8 + drop * 16 < 20, drop


def test_walls_are_three_depths_and_nothing_heavier() -> None:
    m, _info = _module()
    zf = 2 + signalbox.D                                    # the front wall's face, studs (module z0 = 2)
    proud = {}
    for p in m.parts:
        if p["note"] in ("sill", "pier", "pier cap", "plinth", "water table", "lintel"):
            proud[p["note"]] = max(proud.get(p["note"], -99), signalbox.whole_box(p)[1][2] - zf * 20)
    assert proud["lintel"] <= 0.5, proud                    # flush: a course of buff brick, not a block
    assert 8 <= proud["sill"] <= 10, proud                  # a door-rail plate's rail, 9 proud
    assert proud["pier"] == 20 and proud["plinth"] == 20, proud
    assert max(proud.values()) <= 20, proud
    sills = [p for p in m.parts if p["note"] == "sill"]
    assert sills and all(p["part"] == "32028" for p in sills)
    assert all(p["hi"][1] - p["lo"][1] <= 8.5 for p in sills)     # one plate course


def test_no_line_runs_six_plates_with_nothing_across_it() -> None:
    m, _info = _module()
    assert signalbox.seams(m) == [], signalbox.seams(m)[:5]


def test_the_seam_rule_finds_corners_laid_apart() -> None:
    # four walls laid side by side without bonding: every corner a line nothing crosses (the vignette's fault)
    m = lib2.Model("apart")
    rng = random.Random(1)
    lib2.woven(m, {(i, k) for i in range(10) for k in range(8)}, 0, lib2.GREEN, rng)
    for k in range(5):
        y = 2 + 3 * k
        lib2.run(m, signalbox.BRICK1, lib2.TAN, 1, y, 1, 8, "x", rng)
        lib2.run(m, signalbox.BRICK1, lib2.TAN, 1, y, 6, 8, "x", rng)
        lib2.run(m, signalbox.BRICK1, lib2.TAN, 1, y, 2, 4, "z", rng)
        lib2.run(m, signalbox.BRICK1, lib2.TAN, 8, y, 2, 4, "z", rng)
    found = signalbox.seams(m)
    assert any(f[1] == "z" and f[2] in (2, 6) and f[0] >= 15 for f in found), found
    # and the ring bonds them: the same walls by signalbox.ring have none
    m2 = lib2.Model("ring")
    lib2.woven(m2, {(i, k) for i in range(10) for k in range(8)}, 0, lib2.GREEN, rng)
    signalbox.ring(m2, 1, 1, 8, 6, 2, [(3, lib2.TAN, None)] * 5, rng)
    assert signalbox.seams(m2) == [], signalbox.seams(m2)[:5]


_BUILD = {}


def _build():
    if not _BUILD:
        _BUILD["m"], _BUILD["info"] = signalbox.build()
    return _BUILD["m"], _BUILD["info"]


def test_the_build_is_a_set_s_size_closed_seam_free_and_clean() -> None:
    m, info = _build()
    assert 500 <= m.count() <= 1000, m.count()
    assert m.problems == [] and m.floating() == [], (m.problems[:5], m.floating()[:5])
    assert info["gaps"]["closed"], info["gaps"]
    assert signalbox.seams(m) == [], signalbox.seams(m)[:5]
    for p in m.parts:
        assert lib2.made_in(p["part"], p["colour"]), (p["part"], p["colour"], p["note"])


def test_the_base_has_an_even_rhythm_and_the_cab_glass_on_three_sides() -> None:
    m, _info = _build()
    x0, z0, W, D = signalbox.BX, signalbox.BZ, signalbox.W, signalbox.D
    # matched windows at one sill height, front and back three each; a pier wrapping every corner
    wins = [p for p in m.parts if p["note"] == "locking room window"]
    assert len({round(p["lo"][1]) for p in wins}) == 1, sorted({round(p["lo"][1]) for p in wins})
    front = [p for p in wins if p["lo"][2] >= (z0 + D - 1) * 20 - 1]
    back = [p for p in wins if p["hi"][2] <= (z0 + 1) * 20 + 1]
    assert len(front) == 3 and len(back) == 3, (len(front), len(back))
    piers = [p for p in m.parts if p["note"] == "corner pier"]
    for cx, cz in ((x0 - 1, z0 - 1), (x0 + W, z0 - 1), (x0 - 1, z0 + D), (x0 + W, z0 + D)):
        assert any(p["lo"][0] <= cx * 20 + 10 <= p["hi"][0] and p["lo"][2] <= cz * 20 + 10 <= p["hi"][2]
                   for p in piers), (cx, cz)
    # sashes on the front, the -x end and the back; the door in the +x end
    sashes = [p for p in m.parts if p["note"] == "cab window"]
    by_wall = {"front": 0, "back": 0, "left": 0, "right": 0}
    for p in sashes:
        if p["lo"][2] >= (z0 + D - 1) * 20 - 1:
            by_wall["front"] += 1
        elif p["hi"][2] <= (z0 + 1) * 20 + 1:
            by_wall["back"] += 1
        elif p["hi"][0] <= (x0 + 1) * 20 + 1:
            by_wall["left"] += 1
        else:
            by_wall["right"] += 1
    assert by_wall["front"] == 7 and by_wall["left"] == 3 and by_wall["back"] >= 2 and by_wall["right"] == 0, by_wall
    assert any(p["part"] == "60596" for p in m.parts)


def test_a_finial_stands_on_each_gable_s_apex_line_and_the_stair_is_tied_to_the_landing() -> None:
    m, _info = _build()
    z0, D = signalbox.BZ, signalbox.D
    apex = (z0 + D / 2) * 20
    fin = [p for p in m.parts if p["note"] == "finial"]
    for p in fin:
        assert abs((p["lo"][2] + p["hi"][2]) / 2 - apex) < 0.5          # every piece on the apex's line
    # each finial's tip stands over the ridge (the lead's look at v17: under the boards' meeting it read as a stove
    # pipe in front of the gable), and the post above the boards is a column out from theirs (check_design's seam)
    ridge = max(p["hi"][1] for p in m.parts if "slate" in (p["note"] or ""))
    cones = [p for p in fin if p["part"] == "4589"]
    assert len(cones) == 2 and all(p["hi"][1] > ridge + 4 for p in cones), (ridge, [p["hi"] for p in cones])
    boards = [p for p in m.parts if p["note"] == "bargeboard"]
    for c in cones:
        near = min(abs(c["lo"][0] - b["hi"][0]) if c["lo"][0] < 300 else abs(b["lo"][0] - c["hi"][0])
                   for b in boards)
        assert near >= 8, near
    # the stair's top tab carries a plate, and a 2 x 4 tile spans it and the deck's front row
    head = [p for p in m.parts if p["note"] == "stair head" and p["part"] == "87079"]
    assert len(head) == 1 and head[0]["hi"][2] - head[0]["lo"][2] == 40, head


def test_every_part_is_made_in_its_colour_and_stands_on_something() -> None:
    m, _info = _module()
    assert m.problems == [], m.problems[:5]
    assert m.floating() == [], [m.parts[i]["note"] for i in m.floating()[:5]]
    for p in m.parts:
        assert lib2.made_in(p["part"], p["colour"]), (p["part"], p["colour"], p["note"])


def test_a_laid_track_shows_no_stud_and_its_rails_stand_over_the_sleepers() -> None:
    import gallery
    m = lib2.Model("track")
    gallery.laid_track(m, 0, 20, 0, 0, random.Random(3))
    assert m.problems == [], m.problems[:5]
    covered = set()
    for p in m.parts:
        lo, hi = signalbox.whole_box(p)
        assert lo[1] >= 0, p
        covered |= {(i, k) for i in range(int(lo[0] // 20), int((hi[0] - 0.5) // 20) + 1)
                    for k in range(int(lo[2] // 20), int((hi[2] - 0.5) // 20) + 1)}
    assert covered >= {(i, k) for i in range(20) for k in range(10)}, sorted({(i, k) for i in range(20)
                                                                             for k in range(10)} - covered)[:5]
    # every stud a rail plate has is under its rail tile; nothing else that shows has studs
    rails = [p for p in m.parts if p["note"] == "rail"]
    heads = [p for p in rails if p["lo"][1] >= 8]
    assert heads and all(p["part"] in gallery.RAIL_TILES.values() for p in heads)
    sleepers = [p for p in m.parts if p["note"] == "sleeper"]
    assert len(sleepers) == 7 and max(s["hi"][1] for s in sleepers) + 8 <= max(h["hi"][1] for h in heads)


def test_the_yard_furniture_stands_on_a_plate_and_keeps_off_itself() -> None:
    import detail
    m = lib2.Model("yard")
    lib2.fill(m, {(i, k) for i in range(12) for k in range(8)}, 0, lib2.GREEN, random.Random(1), note="base")
    detail.fire_buckets(m, 1, 1, 1)
    detail.coal_bunker(m, 4, 1, 1)
    detail.telegraph_pole(m, 9, 1, 3)
    detail.potted_plant(m, 1, 1, 6)
    notes = [p["note"] for p in m.parts]
    assert notes.count("fire bucket") == 2 and notes.count("coal bunker") == 2 and notes.count("telegraph pole") == 2
    assert max(p["hi"][1] for p in m.parts if p["note"] == "telegraph insulator") >= 38 * 8, "38 plates tall"
    assert m.problems == [], m.problems[:5]
    assert m.floating() == [], [m.parts[i]["note"] for i in m.floating()[:5]]
    assert signalbox.seams(m) == []
