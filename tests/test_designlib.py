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


def test_a_part_that_reads_as_something_else_is_said() -> None:
    # grass stems were judged fronds, dots and fiddleheads on three builds: a fourth build that reaches for one hears
    m = lib2.Model("grass")
    m.add("15279", lib2.GREEN, 0, 0, 0, note="verge")
    assert [p for p in m.problems if "reads badly" in p and "32607" in p]
    tuft = lib2.Model("tuft")
    tuft.add("32607", lib2.GREEN, 0, 0, 0)
    assert tuft.problems == []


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


# techlib2: the closed ridge, the gable built sideways under bargeboards, the branching tree


def _clashes(m: lib2.Model, by_design=({"3937", "3938"}, {"3937", "30136"}, {"60594", "60607"})) -> list:
    """Pairs of parts whose lattice bodies, as oriented boxes, run into each other by more than 1 LDU (a hinge's
    halves, a hinge base under its limb or under its half's panel, and a pane in its frame sit in each other by
    design). The panel by its note, not its plates' lengths: the woven panel's split picks them (pre261's split
    fallback chose 2 x 3s where the list named the 2 x 8, 2 x 10 and 2 x 12 it had picked before)."""
    obs = [lib2._obb_of(p["part"], p["M"], p["origin"]) for p in m.parts]
    out = []
    for i in range(len(obs)):
        for j in range(i + 1, len(obs)):
            if any(abs(obs[i][0][k] - obs[j][0][k]) > sum(obs[i][2]) + sum(obs[j][2]) for k in range(3)):
                continue
            a, b = m.parts[i], m.parts[j]
            if {a["part"], b["part"]} in by_design:
                continue
            if {a["part"], b["part"]} & {"3937"} and (a["note"].endswith(" panel") or b["note"].endswith(" panel")):
                continue
            if lib2._obb_hit(obs[i], obs[j]):
                out.append((m.parts[i]["part"], m.parts[i]["note"], m.parts[j]["part"], m.parts[j]["note"]))
    return out


@pytest.mark.parametrize("style", ["slate", "thatch", "pantile"])
@pytest.mark.parametrize("depth", [7, 9, 12, 13])
def test_closed_ridge_meets_flush_under_a_cap(style: str, depth: int) -> None:
    m = lib2.Model("ridge")
    out = lib2.hinged_roof(m, 0, 10, 0, 11, depth, style, seed=1, closed=True)
    assert m.problems == []
    assert 33 <= out["pitch"] <= 45.5, out
    # the front half's end stands at most 6 LDU off the back half's top line (the ridge closes, no step)
    assert -1.5 <= out["step"] <= 6.0, out
    # the back half's top course in the ridge colour; the front's top row the cap, in the style's darker cap
    # colour, two plates up so it stands a plate over every course
    st = lib2.ROOF_STYLES[style]
    caps = [p for p in m.parts if p["note"] == f"{style} cap"]
    tops = [p for p in m.parts if p["note"] == f"{style} top"]
    assert caps and {p["colour"] for p in caps} == {st["cap_colour"]}
    assert tops and {p["colour"] for p in tops} == {st["ridge_colour"]}
    assert {round(p["M"][2][1], 3) > 0 for p in caps + tops} == {True, False}, "a cap course on each half"
    lean = round(caps[0]["M"][2][1], 3)
    raised = [p for p in m.parts if p["note"] == f"{style} ridge course" and round(p["M"][2][1], 3) == lean]
    assert raised and {p["colour"] for p in raised} == {st["cap_colour"]}, "the cap stands on two plates"
    # and the open lap is gone: nothing runs into anything
    assert _clashes(m) == []


@pytest.mark.parametrize("style", ["slate", "thatch", "pantile"])
def test_snot_gable_faces_out_under_bargeboards(style: str) -> None:
    # in dark brown, whose 2-wide plates stop at 2 x 6: a depth-13 gable's 2 x 10 board stands on a plate of
    # another dark colour, its tiles dark brown (round 3 dropped both boards without a word)
    m = lib2.Model("gable")
    out = lib2.hinged_roof(m, 0, 10, 0, 11, 13, style, seed=2, closed=True, boards=lib2.DARK_BROWN,
                           gable="snot")
    assert m.problems == []
    tiles = [p for p in m.parts if p["note"] == "bargeboard" and p["part"] in lib2.TILE1.values()]
    assert tiles and {p["colour"] for p in tiles} == {lib2.DARK_BROWN}
    left, right = out["gables"]
    for g, face in ((left, "-x"), (right, "+x")):
        assert g["columns"] >= 8 and len(g["cells"]) >= 20
        # a board each side, its top edge 1-4 LDU under the roof
        assert {b[0] for b in g["boards"]} == {"front", "back"}, g["boards"]
        assert all(1.0 <= b[2] <= 4.0 for b in g["boards"]), g["boards"]
    # the columns' side studs and the face's tiles look out of the gables (studs sideways, never up)
    cols = [p for p in m.parts if p["note"] == "gable column" and p["part"] == "32952"]
    assert {lib2.apply(p["M"], (0, 0, 1))[0] for p in cols} == {-1, 1}
    face = [p for p in m.parts if p["note"] in ("gable plaster", "gable post")]
    assert face and all(abs(p["M"][1][1]) < 1e-6 for p in face)
    assert {p["colour"] for p in face} == {lib2.WHITE, lib2.DARK_BROWN}, "plaster and two posts"
    # the boards lie in the gable's plane (their studs out along x), turned to the roof's pitch (said to 0.1)
    boards = [p for p in m.parts if p["note"] == "bargeboard"]
    s = math.sin(math.radians(out["pitch"]))
    assert boards and all(abs(abs(p["M"][0][1]) - 1) < 1e-9 for p in boards)
    assert all(abs(abs(p["M"][1][0]) - s) < 2e-3 for p in boards), {round(p["M"][1][0], 4) for p in boards}
    # the verge: every course ends in a trim stud of the boards' colour
    assert sum(p["note"] == f"{style} verge" for p in m.parts) >= 2 * 2 * 8
    assert _clashes(m) == []


@pytest.mark.parametrize("size,limbs", [("orchard", 4), ("big", 5), ("young", 4)])
def test_branching_tree_forks_into_leaning_limbs(size: str, limbs: int) -> None:
    m = lib2.Model(size)
    out = lib2.branching_tree(m, 6, 1, 6, size, fruit="apple", seed=5)
    assert m.problems == []
    assert out["limbs"] == limbs, out
    # each limb on a tilting hinge, its log bricks leaning out: off upright, a different lean or way each
    logs = [p for p in m.parts if p["note"] == "limb"]
    assert len(logs) >= limbs and all(p["part"] == "30136" for p in logs)
    # a limb's lean: its upright axis's angle off vertical, and the way it leans (the axis's x and z)
    axes = {(round(p["M"][0][1], 2), round(p["M"][2][1], 2)) for p in logs}
    leans = {round(math.degrees(math.acos(max(-1.0, min(1.0, p["M"][1][1]))))) for p in logs}
    assert len(axes) >= limbs - 1, axes
    assert all(8 <= a <= 55 for a in leans), leans
    assert sum(p["part"] == "3937" for p in m.parts) == limbs
    # leaf clusters at the limbs' ends, at different heights, with apples tucked on their studs
    leaves = [p for p in m.parts if p["part"] in ("2417", "2423")]
    assert len(leaves) >= 2 * limbs
    assert len({round(p["lo"][1] / lib2.PLATE) for p in leaves}) >= 4
    if size != "young":                 # a young tree's 4 x 3 hub leaves carry no fruit
        assert any(p["part"] == "6141" and p["colour"] in (lib2.RED, lib2.DARK_RED) for p in m.parts)
    assert _clashes(m) == []
    # the same tree twice; a wall on one side takes that side's limb
    again = lib2.Model("again")
    lib2.branching_tree(again, 6, 1, 6, size, fruit="apple", seed=5)
    assert again.ldr_lines() == m.ldr_lines()
    walled = lib2.Model("walled")
    assert lib2.branching_tree(walled, 6, 1, 6, size, seed=5, away=(2,))["limbs"] == limbs - 1
    # a leaf mix with a colour one leaf is never made in (olive: 4 x 3s yes, 6 x 5s no) lays each in its own
    olive = lib2.Model("olive")
    lib2.branching_tree(olive, 6, 1, 6, size, seed=5, leaves=((lib2.GREEN, 1), (lib2.OLIVE_GREEN, 3)))
    assert olive.problems == [], olive.problems[:3]


def _box_gap(a: dict, b: dict) -> float:
    return max(max(a["lo"][i] - b["hi"][i], b["lo"][i] - a["hi"][i]) for i in range(3))


@pytest.mark.parametrize("depth", [9, 10, 12, 13])
def test_beam_roof_halves_meet_a_ridge_beam_under_bargeboards(depth: int) -> None:
    # 21325's roof (ideas4): two halves stop short of the apex under a level beam on the gables' posts, a ridge
    # board hung between them, and on each verge a brick-and-tile bargeboard on the half's own edge studs
    m = lib2.Model("beam")
    out = lib2.beam_roof(m, 0, 10, 0, 10, depth, "slate", seed=3)
    assert m.problems == [], m.problems[:3]
    back, front = out["pitch"]
    assert 35 <= back <= 62 and 35 <= front <= 62, out
    kb, first, rows = out["beam"]
    assert rows == (3 if depth % 2 else 4)
    # the beam level (its parts square to the grid) over the apex, its cap the slate's dark grey, a row the
    # roof's length: 45-degree slopes back to back over four rows, cheese slopes and tiles over three
    beam = [p for p in m.parts if p["note"] == "ridge beam"]
    cap = [p for p in m.parts if p["note"] == "ridge cap"]
    assert beam and all(abs(p["M"][1][1] - 1) < 1e-9 for p in beam + cap)
    assert {p["part"] for p in cap} == ({"3040b"} if rows == 4 else {"54200", "3023b", "3024", "3460", "3666",
                                                                         "4477", "3710", "3623", "3069b",
                                                                         "3070b", "2431", "6636", "4162",
                                                                         "63864"} & {p["part"] for p in cap})
    # over three rows the ridge stops at the bargeboards: the cap over the verges' columns in the boards' colour,
    # the slate's dark grey between them; no finial unless asked for
    ends = [p for p in cap if round(p["lo"][0] / lib2.STUD) in (-1, 10)]
    if rows == 3:
        assert ends and {p["colour"] for p in ends} == {lib2.DARK_BROWN}
    assert {p["colour"] for p in cap if p not in ends or rows == 4} == {lib2.DBG}
    assert not [p for p in m.parts if p["note"] == "ridge finial"]
    # with finials, a short one (a round brick under a cone) on each end of the ridge, over the apex
    fin = lib2.Model("finials")
    lib2.beam_roof(fin, 0, 10, 0, 10, depth, "slate", seed=3, finials=True)
    assert fin.problems == []
    cones = [p for p in fin.parts if p["note"] == "ridge finial" and p["part"] == "4589"]
    assert {round(p["lo"][0] / lib2.STUD) for p in cones} == {-1, 10}
    mid = (first + rows / 2) * lib2.STUD
    assert all(abs((p["lo"][2] + p["hi"][2]) / 2 - mid) < 0.5 for p in cones)
    # the gables' middle rows built up to the beam's underside: posts under it at both ends
    posts = [p for p in m.parts if p["note"] == "gable column" and abs(p["hi"][1] - kb * lib2.PLATE) < 0.5]
    assert {round(p["lo"][0] / lib2.STUD) for p in posts} == {0, 9}
    # the ridge board between the halves, within 2 LDU of each, box to box (the audit's cap that joins them)
    board = [p for p in m.parts if p["note"] == "ridge board"]
    panels = [p for p in m.parts if p["note"] == "slate panel"]
    assert board and panels
    for lean in (True, False):
        half = [p for p in panels if (p["M"][2][1] > 0) == lean]
        assert min(_box_gap(b, p) for b in board for p in half) <= 2.0
    # the bargeboards: 21325's brick and tiles (board_rise 3) on both verges of both halves, one colour, tilted
    # with their half
    boards = [p for p in m.parts if p["note"] == "bargeboard"]
    assert {p["colour"] for p in boards} == {lib2.DARK_BROWN}
    assert {round(p["lo"][0] / lib2.STUD) for p in boards} == {-1, 10}
    assert {p["M"][2][1] > 0 for p in boards} == {True, False}
    kinds = {p["part"] for p in boards}
    assert kinds & set(lib2.BRICK1.values()) and kinds & set(lib2.TILE1.values())
    assert _clashes(m) == []
    again = lib2.Model("again")
    lib2.beam_roof(again, 0, 10, 0, 10, depth, "slate", seed=3)
    assert again.ldr_lines() == m.ldr_lines()
    # a thin board (board_rise 1: a plate under the tiles), and a verge two studs out at the high end, which hangs a
    # brick under its panel; the low end, one stud out, hangs nothing
    thin = lib2.Model("thin")
    lib2.beam_roof(thin, 0, 10, 0, 10, depth, "slate", seed=3, board_rise=1, gable_overhang=(1, 2))
    assert thin.problems == []
    kinds = {p["part"] for p in thin.parts if p["note"] == "bargeboard"}
    assert kinds & set(lib2.PLATE1.values()) and kinds & set(lib2.TILE1.values())
    hung = [p for p in thin.parts if p["note"] == "bargeboard" and p["part"] in lib2.BRICK1.values()]
    assert hung and {round(p["lo"][0] / lib2.STUD) for p in hung} == {11}
    assert _clashes(thin) == []


@pytest.mark.parametrize("size", ["apple", "apple_small", "young_dense"])
def test_apple_crowns_are_clouded_with_small_leaves_and_hung_apples(size: str) -> None:
    # 21325's apple tree: a cloud of 1 x 1 leaves (three-leaf and five-petal plates) on every twig end, apples
    # through it; ideas4's sizes put a leaf plate on each free stud of each leaf and hang apples on the leaves
    m = lib2.Model(size)
    out = lib2.branching_tree(m, 6, 1, 6, size, fruit="apple", seed=5)
    assert m.problems == [], m.problems[:3]
    assert out["limbs"] == 4
    leaves = [p for p in m.parts if p["part"] in ("2417", "2423")]
    tufts = [p for p in m.parts if p["note"].endswith(" tuft")]
    # every stud a leaf leaves bare carries a small leaf too (fill_studs): no flat leaf shows its studs
    assert len(tufts) >= (2.2 if size == "young_dense" else 3.5) * len(leaves), (len(tufts), len(leaves))
    assert {"32607", "24866"} <= {p["part"] for p in tufts} <= {"32607", "24866", "6141"}
    hung = [p for p in m.parts if p["note"].endswith(" fruit") and p["colour"] in (lib2.RED, lib2.DARK_RED)]
    assert len(hung) >= out["limbs"]
    if size != "young_dense":
        assert [p["part"] for p in m.parts if p["note"] == "trunk"][0] == "3941", "a round trunk"
    assert any(p["note"] == "fork sprout" for p in m.parts)
    assert _clashes(m) == []


@pytest.mark.parametrize("seed", [4, 7, 11])
def test_edge_course_steps_the_ground_down_a_plate_at_a_time(seed: int) -> None:
    # 21325's and 21318's base edges (ideas4): the grass reaches the edge in places and stops a stud short over an
    # earth step a plate down in others; the corners a plate lower again and rounded; every top flush in tiles
    m = lib2.Model("edge")
    rng = random.Random(seed)
    w, d = 24, 16
    cells = {(i, k) for i in range(w) for k in range(d)}
    lib2.woven(m, cells, 0, lib2.DARK_TAN, rng, note="base earth")
    ledge, kerb = lib2.edge_rings(cells)
    assert len(ledge) == 2 * (w + d) - 4 and len(kerb) == 2 * (w - 2 + d - 2) - 4
    out = lib2.edge_course(m, cells, ledge, kerb, 2, rng)
    lib2.fill(m, cells - ledge - kerb, 2, lib2.DARK_TAN, rng, "brick", note="base fill")
    assert out["top"] == 5
    assert m.problems == [] and m.floating() == []
    depth = out["depth"]
    assert set(depth) == ledge and set(depth.values()) == {0, 1}
    # the grass reaches the edge over some of the ring, in patches, never beside a corner
    reach = {c for c in ledge if depth[c] == 0}
    assert 0.2 * len(ledge) <= len(reach) <= 0.7 * len(ledge)
    corners = {(0, 0), (w - 1, 0), (0, d - 1), (w - 1, d - 1)}
    assert all(depth[c] == 1 for c in ledge if any(abs(c[0] - k[0]) + abs(c[1] - k[1]) <= 1 for k in corners))
    edge = [p for p in m.parts if p["note"].startswith("edge")]
    # flush tops in tiles, no slope: the grass at the ground's level (5 plates up), the step's earth a plate under
    # it (4), the corners' rounds a plate lower again (3)
    allowed = set(lib2.BRICK1.values()) | set(lib2.PLATE1.values()) | set(lib2.TILE1.values()) | {"98138"}
    assert {p["part"] for p in edge} <= allowed
    # in long pieces along each straight stretch, not a patchwork of 1 x 1s (i14: "a thick stack of short tan
    # plates... fewer, longer plates")
    tiles = [p for p in edge if p["note"] in ("edge grass", "edge earth") and p["part"] != "98138"]
    assert sum(max(p["hi"][0] - p["lo"][0], p["hi"][2] - p["lo"][2]) for p in tiles) / len(tiles) >= 2.5 * lib2.STUD
    tops = {}
    for p in edge:
        if p["note"] in ("edge grass", "edge earth"):
            for i in range(round((p["hi"][0] - p["lo"][0]) / lib2.STUD)):
                for k in range(round((p["hi"][2] - p["lo"][2]) / lib2.STUD)):
                    c = (round(p["lo"][0] / lib2.STUD) + i, round(p["lo"][2] / lib2.STUD) + k)
                    assert c not in tops, c
                    tops[c] = (round(p["lo"][1] / lib2.PLATE), p["part"], p["colour"])
    assert set(tops) == ledge | kerb, "every ring cell covered once"
    for c in kerb | reach:
        assert tops[c][0] == 5 and tops[c][2] == lib2.OLIVE_GREEN, c
    for c in ledge - reach - corners:
        assert tops[c][0] == 4 and tops[c][2] == lib2.DARK_TAN, c
    for c in corners:
        assert tops[c] == (3, "98138", lib2.DARK_TAN)
    bank = [p for p in edge if p["note"] == "edge bank"]
    assert sum(p["colour"] == lib2.DARK_TAN for p in bank) >= 0.75 * len(bank)
    assert _clashes(m) == []


@pytest.mark.parametrize("depth", [9, 10, 13])
def test_slope_gable_fills_the_triangle_up_to_the_roof_in_slopes(depth: int) -> None:
    # 21325's gable infill, studs up (ideas4): courses of bricks as wide as the roof over them allows, each end a
    # 33 or 45-degree slope running down and out under the roof, the middle rows the ridge beam's posts
    m = lib2.Model("slope gable")
    out = lib2.beam_roof(m, 0, 10, 0, 10, depth, "slate", seed=3, gable="slope")
    assert m.problems == [], m.problems[:3]
    kb = out["beam"][0]
    for g in out["gables"]:
        assert g["courses"] >= 4 and g["slopes"] >= 2
        assert g["cells"] == set(range(1, depth - 1)), g["cells"]       # every row between the eave walls
    slopes = [p for p in m.parts if p["note"] == "gable slope"]
    assert {p["part"] for p in slopes} <= {"3040b", "4286", "60481"} and {p["colour"] for p in slopes} == {lib2.WHITE}
    # both gable walls, studs up (no SNOT here), the posts reaching the beam's underside
    face = [p for p in m.parts if p["note"] in ("gable plaster", "gable post", "gable slope")]
    assert {round(p["lo"][0] / lib2.STUD) for p in face} == {0, 9}
    assert all(abs(p["M"][1][1] - 1) < 1e-9 for p in face)
    assert {p["colour"] for p in face if p["note"] == "gable post"} == {lib2.DARK_BROWN}
    tops = [p for p in m.parts if p["note"] in ("gable column", "gable plaster", "gable post")
            and abs(p["hi"][1] - kb * lib2.PLATE) < 0.5]
    assert {round(p["lo"][0] / lib2.STUD) for p in tops} == {0, 9}
    # nothing runs into anything but a slope's box under the roof (a slope's lattice box is its whole brick; the
    # audit judges its sloped shape, and passed these)
    assert [c for c in _clashes(m) if "gable slope" not in (c[1], c[3])] == []


def test_tile_roof_lays_flat_tiles_in_a_running_bond() -> None:
    # ideas4: the 'tile' style dresses each course in flat 1 x 2 tiles, every second course starting with a 1 x 1
    # (a running bond), mostly dark grey: one smooth plane, no stepped slates
    m = lib2.Model("tile roof")
    lib2.beam_roof(m, 0, 10, 0, 12, 11, "tile", seed=3, gable="slope")
    assert m.problems == [], m.problems[:3]
    courses = {}
    for p in m.parts:
        if p["note"].startswith("tile ") and p["note"].split()[1].isdigit():
            courses.setdefault(p["note"], []).append(p)
    assert len(courses) >= 4
    assert {p["part"] for ps in courses.values() for p in ps} == {"3069b", "3070b"}
    assert not [p for p in m.parts if p["part"] == "85984"]
    tones = [p["colour"] for ps in courses.values() for p in ps]
    assert tones.count(lib2.DBG) >= 0.6 * len(tones) and set(tones) <= {lib2.DBG, lib2.LBG, lib2.SAND_GREEN}
    # a running bond: the odd courses start with a 1 x 1, the even ones with a 1 x 2
    for note, ps in courses.items():
        k = int(note.split()[1])
        for lean in (True, False):
            half = sorted((p for p in ps if (p["M"][2][1] > 0) == lean), key=lambda p: p["lo"][0])
            if half:
                assert half[0]["part"] == ("3070b" if k % 2 else "3069b"), (note, lean)
    assert [c for c in _clashes(m) if "gable slope" not in (c[1], c[3])] == []


@pytest.mark.parametrize("depth", [9, 10])
def test_steep_gable_ends_its_courses_in_65_degree_slopes(depth: int) -> None:
    # under a 58.9-degree beam roof (21325's store pitch) the gable's infill ends in 65-degree 2 x 1 x 2 slopes
    # (60481, as 21325's own), each filling two courses at its end, where 45-degree ends a course apart stepped
    m = lib2.Model("steep gable")
    out = lib2.beam_roof(m, 0, 10, 0, 12, depth, "tile", seed=3, gable="slope")
    assert m.problems == [], m.problems[:3]
    assert out["pitch"][0] > 55
    steep = [p for p in m.parts if p["note"] == "gable slope" and p["part"] == "60481"]
    assert len(steep) >= 4 and {round(p["lo"][0] / lib2.STUD) for p in steep} == {0, 11}
    # nothing else stands in a 65-degree slope's two cells over its first course (the course it fills)
    for s in steep:
        over = [p for p in m.parts if p is not s and p["note"].startswith("gable")
                and abs(p["lo"][0] - s["lo"][0]) < 1 and p["lo"][1] >= s["lo"][1] + 23 and p["lo"][1] < s["hi"][1] - 1
                and p["lo"][2] < s["hi"][2] - 1 and p["hi"][2] > s["lo"][2] + 1]
        assert over == [], over[:2]
    # a shallow roof keeps its 45-degree and 33-degree ends
    flat = lib2.Model("shallow gable")
    lib2.beam_roof(flat, 0, 10, 0, 12, 13, "tile", seed=3, gable="slope")
    assert not [p for p in flat.parts if p["part"] == "60481"]
    assert [c for c in _clashes(m) if "gable slope" not in (c[1], c[3])] == []
