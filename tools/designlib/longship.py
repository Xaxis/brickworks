"""longship: a Viking longship under full sail (viking1), built technique by technique: the hull (below), the
dragon and the sternpost's tail, the gunwale's shield rack and the oar trees, the mast in its fish with the yard
and the bellied sail, and the crew (each in its section further down).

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
- **The plan.** A flat panel cannot curve in plan, so each side is a chain of flat panels, the midbody, two of 6
  studs turning 5.42 degrees each, and the bow, every panel touching the next at its back face (`CONTACT`): the
  panels are a stack 40 LDU deep, and a joint of 5.42 degrees then opens 3.8 LDU at the top strake's face.
  (Touching 7 LDU out, the backs overlapped, and the strict check found the plates 2 LDU in each other.)
- **Long planks, scarfed** (`scarfs`, `_long_split`). With every strake ending at each joint the side read as
  stacked blocks (v6), and with short planks in running bond as a brick wall (v9: "masonry"). So a strake's face
  is the longest tiles there are (1 x 8), each strake's joints kept off the strake's under it, and every joint of
  the panels is a scarf strake by strake: the odd strakes' faces run a stud on over the next panel, the even ones'
  a stud back over the last, each over a pocket left in the layer under it. A panel turned 5.42 degrees falls away
  under a face run on past its end (the hull is convex), so nothing collides; the seam moves a stud along, and the
  opening at the joint is covered. Amidships a strake is 1 x 8s end to end; each 6 stud turn is one plank.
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
  it, set along the chord between them (single studs, so any angle; the bricks stand 39 LDU apart, each end stud
  0.5 LDU off, inside the 1 LDU a seat allows). Bricks at the cells either side of a joint would stand 1.9 LDU in
  each other, and the links of a 3 stud panel's two ends would meet end to end at an angle, 1.4 LDU in each
  other: so a turn is 4 studs or more. The stem stands on 1 x 2 jumpers across the keel, one stud thick on the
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


def _long_split(n: int, sizes: list, avoid: set) -> list:
    """n studs as the fewest pieces from sizes with the fewest joints on avoid (joints first): a plank as long as
    the catalogue makes it, its scarfs off the ones beside it."""
    best = {0: (0, 0, [])}
    for at in range(n):
        if at not in best:
            continue
        bad, count, pieces = best[at]
        for k in sorted(set(sizes), reverse=True):
            to = at + k
            if to > n:
                continue
            cost = (bad + (1 if to < n and to in avoid else 0), count + 1, pieces + [k])
            if to not in best or cost[:2] < best[to][:2]:
                best[to] = cost
    return best[n][2]


def _rows(local: Model, cells: set, y: int, colour, rng: random.Random, avoid: set, note: str, pair: int | None = 0,
          table: dict = PLATE_ALONG, occ: list | None = None, table2: dict = None, longest: bool = False) -> set:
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
        av = {a - x0 for a in avoid if x0 < a < x1}
        pieces = _long_split(x1 - x0, sizes, av) if longest else lib2.split(x1 - x0, sizes, rng, avoid=av)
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
          colour=HULL, note='strake', held=(), tries: int = 80, over=None, tile_pairs=(None, 0, 1)) -> dict:
    """One flat clinker panel: `laps` [L1 .. L(n-1)] and `sheer` are polylines [(u, h), ...] in studs over the
    panel (u from its aft end, h rows of 20 LDU up from the waterline row's foot); layer k (0..n-1) covers strakes
    k+1..n from its lap (the waterline for k = 0) up, the top layer to the sheer, the rest to the last whole row
    under it; `ends[k]` is where layer k ends forward (u); held: the (u, h) cells the footing's studs hold.
    Near the stem a row can begin where the layer behind has ended, held only through a two-row plate in a layer
    over it: the rows' pairings (per layer, and the face tiles') and the joints are tried until every part is held
    (or the try with fewest unheld is kept, and they are reported). over: its scarfs (`scarfs`). Returns
    tile_pairs: the face tiles' pairings to try (None: a stud wide, the longest planks; only the bow needs 2 x n
    tiles to hold its rows). Returns {'wedges': n, 'plates': n, 'tiles': n, 'bare': cells whose studs stay bare,
    'dropped': hidden parts held by nothing, left out, 'tries': n, 'problems': [...]}."""
    n = len(laps) + 1
    best = None
    for t in range(tries):
        r = random.Random(rng.random())
        pairs = [k % 2 for k in range(n)] if t == 0 else [r.choice((0, 1)) for _ in range(n)]
        tile_pair = None if t == 0 else r.choice(tile_pairs)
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


# -- the gunwale: the shield rack ---------------------------------------------------------------------------------
# The sheer strake's face is 1 x 2 jumpers instead of tiles where the shields hang, so each shield (a 2 x 2 dish,
# its rim out, the colours of a dyer's wool in turn) is centred on one stud, a stud's width over and under the
# strake; a gold round tile on the dish's stud is its boss. The jumpers lie from each panel's aft end, their joints
# on even studs: the plates behind them and the strake under them keep their joints off those (no seam two deep).
# Under each shield the jumper's stud is the oar port's place; where no shield hangs, a black round tile on it is
# the port. In a rack panel the sheer strake butts at the joints (no scarf: a jumper reaching a stud over a joint
# would be held by one stud); the strake under it still scarfs over each joint.
SHIELDS = (320, 19, 0)       # dark red, tan, black, in turn
BOSS, PORT = 72, 0           # iron bosses (gold ones, half the shield's width, read as eggs)


def _rack_layout(a: int, b: int) -> list:
    """The sheer strake's face from a to b (studs, b exclusive): jumpers to b, an odd stud's 1 x 1 tile at a (the
    panel's aft end), so each panel's last shield and the next panel's first are two studs apart across the joint.
    [(part, x, length)]."""
    out, x = [], a
    if (b - a) % 2:
        out.append(('3070b', x, 1))
        x += 1
    while x + 2 <= b:
        out.append(('3794b', x, 2))
        x += 2
    return out


def _rack_joints(rack: tuple, length: int) -> set:
    return {x for _p, x, _n in _rack_layout(0, length)[1:]}


def _rack_row(local: Model, cells: set, y: int, colour, rack: tuple, occ: list, info: dict, note: str) -> set:
    """Lay the sheer strake's face over its cells as the rack (`_rack_layout`), each jumper with a shield and its
    boss, or with an oar port where its global stud (g0 + x) is in rack's bare set. Returns its joints."""
    g0, bare = rack
    joints = set()
    for z in sorted({c[1] for c in cells}):
        for x0, x1 in _runs([c[0] for c in cells if c[1] == z]):
            for part, x, k in _rack_layout(x0, x1):
                local.add(part, colour, x, y, z, 0, note=f'{note} rack')
                cs = {(xx, z) for xx in range(x, x + k)}
                occ.append((len(local.parts) - 1, y, cs, cs))
                if x > x0:
                    joints.add(x)
                if part != '3794b':
                    continue
                g = g0 + x
                if g in bare:
                    local.add('98138', PORT, x + 0.5, y + 1, z, 0, note='oar port')
                    info['ports'] += 1
                else:
                    local.add('4740', SHIELDS[(g // 2) % len(SHIELDS)], x, y + 1, z - 0.5, 0, note='shield')
                    local.add('98138', BOSS, x + 0.5, y + 2, z, 0, note='shield boss')
                    info['shields'] += 1
    return joints


def _strake_rows(lo_line: list, hi_line: list, u: int) -> range:
    lo = _lo_hi(lo_line, u, u + 1)[1]
    hi = _lo_hi(hi_line, u, u + 1)[0]
    return range(math.ceil(lo - 1e-9), math.floor(hi + 1e-9))


def _panel_try(fr: Frame, length: int, laps: list, sheer: list, ends: list, rng: random.Random, colour, note: str,
               held, pairs: list, tile_pair, over: dict) -> tuple:
    """One try at a panel (`panel`): returns (local model, info)."""
    n = len(laps) + 1
    rack = over.get('rack')                                 # the shield rack's (g0, bare): `_rack_row`
    bottoms = [[(0, WATERLINE_ROW), (length, WATERLINE_ROW)]] + laps
    local = Model('panel')
    info = {'wedges': 0, 'plates': 0, 'tiles': 0, 'bare': 0, 'problems': [], 'shields': 0, 'ports': 0}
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
        if rack is not None and k == n - 1:
            avoid |= _rack_joints(rack, length)          # the jumpers' joints over it: the plates' fall between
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
            rows_on = over.get('fore_rows')                   # None: all its rows
            reach += [(length, h) for h in _strake_rows(lo_line, hi_line, length - 1)
                      if rows_on is None or h in rows_on]
            avoid |= {length - 1, length}
        if s in over.get('aft', ()):
            reach += [(-1, h) for h in _strake_rows(lo_line, hi_line, 0)]
            avoid |= {0, 1}
        cells |= {(u, fr.cell_z(h)) for u, h in reach}
        before = local.count()
        # breaking the joints of the layer under them, the tiles tie its plates end to end along each row; and off
        # the joints of the strake under it, so no seam runs two strakes deep
        avoid |= face_joints.get(s - 1, set())
        if rack is not None and s == n - 1:
            avoid |= _rack_joints(rack, length)
        if rack is not None and s == n:
            face_joints[s] = _rack_row(local, cells, s, colour, rack, occ, info, f'{note} {s} face')
        else:
            face_joints[s] = _rows(local, cells, s, colour, rng, avoid, f'{note} {s} face', pair=tile_pair,
                                   table=TILE_ALONG, occ=occ, table2=TILE2_ALONG, longest=True)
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
MID = 7                       # studs of midbody shown: its odd strakes one 1 x 8 with their scarf
# two turns of 6 studs, a plank each, a third of the bow's angle a joint (6.53 x 4.5 would bring the stem 0.1 studs
# nearer; 8 studs would leave the bow too short for its sheer)
TURNS = [(5.42, 6), (10.84, 6)]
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


# -- the bow's planks -------------------------------------------------------------------------------------------
# In the grid each bow strake was a stair of rows and wedges, ending on the stem in a stair of wedge ends (v9). So in
# the bow the strakes over the lowest are planks: each a line of the longest tiles, laid at the sheer's rise on posts
# (round 1 x 1s: single studs, so any angle) standing on the panel's plates, each plank a plate further out than the
# one under it, as clinker laps; strake 1 is the tiles under them, from the waterline. A tile's two posts are lattice
# cells as far apart as two of its studs within PLANK_SLACK (each seat then off by half of it, inside the 1 LDU a
# seat allows). Each plank runs on to where its inner face meets the stem's side.
PLANKED = True                       # the bow as planks (False: v9's grid, kept for comparison)
# the planks, from their lowest strake: its width in strakes. Strakes 3 and 4 share a spine two studs wide whose
# posts stand under strake 3 (`plank_spine`), so the sheer's plank needs none of its own.
PLANKS = {3: 2, 2: 1}
PLANK_FROM = (0.0, 4.0)              # (u studs, h rows): where the sheer leaves the last turn
# rows a stud: the sheer's rise to the stem, 21 degrees. On a half-stud grid a slope of 5 in 13 is the one a 1 x 8's
# end studs span within a seat's play (13 x 5 half studs: 139.3 LDU for its 140), so a tile's posts lie on its line.
PLANK_RISE = 5 / 13
PLANK_GAP = 4.0                      # LDU between planks across them: the lap's shadow, room for the posts' edges
PLANK_SLACK = 1.9                    # LDU a tile's two posts may be off its studs' spacing
PLANK_TILES = {8: '4162', 6: '6636', 4: '2431'}
# A plank is a spine plate on two posts and tiles over it: the plate spans posts further apart than a tile's studs
# (1 x 12: 7, 8 or 9 studs apart lie near 21 degrees on the half-stud grid), and its last tile runs on past it
# toward the stem, where the panel behind has no studs to stand a post on.
SPINES = {1: {12: '60479', 10: '4477', 8: '3460'}, 2: {12: '2445', 10: '3832', 8: '3034'}}
# A post's foot is a plate on the panel with one stud where the post stands: on a cell's centre a round 1 x 1, on the
# line between two cells a 1 x 2 jumper, on a corner between four a 2 x 2 jumper (so a post stands on a half-stud
# grid); round 1 x 1s over it to the plank's depth.
FOOT = {(1, 1): '6141', (0, 1): '3794b', (1, 0): '3794b', (0, 0): '87580'}


def plank_line(s: int) -> tuple:
    """Plank s's centre line in the bow panel (LDU: U along, H up from row 0's foot): (point at the turn, along,
    across downward)."""
    phi = math.atan(PLANK_RISE)
    d, n = (math.cos(phi), math.sin(phi)), (math.sin(phi), -math.cos(phi))
    off = STUD / 2 + (STRAKES - s) * (STUD + PLANK_GAP)
    return (PLANK_FROM[0] * STUD + off * n[0], PLANK_FROM[1] * STUD + off * n[1]), d, n


def _sheer_at(U: float) -> float:
    """The bow's sheer (the top plank's upper edge as drawn), LDU up at U."""
    return PLANK_FROM[1] * STUD + (U - PLANK_FROM[0] * STUD) * PLANK_RISE


def post_points(cells: set) -> dict:
    """Where a post can stand on these (u, h) cells: {(a, b): its foot's cells}, the point at (10a, 10b) LDU."""
    out = {}
    for (u, h) in cells:
        for a in (2 * u, 2 * u + 1, 2 * u + 2):
            for b in (2 * h, 2 * h + 1, 2 * h + 2):
                us = [(a - 1) // 2] if a % 2 else [a // 2 - 1, a // 2]
                hs = [(b - 1) // 2] if b % 2 else [b // 2 - 1, b // 2]
                foot = frozenset((x, y) for x in us for y in hs)
                if foot <= cells:
                    out[(a, b)] = foot
    return out


def _plank_fits(fr: Frame, s: int, corners: list) -> bool:
    """Whether a tile of plank s with these (U, H) corners keeps aft of the turn and off the stem: its inner face
    (s plates out) stays outside the stem's side."""
    for U, H in corners:
        if U < 0.5:
            return False
        w = lib2.apply(fr.R, (U, s * PLATE, 0.0))
        if abs(fr.o[2] + w[2]) < STEM_HALF + 0.5:
            return False
    return True


# Strake 1's tile from the last turn runs on a stud over the bow's (the pocket `bow_planked` leaves it), straight on
# while the bow turns in: by the stud's end it stands POCKET_SINK deeper in the bow's frame than at the joint, so a
# spine whose layer it reaches keeps off its rectangle (U, H)
POCKET_SINK = STUD * math.sin(math.radians(BOW_DEG - 10.84))
POCKET = ((0.0, WATERLINE_ROW * STUD), (STUD + 0.5, (WATERLINE_ROW + 1) * STUD + 0.5))


def _rects_meet(a: list, b: list, axes: list) -> bool:
    """Whether two convex sets of (U, H) points overlap on every axis (a separating-axis test; axes: the two
    sets' edge normals)."""
    for ax in axes:
        pa = [p[0] * ax[0] + p[1] * ax[1] for p in a]
        pb = [p[0] * ax[0] + p[1] * ax[1] for p in b]
        if max(pa) <= min(pb) + 0.5 or max(pb) <= min(pa) + 0.5:
            return False
    return True


def plank_spine(fr: Frame, s: int, points: dict, w: int = 1) -> dict | None:
    """Plank s: a spine plate w studs wide on two posts (`post_points`) on its lowest row's line, its face tiles
    over it (a row of them each stud of its width, their joints off each other's), the last of a row on two of the
    spine's studs or more and running on past it toward the stem. The spine's aft corner starts at the turn; of
    those that fit, the one reaching furthest, then the straightest. Returns {'spine': part, 'w', 'L', 'start':
    (U, H) of its lowest row's aft end, 'along': unit, 'cells': (i, j), 'posts': (point, point), 'faces': [[(part,
    from, length), ...] a row], 'reach': the face's studs, 'err': LDU the posts are off the spine's studs}, or None.
    Posts stand in the lowest row only: a post's foot under a plank's top row would show over its edge (a cell's
    centre lies 3 LDU or more under a line at 21 degrees, and its aft top corner over the plank's)."""
    p0, d, n = plank_line(s)
    phi = math.atan2(d[1], d[0])
    cand = []
    for (a, b) in points:
        c = (10.0 * a, 10.0 * b)
        rel = (c[0] - p0[0], c[1] - p0[1])
        across = rel[0] * n[0] + rel[1] * n[1]
        # on the line or a little over it: the plank rides up, never down over its own plates' top corners or the
        # plank under it (whose edge a post's round plate would reach into)
        if -6.0 <= across <= 0.5:
            cand.append((rel[0] * d[0] + rel[1] * d[1], (a, b), c))
    cand.sort()
    best = None
    for ia, (_, P, cp) in enumerate(cand):
        for _, Q, cq in cand[ia + 1:]:
            if points[P] & points[Q]:
                continue
            D = math.hypot(cq[0] - cp[0], cq[1] - cp[1])
            k = round(D / STUD)
            err = D - k * STUD
            e = ((cq[0] - cp[0]) / D, (cq[1] - cp[1]) / D)
            bend = abs(math.atan2(e[1], e[0]) - phi)
            if k < 2 or abs(err) > PLANK_SLACK or bend > math.radians(4):
                continue
            nn = (e[1], -e[0])
            ci = (cp[0] + e[0] * err / 2, cp[1] + e[1] * err / 2)
            # the corners' offsets across the lowest row's line (down +): its lower edge, the top row's upper
            ac = (10.0, 10.0 - STUD * w)
            for L, part in SPINES[w].items():
                for i in range(0, L - k):
                    st = (ci[0] - e[0] * (STUD / 2 + STUD * i), ci[1] - e[1] * (STUD / 2 + STUD * i))
                    if not 0.5 <= st[0] + ac[1] * e[1] <= 8.0:
                        continue
                    sp = (st[0] + e[0] * STUD * L, st[1] + e[1] * STUD * L)
                    rect = [(q[0] + g * nn[0], q[1] + g * nn[1]) for q in (st, sp) for g in ac]
                    if not _plank_fits(fr, s, rect):
                        continue
                    (u0, h0), (u1, h1) = POCKET
                    if s * PLATE < 2 * PLATE + POCKET_SINK and _rects_meet(
                            rect, [(u0, h0), (u1, h0), (u0, h1), (u1, h1)], [(1, 0), (0, 1), e, nn]):
                        continue
                    for over in range(4, -1, -1):
                        rows = _face_rows(L, L + over, w)
                        if rows is None:
                            continue
                        en = (st[0] + e[0] * STUD * (L + over), st[1] + e[1] * STUD * (L + over))
                        if not _plank_fits(fr, s + 1, [(q[0] + g * nn[0], q[1] + g * nn[1])
                                                       for q in (st, en) for g in ac]):
                            continue
                        # long planks: a stud of reach is not worth a tile more than two a row
                        score = (L + over - 2 * (sum(map(len, rows)) - 2 * w), -bend, -abs(err))
                        if best is None or score > best[0]:
                            best = (score, {'spine': part, 'w': w, 'L': L, 'start': st, 'along': e,
                                            'cells': (i, i + k), 'posts': (P, Q), 'faces': rows, 'reach': L + over,
                                            'err': err})
                        break
    return best[1] if best else None


def _face_rows(L: int, reach: int, w: int) -> list | None:
    """A spine of L studs' face tiles, a row a stud of its width, each row reach studs: the fewest tiles, each row's
    joints off the row's under it, the last tile of a row on two of the spine's studs or more. [[(part, from,
    length), ...] a row] or None."""
    sizes = sorted((k for k in TILE_ALONG if k >= 2 and lib2.made_in(TILE_ALONG[k], HULL)), reverse=True)
    rows, below = [], set()

    def split(at, out):
        if at == reach:
            return out
        best = None
        for k in sizes:
            to = at + k
            if to > reach or (to < reach and to in below) or (to == reach and reach > L and L - at < 2):
                continue
            got = split(to, out + [(TILE_ALONG[k], at, k)])
            if got is not None and (best is None or len(got) < len(best)):
                best = got
        return best
    for _ in range(w):
        row = split(0, [])
        if row is None:
            return None
        rows.append(row)
        below = {t[1] for t in row[1:]}
    return rows


def bow_planked(world: Model, fr: Frame, ends: list, rng: random.Random, colour=HULL, note='strake',
                held=()) -> dict:
    """The bow panel as planks (comment above): layer 0's plates from the waterline to under the sheer, strake 1's
    tiles over them (and behind the planks), the planks on their posts. held: the (u, h) cells the footing's studs
    hold. Returns {'plates', 'tiles', 'planks': {s: [tile parts]}, 'posts', 'dropped', 'problems', 'tries'}."""
    local = Model('bow')
    info = {'plates': 0, 'tiles': 0, 'planks': {}, 'posts': 0, 'wedges': 0, 'bare': 0, 'problems': [], 'tries': 1}
    end = ends[0]
    cells = {(u, h) for u in range(end) for h in range(WATERLINE_ROW, 12)
             if (h + 1) * STUD <= _sheer_at(u * STUD) + 0.5}
    # the pocket under strake 1's scarf from the last turn: its waterline row's first stud, out of layer 0 and the face
    cells -= {(0, WATERLINE_ROW)}
    # each plank's posts, the sheer's first, their feet off the feet of the planks' over it
    feet, planks = {}, {}
    for s, w in PLANKS.items():
        points = post_points(cells - set().union(set(), *feet.values()))
        pl = plank_spine(fr, s, points, w)
        planks[s] = pl
        if pl:
            for p in pl['posts']:
                feet[(p, s)] = points[p]
    under = set().union(set(), *feet.values())
    occ = []
    lz = lambda c: (c[0], fr.cell_z(c[1]))
    j0 = _rows(local, {lz(c) for c in cells}, 0, colour, rng, set(), f'{note} 1', pair=1, occ=occ)
    info['plates'] = local.count()
    for ((a, b), s), foot in feet.items():
        kind = (a % 2, b % 2)
        u0 = min(c[0] for c in foot)
        z0 = min(fr.cell_z(c[1]) for c in foot)
        local.add(FOOT[kind], colour, u0, 1, z0, 1 if kind == (1, 0) else 0, note=f'{note} {s} post')
        occ.append((len(local.parts) - 1, 1, {lz(c) for c in foot}, {lz(c) for c in foot}))
        for y in range(2, s):
            local.add_at('6141', colour, (10.0 * a, (y + 1) * PLATE, fr.zs * 10.0 * b), lib2.FACE['up'],
                         f'{note} {s} post', check=False)
        info['posts'] += 1
    before = local.count()
    # strake 1's face, where it shows under the lowest plank, in rows a stud wide of the longest tiles: the turns'
    # lowest planks running on level to the stem under the rising ones (2 x n tiles there read as a wall). Behind
    # the planks the tiles pair rows out of step with layer 0's, tying it (whose pairs from the waterline row each
    # hold a stud of the footing's: a rib's bricks stand at rows 0, 2 and 4)
    low = planks[min(planks)]

    def shows(c):
        if not low:
            return True
        st, e = low['start'], low['along']
        U, H = (c[0] + 0.5) * STUD, (c[1] + 0.5) * STUD
        t = (U - st[0] - 10 * e[1]) / e[0]
        return H < st[1] - 10 * e[0] + t * e[1]
    face = cells - under
    _rows(local, {lz(c) for c in face if shows(c)}, 1, colour, rng, j0, f'{note} 1 face', pair=None,
          table=TILE_ALONG, occ=occ, longest=True)
    _rows(local, {lz(c) for c in face if not shows(c)}, 1, colour, rng, j0, f'{note} 1 face', pair=0,
          table=TILE_ALONG, occ=occ, table2={**TILE2_ALONG, 6: '69729'}, longest=True)
    info['tiles'] = local.count() - before
    info['dropped'] = _drop_unheld(local, occ, {lz(c) for c in held}, info)
    for s, pl in planks.items():
        info['planks'][s] = pl
        if not pl:
            info['problems'].append(f'plank {s}: no posts fit')
            continue
        st, e = pl['start'], pl['along']
        up = (-e[1], e[0])
        M = lib2.yaw(-fr.zs * math.degrees(math.atan2(e[1], e[0])))
        pieces = [(pl['spine'], s, 0, pl['L'], (pl['w'] - 1) / 2)]
        pieces += [(f[0], s + 1, f[1], f[2], r) for r, row in enumerate(pl['faces']) for f in row]
        for part, y, a0, L, r in pieces:
            c = a0 + L / 2
            U = st[0] + e[0] * STUD * c + up[0] * STUD * r
            H = st[1] + e[1] * STUD * c + up[1] * STUD * r
            local.add_at(part, colour, (U, (y + 1) * PLATE, fr.zs * H), M, f'{note} {s + round(r)} plank',
                         check=False)
    fr.place(world, local)
    return info


def hull_end(m: Model, x0: float, rng: random.Random, sides=(1, -1), rack: set | None = None) -> dict:
    """The bow end of the hull from MID studs of midbody to the stem, both sides, with what holds it (module
    docstring). x0 (LDU, on the stud lattice) is the midbody's aft end. rack: with the shield rack along the
    midbody and the turns (`_rack_row`), its value the studs (from x0) whose ports are left bare. Returns per-panel
    infos, the joint links' spans and the stem's foot: {'panels', 'links', 'stem_x': LDU where the backs meet the
    stem's sides, 'problems'}."""
    info = {'panels': [], 'links': [], 'problems': []}
    segs = [(0, MID)] + TURNS + [(BOW_DEG, BOW_LEN)]
    stem_x = None
    for side in sides:
        frames = side_frames(side, x0, Z_INNER, segs)
        g0 = 0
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
            if last and PLANKED:
                ribs[feet[-1]] = 2          # its studs at rows 0, 2 and 4: one in each of layer 0's row pairs
                                            # that strake 1's face, a stud wide, does not tie
            floored = linked | ({0} if i == 0 else set())
            held = {(u, 2 * r) for u in feet for r in range(ribs.get(u, 0) + 1)}
            if last and PLANKED:
                pi = bow_planked(m, fr, ends, rng, held=held)
            else:
                over = scarfs(i, len(frames) - 1)
                if PLANKED and i == len(frames) - 2:
                    # the bow's planks start at the turn on their own slant; strake 1's waterline row runs on a stud
                    # over the bow (its row over that would meet plank 2's foot: `POCKET`)
                    over = dict(over, fore={1}, fore_rows={WATERLINE_ROW}, cutL=set())
                if rack is not None:
                    # the sheer strake butts at the joints (`_rack_row`); the strakes under it scarf
                    over = dict(over, rack=(g0, set(rack)), aft=over['aft'] - {STRAKES},
                                cutL=over['cutL'] - {STRAKES})
                pi = panel(m, fr, length, lines['laps'], lines['sheer'], ends, rng, note='strake', held=held,
                           over=over, tile_pairs=(None, 0, 1) if last else (None,))
            g0 += length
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
# The strakes end forward (outer corners, LDU along x) at 574 (strake 1, level) and 647 to 654 (the planks of
# strakes 2 to 4, rising): the cutwater (taken as its chord, 4 -> 24 LDU proud; the curve bulges ahead of it)
# stands ahead of them all with its foot at STEM_FORE (test_the_cutwater_is_one_curve_ahead_of_every_strake_end).
STEM_FORE = 32                          # studs from the midbody's aft end: the stem's face at the ground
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
# -- the dragon ---------------------------------------------------------------------------------------------------
# The stem goes on up past the sheer as the dragon's neck, a stud thick like the stem (a Viking head is carved on the
# stem's own timber): courses of a 45 degree slope behind and an inverted one in front, each course a stud ahead of
# the one under it, so the cutwater's curve runs on up the neck's throat and its back is one slope of steps. Each
# course's two slopes meet a stud from where the next course's do, so no seam runs up it. The head: jaws a stud
# thick, open, white teeth (1 x 1 cheese slopes) on the lower one; eyes on a brick with studs both sides (a gold
# round plate and a black round tile each side), a snout slope; a horn swept aft and a gilded brow. Aft, the
# sternpost rises the same way, leaning aft, and ends in a tail curled over (an arch with a curved top).
DRAGON = 297                 # pearl gold: the gilded brow and the tail's eye (a red crest read as a cock's comb)
EYE, PUPIL, TOOTH = 297, 0, 15
NECK = 4                     # courses of neck over the stem's top


def neck(m: Model, x0: int, y0: int, courses: int, colour=HULL, lean: int = 1, note='neck') -> int:
    """Courses of a neck a stud thick from (x0 studs: its first course's aft end, y0 plates), each `lean` studs on
    (+1: forward, -1: aft) from the one under it: a 45 degree slope at its back, an inverted one at its front (2 x 1
    each, their joint a stud from the next course's). Its top course's studs are a+1 .. a+3 leaning forward, a ..
    a+2 leaning aft. Returns the top course's aft end a (studs)."""
    a = x0
    for c in range(courses):
        y = y0 + 3 * c
        if lean > 0:
            m.add('3040b', colour, a, y, -0.5, 3, note=f'{note} back')
            m.add('3665b', colour, a + 2, y, -0.5, 1, note=f'{note} throat')
        else:
            m.add('3665b', colour, a, y, -0.5, 3, note=f'{note} throat')
            m.add('3040b', colour, a + 2, y, -0.5, 1, note=f'{note} back')
        a += lean
    return a - lean


def dragon_head(m: Model, x: int, y: int, colour=HULL) -> dict:
    """The head on a neck whose top course's studs are x+1 .. x+3 at y plates: jaws open forward (+x), the eye
    brick at x+1. Returns {'eyes': [(x, y, z) LDU], 'snout': x studs}."""
    m.add('3666', colour, x, y, -0.5, 0, note='head jaw')                        # the lower jaw, x .. x+6
    for t in (x + 3, x + 4, x + 5):
        m.add('54200', TOOTH, t, y + 1, -0.5, 1, note='head tooth')
    m.add('3622', colour, x, y + 1, -0.5, 0, note='head')                        # the back of the head
    m.add('3666', colour, x, y + 4, -0.5, 0, note='head jaw')                    # the upper jaw over the open mouth
    m.add('3005', colour, x, y + 5, -0.5, 0, note='head')
    m.add('47905', colour, x + 1, y + 5, -0.5, 0, note='head eye')
    m.add('3005', colour, x + 2, y + 5, -0.5, 0, note='head')
    m.add('3040b', colour, x + 3, y + 5, -0.5, 1, note='head snout')            # its slope down to the snout's tip
    m.add('54200', colour, x + 5, y + 5, -0.5, 1, note='head snout')            # the nose over the upper jaw's tip
    m.add('3023b', colour, x, y + 8, -0.5, 0, note='head')
    m.add('49668', colour, x - 1, y + 9, -0.5, 3, note='head crest')            # a horn swept aft
                                                                                # (its box's low corner: the tooth)
    m.add('54200', DRAGON, x + 1, y + 9, -0.5, 3, note='head crest')            # and a gilded brow, two steps
    m.add('54200', DRAGON, x + 2, y + 8, -0.5, 3, note='head crest')
    eyes = []
    cx, cy = (x + 1.5) * STUD, (y + 8) * PLATE - 10       # the side studs: 10 LDU under the brick's top
    for side in (1, -1):
        face = '+z' if side > 0 else '-z'
        z0 = 10 if side > 0 else -18
        m.add_face('6141', EYE, face, (cx - 10, cy - 10, z0), note='head eye')
        m.add_face('98138', PUPIL, face, (cx - 10, cy - 10, z0 + 8 * side), note='head eye')
        eyes.append((cx, cy, side * 18))
    return {'eyes': eyes, 'snout': x + 6}


def dragon(m: Model, stem_info: dict, colour=HULL) -> dict:
    """The dragon on the stem's top (`stem`'s 'top', its last course two studs, the cutwater's head a stud ahead):
    NECK courses leaning forward from a stud aft of the top's first stud, then the head. Returns {'neck_top': (x
    studs, y plates), 'head': `dragon_head`'s, 'parts': n}."""
    n0 = m.count()
    y0 = round(stem_info['top'] / PLATE)
    x0 = round(stem_info['cutwater'][-1][2] / STUD) - 1                  # the top's first stud (the cutwater's base)
    a = neck(m, x0 - 1, y0, NECK, colour)
    head = dragon_head(m, a, y0 + 3 * NECK, colour)
    return {'neck_top': (a, y0 + 3 * NECK), 'head': head, 'parts': m.count() - n0}


TAIL = 4                     # courses of the sternpost's tail over its foot


def sternpost(m: Model, x0: int, rng: random.Random, colour=HULL, top: int = 32) -> dict:
    """The stern's post on its own (the stern comes with STAGE2): a column a stud thick from the ground to `top`
    plates (1 x 4s and 1 x 2s, the joints breaking), on a 2 x 6 plate, then TAIL courses leaning aft and the tail
    curled over and down: an arch 1 x 3 x 2 on the top course, its far leg hanging aft. Returns {'parts', 'top'}."""
    n0 = m.count()
    m.add('3666', colour, x0 - 1, 0, -0.5, 0, note='sternpost foot')
    y = 1
    c = 0
    while y + 3 <= top:
        if c % 2:
            m.add('3004', colour, x0, y, -0.5, 0, note='sternpost')
            m.add('3004', colour, x0 + 2, y, -0.5, 0, note='sternpost')
        else:
            m.add('3010', colour, x0, y, -0.5, 0, note='sternpost')
        y += 3
        c += 1
    if y < top:
        for k in range(top - y):
            m.add('3710', colour, x0, y + k, -0.5, 0, note='sternpost')
        y = top
    a = neck(m, x0 + 1, y, TAIL, colour, lean=-1, note='tail')
    yt = y + 3 * TAIL
    # the curl: an arch with a curved top on the top course's studs a and a+2, curling over, and in its eye a round
    # tile, the curl's turn
    m.add('6005', colour, a, yt, -0.5, 1, note='tail curl')
    # (inside the arch's box but under its opening: the box check would flag it; the audit seats it, stern_v2)
    m.add('98138', DRAGON, a + 1, yt, -0.5, 0, note='tail curl', check=False)
    return {'parts': m.count() - n0, 'top': yt + 6}


# -- the oar trees ------------------------------------------------------------------------------------------------
# Under sail the oars lie stowed fore and aft on the oar trees, T-posts on the keelson. Each tree: a column of
# 2 x 2 round bricks, a 2 x 4 plate across its top, on it four 1 x 1 bricks whose side studs face forward (the outer
# pair a stud aft of the inner, so no oar passes over another's brick), and on each side stud a 1 x 1 plate whose
# clip stands up, holding an oar's shaft level and fore and aft: four oars side by side, blades forward.
SIDE_STUD = 14               # LDU over a brick's foot to its side stud's centre: 10 under its top, not its middle
                             # (at 12 the shrouds' ends and the oar clips stood 2 LDU off their studs, cutting into
                             # the strings' end rings: the sail's audit)
TREE_COURSES = 5
OAR_GRIP = 40                # LDU of shaft aft of the clip


def oar_trees(m: Model, xs: list, colour=HULL, oar=HULL) -> dict:
    """Oar trees on the keelson (its top at y 2) at x studs each, centred on the centre line. Returns {'trees',
    'oars', 'reach': [(x0, x1) LDU each oar spans]}."""
    out = {'trees': 0, 'oars': 0, 'reach': []}
    clip_up = ((0, 1, 0), (0, 0, 1), (1, 0, 0))        # the plate's studs forward, its clip up
    along = ((0, -1, 0), (0, 0, -1), (1, 0, 0))        # the oar's shaft (its -y) forward, the blade flat
    for xt in xs:
        y = 2
        for _ in range(TREE_COURSES):
            m.add('3941', colour, xt, y, -1, 0, note='oar tree')
            y += 3
        m.add('3020', colour, xt, y, -2, 1, note='oar tree')
        y += 1
        for dx, z in ((0, -2), (0, 1), (1, -1), (1, 0)):
            m.add('87087', colour, xt + dx, y, z, 1, note='oar tree')
            face = (xt + dx + 1) * STUD
            sy, sz = y * PLATE + SIDE_STUD, (z + 0.5) * STUD
            m.add_at('60897', colour, (face + 8, sy, sz), clip_up, 'oar tree clip', check=False)
            cx = face + 4                                  # the clip's bar: 4 LDU off the side stud, 20 over it
            m.add_at('2542', oar, (cx - OAR_GRIP, sy + 20, sz), along, 'oar', check=False)
            out['oars'] += 1
            out['reach'].append((cx - OAR_GRIP, cx - OAR_GRIP + 176))
        out['trees'] += 1
    return out


# -- the mast, the yard and the sail ------------------------------------------------------------------------------
# The mast (2 x 2 round bricks) stands on the keel's crossbeam in its fish, a block four studs wide lying fore and
# aft around the mast's foot with rounded ends. On the mast's top a 2 x 2 jumper: the yard sits on its one stud, so
# it turns about the mast (the Brace motion), here braced BRACE degrees. The yard (1 x 31, two plates, joints
# broken) carries the sail on its top: an arm (a 1 x n plate, one stud on the yard) for each of the sail's columns
# reaching DEPTHS studs forward, under its front end three round plates, and under them the column: four 1 x 2 x 5
# bricks, two studs wide, in the stripe's colour. Each column hangs by one stud, so it turns to the chord to the
# next column's: the sail's middle stands three studs forward of the yard, its wings sweep back to one, its belly
# drawn by the wind. The shrouds (31L strings, their ends on single studs, so they lie at any slant) run from the
# mast's top course, side studs facing aft, out and down to chainplate posts on the crossbeam's ends, behind the
# sail, which hangs forward of the mast.
BRACE = 6.0
MAST_COURSES = 27
SAIL_STRIPES = {'red': (4, 15), 'dark red': (320, 15)}
DEPTHS = (1, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 1)   # studs forward of the yard, a column each (14: 28 studs)
YARD = ((12, 6, 12, 1), (1, 10, 10, 10))                # its two layers, aft to fore along it (31 studs)
SHROUD_Z = 180               # LDU out from the centre line: the chainplates (the hull's side is 140)


def _yard_group(stripes: tuple, colour=HULL) -> tuple:
    """The yard, the arms and the sail in the yard's own frame (origin on the mast's axis at the yard's foot, x
    forward, z along the yard). Returns (model, columns' (hang point, yaw degrees))."""
    g = Model('yard')
    for layer, pieces in enumerate(YARD):
        k = -15.5
        for n in pieces:
            g.add(PLATE_ALONG[n], colour, -0.5, layer, k, 1, note='yard')
            k += n
    top = 2 * PLATE                                          # the yard's top
    # each half's columns hang by the stud toward their own end of the yard and turn to the chord toward the middle,
    # so a turned column's corners swing away from the flat one beside it
    half = len(DEPTHS) // 2
    hangs = [(STUD * d, STUD * (2 * i - 14 + (i >= half))) for i, d in enumerate(DEPTHS)]
    cols = []
    for i, (hx, hz) in enumerate(hangs):
        if i < half:
            (ax, az), (bx, bz), mid = (hx, hz), hangs[i + 1], 10.0
        else:
            (ax, az), (bx, bz), mid = hangs[i - 1], (hx, hz), -10.0
        deg = math.degrees(math.atan2(bx - ax, bz - az))
        cols.append(((hx, hz), deg))
        d = DEPTHS[i]
        g.add(PLATE_ALONG[d + 1], colour, -0.5, 2, hz / STUD - 0.5, 0, note='sail arm')
        for j in range(3):                                       # under the arm's foot (the yard's top)
            g.add('6141', colour, hx / STUD - 0.5, 1 - j, hz / STUD - 0.5, 0, note='sail hanger')
        R = lib2.mul(lib2.yaw(deg), lib2.rot_y(1))
        c = lib2.apply(lib2.yaw(deg), (0.0, 0.0, mid))                 # the column's middle, a stud along it
        for j in range(4):
            g.add_at('2454b', stripes[i % 2], (hx + c[0], top - 3 * PLATE - 120 * j, hz + c[2]), R,
                     'sail', check=False)
    return g, cols


def fish(m: Model, colour=HULL) -> int:
    """The mast's fish on the crossbeam (y 1, x -1 .. 1): around the mast's 2 x 2 foot, a course of bricks four
    studs wide from x -5 to 5, a plate course tying it, tiles on the top and curved slopes rounding its ends."""
    n0 = m.count()
    m.add('3009', colour, -5, 2, -2, 0, note='fish')
    m.add('3010', colour, 1, 2, -2, 0, note='fish')
    m.add('3010', colour, -5, 2, 1, 0, note='fish')
    m.add('3009', colour, -1, 2, 1, 0, note='fish')
    m.add('3001', colour, -5, 2, -1, 0, note='fish')
    m.add('3001', colour, 1, 2, -1, 0, note='fish')
    m.add('3031', colour, -5, 5, -2, 0, note='fish')
    m.add('3031', colour, 1, 5, -2, 0, note='fish')
    for z in (-2, 1):
        m.add('3023b', colour, -1, 5, z, 0, note='fish')
        m.add('3069b', colour, -1, 6, z, 0, note='fish')
    for x0, rot in ((-5, 3), (3, 1)):
        for z in (-2, 0):
            m.add('15068', colour, x0, 6, z, rot, note='fish')
    m.add('87079', colour, -3, 6, -2, 1, note='fish')
    m.add('87079', colour, 1, 6, -2, 1, note='fish')
    return m.count() - n0


def _shroud(m: Model, a: tuple, b: tuple, colour=0) -> float:
    """A 31L string from stud a to stud b (both on faces looking aft, -x: its ends' studs point aft). Returns how
    far its length is off the studs' spacing (LDU)."""
    u = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
    L = math.sqrt(sum(c * c for c in u))
    u = tuple(c / L for c in u)
    M = ((u[0], -1, 0), (u[1], 0, -u[2]), (u[2], 0, u[1]))
    mid = ((a[0] + b[0]) / 2 - 8, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2)
    m.add_at('14225', colour, mid, M, 'shroud', check=False)
    return L - 600


def rig(m: Model, stripes: tuple, colour=HULL) -> dict:
    """The mast in its fish on a crossbeam over a keel, the yard braced BRACE degrees with the sail, the shrouds.
    Returns {'columns': [(hang, yaw)], 'yard_top': LDU, 'shroud_off': [LDU], 'parts'}."""
    n0 = m.count()
    for x in (-8, 0):
        m.add('3034', colour, x, 0, -1, 0, note='keel')
    for z in (-10, 0):
        m.add('3832', colour, -1, 1, z, 1, note='crossbeam')
    info = {'fish': fish(m, colour)}
    y = 2
    for _ in range(MAST_COURSES):
        m.add('3941', colour, -1, y, -1, 0, note='mast')
        y += 3
    m.add('11211', colour, -1, y, -1, 3, note='mast head')        # its side studs aft: the shrouds
    m.add('3004', colour, 0, y, -1, 1, note='mast head')
    stud_y = y * PLATE + SIDE_STUD
    y += 3
    m.add('87580', colour, -1, y, -1, 0, note='mast head')
    y += 1
    g, cols = _yard_group(stripes, colour)
    R = lib2.yaw(BRACE)
    for p in g.parts:
        o = lib2.apply(R, p['origin'])
        m.add_at(p['part'], p['colour'], (o[0], o[1] + y * PLATE, o[2]), lib2.mul(R, p['M']), p['note'], check=False)
    info['columns'] = cols
    info['yard_top'] = (y + 2) * PLATE
    # the chainplates: a jumper on the crossbeam's end studs (its stud SHROUD_Z out), round bricks and plates up to a
    # brick whose side stud, looking aft, stands 576 LDU under the mast's
    foot_y = stud_y - 576
    info['shroud_off'] = []
    for side in (1, -1):
        zc = side * SHROUD_Z
        m.add('3794b', colour, -1, 2, zc / STUD - 1, 1, note='chainplate')
        yy = 3
        while (yy + 3) * PLATE + SIDE_STUD <= foot_y:
            m.add('3062b', colour, -1, yy, zc / STUD - 0.5, 0, note='chainplate')
            yy += 3
        while yy * PLATE + SIDE_STUD < foot_y:
            m.add('6141', colour, -1, yy, zc / STUD - 0.5, 0, note='chainplate')
            yy += 1
        m.add('87087', colour, -1, yy, zc / STUD - 0.5, 3, note='chainplate')
        info['shroud_off'].append(_shroud(m, (-STUD, stud_y, side * 10.0), (-STUD, yy * PLATE + SIDE_STUD, zc)))
    info['parts'] = m.count() - n0
    return info


def module_sail(stripes: str = 'red') -> tuple:
    """The rig on its own, turned as the hull is (the bow toward the Hero's left)."""
    m = Model(f'longship rig, {stripes} and white')
    info = rig(m, SAIL_STRIPES[stripes])
    info['problems'] = list(m.problems)
    return turned(m, 180), info


# -- the crew -----------------------------------------------------------------------------------------------------
# Ten catalogue figures, each told by its pose, its place and its gear: iron helmets with a nose guard (53450, never
# horns), hoods and a cowl in wool colours, beards. A figure's arms turn about their shoulder pins (the hand riding
# on the arm): hauling arms reach forward and up, the lookout's one arm high, the skipper's raised to point ahead.
SKIN = 14
CREW = [
    # job, headgear (part, colour), beard, torso, legs, arms raised (left, right) degrees, cape, face. A plain head
    # read as faceless in the lineup's render; a bearded figure's face is brows or a grin (a printed beard under a
    # moulded one doubles it), the hauling ones' a tense mouth
    # A hood or cowl drapes over the neck and shoulders: a moulded beard passes into it (2.4-2.6 LDU) and so does an
    # arm raised past 90 degrees (1.8-2.1; the audit, crew v2), so a hooded figure has a printed beard and low arms
    ('skipper', ('53450', 71), ('93223', 70), 320, 308, (20, 125), 320, '3626bp05'),
    ('lookout at the prow', ('53450', 0), None, 19, 28, (0, 135), None, '3626bp3e'),
    ('helmsman', ('53450', 19), ('15501', 70), 28, 70, (75, 75), None, '3626bp0f'),
    ('at the port brace', ('3901', 308), ('93223', 484), 330, 308, (120, 100), None, '3626bp0f'),
    ('at the starboard brace', ('53450', 71), ('15501', 72), 379, 28, (100, 120), None, '3626bp05'),
    ('at the sheet', ('30381', 320), None, 19, 72, (60, 30), None, '3626bp35'),
    ('bailing', ('30381', 72), None, 308, 19, (45, 45), None, '3626bp39'),
    ('coiling a line', ('4505a', 308), None, 70, 0, (55, 55), None, '3626bp42'),
    ('resting by the mast', ('53450', 71), ('93223', 71), 72, 0, (10, 35), None, '3626bp01'),
    ('at the halyard', ('3901', 28), None, 15, 70, (135, 125), None, '3626bp3r'),
]
HOODS = ('30381', '4505a')
CAPE_LIFT = 2.0              # LDU a cape at the neck lifts the head (OMR 6040, 6041: cape 2 over the torso's origin)


def _rx(deg: float) -> tuple:
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return ((1, 0, 0), (0, c, -s), (0, s, c))


def crewman(m: Model, x: int, y: int, z: int, rot: int, spec: tuple, note: str = 'crew') -> list:
    """One of CREW standing on studs (x, x + 1 along x at row z) at y plates, facing +z turned rot quarter turns
    (as lib2.minifig, whose placings it shares), its arms raised about their pins."""
    job, head, beard, torso, legs, (al, ar), cape, face = spec
    flat = lambda M: tuple(v for row in M for v in row)
    lift = CAPE_LIFT if cape is not None else 0.0
    group = [('3816c', legs, (0, -28, 1.25), (1, 0, 0, 0, 1, 0, 0, 0, 1)),
             ('3817c', legs, (0, -28, 1.25), (1, 0, 0, 0, 1, 0, 0, 0, 1)),
             ('3815b', legs, (0, -40, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1)),
             ('973', torso, (0, -72, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1)),
             (face, SKIN, (0, -96 - lift, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1)),
             (head[0], head[1], (0, -96 - lift, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1))]
    if beard:
        group.append((beard[0], beard[1], (0, -72 - lift, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1)))
    if cape is not None:
        group.append(('4524', cape, (0, -72 - lift, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1)))
    # (arm, its pin, its matrix, the hand's place and matrix): lib2.minifig's, the arm turned out 10 degrees
    for part, sx, raise_ in (('3819', 1, al), ('3818', -1, ar)):
        pin = (15.5 * sx, -63.99, -0.1)
        Ma = ((0.99, 0.17 * sx, 0), (-0.17 * sx, 0.99, 0), (0, 0, 1))
        hand = (23.66 * sx, -46.13, -10.0)
        Mh = ((0.99, 0.12 * sx, -0.12 * sx), (-0.17 * sx, 0.7, -0.7), (0, 0.71, 0.71))
        R = _rx(-raise_)                                  # forward and up: the hand toward the face's side (-z)
        off = lib2.apply(R, tuple(hand[i] - pin[i] for i in range(3)))
        group.append((part, torso, pin, flat(lib2.mul(R, Ma))))
        group.append(('3820', SKIN, tuple(pin[i] + off[i] for i in range(3)), flat(lib2.mul(R, Mh))))
    Ry = lib2.rot_y(rot)
    feet = ((x + 1) * STUD, y * PLATE, z * STUD + STUD / 2) if rot % 2 == 0 else \
        (x * STUD + STUD / 2, y * PLATE, (z + 1) * STUD)
    out = []
    for (part, colour, pos, mat) in group:
        o, M = lib2.from_ldraw(pos, mat)
        w = lib2.apply(Ry, o)
        out.append(m.add_at(part, colour, tuple(feet[i] + w[i] for i in range(3)), lib2.mul(Ry, M),
                            note=f'{note}: {job}', check=False))
    return out


def module_crew() -> tuple:
    """The ten on a deck strip, five studs apart, facing the Hero: at three, neighbours' raised hands passed into
    each other; at four, two hands held the columns either side of an empty line (a seam to check_design). The deck
    is two layers whose joints differ, so it is one piece. No bucket: 12884c01 has no socket under it in LDraw
    (nothing holds it on a stud); in the ship it hangs from the bailer's hand by its handle, as the lorry's driver
    lifts a churn (lorry.lifting_driver)."""
    m = Model('longship crew')
    for x in range(0, 50, 10):
        m.add('3832', HULL, x, 0, -1, 0, note='deck')
    m.add('3034', HULL, 0, 1, -1, 0, note='deck')
    for x in range(8, 48, 10):
        m.add('3832', HULL, x, 1, -1, 0, note='deck')
    m.add('3022', HULL, 48, 1, -1, 0, note='deck')
    for i, spec in enumerate(CREW):
        crewman(m, 5 * i + 1, 2, 0, 0, spec)
    return m, {'figures': len(CREW), 'problems': list(m.problems)}


def turned(m: Model, deg: float, name: str | None = None) -> Model:
    """The model turned deg about the upright through the origin (the Hero looks from -x, +z: a bow built toward +x
    is turned 180 to face it)."""
    R = lib2.yaw(deg)
    out = Model(name or m.name)
    for p in m.parts:
        out.add_at(p['part'], p['colour'], lib2.apply(R, p['origin']), lib2.mul(R, p['M']), p['note'], check=False)
    out.problems = list(m.problems)
    return out


TREES = (2, 11)              # the oar trees (studs from the module's aft end)


def module(seed: int = 7, dragon_on: bool = False, gunwale: bool = False) -> tuple:
    """The hull technique at full size: MID studs of midbody and the bow end to the stem, both sides, on the ground
    (the sea comes with STAGE2), turned so the bow faces the Hero; with dragon_on, the dragon on the stem; with
    gunwale, the shield rack (its first port, at the cut amidships, left bare to show it) and the oar trees with
    their oars. Returns (model, info)."""
    rng = random.Random(seed)
    m = Model('longship hull, bow end' + (' with the dragon' if dragon_on else '') +
              (' and the gunwale' if gunwale else ''))
    info = hull_end(m, 0.0, rng, rack={1} if gunwale else None)
    info['keel_end'] = keel_end(info['stem_x'])
    info['keel'] = keel(m, 0, info['keel_end'], rng)
    info['stem'] = stem(m, info['keel_end'], rng, avoid=info['keel']['keel_joints'])
    if dragon_on:
        info['dragon'] = dragon(m, info['stem'])
    if gunwale:
        info['trees'] = oar_trees(m, list(TREES))
    info['problems'] += m.problems
    return turned(m, 180), info


def module_sternpost(seed: int = 7) -> tuple:
    """The sternpost's tail on its own, its post from the ground, turned as the hull is (the tail curls toward the
    Hero's right, aft)."""
    m = Model('longship sternpost')
    info = sternpost(m, 0, random.Random(seed))
    info['problems'] = list(m.problems)
    return turned(m, 180), info


if __name__ == '__main__':
    # longship.py OUT_DIR: each technique's module as the LOOK showed it (hull, dragon, sternpost, gunwale, both
    # sails, crew), with its parts, its problems and check_design's seams
    import signalbox
    out = Path(sys.argv[1] if len(sys.argv) > 1 else '.')
    out.mkdir(parents=True, exist_ok=True)
    builds = [('hull', lambda: module()), ('dragon', lambda: module(dragon_on=True)),
              ('stern', module_sternpost), ('gunwale', lambda: module(dragon_on=True, gunwale=True))]
    builds += [(f'sail_{k.replace(" ", "")}', lambda k=k: module_sail(k)) for k in SAIL_STRIPES]
    builds.append(('crew', module_crew))
    for name, make in builds:
        m, info = make()
        m.write_ldr(out / f'{name}.ldr')
        print(f'{name}.ldr', m.count(), 'parts;', len(info['problems']), 'problems;', len(signalbox.seams(m)),
              'seams')
        for p in info['problems'][:5]:
            print('  ', p)
