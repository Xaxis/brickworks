"""The closed gable (tools/designlib/gable.py) and the check that says how closed a roof is (ridgegap.py).

Every blind trial of showcase12's gingerbread house named "a roof gap at the gable", and the roof audit passed the
file. ridgegap looks at a roof as the app's cameras do, ray by ray against each part's exact shape, and says the
widest open region (LDU) at each gable and along the ridge, and how lopsided the apex is. These hold it to finding
the pocket a ridge beam leaves at its end and a hole it is handed, and hold the closed gable to 0-2 LDU from every
camera with one peak at the apex, for each roof texture and depth, in clean parts. The physical proof is
src/dev/roof_audit.gd --gate (bench/results/techridge-2026-12-27/FINDINGS.txt).
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import demos  # noqa: E402
import gable  # noqa: E402
import lib2  # noqa: E402
import ridgegap  # noqa: E402

LENGTH = 6


def _walls(depth):
    m = lib2.Model("t")
    lib2.woven(m, {(i, k) for i in range(LENGTH + 4) for k in range(depth + 4)}, 0, lib2.DBG, random.Random(1),
               note="plinth")
    demos._walls(m, 2, 2, 2, LENGTH, depth, 12, lib2.TAN, seed=1)
    return m


def _measure(m):
    return ridgegap.measure(ridgegap.of_model(m), gables=(2 * 20, (2 + LENGTH) * 20))


def test_the_check_finds_the_pocket_under_a_ridge_beams_end() -> None:
    # showcase12's v13 roof: lib2.beam_roof over a depth of 12 (its 50.2 degrees), the gable studs up under it
    m = _walls(12)
    lib2.beam_roof(m, 2, 14, 2, LENGTH, 12, style="slate", seed=1, gable="slope", board_rise=2)
    res = _measure(m)
    assert res["roof"]["pitch"] == (50.2, 50.2)
    assert max(res["gable_lo"], res["gable_hi"]) > 6, res            # seen from the cameras: the pocket
    assert min(res["square"]) > 6, res["square"]                      # square on: the pocket and the rake's band
    assert not res["closed"]
    assert res["apex_step"] <= 2                                      # a beam's cap is symmetric


def test_the_closed_gable_is_closed_from_every_camera() -> None:
    for style, depth in (("slate", 8), ("tile", 11), ("pantile", 14)):
        m = _walls(depth)
        info = gable.closed_roof(m, 2, 14, 2, LENGTH, depth, style=style, seed=1)
        g = info["gaps"]
        assert g["closed"], (style, depth, {k: v["gap"] for k, v in g["views"].items()}, g["apex_step"])
        assert max(g["gable_lo"], g["gable_hi"], g["ridge"]) <= ridgegap.CLOSED
        assert g["apex_step"] <= ridgegap.CLOSED and max(g["roof"]["verge_mismatch"]) <= ridgegap.CLOSED
        assert m.problems == [], m.problems[:5]
        assert m.floating() == [], [m.parts[i]["note"] for i in m.floating()[:5]]
        for p in m.parts:
            assert lib2.made_in(p["part"], p["colour"]), (p["part"], p["colour"], p["note"])


def test_the_check_sees_a_hole_it_is_handed() -> None:
    # the closed gable with the +x gable's top taken off (its cheese slopes, plates and apex double slope): that
    # gable opens, the other stays closed
    m = _walls(10)
    gable.closed_roof(m, 2, 14, 2, LENGTH, 10, style="slate", seed=1, measure=False)
    gx = (2 + LENGTH - 1) * 20
    keep = [p for p in m.parts if not (p["note"] == "gable top" and p["lo"][0] >= gx - 1)]
    assert len(keep) < len(m.parts)
    res = ridgegap.measure(ridgegap.of_model(type("M", (), {"parts": keep})), gables=(40, (2 + LENGTH) * 20))
    assert res["gable_hi"] > ridgegap.CLOSED, res["gable_hi"]
    assert res["gable_lo"] <= ridgegap.CLOSED, res["gable_lo"]


def test_mitred_pitches_meet_at_one_peak_for_every_depth() -> None:
    for depth in range(8, 15):
        m = lib2.Model("t")
        info = lib2.hinged_roof(m, 2, 14, 2, 10, depth, style=gable._matched("slate"), seed=1, closed=True,
                                boards=lib2.DARK_BROWN, gable=None, mitre=True)
        ab, af = info["solved"]["back"][0], info["solved"]["front"][0]
        assert abs(math.degrees(af + ab) - 90) < 1.2, (depth, math.degrees(af), math.degrees(ab))
        assert 42 <= math.degrees(ab) <= 48 and 42 <= math.degrees(af) <= 48, depth
        assert abs(info["step"]) <= 1.0, (depth, info["step"])
        assert m.problems == [], (depth, m.problems[:3])


def test_without_mitre_the_closed_ridge_is_as_before() -> None:
    # every existing build keeps its roof: the closed ridge's own solve (depth 9: 41.1 degrees, step 2.7)
    m = lib2.Model("t")
    info = lib2.hinged_roof(m, 2, 14, 2, 10, 9, style="slate", seed=1, closed=True, boards=lib2.DARK_BROWN,
                            gable=None)
    assert info["pitch"] == 41.1 and info["step"] == 2.7 and "pitches" not in info
    assert info["solved"]["panel_lift"]["front"] == 0


def test_a_file_reads_back_as_the_model_it_was() -> None:
    m, _ = gable.house("slate", 8, length=LENGTH, measure=False)
    path = Path(__import__("tempfile").mkdtemp()) / "h.ldr"
    m.write_ldr(path)
    parts = ridgegap.read_ldr(path)
    assert len(parts) == m.count()
    a = sorted((p, o) for p, _c, o, _M in parts)
    b = sorted((q["part"], q["origin"]) for q in m.parts)
    for (pa, oa), (pb, ob) in zip(a, b):
        assert pa == pb and max(abs(u - v) for u, v in zip(oa, ob)) < 0.01, (pa, oa, pb, ob)
