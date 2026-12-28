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
    assert lorry.turn_sweep(m, board, pin, 90.0) == []
    # turned the other way it swings in over the deck: the sweep must say so, and at once
    hits = lorry.turn_sweep(m, board, pin, -90.0)
    assert hits and all(-20.0 <= h[0] < 0 for h in hits), hits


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
    # and the churn under it is off the ground and clear of the bed's side, over the gap
    body = next(m.parts[i] for i in info["driver"]["churn"] if m.parts[i]["part"] == "3062b")
    assert body["lo"][2] > 80 and body["lo"][1] > lorry.DECK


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
    allowed = {lorry.BODY, lorry.WING, lorry.LINE, lorry.CREAM, lorry.LAMP, lorry.CHURN, lorry.GLASS}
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
    assert len(shapes) >= 78
