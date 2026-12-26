"""gallery: a galleried town house front, built the way official modulars and top MOCs build one.

A French Quarter town house is known by three things: cast-iron galleries running the width of the front on slim
posts, tall openings to the floor with louvred shutters, and a stucco face with stone quoins under a parapet. The
earlier generated builds laid one-texture walls with a window cut in; this module lays each of those the way sets
do (LDraw's Official Model Repository, patterns only):

    galleries   10270 Bookshop's balcony: black ornamented fences (19121) between black round-brick posts (3062b)
                standing on the balcony's floor plates, a tile handrail on the fences; here two tiers of it, the
                floor and the roof carried out over the street on the posts, and between each pair of posts under
                the floor and under the roof two inverted curved slopes (24201) hung by their studs, deep at the
                posts and thin in the middle: an arch (a 1 x 4 x 2 arch, 6182, read as a heavy black block; the
                railing's fence hung there too made three rows of black panels a cage that hid the front)
    openings    10197/10243: a 1 x 2 x 3 frame (60593) with its glass seated as the set seats it, under it a door
                sill, over it a round-topped 1 x 2 x 2 2/3 frame (30044) with its diamond lattice (30046, 10243's
                offset) on the ground floor, a 1 x 2 x 2 frame (60592) as the transom upstairs
    shutters    open: each leaf a column of 32952s in the wall beside the opening, 1 x 2 grille tiles (2412b) stood
                on end on its side studs, so the leaf stands proud of the stucco with its slats; closed: the opening
                filled with 1 x 2 grille bricks (2877), whose slots run across like louvres
    walls       courses in a running bond, the ground floor in embossed masonry (98283), the floor above smooth;
                corners in quoins that alternate long and short on both faces, the corner brick owned by the front
                and the side walls course by course so the corner is bonded; plates over each opening in the trim
                colour (a lintel)
    parapet     over the roof's plates: a frieze of brackets (99780) carrying grille and round tiles studs-out (10242,
                21309), a course, a coping of tiles

Frame (lib2's): x studs across, z studs deep (front +z), y plates up. Every pair of parts that sit in each other is
placed by the offsets official sets use (detail.put). `house_front(...)` lays the front with its galleries on a box;
`demo(OUT)` writes the technique's proof file.

    python3 tools/designlib/gallery.py OUT.ldr
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lib2  # noqa: E402
from lib2 import (Model, STUD, PLATE, made_in, run, split, lengths, woven, joints_of,  # noqa: E402
                  BLACK, WHITE, TAN, DARK_TAN, REDDISH_BROWN, LBG, DBG, DARK_GREEN, DARK_ORANGE, TRANS_CLEAR,
                  RED, GREEN, BRIGHT_GREEN)
from detail import put, col, ID, SIDE  # noqa: E402

BRICK1 = {1: '3005', 2: '3004', 3: '3622', 4: '3010', 6: '3009', 8: '3008'}
PLATE1 = {1: '3024', 2: '3023b', 3: '3623', 4: '3710', 6: '3666', 8: '3460', 10: '4477'}
MASONRY = {1: '3005', 2: '98283'}
TILE1 = {1: '3070b', 2: '3069b', 3: '63864', 4: '2431', 6: '6636', 8: '4162'}
GRILLE = {1: '3070b', 2: '2412b'}

ON_BRACKET = (0, -2, -22)                    # a 1 x 2 tile on 99780's upright (10242, 21309)
LATTICE_IN_ROUND = (0, 23, -4)               # 30046 in 30044 (10243: 23)


class Opening:
    """A hole in a wall run: cells a..b (along the wall) blocked from y0 to y1 plates, and what fills it."""

    def __init__(self, wall: str, a: int, b: int, y0: float, y1: float, kind: str, **kw):
        self.wall, self.a, self.b, self.y0, self.y1, self.kind, self.kw = wall, a, b, y0, y1, kind, kw

    def blocks(self, wall: str, cell: int, y0: float, y1: float) -> bool:
        return wall == self.wall and self.a <= cell <= self.b and y0 < self.y1 and y1 > self.y0


def wall_ring(m: Model, x0: int, z0: int, W: int, D: int, y: float, bands: list, openings: list,
              colour, rng: random.Random, quoin=None, tables=None, lintel=None, lintel_bands=(), walls=None,
              note='wall'):
    """Four walls one stud thick round the footprint x0..x0+W-1, z0..z0+D-1, from y plates up, course by course:
    bands is the list of course heights (3 = bricks, 1 = plates). The corner cells belong to the front and back on
    even courses and to the sides on odd ones, so the corners are bonded. quoin: a colour for the corners' bricks,
    long and short in turn on each face. tables: per band index, a part table for that course (masonry). lintel:
    the trim colour of plates in lintel_bands (band indexes) over an opening and a stud either side. walls: which
    of 'front', 'back', 'left', 'right' to lay (all by default). Returns the y over the last band."""
    walls = walls or ('front', 'back', 'left', 'right')
    zf, xr = z0 + D - 1, x0 + W - 1
    prev = {w: set() for w in ('front', 'back', 'left', 'right')}
    yy = y
    for bi, h in enumerate(bands):
        table = (tables or {}).get(bi) or (BRICK1 if h == 3 else PLATE1)
        fronts_own = bi % 2 == 0
        for w in walls:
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
                # quoins: the corner piece of a brick course in the quoin colour, two long where this wall owns the
                # corner, one long (beside the other wall's end) where it does not
                if quoin is not None and h == 3 and w != 'back':
                    for end in ('lo', 'hi'):
                        if not along_x and end == 'lo':
                            continue             # the sides' quoins only at the front corners
                        at = a if end == 'lo' else b
                        edge = (x0 if along_x else z0) if end == 'lo' else (xr if along_x else zf)
                        owns = (fronts_own if along_x else not fronts_own)
                        if owns and at == edge and b - a >= 1:
                            k = 2
                        elif not owns and abs(at - edge) == 1:
                            k = 1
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
                in_lintel = lintel is not None and bi in lintel_bands
                if in_lintel:
                    # trim colour over each opening (and a stud either side), the wall's colour between
                    spans = []
                    for c in range(a, b + 1):
                        trim = any(o.wall == w and o.a - 1 <= c <= o.b + 1 and o.kind != 'leaf'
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


def fill_openings(m: Model, openings: list, x0: int, z0: int, W: int, D: int, rng: random.Random, frame=WHITE,
                  shutter=DARK_GREEN, wall=DARK_ORANGE, sill=DBG, note='opening'):
    """What stands in each opening: 'door' (a 1 x 2 x 3 frame with its glass, a round-topped frame with its
    lattice over it on the ground floor, or a 1 x 2 x 2 transom upstairs), 'closed' (louvred shutters: grille
    bricks), 'leaf' (an open shutter leaf: a column of 32952s with grille tiles on end on its side studs). Front
    wall openings only (they face +z)."""
    zf = z0 + D - 1
    out = []
    for o in openings:
        if o.wall != 'front':
            continue
        if o.kind == 'door':
            y = o.y0
            if o.kw.get('sill', True):
                m.add('3023b', col('3023b', sill), o.a, y, zf, 0, note=note + ' threshold')
                y += 1
            f = m.add('60593', col('60593', frame, WHITE), o.a, y, zf, 0, note=note + ' frame')
            put(m, f, '60602', TRANS_CLEAR, (0, 0, 0), ID, note=note + ' glass')
            out.append(f)
            y += 9
            if o.kw.get('top') == 'round':
                t = m.add('30044', col('30044', frame, WHITE), o.a, y, zf, 0, note=note + ' fanlight')
                put(m, t, '30046', col('30046', frame, WHITE), LATTICE_IN_ROUND, ID, note=note + ' lattice')
                y += 8
            elif o.kw.get('top') == 'transom':
                t = m.add('60592', col('60592', frame, WHITE), o.a, y, zf, 0, note=note + ' transom')
                put(m, t, '60601', TRANS_CLEAR, (0, 0, 0), ID, note=note + ' transom glass')
                y += 6
            assert abs(y - o.y1) < 0.01, (o.y0, o.y1, y)
        elif o.kind == 'closed':
            y = o.y0
            while y + 3 <= o.y1 + 0.01:
                m.add('2877', col('2877', shutter), o.a, y, zf, 0, note=note + ' shutter')
                y += 3
        elif o.kind == 'leaf':
            y = o.y0
            for _ in range(o.kw.get('base', 0)):
                # a plate under the column lifts the leaf clear of the gallery's floor tiles
                m.add('3024', col('3024', wall, WHITE), o.a, y, zf, 0, note=note + ' leaf foot')
                y += 1
            while y + 5 <= o.y1 + 0.01:
                c = m.add('32952', col('32952', wall, WHITE), o.a, y, zf, 0, note=note + ' leaf column')
                # the grille tile stood on end on the column's two side studs, its slats upright
                m.add_face('2412b', col('2412b', shutter), '+z', (o.a * STUD, y * PLATE, (zf + 1) * STUD), 1,
                           note=note + ' leaf')
                y += 5
            out.append(c)
    return out


def slim_post(m: Model, x: int, y: float, z: int, plates: float, colour=BLACK, note='post') -> list[int]:
    """A slender cast-iron post `plates` high on the stud of cell (x, z) at y, as 10297's columns are built: a cone
    as its foot (59900), a round plate with an open stud (85861), a round tile with a pin (20482) whose pin goes up
    into the first of a stack of slim cylinders (37762, each one's bar in the next one's hole), a round plate with
    an open stud on the last bar, round plates to make up the height (the capital). Each part is seated at the offset
    10297 seats it (LDraw: cone 0, plate -8, tile -16, cylinders -48 and -80 turned over, plate -88). At least 9
    plates; a stack of round bricks (3062b) read as stacked barrels (module v3)."""
    n = int((plates - 6) // 4)
    if n < 1:
        raise ValueError(f'a slim post needs 10 plates, not {plates}')
    out = [m.add('59900', colour, x, y, z, note=note + ' foot')]
    base = out[0]
    flip = (1, 0, 0, 0, -1, 0, 0, 0, -1)
    out.append(put(m, base, '85861', colour, (0, -8, 0), ID, note=note))
    out.append(put(m, base, '20482', colour, (0, -16, 0), ID, note=note))
    for k in range(n):
        out.append(put(m, base, '37762', colour, (0, -48 - 32 * k, 0), flip, note=note + ' shaft'))
    out.append(put(m, base, '85861', colour, (0, -56 - 32 * (n - 1), 0), ID, note=note + ' neck'))
    yy = y + 6 + 4 * n
    while yy < y + plates - 0.01:
        m.add('6141', colour, x, yy, z, note=note + ' capital')
        yy += 1
    return out


def gallery(m: Model, x0: int, W: int, zf: int, G: int, y_floor: float, h_low: float, h_up: float,
            rng: random.Random, iron=BLACK, floor=REDDISH_BROWN, pitch: int = 5, note='gallery'):
    """The galleries in front of a wall at row zf, G rows deep (posts on row zf + G), W wide from x0. The deck's
    plates (laid by the caller at y_floor + h_low, two plates) and the roof's (at y_floor + h_low + 2 + h_up) carry
    out over them. Lower posts from y_floor to the deck, upper posts from the deck to the roof; between each pair
    under the deck and under the roof two inverted curves hung by their studs (an arch); on the deck between the upper posts ornamented
    fences with a tile handrail. Posts every `pitch` studs (pitch 5: a post and a 4-long fence)."""
    zp = zf + G
    deck = y_floor + h_low
    up0 = deck + 2
    roof = up0 + h_up
    posts = list(range(x0, x0 + W, pitch))
    for px in posts:
        slim_post(m, px, y_floor, zp, deck - y_floor, iron, note=note + ' post')
        slim_post(m, px, up0, zp, roof - up0, iron, note=note + ' post')
    for px in posts[:-1]:
        span = pitch - 1
        if span != 4:
            continue
        # the valance: two inverted curved slopes hung by their studs from the plates over them, deep at the posts
        # and thin in the middle, an arch between each pair of posts (a fence hung there, the railing's own
        # scrollwork, made three rows of black panels a cage that hid the front: module v2)
        for yv in (deck, roof):
            m.add('24201', iron, px + 1, yv - 2, zp, 1, note=note + ' valance')
            m.add('24201', iron, px + 3, yv - 2, zp, 3, note=note + ' valance')
        # the railing: an ornamented fence on the deck, a tile on its studs as the handrail
        m.add('19121', iron, px + 1, up0, zp, note=note + ' railing')
        m.add('2431', iron, px + 1, up0 + 6, zp, note=note + ' handrail')
    ends = G - 1 == 4
    if ends:
        # the gallery's two ends, from the wall to the corner post: the same railing and valance along z (an open
        # end showed the floor's planks as a stub past the side wall: module v4)
        for ex in (x0, x0 + W - 1):
            for yv in (deck, roof):
                m.add('24201', iron, ex, yv - 2, zf + 1, 0, note=note + ' valance')
                m.add('24201', iron, ex, yv - 2, zf + 3, 2, note=note + ' valance')
            m.add('19121', iron, ex, up0, zf + 1, 1, note=note + ' railing')
            m.add('2431', iron, ex, up0 + 6, zf + 1, 1, note=note + ' handrail')
    # the gallery's floor: planks (tiles) on the deck between the wall and the railing
    for z in range(zf + 1, zp):
        if ends:
            run(m, TILE1, floor, x0 + 1, up0, z, W - 2, 'x', rng, note=note + ' floor')
        else:
            run(m, TILE1, floor, x0, up0, z, W, 'x', rng, note=note + ' floor')
    return {'deck': deck, 'up0': up0, 'roof': roof, 'posts': posts}


def cornice(m: Model, x0: int, W: int, z: int, y: float, rng: random.Random, colour=DARK_ORANGE, trim=WHITE,
            note='parapet'):
    """A parapet over the roof's plates on row z: a frieze of brackets carrying grille and round tiles studs-out in
    the trim colour, a course of the wall's colour, a coping of tiles. Returns the y over it."""
    # a plate course first: the frieze's tiles stand in front of the wall over whatever roofs the row before it
    run(m, PLATE1, colour, x0, y, z, W, 'x', rng, note=note)
    y += 1
    k = 0
    x = x0
    while x + 2 <= x0 + W:
        i = m.add('99780', col('99780', trim, WHITE), x, y, z, note=note + ' frieze bracket')
        if k % 2 == 0:
            put(m, i, '2412b', col('2412b', trim, WHITE), ON_BRACKET, SIDE, note=note + ' frieze grille')
        else:
            for dx in (-10, 10):
                put(m, i, '98138', col('98138', trim, WHITE), (dx, -2, -22), SIDE, note=note + ' frieze round')
        x += 2
        k += 1
    if x < x0 + W:
        m.add('3024', trim, x, y, z, note=note)
    # the brackets' uprights stand 12 LDU over their plate: the course over them is full width (10233)
    run(m, BRICK1, colour, x0, y + 1, z, W, 'x', rng, note=note)
    run(m, PLATE1, trim, x0, y + 4, z, W, 'x', rng, note=note + ' coping')
    run(m, TILE1, trim, x0, y + 5, z, W, 'x', rng, note=note + ' coping')
    return y + 6


def sidewalk(m: Model, x0: int, z0: int, W: int, D: int, rng: random.Random, keep: set, y: float = -2,
             stone=LBG, kerb=DBG, base=DBG, note='sidewalk'):
    """Two woven plates under x0..x0+W-1, z0..z0+D-1 (top at y + 2), tiled flagstones over every cell not in keep
    (cells something stands on), the front row a kerb."""
    cells = {(x, z) for x in range(x0, x0 + W) for z in range(z0, z0 + D)}
    woven(m, cells, y, base, rng, note=note + ' base')
    top = y + 2
    zk = z0 + D - 1
    for z in range(z0, z0 + D):
        xs = [x for x in range(x0, x0 + W) if (x, z) not in keep]
        for seg in lib2._segments(xs):
            run(m, TILE1 if z == zk else {1: '3070b', 2: '3069b', 3: '63864', 4: '2431'},
                kerb if z == zk else lib2.mix((stone, 6), (DBG if stone != DBG else LBG, 1)),
                seg[0], top, z, len(seg), 'x', rng, note=note)
    return top


def demo_house(m: Model, seed: int = 3, bays: int = 3, D: int = 6, G: int = 5, colour=DARK_ORANGE, trim=WHITE,
               shutter=DARK_GREEN, upstairs=('leaf', 'closed', 'leaf')) -> dict:
    """The technique on a box: a town house front `bays` wide with its two galleries, short side walls and a back,
    on a strip of sidewalk."""
    rng = random.Random(seed)
    pitch = 5
    W = pitch * bays + 1
    x0, z0 = 1, 1
    zf = z0 + D - 1
    y0 = 0
    H1, H2 = 20, 17                  # ground floor and upper floor heights in plates, lintels included
    ops = []
    for b in range(bays):
        a = x0 + pitch * b + 2       # the opening's first cell: two studs in from the bay's post
        ops.append(Opening('front', a, a + 1, y0, y0 + 18, 'door', top='round', sill=True))
        ops.append(Opening('front', a - 1, a - 1, y0 + 1, y0 + 16, 'leaf'))
        ops.append(Opening('front', a + 2, a + 2, y0 + 1, y0 + 16, 'leaf'))
        u0 = y0 + H1 + 2
        kind = upstairs[b % len(upstairs)]
        if kind == 'closed':
            ops.append(Opening('front', a, a + 1, u0, u0 + 15, 'closed'))
        else:
            ops.append(Opening('front', a, a + 1, u0, u0 + 15, 'door', top='transom', sill=False))
            ops.append(Opening('front', a - 1, a - 1, u0, u0 + 16, 'leaf', base=1))
            ops.append(Opening('front', a + 2, a + 2, u0, u0 + 16, 'leaf', base=1))
    # the sidewalk: under the house and the galleries, a row past the posts
    keep = {(x, z) for x in range(x0, x0 + W) for z in range(z0, zf + 1)}
    keep |= {(px, zf + G) for px in range(x0, x0 + W, pitch)}
    keep |= {(o.a, zf + 1) for o in ops if o.kind == 'door' and o.y0 == y0} | \
            {(o.b, zf + 1) for o in ops if o.kind == 'door' and o.y0 == y0}
    top = sidewalk(m, x0 - 1, z0 - 1, W + 2, D + G + 3, rng, keep={(x, z) for (x, z) in keep})
    assert top == y0
    # the door steps: a dark plate on the sidewalk before each ground-floor door
    for o in ops:
        if o.kind == 'door' and o.y0 == y0:
            m.add('3023b', DBG, o.a, y0, zf + 1, 0, note='door step')
            m.add('3069b', DBG, o.a, y0 + 1, zf + 1, 0, note='door step')
    # ground floor: a plate, five courses (masonry), two plates, two lintel plates
    bands1 = [1, 3, 3, 3, 3, 3, 1, 1, 1, 1]
    tables1 = {i: MASONRY for i in (1, 2, 3, 4, 5)}
    wall_ring(m, x0, z0, W, D, y0, bands1, ops, colour, rng, quoin=trim, tables=tables1, lintel=trim,
              lintel_bands=(8, 9), note='ground wall')
    deck_y = y0 + H1
    woven(m, {(x, z) for x in range(x0, x0 + W) for z in range(z0, zf + G + 1)}, deck_y, DBG, rng, note='floor')
    u0 = deck_y + 2
    bands2 = [3, 3, 3, 3, 3, 1, 1]
    wall_ring(m, x0, z0, W, D, u0, bands2, ops, colour, rng, quoin=trim, lintel=trim, lintel_bands=(5, 6),
              note='upper wall')
    roof_y = u0 + H2
    woven(m, {(x, z) for x in range(x0, x0 + W) for z in range(z0, zf + G + 1)}, roof_y, DBG, rng, note='roof')
    fill_openings(m, ops, x0, z0, W, D, rng, frame=trim, shutter=shutter, wall=colour)
    g = gallery(m, x0, W, zf, G, y0, H1, H2, rng, pitch=pitch)
    # the gallery roof: grille tiles along z (tin), the house roof behind the parapet in tiles
    for x in range(x0, x0 + W):
        run(m, GRILLE, DBG, x, roof_y + 2, zf + 1, G, 'z', rng, note='gallery roof')
    py = cornice(m, x0, W, zf, roof_y + 2, rng, colour=colour, trim=trim)
    # side and back parapets: a course and a coping
    for (a, b, along, fixed) in ((z0, zf - 1, 'z', x0), (z0, zf - 1, 'z', x0 + W - 1), (x0 + 1, x0 + W - 2, 'x', z0)):
        n = b - a + 1
        for k, (tbl, c) in enumerate(((BRICK1, colour), (PLATE1, trim), (TILE1, trim))):
            yy = roof_y + 2 + [0, 3, 4][k]
            if along == 'z':
                run(m, tbl, c, fixed, yy, a, n, 'z', rng, note='parapet')
            else:
                run(m, tbl, c, a, yy, fixed, n, 'x', rng, note='parapet')
    for x in range(x0 + 1, x0 + W - 1):
        run(m, TILE1, DBG, x, roof_y + 2, z0 + 1, D - 2, 'z', rng, note='roof')
    return {'W': W, 'gallery': g, 'top': py}


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else 'gallery_demo.ldr')
    m = Model('gallery')
    info = demo_house(m)
    for p in m.problems:
        print('PROBLEM', p)
    fl = m.floating()
    print(f'{m.count()} parts, {len(m.problems)} problems, {len(fl)} floating by box', info['W'])
    for i in fl[:20]:
        p = m.parts[i]
        print('  floating', p['part'], p['note'], p['lo'])
    m.write_ldr(out, 'Galleried town house front (technique)')
    print(out)


if __name__ == '__main__':
    main()
