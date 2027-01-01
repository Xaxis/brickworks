"""The longship's carved ends sculpted (tools/designlib/drakkar.py; viking3).

viking2's ship ranked 7 of 8 and every judge read its ends as blocky: the dragon and the tail were boards of plates
on edge, their outlines staircases, and the stem's side showed bare courses ahead of the strakes. These hold the new
ends to what replaced them: no plate or tile on edge anywhere in the dragon or the tail (the outline is slopes, curved
slopes and inverted curves on studs-up courses); a snout of curved slopes over an open lower jaw with teeth; a scroll
whose tip hangs inboard of the post, under its crown, rolling in; the stem's side studs all covered by the skin; the
strakes' sheer face laid only where the layer behind holds it. The physical proof of each module is the strict
audit (src/dev/roof_audit.gd --gate), in bench/results/viking3-2026-12-29/FINDINGS.txt.

viking5h: the ship's dragon is now drakkar_head's (a neck of segments on click hinges, tests/test_designlib_viking_ship
holds its joints); viking4's, which these tests describe, is drakkar.dragon4.
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import drakkar  # noqa: E402
import lib2  # noqa: E402
import longship as ls  # noqa: E402

FLAT = set(drakkar.PLATES.values()) | set(drakkar.TILES.values()) | {"3460", "3666", "3020", "3022", "3710"}


def _up(p: dict) -> bool:
    """Whether the part's own up is the world's up (studs up)."""
    return abs(p["M"][1][1] - 1.0) < 1e-6


SIDEWAYS = {"neck skin", "neck skin tile", "neck curve", "neck scale", "skull skin", "skull curve", "scroll skin",
            "scroll rim", "scroll eye", "scroll boss", "scroll skin tile", drakkar.BACKSTAY_NOTE}


# viking5h's dragon: its neck segments turn on click hinges and its jaw on a ball, all about the dragon's side axis
# (z), and their plates turn with them; past those, only the skins on side studs face sideways
TURNED = {"neck plate", "throat", "jaw", "tongue"}
SIDE_SKINS = {"neck side scale", "neck side plate"}


def test_no_plate_or_tile_stands_on_edge_but_the_sideways_skins():
    for build in (drakkar.dragon4, drakkar.tail, drakkar.dragon):
        m, info = build()
        assert info["problems"] == [], (build.__name__, info["problems"][:3])
        on_edge = [p for p in m.parts if p["part"] in FLAT and not _up(p) and p["note"] not in SIDEWAYS]
        if build is drakkar.dragon:
            # turned about z only (its up still square to z), or a skin facing straight out to a side
            on_edge = [p for p in on_edge if not (p["note"] in TURNED and abs(p["M"][2][1]) < 1e-6)
                       and not (p["note"] in SIDE_SKINS and abs(abs(p["M"][2][1]) - 1.0) < 1e-6)]
        assert on_edge == [], (build.__name__, [(p["part"], p["note"]) for p in on_edge])


def _centre(p: dict) -> tuple:
    """Where a curved part's curve is centred, in the world (x, y), from its own (drakkar.ARC_CENTRE)."""
    cx, cz = drakkar.ARC_CENTRE[p["part"]]
    v = lib2.apply(p["M"], (cx, 0.0, cz))
    return round(p["origin"][0] + v[0], 3), round(p["origin"][1] + v[1], 3)


def test_the_neck_is_built_sideways_its_outline_the_parts_own_curves():
    # viking4: viking3's studs-up neck read as a stair in every judging ("a zigzag, not an S"). The neck's two
    # sides are skins on edge on a core of side-stud bricks; its nape is one quarter disc of three round tiles one in
    # another, its throat a plate with a quarter circle cut from it, on both sides
    m, info = drakkar.dragon4()
    assert info["problems"] == []
    assert sum(p["part"] == "47905" and p["note"] == "neck core" for p in m.parts) >= 8
    for side in (1, -1):
        mine = [p for p in m.parts if p["note"] == "neck curve" and (p["lo"][2] > 0) == (side > 0)]
        nape = [p for p in mine if p["part"] in ("79393", "27925", "25269")]
        assert sorted(p["part"] for p in nape) == ["25269", "27925", "79393"]
        assert len({_centre(p) for p in nape}) == 1                   # one curve, its rings nested
        assert all(not _up(p) for p in nape)                            # on edge: the curve is seen from the side
        assert [p["part"] for p in mine if p["part"] == "35044"] == ["35044"]
        # the skins' outer face: tiles 26 LDU off the centre line, flush, studs nowhere but the one round tile's
        outer = [p for p in m.parts if p["note"] in ("neck skin tile", "neck curve", "neck scale")
                 and abs((p["hi"][2] if side > 0 else -p["lo"][2]) - 26) < 0.5]
        assert outer and all(p["part"] not in drakkar.PLATES.values() for p in outer)
    # no slot under the jaw between the skins: the core reaches the throat's curve a plate under the jaw's plates
    fill = [p for p in m.parts if p["note"] == "under the jaw" and abs(p["lo"][1] - 15 * lib2.PLATE) < 0.5]
    assert fill and max(p["hi"][0] for p in fill) >= 6 * lib2.STUD
    # the head sits on the neck's core: its jaw's foot is the neck's top
    jaw = min(p["lo"][1] for p in m.parts if p["note"] == "jaw")
    assert jaw == drakkar.NECK_TOP * lib2.PLATE
    assert max(p["hi"][1] for p in m.parts if p["note"].startswith("neck")) <= jaw + 0.5


def test_the_skull_s_back_is_rounded_the_same_way():
    m, _ = drakkar.dragon4()
    for side in (1, -1):
        curve = [p for p in m.parts if p["note"] == "skull curve" and (p["lo"][2] > 0) == (side > 0)]
        assert sorted(p["part"] for p in curve) == ["25269", "27925"] and len({_centre(p) for p in curve}) == 1
    assert not [p for p in m.parts if p["note"] == "occiput"]            # not the 45 degree slope it was


def test_the_snout_is_curved_slopes_over_an_open_jaw_with_teeth():
    m, _ = drakkar.dragon4()
    snout = [p for p in m.parts if p["note"] == "snout"]
    assert len(snout) == 3 and {p["part"] for p in snout} == {"61678"}       # 4 x 1 curved slopes, three abreast
    jaw_top = max(p["hi"][1] for p in m.parts if p["note"] == "jaw")
    snout_foot = min(p["lo"][1] for p in snout)
    teeth = [p for p in m.parts if p["note"] in ("tooth", "fang")]
    assert len(teeth) >= 4 and all(p["colour"] == drakkar.FANG for p in teeth)
    # the mouth is open: the snout's foot stands clear of the lower jaw, the teeth between
    assert snout_foot - jaw_top >= 2 * lib2.PLATE
    assert all(jaw_top - 0.5 <= p["lo"][1] and p["hi"][1] <= snout_foot + 0.5 for p in teeth if p["note"] == "tooth")


def test_the_scroll_is_built_sideways_a_ring_curling_inboard_round_a_dark_eye():
    # viking4's critics, both, first: viking3's scroll read as "a hammer or a bird's head", "a flat-topped hook
    # with a square-cut drop". Now each side is a skin whose rim is round tiles: a half ring of three studs over the
    # eye, a smaller ring falling inboard, a quarter disc turning back under the eye; the eye dark, a gold boss in it
    m, info = drakkar.tail()
    assert info["problems"] == []
    post_in = min(p["lo"][0] for p in m.parts if p["note"] == "neck" and p["hi"][1] > 90)
    for side in (1, -1):
        mine = [p for p in m.parts if (p["lo"][2] > 0) == (side > 0) and p["note"].startswith("scroll")]
        rim = [p for p in mine if p["note"] == "scroll rim"]
        assert sorted(p["part"] for p in rim) == ["25269", "27925", "79393", "79393"]
        assert all(not _up(p) for p in rim)
        half = [p for p in rim if p["part"] == "79393"]
        assert len({_centre(p) for p in half}) == 1
        c = _centre(half[0])
        assert min(p["lo"][0] for p in rim) < post_in            # it curls inboard of the post's top
        eye = [p for p in mine if p["note"] == "scroll eye"]
        assert eye and all(p["colour"] == lib2.DARK_BROWN for p in eye)
        boss = [p for p in mine if p["note"] == "scroll boss"]
        assert len(boss) == 1 and boss[0]["colour"] == drakkar.GOLD
        bc = ((boss[0]["lo"][0] + boss[0]["hi"][0]) / 2, (boss[0]["lo"][1] + boss[0]["hi"][1]) / 2)
        assert math.dist(bc, c) < 2 * lib2.STUD                   # inside the rim's ring
    # the backstay's end: a 1 x 1 plate on each skin, its stud where viking3's side stud was
    anchors = [p for p in m.parts if p["note"] == drakkar.BACKSTAY_NOTE]
    assert sorted(p["part"] for p in anchors) == ["3024", "3024"]
    assert all(abs((p["lo"][1] + p["hi"][1]) / 2 - (info["top"] + 1) * lib2.PLATE - ls.SIDE_STUD) < 0.5
               for p in anchors)


def test_the_skin_covers_every_side_stud_on_the_stem():
    m, info = drakkar.module_end()
    studs = [p for p in m.parts if p["part"] == "47905" and p["note"] == "stem side studs"]
    assert len(studs) == sum(len(v) for v in drakkar.SKIN_STUDS.values())
    skin = [p for p in m.parts if p["note"] in ("stem skin", "stem skin hood")]
    for p in studs:
        y = p["lo"][1] + ls.SIDE_STUD
        cx = (p["lo"][0] + p["hi"][0]) / 2
        for side in (1, -1):
            face = p["hi"][2] if side > 0 else p["lo"][2]
            over = [s for s in skin if s["lo"][0] < cx < s["hi"][0] and s["lo"][1] < y < s["hi"][1]
                    and abs((s["lo"][2] if side > 0 else s["hi"][2]) - face) < 0.5]
            assert over, (cx, y, side)


def test_the_stem_skin_hangs_on_the_side_studs_clear_of_the_ground():
    # viking5 b20: a skin down to the ground's row stood on the sea's tiles, so the share's worked-out steps put it
    # on before the stem's course 0, and two of that course's side-stud bricks went in behind it, hidden from every
    # view: Tested's steps test refused the publish. Clear of the ground, only the side studs hold it.
    m, info = drakkar.module_end()
    skin = [p for p in m.parts if p["note"] == "stem skin"]
    assert skin
    assert min(p["lo"][1] for p in skin) >= drakkar.ROW0 - 0.5


def test_the_bow_s_sheer_is_a_rail_of_long_runs_bending_up_into_the_stem():
    # viking4: the sheer strake's wedges left bare studs and a stair at the stem. Over it a rail: tiles two rows
    # deep turned in the panel's plane, each on one pivot, each run starting where the last ended and steeper
    m, info = drakkar.module_end()
    assert not [p for p in info["problems"] if p.startswith("unheld")]
    rail = [p for p in m.parts if p["note"] == "strake rail"]
    pivots = [p for p in m.parts if p["note"] == "strake rail pivot"]
    assert len(rail) == len(pivots) >= 6                         # three runs or more a side, one pivot each
    assert all(p["part"] in ls.RAIL_TILES[2].values() for p in rail)
    runs = ls.rail_runs(ls.BOW["sheer"], {(u, h) for u in range(14) for h in range(3, 9)
                                          if h + 1 <= ls.at(ls.BOW["sheer"], u + 1) and h + 1 <= ls.at(ls.BOW["sheer"], u)
                                          and h >= ls.at(ls.BOW["laps"][2], u + 1)}, *drakkar.RAIL)
    assert len(runs) >= 2 and runs[-1]["b"][0] >= 12.5
    degs = [r["deg"] for r in runs]
    assert degs == sorted(degs) and degs[-1] - degs[0] >= 8
    for a, b in zip(runs, runs[1:]):
        assert abs(b["a"][0] - a["b"][0]) < 0.2 and abs(b["a"][1] - a["b"][1]) < 0.2    # no step at a joint
    for r in runs:
        th = math.radians(r["deg"])
        stud = (r["a"][0] + math.cos(th) * (r["k"] + 0.5) + math.sin(th) * (r["j"] + 0.5),
                r["a"][1] + math.sin(th) * (r["k"] + 0.5) - math.cos(th) * (r["j"] + 0.5))
        assert math.dist(stud, r["pivot"]) < 1e-6                 # it turns on its pivot's stud


def test_the_sheer_face_is_laid_only_where_the_layer_behind_holds_it():
    def end(face: bool):
        m = lib2.Model("end")
        saved, ls.MID = ls.MID, 6
        try:
            info = ls.hull_end(m, 0.0, random.Random(7), sheer_face=face)
        finally:
            ls.MID = saved
        return m, info

    plain, plain_info = end(False)
    faced, info = end(True)
    # (alone, without the ship's cut, strake 4's scarf at the midbody joint may sit on one stud: not the face's)
    assert not [p for p in plain_info["problems"] + info["problems"] if p.startswith("unheld")]
    assert not [p for p in plain.parts if p["note"] == "strake sheer face"]
    sheer = [p for p in faced.parts if p["note"] == "strake sheer face"]
    assert len(sheer) >= 4       # the face's wedges up the bow, both sides
    # each a wedge more in the bow's panels (the tiles it covers go), none of them left unheld (above)
    bow = [p for p in info["panels"] if p["deg"] > 15]
    plain_bow = [p for p in plain_info["panels"] if p["deg"] > 15]
    assert sum(p["wedges"] for p in bow) == sum(p["wedges"] for p in plain_bow) + len(sheer)
