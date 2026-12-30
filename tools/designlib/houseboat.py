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
Y_HULL = 2                            # the hull's two courses stand on the base (its top)
Y_DECK = 8                            # the deck's plate (white: its edge is the sheer line); tiles on it to 10
Y_WALL = 10                           # the cabin's walls
COURSES = 3                           # four made a house on a hull (close-up 1): a cabin sits low
Y_BAND = Y_WALL + 3 * COURSES         # 22: the eaves band, three plates (and the hinges' bases)
Y_ROOF = Y_BAND + 3                   # 25: the roof's plate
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
    x0, xr = cab
    yt = Y_DECK + 1
    cells = hull_cells(L, ends)
    plain = {c for c in cells if in_corner(c, L, ends) is None}
    for centre, q in corners(L, ends):
        round_at(m, '30565', LINE, centre, Y_DECK, q, note='deck round')
        round_at(m, '27507', CAP, centre, yt, q, note='gunwale round')
        for part in ('79393', '27925', '25269'):
            round_at(m, part, DECK, centre, yt, q, note='deck round')
    lib2.fill(m, plain, Y_DECK, LINE, rng, kind='plate', along='x', note='deck plate')
    walls = {(x, z) for x in range(x0, xr + 1) for z in (Z0, ZF)} | \
            {(x, z) for x in (x0, xr) for z in range(Z0, ZF + 1)}
    # the corner posts' sills: the two cells under each first-course post (its third cell is the front's or
    # back's board plane, a plank: a sill there showed a white stud at every post's foot, close-up 3)
    posts = {(cx + sx, cz + k) for (cx, sx) in ((x0, -1), (xr, 1)) for (cz, sz) in ((Z0, -1), (ZF, 1))
             for k in (0, sz)}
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
    for c in sorted(walls):
        m.add('3024', WALL, c[0], yt, c[1], note='sill plate')
    for c in sorted(posts):
        m.add('3024', WALL, c[0], yt, c[1], note='post sill')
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

def cabin(m: Model, x0: int, xr: int, rng: random.Random, windows=(), door=None, hinges=()) -> dict:
    """Sand green weatherboard walls round x0..xr x Z0..ZF from Y_WALL, COURSES high, the corner posts painted with
    the boards (white posts read as a zipper up every corner: close-up 1): white-framed 1 x 2 x 2 windows (walls'
    cells (wall, a)) over the first course, a white board under each its sill; a dark red glazed 1 x 2 x 3 door
    (end wall's first cell); the back wall's top course corbelled out a stud under each hinge (x), on the corbel a
    tilting hinge's base; the white eaves band over the walls, a stud proud of the boards on the front and ends.
    Returns the parts' indices by role."""
    holes, out = [], {'windows': [], 'hinges': [], 'band': []}
    for (wall, a) in windows:
        holes.append(lifeboat.Hole(wall, a, a + 1, Y_WALL + 3, Y_WALL + 9, 'window'))
    if door is not None:
        wall, a = door
        holes.append(lifeboat.Hole(wall, a, a + 1, Y_WALL, Y_WALL + 9, 'door'))
    for hx in hinges:
        holes.append(lifeboat.Hole('back', hx, hx + 1, Y_BAND - 3, Y_BAND, 'blocked'))
    sills = {(w, a + k) for (w, a) in windows for k in (0, 1)}

    def special(wall, cell, course):
        # under a window, side-stud 1 x 1s, so its sill board is a piece of its own (not one of the wall's boards).
        # (A straight L post of 2 x 2 corner bricks needs plain corner cells, and 1 x 1s there left each wall a
        # panel of its own, a seam the walls' height: the posts stay lapped, long and short, like a log cabin's)
        return ('87087', WALL, 1) if course == 0 and (wall, cell) in sills else None

    W_, D_ = xr - x0 + 1, ZF - Z0 + 1
    first = len(m.parts)
    mill.clapboard(m, x0, Z0, W_, D_, Y_WALL, COURSES, WALL, WALL, rng, holes=holes, special=special,
                   side_studs=SIDES, board_tiles=BOARDS)
    out['walls'] = list(range(first, len(m.parts)))
    face = {'front': ('+z', 0), 'back': ('-z', 0), 'left': ('-x', 1), 'right': ('+x', 1)}
    for (wall, a) in windows:
        f, spin = face[wall]
        if wall in ('front', 'back'):
            z = ZF if wall == 'front' else Z0
            w = m.add('60592', TRIM, a, Y_WALL + 3, z, 0 if wall == 'front' else 2, note='window')
            sill = ((a * STUD, Y_WALL * PLATE + 4, (ZF + 1) * STUD) if wall == 'front'
                    else (a * STUD, Y_WALL * PLATE + 4, Z0 * STUD - 8))
        else:
            x = x0 if wall == 'left' else xr
            w = m.add('60592', TRIM, x, Y_WALL + 3, a, 3 if wall == 'left' else 1, note='window')
            sill = ((x0 * STUD - 8, Y_WALL * PLATE + 4, a * STUD) if wall == 'left'
                    else ((xr + 1) * STUD, Y_WALL * PLATE + 4, a * STUD))
        detail.put(m, w, '60601', lib2.TRANS_CLEAR, (0, 0, 0), detail.ID, note='window glass')
        m.add_face('3069b', TRIM, f, sill, spin, note='window sill')
        out['windows'].append(w)
    if door is not None:
        wall, a = door
        x = x0 if wall == 'left' else xr
        out['door'] = m.add('33cc01', DOOR, x, Y_WALL, a, 3 if wall == 'left' else 1, note='door')
    for hx in hinges:
        m.add('3003', WALL, hx, Y_BAND - 3, 0, note='hinge corbel')
        m.add('3937', ROOF, hx, Y_BAND, 0, 2, note='roof hinge')
    # the wall plate: a white plate and a tile over the walls (the front and back own the corners in the plates, the
    # ends in the tiles); the roof's rim rests on it and is held by its hinges alone. A stud wide: two studs and the
    # ring outside made a thick white frame round the room seen from above (close-up 2). Nothing in row 0, behind
    # the pin: the roof's back strip dips as it lifts (a band tile there met it at 8 degrees)
    first = len(m.parts)
    for z in (Z0, ZF):
        lib2.run(m, lib2.PLATE1, TRIM, x0, Y_BAND, z, xr - x0 + 1, 'x', rng, note='wall plate')
        lib2.run(m, lib2.TILE1, TRIM, x0 + 1, Y_BAND + 1, z, xr - x0 - 1, 'x', rng, note='wall plate')
    for x in (x0, xr):
        lib2.run(m, lib2.PLATE1, TRIM, x, Y_BAND, Z0 + 1, ZF - Z0 - 1, 'z', rng, note='wall plate')
        lib2.run(m, lib2.TILE1, TRIM, x, Y_BAND + 1, Z0, ZF - Z0 + 1, 'z', rng, note='wall plate')
    # the top course's corner posts (across the ends' lines: mill.clapboard) capped white, the wall plate carried
    # round the corner (their studs stood bare under the eaves: close-up 3); at the back a tile only, under the
    # lid's back strip as it dips
    assert COURSES % 2 == 1
    for (cx, sx) in ((x0, -1), (xr, 1)):
        for (cz, sz) in ((Z0, -1), (ZF, 1)):
            z = min(cz, cz + sz)
            if sz > 0:
                m.add('3023b', TRIM, cx + sx, Y_BAND, z, 1, note='post cap')
                m.add('3069b', TRIM, cx + sx, Y_BAND + 1, z, 1, note='post cap')
            else:
                m.add('3069b', TRIM, cx + sx, Y_BAND, z, 1, note='post cap')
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

def water(m: Model, cells: set, hull: set, L: int, ends: tuple, rng: random.Random) -> dict:
    """The base (two woven plates) under cells and calm water on it: tiles along x, graded by distance from the
    hull (WATER), a few long thin streaks of the next shade. Cells the hull's round only partly covers stay bare."""
    lib2.woven(m, cells, 0, BASE, rng, note='base')
    free = {c for c in cells if c not in hull or outside_round(c, L, ends)}
    hx = [c[0] for c in hull]
    hz = [c[1] for c in hull]

    def dist(c):
        dx = max(min(hx) - c[0], 0, c[0] - max(hx))
        dz = max(min(hz) - c[1], 0, c[1] - max(hz))
        return max(dx, dz)

    band = {}
    for c in free:
        d = dist(c)
        band[c] = 0 if d <= 2 else (1 if d <= 5 else 2)
    left = set(free)
    # streaks: a run of the next shade along x, 4 to 7 long, one cell wide
    for c in sorted(free):
        if c in left and rng.random() < 0.035:
            k = band[c]
            n = rng.randint(4, 7)
            run = [(c[0] + i, c[1]) for i in range(n)]
            if all(r in left and band[r] == k for r in run):
                lib2.run(m, lib2.TILE1, STREAK[k], c[0], Y_HULL, c[1], n, 'x', rng, note='water streak')
                left -= set(run)
    for k in range(3):
        lib2.fill(m, {c for c in left if band[c] == k}, Y_HULL, WATER[k], rng, kind='tile', along='x',
                  note='water')
    wedges = wedge_tiles(m, cells, hull, L, ends)
    return {'free': free, 'wedges': wedges}


def _clear_of_round(points: list, centre: tuple) -> bool:
    return all(math.hypot(p[0] - centre[0], p[1] - centre[1]) >= R * STUD - 1.0 for p in points)


def wedge_tiles(m: Model, cells: set, hull: set, L: int, ends: tuple) -> int:
    """The cells a rounded corner's arc only partly covers, whose base stud stands outside the arc (it showed as a
    dark notch at the waterline: close-up 1): a 1 x 1 round tile on the stud where it keeps off the arc, else a
    1 x 1 quarter-round tile turned so its round faces the arc. Returns how many."""
    n = 0
    for c in sorted(cells & hull):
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
            m.add('98138', WATER[0], c[0], Y_HULL, c[1], note='water by the bow')
            n += 1
            continue
        # the quarter round: its arc's centre at the cell's corner away from the hull's round
        for sx in (-1, 1):
            for sz in (-1, 1):
                corner = (c[0] * STUD + (STUD if sx < 0 else 0), c[1] * STUD + (STUD if sz < 0 else 0))
                pts = [(corner[0] + sx * 20 * math.cos(a / 16 * math.pi / 2),
                        corner[1] + sz * 20 * math.sin(a / 16 * math.pi / 2)) for a in range(17)] + [corner]
                if _clear_of_round(pts, centre):
                    round_at(m, '25269', WATER[0], ((corner[0]) / STUD, corner[1] / STUD), Y_HULL, (sx, sz),
                             note='water by the bow')
                    n += 1
                    break
            else:
                continue
            break
    return n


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
    scene = {(x, z) for x in range(-3, L + 2) for z in range(-2, W + 4)}
    water(m, scene, hcells, L, ends, rng)
    hull(m, L, rng, ends)
    inside, furniture, flue = living(m, x0)
    d = deck(m, L, (x0, xr), rng, ends, keep=furniture)
    # one hinge here (the whole has three); the windows a stud apart front and back (in line, their jambs made a
    # line nothing crossed the walls' height)
    hinges = [x0 + 1]
    c = cabin(m, x0, xr, rng, windows=[('front', x0 + 3), ('back', x0 + 4)], door=('left', 6), hinges=hinges)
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
