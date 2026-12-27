"""gallery: a galleried town house, built the way official modulars and top MOCs build one.

A French Quarter town house is known by its cast-iron galleries running the width of the front on slim posts, tall
openings to the floor with louvred shutters, a stucco face with stone quoins, and a slate hip roof with dormers and
chimneys. The earlier generated builds laid one-texture walls with a window cut in; this module lays each of those
the way sets do (LDraw's Official Model Repository, patterns only):

    galleries   10270 Bookshop's balcony: black ornamented fences (19121) standing on the balcony's floor plates, a
                tile on their studs as the handrail. Here the railing runs unbroken along the deck's front edge with
                one row of tiles on it (fences between posts read as one heavy black box per bay: the lead, m5), the
                posts one row behind it, slender as 10297's columns (a cone foot, slim cylinders 37762 on pins, a
                round-plate neck; stacked round bricks read as barrels, m3); the floor and the roof carried out over
                the street; under the deck's edge and the roof's two inverted curved slopes (24201) hung by their
                studs between post and post, deep at the posts and thin between: an arch
    openings    10197/10243: a 1 x 2 x 3 frame (60593) with its glass seated as the set seats it on a door sill, over
                it a round-topped frame (30044) with its diamond lattice (30046, 10243's offset); behind the glass
                a panel in a lamp-lit colour, so a door reads as a room and not a black hole (the lead, m5)
    shutters    real shutters: 1 x 2 x 2 louvred shutters (3582) hung on shutter-holder bricks (3581) beside each
                door at 1591's offset, three high, folded flat against the wall (grille tiles stood on end read as
                bars or pipes: the lead, m5); closed: the opening filled with 1 x 2 grille bricks (2877), whose slots
                run across like louvres
    walls       courses in a running bond, the ground floor in embossed masonry (98283), the floor above smooth;
                corners in quoins that alternate long and short on both faces, the corner brick owned by the front
                and the side walls course by course so the corner is bonded; plates over each opening in the trim
                colour (a lintel)
    roof        the hip roof sets build of 45-degree slopes studs up: one ring of slopes a brick high per course,
                each a stud in on the last's studs, double convex corners (3045) at the hips, a ridge of double
                slopes (3043) closed at both ends by triple slopes (3048b) at 10030's offset; dormers built into the
                first two rings (a framed window, cheeks, a little hipped roof of two convex corners); chimneys
                rising from the eaves with the rings closed round them on bricks

Frame (lib2's): x studs across, z studs deep (front +z), y plates up. Every pair of parts that sit in each other is
placed by the offsets official sets use (detail.put). `townhouse(m)` lays the whole house on its sidewalk.

    python3 tools/designlib/gallery.py OUT.ldr
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lib2  # noqa: E402
from lib2 import (Model, STUD, PLATE, made_in, run, split, lengths, woven,  # noqa: E402
                  BLACK, WHITE, TAN, REDDISH_BROWN, LBG, DBG, DARK_ORANGE, TRANS_CLEAR, GREEN, DARK_RED, RED)
from detail import put, col, ID, SIDE  # noqa: E402

BRIGHT_LIGHT_ORANGE = 191
BLUE_FALLBACK = 1

BRICK1 = {1: '3005', 2: '3004', 3: '3622', 4: '3010', 6: '3009', 8: '3008', 10: '6111', 12: '6112', 16: '2465'}
PLATE1 = {1: '3024', 2: '3023b', 3: '3623', 4: '3710', 6: '3666', 8: '3460', 10: '4477', 12: '60479'}
PLATE2 = {2: '3022', 3: '3021', 4: '3020', 6: '3795', 8: '3034', 10: '3832', 12: '2445', 16: '4282'}
PLATE4 = {4: '3031', 6: '3032', 8: '3035', 10: '3030', 12: '3029'}
PLATE6 = {6: '3958', 8: '3036', 10: '3033', 12: '3028', 16: '3027'}
TILE2 = {2: '3068b', 3: '26603', 4: '87079'}
MASONRY = {1: '3005', 2: '98283'}
TILE1 = {1: '3070b', 2: '3069b', 3: '63864', 4: '2431', 6: '6636', 8: '4162'}
GRILLE = {1: '3070b', 2: '2412b'}
SLOPE45 = {1: '3040b', 2: '3039', 3: '3038', 4: '3037'}

LATTICE_IN_ROUND = (0, 23, -4)               # 30046 in 30044 (10243: 23)
ON_HOLDER = (0, 0, -13)                      # 3582 on 3581's holder (1591: 25)
# A shutter holder's body is its 1 x 1 x 2 brick: its holder knob in front (6 LDU) must not count in placing it,
# or a holder turned to face -x or -z stands half a stud inside the house with its shutters through the wall.
lib2.BODY['3581'] = (-10, -48, -10, 10, 0, 10)
LEAF_TO_MINUS_X = (0, 0, 1, 0, 1, 0, -1, 0, 0)
LEAF_TO_PLUS_X = (0, 0, -1, 0, 1, 0, 1, 0, 0)
RIDGE_END_MINUS_X = ((-30, 0, 0), (0, 0, 1, 0, 1, 0, -1, 0, 0))    # 3048b at 3043's -x end (10030: 7)
RIDGE_END_PLUS_X = ((30, 0, 0), (0, 0, -1, 0, 1, 0, 1, 0, 0))      # and at its +x end (10030: 6)
FLIP = (1, 0, 0, 0, -1, 0, 0, 0, -1)


class Opening:
    """A hole in a wall run: cells a..b (along the wall) blocked from y0 to y1 plates, and what fills it."""

    def __init__(self, wall: str, a: int, b: int, y0: float, y1: float, kind: str, **kw):
        self.wall, self.a, self.b, self.y0, self.y1, self.kind, self.kw = wall, a, b, y0, y1, kind, kw

    def blocks(self, wall: str, cell: int, y0: float, y1: float) -> bool:
        return wall == self.wall and self.a <= cell <= self.b and y0 < self.y1 and y1 > self.y0


def wall_ring(m: Model, x0: int, z0: int, W: int, D: int, y: float, bands: list, openings: list,
              colour, rng: random.Random, quoin=None, tables=None, lintel=None, lintel_bands=(), walls=None,
              table_walls=('front', 'back', 'left', 'right'), note='wall'):
    """Four walls one stud thick round the footprint x0..x0+W-1, z0..z0+D-1, from y plates up, course by course:
    bands is the list of course heights (3 = bricks, 1 = plates). The corner cells belong to the front and back on
    even courses and to the sides on odd ones, so the corners are bonded. quoin: a colour for the front corners'
    bricks, long and short in turn on each face. tables: per band index, a part table for that course (masonry).
    lintel: the trim colour of plates in lintel_bands (band indexes) over a door and a stud either side. walls:
    which of 'front', 'back', 'left', 'right' to lay (all by default; the front and back alone take the corners
    every course). Returns the y over the last band."""
    walls = walls or ('front', 'back', 'left', 'right')
    zf, xr = z0 + D - 1, x0 + W - 1
    prev = {w: set() for w in ('front', 'back', 'left', 'right')}
    yy = y
    for bi, h in enumerate(bands):
        fronts_own = bi % 2 == 0 or not ({'left', 'right'} & set(walls))
        for w in walls:
            table = ((tables or {}).get(bi) if w in table_walls else None) or (BRICK1 if h == 3 else PLATE1)
            along_x = w in ('front', 'back')
            if along_x:
                lo, hi = (x0, xr) if fronts_own else (x0 + 1, xr - 1)
                fixed = zf if w == 'front' else z0
            else:
                lo, hi = (z0, zf) if not fronts_own else (z0 + 1, zf - 1)
                fixed = x0 if w == 'left' else xr
            cells = [c for c in range(lo, hi + 1)
                     if not any(o.blocks(w, c, yy, yy + h) for o in openings)]
            joints = set()
            for seg in lib2._segments(cells):
                a, b = seg[0], seg[-1]
                # quoins: the corner piece of each course in the quoin colour, laid by the wall that owns the corner
                # that course: two long on a brick course, one on a plate course. On each face a quoin then shows
                # long and short in turn (the owner's two, the other wall's end), and the corner runs white from
                # the ground up (the other wall adding a stud beside the corner made both faces two long every
                # course: one broad white pilaster, and plate courses left orange gaps: critic round 1)
                if quoin is not None and w != 'back':
                    for end in ('lo', 'hi'):
                        if not along_x and end == 'lo':
                            continue             # the sides' quoins only at the front corners
                        at = a if end == 'lo' else b
                        edge = (x0 if along_x else z0) if end == 'lo' else (xr if along_x else zf)
                        owns = (fronts_own if along_x else not fronts_own)
                        if owns and at == edge and b - a >= 1:
                            k = 2 if h == 3 else 1
                        else:
                            continue
                        part = table.get(k) if table.get(k) and made_in(table.get(k), quoin) else BRICK1[k]
                        c0 = at if end == 'lo' else at - k + 1
                        if along_x:
                            m.add(part, quoin, c0, yy, fixed, 0, note=note + ' quoin')
                        else:
                            m.add(part, quoin, fixed, yy, c0, 1, note=note + ' quoin')
                        if end == 'lo':
                            a += k
                        else:
                            b -= k
                if b < a:
                    continue
                n = b - a + 1
                if lintel is not None and bi in lintel_bands:
                    # trim colour over each door (and a stud either side), the wall's colour between
                    spans = []
                    for c in range(a, b + 1):
                        trim = any(o.wall == w and o.a - 1 <= c <= o.b + 1 and o.kind in ('door', 'closed', 'door4')
                                   and abs(o.y1 - yy) < 4.5 for o in openings)
                        if spans and spans[-1][2] == trim:
                            spans[-1][1] = c
                        else:
                            spans.append([c, c, trim])
                    for (sa, sb, trim) in spans:
                        joints |= run(m, table, lintel if trim else colour, sa if along_x else fixed, yy,
                                      fixed if along_x else sa, sb - sa + 1, 'x' if along_x else 'z', rng,
                                      avoid=prev[w], note=note + (' lintel' if trim else ''))
                        joints.add(sb + 1)
                else:
                    joints |= run(m, table, colour, a if along_x else fixed, yy, fixed if along_x else a, n,
                                  'x' if along_x else 'z', rng, avoid=prev[w], note=note)
                joints |= {a, b + 1}
            prev[w] = joints
        yy += h
    return yy


def _place(wall: str, a: int, x0: int, z0: int, W: int, D: int) -> tuple:
    """The low corner (x, z) and turn of a part laid in wall `wall` at its cell a, its face outward."""
    zf, xr = z0 + D - 1, x0 + W - 1
    return {'front': (a, zf, 0), 'back': (a, z0, 2), 'left': (x0, a, 3), 'right': (xr, a, 1)}[wall]


def fill_openings(m: Model, openings: list, x0: int, z0: int, W: int, D: int, rng: random.Random, frame=WHITE,
                  shutter=GREEN, holder=WHITE, sill=DBG, note='opening'):
    """What stands in each opening, in any wall, its face outward:
      'door'    a 1 x 2 x 3 frame with its glass on a sill plate, a round-topped frame with its lattice over it
                (top='round') or a 1 x 2 x 2 transom with glass (top='transom'); interior=colour stands two 1 x 2 x 3
                panels behind it (front wall), a lamp-lit room seen through the glass
      'window'  a 1 x 2 x 2 frame with its glass
      'closed'  louvred shutters: grille bricks the opening's height
      'holder'  a column of shutter-holder bricks, a louvred shutter on each folded flat toward side=-1 or +1."""
    out = []
    for o in openings:
        X, Z, rot = _place(o.wall, o.a, x0, z0, W, D)
        if o.kind == 'door':
            y = o.y0
            if o.kw.get('sill', True):
                m.add('3023b', col('3023b', sill), X, y, Z, rot, note=note + ' threshold')
                y += 1
            f = m.add('60593', col('60593', frame, WHITE), X, y, Z, rot, note=note + ' frame')
            put(m, f, '60602', TRANS_CLEAR, (0, 0, 0), ID, note=note + ' glass')
            out.append(f)
            y += 9
            if o.kw.get('top') == 'round':
                t = m.add('30044', col('30044', frame, WHITE), X, y, Z, rot, note=note + ' fanlight')
                put(m, t, '30046', col('30046', frame, WHITE), LATTICE_IN_ROUND, ID, note=note + ' lattice')
                y += 8
            elif o.kw.get('top') == 'transom':
                t = m.add('60592', col('60592', frame, WHITE), X, y, Z, rot, note=note + ' transom')
                put(m, t, '60601', TRANS_CLEAR, (0, 0, 0), ID, note=note + ' transom glass')
                y += 6
            assert abs(y - o.y1) < 0.01, (o.wall, o.a, o.y0, o.y1, y)
            lit = o.kw.get('interior')
            if lit is not None and o.wall == 'front':
                for k in range(2):
                    m.add('87544', col('87544', lit, TAN), X, o.y0 + 9 * k, Z - 1, 0, note=note + ' room')
        elif o.kind == 'window':
            f = m.add('60592', col('60592', frame, WHITE), X, o.y0, Z, rot, note=note + ' window')
            put(m, f, '60601', TRANS_CLEAR, (0, 0, 0), ID, note=note + ' window glass')
            out.append(f)
        elif o.kind == 'french':
            # a French window: a door-rail sill whose lip stands proud (10185 lays it over its windows), a tall
            # frame with its glass, a transom with its glass (a round top's one stud met the cornice over it)
            m.add('32028', col('32028', frame, WHITE), X, o.y0, Z, rot, note=note + ' sill')
            f = m.add('60593', col('60593', frame, WHITE), X, o.y0 + 1, Z, rot, note=note + ' frame')
            put(m, f, '60602', TRANS_CLEAR, (0, 0, 0), ID, note=note + ' glass')
            t = m.add('60592', col('60592', frame, WHITE), X, o.y0 + 10, Z, rot, note=note + ' transom')
            put(m, t, '60601', TRANS_CLEAR, (0, 0, 0), ID, note=note + ' transom glass')
            out.append(f)
        elif o.kind == 'door4':
            # a back door: a 1 x 4 x 6 frame with its four-pane door at the offset 10185 hangs it
            f = m.add('60596', col('60596', frame, WHITE), X, o.y0, Z, rot, note=note + ' door frame')
            put(m, f, '60623', col('60623', o.kw.get('door', GREEN), GREEN), (-32, 0, 5), ID, note=note + ' door')
            out.append(f)
        elif o.kind == 'casement':
            # a 1 x 4 x 3 frame the opening's width with both latticed panes hung in it turned, not mirrored (3185,
            # 21325)
            f = m.add('60594', col('60594', frame, WHITE), X, o.y0, Z, rot, note=note + ' casement')
            for pos, mat in (((32, 4, 4), (0, 0, 1, 0, 1, 0, -1, 0, 0)), ((-32, 4, 4), (0, 0, -1, 0, 1, 0, 1, 0, 0))):
                put(m, f, '60607', col('60607', frame, WHITE), pos, mat, note=note + ' pane')
            out.append(f)
        elif o.kind == 'sconce':
            # a wall lamp: a headlight brick in the course, a clear-yellow round tile on its recessed stud
            h = m.add('4070', col('4070', frame, WHITE), X, o.y0, Z, rot, note=note + ' lamp bracket')
            put(m, h, '98138', col('98138', 46, WHITE), (0, 10, -14), (1, 0, 0, 0, 0, -1, 0, 1, 0),
                note=note + ' lamp')
        elif o.kind == 'arch':
            # an arch six studs wide whose feet stand on the wall either side of a door frame under it
            m.add('3307', col('3307', frame, WHITE), X, o.y0, Z, rot, note=note + ' arch')
        elif o.kind == 'closed':
            y = o.y0
            while y + 3 <= o.y1 + 0.01:
                m.add('2877', col('2877', shutter), X, y, Z, rot, note=note + ' shutter')
                y += 3
        elif o.kind == 'holder':
            y = o.y0
            side = o.kw.get('side', -1)
            while y + 6 <= o.y1 + 0.01:
                h = m.add('3581', col('3581', holder, WHITE), X, y, Z, rot, note=note + ' shutter holder')
                put(m, h, '3582', col('3582', shutter), ON_HOLDER, LEAF_TO_MINUS_X if side < 0 else LEAF_TO_PLUS_X,
                    note=note + ' shutter')
                y += 6
            out.append(h)
    return out


def slim_post(m: Model, x: int, y: float, z: int, plates: float, colour=BLACK, note='post') -> list[int]:
    """A slender cast-iron post `plates` high on the stud of cell (x, z) at y, as 10297's columns are built: a cone
    as its foot (59900), a round plate with an open stud (85861), a round tile with a pin (20482) whose pin goes up
    into the first of a stack of slim cylinders (37762, each one's bar in the next one's hole), a round plate with
    an open stud on the last bar, round plates to make up the height (the capital). Each part is seated at the offset
    10297 seats it (LDraw: cone 0, plate -8, tile -16, cylinders -48 and -80 turned over, plate -88). At least 10
    plates; a stack of round bricks (3062b) read as stacked barrels (module v3)."""
    n = int((plates - 6) // 4)
    if n < 1:
        raise ValueError(f'a slim post needs 10 plates, not {plates}')
    out = [m.add('59900', colour, x, y, z, note=note + ' foot')]
    base = out[0]
    out.append(put(m, base, '85861', colour, (0, -8, 0), ID, note=note))
    out.append(put(m, base, '20482', colour, (0, -16, 0), ID, note=note))
    for k in range(n):
        out.append(put(m, base, '37762', colour, (0, -48 - 32 * k, 0), FLIP, note=note + ' shaft'))
    out.append(put(m, base, '85861', colour, (0, -56 - 32 * (n - 1), 0), ID, note=note + ' neck'))
    yy = y + 6 + 4 * n
    while yy < y + plates - 0.01:
        # a round brick where three plates are left, else round plates
        tall = y + plates - yy >= 3 - 0.01
        m.add('3062b' if tall else '6141', colour, x, yy, z, note=note + ' capital')
        yy += 3 if tall else 1
    return out


TURNED_TOP = (('3062b', 3), ('6141', 1), ('3062b', 3), ('4589', 3))     # (part, plates) upward: a finial's head


def collar_post(m: Model, xj: float, y: float, zc: float, outward: int, colour=WHITE, top=TURNED_TOP,
                note='finial') -> int:
    """A slim stem that steps half a stud sideways at a collar and goes on as a turned post (showcase13's finial,
    which rises through a gable's bargeboards past the ridge). From a 2 x 2 jumper's middle stud at cell (xj + 0.5,
    zc + 0.5) at y (laid by the caller): a round tile with a pin, a slim cylinder (37762, 7.2 LDU round), 10297's
    neck (85861) on its bar, a 1 x 2 jumper collar half a stud toward outward (-1 or 1 along x) with its inner end on
    the neck's stud, and on the collar's stud the turned head. Why: below the boards' top the stem crosses the line
    between their column and the one before it (nothing stands alone beside them); past their top a post on that
    line holds a column alone against the roof's verge (check_design's seam: 6 plates for a third cylinder), the
    post half a stud out a column with nothing beside it. A bar into a 1 x 2 plate's tube was no connection to the
    audit. Returns the parts laid."""
    t = m.add('20482', colour, xj + 0.5, y, zc + 0.5, note=note, check=False)
    put(m, t, '37762', colour, (0, -32, 0), FLIP, note=note)
    put(m, t, '85861', colour, (0, -40, 0), ID, note=note)
    m.add('15573', colour, xj - 0.5 if outward < 0 else xj + 0.5, y + 6, zc + 0.5, 0, note=note)
    out_x = xj if outward < 0 else xj + 1
    yy = y + 7
    for part, h in top:
        m.add(part, colour, out_x, yy, zc + 0.5, note=note)
        yy += h
    return 4 + len(top)


SLEEPER_TILE = '2431'
RAIL_TILES = {8: '4162', 6: '6636', 4: '2431', 3: '63864', 2: '3069b', 1: '3070b'}
RAIL_PLATES = {8: '3460', 6: '3666', 4: '3710', 3: '3623', 2: '3023', 1: '3024'}


def laid_track(m: Model, x0: int, length: int, z1: int, y: float, rng: random.Random, sleeper=lib2.DARK_BROWN,
               ballast=DBG, rail=LBG, note='') -> None:
    """A line laid on studs as a real one is (showcase13: LEGO's straight track, 53401, read as a studded grey road
    beside a tiled scene), 10 rows from z1, length studs from x0: rows z1 and z1 + 1 ballast (2-wide dark grey
    tiles), z1 + 2 and z1 + 7 the rails (a light grey tile on a dark grey plate: the head a plate over the sleepers
    on its web), between them a sleeper every third stud (a dark brown 1 x 4 tile across) with a 2 x 4 ballast tile
    between, and rows z1 + 8 and z1 + 9 the shoulder toward the viewer, 2 x 2 curved slopes falling across it (a 1 x 2
    cheese slope falls along its length, so a row of them is teeth). No stud shows."""
    run(m, {**TILE2, 6: '69729'}, ballast, x0, y, z1, length, 'x', rng, note=note + 'ballast')
    for k in (z1 + 2, z1 + 7):
        seams = run(m, RAIL_PLATES, ballast, x0, y, k, length, 'x', rng, note=note + 'rail')
        run(m, RAIL_TILES, rail, x0, y + 1, k, length, 'x', rng, avoid=seams, note=note + 'rail')
    i = 0
    while i < length:
        m.add(SLEEPER_TILE, sleeper, x0 + i, y, z1 + 3, 1, note=note + 'sleeper')
        gap = min(2, length - i - 1)
        if gap == 2:
            m.add('87079', ballast, x0 + i + 1, y, z1 + 3, 1, note=note + 'ballast')
        elif gap == 1:
            m.add(SLEEPER_TILE, ballast, x0 + i + 1, y, z1 + 3, 1, note=note + 'ballast')
        i += 3
    for i in range(0, length, 2):
        m.add('15068', ballast, x0 + i, y, z1 + 8, 0, note=note + 'ballast shoulder')


def gallery(m: Model, x0: int, W: int, zf: int, G: int, y_floor: float, h_low: float, h_up: float,
            rng: random.Random, iron=BLACK, floor=REDDISH_BROWN, posts=None, keep=frozenset(), arches=(),
            note='gallery'):
    """The galleries in front of a wall at row zf, G rows deep, W wide from x0 (W a multiple of 4). The deck's
    plates (laid by the caller at y_floor + h_low, two plates) and the roof's (at y_floor + h_low + 2 + h_up) carry
    out over them to row zf + G. The railing runs unbroken along that edge, ornamented fences end to end with one
    row of tiles on their studs; the posts (every 5 studs from x0 unless given) stand a row behind it, from the
    ground to the deck and from the deck to the roof, each on a plate flush with the paving or the planks round it
    (a post's foot on a bare stud sat a plate down in a hole: critic round 1). arches: 'deck' and/or 'roof', a black
    1 x 4 arch hung by its studs between post and post four apart under that edge (both together, and the arches
    under the roof alone, read as a solid black mass round the lace: critic rounds 2 and 3). At each end, from the
    wall to the railing, the same fence returns when the gallery is five deep (four between), else a short newel
    to the rail's height. The floor is planked in tiles but for keep (cells something stands on)."""
    zr = zf + G
    zp = zr - 1
    deck = y_floor + h_low
    up0 = deck + 2
    roof = up0 + h_up
    posts = posts or list(range(x0, x0 + W, 5))
    for px in posts:
        m.add('3024', col('3024', LBG), px, y_floor, zp, note=note + ' post foot plate')
        slim_post(m, px, y_floor + 1, zp, deck - y_floor - 1, iron, note=note + ' post')
        m.add('3024', col('3024', iron), px, up0, zp, note=note + ' post foot plate')
        slim_post(m, px, up0 + 1, zp, roof - up0 - 1, iron, note=note + ' post')
    for x in range(x0, x0 + W, 4):
        m.add('19121', iron, x, up0, zr, note=note + ' railing')
    # one row of tiles along the fences' studs: the top rail, a tile and no more
    run(m, TILE1, iron, x0, up0 + 6, zr, W, 'x', rng, note=note + ' top rail')
    for a, b in zip(posts, posts[1:]):
        if b - a - 1 != 4:
            continue
        for yv in [{'deck': deck, 'roof': roof}[k] for k in arches]:
            m.add('3659', iron, a + 1, yv - 3, zr, 0, note=note + ' arch')
    newels = set()
    for ex in (x0, x0 + W - 1):
        if zr - zf - 1 == 4:
            # the railing's return to the wall: a fence along z on the end row, its tile rail
            m.add('19121', iron, ex, up0, zf + 1, 1, note=note + ' railing return')
            m.add('2431', iron, ex, up0 + 6, zf + 1, 1, note=note + ' top rail')
            newels |= {(ex, z) for z in range(zf + 1, zr)}
            continue
        for z in range(zf + 1, zp):
            m.add('3062b', iron, ex, up0, z, note=note + ' newel')
            m.add('3062b', iron, ex, up0 + 3, z, note=note + ' newel')
            m.add('24246', iron, ex, up0 + 6, z, 1, note=note + ' newel cap')
            newels.add((ex, z))
    held = newels | {(px, zp) for px in posts} | set(keep)
    for z in range(zf + 1, zp + 1):
        xs = [x for x in range(x0, x0 + W) if (x, z) not in held]
        for seg in lib2._segments(xs):
            run(m, TILE1, floor, seg[0], up0, z, len(seg), 'x', rng, note=note + ' floor')
    return {'deck': deck, 'up0': up0, 'roof': roof, 'posts': posts, 'zp': zp, 'zr': zr}


def _slope_run(m: Model, cells: list, fixed: int, y: float, along: str, rot: int, colour, rng: random.Random,
               note: str):
    """45-degree slopes over the cells (positions along x or z) of one side of a roof ring."""
    for seg in lib2._segments(sorted(cells)):
        at = seg[0]
        for k in split(len(seg), lengths(SLOPE45, colour), rng):
            if along == 'x':
                m.add(SLOPE45[k], colour, at, y, fixed, rot, note=note)
            else:
                m.add(SLOPE45[k], colour, fixed, y, at, rot, note=note)
            at += k


def hip_roof(m: Model, x0: int, z0: int, W: int, D: int, y: float, rng: random.Random, colour=DBG, hips=DBG,
             skip=None, note='roof') -> dict:
    """A hip roof over x0..x0+W-1, z0..z0+D-1 on the studs at y (D even): a ring of 45-degree slopes per course,
    each a stud in and a brick up on the last ring's studs, double convex corners at the hips, and on the last a
    ridge of double slopes closed by triple slopes at both ends. skip: {ring: {'front'|'back'|'left'|'right':
    cells}} the ring leaves to a dormer or a chimney (which lays what stands there). Returns the ridge's top."""
    skip = skip or {}
    k = 0
    while True:
        X0, X1, Z0, Z1 = x0 + k, x0 + W - 1 - k, z0 + k, z0 + D - 1 - k
        yk = y + 3 * k
        depth = Z1 - Z0 + 1
        if depth <= 2:
            break
        sk = skip.get(k, {})
        for (cx, cz, rot) in ((X0, Z1 - 1, 3), (X1 - 1, Z1 - 1, 0), (X1 - 1, Z0, 1), (X0, Z0, 2)):
            m.add('3045', col('3045', hips, colour), cx, yk, cz, rot, note=note + ' hip')
        xs = range(X0 + 2, X1 - 1)
        zs = range(Z0 + 2, Z1 - 1)
        _slope_run(m, [x for x in xs if x not in sk.get('front', ())], Z1 - 1, yk, 'x', 0, colour, rng, note)
        _slope_run(m, [x for x in xs if x not in sk.get('back', ())], Z0, yk, 'x', 2, colour, rng, note)
        _slope_run(m, [z for z in zs if z not in sk.get('left', ())], X0, yk, 'z', 3, colour, rng, note)
        _slope_run(m, [z for z in zs if z not in sk.get('right', ())], X1 - 1, yk, 'z', 1, colour, rng, note)
        k += 1
    # the ridge: double slopes along x, a triple slope at each end where the hips meet
    X0, X1, Z0 = x0 + k, x0 + W - 1 - k, z0 + k
    yk = y + 3 * k
    ridge = []
    x = X0 + 1
    while x <= X1 - 1:
        if X1 - x >= 2:
            ridge.append(m.add('3043', colour, x, yk, Z0, 0, note=note + ' ridge'))
            x += 2
        else:
            ridge.append(m.add('3044b', colour, x, yk, Z0, 0, note=note + ' ridge'))
            x += 1
    put(m, ridge[0], '3048b', colour, *RIDGE_END_MINUS_X, note=note + ' ridge end')
    put(m, ridge[-1], '3048b', colour, *RIDGE_END_PLUS_X, note=note + ' ridge end')
    return {'top': yk + 3}


def dormer(m: Model, xd: int, zf: int, y: float, inner: int, rng: random.Random, roof=DBG, frame=WHITE,
           cheek=DBG, note='dormer'):
    """A dormer four studs wide from xd on a hip roof's front (the roof's front row zf, its first ring on the
    studs at y): the doors' own window, a round-topped frame with its diamond lattice, between two white cheeks
    eight plates high (a 1 x 2 x 2 frame with a wall behind read as a letterbox: critic round 1), a lit brick behind
    it on the first ring's row, the second ring's front carried on a 2 x 3 brick over the window and the cheek on
    the `inner` side (+1: toward +x), two plates over that, and a little hip of two double convex corners with a
    white cone finial on a jumper over their peaks. Returns the cells each ring leaves to it: {0: .., 1: ..}."""
    for cx in (xd, xd + 3):
        m.add('3005', col('3005', cheek), cx, y, zf, note=note + ' cheek')
        m.add('3005', col('3005', cheek), cx, y + 3, zf, note=note + ' cheek')
        m.add('3024', col('3024', cheek), cx, y + 6, zf, note=note + ' cheek')
        m.add('3024', col('3024', cheek), cx, y + 7, zf, note=note + ' cheek')
    f = m.add('30044', col('30044', frame, WHITE), xd + 1, y, zf, 0, note=note + ' window')
    put(m, f, '30046', col('30046', frame, WHITE), LATTICE_IN_ROUND, ID, note=note + ' lattice')
    m.add('3010', col('3010', TAN), xd, y, zf - 1, 0, note=note + ' back (lit, seen through the window)')
    s0 = xd + 1 if inner > 0 else xd
    m.add('3002', col('3002', roof), s0, y + 3, zf - 2, 0, note=note + ' carries the second ring')
    m.add('3023b', col('3023b', roof), xd + 1, y + 6, zf - 1, 0, note=note + ' roof seat')
    m.add('3023b', col('3023b', roof), xd + 1, y + 7, zf - 1, 0, note=note + ' roof seat')
    m.add('3023b', col('3023b', roof), xd + 1, y + 8, zf - 1, 0, note=note + ' roof seat')
    # a plate across the front over the round top's one stud (as 10243 caps one, partvocab's dressed window)
    m.add('3710', col('3710', frame, WHITE), xd, y + 8, zf, 0, note=note + ' head')
    # a gable over it, its ridge running back into the roof: two 45-degree slopes falling to the sides, a tile on
    # their studs a double slope as the ridge (a little hip of two convex corners read as a mailbox: critic round 3)
    m.add('3039', roof, xd, y + 9, zf - 1, 3, note=note + ' roof')
    m.add('3039', roof, xd + 2, y + 9, zf - 1, 1, note=note + ' roof')
    m.add('3043', roof, xd + 1, y + 12, zf - 1, 1, note=note + ' roof ridge')
    return {0: set(range(xd, xd + 4)), 1: set(range(s0, s0 + 3))}


def chimney(m: Model, x: int, z: int, y: float, top: float, rng: random.Random, colour=DARK_ORANGE, cap=WHITE,
            pot=REDDISH_BROWN, style: str = 'pairs', note='chimney') -> None:
    """A 2 x 2 chimney stack on the studs at (x, z), y up to top, bonded course by course: 'pairs' lays two
    1 x 2 bricks turned each course, 'corner' a 2 x 2 brick and two 1 x 2s in turn; both under a capping plate
    with two round pots."""
    yy = y
    k = 0
    while yy + 3 <= top:
        if style == 'pairs':
            if k % 2 == 0:
                m.add('3004', col('3004', colour), x, yy, z, 0, note=note)
                m.add('3004', col('3004', colour), x, yy, z + 1, 0, note=note)
            else:
                m.add('3004', col('3004', colour), x, yy, z, 1, note=note)
                m.add('3004', col('3004', colour), x + 1, yy, z, 1, note=note)
        else:
            if k % 2 == 0:
                m.add('3003', col('3003', colour), x, yy, z, note=note)
            else:
                m.add('3004', col('3004', colour), x, yy, z, 1, note=note)
                m.add('3004', col('3004', colour), x + 1, yy, z, 1, note=note)
        yy += 3
        k += 1
    # both stacks capped alike, plainly: a plate and a tile (a grey round grille drum on one and a single pot on the
    # other read as two unmatched chimneys: critic round 1; twin pots on top as English Georgian: critic round 3)
    m.add('3022', col('3022', cap), x, yy, z, note=note + ' cap')
    m.add('3068b', col('3068b', cap), x, yy + 1, z, note=note + ' cap')


def big_slab(m: Model, x0: int, z0: int, W: int, D: int, y: float, colour, rng: random.Random, note='slab'):
    """Two plates over x0..x0+W-1, z0..z0+D-1 (W even) at y and y + 1: below, bands across the width of the
    biggest plates sets use (6 x 16 down to 4 x 4), each band's joints off the last's; above, 2-wide plates
    running along z whose joints keep off the bands' lines, so every plate crosses others and the slab is one
    piece (sets lay their floors so: a few big plates, a layer tying them)."""
    z, left, prev, lines = z0, D, set(), set()
    while left > 0:
        dep = 6 if left >= 6 and left != 7 else (4 if left >= 4 else (2 if left >= 2 else 1))
        table = {6: PLATE6, 4: PLATE4, 2: PLATE2, 1: PLATE1}[dep]
        pieces = split(W, lengths(table, colour), rng, avoid={j - x0 for j in prev})
        at = x0
        for k in pieces:
            m.add(table[k], colour, at, y, z, 0, note=note)
            at += k
        prev = lib2.joints_of(pieces, x0)
        z += dep
        left -= dep
        lines.add(z)
    for x in range(x0, x0 + W, 2):
        run(m, PLATE2 if x + 1 < x0 + W else PLATE1, colour, x, y + 1, z0, D, 'z', rng, avoid=lines, note=note)


def paving(m: Model, cells: set, y: float, colour, rng: random.Random, note='paving'):
    """Tiles over cells at y: 2 x 4, 2 x 3 and 2 x 2 flagstones over row pairs, 1-wide tiles where one is left.
    colour: a number or a chooser (lib2.mix), drawn tile by tile."""
    left = set(cells)
    zs = sorted({z for _, z in cells})
    c0 = colour(random.Random(0)) if callable(colour) else colour
    for z in range(zs[0], zs[-1] + 1, 2):
        xs = sorted(x for (x, zz) in left if zz == z and (x, z + 1) in left)
        for seg in lib2._segments(xs):
            at = seg[0]
            for k in split(len(seg), lengths(TILE2, c0), rng):
                if k in TILE2:
                    c = colour(rng) if callable(colour) else colour
                    m.add(TILE2[k], c if made_in(TILE2[k], c) else c0, at, y, z, 0, note=note)
                    left -= {(at + i, z + dz) for i in range(k) for dz in (0, 1)}
                at += k
    for z in zs:
        for seg in lib2._segments(sorted(x for (x, zz) in left if zz == z)):
            run(m, TILE1, colour, seg[0], y, z, len(seg), 'x', rng, note=note)


def eave_cornice(m: Model, x0: int, z0: int, W: int, D: int, y: float, colour=WHITE, front=False, note='cornice'):
    """Under the roof plates' overhang along the sides and the back (and the front if front; a stud past the
    walls), a course of inverted 45-degree slopes on the walls' last course, their lips under the eave, double
    convex inverted corners at the back (and the front): the eave's cornice, where a bare plate edge read as a
    lid."""
    zf, xr = z0 + D - 1, x0 + W - 1
    for z in range(z0 + 1, zf):
        m.add('3665b', colour, x0 - 1, y, z, 3, note=note)
        m.add('3665b', colour, xr, y, z, 1, note=note)
    for x in range(x0 + 1, xr):
        m.add('3665b', colour, x, y, z0 - 1, 2, note=note)
        if front:
            m.add('3665b', colour, x, y, zf, 0, note=note)
    m.add('3676', colour, x0 - 1, y, z0 - 1, 2, note=note + ' corner')
    m.add('3676', colour, xr, y, z0 - 1, 1, note=note + ' corner')
    if front:
        m.add('3676', colour, x0 - 1, y, zf, 3, note=note + ' corner')
        m.add('3676', colour, xr, y, zf, 0, note=note + ' corner')


def parlour(m: Model, x0: int, z0: int, W: int, y: float, rng: random.Random, lit=BRIGHT_LIGHT_ORANGE,
            note='parlour'):
    """The ground-floor room seen through the front doors: a lamp-lit back wall, a fireplace on the left wall
    (under the chimney) with its fire and a round rug before it, an upright piano with its keys and music board,
    a round table with a cup, a sideboard with a door, a vase of flowers, a decanter and a goblet."""
    xr = x0 + W - 1
    # the wall stops short of the back door (a hall behind it: the door's leaf stands into the room)
    _back_wall(m, x0, z0, W, y, lit, rng, note, gap=range(x0 + 6, x0 + 10), clock=(xr - 2, 4))
    for z in (z0 + 2, z0 + 5):
        m.add('3005', DBG, x0 + 1, y, z, note=note + ' fireplace')
        m.add('3005', DBG, x0 + 1, y + 3, z, note=note + ' fireplace')
    m.add('3659', BLACK, x0 + 1, y + 6, z0 + 2, 1, note=note + ' fireplace arch')
    m.add('2431', WHITE, x0 + 1, y + 9, z0 + 2, 1, note=note + ' mantel')
    for z in (z0 + 3, z0 + 4):
        m.add('6141', col('6141', 182, 46), x0 + 1, y, z, note=note + ' fire')
    _round_rug(m, x0 + 2, z0 + 2, y, DARK_RED, note)
    for k in range(2):
        m.add('3001', BLACK, xr - 4, y + 3 * k, z0 + 2, 0, note=note + ' piano')
    m.add('3020', BLACK, xr - 4, y + 6, z0 + 2, 0, note=note + ' piano top')
    m.add('4865b', BLACK, xr - 3, y + 7, z0 + 2, 0, note=note + ' piano music board')
    m.add('3070b', BLACK, xr - 4, y + 7, z0 + 2, note=note + ' piano top')
    m.add('3070b', BLACK, xr - 1, y + 7, z0 + 2, note=note + ' piano top')
    m.add('3069b', BLACK, xr - 4, y + 7, z0 + 3, 0, note=note + ' piano top')
    m.add('3069b', BLACK, xr - 2, y + 7, z0 + 3, 0, note=note + ' piano top')
    m.add('3010', BLACK, xr - 4, y, z0 + 4, 0, note=note + ' piano keyboard')
    m.add('2431px0', WHITE, xr - 4, y + 3, z0 + 4, 0, note=note + ' piano keys')
    m.add('3941', REDDISH_BROWN, x0 + 7, y, z0 + 4, note=note + ' table')
    m.add('4032a', REDDISH_BROWN, x0 + 7, y + 3, z0 + 4, note=note + ' table top')
    m.on_stud('3899', WHITE, x0 + 7, y + 4, z0 + 4, 180, note=note + ' cup')
    # a container box takes one stud in its middle: it stands on a 2 x 2 jumper (partvocab's audit)
    m.add('87580', WHITE, x0 + 9, y, z0 + 2, note=note + ' sideboard foot')
    sb = m.add('4345b', WHITE, x0 + 9, y + 1, z0 + 2, 0, note=note + ' sideboard')
    put(m, sb, '4346', col('4346', DARK_ORANGE, WHITE), (0, 0, 0), ID, note=note + ' sideboard door')
    m.add('3062b', col('3062b', 272, BLACK), x0 + 9, y + 7, z0 + 2, note=note + ' vase')
    m.on_stud('24866', col('24866', 5, RED), x0 + 9, y + 10, z0 + 2, 0, note=note + ' flowers')
    m.on_stud('95228', TRANS_CLEAR, x0 + 10, y + 7, z0 + 2, 0, note=note + ' decanter')
    m.on_stud('2343', col('2343', 297, TRANS_CLEAR), x0 + 10, y + 7, z0 + 3, 0, note=note + ' goblet')


def _back_wall(m: Model, x0: int, z0: int, W: int, y: float, lit, rng: random.Random, note: str, gap=(),
               clock=None):
    """A room's back wall a row in from the house's back, eighteen plates high, in a lamp-lit colour: what a door
    shows behind its glass (an empty dark room read as a black hole in the first draft's doors). gap: cells left
    open (a doorway); clock=(x, course): a brick with a side stud there carrying a round clock face."""
    table = {12: '6112', 2: '3004', 1: '3005', 3: '3622', 4: '3010', 6: '3009'}
    prev = set()
    for k in range(6):
        joints = set()
        skip = set(gap) | ({clock[0]} if clock and clock[1] == k else set())
        for seg in lib2._segments([x for x in range(x0 + 1, x0 + W - 1) if x not in skip]):
            joints |= run(m, table, lit, seg[0], y + 3 * k, z0 + 1, len(seg), 'x', rng, avoid=prev,
                          note=note + ' wall')
        if clock and clock[1] == k:
            b = m.add('87087', col('87087', lit, WHITE), clock[0], y + 3 * k, z0 + 1, 0, note=note + ' clock bracket')
            put(m, b, '14769p0a', WHITE, (0, 10, -18), SIDE, note=note + ' clock')
            joints |= {clock[0], clock[0] + 1}
        prev = joints


def _round_rug(m: Model, x: int, z: int, y: float, colour, note: str):
    """A round rug four studs across: four 2 x 2 corner-round tiles, each turned to its quarter."""
    for (dx, dz, rot) in ((0, 0, 2), (2, 0, 1), (2, 2, 0), (0, 2, 3)):
        m.add('27925', colour, x + dx, y, z + dz, rot, note=note + ' rug')


def bedroom(m: Model, x0: int, z0: int, W: int, y: float, rng: random.Random, lit=TAN, note='bedroom'):
    """The upper room seen through the gallery doors: a lamp-lit back wall, a bed with its headboard, pillow and
    quilt, a washstand with its basin, a round rug, a chair, a wardrobe with its doors."""
    xr = x0 + W - 1
    _back_wall(m, x0, z0, W, y, lit, rng, note)
    m.add('3001', REDDISH_BROWN, x0 + 2, y, z0 + 2, 1, note=note + ' bed')
    m.add('4865b', REDDISH_BROWN, x0 + 2, y + 3, z0 + 2, 0, note=note + ' headboard')
    m.add('3069b', WHITE, x0 + 2, y + 3, z0 + 3, 0, note=note + ' pillow')
    m.add('3068b', col('3068b', 322, BLUE_FALLBACK), x0 + 2, y + 3, z0 + 4, note=note + ' quilt')
    m.add('3003', WHITE, x0 + 9, y, z0 + 2, note=note + ' washstand')
    j = m.add('87580', WHITE, x0 + 9, y + 3, z0 + 2, note=note + ' basin seat')
    put(m, j, '4740', col('4740', WHITE), (0, -8, 0), ID, note=note + ' basin')
    _round_rug(m, x0 + 5, z0 + 3, y, col('27925', 320, DARK_RED), note)
    m.add('4079', DARK_RED, x0 + 10, y, z0 + 4, 3, note=note + ' chair')
    m.add('87580', WHITE, xr - 2, y, z0 + 2, note=note + ' wardrobe foot')
    w = m.add('4345b', WHITE, xr - 2, y + 1, z0 + 2, 0, note=note + ' wardrobe')
    put(m, w, '4346', col('4346', DARK_ORANGE, WHITE), (0, 0, 0), ID, note=note + ' wardrobe door')
    w2 = m.add('4345b', WHITE, xr - 2, y + 7, z0 + 2, 0, note=note + ' wardrobe')
    put(m, w2, '4346', col('4346', DARK_ORANGE, WHITE), (0, 0, 0), ID, note=note + ' wardrobe door')


def attic_spine(m: Model, x: int, z: int, y: float, note='attic'):
    """Inside the hip roof, under the ridge, a spine nine plates high on the roof plates carrying the last ring's
    studs, built as sets build hidden structure: 1 x 8 Technic bricks in two rows joined by pins in their holes
    (at 10261's offset), a 2 x 8 plate with holes, Technic bricks of 4, 6 and 2, plates with holes, a plate."""
    m.add('3702', BLACK, x, y, z, note=note)
    b = m.add('3702', BLACK, x, y, z + 1, note=note)
    for dx in (-40, 40):
        put(m, b, '2780', BLACK, (dx, 10, 10), (0, 0, -1, 0, 1, 0, 1, 0, 0), note=note + ' pin')
    m.add('3738', DBG, x, y + 3, z, 0, note=note)
    m.add('3701', DBG, x, y + 4, z, note=note)
    m.add('3701', DBG, x + 4, y + 4, z, note=note)
    m.add('32000', DBG, x, y + 4, z + 1, note=note)
    m.add('3894', DBG, x + 2, y + 4, z + 1, note=note)
    m.add('3709b', DBG, x, y + 7, z, 0, note=note)
    m.add('3709b', DBG, x + 4, y + 7, z, 0, note=note)
    m.add('3034', DBG, x, y + 8, z, 0, note=note)


def sidewalk(m: Model, x0: int, z0: int, W: int, D: int, rng: random.Random, keep: set, y: float = -2,
             stone=LBG, kerb=DBG, base=DBG, note='sidewalk'):
    """Two woven plates under x0..x0+W-1, z0..z0+D-1 (top at y + 2), flagstone tiles in one grey over every cell
    not in keep (cells something stands on), the front row a darker kerb."""
    cells = {(x, z) for x in range(x0, x0 + W) for z in range(z0, z0 + D)}
    woven(m, cells, y, base, rng, note=note + ' base')
    top = y + 2
    zk = z0 + D - 1
    for z in range(z0, z0 + D):
        xs = [x for x in range(x0, x0 + W) if (x, z) not in keep]
        for seg in lib2._segments(xs):
            run(m, TILE1 if z == zk else {1: '3070b', 2: '3069b', 3: '63864', 4: '2431'},
                kerb if z == zk else stone, seg[0], top, z, len(seg), 'x', rng, note=note)
    return top




def townhouse(m: Model, seed: int = 11) -> dict:
    """A two-storey French Quarter town house sixteen studs wide on its strip of sidewalk: a brick ground floor of
    three tall arched French doors between brick piers under a white lintel band, a terracotta stucco floor above
    of the same doors, green louvred shutters folded open beside the outer two, the middle one closed; two
    galleries in front, white quoins; a slate hip roof on a white eave and cornice, two dormers with the doors'
    lattice windows and a chimney at each side; French windows on the sides and the back, a back door; a parlour
    and a bedroom behind the doors; two neighbours meeting on the sidewalk."""
    rng = random.Random(seed)
    x0, z0 = 1, 1
    W, D, G = 16, 8, 5
    zf, xr = z0 + D - 1, x0 + W - 1
    y0, H1, H2 = 0, 24, 24
    deck = y0 + H1
    u0 = deck + 2
    roof_y = u0 + H2
    top = roof_y + 2
    BRICK = REDDISH_BROWN
    ops = []
    # the ground floor: the upper floor's arched French doors over each other, brick piers between them behind
    # the posts (shutters on every pier made the front all green: critic round 1; four-pane doors filling the bays
    # read as back doors and hid the brick: critic round 2)
    for a in (3, 7, 11):
        ops.append(Opening('front', x0 + a, x0 + a + 1, y0, y0 + 18, 'door', top='round', sill=True))
    # upstairs: the outer doors open between shutters folded outward, the middle one shut behind louvres, stucco
    # between them
    for a in (3, 11):
        ops.append(Opening('front', x0 + a, x0 + a + 1, u0, u0 + 18, 'door', top='round', sill=True))
    ops.append(Opening('front', x0 + 7, x0 + 8, u0 + 1, u0 + 19, 'closed'))
    for (h, side) in ((2, -1), (13, 1)):
        ops.append(Opening('front', x0 + h, x0 + h, u0 + 1, u0 + 19, 'holder', side=side))
    for wall in ('left', 'right'):
        ops.append(Opening(wall, z0 + 3, z0 + 4, y0 + 3, y0 + 19, 'french'))
        ops.append(Opening(wall, z0 + 3, z0 + 4, u0, u0 + 16, 'french'))
        # shutters beside the upper French window, folded toward the back and the front (a holder's own -x is
        # the house's -z on the left wall and +z on the right)
        lo_side, hi_side = (-1, 1) if wall == 'left' else (1, -1)
        ops.append(Opening(wall, z0 + 2, z0 + 2, u0, u0 + 18, 'holder', side=lo_side))
        ops.append(Opening(wall, z0 + 5, z0 + 5, u0, u0 + 18, 'holder', side=hi_side))
    # the back: a green door under the white lintel band (an arch over it left a dark hole and bare studs: critic
    # round 2), latticed casements, three French windows alike upstairs
    ops.append(Opening('back', x0 + 6, x0 + 9, y0, y0 + 18, 'door4', door=GREEN))
    for a in (1, 11):
        ops.append(Opening('back', x0 + a, x0 + a + 3, y0 + 6, y0 + 15, 'casement'))
    for a in (2, 7, 12):
        ops.append(Opening('back', x0 + a, x0 + a + 1, u0, u0 + 16, 'french'))

    # posts on the kerb line, the gallery over the whole banquette, five deep (three deep read as a balcony on
    # stilts with the posts mid-pavement: critic round 3); the corner posts a stud in, so the railing can return
    # to the wall on the end rows
    posts = [x0 + 1, x0 + 5, x0 + 10, x0 + 14]
    zp, zr = zf + G - 1, zf + G
    # two neighbours meeting under the gallery before the middle door, turned to each other, framed by two posts
    # (one stood half behind a post in the hero: critic round 4); a third up on the gallery above them
    walker = (x0 + 6, zf + 3)                     # facing +x, its two studs along z, out by the post: in view
    stroller = (x0 + 9, zf + 2)                   # facing -x
    resident = (x0 + 7, zf + 3)                   # on the gallery, facing the street
    figure_cells = {walker, (walker[0], walker[1] + 1), stroller, (stroller[0], stroller[1] + 1)}

    # the ground: two plates (big plates under a tying layer), flagstones in one grey with a darker one here and
    # there, a straight kerb of tiles under the gallery's edge (a row of cheese slopes read as a pie crust, the
    # fleur-de-lis tile as a doormat: critic round 3)
    bx0, bz0, bW, bD = x0 - 1, z0 - 1, W + 2, D + G + 1
    big_slab(m, bx0, bz0, bW, bD, -2, DBG, rng, note='sidewalk base')
    keep = {(x, z) for x in range(x0, xr + 1) for z in range(z0, zf + 1)}
    keep |= {(px, zp) for px in posts} | figure_cells
    zk = bz0 + bD - 1
    paving(m, {(x, z) for x in range(bx0, bx0 + bW) for z in range(bz0, zk) if (x, z) not in keep}, y0,
           lib2.mix((LBG, 7), (DBG, 1)), rng, note='sidewalk')
    run(m, TILE1, DBG, bx0, y0, zk, bW, 'x', rng, note='kerb')

    # walls: brick below in masonry on the front and sides, stucco above, white quoins and a white lintel band.
    # Brick courses from the ground with plates only at the lintel and under the floor (a plate course every few
    # bricks read as clapboard: critic round 2)
    bands1 = [3, 3, 3, 3, 3, 3, 1, 1, 3, 1]
    tables1 = {i: MASONRY for i in (0, 1, 2, 3, 4, 5, 8)}
    wall_ring(m, x0, z0, W, D, y0, bands1, ops, BRICK, rng, quoin=WHITE, tables=tables1, lintel=WHITE,
              lintel_bands=(6, 7), table_walls=('front', 'left', 'right'), note='ground wall')
    # the floor's plates white: a string course round the house and the gallery's edge
    big_slab(m, x0, z0, W, D + G, deck, WHITE, rng, note='floor')
    bands2 = [1, 3, 3, 3, 3, 3, 1, 1]
    wall_ring(m, x0, z0, W, D, u0, bands2, ops, DARK_ORANGE, rng, quoin=WHITE, note='upper wall')
    # the front's three plates over its doors (the lintels), a brick course on the sides and back, then the eave's
    # cornice all round, the front's too
    wall_ring(m, x0, z0, W, D, u0 + 18, [1, 1, 1], ops, DARK_ORANGE, rng, quoin=WHITE, lintel=WHITE,
              lintel_bands=(0, 1), walls=('front',), note='upper wall')
    wall_ring(m, x0, z0, W, D, u0 + 18, [3], ops, DARK_ORANGE, rng, walls=('left', 'right', 'back'),
              note='upper wall')
    eave_cornice(m, x0, z0, W, D, u0 + 21, front=True)
    big_slab(m, x0 - 1, z0 - 1, W + 2, D + 2, roof_y, WHITE, rng, note='roof plates')
    # the gallery's roof a brick below the eave, on the posts at the door heads: white plates with dark tiles on
    # them, a stud clear of the wall under the cornice's lip, so the white cornice runs the width above the gallery
    # (level with the eave and as thick, the gallery roof joined the side eaves in one hat brim round the house
    # and hid the front's cornice: critic rounds 3 and 4)
    big_slab(m, x0 - 1, zf + 2, W + 2, G - 1, u0 + 18, WHITE, rng, note='gallery roof plates')
    fill_openings(m, ops, x0, z0, W, D, rng, holder=GREEN)
    parlour(m, x0, z0, W, y0, rng)
    bedroom(m, x0, z0, W, u0, rng)
    # a drawn curtain inside the glazed doors, white behind the glass on the side the street sees (two flower pots
    # on the gallery read as stray parts: critic round 2)
    for (fy, xs) in ((y0, (4, 8, 12)), (u0, (4, 12))):
        for a in xs:
            m.add('2453b', WHITE, x0 + a, fy, zf - 1, note='curtain')
            m.add('3005', WHITE, x0 + a, fy + 15, zf - 1, note='curtain')
    g = gallery(m, x0, W, zf, G, y0, H1, 18, rng, posts=posts, keep={resident, (resident[0] + 1, resident[1])})
    # the gallery's roof: flat tiles laid close (a field of grille tiles read as a comb: critic round 1)
    paving(m, {(x, z) for x in range(x0 - 1, xr + 2) for z in range(zf + 2, zr + 1)}, u0 + 20, DBG, rng,
           note='gallery roof')

    # the roof on the eave: two dormers over the outer doors, a chimney at each side, the rings closed round them
    skip = {0: {'front': set(), 'left': {z0 + 3, z0 + 4}, 'right': {z0 + 3, z0 + 4}},
            1: {'front': set(), 'left': {z0 + 3, z0 + 4}, 'right': {z0 + 3, z0 + 4}}}
    for xd, inner in ((x0 + 2, 1), (x0 + 10, -1)):
        cells = dormer(m, xd, zf + 1, top, inner, rng)
        skip[0]['front'] |= cells[0]
        skip[1]['front'] |= cells[1]
    for cx, sx in ((x0 - 1, x0 + 1), (xr, xr - 1)):
        # four bricks over the eave under a plain white cap (eight stood taller than the roof: critic round 1;
        # still two bricks too tall with pots on top: critic round 3)
        chimney(m, cx, z0 + 3, top, top + 12, rng)
        m.add('3004', DBG, sx, top + 3, z0 + 3, 1, note='roof, beside the chimney')
    r = hip_roof(m, x0 - 1, z0 - 1, W + 2, D + 2, top, rng, skip=skip)
    attic_spine(m, x0 + 4, z0 + 3, top)

    # each figure on a 1 x 2 plate flush with the tiles round it
    m.add('3023b', LBG, walker[0], y0, walker[1], 1, note='passer-by pavement')
    lib2.minifig(m, walker[0], y0 + 1, walker[1], 1, torso=DARK_RED, legs=BLACK, hair=REDDISH_BROWN,
                 note='passer-by')
    m.add('3023b', LBG, stroller[0], y0, stroller[1], 1, note='stroller pavement')
    lib2.minifig(m, stroller[0], y0 + 1, stroller[1], 3, torso=TAN, legs=REDDISH_BROWN, hair=BLACK,
                 note='stroller')
    m.add('3023b', REDDISH_BROWN, resident[0], g['up0'], resident[1], 0, note='resident floor')
    lib2.minifig(m, resident[0], g['up0'] + 1, resident[1], 0, torso=WHITE, legs=DARK_RED, hair=BLACK,
                 note='resident')
    return {'W': W, 'gallery': g, 'top': r['top']}


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else 'townhouse.ldr')
    m = Model('townhouse')
    info = townhouse(m)
    for p in m.problems:
        print('PROBLEM', p)
    fl = m.floating()
    print(f'{m.count()} parts, {len(m.problems)} problems, {len(fl)} floating by box, top {info["top"]}')
    for i in fl[:20]:
        p = m.parts[i]
        print('  floating', p['part'], p['note'], p['lo'])
    m.write_ldr(out, 'Galleried town house')
    print(out)


if __name__ == '__main__':
    main()
