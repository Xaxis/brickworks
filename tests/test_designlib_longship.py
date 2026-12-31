"""The longship's hull as one sweep (tools/designlib/longship.py; viking1).

The lifeboat taught that a hull of stacked plates reads blocky, its sheer a staircase of plate ends, and the lorry
lost because its nose read as separate parts. These hold the hull to its answers: the lines on its sides are wedge
plates' slanted edges in one rising sweep, never a step; the strakes lap outward a plate a strake, as clinker does;
the stem stands ahead of every strake's end, so the bow reads as one line in profile; every part is held, the
angled joints by links whose studs sit inside a seat's tolerance; and the wedge outlines are the library's own in
lib2's frame (read as LDraw's, every wedge came out its mirror twin and the lines a saw's teeth). The physical proof
is src/dev/roof_audit.gd --gate (bench/results/viking1-2026-12-29/FINDINGS.txt).
"""

from __future__ import annotations

import math
from fractions import Fraction
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import crewfigs  # noqa: E402
import figprint  # noqa: E402
import lib2  # noqa: E402
import longship as ls  # noqa: E402
import signalbox  # noqa: E402

LDRAW = ROOT / "vendor" / "ldraw"
_MODULE = {}


def _module():
    if not _MODULE:
        _MODULE["m"], _MODULE["info"] = ls.module()
    return _MODULE["m"], _MODULE["info"]


def _bare():
    """The hull end as built, before it is turned to face the Hero: bow toward +x, starboard +z."""
    if "bare" not in _MODULE:
        m = lib2.Model("t")
        _MODULE["bare"] = (m, ls.hull_end(m, 0.0, random.Random(7)))
    return _MODULE["bare"]


def _whole():
    """The module as built (hull end, keel and stem) before it is turned to face the Hero."""
    if "whole" not in _MODULE:
        m = lib2.Model("t")
        rng = random.Random(7)
        info = ls.hull_end(m, 0.0, rng)
        end = ls.keel_end(info["stem_x"])
        k = ls.keel(m, 0, end, rng)
        info["stem"] = ls.stem(m, end, rng, avoid=k["keel_joints"])
        _MODULE["whole"] = (m, info)
    return _MODULE["whole"]


def _box(p):
    return lib2.box_of(p["part"], p["M"], p["origin"])


def _corners(p):
    """A part's true corners in the world: its body's, or for a wedge its outline's at its foot and top, each
    pulled 1 LDU up or down into the part (a corner on a course's line belongs to the course the part is in)."""
    x0, y0, z0, x1, y1, z1 = lib2.body(p["part"])
    if p["part"] in ls.WEDGES:
        local = [(x * lib2.STUD, y, z * lib2.STUD) for x, z in ls.WEDGES[p["part"]] for y in (y0, y1)]
    else:
        local = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    ym = (y0 + y1) / 2
    local = [(x, y + (1 if y < ym else -1), z) for x, y, z in local]
    return [tuple(a + b for a, b in zip(lib2.apply(p["M"], q), p["origin"])) for q in local]


def _top_outline(part: str) -> list:
    """The convex hull of a part's top-face vertices (LDraw y 0), studs, in LDraw's own (x, z), studs skipped."""
    pts = []

    def find(name):
        for d in (LDRAW / "parts", LDRAW / "p", LDRAW):
            f = d / name.replace("\\", "/").lower()
            if f.exists():
                return f
        return None

    def walk(name, M, o, depth):
        f = find(name)
        if f is None or depth > 12:
            return
        for line in f.read_text(errors="replace").splitlines():
            t = line.split()
            if t and t[0] == "1" and len(t) >= 15 and "stud" not in " ".join(t[14:]).lower():
                x, y, z = map(float, t[2:5])
                a = list(map(float, t[5:14]))
                R = ((a[0], a[1], a[2]), (a[3], a[4], a[5]), (a[6], a[7], a[8]))
                no = tuple(o[i] + sum(M[i][k] * (x, y, z)[k] for k in range(3)) for i in range(3))
                NM = tuple(tuple(sum(M[i][k] * R[k][j] for k in range(3)) for j in range(3)) for i in range(3))
                walk(" ".join(t[14:]), NM, no, depth + 1)
            elif t and t[0] in ("3", "4"):
                n = int(t[0])
                for i in range(n):
                    p = tuple(map(float, t[2 + 3 * i: 5 + 3 * i]))
                    pts.append(tuple(o[r] + sum(M[r][k] * p[k] for k in range(3)) for r in range(3)))
    walk(part + ".dat", ((1, 0, 0), (0, 1, 0), (0, 0, 1)), (0, 0, 0), 0)
    top = sorted({(round(p[0] / 20, 3), round(p[2] / 20, 3)) for p in pts if abs(p[1]) < 0.01})
    return top


def test_the_wedge_outlines_are_the_librarys_turned_into_lib2s_frame() -> None:
    for part, outline in ls.WEDGES.items():
        lib = _top_outline(part)
        assert lib, part
        turned = [(x, -z) for x, z in lib]          # lib2's z is LDraw's turned round
        for v in outline:
            assert min(math.dist(v, h) for h in turned) < 0.1, (part, v, turned)
        # and not its mirror twin: the slanted edge's narrow end sits where the library has it
        assert any(min(math.dist(v, h) for h in lib) > 0.5 for v in outline), (part, "mirrored")


def test_the_bow_lines_are_one_rising_sweep_of_wedge_slopes() -> None:
    # the final bow is v9's grid (the lead, after v13's planks read as a ramp)
    ends = ls._layer_ends(ls.BOW_REACH, ls.BOW_DEG)
    # each line with the layer it is the edge of: lap k is layer k's foot, the sheer the top layer's top
    lines = [(ls.BOW["sheer"], ends[-1])] + [(lap, ends[k + 1]) for k, lap in enumerate(ls.BOW["laps"])]
    allowed = {Fraction(0), Fraction(1, 4), Fraction(1, 3), Fraction(1, 2)}
    runs = 0
    for line, end in lines:
        # the line as laid: flat past its last point to where its layer ends at the stem
        line = line + [(end, line[-1][1])] if line[-1][0] < end else line
        slopes = [Fraction(b[1] - a[1], b[0] - a[0]) for a, b in zip(line, line[1:])]
        assert set(slopes) <= allowed, (line, slopes)
        # it only ever steepens: one curve, no hump or dip; a lap may land flat on the stem in its last stud (the
        # top strake's: its rows forward of the layer behind are held only through wedges reaching back over it)
        landing = 1 if line[-1][0] - line[-2][0] == 1 and slopes[-1] == 0 else 0
        body = slopes[:len(slopes) - landing]
        assert body == sorted(body), line
        assert landing == 0 or line is not lines[0][0], line      # the sheer itself never flattens
        runs += sum(1 for s in slopes if s)
    sheer = ls.BOW["sheer"]
    assert sheer[-1][1] - sheer[0][1] >= 5             # the sheer rises 100 LDU over the bow panel
    # each sloped run is one wedge's slanted edge, on both bows, and the lines are clear of each other
    _, info = _module()
    bows = [p for p in info["panels"] if p["deg"] == ls.BOW_DEG]
    assert len(bows) == 2 and all(p["wedges"] == runs for p in bows), [p["wedges"] for p in bows]


def test_amidships_each_strake_is_long_tiles() -> None:
    # v9's short planks in running bond read as a brick wall: amidships every strake's face is 1 x 8s, or a 1 x 6
    # where an even strake's scarf takes its last stud
    m, _ = _bare()
    mid = [p for p in m.parts if p["note"].startswith("strake ") and p["note"].endswith(" face")
           and _box(p)[1][0] <= (ls.MID + 1) * lib2.STUD + 0.5 and _box(p)[1][2] > 0]
    assert sorted({int(p["note"].split()[1]) for p in mid}) == [1, 2, 3, 4]
    assert all(p["part"] in ("4162", "6636") for p in mid), sorted({p["part"] for p in mid})
    assert sum(1 for p in mid if p["part"] == "4162") >= 3


def test_every_part_is_held_no_line_is_left_uncrossed_and_the_bow_end_is_long() -> None:
    m, info = _module()
    assert not info["problems"], info["problems"][:5]
    # check_design's seam: across every joint of the panels and up the stem, something crosses every line
    assert not signalbox.seams(m), signalbox.seams(m)[:4]
    # each joint's link: its end studs off the bricks' by under the 1 LDU a seat allows
    assert len(info["links"]) == 6 and all(abs(d) / 2 < 1.0 for d in info["links"]), info["links"]
    # at least 16 studs of the hull end in the bow: from the midbody's end to the stem
    assert info["stem_x"] / lib2.STUD - ls.MID >= 16, info["stem_x"]
    # the turns: two a side, of 6 studs, a third of the bow's 16.26 degrees each, then the bow
    assert sorted({p["deg"] for p in info["panels"]}) == [0, 5.42, 10.84, ls.BOW_DEG]
    assert [length for _, length in ls.TURNS] == [6, 6]


def test_the_strakes_lap_outward_a_plate_each() -> None:
    m, _ = _bare()
    outer = {}
    for p in m.parts:
        note = p["note"]
        if note.startswith("strake ") and note.endswith(" face"):
            lo, hi = _box(p)
            if hi[0] <= (ls.MID + 1) * lib2.STUD + 0.5 and lo[2] > 0:        # the midbody, starboard
                s = int(note.split()[1])
                outer.setdefault(s, set()).add(round(hi[2], 1))
    assert sorted(outer) == [1, 2, 3, 4], outer
    faces = [outer[s] for s in sorted(outer)]
    assert all(len(f) == 1 for f in faces), faces
    z = [next(iter(f)) for f in faces]
    assert all(abs((b - a) - lib2.PLATE) < 0.5 for a, b in zip(z, z[1:])), z


def test_the_cutwater_is_one_curve_ahead_of_every_strake_end() -> None:
    segs = ls.cutwater()
    # from the ground, end to end, each segment a stud ahead of the one under it: one rake, never a step back
    assert segs[0][0] == 0 and len(segs) >= 2 and segs[-1][1] >= 200       # up past the sheer's end at the stem
    assert all(b[0] == a[1] and b[2] - a[2] == lib2.STUD for a, b in zip(segs, segs[1:])), segs
    # a curved slope's head (24 proud of its base) meets the next one's foot (a stud on, 4 proud): no step
    lo, hi = ls.CURVED_PROUD
    assert abs(hi - (lib2.STUD + lo)) < 0.5
    # each rests on two side studs or more: in step with the stem's 40 LDU courses, 4 rows long or more
    assert all(y0 % 40 == 0 and y1 % 40 == 0 and (y1 - y0) / lib2.STUD >= 4 for y0, y1, _, _ in segs), segs
    # and as built: each curved slope stands on the stem's face, thick end up, two of the face's side studs in it
    m, info = _whole()
    cut = [p for p in m.parts if p["note"] == "stem cutwater"]
    studs = [p for p in m.parts if p["note"] == "stem cutwater stud"]
    assert len(cut) == len(segs)
    for (y0, y1, base, part), p in zip(segs, cut):
        a, b = _box(p)
        assert p["part"] == part and abs(a[0] - base) < 0.5 and abs(b[0] - base - hi) < 0.5, (a, b, base)
        assert abs(a[1] - y0) < 0.5 and abs(b[1] - y1) < 0.5, (a, b, y0, y1)
        held = [q for q in studs if abs(_box(q)[1][0] - base) < 0.5 and y0 < _box(q)[1][1] - 10 < y1]
        assert len(held) >= 2, (y0, y1, len(held))
    # every strake's true corners stand behind the cutwater's chord at their height, the nearest within a stud
    worst = None
    for p in m.parts:
        if not p["note"].startswith("strake"):
            continue
        for x, y, _ in _corners(p):
            # (the sheer's top corners stand at the cutwater's head: they belong to its last segment)
            y0, y1, base, _ = next(s for s in segs if s[0] <= min(max(y, 0), segs[-1][1] - 1e-6) < s[1])
            margin = base + lo + (hi - lo) * (y - y0) / (y1 - y0) - x
            worst = margin if worst is None else min(worst, margin)
            assert margin > 0, (p["part"], p["note"], x, y, margin)
    assert worst is not None and worst < lib2.STUD, worst


def test_no_seam_runs_two_strakes_deep() -> None:
    # the face tiles' ends on a side, strake by strake (the module's aft cut and the stem aside): at every joint of
    # the panels and between, the strake over or under a seam runs on past it
    m, info = _whole()
    # the grid's panels: from the module's aft cut to the bow's turn, where the planks start on their own slant
    bow = ls.side_frames(1, 0.0, ls.Z_INNER, [(0, ls.MID)] + ls.TURNS + [(ls.BOW_DEG, ls.BOW_LEN)])[-1][0]
    ends = {}
    for p in m.parts:
        note = p["note"]
        if note.startswith("strake ") and note.endswith(" face"):
            a, b = _box(p)
            if a[2] > 0:
                ends.setdefault(int(note.split()[1]), []).extend(x for x in (a[0], b[0]) if 10 < x < bow.o[0] - 6)
    assert sorted(ends) == [1, 2, 3, 4]
    for s in (1, 2, 3):
        shared = [x for x in ends[s] if any(abs(x - y) < 6 for y in ends[s + 1])]
        assert not shared, (s, sorted(shared))
    # at the bow's turn strake 1 runs on a stud over it, under the planks' slanted ends
    over = [p for p in m.parts if p["note"] == "strake 1 face" and _box(p)[0][2] > 0
            and _box(p)[0][0] < bow.o[0] - 6 and _box(p)[1][0] > bow.o[0] + 6]
    assert over, "strake 1 stops at the bow's turn"
    # and every joint of the panels is spanned by a scarf in each strake: 4 joints a side, a tile across each
    joints = [p for p in m.parts if p["note"].endswith(" face")]
    assert joints and info["panels"][0]["problems"] == []


# -- the dragon, the gunwale, the rig and the crew (techniques 2-5) ------------------------------------------------

def _built(key, make):
    if key not in _MODULE:
        _MODULE[key] = make()
    return _MODULE[key]


def _whole_with(**kw):
    """The module before it is turned (bow +x), with the dragon and, if asked, the gunwale."""
    def make():
        m = lib2.Model("t")
        rng = random.Random(7)
        info = ls.hull_end(m, 0.0, rng, rack={1} if kw.get("gunwale") else None)
        end = ls.keel_end(info["stem_x"])
        k = ls.keel(m, 0, end, rng)
        info["stem"] = ls.stem(m, end, rng, avoid=k["keel_joints"])
        info["dragon"] = ls.dragon_board(m)
        if kw.get("gunwale"):
            info["oars"] = ls.oar_bundle(m, ls.CRUTCH_AT)
        return m, info
    return _built(("whole", tuple(sorted(kw.items()))), make)


def _slanted(poly):
    return [(poly[i], poly[(i + 1) % len(poly)]) for i in range(len(poly))
            if poly[i][0] != poly[(i + 1) % len(poly)][0] and poly[i][1] != poly[(i + 1) % len(poly)][1]]


def test_the_stem_head_is_one_carved_board_its_outline_all_wedge_edges() -> None:
    m, info = _whole_with()
    d = info["dragon"]
    assert d["problems"] == [] and not m.problems
    board = [p for p in m.parts if p["note"].startswith("dragon board")]
    core = [p for p in m.parts if p["note"] == "dragon core"]
    poly = ls.board_outline()
    # both faces: plates on edge, studs out (+z starboard, -z port), each face the other's mirror
    faces = {1: [], -1: []}
    for p in board:
        out = lib2.apply(p["M"], (0, 1, 0))
        side = 1 if out[2] > 0.99 else -1 if out[2] < -0.99 else 0
        assert side and side * _box(p)[0][2] >= 10 - 0.5, p
        faces[side].append(p)
    key = lambda p: (p["part"] if p["part"] not in ls.WEDGES else "wedge", round(p["origin"][0]), round(p["origin"][1]))
    plates = {s: [p for p in faces[s] if abs(_box(p)[0][2] + _box(p)[1][2]) < 2 * 18 + 0.5] for s in faces}
    assert sorted(map(key, plates[1])) == sorted(map(key, plates[-1])) and plates[1]

    def cells(ps):   # the outline's studs a layer covers, each once
        out = []
        for p in ps:
            lo, hi = _box(p)
            out += [(x, y) for x in range(round(lo[0]), round(hi[0]), 20) for y in range(round(lo[1]), round(hi[1]), 20)]
        return sorted(out)
    # the tile layers may pair rows differently (BOARD_FAR) but cover the same studs
    tiles = {s: [p for p in faces[s] if p not in plates[s]] for s in faces}
    assert cells(tiles[1]) == cells(tiles[-1]) and len(set(cells(tiles[1]))) == len(cells(tiles[1]))
    # each slanted edge of the outline a wedge's, on both faces; nothing else is cut
    slants = _slanted(poly)
    for side in (1, -1):
        wedges = [p for p in faces[side] if p["part"] in ls.WEDGES]
        assert len(wedges) == len(slants), side
        for (u0, h0), (u1, h1) in slants:
            mid = ((u0 + u1) / 2 * lib2.STUD, ls.BOARD_Y0 + (h0 + h1) / 2 * lib2.STUD)
            assert sum(1 for w in wedges if _box(w)[0][0] - 0.5 <= mid[0] <= _box(w)[1][0] + 0.5
                       and _box(w)[0][1] - 0.5 <= mid[1] <= _box(w)[1][1] + 0.5) >= 1, (side, (u0, h0))
    # one whole: every piece of each face holds a side stud, and the faces tie the root to the spine (the cutwater's
    # head stands between them in the middle)
    assert all(f["loose"] == 0 and f["held"] for f in d["faces"])
    groups = d["middle"]["groups"] + [h for f in d["faces"] for h in f["held"]]
    assert len(d["middle"]["groups"]) > 1 and ls._parts_of(groups, len(ls.board_seeds())) == 1
    # the root: a side-stud brick standing on the stem's top
    bricks = sorted((_box(p) for p in core if p["part"] == "47905"), key=lambda b: b[0][1])
    assert len(bricks) == len(ls.board_seeds()) and abs(bricks[0][0][1] - info["stem"]["top"]) < 0.5
    assert all(p["colour"] == ls.HULL for p in board + core if p["note"] != "dragon eye")


def test_the_stem_ends_at_the_sheer_and_the_crown_stands_16_bricks_over_the_water() -> None:
    # v12 (the lead's look): the stem rose 56 LDU over the sheer as a stair of bricks behind the neck, and the crown
    # stood 18 bricks over the water. Now the stem's courses and the sheer strake end at one height, and the board
    # stands on it; only the cutwater's head (its curve's flat end) rises on, inside the board's foot
    m, info = _whole_with()
    top = info["stem"]["top"]
    courses = [_box(p)[1][1] for p in m.parts if p["note"].startswith("stem") and "cutwater" not in p["note"]]
    sheer = max(_box(p)[1][1] for p in m.parts if p["note"].startswith("strake"))
    assert max(courses) <= top + 0.5 and abs(sheer - top) < 0.5, (max(courses), sheer, top)
    board = [p for p in m.parts if p["note"].startswith("dragon")]
    assert abs(min(_box(p)[0][1] for p in board) - top) < 0.5
    crown = max(_box(p)[1][1] for p in board)
    assert 14 <= (crown - ls.H0) / 24 <= 16, crown
    # nothing but the board and the cutwater's head stands between its faces over the stem's top, the head no higher
    # than the board's second row
    between = [p for p in m.parts if _box(p)[1][1] > top + 0.5 and abs(_box(p)[0][2] + _box(p)[1][2]) < 1
               and _box(p)[1][2] - _box(p)[0][2] <= lib2.STUD + 0.5]
    assert between and all(p["note"] in ("dragon core", "dragon middle", "stem cutwater", "stem cutwater cap")
                           for p in between), {p["note"] for p in between}
    assert max(_box(p)[1][1] for p in between if p["note"].startswith("stem")) <= ls.BOARD_Y0 + 2 * lib2.STUD


def test_the_middle_closes_the_board_from_the_bow_and_shows_no_stud_along_its_top() -> None:
    m, info = _whole_with()
    poly = ls.board_outline()
    mid = [_box(p) for p in m.parts if p["note"] in ("dragon middle", "dragon core", "stem cutwater cap")
           or (p["note"] == "stem cutwater" and _box(p)[1][1] > info["stem"]["top"])]
    # from the bow: at every height through the board, the first thing between the faces stands at the last whole
    # stud inside the outline's front over its plate's height (a stair under a slant, never a slot)
    crown = ls.BOARD_Y0 + max(h for _, h in poly) * lib2.STUD

    def inside(y):
        h = (y - ls.BOARD_Y0) / lib2.STUD
        return [x / 8 for x in range(30 * 8, 42 * 8) if ls._inside_any(poly, (x / 8, h))]
    for y in range(round(ls.BOARD_Y0) + 6, round(crown) - 6, 4):
        level = ls.MIDDLE + lib2.PLATE * math.floor((y - ls.MIDDLE) / lib2.PLATE)
        whole = math.floor(min(max(inside(level + 0.5 + k)) for k in range(8)))
        back = math.ceil(max(min(inside(level + 0.5 + k)) for k in range(8)))
        if whole - back < 1:
            continue                                       # no whole stud across here: the crest's tip
        near = max((b[1][0] for b in mid if b[0][1] <= y <= b[1][1]), default=None)
        assert near is not None and near >= (whole - 0.5) * lib2.STUD, (y, whole, near)   # the cap: 8 short
        assert max(inside(y)) * lib2.STUD - near <= 2 * lib2.STUD + 0.5, (y, near)   # never two studs deep
    # from above: every stud of the middle has something on it (tiles on its top: no stud along the crest or the
    # back), and the gap is closed
    assert info["dragon"]["middle"]["studs_shown"] == 0
    for p in m.parts:
        if p["note"] == "dragon middle" and p["part"] not in ls.TILE_ALONG.values():
            lo, hi = _box(p)
            for x in range(round(lo[0]) + 10, round(hi[0]), round(lib2.STUD)):
                assert any(b[0][0] <= x <= b[1][0] and abs(b[0][1] - hi[1]) < 0.5 for b in mid), (p["part"], x, hi)


def test_the_board_s_neck_is_one_lean_line_each_side_under_a_slim_carved_head() -> None:
    # the lead at viking2's ship look: "the throat is a stair", "the head reads as a T-rex"
    m, info = _whole_with()
    poly = ls.board_outline()

    def span(h):     # the board's width across row h's middle, off the outline
        xs = []
        for i in range(len(poly)):
            (x0, y0), (x1, y1) = poly[i - 1], poly[i]
            if (y0 - h) * (y1 - h) < 0:
                xs.append(x0 + (h - y0) * (x1 - x0) / (y1 - y0))
        return min(xs), max(xs)
    # the throat: from the sheer to the chin one line at a steady lean, no step
    front = [span(h / 4 + 0.125)[1] for h in range(0, 15)]
    assert all(abs((b - a) - (front[1] - front[0])) < 1e-9 for a, b in zip(front, front[1:])) and front[1] > front[0]
    # the back of the neck: one line at the same lean from row 2 up to the nape, so the neck is as thick throughout
    back = [span(h / 4 + 0.125)[0] for h in range(8, 22)]
    assert all(abs((b - a) - (front[1] - front[0])) < 1e-9 for a, b in zip(back, back[1:]))
    # a slim head: each jaw a row thick at the snout, the mouth a slot between them, the snout's top sloping down
    # from the crown, and the head's back rounding over a stud aft of the nape: no crest jutting off it (a "slab",
    # "a cap peak" to all four critics of viking2's rounds 2 and 3)
    snout = max(p[0] for p in poly)
    tip = sorted(p[1] for p in poly if p[0] == snout)
    assert len(tip) == 4 and tip[1] - tip[0] == 1 and tip[3] - tip[2] == 1 and tip[2] > tip[1]
    crown = max(p[1] for p in poly)
    assert tip[3] <= crown - 2
    occiput = min(p[0] for p in poly if p[1] >= tip[3])
    nape = min(p[0] for p in poly if tip[0] <= p[1] < tip[3])
    assert nape - 1 <= occiput < nape
    cut = max(_box(p)[1][0] for p in m.parts if p["note"] == "stem cutwater")
    head = max(_box(p)[1][0] for p in m.parts if p["note"].startswith("dragon board"))
    assert head >= cut + 3 * lib2.STUD
    eyes = [p for p in m.parts if p["note"] == "dragon eye"]
    assert len(eyes) == 2 and {p["part"] for p in eyes} == {ls.EYE[0]} and {p["colour"] for p in eyes} == {ls.EYE[1]}
    assert sorted(_box(p)[0][2] > 0 for p in eyes) == [False, True]


def test_the_head_has_teeth_across_its_open_mouth_and_a_brow() -> None:
    # viking2's critic round 2 (both): "a flat eye with no brow", "a plain slot with no teeth"; round 3 (both):
    # white carriers "buck teeth", a black nostril "a bolt"; round 4: tan carriers "square blocks": carved teeth
    m, info = _whole_with()
    assert info["dragon"]["problems"] == [] and not m.problems
    marks = {w: [p for p in m.parts if p["note"] == f"dragon {w}"] for w in ("tooth", "brow", "nostril")}
    assert len(marks["tooth"]) == 4 and len(marks["brow"]) == 2 and not marks["nostril"]
    slot = ls.BOARD_Y0 + 6 * lib2.STUD, ls.BOARD_Y0 + 7 * lib2.STUD     # the mouth: the row between the jaws
    for p in marks["tooth"]:
        lo, hi = _box(p)
        assert p["colour"] == ls.HULL and lo[1] < slot[1] - 0.5 and hi[1] > slot[0] + 0.5
    # each jaw's tooth reaches across the slot in a column of its own
    assert len({round(_box(p)[0][0]) for p in marks["tooth"]}) == 2
    eye = min(_box(p)[1][1] for p in m.parts if p["note"] == "dragon eye")
    assert all(abs(_box(p)[0][1] - eye) < 0.5 for p in marks["brow"])


def test_the_sternpost_leans_aft_and_curls_its_tail() -> None:
    m = lib2.Model("t")
    info = ls.sternpost(m, 0, random.Random(7))
    tail = sorted((_box(p) for p in m.parts if p["note"].startswith("tail ") and p["note"] != "tail curl"),
                  key=lambda b: b[0][1])
    lows = sorted({round(b[0][1]) for b in tail})
    afts = [min(b[0][0] for b in tail if round(b[0][1]) == y) for y in lows]
    assert len(lows) == ls.TAIL and all(a - b == lib2.STUD for a, b in zip(afts, afts[1:])), afts
    curl = [p for p in m.parts if p["note"] == "tail curl"]
    assert {p["part"] for p in curl} == {"6005", "98138"}
    assert min(_box(p)[0][1] for p in curl) >= max(b[1][1] for b in tail) - 0.5
    assert info["parts"] == m.count()


def test_the_shields_hang_on_the_sheer_strakes_studs_two_studs_apart() -> None:
    m, info = _whole_with(gunwale=True)
    shields = [p for p in m.parts if p["note"] == "shield"]
    jumpers = [p for p in m.parts if p["part"] == "3794b" and p["note"].endswith("rack")]
    assert len(shields) == sum(pi.get("shields", 0) for pi in info["panels"]) == 16
    centre = lambda p: tuple((a + b) / 2 for a, b in zip(*_box(p)))
    for s in shields:
        c = centre(s)
        # on a jumper's one stud, a plate out from it, half over the sheer strake's row and half over the one under
        seat = [j for j in jumpers if math.dist((centre(j)[0], centre(j)[1], centre(j)[2]), c) < lib2.PLATE + 0.5]
        assert len(seat) == 1, c
        boss = [p for p in m.parts if p["note"] == "shield boss" and abs(math.dist(centre(p), c) - lib2.PLATE) < 0.5]
        assert len(boss) == 1 and boss[0]["colour"] == ls.BOSS
    # each side: eight shields, edge to edge, the colours in turn
    for side in (1, -1):
        row = sorted((s for s in shields if centre(s)[2] * side > 0), key=lambda s: centre(s)[0])
        assert len(row) == 8
        gaps = [math.dist(centre(a)[::2], centre(b)[::2]) for a, b in zip(row, row[1:])]
        # two studs apart, across a panel joint too (its opening at most adds 4.5 LDU): no shield missing
        assert all(2 * lib2.STUD - 0.5 < g < 2 * lib2.STUD + 4.5 for g in gaps), gaps
        assert {s["colour"] for s in row} == set(ls.SHIELDS) and 2 <= len(set(ls.SHIELDS)) <= 3
        assert all(a["colour"] != b["colour"] for a, b in zip(row, row[1:])), "neighbours differ"
    # the bare port at the cut: a black round tile on its jumper's stud
    assert sum(1 for p in m.parts if p["note"] == "oar port" and p["colour"] == ls.PORT) == 2
    assert signalbox.seams(m) == []
    assert all(lib2.made_in(p["part"], p["colour"]) for p in m.parts)


def test_the_oars_lie_in_one_slim_bundle_on_two_crutches_each_shaft_in_a_clip_on_both() -> None:
    m, info = _whole_with(gunwale=True)
    oars = [p for p in m.parts if p["note"] == "oar"]
    clips = [p for p in m.parts if p["note"] == "oar clip"]
    crutch = [p for p in m.parts if p["note"] == "oar crutch"]
    assert len(oars) == info["oars"]["oars"] == 4 and len(clips) == 8 and info["oars"]["crutches"] == 2
    # slim: each crutch a stud fore and aft, on the centre line, no wider than the bundle, on two round posts (a
    # 1 x 2 brick stack read as "heavy brick piers like a table", viking2's critics)
    for x in {round(_box(p)[0][0]) for p in crutch}:
        parts = [p for p in crutch if round(_box(p)[0][0]) == x]
        lo = [min(_box(p)[0][i] for p in parts) for i in range(3)]
        hi = [max(_box(p)[1][i] for p in parts) for i in range(3)]
        assert abs(hi[0] - lo[0] - lib2.STUD) < 0.5 and abs(lo[2] + hi[2]) < 0.5 and hi[2] - lo[2] <= 4 * lib2.STUD
        assert {p["part"] for p in parts} == {"3062b", "30414"}, x
    # each clip's socket on a side stud measured off the 1 x 4 brick's box (its centre 10 under the top, on the
    # face it looks out of, 10, 30, 50 and 70 along it)
    studs = []
    for p in crutch:
        if p["part"] == "30414":
            lo, hi = _box(p)
            studs += [(hi[0], hi[1] - 10, lo[2] + k) for k in (10, 30, 50, 70)]
    assert len(studs) == 8
    for c in clips:
        down = lib2.apply(c["M"], (0, -8, 0))
        socket = tuple(c["origin"][i] + down[i] for i in range(3))
        assert min(math.dist(socket, s) for s in studs) < 1.0, socket
    # each oar lies fore and aft, blade forward, its shaft (80 LDU from the handle) passing both crutches' clips
    # at the clips' bar (4 LDU ahead of the face, 20 over the stud): held on both
    for o in oars:
        fwd = lib2.apply(o["M"], (0, -1, 0))
        assert fwd[0] > 0.99
        shaft = (o["origin"][0], o["origin"][0] + 80)
        held = [c for c in clips if abs(c["origin"][2] - o["origin"][2]) < 0.5
                and abs(c["origin"][1] + 20 - o["origin"][1]) < 0.5 and shaft[0] < c["origin"][0] - 4 < shaft[1]]
        assert len(held) == 2, o["origin"]
    # side by side, clear of each other: blades 17 wide, 20 apart
    zs = sorted(o["origin"][2] for o in oars)
    assert all(b - a >= 20 - 0.5 for a, b in zip(zs, zs[1:]))


def _column_of(p, cols):
    return min(range(len(cols)), key=lambda i: math.dist((p["origin"][0], p["origin"][2]), cols[i][0]))


def test_the_sail_bellies_across_its_whole_width_in_smooth_columns_each_hung_by_one_stud() -> None:
    m = lib2.Model("t")
    info = ls.rig(m, ls.SAIL_STRIPES["dark red"])
    cols = info["columns"]
    n = len(cols)
    assert n == len(ls.DEPTHS) == len(ls.YAWS) == 14
    depth = [h[0] for h, _ in cols]
    assert depth == list(ls.DEPTHS) and depth == depth[::-1] and max(depth) - min(depth) >= 2 * lib2.STUD
    yaws = [d for _, d in cols]
    assert yaws == [-y for y in yaws[::-1]]
    # the curve runs across the whole width: from each wing to the middle every column turns back less than the
    # one outside it, a few degrees each; only the middle two stand square
    half = yaws[: n // 2]
    steps = [a - b for a, b in zip(half, half[1:])]
    assert half[0] >= 10 and all(0 < s <= 6 for s in steps), steps
    # in the yard's own frame, measured off the parts
    g, gcols = ls._yard_group(ls.SAIL_STRIPES["dark red"])
    tiles = [p for p in g.parts if p["note"] == "sail"]
    assert {p["part"] for p in tiles} <= {"3068b", "87079", "69729"}, "a smooth face: 2-wide tiles only"
    by = [[p for p in tiles if _column_of(p, gcols) == i] for i in range(n)]
    assert all(by)
    colours = [{p["colour"] for p in c} for c in by]
    assert all(len(c) == 1 for c in colours) and {c.pop() for c in colours[:2]} == {320, 15}
    assert all(by[i][0]["colour"] != by[i + 1][0]["colour"] for i in range(n - 1))
    # each column one face, top to foot: its tiles' fronts in one plane, no gap down it
    for c in by:
        spans = sorted((_box(p)[0][1], _box(p)[1][1]) for p in c)
        assert all(abs(b[0] - a[1]) < 0.5 for a, b in zip(spans, spans[1:]))
        assert abs(spans[-1][1] - spans[0][0] - 24 * lib2.STUD) < 0.5
    # no joint line runs across two stripes: neighbours' tile joints never level
    joints = [{round(_box(p)[1][1]) for p in c} - {max(round(_box(p)[1][1]) for p in c)} for c in by]
    assert all(joints) and all(not (joints[i] & joints[i + 1]) for i in range(n - 1))
    # the stripes meet at narrow seams: their front faces' nearest corners within 5 LDU, and no two parts of the
    # yard, the masthead or the sail pass into each other
    def face(p):
        b = lib2.body(p["part"])
        return [tuple(p["origin"][k] + lib2.apply(p["M"], (x, 0, z))[k] for k in range(3))
                for x in (b[0], b[3]) for z in (b[2], b[5])]
    tops = [max(c, key=lambda p: _box(p)[1][1]) for c in by]
    seams = [min(math.dist(a, b) for a in face(tops[i]) for b in face(tops[i + 1])) for i in range(n - 1)]
    assert max(seams) <= 5.0, seams
    obs = [lib2._obb_of(p["part"], p["M"], p["origin"]) for p in g.parts]
    assert not [1 for a in range(len(obs)) for b in range(a + 1, len(obs)) if lib2._hits_any(obs[a], [obs[b]], tol=1.0)]
    # each column hangs by one stud: a 1 x 1 brick under its hang point whose side stud (10 under its top, on the
    # face it looks out of) sits in a socket of the column's top plate
    hangers = [p for p in g.parts if p["note"] == "sail hanger" and p["part"] == "87087"]
    plates = [p for p in g.parts if p["note"] == "sail backing"]
    assert len(hangers) == n
    for (hx, hz), _ in gcols:
        h = min(hangers, key=lambda p: math.dist((p["origin"][0], p["origin"][2]), (hx, hz)))
        assert math.dist(h["origin"], (hx, -lib2.PLATE, hz)) < 0.5
        stud = tuple(h["origin"][k] + lib2.apply(h["M"], (0, -10, 10))[k] for k in range(3))
        sockets = []
        for p in plates:
            b = lib2.body(p["part"])
            for x in (b[0] + 10, b[3] - 10):
                for z in (-10, 10):
                    sockets.append(tuple(p["origin"][k] + lib2.apply(p["M"], (x, -8, z))[k] for k in range(3)))
        assert min(math.dist(stud, s) for s in sockets) < 1.0, stud
    # the masthead over the yard: its brick's side stud looks forward, the forestay's
    fore = [p for p in g.parts if p["note"] == "masthead forestay"]
    assert len(fore) == 1 and lib2.apply(fore[0]["M"], (0, 0, 1))[0] > 0.99
    assert _box(fore[0])[0][1] >= 2 * lib2.PLATE + 2 * 3 * lib2.PLATE - 0.5
    # 31 studs of yard in each of its two plates, their joints apart
    assert all(sum(layer) == 31 for layer in ls.YARD)
    j = [{sum(layer[:i]) for i in range(1, len(layer))} for layer in ls.YARD]
    assert not j[0] & j[1]
    # braced: the yard (its plates' length) turned BRACE degrees off square across the ship
    yard = [p for p in m.parts if p["note"] == "yard"]
    assert len(yard) == sum(len(layer) for layer in ls.YARD)
    for p in yard:
        d = lib2.apply(p["M"], (1, 0, 0))
        off = math.degrees(math.acos(abs(d[2])))
        assert abs(off - ls.BRACE) < 0.01, d
        assert 3 <= off <= 15, "braced a little across the ship (the lead's concept A)"
    # the shrouds: two strings, each end's socket (the end is a round 8 LDU thick, its socket under it) within a
    # seat (1 LDU) of a side stud measured off the bricks themselves (its centre 10 under the brick's top, on the
    # face it looks out of), not off the numbers the rig used to place it
    shrouds = [p for p in m.parts if p["note"] == "shroud"]
    assert len(shrouds) == 2
    assert all(abs(off) < 1.0 for off in info["shroud_off"]), info["shroud_off"]
    studs = []
    for p in m.parts:
        if p["note"] in ("mast head", "chainplate") and p["part"] in ("11211", "87087"):
            lo, hi = _box(p)
            zs = (lo[2] + 10, hi[2] - 10) if hi[2] - lo[2] > 30 else ((lo[2] + hi[2]) / 2,)
            studs += [(lo[0], hi[1] - 10, z) for z in zs]
    assert len(studs) == 4
    for s in shrouds:
        along = lib2.apply(s["M"], (1, 0, 0))
        down = lib2.apply(s["M"], (0, -8, 0))
        for k in (1, -1):
            socket = tuple(s["origin"][i] + k * 300 * along[i] + down[i] for i in range(3))
            assert min(math.dist(socket, st) for st in studs) < 1.0, socket
    assert all(lib2.made_in(p["part"], p["colour"]) for p in m.parts)


def test_seventeen_vikings_each_their_own_in_real_prints() -> None:
    # vikingfigs (the owner: "the minifigs dont look like vikings at all"): fourteen rowers, the lookout, the
    # steersman and the watchman, each a Viking of their own. The share's Tested mark refuses a print drawn here
    # ("made here, not a real element") and takes a sticker drawn for the model's own sheet: so each wears the
    # library's printed face, and a torso that is the library's Viking print or a plain one with our design on it as
    # two stickers, front and back (the lead's lineup2 rules)
    m, info = ls.module_crew()
    assert not crewfigs.DRAWN
    ours = {p["part"] for p in m.parts if p["part"].startswith("bw-")}
    assert ours and all(pid.startswith("bw-st-") and figprint.STICKER_BY in figprint.sticker_text(pid)
                        for pid in ours), "only stickers of ours, each marked as the app marks its own"
    assert len({f["face"] for f in ls.CREW}) == 17, "a face of their own each"
    faces = {f["face"]: lib2.catalogue()[f["face"]]["name"] for f in ls.CREW}
    shown = [n.split(" / ")[-1] if f["face_turned"] else n for f in ls.CREW for n in [faces[f["face"]]]]
    assert all(" / " in faces[f["face"]] for f in ls.CREW if f["face_turned"]), "a head turned round has two faces"
    # stern, straining, scarred or war-painted, one laughing: no lipstick, no lashes, no freckled grins
    assert not [s for s in shown if any(w in s for w in ("Lips", "Lipstick", "Eyelash", "Freckle", "Grin"))], shown
    assert sum("Smile" in s for s in shown) == 1, shown
    # at most three dark orange beards and hair; legs dark; arms the tunic's colour
    assert sum(c == crewfigs.DARK_ORANGE for f in ls.CREW for c in (f["head"][1], (f["beard"] or (0, 0))[1])) <= 3
    assert all(f["legs"][1] in (crewfigs.DARK_BROWN, crewfigs.BLACK) for f in ls.CREW)
    assert all(f["arms"] == f["torso"][1] for f in ls.CREW)
    figures = {}
    for p in m.parts:
        if p["note"].startswith("crew: "):
            figures.setdefault(p["note"][len("crew: "):], []).append(p)
    assert len(figures) == info["figures"] == len(ls.CREW) == 17
    jobs = [f["job"] for f in ls.CREW]
    assert sum(j.startswith("rower") for j in jobs) == 14
    assert {"lookout at the prow", "steersman", "watchman"} <= set(jobs)
    names = {p["part"]: lib2.catalogue()[p["part"]]["name"] for p in m.parts}
    assert not [n for n in names.values() if "horn" in n.lower()], "no horns"
    looks = set()
    for f in ls.CREW:
        parts = figures[f["job"]]
        torso = [p for p in parts if p["part"].startswith("973")]
        head = [p for p in parts if p["part"].startswith("3626")]
        films = [p for p in parts if p["part"].startswith("bw-st-")]
        # a printed torso, or a plain one under its two stickers lying on its front and back faces (z -10, 10 in
        # its frame: here the figure faces along z), and a printed face (a plain one reads as a townsman)
        assert len(torso) == 1 and (torso[0]["part"].startswith("973p") or len(films) == 2), f["job"]
        for film in films:
            off = [film["origin"][i] - torso[0]["origin"][i] for i in range(3)]
            assert abs(abs(off[0]) + abs(off[2]) - 10 - crewfigs.F.STAND_OFF) < 0.01 and abs(off[1] + 16) < 0.01, \
                (f["job"], off)
            assert 0 < crewfigs.F.STAND_OFF <= 0.5  # Stickers.behind still finds the torso under it
            assert film["colour"] == torso[0]["colour"]
        assert len(head) == 1 and head[0]["part"][:6] in ("3626bp", "3626cp"), f["job"]
        # in wool, leather and iron: never lime, bright red, bright blue or a white shirt (white is an old man's beard)
        assert not {p["colour"] for p in parts} & {27, 4, 1} and torso[0]["colour"] != 15, f["job"]
        looks.add(tuple(sorted((p["part"], p["colour"]) for p in parts)))
        # a cape lifts the head 2 LDU off the torso (OMR's figures)
        assert abs(head[0]["origin"][1] - torso[0]["origin"][1] - (24 + (ls.CAPE_LIFT if f["cape"] else 0))) < 0.01
    assert len(looks) == 17, "each one unique"
    # about half the rowers helmeted, the rest bare-headed with long hair or braids
    helmed = sum(f["head"][0] in ("53450", "67037") for f in ls.CREW if f["job"].startswith("rower"))
    assert 5 <= helmed <= 9, helmed
    # two shieldmaidens, one of them the lookout, pointing ahead: her arm raised past level, its hand over its pin
    assert sum("maiden" in f["face"] for f in crewfigs.ALL) == 2
    look = figures["lookout at the prow"]
    arm = [p for p in look if p["part"] == "3818"][0]
    hand = min((p for p in look if p["part"] == "3820"), key=lambda h: math.dist(h["origin"], arm["origin"]))
    assert hand["origin"][1] > arm["origin"][1]
    # figures four studs apart: no two figures' parts within a stud of each other across
    feet = sorted({round(min(_box(p)[0][0] for p in parts)) for parts in figures.values()})
    assert all(b - a >= 3 * lib2.STUD for a, b in zip(feet, feet[1:])), feet
    assert all(lib2.made_in(p["part"], p["colour"]) for p in m.parts)


def test_a_print_lies_on_its_part_and_covers_it_once() -> None:
    # What lets the app read a print as its part (its joints, its exact shape): every corner within 1 LDU of the
    # part's surface. A torso's on its front and back faces (z = -10, +10), a face's on the head's 16-sided
    # cylinder (radius 13, y 4..17) between the chords' and the circle's radius. And the pieces tile the face once:
    # their areas add up to the outline's.
    _ = [crewfigs.torso_of(k) for k in crewfigs.TORSOS] + [crewfigs.face_of(k) for k in crewfigs.FACES]
    torsos = [k for k in figprint.PRINTS if k.endswith(" - 973")]
    faces = [k for k in figprint.PRINTS if k.endswith(" - 3626b")]
    assert len(torsos) == len(crewfigs.TORSOS) and len(faces) == len(crewfigs.FACES)   # torso and face apart
    inner = 13 * math.cos(math.pi / 16) - 0.01
    for pid in torsos + faces:
        corners = []
        for line in figprint.part_text(pid).splitlines():
            w = line.split()
            if w and w[0] in ("3", "4"):
                corners += [tuple(map(float, w[i:i + 3])) for i in range(2, len(w), 3)]
        assert corners, pid
        for x, y, z in corners:
            if pid.endswith(" - 973"):
                assert abs(abs(z) - 10) < 1e-6 and 0 <= y <= 32 and abs(x) <= 19, (pid, x, y, z)
            else:
                assert inner <= math.hypot(x, z) <= 13.01 and 4 <= y <= 17 and z <= 1e-6, (pid, x, y, z)

    def area(p):
        return abs(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1]
                       for i in range(len(p)))) / 2
    for outline, layers, cuts in ((figprint.TORSO_FACE, crewfigs._fur(308, 0) + crewfigs._belt(70), ()),
                                  (figprint.HEAD_FACE, crewfigs._eyes() + crewfigs._scar(), figprint.HEAD_CUTS)):
        pieces = figprint.tiles([(16, outline)] + layers, cuts=cuts)
        assert abs(sum(area(p) for _, p in pieces) - area(outline)) < 0.01
        assert {c for c, _ in pieces} > {16}
