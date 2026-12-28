"""The post mill's moving sails, its rock and its gable (tools/designlib/mill.py; showcase15).

January's month challenge is "It moves", and the mill is its showcase: sails that really turn on a Technic
windshaft through a bearing in the breast, driving the stones inside, with the motion the app plays kept in the
file. These hold the close-up to that: the axle on the line of both bearings' holes and of the poll end's axle hole,
the brake wheel and wallower at the offset official sets mesh them at (turned half a tooth, which the audit needs),
the sails one rigid cross whose plate layers never end on a stud line (check_design's seam rule read the first
module's layers as a seam 68 plates long), four lattice sails open between their bars and two with cloth, the
motion's lines naming the poll end where it stands; the rock a cuesta (its scarp stone in strata, its dip slope
grass) with no line nothing crosses; and the roof closed. The physical proof is src/dev/roof_audit.gd --gate and
the app's play_motion (bench/results/showcase15-2026-12-28/FINDINGS.txt).
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import lib2  # noqa: E402
import mill  # noqa: E402
import signalbox  # noqa: E402

_MODULE = {}


def _module(spin: float = 45.0):
    if spin not in _MODULE:
        _MODULE[spin] = mill.module(spin=spin, measure=spin == 45.0)
    return _MODULE[spin]


def _named(m, note):
    return [p for p in m.parts if p["note"] == note]


def _hole_line(p):
    """A 1 x N Technic brick's holes' line (y, z) in the world, from its box: 10 under its top, mid-depth."""
    lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
    return hi[1] - 10, (lo[2] + hi[2]) / 2


def test_the_windshaft_runs_through_both_bearings_and_the_poll_end() -> None:
    m, info = _module()
    shaft = info["buck"]["shaft"]
    axle = m.parts[shaft["axle"]]
    ay, az = axle["origin"][1], axle["origin"][2]
    alo, ahi = lib2.box_of(axle["part"], axle["M"], axle["origin"])
    bearings = [p for p in m.parts if p["part"] in ("3700", "3702") and p["note"] in ("weatherboard", "windshaft beam")]
    assert len(bearings) == 2, [(p["part"], p["note"]) for p in bearings]
    for b in bearings:
        y, z = _hole_line(b)
        assert abs(y - ay) < 0.01 and abs(z - az) < 0.01, (b["part"], y, z, ay, az)
        blo, bhi = lib2.box_of(b["part"], b["M"], b["origin"])
        assert alo[0] <= blo[0] and ahi[0] >= bhi[0] - 6, (b["part"], blo, bhi, alo, ahi)   # in the hole its depth
    hub = m.parts[shaft["hub"]]
    assert hub["part"] == "3941"
    assert abs(hub["origin"][1] - ay) < 0.01 and abs(hub["origin"][2] - az) < 0.01
    # the axle's outer end flush with the poll end's face (it never reaches into the stock above it)
    hlo, hhi = lib2.box_of(hub["part"], hub["M"], hub["origin"])
    assert abs(alo[0] - hlo[0]) < 0.6, (alo, hlo)


def test_the_brake_wheel_meshes_the_wallower_at_the_sets_offset() -> None:
    m, info = _module()
    shaft = info["buck"]["shaft"]
    crown, wallower = m.parts[shaft["crown"]], m.parts[shaft["wallower"]]
    d = tuple(wallower["origin"][i] - crown["origin"][i] for i in range(3))
    assert d == (12, -30, 0), d                        # 8032-1's 3650c / 3647 pair, in this frame
    up = lib2.apply(wallower["M"], (0, 0, 1))
    assert abs(abs(up[1]) - 1) < 1e-6, up              # the wallower's axis upright
    # turned half a tooth from the file's pose: the file's own pose ran the teeth 2.9 LDU into each other
    assert wallower["M"] != ((-1, 0, 0), (0, 0, -1), (0, -1, 0))
    spindle = m.parts[shaft["spindle"]]
    assert spindle["origin"][0] == wallower["origin"][0] and spindle["origin"][2] == wallower["origin"][2]
    # the stone turns on a turntable of two parts (a shortcut is one rigid part to the app: the gears locked)
    assert m.parts[shaft["turntable"]]["part"] == "3680" and m.parts[shaft["turntable_top"]]["part"] == "3679"


def test_the_sails_layers_never_end_on_a_stud_line() -> None:
    m, info = _module()
    sails = [m.parts[i] for i in info["buck"]["shaft"]["sails"]]
    assert len(sails) > 60
    for p in sails:
        lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
        for v in (lo[0], hi[0]):
            assert abs(v / lib2.STUD - round(v / lib2.STUD)) > 0.01, (p["part"], p["note"], lo, hi)


def test_four_lattice_sails_two_with_cloth_open_between_their_bars() -> None:
    s, _ = mill.sail_cross()
    assert len(_named(s, "whip")) == 4 and len(_named(s, "hemlath")) == 4
    cloth = _named(s, "sail cloth")
    assert len(cloth) == 6, len(cloth)                  # 4 + 4 + 2 studs a sail, on two sails
    # a bare sail (arm 1, along -z) is open between whip and hemlath where no bar crosses
    bars = [p for p in _named(s, "sail bar") if p["part"] == "2431"]
    assert len(bars) == 12, len(bars)
    occupied = set()
    for p in s.parts:
        lo, hi = p["lo"], p["hi"]
        for x in range(int(lo[0] // 20), int((hi[0] - 0.5) // 20) + 1):
            for z in range(int(lo[2] // 20), int((hi[2] - 0.5) // 20) + 1):
                occupied.add((x, z))
    # arm 1 runs along -z with its lattice toward +x: cells x 1..2 between its bars, e.g. z = -7
    assert (1, -7) not in occupied and (2, -7) not in occupied
    assert (0, -7) in occupied and (3, -7) in occupied   # whip and hemlath


def test_the_motion_is_in_the_file_and_names_the_poll_end() -> None:
    m, info = _module()
    hub = info["buck"]["shaft"]["hub"]
    lines = mill.motion_lines(m, hub)
    assert lines[0] == '0 !BRICKWORKS MOTION "Turn the sails" AFTER "" SECONDS 8'
    g = re.fullmatch(r'0 !BRICKWORKS MOTION_DRIVER "Turn the sails" TURNS 1 SECONDS 8 AT 0 JOINT PART (\S+) (\d+) '
                     r'(\S+) (\S+) (\S+)', lines[1])
    assert g, lines[1]
    p = m.parts[hub]
    assert g.group(1) == p["part"] and int(g.group(2)) == p["colour"]
    pos = tuple(float(v) for v in g.group(3, 4, 5))
    assert pos == (p["origin"][0], -p["origin"][1], -p["origin"][2]), pos   # LDraw's frame


def test_the_rock_is_strata_with_turned_facets_and_leaves_no_seam() -> None:
    m, info = _module()
    stone = {lib2.DBG, lib2.LBG, lib2.DARK_TAN}
    H = info["rock"]["H"]
    # each bed one colour where it is rock, its turf only on top behind the scarp, never a bed of mixed stone
    for layer in range(max(H.values())):
        beds = {p["colour"] for p in m.parts if p["note"] == f"stratum {layer}"}
        assert beds and len(beds - {lib2.GREEN}) == 1 and beds - {lib2.GREEN} <= stone, (layer, beds)
    colours = [mill.BANDS[n] for n in range(len(mill.BANDS))]
    assert any(colours[n] != colours[n + 1] for n in range(len(colours) - 1)) and lib2.DARK_TAN in colours
    # boulders as sets build them: the 4 x 4 rock on a jumper's single stud, turned off the grid, one crowning the
    # crest's seat (its four cells left uncapped for the jumper) and one sunk in the turf beside the scarp
    rocks = _named(m, "boulder")
    seats = _named(m, "boulder seat")
    assert info["boulders"] == [1, 1] and len(rocks) == 2 and len(seats) == 2
    for r, s in zip(rocks, seats):
        assert r["part"] == mill.BOULDER and s["part"] == "87580"
        stud = (s["origin"][0], s["hi"][1], s["origin"][2])
        assert abs(r["origin"][0] - stud[0]) < 0.01 and abs(r["origin"][2] - stud[2]) < 0.01
        assert abs(r["origin"][1] - (stud[1] + 72)) < 0.01
    # no bare studs on the rock: every column capped by a lip, a tile, moss or the boulder's seat
    assert info["rock"]["caps"] + 4 == len(H), (info["rock"]["caps"], len(H))
    assert signalbox.seams(m) == []


def test_the_sails_turn_a_full_turn_clear_and_the_sweep_finds_what_stops_them() -> None:
    m, info = _module()
    assert mill.sweep(m, info["buck"]["shaft"]) == []
    # the module's first rock stood in the sails' disc and play_motion stopped the turn at 88 degrees
    m2, info2 = mill.module(measure=False, rock_at=(2, 14))
    hits = mill.sweep(m2, info2["buck"]["shaft"])
    assert hits and all(n.startswith(("stratum", "boulder")) for _, _, n in hits), hits[:4]


def test_the_roof_is_closed_and_both_positions_hold_the_same_parts() -> None:
    m, info = _module()
    g = info["buck"]["roof"]["gaps"]
    assert g["closed"] and g["apex_step"] <= 2, g
    m0, _ = _module(0.0)
    assert m0.histogram() == m.histogram()


def test_each_quarterbar_is_pinned_at_a_crosstree_and_the_post_on_a_3_4_5() -> None:
    m, _ = _module()
    bars = _named(m, "quarterbar")
    pins = [p["origin"] for p in _named(m, "quarterbar pin")]
    holes = []                                  # every Technic brick's hole centres (world), on its own axis
    for p in m.parts:
        if p["part"] == "3700":
            lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
            holes.append(((lo[0] + hi[0]) / 2, hi[1] - 10, (lo[2] + hi[2]) / 2))
    assert len(bars) == 4 and len(pins) == 8
    for b in bars:
        out = lib2.apply(b["M"], (0, 1, 0))                  # the holes' axis
        ends = []
        for z in (-40, 60):                                  # holes 1 and 6
            c = lib2.apply(b["M"], (0, 0, z))
            face = tuple(b["origin"][i] + c[i] - 10 * out[i] for i in range(3))
            assert any(max(abs(face[i] - q[i]) for i in range(3)) < 0.01 for q in pins), face
            # the pin's other half in a Technic brick's hole, a half stud in from the face
            inner = tuple(face[i] - 10 * out[i] for i in range(3))
            assert any(max(abs(inner[i] - q[i]) for i in range(3)) < 0.01 for q in holes), inner
            ends.append(face)
        dx = max(abs(ends[1][0] - ends[0][0]), abs(ends[1][2] - ends[0][2]))
        assert (round(dx), round(ends[1][1] - ends[0][1])) == (60, 80), ends
