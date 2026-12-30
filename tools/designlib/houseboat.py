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
DOOR = 191                            # bright light orange (dark red was a sliver in shadow by the roof: critic r4)
IRON = lib2.BLACK
BASE = lib2.DARK_BLUE
SAND_BLUE = 379
# graded from the hull out, each with its streak shade: dark azure by the hull read as a swimming pool (close-up 1)
WATER = (lib2.BLUE, lib2.DARK_BLUE, lib2.DARK_BLUE)
STREAK = (lib2.DARK_AZURE, lib2.BLUE, SAND_BLUE)
CEILING = lib2.WHITE                  # inverted tiles under the roof's plate: the lid's underside, seen when lifted
BEAM = lib2.REDDISH_BROWN             # the ceiling's beams
STONE = lib2.DARK_TAN                 # the bank's land-side face
STONES = (STONE, STONE, lib2.LBG, lib2.DBG)   # its stones' tones, mixed

W = 12                                # the hull's beam (studs)
R = 4                                 # the bow's and stern's corner radius (studs)
Y_HULL = 3                            # the hull's two courses stand on its footing plates (the water's level)
Y_DECK = 9                            # the deck's plate (white: its edge is the sheer line); tiles on it to 11
Y_WALL = 11                           # the cabin's walls
LAYERS = 12                           # the walls' boards, a plate each (four courses made a house on a hull:
                                      # close-up 1; three boards a brick each read as a log cabin: module 2's look;
                                      # at ten the man on deck stood as tall as the walls, a box, not a home)
Y_BAND = Y_WALL + LAYERS              # 23: the white wall plate, one tile
Y_ROOF = Y_BAND + 2                   # 25: the roof's plate (its ceiling's inverted tiles on the wall plate)
Y_HINGE = Y_ROOF - 3                  # 22: the hinges' bases, on corbels out of the back wall's top
CORBELS = range(LAYERS - 4, LAYERS - 1)   # the back wall's boards the hinges' corbels take (the base on them)
Z0, ZF = 1, W - 2                     # the cabin's back and front walls (rows)
PIN = (Y_HINGE * PLATE + 14, 10)      # the roof's hinge pin (y, z LDU): 14 over the bases' feet, row 0's middle
# the roof lifted, degrees, as the app's hinge counts them (the app's -105 pressed the roof into the band: close-up
# 2's play_motion); the stills turn the other sense about x (lorry.turned_about_x: STILL = -1). At 100 and 105 the
# roof's plate behind the pin ran 1.9 and 2.9 LDU into the hinge's base (audit); at 85, 90 and 95 nothing meets.
LIFT = 95.0
STILL = -1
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


BAND_BELOW = (6, 6, 6, 4, 1)          # the base's two layers: bands across, the upper's lines off the lower's
BAND_ABOVE = (1, 6, 6, 6, 4)


def slab(m: Model, x0: int, z0: int, nx: int, nz: int, rng: random.Random) -> None:
    """The base: two layers of the biggest plates, each in bands across the width (BAND_BELOW, BAND_ABOVE), the
    upper's band lines a stud or more off the lower's and every joint off the joints of the band under it, so every
    plate crosses two or more below (a 2-wide tie layer took 50-odd plates of the build's 1100)."""
    import gallery
    tables = {6: gallery.PLATE6, 4: gallery.PLATE4, 2: gallery.PLATE2, 1: lib2.PLATE1}
    under = {}
    for y, bands in ((0, BAND_BELOW), (1, BAND_ABOVE)):
        z = z0
        for dep in bands:
            table = tables[dep]
            avoid = set().union(*(under.get(zz, set()) for zz in range(z, z + dep)))
            pieces = lib2.split(nx, lib2.lengths(table, BASE), rng, avoid={j - x0 for j in avoid})
            at = x0
            for k in pieces:
                m.add(table[k], BASE, at, y, z, 0, note='base')
                at += k
            if y == 0:
                for zz in range(z, z + dep):
                    under[zz] = lib2.joints_of(pieces, x0)
            z += dep
    assert sum(BAND_BELOW) == nz == sum(BAND_ABOVE)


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

FENDER_X = (9, 15, 21)                # the water side's tyre fenders (critic r1: about 28 studs of blank dark green)
LIFE_RING = ('front', 14, 6)          # a life ring on the cabin's water side between its windows (wall, cell, layer)
TROUGHS = (9, 16)                     # window boxes on the gunwale under the near windows (their low x, 1 x 4)


def fenders(m: Model) -> list:
    """Old tyres hung on the hull's water side as fenders, as on a working barge: a black 2 x 2 round tile with a
    hole, its hole on the side stud of a dark green 1 x 1 brick in the top course."""
    out = []
    y = Y_HULL + 3
    for x in FENDER_X:
        out.append(m.add('87087', HULL, x, y, W - 1, 0, note='fender brick'))
        out.append(side_tile(m, '15535', IRON, x, y, W * STUD, note='fender'))
    return out


def side_tile(m: Model, part: str, colour: int, x: int, y: int, face_z: float, note: str = '') -> int:
    """A round tile on the side stud of a 1 x 1 brick (87087) at cell x, course y, whose studded face is at z face_z
    (LDU, the +z side): the tile's top out, its underside on the face. (FACE names where a tile's top looks: with
    '-z' its top lay on the face and its hole looked out, and Tested read it as falling; and the side stud stands
    10 LDU under the brick's top, not at its middle.)"""
    return m.add_at(part, colour, ((x + 0.5) * STUD, (y + 3) * PLATE - 10, face_z + PLATE), lib2.FACE['+z'],
                    note=note)


def hull(m: Model, L: int, rng: random.Random, ends=('round', 'round'), fender_x=()) -> None:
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
            # (the water side's top course leaves the fenders' cells to their side-stud bricks: fenders)
            skip = set(fender_x) if (c == 1 and z == W - 1) else set()
            joints = set()
            for seg in lib2._segments([x for x in range(xa, xb + 1) if x not in skip]):
                joints |= lib2.run(m, lib2.BRICK1, HULL, seg[0], y, z, len(seg), 'x', rng,
                                   avoid=prev.get(z, set()), note='hull side') | {seg[0], seg[-1] + 1}
            prev[z] = joints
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


def deck(m: Model, L: int, cab: tuple, rng: random.Random, ends=('round', 'round'), keep=frozenset(),
         bulwark: bool = False) -> dict:
    """The deck's white plate over the whole hull (its edge the sheer line), 4 x 4 corner-round plates at the
    corners; on it at Y_DECK + 1: the gunwale's reddish brown tiles round the rim (corner-round tiles at the
    corners), dark tan planks along x on the decks, the cabin's sill plates under its walls and posts, its floor's
    tiles inside (less keep: furniture's cells). Returns the cell sets."""
    x0, xr = cab if cab is not None else (L, L - 1)       # no cabin: no walls, posts or room
    yt = Y_DECK + 1
    # the sheer rising to the bow on the water side: a 4 x 1 curved slope on a plate from the gunwale up to the
    # bulwark's cap (the bulwark began with a square step: critic r3. The far side's gangplank lands there)
    rise = {(R + i, W - 1) for i in range(4)} if bulwark else set()
    keep = set(keep) | rise
    cells = hull_cells(L, ends)
    plain = {c for c in cells if in_corner(c, L, ends) is None}
    for centre, q in corners(L, ends):
        round_at(m, '30565', LINE, centre, Y_DECK, q, note='deck round')
        if bulwark and q[0] < 0:
            # the bow's bulwark: the hull's round carried a brick over the deck, capped (critic r1: both ends the
            # same round with a level sheer read as a bathtub; a barge's bow stands higher than its waist)
            round_at(m, '48092', HULL, centre, yt, q, note='bow bulwark')
            round_at(m, '27507', CAP, centre, yt + 3, q, note='bow bulwark cap')
        else:
            round_at(m, '27507', CAP, centre, yt, q, note='gunwale round')
        for part in ('79393', '27925', '25269'):
            round_at(m, part, DECK, centre, yt, q, note='deck round')
    lib2.fill(m, plain, Y_DECK, LINE, rng, kind='plate', along='x', note='deck plate')
    walls = ({(x, z) for x in range(x0, xr + 1) for z in (Z0, ZF)} |
             {(x, z) for x in (x0, xr) for z in range(Z0, ZF + 1)}) if cab is not None else set()
    posts = set()                     # (the corner posts stand in the walls' corner cells)
    inside = {(x, z) for x in range(x0 + 1, xr) for z in range(Z0 + 1, ZF)}
    # (less keep: the window boxes stand on the gunwale's row)
    rim = {c for c in plain if c[1] in (0, W - 1) or (c[0] in (0, L - 1))} - posts - set(keep)
    if ends[1] != 'round':
        rim = ({c for c in rim if c[0] != L - 1} | {(L - 1, z) for z in range(W)}) - posts
    for z in (0, W - 1):
        row = sorted(c[0] for c in rim if c[1] == z)
        for seg in lib2._segments(row):
            lib2.run(m, lib2.TILE1, CAP, seg[0], yt, z, len(seg), 'x', rng, note='gunwale')
    if rise:
        m.add('3710', CAP, R, yt, W - 1, 0, note='sheer rise')
        m.add('61678', CAP, R, yt + 1, W - 1, 1, note='sheer rise')       # (turned 1: its high end to the bow)
    for x in (0, L - 1):
        col = sorted(c[1] for c in rim if c[0] == x and c[1] not in (0, W - 1))
        if bulwark and x == 0:
            # across the bow between its rounds: a brick, two black bitts on it for the mooring line, capped
            m.add(lib2.BRICK1[len(col)], HULL, 0, yt, col[0], 1, note='bow bulwark')
            for z in col:
                if z in (col[0], col[-1]):
                    m.add('3070b', CAP, 0, yt + 3, z, note='bow bulwark cap')
                else:
                    m.add('3062b', IRON, 0, yt + 3, z, note='bitt')
                    m.on_stud('98138', IRON, 0, yt + 6, z, note='bitt cap')
            continue
        for seg in lib2._segments(col):
            lib2.run(m, lib2.TILE1, CAP, x, yt, seg[0], len(seg), 'z', rng, note='gunwale')
    # the sills in runs round the walls, a pinwheel: each owns one corner (the back row the bow's, the stern's column
    # the back's, the front row the stern's, the bow's column the front's), so each line between a corner post and
    # the boards beside it is crossed here, under the walls (1 x 1s crossed no line in the deck's layer)
    if cab is not None:
        lib2.run(m, lib2.PLATE1, WALL, x0, yt, Z0, xr - x0, 'x', rng, avoid={x0 + 1}, note='sill plate')
        lib2.run(m, lib2.PLATE1, WALL, x0 + 1, yt, ZF, xr - x0, 'x', rng, avoid={xr}, note='sill plate')
        lib2.run(m, lib2.PLATE1, WALL, xr, yt, Z0, ZF - Z0, 'z', rng, avoid={Z0 + 1}, note='sill plate')
        lib2.run(m, lib2.PLATE1, WALL, x0, yt, Z0 + 1, ZF - Z0, 'z', rng, avoid={ZF}, note='sill plate')
    floor = inside - set(keep)
    lib2.fill(m, floor, yt, FLOOR, rng, kind='tile', along='x', note='floor',
              table=[(1, 6, '6636'), (1, 4, '2431'), (1, 3, '63864'), (1, 2, '3069b'), (1, 1, '3070b')])
    decks = plain - rim - walls - posts - inside - set(keep)
    for z in sorted({c[1] for c in decks}):
        for seg in lib2._segments(sorted(c[0] for c in decks if c[1] == z)):
            lib2.run(m, lib2.TILE1, DECK, seg[0], yt, z, len(seg), 'x', rng, note='deck plank')
    return {'cells': cells, 'rim': rim, 'walls': walls, 'posts': posts, 'inside': inside, 'decks': decks}


# ---------------------------------------------------------------------------------------------------------------
# The cabin

def wall_line(w: str, x0: int, xr: int) -> tuple:
    """A wall's cells along its length (lo, hi), its fixed row or column, and whether it runs along x."""
    if w in ('front', 'back'):
        return x0, xr, (ZF if w == 'front' else Z0), True
    return Z0, ZF, (x0 if w == 'left' else xr), False


SILL = 2                              # a window's sill's board (from the wall's foot), its frame over it
STUB_X, STUB_Z = (4, 9), (3, 8)       # the boards that turn in a stud at the inside corners (see cabin)
# a window's frame and glass by wall: 2 wide and 3 high on the long sides, 2 high in the stern's end (module 2's
# look: at 1 x 1 they were too small for a home)
FRAME = {'front': ('60593', '60602', 9), 'back': ('60593', '60602', 9), 'left': ('60592', '60601', 6),
         'right': ('60592', '60601', 6)}


def cabin(m: Model, x0: int, xr: int, rng: random.Random, windows=(), doors=(), hinges=(), ring=None) -> dict:
    """Weatherboarded walls round x0..xr x Z0..ZF from Y_WALL: LAYERS boards up the wall, a 1-wide sand green plate
    each, every board's joints off the one under's, so each wall reads as fine lapped boarding with a shadow line
    a plate apart (module 2's look: tiles a brick apart on side studs read as a log cabin, stood proud of the posts
    and left the windows deep holes; log bricks run their logs upright, a palisade). The wall one stud thick and
    flush, so its white trim stands clean in it: at each corner a white 1 x 1 post the walls' height the boards of
    both faces finish against; each window a white 1 x 2 x 2 frame with its glass, on a white 1 x 4 sill board;
    the door's frame. Nothing crosses the line between a post and the boards beside it, so check_design would read
    it as a seam the walls' height: at the inside corners the boards next to each post turn in a stud (an end
    wall's first board in layer STUB_X, a side wall's in STUB_Z), unseen inside, crossing it. The back wall
    corbelled out a stud under each hinge (x) in its top three boards, the hinge's base on it. Over the walls the
    white wall plate, one 1-wide plate. Returns the parts by role."""
    out = {'windows': [], 'doors': [], 'hinges': [], 'band': [], 'posts': [], 'sills': [], 'open': {}}
    holes, sills = {}, {}
    for (wall, a) in windows:
        for k in (0, 1):
            holes.setdefault((wall, a + k), set()).update(range(SILL + 1, SILL + 1 + FRAME[wall][2]))
        # (the frame's width: a 1 x 4 sill a stud past each side read as a loose white dash under the window, the
        # lead's look at the joined build)
        for k in (0, 1):
            sills.setdefault((wall, a + k), set()).add(SILL)
    for (wall, a) in doors:
        for k in (0, 1):
            holes.setdefault((wall, a + k), set()).update(range(9))
    for hx in hinges:
        for k in (0, 1):
            holes.setdefault(('back', hx + k), set()).update(CORBELS)
    if ring is not None:
        holes.setdefault(ring[:2], set()).update(range(ring[2], ring[2] + 3))
    facing = {'front': 'back', 'back': 'front', 'left': 'right', 'right': 'left'}
    first = len(m.parts)
    prev = {w: set() for w in facing}
    for k in range(LAYERS):
        yy = Y_WALL + k
        laid = {}
        for w in ('front', 'back', 'left', 'right'):
            lo, hi, fixed, along_x = wall_line(w, x0, xr)
            cells = [cc for cc in range(lo + 1, hi) if k not in holes.get((w, cc), ())
                     and k not in sills.get((w, cc), ())]
            stubs = []
            if (k in STUB_X and not along_x) or (k in STUB_Z and along_x):
                stubs = [lo + 1, hi - 1]
                cells = [cc for cc in cells if cc not in stubs]
            # joints off the board under's (the bond) and off the lines the facing wall left open in this layer
            # (its joints and its openings' edges): what the facing wall spans, nothing here need
            avoid = prev[w] | laid.get(facing[w], set())
            joints = set()
            for seg in lib2._segments(cells):
                if along_x:
                    j = lib2.run(m, lib2.PLATE1, WALL, seg[0], yy, fixed, len(seg), 'x', rng, avoid=avoid,
                                 note='board')
                else:
                    j = lib2.run(m, lib2.PLATE1, WALL, fixed, yy, seg[0], len(seg), 'z', rng, avoid=avoid,
                                 note='board')
                joints |= j | {seg[0], seg[-1] + 1}
            for cc in stubs:
                if along_x:
                    m.add('3023b', WALL, cc, yy, min(fixed, fixed + (1 if w == 'back' else -1)), 1,
                          note='board (turns in)')
                else:
                    m.add('3023b', WALL, min(fixed, fixed + (1 if w == 'left' else -1)), yy, cc, 0,
                          note='board (turns in)')
                joints |= {cc, cc + 1}
            for seg in lib2._segments([cc for cc in range(lo + 1, hi) if k in sills.get((w, cc), ())]):
                n0 = len(m.parts)
                if along_x:
                    j = lib2.run(m, lib2.PLATE1, TRIM, seg[0], yy, fixed, len(seg), 'x', rng, note='sill')
                else:
                    j = lib2.run(m, lib2.PLATE1, TRIM, fixed, yy, seg[0], len(seg), 'z', rng, note='sill')
                out['sills'] += list(range(n0, len(m.parts)))
                joints |= j | {seg[0], seg[-1] + 1}
            prev[w] = joints
            laid[w] = joints
            out['open'][(w, k)] = joints
    out['walls'] = list(range(first, len(m.parts)))
    if ring is not None:
        # a life ring on the wall: a white round tile with a hole on the side stud of a sand green 1 x 1 brick
        # standing in for three boards (critic r1 and r2: no life ring read anywhere)
        w, a, k = ring
        out['ring'] = [m.add('87087', WALL, a, Y_WALL + k, ZF, 0, note='life ring brick'),
                       side_tile(m, '15535', lib2.WHITE, a, Y_WALL + k, (ZF + 1) * STUD, note='life ring')]
    # the corner posts: white 1 x 1 bricks, a plate on top, at each corner cell the walls' height
    for cx in (x0, xr):
        for cz in (Z0, ZF):
            for k in range(0, LAYERS - 1, 3):
                out['posts'].append(m.add('3005', TRIM, cx, Y_WALL + k, cz, note='corner post'))
            if LAYERS % 3:
                out['posts'].append(m.add('3024', TRIM, cx, Y_WALL + LAYERS - 1, cz, note='corner post'))
    # the openings' frames and glass, the doors
    for (wall, a) in windows:
        y = Y_WALL + SILL + 1
        frame, glass, _ = FRAME[wall]
        if wall in ('front', 'back'):
            w = m.add(frame, TRIM, a, y, ZF if wall == 'front' else Z0, 0 if wall == 'front' else 2,
                      note='window')
        else:
            w = m.add(frame, TRIM, x0 if wall == 'left' else xr, y, a, 3 if wall == 'left' else 1,
                      note='window')
        # (clear glass over the dark room read as black slots, critic r2 and r3; trans light blue there read as
        # azure linings that match nothing, critic r4: clear, with the window boxes under them)
        detail.put(m, w, glass, lib2.TRANS_CLEAR, (0, 0, 0), detail.ID, note='window glass')
        out['windows'].append(w)
    for (wall, a) in doors:
        x = x0 if wall == 'left' else xr
        out['doors'].append(m.add('33cc01', DOOR, x, Y_WALL, a, 3 if wall == 'left' else 1, note='door'))
    # the hinges' corbels: three 2 x 2 plates in the back wall's top boards, a stud out (boards on the outside too)
    for hx in hinges:
        for k in CORBELS:
            m.add('3022', WALL, hx, Y_WALL + k, 0, note='hinge corbel')
        # (in the walls' colour: dark red and black hinges read as loose bits at the back: close-up 3's look)
        out['hinges'].append(m.add('3937', WALL, hx, Y_HINGE, 0, 2, note='roof hinge'))
    # the wall plate: one white tile over the walls and the posts, a thin line (a plate's studs showed as a white
    # rim of studs with the roof up, and read as a double slab under it: module 2's look)
    first = len(m.parts)
    for z in (Z0, ZF):
        lib2.run(m, lib2.TILE1, TRIM, x0, Y_BAND, z, xr - x0 + 1, 'x', rng, note='wall plate')
    for x in (x0, xr):
        lib2.run(m, lib2.TILE1, TRIM, x, Y_BAND, Z0 + 1, ZF - Z0 - 1, 'z', rng, note='wall plate')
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
        m.add('3938', WALL, hx, Y_HINGE + 1, 0, 2, note='roof hinge top', check=False)
    xa, xb = x0 - 1, xr + 1
    n = xb - xa + 1
    if n % 2:
        raise ValueError('the roof is laid in 2-wide slopes: its length must be even')
    slope_joints = {xa + 2 * k for k in range(n // 2 + 1)}
    # its plate in rows a stud off the ceiling's tiles' (1 wide at the eaves, 2 wide between), so each layer
    # crosses the lines the other leaves (rows over the tiles' rows left a line the room's length: a seam)
    lib2.run(m, lib2.PLATE1, ROOF, xa, Y_ROOF, 0, n, 'x', rng, avoid=slope_joints, note='roof plate')
    for z in range(1, W - 1, 2):
        lib2.run(m, lib2.PLATE2, ROOF, xa, Y_ROOF, z, n, 'x', rng, avoid=slope_joints, note='roof plate')
    lib2.run(m, lib2.PLATE1, ROOF, xa, Y_ROOF, W - 1, n, 'x', rng, avoid=slope_joints, note='roof plate')
    # its underside finished in inverted tiles: white over the room (the ceiling), dark red over the walls and eaves,
    # the rim resting on the wall plate (the lid lifted showed a field of tubes: close-up 1); none over a hinge's top
    for x in range(xa, xb + 1, 2):
        for z in range(0, W, 2):
            if z == 0 and (any(hx + i in (x, x + 1) for hx in hinges for i in (0, 1)) or x in (xa, xb - 1)):
                continue                  # a hinge's top; the back corner posts the lid's back edge dips to
            room = x0 < x and x + 1 < xr and Z0 < z and z + 1 < ZF
            # every third pair of columns reddish brown, beams across the room (one flat white board dominated
            # the open view: the lead's look at the joined build)
            colour = (BEAM if (x - xa) // 2 % 3 == 1 else CEILING) if room else ROOF
            m.add('11203', colour, x, Y_ROOF - 1, z, note='ceiling' if room else 'eaves')
    for x in range(xa, xb + 1, 2):
        m.add('44126', ROOF, x, Y_ROOF + 1, 6, 0, note='roof slope')
        m.add('44126', ROOF, x, Y_ROOF + 1, 0, 2, note='roof slope')
    # the crown: a 4 x 1 double curved slope across it each column, so the roof is one curve from eave to eave (tiles
    # on the slopes' flat tops stood a plate proud of them, a step each side: close-up 3's look); at the chimney's
    # column the curve's ends in cheese slopes, the pot in the middle on a 1 x 1 plate and tile beside it
    yc = Y_ROOF + 4
    out = {}
    cx, cz = chimney if chimney is not None else (None, None)
    # The end columns closed the same way: the double curve's hollow end showed the slopes' studs in a dark slot at
    # each end of the crown (the joined look's end wall)
    for x in range(xa, xb + 1):
        if x != cx and x not in (xa, xb):
            m.add('93273', ROOF, x, yc, 4, 0, note='roof crown')
            continue
        m.add('54200', ROOF, x, yc, 4, 2, note='roof crown')
        m.add('54200', ROOF, x, yc, 7, 0, note='roof crown')
        for z in (5, 6):
            if x == xa:
                # the roof garden at the bow end of the crown: two terracotta pots, leaves and a flower
                m.add('3024', ROOF, x, yc, z, note='roof crown')
                m.add('3062b', lib2.DARK_ORANGE, x, yc + 1, z, note='roof pot')
                if z == 5:
                    m.on_stud('32607', lib2.DARK_GREEN, x, yc + 4, z, 180, note='roof plant')
                else:
                    m.on_stud('24866', lib2.YELLOW, x, yc + 4, z, note='roof flower')
            elif x == xb and z == 5:
                # a radio aerial at the stern end (critic r3: the roof the largest surface and featureless)
                m.add('3024', ROOF, x, yc, z, note='roof crown')
                m.add('3957a', IRON, x, yc + 1, z, note='aerial')
            elif x != cx or z != cz:
                m.add('3024', ROOF, x, yc, z, note='roof crown')
                m.add('3070b', ROOF, x, yc + 1, z, note='roof crown')
        if x == cx:
            out['chimney'] = chimney_pot(m, cx, yc, cz)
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
    m.add('3022', lib2.LBG, x, y, z, note='hearth')     # (dark grey, the stove sank into its corner: critic r3)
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
    """Split logs stacked by the stove: two log bricks along x, one on the other."""
    first = len(m.parts)
    y = Y_DECK + 1
    m.add('3023b', DECK, x, y, z, 0, note='log store')
    m.add('30136', lib2.REDDISH_BROWN, x, y + 1, z, 0, note='logs')
    m.add('30136', lib2.DARK_BROWN, x, y + 4, z, 0, note='logs')
    return list(range(first, len(m.parts)))


def interior(m: Model, x0: int, xr: int) -> tuple:
    """The rooms inside, bow to stern, every piece standing on the deck plate's studs (the floor's tiles left out
    under it). The sitting room inside the bow door: the stove against the end wall, its flue to the ceiling, logs
    by it, an armchair facing the fire, a rug, a round table with a cup and a stool, a doormat. The galley along
    the bank side: a white counter with a hob, a sink's grille and a kettle, a shelf of jars over it. A bench
    under the near side between the windows, a lamp on it. The cabin at the stern: a bed against the end wall
    (headboard, sheet, pillow, a quilt), a bedside table and its lamp, a chest under the window with a pot plant,
    a rug. Clear of the boards that turn in at the inside corners (cabin's STUB_X and STUB_Z layers). Returns
    (part indices, the cells they stand on, the flue's cell)."""
    first = len(m.parts)
    y = Y_DECK + 1
    cells = set()

    def at(part, colour, x, yy, z, rot=0, note='', foot=None):
        i = m.add(part, colour, x, yy, z, rot, note=note)
        if yy == y:
            p = m.parts[i]
            cells.update((cx, cz) for cx in range(round(p['lo'][0] / STUD), round(p['hi'][0] / STUD))
                         for cz in range(round(p['lo'][2] / STUD), round(p['hi'][2] / STUD)))
        return i

    def cell(x, z):
        cells.add((x, z))

    # The rooms run bow to stern: the bedroom inside the bow door, the galley, the sitting room at the stern end,
    # where the Hero looks in over the near wall with the roof up (module 2's look: the stove, chair and table at
    # the bow end hid behind the near walls). The inside corners keep low: the boards turning in there (STUB_X,
    # STUB_Z) take their cells at layers 3, 4 and 8.
    # -- the bedroom: the bed along the far wall, its head to the bow; a cubby with its door for a bedside cabinet
    # (on a jumper: its floor takes one stud in its middle) and a lamp; a chest of drawers between the near
    # windows; a rug; the door mat inside the door
    at('3004', lib2.REDDISH_BROWN, x0 + 1, y, 2, 1, note='headboard')
    at('3001', lib2.REDDISH_BROWN, x0 + 2, y, 2, 0, note='bed')
    m.add('3020', lib2.WHITE, x0 + 2, y + 3, 2, 0, note='sheet')
    m.add('3069b', lib2.WHITE, x0 + 2, y + 4, 2, 1, note='pillow')
    # (dark red, the bed read as a red patch: critic r2)
    m.add('26603', SHALLOW, x0 + 3, y + 4, 2, 0, note='quilt')
    at('87580', detail.col('87580', lib2.DARK_TAN, lib2.TAN), x0 + 1, y, 4, note='cabinet foot')
    cab = m.add('4345b', detail.col('4345b', lib2.REDDISH_BROWN, lib2.WHITE), x0 + 1, y + 1, 4,
                note='bedside cabinet')
    detail.put(m, cab, '4346', lib2.TAN, (0, 0, 0), detail.ID, note='cabinet door')
    cell(x0 + 2, 4)
    m.add('3062b', lib2.TRANS_YELLOW, x0 + 2, y + 7, 4, note='bedside lamp')
    m.on_stud('4073', lib2.WHITE, x0 + 2, y + 10, 4, note='lamp shade')
    at('87079', SAND_BLUE, x0 + 3, y, 5, 0, note='rug')
    at('3069b', lib2.DARK_RED, x0 + 1, y, 6, 1, note='door mat')
    cells.update((x0 + 5 + i, 8 + k) for i in range(3) for k in range(2))
    ch = m.add('92410', lib2.REDDISH_BROWN, x0 + 5, y, 8, 2, note='chest of drawers')
    for pos in detail.DRAWERS:
        detail.put(m, ch, '4536', lib2.TAN, pos, detail.ID, note='drawer')
    m.add('3021', lib2.DARK_BROWN, x0 + 5, y + 6, 8, 0, note='chest top')
    m.on_stud('95228', lib2.TRANS_CLEAR, x0 + 5, y + 7, 9, note='vase', check=False)
    # (a lantern here stood on nothing it holds to: Tested lifted it off; the pan on the hob and the cat likewise)
    # -- the galley along the far wall between its windows: a cupboard with two drawers under a white worktop, the
    # hob and a kettle, the sink's grille, a pan and a bottle of oil
    gx = x0 + 6
    cells.update((gx + i, 2 + k) for i in range(3) for k in range(2))
    gc = m.add('92410', lib2.WHITE, gx, y, 2, 0, note='galley cupboard')
    for pos in detail.DRAWERS:
        detail.put(m, gc, '4536', lib2.MEDIUM_NOUGAT, pos, detail.ID, note='galley drawer')
    m.add('3021', lib2.WHITE, gx, y + 6, 2, 0, note='worktop')
    m.add('6141', IRON, gx, y + 7, 2, note='hob')
    m.add('3062b', lib2.DBG, gx, y + 8, 2, note='kettle')
    m.on_stud('4073', lib2.BLACK, gx, y + 11, 2, note='kettle lid')
    m.add('2412b', lib2.LBG, gx + 1, y + 7, 3, 0, note='sink')
    m.add('4599b', lib2.PEARL_GOLD, gx + 1, y + 7, 2, 2, note='tap', check=False)   # (its spout over the sink)
    m.on_stud('95228', detail.col('95228', 34, lib2.TRANS_CLEAR), gx + 2, y + 7, 2, note='oil', check=False)
    # -- the sitting room at the stern: the stove against the end wall, its flue up to the chimney under the crown,
    # logs by it; an armchair facing the fire; a round table with the teapot; a rug and the cat on it
    sx = xr - 2
    flue = (sx + 1, 5)
    stove(m, sx, 4, flue)
    cells |= {(sx + i, 4 + k) for i in (0, 1) for k in (0, 1)}
    log_store(m, sx - 1, 2)
    cells |= {(sx - 1, 2), (sx, 2)}
    # (dark red, it merged with the stove end's browns: critic r2)
    at('4079', lib2.DARK_ORANGE, sx - 3, y, 4, 1, note='armchair')
    at('3062b', lib2.REDDISH_BROWN, sx - 3, y, 3, note='table leg')
    m.add('3062b', lib2.REDDISH_BROWN, sx - 3, y + 3, 3, note='table leg')
    m.on_stud('18674', DECK, sx - 3, y + 6, 3, note='table top')
    m.on_stud('23986', lib2.WHITE, sx - 3, y + 7, 3, note='teapot', check=False)
    at('87079', lib2.DARK_RED, sx - 2, y, 7, 0, note='rug')
    # a standard lamp by the armchair's corner: a black stem, a tan cone for its shade (beside the chair's arm it ran
    # 1.7 LDU into the seat: Tested)
    at('3062b', lib2.BLACK, sx - 4, y, 6, note='standard lamp')
    m.add('3062b', lib2.BLACK, sx - 4, y + 3, 6, note='standard lamp')
    m.add('4589', lib2.TAN, sx - 4, y + 6, 6, note='lamp shade')
    # a pot of flowers in the near corner by the stern window (a cell off the corner, whose boards turn in); a
    # low flower (a stem of three ran into the wall's boards)
    at('3062b', lib2.DARK_ORANGE, sx, y, 9, note='flower pot')
    m.on_stud('24866', lib2.RED, sx, y + 3, 9, note='flowers')
    # a bench under the near windows' middle, a cushion, a lamp at its end
    bx = x0 + 9
    at('3622', lib2.REDDISH_BROWN, bx, y, 9, 0, note='bench')
    m.add('3069b', lib2.DARK_RED, bx, y + 3, 9, 0, note='cushion')
    # pot plants in the near windows, seen through the glass (dark empty openings read as no one lives there: the
    # lead's look at the joined build): one on the bench's end, one on a stand by the bedroom's window; the leaves
    # turned into the room, off the wall
    m.add('3062b', lib2.DARK_ORANGE, bx + 2, y + 3, 9, note='window plant pot')
    m.on_stud('32607', lib2.GREEN, bx + 2, y + 6, 9, 180, note='window plant')
    at('3062b', lib2.REDDISH_BROWN, x0 + 4, y, 9, note='plant stand')
    m.add('3062b', lib2.DARK_ORANGE, x0 + 4, y + 3, 9, note='window plant pot')
    m.on_stud('32607', lib2.GREEN, x0 + 4, y + 6, 9, 180, note='window plant')
    return list(range(first, len(m.parts))), cells, flue


# ---------------------------------------------------------------------------------------------------------------
# Out on deck

FISHER = (24, 9)                      # the fisherman's feet (x, x + 1 along x, row z) on the stern deck, facing +z
                                      # (at z 7 the cabin hid him from the Hero: critic r1)
L_STERN = 28                          # the tiller's post, the stern deck's last plain column
# the second figure's feet (x, rows z and z + 1), facing the bow, at the table (a stud further off, the sky between
# the table's top and his arm under the tree's crown was a slit check_design calls a crack)
MATE = (4, 5)
ROD_UP = 35.0                         # the rod's rise over the water, degrees


def fisher(m: Model, x: int, z: int, note: str = 'fisherman') -> list:
    """The man who lives aboard, fishing off the stern on the near side: lib2's standing figure (10020's minifig
    1) in a dark orange jumper and a flat cap, his right arm raised forward, the rod in his hand's grip rising
    ROD_UP degrees out over the water. The arm's lift and the wrist's turn are the ones that lay the hand's grip
    (lorry.GRIP_AXIS) closest along the rod's line; the rod's handle (its origin) in the grip's middle."""
    skin = lib2.YELLOW
    S, Ms = (15.5, -63.99, -0.1), ((0.99, 0.17, 0), (-0.17, 0.99, 0), (0, 0, 1))
    H, Mh = (23.66, -46.13, -10.0), ((0.99, 0.12, -0.12), (-0.17, 0.7, -0.7), (0, 0.71, 0.71))
    a = math.radians(ROD_UP)
    want = (0.0, -math.sin(a), -math.cos(a))          # forward (LDraw -z) and up (LDraw -y)

    def pose(lift, wrist):
        Q = lorry._rx(lift)
        d = tuple(H[i] - S[i] for i in range(3))
        h = tuple(S[i] + v for i, v in enumerate(lib2.apply(Q, d)))
        return Q, h, lib2.mul(lib2.mul(Q, Mh), lorry._rz(wrist))

    def miss(lw):
        _, _, M = pose(*lw)
        g = lib2.apply(M, lorry.GRIP_AXIS)
        return 1 - abs(sum(g[i] * want[i] for i in range(3)))
    lift, wrist = min(((l * 1.0, w * 1.0) for l in range(-80, -29, 2) for w in range(-180, 181, 2)), key=miss)
    Q, h, M = pose(lift, wrist)
    g = lib2.apply(M, lorry.GRIP_AXIS)
    if sum(g[i] * want[i] for i in range(3)) < 0:
        g = tuple(-v for v in g)
    grip = tuple(h[i] + v for i, v in enumerate(lib2.apply(M, lorry.GRIP_AT)))
    # the rod's frame: its own -y along the line (with +y the full render showed the rod running down into the
    # deck from the hand), its x kept level across the figure
    yv = tuple(-v for v in g)
    xv = (1.0 - yv[0] * yv[0], -yv[0] * yv[1], -yv[0] * yv[2])
    n = math.sqrt(sum(v * v for v in xv))
    xv = tuple(v / n for v in xv)
    zv = (xv[1] * yv[2] - xv[2] * yv[1], xv[2] * yv[0] - xv[0] * yv[2], xv[0] * yv[1] - xv[1] * yv[0])
    Mr = tuple(tuple((xv, yv, zv)[j][i] for j in range(3)) for i in range(3))
    other = lorry._rx(-20.0)
    So, Ho = (-15.5, -63.99, -0.1), (-23.66, -46.13, -10.0)
    Mso = ((0.99, -0.17, 0), (0.17, 0.99, 0), (0, 0, 1))
    Mho = ((0.99, -0.12, 0.12), (0.17, 0.7, -0.7), (0, 0.71, 0.71))
    ho = tuple(So[i] + v for i, v in enumerate(lib2.apply(other, tuple(Ho[i] - So[i] for i in range(3)))))
    group = [('3816c', SAND_BLUE, (0, -28, 1.25), None),
             ('3817c', SAND_BLUE, (0, -28, 1.25), None),
             ('3815b', SAND_BLUE, (0, -40, 0), None),
             ('973', lib2.DARK_ORANGE, (0, -72, 0), None),
             ('3819', lib2.DARK_ORANGE, S, lib2.mul(Q, Ms)),
             ('3818', lib2.DARK_ORANGE, So, lib2.mul(other, Mso)),
             ('3820', skin, h, M),
             ('3820', skin, ho, lib2.mul(other, Mho)),
             ('3626bp0c', skin, (0, -96, 0), None),
             ('2514', lib2.DARK_GREEN, (0, -96, 0), None),
             ('2614', lib2.BLACK, grip, Mr)]
    I3 = ((1, 0, 0), (0, 1, 0), (0, 0, 1))
    feet = ((x + 1) * STUD, (Y_DECK + 1) * PLATE, z * STUD + STUD / 2)
    out = []
    for (part, colour, pos, mat) in group:
        o, Mm = lib2.from_ldraw(pos, lorry._flat(mat or I3))
        out.append(m.add_at(part, colour, tuple(feet[i] + o[i] for i in range(3)), Mm,
                            note='fishing rod' if part == '2614' else note, check=False))
    return out


def deck_life(m: Model, x0: int, xr: int) -> tuple:
    """What stands out on deck, each piece on the deck plate's studs (the planks left out under it). The fore deck,
    by the bow door: a tub of flowers, a little round table with a mug and two stools, a crate by the gangplank's
    foot. The stern deck: the fisherman at the near side's rail with his rod over the water, his bucket
    and tackle box, a chair, two pots of flowers. Returns (part indices, cells taken from the planks)."""
    first = len(m.parts)
    y = Y_DECK + 1
    cells = set()

    def foot(x, z, w=1, d=1):
        cells.update((x + i, z + k) for i in range(w) for k in range(d))

    # the fore deck
    tx, tz = x0 - 3, 8
    m.add('3941', lib2.REDDISH_BROWN, tx, y, tz, note='flower tub')
    foot(tx, tz, 2, 2)
    # (on the stud furthest from the second figure: the big three-leaf plant ran into his torso, then his arm; and its
    # leaves reached within a stud and a half of the bow wall under the eave, a slit of sky check_design calls a
    # crack. A small leaf plate turned off the wall and off him)
    m.on_stud('32607', lib2.GREEN, tx, y + 3, tz + 1, 270, note='tub plant')     # (its leaves to -x and +z)
    for (dx, dz), col in zip(((1, 0), (0, 0), (1, 1)), (lib2.RED, lib2.WHITE, lib2.YELLOW)):
        # (five-petal plates, a stud across: the tabbed 1 x 1s are 24 LDU and ran into each other side by side)
        m.on_stud('24866', col, tx + dx, y + 3, tz + dz, note='tub flower')
    bx, bz = 2, 5
    m.add('3062b', lib2.REDDISH_BROWN, bx, y, bz, note='deck table leg')
    m.add('3062b', lib2.REDDISH_BROWN, bx, y + 3, bz, note='deck table leg')
    m.on_stud('18674', lib2.WHITE, bx, y + 6, bz, note='deck table top')
    m.on_stud('3899', lib2.RED, bx, y + 7, bz, note='mug')
    foot(bx, bz)
    for sz in (bz - 1, bz + 1):
        m.add('3062b', lib2.REDDISH_BROWN, bx, y, sz, note='deck stool')
        m.on_stud('98138', lib2.DARK_RED, bx, y + 3, sz, note='deck stool')
        foot(bx, sz)
    # who lives aboard with him: standing by the table facing the bow (critic r1: one figure, hidden; the table and
    # its mug with no one at it). The one clear place on the fore deck by the parts' boxes
    lib2.minifig(m, MATE[0], y, MATE[1], 3, torso=lib2.SAND_GREEN, legs=lib2.DARK_BLUE, hair=lib2.DARK_ORANGE,
                 note='boat dweller')
    foot(MATE[0], MATE[1], 1, 2)
    m.add('35700', lib2.MEDIUM_NOUGAT, x0 - 2, y, 1, note='crate')
    foot(x0 - 2, 1, 2, 2)
    # a coil of mooring line lying on the planks by the bow door (the coil stands upright in its own frame: turned
    # to lie flat, its middle on the planks' top 4 LDU under its face)
    m.add_at('13783', lib2.LBG, ((x0 - 2) * STUD, (y + 1) * PLATE + 4, 5 * STUD - 15.5), lib2.FACE['+z'],
             note='mooring line', check=False)        # (made in black and light bluish grey only)
    # the stern deck: nothing in the row against the end wall (a piece there and the wall with nothing across
    # between read as a seam to check_design)
    fx, fz = FISHER
    fisher(m, fx, fz)
    foot(fx, fz, 2, 1)
    # (the bucket is wider than its stud: on a round plate it clears the deck's tiles round it)
    m.add('6141', lib2.LBG, fx + 2, y, fz - 2, note='bucket foot')
    m.add('12884', lib2.LBG, fx + 2, y + 1, fz - 2, note='bucket')
    foot(fx + 2, fz - 2)
    m.add('3004', lib2.DARK_GREEN, fx, y, fz - 3, 1, note='tackle box')
    m.add('3069b', lib2.DARK_GREEN, fx, y + 3, fz - 3, 1, note='tackle box lid')
    foot(fx, fz - 3, 1, 2)
    # the tiller: a black post at the stern, a clip on it holding the tiller bar along the deck toward the cabin
    m.add('3062b', IRON, L_STERN, y, 5, note='rudder post')
    clip = m.add('61252', IRON, L_STERN, y + 3, 5, 2, note='tiller clip')
    # (a gold cone here read as a trophy on a stand, the joined look: the rudder head is a black cap)
    m.add('98138', IRON, L_STERN, y + 4, 5, note='rudder head')
    detail.put(m, clip, '30374', lib2.REDDISH_BROWN, *detail.BAR_IN_CLIP, note='tiller')
    foot(L_STERN, 5)
    for (px, pz), col in (((xr + 2, 2), lib2.RED), ((xr + 3, 2), lib2.WHITE)):
        m.add('3062b', lib2.DARK_ORANGE, px, y, pz, note='flower pot')
        m.on_stud('24866', col, px, y + 3, pz, note='flower')
        foot(px, pz)
    # window boxes on the gunwale under the near windows: a 1 x 4 log brick each, leaves at its ends turned out off
    # the box's ends (a stud aside they ran into the flowers), two flowers between (critic r2: the water side's wall
    # long and plain, the windows dark holes; green round bricks under the flowers read as bottles: critic r3)
    blooms = ((lib2.RED, lib2.YELLOW), (lib2.WHITE, lib2.RED))
    for bx, (c1, c2) in zip(TROUGHS, blooms):
        m.add('30137', lib2.REDDISH_BROWN, bx, y, W - 1, 0, note='window box')
        foot(bx, W - 1, 4, 1)
        for i, leaf, deg in ((0, lib2.GREEN, 270), (3, lib2.DARK_GREEN, 0)):
            m.on_stud('32607', leaf, bx + i, y + 3, W - 1, deg, note='window box plant')
        for i, col in ((1, c1), (2, c2)):
            m.on_stud('24866', col, bx + i, y + 3, W - 1, note='window box flower')
    return list(range(first, len(m.parts))), cells




# ---------------------------------------------------------------------------------------------------------------
# Water

AZURE = 322                           # medium azure: the ripples' glints
SHALLOW = 73                          # medium blue: the shallows round the hull
Y_WATER = Y_HULL - 1                  # the water's tiles and the hull's footing plates, on the base (its top)


def footing(L: int, ends: tuple) -> set:
    """The cells the hull's shell stands on: its outline's rows and ends and its corner squares, less the cells
    wholly outside a round. Each gets a plate flush with the water round it, so where the round only partly covers
    a cell the water runs in under it (bare base there showed as a dark gap: close-up 3)."""
    out = set()
    for (x, z) in hull_cells(L, ends):
        edge = x in (0, L - 1) or z in (0, W - 1) or in_corner((x, z), L, ends) is not None
        if edge and not outside_round((x, z), L, ends):
            out.add((x, z))
    return out


def water(m: Model, cells: set, L: int, ends: tuple, rng: random.Random) -> dict:
    """The water over cells, every part of it opaque and smooth, so no stud shows through: dark blue tiles, a band of
    medium blue shallows two studs out round the hull, the hull's footing plates under its shell, and ripples where
    the water meets the hull: medium blue quarter tiles on the footing's studs the bow's and stern's rounds leave
    bare (following the curve), and along the sides and across the ends broken lines of medium azure tiles at
    uneven gaps, staggered between the row touching the hull and the next (calm water at a mooring: no surf, no
    white). Trans light blue tiles showed the base's studs as a grid (critic r1) and white dashes at even gaps read
    as a road's markings (the lead's look)."""
    foot = footing(L, ends)
    lib2.fill(m, foot, Y_WATER, BASE, rng, kind='plate', note='footing')
    rings = curl_tiles(m, foot, L, ends)
    side = set()

    def line(cells_of_run, along, colour):
        # one ripple: tiles end to end over the run's cells, in the lengths made in its colour (1 x 2 tiles with
        # rounded ends read as pills floating on the water: the joined look)
        at, left = cells_of_run[0], len(cells_of_run)
        sizes = [k for k in (3, 2, 1) if lib2.made_in(lib2.TILE1[k], colour)]
        for k in lib2.split(left, sizes, rng, set()):
            m.add(lib2.TILE1[k], colour, at[0], Y_WATER, at[1], 0 if along == 'x' else 1, note='ripple')
            at = (at[0] + k, at[1]) if along == 'x' else (at[0], at[1] + k)
        side.update(cells_of_run)

    def apart(c):
        # no other ripple in the eight cells round c: each line stands alone, a stud of water round it
        return all((c[0] + dx, c[1] + dz) not in side for dx in (-1, 0, 1) for dz in (-1, 0, 1))

    # ripples where the water meets the hull, thin lines along it, broken and staggered; a broken line across each
    # end; the rounds'
    # footing studs capped in white quarter tiles following the curve (module 1's second look: round 2 x 2 tiles read
    # as lily pads or stepping stones, the Viking ship's fault; a field of trans tiles over the base showed its studs;
    # its third: lines in rows side by side made white blocks and steps)
    xa, xb = R, L - R - 1
    # (white dashes of even length at even gaps on opaque dark blue read as a road's lane line, the lead's look at
    # the joined build; opaque medium azure 1 x 3s in a row on the dark blue then read as bright cyan markings, and
    # clear tiles show the base's studs as a grid, round 1's look: the ripples lie on the medium blue shallows, a
    # step lighter, in medium azure, one to three studs at uneven gaps, singles as round and quarter-round tiles, a
    # glint; close-set on the row touching the hull and sparse on the next; the white is the bow and stern waves'
    # quarter tiles alone)
    def ripples(row, along, runs, gaps):
        i = rng.randrange(3)
        while i < len(row):
            seg = row[i:i + rng.choice(runs)]
            if seg and all(c in cells and apart(c) for c in seg):
                if len(seg) == 1 and rng.random() < 0.7:
                    # (round only: a quarter tile left its cell's three quarters a dark hole: critic r2)
                    m.add('98138', AZURE, seg[0][0], Y_WATER, seg[0][1], rng.randrange(4), note='ripple')
                    side.update(seg)
                else:
                    line(seg, along, AZURE)
            i += len(seg) + rng.choice(gaps)

    # (singles are few and by the hull: dots scattered in the outer rows read as confetti, critic r3)
    for z, out in ((W, W + 1), (-1, None)):
        ripples([(x, z) for x in range(xa - 1, xb + 2)], 'x', (1, 2, 2, 3), (1, 2, 3))
        if out is not None:
            ripples([(x, out) for x in range(xa - 2, xb + 3)], 'x', (2, 3), (3, 4, 6))
    for x, out in ((-1, -2), (L, L + 1)):
        ripples([(x, z) for z in range(R - 2, W - R + 2)], 'z', (1, 2, 3), (1, 2))
        ripples([(out, z) for z in range(R - 1, W - R + 1)], 'z', (2, 3), (2, 3))
    # the water, 1 wide tiles along the hull so their joints run with it: the band round the hull, two studs out,
    # in opaque medium blue, dark blue beyond it, deep (the lead's look at the joined build asked for depth; trans
    # light blue there showed the base's studs as a grid, "a studded tray", critic r1; a ragged edge of single
    # cells made the water a pixel mosaic, round 2's render)
    hull_at = hull_cells(L, ends)
    band = {c for c in cells - side
            if any((c[0] + dx, c[1] + dz) in hull_at for dx in range(-2, 3) for dz in range(-2, 3))}
    n = long_tiles(m, band, SHALLOW, rng, note='water shallows')
    n += long_tiles(m, cells - side - band, BASE, rng, note='water')
    return {'footing': foot, 'rings': rings, 'ripples': len(side), 'tiles': n, 'band': len(band)}


def long_tiles(m: Model, cells: set, colour: int, rng: random.Random, note: str = '') -> int:
    """The water's tiles over cells, row by row along x, the longest made in the colour (1 x 8 down to 1 x 1), each
    row's first a random 4, 6 or 8 so the rows' joints stagger (the lifeboat's _long_tiles starts each row at 2 to
    6: a hundred-odd more tiles than the build's 1100 can spare)."""
    rows = {}
    for (x, z) in cells:
        rows.setdefault(z, []).append(x)
    n = 0
    for z in sorted(rows):
        for seg in lib2._segments(sorted(rows[z])):
            at, left, first = seg[0], len(seg), rng.choice((4, 6, 8))
            while left > 0:
                k = next(s for s in (8, 6, 4, 3, 2, 1) if s <= min(left, first if at == seg[0] else 8)
                         and lib2.made_in(lib2.TILE1[s], colour))
                m.add(lib2.TILE1[k], colour, at, Y_WATER, z, 0, note=note)
                at += k
                left -= k
                n += 1
    return n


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
        # the quarter round, its curve following the hull's: its arc's centre at the cell's corner nearest the
        # round's centre that keeps it clear of the hull (a round 1 x 1 tile read as a blob: module 1's look)
        ways = []
        for sx in (-1, 1):
            for sz in (-1, 1):
                corner = (c[0] * STUD + (STUD if sx < 0 else 0), c[1] * STUD + (STUD if sz < 0 else 0))
                pts = [(corner[0] + sx * 20 * math.cos(a / 16 * math.pi / 2),
                        corner[1] + sz * 20 * math.sin(a / 16 * math.pi / 2)) for a in range(17)] + [corner]
                if _clear_of_round(pts, centre):
                    ways.append((math.hypot(corner[0] - centre[0], corner[1] - centre[1]), corner, (sx, sz)))
        if ways:
            _, corner, q = min(ways)
            # (white there read as loose blocks on the water: critic r1; azure a plate over the water read as dropped
            # parts: critic r2. The shallows' own blue)
            round_at(m, '25269', SHALLOW, (corner[0] / STUD, corner[1] / STUD), Y_HULL, q,
                     note='ripple by the round')
            n += 1
    return n


# ---------------------------------------------------------------------------------------------------------------
# The bank: a timber staithe along the far side, the grass behind it, a reed bed at the bow's end

FULL_L = 30                           # the whole hull
SCENE = (-3, -8, 36, 23)              # the base: x0, z0, width, depth (x -3..32, z -8..14)
STAITHE = (3, 32, -5, -2)             # x0, x1, z0, z1: the staithe's timber deck, its face on row z1
BANK_Z = (-8, -6)                     # the grass bank behind it, the whole width
REED_X = (-3, 2)                      # the reed bed at the bow's end, at the foot of an earth slope
SLOPE_Z = -4                          # the slope's lowest tier's front row (its tiers step back a row each)
TOP = Y_WATER + 9                     # 11: the staithe's bricks' top (its planks' top 12, a plate over the deck)
PILES = (7, 13, 19, 25, 31)           # x of the fender piles between the staithe and the hull (row z1 + 1)
BOLLARDS = ((8, -4), (26, -4))        # the timber bollards on the staithe (their low cell)
PLANK_X = 4                           # the gangplank (2 wide) from the staithe to the fore deck
# what stands on the staithe's back rows, each on studs the planks leave: a bench, a water butt and a standpipe
# (low cells). (A lamp post, 723, read as a black lattice pylon; a bicycle held to nothing.)
BENCH_X = 20
LAMP = (10, -5)                       # a street lamp (2 x 2) by the gangplank, clear of the tree's crown
POSTBOX = (12, -5)                    # a red pillar box beside it
DOG = (14, -2)                        # the fisherman's dog on the planks' front row (by the pillar box it ran into it)
# a white picket fence along the lawn's back (1 x 4s, their low x; two apart with spindles read as a balustrade:
# critic r2)
FENCES = (11, 15, 19, 23, 27)          # (three, it enclosed nothing: critic r4)
BUTT = (28, -5)
TAP = (31, -5)
GULL = (16, -4)                       # a gull on the planks, three studs long: clear of the bench (beside its leg
                                      # it ran into it; on a fender pile by the hull it held a column by the back
                                      # wall with nothing across: a seam)
SHORE_STUDS = ({TAP, GULL, DOG} | {(BENCH_X + i, -5 + k) for i in (0, 3) for k in (0, 1)} |
               {(LAMP[0] + i, LAMP[1] + k) for i in (0, 1) for k in (0, 1)} |
               {(POSTBOX[0] + i, POSTBOX[1] + k) for i in (0, 1) for k in (0, 1)} |
               {(BUTT[0] + i, BUTT[1] + k) for i in (0, 1) for k in (0, 1)})
# the lawn's planting (cells left studded in its turf): a shrub at the reeds' end, grass and wild flowers
# (the tree at x 5: its crown then reaches past the cabin's bow wall's line, x 7; at x 4 nothing crossed that line
# at the crown's height and check_design read a seam there)
SHRUB = (5, -7)
TRUNK = 5                             # the tree's trunk, round bricks (at 6 the lifted roof swept its crown)
# its leaves threaded on the trunk over its 2nd to 5th bricks, broad low, each turned off the one under
# (an olive top read as a leftover cap: critic r4)
CROWN = (('2417', lib2.DARK_GREEN, 200), ('2423', lib2.GREEN, 80), ('2417', lib2.GREEN, 330),
         ('2423', lib2.DARK_GREEN, 140))
GRASS = ((10, -8), (16, -7), (24, -7), (30, -7))
BELLS = ((13, -6), (27, -6))           # (at (27, -7) its tabs ran into the fence)
LAWN_KEEP = ({SHRUB, (SHRUB[0] + 2, SHRUB[1] - 1), (SHRUB[0] - 1, SHRUB[1]), (SHRUB[0] + 1, SHRUB[1] + 1),
              (SHRUB[0] - 1, SHRUB[1] + 1)} | {(SHRUB[0] + 3 + i, SHRUB[1] + k) for i in (0, 1) for k in (0, 1)} |
             set(GRASS) | set(BELLS) | {(fx + i, -8) for fx in FENCES for i in range(4)})
# the water's life: three ducklings off the bow, a frog on a lily pad among the reeds
DUCKLINGS = ((-2, 4), (-3, 2), (-2, 0))
LILY = (-1, -2)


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
            elif REED_X[0] <= x <= REED_X[1] and BANK_Z[0] < z < sz0 + 2:
                out[(x, z)] = 'slope'
            elif BANK_Z[0] <= z <= BANK_Z[1]:
                out[(x, z)] = 'bank'
            elif sx0 <= x <= sx1 and sz0 <= z <= sz1:
                out[(x, z)] = 'staithe'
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
    slope = {c for c, k in zones.items() if k == 'slope'}
    # the earth slope's core: each tier's 45 degree slopes stand on the tier under's back row and on this
    under = {0: {c for c in slope if c[1] <= SLOPE_Z - 2}, 1: {c for c in slope if c[1] <= SLOPE_Z - 3}}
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
            # (1 x 4 logs where a beam's end leaves room: long timbers, and the part cap's room for detail)
            if x + 3 <= x1 and not (c == 1 and any(x + i in beams for i in range(4))):
                m.add('30137', lib2.DARK_BROWN, x, y, z1, 0, note='staithe face')
                x += 4
            elif x + 1 <= x1:
                m.add('30136', lib2.DARK_BROWN, x, y, z1, 0, note='staithe face')
                x += 2
            else:
                m.add('3005', lib2.DARK_BROWN, x, y, z1, note='staithe face')
                x += 1
        body = {(xx, zz) for xx in range(x0, x1 + 1) for zz in range(z0, z1)}
        if c == 1:
            body -= {(b, z1 - 1) for b in beams}
        if c < 2:
            body |= bank_cells | under[c]
            # a 1 x 4 across the line between the slope's core and the bank behind the staithe (the fill's bricks
            # all stopped at it: a seam the bank's height)
            tz = SLOPE_Z - 2 - c
            m.add('3010', lib2.DARK_BROWN, REED_X[1] - 1, y, tz, 0, note='bank tie')
            body -= {(REED_X[1] - 1 + i, tz) for i in range(4)}
            # the land side's face in dark tan stone (1 x 2 embossed bricks), its second course with a header across
            # into the row behind every fifth stud, so the headers cross the line the stretchers leave (one plain
            # brown wall: the lead's look at the joined build)
            zb = BANK_Z[0]
            back = sorted(xx for (xx, zz) in bank_cells if zz == zb)
            body -= {(xx, zb) for xx in back}
            heads = {xx for xx in back if c == 1 and (xx - back[0]) % 5 == 2 and (xx, zb + 1) in body}
            n0 = len(m.parts)
            for xx in heads:
                m.add('98283', STONE, xx, y, zb, 1, note='bank stone')
                body.discard((xx, zb + 1))
            for seg in lib2._segments([xx for xx in back if xx not in heads]):
                lib2.run(m, {1: '3005', 2: '98283', 4: '15533'}, STONE, seg[0], y, zb, len(seg), 'x', rng,
                         note='bank stone')
            # (one tan stripe read as a cut section, not a stone bank: critic r3. Stones in dark tan and two greys)
            for p in m.parts[n0:]:
                p['colour'] = rng.choice(STONES)
        lib2.fill(m, body, y, lib2.DARK_BROWN, rng, kind='brick', along='z' if c % 2 == 0 else 'x',
                  note='staithe')
    # the top: planks across, a 1 x 4 tile a column; studs left where the bollards and the gangplank stand
    studs = {(PLANK_X + i, z1 - k) for i in (0, 1) for k in (0, 1)} | SHORE_STUDS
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
    lawn's turf: lifeboat.turf) with low tufts in it; at the bow's end an earth slope from the lawn down to the
    water, stones and clusters of reeds at its foot. Returns the cells taken from the water."""
    cells = {c for c, k in zones.items() if k == 'bank'}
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
    near = {(x + dx, z + dz) for (x, z) in LAWN_KEEP for dx in (-1, 0, 1) for dz in (-1, 0, 1)}
    # (and the cells its leaves reach are open turf: at the bank's front row they reached into the staithe's
    # things and the slope's top, which Tested reads as parts passing into each other)
    reach = ((1, 0), (0, 1), (1, 1))
    tufts = spaced({c for c in cells if c[1] > BANK_Z[0]
                    and all((c[0] + dx, c[1] + dz) in cells - near for dx, dz in reach)} - near, 0.1)
    lifeboat.turf(m, cells, Y_WATER + 7, rng, keep=tufts | LAWN_KEEP)
    for (x, z) in sorted(tufts):
        m.on_stud('32607', rng.choice((lib2.OLIVE_GREEN, lib2.GREEN, lib2.SAND_GREEN)), x, TOP + 1, z,
                  note='tuft')
    # the earth slope down to the water at the bow's end, in place of a terrace (module 1's look: stacked green,
    # brown and green plates read as a layered cake): three tiers of 45 degree slopes stepping back a row each, in
    # dark tan, reddish brown and dark brown, the top tier green, the turf lipping over the edge; tiles over the
    # top tier's studs level with the lawn; a few stones at its foot in the water
    slope = {c for c, k in zones.items() if k == 'slope'}
    xs = sorted({x for x, _ in slope})
    earth = (lib2.DARK_TAN, lib2.REDDISH_BROWN, lib2.DARK_TAN, lib2.DARK_BROWN)
    joints = set()
    for t in range(3):
        y = Y_WATER + 3 * t
        z = SLOPE_Z - 1 - t
        x = xs[0]
        ks = lib2.split(len(xs), [2, 1], rng, joints)
        joints = set(lib2.joints_of(ks))
        for k in ks:
            col = lib2.GREEN if t == 2 else rng.choice(earth)
            part = '3039' if k == 2 and lib2.made_in('3039', col) else '3040b'
            if part == '3040b' and k == 2:
                m.add(part, col, x, y, z, 0, note='bank slope')
                m.add(part, rng.choice(earth[:2]) if t < 2 else col, x + 1, y, z, 0, note='bank slope')
            else:
                m.add(part, col, x, y, z, 0, note='bank slope')
            x += k
    lib2.run(m, lib2.TILE1, lib2.GREEN, xs[0], Y_WATER + 9, SLOPE_Z - 3, len(xs), 'x', rng, note='lawn edge')
    stones = [(xs[0] + 2, SLOPE_Z + 1), (xs[0] + 5, SLOPE_Z + 1)]
    for c, col in zip(stones, (lib2.DBG, lib2.LBG)):
        m.add('54200', col, c[0], Y_WATER, c[1], 0, note='stone')
    # the reeds tight to the water's edge at the slope's foot: clusters of three to five thin stems of different
    # heights (4L and 3L bars in open-stud round plates, some a plate up), olive and dark green, a few with a brown
    # cattail's head (a lightsaber hilt slid down the bar's top); bare water between the clusters. (Sea grass fans
    # read as cacti, module 1's look; sparse 4L bars as poles, its first; at the joined look clear feet read as glass
    # tubes and telescopes as brown pipes: the feet are black now, a shadow in the water, and the heads plain.)
    stood = {}
    clusters = [[(xs[0], SLOPE_Z + 1), (xs[0] + 1, SLOPE_Z + 1), (xs[0], SLOPE_Z + 2), (xs[0] + 1, SLOPE_Z + 2)],
                [(xs[0] + 3, SLOPE_Z + 1), (xs[0] + 4, SLOPE_Z + 1), (xs[0] + 4, SLOPE_Z + 2)]]
    heads = {clusters[0][0], clusters[0][3], clusters[1][1]}
    for cl in clusters:
        for (x, z) in cl:
            if (x, z) in stones or (x, z) not in reeds:
                continue
            cx, cz = x * STUD + 10, z * STUD + 10
            up = 1 if rng.random() < 0.35 else 0
            if up:
                m.add('6141', IRON, x, Y_WATER, z, note='reed foot')
            m.add('85861', IRON, x, Y_WATER + up, z, note='reed foot')    # (green read as feet, clear as glass)
            foot = (Y_WATER + 1 + up) * PLATE        # the round plate's top: a bar's foot 4 LDU down its open stud
            tall = (x, z) in heads or z == SLOPE_Z + 1 and rng.random() < 0.6
            if tall:
                colour = lib2.DARK_GREEN
                m.add_at('30374', colour, (cx, foot + 76, cz), lib2.FACE['up'], note='reed', check=False)
                top = foot + 76
            else:
                colour = rng.choice((lib2.OLIVE_GREEN, lib2.DARK_GREEN))
                m.add_at('87994', colour, (cx, foot + 60, cz), lib2.FACE['up'], note='reed', check=False)
                top = foot + 60
            if (x, z) in heads:
                # (the hilt hangs down from its origin as the telescope did: its foot 8 down the bar's top)
                m.add_at('15556a', rng.choice((lib2.REDDISH_BROWN, lib2.DARK_BROWN)), (cx, top + 28, cz),
                         lib2.yaw(0), note='cattail', check=False)
            stood[(x, z)] = colour
    return {'tufts': len(tufts), 'reeds': set(stood) | set(stones) | set(DUCKLINGS) | {LILY}}


def shore_life(m: Model, rng: random.Random) -> list:
    """What lives along the shore, each on studs left for it: on the staithe a bench of
    a 2 x 4 seat on two legs with a lattice back, a water butt and a standpipe (a brass tap on a post), a gull; on
    the lawn a shrub (a 6 x 5 leaf high on a stem, a 4 x 3 leaf low, a bamboo-leaf brick,
    flowers), grass clumps and white bell flowers; in the water three ducklings off the bow and a frog on a lily
    pad by the reeds."""
    first = len(m.parts)
    t = TOP
    # (a bicycle on its wheels on the planks held to nothing, and its wheels sank into them: Tested)
    for i in (0, 3):
        m.add('3004', lib2.DARK_BROWN, BENCH_X + i, t, -5, 1, note='bench leg')
    m.add('3020', lib2.REDDISH_BROWN, BENCH_X, t + 3, -5, 0, note='bench seat')
    m.add('3633', lib2.REDDISH_BROWN, BENCH_X, t + 4, -5, 0, note='bench back')
    m.add('2489', lib2.BLACK, BUTT[0], t, BUTT[1], note='water butt')
    m.add('3062b', lib2.DBG, TAP[0], t, TAP[1], note='standpipe')
    m.add('3062b', lib2.DBG, TAP[0], t + 3, TAP[1], note='standpipe')
    m.add('4599b', lib2.PEARL_GOLD, TAP[0], t + 6, TAP[1], 2, note='tap')
    m.on_stud('12891', lib2.WHITE, GULL[0], t, GULL[1], 0, note='gull', check=False)
    # the lawn's planting
    lt = t + 1
    sx, sz = SHRUB
    # a small tree: a brown trunk two round bricks high under an oval crown, a dark green bush low beside it (a 6 x 5
    # leaf on a stem read as a palm or an umbrella: the lead's look at the joined build)
    # (the oval tree part's own green stem and disc read as a ball on a stick, a toy topiary: critic r1. Its crown
    # is leaves in layers on a taller brown trunk, each turned off the one under: dark green, green, olive)
    # (three bricks high it was a stub under the street lamp: critic r2. Five high with all its leaves on top it
    # read as a palm again, and two leaves stacked ran into each other: Tested. So the leaves are threaded on the
    # trunk, a round brick between each and the next, from the third brick up: a crown in tiers)
    y = lt
    for k in range(TRUNK):
        m.add('3062b', lib2.REDDISH_BROWN, sx, y, sz, note='tree trunk')
        y += 3
        if k >= 1 and k - 1 < len(CROWN):
            part, colour, deg = CROWN[k - 1]
            m.on_stud(part, colour, sx, y, sz, deg, note='tree crown', check=False)
            y += 1
    m.add('3062b', lib2.REDDISH_BROWN, sx + 2, lt, sz - 1, note='shrub stem')
    m.on_stud('2423', lib2.DARK_GREEN, sx + 2, lt + 3, sz - 1, 45, note='shrub leaf', check=False)
    m.add('30176', lib2.GREEN, sx - 1, lt, sz, 2, note='shrub bamboo')    # (its leaves away from the stem)
    for (fx, fz), c in (((sx + 1, sz + 1), lib2.YELLOW), ((sx - 1, sz + 1), lib2.WHITE)):
        m.on_stud('24866', c, fx, lt, fz, rng.uniform(0, 360), note='shrub flower', check=False)
    m.add('4728', detail.col('4728', lib2.RED, lib2.WHITE), sx + 3, lt, sz, note='shrub flower')
    for (gx, gz) in GRASS:
        m.on_stud('8098', detail.col('8098', lib2.BRIGHT_GREEN), gx, lt, gz, rng.uniform(0, 360), note='grass',
                  check=False)
    # (white bell flowers read as ghosts on the turf: the lead's look)
    for (bx, bz), c in zip(BELLS, (lib2.YELLOW, lib2.RED)):
        m.on_stud('33291', c, bx, lt, bz, note='wild flower')
    # a street lamp by the gangplank: the lamppost, a lit round plate, a dish for its hat
    m.add('2039', lib2.BLACK, LAMP[0], t, LAMP[1], note='lamp post')
    m.on_stud('6141', lib2.TRANS_YELLOW, LAMP[0] + 0.5, t + 21, LAMP[1] + 0.5, note='lamp')
    m.on_stud('4740', lib2.BLACK, LAMP[0] + 0.5, t + 22, LAMP[1] + 0.5, note='lamp hat')
    # a red pillar box (two round bricks under a dome), the fisherman's dog, picket fences along the lawn's back
    # (1 x 1 round bricks under a dome read as a fire hydrant: critic r1. A pillar box is stout: 2 x 2 round, two
    # high, under a round cap; a dish there sat 3.1 LDU into the brick and held to nothing: Tested)
    # (a flat round cap read as a plain red cylinder: critic r2. A black plinth, a domed top)
    m.add('4032a', lib2.BLACK, POSTBOX[0], t, POSTBOX[1], note='postbox plinth')
    m.add('3941', lib2.RED, POSTBOX[0], t + 1, POSTBOX[1], note='postbox')
    m.add('3941', lib2.RED, POSTBOX[0], t + 4, POSTBOX[1], note='postbox')
    m.add('30367a', lib2.RED, POSTBOX[0], t + 7, POSTBOX[1], note='postbox cap')
    # (the dog on a round plate a plank's height up: level with the planks its body ran into the next one's tile)
    m.on_stud('6141', lib2.REDDISH_BROWN, DOG[0], t, DOG[1], note='dog foot')
    m.on_stud('12888', lib2.REDDISH_BROWN, DOG[0], t + 1, DOG[1], 270, note='dog', check=False)
    for fx in FENCES:
        m.add('33303', lib2.WHITE, fx, lt, -8, 0, note='garden fence')
    # the water's life
    # (each on a dark blue round plate, so it sits on the water's face: in the water's layer its body and the pad's
    # leaves ran into the tiles round it)
    for (dx, dz) in DUCKLINGS:
        m.add('6141', BASE, dx, Y_WATER, dz, note='duckling float')
        m.on_stud('49661', lib2.YELLOW, dx, Y_WATER + 1, dz, 200, note='duckling', check=False)
    m.add('6141', BASE, LILY[0], Y_WATER, LILY[1], note='lily float')
    m.on_stud('32607', lib2.GREEN, LILY[0], Y_WATER + 1, LILY[1], 0, note='lily pad', check=False)
    # (turned side-on to the hero: face-on from it the frog read as an olive vase, the joined look)
    m.on_stud('33320', lib2.OLIVE_GREEN, LILY[0], Y_WATER + 2, LILY[1], 250, note='frog', check=False)
    return list(range(first, len(m.parts)))


def module1(seed: int = 5) -> tuple:
    """Module 1 alone: the whole hull and its deck (no cabin), the water round it, the staithe, the bank, the reed
    bed, the gangplank."""
    rng = random.Random(seed)
    m = Model('houseboat module 1: hull, water and bank')
    L, ends = FULL_L, ('round', 'round')
    zones = scene_zones(L, ends)
    x0, z0, nx, nz = SCENE
    slab(m, x0, z0, nx, nz, rng)
    s = staithe(m, zones, rng)
    b = bank(m, zones, rng)
    wet = {c for c, k in zones.items() if k in ('water', 'reeds')} - b['reeds']
    w = water(m, wet, L, ends, rng)
    hull(m, L, rng, ends)
    d = deck(m, L, None, rng, ends)
    g = gangplank(m)
    return m, {'zones': zones, 'water': w, 'staithe': s, 'deck': d, 'bank': b, 'gangplank': g}


CAB = (7, 22)                         # the whole cabin, 16 long: the fore deck before it, the stern deck after
# Where the openings go (each window's low cell): two windows a side, 2 wide and 2 high, their 1 x 4 sills apart,
# none square across the cabin from another, where the two would leave a line open (check_design: a line nothing
# crosses 6 plates is a seam); one at the stern end; the hinges' corbels clear of the back windows; one door, at the
# bow end, onto the fore deck and the gangplank (a stern door in line with it left two lines open the walls' height)
WINDOWS = [('front', 10), ('front', 17), ('back', 11), ('back', 16), ('right', 7)]
DOORS = [('left', 6)]                 # (the bow's door into the cabin's bedroom end, off the fore deck)
HINGES = [9, 19]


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

def full(seed: int = 7) -> tuple:
    """The whole: module 1 (the base, the staithe and bank, the water, the hull and its deck), the rooms inside
    and the life on deck, module 2's walls, the roof on its hinges. The walls' bond tried seed by seed until no line
    stays open."""
    for s in range(seed, seed + 40):
        rng = random.Random(s)
        m = Model('houseboat')
        L, ends = FULL_L, ('round', 'round')
        zones = scene_zones(L, ends)
        x0, z0, nx, nz = SCENE
        slab(m, x0, z0, nx, nz, rng)
        st = staithe(m, zones, rng)
        b = bank(m, zones, rng)
        shore = shore_life(m, rng)
        wet = {c for c, k in zones.items() if k in ('water', 'reeds')} - b['reeds']
        w = water(m, wet, L, ends, rng)
        hull(m, L, rng, ends, fender_x=FENDER_X)
        inside, icells, flue = interior(m, *CAB)
        life, dcells = deck_life(m, *CAB)
        d = deck(m, L, CAB, rng, ends, keep=icells | dcells, bulwark=True)
        g = gangplank(m)
        f = fenders(m)
        c = cabin(m, CAB[0], CAB[1], rng, windows=WINDOWS, doors=DOORS, hinges=HINGES, ring=LIFE_RING)
        r = roof(m, CAB[0], CAB[1], rng, hinges=HINGES, chimney=flue)
        if not signalbox.seams(m):
            break
    return m, {'zones': zones, 'staithe': st, 'bank': b, 'water': w, 'deck': d, 'gangplank': g, 'cabin': c,
               'roof': r, 'inside': inside, 'life': life, 'seed': s}


def report(m: Model, info: dict, name: str) -> None:
    probs = [p for p in m.problems]
    print(f'{name}: {len(m.parts)} parts, {len(probs)} problems')
    for p in probs[:20]:
        print('  ', p)
    print('  seams', signalbox.seams(m)[:6])


def main(argv: list[str]) -> int:
    out = Path(argv[1]) if len(argv) > 1 else Path('.')
    out.mkdir(parents=True, exist_ok=True)
    what = argv[2] if len(argv) > 2 else 'full'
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
    m, info = full()
    report(m, info, f"houseboat (seed {info['seed']})")
    print('  shapes', len({p['part'] for p in m.parts}))
    roof_parts = info['roof']['parts']
    lines = lift_lines(m, info['roof']['hinge_top'])
    write(m, out / 'houseboat.ldr', 'Houseboat', lines)
    write(lorry.turned_about_x(m, roof_parts, PIN, STILL * LIFT), out / 'houseboat_open.ldr',
          'Houseboat, the roof lifted', [])
    write(lorry.turned_about_x(m, roof_parts, PIN, STILL * LIFT / 2), out / 'houseboat_half.ldr',
          'Houseboat, the roof half lifted', [])
    write(without(m, roof_parts), out / 'houseboat_off.ldr', 'Houseboat, the roof off', [])
    print('turn_sweep', lorry.turn_sweep(m, roof_parts, PIN, STILL * LIFT)[:6])
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
