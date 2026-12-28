"""mill: a post mill on a rise (showcase15, January's "It moves"): sails that really turn on a Technic windshaft,
rock that reads as nature, and a gable dressed as the last two builds learned to.

A post mill is a timber body (the buck) that sits on one great upright post, so the whole mill can be turned into
the wind; the sails turn on a windshaft that comes out through the front of the buck (the breast), and inside a
brake wheel on the windshaft drives the stones below. The judges' standing complaints, answered here:

- **The moving part done properly** (`sail_cross`, `windshaft`): the sails are one rigid cross built flat, studs
  out, round a 2 x 2 round brick gripped on a Technic axle (the poll end), then stood up in front of the breast.
  The axle runs through a Technic brick in the breast wall (a round hole: it turns) and a Technic beam across the
  buck behind (the second bearing). Between them the brake wheel, a 24-tooth crown gear, meshes with an 8-tooth
  wallower on an upright stone spindle (the offset official sets mesh them at, read from 8032-1's files), and the
  spindle stands on a turntable under the runner stone: sails, brake wheel, wallower and stone turn together, and
  the model carries a motion ("Turn the sails") that the app plays through those joints. Each sail is a real
  frame: the whip (a 2-wide plate run along the stock), sail bars across it every second stud and a hemlath along
  the far edge, open between them (a lattice you can see through); two sails carry their cloth spread as tan
  tiles on the bars, two are bare.
- **Rock that reads as nature** (`outcrop`): a cuesta, not a heap. The strata dip one way: each layer is one
  stone (a stratum's colour, two greys and a band of dark tan), its gentle back falling in long 33-degree slopes,
  its face steep (45-degree slopes, 75-degree slopes) with the next stratum's lip standing proud of it over an
  inverted slope (an undercut ledge); a face of wedge plates stood studs out on brackets (a SNOT face whose cut
  corner makes a slanting joint); a few loose blocks at the foot turned off the grid on a single stud; moss in
  olive and dark green on the tops and grass up to the foot.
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
import ridgegap  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402

# -- colours ---------------------------------------------------------------------------------------------------------
WEATHER = lib2.WHITE              # the buck's weatherboarding
TRIM = lib2.REDDISH_BROWN         # bargeboards, finials, window frames
FRAME = lib2.REDDISH_BROWN        # the sails' stocks, whips, bars and hemlaths
CLOTH = lib2.TAN                  # the sail cloth spread on two sails
IRON = lib2.DBG                   # the poll end, the windshaft's collars
TIMBER = lib2.REDDISH_BROWN       # the trestle
PIER = lib2.DBG                   # the brick piers under the crosstrees
STRATA = (lib2.DBG, lib2.LBG, lib2.DARK_TAN, lib2.LBG, lib2.DBG, lib2.LBG)    # the outcrop's layers, bottom up

WEATHERBOARD = {1: '3005', 2: '2877'}         # grille bricks: their ribs read as boards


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
GAP = 2                            # the lattice's opening between whip and hemlath, studs
BARS = (4, 6, 8, 10, 12, 14, 15)   # the sail bars, every second stud and at the tip


def _arm(base: float, clothed: bool, frame=FRAME, cloth=CLOTH) -> Model:
    """One sail built along +x, two plates thick (the lead's look at the module: 2 x 16 stocks and stacked frames
    read as heavy ladders): on the layer `base` the whip, one plate a stud wide from the poll end (r -2) to the tip,
    and the hemlath GAP studs past it from SAIL_IN; on the layer over them the sail bars, 1 x 4 tiles across whip and
    hemlath (BARS), and a tile on every other stud of both. Clothed: 2 x 2 tan plates in the opening, one under each
    bar (the bar's tile holds it), and tan tiles between the bars over them, flush: the cloth spread; else the
    opening stays open. Every piece of whip and hemlath carries a bar, so the joints are held through them."""
    a = Model('sail')
    lib2.run(a, lib2.PLATE1, frame, -2, base, 0, SAIL_OUT + 2, 'x', note='whip')
    lib2.run(a, lib2.PLATE1, frame, SAIL_IN, base, 1 + GAP, SAIL_OUT - SAIL_IN, 'x', note='hemlath')
    a.add('3069b', frame, 2, base + 1, 0, note='whip tile')             # the whip's bare studs inside the lattice
    if not clothed:
        for r in BARS:
            a.add('2431', frame, r, base + 1, 0, 1, note='sail bar')
        for r in range(SAIL_IN, SAIL_OUT):
            if r not in BARS:
                for z in (0, 1 + GAP):
                    a.add('3070b', frame, r, base + 1, z, note='sail tile')
        return a
    # clothed: the cloth spread over the frame between whip and hemlath, the bars under it: plates under whip,
    # opening and hemlath (they tie the two), the opening's studs under tan tiles a plate under the frame's edge
    # tiles, so the canvas reads as one panel framed by the whip and the hemlath (cloth tiles between brown bars read
    # as a ladder with tan rungs, b3 and v5)
    lib2.fill(a, {(r, z) for r in range(SAIL_IN, SAIL_OUT) for z in range(GAP + 2)}, base - 1, cloth,
              random.Random(5), 'plate', note='sail cloth', along='x')
    for z in range(1, 1 + GAP):
        lib2.run(a, lib2.TILE1, cloth, SAIL_IN, base, z, SAIL_OUT - SAIL_IN, 'x', note='sail cloth')
    for z in (0, 1 + GAP):
        lib2.run(a, lib2.TILE1, frame, SAIL_IN, base + 1, z, SAIL_OUT - SAIL_IN, 'x', note='sail edge')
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


# -- the buck ----------------------------------------------------------------------------------------------------------

SIDE_STUD = {4: '30414', 2: '11211', 1: '87087'}      # bricks with studs on one side, for the boards' tiles
FACE_OF = {'front': '+z', 'back': '-z', 'left': '-x', 'right': '+x'}
OUT_TURN = {'front': 0, 'back': 2, 'right': 1, 'left': 3}


def clapboard(m: Model, x0: int, z0: int, W: int, D: int, y: int, courses: int, colour, trim, rng: random.Random,
              holes=(), special=None, bare_top=(), post_courses=None) -> int:
    """Weatherboarded walls round x0..x0+W-1, z0..z0+D-1 from y plates up (the lead's look at the module: grille bricks
    read as plain white at the Hero's distance): every course a run of bricks with studs on their outer side and
    tiles on those studs, each tile 8 proud and 4 short of the course above, so every board throws a shadow line
    onto the one below, the tiles' joints kept off the bricks' (they tie them) and every course's joints off the
    last's. The corners are bonded as lifeboat.ring bonds them (front and back own them one course, the ends the
    next), each corner two studs of plain bricks in `trim` on both faces: a corner board, flush with the walls,
    the boards butting it. holes: lifeboat.Hole openings; special(wall, cell, course) -> (part, colour, length) a
    piece of its own (a bearing); bare_top: walls whose top course carries no boards (a roof's eave over it).
    Returns the top (plates)."""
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
                if along_x:
                    m.add(part, col, cell, yy, fixed, rot if part in SIDE_STUD.values() else 0, note='wall')
                else:
                    m.add(part, col, fixed, yy, cell, rot if part in SIDE_STUD.values() else 1, note='wall')

            fixed_pieces = {}                      # first cell -> (part, colour, length)
            corners = (x0, xr) if along_x else (z0, zf)     # behind the corner posts: no boards there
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
                pieces = lib2.split(n, [4, 2, 1], rng, {j - a for j in prev[w]})
                at, bj = a, set()
                for k in pieces:
                    lay(SIDE_STUD[k] if boards else lib2.BRICK1[k], colour, at)
                    at += k
                    bj.add(at)
                joints |= {a + j for j in lib2.joints_of(pieces)} | {a, b + 1}
                if not boards:
                    continue
                a = a + 1 if a in corners else a
                b = b - 1 if b in corners else b
                n = b - a + 1
                if n <= 0:
                    continue
                at = a
                for k in lib2.split(n, [8, 6, 4, 3, 2, 1], rng, {j - a for j in bj}):
                    if along_x:
                        zf_ = (fixed + 1) * STUD if w == 'front' else fixed * STUD - 8
                        m.add_face(lib2.TILE1[k], colour, FACE_OF[w], (at * STUD, yy * PLATE + 4, zf_), 0,
                                   note='weatherboard')
                    else:
                        xf_ = (fixed + 1) * STUD if w == 'right' else fixed * STUD - 8
                        m.add_face(lib2.TILE1[k], colour, FACE_OF[w], (xf_, yy * PLATE + 4, at * STUD), 1,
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
    side walls), a side window open on the brake wheel (+z wall), the door in the back (+x) gable wall, the roof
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
    holes = [Hole('front', x0 + 2, x0 + 3, yt - 3, yt + 3, 'window'),
             Hole('front', x0 + 5, x0 + 6, yf + 9, yf + 15, 'window'),
             Hole('back', x0 + 2, x0 + 3, yf + 9, yf + 15, 'window'),
             Hole('right', zc - 2, zc + 1, yf, yf + 18, 'door'),
             Hole('front', x0 + 4, x0 + 4, yt, yt + 3, 'blocked'),
             Hole('back', x0 + 4, x0 + 4, yt, yt + 3, 'blocked')]

    def special(w, cell, course):
        if w == 'left' and course == top and cell == zc - 1:
            return ('3700', lib2.BLACK, 2)
        return None

    ye = clapboard(m, x0, z0, L, D, yf, courses, WEATHER, TRIM, rng, holes=holes, special=special,
                   bare_top=bare_top)
    info['eave'] = ye
    # the second bearing: a Technic beam across the buck, its ends in the side walls
    m.add('3702', lib2.WHITE, x0 + 4, yt, z0, 1, note='windshaft beam')
    # the side window on the brake wheel, open (its gears seen through it); two glazed lights lower in the sides
    m.add('60592', TRIM, x0 + 2, yt - 3, z0 + D - 1, 0, note='window')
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

def _frame(ex: tuple, ez: tuple) -> tuple:
    """The turn whose local x is ex and local z is ez (unit, square to each other)."""
    ey = (ez[1] * ex[2] - ez[2] * ex[1], ez[2] * ex[0] - ez[0] * ex[2], ez[0] * ex[1] - ez[1] * ex[0])
    return tuple(tuple((ex, ey, ez)[j][i] for j in range(3)) for i in range(3))


def quarterbar(m: Model, low: tuple, high: tuple, out: tuple, colour=TIMBER, foot: bool = False) -> int:
    """A quarterbar from a crosstree's hole to the post's: a 7-long Technic beam lying on the faces they share (out:
    the faces' outward normal), its first hole pinned at `low` and its sixth at `high` (the holes' centres on the
    face, LDU; 100 apart: a 3-4-5 triangle, 60 across and 80 up), its last hole over the post's pin (its foot past
    the crosstree read as a stud's column of its own beside the stair: a seam); a friction pin in each, half in the brick, half in the beam. Returns the parts laid."""
    d = tuple((high[i] - low[i]) / 100.0 for i in range(3))
    assert abs(sum(v * v for v in d) - 1) < 1e-6, d
    # a beam's holes run along its own y (20 thick that way), its length along z, hole i at z -60 + 20 i
    first = 1 if foot else 0                    # the hole pinned at the crosstree: the second (a foot past it) or the first
    centre = tuple(low[i] + (60 - 20 * first) * d[i] + 10 * out[i] for i in range(3))
    ex = (out[1] * d[2] - out[2] * d[1], out[2] * d[0] - out[0] * d[2], out[0] * d[1] - out[1] * d[0])
    M = tuple(tuple((ex, out, d)[j][i] for j in range(3)) for i in range(3))
    m.add_at('32524', colour, centre, M, note='quarterbar', check=False)
    # the open holes on its outer face plugged with half pins, iron bolt heads (the lead's look at the module: open
    # holes read as machinery, not timber)
    bolt = _frame(tuple(-v for v in out), d)
    for i in sorted(set(range(7)) - {first, first + 5} - ({6} if not foot else set())):
        z = -60 + 20 * i
        m.add_at('4274', lib2.LBG, tuple(centre[k] + d[k] * z + out[k] * 10 for k in range(3)), bolt,
                 note='quarterbar bolt', check=False)
    up = (0, 1, 0)
    pin = _frame(out, (up[1] * out[2] - up[2] * out[1], up[2] * out[0] - up[0] * out[2],
                       up[0] * out[1] - up[1] * out[0]))
    for p in (low, high):
        m.add_at('2780', lib2.BLACK, p, pin, note='quarterbar pin', check=False)
    return 3


def trestle(m: Model, xc: int, zc: int, yg: int, yb: int, rng: random.Random) -> dict:
    """The trestle under the buck's middle (xc, zc: the post's line, a stud corner): brick piers on the ground (top
    yg plates), two crosstrees (two rows of 1-wide bricks, along x then along z over it), the post up to a 4 x 4
    plate and the 4 x 4 turntable the buck turns on (base and top, the app's joint), its top at yb plates (rounded
    down to the post's courses), and four quarterbars, each a Technic beam pinned from a crosstree's Technic brick
    to the post's: the post's first course a plate, so its holes stand 80 LDU over the crosstrees' (a 3-4-5
    triangle: 3 studs out, 4 up, the beam's holes 5 apart). Returns info."""
    info = {}
    for dx in (-4, 2):
        m.add('3003', PIER, xc + dx, yg, zc - 1, note='pier')
    for dz in (-4, 2):
        m.add('3003', PIER, xc - 1, yg, zc + dz, note='pier')
        m.add('3003', PIER, xc - 1, yg + 3, zc + dz, note='pier')
    # crosstree A along x (rows zc-1 and zc), a Technic brick in each row 3 studs off the post's line, other ends
    ya, yb_ = yg + 3, yg + 6
    m.add('3009', TIMBER, xc - 4, ya, zc, 0, note='crosstree')
    m.add('3700', TIMBER, xc + 2, ya, zc, 0, note='crosstree')
    m.add('3700', TIMBER, xc - 4, ya, zc - 1, 0, note='crosstree')
    m.add('3009', TIMBER, xc - 2, ya, zc - 1, 0, note='crosstree')
    # crosstree B along z (columns xc-1 and xc) over it
    m.add('3700', TIMBER, xc, yb_, zc - 4, 1, note='crosstree')
    m.add('3009', TIMBER, xc, yb_, zc - 2, 1, note='crosstree')
    m.add('3009', TIMBER, xc - 1, yb_, zc - 4, 1, note='crosstree')
    m.add('3700', TIMBER, xc - 1, yb_, zc + 2, 1, note='crosstree')
    # the post: a plate, a brick, the x bars' Technic course, the z bars' Technic course, then bricks
    y = yg + 9
    m.add('3022', TIMBER, xc - 1, y, zc - 1, note='post')
    m.add('3003', TIMBER, xc - 1, y + 1, zc - 1, note='post')
    m.add('3700', TIMBER, xc - 1, y + 4, zc - 1, 0, note='post')
    m.add('3700', TIMBER, xc - 1, y + 4, zc, 0, note='post')
    m.add('3700', TIMBER, xc - 1, y + 7, zc - 1, 1, note='post')
    m.add('3700', TIMBER, xc, y + 7, zc - 1, 1, note='post')
    ha, hb = ya * PLATE + 3 * PLATE - 10, yb_ * PLATE + 3 * PLATE - 10        # the crosstrees' holes (LDU)
    X, Z = xc * STUD, zc * STUD
    # a pinwheel: each bar passes outside a different corner of the post (an x bar and a z bar past one corner
    # crossed each other there: the audit, m7)
    for sx, sz in ((1, 1), (-1, -1)):        # the x bars on the post's +z and -z faces
        quarterbar(m, (X + 60 * sx, ha, Z + 20 * sz), (X, ha + 80, Z + 20 * sz), (0, 0, sz))
    for sx, sz in ((1, -1), (-1, 1)):        # the z bars on its +x and -x faces
        quarterbar(m, (X + 20 * sx, hb, Z + 60 * sz), (X + 20 * sx, hb + 80, Z), (sx, 0, 0), foot=True)
    y += 10
    while y + 3 <= yb - 4:
        m.add('3941', TIMBER, xc - 1, y, zc - 1, note='post')
        y += 3
    m.add('3031', TIMBER, xc - 2, y, zc - 2, note='post cap')
    info['turntable'] = m.add('3403', lib2.BLACK, xc - 2, y + 1, zc - 2, note='post turntable')
    info['turntable_top'] = m.add_at('3404', lib2.BLACK, m.parts[info['turntable']]['origin'], lib2.FACE['up'],
                                     note='post turntable', check=False)
    info['top'] = y + 4
    return info


# -- rock ------------------------------------------------------------------------------------------------------------------

def outcrop(m: Model, x: int, y: int, z: int, H: dict, rng: random.Random, face=(0, 1),
            strata=STRATA, keep=frozenset(), paint=None, moss=True, plain=frozenset(), plain_colour=lib2.DBG,
            beside=None) -> dict:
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
        if rest & plain:                   # a path's steps: plain risers in stone, no bank
            lib2.fill(m, rest & plain, yy, lambda r: plain_colour, rng, 'brick', note=f'step {L}',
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


BEDS = ((3, lib2.DBG), (1, lib2.DARK_TAN), (3, lib2.DBG), (1, lib2.LBG), (3, lib2.DBG), (1, lib2.DARK_TAN),
        (1, lib2.DBG), (3, lib2.DBG), (1, lib2.LBG))      # a brick or a plate a bed, bottom up


def strata(m: Model, x: int, y: int, z: int, H: dict, rng: random.Random, face=(0, 1), bands=BANDS,
           turf_back: int = 2, facets: bool = True, keep=frozenset(), beds=None, beside=None) -> dict:
    """Rock as beds of plates (the strata), on the surface at y over cells x+i, z+k, each column H[(i, k)] plates
    tall: every plate layer filled with the biggest plates that fit in its bed's colour (BANDS, bottom up), in a
    random order of cells; a cuesta, so the columns more than `turf_back` studs behind the scarp (the side `face`
    looks to) carry their top bed as turf. Every column is capped (keep: local cells left studded, a boulder's
    seat): where it stands over a lower neighbour a cheese slope falls to it (each bed's weathered lip), else a
    tile, a moss plate or a tuft; facets: turned slopes on the scarp's ledges. Returns {'H': heights by cell,
    'caps': n, 'facets': n}."""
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
                if cs:
                    _rfill(m, cs, y + layer, col, rng, note=f'stratum {layer}')
        by_layer = {}
        for c in H:
            if Hr[c] < H[c]:
                by_layer.setdefault(Hr[c], set()).add(c)
        for layer, cs in sorted(by_layer.items()):
            _rfill(m, cs, y + layer, lib2.GREEN, rng, note=f'stratum {layer}')
    faceted = _facets(m, H, y, near, rng, face, turf_back) if facets else set()
    caps = 0
    moss = lib2.mix((lib2.OLIVE_GREEN, 3), (lib2.DARK_GREEN, 2))
    flats = {}                                   # interior tops by (height, colour): big tiles
    for c in sorted(H):
        if c in faceted or c in keep:
            continue
        h = H[c]
        lower = sorted((H.get((c[0] + d[0], c[1] + d[1]), beside.get((c[0] + d[0], c[1] + d[1]), 0)), d) for d in DIRS)
        grassy = turf(c, h - 1)
        if lower[0][0] < h:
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
    return {'H': H, 'caps': caps, 'facets': len(faceted) // 4}


def boulder(m: Model, cell: tuple, y: int, rng: random.Random, colour=lib2.DBG, note: str = 'boulder') -> int:
    """A boulder as sets build one: the 4 x 4 x 3 rock (30294c01) on a jumper's single stud, so it may stand at any
    turn. cell: the jumper's low corner (a 2 x 2 at cell, its stud at cell + 1), y: the surface under the jumper
    (plates). Laid only where its exact shape keeps off everything (gable.clear); returns 1, or 0 when it does not fit
    and nothing is laid. (The newer halves, 42291 and 42284, cannot pass Tested: alone the bottom is an open bowl, and
    nested they run 1.3 to 3.7 LDU into each other at every height that holds the top: rockstack.py, m14.)"""
    import gable
    P = ((cell[0] + 1) * STUD, (y + 1) * PLATE, (cell[1] + 1) * STUD)
    ob = (P[0], P[1] + 72, P[2])
    for _ in range(8):
        Mb = lib2.yaw(rng.uniform(0, 360))
        if gable.clear(m, BOULDER, Mb, ob):
            break
    else:
        return 0
    m.add('87580', colour if lib2.made_in('87580', colour) else lib2.DBG, cell[0], y, cell[1],
          note=note + ' seat')
    m.add_at(BOULDER, colour, ob, Mb, note=note, check=False)
    # its four top studs under a round tile of moss, turned with it (bare, the studs read as a toy's, m15)
    m.add_at('14769', rng.choice((lib2.OLIVE_GREEN, lib2.SAND_GREEN, lib2.DARK_GREEN)), (ob[0], ob[1] + 8, ob[2]), Mb,
             note=note + ' moss', check=False)
    return 1


BOULDER = '30294c01'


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


# part, its centre tube's offset toward its fall, its origin over its foot, colour (a 2 x 2 curved slope, 15068,
# has no tube at its middle: on one stud it ran 4 LDU into the seat and was held by nothing, m10)
FACET_PARTS = (('3039', 10, 24, lib2.DBG), ('3039', 10, 24, lib2.DBG), ('3039', 10, 24, lib2.DARK_TAN),
               ('3039', 10, 24, lib2.DBG), ('3039', 10, 24, lib2.LBG))


def _facets(m: Model, H: dict, y: int, near: dict, rng: random.Random, face: tuple, turf_back: int) -> set:
    """The scarp's facets: on each ledge of the scarp a 2 x 2 wide enough to take it, a jumper and on its single
    stud a 2 x 2 slope or curved slope turned off the grid (its fall toward the face, 15 to 40 degrees either
    way), so the beds' square outline breaks into angled faces; each turned only where its exact box keeps off
    everything round it. Returns the cells they cap."""
    used = set()
    base_deg = {(0, 1): 0, (1, 0): 90, (0, -1): 180, (-1, 0): 270}
    cells = sorted(H, key=lambda c: (near[c], rng.random()))
    for (i, k) in cells:
        block = [(i, k), (i + 1, k), (i, k + 1), (i + 1, k + 1)]
        if any(c not in H or c in used or near[c] > turf_back for c in block):
            continue
        h = H[(i, k)]
        if any(H[c] != h for c in block):
            continue
        # a ledge: the block stands over lower ground on the face's side
        front = [(c[0] + face[0], c[1] + face[1]) for c in block]
        if not any(H.get(q, 0) < h for q in front if q not in block):
            continue
        part, tube, lift, colour = FACET_PARTS[len(used) // 4 % len(FACET_PARTS)]
        top = (y + h + 1) * PLATE                              # the seat's top
        # seats: a jumper's stud at the block's middle, else a 1 x 1 plate on one of the two cells toward the face
        # (the facet then hangs half a stud over the ledge and clears a taller bed behind or beside it), the
        # block's other cells tiled under its overhang
        fronts = sorted(block, key=lambda c: -(c[0] * face[0] + c[1] * face[1]))[:2]
        seats = [('87580', ((i + 1) * STUD, (k + 1) * STUD), None)] + \
                [('3024', (c[0] * STUD + 10, c[1] * STUD + 10), c) for c in rng.sample(fronts, 2)]
        r = 60
        P0 = ((i + 1) * STUD, (k + 1) * STUD)
        near_parts = [lib2._obb_of(p['part'], p['M'], p['origin']) for p in m.parts
                      if p['hi'][1] > top - 2 and p['lo'][1] < top + 30
                      and p['lo'][0] < P0[0] + r and p['hi'][0] > P0[0] - r
                      and p['lo'][2] < P0[1] + r and p['hi'][2] > P0[1] - r]
        placed = False
        for seat, (sx, sz), cell in seats:
            for turn in rng.sample((-35, -25, -15, 15, 25, 35), 6):
                M = lib2.yaw(base_deg[face] + turn)
                off = lib2.apply(M, (0, 0, tube))
                origin = (sx - off[0], top + lift, sz - off[2])
                # the slope and the tile on its top studs, each clear (a bed's box leaves out its studs: a facet
                # under another's foot ran its studs and its tile into it, m11)
                if lib2._hits_any(lib2._obb_of(part, M, origin), near_parts, tol=1.0) or lib2._hits_any(
                        lib2._obb_of('3069b', M, (origin[0], origin[1] + 8, origin[2])), near_parts, tol=0.5):
                    continue
                if cell is None:
                    m.add(seat, colour, i, y + h, k, note='stratum facet seat')
                else:
                    m.add(seat, colour, cell[0], y + h, cell[1], note='stratum facet seat')
                    for c in block:
                        if c != cell:
                            m.add('3070b', colour, c[0], y + h, c[1], note='stratum facet seat')
                m.add_at(part, colour, origin, M, note='stratum facet', check=False)
                # its two top studs under a tile turned with it (a stone's top, not a brick's), now and then moss
                cap = lib2.mix((colour, 3), (lib2.OLIVE_GREEN, 1))(rng)
                m.add_at('3069b', cap, (origin[0], origin[1] + 8, origin[2]), M, note='stratum facet top',
                         check=False)
                used |= set(block)
                placed = True
                break
            if placed:
                break
    return used


# -- the close-up ----------------------------------------------------------------------------------------------------

MODULE_ROCK = [   # the 8 x 8 patch in plates (k: z from the back, i: x): a cuesta whose scarp looks +z, to the Hero
    [0, 2, 2, 3, 3, 2, 0, 0],
    [2, 3, 4, 4, 5, 3, 2, 0],
    [2, 4, 6, 6, 7, 7, 4, 2],
    [3, 5, 6, 6, 7, 7, 5, 2],
    [3, 9, 9, 13, 13, 10, 10, 3],      # the crest: ledges two studs square, each a facet's seat
    [0, 9, 9, 13, 13, 10, 10, 0],
    [0, 5, 5, 8, 8, 4, 4, 0],
    [0, 5, 5, 8, 8, 4, 4, 0],
]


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


def module(seed: int = 7, spin: float = 45.0, roof: bool = True, measure: bool = True,
           rock_at: tuple = (10, 15)) -> tuple:
    """The technique close-up at the mill's own scale: the buck on its trestle with the sails on the windshaft,
    turned `spin` degrees, the gables with boards and finials, and an 8 x 8 patch of rock in front. Returns
    (model, info)."""
    m = Model(f'post mill close-up, sails at {spin:g} degrees')
    rng = random.Random(seed)
    W, Dz = 26, 24
    base = {(i, k) for i in range(W) for k in range(Dz)}
    lib2.woven(m, base, 0, lib2.DARK_TAN, rng, note='base')
    x0, z0, L, D = 12, 6, 8, 8
    xc, zc = x0 + L // 2, z0 + D // 2
    # rock_at: the patch clear of the sails' sweep (at x 2..9 a sail's tip met its crest at 88 degrees)
    rock_cells = {(rock_at[0] + i, rock_at[1] + k) for k in range(8) for i in range(8) if MODULE_ROCK[k][i] > 0}
    pier_cells = {(xc + dx + a, zc - 1 + b) for dx in (-4, 2) for a in (0, 1) for b in (0, 1)} | \
                 {(xc - 1 + a, zc + dz + b) for dz in (-4, 2) for a in (0, 1) for b in (0, 1)}
    lawn = base - rock_cells
    # a boulder in the turf beside the scarp, a stud's column clear of the trestle's quarterbar (beside it the two
    # left a line nothing crosses for 6 plates: signalbox.seams)
    flank = (rock_at[0] + 10, rock_at[1] + 4)
    flank_cells = {(flank[0] + a, flank[1] + b) for a in (0, 1) for b in (0, 1)}
    lifeboat.turf(m, lawn, 2, rng, keep=pier_cells | flank_cells)
    info = {}
    heights = {(i, k): MODULE_ROCK[k][i] for k in range(8) for i in range(8)}
    crest = (3, 4)                                         # the highest ledge: a boulder crowns it
    seat = {(crest[0] + a, crest[1] + b) for a in (0, 1) for b in (0, 1)}
    kw = dict(turf_back=3, facets=False, keep=seat)
    hand = random.Random(rock_seed(heights, seed, **kw))
    info['rock'] = strata(m, rock_at[0], 2, rock_at[1], heights, hand, **kw)
    # boulders as sets build them (the 4 x 4 rock's halves, each turned its own way): the 2 x 2 slopes turned on
    # single studs read as scattered boxes in the module's renders (m11, m13)
    info['boulders'] = [
        boulder(m, (rock_at[0] + crest[0], rock_at[1] + crest[1]), 2 + heights[crest], rng, lib2.DBG),
        boulder(m, flank, 5, rng, lib2.DARK_TAN)]
    yg = 5
    info['trestle'] = tr = trestle(m, xc, zc, yg, yg + 9 + 12 + 4, rng)
    yf = tr['top'] + 2
    info['buck'] = buck(m, x0, z0, L, D, yf, 8, rng, spin=spin, roof=roof, measure=measure)
    return m, info


# -- the build: the mill on its rise -------------------------------------------------------------------------------------

BW, BD = 34, 32                           # the base
BX0, BZ0, BL, BDK = 12, 12, 8, 8          # the buck
# the rise: a plateau two bricks up under the trestle and the ladder's foot, a turf bank of two courses round its
# back and sides with no noise in its outline (a noisy outline laid slopes every way: dots of green, v7), and toward
# the Hero its cut face, rock in beds with the turf over its top
PLATEAU_ROWS = {10: (13, 21), 11: (11, 25)} | {z: (10, 30) for z in range(12, 21)} | {21: (26, 30)}
CUT = (10, 25, 21, 22)                    # the cut face's band: x0..x1, z0..z1 (cells), looking +z, to the Hero
CUT_LEDGE = {(x, 23): h for x, h in ((13, 3), (14, 4), (15, 3), (16, 2))}    # a fallen block's shelf at its foot
CUT_BEDS = ((1, lib2.DARK_TAN), (3, lib2.DBG), (1, lib2.LBG))                 # under the turf's plate, bottom up
KNOLL = {(x, z): h for (x, z, h) in      # rock on the plateau under the stair's foot, a step down toward the path
         [(x, z, 6) for x in (27, 28, 29) for z in range(13, 18)] + [(x, 18, 3) for x in (27, 28, 29)]}
STEPS = {(28, 21): 2, (29, 21): 2, (28, 22): 1, (29, 22): 1}    # stone steps up the bank to the plateau (bricks)
# the path to the steps, two studs wide so it reads as a path, not a dotted line (v7)
PATH = {(x + a, z + b) for (x, z) in ((28, 23), (29, 25), (30, 27), (31, 29), (32, 31)) for a in (0, 1)
        for b in (0, 1) if x + a < BW and z + b < BD}
# low stones half sunk at the cut face's foot, as pieces fallen from it (scattered over the lawn they read as dots)
STONES = [(10, 23, "wedge"), (18, 24, "slope"), (23, 23, "wedge")]


def rise_plan() -> tuple:
    """The rise's cells: (plateau, bank, cut band). The bank is every cell within two studs of the plateau (rounded
    at the corners) that is not in front of the cut face; the stone steps sit in the plateau and the bank."""
    plateau = {(x, z) for z, (x0, x1) in PLATEAU_ROWS.items() for x in range(x0, x1 + 1)}
    x0, x1, z0, z1 = CUT
    band = {(x, z) for x in range(x0, x1 + 1) for z in range(z0, z1 + 1)} | set(CUT_LEDGE)
    bank = set()
    for i in range(BW):
        for k in range(BD):
            c = (i, k)
            if c in plateau or c in band or c in PATH or (k >= z0 and x0 <= i <= x1 + 1):
                continue
            if any(math.hypot(i - p[0], k - p[1]) <= 2.3 for p in plateau):
                bank.add(c)
    return plateau, bank, band


def stones(m: Model, spots, y: int, rng: random.Random) -> set:
    """Low stones half sunk in the turf: a wing plate and a slope at different heights in two greys and dark tan,
    on the turf's lower plates (y: their top) so the turf's top course comes up round them. Returns the cells."""
    used = set()
    for (x, z, kind) in spots:
        c1, c2 = rng.sample((lib2.DBG, lib2.LBG, lib2.DARK_TAN, lib2.DBG), 2)
        if kind == 'wedge':
            idx = [m.add('43722a', c1, x, y, z, 0, note='stone'),            # a wing plate, a cut corner
                   m.add('3040b', c2, x, y + 1, z, 1, note='stone')]
        else:
            idx = [m.add('3039', c1, x, y, z, 2, note='stone'),
                   m.add('26601', c2, x + 2, y, z, 1, note='stone')]
        for i in idx:
            lo, hi = m.parts[i]['lo'], m.parts[i]['hi']
            used |= {(a, b) for a in range(int(lo[0] // STUD), int((hi[0] - 0.5) // STUD) + 1)
                     for b in range(int(lo[2] // STUD), int((hi[2] - 0.5) // STUD) + 1)}
    return used


MILLSTONE_AT = (24, 26)                    # a worn runner stone laid in the grass by the path, its 4 x 4 cells' corner
TUFTS = ((9, 24), (17, 24), (22, 27), (26, 24), (12, 26))     # tall grass at the cut face's foot, each on a plate
GRASS = ((8, 22), (21, 26), (28, 28))


def yard(m: Model, y: int, rng: random.Random) -> set:
    """What lies about a working mill: by the sacks on the plateau (y: its top) a barrel, a crate and a bucket; a
    worn millstone in the grass by the path; tall grass at the cut face's foot (each tuft on a plate, so its leaves
    clear the turf's tiles). Returns the ground cells they hold (the turf leaves them studded). (A sitting cat on the
    crate was held by nothing in the audit: its underside is no anti-stud the app knows.)"""
    m.add('2489', TIMBER, 20, y, 18, note='yard barrel')
    lib2.crate(m, 26, y, 19, colour=TIMBER)
    m.add('6141', lib2.DBG, 19, y, 20, note='yard bucket seat')             # its rim flares over the next cells
    m.add('12884', lib2.LBG, 19, y + 1, 20, note='yard bucket')
    held = set()
    x, z = MILLSTONE_AT
    m.add('87081', lib2.DBG, x, 2, z, note='old millstone')
    held |= {(x + a, z + b) for a in range(4) for b in range(4)}
    for (tx, tz) in TUFTS:
        m.add('3024', lib2.GREEN, tx, 2, tz, note='tuft seat')
        m.on_stud('32607', rng.choice((lib2.GREEN, lib2.OLIVE_GREEN)), tx, 3, tz, rng.choice((0, 90, 180, 270)),
                  note='tuft')
        held.add((tx, tz))
    for (gx, gz) in GRASS:
        m.add('15279', lib2.OLIVE_GREEN, gx, 2, gz, note='tall grass')
        held.add((gx, gz))
    # two low bushes at the rise's back foot: leaves on a stem a brick up, so they spread over the turf's tiles
    for (bx, bz) in BUSHES:
        m.add('3062b', lib2.REDDISH_BROWN, bx, 2, bz, note='bush stem')
        m.on_stud('2423', lib2.DARK_GREEN, bx, 5, bz, rng.choice((0, 90, 180, 270)), note='bush')
        held.add((bx, bz))
    return held


BUSHES = ((3, 6), (30, 4))
FENCE = (11, 21, 3)               # a rail along the cut face's top: its first cell (x, z) and its 1 x 4 sections


def stair(m: Model, x: int, y: int, z: int, top: int) -> int:
    """The steps up to the door at the tail: the open staircase (30134) rising toward -x, its top tab a plate under
    the landing's edge (`top`: the landing's top, plates), its foot on the knoll. Not tied to the buck, so the buck
    can still turn on its post. Returns the parts laid."""
    m.add('30134', TIMBER, x, y, z, 1, note='mill stair')
    return 1


def tailpole(m: Model, x: int, y: int, z: int, length: int, deg: float, rng: random.Random) -> dict:
    """The tailpole the miller pushes to turn the mill into the wind: a tilting hinge (3937 on the landing, 3938) and
    on it a beam of a 2 x 10 plate and tiles, tipped `deg` degrees down toward +x about the hinge's pin (turned a
    quarter, the hinge's top tips up toward -x: its far end goes down). x, z: the hinge's cells (along z), y: the
    landing's top (plates). Returns {'end': its far end's top (x, y, z LDU)}."""
    m.add('3937', TIMBER, x, y, z, 1, note='tailpole hinge')
    local = Model('tailpole')
    local.add('3938', TIMBER, x, y + 1, z, 1, note='tailpole hinge')
    # the tiles' joints off the plates' (on one line the beam's end was a piece of its own: Tested, v4)
    js = lib2.run(local, {12: '2445', 4: '3020', 6: '3795', 10: '3832'}, TIMBER, x, y + 3, z, length, 'x',
                  note='tailpole')
    lib2.run(local, {2: '3068b', 4: '87079', 6: '69729'}, TIMBER, x, y + 4, z, length, 'x', avoid=js,
             note='tailpole')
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
    """The post mill on its rise (module docstring; the lead's go and four notes, FINDINGS.txt): a base of big
    plates; a turfed rise of three terraces under the trestle, longer toward the back; its cut face toward the Hero
    in strata, turf rolling over the top; a rock knoll behind with steps down its side, where the stair lands; a
    path from the front corner to the steps; low stones half sunk at the scarp's foot; the trestle's piers on stone
    pads; the buck with its sails, the stair up to its door at the tail and the tailpole, the miller at its end, sacks
    by the steps. Returns (model, info)."""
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
    piers = {(xc + dx + a, zc - 1 + b) for dx in (-4, 2) for a in (0, 1) for b in (0, 1)} | \
            {(xc - 1 + a, zc + dz + b) for dz in (-4, 2) for a in (0, 1) for b in (0, 1)}
    pads = {(c[0] + a, c[1] + b) for c in piers for a in (-1, 0, 1) for b in (-1, 0, 1)} - piers
    assert pads <= plateau, pads - plateau
    H = {c: 2 for c in plateau} | {c: 1 for c in bank} | STEPS
    miller_at = (33, 19)
    sack_at = (22, 18)
    sacks = {(sack_at[0] + a, sack_at[1] + b) for a in range(4) for b in range(2)}
    props = {(20, 18), (21, 18), (20, 19), (21, 19), (26, 19), (27, 19), (26, 20), (27, 20), (19, 20)}
    keep = set(piers) | knoll | sacks | props
    paint = {c: lib2.DBG for c in pads} | {c: lib2.TAN for c in STEPS} | {(x, z): lib2.TAN for x in (28, 29) for z in (19, 20)}
    info = {'rise': outcrop(m, 0, 2, 0, H, rng, face=(0, 1), strata=(lib2.GREEN,), keep=keep, paint=paint,
                            moss=False, plain=set(STEPS), beside={c: 2 for c in band - set(CUT_LEDGE)})}
    # the cut face: rock in beds, the turf's plate over its top and lipped down its edge (the turf rolling over)
    x0, x1, z0, z1 = CUT
    hs = {(x - x0, z - z0): (6 if z < z1 or (x * 7) % 5 else 5) for (x, z) in band if (x, z) not in CUT_LEDGE}
    hs |= {(x - x0, z - z0): h for (x, z), h in CUT_LEDGE.items()}
    fx, fz, fn = FENCE
    rail = {(fx - x0 + i, fz - z0) for i in range(4 * fn)}
    kw = dict(turf_back=-1, facets=False, beds=CUT_BEDS, beside={c: 6 for c in plateau} | {c: 3 for c in bank},
              keep=rail)
    info['cut'] = strata(m, x0, 2, z0, hs, random.Random(rock_seed(hs, seed, **kw)), **kw)
    lib2.fence(m, fx, 2 + hs[(fx - x0, fz - z0)], fz, fn, colour=TIMBER)
    # the knoll on the plateau under the stair's foot: rock, no turf, its top studded where the stair stands
    kx = min(c[0] for c in knoll)
    kz = min(c[1] for c in knoll)
    hk = {(x - kx, z - kz): h for (x, z), h in KNOLL.items()}
    foot = {(x - kx, z - kz) for x in (27, 28) for z in range(14, 18)}
    kw2 = dict(turf_back=99, facets=False, keep=foot, face=(0, 1), beds=CUT_BEDS[1:])
    info['knoll'] = strata(m, kx, 8, kz, hk, random.Random(rock_seed(hk, seed + 1, **kw2)), **kw2)
    # the path on the ground up to the steps
    big_tiles(m, PATH, 2, lib2.TAN, note='path')
    # the ground beyond the rise: turf, stones half sunk in it at the cut face's foot
    ground = base - set(H) - band - PATH
    sunk = stones(m, STONES, 2, rng)
    reserved = {miller_at, (miller_at[0], miller_at[1] + 1)} | yard(m, 8, rng)
    big_tiles(m, ground - sunk - reserved, 2, lib2.GREEN, note='turf')
    yg = 2 + 6
    info['trestle'] = tr = trestle(m, xc, zc, yg, yg + 9 + 12 + 4, rng)
    yf = tr['top'] + 2
    landing = {(BX0 + BL + a, zc - 2 + b) for a in (0, 1) for b in range(7)}
    info['buck'] = buck(m, BX0, BZ0, BL, BDK, yf, 8, rng, spin=spin, measure=measure, landing=landing,
                        roof_seed=roof_seed)
    info['yf'] = yf
    stair(m, BX0 + BL + 2, yf - 19, zc - 2, yf)
    info['tailpole'] = tailpole(m, BX0 + BL + 1, yf, zc + 3, 16, TAIL_DEG, rng)
    lib2.minifig(m, miller_at[0], 2 + 3 * H[miller_at] if miller_at in H else 2, miller_at[1], 3,
                 torso=lib2.WHITE, legs=lib2.DARK_TAN, hair=lib2.REDDISH_BROWN, note='miller')
    lib2.sacks(m, sack_at[0], 2 + 3 * H.get(sack_at, 0) if sack_at in H else 2, sack_at[1], rng)
    return m, info


TAIL_DEG = 47.0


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


def wind_lines(m: Model, top: int, degrees: float = 90.0, seconds: float = 4.0) -> list[str]:
    """The second motion: "Turn into the wind", the whole buck a quarter turn on its post's turntable (the miller
    does it with the tail pole), eased at both ends; played again backwards it turns back."""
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
    what = argv[2] if len(argv) > 2 else 'module'
    out.mkdir(parents=True, exist_ok=True)
    if what == 'build':
        import signalbox
        import vocab
        tag = argv[3] if len(argv) > 3 else 'v1'
        for spin in (35.0, 0.0):        # 35, not 30: at 30 a whip's tip stood level with the roof's verge, a line held both sides that nothing crossed
            m, info = build(spin=spin, measure=spin == 35.0)
            f = write(m, out / f'mill_{tag}_{int(spin)}.ldr', 'Post mill on a rise', hub=info['buck']['shaft']['hub'])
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
        return 0
    if what == 'module':
        for spin in (45.0, 0.0):
            m, info = module(spin=spin, measure=spin == 45.0)
            f = write(m, out / f'mill_module_{int(spin)}.ldr', f'Post mill close-up {spin:g}',
                      hub=info['buck']['shaft']['hub'], top=info['trestle']['turntable_top'])
            print(f, m.count(), 'parts')
            probs = [p for p in m.problems]
            print('problems', len(probs))
            for p in probs[:30]:
                print('  ', p)
            import signalbox
            print('seams', signalbox.seams(m))
            print('sweep', sweep(m, info['buck']['shaft'])[:6])
            g = info['buck'].get('roof', {}).get('gaps')
            if g:
                print('gaps closed', g.get('closed'), {k: g[k] for k in ('gable_lo', 'gable_hi', 'ridge',
                                                                           'apex_step', 'square')})
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
