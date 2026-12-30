"""The alpine hut's techniques (tools/designlib/hut.py; showcase18).

The lead's looks, each held to its answer in the built scene: logs that run level between posts with no line
through six plates, snow on the roof as a load (a lip that varies run by run, two depths in the field, the dark
roof scoured bare near the ridge, never a 4 x 1 double curve), a chimney of stone tapering once to a stack that
keeps a column of air from the verge, firs whose snow is inset on every ring, skis that stand in a rack, a broom
whose head lies on the stoop, and the whole under 1100 parts with the shape bar met. The physical proof is
src/dev/roof_audit.gd --gate (bench/results/showcase18-2026-12-30/FINDINGS.txt).
"""

from __future__ import annotations

import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import hut  # noqa: E402
import lib2  # noqa: E402
import signalbox  # noqa: E402

_SCENE = {}


def _scene():
    if not _SCENE:
        _SCENE["m"], _SCENE["info"] = hut.scene()
    return _SCENE["m"], _SCENE["info"]


def _box(p):
    return lib2.box_of(p["part"], p["M"], p["origin"])


def _cells(p) -> set:
    lo, hi = _box(p)
    return {(i, k) for i in range(round(lo[0] / lib2.STUD), round(hi[0] / lib2.STUD))
            for k in range(round(lo[2] / lib2.STUD), round(hi[2] / lib2.STUD))}


def _noted(m, *notes) -> list:
    return [p for p in m.parts if any((p.get("note") or "").startswith(n) for n in notes)]


def test_the_scene_is_clean_within_the_part_bound_and_the_shape_bar() -> None:
    m, _ = _scene()
    assert m.problems == [], m.problems[:5]
    assert signalbox.seams(m) == [], signalbox.seams(m)
    assert 400 <= m.count() <= 1100, m.count()
    import vocab
    shapes = vocab.measure([p["part"] for p in m.parts])["shapes"]
    assert shapes >= 87, shapes


def test_the_logs_run_level_between_posts() -> None:
    # v4's logs stood on end; the lead's look at modules 1 and 2 asked them horizontal: a 1 x 4 log brick is four
    # upright logs side by side, so on its side, its length standing as the band's 80 LDU, its four logs lie level
    m, _ = _scene()
    logs = [p for p in m.parts if p["part"] == "30137"]
    assert len(logs) >= 40
    for p in logs:
        lo, hi = _box(p)
        assert round(hi[1] - lo[1]) == 80, (p["origin"], lo, hi)
        assert sorted((round(hi[0] - lo[0]), round(hi[2] - lo[2]))) == [20, 24], (p["origin"], lo, hi)
    assert _noted(m, "post stud") and _noted(m, "post tie")


def test_the_roof_snow_is_a_load_with_a_varied_lip_and_scoured_patches() -> None:
    m, _ = _scene()
    roof = [p for p in m.parts if (p.get("note") or "").startswith("snow") and p["colour"] == hut.SNOW]
    assert not [p for p in m.parts if p["part"] == "93273"], "4 x 1 double curves read as pills"
    assert len(_noted(m, "snow lip")) >= 4, "no run of the eave hangs further over"
    assert len(_noted(m, "snow hanging")) >= 4 and len(_noted(m, "snow cornice under")) >= 8
    bare = _noted(m, "roof scoured bare")
    assert len(bare) >= 2 and {p["colour"] for p in bare} == {hut.TIMBER}
    assert _noted(m, "snow drift layer"), "the field is one even sheet"
    field = [p for p in roof if p["part"] in hut.TILE2.values()]
    assert len(field) >= 10, "the field is not laid two courses at a time"


def test_the_chimney_tapers_once_and_keeps_air_from_the_verge() -> None:
    m, info = _scene()
    x0, z0 = 5, 2
    wall_top = info["hut"]["top"] + 1
    ridge = info["hut"]["roof"]["top"]
    stack = [p for p in m.parts if (p.get("note") or "") == "chimney"]
    assert stack
    for p in stack:
        lo, hi = _box(p)
        assert lo[1] >= wall_top * lib2.PLATE - 1, "the stack starts at the wall's top"
        assert hi[0] <= (x0 - 3) * lib2.STUD, ("a stack beside the verge is a seam", lo, hi)
    breast = _noted(m, "chimney breast")
    assert max(_box(p)[1][0] for p in breast) == x0 * lib2.STUD, "the breast stands against the gable"
    cap = _noted(m, "chimney cap")[0]
    assert _box(cap)[0][1] >= ridge * lib2.PLATE, "the cap is just over the ridge"
    puffs = _noted(m, "chimney smoke")
    xs = [_box(p)[0][0] for p in puffs]
    assert len(puffs) >= 3 and xs[-1] < xs[0], "the plume leans downwind"
    assert not [p for p in puffs if p["colour"] == lib2.TRANS_CLEAR], "a clear plume reads as glass"


def test_a_fir_tapers_with_its_snow_inset_on_every_ring() -> None:
    m = lib2.Model("fir")
    for i in range(12):
        for k in range(12):
            m.add("3024", lib2.DBG, i, 0, k)
    out = hut.fir(m, 5, 1, 5, tiers=(8, 6, 4), note="fir")
    assert m.problems == [], m.problems
    assert out["width"] == 8
    snow = [p for p in m.parts if p["note"].startswith("snow on fir")]
    rings = {N: [p for p in m.parts if p["note"] == f"fir bough {N}"] for N in (8, 6, 4)}
    widths = []
    for (N, ring), cap in zip(rings.items(), snow):
        lo = min(_box(p)[0][0] for p in ring)
        hi = max(_box(p)[1][0] for p in ring)
        widths.append(hi - lo)
        clo, chi = _box(cap)
        assert clo[0] == lo + lib2.STUD and chi[0] == hi - lib2.STUD, ("the snow overhangs the ring", N)
        assert cap["colour"] == hut.SNOW
    assert widths == sorted(widths, reverse=True) and widths[0] > widths[-1]


def test_the_skis_stand_upright_in_the_rack_clear_of_the_rail() -> None:
    m, _ = _scene()
    rail = [p for p in m.parts if p["note"] == "ski rack"][0]
    skis = [p for p in m.parts if p["part"] == "99774"]
    assert len(skis) == 2
    for p in skis:
        lo, hi = _box(p)
        assert round(hi[1] - lo[1]) == 80, "a ski stands on its tail"
        # its middle past the rail's face (its box, snapped to the lattice, reaches 4 LDU back; the shape 1)
        assert (lo[2] + hi[2]) / 2 >= _box(rail)[1][2], "the ski stands in front of the rail"


def test_the_broom_lies_on_the_stoop_and_the_log_ends_face_out() -> None:
    m, info = _scene()
    broom = m.parts[info["sweeper"]["broom"]]
    top = max(_box(p)[1][1] for p in _noted(m, "stoop top"))
    assert _box(broom)[0][1] >= top - 4, ("the broom's head runs into the stone", _box(broom))
    ends = _noted(m, "log store, sawn end")
    store = [p for p in m.parts if p["note"] == "log store" and p["part"] == "87087"]
    assert ends and store
    face = min(_box(p)[0][0] for p in store)
    assert all(_box(p)[1][0] <= face + 1 for p in ends), "the sawn ends face the hero, out of the stack"


def test_a_face_course_is_laid_in_the_longest_bricks() -> None:
    ring = {(i, 0) for i in range(20)} | {(i, 9) for i in range(20)} | {(0, k) for k in range(10)} | \
        {(19, k) for k in range(10)}
    m = lib2.Model("ring")
    n = hut._face_fill(m, ring, 0, lib2.DBG, random.Random(3), 0)
    covered = set()
    for p in m.parts:
        c = _cells(p)
        assert not c & covered
        covered |= c
    assert covered == ring
    assert n <= len(ring) // 4, n


def test_a_bed_over_a_hollow_strip_keeps_only_a_hand_that_holds() -> None:
    # a strip two studs deep over nothing but its two ends: a lower plate wholly inside it is held only by an upper
    # plate that reaches across to one resting on an end
    cells = {(i, k) for i in range(8) for k in range(2)}
    support = {(0, 0), (0, 1), (7, 0), (7, 1)}
    for seed in range(12):
        m = lib2.Model("strip")
        hut.bed(m, cells, 0, lib2.WHITE, random.Random(seed), note="snow bed", support=support)
        assert m.problems == [], (seed, m.problems)
        low = [p for p in m.parts if round(_box(p)[0][1]) == 0]
        up = [p for p in m.parts if round(_box(p)[0][1]) == lib2.PLATE]
        assert low and up
        cells_of = [_cells(p) for p in low]
        joined = {i for i, c in enumerate(cells_of) if c & support}
        grew = True
        while grew:
            grew = False
            for p in up:
                over = {i for i, c in enumerate(cells_of) if c & _cells(p)}
                if over & joined and not over <= joined:
                    joined |= over
                    grew = True
        assert joined == set(range(len(low))), (seed, len(joined), len(low))


def test_tie_layers_cross_every_gap_of_more_than_four_plates() -> None:
    # posts' free plate bottoms (LDU) between their side-stud bricks: ties chosen so the line from 0 to 160 is
    # never bare for more than four plates (check_design reads six as a seam)
    free = {(3, 5): [0, 8, 16, 72, 80, 88, 96, 144], (4, 5): [40, 48, 104, 112]}
    ties = hut.tie_layers(free, 0, 160)
    layers = sorted(y for ys in ties.values() for y in ys)
    stops = [-8] + layers + [160]
    assert max(b - a for a, b in zip(stops, stops[1:])) <= 8 * 5, (layers, ties)
    assert set(ties) == set(free), "both posts carry ties"


def test_a_hinged_roof_takes_its_hinge_spacing_and_its_own_panel() -> None:
    seen = []

    def panel(local, cells, y, colour, rng, note, held):
        seen.append((len(cells), len(held)))
        hut.bed(local, cells, y, colour, rng, note, support=held)

    counts = {}
    for step in (3, 7):
        m = lib2.Model("roof")
        lib2.hinged_roof(m, 0, 0, 0, 16, 10, style="tile", seed=1, hinge_step=step, panel=panel)
        counts[step] = len([p for p in m.parts if "hinge" in (p.get("note") or "")])
    assert seen and all(h > 0 for _, h in seen)
    assert counts[7] < counts[3], counts
