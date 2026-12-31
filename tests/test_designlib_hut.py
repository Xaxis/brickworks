"""The alpine hut's techniques (tools/designlib/hut.py; showcase18).

The lead's looks, each held to its answer in the built scene: logs that run level between posts with no line
through six plates, snow on the roof as a load (a lip that varies run by run, two depths in the field, the dark
roof scoured bare near the ridge, never a 4 x 1 double curve), a chimney of stone tapering once to a stack that
keeps a column of air from the verge, firs that are tall cones of tiers, skis that stand in a rack, a broom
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


def test_the_roof_snow_is_a_load_rounded_over_a_bare_ridge_and_stepping_down() -> None:
    # the lead's look at module 3: square scoured patches read as holes; the ridge bare and dark between pillows of
    # snow, the field stepping down in long lines, one verge's snow rolling over its board
    m, _ = _scene()
    assert not [p for p in m.parts if p["part"] == "93273"], "4 x 1 double curves read as pills"
    assert not _noted(m, "roof scoured bare")
    assert len(_noted(m, "snow lip")) >= 4, "no run of the eave hangs further over"
    assert len(_noted(m, "snow hanging")) >= 4 and len(_noted(m, "snow cornice under")) >= 8
    ridge = _noted(m, "ridge bare")
    assert ridge and {p["colour"] for p in ridge} == {hut.TIMBER}
    pillows = _noted(m, "snow pillow")
    assert len(pillows) >= 12 and {p["part"] for p in pillows} <= {"15068", "11477"}
    assert len(_noted(m, "snow drift layer")) >= 4, "the field is one even sheet"
    cornice = _noted(m, "verge cornice")
    plates = _noted(m, "verge cornice plate")
    assert len(cornice) >= 6 and len(plates) == len([p for p in cornice if p["note"] == "verge cornice"])
    panel_end = max(_box(p)[1][0] for p in _noted(m, "hut_snow panel"))
    assert max(_box(p)[1][0] for p in cornice) > panel_end + 10, "the snow does not reach past the verge"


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
    mids = [(_box(p)[0][0] + _box(p)[1][0]) / 2 for p in puffs]
    assert all(b < a for a, b in zip(mids, mids[1:])), "each puff a step further downwind"
    assert not [p for p in puffs if p["part"] in ("3960", "43898")], "dishes stud on stud read as a mushroom"
    assert _noted(m, "chimney pot") and _box(_noted(m, "chimney pot")[0])[0][1] >= _box(cap)[1][1] - 1
    assert len(_noted(m, "chimney cap snow")) == 4, "the cap's studs bare round the pot read as a tray"
    lamps = _noted(m, "door lamp")
    assert lamps and {p["colour"] for p in lamps} == {hut.LAMP_COLOUR}, "clear and blue cones read as cold lamps"


def _base(n=12):
    m = lib2.Model("fir")
    for i in range(n):
        for k in range(n):
            m.add("3024", lib2.DBG, i, 0, k)
    return m


def test_a_fir_is_a_tall_cone_of_corner_slope_tiers_with_snow_on_their_faces() -> None:
    # the lead's look at v19: square hats with flat white plates between them read as a green pagoda; a fir is a
    # cone about twice as tall as wide, its tiers narrowing, the snow white slopes on the tiers' upper faces
    m = _base()
    out = hut.fir(m, 5, 1, 5, tiers=(6, 6, 4, 4, 4), note="fir", top="3942c")
    assert m.problems == [], m.problems
    assert out["width"] == 6 and out["parts"] == len(m.parts) - 144
    fir = m.parts[144:]
    lo = [min(_box(p)[0][i] for p in fir) for i in range(3)]
    hi = [max(_box(p)[1][i] for p in fir) for i in range(3)]
    assert hi[1] - lo[1] >= 2 * out["width"] * lib2.STUD, "a fir under twice as tall as wide reads as a pagoda"
    tiers = [p for p in fir if p["part"] in hut.CORNER.values()]
    assert len(tiers) == 4 * 5
    widths = []
    for t in range(5):
        ring = tiers[4 * t:4 * t + 4]
        assert len({p["part"] for p in ring}) == 1, ("a tier is four of one corner slope", t)
        widths.append({part: N for N, part in hut.CORNER.items()}[ring[0]["part"]])
        whites = [p for p in ring if p["colour"] == hut.SNOW]
        assert 1 <= len(whites) <= 2, ("every tier carries snow on some faces, never all", t)
    assert widths == sorted(widths, reverse=True) and widths[0] > widths[-1], widths
    assert not [p for p in fir if p["colour"] == hut.SNOW and p["part"] in ("3022", "3031", "3958", "41539")], \
        "a white plate between tiers reads as a hat's brim"
    trunk = [p for p in fir if p["note"] == "fir trunk"]
    assert len(trunk) == 1 and trunk[0]["colour"] == hut.FIR_TRUNK and _box(trunk[0])[1][1] - _box(trunk[0])[0][1] <= 28


def test_every_second_fir_tier_turns_on_a_jumper() -> None:
    # the lead's look at module 3: square tiers read square from every side; a turned tier stands on its own plate,
    # held at its middle tube by a 2 x 2 jumper's one stud on the tier below
    m = _base()
    out = hut.fir(m, 5, 1, 5, tiers=(6, 6, 4, 4), note="fir")
    assert m.problems == [], m.problems
    assert out["turned"] == 2
    jumpers = [p for p in m.parts if p["part"] == "87580"]
    assert len(jumpers) == 3, "a jumper under every tier but the first"
    axis = (6 * lib2.STUD, 6 * lib2.STUD)
    for p in jumpers:
        assert (round(p["origin"][0]), round(p["origin"][2])) == axis, "the jumper's stud is off the trunk's line"
    tiers = [p for p in m.parts if p["part"] in hut.CORNER.values()]
    for t in range(4):
        skew = {abs(round(p["M"][0][0], 3)) for p in tiers[4 * t:4 * t + 4]}
        assert skew == {0.707} if t % 2 else skew <= {0.0, 1.0}, (t, skew)
    assert not [p for p in m.parts if p["part"] == "4589"], "a cone's spike for a tip reads as a nozzle"


def test_the_firs_stand_grouped_the_tallest_behind() -> None:
    m, info = _scene()
    tops = [f["top"] for f in info["firs"]]
    assert len(tops) == 3 and tops[0] > max(tops[1:]), tops
    feet, tall = {}, []
    for n in ("fir", "young fir", "sapling"):
        trunk = [p for p in m.parts if p["note"] == n + " trunk"]
        assert len(trunk) == 1, n
        feet[n] = _box(trunk[0])[0]
        tall.append(max(_box(p)[1][1] for p in m.parts if p["note"].startswith(n + " ") or p["note"] == n + " snow")
                    - feet[n][1])
    assert tall[0] > tall[1] > tall[2], ("three heights", tall)
    assert feet["fir"][2] < feet["young fir"][2], "the tallest stands behind the young one"


def test_the_sled_stands_on_curled_runners_with_its_deck_raised() -> None:
    m = _base()
    out = hut.sled(m, 2, 2, 1)
    assert m.problems == [], m.problems
    runners = [p for p in m.parts if p["note"] == "sled runner"]
    tips = [p for p in m.parts if p["note"] == "sled runner tip"]
    slats = [p for p in m.parts if p["note"] == "sled slat"]
    assert len(runners) == 2 and len(tips) == 2 and len(slats) == 2
    assert not [p for p in m.parts if p["note"] == "sled deck"], "a deck under the slats read as a pallet"
    runner_top = max(_box(p)[1][1] for p in runners)
    assert all(_box(p)[0][1] >= runner_top + lib2.PLATE for p in slats), "the slats lie on the runners: a box"
    zs = sorted(_box(p)[0][2] for p in slats)
    assert zs[1] - zs[0] >= 2 * lib2.STUD, "the slats touch: one slab"
    assert min(_box(p)[0][2] for p in tips) > max(_box(p)[1][2] for p in slats) - 1, "the tips stand before the slats"
    assert out["parts"] == len(m.parts) - 144


def test_the_skis_stand_upright_in_the_rack_clear_of_the_rail() -> None:
    # the lead's look at v19: the flat 4L skis read as paddles; long skis with curled tips up, and ski poles
    # beside them, dark, never the red of the snow poles
    m, _ = _scene()
    rail = [p for p in m.parts if p["note"] == "ski rack"][0]
    skis = [p for p in m.parts if p["part"] == hut.SKI]
    assert hut.SKI != "99774" and len(skis) == 2
    poles = _noted(m, "ski pole")
    assert len([p for p in poles if p["part"] == "90540"]) == 2
    assert {p["colour"] for p in poles if p["part"] == "90540"} == {hut.POLE_COLOUR} != {lib2.RED}
    snow = min(_box(p)[0][1] for p in _noted(m, "ski rack post"))
    for p in skis:
        lo, hi = _box(p)
        assert round(hi[1] - lo[1]) >= 110, "a ski stands on its tail, taller than the keeper"
        assert lo[1] >= snow, "the ski's tail sinks into the snow"
        # the tip up: the ski's curl (its -z end, -y) turned to -y in the world
        assert p["M"][1][2] > 0.99, "the ski's tip points down"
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


def test_the_path_is_shovelled_with_banks_and_the_front_edge_rolls() -> None:
    # the lead's look at module 3: an empty flat white foreground with stepped plate edges; the figure clears snow
    m, info = _scene()
    path = _noted(m, "shovelled path")
    assert path and {p["colour"] for p in path} == {lib2.LBG}
    banks = _noted(m, "snow bank")
    assert len(banks) >= 6 and {p["part"] for p in banks} == {"11477"}
    roll = _noted(m, "snow rolling over the edge")
    front = max(_box(p)[1][2] for p in m.parts if p["note"] == "base")
    assert len(roll) >= 6 and all(_box(p)[1][2] == front for p in roll), "the roll stops short of the edge"
    assert min(info["level"].values()) == 1, "a one-stud ledge along the front"
    mounds = _noted(m, "snow mound")
    assert len(mounds) == 4 and {p["part"] for p in mounds} == {"15068"}
    faces = {p["colour"] for p in _noted(m, "hill face")}
    assert faces == {lib2.DBG, lib2.LBG}, "the cut face is two greys, no tan bed (a plinth's stripe)"
    assert max(info["level"].values()) >= 4, "the slope rises behind the hut"
    bank = _noted(m, "back wall drift")
    assert len(bank) == hut.HUT_W // 2 and {p["part"] for p in bank} == {"15068"}
    assert all(_box(p)[1][2] == 2 * lib2.STUD for p in bank), "the drift leans on the back wall"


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


def test_spaced_bargeboard_brackets_still_hold_every_backing_piece() -> None:
    # 30 brackets under the verges no picture shows: every second or third row, each backing piece keeping its
    # first and last and the top three rows theirs (spaced alone, a top one that did not clear left a seam)
    counts = {}
    for step in (1, 3):
        old = hut.lifeboat.boards

        def spaced(*a, step=step, **k):
            k["bracket_step"] = step
            return old(*a, **k)
        hut.lifeboat.boards = spaced
        try:
            m, _ = hut.module_hut(measure=False)
        finally:
            hut.lifeboat.boards = old
        brackets = [p for p in m.parts if p["note"] == "bargeboard bracket"]
        backing = [p for p in m.parts if p["note"] == "bargeboard backing"]
        counts[step] = len(brackets)
        for b in backing:
            lo, hi = _box(b)
            assert any(all(_box(k)[0][i] <= hi[i] + 6 and _box(k)[1][i] >= lo[i] - 6 for i in range(3))
                       for k in brackets), ("a backing piece with no bracket", b["origin"])
    assert counts[3] < counts[1] * 0.7, counts


def test_a_roof_style_lays_its_own_verge_through_the_hook() -> None:
    laid = []

    def hook(local, vx, side, y, rows, front, rng):
        laid.append((vx, side, front, len(rows)))
        return side > 0                                   # the +x verge its own, the -x lib2's tiles

    style = dict(lib2.ROOF_STYLES["hut_snow"], verge_dress=hook)
    lib2.ROOF_STYLES["hook_test"] = style
    try:
        m = lib2.Model("roof")
        lib2.hinged_roof(m, 0, 0, 0, 10, 8, style="hook_test", seed=1, closed=True, boards=hut.SNOW, gable=None,
                         mitre=True, verge_plates=0, overhang=2)
    finally:
        del lib2.ROOF_STYLES["hook_test"]
    assert {(s, f) for (_, s, f, _) in laid} == {(-1, True), (1, True), (-1, False), (1, False)}
    # the runs down each verge (the cap rows' end studs are lib2's either way: a plate and a tile at the top)
    runs = [p for p in m.parts if p["note"] == "hook_test verge" and p["part"] not in ("3024", "3070b")]
    xs = {round(_box(p)[0][0]) for p in runs}
    assert runs and max(xs) < 5 * lib2.STUD, ("lib2 laid the verge the hook took", xs)
