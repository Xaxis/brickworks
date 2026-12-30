"""houseboat: BrickManBill's houseboat whose roof lifts (showcase17, February's month "Tiny homes").

A converted barge moored at a timber staithe, lived in. The hull is one line: dark green sides, a white sheer line
and a reddish brown gunwale run round a rounded bow and stern without a step (4 x 4 corner-round bricks under 4 x 4
corner-round plates, the bow's deck in nested corner-round tiles so its planks follow the curve). The cabin is sand
green weatherboard (mill.clapboard: tiles on side studs, 8 proud, a shadow line under each), white corner posts and
window frames, a white eaves band a stud proud of the boards. The roof is a dark red barrel of 6 x 2 curved slopes
back to back, closed at its ends by their own profile, hinged along its far eave on tilting hinges, so the app
lifts it up and back ("Lift the roof") and the whole home shows from above: the wood stove and its flue, the galley,
the table, the bunk.

Frame (lib2's): x along the boat, the bow at x 0 (toward -x, the Hero's side), z across (the near side +z), y plates.

    python3 tools/designlib/houseboat.py OUTDIR        the close-up (closeup.ldr, closeup_open.ldr, closeup_off.ldr)
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import detail      # noqa: E402
import lib2        # noqa: E402
import lifeboat    # noqa: E402
import lorry       # noqa: E402
import mill        # noqa: E402
import signalbox   # noqa: E402
from lib2 import Model, PLATE, STUD  # noqa: E402

HULL, LINE, CAP, DECK = lib2.DARK_GREEN, lib2.WHITE, lib2.REDDISH_BROWN, lib2.DARK_TAN
WALL, TRIM, ROOF, FLOOR = lib2.SAND_GREEN, lib2.WHITE, lib2.DARK_RED, lib2.MEDIUM_NOUGAT
DOOR = lib2.DARK_RED
IRON = lib2.BLACK
BASE = lib2.DARK_BLUE
SAND_BLUE = 379
# graded from the hull out, each with its streak shade: dark azure by the hull read as a swimming pool (close-up 1)
WATER = (lib2.BLUE, lib2.DARK_BLUE, lib2.DARK_BLUE)
STREAK = (lib2.DARK_AZURE, lib2.BLUE, SAND_BLUE)
CEILING = lib2.WHITE                  # inverted tiles under the roof's plate: the lid's underside, seen when lifted

W = 12                                # the hull's beam (studs)
R = 4                                 # the bow's and stern's corner radius (studs)
Y_HULL = 3                            # the hull's two courses stand on its footing plates (the water's level)
Y_DECK = 9                            # the deck's plate (white: its edge is the sheer line); tiles on it to 11
Y_WALL = 11                           # the cabin's walls
COURSES = 3                           # four made a house on a hull (close-up 1): a cabin sits low
Y_BAND = Y_WALL + 3 * COURSES         # 20: the wall plate (and the hinges' bases)
Y_ROOF = Y_BAND + 3                   # 23: the roof's plate
Z0, ZF = 1, W - 2                     # the cabin's back and front walls (rows)
PIN = (Y_BAND * PLATE + 14, 10)       # the roof's hinge pin (y, z LDU): 14 over the bases' feet, row 0's middle
# the roof lifted, degrees, as the app's hinge counts them (the app's -105 pressed the roof into the band: close-up
# 2's play_motion); the stills turn the other sense about x (lorry.turned_about_x: STILL = -1). At 100 and 105 the
# roof's plate behind the pin ran 1.9 and 2.9 LDU into the hinge's base (audit); at 85, 90 and 95 nothing meets.
LIFT = 95.0
STILL = -1
SIDES = {4: '30414', 1: '87087'}      # sand green side-stud bricks (no 11211)
BOARDS = {6: '6636', 4: '2431', 3: '63864', 2: '3069b', 1: '3070b'}   # sand green tiles (no 1 x 8)
# a square corner-round part's round corner at rot 0, (x, z) signs in lib2's frame (viking_ship.ROUND)
ROUND_DIR = {'30565': (1, 1), '25269': (1, 1)}


# ---------------------------------------------------------------------------------------------------------------
# Rounds

def round_at(m: Model, part: str, colour: int, centre: tuple, y: float, quad: tuple, note: str = '',
             check: bool = False) -> int:
    """A corner-round part (48092, 27507, 79393, 27925, 25269, 30565) laid at y plates with its arc's centre on the
    lattice point centre (x, z studs), its round toward quad (sx, sz: the quarter it fills). Unchecked by default:
    nested rings and the water beside an arc share boxes, not bodies (the audit's exact check reads them)."""
    for rot in range(4):
        lo, hi = lib2.box_of(part, lib2.rot_y(rot), (0, 0, 0))
        if part in ROUND_DIR:
            # a square body with one corner round: its arc's centre is the opposite corner
            d = lib2.apply(lib2.rot_y(rot), (ROUND_DIR[part][0], 0, ROUND_DIR[part][1]))
            if (round(d[0]), round(d[2])) != tuple(quad):
                continue
            ox = centre[0] * STUD + quad[0] * (hi[0] - lo[0]) / 2
            oz = centre[1] * STUD + quad[1] * (hi[2] - lo[2]) / 2
            return m.add_at(part, colour, (ox, y * PLATE - lo[1], oz), lib2.rot_y(rot), note=note, check=check)
        if (lo[0] + hi[0] > 0) == (quad[0] > 0) and (lo[2] + hi[2] > 0) == (quad[1] > 0):
            ox = centre[0] * STUD - (lo[0] if quad[0] > 0 else hi[0])
            oz = centre[1] * STUD - (lo[2] if quad[1] > 0 else hi[2])
            return m.add_at(part, colour, (ox, y * PLATE - lo[1], oz), lib2.rot_y(rot), note=note, check=check)
    raise ValueError(part)


def corners(L: int, ends: tuple) -> list:
    """The hull's rounded corners: [(centre (x, z), quad (sx, sz))]; ends ('round' | 'cut', bow then stern)."""
    out = []
    if ends[0] == 'round':
        out += [((R, R), (-1, -1)), ((R, W - R), (-1, 1))]
    if ends[1] == 'round':
        out += [((L - R, R), (1, -1)), ((L - R, W - R), (1, 1))]
    return out


def in_corner(c: tuple, L: int, ends: tuple):
    """The corner square (centre, quad) a cell lies in, or None."""
    for centre, q in corners(L, ends):
        xs = range(centre[0] - R, centre[0]) if q[0] < 0 else range(centre[0], centre[0] + R)
        zs = range(centre[1] - R, centre[1]) if q[1] < 0 else range(centre[1], centre[1] + R)
        if c[0] in xs and c[1] in zs:
            return centre, q
    return None


def hull_cells(L: int, ends: tuple) -> set:
    """Every cell the hull's outline holds or reaches into (a corner square whole)."""
    return {(x, z) for x in range(L) for z in range(W)}


def outside_round(c: tuple, L: int, ends: tuple) -> bool:
    """Is cell c wholly outside the hull's rounded corner (water can lie on it)?"""
    k = in_corner(c, L, ends)
    if k is None:
        return False
    (cx, cz), _ = k
    nx = min(max(cx, c[0]), c[0] + 1)
    nz = min(max(cz, c[1]), c[1] + 1)
    return math.hypot(nx - cx, nz - cz) >= R - 1e-6


# ---------------------------------------------------------------------------------------------------------------
# The hull and its deck

def hull(m: Model, L: int, rng: random.Random, ends=('round', 'round')) -> None:
    """Two courses of dark green from the base: 4 x 4 corner-round bricks at the rounded corners, straight runs
    between them bonded course by course (a cut end is a flat transom the beam wide)."""
    for centre, q in corners(L, ends):
        for c in range(2):
            round_at(m, '48092', HULL, centre, Y_HULL + 3 * c, q, note='hull round')
    xa = R if ends[0] == 'round' else 1
    xb = L - R - 1 if ends[1] == 'round' else L - 2
    prev = {}
    for c in range(2):
        y = Y_HULL + 3 * c
        for z in (0, W - 1):
            prev[z] = lib2.run(m, lib2.BRICK1, HULL, xa, y, z, xb - xa + 1, 'x', rng, avoid=prev.get(z, set()),
                               note='hull side')
        for i, x in enumerate((0, L - 1)):
            if ends[i] == 'round':
                lib2.run(m, lib2.BRICK1, HULL, x, y, R, W - 2 * R, 'z', rng, note='hull end')
            else:
                # a cut end: its corners belong to the sides one course and to the end the next
                if c == 0:
                    lib2.run(m, lib2.BRICK1, HULL, x, y, 1, W - 2, 'z', rng, note='transom')
                    for z in (0, W - 1):
                        m.add('3005', HULL, x, y, z, note='transom')
                else:
                    lib2.run(m, lib2.BRICK1, HULL, x, y, 0, W, 'z', rng, note='transom')
    if ends[0] != 'round':
        raise ValueError('the bow is round')


def deck(m: Model, L: int, cab: tuple, rng: random.Random, ends=('round', 'round'), keep=frozenset()) -> dict:
    """The deck's white plate over the whole hull (its edge the sheer line), 4 x 4 corner-round plates at the
    corners; on it at Y_DECK + 1: the gunwale's reddish brown tiles round the rim (corner-round tiles at the
    corners), dark tan planks along x on the decks, the cabin's sill plates under its walls and posts, its floor's
    tiles inside (less keep: furniture's cells). Returns the cell sets."""
    x0, xr = cab if cab is not None else (L, L - 1)       # no cabin: no walls, posts or room
    yt = Y_DECK + 1
    cells = hull_cells(L, ends)
    plain = {c for c in cells if in_corner(c, L, ends) is None}
    for centre, q in corners(L, ends):
        round_at(m, '30565', LINE, centre, Y_DECK, q, note='deck round')
        round_at(m, '27507', CAP, centre, yt, q, note='gunwale round')
        for part in ('79393', '27925', '25269'):
            round_at(m, part, DECK, centre, yt, q, note='deck round')
    lib2.fill(m, plain, Y_DECK, LINE, rng, kind='plate', along='x', note='deck plate')
    walls = ({(x, z) for x in range(x0, xr + 1) for z in (Z0, ZF)} |
             {(x, z) for x in (x0, xr) for z in range(Z0, ZF + 1)}) if cab is not None else set()
    # the corner posts' sills: the three cells of each post's L round the wall's corner
    posts = {(cx + a, cz + b) for (cx, sx) in ((x0, -1), (xr, 1)) for (cz, sz) in ((Z0, -1), (ZF, 1))
             for (a, b) in ((sx, 0), (sx, sz), (0, sz))} if cab is not None else set()
    inside = {(x, z) for x in range(x0 + 1, xr) for z in range(Z0 + 1, ZF)}
    rim = {c for c in plain if c[1] in (0, W - 1) or (c[0] in (0, L - 1))} - posts
    if ends[1] != 'round':
        rim = ({c for c in rim if c[0] != L - 1} | {(L - 1, z) for z in range(W)}) - posts
    for z in (0, W - 1):
        row = sorted(c[0] for c in rim if c[1] == z)
        for seg in lib2._segments(row):
            lib2.run(m, lib2.TILE1, CAP, seg[0], yt, z, len(seg), 'x', rng, note='gunwale')
    for x in (0, L - 1):
        col = sorted(c[1] for c in rim if c[0] == x and c[1] not in (0, W - 1))
        for seg in lib2._segments(col):
            lib2.run(m, lib2.TILE1, CAP, x, yt, seg[0], len(seg), 'z', rng, note='gunwale')
    # the sills in runs (1 x 1s crossed no line in the deck's layer): the front and back rows from post to post,
    # the ends' columns between them, a post's arm beyond the row a 1 x 1
    sills = walls | posts
    for z in (Z0, ZF):
        row = sorted(c[0] for c in sills if c[1] == z)
        for seg in lib2._segments(row):
            lib2.run(m, lib2.PLATE1, WALL, seg[0], yt, z, len(seg), 'x', rng, note='sill plate')
    for x in sorted({c[0] for c in sills}):
        col = sorted(c[1] for c in sills if c[0] == x and c[1] not in (Z0, ZF))
        for seg in lib2._segments(col):
            lib2.run(m, lib2.PLATE1, WALL, x, yt, seg[0], len(seg), 'z', rng, note='sill plate')
    floor = inside - set(keep)
    lib2.fill(m, floor, yt, FLOOR, rng, kind='tile', along='x', note='floor',
              table=[(1, 6, '6636'), (1, 4, '2431'), (1, 3, '63864'), (1, 2, '3069b'), (1, 1, '3070b')])
    decks = plain - rim - walls - posts - inside
    for z in sorted({c[1] for c in decks}):
        for seg in lib2._segments(sorted(c[0] for c in decks if c[1] == z)):
            lib2.run(m, lib2.TILE1, DECK, seg[0], yt, z, len(seg), 'x', rng, note='deck plank')
    return {'cells': cells, 'rim': rim, 'walls': walls, 'posts': posts, 'inside': inside, 'decks': decks}


# ---------------------------------------------------------------------------------------------------------------
# The cabin

OUT_TURN = mill.OUT_TURN              # a side-stud brick's turn with its studs out, by wall
FACE_OF = mill.FACE_OF


def wall_line(w: str, x0: int, xr: int) -> tuple:
    """A wall's cells along its length (lo, hi), its fixed row or column, and whether it runs along x."""
    if w in ('front', 'back'):
        return x0, xr, (ZF if w == 'front' else Z0), True
    return Z0, ZF, (x0 if w == 'left' else xr), False


def board_at(w: str, fixed: int, at: int, yy: int) -> tuple:
    """Where a board starting at cell `at` in course yy lies on wall w (add_face's low corner): on the side studs,
    the course's top 20 LDU (the 4 under it the shadow line)."""
    y = yy * PLATE + 4
    return {'front': (at * STUD, y, (fixed + 1) * STUD), 'back': (at * STUD, y, fixed * STUD - 8),
            'left': (fixed * STUD - 8, y, at * STUD), 'right': ((fixed + 1) * STUD, y, at * STUD)}[w]


def compose(n: int, sizes: list, rng: random.Random, ok, cost, tries: int = 80):
    """n cells as pieces of the sizes: the cheapest that ok() takes (ties broken by rng), of every way when there
    are few (up to 9 cells), else of `tries` random runs, longer pieces likelier; or None."""
    if n <= 9:
        ways, stack = [], [([], 0)]
        while stack:
            out, at = stack.pop()
            if at == n:
                ways.append(out)
                continue
            stack.extend((out + [k], at + k) for k in sizes if k <= n - at)
    else:
        ways = []
        for t in range(tries):
            out, at = [], 0
            while at < n:
                fits = [k for k in sizes if k <= n - at]
                out.append(max(fits) if t == 0 else rng.choices(fits, weights=[k * k for k in fits])[0])
                at += out[-1]
            ways.append(out)
    rng.shuffle(ways)
    best, best_c = None, None
    for out in ways:
        if not ok(out):
            continue
        c = cost(out)
        if best is None or c < best_c:
            best, best_c = out, c
    return best


def starts_of(pieces: list, a: int) -> list:
    return [a + sum(pieces[:i]) for i in range(len(pieces))]


def studs_of(pieces: list, a: int) -> set:
    """The cells a wall run's pieces give a side stud (the side-stud sizes; a 1 x 2 or 1 x 3 is plain)."""
    return {s + i for s, k in zip(starts_of(pieces, a), pieces) if k in SIDES for i in range(k)}


def brick_cost(pieces: list, a: int, under: set, need: set) -> float:
    j = {a + x for x in lib2.joints_of(pieces)}
    plain = sum(k for k in pieces if k not in SIDES)
    return len(j & under) + 3 * len(j & need) + 0.15 * len(pieces) + 0.3 * plain


def boardable(seg: list, studs: set) -> bool:
    """Whether a run of board cells splits into boards each on a stud."""
    n, can = len(seg), {0}
    for p in range(n):
        if p in can:
            for k in BOARDS:
                if p + k <= n and any(seg[p + i] in studs for i in range(k)):
                    can.add(p + k)
    return n in can


def board_cost(pieces: list, a: int, under: set, bricks: set, need: set) -> float:
    j = {a + x for x in lib2.joints_of(pieces)}
    return len(j & under) + 2 * len(j & bricks) + 3 * len(j & need & bricks) + 0.3 * len(pieces)


def cabin(m: Model, x0: int, xr: int, rng: random.Random, windows=(), doors=(), hinges=()) -> dict:
    """Weatherboarded walls round x0..xr x Z0..ZF from Y_WALL, COURSES high (the lead's look at close-up 3: boards
    stuck on at odd lengths with gaps, studs and ends showing). The wall a stud thick of side-stud bricks, bonded at
    the corners (front and back own them one course, the ends the next) with every course's joints off the last's;
    on it one board a course, a row of tiles 8 proud from corner to corner, its joints off the bricks' and off the
    row below's, the 4 LDU under each row one even shadow line. At each corner, outside it, a white post (1 x 1 x 3)
    the boards of both faces butt. The openings framed flush in the boarding, in white: a window's sill a 1 x 4
    board under it, its jambs a 1 x 1 board each side, its frame and glass set back in the wall; a door's jambs
    each side of it the walls' height. The back wall's top course corbelled out a stud under each hinge (x), on the
    corbel a tilting hinge's base. Over the walls the white wall plate, a stud wide, a 2 x 2 at each corner over
    the post (at the back a plate only: the lid's back strip dips over it as it lifts). Returns the parts by role."""
    out = {'windows': [], 'doors': [], 'hinges': [], 'band': [], 'posts': []}
    top = COURSES - 1
    holes, white = {}, {}
    # (white 1 x 1 jambs and 1 x 4 sills in the boarding, with white posts, made the walls a white and green
    # checkerboard: module 2's first look. The boards now run to the openings, whose own white frames stand a
    # board's depth, 8 LDU, behind the boards' face.)
    for (wall, a) in windows:
        for k in (0, 1):
            holes.setdefault((wall, a + k), set()).update(range(1, COURSES))
    for (wall, a) in doors:
        for k in (0, 1):
            holes.setdefault((wall, a + k), set()).update(range(COURSES))
    for hx in hinges:
        for k in (0, 1):
            holes.setdefault(('back', hx + k), set()).add(top)
    # the lines each wall leaves open in a course (nothing of it spans them) are what the facing wall should span:
    # check_design reads a line as a seam when nothing anywhere crosses it 6 plates on end, and a window's or door's
    # edge is open in its own wall the opening's height
    edges = {}
    for (wall, cc), cs in holes.items():
        for c in cs:
            if c not in holes.get((wall, cc - 1), ()):
                edges.setdefault((wall, c), set()).add(cc)
            if c not in holes.get((wall, cc + 1), ()):
                edges.setdefault((wall, c), set()).add(cc + 1)
    facing = {'front': 'back', 'back': 'front', 'left': 'right', 'right': 'left'}
    first = len(m.parts)
    prev = {w: set() for w in OUT_TURN}
    tprev = {w: set() for w in OUT_TURN}
    out['open'] = {}
    for c in range(COURSES):
        yy = Y_WALL + 3 * c
        left_open = {}
        for w in ('front', 'back', 'left', 'right'):
            lo, hi, fixed, along_x = wall_line(w, x0, xr)
            owns = (c % 2 == 0) == along_x
            blo, bhi = (lo, hi) if owns else (lo + 1, hi - 1)
            cells = [cc for cc in range(blo, bhi + 1) if c not in holes.get((w, cc), ())]
            need = left_open.get(facing[w], edges.get((facing[w], c), set()))
            row = [cc for cc in range(lo + 1, hi) if c not in holes.get((w, cc), ())]
            frame = [cc for cc in row if c in white.get((w, cc), ())]
            boards = [cc for cc in row if cc not in frame]

            def lay(part, at, turn):
                if along_x:
                    m.add(part, WALL, at, yy, fixed, turn, note='wall')
                else:
                    m.add(part, WALL, fixed, yy, at, turn, note='wall')

            # where this wall owns a corner, a plain 1 x 2 over the corner and the next cell (the corner post's arm
            # stands where a side stud would; a 1 x 1 there left the wall a panel of its own, a seam its height)
            plain = {lo, lo + 1, hi - 1, hi} if owns else set()
            segs = lib2._segments([cc for cc in cells if cc not in plain])
            # the bricks and the boards on them chosen together: side-stud bricks where a frame tile is and under
            # every board somewhere, plain 1 x 2s and 1 x 3s where nothing needs a stud; joints off the course
            # under's (the bond), off the lines the facing wall leaves open, the boards' off the bricks'
            best = None
            for t in range(60):
                bricks, studs = [], set()
                for seg in segs:
                    pieces = compose(len(seg), [4, 3, 2, 1], rng,
                                     ok=lambda ps, a=seg[0]: all(
                                         s in studs_of(ps, a) for s in frame if a <= s < a + sum(ps)),
                                     cost=lambda ps, a=seg[0]: brick_cost(ps, a, prev[w], need)
                                     + rng.random() * (2 + t / 2))     # (wider each try: the boards may need studs)
                    if pieces is None:
                        raise ValueError(f'no bricks for the {w} wall, course {c}, cells {seg}, frame {frame}')
                    bricks.append((seg[0], pieces))
                    studs |= studs_of(pieces, seg[0])
                if not all(boardable(seg, studs) for seg in lib2._segments(boards)):
                    continue                  # a run of boards that cannot all find a stud
                bj = {lo, hi + 1} if not owns else {lo + 2, hi - 1}
                for a, ps in bricks:
                    bj |= {a + j for j in lib2.joints_of(ps)} | {a, a + sum(ps)}
                planks, ok = [], True
                for seg in lib2._segments(boards):
                    a = seg[0]
                    ps = compose(len(seg), sorted(BOARDS, reverse=True), rng,
                                 ok=lambda ps, a=a: all(any(s + i in studs for i in range(k))
                                                        for s, k in zip(starts_of(ps, a), ps)),
                                 cost=lambda ps, a=a: board_cost(ps, a, tprev[w], bj, need))
                    if ps is None:
                        ok = False
                        break
                    planks.append((a, ps))
                if not ok:
                    continue
                tj = set()
                for a, ps in planks:
                    tj |= {a + j for j in lib2.joints_of(ps)} | {a, a + sum(ps)}
                cost = len(bj & tj & need) * 10 + len(bj & tj) + sum(len(ps) for _, ps in bricks + planks) * 0.1
                if best is None or cost < best[0]:
                    best = (cost, bricks, planks, bj, tj)
            if best is None:
                raise ValueError(f'no boarding for the {w} wall, course {c}')
            _, bricks, planks, bj, tj = best
            if owns:
                lay('3004', lo, 0 if along_x else 1)
                lay('3004', hi - 1, 0 if along_x else 1)
            for a, ps in bricks:
                at = a
                for k in ps:
                    if k in SIDES:
                        lay(SIDES[k], at, OUT_TURN[w])
                    else:
                        lay(lib2.BRICK1[k], at, 0 if along_x else 1)
                    at += k
            for seg in lib2._segments(frame):
                at = seg[0]
                for k in lib2.split(len(seg), [4, 2, 1], rng, set()):
                    m.add_face(lib2.TILE1[k], TRIM, FACE_OF[w], board_at(w, fixed, at, yy), 0 if along_x else 1,
                               note='frame')
                    at += k
            for a, ps in planks:
                at = a
                for k in ps:
                    m.add_face(BOARDS[k], WALL, FACE_OF[w], board_at(w, fixed, at, yy), 0 if along_x else 1,
                               note='board')
                    at += k
            prev[w] = bj
            tprev[w] = tj
            # what this wall leaves open: a line its bricks and its boards (and its frame tiles, a window's frame
            # across its middle line) all stop at
            fj = set()
            for seg in lib2._segments(frame):
                fj |= {seg[0], seg[-1] + 1}
            spans = {cc + 1 for (ww, cc) in holes if ww == w and c in holes[(ww, cc)]
                     and c in holes.get((ww, cc + 1), ())}
            left_open[w] = (bj & (tj | fj | set(frame) | {cc + 1 for cc in frame})) - spans
            out['open'][(w, c)] = left_open[w]
    out['walls'] = list(range(first, len(m.parts)))
    # the corner posts: a white 2 x 2 corner brick each course round the wall's corner cell, the same L every
    # course, its arms over the boards' first cells (the boards of both faces butt them), 12 LDU proud of the boards;
    # its arms cross the lines between the wall and the boards' cells, so the boarding and the wall are one
    for (cx, sx) in ((x0, -1), (xr, 1)):
        for (cz, sz) in ((Z0, -1), (ZF, 1)):
            lx, lz = min(cx, cx + sx), min(cz, cz + sz)
            turn = {(1, 0): 0, (0, 0): 1, (0, 1): 2, (1, 1): 3}[(cx - lx, cz - lz)]     # the wall's cell left out
            for c in range(COURSES):
                out['posts'].append(m.add('2357', WALL, lx, Y_WALL + 3 * c, lz, turn, note='corner post',
                                          check=False))
    # the openings' frames and glass, the doors
    for (wall, a) in windows:
        if wall in ('front', 'back'):
            w = m.add('60592', TRIM, a, Y_WALL + 3, ZF if wall == 'front' else Z0, 0 if wall == 'front' else 2,
                      note='window')
        else:
            w = m.add('60592', TRIM, x0 if wall == 'left' else xr, Y_WALL + 3, a, 3 if wall == 'left' else 1,
                      note='window')
        detail.put(m, w, '60601', lib2.TRANS_CLEAR, (0, 0, 0), detail.ID, note='window glass')
        out['windows'].append(w)
    for (wall, a) in doors:
        x = x0 if wall == 'left' else xr
        out['doors'].append(m.add('33cc01', DOOR, x, Y_WALL, a, 3 if wall == 'left' else 1, note='door'))
    for hx in hinges:
        m.add('3003', WALL, hx, Y_BAND - 3, 0, note='hinge corbel')
        out['hinges'].append(m.add('3937', ROOF, hx, Y_BAND, 0, 2, note='roof hinge'))
    # the wall plate: a plate and a tile over the walls, a 2 x 2 at each corner over the post
    first = len(m.parts)
    for z in (Z0, ZF):
        lib2.run(m, lib2.PLATE1, TRIM, x0 + 1, Y_BAND, z, xr - x0 - 1, 'x', rng, note='wall plate')
        lib2.run(m, lib2.TILE1, TRIM, x0 + 1, Y_BAND + 1, z, xr - x0 - 1, 'x', rng, note='wall plate')
    for x in (x0, xr):
        lib2.run(m, lib2.PLATE1, TRIM, x, Y_BAND, Z0 + 1, ZF - Z0 - 1, 'z', rng, note='wall plate')
        lib2.run(m, lib2.TILE1, TRIM, x, Y_BAND + 1, Z0 + 1, ZF - Z0 - 1, 'z', rng, note='wall plate')
    for (cx, sx) in ((x0, -1), (xr, 1)):
        for (cz, sz) in ((Z0, -1), (ZF, 1)):
            lx, lz = min(cx, cx + sx), min(cz, cz + sz)
            if sz > 0:
                m.add('3022', TRIM, lx, Y_BAND, lz, note='post cap')
                m.add('3068b', TRIM, lx, Y_BAND + 1, lz, note='post cap')
            else:
                m.add('3068b', TRIM, lx, Y_BAND, lz, note='post cap')
    out['band'] = list(range(first, len(m.parts)))
    return out


# ---------------------------------------------------------------------------------------------------------------
# The roof

def roof(m: Model, x0: int, xr: int, rng: random.Random, hinges=(), chimney=None) -> dict:
    """The barrel roof over x0 - 1..xr + 1 (a stud over the band at each end) x 0..W - 1: on the hinges' tops a
    plate layer in 2-wide runs along x (its joints off the slopes'), 6 x 2 curved slopes back to back (their high
    ends' studs the crown, four wide), the crown tiled, the stove's chimney through it (cell (x, z))."""
    first = len(m.parts)
    for hx in hinges:
        m.add('3938', lib2.BLACK, hx, Y_BAND + 1, 0, 2, note='roof hinge top', check=False)
    xa, xb = x0 - 1, xr + 1
    n = xb - xa + 1
    if n % 2:
        raise ValueError('the roof is laid in 2-wide slopes: its length must be even')
    slope_joints = {xa + 2 * k for k in range(n // 2 + 1)}
    for z in range(0, W, 2):
        lib2.run(m, lib2.PLATE2, ROOF, xa, Y_ROOF, z, n, 'x', rng, avoid=slope_joints, note='roof plate')
    # its underside finished in inverted tiles: white over the room (the ceiling), dark red over the walls and eaves,
    # the rim resting on the wall plate (the lid lifted showed a field of tubes: close-up 1); none over a hinge's top
    for x in range(xa, xb + 1, 2):
        for z in range(0, W, 2):
            if z == 0 and (any(hx in (x, x + 1) for hx in hinges) or x in (xa, xb - 1)):
                continue                  # a hinge's top; the back corner posts the lid's back edge dips to
            room = x0 < x and x + 1 < xr and Z0 < z and z + 1 < ZF
            m.add('11203', CEILING if room else ROOF, x, Y_ROOF - 1, z, note='ceiling' if room else 'eaves')
    for x in range(xa, xb + 1, 2):
        m.add('44126', ROOF, x, Y_ROOF + 1, 6, 0, note='roof slope')
        m.add('44126', ROOF, x, Y_ROOF + 1, 0, 2, note='roof slope')
    yc = Y_ROOF + 4
    crown = {(x, z) for x in range(xa, xb + 1) for z in range(4, 8)}
    out = {}
    if chimney is not None:
        cx, cz = chimney
        crown.discard((cx, cz))
        out['chimney'] = chimney_pot(m, cx, yc, cz)
    lib2.fill(m, crown, yc, ROOF, rng, kind='tile', along='x', note='roof crown')
    out['parts'] = list(range(first, len(m.parts)))
    out['hinge_top'] = first if hinges else None
    return out


def chimney_pot(m: Model, x: int, y: int, z: int) -> list:
    """A narrowboat's chimney on the crown: black pipe, a brass band, a round hat."""
    first = len(m.parts)
    m.add('3062b', IRON, x, y, z, note='chimney')
    m.add('6141', lib2.PEARL_GOLD, x, y + 3, z, note='chimney band')
    m.add('3062b', IRON, x, y + 4, z, note='chimney')
    m.on_stud('14769', IRON, x, y + 7, z, note='chimney hat')
    return list(range(first, len(m.parts)))


# ---------------------------------------------------------------------------------------------------------------
# Inside

def stove(m: Model, x: int, z: int, flue: tuple) -> list:
    """A wood stove 2 x 2 at (x, z) on the floor's plate: a dark grey hearth flush with the floor, grille bricks
    (the firebox), a black top, its flue (cell flue) of round bricks up to just under the roof's plate, ending in a
    round tile (the roof lifts off it)."""
    first = len(m.parts)
    y = Y_DECK + 1
    m.add('3022', lib2.DBG, x, y, z, note='hearth')
    m.add('2877', IRON, x, y + 1, z, 0, note='stove')
    m.add('2877', IRON, x, y + 1, z + 1, 2, note='stove')
    m.add('3022', IRON, x, y + 4, z, note='stove top')
    fx, fz = flue
    top = Y_ROOF - 1                  # the ceiling's underside
    yy = y + 5
    while yy + 3 <= top - 1:
        m.add('3062b', IRON, fx, yy, fz, note='flue')
        yy += 3
    while yy < top - 1:
        m.add('6141', IRON, fx, yy, fz, note='flue')
        yy += 1
    m.add('98138', IRON, fx, yy, fz, note='flue')
    return list(range(first, len(m.parts)))


def log_store(m: Model, x: int, z: int) -> list:
    """Split logs stacked by the stove: two log bricks along z, one on the other."""
    first = len(m.parts)
    y = Y_DECK + 1
    m.add('3023b', DECK, x, y, z, 1, note='log store')
    m.add('30136', lib2.REDDISH_BROWN, x, y + 1, z, 1, note='logs')
    m.add('30136', lib2.DARK_BROWN, x, y + 4, z, 1, note='logs')
    return list(range(first, len(m.parts)))


def living(m: Model, x0: int) -> tuple:
    """The bow end's sitting room inside the door: the stove against the end wall with logs beside it, an armchair
    in the back corner facing the fire, a sand blue rug before it, a round table under the near window with a cup and
    a stool, a low cupboard under the back window with a lamp and a pot plant on it, a mat inside the door. Returns
    (part indices, the floor cells they stand on, the flue's cell)."""
    first = len(m.parts)
    y = Y_DECK + 1
    flue = (x0 + 1, 5)
    stove(m, x0 + 1, 4, flue)
    log_store(m, x0 + 1, 2)
    # the armchair faces the fire, its back toward +x (rot 3 put its back 4 LDU into the back wall: close-up 2)
    m.add('4079', lib2.DARK_RED, x0 + 4, y, 3, 2, note='armchair')
    m.add('87079', SAND_BLUE, x0 + 2, y, 6, 0, note='rug')
    # the table: a round top with one stud on a round leg, a cup on it; a round stool beside it
    m.add('3062b', lib2.REDDISH_BROWN, x0 + 4, y, 8, note='table leg')
    m.add('3062b', lib2.REDDISH_BROWN, x0 + 4, y + 3, 8, note='table leg')
    m.on_stud('18674', DECK, x0 + 4, y + 6, 8, note='table top')
    m.on_stud('3899', lib2.WHITE, x0 + 4, y + 7, 8, note='cup')
    m.add('3062b', lib2.REDDISH_BROWN, x0 + 2, y, 8, note='stool')
    m.on_stud('98138', DECK, x0 + 2, y + 3, 8, note='stool')
    # the cupboard under the back window, a lamp and a plant on it
    m.add('3004', lib2.REDDISH_BROWN, x0 + 3, y, 2, note='cupboard')
    m.add('3023b', DECK, x0 + 3, y + 3, 2, note='cupboard top')
    m.add('3062b', lib2.TRANS_YELLOW, x0 + 3, y + 4, 2, note='lamp')
    # a flowering pot plant (6255's leaves reached 6 LDU into the wall behind it: close-up 2)
    m.add('3062b', lib2.DARK_ORANGE, x0 + 4, y + 4, 2, note='plant pot')
    m.on_stud('33291', lib2.YELLOW, x0 + 4, y + 7, 2, note='flower')
    m.add('3069b', lib2.DARK_RED, x0 + 1, y, 6, 1, note='door mat')
    cells = {(x0 + 1, 4), (x0 + 2, 4), (x0 + 1, 5), (x0 + 2, 5), (x0 + 1, 2), (x0 + 1, 3),
             (x0 + 4, 3), (x0 + 5, 3), (x0 + 4, 4), (x0 + 5, 4),
             (x0 + 2, 6), (x0 + 3, 6), (x0 + 4, 6), (x0 + 5, 6), (x0 + 2, 7), (x0 + 3, 7), (x0 + 4, 7), (x0 + 5, 7),
             (x0 + 4, 8), (x0 + 2, 8), (x0 + 3, 2), (x0 + 4, 2), (x0 + 1, 6), (x0 + 1, 7)}
    return list(range(first, len(m.parts))), cells, flue


# ---------------------------------------------------------------------------------------------------------------
# Water

TLB = lib2.TRANS_LIGHT_BLUE
Y_WATER = Y_HULL - 1                  # the water's tiles and the hull's footing plates, on the base (its top)
TLB_PLATES = [(1, 6, '3666'), (1, 4, '3710'), (1, 2, '3023b'), (1, 1, '3024')]   # made in trans light blue
RIPPLE = '1126'                       # tile 1 x 2 with rounded ends


def footing(L: int, ends: tuple) -> set:
    """The cells the hull's shell stands on: its outline's rows and ends and its corner squares, less the cells
    wholly outside a round. Each gets a trans light blue plate flush with the water round it, so where the round
    only partly covers a cell the water runs in under it (bare base there showed as a dark gap: close-up 3)."""
    out = set()
    for (x, z) in hull_cells(L, ends):
        edge = x in (0, L - 1) or z in (0, W - 1) or in_corner((x, z), L, ends) is not None
        if edge and not outside_round((x, z), L, ends):
            out.add((x, z))
    return out


def water(m: Model, cells: set, L: int, ends: tuple, rng: random.Random) -> dict:
    """The lifeboat station's water (TECHNIQUES.md, "A lifeboat station": trans light blue tiles straight on a dark
    blue base, one colour) over cells, the hull's footing plates under its shell, and ripples where the water meets
    the hull: white round tiles on the footing's studs the bow's and stern's rounds leave bare (a ring of foam on the
    curve), and along the sides a broken line of rounded tiles a stud out, white and clear by turns, a gap between
    each (calm water at a mooring: no surf)."""
    foot = footing(L, ends)
    lib2.fill(m, foot, Y_WATER, TLB, rng, kind='plate', table=TLB_PLATES, note='footing')
    rings = curl_tiles(m, foot, L, ends)
    side = set()
    xa, xb = R, L - R - 1
    # along each side a broken line of white ripples touching the hull: runs of two or three rounded and half-round
    # tiles end to end, a gap of two to four studs between runs (module 1's first look: clear ripples vanished,
    # one white chip read as litter)
    for z in (W, -1):
        x = xa + rng.randrange(2)
        while x + 1 <= xb:
            run = rng.choice((1, 1, 2))
            k = 0
            while k < run and x + 1 <= xb and (x, z) in cells and (x + 1, z) in cells:
                m.add(rng.choice((RIPPLE, RIPPLE, '1748')), lib2.WHITE, x, Y_WATER, z, rng.choice((0, 2)),
                      note='ripple')
                side |= {(x, z), (x + 1, z)}
                x += 2
                k += 1
            x += rng.choice((3, 4, 5, 6)) if k else 1
    for x, zz in ((-1, range(R, W - R)), (L, range(R, W - R))):
        for z in zz:
            if (x, z) in cells and rng.random() < 0.5:
                m.add('98138', lib2.WHITE, x, Y_WATER, z, note='ripple')
                side.add((x, z))
    # deeper water out from the hull in trans dark blue, its edge five or six studs off the near side (the
    # lifeboat station's depth line), the shallows by the hull, the bank and the staithe trans light blue
    edge = {x: W + 5 + (1 if math.sin(x / 3.1) > 0.3 else 0) for x in range(-10, L + 10)}
    deep = {c for c in cells if c[1] >= edge.get(c[0], W + 5)}
    n = lifeboat._long_tiles(m, cells - side - deep, Y_WATER, lambda r: TLB, rng, along='x', note='water')
    n += lifeboat._long_tiles(m, deep, Y_WATER, lambda r: lifeboat.DEEP, rng, along='x', note='deep water')
    return {'footing': foot, 'rings': rings, 'ripples': len(side), 'tiles': n}


def _clear_of_round(points: list, centre: tuple) -> bool:
    return all(math.hypot(p[0] - centre[0], p[1] - centre[1]) >= R * STUD - 1.0 for p in points)


def curl_tiles(m: Model, foot: set, L: int, ends: tuple) -> int:
    """The footing cells a round only partly covers whose stud stands outside the arc: a white 1 x 1 round tile on
    the stud where it keeps off the arc, else a quarter-round tile turned so its round faces the arc, a plate over
    the water (the water curling round the bow). Returns how many."""
    n = 0
    for c in sorted(foot):
        k = in_corner(c, L, ends)
        if k is None or outside_round(c, L, ends):
            continue
        (cx, cz), q = k
        centre = (cx * STUD, cz * STUD)
        stud = ((c[0] + 0.5) * STUD, (c[1] + 0.5) * STUD)
        if math.hypot(stud[0] - centre[0], stud[1] - centre[1]) < R * STUD + 6:
            continue                       # the arc's brick stands over its stud
        disc = [(stud[0] + 10 * math.cos(a / 8 * math.pi), stud[1] + 10 * math.sin(a / 8 * math.pi))
                for a in range(16)]
        if _clear_of_round(disc, centre):
            m.add('98138', lib2.WHITE, c[0], Y_HULL, c[1], note='ripple by the round')
            n += 1
            continue
        # the quarter round: its arc's centre at the cell's corner away from the hull's round
        for sx in (-1, 1):
            for sz in (-1, 1):
                corner = (c[0] * STUD + (STUD if sx < 0 else 0), c[1] * STUD + (STUD if sz < 0 else 0))
                pts = [(corner[0] + sx * 20 * math.cos(a / 16 * math.pi / 2),
                        corner[1] + sz * 20 * math.sin(a / 16 * math.pi / 2)) for a in range(17)] + [corner]
                if _clear_of_round(pts, centre):
                    round_at(m, '25269', lib2.WHITE, ((corner[0]) / STUD, corner[1] / STUD), Y_HULL, (sx, sz),
                             note='ripple by the round')
                    n += 1
                    break
            else:
                continue
            break
    return n


# ---------------------------------------------------------------------------------------------------------------
# The bank: a timber staithe along the far side, the grass behind it, a reed bed at the bow's end

FULL_L = 30                           # the whole hull
SCENE = (-3, -8, 36, 23)              # the base: x0, z0, width, depth (x -3..32, z -8..14)
STAITHE = (3, 32, -5, -2)             # x0, x1, z0, z1: the staithe's timber deck, its face on row z1
BANK_Z = (-8, -6)                     # the grass bank behind it, the whole width
REED_X = (-3, 2)                      # the reed bed at the bow's end, in front of a low terrace
TOP = Y_WATER + 9                     # 11: the staithe's bricks' top (its planks' top 12, a plate over the deck)
PILES = (7, 13, 19, 25, 31)           # x of the fender piles between the staithe and the hull (row z1 + 1)
BOLLARDS = ((8, -4), (26, -4))        # the timber bollards on the staithe (their low cell)
PLANK_X = 4                           # the gangplank (2 wide) from the staithe to the fore deck


def scene_zones(L: int, ends: tuple) -> dict:
    """Every base cell's use: 'hull' (its outline), 'staithe', 'bank', 'terrace', 'reeds' (water with reeds),
    'water'."""
    x0, z0, nx, nz = SCENE
    sx0, sx1, sz0, sz1 = STAITHE
    hull = hull_cells(L, ends)
    out = {}
    for x in range(x0, x0 + nx):
        for z in range(z0, z0 + nz):
            if (x, z) in hull and not outside_round((x, z), L, ends):
                out[(x, z)] = 'hull'
            elif BANK_Z[0] <= z <= BANK_Z[1]:
                out[(x, z)] = 'bank'
            elif sx0 <= x <= sx1 and sz0 <= z <= sz1:
                out[(x, z)] = 'staithe'
            elif REED_X[0] <= x <= REED_X[1] and sz0 <= z <= sz0 + 1:
                out[(x, z)] = 'terrace'
            elif REED_X[0] <= x <= REED_X[1] and sz0 + 2 <= z <= sz1:
                out[(x, z)] = 'reeds'
            else:
                out[(x, z)] = 'water'
    for x in PILES:
        out[(x, sz1 + 1)] = 'pile'
    return out


def staithe(m: Model, zones: dict, rng: random.Random) -> dict:
    """A timber staithe level with the boat's deck: three courses of dark brown on the base, its face to the water
    1 x 2 log bricks bonded course by course (horizontal timbers); fender piles of round bricks in the water between
    it and the hull, each tied to the staithe in the middle course by a cross beam (a 1 x 3 brick from the body over
    the face to the pile, its end showing on the face: with nothing across the face's line check_design read a seam
    the staithe's length); the two lower courses filled together with the bank's and the terrace's (lines between
    them crossed); reddish brown planks across the top; two timber bollards; the gangplank's foot (studded)."""
    x0, x1, z0, z1 = STAITHE
    out = {'parts': []}
    first = len(m.parts)
    beams = set(PILES)
    bank_cells = {c for c, k in zones.items() if k == 'bank'}
    terrace = {c for c, k in zones.items() if k == 'terrace'}
    for c in range(3):
        y = Y_WATER + 3 * c
        # the face: logs along x, each course's joints off the last's
        x = x0 + (c % 2)
        if c % 2:
            m.add('3005', lib2.DARK_BROWN, x0, y, z1, note='staithe face')
        while x <= x1:
            if c == 1 and (x in beams or x + 1 in beams):
                b = x if x in beams else x + 1
                if b > x:
                    m.add('3005', lib2.DARK_BROWN, x, y, z1, note='staithe face')
                m.add('3622', lib2.DARK_BROWN, b, y, z1 - 1, 1, note='staithe beam')
                x = b + 1
                continue
            if x + 1 <= x1:
                m.add('30136', lib2.DARK_BROWN, x, y, z1, 0, note='staithe face')
                x += 2
            else:
                m.add('3005', lib2.DARK_BROWN, x, y, z1, note='staithe face')
                x += 1
        body = {(xx, zz) for xx in range(x0, x1 + 1) for zz in range(z0, z1)}
        if c == 1:
            body -= {(b, z1 - 1) for b in beams}
        if c < 2:
            body |= bank_cells
        if c == 0:
            body |= terrace
        lib2.fill(m, body, y, lib2.DARK_BROWN, rng, kind='brick', along='z' if c % 2 == 0 else 'x',
                  note='staithe')
    # the top: planks across, a 1 x 4 tile a column; studs left where the bollards and the gangplank stand
    studs = {(PLANK_X + i, z1 - k) for i in (0, 1) for k in (0, 1)}
    for (bx, bz) in BOLLARDS:
        studs |= {(bx + i, bz + k) for i in (0, 1) for k in (0, 1)}
    for x in range(x0, x1 + 1):
        col = [z for z in range(z0, z1 + 1) if (x, z) not in studs]
        for seg in lib2._segments(col):
            lib2.run(m, lib2.TILE1, lib2.REDDISH_BROWN, x, TOP, seg[0], len(seg), 'z', rng, note='staithe plank')
    for (bx, bz) in BOLLARDS:
        m.add('3941', lib2.DARK_BROWN, bx, TOP, bz, note='bollard')
        m.add('14769', lib2.BLACK, bx, TOP + 3, bz, note='bollard cap')
    # fender piles: round bricks from the base to the staithe's top over the beam's end, a round plate over
    for x in PILES:
        for k in (0, 2):
            m.add('3062b', lib2.DARK_BROWN, x, Y_WATER + 3 * k, z1 + 1, note='pile')
        m.add('6141', lib2.DARK_BROWN, x, TOP, z1 + 1, note='pile cap')
    out['parts'] = list(range(first, len(m.parts)))
    return out


def gangplank(m: Model) -> list:
    """A plank from the staithe's studs over the gap to the boat's gunwale, resting on it (level: the staithe's
    bricks stop at the gunwale's top): a reddish brown 2 x 4 plate, two 1 x 4 boards on it along its length, a
    groove between (a 2 x 4 tile in the deck's tan read as a block lying on the staithe: module 1's second look)."""
    z1 = STAITHE[3]
    return [m.add('3020', CAP, PLANK_X, TOP, z1 - 1, 1, note='gangplank'),
            m.add('2431', DECK, PLANK_X, TOP + 1, z1 - 1, 1, note='gangplank board'),
            m.add('2431', DECK, PLANK_X + 1, TOP + 1, z1 - 1, 1, note='gangplank board')]


def bank(m: Model, zones: dict, rng: random.Random) -> dict:
    """The grass behind the staithe, its top level with the staithe's planks (two dark brown courses, a plate, the
    lawn's turf: lifeboat.turf) with low tufts in it; the terrace a course lower before it at the bow's end; the reed
    bed in the shallows in front of that: reeds of a 4L bar in a round plate with an open stud, standing in the water
    (the plate in place of a water tile), green and dry tan, a round plate or two under some so their heights vary,
    never two in a cell's neighbourhood in one colour."""
    cells = {c for c, k in zones.items() if k == 'bank'}
    terrace = {c for c, k in zones.items() if k == 'terrace'}
    reeds = {c for c, k in zones.items() if k == 'reeds'}

    def spaced(cands, p):
        # a tuft's leaves reach 18 LDU toward +x and +z: none within a stud of another
        took = []
        for c in sorted(cands):
            if rng.random() < p and all(max(abs(c[0] - t[0]), abs(c[1] - t[1])) >= 2 for t in took):
                took.append(c)
        return set(took)

    # (its two brick courses are the staithe's: staithe())
    lib2.fill(m, cells, Y_WATER + 6, lib2.DARK_BROWN, rng, kind='plate', along='z', note='bank',
              table=[(1, 3, '3623')])           # across the bank's three rows: its lines crossed
    tufts = spaced({c for c in cells if c[1] > BANK_Z[0]}, 0.1)
    lifeboat.turf(m, cells, Y_WATER + 7, rng, keep=tufts)
    for (x, z) in sorted(tufts):
        m.on_stud('32607', rng.choice((lib2.OLIVE_GREEN, lib2.GREEN, lib2.SAND_GREEN)), x, TOP + 1, z,
                  note='tuft')
    # the terrace: one dark brown course (the staithe's first) and the turf on it, a few tufts at its front
    front = {c for c in terrace if c[1] == max(z for _, z in terrace)}
    ttufts = set()                        # (its front tufts' leaves reached into the reeds' fans)
    lifeboat.turf(m, terrace, Y_WATER + 3, rng, keep=ttufts)
    for (x, z) in sorted(ttufts):
        m.on_stud('32607', rng.choice((lib2.OLIVE_GREEN, lib2.SAND_GREEN)), x, Y_WATER + 6, z, note='tuft')
    # the reeds: a dense bed, a stem in every cell, of three heights and three greens (4L and 3L bars in open-stud
    # round plates, 4H antennas on round plates), the tallest at the back by the bank, a few dry tan stems among
    # them; one leafy fan of sea grass (30093, dark green) low at the bed's foot. (Sparse 4L bars read as poles,
    # module 1's first look; sea grass fans in dark tan read as coral, its second.)
    stood = {}
    zs = sorted({z for _, z in reeds})
    xs = sorted({x for x, _ in reeds})
    fans = {(xs[1], zs[-1]): 0}
    span = {(x + k, z) for (x, z) in fans for k in range(-1, 3)}
    for (x, z) in sorted(reeds):
        cx, cz = x * STUD + 10, z * STUD + 10
        foot = (Y_WATER + 1) * PLATE                  # the round plate's top: a bar's foot 4 LDU down its open stud
        if (x, z) in fans:
            m.add('85861', lib2.DARK_GREEN, x, Y_WATER, z, note='reed foot')
            m.add_at('30093', lib2.DARK_GREEN, (cx, foot + 4, cz), lib2.yaw(fans[(x, z)]), note='reeds',
                     check=False)
            stood[(x, z)] = lib2.DARK_GREEN
            continue
        if (x, z) in span:
            continue
        r = rng.random()
        back = z == zs[0]
        if r < 0.15:
            m.add('6141', lib2.OLIVE_GREEN, x, Y_WATER, z, note='reed foot')
            m.on_stud('3957a', lib2.TAN, x, Y_WATER + 1, z, note='dry reed')
            stood[(x, z)] = lib2.TAN
        elif back or r < 0.55:
            colour = lib2.DARK_GREEN if rng.random() < 0.6 else lib2.GREEN
            m.add('85861', lib2.DARK_GREEN, x, Y_WATER, z, note='reed foot')
            m.add_at('30374', colour, (cx, foot + 76, cz), lib2.FACE['up'], note='reed', check=False)
            stood[(x, z)] = colour
        else:
            m.add('85861', lib2.DARK_GREEN, x, Y_WATER, z, note='reed foot')
            m.add_at('87994', lib2.OLIVE_GREEN, (cx, foot + 60, cz), lib2.FACE['up'], note='reed', check=False)
            stood[(x, z)] = lib2.OLIVE_GREEN
    return {'tufts': len(tufts) + len(ttufts), 'reeds': set(stood)}


def module1(seed: int = 5) -> tuple:
    """Module 1 alone: the whole hull and its deck (no cabin), the water round it, the staithe, the bank, the reed
    bed, the gangplank."""
    rng = random.Random(seed)
    m = Model('houseboat module 1: hull, water and bank')
    L, ends = FULL_L, ('round', 'round')
    zones = scene_zones(L, ends)
    x0, z0, nx, nz = SCENE
    import gallery
    gallery.big_slab(m, x0, z0, nx, nz, 0, BASE, rng, note='base')
    s = staithe(m, zones, rng)
    b = bank(m, zones, rng)
    wet = {c for c, k in zones.items() if k in ('water', 'reeds')} - b['reeds']
    w = water(m, wet, L, ends, rng)
    hull(m, L, rng, ends)
    d = deck(m, L, None, rng, ends)
    g = gangplank(m)
    return m, {'zones': zones, 'water': w, 'staithe': s, 'deck': d, 'bank': b, 'gangplank': g}


CAB = (7, 22)                         # the whole cabin, 16 long: the fore deck before it, the stern deck after
# Where the openings go. A jamb's 1 x 1 board needs a stud, and the two cells at a wall's corner are a plain 1 x 2
# every other course, so a jamb stands three cells in from a corner at least, and an opening's edges must fall where
# the facing wall's bricks run on (check_design: a line nothing crosses 6 plates is a seam). So: two windows on the
# near side, one on the bank side between them, the hinges' corbels clear of it; one door, at the bow end, onto the
# fore deck and the gangplank (a stern door in line with it left two lines open the walls' height)
WINDOWS = [('front', 11), ('front', 17), ('back', 14)]
DOORS = [('left', 5)]
HINGES = [10, 18]


def module2(seed: int = 7) -> tuple:
    """Module 2 alone: the cabin's walls the whole length on the hull and its deck (no water, bank or roof); the
    walls' bond tried seed by seed until no line stays open (the first seed that leaves no seam)."""
    for s in range(seed, seed + 40):
        rng = random.Random(s)
        m = Model('houseboat module 2: the walls')
        L, ends = FULL_L, ('round', 'round')
        hull(m, L, rng, ends)            # (its water footing is module 1's: alone, its corner plates hang free)
        d = deck(m, L, CAB, rng, ends)
        c = cabin(m, CAB[0], CAB[1], rng, windows=WINDOWS, doors=DOORS, hinges=HINGES)
        if not signalbox.seams(m):
            break
    return m, {'deck': d, 'cabin': c, 'seed': s}


# ---------------------------------------------------------------------------------------------------------------
# Writing

def write(m: Model, path, title: str, motions: list) -> Path:
    return lorry.write(m, path, title, motions)


def lift_lines(m: Model, hinge_top: int, degrees: float = LIFT, seconds: float = 3.0) -> list:
    """"Lift the roof": the roof turned up and back on its hinges, eased."""
    name = 'Lift the roof'
    return [f'0 !BRICKWORKS MOTION "{name}" AFTER "" SECONDS {lib2._num(seconds)}',
            f'0 !BRICKWORKS MOTION_TRACK "{name}" 1 TURN AT 0 JOINT {lorry._ref(m, hinge_top)}',
            f'0 !BRICKWORKS MOTION_KEY "{name}" 1 0 0 EASE',
            f'0 !BRICKWORKS MOTION_KEY "{name}" 1 {lib2._num(seconds)} {lib2._num(degrees)} EASE']


def without(m: Model, idx) -> Model:
    """A copy of m less the parts idx (the roof taken off)."""
    gone = set(idx)
    out = Model(m.name)
    for i, p in enumerate(m.parts):
        if i not in gone:
            out.add_at(p['part'], p['colour'], p['origin'], p['M'], note=p['note'], check=False)
    return out


# ---------------------------------------------------------------------------------------------------------------
# The technique close-up: the bow half

CLOSE_L = 16                          # the close-up's hull: the bow and a length of side, cut square
CLOSE_CAB = (7, 14)                   # its cabin: the fore end wall with the door, one window each side


def closeup(seed: int = 3) -> tuple:
    rng = random.Random(seed)
    m = Model('houseboat close-up')
    L, ends = CLOSE_L, ('round', 'cut')
    x0, xr = CLOSE_CAB
    hcells = hull_cells(L, ends)
    import gallery
    gallery.big_slab(m, -4, -2, L + 6, W + 6, 0, BASE, rng, note='base')
    scene = {(x, z) for x in range(-4, L + 2) for z in range(-2, W + 4)}
    water(m, scene - hcells - footing(L, ends), L, ends, rng)
    hull(m, L, rng, ends)
    inside, furniture, flue = living(m, x0)
    d = deck(m, L, (x0, xr), rng, ends, keep=furniture)
    # one hinge here (the whole has three); the windows a stud apart front and back (in line, their jambs made a
    # line nothing crossed the walls' height)
    hinges = [x0 + 2]
    c = cabin(m, x0, xr, rng, windows=[('front', x0 + 3), ('back', x0 + 4)], doors=[('left', 5)], hinges=hinges)
    roof_at = len(m.parts)
    r = roof(m, x0, xr, rng, hinges=hinges, chimney=flue)
    info = {'deck': d, 'cabin': c, 'roof': r, 'roof_at': roof_at, 'inside': inside}
    return m, info


def report(m: Model, info: dict, name: str) -> None:
    probs = [p for p in m.problems]
    print(f'{name}: {len(m.parts)} parts, {len(probs)} problems')
    for p in probs[:20]:
        print('  ', p)
    print('  seams', signalbox.seams(m)[:6])


def main(argv: list[str]) -> int:
    out = Path(argv[1]) if len(argv) > 1 else Path('.')
    out.mkdir(parents=True, exist_ok=True)
    what = argv[2] if len(argv) > 2 else 'closeup'
    if what == 'module1':
        m, info = module1()
        report(m, info, 'module1')
        print('  shapes', len({p['part'] for p in m.parts}))
        write(m, out / 'module1.ldr', 'Houseboat: hull, water and bank', [])
        return 0
    if what == 'module2':
        m, info = module2()
        report(m, info, 'module2')
        print('  shapes', len({p['part'] for p in m.parts}))
        write(m, out / 'module2.ldr', 'Houseboat: the walls', [])
        return 0
    m, info = closeup()
    report(m, info, 'closeup')
    roof_parts = info['roof']['parts']
    lines = lift_lines(m, info['roof']['hinge_top'])
    write(m, out / 'closeup.ldr', 'Houseboat close-up', lines)
    write(lorry.turned_about_x(m, roof_parts, PIN, STILL * LIFT), out / 'closeup_open.ldr',
          'Houseboat close-up, the roof lifted', [])
    write(lorry.turned_about_x(m, roof_parts, PIN, STILL * LIFT / 2), out / 'closeup_half.ldr',
          'Houseboat close-up, the roof half lifted', [])
    write(without(m, roof_parts), out / 'closeup_off.ldr', 'Houseboat close-up, the roof off', [])
    print('turn_sweep', lorry.turn_sweep(m, roof_parts, PIN, STILL * LIFT)[:6])
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
