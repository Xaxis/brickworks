"""The post mill on its rise (tools/designlib/mill.py; showcase15, BrickManBill's showcase for "It moves").

Two things move and both are in the file: the sails turn on a Technic windshaft through two bearings and drive the
stones through a crown gear and a wallower, and the whole buck turns on its post's turntable, the stair hung from it
as a post mill's ladder is, the tailpole swinging away from the miller. These hold the build to that: the axle on
the line of both bearings and the poll end, the gears at the offset official sets mesh them at, the sails' layers
off every stud line (check_design's seam rule), two sails clothed and two open, both motions' lines naming their
parts, the sails' full turn and the buck's quarter turn clear of everything that stays (and the sweeps finding what
would stop them), nothing tying the buck to the ground, the rise with its cut face and no boulders, no seam, the
roof closed, the quarterbars pinned on a 3-4-5, and the shape bar met inside the part cap. The physical proof is
src/dev/roof_audit.gd --gate and the app's play_motion (bench/results/showcase15-2026-12-28/FINDINGS.txt).
"""

from __future__ import annotations

import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import lib2  # noqa: E402
import mill  # noqa: E402
import signalbox  # noqa: E402
import vocab  # noqa: E402

_BUILD = {}


def _build(spin: float = 35.0):
    if spin not in _BUILD:
        _BUILD[spin] = mill.build(spin=spin, measure=spin == 35.0)
    return _BUILD[spin]


def _named(m, note):
    return [p for p in m.parts if p["note"] == note]


def _hole_line(p):
    """A 1 x N Technic brick's holes' line (y, z) in the world, from its box: 10 under its top, mid-depth."""
    lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
    return hi[1] - 10, (lo[2] + hi[2]) / 2


def test_the_windshaft_runs_through_both_bearings_and_the_poll_end() -> None:
    m, info = _build()
    shaft = info["buck"]["shaft"]
    axle = m.parts[shaft["axle"]]
    ay, az = axle["origin"][1], axle["origin"][2]
    alo, ahi = lib2.box_of(axle["part"], axle["M"], axle["origin"])
    # the Technic brick in the breast wall and the beam across the buck, their holes on the axle's line
    bearings = [p for p in m.parts if p["part"] in ("3700", "3702") and alo[0] - 1 < p["lo"][0] < ahi[0]
                and abs(_hole_line(p)[0] - ay) < 0.01 and abs(_hole_line(p)[1] - az) < 0.01]
    assert len(bearings) == 2, [(p["part"], p["note"]) for p in bearings]
    for b in bearings:
        y, z = _hole_line(b)
        assert abs(y - ay) < 0.01 and abs(z - az) < 0.01, (b["part"], y, z, ay, az)
        blo, bhi = lib2.box_of(b["part"], b["M"], b["origin"])
        assert alo[0] <= blo[0] and ahi[0] >= bhi[0] - 6, (b["part"], blo, bhi, alo, ahi)   # in the hole its depth
    hub = m.parts[shaft["hub"]]
    assert hub["part"] == "3941"
    assert abs(hub["origin"][1] - ay) < 0.01 and abs(hub["origin"][2] - az) < 0.01
    hlo, hhi = lib2.box_of(hub["part"], hub["M"], hub["origin"])
    assert abs(alo[0] - hlo[0]) < 0.6, (alo, hlo)       # flush with the poll end's face, never into the stock


def test_the_brake_wheel_meshes_the_wallower_at_the_sets_offset() -> None:
    m, info = _build()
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
    # the stone and the buck each turn on a turntable of two parts (a one-part shortcut is rigid to the app)
    assert m.parts[shaft["turntable"]]["part"] == "3680" and m.parts[shaft["turntable_top"]]["part"] == "3679"
    assert m.parts[info["trestle"]["turntable_top"]]["part"] == "3404"


def test_the_sails_layers_never_end_on_a_stud_line() -> None:
    m, info = _build()
    sails = [m.parts[i] for i in info["buck"]["shaft"]["sails"]]
    assert len(sails) > 60
    for p in sails:
        lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
        for v in (lo[0], hi[0]):
            assert abs(v / lib2.STUD - round(v / lib2.STUD)) > 0.01, (p["part"], p["note"], lo, hi)


def test_four_open_lattice_sails_two_with_their_cloth_reefed() -> None:
    s, _ = mill.sail_cross()
    assert len(_named(s, "whip")) >= 4 and len(_named(s, "hemlath")) >= 4
    # every sail a lattice of 1 x 3 bars at BARS; two carry their cloth rolled along the whip, tan tiles
    bars = _named(s, "sail bar")
    assert len(bars) == 4 * len(mill.BARS) and {p["part"] for p in bars} == {"63864"}
    cloth = _named(s, "sail cloth")
    assert cloth and {p["colour"] for p in cloth} == {mill.CLOTH} and {p["part"] for p in cloth} <= set(lib2.TILE1.values())
    assert {p["colour"] for p in s.parts if p["note"].startswith(("whip", "hemlath", "sail"))} - {mill.CLOTH} == {mill.FRAME}
    # nothing a cloth panel: every sail part a plate or a tile deep but the poll end's
    for p in s.parts:
        if not p["note"].startswith(("poll", "stock")):
            assert p["hi"][1] - p["lo"][1] <= lib2.PLATE + 0.01, (p["part"], p["note"])
    occupied = set()
    for p in s.parts:
        lo, hi = p["lo"], p["hi"]
        for x in range(int(lo[0] // 20), int((hi[0] - 0.5) // 20) + 1):
            for z in range(int(lo[2] // 20), int((hi[2] - 0.5) // 20) + 1):
                occupied.add((x, z))
    # arm 1 runs along -z with its lattice toward +x, three studs wide: open between its bars at r 5..7 (z -8)
    assert (1, -8) not in occupied
    assert (0, -8) in occupied and (2, -8) in occupied and (3, -8) not in occupied   # whip, hemlath, no more


def test_both_motions_are_in_the_file_and_name_their_parts(tmp_path) -> None:
    m, info = _build()
    hub, top = info["buck"]["shaft"]["hub"], info["trestle"]["turntable_top"]
    f = mill.write(m, tmp_path / "mill.ldr", "Post mill on a rise", hub=hub, top=top)
    lines = f.read_text().splitlines()
    assert '0 !BRICKWORKS MOTION "Turn the sails" AFTER "" SECONDS 8' in lines
    assert '0 !BRICKWORKS MOTION "Turn into the wind" AFTER "" SECONDS 4' in lines
    for i, motion in ((hub, "Turn the sails"), (top, "Turn into the wind")):
        p = m.parts[i]
        want = f'JOINT PART {p["part"]} {p["colour"]} '
        line = next(x for x in lines if x.startswith(("0 !BRICKWORKS MOTION_DRIVER", "0 !BRICKWORKS MOTION_TRACK"))
                    and f'"{motion}"' in x)
        assert want in line, line
        g = re.search(r"JOINT PART \S+ \d+ (\S+) (\S+) (\S+)$", line)
        assert tuple(float(v) for v in g.groups()) == (p["origin"][0], -p["origin"][1], -p["origin"][2])
    assert f'0 !BRICKWORKS MOTION_KEY "Turn into the wind" 1 4 {lib2._num(mill.WIND_DEG)} EASE' in lines


def test_the_sails_turn_a_full_turn_clear_and_the_sweep_finds_a_post_in_their_disc() -> None:
    m, info = _build()
    shaft = info["buck"]["shaft"]
    assert mill.sweep(m, shaft) == []
    # a stack of bricks stood in the disc under the hub stops the turn, and the sweep says so
    hub = m.parts[shaft["hub"]]["origin"]
    xs = [m.parts[i]["lo"][0] for i in shaft["sails"]] + [m.parts[i]["hi"][0] for i in shaft["sails"]]
    cx, cz = int((min(xs) + max(xs)) / 2 // lib2.STUD), int(hub[2] // lib2.STUD) + 9
    for k in range(10):
        m.add("3005", lib2.DBG, cx, 14 + 3 * k, cz, note="test post", check=False)
    try:
        hits = mill.sweep(m, shaft)
        assert hits and all(n == "test post" for _, _, n in hits), hits[:4]
    finally:
        del m.parts[-10:]


def test_the_buck_turns_a_quarter_clear_with_its_stair_and_tailpole_and_nothing_ties_it_down() -> None:
    m, info = _build()
    top, moving = info["trestle"]["turntable_top"], info["moving"]
    notes = {m.parts[i]["note"] for i in moving}
    assert {"mill stair", "mill doorstep", "tailpole", "buck floor", "sail bar"} <= notes
    assert not notes & {"miller", "knoll top", "quarterbar"}
    assert {"mill stringer", "mill tread"} <= notes
    # the app's +90 swings the tail toward +z: lib2's yaw(-90)
    assert mill.turn_sweep(m, top, moving, -mill.WIND_DEG, step=3.0) == []
    # the other way the tailpole meets the knoll: the sweep finds what would stop a turn
    assert mill.turn_sweep(m, top, moving, mill.WIND_DEG, step=3.0)
    # the stair's foot rests on tiles (gripped by studs there, it tied the buck to the ground: the turntable locked)
    stair = _named(m, "mill stair")[0]
    under = [p for p in m.parts if abs(p["hi"][1] - stair["lo"][1]) < 0.5 and p["lo"][0] < stair["hi"][0]
             and p["hi"][0] > stair["lo"][0] and p["lo"][2] < stair["hi"][2] and p["hi"][2] > stair["lo"][2]]
    assert under and all(p["note"] == "knoll top" and lib2.catalogue()[p["part"]]["name"].startswith("Tile")
                         for p in under), [(p["part"], p["note"]) for p in under]
    # the tailpole's end at the miller's hands (the turn above leaves him where he stands)
    end = info["tailpole"]["end"]
    hands = [p for p in _named(m, "miller") if p["part"] == "3820"]
    assert abs(min(h["lo"][0] for h in hands) - end[0]) < lib2.STUD, (end, [h["lo"] for h in hands])
    assert abs(end[1] - sum(h["origin"][1] for h in hands) / 2) < 24, (end, [h["origin"] for h in hands])


def test_the_rise_has_its_cut_face_toward_the_hero_and_no_boulders() -> None:
    m, info = _build()
    plateau, bank, band = mill.rise_plan()
    assert not plateau & set(bank) and not plateau & band and not set(bank) & band
    assert set(bank.values()) == set(range(1, mill.RISE))      # a brick lower a stud out
    # the cut face: its beds in the cut's colours, the turf's plate on top of every column, a lip on the front row
    beds = {p["colour"] for p in m.parts if p["note"].startswith("stratum ") and p["note"] != "stratum lip"
            and (int(p["lo"][0] // 20), int(p["lo"][2] // 20)) in band}
    assert {c for _, c in mill.CUT_BEDS} <= beds and lib2.GREEN in beds
    x0, x1, z0, z1 = mill.CUT
    lips = [p for p in _named(m, "stratum lip") if int(p["lo"][2] // 20) == z1 and x0 <= int(p["lo"][0] // 20) <= x1]
    assert len(lips) > (x1 - x0) // 2 and all(p["colour"] == lib2.GREEN for p in lips)
    # nothing else on the ground: no stones, props or bushes (they read as dropped pieces: the lead's look at v12)
    assert not [p for p in m.parts if p["note"] in ("stone", "sack", "bush", "bush stem", "tuft")
                or p["note"].startswith("yard")]
    # the flank under the sails is the same face: no turf bank west of the plateau beside it
    f0, f1, g0, g1 = mill.FLANK
    assert all((x, z) in band for x in range(f0, f1 + 1) for z in range(g0, g1 + 1) if (x, z) not in mill.CUT_BACK)
    assert mill.CUT_BACK and not mill.CUT_BACK & band             # the face stepped back here and there
    assert not [c for c in bank if c[0] < f0 and g0 <= c[1] <= g1]
    # no boulders and nothing turned off the grid on the ground (they read as jars and boxes: the lead's look)
    assert not [p for p in m.parts if p["part"] in ("30294c01", "42291", "42284", "87580")]
    ground = [p for p in m.parts if p["hi"][1] <= 15 * lib2.PLATE and p["note"] not in ("miller",)]
    for p in ground:
        assert all(abs(v) in (0, 1) for row in p["M"] for v in row), (p["part"], p["note"])
    # the turf one green: no dots
    assert {p["colour"] for p in m.parts if p["note"] in ("turf", "rock turf")} == {lib2.GREEN}


def test_no_seam_at_either_sail_position_and_the_roof_closed() -> None:
    m, info = _build()
    assert signalbox.seams(m) == []
    g = info["buck"]["roof"]["gaps"]
    assert g["closed"] and g["apex_step"] <= 2, g
    m0, _ = _build(0.0)
    assert signalbox.seams(m0) == []
    assert m0.histogram() == m.histogram()


def test_the_part_cap_holds_and_the_shapes_are_counted() -> None:
    m, _ = _build()
    shapes = {p["part"] for p in m.parts if not vocab.skipped(p["part"])}
    assert 500 <= m.count() <= 1200, m.count()
    # the brief's shape bar is 91; the props that read as dropped pieces took ten shapes with them at the lead's
    # look at v12 ("simpler, not more"): FINDINGS.txt keeps the count
    assert len(shapes) >= 80, len(shapes)
    assert m.problems == [], m.problems[:4]


def test_the_trestle_is_carpentry_with_nothing_technic_and_four_quarterbars_to_the_crosstrees() -> None:
    m, info = _build()
    trestle = [p for p in m.parts if p["note"] in ("pier", "crosstree", "crosstree tie", "crosstree end", "post",
                                                   "post collar", "post cap", "quarterbar")]
    names = {lib2.catalogue()[p["part"]]["name"] for p in trestle}
    assert not [n for n in names if n.startswith("Technic")], names
    assert {p["colour"] for p in trestle if p["note"] not in ("pier", "post")} == {mill.TIMBER}
    assert {p["colour"] for p in trestle if p["note"] == "post"} == {mill.POST_WOOD}    # the post dark among the bars
    # four quarterbars, each a hinge and a 1-wide timber falling from the collar, its foot over a crosstree's end
    beams = [p for p in _named(m, "quarterbar") if p["part"] == "3710"]
    ends = [p for p in _named(m, "crosstree end")]
    assert len(beams) == 4 and len(_named(m, "quarterbar")) == 20 and len(ends) == 4
    for b in beams:
        up = lib2.apply(b["M"], (0, 1, 0))
        assert abs(math.degrees(math.acos(up[1])) - mill.QUARTER_PITCH) < 0.5, up
        foot = min(b["lo"][1], b["hi"][1])
        under = [e for e in ends if e["lo"][0] - 10 < (b["lo"][0] + b["hi"][0]) / 2 < e["hi"][0] + 10
                 and e["lo"][2] - 10 < (b["lo"][2] + b["hi"][2]) / 2 < e["hi"][2] + 10]
        assert under and foot > under[0]["hi"][1], (b["lo"], b["hi"])
