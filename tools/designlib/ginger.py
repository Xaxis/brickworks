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
                  WHITE, RED, GREEN, REDDISH_BROWN, MEDIUM_NOUGAT, DBG, TRANS_YELLOW, TRANS_CLEAR)
from detail import put, col, ID, SIDE, LATTICE_IN_ROUND_WINDOW, turned  # noqa: E402
from gallery import eave_cornice as gallery_cornice  # noqa: E402

WALL = MEDIUM_NOUGAT
ICING = WHITE
CHOC = REDDISH_BROWN
LIT = 191                                    # bright light orange: a lamp-lit room seen through the glass
PEPPERMINT = '98138p0d'                      # Tile 1 x 1 Round with Spiral Red Pattern (10267's)
TILE_IDS = {'3070b', '3069b', '63864', '2431', '6636', '4162'}

BRICK1 = {1: '3005', 2: '3004', 3: '3622', 4: '3010', 6: '3009', 8: '3008'}
MASONRY = {2: '98283', 4: '15533'}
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
        return (self.kind != 'plain' and wall == self.wall and self.a <= cell <= self.b and y0 < self.y1
                and y1 > self.y0)

    def plain(self, wall: str, cell: int, y0: float, y1: float) -> bool:
        """A 'plain' opening: a piped course lays plain bricks here (its icing would stand into what is there)."""
        return (self.kind == 'plain' and wall == self.wall and self.a <= cell <= self.b and y0 < self.y1
                and y1 > self.y0)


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
                 note: str = 'wall', masonry: float = 0.0) -> set:
    table = BRICK1 if h == 3 else PLATE1
    joints = set()
    for seg in lib2._segments(cells):
        avail = [k for k in sorted(table, reverse=True) if made_in(table[k], colour)]
        pieces = split(len(seg), avail, rng, {j - seg[0] for j in avoid})
        pos = seg[0]
        for k in pieces:
            part = table[k]
            # now and then a brick of embossed masonry among the plain ones (the tower's texture, carried into the
            # house so the two read as one building: critic r2)
            if h == 3 and masonry and k in MASONRY and made_in(MASONRY[k], colour) and rng.random() < masonry:
                part = MASONRY[k]
            _lay(m, wall, at, pos, part, colour, y, note)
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


# The build's walls (the lead's look at m6): a piped course at sill height that is also every window's sill drip
# (scallop lobes the wall's length, 3..6), a white sill 6..7, a 1 x 4 x 3 casement 7..16 under a curved-top crown
# 16..20, and the band of piped beads at the eave (21..24).
HOUSE_COURSES = [(3, 'plinth'), (3, 'scallop'), (1, 'plain'), (3, 'plain'), (3, 'plain'), (3, 'plain'),
                 (3, 'plain'), (1, 'plain'), (1, 'plain'), (3, 'dots'), (1, 'top')]


def window4(wall: str, a: int) -> list:
    """A casement four studs wide at cells a..a + 3 (1 x 4 x 3, two latticed panes, a lit room behind), its white
    sill a stud wider each side, its crown a curved-top 1 x 4 brick: frame, sill drip (the scallop course under
    it) and crown, one continuous outline."""
    return [Opening(wall, a, a + 3, 7, 20, 'window4'), Opening(wall, a - 1, a + 4, 6, 7, 'sill')]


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
               courses=COURSES, masonry: float = 0.0, note='wall') -> dict:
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
            if kind in ('dots', 'scallop'):
                bare = [c for c in cells if any(o.plain(w, c, yy, yy + h) for o in openings)]
                iced = [c for c in cells if c not in bare]
                prev[w] = iced_course(m, w, iced, at, y + yy, kind, rng, prev[w], colour, icing, note + ' band')
                if bare:
                    prev[w] |= plain_course(m, w, bare, at, y + yy, h, colour, rng, prev[w], note)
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
                prev[w] = plain_course(m, w, cells, at, y + yy, h, c, rng, prev[w], note, masonry=masonry)
        yy += h
    # the corners: a piped bead of white round bricks the walls' height under the top plate, a candy button
    # set in it twice on the way up (a coloured round plate between white ones), each corner its own colours
    top = sum(h for h, _ in courses)
    pattern = ['b', 'b', 'c', 'p', 'p', 'b', 'b', 'c', 'p', 'p', 'b', 'b']   # b: round brick, c/p: round plate
    for n, (cx, cz) in enumerate(((x0, z0), (x0 + W - 1, z0), (x0, z0 + D - 1), (x0 + W - 1, z0 + D - 1))):
        k, i = 0, 0
        for kind in pattern:
            if k >= top - 1:
                break
            if kind == 'b' and k + 3 <= top - 1:
                m.add('3062b', icing, cx, y + k, cz, note=note + ' corner bead')
                k += 3
            else:
                c = CANDY[(n + i) % len(CANDY)] if kind == 'c' else icing
                i += kind == 'c'
                m.add('6141', c, cx, y + k, cz, note=note + (' corner candy' if kind == 'c' else ' corner bead'))
                k += 1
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
        elif o.kind == 'window4':
            # 10185's casement: a 1 x 4 x 3 frame with its two panes at the set's offsets (closed, turned, never
            # mirrored), latticed (60607, 21325's); behind it a lit room wall two 1 x 4 x 3 bricks high
            f = m.add('60594', icing, x, y + 7, z, rot, note=note + ' casement')
            for pos, mat in (((32, 4, 4), (0, 0, 1, 0, 1, 0, -1, 0, 0)), ((-32, 4, 4), (0, 0, -1, 0, 1, 0, 1, 0, 0))):
                put(m, f, '60607', icing, pos, mat, note=note + ' lattice pane')
            # the crown: a white 1 x 4 arch on the frame, its half-moon a lit fanlight (the room's wall carried up)
            # on a 1 x 4 plate with studs at its ends only (10267's 92593), so no stud shows under the arch
            m.add('92593', icing, x, y + 16, z, rot, note=note + ' window head')
            m.add('3659', icing, x, y + 17, z, rot, note=note + ' window arch')
            inward = {'front': (0, -1), 'back': (0, 1), 'left': (1, 0), 'right': (-1, 0)}[o.wall]
            for k in (0, 9):
                m.add('49311', LIT, x + inward[0], y + k, z + inward[1], rot, note=note + ' lit room')
            m.add('3010', LIT, x + inward[0], y + 18, z + inward[1], rot, note=note + ' lit room')
        elif o.kind == 'lamp':
            # a lantern in the wall: a headlight brick, a clear-yellow round tile glowing in its recess
            h = m.add('4070', colour, x, y + o.y0, z, rot, note=note + ' lamp')
            put(m, h, '98138', TRANS_YELLOW, (0, 10, -14), SIDE, note=note + ' lamp glow')
        elif o.kind == 'sill':
            plain = o.b - o.a + 1
            m.add({6: '3666', 4: '3710', 3: '3623', 2: '3023b'}[plain], icing, x, y + 6, z, rot, note=note + ' sill')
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
            m.add('2431', LIT, x, y + 18, z, rot, note=note + ' door head', check=False)
            # a lit hall behind the door's panes, two rows in (a row in, the door's leaf met it by 2 LDU)
            inward = {'front': (0, -1), 'back': (0, 1), 'left': (1, 0), 'right': (-1, 0)}[o.wall]
            for k in (0, 9):
                m.add('49311', LIT, x + 2 * inward[0], y + k, z + 2 * inward[1], rot, note=note + ' lit hall')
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
                    m.add('3004', LIT, xx + inward[0], y + 18 + k, zz + inward[1], rot,
                          note=note + ' arch backing')


# -- the roof's dressing ----------------------------------------------------------------------------------------

CANDY = (RED, lib2.LIME, lib2.BRIGHT_PINK, lib2.MEDIUM_AZURE)   # candy buttons between white beads, in turn


def _chocolate(m: Model, x0: int, L: int, y: float, r: int, k: int):
    """A course of chocolate tiles of mixed lengths (1 x 4, 1 x 3, 1 x 2) in a bond whose joints move course by
    course: shingles, not a grid."""
    seq = ((4, 3, 2), (2, 4, 3), (3, 2, 4))[k % 3]
    table = {1: '3070b', 2: '3069b', 3: '63864', 4: '2431'}
    at, i = 0, 0
    while at < L:
        n = min(seq[i % 3], L - at)
        m.add(table[n], CHOC, x0 + at, y, r, 0, note='ginger chocolate')
        at += n
        i += 1


def _scallops(m: Model, x0: int, L: int, y: float, r: int, down: int, note='ginger scallop'):
    """Quarter-round tiles lying flat in pairs whose round corners point down the roof: a swag of lobes."""
    rots = (3, 0) if down == 1 else (2, 1)
    i = 0
    while i + 2 <= L:
        m.add('25269', ICING, x0 + i, y, r, rots[0], note=note)
        m.add('25269', ICING, x0 + i + 1, y, r, rots[1], note=note)
        i += 2
    if i < L:
        m.add('98138', ICING, x0 + i, y, r, note=note + ' end')


def _peppermints(m: Model, x0: int, L: int, y: float, r: int):
    """Peppermints set in the chocolate every third stud."""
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


def _eave(m: Model, x0: int, L: int, y: float, r: int):
    """The eave: white piped rounds with a candy button every third stud, a drip of a round plate hung under its
    edge at every stud."""
    for i in range(L):
        c = CANDY[(i // 3) % len(CANDY)] if i % 3 == 1 else ICING
        m.add('98138', c, x0 + i, y, r, note='ginger eave icing' if c == ICING else 'ginger eave candy')
        m.add('6141', ICING, x0 + i, y - 3, r, note='ginger drip')     # (a second under it met the eave's beads)


def _fringe(m: Model, xs: tuple, y: float, r: int, down: int, k: int):
    """Icing dripping under the rake: under each verge column a round plate hung by its stud in the panel's
    underside, every third a second under it (the eave's drips, carried up both rakes)."""
    if k % 2:
        return
    for vx in xs:
        m.add('6141', ICING, vx, y - 3, r, note='ginger rake drip')
        if k % 4 == 2:
            m.add('6141', ICING, vx, y - 4, r, note='ginger rake drip')


def _cap(m: Model, xs: int, n: int, y: float, r: int, rng: random.Random):
    """The ridge's cap over its one white plate: piped round tiles, a candy button every fourth."""
    for i in range(n):
        c = CANDY[(i // 4) % len(CANDY)] if i % 4 == 2 else ICING
        m.add('98138', c, xs + i, y, r, note='ginger ridge bead' if c == ICING else 'ginger ridge candy')


def _make_dress(top: dict):
    """The dressing of each course k (from the eave) of a half whose top dressed course is top[side]: the eave;
    the top course a swag of scallops (icing dripping from the ridge) and every fourth below it; a row of
    peppermints between swags; chocolate between; icing drips under both rakes."""
    def dress(m: Model, x0: int, L: int, y: float, r: int, side: int, rng: random.Random, k: int):
        down = 1 if side == 1 else -1             # the eave's side of this half (its local frame, untipped)
        kmax = top[side]
        if k <= kmax - 2:
            _fringe(m, (x0 - 1, x0 + L), y, r, down, k)
        if k == 0:
            _eave(m, x0, L, y, r)
        elif (kmax - k) % 4 == 0 and k >= 2:
            _scallops(m, x0, L, y, r, down)
        elif (kmax - k) % 4 == 2 and k >= 2:
            _peppermints(m, x0, L, y, r)
        else:
            _chocolate(m, x0, L, y, r, k)
    return dress


GINGER = dict(rise=2, under=CHOC, top=('3069b',), top_w=(1,), colours=((CHOC, 1),), moss=None, ridge='3044b',
              ridge_colour=ICING, eave=None, cap_colour=ICING, verge_runs=True)
lib2.ROOF_STYLES['ginger'] = dict(GINGER, dress=_make_dress({0: 99, 1: 99}), cap=_cap, cap_lift=1)


def iced_roof(m: Model, x0: int, y: float, z0: int, W: int, D: int, seed: int = 1, colour=WALL,
              pitch: float = 45.0, kind: str = 'beam') -> dict:
    """The roof on tilting hinges, its courses dressed in chocolate and icing (`_make_dress`), icing drips under
    its eaves and rakes, the gables left to `iced_gable`, the hinges in the walls' and the roof's own colours. A dry
    run first finds each half's top dressed course (the ridge's drip line).

    kind 'beam' (the default since the critics, c2 and c3: "the ridge does not meet, the peak lopsided"):
    lib2.beam_roof, both halves stopping under a level ridge beam, symmetric at both gables. Over a depth of 11 or
    12 its pitch is 50.2 degrees, the face of a 2 x 1 slope, so the white cap of 2 x 1 slopes back to back carries
    the roof's planes on through the ridge (at 58.9 degrees, the module's, it stood on the roof as a lid); piped
    round tiles and candy buttons on the cap's two rows of top studs, a plate over the planes. The bargeboards
    (21325's brick on each half's verge) chocolate like the panel, a thin white line of tiles along their tops.
    kind 'closed': lib2's closed ridge (the front half runs on as the cap, a cap's width past the back at each
    gable), its cap one plate of piped rounds, its verges a thin white run."""
    top = {}

    def record(mm, xx, LL, yy, rr, side, rng, k):
        top[side] = max(top.get(side, -1), k)
    first = len(m.parts)
    if kind == 'beam':
        lib2.ROOF_STYLES['ginger'] = dict(GINGER, dress=record)
        lib2.beam_roof(Model('dry'), x0, int(y), z0, W, D, style='ginger', seed=seed, overhang=2, boards=CHOC,
                       cap_colour=ICING, gable=None, pitch=pitch)
        lib2.ROOF_STYLES['ginger'] = dict(GINGER, dress=_make_dress(top))
        info = lib2.beam_roof(m, x0, int(y), z0, W, D, style='ginger', seed=seed, overhang=2, boards=CHOC,
                              cap_colour=ICING, gable=None, pitch=pitch)
        kb, r0, bw = info['beam']
        for p in m.parts[first:]:
            if p['note'] == 'bargeboard' and p['part'] in TILE_IDS:
                p['colour'] = ICING                  # a thin line of icing along each chocolate bargeboard
        if bw == 4:
            # piped rounds on the cap's top studs (its slopes' high ends, two rows), a candy button every fourth
            for i in range(W + 2):
                for j, row in enumerate((r0 + 1, r0 + 2)):
                    c = CANDY[((i + 2 * j) // 4) % len(CANDY)] if (i + 2 * j) % 4 == 2 else ICING
                    m.add('98138', c, x0 - 1 + i, kb + 5, row,
                          note='ginger ridge bead' if c == ICING else 'ginger ridge candy')
    else:
        lib2.ROOF_STYLES['ginger'] = dict(GINGER, dress=record, cap=_cap, cap_lift=1)
        lib2.hinged_roof(Model('dry'), x0, int(y), z0, W, D, style='ginger', seed=seed, closed=True, boards=ICING,
                         overhang=2, gable=None, ridge_colour=ICING, pitch=pitch)
        lib2.ROOF_STYLES['ginger'] = dict(GINGER, dress=_make_dress(top), cap=_cap, cap_lift=1)
        info = lib2.hinged_roof(m, x0, int(y), z0, W, D, style='ginger', seed=seed, closed=True, boards=ICING,
                                overhang=2, gable=None, ridge_colour=ICING, pitch=pitch)
    for p in m.parts[first:]:
        if p['part'] == '3937' and made_in('3937', colour):
            p['colour'] = colour
        elif p['part'] == '3938' and made_in('3938', CHOC):
            p['colour'] = CHOC
    info['top_course'] = dict(top)
    return info


def iced_gable(m: Model, gx: int, y: int, z0: int, D: int, under, face: str, rng: random.Random, colour=WALL,
               window: bool = False, icing=ICING, beam=None, note='gable') -> dict:
    """A gable filled studs up to the rake, closed against it: courses of bricks, each as wide as the roof over it
    allows with 1 LDU to spare, each end's last cell a 45-degree 2 x 1 slope's high end (3040b) with its low end a
    cell further out (a 2 x 1 slope falls a brick a stud, steeper than the rake, so it stays under it), then plate
    courses to the apex while a cell fits. window: an iced round-topped window in the middle (a white frame with
    its lattice, 10243's offset; a white sill; a lit wall behind). High in the gable, in the highest brick course
    whose middle two cells are its own, a pair of peppermints on a brick with two side studs (10267's).
    Returns {'courses': n, 'cells': [(a, b, y)], 'window': y or None, 'peppermints': y or None}."""
    lit_dx = 1 if face == '-x' else -1
    rot = 1 if face == '+x' else 3                       # a side stud toward the gable's face
    zc = z0 + D // 2 - 1                                # the middle cells zc, zc + 1 (D even)
    if beam is not None:
        # under a ridge beam (beam_roof's (plates of its underside, first row, rows)): where no half reaches, the
        # beam's underside is the roof, and the gable is built up to it exactly (its middle rows are its posts)
        kb, r0, bw = beam
        roof = under

        post = (r0 + 1, r0 + bw - 2)                   # the beam's middle rows: its posts

        def under(zz, roof=roof):
            u = roof(zz)
            if u is None and post[0] * lib2.STUD <= zz <= (post[1] + 1) * lib2.STUD:
                return kb * lib2.PLATE
            return u

    def fits(c, top):
        us = [under(c * lib2.STUD + t) for t in (0, 5, 10, 15, 20)]
        return all(u is not None and u >= top + 1 for u in us)
    def slope_fits(c, cy, out):
        # a 2 x 1 slope's toe over cell c, falling from a brick at the cell it leaves to a plate's half at the far
        # edge: the roof over it must clear that line by 1 LDU (under a beam the halves' top edges come low)
        yb = cy * lib2.PLATE
        for t in (0, 5, 10, 15, 20):
            zz = c * lib2.STUD + (t if out > 0 else 20 - t)
            u = under(zz)
            if u is None or u < yb + 24 - t + 1:
                return False
        return True
    # first the courses (where each runs), then the window and the peppermints, then the bricks
    plan = []
    yy = y
    while True:
        ok = [c for c in range(z0, z0 + D) if fits(c, (yy + 3) * lib2.PLATE)]
        if len(ok) < 2:
            break
        plan.append((ok[0], ok[-1], yy))
        yy += 3
    win = None
    if window:
        for (a, b, cy) in plan:
            if b - a + 1 >= 6 and all(fits(c, (cy + 9) * lib2.PLATE) for c in (zc - 1, zc + 2)):
                win = cy
                break
    pep = None
    for (a, b, cy) in reversed(plan):
        lo_end, hi_end = a - 1 >= z0, b + 1 <= z0 + D - 1
        body_lo, body_hi = a + (1 if lo_end else 0), b - (1 if hi_end else 0)
        if body_lo <= zc and body_hi >= zc + 1 and not (win is not None and win <= cy < win + 9):
            pep = cy
            break
    out = []
    for (a, b, cy) in plan:
        lo_end, hi_end = a - 1 >= z0, b + 1 <= z0 + D - 1
        blocked = {zc, zc + 1} if (win is not None and win <= cy < win + 9) or cy == pep else set()
        body = [c for c in range(a, b + 1) if c not in blocked and not (lo_end and c == a)
                and not (hi_end and c == b)]
        for seg in lib2._segments(body):
            lib2.run(m, BRICK1, colour, gx, cy, seg[0], len(seg), 'z', rng, note=note)
        if lo_end and slope_fits(a - 1, cy, -1):
            m.add('3040b', colour, gx, cy, a - 1, 2, note=note + ' rake slope')
        elif lo_end:
            m.add('3005', colour, gx, cy, a, note=note)          # no room for the slope's toe: the high cell alone
        if hi_end and slope_fits(b + 1, cy, 1):
            m.add('3040b', colour, gx, cy, b, 0, note=note + ' rake slope')
        elif hi_end:
            m.add('3005', colour, gx, cy, b, note=note)
        if cy == pep:
            h = m.add('11211', colour, gx, cy, zc, rot, note=note + ' peppermint brick')
            for sx in (-10, 10):
                put(m, h, PEPPERMINT, WHITE, (sx, 10, -18), SIDE, note=note + ' peppermint')
        out.append((a, b, cy))
    yy = plan[-1][2] + 3 if plan else y
    # the apex: plate courses on up while a cell fits under the roof (steps of a plate, so no dark gap stays)
    while True:
        yt = (yy + 1) * lib2.PLATE
        ok = [c for c in range(z0, z0 + D)
              if all(under(c * lib2.STUD + t) is not None and under(c * lib2.STUD + t) >= yt + 1 for t in (0, 10, 20))]
        if not ok:
            break
        lib2.run(m, PLATE1, colour, gx, yy, ok[0], len(ok), 'z', rng, note=note + ' apex')
        yy += 1
    if beam is not None:
        # the beam's rows built up to its underside exactly: a 1 x 1 plate on each where the apex left a plate
        kb, r0, bw = beam
        tops = {}
        for q in m.parts:
            if abs(q['M'][1][1]) > 0.999 and int(q['lo'][0] // 20) <= gx <= int((q['hi'][0] - 1) // 20):
                for c in range(int(q['lo'][2] // 20), int((q['hi'][2] - 1) // 20) + 1):
                    if r0 <= c < r0 + bw and q['hi'][1] <= kb * lib2.PLATE + 0.5:
                        tops[c] = max(tops.get(c, 0), q['hi'][1])
        for c in range(r0 + 1, r0 + bw - 1):
            t = tops.get(c)
            if t is None:
                continue
            k = round(t / lib2.PLATE)
            while k < kb:
                m.add('3024', colour, gx, k, c, note=note + ' beam post')
                k += 1
    if win is not None:
        m.add('3023b', icing, gx, win, zc, 1, note=note + ' window sill')
        f = m.add('30044', icing, gx, win + 1, zc, 1, note=note + ' round window')
        put(m, f, "30046", icing, LATTICE_IN_ROUND_WINDOW, ID, note=note + " window lattice")
        # the lit room behind it: bricks from the walls' top (a plate two wide under this gable) to its top
        k = y
        while k < win + 9:
            m.add('3004', LIT, gx + lit_dx, k, zc, 1, note=note + ' lit room')
            k += 3
    return {'courses': len(out), 'cells': out, 'window': win, 'peppermints': pep}


def candy_column(m: Model, x: int, y: float, z: int, plates: int, colours=(RED, WHITE), note='candy column'):
    """A candy-stick corner of round bricks striped in turn, round plates for what a brick does not fill."""
    k, i = 0, 0
    while k + 3 <= plates:
        m.add('3062b', colours[i % 2], x, y + k, z, note=note)
        k += 3
        i += 1
    while k < plates:
        m.add('6141', colours[i % 2], x, y + k, z, note=note)
        k += 1
        i += 1


def tower(m: Model, x0: int, z0: int, y: float, wall_top: int, win_at: int, rng: random.Random, n: int = 4,
          solid: int = 0, link_top: int = 0, eave_band: int = 21, colour=WALL, note='tower') -> dict:
    """A gingerbread tower n x n (n = 4) from y: up to `solid` (where the house hides it) courses of 2 x 4 bricks
    crossed course by course on a chocolate plinth; above, candy-stick corners of striped round bricks, faces of
    gingerbread masonry (98283) two studs wide, a band of beads piped on headlight bricks' recessed studs (4070)
    under the windows and over them, and on every face an iced round-topped window (a white frame and its lattice
    on a white sill) from win_at, a floor of one plate across the tower under them carrying a lit core seen
    through all four; at the top a cornice of white inverted slopes under a 6 x 6 eave plate, a pyramid of two
    rings of 45-degree slopes (chocolate faces, white double convex hips, the upper ring all hips) and a striped
    candy spire. Returns {'top': plates}."""
    x1, z1 = x0 + n - 1, z0 + n - 1
    faces = {'front': ([(x, z1) for x in range(x0 + 1, x1)], 0), 'back': ([(x, z0) for x in range(x0 + 1, x1)], 2),
             'left': ([(x0, z) for z in range(z0 + 1, z1)], 3), 'right': ([(x1, z) for z in range(z0 + 1, z1)], 1)}
    cornice = wall_top - 3
    floor = win_at - 1
    yy = y
    upper = yy
    # one texture from the plinth to the cornice (critic r1: three stacked builds): masonry faces, a chocolate
    # plinth, a band of beads on headlight bricks at the house's eave (the tower and the house share that line)
    # and over the windows, a white floor plate under the windows as a piped string course, candy-stick corners
    # the full height
    bands = {y + eave_band, win_at + 10}
    while yy < cornice:
        if yy == floor:
            m.add('3031', ICING, x0, yy, z0, note=note + ' floor')
            yy += 1
            continue
        if yy == win_at + 9:
            for face, (cells, rot) in faces.items():
                m.add('3023b', ICING, cells[0][0], yy, cells[0][1], rot, note=note + ' window lintel')
            yy += 1
            continue
        for face, (cells, rot) in faces.items():
            cx, cz = cells[0]
            if win_at <= yy < win_at + 9:
                continue
            if yy == y:
                m.add('3004', CHOC, cx, yy, cz, rot, note=note + ' plinth')
            elif yy in bands and not (face == 'right' and yy < link_top):
                for (bx, bz) in cells:
                    h = m.add('4070', colour, bx, yy, bz, rot, note=note + ' band')
                    put(m, h, '98138', ICING, (0, 10, -14), SIDE, note=note + ' band bead')
            else:
                m.add('98283', colour, cx, yy, cz, rot, note=note + ' masonry')
        yy += 3
    for (cx, cz) in ((x0, z0), (x1, z0), (x0, z1), (x1, z1)):
        candy_column(m, cx, y, cz, floor - y, note=note + ' candy corner')
        candy_column(m, cx, floor + 1, cz, cornice - floor - 1, colours=(WHITE, RED), note=note + ' candy corner')
    for face, (cells, rot) in faces.items():
        cx, cz = cells[0]
        m.add('3023b', ICING, cx, win_at, cz, rot, note=note + ' window sill')
        f = m.add('30044', ICING, cx, win_at + 1, cz, rot, note=note + ' window')
        put(m, f, '30046', ICING, LATTICE_IN_ROUND_WINDOW, ID, note=note + ' window lattice')
    for k in (0, 3, 6):
        m.add('3003', LIT, x0 + 1, win_at + k, z0 + 1, note=note + ' lit core')
    # the cornice: white inverted slopes on the walls' last course, their lips under the eave
    gallery_cornice(m, x0, z0, n, n, cornice, ICING, front=True, note=note + ' cornice')
    m.add('3958', CHOC, x0 - 1, wall_top, z0 - 1, note=note + ' eave')
    roof_y = wall_top + 1
    # the first ring: chocolate 45-degree faces, white double convex hips (icing down each hip)
    X0, X1, Z0, Z1 = x0 - 1, x1 + 1, z0 - 1, z1 + 1
    for (cx, cz, rot) in ((X0, Z1 - 1, 3), (X1 - 1, Z1 - 1, 0), (X1 - 1, Z0, 1), (X0, Z0, 2)):
        m.add('3045', ICING, cx, roof_y, cz, rot, note=note + ' hip')
    for c in range(X0 + 2, X1 - 1, 2):
        m.add('3039', CHOC, c, roof_y, Z1 - 1, 0, note=note + ' roof')
        m.add('3039', CHOC, c, roof_y, Z0, 2, note=note + ' roof')
    for c in range(Z0 + 2, Z1 - 1, 2):
        m.add('3039', CHOC, X0, roof_y, c, 3, note=note + ' roof')
        m.add('3039', CHOC, X1 - 1, roof_y, c, 1, note=note + ' roof')
    # the steep top: four 75-degree double convex corners three bricks high, a spire on their four studs
    yk = roof_y + 3
    for (cx, cz, rot) in ((x0, z0 + 2, 3), (x0 + 2, z0 + 2, 0), (x0 + 2, z0, 1), (x0, z0, 2)):
        m.add('3685', CHOC, cx, yk, cz, rot, note=note + ' spire roof')
    sy = yk + 9
    # a slender candy needle (critic r1: the cone stack read as a traffic cone): a jumper on the four studs, round
    # plates striped red and white, a peppermint on its tip
    # (critic r2: the needle a constant stack on a flat cap): a white cone tapering the steep top into the
    # needle, round plates striped red and white, a swirl of white icing on its tip
    m.add('3942c', ICING, x0 + 1, sy, z0 + 1, note=note + ' spire')
    for i in range(6):
        m.on_stud('6141', (RED, WHITE)[i % 2], x0 + 1.5, sy + 6 + i, z0 + 1.5, note=note + ' spire needle')
    m.on_stud('15470', ICING, x0 + 1.5, sy + 12, z0 + 1.5, note=note + ' spire swirl')
    return {'top': sy + 14}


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


# -- the build ----------------------------------------------------------------------------------------------------

def occupied(m: Model, y: float) -> set:
    """The cells (x, z) whose studs at y plates a face-up part stands on."""
    out = set()
    for p in m.parts:
        if abs(p['lo'][1] - y * lib2.PLATE) > 0.5 or abs(p['M'][1][1]) < 0.999:
            continue
        for x in range(int(p['lo'][0] // 20), int((p['hi'][0] - 1) // 20) + 1):
            for z in range(int(p['lo'][2] // 20), int((p['hi'][2] - 1) // 20) + 1):
                out.add((x, z))
    return out


def tile_tops(m: Model, cells: list, y: float, colour, rng: random.Random, note: str):
    """Tiles over cells (x, z) on the studs at y, the longest that fit along each run (no bare studs left)."""
    for (along, rows) in (('x', sorted({z for _, z in cells})),):
        for zz in rows:
            xs = sorted(x for x, z in cells if z == zz)
            for seg in lib2._segments(xs):
                lib2.run(m, {1: '3070b', 2: '3069b', 3: '63864', 4: '2431', 6: '6636', 8: '4162'}, colour, seg[0],
                         y, zz, len(seg), 'x', rng, note=note)


def build(seed: int = 7) -> tuple[Model, dict]:
    """The gingerbread house in its own frame (ridge along x, the door's gable at +x), its tower behind the far
    gable joined by a link, on a chocolate board under smooth snow with a short candy path to the board's edge:
    what `gingerbread_house` turns gable-on."""
    rng = random.Random(seed)
    m = Model('gingerbread house')
    W, D = 16, 12                                        # 12 deep: the beam roof's pitch is its cap's own 50 degrees
    x0 = z0 = 0
    xr, zf = x0 + W - 1, z0 + D - 1
    bx0, bx1, bz0, bz1 = -7, 24, -3, zf + 3
    board = {(x, z) for x in range(bx0, bx1 + 1) for z in range(bz0, bz1 + 1)}
    # two layers of big plates laid across each other, so the board is one piece whatever stands on it
    lib2.fill(m, board, -2, CHOC, rng, kind='plate', note='board', along='z')
    lib2.fill(m, board, -1, CHOC, rng, kind='plate', note='board', along='x', from_front=True)
    # the house's walls: the door in the middle of the +x gable, arched casements down both long walls, plain
    # courses where the link stands against the far gable
    dz = z0 + (D - 4) // 2                               # the door's first cell
    tz0 = z0 + (D - 4) // 2                              # the tower's (and the link's) first row
    openings = door('right', dz) + [Opening('left', tz0, tz0 + 3, 0, 25, 'plain')]
    for a in (x0 + 3, x0 + 9):
        openings += window4('front', a) + window4('back', a)
    walls = iced_walls(m, x0, z0, W, D, 0, openings, seed=seed, courses=HOUSE_COURSES, masonry=0.3)
    top = walls['top']
    roof = iced_roof(m, x0, top, z0, W, D, seed=seed, pitch=45.0)
    under = roof['under']
    gables = [iced_gable(m, x0, top, z0, D, under, '-x', rng, beam=roof['beam']),
              iced_gable(m, xr, top, z0, D, under, '+x', rng, window=True, beam=roof['beam'])]
    # no bare studs under the eaves: the walls' top course tiled beside the hinges
    hinged = set()
    for p in m.parts:
        if p['note'] == 'ginger hinge base':
            for x in range(int(p['lo'][0] // 20), int((p['hi'][0] - 1) // 20) + 1):
                hinged.add((x, int(p['lo'][2] // 20)))
    standing = occupied(m, top)
    for zz in (z0, zf):
        tile_tops(m, [(x, zz) for x in range(x0, xr + 1) if (x, zz) not in hinged | standing], top, WALL, rng,
                  'wall top tile')
    # the tower behind the far gable, past the rake's verge, and the link that joins it to the house
    tx0 = x0 - 5
    rt = roof['top']
    win_at = rt - 5
    while win_at % 3 != 1:
        win_at += 1
    kb = roof['beam'][0]
    lowest = min(under(zz * 20 + t) or kb * lib2.PLATE for zz in range(tz0, tz0 + 4) for t in (0, 10, 20))
    link_top = int((lowest - 36) // 24) * 3
    tw = tower(m, tx0, tz0, 0, win_at + 16, win_at, rng, link_top=link_top)
    yy = 0
    while yy + 3 <= link_top:
        m.add('3010', CHOC if yy == 0 else WALL, x0 - 1, yy, tz0, 1, note='link')
        yy += 3
    tile_tops(m, [(x0 - 1, z) for z in range(tz0, tz0 + 4)], yy, ICING, rng, 'link top')
    # the ground: smooth snow tiles on the board, a chocolate rim, an iced step at the door, a short candy path,
    # a gumdrop either side of it
    taken = {(x, z) for x in range(x0, xr + 1) for z in range(z0, zf + 1)}
    taken |= {(x, z) for x in range(tx0, tx0 + 4) for z in range(tz0, tz0 + 4)}
    taken |= {(x0 - 1, z) for z in range(tz0, tz0 + 4)}
    for zz in (dz + 1, dz + 2):
        m.add('11477', ICING, xr + 1, 0, zz, 1, note='door step')
        taken.add((xr + 1, zz))
        taken.add((xr + 2, zz))
    # the path: round candies on the snow (each on a white plate, so no pit shows the board round it), wandering
    # a stud to the board's edge
    stones = [('14769', RED, dz - z0 + 1), ('15535p05', WHITE, dz - z0 + 2), ('14769', lib2.LIME, dz - z0 + 1)]
    for i, (part, c, pz) in enumerate(stones):
        px = xr + 3 + 2 * i
        m.add('3022', ICING, px, 0, z0 + pz, note='snow under the path')
        m.add(part, c, px, 1, z0 + pz, note='candy path')
        taken |= {(px + a, z0 + pz + b) for a in (0, 1) for b in (0, 1)}
    # by the door, at most a couple of pieces: a cluster of gumdrops on one side, a little fir on the other, each on
    # snow
    for (gx, gz, c) in ((xr + 3, dz - 3, RED), (xr + 5, dz - 4, lib2.LIME)):
        m.add('3022', ICING, gx, 0, gz, note='snow under a gumdrop')
        m.add('30367b', c, gx, 1, gz, note='gumdrop')
        taken |= {(gx + a, gz + b) for a in (0, 1) for b in (0, 1)}
    m.add('3024', ICING, xr + 5, 0, dz - 2, note='snow under a gumdrop')
    m.add('15470', lib2.BRIGHT_PINK, xr + 5, 1, dz - 2, note='gumdrop')
    taken.add((xr + 5, dz - 2))
    tx, tz = xr + 5, dz + 7
    m.add('3024', ICING, tx, 0, tz, note='snow under the tree')
    m.on_stud('2435', lib2.DARK_GREEN, tx, 1, tz, note='tree')
    taken.add((tx, tz))
    # snow banked against the plinth (critic r1: an empty tray): a row of white cheese slopes at the walls' foot
    # running down and out, broken at the door and where the link stands
    banks = [((x, zf + 1), 0) for x in range(x0, xr + 1)] + [((x, z0 - 1), 2) for x in range(x0, xr + 1)]
    banks += [((xr + 1, z), 1) for z in range(z0, zf + 1) if z not in range(dz, dz + 4)]
    banks += [((x0 - 1, z), 3) for z in range(z0, zf + 1) if z not in range(tz0, tz0 + 4)]
    free = [((bx, bz), rot) for (bx, bz), rot in banks if (bx, bz) not in taken]
    i = 0
    while i < len(free):
        (bx, bz), rot = free[i]
        nxt = free[i + 1] if i + 1 < len(free) else None
        step = (1, 0) if rot in (0, 2) else (0, 1)
        if nxt and nxt[1] == rot and nxt[0] == (bx + step[0], bz + step[1]):
            m.add('85984', ICING, bx, 0, bz, rot, note='snow bank')
            taken |= {(bx, bz), nxt[0]}
            i += 2
        else:
            m.add('54200', ICING, bx, 0, bz, rot, note='snow bank')
            taken.add((bx, bz))
            i += 1
    for (cx, cz, r) in ((x0 - 1, z0 - 1, 2), (xr + 1, z0 - 1, 1), (x0 - 1, zf + 1, 3), (xr + 1, zf + 1, 0)):
        if (cx, cz) not in taken:
            m.add('6141', ICING, cx, 0, cz, note='snow bank corner')
            m.add('25269', ICING, cx, 1, cz, r, note='snow bank corner')
            taken.add((cx, cz))
    rim = {(x, z) for (x, z) in board if x in (bx0, bx1) or z in (bz0, bz1)}
    lib2.fill(m, rim - taken, 0, CHOC, rng, kind='tile', note='board rim')
    lib2.fill(m, board - rim - taken, 0, ICING, rng, kind='tile', note='snow')
    info = {'walls': walls, 'roof': roof, 'gables': gables, 'tower': tw, 'link_top': yy, 'W': W,
            'D': D, 'board': (bx0, bx1, bz0, bz1)}
    return m, info


def gingerbread_house(m: Model, seed: int = 7) -> dict:
    """The build: the house turned gable-on (its door toward the viewer, a long wall and its roof beside it, the
    tower behind), its board's low corner at the origin."""
    h, info = build(seed)
    bx0, bx1, bz0, bz1 = info['board']
    # the board in the house's frame runs bx0..bx1 along x, bz0..bz1 along z; turned, it lies (bz1-bz0+1) along x
    transplant_box(m, h, 3, (bx0, bz0, bx1 + 1, bz1 + 1), y=2)
    return info


def transplant_box(dst: Model, src: Model, rot: int, box: tuple, y: float = 0, at: tuple = (0, 0)):
    """Lay src into dst turned rot quarter turns, the low corner of its footprint box (x0, z0, x1, z1 studs, its
    own frame) at `at` (studs) and its own y = 0 at y plates; the box check only for parts src checked."""
    R = lib2.rot_y(rot)
    x0, z0, x1, z1 = box
    corners = [lib2.apply(R, (cx * lib2.STUD, 0, cz * lib2.STUD)) for cx in (x0, x1) for cz in (z0, z1)]
    lo = (min(c[0] for c in corners), 0.0, min(c[2] for c in corners))
    shift = (at[0] * lib2.STUD - lo[0], y * lib2.PLATE, at[1] * lib2.STUD - lo[2])
    for p in src.parts:
        o, M = lib2.apply(R, p['origin']), lib2.mul(R, p['M'])
        dst.add_at(p['part'], p['colour'], tuple(o[i] + shift[i] for i in range(3)), M, note=p['note'],
                   check=not p['grouped'])
    dst.problems.extend(src.problems)


def main(argv: list[str]) -> int:
    which = argv[1] if len(argv) > 2 else 'module'
    out = Path(argv[-1] if len(argv) > 1 else 'ginger_module.ldr')
    if which == 'build':
        m = Model('Gingerbread house')
        info = gingerbread_house(m)
        m.write_ldr(out, 'Gingerbread house')
        print(f'{out}: {m.count()} parts, pitch {info["roof"]["pitch"]}, roof top {info["roof"]["top"]}, '
              f'tower top {info["tower"]["top"]}, link top {info["link_top"]}, problems {len(m.problems)}')
        for p in m.problems[:20]:
            print('  ', p)
        fl = m.floating()
        print(f'floating by box: {len(fl)}', [m.parts[i]['note'] for i in fl[:8]])
        return 0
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
