"""The technique library (tools/designlib/lib2.py): each module lays real parts, in colours they are made in,
none through another, every one standing on something, the same for a seed and different for another, and
shaped as its technique says (TECHNIQUES.md). The physical proof is src/dev/roof_audit.gd --gate on the
demos' files (bench/results/techlib-*/audit); these hold the generator to what that check passed.
"""

from __future__ import annotations

import math
import random
import sys
from collections import Counter
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import demos  # noqa: E402
import lib2  # noqa: E402

NAMES = sorted(demos.DEMOS)


@pytest.mark.parametrize("name", NAMES)
def test_each_demo_is_clean(name: str) -> None:
    m = demos.DEMOS[name]()
    assert m.count() > 40, f"{name}: only {m.count()} parts"
    assert m.problems == [], f"{name}: {m.problems[:5]}"
    assert m.floating() == [], f"{name}: parts with nothing under them: {m.floating()[:5]}"
    for p in m.parts:
        assert p["part"] in lib2.catalogue(), p["part"]
        assert lib2.made_in(p["part"], p["colour"]), (p["part"], p["colour"])


@pytest.mark.parametrize("name", NAMES)
def test_each_demo_is_the_same_twice(name: str) -> None:
    a, b = demos.DEMOS[name]().ldr_lines(), demos.DEMOS[name]().ldr_lines()
    assert a == b and len(a) > 40


def test_a_brick_is_written_where_ldraw_puts_it(tmp_path: Path) -> None:
    m = lib2.Model("one")
    m.add("3001", lib2.RED, 0, 0, 0)
    line = m.ldr_lines()[0]
    # low corner at the origin: its top centre is 40 across, 24 up (LDraw -y) and 20 deep (LDraw -z)
    assert line == "1 4 40 -24 -20 1 0 0 0 1 0 0 0 1 3001.dat"
    m2 = lib2.Model("turned")
    m2.add("3001", lib2.RED, 0, 0, 0, rot=1)
    lo, hi = m2.parts[0]["lo"], m2.parts[0]["hi"]
    assert (hi[0] - lo[0], hi[2] - lo[2]) == (40, 80), "a quarter turn lays a 2 x 4 along z"


def test_two_parts_in_one_place_are_said() -> None:
    m = lib2.Model("clash")
    m.add("3001", lib2.RED, 0, 0, 0)
    m.add("3003", lib2.BLUE, 1, 1, 0)
    assert any(p.startswith("overlap") for p in m.problems)
    m3 = lib2.Model("colour")
    m3.add("2417", lib2.TAN, 0, 0, 0)
    assert any("not made in colour" in p for p in m3.problems)


@pytest.mark.parametrize("style", ["thatch", "slate", "pantile"])
def test_roof_courses_climb_the_pitch(style: str) -> None:
    m = lib2.Model(style)
    out = lib2.stepped_roof(m, 0, 10, 0, 8, 6, style, seed=1)
    rise = lib2.ROOF_STYLES[style]["rise"]
    hs = out["heights"]
    assert all(b - a == rise for a, b in zip(hs, hs[1:])), hs
    # the dressing faces down the roof on both sides: front courses toward -z, back toward +z
    # (thatch's outer stud each end runs down sideways, over the verge: leave those out)
    dressing = [p for p in m.parts if p["part"] in ("54200", "85984") and -1 * lib2.STUD < p["lo"][0] < 8 * lib2.STUD]
    assert dressing
    fronts = {p["M"] for p in dressing if p["lo"][2] < 3 * lib2.STUD}
    backs = {p["M"] for p in dressing if p["lo"][2] >= 4 * lib2.STUD}
    assert fronts == {lib2.rot_y(2)} and backs == {lib2.rot_y(0)}
    longer = lib2.Model("longer")
    lib2.stepped_roof(longer, 0, 10, 0, 12, 6, style, seed=1)
    assert longer.extent()[1][0] - m.extent()[1][0] == 4 * lib2.STUD
    assert m.problems == []


def test_thatch_has_bulk_texture_and_a_rolled_ridge() -> None:
    m = lib2.Model("thatch")
    lib2.stepped_roof(m, 0, 13, 0, 8, 6, "thatch", seed=2)
    hist = Counter(p["part"] for p in m.parts)
    assert hist["3665b"] == 2 * (8 + 2), "an inverted slope under every overhang stud, both eaves"
    assert hist["30367b"] == 5, "the ridge rolled in a row of 2 x 2 domes"
    assert hist["93273"] == 0, "a curved 4 x 1 double slope only rests on a ridge strip (the audit: hovers 8 LDU)"
    assert hist["2412b"] and not hist["6141"], "grille bands, no round-plate dots (noise, the lead's look at w8)"
    colours = Counter(p["colour"] for p in m.parts if p["part"] in ("54200", "85984"))
    assert colours[lib2.TAN] and colours[lib2.DARK_TAN]
    verge = [p for p in m.parts if p["part"] == "54200" and p["M"] in (lib2.rot_y(1), lib2.rot_y(3))]
    assert verge, "the thatch rolls over the verges"


def test_hinged_roof_tips_two_halves_on_tilting_hinges() -> None:
    m = lib2.Model("pitched")
    lib2.plinth(m, 0, 0, 16, 16)
    out = lib2.cottage(m, 2, 1, 3, 11, 8, "thatch", seed=2, pitched=True)
    assert m.problems == []
    assert 20 <= out["pitch"] <= 45, out
    bases = [p for p in m.parts if p["part"] == "3937"]
    tops = [p for p in m.parts if p["part"] == "3938"]
    assert len(bases) == len(tops) >= 4, "a tilting hinge's two halves, along both eaves"
    # every hinge top and everything on the halves is tipped by the pitch, one half each way
    c = math.cos(math.radians(out["pitch"]))
    tipped = [p for p in m.parts if abs(abs(p["M"][1][1]) - c) < 1e-3]
    s = math.sin(math.radians(out["pitch"]))
    tilt = {round(p["M"][2][1] / s) for p in tipped}       # the pitch said back is rounded to a tenth
    assert tilt == {1, -1}, tilt
    assert {p["part"] for p in tipped} >= {"3938", "2412b", "54200"}, "the halves are dressed as thatch"
    # the gables are built up under the halves
    assert sum(p["note"] == "thatch gable" for p in m.parts) > 4


def test_a_woven_panel_18_wide_is_one_piece() -> None:
    # 18 studs: a hinged roof 16 long with its gable overhangs. Every split of 2-wide plates the longest three
    # give (12 + 6, 10 + 8...) breaks the lower layer on a line the upper layer's column pairs break on too, and
    # half the roof was held by nothing in the audit; an odd piece first (3 + 12 + 3) crosses every line
    lengths = lib2.lengths(lib2.PLATE2, lib2.DBG)
    barred = {2 * k for k in range(1, 9)}
    pieces = lib2.split(18, lengths, random.Random(1), barred)
    assert sum(pieces) == 18 and not lib2.joints_of(pieces) & barred, pieces
    m = lib2.Model("panel")
    lib2.woven(m, {(x, z) for x in range(18) for z in range(6)}, 0, lib2.DBG, random.Random(3))
    parts = m.parts
    held, todo = {0}, [0]
    while todo:
        a = parts[todo.pop()]
        for j, b in enumerate(parts):
            if j in held or a["lo"][1] == b["lo"][1]:
                continue
            if all(a["lo"][i] < b["hi"][i] and b["lo"][i] < a["hi"][i] for i in (0, 2)):
                held.add(j)
                todo.append(j)
    assert len(held) == len(parts), f"{len(parts) - len(held)} of {len(parts)} plates apart from the rest"


def test_cottage_door_and_a_figure_at_it() -> None:
    m = lib2.Model("door")
    lib2.plinth(m, 0, 0, 16, 16)
    lib2.cottage(m, 2, 1, 3, 11, 8, "thatch", seed=2, pitched=True, door=True)
    parts = Counter(p["part"] for p in m.parts)
    assert parts["60596"] == 1 and parts["60623"] == 1, "a door in its frame"
    assert sum(p["note"] == "door lintel" for p in m.parts) == 1
    ids = lib2.minifig(m, 4, 1, 12, 0)
    fig = [m.parts[i] for i in ids]
    assert [p["part"] for p in fig][:3] == ["3816c", "3817c", "3815b"] and len(fig) == 10
    # the feet's middle stands between the two studs of the cells it was given, on the surface
    legs = fig[0]
    assert abs(legs["origin"][0] - 5 * lib2.STUD) < 1e-6 and abs(legs["origin"][1] - (8 + 28)) < 1e-6
    assert m.problems == []


def test_slate_courses_run_in_a_bond() -> None:
    m = lib2.Model("slate")
    lib2.stepped_roof(m, 0, 10, 0, 8, 6, "slate", seed=3)
    for k in range(3):
        starts = sorted(p["lo"][0] for p in m.parts if p["note"] == f"slate {k}" and p["lo"][2] < 3 * lib2.STUD)
        halves = [p for p in m.parts if p["note"] == f"slate {k}" and p["part"] == "54200" and p["lo"][0] == starts[0]]
        assert bool(halves) == bool(k % 2), f"course {k}: a half slate starts every second course"
    assert not any(p["colour"] in (lib2.SAND_GREEN, lib2.OLIVE_GREEN, lib2.DARK_GREEN) for p in m.parts)


@pytest.mark.parametrize("species", ["oak", "blossom", "apple"])
def test_broadleaf_crowns_are_layered_and_clear(species: str) -> None:
    m = lib2.Model(species)
    lib2.plinth(m, 0, 0, 16, 16)
    lib2.deciduous_tree(m, 7, 1, 7, species, seed=3)
    assert m.problems == []
    leaves = [p for p in m.parts if p["part"] == "2417"]
    heights = Counter(round(p["lo"][1] / lib2.PLATE) for p in leaves)
    assert len(leaves) >= 10 and len(heights) >= 3, heights
    bark = [p for p in m.parts if str(p["note"]).endswith("bark")]
    assert bark and all(p["M"] != lib2.FACE["up"] for p in bark), "bark stands on side studs"


def test_fir_tiers_turn_and_narrow_upward() -> None:
    m = lib2.Model("fir")
    lib2.conifer(m, 0, 1, 0, seed=3)
    assert m.problems == []
    branches = [p for p in m.parts if str(p["note"]).startswith("fir branch")]
    tiers = sorted({p["note"] for p in branches}, key=lambda n: int(n.split()[-1]))
    assert len(tiers) >= 5 and len({p["M"] for p in branches}) >= 3, "tiers of fronds, turned different ways"
    span = [max(max(p["hi"][0] - p["lo"][0], p["hi"][2] - p["lo"][2]) for p in branches if p["note"] == t)
            for t in tiers]
    assert span[0] > span[-1], "it narrows toward the top"
    # the stem shows between the tiers, and the colour is mostly dark green
    assert sum(p["note"] == "fir stem" for p in m.parts) >= len(tiers)
    assert sum(p["colour"] == lib2.DARK_GREEN for p in branches) > len(branches) / 2
    snowy = lib2.Model("snowy fir")
    lib2.conifer(snowy, 0, 1, 0, seed=3, snow=True)
    assert snowy.problems == [] and any(p["colour"] == lib2.WHITE for p in snowy.parts)


def test_rock_layers_stand_only_on_studs() -> None:
    m = lib2.Model("rock")
    lib2.plinth(m, 0, 0, 16, 16)
    out = lib2.rockwork(m, 1, 1, 1, 14, 14, layers=5, seed=11)
    assert m.problems == []
    assert max(out["H"].values()) >= 3
    greys = Counter(p["colour"] for p in m.parts if str(p["note"]).startswith("rock "))
    assert greys[lib2.DBG] > greys[lib2.LBG] > 0
    slopes = [p for p in m.parts if p["part"] in ("3040b", "3039", "4286", "3298", "3045")]
    assert len(slopes) > 20


def test_stream_water_is_tiles_a_plate_over_a_bed_shaded_by_depth() -> None:
    m = lib2.Model("stream")
    lib2.plinth(m, 0, 0, 16, 16)
    out = lib2.stream(m, 0, 1, 0, 16, 16, [(-1, 5.5), (8, 7.5), (17, 10.5)], width=2.2, seed=4)
    assert m.problems == []
    water = [p for p in m.parts if p["note"] == "water"]
    assert water and {p["colour"] for p in water} <= {lib2.TRANS_LIGHT_BLUE, lib2.TRANS_CLEAR}
    assert {round(p["lo"][1] / lib2.PLATE) for p in water} == {2}
    bed = Counter(p["colour"] for p in m.parts if p["note"] == "stream bed")
    assert bed[lib2.DARK_BLUE] and bed[lib2.BLUE]
    assert len(out["water"]) > 20


def test_waterfall_falls_toward_the_front() -> None:
    m = lib2.Model("fall")
    lib2.plinth(m, 0, 0, 16, 16)
    lib2.waterfall(m, 0, 1, 0, 16, 16, height=6, seed=2)
    assert m.problems == []
    lips = [p for p in m.parts if p["note"] == "fall lip"]
    assert len(lips) == 2 and all(p["M"] == lib2.rot_y(0) for p in lips)
    sheet = [p for p in m.parts if p["note"] == "fall sheet"]
    pool = [p for p in m.parts if p["note"] == "pool"]
    assert sheet and pool and min(p["lo"][2] for p in pool) > min(p["lo"][2] for p in sheet)
    # the sheet is tiles stood on end (taller than wide), in front of the studs-out column, not stacked bricks
    assert all(p["hi"][1] - p["lo"][1] > p["hi"][0] - p["lo"][0] for p in sheet)
    assert {p["colour"] for p in sheet} == {lib2.TRANS_LIGHT_BLUE, lib2.TRANS_CLEAR}


def test_timber_posts_and_beams_stand_proud_on_side_studs() -> None:
    m = lib2.Model("timber")
    lib2.plinth(m, 0, 0, 16, 6)
    lib2.timber_wall(m, 0, 1, 2, 16, units=3, bays=3, seed=3)
    assert m.problems == []
    face = 3 * lib2.STUD
    for p in m.parts:
        if p["note"] in ("post", "sill beam", "head beam", "rail"):
            assert p["lo"][2] == face and p["hi"][2] == face + 8, p
    posts = [p for p in m.parts if p["note"] == "post"]
    assert all(p["hi"][1] - p["lo"][1] > p["hi"][0] - p["lo"][0] for p in posts), "posts stand on end"
    assert any(p["part"] == "60607" for p in m.parts), "the latticed panes are in the frame"
    plinth = Counter(p["part"] for p in m.parts if p["note"] == "masonry")
    assert plinth["98283"] or plinth["15533"]


def test_base_is_framed_and_planted() -> None:
    m = lib2.Model("base")
    out = lib2.landscaped_base(m, 0, 0, 0, 16, 12, seed=5)
    assert m.problems == []
    cells = out["cells"]
    assert (0, 0) not in cells and (15, 11) not in cells and len(cells) < 16 * 12, "two corners are cut in steps"
    frame = [p for p in m.parts if p["note"] == "base frame top"]

    def area(parts):
        return sum(round((p["hi"][0] - p["lo"][0]) / lib2.STUD) * round((p["hi"][2] - p["lo"][2]) / lib2.STUD)
                   for p in parts)
    notes = Counter(p["note"] for p in m.parts)
    pond = [p for p in m.parts if p["note"] in ("pond", "lily pad")]
    outline = {c for c in cells if any((c[0] + a, c[1] + b) not in cells for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    assert area(frame) + area(pond) >= len(outline), "the frame's trim follows the outline"
    heights = {p["hi"][1] for p in frame}
    assert len(heights) == 2, "the frame drops to the pond's level"
    assert out["terrace"] and area(pond) > 3 and notes["shore stone"] > 2 and notes["bank edge"] > 2
    assert {p["colour"] for p in m.parts if p["note"] == "pond bed"} == {lib2.DARK_BLUE}, "the water reads deep"
    assert notes["path"] + notes["path stone"] > 5 and notes["flowers"] > 0


def test_props_yard_has_each_prop() -> None:
    m = lib2.Model("props")
    lib2.plinth(m, 0, 0, 16, 8)
    lib2.props_yard(m, 2, 1, 0, seed=2)
    assert m.problems == []
    parts = Counter(p["part"] for p in m.parts)
    for part in ("30055", "4740", "3062b", "30367b", "2489"):
        assert parts[part], part
    notes = Counter(p["note"] for p in m.parts)
    assert notes["barrel hoop"] == 4 and notes["barrel staves"] == 2, "two short banded casks beside the barrel"
    assert notes["crate slats"] == 4, "one slatted crate, nothing stacked"
    hoops = [p for p in m.parts if p["note"] == "barrel hoop"]
    staves = [p for p in m.parts if p["note"] == "barrel staves"]
    assert {p["colour"] for p in hoops}.isdisjoint({p["colour"] for p in staves}), "hoops show against the staves"


def test_a_window_group_keeps_its_set_offsets() -> None:
    m = lib2.Model("window")
    idx = lib2.place_group(m, lib2.WINDOW_1x4x3, 3, 2, 1)
    frame, pane = (m.parts[i] for i in idx)
    # the pane sits where 21325 puts it in the frame: 32 LDU from its middle, 4 down, 4 in
    assert abs(round(pane["origin"][0] - frame["origin"][0])) == 32
    assert round(pane["origin"][1] - frame["origin"][1]) == -4
    # never a mirrored part: the app's joints do not read one as seated (the audit found the set's second pane
    # held by nothing)
    for i in idx:
        M = m.parts[i]["M"]
        det = (M[0][0] * (M[1][1] * M[2][2] - M[1][2] * M[2][1]) - M[0][1] * (M[1][0] * M[2][2] - M[1][2] * M[2][0])
               + M[0][2] * (M[1][0] * M[2][1] - M[1][1] * M[2][0]))
        assert det == 1
