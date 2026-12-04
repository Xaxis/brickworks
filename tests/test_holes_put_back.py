"""Tests for tools/holes_put_back.py: the holes a part's labels miss, judged once on its real LDraw mesh.

The app reads data/holes_put_back.txt (Exact.own) instead of judging at every read, so these pin that the table is
exactly what the generator makes from the catalogue's shapes and LDraw's meshes now, with no more candidates on a
knife edge than the measured spread leaves (KNIVES); and, on shapes drawn here, that the judge's room and grip read a stud's place as real LEGO does: a 1 x 1
plate's walls grip, a slot 13 across (33215's) and one 14 across (76768's tip) let a stud fall, a post inside the
stud leaves it no room, walls on one side only hold nothing.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import holes_put_back as hp  # noqa: E402

HAVE_DATA = (hp.LDRAW / "parts" / "3936.dat").exists() and (hp.GENERATED / "catalogue.json").exists()
needs_data = pytest.mark.skipif(not HAVE_DATA, reason="no vendor/ldraw or assets/generated in this checkout")


def _quad(a, b, c, d):
    return [(a, b, c), (a, c, d)]


def _wall_x(x: float, z0: float, z1: float, y0: float = -10.0, y1: float = 10.0):
    """A wall standing across x = [x] from z0 to z1 (LDraw's frame)."""
    return _quad((x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0))


def _wall_z(z: float, x0: float, x1: float, y0: float = -10.0, y1: float = 10.0):
    return _quad((x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z))


def _box(half_x: float, half_z: float):
    """Four walls round the stud's line, [half_x] and [half_z] out from it: a hole's room."""
    return (_wall_x(-half_x, -half_z, half_z) + _wall_x(half_x, -half_z, half_z)
            + _wall_z(-half_z, -half_x, half_x) + _wall_z(half_z, -half_x, half_x))


def _judged(tris):
    room, near = hp.measure(tris, (0.0, 0.0, 0.0))
    return room, hp.grip_distance(near)


def test_a_plates_walls_grip_a_stud_all_round():
    room, grip = _judged(_box(6.0, 6.0))
    assert room == pytest.approx(6.0)
    assert grip == pytest.approx(6.0)
    assert hp.verdict(room, grip)
    assert not hp.knife(room, grip)


def test_walls_either_side_grip_a_stud_from_opposite_sides():
    # A 1 x N brick's walls: 6 out on two sides, open along it.
    room, grip = _judged(_wall_x(-6.0, -10, 10) + _wall_x(6.0, -10, 10))
    assert grip == pytest.approx(6.0)
    assert hp.verdict(room, grip)


def test_a_wall_on_one_side_holds_nothing():
    room, grip = _judged(_wall_x(6.0, -10, 10))
    assert grip == math.inf
    assert not hp.verdict(room, grip)


def test_a_slot_13_across_lets_a_stud_fall():
    # 33215's slot (exrev45b F1): faces 6.5 out on both sides, a stud 6 round has half an LDU of play each way.
    room, grip = _judged(_wall_x(-6.5, -10, 10) + _wall_x(6.5, -10, 10))
    assert grip == pytest.approx(6.5)
    assert not hp.verdict(room, grip)


def test_a_channel_12_43_across_lets_a_stud_fall():
    # 76409's put-back hole (exrev45c F1): faces only at 6.05 and 6.38, open along x. 0.43 LDU of play, no clutch.
    room, grip = _judged(_wall_x(-6.05, -10, 10) + _wall_x(6.38, -10, 10))
    assert room == pytest.approx(6.05)
    assert grip == pytest.approx(6.38)
    assert not hp.verdict(room, grip)


def test_a_slot_14_across_lets_a_stud_fall():
    # 76768's tip (exrev45 F1): walls 7 out.
    room, grip = _judged(_wall_x(-7.0, -10, 10) + _wall_x(7.0, -10, 10))
    assert not hp.verdict(room, grip)


def test_a_post_inside_the_stud_leaves_it_no_room():
    # 6543's post (exrev45b F3): 5.48 from the stud's line, inside a stud's 6.
    tris = _box(6.0, 6.0) + _wall_x(5.48, -1.0, 1.0)
    room, grip = _judged(tris)
    assert room == pytest.approx(5.48)
    assert not hp.verdict(room, grip)


def test_a_ceiling_above_the_band_is_not_in_the_way():
    # The underside of a plate's top, 4 up from the foot (y down): above the stud, out of the band it is judged in.
    ceiling = _quad((-6, -4, -6), (6, -4, -6), (6, -4, 6), (-6, -4, 6))
    room, grip = _judged(_box(6.0, 6.0) + ceiling)
    assert room == pytest.approx(6.0)
    assert hp.verdict(room, grip)


def test_a_floor_inside_the_band_fills_the_room():
    floor = _quad((-6, -2, -6), (6, -2, -6), (6, -2, 6), (-6, -2, 6))
    room, _ = _judged(_box(6.0, 6.0) + floor)
    assert room == 0.0


def _conn(kind, sub, origin, up=True):
    # The app's frame: a connector points along minus its y axis, so one pointing up has y axis (0, -1, 0).
    y = (0.0, -1.0, 0.0) if up else (0.0, 1.0, 0.0)
    return (kind, sub, 0, 0.0, (1.0, 0.0, 0.0), y, (0.0, 0.0, 1.0), origin)


def test_a_candidate_is_a_top_stud_with_nothing_under_it_and_a_hole_beside():
    conns = [
        _conn(hp.STUD, hp.S_STUD, (0.0, 8.0, 0.0)),     # 0: a stud on top, nothing under it
        _conn(hp.STUD, hp.S_STUD, (20.0, 8.0, 0.0)),    # 1: a stud with its labelled hole under it
        _conn(hp.HOLE, hp.S_HOLE, (20.0, 0.0, 0.0)),    # 2: that hole, a pitch beside stud 0
        _conn(hp.STUD, hp.S_STUD, (100.0, 8.0, 0.0)),   # 3: a stud with no hole within a pitch
    ]
    assert hp.candidates(conns) == [(0, [2])]
    assert hp.labelled(conns) == [2]
    # The hole put back stands on the stud's line, at the labelled hole's level, in LDraw's frame.
    assert hp.foot(conns, 0, 2) == (0.0, -0.0, -0.0)


@needs_data
def test_the_table_is_what_the_generator_makes_now_with_no_new_knife_edge():
    rows, table, _ = hp.judge(log=lambda *_: None)
    knives = [r for r in rows if r[8]]
    assert len(knives) <= hp.KNIVES, \
        "candidates on a knife edge: %s" % [(r[1], r[2], r[3], r[5], r[6]) for r in knives[:20]]
    assert hp.TABLE.read_text() == hp.table_text(table), \
        "data/holes_put_back.txt is not what tools/holes_put_back.py makes: run it and commit the table"


@needs_data
def test_the_reviews_places_read_as_real_lego():
    rows, table, _ = hp.judge({"3936", "3935", "33215", "76768", "6543", "6543d01", "76409", "76409c01"},
                              log=lambda *_: None)
    put = {(r[1], tuple(round(c) for c in r[4])) for r in rows if r[7]}
    # The wing snot45 is for: the stud by the slanted edge, three tubes round its room.
    assert ("3936", (-10, 8, -10)) in put
    assert ("3935", (10, 8, -10)) in put
    # 33215's 13 LDU slot, 76768's tip, 6543's posts and 76409's channel (open along x, 12.43 across): nothing
    # put back.
    assert not any(part in ("33215", "76768", "6543", "6543d01", "76409", "76409c01") for part, _ in put)
    # The channel was a candidate, judged and refused for its grip, not missed.
    assert any(r[1] in ("76409", "76409c01") and not r[7] and r[6] > hp.REACH for r in rows)
