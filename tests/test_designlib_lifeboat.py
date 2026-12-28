"""The lifeboat station's gable and ground (tools/designlib/lifeboat.py; showcase14).

showcase13's judges named two things every round: bargeboards that read as stacks of strips whose ends stepped up at
the apex, with a finial standing on a block in the boards' V; and a plain base. These hold the module to the
answers: each board two lanes of long tiles on a backing (no joint across it but where the rake outruns a 1 x 8),
an eave tail on every verge, no verge trim standing over the board; at each apex a finial on a clip whose bar is
upright and on the apex line, held by the front board's own top cell; the gable closed from every camera; no
line nothing crosses at the finial (check_design's own rule, re-read by signalbox.seams); and ground in levels:
the sea's trans tiles on a dark blue bed, the shingle flush with it, the apron a plate up with its edge stepping
down. The physical proof is src/dev/roof_audit.gd --gate (bench/results/showcase14-2026-12-27/FINDINGS.txt).
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import lib2  # noqa: E402
import lifeboat as fs  # noqa: E402
import signalbox  # noqa: E402

_MODULE = {}


def _module():
    if not _MODULE:
        _MODULE["m"], _MODULE["info"] = fs.module()
    return _MODULE["m"], _MODULE["info"]


def _box(p):
    return lib2.box_of(p["part"], p["M"], p["origin"])


def test_the_roof_is_closed_and_each_verge_is_one_board_with_a_tail() -> None:
    m, info = _module()
    g = info["gaps"]
    assert g["closed"], g
    assert g["gable_lo"] <= 2 and g["gable_hi"] <= 2 and g["ridge"] <= 2 and g["apex_step"] <= 2, g
    tails = [p for p in m.parts if p["note"] == "bargeboard tail"]
    assert len(tails) == 4, len(tails)
    # the board's face: long tiles, at most two pieces a lane on a verge of this depth (showcase13's boards were
    # 2 x 6, 2 x 4 and 2 x 2 tiles end to end, a joint across the board every few studs)
    face = [p for p in m.parts if p["note"] == "bargeboard"]
    assert face and all(p["part"] in fs.TILE1_ALONG.values() for p in face), {p["part"] for p in face}
    assert sum(p["part"] in ("4162", "6636") for p in face) >= 4, [p["part"] for p in face]
    assert len(face) <= 4 * 2, len(face)                  # the upper lane: one or two tiles a verge
    # no verge trim of plates standing over the board: the verge's run is a single tile layer, only the halves' top
    # rows rising under their tile to the cap's height (at most two plates on each of the four verges' top row)
    raised = [p for p in m.parts if p["note"].endswith(" verge") and p["part"] == "3024"]
    assert len(raised) <= 8, len(raised)
    tiles = [p for p in m.parts if p["note"].endswith(" verge") and p["part"] in fs.TILE1_ALONG.values()]
    assert len(tiles) >= 8, len(tiles)


def test_the_scalloped_lane_pairs_quarter_rounds_into_lobes() -> None:
    m, _ = _module()
    lobes = [p for p in m.parts if p["note"] == "bargeboard scallop"]
    assert len(lobes) >= 8 and len(lobes) % 2 == 0, len(lobes)
    assert all(p["part"] == "25269" for p in lobes)
    # each pair is two different turns (the round corners outward), not one tile repeated
    assert len({p["M"] for p in lobes}) >= 4, len({p["M"] for p in lobes})


def test_each_finial_stands_upright_on_the_apex_line_held_by_the_board() -> None:
    m, info = _module()
    off = info["boards"]["finial_off"]
    assert len(off) == 2 and all(abs(v) <= 1.5 for v in off), off
    clips = [p for p in m.parts if p["part"] == "15712" and p["note"].startswith("finial")]
    bars = [p for p in m.parts if p["part"] == "87994"]
    seats = [p for p in m.parts if p["note"] == "finial seat"]
    assert len(clips) == len(bars) == len(seats) == 2, (len(clips), len(bars), len(seats))
    for bar in bars:
        assert bar["M"] == lib2.FACE["up"], bar["M"]          # upright
    # the clip's bore is upright (its own z along the world's y) and the bar runs through it
    for clip, bar in zip(sorted(clips, key=lambda p: p["origin"][0]), sorted(bars, key=lambda p: p["origin"][0])):
        assert tuple(row[2] for row in clip["M"]) == (0, 1, 0), clip["M"]
        lo, hi = _box(bar)
        assert lo[1] <= clip["origin"][1] - 4 and hi[1] >= clip["origin"][1] + 4, (lo, hi, clip["origin"])
    # the finial's top stands over the roof's ridge
    ridge = max(_box(p)[1][1] for p in m.parts if p["note"].startswith("tile_closed"))
    cones = [p for p in m.parts if p["part"] == "4589"]
    assert all(_box(c)[1][1] > ridge for c in cones), (ridge, [_box(c)[1][1] for c in cones])


def test_the_finial_leaves_no_line_nothing_crosses() -> None:
    m, info = _module()
    clips = [p for p in m.parts if p["part"] == "15712" and p["note"].startswith("finial")]
    lines = {round(p["origin"][0] / lib2.STUD) for p in clips} | {round(p["origin"][0] / lib2.STUD) + s
                                                                 for p in clips for s in (-1, 1)}
    top = min(_box(p)[0][1] for p in clips) / lib2.PLATE
    near = [s for s in signalbox.seams(m) if s[1] == "x" and s[2] in lines and s[3] + s[0] >= top - 2]
    assert not near, near


def test_the_finial_finds_the_apex_at_every_depth() -> None:
    for depth in (8, 10, 11, 13, 14):
        _, info = fs.test_house(depth=depth, length=6, measure=False)
        off = info["boards"]["finial_off"]
        assert all(abs(v) <= 1.5 for v in off), (depth, off)


def test_the_ground_steps_from_the_sea_up_to_the_apron() -> None:
    m, info = _module()
    sea = [p for p in m.parts if p["note"] == "sea"]
    bed = [p for p in m.parts if p["note"] == "sea bed"]
    assert sea and bed, (len(sea), len(bed))
    assert all(p["colour"] in (lib2.TRANS_LIGHT_BLUE, lib2.TRANS_CLEAR) for p in sea)
    assert all(p["colour"] == fs.DARK_BLUE for p in bed)
    sea_top = max(_box(p)[1][1] for p in sea)
    shingle = [p for p in m.parts if p["note"] in ("shingle", "surf")]
    setts = [p for p in m.parts if p["note"] == "setts"]
    assert shingle and setts
    assert max(_box(p)[1][1] for p in shingle) == sea_top               # the beach flush with the sea
    assert min(_box(p)[1][1] for p in setts) == sea_top + lib2.PLATE    # the apron a plate up
    # the apron's edge steps down to the beach: every edge slope faces a lower cell
    edge = [p for p in m.parts if p["note"] == "apron edge"]
    assert edge and all(p["part"] == "54200" for p in edge)
    assert info["ground"]["shingle"] > 10 and info["ground"]["foam"] > 5, info["ground"]


def test_a_figure_turned_a_quarter_is_not_read_as_a_roof_half() -> None:
    # a figure's arms hang 10 degrees off upright; turned to face -x they are tipped about x like a hinged half, and
    # ridgegap once took them for the roof's (the station's coxswain moved its apex 3.6 LDU off closed)
    import ridgegap
    m, info = fs.test_house(depth=10, length=6, measure=True)
    before = info["gaps"]["apex_step"]
    lib2.minifig(m, 0, 2, 1, 3, note="crew")
    after = ridgegap.measure(ridgegap.of_model(m), gables=(2 * lib2.STUD, 8 * lib2.STUD))
    assert after["apex_step"] == before and after["closed"], (before, after["apex_step"])


_STATION: list = []


def _station():
    if not _STATION:
        _STATION.append(fs.build(measure=False))
    return _STATION[0]


def test_the_station_has_no_seam_and_its_facing_openings_never_share_a_side() -> None:
    # check_design's rule reads a line across the whole model: two facing openings whose sides fall on one line leave
    # it bare (the station's first back windows did), so each wall's opening sides land on the other's bricks or
    # inside its frames
    import signalbox
    m, info = _station()
    assert signalbox.seams(m) == [], signalbox.seams(m)[:4]
    sides = {}
    for p in m.parts:
        if p["note"] in ("window top", "door frame", "window"):
            lo, hi = _box(p)
            if hi[0] - lo[0] < hi[2] - lo[2]:
                continue                        # the +x gable's light, facing along x
            wall = "front" if lo[2] > 10 * lib2.STUD else "back"
            sides.setdefault(wall, set()).update({round(lo[0] / lib2.STUD), round(hi[0] / lib2.STUD)})
    assert len(sides.get("back", ())) == 4 and len(sides.get("front", ())) == 4, sides
    assert not sides["front"] & sides["back"], sides


def test_the_window_is_its_own_opening_not_a_frame_over_a_door() -> None:
    # the lead's look at the module: a round-topped lattice frame stacked on a plain glazed one read as a white door
    # under the window; the window is now the round top alone on its sill, the door a granite frame a course taller
    m, info = _station()
    tops = [p for p in m.parts if p["note"] == "window top"]
    door = [p for p in m.parts if p["note"] == "door frame"]
    assert len(tops) == 1 and len(door) == 1
    for t in tops:
        sill = [p for p in m.parts if p["note"] == "window sill" and abs(_box(p)[0][0] - _box(t)[0][0]) < 1
                and abs(_box(p)[0][2] - _box(t)[0][2]) < 21]
        assert sill and abs(_box(sill[0])[1][1] - _box(t)[0][1]) < 1, (t["origin"], len(sill))
        assert _box(t)[0][1] - _box(door[0])[0][1] >= 9 * lib2.PLATE          # the sill well over the door's foot


def test_the_lawn_is_turf_studded_only_where_something_stands_or_in_rough_patches() -> None:
    m, info = _station()
    turf = info["ground"]["turf"]
    studs = [p for p in m.parts if p["note"] == "turf studs"]
    tiles = [p for p in m.parts if p["note"] == "turf"]
    cells = sum(round((_box(p)[1][0] - _box(p)[0][0]) / lib2.STUD) * round((_box(p)[1][2] - _box(p)[0][2]) / lib2.STUD)
                for p in studs)
    assert tiles and cells <= turf["rough"] + 13, (cells, turf)   # the flagstaff, the lamp's foot, the bed, the bench
    assert all(p["colour"] == lib2.GREEN for p in studs + tiles + [p for p in m.parts if p["note"] == "lawn"])
    # dune grass tufts on the sand at the lawn's foot, never two within a stud of each other (their leaves spread)
    stems = sorted((round(_box(p)[0][0] / lib2.STUD), round(_box(p)[0][2] / lib2.STUD))
                   for p in m.parts if p["note"] == "dune grass")
    assert stems
    for a in stems:
        for b in stems:
            if a != b:
                assert max(abs(a[0] - b[0]), abs(a[1] - b[1])) >= 2, (a, b)


def test_the_seam_rule_counts_nothing_curved_or_a_side_stud_as_crossing_a_line() -> None:
    # signalbox.seams re-reads check_design's rule, which leaves out every curved part (a round window top, an
    # arch) and fills no lattice cell with a side stud: the station's round-topped back windows, their middles on
    # the side door's side, and its folded doors' planks on side-stud bricks each left a line the app found bare
    # and this read as crossed
    import signalbox

    def towers(bridge):
        m = lib2.Model("t")
        for k in range(3):                      # two columns of 1 x 1 bricks, side by side: line x=2 between them
            m.add("3005", lib2.WHITE, 1, 3 * k, 0)
            m.add("3005", lib2.WHITE, 2, 3 * k, 0)
        bridge(m)
        return [s for s in signalbox.seams(m) if s[1] == "x" and s[2] == 2]

    def round_top(m):                           # a round top across the line, behind
        m.add("30044", lib2.WHITE, 1, 0, 3)
        m.add("3004", lib2.WHITE, 1, 8, 3)

    def square_frame(m):                        # a plain frame across it, a brick over
        m.add("60592", lib2.WHITE, 1, 0, 3)
        m.add("3004", lib2.WHITE, 1, 6, 3)

    def side_studs(m):                          # a column of side-stud bricks whose studs reach over the line
        for k in range(3):
            m.add("87087", lib2.WHITE, 1, 3 * k, 2, 1)

    assert towers(square_frame) == []
    assert towers(round_top) and towers(round_top)[0][0] >= 8, towers(round_top)
    assert towers(lambda m: None) and towers(side_studs), towers(side_studs)


def test_the_lead_s_v15_notes_hold_doors_foam_oculus_capstan_and_slates() -> None:
    m, info = _station()
    # the folded doors: planks standing on end, the opening's height, two to a leaf
    leaf = [p for p in m.parts if p["note"] == "door leaf"]
    assert len(leaf) == 4 and all(_box(p)[1][1] - _box(p)[0][1] == 80 for p in leaf), [_box(p) for p in leaf]
    # the surf: every waterline cell covered by white foam, so the line has no gaps
    zn = fs.coast_zones(*fs.HOUSE)
    surf = {c for c, k in zn.items() if k == "surf"}
    foam = set()
    for p in m.parts:
        if p["note"] in ("surf", "surf spray"):
            assert p["colour"] == lib2.WHITE
            lo, hi = _box(p)
            foam |= {(x, z) for x in range(round(lo[0] / 20), round(hi[0] / 20))
                     for z in range(round(lo[2] / 20), round(hi[2] / 20))}
    # (the rocks at the waterline take a few of its cells: build() lays them over the zones)
    taken = set()
    for p in m.parts:
        lo, hi = _box(p)
        if p["note"] not in ("surf", "surf spray", "sea", "base") and lo[1] <= 2 * lib2.PLATE < hi[1]:
            taken |= {(x, z) for x in range(round(lo[0] / 20), round(hi[0] / 20))
                      for z in range(round(lo[2] / 20), round(hi[2] / 20))}
    assert surf - taken <= foam, sorted(surf - taken - foam)[:5]
    # the oculus over the arch, centred on the gable's middle line; the capstan and its rope toward the bow axle
    rim = [p for p in m.parts if p["note"] == "oculus surround"]
    assert len(rim) == 1 and abs((_box(rim[0])[0][2] + _box(rim[0])[1][2]) / 2 - (fs.HOUSE[1] + fs.HOUSE[3] / 2) * 20) < 1
    rope = [p for p in m.parts if p["note"] == "capstan rope"]
    assert rope and _box(rope[0])[0][2] < 13 * 20, _box(rope[0])
    # the slates in more than one grey, the ridge capped in terracotta
    slates = {p["colour"] for p in m.parts if p["note"].startswith("slate")}
    assert len(slates) >= 2 and lib2.DBG in slates, slates
    assert any(p["colour"] == lib2.REDDISH_BROWN and "cap" in p["note"] for p in m.parts)


def test_the_finial_is_clip_collar_and_cone_about_a_quarter_of_the_gable() -> None:
    # every critic and gate judge called the finial with a round brick in it oversized; the lead overruled the spec
    m, info = _module()
    fin = [p for p in m.parts if p["note"].startswith("finial") and p["note"] != "finial seat"]
    assert sorted({p["part"] for p in fin}) == ["15712", "4589", "85861", "87994"], sorted({p["part"] for p in fin})
    clips = [p for p in m.parts if p["part"] == "15712" and p["note"].startswith("finial")]
    cones = [p for p in m.parts if p["part"] == "4589"]
    gable_lo = min(_box(p)[0][1] for p in m.parts if p["note"].startswith("gable"))
    apex = max(c["origin"][1] for c in clips)
    rise = max(_box(c)[1][1] for c in cones) - apex
    assert rise <= 0.4 * (apex - gable_lo), (rise, apex - gable_lo)


# -- the station's techniques, each on its own (reusable by the next build) -------------------------------------


def test_slate_dress_lays_random_widths_with_no_joint_over_one_below_and_scatters_the_second_grey() -> None:
    import random
    m = lib2.Model("slates")
    rng = random.Random(3)
    joints_by_course = []
    for k in range(10):
        n0 = m.count()
        fs._slate_dress(m, 0, 13, 0, k, "front", rng, k)
        course = sorted(m.parts[n0:], key=lambda p: p["lo"][0])
        assert course[0]["lo"][0] == 0 and course[-1]["hi"][0] == 13 * lib2.STUD
        assert all(abs(a["hi"][0] - b["lo"][0]) < 0.5 for a, b in zip(course, course[1:]))   # no gap, no overlap
        joints_by_course.append({round(p["hi"][0] / lib2.STUD) for p in course[:-1]})
    for below, above in zip(joints_by_course, joints_by_course[1:]):
        assert not below & above, (below, above)
    colours = [p["colour"] for p in m.parts]
    assert set(colours) <= {lib2.DBG, fs.OLD_DARK_GREY}
    share = colours.count(fs.OLD_DARK_GREY) / len(colours)
    assert 0.04 < share < 0.3, share
    assert all(p["part"] != "63864" for p in m.parts if p["colour"] == fs.OLD_DARK_GREY)   # no 1 x 3 in it


def test_foam_covers_every_waterline_cell_with_white_touching_pieces_and_sprays_only_onto_water() -> None:
    import random
    m = lib2.Model("foam")
    surf = {(6, z) for z in range(0, 8)} | {(7, z) for z in range(8, 14)}
    sea = {(x, z) for z in range(14) for x in range(0, 6 if z < 8 else 7)}
    spray = fs.foam(m, surf, sea, random.Random(5))
    cover = set()
    for p in m.parts:
        assert p["colour"] == lib2.WHITE and p["lo"][1] == 2 * lib2.PLATE
        cover |= {(x, z) for x in range(round(p["lo"][0] / 20), round(p["hi"][0] / 20))
                  for z in range(round(p["lo"][2] / 20), round(p["hi"][2] / 20))}
    assert surf <= cover and spray <= sea and spray <= cover, (sorted(surf - cover), sorted(spray - sea))
    assert any(p["part"] in ("1126", "1748") for p in m.parts)        # 1 x 2 pieces where two cells line up
    assert len({p["part"] for p in m.parts}) >= 3                      # not one shape in a row


def test_oculus_centres_its_glass_on_the_gable_line_out_from_either_face() -> None:
    for face, sign in (("-x", -1), ("+x", 1)):
        m = lib2.Model("oculus")
        fs.oculus(m, 5, 0, 3, face=face)
        jumper, rim, glass = (next(p for p in m.parts if p["note"] == n)
                              for n in ("oculus", "oculus surround", "oculus glass"))
        mid = (3 + 1) * lib2.STUD
        for p in (rim, glass):
            assert abs((p["lo"][2] + p["hi"][2]) / 2 - mid) < 0.5, (face, p["note"])
        # layered outward from the wall face: jumper, then the dish, then the glass
        outward = [sign * (p["lo"][0] + p["hi"][0]) / 2 for p in (jumper, rim, glass)]
        assert outward == sorted(outward), (face, outward)
        # all of it outside the wall's face
        if sign < 0:
            assert all(p["hi"][0] <= 5 * lib2.STUD for p in (jumper, rim, glass)), face
        else:
            assert all(p["lo"][0] >= 6 * lib2.STUD for p in (jumper, rim, glass)), face


def test_capstan_runs_its_rope_through_the_fairlead_clip_and_carries_two_bars() -> None:
    m = lib2.Model("capstan")
    fs.capstan(m, (4, 6), (6, 5), 9)
    clip = next(p for p in m.parts if p["note"] == "capstan fairlead")
    rope = next(p for p in m.parts if p["note"] == "capstan rope")
    # the rope runs along z through the clip's bore (the clip's arm reaches -x, its bore 20 LDU off the plate)
    assert rope["hi"][2] - rope["lo"][2] >= 60 and rope["lo"][2] < clip["lo"][2]
    assert clip["lo"][0] - 20 <= rope["lo"][0] <= clip["lo"][0], (rope["lo"], clip["lo"])
    assert rope["lo"][1] >= clip["lo"][1] and rope["lo"][1] <= clip["hi"][1] + 4
    bars = [p for p in m.parts if p["note"] == "capstan bar"]
    assert len(bars) == 2 and {p["part"] for p in bars} == {"87994"}
    drum = next(p for p in m.parts if p["note"] == "capstan drum")
    assert drum["colour"] == fs.SAND and drum["part"] == "3941"
