"""fjord: the home the longship runs to (viking5s). The base's outline and the headland at one end of it.

"Running home on the wind" shows the home: at one end of the base a rocky point of dark and light bluish grey,
mossed, with a fir or two, rising over the water lower than the masthead. On it a carved rune stone, and a beacon
fire (trans orange flames over trans yellow embers in a ring of stones) with a watchman beside it, his horn raised,
welcoming the ship. A small timber landing stage stands at the waterline below the point.

- **The outline** (`plan`): one rectangle, the sea's run on past one end to the point's (viking5: a lobe of its own
  on the far side read as "an L-shaped spur", an add-on), its four corners rounded at 4 studs (`CORNER_R`), never a
  staircase. `viking_ship.sea` lays the base and the water on it; this module says where the land, the stage's
  posts and the corners are.
  It lies ahead of the bow (`END`): from the Hero the ship runs toward it and it stands clear of the hull; behind
  the stern the stern scroll hid it and the beacon did not show (viking5s's two small renders).
- **The rock** (`rock`, `tie`): `lib2.rockwork` over a heightmap of lumps (the peak at the back, a shoulder toward
  the ship carrying the beacon, a knoll by the stage), each course a brick of dark and light bluish grey ringed in
  slopes, its top mossed; each spot something stands on is a flat pad, its own cells left as studs (`bare`). Its
  courses' middles are laid again bonded, and each line still left open for two courses is tied by a brick across
  it in place of two edge pieces, until the app's seam rule (`signalbox.seams`) finds none.
- **The firs** (`fir`): dark green, full (viking5: "fuller, tiers every two plates"): a trunk, then a tier every two
  plates of three or four leaf plates fanned round it, narrowing to a cone's tip.
- **The rune stone** (viking5: "red bars on grey"): a tall slab of dark bluish grey, four studs wide and two deep,
  its top an arch of two curved bricks; on its face side-stud bricks carry a band of small dark tan round and
  quarter round tiles, the carved runes running up, over and down it.
- **The beacon**: a ring of round dark grey plates round trans yellow round bricks (the embers), each with a trans
  orange triple flame in its hollow stud.
- **The watchman**: `longship.crewman`'s figure, his left arm raised high with a tan horn in his hand.
- **The landing stage**: dark brown posts from the base through the water, a reddish brown beam on each pair, and
  dark tan planks across.
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402
import longship as ls  # noqa: E402

# the sea round the ship (cells x0 <= x < x1, z0 <= z < z1; its hull x -34..33, z -6..5; the dragon's head reaches
# x 42, the stern scroll x -38), before the headland's end
SEA = (-40, 43, -16, 19)
CORNER_R = 4
# the headland, in (u, z): u studs outward from the sea's end (u 0 the first cell past it), z across. (viking5s laid
# it on a lobe of its own past the far corner, z 0..24: an L-shaped spur the lead read as an add-on. The base is now
# one rectangle, the sea's run on to the headland's end, every corner rounded: the rock stands in the far corner of
# that end, DZ studs nearer the ship than the lobe had it, and meets the outline on two sides)
LOBE_U = (-4, 14)
DZ = -5
END = 'bow'                  # ahead of the bow: the ship runs toward it (viking5s's two small renders)


def world_x(u: int, end: str) -> int:
    """The cell's x for u studs out from the end (u 0: the first cell past the sea's)."""
    return SEA[0] - 1 - u if end == 'stern' else SEA[1] + u


def _rects(end: str) -> list:
    """The base: one rectangle, the sea's and the headland's end."""
    xs = [world_x(u, end) for u in (LOBE_U[0], LOBE_U[1] - 1)] + [SEA[0], SEA[1] - 1]
    return [(min(xs), max(xs) + 1, SEA[2], SEA[3])]


MAIN = _rects(END)[0]


def corners(cells: set) -> list:
    """The convex corners of an outline made of rectangles, each rounded at CORNER_R: (block cells, centre (LDU
    lattice point, x and z), the quadrant (dx, dz) the block lies in from the centre)."""
    out = []
    R = CORNER_R
    for (x, z) in sorted(cells):
        for dx, dz in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            # (x, z) is the corner cell when its neighbours outward on both axes are outside
            if (x + dx, z) in cells or (x, z + dz) in cells or (x + dx, z + dz) in cells:
                continue
            block = {(x - dx * i, z - dz * k) for i in range(R) for k in range(R)}
            if not block <= cells:
                continue
            # the edges run on straight from the block: the cells beside it outward are outside on both sides
            if any((x + dx, z - dz * k) in cells for k in range(R)) or \
                    any((x - dx * i, z + dz) in cells for i in range(R)):
                continue
            # the round's centre: the block's inner corner (the lattice point R studs in from the outer corner);
            # the corner cell itself lies wholly past the round (its nearest point 4.24 studs from the centre)
            ox = x + 1 - R if dx > 0 else x + R
            oz = z + 1 - R if dz > 0 else z + R
            out.append((block, (ox * STUD, oz * STUD), (dx, dz), (x, z)))
    return out


def plan(end: str | None = None, seed: int = 23) -> dict:
    """The base's cells, its rounded corners, the headland's heightmap (cell -> layers of rock), the cells left as
    studs for what stands on the rock, the landing stage's posts, and where each piece goes. end: 'stern' or
    'bow' (END when None). seed: the rock's noise (with the sea a row wider, 19's rock kept a line at the rune
    stone's back open six plates that no tie could close; 23's ties close every one)."""
    end = end or END
    cells = set()
    for (x0, x1, z0, z1) in _rects(end):
        cells |= {(x, z) for x in range(x0, x1) for z in range(z0, z1)}
    rounds = corners(cells)
    for r in rounds:                                     # the block's outer corner cell lies past the round
        cells.discard(r[3])
    rng = random.Random(seed)
    W = lambda u: world_x(u, end)                     # noqa: E731
    # lumps in (u, z): (u, z, radius, layers): the peak, the beacon's shoulder, the small fir's, two knolls in front
    lumps = [(u, z + DZ, r, h) for (u, z, r, h) in ((7.0, 19.0, 7.2, 11.4), (2.5, 13.8, 4.8, 7.8),
                                                    (12.5, 13.0, 4.2, 6.4), (7.5, 8.5, 3.0, 3.4),
                                                    (10.0, 4.8, 3.4, 2.6))]
    H = {}
    for u in range(LOBE_U[0], LOBE_U[1]):
        for z in range(SEA[2], SEA[3]):
            c = (W(u), z)
            if c not in cells:
                continue
            v = 0.0
            for (lu, lz, r, h) in lumps:
                d = math.hypot((u + 0.5 - lu) * 0.95, z + 0.5 - lz)
                v = max(v, h * (1.0 - (d / r) ** 2) if d < r else 0.0)
            v += rng.uniform(-0.3, 0.3)
            n = int(round(v))
            if n > 0:
                H[c] = n
    # what stands on the rock, each on a flat top of its own (studs, no moss): (u, z) low corner, size, layers. The
    # beacon and the watchman a stud further back than viking5s set them: its flames leaned out over the stud column
    # the ship's starboard shroud ends in, and held a line between the two that nothing crossed for six plates
    # (check_design's seam); the watchman a stud clear of the flames still (beside them, one passed 1.3 into his arm)
    spots = {'fir': ((6, 19), (2, 2), 11), 'fir2': ((12, 14), (2, 2), 6),
             'beacon': ((2, 13), (2, 2), 7), 'watchman': ((2, 16), (1, 2), 7),
             'rune stone': STONE_SPOT}                   # in its turf by the beacon, its face to the sea
    place = {}
    bare = set()
    for name, ((u0, z0), (wu, wz), h) in spots.items():
        cs = {(W(u0 + i), z0 + DZ + k) for i in range(wu) for k in range(wz)}
        # a pad a stud round it at its height: rockwork lays a course only on studs the course below left, and a
        # slope's low end under a spot's edge left the rune stone's course out (it stood on a slope, the audit)
        pad = {(x + a, z + b) for (x, z) in cs for a in (-1, 0, 1) for b in (-1, 0, 1)} & cells
        for c in pad:
            if H.get(c, 0) < h:
                H[c] = h
        for c in cs:
            H[c] = h
        bare |= cs
        if name.startswith('fir'):
            # studs round a trunk's foot, no moss: a moss tile or tuft against it holds the next cell for the
            # trunk's first courses with nothing across (a seam)
            bare |= {c for c in pad if H[c] == h}
        place[name] = (min(c[0] for c in cs), min(c[1] for c in cs), h)
    # nothing on a spot's rim rises over it within the fir's reach (its lowest fronds 9 plates over its foot, a
    # 6 x 5 leaf turned an eighth reaching 4.1 studs from the stem: the peak's slopes met the small fir's at 4.5)
    for name in ('fir', 'fir2'):
        x, z, h = place[name]
        for c in list(H):
            if max(abs(c[0] - x - 0.5), abs(c[1] - z - 0.5)) <= 5.5 and c not in bare:
                H[c] = min(H[c], h + 2)
    # the landing stage: posts in two rows along the shore, out from the foot (u, z)
    stage = [(W(u), z) for u in (2, 5) for z in (1, 4)]
    for c in stage:
        H.pop(c, None)
    deck = {(W(u), z) for u in range(1, 7) for z in range(1, 5)}
    for r in rounds:                                     # a rounded corner is water: square rock would stand out
        for c in r[0]:
            H.pop(c, None)
    for c in deck:
        H.pop(c, None)
    # a pool the rock closes round is rock too (low): water reached from nowhere would read as a hull to the sea
    seen, todo = set(), [c for c in cells if c not in H and any((c[0] + a, c[1] + b) not in cells
                                                                 for a, b in lib2.NB4)]
    while todo:
        c = todo.pop()
        if c in seen or c in H or c not in cells:
            continue
        seen.add(c)
        todo += [(c[0] + a, c[1] + b) for a, b in lib2.NB4]
    for c in cells - seen - set(H) - set(stage):
        H[c] = 1
    return {'end': end, 'cells': cells, 'rounds': rounds, 'H': H, 'bare': bare, 'place': place,
            'posts': set(stage), 'deck': deck, 'seed': seed}


# -- the pieces ------------------------------------------------------------------------------------------------------
STONE = lib2.DBG            # (light grey with dark red square tiles read as a red and white striped post)
# viking5's stone, six courses of 2 x 4 bricks and side studs with round tan marks on them, read in b22's headland as
# "a grey control panel with tan buttons" (the lead, vikingrest). Now a standing stone in its turf by the beacon,
# over the landing stage. Its face plates stood on edge on the side studs of a core of 1 x 4 bricks behind them,
# the left half two rows lower than the right (one shoulder high, an outline no rectangle), tiled all over in mixed
# greys and sizes (no stud shows), its runes three short grooves (grille tiles) stepping across it. No band: a dark
# red band round the whole face read as a picture frame (b7 to b15), a reddish brown one up its high edge and over
# the head as a pipe or a hook (b19, the lead). On each half a curved slope falling away from the middle; under it a
# plinth a stud wider each side; out of its sides, behind the face, ribs of the core ending in slopes (its rough
# sides).
# check_design reads a line no part crosses for six plates as a seam: the face's plates and its core stand in two
# rows, so the ribs' corner plates cross between them every five plates.
# The spot: (u, z) low corner, size, layers; the stone on its middle four studs of the second and third rows, turf
# in front, the rock behind. In front of the beacon and low: a stud right of it or two layers up, the small fir's
# lowest leaves reached into the stone's head (lib2's overlap); a stud left, the rib's plate into the beacon's flame.
STONE_SPOT = ((4, 10), (6, 3), 2)
PANEL = (4, 8)                    # the face's studs across and up, at its highest
SHOULDER = 6                      # the face's left half stops two rows lower: its outline no clean rectangle
GROOVE = '2412b'                  # a grille tile: a carved line of runes (more than three read as a radiator, b15)
# the face's tiles, (i, j, part, spin, colour): the stone's greys in mixed sizes, joints broken, two light chips, the
# grooves stepping up across it (black 1 x 1s on the face read as holes, b18). Spin 0 lays a tile across, 1 up.
FACE_TILES = ((0, 0, '3069b', 0, STONE), (2, 0, '3069b', 0, STONE), (0, 1, '3070b', 0, lib2.LBG),
              (1, 1, '3069b', 0, STONE), (3, 1, '3070b', 0, STONE), (0, 2, '3069b', 1, STONE),
              (1, 2, GROOVE, 0, STONE), (3, 2, '3069b', 1, STONE), (1, 3, '3070b', 0, STONE),
              (2, 3, '3070b', 0, STONE), (0, 4, GROOVE, 0, STONE), (2, 4, '3070b', 0, STONE),
              (3, 4, '3070b', 0, lib2.LBG), (0, 5, '3069b', 0, STONE), (2, 5, '3070b', 0, STONE),
              (3, 5, '3070b', 0, STONE), (2, 6, GROOVE, 0, STONE))
HEAD_ROUND = ((3, 7, (1, 1)), (2, 7, (-1, 1)))   # quarter rounds over the head, (i, j, the round corner's way)
PROUD = (2, 6)                                   # the groove that stands a plate proud (rune_stone: the seams)
TURF = (lib2.OLIVE_GREEN, lib2.SAND_GREEN)
EMBERS = lib2.TRANS_YELLOW
FLAME = 57                  # trans orange
FLAME2 = 38                 # trans neon orange
POST, BEAM, PLANK = lib2.DARK_BROWN, lib2.REDDISH_BROWN, lib2.DARK_TAN
PLANKS = (lib2.DARK_TAN, lib2.REDDISH_BROWN)          # the boards' two woods, by turns (medium nougat lit orange)
PLANK_SPLIT = {6: (2, 4)}                             # a board in two, its joint over the first beam (u 2)
STAGE_DECK_Y = 6            # plates: the posts two bricks from the base's top (y 0), the water's top at 3
WATCHMAN = next(c for c in ls.CREW if c['job'] == 'watchman')     # (crewfigs: cloaked, scarred, his spear)
SPEAR = ('4497', 315)       # iron: a horn in his raised hand read as the horned-helmet Viking (vikingfigs' brief)
# the rock's shades, darker than lib2.ROCK's (its light grey, a third of the rock, lit near white in the Hero: with
# the surf at its foot it read as snow)
# vikingrest (the lead): "the rocks varied in two or three greys with a little moss (sand green, olive)"; the dark
# tan read as tan buttons. Black is the third grey (the deep one), the light grey kept a sixth (viking5: a third read
# as snow beside the surf)
ROCK = ((lib2.DBG, 12), (lib2.LBG, 4), (lib2.BLACK, 2), (lib2.SAND_GREEN, 2), (lib2.OLIVE_GREEN, 1))


# The firs' tiers, foot to top: (leaf, leaves a tier). viking5s used lib2.conifer's fir (a round brick of stem
# between tiers of one or two leaves): the lead read it as sparse. Now a tier every two plates of stem, three or
# four leaves a tier turned a quarter apart and the whole tier an eighth from the one under it, so the fronds
# interleave; the big leaves low, the 4 x 3s over them, the three-leaf plates near the top: a narrowing cone.
FIR = (('2417', 4), ('2417', 4), ('2417', 3), ('2423', 4), ('2423', 3), ('2423', 3), ('32607', 3), ('32607', 2))
FIR_SMALL = (('2417', 4), ('2417', 3), ('2423', 4), ('2423', 3), ('32607', 3), ('32607', 2))
FIR_FOOT = 2                # bricks of trunk under the jumper: the lowest fronds clear the rock round the foot


def fir(m: Model, x: int, y: int, z: int, seed: int, tiers=FIR) -> int:
    """A fir with its 2 x 2 trunk on cells (x, z) to (x + 1, z + 1) at y plates: FIR_FOOT 2 x 2 bricks, a jumper
    (its centre stud the stem's axis), then each tier two round plates of stem and its leaves stacked on the stem's
    stud, all dark green, a cone at the tip. Returns the top (plates)."""
    rng = random.Random(seed)
    h = y
    for _ in range(FIR_FOOT):
        # round (viking5's critics: square 2 x 2 bricks read as "square brown boxes wider than their trunks")
        m.add('3941', lib2.REDDISH_BROWN, x, h, z, 0, note='trunk')
        h += 3
    m.add('87580', lib2.REDDISH_BROWN, x, h, z, 0, note='fir collar')
    h += 1
    turn = rng.randrange(8)
    for n, (leaf, k) in enumerate(tiers):
        for _ in range(2):
            m.on_stud('6141', lib2.REDDISH_BROWN, x + 0.5, h, z + 0.5, note='fir stem')
            h += 1
        turn = (turn + rng.choice((1, 3))) % 8
        for j in range(k):
            m.on_stud(leaf, lib2.DARK_GREEN, x + 0.5, h, z + 0.5, 45 * ((turn + 2 * j) % 8), note=f'fir branch {n}')
            h += 1
    m.add('59900', lib2.DARK_GREEN, x + 0.5, h, z + 0.5, note='fir tip')     # (4589 is not made in dark green)
    return h + 3


def _round_spin(face: str, out: tuple) -> int:
    """The spin that turns a quarter round tile on a face's studs so its round corner points out (dx, dy)."""
    for s in range(4):
        M = lib2.mul(lib2._spin(face, s), lib2.FACE[face])
        v = lib2.apply(M, (1.0, 0.0, 1.0))
        if (round(v[0]) > 0) == (out[0] > 0) and (round(v[1]) > 0) == (out[1] > 0):
            return s
    return 0


def rune_stone(m: Model, x: int, y: int, z: int) -> None:
    """The rune stone on the spot's cells (x, z) to (x + 5, z + 2) at y plates, its face -z: a turf tile in front;
    on the next two rows a 2 x 6 brick, the plinth; on it a 1 x 4 tile under the face's foot, a 1 x 2 brick and
    tile across each of the plinth's ends, and the core on the third row (x + 1 .. x + 4): a 1 x 4 brick, then four
    courses of a 1 x 4 brick with side studs on the face, two plates between them, so the side studs stand two face
    rows apart (40 LDU). Each pair of plates a rib: a 1 x 6 under the core's 1 x 4, on its ends 1 x 2s reaching
    round into the face's row, slopes on them falling away. Over the third course the right half rises on, 1 x 2
    wide. The face, plates on edge on the side studs over the second row (a 2 x 6 left, a 2 x 8 right),
    from the tile's top to the core's; on them the greys and the grooves; on each half's top a 2 x 2 curved slope,
    the head, reaching over the face's top edge."""
    a, b = z + 1, z + 2                                  # the face's row, the core's
    rng = random.Random(x * 31 + z)
    m.add('6636', rng.choice(TURF), x, y, z, 0, note='rune stone turf')
    m.add('2456', STONE, x, y, a, 0, note='rune stone plinth')
    m.add('2431', STONE, x + 1, y + 3, a, 0, note='rune stone')                # under the face's foot
    for i in (x, x + 5):                       # at the plinth's ends a brick and a tile across the two rows
        m.add('3004', STONE, i, y + 3, a, 1, note='rune stone side')
        m.add('3069b', STONE, i, y + 6, a, 1, note='rune stone side')
    m.add('3010', STONE, x + 1, y + 3, b, 0, note='rune stone')
    yy = y + 6
    for k in range(PANEL[1] // 2 - 1):
        if k:                                  # a rib: a 1 x 6 under the core's 1 x 4, 1 x 2s across its ends
            m.add('3666', STONE, x, yy, b, 0, note='rune stone rib')
            m.add('3710', STONE, x + 1, yy + 1, b, 0, note='rune stone')
            for i, rot in ((x, 3), (x + 5, 1)):
                m.add('3023b', STONE, i, yy + 1, a, 1, note='rune stone rib')
                for k2 in (a, b):                                              # sloping down and out
                    m.add('54200', STONE, i, yy + 2, k2, rot, note='rune stone side')
            yy += 2
        m.add('30414', STONE, x + 1, yy, b, 2, note='rune stone')            # its studs -z (at rot 0, +z)
        yy += 3
    low = yy                                             # the left shoulder's top (plates)
    # the right half rises on: its rib (a 1 x 3 out to the side, its end a 1 x 2 across, tiled: slopes there stood
    # in the small fir's lowest leaves), a 1 x 2 plate, a 1 x 2 brick
    m.add('3623', STONE, x + 3, yy, b, 0, note='rune stone rib')
    m.add('3023b', STONE, x + 3, yy + 1, b, 0, note='rune stone')
    m.add('3023b', STONE, x + 5, yy + 1, a, 1, note='rune stone rib')
    m.add('3069b', STONE, x + 5, yy + 2, a, 1, note='rune stone side')
    m.add('3004', STONE, x + 3, yy + 2, b, 0, note='rune stone')
    top = yy + 5                                         # the core's top (plates): the face's top too
    y0 = (y + 4) * PLATE                                 # the face's foot: on the tile's top
    zp = b * STUD                                        # the face's back: the core's front
    H = PANEL[1]
    # the face: plates on edge, a 2 x 6 and a 2 x 8, one deep, its tiles in the face's row. Two deep, the tiles stood
    # 4 LDU into the turf's row all the way up, and the app's check_design found nothing crossing the line in front
    # of it for 9 plates (b15); one deep, signalbox found the line between, the shroud's box holding the turf's row
    # (b20). So the top groove alone stands a plate proud, on a 1 x 2 plate: three plates across the line between.
    m.add_face(lib2.PLATE2[SHOULDER], STONE, '-z', ((x + 1) * STUD, y0, zp - PLATE), spin=1, note='rune stone')
    m.add_face(lib2.PLATE2[H], STONE, '-z', ((x + 3) * STUD, y0, zp - PLATE), spin=1, note='rune stone')
    assert abs(y0 + H * STUD - top * PLATE) < 0.01 and abs(y0 + SHOULDER * STUD - low * PLATE) < 0.01, \
        'the face reaches the core\'s top'
    zt = zp - 2 * PLATE

    def tile(part, i, j, colour, spin, note, out=0.0):
        m.add_face(part, colour, '-z', ((x + 1 + i) * STUD, y0 + j * STUD, zt - out), spin=spin, note=note)

    for i, j, part, spin, colour in FACE_TILES:
        out = PLATE if (i, j) == PROUD else 0.0
        if out:
            tile('3023b', i, j, STONE, spin, 'rune stone', 0.0)
        tile(part, i, j, colour, spin, 'rune stone runes' if part == GROOVE else 'rune stone face', out)
    for i, j, out in HEAD_ROUND:
        tile('25269', i, j, STONE, _round_spin('-z', out), 'rune stone face')
    # the head: a curved slope over each half, the left a shoulder lower, both falling away from the middle
    m.add('15068', STONE, x + 1, low, a, 3, note='rune stone top')
    m.add('15068', STONE, x + 3, top, a, 1, note='rune stone top')


def beacon(m: Model, x: int, y: int, z: int) -> None:
    """The beacon on cells (x, z) to (x + 1, z + 1) at y: a 2 x 2 plate, round dark grey stones at two corners,
    embers (trans yellow round bricks) at the other two, a flame in each ember's hollow stud."""
    m.add('3022', lib2.DBG, x, y, z, 0, note='beacon hearth')
    for (i, k) in ((0, 0), (1, 1)):
        m.add('3062b', EMBERS, x + i, y + 1, z + k, 0, note='beacon embers')
    for (i, k) in ((1, 0), (0, 1)):
        m.add('6141', lib2.DBG, x + i, y + 1, z + k, 0, note='beacon stones')
        m.add('3062b', EMBERS, x + i, y + 2, z + k, 0, note='beacon embers')
    # a flame in each ember's hollow stud: 64647's bar (its origin at the stud's top, the bar 6 down) in the bore,
    # its plume leaning toward -z (its own lean at no turn), away from the watchman on the +z side: a turn of more
    # than about 60 degrees put it into his arm (the audit)
    embers = [p for p in m.parts if p['note'] == 'beacon embers' and x * STUD <= p['lo'][0] < (x + 2) * STUD
              and z * STUD <= p['lo'][2] < (z + 2) * STUD]
    for p in embers:
        i, k = round(p['lo'][0] / STUD) - x, round(p['lo'][2] / STUD) - z
        cx, cz = (p['lo'][0] + p['hi'][0]) / 2, (p['lo'][2] + p['hi'][2]) / 2
        m.add_at('64647', FLAME if (i + k) % 2 else FLAME2, (cx, p['hi'][1], cz),
                 lib2.yaw((-35.0, 20.0, -15.0, 40.0)[2 * k + i]), note='beacon flame', check=False)


def watchman(m: Model, x: int, y: int, z: int, rot: int) -> list:
    """The watchman on cells (x, z), (x + 1, z) (rot even) at y, facing rot as longship.crewman, his spear upright in
    his left hand (4497's shaft on the grip's axis, the blade up, its foot clear of the rock)."""
    idx = ls.crewman(m, x, y, z, rot, WATCHMAN, note='watchman')
    # the left arm's hand, as crewman lays it (no wrist turn): its grip and the grip's axis, in LDraw's frame
    _, _, at, Mw = ls.arm(1, WATCHMAN['raise'][0])
    import lorry
    grip = tuple(at[i] + v for i, v in enumerate(lib2.apply(Mw, lorry.GRIP_AT)))
    ax = ls._unit(lib2.apply(Mw, lorry.GRIP_AXIS))
    run = ax if ax[1] > 0 else tuple(-v for v in ax)     # the shaft's +y runs down (LDraw): the blade (its -y) up
    c0 = ls._unit(ls._cross(run, (0.0, 0.0, 1.0)))
    cols = (c0, run, ls._cross(c0, run))
    # 4497 runs y -48 (the blade's tip) to 98 (its foot): his grip (about 48 over his feet) SPEAR_HOLD down it, so
    # its foot stands clear of the rock and its blade over his helmet
    o = tuple(grip[i] - SPEAR_HOLD * run[i] for i in range(3))
    mat = tuple(cols[j][i] for i in range(3) for j in range(3))
    O, M = lib2.from_ldraw(o, mat)
    Ry = lib2.rot_y(rot)
    w = lib2.apply(Ry, O)
    feet = ls.stand_at(x, y, z, rot)
    idx.append(m.add_at(SPEAR[0], SPEAR[1], tuple(feet[i] + w[i] for i in range(3)), lib2.mul(Ry, M),
                        note='watchman: spear', check=False))
    return idx


SPEAR_HOLD = 62.0           # LDU from the spear's origin down its shaft to his grip


def stage(m: Model, pl: dict) -> None:
    """The landing stage: posts (two round bricks each) from the base's top, a beam across each row of posts, tile
    planks across the beams; on the sea's side a beam along the posts' row instead, the posts standing on through
    the boards as bollards."""
    posts = sorted(pl['posts'])
    for (x, z) in posts:
        for k in range(2):
            m.add('3062b', POST, x, 3 * k, z, 0, note='landing stage post')
    xs = sorted({c[0] for c in posts})
    zs = sorted({c[1] for c in posts})
    x0, x1 = min(c[0] for c in pl['deck']), max(c[0] for c in pl['deck'])
    m.add(lib2.PLATE1[x1 - x0 + 1], BEAM, x0, STAGE_DECK_Y, zs[0], 0, note='landing stage beam')
    for x in xs:                                    # a beam along z over each row of posts behind it
        n = zs[-1] - zs[0]
        m.add(lib2.PLATE1[n] if n in lib2.PLATE1 else '3710', BEAM, x, STAGE_DECK_Y, zs[0] + 1, 1,
              note='landing stage beam')
    # boards in two woods by turns, every other one in two lengths with its joint over a beam, and the two posts on
    # the sea's side standing on up through the boards as bollards: one tan slab of tiles on two posts read as a
    # table on legs (vikingrest, b22's headland)
    bollards = {c for c in posts if c[1] == zs[0]}
    for k, z in enumerate(range(zs[0], zs[-1] + 1)):
        n = x1 - x0 + 1
        runs = [(x0, n)] if k % 2 == 0 or n not in PLANK_SPLIT else \
            [(x0 + sum(PLANK_SPLIT[n][:i]), r) for i, r in enumerate(PLANK_SPLIT[n])]
        for at, r in runs:
            for seg in lib2._segments([u for u in range(at, at + r) if (u, z) not in bollards]):
                m.add(lib2.TILE1[len(seg)], PLANKS[k % 2], seg[0], STAGE_DECK_Y + 1, z, 0,
                      note='landing stage planks')     # tiles: a deck of plates showed its studs
    for (x, z) in sorted(bollards):
        m.add('3062b', POST, x, STAGE_DECK_Y + 1, z, 0, note='landing stage post')
        m.add('98138', POST, x, STAGE_DECK_Y + 4, z, 0, note='landing stage post')


def _cells(p: dict) -> set:
    return {(x, z) for x in range(round(p['lo'][0] / STUD), round(p['hi'][0] / STUD))
            for z in range(round(p['lo'][2] / STUD), round(p['hi'][2] / STUD))}


def _course(p: dict):
    t = p['note'].split()
    return int(t[1]) if len(t) > 1 and t[0] == 'rock' and t[1].isdigit() else None


def rock(pl: dict) -> tuple:
    """lib2.rockwork over the plan's heightmap with its courses' middles bonded, as parts (part, colour, origin,
    M, note) not yet in a model, and rockwork's own answer. rockwork fills every course's middle from the back, long
    side along z, so on a tall rock the joints line up course on course: signalbox.seams found 8 to 14 lines nothing
    crosses for 6 to 18 plates on this 11-course rock, whatever the seed (a split the app's design check reports).
    Here each course's middle (its core bricks and the 1 x 1 blocks under bare studs) is laid again: first a 1 x 2
    header across every line between two of its cells, then the biggest bricks that fit. Its slopes, corners and
    moss are rockwork's own (`tie` mends the lines they leave open)."""
    g = Model('rock')
    out = lib2.rockwork(g, 0, 0, 0, 0, 0, seed=pl['seed'], colours=ROCK, heights=pl['H'], bare=pl['bare'])
    rng = random.Random(pl['seed'])
    plain = lambda p: _course(p) is not None and p['note'].endswith((' core', ' block'))   # noqa: E731
    cores = {}
    for p in g.parts:
        if plain(p):
            cores.setdefault(_course(p), set()).update(_cells(p))
    shade = lib2.mix(*ROCK)
    h = Model('rock core')
    for L, cells in sorted(cores.items()):
        left = set(cells)
        for a in ((0, 1) if L % 2 == 0 else (1, 0)):   # a 0: headers across the lines between x columns
            step = (int(a == 0), int(a == 1))
            for k in sorted({c[a] for c in cells}):
                pairs = [c for c in sorted(left) if c[a] == k and (c[0] - step[0], c[1] - step[1]) in left]
                if pairs:
                    c = pairs[len(pairs) // 2]
                    h.add('3004', shade(rng), c[0] - step[0], 3 * L, c[1] - step[1], 0 if a == 0 else 1,
                          note=f'rock {L} core')
                    left -= {c, (c[0] - step[0], c[1] - step[1])}
        lib2.fill(h, left, 3 * L, shade, rng, 'brick', note=f'rock {L} core', along='x' if L % 2 else 'z')
    parts = [p for p in h.parts] + [p for p in g.parts if not plain(p)]
    return [(p['part'], p['colour'], p['origin'], p['M'], p['note']) for p in parts], out


# rock parts `tie` may take out and lay again as one brick: bricks, slopes and double-convex corners (never a
# seat and its cheese slope, two parts in one cell, nor moss)
LOOSE = {'3005', '3004', '3622', '3010', '3003', '3002', '3001', '3040b', '3039', '4286', '3298', '3045'}
SLOPES = {'3040b', '3039', '4286', '3298'}
# rockwork's turns: the way each slope runs down (its low end), and each double-convex corner's outer corner
DOWN = {0: (0, 1), 1: (1, 0), 2: (0, -1), 3: (-1, 0)}
CORNER_OUT = {2: (-1, -1), 1: (1, -1), 0: (1, 1), 3: (-1, 1)}


def _studs(parts: list, L: int) -> set:
    """The cells course L's rock shows studs on: every cell of a brick (a cheese slope's seat is covered), a slope's
    cells farthest up it, a double-convex corner's inner cell."""
    out = set()
    for (part, colour, origin, M, note) in parts:
        if note.split()[:2] != ['rock', str(L)] or note.endswith(('seat', 'cheese')):
            continue
        q = Model('q')
        q.add_at(part, colour, origin, M, note, check=False)
        cells = _cells(q.parts[0])
        r = next((r for r in range(4) if all(abs(M[i][j] - lib2.rot_y(r)[i][j]) < 1e-6 for i in range(3)
                                              for j in range(3))), None)
        if part in SLOPES and r is not None:
            dx, dz = DOWN[r]
            up = min(dx * c[0] + dz * c[1] for c in cells)
            out |= {c for c in cells if dx * c[0] + dz * c[1] == up}
        elif part == '3045' and r is not None:
            dx, dz = CORNER_OUT[r]
            out |= {(min(c[0] * dx for c in cells) * dx, min(c[1] * dz for c in cells) * dz)}
        elif part not in SLOPES and part != '3045':
            out |= cells
    return out


def _crossed(groups: list) -> set:
    """The lines between stud columns (axis 0: between x columns, 1: z) some group of cells crosses."""
    return {(a, c[a]) for cs in groups for c in cs for a in (0, 1) if (c[0] - (a == 0), c[1] - (a == 1)) in cs}


def tie(parts: list, seam: tuple) -> bool:
    """Bond one line a seam (signalbox.seams: plates, 'x'|'z', line, first layer) leaves open: in a course of its
    run, two rock parts on either side of the line are laid again as bricks over the same cells, one of them
    across the line: one brick where their cells make a rectangle, else a 1 x 2 header across and the biggest
    bricks that fit the rest (a slope's face at the rock's edge becomes a brick's: a small ledge). True when one
    was tied."""
    n, ax, k, l0 = seam
    a = 0 if ax == 'x' else 1
    step = (int(a == 0), int(a == 1))
    found = []
    for L in range(max(1, l0 // 3), (l0 + n - 1) // 3 + 1):
        below = _studs(parts, L - 1)
        cell_of = {}
        for i, (part, colour, origin, M, note) in enumerate(parts):
            if part in LOOSE and note.split()[:2] == ['rock', str(L)]:
                q = Model('q')
                q.add_at(part, colour, origin, M, note, check=False)
                for c in _cells(q.parts[0]):
                    cell_of[c] = i
        for c in sorted(cell_of):
            d = (c[0] + step[0], c[1] + step[1])
            if c[a] != k - 1 or d not in cell_of or cell_of[c] == cell_of[d]:
                continue
            i, j = cell_of[c], cell_of[d]
            both = {e for e, w in cell_of.items() if w in (i, j)}
            q = Model('q')
            lib2.fill(q, both, 3 * L, parts[i][1], random.Random(0), 'brick', note=f'rock {L} tie')
            if len(q.parts) != 1:
                q = Model('q')
                q.add('3004', parts[i][1], c[0], 3 * L, c[1], 0 if a == 0 else 1, note=f'rock {L} tie')
                lib2.fill(q, both - {c, d}, 3 * L, parts[i][1], random.Random(0), 'brick', note=f'rock {L} tie')
            groups = {}
            for e, w in cell_of.items():
                groups.setdefault(w, set()).add(e)
            lost = _crossed([groups[i], groups[j]]) - _crossed([_cells(p) for p in q.parts])
            # each on a stud of the course under it, and no line the two crossed left uncrossed in the course
            if all(_cells(p) & below for p in q.parts) and not lost - _crossed(
                    [g for w, g in groups.items() if w not in (i, j)]):
                found.append((len(q.parts), L, c, (i, j), q.parts))
    if not found:
        return False
    _, _, _, (i, j), new = min(found, key=lambda f: f[:3])
    for w in sorted((i, j), reverse=True):
        parts.pop(w)
    parts += [(p['part'], p['colour'], p['origin'], p['M'], p['note']) for p in new]
    return True


def features(m: Model, pl: dict) -> None:
    """What stands on the rock and by it: the firs, the rune stone, the beacon, the watchman, the landing stage."""
    place = pl['place']
    x, z, h = place['fir']
    fir(m, x, 3 * h, z, pl['seed'])
    x, z, h = place['fir2']
    fir(m, x, 3 * h, z, pl['seed'] + 3, FIR_SMALL)
    x, z, h = place['rune stone']
    rune_stone(m, x, 3 * h, z)               # (the spot's low corner)
    x, z, h = place['beacon']
    beacon(m, x, 3 * h, z)
    x, z, h = place['watchman']
    watchman(m, x, 3 * h, z, 1 if pl['end'] == 'stern' else 3)     # facing the ship (rot 1: +x)
    stage(m, pl)


def build(m: Model, pl: dict) -> dict:
    """The headland on the base (its top at y 0): the rock, then what stands on it. The rock is tied until no line
    over the water is left open for two courses (below the water the sea's own plates cross every line). Returns
    counts."""
    import signalbox
    parts, out = rock(pl)
    ties = 0
    for _ in range(60):
        g = Model('headland')
        for p in parts:
            g.add_at(*p, check=False)
        features(g, pl)
        open_ = [s for s in signalbox.seams(g) if s[3] + s[0] - max(s[3], 3) >= signalbox.WORST_SEAM]
        if not open_ or not any(tie(parts, s) for s in open_):
            break
        ties += 1
    n0 = len(m.parts)
    for p in parts:
        m.add_at(*p)
    features(m, pl)
    return {'parts': len(m.parts) - n0, 'rock_top': max(pl['H'].values()), 'top': out['top'], 'ties': ties,
            'open': open_}
