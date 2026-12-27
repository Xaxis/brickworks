"""signalbox: a railway signal box, built the way official sets and top MOCs build one.

A signal box is known by its brick locking room on a plinth, piers between its windows, a glazed timber cab over
it where the signalman works the levers, a slate gable roof with deep bargeboards, and an outside stair to the cab
door. 10128 Train Level Crossing (LDraw's Official Model Repository, CCAL 2.0) builds its signal tower that way at
City scale: a brick base, a glazed cab cantilevered on inverted slopes, an open staircase (30134) to a landing.
Patterns only, never a recreation.

What the lead's look at techridge's vignette asked of the next build (bench/results/techridge-2026-12-27), and how
this module answers each:

- a verge that reads as one board with a shaped end, its underside hidden (the vignette's verge was a stair of
  plate edges, and the far half's stripe showed rows of plate tubes from the Hero). `bargeboards`: on each half's
  verge column, under every row, a bracket hangs from the panel by its top stud (36841, its upright a stud past the
  panel's edge, a side stud facing out), and 2-wide tiles stand on those side studs along the rake: one smooth
  board 40 LDU deep from 20 under the panel to 20 over it, its outer face 12 past the panel's edge, the verge trim
  of plates and a tile standing over it set back. The board hangs 12 LDU lower than anything under the overhang, so
  from the Hero (elevated 26 degrees) no ray reaches the brackets or the panel's underside: no soffit is needed. At
  the eave the board ends in a quarter-round 2 x 2 tile (27925) turned so its curve takes the lower corner: a
  shaped tail, as signal boxes' bargeboards end.
- walls of three depths a bay, not five (10264's: window, pier 20, plinth 20): `locking_room`: a plinth of
  engineering-brick masonry a stud proud all round under a water table of cheese slopes; piers a stud proud between
  the window bays, tied into the wall every other course by a 1 x 2 turned across it; each window 2 wide on a sill
  one plate thick and a stud proud with a tile on its nose, under a flat lintel one course of buff brick flush with
  the wall. No quoins, no jambs: two treatments a face.
- bonded corners (the vignette's walls were laid apart: check_design's seam): every ring here (`ring`) gives the
  corner cell to the front and back walls on one course and to the ends on the next, so no line runs up a corner.

Frame (lib2's): x studs across (along the track), z studs deep (front +z, toward the track), y plates up.

    python3 tools/designlib/signalbox.py OUTDIR          the module: the box on a plate, its .ldr and numbers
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
from gallery import Opening, fill_openings, BRICK1, PLATE1, TILE1  # noqa: E402

BRICK = lib2.REDDISH_BROWN          # the locking room's brick
PLINTH = lib2.DBG                   # engineering brick
DRESS = lib2.TAN                    # buff dressings: sills, lintels, pier caps
CAB = lib2.DARK_GREEN               # the cab's boarding, the bargeboards, the doors
FRAME = lib2.WHITE                  # window frames and the posts between them
GABLE = lib2.WHITE                  # the gables' infill
BOARD = lib2.DARK_GREEN

MASONRY = {1: '3005', 2: '98283', 4: '15533'}
BOARDING = {2: '2877', 1: '3005'}   # 1 x 2 bricks with grille: weatherboarding laid along the course
TILE2_ALONG = {6: '69729', 4: '87079', 2: '3068b', 1: '3069b'}   # 2-wide tiles by their length along the rake

# A down bracket's body for placing is its 1 x 1 plate and the upright under it: its side stud (and the 4 LDU its
# upright stands past the plate) left out, or a bracket turned to face -x would stand a stud off its cell.
lib2.BODY['36841'] = (-10, -20, -10, 10, 0, 10)
BRACKET_STUD = (-10, 14)            # its side stud: 10 under its top, the upright's face 14 off its middle


# -- walls -------------------------------------------------------------------------------------------------------

def ring(m: Model, x0: int, z0: int, W: int, D: int, y: float, bands: list, rng: random.Random, openings=(),
         start: int = 0, note: str = 'wall') -> float:
    """Four walls a stud thick round x0..x0+W-1, z0..z0+D-1, from y plates up, course by course; bands: (height in
    plates, colour, part table or None). The corner cell belongs to the front and back on one course and to the ends
    on the next (start: which first), so every corner is bonded; joints keep off the course below's (a running
    bond). openings (gallery.Opening on 'front', 'back', 'left', 'right') are left open. Returns the top."""
    zf, xr = z0 + D - 1, x0 + W - 1
    prev = {w: set() for w in ('front', 'back', 'left', 'right')}
    yy = y
    for bi, (h, colour, table) in enumerate(bands):
        fronts_own = (bi + start) % 2 == 0
        tb = table or (BRICK1 if h == 3 else PLATE1)
        for w in ('front', 'back', 'left', 'right'):
            along_x = w in ('front', 'back')
            if along_x:
                lo, hi = (x0, xr) if fronts_own else (x0 + 1, xr - 1)
                fixed = zf if w == 'front' else z0
            else:
                lo, hi = (z0, zf) if not fronts_own else (z0 + 1, zf - 1)
                fixed = x0 if w == 'left' else xr
            cells = [c for c in range(lo, hi + 1) if not any(o.blocks(w, c, yy, yy + h) for o in openings)]
            joints = set()
            for seg in lib2._segments(cells):
                a, b = seg[0], seg[-1]
                joints |= run(m, tb, colour, a if along_x else fixed, yy, fixed if along_x else a, b - a + 1,
                              'x' if along_x else 'z', rng, avoid=prev[w], note=note)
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
PIER_COURSES = ((3, 3), (6, 1), (7, 3), (10, 3), (13, 3))     # (plates over the foot, height) of each course


def locking_room(m: Model, x0: int, z0: int, W: int, D: int, y: float, rng: random.Random, windows: dict,
                 doors: dict | None = None, piers: dict | None = None) -> float:
    """The brick base: a plinth a stud proud all round (one course of embossed masonry, a water table of cheese
    slopes on it), then the walls in a running bond with bonded corners, 16 plates: a course behind the plinth, a
    course, a plate course at sill height, two courses of window, a lintel course. windows: {wall: [(first cell,
    pad), ...]}: a 2-wide window (a 1 x 2 x 2 frame with its glass) on a sill of buff door-rail plates (32028: a
    plate course, its rail 9 LDU proud), under a buff lintel flush with the wall, both `pad` studs wider each side
    (0 between two piers). doors: {wall: first cell}: a glazed door on a threshold, its top at the windows' under the
    same lintel. piers: {wall: [cells]} a stud proud, tied into the wall by a 1 x 2 across it every other course, a
    buff cheese slope on top. Returns the top (plates)."""
    piers = piers or {}
    doors = doors or {}
    ring(m, x0 - 1, z0 - 1, W + 2, D + 2, y, [(3, PLINTH, MASONRY)], rng, note='plinth')
    yb = y                                         # the walls' first course stands behind the plinth
    y_sill, y_win, y_lin = yb + 6, yb + 7, yb + 13
    ops = []
    for w, wins in windows.items():
        for a, pad in wins:
            ops.append(Opening(w, a, a + 1, y_win, y_lin, 'window'))
            ops.append(Opening(w, a - pad, a + 1 + pad, y_sill, y_win, 'sill'))
            ops.append(Opening(w, a - pad, a + 1 + pad, y_lin, y_lin + 3, 'lintel'))
    for w, a in doors.items():
        ops.append(Opening(w, a, a + 1, yb + 3, y_lin, 'door'))
        ops.append(Opening(w, a, a + 1, y_lin, y_lin + 3, 'lintel'))
    ties = set()
    for w, cells in piers.items():
        for c in cells:
            for k, (h0, hh) in enumerate(PIER_COURSES):
                if k % 2 == 0:                     # a tie: a 1 x 2 across the wall and the pier's row
                    ops.append(Opening(w, c, c, yb + h0, yb + h0 + hh, 'tie'))
                    ties.add((w, c, h0))
    bands = [(3, BRICK, None), (3, BRICK, None), (1, BRICK, None), (3, BRICK, None), (3, BRICK, None),
             (3, BRICK, None)]
    top = ring(m, x0, z0, W, D, yb, bands, rng, ops, note='locking room')
    for o in ops:
        n = o.b - o.a + 1
        if o.kind == 'lintel':
            _lay_run(m, BRICK1, DRESS, o.wall, o.a, n, o.y0, x0, z0, W, D, rng, note='lintel')
        elif o.kind == 'sill':
            # door-rail plates in the wall's row, their rails out (21325 lays them under its windows)
            x, z = _at(o.wall, o.a, x0, z0, W, D)
            _, rot, along_x = _out(o.wall, x0, z0, W, D)
            for k in range(0, n, 2):
                xx, zz = (x + k, z) if along_x else (x, z + k)
                if rot == 0:
                    m.add('32028', DRESS, xx, o.y0, zz, 0, note='sill')
                elif rot == 2:
                    m.add('32028', DRESS, xx, o.y0, zz, 2, note='sill')
                else:
                    m.add('32028', DRESS, xx, o.y0, zz, rot, note='sill')
    for w, cells in piers.items():
        orow, rot, along_x = _out(w, x0, z0, W, D)
        for c in cells:
            for (h0, hh) in PIER_COURSES:
                yy = yb + h0
                if (w, c, h0) in ties:
                    x, z = _at(w, c, x0, z0, W, D)
                    part = '3004' if hh == 3 else '3023b'
                    if along_x:
                        m.add(part, BRICK, x, yy, min(z, orow), 1, note='pier tie')
                    else:
                        m.add(part, BRICK, min(x, orow), yy, z, 0, note='pier tie')
                else:
                    x, z = _at(w, c, x0, z0, W, D, out=True)
                    m.add('3005' if hh == 3 else '3024', BRICK, x, yy, z, note='pier')
            x, z = _at(w, c, x0, z0, W, D, out=True)
            m.add('54200', DRESS, x, yb + LOCK_H, z, rot, note='pier cap')
    # the water table: cheese slopes facing out on the plinth's top, a tile at a corner, a step at a door, nothing
    # under a pier
    stands = {_at(w, c, x0, z0, W, D, out=True) for w, cells in piers.items() for c in cells}
    steps = {_at(w, c, x0, z0, W, D, out=True) for w, a in doors.items() for c in (a, a + 1)}
    for i in range(x0 - 1, x0 + W + 1):
        for k in range(z0 - 1, z0 + D + 1):
            edge_x, edge_z = i in (x0 - 1, x0 + W), k in (z0 - 1, z0 + D)
            if not (edge_x or edge_z) or (i, k) in stands:
                continue
            if (edge_x and edge_z) or (i, k) in steps:
                m.add('3070b', PLINTH, i, y + 3, k, note='plinth step' if (i, k) in steps else 'plinth corner')
                continue
            rot = 0 if k == z0 + D else 2 if k == z0 - 1 else 3 if i == x0 - 1 else 1
            m.add('54200', PLINTH, i, y + 3, k, rot, note='water table')
    fill_openings(m, [o for o in ops if o.kind in ('window', 'door')], x0, z0, W, D, rng, frame=FRAME,
                  note='locking room')
    return top


def _sash(m: Model, w: str, a: int, y: float, x0, z0, W, D, note='cab window'):
    """A tall sash: a 1 x 2 x 3 frame with its glass, as gallery's door lays it, without the threshold."""
    from gallery import _place
    from detail import put
    X, Z, rot = _place(w, a, x0, z0, W, D)
    f = m.add('60593', FRAME, X, y, Z, rot, note=note)
    put(m, f, '60602', lib2.TRANS_CLEAR, (0, 0, 0), note=note + ' glass')


def cab(m: Model, x0: int, z0: int, W: int, D: int, y: float, rng: random.Random, sashes: dict,
        door: tuple | None = None) -> float:
    """The operating floor and the glazed cab: a floor of two woven plates (its edge a timber cill all round), two
    courses of weatherboarding (grille bricks), three of window, one head course: 20 plates. sashes: {wall: [first
    cell of each 2-wide sash]} (side by side they glaze a front from post to post, their frames the glazing bars);
    door: (wall, first cell) a 1 x 4 x 6 frame and four-pane door the cab's height. Boarding, posts and head dark
    green, the frames white. Returns the walls' top."""
    woven(m, {(i, k) for i in range(x0, x0 + W) for k in range(z0, z0 + D)}, y, CAB, rng, note='operating floor')
    yw = y + 2
    ops = []
    for w, firsts in sashes.items():
        for a in firsts:
            ops.append(Opening(w, a, a + 1, yw + 6, yw + 15, 'sash'))
    if door is not None:
        ops.append(Opening(door[0], door[1], door[1] + 3, yw, yw + 18, 'door4', door=CAB))
    bands = [(3, CAB, BOARDING), (3, CAB, BOARDING), (3, CAB, None), (3, CAB, None), (3, CAB, None),
             (3, CAB, None)]
    top = ring(m, x0, z0, W, D, yw, bands, rng, ops, note='cab')
    for o in ops:
        if o.kind == 'sash':
            _sash(m, o.wall, o.a, o.y0, x0, z0, W, D)
    fill_openings(m, [o for o in ops if o.kind == 'door4'], x0, z0, W, D, rng, frame=FRAME, note='cab')
    return top


# -- the roof ----------------------------------------------------------------------------------------------------

def bargeboards(m: Model, sv: dict, y: int, colour, rng: random.Random) -> dict:
    """One board down each verge of each half (module docstring): brackets hung under the panel's verge column
    (36841), 2-wide tiles on their side studs along the rake, the eave end a quarter-round 2 x 2 tile (27925) with
    its curve on the lower corner. Laid in each half's own flat frame and tipped with it; the back half first, then
    the front, each part only where its exact shape keeps off everything laid (at the apex the front's board stops
    against the back's). Returns {'brackets': n, 'tiles': n, 'short': rows left bare at the top}."""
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
                if not any(r in brackets and r != eave_first[0] for r in rs) or \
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


def roof(m: Model, x: int, y: int, z: int, length: int, depth: int, style: str = 'slate', seed: int = 1,
         board=BOARD, gable_colour=GABLE, measure: bool = True) -> dict:
    """gable.closed_roof's roof (mitred hinged halves, the gable filled studs up to them) with bargeboards in place
    of its verge stripe: the halves' panels and verge trim in the boards' colour, the boards over the trim's edge
    and the panel's. Returns hinged_roof's info with 'boards' and, measured, 'gaps' (ridgegap)."""
    rng = random.Random(seed * 7 + 3)
    info = lib2.hinged_roof(m, x, y, z, length, depth, style=gable._matched(style, board), seed=seed, closed=True,
                            boards=board, gable=None, gable_colour=gable_colour, mitre=True)
    sv = info.get('solved')
    if sv is None:
        return info
    info['boards'] = bargeboards(m, sv, y, board, rng)
    for gx in (x, x + length - 1):
        gable.fill_gable(m, gx, y, z, depth, gable_colour, gable_colour, rng, info['under'])
    apex = (z + depth / 2) * STUD
    info['gable_top'] = sum(gable.fill_gable_top(m, gx, y, z, depth, gable_colour, rng, apex, info['under'])
                            for gx in (x, x + length - 1))
    if measure:
        info['gaps'] = ridgegap.measure(ridgegap.of_model(m), gables=(x * STUD, (x + length) * STUD))
    return info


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

W, D = 14, 8                         # the box: 14 along the track, 8 deep (the roof's proven depth)


BOX_LAYOUT = {
    # the locking room: the front's bays c . w w . p w w p . w w . c; the back a door and a window, the ends a
    # window each, every opening placed off the lines of the wall facing it (check_design reads a line through the
    # whole model: a window's side is bridged by the opposite wall's bricks, so two walls with openings on the same
    # lines leave a seam their height)
    # (placed by searching every door and window cell with seams(): the only clean layouts put the door in an end)
    'lock_windows': {'front': [(2, 1), (6, 0), (10, 1)], 'back': [(3, 1)], 'left': [(2, 1)]},
    'lock_doors': {'right': 3},
    'piers': {'front': [5, 8]},
    # the cab: six sashes across the front, a pair in the back and in the +x end off the front's and the door's
    # lines, the door in the -x end for the stair
    'sashes': {'front': [1, 3, 5, 7, 9, 11], 'back': [4, 6], 'right': [1, 3]},
    'cab_door': ('left', 2),
}


def box(m: Model, x0: int, z0: int, y: float, rng: random.Random, seed: int = 1, measure: bool = True,
        layout: dict | None = None) -> dict:
    """The signal box on the ground at y (BOX_LAYOUT: cells counted from the wall's first): the locking room, the
    cab and the roof. Returns the roof's info."""
    lay = dict(BOX_LAYOUT, **(layout or {}))

    def at(w, c):
        return (x0 if w in ('front', 'back') else z0) + c
    top = locking_room(m, x0, z0, W, D, y, rng,
                       windows={w: [(at(w, a), pad) for a, pad in v] for w, v in lay['lock_windows'].items()},
                       doors={w: at(w, a) for w, a in lay['lock_doors'].items()},
                       piers={w: [at(w, c) for c in v] for w, v in lay['piers'].items()})
    walls = cab(m, x0, z0, W, D, top, rng,
                sashes={w: [at(w, a) for a in v] for w, v in lay['sashes'].items()},
                door=(lay['cab_door'][0], at(lay['cab_door'][0], lay['cab_door'][1])))
    return roof(m, x0, int(round(walls)), z0, W, D, 'slate', seed=seed, measure=measure)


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
    out = Path(argv[0]) if argv else Path('.')
    out.mkdir(parents=True, exist_ok=True)
    m, info = module()
    path = m.write_ldr(out / 'signalbox_module.ldr')
    g = info.get('gaps', {})
    import vocab
    shapes = vocab.measure(vocab.read_ldraw(path))['shapes']
    rec = {'parts': m.count(), 'shapes': shapes, 'problems': m.problems[:12], 'floating': len(m.floating()),
           'pitch': info.get('pitches') or info.get('pitch'), 'boards': info.get('boards'),
           'gaps': {k: g.get(k) for k in ('gable_lo', 'gable_hi', 'ridge', 'apex_step', 'square', 'closed')}}
    (out / 'signalbox_module.json').write_text(json.dumps(rec, indent=1, default=str))
    print(json.dumps(rec, indent=1, default=str))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
