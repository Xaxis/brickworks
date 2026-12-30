"""lib2: a master technique library for generated LEGO designs.

The designers' generators (bench/results/*/designs/*/lib.py) could lay boxy walls, smooth tile roofs, rectangular
plates, plate trees and flat tiled water, and every build read boxy and plain (owner, 12-10: "not like the slop
garbage youve made so far"). Each function here lays one technique the way official sets and top MOCs build it,
mined from LDraw's Official Model Repository (tools/designlib/TECHNIQUES.md says which set and how), at a place
and a size, in real parts, in colours each part is made in, every part seated on a stud or a side stud so the
app's check_design and src/dev/roof_audit.gd --gate pass it.

Frame: the app's (and the catalogue's): x studs across, z studs deep, y plates up, the low corner of a part's
body. A part's rot turns it about the upright: what faces +z at rot 0 faces +x at rot 1, -z at 2, -x at 3. A
slope at rot 0 runs down toward +z. Internally every part is an origin and a 3x3 turn in LDU in that frame
(Y up); write_ldr turns it into LDraw's (Y down, Z flipped: a half turn about x).

    from lib2 import Model, thatch_roof
    m = Model('cottage')
    thatch_roof(m, x=0, y=12, z=0, length=12, depth=8, seed=3)
    m.write_ldr('cottage.ldr')

Every module takes a seeded random, so a design is the same each run and a new seed gives a new hand.
"""
from __future__ import annotations

import json
import math
import random
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CATALOGUE = ROOT / 'assets' / 'generated' / 'catalogue.json'
STUD, PLATE = 20.0, 8.0

# LDraw colours used here, by name.
BLACK, BLUE, GREEN, RED, WHITE, TAN, ORANGE = 0, 1, 2, 4, 15, 19, 25
BRIGHT_GREEN, LIME, DARK_TAN, REDDISH_BROWN, LBG, DBG = 10, 27, 28, 70, 71, 72
MEDIUM_NOUGAT, NOUGAT, DARK_GREEN, DARK_BROWN, DARK_RED = 84, 92, 288, 308, 320
DARK_BLUE, DARK_AZURE, MEDIUM_AZURE, OLIVE_GREEN, SAND_GREEN = 272, 321, 322, 330, 378
YELLOWISH_GREEN, DARK_ORANGE, BRIGHT_PINK, DARK_PINK, YELLOW = 326, 484, 29, 5, 14
TRANS_CLEAR, TRANS_LIGHT_BLUE, TRANS_YELLOW, PEARL_GOLD, FLAT_SILVER = 47, 43, 46, 297, 179

_CAT: dict | None = None


def catalogue() -> dict:
    global _CAT
    if _CAT is None:
        data = json.load(open(CATALOGUE))
        _CAT = {p['id']: p for p in data['parts']}
    return _CAT


def made_in(part: str, colour: int) -> bool:
    p = catalogue().get(part)
    if p is None:
        return False
    cols = p.get('colors')
    return not cols or colour in cols


# Where a part's catalogue bounds hold more than its lattice body (a clip, a leaf, a drooping frond): its body box
# in its own frame, (x0, y0, z0, x1, y1, z1), LDU.
BODY = {
    '63868': (-20, -8, -10, 20, 0, 10), '61252': (-10, -8, -10, 10, 0, 10), '15712': (-10, -8, -10, 10, 0, 10),
    '4081b': (-10, -8, -10, 10, 0, 10), '60478': (-20, -8, -10, 20, 0, 10), '48336': (-20, -8, -10, 20, 0, 10),
    '32607': (-10, -8, -10, 28, 0, 26),     # its three leaves reach 18 LDU past its own cell (+x and +z)
    '33291': (-10, -8, -10, 10, 0, 10), '6148': (-10, -8, -10, 10, 0, 10), '15279': (-10, 0, -10, 10, 16, 10),
    '3742': (-10, 0, -10, 10, 4, 10), '24855': (-10, -8, -10, 10, 0, 10), '30176': (-10, -24, -10, 10, 0, 10),
    '6255': (-10, -16, -10, 10, 0, 10), '98262': (-20, -24, -20, 20, 0, 20), '4589': (-10, -24, -10, 10, 0, 10),
}


def _r(v: float, q: float) -> float:
    return round(v / q) * q


def body(part: str) -> tuple:
    """The part's lattice body box in its own frame: bounds with the studs on top stripped, snapped to the lattice."""
    if part in BODY:
        return BODY[part]
    p = catalogue()[part]
    b0, b1 = p['bounds_min'], p['bounds_max']
    y1 = b1[1]
    if abs((y1 % 8) - 4) < 0.7:
        y1 -= 4
    return (_r(b0[0], 10), _r(b0[1], 8), _r(b0[2], 10), _r(b1[0], 10), _r(y1, 8), _r(b1[2], 10))


def rot_y(rot: int) -> tuple:
    c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][rot % 4]
    return ((c, 0, s), (0, 1, 0), (-s, 0, c))


def yaw(deg: float) -> tuple:
    a = math.radians(deg)
    c, s = round(math.cos(a), 6), round(math.sin(a), 6)
    return ((c, 0, s), (0, 1, 0), (-s, 0, c))


# The turn that stands a part's studs toward a face (+z: its top looks along +z).
FACE = {
    'up': ((1, 0, 0), (0, 1, 0), (0, 0, 1)),
    'down': ((1, 0, 0), (0, -1, 0), (0, 0, -1)),
    '+z': ((1, 0, 0), (0, 0, -1), (0, 1, 0)),
    '-z': ((1, 0, 0), (0, 0, 1), (0, -1, 0)),
    '+x': ((0, 1, 0), (-1, 0, 0), (0, 0, 1)),
    '-x': ((0, -1, 0), (1, 0, 0), (0, 0, 1)),
}


def mul(a: tuple, b: tuple) -> tuple:
    return tuple(tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3))


def apply(m: tuple, v: tuple) -> tuple:
    return tuple(sum(m[i][k] * v[k] for k in range(3)) for i in range(3))


def box_of(part: str, M: tuple, origin: tuple) -> tuple:
    x0, y0, z0, x1, y1, z1 = body(part)
    pts = [apply(M, (x, y, z)) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    lo = tuple(min(p[i] for p in pts) + origin[i] for i in range(3))
    hi = tuple(max(p[i] for p in pts) + origin[i] for i in range(3))
    return lo, hi


# Parts that read as something else at minifig scale, each judged so more than once: placing one is a problem
MISREAD = {
    '15279': 'grass stem: its curled tip read as a fern frond or a tentacle (the stream bank\'s critic), a dot or '
             'a dropped piece (the mill\'s verge, the lead), a giant fiddlehead hiding a lorry\'s side (the lorry, '
             'the lead); a low tuft is 32607 on a plate',
}


class Model:
    """Parts in LDU, Y up, with a lattice-box overlap check, a colour check and the misread parts (MISREAD) as they
    are added."""

    def __init__(self, name: str = 'model'):
        self.name = name
        self.parts: list[dict] = []
        self.problems: list[str] = []
        self._grid: dict = defaultdict(list)

    # -- adding ---------------------------------------------------------------------------------------------
    def add_at(self, part: str, colour: int, origin: tuple, M: tuple = FACE['up'], note: str = '',
               check: bool = True) -> int:
        if part not in catalogue():
            self.problems.append(f'no part {part} [{note}]')
        elif not made_in(part, colour):
            self.problems.append(f'{part} is not made in colour {colour} [{note}]')
        if part in MISREAD:
            self.problems.append(f'{part} [{note}] reads badly: {MISREAD[part]}')
        lo, hi = box_of(part, M, origin)
        idx = len(self.parts)
        rec = {'part': part, 'colour': colour, 'origin': tuple(round(v, 4) for v in origin), 'M': M,
               'note': note, 'lo': lo, 'hi': hi, 'grouped': not check}
        if check:
            for other in self._near(lo, hi):
                o = self.parts[other]
                if all(min(hi[i], o['hi'][i]) - max(lo[i], o['lo'][i]) > 1.0 for i in range(3)):
                    self.problems.append(f'overlap {part}[{note}] at {_fmt(lo)} with #{other} {o["part"]}'
                                         f'[{o["note"]}] at {_fmt(o["lo"])}')
            for key in self._keys(lo, hi):
                self._grid[key].append(idx)
        self.parts.append(rec)
        return idx

    def add(self, part: str, colour: int, x: float, y: float, z: float, rot: int = 0, note: str = '',
            check: bool = True) -> int:
        """A part face up with its body's low corner at x, z studs and y plates."""
        M = rot_y(rot)
        lo, _ = box_of(part, M, (0, 0, 0))
        origin = (x * STUD - lo[0], y * PLATE - lo[1], z * STUD - lo[2])
        return self.add_at(part, colour, origin, M, note, check)

    def add_face(self, part: str, colour: int, face: str, low: tuple, spin: int = 0, note: str = '',
                 check: bool = True) -> int:
        """A part with its studs toward face ('+z', '-x', ...), turned spin quarter turns about that line, its
        body's low corner at low (LDU: x, y, z)."""
        M = mul(_spin(face, spin), FACE[face])
        lo, _ = box_of(part, M, (0, 0, 0))
        origin = (low[0] - lo[0], low[1] - lo[1], low[2] - lo[2])
        return self.add_at(part, colour, origin, M, note, check)

    def on_stud(self, part: str, colour: int, sx: float, sy: float, sz: float, deg: float = 0.0, note: str = '',
                check: bool = True) -> int:
        """A part whose origin is one of its own anti-studs (a leaf, a flower, a round plate), seated on the stud
        of cell (sx, sz) on the top at sy plates, turned deg about the stud."""
        x0, y0, *_ = body(part)
        origin = (sx * STUD + STUD / 2, sy * PLATE - y0, sz * STUD + STUD / 2)
        return self.add_at(part, colour, origin, yaw(deg), note, check)

    # -- reading ------------------------------------------------------------------------------------------------
    def count(self) -> int:
        return len(self.parts)

    def extent(self) -> tuple:
        lo = tuple(min(p['lo'][i] for p in self.parts) for i in range(3))
        hi = tuple(max(p['hi'][i] for p in self.parts) for i in range(3))
        return lo, hi

    def histogram(self) -> Counter:
        return Counter((p['part'], p['colour']) for p in self.parts)

    def floating(self) -> list[int]:
        """Parts with nothing under or beside their body to stand on, by a box test: a quick stand-in for the
        app's held check (each part's bottom face on another's top, or on the ground)."""
        tops = defaultdict(list)
        for i, p in enumerate(self.parts):
            tops[round(p['hi'][1])].append(i)
        out = []
        for i, p in enumerate(self.parts):
            if p['lo'][1] <= 0.5:
                continue
            if abs(p['M'][1][1]) < 0.999 or p.get('grouped'):
                continue                 # tipped off the grid (a hinged roof's half), or a group's own part (a
                #                          figure's hips on its legs, a pane in its frame): the audit's to judge
            touch = False
            for j in tops.get(round(p['lo'][1]), []):
                o = self.parts[j]
                if j != i and _overlap2(p, o) > 0:
                    touch = True
                    break
            if not touch:
                for j in self._near(tuple(v - 1 for v in p['lo']), tuple(v + 1 for v in p['hi'])):
                    o = self.parts[j]
                    if j != i and _touch(p, o):
                        touch = True
                        break
            if not touch:
                out.append(i)
        return out

    # -- writing ------------------------------------------------------------------------------------------------
    def ldr_lines(self) -> list[str]:
        out = []
        for p in self.parts:
            ox, oy, oz = p['origin']
            M = p['M']
            F = (1, -1, -1)
            L = [[M[i][j] * F[i] * F[j] for j in range(3)] for i in range(3)]
            nums = [ox, -oy, -oz] + [L[i][j] for i in range(3) for j in range(3)]
            out.append(f"1 {p['colour']} " + ' '.join(_num(v) for v in nums) + f" {p['part']}.dat")
        return out

    def write_ldr(self, path: str | Path, title: str | None = None) -> Path:
        path = Path(path)
        name = path.name
        head = [f'0 {title or self.name}', f'0 Name: {name}', '0 Author: Brickworks technique library (lib2)',
                '0 !LDRAW_ORG Unofficial_Model', '']
        path.write_text('\n'.join(head + self.ldr_lines()) + '\n', encoding='utf-8')
        return path

    def bricks(self) -> list[dict]:
        """The face-up parts on the lattice as submit_design bricks (part, color, x, y, z, rot); a turned or
        sideways part is left out and counted in the second value."""
        out, left = [], 0
        for p in self.parts:
            M = p['M']
            rot = next((r for r in range(4) if rot_y(r) == M), None)
            if rot is None:
                left += 1
                continue
            lo = p['lo']
            out.append({'part': p['part'], 'color': p['colour'], 'x': round(lo[0] / STUD, 2),
                        'y': round(lo[1] / PLATE, 2), 'z': round(lo[2] / STUD, 2), **({'rot': rot} if rot else {})})
        return out, left

    # -- inside ---------------------------------------------------------------------------------------------------
    def _keys(self, lo, hi):
        for gx in range(int(math.floor(lo[0] / 40)), int(math.floor((hi[0] - 0.01) / 40)) + 1):
            for gy in range(int(math.floor(lo[1] / 48)), int(math.floor((hi[1] - 0.01) / 48)) + 1):
                for gz in range(int(math.floor(lo[2] / 40)), int(math.floor((hi[2] - 0.01) / 40)) + 1):
                    yield (gx, gy, gz)

    def _near(self, lo, hi):
        seen = set()
        for key in self._keys(lo, hi):
            for i in self._grid.get(key, ()):
                if i not in seen:
                    seen.add(i)
                    yield i


def _spin(face: str, spin: int) -> tuple:
    if spin % 4 == 0:
        return FACE['up']
    axis = {'up': 1, 'down': 1, '+z': 2, '-z': 2, '+x': 0, '-x': 0}[face]
    a = math.radians(90 * spin)
    c, s = round(math.cos(a)), round(math.sin(a))
    if axis == 1:
        return ((c, 0, s), (0, 1, 0), (-s, 0, c))
    if axis == 2:
        return ((c, -s, 0), (s, c, 0), (0, 0, 1))
    return ((1, 0, 0), (0, c, -s), (0, s, c))


def _overlap2(p, o) -> float:
    dx = min(p['hi'][0], o['hi'][0]) - max(p['lo'][0], o['lo'][0])
    dz = min(p['hi'][2], o['hi'][2]) - max(p['lo'][2], o['lo'][2])
    return min(dx, dz)


def _touch(p, o) -> bool:
    gaps = [max(p['lo'][i] - o['hi'][i], o['lo'][i] - p['hi'][i]) for i in range(3)]
    return max(gaps) <= 0.5 and sorted(gaps)[1] < -1.0


def _num(v: float) -> str:
    v = round(v, 4)
    if abs(v - round(v)) < 1e-6:
        return str(int(round(v)))
    return f'{v:g}'


def _fmt(v) -> str:
    return '(' + ','.join(_num(a) for a in v) + ')'


# ---------------------------------------------------------------------------------------------------------------
# Part tables and runs

PLATE1 = {1: '3024', 2: '3023b', 3: '3623', 4: '3710', 6: '3666', 8: '3460', 10: '4477'}
PLATE2 = {2: '3022', 3: '3021', 4: '3020', 6: '3795', 8: '3034', 10: '3832', 12: '2445'}
BRICK1 = {1: '3005', 2: '3004', 3: '3622', 4: '3010', 6: '3009', 8: '3008'}
BRICK2 = {2: '3003', 3: '3002', 4: '3001', 6: '2456', 8: '3007'}
TILE1 = {1: '3070b', 2: '3069b', 3: '63864', 4: '2431', 6: '6636', 8: '4162'}
GRILLE1 = {1: '3070b', 2: '2412b'}                 # a run of 1 x 2 grille tiles (a 1 x 1 tile to make up an odd length)
TILE2 = {2: '3068b', 4: '87079'}
EMBOSSED = {2: '98283', 4: '15533'}


def lengths(table: dict, colour: int) -> list[int]:
    return sorted((n for n, p in table.items() if made_in(p, colour)), reverse=True)


def split(n: int, avail: list[int], rng: random.Random, avoid: set = frozenset(), prefer_long: bool = True,
          tries: int = 60) -> list[int]:
    """n studs as pieces from avail, joints off the positions in avoid where it can (a running bond)."""
    avail = sorted(set(avail), reverse=True)
    can = [True] + [False] * n                   # can[r]: r studs can be made of the pieces at all
    for r in range(1, n + 1):
        can[r] = any(k <= r and can[r - k] for k in avail)
    best, best_bad = None, 1e9
    for t in range(tries):
        out, at = [], 0
        while at < n:
            fits = [k for k in avail if k <= n - at and can[n - at - k]]
            if not fits:
                return out + [1] * (n - at)
            if prefer_long and t == 0:
                k = fits[0]
            else:
                k = rng.choice(fits[:3]) if prefer_long else rng.choice(fits)
            out.append(k)
            at += k
        joints = set()
        s = 0
        for k in out[:-1]:
            s += k
            joints.add(s)
        bad = len(joints & set(avoid))
        if bad < best_bad:
            best, best_bad = out, bad
        if bad == 0 and t > 0:
            break
    if best_bad:
        # picks among the longest three can miss the only clean splits (18 studs with every even joint barred
        # needs an odd piece first): the fewest pieces with no joint barred, where there is such a split. A woven
        # panel 18 wide split 12 + 6 in both layers on the same line, half a hinged roof held by nothing.
        way = {n: []}
        for r in range(n - 1, -1, -1):
            if r and r in avoid:
                continue
            for k in avail:
                if r + k in way and (r not in way or len(way[r + k]) + 1 < len(way[r])):
                    way[r] = [k] + way[r + k]
        if 0 in way:
            best = way[0]
    return best


def joints_of(pieces: list[int], start: int = 0) -> set:
    out, s = set(), start
    for k in pieces[:-1]:
        s += k
        out.add(s)
    return out


def run(m: Model, table: dict, colour, x: int, y: float, z: int, n: int, along: str = 'x',
        rng: random.Random | None = None, avoid: set = frozenset(), note: str = '', wide: int = 1) -> set:
    """A row of n studs along x (or z) of the table's parts, colour a number or a callable(rng) -> number. Returns
    the joint positions (absolute along the row) for the next course to avoid."""
    rng = rng or random.Random(0)
    c0 = colour(rng) if callable(colour) else colour
    pieces = split(n, lengths(table, c0) or [1], rng, {a - (x if along == 'x' else z) for a in avoid})
    at = 0
    for k in pieces:
        c = colour(rng) if callable(colour) else colour
        part = table[k]
        if not made_in(part, c):
            c = c0
        if along == 'x':
            m.add(part, c, x + at, y, z, 0 if wide == 1 or table is not PLATE2 else 0, note=note)
        else:
            m.add(part, c, x, y, z + at, 1, note=note)
        at += k
    base = x if along == 'x' else z
    return {base + j for j in joints_of(pieces)}


def _segments(vals: list) -> list:
    """Runs of consecutive integers in a sorted list."""
    out = []
    for v in vals:
        if out and v == out[-1][-1] + 1:
            out[-1].append(v)
        else:
            out.append([v])
    return out


def woven(m: Model, cells: set, y: float, colour, rng: random.Random, note: str = ''):
    """Two plates over cells, at y and y + 1, woven: the lower in 2-wide runs along x row pair by row pair, the
    upper in 2-wide runs along z column pair by column pair (1-wide where a row or column is left over), so every
    plate of one layer crosses plates of the other and the whole is one piece whatever stands on it. (Two
    greedy fills of big plates can leave an edge column 1 wide in both layers, an island the audit lifts off.)"""
    for layer, along in ((0, 'x'), (1, 'z')):
        yy = y + layer
        left = set(cells)
        ax = (lambda c: c[1]) if along == 'x' else (lambda c: c[0])      # the row (or column) key
        pos = (lambda c: c[0]) if along == 'x' else (lambda c: c[1])     # the place along it
        mk = (lambda r, p: (p, r)) if along == 'x' else (lambda r, p: (r, p))
        rows = sorted({ax(c) for c in cells})
        # the other layer's pairs break every second stud from its first: a run's joints keep off those lines,
        # so no seam runs straight through both layers (two layers broken on one line are two pieces)
        first = min(pos(c) for c in cells)
        seams = {first + 2 * k for k in range(1, 64)}
        for r in range(rows[0], rows[-1] + 1, 2):
            ps = sorted(pos(c) for c in left if ax(c) == r and mk(r + 1, pos(c)) in left)
            for seg in _segments(ps):
                if len(seg) < 2:
                    continue
                at = mk(r, seg[0])
                run(m, PLATE2, colour, at[0], yy, at[1], len(seg), along, rng, avoid=seams, note=note)
                left -= {mk(r, p) for p in seg} | {mk(r + 1, p) for p in seg}
        for r in rows:
            for seg in _segments(sorted(pos(c) for c in left if ax(c) == r)):
                at = mk(r, seg[0])
                run(m, PLATE1, colour, at[0], yy, at[1], len(seg), along, rng, avoid=seams, note=note)


def mix(*pairs) -> callable:
    """A colour chooser: mix((TAN, 5), (DARK_TAN, 3)) picks by weight."""
    cols = [c for c, _ in pairs]
    w = [w for _, w in pairs]
    return lambda rng: rng.choices(cols, w)[0]


def fill(m: Model, cells: set, y: float, colour, rng: random.Random, kind: str = 'plate', note: str = '',
         from_front: bool = False, along: str = 'z', table: list | None = None):
    """Cover cells at height y with the biggest plates (or bricks, tiles) that fit, either way round, long side
    along z first (along='x': along x first). The scan runs from the back (low z) unless from_front: then the
    front rows get the long pieces, reaching back from the front edge. table: (a, b, part) rows, biggest first, in
    place of kind's own (a road of 2 x 6 tiles)."""
    tables = table or {'plate': PLATES_ALL, 'brick': BRICKS_ALL, 'tile': TILES_ALL}[kind]
    left = set(cells)
    sgn = -1 if from_front else 1
    for (x, z) in sorted(cells, key=lambda c: (sgn * c[1], c[0])):
        if (x, z) not in left:
            continue
        c = colour(rng) if callable(colour) else colour
        for (a, b, part) in tables:
            if not made_in(part, c):
                continue
            done = False
            turns = ((a, b, 1), (b, a, 0)) if along == 'z' else ((b, a, 0), (a, b, 1))
            for (w, d, rot) in turns if a != b else ((a, b, 0),):
                z0 = z if not from_front else z - d + 1
                cc = [(x + i, z0 + k) for i in range(w) for k in range(d)]
                if all(q in left for q in cc):
                    m.add(part, c, x, y, z0, rot, note=note)
                    left -= set(cc)
                    done = True
                    break
            if done:
                break


# (width along z at rot 1 / x at rot 0 ... ) as (a, b, part): a part a studs one way, b the other; at rot 0 its
# catalogue x extent is the second, z the first.
PLATES_ALL = [(8, 16, '92438'), (6, 10, '3033'), (6, 8, '3036'), (6, 6, '3958'), (4, 12, '3029'), (4, 10, '3030'),
              (4, 8, '3035'), (4, 6, '3032'), (4, 4, '3031'), (2, 12, '2445'), (2, 10, '3832'), (2, 8, '3034'),
              (2, 6, '3795'), (2, 4, '3020'), (2, 3, '3021'), (2, 2, '3022'), (1, 10, '4477'), (1, 8, '3460'),
              (1, 6, '3666'), (1, 4, '3710'), (1, 3, '3623'), (1, 2, '3023b'), (1, 1, '3024')]
BRICKS_ALL = [(2, 8, '3007'), (2, 6, '2456'), (2, 4, '3001'), (2, 3, '3002'), (2, 2, '3003'), (1, 8, '3008'),
              (1, 6, '3009'), (1, 4, '3010'), (1, 3, '3622'), (1, 2, '3004'), (1, 1, '3005')]
TILES_ALL = [(2, 4, '87079'), (2, 2, '3068b'), (1, 8, '4162'), (1, 6, '6636'), (1, 4, '2431'), (1, 3, '63864'),
             (1, 2, '3069b'), (1, 1, '3070b')]


def _fix_tables():
    """At rot 0 a part's x extent is its catalogue x size: make (a, b) = (z, x) sizes so fill's rot is right."""
    out = {}
    for name, table in (('plate', PLATES_ALL), ('brick', BRICKS_ALL), ('tile', TILES_ALL)):
        fixed = []
        for (_a, _b, part) in table:
            b = body(part)
            sx, sz = round((b[3] - b[0]) / STUD), round((b[5] - b[2]) / STUD)
            fixed.append((sz, sx, part))
        out[name] = fixed
    return out


def _tables_ready():
    global PLATES_ALL, BRICKS_ALL, TILES_ALL
    t = _fix_tables()
    PLATES_ALL, BRICKS_ALL, TILES_ALL = t['plate'], t['brick'], t['tile']


# ---------------------------------------------------------------------------------------------------------------
# Roofs: textured courses stepped up the pitch, studs up, every course on the one below and the gables.

def _course_plates(m, x0, length, y, z, rng, colour, avoid, note):
    """A 2-deep plate strip along x at rows z, z+1."""
    c = colour(rng) if callable(colour) else colour
    pieces = split(length, lengths(PLATE2, c) or [2], rng, {a - x0 for a in avoid})
    at = 0
    for k in pieces:
        m.add(PLATE2[k], c, x0 + at, y, z, 0, note=note)
        at += k
    return {x0 + j for j in joints_of(pieces)}


ROOF_STYLES = {
    # rise: plates per stud up the pitch; top: what dresses each course's front row.
    'thatch': dict(rise=2, under=DARK_TAN, top=('54200', '2412b', '6141', None), top_w=(13, 3, 2, 1),
                   colours=((TAN, 5), (DARK_TAN, 5), (OLIVE_GREEN, 1)), moss=None, ridge='30367b',
                   ridge_colour=DARK_TAN, eave='3665b', cap_colour=DARK_TAN),
    'slate': dict(rise=2, under=DBG, top=('85984',), top_w=(1,), colours=((LBG, 2), (DBG, 1)), moss=None,
                  ridge='3044b', ridge_colour=DBG, eave=None, cap_colour=DBG),
    # ideas4: flat 1 x 2 tiles in a running bond on a hinged panel (beam_roof), the slates' stepped courses
    # smoothed away (the critic, i12: "cover it in staggered 1x2 tiles... so nothing stepped shows")
    'tile': dict(rise=2, under=DBG, top=('3069b',), top_w=(1,), colours=((DBG, 14), (LBG, 2), (SAND_GREEN, 1)),
                 moss=None, ridge='3044b', ridge_colour=DBG, eave=None, cap_colour=DBG),
    'pantile': dict(rise=2, under=REDDISH_BROWN, top=('98138', '54200'), top_w=(1, 1),
                    colours=((DARK_ORANGE, 6), (REDDISH_BROWN, 3), (MEDIUM_NOUGAT, 1)), ridge='3044b',
                    ridge_colour=DARK_ORANGE, eave=None, cap_colour=REDDISH_BROWN),
}


def stepped_roof(m: Model, x: int, y: int, z: int, length: int, depth: int, style: str = 'thatch',
                 seed: int = 1, overhang: int = 1, gable_colour=WHITE, gables: tuple = (None, None)) -> dict:
    """A pitched roof, ridge along x, of textured courses stepped up the pitch, studs up.

    x, y, z: the outer corner of the walls' tops (y plates up); length: studs along the ridge over the walls;
    depth: studs from eave wall to eave wall (even). The courses overhang the walls by `overhang` at the eaves
    and the gables. Each course is a 2-deep plate strip, its front row dressed (cheese slopes and grilles for
    thatch, slopes for slate, round tiles and cheese for pantiles) and its back row a filler the next course
    stands on; the two top courses share one strip that the ridge caps. gables: the x of the two gable walls'
    columns (default the ends of length) are built up under the courses in gable_colour.
    Returns the heights: {'top': plates at the ridge's top, 'courses': [...]}.
    """
    st = ROOF_STYLES[style]
    rng = random.Random(seed)
    R = st['rise']
    rows = depth // 2 + overhang
    x0, L = x - overhang, length + 2 * overhang
    topmix = mix(*st['colours'])
    under = st['under']
    heights = []
    avoid_f, avoid_b = set(), set()
    for side in (0, 1):
        avoid = set()
        for k in range(rows):
            h = y + R * k
            heights.append(h) if side == 0 else None
            r = (z - overhang + k) if side == 0 else (z + depth - 1 + overhang - k)
            rr = r + 1 if side == 0 else r - 1          # the row behind, toward the ridge
            zlow = min(r, rr)
            last = k == rows - 1
            if last and side == 1:
                break                                     # the front's top strip is shared
            avoid = _course_plates(m, x0, L, h, zlow, rng, under, avoid, f'{style} course {k}')
            if last:
                break
            # the course's dressing on its front row
            _dress(m, st, style, x0, L, h + 1, r, side, rng, topmix, k)
            # fillers on the back row up to the next course
            for f in range(R - 1):
                run(m, PLATE1, under, x0, h + 1 + f, rr, L, 'x', rng, note=f'{style} filler {k}')
    top = y + R * (rows - 1) + 1
    zr = z - overhang + rows - 1                      # the ridge's front row
    _ridge(m, st, style, x0, L, top, zr, rng)
    # a thick, rounded eave (thatch): inverted slopes stand on the eave walls a brick below y (the walls end
    # there) and run out under the overhang, the first course on their studs
    gx = [g for g in gables if g is not None] or [x, x + length - 1]
    if st.get('eave') and overhang in (1, 2):
        # one layer of inverted slopes per stud of overhang, each standing on the outer stud of the one below
        # (the walls end overhang bricks below y), a brick filling the wall row beside the upper layers
        for layer in range(overhang):
            yl = y - 3 * (overhang - layer)
            for i in range(L):
                m.add(st['eave'], under, x0 + i, yl, z - 1 - layer, 2, note=f'{style} eave')
                m.add(st['eave'], under, x0 + i, yl, z + depth - 1 + layer, 0, note=f'{style} eave')
                for zz in range(z, z - layer, -1) if layer else ():
                    m.add('3005', under, x0 + i, yl, zz, note=f'{style} eave fill')
                for zz in range(z + depth - 1, z + depth - 1 + layer) if layer else ():
                    m.add('3005', under, x0 + i, yl, zz, note=f'{style} eave fill')
        for gxx in gx:
            for zz in range(z + 1, z + depth - 1):
                _column(m, gable_colour, gxx, y - 3 * overhang, zz, 3 * overhang, rng, note=f'{style} gable')
    # gables: wall columns built up to each course's underside
    for gxx in gx:
        for zz in range(z, z + depth):
            # the lowest roof part over this row stands at: the course whose strip covers it
            k = min(_row_course(zz, z, depth, overhang, rows))
            under_h = y + R * k
            if under_h > y:
                _column(m, gable_colour, gxx, y, zz, under_h - y, rng, note=f'{style} gable')
    return {'top': top + (4 if st['ridge'] == '6091' else 3), 'heights': heights}


def _rx(a: float) -> tuple:
    c, s = math.cos(a), math.sin(a)
    return ((1, 0, 0), (0, c, -s), (0, s, c))


def _obb_of(part: str, M: tuple, origin: tuple) -> tuple:
    """A part's lattice body as an oriented box: centre, its three axes (unit, world) and half sizes, LDU."""
    x0, y0, z0, x1, y1, z1 = body(part)
    c = apply(M, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
    return (tuple(c[i] + origin[i] for i in range(3)), [tuple(M[i][j] for i in range(3)) for j in range(3)],
            ((x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2))


def _box_obb(lo: tuple, hi: tuple) -> tuple:
    return (tuple((lo[i] + hi[i]) / 2 for i in range(3)), [(1, 0, 0), (0, 1, 0), (0, 0, 1)],
            tuple((hi[i] - lo[i]) / 2 for i in range(3)))


def _obb_hit(a: tuple, b: tuple, tol: float = 1.0) -> bool:
    """Do two oriented boxes run into each other by more than tol LDU (separating axes: their faces' 6 and the
    9 crossings)? Exact for turned and tipped parts, where the lattice boxes of Model.add are only a bound."""
    ca, A, ha = a
    cb, B, hb = b
    d = tuple(cb[i] - ca[i] for i in range(3))

    def dot(u, v):
        return u[0] * v[0] + u[1] * v[1] + u[2] * v[2]
    axes = list(A) + list(B)
    for u in A:
        for v in B:
            cr = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
            n = math.sqrt(dot(cr, cr))
            if n > 1e-6:
                axes.append(tuple(t / n for t in cr))
    for L in axes:
        ra = sum(ha[i] * abs(dot(A[i], L)) for i in range(3))
        rb = sum(hb[i] * abs(dot(B[i], L)) for i in range(3))
        if abs(dot(d, L)) >= ra + rb - tol:
            return False
    return True


def _hits_any(ob: tuple, others: list, tol: float = 1.0) -> bool:
    return any(_obb_hit(ob, o, tol) for o in others)


def _solve_pitch(D: float, nb: int, T0: float, TOP: float):
    """The pitch (radians, 15-45 degrees) at which a back half nb rows long, tipped on its eave pin, touches with
    its dressed top edge the underside of the front half tipped the other way on a pin D LDU off: or None."""
    s_end = STUD * (nb - 1) + 10

    def f(a):
        return -D * math.sin(a) + s_end * math.sin(2 * a) + TOP * math.cos(2 * a) - (T0 - 0.5)
    lo, hi = math.radians(15), math.radians(45)
    if f(lo) * f(hi) > 0:
        return None
    for _ in range(60):
        mid = (lo + hi) / 2
        if f(lo) * f(mid) <= 0:
            hi = mid
        else:
            lo = mid
    return (lo + hi) / 2


def hinged_roof(m: Model, x: int, y: int, z: int, length: int, depth: int, style: str = 'thatch', seed: int = 1,
                pitch: float | None = None, overhang: int = 1, gable_colour=WHITE, closed: bool = False,
                boards=None, gable: str = 'stepped', timber=DARK_BROWN, ridge_colour=None,
                mitre: bool = False, verge_plates: int = 1, hinge_step: int = 3, panel=None) -> dict:
    """A pitched roof as 21325 and 21343 build theirs: two halves tipped on tilting hinges (3937 on the eave
    walls, 3938 under each half), ridge along x. Each half is a panel of two plates woven across each other
    (one piece whatever is on it) dressed in the style's courses as on a flat (thatch bands of grilles and
    cheese lips, a slate bond), tipped as one. The back half's top edge stands under the front half's underside
    by half an LDU, the front running on past it as the ridge's cap; the pitch is the one nearest `pitch` (and
    at most 45 degrees) at which they meet so.

    closed (techlib2, the critic's "the halves do not meet, the ridge steps"): a closed ridge. The front half
    ends where its end face lies on the line of the back half's dressed top (at 45 degrees a square end and the
    other half's face are one plane), so from the back the back's courses run on into the front's end with no
    step; both halves' top courses are the ridge colour, a cap of tiles meeting at the apex from both sides, and
    the pitch the nearest 45 at which the front's rows end within a few LDU of that line. No studs or holes show.
    mitre (with closed; techridge's closed gable, gable.py): the two pitches solved each so they add to 90 degrees
    and the front's end lies on the back's top face within half an LDU (one peak from either gable, where the
    closed ridge alone stood its front's end up to 5 LDU past), the front's panel on 0-2 spacer plates over its
    hinges where that is what makes it meet; 'pitches' then gives both, 'solved' each half's geometry.
    boards: a colour: a verge trim (each course's end studs flat tiles in that colour, so the roof's edge is a
    clean band, not the courses' teeth) and, with gable='snot', bargeboards on the gables (21325's).
    verge_plates: the plates under the verge trim's tile (1; 2 stands it as high as a slate course's peaks, so
    their teeth do not show over it from a gable end: showcase13's side camera; 0 a tile flush with flat courses,
    for a bargeboard that stands over the roof's edge: showcase14).
    gable: 'stepped' (plates up the gable walls, half-timbered), 'snot' (snot_gable: smooth plaster tiles on the
    side studs of 1 x 1 x 1 2/3 columns, posts, and bargeboards turned to the pitch over its stepped top) or None.

    x, y, z: the outer corner of the walls' tops (y plates up); length studs along the ridge (gable wall to gable
    wall), depth eave wall to eave wall. Returns {'top': the ridge's top in plates, 'pitch': degrees, 'step': the
    LDU the front's end stands off the back's top line (closed), 'under': a function z (LDU) -> the lowest
    underside of the halves there (LDU)}. hinge_step: studs between hinges along the eave; panel: a function
    (model, cells, y, colour, rng, note, hinge cells) laying a half's panel in place of the woven one."""
    st = ROOF_STYLES[style]
    rng = random.Random(seed)
    if pitch is None:
        pitch = 45.0 if closed else 40.0
    zf, zb = z + depth - 1, z                           # the eave walls' rows: front (+z) and back
    pin_y = y * PLATE + 14                              # a tilting hinge's pin: 14 LDU over its base's foot
    pf, pb = zf * STUD + 10, zb * STUD + 10
    D = pf - pb
    T0, T1, TOP = 10, 26, 34                            # a panel's underside, top, dressed top over its pin
    best = None
    # closed, the back half's top course may stand on one or two plates (a raised ridge course): three more
    # pitches a depth, so the front's rows can end nearer the contact
    for nb, raise_ in ((nb, r) for nb in range(2, 24) for r in ((0, 1, 2) if closed else (0,))):
        topb = TOP + PLATE * raise_
        a = _solve_pitch(D, nb, T0, topb)
        if a is None:
            continue
        sa, ca = math.sin(a), math.cos(a)
        s_end = STUD * (nb - 1) + 10
        # the contact point C (the back half's dressed top edge), in the front half's slope distance
        cy = pin_y + s_end * sa + topb * ca
        cz = pb + s_end * ca - topb * sa
        s_c = (cy - pin_y) * sa - (cz - pf) * ca
        if closed:
            # the front's rows end at or just past C: its end face then stands off the back's top line by
            # step * sin 2a (a negative step leaves the halves that far apart: at most 1.5, the audit's ridge gap)
            nf = max(2, math.ceil((s_c - 10 - 1.5) / STUD) + 1)
            step = STUD * (nf - 1) + 10 - s_c
            score = abs(math.degrees(a) - pitch) + 2.0 * abs(step)
        else:
            nf = math.ceil(s_c / STUD) + 1
            step = STUD * (nf - 1) + 10 - s_c
            score = abs(math.degrees(a) - pitch)
        if best is None or score < best[0]:
            best = (score, nb, a, nf, s_c, step, raise_)
    if best is None:
        m.problems.append(f'hinged_roof: no pitch meets over a depth of {depth}')
        return {'top': y, 'pitch': 0}
    _, nb, a, nf, s_c, step, raise_ = best
    af = ab = a
    kf = 0                                              # plates under the front's panel (mitre only)
    if closed and mitre:
        # mitred (gable.py's closed gable): one peak at the apex from either side. The front's square end stands
        # proud of the back's top face by its step along the front plus its thickness times the pitches' miss from
        # adding to 90 degrees; so the two pitches are searched each (the back's in fifths of a degree, the front's
        # solved so the back's dressed top edge meets its underside), with the back's top course on 0-2 plates and
        # the front's panel on 0-2 spacer plates over its hinges (each a different set of ends), for the least
        # proud end, the pitches near each other and near 45 (a lopsided pair reads as an off-centre ridge)
        mb = None
        for kf2 in (0, 1, 2):
            t0f = T0 + PLATE * kf2
            for nb2, r2 in ((n, r) for n in range(2, 24) for r in (0, 1, 2)):
                topb = TOP + PLATE * r2
                s_end = STUD * (nb2 - 1) + 10
                for tb in range(400, 501, 2):
                    a_b = math.radians(tb / 10)
                    cz_ = pb + s_end * math.cos(a_b) - topb * math.sin(a_b)
                    cy_ = pin_y + s_end * math.sin(a_b) + topb * math.cos(a_b)
                    dz, dy = cz_ - pf, cy_ - pin_y

                    def gap(a_f, dz=dz, dy=dy, t0f=t0f):
                        return dz * math.sin(a_f) + dy * math.cos(a_f) - (t0f - 0.5)
                    lo, hi = math.radians(38), math.radians(52)
                    if gap(lo) * gap(hi) > 0:
                        continue
                    for _ in range(40):
                        mid = (lo + hi) / 2
                        if gap(lo) * gap(mid) <= 0:
                            hi = mid
                        else:
                            lo = mid
                    a_f = (lo + hi) / 2
                    sc = -dz * math.cos(a_f) + dy * math.sin(a_f)
                    nf2 = max(2, math.ceil((sc - 10 - 1.5) / STUD) + 1)
                    st2 = STUD * (nf2 - 1) + 10 - sc
                    thick = TOP + PLATE * (r2 + kf2) - 10
                    proud = abs(st2) + thick * abs(math.tan(math.pi / 2 - a_f - a_b))
                    spread = abs(math.degrees(a_f - a_b))
                    if proud > 2.0 or spread > 4.0:
                        continue
                    score = 3.0 * proud + spread + abs(math.degrees(a_f + a_b) / 2 - 45) + kf2
                    if mb is None or score < mb[0]:
                        mb = (score, nb2, a_f, a_b, nf2, sc, st2, r2, kf2)
        if mb is not None:
            _, nb, af, ab, nf, s_c, step, raise_, kf = mb
            a = ab
    sa, ca = math.sin(ab), math.cos(ab)
    cy = pin_y + (STUD * (nb - 1) + 10) * sa + (TOP + PLATE * raise_) * ca
    x0, L = x - 1, length + 2
    topmix = mix(*st['colours'])
    rc = ridge_colour if ridge_colour is not None else st['ridge_colour']
    hinge_xs = list(range(x + 1, x + length - 2, hinge_step))
    placed = {True: [], False: []}                      # each half's parts in the world: (part, colour, o, M, note)

    def tip(front: bool, local: Model) -> list:
        R = _rx(af if front else -ab)
        pin = (0.0, pin_y, pf if front else pb)
        out = []
        for p in local.parts:
            o = p['origin']
            w = apply(R, (o[0] - pin[0], o[1] - pin[1], o[2] - pin[2]))
            out.append((p['part'], p['colour'], (w[0] + pin[0], w[1] + pin[1], w[2] + pin[2]), mul(R, p['M']),
                        p['note']))
        return out

    def half(front: bool):
        n = nf if front else nb
        row = zf if front else zb
        local = Model('half')
        verge_rows = []
        rows = list(range(row - (n - 1), row + overhang + 1)) if front else list(range(row - overhang, row + n))
        # a tilting hinge tips one way only (probed: unturned, its top tips up toward -z): the back's turned half
        # round so it tips up toward the front
        for hx in hinge_xs:
            local.add('3938', DBG, hx, y + 1, row, 0 if front else 2, note=f'{style} hinge top')
        # mitred, the front's panel may stand on spacer plates over its hinges (kf): all above them as much higher
        yp = y + (kf if front else 0)
        for hx in hinge_xs:
            for q in range(yp - y):
                local.add('3023b', DBG, hx, y + 3 + q, row, 0, note=f'{style} hinge spacer')
        cells = {(x0 + i, r) for i in range(L) for r in rows}
        if panel is None:
            woven(local, cells, yp + 3, st['under'], rng, note=f'{style} panel')
        else:
            # a module's own panel (hut.py's: two layers of the biggest plates, held through the hinges' cells)
            panel(local, cells, yp + 3, st['under'], rng, f'{style} panel', {(hx + i, row) for hx in hinge_xs
                                                                              for i in (0, 1)})
        # the dressing, course by course from the eave up; the back half's top course flat tiles (the front's
        # underside rests on its edge), the front's courses past the ridge the cap
        order = sorted(rows, reverse=front)             # eave first
        for k, r in enumerate(order):
            up = (row - r) if front else (r - row)      # courses above the hinge row
            if (not front and up == n - 1) or (front and STUD * up + 10 > s_c - 10):
                # the cap: one continuous ridge along the top, grille tiles for thatch (a bound roll of
                # straw), plain tiles for the rest; closed, both halves' top courses in the ridge colour
                cap = GRILLE1 if style == 'thatch' else TILE1
                # closed, the front's top row is the ridge's cap: two plates up, a plate over every course (a
                # slate or cheese lip is two plates), in the style's darker cap colour, so it sits on the ridge
                # its whole length, seen from the front and the side (the lead's look: "a cap row that clearly
                # sits on top of the ridge"). Its end runs on along its normal past the back's top edge: under 45
                # degrees that is steeper than the back's face, so it stands clear of it
                # a style may bring its own cap (ginger.py's piped ridge: a plate and round tiles, `cap_lift` 1)
                # (cap_lift 'match': the front's top row on as many plates as the back's, so both top rows stand
                # alike on their courses and the apex is the same seen from either side: gable.py's closed gable)
                cl = st.get('cap_lift', 2)
                lift = ((raise_ if cl == 'match' else cl) if closed else 0) if front else raise_
                cc = st['cap_colour'] if (closed and front and ridge_colour is None) else rc
                xs, n_x = (x0 + 1, L - 2) if boards is not None else (x0, L)
                for q in range(lift):
                    run(local, PLATE1, cc if made_in('3024', cc) else st['under'], xs, yp + 5 + q, r, n_x, 'x',
                        rng, note=f'{style} ridge course')
                if front and callable(st.get('cap')):
                    st['cap'](local, xs, n_x, yp + 5 + lift, r, rng)
                else:
                    run(local, cap, cc if (front or closed) else topmix, xs, yp + 5 + lift, r, n_x, 'x', rng,
                        note=f'{style} {"cap" if front else "top"}')
                if boards is not None:
                    # the back's top row bears the front's underside: its verge studs no prouder than its cap;
                    # the closed front's cap and its verge one height (a verge of no plates, a tile flush with the
                    # courses, still rises to the cap here: under it the cap's end showed over the verge from the
                    # side, showcase14)
                    for vx in (x0, x0 + L - 1):
                        _verge(local, boards, vx, yp + 5, r,
                               (lift if (closed and front) else lift + (1 if front else 0)) + max(verge_plates, 1)
                               - 1, style)
                continue
            if boards is not None:
                # a verge trim: the courses end a stud in from each verge, the end studs a plate and a tile in the
                # boards' colour standing a plate over the courses, so the roof's edge is a clean raised band
                # (21325's verge boards), not the courses' teeth
                _dress(local, st, style, x0 + 1, L - 2, yp + 5, r, 1 if front else 0, rng, topmix, k)
                if st.get('verge_runs'):
                    verge_rows.append(r)            # laid below as runs along the verge (fewer, longer parts)
                    continue
                for vx in (x0, x0 + L - 1):
                    _verge(local, boards, vx, yp + 5, r, verge_plates, style)
                continue
            _dress(local, st, style, x0, L, yp + 5, r, 1 if front else 0, rng, topmix, k)
        # a style's verge trim as one run of plates under one of tiles down each verge (ginger.py's thin icing); a
        # style's verge_dress may lay a verge its own way, returning True (hut.py's snow rolling over one board)
        for vx in (x0, x0 + L - 1):
            hook = st.get('verge_dress')
            if callable(hook) and hook(local, vx, 1 if vx > x0 else -1, yp + 5, sorted(verge_rows), front, rng):
                continue
            for seg in _segments(sorted(verge_rows)):
                seams = set()
                for q in range(verge_plates):
                    seams = run(local, PLATE1, boards, vx, yp + 5 + q, seg[0], len(seg), 'z', rng, avoid=seams,
                                note=f'{style} verge')
                run(local, TILE1, boards, vx, yp + 5 + verge_plates, seg[0], len(seg), 'z', rng, avoid=seams,
                    note=f'{style} verge')
        placed[front] = tip(front, local)
        m.problems.extend(local.problems)

    for hx in hinge_xs:
        m.add('3937', DBG, hx, y, zf, 0, note=f'{style} hinge base')
        m.add('3937', DBG, hx, y, zb, 2, note=f'{style} hinge base')
    half(False)
    half(True)
    for front in (False, True):
        for (part, colour, o, M, note) in placed[front]:
            m.add_at(part, colour, o, M, note=note, check=False)

    def under(zz: float):
        """The lowest underside of the halves over z (LDU), where a half reaches over it, else None."""
        hs = []
        for (front, pz, n, ah, t0) in ((True, pf, nf, af, T0 + PLATE * kf), (False, pb, nb, ab, T0)):
            sh, ch = math.sin(ah), math.cos(ah)
            s = (((pz - zz) if front else (zz - pz)) + t0 * sh) / ch
            if -(10 + STUD * overhang) <= s <= STUD * (n - 1) + 10:
                hs.append(pin_y + s * sh + t0 * ch)
        return min(hs) if hs else None
    info = {'top': math.ceil((cy + 26) / PLATE), 'pitch': round(math.degrees(a), 1), 'step': round(step, 1),
            'under': under,
            # the solved geometry, for a module that dresses the roof further (gable.py): as beam_roof's 'solved',
            # with the plates each half's panel stands on over its hinges
            'solved': {'pin_y': pin_y, 'x0': x0, 'L': L, 'overhang': overhang,
                       'front': (af, nf, 0, pf, zf), 'back': (ab, nb, raise_, pb, zb),
                       'panel_lift': {'front': kf, 'back': 0}}}
    if af != ab:
        info['pitches'] = (round(math.degrees(ab), 1), round(math.degrees(af), 1))
    if gable == 'snot':
        lines = {'a': a, 'pin_y': pin_y, 'pf': pf, 'pb': pb, 'T0': T0}
        info['gables'] = [snot_gable(m, gx, y, z, depth, face, under, rng, colour=gable_colour, timber=timber,
                                     board=boards, lines=lines if boards is not None else None)
                          for gx, face in ((x, '-x'), (x + length - 1, '+x'))]
        return info
    if gable is None:
        return info
    # gables: plates up each gable wall to just under the halves (their undersides, studs and all, clear): the
    # lowest a half's underside comes over the cell, where the half reaches over it (from its eave overhang to
    # its top edge)
    s_lo = -(10 + STUD * overhang)
    for gx in (x, x + length - 1):
        for zz in range(z, z + depth):
            under = []
            for (front, pz, n, ah, t0) in ((True, pf, nf, af, T0 + PLATE * kf), (False, pb, nb, ab, T0)):
                sh, ch = math.sin(ah), math.cos(ah)
                s_hi = STUD * (n - 1) + 10
                for zc in (zz * STUD, zz * STUD + STUD):
                    s = (((pz - zc) if front else (zc - pz)) + t0 * sh) / ch
                    if s_lo <= s <= s_hi:
                        under.append(pin_y + s * sh + t0 * ch)
            if not under:
                continue
            plates = math.floor((min(under) - 4.5 - y * PLATE) / PLATE)
            if plates > 0:
                # half-timbering in the gable: plaster, a dark post every third row, and the top plate of each
                # column dark, so a rafter line follows the roof and the steps under it read as timber
                post = (zz - z) % 3 == 1 and 0 < zz - z < depth - 1
                if plates > 1:
                    _column(m, DARK_BROWN if post else gable_colour, gx, y, zz, plates - 1, rng,
                            note=f'{style} gable')
                m.add('3024', DARK_BROWN, gx, y + plates - 1, zz, note=f'{style} gable rafter')
    return info


def _verge(m: Model, colour, x: int, y: int, r: int, plates: int, style: str):
    """A roof's verge stud: plates under a tile, standing a plate over the course beside it."""
    for q in range(plates):
        m.add('3024', colour, x, y + q, r, note=f'{style} verge')
    m.add('3070b', colour, x, y + plates, r, note=f'{style} verge')


def slope_gable(m: Model, gx: int, y: int, z: int, depth: int, under, rng: random.Random, colour=WHITE,
                timber=DARK_BROWN, exact: dict | None = None, posts: bool = True) -> dict:
    """A gable built studs up as 21325's own (its white infill ends in 45 and 65-degree slopes under the
    bargeboards; the critic of the SNOT gable: "the plaster climbs in one-stud steps", "fill each triangle with
    white 45 and 33-degree slopes mirrored left and right, so the infill ends in a clean diagonal"). On the gable
    wall's top (column gx, rows z .. z + depth - 1, y plates up): a timber sill, then courses of 1-wide bricks, each
    as wide as the roof over it allows (under: z LDU -> the halves' underside, or None), each end a 33-degree 3 x 1
    slope (4286) or a 45-degree 2 x 1 (3040b) running down and out under the roof, whichever fits with 1 LDU to
    spare; two rows symmetric about the middle in the timber's colour (posts). exact: {row: LDU} rows built up to
    exactly that height (a ridge beam's posts). Returns {'courses', 'slopes', 'cells'}."""
    exact = exact or {}
    run(m, PLATE1, timber, gx, y, z, depth, 'z', rng, note='gable sill')
    base = (y + 1) * PLATE
    mid = depth / 2
    post_rows = {i for i in range(depth) if abs(i + 0.5 - mid) in (1.5, 2.0)} if posts else set()

    def u(i, frac):
        if i < 0 or i >= depth:
            return None
        return under((z + i + frac) * STUD)

    hb_top = max(exact.values()) if exact else None

    def clear(i, top):
        if i in exact:
            return top <= exact[i] + 0.01
        us = [u(i, f) for f in (0, 0.5, 1)]
        if all(v is None for v in us):
            return False
        if any(v is None for v in us):
            # a row only partly under the halves (open above them to a ridge beam's underside): up to the lowest
            # underside over it, and the beam
            if hb_top is None:
                return False
            us = [v for v in us if v is not None] + [hb_top]
        return min(us) >= top + 1

    def fits(cells_surface):
        # [(row, fraction across it, the slope's surface there)]: the roof 1 LDU over each
        for (i, f, s) in cells_surface:
            v = u(i, f)
            if v is None or v < s + 1:
                return False
        return True

    tops = {i: base for i in range(depth)}
    course = slopes = 0
    seams = frozenset()
    held = {}               # row -> the course a 65-degree slope from the course under it fills there
    while True:
        h0 = base + 24 * course
        h1 = h0 + 24
        taken = {i for i, c in held.items() if c == course}
        full = [i for i in range(depth) if clear(i, h1) and i not in taken]
        if not full:
            break
        for seg in _segments(full):
            lo, hi = seg[0], seg[-1]
            ends = {}
            if hi > lo:
                # the outer side of each end: the slope's high cell is the span's last, its sloped cells beyond
                for side, step, rot in (('hi', 1, 0), ('lo', -1, 2)):
                    e = hi if side == 'hi' else lo
                    o1, o2 = e + step, e + 2 * step
                    f_in, f_out = (0, 1) if step > 0 else (1, 0)
                    if o1 in exact or o2 in exact or o1 in full or o1 in taken:
                        continue
                    # under a steep roof (21325's store gables, 58 degrees) a 65-degree 2 x 1 x 2 two courses
                    # tall where its high cell stands clear that far and the next course would lay no brick
                    # beside it (45-degree ends a course apart read as "a staircase edge with brown holes")
                    if e not in exact and clear(e, h0 + 48) and not clear(o1, h0 + 48) and \
                            fits([(o1, f_in, h0 + 44), (o1, 0.5, h0 + 26), (o1, f_out, h0 + 4)]):
                        ends[side] = ('60481', rot, min(e, o1), (o1,))
                        continue
                    if o2 in full:
                        if fits([(o1, 0.5, h0 + 14), (o1, f_out, h0 + 4)]):
                            ends[side] = ('3040b', rot, min(e, o1), (o1,))
                        continue
                    if fits([(o1, 0.5, h0 + 19), (o1, f_out, h0 + 14), (o2, 0.5, h0 + 9), (o2, f_out, h0 + 4)]):
                        ends[side] = ('4286', rot, min(e, o2), (o1, o2))
                    elif fits([(o1, 0.5, h0 + 14), (o1, f_out, h0 + 4)]):
                        ends[side] = ('3040b', rot, min(e, o1), (o1,))
            bricks = [i for i in seg if not (('hi' in ends and i == hi) or ('lo' in ends and i == lo))]
            # a course of the ridge beam's rows alone, over the plaster's last: the king post, in timber (in the
            # plaster's colour the fresh critic saw "a column of white wall bricks poking up between the boards")
            king = all(i in exact for i in seg)
            for sub in _segments(bricks):
                cols = {}
                for i in sub:
                    cols.setdefault(timber if i in post_rows or king else colour, []).append(i)
                for col, rows in cols.items():
                    for piece in _segments(rows):
                        seams = run(m, BRICK1, col, gx, h0 / PLATE, z + piece[0], len(piece), 'z', rng,
                                    avoid=seams, note='gable post' if col == timber else 'gable plaster')
            for side, (part, rot, low, outs) in ends.items():
                m.add(part, colour, gx, h0 / PLATE, z + low, rot, note='gable slope')
                slopes += 1
                if part == '60481':
                    e = hi if side == 'hi' else lo
                    held[e] = held[outs[0]] = course + 1
                    tops[e] = tops[outs[0]] = h1 + 24
            for i in seg:
                if held.get(i) != course + 1:
                    tops[i] = h1
        course += 1
    # the ridge beam's posts up to its underside, in plates under the last brick, in timber
    for i, hb in exact.items():
        plates = int(round((hb - tops[i]) / PLATE))
        if plates > 0:
            _column(m, timber, gx, int(round(tops[i] / PLATE)), z + i, plates, rng, note='gable column')
    return {'courses': course, 'slopes': slopes, 'cells': {i for i in range(depth) if tops[i] > base}}


def _half_corner(a: float, n: int, pin_y: float, pin_z: float, front: bool, perp: float) -> tuple:
    """Where a hinged half's top edge stands (z, y LDU) at `perp` LDU over its pin line: n rows up from its hinge
    row, tipped a radians (the front half rises toward -z, the back toward +z)."""
    s_end = STUD * (n - 1) + 10
    sa, ca = math.sin(a), math.cos(a)
    zz = pin_z - s_end * ca + perp * sa if front else pin_z + s_end * ca - perp * sa
    return zz, pin_y + s_end * sa + perp * ca


def beam_roof(m: Model, x: int, y: int, z: int, length: int, depth: int, style: str = 'slate', seed: int = 1,
              pitch: float = 45.0, overhang: int = 1, gable_overhang=1, gable_colour=WHITE,
              boards=DARK_BROWN, timber=DARK_BROWN, cap_colour=None, gable: str | None = 'snot',
              board_rise: int = 3, finials: bool = False) -> dict:
    """A pitched roof as 21325 Medieval Blacksmith builds its own (ideas4, from the set's file): two halves on
    tilting hinges that stop short of the apex, a level ridge beam across the gables over their top edges under a
    cap of 45-degree slopes, and on each verge a bargeboard standing on the half's own edge studs.

    - Halves: as hinged_roof's (a woven panel of plates, the style's courses), the panel in the boards' colour as
      21325's reddish brown roof plates (it shows only at the eave and the verges: a fascia, one colour with the
      boards); each half's top row plain tiles, its top edge at the beam's lower edge (0-4 LDU outside it, 0.3 over
      to 2.5 under). Each half's pitch is solved on its own (near `pitch`), so both meet the beam at one height.
    - The ridge beam (21325's steps 150-309: a level plate beam on the gables' tops, a row of plates over it seen
      the roof's length): 4 studs wide on the apex (half a stud off it over an odd depth); a lower layer of 1 x 4
      plates across every stud, strips of plates along it tying them; on it the cap: 45-degree 2 x 1 slopes in
      pairs back to back (3040b), so the ridge reads as one row of ridge tiles continuing the roof's planes, in the
      cap colour. It stands on two posts at each gable (the gable's middle rows, built up to its underside) and on
      a ridge board of bricks hung under it between them, down between the halves' top ends (21325's round-brick
      posts): the audit reads the board, 1-3 LDU from each half, as the cap that joins them.
    - Bargeboards (21325's steps 213-230: a 1 x 12 brick on the roof's edge studs, a 1 x 6 tile on it): on each
      half's outer stud column, every row from the beam's corner to the eave, a 1-wide brick run and tiles over the
      panel, the last two studs a curved slope easing down to the eave: one straight band in one colour (panel,
      brick and tile, 48 LDU, 21325's), two plates proud of the courses, rising to the beam's lower corner, so the
      two boards and the ridge's end close the gable's top. A verge two studs out (gable_overhang 2, or a pair for
      the low and high ends) also hangs a brick under the panel.
    - Gables: snot_gable's plaster face (no boards of its own), its middle rows the beam's posts.

    x, y, z: the outer corner of the walls' tops (y plates up); length along the ridge (x), depth eave to eave.
    Returns {'top', 'pitch': (back, front), 'beam': (y plates of its underside, first row, rows), 'under',
    'gables'}."""
    st = ROOF_STYLES[style]
    rng = random.Random(seed)
    cap = cap_colour if cap_colour is not None else st['cap_colour']
    zf, zb = z + depth - 1, z
    pin_y = y * PLATE + 14
    pf, pb = zf * STUD + 10, zb * STUD + 10
    TOPT = 34                                           # a tile on the panel: its top over the pin line
    # the beam on the apex, 4 rows wide over an even depth and 3 over an odd one (a 4-wide beam half a stud off
    # the apex left no pitch at which both halves meet it: searched), the posts its middle rows
    if depth % 2:
        kc = z + (depth - 1) // 2
        layouts = [([kc - 1, kc, kc + 1], [kc])]
    else:
        kc = z + depth // 2
        layouts = [([kc - 2, kc - 1, kc, kc + 1], [kc - 1, kc])]

    def candidates(front, beam_rows, post_rows):
        """Each (top edge height, pitch, rows, raise) at which the half's top edge stands at the beam's lower
        edge, 0-4 LDU outside it (so the bargeboard's top end passes outside the beam's corner), and its end 1-1.9
        LDU clear of the posts and ridge board between the halves (the audit reads the board as the ridge's cap
        when it comes within 2 LDU of both halves, box to box): pitches 30-65 degrees in tenths, the top row a
        tile on 0, 1 or 2 plates."""
        zbk, zfr = beam_rows[0] * STUD, (beam_rows[-1] + 1) * STUD
        post_lo, post_hi = post_rows[0] * STUD, (post_rows[-1] + 1) * STUD
        pz = pf if front else pb
        out = []
        for n in range(2, 30):
            for raise_ in (0, 1, 2):
                for t in range(300, 651):
                    a = math.radians(t / 10)
                    cz, cy = _half_corner(a, n, pin_y, pz, front, TOPT + PLATE * raise_)
                    if not ((zfr <= cz <= zfr + 4) if front else (zbk - 4 <= cz <= zbk)):
                        continue
                    uz = _half_corner(a, n, pin_y, pz, front, 10)[0]
                    if (post_hi + 1 <= uz <= post_hi + 1.9) if front else (post_lo - 1.9 <= uz <= post_lo - 1):
                        out.append((cy, a, n, raise_))
        return out

    best = None
    for beam_rows_, post_rows_ in layouts:
        cands = [candidates(front, beam_rows_, post_rows_) for front in (False, True)]
        for k in range(y + 5, y + 80):
            hb = k * PLATE
            per = []
            for cs in cands:
                fit = [(abs(math.degrees(a) - pitch), n, a, r) for (cy, a, n, r) in cs if hb - 2.5 <= cy <= hb + 0.3]
                per.append(min(fit) if fit else None)
            if per[0] and per[1]:
                score = per[0][0] + per[1][0] + 0.3 * abs(math.degrees(per[0][2] - per[1][2]))
                if best is None or score < best[0]:
                    best = (score, k, per[0], per[1], beam_rows_, post_rows_)
    if best is None:
        m.problems.append(f'beam_roof: no pitch meets a beam over a depth of {depth}')
        return {'top': y, 'pitch': (0, 0)}
    _, kb, (_, nb, ab, rb), (_, nf, af, rf), beam_rows, post_rows = best
    hb = kb * PLATE
    go = gable_overhang if isinstance(gable_overhang, (tuple, list)) else (gable_overhang, gable_overhang)
    x0, L = x - go[0], length + go[0] + go[1]
    hang = {x0: go[0] >= 2, x0 + L - 1: go[1] >= 2}     # a verge one stud out would hang its brick on the face
    topmix = mix(*st['colours'])
    hinge_xs = list(range(x + 1, x + length - 2, 3))

    def half(front: bool):
        n, a, raise_ = (nf, af, rf) if front else (nb, ab, rb)
        row = zf if front else zb
        local = Model('half')
        rows = list(range(row - (n - 1), row + overhang + 1)) if front else list(range(row - overhang, row + n))
        top_row = rows[0] if front else rows[-1]
        for hx in hinge_xs:
            local.add('3938', DBG, hx, y + 1, row, 0 if front else 2, note=f'{style} hinge top')
        woven(local, {(x0 + i, r) for i in range(L) for r in rows}, y + 3, boards, rng, note=f'{style} panel')
        order = sorted(rows, reverse=front)             # eave first
        for k, r in enumerate(order):
            if r == top_row:
                if raise_:
                    run(local, PLATE1, boards, x0 + 1, y + 5, r, L - 2, 'x', rng, note=f'{style} top')
                run(local, TILE1, topmix, x0 + 1, y + 5 + raise_, r, L - 2, 'x', rng, note=f'{style} top')
                continue
            _dress(local, st, style, x0 + 1, L - 2, y + 5, r, 1 if front else 0, rng, topmix, k)
        # the bargeboards: every row, a brick run and tiles over the panel, the eave's two studs a curved slope
        z_lo, z_n = min(rows), len(rows)
        for vx in (x0, x0 + L - 1):
            if hang[vx]:
                # not under the top two rows: there the two halves' hung bricks meet down between them
                run(local, BRICK1, boards, vx, y, z_lo + 2 if front else z_lo, z_n - 2, 'z', rng, note='bargeboard')
            # one straight run to the eave (a curved slope on its last two studs, a plate taller than the tiles,
            # read to the critic as a kink and a flare): board_rise plates under the tiles (3: 21325's brick)
            if board_rise == 3:
                run(local, BRICK1, boards, vx, y + 5, z_lo, z_n, 'z', rng, note='bargeboard')
            else:
                seams = frozenset()
                for q in range(board_rise):
                    seams = run(local, PLATE1, boards, vx, y + 5 + q, z_lo, z_n, 'z', rng, avoid=seams,
                                note='bargeboard')
            run(local, TILE1, boards, vx, y + 5 + board_rise, z_lo, z_n, 'z', rng, note='bargeboard')
        R = _rx(a if front else -a)
        pin = (0.0, pin_y, pf if front else pb)
        for p in local.parts:
            o = p['origin']
            w = apply(R, (o[0] - pin[0], o[1] - pin[1], o[2] - pin[2]))
            m.add_at(p['part'], p['colour'], (w[0] + pin[0], w[1] + pin[1], w[2] + pin[2]), mul(R, p['M']),
                     note=p['note'], check=False)
        m.problems.extend(local.problems)

    for hx in hinge_xs:
        m.add('3937', DBG, hx, y, zf, 0, note=f'{style} hinge base')
        m.add('3937', DBG, hx, y, zb, 2, note=f'{style} hinge base')
    half(False)
    half(True)
    # the ridge beam: 1 x 4 (1 x 3) plates across every stud, strips of plates along it, the cap
    W = len(beam_rows)
    for i in range(L):
        m.add({3: '3623', 4: '3710'}[W], boards, x0 + i, kb, beam_rows[0], 1, note='ridge beam')
    # the ridge board hung under it between the halves' top ends (21325's ridge stands on round-brick posts
    # down between its halves): a brick deep, the posts' rows wide, from post to post (outside the gables it would
    # meet the gable face's tiles; one hung under the beam's end on a verge two studs out was tried with plate
    # boards, and the audit found a ridge gap either way)
    for seg in _segments(list(range(x + 1, x + length - 1))):
        for r in post_rows:
            run(m, BRICK1, boards, seg[0], kb - 3, r, len(seg), 'x', rng, note='ridge board')
    seams = set()
    for j, r in enumerate(beam_rows):
        seams = run(m, PLATE1, boards, x0, kb + 1, r, L, 'x', rng, avoid=seams if j % 2 else frozenset(),
                    note='ridge beam')
    # (the first cap, flat tiles on a 3-wide beam with turned finials, read to the critic as "a wide flat slab
    # carrying cone spikes"; the critic: "a single row of double 45-degree slopes")
    capc = cap if made_in('3040b', cap) else DBG
    fin = finials and made_in('4589', capc)
    if W == 4:
        # 45-degree 2 x 1 slopes back to back: one row of ridge tiles continuing the roof's planes
        for i in range(L):
            m.add('3040b', capc, x0 + i, kb + 2, beam_rows[0], 2, note='ridge cap')
            m.add('3040b', capc, x0 + i, kb + 2, beam_rows[2], 0, note='ridge cap')
        if fin:
            # on each end a short finial over the apex, where the two bargeboards rise to it (21325's horns): a
            # jumper across the two slopes' top studs, a round brick and a cone
            for fx in (x0, x0 + L - 1):
                m.add('3794b', capc, fx, kb + 5, beam_rows[1], 1, note='ridge finial')
                m.on_stud('3062b', boards, fx, kb + 6, beam_rows[1] + 0.5, note='ridge finial')
                m.on_stud('4589', capc, fx, kb + 9, beam_rows[1] + 0.5, note='ridge finial')
    else:
        # over three rows: cheese slopes turned out on the outer two, a plate and tiles between: a rolled ridge;
        # over the verges' columns in the boards' colour, so the ridge stops at the bargeboards and the two boards
        # meet over the apex in one cap (the critic, i10: "a flat grey strip running past the gable ends... an
        # official ridge stops at the bargeboards")
        for i in range(L):
            c = boards if i in (0, L - 1) and made_in('54200', boards) else capc
            m.add('54200', c, x0 + i, kb + 2, beam_rows[0], 2, note='ridge cap')
            m.add('54200', c, x0 + i, kb + 2, beam_rows[2], 0, note='ridge cap')
        run(m, PLATE1, capc, x0 + 1, kb + 2, beam_rows[1], L - 2, 'x', rng, note='ridge cap')
        x_t, n_t = (x0 + 1, L - 2)
        run(m, TILE1, capc, x_t, kb + 3, beam_rows[1], n_t, 'x', rng, note='ridge cap')
        for ex in (x0, x0 + L - 1):
            m.add(PLATE1[1], boards, ex, kb + 2, beam_rows[1], note='ridge cap')
            if not fin:
                m.add(TILE1[1], boards, ex, kb + 3, beam_rows[1], note='ridge cap')
        if fin:
            for fx in (x0, x0 + L - 1):
                m.add('3062b', boards, fx, kb + 3, beam_rows[1], note='ridge finial')
                m.add('4589', capc, fx, kb + 6, beam_rows[1], note='ridge finial')

    def under(zz: float):
        """The lowest underside of the halves over z (LDU), where a half reaches over it, else None."""
        hs = []
        for (front, pz, n, a) in ((True, pf, nf, af), (False, pb, nb, ab)):
            sa, ca = math.sin(a), math.cos(a)
            s = (((pz - zz) if front else (zz - pz)) + 10 * sa) / ca
            if -(10 + STUD * overhang) <= s <= STUD * (n - 1) + 10:
                hs.append(pin_y + s * sa + 10 * ca)
        return min(hs) if hs else None
    info = {'top': kb + (5 if W == 4 else 4),
            'pitch': (round(math.degrees(ab), 1), round(math.degrees(af), 1)), 'beam': (kb, beam_rows[0], W),
            'under': under}
    exact = {r - z: hb for r in post_rows}
    if gable == 'snot':
        info['gables'] = [snot_gable(m, gx, y, z, depth, face, under, rng, colour=gable_colour, timber=timber,
                                     board=None, lines=None, exact=exact)
                          for gx, face in ((x, '-x'), (x + length - 1, '+x'))]
    elif gable == 'slope':
        info['gables'] = [slope_gable(m, gx, y, z, depth, under, rng, colour=gable_colour, timber=timber,
                                      exact=exact)
                          for gx in (x, x + length - 1)]
    return info


def snot_gable(m: Model, gx: int, y: int, z: int, depth: int, face: str, under, rng: random.Random,
               colour=WHITE, timber=DARK_BROWN, board=REDDISH_BROWN, lines=None, posts: bool = True,
               exact: dict | None = None) -> dict:
    """A gable built sideways under a pitched roof (10350 Tudor Corner's plaster gables, 21325's bargeboards).

    On the gable wall's top (column gx, rows z .. z + depth - 1, y plates up): a dark sill plate, then in every
    row a column of 1 x 1 x 1 2/3 bricks with two side studs (32952) turned out toward face ('-x' or '+x'), each
    column on its own few plates so its top comes within 8 LDU of the roof over it (under: z in LDU -> the
    roof's underside there, or None); on their side studs a face of tiles standing on end: smooth plaster with
    two dark posts symmetric about the middle, no studs and no plate seams. Over the face's stepped top, on each
    side, a bargeboard: a 2-wide plate tiled smooth, turned in the gable's plane to the roof's pitch on one stud
    of the face (a 1 x 1 plate there instead of a tile, the pivot), its top edge 1-4 LDU under the roof all
    along, so no stair-step shows: the front's board runs to the apex, the back's stops against it. (A 1-wide
    board grips only along its middle, which a face cell's middle never brings nearer than about 15 LDU under
    the roof, square to it: tried, it found no board at depth 9 or 18 and stopped 15-19 LDU short at others.)
    lines: the roof's geometry (hinged_roof passes it): {'a', 'pin_y', 'pf', 'pb', 'T0'}; without it, no boards.
    exact (beam_roof): {row index: LDU}: that row's column tops out exactly there (the post a level ridge beam
    stands on); then a row only partly under the roof still gets its column, up to the lowest underside over it.
    Returns {'columns', 'cells', 'boards': [(side, plate, LDU under the roof, LDU short of its stop)]}."""
    rot = 3 if face == '-x' else 1                      # 32952's side studs face +z at rot 0
    xt = gx * STUD - 8 if face == '-x' else (gx + 1) * STUD   # the face tiles' low x
    # the sill: a dark plate run along the wall's top
    run(m, PLATE1, timber, gx, y, z, depth, 'z', rng, note='gable sill')
    base = (y + 1) * PLATE
    col_of = {}                                         # column -> (plates under its 32952s, 32952s)
    U = {}
    for i in range(depth):
        z0 = (z + i) * STUD
        us = [under(z0 + t) for t in range(0, 21, 2)]
        if exact and i in exact:
            # the ridge beam's post: plates then 32952s whose top is the beam's underside
            k = int(round((exact[i] - base) / PLATE))
            if k >= 5:
                col_of[i] = (k % 5, (k - k % 5) // 5)
                U[i] = exact[i] + 1
            continue
        if exact:
            us = [u for u in us if u is not None]
            if not us:
                continue
        elif any(u is None for u in us):
            continue
        U[i] = min(us)
        best = None
        for p in range(5):
            n = int((U[i] - 1 - base - PLATE * p) // 40)
            if n >= 1 and (best is None or PLATE * p + 40 * n > PLATE * best[0] + 40 * best[1]):
                best = (p, n)
        if best:
            col_of[i] = best

    def cell_y(i, k):
        p, _n = col_of[i]
        return base + PLATE * p + 20 * k                # the cell's foot

    # the boards' pivots: a face cell whose middle stands 11-14 LDU under the roof's underside line, measured
    # square to it (the board's upper row then sits on it, its top edge 1-4 LDU under the roof), chosen so the
    # board's end comes nearest where it must stop
    boards = []
    pivots = {}
    if lines and board is not None:
        a = lines['a']
        sa, ca = math.sin(a), math.cos(a)
        T0, pin_y = lines['T0'], lines['pin_y']
        # (z, y) points: each side's underside line, a point on it, its direction toward the apex, its normal down
        F0, dF, nF = (lines['pf'] + T0 * sa, pin_y + T0 * ca), (-ca, sa), (-sa, -ca)
        B0, dB, nB = (lines['pb'] - T0 * sa, pin_y + T0 * ca), (ca, sa), (sa, -ca)

        def dot(u, v):
            return u[0] * v[0] + u[1] * v[1]

        def sub(u, v):
            return (u[0] - v[0], u[1] - v[1])

        def meet(p0, d0, p1, d1):
            # where p0 + t d0 meets p1 + s d1: t
            det = d0[0] * (-d1[1]) - d0[1] * (-d1[0])
            r = sub(p1, p0)
            return (r[0] * (-d1[1]) - r[1] * (-d1[0])) / det
        sides = []
        for side, P0, d, n, edge_z in (('front', F0, dF, nF, (z + depth) * STUD), ('back', B0, dB, nB, z * STUD)):
            sides.append((side, P0, d, n, edge_z))
        chosen = {}
        for side, P0, d, n, edge_z in sides:
            best = None
            for i, (p, nn) in col_of.items():
                for pp in range(5):
                    n2 = int((U[i] - 1 - base - PLATE * pp) // 40)
                    if n2 < 1:
                        continue
                    # the pivot a 1 x 1 plate on cell k's stud, or a jumper over cells k and k + 1 (its stud half
                    # a cell higher: twice the places a board can sit)
                    for k, rp, jump in ((k, rp, jump) for k in range(2 * n2) for rp in (0, 1) for jump in (0, 1)
                                        if k + jump < 2 * n2):
                        c = ((z + i) * STUD + 10, base + PLATE * pp + 20 * k + (20 if jump else 10))
                        dist = dot(sub(c, P0), n)
                        # the pivot under the board's lower row (30 LDU under its top edge) or upper row (10)
                        g = dist - (10 if rp else 30)
                        if not 1.0 <= g <= 4.0:
                            continue
                        # the board's top edge: the underside line moved g down; where the board must stop
                        Q = (P0[0] + g * n[0], P0[1] + g * n[1])
                        tP = dot(sub(c, Q), d)
                        if side == 'front':
                            # the apex: where the top edge meets the back half's underside, 2 LDU short
                            tA = meet(Q, d, B0, dB) - 2
                        else:
                            fr = chosen.get('front')
                            if fr is None:
                                continue
                            # against the front board's lower edge (40 under its top edge), 2 LDU short
                            gF = fr['g']
                            QF = (F0[0] + (gF + 40) * nF[0], F0[1] + (gF + 40) * nF[1])
                            tA = meet(Q, d, QF, dF) - 2
                        j = math.floor((tA - tP - 10) / 20)
                        if j < 0:
                            continue
                        gap = tA - (tP + 10 + 20 * j)
                        # the eave end: the top edge's t over the gable's outer edge, reached by k2 cells below
                        tE = (edge_z - Q[0]) / d[0]
                        k2 = max(0, math.ceil((tP - 10 - tE) / 20))
                        N = j + 1 + k2
                        score = gap + (0 if pp == p else 0.5)
                        if N <= 12 and (best is None or score < best[0]):
                            best = (score, dict(i=i, p=pp, k=k, g=g, j=j, k2=k2, N=N, gap=gap, c=c, rp=rp,
                                                jump=jump))
            if best:
                chosen[side] = best[1]
        for side, info in chosen.items():
            col_of[info['i']] = (info['p'], int((U[info['i']] - 1 - base - PLATE * info['p']) // 40))
            pivots[(info['i'], info['k'])] = side
            if info['jump']:
                pivots[(info['i'], info['k'] + 1)] = side + ' upper'
    # the eave corners, too low for a 32952: plates up to just under the roof (else a dark gap shows the hinges)
    for i in sorted(set(U) - set(col_of)):
        for t in range(int((U[i] - 1 - base) // PLATE)):
            m.add('3024', colour if made_in('3024', colour) else WHITE, gx, y + 1 + t, z + i, note='gable corner')
    # the core: plates then 32952s in each column
    for i, (p, n) in sorted(col_of.items()):
        for t in range(p):
            m.add('3024', colour if made_in('3024', colour) else WHITE, gx, y + 1 + t, z + i, note='gable column')
        for j in range(n):
            lo, _hi = box_of('32952', rot_y(rot), (0, 0, 0))
            o = (gx * STUD - lo[0], base + PLATE * p + 40 * j - lo[1], (z + i) * STUD - lo[2])
            m.add_at('32952', colour if made_in('32952', colour) else WHITE, o, rot_y(rot), note='gable column')
    # the face: tiles on end up each column, the posts dark, the pivots 1 x 1 plates
    mid = depth / 2
    post_cols = {i for i in range(depth) if abs(i + 0.5 - mid) in (1.5, 2.0)} if posts else set()
    cells = set()
    for i, (p, n) in sorted(col_of.items()):
        col = timber if i in post_cols else colour
        ks = [k for k in range(2 * n) if (i, k) not in pivots]
        cells |= {(i, k) for k in range(2 * n)}
        for k in [k for k in range(2 * n) if (i, k) in pivots and 'upper' not in pivots[(i, k)]]:
            jump = chosen[pivots[(i, k)]]['jump']
            m.add_face('3794b' if jump else '3024', board, face, (xt, cell_y(i, k), (z + i) * STUD), 0,
                       note='bargeboard pivot')
        for seg in _segments(ks):
            top = None
            if exact and seg[-1] == 2 * n - 1 and len(seg) > 1:
                # (beam_roof) each column's top cell in the timber's colour: under the roof the face's steps then
                # read as a rafter line in shadow, not white stairs (the critic: "the plaster fills the gable in
                # visible stair-steps")
                top, seg = seg[-1], seg[:-1]
            pieces = split(len(seg), lengths(TILE1, col), rng)
            at = seg[0]
            for q in pieces:
                m.add_face(TILE1[q], col, face, (xt, cell_y(i, at), (z + i) * STUD), 0,
                           note='gable post' if i in post_cols else 'gable plaster')
                at += q
            if top is not None:
                m.add_face('3070b', timber, face, (xt, cell_y(i, top), (z + i) * STUD), 0, note='gable rafter')
    # the boards: a 2-wide plate on the pivot, smooth tiles on it, turned to the pitch about the pivot's stud. The
    # plate is hidden under the tiles but for its edge: where the board's colour has no plate that long (dark brown
    # stops at 2 x 6), the nearest dark one that has it (round 3 dropped a depth-13 house's boards without a word:
    # its stepped gable showed bare, "jagged plaster")
    def carrier(p):
        return next((c for c in (board, BLACK, DARK_BROWN, REDDISH_BROWN) if made_in(p, c)), None)
    if pivots:
        PL = {k: p for k, p in PLATE2.items() if carrier(p) is not None}
        xp = xt - 8 if face == '-x' else xt + 8          # the board plate's low x, on the face
        xtile = xt - 16 if face == '-x' else xt + 16
        for (i, k), side in pivots.items():
            if 'upper' in side:
                continue
            info = chosen[side]
            N = min((n for n in PL if n >= info['N']), default=None)
            if N is None:
                m.problems.append(f'snot_gable: no 2-wide plate {info["N"]} long for the {side} board')
                continue
            extra = N - info['N']
            zc, yc = info['c']
            # unturned, the board lies along z with the pivot in its upper row; the front board's -z end is its
            # apex end, the back board's +z end
            below = info['j'] if side == 'front' else info['k2'] + extra
            z_lo, y_lo = zc - 10 - 20 * below, yc - 10 - 20 * info['rp']
            local = Model('board')
            local.add_face(PL[N], carrier(PL[N]), face, (xp, y_lo, z_lo), 1, note='bargeboard', check=False)
            # tiled smooth in the board's colour, both rows: one board two studs deep from the eave to the apex
            # (21325's thick bargeboards); a lower row in the plaster's colour read as loose white tiles
            for row, col in ((1, board), (0, board)):
                col = col if all(made_in(TILE1[q], col) for q in (1, 2, 4)) else board
                pieces = split(N, lengths(TILE1, col), rng)
                at = 0
                for q in pieces:
                    local.add_face(TILE1[q], col, face, (xtile, y_lo + 20 * row, z_lo + 20 * at), 1,
                                   note='bargeboard', check=False)
                    at += q
            th = a if side == 'front' else -a
            R = _rx(th)
            for prt in local.parts:
                o = prt['origin']
                w = apply(R, (0.0, o[1] - yc, o[2] - zc))
                m.add_at(prt['part'], prt['colour'], (o[0], w[1] + yc, w[2] + zc), mul(R, prt['M']),
                         note=prt['note'], check=False)
            boards.append((side, PL[N], round(info['g'], 1), round(info['gap'], 1)))
    return {'columns': sum(n for (_p, n) in col_of.values()), 'cells': cells, 'boards': boards}


def _row_course(zz, z, depth, overhang, rows):
    out = []
    for side in (0, 1):
        for k in range(rows):
            r = (z - overhang + k) if side == 0 else (z + depth - 1 + overhang - k)
            rr = r + 1 if side == 0 else r - 1
            if zz in (r, rr):
                out.append(k)
    return out or [0]


def _column(m, colour, x, y, z, plates, rng, note):
    while plates >= 3:
        m.add('3005', colour(rng) if callable(colour) else colour, x, y, z, note=note)
        y += 3
        plates -= 3
    while plates >= 1:
        m.add('3024', colour(rng) if callable(colour) else colour, x, y, z, note=note)
        y += 1
        plates -= 1


def _dress(m, st, style, x0, L, y, r, side, rng, topmix, k):
    if callable(st.get('dress')):
        # a style a module brings with its own dressing (ginger.py's iced courses): (m, x0, L, y, r, side, rng, k)
        return st['dress'](m, x0, L, y, r, side, rng, k)
    rot = 2 if side == 0 else 0          # slopes run down toward the eave: -z on the front, +z on the back
    at = 0
    parts = st['top']
    weights = st['top_w']
    if style == 'pantile':
        # barrel tiles in columns over every second stud, cheese troughs between: ribs down the roof
        for i in range(L):
            part = '98138' if (i + (x0 % 2)) % 2 == 0 else '54200'
            c = topmix(rng)
            if not made_in(part, c):
                c = DARK_ORANGE
            m.add(part, c, x0 + i, y, r, 0 if part == '98138' else rot, note=f'pantile {k}')
        return
    if style == 'tile':
        # flat 1 x 2 tiles in a running bond, every second course starting with a 1 x 1, each tile's tone its own
        # (dark grey mostly, light grey, now and then a sand green): one smooth plane with its joints showing
        at = 0
        if k % 2:
            m.add('3070b', topmix(rng), x0, y, r, note=f'tile {k}')
            at = 1
        while at < L:
            if at + 2 <= L:
                m.add('3069b', topmix(rng), x0 + at, y, r, 0, note=f'tile {k}')
                at += 2
            else:
                m.add('3070b', topmix(rng), x0 + at, y, r, note=f'tile {k}')
                at += 1
        return
    if style == 'slate':
        # 1 x 2 slates in a running bond: every second course starts with a half slate, so each joint sits over
        # the middle of the slate below and the courses read as courses; two greys by course, light with every
        # third dark, the eave course dark (the lead: "the scattered black tiles are back: two greys in courses")
        tone = DBG if k % 3 == 0 else LBG
        at = 0
        if k % 2:
            m.add('54200', tone, x0, y, r, rot, note=f'slate {k}')
            at = 1
        while at < L:
            c = tone
            if at + 2 <= L:
                m.add('85984', c, x0 + at, y, r, rot, note=f'slate {k}')
                at += 2
            else:
                m.add('54200', c, x0 + at, y, r, rot, note=f'slate {k}')
                at += 1
        return
    if style == 'thatch':
        # straw laid in courses: each course mostly one tone (tan and dark tan in turn, a little olive), every
        # second course a band of grille tiles lying flat between cheese lips, the others a full row of cheese
        # slopes, so the eye reads rows of bundles with a shadow line under each; the outer stud each end runs
        # down sideways (the thatch rolls over the verge)
        # (quieter after the lead's look at w8: no round-plate dots, the tone held across a course)
        tone = (TAN, DARK_TAN)[k % 2]
        while at < L:
            edge = at in (0, L - 1)
            if edge:
                part = '54200'
            elif k % 2 == 0:
                part = '2412b' if rng.random() < 0.85 else '54200'
            else:
                part = '54200'
            if part == '2412b' and (at + 2 > L - 1):
                part = '54200'
            c = tone if rng.random() < 0.93 else topmix(rng)
            if part is not None and not made_in(part, c):
                c = TAN
            if part == '54200':
                turn = (3 if at == 0 else 1) if edge else rot
                m.add('54200', c, x0 + at, y, r, turn, note=f'thatch {k}')
                at += 1
            elif part == '2412b':
                m.add('2412b', c, x0 + at, y, r, 0, note=f'thatch {k} grille')
                at += 2
            elif part == '6141':
                m.add('6141', c, x0 + at, y, r, note=f'thatch {k} stud')
                at += 1
            else:
                at += 1                  # the strip's own stud shows
        return
    while at < L:
        part = rng.choices(parts, weights)[0]
        w = round((body(part)[3] - body(part)[0]) / STUD)
        if at + w > L:
            part, w = '54200', 1
        c = topmix(rng)
        if not made_in(part, c):
            c = st['colours'][0][0]
        m.add(part, c, x0 + at, y, r, rot, note=f'{style} {k}')
        at += w


def _ridge(m, st, style, x0, L, y, zr, rng):
    """The ridge over the shared top strip (rows zr, zr + 1): a row of 2 x 1 double slopes across it, in the
    roof's own colour. (Curved 4 x 1 double slopes, a rolled ridge, only rest there: their underside's pin falls
    between the strip's studs, so the audit finds them held by nothing.)"""
    part, c = st['ridge'], st['ridge_colour']
    i = 0
    while i < L:
        if part == '30367b' and i + 2 <= L:
            # a plump scalloped roll: 2 x 2 domes along the ridge strip. (2 x 2 curved slopes back to back
            # were the first try: the audit finds a curved slope's tubes 8 LDU over the studs it stands on.)
            m.add('30367b', c, x0 + i, y, zr, note=f'{style} ridge roll')
            i += 2
        else:
            m.add('3044b', c if made_in('3044b', c) else st['colours'][0][0], x0 + i, y, zr, 0,
                  note=f'{style} ridge')
            i += 1


# ---------------------------------------------------------------------------------------------------------------
# Trees

def on_side(m: Model, part: str, colour: int, face: str, cx: int, cz: int, yb: float, spin: int = 0,
            note: str = '') -> int:
    """A 1 x 1 part (a round plate, a tile, a cheese slope) on the side stud of the brick in cell (cx, cz) whose
    bottom is at yb plates, its underside on that brick's `face` side. A side stud stands 14 LDU over the brick's
    foot (4733, 87087, 11211, 30414)."""
    M = mul(_spin(face, spin), FACE[face])
    lo, hi = box_of(part, M, (0, 0, 0))
    ext = [hi[i] - lo[i] for i in range(3)]
    y0 = yb * PLATE + 14 - ext[1] / 2
    if face == '+x':
        low = ((cx + 1) * STUD, y0, cz * STUD + (STUD - ext[2]) / 2)
    elif face == '-x':
        low = (cx * STUD - ext[0], y0, cz * STUD + (STUD - ext[2]) / 2)
    elif face == '+z':
        low = (cx * STUD + (STUD - ext[0]) / 2, y0, (cz + 1) * STUD)
    else:
        low = (cx * STUD + (STUD - ext[0]) / 2, y0, cz * STUD - ext[2])
    return m.add_face(part, colour, face, low, spin, note=note)


def bark_trunk(m: Model, x: int, y: int, z: int, layers: int, rng: random.Random,
               core=REDDISH_BROWN, bark=((REDDISH_BROWN, 5), (DARK_BROWN, 3)), note='trunk'):
    """A 2 x 2 trunk of bricks with studs on two adjacent sides (26604), each turned so its studs face out, every
    side stud dressed with a round plate, a tile or a cheese slope turned out (bark that catches the light),
    layers bricks high, on the surface at y. (Bricks with studs on four sides, 4733, side by side push their
    inner studs into each other: the audit finds them 1.2 LDU through.)"""
    barkmix = mix(*bark)
    turn = {(1, 1): 0, (1, 0): 1, (0, 0): 2, (0, 1): 3}      # 26604's studs face +z and +x at rot 0
    for k in range(layers):
        yy = y + 3 * k
        for (i, j) in ((0, 0), (1, 0), (0, 1), (1, 1)):
            if k == 0:
                # the roots stand against the first layer: plain bricks, no side studs to run into them
                m.add('3005', core, x + i, yy, z + j, note=note)
                continue
            m.add('26604', core if made_in('26604', core) else REDDISH_BROWN, x + i, yy, z + j, turn[(i, j)],
                  note=note)
            faces = ['-x' if i == 0 else '+x', '-z' if j == 0 else '+z']
            for f in faces:
                part = rng.choices(('6141', '3070b', '54200'), (5, 2, 1))[0]
                c = barkmix(rng)
                if not made_in(part, c):
                    c = REDDISH_BROWN
                spin = rng.choice((0, 2)) if part == '54200' else 0
                on_side(m, part, c, f, x + i, z + j, yy, spin, note=f'{note} bark')


def roots(m: Model, x: int, y: int, z: int, rng: random.Random, colours=((REDDISH_BROWN, 3), (DARK_BROWN, 2)),
          note='roots'):
    """Root buttresses round a 2 x 2 trunk at (x, z): slopes running down and out on every side, long and short,
    and double-convex corners. A root yields to what already stands where it would run (a wall, a path's edge):
    it is left off, the others as they were."""
    cm = mix(*colours)

    def lay(part, cx, cz, rot):
        c = cm(rng)                      # drawn first, so a root left off changes none of the others
        c = c if made_in(part, c) else REDDISH_BROWN
        M = rot_y(rot)
        lo0, _ = box_of(part, M, (0, 0, 0))
        lo, hi = box_of(part, M, (cx * STUD - lo0[0], y * PLATE - lo0[1], cz * STUD - lo0[2]))
        for k in m._near(lo, hi):
            o = m.parts[k]
            if all(min(hi[i], o['hi'][i]) - max(lo[i], o['lo'][i]) > 1.0 for i in range(3)):
                return
        m.add(part, c, cx, y, cz, rot, note=note)

    sides = [('-z', 2, lambda i: (x + i, z - 2), lambda i: (x + i, z - 3)),
             ('+z', 0, lambda i: (x + i, z + 2), lambda i: (x + i, z + 2)),
             ('-x', 3, lambda j: (x - 2, z + j), lambda j: (x - 3, z + j)),
             ('+x', 1, lambda j: (x + 2, z + j), lambda j: (x + 2, z + j))]
    for (_f, rot, two, three) in sides:
        for i in (0, 1):
            pick = rng.random()
            if pick < 0.35:
                cx, cz = three(i)
                lay('4286', cx, cz, rot)
            elif pick < 0.85:
                cx, cz = two(i)
                lay('3040b', cx, cz, rot)
            else:
                cx, cz = two(i)
                # a short root: a cheese slope against the trunk
                hx, hz = {0: (cx, cz), 1: (cx, cz), 2: (cx, cz + 1), 3: (cx + 1, cz)}[rot]
                lay('54200', hx, hz, rot)
    # corners: a double convex slope with its high corner against the trunk's corner
    for (cx, cz, rot) in ((x - 2, z - 2, 2), (x + 2, z - 2, 1), (x + 2, z + 2, 0), (x - 2, z + 2, 3)):
        if rng.random() < 0.75:
            lay('3045', cx, cz, rot)


def _leaf(m: Model, part: str, colour: int, sx: int, sy: float, sz: int, rot: int, note: str):
    return m.on_stud(part, colour, sx, sy, sz, 90 * rot, note=note)


def _tufts(m: Model, leaf_idx: int, colours, rng: random.Random, n: int, part='32607', note='tuft'):
    """Small leaf plates on a big leaf's top studs, where nothing is near above."""
    leaf = m.parts[leaf_idx]
    ox, oy, oz = leaf['origin']
    M = leaf['M']
    top = leaf['lo'][1] + PLATE
    studs = [(0, 0), (40, -40), (-40, -40), (20, -40), (-20, -40), (40, -20), (-40, -20), (40, 0), (-40, 0),
             (20, 20), (-20, 20), (20, 40), (-20, 40), (0, 60)]
    rng.shuffle(studs)
    placed = 0
    chosen = []
    for (dx, dz) in studs:
        if placed >= n:
            break
        if any(abs(dx - a) < 40 and abs(dz - b) < 40 for (a, b) in chosen):
            continue                     # a tuft's leaves reach into the next stud's cell
        wx, _, wz = apply(M, (dx, 0, dz))
        sx, sz = (ox + wx - 10) / STUD, (oz + wz - 10) / STUD
        if abs(sx - round(sx)) > 0.01 or abs(sz - round(sz)) > 0.01:
            continue
        sx, sz = round(sx), round(sz)
        lo = (sx * STUD - 18, top, sz * STUD - 18)
        hi = (sx * STUD + 38, top + 2.5 * PLATE, sz * STUD + 38)
        if any(m.parts[j]['lo'][1] < hi[1] and m.parts[j]['hi'][1] > lo[1] + 0.5 and
               all(min(hi[i], m.parts[j]['hi'][i]) - max(lo[i], m.parts[j]['lo'][i]) > 0 for i in (0, 2))
               for j in m._near(lo, hi) if j != leaf_idx):
            continue
        c = rng.choice(colours)
        if not made_in(part, c):
            continue
        m.on_stud(part, c, sx, top / PLATE, sz, rng.choice((0, 90, 180, 270)), note=note)
        chosen.append((dx, dz))
        placed += 1
    return placed


TREE_SPECIES = {
    # the oak's crown opens into clumps: branches of 3 to 5 plates between its tiers, dark green low, green in
    # the middle, bright green where the light falls on top
    'oak': dict(leaves=((GREEN, 4), (DARK_GREEN, 3), (BRIGHT_GREEN, 2)), top=((BRIGHT_GREEN, 2), (GREEN, 1)),
                tufts=(LIME, BRIGHT_GREEN, GREEN), tuft='32607', trunk=4, gaps=(3, 5, 5), core=5,
                by_tier=(((DARK_GREEN, 3), (GREEN, 1)), ((GREEN, 3), (DARK_GREEN, 1)),
                         ((GREEN, 2), (BRIGHT_GREEN, 2)), ((BRIGHT_GREEN, 3), (GREEN, 1)))),
    'blossom': dict(leaves=((BRIGHT_PINK, 4), (WHITE, 2), (DARK_PINK, 0)), top=((BRIGHT_PINK, 2), (WHITE, 1)),
                    tufts=(WHITE, BRIGHT_PINK, DARK_PINK), tuft='33291', trunk=3),
    'apple': dict(leaves=((GREEN, 3), (BRIGHT_GREEN, 3), (DARK_GREEN, 1)), top=((BRIGHT_GREEN, 1),),
                  tufts=(RED, RED, LIME), tuft='6141', trunk=3),
}


def deciduous_tree(m: Model, x: int, y: int, z: int, species: str = 'oak', seed: int = 1) -> dict:
    """A broadleaf tree on the surface at y: flared roots, a bark-dressed 2 x 2 trunk (x, z its corner cell), a
    cross of limbs, twigs of round bricks at two heights so the leaf clusters (6 x 5 leaves turned outward)
    layer without touching, a second smaller tier on a hub, a crown cap, and small leaf (or blossom, or fruit)
    plates scattered on the leaves' studs. About 14 x 14 studs and 30 plates tall."""
    sp = TREE_SPECIES[species]
    rng = random.Random(seed)
    leafmix, topmix = mix(*sp['leaves']), mix(*sp['top'])

    def lc(mixer):
        c = mixer(rng)
        return c if made_in('2417', c) else GREEN

    roots(m, x, y, z, rng)
    layers = sp['trunk']
    bark_trunk(m, x, y, z, layers, rng)
    yt = y + 3 * layers
    cx, cz = x + 1, z + 1                       # the trunk's middle: the corner its four cells share
    # four limbs out of the trunk's top, two plates each way so they cross: north and south a plate up from
    # the trunk, east and west a plate over them, each reaching four studs out
    m.add('3666', REDDISH_BROWN, cx - 1, yt, cz - 5, 1, note='limb')
    m.add('3666', REDDISH_BROWN, cx, yt, cz - 1, 1, note='limb')
    m.add('3666', REDDISH_BROWN, cx - 1, yt + 1, cz - 1, 0, note='limb')
    m.add('3666', REDDISH_BROWN, cx - 5, yt + 1, cz, 0, note='limb')
    # the lowest tier: a pinwheel of four big leaves on posts at the limbs' ends, so each leaf's back clears
    # the next one's side and the trunk (21318: level layers stepping down and out make a dome)
    h0 = yt + 3
    first = [((cx - 1, cz - 5), yt + 1, 2), ((cx + 4, cz - 1), yt + 2, 1), ((cx, cz + 4), yt + 1, 0),
             ((cx - 5, cz), yt + 2, 3)]
    by_tier = [mix(*c) for c in sp.get('by_tier', ())]
    tiers = [[]]
    for (ax, az), base, rot in first:
        for yy in range(int(base), h0):
            m.add('6141', REDDISH_BROWN, ax, yy, az, note='twig')
        tiers[0].append(_leaf(m, '2417', lc(by_tier[0] if by_tier else leafmix), ax, h0, az, rot, 'leaves 0'))
    # the trunk climbs on through the crown's middle, the leaves of each tier clear of it
    n_tiers = 4
    core = sp.get('core', 3)
    for k in range(core):
        m.add('3941', REDDISH_BROWN, cx - 1, yt + 2 + 3 * k, cz - 1, note='crown trunk')
    col_top = yt + 2 + 3 * core

    def colour_of(t):
        if by_tier:
            return lc(by_tier[min(t, len(by_tier) - 1)])
        return lc(topmix if t >= n_tiers - 2 else leafmix)
    def cap():
        # a cap on the trunk's top: small leaves turned across each other
        m.add('3022', GREEN, cx - 1, col_top, cz - 1, note='crown cap')
        for (ax, az, rot) in ((cx - 1, cz - 1, 2), (cx, cz, 0)):
            c = topmix(rng)
            m.on_stud('2423', c if made_in('2423', c) else GREEN, ax, col_top + 1, az, 90 * rot, note='crown top')
    # an open crown (branches between its tiers) reaches the cap's height: the cap first, the tiers round it
    if 'gaps' in sp:
        cap()
    _crown_tiers(m, cx, cz, h0, tiers, [5.2 - 1.15 * t for t in range(1, n_tiers)], colour_of,
                 gaps=sp.get('gaps', (2,)), rng=rng)
    if 'gaps' not in sp:
        cap()
    for tier in tiers:
        for li in tier:
            _tufts(m, li, sp['tufts'], rng, 3, part=sp['tuft'], note=f'{species} tuft')
    return {'top': col_top + 2}


def _crown_tiers(m: Model, cx: int, cz: int, h0: float, tiers: list, radii: list, colour_of, per_tier: int = 6,
                 gaps=(2,), rng: random.Random | None = None, arc: tuple | None = None):
    """Tiers of 6 x 5 leaves above a first tier (tiers[0]): each leaf on a stud of a leaf of the tier below,
    chosen nearest a point on the tier's circle (radii[t - 1] studs from (cx, cz)) in each of per_tier
    directions, facing out, where its box touches no other part. gaps: how many plates over the leaf below each
    leaf stands, drawn per leaf: 2 is a round plate seat (the clusters overlap closely); 3 or more a branch of
    reddish brown round bricks and plates showing between the clusters, so the crown opens into separate
    clumps at different heights."""
    for t in range(1, len(radii) + 1):
        radius = radii[t - 1]
        tiers.append([])
        below = tiers[t - 1]
        if arc:
            # only toward one side (a limb's cluster reaches out, not back over the trunk): spread over the arc,
            # degrees from +x toward +z
            angs = [arc[0] + (arc[1] - arc[0]) * (i + 0.5 + 0.25 * (t % 2)) / per_tier for i in range(per_tier)]
        else:
            angs = [30 * t + 360 / per_tier * i for i in range(per_tier)]
        targets = [(math.cos(math.radians(a)) * radius, math.sin(math.radians(a)) * radius) for a in angs]
        for (tx, tz) in targets:
            gap = gaps[0] if len(gaps) == 1 else rng.choice(gaps)
            best = None
            for li in below:
                hb = round(m.parts[li]['lo'][1] / PLATE)
                ht = hb + gap
                for (sx, sz) in _leaf_studs(m, li):
                    for rot in range(4):
                        f = apply(rot_y(rot), (0, 0, 10))
                        lx, lz = sx + 0.5 + f[0] / STUD - cx, sz + 0.5 + f[2] / STUD - cz
                        out = (lx * tx + lz * tz) / (math.hypot(lx, lz) * math.hypot(tx, tz) + 1e-6)
                        d = math.hypot(lx - tx, lz - tz) - 0.6 * out
                        if (best is None or d < best[0]) and _fits_leaf(m, sx, ht, sz, rot) \
                                and _column_clear(m, sx, hb + 1, ht - 1, sz):
                            best = (d, sx, sz, rot, hb, ht)
            if best is None:
                continue
            _, sx, sz, rot, hb, ht = best
            yy = hb + 1
            while ht - 1 - yy >= 3:
                m.on_stud('3062b', REDDISH_BROWN, sx, yy, sz, note='branch')
                yy += 3
            while yy < ht - 1:
                m.on_stud('6141', REDDISH_BROWN, sx, yy, sz, note='branch')
                yy += 1
            m.on_stud('6141', GREEN if gap == 2 else REDDISH_BROWN, sx, ht - 1, sz, note='leaf seat')
            tiers[t].append(_leaf(m, '2417', colour_of(t), sx, ht, sz, rot, f'leaves {t}'))
    return tiers


def _column_clear(m: Model, sx: int, y0: float, y1: float, sz: int) -> bool:
    """Is the 1 x 1 column over stud (sx, sz) from plate y0 up to y1 empty (a branch would stand there)?"""
    if y1 <= y0:
        return True
    lo, hi = (sx * STUD + 1, y0 * PLATE + 0.5, sz * STUD + 1), (sx * STUD + STUD - 1, y1 * PLATE, sz * STUD + STUD - 1)
    return not any(all(min(hi[i], m.parts[j]['hi'][i]) - max(lo[i], m.parts[j]['lo'][i]) > 1.0 for i in range(3))
                   for j in m._near(lo, hi))


LEAF_STUDS = [(0, 0), (40, -40), (-40, -40), (20, -40), (-20, -40), (40, -20), (-40, -20), (40, 0), (-40, 0),
              (20, 20), (-20, 20), (20, 40), (-20, 40), (0, 60)]


def _leaf_studs(m: Model, idx: int) -> list:
    """The cells of a 6 x 5 leaf's top studs."""
    leaf = m.parts[idx]
    ox, _, oz = leaf['origin']
    out = []
    for (dx, dz) in LEAF_STUDS:
        wx, _, wz = apply(leaf['M'], (dx, 0, dz))
        sx, sz = (ox + wx - 10) / STUD, (oz + wz - 10) / STUD
        if abs(sx - round(sx)) < 0.01 and abs(sz - round(sz)) < 0.01:
            out.append((round(sx), round(sz)))
    return out


def _fits_leaf(m: Model, sx: int, ht: float, sz: int, rot: int) -> bool:
    """Would a 6 x 5 leaf at stud (sx, sz), height ht, turned rot, on a round plate a plate below, touch nothing?"""
    M = rot_y(rot)
    lo, hi = box_of('2417', M, (sx * STUD + 10, ht * PLATE + 8, sz * STUD + 10))
    lo = (lo[0], lo[1] - PLATE, lo[2])       # its seat too, and room over the studs below it
    for j in m._near(lo, hi):
        o = m.parts[j]
        if all(min(hi[i], o['hi'][i]) - max(lo[i], o['lo'][i]) > 1.0 for i in range(3)):
            # the leaf it stands on is a plate below: only its seat stud touches it
            if abs(o['hi'][1] - (ht - 1) * PLATE) < 0.5 and o['part'] == '2417':
                seat_lo = (sx * STUD, (ht - 1) * PLATE, sz * STUD)
                seat_hi = (sx * STUD + STUD, ht * PLATE, sz * STUD + STUD)
                if all(min(seat_hi[i], o['hi'][i]) - max(seat_lo[i], o['lo'][i]) > 1.0 for i in range(3)):
                    continue
                continue
            return False
    return True


def conifer(m: Model, x: int, y: int, z: int, seed: int = 1, snow: bool = False) -> dict:
    """A fir: flared roots and a bark trunk, then tiers of drooping branches up a reddish brown stem: each tier
    two leaves back to back on the stem's stud (6 x 5 leaves low, 4 x 3 higher, one 4 x 3 at the top), turned a
    quarter or a half from the tier below, a round brick of stem showing between tiers, all dark green with a
    little green: a ragged, narrowing silhouette of layered fronds. snow whitens the upper leaf of every second
    tier. An 8 x 8 footprint at (x, z) on the surface at y.
    (Dropped after the lead's looks: tiers of slopes round a core, which read as a pagoda; a stack of inverted
    dishes, read as a cake even with leaves between.)"""
    rng = random.Random(seed)
    cx, cz = x + 3, z + 3
    roots(m, cx, y, cz, rng)
    bark_trunk(m, cx, y, cz, 2, rng)
    h = y + 6
    mid = (cx + 1, cz + 1)                    # the corner the trunk's four cells share: the stem's axis
    # the stem stands on a jumper plate's middle stud over the trunk's four
    m.add('87580', REDDISH_BROWN, cx, h, cz, note='fir collar')
    h += 1
    # eight layers, each turned 45 degrees (now and then 90) from the last on its single stud, narrowing
    # unevenly: the classic leaf-built fir (the lead's look at w8)
    tiers = [('2417', 2), ('2417', 2), ('2417', 1), ('2417', 2), ('2423', 2), ('2417', 1), ('2423', 2),
             ('2423', 1)]
    turn = rng.randrange(8)
    for n, (leaf, k) in enumerate(tiers):
        # a round brick of stem, a plate less now and then, so the tiers' gaps differ
        if n == 0 or rng.random() < 0.6:
            m.on_stud('3062b', REDDISH_BROWN, mid[0] - 0.5, h, mid[1] - 0.5, note='fir stem')
            h += 3
        else:
            for _ in range(2):
                m.on_stud('6141', REDDISH_BROWN, mid[0] - 0.5, h, mid[1] - 0.5, note='fir stem')
                h += 1
        turn = (turn + rng.choice((1, 1, 1, 2))) % 8   # eighths of a turn
        for j in range(k):
            c = WHITE if snow and j == 1 and n % 2 else rng.choice((DARK_GREEN, DARK_GREEN, DARK_GREEN, GREEN))
            m.on_stud(leaf, c if made_in(leaf, c) else DARK_GREEN, mid[0] - 0.5, h, mid[1] - 0.5,
                      45 * ((turn + 4 * j) % 8), note=f'fir branch {n}')
            h += 1
    m.add('4589', DARK_GREEN if made_in('4589', DARK_GREEN) else GREEN, mid[0] - 0.5, h, mid[1] - 0.5,
          note='fir tip')
    return {'top': h + 3}


# A branching tree's sizes. trunk: bark layers; forks: the limbs out of each fork, (direction, tilt degrees, log
# bricks); a fork's limbs leave its ledge on the sides named (0 +z, 1 +x, 2 -z, 3 -x); between forks the trunk
# climbs on in 2 x 2 round bricks; leader: the trunk's round bricks over the top fork; cluster and top: a limb's
# and the leader's leaves, as (radii of the tiers over the hub leaf, leaves a tier).
BRANCHING = {
    # an apple tree pruned to an open centre: four scaffold limbs on two forks, no leader
    'orchard': dict(trunk=2, between=1, forks=[[(0, 38, 1), (2, 30, 1)], [(1, 44, 1), (3, 34, 2)]],
                    cluster='full', tufts=2),
    # the orchard tree's limbs nearer upright (16-24 degrees): a crown about half as wide and higher, for a tree
    # that must stand within a base's edge (Pippin's front tree, 44-degree limbs, reached 11 studs out)
    'upright': dict(trunk=2, between=1, forks=[[(0, 20, 1), (2, 16, 1)], [(1, 24, 1), (3, 18, 2)]],
                    cluster='full', tufts=2),
    # five limbs on three forks, the last nearly upright and longest, over the others
    'big': dict(trunk=4, between=2, forks=[[(0, 36, 2), (2, 44, 3)], [(1, 40, 3), (3, 30, 2)], [(0, 12, 4)]],
                cluster='full', tufts=2),
    # a young tree: short limbs, two leaves on each (four ways, so a tree against a wall keeps two or three)
    'young': dict(trunk=1, between=1, forks=[[(0, 22, 1), (2, 26, 1)], [(1, 20, 1), (3, 24, 1)]],
                  cluster='hub', tufts=1, roots=False, fruit=False),
    # ideas4, 21325's apple tree: a trunk a layer taller, four limbs on two forks (their ledges sprouting), each
    # crown clouded with 1 x 1 leaves on every free leaf stud and apples hung out through it
    'apple': dict(trunk=4, between=2, forks=[[(0, 30, 1), (2, 36, 2)], [(1, 34, 2), (3, 28, 1)]],
                  cluster='full', tufts=4, fruit_out=3, ledge_tufts=True, round_trunk=True, fill_studs=True),
    # the young tree clouded the same way, where a full crown has no room
    'young_dense': dict(trunk=1, between=1, forks=[[(0, 22, 1), (2, 26, 1)], [(1, 20, 1), (3, 24, 1)]],
                        cluster='hub', tufts=4, roots=False, fruit_out=1, ledge_tufts=True, fill_studs=True),
    # the same at orchard size, for a second tree in a row of them
    'apple_small': dict(trunk=2, between=1, forks=[[(0, 22, 1), (2, 26, 1)], [(1, 24, 1), (3, 20, 1)]],
                        cluster='full', tufts=4, fruit_out=2, ledge_tufts=True, round_trunk=True,
                        fill_studs=True),
}
FRUIT = {'apple': ('6141', ((RED, 3), (DARK_RED, 1))), 'blossom': ('33291', ((WHITE, 2), (BRIGHT_PINK, 3))),
         None: None}


def branching_tree(m: Model, x: int, y: int, z: int, size: str = 'orchard', fruit: str | None = 'apple',
                   seed: int = 1, leaves=None, away=(), clear: list = ()) -> dict:
    """A tree whose trunk forks into limbs, as 21318 Tree House builds its crown on hinged arms: flared roots and
    a bark-dressed 2 x 2 trunk (x, z its corner cell) on the surface at y; at each fork a 2 x 4 plate across the
    trunk carries tilting hinges (3937/3938, the roof's hinge) on its ends, and on each hinge a limb of log
    bricks (30136) leans out at its own angle (24-44 degrees off upright) in its own direction; each limb ends in
    a cluster of 6 x 5 and 4 x 3 leaves stepped up round a hub on twigs of round plates, at the limb's lean, so
    the clusters face every way at different heights with the limbs showing between them; the trunk climbs on
    between forks in round bricks to a leader's level crown; fruit (red round plates) or blossom tucked on the
    lower leaves' studs, under the leaves above. size: 'orchard' (4 limbs, about 12 studs across, 26 plates
    tall), 'big' (5 limbs on three forks, about 18 across, 45 tall) or 'young' (3 short limbs). away: sides
    (0 +z, 1 +x, 2 -z, 3 -x) no limb grows toward (a wall stands there). Each limb's lean is its own, or the
    nearest that keeps its parts, as oriented boxes, off the limbs already laid and off clear (oriented boxes of
    what stands near: a house, another tree). Returns {'top', 'limbs', 'leaves'}."""
    sp = BRANCHING[size]
    rng = random.Random(seed)
    # leaves by tier (the critic: "four greens mixed read as noise"): dark green on the hub leaves (inside and
    # under), green over them, a little bright green on top where the light falls; or one mix given
    tiered = (((DARK_GREEN, 1),), ((GREEN, 3), (DARK_GREEN, 1)), ((GREEN, 2), (BRIGHT_GREEN, 1)))

    def tier_mix(t):
        return mix(*leaves) if leaves else mix(*tiered[min(t, len(tiered) - 1)])
    fr = FRUIT[fruit]
    if sp.get('roots', True):
        roots(m, x, y, z, rng)
    if sp.get('round_trunk'):
        # (ideas4) a round trunk of 2 x 2 round bricks, as the trunk climbs between the forks: the bark-dressed
        # square bricks read to the critic as "square brown bricks stacked in steps"
        for k in range(sp['trunk']):
            m.add('3941', REDDISH_BROWN if k % 3 != 1 else DARK_BROWN, x, y + 3 * k, z, note='trunk')
    else:
        bark_trunk(m, x, y, z, sp['trunk'], rng)
    h = y + 3 * sp['trunk']
    C = ((x + 1) * STUD, 0.0, (z + 1) * STUD)          # the trunk's axis
    tree: list = list(clear)                            # oriented boxes the crown keeps off, and what it lays

    def moved(parts, R=None, pin=None, k=0) -> list:
        """Parts [(part, colour, origin, M, note)] of a +z limb on the lattice, tipped by R about the pin, then
        turned k quarter turns about the trunk's axis."""
        Ry = rot_y(k)
        out = []
        for (part, colour, o, M, note) in parts:
            if R is not None:
                w = apply(R, (o[0] - pin[0], o[1] - pin[1], o[2] - pin[2]))
                o, M = (w[0] + pin[0], w[1] + pin[1], w[2] + pin[2]), mul(R, M)
            w = apply(Ry, (o[0] - C[0], o[1], o[2] - C[2]))
            out.append((part, colour, (w[0] + C[0], w[1], w[2] + C[2]), mul(Ry, M), note))
        return out

    # what the trunk lays after each fork (its round bricks, the next forks' ledges, the sawn top), as oriented
    # boxes by the fork before them: a limb's crown keeps off them too, laid later or not
    ahead = []
    hh = h
    for f, fork in enumerate(sp['forks']):
        if f:
            lo, _hi = box_of('3941', FACE['up'], (0, 0, 0))
            for _ in range(sp['between']):
                ahead.append((f, _obb_of('3941', FACE['up'], (x * STUD - lo[0], hh * PLATE - lo[1],
                                                              z * STUD - lo[2]))))
                hh += 3
            along = fork[0][0] % 2 == 0
            M3795 = rot_y(1 if along else 0)
            lo, _hi = box_of('3795', M3795, (0, 0, 0))
            o = ((x if along else x - 2) * STUD - lo[0], hh * PLATE - lo[1], (z - 2 if along else z) * STUD - lo[2])
            ahead.append((f, _obb_of('3795', M3795, o)))
        hh += 1
    lo, _hi = box_of('3068b', FACE['up'], (0, 0, 0))
    ahead.append((len(sp['forks']), _obb_of('3068b', FACE['up'],
                                            (x * STUD - lo[0], hh * PLATE - lo[1], z * STUD - lo[2]))))
    fork_now = [0]

    def clashes(parts) -> int:
        # a leaf's moulding droops a little past its lattice body: keep 1 LDU clear, not just touching
        later = [ob for (f, ob) in ahead if f > fork_now[0]]
        return sum(1 for (p, _c, o, M, _n) in parts if _hits_any(_obb_of(p, M, o), tree + later, tol=-1.0))

    def lay(parts) -> int:
        for (p, c, o, M, note) in parts:
            m.add_at(p, c, o, M, note=note, check=False)
            tree.append(_obb_of(p, M, o))
        return sum(1 for (p, *_r) in parts if p in ('2417', '2423'))

    def leaf_colour(t):
        c = tier_mix(t)(rng)
        return c if made_in('2423', c) else GREEN

    def fits(local: Model, part, origin, M, skip=()):
        ob = _obb_of(part, M, origin)
        return not _hits_any(ob, [_obb_of(p['part'], p['M'], p['origin'])
                                  for i, p in enumerate(local.parts) if i not in skip], tol=0.5)

    def seat(local: Model, host: int, part, colour, dx, dz, deg, note):
        """part on the host's top stud at (dx, dz) in the host's own frame, turned deg more; None if it would
        meet what is laid."""
        h = local.parts[host]
        w = apply(h['M'], (dx, 0, dz))
        o = (h['origin'][0] + w[0], h['origin'][1] + PLATE, h['origin'][2] + w[2])
        M = mul(h['M'], yaw(deg))
        if not fits(local, part, o, M, skip=(host,)):
            return None
        return local.add_at(part, colour, o, M, note=note, check=False)

    def cluster(local: Model, hx: int, hy: int, hz: int, spec, turn0: int, tag: str):
        """A crown of small leaves at the limb's end, as 21325's apple tree: many 4 x 3 leaves and three-leaf
        plates, not big fans (the lead's look: "the 8-point fan clusters read as plastic stars"). On a 4 x 4
        hub centred on the limb, a 4 x 3 leaf on each corner stud points out from its corner (corners 60 LDU
        apart, so no leaf covers another's twig), the four climbing a plate apart on twigs of round plates (a
        spiral) and turned up to 15 degrees off square; over them a centre twig of round bricks carries a leaf
        pointing out along the limb. Lime three-leaf plates on each leaf's two tip studs: densest at the outer
        crown. Apples on the hub's inner studs, under the leaves. Dark green low, green over, lime at the tips.
        spec: 'full', 'half' (the two outward corners) or 'hub' (one leaf)."""
        top = hy + 1
        if spec == 'hub':
            # the smallest: a 2 x 2 hub, a leaf on a stud pointing out and a second on that leaf's own middle stud,
            # turned half a right angle (a 4 x 3 on one stud covers the hub's others: no twig rises beside it)
            local.add('3022', REDDISH_BROWN, hx, hy, hz, note=f'{tag} hub')
            a = local.on_stud('2423', leaf_colour(0), hx, top, hz + 1, -12 + rng.uniform(-10, 10),
                              note=f'{tag} leaves', check=False)
            b = seat(local, a, '2423', leaf_colour(1), 0, 0, 50 if rng.random() < 0.5 else -50, f'{tag} leaves')
            corners = []
            laid = [a] + ([b] if b is not None else [])
        else:
            # (fill_studs: in the leaves' dark green, its open studs carrying five-petal plates, so its edge reads as
            # the crown's underside: the brown hub read to the critic as "flat brown plates with almost no leaves")
            local.add('3031', DARK_GREEN if sp.get('fill_studs') else REDDISH_BROWN, hx - 1, hy, hz - 1,
                      note=f'{tag} hub')
            # bottom to top, fanned forward along the limb (0 is out along it): the inner corners 35 degrees off
            # it, the outer 12, so the crown is no wider than a limb's reach (leaves turned square across it met
            # the other fork's limbs) and none points back toward the trunk, where the forks above climb
            corners = [((0, 0), -35), ((3, 0), 35), ((0, 3), -12), ((3, 3), 12)]
            if spec == 'half':
                corners = corners[2:]
            laid = []
        if spec == 'full':
            # the centre twig, two round bricks over the corners' leaves and their tips, and its leaf outward
            for q in range(2):
                local.add('3062b', REDDISH_BROWN, hx, top + 3 * q, hz + 1, note=f'{tag} twig', check=False)
            laid.append(local.on_stud('2423', leaf_colour(1), hx, top + 6, hz + 1, rng.uniform(-15, 15),
                                      note=f'{tag} leaves', check=False))
        for lvl, ((i, j), deg) in enumerate(corners):
            cx, cz = hx - 1 + i, hz - 1 + j
            _x, y6, *_ = body('6141')
            twigs = [(cx * STUD + STUD / 2, (top + q) * PLATE - y6, cz * STUD + STUD / 2) for q in range(lvl)]
            if not all(fits(local, '6141', o6, yaw(0)) for o6 in twigs):
                continue                         # a lower leaf lies over this corner: no twig through it
            for o6 in twigs:
                local.add_at('6141', REDDISH_BROWN, o6, yaw(0), note=f'{tag} twig', check=False)
            x0b, y0b, *_ = body('2423')
            o = (cx * STUD + STUD / 2, (top + lvl) * PLATE - y0b, cz * STUD + STUD / 2)
            twig = len(local.parts) - 1 if lvl else -1
            for d in (deg + rng.uniform(-10, 10), deg):
                if fits(local, '2423', o, yaw(d), skip=(twig,)):
                    laid.append(local.add_at('2423', leaf_colour(0 if lvl < 2 else 1), o, yaw(d),
                                             note=f'{tag} leaves', check=False))
                    break
        # tips: a three-leaf plate on each leaf's tip stud and on an outer one, turned out (its leaves reach 18 LDU
        # past its cell, toward its own +x +z: the side one turned half round). A 4 x 3's studs, from its file:
        # (0, 0), (+-20, 20), (+-20, 40), (0, 60) (round 3's first guess, (+-20, 60), left every tuft in the air)
        # (ideas4, 21325's crown: a cloud of 1 x 1 leaf plates, three-leaf and five-petal, lime and bright green,
        # on every twig end: tufts 4 puts one on each of a leaf's free studs, so the crown reads solid)
        spots = ((0, 60, 0), (-20, 40, 180), (20, 40, 90), (20, 20, 270))
        for li in laid:
            for (dx, dz, deg) in spots[:sp.get('tufts', 2)]:
                if sp.get('tufts', 2) > 2:
                    part, c = (('24866', BRIGHT_GREEN) if rng.random() < 0.35 else
                               ('32607', LIME if rng.random() < 0.6 else GREEN))
                else:
                    part, c = '32607', (LIME if rng.random() < 0.7 else GREEN)
                seat(local, li, part, c if made_in(part, c) else GREEN, dx, dz, deg, f'{tag} tuft')
        # apples hung out among the leaves (21325's apples sit through the crown, not hidden on the hub): a red
        # round plate on a leaf's last free stud
        if fr and sp.get('fruit_out', 0):
            n_out = 0
            for li in laid:
                if n_out >= sp['fruit_out']:
                    break
                for (dx, dz) in ((-20, 20), (20, 20), (0, 0)):
                    col = mix(*fr[1])(rng)
                    if seat(local, li, fr[0], col if made_in(fr[0], col) else RED, dx, dz, 0,
                            f'{tag} fruit') is not None:
                        n_out += 1
                        break
        if sp.get('fill_studs'):
            # every stud still bare on a leaf carries a small leaf: a five-petal plate (within its own stud), else
            # a round plate in green (ideas4: the bare studs of the 4 x 3s read to the fresh critic as "a flat disc
            # of green plates", where 21325's crown is all 1 x 1 leaves)
            for li in laid:
                for (dx, dz) in ((0, 0), (20, 20), (-20, 20), (20, 40), (-20, 40), (0, 60)):
                    c = LIME if rng.random() < 0.45 else BRIGHT_GREEN
                    if seat(local, li, '24866', c if made_in('24866', c) else GREEN, dx, dz,
                            rng.choice((0, 90, 180, 270)), f'{tag} tuft') is None:
                        seat(local, li, '6141', GREEN, dx, dz, 0, f'{tag} tuft')
        # the apples on the hub's inner studs, under the leaves
        if fr and sp.get('fruit', True) and spec != 'hub':
            spots = [(1, 1), (2, 1), (2, 2), (1, 2)]
            rng.shuffle(spots)
            n = 0
            for (i, j) in spots:
                if n >= 2:
                    break
                col = mix(*fr[1])(rng)
                col = col if made_in(fr[0], col) else RED
                x0b, y0b, *_ = body(fr[0])
                o = ((hx - 1 + i) * STUD + STUD / 2, top * PLATE - y0b, (hz - 1 + j) * STUD + STUD / 2)
                if fits(local, fr[0], o, yaw(0)):
                    local.add_at(fr[0], col, o, yaw(0), note=f'{tag} fruit', check=False)
                    n += 1
        if spec != 'hub':
            # the hub's open studs: dark green round tiles, so the hub never shows as a bare brown platform of
            # studs (v29's orchard tree, seen from the hero). (Three-leaf plates there reached under the corner
            # leaves: the audit found one 1.2 LDU into a leaf.)
            # (ideas4, fill_studs: five-petal plates in the crown's greens instead, within their own studs; the
            # dark green tiles read to the fresh critic as "a flat disc of green plates")
            cover = '24866' if sp.get('fill_studs') else '98138'
            _x, y98, *_ = body(cover)
            for i in range(4):
                for j in range(4):
                    o = ((hx - 1 + i) * STUD + STUD / 2, top * PLATE - y98, (hz - 1 + j) * STUD + STUD / 2)
                    d = rng.choice((0, 90, 180, 270)) if cover == '24866' else 0
                    c = (rng.choice((LIME, BRIGHT_GREEN, BRIGHT_GREEN, GREEN)) if cover == '24866' else DARK_GREEN)
                    if fits(local, cover, o, yaw(d)):
                        local.add_at(cover, c if made_in(cover, c) else GREEN, o, yaw(d), note=f'{tag} hub leaf',
                                     check=False)

    def items(local: Model) -> list:
        return [(p['part'], p['colour'], p['origin'], p['M'], p['note']) for p in local.parts]

    limbs = leaves_laid = 0
    for f, fork in enumerate(sp['forks']):
        fork_now[0] = f
        if f:
            # the trunk climbs on to the next fork in round bricks
            for _ in range(sp['between']):
                m.add('3941', REDDISH_BROWN, x, h, z, note='trunk')
                tree.append(_obb_of('3941', FACE['up'], m.parts[-1]['origin']))
                h += 3
        # the fork's ledge: a 2 x 6 across the trunk toward the sides its limbs leave by, the hinges on its end
        # rows a stud clear of the trunk climbing on between them (a tipped hinge's foot swings in 2 LDU)
        along_z = fork[0][0] % 2 == 0
        # (ideas4 tried it in the leaves' dark green: the critic read "flat green plates with leaves stuck on top",
        # tables instead of shelves; the apple sizes sprout five-petal plates on its open studs instead)
        m.add('3795', REDDISH_BROWN, x if along_z else x - 2, h, z - 2 if along_z else z, 1 if along_z else 0,
              note='fork')
        tree.append(_obb_of('3795', m.parts[-1]['M'], m.parts[-1]['origin']))
        h += 1
        for (k, tilt, logs) in fork:
            if k in away:
                continue
            # the +z limb: its hinge on the ledge's +z end row, then turned k quarter turns about the axis
            base = Model('hinge')
            base.add('3937', REDDISH_BROWN, x, h, z + 3, 0, note='limb hinge')
            pin = (0.0, h * PLATE + 14, (z + 3) * STUD + 10)
            hy = h + 3 + 3 * logs
            # the limb's own lean, or the nearest that keeps its parts off what is laid; failing every lean, a
            # smaller cluster (its first tier, then the hub leaf alone); failing that, the limb is left off
            best = None
            specs = ('full', 'half', 'hub')
            for spec in specs[specs.index(sp['cluster']):]:
                local = Model('limb')
                local.add('3938', REDDISH_BROWN, x, h + 1, z + 3, 0, note='limb hinge')
                for j in range(logs):
                    local.add('30136', REDDISH_BROWN, x, h + 3 + 3 * j, z + 3, 0, note='limb')
                cluster(local, x, hy, z + 3, spec, 0, f'limb {f}{k}')
                for d in (0, 6, -6, 12, -12, 18, -18, 24, -24, 30):
                    cand = moved(items(local), _rx(math.radians(max(8, min(55, tilt + d)))), pin, k)
                    n = clashes(cand)
                    if best is None or n < best[0]:
                        best = (n, cand, local.problems)
                    if n == 0:
                        break
                if best[0] == 0:
                    break
            if best[0]:
                m.problems.append(f'branching_tree: limb {f}{k} left off: it meets {best[0]} laid parts at '
                                  f'every lean')
                continue
            m.problems.extend(best[2])
            lay(moved(items(base), k=k))
            leaves_laid += lay(best[1])
            limbs += 1
        if sp.get('ledge_tufts'):
            # the fork's ledge (a flat 2 x 6 across the trunk: the critic's "a flat ledge halfway up") sprouts
            # leaves on its open studs, as 21325's limbs burst into small leaves where they part
            cells = ({(x + i, z + j) for i in (0, 1) for j in range(-2, 4)} if along_z else
                     {(x + i, z + j) for i in range(-2, 4) for j in (0, 1)})
            cells -= {(x + i, z + j) for i in (0, 1) for j in (0, 1)}
            later = [ob for (ff, ob) in ahead if ff > f]
            for (cx, cz) in sorted(cells):
                # five-petal plates, within their own stud (a three-leaf plate's leaves reach 18 LDU, into the
                # trunk or a limb's hinge beside it: none fitted)
                c = LIME if rng.random() < 0.5 else BRIGHT_GREEN
                deg = rng.choice((0, 90, 180, 270))
                _x, y0, *_ = body('24866')
                o = (cx * STUD + STUD / 2, h * PLATE - y0, cz * STUD + STUD / 2)
                if not _hits_any(_obb_of('24866', yaw(deg), o), tree + later, tol=0.5):
                    m.add_at('24866', c if made_in('24866', c) else GREEN, o, yaw(deg), note='fork sprout',
                             check=False)
                    tree.append(_obb_of('24866', yaw(deg), o))
    # the open centre: the top fork's middle capped smooth, the trunk's sawn top
    m.add('3068b', REDDISH_BROWN, x, h, z, note='trunk top')
    top = max(p['hi'][1] for p in m.parts) / PLATE
    return {'top': math.ceil(top), 'limbs': limbs, 'leaves': leaves_laid}


def _leaf_studs_any(m: Model, idx: int) -> list:
    """The cells of a leaf's top studs (6 x 5 or 4 x 3), on the lattice."""
    leaf = m.parts[idx]
    # a 4 x 3's studs from its LDraw file (z turned to this frame): (0, 0), (+-20, 20), (+-20, 40), (0, 60)
    studs = LEAF_STUDS if leaf['part'] == '2417' else [(0, 0), (20, 20), (-20, 20), (20, 40), (-20, 40), (0, 60)]
    ox, _, oz = leaf['origin']
    out = []
    for (dx, dz) in studs:
        wx, _, wz = apply(leaf['M'], (dx, 0, dz))
        sx, sz = (ox + wx - 10) / STUD, (oz + wz - 10) / STUD
        if abs(sx - round(sx)) < 0.01 and abs(sz - round(sz)) < 0.01:
            out.append((round(sx), round(sz)))
    return out


# ---------------------------------------------------------------------------------------------------------------
# Rockwork: nested layers, each ringed with slopes running down and out over the layer below, in two greys and
# a tan, steeper where the layers stack straight up (a cliff), mossed on top.

ROCK = ((DBG, 6), (LBG, 3), (DARK_TAN, 1))


def _blob(w: int, d: int, layers: int, rng: random.Random, back_high: bool = True, cliff: str = '') -> dict:
    """A heightmap (cell -> layers) over w x d: a lumpy mound, higher toward the back, its slopes steep on the
    `cliff` side ('-z', '+z', '-x', '+x' or '')."""
    bumps = [(rng.uniform(0, w), rng.uniform(0, d), rng.uniform(1.5, 3.5), rng.uniform(0.6, 1.0))
             for _ in range(4)]
    H = {}
    for i in range(w):
        for k in range(d):
            v = 0.0
            for (bx, bz, r, a) in bumps:
                v = max(v, a * math.exp(-((i + 0.5 - bx) ** 2 + (k + 0.5 - bz) ** 2) / (2 * r * r)))
            edge = min(i + 0.5, w - i - 0.5, k + 0.5, d - k - 0.5)
            ramp = min(1.0, edge / 2.2)
            if cliff == '-z':
                ramp = min(1.0, min(i + 0.5, w - i - 0.5, d - k - 0.5) / 2.2) * (1.0 if k > 0 else 0.0)
            if back_high:
                v *= 0.55 + 0.45 * (k / max(1, d - 1))
            H[(i, k)] = int(round(layers * v * ramp + rng.uniform(-0.35, 0.35)))
    return H


def rockwork(m: Model, x: int, y: int, z: int, w: int, d: int, layers: int = 4, seed: int = 1,
             cliff: str = '', colours=ROCK, moss=((SAND_GREEN, 2), (OLIVE_GREEN, 2), (DARK_GREEN, 1)),
             heights: dict | None = None, bare: set = frozenset()) -> dict:
    """A rock outcrop on the surface at y over w x d studs at (x, z): each layer a brick tall, its edge ringed with
    33- and 45-degree slopes (1 and 2 wide), double-convex corners and cheese slopes, all running down and out
    over the layer below, its middle filled with bricks; the top layer's open studs mossed with plates and
    tiles. Returns {'H': heights in layers by cell, 'top': {cell: plates}}."""
    rng = random.Random(seed)
    local = heights or _blob(w, d, layers, rng, cliff=cliff)
    H = {(x + i, z + k): h for (i, k), h in local.items() if h > 0}
    cm = mix(*colours)

    def col(part):
        for _ in range(4):
            c = cm(rng)
            if made_in(part, c):
                return c
        return DBG

    dirs = [((0, -1), 2), ((0, 1), 0), ((-1, 0), 3), ((1, 0), 1)]
    studded = set(H)            # cells whose surface below the layer has a stud: the ground, all of it
    shows = {}                  # cell -> plates: where the top shows studs at the end
    for L in range(max(H.values(), default=0)):
        R = {c for c, h in H.items() if h > L}
        yy = y + 3 * L
        inner = {c for c in R if all((c[0] + a, c[1] + b) in R for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
        edge = R - inner
        taken, new_studs = set(), set()

        def free_above(c):      # nothing of the next layer stands on this cell
            return H.get(c, 0) <= L + 1

        # a bare cell (water will lie on it) must end in studs: never a slope's face at its top layer
        must_stud = {c for c in bare if H.get(c, 0) == L + 1}

        # slopes: the low end on an edge cell, the high end (its stud) on the inner cell behind it
        cells = sorted(edge - must_stud)
        rng.shuffle(cells)
        for (ex, ez) in cells:
            if (ex, ez) in taken:
                continue
            options = []
            for (ddx, ddz), rot in dirs:
                hi = (ex - ddx, ez - ddz)
                if (ex + ddx, ez + ddz) not in R and hi in inner and hi not in taken and hi in studded:
                    options.append(((ddx, ddz), rot, hi))
            if not options:
                continue
            (ddx, ddz), rot, hi = rng.choice(options)
            side = (1, 0) if ddx == 0 else (0, 1)
            pair, pair_hi = (ex + side[0], ez + side[1]), (hi[0] + side[0], hi[1] + side[1])
            wide = (pair in edge and pair not in taken and pair not in must_stud and pair_hi in inner
                    and pair_hi not in taken and pair_hi in studded and (pair[0] + ddx, pair[1] + ddz) not in R
                    and rng.random() < 0.6)
            hi2 = (hi[0] - ddx, hi[1] - ddz)
            hi2b = (pair_hi[0] - ddx, pair_hi[1] - ddz)
            # a 3-long 33-degree slope when its sloped middle has nothing above it and its high end is seated
            long_ok = (free_above(hi) and hi not in must_stud and pair_hi not in must_stud
                       and hi2 in inner and hi2 not in taken and hi2 in studded
                       and (not wide or (free_above(pair_hi) and hi2b in inner and hi2b not in taken
                                         and hi2b in studded)))
            if wide:
                part = '3298' if long_ok and rng.random() < 0.5 else '3039'
            else:
                part = '4286' if long_ok and rng.random() < 0.45 else '3040b'
            used = [(ex, ez), hi] + ([pair, pair_hi] if wide else [])
            stud_cells = [pair_hi, hi] if wide else [hi]
            if part in ('4286', '3298'):
                used += [hi2] + ([hi2b] if wide else [])
                stud_cells = [hi2] + ([hi2b] if wide else [])
            m.add(part, col(part), min(c[0] for c in used), yy, min(c[1] for c in used), rot, note=f'rock {L}')
            taken |= set(used)
            new_studs |= set(stud_cells)
        # the rest of the edge: a double-convex corner where a 2 x 2 fits with nothing above its slope, else a
        # cheese slope on a plate (seated cells only), else left open (the slope below shows)
        for (ex, ez) in sorted(edge - taken):
            if (ex, ez) in taken:
                continue
            placed = False
            for (ddx, ddz, rot) in ((-1, -1, 2), (1, -1, 1), (1, 1, 0), (-1, 1, 3)):
                hi = (ex - ddx, ez - ddz)
                quad = {(ex, ez), hi, (ex - ddx, ez), (ex, ez - ddz)}
                if ((ex + ddx, ez) not in R and (ex, ez + ddz) not in R and hi in studded
                        and all(q in R and q not in taken for q in quad)
                        and all(free_above(q) and q not in must_stud for q in quad if q != hi)):
                    m.add('3045', col('3045'), min(q[0] for q in quad), yy, min(q[1] for q in quad), rot,
                          note=f'rock {L} corner')
                    taken |= quad
                    new_studs.add(hi)
                    placed = True
                    break
            if placed or (ex, ez) not in studded:
                continue
            if (ex, ez) in must_stud:
                m.add('3005', col('3005'), ex, yy, ez, note=f'rock {L} block')
                taken.add((ex, ez))
                new_studs.add((ex, ez))
                continue
            for (ddx, ddz), rot in dirs:
                if (ex + ddx, ez + ddz) not in R:
                    c = col('54200')
                    m.add('3024', c if made_in('3024', c) else DBG, ex, yy, ez, note=f'rock {L} seat')
                    m.add('54200', c, ex, yy + 1, ez, rot, note=f'rock {L} cheese')
                    taken.add((ex, ez))
                    break
        # the middle: bricks, biggest first, on seated cells
        rest = {c for c in R - taken if c in studded}
        fill(m, rest, yy, cm, rng, 'brick', note=f'rock {L} core')
        new_studs |= rest
        for c in new_studs:
            if H[c] == L + 1:
                shows[c] = yy + 3
        studded = new_studs
    _moss(m, {c: h for c, h in shows.items() if c not in bare}, rng, moss)
    return {'H': H, 'top': shows}


def _moss(m: Model, shows: dict, rng: random.Random, moss):
    """Cover the studs a rock's top shows: moss plates and tiles in patches, a few grey tiles, a tuft."""
    mm = mix(*moss)
    by_h = defaultdict(set)
    for c, h in shows.items():
        by_h[h].add(c)
    for h, cells in by_h.items():
        cells = set(cells)
        flat = {c for c in cells if all((c[0] + a, c[1] + b) in cells for a in (-1, 0, 1) for b in (-1, 0, 1))}
        while cells:
            c = min(cells)
            r = rng.random()
            # a tuft's leaves reach into the cells round it: only where all round is the same flat top
            if r < 0.15 and c in flat:
                m.on_stud('32607', rng.choice((GREEN, DARK_GREEN, OLIVE_GREEN)), c[0], h, c[1],
                          rng.choice((0, 90, 180)), note='rock tuft')
                cells.discard(c)
                continue
            colour = mm(rng) if r < 0.7 else rng.choice((DBG, LBG))
            kind = 'tile' if rng.random() < 0.6 else 'plate'
            patch = {q for q in cells if abs(q[0] - c[0]) <= 1 and abs(q[1] - c[1]) <= 1}
            fill(m, patch, h, colour, rng, kind, note='rock moss')
            cells -= patch


# ---------------------------------------------------------------------------------------------------------------
# Groups copied from official sets' files: parts in LDraw's own frame relative to the first, placed as one.

F3 = ((1, 0, 0), (0, -1, 0), (0, 0, -1))


def from_ldraw(pos: tuple, mat: tuple) -> tuple:
    """An LDraw position and matrix (9 numbers, row by row) in this library's frame."""
    L = (tuple(mat[0:3]), tuple(mat[3:6]), tuple(mat[6:9]))
    return (pos[0], -pos[1], -pos[2]), mul(mul(F3, L), F3)


def place_group(m: Model, group: list, x: float, y: float, z: float, rot: int = 0, note: str = '') -> list[int]:
    """Lay a group [(part, colour, (x, y, z) LDraw, (9 numbers) LDraw), ...] whose first part is the anchor: the
    anchor's body low corner lands at x, z studs and y plates, the whole group turned rot quarter turns."""
    R = rot_y(rot)
    items = []
    for (part, colour, pos, mat) in group:
        o, M = from_ldraw(pos, mat)
        items.append((part, colour, apply(R, o), mul(R, M)))
    a_part, _, a_o, a_M = items[0]
    lo, _ = box_of(a_part, a_M, a_o)
    shift = (x * STUD - lo[0], y * PLATE - lo[1], z * STUD - lo[2])
    out = []
    for n, (part, colour, o, M) in enumerate(items):
        # the group's own parts sit in each other as their set does (a pane in its frame): check the anchor only
        out.append(m.add_at(part, colour, tuple(o[i] + shift[i] for i in range(3)), M, note=note, check=n == 0))
    return out


# 21325's casement: a 1 x 4 x 3 frame with a latticed pane (Step 50). The set's second pane is the first
# mirrored (its matrix turns the part inside out), which the app's joints do not read as a pane in its frame, so
# the audit finds it held by nothing: the casement stands open on that side. 10243's door in its 1 x 4 x 6 frame.
WINDOW_1x4x3 = [('60594', REDDISH_BROWN, (0, 0, 0), (-1, 0, 0, 0, 1, 0, 0, 0, -1)),
                ('60607', BLACK, (-32, 4, -4), (0, 0, -1, 0, 1, 0, 1, 0, 0))]
DOOR_1x4x6 = [('60596', REDDISH_BROWN, (0, 0, 0), (-1, 0, 0, 0, 1, 0, 0, 0, -1)),
              ('60623', DARK_GREEN, (32, 0, -5), (-1, 0, 0, 0, 1, 0, 0, 0, -1))]


def minifig(m: Model, x: int, y: float, z: int, rot: int = 0, torso=WHITE, legs=DARK_TAN, hair=REDDISH_BROWN,
            note: str = 'figure') -> list[int]:
    """A minifigure standing at rest on two studs (x, x + 1 along x at row z) on the surface at y plates, facing
    +z (turned rot quarter turns). Its parts' places are copied from a standing figure in an OMR file (10020's
    minifig 1): legs, hips, torso, arms turned out 10 degrees, hands, head, hair."""
    skin = YELLOW
    # today's legs (3816c, 3817c) sit 1.25 LDU back of the obsolete ones the file used (their own !HELP line)
    group = [('3816c', legs, (0, -28, 1.25), (1, 0, 0, 0, 1, 0, 0, 0, 1)),
             ('3817c', legs, (0, -28, 1.25), (1, 0, 0, 0, 1, 0, 0, 0, 1)),
             ('3815b', legs, (0, -40, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1)),
             ('973', torso, (0, -72, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1)),
             ('3819', torso, (15.5, -63.99, -0.1), (0.99, 0.17, 0, -0.17, 0.99, 0, 0, 0, 1)),
             ('3818', torso, (-15.5, -63.99, -0.1), (0.99, -0.17, 0, 0.17, 0.99, 0, 0, 0, 1)),
             ('3820', skin, (23.66, -46.13, -10.0), (0.99, 0.12, -0.12, -0.17, 0.7, -0.7, 0, 0.71, 0.71)),
             ('3820', skin, (-23.66, -46.13, -10.0), (0.99, -0.12, 0.12, 0.17, 0.7, -0.7, 0, 0.71, 0.71)),
             ('3626b', skin, (0, -96, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1)),
             ('3901', hair, (0, -96, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1))]
    # placed by the file's own origin (the feet's middle, between the two studs the legs stand on), not by a box:
    # the legs' box reaches 4 LDU under their seat and 1 LDU off centre, which the audit reads as hovering and off
    # its studs
    R = rot_y(rot)
    feet = ((x + 1) * STUD, y * PLATE, z * STUD + STUD / 2) if rot % 2 == 0 else \
        (x * STUD + STUD / 2, y * PLATE, (z + 1) * STUD)
    out = []
    for (part, colour, pos, mat) in group:
        o, M = from_ldraw(pos, mat)
        w = apply(R, o)
        out.append(m.add_at(part, colour, tuple(feet[i] + w[i] for i in range(3)), mul(R, M), note=note,
                            check=False))
    return out


# ---------------------------------------------------------------------------------------------------------------
# Walls

def masonry_courses(m: Model, x: int, y: int, z: int, length: int, courses: int, rng: random.Random,
                    tones=((LBG, 5), (DBG, 2)), moss=((SAND_GREEN, 1),), along: str = 'x', note='masonry'):
    """Courses of embossed-stone bricks (98283 1 x 2, 15533 1 x 4) and plain 1 x 1s in a running bond, two greys,
    with moss strongest on the lowest course and thinning upward (21325's rubble ground floor)."""
    avoid = set()
    for c in range(courses):
        share = max(0.0, 0.45 - 0.2 * c)
        tm = mix(*tones)
        mm = mix(*moss)

        def colour(r, share=share, tm=tm, mm=mm):
            return mm(r) if r.random() < share else tm(r)
        table = {1: '3005', 2: '98283', 4: '15533'}
        avoid = run(m, table, colour, x, y + 3 * c, z, length, along, rng, avoid, note=note)


def timber_wall(m: Model, x: int, y: int, z: int, length: int, units: int = 3, bays: int = 3, seed: int = 1,
                infill=((WHITE, 8), (TAN, 1)), timber=DARK_BROWN, plinth: int = 2, window_bay: int | None = 1,
                rail: bool = True, door_bay: int | None = None) -> dict:
    """A half-timbered wall along x at row z, its face toward +z: a stone plinth `plinth` courses high (embossed
    bricks, moss at the foot), a sill beam, posts of vertical tiles on columns of studs-on-side bricks (32952)
    standing proud of white plaster panels, a mid rail and a head beam of tiles on bricks with side studs, and a
    latticed casement window in one bay. Each unit is 5 plates (a brick and two plates in the panels, one 32952
    in a post). length = bays x (bay width) + bays + 1 studs.
    Returns {'top': plates at the wall's top}."""
    rng = random.Random(seed)
    im = mix(*infill)
    bay = (length - 1) // bays - 1
    posts = [x + i * (bay + 1) for i in range(bays)] + [x + length - 1]
    # a door (10243's, a 1 x 4 x 6 frame) from the wall's foot through the plinth and sill to a lintel plate
    door = None
    if door_bay is not None and bay >= 4 and units >= 2:
        dx = posts[door_bay] + 1 + (bay - 4) // 2
        door = (dx, dx + 4)

    def segs(x0, x1):
        """[x0, x1) less the door's cells, as (start, length) runs."""
        if not door or door[1] <= x0 or door[0] >= x1:
            return [(x0, x1 - x0)]
        return [(a, b - a) for a, b in ((x0, door[0]), (door[1], x1)) if b > a]
    if plinth:
        for (sx, n) in segs(x, x + length):
            masonry_courses(m, sx, y, z, n, plinth, rng)
    ys = y + 3 * plinth
    # sill course: bricks with side studs in the timber colour (hidden behind the beam but its foot)
    for (sx, n) in segs(x, x + length):
        _snot_course(m, sx, ys, z, n, timber if made_in('30414', timber) else REDDISH_BROWN, rng, 'sill')
        _beam(m, sx, ys, z, n, timber, rng, 'sill beam')
    yf = ys + 3
    rail_unit = units // 2 if rail and units >= 3 else None
    win = None
    if window_bay is not None and bay >= 4 and units >= 2 and window_bay != door_bay:
        wx = posts[window_bay] + 1 + (bay - 4) // 2
        win = (wx, wx + 4)
    if door:
        place_group(m, DOOR_1x4x6, door[0], y, z, 0, note='door')
        m.add('3710', timber, door[0], y + 18, z, 0, note='door lintel')
    for u in range(units):
        yu = yf + 5 * u
        for px in posts:
            m.add('32952', WHITE, px, yu, z, 0, note='post column')
        for b in range(bays):
            x0, x1 = posts[b] + 1, posts[b + 1]
            cells = list(range(x0, x1))
            in_win = win and b == window_bay and u < 2
            gap = win if in_win else (door if door and b == door_bay and u < 2 else None)
            if gap:
                left = [c for c in cells if c < gap[0]]
                right = [c for c in cells if c >= gap[1]]
                for seg in (left, right):
                    if seg:
                        _panel_unit(m, seg[0], yu, z, len(seg), im, rng, snot=(u == rail_unit))
                continue
            _panel_unit(m, x0, yu, z, len(cells), im, rng, snot=(u == rail_unit))
            if u == rail_unit:
                _beam(m, x0, yu, z, len(cells), timber, rng, 'rail')
    if win:
        # the window in the bay's first two units (10 plates): a 2 x 4 sill plate standing a stud proud of the
        # wall, the frame (9 plates) on it, a flower box on the sill's front row
        m.add('3020', REDDISH_BROWN, win[0], yf, z, 0, note='window sill')
        place_group(m, WINDOW_1x4x3, win[0], yf + 1, z, 0, note='window')
        _flower_box(m, win[0], yf + 1, z + 1, 4, rng)
    # posts: vertical tiles over the 32952 columns, the full height of the frame
    tall = 5 * units
    for px in posts:
        _vertical_tiles(m, px, yf, z + 1, tall, timber, rng, 'post')
    yh = yf + tall
    _snot_course(m, x, yh, z, length, timber if made_in('30414', timber) else REDDISH_BROWN, rng, 'head')
    _beam(m, x, yh, z, length, timber, rng, 'head beam')
    return {'top': yh + 3, 'posts': posts}


def _snot_course(m, x, y, z, n, colour, rng, note):
    """A course of bricks with side studs toward +z: 1 x 4s, 1 x 2s, 1 x 1s."""
    table = {4: '30414', 2: '11211', 1: '87087'}
    c = colour if all(made_in(p, colour) for p in table.values()) else REDDISH_BROWN
    run(m, table, c, x, y, z, n, 'x', rng, note=note)


def _beam(m, x, y, z, n, colour, rng, note):
    """Horizontal tiles on the side studs of the course at y (bottom plates), row z: a beam standing proud."""
    pieces = split(n, lengths(TILE1, colour), rng)
    at = 0
    for k in pieces:
        m.add_face(TILE1[k], colour, '+z', ((x + at) * STUD, y * PLATE + 4, (z + 1) * STUD), 0, note=note)
        at += k


def _vertical_tiles(m, x, y, zface, plates, colour, rng, note, prefer_long=True):
    """Tiles standing on end on the side studs of a column of 32952s whose bottom is at y; zface the row in front.
    32952's side studs are 10 and 30 LDU over its foot: tiles start at the column's foot."""
    studs = plates * PLATE / STUD
    n = int(studs)
    pieces = split(n, lengths(TILE1, colour), rng, prefer_long=prefer_long)
    at = 0.0
    for k in pieces:
        m.add_face(TILE1[k], colour, '+z', (x * STUD, y * PLATE + at * STUD, zface * STUD), 1, note=note)
        at += k


def _panel_unit(m, x, y, z, n, im, rng, snot=False):
    """One 5-plate unit of plaster panel n studs long: a brick course (with side studs if a rail goes on it) and
    two plates."""
    if snot:
        _snot_course(m, x, y, z, n, WHITE, rng, 'panel rail course')
    else:
        run(m, {1: '3005', 2: '3004', 3: '3622', 4: '3010', 6: '3009'}, im, x, y, z, n, 'x', rng, note='panel')
    run(m, PLATE1, WHITE, x, y + 3, z, n, 'x', rng, note='panel')
    run(m, PLATE1, WHITE, x, y + 4, z, n, 'x', rng, note='panel')


def _flower_box(m, x, y, z, n, rng):
    """A flower box on a sill's front row at y: a dark plate of soil, leaf plates on every second stud and a
    flower on each (10243's box: leaves turned across each other, a second layer of colour)."""
    m.add(PLATE1.get(n, '3710'), DARK_BROWN if made_in(PLATE1.get(n, '3710'), DARK_BROWN) else REDDISH_BROWN,
          x, y, z, note='flower box')
    for i in range(0, n, 2):
        # leaves spread out from the wall (+z) and along the box, a round plate of colour on each: the flower
        m.on_stud('32607', rng.choice((GREEN, BRIGHT_GREEN)), x + i, y + 1, z, 0,
                  note='flower leaves')
        m.on_stud('6141', rng.choice((RED, BRIGHT_PINK, WHITE, YELLOW)), x + i, y + 2, z, 0, note='flower')


def place_model(dst: Model, src: Model, x: float, y: float, z: float, rot: int = 0, check: bool = True):
    """Lay every part of src into dst turned rot quarter turns about the upright, its low corner at x, z studs,
    y plates (a wall built along x facing +z faces +x at rot 1, -z at 2, -x at 3)."""
    R = rot_y(rot)
    moved = [(p, apply(R, p['origin']), mul(R, p['M'])) for p in src.parts]
    los = [box_of(p['part'], M, o)[0] for (p, o, M) in moved]
    lo = tuple(min(v[i] for v in los) for i in range(3))
    shift = (x * STUD - lo[0], y * PLATE - lo[1], z * STUD - lo[2])
    for (p, o, M) in moved:
        # a group's own parts (a door in its frame, a pane in its window) sit in each other as their set lays
        # them: the box check is for everything else
        dst.add_at(p['part'], p['colour'], tuple(o[i] + shift[i] for i in range(3)), M, note=p['note'],
                   check=check and p['note'] not in ('door', 'window'))


def cottage(m: Model, x: int, y: int, z: int, w: int = 11, d: int = 8, roof: str = 'slate', seed: int = 1,
            units: int = 2, pitched: bool = False, door: bool = False, closed: bool = False, boards=None,
            gable: str = 'stepped', ridge_colour=None) -> dict:
    """A cottage w x d on the surface at y: four half-timbered walls on a stone plinth (timber_wall, turned to
    face out on every side; a latticed window and flower box in the front, +z), gables of plaster, and a
    stepped_roof of the style asked over them, ridge along x. pitched: a hinged_roof instead, with closed, boards
    and gable passed to it (techlib2: closed=True, boards=REDDISH_BROWN, gable='snot')."""
    rng = random.Random(seed)
    front = Model('front')
    top = timber_wall(front, 0, 0, 0, w, units=units, bays=2, seed=seed, door_bay=0 if door else None)['top']
    back = Model('back')
    timber_wall(back, 0, 0, 0, w, units=units, bays=2, seed=seed + 1, window_bay=None)
    side_a, side_b = Model('left'), Model('right')
    timber_wall(side_a, 0, 0, 0, d - 2, units=units, bays=1, seed=seed + 2, window_bay=None)
    timber_wall(side_b, 0, 0, 0, d - 2, units=units, bays=1, seed=seed + 3, window_bay=None)
    # place_model puts the low corner of all of a wall's parts: a wall turned to face -z or -x has its face
    # tiles there, 8 LDU proud of its bricks
    proud = 8 / STUD
    place_model(m, front, x, y, z + d - 1, 0)
    place_model(m, back, x, y, z - proud, 2)
    place_model(m, side_a, x - proud, y, z + 1, 3)
    place_model(m, side_b, x + w - 1, y, z + 1, 1)
    del rng
    if pitched:
        # halves tipped on hinges (21325, 21343), dressed as the style's courses
        # thatch overhangs deeper: two studs past the eave walls
        out = hinged_roof(m, x, y + top, z, w, d, roof, seed=seed + 4, gable_colour=WHITE,
                          overhang=2 if roof == 'thatch' else 1, closed=closed, boards=boards, gable=gable,
                          ridge_colour=ridge_colour)
        return {'top': out['top'], 'walls': y + top, 'pitch': out['pitch'], 'step': out.get('step')}
    # an eaved roof (thatch) overhangs two studs on two layers of inverted slopes
    eaved = bool(ROOF_STYLES[roof].get('eave'))
    over = 2 if eaved else 1
    yr = y + top + (3 * over if eaved else 0)
    out = stepped_roof(m, x, yr, z, w, d, roof, seed=seed + 4, gable_colour=WHITE, overhang=over)
    return {'top': out['top'], 'walls': y + top}


# ---------------------------------------------------------------------------------------------------------------
# Water

def _polyline_dist(px, pz, pts):
    best = 1e9
    for (ax, az), (bx, bz) in zip(pts, pts[1:]):
        vx, vz = bx - ax, bz - az
        t = max(0.0, min(1.0, ((px - ax) * vx + (pz - az) * vz) / (vx * vx + vz * vz or 1)))
        best = min(best, math.hypot(px - ax - t * vx, pz - az - t * vz))
    return best


def stream(m: Model, x: int, y: int, z: int, w: int, d: int, path: list, width: float = 1.8, seed: int = 1,
           grass=((GREEN, 4), (DARK_GREEN, 1)), stones: int = 2) -> dict:
    """A stream sunk between its banks, on the surface at y over w x d at (x, z). path: the stream's line in
    cells (local). The bed is plates shaded by depth (dark blue, blue at the edges), the water trans light blue
    and trans clear tiles running with the flow a plate over it, its top three plates below the grass; the banks
    step down to it: a shore of stones (round tiles and plates in greys) and dark tan earth a plate over the
    water, then a face of earth bricks with the grass's edge rolling over it in cheese slopes. Reeds (sea grass)
    stand in the shallows, foam round plates line the shore and break round boulders, lily pads float."""
    rng = random.Random(seed)
    gm = mix(*grass)
    dist = {(x + i, z + k): _polyline_dist(i + 0.5, k + 0.5, path) for i in range(w) for k in range(d)}
    wob = {c: rng.uniform(-0.35, 0.35) for c in dist}
    water = {c for c, v in dist.items() if v + wob[c] < width}
    ground = set(dist) - water
    # the bed
    for c in water:
        v = dist[c] / width
        dist[c] = v
    bands = [(0.55, DARK_BLUE), (9, BLUE)]
    for (upto, colour) in bands:
        cells = {c for c in water if dist[c] <= upto and all(dist[c] > u for (u, _) in bands if u < upto)}
        fill(m, cells, y, colour if made_in('3020', colour) else BLUE, rng, 'plate', note='stream bed')
    # boulders (a double-convex slope over four cells), foam where the water breaks round them, lily pads
    used = set()
    quads = [c for c in water if 0.25 < dist[c] < 0.8
             and all((c[0] + a, c[1] + b) in water for a in (0, 1) for b in (0, 1))]
    rng.shuffle(quads)
    for c in quads:
        if stones <= 0:
            break
        cells = {(c[0] + a, c[1] + b) for a in (0, 1) for b in (0, 1)}
        if cells & used or any(abs(c[0] - u[0]) < 4 and abs(c[1] - u[1]) < 4 for u in used):
            continue
        m.add('3045', rng.choice((DBG, LBG, DBG)), c[0], y + 1, c[1], rng.randrange(4), note='stream boulder')
        used |= cells
        stones -= 1
        for nb in ((c[0] + 2, c[1]), (c[0] - 1, c[1] + 1), (c[0], c[1] + 2), (c[0] + 1, c[1] - 1)):
            if nb in water and nb not in used and rng.random() < 0.75:
                m.on_stud('6141', rng.choice((WHITE, TRANS_CLEAR)), nb[0], y + 1, nb[1], note='foam')
                used.add(nb)
    pads = [c for c in water if dist[c] > 0.6 and c not in used
            and all((c[0] + a, c[1] + b) in water for a in (-1, 0, 1) for b in (-1, 0, 1))
            and not any((c[0] + a, c[1] + b) in used for a in (-1, 0, 1) for b in (-1, 0, 1))]
    rng.shuffle(pads)
    for c in pads[:3]:
        m.on_stud('6141', GREEN, c[0], y + 1, c[1], note='lily pad')
        if rng.random() < 0.6:
            m.on_stud('33291', rng.choice((WHITE, BRIGHT_PINK)), c[0], y + 2, c[1], 0, note='lily flower')
        used.add(c)
    # water plants in the shallows by the shore: three-leaf plants in dark green and olive on round plates, a
    # clump here and there, never two side by side (their leaves reach past the cell). (Grass stems were tried:
    # their curled tips read as fern fronds, or tentacles; a scatter of white foam over open water read as snow.)
    # (a cell in from the shore: the leaves reach 18 LDU past their cell, into the shore's stones and the bank)
    shore_water = [c for c in water if c not in used and dist[c] > 0.45
                   and all((c[0] + a, c[1] + b) in water for a in (-1, 0, 1) for b in (-1, 0, 1))
                   and any((c[0] + a, c[1] + b) in ground for a in (-2, 0, 2) for b in (-2, 0, 2))]
    rng.shuffle(shore_water)
    for c in shore_water[:6]:
        if any((c[0] + a, c[1] + b) in used for a in (-1, 0, 1) for b in (-1, 0, 1)):
            continue
        m.on_stud('6141', DARK_GREEN if made_in('6141', DARK_GREEN) else GREEN, c[0], y + 1, c[1],
                  note='reed seat')
        m.on_stud('32607', rng.choice((DARK_GREEN, OLIVE_GREEN, DARK_GREEN)), c[0], y + 2, c[1],
                  rng.choice((0, 90, 180, 270)), note='reeds')
        used.add(c)
    # the water: tiles along the flow (x), trans light blue over the deep, trans clear over the shallows
    left = water - used
    for k in range(z, z + d):
        row = sorted(c for c in left if c[1] == k)
        i = 0
        while i < len(row):
            j = i
            while j + 1 < len(row) and row[j + 1][0] == row[j][0] + 1:
                j += 1
            seg = row[i:j + 1]
            pieces = split(len(seg), [4, 2, 1], rng, prefer_long=False)
            at = 0
            for p in pieces:
                cc = seg[at]
                colour = TRANS_LIGHT_BLUE if dist[cc] < 0.8 else TRANS_CLEAR
                m.add(TILE1[p], colour, cc[0], y + 1, cc[1], note='water')
                at += p
            i = j + 1
    # the banks, stepped: earth plates under all of them; a shore (the cells by the water) a plate up in dark
    # tan with stones on it; behind it the bank proper, a brick of earth with the grass on top, its edge over
    # the shore rolled down in cheese slopes, three plates over the water
    fill(m, ground, y, DARK_TAN, rng, 'plate', note='bank earth')

    def by(cells_a, cells_b):
        return {c for c in cells_a if any((c[0] + a, c[1] + b) in cells_b
                                          for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    shore = by(ground, water)
    bank = ground - shore
    lip = by(bank, shore)
    # the shore: sand and gravel (tan and dark tan tiles and round tiles) with grey stones, some a plate up
    for c in sorted(shore):
        r = rng.random()
        if r < 0.3:
            m.add('98138', rng.choice((LBG, DBG, LBG)), c[0], y + 1, c[1], note='shore stone')
        elif r < 0.5:
            m.add('3024', DARK_TAN, c[0], y + 1, c[1], note='shore')
            m.add('98138' if rng.random() < 0.5 else '6141', rng.choice((LBG, DBG)), c[0], y + 2, c[1],
                  note='shore stone')
        elif r < 0.75:
            m.add('98138', rng.choice((TAN, DARK_TAN)), c[0], y + 1, c[1], note='shore')
        else:
            m.add('3070b', rng.choice((DARK_TAN, TAN)), c[0], y + 1, c[1], note='shore')
    fill(m, bank, y + 1, DARK_TAN, rng, 'brick', note='bank face')
    for c in sorted(lip):
        for (a, b), rot in (((0, 1), 0), ((0, -1), 2), ((1, 0), 1), ((-1, 0), 3)):
            if (c[0] + a, c[1] + b) in shore:
                m.add('54200', gm(rng), c[0], y + 4, c[1], rot, note='bank edge')
                break
    inner = bank - lip
    plants = [c for c in inner if any(abs(c[0] - e[0]) + abs(c[1] - e[1]) == 1 for e in lip)]
    rng.shuffle(plants)
    flora = set()
    for c in plants[:max(3, len(plants) // 5)]:
        if any((c[0] + a, c[1] + b) in flora | lip for a in (-1, 0, 1) for b in (-1, 0, 1)):
            continue                     # a tuft's leaves or a flower's tabs reach past its cell
        if rng.random() < 0.5:
            m.on_stud('6141', GREEN, c[0], y + 4, c[1], note='tuft seat')
            m.on_stud('32607', rng.choice((GREEN, BRIGHT_GREEN, DARK_GREEN)), c[0], y + 5, c[1],
                      rng.choice((0, 90, 180, 270)), note='grass tuft')
        else:
            m.on_stud('6141', GREEN, c[0], y + 4, c[1], note='flower seat')
            m.on_stud('33291', rng.choice((WHITE, YELLOW if made_in('33291', YELLOW) else WHITE, BRIGHT_PINK)),
                      c[0], y + 5, c[1], 0, note='flower')
        flora.add(c)
    _turf(m, inner - flora, y + 4, rng)
    return {'water': water, 'ground': ground, 'top': y + 5}


def _turf(m: Model, cells: set, y: float, rng: random.Random, main=GREEN, second=DARK_GREEN):
    """Grass as a set's is: one main green in big tiles, a second green in a patch here and there, a few
    plates whose studs read as tufts, and a rare 1 x 1 accent (an olive or lime round tile). (A mosaic of four
    or five greens and tans read as camouflage noise: the lead's look at w8.)"""
    cells = set(cells)
    while cells:
        c = min(cells)
        r = rng.random()
        patch = {q for q in cells if abs(q[0] - c[0]) <= rng.choice((1, 2, 3)) and abs(q[1] - c[1]) <= 1}
        if r < 0.04:
            m.add('98138', rng.choice((OLIVE_GREEN, LIME)), c[0], y, c[1], note='turf accent')
            cells.discard(c)
            continue
        colour = second if r < 0.24 else main
        kind = 'plate' if r < 0.12 or 0.24 <= r < 0.3 else 'tile'
        fill(m, patch, y, colour, rng, kind, note='turf')
        cells -= patch


def waterfall(m: Model, x: int, y: int, z: int, w: int = 12, d: int = 12, height: int = 5, seed: int = 1,
              fall_w: int = 2) -> dict:
    """A cascade off a cliff into a pool: rockwork rising to the back (height layers), a notch fall_w studs wide
    in its face down which the water falls as a sheet of tiles on end (trans light blue and trans clear by
    column, their joints staggered) in front of white, breaking into clear round spray at its foot, its lip a
    clear cheese slope behind a line of white foam; foam of white round plates and clear round bricks across the
    pool at its foot, the pool shaded by depth, a stream feeding it across the cliff's top. A wide, low notch
    (fall_w 6 on height 4) makes the fall wider than it is tall, as the lead asked."""
    rng = random.Random(seed)
    fx = x + w // 2 - fall_w // 2                 # the fall's first column
    cols = list(range(fx, fx + fall_w))
    pool_d = 4

    def Z(k):                                     # k counts back from the front (+z): the pool faces the viewer
        return z + d - 1 - k

    H = {}
    for i in range(w):
        for k in range(pool_d, d):
            side = abs(i - w / 2 + 0.5) > w / 2 - 2.5
            h = height - (1 if side else 0) - (2 if k == pool_d else (1 if k == pool_d + 1 else 0))
            h += 1 if (k > pool_d + 3 and rng.random() < 0.3) else 0
            if fx <= x + i <= fx + fall_w - 1 and k <= pool_d + 1:
                continue                          # the notch
            H[(i, Z(k) - z)] = max(1, min(height + 1, h))
    # the channel on top: the fall's columns behind the notch, one layer lower than the cliff round them
    for k in range(pool_d + 2, d):
        for cx in cols:
            H[(cx - x, Z(k) - z)] = height - 1
    channel = {(cx, Z(k)) for cx in cols for k in range(pool_d + 2, d)}
    rock = rockwork(m, x, y, z, w, d, seed=seed + 7, heights=H, bare=channel,
                    moss=((SAND_GREEN, 2), (DARK_GREEN, 2), (OLIVE_GREEN, 1)))
    # the pool: the front pool_d rows and the notch's foot
    pool = {(x + i, Z(k)) for i in range(w) for k in range(pool_d)}
    notch = {(cx, Z(pool_d + b)) for cx in cols for b in (0, 1)}
    pool |= notch
    pool_core = {c for c in pool if 2 <= c[0] - x <= w - 3}
    rim = pool - pool_core
    centre = (fx + fall_w / 2 - 0.5, Z(pool_d))
    for c in pool_core:
        dd = math.hypot(c[0] - centre[0], (c[1] - centre[1]) * 1.3)
        colour = DARK_BLUE if dd < 2.2 else (BLUE if dd < 3.6 else DARK_AZURE)
        m.add('3024', colour, c[0], y, c[1], note='pool bed')
    _turf(m, rim, y, rng, main=DARK_GREEN, second=GREEN)
    # the falling water on the pool's bed: round clear bricks in front, a sheet of light blue bricks behind, up to
    # the channel's level, the front's lip curling over toward the viewer in a clear cheese slope
    top = y + 3 * (height - 1)
    fall = set()
    front, back = Z(pool_d), Z(pool_d + 1)
    # the sheet: in the notch's back row a column of bricks, its top part 32952s whose side studs (every 20 LDU)
    # hold 1 x 4 tiles on end in front of it, trans light blue and trans clear: one smooth falling sheet. Below
    # it the water breaks into spray (clear round bricks and plates) onto the pool; a clear cheese slope on the
    # column's top is the lip, curling toward the viewer
    # the column behind is white: through the trans tiles it reads as white water, never as a dark grid of studs
    units = (top - (y + 1)) // 5
    foot = top - 5 * units
    for n, cx in enumerate(cols):
        yy = y + 1
        while yy + 3 <= foot:
            m.add('3005', WHITE, cx, yy, back, note='fall back')
            yy += 3
        while yy < foot:
            m.add('3024', WHITE, cx, yy, back, note='fall back')
            yy += 1
        for u in range(units):
            m.add('32952', WHITE, cx, foot + 5 * u, back, 0, note='fall back')
        # the columns' colours and joints differ, so the sheet reads as moving water, not a grid
        _vertical_tiles(m, cx, foot, front, 5 * units, rng.choice((TRANS_LIGHT_BLUE, TRANS_CLEAR, TRANS_CLEAR)),
                        rng, 'fall sheet', prefer_long=rng.random() < 0.5)
        # the spray stops a plate short of the sheet: the tiles on end hang 4 LDU below the side studs' course
        yy = y + 1
        while yy + 3 <= foot - 1:
            m.add('3062b', TRANS_CLEAR, cx, yy, front, note='fall spray')
            yy += 3
        while yy < foot - 1:
            m.add('6141', TRANS_CLEAR if yy < foot - 2 else WHITE, cx, yy, front, note='fall spray')
            yy += 1
        m.add('54200', TRANS_CLEAR, cx, top, back, 0, note='fall lip')
        fall |= {(cx, front), (cx, back)}
    # the channel's water on top, on the cells whose rock ends in studs at its level (an edge cell of the cliff
    # can end in a slope's face, where a tile would rest held by nothing); the row behind the lip white foam
    for k in range(pool_d + 2, d):
        for cx in cols:
            if rock['top'].get((cx, Z(k))) == top:
                if k == pool_d + 2:
                    m.add('98138', WHITE if rng.random() < 0.8 else TRANS_CLEAR, cx, top, Z(k), note='lip foam')
                else:
                    m.add('3070b', TRANS_LIGHT_BLUE if k > pool_d + 3 else TRANS_CLEAR, cx, top, Z(k),
                          note='channel')
    # the pool's water and foam: across the fall's whole width at its foot, white round plates and clear round
    # bricks for spray, thinning out into the pool
    for c in sorted(pool_core - fall):
        near = min(math.hypot(c[0] - cx, c[1] - front) for cx in cols)
        if near < 1.5 and rng.random() < 0.85:
            if rng.random() < 0.3:
                m.add('3062b', TRANS_CLEAR, c[0], y + 1, c[1], note='spray')
            else:
                m.on_stud('6141', rng.choice((WHITE, WHITE, TRANS_CLEAR)), c[0], y + 1, c[1], note='foam')
        elif near < 2.5 and rng.random() < 0.35:
            m.add('98138', WHITE, c[0], y + 1, c[1], note='foam')
        else:
            m.add('3070b', TRANS_LIGHT_BLUE if near < 3.5 else TRANS_CLEAR, c[0], y + 1, c[1], note='pool')
    return {'top': top}


# ---------------------------------------------------------------------------------------------------------------
# Landscaped ground

NB4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
OUT_ROT = {(0, 1): 0, (0, -1): 2, (1, 0): 1, (-1, 0): 3}      # a slope at rot r runs down toward that side


def edge_rings(cells: set, skip: set = frozenset()) -> tuple:
    """A base's outer ring (cells with a side outside it) and the ring inside that, less skip (what stands there)."""
    ring0 = {c for c in cells if any((c[0] + a, c[1] + b) not in cells for a, b in NB4)}
    ring1 = {c for c in cells - ring0 if any((c[0] + a, c[1] + b) in ring0 for a, b in NB4)}
    return ring0 - set(skip), ring1 - set(skip)


def edge_course(m: Model, cells: set, ledge: set, kerb: set, y: int, rng: random.Random,
                turf=OLIVE_GREEN, earth=DARK_TAN) -> dict:
    """A base's edge as 21325 Medieval Blacksmith and 21318 Tree House end their ground (ideas4): no border, the
    ground stepping down a plate at a time, every top flush in tiles. On the earth at y (plates), round the outer
    ring (ledge) in patches of four to nine studs, the grass reaches the very edge (depth 0) or stops a stud short
    over an earth step a plate below it (1); beside each corner always a step, and the corner itself a plate lower
    again, rounded. Where the grass reaches, the ring is built a brick up in earth (a grey stone now and then on a
    face that shows) under flush grass tiles; the kerb (the ring inside the ledge) always is. (ideas4's earlier
    edges, a pebble ring and a dry-stone kerb all round, a stud-deep edge of cheese slopes and scattered round
    tiles, then an outline cut in and out by two studs a brick at a time, read to the fresh critics as "a display
    border", "a framed, striped rectangle, layered like a cake", "a sawtooth of olive-green slopes" and "square
    stair-steps like pixel terrain"; i12: "step down one plate at a time, and finish the edge with tiles".) cells:
    the whole base (for which side is out). Returns {'top': the ground's level in plates, 'depth': {ledge cell:
    0 or 1}}."""
    tc = turf if made_in('3070b', turf) and made_in('3069b', turf) else GREEN
    ec = earth if made_in('3070b', earth) and made_in('3069b', earth) else DARK_TAN

    def outs(c):
        return [(a, b) for (a, b) in NB4 if (c[0] + a, c[1] + b) not in cells]

    def along_of(c):
        # the ring's direction at c: square to its outward side (off the base for the ledge, the ledge for the
        # ring inside; a ledge cell's ledge neighbours lie along it, not outward)
        for (a, b) in NB4:
            n = (c[0] + a, c[1] + b)
            if (n not in cells) if c in ledge else (n in ledge):
                return (1, 0) if b else (0, 1)
        return (1, 0)

    corners = {c for c in ledge if len(outs(c)) >= 2}
    near_corner = {c for c in ledge if any(abs(c[0] - k[0]) + abs(c[1] - k[1]) <= 1 for k in corners)}
    cx = sum(c[0] for c in cells) / len(cells)
    cz = sum(c[1] for c in cells) / len(cells)
    ring = sorted(ledge, key=lambda c: math.atan2(c[1] + 0.5 - cz, c[0] + 0.5 - cx))
    # round the ring in patches of four to nine studs: the ground to the edge (0), or a step a plate down (1);
    # always a step by the corners
    depth, d, left = {}, 1, 0
    for c in ring:
        if c in near_corner:
            depth[c] = 1
            continue
        if left == 0:
            d, left = 1 - d, rng.randint(4, 9)
        left -= 1
        depth[c] = d
    up = {c for c in ledge if depth[c] == 0} | set(kerb)
    step = (ledge - up) - corners

    def lay(cs, yy, table, colour, note):
        # long pieces: each straight stretch of the ring's cells along it, as one run of the table's lengths
        # (1 x 1s and 1 x 2s all round read to the critic as "a thick stack of short tan plates... patchy")
        rows = {}
        for c in cs:
            al = along_of(c)
            rows.setdefault((al, c[1] if al == (1, 0) else c[0]), []).append(c[0] if al == (1, 0) else c[1])
        for (al, k), ks in sorted(rows.items()):
            for seg in _segments(sorted(ks)):
                if al == (1, 0):
                    run(m, table, colour, seg[0], yy, k, len(seg), 'x', rng, note=note)
                else:
                    run(m, table, colour, k, yy, seg[0], len(seg), 'z', rng, note=note)

    # the ground: an earth brick under flush grass tiles, in long runs
    lay(up, y, BRICK1, earth, 'edge bank')
    lay(up, y + 3, TILE1, tc, 'edge grass')
    # the step a plate down: two earth plates under an earth tile; the corner a plate lower again, rounded
    lay(step, y, PLATE1, earth, 'edge step')
    lay(step, y + 1, PLATE1, earth, 'edge step')
    lay(step, y + 2, TILE1, ec, 'edge earth')
    for c in sorted(corners):
        m.add('3024', earth, c[0], y, c[1], note='edge step')
        m.add('98138', ec, c[0], y + 1, c[1], note='edge earth')
    return {'top': y + 3, 'depth': depth}


def landscaped_base(m: Model, x: int, y: int, z: int, w: int, d: int, seed: int = 1,
                    path: list | None = None, terrace: bool = True,
                    turf=((GREEN, 4), (DARK_GREEN, 1)), edge=DARK_BROWN, trim=DARK_TAN,
                    reserve: set = frozenset(), pond: bool = True, pond_at: float = 0.3,
                    planting: float = 1.0) -> dict:
    """A display base on the surface at y over w x d at (x, z), finished as an Ideas set's is, never a plain
    rectangle: two corners cut away in steps; a frame of dark bricks round the outline with a trim of tiles in
    a second colour; a pond at the front edge where the frame drops to the water's level, its bed dark blue under
    trans tiles, a shore of stones and a bank of earth stepping up from it with the grass rolling over in cheese
    slopes; the ground a brick up, tiled in patches of greens with a few mounds a plate higher; a path of tan and
    dark tan tiles with round stepping stones bending across, edged with gravel; a terrace a brick higher at the
    back behind a course of embossed stone; flowers in clumps a plate up on round plates, tufts. reserve: cells
    left as open studs at the ground's top for a building or a tree. Returns {'top': plates of the ground's top,
    'terrace': cells, 'terrace_top': plates, 'cells': the outline's cells}."""
    rng = random.Random(seed)
    tm = mix(*turf)
    cells = {(x + i, z + k) for i in range(w) for k in range(d)}
    # two corners cut in steps (a stud, then two): the outline is never a rectangle
    for (cx0, cz0, sx, sz) in ((x, z, 1, 1), (x + w - 1, z + d - 1, -1, -1)):
        cells -= {(cx0 + sx * i, cz0 + sz * k) for i in range(3) for k in range(3) if i + k <= 2}
    # the earth: two plates woven across each other, so the base is one piece whatever stands on it (the pond,
    # the low frame and the side frame carry nothing that would tie the plates under them to the rest)
    woven(m, cells, y, DARK_TAN, rng, note='base earth')
    y += 1
    yy = y + 1
    ring0 = {c for c in cells if any((c[0] + a, c[1] + b) not in cells for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    # the pond at the front edge, a third of the way along, and the frame lowered round it
    P = set()
    if pond:
        pc = (x + round(w * pond_at), z + d - 0.5)
        P = {c for c in cells if math.hypot(c[0] + 0.5 - pc[0], (c[1] + 0.5 - pc[1]) * 1.3) < 2.6} - set(reserve)
    low = {c for c in ring0 - P if math.hypot(c[0] + 0.5 - pc[0], c[1] + 0.5 - pc[1]) < 4.2} if P else set()
    high = ring0 - P - low
    fill(m, high, yy, edge, rng, 'brick', note='base frame')
    fill(m, high, yy + 3, trim, rng, 'tile', note='base frame top')
    fill(m, low, yy, edge, rng, 'plate', note='base frame low')
    fill(m, low, yy + 1, trim, rng, 'tile', note='base frame top')
    if P:
        # a dark bed (the water reads deep, not as a bright blue plate), trans clear over it in the biggest tiles
        # that fit, trans light blue over the deepest, a lily pad
        deep = {c for c in P if c not in ring0 and all((c[0] + a, c[1] + b) in P for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
        fill(m, P, yy, DARK_BLUE, rng, 'plate', note='pond bed')
        pads = sorted(deep)
        rng.shuffle(pads)
        for c in pads[:1]:
            m.on_stud('6141', GREEN, c[0], yy + 1, c[1], note='lily pad')
        fill(m, deep - set(pads[:1]), yy + 1, TRANS_LIGHT_BLUE, rng, 'tile', note='pond')
        fill(m, P - deep, yy + 1, TRANS_CLEAR, rng, 'tile', note='pond')
    used = set(ring0) | P
    inside = cells - used
    # the shore round the pond: earth a plate up with stones; the bank behind it a brick up
    shore = {c for c in inside if any((c[0] + a, c[1] + b) in P for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    shore -= set(reserve)
    # the shore's earth in plates as long as fit (they tie the pond's ground to the bank), stones on them
    fill(m, shore, yy, DARK_TAN, rng, 'plate', note='shore')
    for c in sorted(shore):
        r = rng.random()
        if r < 0.55:
            m.add('98138', rng.choice((LBG, DBG, LBG)), c[0], yy + 1, c[1], note='shore stone')
        elif r < 0.8:
            m.add('6141', rng.choice((LBG, DBG)), c[0], yy + 1, c[1], note='shore stone')
        else:
            m.add('3070b', rng.choice((DARK_TAN, TAN)), c[0], yy + 1, c[1], note='shore')
    lip = {c for c in inside - shore if any((c[0] + a, c[1] + b) in shore for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    lip -= set(reserve)
    inside -= shore
    used |= shore
    # a terrace at the back: a brick higher behind a wall of embossed stone along its front
    terr = set()
    if terrace and d >= 9:
        tz = z + 4                       # the back is low z: the wall's embossed face looks to +z, the front
        tx0, tx1 = x + 2 + rng.randint(0, 2), x + w - 2 - rng.randint(0, 2)
        terr = {c for c in inside if tx0 <= c[0] < tx1 and c[1] < tz} - set(reserve)
    # the ground: a brick of fill, the terrace a second; the bank's edge over the shore rolled down to it
    fill(m, inside, yy, DARK_TAN, rng, 'brick', note='base fill')
    top = yy + 3
    for c in sorted(lip):
        for (a, b), rot in (((0, 1), 0), ((0, -1), 2), ((1, 0), 1), ((-1, 0), 3)):
            if (c[0] + a, c[1] + b) in shore:
                m.add('54200', tm(rng), c[0], top, c[1], rot, note='bank edge')
                break
    inside -= lip
    used |= lip
    if terr:
        front = {c for c in terr if c[1] == max(q[1] for q in terr)}
        xs = sorted(q[0] for q in front)
        masonry_courses(m, xs[0], top, max(q[1] for q in front), len(xs), 1, rng,
                        tones=((DBG, 3), (LBG, 2)), moss=((SAND_GREEN, 1),), note='terrace wall')
        rest = terr - front
        fill(m, rest, top, DARK_TAN, rng, 'brick', note='terrace fill')
        for c in front:
            m.add('3070b', rng.choice((DBG, LBG)), c[0], top + 3, c[1], note='terrace coping')
    # the path: a wavy band of tan and dark tan tiles with round stepping stones
    path = path or [(w * 0.5, -1), (w * 0.35, d * 0.45), (w * 0.55, d * 0.75)]
    open_cells = inside - terr - set(reserve)
    pcells = {c for c in open_cells if _polyline_dist(c[0] - x + 0.5, c[1] - z + 0.5, path) < 1.1}
    for c in sorted(pcells):
        if c in used:
            continue
        r = rng.random()
        if r < 0.3:
            m.add('98138', rng.choice((TAN, DARK_TAN, LBG)), c[0], top, c[1], note='path stone')
        else:
            m.add('3070b', rng.choice((TAN, TAN, DARK_TAN)), c[0], top, c[1], note='path')
    # gravel at the path's edges, round tiles in greys
    gravel = {c for c in open_cells - pcells
              if any((c[0] + a, c[1] + b) in pcells for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
              and rng.random() < 0.3}
    for c in sorted(gravel):
        m.add('98138', rng.choice((LBG, DBG, DARK_TAN)), c[0], top, c[1], note='gravel')
    grass = open_cells - pcells - gravel
    # turf rolling down to the frame: a cheese slope on a plate at the ground's edge, facing out (a curved
    # slope reaching over the frame would rest on its tiles held by nothing: its pin needs two studs)
    out_dir = {}
    for c in grass:
        for (a, b), rot in (((0, -1), 2), ((0, 1), 0), ((-1, 0), 3), ((1, 0), 1)):
            if (c[0] + a, c[1] + b) in ring0 and (c[0] - a, c[1] - b) in grass:
                corner = sum((c[0] + p, c[1] + q) in ring0 for p, q in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                if corner == 1:
                    out_dir[c] = ((a, b), rot)
    spill = set()
    for c in sorted(out_dir):
        if rng.random() < 0.3 and not any(abs(c[0] - s[0]) + abs(c[1] - s[1]) == 1 for s in spill):
            (a, b), rot = out_dir[c]
            colour = rng.choice((GREEN, DARK_GREEN, GREEN))
            m.add('3024', colour, c[0], top, c[1], note='spill seat')
            m.add('54200', colour, c[0], top + 1, c[1], rot, note='turf spill')
            spill.add(c)
    grass -= spill
    # flowers in clumps, tufts, the rest turf
    flora = set()
    # flowers only where all round is open ground at the same level (a tab reaches over its cell's edge)
    roomy = {c for c in grass if all((c[0] + a, c[1] + b) in open_cells and (c[0] + a, c[1] + b) not in spill
                                     for a in (-1, 0, 1) for b in (-1, 0, 1))}
    for _ in range(max(2, int(len(grass) / 18 * planting))):
        if not roomy - flora:
            break
        c = rng.choice(sorted(roomy - flora))
        colour = rng.choice((WHITE, BRIGHT_PINK, RED, YELLOW if made_in('33291', YELLOW) else WHITE))
        clump = [q for q in ((c[0], c[1]), (c[0] + 1, c[1] + 1), (c[0] + 2, c[1]), (c[0], c[1] + 2))
                 if q in roomy and q not in flora
                 and not any((q[0] + a, q[1] + b) in flora for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
        # each flower stands a plate up on a round green plate: its tabs reach past its cell over the turf
        for q in clump:
            m.on_stud('6141', GREEN, q[0], top, q[1], note='flower stem')
            m.on_stud('33291', colour, q[0], top + 1, q[1], 0, note='flowers')
            flora.add(q)
    for _ in range(max(2, int(len(grass) / 14 * planting))):
        if not grass - flora:
            break
        c = rng.choice(sorted(grass - flora))
        if any((c[0] + a, c[1] + b) in flora | spill | lip | shore for a in (-2, -1, 0, 1, 2)
               for b in (-2, -1, 0, 1, 2)):
            continue
        if any((c[0] + a, c[1] + b) in reserve or (c[0] + a, c[1] + b) not in cells - ring0
               for a in (-1, 0, 1) for b in (-1, 0, 1)):
            continue                     # what stands on the reserve, or the frame, would meet its leaves
        m.on_stud('6141', DARK_GREEN if made_in('6141', DARK_GREEN) else GREEN, c[0], top, c[1], note='tuft stem')
        m.on_stud('32607', rng.choice((GREEN, BRIGHT_GREEN, LIME)), c[0], top + 1, c[1], rng.choice((0, 90, 180, 270)),
                  note='tuft')
        flora.add(c)
    # a few mounds a plate higher: a 2 x 2 plate under tiles, clear of anything that reaches over its cells
    mounds = set()
    for c in sorted(grass - flora):
        quad = {(c[0] + a, c[1] + b) for a in (0, 1) for b in (0, 1)}
        ring = {(q[0] + a, q[1] + b) for q in quad for a in (-1, 0, 1) for b in (-1, 0, 1)}
        if len(mounds) < 12 * planting and quad <= grass - flora - mounds and not ring & (flora | spill) \
                and ring <= cells - ring0 and rng.random() < 0.08:
            m.add('3022', tm(rng), c[0], top, c[1], note='mound')
            fill(m, quad, top + 1, tm, rng, 'tile', note='mound turf')
            mounds |= quad
    _turf(m, grass - flora - mounds, top, rng)
    if terr:
        tt = top + 3
        tcells = terr - {c for c in terr if c[1] == max(q[1] for q in terr)}
        _turf(m, tcells, tt, rng)
    return {'top': top, 'terrace': terr, 'terrace_top': top + 3, 'cells': cells}


# ---------------------------------------------------------------------------------------------------------------
# Props

def barrel(m: Model, x: int, y: int, z: int, colour=DARK_BROWN, band=DBG, tall: bool = False):
    """A banded cask, 2 x 2: round plates in a metal grey for the hoops at its foot and head (and its waist when
    tall), dark round bricks for the staves between, a round tile for the head."""
    m.add('4032a', band, x, y, z, note='barrel hoop')
    m.add('3941', colour, x, y + 1, z, note='barrel staves')
    h = y + 4
    if tall:
        m.add('4032a', band, x, h, z, note='barrel hoop')
        m.add('3941', colour, x, h + 1, z, note='barrel staves')
        h += 4
    m.add('4032a', band, x, h, z, note='barrel hoop')
    m.add('14769', colour if made_in('14769', colour) else REDDISH_BROWN, x, h + 1, z, note='barrel head')


def crate(m: Model, x: int, y: int, z: int, colour=REDDISH_BROWN, lid=DARK_TAN) -> float:
    """A slatted crate 2 x 2 x 2: two courses of 1 x 2 bricks with grilles (their grooves are the slats) side by
    side, a tile lid in a lighter wood, or no lid (lid=None) so a second crate stacks on its studs. Returns its
    top in plates."""
    for k in range(2):
        for j in range(2):
            m.add('2877', colour, x, y + 3 * k, z + j, note='crate slats')
    if lid is None:
        return y + 6
    m.add('3068b', lid, x, y + 6, z, note='crate lid')
    return y + 7


def sacks(m: Model, x: int, y: int, z: int, rng: random.Random):
    """Grain sacks over 4 x 2 cells: two 2 x 2 domed cylinders side by side, tan and dark tan, tied off at the
    dome's stud. (A 1.4 x 1.4 dome beside them reached into their cells.)"""
    first = rng.choice((TAN, DARK_TAN))
    m.add('30367b', first, x, y, z, note='sack')
    m.add('30367b', DARK_TAN if first == TAN else TAN, x + 2, y, z, note='sack')


def lamp_post(m: Model, x: int, y: int, z: int, colour=BLACK, light=TRANS_YELLOW):
    """A street lamp: a round foot, a post of round bricks, a glowing round brick under an inverted dish hat, a
    cone on top."""
    m.add('4032a', colour, x, y, z, note='lamp foot')
    for k in range(4):
        m.add('3062b', colour, x, y + 1 + 3 * k, z, note='lamp post')
    m.add('6141', colour, x, y + 13, z, note='lamp')
    m.add('3062b', light, x, y + 14, z, note='lamp glass')
    m.on_stud('4740', colour, x, y + 17, z, 0, note='lamp hat')
    m.on_stud('4589', colour, x, y + 18, z, 0, note='lamp finial')


def log_pile(m: Model, x: int, y: int, z: int, w: int = 3, d: int = 2, rng: random.Random | None = None):
    """Cut firewood stood on end: round bricks in two browns, one or two high, each capped with a round tile in
    tan for the cut face (end grain), the back row taller."""
    rng = rng or random.Random(0)
    for j in range(d):
        for i in range(w):
            tall = 2 if j == d - 1 and rng.random() < 0.7 else 1
            for k in range(tall):
                m.add('3062b', rng.choice((REDDISH_BROWN, DARK_BROWN, REDDISH_BROWN)), x + i, y + 3 * k, z + j,
                      note='log')
            m.add('98138', rng.choice((TAN, TAN, DARK_TAN)), x + i, y + 3 * tall, z + j, note='log end')


def fence(m: Model, x: int, y: int, z: int, n: int, along='x', colour=REDDISH_BROWN):
    """Spindled fence sections 1 x 4 x 2 end to end."""
    for i in range(n):
        if along == 'x':
            m.add('30055', colour, x + 4 * i, y, z, 0, note='fence')
        else:
            m.add('30055', colour, x, y, z + 4 * i, 1, note='fence')


def props_yard(m: Model, x: int, y: int, z: int, seed: int = 1, w: int = 12) -> dict:
    """A yard of props on cobbles w (at least 12) x 8: banded barrels (one tall), slatted crates two high beside a
    single one, grain sacks, a log pile, a street lamp, fences, a bench of a plate on two round bricks."""
    rng = random.Random(seed)
    cells = {(x + i, z + k) for i in range(w) for k in range(8)}
    # cobbles: a plate, then tiles and round tiles in greys and tans, open studs only under the props
    props = {}
    fill(m, cells, y, DBG, rng, 'plate', note='yard plate')
    occupied = set()

    def claim(cx, cz, w, d):
        occupied.update({(cx + i, cz + k) for i in range(w) for k in range(d)})
    yy = y + 1
    # a barrel element beside two hooped casks (a tall stack of rings read as plates, not a cask: the lead's
    # look at w8), crates side by side, none stacked
    m.add('2489', REDDISH_BROWN, x + 1, yy, z + 1, note='barrel')
    claim(x + 1, z + 1, 2, 2)
    barrel(m, x + 3, yy, z + 2)
    claim(x + 3, z + 2, 2, 2)
    barrel(m, x + 1, yy, z + 3, colour=REDDISH_BROWN)
    claim(x + 1, z + 3, 2, 2)
    crate(m, x + 3, yy, z + 5, lid=DARK_TAN)
    claim(x + 3, z + 5, 2, 2)
    sacks(m, x + 5, yy, z + 4, rng)
    claim(x + 5, z + 4, 4, 2)
    log_pile(m, x + 6, yy, z + 6, 3, 2, rng)
    claim(x + 6, z + 6, 3, 2)
    lamp_post(m, x + 10, yy, z + 1)
    claim(x + 10, z + 1, 2, 2)
    fence(m, x + 2, yy, z + 7, 1)
    claim(x + 2, z + 7, 4, 1)
    fence(m, x + 10, yy, z + 4, 1, along='z')
    claim(x + 10, z + 4, 1, 4)
    for (cx, cz) in ((x + 6, z + 2), (x + 8, z + 2)):
        m.add('3062b', REDDISH_BROWN, cx, yy, cz, note='bench leg')
    m.add('3623', REDDISH_BROWN, x + 6, yy + 3, z + 2, 0, note='bench seat')
    m.add('63864', REDDISH_BROWN, x + 6, yy + 4, z + 2, 0, note='bench top')
    claim(x + 6, z + 2, 3, 1)
    for c in sorted(cells - occupied):
        r = rng.random()
        if r < 0.35:
            m.add('98138', rng.choice((LBG, DBG, TAN)), c[0], yy, c[1], note='cobble')
        else:
            m.add('3070b', rng.choice((LBG, LBG, DBG, TAN, DARK_TAN)), c[0], yy, c[1], note='cobble')
    del props
    return {'top': yy}


# ---------------------------------------------------------------------------------------------------------------
# A display plinth for a module's picture: one plate thick, dark, the module's ground on it.

ONE_PLATE = {(16, 16): ('91405', 0), (16, 8): ('92438', 1), (8, 16): ('92438', 0), (8, 8): ('41539', 0),
             (16, 6): ('3027', 1), (6, 16): ('3027', 0), (6, 6): ('3958', 0)}


def plinth(m: Model, x: int, z: int, w: int, d: int, colour=DBG, seed: int = 0):
    """One plate (so the module on it is one piece), or plates side by side where no one plate is that size."""
    one = ONE_PLATE.get((w, d))
    if one and made_in(one[0], colour):
        b = body(one[0])
        rot = 0 if round((b[3] - b[0]) / STUD) == w else 1
        m.add(one[0], colour, x, 0, z, rot, note='plinth')
        return
    fill(m, {(x + i, z + k) for i in range(w) for k in range(d)}, 0, colour, random.Random(seed), 'plate',
         note='plinth')


_tables_ready()
