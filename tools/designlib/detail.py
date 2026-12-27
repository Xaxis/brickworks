"""detail: placement helpers for the part families real sets lean on and lib2 never placed.

ideas20's Monkey Onsen (2,334 parts) used 70 different shapes; real buildings and scenes of 1,500-2,500 parts in
Modular Buildings, LEGO Ideas and Icons use a median of 224 (`tools/designlib/vocab.py compare FILE --scenes`).
Its families were plain plates, bricks, tiles and slopes: no clips, bars, brackets, jumpers, arches, curved slopes,
panels, Technic, containers, utensils, printed tiles or modified plates at all. Each helper here lays one detail
the way official sets build it, in many shapes, every part seated on a stud, a side stud, a pin or a clip:

    masonry_wall     rubble stone: embossed and grille bricks, headlight bricks with stones on their side studs
    bracket_band     a SNOT band: brackets in a course carrying grille, plain and round tiles studs-out
    dressed_window   a frame and its glass on a door-rail sill, under an arch, headlight-brick stones beside
    screen_wall      sliding screens: panels on door-rail plates between tall posts, a lattice of grille tiles
    clip_railing     a handrail: bars held in clips on round posts capped with cones
    jumper_deck      boards laid half a stud over on jumpers and offset plates, corner plates at the turns
    stone_lantern    a garden lantern of round parts: cone, dishes, a round jumper, open-stud plates
    foliage_cluster  a bush: big and small leaves at their own heights on stems, leaf plates, flowers, petals
    stepping_stones  a path of round, corner-round, triangular, corner and rounded-end tiles
    rounded_rim      a pool's rim of curved slopes, double curves and cheese slopes: boulders, not a kerb
    torii_gate       a gate of round posts under a raised arch, a beam with upturned curved ends
    changing_shelf   an interior corner: cubbies with doors, a cupboard with drawers, a seat, buckets, cups
    wash_corner      a bath's washing corner: a bottle, a crate on a jumper, a mixing bowl
    water_spout      a bamboo pipe of Technic (a brick with a hole, a pin, a pin joiner) over a stone basin
    hip_shrine       a post shrine under a pyramid of convex corner slopes, a finial
    koi_pond         a pond whose surface has printed koi tiles among the clear ones, a frog on a stone
    turntable_post   a post that turns: a turntable's two halves under a lantern

Frame (lib2's): x studs across, z studs deep (front +z), y plates up; a part's rot turns it about the upright.
Pairs of parts that sit in each other (a pane in its frame, a tile on a bracket, a pin in a hole, a bar in a clip)
are placed by the offsets official sets use, read from the OMR files (`put`), never by box. Each helper is laid
facing +z; `turned` lays one facing another way.

    python3 tools/designlib/detail.py OUTDIR [NAME ...]      each demo as OUTDIR/<name>.ldr
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lib2  # noqa: E402
from lib2 import (Model, STUD, F3, mul, apply, from_ldraw, made_in,  # noqa: E402
                  BLACK, BLUE, GREEN, RED, WHITE, TAN, DARK_TAN, REDDISH_BROWN, LBG, DBG, DARK_GREEN, DARK_BROWN,
                  DARK_RED, DARK_BLUE, MEDIUM_AZURE, OLIVE_GREEN, SAND_GREEN, BRIGHT_PINK, YELLOW, ORANGE,
                  TRANS_CLEAR, TRANS_LIGHT_BLUE, TRANS_YELLOW, DARK_AZURE, BRIGHT_GREEN)

# Bodies for lib2's box checks where the catalogue's bounds hold a part's overhang: a bracket's upright, a
# door-rail plate's lip (both stand in front of the row, where the wall's next course does not reach).
lib2.BODY.update({
    '99780': (-20, -8, -10, 20, 0, 10), '32028': (-20, -8, -10, 20, 0, 10), '4510': (-80, -8, -10, 80, 0, 10),
    '30414': (-40, -24, -10, 40, 0, 10), '4070': (-10, -24, -10, 10, 0, 10), '87087': (-10, -24, -10, 10, 0, 10),
    '44728': (-20, -8, -10, 20, 0, 10),
})

# Offsets official sets use: the second part's LDraw position and matrix in the first part's own LDraw frame
# (bench/results/partvocab-2026-12-13/tools/pairs.py over vendor/omr/files; the count is how often).
SIDE = (1, 0, 0, 0, 0, -1, 0, 1, 0)                 # a plate or tile turned studs-out toward the part's -z (LDraw)
ID = (1, 0, 0, 0, 1, 0, 0, 0, 1)
ON_HEADLIGHT = (0, 10, -14)                         # a 1 x 1 plate or tile on 4070's recessed side stud (207)
CHEESE_ON_HEADLIGHT = (0, 10, -6)                   # 54200 on 4070: its origin is its foot (49)
ON_SIDE_STUD = (0, 10, -18)                         # a 1 x 1 on 87087's flush side stud (15)
ON_BRACKET = (0, -2, -22)                           # a 1 x 2 tile on 99780's upright (10242, 21309: 16)
SIGN_ON_BRACKET = (0, 20, -22)                      # a 2 x 2 tile on 44728's hanging upright (10174: 50)
ON_SIDE_BRICK_1x4 = ((-20, 10, -18), (20, 10, -18))  # 1 x 2 tiles on 30414's four side studs (10015: 15, 12)
PIN_IN_HOLE = ((0, 10, -10), (0, 0, 1, 0, 1, 0, -1, 0, 0))   # 2780 in 6541's hole, sticking out to -z (44)
JOINER_ON_PIN = (20, 0, 0)                          # 62462 over 2780's free half (98)
HALF_PIN_IN_JOINER = (20, 0, 0)                     # 4274 in 62462's far end, its stud out (21)
BAR_IN_CLIP = ((70, 2, -20), (0, -1, 0, 1, 0, 0, 0, 0, 1))    # a 4L bar along x in 61252's clip (from 87994's)
DRAWERS = ((0, 4, 0), (0, 22, 0))                   # 4536 in 92410 (10218: 23, 10224: 17)
LATTICE_IN_ROUND_WINDOW = (0, 23, -4)               # 30046 in 30044 (10243: 23)
BUCKET_HANDLE = (0, -20, 0)                         # 95344 on 95343 (10251)


def col(part: str, *prefs) -> int:
    """The first colour of prefs the part is made in (the last one regardless, so a wrong one shows in checks)."""
    for c in prefs:
        if made_in(part, c):
            return c
    return prefs[-1]


def ld(m: Model, idx: int) -> tuple:
    """A placed part's LDraw position and 3 x 3 matrix."""
    p = m.parts[idx]
    ox, oy, oz = p['origin']
    return (ox, -oy, -oz), mul(mul(F3, p['M']), F3)


def put(m: Model, parent: int, part: str, colour: int, pos: tuple, mat: tuple = ID, note: str = '') -> int:
    """part placed in parent's own LDraw frame at pos with mat (9 numbers): where an official set seats it."""
    P, L = ld(m, parent)
    Lb = (tuple(mat[0:3]), tuple(mat[3:6]), tuple(mat[6:9]))
    d = apply(L, pos)
    wM = mul(L, Lb)
    o, M = from_ldraw(tuple(P[i] + d[i] for i in range(3)), tuple(v for row in wM for v in row))
    return m.add_at(part, colour, o, M, note=note, check=False)


def studs_at(m: Model, idx: int, local: list) -> list:
    """The cells (x, z) under LDraw-local stud positions of a placed part."""
    P, L = ld(m, idx)
    out = []
    for v in local:
        w = apply(L, v)
        X, Z = P[0] + w[0], -(P[2] + w[2])
        out.append((int((X // STUD)), int((Z // STUD))))
    return out


def turned(m: Model, rot: int, x: float, y: float, z: float, fn, *args, **kw):
    """Lay fn(scratch, 0, 0, 0, *args, **kw) (built facing +z) into m turned rot quarter turns (facing +x at 1,
    -z at 2, -x at 3), its parts' low corner at x, z studs and y plates. Returns fn's result."""
    s = Model('turned')
    out = fn(s, 0, 0, 0, *args, **kw)
    R = lib2.rot_y(rot)
    moved = [(p, apply(R, p['origin']), mul(R, p['M'])) for p in s.parts]
    # the low corner of the lattice parts only: a part seated in another (a bar in a clip) can lie off the grid
    los = [lib2.box_of(p['part'], M, o)[0] for (p, o, M) in moved if not p['grouped']]
    lo = tuple(min(v[i] for v in los) for i in range(3))
    shift = (x * STUD - lo[0], y * lib2.PLATE - lo[1], z * STUD - lo[2])
    for (p, o, M) in moved:
        m.add_at(p['part'], p['colour'], tuple(o[i] + shift[i] for i in range(3)), M, note=p['note'],
                 check=not p['grouped'])
    return out


PLATES = {(8, 8): '41539', (6, 16): '3027', (6, 14): '3456', (6, 12): '3028', (6, 10): '3033', (6, 8): '3036',
          (6, 6): '3958', (4, 12): '3029', (4, 10): '3030', (4, 8): '3035', (4, 6): '3032', (4, 4): '3031',
          (3, 3): '11212', (2, 16): '4282', (1, 12): '60479'}


def base_plate(m: Model, x: int, y: int, z: int, w: int, d: int, colour=DBG, note='base') -> int | None:
    """One plate w x d (one of the big plain plates real sets use) at x, z on y, else two woven layers."""
    for (a, b), part in PLATES.items():
        for (pw, pd, rot) in ((b, a, 0), (a, b, 1)):        # "Plate a x b" lies b along x at rot 0
            if (pw, pd) == (w, d) and made_in(part, colour):
                return m.add(part, colour, x, y, z, rot, note=note)
    lib2.woven(m, {(x + i, z + k) for i in range(w) for k in range(d)}, y, colour, random.Random(w * 31 + d),
               note=note)
    return None


# ---------------------------------------------------------------------------------------------------------------
# Walls

def masonry_wall(m: Model, x: int, y: int, z: int, length: int, courses: int, rng: random.Random,
                 tones=((LBG, 5), (DBG, 3)), stones=((LBG, 3), (DBG, 2), (SAND_GREEN, 1)), coping=DBG,
                 note='masonry') -> dict:
    """A rubble wall along x at row z, its face toward +z: courses of embossed bricks (98283, 15533), grille bricks
    (2877) and 1 x 1s in a running bond, two greys. Most 1 x 1s are headlight bricks (4070) whose recessed side stud
    carries a stone standing proud (a round plate, a round tile, a quarter-round tile, a 1 x 1 tile or a cheese
    slope, as 10182 and 10243 do), some stud-on-side bricks (87087) with a round tile. A coping of tiles, a
    rounded-end tile at each end. Returns {'top': plates}."""
    tm = lib2.mix(*tones)
    sm = lib2.mix(*stones)
    avoid: set = set()
    for c in range(courses):
        yy = y + 3 * c
        pieces = lib2.split(length, [1, 2, 4], rng, avoid, prefer_long=False)
        avoid = lib2.joints_of(pieces, x)
        at = x
        for n in pieces:
            colour = tm(rng)
            if n == 4:
                m.add('15533', col('15533', colour, LBG), at, yy, z, note=note)
            elif n == 2:
                part = '2877' if rng.random() < 0.3 else '98283'
                m.add(part, col(part, colour, LBG), at, yy, z, note=note)
            else:
                kind = rng.random()
                if kind < 0.6:
                    i = m.add('4070', col('4070', colour, LBG), at, yy, z, note=note + ' headlight')
                    stone = rng.choices(('6141', '98138', '25269', '3070b', '54200'), (3, 3, 2, 2, 2))[0]
                    sc = col(stone, sm(rng), LBG)
                    put(m, i, stone, sc, CHEESE_ON_HEADLIGHT if stone == '54200' else ON_HEADLIGHT, SIDE,
                        note=note + ' stone')
                elif kind < 0.85:
                    i = m.add('87087', col('87087', colour, LBG), at, yy, z, note=note + ' side stud')
                    put(m, i, '98138', col('98138', sm(rng), LBG), ON_SIDE_STUD, SIDE, note=note + ' stone')
                else:
                    m.add('3005', col('3005', colour, LBG), at, yy, z, note=note)
            at += n
    top = y + 3 * courses
    if coping is None:
        return {'top': top}
    m.add('24246', col('24246', coping), x, top, z, 1, note=note + ' coping end')
    lib2.run(m, lib2.TILE1, col('3069b', coping), x + 1, top, z, length - 2, 'x', rng, note=note + ' coping')
    m.add('24246', col('24246', coping), x + length - 1, top, z, 3, note=note + ' coping end')
    return {'top': top + 1}


def bracket_band(m: Model, x: int, y: int, z: int, length: int, rng: random.Random, colour=WHITE,
                 tiles=((WHITE, 1),), pattern: str = 'grille', note='band') -> list[int]:
    """A course one plate high along x at row z whose face (+z) is studs-out: 1 x 2 - 1 x 2 brackets (99780) side
    by side, each upright carrying a grille tile (2412b), a plain tile (3069b) or two round tiles (98138), 4 LDU in
    front of the wall and 12 over the course (10242, 21309). pattern 'mixed' runs grille, round, plain in turn.
    length even. Returns the brackets."""
    tm = lib2.mix(*tiles)
    out = []
    for k in range(length // 2):
        i = m.add('99780', col('99780', colour, WHITE), x + 2 * k, y, z, note=note + ' bracket')
        out.append(i)
        style = pattern if pattern != 'mixed' else ('grille', 'round', 'tile')[k % 3]
        c = tm(rng)
        if style == 'grille':
            put(m, i, '2412b', col('2412b', c, WHITE), ON_BRACKET, SIDE, note=note + ' grille')
        elif style == 'round':
            for dx in (-10, 10):
                put(m, i, '98138', col('98138', c, WHITE), (dx, -2, -22), SIDE, note=note + ' round')
        else:
            put(m, i, '3069b', col('3069b', c, WHITE), ON_BRACKET, SIDE, note=note + ' tile')
    return out


def dressed_window(m: Model, x: int, y: int, z: int, rng: random.Random, kind: str = '2x2', frame=WHITE,
                   glass=TRANS_CLEAR, wall=TAN, trim=WHITE, stones=((LBG, 1),), note='window') -> dict:
    """A window in a wall along x at row z, its face +z, 4 studs wide (x .. x + 3) on the course at y: headlight
    bricks under the sill with stones on their side studs, a sill of a door-rail plate (32028) whose lip stands
    proud, the frame with its glass as 10197 seats it (kind '2x2': 60592 and 60601, '2x3': 60593 and 60602,
    'round': 30044 with its latticed pane 30046 as 10243 seats it), wall bricks beside it, and over it a 1 x 4
    arch (3659) whose feet stand on the wall either side ('round' has its own arched top and a plate). 'casement':
    a 1 x 4 x 3 frame (60594) the whole width, both latticed panes (60607) hung in it turned, not mirrored (as 3185
    and 21325 hang them), on a 1 x 4 plate, a plate over it. Returns {'top': plates} (the arch's studs)."""
    sm = lib2.mix(*stones)
    m.add('3005', col('3005', wall), x, y, z, note=note + ' wall')
    m.add('3005', col('3005', wall), x + 3, y, z, note=note + ' wall')
    for dx in (1, 2):
        i = m.add('4070', col('4070', wall), x + dx, y, z, note=note + ' under sill')
        put(m, i, '98138', col('98138', sm(rng), LBG), ON_HEADLIGHT, SIDE, note=note + ' sill stone')
    if kind == 'casement':
        m.add('3710', col('3710', trim, WHITE), x, y + 3, z, note=note + ' sill')
        f = m.add('60594', col('60594', frame, WHITE), x, y + 4, z, note=note + ' frame')
        for pos, mat in (((32, 4, 4), (0, 0, 1, 0, 1, 0, -1, 0, 0)), ((-32, 4, 4), (0, 0, -1, 0, 1, 0, 1, 0, 0))):
            put(m, f, '60607', col('60607', glass, WHITE, BLACK), pos, mat, note=note + ' pane')
        m.add('3710', col('3710', trim, WHITE), x, y + 13, z, note=note + ' head')
        return {'top': y + 14}
    fpart, gpart, h = {'2x2': ('60592', '60601', 6), '2x3': ('60593', '60602', 9),
                       'round': ('30044', '30046', 8)}[kind]
    m.add('3024', col('3024', wall), x, y + 3, z, note=note + ' wall')
    m.add('32028', col('32028', trim, WHITE), x + 1, y + 3, z, note=note + ' sill')
    m.add('3024', col('3024', wall), x + 3, y + 3, z, note=note + ' wall')
    f = m.add(fpart, col(fpart, frame, WHITE), x + 1, y + 4, z, note=note + ' frame')
    put(m, f, gpart, col(gpart, glass, TRANS_CLEAR, BLACK),
        LATTICE_IN_ROUND_WINDOW if kind == 'round' else (0, 0, 0), ID, note=note + ' glass')
    # wall beside the frame up to its top (6, 8 or 9 plates: bricks, then a plate if 8 or 9 is not a whole course)
    yy = y + 4
    while yy + 3 <= y + 4 + h:
        m.add('3005', col('3005', wall), x, yy, z, note=note + ' wall')
        m.add('3005', col('3005', wall), x + 3, yy, z, note=note + ' wall')
        yy += 3
    while yy < y + 4 + h:
        m.add('3024', col('3024', wall), x, yy, z, note=note + ' wall')
        m.add('3024', col('3024', wall), x + 3, yy, z, note=note + ' wall')
        yy += 1
    top = y + 4 + h
    if kind == 'round':
        # a rounded top: no arch over it; a 1 x 4 plate ties the wall over it
        m.add('3710', col('3710', trim, WHITE), x, top, z, note=note + ' head')
        return {'top': top + 1}
    m.add('3659', col('3659', trim, WHITE), x, top, z, note=note + ' arch')
    return {'top': top + 3}


def screen_wall(m: Model, x: int, y: int, z: int, bays: int, rng: random.Random, post=DARK_BROWN, screen=WHITE,
                open_bay: int | None = None, note='screen') -> dict:
    """Sliding screens along x at row z between tall posts (1 x 1 x 5 bricks, 2453b), a bay of 4 studs between
    each two: a sill plate, panels standing on it (87552 1 x 2 x 2), door-rail plates over them (32028, as 10185
    lays them over its windows and panels: the rail's lip hangs in front of the panels' heads), a lattice of grille
    tiles on a brick with four side studs (30414), a head brick and a plate; a beam of plates over the posts and
    bays. Bay open_bay has its left screen slid away (a 1 x 4 plate over the gap for the rail). 5 x bays + 1 long,
    16 plates high. Returns {'top': plates}."""
    for b in range(bays + 1):
        m.add('2453b', col('2453b', post), x + 5 * b, y, z, note=note + ' post')
    for b in range(bays):
        bx = x + 1 + 5 * b
        m.add('3710', col('3710', post), bx, y, z, note=note + ' sill')
        shut = (2,) if b == open_bay else (0, 2)
        for dx in shut:
            m.add('87552', col('87552', screen, WHITE), bx + dx, y + 1, z, note=note + ' panel')
            if b != open_bay:
                m.add('32028', col('32028', post, REDDISH_BROWN, BLACK), bx + dx, y + 7, z, note=note + ' rail')
        if b == open_bay:
            # over the open doorway a plain head, and a sign hung from the beam on a 1 x 2 - 2 x 2 bracket (44728)
            # whose upright carries a printed round tile (as 10174 hangs 2 x 2 tiles on it)
            m.add('3710', col('3710', post), bx, y + 7, z, note=note + ' rail')
            m.add('3010', col('3010', screen, WHITE), bx, y + 8, z, note=note + ' head')
        else:
            i = m.add('30414', col('30414', screen, WHITE), bx, y + 8, z, note=note + ' lattice')
            for pos in ON_SIDE_BRICK_1x4:
                put(m, i, '2412b', col('2412b', screen, WHITE), pos, SIDE, note=note + ' lattice')
        m.add('3010', col('3010', post), bx, y + 11, z, note=note + ' head')
        m.add('3710', col('3710', post), bx, y + 14, z, note=note + ' head')
    end = x + 5 * bays + 1
    if open_bay is None:
        lib2.run(m, lib2.PLATE1, col('3023b', post), x, y + 15, z, end - x, 'x', rng, note=note + ' beam')
        return {'top': y + 16}
    sx = x + 2 + 5 * open_bay
    lib2.run(m, lib2.PLATE1, col('3023b', post), x, y + 15, z, sx - x, 'x', rng, note=note + ' beam')
    s = m.add('44728', col('44728', post, BLACK), sx, y + 15, z, note=note + ' sign bracket')
    put(m, s, '14769p0u', DARK_RED, SIGN_ON_BRACKET, SIDE, note=note + ' sign')
    lib2.run(m, lib2.PLATE1, col('3023b', post), sx + 2, y + 15, z, end - sx - 2, 'x', rng, note=note + ' beam')
    return {'top': y + 16}


# ---------------------------------------------------------------------------------------------------------------
# Railings and decks

def clip_railing(m: Model, x: int, y: int, z: int, spans: int, rng: random.Random, post=DARK_BROWN,
                 rail=REDDISH_BROWN, note='railing') -> list[int]:
    """A handrail along x in front of row z (in row z + 1): sections of two posts 3 studs apart, 5 studs from one
    section to the next, each post two round bricks (3062b) on the surface at y topped by a plate with a horizontal
    clip (61252) pointing to +z and a cone cap (59900); each section's 4L bar (30374) held in its two posts' clips,
    as 10175 and 10277 hold bars (one bar a clip: two bars in one clip run into each other). Returns the bars."""
    clips = []
    for k in range(2 * spans):
        px = x + 5 * (k // 2) + 3 * (k % 2)
        m.add('3062b', col('3062b', post), px, y, z, note=note + ' post')
        m.add('3062b', col('3062b', post), px, y + 3, z, note=note + ' post')
        clips.append(m.add('61252', col('61252', post, rail), px, y + 6, z, note=note + ' clip'))
        m.on_stud('59900', col('59900', post, rail), px, y + 7, z, note=note + ' cap', check=False)
    return [put(m, clips[2 * k], '30374', col('30374', rail, BLACK), *BAR_IN_CLIP, note=note + ' bar')
            for k in range(spans)]


def _corner_cells(m: Model, idx: int) -> set:
    return set(studs_at(m, idx, [(0, 0, 0), (20, 0, 0), (0, 0, 20)]))


def jumper_deck(m: Model, x: int, y: int, z: int, w: int, d: int, rng: random.Random, frame=DARK_BROWN,
                boards=REDDISH_BROWN, printed: bool = True, note='deck') -> dict:
    """A deck w x d on the surface at y (w = 4 k + 1): a plate layer with a 2 x 2 corner plate (2420) at each
    corner, a layer of jumpers (15573, 3794b) and offset plates (34103: a 1 x 3 with two studs half a stud over),
    and boards of 1 x 4 and 1 x 2 tiles on their single studs, half a stud over the grid, rows alternating where
    their joints fall; wood-grain printed boards (2431p05) among them when printed. A 1 x 1 tile ends each row
    (no stud to meet a board's end). Returns {'top': plates}."""
    assert w % 4 == 1 and w >= 5 and d >= 2
    area = {(x + i, z + k) for i in range(w) for k in range(d)}
    taken: set = set()
    for (cx, cz) in ((x, z), (x + w - 2, z), (x + w - 2, z + d - 2), (x, z + d - 2)):
        corner = (x if cx == x else x + w - 1, z if cz == z else z + d - 1)
        for rot in range(4):
            s = Model('probe')
            cells = _corner_cells(s, s.add('2420', DBG, cx, y, cz, rot))
            if corner in cells and cells <= area and not (cells & taken):
                # its box is the 2 x 2 its L stands in: the fill's plate in the fourth cell is not in it
                m.add('2420', col('2420', frame), cx, y, cz, rot, note=note + ' corner', check=False)
                taken |= cells
                break
    lib2.fill(m, area - taken, y, col('3023b', frame), rng, 'plate', note=note + ' frame')
    yj, yb = y + 1, y + 2
    j = (w - 1) // 4
    for k in range(d):
        zz = z + k
        # jumpers (a single stud on the line between two cells) and now and then an offset 1 x 3 (two such studs)
        at = x
        studs: set = set()
        while at < x + w - 1:
            if at + 3 <= x + w - 1 and (rng.random() < 0.3 or (k == 0 and at == x)):
                m.add('34103', col('34103', frame, REDDISH_BROWN, BLACK), at, yj, zz, note=note + ' offset plate')
                studs |= {at + 1, at + 2}
                at += 3
                continue
            part = rng.choice(('15573', '3794b'))
            m.add(part, col(part, frame, REDDISH_BROWN, BLACK), at, yj, zz, note=note + ' jumper')
            studs.add(at + 1)
            at += 2
        while at < x + w:
            m.add('3070b', col('3070b', frame), at, yj, zz, note=note + ' row end')
            at += 1
        # boards half a stud over: every anti-stud of a board lies on a line between cells, so each of the row's
        # single studs under it meets one; a board with none under it is left out
        lengths = [4] * j if k % 2 == 0 else [2] + [4] * (j - 1) + [2]
        bx = x + 0.5
        for n in lengths:
            if {bx + 0.5 + i for i in range(n)} & studs:
                part = '2431' if n == 4 else '3069b'
                if printed and n == 4 and (rng.random() < 0.35 or (k == 0 and bx == x + 0.5)):
                    m.add('2431p05', DARK_BROWN, bx, yb, zz, note=note + ' board')
                else:
                    m.add(part, col(part, boards, REDDISH_BROWN), bx, yb, zz, note=note + ' board')
            bx += n
    return {'top': yb + 1}


# ---------------------------------------------------------------------------------------------------------------
# Garden pieces

def stone_lantern(m: Model, x: int, y: int, z: int, stone=LBG, dark=DBG, light=TRANS_YELLOW,
                  note='lantern') -> list[int]:
    """A garden lantern (toro) on a 2 x 2 at x, z on the surface at y, all round parts stacked on studs: a 2 x 2
    round brick foot (3941), a 2 x 2 round jumper (18674) for one centre stud, a cone (59900) and an open-stud
    round plate (85861) for the post, a round brick, an inverted dish (4740) as the firebox's floor, a light, an
    inverted dish roof, an open-stud round plate and a cone (4589) for the finial."""
    cx, cz = x + 0.5, z + 0.5                 # the 2 x 2's centre stud, as on_stud counts cells
    out = [m.add('3941', col('3941', stone), x, y, z, note=note + ' foot'),
           m.add('18674', col('18674', dark, stone), x, y + 3, z, note=note + ' foot')]
    for (part, c, dy, what) in (('59900', stone, 4, 'post'), ('85861', dark, 7, 'post'), ('3062b', stone, 8, 'post'),
                                ('4740', stone, 11, 'firebox floor'), ('3062b', light, 12, 'light'),
                                ('4740', dark, 15, 'roof'), ('85861', stone, 16, 'finial'),
                                ('4589', stone, 17, 'finial')):
        out.append(m.on_stud(part, col(part, c, stone, LBG), cx, y + dy, cz, note=f'{note} {what}', check=False))
    return out


def turntable_post(m: Model, x: int, y: int, z: int, stone=DBG, note='turning lantern') -> list[int]:
    """A lantern that turns: a turntable's base and top (3680, 3679, seated as 10019 seats them) on the surface at
    y on a 2 x 2 at x, z, the lantern on it."""
    b = m.add('3680', col('3680', stone, DBG, BLACK), x, y, z, note=note + ' base')
    put(m, b, '3679', col('3679', LBG, DBG, BLACK), (0, 0, 0), ID, note=note + ' top')
    return [b] + stone_lantern(m, x, y + 1, z, note=note)


def foliage_cluster(m: Model, x: int, y: int, z: int, rng: random.Random, greens=((GREEN, 3), (DARK_GREEN, 2)),
                    blooms=(RED, YELLOW, WHITE, BRIGHT_PINK), stems: int = 3, note='bush') -> list[int]:
    """A bush on a 4 x 4 plate of earth at x, z on the surface at y, each leaf at its own height (they reach past
    their cells): a 6 x 5 leaf (2417) high on a stem of `stems` round bricks (2 at least: the 4 x 3 leaf under it
    stands on one), a 4 x 3 leaf (2423) low on one, a bamboo-leaf brick (30176), a three-leaf plate (32607) on the
    earth, flowers of five petals (24866), one with tabs (33291) a plate up and a 2 x 2 flower (4728)."""
    assert stems >= 2
    gm = lib2.mix(*greens)
    out = []
    m.add('3031', col('3031', DARK_BROWN, REDDISH_BROWN), x, y, z, note=note + ' earth')
    y1 = y + 1
    stem = col('3062b', DARK_BROWN, REDDISH_BROWN)
    for k in range(stems):
        m.add('3062b', stem, x + 1, y1 + 3 * k, z + 1, note=note + ' stem')
    out.append(m.on_stud('2417', col('2417', gm(rng), GREEN), x + 1, y1 + 3 * stems, z + 1, 200,
                         note=note + ' canopy', check=False))
    m.add('3062b', stem, x + 3, y1, z + 3, note=note + ' stem')
    out.append(m.on_stud('2423', col('2423', gm(rng), GREEN), x + 3, y1 + 3, z + 3, 45, note=note + ' leaf',
                         check=False))
    out.append(m.add('30176', col('30176', GREEN), x + 3, y1, z, note=note + ' bamboo'))
    # the leaf plate's leaves reach 17 LDU toward +x and +z at 0 degrees: turned to reach off the earth's corner
    out.append(m.on_stud('32607', col('32607', gm(rng), GREEN), x, y1, z, 180, note=note + ' leaves',
                         check=False))
    for (cx, cz, part) in ((x, z + 3, '24866'), (x, z + 2, '24866')):
        out.append(m.on_stud(part, col(part, rng.choice(blooms), RED), cx, y1, cz, rng.uniform(0, 360),
                             note=note + ' flower', check=False))
    # a flower with tabs reaches 2 LDU past its cell: a plate up, clear of the petals beside it
    m.add('6141', col('6141', GREEN), x + 1, y1, z + 3, note=note + ' flower stem')
    out.append(m.on_stud('33291', col('33291', rng.choice(blooms), RED), x + 1, y1 + 1, z + 3, rng.uniform(0, 360),
                         note=note + ' flower', check=False))
    out.append(m.add('4728', col('4728', rng.choice(blooms), RED, WHITE), x + 2, y1, z + 1, note=note + ' flower'))
    return out


def stepping_stones(m: Model, cells: list, y: int, rng: random.Random, tones=((LBG, 3), (DBG, 2), (DARK_TAN, 1)),
                    note='stepping stone') -> list[int]:
    """Stones along a path on a studded surface at y, each entry (x, z, kind) at cell x, z: 'round2' a 2 x 2
    round tile (14769), 'corner' a 2 x 2 corner-round tile (27925), 'tri' a 2 x 2 triangular tile (35787), 'l' a
    2 x 2 corner tile (14719), 'big' a 2 x 3 tile (26603), 'pair' a 1 x 2 plate with round ends (35480),
    'quarter' a 1 x 1 quarter-round tile (25269), 'end' a rounded-end tile (24246), 'dot' a 1 x 1 round tile
    (98138), 'bamboo' a 2 x 2 round tile printed with a bamboo section (14769p85)."""
    tm = lib2.mix(*tones)
    parts = {'round2': '14769', 'corner': '27925', 'tri': '35787', 'l': '14719', 'big': '26603', 'pair': '35480',
             'quarter': '25269', 'end': '24246', 'dot': '98138', 'bamboo': '14769p85',
             # flat stones of plates with corners cut away and wedge plates: irregular outlines, studs on top
             'cut3': '2450', 'cut2': '26601', 'cross': '15397', 'wingl': '24299', 'wingr': '24307',
             'wing3l': '43723a', 'wing3r': '43722a'}
    out = []
    for (cx, cz, kind) in cells:
        part = parts[kind]
        rot = rng.randrange(4) if kind in ('corner', 'tri', 'l', 'quarter', 'end', 'cut3', 'cut2', 'wingl', 'wingr') \
            else 0
        c = DARK_TAN if kind == 'bamboo' else col(part, tm(rng), LBG)
        out.append(m.add(part, c, cx, y, cz, rot, note=note))
    return out


def rounded_rim(m: Model, x: int, y: int, z: int, length: int, rng: random.Random, tones=((LBG, 3), (DBG, 2)),
                kinds: list | None = None, note='rim') -> list[int]:
    """A pool's rim along x on a 2-deep strip (rows z, z + 1) on the surface at y, the water at +z: rounded
    stones two plates high of curved slopes (15068 2 x 2, two 11477 2 x 1 side by side), a pair of 4 x 1 double
    curves (93273) lying along it, two curved-top bricks standing higher (6091, 'tall'), a facet brick ('facet',
    87620), 1 x 1 double slopes ('small', 35464), cheese slopes back to back (85984) and 1 x 1 cheese slopes (54200)
    to fill: boulders, not a kerb. The kinds take turns (kinds, else all from a random start), so a short rim still
    shows several. Returns the parts."""
    tm = lib2.mix(*tones)
    out = []
    at = x
    turn = 0 if kinds else rng.randrange(7)
    kinds = kinds or ['15068', '93273', 'small', '11477', 'tall', 'facet', 'cheese']
    while at < x + length:
        left = x + length - at
        kind = kinds[turn % len(kinds)] if left >= 2 else 'one'
        turn += 1
        if kind == '93273' and left < 4:
            kind = 'cheese'
        if kind == 'tall':
            # a boulder standing higher: two curved-top bricks (6091) side by side, four plates
            for dx in (0, 1):
                out.append(m.add('6091', col('6091', tm(rng)), at + dx, y, z, 0, note=note))
            at += 2
        elif kind == 'facet':
            # a cut boulder: a 2 x 2 facet brick (87620), three plates high
            out.append(m.add('87620', col('87620', tm(rng), LBG, 71), at, y, z, rng.randrange(4), note=note))
            at += 2
        elif kind == 'small':
            # a pebble: two 1 x 1 double slopes (35464) back to back
            for dz in (0, 1):
                out.append(m.add('35464', col('35464', tm(rng), LBG, DBG), at, y, z + dz, note=note))
            at += 1
        elif kind == '15068':
            out.append(m.add('15068', col('15068', tm(rng)), at, y, z, 0, note=note))
            at += 2
        elif kind == '11477':
            for dx in (0, 1):
                out.append(m.add('11477', col('11477', tm(rng)), at + dx, y, z, 0, note=note))
            at += 2
        elif kind == '93273':
            for dz in (0, 1):
                out.append(m.add('93273', col('93273', tm(rng)), at, y, z + dz, 1, note=note))
            at += 4
        elif kind == 'cheese':
            out.append(m.add('85984', col('85984', tm(rng)), at, y, z, 2, note=note))
            out.append(m.add('85984', col('85984', tm(rng)), at, y, z + 1, 0, note=note))
            at += 2
        else:
            out.append(m.add('54200', col('54200', tm(rng)), at, y, z, 2, note=note))
            out.append(m.add('54200', col('54200', tm(rng)), at, y, z + 1, 0, note=note))
            at += 1
    return out


def torii_gate(m: Model, x: int, y: int, z: int, rng: random.Random, colour=RED, beam=BLACK,
               note='gate') -> dict:
    """A gate 6 studs wide along x at row z on the surface at y: two posts of round bricks (3062b) on round
    plates, a raised 1 x 6 arch (92950) whose feet stand on them, a 1 x 8 plate overhanging a stud each side and,
    at its ends, 2 x 1 curved slopes (11477) turned so the beam's ends sweep up, a 1 x 4 tile between."""
    for px in (x, x + 5):
        m.add('6141', col('6141', beam), px, y, z, note=note + ' foot')
        for k in range(4):
            m.add('3062b', col('3062b', colour), px, y + 1 + 3 * k, z, note=note + ' post')
    top = y + 13
    m.add('92950', col('92950', colour), x, top, z, note=note + ' arch')
    m.add('3460', col('3460', beam), x - 1, top + 3, z, note=note + ' beam')
    m.add('11477', col('11477', beam), x - 1, top + 4, z, 1, note=note + ' beam end')
    m.add('2431', col('2431', beam), x + 1, top + 4, z, note=note + ' beam')
    m.add('11477', col('11477', beam), x + 5, top + 4, z, 3, note=note + ' beam end')
    return {'top': top + 6}


def changing_shelf(m: Model, x: int, y: int, z: int, rng: random.Random, wood=REDDISH_BROWN, note='shelf') -> dict:
    """An interior corner on a floor at y against a wall behind row z, 7 studs along x: two cubbies (4345b) with
    their doors (4346, as 10185 seats them), a cupboard (92410) with two drawers (4536, as 10218), cups (3899), a
    goblet (2343) and a bottle (95228) on top, a seat (4079) in front, a wooden bucket (95343). A cubby stands on a
    2 x 2 jumper (87580): its floor takes one stud in its middle (on a plain plate the corner studs run 3.9 LDU
    into it), and its door's foot hangs 4 LDU below it, clear of the studs in front."""
    for dx in (0, 2):
        m.add('87580', col('87580', DARK_BROWN, wood), x + dx, y, z, note=note + ' cubby foot')
        b = m.add('4345b', col('4345b', wood, WHITE), x + dx, y + 1, z, note=note + ' cubby')
        put(m, b, '4346', col('4346', TAN, WHITE, wood), (0, 0, 0), ID, note=note + ' cubby door')
    m.add('3021', col('3021', DARK_BROWN, wood), x + 4, y, z, note=note + ' cupboard foot')
    c = m.add('92410', col('92410', wood, WHITE), x + 4, y + 1, z, note=note + ' cupboard')
    for pos in DRAWERS:
        put(m, c, '4536', col('4536', TAN, WHITE, wood), pos, ID, note=note + ' drawer')
    top = y + 7
    m.add('3020', col('3020', DARK_BROWN, wood), x, top, z, note=note + ' shelf top')
    m.add('3021', col('3021', DARK_BROWN, wood), x + 4, top, z, note=note + ' shelf top')
    # cups with their handles turned to the room (at 0 degrees a cup's handle reaches 24 LDU back, into the wall)
    for (cx, cz, part, cc) in ((x, z, '3899', WHITE), (x + 1, z + 1, '33054', WHITE),
                               (x + 3, z, '95228', TRANS_CLEAR), (x + 5, z + 1, '2343', LBG)):
        m.on_stud(part, col(part, cc, WHITE, TRANS_CLEAR), cx, top + 1, cz, 180, note=note + ' cup', check=False)
    # a little cubby on the cupboard's top: a 1 x 2 x 1 panel with two corners (23969)
    m.add('23969', col('23969', wood, WHITE), x + 4, top + 1, z, note=note + ' cubby')
    m.add('4079', col('4079', wood, BLACK), x + 1, y, z + 3, 2, note=note + ' seat')
    m.on_stud('95343', col('95343', REDDISH_BROWN), x + 5, y, z + 3, 20, note=note + ' bucket', check=False)
    return {'top': top + 1}


def wash_corner(m: Model, x: int, y: int, z: int, rng: random.Random, wood=REDDISH_BROWN,
                note='wash corner') -> dict:
    """A bath's washing corner, 2 studs wide and 6 deep (x .. x + 1, z .. z + 5) on a floor at y: a bottle
    (33011b), a 2 x 2 crate (35700) for towels on a 2 x 2 jumper (its floor takes one stud in its middle), a
    mixing bowl (97791) turned across. Each keeps its cells: a 2 x 2 bucket (48245) reaches 6 LDU past its 2 x 2
    and the minifig lantern (37776) is not held on a stud (the audit lifted both off in a first try)."""
    out = [m.on_stud('33011b', col('33011b', 4, 73, 25), x, y, z, note=note + ' bottle', check=False)]
    m.add('87580', col('87580', wood, DARK_BROWN), x, y, z + 1, note=note + ' crate foot')
    out.append(m.on_stud('35700', col('35700', 84, 71, 3), x + 0.5, y + 1, z + 1.5, note=note + ' crate',
                         check=False))
    # the bowl reaches 15 LDU each side across and 19 along: turned across the strip, a free row each side
    out.append(m.on_stud('97791', col('97791', 73, 14, 4), x, y, z + 4, 90, note=note + ' bowl', check=False))
    return {'parts': out}


def water_spout(m: Model, x: int, y: int, z: int, rng: random.Random, bamboo=GREEN, stone=DBG,
                basin: bool = True, note='spout') -> dict:
    """A bamboo water pipe (kakehi) over a stone basin (tsukubai), on the surface at y: a post of green round
    bricks at x, z with a Technic brick (6541) in it, a friction pin (2780) in its hole, a round pin joiner (62462)
    over the pin as the pipe and a half pin (4274) in its far end (as 10134, 10212 and 10243 seat them), the pipe
    running toward +z, 2.2 studs past the post's face; a round tile for the cut end on top. basin: under the pipe's
    end a 2 x 2 round brick (3941) with a round tile of water (14769); without, the pipe pours over whatever is
    there (a pool)."""
    for k in range(3):
        m.add('3062b', col('3062b', bamboo), x, y + 3 * k, z, note=note + ' post')
    t = m.add('6541', col('6541', bamboo, GREEN), x, y + 9, z, note=note + ' pipe socket')
    m.add('3062b', col('3062b', bamboo), x, y + 12, z, note=note + ' post')
    m.add('98138', col('98138', DARK_TAN, TAN), x, y + 15, z, note=note + ' cut end')
    p = put(m, t, '2780', col('2780', BLACK), *PIN_IN_HOLE, note=note + ' pin')
    j = put(m, p, '62462', col('62462', bamboo, DARK_GREEN, BRIGHT_GREEN), JOINER_ON_PIN, ID, note=note + ' pipe')
    put(m, j, '4274', col('4274', LBG, 71), HALF_PIN_IN_JOINER, ID, note=note + ' pipe end')
    if not basin:
        return {'basin': None}
    # the basin: under the pipe's end, two studs in front of the post
    b = m.add('3941', col('3941', stone), x, y, z + 2, note=note + ' basin')
    m.add('14769', col('14769', TRANS_LIGHT_BLUE, TRANS_CLEAR), x, y + 3, z + 2, note=note + ' water')
    return {'basin': b}


def hip_shrine(m: Model, x: int, y: int, z: int, rng: random.Random, wood=DARK_RED, roof=DBG,
               note='shrine') -> dict:
    """A small post shrine (hokora) on a 4 x 4 at x, z on the surface at y: a stone plinth plate, panels with
    rounded corners round three sides (6231 corners, 4865b sides) and an open front, a 4 x 4 plate, and a hipped
    roof of four convex corner slopes (13548) turned to meet in a point, a 2 x 2 round jumper over their four
    studs and a cone finial."""
    m.add('3031', col('3031', LBG), x, y, z, note=note + ' plinth')
    m.add('6231', col('6231', wood), x, y + 1, z, 0, note=note + ' wall')
    m.add('6231', col('6231', wood), x + 3, y + 1, z, 1, note=note + ' wall')
    m.add('4865b', col('4865b', wood), x + 1, y + 1, z, 2, note=note + ' wall')
    m.add('4865b', col('4865b', wood), x, y + 1, z + 1, 3, note=note + ' wall')
    m.add('4865b', col('4865b', wood), x + 3, y + 1, z + 1, 1, note=note + ' wall')
    m.add('3062b', col('3062b', wood), x, y + 1, z + 3, note=note + ' post')
    m.add('3062b', col('3062b', wood), x + 3, y + 1, z + 3, note=note + ' post')
    m.on_stud('3899', col('3899', WHITE), x + 1, y + 1, z + 1, 180, note=note + ' offering', check=False)
    m.add('3031', col('3031', wood), x, y + 4, z, note=note + ' ceiling')
    # 13548's peak (its one stud) is its low x, low z cell at rot 0, falling toward +x and +z: each corner piece
    # turned so its peak is at the roof's middle
    for (dx, dz, rot) in ((0, 0, 2), (2, 0, 1), (2, 2, 0), (0, 2, 3)):
        m.add('13548', col('13548', roof, DBG), x + dx, y + 5, z + dz, rot, note=note + ' roof')
    m.add('18674', col('18674', roof, DBG), x + 1, y + 8, z + 1, note=note + ' roof cap')
    m.on_stud('59900', col('59900', YELLOW, roof), x + 1.5, y + 9, z + 1.5, note=note + ' finial', check=False)
    return {'top': y + 12}


def koi_pond(m: Model, x: int, y: int, z: int, w: int, d: int, rng: random.Random, note='pond') -> dict:
    """A pond w x d on the surface at y: a dark blue bed, clear and light blue tiles over it and, among them,
    printed koi tiles (3069bp0p, 3069bp0q) in blue, a stone of a 2 x 2 dish (2654a) on a round plate at one
    corner with a frog (33320) on a round plate on it, lily leaves (32607 on 6141) at another."""
    cells = {(x + i, z + k) for i in range(w) for k in range(d)}
    lib2.fill(m, cells, y, col('3024', DARK_BLUE, BLUE), rng, 'plate', note=note + ' bed')
    koi = [(x + 1, z + 1, '3069bp0p'), (x + w - 3, z + d - 2, '3069bp0q')]
    held = set()
    for (kx, kz, part) in koi:
        m.add(part, BLUE, kx, y + 1, kz, note=note + ' koi')
        held |= {(kx, kz), (kx + 1, kz)}
    m.add('6141', col('6141', DBG), x + w - 1, y + 1, z, note=note + ' stone foot')
    held.add((x + w - 1, z))
    m.add('6141', col('6141', GREEN), x, y + 1, z + d - 1, note=note + ' lily stem')
    m.on_stud('32607', col('32607', GREEN), x, y + 2, z + d - 1, 20, note=note + ' lily', check=False)
    m.on_stud('33320', col('33320', GREEN, BRIGHT_GREEN), x + w - 1, y + 2, z, 200, note=note + ' frog',
              check=False)
    held.add((x, z + d - 1))
    lib2.fill(m, cells - held, y + 1, lambda r: TRANS_CLEAR if r.random() < 0.5 else TRANS_LIGHT_BLUE, rng, 'tile',
              note=note + ' water')
    return {'top': y + 2}


# ---------------------------------------------------------------------------------------------------------------
# Demos: each helper alone on a plate, the file the audit and the pictures are made from

def _demo(name, w, d, fn) -> Model:
    m = Model(name)
    base_plate(m, 0, 0, 0, w, d, DBG if (w, d) != (6, 16) else DBG)
    fn(m, random.Random(len(name)))
    return m


def demo_masonry() -> Model:
    return _demo('masonry wall', 12, 4, lambda m, r: masonry_wall(m, 0, 1, 1, 12, 4, r))


def demo_band() -> Model:
    def f(m, r):
        for k in range(2):
            lib2.run(m, lib2.BRICK1, TAN, 0, 1 + 3 * k, 1, 12, 'x', r, note='wall')
        bracket_band(m, 0, 7, 1, 12, r, pattern='mixed', tiles=((WHITE, 2), (TAN, 1)))
        lib2.run(m, lib2.BRICK1, TAN, 0, 8, 1, 12, 'x', r, note='wall')
    return _demo('bracket band', 12, 4, f)


def demo_window() -> Model:
    def f(m, r):
        dressed_window(m, 0, 1, 1, r, '2x2')
        dressed_window(m, 4, 1, 1, r, 'round', frame=WHITE, glass=WHITE)
        dressed_window(m, 8, 1, 1, r, '2x3')
        dressed_window(m, 12, 1, 1, r, 'casement', frame=REDDISH_BROWN, glass=BLACK)
    return _demo('dressed windows', 16, 6, f)


def demo_wash() -> Model:
    return _demo('wash corner', 4, 8, lambda m, r: wash_corner(m, 1, 1, 1, r))


def demo_screen() -> Model:
    return _demo('screen wall', 12, 4, lambda m, r: screen_wall(m, 0, 1, 1, 2, r, open_bay=0))


def demo_railing() -> Model:
    return _demo('clip railing', 10, 4, lambda m, r: clip_railing(m, 0, 1, 1, 2, r))


def demo_deck() -> Model:
    return _demo('jumper deck', 10, 6, lambda m, r: jumper_deck(m, 0, 1, 0, 9, 6, r))


def demo_lantern() -> Model:
    def f(m, r):
        stone_lantern(m, 1, 1, 1)
        turntable_post(m, 4, 1, 3)
    return _demo('stone lanterns', 6, 6, f)


def demo_foliage() -> Model:
    return _demo('foliage cluster', 6, 6, lambda m, r: foliage_cluster(m, 1, 1, 1, r))


def demo_stones() -> Model:
    cells = [(0, 0, 'round2'), (2, 1, 'corner'), (4, 0, 'tri'), (6, 1, 'l'), (8, 0, 'big'), (0, 3, 'pair'),
             (2, 3, 'quarter'), (3, 3, 'end'), (4, 3, 'dot'), (6, 3, 'bamboo'), (9, 3, 'cut3'), (0, 4, 'cut2'),
             (2, 4, 'wingl'), (4, 4, 'wingr')]
    return _demo('stepping stones', 12, 6, lambda m, r: stepping_stones(m, cells, 1, r))


def demo_rim() -> Model:
    def f(m, r):
        rounded_rim(m, 0, 1, 0, 12, r)
        koi_pond(m, 0, 1, 2, 12, 4, r)
    return _demo('rounded rim and koi pond', 12, 6, f)


def demo_gate() -> Model:
    return _demo('torii gate', 8, 4, lambda m, r: torii_gate(m, 1, 1, 1, r))


def demo_shelf() -> Model:
    return _demo('changing shelf', 8, 6, lambda m, r: changing_shelf(m, 0, 1, 0, r))


def demo_spout() -> Model:
    return _demo('water spout', 4, 4, lambda m, r: water_spout(m, 1, 1, 0, r))


def demo_shrine() -> Model:
    return _demo('hip shrine', 6, 6, lambda m, r: hip_shrine(m, 1, 1, 1, r))


def demo_turned() -> Model:
    """The rim and the railing laid facing each of the other three ways (turned)."""
    def f(m, r):
        turned(m, 1, 0, 1, 0, rounded_rim, 6, r)
        turned(m, 2, 2, 1, 6, rounded_rim, 6, r)
        turned(m, 3, 6, 1, 0, clip_railing, 1, r)
    return _demo('turned', 8, 8, f)


DEMOS = {'masonry': demo_masonry, 'band': demo_band, 'window': demo_window, 'screen': demo_screen,
         'railing': demo_railing, 'deck': demo_deck, 'lantern': demo_lantern, 'foliage': demo_foliage,
         'stones': demo_stones, 'rim': demo_rim, 'gate': demo_gate, 'shelf': demo_shelf, 'spout': demo_spout,
         'shrine': demo_shrine, 'turned': demo_turned, 'wash': demo_wash}


# -- yard furniture (showcase13's signal box: shapes from a building's own things, kept calm) ----------------------

def fire_buckets(m: Model, x: int, y: float, z: int, n: int = 2, note='fire bucket') -> None:
    """n red buckets in a row along z, a stud apart: their rims are wider than a stud (side by side they ran into
    each other), and without a handle (95344 on its 10251 offset rested on nothing in the audit)."""
    for k in range(n):
        m.add('95343', RED, x, y, z + 2 * k, note=note)


def coal_bunker(m: Model, x: int, y: float, z: int, note='coal bunker') -> None:
    """A low bunker along x at (x .. x + 1, z .. z + 2): two concrete panels facing each other across the coal, a
    jumper's single stud its lump."""
    m.add('4865b', DBG, x, y, z, 0, note=note)
    m.add('3794b', BLACK, x, y, z + 1, 0, note='coal')
    m.add('4865a', DBG, x, y, z + 2, 2, note=note)


def telegraph_pole(m: Model, x: int, y: float, z: int, note='telegraph pole') -> None:
    """A pole on a jumper across z's line between cells z - 1 and z (so it crosses that line itself: a pole a row
    off a building's wall stood alone against it, an 18-plate seam), two 1 x 1 x 6 round bricks, a crossarm along z
    and a white insulator at each end, 38 plates tall."""
    m.add('15573', DBG, x, y, z - 1, 1, note=note + ' foot')
    m.add('43888', REDDISH_BROWN, x, y + 1, z - 0.5, note=note)
    m.add('43888', REDDISH_BROWN, x, y + 19, z - 0.5, note=note)
    m.add('3710', REDDISH_BROWN, x, y + 37, z - 1.5, 1, note='telegraph crossarm')
    for zz in (z - 1.5, z + 1.5):
        m.add('15470', WHITE, x, y + 38, zz, note='telegraph insulator')


def potted_plant(m: Model, x: int, y: float, z: int, colour=GREEN, note='plant') -> None:
    """Leaves (a round plate with three leaves) on a terracotta round brick, the leaves high enough to clear the
    tiles round it. Keep it a stud off a plinth's water table: big-leaved plants ran into it, tall grass stems held a
    column alone against the wall (a seam), and flower plates' tabs ran into the tiles beside them."""
    m.add('3062b', REDDISH_BROWN, x, y, z, note=note + ' pot')
    m.add('32607', colour, x, y + 3, z, note=note)


def main(argv: list[str]) -> int:
    out = Path(argv[0])
    out.mkdir(parents=True, exist_ok=True)
    names = argv[1:] or list(DEMOS)
    for name in names:
        m = DEMOS[name]()
        f = m.write_ldr(out / f'{name}.ldr', m.name)
        fl = m.floating()
        shapes = len({p['part'] for p in m.parts})
        print(f'{name}: {m.count()} parts, {shapes} shapes, {len(m.problems)} problems, {len(fl)} floating -> {f}')
        for p in m.problems[:8]:
            print('   ', p)
        for i in fl[:8]:
            print('    floating?', m.parts[i]['part'], m.parts[i]['note'], m.parts[i]['lo'])
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
