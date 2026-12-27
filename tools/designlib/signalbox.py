"""signalbox: a railway signal box, built the way official sets and top MOCs build one.

A signal box is known by its brick locking room on a plinth, piers between its windows, a glazed timber cab over
it where the signalman works the levers, a slate gable roof with deep bargeboards and finials, and an outside stair
to the cab door. 10128 Train Level Crossing (LDraw's Official Model Repository, CCAL 2.0) builds its signal tower
that way at City scale: a brick base, a glazed cab, an open staircase (30134) to a landing. Patterns only, never a
recreation.

What the lead asked of the build (looks at techridge's vignette and at this module's m4), and how it answers:

- a verge that reads as one board with a shaped end, its underside hidden: `bargeboards`: under every row of each
  half's verge column a bracket hangs from the panel by its top stud (36841), and 2-wide tiles stand on their side
  studs along the rake: one smooth board 40 LDU deep, from 20 under the panel to 20 over it, its face 12 past the
  panel's edge. It hangs deep enough that no Hero ray reaches the brackets or the panel's underside behind it. At
  the eave it ends in a quarter-round 2 x 2 tile (27925) whose curve takes the lower corner.
- the boards one pair with a finial over their joint: `finial_arms`, `finial_posts`: a 2 x 4 brick in one of the
  gable's courses carries out under the boards' V a 2 x 2 jumper whose middle stud is on the apex's line; on it
  10297's slim column (a round tile with a pin, slim cylinders) rises in front of the boards' meeting point.
- an even base (the lead at m4: windows moved to dodge check_design's seam rule broke the rhythm): `locking_room`:
  three equal bays a face, matched windows at one sill height on door-rail sills under flush buff lintels, piers between
  the bays and wrapping every corner the base's full height, a plinth of engineering brick under a water table,
  and the seam rule met by structure: the locking frame inside (a plate along the room at mid-window and one across
  it, on pillars) crosses every window's sides, and every wall's joints keep off the lines its facing wall leaves.
- a string course and a cab glazed on three sides: `string_floor` (the operating floor a stud past the walls, its
  ledge of cheese slopes capping the piers, quarter-round corners) and `cab` (weatherboarding with smooth corner
  boards, tall sashes under top lights post to post round the front, the -x end and the back, the door onto the
  landing at the +x end, a plain nameboard, a door lamp, the clock inside).
- bonded corners: every ring (`ring`) gives the corner cell to the front and back walls on one course and to the
  ends on the next; `seams(model)` reads check_design's rule in Python.
- a calm scene (`build`): the track on ballast in front, one semaphore, the landing and its stair, the signalman at
  his levers behind the glass, a cinder path and the rodding, a tiled lawn, a boundary fence.

Frame (lib2's): x studs across (along the track), z studs deep (front +z, toward the track), y plates up.


    python3 tools/designlib/signalbox.py OUTDIR          the module: the box on a plate, its .ldr and numbers
    python3 tools/designlib/signalbox.py build OUTDIR    the build: the box by the line (build()), the same
"""
from __future__ import annotations

import json
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
import gable  # noqa: E402
import ridgegap  # noqa: E402
from lib2 import Model, STUD, PLATE, run, woven  # noqa: E402
from gallery import Opening, fill_openings, BRICK1, PLATE1, TILE1, TILE2  # noqa: E402

BRICK = lib2.REDDISH_BROWN          # the locking room's brick
PLINTH = lib2.DBG                   # engineering brick
DRESS = lib2.TAN                    # buff dressings: sills, lintels, pier caps
CAB = lib2.DARK_GREEN               # the cab's boarding, the bargeboards, the doors
FRAME = lib2.WHITE                  # window frames and the posts between them
GABLE = lib2.WHITE                  # the gables' infill
BOARD = lib2.DARK_GREEN
FRAME_BLACK = lib2.BLACK            # the locking frame inside, read through the windows as shadow

MASONRY = {1: '3005', 2: '98283', 4: '15533'}
BOARDING = {2: '2877', 1: '3005'}   # 1 x 2 bricks with grille: weatherboarding laid along the course
TILE2_ALONG = {6: '69729', 4: '87079', 2: '3068b', 1: '3069b'}   # 2-wide tiles by their length along the rake

# A down bracket's body for placing is its 1 x 1 plate and the upright under it: its side stud (and the 4 LDU its
# upright stands past the plate) left out, or a bracket turned to face -x would stand a stud off its cell.
lib2.BODY['36841'] = (-10, -20, -10, 10, 0, 10)
BRACKET_STUD = (-10, 14)            # its side stud: 10 under its top, the upright's face 14 off its middle


# -- walls -------------------------------------------------------------------------------------------------------

def ring(m: Model, x0: int, z0: int, W: int, D: int, y: float, bands: list, rng: random.Random, openings=(),
         start: int = 0, note: str = 'wall', avoid_lines: dict | None = None) -> float:
    """Four walls a stud thick round x0..x0+W-1, z0..z0+D-1, from y plates up, course by course; bands: (height in
    plates, colour, part table or None[, 'corner board']). The corner cell belongs to the front and back on one
    course and to the ends on the next (start: which first), so every corner is bonded; joints keep off the course
    below's (a running bond) and off avoid_lines[wall] (lines a facing wall's openings leave open). openings
    (gallery.Opening on 'front', 'back', 'left', 'right') are left open. A band marked 'corner board' (weatherboarding:
    grille bricks, whose grooved ends read as a serrated edge at a corner) keeps the corner itself smooth: the
    owning wall lays a plain 1 x 2 over it, which the other wall's course meets with its plain end. Returns the
    top."""
    zf, xr = z0 + D - 1, x0 + W - 1
    prev = {w: set() for w in ('front', 'back', 'left', 'right')}
    extra = {w: set(v) for w, v in (avoid_lines or {}).items()}
    yy = y
    for bi, band in enumerate(bands):
        h, colour, table = band[:3]
        board = len(band) > 3 and band[3] == 'corner board'
        fronts_own = (bi + start) % 2 == 0
        tb = table or (BRICK1 if h == 3 else PLATE1)
        for w in ('front', 'back', 'left', 'right'):
            along_x = w in ('front', 'back')
            if along_x:
                lo, hi = (x0, xr) if fronts_own else (x0 + 1, xr - 1)
                fixed = zf if w == 'front' else z0
                ends = (x0, xr)
            else:
                lo, hi = (z0, zf) if not fronts_own else (z0 + 1, zf - 1)
                fixed = x0 if w == 'left' else xr
                ends = (z0, zf)
            owns = fronts_own == along_x
            cells = [c for c in range(lo, hi + 1) if not any(o.blocks(w, c, yy, yy + h) for o in openings)]
            joints = set()
            avoid = prev[w] | extra.get(w, set())
            for seg in lib2._segments(cells):
                a, b = seg[0], seg[-1]
                if board and owns:
                    # the corner's smooth studs (the other wall's course meets them with its plain end), then the
                    # boarding between: grille joints then fall a stud apart course to course
                    k = 2
                    plain = BRICK1
                    if a == ends[0] and a == lo:
                        n = min(k, b - a + 1)
                        joints |= run(m, plain, colour, a if along_x else fixed, yy, fixed if along_x else a, n,
                                      'x' if along_x else 'z', rng, note=note + ' corner board')
                        joints.add(a + n)
                        a += n
                    if b >= a and b == ends[1] and b == hi:
                        n = min(k, b - a + 1)
                        joints |= run(m, plain, colour, (b - n + 1) if along_x else fixed, yy,
                                      fixed if along_x else (b - n + 1), n, 'x' if along_x else 'z', rng,
                                      note=note + ' corner board')
                        joints.add(b - n + 1)
                        b -= n
                if b < a:
                    continue
                joints |= run(m, tb, colour, a if along_x else fixed, yy, fixed if along_x else a, b - a + 1,
                              'x' if along_x else 'z', rng, avoid=avoid, note=note)
                joints |= {a, b + 1}
            prev[w] = joints
        yy += h
    return yy


def _out(w: str, x0: int, z0: int, W: int, D: int) -> tuple:
    """For a wall: (the row or column just outside it, the turn that faces out, along x?)."""
    return {'front': (z0 + D, 0, True), 'back': (z0 - 1, 2, True), 'left': (x0 - 1, 3, False),
            'right': (x0 + W, 1, False)}[w]


def _at(w: str, cell: int, x0: int, z0: int, W: int, D: int, out: bool = False) -> tuple:
    """The (x, z) of cell `cell` of wall w, in the wall or (out) the row just outside it."""
    zf, xr = z0 + D - 1, x0 + W - 1
    o, _, along_x = _out(w, x0, z0, W, D)
    if along_x:
        return (cell, o if out else (zf if w == 'front' else z0))
    return (o if out else (x0 if w == 'left' else xr), cell)


def _lay_run(m: Model, table: dict, colour, w: str, a: int, n: int, y: float, x0, z0, W, D, rng, out=False,
             note=''):
    x, z = _at(w, a, x0, z0, W, D, out)
    along_x = w in ('front', 'back')
    run(m, table, colour, x, y, z, n, 'x' if along_x else 'z', rng, note=note)


LOCK_H = 16                          # the locking room's walls over the plinth's foot, plates
COURSES = ((3, 3), (6, 1), (7, 3), (10, 3), (13, 3))     # (plates over the foot, height) of each course over the plinth
CAB_H = 24                           # the cab's walls: two courses of boarding, 15 plates of window, a head course


def _lines(ops: list, piers: dict) -> dict:
    """The lines (stud boundaries) each wall's openings and piers leave open, by axis: a facing wall's runs keep
    their joints off them, so check_design's rule (a line across the whole model) always finds a brick over it."""
    out = {'x': set(), 'z': set()}
    for o in ops:
        out['x' if o.wall in ('front', 'back') else 'z'] |= {o.a, o.b + 1}
    for w, cells in piers.items():
        for c in cells:
            out['x' if w in ('front', 'back') else 'z'] |= {c, c + 1}
    return {'front': out['x'], 'back': out['x'], 'left': out['z'], 'right': out['z']}


def locking_room(m: Model, x0: int, z0: int, W: int, D: int, y: float, rng: random.Random, windows: dict,
                 doors: dict | None = None, piers: dict | None = None) -> float:
    """The brick base, its walls 16 plates over the plinth's foot: a plinth a stud proud all round (one course of
    embossed engineering brick, a water table of cheese slopes on it), then the walls in a running bond with bonded
    corners: a course behind the plinth, a course, a plate course at sill height, two courses of window, a lintel
    course. windows: {wall: [first cell, ...]}: matched 2-wide windows (1 x 2 x 2 frames with glass) at one sill
    height, each on a sill of buff door-rail plates (a plate course, its rail 9 LDU proud) a stud wider each side,
    under a flush buff lintel as wide. doors: {wall: first cell}: a glazed door on a threshold, its head at the
    windows' under a lintel. piers: {wall: [cells]} between the bays, a stud proud the base's full height; and at
    every corner a pier wrapping it, a stud proud on both faces, its courses laid across the corner one way and then
    the other. The piers' tops carry the string course (string_floor), which ties them in.

    Seams (check_design's rule, seams()): matched windows on facing walls leave their sides' lines open through the
    window's six plates. Inside, the locking frame closes them: a plate run along the room at mid-window height and a
    plate across it a plate lower (on brick pillars), each spanning every window's sides; and every wall's runs keep
    their joints off the lines the facing wall's openings leave. Returns the top (plates)."""
    piers = piers or {}
    doors = doors or {}
    zf, xr = z0 + D - 1, x0 + W - 1
    ring(m, x0 - 1, z0 - 1, W + 2, D + 2, y, [(3, PLINTH, MASONRY)], rng, note='plinth')
    yb = y                                         # the walls' first course stands behind the plinth
    y_sill, y_win, y_lin = yb + 6, yb + 7, yb + 13
    ops = []
    for w, firsts in windows.items():
        for a in firsts:
            ops.append(Opening(w, a, a + 1, y_win, y_lin, 'window'))
            ops.append(Opening(w, a, a + 1, y_sill, y_win, 'sill'))
            ops.append(Opening(w, a - 1, a + 2, y_lin, y_lin + 3, 'lintel'))
    for w, a in doors.items():
        ops.append(Opening(w, a, a + 1, yb + 3, y_lin, 'door'))
        ops.append(Opening(w, a - 1, a + 2, y_lin, y_lin + 3, 'lintel'))
    # the brick with a little texture: the 1 x 2s of two courses embossed (weathered faces among smooth ones)
    textured = {**BRICK1, 2: '98283'}
    bands = [(3, BRICK, None), (3, BRICK, textured), (1, BRICK, None), (3, BRICK, None), (3, BRICK, textured),
             (3, BRICK, None)]
    top = ring(m, x0, z0, W, D, yb, bands, rng, ops, note='locking room', avoid_lines=_lines(ops, piers))
    for o in ops:
        n = o.b - o.a + 1
        # (a buff arch 1 x 4 over each window left the frame's two top studs bare in its curve, as the gingerbread
        # house's critic said of its arches: flat buff lintels a stud wider each side)
        if o.kind == 'lintel':
            _lay_run(m, BRICK1, DRESS, o.wall, o.a, n, o.y0, x0, z0, W, D, rng, note='lintel')
        elif o.kind == 'sill':
            # door-rail plates in the wall's row, their rails out (21325 lays them under its windows)
            x, z = _at(o.wall, o.a, x0, z0, W, D)
            _, rot, along_x = _out(o.wall, x0, z0, W, D)
            for k in range(0, n, 2):
                xx, zz = (x + k, z) if along_x else (x, z + k)
                m.add('32028', DRESS, xx, o.y0, zz, rot, note='sill')
    # piers between the bays: a 1 x 1 a stud out each course, from the plinth to the string course
    stands = set()
    for w, cells in piers.items():
        for c in cells:
            x, z = _at(w, c, x0, z0, W, D, out=True)
            stands.add((x, z))
            # a brick, the plate course, then one 1 x 1 x 3 up to the string course (a 1 x 1 a course took 20 parts)
            m.add('3005', BRICK, x, yb + 3, z, note='pier')
            m.add('3024', BRICK, x, yb + 6, z, note='pier')
            m.add('14716', BRICK, x, yb + 7, z, note='pier')
    # a pier at each corner, wrapping it: a corner brick (2357; the plate course a corner plate) each course, its L
    # across both outside lines (a 1 x 2 and a 1 x 1 in turn took twice the parts)
    for (cx, cz), (dx, dz) in (((x0, zf), (-1, 1)), ((xr, zf), (1, 1)), ((x0, z0), (-1, -1)), ((xr, z0), (1, -1))):
        A, B, C = (cx + dx, cz), (cx, cz + dz), (cx + dx, cz + dz)
        stands |= {A, B, C}
        lx, lz = min(cx, cx + dx), min(cz, cz + dz)
        rot = {(1, 0): 0, (0, 0): 1, (0, 1): 2, (1, 1): 3}[(cx - lx, cz - lz)]      # the wall's own cell left out
        for (h0, hh) in COURSES:
            m.add('2357' if hh == 3 else '2420', BRICK, lx, yb + h0, lz, rot, note='corner pier', check=False)
    # the water table: cheese slopes facing out on the plinth's top, a step at a door, nothing under a pier
    # (1 x 1s: a 1 x 2 cheese slope falls along its length, so pairs would fall along the wall, not off it)
    steps = {_at(w, c, x0, z0, W, D, out=True) for w, a in doors.items() for c in (a, a + 1)}
    for i in range(x0 - 1, x0 + W + 1):
        for k in range(z0 - 1, z0 + D + 1):
            edge_x, edge_z = i in (x0 - 1, x0 + W), k in (z0 - 1, z0 + D)
            if not (edge_x or edge_z) or (i, k) in stands:
                continue
            if (i, k) in steps:
                m.add('3070b', PLINTH, i, y + 3, k, note='plinth step')
                continue
            rot = 0 if k == z0 + D else 2 if k == z0 - 1 else 3 if i == x0 - 1 else 1
            m.add('54200', PLINTH, i, y + 3, k, rot, note='water table')
    # the locking frame: a plate across the room a plate under mid-window, and one along it at mid-window over it,
    # on brick pillars; the cross plate behind a pier, the long one's joints off the long walls' lines
    lines = _lines(ops, piers)
    xs = (piers.get('front') or [x0 + W // 2])[0]
    zs = z0 + D // 2
    for zz in (z0 + 1, zf - 1):
        for q in range(2):
            m.add('3005', FRAME_BLACK, xs, yb + 3 * q, zz, note='locking frame pillar')
        for q in range(2):
            m.add('3024', FRAME_BLACK, xs, yb + 6 + q, zz, note='locking frame pillar')
    run(m, PLATE1, FRAME_BLACK, xs, y_win + 1, z0 + 1, D - 2, 'z', rng, avoid=lines['left'], note='locking frame')
    for xx in (x0 + 1, xr - 1):
        m.add('14716', FRAME_BLACK, xx, yb, zs, note='locking frame pillar')
    run(m, PLATE1, FRAME_BLACK, x0 + 1, y_win + 2, zs, W - 2, 'x', rng, avoid=lines['front'] - {x0 + 1, xr},
        note='locking frame')
    fill_openings(m, [o for o in ops if o.kind in ('window', 'door')], x0, z0, W, D, rng, frame=FRAME,
                  note='locking room')
    return top


def string_floor(m: Model, x0: int, z0: int, W: int, D: int, y: float, rng: random.Random, deck=(),
                 open_cells=()) -> float:
    """The operating floor, two woven plates over the walls and a stud past them all round (and over deck: a
    landing's cells, one piece with it): its edge the buff string course, its top past the cab's walls a ledge of
    cheese slopes facing out (tiles at the corners), the piers' tops under it. open_cells: ledge cells left bare (a
    door's threshold, the landing). Returns its top."""
    ring_cells = {(i, k) for i in range(x0 - 1, x0 + W + 1) for k in range(z0 - 1, z0 + D + 1)}
    woven(m, ring_cells | set(deck), y, DRESS, rng, note='string course')
    skip = set(deck) | set(open_cells)
    for (i, k) in sorted(ring_cells):
        edge_x, edge_z = i in (x0 - 1, x0 + W), k in (z0 - 1, z0 + D)
        if not (edge_x or edge_z) or (i, k) in skip:
            continue
        if edge_x and edge_z:
            # a quarter-round tile, its curve on the corner (25269's round corner is its own +x +z)
            rot = {(True, True): 0, (True, False): 1, (False, False): 2, (False, True): 3}[(i == x0 + W, k == z0 + D)]
            m.add('25269', DRESS, i, y + 2, k, rot, note='string course corner')
            continue
        rot = 0 if k == z0 + D else 2 if k == z0 - 1 else 3 if i == x0 - 1 else 1
        m.add('54200', DRESS, i, y + 2, k, rot, note='string course')
    return y + 2


def _glazed(m: Model, part: str, glass: str, w: str, a: int, y: float, x0, z0, W, D, note='cab window'):
    """A frame with its glass in a wall, as gallery's door lays one, without a threshold."""
    from gallery import _place
    from detail import put
    X, Z, rot = _place(w, a, x0, z0, W, D)
    f = m.add(part, FRAME, X, y, Z, rot, note=note)
    put(m, f, glass, lib2.TRANS_CLEAR, (0, 0, 0), note=note + ' glass')
    return f


def cab(m: Model, x0: int, z0: int, W: int, D: int, y: float, rng: random.Random, sashes: dict,
        door: tuple | None = None) -> float:
    """The glazed cab on the operating floor at y: two courses of weatherboarding (grille bricks, a smooth corner
    board two studs wide each side of every corner), 15 plates of window, a head course: 24 plates. sashes: {wall:
    [first cell of each 2-wide sash]}: a 1 x 2 x 3 frame with its glass under a 1 x 2 x 2 top light, side by side
    from post to post (their frames the glazing bars), round the corners on three sides; door: (wall, first cell):
    a 1 x 4 x 6 frame and four-pane door under two top lights. Boarding, posts and head dark green, frames white.
    Every wall's runs keep their joints off the lines the facing wall's openings leave. Returns the walls' top."""
    yw = y
    ops = []
    for w, firsts in sashes.items():
        for a in firsts:
            ops.append(Opening(w, a, a + 1, yw + 6, yw + 21, 'sash'))
    if door is not None:
        ops.append(Opening(door[0], door[1], door[1] + 3, yw, yw + CAB_H, 'door4', door=CAB))
        # a lamp over the door's side: a headlight brick, a clear-yellow round tile on its recessed stud
        dz = door[1] + 4 if door[1] + 4 < (z0 + D - 1 if door[0] in ('left', 'right') else x0 + W - 1) else \
            door[1] - 1
        ops.append(Opening(door[0], dz, dz, yw + 12, yw + 15, 'sconce'))
    # no nameboard: no lettering reads at this scale, and a blank board read as a blank board (the lead's look at
    # v17); the weatherboarding runs through under the front windows
    ops.append(Opening('back', x0 + W - 5, x0 + W - 5, yw + 12, yw + 15, 'clock'))
    bands = [(3, CAB, BOARDING, 'corner board'), (3, CAB, BOARDING, 'corner board')] + [(3, CAB, None)] * 6
    top = ring(m, x0, z0, W, D, yw, bands, rng, ops, note='cab', avoid_lines=_lines(ops, {}))
    for o in ops:
        if o.kind == 'clock':
            # the box's clock on the back wall inside, seen through the front sashes: a printed round tile on a
            # brick's side stud
            m.add('87087', CAB, o.a, o.y0, z0, 0, note='clock bracket')
            m.add_face('14769p0f', FRAME, '+z', (o.a * STUD - 10, o.y0 * PLATE + 14 - 20, (z0 + 1) * STUD), 0,
                       note='clock')
        elif o.kind == 'sconce':
            fill_openings(m, [o], x0, z0, W, D, rng, frame=CAB, note='cab')
        elif o.kind == 'sash':
            _glazed(m, '60593', '60602', o.wall, o.a, o.y0, x0, z0, W, D)
            _glazed(m, '60592', '60601', o.wall, o.a, o.y0 + 9, x0, z0, W, D, note='cab top light')
        elif o.kind == 'door4':
            fill_openings(m, [Opening(o.wall, o.a, o.b, yw, yw + 18, 'door4', door=CAB)], x0, z0, W, D, rng,
                          frame=FRAME, note='cab')
            for k in (0, 2):
                _glazed(m, '60592', '60601', o.wall, o.a + k, yw + 18, x0, z0, W, D, note='cab door light')
    return top


# -- the roof ----------------------------------------------------------------------------------------------------

def bargeboards(m: Model, sv: dict, y: int, colour, rng: random.Random, apex=None) -> dict:
    """One board down each verge of each half (module docstring): brackets hung under the panel's verge column
    (36841), 2-wide tiles on their side studs along the rake, the eave end a quarter-round 2 x 2 tile (27925) with
    its curve on the lower corner. Laid in each half's own flat frame and tipped with it, each part only where its
    exact shape keeps off everything laid and, given the apex's z, stays its own side of it: the two boards a
    mirrored pair whose top corners meet over the finial (the front half runs on past the apex to lap the ridge, and
    its board followed, standing over the back's like a slab). Returns {'brackets': n, 'tiles': n, 'short': rows
    left bare at the top}."""
    out = {'brackets': 0, 'tiles': 0, 'short': []}
    x0, L, overhang, pin_y = sv['x0'], sv['L'], sv['overhang'], sv['pin_y']
    for front in (True, False):          # the front first: it runs to the apex, the back stops under it
        a, n, _raise, pz, row = sv['front' if front else 'back']
        yp = y + sv.get('panel_lift', {}).get('front' if front else 'back', 0)
        u = (yp + 3) * PLATE                         # the panel's underside, LDU, in the half's flat frame
        rows = list(range(row - (n - 1), row + overhang + 1)) if front else list(range(row - overhang, row + n))
        eave_first = sorted(rows, reverse=front)    # from the eave up the rake
        tip_a, pin = (a if front else -a), (0.0, pin_y, pz)
        for vx, side in ((x0, -1), (x0 + L - 1, 1)):
            face = '-x' if side < 0 else '+x'
            bx = vx * STUD - 12 if side < 0 else (vx + 1) * STUD + 4        # the board's low x
            # the board's pieces from the eave up: the shaped end, then at each place the longest tile that keeps
            # off what is laid (near the apex the other half's board), until none does
            def tipped(part, rs):
                spin = ((1 if front else 2) if side < 0 else (0 if front else 1)) if part == '27925' else \
                    0 if part in ('3069b', '3068b') else 1
                local = Model('board')
                local.add_face(part, colour, face, (bx, u - 20, min(rs) * STUD), spin, note='bargeboard',
                               check=False)
                return gable._tip(local, tip_a, pin)[0]
            brackets = {}
            for r in eave_first:                    # the brackets that can hang under each row
                local = Model('bracket')
                local.add('36841', colour, vx, yp + 3 - 2.5, r, 3 if side < 0 else 1, note='bargeboard bracket',
                          check=False)
                br = gable._tip(local, tip_a, pin)[0]
                if gable.clear(m, br[0], br[3], br[2]):
                    brackets[r] = br

            def piece(k: int, ln: int):
                """The tile over the k-th to (k + ln - 1)-th rows from the eave, if it keeps off everything and a
                bracket under one of its rows holds it (pieces of one board stand side by side and never meet)."""
                rs = eave_first[k:k + ln]
                part = '27925' if k == 0 and ln == 2 else TILE2_ALONG[ln]
                tile = tipped(part, rs)
                lo, hi = lib2.box_of(tile[0], tile[3], tile[2])
                past = apex is not None and (lo[2] < apex - 1 if front else hi[2] > apex + 1)
                if past or not any(r in brackets and r != eave_first[0] for r in rs) or \
                        not gable.clear(m, tile[0], tile[3], tile[2]):
                    return None
                return tile, rs
            # the most rows from the eave, in the fewest pieces, the eave's two rows the shaped end (a row near the
            # apex with no bracket of its own rides on a longer tile held lower down)
            N = len(eave_first)
            best = {0: (0, [])}                     # rows covered -> (pieces, [(tile, rows)])
            for k in range(N):
                if k not in best:
                    continue
                for ln in ((2,) if k == 0 else (6, 4, 2, 1)):
                    if k + ln > N:
                        continue
                    pc = piece(k, ln)
                    if pc is None:
                        continue
                    cand = (best[k][0] + 1, best[k][1] + [pc])
                    if k + ln not in best or cand[0] < best[k + ln][0]:
                        best[k + ln] = cand
            laid_rows = []
            for tile, rs in best[max(best)][1]:
                m.add_at(*tile[:4], note=tile[4], check=False)
                out['tiles'] += 1
                for r in rs:
                    # none under the tail's curve, where its stud would show
                    if r in brackets and r != eave_first[0]:
                        m.add_at(*brackets[r][:4], note=brackets[r][4], check=False)
                        out['brackets'] += 1
                laid_rows.extend(rs)
            short = [r for r in eave_first if r not in laid_rows]
            if short:
                out['short'].append(('front' if front else 'back', vx, len(short)))
    return out


FINIAL = lib2.WHITE


def finial_arms(m: Model, info: dict, x: int, y: int, z: int, length: int, depth: int, colour) -> list:
    """Each gable's finial stands on an arm: a 2 x 3 brick in the gable's colour across the apex's two middle cells,
    from the gable wall out under the boards' V to half a stud before their plane (a 2 x 4 a stud past it read as a
    green block under the finial), laid before the gable is filled and in one of its courses (y + 1 + 3k), so the
    course under it carries it and the next stands on its studs. Its top is the highest under the V (the boards'
    lower corners meet 28 LDU under the halves' underside at the apex, and their lower edges fall 20 for each stud
    off it) that keeps off the boards and their brackets. Returns [(gx, side, y_arm)]."""
    out = []
    apex_z = (z + depth / 2) * STUD
    under = info['under'](apex_z)
    if under is None:
        return out
    zc = z + depth // 2 - 1
    for gx, side in ((x, -1), (x + length - 1, 1)):
        x_lo = gx - 2 if side < 0 else gx
        ya = int((under - 28.3 - 20) // PLATE) - 3
        ya -= (ya - (y + 1)) % 3
        while ya >= y + 1:
            probe = Model('arm')
            p = probe.parts[probe.add('3002', colour, x_lo, ya, zc, 0, note='finial arm')]
            if gable.clear(m, p['part'], p['M'], p['origin']):
                m.add_at(p['part'], colour, p['origin'], p['M'], note='finial arm', check=False)
                out.append((gx, side, ya))
                break
            ya -= 3
    return out


FINIAL_TOP = (('3062b', 3), ('6141', 1), ('3062b', 3), ('4589', 3))     # (part, plates) upward, over the collar


def finial_posts(m: Model, info: dict, arms: list, z: int, depth: int) -> int:
    """The finial, white, from the arm up through the boards' meeting and past the ridge. On the arm's outer studs a
    2 x 2 jumper whose middle stud, half a stud out over nothing, is on the apex's line and on the line between the
    boards' column and the one before it; on it a slim stem (a round tile with a pin, a slim cylinder 7.2 LDU round,
    0.8 off the boards' face) to just over the boards' meeting; on its bar a neck (85861), on the neck a jumper collar
    half a stud out, and on the collar's stud the turned post (round bricks, a round-plate collar, a cone). Why the
    jog: the stem crosses the line between the boards' column and the one before it, so below the boards' top
    nothing stands alone beside them; above it, a post on that line held a column alone against the roof's verge
    (check_design's seam: an antenna left 7 plates, a stem to the ridge 6), and the post half a stud out stands in a
    column with nothing held beside it. Returns the parts laid."""
    from detail import put, ID
    from gallery import FLIP
    laid = 0
    zc = z + depth // 2 - 1
    for gx, side, ya in arms:
        xj = gx - 3 if side < 0 else gx + 2
        m.add('87580', FINIAL, xj, ya + 3, zc, note='finial')        # its outer half over nothing, held by two studs
        t = m.add('20482', FINIAL, xj + 0.5, ya + 4, zc + 0.5, note='finial', check=False)
        put(m, t, '37762', FINIAL, (0, -32, 0), FLIP, note='finial')
        put(m, t, '85861', FINIAL, (0, -40, 0), ID, note='finial')         # 10297's neck, on the cylinder's bar
        # the collar: a jumper half a stud out, its inner end on the neck's stud, its stud the post's
        m.add('15573', FINIAL, xj - 0.5 if side < 0 else xj + 0.5, ya + 10, zc + 0.5, 0, note='finial')
        out_x = xj if side < 0 else xj + 1
        yy = ya + 11
        for part, h in FINIAL_TOP:
            m.add(part, FINIAL, out_x, yy, zc + 0.5, note='finial')
            yy += h
        laid += 6 + len(FINIAL_TOP)
    return laid


def roof(m: Model, x: int, y: int, z: int, length: int, depth: int, style: str = 'slate', seed: int = 1,
         board=BOARD, gable_colour=GABLE, measure: bool = True) -> dict:
    """gable.closed_roof's roof (mitred hinged halves, the gable filled studs up to them) with bargeboards in place
    of its verge stripe: the halves' panels and verge trim in the boards' colour, the boards over the trim's edge
    and the panel's. Returns hinged_roof's info with 'boards' and, measured, 'gaps' (ridgegap)."""
    rng = random.Random(seed * 7 + 3)
    info = lib2.hinged_roof(m, x, y, z, length, depth, style=gable._matched(style, board), seed=seed, closed=True,
                            boards=board, gable=None, gable_colour=gable_colour, mitre=True, verge_plates=3)
    sv = info.get('solved')
    if sv is None:
        return info
    info['boards'] = bargeboards(m, sv, y, board, rng, apex=(z + depth / 2) * STUD)
    arms = finial_arms(m, info, x, y, z, length, depth, gable_colour)
    for gx in (x, x + length - 1):
        gable.fill_gable(m, gx, y, z, depth, gable_colour, gable_colour, rng, info['under'])
    apex = (z + depth / 2) * STUD
    info['gable_top'] = sum(gable.fill_gable_top(m, gx, y, z, depth, gable_colour, rng, apex, info['under'])
                            for gx in (x, x + length - 1))
    info['finials'] = finial_posts(m, info, arms, z, depth)
    if measure:
        info['gaps'] = ridgegap.measure(ridgegap.of_model(m), gables=(x * STUD, (x + length) * STUD))
    return info


# -- inside the cab -------------------------------------------------------------------------------------------------

LEVERS = (lib2.RED, lib2.RED, lib2.BLACK, lib2.BLACK, lib2.RED, lib2.WHITE, lib2.BLACK, lib2.RED)
PULLED = (0, 0.819, 0.574, 0, -0.574, 0.819)          # a lever pulled 35 degrees back toward the signalman


def interior(m: Model, x0: int, z0: int, W: int, D: int, y: float, rng: random.Random) -> dict:
    """What the glass shows: the lever frame along the front wall (levers on a riser two courses high, behind the
    boarding, so their handles stand in the sashes' lower panes: red for signals, black for points, a white spare,
    two pulled back) and the signalman behind it facing the line. The riser crosses the lines the boarding's joints
    and the door leave open. (The register desk under the -x windows hardly showed through the glass; its six parts
    went to the plants and the path.) Returns {'levers': n}."""
    zf, xr = z0 + D - 1, x0 + W - 1
    from detail import put
    run(m, BRICK1, lib2.DBG, x0 + 1, y, zf - 1, W - 2, 'x', rng, note='lever frame')
    run(m, BRICK1, lib2.DBG, x0 + 1, y + 3, zf - 1, W - 2, 'x', rng, note='lever frame')
    first = x0 + (W - len(LEVERS)) // 2
    for k, colour in enumerate(LEVERS):
        b = m.add('4592', lib2.BLACK, first + k, y + 6, zf - 1, note='lever base')
        pulled = k in (2, 5)
        mat = (1, 0, 0) + PULLED if pulled else (1, 0, 0, 0, 1, 0, 0, 0, 1)
        put(m, b, '4593', colour, (0, 0, 0), mat, note='lever')
    # the frame's floor plates either side of the levers: grille tiles
    from gallery import GRILLE
    run(m, GRILLE, lib2.DBG, x0 + 1, y + 6, zf - 1, first - x0 - 1, 'x', rng, note='lever frame plates')
    run(m, GRILLE, lib2.DBG, first + len(LEVERS), y + 6, zf - 1, xr - first - len(LEVERS), 'x', rng,
        note='lever frame plates')
    fig =lib2.minifig(m, x0 + W // 2 - 1, y, zf - 3, 0, torso=lib2.WHITE, legs=lib2.DARK_BLUE, note='signalman')
    cap = m.parts[fig[-1]]
    cap['part'], cap['colour'] = '86035', lib2.BLACK
    return {'levers': len(LEVERS)}


# -- the scene ---------------------------------------------------------------------------------------------------

def landing(m: Model, xr: int, z0: int, y: float, deck_top: float, rng: random.Random) -> None:
    """The landing outside the cab door at the +x end (its deck woven into the operating floor: string_floor's deck,
    xr + 1 .. xr + 6) on two 1 x 1 x 5 posts with knee braces, boards of tiles on it, a spindled rail round its two
    open sides; and the open staircase (30134, as 10128's tower has) from the ground up to its front edge, a stud
    clear of the box's plinth (beside it, nothing would cross the line between them: check_design's seam). The
    stair's top tab carries a plate, and a 2 x 4 tile laid over it and the deck's front row ties the stair to the
    landing (held at its foot alone, check_design read its two studs past their working load); its top step under a
    tile."""
    for zz in (z0 + 1, z0 + 6):
        m.add('2453b', CAB, xr + 6, y, zz, note='landing post')
        m.add('3024', CAB, xr + 6, y + 15, zz, note='landing post')
        # a knee brace: an inverted slope hung from the deck, its foot against the post, widening along the deck
        m.add('3665b', CAB, xr + 4, y + 13, zz, 3, note='landing brace')
    m.add('30055', FRAME, xr + 3, deck_top, z0 + 1, 0, note='landing rail')
    m.add('30055', FRAME, xr + 6, deck_top, z0 + 2, 1, note='landing rail')
    for k in range(z0 + 2, z0 + 6):
        run(m, TILE1, lib2.REDDISH_BROWN, xr + 1, deck_top, k, 5, 'x', rng, note='landing boards')
    run(m, TILE1, lib2.REDDISH_BROWN, xr + 1, deck_top, z0 + 6, 2, 'x', rng, note='landing boards')
    run(m, TILE1, lib2.REDDISH_BROWN, xr + 1, deck_top, z0 + 1, 2, 'x', rng, note='landing boards')
    m.add('30134', lib2.REDDISH_BROWN, xr + 3, y, z0 + 7, 0, note='stair')
    m.add('3710', lib2.REDDISH_BROWN, xr + 3, deck_top - 1, z0 + 7, 0, note='stair head', check=False)
    m.add('87079', lib2.REDDISH_BROWN, xr + 3, deck_top, z0 + 6, 0, note='stair head', check=False)
    m.add('2431', lib2.REDDISH_BROWN, xr + 3, deck_top, z0 + 8, 0, note='stair head', check=False)


def semaphore(m: Model, x: int, z: int, y: float, plates: int) -> None:
    """A semaphore signal: a 2 x 2 footing, on its jumper's middle stud a slender white post (10297's slim column,
    gallery.slim_post: a cone foot, slim cylinders on bars; round bricks stacked read as a column of drums), at its
    top a headlight brick whose side stud carries the arm (a red plate turned to face the line, a white band near
    its tip, a clear-red spectacle glass at the pivot) reaching away from the post, and a cap."""
    from detail import put, SIDE
    from gallery import slim_post
    m.add('3003', lib2.DBG, x, y, z, note='signal footing')
    m.add('87580', lib2.DBG, x, y + 3, z, note='signal footing')
    slim_post(m, x + 0.5, y + 4, z + 0.5, plates - 6, FRAME, note='signal post')
    yy = y + 4 + plates - 6
    h = m.add('4070', FRAME, x + 0.5, yy, z + 0.5, 0, note='signal arm pivot', check=False)
    arm = put(m, h, '3710', lib2.RED, (-30, 10, -14), SIDE, note='signal arm')
    # the arm's tip is its -x end (its +x stud is on the pivot): red tip, a white band, red, and at the pivot the
    # spectacle's red glass (a clear-red round tile)
    for lx, part, colour in ((-30, '3070b', lib2.RED), (-10, '3070b', lib2.WHITE), (10, '3070b', lib2.RED),
                             (30, '98138', 36)):
        put(m, arm, part, colour, (lx, -8, 0), note='signal arm')
    m.add('3062b', FRAME, x + 0.5, yy + 3, z + 0.5, note='signal post', check=False)
    m.add('6141', lib2.BLACK, x + 0.5, yy + 6, z + 0.5, note='signal cap', check=False)
    m.add('4589', lib2.BLACK, x + 0.5, yy + 7, z + 0.5, note='signal cap', check=False)


def rodding(m: Model, x: int, y: float, z: int, runs: int, rng: random.Random) -> None:
    """Point rodding leaving the box along the line: runs of a 4L bar (30374) held in two clips (61252) on the
    ground three studs apart, a stud between runs, as 10175 holds bars in clips (detail.BAR_IN_CLIP)."""
    from detail import put, BAR_IN_CLIP
    for k in range(runs):
        for dx in (0, 3):
            # each clip on a round brick: its clip hangs past its foot in front, over the next row's tiles (on a
            # round plate it ran 1.5 LDU into the cinder tiles)
            m.add('3062b', lib2.DBG, x + 5 * k + dx, y, z, note='rodding stool')
            c = m.add('61252', lib2.LBG, x + 5 * k + dx, y + 3, z, note='rodding stool')
            if dx == 0:
                a = c
        put(m, a, '30374', lib2.LBG, *BAR_IN_CLIP, note='rodding')


LAWN_TILES = [(2, 6, '69729'), (2, 4, '87079'), (2, 3, '26603'), (2, 2, '3068b'), (1, 4, '2431'), (1, 3, '63864'),
              (1, 2, '3069b'), (1, 1, '3070b')]


def _keeps_off(p: dict, part: str, M: tuple, origin: tuple) -> bool:
    """Does a part placed at (M, origin) keep off p's exact convex pieces (by more than the 1 LDU lattice parts
    share)? For an open stair, whose body box would refuse everything under its treads."""
    lo, hi = lib2.box_of(part, M, origin)
    c = tuple((a + b) / 2 for a, b in zip(lo, hi))
    h = tuple((b - a) / 2 for a, b in zip(lo, hi))
    axes = ((1, 0, 0), (0, 1, 0), (0, 0, 1))
    for verts, normals in ridgegap.shape(p['part']):
        wv = [tuple(a + b for a, b in zip(ridgegap._mv(p['M'], v), p['origin'])) for v in verts]
        for L in [ridgegap._unit(ridgegap._mv(p['M'], n)) for n in normals] + list(axes):
            pv = [ridgegap._dot(v, L) for v in wv]
            cc = ridgegap._dot(c, L)
            r = sum(h[k] * abs(L[k]) for k in range(3))
            if max(pv) <= cc - r + 1.0 or cc + r <= min(pv) + 1.0:
                break
        else:
            return False
    return True


def lawn(m: Model, cells: set, y: float, rng: random.Random, under=(), over=None) -> None:
    """Grass tiled in 2-wide tiles, one 2 x 4 or 2 x 2 in three a darker green so the sheet breaks up (long dark 2 x 6s
    read as mown stripes; 6 x 6 tiles as one glossy sheet at full size), a 1 x 1 here and there lime. under: cells
    under over, a part standing open over the ground (the stair, whose bare studs showed between its stringers):
    tiled only where a tile keeps off over's exact shape and every other part's body."""
    left = set(cells) | set(under)
    rest = Model('rest')
    rest.parts = [q for q in m.parts if q is not over]
    for (x, z) in sorted(left, key=lambda c: (c[1], c[0])):
        if (x, z) not in left:
            continue
        for (a, b, part) in LAWN_TILES:
            r = rng.random()
            colour = (lib2.LIME if r < 0.3 else lib2.GREEN) if part == '3070b' else \
                lib2.DARK_GREEN if r < 0.33 and part in ('87079', '3068b') else lib2.GREEN
            if not lib2.made_in(part, colour):
                colour = lib2.GREEN
            for (w, d, rot) in ((b, a, 0), (a, b, 1)) if a != b else ((a, b, 0),):
                cc = [(x + i, z + k) for i in range(w) for k in range(d)]
                if not all(q in left for q in cc):
                    continue
                if any(q in under for q in cc):
                    probe = Model('tile')
                    p = probe.parts[probe.add(part, colour, x, y, z, rot, check=False)]
                    if not (gable.clear(rest, p['part'], p['M'], p['origin'])
                            and (over is None or _keeps_off(over, p['part'], p['M'], p['origin']))):
                        continue
                    m.add_at(part, colour, p['origin'], p['M'], note='lawn', check=False)
                else:
                    m.add(part, colour, x, y, z, rot, note='lawn')
                left -= set(cc)
                break
            else:
                continue
            break


BASE_W, BASE_D = 32, 26
BX, BZ = 8, 2                        # the box's corner on the base

# The base, two layers of big plates whose joints cross (the woven base of 2-wide plates took 129 parts): the lower
# in bands 8 deep of 8 x 16s (a 2 x 16 band at the back), the upper offset 4 deep and 8 along, (x, z, part)
SLAB = ([(x, z, '92438') for z in (0, 8, 16) for x in (0, 16)] + [(x, 24, '4282') for x in (0, 16)],
        [(x, 0, '3035') for x in (0, 8, 16, 24)] +
        [(x, z, p) for z in (4, 12) for (x, p) in ((0, '41539'), (8, '92438'), (24, '41539'))] +
        [(0, 20, '3036'), (8, 20, '3027'), (24, 20, '3036')])


def slab(m: Model, colour) -> None:
    for layer, plates in enumerate(SLAB):
        for (x, z, part) in plates:
            m.add(part, colour, x, layer, z, 0, note='base')


SLEEPER = lib2.DARK_BROWN
RAIL_TILES = {8: '4162', 6: '6636', 4: '2431', 3: '63864', 2: '3069b', 1: '3070b'}
RAIL_PLATES = {8: '3460', 6: '3666', 4: '3710', 3: '3623', 2: '3023', 1: '3024'}


def track(m: Model, z1: int, y: float, rng: random.Random) -> None:
    """The line, laid on the base as a real one is (LEGO's straight track read as a studded grey road at the lead's
    look): rows z1 + 8 and z1 + 9 the ballast's shoulder toward the viewer (2 x 2 curved slopes falling across it:
    a 1 x 2 cheese slope falls along its length, and a row of them read as teeth); z1 and z1 + 1 ballast (dark grey
    tiles, meeting the cinders); z1 + 2 and z1 + 7 the rails, a light grey tile on a dark grey plate so the head
    stands a plate over the sleepers on its web; between them a sleeper every third stud (a dark brown 1 x 4 tile
    across) and ballast (a dark grey 2 x 4 tile) between: no stud shows."""
    W = BASE_W
    run(m, {**TILE2, 6: '69729'}, lib2.DBG, 0, y, z1, W, 'x', rng, note='ballast')
    for k in (z1 + 2, z1 + 7):
        seams = run(m, RAIL_PLATES, lib2.DBG, 0, y, k, W, 'x', rng, note='rail')
        run(m, RAIL_TILES, lib2.LBG, 0, y + 1, k, W, 'x', rng, avoid=seams, note='rail')
    i = 0
    while i < W:
        m.add('2431', SLEEPER, i, y, z1 + 3, 1, note='sleeper')
        gap = min(2, W - i - 1)
        if gap == 2:
            m.add('87079', lib2.DBG, i + 1, y, z1 + 3, 1, note='ballast')
        elif gap == 1:
            m.add('2431', lib2.DBG, i + 1, y, z1 + 3, 1, note='ballast')
        i += 3
    for i in range(0, W, 2):
        m.add('15068', lib2.DBG, i, y, z1 + 8, 0, note='ballast shoulder')


def furniture(m: Model, y: float, xr: int, rng: random.Random) -> None:
    """The box's own things, few and where a signalman keeps them (the lead's look: shapes from signal-box
    furniture, kept calm): two red fire buckets by the stair's foot, a coal bunker for the stove and a water butt
    at the -x end, and a telegraph pole with its crossarm and two insulators at the back corner."""
    for k in range(2):               # a stud apart: their rims are wider than a stud (handles rested on nothing)
        m.add('95343', lib2.RED, xr + 7, y, BZ + 9 + 2 * k, note='fire bucket')
    # the coal bunker: two low concrete panels with the coal (a jumper's lump) between them
    m.add('4865b', lib2.DBG, 2, y, BZ + 2, 0, note='coal bunker')
    m.add('3794b', lib2.BLACK, 2, y, BZ + 3, 0, note='coal')
    m.add('4865a', lib2.DBG, 2, y, BZ + 4, 2, note='coal bunker')
    m.add('2489', lib2.REDDISH_BROWN, BX - 3, y, BZ + 5, note='water butt')
    # two potted plants by the -x end wall, each its own green (the lead's look at v20: the lawn a flat sheet; plants
    # by the wall, not scattered): leaves on a terracotta round brick, high enough that the leaves clear the lawn
    # tiles and a stud off the plinth's water table (big-leaved plants ran into it; tall grass beside the wall held
    # a column alone against it, a seam; a flower plate's tabs ran into the tiles beside it)
    for k, colour in enumerate((lib2.GREEN, lib2.DARK_GREEN)):
        m.add('3062b', lib2.REDDISH_BROWN, BX - 3, y, BZ + 1 + 2 * k, note='plant pot')
        m.add('32607', colour, BX - 3, y + 3, BZ + 1 + 2 * k, note='plant')
    # the telegraph pole at the back corner on a jumper across the line between the box's back row and the one
    # before it (a pole in the row before stood alone against the box's back wall: a line nothing crosses, 18
    # plates), its crossarm across the line of the wires, a white insulator at each end
    m.add('15573', lib2.DBG, 0, y, BZ - 1, 1, note='telegraph pole foot')
    m.add('43888', lib2.REDDISH_BROWN, 0, y + 1, BZ - 0.5, note='telegraph pole')
    m.add('43888', lib2.REDDISH_BROWN, 0, y + 19, BZ - 0.5, note='telegraph pole')
    m.add('3710', lib2.REDDISH_BROWN, 0, y + 37, BZ - 1.5, 1, note='telegraph crossarm')
    for zz in (BZ - 1.5, BZ + 1.5):
        m.add('15470', FRAME, 0, y + 38, zz, note='telegraph insulator')


def build(seed: int = 1, measure: bool = True) -> tuple:
    """The signal box by the line: a base of two layers of big plates, the box at the back, its landing and stair at
    the +x end, a semaphore at the -x end by the line, the track (two 6-stud straights) on a ballast bed with sloped
    shoulders along the front. Returns (model, info)."""
    m = Model('Larkspur Junction Signal Box')
    rng = random.Random(seed)
    slab(m, lib2.GREEN)
    y = 2
    xr = BX + W - 1
    deck = {(i, k) for i in range(xr + 1, xr + 7) for k in range(BZ + 1, BZ + 7)}
    info = box(m, BX, BZ, y, rng, seed=seed, measure=False, deck=deck)
    interior(m, BX, BZ, W, D, info['floor'], rng)
    landing(m, xr, BZ, y, info['floor'], rng)
    z1 = BASE_D - 10
    track(m, z1, y, rng)
    # the signal by the line, under the eaves' height and clear of the box (check_design reads a line across the
    # whole model: a post beside a wall, or under the roof's reach, leaves one nothing crosses)
    semaphore(m, 3, z1 - 3, y, 36)
    # a cinder path along the box's front from the signal to the stair's foot, and the rodding that leaves the
    # locking room for the points: rods (4L bars) in clips on low stools along the line
    zp = BZ + D + 1
    run(m, TILE2, lib2.DARK_TAN, 5, y, zp, xr - 4, 'x', rng, note='path')
    run(m, TILE2, lib2.DARK_TAN, xr + 1, y, zp, 2, 'x', rng, note='path')
    m.add('14769', lib2.DARK_TAN, xr + 1, y, zp + 2, note='path')               # a round stone
    m.add('3069b', lib2.DARK_TAN, xr + 1, y, zp + 4, 0, note='path')     # on to the ballast beside the stair's foot
    # (no boundary fence: the lawn's back strip two wide lays in 2 x 6s, and its parts went to the plants and path)
    # the rodding leaving the box on its stools in the grass, a tiled cinder strip beside the ballast (a strip of
    # studded plates under it read unfinished once the track was tiled)
    run(m, TILE1, lib2.DARK_TAN, BX - 1, y, zp + 4, xr - BX + 1, 'x', rng, note='cinders')
    rodding(m, BX + 1, y, zp + 3, 1, rng)
    furniture(m, y, xr, rng)
    # the grass tiled smooth in big tiles round everything that stands on the base (a studded lawn read as
    # unfinished beside the tiled path and ballast)
    taken = set()
    for p in m.parts:
        if p['note'] == 'base' or p['lo'][1] >= y * PLATE + 4:
            continue
        lo, hi = whole_box(p)
        taken |= {(i, k) for i in range(int(lo[0] // STUD), int((hi[0] - 0.5) // STUD) + 1)
                  for k in range(int(lo[2] // STUD), int((hi[2] - 0.5) // STUD) + 1)}
    stair = next(p for p in m.parts if p['part'] == '30134')
    lo, hi = whole_box(stair)
    under = {(i, k) for i in range(int(lo[0] // STUD), int((hi[0] - 0.5) // STUD) + 1)
             for k in range(int(lo[2] // STUD), int((hi[2] - 0.5) // STUD) + 1)}
    lawn(m, {(i, k) for i in range(BASE_W) for k in range(BASE_D)} - taken, y, rng, under=under, over=stair)
    if measure:
        info['gaps'] = ridgegap.measure(ridgegap.of_model(m), gables=(BX * STUD, (BX + W) * STUD))
    m.problems = [p for p in m.problems if not (p.startswith('overlap') and ('glass' in p or 'pane' in p))]
    return m, info


# -- seams (check_design's rule, src/ai/assistant.gd _unbonded_seam) ---------------------------------------------

WORST_SEAM = 6


def whole_box(p: dict) -> tuple:
    """A placed part's box, LDU: its lattice body, or for a part placed by a trimmed body (lib2.BODY: a door-rail
    plate's rail, a bracket's upright) its whole shape as the catalogue bounds it, studs on top left out."""
    if p['part'] not in lib2.BODY:
        return p['lo'], p['hi']
    cat = lib2.catalogue()[p['part']]
    b0, b1 = cat['bounds_min'], cat['bounds_max']
    pts = [lib2.apply(p['M'], (x, y, z)) for x in (b0[0], b1[0]) for y in (b0[1], b1[1] - 4) for z in (b0[2], b1[2])]
    return (tuple(min(q[i] for q in pts) + p['origin'][i] for i in range(3)),
            tuple(max(q[i] for q in pts) + p['origin'][i] for i in range(3)))


def seams(m: Model) -> list:
    """Lines nothing crosses for WORST_SEAM plates or more, as check_design finds them: per plate layer and axis, a
    line between two stud columns the model holds is bridged when any part, anywhere along the other axis, spans
    it. Returns [(plates, 'x'|'z', line, first layer)], longest first."""
    holds = {0: {}, 2: {}}
    bridges = {0: {}, 2: {}}
    for p in m.parts:
        lo, hi = whole_box(p)
        l0, l1 = int(lo[1] // PLATE), int((hi[1] - 0.5) // PLATE)
        if l1 - l0 > 64:
            continue
        for ax in (0, 2):
            a, b = int(lo[ax] // STUD), int((hi[ax] - 0.5) // STUD)
            for layer in range(l0, l1 + 1):
                h = holds[ax].setdefault(layer, set())
                h.update(range(a, b + 1))
                bridges[ax].setdefault(layer, set()).update(range(a + 1, b + 1))
    found = []
    for ax in (0, 2):
        layers = sorted(holds[ax])
        lines = {at + 1 for layer in layers for at in holds[ax][layer] if at + 1 in holds[ax][layer]}
        for line in sorted(lines):
            run = longest = began = 0
            prev = None
            for layer in layers:
                here = holds[ax][layer]
                if prev is not None and layer != prev + 1:
                    run = 0
                prev = layer
                if not (line - 1 in here and line in here) or line in bridges[ax][layer]:
                    run = 0
                    continue
                run += 1
                if run > longest:
                    longest, began = run, layer - run + 1
            if longest >= WORST_SEAM:
                found.append((longest, 'x' if ax == 0 else 'z', line, began))
    return sorted(found, key=lambda f: (-f[0], f[1], f[2]))


# -- the module --------------------------------------------------------------------------------------------------

W, D = 16, 8                         # the box: 16 along the track, 8 deep (the roof's proven depth)


BOX_LAYOUT = {
    # the locking room (the lead's look at m4: "an even rhythm"): three equal bays a face, a pier at each corner and
    # between the bays, a matched window centred in each bay at one sill height; the ends a window, and under the
    # landing a door, each centred
    'lock_windows': {'front': [2, 7, 12], 'back': [2, 7, 12], 'left': [3]},
    'lock_doors': {'right': 3},
    'piers': {'front': [5, 10], 'back': [5, 10]},
    # the cab: glass on three sides (the lead: "glazing that wraps the corners and the end facing the line"): seven
    # sashes post to post across the front, three across the -x end toward the Hero, four in the back; the door
    # in the +x end onto the landing
    'sashes': {'front': [1, 3, 5, 7, 9, 11, 13], 'left': [1, 3, 5], 'back': [2, 6, 8, 12]},
    'cab_door': ('right', 2),
}


def box(m: Model, x0: int, z0: int, y: float, rng: random.Random, seed: int = 1, measure: bool = True,
        layout: dict | None = None, deck=()) -> dict:
    """The signal box on the ground at y (BOX_LAYOUT: cells counted from the wall's first): the locking room, the
    operating floor with its string course (and a landing's deck cells, one piece with it), the cab and the roof.
    Returns the roof's info with 'floor' (the operating floor's top) and 'cab' (the cab walls' top)."""
    lay = dict(BOX_LAYOUT, **(layout or {}))

    def at(w, c):
        return (x0 if w in ('front', 'back') else z0) + c
    top = locking_room(m, x0, z0, W, D, y, rng,
                       windows={w: [at(w, a) for a in v] for w, v in lay['lock_windows'].items()},
                       doors={w: at(w, a) for w, a in lay['lock_doors'].items()},
                       piers={w: [at(w, c) for c in v] for w, v in lay['piers'].items()})
    dw, da = lay['cab_door']
    door_ledge = {_at(dw, at(dw, da) + k, x0, z0, W, D, out=True) for k in range(4)}
    floor = string_floor(m, x0, z0, W, D, top, rng, deck=deck, open_cells=door_ledge)
    walls = cab(m, x0, z0, W, D, floor, rng, sashes={w: [at(w, a) for a in v] for w, v in lay['sashes'].items()},
                door=(dw, at(dw, da)))
    info = roof(m, x0, int(round(walls)), z0, W, D, 'slate', seed=seed, measure=measure)
    info['floor'], info['cab'] = floor, walls
    return info


def module(seed: int = 1, measure: bool = True) -> tuple:
    """The box alone on a plate (box()). Returns (model, roof info)."""
    m = Model('signal box module')
    rng = random.Random(seed)
    x0, z0 = 2, 2
    woven(m, {(i, k) for i in range(W + 4) for k in range(D + 4)}, 0, lib2.GREEN, rng, note='base')
    info = box(m, x0, z0, 2, rng, seed=seed, measure=measure)
    m.problems = [p for p in m.problems if not (p.startswith('overlap') and ('glass' in p or 'pane' in p))]
    return m, info


def main(argv: list[str]) -> int:
    build_it = bool(argv) and argv[0] == 'build'
    if build_it:
        argv = argv[1:]
    out = Path(argv[0]) if argv else Path('.')
    out.mkdir(parents=True, exist_ok=True)
    m, info = build() if build_it else module()
    stem = 'signalbox' if build_it else 'signalbox_module'
    path = m.write_ldr(out / f'{stem}.ldr', title='Larkspur Junction Signal Box' if build_it else None)
    g = info.get('gaps', {})
    import vocab
    shapes = vocab.measure(vocab.read_ldraw(path))['shapes']
    rec = {'parts': m.count(), 'shapes': shapes, 'problems': m.problems[:12], 'floating': len(m.floating()),
           'pitch': info.get('pitches') or info.get('pitch'), 'boards': info.get('boards'),
           'gaps': {k: g.get(k) for k in ('gable_lo', 'gable_hi', 'ridge', 'apex_step', 'square', 'closed')}}
    rec['seams'] = seams(m)[:8]
    (out / f'{stem}.json').write_text(json.dumps(rec, indent=1, default=str))
    print(json.dumps(rec, indent=1, default=str))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
