"""The longship's carved ends sculpted (tools/designlib/drakkar.py; viking3).

viking2's ship ranked 7 of 8 and every judge read its ends as blocky: the dragon and the tail were boards of plates
on edge, their outlines staircases, and the stem's side showed bare courses ahead of the strakes. These hold the new
ends to what replaced them: no plate or tile on edge anywhere in the dragon or the tail (the outline is slopes, curved
slopes and inverted curves on studs-up courses); a snout of curved slopes over an open lower jaw with teeth; a scroll
whose tip hangs inboard of the post, under its crown, rolling in; the stem's side studs all covered by the skin; the
strakes' sheer face laid only where the layer behind holds it. The physical proof of each module is the strict
audit (src/dev/roof_audit.gd --gate), in bench/results/viking3-2026-12-29/FINDINGS.txt.
"""

from __future__ import annotations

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


def test_no_plate_or_tile_stands_on_edge_in_the_dragon_or_the_tail():
    for build in (drakkar.dragon, drakkar.tail):
        m, info = build()
        assert info["problems"] == [], (build.__name__, info["problems"][:3])
        on_edge = [(p["part"], p["note"]) for p in m.parts if p["part"] in FLAT and not _up(p)]
        assert on_edge == [], (build.__name__, on_edge)


def test_the_snout_is_curved_slopes_over_an_open_jaw_with_teeth():
    m, _ = drakkar.dragon()
    snout = [p for p in m.parts if p["note"] == "snout"]
    assert len(snout) == 3 and {p["part"] for p in snout} == {"61678"}       # 4 x 1 curved slopes, three abreast
    jaw_top = max(p["hi"][1] for p in m.parts if p["note"] == "jaw")
    snout_foot = min(p["lo"][1] for p in snout)
    teeth = [p for p in m.parts if p["note"] in ("tooth", "fang")]
    assert len(teeth) >= 4 and all(p["colour"] == drakkar.FANG for p in teeth)
    # the mouth is open: the snout's foot stands clear of the lower jaw, the teeth between
    assert snout_foot - jaw_top >= 2 * lib2.PLATE
    assert all(jaw_top - 0.5 <= p["lo"][1] and p["hi"][1] <= snout_foot + 0.5 for p in teeth if p["note"] == "tooth")


def test_the_scroll_rolls_inboard_of_its_post():
    m, _ = drakkar.tail()
    post_x = min(p["lo"][0] for p in m.parts if p["note"] == "neck")
    tip = [p for p in m.parts if p["note"] == "scroll tip"]
    crown = [p for p in m.parts if p["note"] == "scroll crown"]
    assert len(tip) == 1 and crown
    # the tip hangs inboard (-x: toward the ship) of the post's foot and under the crown, the curl's lower lip
    assert tip[0]["hi"][0] <= post_x
    assert tip[0]["hi"][1] < min(p["lo"][1] for p in crown)
    assert sum(p["note"] == drakkar.BACKSTAY_NOTE for p in m.parts) == 1
    # a gold boss in the curl's eye on each side, between the tip and the crown (viking3's critics, both: the gold
    # was "a speck tucked under the arch, not in the eye of anything")
    # (round 2, both: a 2 x 2 there read as an animal's eye, "shrink the boss to a 1 x 1 round in the centre")
    eyes = [p for p in m.parts if p["note"] == "scroll eye" and p["colour"] == drakkar.GOLD]
    assert sorted(p["lo"][2] >= 10 for p in eyes) == [False, True] and any(p["hi"][2] <= -10 for p in eyes)
    for p in eyes:
        assert p["hi"][0] - p["lo"][0] == 20
        assert tip[0]["hi"][1] < (p["lo"][1] + p["hi"][1]) / 2 < min(c["lo"][1] for c in crown)


def test_the_skin_covers_every_side_stud_on_the_stem():
    m, info = drakkar.module_end()
    studs = [p for p in m.parts if p["part"] == "47905" and p["note"] == "stem side studs"]
    assert len(studs) == sum(len(v) for v in drakkar.SKIN_STUDS.values())
    skin = [p for p in m.parts if p["note"] == "stem skin"]
    for p in studs:
        y = p["lo"][1] + ls.SIDE_STUD
        cx = (p["lo"][0] + p["hi"][0]) / 2
        for side in (1, -1):
            face = p["hi"][2] if side > 0 else p["lo"][2]
            over = [s for s in skin if s["lo"][0] < cx < s["hi"][0] and s["lo"][1] < y < s["hi"][1]
                    and abs((s["lo"][2] if side > 0 else s["hi"][2]) - face) < 0.5]
            assert over, (cx, y, side)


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
