"""hut: an alpine ski hut high on a slope in deep snow (showcase18, 2026-12-30).

A timber hut of logs on a rough stone base dug into a snowy hillside, under a steep roof heavy with snow. The judges'
standing complaints are this module's first problems, each built as the official sets and the better MOCs build them
(tools/designlib/TECHNIQUES.md, "An alpine ski hut"):

- **Snow that reads as snow** (`snow_dress`, `snow_ground`): never a white stepped slab. On the roof the snow is a
  smooth field of white tiles whose eave rolls over in a rounded lip: a curved slope on the panel's two eave rows
  rolling down to the edge, and under the panel an inverted curved slope hung across the same two rows, full depth
  at the eave, its curve sweeping back up toward the wall. On the ground every rise between two levels is a run of
  3 x 1 and 4 x 1 curved slopes (soft drifts), drifts lean on the walls, and the hillside's cut edge shows rock and
  earth under a white band.
- **A hut that is not a brick box** (`log_ring`, `rubble_ring`): log bricks (30136, 30137) in courses whose corners
  cross as a log cabin's do (each course one pair of walls runs a stud past the corner, the other pair the next
  course, a snow cap on every projecting end), on a rubble base of embossed stone, grille bricks and headlight
  bricks carrying stones proud, two greys; a timber sill between; windows in frames with shutters on their hinges
  and a lamp-lit wall behind the glass; a steep roof closed at its ridge and both gables (lifeboat.roof's mitred
  halves, gable.fill_gable), dark bargeboards on brackets.
- **Fir trees that read as firs** (`snowy_fir`): a trunk of round bricks, tiers of 6 x 5 and 4 x 3 leaves narrowing
  up the stem, each tier's top laid with a smaller white leaf: snow on every bough, green showing round it.
- **The ground a slope** (`snow_ground`): core heights rising up the hill, the hut's base sunk into it at the
  back, a trodden path a plate down climbing in steps.

    python3 tools/designlib/hut.py OUTDIR closeup     the technique close-up: a wall, the roof's end, a fir, a slope
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
import gable  # noqa: E402
import lifeboat  # noqa: E402
import detail  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402

SNOW = lib2.WHITE
LOG = lib2.REDDISH_BROWN          # the logs
TIMBER = lib2.DARK_BROWN          # the sill beam, the bargeboards, the gable's posts
SHUTTER = lib2.RED                # 3856 is made in red, green, reddish brown, dark orange
FRAME = lib2.WHITE                # window frames
LIT = 191                         # bright light orange: the lamp-lit wall seen through the glass
STONE = ((lib2.LBG, 5), (lib2.DBG, 4))
ROCK = (lib2.DBG, lib2.DBG, lib2.DARK_TAN, lib2.DBG, lib2.LBG, lib2.DBG)    # the hillside's cut edge, bottom up
FIR_GREENS = ((lib2.DARK_GREEN, 3), (lib2.GREEN, 1))

LOGS = {4: '30137', 2: '30136'}
STONE_COURSES = 5
TERRACES = (4, 8, 12, 17)            # the close-up's terrace edges, z rows from the back (each wanders)


# -- the roof's snow -----------------------------------------------------------------------------------------------

def snow_dress(m: Model, x0: int, L: int, y: int, r: int, side: int, rng: random.Random, k: int):
    """One course of a half's snow (lib2's dress hook: the half's flat frame, its eave toward +z on the front, side
    1, and -z on the back, side 0; y the panel's top). The eave course (k 0) lays the lip over its own row and the
    one inside it: 2 x 1 curved slopes, their high ends inside, rolling down to the eave, the snow there a plate
    thicker than the field (a cornice). The course inside (k 1) is the lip's. The rest a smooth field of white
    tiles, random lengths. (An inverted curve hung under the eave showed its hollow foot to the front: a row of
    grey sockets, v1.)"""
    if k == 1:
        return
    if k == 0:
        down = 1 if side == 1 else -1
        z_lo = min(r, r - down)
        for i in range(L):
            m.add('11477', SNOW, x0 + i, y, z_lo, 0 if side == 1 else 2, note='snow lip')
        return
    at = 0
    while at < L:
        fits = [s for s in (6, 4, 3, 2, 1) if s <= L - at]
        s = rng.choice(fits[:3])
        m.add(lib2.TILE1[s], SNOW, x0 + at, y, r, 0, note=f'snow {k}')
        at += s


def _cap(m: Model, x0: int, L: int, y: int, r: int, rng: random.Random):
    """The ridge: one run of white tiles on the front's top row."""
    lib2.run(m, lib2.TILE1, SNOW, x0, y, r, L, 'x', rng, note='snow ridge')


lib2.ROOF_STYLES['hut_snow'] = dict(lib2.ROOF_STYLES['tile'], under=SNOW, colours=((SNOW, 1),), cap_colour=SNOW,
                                    ridge_colour=SNOW, dress=snow_dress, cap=_cap, cap_lift='match',
                                    verge_runs=True)


def snow_roof(m: Model, x: int, y: int, z: int, length: int, depth: int, seed: int = 1, gable_colour=LOG,
              timber=TIMBER, board=TIMBER, measure: bool = True) -> dict:
    """The hut's roof: lib2's closed hinged ridge mitred (gable.py), two eave rows past each wall for the lip, the
    snow dressing above, the verges flat white tiles over bargeboards hung on brackets (lifeboat.boards), the board's
    upper lane white (the snow lying over the verge, a band as thick as the board's dark lower lane: from the gable
    a dark board alone hid the snow's depth, v1), a timber peg at each apex (a finial's cone read as a spike, v2),
    the gables filled studs up to the halves (gable.fill_gable) in the logs' colour with dark posts. Returns
    hinged_roof's info with 'boards' and, measured, 'gaps' (ridgegap)."""
    rng = random.Random(seed * 7 + 3)
    n0 = m.count()
    info = lib2.hinged_roof(m, x, y, z, length, depth, style='hut_snow', seed=seed, closed=True, boards=SNOW,
                            gable=None, mitre=True, verge_plates=0, overhang=2)
    sv = info.get('solved')
    if sv is None:
        return info
    apex = (z + depth / 2) * STUD
    info['boards'] = bd = lifeboat.boards(m, sv, y, board, rng, apex, lower='tiles', upper=SNOW)
    info['finials'] = 0
    for c, side in bd['bosses']:
        o = (c[0] + 8 * side, c[1], c[2])                 # the round tile's top, a plate out from the seat's face
        m.add_at('98138', timber, o, lib2.FACE['-x' if side < 0 else '+x'], note='verge peg', check=False)
        info['finials'] += 1
    for gx in (x, x + length - 1):
        gable.fill_gable(m, gx, y, z, depth, gable_colour, timber, rng, info['under'])
    info['gable_top'] = sum(gable.fill_gable_top(m, gx, y, z, depth, gable_colour, rng, apex, info['under'])
                            for gx in (x, x + length - 1))
    # what is not made in the asked colour takes the nearest dark one (the hidden brackets, an apex slope)
    for p in m.parts[n0:]:
        if not lib2.made_in(p['part'], p['colour']):
            bad = f"{p['part']} is not made in colour {p['colour']}"
            p['colour'] = next(c for c in (LOG, lib2.BLACK, lib2.DBG, SNOW) if lib2.made_in(p['part'], c))
            m.problems = [q for q in m.problems if not q.startswith(bad)]
    if measure:
        import ridgegap
        info['gaps'] = ridgegap.measure(ridgegap.of_model(m), gables=(x * STUD, (x + length) * STUD))
    return info


# -- the walls -----------------------------------------------------------------------------------------------------

WALLS = ('front', 'back', 'left', 'right')
FACE_ROT = {'front': 0, 'back': 2, 'left': 3, 'right': 1}      # a headlight brick's stud (and a stone) outward


def _cells(wall: str, x0: int, z0: int, W: int, D: int, lo: int, hi: int) -> list:
    """The cells of a wall from place lo to hi (along x for front and back, along z for the sides; may run past
    the corners)."""
    if wall == 'front':
        return [(x0 + a, z0 + D - 1) for a in range(lo, hi + 1)]
    if wall == 'back':
        return [(x0 + a, z0) for a in range(lo, hi + 1)]
    if wall == 'left':
        return [(x0, z0 + a) for a in range(lo, hi + 1)]
    return [(x0 + W - 1, z0 + a) for a in range(lo, hi + 1)]


def _segments(places: list) -> list:
    out, cur = [], []
    for p in sorted(places):
        if cur and p != cur[-1] + 1:
            out.append(cur)
            cur = []
        cur.append(p)
    if cur:
        out.append(cur)
    return out


def _lay(m: Model, part: str, colour, wall: str, a: int, x0: int, z0: int, W: int, D: int, y: float, note: str):
    """A part n long along the wall at place a (its low end), turned to lie along it."""
    (cx, cz) = _cells(wall, x0, z0, W, D, a, a)[0]
    rot = FACE_ROT[wall] if wall in ('front', 'back') else (1 if wall == 'right' else 3)
    # 1 x n parts lie along x at rot 0/2 and along z at rot 1/3; their low corner is the cell
    return m.add(part, colour, cx, y, cz, rot, note=note)


def log_ring(m: Model, x0: int, z0: int, W: int, D: int, y: int, courses: int, rng: random.Random,
             openings: dict | None = None, colour=LOG, end_colour=None) -> set:
    """Courses of log bricks round four walls with a log cabin's crossed corners: on even courses the side walls
    own the corners, on odd courses the front and back, and from the second course to the last but one the owning
    pair runs a stud past each corner. In the courses between, a round brick stands on each projecting end (the
    crossing log's end grain), so every corner shows two columns of log ends, log and round by turns, as a
    notched corner does. The first course stops at the corners (nothing under its ends) and so does the last (the
    eave and verge come down past it). openings: {wall: [(a0, a1, c0, c1)]} places and courses left open (a
    window's or door's: an even run either side, so a0 odd in a wall's places). Returns the end cells {(x, z)}."""
    openings = openings or {}
    joints = {w: set() for w in WALLS}
    ends = set()
    end_colour = colour if end_colour is None else end_colour
    for c in range(courses):
        yy = y + 3 * c
        ext = 1 if 1 <= c <= courses - 2 else 0
        sides_own = c % 2 == 0
        for wall in WALLS:
            n = W if wall in ('front', 'back') else D
            own = sides_own == (wall in ('left', 'right'))
            lo, hi = (-ext, n - 1 + ext) if own else (1, n - 2)
            places = set(range(lo, hi + 1))
            for (a0, a1, c0, c1) in openings.get(wall, ()):
                if c0 <= c <= c1:
                    places -= set(range(a0, a1 + 1))
            new_joints = set()
            for seg in _segments(places):
                if len(seg) % 2:
                    m.problems.append(f'log_ring: {wall} course {c} leaves an odd run {seg[0]}..{seg[-1]}')
                pieces = lib2.split(len(seg), [4, 2], rng, {j - seg[0] for j in joints[wall]})
                at = seg[0]
                for k in pieces:
                    _lay(m, LOGS.get(k, '3005'), colour, wall, at, x0, z0, W, D, yy, note=f'log {wall} {c}')
                    at += k
                new_joints |= {seg[0] + j for j in lib2.joints_of(pieces)} | {seg[0], seg[-1] + 1}
            joints[wall] = new_joints
            if own and ext:
                for a in (lo, hi):
                    ends.add(_cells(wall, x0, z0, W, D, a, a)[0])
            elif not own and 2 <= c <= courses - 2:
                # the crossing log's end: a round brick on the end the course below ran out
                for a in (-1, n):
                    (cx, cz) = _cells(wall, x0, z0, W, D, a, a)[0]
                    m.add('3062b', end_colour, cx, yy, cz, note=f'log end {wall} {c}')
    return ends


OUT = {'front': (0, 1), 'back': (0, -1), 'left': (-1, 0), 'right': (1, 0)}
HIDDEN = {4: '3010', 3: '3622', 2: '3004', 1: '3005'}


def rubble_ring(m: Model, x0: int, z0: int, W: int, D: int, y: int, courses: int, rng: random.Random,
                tones=STONE, stones=((lib2.LBG, 3), (lib2.DBG, 2), (lib2.DARK_TAN, 1)), tops: dict | None = None,
                hidden_colour=lib2.DBG) -> dict:
    """A rough stone base a stud thick round four walls: courses of embossed bricks (98283, 15533), grille bricks
    and 1 x 1s in two greys, the corners bonded long and short course by course; most 1 x 1s headlight bricks
    whose recessed stud carries a stone proud (a round plate, a round tile, a quarter round or a cheese slope), some
    side-stud bricks with a round tile (detail.masonry_wall's rubble, round four walls). tops: what stands outside
    each cell, its top in plates (the hill's): a stretch of course the ground hides is plain bricks, and one it
    reaches into has no stone proud (a stone would run into the snow). Returns {'shown', 'hidden'} stretches."""
    tm = lib2.mix(*tones)
    sm = lib2.mix(*stones)
    tops = tops or {}
    joints = {w: set() for w in WALLS}
    out = {'shown': 0, 'hidden': 0}
    for c in range(courses):
        yy = y + 3 * c
        for wall in WALLS:
            n = W if wall in ('front', 'back') else D
            own = (c % 2 == 0) == (wall in ('front', 'back'))
            lo, hi = (0, n - 1) if own else (1, n - 2)
            d = OUT[wall]

            def ground(a):
                (cx, cz) = _cells(wall, x0, z0, W, D, a, a)[0]
                return tops.get((cx + d[0], cz + d[1]), 0)
            # no 1 x 1 at a course's ends: the corner's long piece crosses the line inside the other wall, which
            # otherwise runs on through every course (check_design's seam, v2)
            avoid = {j - lo for j in joints[wall]} | {1, hi - lo}
            if all(ground(a) >= yy + 3 for a in range(lo, hi + 1)):
                pieces = lib2.split(hi - lo + 1, [4, 3, 2], rng, avoid)
                joints[wall] = {lo + j for j in lib2.joints_of(pieces)}
                at = lo
                for k in pieces:
                    _lay(m, HIDDEN[k], hidden_colour, wall, at, x0, z0, W, D, yy, 'stone under the snow')
                    at += k
                out['hidden'] += 1
                continue
            # rubble: split, then most of the inner 1 x 2s broken into two stones (split keeps to the longest
            # pieces that miss the joints below, and a face of long blocks read as dressed stone, v2)
            pieces, at = [], 0
            for k in lib2.split(hi - lo + 1, [4, 2, 1], rng, avoid, prefer_long=False):
                inner = 0 < at and at + k < hi - lo + 1
                if inner and k == 2 and rng.random() < 0.7:
                    pieces += [1, 1]
                elif inner and k == 4 and rng.random() < 0.6:
                    pieces += rng.choice(([1, 2, 1], [2, 1, 1], [1, 1, 2]))
                else:
                    pieces.append(k)
                at += k
            out['shown'] += 1
            joints[wall] = {lo + j for j in lib2.joints_of(pieces)}
            at = lo
            for k in pieces:
                colour = tm(rng)
                if k == 1 and ground(at) > yy:
                    (cx, cz) = _cells(wall, x0, z0, W, D, at, at)[0]
                    m.add('3005', detail.col('3005', colour, lib2.LBG), cx, yy, cz, note='stone')
                elif k == 4:
                    _lay(m, '15533', detail.col('15533', colour, lib2.LBG), wall, at, x0, z0, W, D, yy, 'stone')
                elif k == 2:
                    part = '2877' if rng.random() < 0.3 else '98283'
                    _lay(m, part, detail.col(part, colour, lib2.LBG), wall, at, x0, z0, W, D, yy, 'stone')
                else:
                    (cx, cz) = _cells(wall, x0, z0, W, D, at, at)[0]
                    kind = rng.random()
                    if kind < 0.6:
                        i = m.add('4070', detail.col('4070', colour, lib2.LBG), cx, yy, cz, FACE_ROT[wall],
                                  note='stone headlight')
                        # square or sloped, never round: a round tile on the stone read as a button (v3)
                        stone = rng.choices(('3070b', '3024', '54200'), (3, 2, 3))[0]
                        detail.put(m, i, stone, detail.col(stone, sm(rng), lib2.LBG),
                                   detail.CHEESE_ON_HEADLIGHT if stone == '54200' else detail.ON_HEADLIGHT,
                                   detail.SIDE, note='stone proud')
                    elif kind < 0.85:
                        i = m.add('87087', detail.col('87087', colour, lib2.LBG), cx, yy, cz, FACE_ROT[wall],
                                  note='stone side stud')
                        detail.put(m, i, '3070b', detail.col('3070b', sm(rng), lib2.LBG), detail.ON_SIDE_STUD,
                                   detail.SIDE, note='stone proud')
                    else:
                        m.add('3005', detail.col('3005', colour, lib2.LBG), cx, yy, cz, note='stone')
                at += k
    return out


# 3853's two shutters (3856) folded back flat against the wall beside the frame (open), each clip on its pin
# (3853's pins stand at x +-40, z -12 in its own frame; 10036's file has them 0.3 and 3 LDU off, which the app
# reads as resting, not hinged, and its turns close them over the glass); and its glass (3855b) as 4886 seats it:
# in the frame's own LDraw frame. Closed, each turns a half turn about its pin.
SHUTTER_L = ((-40, 0, -12), (0, 0, 1, 0, 1, 0, -1, 0, 0))
SHUTTER_R = ((40, 0, -12), (0, 0, -1, 0, 1, 0, 1, 0, 0))
GLASS = ((0, 34, -4), (-1, 0, 0, 0, 1, 0, 0, 0, -1))


def window(m: Model, wall: str, a: int, x0: int, z0: int, W: int, D: int, y: float, shutter=SHUTTER,
           frame=FRAME, note: str = 'window') -> dict:
    """A 1 x 4 x 3 window with shutter tabs (3853) in the wall at place a (its low end), its glass in it and two
    shutters on its hinges, folded back flat against the logs beside it. Returns {'frame', 'shutters'}."""
    (cx, cz) = _cells(wall, x0, z0, W, D, a, a)[0]
    rot = FACE_ROT[wall]
    # the frame's low corner: along x its low end is the cell; turned to face -x or +x it lies along z
    f = m.add('3853', frame, cx, y, cz, rot, note=note + ' frame')
    detail.put(m, f, '3855b', lib2.TRANS_CLEAR, GLASS[0], GLASS[1], note=note + ' glass')
    s = [detail.put(m, f, '3856', shutter, pos, mat, note=note + ' shutter') for (pos, mat) in (SHUTTER_L, SHUTTER_R)]
    return {'frame': f, 'shutters': s}


# -- the ground ------------------------------------------------------------------------------------------------------

DIRS = ((0, 1), (0, -1), (1, 0), (-1, 0))
DIR_ROT = {(0, 1): 0, (1, 0): 1, (0, -1): 2, (-1, 0): 3}      # a slope falling toward the direction


def _shapes(colour) -> list:
    out = []
    for (a, b, part) in lib2.PLATES_ALL:
        if lib2.made_in(part, colour):
            out += [(b, a, 0, part), (a, b, 1, part)] if a != b else [(a, b, 0, part)]
    return out


def _plan(cells: set, rng: random.Random, shapes: list, under: dict | None = None) -> list:
    """A layer of plates over cells, as mill._rfill lays them (cells in a random order, the biggest plate that
    fits, now and then a smaller first), but planned, not laid: [(part, x, z, rot, cells)]. With under (cell ->
    the piece below), first, pass after pass, only plates that join pieces below not yet joined."""
    left, out = set(cells), []
    group = {v: v for v in set((under or {}).values())}

    def find(v):
        while group[v] != v:
            v = group[v]
        return v
    order = sorted(left)
    rng.shuffle(order)
    for joining in ((True, True, True) if under else ()) + (False,):
        for (x, z) in order:
            if (x, z) not in left:
                continue
            for (w, d, rot, part) in sorted(shapes, key=lambda s: -(s[0] * s[1]) * rng.uniform(0.6, 1.0)):
                spot = None
                for (ox, oz) in ((0, 0), (1 - w, 0), (0, 1 - d), (1 - w, 1 - d)):
                    cc = frozenset((x + ox + i, z + oz + k) for i in range(w) for k in range(d))
                    if not cc <= left:
                        continue
                    roots = {find(under[q]) for q in cc if q in (under or {})}
                    if joining and len(roots) < 2:
                        continue
                    spot = (part, x + ox, z + oz, rot, cc)
                    for r in roots:
                        group[r] = min(roots)
                    break
                if spot:
                    out.append(spot)
                    left -= spot[4]
                    break
    return out


def _held(low: list, up: list, support: set) -> bool:
    """Every plate of a two-layer bed joined, through the plates it shares cells with, to a lower plate that rests
    on something (a cell of support)."""
    link = {i: set() for i in range(len(low) + len(up))}
    under = {c: i for i, p in enumerate(low) for c in p[4]}
    for j, p in enumerate(up):
        for i in {under[c] for c in p[4] if c in under}:
            link[i].add(len(low) + j)
            link[len(low) + j].add(i)
    seen = {i for i, p in enumerate(low) if p[4] & support}
    todo = list(seen)
    while todo:
        for n in link[todo.pop()] - seen:
            seen.add(n)
            todo.append(n)
    return len(seen) == len(link)


def bed(m: Model, cells: set, y: float, colour, rng: random.Random, note: str = '', top: set | None = None,
        support: set | None = None, tries: int = 60) -> int:
    """Two plates over cells (the second over `top` only, if given): the lower the biggest plates in a random order
    (mill._rfill's way), the upper laid to join the lower's pieces first; the first hand in which every plate is
    held, through the plates over and under it, by a lower plate on support (the cells with something under them;
    all, if not given). Two random fills of a strip put their joints on the same lines, and a corner of a terrace
    fell away from the rest (v3's audit: beds beside the hut held by nothing). Returns the bed's top (plates)."""
    shapes = _shapes(colour)
    support = set(cells) if support is None else set(support)
    top = set(cells) if top is None else set(top)
    for t in range(tries):
        low = _plan(cells, rng, shapes)
        up = _plan(top, rng, shapes, {c: i for i, p in enumerate(low) for c in p[4]})
        if _held(low, up, support):
            break
    else:
        m.problems.append(f'no hand of {note} at {y} holds every plate ({len(cells)} cells)')
    for layer, plates in ((y, low), (y + 1, up)):
        for (part, x, z, rot, cc) in plates:
            m.add(part, colour, x, layer, z, rot, note=note)
    return y + 2


def slab(m: Model, cells: set, y: int, colour, rng: random.Random, note: str = 'base') -> int:
    """Two plates over cells, the biggest plates in a random order, the upper laid to join the lower's pieces
    (bed): a base that is one piece in few parts. Returns its top (plates)."""
    return bed(m, cells, y, colour, rng, note=note)


ROCK_COURSES = (lib2.DBG, lib2.DARK_TAN, lib2.DBG, lib2.LBG, lib2.DBG)    # the cut face's beds, bottom up
DRIFTS = {4: '61678', 3: '50950'}


def terrace_top(yb: int, k: int) -> int:
    """The plates' top of terrace k (k courses of face bricks over the base at yb, then two plates of snow bed);
    its snow's surface a plate higher (tiles), a trodden path's a plate lower than that."""
    return yb + 3 * k + 2


def hill(m: Model, level: dict, yb: int, rng: random.Random, path: set = frozenset(), keep: set = frozenset(),
         solid: set = frozenset(), wall_drift: float = 0.35, step_colour=lib2.LBG, footprint=lib2.LBG) -> dict:
    """A snowy hillside in terraces, built hollow as a MOC's hill is: level maps each cell to its terrace k (0 the
    lowest); a terrace stands a brick over the one below it. Only where a terrace's edge shows (a lower neighbour
    or the base's edge; solid: cells something else fills, the hut) does a face of bricks stand under it, its
    courses the rock's beds (ROCK_COURSES), and over each terrace two woven plates of snow bed it all bears.
    Under every rise a drift: a 4 x 1 or 3 x 1 curved slope (a 2 x 1 on a plate where only two cells are free) from
    the foot of the rise away from it, lengths at random, so a terrace's edge is a soft roll with a ragged foot,
    never a step; drifts lean on the solid cells now and then. The rest of the snow is tiles, the biggest that fit.
    path cells are a plate lower (the bed's top plate left out: trodden), and where the path climbs a terrace a stone
    step lies across it, a tile of snow on it. keep cells are left as studs (a tree's foot). Returns counts."""
    cells = set(level)
    P = lambda k: terrace_top(yb, k)  # noqa: E731
    out = {'faces': 0, 'drifts': 0, 'wall_drifts': 0, 'steps': 0, 'tiles': 0}

    def nbr(c, d):
        return (c[0] + d[0], c[1] + d[1])
    face = {c for c in cells if any((nbr(c, d) not in cells and nbr(c, d) not in solid) or
                                    (nbr(c, d) in cells and level[nbr(c, d)] < level[c]) for d in DIRS)}
    top_k = max(level.values())
    # a patch of a terrace with no face of its own (a strip between the hut and a higher terrace, the ring round a
    # tree's foot) would lie on nothing: columns under its cells against the solid, or under all of it (v3's audit)
    for k in range(top_k + 1):
        left = {c for c in cells if level[c] == k}
        while left:
            comp, todo = set(), [left.pop()]
            while todo:
                c = todo.pop()
                comp.add(c)
                for d in DIRS:
                    n = nbr(c, d)
                    if n in left:
                        left.discard(n)
                        todo.append(n)
            if k and not comp & face:
                face |= {c for c in comp if any(nbr(c, d) in solid for d in DIRS)} or comp
    import mill
    for j in range(top_k):
        course = {c for c in face if level[c] > j}
        if course:
            out['faces'] += mill._rfill(m, course, yb + 3 * j, ROCK_COURSES[j % len(ROCK_COURSES)], rng,
                                        note='hill face', kind='brick')
    for k in range(top_k + 1):
        reg = {c for c in cells if level[c] == k}
        bed(m, reg, P(k) - 2, SNOW, rng, note='snow bed', top=reg - path, support=reg & face if k else None)
    used = set(keep)
    # the path's steps: where a path cell's neighbour is path a terrace up, a stone step across the path at its foot
    # (embossed stone, a tile of snow on it: log steps read as dark holes in the snow from the front, v2)
    risers = {}
    for c in path:
        for d in DIRS:
            n = nbr(c, d)
            if n in path and level.get(n) == level[c] + 1:
                risers.setdefault((level[c], d), set()).add(c)
    for (k, d), cs in risers.items():
        along = 'x' if d[0] == 0 else 'z'
        for seg in _segments(sorted(c[0] if along == 'x' else c[1] for c in cs)):
            other = next(iter(cs))[1] if along == 'x' else next(iter(cs))[0]
            x, z = (seg[0], other) if along == 'x' else (other, seg[0])
            lib2.run(m, lib2.EMBOSSED, step_colour, x, P(k) - 1, z, len(seg), along, rng, note='path step')
            lib2.run(m, lib2.TILE1, SNOW, x, P(k) + 2, z, len(seg), along, rng, note='snow on the step')
            out['steps'] += 1
        used |= cs
    # drifts down every rise: from the cell at the rise's foot away from it, a random length that fits
    for c in sorted(cells, key=lambda c: (-level[c], c[1], c[0])):
        if c in used or c in path:
            continue
        for d in DIRS:
            n = (c[0] - d[0], c[1] - d[1])                  # the cell the drift leans on
            up = n in cells and level[n] == level[c] + 1 and n not in path
            on_wall = n in solid and rng.random() < wall_drift
            if not (up or on_wall):
                continue
            for ln in sorted((4, 3, 2), key=lambda q: rng.random() + (0.5 if q == 2 else 0)):
                run_ = [(c[0] + d[0] * i, c[1] + d[1] * i) for i in range(ln)]
                if not all(q in cells and level[q] == level[c] and q not in used and q not in path for q in run_):
                    continue
                lo = (min(q[0] for q in run_), min(q[1] for q in run_))
                k = level[c]
                if ln == 2:
                    m.add('3023b', SNOW, lo[0], P(k), lo[1], 1 if d[0] == 0 else 0, note='snow drift bed')
                    m.add('11477', SNOW, lo[0], P(k) + 1, lo[1], DIR_ROT[d], note='snow drift')
                else:
                    m.add(DRIFTS[ln], SNOW, lo[0], P(k), lo[1], DIR_ROT[d], note='snow drift')
                used |= set(run_)
                out['wall_drifts' if on_wall and not up else 'drifts'] += 1
                break
            if c in used:
                break
    # footprints up the path: a grey round tile on one side of it, then the other, now and then one missed
    rows = sorted({c[1] for c in path})
    prints = set()
    for n, zz in enumerate(rows):
        xs = sorted(c[0] for c in path if c[1] == zz and c not in used)
        if len(xs) >= 2 and rng.random() < 0.8:
            prints.add((xs[0] if n % 2 else xs[-1], zz))
    for (px, pz) in sorted(prints):
        m.add('98138', footprint, px, P(level[(px, pz)]) - 1, pz, note='footprint')
    out['footprints'] = len(prints)
    used_tiles = used | prints
    for k in range(top_k + 1):
        for trod in (False, True):
            cs = {c for c in cells if level[c] == k and c not in used_tiles and (c in path) == trod}
            if cs:
                out['tiles'] += mill.big_tiles(m, cs, P(k) - (1 if trod else 0), SNOW,
                                               note='trodden snow' if trod else 'snow')
    # each cell's top, plates: a drift's or a step's three plates over the bed, a tile's one, a kept stud's none
    out['tops'] = {c: P(level[c]) + (0 if c in keep else 3 if c in used else 0 if c in path else 1)
                   for c in cells}
    return out


# -- the fir ---------------------------------------------------------------------------------------------------------

# a fir's tiers, bottom up: (leaf, the green leaves' turns in eighths, the snow's (leaf, turns) or None). Three 6 x 5
# leaves splayed at the foot, two back to back higher, 4 x 3s near the top; each tier's snow white leaves laid
# between its greens' turns, so green shows round the white from the side and white from above. Each leaf a quarter
# or a half turn from the one under it: the audit's Tested finds two leaves an eighth or three eighths apart pass
# 1.1-1.8 LDU into each other (bench/results/showcase18-2026-12-30, leaves)
FIR_TIERS = (('2417', (0, 4, 2), ('2417', (6,))), ('2417', (0, 4, 2), ('2423', (6, 2))),
             ('2417', (0, 4), ('2423', (2, 6))), ('2417', (0, 4), ('2423', (2,))), ('2417', (0, 4), ('2423', (6,))),
             ('2423', (0, 4, 2), ('2423', (6,))), ('2423', (0, 4), ('32607', (2,))), ('2423', (0, 4), None))


def snowy_fir(m: Model, x: int, y: int, z: int, seed: int = 1, skip: int = 0) -> dict:
    """A fir bowed with snow: a 2 x 2 trunk (a round brick) on the studs at y (x, z its low cell), a jumper on it
    carrying the stem; up the stem the FIR_TIERS (skip: leave out that many of the lowest, a younger tree), each
    tier dark green leaves (now and then green) splayed round the stud with white leaves of snow over them, a round
    plate of stem between tiers so the boughs stand close (v1's round bricks between sparse tiers read as a sapling:
    stem and sprigs), each tier turned an eighth or two from the last; a white tip."""
    rng = random.Random(seed)
    gm = lib2.mix(*FIR_GREENS)
    h = y
    m.add('3941', TIMBER, x, h, z, note='fir trunk')
    h += 3
    m.add('87580', LOG, x, h, z, note='fir collar')
    h += 1
    mid = (x + 0.5, z + 0.5)
    turn = rng.randrange(8)
    m.on_stud('3062b', TIMBER, mid[0], h, mid[1], note='fir stem')
    h += 3
    for n, (leaf, greens, snow) in enumerate(FIR_TIERS[skip:]):
        if n:
            m.on_stud('6141', TIMBER, mid[0], h, mid[1], note='fir stem')
            h += 1
        turn = (turn + rng.choice((1, 1, 2, 3))) % 8
        for g in greens:
            m.on_stud(leaf, gm(rng), mid[0], h, mid[1], 45 * ((turn + g) % 8), note=f'fir bough {n}')
            h += 1
        if snow:
            part, turns = snow
            for s in turns:
                m.on_stud(part, SNOW, mid[0], h, mid[1], 45 * ((turn + s) % 8), note=f'snow on bough {n}')
                h += 1
    m.on_stud('6141', TIMBER, mid[0], h, mid[1], note='fir stem')
    h += 1
    m.on_stud('4589', SNOW, mid[0], h, mid[1], note='fir tip')
    return {'top': h + 3}


# -- the close-up ----------------------------------------------------------------------------------------------------

def closeup(seed: int = 5, measure: bool = True) -> tuple[Model, dict]:
    """The technique close-up at the hut's own scale: the hut's front wall (10 long) on its stone base, a window
    with its shutters open and a lit wall behind; the -x gable toward the Hero with the roof's end, its snow load
    and lip, closed; a snowy fir; the slope round it with a trodden path. Returns (model, info)."""
    rng = random.Random(seed)
    m = Model('alpine hut: technique close-up')
    BW, BD = 28, 22
    x0, z0, W, D = 6, 4, 10, 10
    base = {(i, k) for i in range(BW) for k in range(BD)}
    yb = slab(m, base, 0, lib2.DBG, rng, note='base')
    hut = {(i, k) for i in range(x0, x0 + W) for k in range(z0, z0 + D)}
    path = {(i, k) for i in (18, 19) for k in range(BD)}
    fir_at = (23, 4)
    keep = {(fir_at[0] + i, fir_at[1] + k) for i in (0, 1) for k in (0, 1)}
    # the terraces' edges wander up to two studs either way across the slope, two rows apart at least (one line
    # across the path, its steps square): edges a stud from straight read as a stadium's steps from the front (v3)
    jit, prev = {}, None
    for t in TERRACES:
        j, row = 0, {}
        for i in range(BW):
            if i not in (19, 20, 21) and i:
                j = max(-2, min(2, j + rng.choice((-1, 0, 1))))
                if prev is not None:
                    j = max(j, prev[i] + TERRACES[TERRACES.index(t) - 1] - t + 2)
            row[i] = j
        jit[t], prev = row, row

    def lvl(c):
        i, k = c
        return sum(1 for t in TERRACES if k < t + jit[t][i])
    level = {c: lvl(c) for c in base - hut}
    for c in keep:
        level[c] = level[fir_at]
    info = {}
    info['ground'] = hill(m, level, yb, rng, path=path, keep=keep, solid=hut)
    # the stone base, five courses (three show on the downhill side, the back sunk to its top), then a timber sill of
    # two woven plates over the whole footprint
    info['stone'] = rubble_ring(m, x0, z0, W, D, yb, STONE_COURSES, rng, tops=info['ground']['tops'])
    ys = yb + 3 * STONE_COURSES
    lifeboat.woven_layer(m, hut, ys, TIMBER, rng, 0, note='sill')
    lifeboat.woven_layer(m, hut, ys + 1, TIMBER, rng, 1, note='floor')
    y_logs = ys + 2
    courses = 6
    win_a, win_c = 3, 2
    info['ends'] = sorted(log_ring(m, x0, z0, W, D, y_logs, courses, rng,
                                   openings={'front': [(win_a, win_a + 3, win_c, win_c + 2)]}))
    info['window'] = window(m, 'front', win_a, x0, z0, W, D, y_logs + 3 * win_c)
    # the lamp-lit wall a row inside the window, on the floor
    for c in range(win_c + 3):
        m.add('3010', LIT, x0 + win_a, y_logs + 3 * c, z0 + D - 2, note='lit wall')
    y_roof = y_logs + 3 * courses
    info['roof'] = snow_roof(m, x0, y_roof, z0, W, D, seed=seed, measure=measure)
    info['fir'] = snowy_fir(m, fir_at[0], terrace_top(yb, level[fir_at]), fir_at[1], seed=seed)
    return m, info


def _ref(m: Model, i: int) -> str:
    p = m.parts[i]
    ox, oy, oz = p['origin']
    return f'PART {p["part"]} {p["colour"]} ' + ' '.join(lib2._num(v) for v in (ox, -oy, -oz))


SHUTTER_TURN = 180          # open (folded back on the logs) to closed (over the glass): a half turn about the pin


def shutter_lines(m: Model, windows: list, seconds: float = 3.0, name: str = 'Close the shutters') -> list[str]:
    """The motion: every window's two shutters swung a half turn on their pins, from folded back against the logs
    to shut over the glass, eased, the pair turning opposite ways (docs/MOTIONS.md)."""
    out = [f'0 !BRICKWORKS MOTION "{name}" AFTER "" SECONDS {lib2._num(seconds)}']
    k = 0
    for w in windows:
        for i, sign in zip(w['shutters'], (-1, 1)):
            k += 1
            out += [f'0 !BRICKWORKS MOTION_TRACK "{name}" {k} TURN AT 0 JOINT {_ref(m, i)}',
                    f'0 !BRICKWORKS MOTION_KEY "{name}" {k} 0 0 EASE',
                    f'0 !BRICKWORKS MOTION_KEY "{name}" {k} {lib2._num(seconds)} {sign * SHUTTER_TURN} EASE']
    return out


def write(m: Model, path, title: str, motions: list[str]) -> Path:
    path = Path(path)
    head = [f'0 {title}', f'0 Name: {path.name}', '0 Author: BrickManBill', '0 !LDRAW_ORG Unofficial_Model']
    path.write_text('\n'.join(head + motions + [''] + m.ldr_lines()) + '\n', encoding='utf-8')
    return path


def main(argv: list[str]) -> int:
    out = Path(argv[0]) if argv else Path('.')
    out.mkdir(parents=True, exist_ok=True)
    what = argv[1] if len(argv) > 1 else 'closeup'
    if what == 'closeup':
        m, info = closeup()
        path = write(m, out / 'hut_closeup.ldr', 'Alpine hut: technique close-up', shutter_lines(m, [info['window']]))
        g = info['roof'].get('gaps', {})
        print(f"{path}: {m.count()} parts, pitch {info['roof'].get('pitches') or info['roof'].get('pitch')}, "
              f"gaps {g.get('gable_lo')} / {g.get('gable_hi')} ridge {g.get('ridge')} apex {g.get('apex_step')} "
              f"{'CLOSED' if g.get('closed') else 'OPEN'}; "
              f"ground { {k: v for k, v in info['ground'].items() if k != 'tops'} }; stone {info['stone']}")
        for p in m.problems[:40]:
            print('  problem:', p)
        print(f'  {len(m.problems)} problems')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
