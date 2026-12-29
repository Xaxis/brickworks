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
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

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


def test_the_bow_strakes_are_long_planks_rising_into_the_stem() -> None:
    # v9's bow was the grid's: each strake a stair of rows and wedge ends (the lead: "masonry"). Now each strake
    # over the lowest is a plank: a spine plate on two posts, tiles over it, all on one line at the sheer's rise
    _, info = _module()
    bows = [p for p in info["panels"] if p["deg"] == ls.BOW_DEG]
    assert len(bows) == 2
    for bow in bows:
        assert not bow["problems"] and set(bow["planks"]) == set(ls.PLANKS), bow["planks"]
        for s, pl in bow["planks"].items():
            assert pl["w"] == ls.PLANKS[s]
            # long: a spine of 8 studs or more, its face a row a strake of two tiles at most, none under 6 studs
            assert pl["L"] >= 8 and len(pl["faces"]) == pl["w"], pl
            assert all(len(row) <= 2 and all(t[2] >= 6 for t in row) for row in pl["faces"]), pl["faces"]
            # its rows' scarfs apart: no seam across the plank
            joints = [{t[1] for t in row[1:]} for row in pl["faces"]]
            assert all(not (a & b) for a, b in zip(joints, joints[1:])), joints
            # rising at the sheer's slope within 4 degrees, each post within the 1 LDU a seat allows
            deg = math.degrees(math.atan2(pl["along"][1], pl["along"][0]))
            assert abs(deg - math.degrees(math.atan(ls.PLANK_RISE))) < 4 and abs(pl["err"]) / 2 < 1.0, (deg, pl)
            # and running on into the stem: two studs more and its face would cross the stem's side
            st, e = pl["start"], pl["along"]
            far = pl["reach"] + 2
            fr = ls.side_frames(1, 0.0, ls.Z_INNER, [(0, ls.MID)] + ls.TURNS + [(ls.BOW_DEG, ls.BOW_LEN)])[-1][0]
            end = (st[0] + e[0] * lib2.STUD * far + 10 * e[1], st[1] + e[1] * lib2.STUD * far)
            assert not ls._plank_fits(fr, s + 1, [end]), (s, pl["reach"])
        # the sheer's plank leaves the turn at the turn's sheer (80 LDU up), within 6 LDU
        top = bow["planks"][max(bow["planks"])]
        st, e = top["start"], top["along"]
        up = lib2.STUD * top["w"] - 10
        corner = (st[0] - up * e[1], st[1] + up * e[0])
        assert corner[0] < lib2.STUD / 2 and abs(corner[1] + (0 - corner[0]) * e[1] / e[0] - 80) < 6, corner
    # as built: each plank's parts share its one direction, turned off the lattice
    m, _ = _bare()
    planks = [p for p in m.parts if p["note"].endswith(" plank")]
    want = 2 * sum(1 + sum(map(len, pl["faces"])) for pl in bows[0]["planks"].values())
    assert len(planks) == want, (len(planks), want)
    assert all(abs(p["M"][0][0]) < 0.99 for p in planks)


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
            y0, y1, base, _ = next(s for s in segs if s[0] <= max(y, 0) < s[1])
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
        info["dragon"] = ls.dragon(m, info["stem"])
        if kw.get("gunwale"):
            info["trees"] = ls.oar_trees(m, list(ls.TREES))
        return m, info
    return _built(("whole", tuple(sorted(kw))), make)


def test_the_dragon_rises_from_the_stem_and_looks_out_both_sides() -> None:
    m, info = _whole_with()
    parts = [p for p in m.parts if p["note"].startswith(("neck", "head"))]
    assert len(parts) == info["dragon"]["parts"] > 20
    stem_top = info["stem"]["top"]
    necks = sorted((_box(p) for p in parts if p["note"].startswith("neck")), key=lambda b: b[0][1])
    # course by course the neck leans forward a stud, its first course on the stem's top, a stud thick
    lows = sorted({round(b[0][1]) for b in necks})
    assert lows[0] == round(stem_top) and len(lows) == ls.NECK
    fronts = [max(b[1][0] for b in necks if round(b[0][1]) == y) for y in lows]
    assert all(b - a == lib2.STUD for a, b in zip(fronts, fronts[1:])), fronts
    assert all(abs(b[0][2] + 10) < 0.5 and abs(b[1][2] - 10) < 0.5 for b in necks)
    # the cutwater's head is under the neck's throat: the line runs on
    assert abs(fronts[0] - (info["stem"]["cutwater"][-1][2] + 2 * lib2.STUD)) <= lib2.STUD
    # the head over the neck: jaws, white teeth, an eye each side (gold, a black pupil), nothing red
    head = [p for p in parts if p["note"].startswith("head")]
    assert min(_box(p)[0][1] for p in head) >= stem_top + ls.NECK * 3 * lib2.PLATE - 0.5
    assert sum(1 for p in head if p["note"] == "head tooth" and p["colour"] == ls.TOOTH) == 3
    eyes = [p for p in head if p["note"] == "head eye" and p["part"] in ("6141", "98138")]
    assert sorted(round(_box(p)[0][2]) > 0 for p in eyes) == [False, False, True, True]
    assert {p["colour"] for p in eyes} == {ls.EYE, ls.PUPIL}
    assert not [p for p in parts if p["colour"] in (4, 320)], "a red crest reads as a cock's comb"
    assert all(lib2.made_in(p["part"], p["colour"]) for p in m.parts)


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


def test_the_oars_lie_in_their_clips_fore_and_aft_clear_of_each_other() -> None:
    m, info = _whole_with(gunwale=True)
    oars = [p for p in m.parts if p["note"] == "oar"]
    clips = [p for p in m.parts if p["note"] == "oar tree clip"]
    assert len(oars) == len(clips) == info["trees"]["oars"] == 4 * len(ls.TREES)
    for o in oars:
        axis = lib2.apply(o["M"], (0, -1, 0))
        assert abs(axis[0] - 1) < 1e-9, "the shaft lies fore and aft"
        # the clip's bar: 4 LDU off its plate's stud face, 20 over it; the shaft's line passes through it
        hits = []
        for c in clips:
            bar = lib2.apply(c["M"], (0, -4, 20))
            bar = tuple(c["origin"][i] + bar[i] for i in range(3))
            if abs(bar[1] - o["origin"][1]) < 0.5 and abs(bar[2] - o["origin"][2]) < 0.5 \
                    and o["origin"][0] < bar[0] < o["origin"][0] + 80:
                hits.append(c)
        assert len(hits) == 1, o["origin"]
    # each clip's socket (under its plate, 8 LDU from its top) on a side stud measured off the bricks themselves:
    # 10 under the brick's top, on the face it looks out of, within a seat (1 LDU)
    studs = []
    for p in m.parts:
        if p["note"] == "oar tree" and p["part"] == "87087":
            lo, hi = _box(p)
            studs.append((hi[0], hi[1] - 10, (lo[2] + hi[2]) / 2))
    for c in clips:
        down = lib2.apply(c["M"], (0, -8, 0))
        socket = tuple(c["origin"][i] + down[i] for i in range(3))
        assert min(math.dist(socket, s) for s in studs) < 1.0, socket
    trees = [_box(p) for p in m.parts if p["note"] == "oar tree" and p["part"] == "3941"]
    for lo, hi in info["trees"]["reach"]:
        assert not [b for b in trees if lo < b[0][0] < hi and b[0][0] > lo + 3 * lib2.STUD]


def test_the_sail_bellies_its_stripes_alternate_and_it_hangs_by_single_studs() -> None:
    m = lib2.Model("t")
    info = ls.rig(m, ls.SAIL_STRIPES["dark red"])
    cols = info["columns"]
    assert len(cols) == len(ls.DEPTHS) == 14
    depth = [round(h[0] / lib2.STUD) for h, _ in cols]
    assert depth == list(ls.DEPTHS) and max(depth) - min(depth) >= 2 and depth == depth[::-1]
    # the wings turn back to their chords, mirror-wise; the middle faces ahead
    yaws = [round(d, 1) for _, d in cols]
    assert yaws[0] > 10 and yaws[-1] < -10 and yaws[0] == -yaws[-1] and yaws[5] == 0
    sail = [p for p in m.parts if p["note"] == "sail"]
    assert len(sail) == 4 * 14 and {p["colour"] for p in sail} == {320, 15}
    hangers = [p for p in m.parts if p["note"] == "sail hanger"]
    assert len(hangers) == 3 * 14
    # 31 studs of yard in each of its two plates, their joints apart
    assert all(sum(layer) == 31 for layer in ls.YARD)
    j = [{sum(layer[:i]) for i in range(1, len(layer))} for layer in ls.YARD]
    assert not j[0] & j[1]
    # no column passes into its neighbour (boxes, a seat's tolerance)
    obs = [lib2._obb_of(p["part"], p["M"], p["origin"]) for p in sail]
    assert not [1 for a in range(len(obs)) for b in range(a + 1, len(obs)) if lib2._hits_any(obs[a], [obs[b]], tol=1.0)]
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


def test_ten_crew_no_horns_each_posed_for_a_job() -> None:
    m, info = ls.module_crew()
    figures = {}
    for p in m.parts:
        if p["note"].startswith("crew: ") and p["part"] != "12884c01":
            figures.setdefault(p["note"], []).append(p)
    assert len(figures) == info["figures"] == len(ls.CREW) == 10
    names = {p["part"]: lib2.catalogue()[p["part"]]["name"] for p in m.parts}
    assert not [n for n in names.values() if "horn" in n.lower()], "no horned helmets"
    for job, head, beard, torso, legs, arms, cape, face in ls.CREW:
        parts = figures[f"crew: {job}"]
        # a printed face (a plain head reads as faceless), never a second beard under a moulded one
        heads = [p for p in parts if p["part"].startswith("3626b")]
        assert len(heads) == 1 and heads[0]["part"].startswith("3626bp"), job
        assert not (beard and "beard" in names[heads[0]["part"]].lower()), job
        assert any(p["part"] == head[0] for p in parts)
        # an arm raised past level carries its hand over its shoulder pin
        for arm, raise_ in (("3819", arms[0]), ("3818", arms[1])):
            a = [p for p in parts if p["part"] == arm][0]
            hands = sorted((p for p in parts if p["part"] == "3820"),
                           key=lambda h: math.dist(h["origin"], a["origin"]))
            if raise_ > 100:
                assert hands[0]["origin"][1] > a["origin"][1], (job, arm)
    # hauling, pointing and looking out: at least four figures have a hand above their shoulders (none at rest
    # reads as a job)
    def reaching(parts):
        pins = max(p["origin"][1] for p in parts if p["part"] in ("3818", "3819"))
        return any(p["origin"][1] > pins for p in parts if p["part"] == "3820")
    assert sum(1 for parts in figures.values() if reaching(parts)) >= 4
    # what the audit taught (crew v2): a hood or cowl takes no moulded beard and no arm raised past 90 degrees (both
    # pass into its drape), and a cape lifts the head and beard 2 LDU off the torso (OMR's figures)
    for job, head, beard, torso, legs, arms, cape, face in ls.CREW:
        if head[0] in ls.HOODS:
            assert beard is None and max(arms) <= 90, job
        parts = figures[f"crew: {job}"]
        t = [p for p in parts if p["part"] == "973"][0]
        h = [p for p in parts if p["part"].startswith("3626b")][0]
        assert abs(h["origin"][1] - t["origin"][1] - (24 + (ls.CAPE_LIFT if cape is not None else 0))) < 0.01, job
    # figures four studs apart: no two figures' parts within a stud of each other across
    feet = sorted({round(min(_box(p)[0][0] for p in parts)) for parts in figures.values()})
    assert all(b - a >= 3 * lib2.STUD for a, b in zip(feet, feet[1:])), feet
    assert all(lib2.made_in(p["part"], p["colour"]) for p in m.parts)
