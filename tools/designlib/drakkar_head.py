"""drakkar_head: the dragon at the longship's bow, a neck of jointed segments and a sculpted head (viking5h).

Four rounds of judges named the dragon first: "blocky dragon head". viking4's neck was a slab 2.6 studs thick built
sideways with a square-cut head on top. Here the neck is a chain of short segments, each on a click hinge pair
(44301a under 44302a), every finger in the fork of the segment under it, so the S curve is a chain of small turns
about the dragon's own side line, one click (22.5 degrees) at a time, as a strong fan build's serpent neck is. Each
segment is dressed in curved slopes overlapping the next like scales, thick end toward the stem, with a gold fin on
its back and an inverted curve under its throat; the segments narrow from three studs at the stem to one under the
skull. The head rides the last fork on its own finger plate: a long snout of curved slopes, a brow ridge over
trans-yellow eyes, swept-back horns, cheek frills, nostrils, white fangs, and a lower jaw that hangs open on a ball
joint (22890 in 14418) with a red tongue in it. A gilded collar seats the neck on the stem.

Frame: the dragon's (drakkar's): x studs along the ship, bow +x; y plates up from the stem's top; z across. The root
stands on the stem top's two studs (x 0 and 1); the cutwater's head stands ahead of them, x 2 to 3.6 studs, to y 5.
Inside, every turned part is placed in LDU: `rz` turns about z (+x toward +y). A segment's own frame is its finger
plate's turned to face on: x from its finger to its fork, y its studs (the nape), z across.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402

HULL = lib2.REDDISH_BROWN
SCALE = lib2.DARK_BROWN
GOLD = lib2.PEARL_GOLD
EYE = lib2.TRANS_YELLOW
FANG = lib2.WHITE
TONGUE = lib2.RED
FRILL = lib2.TAN
HORN = lib2.TAN

# The click hinge pair: in the segment's frame the finger plate (44301a) lies at the origin turned a half turn (its
# finger toward -x), the fork plate (44302a) on it a plate up facing on. Each one's hinge line runs across (z) 2 LDU
# under its top, 30 LDU from its middle: LDraw's clh4/clh6 at (26 or 20, 2, 0) with their pins at x 30.
FINGER, FORK = '44301a', '44302a'
HINGE_IN = (-30.0, -2.0, 0.0)          # the finger's line, segment frame
HINGE_OUT = (30.0, 6.0, 0.0)           # the fork's line, segment frame
CLICK = 22.5                           # the hinge stops every 22.5 degrees (Hinges.TRAVEL)
# The ball joint the jaw hangs on: 14418's socket and 22890's ball, each half a plate under its top, 30 LDU out.
BALL_PLATE, SOCKET_PLATE = '22890', '14418'
JOINT_AT = (30.0, -4.0, 0.0)


def rz(deg: float) -> tuple:
    a = math.radians(deg)
    c, s = round(math.cos(a), 9), round(math.sin(a), 9)
    return ((c, -s, 0.0), (s, c, 0.0), (0.0, 0.0, 1.0))


def _add(a: tuple, b: tuple) -> tuple:
    return tuple(a[i] + b[i] for i in range(3))


def _sub(a: tuple, b: tuple) -> tuple:
    return tuple(a[i] - b[i] for i in range(3))


def place(dst: Model, src: Model, R: tuple, t: tuple) -> None:
    """Every part of src (drawn in its own frame) into dst, turned by R and moved by t (LDU)."""
    for p in src.parts:
        dst.add_at(p['part'], p['colour'], _add(lib2.apply(R, p['origin']), t), lib2.mul(R, p['M']), p['note'],
                   check=False)
    dst.problems += src.problems


def lay(m: Model, part: str, colour, x: float, y: float, z: float, nx: int, nz: int, note: str,
        check: bool = True) -> int:
    """part face up with its body's low corner at (x, z studs, y plates), turned so it is nx studs along x and nz
    across."""
    for rot in range(4):
        lo, hi = lib2.box_of(part, lib2.rot_y(rot), (0, 0, 0))
        if round(hi[0] - lo[0]) == nx * STUD and round(hi[2] - lo[2]) == nz * STUD:
            return m.add(part, colour, x, y, z, rot, note=note, check=check)
    raise ValueError(f'{part} does not lie {nx} x {nz}')


def horn(m: Model, x: float, y: float, z: float, colour, deg: float = 180.0, note: str = 'horn') -> None:
    """A round plate with an open stud at cell (x, z) on y (plates), and in its stud a curved blade on a bar (87747,
    its bar 10 LDU down into the stud's bore) whose blade sweeps toward deg about the upright (180: back, -x)."""
    m.add('85861', colour, x, y, z, 0, note=f'{note} root')
    m.add_at('87747', colour, ((x + 0.5) * STUD, (y + 1) * PLATE + 10, (z + 0.5) * STUD), lib2.yaw(deg + 90.0),
             note=note, check=False)


def hinge_pair(m: Model, colour=HULL) -> None:
    """The click hinge pair at a segment's (or the head's) root, in its own frame."""
    m.add_at(FINGER, colour, (0.0, 0.0, 0.0), lib2.rot_y(2), note='neck finger', check=False)
    m.add_at(FORK, colour, (0.0, PLATE, 0.0), lib2.rot_y(0), note='neck fork', check=False)


# -- the neck -------------------------------------------------------------------------------------------------------
# The segments, stem to head: the way each one points (degrees from +x toward +y, whole clicks from the collar's
# fork, which faces +x) and its dress (WIDE: three studs of scales; MID: a scale between two flanks; NARROW: one
# scale). Every bend is one click the same way, toward the throat, so the neck is one smooth curve: off the stem it
# leans back over the ship, then sweeps forward into the head, and with the stem's own forward sweep under it the
# whole stem and neck is an S. Bending toward the throat opens each joint on the nape side, so each segment's scales
# reach back a stud over the joint below, thick end down, as shingles do: the nape is one scaled line, no gaps.
NECK = [(5 * CLICK, 'WIDE'), (4 * CLICK, 'WIDE'), (3 * CLICK, 'MID'), (2 * CLICK, 'NARROW')]
HEAD_TURN = 0.0                # the head's line (degrees): straight forward, two clicks on from the last segment
COLLAR_Y = 6                   # plates: the collar's fork lies on its plates here


def segment(dress: str, i: int) -> Model:
    """One neck segment in its own frame: the hinge pair; on the fork's studs a plate across, then a plate reaching a
    stud back over the joint below (clear of the knuckles under it by 2 LDU); on that curved slopes three studs long,
    thick toward the stem, the scales; on the middle one's thick end a gold fin; under the finger plate an inverted
    curve (its stud in the plate's underside) rounding the throat. WIDE is three studs across, MID three with the
    flanks a plate lower, NARROW one."""
    m = Model(f'segment {i}')
    hinge_pair(m)
    scale = SCALE if i % 2 else HULL
    # the first segment reaches back over nothing: the collar is under its joint
    x0, n = (-2, 3) if i else (-1, 2)
    long_scale = '50950' if i else '11477'
    if dress == 'NARROW':
        # a plate on the fork before the one reaching back: on the fork itself the reaching plate came within 2.8
        # LDU of the fork below at the bend, which the audit reads as a gambrel's open break
        lay(m, '3023b', HULL, -1, 1, -0.5, 2, 1, 'neck plate')
        lay(m, '3623' if i else '3023b', HULL, x0, 2, -0.5, n, 1, 'neck plate')
        m.add(long_scale, scale, x0, 3, -0.5, 1, note='neck scale')
    else:
        lay(m, '3021', HULL, -1, 1, -1.5, 2, 3, 'neck plate')
        lay(m, '11212' if i else '3021', HULL, x0, 2, -1.5, n, 3, 'neck plate')
        m.add('11477', scale, -1, 3, -0.5, 1, note='neck scale')
        horn(m, x0, 3, -0.5, GOLD, note='crest fin') if i else None
        for z in (-1.5, 0.5):
            if dress == 'WIDE':
                m.add(long_scale, scale, x0, 3, z, 1, note='neck scale')
            else:
                m.add('11477', HULL, x0, 3, z, 1, note='neck flank')
                if i:
                    m.add('54200', HULL, 0, 3, z, 1, note='neck flank')
            # beside the hinge plates the side columns filled (a plate hung under the plate across, one under
            # that), so the segment is solid three studs across from throat to nape, no groove at the hinge
            for y in (0, -1):
                m.add('3023b', HULL, -1, y, z, 0, note='neck side')
        # the throat three studs across: a plate under the finger plate and the side plates, inverted curves under
        lay(m, '3021', HULL, -1, -2, -1.5, 2, 3, 'throat')
        for z in COLS if dress == 'WIDE' else (-0.5,):
            m.add('24201', HULL, -1, -4, z, 1, note='throat', check=False)
        return m
    m.add('24201', HULL, -1, -3, -0.5, 1, note='throat', check=False)
    return m


def neck(d: Model, line: tuple, segs: list) -> tuple:
    """The segments from the collar fork's hinge line (LDU). Returns the last fork's line and the last way."""
    deg = 0.0
    for i, (deg, dress) in enumerate(segs):
        R = rz(deg)
        o = _sub(line, lib2.apply(R, HINGE_IN))
        place(d, segment(dress, i), R, o)
        line = _add(o, lib2.apply(R, HINGE_OUT))
    return line, deg


def collar(d: Model) -> tuple:
    """The gilded collar on the stem's top two studs: two bricks, plates three studs across banded in gold, and on
    top the root fork (44302a) facing back over the ship, gold round tiles either side of it. Returns the
    fork's hinge line (LDU)."""
    d.add('3004', HULL, 0, 0, -0.5, 0, note='collar')
    d.add('3004', HULL, 0, 3, -0.5, 0, note='collar')
    lay(d, '3021', GOLD, 0, COLLAR_Y, -1.5, 2, 3, 'collar gilt')
    i = d.add_at(FORK, HULL, (STUD, (COLLAR_Y + 2) * PLATE, 0.0), lib2.rot_y(2), note='collar fork', check=False)
    for z in (-1.5, 0.5):
        for x in (0, 1):
            d.add('98138', GOLD, x, COLLAR_Y + 1, z, 0, note='collar gilt')
    return _add(d.parts[i]['origin'], (-30.0, -2.0, 0.0))


# -- the head -------------------------------------------------------------------------------------------------------
# The head in its own frame: its finger plate (44301a, turned: the finger at -x) at the origin; the snout forward
# (+x), studs up. Cells: x -1 to 6 (studs), the three columns z -1.5, -0.5, 0.5.
COLS = (-1.5, -0.5, 0.5)
SIDES = ((-1.5, 2), (0.5, 0))     # the side columns and the turn that faces a part's side outward (-z, +z)


def jaw(open_deg: float) -> Model:
    """The lower jaw in its own frame: its ball plate (22890, the ball at -x) at the origin, studs up; on it three
    1 x 5 plates tied under by two plates across, white tooth tiles along both edges, a red tongue between."""
    m = Model('jaw')
    m.add_at(BALL_PLATE, lib2.DBG, (0.0, 0.0, 0.0), lib2.rot_y(2), note='jaw ball', check=False)
    for x in (1, 3):
        lay(m, '3021', HULL, x, -1, -1.5, 2, 3, 'jaw tie')
    lay(m, '3666', HULL, -1, 0, -0.5, 6, 1, 'jaw')
    for z, _ in SIDES:
        lay(m, '3710', HULL, 1, 0, z, 4, 1, 'jaw')
        for x in (1, 3):
            lay(m, '15209', FANG, x, 1, z, 2, 1, 'lower fangs')
    lay(m, '3069b', TONGUE, 1, 1, -0.5, 2, 1, 'tongue')
    m.add('54200', TONGUE, 3, 1, -0.5, 1, note='tongue tip')
    return m


def head(open_deg: float = 30.0) -> Model:
    m = Model('head')
    m.add_at(FINGER, HULL, (0.0, 0.0, 0.0), lib2.rot_y(2), note='head finger', check=False)
    # the palate: three 1 x 8 along over the finger plate, out to the nose (x 7)
    for z in COLS:
        lay(m, '3460', HULL, -1, 0, z, 8, 1, 'palate')
    # tying them, plates across (layer 1), at the back a plate between two cheek frills (a tooth plate each side
    # reaching back over the neck, ivory as the horns); over the nose two nostrils and a cheese slope
    for x in range(0, 6):
        lay(m, '3623', HULL, x, 1, -1.5, 1, 3, 'skull floor')
    m.add('3024', HULL, -1, 1, -0.5, 0, note='skull floor')
    for z, rot in SIDES:
        m.add('49668', FRILL, -2, 1, z, 3, note='cheek frill', check=False)
    for z, _ in SIDES:
        m.add('85861', HULL, 6, 1, z, 0, note='nostril')
    m.add('3024', HULL, 6, 1, -0.5, 0, note='nose')
    m.add('54200', HULL, 6, 2, -0.5, 1, note='nose')
    # the snout: three long curved slopes falling forward from the brow (x 2) to the nose (x 6), each filled under its
    # thick end's arch by a plate
    for z in COLS:
        m.add('61678', HULL if z != -0.5 else SCALE, 2, 2, z, 1, note='snout')
        m.add('3023b', HULL, 2, 2, z, 0, note='under the snout', check=False)
    # the skull behind the snout (x -1 to 1): a brick course, its back corners round bricks, the eyes in the side
    # columns (a brick with a side stud, a trans-yellow round tile on it), the brow over each a cheese slope falling
    # forward and out
    for z, rot in SIDES:
        for x in (0, 1):
            m.add('87087', HULL, x, 2, z, rot, note='eye socket' if x else 'cheek')
        m.add('3062b', HULL, -1, 2, z, 0, note='skull')
    m.add('3622', HULL, -1, 2, -0.5, 0, note='skull')
    # on the side studs: the eye forward, behind it a dark brown round scale on the cheek
    for z, face in ((0.5, '+z'), (-1.5, '-z')):
        zf = (z + 1) * STUD if face == '+z' else z * STUD - PLATE
        m.add_face('98138', EYE, face, (STUD, 2 * PLATE + 4, zf), note='eye')
        m.add_face('98138', SCALE, face, (0.0, 2 * PLATE + 4, zf), note='cheek scale')
    # the crown: plates across, a curved slope rounding the back, the brow ridge over the eyes
    for x in (-1, 0, 1):
        lay(m, '3623', HULL, x, 5, -1.5, 1, 3, 'crown')
    for z, rot in SIDES:
        m.add('54200', SCALE, 1, 6, z, 1, note='brow')
        horn(m, -1, 6, z, HORN, note='horn')
        m.add('54200', HULL, 0, 6, z, 3, note='crown')
    m.add('11477', SCALE, -1, 6, -0.5, 3, note='crown ridge')
    # the upper fangs along the palate's sides, hanging outside the jaw from x 3 to 6
    for z, rot in SIDES:
        for x in (3, 5):
            m.add('15070', FANG, x, -3, z if rot == 0 else z - 0.5, rot, note='upper fang', check=False)
    # the jaw's socket under the finger plate, facing forward
    sock = m.add_at(SOCKET_PLATE, lib2.DBG, (0.0, -PLATE, 0.0), lib2.rot_y(0), note='jaw socket', check=False)
    centre = _add(m.parts[sock]['origin'], JOINT_AT)
    R = rz(-open_deg)
    place(m, jaw(open_deg), R, _sub(centre, lib2.apply(R, lib2.apply(lib2.rot_y(2), JOINT_AT))))
    return m


def dragon(seed: int = 7, colour=HULL) -> tuple:
    """The collar, the jointed neck and the head in the dragon's frame. Returns (model, info)."""
    d = Model('dragon')
    line = collar(d)
    line, last = neck(d, line, NECK)
    R = rz(HEAD_TURN)
    place(d, head(), R, _sub(line, lib2.apply(R, HINGE_IN)))
    return d, {'problems': list(d.problems), 'neck_top': line, 'bend': HEAD_TURN - last}


if __name__ == '__main__':
    out = Path(sys.argv[1] if len(sys.argv) > 1 else '.')
    out.mkdir(parents=True, exist_ok=True)
    import drakkar
    m, info = drakkar.module_dragon(build=dragon)
    m.write_ldr(out / 'dragon5.ldr', 'The dragon')
    print('dragon5.ldr', m.count(), 'parts', info['problems'][:8])
