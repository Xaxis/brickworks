"""lorry: a 1930s dairy lorry at minifig scale (showcase16, the house week "Wheels"): wheels that really turn on
Technic axles, a front that holds the eye, curves that read as a vehicle.

The lorry runs along x with its front toward -x (the Hero sees the front and the near side, +z). Heights are LDU
above the base's bottom; the base is two woven plates (0 to 16) and the road a course of tiles on it (16 to 24).

- **Wheels that turn** (`axle`): each axle is a Technic axle 9 through four Technic bricks laid side by side across
  the chassis (their round holes: it turns), a red steel wheel (18 mm, fake bolts and shallow spokes, spoked face
  out) gripped on each end inside a tall tyre (30.4 mm), the two sharing their middle as the official files seat
  them, a red half bush past each hub for its cap. The bricks' holes stand 14 LDU over their bottoms, so with them
  six plates over the base the tyres (radius 38) touch the road exactly. The lorry stands on hidden posts from the
  base to the chassis, never on its wheels.
- **The front** (`front`), stepped as the period built it: a pearl bumper bar on the dumb irons, a starting handle
  under it; the tall upright radiator, its face all grille inside a thin pearl shell, a
  small red badge in its top band and the filler cap over it; the narrow bonnet behind it (4 wide), one profile of
  curved slopes back to the scuttle, a red coachline, a row of upright grille tiles for louvres.
- **Curves** (`front`): each front wing an arch of two curved-top bricks (6005) a stud outboard of the bonnet,
  daylight between them, a headlamp on its crown beside the radiator (a headlight brick, a pearl rim, a clear
  round tile); its front leg down to the cross member, its rear leg onto the
  running board, where a curved-top brick sweeps its tail down.
- **The cab** (`cab`): a split upright windscreen, open door windows with mirrors on arms beside the screen, the
  coachline carried round, a cream roof of curved slopes overhanging the screen a stud.
- **The bed** (`bed`): a dropside bed longer than bonnet and cab together over the rear axle's third, its near side
  a board on three tilting hinges that lowers ("Lower the dropside"), a black rack on the headboard, churns of round
  parts (a round brick, a round plate with a handle, a cone for the shoulder, a round tile lid).
- **The ground** (`ground`, `stand`): a road of long tiles, an olive verge with a few clumps, a timber churn stand
  level with the deck, the driver lifting a churn across by its handle (`lifting_driver`).
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402

BODY = lib2.DARK_GREEN            # the cab, bonnet and bed
CREAM = lib2.TAN                  # the cab roof, the bed's top rails
LINE = lib2.RED                   # the coachline and the wheels
WING = lib2.BLACK                 # wings, chassis, running boards
GRILLE = lib2.DBG                 # the radiator's core, inside its bright shell: in black, under the band's shadow,
#                                   it read as a hole (critic 2) and the front as "blocky" (gate round 1)
GLASS = lib2.TRANS_CLEAR
ROAD = lib2.DBG
LAMP = 135                        # pearl light grey: all the brightwork (metallic silver reads dark)
CHURN = lib2.LBG                  # the churns (pearl is not made in round bricks)
DRUM = lib2.LBG                   # the headlamps' drums (pearl is not made in a 2 x 2 round plate)
TIMBER = lib2.REDDISH_BROWN       # the churn stand
VERGE = lib2.OLIVE_GREEN          # the verge: a muted summer green (green read as a lawn, louder than the lorry)

# heights (LDU, y up)
G = 16                            # the base's top: posts and road tiles stand here
ROAD_TOP = G + 8                  # the road's surface: the tyres' bottoms
R_TYRE = 38                       # the tyre (30391, 30.4 mm) on its steel wheel (55982, 18 mm): a tall period tyre
YA = ROAD_TOP + R_TYRE            # an axle's line: the tyres touch the road
CB = YA - 14                      # the axle's Technic bricks' bottoms: their holes stand 14 over them
CT = CB + 24                      # the chassis' top
TIE = CT + 8                      # the tie plates' top: the bonnet and radiator stand here
WHEEL_Z = 60                      # a wheel's middle, |z|: rim and tyre share it (31037), 14 mm wide, so its inner
#                                   face 2.5 LDU clear of the chassis' side (z 40)
XW = 80                           # the front axle's x: under the radiator, as the period had it
WING_TOP = 120                    # the front wing's top: under it 6005 is a brick thick, its arch then clears the
#                                   tyre (top 100) by 4; its legs on a plate (64..72)
SPOKES = None                     # no insert: the steel wheel's own face (fake bolts, shallow spokes)

# the turns a part takes (lib2.rot_y): which way a face looks after it
FACE_MX = 3                       # a part's +z face (side studs, a headlight) turned to look along -x
GRILLE_MX = 1                     # 2877's grooved face (-z) turned to look along -x
SHELL_SPIN = 1                    # a 1 x 4 tile on a side face turned to stand upright


def _at(m: Model, part: str, colour: int, origin: tuple, rot: int = 0, note: str = '') -> int:
    """A part off the lattice (a wheel, a wing, an axle): placed by its origin, the box check left to the app."""
    return m.add_at(part, colour, origin, lib2.rot_y(rot), note=note, check=False)


def axle(m: Model, x: float, note: str) -> dict:
    """An axle at x (LDU, on a stud line between two studs): four Technic bricks 1 x 2 across the chassis (z -40 to
    40), a Technic axle 8 through their holes, a wheel gripped on each end. Returns the parts' indices."""
    out = {'bricks': []}
    for zc in (-2, -1, 0, 1):
        out['bricks'].append(m.add('3700', WING, x / STUD - 1, CB / PLATE, zc, note=f'{note} axle brick'))
    # the axle through the whole of each wheel's hub (40..80). An axle 6 stopped at the hubs' middles and the app
    # saw no grip there: the wheel was a piece of its own and "Roll the wheels" moved nothing
    # (an axle 9, light grey, the one colour besides yellow it is made in, unseen in the hubs: 10 past each hub for
    # a half bush, red, the hub's cap that keeps the wheel on)
    out['axle'] = _at(m, '60485', lib2.LBG, (x, YA, 0), 1, note=f'{note} axle')
    # 55982's spoked face is its own +z (LDraw), the app's -z: the near wheel turned a half turn shows it outward
    for side, rot in ((1, 2), (-1, 0)):
        out[f'rim{side}'] = _at(m, '55982', LINE, (x, YA, side * WHEEL_Z), rot, note=f'{note} wheel')
        out[f'tyre{side}'] = _at(m, '30391', lib2.BLACK, (x, YA, side * WHEEL_Z), rot, note=f'{note} tyre')
        # (the half bush's origin is its middle: z 80..90)
        out[f'hub{side}'] = _at(m, '32123b', LINE, (x, YA, side * 85), 0, note=f'{note} hub cap')
    return out


def front(m: Model, louvre_spin: int = 1, plate_spin: int = 1, bumper_spin: int = 1) -> dict:
    """The lorry's front, the stepped front of its era: a bumper bar on the dumb irons (x 0..20), the tall radiator
    over the front axle (x 60..80), the narrow bonnet behind it (x 80..200, 4 wide), and apart from it, a stud
    outboard each side, the front wings: arches of curved-top bricks over the wheels, a headlamp on each crown, their
    rear legs on the running board. Returns the parts' indices by name."""
    out = {}
    P = PLATE
    S = STUD
    # -- the chassis, black: rails (z cells -2 and 1) from the dumb irons back, the axle's bricks over x 60..100
    for zc in (-2, 1):
        m.add('3460', WING, 0, 40 / P, zc, note='rail')                        # x 0..160, 40..48
        m.add('3023b', WING, 8, 40 / P, zc, note='rail')                       # x 160..200
        # the dumb irons' horns (x 0..20), side studs forward for the bumper bar
        m.add('87087', WING, 0, CB / P, zc, rot=FACE_MX, note='dumb iron')     # 48..72
        m.add('3023b', WING, 1, CB / P, zc, note='dumb iron')                  # x 20..60, 48..56
        m.add('3623', WING, 5, CB / P, zc, note='rail')                        # x 100..160
        m.add('3023b', WING, 8, CB / P, zc, note='rail')                       # x 160..200
        m.add('3024', WING, 5, 56 / P, zc, note='rail')                        # x 100..120, 56..64
        m.add('3710', WING, 5, 64 / P, zc, note='rail')                        # x 100..180, 64..72
        m.add('3024', WING, 9, 64 / P, zc, note='rail')
    out['axle'] = axle(m, XW, 'front')
    # the bumper: a pearl bar a stud high stood on the horns' side studs, ahead of everything (x -8..0)
    out['bumper'] = m.add_face('6636', LAMP, '-x', (-8, 52, -60), spin=bumper_spin, note='bumper bar')
    # the front cross member on the dumb irons (x 20..40, 8 wide): the wings' front legs on it
    m.add('3460', WING, 1, 56 / P, -4, rot=1, note='front cross member')
    for zc in (-3, 2):
        m.add('3070b', WING, 1, 64 / P, zc, note='cross member tile')
    # the starting handle under the radiator: a bar forward through a clip plate on the cross member (its clip over
    # the next stud, 10 LDU right of the middle), out past the bumper
    # over the bumper's top (72), a plate up
    m.add('3024', WING, 1, 64 / P, -1, note='starting handle mount')
    # (under the clip the cross member's own stud, clear of it: a tile there meets the clip's jaw)
    # (61252's clip holds a bar along x at the plate's top, a stud out: clip6.dat at (0, 0, -20) in its own frame)
    out['crank_clip'] = m.add('61252', WING, 1, 72 / P, -1, note='starting handle clip')
    out['crank'] = m.add_at('87994', WING, (40, 80, 10), ((0, 1, 0), (-1, 0, 0), (0, 0, 1)), note='starting handle',
                            check=False)
    # the running board: a plate 8 x 8 from under the scuttle back under the cab's doors (x 120..280), its outer
    # rows the boards; at the cab it is the rails' middle course
    m.add('41539', WING, 6, 56 / P, -4, note='running board')
    # its treads: grille tiles on the outer rows behind the wings (x 140..280), smooth tiles inboard of them beside
    # the bonnet (x 120..200), and under the cab's sides plates up to its floor (x 200..280, 64..72)
    for zc in (-4, 3):
        # the wing's tail sweeping down onto the board behind its rear leg (x 140..180): a low curved slope, its
        # high end against the leg, falling rearward into the board (the lead's look at v2: a curved-top brick
        # there, capped by a round-ended tile, stood up behind the leg in a hump and read as an S-hook)
        m.add('3023b', WING, 7, 64 / P, zc, note='wing tail')
        out.setdefault('wing_tails', []).append(m.add('11477', WING, 7, 72 / P, zc, rot=3, note='wing tail'))
        for xs in (9, 11):
            m.add('2412b', WING, xs, 64 / P, zc, note='running board tread')
        m.add('3070b', WING, 13, 64 / P, zc, note='running board tread')
    for zc in (-3, 2):
        m.add('2431', WING, 6, 64 / P, zc, note='running board')
        m.add('3710', WING, 10, 64 / P, zc, note='cab floor bearer')
    # tie plates over the chassis (x 60..200, 72..80): the radiator and bonnet stand on them
    m.add('3031', WING, 3, CT / P, -2, note='tie plate')                       # x 60..140
    m.add('3020', WING, 7, CT / P, -2, rot=1, note='tie plate')                # x 140..180
    m.add('3020', WING, 9, CT / P, -2, rot=1, note='tie plate')                # x 180..220, on under the cab
    # -- the front wings: each an arch of two curved-top bricks (6005) over its wheel, a stud outboard of the
    # bonnet (z 60..80); a leg down to the cross member in front, to the running board behind
    out['wings'] = []
    for zc in (-4, 3):
        z = zc * S + S / 2
        for xs in (1, 6):
            m.add('3024', WING, xs, 64 / P, zc, note='wing leg')
        # 6005's origin is its flat end, its leg at the far end (+z of its own frame, 30..50)
        out['wings'].append(_at(m, '6005', WING, (XW - 10, WING_TOP, z), 3, note='front wing'))
        out['wings'].append(_at(m, '6005', WING, (XW + 10, WING_TOP, z), 1, note='front wing'))
        # on the crown's two studs (112): a plate along it binding the arch's halves (x 60..100: with the radiator's
        # shell a stud deep, nothing else crossed x 80 from 104 to 168, a seam to check_design), a sidelamp on its
        # front stud the headlamp, a black tile behind it
        m.add('3023b', WING, 3, 112 / P, zc, note='wing crown', check=False)
        # the headlamp on the wing's crown beside the radiator, as the period's sat: a black headlight brick, a
        # pearl rim on its stud (which stands 4 LDU back in its face) and a clear round tile for the glass. On a
        # lamp bar of their own in front of the radiator, over the bumper, the lamps, bar and bumper read as "a
        # clumsy disjointed stack of grey slabs" (gate round 2, all six trials); drums two studs across as
        # oversized, "binoculars on a shelf" (gate round 1, both critics); clear 1 x 1 rounds straight on grey
        # bricks as eyes on stalks (the lead's look at v2)
        m.add('4070', WING, 3, 120 / P, zc, rot=FACE_MX, note='headlamp bracket')
        m.add_face('6141', LAMP, '-x', (56, 124, zc * S), note='headlamp rim', check=False)
        out.setdefault('lamps', []).append(m.add_face('98138', GLASS, '-x', (48, 124, zc * S), note='headlamp glass'))
        m.add('3070b', WING, 3, 144 / P, zc, note='headlamp bracket')
        m.add('3070b', WING, 4, 120 / P, zc, note='wing crown', check=False)
    # the cross member's studs where the lamp bar's stays stood, tiled (the middle one is the starting handle clip's)
    for zc in (-2, 1):
        m.add('3070b', WING, 1, 64 / P, zc, note='cross member tile')
    # -- the radiator (x 60..80), its face a grille from side to side (the lead's look at close-up 2: a green
    # header with a big red disc in a grey frame read as a flag): dark grey grille bricks two a course (80..152), a
    # pearl plate over them reaching back into the bonnet (152..160: it binds the radiator to the bonnet, the
    # one part across x 80 there now the shell is a stud deep), a pearl band (160..184) with a small red badge in
    # its middle and a curved crown on top, and the shell's sides thin pearl tiles on edge (z +-40..48, 104..184)
    for k in range(3):
        for zc in (-2, 0):
            m.add('2877', GRILLE, 3, (TIE + 24 * k) / P, zc, rot=GRILLE_MX, note='radiator core')
    m.add('3020', LAMP, 3, 152 / P, -2, rot=1, note='radiator head')               # x 60..100, z -40..40
    # the band: side-stud bricks (two adjacent sides at its ends: forward and out to the shell's top tile), light
    # grey (neither is made in pearl): in black, their edges under the tiles and the crown read as a dark slot
    # across the shell (critic 3)
    m.add('26604', lib2.LBG, 3, 160 / P, -2, rot=2, note='radiator band')         # studs -x, -z (probed)
    m.add('87087', lib2.LBG, 3, 160 / P, -1, rot=FACE_MX, note='radiator band')
    m.add('87087', lib2.LBG, 3, 160 / P, 0, rot=FACE_MX, note='radiator band')
    m.add('26604', lib2.LBG, 3, 160 / P, 1, rot=3, note='radiator band')          # studs -x, +z
    for z0 in (-40, 20):
        m.add_face('3070b', LAMP, '-x', (52, 164, z0), note='radiator band')
    m.add_face('3794a', LAMP, '-x', (52, 164, -20), spin=plate_spin, note='badge mount')
    out['badge'] = m.add_face('98138', LINE, '-x', (44, 164, -10), note='radiator badge')
    # the radiator's crown: a double curved slope across its top (184..200), the shell's top a bow from the front,
    # light grey (no curve is made in pearl). Flat-topped, with tiles and a filler cap on a jumper, the radiator read
    # as "a flat slab" in all six trials of gate rounds 2 and 3
    out['cap'] = m.add('93273', lib2.LBG, 3, 184 / P, -2, note='radiator crown')
    # the engine inside the bonnet, hidden (x 80..160): it bonds the shell's mounts to the bonnet's sides
    for k in range(3):
        m.add('3001', WING, 4, (TIE + 24 * k) / P, -1, note='engine')
    m.add('3020', WING, 5, 152 / P, -1, note='engine')                             # x 100..180, behind the head
    for zc, rot, face, zf in ((-2, 2, '-z', -48), (1, 0, '+z', 40)):
        # the shell's sides: one 1 x 4 tile on edge each (x 60..80, 104..184), a stud deep, hung by its top cell on
        # the band's end (the lead's look at v2: 2 x 2 tiles two studs deep read as a grey box). Under 104 the
        # front tyre turns (its top at 100). Behind it (x 80..100) the bonnet's side begins, the coachline in it
        m.add('3005', BODY, 4, TIE / P, zc, note='bonnet side')                      # 80..104
        for y in (104, 112, 120):
            m.add('3024', BODY, 4, y / P, zc, note='bonnet side')
        m.add('3024', LINE, 4, 128 / P, zc, note='coachline')
        for y in (136, 144):
            m.add('3024', BODY, 4, y / P, zc, note='bonnet side')                    # to 152, under the head
        out.setdefault('shell', []).append(
            m.add_face('2431', LAMP, face, (60, 104, zf), spin=SHELL_SPIN, note='radiator shell'))
        # the bonnet's sides, x 100..200: 80..104
        m.add('3004', BODY, 5, TIE / P, zc, note='bonnet side')               # x 100..140
        m.add('3622', BODY, 7, TIE / P, zc, note='bonnet side')               # x 140..200
        # 104..128: the louvres' side-stud brick (studs out)
        out.setdefault('louvre_mounts', []).append(
            m.add('30414', BODY, 5, 104 / P, zc, rot=rot, note='louvre mount'))  # x 100..180
        m.add('3004', BODY, 9, 104 / P, zc, note='bonnet side')               # x 180..220, into the bulkhead
        # 128..136: the red coachline
        m.add('3023b', LINE, 5, 128 / P, zc, note='coachline')                # x 100..140
        m.add('3623', LINE, 7, 128 / P, zc, note='coachline')                 # x 140..200
        # 136..160
        m.add('3010', BODY, 5, 136 / P, zc, note='bonnet side')               # x 100..180
        m.add('3005', BODY, 9, 136 / P, zc, note='bonnet side')
    # the bonnet's top (x 80..200): a plate across (160..168), then one curved profile its whole length (the lead's
    # look: "lumpy"): 2 x 2 curved slopes falling from the middle to each side (168..184), the radiator's band
    # standing a plate over its crown
    m.add('3031', BODY, 4, 160 / P, -2, note='bonnet top')                    # x 80..160
    m.add('3710', BODY, 8, 160 / P, -2, rot=1, note='bonnet top')             # x 160..180
    m.add('3020', BODY, 9, 160 / P, -2, rot=1, note='bonnet top')             # x 180..220, under the scuttle
    for y in (168, 176):
        m.add('3710', BODY, 10, y / P, -2, rot=1, note='scuttle')             # x 200..220, to 184
    for xs in (4, 6, 8):
        m.add('15068', BODY, xs, 168 / P, -2, rot=2, note='bonnet')
        m.add('15068', BODY, xs, 168 / P, 0, rot=0, note='bonnet')
    # louvres: a row of grille tiles stood upright on the side studs (88..128), slots running up; none over the
    # wheel's back (x 100..120), where the tyre turns
    for xs in (6, 7, 8):
        m.add_face('2412b', BODY, '+z', (xs * S, 88, 40), spin=louvre_spin, note='louvre')
        m.add_face('2412b', BODY, '-z', (xs * S, 88, -48), spin=louvre_spin, note='louvre')
    # the mount's first stud (x 110) covered, over the tyre's reach
    m.add_face('3070b', BODY, '+z', (5 * S, 108, 40), note='louvre mount cover')
    m.add_face('3070b', BODY, '-z', (5 * S, 108, -48), note='louvre mount cover')
    return out


def base_patch(m: Model, x0: int, x1: int, z0: int, z1: int, posts: list, rng: random.Random) -> None:
    """The close-up's ground: woven base plates over cells x0..x1, z0..z1 (studs, inclusive-exclusive), road tiles on
    top except where a post stands (posts: (x, z) cells), a black round post on each up to the chassis."""
    cells = {(x, z) for x in range(x0, x1) for z in range(z0, z1)}
    lib2.woven(m, cells, 0, lib2.DBG, rng, note='base')
    for (x, z) in posts:
        m.add('3062b', WING, x, G / PLATE, z, note='post')
    tiles = cells - set(posts)
    lib2.fill(m, tiles, G / PLATE, ROAD, rng, kind='tile', note='road')


# -- the rest of the lorry: the chassis on to the back, the cab, the dropside bed --------------------------------------

XR = 480                          # the rear axle's x: under the bed's rear third (the lead's look: long-nosed)
FLOOR = 104                       # the bed floor's bottom: over the rear tyres (their tops at 100)
DECK = FLOOR + 8                  # 112: the bed's deck, and the churn stand's platform level with it
HINGE_Y = DECK + 14               # the near dropside's hinge pin: 14 over its hinges' feet
HINGE_Z = 70                      # the pin's z: the near side's row middle (z 60..80)
BED_X = (15, 27)                  # the bed's cells along x, inclusive: x 300..560, 13 studs, longer than the bonnet
#                                   and cab together (x 40..280)
NEAR_HINGES = (17, 21, 24)        # the near dropside's hinges' first cells along x (each 2 long)
ROOF = 232                        # the cab roof's foot: on the windscreen's head
STAND = (15, 4, 6, 3)             # the churn stand's first cell x, z and its size in studs: against the near side
DRIVER_FEET = [(16, 10), (17, 10)]  # the driver's two studs on the verge behind the stand: the churn he holds out
#                                   then hangs a half stud clear of the stand's back
DRIVER_LIFT = -80.0               # his arm raised about the shoulder (degrees): the churn clear of the verge
DROP = 95.0                       # the dropside lowered (degrees): its top edge 2 LDU over the stand's front row; a
#                                   degree on, its foot meets the rave between its hinges (turn_sweep)
VALANCE_ROT = (1, 3)              # 24201 before and behind the rear wheel: each thin end toward the tyre
HOOK_ROT = {False: 2, True: 0}    # 60897's clip out of the floor's far and near edges


def chassis_rear(m: Model) -> dict:
    """The rails on from the bonnet to the bed's end (z cells -2 and 1, 40..72): plates over and under the running
    board at the cab (its middle course), bricks under the bed, the rear axle's Technic bricks between them at XR."""
    P = PLATE
    for zc in (-2, 1):
        m.add('3460', WING, 10, 40 / P, zc, note='rail')          # x 200..360
        m.add('3460', WING, 18, 40 / P, zc, note='rail')          # x 360..520
        m.add('3710', WING, 10, CB / P, zc, note='rail')          # x 200..280, 48..56
        m.add('3710', WING, 10, 64 / P, zc, note='rail')          # x 200..280, 64..72
        # under the bed the rails are plain bricks, a solid channel: Technic bricks' row of holes read as unfinished
        # in the three-quarter rear (the lead's look at LOOK3); only the axle's own bricks have holes
        m.add('3008', WING, 14, CB / P, zc, note='rail')          # x 280..440, 48..72
        m.add('3005', WING, 22, CB / P, zc, note='rail')          # x 440..460
        m.add('3005', WING, 25, CB / P, zc, note='rail')          # x 500..520
        m.add('3004', WING, 26, CB / P, zc, note='rail')          # x 520..560: across the bed's joints at 540
    # the cab's mounting between the rails, across the line where the cab's floor and the rails' bricks meet (280):
    # the cab's back and the bed's front, a stud apart, crossed nothing there from the rails to the deck, and the
    # stand's post beside them made that a seam in the projection check_design reads
    m.add('3023b', WING, 13, 64 / P, -1, note='cab mounting')
    # the rails' tails tied by a cross member under them (x 540..560): from the back two rails standing alone read
    # as legs down to the road (critic 1); and the rails' studs between the cab and the bed's front tiled over
    m.add('3710', WING, 27, 40 / P, -2, rot=1, note='rear cross member')
    m.add('2431', WING, 14, CT / P, -2, rot=1, note='chassis tile')
    return {'axle': axle(m, XR, 'rear')}


def _glass_frame(m: Model, x: int, y: float, z: int, rot: int, note: str) -> int:
    """A 1 x 2 x 2 window frame (60592) with its glass (60601) seated as 10197 seats it."""
    import detail
    f = m.add('60592', BODY, x, y, z, rot, note=note)
    detail.put(m, f, '60601', GLASS, (0, 0, 0), detail.ID, note=note + ' glass')
    return f


def _split_screen(m: Model, x: int, y: float, z: int) -> int:
    """The period's split windscreen across the cab (4 wide, a brick and two plates... two bricks tall): a black
    1 x 4 x 2 plane window frame (4863, made only in black), its two panes (4862) seated as 10159 seats them, 20 LDU
    either side of its middle."""
    import detail
    f = m.add('4863', lib2.BLACK, x, y, z, rot=1, note='windscreen frame')
    for dx in (20, -20):
        detail.put(m, f, '4862', GLASS, (dx, 0, 0), detail.ID, note='windscreen pane')
    return f


def cab(m: Model) -> dict:
    """The cab (x 200..280, z -60..60: two studs wider than the bonnet), courses woven at its corners: the bulkhead
    to the scuttle (184), a two-pane upright windscreen over it, doors with their windows and the red coachline
    carried through from the bonnet (128..136), a small back window, a steering wheel and a bench inside, and a
    cream roof whose curved front overhangs the screen by a stud (its back curved too)."""
    P = PLATE
    out = {}
    # the floor (72..80): the tie plate under the bulkhead's middle runs on from the bonnet (x 180..220)
    m.add('3795', WING, 11, CT / P, -3, rot=1, note='cab floor')               # x 220..260, z -60..60
    m.add('3666', WING, 13, CT / P, -3, rot=1, note='cab floor')               # x 260..280
    for zc in (-3, 2):
        m.add('3024', WING, 10, CT / P, zc, note='cab floor')
    # 80..104 and 136..160: the bulkhead and back across (z -60..60), the doors' bricks between them
    for y in (TIE, 136):
        m.add('3009', BODY, 10, y / P, -3, rot=1, note='bulkhead')
        m.add('3009', BODY, 13, y / P, -3, rot=1, note='cab back')
        for zc in (-3, 2):
            if y == TIE:
                m.add('3004', BODY, 11, y / P, zc, note='cab door')
            else:
                m.add('3005', BODY, 11, y / P, zc, note='cab door')
    # 104..128 and 160..184: the sides through (x 200..280), the back's middle between them; the bulkhead's
    # middle short of the bonnet's sides, which run on into it (104..128) and of its top plate (160..184)
    for y in (104, 160):
        for zc in (-3, 2):
            m.add('3010', BODY, 10, y / P, zc, note='cab side')
        m.add('3010', BODY, 13, y / P, -2, rot=1, note='cab back')
    m.add('3004', BODY, 10, 104 / P, -1, rot=1, note='bulkhead')
    # 128..136: the coachline round the cab's sides and front corners
    for zc in (-3, 2):
        m.add('3710', LINE, 10, 128 / P, zc, note='coachline')
    m.add('3710', BODY, 10, 128 / P, -2, rot=1, note='bulkhead')
    m.add('3710', BODY, 13, 128 / P, -2, rot=1, note='cab back')
    # a door handle on a side stud at each door's back edge (140..160): a flat round tile, light grey (not made in
    # pearl); a round plate there, its stud out, read as "a big silver button" (critic 2)
    out['handles'] = []
    for zc, rot, face, zf in ((-3, 2, '-z', -68), (2, 0, '+z', 60)):
        m.add('87087', BODY, 12, 136 / P, zc, rot=rot, note='door handle mount')
        out['handles'].append(m.add_face('98138', lib2.LBG, face, (240, 140, zf), note='door handle'))
    # 184..232: the windscreen (two panes on the bulkhead), the doors' windows open (the period's), the back
    # window between bricks across its corners
    out['screen'] = _split_screen(m, 10, 184 / P, -2)
    out['mirrors'] = []
    for zc, side in ((-3, -1), (2, 1)):
        # the post's foot a round plate whose bar reaches out from the cab's side (z 60..80), the mirror a tile
        # clipped on the bar's end, its face back toward the driver: the bar's line at (210, 190), the clip's
        # 6 over the tile's top
        m.add_at('32828', BODY, (210, 192, side * 50), lib2.rot_y(1 if side < 0 else 3), note='mirror arm',
                 check=False)
        for y in (192, 200):
            m.add('3024', BODY, 10, y / P, zc, note='cab post')
        m.add('3005', BODY, 10, 208 / P, zc, note='cab post')
        out['mirrors'].append(m.add_at('15712', WING, (216, 190, side * 72), ((0, -1, 0), (1, 0, 0), (0, 0, 1)),
                                       note='mirror', check=False))
        # the door's window open, its glass dropped (a frame there, six plates tall between the posts, left the
        # posts' lines unbridged to the roof)
        m.add('3069b', BODY, 11, 184 / P, zc, note='door window sill')
    _glass_frame(m, 13, 184 / P, -1, 1, 'back window')
    for zc in (-3, 1):
        for y in (184, 208):
            m.add('3004', BODY, 13, y / P, zc, rot=1, note='cab back')
    # the roof, cream, straight on the screen's and windows' heads (a brick of header over them stood the cab 104
    # over the bonnet, the period's about 60): a plate over the cab (232..240), plates reaching a stud forward over
    # the screen (240..248), curved slopes falling to the front and to the back over a flat middle (248..264)
    r = ROOF
    m.add('3032', CREAM, 10, r / P, -3, rot=1, note='roof')
    m.add('3795', CREAM, 9, (r + 8) / P, -3, rot=1, note='roof')               # x 180..220
    m.add('3795', CREAM, 11, (r + 8) / P, -3, rot=1, note='roof')              # x 220..260
    m.add('3666', CREAM, 13, (r + 8) / P, -3, rot=1, note='roof')              # x 260..280
    out['roof'] = []
    for zc in (-3, -1, 1):
        out['roof'].append(m.add('15068', CREAM, 9, (r + 16) / P, zc, rot=3, note='roof front'))
        out['roof'].append(m.add('15068', CREAM, 12, (r + 16) / P, zc, rot=1, note='roof back'))
    # a curve holds by its thin row; its thick row is hollow a plate deeper, open at the sides (the roof's sides
    # showed a stud in a slot under each): plates fill those hollows, and between the curves the crown, flush
    # with their tops (inside the curves' boxes: the audit seats them in the hollows)
    m.add('3795', CREAM, 10, (r + 16) / P, -3, rot=1, note='roof', check=False)  # x 200..240
    m.add('3666', CREAM, 12, (r + 16) / P, -3, rot=1, note='roof', check=False)  # x 240..260
    m.add('6636', CREAM, 11, (r + 24) / P, -3, rot=1, note='roof')
    # inside: a bench against the back, the steering column on the right (-z: the lorry faces -x), its wheel
    m.add('3010', WING, 12, TIE / P, -2, rot=1, note='bench')
    m.add('3710', WING, 12, 104 / P, -2, rot=1, note='bench')
    # (two studs wide all the way up: on 1 x 1 bricks the column turned on its studs carrying a wheel, and the
    # Share panel said the lorry had steering; it has none)
    for y in (TIE, 104, 128):
        m.add('3004', WING, 11, y / P, -2, rot=1, note='steering column')
    m.add('3023b', WING, 11, 152 / P, -2, rot=1, note='steering column')
    out['wheel'] = m.add('3829c01', WING, 11, 160 / P, -2, rot=1, note='steering wheel', check=False)
    return out


def churn(m: Model, x: int, y: float, z: int, note: str = 'churn', turn: float = 0.0) -> list[int]:
    """A milk churn on the stud of cell (x, z) on the surface at y plates, judged alone and in a lineup of five
    beside a photograph of a real one (refs/churn) and the driver: a tall straight body (a round plate for its foot
    ring, a round brick over it: 32 of 48, the photograph's 2.4 to 1), the shoulder band with its small handles
    hugging it (the round plate with tabs, the tabs 2 LDU proud), the round tile's lid on it, its groove the neck's
    line. Waist high to the driver, as a churn is to a man. (The lead's look: a handle a stud out at mid-body stood
    out like arms, and a cone over the body read as a vase, then, 72 tall, as a bottle as tall as his chest; a lid
    held a stud's height over the band by a tile with a bar turned over showed its open underside, a ring that read
    as a pipe fitting; a lid with a handle as a kettlebell.) turn: the band's handles turned about the churn's
    axis (degrees), as churns stand loaded by hand, never in drill (the bed's rows of identical churns read as
    "repetitive posts" in gate rounds 1-4)."""
    out = [m.add('6141', CHURN, x, y, z, note=note + ' foot'),
           m.add('3062b', CHURN, x, y + 1, z, note=note)]
    out.append(m.on_stud('33291', CHURN, x, y + 4, z, deg=turn, note=note + ' handles', check=False) if turn else
               m.add('33291', CHURN, x, y + 4, z, note=note + ' handles'))
    out.append(m.add('98138', CHURN, x, y + 5, z, note=note + ' lid'))
    return out


def _boards(m: Model, z: int, x0: int, n: int, layers: list, rng: random.Random, avoid=frozenset(),
            note: str = 'bed side') -> set:
    """Courses of 1-wide plates (or tiles) along x on row z from cell x0, n long: layers [(y plates, colour, kind
    'plate'|'tile', x0, n)], each laid to miss the joints of the one under it. Returns the last joints."""
    for (y, colour, kind, a0, k) in layers:
        avoid = lib2.run(m, lib2.TILE1 if kind == 'tile' else lib2.PLATE1, colour, a0, y, z, k, 'x', rng, avoid,
                         note=note)
    return avoid


def bed(m: Model, rng: random.Random) -> dict:
    """The dropside bed (x 300..560, z -80..80) on runners over the rails: a floor of 2 x 8 plates over the rear
    tyres, a planked deck, a headboard and a tailboard, the far side fixed, the near side a dropside on three
    tilting hinges (3937/3938) that lowers flat toward the churn stand. Each side green, a red coachline at the
    cab's height (128..136), a cream top rail; plates woven through the corners with the head and tail boards."""
    P = PLATE
    a, b = BED_X
    out = {}
    for zc in (-2, 1):
        m.add('3008', WING, a, CT / P, zc, note='bed runner')                 # x 300..460, 72..96
        m.add('3010', WING, a + 8, CT / P, zc, note='bed runner')             # x 460..540
        # the runner's end a side-stud brick facing back, a red tail lamp on it (72..96, its stud at 86)
        m.add('87087', WING, a + 12, CT / P, zc, rot=1, note='tail lamp mount')
        out.setdefault('tail_lamps', []).append(
            m.add_face('6141', LINE, '+x', (560, 76, zc * STUD), note='tail lamp'))
        m.add('3710', WING, a, 96 / P, zc, note='bed runner')                 # x 300..380
        m.add('3460', WING, a + 4, 96 / P, zc, note='bed runner')             # x 380..540
        m.add('3023b', WING, a + 12, 96 / P, zc, note='bed runner')
    m.add('41539', BODY, a, FLOOR / P, -4, note='bed floor')                  # 8 x 8, x 300..460
    m.add('3035', BODY, a + 8, FLOOR / P, -4, rot=1, note='bed floor')        # 4 x 8, x 460..540
    m.add('3460', BODY, b, FLOOR / P, -4, rot=1, note='bed floor')
    # the number plate between the tail lamps: a bracket hung under the floor's end, its face to the back, a black
    # tile on it
    out['plate_bracket'] = m.add_at('99781', WING, (550, FLOOR, 0), lib2.rot_y(1), note='number plate bracket',
                                    check=False)
    # (lying across the bracket's face, centred: stood upright it hung off one stud, off the middle and up over the
    # tailboard, a slab, critic 1)
    out['number_plate'] = m.add_face('3069b', WING, '+x', (564, 84, -20), spin=1, note='number plate', check=False)
    # under the floor's overhang: a cross-bearer's end (inverted slopes, their slope out) behind the cab; over each
    # rear wheel a valance before and behind it, an inverted curve hung from the floor's edge (88..104), its thin
    # end to the tyre (2 clear of it at the top), as a platform lorry's rear wings were; rope hooks along the
    # floor's edge between them; and on the near side a toolbox between the cab and the rear wheel, its handle
    # under the dropside
    m.add('3665a', WING, a, 80 / P, 2, rot=0, note='bearer')
    m.add('3665a', WING, a, 80 / P, -4, rot=2, note='bearer')
    out['valances'] = []
    for zc in (-4, 3):
        out['valances'] += [m.add('24201', WING, 20, 88 / P, zc, rot=VALANCE_ROT[0], note='rear valance'),
                            m.add('24201', WING, 26, 88 / P, zc, rot=VALANCE_ROT[1], note='rear valance')]
    out['hooks'] = []
    # (placed by the box's low corner: on the far side the clip is that corner, half a stud past the edge; none on
    # the near side, where the churn stand stands against the floor's edge)
    for xs, zc in ((17, -4.5), (19, -4.5)):
        out['hooks'].append(m.add('60897', WING, xs, 96 / P, zc, rot=HOOK_ROT[zc > 0], note='rope hook'))
    # (a plain lid: a handle on it ran out into the churn stand's platform against the side, or turned in, into
    # the floor)
    out['toolbox'] = [m.add('3023b', WING, a + 2, 96 / P, 3, note='toolbox lid'),
                      m.add('3024', WING, a + 4, 96 / P, 3, note='toolbox lid'),
                      m.add('3622', WING, a + 2, 72 / P, 3, note='toolbox')]
    d = DECK / P
    # the far side (z cell -4): through the corners on its 1st and 3rd courses
    # (the red line a course under the cream rail, as on the dropside, which carries its own)
    far = [(d, BODY, 'plate', a, b - a + 1), (d + 1, BODY, 'plate', a + 2, b - a - 3),
           (d + 2, BODY, 'plate', a, b - a + 1), (d + 3, LINE, 'plate', a + 1, b - a - 1),
           (d + 4, CREAM, 'tile', a + 1, b - a - 2)]
    _boards(m, -4, a, 0, far, rng, note='far side')
    # the cream capping turns the far back corner in one piece, a corner tile over the side's and tail's ends; on
    # the second course corner plates lock the far side to the head and tail boards
    out['corner'] = m.add('14719', CREAM, b - 1, d + 4, -4, rot=2, note='far side capping corner')
    # (the front one's box takes in the cell its L leaves open, where a churn stands: the audit's meshes judge it)
    out['corner_plates'] = [m.add('2420', BODY, a, d + 1, -4, rot=3, note='far corner plate', check=False),
                            m.add('2420', BODY, b - 1, d + 1, -4, rot=2, note='far corner plate')]
    # the head and tail boards (x cells a and b): across, short of the far corner where the side runs through
    for x, top in ((a, 9), (b, 5)):
        for k in range(top):
            through = k in (0, 2)
            z0 = -3 if through else -4
            if (x == b and k == top - 1) or k == 1:
                z0 = -2                         # the capping corner or the corner plate has the first two cells
            # the headboard's top course a cream plate: a black lattice rack stands on it, over the churns' lids
            head_top = x == a and k == top - 1
            colour = CREAM if k == top - 1 else (LINE if k == 3 else BODY)
            kind = 'tile' if (k == top - 1 and not head_top) else 'plate'
            lib2.run(m, lib2.TILE1 if kind == 'tile' else lib2.PLATE1, colour, x, d + k, z0, 3 - z0 + 1, 'z', rng,
                     note='headboard' if x == a else 'tailboard')
    out['rack'] = [m.add('3633', WING, a, d + 9, zc, rot=1, note='headboard rack') for zc in (-4, 0)]
    # the near side (z cell 3): tilting hinges on the floor's edge, the rave between them (a plate and a tile, to
    # 128), the board on the hinges' tops (136..152): a red plate and a cream tile. The pin stands 10 under the
    # board and 10 inside its face, so the board's foot swings down through the 10 nearest the pin: a rave up to
    # the board's foot (the red tile it had) was cut 4 LDU deep from 8 degrees to 75 (turn_sweep, the audit)
    # (the hinges black: in black (critic 1) and in the line's red (critic 2) they read as open pockets, the churns
    # showing through the slot beside them; the slot now has a green lining behind it, below)
    out['hinges'] = []
    for hx in NEAR_HINGES:
        m.add('3937', WING, hx, d, 3, note='dropside hinge')
        out['hinges'].append(m.add('3938', WING, hx, d + 1, 3, note='dropside hinge top', check=False))
    hinge_cells = {hx + i for hx in NEAR_HINGES for i in (0, 1)}
    gaps, run_at = [], None
    for x in range(a + 1, b):
        if x in hinge_cells:
            if run_at is not None:
                gaps.append((run_at, x - run_at))
                run_at = None
        elif run_at is None:
            run_at = x
    if run_at is not None:
        gaps.append((run_at, b - run_at))
    for (x0, n) in gaps:
        _boards(m, 3, x0, n, [(d, BODY, 'plate', x0, n), (d + 1, BODY, 'tile', x0, n)], rng,
                note='near side filler')
    n0 = m.count()
    _boards(m, 3, a + 1, b - a - 1, [(d + 3, LINE, 'plate', a + 1, b - a - 1),
                                      (d + 4, CREAM, 'tile', a + 1, b - a - 1)], rng, note='dropside')
    out['board'] = list(range(n0, m.count())) + out['hinges']
    # the deck: timber planks along x between the boards, a stud left under each churn. The load runs from the
    # headboard back to the tailboard in three rows, a stud between churns (the lead's look: the back half was an
    # empty green tray), the row by the dropside left for the churns coming across
    # (the odd columns: the far corners' L plates take in the cells beside the head and tail boards)
    # The near row's first two churns are gone to the stand beside them, two gaps of bare planks by the dropside: the
    # load being unloaded, not a grid (gate rounds 1-4: "repetitive churns", "plain bed").
    out['churn_cells'] = [(x, z) for x in range(a + 2, b, 2) for z in (-3, -1, 1)
                          if not (z == 1 and x < a + 6)]
    # the near side's lining (z cell 2, d+1..d+3): a green kerb inside the dropside, the back of the plate-high slot
    # between the rave and the lowered side's board (that slot is the board's foot's swing; through it the churns
    # showed, and both critics read the near side as open pockets). It stands at the pin's inner side under the
    # board's inner corner, where the board never swings (turn_sweep)
    lining = {(x, 2) for x in range(a + 1, b)}
    deck = {(x, z) for x in range(a + 1, b) for z in range(-3, 3)} - set(out['churn_cells']) - lining
    lib2.fill(m, deck, d, TIMBER, rng, kind='tile', note='deck', along='x')
    lib2.fill(m, lining, d, TIMBER, rng, kind='plate', note='deck', along='x')
    lib2.fill(m, lining, d + 1, BODY, rng, kind='plate', note='near side lining', along='x')
    lib2.fill(m, lining, d + 2, BODY, rng, kind='tile', note='near side lining', along='x')
    for (x, z) in out['churn_cells']:
        # a plate level with the planks, the churn on its stud
        m.add('3024', TIMBER, x, d, z, note='deck')
        churn(m, x, d + 1, z, note='churn on the bed', turn=45.0 if (x // 2 + z) % 2 else 0.0)
    return out


def stand(m: Model, rng: random.Random, x0: int = 15, z0: int = 4, w: int = 6, depth: int = 3,
          y_ground: float = 3) -> dict:
    """The churn stand on the verge against the bed's near side: four timber posts (round bricks) and a platform of
    plates planked with tiles, its top level with the bed's floor (112), churns waiting on its back two rows. Its
    front row is left bare: the dropside lowered rests on it, the bridge the churns slide across."""
    P = PLATE
    out = {'churns': []}
    posts = [(x0, z0), (x0 + w - 1, z0), (x0, z0 + depth - 1), (x0 + w - 1, z0 + depth - 1)]
    k = int(round((96 / P - y_ground) / 3)) - 1
    for (x, z) in posts:
        for i in range(k):
            m.add('3062b', TIMBER, x, y_ground + 3 * i, z, note='stand post')
    # two bearers of log bricks along the front and back, from post to post (72..96)
    yb = y_ground + 3 * k
    for z in (z0, z0 + depth - 1):
        m.add('30137', TIMBER, x0, yb, z, note='stand bearer')                    # 1 x 4 log
        m.add('30136', TIMBER, x0 + 4, yb, z, note='stand bearer')                # 1 x 2 log
    top = yb + 3                                                   # 96
    m.add('3795', TIMBER, x0, top, z0, note='stand platform')      # 6 x 2
    m.add('3666', TIMBER, x0, top, z0 + 2, note='stand platform')
    # the waiting churns on the back two rows, in no drill order
    out['spots'] = [(x0, z0 + 2), (x0 + 1, z0 + 1), (x0 + 3, z0 + 2), (x0 + 4, z0 + 1), (x0 + 5, z0 + 2)]
    planks = {(x, z) for x in range(x0, x0 + w) for z in range(z0, z0 + depth)} - set(out['spots'])
    lib2.fill(m, planks, top + 1, TIMBER, rng, kind='tile', note='stand planks', along='x')
    for (x, z) in out['spots']:
        m.add('3024', TIMBER, x, top + 1, z, note='stand planks')
        out['churns'] += churn(m, x, top + 2, z, note='churn on the stand')
    out['top'] = top + 2
    return out


# (only between the rails, two studs wide, at the axles and under the cab: posts under the rails at the bed's middle
# and its tail stood in the back view as legs down to the road)
SUPPORTS = [(3, -1, [40]), (3, 0, [40]), (7, -1, [40, 48]), (7, 0, [40, 48]), (12, -1, [40, 48]),
            (12, 0, [40, 48]), (23, -1, [40]), (23, 0, [40])]
# the road's tiles, long ones first: tarmac laid in long strips along the road
ROAD_TILES = [(2, 6, '69729'), (2, 4, '87079'), (2, 3, '26603'), (2, 2, '3068b'), (1, 4, '2431'), (1, 3, '63864'),
              (1, 2, '3069b'), (1, 1, '3070b')]
# the verge's growth (x, z cell, kind, quarter turns): low tufts in two greens and a few white flowers, gathered
# where a mower never reaches, round the stand's legs and two small clumps away from them; never on an edge cell.
# All of it under a figure's knee: the lead's look at LOOK3 read grass stems (15279) a figure tall as giant
# fiddleheads, standing in front of the lorry's side in its elevation; at v2, one clump stamped about
# ten times at even spacing; on the mill's rise, lone tufts as dropped pieces. A tuft's leaves reach a cell into
# +x and +z turned 0, +x and -z turned 1, -x and -z turned 2, -x and +z turned 3 (32607): each is turned to reach
# away from its neighbours and the stand's posts.
VERGE_GROWTH = [(14, 5, 'tuft', 2), (13, 6, 'flower', 0), (14, 7, 'tuft2', 3),
                (21, 5, 'tuft2', 1), (22, 6, 'tuft', 0), (21, 7, 'flower', 0),
                (5, 8, 'tuft', 2), (6, 9, 'flower', 0),
                (26, 5, 'tuft2', 2), (27, 7, 'flower', 0)]
# the worn earth where the driver walks between the road and the stand: dark tan tiles, an uneven patch
EARTH = ({(x, 7) for x in range(15, 20)} | {(x, 8) for x in range(15, 21)} | {(x, 9) for x in range(15, 21)}
         | {(x, 10) for x in range(15, 20)})
EARTH_COLOUR = lib2.DARK_TAN
# a farm track across the verge's far end from the road to the field beyond the base's edge: two ruts of earth,
# grass between them (the verge before the lorry's bonnet was a plain sheet: "sparse flat base" in gate rounds 1-3)
# The ruts bend a stud toward the base's end halfway out (two straight stripes read as stripes, critic 3).
TRACK = {(x, z) for x in (1, 3) for z in range(4, 8)} | {(x, z) for x in (2, 4) for z in range(8, 11)}
# (no milestone: a white quarter dome read as an egg or a shark's fin, a 2 x 1 curved-top brick as a quarter round
# lying in the grass, a 1 x 2 curved top as a headstone; the verge is shallower instead, critic 2 and gate round 1's
# "sparse flat base" in all six trials: the base ends a row past the driver and a row past the lorry's far side)


def ground(m: Model, rng: random.Random, x0: int = -2, x1: int = 30, z0: int = -5, z1: int = 11,
           verge_z: int = 4, stand_posts=(), feet=()) -> dict:
    """The base: woven plates (0..16), the road's tiles (16..24) under the lorry and to the verge, the lorry on
    hidden black posts in its own shadow; the grass verge a plate higher (one edge against the road, the lorry
    pulled in tight to it), its top smooth, studs left for the stand's posts, plates with studs for the driver's
    feet (feet: cells) level with its top."""
    P = PLATE
    cells = {(x, z) for x in range(x0, x1) for z in range(z0, z1)}
    lib2.woven(m, cells, 0, lib2.DBG, rng, note='base')
    road = {(x, z) for (x, z) in cells if z < verge_z}
    posts = {(x, z) for (x, z, _) in SUPPORTS}
    # the posts side by side (z -1 and 0) are one post two studs wide: on round 1 x 1 posts alone the app read the
    # whole lorry as turning on a stud with its wheels, and the Share panel said it had steering
    paired = {x for (x, z, _) in SUPPORTS if z == -1 and (x, 0) in {(a, b) for (a, b, _) in SUPPORTS}}
    for (x, z, plates) in SUPPORTS:
        if x in paired:
            if z == -1:
                m.add('3004', WING, x, G / P, -1, rot=1, note='post')
                for y in plates:
                    m.add('3023b', WING, x, y / P, -1, rot=1, note='post')
            continue
        m.add('3062b', WING, x, G / P, z, note='post')
        for y in plates:
            m.add('3024', WING, x, y / P, z, note='post')
    lib2.fill(m, road - posts, G / P, ROAD, rng, note='road', along='x', table=ROAD_TILES)
    verge = cells - road
    lib2.fill(m, verge, G / P, VERGE, rng, kind='plate', note='verge')
    # the verge's top: one green, one height, with clumps of growth on studs left bare for them, the worn earth by
    # the stand; never a speckle across it. Round each clump its cells are plates, studs up: rough grass about the
    # plants, mown tiles between (all tiles read as "a flat, shiny floor", critic 3)
    keep = set(stand_posts) | set(feet)
    growth = {}
    for (x, z, what, rot) in VERGE_GROWTH:
        if (x, z) in cells and (x, z) not in keep and (x, z) not in EARTH | TRACK:
            growth[(x, z)] = (what, rot)
    earth = ((EARTH | TRACK) & verge) - keep
    mown = verge - keep - set(growth) - earth
    rough = {(x + i, z + k) for (x, z) in growth for i in (-1, 0, 1) for k in (-1, 0, 1)} & mown
    lib2.fill(m, mown - rough, G / P + 1, VERGE, rng, kind='tile', note='verge grass')
    lib2.fill(m, rough, G / P + 1, VERGE, rng, kind='plate', note='verge rough grass')
    lib2.fill(m, earth, G / P + 1, EARTH_COLOUR, rng, kind='tile', note='verge earth')
    for (x, z) in feet:
        m.add('3024', EARTH_COLOUR if (x, z) in EARTH else VERGE, x, G / P + 1, z, note='verge: under a foot')
    for (x, z), (what, rot) in sorted(growth.items()):
        part, colour = {'tuft': ('32607', lib2.GREEN), 'tuft2': ('32607', lib2.BRIGHT_GREEN),
                        'flower': ('24866', lib2.WHITE)}[what]
        # each on a plate filling its cell to the verge's top (in the tiles' hole a stem stood in a dark square),
        # a tuft's leaves lying over the tiles round it
        m.add('3024', VERGE, x, G / P + 1, z, note='verge under ' + what)
        # placed by its origin, the stud's axis (a turned tuft's box, its leaves, moves its low corner off the stud)
        m.add_at(part, colour, (x * STUD + STUD / 2, G + 3 * P, z * STUD + STUD / 2), lib2.rot_y(rot),
                 note=f'verge {what}')
    return {'verge_top': G / P + 1}


def lorry(seed: int = 5) -> tuple:
    """The whole scene: the lorry on its road, the churn stand on the verge, the driver at it."""
    rng = random.Random(seed)
    m = Model('dairy lorry')
    info = {'front': front(m)}
    info['rear'] = chassis_rear(m)
    info['cab'] = cab(m)
    info['bed'] = bed(m, rng)
    # the stand against the bed's near side by its front half (x 300..420, clear of the rear wheel), the lorry
    # pulled in tight to it as the period did: the dropside lowered lies on its front row
    sx, sz, sw, sd = STAND
    corners = [(sx, sz), (sx + sw - 1, sz), (sx, sz + sd - 1), (sx + sw - 1, sz + sd - 1)]
    ground(m, rng, stand_posts=corners, feet=DRIVER_FEET)
    info['stand'] = stand(m, rng, sx, sz, sw, sd, y_ground=G / PLATE + 1)
    # the driver on the verge behind the stand, facing it, lifting a churn up onto it in the hand on the side the
    # Hero sees (-x): at minifig scale a stand at the bed's height is at his shoulders, so he lifts from the
    # ground, the churn hanging clear of the stand's back
    fx, fz = DRIVER_FEET[0]
    info['driver'] = lifting_driver(m, fx, G / PLATE + 2, fz, 2, lift=DRIVER_LIFT, hand='right')
    return m, info


def _rx(deg: float) -> tuple:
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return ((1, 0, 0), (0, c, -s), (0, s, c))


def _rz(deg: float) -> tuple:
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return ((c, -s, 0), (s, c, 0), (0, 0, 1))


def _flat(M: tuple) -> tuple:
    return tuple(v for row in M for v in row)


# the hand's grip, in its own LDraw frame (3820's own !HELP): its middle, and its axis (the hand's 14.5 degrees)
GRIP_AT = (0.0, -0.8229, -9.8948)
GRIP_AXIS = (0.0, 0.968148, 0.25038)
HANDLE_AT = (0.0, 2.0, -20.0)      # 26047's handle bar: its middle, in the plate's LDraw frame (its bar along x)


CAP = 308                          # the driver's flat cap, dark brown: the period's (a peaked cap read as modern)
TROUSERS = lib2.DBG
# his head (a thick moustache) turned a quarter to his left, looking down the road: facing the stand his back was
# all the Hero showed of him, with no face (critic 1)
LOOK_LEFT = ((0, 0, -1), (0, 1, 0), (1, 0, 0))


def lifting_driver(m: Model, x: int, y: float, z: int, rot: int, lift: float = -45.0, steady: float = -20.0,
                   hand: str = 'right', note: str = 'driver') -> dict:
    """The driver on two studs (x, x + 1 along x at row z) on the surface at y plates, facing +z turned rot quarter
    turns, lifting a churn: one arm (hand) forward and up (lift degrees about the shoulder, 3818's own !HELP: -45 =
    lower arm horizontal, more negative raises it), the hand turned on its wrist till its grip lies level across
    him, a churn hanging from it by one handle; the other arm a little forward (steady). The figure's parts are
    lib2's standing figure's (10020's minifig 1) in a flat cap. The churn is held by the hand's grip about its
    handle's bar, as a figure holds a bar. Returns {'figure': [...], 'churn': [...]}."""
    skin = lib2.YELLOW
    arms = {'right': ((15.5, -63.99, -0.1), ((0.99, 0.17, 0), (-0.17, 0.99, 0), (0, 0, 1)),
                      (23.66, -46.13, -10.0), ((0.99, 0.12, -0.12), (-0.17, 0.7, -0.7), (0, 0.71, 0.71))),
            'left': ((-15.5, -63.99, -0.1), ((0.99, -0.17, 0), (0.17, 0.99, 0), (0, 0, 1)),
                     (-23.66, -46.13, -10.0), ((0.99, -0.12, 0.12), (0.17, 0.7, -0.7), (0, 0.71, 0.71)))}

    def swing(S, H, Mh, deg, wrist):
        Q = _rx(deg)
        d = tuple(H[i] - S[i] for i in range(3))
        h = tuple(S[i] + v for i, v in enumerate(lib2.apply(Q, d)))
        return Q, h, lib2.mul(lib2.mul(Q, Mh), _rz(wrist))

    S, _, H, Mh = arms[hand]

    # the wrist's turn that lays the grip level and across (along x): the bar then lies across the figure
    def level(wrist):
        _, _, M = swing(S, H, Mh, lift, wrist)
        g = lib2.apply(M, GRIP_AXIS)
        return abs(g[1]) + abs(g[2])
    wrist = min((w * 0.5 for w in range(-360, 361)), key=level)
    pose = {hand: swing(S, H, Mh, lift, wrist)}
    other = 'left' if hand == 'right' else 'right'
    pose[other] = swing(arms[other][0], arms[other][2], arms[other][3], steady, 0.0)
    h_a, mh_a = pose[hand][1], pose[hand][2]
    grip = tuple(h_a[i] + v for i, v in enumerate(lib2.apply(mh_a, GRIP_AT)))
    # dark grey work trousers: classic blue legs read as 1980s Town (the lead's look at LOOK3)
    group = [('3816c', TROUSERS, (0, -28, 1.25), None),
             ('3817c', TROUSERS, (0, -28, 1.25), None),
             ('3815b', TROUSERS, (0, -40, 0), None),
             ('973', lib2.WHITE, (0, -72, 0), None),
             ('3819', lib2.WHITE, arms['right'][0], lib2.mul(pose['right'][0], arms['right'][1])),
             ('3818', lib2.WHITE, arms['left'][0], lib2.mul(pose['left'][0], arms['left'][1])),
             ('3820', skin, pose['right'][1], pose['right'][2]),
             ('3820', skin, pose['left'][1], pose['left'][2]),
             ('3626bp0c', skin, (0, -96, 0), LOOK_LEFT),
             ('2514', CAP, (0, -96, 0), LOOK_LEFT)]
    # the churn: its handle plate turned a half turn (the handle back toward the figure), the bar's middle in the
    # grip's, in the band's place; the body and foot under it, the lid on it (each part's origin is its top).
    # churn()'s outline and height with a handle to hold in place of the plate with tabs
    half = ((-1, 0, 0), (0, 1, 0), (0, 0, -1))
    hb = lib2.apply(half, HANDLE_AT)
    p = tuple(grip[i] - hb[i] for i in range(3))
    held = [('26047', CHURN, p, half),
            ('3062b', CHURN, (p[0], p[1] + 8, p[2]), None),
            ('6141', CHURN, (p[0], p[1] + 32, p[2]), None),
            ('98138', CHURN, (p[0], p[1] - 8, p[2]), None)]
    R = lib2.rot_y(rot)
    feet = ((x + 1) * STUD, y * PLATE, z * STUD + STUD / 2) if rot % 2 == 0 else \
        (x * STUD + STUD / 2, y * PLATE, (z + 1) * STUD)
    I3 = ((1, 0, 0), (0, 1, 0), (0, 0, 1))
    out = {'figure': [], 'churn': []}
    for key, rows in (('figure', group), ('churn', held)):
        for (part, colour, pos, mat) in rows:
            o, M = lib2.from_ldraw(pos, _flat(mat or I3))
            w = lib2.apply(R, o)
            out[key].append(m.add_at(part, colour, tuple(feet[i] + w[i] for i in range(3)), lib2.mul(R, M),
                                     note=note if key == 'figure' else 'churn lifted', check=False))
    return out


def turned_about_x(m: Model, idx: list, pin: tuple, degrees: float) -> Model:
    """A copy of m with parts idx turned `degrees` about the line along x through pin (y, z): the dropside as
    play_motion leaves it."""
    a = math.radians(degrees)
    c, s = math.cos(a), math.sin(a)
    R = ((1, 0, 0), (0, c, -s), (0, s, c))
    out = Model(m.name)
    turning = set(idx)
    for i, p in enumerate(m.parts):
        if i in turning:
            o = p['origin']
            d = lib2.apply(R, (0.0, o[1] - pin[0], o[2] - pin[1]))
            M = tuple(tuple(round(v, 6) for v in row) for row in lib2.mul(R, p['M']))
            out.add_at(p['part'], p['colour'], (o[0], pin[0] + d[1], pin[1] + d[2]), M, note=p['note'], check=False)
        else:
            out.add_at(p['part'], p['colour'], p['origin'], p['M'], note=p['note'], check=False)
    return out


def turn_sweep(m: Model, moving: list, pin: tuple, degrees: float, step: float = 2.0) -> list:
    """Where the dropside meets the model as it lowers: its parts (`moving`) laid at every `step` degrees up to
    `degrees` about the line along x through pin (y, z), each one's exact box against every part that stays.
    The hinge tops turn inside their bases, so those pairs are left out. Returns [(degrees, moving part's note,
    part, note)] at the first angle anything meets, or []."""
    moving = list(moving)
    turning = set(moving)
    stay = [(i, lib2._obb_of(p['part'], p['M'], p['origin'])) for i, p in enumerate(m.parts)
            if i not in turning and p['part'] != '3937']
    for k in range(1, int(abs(degrees) // step) + 1):
        a = math.copysign(k * step, degrees)
        t = turned_about_x(m, moving, pin, a)
        hits = []
        for i in moving:
            q = t.parts[i]
            if q['part'] == '3938':
                continue
            ob = lib2._obb_of(q['part'], q['M'], q['origin'])
            for j, oo in stay:
                if lib2._obb_hit(ob, oo, tol=1.0):
                    hits.append((a, q['note'], m.parts[j]['part'], m.parts[j]['note']))
        if hits:
            return hits
    return []


def dropside_lines(m: Model, hinge: int, degrees: float = None, seconds: float = 3.0) -> list[str]:
    """The second motion, "Lower the dropside": the near side's board turned down on its hinges onto the stand's
    front row, eased."""
    degrees = DROP if degrees is None else degrees
    name = 'Lower the dropside'
    return [f'0 !BRICKWORKS MOTION "{name}" AFTER "" SECONDS {lib2._num(seconds)}',
            f'0 !BRICKWORKS MOTION_TRACK "{name}" 1 TURN AT 0 JOINT {_ref(m, hinge)}',
            f'0 !BRICKWORKS MOTION_KEY "{name}" 1 0 0 EASE',
            f'0 !BRICKWORKS MOTION_KEY "{name}" 1 {lib2._num(seconds)} {lib2._num(degrees)} EASE']


def closeup(seed: int = 3) -> tuple:
    rng = random.Random(seed)
    m = Model('lorry front')
    info = front(m)
    # posts under the frame's middle, in its shadow: under the axle's bricks and under the running board
    base_patch(m, -2, 11, -5, 5, [(3, -1), (3, 0), (7, -1), (7, 0)], rng)
    for zc in (-1, 0):
        m.add('3024', WING, 3, 40 / PLATE, zc, note='post')
        m.add('3024', WING, 7, 40 / PLATE, zc, note='post')
        m.add('3024', WING, 7, CB / PLATE, zc, note='post')
    return m, info


def wheel_lines(m: Model, axles: list, seconds: float = 4.0, degrees: float = 720.0) -> list[str]:
    """The motion "Roll the wheels": every axle turned `degrees` in `seconds`, linear (a wheel rolls at one speed),
    each a track on its axle's joint in its Technic bricks."""
    name = 'Roll the wheels'
    out = [f'0 !BRICKWORKS MOTION "{name}" AFTER "" SECONDS {lib2._num(seconds)}']
    for k, a in enumerate(axles, 1):
        out += [f'0 !BRICKWORKS MOTION_TRACK "{name}" {k} TURN AT 0 JOINT {_ref(m, a)}',
                f'0 !BRICKWORKS MOTION_KEY "{name}" {k} 0 0 LINEAR',
                f'0 !BRICKWORKS MOTION_KEY "{name}" {k} {lib2._num(seconds)} {lib2._num(degrees)} LINEAR']
    return out


def wheels_turned(m: Model, axles: list[dict], degrees: float) -> Model:
    """A copy of m with every axle's turning parts (axle, rims, tyres, spoked inserts) turned `degrees` about the
    axle's line, as play_motion leaves them: the stills of a turn at two positions, square on."""
    a = math.radians(degrees)
    c, s = math.cos(a), math.sin(a)
    R = ((c, -s, 0), (s, c, 0), (0, 0, 1))
    out = Model(m.name)
    turning = {}
    for ax in axles:
        centre = m.parts[ax['axle']]['origin']
        for k, i in ax.items():
            if k != 'bricks':
                turning[i] = centre
    for i, p in enumerate(m.parts):
        if i in turning:
            o = turning[i]
            d = lib2.apply(R, tuple(p['origin'][j] - o[j] for j in range(3)))
            M = tuple(tuple(round(v, 6) for v in row) for row in lib2.mul(R, p['M']))
            out.add_at(p['part'], p['colour'], tuple(o[j] + d[j] for j in range(3)), M, note=p['note'], check=False)
        else:
            out.add_at(p['part'], p['colour'], p['origin'], p['M'], note=p['note'], check=False)
    return out


def yawed(m: Model, degrees: float, about: tuple) -> Model:
    """A copy of m turned `degrees` about the upright through `about` (x, z, LDU): a square-on picture of a face the
    app's named views do not look at (its 'side' looks from +x)."""
    R = lib2.yaw(degrees)
    out = Model(m.name)
    for p in m.parts:
        d = lib2.apply(R, (p['origin'][0] - about[0], p['origin'][1], p['origin'][2] - about[1]))
        out.add_at(p['part'], p['colour'], (about[0] + d[0], d[1], about[1] + d[2]), lib2.mul(R, p['M']),
                   note=p['note'], check=False)
    return out


def _ref(m: Model, i: int) -> str:
    p = m.parts[i]
    ox, oy, oz = p['origin']
    return f'PART {p["part"]} {p["colour"]} ' + ' '.join(lib2._num(v) for v in (ox, -oy, -oz))


def write(m: Model, path, title: str, motions: list[str]) -> Path:
    path = Path(path)
    head = [f'0 {title}', f'0 Name: {path.name}', '0 Author: BrickManBill', '0 !LDRAW_ORG Unofficial_Model']
    path.write_text('\n'.join(head + motions + [''] + m.ldr_lines()) + '\n', encoding='utf-8')
    return path


TITLE = 'Dairy lorry'


def motions(m: Model, info: dict) -> list[str]:
    """Both motions as the file keeps them: the wheels rolled (both axles), the near dropside lowered."""
    axles = [info['front']['axle']['rim1'], info['rear']['axle']['rim1']]
    return (wheel_lines(m, axles, seconds=4.0, degrees=720.0)
            + dropside_lines(m, info['bed']['hinges'][0]))


def report(m: Model, f: Path) -> None:
    import signalbox
    import vocab
    ids = [p['part'] for p in m.parts if not vocab.skipped(p['part'])]
    print(f, m.count(), 'parts', len(set(ids)), 'shapes')
    for p in m.problems[:30]:
        print('  ', p)
    print('seams', signalbox.seams(m)[:8])


def write_scene(out: Path) -> tuple:
    """The scene and its stills' variants: lorry.ldr (both motions in it), lorry_wheels135.ldr (the wheels turned
    135 degrees), lorry_dropped.ldr (the dropside down), lorry_r180.ldr (turned to show its front square on from
    the app's 'side' view)."""
    m, info = lorry()
    f = write(m, out / 'lorry.ldr', TITLE, motions(m, info))
    report(m, f)
    write(wheels_turned(m, [info['front']['axle'], info['rear']['axle']], 135.0), out / 'lorry_wheels135.ldr',
          TITLE + ', wheels turned 135 degrees', [])
    write(turned_about_x(m, info['bed']['board'], (HINGE_Y, HINGE_Z), DROP), out / 'lorry_dropped.ldr',
          TITLE + ', the dropside lowered onto the stand', [])
    write(yawed(m, 180.0, (280, 0)), out / 'lorry_r180.ldr', TITLE + ', turned to face +x', [])
    print('turn_sweep', turn_sweep(m, info['bed']['board'], (HINGE_Y, HINGE_Z), DROP)[:6])
    # the stills between, for the audit's exact meshes: the wheels every 30 degrees of a half turn (round parts,
    # but the rims' spokes are not), the dropside every 15 degrees down
    sw = out / 'sweep'
    sw.mkdir(exist_ok=True)
    for deg in (30, 60, 90, 120, 150, 180):
        write(wheels_turned(m, [info['front']['axle'], info['rear']['axle']], float(deg)), sw / f'wheels{deg}.ldr',
              TITLE + f', wheels turned {deg} degrees', [])
    for deg in (15, 30, 45, 60, 75, 90):
        write(turned_about_x(m, info['bed']['board'], (HINGE_Y, HINGE_Z), float(deg)), sw / f'dropside{deg}.ldr',
              TITLE + f', the dropside {deg} degrees down', [])
    return m, info


def main(argv: list[str]) -> int:
    out = Path(argv[1]) if len(argv) > 1 else Path('.')
    what = argv[2] if len(argv) > 2 else 'closeup'
    out.mkdir(parents=True, exist_ok=True)
    if what == 'full':
        write_scene(out)
    if what == 'closeup':
        import signalbox
        import vocab
        m, info = closeup()
        # a turn that is not a multiple of the insert's 36 degrees, so the two positions show it
        f = write(m, out / 'lorry_front.ldr', 'Dairy lorry: the front',
                  wheel_lines(m, [info['axle']['rim1']], seconds=2.0, degrees=135.0))
        ids = [p['part'] for p in m.parts if not vocab.skipped(p['part'])]
        print(f, m.count(), 'parts', len(set(ids)), 'shapes')
        for p in m.problems[:30]:
            print('  ', p)
        print('seams', signalbox.seams(m)[:6])
        write(wheels_turned(m, [info['axle']], 135.0), out / 'lorry_front_turned.ldr', 'Dairy lorry: the front, wheels '
              'turned 135 degrees', [])
        write(yawed(m, 180.0, (80, 0)), out / 'lorry_front_r180.ldr', 'Dairy lorry: the front, turned to face +x', [])
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
