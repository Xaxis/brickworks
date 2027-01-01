"""mill: a post mill on a rise (showcase15, January's "It moves"): sails that really turn on a Technic windshaft
and drive the stones, a buck that turns on its post, on a rise whose cut face shows its rock.

A post mill is a timber body (the buck) that sits on one great upright post, so the whole mill can be turned into
the wind by the long tailpole at its back; the sails turn on a windshaft that comes out through the front of the
buck (the breast), and inside a brake wheel on the windshaft drives the stones below. What it answers:

- **The moving part done properly** (`sail_cross`, `windshaft`): the sails are one rigid cross built flat, studs
  out, round a 2 x 2 round brick gripped on a Technic axle (the poll end), then stood up in front of the breast.
  The axle runs through a Technic brick in the breast wall (a round hole: it turns) and a Technic beam across the
  buck behind (the second bearing). Between them the brake wheel, a 24-tooth crown gear, meshes with an 8-tooth
  wallower on an upright stone spindle (the offset official sets mesh them at, read from 8032-1's files), and the
  spindle stands on a turntable under the runner stone: sails, brake wheel, wallower and stone turn together, and
  the file carries the motion ("Turn the sails") that the app plays through those joints. Each sail is a light
  frame a plate or two thick: the whip a one-stud plate run, bars across it and a hemlath along the far edge, open
  between them on two sails; on the other two the cloth is spread over the bars, a tan panel framed by whip and
  hemlath.
- **The buck** (`buck`, `clapboard`): weatherboards (tiles on side-stud bricks, their joints off the bricks') with
  corner posts across the line between boards and wall, windows and the door at the tail, the stair up to it and
  the tailpole with the miller at its end; the trestle's quarterbars are Technic beams pinned on a 3-4-5, their
  open holes plugged with half pins as bolt heads. The buck turns on a two-part turntable on the post.
- **The rise** (`rise_plan`, `outcrop`, `strata`): a plateau under the trestle in clean turf banks, its cut face
  toward the Hero in beds of rock under the turf's lip, low stones half sunk at its foot, a knoll with steps where
  the stair lands and a path up to them.
- **The gable** (lifeboat.roof): mitred hinged halves, the gable filled studs up to them, bargeboards and the clip
  finial at each apex, measured closed by ridgegap.
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
import lifeboat  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402

# -- colours ---------------------------------------------------------------------------------------------------------
WEATHER = lib2.WHITE              # the buck's weatherboarding
TRIM = lib2.REDDISH_BROWN         # bargeboards, finials, window frames
POST = WEATHER                    # the corner posts, painted with the boards (in brown, laid long and short a
#                                   course each, they read as a zipper up every corner: v10's Hero)
FRAME = lib2.DARK_BROWN           # the sails' stocks, whips, bars and hemlaths (in the timber's reddish brown the
#                                   sails blurred into the trestle, stair and tailpole: the critic on v13)
CLOTH = lib2.TAN                  # the sail cloth spread on two sails
IRON = lib2.DBG                   # the poll end, the windshaft's collars
TIMBER = lib2.REDDISH_BROWN       # the trestle
PIER = lib2.LBG                   # the masonry piers under the crosstrees, on dark stone pads
POST_WOOD = lib2.DARK_BROWN       # the great post, dark against the bars and collar (one brown, the trestle merged
#                                   into a lump: the critic on v14)
STRATA = (lib2.DBG, lib2.LBG, lib2.DARK_TAN, lib2.LBG, lib2.DBG, lib2.LBG)    # the outcrop's layers, bottom up
CURVED_BANK = True                # the turf banks' long slopes as curved slopes


# -- turning a part list ----------------------------------------------------------------------------------------------

FRONT = ((0, -1, 0), (1, 0, 0), (0, 0, 1))     # a flat-built part's up (local y) to world -x; local x to world up


def _spin(deg: float) -> tuple:
    """A turn about local y (the windshaft, in the flat frame)."""
    return lib2.yaw(deg)


def stand_up(m: Model, local: Model, at: tuple, spin: float, note: str | None = None) -> list[int]:
    """Lay local's parts (built flat, studs up about local y through the origin) into m with local up along world
    -x, turned spin degrees about the windshaft first; at: where local's origin lands (world LDU). The parts sit
    in each other as built (no box check: their boxes turned off the grid overlap)."""
    R = lib2.mul(FRONT, _spin(spin))
    out = []
    for p in local.parts:
        o = lib2.apply(R, p['origin'])
        out.append(m.add_at(p['part'], p['colour'], (at[0] + o[0], at[1] + o[1], at[2] + o[2]),
                            lib2.mul(R, p['M']), note=note or p['note'], check=False))
    return out


# -- the sails ---------------------------------------------------------------------------------------------------------

SAIL_IN, SAIL_OUT = 4, 16         # a sail's lattice from 4 to 16 studs out
GAP = 1                            # the lattice's opening between whip and hemlath, studs
BARS = (4, 8, 12, 15)              # the sail bars: openings 1 x 3 (1 x 1 slots read as planks with slots: v13)


def _arm(base: float, clothed: bool, frame=FRAME, cloth=CLOTH) -> Model:
    """One sail built along +x, two plates thick and three studs wide: on the layer `base` the whip, one plate a
    stud wide from the poll end (r -2) to the tip, and the hemlath GAP studs past it from SAIL_IN; on the layer over
    them the sail bars, 1 x 3 tiles across whip and hemlath (BARS), a tile on every other stud of both, the openings
    a stud square, a lattice you see through. Clothed: the cloth reefed, rolled along the whip and tied at each bar,
    as tan tiles on the whip between the bars (round tiles read as buttons). (Four studs wide with 1 x 4 bars the
    sails read as ladders, and a cloth panel of tan plates under the frame showed its plates' undersides from
    behind and striped the stock in three colours: the lead's look at v12.) Every piece of whip and hemlath carries
    a bar, so their joints are held through them."""
    a = Model('sail')
    lib2.run(a, lib2.PLATE1, frame, -2, base, 0, SAIL_OUT + 2, 'x', note='whip')
    lib2.run(a, lib2.PLATE1, frame, SAIL_IN, base, 1 + GAP, SAIL_OUT - SAIL_IN, 'x', note='hemlath')
    a.add('3069b', frame, 2, base + 1, 0, note='whip tile')             # the whip's bare studs inside the lattice
    for r in BARS:
        a.add('63864', frame, r, base + 1, 0, 1, note='sail bar')
    # between the bars one tile a run on whip and hemlath (a tile a stud read as piano keys in tan, as notches in
    # brown: the critic on v13)
    runs = [(BARS[i] + 1, BARS[i + 1] - BARS[i] - 1) for i in range(len(BARS) - 1) if BARS[i + 1] - BARS[i] > 1]
    for (r, n) in runs:
        a.add(lib2.TILE1[n], cloth if clothed else frame, r, base + 1, 0, note='sail cloth' if clothed else 'sail tile')
        a.add(lib2.TILE1[n], frame, r, base + 1, 1 + GAP, note='sail tile')
    return a


def sail_cross(clothed=(0, 2), frame=FRAME, cloth=CLOTH, hub=IRON) -> tuple:
    """The four sails as one flat cross about local y (the windshaft), each two plates thick: the poll end (a 2 x 2
    round brick on the axle, local y 0..24) under a 4 x 4 round plate, the sails along x (arms 0 and 2) with their
    whips on it at plates 4, the sails along z (1 and 3) a plate higher, crossing them, on spacers where the round
    plate shows, a round cap over the crossing. Each sail's whip runs on its leading side of the axle, as a mill's
    does, so the two whips of a pair lie side by side through the poll end. Returns (model, info): info['hub'] the
    poll end's index."""
    s = Model('sails')
    hub_i = s.add('3941', hub, -1, 0, -1, note='poll end')
    s.add('60474', hub, -2, 3, -2, note='poll end')
    for k in range(4):
        base = 4 if k % 2 == 0 else 5
        arm = _arm(base, k in clothed, frame, cloth)
        R = lib2.rot_y(k)
        for p in arm.parts:
            s.add_at(p['part'], p['colour'], lib2.apply(R, p['origin']), lib2.mul(R, p['M']), note=p['note'])
    # spacers under the z whips where the round plate shows, the bare studs at the crossing tiled, the cap
    for (x, z) in ((0, -2), (-1, -2), (0, 1), (-1, 1)):
        s.add('3024', frame, x, 4, z, note='poll spacer')
    for (x, z) in ((-2, 0), (-2, -1), (1, 0), (1, -1)):
        s.add('3070b', frame, x, 5, z, note='stock tile')
    for (x, z) in ((0, -2), (-1, -2), (0, 1), (-1, 1)):
        s.add('3070b', frame, x, 6, z, note='stock tile')
    s.add('14769', hub, -1, 6, -1, note='poll end cap')
    return s, {'hub': hub_i}


# -- the windshaft and what it drives ------------------------------------------------------------------------------

CROWN_M = ((0, 0, -1), (-1, 0, 0), (0, 1, 0))     # the crown's axis along the windshaft, its teeth inward (+x)
_C, _S = math.cos(math.radians(22.5)), math.sin(math.radians(22.5))
# the 8-tooth gear upright under it at 8032-1's offset, turned half a tooth so its teeth fall between the crown's
# (as the file has it, the audit found them 2.9 LDU into each other; 11.25 to 33.75 degrees all clear)
WALLOWER_M = lib2.mul(((-1, 0, 0), (0, 0, -1), (0, -1, 0)), ((_C, -_S, 0), (_S, _C, 0), (0, 0, 1)))
UPRIGHT = ((0, -1, 0), (1, 0, 0), (0, 0, 1))      # an axle (along its own x) stood upright


def windshaft(m: Model, xf: float, yc: float, zc: float, yf: float, spin: float = 0.0,
              clothed=(0, 2)) -> dict:
    """The windshaft through the breast at world x xf (the breast's outer face, LDU), its line at height yc and
    z zc (LDU); the buck's floor top at yf (LDU). Lays: the axle (10 long, from the poll end's face through both
    bearings), a bush on it outside the breast, a bush and the brake wheel (24-tooth crown, its teeth inward)
    inside, the wallower (8 tooth) under the crown's teeth on an upright spindle (6 long) standing on a 2 x 2
    turntable (base and top, two parts: the app's joint) over a hurst post of a 2 x 2 brick and plate, the runner
    stone (a 2 x 2 round plate gripping the spindle under a 4 x 4 round plate), and the sails (sail_cross, turned
    spin degrees) on the axle's outer end. The two bearings (the breast's Technic brick, the beam across the buck)
    are the walls' (buck). Returns the parts' indices by name.

    The poll end's foot stands 58 LDU off the breast: the sails' plate layers (8 LDU each, built sideways) then
    never end on a stud line (check_design's seam rule reads a line between two layers as a seam nothing
    bridges: the module's first reading, 68 plates at x=8), and a stud's column stays empty between the sails and
    the finial's cone (a sail beside it left 9 plates bare at x=9)."""
    out = {}
    xb = xf - 58                                   # the poll end's foot (toward the breast)
    out['axle'] = m.add_at('3737', lib2.BLACK, (xb + 76, yc, zc), lib2.FACE['up'], note='windshaft', check=False)
    out['collar'] = m.add_at('3713', lib2.LBG, (xf - 10, yc, zc), lib2.rot_y(1), note='windshaft collar', check=False)
    out['bush'] = m.add_at('3713', lib2.LBG, (xf + 30, yc, zc), lib2.rot_y(1), note='windshaft bush', check=False)
    xc = xf + 48
    out['crown'] = m.add_at('3650c', lib2.LBG, (xc, yc, zc), CROWN_M, note='brake wheel', check=False)
    xs = xc + 12                                   # the wallower's middle: on a stud line, under the crown's teeth
    out['wallower'] = m.add_at('3647', lib2.LBG, (xs, yc - 30, zc), WALLOWER_M, note='wallower', check=False)
    # the stones: hurst post, turntable, runner stone; the spindle from the runner stone's foot up into the wallower
    gx, gz = round(xs / STUD) - 1, round(zc / STUD) - 1
    fy = yf / PLATE
    m.add('3003', lib2.DARK_BROWN, gx, fy, gz, note='hurst post')
    m.add('3022', lib2.DARK_BROWN, gx, fy + 3, gz, note='hurst post')
    out['turntable'] = m.add('3680', lib2.BLACK, gx, fy + 4, gz, note='stone turntable')
    base = m.parts[out['turntable']]['origin']
    out['turntable_top'] = m.add_at('3679', lib2.LBG, base, lib2.FACE['up'], note='stone turntable', check=False)
    out['stone_grip'] = m.add('4032a', lib2.DBG, gx, fy + 5, gz, note='runner stone grip')
    out['stone'] = m.add('60474', lib2.DBG, gx - 1, fy + 6, gz - 1, note='runner stone')
    bottom = yf + 5 * PLATE
    out['spindle'] = m.add_at('3706', lib2.BLACK, (xs, bottom + 60, zc), UPRIGHT, note='stone spindle', check=False)
    sails, info = sail_cross(clothed=clothed)
    idx = stand_up(m, sails, (xb, yc, zc), spin)
    out['hub'] = idx[info['hub']]
    out['sails'] = idx
    return out


def sweep(m: Model, shaft: dict, step: float = 5.0, clothed=(0, 2)) -> list:
    """Where the sails meet the model in a full turn: the cross laid at every `step` degrees from where it stands,
    each of its parts' exact boxes against every other part's near the disc (play_motion stops a turn there: the
    module's first rock stood in the sweep and the sails stopped at 88 degrees). Returns [(degrees, part, note)]."""
    hub = m.parts[shaft['hub']]
    at = hub['origin']
    own = set(shaft['sails']) | {shaft['axle'], shaft['collar']}
    sails, _ = sail_cross(clothed=clothed)
    R0 = hub['M']
    # the cross as laid: its own turn about the windshaft read from the poll end's matrix (FRONT * yaw(spin))
    Fi = tuple(tuple(FRONT[j][i] for j in range(3)) for i in range(3))
    Y = lib2.mul(Fi, R0)
    spin0 = math.degrees(math.atan2(Y[0][2], Y[0][0]))
    # the cross's own origin, on the windshaft's line: the poll end's origin less its place in the flat cross (laid
    # at the poll end's origin, the cross stood 24 LDU off the real sails' plane and the sweep missed a post in it)
    local_hub = next(p for p in sails.parts if p['part'] == hub['part'])
    o0 = lib2.apply(lib2.mul(FRONT, lib2.yaw(spin0)), local_hub['origin'])
    at = tuple(at[i] - o0[i] for i in range(3))
    xs = [m.parts[i]['lo'][0] for i in shaft['sails']] + [m.parts[i]['hi'][0] for i in shaft['sails']]
    x0, x1 = min(xs) - 2, max(xs) + 2
    reach = 330
    others = [(i, lib2._obb_of(p['part'], p['M'], p['origin'])) for i, p in enumerate(m.parts)
              if i not in own and p['hi'][0] > x0 and p['lo'][0] < x1
              and abs((p['lo'][1] + p['hi'][1]) / 2 - at[1]) < reach + 40
              and abs((p['lo'][2] + p['hi'][2]) / 2 - at[2]) < reach + 40]
    hits = []
    a = 0.0
    while a < 360.0:
        R = lib2.mul(FRONT, lib2.yaw(spin0 + a))
        for p in sails.parts:
            o = lib2.apply(R, p['origin'])
            ob = lib2._obb_of(p['part'], lib2.mul(R, p['M']), (at[0] + o[0], at[1] + o[1], at[2] + o[2]))
            for i, oo in others:
                if lib2._obb_hit(ob, oo, tol=1.0):
                    hits.append((a, m.parts[i]['part'], m.parts[i]['note']))
                    break
        a += step
    return hits


def turn_sweep(m: Model, top: int, moving: set, degrees: float, step: float = 2.0, ignore: set = frozenset()) -> list:
    """Where the buck meets the model as it turns on its post: every part that turns with it (`moving`, the turntable
    top among them) laid at every `step` degrees up to `degrees` (signed, about the post's upright axis through the
    turntable top), its exact box against every part that stays. Returns [(degrees, moving part's note, part, note)]
    at the first angle anything meets, or []. ignore: parts that neither turn nor stay (what turns with it but
    sweeps only its own disc on the axis)."""
    c = m.parts[top]['origin']
    turning = [m.parts[i] for i in moving if i != top]
    # only what stays within the turning parts' reach: above their lowest point and inside their widest circle
    low = min(p['lo'][1] for p in turning) - 2
    reach = max(math.hypot(max(abs(p['lo'][0] - c[0]), abs(p['hi'][0] - c[0])),
                           max(abs(p['lo'][2] - c[2]), abs(p['hi'][2] - c[2]))) for p in turning) + 2

    def near(p):
        dx = max(p['lo'][0] - c[0], 0, c[0] - p['hi'][0])
        dz = max(p['lo'][2] - c[2], 0, c[2] - p['hi'][2])
        return p['hi'][1] > low and math.hypot(dx, dz) < reach

    stay = [(i, lib2._obb_of(p['part'], p['M'], p['origin'])) for i, p in enumerate(m.parts)
            if i not in moving and i not in ignore and near(p)]
    n = int(abs(degrees) // step)
    for k in range(1, n + 1):
        R = lib2.yaw(math.copysign(k * step, degrees))
        hits = []
        for p in turning:
            o = lib2.apply(R, tuple(p['origin'][j] - c[j] for j in range(3)))
            ob = lib2._obb_of(p['part'], lib2.mul(R, p['M']), tuple(c[j] + o[j] for j in range(3)))
            for i, oo in stay:
                if lib2._obb_hit(ob, oo, tol=1.0):
                    hits.append((k * step, p['note'], m.parts[i]['part'], m.parts[i]['note']))
        if hits:
            return hits
    return []


# -- the buck ----------------------------------------------------------------------------------------------------------

SIDE_STUD = {4: '30414', 2: '11211', 1: '87087'}      # bricks with studs on one side, for the boards' tiles
FACE_OF = {'front': '+z', 'back': '-z', 'left': '-x', 'right': '+x'}
OUT_TURN = {'front': 0, 'back': 2, 'right': 1, 'left': 3}


def clapboard(m: Model, x0: int, z0: int, W: int, D: int, y: int, courses: int, colour, trim, rng: random.Random,
              holes=(), special=None, bare_top=(), post_courses=None, side_studs=None, board_tiles=None) -> int:
    """Weatherboarded walls round x0..x0+W-1, z0..z0+D-1 from y plates up (the lead's look at the module: grille bricks
    read as plain white at the Hero's distance): every course a run of bricks with studs on their outer side and
    tiles on those studs, each tile 8 proud and 4 short of the course above, so every board throws a shadow line
    onto the one below, the tiles' joints kept off the bricks' (they tie them) and every course's joints off the
    last's. The corners are bonded as lifeboat.ring bonds them (front and back own them one course, the ends the
    next), each corner two studs of plain bricks in `trim` on both faces: a corner board, flush with the walls,
    the boards butting it. holes: lifeboat.Hole openings; special(wall, cell, course) -> (part, colour, length) a
    piece of its own (a bearing); bare_top: walls whose top course carries no boards (a roof's eave over it).
    side_studs, board_tiles: the side-stud bricks and the tiles by length, for a colour some are not made in
    (sand green has no 11211 and no 1 x 8 tile). Returns the top (plates)."""
    sides = SIDE_STUD if side_studs is None else side_studs
    tiles = lib2.TILE1 if board_tiles is None else board_tiles
    zf, xr = z0 + D - 1, x0 + W - 1
    prev = {w: set() for w in OUT_TURN}
    for c in range(courses):
        yy = y + 3 * c
        fronts_own = c % 2 == 0
        for w in ('front', 'back', 'left', 'right'):
            along_x = w in ('front', 'back')
            owns = fronts_own == along_x
            if along_x:
                lo, hi = (x0, xr) if owns else (x0 + 1, xr - 1)
                fixed = zf if w == 'front' else z0
            else:
                lo, hi = (z0, zf) if owns else (z0 + 1, zf - 1)
                fixed = x0 if w == 'left' else xr
            ends = (lo, hi)
            cells = [cc for cc in range(lo, hi + 1) if not any(h.blocks(w, cc, yy, yy + 3) for h in holes)]
            rot = OUT_TURN[w]

            def lay(part, col, cell):
                stud = part in SIDE_STUD.values() or part in sides.values()
                if along_x:
                    m.add(part, col, cell, yy, fixed, rot if stud else 0, note='wall')
                else:
                    m.add(part, col, fixed, yy, cell, rot if stud else 1, note='wall')

            fixed_pieces = {}                      # first cell -> (part, colour, length)
            if special is not None:
                for cc in cells:
                    sp = special(w, cc, c)
                    if sp is not None and all(cc + k in cells for k in range(sp[2])):
                        fixed_pieces[cc] = sp
            taken = {f + k for f, sp in fixed_pieces.items() for k in range(sp[2])}
            joints = set()
            for f, (part, col, n) in fixed_pieces.items():
                lay(part, col, f)
                joints |= {f, f + n}
            boards = not (c == courses - 1 and w in bare_top)
            for seg in lib2._segments([cc for cc in cells if cc not in taken]):
                a, b = seg[0], seg[-1]
                n = b - a + 1
                pieces = lib2.split(n, sorted(sides) if boards else [4, 2, 1], rng, {j - a for j in prev[w]})
                at, bj = a, set()
                for k in pieces:
                    lay(sides[k] if boards else lib2.BRICK1[k], colour, at)
                    at += k
                    bj.add(at)
                joints |= {a + j for j in lib2.joints_of(pieces)} | {a, b + 1}
                if not boards:
                    continue
                # the wall that owns a corner boards its corner cell too: the corner post lies across the other
                # face that course (left bare, every corner showed a column of hollow side studs: v12)
                at = a
                for k in lib2.split(n, sorted(tiles, reverse=True), rng, {j - a for j in bj}):
                    if along_x:
                        zf_ = (fixed + 1) * STUD if w == 'front' else fixed * STUD - 8
                        m.add_face(tiles[k], colour, FACE_OF[w], (at * STUD, yy * PLATE + 4, zf_), 0,
                                   note='weatherboard')
                    else:
                        xf_ = (fixed + 1) * STUD if w == 'right' else fixed * STUD - 8
                        m.add_face(tiles[k], colour, FACE_OF[w], (xf_, yy * PLATE + 4, at * STUD), 1,
                                   note='weatherboard')
                    at += k
            prev[w] = joints
    # the corner posts: at each corner, outside it, a column of 1 x 2 bricks the walls' height, laid across the line
    # between the boards and the wall of one face, then of the other, long and short (the boards stand in the cell
    # outside the wall: with nothing across that line check_design read a seam the wall's height). Each lies where
    # the wall that owns the corner that course has no side stud (its corner brick's stud faces the other way).
    for (cx, sx) in ((x0, -1), (xr, 1)):
        for (cz, sz) in ((z0, -1), (zf, 1)):
            for c in range(courses if post_courses is None else post_courses):
                yy = y + 3 * c
                if c % 2 == 0:              # the front and back own the corners: across the end's line
                    m.add('3004', trim, cx + sx, yy, min(cz, cz + sz), 1, note='corner post')
                else:                       # the ends own them: across the front's or back's line
                    m.add('3004', trim, min(cx, cx + sx), yy, cz + sz, 0, note='corner post')
    return y + 3 * courses


def post_cells(x0: int, z0: int, W: int, D: int) -> set:
    """The cells clapboard's corner posts stand on (the floor reaches under them)."""
    zf, xr = z0 + D - 1, x0 + W - 1
    return {(cx + sx * a, cz + sz * b) for (cx, sx) in ((x0, -1), (xr, 1)) for (cz, sz) in ((z0, -1), (zf, 1))
            for (a, b) in ((1, 0), (0, 1), (1, 1))}

def buck(m: Model, x0: int, z0: int, L: int, D: int, yf: int, courses: int, rng: random.Random, spin: float = 0.0,
         roof: bool = True, measure: bool = True, landing=(), bare_top=(), roof_seed=None, lower='scallop') -> dict:
    """The buck: a floor of two woven plates (top at yf plates), weatherboarded walls `courses` high round
    x0..x0+L-1, z0..z0+D-1, the breast at x0 facing -x with the windshaft's Technic brick in its top course on the
    middle line, a Technic beam across the buck in the top course at x0 + 4 (the second bearing, its ends in the
    side walls), a glazed light in each side wall, the door in the back (+x) gable wall, the roof
    (lifeboat.roof: mitred halves, gables filled, boards and finials), and the windshaft with its sails and stones.
    Returns info."""
    from lifeboat import Hole
    from detail import put, ID
    info = {}
    floor = {(x0 + i, z0 + k) for i in range(L) for k in range(D)} | set(landing) | post_cells(x0, z0, L, D)
    lib2.woven(m, floor, yf - 2, WEATHER, rng, note='buck floor')
    zc = z0 + D // 2                           # the middle line's cell to its +z side (D even)
    top = courses - 1
    yt = yf + 3 * top                          # the top course's foot
    holes = [Hole('front', x0 + 5, x0 + 6, yf + 9, yf + 15, 'window'),
             Hole('back', x0 + 2, x0 + 3, yf + 9, yf + 15, 'window'),
             Hole('right', zc - 2, zc + 1, yf, yf + 18, 'door'),
             Hole('front', x0 + 4, x0 + 4, yt, yt + 3, 'blocked'),
             Hole('back', x0 + 4, x0 + 4, yt, yt + 3, 'blocked')]

    def special(w, cell, course):
        if w == 'left' and course == top and cell == zc - 1:
            return ('3700', lib2.BLACK, 2)
        return None

    ye = clapboard(m, x0, z0, L, D, yf, courses, WEATHER, POST, rng, holes=holes, special=special,
                   bare_top=bare_top)
    info['eave'] = ye
    # the second bearing: a Technic beam across the buck, its ends in the side walls
    m.add('3702', lib2.WHITE, x0 + 4, yt, z0, 1, note='windshaft beam')
    # two glazed lights in the sides (an open one high on the brake wheel sat wedged under the eave: the critic on v13)
    for (wx, wz, rot) in ((x0 + 5, z0 + D - 1, 0), (x0 + 2, z0, 2)):
        f = m.add('60592', TRIM, wx, yf + 9, wz, rot, note='window')
        put(m, f, '60601', lib2.TRANS_CLEAR, (0, 0, 0), ID, note='window glass')
    # the door in the back wall, up the ladder
    lib2.place_group(m, [(p, TRIM if p == '60596' else lib2.DARK_GREEN, pos, mat) for p, _, pos, mat in
                         lib2.DOOR_1x4x6], x0 + L - 1, yf, zc - 2, 1, note='door')
    xf = x0 * STUD
    yc = ye * PLATE - 10
    info['shaft'] = windshaft(m, xf, yc, zc * STUD, yf * PLATE, spin)
    if roof:
        # the lifeboat station's slates: dark bluish grey in random widths with a scattered old dark grey (the plain
        # 'tile' dress drew a light grey roof in the module's first render)
        info['roof'] = lifeboat.roof(m, x0, ye, z0, L, D, style=lifeboat.QUIET_SLATE,
                                     seed=rng.randrange(1000) if roof_seed is None else roof_seed,
                                     board=TRIM, gable_colour=WEATHER, lower=lower, measure=measure)
    return info


# -- the trestle ---------------------------------------------------------------------------------------------------------

def tilt_beam(m: Model, pivot: tuple, k: int, pitch: float, plates: list, tiles: list, colour=TIMBER,
              note: str = 'beam', row: int | None = None) -> list:
    """A timber on a tilting hinge: the hinge's base (3937) on the studs under it, its top (3938) and on that a
    2-wide run of plates (`plates`: lengths, from the hinge's cell outward) under a run of tiles (`tiles`), tipped
    `pitch` degrees up (down when negative) about the hinge's pin; row 0 or 1: a 1-wide timber on that stud of the
    hinge's two, a 1 x 1 tile on the other. pivot: the pin's middle (world LDU); k: quarter turns that point the
    beam (0 +x, 1 -z, 2 -x, 3 +z, as lib2.rot_y turns +x). Returns the parts' indices."""
    if row is None:
        PL = {2: '3022', 3: '3021', 4: '3020', 6: '3795', 8: '3034', 10: '3832', 12: '2445'}
        TL = {2: '3068b', 3: '26603', 4: '87079', 6: '69729'}
    else:
        PL = {1: '3024', 2: '3023b', 3: '3623', 4: '3710', 6: '3666', 8: '3460'}
        TL = {1: '3070b', 2: '3069b', 3: '63864', 4: '2431', 6: '6636', 8: '4162'}
    local = Model('beam')
    local.add('3937', colour, 0, 0, 0, 1, note=note)
    local.add('3938', colour, 0, 1, 0, 1, note=note)
    for run, table, y in ((plates, PL, 3), (tiles, TL, 4)):
        at = 0
        for n in run:
            local.add(table[n], colour, at, y, row or 0, 0, note=note)
            at += n
    if row is not None:
        local.add('3070b', colour, 0, 3, 1 - row, note=note)
    P = (10.0, 14.0, 20.0)                                   # the pin's middle in the hinge's own frame
    a = math.radians(pitch)
    c, s = math.cos(a), math.sin(a)
    Rt = ((c, -s, 0), (s, c, 0), (0, 0, 1))                  # up toward +x for a positive pitch
    Y = lib2.rot_y(k)
    out = []
    for i, p in enumerate(local.parts):
        o = tuple(p['origin'][j] - P[j] for j in range(3))
        M = p['M']
        if i > 0:                                            # all but the base tip about the pin
            o, M = lib2.apply(Rt, o), lib2.mul(Rt, M)
        w = lib2.apply(Y, o)
        out.append(m.add_at(p['part'], p['colour'], tuple(pivot[j] + w[j] for j in range(3)), lib2.mul(Y, M),
                            note=p['note'], check=False))
    return out


QUARTER_PITCH = 47.0               # the quarterbars' fall: their feet 1.6 LDU over the crosstrees' ends (resting)


def _pier(m: Model, x: int, y: int, z: int) -> None:
    """A 2 x 2 pier a brick tall of two 1 x 2 bricks with embossed stonework, the stone faces out."""
    m.add('98283', PIER, x, y, z, 2, note='pier')
    m.add('98283', PIER, x, y, z + 1, 0, note='pier')


def trestle(m: Model, xc: int, zc: int, yg: int, yb: int, rng: random.Random) -> dict:
    """The trestle under the buck's middle (xc, zc: the post's line, a stud corner), carpentry with nothing grey or
    Technic showing (Technic beams pinned on a 3-4-5 with half-pin bolts read as machinery and a chain: the lead's
    look at v12): brick piers on the stone pads (top yg plates); two crosstrees at one level, crossing as a halved
    joint (one along x through the middle, the other its two halves along z), tied under a 4 x 4 plate; the post of
    2 x 2 bricks with a 4 x 4 collar plate in it; four quarterbars, each a 1-wide timber of a plate under a tile on a
    hinge at the collar's edge, falling outward to stop over its crosstree's tiled end (2 wide, the four closed into a
    tent round the post); the post on up to a 4 x 4
    plate and the 4 x 4 turntable the buck turns on (base and top, the app's joint), its top at yb plates. (Hinged
    at the crosstrees and rising, a timber's own foot swung into its hinge's base.) Returns info."""
    info = {}
    for dx in (-5, 3):
        _pier(m, xc + dx, yg, zc - 1)
    for dz in (-5, 3):
        _pier(m, xc - 1, yg, zc + dz)
    ya = yg + 3
    # crosstree A along x (rows zc-1 and zc), ten long, past the buck's outline, the rows' joints apart; B's halves
    # along z beside it (eight long, flush with the buck, the trestle read as a box on a stool: the critic on v13)
    m.add('3008', TIMBER, xc - 5, ya, zc, 0, note='crosstree')
    m.add('3004', TIMBER, xc + 3, ya, zc, 0, note='crosstree')
    m.add('3004', TIMBER, xc - 5, ya, zc - 1, 0, note='crosstree')
    m.add('3008', TIMBER, xc - 3, ya, zc - 1, 0, note='crosstree')
    for cz in (zc - 5, zc + 1):
        for cx in (xc - 1, xc):
            m.add('3010', TIMBER, cx, ya, cz, 1, note='crosstree')
    # the tie over the crossing, its studs round the post under tiles; the crosstrees' ends tiled
    m.add('3031', TIMBER, xc - 2, ya + 3, zc - 2, note='crosstree tie')
    for (x, z, part, rot) in ((xc - 2, zc - 2, '2431', 0), (xc - 2, zc + 1, '2431', 0),
                              (xc - 2, zc - 1, '3069b', 1), (xc + 1, zc - 1, '3069b', 1)):
        m.add(part, TIMBER, x, ya + 4, z, rot, note='crosstree tie')
    for (x, z) in ((xc - 5, zc - 1), (xc + 3, zc - 1), (xc - 1, zc - 5), (xc - 1, zc + 3)):
        m.add('3068b', TIMBER, x, ya + 3, z, note='crosstree end')
    # the post, a collar plate in it, the quarterbars hinged on the collar's edges
    y = ya + 4
    m.add('3003', POST_WOOD, xc - 1, y, zc - 1, note='post')
    yk = y + 4                                   # the collar's top
    m.add('3031', TIMBER, xc - 2, yk - 1, zc - 2, note='post collar')
    for (x, z) in ((xc - 2, zc - 2), (xc + 1, zc - 2), (xc - 2, zc + 1), (xc + 1, zc + 1)):
        m.add('3070b', TIMBER, x, yk, z, note='post collar')
    X, Z = xc * STUD, zc * STUD
    pin = yk * PLATE + 14
    for (px, k) in ((X + 30, 0), (X - 30, 2)):
        tilt_beam(m, (px, pin, Z), k, -QUARTER_PITCH, [4], [4], note='quarterbar', row=0)
    for (pz, k) in ((Z + 30, 3), (Z - 30, 1)):
        tilt_beam(m, (X, pin, pz), k, -QUARTER_PITCH, [4], [4], note='quarterbar', row=0)
    y = yk
    cap = yb - 6
    while y + 3 <= cap:
        m.add('3003', POST_WOOD, xc - 1, y, zc - 1, note='post')
        y += 3
    while y < cap:
        m.add('3022', POST_WOOD, xc - 1, y, zc - 1, note='post')
        y += 1
    m.add('3031', TIMBER, xc - 2, y, zc - 2, note='post cap')
    info['turntable'] = m.add('3403', lib2.BLACK, xc - 2, y + 1, zc - 2, note='post turntable')
    info['turntable_top'] = m.add_at('3404', lib2.BLACK, m.parts[info['turntable']]['origin'], lib2.FACE['up'],
                                     note='post turntable', check=False)
    info['top'] = y + 4
    return info


# -- rock ------------------------------------------------------------------------------------------------------------------

def outcrop(m: Model, x: int, y: int, z: int, H: dict, rng: random.Random, face=(0, 1),
            strata=STRATA, keep=frozenset(), paint=None, moss=True, plain=frozenset(), plain_colour=lib2.DBG,
            beside=None, turf_plain=frozenset()) -> dict:
    """Rock on the surface at y over cells x+i, z+k with H[(i, k)] layers (a brick each): see the module
    docstring. face: the way the steep side looks (dx, dz). With strata all greens it lays a turfed rise: banks of
    33- and 45-degree slopes, each terrace's top in turf tiles (keep: world cells left studded, paint: world cell ->
    a path's colour, moss: a lip of moss along the face; beside: world cell -> layers of rock built by another hand
    beside it, which its edges treat as its own, so no bank falls toward it). Returns {'top': {cell: plates}, 'H': heights}."""
    paint = paint or {}
    H = {(x + i, z + k): h for (i, k), h in H.items() if h > 0}
    fx, fz = face
    dirs = {(0, -1): 2, (0, 1): 0, (-1, 0): 3, (1, 0): 1}
    foot = set(H)

    def to_face(c):             # cells from c to the footprint's edge, going the way the face looks
        n, q = 0, c
        while (q[0] + fx, q[1] + fz) in foot:
            q, n = (q[0] + fx, q[1] + fz), n + 1
        return n

    near = {c: to_face(c) for c in foot}
    grass = lib2.mix((lib2.GREEN, 6), (lib2.DARK_GREEN, 2), (lib2.OLIVE_GREEN, 1)) if set(strata) != {lib2.GREEN} \
        else (lambda r: lib2.GREEN)                       # a turfed rise: one green, no dots
    studded = set(H)
    shows = {}
    for L in range(max(H.values(), default=0)):
        R = {c for c, h in H.items() if h > L}
        Rn = R | {c for c, h in (beside or {}).items() if h > L}       # what its edges treat as rock
        yy = y + 3 * L
        col = strata[L % len(strata)]
        alt = {lib2.DBG: lib2.LBG, lib2.LBG: lib2.DBG}.get(col, col)     # turf banks keep one green

        def pick(part, cell=None, fall=None):
            # a cuesta: the scarp (falling the face's way, or within a stud or two of it) is rock in its stratum's
            # colour; the dip slope behind is grass
            if cell is not None and fall is not None and fall != face and \
                    near.get(cell, 0) > (2 if fall != (-fx, -fz) else 1):
                c = grass(rng)
                return c if lib2.made_in(part, c) else lib2.GREEN
            c = col if rng.random() < 0.85 else alt
            return c if lib2.made_in(part, c) else lib2.DBG
        inner = {c for c in R if all((c[0] + a, c[1] + b) in Rn for a, b in dirs)}
        edge = R - inner
        taken, new_studs = set(), set()
        free_above = lambda c: H.get(c, 0) <= L + 1
        cells = sorted(edge - plain)
        rng.shuffle(cells)
        # steep face first (the side the strata break toward), then the gentle back
        cells.sort(key=lambda c: 0 if (c[0] + fx, c[1] + fz) not in Rn else 1)
        for (ex, ez) in cells:
            if (ex, ez) in taken:
                continue
            opts = []
            for (ddx, ddz), rot in dirs.items():
                hi = (ex - ddx, ez - ddz)
                if (ex + ddx, ez + ddz) not in Rn and hi in inner and hi not in taken and hi in studded:
                    opts.append(((ddx, ddz), rot, hi))
            if not opts:
                continue
            # prefer the slope that falls the strata's way on the face, away from it on the back
            opts.sort(key=lambda o: (0 if o[0] == face else 1, rng.random()))
            (ddx, ddz), rot, hi = opts[0]
            steep = (ddx, ddz) == face
            side = (1, 0) if ddx == 0 else (0, 1)
            pair, pair_hi = (ex + side[0], ez + side[1]), (hi[0] + side[0], hi[1] + side[1])
            wide = (pair in edge and pair not in taken and pair_hi in inner and pair_hi not in taken
                    and pair_hi in studded and (pair[0] + ddx, pair[1] + ddz) not in Rn)
            hi2 = (hi[0] - ddx, hi[1] - ddz)
            hi2b = (pair_hi[0] - ddx, pair_hi[1] - ddz)
            long_ok = (not steep and free_above(hi) and hi2 in inner and hi2 not in taken and hi2 in studded
                       and (not wide or (free_above(pair_hi) and hi2b in inner and hi2b not in taken
                                         and hi2b in studded)))
            # the back: long 33-degree slopes, 4 wide where two pairs fit (3297), 2 wide (3298), else 1 (4286)
            if long_ok:
                part = '3298' if wide else '4286'
            elif wide:
                part = '3039'
            else:
                part = '3040b'
            used = [(ex, ez), hi] + ([pair, pair_hi] if wide else [])
            stud_cells = [pair_hi, hi] if wide else [hi]
            if part in ('4286', '3298'):
                used += [hi2] + ([hi2b] if wide else [])
                stud_cells = [hi2] + ([hi2b] if wide else [])
            # a turf bank's long slope rounds over as a curved 3 x 1 (a row of 33-degree slopes read as a stepped
            # terrace), where nothing stands over its top cell (a curved slope has no stud there)
            rows_ = [((ex, ez), hi, hi2)] + ([(pair, pair_hi, hi2b)] if wide else [])
            if CURVED_BANK and part in ('4286', '3298') and set(strata) == {lib2.GREEN} and \
                    all(free_above(r[2]) for r in rows_):
                for r in rows_:
                    m.add('50950', lib2.GREEN, min(c[0] for c in r), yy, min(c[1] for c in r), rot,
                          note=f'rock {L} curve')
                taken |= set(used)
                continue
            m.add(part, pick(part, (ex, ez), (ddx, ddz)), min(c[0] for c in used), yy, min(c[1] for c in used), rot,
                  note=f'rock {L}')
            taken |= set(used)
            new_studs |= set(stud_cells)
        for (ex, ez) in sorted(edge - taken - plain):
            placed = False
            for (ddx, ddz, rot) in ((-1, -1, 2), (1, -1, 1), (1, 1, 0), (-1, 1, 3)):
                hi = (ex - ddx, ez - ddz)
                quad = {(ex, ez), hi, (ex - ddx, ez), (ex, ez - ddz)}
                if ((ex + ddx, ez) not in Rn and (ex, ez + ddz) not in Rn and hi in studded
                        and all(q in R and q not in taken for q in quad)
                        and all(free_above(q) for q in quad if q != hi)):
                    m.add('3045', pick('3045', (ex, ez), (ddx, 0) if (ddx, 0) != face else (0, ddz)),
                          min(q[0] for q in quad), yy, min(q[1] for q in quad), rot, note=f'rock {L} corner')
                    taken |= quad
                    new_studs.add(hi)
                    placed = True
                    break
            if placed or (ex, ez) not in studded:
                continue
            for (ddx, ddz), rot in dirs.items():
                if (ex + ddx, ez + ddz) not in Rn:
                    c = pick('54200', (ex, ez), (ddx, ddz))
                    m.add('3024', c if lib2.made_in('3024', c) else lib2.DBG, ex, yy, ez, note=f'rock {L} seat')
                    m.add('54200', c, ex, yy + 1, ez, rot, note=f'rock {L} cheese')
                    taken.add((ex, ez))
                    break
        rest = {c for c in R - taken if c in studded}
        # the core: each layer laid the other way round from the last, so no joint runs up through two
        lib2.fill(m, rest - plain, yy, lambda r: col, rng, 'brick', note=f'rock {L} core', along='x' if L % 2 else 'z')
        if rest & plain - turf_plain:      # a path's steps: plain risers in stone, no bank
            lib2.fill(m, rest & plain - turf_plain, yy, lambda r: plain_colour, rng, 'brick', note=f'step {L}',
                      along='x' if L % 2 else 'z')
        if rest & turf_plain:              # a flat in the bank, its turf's colour (a figure's footing)
            lib2.fill(m, rest & turf_plain, yy, lambda r: col, rng, 'brick', note=f'rock {L} flat',
                      along='x' if L % 2 else 'z')
        new_studs |= rest
        for c in new_studs:
            if H[c] == L + 1:
                shows[c] = yy + 3
        studded = new_studs
    # the tops: moss and bare stone along the scarp's lip, turf behind it; keep (world cells) left studded for what
    # will stand there, paint (world cell -> colour) a path's tiles
    shows_all = dict(shows)
    shows = {c: h for c, h in shows.items() if c not in keep}
    lip = {c: h for c, h in shows.items() if near.get(c, 0) <= 1 and c not in paint and moss}
    lib2._moss(m, lip, rng, ((lib2.OLIVE_GREEN, 3), (lib2.DARK_GREEN, 2)))
    by_h = {}
    for c, h in shows.items():
        if c not in lip:
            by_h.setdefault((h, paint.get(c, lib2.GREEN)), set()).add(c)
    for (h, col), cells in sorted(by_h.items()):
        big_tiles(m, cells, h, col, note='rock turf' if col == lib2.GREEN else 'path')
    return {'top': shows_all, 'H': H}


# the strata, a plate each, bottom up: dark beds, a pale bed, a band of dark tan, never one colour for long
# (light grey read as white blocks in the module's first render, m11: dark beds, light grey a thin bed now and then)
BANDS = (lib2.DBG, lib2.DBG, lib2.DBG, lib2.LBG, lib2.DBG, lib2.DARK_TAN, lib2.DBG, lib2.DBG, lib2.DBG, lib2.LBG,
         lib2.DBG, lib2.DARK_TAN, lib2.DARK_TAN, lib2.DBG, lib2.DBG, lib2.LBG)
DIRS = ((0, 1), (0, -1), (1, 0), (-1, 0))



def strata(m: Model, x: int, y: int, z: int, H: dict, rng: random.Random, face=(0, 1), bands=BANDS,
           turf_back: int = 2, keep=frozenset(), beds=None, beside=None, lip_gaps: bool = False,
           broken: bool = False) -> dict:
    """Rock as beds of plates (the strata), on the surface at y over cells x+i, z+k, each column H[(i, k)] plates
    tall: every plate layer filled with the biggest plates that fit in its bed's colour (BANDS, bottom up; beds: a
    brick or a plate a bed), in a random order of cells; the columns more than `turf_back` studs behind the face
    (the side `face` looks to) carry their top bed as turf. Every column is capped (keep: local cells left studded,
    for what stands there): where it stands over a lower neighbour (beside: world cells of ground another hand
    built, at their height) a cheese slope falls to it (each bed's weathered lip), else a tile, a moss plate or a
    tuft. (Slopes turned off the grid on the ledges, and 4 x 4 rocks on jumpers, read as jars and boxes: the lead's
    look at the close-up, m15.) Returns {'H': heights by cell, 'caps': n}."""
    keep = {(x + i, z + k) for (i, k) in keep}
    beside = beside or {}                        # world cell -> plates of ground built beside it by another hand
    H = {(x + i, z + k): h for (i, k), h in H.items() if h > 0}
    fx, fz = face
    foot = set(H)

    def to_face(c):
        n, q = 0, c
        while (q[0] + fx, q[1] + fz) in foot:
            q, n = (q[0] + fx, q[1] + fz), n + 1
        return n

    near = {c: to_face(c) for c in foot}
    turf = lambda c, layer: near[c] > turf_back and layer >= H[c] - 1

    def colour(c, layer):
        return lib2.GREEN if turf(c, layer) else bands[layer % len(bands)]

    if beds is None:
        bed_colour = lambda layer: bands[layer % len(bands)]
        for layer in range(max(H.values(), default=0)):
            cells = {c for c in H if H[c] > layer}
            groups = {}
            for c in cells:
                groups.setdefault(colour(c, layer), set()).add(c)
            for col, cs in sorted(groups.items()):
                _rfill(m, cs, y + layer, col, rng, note=f'stratum {layer}')
    else:
        # beds of a brick and of a plate in turn (a bed of plates a layer cost 2.5 times the parts: the build ran
        # past its cap): a brick bed where the column stands through it, plates where it ends inside it
        Hr = {c: H[c] - (1 if near[c] > turf_back else 0) for c in H}
        spans, y0, k = [], 0, 0
        while y0 < max(Hr.values(), default=0):
            t, col = beds[k % len(beds)]
            spans.append((y0, t, col))
            y0, k = y0 + t, k + 1

        def bed_colour(layer):
            return next((col for (b0, t, col) in spans if b0 <= layer < b0 + t), lib2.DBG)

        for (b0, t, col) in spans:
            full = {c for c in Hr if Hr[c] >= b0 + t}
            if t == 3 and full:
                _rfill(m, full, y + b0, col, rng, note=f'stratum {b0}', kind='brick')
            for layer in range(b0, b0 + t):
                cs = {c for c in Hr if Hr[c] > layer and (t != 3 or Hr[c] < b0 + t)}
                # broken: a light bed of a plate comes and goes in runs (one unbroken line round the face read as
                # a ruled stripe on a castle wall: the critics on v13 and v14)
                dark = {c for c in cs if broken and t == 1 and col == lib2.LBG and
                        (int(c[0] * 0.7 + c[1] * 1.3) // 2) % 3 == 0}
                for part, colour in ((cs - dark, col), (dark, lib2.DBG)):
                    if part:
                        _rfill(m, part, y + layer, colour, rng, note=f'stratum {layer}')
        by_layer = {}
        for c in H:
            if Hr[c] < H[c]:
                by_layer.setdefault(Hr[c], set()).add(c)
        for layer, cs in sorted(by_layer.items()):
            _rfill(m, cs, y + layer, lib2.GREEN, rng, note=f'stratum {layer}')
    caps = 0
    moss = lib2.mix((lib2.OLIVE_GREEN, 3), (lib2.DARK_GREEN, 2))
    flats = {}                                   # interior tops by (height, colour): big tiles
    for c in sorted(H):
        if c in keep:
            continue
        h = H[c]
        lower = sorted((H.get((c[0] + d[0], c[1] + d[1]), beside.get((c[0] + d[0], c[1] + d[1]), 0)), d) for d in DIRS)
        grassy = turf(c, h - 1)
        # lip_gaps: now and then the turf ends flush at the edge, so the lip is no row of battlements (v13)
        if lower[0][0] < h and not (lip_gaps and (c[0] * 5 + c[1] * 3) % 4 == 0):
            col = lib2.GREEN if grassy else (moss(rng) if rng.random() < 0.2 else bed_colour(h - 1))
            m.add('54200', col, c[0], y + h, c[1], lib2.OUT_ROT[lower[0][1]], note='stratum lip')
        elif grassy:
            flats.setdefault((h, lib2.GREEN), set()).add(c)
        else:
            r = rng.random()
            if r < 0.7 or beds is not None and r < 0.85:
                flats.setdefault((h, bed_colour(h - 1)), set()).add(c)
            elif r < 0.9:
                mc = moss(rng)
                m.add('6141' if lib2.made_in('6141', mc) else '3024', mc, c[0], y + h, c[1], note='stratum moss')
            else:
                m.on_stud('32607', moss(rng), c[0], y + h, c[1], rng.choice((0, 90, 180)), note='stratum tuft')
        caps += 1
    for (h, col), cs in sorted(flats.items()):
        big_tiles(m, cs, y + h, col, note='stratum top')
    return {'H': H, 'caps': caps}



BIG_TILES = ('10202', '69729', '87079', '3068b', '4162', '6636', '2431', '63864', '3069b', '3070b')


def big_tiles(m: Model, cells: set, y: float, colour, note: str = 'turf') -> int:
    """Cells under tiles, the biggest first (6 x 6, 2 x 6, 2 x 4 ...), scanning from the back: a lawn of few joints
    (lib2.fill's tiles stop at 2 x 4: the rise's turf took 90 of them). Returns the tiles laid."""
    shapes = []
    for part in BIG_TILES:
        if not lib2.made_in(part, colour):
            continue
        b = lib2.body(part)
        sx, sz = round((b[3] - b[0]) / STUD), round((b[5] - b[2]) / STUD)
        shapes.append((sx * sz, sx, sz, 0, part))
        if sx != sz:
            shapes.append((sx * sz, sz, sx, 1, part))
    shapes.sort(key=lambda s: -s[0])
    left, n = set(cells), 0
    for (x, z) in sorted(cells, key=lambda c: (c[1], c[0])):
        if (x, z) not in left:
            continue
        for (_, w, d, rot, part) in shapes:
            cc = [(x + i, z + k) for i in range(w) for k in range(d)]
            if all(q in left for q in cc):
                m.add(part, colour, x, y, z, rot, note=note)
                left -= set(cc)
                n += 1
                break
    return n


def _rfill(m: Model, cells: set, y: float, colour, rng: random.Random, note: str = '', kind: str = 'plate') -> int:
    """Cells covered with plates as lib2.fill lays them (each table part either way round) but in a random order of
    cells and, now and then, a smaller plate first: beds filled largest-first put their joints on the same lines
    layer after layer (a seam check_design reads through six of them, m9). Returns the plates laid."""
    left = set(cells)
    n = 0
    order = sorted(left)
    rng.shuffle(order)
    shapes = []
    for (a, b, part) in (lib2.BRICKS_ALL if kind == 'brick' else lib2.PLATES_ALL):
        if lib2.made_in(part, colour):
            shapes += [(b, a, 0, part), (a, b, 1, part)] if a != b else [(a, b, 0, part)]
    for (x, z) in order:
        if (x, z) not in left:
            continue
        opts = sorted(shapes, key=lambda s: -(s[0] * s[1]) * rng.uniform(0.6, 1.0))
        for (w, d, rot, part) in opts:
            for (ox, oz) in ((0, 0), (1 - w, 0), (0, 1 - d), (1 - w, 1 - d)):
                cc = [(x + ox + i, z + oz + k) for i in range(w) for k in range(d)]
                if all(q in left for q in cc):
                    m.add(part, colour, x + ox, y, z + oz, rot, note=note)
                    left -= set(cc)
                    n += 1
                    break
            else:
                continue
            break
    return n


def rock_seed(heights: dict, seed: int, tries: int = 40, builder=None, **kw) -> int:
    """The first hand (seed) whose rock leaves no line check_design's seam rule finds (signalbox.seams): a rock's
    courses whose joints fall in one place come apart along it. kw: the builder's own (as the real call has them)."""
    import signalbox
    builder = builder or strata
    for k in range(tries):
        s = Model('rock trial')
        builder(s, 0, 0, 0, heights, random.Random(seed * 101 + k), **kw)
        if not signalbox.seams(s):
            return seed * 101 + k
    return seed * 101



# -- the build: the mill on its rise -------------------------------------------------------------------------------------

BW, BD = 34, 32                           # the base
BX0, BZ0, BL, BDK = 12, 12, 8, 8          # the buck
# the rise: a plateau three bricks up under the trestle and the ladder's foot, a turf bank of a stud a course round
# its back and sides with no noise in its outline (a noisy outline laid slopes every way: dots of green, v7), and
# toward the Hero its cut face, rock in beds with the turf over its top (two bricks up it read as a garden's
# terrace, the face a kerb behind the rail: v10's Hero)
RISE = 3                                  # the plateau's height in bricks
PLATEAU_ROWS = {10: (13, 21), 11: (11, 26)} | {z: (10, 30) for z in range(12, 21)} | {21: (25, 30)}
# (the outline steers where the courses' joints fall: with row 10 from 13 to 21 every course of the core broke on
# x 26 and the plateau parted there 7 plates up; signalbox.seams over a few outlines found this one whole)
CUT = (10, 24, 21, 22)                    # the cut face's band: x0..x1, z0..z1 (cells), looking +z, to the Hero
# (its end on an odd line, which the plateau's courses cross: ended on x 26, every course of the plateau had a joint
# on that line and the two met along it 7 plates up with nothing across)
# its left flank, under the sails, the same face turned -x (a stack of turf banks there read as a pile of slopes)
FLANK = (8, 9, 12, 22)                    # x0..x1, z0..z1 (cells)
# under the turf's plate, bottom up: a plate of dark tan soil under the turf (the beds one line round the corner and
# the dark tan hardly showing read as a planter's wall: the critic on v13)
CUT_BEDS = ((3, lib2.DBG), (1, lib2.LBG), (3, lib2.DBG), (1, lib2.DARK_TAN))
# the face's outer row stepped back a stud here and there, its corner cut: cells that are ground, not face
CUT_BACK = {(8, 15), (8, 16), (8, 22)}     # (stepped back along the front too, it read as buttresses: v14)
KNOLL = {(x, z): h for (x, z, h) in      # rock on the plateau under the stair's foot, a step down toward the path
         [(x, z, 5) for x in (27, 28, 29) for z in range(13, 18)] + [(x, 18, 3) for x in (27, 28, 29)]}
# (its top 5 plates, then a course of tiles: the stair's foot, a plate under the landing's top, rests on them)
STEPS = {(28, 21): 3, (29, 21): 3, (28, 22): 2, (29, 22): 2, (28, 23): 1, (29, 23): 1}   # stone steps up the bank
# the path to the steps, two studs wide so it reads as a path, not a dotted line (v7)
PATH = {(x + a, z + b) for (x, z) in ((28, 24), (29, 26), (30, 28), (31, 30)) for a in (0, 1)
        for b in (0, 1) if x + a < BW and z + b < BD}
def rise_plan() -> tuple:
    """The rise's cells: (plateau, bank, cut band). The band is the cut face toward the Hero and its left flank;
    the bank (cell -> bricks) is every cell within RISE - 1 studs of the plateau (rounded at the corners) that is
    not in front of the face or beside the flank, a brick lower a stud out; the stone steps sit in the plateau and
    the bank."""
    plateau = {(x, z) for z, (x0, x1) in PLATEAU_ROWS.items() for x in range(x0, x1 + 1)}
    x0, x1, z0, z1 = CUT
    f0, f1, g0, g1 = FLANK
    band = ({(x, z) for x in range(x0, x1 + 1) for z in range(z0, z1 + 1)} |
            {(x, z) for x in range(f0, f1 + 1) for z in range(g0, g1 + 1)}) - CUT_BACK
    bank = {}
    for i in range(BW):
        for k in range(BD):
            c = (i, k)
            if c in plateau or c in band or c in PATH or (k >= z0 and f0 <= i <= x1 + 1) or \
                    (i < f0 and g0 <= k <= g1 + 1):
                continue
            d = min(math.hypot(i - p[0], k - p[1]) for p in plateau)
            ring = 1 if d <= 1.5 else 2 if d <= 2.3 else 0
            if ring and RISE - ring > 0:
                bank[c] = RISE - ring
    return plateau, bank, band


FENCE = (11, 21, 3)               # a rail along the cut face's top: its first cell (x, z) and its 1 x 4 sections


def stair(m: Model, x: int, z: int, top: int) -> list:
    """The steps up to the door at the tail, hung from the buck as a post mill's ladder is: the open staircase
    (30134) rising toward -x from x + 6 to x, its top step a plate under the landing's top (`top`, plates) and its
    tab (two studs a plate lower) at x; a 1 x 2 plate on the tab and a 2 x 4 over it and the top step grip the stair
    by six studs, and a doorstep plank on the landing ties that to the floor (held by the tab's two studs alone, the
    stair hung past where they let go). Its foot rests on tiles on the knoll, so it turns with the buck (gripped
    there too, the stair tied the buck to the ground and the turntable could not turn). A tread tile on each step,
    and a stringer down each side, a 1-wide timber hinged at the doorstep's outer edge falling at the steps' pitch
    (bare, the steps read as stacked plates: the lead's look at v12). Returns the parts laid."""
    return [m.add('30134', TIMBER, x, top - 19, z, 1, note='mill stair'),
            m.add('3023b', TIMBER, x, top - 2, z + 1, 1, note='mill stair head', check=False),   # on the tab (the stair's
            # box reaches the top step's height over it; the audit's shapes find no overlap)
            m.add('3020', TIMBER, x, top - 1, z, 1, note='mill stair head'),
            # the doorstep from the door to the stair head, across the line beside the boards (with nothing over it
            # check_design read a seam 6 plates up there), its planks' grain and nails printed
            m.add('3031', TIMBER, x - 2, top, z, note='mill doorstep')] + \
        [m.add(('2431p03', '2431p01')[i % 2], TIMBER, x - 2 + i, top + 1, z, 1, note='mill doorstep')
         for i in range(3)] + \
        [i for (pz, row) in ((z + 1, 0), (z + 3, 1))       # the stringers, hinged at the doorstep's edge, falling
         for i in tilt_beam(m, ((x + 1) * STUD + 10, (top + 1) * PLATE + 14, pz * STUD), 0,   # with the steps
                            -math.degrees(math.atan2(3 * PLATE, STUD)), [8, 1], [1, 8], note='mill stringer',
                            row=row)] + \
        [m.add('2431', TIMBER, x + 1 + i, top - 1 - 3 * i, z, 1, note='mill tread', check=False)   # a tread on
         for i in range(1, 6)]       # each step's studs (bare, the steps read as stacked plates: v12)


def tailpole(m: Model, x: int, y: int, z: int, length: int, deg: float, rng: random.Random) -> dict:
    """The tailpole the miller pushes to turn the mill into the wind: a tilting hinge (3937 on the landing, 3938) and
    on it a beam of a 2 x 10 plate and tiles, tipped `deg` degrees down toward +x about the hinge's pin (turned a
    quarter, the hinge's top tips up toward -x: its far end goes down). x, z: the hinge's cells (along z), y: the
    landing's top (plates). Returns {'end': its far end's top (x, y, z LDU)}."""
    m.add('3937', TIMBER, x, y, z, 1, note='tailpole hinge')
    local = Model('tailpole')
    local.add('3938', TIMBER, x, y + 1, z, 1, note='tailpole hinge')
    # a short plate over the hinge, the long one beyond it under a 2 x 6 tile across their joint (6 studs a side),
    # so the long plate's box keeps clear of the landing's line (over the hinge, its box held a stud column there 10
    # plates down, beside a quarterbar's: a seam, v13; a 2 x 3 end held through a tile's 2 studs hung past where
    # they let go, v10)
    plates = {12: '2445', 3: '3021', 4: '3020', 2: '3022'}
    tiles = {2: '3068b', 3: '26603', 4: '87079', 6: '69729'}
    p_run = [3, length - 3]
    t_run = {15: [6, 4, 3, 2], 16: [6, 4, 4, 2], 14: [6, 4, 2, 2]}[length]
    for run, table, yy in ((p_run, plates, y + 3), (t_run, tiles, y + 4)):
        at = x
        for k in run:
            local.add(table[k], TIMBER, at, yy, z, 0, note='tailpole')
            at += k
    pin = (x * STUD + 10, y * PLATE + 14, 0.0)
    a = -math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    R = ((c, -s, 0), (s, c, 0), (0, 0, 1))
    for p in local.parts:
        o = p['origin']
        w = lib2.apply(R, (o[0] - pin[0], o[1] - pin[1], o[2]))
        m.add_at(p['part'], p['colour'], (w[0] + pin[0], w[1] + pin[1], w[2]), lib2.mul(R, p['M']),
                 note=p['note'], check=False)
    tip = lib2.apply(R, ((x + length) * STUD - pin[0], (y + 5) * PLATE - pin[1], 0))
    return {'end': (tip[0] + pin[0], tip[1] + pin[1], (z + 1) * STUD)}


def build(seed: int = 11, spin: float = 35.0, measure: bool = True, roof_seed: int = 151) -> tuple:
    """The post mill on its rise (module docstring; the lead's go and looks, FINDINGS.txt): a base of big plates;
    the rise, a plateau in turf banks, its cut face toward the Hero and its left flank in beds of rock under the
    turf's lip, a rail along the face's top; a rock knoll on it where the stair lands, stone steps down the bank and
    a path to the front corner; the trestle's piers on stone pads; the buck with its sails, the stair up to its door
    at the tail and the tailpole, the miller at its end. Nothing else on the ground (stones, a barrel, a bucket, a
    crate, sacks and bushes read as dropped pieces: the lead's look at v12). Returns (model, info)."""
    m = Model('post mill on a rise')
    rng = random.Random(seed)
    base = {(i, k) for i in range(BW) for k in range(BD)}
    lib2.fill(m, base, 0, lib2.DARK_TAN, rng, 'plate', note='base', along='z')
    # the second layer's joints a strip over from the first's (on the same lines its edge strip stood alone: v6)
    strip = {c for c in base if c[0] < 2}
    lib2.fill(m, strip, 1, lib2.DARK_TAN, rng, 'plate', note='base')
    lib2.fill(m, base - strip, 1, lib2.DARK_TAN, rng, 'plate', note='base', along='x')
    xc, zc = BX0 + BL // 2, BZ0 + BDK // 2
    plateau, bank, band = rise_plan()
    knoll = set(KNOLL)
    piers = {(xc + dx + a, zc - 1 + b) for dx in (-5, 3) for a in (0, 1) for b in (0, 1)} | \
            {(xc - 1 + a, zc + dz + b) for dz in (-5, 3) for a in (0, 1) for b in (0, 1)}
    assert piers <= plateau, piers - plateau
    pads = ({(c[0] + a, c[1] + b) for c in piers for a in (-1, 0, 1) for b in (-1, 0, 1)} - piers) & plateau
    top = 2 + 3 * RISE                                  # the plateau's top, plates
    miller_at = (33, 19)
    # he stands a brick up on a flat in the bank's foot, in turf (on a grey block he stood on a plinth: the lead's
    # look at v13): the tailpole's end is as much higher as the rise is
    stand = {miller_at: 1, (miller_at[0], miller_at[1] + 1): 1}
    H = {c: RISE for c in plateau} | bank | STEPS | stand
    keep = set(piers) | knoll | set(stand)
    paint = {c: lib2.DBG for c in pads} | {c: lib2.TAN for c in STEPS} | \
        {(x, z): lib2.TAN for x in (28, 29) for z in (19, 20)}
    info = {'rise': outcrop(m, 0, 2, 0, H, rng, face=(0, 1), strata=(lib2.GREEN,), keep=keep, paint=paint,
                            moss=False, plain=set(STEPS) | set(stand), turf_plain=set(stand),
                            beside={c: RISE for c in band})}
    # the cut face and its flank: rock in beds, the turf's plate over its top and lipped down its edge (the turf
    # rolling over), the outer row a plate lower here and there
    x0, x1, z0, z1 = CUT
    f0 = FLANK[0]
    hs = {(x - x0, z - z0): (3 * RISE - 1 if (z == z1 or x == f0) and (x * 7 + z * 3) % 5 == 0 else 3 * RISE)
          for (x, z) in band}
    fx, fz, fn = FENCE
    rail = {(fx - x0 + i, fz - z0) for i in range(4 * fn)}
    kw = dict(turf_back=-1, beds=CUT_BEDS, beside={c: 3 * RISE for c in plateau} | {c: 3 * h for c, h in bank.items()},
              keep=rail, lip_gaps=True, broken=True)
    info['cut'] = strata(m, x0, 2, z0, hs, random.Random(rock_seed(hs, seed, **kw)), **kw)
    lib2.fence(m, fx, 2 + hs[(fx - x0, fz - z0)], fz, fn, colour=TIMBER)
    # the knoll on the plateau under the stair's foot: rock, no turf, its top studded where the stair stands
    kx = min(c[0] for c in knoll)
    kz = min(c[1] for c in knoll)
    hk = {(x - kx, z - kz): h for (x, z), h in KNOLL.items()}
    # its whole top flat in tiles: the stair's foot rests there and slides off it as the buck turns (a cheese lip at
    # its edge stood 8 LDU proud of the tiles and stopped the turn at 2 degrees)
    foot = {(x - kx, z - kz) for (x, z), h in KNOLL.items() if h == max(KNOLL.values())}
    kw2 = dict(turf_back=99, keep=foot, face=(0, 1), beds=CUT_BEDS[1:])
    info['knoll'] = strata(m, kx, top, kz, hk, random.Random(rock_seed(hk, seed + 1, **kw2)), **kw2)
    # the stair's foot rests on tiles there, not gripped: it turns with the buck
    big_tiles(m, {(kx + i, kz + k) for (i, k) in foot}, top + KNOLL[(27, 14)], lib2.DBG, note='knoll top')
    # the path on the ground up to the steps
    big_tiles(m, PATH, 2, lib2.TAN, note='path')
    # the ground beyond the rise: turf
    ground = base - set(H) - band - PATH
    big_tiles(m, ground, 2, lib2.GREEN, note='turf')
    yg = top
    # the buck before the trestle, so the roof's measure sees no other leaning timbers (it took the quarterbars,
    # falling from the post like a roof's halves, for the roof); the trestle's height read from a dry run
    yf = trestle(Model('dry'), xc, zc, yg, yg + 9 + 12 + 4, random.Random(0))['top'] + 2
    landing = {(BX0 + BL + a, zc - 2 + b) for a in (0, 1) for b in range(7)}
    n0 = m.count()
    info['buck'] = buck(m, BX0, BZ0, BL, BDK, yf, 8, rng, spin=spin, measure=measure, landing=landing,
                        roof_seed=roof_seed)
    info['yf'] = yf
    moving = set(range(n0, m.count()))
    info['trestle'] = tr = trestle(m, xc, zc, yg, yg + 9 + 12 + 4, rng)
    assert tr['top'] + 2 == yf
    moving |= {tr['turntable_top']}
    moving |= set(stair(m, BX0 + BL + 2, zc - 2, yf))
    n1 = m.count()
    info['tailpole'] = tailpole(m, BX0 + BL + 1, yf, zc + 3, TAIL_LEN, TAIL_DEG, rng)
    info['moving'] = moving | set(range(n1, m.count()))        # what turns with the buck on its post
    lib2.minifig(m, miller_at[0], 2 + 3 * H[miller_at] if miller_at in H else 2, miller_at[1], 3,
                 torso=lib2.WHITE, legs=lib2.DARK_TAN, hair=lib2.REDDISH_BROWN, note='miller')
    return m, info


TAIL_LEN, TAIL_DEG = 15, 48.0       # its end over the miller's hands, short of them (the turn leaves him; ended between
#                                     them, it took his hand with it); steeper it met the plateau's edge in the turn


# -- writing, with the motion -------------------------------------------------------------------------------------------

def motion_lines(m: Model, hub: int, seconds: float = 8.0, turns: float = 1.0) -> list[str]:
    """The model's own motion (docs/MOTIONS.md): "Turn the sails", the windshaft driven from its poll end, so
    the brake wheel turns the wallower and the stone with it."""
    name = 'Turn the sails'
    return [f'0 !BRICKWORKS MOTION "{name}" AFTER "" SECONDS {lib2._num(seconds)}',
            f'0 !BRICKWORKS MOTION_DRIVER "{name}" TURNS {lib2._num(turns)} SECONDS {lib2._num(seconds)} AT 0 '
            f'JOINT {_ref(m, hub)}']


def _ref(m: Model, i: int) -> str:
    """A motion's joint ref: the part, its colour and its place in LDraw's frame."""
    p = m.parts[i]
    ox, oy, oz = p['origin']
    return f'PART {p["part"]} {p["colour"]} ' + ' '.join(lib2._num(v) for v in (ox, -oy, -oz))


WIND_DEG = 90.0     # the app's sense: its +90 swings the tail toward +z (the close-up's played frames), lib2.yaw(-90)


def wind_lines(m: Model, top: int, degrees: float = WIND_DEG, seconds: float = 4.0) -> list[str]:
    """The second motion: "Turn into the wind", the whole buck a quarter turn on its post's turntable (the miller
    does it with the tail pole), eased at both ends, the tail swinging away from him and the knoll; played again
    backwards it turns back."""
    name = 'Turn into the wind'
    return [f'0 !BRICKWORKS MOTION "{name}" AFTER "" SECONDS {lib2._num(seconds)}',
            f'0 !BRICKWORKS MOTION_TRACK "{name}" 1 TURN AT 0 JOINT {_ref(m, top)}',
            f'0 !BRICKWORKS MOTION_KEY "{name}" 1 0 0 EASE',
            f'0 !BRICKWORKS MOTION_KEY "{name}" 1 {lib2._num(seconds)} {lib2._num(degrees)} EASE']


def write(m: Model, path, title: str, hub: int | None = None, top: int | None = None) -> Path:
    path = Path(path)
    head = [f'0 {title}', f'0 Name: {path.name}', '0 Author: BrickManBill', '0 !LDRAW_ORG Unofficial_Model']
    if hub is not None:
        head += motion_lines(m, hub)
    if top is not None:
        head += wind_lines(m, top)
    path.write_text('\n'.join(head + [''] + m.ldr_lines()) + '\n', encoding='utf-8')
    return path


def main(argv: list[str]) -> int:
    out = Path(argv[1]) if len(argv) > 1 else Path('.')
    what = argv[2] if len(argv) > 2 else 'build'
    out.mkdir(parents=True, exist_ok=True)
    if what == 'build':
        import signalbox
        import vocab
        tag = argv[3] if len(argv) > 3 else 'v1'
        for spin in (35.0, 0.0):        # 35, not 30: at 30 a whip's tip stood level with the roof's verge, a line held both sides that nothing crossed
            m, info = build(spin=spin, measure=spin == 35.0)
            f = write(m, out / f'mill_{tag}_{int(spin)}.ldr', 'Post mill on a rise', hub=info['buck']['shaft']['hub'],
                      top=info['trestle']['turntable_top'])
            ids = [p['part'] for p in m.parts if not vocab.skipped(p['part'])]
            print(f, m.count(), 'parts', len(set(ids)), 'shapes')
            for p in m.problems[:20]:
                print('  ', p)
            print('seams', signalbox.seams(m))
            print('sweep', sweep(m, info['buck']['shaft'])[:6])
            g = info['buck'].get('roof', {}).get('gaps')
            if g:
                print('gaps closed', g.get('closed'), {k: g[k] for k in ('gable_lo', 'gable_hi', 'ridge',
                                                                           'apex_step', 'square')})
            print('tailpole end', [round(v) for v in info['tailpole']['end']], 'yf', info['yf'])
            print('turn', turn_sweep(m, info['trestle']['turntable_top'], info['moving'], -WIND_DEG)[:4])
        return 0
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
