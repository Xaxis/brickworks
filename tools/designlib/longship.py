"""longship: a Viking longship under full sail (viking1), built technique by technique: the hull (below), the
dragon and the sternpost's tail, the gunwale's shield rack and the oar bundle, the mast in its fish with the yard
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
from typing import Callable

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402
from lorry import GRIP_AT, GRIP_AXIS  # noqa: E402  (3820's grip, its own !HELP)

HULL = lib2.REDDISH_BROWN
# The panels' cell 0 is centred on a side stud of a brick standing on the keel's plate and one more (a link, the
# base). A side stud sits 10 LDU under its brick's top (a plate on it is flush with the top), so 16 + 24 - 10 = 30
# LDU up, and the row's foot 20.
H0 = 20.0
FOOT_Y = 2                    # plates up: the footing bricks' course (keel 0, base and links 1)
# Each rib's two plates between its footing brick and the brick over the floor (a joint's links at the same heights):
# where the floor runs out to the strakes' backs between the ribs (viking_ship, vikingfloor) they stood in it, so its
# boards stopped a stud short of every turned panel and the sea showed between. Without them the rib's upper brick
# stands on the boards, held by its stud in the strake. 'straight': only on the panels along the lattice, where the
# floor's cells meet the plates flush (the midbody's rib at the cut holds its panel through them: the audit, 195
# parts held by nothing without them).
RIB_PLATES: bool | str = True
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


def _rows(local: Model, cells: set, y: int, colour, rng: random.Random, avoid: set, note: str,
          pair: int | None | Callable[[int, int], int | None] = 0,
          table: dict = PLATE_ALONG, occ: list | None = None, table2: dict = None, longest: bool = False) -> set:
    """Plates along x over the cells: two rows at a time where both are there (2 x n plates, `table2`; rows paired
    from z = pair mod 2, so a panel's layers pair them out of step and every row is tied to the next through the
    depth; pair None: none; pair a function of (x, z): each column, or cell, its own), a stud wide (`table`) where
    one is alone;
    each run cut with its joints off the x positions in avoid where it can (the layer behind's joints and where it
    ends: a running bond through the panel). Each part laid is noted in occ as (index, y, cells, cells). Returns the
    joints laid."""
    joints = set()
    left = set(cells)
    table2 = PLATE2_ALONG if table2 is None else table2
    at = pair if callable(pair) else (lambda x, z: pair)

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
        both = [c[0] for c in left if c[1] == z and (c[0], z + 1) in left and at(c[0], z) is not None
                and (z - at(c[0], z)) % 2 == 0]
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
          colour=HULL, note='strake', held=(), tries: int = 200, over=None, tile_pairs=(None, 0, 1)) -> dict:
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
    over = dict(over or {})
    best: tuple | None = None
    for _ in range(3 + (RAIL_PICKS if over.get('rail') else 0)):
        best = None
        for t in range(tries):
            r = random.Random(rng.random())
            pairs = [k % 2 for k in range(n)] if t == 0 else [r.choice((0, 1)) for _ in range(n)]
            tile_pair = None if t == 0 else r.choice(tile_pairs)
            local, info = _panel_try(fr, length, laps, sheer, ends, r, colour, note, held, pairs, tile_pair, over)
            unheld = sum(1 for p in info['problems'] if p.startswith('unheld'))
            if best is None or unheld < best[0]:
                best = (unheld, local, info, t + 1)
            if not unheld:
                break
        assert best is not None, 'panel: no tries'
        # a sheer wedge doubled at the face that nothing holds (by its first stud): that run keeps its face tiles
        skip = {int(p.split(' at [(')[1].split(',')[0]) for p in best[2]['problems']
                if p.startswith('unheld') and f' in layer {n} at ' in p}
        if over.get('rail') and best[0] and best[2].get('rail'):
            # a part left unheld where the rail's pivots took the face cells that tied it in: the next chain
            over['rail_pick'] = over.get('rail_pick', 0) + 1
            continue
        if not over.get('sheer_face') or not skip:
            break
        over['sheer_skip'] = set(over.get('sheer_skip', ())) | skip
    assert best is not None, 'panel: no tries'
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
# the port. With rack_scarf (`hull_end`) the sheer strake scarfs at each joint from the panel whose end is a port
# (`_rack_reach`): its whole wall at the sheer row, every layer, runs a stud on over the next panel, and the next
# panel leaves that stud of the row out of every layer. A square-ended scarf only carries the V a stud along, to
# its end (the turned panel's grid lies 3 to 4 LDU further on at the face), so the scarf is lapped: its face stud
# is a 1 x 1 plate, and on it a 1 x 2 one plate out reaches a stud further, over the scarf's end and the next
# panel's next stud (a 1 x 1 tile under it), as a clinker plank's end laps the next (`_rack_lap`). The turned panel
# falls away under it, 0.2 to 3.6 LDU. The shield put off the joint hangs on the lap, a jumper, over the scarf's
# end. (vikingnotch: butted, the flat panels' square ends opened a V 3
# to 4 LDU wide at the face, a black slash down the rack at every turn in the side views; scarfed flush, the same
# slot opened at the scarf's end, through the wall.) Without it the rack butts at the joints (a jumper reaching a
# stud over a joint would be held by one stud); the strake under it still scarfs over each joint.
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


def _rack_reach(lengths: list, rack: set) -> dict:
    """Which panel's sheer strake scarfs over each joint of a rack (joint j: between panels j and j+1; the last
    panel, the bow, has no rack): 'fore', panel j over j+1's first stud, where j's last jumper is a port or j+1 is
    the bow; 'aft', j+1 over j's last, where j+1's first jumper is a port; none (a butt) where both are shields. A
    port's jumper stays whole (its thole and oar). The shield's jumper under the scarf goes, and the shield moves
    half a stud onto the scarf's lap (`_rack_lap`). {j: (direction, the shield's global stud or None)}"""
    out, g0 = {}, 0
    for j in range(len(lengths) - 1):
        a, b = _rack_layout(0, lengths[j]), _rack_layout(0, lengths[j + 1])
        g1 = g0 + lengths[j]
        if j + 1 == len(lengths) - 1 or (a[-1][0] == '3794b' and g0 + a[-1][1] in rack):
            g = g1 + b[0][1] if j + 1 < len(lengths) - 1 and b[0][0] == '3794b' else None
            out[j] = ('fore', g)
        elif b[0][0] == '3794b' and g1 + b[0][1] in rack:
            g = g0 + a[-1][1] if a[-1][0] == '3794b' else None
            out[j] = ('aft', g)
        g0 = g1
    return out


def _rack_lap(local: Model, x: int, out: int, y: int, z: int, colour, note: str, occ: list,
              g: int | None, round_end: bool = False) -> None:
    """The sheer strake's scarf lapped (`_rack_row`): on its face stud x (a 1 x 1 plate, past the panel's end, out
    +1 fore or -1 aft) a 1 x 2 one plate further out reaching a stud on, over the scarf's end and the next panel's
    next stud: a jumper where the shield of the global stud g hangs on it, at the scarf's end (a 1 x 2 plate's other
    stud stood in the dish's rim: the audit, 3 LDU), else a 1 x 2 tile. round_end, where something reaches over the
    joint from aft (the bow's rail, its first tile turned down to the joint: a square tile's corner 2.3 LDU in it; a
    thole's bar, `hull_end`: 2.8 LDU in a jumper's): a 1 x 2 plate with round ends, its studs open as the jumpers'
    are, the shield on a 1 x 1 plate on its fore stud, a plate further out (its rim clears the other stud)."""
    a = min(x, x + out)
    if round_end:
        local.add('35480', colour, a, y + 1, z, 0, note=f'{note} scarf lap')
    else:
        local.add('3069b' if g is None else '3794b', colour, a, y + 1, z, 0, note=f'{note} scarf lap')
    occ.append((len(local.parts) - 1, y + 1, {(x, z)}, {(x, z), (x + out, z)}))
    if g is None:
        return
    shield = SHIELDS[(g // 2) % len(SHIELDS)]
    if round_end:
        c = a + 1
        local.add('3024', HULL, c, y + 2, z, 0, note='shield riser')
        local.add('4740', shield, c - 0.5, y + 3, z - 0.5, 0, note='shield')
        local.add('98138', BOSS, c, y + 4, z, 0, note='shield boss')
    else:
        local.add('4740', shield, a, y + 2, z - 0.5, 0, note='shield')
        local.add('98138', BOSS, a + 0.5, y + 3, z, 0, note='shield boss')


def _face_lap(local: Model, fr, reach: list, y: int, colour, note: str, occ: list, length: int) -> None:
    """A strake's face lapped past a turned joint, as the sheer strake's is (`_rack_lap`): for each row of its reach
    [(u, row)] (the stud past the panel's end) a 1 x 2 plate on the face's layer over that stud and the panel's own
    last one, held by the layer behind the latter (the next panel leaves the reached stud out of that layer and the
    face's, `scarfs`), and on it a 1 x 3 tile one plate further out, reaching a stud on over the next panel's face
    (which turns in, away from it) and the scarf's end, as a clinker plank's end laps the next. (With the layer
    behind run on under the reach instead, it stood on the next panel's studs 5.4 degrees off: the audit.)"""
    for u, h in reach:
        z = fr.cell_z(h)
        out = 1 if u >= length else -1
        own = u - out
        local.add('3023b', colour, min(u, own), y, z, 0, note=note)
        occ.append((len(local.parts) - 1, y, {(own, z), (u, z)}, {(own, z), (u, z)}))
        local.add('63864', colour, min(own, u + out), y + 1, z, 0, note=f'{note} scarf lap')
        occ.append((len(local.parts) - 1, y + 1, {(own, z), (u, z)}, {(own, z), (u, z), (u + out, z)}))


def _rack_row(local: Model, cells: set, y: int, colour, rack: tuple, occ: list, info: dict, note: str,
              length: int, shields: dict | None = None, round_lap: set = frozenset()) -> set:
    """Lay the sheer strake's face over its cells as the rack (`_rack_layout` over the panel's length), each jumper
    with a shield and its boss, or with an oar port where its global stud (g0 + x) is in rack's bare set. A jumper
    whose stud a neighbour's scarf takes is a 1 x 1 tile on the stud left, under the scarf's lap (its shield goes
    onto the lap); a cell past the panel's ends (its own scarf) is a 1 x 1 plate and its lap (`_rack_lap`), with the
    shield shields gives it ({x: g}). Returns its joints."""
    shields = shields or {}
    g0, bare = rack
    joints = set()
    for z in sorted({c[1] for c in cells}):
        xs = {c[0] for c in cells if c[1] == z}
        first = min(xs)
        for part, x, k in _rack_layout(0, length):
            have = [xx for xx in range(x, x + k) if xx in xs]
            if not have:
                continue
            if have[0] > first:
                joints.add(have[0])
            g = g0 + x
            if len(have) < k:
                if part != '3794b':
                    continue                                    # an end's 1 x 1 tile under a neighbour's scarf
                if g in bare:
                    info['problems'].append(f'rack: the port at {g} under a scarf')
                    continue
                c = have[0]
                local.add('3070b', colour, c, y, z, 0, note=f'{note} rack')
                occ.append((len(local.parts) - 1, y, {(c, z)}, {(c, z)}))
                continue
            local.add(part, colour, x, y, z, 0, note=f'{note} rack')
            cs = {(xx, z) for xx in range(x, x + k)}
            occ.append((len(local.parts) - 1, y, cs, cs))
            if part != '3794b':
                continue
            if g in bare:
                local.add('98138', PORT, x + 0.5, y + 1, z, 0, note='oar port')
                info['ports'] += 1
            else:
                local.add('4740', SHIELDS[(g // 2) % len(SHIELDS)], x, y + 1, z - 0.5, 0, note='shield')
                local.add('98138', BOSS, x + 0.5, y + 2, z, 0, note='shield boss')
                info['shields'] += 1
        for x in sorted(xs - set(range(length))):
            g = shields.get(x)
            local.add('3024', colour, x, y, z, 0, note=f'{note} rack')
            occ.append((len(local.parts) - 1, y, {(x, z)}, {(x, z)}))
            joints.add(max(x, 0))
            _rack_lap(local, x, 1 if x >= length else -1, y, z, colour, note, occ, g, x in round_lap)
            if g is not None:
                info['shields'] += 1
    return joints


# -- the sheer's rail (viking4) ----------------------------------------------------------------------------------
# Toward the stem the sheer strake's top was wedge plates, their cut cells' studs bare, and the strakes' ends a stair
# at the stem (viking3's critics: "the hull does not flow into the stem"). Over the bow's sheer strake a rail runs to
# the stem in straight runs: each a 1 x N tile turned in the panel's plane on one stud (a part turned about its own
# stud's axis is held by it), the stud a round plate in the face where a face tile was, or a jumper's, so a pivot
# can stand on the half-stud lattice. Each run starts where the last one ended, its top edge on the sheer (within
# RAIL_TOL rows), so from the side the sheer is the rail's edge, a few long straight runs bending up into the stem,
# and the wedges' bare studs are under it. (Not hinge plates: a 1 x 4 hinge plate turns only toward its knuckle's
# side, so where the sheer bends up its knuckle stands 10 LDU over the sheer at every joint; viking4's hinge test.)
RAIL_TILES = {2: {6: '69729', 4: '87079', 3: '26603', 2: '3068b'},           # by width: 2 x N, 1 x N
              1: {8: '4162', 6: '6636', 4: '2431', 3: '63864', 2: '3069b'}}
RAIL_W = 2
RAIL_TOL = (-0.15, 0.3)        # rows the rail's top edge may lie under and over the sheer
# a pivot's stud at (u, h) by its offsets from a cell's corner: the part, the cells it takes (from the corner cell),
# its turn
PIVOTS = {(0.5, 0.5): ('4073', ((0, 0),), 0), (0.0, 0.5): ('3794b', ((-1, 0), (0, 0)), 0),
          (0.5, 0.0): ('3794b', ((0, -1), (0, 0)), 1), (0.0, 0.0): ('87580', ((-1, -1), (0, -1), (-1, 0), (0, 0)), 0)}


def _rect(a: tuple, th: float, n: int, w: int = RAIL_W) -> list:
    """A run's outline (u, h): its top edge from a, n studs at th radians, w studs deep under it."""
    d, nrm = (math.cos(th), math.sin(th)), (math.sin(th), -math.cos(th))
    b = (a[0] + n * d[0], a[1] + n * d[1])
    return [a, b, (b[0] + w * nrm[0], b[1] + w * nrm[1]), (a[0] + w * nrm[0], a[1] + w * nrm[1])]


def _overlap(p: list, q: list, margin: float) -> bool:
    """Two convex outlines overlap by more than margin (separating axes)."""
    for poly in (p, q):
        for i in range(len(poly)):
            (x0, y0), (x1, y1) = poly[i - 1], poly[i]
            ax = (y0 - y1, x1 - x0)
            ln = math.hypot(*ax)
            pp = [(x * ax[0] + y * ax[1]) / ln for x, y in p]
            qq = [(x * ax[0] + y * ax[1]) / ln for x, y in q]
            if min(max(pp), max(qq)) - max(min(pp), min(qq)) <= margin:
                return False
    return True


def rail_pivots(cells: set) -> list:
    """Where a pivot can stand over a panel's face cells: [((u, h) its stud, part, cells, turn)]."""
    out = []
    for (cu, ch) in cells:
        for (ou, oh), (part, took, turn) in PIVOTS.items():
            need = {(cu + du, ch + dh) for du, dh in took}
            if need <= cells:
                out.append(((cu + ou, ch + oh), part, need, turn))
    return out


def _rail_fit(a: tuple, th: float, n: int, line: list, tol: tuple, u1: float) -> tuple | None:
    """A run's top edge from a at th radians, n long: its end if it keeps within tol rows of line and short of u1."""
    end = (a[0] + n * math.cos(th), a[1] + n * math.sin(th))
    if end[0] > u1 + 0.3:
        return None
    if not all(tol[0] <= a[1] + f * (end[1] - a[1]) - at(line, a[0] + f * (end[0] - a[0])) <= tol[1]
               for f in (0.0, 0.25, 0.5, 0.75, 1.0)):
        return None
    return end


def _rail_next(piv: list, used: set, prev: dict | None, line: list, u0: float, u1: float, tol: tuple,
               joint: float, w: int, lift: tuple) -> list:
    """Every run that can come next (`rail_runs`): after prev, or the first if prev is None."""
    out = []
    for pc, part, need, turn in piv:
        if need & used:
            continue
        for n in RAIL_TILES[w]:
            for k, j in ((k, j) for k in range(n) for j in range(w)):
                r_kj, off = math.hypot(k + 0.5, j + 0.5), math.atan2(j + 0.5, k + 0.5)
                if prev is None:
                    ths = [math.radians(t / 2) for t in range(0, 80)]             # the first: any turn
                else:
                    dx, dy = pc[0] - prev['b'][0], pc[1] - prev['b'][1]
                    if dx <= 0 or abs(math.hypot(dx, dy) - r_kj) > joint:
                        continue
                    ths = [math.atan2(dy, dx) + off]
                for th in ths:
                    if not -0.01 < th < math.radians(40):
                        continue
                    d, nrm = (math.cos(th), math.sin(th)), (math.sin(th), -math.cos(th))
                    a = (pc[0] - d[0] * (k + 0.5) - nrm[0] * (j + 0.5), pc[1] - d[1] * (k + 0.5) - nrm[1] * (j + 0.5))
                    if prev is None and not (u0 - 0.5 <= a[0] <= u0 + 1.0 and lift[0] <= a[1] - at(line, a[0]) <= lift[1]):
                        continue
                    end = _rail_fit(a, th, n, line, tol, u1)
                    if end is None:
                        continue
                    if prev is not None and _overlap(_rect(a, th, n, w), _rect(prev['a'], math.radians(prev['deg']),
                                                                               prev['n'], w), 0.03):
                        continue
                    out.append({'pivot': pc, 'part': part, 'cells': need, 'turn': turn, 'k': k, 'j': j, 'n': n,
                                'w': w, 'deg': math.degrees(th), 'a': a, 'b': end})
    return out


def rail_runs(line: list, cells: set, u0: float, u1: float, tol: tuple = RAIL_TOL, joint: float = 0.15,
              w: int = RAIL_W, lift: tuple = (0.0, 0.2), reach: float = 1.2, pick: int = 0) -> list:
    """Runs along line [(u, h)] from about u0 to u1 (studs): each a tile w x N (RAIL_TILES) whose stud (k, j) sits on
    a pivot over the face cells (`rail_pivots`), none sharing a cell, turned so its top edge keeps within tol rows of
    the line; the first starts on the line near u0, each next within `joint` studs of where the last one ended, not
    into it. Of the chains that end within `reach` of u1, ranked by how little they bend (the sum of the squares of
    their bends in degrees, the first's from the line before u0; then the fewest runs, then the farthest), the
    pick-th ([] past the last). Returns [{'pivot': (u, h), 'part', 'cells', 'turn', 'k', 'j', 'n', 'w', 'deg',
    'a': (u, h) its top edge's start, 'b': its end}]."""
    key = (tuple(line), frozenset(cells), u0, u1, tol, joint, w, lift, reach)
    if key not in _RAIL_RUNS:
        piv = rail_pivots(cells)
        best: list = []                           # [(score, runs)], the RAIL_PICKS least
        before = math.degrees(math.atan2(at(line, u0) - at(line, u0 - 1), 1.0))

        def score(chain: list) -> tuple:
            degs = [before] + [r['deg'] for r in chain]
            return (round(sum((q - p) ** 2 for p, q in zip(degs, degs[1:])), 1), len(chain), -chain[-1]['b'][0])

        def walk(chain: list, used: set) -> None:
            if chain and chain[-1]['b'][0] >= u1 - reach:
                best.append((score(chain), list(chain)))
                best.sort(key=lambda e: e[0])
                del best[RAIL_PICKS:]
                return
            if len(chain) >= 8 or (len(best) == RAIL_PICKS and chain and score(chain)[0] >= best[-1][0][0]):
                return
            for r in _rail_next(piv, used, chain[-1] if chain else None, line, u0, u1, tol, joint, w, lift):
                walk(chain + [r], used | r['cells'])

        walk([], set())
        _RAIL_RUNS[key] = [runs for _, runs in best]
    ranked = _RAIL_RUNS[key]
    return [dict(r) for r in ranked[pick]] if pick < len(ranked) else []


RAIL_PICKS = 12            # the chains a panel tries (`panel`), least bent first, till every part is held
_RAIL_RUNS: dict = {}      # rail_runs' answers: a panel's tries all ask the same


def rail_place(local: Model, fr: 'Frame', r: dict, s: int, colour, note: str, occ: list | None = None) -> int:
    """A rail's run in a panel's local model: its pivot on layer s, its tile on layer s + 1 turned on the pivot's
    stud; both noted in occ (the pivot grips the layer under it in its cells, as a face tile would: `_drop_unheld`).
    Returns parts laid."""
    cu, ch = min(r['cells'])
    zs = [fr.cell_z(h) for _, h in r['cells']]
    local.add(r['part'], colour, cu, s, min(zs), r['turn'], note=f'{note} rail pivot')
    took = {(u, fr.cell_z(h)) for u, h in r['cells']}
    if occ is not None:
        occ.append((len(local.parts) - 1, s, set(took), set(took)))
    th = math.radians(r['deg'])
    d = (math.cos(th), math.sin(th))
    mid = (r['a'][0] + d[0] * r['n'] / 2 + d[1] * r['w'] / 2, r['a'][1] + d[1] * r['n'] / 2 - d[0] * r['w'] / 2)
    x, z = fr.loc(*mid)
    local.add_at(RAIL_TILES[r['w']][r['n']], colour, (x * STUD, (s + 2) * PLATE, z * STUD), lib2.yaw(-r['deg'] * fr.zs),
                 f'{note} rail', check=False)
    if occ is not None:
        occ.append((len(local.parts) - 1, s + 1, set(took), set(took)))
    return 2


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
    face_used: set = set()                                  # the face's cells under the sheer's own wedges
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
        if over.get('stack'):
            # the sheer strake's scarf is its whole wall (`hull_end`, rack): its rows in every layer
            pocket |= {(u, h) for u in ([0] if n in over.get('cut0', ()) else []) +
                       ([length - 1] if n in over.get('cutL', ()) else []) for h in _strake_rows(laps[-1], sheer, u)}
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
            behind = {c for (_, y, conn, _a) in occ if y == k - 1 for c in conn}
            if (side < 0 and over.get('sheer_face') and a[0] not in over.get('sheer_skip', ())
                    and {c for c, f in cells.items() if f >= 0.99} & behind):
                # the sheer's slant at the face too, the same wedge on it: else the top strake's face tiles end
                # in a stair of square ends over the slant 8 LDU under them (viking2's critics: "large
                # rectangular steps" up to the stem). Only where the layer behind holds the wedge: elsewhere the
                # face's tile over it is all that does (the audit: both wedges held by nothing)
                local.add(part, colour, X, k + 1, Z, rot, note=f'{note} sheer face')
                occ.append((len(local.parts) - 1, k + 1, {c for c, f in cells.items() if f >= 0.99}, set(cells)))
                face_used |= set(cells)
                info['wedges'] += 1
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
        if k == 0:
            # strake 1's scarf backed: its plate runs on under its own face's reach, into the pocket the next panel
            # leaves (else, at a turn, the hull's inside shows through the pocket past the face's end: nothing
            # stands behind strake 1). Its studs are its own face's; the next panel turns in, away from it
            # (vikingfloor: rays from above reached the base through the pocket at every joint)
            backing = None
            if 1 in over.get('fore', ()):
                rows = list(_strake_rows(bot, laps[0], length - 1))
                cells |= {(length, fr.cell_z(h)) for h in rows}
                avoid |= {length - 1, length}
                # and a plate behind it, on its upper stud: the next panel turns in, and between its back and the
                # joint's links and skirting (on their chord) a slit 0.3-0.7 LDU wide ran from the floor to the base
                # (the links lie under the lower stud; the next panel's rib a stud on)
                backing = (length, fr.cell_z(max(rows)))
            if 1 in over.get('aft', ()):
                cells |= {(-1, fr.cell_z(h)) for h in _strake_rows(bot, laps[0], 0)}
                avoid |= {0, 1}
        if over.get('stack'):
            # and every layer of the sheer row runs on under it, into the next panel's pocket there, whole for two
            # studs of its own (a square end there opened the backs' V on the gunwale's top)
            if n in over.get('fore', ()):
                cells |= {(length, fr.cell_z(h)) for h in _strake_rows(laps[-1], sheer, length - 1)}
                avoid |= {length - 1, length}
            if n in over.get('aft', ()):
                cells |= {(-1, fr.cell_z(h)) for h in _strake_rows(laps[-1], sheer, 0)}
                avoid |= {0, 1}
        avoid |= joints_below.get(k - 1, set())
        if rack is not None and k == n - 1:
            avoid |= _rack_joints(rack, length)          # the jumpers' joints over it: the plates' fall between
        joints_below[k] = _rows(local, cells, k, colour, rng, avoid, f'{note} {k + 1}', pair=pairs[k], occ=occ)
        if k == 0 and backing is not None:
            local.add(PLATE_ALONG[1], colour, backing[0], -1, backing[1], 0, note=f'{note} 1 backing')
            occ.append((len(local.parts) - 1, -1, {backing}, {backing}))
        if k == 0 and over.get('hood'):
            # the hood end: strake 1's last stud at the stem is drakkar's skin's (SKIN_HOOD, a tile on the stem's side
            # in the stem's own frame, under this strake's face): a square plank end here met the skin's square end
            # at 16 degrees, a slot 6 to 11 LDU wide with the base at its foot (the lead's look at vikingfloor's c6).
            # The piece there is taken out once the panel is laid (laid, so the rows' draws are the same as before)
            # (its two lowest rows, under the skin's row 1: the tile's height; strake 1 rises higher at the stem, its
            # rows over those run on, held by the same piece as before)
            hood = {(end - 1, fr.cell_z(h)) for h in (WATERLINE_ROW, WATERLINE_ROW + 1)}
            there = [e for e in occ if e[1] == 0 and e[3] & hood]
            assert there and all(u == end - 1 for e in there for u, _ in e[3]), \
                [(e[3], local.parts[e[0]]['part']) for e in there]
            hood_parts = [local.parts[e[0]] for e in there]
            for c in sorted({c for e in there for c in e[3]} - hood):
                local.add(PLATE_ALONG[1], colour, c[0], 0, c[1], 0, note=f'{note} 1')
                occ.append((len(local.parts) - 1, 0, {c}, {c}))
            # that piece, under its face's tiles, was all that joined strake 1's two lowest rows to the rows over them
            # near the stem (the exact check: the panel's upper strakes came away with it): a plate behind, across
            # them, two studs back from the stem's side, joins them again
            bridge = {(end - 3, fr.cell_z(h)) for h in (WATERLINE_ROW + 1, WATERLINE_ROW + 2)}
            local.add(PLATE_ALONG[2], colour, end - 3, -1, min(c[1] for c in bridge), 1, note=f'{note} 1 hood backing')
            occ.append((len(local.parts) - 1, -1, bridge, bridge))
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
                if (u, h) in whole_by_layer[s - 1] and (u, fr.cell_z(h)) not in face_used:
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
        # its scarfs lapped (`_face_lap`), strakes 2 to the one under the sheer (the sheer's: `_rack_row`; strake 1's
        # lap, at the water, stood in the water's cells at each turn, and the sea drew back a stud from the hull)
        lapped = [] if s in (1, n) or s in over.get('unlapped', ()) else [
            (u, h) for u, h in reach if ('fore' if u >= length else 'aft') in over.get('lapped', ())]
        cells -= {(c, fr.cell_z(h)) for u, h in lapped for c in (u, u - (1 if u >= length else -1))}
        rail = over.get('rail') if s == n else None
        runs = []
        if rail:
            # the sheer's rail (`rail_runs`): its pivots take their cells from the face's tiles
            # (the least bent chain whose pivots leave every part held: `panel` tries the next on a pass with one unheld)
            whole_s = {(u, h) for u in range(0, ends[s - 1]) for h in range(0, 20) if (u, fr.cell_z(h)) in cells}
            runs = rail_runs(sheer, whole_s, rail[0], rail[1], pick=over.get('rail_pick', 0))
            cells -= {(u, fr.cell_z(h)) for r in runs for u, h in r['cells']}
        before = local.count()
        # breaking the joints of the layer under them, the tiles tie its plates end to end along each row; and off
        # the joints of the strake under it, so no seam runs two strakes deep
        avoid |= face_joints.get(s - 1, set())
        if rack is not None and s == n - 1:
            avoid |= _rack_joints(rack, length)
        if rack is not None and s == n:
            face_joints[s] = _rack_row(local, cells, s, colour, rack, occ, info, f'{note} {s} face', length,
                                       over.get('reach_shields'), over.get('round_lap', set()))
        else:
            face_joints[s] = _rows(local, cells, s, colour, rng, avoid, f'{note} {s} face', pair=tile_pair,
                                   table=TILE_ALONG, occ=occ, table2=TILE2_ALONG, longest=True)
        _face_lap(local, fr, lapped, s, colour, f'{note} {s} face', occ, length)
        for r in runs:
            info['rail'] = info.get('rail', 0) + rail_place(local, fr, r, s, colour, note, occ)
        info['tiles'] += local.count() - before
        for _, y, conn, _a in occ[-(local.count() - before) or len(occ):]:
            over_cells = {c for c in conn if c[0] in (-1, length)}
            if over.get('stack') and s == n or lapped:
                continue                    # the sheer's scarf tile: on its own wall's stud, that plate held by two
            if over_cells and len({c[0] for c in conn if 0 <= c[0] < length}) < 2:
                info['problems'].append(f'scarf of strake {s} held by one stud at {sorted(conn)[:3]}')
    info['dropped'] = _drop_unheld(local, occ, {(u, fr.cell_z(h)) for u, h in held}, info)
    if over.get('hood'):
        local.parts = [p for p in local.parts if not any(p is q for q in hood_parts)]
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
            if u not in linked and (RIB_PLATES is True or RIB_PLATES == 'straight' and abs(fr.e_u[2]) < 1e-9):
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



# -- the skirting: where the floor meets the strakes (vikingfloor) --------------------------------------------------
# The owner (12-31): "what kind of fucking boat can you see the water through the floor boards?" The floor's boards
# lie on the stud lattice; the turned panels' backs run across it at 5 to 16 degrees, so the last whole cell of each
# row stops short of a back by up to 20 (cos + sin) LDU, a stepped slit the sea showed through all along both sides.
# No lattice floor closes it at its own height. The skirting closes it from above, built in each panel's own frame
# like its ribs: a course of side-stud bricks on the boards against the back, each stud in the strake's row (the ribs'
# course, the rib brick one of them), a skirting board of tiles on edge on the bricks' inboard studs (8 more LDU
# in: 28 from the back, past the deepest step), and tiles along the top. Built the same way on every panel, the
# midbody's too, so it reads as one plank round the inside of the hull.
SKIRTING_Y = FOOT_Y + 5              # plates: the course the ribs' upper bricks stand in (the boards' top, 56 LDU)
SKIRTING_BRICK, SKIRTING_BOARD, SKIRTING_CAP = HULL, lib2.DARK_BROWN, lib2.DARK_BROWN


def _framed(fr: Frame) -> tuple:
    """footing's local frame for a panel: (R, xs, o): local x along u (xs its sign), y up, +z out of the hull."""
    a = _cross((0.0, 1.0, 0.0), fr.e_n)
    xs = 1 if sum(a[i] * fr.e_u[i] for i in range(3)) > 0 else -1
    return _cols(a, (0.0, 1.0, 0.0), fr.e_n), xs, (fr.o[0], 0.0, fr.o[2])


def _quarter_clear(m: Model, solid: list, spec: tuple) -> bool:
    """Whether a 1 x 1 quarter-round tile (25269: its square corner at its own (-10, -10)) laid as spec (part,
    colour, origin, M) runs into none of m's parts solid, by points over its quarter disc, not its square box, and
    its round edge stays out of a joint's link (Tested found one 1 LDU into it, the edge's middle 19 LDU out)."""
    import viking_ship as vs
    part, _, origin, M = spec
    lo, hi = lib2.box_of(part, M, origin)

    def at(r, t, y):
        w = lib2.apply(M, (-10.0 + r * math.cos(t), 0.0, -10.0 + r * math.sin(t)))
        return origin[0] + w[0], y, origin[2] + w[2]
    body = [at(r, k * math.pi / 18, y) for r in (1.0, 7.0, 13.0, 19.0) for k in range(10)
            for y in (lo[1] + 1.0, (lo[1] + hi[1]) / 2, hi[1] - 1.0)]
    edge = [at(20.0, k * math.pi / 36, (lo[1] + hi[1]) / 2) for k in range(19)]
    near = [m.parts[j] for j in solid
            if all(min(hi[k], m.parts[j]['hi'][k]) - max(lo[k], m.parts[j]['lo'][k]) > -2.0 for k in (0, 2))
            and min(hi[1], m.parts[j]['hi'][1]) - max(lo[1], m.parts[j]['lo'][1]) > 0.5]
    # (its straight edges meet the course's next tile and the strake flush; the link lies across its round side)
    return not any(vs._obb_hit(q, body) or q['note'] == 'joint link' and vs._obb_hit(q, edge, margin=0.0)
                   for q in near)


def skirting(m: Model, frames: list, avoid: set = frozenset(), boxes: list = (), board: bool = True,
             joints: list = ()) -> dict:
    """The skirting along every panel of frames [(Frame, length studs, degrees)]: at each stud u whose brick runs
    into nothing of m (nor a cell of avoid, a box (lo, hi) of boxes, the centre line), a brick
    with its stud in the strake (a rib already there is one); along each run of them a board of tiles on edge (on
    two-sided bricks, 47905) where it runs into nothing, and tiles along the top. At each joint of joints
    [(a, b)]: the feet (x, z) of the ribs either side, the stud between them that neither panel's course has (a
    brick there would stand 1.9 LDU in the rib beyond the turn): a round brick under the middle of the joint's
    top link. Returns {'bricks', 'boards', 'caps', 'runs': per frame the u with a brick}."""
    solid = [i for i, p in enumerate(m.parts) if p['hi'][1] > SKIRTING_Y * PLATE - 2 and p['lo'][1] < 100.0]
    ribs = {tuple(round(v, 1) for v in m.parts[i]['origin']): i for i in solid
            if m.parts[i]['note'] == 'rib' and m.parts[i]['part'] == '87087'}
    out = {'bricks': 0, 'boards': 0, 'caps': 0, 'runs': []}
    keep_off = list(boxes) + [((x * STUD, -1e3, z * STUD), ((x + 1) * STUD, 1e3, (z + 1) * STUD)) for x, z in avoid]

    def world(R, o, part, colour, x, y, z, rot=0, face=None, low=None):
        local = Model('skirting')
        i = local.add_face(part, colour, face, low) if face else local.add(part, colour, x, y, z, rot)
        q = local.parts[i]
        v = lib2.apply(R, q['origin'])
        return part, colour, (v[0] + o[0], v[1] + o[1], v[2] + o[2]), lib2.mul(R, q['M'])

    def clear(part, M, origin, side, tol=1.0) -> bool:
        lo, hi = lib2.box_of(part, M, origin)
        if (side > 0 and lo[2] < 5.0) or (side < 0 and hi[2] > -5.0):
            return False                                     # at the centre line: the other side's (and a stud)
        ob = lib2._obb_of(part, M, origin)
        if any(all(min(hi[k], b1[k]) - max(lo[k], b0[k]) > 0.5 for k in range(3))
               and lib2._obb_hit(ob, lib2._box_obb(b0, b1), 0.5) for b0, b1 in keep_off):
            return False
        for j in solid:
            q = m.parts[j]
            if all(min(hi[k], q['hi'][k]) - max(lo[k], q['lo'][k]) > 1.0 for k in range(3)) and \
                    lib2._obb_hit(ob, lib2._obb_of(q['part'], q['M'], q['origin']), tol):
                return False
        return True

    def put(spec, note) -> int:
        part, colour, origin, M = spec
        i = m.add_at(part, colour, origin, M, note, check=False)
        solid.append(i)
        return i

    for fr, length, _ in frames:
        R, xs, o = _framed(fr)
        side = 1 if fr.o[2] > 0 else -1
        have, capped = {}, set()                              # u: the brick's index; the bricks a tile tops
        for u in range(length):
            x = u if xs > 0 else -u - 1
            spec = world(R, o, '87087', SKIRTING_BRICK, x, SKIRTING_Y, -1)
            cap = world(R, o, '3070b', SKIRTING_CAP, x, SKIRTING_Y + 3, -1)
            rib = ribs.get(tuple(round(v, 1) for v in spec[2]))
            if rib is not None:
                have[u] = rib
            elif clear(spec[0], spec[3], spec[2], side):
                have[u] = put(spec, 'skirting')
                out['bricks'] += 1
            if u in have and clear(cap[0], cap[3], cap[2], side):
                capped.add(u)                                 # (else a joint's link or the stem lies on it)
        out['runs'].append(sorted(have))
        for run in lib2._segments(sorted(have)):
            # the board: tiles on edge along the run, each on its bricks' inboard studs (60 to 80 LDU up)
            if board:
                ok = []
                for u in run:
                    x = u if xs > 0 else -u - 1
                    b = world(R, o, '3070b', SKIRTING_BOARD, 0, 0, 0, face='-z',
                              low=(x * STUD, SKIRTING_Y * PLATE + 4, -STUD - PLATE))
                    if clear(b[0], b[3], b[2], side):
                        ok.append(u)
                for seg in lib2._segments(ok):
                    at = 0
                    for n in lib2.split(len(seg), list(TILE_1XN), random.Random(len(seg))):
                        us = seg[at:at + n]
                        x = min(us) if xs > 0 else -max(us) - 1
                        put(world(R, o, TILE_1XN[n], SKIRTING_BOARD, 0, 0, 0, face='-z',
                                  low=(x * STUD, SKIRTING_Y * PLATE + 4, -STUD - PLATE)), 'skirting board')
                        out['boards'] += 1
                        at += n
                    for u in seg:                             # its bricks studded both sides
                        q = m.parts[have[u]]
                        q['part'] = '47905'
                        q['lo'], q['hi'] = lib2.box_of('47905', q['M'], q['origin'])
        for run in lib2._segments(sorted(capped)):
            at = 0
            for n in lib2.split(len(run), list(TILE_1XN), random.Random(len(run) + 1)):
                us = run[at:at + n]
                x = min(us) if xs > 0 else -max(us) - 1
                put(world(R, o, TILE_1XN[n], SKIRTING_CAP, x, SKIRTING_Y + 3, -1), 'skirting cap')
                out['caps'] += 1
                at += n
        # a brick a joint's link runs over the corner of (no square cap fits) but leaves its stud bare: a quarter-round
        # tile, its round edge toward the link (12 bare studs, one each side of every joint, beside the mast's crop)
        for u in sorted(set(have) - capped):
            x = u if xs > 0 else -u - 1
            for rot in range(4):
                q = world(R, o, '25269', SKIRTING_CAP, x, SKIRTING_Y + 3, -1, rot)
                if _quarter_clear(m, solid, q):
                    put(q, 'skirting cap')
                    out['caps'] += 1
                    break
    for a, b in joints:
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        ux, uz = (b[0] - a[0]) / d, (b[1] - a[1]) / d
        R = _cols((ux, 0.0, uz), (0.0, 1.0, 0.0), (-uz, 0.0, ux))
        spec = world(R, ((a[0] + b[0]) / 2, 0.0, (a[1] + b[1]) / 2), '3062b', SKIRTING_BRICK, -0.5, SKIRTING_Y, -0.5)
        # (round, so its sides stand 0.5 LDU in the ribs' along the chord as the link's studs are off, no corner
        # turned into them: its box, read as square, runs 1.4 in)
        if clear(spec[0], spec[3], spec[2], 1 if a[1] > 0 else -1, tol=1.6):
            put(spec, 'skirting')
            out['bricks'] += 1
    return out


# -- inside the hull: the floor, the sea chests, the half-decks and the cargo (vikingdeck) ------------------------
# The owner (12-31): "the floor of the viking boat looks like full on fucking garbage": bare reddish brown bricks at
# random heights, studs everywhere, the ends stepped staircases of the strakes' backs. Built now as the Gokstad and
# Oseberg ships were: loose boards over the frames, the crew on their sea chests.
# - **The floor** (`ship_floor`, vikingfloor): one sole from stem to stern out to the strakes' backs, closed by the
#   skirting (`skirting`) where a turned back runs across the lattice: on the sleeper, plates across the ship; then
#   boards fore and aft, 1 x 8 tiles in a running bond, in rows of dark tan and reddish brown from the centre line
#   out. No stud shows: where a chest, a figure or the fish stands, it stands on the plates' studs and covers them;
#   the cargo stands on a plate flush with the boards.
# - **The frames' heads**: the ribs up the strakes' backs and the joints' links end in studs over the floor; each
#   bare one is capped (a 1 x 1 tile on a rib, a link's top plate a tile of its length).
# - **The sea chests** (`sea_chests`): one under each rower, every one the same: a 2 x 2 box of reddish brown, an
#   iron band (dark bluish grey) under a dark brown lid of tiles, the lid's top CHEST_TOP plates up. The rower sits on
#   the one plate in the lid under his thighs (on two jumpers, a rower half a stud aft), raised on cushions to the
#   seat viking5 found for his hands at his loom. The figures do not move.
# - **The half-decks** (`end_decks`): at each end, beyond the lookout and the steersman, the deep narrow well between
#   the strakes' stepped backs is decked over with tiles at the height the inner strakes end (HALF_DECK_TOP), on a
#   post of bricks from the floor.
# - **The cargo** (`cargo_spots`, CARGO): a few things where the eye rests, in the gangway: water casks, a coil of
#   rope, the spare sail rolled, the bailer.
FLOOR_FILL = lib2.DARK_BROWN        # the hidden plates (reddish brown where a size is not made in dark brown)
# (the lead, look2: "stacked brown bricks with studs": a cushion plate stepped on the lid. Every box is now the same
# to its lid; a rower sitting higher has a folded fleece the box's size on it, its studs under him only)
CHEST_BODY, CHEST_BAND, CHEST_LID, CHEST_CUSHION = HULL, lib2.BLACK, lib2.DARK_BROWN, lib2.DARK_TAN
CHEST_TOP = 12                      # plates: every chest's lid (the floor's beams' studs at 6, its boards' top at 7)
# (white, the rolled sail was a slab from above; a 2 x 2 round brick's studs read as a block, not a coil; the bailer
# went with the lead's look2: the casks, the rope and the sail only)
CARGO = [('2489', lib2.DARK_BROWN, 'water cask'), ('2489', HULL, 'water cask'),
         ('30151a', lib2.DARK_TAN, 'coil of rope'), ('61678', lib2.DARK_RED, 'spare sail, rolled')]
FLOOR_SEED, CARGO_SEED = 31, 37     # their own draws: the sea's (viking_ship.sea) no longer hang on the floor's
# The half-decks: (where it starts, the far end), studs along the ship: the fore one under the lookout (he stands on
# it at x 21), the after one aft of the steersman (x -20, -19, on the floor at the tiller: his raised hand reaches over
# x -21). Each one's post stands on its first two studs (the floor's plates, no board there, under the first).
HALF_DECKS = {'fore': (20, 24), 'aft': (-22, -26)}


HALF_DECK_Z = (-2, 2)                 # the half-decks' rows: z from -2 to 1, inside the gunwales (look2: wider stuck out)


def half_deck_posts() -> set:
    """The floor cells the half-decks' bulkheads stand on (no board over them): the two in each deck's midships
    column on the centre line (the boards run on beside them to the skirting: four left two bare, vikingfloor)."""
    return {(x0, z) for x0, _ in HALF_DECKS.values() for z in (-1, 0)}


def _floor_plates(m: Model, spans: dict, y: int, rng: random.Random) -> int:
    """Plates at y across every column x of spans {x: (lo, hi)} (z from lo to hi - 1), each the whole span wide and
    so over the centre line: runs of columns with one span, cut along x into the sizes a plate that wide comes in."""
    by_w: dict = {}
    for a, b, part in lib2.PLATES_ALL:
        for w, n in ((a, b), (b, a)):
            by_w.setdefault(w, {})[n] = part
    n0 = m.count()
    xs = sorted(spans)
    runs: list = []
    for x in xs:
        if runs and runs[-1][-1] == x - 1 and spans[runs[-1][-1]] == spans[x]:
            runs[-1].append(x)
        else:
            runs.append([x])
    for run in runs:
        lo, hi = spans[run[0]]
        w = hi - lo
        sizes = by_w.get(w)
        if not sizes:                     # no plate this wide: two across, the one on the centre line wider
            raise ValueError(f'no plate {w} wide')
        x = run[0]
        for n in lib2.split(len(run), sorted(sizes), rng):
            part = sizes[n]
            colour = FLOOR_FILL if lib2.made_in(part, FLOOR_FILL) else HULL
            # a part's rot 0 lays its catalogue x along x: the one whose x extent is n
            b = lib2.body(part)
            rot = 0 if round((b[3] - b[0]) / STUD) == n else 1
            m.add(part, colour, x, y, lo, rot, note='floor fill')
            x += n
    return m.count() - n0


def _cap(m: Model, i: int, part: str, at: tuple = (0.0, 0.0, 0.0), note: str = 'frame head') -> bool:
    """A tile on part i's stud at `at` (in the part's own frame, on its top), turned as it is; none where it would
    run into a part beside (a tipped strake's rib leaning over the next: Tested, the audit's 1.2 LDU)."""
    p = m.parts[i]
    top = lib2.body(p['part'])[4]
    off = lib2.apply(p['M'], (at[0], top - lib2.body(part)[1], at[2]))
    o = p['origin']
    at_w = (o[0] + off[0], o[1] + off[1], o[2] + off[2])
    ob = lib2._obb_of(part, p['M'], at_w)
    near = set(m._near(tuple(v - 30 for v in at_w), tuple(v + 30 for v in at_w)))
    near |= {j for j, q in enumerate(m.parts)
             if q['grouped'] and max(abs(q['origin'][k] - at_w[k]) for k in range(3)) < 60}
    for j in sorted(near):              # (a group's parts, the hull's panels and ribs among them, are not in the grid)
        q = m.parts[j]
        if j != i and lib2._obb_hit(ob, lib2._obb_of(q['part'], q['M'], q['origin']), 0.3):
            return False
        if j != i and q['part'] == '87087':        # its side stud, 10 LDU under its top, 4 LDU out along its z
            c = lib2.apply(q['M'], (0.0, -10.0, 12.0))
            stud = (tuple(q['origin'][k] + c[k] for k in range(3)),
                    [tuple(q['M'][r][s] for r in range(3)) for s in range(3)], (6.0, 6.0, 2.0))
            if lib2._obb_hit(ob, stud, 0.3):
                return False
    m.add_at(part, p['colour'], at_w, p['M'], note, check=False)
    return True


def frame_heads(m: Model) -> dict:
    """Every rib and joint link standing over the floor with a bare stud on top: a link's whole top a tile of its
    length (nothing stands on it), a rib's a 1 x 1 tile, a lower link's middle stud (its ends carry the ribs) a 1 x 1
    tile. Returns {'tiled': links turned to tiles, 'capped': tiles added}."""
    floor = (7 * PLATE) - 0.5
    out = {'tiled': 0, 'capped': 0}

    def above(p, at) -> bool:          # anything standing on part p's top at its own point at (LDU, its frame)
        w = lib2.apply(p['M'], at)
        q = (p['origin'][0] + w[0], p['hi'][1], p['origin'][2] + w[2])
        for j in m._near((q[0] - 1, q[1] - 1, q[2] - 1), (q[0] + 1, q[1] + 1, q[2] + 1)):
            o = m.parts[j]
            if o is not p and abs(o['lo'][1] - q[1]) < 1.0 and o['lo'][0] < q[0] < o['hi'][0] \
                    and o['lo'][2] < q[2] < o['hi'][2]:
                return True
        return any(o is not p and abs(o['lo'][1] - q[1]) < 1.0 and o['lo'][0] < q[0] < o['hi'][0]
                   and o['lo'][2] < q[2] < o['hi'][2] for o in m.parts if o['grouped'])

    for i in range(m.count()):
        p = m.parts[i]
        if p['hi'][1] < floor:
            continue
        if p['note'] == 'rib' and p['part'] == '87087' and not above(p, (0, 0, 0)):
            out['capped'] += _cap(m, i, '3070b')
        elif p['note'] == 'joint link' and p['part'] == '3623':
            ends = [above(p, (dx, 0, 0)) for dx in (-20.0, 0.0, 20.0)]
            if not any(ends):
                p['part'] = '63864'
                out['tiled'] += 1
            elif not ends[1]:
                out['capped'] += _cap(m, i, '3070b')
    return out


def _stud_free(m: Model, i: int, at: tuple) -> bool:
    """Nothing on part i's stud at `at` (its own frame, on its top), whichever way the part faces: no part's body
    3 LDU out from the stud along the part's up (a thole's plate stands on its side, its stud outboard)."""
    p = m.parts[i]
    w = lib2.apply(p['M'], (at[0], lib2.body(p['part'])[4] + 3.0, at[2]))
    q = tuple(p['origin'][k] + w[k] for k in range(3))
    near = set(m._near(tuple(v - 1 for v in q), tuple(v + 1 for v in q)))
    near |= {j for j, o in enumerate(m.parts)
             if o['grouped'] and max(abs(o['origin'][k] - q[k]) for k in range(3)) < 80}
    for j in near - {i}:
        o = m.parts[j]
        c, A, h = lib2._obb_of(o['part'], o['M'], o['origin'])
        d = [q[k] - c[k] for k in range(3)]
        if all(abs(sum(d[k] * A[a][k] for k in range(3))) <= h[a] + 0.6 for a in range(3)):
            return False
    return True


# The gunwale's inside and the mast's foot, seen in every view (the lead, look2: "the shelf behind the shields and
# oar ports shows a long row of brown studs"; "the big dark brown block with studs at the mast's foot"): the parts
# whose bare studs a picture sees there, each stud a tile; an oar port with no oar a square tile, not a round one
# (it read as one more stud between the shields)
RAIL_CAPS = ('oar thole', 'shroud post', 'shroud post cleat')


def rail_caps(m: Model) -> dict:
    """Every bare stud of the parts noted RAIL_CAPS a 1 x 1 tile (none where it would run into a part beside), and
    the oar ports with no oar square tiles. Returns {'capped', 'ports'}."""
    import viking_ship as vs
    out = {'capped': 0, 'ports': 0}
    for i in range(m.count()):
        p = m.parts[i]
        if p['note'] == 'oar port' and p['part'] == '98138':
            p['part'] = '3070b'
            out['ports'] += 1
        elif p['note'] in RAIL_CAPS:
            for x, y, z in vs._stud_points(p['part'] + '.dat'):
                if abs(y) < 0.5 and _stud_free(m, i, (x, 0.0, -z)):
                    out['capped'] += _cap(m, i, '3070b', (x, 0.0, -z), note=p['note'] + ' cap')
    return out


def ship_floor(m: Model, end: int, keep: set, bare: set = frozenset()) -> dict:
    """The sole from stem to stern (vikingfloor): every cell from the centre line out to the strakes' backs whose
    boards' layer runs into nothing, flood-filled; under them the sleeper and plates across (the under-layer, wherever
    the hull's frame leaves room at its height), and over them the boards fore and aft, the longest tiles that fit,
    each row's joints SOLE_BOND studs on from the next's, in SOLE_WOODS by their row from the centre line. No board
    where something stands (keep: a chest, a figure, the fish, the cargo, the half-decks' posts: on the plates'
    studs). Then the frames' heads (`frame_heads`). Returns {'cells', 'plates', 'planks', 'heads', 'loose'}."""
    import viking_ship as vs
    rng = random.Random(FLOOR_SEED)
    # (the lookout stands up on the fore half-deck: the floor under him is boarded)
    x, z, rot = vs.POSTS['lookout at the prow']
    keep = (set(keep) - ({(x, z), (x, z + 1)} if rot % 2 else {(x, z), (x + 1, z)})) | half_deck_posts()
    reach = end - 3
    y = vs.DECK_Y
    near = {(x, z) for x in range(-end - 2, end + 2) for z in range(-7, 7)}
    # (no plate of the under-layer over a turned part's top studs at its foot: a footing brick's ran 4 LDU into
    # the plates over it, the audit)
    footed = set()
    for p in m.parts:
        if abs(p['hi'][1] - y * PLATE) < 0.5 and p['M'] not in [lib2.rot_y(r) for r in range(4)]:
            for sx, sy, sz in vs._stud_points(p['part'] + '.dat'):
                w = lib2.apply(p['M'], (sx, -sy, -sz))
                cx, cz = p['origin'][0] + w[0], p['origin'][2] + w[2]
                footed |= {(math.floor((cx + a) / STUD), math.floor((cz + b) / STUD)) for a in (-6, 6) for b in (-6, 6)}
    free = vs.free_cells(m, near, (y + 1) * PLATE + 0.5, (y + 2) * PLATE - 0.5)
    free -= set(bare)                                       # (what stands in the under-layer: the shroud posts)
    cells, todo = set(), [(x, z) for x in range(-reach, reach) for z in (-1, 0) if (x, z) in free]
    while todo:
        c = todo.pop()
        if c in cells or c not in free:
            continue
        cells.add(c)
        todo += [(c[0] + a, c[1] + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    # the sleeper along the keelson under the whole sole (every plate across is on it or tied by the boards to one
    # that is: beyond the half-decks' posts a column of plates held by nothing, the audit)
    deep = vs.free_cells(m, {(x, z) for x in range(-end - 2, end + 2) for z in (-1, 0)}, 2 * PLATE + 0.5,
                         y * PLATE - 0.5)
    lo, hi = -reach, reach
    while all((lo - 1, z) in cells and (lo - 1, z) in deep for z in (-1, 0)):
        lo -= 1
    while all((hi, z) in cells and (hi, z) in deep for z in (-1, 0)):
        hi += 1
    x = lo
    for n in lib2.split(hi - lo, [2, 3, 4, 6, 8], rng, avoid={-lo - 1, -lo + 1, -lo}):
        part = {2: '3003', 3: '3002', 4: '3001', 6: '2456', 8: '3007'}[n]
        m.add(part, HULL, x, 2, -1, 0, note='deck sleeper')
        x += n
    under = vs.free_cells(m, cells, y * PLATE + 0.5, (y + 1) * PLATE - 0.5) - footed
    plates = _sole_plates(m, under, y)
    boards = cells - keep
    planks, loose = 0, []
    for z in sorted({c[1] for c in boards}):
        k = z if z >= 0 else -1 - z                         # the row's place out from the centre line
        colour = SOLE_WOODS[k % len(SOLE_WOODS)]
        phase = (SOLE_BOND * k + (SOLE_LONG // 2 if z < 0 else 0)) % SOLE_LONG
        for seg in lib2._segments(sorted(x for (x, b) in boards if b == z)):
            pieces = _row_planks(seg[0], len(seg), phase, {x for x in seg if (x, z) in under})
            if pieces is None:
                loose.append((seg[0], z, len(seg)))
                continue
            at = seg[0]
            for n in pieces:
                m.add(lib2.TILE1[n], colour, at, y + 1, z, 0, note='floor board')
                at += n
                planks += 1
    heads = frame_heads(m)
    return {'cells': cells, 'plates': plates, 'planks': planks, 'heads': heads, 'loose': loose}


# The sole's boards (vikingfloor): the owner wanted "a deliberate two-colour wood pattern ... with no random colour
# patches": rows in turn from the centre line out, dark tan and reddish brown, the same on both sides; 1 x 8 tiles,
# each row's joints three studs on from the row inside it (a running bond), the two centre rows half a board apart
SOLE_WOODS = (lib2.DARK_TAN, HULL)
SOLE_LONG, SOLE_BOND = 8, 3


def _row_planks(x0: int, n: int, phase: int, held: set) -> list | None:
    """A row's n studs from x0 as tiles (TILE1's lengths), each over at least one stud of held (a plate under it):
    the fewest, their joints where the running bond puts them (x - phase a multiple of SOLE_LONG) where they can.
    None if no such split."""
    best: list = [(0.0, [])] + [None] * n
    for i in range(1, n + 1):
        for k in (8, 6, 4, 3, 2, 1):
            if k > i or best[i - k] is None or not any(x0 + j in held for j in range(i - k, i)):
                continue
            joint = i - k
            cost = best[joint][0] + 1.0 + (0.0 if joint == 0 or (x0 + joint - phase) % SOLE_LONG == 0 else 0.6)
            if best[i] is None or cost < best[i][0]:
                best[i] = (cost, best[joint][1] + [k])
    return None if best[n] is None else best[n][1]


def _sole_plates(m: Model, cells: set, y: int) -> int:
    """The under-layer: in each column x, each run of cells across the ship one plate across, or the fewest that
    make it up (the widest first, the one over the centre line on the sleeper); the boards tie the columns."""
    by_w: dict = {}
    for a, b, part in lib2.PLATES_ALL:
        for w, n in ((a, b), (b, a)):
            if n == 1:
                by_w[w] = part
    n0 = m.count()
    for x in sorted({c[0] for c in cells}):
        for run in lib2._segments(sorted(z for (a, z) in cells if a == x)):
            at = run[0]
            left = len(run)
            while left:
                w = max(k for k in by_w if k <= left)
                part = by_w[w]
                colour = FLOOR_FILL if lib2.made_in(part, FLOOR_FILL) else HULL
                b = lib2.body(part)
                rot = 0 if round((b[5] - b[2]) / STUD) == w else 1
                m.add(part, colour, x, y, at, rot, note='floor fill')
                at += w
                left -= w
    return m.count() - n0


def _chest_pieces(cells_x: tuple, cells_z: tuple, sx: int, seat: int, half: int, inner=None) -> list:
    """One sea chest's pieces [(part, colour, x, y, z, rot)] on the 2 x 2 cells (x0, x0 + 1) x (z0, z0 + 1), from
    the floor's plates' studs (y 6) to its lid's top at CHEST_TOP, with the rower's seat on it at `seat` (plates).
    A rower at CHEST_TOP sits on the lid's two studs (a 2 x 2 with them on one edge, 33909, in his column); a
    higher one on a folded fleece of 2 x 2 plates over a plain lid, its top the same edge-studded plate, or for a
    rower half a stud aft (half) two jumpers along the ship. With `inner` (a z), the body and its band stand on
    that row only (the outboard row is the hull's frame up to the lid), the lid the same 2 x 2."""
    x0, z0 = min(cells_x), min(cells_z)
    y = 6
    if inner is None:
        out = [('3003', CHEST_BODY, x0, y, z0, 0), ('3022', CHEST_BODY, x0, y + 3, z0, 0),
               ('3022', CHEST_BAND, x0, y + 4, z0, 0)]
    else:
        out = [('3004', CHEST_BODY, x0, y, inner, 0), ('3023', CHEST_BODY, x0, y + 3, inner, 0),
               ('3023', CHEST_BAND, x0, y + 4, inner, 0)]
    lid, top = CHEST_TOP - 1, seat - 1          # the lid's layer; the layer he sits on
    out += [('3022', CHEST_LID if k == lid else CHEST_CUSHION, x0, k, z0, 0) for k in range(lid, top)]
    colour = CHEST_LID if top == lid else CHEST_CUSHION
    if half:
        return out + [('15573', colour, x0, top, z, 0) for z in cells_z]
    # a 2 x 2 plate with its two studs on one edge (33909), turned so they stand in his column
    return out + [('33909', colour, x0, top, z0, 1 if sx == x0 else 3)]


def sea_chests(g: Model, row: dict, deck: set) -> dict:
    """viking_ship's rowers' plan with each chest built anew (`_chest_pieces`) under its rower: on the 2 x 2 under
    his seat studs and the column fore or aft of them clear of him, of the hull, oars and rig in g and of the other
    rowers and chests, on deck cells. Where the hull's frame (a rib, a joint link) stands in the outboard row below
    the lid, the body stands on the inboard row and the lid reaches over the frame. A rower with neither keeps his
    chest as planned. Returns row with its plan's chests and its 'cells' (the chests' cells: no board over them)
    replaced, and 'kept': rowers' ports kept."""
    import viking_ship as vs
    plan, cells, kept = [], set(), []
    figure_boxes = [[(q[0],) + lib2.box_of(q[0], q[3], q[2]) for q in parts] for _, parts, _, _ in row['plan']]
    placed: list = []
    top, lid = CHEST_TOP * PLATE, (CHEST_TOP - 1) * PLATE
    for k, (chest, parts, loom, key) in enumerate(row['plan']):
        zc, seat, sx, half = key
        side = loom['side']
        zs = tuple(sorted(((zc - STUD) // STUD, zc // STUD) if side > 0 else (-zc // STUD - 1, -zc // STUD)))
        zin = min(zs, key=lambda z: abs(z + 0.5))
        S = seat * PLATE
        best = None
        spans = ((sx - 1, sx),) if half else ((sx, sx + 1), (sx - 1, sx))
        for xs, narrow in [(xs, False) for xs in spans] + [(xs, True) for xs in spans]:     # whole bodies first
            foot = {(x, z) for x in xs for z in zs}
            body = {(x, zin) for x in xs}
            lo, hi = (min(xs) * STUD, 6 * PLATE, zs[0] * STUD), ((max(xs) + 1) * STUD, top, (zs[-1] + 1) * STUD)
            if not narrow and foot <= deck and vs.free_cells(g, foot, 6 * PLATE + 0.5, top) == foot:
                inner, boxes = None, [(lo, hi)]
            elif (narrow and body <= deck and vs.free_cells(g, body, 6 * PLATE + 0.5, top) == body
                  and vs.free_cells(g, foot - body, lid + 0.5, top) == foot - body):
                blo = (lo[0], lo[1], zin * STUD)
                inner, boxes = zin, [(blo, (hi[0], lid, blo[2] + STUD)), ((lo[0], lid, lo[2]), hi)]
            else:
                continue
            if any(vs._boxes_meet(a0, a1, b0, b1) for a0, a1 in boxes for b0, b1 in placed):
                continue
            # his own figure sits on the lid's studs only (nothing of him lower than a stud's height under the
            # lid's top); the others clear of the chest
            if any(vs._boxes_meet(lo, (hi[0], min(S, hi[1]) - 4.5, hi[2]), a, b) for _, a, b in figure_boxes[k]):
                continue
            if any(vs._boxes_meet(a0, a1, a, b) for a0, a1 in boxes
                   for j, fb in enumerate(figure_boxes) if j != k for _, a, b in fb):
                continue
            best = (xs, foot, boxes, inner)
            break
        if best is None:
            kept.append(loom['port'])
            plan.append((chest, parts, loom, key))
            cells |= {(x, z) for x in ((sx - 1, sx) if half else (sx,)) for z in zs}
            continue
        xs, foot, boxes, inner = best
        placed += boxes
        plan.append((_chest_pieces(xs, zs, sx, seat, half, inner), parts, loom, key))
        cells |= foot if inner is None else {(x, inner) for x in xs}     # (the outboard row boarded under the lid)
    return dict(row, plan=plan, cells=cells, kept=kept)


def cargo_spots(m: Model, deck: set, taken: set) -> list:
    """Where each of CARGO goes: [(part, colour, job, x, z, rot, cells)], each footprint on deck cells clear of taken,
    of the half-decks' posts and a stud from each other piece, its height clear of what is built over the deck,
    nearest the gangway (the centre line) first."""
    import viking_ship as vs
    rng = random.Random(CARGO_SEED)
    out, used = [], set(taken) | half_deck_posts()
    cells = sorted(deck)
    for part, colour, job in CARGO:
        tries = [(c, r) for c in cells for r in (0, 1, 2, 3)]
        rng.shuffle(tries)
        tries.sort(key=lambda t: abs(t[0][1] + 0.5))
        for (x, z), rot in tries:
            ox, oz, foot = vs.seat(part, rot, x, z)
            if not foot <= deck or foot & used:
                continue
            c = lib2.catalogue()[part]
            top = (vs.DECK_Y + 2) * PLATE + c['bounds_max'][1] - c['bounds_min'][1]
            if vs.free_cells(m, foot, (vs.DECK_Y + 1) * PLATE + 0.5, top) != foot:
                continue
            out.append((part, colour, job, ox, oz, rot, foot))
            used |= foot | {(a + i, b + j) for a, b in foot for i in (-1, 0, 1) for j in (-1, 0, 1)}
            break
    return out


HALF_DECK_TOP = 15                  # plates: where the inner strakes' backs end beyond the lookout and steersman
HALF_DECK_POST = 6                  # plates: the bulkhead's foot, on the floor's plates
HALF_DECK_RAIL = lib2.DARK_BROWN    # the deck's edge to midships, across the ship
HALF_DECK_WOODS = (lib2.DARK_TAN, HULL)
# (Tried: the last two columns two plates up with the sheer, the well 4 studs wide there; at the 06 angle the
# rise read as a tan block on the deck again; one plate up, the outer rows' tiles rested on nothing: the audit)
PLATE_1XN = {6: '3666', 4: '3710', 3: '3623', 2: '3023', 1: '3024'}
PLATE_2XN = {6: '3795', 4: '3020', 3: '3021', 2: '3022'}
TILE_1XN = {4: '2431', 3: '63864', 2: '3069b', 1: '3070b'}


def end_decks(m: Model, ends: dict | None = None) -> dict:
    """The half-deck at each end: ends {name: (x0, x1)} (default HALF_DECKS: studs, x0 the floor's end). Over the
    cells from x0 to x1 clear of everything in m at its height, flood-filled from the centre line within HALF_DECK_Z
    and each column no wider than the one before it (the deck narrows with the hull, never a cross): a layer of
    plates, then tiles with their top at HALF_DECK_TOP, the boards fore and aft and the edge to midships a dark rail
    across (no tile where something stands: the lookout's feet). Under that edge a bulkhead of bricks and a plate
    stands on the floor (a post on the centre line where the floor is narrower). Returns {name: {'cells', 'parts'}}.
    (look2: a step up to 144 by the stem read as a tan block, and the rows to z +-3 stuck out over the gunwale.)"""
    import viking_ship as vs
    out = {}
    for name, (x0, x1) in (ends or HALF_DECKS).items():
        n0 = m.count()
        step = 1 if x1 >= x0 else -1
        xs = list(range(x0, x1 + step, step))
        near = {(x, z) for x in xs for z in range(*HALF_DECK_Z)}
        top, plate = HALF_DECK_TOP * PLATE, (HALF_DECK_TOP - 2) * PLATE
        # (the lookout's feet reach 4 LDU into the plates' layer, round its studs: his cells are the plates' too)
        free = vs.free_cells(m, near, plate + 0.5, plate + PLATE) | (vs.crew_cells() & near)
        boards = vs.free_cells(m, near, plate + PLATE + 0.5, top)
        cells, prev = set(), None
        for x in xs:
            col = set()
            for z in (-1, 0):
                todo = [z] if (x, z) in free else []
                while todo:
                    c = todo.pop()
                    if c in col or (x, c) not in free:
                        continue
                    col.add(c)
                    todo += [c + 1, c - 1]
            col = col if prev is None else col & prev
            if not col:
                break
            cells |= {(x, z) for z in col}
            prev = col
        edge = sorted(z for (x, z) in cells if x == x0)
        if len(edge) < 2:
            out[name] = {'cells': set(), 'parts': 0}
            continue
        foot = {(x0, z) for z in edge}
        if vs.free_cells(m, foot, HALF_DECK_POST * PLATE + 0.5, plate) != foot:
            foot = {(x0, -1), (x0, 0)}
            if vs.free_cells(m, foot, HALF_DECK_POST * PLATE + 0.5, plate) != foot:
                out[name] = {'cells': set(), 'parts': 0}
                continue
        # a 1 x 2 x 2 brick and a plate across under each pair of its cells (7 plates: the floor's studs to the beams)
        zs = sorted(z for _, z in foot)
        for z in zs[::2] if len(zs) % 2 == 0 and zs == list(range(zs[0], zs[0] + len(zs))) else ():
            m.add('3245c', HULL, x0, HALF_DECK_POST, z, 1, note='half-deck bulkhead')
            m.add('3023', HULL, x0, HALF_DECK_POST + 6, z, 1, note='half-deck bulkhead')
        if len(zs) % 2 or zs != list(range(zs[0], zs[0] + len(zs))):
            for y in range(HALF_DECK_POST, HALF_DECK_TOP - 3, 3):
                lib2.fill(m, foot, y, HULL, rng=random.Random(5), kind='brick', note='half-deck bulkhead', along='z')
            for y in range(HALF_DECK_POST + 3 * ((HALF_DECK_TOP - 2 - HALF_DECK_POST) // 3), HALF_DECK_TOP - 2):
                lib2.fill(m, foot, y, HULL, rng=random.Random(5), kind='plate', note='half-deck bulkhead', along='z')
        # (dark tan and reddish brown: with tan the after deck was "the brightest patch on the ship", the lead, look7)
        wood = (lambda r: r.choice(HALF_DECK_WOODS))
        # each row's beam runs along the ship from over the bulkhead, longest first (across, or from a random fill,
        # the end columns rested on nothing: the audit, 4 and 8 parts "held by nothing")
        # (the middle two rows one 2-wide beam where their cells are the same: every column holds both)
        rows = {z: sorted((x for x, zz in cells if zz == z), key=lambda x: abs(x - x0)) for z in range(*HALF_DECK_Z)}
        pair = rows[-1] == rows[0]
        for z, run in rows.items():
            if pair and z == 0:
                continue
            while run:
                n = next(k for k in (6, 4, 3, 2, 1) if k <= len(run))
                if not (pair and z == -1):
                    m.add(PLATE_1XN[n], HULL, min(run[:n]), HALF_DECK_TOP - 2, z, 0, note='half-deck beam')
                elif n == 1:                   # a 1 x 2 across
                    m.add('3023', HULL, run[0], HALF_DECK_TOP - 2, z, 1, note='half-deck beam')
                else:
                    m.add(PLATE_2XN[n], HULL, min(run[:n]), HALF_DECK_TOP - 2, z, 0, note='half-deck beam')
                run = run[n:]
        rail = {c for c in cells & boards if c[0] == x0}
        lib2.fill(m, rail, HALF_DECK_TOP - 1, HALF_DECK_RAIL, rng=random.Random(7), kind='tile',
                  note='half-deck rail', along='z')
        # the planks: each row's along the ship from the end inward, so the end's beam and the next are under one
        # (a random fill laid a 1 x 2 across the end column alone: it and its beam held by nothing, the audit)
        rng = random.Random(7)
        for z in range(*HALF_DECK_Z):
            run = sorted((x for x, zz in (cells & boards) - rail if zz == z), key=lambda x: -abs(x - x0))
            while run:
                n = next(k for k in (4, 3, 2, 1) if k <= len(run))
                m.add(TILE_1XN[n], wood(rng), min(run[:n]), HALF_DECK_TOP - 1, z, 0, note='half-deck board')
                run = run[n:]
        out[name] = {'cells': cells, 'parts': m.count() - n0}
    return out



# The stem deck (vikingfloor, the owner 12-31: "the floor boards and the interior of the ship need to be flawless"):
# past the floor's end the strakes' backs close on the stem at 16 degrees, half a stud off the lattice, a well each
# side going down to the ground; no plate fits in it, from the floor or the stem. So it is closed from above, a plate
# over the half-deck, its edge out over the inner strakes' tops: from over the floor's end 2 x 2 tiles to z +-2
# studs on a 2 x 2 plate (the half-deck's own beams under), then on the stem post (built up through its notch) two
# 1 x 3 tiles across to z +-1.5 and a 1 x 2 jumper across to z +-1, the post's next plates on its stud. The inner
# strakes there end at the half-deck's top: strake 1's piece over it goes, strake 2's two rows are one. Strake 2's
# upper row held the bow's upper strakes (the audit: 16 parts each side held by nothing without it), so strake 3,
# whose back the deck stays inside, takes them: its 2 x 2 under the sheer and the 1 x 2 fore of it, over the deck,
# are a 1 x 2 under and a 1 x 4 over both. LDU, the bow's (the stern's turned about the upright).
STEM_DECK_X = (460, 500, 540, 560, 640)   # the floor's end; the post's notch; the jumper; its end; the post plate's
STEM_DECK_INNER = ('strake 1', 'strake 2')
STEM_DECK_ROW = {'3021': '3623', '3022': '3023b', '3020': '3710', '3795': '3666', '3023b': '3024'}


def stem_decks(m: Model) -> dict:
    """The stem deck at each end over the half-deck's forward end (STEM_DECK_X, module note above), after
    end_decks. Returns {'fore'|'aft': parts added less parts taken}."""
    import viking_ship as vs
    x_floor, x_notch, x_jump, x_end, x_plate = STEM_DECK_X
    top = HALF_DECK_TOP * PLATE
    out = {}
    for name, sgn in (('fore', 1), ('aft', -1)):
        n0, gone = m.count(), set()

        def span(p):                                   # the part's x along the ship from midships, LDU
            return (p['lo'][0], p['hi'][0]) if sgn > 0 else (-p['hi'][0], -p['lo'][0])

        def put(part, colour, x0, y, z0, rot, note):   # low corner at x0 (LDU from midships), y plates, z0 studs
            lo, hi = lib2.box_of(part, lib2.rot_y(rot), (0, 0, 0))
            xs = x0 if sgn > 0 else -(x0 + hi[0] - lo[0])
            return m.add(part, colour, xs / STUD, y, z0, rot, note=note, check=False)

        rows, post = {}, HULL
        for k, p in enumerate(m.parts):
            a, b = span(p)
            if p['note'] in STEM_DECK_INNER and b > x_notch and a < x_jump + 10 and p['lo'][1] > top - 20.5 \
                    and p['hi'][1] > top + 0.5:
                # an inner strake's piece over the deck: gone if wholly over it, else its lower row alone
                gone.add(k)
                if p['lo'][1] < top - 0.5:
                    q = STEM_DECK_ROW[p['part']]
                    lo, _ = lib2.box_of(q, p['M'], p['origin'])
                    o = (p['origin'][0], p['origin'][1] + p['lo'][1] - lo[1], p['origin'][2])
                    nlo, nhi = lib2.box_of(q, p['M'], o)
                    assert all(abs(nlo[i] - p['lo'][i]) < 0.1 and abs(nhi[i] - p['hi'][i]) < 0.1 for i in (0, 2)) \
                        and abs(nhi[1] - top) < 0.1, (p['part'], p['note'], p['lo'], p['hi'])
                    m.add_at(q, p['colour'], o, p['M'], p['note'], check=False)
            elif p['note'] == 'half-deck board' and b > x_floor + 0.5:
                # a board past the floor's end: 1 x 1 tiles from its aft end to there
                gone.add(k)
                rows[round(p['lo'][2] / STUD)] = p['colour']
                for x in range(round(a), x_floor, int(STUD)):
                    put('3070b', p['colour'], x, HALF_DECK_TOP - 1, round(p['lo'][2] / STUD), 0, 'half-deck board')
            elif p['note'] == 'stem aft' and abs(p['lo'][1] - (top - 3 * PLATE)) < 0.5 and abs(b - x_jump + 20) < 0.5:
                gone.add(k)                            # the notch's tile: a tile to the deck's end, a plate on
                post = p['colour']
                put('3070b', post, x_notch - STUD, HALF_DECK_TOP - 3, -0.5, 0, 'stem aft')
                put('3024', post, x_notch, HALF_DECK_TOP - 3, -0.5, 0, 'stem')
            elif p['note'] == 'stem' and p['part'] == '3666' and abs(p['lo'][1] - top) < 0.5 and abs(a - 520) < 0.5:
                gone.add(k)                            # the post's plate at the deck: the cover and a shorter plate
        # strake 3 over the deck: its 2 x 2 (rows 100-140) and the 1 x 2 fore of it (120-140) a 1 x 4 over both
        three = [(k, p) for k, p in enumerate(m.parts) if p['note'] == 'strake 3' and p['hi'][1] > top + 0.5
                 and p['lo'][1] < top + 0.5 and x_notch < span(p)[1] and span(p)[0] < x_end]
        two = [(k, p) for k, p in three if p['part'] == '3022' and p['lo'][1] < top - 0.5]
        one = [(k, p) for k, p in three if p['part'] == '3023b' and p['lo'][1] > top - 0.5]
        assert len(two) == 2 and len(one) == 2, (name, [(p['part'], p['lo'], p['hi']) for _, p in three])
        for (ka, a), (kb, b) in ((sorted(two, key=lambda kp: kp[1]['lo'][2])[i],
                                  sorted(one, key=lambda kp: kp[1]['lo'][2])[i]) for i in (0, 1)):
            assert a['M'] == b['M'], (a['M'], b['M'])
            gone |= {ka, kb}
            lo, _ = lib2.box_of('3023b', a['M'], a['origin'])
            m.add_at('3023b', a['colour'], (a['origin'][0], a['origin'][1] + a['lo'][1] - lo[1], a['origin'][2]),
                     a['M'], 'strake 3', check=False)
            o = ((a['origin'][0] + b['origin'][0]) / 2, b['origin'][1], (a['origin'][2] + b['origin'][2]) / 2)
            nlo, nhi = lib2.box_of('3710', b['M'], o)
            assert abs(nlo[1] - top) < 0.1 and abs(nhi[1] - top - STUD) < 0.1 and \
                abs(min(nlo[0], a['lo'][0], b['lo'][0]) - nlo[0]) < 0.1, (nlo, nhi, a['lo'], b['hi'])
            m.add_at('3710', b['colour'], o, b['M'], 'strake 3', check=False)
        assert len(gone) >= 6, (name, len(gone))
        for y in (HALF_DECK_TOP - 2, HALF_DECK_TOP - 1):
            put('3024', post, x_notch, y, -0.5, 0, 'stem')
        put('3022', HULL, x_floor, HALF_DECK_TOP - 1, -1, 0, 'stem deck')
        for z0, row in ((-2, -1), (0, 0)):
            put('3068b', rows.get(row, HALF_DECK_WOODS[row]), x_floor, HALF_DECK_TOP, z0, 0, 'stem deck')
        for x in range(x_notch, x_jump, int(STUD)):
            put('63864', post, x, HALF_DECK_TOP, -1.5, 1, 'stem deck')
        put('15573', post, x_jump, HALF_DECK_TOP, -1, 1, 'stem deck')
        put(PLATE_1XN[int((x_plate - x_end) // STUD)], post, x_end, HALF_DECK_TOP, -0.5, 0, 'stem')
        out[name] = m.count() - n0 - len(gone)
        _put_in_place(m, gone, n0)
    return out


def _put_in_place(m: Model, gone: set, n0: int) -> None:
    """Take the parts at indices gone (all under n0) out of m, the parts added from n0 on put in their places in
    order and the rest left at the end: every other part keeps its index. The ship's info holds indices made
    before: the steering oar's turntable and blade, the rig's pivot and yard (a drop here moved them, and the
    Steer motion turned another part)."""
    slots, new = sorted(gone), list(range(n0, m.count()))
    assert len(new) >= len(slots) and all(g < n0 for g in slots), (len(new), len(slots))
    to = {i: i for i in range(n0) if i not in gone}
    to |= {j: g for g, j in zip(slots, new)}
    to |= {j: n0 + k for k, j in enumerate(new[len(slots):])}
    parts = [None] * len(to)
    for i, k in to.items():
        parts[k] = m.parts[i]
    for key in list(m._grid):
        m._grid[key] = [to[i] for i in m._grid[key] if i in to]
    m.parts = parts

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


def link(m: Model, a: tuple, b: tuple, colour=HULL, ys: tuple | None = None) -> float:
    """1 x n plates at ys (default LINK_YS, read at the call) under, between and over the bricks of ribs standing
    at a and b ((x, z) LDU), set along the chord between them, a stud of each end on each. Returns the distance
    less the plate's (each stud is off by half of it)."""
    ys = LINK_YS if ys is None else ys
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


def hull_end(m: Model, x0: float, rng: random.Random, sides=(1, -1), rack: set | None = None,
             cut: tuple | None = None, sheer_face: bool = False, rail: tuple | None = None,
             rack_scarf: bool = False, fore_tholes: bool = False) -> dict:
    """The bow end of the hull from MID studs of midbody to the stem, both sides, with what holds it (module
    docstring). x0 (LDU, on the stud lattice) is the midbody's aft end. rack: with the shield rack along the
    midbody and the turns (`_rack_row`), its value the studs (from x0) whose ports are left bare. cut: where the
    midbody's aft end meets another end turned about (a whole ship, viking_ship): (the strakes whose faces reach a
    stud back over it, the strakes whose first stud is left for the other's), a scarf as at the joints.
    sheer_face: the bow panel's sheer wedges doubled at its face (`_panel_try`). rail: (u0, u1) the bow panel's
    sheer rail runs over (`rail_runs`), in place of the doubled wedges. rack_scarf: with a rack, the sheer strake
    scarfs over its joints too, lapped (`_rack_reach`, `_rack_lap`); else the rack butts at the joints. fore_tholes:
    the ports' thole bars reach fore (+u), over the laps' aft ends, so the laps are round-ended (`_rack_lap`). Returns per-panel infos, the joint
    links' spans and the stem's foot: {'panels', 'links', 'stem_x': LDU where the backs meet the stem's sides,
    'problems'}."""
    info = {'panels': [], 'links': [], 'problems': []}
    segs = [(0, MID)] + TURNS + [(BOW_DEG, BOW_LEN)]
    reach = _rack_reach([n for _d, n in segs], rack) if rack_scarf else {}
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
            if i == 0 and cut is not None and 1 in cut[1]:
                # the cut leaves strake 1's first stud for the other end's face, so the footing brick's stud there
                # holds nothing: a rib two bricks tall holds the panel by the strake over it (viking2's audit: the
                # bow's midbody, 159 parts, held by nothing, only resting on the base)
                ribs[0] = 1
            floored = linked | ({0} if i == 0 else set())
            held = {(u, 2 * r) for u in feet for r in range(ribs.get(u, 0) + 1)}
            over: dict = scarfs(i, len(frames) - 1)
            if rack_scarf:
                # the strakes' faces lap past each turned joint (`_face_lap`; the midship's meeting is straight)
                over['lapped'] = ({'fore'} if i < len(frames) - 1 else set()) | ({'aft'} if i > 0 else set())
                if rack is not None and i < len(frames) - 1 and g0 + length in rack:
                    # where the next panel's first stud is a port, its thole's plate, turned on its stud, reaches
                    # down over the strake under the rack's scarf: a lap there (a tile on the scarf's plate, or on a
                    # jumper half a stud back) stood 1.8 to 2.4 LDU into it, the audit, and laid from the next panel
                    # it stood on the reach, which runs 1.9 LDU proud of it there; that scarf's end is left square
                    over['unlapped'] = {STRAKES - 1}
            if i == 0 and cut is not None:
                over = dict(over, aft=set(cut[0]), cut0=set(cut[1]))
            if last and sheer_face:
                over = dict(over, sheer_face=True)
            if last and rail:
                over = dict(over, rail=rail)
            if last:
                over = dict(over, hood=True)
            if rack is not None:
                # the sheer strake scarfs at each joint from the panel whose end is a port (`_rack_reach`), its
                # whole wall (`_panel_try`'s stack); the strakes under it scarf as ever. The rack ends at the bow,
                # where the sheer rises off its row (on the bow, shields stood in each other)
                over = dict(over, aft=over['aft'] - {STRAKES}, cutL=over['cutL'] - {STRAKES},
                            cut0=over['cut0'] - {STRAKES}, stack=rack_scarf)
                # the shield of the jumper a scarf cuts hangs on the scarf's lap (`_rack_lap`), from the scarfing panel
                over['reach_shields'], over['round_lap'] = {}, set()
                if i in reach:
                    d, g = reach[i]
                    if d == 'fore':
                        over['fore'] = over['fore'] | {STRAKES}
                        if g is not None:
                            over['reach_shields'][length] = g
                        if i + 1 == len(frames) - 1 or fore_tholes:
                            over['round_lap'] = over['round_lap'] | {length}
                    else:
                        over['cutL'] = over['cutL'] | {STRAKES}
                if i - 1 in reach:
                    d, g = reach[i - 1]
                    if d == 'fore':
                        over['cut0'] = over['cut0'] | {STRAKES}
                    else:
                        over['aft'] = over['aft'] | {STRAKES}
                        if g is not None:
                            over['reach_shields'][-1] = g
                        if fore_tholes:
                            over['round_lap'] = over['round_lap'] | {-1}
                if not last:
                    over['rack'] = (g0, set(rack))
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
# The strakes end forward one above and ahead of the other (`_layer_ends`): the cutwater (taken as its chord, 4 -> 24
# LDU proud; the curve bulges ahead of it) stands ahead of them all with its foot at STEM_FORE
# (test_the_cutwater_is_one_curve_ahead_of_every_strake_end).
STEM_FORE = 32                          # studs from the midbody's aft end: the stem's face at the ground
# (studs ahead of STEM_FORE, curved slope), from the ground. The second's head (its flat end and cap, 200 to 240)
# stands between the dragon board's faces at their foot: the board is tied round it (`dragon_board`). viking2 tried
# the 4 x 1 to end the cutwater at the sheer: its arch under the thick end showed as a hole through the stem again
CUTWATER = [(0, '42022'), (1, '42022')]
CURVED_ROWS = {'42022': 6}
CURVED_PROUD = (4.0, 24.0)              # LDU proud of its base at its thin end and at its thick end
# each course's aft end, studs from the keel's end, so that no course's top stands over the sheer beside it (v12's
# stem rose 56 LDU over the sheer as a stair of bricks behind the neck: the lead's look); the ledge each step leaves on
# the course under it is tiled. The last course is its cutwater stud alone, a brick with no plates: the stem ends at
# the sheer's top (200 LDU) and the carved board starts there (viking2)
COURSE_AFT = [-2, -1, 1, 5, 6]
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
         avoid=frozenset(), side_studs: dict | None = None, caps: bool = True) -> dict:
    """The stem (comment above): its own two plates from the keel's end to its face, its courses from the jumpers
    up, a side-stud brick at each course's fore end carrying the cutwater's curved slopes. avoid: x (studs) its
    first course keeps its joints off (the keel's). side_studs: {course: x (studs)} laid as 1 x 1 bricks with a
    stud on each side (47905), for what is built on the stem's sides (drakkar's skin). caps: a 1 x 2 tile on each
    curved slope's head (without them its two studs show, 4 LDU proud, not 8: viking3's critics read the tiles as
    "two patches" on the stem). Returns {'parts', 'cutwater': `cutwater()`, 'top': LDU}."""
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
        fixed = sorted(s for s in (side_studs or {}).get(c, ()) if a <= s < held)
        for stop in fixed + [held]:
            for p in lib2.split(stop - x, list(STEM_PARTS), rng, avoid={j - x for j in below if x < j < stop}):
                m.add(STEM_PARTS[p], colour, x, yb, -0.5, 0, note='stem')
                x += p
                joints.add(x)
            if stop < held:
                m.add('47905', colour, stop, yb, -0.5, 0, note='stem side studs')
                x = stop + 1
                joints |= {stop, x}
        if held < f:
            m.add('87087', colour, held, yb, -0.5, 1, note='stem cutwater stud')
        if c == len(COURSE_AFT) - 1:
            break                                    # the last course: its brick alone, flush with the sheer's top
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
        if caps:
            m.add_at('3069b', colour, (base + 32.0, y1 - 20.0, 0.0), T, 'stem cutwater cap', check=False)
    return {'parts': m.count() - n0, 'cutwater': segs, 'top': (FOOT_Y + 5 * len(COURSE_AFT) - 2) * PLATE}


# -- the module ---------------------------------------------------------------------------------------------------
# -- the dragon ---------------------------------------------------------------------------------------------------
# The stem's head is one carved board (below). Aft, the sternpost rises in courses a stud thick, leaning aft: a 45
# degree slope behind and an inverted one in front, each course a stud aft of the one under it, so no seam runs up
# it; it ends in a tail curled over (an arch with a curved top).
DRAGON = 297                 # pearl gold: the gilded brow and the tail's eye (a red crest read as a cock's comb)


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


# -- the dragon as one carved board -------------------------------------------------------------------------------
# The lead's look at v9: curved slopes on both faces read as a stack of beads, a periscope. So the stem's head and
# neck are drawn in elevation as the hull is: one flat board, plates on edge with their studs outward on both faces
# of a core of bricks with studs on two opposite sides (47905), every slanted line of its outline a wedge plate's
# edge (`WEDGES`, `wedge_for`), tiles over the whole cells. A Viking stem is such a plank, carved.
# BOARD: its outline, counter-clockwise, (x studs, row): rows of 20 LDU from BOARD_Y0, x as the hull's (studs from
# the module's aft end, the bow at +x). It leans forward out of the cutwater, stands upright, then reaches forward
# into the head, which looks forward with an open jaw; the crest sweeps back past the head's back.
# viking2 (the lead's look at v12: it stood 18 bricks over the water, on a stair of stem bricks): the stem now ends at
# the sheer's top (200) and the board starts there, so the crown stands 16 bricks over the sea; its back rises
# straight from the sheer's end, then leans forward 1 in 2 and 2 in 1 into the nape, one S with the sheer.
# The cutwater's head (its second curved slope, up to 240, and its cap) stands between the faces at the root, so the
# board is held two ways that pass round it: the root brick on the stem's top (`BOARD_ROOT`, aft of the cutwater) and
# a spine of side-stud bricks ahead of it (`BOARD_SPINE`), joined through the faces, each face searched until it is
# one piece (`dragon_board`). Between the faces the gap is filled (`board_middle`), tiles on top, so no stud and no
# daylight shows from the bow or along the crest.
BOARD_Y0 = 204               # LDU: row 0's foot, 4 over the stem's top (a side stud stands 14 over its brick's foot)
# viking2's ship look (the lead: "the throat is a stair", "the head reads as a T-rex"): the neck's front and back
# are each one line at a steady lean (2 up for 1 on, two wedges each, parallel, the neck two studs through), and the
# head is a row lower and lighter: the lower jaw a row thick, the mouth a slot, the snout tapering along its top to
# the crown. A wedge plate's body is two studs deep inside its slanted edge, so a slant above and one below need four
# rows between them: the mouth's top is level, which frees the snout's top to slant. The crest the lead asked for,
# swept back over the nape, read to all four critics of rounds 2 and 3 as "a slab jutting off the back of the skull
# like a cap peak": the head's back now rounds over from the crown to the nape instead (an occiput a stud aft).
BOARD_NECK = [(32, 0), (34, 0), (35, 2), (36, 4)]                       # the front: one lean from the sheer to the chin
# the head: the jaw's underside (1 in 4), the lower jaw's tip, the open mouth (a slot), the snout, its top (1 in 3,
# then 1 in 2) to the crown, the head's back down (2 in 1) to the occiput
BOARD_HEAD = [(40, 5), (40, 6), (38, 6), (38, 7), (40, 7), (40, 8), (37, 9), (35, 10), (34, 10), (33, 8)]
BOARD_BACK = [(34, 6), (33, 4), (32, 2)]                                # the back: down the nape, one lean to the sheer
BOARD_ROOT = (32, 0)          # the root brick's (x, row): on the stem's top, its last cutwater stud
# the spine bricks' (x, row), ahead of the cutwater's head; even rows only: a row is a stud (20) and the middle's
# courses plates (8), so an odd row's brick stands 4 LDU over its plate (the tail's audit), and board_spine refuses it
BOARD_SPINE = [(33, 2), (35, 4), (35, 6), (34, 8), (35, 8)]   # (two at the crown: one under each of its wedges)
BOARD_EYE = (35, 7)                                                     # the eye's cell (both faces)
EYE = ('98138', DRAGON)       # a gold round tile
MIDDLE = 200.0                # LDU: the middle's plate lattice (the stem's top), between the faces


def board_outline() -> list:
    return BOARD_NECK + BOARD_HEAD + BOARD_BACK


def _pieces(occ: list) -> list:
    """The connected pieces of a panel's parts (occ, as `_drop_unheld` reads it: parts in neighbouring layers join
    where they share a whole cell): a list of sets of occ indices."""
    parent = list(range(len(occ)))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    by = {}
    for i, (_, y, conn, _a) in enumerate(occ):
        for c in conn:
            by.setdefault((y, c), []).append(i)
    for i, (_, y, conn, _a) in enumerate(occ):
        for c in conn:
            for j in by.get((y + 1, c), []):
                parent[find(i)] = find(j)
    out = {}
    for i in range(len(occ)):
        out.setdefault(find(i), set()).add(i)
    return list(out.values())


def board_seeds(spec: dict | None = None) -> list:
    """The (x, row) cells whose face plates sit on a held brick's side stud: the root and the spine."""
    spec = spec or DRAGON_BOARD
    return [spec['root']] + list(spec['spine'])


def board_face(side: int, poly: list, rng: random.Random, colour=HULL, eye: bool = True, pairs=(0, None),
               spec: dict | None = None) -> tuple:
    """One face of the board (side +1 starboard, -1 port): layer 0 plates on edge over the whole cells (two rows at
    a time from pairs[0]), a wedge on each slanted edge, layer 1 tiles over the whole cells and the wedges' (one row
    at a time, or two from pairs[1]; an eye's round tile at BOARD_EYE), all on the root's and the spine's side studs.
    pairs: a number (or None) each, or a function of (x, row) giving it. Returns (frame, its parts, info {'wedges',
    'plates', 'tiles', 'problems', 'dropped', 'pieces': how many separate pieces hold a seed, 'held': each one's
    seeds (indices into `board_seeds`), 'loose': how many hold none})."""
    spec = spec or DRAGON_BOARD
    name = spec["name"]
    fr = Frame((0.0, BOARD_Y0, side * STUD / 2), (1.0, 0.0, 0.0), (0.0, 0.0, float(side)))
    # the face's own cell z back to the outline's row, for a pairing by row
    pz = [(lambda x, z, f=p: f(x, z if fr.zs > 0 else -z - 1)) if callable(p) else p for p in pairs]
    loc = Model('board face')
    info = {'wedges': 0, 'plates': 0, 'tiles': 0, 'problems': [], 'dropped': 0}
    lp = [fr.loc(u, h) for u, h in poly]                  # the outline in the face's own frame
    occ = []
    taken = set()
    ends = set()                                          # the wedges' ends along x: the tiles bridge them
    n = len(lp)
    for i in range(n):
        a, b = lp[i], lp[(i + 1) % n]
        if abs(a[0] - b[0]) < 1e-9 or abs(a[1] - b[1]) < 1e-9:
            continue
        mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        # inside is to the left of a counter-clockwise edge (in the face's frame the turn may be mirrored)
        d = (b[0] - a[0], b[1] - a[1])
        ins = [(mid[0] - k * d[1] * 0.05, mid[1] + k * d[0] * 0.05) for k in (1, -1)]
        body = next((q for q in ins if _inside_any(lp, q)), None)
        w = wedge_for(a, b, body) if body else None
        if w is None:
            info['problems'].append(f'no wedge for {poly[i]} -> {poly[(i + 1) % n]}')
            continue
        part, rot, (X, Z), placed = w
        cells = _cells_of(placed)
        if set(cells) & taken:
            info['problems'].append(f'wedge {part} at {poly[i]} meets another')
        taken |= set(cells)
        loc.add(part, colour, X, 0, Z, rot, note=f'{name} board')
        ends |= {min(c[0] for c in cells), max(c[0] for c in cells) + 1}
        full = {c for c, a_ in cells.items() if a_ > 0.99}
        occ.append((len(loc.parts) - 1, 0, full, set(cells)))
        info['wedges'] += 1
    whole = set()
    xs = [q[0] for q in lp]
    zs = [q[1] for q in lp]
    for i in range(math.floor(min(xs)), math.ceil(max(xs))):
        for j in range(math.floor(min(zs)), math.ceil(max(zs))):
            if (i, j) in taken:
                continue
            c = _clip_any(lp, i, j)
            if c > 0.99:
                whole.add((i, j))
            elif c > 0.01:
                info['problems'].append(f'cell {(i, j)} cut but no wedge')
    n0 = loc.count()
    joints = _rows(loc, whole, 0, colour, rng, set(), f'{name} board', pair=pz[0], occ=occ)
    info['plates'] = loc.count() - n0
    # the eye's round tile, and spec's marks: {(x, row): (part, colour, up, what)}, a 1 x 1 in the tile layer whose
    # own +z looks up the board (up 1), down (-1) or either (0): a tooth plate's tooth into the open mouth, a brow
    # the tiles also over the wedges' whole cells (studs there): so each wedge is tied to the plates beside it
    full = {c for (_, y, conn, _a) in occ if y == 0 for c in conn}
    marks = dict(spec.get('marks', {}))
    if eye and spec['eye']:
        marks[tuple(spec['eye'])] = (EYE[0], EYE[1], 0, 'eye')
    marks = {(u, fr.cell_z(h)): (v, h) for (u, h), v in marks.items() if (u, fr.cell_z(h)) in whole | full}
    eye_c = set(marks)
    n0 = loc.count()
    # across where the wedges end: each row's tiles tie its plates and wedges along it; two rows at a time where
    # pairs[1] asks, which ties rows the plates under them pair apart
    _rows(loc, (whole | full) - eye_c, 1, colour, rng, joints | ends, f'{name} board', pair=pz[1],
          table=TILE_ALONG, occ=occ, table2=TILE2_ALONG, longest=True)
    for (u, z), ((part, col, up, what), h) in sorted(marks.items()):
        rot = 0 if up == 0 or (up > 0) == (fr.cell_z(h + 1) > z) else 2
        at = Model('mark')                                # the cell's own origin, then turned about its stud
        origin = at.parts[at.add(part, col, u, 1, z, 0)]['origin']
        loc.add_at(part, col, origin, lib2.rot_y(rot), f'{name} {what}')
        occ.append((len(loc.parts) - 1, 1, {(u, z)}, {(u, z)}))
    info['tiles'] = loc.count() - n0
    seed_of = {(x, fr.cell_z(h)): k for k, (x, h) in enumerate(board_seeds(spec))
               if _inside_any(lp, fr.loc(x + 0.5, h + 0.5))}
    seeds = set(seed_of)
    pieces = _pieces(occ)
    held = [{seed_of[c] for i in p if occ[i][1] == 0 for c in occ[i][2] & seeds} for p in pieces]
    info['held'] = [h for h in held if h]                 # each piece's seeds (board_seeds' indices)
    info['pieces'], info['loose'] = len(info['held']), len(pieces) - len(info['held'])
    info['dropped'] = _drop_unheld(loc, occ, seeds, info)
    return fr, loc, info


def _inside_any(poly: list, p: tuple) -> bool:
    """Point in a simple polygon (any turn, convex or not): ray casting."""
    inside = False
    for i in range(len(poly)):
        (x0, z0), (x1, z1) = poly[i - 1], poly[i]
        if (z0 > p[1]) != (z1 > p[1]):
            if p[0] < x0 + (p[1] - z0) * (x1 - x0) / (z1 - z0):
                inside = not inside
    return inside


def _clip_any(poly: list, i: int, j: int) -> float:
    """The share of cell (i, j) inside a simple polygon, by sampling (8 x 8)."""
    k = 8
    return sum(_inside_any(poly, (i + (a + 0.5) / k, j + (b + 0.5) / k)) for a in range(k) for b in range(k)) / k / k


def _level(y: float) -> int:
    """The middle's plate level of a height (LDU)."""
    return round((y - MIDDLE) / PLATE)


def board_spine(m: Model, colour=HULL, spec: dict | None = None) -> list:
    """The bricks whose side studs hold the faces: the root on the stem's top, and the spine's, each at its row's
    middle (a side stud 14 over its brick's foot). Returns them as the middle's anchors [(x, first level, last)]."""
    spec = spec or DRAGON_BOARD
    out = []
    for x, h in board_seeds(spec):
        foot = BOARD_Y0 + (h + 0.5) * STUD - SIDE_STUD
        if foot % PLATE:
            # a row is a stud and the middle's courses are plates: an odd row's brick hovers 4 LDU over its plate
            raise ValueError(f"{spec['name']}: a spine brick on row {h} stands between plate courses (even rows)")
        m.add('47905', colour, x, foot / PLATE, -0.5, 0, note=f"{spec['name']} core")
        out.append((x, _level(foot), _level(foot) + 2))
    return out


def board_middle(m: Model, poly: list, colour, anchors: list, inside: float = 0.97, name: str = 'dragon') -> dict:
    """The gap between the faces filled, studs up on the stem's plate lattice (MIDDLE), in every strip a stud wide and
    a plate tall that lies inside the outline (`inside` of it: 0.97 lets a tile's corner reach a crest's slant by a
    hair; under the faces' foot, down to the stem's top, as at the foot) and is clear of what stands there (the
    cutwater's head): plates where something stands on them, tiles where nothing does, long pieces whose joints stay
    off the level's under them, each tied by studs to a brick of the root or the spine (`anchors`), else left out
    (over the cutwater's head, under the back's first slant, nothing can hold them: a pocket behind the faces, out of
    sight from the bow). Returns {'parts', 'cells', 'studs_shown', 'dropped', 'groups': the anchors (indices) each
    tied piece of it joins}."""
    hs = [p[1] for p in poly]
    xs = [p[0] for p in poly]
    top = _level(BOARD_Y0 + max(hs) * STUD)
    held = {(x, k) for x, k0, k1 in anchors for k in range(k0, k1 + 1)}
    near = [p for p in m.parts if p['hi'][0] > min(xs) * STUD and p['lo'][1] < BOARD_Y0 + max(hs) * STUD
            and p['hi'][1] > MIDDLE and p['lo'][2] < 10 and p['hi'][2] > -10]

    def share(x, k):
        y0 = (MIDDLE + PLATE * k - BOARD_Y0) / STUD
        dy = PLATE / STUD
        n = 8
        return sum(_inside_any(poly, (x + (a + 0.5) / n, max(y0 + (b + 0.5) / n * dy, 1e-3)))
                   for a in range(n) for b in range(n)) / n / n

    cells = set()
    for x in range(min(xs), max(xs)):
        for k in range(top + 1):
            if (x, k) in held or share(x, k) < inside:
                continue
            lo = (x * STUD, MIDDLE + PLATE * k, -10.0)
            hi = (lo[0] + STUD, lo[1] + PLATE, 10.0)
            if any(all(min(hi[i], p['hi'][i]) - max(lo[i], p['lo'][i]) > 0.5 for i in range(3)) for p in near):
                continue
            cells.add((x, k))
    full = cells | held
    kind = {c: 'tile' if (c[0], c[1] + 1) not in full and (c[0], c[1] - 1) in full else 'plate' for c in cells}
    pieces = []                                            # (level, x0, x1, kind)
    below = set()
    for k in range(top + 1):
        row = sorted(x for x in range(min(xs), max(xs)) if (x, k) in cells)
        joints = set()
        for x0, x1 in _runs(row):
            x = x0
            while x < x1:
                e = x
                while e < x1 and kind[(e, k)] == kind[(x, k)]:
                    e += 1
                table = TILE_ALONG if kind[(x, k)] == 'tile' else PLATE_ALONG
                sizes = [n for n, p in table.items() if lib2.made_in(p, colour)]
                at = x
                for n in _long_split(e - x, sizes, {a - x for a in below if x < a < e}):
                    pieces.append((k, at, at + n, kind[(x, k)]))
                    at += n
                    if at < e:
                        joints.add(at)
                x = e
        below = joints
    # what holds what: a piece on the studs of a plate or brick under it, a brick on a plate's
    nodes = [('piece', k, x0, x1, kd) for k, x0, x1, kd in pieces] + [('brick', k0, x, x + 1, k1)
                                                                    for x, k0, k1 in anchors]
    parent = list(range(len(nodes)))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    def span(nd):
        return (nd[1], nd[4] if nd[0] == 'brick' else nd[1])
    for i, a in enumerate(nodes):
        for j, b in enumerate(nodes):
            if i != j and span(b)[0] == span(a)[1] + 1 and min(a[3], b[3]) > max(a[2], b[2]) and \
                    not (a[0] == 'piece' and a[4] == 'tile'):
                parent[find(i)] = find(j)
    roots = {find(len(pieces) + n) for n in range(len(anchors))}
    groups = {}
    for n in range(len(anchors)):
        groups.setdefault(find(len(pieces) + n), set()).add(n)
    out = {'cells': len(cells), 'parts': 0, 'dropped': 0, 'studs_shown': 0, 'groups': list(groups.values())}
    for i, (k, x0, x1, kd) in enumerate(pieces):
        if find(i) not in roots:
            out['dropped'] += 1
            continue
        table = TILE_ALONG if kd == 'tile' else PLATE_ALONG
        m.add(table[x1 - x0], colour, x0, MIDDLE / PLATE + k, -0.5, 0, note=f'{name} middle', check=False)
        out['parts'] += 1
        if kd == 'plate':
            out['studs_shown'] += sum(1 for x in range(x0, x1) if (x, k + 1) not in full)
    return out


# how each face's layers pair their rows, per column: ({x: from row}, every other column's), None one row at a time.
# The faces tie the root to the spine (the middle cannot: the cutwater's head stands between them), so the tiles
# pair rows 0 and 1 over the root's wedge and rows 1 and 2 over the neck's front wedge, and run along row 1 between;
# the plates pair the jaw's rows 4 and 5. Of 2,916 pairings 14 made v14's board one whole; a change to the outline
# asks the search again (viking2's dev/facesearch2.py; for the ship look's outline dev/newhead.py: 18 of 4,374,
# the plates paired from row 0 everywhere, the tiles one row at a time but over the back's lower wedge; for the
# crestless head, with a spine brick under each crown wedge, the tiles of x 32 and 33 paired from row 1). That
# pairing leaves a seam: on the lean neck no tile crosses x 33|34 from the stem's top to row 3 (the wedges there
# count as curves, which bridge nothing), 8 plates. The far face's tiles, one row at a time, bridge it on row 2,
# and the near face's tie the neck's foot to its spine: the board is one whole by both together
BOARD_PAIRS = (({}, 0), ({32: 1, 33: 1}, None))
BOARD_FAR = (({}, 0), ({}, None))
# critic round 2 (both): "a flat eye with no brow", "a plain slot with no teeth". In the tile layer: a tooth (49668,
# its tooth a stud long) up from the lower jaw's front and one down from the upper jaw a stud back, so they cross the
# slot side by side; a cheese slope over the eye. Round 3 (both): white teeth on white carrier plates read as buck
# teeth, and a black round tile for a nostril as a bolt; round 4 (both): tan carriers "square blocks with bare
# studs": the teeth are carved in the head's own wood (only their points show, in the open mouth), no nostril
BOARD_MARKS = {(39, 5): ('49668', HULL, 1, 'tooth'), (38, 7): ('49668', HULL, -1, 'tooth'),
               (35, 8): ('54200', HULL, 1, 'brow')}
# a carved board's whole spec: the dragon's, or the stern's tail (viking_ship's TAIL_BOARD) built the same way
DRAGON_BOARD = {'name': 'dragon', 'outline': BOARD_NECK + BOARD_HEAD + BOARD_BACK, 'root': BOARD_ROOT,
                'spine': BOARD_SPINE, 'eye': BOARD_EYE, 'pairs': BOARD_PAIRS, 'far': BOARD_FAR,
                'marks': BOARD_MARKS}


def dragon_board(m: Model, colour=HULL, seed: int = 7, spec: dict | None = None) -> dict:
    """The stem's head and the dragon as one carved board (comment above), or another board on the stem's top as
    spec draws it: the root and the spine, the middle between the faces, and both faces (spec's pairs): every piece
    of each face holds a seed, and the root, the spine, the middle and the faces are one whole, or it says so in
    'problems'."""
    spec = spec or DRAGON_BOARD
    n0 = m.count()
    poly = spec['outline']
    anchors = board_spine(m, colour, spec)
    out: dict = {'middle': board_middle(m, poly, colour, anchors, name=spec['name'])}
    def fns(spec_pairs):
        return tuple(lambda x, h, by=by, rest=rest: by.get((x, h), by.get(x, rest)) for by, rest in spec_pairs)
    rng = random.Random(seed)
    s = rng.random()          # both faces split alike, each the other's mirror, unless spec's 'far' pairs the far face
    faces = [board_face(side, poly, random.Random(s), colour, spec=spec,
                        pairs=fns(spec['pairs'] if side > 0 else spec.get('far', spec['pairs']))) for side in (1, -1)]
    groups = [set(g) for g in out['middle']['groups']] + [h for f in faces for h in f[2]['held']]
    whole = _parts_of(groups, len(anchors))
    for fr, loc, _ in faces:
        fr.place(m, loc)
    out.update({'faces': [f[2] for f in faces], 'problems': [p for f in faces for p in f[2]['problems']]})
    if whole > 1:
        out['problems'].append(f'the root and the spine are {whole} pieces')
    if any(f[2]['loose'] for f in faces):
        out['problems'].append(f"face pieces held by nothing: {[f[2]['loose'] for f in faces]}")
    out['parts'] = m.count() - n0
    return out


def _parts_of(groups: list, n: int) -> int:
    """How many pieces n things make when each group of them is joined."""
    parent = list(range(n))

    def find(a):
        while parent[a] != a:
            a = parent[a]
        return a
    for g in groups:
        g = sorted(g)
        for b in g[1:]:
            parent[find(b)] = find(g[0])
    return len({find(a) for a in range(n)})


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


# -- the oar bundle -----------------------------------------------------------------------------------------------
# Under sail the oars lie stowed in one slim bundle on the centre line, on two crutches on the keelson (the lead's
# look at the oar trees: "trees of studs"). Each crutch: 1 x 2 bricks across the keelson's two rows, and on top a
# 1 x 4 brick across whose four side studs face forward, on each a 1 x 1 plate whose clip stands up: four oars side
# by side, each in one clip on each crutch, blades forward. The crutches stand CRUTCH_GAP studs apart, both within
# the 80 LDU of an oar's shaft (its blade the rest of its 144).
SIDE_STUD = 14               # LDU over a brick's foot to its side stud's centre: 10 under its top, not its middle
                             # (at 12 the shrouds' ends and the oar clips stood 2 LDU off their studs, cutting into
                             # the strings' end rings: the sail's audit)
CRUTCH_COURSES = 2            # (viking2 critic round 4, both: the bundle "the tallest thing forward": lowered)
CRUTCH_GAP = 3
OAR_GRIP = 10                # LDU of shaft aft of the aft crutch's clip (the handle's ball)


def oar_bundle(m: Model, x: int, colour=HULL, oar=HULL) -> dict:
    """The oar bundle on two crutches on the keelson (its top at y 2), the aft one at x studs, the fore CRUTCH_GAP
    on. Returns {'crutches', 'oars', 'clips', 'reach': [(x0, x1) LDU each oar spans]}."""
    out = {'crutches': 0, 'oars': 0, 'clips': 0, 'reach': []}
    clip_up = ((0, 1, 0), (0, 0, 1), (1, 0, 0))        # the plate's studs forward, its clip up
    along = ((0, -1, 0), (0, 0, -1), (1, 0, 0))        # the oar's shaft (its -y) forward, the blade flat
    bars = []
    for xt in (x, x + CRUTCH_GAP):
        y = 2
        for _ in range(CRUTCH_COURSES):
            # two round posts, not a 1 x 2 pier (viking2's critic round 2, both: "heavy brick piers like a table")
            for z in (-1, 0):
                m.add('3062b', colour, xt, y, z, 0, note='oar crutch')
            y += 3
        m.add('30414', colour, xt, y, -2, 1, note='oar crutch')
        face = (xt + 1) * STUD
        sy = y * PLATE + SIDE_STUD
        for z in (-30, -10, 10, 30):
            m.add_at('60897', colour, (face + 8, sy, float(z)), clip_up, 'oar clip', check=False)
            out['clips'] += 1
            if xt == x:
                bars.append((face + 4, sy + 20, float(z)))     # the clip's bar: 4 LDU off the side stud, 20 over it
        out['crutches'] += 1
    for cx, by, bz in bars:
        m.add_at('2542', oar, (cx - OAR_GRIP, by, bz), along, 'oar', check=False)
        out['oars'] += 1
        out['reach'].append((cx - OAR_GRIP, cx - OAR_GRIP + 144))
    return out


# -- the mast, the yard and the sail ------------------------------------------------------------------------------
# The mast (2 x 2 round bricks) stands on the keel's crossbeam in its fish, a block four studs wide lying fore and
# aft around the mast's foot with rounded ends. On the mast's top a 2 x 2 jumper: the yard sits on its one stud, so
# it turns about the mast (the Brace motion), here braced BRACE degrees. The yard (1 x 31, two plates, joints
# broken) carries the sail on its top and, on its middle stud over the mast's axis, the masthead: two round bricks
# and a brick whose side stud looks forward, the forestay's (it runs to the stem in the whole ship).
# The sail (the lead's look at v2: "a striped wall: joints across every stripe, the belly only at the foot"): each
# stripe is one column of cloth, a smooth face of 2-wide tiles on 2-wide plates stood on edge (SNOT: the plates'
# studs look forward), two columns' tile joints never level, so no line runs across the sail. Each column hangs from
# an arm (a 1 x n tile on the yard, or on a jumper for a half stud) by one stud: a 1 x 1 brick with a side stud,
# hung by its top under three or four round plates, holds the plates' top row on its side stud, so the column turns
# about the hang to YAWS degrees. A 1 x 2 hanger would span the column, and two columns turned toward each other
# meet a stud behind the cloth first: the 1 x 1 leaves their turned corners free. DEPTHS and YAWS were searched
# together (scratch sail/fit.py): hang points on the half-stud lattice, each column a few degrees from the next
# (the curve across the whole width, the middle four studs flat), the seams between stripes 1.4 to 4.6 LDU, no two
# columns touching; a deeper belly (60 or 80 LDU) opens seams of 7 to 8. The
# shrouds (31L strings, their ends on single studs, so they lie at any slant) run from the mast's top course, side
# studs facing aft, out and down to chainplate posts on the crossbeam's ends, behind the sail, which hangs forward
# of the mast.
BRACE = 6.0
MAST_COURSES = 27
SAIL_STRIPES = {'red': (4, 15), 'dark red': (320, 15)}
DEPTHS = (40, 50, 60, 70, 80, 80, 80, 80, 80, 80, 70, 60, 50, 40)   # LDU forward of the mast's axis, a column each
YAWS = (15, 14, 13, 11, 6, 2, 0, 0, -2, -6, -11, -13, -14, -15)       # degrees each column turns back to its wing
YARD = ((12, 6, 12, 1), (1, 10, 10, 10))                # its two layers, aft to fore along it (31 studs)
SHROUD_Z = 180               # LDU out from the centre line: the chainplates (the hull's side is 140)
PIVOT = (('3680', 0), ('3679', 71))   # the turntable's base and top (made in black, and light bluish grey)
YARD_SEAT = (10.0, 0.0, 10.0)          # the yard's frame on the turntable: its forward row of studs
YARD_SEAT_PLATE = (6, '3795')         # the yard's middle piece over the turntable, as a 2 x 6
# a column's cloth, top down: (plates behind, tiles in front), studs each; the two kinds alternate, their joints
# (plates 8 / tiles 6, 12, 18; plates 16 / tiles 2, 8, 14, 20) never level and the plates' joint under a whole tile
CLOTH = (((8, 16), (6, 6, 6, 6)), ((16, 8), (2, 6, 6, 6, 4)))
CLOTH_PART = {'plate': {8: '3034', 16: '4282'}, 'tile': {2: '3068b', 4: '87079', 6: '69729'}}


def _arm(g: Model, d: int, hz: float, colour) -> int:
    """The arm out to a hang point d LDU forward of the yard's axis at hz, a tile (smooth on top; the hanger's round
    plates hold its underside): on the yard (d a whole number of studs), on a jumper on the yard (a half stud), or
    past the longest tile made a 1 x 4 plate with a 1 x 3 and a 1 x 2 tile over it, the 1 x 2 a stud past its end.
    Returns the plate layer under which the hanger's round plates start."""
    z = hz / STUD - 0.5
    n = int(d // STUD) + 1
    if d % STUD:
        g.add('3794b', colour, -0.5, 2, z, 0, note='sail arm')              # its stud a half stud ahead of the axis
        g.add(TILE_ALONG[int((d - 10) // STUD) + 1], colour, 0, 3, z, 0, note='sail arm')
        return 2
    if n in TILE_ALONG:
        g.add(TILE_ALONG[n], colour, -0.5, 2, z, 0, note='sail arm')
        return 1
    g.add(PLATE_ALONG[n - 1], colour, -0.5, 2, z, 0, note='sail arm')
    g.add(TILE_ALONG[n - 2], colour, -0.5, 3, z, 0, note='sail arm')
    g.add('3069b', colour, n - 2.5, 3, z, 0, note='sail arm')
    return 2


def _yard_group(stripes: tuple, colour=HULL) -> tuple:
    """The yard, the masthead, the arms and the sail in the yard's own frame (origin on the mast's axis at the
    yard's foot, x forward, z along the yard). Returns (model, columns' (hang point, yaw degrees))."""
    g = Model('yard')
    for layer, pieces in enumerate(YARD):
        k = -15.5
        for n in pieces:
            if layer == 0 and n == YARD_SEAT_PLATE[0]:
                # over the turntable a 2-wide plate on all four of its studs: the yard's 1 x 6 on two of them was
                # held "on 2 studs past where it lets go" (sail v6's audit)
                g.add(YARD_SEAT_PLATE[1], colour, -1.5, layer, k, 1, note='yard')
            else:
                g.add(PLATE_ALONG[n], colour, -0.5, layer, k, 1, note='yard')
            k += n
    for k in (0, 3):
        g.add('3062b', colour, -0.5, 2 + k, -0.5, 0, note='masthead')
    g.add('87087', colour, -0.5, 8, -0.5, 1, note='masthead forestay')
    g.add('6141', colour, -0.5, 11, -0.5, 0, note='masthead')
    # each half's columns hang by the stud toward their own end of the yard (the sail's middle at z -10)
    half = len(DEPTHS) // 2
    cols = []
    P = ((0, 1, 0), (1, 0, 0), (0, 0, -1))               # a plate or tile stood on edge: studs forward, length down
    for i, d in enumerate(DEPTHS):
        hx, hz, mid = float(d), STUD * (2 * i - 14 + (i >= half)), (10.0 if i < half else -10.0)
        cols.append(((hx, hz), float(YAWS[i])))
        under = _arm(g, d, hz, colour)
        for j in range(under + 2):                                   # round plates down to the yard's foot - 1
            g.add('6141', colour, hx / STUD - 0.5, under - j, hz / STUD - 0.5, 0, note='sail hanger')
        Y = lib2.yaw(YAWS[i])
        top = -PLATE                                                 # the column's top: under the round plates

        def put(part, x, y, z, M, note, c=stripes[i % 2]):
            o = lib2.apply(Y, (x, y, z))
            g.add_at(part, c, (hx + o[0], o[1], hz + o[2]), lib2.mul(Y, M), note, check=False)

        put('87087', 0.0, top, 0.0, lib2.rot_y(1), 'sail hanger')   # its side stud forward, 10 under its top
        plates, tiles = CLOTH[i % 2]
        for kind, run, x in (('plate', plates, 18.0), ('tile', tiles, 26.0)):
            y = top
            for n in run:
                put(CLOTH_PART[kind][n], x, y - 10 * n, mid, P, 'sail' if kind == 'tile' else 'sail backing')
                y -= STUD * n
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
    info: dict = {'fish': fish(m, colour)}
    y = 2
    for _ in range(MAST_COURSES):
        m.add('3941', colour, -1, y, -1, 0, note='mast')
        y += 3
    m.add('11211', colour, -1, y, -1, 3, note='mast head')        # its side studs aft: the shrouds
    m.add('3004', colour, 0, y, -1, 1, note='mast head')
    stud_y = y * PLATE + SIDE_STUD
    y += 3
    # the yard turns on a 2 x 2 turntable (the Brace motion) and sits on its forward pair of studs: on a jumper's one
    # stud the sail, half again as heavy in tiles and hung further forward than v2's bricks, tipped it off (the
    # audit's stand check, sail v4)
    R = lib2.yaw(BRACE)
    b = m.add(PIVOT[0][0], PIVOT[0][1], -1, y, -1, 0, note='mast head pivot')
    m.add_at(PIVOT[1][0], PIVOT[1][1], m.parts[b]['origin'], lib2.mul(R, m.parts[b]['M']), 'mast head pivot',
             check=False)                                       # the top turns with the yard
    y += 1
    g, cols = _yard_group(stripes, colour)
    for p in g.parts:
        o = lib2.apply(R, tuple(p['origin'][i] + YARD_SEAT[i] for i in range(3)))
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
# The seventeen (crewfigs; vikingfigs, the owner: "the minifigs dont look like vikings at all"), each a figure of
# its own: torso and face prints of ours (figprint, drawn as LDraw's own prints are), the library's Viking helmets
# (53450, 67037: never horns), beards, long hair and braids, the Celtic-hemmed legs. A figure's arms turn about their
# shoulder pins (the hand riding on the arm). Before them (viking1-5) ten town figures: smiling faces, bright shirts,
# plain caps and hoods.
import crewfigs  # noqa: E402

SKIN = crewfigs.SKIN
CREW = [crewfigs.realised(f) for f in crewfigs.ALL]
CAPE_LIFT = 2.0              # LDU a cape at the neck lifts the head (OMR 6040, 6041: cape 2 over the torso's origin)
_I = (1, 0, 0, 0, 1, 0, 0, 0, 1)


def _unit(v: tuple) -> tuple:
    n = math.sqrt(sum(c * c for c in v))
    return tuple(c / n for c in v)


def _rz(deg: float) -> tuple:
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return ((c, -s, 0), (s, c, 0), (0, 0, 1))


def _rx(deg: float) -> tuple:
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return ((1, 0, 0), (0, c, -s), (0, s, c))


def _flat(M) -> tuple:
    return tuple(v for row in M for v in row)


def body(f: dict, lift: float = 0.0, seated: bool = False) -> list:
    """A figure's parts but its arms and hands, in LDraw's frame from where its feet stand: [(part, colour, place,
    matrix)]. Seated, the legs turn up level about the hips."""
    legs = _flat(_rx(-90.0)) if seated else _I
    (hips, right, left), lc = f['legs']
    face_M = (-1, 0, 0, 0, 1, 0, 0, 0, -1) if f.get('face_turned') else _I
    group = [(right, lc, (0, -28, 1.25), legs), (left, lc, (0, -28, 1.25), legs), (hips, lc, (0, -40, 0), _I),
             (f['torso'][0], f['torso'][1], (0, -72, 0), _I),
             (f['face'], SKIN, (0, -96 - lift, 0), face_M), (f['head'][0], f['head'][1], (0, -96 - lift, 0), _I)]
    # a stickered torso's films, front and back, on its faces in the torso's colour (crewfigs.stickers_of)
    for pid, (at, M) in zip(f.get('stickers') or (), (crewfigs.F.ON_FRONT, crewfigs.F.ON_BACK)):
        group.append((pid, f['torso'][1], (at[0], -72 + at[1], at[2]), _flat(M)))
    if f['beard']:
        group.append((f['beard'][0], f['beard'][1], (0, -72 - lift, 0), _I))
    if f['cape'] is not None:
        group.append(('4524', f['cape'], (0, -72 - lift, 0), _I))
    return group


def arm(sx: int, raise_: float) -> tuple:
    """An arm (sx 1 its left, -1 its right) raised raise_ degrees forward and up about its pin, in LDraw's frame:
    (pin, the arm's matrix, the hand's place, its matrix): lib2.minifig's, the arm turned out 10 degrees."""
    pin = (15.5 * sx, -63.99, -0.1)
    Ma = ((0.99, 0.17 * sx, 0), (-0.17 * sx, 0.99, 0), (0, 0, 1))
    hand = (23.66 * sx, -46.13, -10.0)
    Mh = ((0.99, 0.12 * sx, -0.12 * sx), (-0.17 * sx, 0.7, -0.7), (0, 0.71, 0.71))
    R = _rx(-raise_)                                  # forward and up: the hand toward the face's side (-z)
    off = lib2.apply(R, tuple(hand[i] - pin[i] for i in range(3)))
    return pin, lib2.mul(R, Ma), tuple(pin[i] + off[i] for i in range(3)), lib2.mul(R, Mh)


def stand_at(x: int, y: int, z: int, rot: int) -> tuple:
    """Where a figure's feet go standing on studs (x, x + 1 along x at row z, rot even; else (x, z), (x, z + 1))."""
    return ((x + 1) * STUD, y * PLATE, z * STUD + STUD / 2) if rot % 2 == 0 else \
        (x * STUD + STUD / 2, y * PLATE, (z + 1) * STUD)


def lay_group(m: Model, group: list, feet: tuple, rot: int, note: str) -> list:
    Ry = lib2.rot_y(rot)
    out = []
    for (part, colour, pos, mat) in group:
        o, M = lib2.from_ldraw(pos, mat)
        w = lib2.apply(Ry, o)
        out.append(m.add_at(part, colour, tuple(feet[i] + w[i] for i in range(3)), lib2.mul(Ry, M),
                            note=note, check=False))
    return out


def crewman(m: Model, x: int, y: int, z: int, rot: int, f: dict, note: str = 'crew') -> list:
    """One of CREW standing on studs (x, x + 1 along x at row z) at y plates, facing +z turned rot quarter turns
    (as lib2.minifig, whose placings it shares), its arms raised about their pins (f['raise'], its left then right)."""
    group = body(f, CAPE_LIFT if f['cape'] is not None else 0.0)
    for part, sx, raise_ in (('3819', 1, f['raise'][0]), ('3818', -1, f['raise'][1])):
        pin, Ma, at, Mw = arm(sx, raise_)
        group.append((part, f['arms'], pin, _flat(Ma)))
        group.append(('3820', SKIN, at, _flat(Mw)))
    return lay_group(m, group, stand_at(x, y, z, rot), rot, f'{note}: {f["job"]}')


def crew_text(name: str, lines: list, m: Model) -> str:
    """A model's file: its lines, and the crew's prints it carries (figprint: a multi-part document, the model its
    first file, each print a part file after it)."""
    return crewfigs.F.mpd(name, lines, [p['part'] for p in m.parts])


def write_ldr(m: Model, path, title: str | None = None) -> Path:
    """lib2's Model.write_ldr, with the crew's prints carried."""
    path = Path(path)
    head = [f'0 {title or m.name}', f'0 Name: {path.name}', '0 Author: Brickworks technique library (lib2)',
            '0 !LDRAW_ORG Unofficial_Model', '']
    path.write_text(crew_text(path.name, head + m.ldr_lines(), m), encoding='utf-8')
    return path


LINEUP_RAISE = (25, 25)       # the rowers in the lineup: arms a little forward, as they reach for the looms


def module_crew(back: bool = False) -> tuple:
    """The seventeen standing in a row on a deck strip, four studs apart (at three, neighbours' hands met), facing the
    Hero (back: turned away), the rowers' arms a little forward. The deck is two layers whose joints differ, so it is
    one piece."""
    m = Model('longship crew' + (', from behind' if back else ''))
    n = len(CREW)
    for x in range(0, 4 * n + 1, 10):
        m.add('3832', HULL, x, 0, -1, 0, note='deck')
    for x in range(-5, 4 * n + 1, 10):              # from -5: the first figure stands on this layer too
        m.add('3832', HULL, x, 1, -1, 0, note='deck')
    for i, f in enumerate(CREW):
        if f['job'].startswith('rower'):
            f = {**f, 'raise': LINEUP_RAISE}
        crewman(m, 4 * i + 1, 2, 0, 2 if back else 0, f)
    return m, {'figures': n, 'problems': list(m.problems)}


def turned(m: Model, deg: float, name: str | None = None) -> Model:
    """The model turned deg about the upright through the origin (the Hero looks from -x, +z: a bow built toward +x
    is turned 180 to face it)."""
    R = lib2.yaw(deg)
    out = Model(name or m.name)
    for p in m.parts:
        out.add_at(p['part'], p['colour'], lib2.apply(R, p['origin']), lib2.mul(R, p['M']), p['note'], check=False)
    out.problems = list(m.problems)
    return out


CRUTCH_AT = 3                # the oar bundle's aft crutch (studs from the module's aft end)


def module(seed: int = 7, dragon_on: bool = False, gunwale: bool = False) -> tuple:
    """The hull technique at full size: MID studs of midbody and the bow end to the stem, both sides, on the ground
    (the sea comes with STAGE2), turned so the bow faces the Hero; with dragon_on, the dragon on the stem; with
    gunwale, the shield rack (its first port, at the cut amidships, left bare to show it) and the oar bundle with
    their oars. Returns (model, info)."""
    rng = random.Random(seed)
    m = Model('longship hull, bow end' + (' with the dragon' if dragon_on else '') +
              (' and the gunwale' if gunwale else ''))
    info = hull_end(m, 0.0, rng, rack={1} if gunwale else None)
    info['keel_end'] = keel_end(info['stem_x'])
    info['keel'] = keel(m, 0, info['keel_end'], rng)
    info['stem'] = stem(m, info['keel_end'], rng, avoid=info['keel']['keel_joints'])
    if dragon_on:
        info['dragon'] = dragon_board(m)
        info['problems'] += info['dragon']['problems']
    if gunwale:
        info['oars'] = oar_bundle(m, CRUTCH_AT)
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
    # longship.py OUT_DIR: each technique's module as the LOOK showed it (hull, the dragon's board, sternpost,
    # gunwale, both sails, crew), with its parts, its problems and check_design's seams; the whole ship is
    # viking_ship.py's
    import signalbox
    out = Path(sys.argv[1] if len(sys.argv) > 1 else '.')
    out.mkdir(parents=True, exist_ok=True)
    builds = [('hull', lambda: module())]
    builds += [('dragon_board', lambda: module(dragon_on=True))]
    builds += [('stern', module_sternpost), ('gunwale', lambda: module(gunwale=True))]
    builds += [(f'sail_{k.replace(" ", "")}', lambda k=k: module_sail(k)) for k in SAIL_STRIPES]
    builds += [('crew', module_crew), ('crew_back', lambda: module_crew(back=True))]
    for name, make in builds:
        m, info = make()
        write_ldr(m, out / f'{name}.ldr')
        print(f'{name}.ldr', m.count(), 'parts;', len(info['problems']), 'problems;', len(signalbox.seams(m)),
              'seams')
        for p in info['problems'][:5]:
            print('  ', p)
