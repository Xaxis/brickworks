"""The dairy lorry at the churn stand (tools/designlib/lorry.py; showcase16, BrickManBill's showcase for "Wheels").

Two things move and both are in the file: the wheels roll on Technic axles through the chassis' Technic bricks, and
the near dropside lowers on its tilting hinges. These hold the build to that: each axle through all four of its
bricks' holes and through both hubs out to the hub caps, the tyres on the road, the motions naming a rim and a hinge
top, the dropside's path clear of everything that stays (and the sweep finding what would stop it), the churn the
driver lifts held by its handle in his grip, the mirrors clipped on their arms' bars, the lorry in its livery's
colours only, no seam, and the part count inside the cap. The physical proof is the audit (src/dev/roof_audit.gd)
of the scene, of the wheels every 30 degrees and of the dropside every 15, and the app's play_motion
(bench/results/showcase16-2026-12-28/FINDINGS.txt).
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import lib2  # noqa: E402
import lorry  # noqa: E402
import signalbox  # noqa: E402
import vocab  # noqa: E402

_BUILD = {}


def _build():
    if not _BUILD:
        _BUILD["m"], _BUILD["info"] = lorry.lorry()
    return _BUILD["m"], _BUILD["info"]


def _hole_line(p):
    """A Technic brick's holes' line (x, y) in the world, from its box: 10 under its top, mid-length along x."""
    lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
    return (lo[0] + hi[0]) / 2, hi[1] - 10


def test_each_axle_runs_through_its_four_bricks_and_both_hubs_to_the_caps() -> None:
    m, info = _build()
    for ax in (info["front"]["axle"], info["rear"]["axle"]):
        axle = m.parts[ax["axle"]]
        ax_x, ax_y, _ = axle["origin"]
        alo, ahi = lib2.box_of(axle["part"], axle["M"], axle["origin"])
        assert len(ax["bricks"]) == 4
        for i in ax["bricks"]:
            x, y = _hole_line(m.parts[i])
            assert abs(x - ax_x) < 0.01 and abs(y - ax_y) < 0.01, (m.parts[i]["note"], x, y, ax_x, ax_y)
        for side in (1, -1):
            rim, cap = m.parts[ax[f"rim{side}"]], m.parts[ax[f"hub{side}"]]
            rlo, rhi = lib2.box_of(rim["part"], rim["M"], rim["origin"])
            clo, chi = lib2.box_of(cap["part"], cap["M"], cap["origin"])
            # the axle reaches through the whole hub and the cap beyond it (an axle stopped mid-hub was no grip)
            assert alo[2] <= min(rlo[2], clo[2]) + 0.01 and ahi[2] >= max(rhi[2], chi[2]) - 0.01
            assert cap["origin"][0] == ax_x and cap["origin"][1] == ax_y


def test_the_tyres_stand_on_the_road() -> None:
    m, info = _build()
    for ax in (info["front"]["axle"], info["rear"]["axle"]):
        tyre = m.parts[ax["tyre1"]]
        assert abs(tyre["origin"][1] - lorry.R_TYRE - lorry.ROAD_TOP) < 0.01


def test_both_motions_are_in_the_file_on_a_rim_and_a_hinge_top() -> None:
    m, info = _build()
    lines = lorry.motions(m, info)
    text = "\n".join(lines)
    assert '"Roll the wheels"' in text and '"Lower the dropside"' in text
    wheel_tracks = [ln for ln in lines if "MOTION_TRACK" in ln and "Roll the wheels" in ln]
    assert len(wheel_tracks) == 2 and all("PART 55982 " in ln for ln in wheel_tracks)
    drop = [ln for ln in lines if "MOTION_TRACK" in ln and "Lower the dropside" in ln]
    assert len(drop) == 1 and "PART 3938 " in drop[0]


def test_the_dropside_lowers_clear_and_the_sweep_sees_what_would_stop_it() -> None:
    m, info = _build()
    board = info["bed"]["board"]
    pin = (lorry.HINGE_Y, lorry.HINGE_Z)
    assert lorry.turn_sweep(m, board, pin, lorry.DROP) == []
    # turned the other way it swings in over the deck: the sweep must say so, before it lies flat
    hits = lorry.turn_sweep(m, board, pin, -90.0)
    assert hits and all(-90.0 < h[0] < 0 and h[1] == "dropside" for h in hits), hits


def test_the_lowered_dropside_lies_on_the_stand_as_a_bridge() -> None:
    """The lead's look at v2: lowered flat at 90 degrees it was a shelf that bridged nothing. Lowered, its top edge
    lies over the stand's bare front row, a hair above its planks, and the stand stands against the bed's side."""
    m, info = _build()
    board = info["bed"]["board"]
    low = lorry.turned_about_x(m, board, (lorry.HINGE_Y, lorry.HINGE_Z), lorry.DROP)
    sx, sz, sw, sd = lorry.STAND
    assert sz * lib2.STUD == 80                      # the stand's front against the floor's edge (z 80)
    planks = max(p["hi"][1] for p in m.parts if p["note"] == "stand planks")
    boxes = [lib2.box_of(low.parts[i]["part"], low.parts[i]["M"], low.parts[i]["origin"]) for i in board
             if low.parts[i]["part"] != "3938"]
    bottom = min(b[0][1] for b in boxes)
    reach = max(b[1][2] for b in boxes)
    assert planks <= bottom <= planks + 3, (bottom, planks)
    assert reach > sz * lib2.STUD + 10
    # nothing stands on the front row it lies on
    on_stand = [p for p in m.parts if p["note"].startswith("churn on the stand")]
    assert on_stand and all(p["lo"][2] >= (sz + 1) * lib2.STUD for p in on_stand)


def test_a_churn_has_a_churns_outline() -> None:
    """The lead's look at v2: the handles a stud out at mid-body read as arms, and a cone over a body no taller as
    a vase; alone beside a photograph, a cone over a longer body still read as a bottle, and a lid over an open
    stud as a pipe fitting. A churn is as tall to its width as the photograph's (2.4 to 1), its straight body (foot
    and round brick) two thirds of it, a closed lid on the band with the handles, and its handles no more than 2
    LDU proud."""
    m, info = _build()
    stand = info["stand"]["churns"]
    assert len(stand) == 4 * 5
    for k in range(0, len(stand), 4):
        parts = [m.parts[i] for i in stand[k:k + 4]]
        assert [p["part"] for p in parts] == ["6141", "3062b", "33291", "98138"]
        cx = (parts[1]["lo"][0] + parts[1]["hi"][0]) / 2
        cz = (parts[1]["lo"][2] + parts[1]["hi"][2]) / 2
        boxes = [lib2.box_of(p["part"], p["M"], p["origin"]) for p in parts]
        height = max(b[1][1] for b in boxes) - min(b[0][1] for b in boxes)
        body = sum(b[1][1] - b[0][1] for p, b in zip(parts, boxes) if p["part"] in ("6141", "3062b"))
        assert height / 20 == 2.4 and body / height >= 0.6, (height, body)
        band, lid = boxes[2], boxes[3]
        assert lid[0][1] == band[1][1]
        for lo, hi in boxes:
            assert max(abs(lo[0] - cx), abs(hi[0] - cx), abs(lo[2] - cz), abs(hi[2] - cz)) <= 12.01, (lo, hi)


def test_the_radiator_shell_is_a_stud_deep() -> None:
    m, info = _build()
    shell = [m.parts[i] for i in info["front"]["shell"]]
    assert len(shell) == 2
    for p in shell:
        lo, hi = lib2.box_of(p["part"], p["M"], p["origin"])
        assert hi[0] - lo[0] == 20 and hi[1] - lo[1] == 80, (lo, hi)


def _world(p, ldraw_point):
    """A point given in a part's own LDraw frame, in the world."""
    v = lib2.from_ldraw(ldraw_point, (1, 0, 0, 0, 1, 0, 0, 0, 1))[0]
    w = lib2.apply(p["M"], v)
    return tuple(p["origin"][k] + w[k] for k in range(3))


def test_the_lifted_churn_hangs_by_its_handle_in_the_drivers_grip() -> None:
    m, info = _build()
    handle = next(m.parts[i] for i in info["driver"]["churn"] if m.parts[i]["part"] == "26047")
    bar = _world(handle, lorry.HANDLE_AT)
    hands = [m.parts[i] for i in info["driver"]["figure"] if m.parts[i]["part"] == "3820"]
    assert len(hands) == 2
    assert min(math.dist(bar, _world(h, lorry.GRIP_AT)) for h in hands) < 1.0
    # and the churn under it is off the verge and clear of the stand's back; he stands on the verge, not on the
    # stand (the lead's look at v2: a man standing on a table among his churns)
    sx, sz, sw, sd = lorry.STAND
    foot = next(m.parts[i] for i in info["driver"]["churn"] if m.parts[i]["part"] == "6141")
    assert foot["lo"][2] > (sz + sd) * lib2.STUD and foot["lo"][1] > lorry.G + 16
    legs = [m.parts[i] for i in info["driver"]["figure"] if m.parts[i]["part"] in ("3816c", "3817c")]
    # (a leg's origin stands 28 over the feet's studs: 3816c in its figure, lib2's standing figure)
    assert legs and all(abs(p["origin"][1] - 28 - (lorry.G + 16)) < 1.0 for p in legs), [p["origin"] for p in legs]
    cap = [m.parts[i] for i in info["driver"]["figure"] if m.parts[i]["part"] == "2514"]
    assert len(cap) == 1


def test_the_mirrors_are_clipped_on_their_arms_bars() -> None:
    m, info = _build()
    for i in info["cab"]["mirrors"]:
        tile = m.parts[i]
        clip = lib2.apply(tile["M"], (0, 6, 0))
        clip = tuple(tile["origin"][k] + clip[k] for k in range(3))
        side = 1 if clip[2] > 0 else -1
        # the arm's bar: (210, 190), from the cab's side (|z| 60) out to |z| 80
        assert abs(clip[0] - 210) < 0.01 and abs(clip[1] - 190) < 0.01
        assert 60 < side * clip[2] < 80


def test_the_lorry_wears_only_its_livery() -> None:
    m, _ = _build()
    # (the bed's deck timber, as the lead's look at v2 asked; the radiator's core dark grey, a black one read as a
    # hole in gate round 1)
    allowed = {lorry.BODY, lorry.WING, lorry.LINE, lorry.CREAM, lorry.LAMP, lorry.CHURN, lorry.GLASS, lorry.DRUM,
               lorry.TIMBER, lorry.GRILLE}
    ground = ("base", "road", "verge", "post", "stand", "driver", "figure")
    off = [(p["part"], p["colour"], p["note"]) for p in m.parts
           if p["colour"] not in allowed and not any(w in p["note"] for w in ground)]
    assert off == [], off[:10]
    # the radiator's face (x under 60, the band's and grille's) has no green in it: the lead's look read a flag
    face = [p for p in m.parts if "radiator" in p["note"] and p["colour"] == lorry.BODY]
    assert face == []


def test_nothing_reads_as_steering() -> None:
    """On round 1 x 1 posts alone the app read the whole lorry as turning on a stud with its wheels, and on a
    column of 1 x 1 bricks the steering wheel's stand: the Share panel said "Moves: steering" of a lorry with none.
    The middle posts and the column are two studs wide (src/dev/moves_probe.gd dump: no words)."""
    m, _ = _build()
    posts = [p for p in m.parts if p["note"] == "post" and p["lo"][2] < 0 < p["hi"][2]]
    assert len(posts) >= 4 and all(p["hi"][2] - p["lo"][2] == 40 for p in posts), \
        [(p["part"], p["lo"], p["hi"]) for p in posts]
    column = [p for p in m.parts if p["note"] == "steering column"]
    assert column and all(p["hi"][2] - p["lo"][2] == 40 for p in column)


def test_no_seam_and_the_part_count_inside_the_cap() -> None:
    m, _ = _build()
    assert signalbox.seams(m) == []
    assert 400 <= m.count() <= 1100
    shapes = {p["part"] for p in m.parts if not vocab.skipped(p["part"])}
    # 76 against the officials' fair 86, accepted by the lead as honest (LOOK3): the plain rails, the low tufts and
    # the closed churn each took a shape, and the gate's rounds took the lamp bar's and the milestone's (the lamps
    # are on the wings now, the verge has a track); none is added for the count, and none may fall away unnoticed
    assert len(shapes) >= 76
