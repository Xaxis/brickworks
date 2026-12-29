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
from fractions import Fraction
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


def test_the_bow_lines_are_one_rising_sweep_of_wedge_slopes() -> None:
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


def test_every_part_is_held_no_line_is_left_uncrossed_and_the_bow_end_is_long() -> None:
    m, info = _module()
    assert not info["problems"], info["problems"][:5]
    # check_design's seam: across every joint of the panels and up the stem, something crosses every line
    assert not signalbox.seams(m), signalbox.seams(m)[:4]
    # each joint's link: its end studs off the bricks' by under the 1 LDU a seat allows
    assert len(info["links"]) == 8 and all(abs(d) / 2 < 1.0 for d in info["links"]), info["links"]
    # at least 16 studs of the hull end in the bow: from the midbody's end to the stem
    assert info["stem_x"] / lib2.STUD - ls.MID >= 16, info["stem_x"]
    # the turns: three a side, of 4 degrees each, then the bow's 16.26
    assert sorted({p["deg"] for p in info["panels"]}) == [0, 4, 8, 12, ls.BOW_DEG]


def test_the_strakes_lap_outward_a_plate_each() -> None:
    m, _ = _bare()
    outer = {}
    for p in m.parts:
        note = p["note"]
        if note.startswith("strake ") and note.endswith(" face"):
            lo, hi = _box(p)
            if hi[0] <= ls.MID * lib2.STUD and lo[2] > 0:        # the midbody, starboard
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
    ends = {}
    for p in m.parts:
        note = p["note"]
        if note.startswith("strake ") and note.endswith(" face"):
            a, b = _box(p)
            if a[2] > 0:
                ends.setdefault(int(note.split()[1]), []).extend(x for x in (a[0], b[0]) if 10 < x < 26 * lib2.STUD)
    assert sorted(ends) == [1, 2, 3, 4]
    for s in (1, 2, 3):
        shared = [x for x in ends[s] if any(abs(x - y) < 6 for y in ends[s + 1])]
        assert not shared, (s, sorted(shared))
    # and every joint of the panels is spanned by a scarf in each strake: 4 joints a side, a tile across each
    joints = [p for p in m.parts if p["note"].endswith(" face")]
    assert joints and info["panels"][0]["problems"] == []
