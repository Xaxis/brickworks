"""longship: a Viking longship under full sail (viking1), built technique by technique. This file holds the hull.

**The hull as one sweep** (`hull_end`). A longship is read by one line: the sheer, low amidships, sweeping up into
the stem. The blockout's sides were deep slabs, and the lifeboat (showcase14) taught that a hull of stacked plates
reads blocky: its sheer is a staircase of plate ends. So the sides here are drawn in elevation, as SNOT panels whose
plates stand on edge with their studs outward, and every line on them is the slanted edge of a wedge plate:

- **Clinker strakes.** Four strakes above the waterline, each one plate prouder than the strake below, as real
  clinker laps the upper plank outside the lower: layer k covers strakes k..4, so strake k's face is layer k's face
  (tiled where whole), and its lower edge, the lap, stands 8 LDU proud of the strake under it. Only the topmost layer
  shows two edges (its lap and the sheer); the others' tops are hidden behind the layers over them, so they end in a
  staircase nobody sees.
- **Lines from wedges.** A strake's lap and the sheer are polylines on the panel's stud grid whose sloped runs are
  wedge plates' slanted edges (1/4: 41769a/41770a, 1/3: 43722a/43723a, 1/2: 24299/24307, as `WEDGES`), so every line
  is straight or a smooth chain of shallow angles, never a step. The sheer rises 0 -> 1/4 -> 1/3 -> 1/2, and the stem
  takes it on up (`stem`). Where a wedge's slanted edge crosses a cell the studs there stay bare: a row along the
  lap, as a real ship's rivets run along its laps.
- **The plan.** A flat panel cannot curve in plan, so each side is a chain of flat panels, the midbody, three of 4
  studs turning 4 degrees each, and the bow, every panel touching the next at its back face (`CONTACT`): the panels
  are a stack 40 LDU deep, and a joint of 4 degrees then opens 2.8 LDU at the top strake's face. (Touching 7 LDU
  out, the backs overlapped 0.5 LDU, and the strict check found the plates 2 LDU in each other.)
- **Scarfs, not a grid** (`scarfs`). With every strake ending at each joint the side read as stacked blocks, a
  seam straight through all four strakes every 4 studs (the lead, v6). So each joint is a scarf strake by strake:
  the odd strakes' faces run a stud on over the next panel, the even ones' a stud back over the last, each over a
  pocket left in the layer under it. A panel turned 4 degrees falls away under a face run on past its end (the hull
  is convex), so nothing collides; the seam moves a stud along, half a turn's panel from the strake over and under
  it, and the opening at the joint is covered. Each strake's tiles also keep off the joints of the strake under it.
- **Into the stem.** The panels converge on the stem at 16.26 degrees, and a layer further out reaches the stem's
  side further forward (1.37 studs a layer), so each layer ends at its own place: the strakes end on the stem one
  above and ahead of the other, as hood ends run up a stem's rabbet.
- **From the waterline up.** The thin sea hides the bottom, so the panels start at the waterline (`H0`), held on
  side studs of bricks (87087) at their ends, and on ribs of the same bricks where a panel is tall: inside the hull
  they read as a ship's frames. The bottom strake runs one row lower, to the ground (`WATERLINE_ROW`), so the hull's
  foot is one straight edge and covers the footing; the sea comes up over it.
- **The cutwater** (`stem`). The stem's fore edge is curved slopes stood on side studs, each a stud ahead of the
  one under it and rising into it: one curve from the ground past the sheer, where the dragon's neck takes over.
- **What holds it** (`hull_end`). A keel two studs wide runs the centre line from the midbody to the stem, a
  keelson over it breaking its joints. The midbody's first bricks stand on a plate across the keel; every other
  joint of a side is a 1 x 3 plate (and its twin under it, to the ground) under the bricks a stud either side of
  it, set along the chord between them (single studs, so any angle; the bricks stand 39.3 LDU apart, each end
  stud 0.4 LDU off, inside the 1 LDU a seat allows). Bricks at the cells either side of a joint would stand 1.9
  LDU in each other, and the links of a 3 stud panel's two ends would meet end to end at an angle, 1.4 LDU in
  each other: so the turns are 4 studs. The stem stands on 1 x 2 jumpers across the keel, one stud thick on the
  centre line.
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402

HULL = lib2.REDDISH_BROWN
# The panels' cell 0 is centred on a side stud of a brick standing on the keel's plate and one more (a link, the
# base). A side stud sits 10 LDU under its brick's top (a plate on it is flush with the top), so 16 + 24 - 10 = 30
# LDU up, and the row's foot 20.
H0 = 20.0
FOOT_Y = 2                    # plates up: the footing bricks' course (keel 0, base and links 1)
# Where two panels of a side touch, LDU out from their back faces (module docstring).
CONTACT = 0.0
STRAKES = 4
# The bottom strake runs a row under row 0, down to the ground: the hull's foot is one straight line and covers the
# footing and the links (the sea, 3 plates deep, comes up over it).
WATERLINE_ROW = -1

# Wedge plates by their outline on top, in studs in lib2's frame of the part (x, z), idealised to the lattice
# (24299's 0.925 is 1): the slanted edge is the one edge not along an axis. bench/results/viking1-2026-12-29/tools/
# outline.py reads them from the LDraw library, whose z is lib2's turned round (z -> -z): read as LDraw's, every
# wedge came out its mirror twin and the lines a saw's teeth (v1).
WEDGES = {
    '41769a': [(-1, -2), (0, 2), (1, 2), (1, -2)],
    '41770a': [(-1, 2), (0, 2), (1, -2), (-1, -2)],
    '43722a': [(-1, -1.5), (0, 1.5), (1, 1.5), (1, -1.5)],
    '43723a': [(-1, 1.5), (0, 1.5), (1, -1.5), (-1, -1.5)],
    '24299': [(-1, 1), (0, 1), (1, -1), (-1, -1)],
    '24307': [(-1, -1), (0, 1), (1, 1), (1, -1)],
}


# -- small geometry ---------------------------------------------------------------------------------------------
def _rot_pt(p: tuple, rot: int) -> tuple:
    """(x, z) turned as lib2.rot_y(rot) turns a part: what faced +z at rot 0 faces +x at rot 1."""
    x, z = p
    for _ in range(rot % 4):
        x, z = z, -x
    return (x, z)


def _clip(poly: list, x0: float, z0: float, x1: float, z1: float) -> list:
    """A convex polygon clipped to the box (Sutherland-Hodgman)."""
    def cut(pts, inside, inter):
        out = []
        for i, p in enumerate(pts):
            q = pts[i - 1]
            if inside(p):
                if not inside(q):
                    out.append(inter(q, p))
                out.append(p)
            elif inside(q):
                out.append(inter(q, p))
        return out

    def ix(a, b, x):
        t = (x - a[0]) / (b[0] - a[0])
        return (x, a[1] + t * (b[1] - a[1]))

    def iz(a, b, z):
        t = (z - a[1]) / (b[1] - a[1])
        return (a[0] + t * (b[0] - a[0]), z)
    pts = list(poly)
    for inside, inter in ((lambda p: p[0] >= x0, lambda a, b: ix(a, b, x0)),
                          (lambda p: p[0] <= x1, lambda a, b: ix(a, b, x1)),
                          (lambda p: p[1] >= z0, lambda a, b: iz(a, b, z0)),
                          (lambda p: p[1] <= z1, lambda a, b: iz(a, b, z1))):
        pts = cut(pts, inside, inter)
        if not pts:
            return []
    return pts


def _area(poly: list) -> float:
    return abs(sum(poly[i - 1][0] * poly[i][1] - poly[i][0] * poly[i - 1][1] for i in range(len(poly)))) / 2


def _cells_of(poly: list) -> dict:
    """{(i, j): covered fraction} for the unit cells a polygon covers."""
    xs = [p[0] for p in poly]
    zs = [p[1] for p in poly]
    out = {}
    for i in range(math.floor(min(xs)), math.ceil(max(xs))):
        for j in range(math.floor(min(zs)), math.ceil(max(zs))):
            c = _clip(poly, i, j, i + 1, j + 1)
            a = _area(c) if len(c) >= 3 else 0.0
            if a > 0.01:
                out[(i, j)] = a
    return out


def _inside(poly: list, p: tuple) -> bool:
    s = 0
    for i in range(len(poly)):
        a, b = poly[i - 1], poly[i]
        c = (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        if abs(c) < 1e-9:
            continue
        if s == 0:
            s = 1 if c > 0 else -1
        elif (c > 0) != (s > 0):
            return False
    return True


def wedge_for(a: tuple, b: tuple, body: tuple) -> tuple | None:
    """The wedge plate whose slanted edge runs a -> b (local studs (x, z)) with its body on the side of the point
    `body`: (part, rot, (X, Z) its body's low corner, its outline there), or None."""
    for part, outline in WEDGES.items():
        for rot in range(4):
            poly = [_rot_pt(p, rot) for p in outline]
            for i in range(len(poly)):
                p, q = poly[i - 1], poly[i]
                if abs(p[0] - q[0]) < 1e-9 or abs(p[1] - q[1]) < 1e-9:
                    continue
                for s, e in ((p, q), (q, p)):
                    t = (a[0] - s[0], a[1] - s[1])
                    if abs(e[0] + t[0] - b[0]) > 1e-6 or abs(e[1] + t[1] - b[1]) > 1e-6:
                        continue
                    placed = [(v[0] + t[0], v[1] + t[1]) for v in poly]
                    if _inside(placed, body):
                        X = min(v[0] for v in placed)
                        Z = min(v[1] for v in placed)
                        return part, rot, (X, Z), placed
    return None


# -- the curves of a panel ----------------------------------------------------------------------------------------
def at(line: list, u: float) -> float:
    """A polyline [(u, h), ...] at u (flat past its ends)."""
    if u <= line[0][0]:
        return line[0][1]
    for (u0, h0), (u1, h1) in zip(line, line[1:]):
        if u0 <= u <= u1:
            return h0 + (h1 - h0) * (u - u0) / (u1 - u0) if u1 > u0 else h1
    return line[-1][1]


def _lo_hi(line: list, u0: float, u1: float) -> tuple:
    vals = [at(line, u0), at(line, u1)] + [h for (u, h) in line if u0 < u < u1]
    return min(vals), max(vals)


# -- a panel ------------------------------------------------------------------------------------------------------
class Frame:
    """A flat panel's place: its back face's point at u = 0 and the waterline row's foot (H0 up), the unit vector
    along it (e_u) and out of the hull (e_n), both level. Parts are built on a local Model whose x runs along u,
    y out (plates: studs outward) and z up or down (whichever keeps the turn a turn), then set in the world."""

    def __init__(self, origin: tuple, e_u: tuple, e_n: tuple):
        self.o, self.e_u, self.e_n = origin, e_u, e_n
        c = _cross(e_u, e_n)
        self.zs = 1 if c[1] > 0 else -1        # local z -> world up (+1) or down (-1)
        self.R = _cols(e_u, e_n, c)

    def cell_z(self, h: int) -> int:
        return h if self.zs > 0 else -h - 1

    def loc(self, u: float, h: float) -> tuple:
        return (u, h if self.zs > 0 else -h)

    def place(self, world: Model, local: Model, note_prefix: str = '') -> list:
        idx = []
        for p in local.parts:
            o = lib2.apply(self.R, p['origin'])
            idx.append(world.add_at(p['part'], p['colour'], (o[0] + self.o[0], o[1] + self.o[1], o[2] + self.o[2]),
                                    lib2.mul(self.R, p['M']), note_prefix + p['note'], check=False))
        return idx


def _cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def _cols(a, b, c):
    return tuple(tuple((a, b, c)[j][i] for j in range(3)) for i in range(3))


PLATE_ALONG = {12: '60479', 10: '4477', 8: '3460', 6: '3666', 4: '3710', 3: '3623', 2: '3023b', 1: '3024'}
PLATE2_ALONG = {12: '2445', 10: '3832', 8: '3034', 6: '3795', 4: '3020', 3: '3021', 2: '3022'}


def _runs(xs: list) -> list:
    out, start = [], None
    xs = sorted(xs)
    for i, a in enumerate(xs):
        if start is None:
            start = a
        if i == len(xs) - 1 or xs[i + 1] != a + 1:
            out.append((start, a + 1))
            start = None
    return out


TILE_ALONG = {8: '4162', 6: '6636', 4: '2431', 3: '63864', 2: '3069b', 1: '3070b'}
TILE2_ALONG = {4: '87079', 2: '3068b'}


def _rows(local: Model, cells: set, y: int, colour, rng: random.Random, avoid: set, note: str, pair: int | None = 0,
          table: dict = PLATE_ALONG, occ: list | None = None, table2: dict = None) -> set:
    """Plates along x over the cells: two rows at a time where both are there (2 x n plates, `table2`; rows paired
    from z = pair mod 2, so a panel's layers pair them out of step and every row is tied to the next through the
    depth; pair None: none), a stud wide (`table`) where one is alone; each run cut with its joints off the x
    positions in avoid where it can (the layer behind's joints and where it ends: a running bond through the panel).
    Each part laid is noted in occ as (index, y, cells, cells). Returns the joints laid."""
    joints = set()
    left = set(cells)
    table2 = PLATE2_ALONG if table2 is None else table2

    def lay(tab, z, x0, x1, rows=1):
        sizes = [n for n, p in tab.items() if lib2.made_in(p, colour)] + ([1] if rows == 2 else [])
        pieces = lib2.split(x1 - x0, sizes, rng, avoid={a - x0 for a in avoid if x0 < a < x1})
        x = x0
        for p in pieces:
            if rows == 2 and p == 1:
                # one column of two rows: the 1 x 2 turned up the panel
                local.add(table[2], colour, x, y, z, 1, note=note)
            else:
                local.add(tab[p], colour, x, y, z, 0, note=note)
            if occ is not None:
                cs = {(xx, z + r) for xx in range(x, x + p) for r in range(rows)}
                occ.append((len(local.parts) - 1, y, cs, cs))
            x += p
            if x < x1:
                joints.add(x)
    for z in sorted({c[1] for c in cells}):
        if pair is None or (z - pair) % 2:
            continue
        both = [c[0] for c in left if c[1] == z and (c[0], z + 1) in left]
        for x0, x1 in _runs(both):
            lay(table2, z, x0, x1, rows=2)
            for x in range(x0, x1):
                left -= {(x, z), (x, z + 1)}
    for z in sorted({c[1] for c in left}):
        for x0, x1 in _runs([c[0] for c in left if c[1] == z]):
            lay(table, z, x0, x1)
    return joints


def _drop_unheld(local: Model, occ: list, seeds: set, info: dict) -> int:
    """A panel's parts joined by no stud to what holds it (seeds: layer 0's cells on the footing's studs; parts in
    neighbouring layers join where they share a whole cell): those a part over them hides entirely are dropped
    (strakes' tops near the stem, where the layer behind has ended and the row runs no further aft), the rest
    reported in info['problems']. Returns how many were dropped."""
    by = {}
    for i, (_, y, conn, _a) in enumerate(occ):
        for c in conn:
            by.setdefault((y, c), []).append(i)
    parent = list(range(len(occ)))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    for i, (_, y, conn, _a) in enumerate(occ):
        for c in conn:
            for j in by.get((y + 1, c), []):
                parent[find(i)] = find(j)
    roots = {find(i) for i, (_, y, conn, _a) in enumerate(occ) if y == 0 and conn & seeds}
    over = {(y, c) for (_, y, _c, alls) in occ for c in alls}
    drop = []
    for i, (pi, y, conn, alls) in enumerate(occ):
        if find(i) in roots:
            continue
        if all((y + 1, c) in over for c in alls):
            drop.append(pi)
        else:
            info['problems'].append(f"unheld {local.parts[pi]['part']} in layer {y} at {sorted(alls)[:4]}")
    for pi in sorted(drop, reverse=True):
        del local.parts[pi]
    return len(drop)


def panel(world: Model, fr: Frame, length: int, laps: list, sheer: list, ends: list, rng: random.Random,
          colour=HULL, note='strake', held=(), tries: int = 80, over=None) -> dict:
    """One flat clinker panel: `laps` [L1 .. L(n-1)] and `sheer` are polylines [(u, h), ...] in studs over the
    panel (u from its aft end, h rows of 20 LDU up from the waterline row's foot); layer k (0..n-1) covers strakes
    k+1..n from its lap (the waterline for k = 0) up, the top layer to the sheer, the rest to the last whole row
    under it; `ends[k]` is where layer k ends forward (u); held: the (u, h) cells the footing's studs hold.
    Near the stem a row can begin where the layer behind has ended, held only through a two-row plate in a layer
    over it: the rows' pairings (per layer, and the face tiles') and the joints are tried until every part is held
    (or the try with fewest unheld is kept, and they are reported). over: its scarfs (`scarfs`). Returns
    {'wedges': n, 'plates': n, 'tiles': n, 'bare': cells whose studs stay bare, 'dropped': hidden parts held by
    nothing, left out, 'tries': n, 'problems': [...]}."""
    n = len(laps) + 1
    best = None
    for t in range(tries):
        r = random.Random(rng.random())
        pairs = [k % 2 for k in range(n)] if t == 0 else [r.choice((0, 1)) for _ in range(n)]
        tile_pair = None if t == 0 else r.choice((None, 0, 1))
        local, info = _panel_try(fr, length, laps, sheer, ends, r, colour, note, held, pairs, tile_pair, over or {})
        unheld = sum(1 for p in info['problems'] if p.startswith('unheld'))
        if best is None or unheld < best[0]:
            best = (unheld, local, info, t + 1)
        if not unheld:
            break
    unheld, local, info, info['tries'] = best
    fr.place(world, local)
    return info


def scarfs(i: int, last: int, n: int = STRAKES) -> dict:
    """Where panel i of a side's chain (0 .. last) laps its neighbours: every joint is a scarf, strake by strake,
    so no seam runs more than one strake deep. The odd strakes' face runs a stud on over the next panel ('fore'),
    the even ones' back over the last ('aft'); the stud it covers ('cut0' / 'cutL', its first or last) is left
    out of that strake's face and of the layer under it, a pocket the overhanging face spans (a panel turned 4
    degrees from it falls away under it, so nothing of it rises into the face, and its studs are kept clear)."""
    odd = {s for s in range(1, n + 1) if s % 2}
    even = set(range(1, n + 1)) - odd
    return {'fore': odd if i < last else set(), 'cutL': even if i < last else set(),
            'aft': even if i > 0 else set(), 'cut0': odd if i > 0 else set()}


def _strake_rows(lo_line: list, hi_line: list, u: int) -> range:
    lo = _lo_hi(lo_line, u, u + 1)[1]
    hi = _lo_hi(hi_line, u, u + 1)[0]
    return range(math.ceil(lo - 1e-9), math.floor(hi + 1e-9))


def _panel_try(fr: Frame, length: int, laps: list, sheer: list, ends: list, rng: random.Random, colour, note: str,
               held, pairs: list, tile_pair, over: dict) -> tuple:
    """One try at a panel (`panel`): returns (local model, info)."""
    n = len(laps) + 1
    bottoms = [[(0, WATERLINE_ROW), (length, WATERLINE_ROW)]] + laps
    local = Model('panel')
    info = {'wedges': 0, 'plates': 0, 'tiles': 0, 'bare': 0, 'problems': []}
    whole_by_layer = []
    joints_below = {}
    occ = []
    for k in range(n):
        end = ends[k]
        bot = bottoms[k]
        top_line = sheer if k == n - 1 else None
        used = set()
        # the pockets under a neighbour's scarf: strake k+1's rows, in the stud it covers
        s = k + 1
        upper = laps[k] if k < n - 1 else sheer
        pocket = {(u, h) for u in ([0] if s in over.get('cut0', ()) else []) +
                  ([length - 1] if s in over.get('cutL', ()) else []) for h in _strake_rows(bot, upper, u)}
        # the slanted runs of its lap (body above) and, for the top layer, of the sheer (body below)
        runs = [(a, b, +1) for a, b in zip(bot, bot[1:]) if a[1] != b[1] and b[0] <= end]
        if top_line:
            runs += [(a, b, -1) for a, b in zip(top_line, top_line[1:]) if a[1] != b[1] and b[0] <= end]
        for (a, b, side) in runs:
            mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
            body = fr.loc(mid[0], mid[1] + side * 0.2)
            w = wedge_for(fr.loc(*a), fr.loc(*b), body)
            if w is None:
                info['problems'].append(f'no wedge for {a}->{b}')
                continue
            part, rot, (X, Z), poly = w
            cells = _cells_of(poly)
            clash = set(cells) & used
            if clash:
                info['problems'].append(f'wedge {a}->{b} over {sorted(clash)}')
            used |= set(cells)
            local.add(part, colour, X, k, Z, rot, note=f'{note} {k + 1} lap' if side > 0 else f'{note} sheer')
            occ.append((len(local.parts) - 1, k, {c for c, f in cells.items() if f >= 0.99}, set(cells)))
            info['wedges'] += 1
            info['bare'] += sum(1 for c, f in cells.items() if f < 0.99)
        # the whole cells left: plates
        cells = set()
        whole = set()
        for u in range(0, end):
            lo = _lo_hi(bot, u, u + 1)[1]
            if top_line:
                hi = _lo_hi(top_line, u, u + 1)[0]
            else:
                hi = math.floor(_lo_hi(sheer, u, u + 1)[0])
            for h in range(math.ceil(lo - 1e-9), math.floor(hi + 1e-9)):
                if (u, h) in pocket:
                    continue
                c = (u, fr.cell_z(h))
                whole.add((u, h))
                if c not in used:
                    cells.add(c)
        before = local.count()
        # no joint from where the layer behind ends on: what reaches past it is held by the same piece's studs behind
        avoid = set(range(ends[k - 1], end + 1)) if k else set()
        avoid |= joints_below.get(k - 1, set())
        joints_below[k] = _rows(local, cells, k, colour, rng, avoid, f'{note} {k + 1}', pair=pairs[k], occ=occ)
        info['plates'] += local.count() - before
        whole_by_layer.append(whole | {(c[0], c[1] if fr.zs > 0 else -c[1] - 1) for c in used})
    # the faces: strake s's whole cells on layer s-1, where layer s does not cover them
    face_joints = {}
    for s in range(1, n + 1):
        lo_line = bottoms[s - 1]
        hi_line = laps[s - 1] if s < n else sheer
        cells = set()
        for u in range(0, ends[s - 1]):
            lo = _lo_hi(lo_line, u, u + 1)[1]
            hi = _lo_hi(hi_line, u, u + 1)[0]
            for h in range(math.ceil(lo - 1e-9), math.floor(hi + 1e-9)):
                if (u, h) in whole_by_layer[s - 1]:
                    cells.add((u, fr.cell_z(h)))
        # its scarfs: a stud on over the next panel or back over the last, in the rows it has at that end; the
        # piece reaching over is kept whole for two studs behind it (no joint there), so two studs hold it
        avoid = set(joints_below.get(s - 1, set()))
        reach = []
        if s in over.get('fore', ()):
            reach += [(length, h) for h in _strake_rows(lo_line, hi_line, length - 1)]
            avoid |= {length - 1, length}
        if s in over.get('aft', ()):
            reach += [(-1, h) for h in _strake_rows(lo_line, hi_line, 0)]
            avoid |= {0, 1}
        cells |= {(u, fr.cell_z(h)) for u, h in reach}
        before = local.count()
        # breaking the joints of the layer under them, the tiles tie its plates end to end along each row; and off
        # the joints of the strake under it, so no seam runs two strakes deep
        avoid |= face_joints.get(s - 1, set())
        face_joints[s] = _rows(local, cells, s, colour, rng, avoid, f'{note} {s} face', pair=tile_pair,
                               table=TILE_ALONG, occ=occ, table2=TILE2_ALONG)
        info['tiles'] += local.count() - before
        for _, y, conn, _a in occ[-(local.count() - before) or len(occ):]:
            over_cells = {c for c in conn if c[0] in (-1, length)}
            if over_cells and len({c[0] for c in conn if 0 <= c[0] < length}) < 2:
                info['problems'].append(f'scarf of strake {s} held by one stud at {sorted(conn)[:3]}')
    info['dropped'] = _drop_unheld(local, occ, {(u, fr.cell_z(h)) for u, h in held}, info)
    info['problems'] += local.problems
    return local, info


# -- the hull's plan ---------------------------------------------------------------------------------------------
def side_frames(side: int, x0: float, z_inner: float, segs: list) -> list:
    """The frames of one side's chain of panels: segs [(degrees turned in toward the bow, length studs)], from
    x0 (LDU) aft, z_inner the back faces' half-beam (LDU) at the first; side +1 starboard (+z), -1 port. Each
    panel starts where the last one ended on the line CONTACT LDU out from the backs."""
    out = []
    a = (x0, 0.0, side * (z_inner + CONTACT))
    for deg, length in segs:
        t = math.radians(deg)
        e_u = (math.cos(t), 0.0, -side * math.sin(t))
        e_n = (math.sin(t), 0.0, side * math.cos(t))
        o = (a[0] - CONTACT * e_n[0], H0, a[2] - CONTACT * e_n[2])
        out.append((Frame(o, e_u, e_n), length, deg))
        a = (a[0] + length * STUD * e_u[0], 0.0, a[2] + length * STUD * e_u[2])
    return out


def foot_at(fr: Frame, u: int) -> tuple:
    """Where the footing brick under panel cell u stands: its centre (x, z) in LDU, 10 LDU behind the back face."""
    c = (u + 0.5) * STUD
    return (fr.o[0] + c * fr.e_u[0] - 10 * fr.e_n[0], fr.o[2] + c * fr.e_u[2] - 10 * fr.e_n[2])


def footing(world: Model, fr: Frame, cells_u: list, rib_rows: dict, rng: random.Random, colour=HULL,
            floored=(), linked=()) -> int:
    """What holds a panel: at each u in cells_u a brick with a stud on its outer side (87087), the stud in the
    panel's row 0, on a one-plate spacer unless u is in floored (it stands on a link or the base); and where
    rib_rows[u] = rows, a rib up the back of the panel: two plates and another such brick for each further row pair
    (a stud every second row, 40 LDU), the two plates left out where u is in linked (a joint's links are laid
    there instead, `joint_rib`). Built on a local Model turned so +z is out of the hull, then set in the world
    under the panel. Returns parts laid."""
    a = _cross((0.0, 1.0, 0.0), fr.e_n)
    xs = 1 if sum(a[i] * fr.e_u[i] for i in range(3)) > 0 else -1
    R = _cols(a, (0.0, 1.0, 0.0), fr.e_n)
    local = Model('footing')
    for u in cells_u:
        x = u if xs > 0 else -u - 1
        if u not in floored:
            local.add('3024', colour, x, FOOT_Y - 1, -1, 0, note='floor')
            local.add('3024', colour, x, FOOT_Y - 2, -1, 0, note='floor')
        local.add('87087', colour, x, FOOT_Y, -1, 0, note='rib')
        y = FOOT_Y + 3
        for _ in range(rib_rows.get(u, 0)):
            if u not in linked:
                local.add('3024', colour, x, y, -1, 0, note='rib')
                local.add('3024', colour, x, y + 1, -1, 0, note='rib')
            local.add('87087', colour, x, y + 2, -1, 0, note='rib')
            y += 5
    o = (fr.o[0], 0.0, fr.o[2])
    for p in local.parts:
        v = lib2.apply(R, p['origin'])
        world.add_at(p['part'], p['colour'], (v[0] + o[0], v[1] + o[1], v[2] + o[2]), lib2.mul(R, p['M']),
                     p['note'], check=False)
    return local.count()


# -- the bow end --------------------------------------------------------------------------------------------------
MID = 6                       # studs of midbody shown
TURNS = [(4, 4), (8, 4), (12, 4)]
BOW_DEG = 16.26               # atan(7/24)
STEM_HALF = 10.0              # the stem is a stud thick on the centre line
# The back faces' half-beam at the midbody, LDU: its first footing bricks then stand 90 LDU out, on the studs of a
# 1 x 10 plate across the keel.
Z_INNER = 100.0
# where the bow panel's back face meets the stem's side, studs along it: what the turns leave of Z_INNER (10.1)
BOW_REACH = (Z_INNER - STEM_HALF - sum(STUD * l * math.sin(math.radians(d)) for d, l in TURNS)) / (
    STUD * math.sin(math.radians(BOW_DEG)))
# the bow panel's lines (u from its aft end, rows): the sheer 0 -> 1/4 -> 1/3 -> 1/2, the laps rising later and
# less, the top strake widening to the stem (it needs three rows where both its edges slope: a wedge's slanted run
# takes a row and its whole row another). Its layers end at 10, 11, 12, 14 (`_layer_ends`).
BOW = {
    'sheer': [(0, 4), (1, 4), (5, 5), (8, 6), (10, 7), (12, 8), (14, 9)],
    'laps': [[(0, 1), (5, 1), (9, 2), (11, 3)],
             [(0, 2), (6, 2), (10, 3), (12, 4)],
             [(0, 3), (8, 3), (11, 4), (13, 5)]],
}
BOW_LEN = 14


def _layer_ends(reach: float, deg: float) -> list:
    """Where each layer of a panel meeting the stem at deg ends, its back face meeting the stem's side at reach
    (studs): a layer d LDU out reaches the stem's side d / tan(deg) further on (module docstring), cut to whole
    studs."""
    t = math.tan(math.radians(deg))
    return [math.floor(reach + PLATE * k / t / STUD + 1e-6) for k in range(STRAKES)]


# The plates (y) a joint's links are laid at: under the footing bricks (and the twin under them, to the ground: the
# sides stand on their links, not hung from the keel), between the bricks of the joint's two ribs, and over their
# tops: so a line across the joint is crossed every three plates or less (check_design's seam rule).
LINK_YS = (FOOT_Y - 1, FOOT_Y - 2, FOOT_Y + 3, FOOT_Y + 4, FOOT_Y + 8)


def link(m: Model, a: tuple, b: tuple, colour=HULL, ys=LINK_YS) -> float:
    """1 x n plates at ys under, between and over the bricks of ribs standing at a and b ((x, z) LDU), set along
    the chord between them, a stud of each end on each. Returns the distance less the plate's (each stud is off by
    half of it)."""
    dx, dz = b[0] - a[0], b[1] - a[1]
    d = math.hypot(dx, dz)
    n = round(d / STUD) + 1
    ux, uz = dx / d, dz / d
    R = _cols((ux, 0.0, uz), (0.0, 1.0, 0.0), (-uz, 0.0, ux))
    mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
    local = Model('link')
    for y in ys:
        local.add(PLATE_ALONG[n], colour, -n / 2, y, -0.5, 0, note='joint link')
    for p in local.parts:
        v = lib2.apply(R, p['origin'])
        m.add_at(p['part'], p['colour'], (v[0] + mid[0], v[1], v[2] + mid[1]), lib2.mul(R, p['M']), p['note'],
                 check=False)
    return d - (n - 1) * STUD


def hull_end(m: Model, x0: float, rng: random.Random, sides=(1, -1)) -> dict:
    """The bow end of the hull from MID studs of midbody to the stem, both sides, with what holds it (module
    docstring). x0 (LDU, on the stud lattice) is the midbody's aft end. Returns per-panel infos, the joint links'
    spans and the stem's foot: {'panels', 'links', 'stem_x': LDU where the backs meet the stem's sides, 'problems'}."""
    info = {'panels': [], 'links': [], 'problems': []}
    segs = [(0, MID)] + TURNS + [(BOW_DEG, BOW_LEN)]
    stem_x = None
    for side in sides:
        frames = side_frames(side, x0, Z_INNER, segs)
        for i, (fr, length, deg) in enumerate(frames):
            last = i == len(frames) - 1
            if last:
                ends = _layer_ends(BOW_REACH, deg)
                lines = BOW
            else:
                ends = [length] * STRAKES
                lines = {'laps': [[(0, h), (length, h)] for h in (1, 2, 3)], 'sheer': [(0, 4), (length, 4)]}
            # the footing: a brick at each end (on the base or a joint's link), and in the bow ribs where it is tall.
            # After a joint the first brick stands a stud in (either side of a turn of 4 degrees two bricks would
            # stand 1.9 LDU in each other), so the links are 1 x 3s; the bow's ribs stand clear of the keelson.
            # Each brick by a joint is a rib two bricks tall, the joint's links between and over them.
            if last:
                feet, linked = [1, 3], {1}
            elif i == 0:
                feet, linked = [0, length - 1], {length - 1}
            else:
                feet, linked = [1, length - 1], {1, length - 1}
            ribs = {u: 1 for u in feet if u in linked or last}
            floored = linked | ({0} if i == 0 else set())
            held = {(u, 2 * r) for u in feet for r in range(ribs.get(u, 0) + 1)}
            pi = panel(m, fr, length, lines['laps'], lines['sheer'], ends, rng, note='strake', held=held,
                       over=scarfs(i, len(frames) - 1))
            pi['deg'] = deg
            info['panels'].append(pi)
            info['problems'] += pi['problems']
            footing(m, fr, feet, ribs, rng, floored=floored, linked=linked)
            if last and side == sides[0]:
                stem_x = fr.o[0] + BOW_REACH * STUD * fr.e_u[0]
        for (fa, la, _), (fb, _, _) in zip(frames, frames[1:]):
            info['links'].append(link(m, foot_at(fa, la - 1), foot_at(fb, 1)))
    info['stem_x'] = stem_x
    return info


def keel(m: Model, x0: int, end: int, rng: random.Random, colour=HULL) -> dict:
    """The keel (y 0, two studs wide on the centre line) from x0 to `end` (studs), where the bow panels' backs come
    within its half-width (`keel_end`); the base across it at x0 under the midbody's first footing bricks (a 1 x
    10: its studs 90 LDU out); a keelson (y 1) breaking the keel's joints from the base to two studs short of its
    end; and over those two, 1 x 2 jumpers under the stem (one stud thick on the centre line, so its studs fall
    between the keel's). Returns {'keel_joints', 'parts'}."""
    n0 = m.count()
    sizes = [n for n, p in PLATE2_ALONG.items() if lib2.made_in(p, colour)]
    pieces = lib2.split(end - x0, sizes, rng, avoid={1, end - 2 - x0})
    x, joints = x0, set()
    for p in pieces:
        m.add(PLATE2_ALONG[p], colour, x, 0, -1, 0, note='keel')
        x += p
        joints.add(x)
    joints.discard(end)
    m.add('4477', colour, x0, 1, -5, 1, note='base')
    for z in (-5, 1):
        m.add('3710', colour, x0, 0, z, 1, note='base')
    pieces = lib2.split(end - 2 - x0 - 1, sizes, rng, avoid={j - x0 - 1 for j in joints})
    x = x0 + 1
    for p in pieces:
        m.add(PLATE2_ALONG[p], colour, x, 1, -1, 0, note='keelson')
        x += p
    for x in (end - 2, end - 1):
        m.add('3794b', colour, x, 1, -1, 1, note='stem jumper')
    return {'keel_joints': joints, 'parts': m.count() - n0}


def keel_end(stem_x: float) -> int:
    """Where the keel (two studs wide) must end, studs: the bow panels' backs, meeting the stem's sides at stem_x
    (LDU), are 20 LDU off the centre line BOW_DEG back from there; their bottom rows reach the ground."""
    return math.floor((stem_x - (STUD - STEM_HALF) / math.tan(math.radians(BOW_DEG))) / STUD)


# -- the stem -----------------------------------------------------------------------------------------------------
# The stem stands one stud thick on the centre line, in courses of a brick and two plates (40 LDU: so the side studs
# of its fore bricks fall every second row of the panels' lattice). Where the keel ends it runs on down to the
# ground on two plates of its own, between the bow panels' bottom rows.
# The cutwater: from the ground up, segments each a stud ahead of the one under it, each a curved slope standing on
# side studs (87087) of the stem's fore bricks, thin end down and thick end up: 4 LDU proud of the stem's face at
# its foot, 24 at its head, so each rises into the next (whose foot is 20 + 4 out). One curve, raked forward a stud
# in 6 rows, no step and no stair. Segments start and end on the courses' 40 LDU, so a curved slope is 2, 4 or 6
# rows long and rests on 1, 2 or 3 side studs. Only the 6 x 1 (42022) will do: the 4 x 1 (61678) and 3 x 1 (50950)
# are cut away under their thick end (16 and 8 LDU, an arch), and stood on a face that arch is a hole through the
# stem (v7's render).
# The strakes end (outer corners, LDU along x and up) at 554 up to 70 (strake 1), 575 (strake 2), 597 from 100
# (strake 3) and 637 from 140 to the sheer's end at 200 (strake 4): the cutwater (taken as its chord, 4 -> 24 LDU
# proud; the curve bulges ahead of it) stands ahead of them all with its foot at STEM_FORE.
STEM_FORE = 31                          # studs from the midbody's aft end: the stem's face at the ground
CUTWATER = [(0, '42022'), (1, '42022')]     # (studs ahead of STEM_FORE, curved slope), from the ground
CURVED_ROWS = {'42022': 6}
CURVED_PROUD = (4.0, 24.0)              # LDU proud of its base at its thin end and at its thick end
# each course's aft end, studs from the keel's end: over the jumpers, then inside the hull, then above the sheer;
# the ledge each step leaves on the course under it is tiled
COURSE_AFT = [-2, -1, 0, 2, 3, 6]
STEM_PARTS = {1: '3005', 2: '3004', 3: '3622', 4: '3010', 6: '3009', 8: '3008'}


def cutwater(stem_fore: int = STEM_FORE) -> list:
    """The cutwater's segments: [(y0, y1 LDU, base x LDU, part)], from the ground up."""
    out, y = [], 0.0
    for off, part in CUTWATER:
        h = CURVED_ROWS[part] * STUD
        out.append((y, y + h, (stem_fore + off) * STUD, part))
        y += h
    return out


def _fore_at(segs: list, y: float) -> int:
    """The stem's face (studs) at height y: its segment's base, a stud on over the cutwater's head."""
    for y0, y1, base, _ in segs:
        if y0 <= y < y1:
            return round(base / STUD)
    return round(segs[-1][2] / STUD) + 1


def stem(m: Model, keel_end: int, rng: random.Random, colour=HULL, stem_fore: int = STEM_FORE,
         avoid=frozenset()) -> dict:
    """The stem (comment above): its own two plates from the keel's end to its face, its courses from the jumpers
    up, a side-stud brick at each course's fore end carrying the cutwater's curved slopes. avoid: x (studs) its
    first course keeps its joints off (the keel's). Returns {'parts', 'cutwater': `cutwater()`, 'top': LDU}."""
    n0 = m.count()
    segs = cutwater(stem_fore)
    for y in (0, 1):
        x = keel_end
        for p in lib2.split(stem_fore - keel_end, [n for n in PLATE_ALONG if n <= 6], rng):
            m.add(PLATE_ALONG[p], colour, x, y, -0.5, 0, note='stem foot')
            x += p
    sizes = [n for n, p in PLATE_ALONG.items() if lib2.made_in(p, colour)]
    below = set(avoid)
    for c, a_off in enumerate(COURSE_AFT):
        a = keel_end + a_off
        yb = FOOT_Y + 5 * c
        f = _fore_at(segs, yb * PLATE + 1)
        ledge = a_off - COURSE_AFT[c - 1] if c else 0
        if ledge > 0:
            m.add(TILE_ALONG[ledge], colour, a - ledge, yb, -0.5, 0, note='stem aft')
        held = f - 1 if yb * PLATE < segs[-1][1] else f
        joints = set()
        x = a
        for p in lib2.split(held - a, list(STEM_PARTS), rng, avoid={j - a for j in below if a < j < held}):
            m.add(STEM_PARTS[p], colour, x, yb, -0.5, 0, note='stem')
            x += p
            joints.add(x)
        if held < f:
            m.add('87087', colour, held, yb, -0.5, 1, note='stem cutwater stud')
        for dy in (3, 4):
            fp = _fore_at(segs, (yb + dy) * PLATE + 1)
            x, pj = a, set()
            for p in lib2.split(fp - a, sizes, rng, avoid={j - a for j in joints if a < j < fp}):
                m.add(PLATE_ALONG[p], colour, x, yb + dy, -0.5, 0, note='stem')
                x += p
                pj.add(x)
            joints = pj
        below = joints
    # the cutwater: each curved slope's foot (lib2 -y) on the stem's face, its length up, its thick end at the top;
    # the two studs on that end's flat face forward under a 1 x 2 tile, a scarf's lap where the next one starts
    M = ((0, 1, 0), (0, 0, -1), (-1, 0, 0))
    T = ((0, 1, 0), (1, 0, 0), (0, 0, -1))
    for y0, y1, base, part in segs:
        m.add_at(part, colour, (base + 24.0, y0 + lib2.body(part)[5], 0.0), M, 'stem cutwater', check=False)
        m.add_at('3069b', colour, (base + 32.0, y1 - 20.0, 0.0), T, 'stem cutwater cap', check=False)
    return {'parts': m.count() - n0, 'cutwater': segs, 'top': (FOOT_Y + 5 * len(COURSE_AFT)) * PLATE}


# -- the module ---------------------------------------------------------------------------------------------------
def turned(m: Model, deg: float, name: str | None = None) -> Model:
    """The model turned deg about the upright through the origin (the Hero looks from -x, +z: a bow built toward +x
    is turned 180 to face it)."""
    R = lib2.yaw(deg)
    out = Model(name or m.name)
    for p in m.parts:
        out.add_at(p['part'], p['colour'], lib2.apply(R, p['origin']), lib2.mul(R, p['M']), p['note'], check=False)
    out.problems = list(m.problems)
    return out


def module(seed: int = 7) -> tuple:
    """The hull technique at full size: MID studs of midbody and the bow end to the stem, both sides, on the ground
    (the sea comes with STAGE2), turned so the bow faces the Hero. Returns (model, info)."""
    rng = random.Random(seed)
    m = Model('longship hull, bow end')
    info = hull_end(m, 0.0, rng)
    info['keel_end'] = keel_end(info['stem_x'])
    info['keel'] = keel(m, 0, info['keel_end'], rng)
    info['stem'] = stem(m, info['keel_end'], rng, avoid=info['keel']['keel_joints'])
    info['problems'] += m.problems
    return turned(m, 180), info


if __name__ == '__main__':
    out = Path(sys.argv[1] if len(sys.argv) > 1 else 'longship_hull.ldr')
    m, info = module()
    m.write_ldr(out)
    print(out, m.count(), 'parts;', len(info['problems']), 'problems')
    for p in info['problems'][:20]:
        print('  ', p)
    for p in info['panels']:
        print('   panel', p['deg'], {k: v for k, v in p.items() if k not in ('problems', 'deg')})
