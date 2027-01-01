"""drakkar: the longship's carved ends sculpted, not boarded (viking3).

viking2's whole ship ranked 7 of 8 among real 10K-supporter Ideas entries, and every judge and critic named the same
parts: "a blocky, stepped hull and a simple dragon head", the head "a horse", its snout "a staircase", the tail "a
square hook", the sail "a stiff board". Those were drawn as boards of plates on edge whose outline is a wedge
plate's slant or a stud's step, a stair at any scale. Here each is sculpted from curved slopes and inverted curves
the way strong fan builds carve them, each a module built alone (`python3 tools/designlib/drakkar.py OUT`):

- **The dragon's head and neck** (`dragon`): the head three studs wide, a long snout tapering in curved slopes, an
  open jaw with fangs, a brow over a gold eye, horns swept back. viking3's neck, studs-up courses each a stud
  ahead of the last, still read as a stair to every judge (ranked 7 of 8 again). viking4 builds it sideways
  (`sideways_neck`): a core of side-stud bricks, and on each side a skin of plates and tiles on edge whose outline
  is the parts' own curves (a quarter disc of nested round tiles at the nape, a plate with a quarter circle cut
  from it at the throat). The skull's back is rounded the same way (`_skull`). The old courses (`NECK`, `_neck`)
  now build only the sternpost (`TAIL_POST`). Judges still read viking4's as "a slab" under "a blocky head": the
  ship now carries viking5h's (`drakkar_head`): a neck of segments on click hinges and an open-jawed head;
  viking4's stays as `dragon4`.

Frame: lib2's (x studs along the ship, bow +x; y plates up; z studs across), each module drawn in its own frame
with its root at the origin and placed on the hull by `viking_ship`.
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
from drakkar_head import dragon  # noqa: E402  (the dragon the ship carries: viking5h's)

HULL = lib2.REDDISH_BROWN
GOLD = lib2.PEARL_GOLD
FANG = lib2.TAN

PLATES = {1: '3024', 2: '3023b', 3: '3623', 4: '3710', 6: '3666', 8: '3460'}
BRICKS = {1: '3005', 2: '3004', 3: '3622', 4: '3010', 6: '3009', 8: '3008'}
TILES = {1: '3070b', 2: '3069b', 3: '63864', 4: '2431', 6: '6636', 8: '4162'}


class Sculpt:
    """A lib2 Model in a module's own frame with 1-wide runs (studs along x) and parts by their body's low corner."""

    def __init__(self, name: str, rng: random.Random, colour=HULL):
        self.m = Model(name)
        self.rng = rng
        self.colour = colour

    def put(self, part: str, x: float, y: float, z: float, rot: int = 0, colour=None, note: str = '',
            check: bool = True) -> int:
        return self.m.add(part, self.colour if colour is None else colour, x, y, z, rot, note=note, check=check)

    def run(self, x0: int, x1: int, y: float, z: float = -0.5, table: dict = PLATES,
            avoid: set | frozenset = frozenset(), colour=None, note: str = '') -> set:
        """1-wide pieces along x from x0 to x1 (studs), their joints off avoid (absolute x). Returns the joints."""
        colour = self.colour if colour is None else colour
        sizes = [n for n, p in table.items() if lib2.made_in(p, colour)]
        joints, x = set(), x0
        for n in lib2.split(x1 - x0, sizes, self.rng, avoid={a - x0 for a in avoid if x0 < a < x1}):
            self.put(table[n], x, y, z, 0, colour, note)
            x += n
            joints.add(x)
        joints.discard(x1)
        return joints


# -- the dragon ---------------------------------------------------------------------------------------------------
def _segments(cells: set) -> list:
    """Sorted cells as runs (x0, x1)."""
    out, run = [], []
    for c in sorted(cells):
        if run and c != run[-1] + 1:
            out.append((run[0], run[-1] + 1))
            run = []
        run.append(c)
    if run:
        out.append((run[0], run[-1] + 1))
    return out


# The neck, course by course from the stem's top (y 0, its root studs at x 0 and 1; the cutwater's head stands
# ahead of them, x 2 to 3.6, to y 5): (y, plates, cells b..f-1, caps). The neck leans out of the cutwater as one
# band, a stud for every three plates at its throat and its nape alike, then stands for its last course, the
# throat drawing back under the jaw: an S. Caps (k: the course's plate the cap starts on):
# - ('inv', t, k): an inverted curve (24201) leaning the throat out a stud. Its foot (cell t) is a plate thick with
#   its stud a plate up, its lip (cell t + 1) two plates with its stud on top, the underside one curve from the foot
#   up to the lip's tip; so the plates over the foot reach over it, and the course over it holds the lip. A stud
#   under the foot runs 3.7 LDU into the curve (the audit): what stands under it is a tile.
# - ('tile', x, k): a 1 x 1 tile, the seat of an inverted curve's foot.
#   (Not an inverted 45 degree slope (3665b) for the curve and its seat: three plates, course on course a straight
#   throat, but the line between it and the course's one-stud run lies on the next course's line between its nape
#   and run, 6 plates nothing crosses: the seam check_design reports. A curve is round, it neither holds nor
#   bridges; viking3.)
# - ('slope', x): a 45 degree slope 2 x 1 (3040b, three plates) leaning the nape in a stud: its slope on cell x, its
#   stud on x + 1, its face looking back and up.
# - ('cheese', x, d, k): a 1 x 1 cheese slope (54200, two plates), its face looking forward and up (d 1: the throat
#   drawing back) or back and up (d -1).
NECK = [
    (0, 3, 0, 2, ()),                                                   # the root brick on the stem's two studs
    (3, 2, 0, 2, ()),
    (5, 2, 0, 4, (('inv', 2, 0),)),                                     # its foot on the cutwater's head
    (7, 3, 0, 5, (('slope', 0), ('tile', 3, 0), ('inv', 3, 1))),
    (10, 3, 1, 6, (('slope', 1), ('tile', 4, 0), ('inv', 4, 1))),
    (13, 3, 2, 7, (('slope', 2), ('tile', 5, 0), ('inv', 5, 1))),
    (16, 2, 3, 7, (('cheese', 6, 1, 0),)),                              # the throat draws back under the jaw
]


def _neck(s: Sculpt, courses: list = NECK) -> dict:
    below: set = set()
    top = 0
    for y, h, b, f, caps in courses:
        taken = {k: set() for k in range(h)}
        for cap in caps:
            kind = cap[0]
            if kind == 'inv':
                _, t, k0 = cap
                s.put('24201', t, y + k0, -0.5, 1, note='throat', check=False)   # foot at t, lip a stud on (+x)
                taken[k0] |= {t, t + 1}
                for k in range(k0):
                    taken[k].add(t + 1)                    # open under the lip: its curve shows
                for k in range(k0 + 1, h):
                    taken[k].add(t + 1)
            elif kind == 'tile':
                _, x, k = cap
                s.put('3070b', x, y + k, -0.5, 0, note='seat of a foot')
                taken[k].add(x)
            elif kind == 'slope':
                s.put('3040b', cap[1], y, -0.5, 3, note='nape')       # slope on x, stud on x + 1: looks back
                for k in range(h):
                    taken[k] |= {cap[1], cap[1] + 1}
            else:
                _, x, d, k0 = cap
                s.put('54200', x, y + k0, -0.5, 1 if d > 0 else 3, note='throat' if d > 0 else 'nape')
                for k in range(k0, k0 + 2):
                    taken[k].add(x)
        if h == 3 and not caps:
            below = s.run(b, f, y, table=BRICKS, avoid=below, note='neck')
        else:
            for k in range(h):
                joints: set = set()
                for x0, x1 in _segments(set(range(b, f)) - taken[k]):
                    joints |= s.run(x0, x1, y + k, avoid=below, note='neck') | {x0, x1}
                below = joints
        top = y + h
    return {'top': top}


COLS = (-1.5, -0.5, 0.5)       # the head's three columns (z of each one's low side)
HORN = ('87747', lib2.TAN)     # a curved horn on an open-studded round plate (85861), swept back


def across(s: Sculpt, x: int, y: float, part: str = '3623', colour=None, note: str = 'head') -> int:
    """A 1 x 3 plate across the head's three columns at x (studs), y (plates)."""
    return s.put(part, x, y, -1.5, 1, colour, note)


def eye(s: Sculpt, x: int, y: float, colour=GOLD) -> None:
    """A brick with a side stud in each side column, its stud out, a gold round tile on it."""
    for z, rot, face in ((0.5, 0, '+z'), (-1.5, 2, '-z')):
        s.put('87087', x, y, z, rot, note='eye socket')
        zf = (z + 1) * STUD if face == '+z' else z * STUD - PLATE
        s.m.add_face('98138', colour, face, (x * STUD, y * PLATE + 4, zf), note='eye')


def horn(s: Sculpt, x: int, y: float, z: float) -> None:
    """A round plate with an open stud at cell (x, z) on y, and in its stud a curved horn sweeping back (-x)."""
    s.put('85861', x, y, z, 0, HORN[1], note='horn root')
    # the horn's bar (10 LDU, down from its origin) in the open stud's bore (7 deep from the stud's top)
    s.m.add_at(HORN[0], HORN[1], ((x + 0.5) * STUD, (y + 1) * PLATE + 10, (z + 0.5) * STUD), lib2.rot_y(1),
               note='horn', check=False)


def _head(s: Sculpt, y0: int, hx: int) -> dict:
    """The head on the neck's top course (y0), its back at x hx: a lower jaw, an open mouth with fangs and a tongue,
    the upper jaw, a snout tapering in long curved slopes to the nose, the eye under a brow, the crown rounded with
    two horns swept back."""
    d = hx - 2
    # lower jaw: plates across (they hold the three columns on the neck's studs), runs along over them
    for x in range(2, 9):
        across(s, x + d, y0, note='jaw')
    s.run(2 + d, 10 + d, y0 + 1, z=-0.5, note='jaw')
    for z in (-1.5, 0.5):
        s.run(2 + d, 9 + d, y0 + 1, z=z, note='jaw')
    # teeth along the lower jaw's edge: tan cheese slopes leaning forward (high end aft), a dark red tongue
    for z in (-1.5, 0.5):
        for x in (6, 8):
            s.put('54200', x + d, y0 + 2, z, 1, FANG, note='tooth')
        for x in (5, 7):
            s.put('3070b', x + d, y0 + 2, z, 0, note='gum')
    s.put('54200', 9 + d, y0 + 2, -0.5, 1, FANG, note='tooth')
    s.put('2431', 5 + d, y0 + 2, -0.5, 0, lib2.DARK_RED, note='tongue')
    # the cheeks behind the open mouth, two plates
    for k in (2, 3):
        for z in COLS:
            s.run(2 + d, 5 + d, y0 + k, z=z, note='cheek')
    # the upper jaw: runs along (the side ones with a fang hanging out over the mouth), then plates across
    # the middle one a 1 x 8 out to the nose (the snout's curved slopes hold only by their thin half)
    s.put('3460', 2 + d, y0 + 4, -0.5, 0, note='upper jaw')
    for z, rot in ((0.5, 0), (-1.5, 2)):
        s.run(2 + d, 4 + d, y0 + 4, z=z, table=TILES, note='upper jaw')   # the skull's skins stand on it
        s.run(4 + d, 7 + d, y0 + 4, z=z, note='upper jaw')
        # its plate in the jaw's course, its tooth hanging 16 LDU under it outside the cheek (its body box
        # reaches down over the gum tile, which the tooth clears; turned, its box's low side is half a stud out)
        s.put('15070', 7 + d, y0 + 2, z if rot == 0 else z - 0.5, rot, FANG, note='fang', check=False)
        s.put('3023b', 8 + d, y0 + 4, z, 0, note='upper jaw')
    # the snout ends where its curved slopes thin out (x 10): a stud of flat plates and tiles past them read as "a
    # duck's bill" (round 1 and 2, both)
    for x in range(4, 10):                  # (behind them, x 2 and 3, the skull's rounded back: `_skull`)
        across(s, x + d, y0 + 5, note='upper jaw')
    # the snout: three long curved slopes side by side falling to the nose. Each is an arch 12 LDU
    # high under its thick end: something must fill it, or the stud under it shows through (the 4 x 1's hollow,
    # longship's stem)
    for z in COLS:
        s.put('61678', 6 + d, y0 + 6, z, 1, note='snout')
        # a plate, its studs up in the arch (a tile left a slot open before the eye, viking3's critics)
        s.put('3023b', 6 + d, y0 + 6, z, 0, note='under the snout', check=False)
    # behind the snout: the head's body, the eye's socket in each side column; behind them the skull's back
    _skull(s, y0, d)
    s.put('3004', 4 + d, y0 + 6, -0.5, 0, note='skull')
    for z in (-1.5, 0.5):
        s.put('3005', 4 + d, y0 + 6, z, 0, note='skull')
    eye(s, 5 + d, y0 + 6)
    # the crown: plates across, then curved slopes rounding over the back and a ridge between the horns, and over
    # each eye a curved slope falling forward to the snout's thick end (the brow)
    across(s, 4 + d, y0 + 9, note='crown')
    # over the eyes a course a stud out on each side, a cheese slope falling outward on each end: a brow ridge
    # standing over the eye (it had none: "startled rather than fierce", viking3's critics, both)
    s.put('3024', 5 + d, y0 + 9, -0.5, 0, note='crown')
    for z, out_rot in ((0.5, 0), (-2.5, 2)):
        s.put('3023b', 5 + d, y0 + 9, z, 1, note='brow')
        s.put('54200', 5 + d, y0 + 10, z + (1 if out_rot == 0 else 0), out_rot, note='brow')
    s.put('11477', 3 + d, y0 + 10, -0.5, 3, note='crown')
    s.put('54200', 5 + d, y0 + 10, -0.5, 1, note='crown')
    for z in (-1.5, 0.5):
        horn(s, 4 + d, y0 + 10, z)
        s.put('54200', 5 + d, y0 + 10, z, 1, note='brow')
    return {'crown': y0 + 12}


# -- the neck built sideways (viking4) ----------------------------------------------------------------------------
# viking3's neck was studs-up courses, each a stud on from the one under it, its edges capped with curves: every
# critic and judge of three rounds read it as a stair ("a zigzag, not an S", "a saw edge of overhanging plates").
# Here it is built sideways: a core a stud thick, studs up, of 1 x 1 bricks with a stud on each side (47905), one a
# course of five plates, carries a skin on each side, plates on edge (layer A, studs out) and tiles over them
# (layer B). The outline is the skins' parts' own curves: the neck stands straight up off the stem, four studs
# long, then bends forward into the head, its nape a quarter-round tile three studs across (79393) sweeping into
# the head's back, its throat a plate with a quarter-circle cut (35044) curving out under the jaw. No edge has a
# step in it. Between the skins the core is cut back to the same curves (a curved slope at the nape, plates under
# the jaw).
# The side plane: u studs along the ship (the dragon's x), v rows of 20 LDU up from NECK_Y0 over the stem's top.
NECK_Y0 = 4.0          # LDU: row 0's foot (a side stud stands 14 over its brick's foot, bricks at plate 5k: row 2k)
NECK_TOP = 18          # plates: the head's jaw (row 7's foot: 4 + 7 x 20 = 144)
SKIN_IN = 10.0         # LDU off the centre line: the skins' inner face, the core's side
NECK_HX = 3            # the head's back (studs)
# the core: course k (a brick at plate 5k, two plates over it) -> its bricks' cells (u0, u1) and its plates' cells.
# The stem's cutwater head stands at u 2 to 3.6 up to plate 5: course 0 stays behind it.
NECK_CORE = [((0, 2), (0, 2)), ((0, 4), (0, 4)), ((1, 4), (1, 5)), ((3, 5), None)]
NAPE = (1, 15)                 # the core's nape between the skins: a 1 x 2 plate and a curved slope 2 x 1 on it (u, plate)
UNDER_JAW = ((5, 7), (16, 17))  # plates in the core under the jaw, between the skins' throat bands: (u0, u1), plates
# a plate under them a stud long, to the throat's curve: without it a slot under the jaw showed the plates' raw ends
# between the skins (viking4's critics, both: "an open slot at the throat"). (u0, u1, plate)
THROAT_FILL = (5, 6, 15)
# The skins, each side: (part, layer, u0, v0, nu, nv) on edge; arcs: (part, layer, centre (u, v), quadrant (su, sv)),
# the quadrant the part lies in from the centre of its curve; round tiles on single studs: (u, v).
SKIN_A = [('3020', 0, 0, 4, 2), ('3021', 0, 2, 3, 2), ('3024', 3, 2, 1, 1), ('3022', 1, 4, 2, 2)]
SKIN_B = [('87079', 0, 0, 4, 2), ('26603', 0, 2, 3, 2), ('2431', 3, 2, 1, 4), ('2431', 3, 6, 4, 1)]
ARCS = [('35044', 0, (7, 3), (-1, 1)),         # the throat: a 4 x 4 plate, a quarter circle of 3 cut from it
        # the nape: a quarter disc of three studs as three round tiles one in another (a 3 x 3 and a 2 x 2 corner
        # round are rings a stud wide: the 3 x 3 alone left the plate's studs showing inside it)
        ('79393', 1, (3, 4), (-1, 1)), ('27925', 1, (3, 4), (-1, 1)), ('25269', 1, (3, 4), (-1, 1))]
STUD_TILES = [(4, 5)]                          # the throat plate's stud inside its curve
ARC_CENTRE = {'35044': (40.0, 40.0), '79393': (0.0, 0.0), '27507': (0.0, 0.0), '27925': (-10.0, -10.0),
              '25269': (-10.0, -10.0)}


def _skin_low(side: int, layer: int) -> float:
    """The low z (LDU) of a skin's layer (0: A, 1: B) on side +1 or -1."""
    return SKIN_IN + layer * PLATE if side > 0 else -(SKIN_IN + (layer + 1) * PLATE)


def _skin_put(m: Model, part: str, colour, side: int, layer: int, u0: int, v0: int, nu: int, nv: int,
              note: str, y0: float = NECK_Y0) -> int:
    """A part on edge in a skin, studs outward, nu studs along u and nv rows up, its low corner at (u0, v0); rows
    from y0 (LDU)."""
    face = '+z' if side > 0 else '-z'
    for spin in range(4):
        M = lib2.mul(lib2._spin(face, spin), lib2.FACE[face])
        lo, hi = lib2.box_of(part, M, (0, 0, 0))
        if round(hi[0] - lo[0]) == nu * STUD and round(hi[1] - lo[1]) == nv * STUD:
            return m.add_face(part, colour, face, (u0 * STUD, y0 + v0 * STUD, _skin_low(side, layer)), spin,
                              note, check=False)
    raise ValueError(f'{part} does not lie {nu} x {nv}')


def _skin_arc(m: Model, part: str, colour, side: int, layer: int, centre: tuple, quadrant: tuple,
              note: str, y0: float = NECK_Y0) -> int:
    """A part with a curved edge on edge in a skin, studs outward, the centre of its curve (ARC_CENTRE, its own x,
    z) at centre (u, v), its body in quadrant (su, sv) from there."""
    face = '+z' if side > 0 else '-z'
    cx, cz = ARC_CENTRE[part]
    want = (centre[0] * STUD, y0 + centre[1] * STUD)
    for spin in range(4):
        M = lib2.mul(lib2._spin(face, spin), lib2.FACE[face])
        c = lib2.apply(M, (cx, 0.0, cz))
        lo, hi = lib2.box_of(part, M, (0, 0, 0))
        if all(lo[i] >= c[i] - 0.5 if q > 0 else hi[i] <= c[i] + 0.5 for i, q in enumerate(quadrant)):
            z = _skin_low(side, layer) - lo[2]
            return m.add_at(part, colour, (want[0] - c[0], want[1] - c[1], z), M, note, check=False)
    raise ValueError(f'{part} has no turn with its body in {quadrant}')


def _skull(s: Sculpt, y0: int, d: int) -> None:
    """The skull's back, rounded as the nape is: over the upper jaw, behind the eye (x 2 + d to 4 + d, plates y0 + 5
    to y0 + 10), a core a stud thick (a brick with side studs, a cheese slope behind it) carries on each side a
    plate on edge and over it a quarter disc of two studs (a 2 x 2 corner round ring round a 1 x 1), its curve from
    the head's back up to the horns, where the crown's curved slope goes on with it."""
    x0, low = 2 + d, (y0 + 5) * PLATE            # the curve's centre: (x0 + 2, low); its rows from low
    for y in (y0 + 5, y0 + 6):
        s.put('3023b', x0, y, -0.5, 0, note='skull core')
    s.put('47905', x0 + 1, y0 + 7, -0.5, 0, note='skull core')     # its side studs at row 1's middle
    s.put('54200', x0, y0 + 7, -0.5, 3, note='skull core')         # its face looking back and up
    for side in (1, -1):
        _skin_put(s.m, '3023b', s.colour, side, 0, x0 + 1, 0, 1, 2, 'skull skin', y0=low)
        for part in ('27925', '25269'):
            _skin_arc(s.m, part, s.colour, side, 1, (x0 + 2, 0), (-1, 1), 'skull curve', y0=low)


def sideways_neck(s: Sculpt) -> dict:
    """The neck built sideways (comment above). Returns {'top': plates (the head's jaw), 'hx': the head's back}."""
    for k, (bricks, plates) in enumerate(NECK_CORE):
        for u in range(*bricks):
            s.put('47905', u, 5 * k, -0.5, 0, note='neck core')
        if plates:
            below: set = set()
            for y in (5 * k + 3, 5 * k + 4):
                below = s.run(plates[0], plates[1], y, avoid=below, note='neck core') | set(plates)
    u, y = NAPE
    s.put('3023b', u, y, -0.5, 0, note='nape')
    s.put('11477', u, y + 1, -0.5, 3, note='nape')                # thin end aft, its thick end at the head's back
    for y in UNDER_JAW[1]:
        s.run(*UNDER_JAW[0], y, note='under the jaw')
    s.run(THROAT_FILL[0], THROAT_FILL[1], THROAT_FILL[2], note='under the jaw')
    for side in (1, -1):
        for part, u0, v0, nu, nv in SKIN_A:
            _skin_put(s.m, part, s.colour, side, 0, u0, v0, nu, nv, 'neck skin')
        for part, layer, centre, quadrant in ARCS:
            _skin_arc(s.m, part, s.colour, side, layer, centre, quadrant, 'neck curve')
        for part, u0, v0, nu, nv in SKIN_B:
            _skin_put(s.m, part, s.colour, side, 1, u0, v0, nu, nv, 'neck skin tile')
        for u0, v0 in STUD_TILES:
            _skin_put(s.m, '98138', s.colour, side, 1, u0, v0, 1, 1, 'neck scale')
    return {'top': NECK_TOP, 'hx': NECK_HX}


def dragon4(seed: int = 7, colour=HULL) -> tuple:
    """viking4's dragon: the neck built sideways and the head, in its own frame. Returns (model, info)."""
    s = Sculpt('dragon', random.Random(seed), colour)
    info = sideways_neck(s)
    info.update(_head(s, info['top'], info['hx']))
    info['problems'] = list(s.m.problems)
    return s.m, info


# -- the tail -----------------------------------------------------------------------------------------------------
# The sternpost rises out of its cutwater as the dragon's neck does (its first five courses), then rolls over inward
# (toward the ship, -x here) into a scroll: a crown of two long curved slopes back to back, the scroll's outer
# curve, over a 1 x 8 run reaching four studs in past the post; under that run's inner end the scroll's tip hangs and
# curls up into the eye, an inverted curve whose underside rises toward the post; in the eye, a gold boss. viking2's
# tail was a board of plates on edge, "a square hook like a tap" with a flat top (both critics).
TAIL_POST = NECK[:5]


BACKSTAY_CELL = 4                     # the scroll run's outer cell (x, the dragon's frame): its brick has side studs
BACKSTAY_NOTE = 'backstay stud'


def _scroll(s: Sculpt, y0: int) -> dict:
    """The scroll on the post's top course (y0; its studs at x 2..5): a 1 x 8 plate on all four reaching four studs
    in, a run of bricks on it, and the crown two 4 x 1 curved slopes back to back, peaking two studs in from the
    post: the outer one falls to the post's outer face (no corner stands out past it), the inner one to the inner
    side, which hangs a stud wide under the plate's inner end, its foot an inverted curve rising back toward the post.
    In the curl's eye a gold round tile on each side (critic round 1, both: the gold "a speck under the arch", "a
    square-cut block hanging", "a beak-like point behind"; "a hook, not a spiral")."""
    s.put('3460', -2, y0, -0.5, 0, note='scroll')
    # the run over it, a stud short of the outer end a side-stud brick for the backstay (viking_ship's `backstay`)
    s.put('3009', -2, y0 + 1, -0.5, 0, note='scroll')
    s.put('47905', BACKSTAY_CELL, y0 + 1, -0.5, 0, note=BACKSTAY_NOTE)
    s.put('3005', 5, y0 + 1, -0.5, 0, note='scroll')
    s.put('61678', -2, y0 + 4, -0.5, 3, note='scroll crown')       # rising in to its thick end at x 1
    s.put('61678', 2, y0 + 4, -0.5, 1, note='scroll crown')        # from its thick end at x 2 falling out to x 5
    # each one's thick half is an arch, a hole through it from side to side: a plate under the two thick halves, a
    # tile on it under each tallest
    s.put('3710', 0, y0 + 4, -0.5, 0, note='under the crown', check=False)
    for x in (1, 2):
        s.put('3070b', x, y0 + 5, -0.5, 0, note='under the crown', check=False)
    # the inner side: 1 x 1 bricks hanging under the plate (each stud in the one over it), under them an inverted
    # curve, its foot's stud in the brick over it, its lip reaching back toward the post, a round tile on its stud
    for y in (y0 - 3, y0 - 6):
        s.put('3005', -2, y, -0.5, 0, note='scroll side')
    s.put('24201', -2, y0 - 7, -0.5, 1, note='scroll tip', check=False)    # foot a plate under its lip's top
    s.put('98138', -1, y0 - 5, -0.5, 0, note='scroll tip tile')
    # the eye: in the curl's hollow (x -1..0; the nape's foot fills x 0 lower down) a brick hanging under the plate
    # with a stud on each side, a gold 1 x 1 round tile on each (its side stud 14 over its foot,
    # `longship.SIDE_STUD`). A 2 x 2 there read as an animal's eye, "a second head" (round 2, both)
    s.put('47905', -1, y0 - 3, -0.5, 0, note='scroll eye')
    stud_y = (y0 - 3) * PLATE + 14
    for face, zf in (('+z', STUD / 2), ('-z', -STUD / 2 - PLATE)):
        s.m.add_face('98138', GOLD, face, (-STUD, stud_y - STUD / 2, zf), note='scroll eye')
    return {'crown': y0 + 7}


# -- the scroll built sideways (viking4) --------------------------------------------------------------------------
# viking3's scroll, a plate, bricks and two curved slopes back to back over a hanging side, read to both of
# viking4's critics as "a hammer or a bird's head", "a flat-topped hook with a square-cut drop": the first thing each
# named. Built sideways as the neck is: a core a stud thick on the post's top, side-stud bricks at rows 0 and 2,
# carries a skin each side whose outline is round tiles: the rim a half ring of three studs (two 79393) over the curl's
# eye, falling inboard into a ring of two (27925) and ending in a quarter disc (25269) that turns back under the
# eye. The eye is dark brown round tiles filling the ring, a gold 1 x 1 round tile at the curl's end. The post's outer
# face rises two studs wide into the rim (the stem of the scroll). The plane: u studs along (the dragon's x), v rows
# of 20 LDU from 12 LDU over the post's top (row 0's side studs are the backstay's, 14 over a brick at plate y0 + 1).
SCROLL_C = (3, 2)                                    # the rim's centre (u, v)
SCROLL_CORE = {0: (2, 6), 2: (1, 5)}                 # side-stud bricks by row: cells (u0, u1)
# plates: (plate over the post's top, u0, u1); tiles on the top course between the skins (part, plate, u)
SCROLL_PLATES = [(0, 2, 6), (4, 1, 6), (5, 1, 6), (9, 1, 5), (10, 1, 5), (11, 2, 4)]
SCROLL_TOP = [('3070b', 11, 1), ('3070b', 11, 4), ('3069b', 12, 2)]
SCROLL_A = [('3023b', 0, 1, 1, 2), ('3022', 1, 0, 2, 2), ('3023b', 3, 0, 1, 2), ('3023b', 1, 2, 1, 2),
            ('3022', 2, 2, 2, 2), ('3023b', 2, 4, 2, 1), ('3623', 4, -1, 1, 3), ('3023b', 4, 2, 1, 2),
            ('3710', 5, -1, 1, 4)]
SCROLL_RIM = [('79393', (3, 2), (1, 1)), ('79393', (3, 2), (-1, 1)), ('27925', (2, 2), (-1, -1)),
              ('25269', (2, 1), (1, -1))]
SCROLL_EYE = [('27925', (3, 2), (1, 1)), ('27925', (3, 2), (-1, 1)), ('25269', (3, 2), (1, 1)),
              ('25269', (3, 2), (-1, 1)), ('25269', (2, 2), (-1, -1))]
SCROLL_EYE_TILES = [('3070b', 3, 1), ('3070b', 3, 0)]
SCROLL_BOSS = (2, 1)
# the stem of the scroll, two studs wide over the post's outer face (u 6): tiles, and a 1 x 1 plate whose stud is
# the backstay's end (both sides alike; viking3's side stud was at the same place)
SCROLL_B = [('63864', 5, -1, 1, 3), ('3070b', 4, -1, 1, 1), ('3070b', 4, 1, 1, 1)]
SCROLL_ANCHOR = (4, 0)


def _scroll_sideways(s: Sculpt, y0: int) -> dict:
    """The scroll on the post's top course (y0), built sideways (comment above)."""
    low = (y0 + 1) * PLATE + 4.0                     # row 0's foot: its side studs 14 over a brick at plate y0 + 1
    for row, (u0, u1) in SCROLL_CORE.items():
        for u in range(u0, u1):
            s.put('47905', u, y0 + 1 + 5 * row // 2, -0.5, 0, note='scroll core')
    for dy, u0, u1 in SCROLL_PLATES:
        s.run(u0, u1, y0 + dy, note='scroll core')
    for part, dy, u in SCROLL_TOP:
        s.put(part, u, y0 + dy, -0.5, 0, note='scroll top')
    dark = lib2.DARK_BROWN
    for side in (1, -1):
        for part, u0, v0, nu, nv in SCROLL_A:
            _skin_put(s.m, part, s.colour, side, 0, u0, v0, nu, nv, 'scroll skin', y0=low)
        for part, centre, quadrant in SCROLL_RIM:
            _skin_arc(s.m, part, s.colour, side, 1, centre, quadrant, 'scroll rim', y0=low)
        for part, centre, quadrant in SCROLL_EYE:
            _skin_arc(s.m, part, dark, side, 1, centre, quadrant, 'scroll eye', y0=low)
        for part, u0, v0 in SCROLL_EYE_TILES:
            _skin_put(s.m, part, dark, side, 1, u0, v0, 1, 1, 'scroll eye', y0=low)
        _skin_put(s.m, '98138', GOLD, side, 1, *SCROLL_BOSS, 1, 1, 'scroll boss', y0=low)
        for part, u0, v0, nu, nv in SCROLL_B:
            _skin_put(s.m, part, s.colour, side, 1, u0, v0, nu, nv, 'scroll skin tile', y0=low)
        _skin_put(s.m, '3024', s.colour, side, 1, *SCROLL_ANCHOR, 1, 1, BACKSTAY_NOTE, y0=low)
    return {'crown': y0 + 13}


def tail(seed: int = 7, colour=HULL) -> tuple:
    """The sternpost's scroll in its own frame (the dragon's). Returns (model, info)."""
    s = Sculpt('tail', random.Random(seed), colour)
    info = _neck(s, TAIL_POST)
    info.update(_scroll_sideways(s, info['top']))
    info['problems'] = list(s.m.problems)
    return s.m, info


# -- the ends: the strakes run on to the cutwater ------------------------------------------------------------------
# The bow panel's sheer is a rail (`longship.rail_runs`, viking4): long straight runs, each on one stud, from where the
# sheer starts rising (u 1, studs along the panel) to the stem (u 14), in place of its wedges doubled at the face.
RAIL = (1.0, 14.0)
# The bow panels meet the stem at 16 degrees, so each layer ends where its back reaches the stem's side, one above
# and ahead of the other (longship's `_layer_ends`); strake 1's face ends at x 27.7 studs (the end's own frame),
# strake 2's at 28.8, strake 3's at 29.8, strake 4's at 31.9, each face then 26 LDU off the centre line. Ahead of
# them the stem's side showed, 4 studs of brick courses at the waterline ("a flat brick wall of thin seams behind
# the stem", both critics). The skin covers it: on side studs of the stem's courses (47905, `SKIN_STUDS`) a plate
# and a tile, so its face is 26 LDU out as each strake's is at its end, and its tile rows are the strakes' rows:
# each strake runs on, flush, to the cutwater. (part, x studs, row, studs long, rows): rows of 20 LDU from the
# ground's row (-1), as the panels'; a plate's studs on the stem's (rows 0 and 2) or held by the tile over it.
# It starts at row 0, the waterline's row bare: a skin down to the ground stood on the sea's tiles, so the share's
# worked-out steps put it on before the stem's course 0, and two of that course's side-stud bricks went in behind
# it, hidden from every view (Tested's steps test refused the publish, viking5 b20). Hung on the side studs alone,
# it goes on after them. The stem's foot shows under it, 16 LDU in: the cutwater narrowing into the water.
# The hood: strake 1's plank met the skin square end to square end at 16 degrees, a slot from 11 LDU wide at its back
# to 6 at the face, the base at its foot (the lead's look at vikingfloor's c6). The plank now stops a stud short
# under its face (longship's panel, over['hood']) and a tile stands in the skin's inner layer a stud aft of it, on a
# side stud of course 0, from the ground to strake 1's lap: the face runs on over it, the slot's back is the tile.
SKIN_STUDS = {0: {27, 28, 29, 30}, 1: {29, 30}}     # course: x (the stem's courses' side studs at rows 0 and 2)
SKIN_HOOD = [('3069b', 27, -1, 1, 2)]
SKIN_PLATES = [('3020', 28, 0, 4, 2), ('3024', 29, 2, 1, 1), ('3022', 30, 2, 2, 2)]
SKIN_TILES = [('87079', 28, 0, 4, 2), ('63864', 29, 2, 3, 1), ('3069b', 30, 3, 2, 1)]


def _face(m: Model, part: str, colour, face: str, x: int, row: int, z: float, n: int, rows: int, note: str) -> None:
    """part studs toward face, n studs along x and rows rows up, its body's low corner at (x, row, z LDU)."""
    for spin in range(4):
        M = lib2.mul(lib2._spin(face, spin), lib2.FACE[face])
        lo, hi = lib2.box_of(part, M, (0, 0, 0))
        if round(hi[0] - lo[0]) == n * STUD and round(hi[1] - lo[1]) == rows * STUD:
            m.add_face(part, colour, face, (x * STUD, ROW0 + row * STUD, z), spin, note, check=False)
            return
    raise ValueError(f'{part} does not lie {n} x {rows}')


ROW0 = 20.0                    # LDU: row 0's foot (the panels' H0)


def stem_skin(m: Model, colour=HULL) -> int:
    """The skin on both sides of an end's stem (comment above), in the end's own frame. Returns parts laid."""
    n0 = m.count()
    for face, zp, zt in (('+z', 10.0, 18.0), ('-z', -18.0, -26.0)):
        for part, x, row, n, rows in SKIN_HOOD:
            _face(m, part, colour, face, x, row, zp, n, rows, 'stem skin hood')
        for part, x, row, n, rows in SKIN_PLATES:
            _face(m, part, colour, face, x, row, zp, n, rows, 'stem skin')
        for part, x, row, n, rows in SKIN_TILES:
            _face(m, part, colour, face, x, row, zt, n, rows, 'stem skin')
    return m.count() - n0


def module_end(seed: int = 7) -> tuple:
    """The bow end alone as the ship builds it: its strakes, the keel to the base, the stem with its skin."""
    import longship as ls
    rng = random.Random(seed)
    m = Model('bow end module')
    saved, ls.MID = ls.MID, 6
    try:
        info = ls.hull_end(m, 0.0, rng, rail=RAIL)
    finally:
        ls.MID = saved
    end = ls.keel_end(info['stem_x'])
    k = ls.keel(m, 0, end, rng)
    info['stem'] = ls.stem(m, end, rng, avoid=k['keel_joints'], side_studs=SKIN_STUDS, caps=False)
    info['skin'] = stem_skin(m)
    info['problems'] += m.problems
    return m, info


def module_dragon(seed: int = 7, build=None) -> tuple:
    """The dragon (or build's sculpt) on a stub of the stem: 1 x 2 bricks to the stem's top, on a plate on a
    stand. (Its cutwater's head is not there: what curls out of it is held by the courses over it.)"""
    m = Model('dragon module')
    m.add('3027', lib2.LBG, -6, -1, -2.5, 0, note='stand')
    m.add('3710', HULL, -1, 0, -0.5, 0, note='stub')
    for y in (1, 4, 7, 10, 13, 16, 19, 22):
        m.add('3004', HULL, 0, y, -0.5, 0, note='stub')
    d, info = (build or dragon)(seed)
    for p in d.parts:
        o = p['origin']
        m.add_at(p['part'], p['colour'], (o[0], o[1] + 25 * PLATE, o[2]), p['M'], p['note'], check=False)
    info['problems'] += m.problems
    return m, info


if __name__ == '__main__':
    out = Path(sys.argv[1] if len(sys.argv) > 1 else '.')
    out.mkdir(parents=True, exist_ok=True)
    for name, build in (('dragon', module_dragon), ('end', module_end),
                        ('tail', lambda: module_dragon(build=tail))):
        m, info = build()
        m.write_ldr(out / f'{name}.ldr', f'The {name}')
        print(f'{name}.ldr', m.count(), 'parts', info['problems'][:8])
