#!/usr/bin/env python3
"""Write data/holes_put_back.txt: the holes a part's labels miss where its real shape grips a stud from below.

    python3 tools/holes_put_back.py                 write the table, print the counts
    python3 tools/holes_put_back.py --check         say whether the table is what the generator makes (exit 1 if not)
    python3 tools/holes_put_back.py --report FILE   also write every candidate, measured, a row each
    python3 tools/holes_put_back.py --labelled FILE also measure the labelled holes of the same parts (the spread
                                                    the thresholds are set from)
    python3 tools/holes_put_back.py --only 3936 33215   just those parts (a look; never written as the table)

BrickNet labels 8 holes under 3936's 9 studs: the one under the stud nearest the slanted edge has none, though
three tubes stand round its room as round the others'. A 1 x 1 plate hung there by its stud was joined to nothing
by the exact shapes, and Brickify's mend took it out of Bob and the bunny (snot45, 2026-12-03). snot45 and
snot45b put such holes back by a rule run at every read on the exact shape's convex pieces; two reviews found it
held a stud on a tie with its reach (33215's 13 LDU slot), gave room where a post stands inside the stud (6543)
and left 52 cells on a knife edge the browser could read the other way (exrev45, exrev45b).

So each candidate is judged here, once, on the part's real LDraw mesh (vendor/ldraw, every triangle and quad
flattened), and the app reads the result (Exact.own): the same bytes on the desktop and the web.

A candidate is a stud on the part's top (pointing up) with no connector of the part on its line below it, and a
labelled hole (hole/hole, pointing up) a stud's pitch or less beside it at a level below the stud: there, a stud
from below would stand in the part as at that labelled hole. The highest such level whose verdict is yes wins,
as snot45b's missed_holes chose. The verdict, on the real mesh, at the stud's foot (the labelled hole's level):

  room   nothing of the part within ROOM of the stud's line from 0.5 to 3.5 LDU above the foot (a stud is 6 round
         and 4 tall): each triangle clipped to that band, its distance from the line in plan;
  grip   the same band cut into WAYS equal sectors round the line, the part's nearest in each (exact: each
         triangle clipped to the sector); a way holds where the part begins within REACH; the stud is gripped where
         the ways that hold leave no gap past half a turn (held from opposite sides or all round). Its grip
         distance is the least reach that does so.

ROOM and REACH are read off the measured spread (--labelled, bench/results/snot45c-2026-12-03). The labelled
holes' walls stand at 6.0 (flat) and 6.14 (three or four tubes, LDraw's 16-gon), their rooms at 5.84 to 6.0;
the candidates' do too, then thin out with no gap 2 * KNIFE wide anywhere between the wing 3936 is (room 5.657,
grip 6.142: real LEGO holds it) and the cells the mesh crowds (6543's post at 5.48, 30295's car base at
5.500) or leaves loose (33215's 13 LDU slot, 6.505, and 76409's channel, 6.375: real LEGO lets those plates fall). A candidate whose verdict changes with a threshold moved by KNIFE is a knife edge: the
thresholds are the pair that leaves the fewest while the review's places read as real LEGO, and the generator
refuses a table with more than KNIVES of them (the count and every one printed). The table, not a rule run at
each read, is what makes the desktop and the web agree: they read the same bytes.

The table names each shape by its bytes (its size and MD5), so a shape rebuilt is never given another's
holes, and each hole by two of the shape's own connectors: the stud it is under and the labelled hole it is
framed as (the hole stands at that hole's level, on the stud's line).
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GENERATED = ROOT / "assets" / "generated"
LDRAW = ROOT / "vendor" / "ldraw"
TABLE = ROOT / "data" / "holes_put_back.txt"
DIRS = ("parts", "p", "unofficial/parts", "unofficial/p")

# The exact shape's file (tools/build_exact.py): connectors after a 40-byte head, 56 bytes each, in the app's
# frame (LDraw's x, -y, -z).
MAGIC = 0x31585742
STUD, HOLE = 0, 1
S_STUD, S_OPEN, S_HOLE = 0, 1, 2
AXIS_THR = 0.95      # Exact.AXIS_THR: a connector points up where its way's y is this or more
POS_THR = 3.0        # Exact.POS_THR: on a stud's line, across
PITCH = 20.5         # a stud's pitch and half an LDU: how far across a labelled hole stands beside the stud

# The verdict on the real mesh (see the docstring). Set from the measured spread (holes_put_back --labelled,
# bench/results/snot45c-2026-12-03/grid.txt): of every pair keeping 3936 and 3935 held and 33215, 6543 and 76768
# apart, the one with the fewest knife edges, ROOM 5.605 and REACH 6.4. Then REACH 6.34 (exrev45c F1, snot48):
# 76409's put-back hole is a channel open along x with faces only at 6.05 and 6.38, 12.43 across for a 12 LDU
# stud, so it has play and no clutch and a real plate falls there; 6.4 held it. 6.34 is the middle of the gap
# between the grip the table keeps highest (53452's 6.30, a tube and walls on three sides) and 76409's 6.375,
# and still leaves 33215's 13 LDU slot (6.505) apart. The knife edges are 26: the 12 at 6.4 and, within 0.1
# under the new reach, 64645 (6), 30644 (4), 47406 (2) and 56074/56074p01 at 6.25 to 6.295, all held, each
# touching three or four sides.
ROOM = 5.605
REACH = 6.34
KNIFE = 0.1
KNIVES = 26
WAYS = 32
BAND = (0.5, 3.5)
CAP = 9.0            # how far out the rays and the room look, LDU: past every threshold


# ---------------------------------------------------------------- the exact shapes' connectors

def connectors(path: Path) -> list[tuple]:
    """(kind, sub, pol, length, x axis, y axis, z axis, origin) a connector, in the app's frame."""
    with open(path, "rb") as f:
        head = f.read(40)
        magic, _version, _pieces, count, _ = struct.unpack_from("<IHHHH", head, 0)
        if magic != MAGIC:
            raise ValueError(f"{path}: not a BWX1 shape")
        data = f.read(56 * count)
    out = []
    for i in range(count):
        kind, sub, pol, _, length = struct.unpack_from("<BBBBf", data, 56 * i)
        v = struct.unpack_from("<12f", data, 56 * i + 8)
        out.append((kind, sub, pol, length, v[0:3], v[3:6], v[6:9], v[9:12]))
    return out


def _up(c: tuple) -> bool:
    return -c[5][1] >= AXIS_THR   # the way a connector points is minus its y axis


def _snapped(y: float) -> float:
    return math.floor(y / 0.01 + 0.5) * 0.01   # Godot's snappedf(y, 0.01)


def candidates(conns: list[tuple]) -> list[tuple[int, list[int]]]:
    """[(stud, [labelled hole beside it at each level below, highest first])] for each stud on the part's top
    with no connector of the part on its line below it."""
    levels: dict[float, list[int]] = {}
    for k, c in enumerate(conns):
        if c[0] == HOLE and c[1] == S_HOLE and _up(c):
            levels.setdefault(_snapped(c[7][1]), []).append(k)
    if not levels:
        return []
    heights = sorted(levels, reverse=True)
    out = []
    for k, c in enumerate(conns):
        if c[0] != STUD or c[1] not in (S_STUD, S_OPEN) or not _up(c):
            continue
        top = c[7]
        if any((o[7][0] - top[0]) ** 2 + (o[7][2] - top[2]) ** 2 <= POS_THR * POS_THR and o[7][1] < top[1] - 0.5
               for o in conns):
            continue
        besides = []
        for y in heights:
            if y >= top[1]:
                continue
            for j in levels[y]:
                if abs(conns[j][7][0] - top[0]) <= PITCH and abs(conns[j][7][2] - top[2]) <= PITCH:
                    besides.append(j)
                    break
        if besides:
            out.append((k, besides))
    return out


def labelled(conns: list[tuple]) -> list[int]:
    """The labelled up holes under an up stud: the holes a candidate is judged beside."""
    studs = [c[7] for c in conns if c[0] == STUD and c[1] in (S_STUD, S_OPEN) and _up(c)]
    out = []
    for j, c in enumerate(conns):
        if c[0] == HOLE and c[1] == S_HOLE and _up(c):
            o = c[7]
            if any((s[0] - o[0]) ** 2 + (s[2] - o[2]) ** 2 <= POS_THR * POS_THR and s[1] > o[1] for s in studs):
                out.append(j)
    return out


def foot(conns: list[tuple], stud: int, like: int) -> tuple[float, float, float]:
    """Where the hole put back stands, in LDraw's frame: on the stud's line, at the labelled hole's level."""
    s, h = conns[stud][7], conns[like][7]
    return (s[0], -h[1], -s[2])


# ---------------------------------------------------------------- the real mesh

class Library:
    """LDraw's files, each read once: its own triangles, what it uses, and its box (with what it uses)."""

    def __init__(self, root: Path = LDRAW):
        self.root = root
        self.files: dict[str, tuple | None] = {}
        self.boxes: dict[str, tuple | None] = {}

    def path(self, name: str) -> Path | None:
        name = name.replace("\\", "/").lower()
        for d in DIRS:
            p = self.root / d / name
            if p.exists():
                return p
        return None

    def read(self, name: str):
        key = name.replace("\\", "/").lower()
        if key in self.files:
            return self.files[key]
        p = self.path(key)
        if p is None:
            self.files[key] = None
            return None
        tris, refs = [], []
        with open(p, encoding="utf-8", errors="replace") as f:
            for line in f:
                t = line.split()
                if not t:
                    continue
                if t[0] == "1" and len(t) >= 15:
                    v = list(map(float, t[2:14]))
                    refs.append((" ".join(t[14:]), (v[0], v[1], v[2]),
                                 ((v[3], v[4], v[5]), (v[6], v[7], v[8]), (v[9], v[10], v[11]))))
                elif t[0] in ("3", "4"):
                    n = 3 if t[0] == "3" else 4
                    if len(t) < 2 + 3 * n:
                        continue
                    vs = [tuple(map(float, t[2 + 3 * i: 5 + 3 * i])) for i in range(n)]
                    tris.append((vs[0], vs[1], vs[2]))
                    if n == 4:
                        tris.append((vs[0], vs[2], vs[3]))
        self.files[key] = (tris, refs)
        return self.files[key]

    def box(self, name: str, depth: int = 0):
        """The file's box in its own frame, with everything it uses, or None."""
        key = name.replace("\\", "/").lower()
        if key in self.boxes:
            return self.boxes[key]
        self.boxes[key] = None   # a file that uses itself
        got = self.read(key)
        if got is None or depth > 30:
            return None
        tris, refs = got
        lo, hi = [math.inf] * 3, [-math.inf] * 3
        for tri in tris:
            for v in tri:
                for i in range(3):
                    lo[i] = min(lo[i], v[i])
                    hi[i] = max(hi[i], v[i])
        for sub, at, m in refs:
            b = self.box(sub, depth + 1)
            if b is None:
                continue
            for corner in _corners(b):
                v = _apply(m, at, corner)
                for i in range(3):
                    lo[i] = min(lo[i], v[i])
                    hi[i] = max(hi[i], v[i])
        self.boxes[key] = (tuple(lo), tuple(hi)) if lo[0] <= hi[0] else None
        return self.boxes[key]

    def triangles(self, name: str, regions: list[tuple]) -> list[tuple]:
        """The part's triangles, flattened into its own frame, that meet one of [regions] (boxes, lo and hi)."""
        out: list[tuple] = []
        self._walk(name, (0.0, 0.0, 0.0), ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)), regions, out, 0)
        return out

    def _walk(self, name, at, m, regions, out, depth):
        got = self.read(name)
        if got is None or depth > 30:
            return
        tris, refs = got
        for tri in tris:
            moved = tuple(_apply(m, at, v) for v in tri)
            if _meets(_tri_box(moved), regions):
                out.append(moved)
        for sub, sat, sm in refs:
            b = self.box(sub)
            if b is None:
                continue
            m2 = _mul(m, sm)
            at2 = _apply(m, at, sat)
            if _meets(_moved_box(b, m2, at2), regions):
                self._walk(sub, at2, m2, regions, out, depth + 1)


def _apply(m, at, v):
    return (m[0][0] * v[0] + m[0][1] * v[1] + m[0][2] * v[2] + at[0],
            m[1][0] * v[0] + m[1][1] * v[1] + m[1][2] * v[2] + at[1],
            m[2][0] * v[0] + m[2][1] * v[1] + m[2][2] * v[2] + at[2])


def _mul(a, b):
    return tuple(tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3))


def _corners(b):
    lo, hi = b
    return [(x, y, z) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]


def _moved_box(b, m, at):
    pts = [_apply(m, at, c) for c in _corners(b)]
    return (tuple(min(p[i] for p in pts) for i in range(3)), tuple(max(p[i] for p in pts) for i in range(3)))


def _tri_box(tri):
    return (tuple(min(v[i] for v in tri) for i in range(3)), tuple(max(v[i] for v in tri) for i in range(3)))


def _meets(b, regions) -> bool:
    lo, hi = b
    for rlo, rhi in regions:
        if lo[0] <= rhi[0] and hi[0] >= rlo[0] and lo[1] <= rhi[1] and hi[1] >= rlo[1] \
                and lo[2] <= rhi[2] and hi[2] >= rlo[2]:
            return True
    return False


def region(at: tuple[float, float, float]) -> tuple:
    """The box round a stud from below whose foot is at [at] (LDraw's frame, y down) that the judge reads."""
    x, y, z = at
    return ((x - CAP, y - BAND[1], z - CAP), (x + CAP, y - BAND[0], z + CAP))


# ---------------------------------------------------------------- the judge

def _clip_band(tri, lo, hi):
    poly = [list(v) for v in tri]
    for bound, keep_above in ((lo, True), (hi, False)):
        out = []
        n = len(poly)
        for i in range(n):
            cur, nxt = poly[i], poly[(i + 1) % n]
            cin = cur[1] >= bound if keep_above else cur[1] <= bound
            nin = nxt[1] >= bound if keep_above else nxt[1] <= bound
            if cin:
                out.append(cur)
            if cin != nin:
                t = (bound - cur[1]) / (nxt[1] - cur[1])
                out.append([cur[k] + (nxt[k] - cur[k]) * t for k in range(3)])
        poly = out
        if not poly:
            return []
    return poly


def _area(pts):
    return abs(sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1]
                   for i in range(len(pts)))) / 2


def _clip_half(pts, ux, uz):
    """The plan polygon [pts] (about the stud's line) on the side of the line through it along (ux, uz) where
    cross((ux, uz), p) >= 0."""
    out = []
    n = len(pts)
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        sa = ux * a[1] - uz * a[0]
        sb = ux * b[1] - uz * b[0]
        if sa >= 0:
            out.append(a)
        if (sa >= 0) != (sb >= 0):
            t = sa / (sa - sb)
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def _nearest(pts) -> float:
    """How near the stud's line (the origin) the plan polygon [pts] comes: 0 where a face's area holds it."""
    if len(pts) == 1:
        return math.hypot(*pts[0])
    best = math.inf
    inside = False
    n = len(pts)
    for i in range(n):
        (x1, z1), (x2, z2) = pts[i], pts[(i + 1) % n]
        dx, dz = x2 - x1, z2 - z1
        L = dx * dx + dz * dz
        t = 0.0 if L < 1e-18 else max(0.0, min(1.0, -(x1 * dx + z1 * dz) / L))
        best = min(best, math.hypot(x1 + t * dx, z1 + t * dz))
        if (z1 > 0) != (z2 > 0) and x1 - z1 * (x2 - x1) / (z2 - z1) > 0:
            inside = not inside
    return 0.0 if (inside and n >= 3 and _area(pts) > 1e-9) else best


def measure(tris: list[tuple], at: tuple[float, float, float]) -> tuple[float, list[float]]:
    """(room, nearest by way): for a stud from below whose foot is at [at] (LDraw's frame), how near its line the
    part comes from 0.5 to 3.5 LDU above the foot, all round (the room) and within each of WAYS equal sectors
    round it (CAP or more: math.inf). Exact: each triangle clipped to that band and to the sector, its distance
    from the line in plan. Rays out along the ways read a tube touching at 6.14 as 6.19 or more where its middle
    lies between two of them, as no stud would."""
    X, Y, Z = at
    near_tris = [t for t in tris if _meets(_tri_box(t), [region(at)])]
    step = 2 * math.pi / WAYS
    edges = [(math.cos((n - 0.5) * step), math.sin((n - 0.5) * step)) for n in range(WAYS + 1)]
    room = math.inf
    near = [math.inf] * WAYS
    for tri in near_tris:
        poly = _clip_band(tri, Y - BAND[1], Y - BAND[0])
        if not poly:
            continue
        pts = [(p[0] - X, p[2] - Z) for p in poly]
        d = _nearest(pts)
        room = min(room, d)
        if d > CAP:
            continue
        for n in range(WAYS):
            (ax, az), (bx, bz) = edges[n], edges[n + 1]
            part = _clip_half(pts, ax, az)
            if part:
                part = _clip_half(part, -bx, -bz)
            if part:
                near[n] = min(near[n], _nearest(part))
    return room, [r if r <= CAP else math.inf for r in near]


def grip_distance(near: list[float]) -> float:
    """The least reach at which the ways the part begins within it hold a stud: two or more, with no gap between
    them past half a turn. math.inf where no reach within CAP does."""
    for reach in sorted(set(r for r in near if r < math.inf)):
        held = [n for n in range(WAYS) if near[n] <= reach]
        if len(held) < 2:
            continue
        gap = max((held[(i + 1) % len(held)] - held[i]) % WAYS or WAYS for i in range(len(held)))
        if gap * 2 <= WAYS:
            return reach
    return math.inf


def verdict(room: float, grip: float, room_at: float = ROOM, reach: float = REACH) -> bool:
    return room >= room_at and grip <= reach


def knife(room: float, grip: float) -> bool:
    """Whether a threshold moved by KNIFE either way changes the verdict."""
    said = verdict(room, grip)
    return any(verdict(room, grip, ROOM + dr, REACH + dg) != said
               for dr in (-KNIFE, 0.0, KNIFE) for dg in (-KNIFE, 0.0, KNIFE))


# ---------------------------------------------------------------- the catalogue

def shapes(only: set[str] | None = None) -> dict[str, list[str]]:
    """Mesh hash -> the catalogue's parts drawn by it (sorted), for every part with an exact shape."""
    cat = json.loads((GENERATED / "catalogue.json").read_text())
    out: dict[str, list[str]] = {}
    for p in cat["parts"]:
        mesh = p.get("mesh") or ""
        if not mesh or (only and p["id"] not in only):
            continue
        out.setdefault(mesh, []).append(p["id"])
    return {m: sorted(ids) for m, ids in sorted(out.items())
            if (GENERATED / "exact" / (m + ".bwx")).exists()}


def judge(only: set[str] | None = None, with_labelled: str = "", log=print):
    """Every candidate over the catalogue judged on its real mesh. Returns (rows, table, labelled rows):
    rows [mesh, part, stud, like, foot, room, grip, put back, knife]; table {mesh: (parts, [(stud, like)])}.
    [with_labelled]: "same" measures the labelled holes of the shapes with candidates too, "all" of every shape."""
    lib = Library()
    rows, table, control = [], {}, []
    by_mesh = shapes(only)
    for mesh, parts in by_mesh.items():
        conns = connectors(GENERATED / "exact" / (mesh + ".bwx"))
        found = candidates(conns)
        if not found and with_labelled != "all":
            continue
        checks = labelled(conns) if with_labelled else []
        if not found and not checks:
            continue
        part = next((p for p in parts if lib.path(p + ".dat") is not None), None)
        if part is None:
            if found:
                log(f"{mesh} ({' '.join(parts)}): no LDraw file; its candidates are not put back")
            continue
        feet = [foot(conns, k, j) for k, besides in found for j in besides]
        feet_l = [(conns[j][7][0], -conns[j][7][1], -conns[j][7][2]) for j in checks]
        tris = lib.triangles(part + ".dat", [region(f) for f in feet + feet_l])
        lib.files.pop(part + ".dat", None)   # a part's own file is read once; LDraw's primitives stay
        holes = []
        for k, besides in found:
            for j in besides:
                at = foot(conns, k, j)
                room, near = measure(tris, at)
                grip = grip_distance(near)
                ok = verdict(room, grip)
                rows.append([mesh, part, k, j, at, room, grip, ok, knife(room, grip)])
                if ok:
                    holes.append((k, j))
                    break
        if holes:
            table[mesh] = (parts, holes)
        for j, at in zip(checks, feet_l):
            room, near = measure(tris, at)
            control.append([mesh, part, j, at, room, grip_distance(near)])
    return rows, table, control


def digest(mesh: str) -> tuple[int, str]:
    data = (GENERATED / "exact" / (mesh + ".bwx")).read_bytes()
    return len(data), hashlib.md5(data).hexdigest()


def table_text(table: dict) -> str:
    lines = [
        "# The holes a part's labels miss where its real LDraw mesh grips a stud from below: written by",
        "# tools/holes_put_back.py (do not edit; tests/test_holes_put_back.py fails when they differ), read by",
        "# Exact.own. A row a shape: its size and MD5 (the shape's bytes), its mesh, its parts, then each hole",
        "# as STUD:LIKE, two of the shape's connectors: the stud it stands under and the labelled hole it is",
        "# framed as, at that hole's level on the stud's line.",
    ]
    for mesh in sorted(table):
        parts, holes = table[mesh]
        size, md5 = digest(mesh)
        lines.append("\t".join([str(size), md5, mesh, ",".join(parts), " ".join(f"{k}:{j}" for k, j in holes)]))
    return "\n".join(lines) + "\n"


def _fmt(r: float) -> str:
    return "-" if r == math.inf else f"{r:.3f}"


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--report")
    ap.add_argument("--labelled")
    ap.add_argument("--scope", default="same", choices=("same", "all"))
    ap.add_argument("--only", nargs="*")
    args = ap.parse_args(argv)
    only = set(args.only) if args.only else None
    rows, table, control = judge(only, args.scope if args.labelled else "")
    put = sum(1 for r in rows if r[7])
    knives = [r for r in rows if r[8]]
    print(f"candidates judged: {len(rows)} on {len(set(r[0] for r in rows))} shapes; put back {put} holes on "
          f"{len(table)} shapes; refused for room {sum(1 for r in rows if r[5] < ROOM)}, for grip "
          f"{sum(1 for r in rows if r[5] >= ROOM and r[6] > REACH)}; knife edges {len(knives)}")
    for r in knives:
        print(f"  knife edge: {r[1]} stud {r[2]} like {r[3]} at {r[4]}: room {_fmt(r[5])}, grip {_fmt(r[6])}")
    if args.report:
        with open(args.report, "w") as f:
            f.write("mesh\tpart\tstud\tlike\tx\ty\tz\troom\tgrip\tput_back\tknife\n")
            for m, p, k, j, at, room, grip, ok, kn in rows:
                f.write(f"{m}\t{p}\t{k}\t{j}\t{at[0]:g}\t{at[1]:g}\t{at[2]:g}\t{_fmt(room)}\t{_fmt(grip)}\t"
                        f"{int(ok)}\t{int(kn)}\n")
    if args.labelled:
        with open(args.labelled, "w") as f:
            f.write("mesh\tpart\thole\tx\ty\tz\troom\tgrip\n")
            for m, p, j, at, room, grip in control:
                f.write(f"{m}\t{p}\t{j}\t{at[0]:g}\t{at[1]:g}\t{at[2]:g}\t{_fmt(room)}\t{_fmt(grip)}\n")
        near_room = sum(1 for c in control if abs(c[4] - ROOM) < KNIFE)
        near_grip = sum(1 for c in control if abs(c[5] - REACH) < KNIFE)
        print(f"labelled holes measured: {len(control)}; within {KNIFE} of ROOM {near_room}, of REACH {near_grip}")
    if only:
        return 0
    text = table_text(table)
    if args.check:
        same = TABLE.exists() and TABLE.read_text() == text
        print("table: the generator's" if same else f"table: {TABLE} is not what the generator makes")
        return 0 if same and len(knives) <= KNIVES else 1
    if len(knives) > KNIVES:
        print(f"refused: {len(knives)} knife edges, more than the {KNIVES} the measured spread leaves")
        return 1
    TABLE.write_text(text)
    print(f"wrote {TABLE} ({len(text)} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
