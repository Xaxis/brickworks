"""ginger: a gingerbread house, built the way official sets and top MOCs build one.

A gingerbread house is known by its brown cookie walls outlined in piped white icing, candy-glass windows, a roof
of chocolate tiles laced with icing, icing that drips from every eave, and candy at the door. The earlier generated
builds laid one-texture walls with a window cut in; this module lays each of those the way sets do (LDraw's
Official Model Repository, patterns only; offsets read with partvocab's pairs.py):

    piped icing   10297/10224's SNOT detail: bricks with studs on one side (87087, 11211, 30414) in a course, a
                  1 x 1 round tile on each side stud (`dots`, a string of piped beads), or two quarter-round tiles
                  (25269, 10297's offsets) turned so their round corners meet below in a lobe (`scallop`, icing
                  hanging in swags); a round-brick bead (3062b) piped up every corner
    candy glass   10197/10243's frames: a 1 x 2 x 2 frame (60592) with its glass seated as the set seats it, the
                  glass a boiled-sweet colour, on a white sill plate, under a curved-top brick (6091) as an iced
                  crown, a bead of dots piped up each side and a swag of scallops under the sill
    the door      10185's 1 x 4 x 6 frame with its door at the set's offset, between two candy sticks of round
                  plates striped red and white, under a white thin-top arch (15254) whose feet stand on the sticks
    the roof      21325's halves on tilting hinges (lib2.hinged_roof, closed ridge, white verge trim and
                  bargeboards: the icing outlining the gable), each half's courses dressed here: chocolate 1 x 2
                  tiles in a running bond, every third course a swag of white scallop tiles pointing down the
                  roof, a course of peppermints (98138p0d, 10267's) set in the chocolate, a white icing band at
                  the eave with icing drips of round plates hung under its edge
    the gables    lib2.snot_gable: the cookie face of tiles on end, two white piped lines, a white sill

Frame (lib2's): x studs across, z studs deep (front +z), y plates up.

    python3 tools/designlib/ginger.py OUT.ldr          the technique module (a small iced house, its roof on)
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lib2  # noqa: E402
from lib2 import (Model, PLATE1, made_in, split, joints_of,  # noqa: E402
                  WHITE, RED, GREEN, REDDISH_BROWN, MEDIUM_NOUGAT, DBG, TRANS_YELLOW)
from detail import put, col, ID, SIDE  # noqa: E402

WALL = MEDIUM_NOUGAT
ICING = WHITE
CHOC = REDDISH_BROWN
PEPPERMINT = '98138p0d'                      # Tile 1 x 1 Round with Spiral Red Pattern (10267's)

BRICK1 = {1: '3005', 2: '3004', 3: '3622', 4: '3010', 6: '3009', 8: '3008'}
SNOT1 = {1: '87087', 2: '11211', 4: '30414'}  # studs on one side: 87087's at (0, 10, -18), 11211's two at +-10
SIDE_STUDS = {'87087': (0,), '11211': (-10, 10), '30414': (-30, -10, 10, 30)}
# 25269's round corner is at its own (+x, -z) (its 1-4disc centred at (-10, 10)): stood on a side stud by SIDE it
# shows at the lower right, seen from outside; turned a quarter about its own upright first, at the lower left.
QUARTER_LOW_RIGHT = SIDE
QUARTER_LOW_LEFT = (0, 0, 1, 1, 0, 0, 0, 1, 0)
FACING = {'front': 0, 'right': 1, 'back': 2, 'left': 3}   # the turn that puts a side stud on the wall's outside


class Opening:
    """Cells a..b of a wall, from y0 to y1 plates (relative to the wall's foot), and what stands there."""

    def __init__(self, wall: str, a: int, b: int, y0: int, y1: int, kind: str, **kw):
        self.wall, self.a, self.b, self.y0, self.y1, self.kind, self.kw = wall, a, b, y0, y1, kind, kw

    def blocks(self, wall: str, cell: int, y0: float, y1: float) -> bool:
        return wall == self.wall and self.a <= cell <= self.b and y0 < self.y1 and y1 > self.y0


def wall_spans(x0: int, z0: int, W: int, D: int) -> dict:
    """Each wall's cells between the corners: {wall: (cells along it, how to place a part at cell a)}."""
    zf, xr = z0 + D - 1, x0 + W - 1
    return {
        'front': (list(range(x0 + 1, xr)), lambda a: (a, zf)),
        'back': (list(range(x0 + 1, xr)), lambda a: (a, z0)),
        'left': (list(range(z0 + 1, zf)), lambda a: (x0, a)),
        'right': (list(range(z0 + 1, zf)), lambda a: (xr, a)),
    }


def _lay(m: Model, wall: str, at, a: int, part: str, colour: int, y: float, note: str) -> int:
    """A part k studs long laid in wall `wall` from its cell a, its side (if it has one) facing out."""
    rot = FACING[wall]
    x, z = at(a)
    return m.add(part, colour, x, y, z, rot, note=note)


def iced_course(m: Model, wall: str, cells: list, at, y: float, kind: str, rng: random.Random, avoid: set,
                colour=WALL, icing=ICING, note: str = 'icing') -> set:
    """One course of a wall's cells (a list, any gaps already taken out) dressed in piped icing on its outside:
    'dots' a round tile on every side stud; 'scallop' a lobe of two quarter-round tiles on each 1 x 2 (an odd
    stud left at a run's end carries a round tile). Returns the joints (for the running bond)."""
    joints = set()
    for seg in lib2._segments(cells):
        table = {2: '11211'} if kind == 'scallop' else SNOT1
        avail = [k for k in sorted(table, reverse=True) if made_in(table[k], colour)]
        pieces = split(len(seg), avail + ([1] if 1 not in avail else []), rng, {j - seg[0] for j in avoid})
        pos = seg[0]
        for k in pieces:
            part = table.get(k, '87087')
            b = _lay(m, wall, at, pos, part, colour, y, f'{note} {kind}')
            if kind == 'scallop' and part == '11211':
                put(m, b, '25269', icing, (-10, 10, -18), QUARTER_LOW_LEFT, note=f'{note} scallop')
                put(m, b, '25269', icing, (10, 10, -18), QUARTER_LOW_RIGHT, note=f'{note} scallop')
            else:
                for sx in SIDE_STUDS[part]:
                    put(m, b, '98138', icing, (sx, 10, -18), SIDE, note=f'{note} bead')
            pos += k
        joints |= {seg[0] + j for j in joints_of(pieces)} | {seg[0], seg[-1] + 1}
    return joints


def plain_course(m: Model, wall: str, cells: list, at, y: float, h: int, colour, rng: random.Random, avoid: set,
                 note: str = 'wall') -> set:
    table = BRICK1 if h == 3 else PLATE1
    joints = set()
    for seg in lib2._segments(cells):
        avail = [k for k in sorted(table, reverse=True) if made_in(table[k], colour)]
        pieces = split(len(seg), avail, rng, {j - seg[0] for j in avoid})
        pos = seg[0]
        for k in pieces:
            _lay(m, wall, at, pos, table[k], colour, y, note)
            pos += k
        joints |= {seg[0] + j for j in joints_of(pieces)} | {seg[0], seg[-1] + 1}
    return joints


# The courses of an iced wall, relative to its foot: (height in plates, kind). A window's sill plate is at 6, its
# frame 7..13, its crown 13..17; a door's frame 0..18 under its arch 18..24; the top plate 24..25 carries the roof.
COURSES = [(3, 'plinth'), (3, 'plain'), (1, 'plain'), (3, 'plain'), (3, 'plain'), (3, 'plain'), (1, 'plain'),
           (1, 'plain'), (3, 'dots'), (3, 'plain'), (1, 'top')]
WALL_TOP = 25


def window(wall: str, a: int) -> list:
    """The openings a candy-glass window at cells a, a + 1 of a wall makes: the frame and crown, the sill, the
    beads beside it and the swag under it."""
    return [Opening(wall, a, a + 1, 7, 17, 'window'), Opening(wall, a - 1, a + 2, 6, 7, 'sill'),
            Opening(wall, a - 1, a - 1, 7, 16, 'beads'), Opening(wall, a + 2, a + 2, 7, 16, 'beads'),
            Opening(wall, a, a + 1, 3, 6, 'swag')]


def door(wall: str, a: int) -> list:
    """A door four studs wide at cells a..a + 3, a candy stick each side, the arch over all six."""
    return [Opening(wall, a, a + 3, 0, 18, 'door'), Opening(wall, a - 1, a - 1, 0, 18, 'stick'),
            Opening(wall, a + 4, a + 4, 0, 18, 'stick'), Opening(wall, a - 1, a + 4, 18, 24, 'arch')]


def candy_stick(m: Model, x: int, y: float, z: int, plates: int, colours=(RED, WHITE), note='candy stick'):
    """A stick of 1 x 1 round plates striped in turn (a peppermint stick)."""
    for i in range(plates):
        m.add('6141', colours[i % len(colours)], x, y + i, z, note=note)


def iced_walls(m: Model, x0: int, z0: int, W: int, D: int, y: float, openings: list, seed: int = 1,
               colour=WALL, plinth=CHOC, icing=ICING, glass=TRANS_YELLOW, door_colour=GREEN,
               courses=COURSES, note='wall') -> dict:
    """Four iced cookie walls one stud thick round x0..x0+W-1, z0..z0+D-1 from y plates up, course by course,
    each wall a run between the corners in a running bond; a white bead of round bricks piped up each corner;
    every course in `courses` ('plinth' in the plinth colour, 'dots' a band of piped beads, 'top' the plate
    the roof's hinges stand on); then what fills each opening. Returns {'top': y of the walls' top}."""
    rng = random.Random(seed)
    spans = wall_spans(x0, z0, W, D)
    prev = {w: set() for w in spans}
    yy = 0
    for h, kind in courses:
        for w, (cells_all, at) in spans.items():
            cells = [c for c in cells_all if not any(o.blocks(w, c, yy, yy + h) for o in openings)]
            if kind == 'dots':
                prev[w] = iced_course(m, w, cells, at, y + yy, 'dots', rng, prev[w], colour, icing, note + ' band')
            elif kind == 'top':
                cells_top = [c for c in cells_all]
                if w in ('front', 'back'):
                    cells_top = [x0] + cells_top + [x0 + W - 1]
                    at_top = (lambda zz: (lambda a: (a, zz)))(z0 + D - 1 if w == 'front' else z0)
                else:
                    at_top = at
                    # a front or back top two plates wide takes the side walls' end cell beside it
                    if any(o.wall == 'front' and o.kind == 'arch' for o in openings):
                        cells_top = [c for c in cells_top if c != z0 + D - 2]
                    if any(o.wall == 'back' and o.kind == 'arch' for o in openings):
                        cells_top = [c for c in cells_top if c != z0 + 1]
                if any(o.wall == w and o.kind == 'arch' for o in openings):
                    # two plates wide over a wall with a door arch: the arch's backing hangs under its inner row
                    lo = cells_top[0]
                    x, z = at_top(lo)
                    if w in ('front', 'back'):
                        prev[w] = lib2.run(m, lib2.PLATE2, colour, x, y + yy, z - 1 if w == 'front' else z,
                                           len(cells_top), 'x', rng, avoid=prev[w], note=note + ' top')
                    else:
                        prev[w] = lib2.run(m, lib2.PLATE2, colour, x if w == 'left' else x - 1, y + yy, z,
                                           len(cells_top), 'z', rng, avoid=prev[w], note=note + ' top')
                    continue
                prev[w] = plain_course(m, w, cells_top, at_top, y + yy, 1, colour, rng, prev[w], note + ' top')
            else:
                c = plinth if kind == 'plinth' else colour
                prev[w] = plain_course(m, w, cells, at, y + yy, h, c, rng, prev[w], note)
        yy += h
    # the corners: a piped bead of white round bricks the walls' height under the top plate
    top = sum(h for h, _ in courses)
    for (cx, cz) in ((x0, z0), (x0 + W - 1, z0), (x0, z0 + D - 1), (x0 + W - 1, z0 + D - 1)):
        k = 0
        while k + 3 <= top - 1:
            m.add('3062b', icing, cx, y + k, cz, note=note + ' corner bead')
            k += 3
        while k < top - 1:
            m.add('6141', icing, cx, y + k, cz, note=note + ' corner bead')
            k += 1
    fill(m, openings, spans, y, rng, icing=icing, glass=glass, door_colour=door_colour, colour=colour, note=note)
    return {'top': y + top}


def fill(m: Model, openings: list, spans: dict, y: float, rng: random.Random, icing=ICING, glass=TRANS_YELLOW,
         door_colour=GREEN, colour=WALL, note='wall'):
    for o in openings:
        cells_all, at = spans[o.wall]
        rot = FACING[o.wall]
        x, z = at(o.a)
        if o.kind == 'window':
            f = m.add('60592', icing, x, y + 7, z, rot, note=note + ' window')
            put(m, f, '60601', glass, (0, 0, 0), ID, note=note + ' candy glass')
            # the iced crown: a curved-top brick, its length along the wall
            m.add('6091', icing, x, y + 13, z, (rot + 1) % 4, note=note + ' window crown')
        elif o.kind == 'sill':
            plain = o.b - o.a + 1
            m.add({4: '3710', 3: '3623', 2: '3023b'}[plain], icing, x, y + 6, z, rot, note=note + ' sill')
        elif o.kind == 'beads':
            # a bead at the window's top and foot each side (three a side read as ears), a plain brick between
            for k in (7, 10, 13):
                if k == 10:
                    m.add('3005', colour, x, y + k, z, rot, note=note + ' window jamb')
                    continue
                b = m.add('87087', colour, x, y + k, z, rot, note=note + ' window beads')
                put(m, b, '98138', icing, (0, 10, -18), SIDE, note=note + ' window bead')
        elif o.kind == 'swag':
            iced_course(m, o.wall, [o.a, o.a + 1], at, y + 3, 'scallop', rng, set(), colour, icing,
                        note + ' under sill')
        elif o.kind == 'door':
            f = m.add('60596', icing, x, y, z, rot, note=note + ' door frame')
            put(m, f, '60623', col('60623', door_colour, GREEN), (-32, 0, 5), ID, note=note + ' door')
            # a white tile over the frame's top studs, inside the arch's opening (the box check would read the
            # arch's whole box; the audit's exact shapes judge it)
            m.add('2431', icing, x, y + 18, z, rot, note=note + ' door head', check=False)
        elif o.kind == 'stick':
            candy_stick(m, x, y, z, 18, note=note + ' candy stick')
        elif o.kind == 'arch':
            m.add('15254', icing, x, y + 18, z, rot, note=note + ' door arch')
            # behind the arch's opening, the wall carried on a row in (the arch's curve reads against it), hung
            # from the two-wide top plate over it, a course and a course under that
            inward = {'front': (0, -1), 'back': (0, 1), 'left': (1, 0), 'right': (-1, 0)}[o.wall]
            for k in (3, 0):
                for c in range(o.a + 1, o.b, 2):
                    xx, zz = at(c)
                    m.add('3004', colour, xx + inward[0], y + 18 + k, zz + inward[1], rot,
                          note=note + ' arch backing')


# -- the roof's dressing ----------------------------------------------------------------------------------------

def _candy_dress(m: Model, x0: int, L: int, y: float, r: int, side: int, rng: random.Random, k: int):
    """One course of a hinged roof's half, k counted from the eave: the eave course white icing with drips of
    round plates hung under its edge; every third course a swag of white scallops pointing down the roof; the
    fifth a row of peppermints set in the chocolate; the rest chocolate 1 x 2 tiles in a running bond."""
    down = 1 if side == 1 else -1                 # the eave's side of this half (its local frame, untipped)
    if k == 0:
        lib2.run(m, {2: '3069b', 1: '3070b'}, ICING, x0, y, r, L, 'x', rng, note='ginger eave icing')
        for i in range(L):
            m.add('6141', ICING, x0 + i, y - 3, r, note='ginger drip')
            if i % 2 == 0:
                m.add('6141', ICING, x0 + i, y - 4, r, note='ginger drip')
        return
    if k % 3 == 0:
        # quarter-round tiles lying flat, in pairs whose round corners point down the roof: a swag of lobes
        rots = (3, 0) if down == 1 else (2, 1)
        i = 0
        while i + 2 <= L:
            m.add('25269', ICING, x0 + i, y, r, rots[0], note='ginger scallop')
            m.add('25269', ICING, x0 + i + 1, y, r, rots[1], note='ginger scallop')
            i += 2
        if i < L:
            m.add('98138', ICING, x0 + i, y, r, note='ginger scallop end')
        return
    if k == 5:
        i = 0
        while i < L:
            if i % 3 == 1:
                m.add(PEPPERMINT, WHITE, x0 + i, y, r, note='ginger peppermint')
                i += 1
            elif i + 2 <= L and (i + 1) % 3 != 1:
                m.add('3069b', CHOC, x0 + i, y, r, 0, note='ginger chocolate')
                i += 2
            else:
                m.add('3070b', CHOC, x0 + i, y, r, note='ginger chocolate')
                i += 1
        return
    at = 0
    if k % 2:
        m.add('3070b', CHOC, x0, y, r, note='ginger chocolate')
        at = 1
    while at < L:
        if at + 2 <= L:
            m.add('3069b', CHOC, x0 + at, y, r, 0, note='ginger chocolate')
            at += 2
        else:
            m.add('3070b', CHOC, x0 + at, y, r, note='ginger chocolate')
            at += 1


lib2.ROOF_STYLES['ginger'] = dict(rise=2, under=CHOC, top=('3069b',), top_w=(1,), colours=((CHOC, 1),),
                                  moss=None, ridge='3044b', ridge_colour=ICING, eave=None, cap_colour=ICING,
                                  dress=_candy_dress)


def iced_roof(m: Model, x0: int, y: float, z0: int, W: int, D: int, seed: int = 1, colour=WALL,
              kind: str = 'beam', gable: str = 'slope') -> dict:
    """The roof on tilting hinges, its courses dressed in chocolate and icing. kind 'beam' (21325's, the
    default): both halves stop under a level ridge beam capped in white, a white bargeboard standing on each
    half's own verge, so the gable is outlined in icing the same on both sides and meets at the apex; the panel
    white, a fascia of icing along every eave. kind 'closed': lib2's closed ridge (the front half runs on as a
    cap, the back's board stops against the front's). The gables' faces in the cookie colour with two white
    piped lines; the hinges in the walls' and the roof's own colours."""
    first = len(m.parts)
    if kind == 'beam':
        info = lib2.beam_roof(m, x0, int(y), z0, W, D, style='ginger', seed=seed, overhang=2, boards=ICING,
                              timber=colour, cap_colour=ICING, gable=gable, gable_colour=colour)
        # the ridge's cap: its slopes' top studs tiled over, one smooth roll of icing along the ridge (bare, the
        # beam read as a white studded slab)
        kb, r0, bw = info['beam']
        if bw == 4:
            for i in range(W + 2):
                m.add('3069b', ICING, x0 - 1 + i, kb + 5, r0 + 1, 1, note='ridge icing')
    else:
        info = lib2.hinged_roof(m, x0, int(y), z0, W, D, style='ginger', seed=seed, closed=True, boards=ICING,
                                overhang=2, gable='snot', gable_colour=colour, timber=ICING, ridge_colour=ICING)
    for p in m.parts[first:]:
        if p['part'] == '3937' and made_in('3937', colour):
            p['colour'] = colour
        elif p['part'] == '3938' and made_in('3938', CHOC):
            p['colour'] = CHOC
    return info


# -- the module ---------------------------------------------------------------------------------------------------

def transplant(dst: Model, src: Model, x: float, y: float, z: float, rot: int, footprint: tuple):
    """Lay src into dst turned rot quarter turns, the low corner of its footprint (W, D studs from its own
    origin) at x, z studs and its own y = 0 at y plates; the box check only for parts src checked (a hinged
    half's parts and a pane in its frame sit in each other by design). The footprint, not the parts' boxes,
    places it: a gable's face tiles stand 8 LDU past the lattice and would set the whole house off its studs."""
    R = lib2.rot_y(rot)
    moved = [(p, lib2.apply(R, p['origin']), lib2.mul(R, p['M'])) for p in src.parts]
    W, D = footprint
    corners = [lib2.apply(R, (cx * lib2.STUD, 0, cz * lib2.STUD)) for cx in (0, W) for cz in (0, D)]
    lo = (min(c[0] for c in corners), 0.0, min(c[2] for c in corners))
    shift = (x * lib2.STUD - lo[0], y * lib2.PLATE - lo[1], z * lib2.STUD - lo[2])
    for (p, o, M) in moved:
        dst.add_at(p['part'], p['colour'], tuple(o[i] + shift[i] for i in range(3)), M, note=p['note'],
                   check=not p['grouped'])
    dst.problems.extend(src.problems)


def house(W: int = 16, D: int = 10, seed: int = 3) -> tuple[Model, dict]:
    """The iced house in its own frame, ridge along x: the door in the +x gable wall (between candy sticks under
    the arch), three candy-glass windows down each long wall, one in the far gable wall, the roof on."""
    m = Model('house')
    x0 = z0 = 0
    xr = x0 + W - 1
    openings = door('right', z0 + (D - 4) // 2)
    for a in (x0 + 2, x0 + (W - 2) // 2, x0 + W - 4):
        openings += window('front', a) + window('back', a)
    openings += window('left', z0 + (D - 2) // 2)
    walls = iced_walls(m, x0, z0, W, D, 0, openings, seed=seed)
    roof = iced_roof(m, x0, walls['top'], z0, W, D, seed=seed)
    return m, {'walls': walls, 'roof': roof, 'W': W, 'D': D, 'xr': xr}


def module(m: Model, seed: int = 3) -> dict:
    """The technique module: the iced house 16 x 10 turned gable-on (its door toward the viewer, a long wall and
    its roof seen beside it, as a gingerbread house is shown) on a plate of snow."""
    W, D = 16, 10
    lib2.woven(m, {(x, z) for x in range(D + 4) for z in range(W + 4)}, 0, ICING, random.Random(seed),
               note='snow')
    h, info = house(W, D, seed)
    # turned three quarters: its +x gable faces +z (the front), its own front wall -x (the hero's side)
    transplant(m, h, 2, 2, 2, 3, (W, D))
    return info


def main(argv: list[str]) -> int:
    out = Path(argv[1] if len(argv) > 1 else 'ginger_module.ldr')
    m = Model('Gingerbread technique module')
    info = module(m)
    m.write_ldr(out, 'Gingerbread technique module: piped icing, candy glass, an iced roof')
    print(f'{out}: {m.count()} parts, pitch {info["roof"]["pitch"]}, problems {len(m.problems)}')
    for p in m.problems[:20]:
        print('  ', p)
    fl = m.floating()
    print(f'floating by box: {len(fl)}', [m.parts[i]['note'] for i in fl[:8]])
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
