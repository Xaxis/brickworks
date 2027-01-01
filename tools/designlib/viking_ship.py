"""viking_ship: BrickManBill's longship under full sail on a calm sea (viking2), built from longship's techniques.

"Running home on the wind": a longship under sail and oars, fourteen rowers on their sea chests, the lookout calling
at the prow, the steersman at the steering oar, the dragon at the bow, the sail bellied and braced, on a thin sea
with a bow wave and a wake. Every part sits on studs; the audit (src/dev/roof_audit.gd) holds the whole.

- **The two ends.** Each end is longship's (`longship.hull_end`) with six studs of midbody, its midbody's aft end at
  x 0; the stern is the same end turned 180 degrees about the upright (a turn, never a mirror: the wedge plates are
  left- and right-handed). Where they meet the strakes scarf as at every other joint (`hull_end`'s cut): the even
  strakes of the bow reach a stud back over the stern's, the odd ones of the stern over the bow's, so no seam runs
  two strakes deep; the sheer strake, under the shield rack, butts. Strake 3 is dark brown (`rubbing_strake`).
- **The keel** runs whole from stem to stem, its joints off the meeting; a keelson over it each end, a 1 x 10 plate
  across under each end's first footing bricks.
- **The stems** (viking3: `drakkar`). The strakes' last wedges run on up the stem as a sheer face
  (`longship.hull_end(sheer_face=True)`) and a skin of plates and tiles on the stem's side studs covers the courses
  ahead of them; the cutwater's heads stay bare (`longship.stem(caps=False)`). The bow's stem rises into the
  dragon's neck and head (`drakkar.dragon`), the stern's into a post that rolls inward into a scroll
  (`drakkar.tail`), both sculpted from curved slopes, never boarded.
- **Deck, rig, crew and gear** (each in its section below): loose boards over beams on a sleeper; the mast, the
  turntable at its head with the yard (bars in clips) and sail on it, braced 18 degrees, shrouds to the hounds and a
  backstay from the mast head to the sternpost; the oars out, each with its loom and its rower (viking5); the
  lookout and the helmsman standing; the cargo and the belaying points among them; the steering oar on its own
  turntable on the starboard quarter.
- **The sea** (viking5s): a base of rounded corners and a black frame, swells in curving bands, white water along
  the hull, the bow wave's arms and the wake; ahead of the bow the headland the ship is running home to (`fjord`).
- **Two motions** (`motion_lines`, written as mill.py writes them): Steer and Brace the yard. Strike the sail is not
  built: the yard and sail would have to slide down the mast on a bar or an axle under the Brace turntable, and the
  lowered sail would sweep through the crew and the shrouds.
"""
from __future__ import annotations

import copy
from collections import defaultdict
import math
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402
import longship as ls  # noqa: E402
import drakkar  # noqa: E402
import drakkar_head  # noqa: E402
import fjord  # noqa: E402

HULL = ls.HULL
# the sculpted dragon's frame on an end's own: its root studs (its x 0 and 1) are the stem top's last two, the root
# board's (studs from the end's own midbody), its y 0 the stem's top
DRAGON_AT = ((ls.BOARD_ROOT[0] - 1) * STUD, ls.MIDDLE)
MID_HALF = 6                 # studs of midbody each end brings: 12 in all (STAGE2)
# where the ends meet: (strakes reaching a stud back over the cut, strakes whose first stud is left for the other's)
CUT_BOW = ({2, 4}, {1, 3})
CUT_STERN = ({1, 3}, {2, 4})


def place(dst: Model, src: Model, deg: float = 0.0, dx: float = 0.0, dy: float = 0.0, dz: float = 0.0) -> None:
    """Every part of src into dst, turned deg about the upright through the origin, then moved (LDU)."""
    R = lib2.yaw(deg)
    for p in src.parts:
        o = lib2.apply(R, p['origin'])
        dst.add_at(p['part'], p['colour'], (o[0] + dx, o[1] + dy, o[2] + dz), lib2.mul(R, p['M']), p['note'],
                   check=False)


def _end(rng: random.Random, stern: bool, rack: set | None) -> tuple:
    """One end's strakes and what holds them as longship builds them (the bow toward +x)."""
    m = Model('stern end' if stern else 'bow end')
    saved = ls.MID, ls.RIB_PLATES, ls.LINK_YS
    # (no rib plates on the turned panels nor links at the floor's two courses: the sole runs out to the strakes'
    # backs, vikingfloor)
    ls.MID, ls.RIB_PLATES = MID_HALF, 'straight'
    ls.LINK_YS = tuple(y for y in ls.LINK_YS if y not in (ls.FOOT_Y + 3, ls.FOOT_Y + 4))
    try:
        # the sheer strake scarfs over the joints too, lapped (vikingnotch); the stern end is built bow-first, then
        # turned about, so its tholes reach aft as it is built (`clear_shields`: the bars reach fore). The rail starts
        # half a stud on, clear of the last turn's lap (from drakkar's first stud its first tile turned down 1.8 LDU
        # into it)
        info = ls.hull_end(m, 0.0, rng, rack=rack, cut=CUT_STERN if stern else CUT_BOW,
                           rail=(drakkar.RAIL[0] + 0.5, drakkar.RAIL[1]), rack_scarf=True, fore_tholes=not stern)
    finally:
        ls.MID, ls.RIB_PLATES, ls.LINK_YS = saved
    return m, info


def wall_frames(joints: bool = False) -> list:
    """The strakes' backs as `hull` sets them: every panel's [(Frame, length studs, degrees)], both sides of both
    ends, the stern's turned about the upright; with joints, each joint's ribs' feet [((x, z), (x, z))] (`link`'s
    ends, `hull_end`) instead."""
    segs = [(0, MID_HALF)] + ls.TURNS + [(ls.BOW_DEG, ls.BOW_LEN)]
    out = []
    for stern in (False, True):
        def t(v):
            return (-v[0], v[1], -v[2]) if stern else v
        for side in (1, -1):
            frames = ls.side_frames(side, 0.0, ls.Z_INNER, segs)
            if joints:
                for (fa, la, _), (fb, _, _) in zip(frames, frames[1:]):
                    a, b = ls.foot_at(fa, la - 1), ls.foot_at(fb, 1)
                    out.append(((t((a[0], 0, a[1]))[0], t((a[0], 0, a[1]))[2]),
                                (t((b[0], 0, b[1]))[0], t((b[0], 0, b[1]))[2])))
                continue
            for fr, length, deg in frames:
                out.append((ls.Frame(t(fr.o), t(fr.e_u), t(fr.e_n)), length, deg))
    return out


def keel(m: Model, end: int, rng: random.Random, colour=HULL) -> dict:
    """The keel whole from stem to stem (studs -end .. end, y 0, two studs wide on the centre line), its joints off
    the meeting and off where the keelsons and the stems' jumpers start; each end as longship's `keel` lays it: a
    1 x 10 base across under the first footing bricks (studs 0 and -1), a keelson to two studs short of the end,
    two 1 x 2 jumpers under the stem. Returns {'joints': studs, ship's x}."""
    sizes = [n for n, p in ls.PLATE2_ALONG.items() if lib2.made_in(p, colour)]
    avoid = {2, end - 1, end, end + 1, 2 * end - 2}       # from -end: the meeting, the keelsons' and jumpers' starts
    joints, x = set(), -end
    for p in lib2.split(2 * end, sizes, rng, avoid=avoid):
        m.add(ls.PLATE2_ALONG[p], colour, x, 0, -1, 0, note='keel')
        x += p
        joints.add(x)
    joints.discard(end)
    for x0 in (-1, 0):
        m.add('4477', colour, x0, 1, -5, 1, note='base')
        for z in (-5, 1):
            m.add('3710', colour, x0, 0, z, 1, note='base')
    for sgn in (1, -1):
        # each keelson from the base to two studs short of the end, its joints off the keel's
        mine = {sgn * j - 1 for j in joints if 1 < sgn * j < end - 2}
        x = 1
        for p in lib2.split(end - 3, sizes, rng, avoid=mine):
            m.add(ls.PLATE2_ALONG[p], colour, x if sgn > 0 else -x - p, 1, -1, 0, note='keelson')
            x += p
        for x in (end - 2, end - 1):
            m.add('3794b', colour, x if sgn > 0 else -x - 1, 1, -1, 1, note='stem jumper')
    return {'joints': joints}


def hull(seed: int = 7, rack: set | None = None, heads: bool = True) -> tuple:
    """The hull: both ends, the keel, the stems, and with heads the dragon and the tail. Returns (model, info)."""
    rng = random.Random(seed)
    m = Model('longship hull')
    ends = {k: _end(rng, k == 'stern', rack) for k in ('bow', 'stern')}
    end = ls.keel_end(ends['bow'][1]['stem_x'])
    info = {'keel_end': end, 'keel': keel(m, end, rng), 'ends': {}, 'problems': []}
    for k, (part, pi) in ends.items():
        stern = k == 'stern'
        avoid = frozenset(-j if stern else j for j in info['keel']['joints'])
        pi['stem'] = ls.stem(part, end, rng, avoid=avoid, side_studs=drakkar.SKIN_STUDS, caps=False)
        pi['skin'] = drakkar.stem_skin(part)
        if heads:
            if not stern:
                pi['stem_head'] = drakkar_head.stem_head(part, DRAGON_AT)
            d, pi['board'] = (drakkar.tail if stern else drakkar.dragon)(seed)
            place(part, d, 0.0, *DRAGON_AT)
            pi['problems'] += pi['board']['problems']
        place(m, part, 180.0 if stern else 0.0)
        info['ends'][k] = pi
        info['problems'] += [f'{k}: {p}' for p in pi['problems'] + part.problems]
    info['problems'] += m.problems
    return m, info


# -- what stands where: cells clear of the hull ------------------------------------------------------------------
def _obb_hit(p: dict, pts: list, margin: float = 0.5) -> bool:
    """Whether any of pts (LDU) lies inside part p's body, margin in from its faces (its own frame: a turned part's
    box is far bigger than it)."""
    x0, y0, z0, x1, y1, z1 = lib2.body(p['part'])
    M, o = p['M'], p['origin']
    for q in pts:
        d = (q[0] - o[0], q[1] - o[1], q[2] - o[2])
        lx = M[0][0] * d[0] + M[1][0] * d[1] + M[2][0] * d[2]
        ly = M[0][1] * d[0] + M[1][1] * d[1] + M[2][1] * d[2]
        lz = M[0][2] * d[0] + M[1][2] * d[1] + M[2][2] * d[2]
        if x0 + margin < lx < x1 - margin and y0 + margin < ly < y1 - margin and z0 + margin < lz < z1 - margin:
            return True
    return False


def _obb_in_box(p: dict, lo: tuple, hi: tuple, margin: float = 0.5) -> bool:
    """Whether part p's body, margin in from its faces, and the box lo..hi overlap (separating axes: the box's,
    the part's and their crossings). A turned part's corner can reach a stud into a cell between the points
    free_cells tries (Tested: the bow's turned strake faces 1.1 LDU into the sea, joint links 1.3 into the deck)."""
    x0, y0, z0, x1, y1, z1 = lib2.body(p['part'])
    M, o = p['M'], p['origin']
    cl = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    e = [max((x1 - x0) / 2 - margin, 0.0), max((y1 - y0) / 2 - margin, 0.0), max((z1 - z0) / 2 - margin, 0.0)]
    u = [(M[0][c], M[1][c], M[2][c]) for c in range(3)]
    c = tuple(o[r] + sum(M[r][k] * cl[k] for k in range(3)) for r in range(3))
    b = tuple((lo[r] + hi[r]) / 2 for r in range(3))
    h = tuple((hi[r] - lo[r]) / 2 for r in range(3))
    d = tuple(c[r] - b[r] for r in range(3))
    world = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))
    axes = list(world) + u + [(a[1] * w[2] - a[2] * w[1], a[2] * w[0] - a[0] * w[2], a[0] * w[1] - a[1] * w[0])
                              for a in u for w in world]
    for L in axes:
        if sum(v * v for v in L) < 1e-9:
            continue
        r = sum(e[i] * abs(sum(u[i][k] * L[k] for k in range(3))) for i in range(3)) + \
            sum(h[k] * abs(L[k]) for k in range(3))
        if abs(sum(d[k] * L[k] for k in range(3))) > r:
            return False
    return True


def _square(p: dict) -> bool:
    return all(abs(v) in (0, 1) for row in p['M'] for v in row)


def free_cells(m: Model, cells, y0: float, y1: float) -> set:
    """The cells (x, z studs) whose box from y0 to y1 (LDU) nothing of m stands in."""
    index = {}
    for p in m.parts:
        if p['hi'][1] <= y0 + 0.5 or p['lo'][1] >= y1 - 0.5:
            continue
        for x in range(math.floor(p['lo'][0] / STUD), math.floor((p['hi'][0] - 0.01) / STUD) + 1):
            index.setdefault(x, []).append(p)
    fr = (0.04, 0.27, 0.5, 0.73, 0.96)
    out = set()
    for (x, z) in cells:
        lo, hi = (x * STUD, y0, z * STUD), (x * STUD + STUD, y1, z * STUD + STUD)
        near = [p for p in index.get(x, ()) if all(min(hi[i], p['hi'][i]) - max(lo[i], p['lo'][i]) > 0.5
                                                    for i in range(3))]
        pts = [(lo[0] + a * STUD, y0 + b * (y1 - y0), lo[2] + c * STUD) for a in fr for b in fr for c in fr]
        if not any(_obb_hit(p, pts) if _square(p) else _obb_in_box(p, lo, hi) for p in near):
            out.add((x, z))
    return out


# -- seating a piece on its own studs' grid ------------------------------------------------------------------------
# Model.add lays a part's lattice body with its low corner on a cell, right for a body square about its studs; a
# body with a half stud more on one side (a cup's handle, a hinged box's lip) lands half a stud off the studs, and
# 4 LDU into them (the audit: a cup, a box, a splat tile). seat puts the origin where the part's own studs' grid
# says: on a line between studs or on a stud's middle, from its catalogue bounds (the nearer edge an even number of
# half studs from the origin: a line). A 2 x 2 round splat's lobes reach a half stud past its four studs both ways.
SPLAT = {'80677'}


def _grid(part: str) -> tuple:
    """The part's origin against the lattice along its own x and z: 0 on a line between studs, 10 on a stud."""
    if part in SPLAT:
        return 0, 0
    c = lib2.catalogue()[part]
    return tuple(0 if lib2._r(min(-c['bounds_min'][i], c['bounds_max'][i]), 10) % 20 == 0 else 10 for i in (0, 2))


def seat(part: str, rot: int, cx: int, cz: int) -> tuple:
    """part laid at rot from cell (cx, cz): its body's low corner there, moved on (+x, +z) to the nearest place its
    studs' grid allows. Returns (origin x, origin z, the cells its catalogue bounds reach over: a clip's, a handle's
    reach and all)."""
    M = lib2.rot_y(rot)
    lo, _ = lib2.box_of(part, M, (0, 0, 0))
    gx, gz = _grid(part)[::-1] if rot % 2 else _grid(part)
    ox, oz = cx * STUD - lo[0], cz * STUD - lo[2]
    ox, oz = ox + (gx - ox) % STUD, oz + (gz - oz) % STUD
    c = lib2.catalogue()[part]
    pts = [lib2.apply(M, (a, 0, b)) for a in (c['bounds_min'][0], c['bounds_max'][0])
           for b in (c['bounds_min'][2], c['bounds_max'][2])]
    x0, x1 = min(p[0] for p in pts) + ox, max(p[0] for p in pts) + ox
    z0, z1 = min(p[2] for p in pts) + oz, max(p[2] for p in pts) + oz
    return ox, oz, {(x, z) for x in range(math.floor((x0 + 1) / STUD), math.floor((x1 - 1) / STUD) + 1)
                    for z in range(math.floor((z0 + 1) / STUD), math.floor((z1 - 1) / STUD) + 1)}


def lay(m: Model, part: str, colour: int, ox: float, y: float, oz: float, rot: int, note: str) -> int:
    """part at origin (ox, oz) LDU from seat, its body's foot on the top at y plates."""
    return m.add_at(part, colour, (ox, y * PLATE - lib2.body(part)[1], oz), lib2.rot_y(rot), note)


LDRAW = HERE.parent.parent / 'vendor' / 'ldraw'
_STUDS: dict = {}


def _stud_points(name: str, depth: int = 0) -> list:
    """The top studs (stud.dat, stud2.dat, and through the stud groups stug-* and subparts) of an LDraw file, in its
    own frame."""
    name = name.replace('\\', '/').lower()
    if name in ('stud.dat', 'stud2.dat', 'stud2a.dat'):
        return [(0.0, 0.0, 0.0)]
    if depth and not (name.startswith('s/') or name.startswith('stug-') or name.startswith('stug2-')):
        return []
    f = next((d / name for d in (LDRAW / 'parts', LDRAW / 'p') if (d / name).exists()), None)
    if f is None or depth > 8:
        return []
    out = []
    for line in f.read_text(errors='replace').splitlines():
        t = line.split()
        if t and t[0] == '1' and len(t) >= 15:
            x, y, z, a, b, c, d, e, g, h, i, j = (float(v) for v in t[2:14])
            for px, py, pz in _stud_points(' '.join(t[14:]), depth + 1):
                out.append((x + a * px + b * py + c * pz, y + d * px + e * py + g * pz, z + h * px + i * py + j * pz))
    return out


def stud_cells(part: str, rot: int, ox: float, oz: float) -> set:
    """The cells of part's top studs laid at rot from origin (ox, oz) (seat's)."""
    if part not in _STUDS:
        _STUDS[part] = [(x, -z) for x, _, z in _stud_points(part + '.dat')]       # lib2's frame
    M = lib2.rot_y(rot)
    out = set()
    for sx, sz in _STUDS[part]:
        wx, _, wz = lib2.apply(M, (sx, 0.0, sz))
        out.add((math.floor((ox + wx) / STUD), math.floor((oz + wz) / STUD)))
    return out


# -- the deck ----------------------------------------------------------------------------------------------------
# The floor over the keelson (vikingdeck: `longship.ship_floor`, with the sea chests, the half-decks and the cargo):
# plates across on a sleeper of 2-wide bricks along the keelson (y 2 to 5), the plates' top a plate over the footing
# bricks' (DECK_Y), boards and frames of tiles over them, every stud covered.
DECK_Y = 5


def deck_cells(m: Model, end: int) -> set:
    """The cells a deck beam lies over: clear of the hull from the sleeper's foot to the beams' top (`free_cells`),
    reached from the centre line."""
    reach = end - 3
    near = {(x, z) for x in range(-reach, reach) for z in range(-7, 7)}
    free = free_cells(m, near, 2 * PLATE + 0.5, (DECK_Y + 1) * PLATE)          # the beams: under what stands on them
    cells, todo = set(), [(x, z) for x in range(-reach, reach) for z in (-1, 0) if (x, z) in free]
    while todo:
        c = todo.pop()
        if c in cells or c not in free:
            continue
        cells.add(c)
        todo += [(c[0] + a, c[1] + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    out = set()                                     # each row's run through the centre line: a beam lies under it
    for x in {c[0] for c in cells}:
        lo = hi = 0
        while (x, lo - 1) in cells:
            lo -= 1
        while (x, hi) in cells:
            hi += 1
        out |= {(x, z) for z in range(lo, hi)}
    return out


# -- the rig on the deck -------------------------------------------------------------------------------------------
# longship's rig stood on the deck (its fish, mast, mast head and turntable as `longship.rig` builds them, a plate
# course RIG_DY higher), with the yard moved forward (the lead's look at the sail, v6: the arms' tiles and round-plate
# stacks over the yard read as a comb). The sail's fourteen columns hang where longship hangs them (`DEPTHS`, `YAWS`:
# the belly and the seams searched there), but the yard now lies over the deepest columns, on a sling (a 2 x 6 along
# the ship on all four of the turntable's studs, the yard on its forward pair), and every column's hanger reaches
# back under the yard: a 1 x 1 plate under it (or a jumper, for a half-stud depth), an arm plate under that back to
# the hang point, and the column's side-stud brick on the arm's last stud. So the arms lie aft of the yard and under
# it, and from the Hero (forward and above) the yard reads as one spar with the cloth hanging from it.
# The shrouds run from the hounds' side studs (a mast course under the turntable, looking aft, 10 out) to posts on
# the stern end's first footing bricks (x -1, 90 out), each a log cleat on the way up and a side-stud brick on top.
# The masthead over the yard carries the vane: a pennant on an antenna, streaming forward with the wind astern.
RIG_DY = DECK_Y + 1 - 2              # plates the rig rises from its module (fish on y 2) to the deck's studs
SHROUD_POST = (-1, 90.0)             # the posts' x (studs) and z (LDU out)
# the shrouds are 21L strings (end studs 400 apart) from the hounds, a mast course with side studs: 80 across and 392
# down, 400.08 apart. A 31L from the mast head, 80 across and 592 down, sat 1.3 LDU off each stud (the audit's off
# stud); no spacing on the plate lattice puts a 31L's ends within the 80 the posts' studs allow
HOUNDS = 19                          # the mast course (from the foot) with the shrouds' side studs
SHROUD_DROP = 392                    # LDU from the hounds' side studs down to the posts'
YARD_X = 80                          # LDU, the yard's middle in the yard group's frame: over the deepest columns
# the yard braced 18 degrees (longship's 6 showed the broadside the sail's edge, "a dead vertical slab": viking2's
# critics); a quarter of the way round, the side view shows the cloth's face and its belly
SHIP_BRACE = 18.0
VANE = lib2.DARK_RED                 # the pennant, the sail's red
# the round yard: 4L bars along the yard, each held by the clips (on top, 6 over the tile's top) of 1 x 1 tiles on the
# hangers (one a column, every 2 studs) and on the sling; the bars' joints fall 10 from the clips on each side
YARD_CLIP = '44861'                  # a 1 x 2 plate, a clip on top of its +x end (2555's clip tile: no grip)
YARD_BAR = '30374'
YARD_AXIS = 2 * PLATE + 6.0                                    # the bars' axis over the yard group's origin (LDU)
# each bar's aft end along the yard (LDU), 80 long: the yard reaches 34 past the cloth at each end (-296..276; it
# ran 20 past one end and 54 past the other: "a bar pokes out of one end only", viking3's critics)
YARD_BARS = tuple(-10 + 80 * k for k in range(-4, 4))
# bars end to end hold nothing to each other, so a run of tiles on the clip plates' inboard studs (aft of the bar,
# 2 under its top) ties the columns, each tile joint between two clips that no bar joint falls between: every tile
# run shares a bar with the next. (start along the yard in LDU, studs long)
YARD_TILES = ((-290, 8), (-130, 4), (-50, 3), (10, 6), (130, 4), (210, 3))
SLING_CLIPS = (-1.5, -0.5)                                     # the sling's two clips (z, studs)
TILE_ALONG = {3: '63864', 4: '2431', 6: '6636', 8: '4162'}
ALONG_Z = ((1, 0, 0), (0, 0, 1), (0, -1, 0))                   # a bar's own -y (its length) laid along +z
# The sail's back (the stern three-quarter view sees it): the backing plates' undersides showed their tubes in rows
# of rings (b22's 04-stern, the lead: "studs and Technic holes"). Now the cloth is two layers of tiles, smooth both
# faces and as thick as before: the face tiles, and under them inverted tiles (their hollow studs in the face tiles'
# undersides) in place of the backing plates. Each column's head (rows 0 and 1, both studs of width) is two
# 1 x 1 x 1 2/3 bricks with two side studs each in the face tiles, the column's hangers (one hung by its top stud
# from the arm, as the 1 x 1 was; a brick's side is smooth too); under them the inverted tiles to the foot, 2 x 4
# where made in the stripe's colour, else 2 x 2.
BACK_HANGER = '32952'
BACK_TILES = ((4, '3395'), (2, '11203'))                       # (rows, part): inverted tiles, longest first
# the face's tiles, head to foot, studs each: the first whose joints miss the back's (column i tries i % 2 first),
# so the two layers hold each other; 2 x 2 inverted tiles joint at every even row, so that face joints at odd rows
# only (3, 9, 15, 21), the other at 4, 8, 12, 16, 20: neighbours' joints never level (as the plates' were not)
CLOTH_FACE = ((3, 6, 6, 6, 3), (4, 4, 4, 4, 4, 4))
FACE_TILE = {2: '3068b', 3: '26603', 4: '87079', 6: '69729'}
BACK_HEAD = 2                                                  # rows the hangers cover
CLOTH_ROWS = 24                                                # a column's rows (studs), head to foot
HEAD_SQUARE = 0.3            # LDU: a hanger's top stud this near a lattice stud goes into the head plate over it
HEAD_REACH = 1.5             # LDU a 1 x 1 head plate may reach into the round tile beside it (the audit allows 2)
YARD_CAPPED = ('yard sling', 'sail arm', 'sail hanger')          # their open studs tiled


def yard_group(stripes: tuple, colour=HULL) -> tuple:
    """The sling, the yard, the masthead, the hangers and the cloth in the yard group's frame (longship's
    `_yard_group`: origin at the turntable's top, x forward, z along the yard). Returns (model, columns)."""
    g = Model('yard')
    g.add('3795', colour, -1.5, 0, -1.5, 0, note='yard sling')
    # the yard: a round spar of bars end to end, each in the clips of the tiles on the hangers and the sling's
    # forward pair of studs (viking2's two plate courses read as "a plank": its critics)
    for z in SLING_CLIPS:
        g.add(YARD_CLIP, colour, YARD_X / STUD - 1.5, 1, z, 0, note='yard clip')
    for z in YARD_BARS:
        g.add_at(YARD_BAR, colour, (float(YARD_X), YARD_AXIS, float(z)), ALONG_Z, note='yard', check=False)
    for z, n in YARD_TILES:
        g.add(TILE_ALONG[n], colour, YARD_X / STUD - 1.5, 2, z / STUD, 1, note='yard batten', check=False)
    for k in (0, 3):
        g.add('3062b', colour, -0.5, 1 + k, -0.5, 0, note='masthead')
    g.add('87087', colour, -0.5, 7, -0.5, 1, note='masthead forestay')
    a = g.add('3957a', colour, -0.5, 10, -0.5, 0, note='vane staff')
    top = g.parts[a]['origin'][1] + lib2.catalogue()['3957a']['bounds_max'][1] - 12
    g.add_at('2335', VANE, (0.0, top, 0.0), lib2.rot_y(3), note='vane')       # its clips on the staff, flying +x
    half = len(ls.DEPTHS) // 2
    cols = []
    P = ((0, 1, 0), (1, 0, 0), (0, 0, -1))
    for i, d in enumerate(ls.DEPTHS):
        hx, hz, mid = float(d), STUD * (2 * i - 14 + (i >= half)), (10.0 if i < half else -10.0)
        cols.append(((hx, hz), float(ls.YAWS[i])))
        z = hz / STUD - 0.5
        # each column's other stud of width closed under the yard (plates under the clip line's, held by the batten):
        # no daylight between hangers ("a crenellated row of brown plate stacks", viking3's critics, both). All in
        # the yard's colour: in the cloth's they read as "a ragged checker of misaligned blocks" (round 2, both;
        # the straight line under the yard does not follow the cloth's belly)
        if (YARD_X - d) % STUD:
            g.add('3794b', colour, YARD_X / STUD - 1, 0, z, 0, note='sail hanger')    # its stud under the yard
            start = YARD_X - STUD / 2
        else:
            g.add('3024', colour, YARD_X / STUD - 0.5, 0, z, 0, note='sail hanger')
            start = YARD_X
        n = int((start - d) // STUD) + 1
        g.add(ls.PLATE_ALONG[n], colour, (d - STUD / 2) / STUD, -1, z, 0, note='sail arm')
        g.add(YARD_CLIP, colour, YARD_X / STUD - 1.5, 1, z, 0, note='yard clip')
        zf = z + (1 if i < half else -1)                 # the cloth's other stud of width (mid's side)
        if zf not in SLING_CLIPS:                        # under the sling its clips and plate are there
            g.add('3024', colour, YARD_X / STUD - 1.5, 1, zf, 0, note='yard clip line')
            g.add('3070b', colour, YARD_X / STUD - 0.5, 1, zf, 0, note='yard clip line', check=False)
            g.add('3023b', colour, YARD_X / STUD - 1.5, 0, zf, 0, note='sail head')
        Y = lib2.yaw(ls.YAWS[i])
        top = -PLATE

        def put(part, x, y, z, M, note, c=stripes[i % 2]):
            o = lib2.apply(Y, (x, y, z))
            g.add_at(part, c, (hx + o[0], o[1], hz + o[2]), lib2.mul(Y, M), note, check=False)

        # under the head plates, the other stud of width's hanger: its top stud in the 1 x 2 when the column hangs
        # square (no yaw); turned with a yawed column it would run into it, so there a round tile caps the stud and
        # 1 x 1 plates close what the tile leaves (each within the audit's 2 LDU of it)
        o = lib2.apply(Y, (0.0, 0.0, 2 * mid))
        sx, sz = hx + o[0], hz + o[2]
        if max(abs(v / STUD - 0.5 - round(v / STUD - 0.5)) for v in (sx, sz)) * STUD < HEAD_SQUARE:
            g.add('3023b', colour, YARD_X / STUD - 1.5, -1, zf, 0, note='sail head')
        else:
            put('98138', 0.0, top + PLATE, 2 * mid, lib2.rot_y(0), 'sail head', c=colour)
            for x0 in (YARD_X / STUD - 1.5, YARD_X / STUD - 0.5):
                dx = max(x0 * STUD - sx, 0.0, sx - (x0 + 1) * STUD)
                dz = max(zf * STUD - sz, 0.0, sz - (zf + 1) * STUD)
                if math.hypot(dx, dz) >= STUD / 2 - HEAD_REACH:
                    g.add('3024', colour, x0, -1, zf, 0, note='sail head')

        for hz2 in (0.0, 2 * mid):                       # both studs of width: the hanger's and the other
            put(BACK_HANGER, 0.0, top, hz2, lib2.rot_y(1), 'sail hanger')
        # the back: inverted tiles from under the hangers to the foot, their hollow studs in the face tiles'
        # undersides (x 10), their own faces aft (x 2); the face: tiles whose joints fall between the back's, so
        # every joint of either is crossed by the other
        row, back = BACK_HEAD, {BACK_HEAD}
        while row < CLOTH_ROWS:
            n, part = next((n, p) for n, p in BACK_TILES if row + n <= CLOTH_ROWS and lib2.made_in(p, stripes[i % 2]))
            put(part, 10.0, top - STUD * row - 10 * n, mid, P, 'sail back')
            row += n
            back.add(row)
        face = next(f for f in CLOTH_FACE[i % 2:] + CLOTH_FACE[:i % 2]
                    if not back & {sum(f[:k]) for k in range(1, len(f))})
        y = top
        for n in face:
            put(FACE_TILE[n], 18.0, y - 10 * n, mid, P, 'sail')
            y -= STUD * n
    # the yard's top seen from astern: the sling's, the arms' and the jumpers' studs that nothing stands on, each a
    # 1 x 1 tile (the lead, vikingrest: "a row of brown studs")
    for p in [p for p in g.parts if p['note'] in YARD_CAPPED and lib2.catalogue()[p['part']]['name'].startswith('Plate')
              and all(abs(v) in (0, 1) for row in p['M'] for v in row) and p['M'][1][1] == 1]:
        if p['part'] == '3794b':
            studs = [((p['lo'][0] + p['hi'][0]) / 2, (p['lo'][2] + p['hi'][2]) / 2)]
        else:
            studs = [(p['lo'][0] + 10 + STUD * i, p['lo'][2] + 10 + STUD * k)
                     for i in range(round((p['hi'][0] - p['lo'][0]) / STUD))
                     for k in range(round((p['hi'][2] - p['lo'][2]) / STUD))]
        y = p['hi'][1]
        for sx, sz in studs:
            if not any(q['lo'][0] < sx < q['hi'][0] and q['lo'][2] < sz < q['hi'][2] and y - 0.5 <= q['lo'][1] < y + 4.5
                       for q in g.parts):
                g.add('3070b', colour, (sx - 10) / STUD, y / PLATE, (sz - 10) / STUD, 0, note='yard cap')
    return g, cols


def ship_rig(m: Model, stripes: tuple) -> dict:
    g = Model('rig')
    info = ls.rig(g, stripes)
    keep = {'fish', 'mast'}
    n0 = m.count()
    courses = sorted(p['lo'][1] for p in g.parts if p['note'] == 'mast')
    hounds = courses[HOUNDS] + RIG_DY * PLATE                       # the hounds' foot (LDU)
    for p in g.parts:
        if p['note'] not in keep or (p['note'] == 'mast' and p['lo'][1] == courses[HOUNDS]):
            continue
        o = p['origin']
        m.add_at(p['part'], p['colour'], (o[0], o[1] + RIG_DY * PLATE, o[2]), p['M'], p['note'], check=False)
    # the hounds: a course of two 1 x 2 bricks in the round mast, the aft one with its two side studs looking aft
    m.add('11211', HULL, -1, hounds / PLATE, -1, 3, note='mast hounds')
    m.add('3004', HULL, 0, hounds / PLATE, -1, 1, note='mast hounds')
    stud_y = hounds + SIDE_STUD
    # the mast head under the turntable: two 1 x 2 bricks along the ship, the starboard one's side studs looking
    # out, the backstay's (longship's looked aft, for its shrouds)
    head = min(p['lo'][1] for p in g.parts if p['note'] == 'mast head') + RIG_DY * PLATE
    m.add('11211', HULL, -1, head / PLATE, 0, 0, note='mast head')
    m.add('3004', HULL, -1, head / PLATE, -1, 0, note='mast head')
    info['backstay_off'] = backstay(m, head + SIDE_STUD)
    top = max(p['hi'][1] for p in g.parts if p['note'] == 'mast') + RIG_DY * PLATE
    # the turntable on the mast head, turned SHIP_BRACE with the yard, and the yard group on it
    y = round((top + 3 * PLATE) / PLATE)
    R = lib2.yaw(SHIP_BRACE)
    b = m.add(ls.PIVOT[0][0], ls.PIVOT[0][1], -1, y, -1, 0, note='mast head pivot')
    info['pivot'] = m.add_at(ls.PIVOT[1][0], ls.PIVOT[1][1], m.parts[b]['origin'], lib2.mul(R, m.parts[b]['M']),
                             'mast head pivot', check=False)
    y += 1
    yg, cols = yard_group(stripes)
    first = m.count()
    for p in yg.parts:
        o = lib2.apply(R, tuple(p['origin'][i] + ls.YARD_SEAT[i] for i in range(3)))
        m.add_at(p['part'], p['colour'], (o[0], o[1] + y * PLATE, o[2]), lib2.mul(R, p['M']), p['note'], check=False)
    info['columns'] = cols
    info['yard_parts'] = list(range(first, m.count()))
    info['yard_y'] = y * PLATE
    info['mast_stud'] = stud_y
    info['shroud_off'] = []
    xs, zc = SHROUD_POST
    for side in (1, -1):
        # the post on the footing brick's top (y 5): round bricks and round plates up to the side-stud brick
        foot = stud_y - SHROUD_DROP - SIDE_STUD
        y = DECK_Y
        z = side * zc / STUD - 0.5
        while (y + 3) * PLATE <= foot:
            # its third course a log a stud inboard across the hull's midship joint, the cleat the crew make the
            # shroud's tail fast to (and, where nothing stands there, the only part over that line from the
            # sheer up: check_design read a 6-plate seam)
            if y == DECK_Y + 6 and free_cells(m, {(xs + 1, int(z))}, y * PLATE + 0.5, (y + 3) * PLATE - 0.5):
                m.add('30136', HULL, xs, y, z, 0, note='shroud post cleat')
            else:
                m.add('3062b', HULL, xs, y, z, 0, note='shroud post')
            y += 3
        while y * PLATE < foot:
            m.add('6141', HULL, xs, y, z, 0, note='shroud post')
            y += 1
        m.add('87087', HULL, xs, y, z, 3, note='shroud post')
        info['shroud_off'].append(string(m, (xs * STUD, stud_y, side * 10.0), (xs * STUD, y * PLATE + SIDE_STUD,
                                                                              side * zc), (-1, 0, 0), 'shroud'))
    info['parts'] = m.count() - n0
    return info


# The backstay: a 41L string from the mast head's starboard side stud aft and down to the side stud in the
# sternpost's scroll (drakkar's `BACKSTAY_CELL`), clear of everything that turns. There is no forestay: one from the
# mast under the turntable would cut through the sail, which hangs forward of the mast from the yard on the
# turntable, and one from over the yard would turn with it (the Brace motion) and need a string longer than any made
# (41L) to reach the stem from that high and clear the yard. The mast head's studs stand 20 out, the scroll's 26 (a
# plate on its skin, viking4): the string leans 0.4 degrees across, which the seats allow (within 2.5).
def backstay(m: Model, y: float) -> float | None:
    """The backstay from the mast head's side stud at y (LDU) to the sternpost's, if the model has one yet (the rig
    built alone, as the sail's module, has none). Returns how far the string is off (`string`), or None."""
    ps = [p for p in m.parts if p['note'] == drakkar.BACKSTAY_NOTE]
    if not ps:
        return None
    # the scroll's 1 x 1 plate on edge on the starboard skin (viking4): its stud at the middle of its face
    p = max(ps, key=lambda p: p['hi'][2])
    b = ((p['lo'][0] + p['hi'][0]) / 2, (p['lo'][1] + p['hi'][1]) / 2, p['hi'][2])
    a = min(((x, y, float(STUD)) for x in (-10.0, 10.0)), key=lambda a: abs(math.dist(a, b) - 800))
    return string(m, a, b, (0, 0, 1), 'backstay')


# braided strings with end studs, by the spacing of their end studs (LDU), and the colours they come in
STRINGS = {200: ('76384', 15), 400: ('75924', 0), 600: ('14225', 0), 800: ('71149', 0)}
LEAN = math.sin(math.radians(2.0))       # how far a string may lean across its studs' faces (the seats allow 2.5 deg)


def string(m: Model, a: tuple, b: tuple, n: tuple, note: str, colour=None) -> float:
    """A braided string from stud a to stud b, both side studs on faces looking along n (a unit axis at right angles
    to a to b, or within LEAN of it: each end lies on its stud, the string 8 LDU out along n squared to a to b). The
    string is the one whose end studs' spacing is nearest; returns how far that spacing is off a to b (LDU: the audit
    seats each end within about 1)."""
    u = tuple(b[i] - a[i] for i in range(3))
    L = math.sqrt(sum(c * c for c in u))
    u = tuple(c / L for c in u)
    d = sum(u[i] * n[i] for i in range(3))
    if abs(d) > LEAN:
        raise ValueError(f'{note}: the string is not at right angles to its studs\' faces')
    n = tuple(n[i] - d * u[i] for i in range(3))
    k = math.sqrt(sum(c * c for c in n))
    n = tuple(c / k for c in n)
    w = (u[1] * n[2] - u[2] * n[1], u[2] * n[0] - u[0] * n[2], u[0] * n[1] - u[1] * n[0])     # u x n
    M = tuple((u[i], n[i], w[i]) for i in range(3))
    spacing = min(STRINGS, key=lambda s: abs(s - L))
    part, c = STRINGS[spacing]
    mid = tuple((a[i] + b[i]) / 2 + 8 * n[i] for i in range(3))
    m.add_at(part, c if colour is None else colour, mid, M, note, check=False)
    return L - spacing


SIDE_STUD = ls.SIDE_STUD


# -- on the deck: the oars, the crew, the steering oar ---------------------------------------------------------------
# Who stands (viking5: the rest are the rowers, each on his sea chest; the six loose chests and the eight standing
# at ropes went, "the crew stand about while the oars row themselves", the lead's look): (x, z, rot) as
# longship.crewman reads it (rot 1 faces the bow, 3 the stern, 0 starboard, 2 port; odd rots stand on (x, z) and
# (x, z + 1), even on (x, z) and (x + 1, z)). The lookout calls the stroke from the prow, an arm up and ahead; the
# steersman stands aft on a step (STEP plates: his hand under the tiller), facing the steering oar, his right hand
# raised to the tiller's inboard end (no bar in it: longship's helmsman held a 3L bar for one).
POSTS = {'lookout at the prow': (21, -1, 1), 'steersman': (-20, 0, 0)}     # the lookout on the fore half-deck
STEP = 1                     # (on two his hand met the tiller's end, and the Steer motion swept it at 2 degrees)
CREW = [c for c in ls.CREW if c['job'] in POSTS]


def crew_cells() -> set:
    out = set()
    for x, z, rot in POSTS.values():
        out |= {(x, z), (x, z + 1)} if rot % 2 else {(x, z), (x + 1, z)}
    return out


# The cargo on the floor's bare studs (vikingdeck: `longship.CARGO`, placed by `longship.cargo_spots`): a few things
# where the eye rests, each a stud from the crew and the chests (12 pieces of gear before, crates and cleats among the
# chests, read as clutter). What the gear taught (viking2 to viking5): the bollard 37762 stands on a bar hole, not a
# stud's socket, and the 2 x 2 x 2 box 4345b on a flat floor (held by nothing, the audit); a 1 x 1 x 5 post beside a
# crewman stood a 7-plate seam for check_design; what reaches past its plate into the next cell runs into what is
# there: the thick C-clips (61252, 63868) 4 LDU, the clips of 4081b and 6019 and the handles of 2540, 48336, 60478 and
# 26047 1 to 2 (Tested); the sacks (10169) stand on no stud and fell.
def gear(m: Model, spots: list) -> int:
    # each piece on a plate its cells' size flush with the boards, not a plate down among them (a cask's round foot
    # showed the plates' studs at its corners, vikingfloor)
    for part, colour, job, ox, oz, rot, cells in spots:
        lib2.fill(m, cells, DECK_Y + 1, ls.SOLE_WOODS[0], random.Random(3), note=job + ' stand')
        i = lay(m, part, colour, ox, DECK_Y + 2, oz, rot, note=job)
        if part == '3937':                                       # the lid on its hinge, shut
            m.add_at('3938', colour, m.parts[i]['origin'], m.parts[i]['M'], job, check=False)
    return len(spots)


def crew(m: Model) -> int:
    n = 0
    for spec in CREW:
        x, z, rot = POSTS[spec['job']]
        y = ls.HALF_DECK_TOP - 1 if spec['job'] == 'lookout at the prow' else DECK_Y + 1
        if spec['job'] == 'steersman':
            for k in range(STEP):
                m.add('3023', lib2.DARK_BROWN, x, y + k, z, 0, note='steersman step')
            y += STEP
        ls.crewman(m, x, y, z, rot, spec)
        n += 1
    return n


# -- the oars out (viking5o) ---------------------------------------------------------------------------------------
# The judges (viking4's rank, 7 7 6): "plainer hull", and the ship sat still on the sea. A longship under oars, the
# blades biting the water, is the picture everyone carries of one. Each oar runs out between two shields from a port
# of the rack (OAR_PORTS: every other jumper from the middle out, the rack's bare studs, so five ports and four
# shields an end, ten oars and eight shields a side), all at one angle, down and a little aft, the blades squared in
# the water, each in a ring of white water.
# - **The thole** (two parts, two turns, so any angle holds): on the port jumper's stud a 1 x 1 plate with a
#   horizontal clip (61252), turned on its stud so the clip stands over the gunwale; in the clip a 1.5L bar with a
#   clip on its end (3484), lying along the gunwale and turned on its own bar till its clip lies on the oar's line;
#   in that clip the oar (2542) itself. Its clip stands 20 LDU from its stud, over the sheer, so the oar leaves the
#   ship above the shields' tops and is out past their faces before it drops to them (the shields stand 12 LDU off
#   the sheer strake's face).
# - **One angle** (OAR_DOWN, OAR_AFT): every oar the same; each is slid in its clip till its blade's lowest point
#   stands BLADE_OVER over its burst's top (the turned panels bring the ends' ports in and down a little). The blade
#   is turned OAR_FEATHER on its shaft from square (a bar turns freely in its clip): squared, it stood edge-on to
#   the broadside and the Hero and "barely read" (the lead's look); turned, its face shows.
# - **The burst** at each blade (the lead's look: one flat white disc per blade, all alike, read as lily pads):
#   water lifting round the blade, 1 x 1 columns on the sea's base, one to three plates over the water's top (16
#   LDU). Under the blade's lowest point a round plate and a trans-clear tile (top BURST_TOP) the blade rests on; in
#   the cells round it, from its own draw (no two alike), trans-clear round plates, tiles and cones, and white round
#   and quarter tiles spraying aft, each lower than the blade over its cell. Every cell the blade passes lower than
#   CLAIM is the burst's (the sea's foam beside a hull cell rises to 32 LDU: the audit found a blade 1 LDU into a
#   foam slope 3.2 LDU off). To the sea all of it is hull (its cells are not free), so the sea builds its base under
#   it and its water round it.
OAR_PORTS = frozenset(g for g in range(40) if (g // 2) % 2 == 0)   # studs from the middle (`longship._rack_row`)
# - **The loom** (viking5: the lead's look, "the crew stand about while the oars row themselves"): an oar 2542 is too
#   short to reach from the water over the sheer to a seated rower's hands (at 42 degrees 20 LDU of it lay inboard
#   of the thole, its handle over the shields). Each oar's handle now goes into a lightsaber hilt (64567a, a bar hole
#   at each end) and a 4L bar into the hilt's other end: the loom, 110 LDU more of oar inboard, over the chests (with
#   a 3L bar the rowers' hands met its very end, their heads under it). At 32 degrees the thole's clip holds the
#   hilt's grip and the blade still lies in its burst inside the base's rim.
OAR_DOWN = 31.0              # degrees under level (42 before the loom; 35 and over: the loom too high for the hands;
#                              33: the clip on the end ports' hilts' bottom rings; 32: the aft port's thole clip 2.2
#                              LDU into the shield aft of it)
LOOM = (('64567a', lib2.DARK_BROWN, 33.0), ('30374', HULL, 113.0))  # (part, colour, LDU its origin lies inboard of
#                              the oar's handle end): the hilt's bottom hole round the handle's knob, the bar 4 LDU
#                              into the hilt's top hole (7: sunk 3, the audit)
LOOM_GRIP = (-20.5, -5.0)    # LDU (as grip): where the hilt's 3.2 mm shaft is, for the thole's clip
OAR_AFT = 18.0               # degrees aft of square out
THOLE = ('61252', '3484')
OAR = '2542'
THOLE_G = 14.0               # LDU along the thole's bar from the plate's clip to the bar's own (12: 1.1 LDU into it)
OAR_FEATHER = 60.0           # degrees the blade turns on its shaft from square, its face toward the side
CLEAR = 47                   # trans-clear
UNDER = (('3024', lib2.DARK_BLUE), ('3024', lib2.DARK_AZURE))   # each burst column's first two plates (y 0, 1)
BURST_MIDDLE = ((('6141', CLEAR), ('3070b', CLEAR)), (('6141', lib2.WHITE), ('3070b', CLEAR)))   # under the blade
# the stacks round it over the water (from y 2 up, each (part, colour)); the draw picks one a cell, the tallest the
# oar over the cell leaves room for, and turns a quarter tile its own way
BURST = ((('6141', CLEAR), ('98138', CLEAR)), (('6141', CLEAR),), (('98138', CLEAR),), (('98138', lib2.WHITE),),
         (('25269', lib2.WHITE),), (('25269', CLEAR),), (('6141', lib2.WHITE), ('25269', CLEAR)),
         (('6141', CLEAR), ('6141', CLEAR)), (('4589', CLEAR),))
BURST_AROUND = ((-1, 0), (-1, 1), (-1, -1), (0, 1), (0, -1), (1, 0), (-2, 0), (-2, 1), (-2, -1), (-3, 0), (1, 1))
BURST_CELLS = (2, 4)         # how many of BURST_AROUND a burst takes, at least and at most (the draw's): (3 to 6 put
#                              the whole over Ideas' 5,000 pieces; the critics: "each oar one small clear splash")
SPRAY_REACH = 5.0            # LDU: a cell within this of the blade (3.2 from a foam slope's side: 1 LDU into it)
CLAIM = 36.0                 # LDU: a cell the blade passes lower than this is the burst's (the sea's foam reaches 32)
BURST_CLEAR = 1.0            # LDU a burst piece stays under the oar
WATER_TOP = 2 * PLATE        # LDU: the water's top
SPLASH_TOP = 4 * PLATE       # LDU: the burst's top under the blade (BURST_MIDDLE's tile)
BLADE_OVER = 0.3             # LDU the blade's lowest point stands over it
OAR_GRIP_MIN = 4.0           # LDU of shaft inboard of the thole's clip at least (the handle's ball is 4 more)
SHIELD_R = 19.0             # LDU: a thole bar's corner this near a shield's (4740's) axis, within its depth, lifts it
#                              off: at 15.2 and 17.4 the audit found 2.3 and 1.5 LDU of overlap, at 19.6 (the
#                              shield fore of the port by the mast) none
_OAR_BLADE: list = []
_SHAPES: dict = {}


def _shape(part: str) -> list:
    """A part's vertices in lib2's frame of the part (cached)."""
    if part not in _SHAPES:
        _SHAPES[part] = [(x, -y, -z) for x, y, z in _ld_vertices(part + '.dat')]
    return _SHAPES[part]


def _drop(m: Model, gone: set) -> None:
    """Take the parts at indices gone out of m, its index of placed parts renumbered."""
    new = {old: k for k, old in enumerate(i for i in range(len(m.parts)) if i not in gone)}
    for key in list(m._grid):
        m._grid[key] = [new[i] for i in m._grid[key] if i in new]
    m.parts = [p for i, p in enumerate(m.parts) if i not in gone]


def clear_shields(m: Model) -> int:
    """At 31 degrees two ports' thole bars pass into the shield fore of them (the audit: 2.3 LDU at the foremost oar,
    1.5 at the next): a shield a bar's corner lies inside (SHIELD_R of its axis, within its depth) is lifted off its
    jumper, its boss with it, and the jumper's stud is left bare, as a shield unshipped to clear the oar. Returns
    how many."""
    bars = [p for p in m.parts if p['note'] == 'oar thole' and p['part'] == THOLE[1]]
    pts = [tuple(b['origin'][k] + lib2.apply(b['M'], v)[k] for k in range(3)) for b in bars for v in _shape(THOLE[1])]
    disc = _shape('4740')
    ys = [v[1] for v in disc]
    gone = set()
    for i, s in enumerate(m.parts):
        if s['note'] != 'shield' or s['part'] != '4740':
            continue
        o, M = s['origin'], s['M']
        for q in pts:
            w = tuple(q[k] - o[k] for k in range(3))
            if math.dist(w, (0.0, 0.0, 0.0)) > 40.0:
                continue
            u = tuple(sum(M[r][c] * w[r] for r in range(3)) for c in range(3))      # into the shield's frame
            if math.hypot(u[0], u[2]) <= SHIELD_R and min(ys) - 0.5 <= u[1] <= max(ys) + 0.5:
                gone.add(i)
                boss = min((j for j, b in enumerate(m.parts) if b['note'] == 'shield boss'),
                           key=lambda j: math.dist(m.parts[j]['origin'], o))
                gone.add(boss)
                # and the riser a shield on a round-ended scarf lap stands on (`longship._rack_lap`), the lap's stud
                # left open as the jumpers' are
                gone |= {j for j, r in enumerate(m.parts) if r['note'] == 'shield riser' and
                         math.dist(r['origin'], o) < 2 * lib2.PLATE}
                break
    lifted = sum(1 for i in gone if m.parts[i]['note'] == 'shield')
    _drop(m, gone)
    return lifted


def _ld_vertices(name: str, depth: int = 0) -> list:
    """Every vertex of an LDraw file's shape (its lines, triangles and quads: a conditional line's last two points
    only steer it and may lie off the part, which set the blades 23 LDU too high) with its subfiles resolved, in its
    own frame."""
    name = name.replace('\\', '/').lower()
    f = next((d / name for d in (LDRAW / 'parts', LDRAW / 'parts' / 's', LDRAW / 'p') if (d / name).exists()), None)
    if f is None or depth > 12:
        return []
    out = []
    for line in f.read_text(errors='replace').splitlines():
        t = line.split()
        if t and t[0] == '1' and len(t) >= 15:
            x, y, z, a, b, c, d, e, g, h, i, j = (float(v) for v in t[2:14])
            for px, py, pz in _ld_vertices(' '.join(t[14:]), depth + 1):
                out.append((x + a * px + b * py + c * pz, y + d * px + e * py + g * pz, z + h * px + i * py + j * pz))
        elif t and t[0] in ('2', '3', '4'):
            v = [float(s) for s in t[2:]]
            out += [tuple(v[k:k + 3]) for k in range(0, len(v) - 2, 3)]
    return out


def oar_blade() -> list:
    """The oar's blade (2542 past its shaft's 80 LDU), its vertices in lib2's frame of the part."""
    if not _OAR_BLADE:
        _OAR_BLADE.extend((x, -y, -z) for x, y, z in _ld_vertices(OAR + '.dat') if y > 80.0)
    return _OAR_BLADE


def _v(*vs) -> tuple:
    """The sum of vectors, each (vector) or (scale, vector)."""
    out = [0.0, 0.0, 0.0]
    for v in vs:
        s, w = (v if isinstance(v[0], (int, float)) and len(v) == 2 else (1.0, v))
        for i in range(3):
            out[i] += s * w[i]
    return tuple(out)


def _unit(v: tuple) -> tuple:
    n = math.sqrt(sum(c * c for c in v))
    return tuple(c / n for c in v)


def oar_dir(side: int) -> tuple:
    """The oars' line, out of the hull on side (+1 starboard, +z) and down and aft (the bow toward +x)."""
    dn, af = math.radians(OAR_DOWN), math.radians(OAR_AFT)
    return (-math.cos(dn) * math.sin(af), -math.sin(dn), side * math.cos(dn) * math.cos(af))


def thole(stud: tuple, n: tuple, d: tuple) -> dict:
    """The thole on a port's stud (its foot's middle, LDU) facing n, for an oar along d: the plate's turn and its
    clip's middle (C1), the bar's turn and its clip's middle (P, the oar's pivot)."""
    a = _unit(ls._cross(n, d))
    o = ls._cross(a, n)
    if o[1] < 0:                                  # the clip over the stud: over the sheer, clear of the shields
        a, o = tuple(-c for c in a), tuple(-c for c in o)
    c1 = _v(stud, (6.0, n), (20.0, o))            # 61252's clip: 2 under its top, 20 out along its z
    y34 = a if a[0] < 0 else tuple(-c for c in a)     # the bar's clip aft of the plate's
    p = _v(c1, (THOLE_G, y34))
    return {'plate': ls._cols(a, n, o), 'c1': c1, 'bar': ls._cols(ls._cross(y34, d), y34, d), 'pivot': p}


def _oar_turn(d: tuple) -> tuple:
    """The oar's turn: its shaft (its own -y) along d, its blade (thin along its own z) turned OAR_FEATHER on the
    shaft from square (its plane upright, through d), the way its face looks most to the side (out of the ship)."""
    zo = _unit(ls._cross(d, (0.0, 1.0, 0.0)))
    nd = tuple(-c for c in d)
    xo = ls._cross(nd, zo)
    c, s = math.cos(math.radians(OAR_FEATHER)), math.sin(math.radians(OAR_FEATHER))
    turns = [(_v((c, xo), (-t * s, zo)), _v((t * s, xo), (c, zo))) for t in (1, -1)]
    x, z = max(turns, key=lambda xz: abs(xz[1][2]))
    return ls._cols(x, nd, z)


def oar_at(p: tuple, d: tuple) -> tuple:
    """(grip, origin, turn, lowest): the oar on pivot p along d, slid so its blade's lowest point stands BLADE_OVER
    over the splash (grip: LDU of shaft from its handle end to the pivot)."""
    M = _oar_turn(d)
    low = min(oar_blade(), key=lambda q: lib2.apply(M, q)[1])
    m0 = lib2.apply(M, low)[1]
    grip = (SPLASH_TOP + BLADE_OVER - p[1] - m0) / -d[1]
    origin = _v(p, (-grip, d))
    return grip, origin, M, _v(origin, lib2.apply(M, low))


def _stack_top(stack: tuple) -> float:
    """LDU over the water a burst's stack stands, its top piece's stud counted."""
    cat = lib2.catalogue()
    return sum(-cat[p]['bounds_min'][1] for p, _ in stack) + max(cat[stack[-1][0]]['bounds_max'][1], 0.0)


def _oar_points(origin: tuple, turn: tuple) -> list:
    """An oar's points in the world for what may stand under it: its blade's vertices and its shaft's line every 4
    LDU, each shaft point lowered by the shaft's radius."""
    pts = [_v(origin, lib2.apply(turn, q)) for q in oar_blade()]
    for k in range(0, 84, 4):
        q = _v(origin, lib2.apply(turn, (0.0, -float(k), 0.0)))
        pts.append((q[0], q[1] - 4.0, q[2]))
    return pts


def _burst_column(m: Model, c: tuple, stack: tuple, rng: random.Random) -> None:
    """One burst column on the sea's base at cell c: UNDER, then the stack (a quarter tile turned by the draw), or
    with no stack a round tile at the water's top."""
    if not stack:
        m.add(UNDER[0][0], UNDER[0][1], c[0], 0, c[1], 0, note='oar splash')
        m.add('98138', lib2.DARK_AZURE, c[0], 1, c[1], 0, note='oar splash')
        return
    for k, (part, colour) in enumerate(UNDER):
        m.add(part, colour, c[0], k, c[1], 0, note='oar splash')
    y = len(UNDER)
    for part, colour in stack:
        m.add(part, colour, c[0], y, c[1], rng.randrange(4) if part == '25269' else 0, note='oar splash')
        y += round(-lib2.catalogue()[part]['bounds_min'][1] / PLATE)


def oars(m: Model, skip: set | frozenset = frozenset()) -> dict:
    """The oars out (above): on each oar port of the rack (longship's black round tile, which the thole's plate takes
    the place of, so no index moves) but those in skip (their tiles' origins, rounded: no rower reaches them), the
    thole, the oar, its loom, and the burst under its blade; last the shields a thole's bar reaches into are lifted
    (`clear_shields`: the parts after them renumbered, so call it before anything keeps an index into m). Returns
    {'cells': deck cells kept (none: no oars lie on deck), 'oars', 'blades': [(lowest point, the burst's middle
    cell)], 'grips', 'burst': columns, 'looms': [{'port', 'pivot', 'd', 'end', 'side'}], 'shields_off'}."""
    info = {'cells': set(), 'oars': 0, 'blades': [], 'grips': [], 'burst': 0, 'bare': 0, 'looms': []}
    pl = fjord.plan()
    sea_cells = pl['cells'] - set(pl['H']) - pl['posts']                  # the base's water (the oval's, before fjord)
    sea_cells -= set().union(*lib2.edge_rings(sea_cells))
    under = {}                                  # cell: the lowest any oar passes over it, SPRAY_REACH round (LDU)
    # the steering oar's cells, as ship() finds them after the oars (the first free by the hull on the starboard
    # quarter): an oar over them would move it out off the hull, so that port stays bare, and no burst stands there
    def steer_at(z: int) -> set:
        return {(STEER_X + a, z + b) for a in (0, 1) for b in (0, 1)}
    zq = min(z for z in range(0, 12) if free_cells(m, steer_at(z), 0.5, 200.0) == steer_at(z))
    ports = [i for i, p in enumerate(m.parts) if p['note'] == 'oar port' and p['part'] == '98138']
    for i in ports:
        p = m.parts[i]
        port = tuple(round(v, 1) for v in p['origin'])
        if port in skip:
            info['bare'] += 1
            continue
        M = p['M']
        n = (M[0][1], M[1][1], M[2][1])
        stud = _v(p['origin'], (-PLATE, n))              # the jumper's top under the tile
        d = oar_dir(1 if n[2] > 0 else -1)
        t = thole(stud, n, d)
        grip, origin, turn, low = oar_at(t['pivot'], d)
        probe = Model('oar')
        probe.add_at(OAR, HULL, origin, turn, 'oar', check=False)
        if free_cells(probe, steer_at(zq), 0.5, 200.0) != steer_at(zq):
            info['bare'] += 1
            continue
        lo, hi = lib2.box_of(THOLE[0], t['plate'], p['origin'])
        p.update(part=THOLE[0], colour=HULL, M=t['plate'], note='oar thole', lo=lo, hi=hi)
        m.add_at(THOLE[1], HULL, t['pivot'], t['bar'], 'oar thole', check=False)
        if not (grip >= OAR_GRIP_MIN or LOOM_GRIP[0] <= grip <= LOOM_GRIP[1]):
            m.problems.append(f'oar at {p["origin"]}: its grip {grip:.1f} on neither the oar nor the hilt')
        m.add_at(OAR, HULL, origin, turn, 'oar', check=False)
        for part, colour, back in LOOM:
            m.add_at(part, colour, _v(origin, (-back, d)), turn, 'oar loom', check=False)
        info['looms'].append({'port': port, 'pivot': t['pivot'], 'd': d, 'end': _v(origin, (-LOOM[-1][2], d)),
                              'side': 1 if n[2] > 0 else -1})
        for q in _oar_points(origin, turn):
            for a in (-SPRAY_REACH, SPRAY_REACH):
                for b in (-SPRAY_REACH, SPRAY_REACH):
                    c = (math.floor((q[0] + a) / STUD), math.floor((q[2] + b) / STUD))
                    under[c] = min(under.get(c, 1e9), q[1])
        info['oars'] += 1
        info['blades'].append((low, (math.floor(low[0] / STUD), math.floor(low[2] / STUD))))
        info['grips'].append(round(grip, 2))
    # the bursts, once every oar is out (two ports meet amidships, their bursts side by side): every middle first
    taken = {(STEER_X + a, zq + b) for a in (-2, -1, 0, 1) for b in (0, 1)}
    draws = [random.Random(f'oar burst {k}') for k in range(len(info['blades']))]
    for (low, c0), rng in zip(info['blades'], draws):
        if c0 not in sea_cells or c0 in taken or c0 not in free_cells(m, {c0}, 0.5, 23.5):
            m.problems.append(f'oar burst at {c0}: no open water under the blade')
            continue
        _burst_column(m, c0, rng.choice(BURST_MIDDLE), rng)
        taken.add(c0)
        info['burst'] += 1
    for (low, c0), rng in zip(info['blades'], draws):
        side = 1 if low[2] > 0 else -1
        around = [(c0[0] + dx, c0[1] + side * dz) for dx, dz in BURST_AROUND]
        picked = set(rng.sample(around, rng.randint(*BURST_CELLS)))
        claim = sorted(c for c, h in under.items() if h < CLAIM and max(abs(c[0] - c0[0]), abs(c[1] - c0[1])) <= 3)
        for c in [c for c in around if c in picked] + claim:
            if c in taken or c not in sea_cells or c not in free_cells(m, {c}, 0.5, 23.5):
                continue
            room = under.get(c, 1e9) - BURST_CLEAR - WATER_TOP
            fits = [s for s in BURST if _stack_top(s) <= room]
            _burst_column(m, c, rng.choice(fits) if fits else (), rng)
            taken.add(c)
            info['burst'] += 1
    # a port with no oar keeps its round tile, in the hull's colour: black, between the shields, they read as
    # "leftover pegs" and "portholes" (viking5's two critics)
    for i in ports:
        if m.parts[i]['note'] == 'oar port' and m.parts[i]['part'] == '98138':
            m.parts[i]['colour'] = HULL
    info['shields_off'] = clear_shields(m)
    return info


# -- the rowers (viking5) ------------------------------------------------------------------------------------------
# The lead's look at the three modules together: "the crew stand about while the oars row themselves". Each oar has
# its rower, seated on his sea chest as rowers sat, facing aft, his outboard hand up under the loom (the arm raised
# about its pin till the hand's grip lies ROWER_REACH off the loom's axis: on it, not through it; a hand round a bar
# the audit joins only within 2.6 degrees, longship.CREW), the other arm reaching toward it. The chest: under his
# thighs' two studs (across the ship), on the deck beams' bare studs (the planks left off there), a column of
# bricks under each stud on the deck, a 1 x 2 plate across both on top; a stud off the deck's edge overhangs.
# Where none fits (the mast's fish, the shrouds, the hull's side) the oar has no rower: the count is in info. A seat
# is a stud's middle, or half a stud aft on two jumpers (15573) along the ship. Where a rower's seat leaves a line
# beside him that nothing crosses for six plates (check_design's seam rule: a row of heads at one height, each a
# stud or so from the next one's hands or the shroud posts), he takes his next seat; with none (the pair at the
# shrouds, whose looms put their horned helmets a stud from the posts) both ship their oars.
ROW_SEATS = (12, 13, 14)     # plates: the seat's top, tried (the deck beams' studs at DECK_Y + 1): the loom at his
#                              shoulders, under his face
ROWER_Z = (60, 40)           # LDU: the rower's middle (a lattice line: his thighs on the studs either side) off the
#                              centre line, tried in turn (the hull is 160 LDU inside amidships, the fish 80)
ROWER_REACH = (9.0, 11.0)    # LDU from the outboard hand's grip to the loom's axis (at 7.5 the bar 3.6 into the hand;
#                              at 12 to 15 both of viking5's critics saw "hands open in the air beside the looms")
ROWER_UNDER = 13.0           # LDU the grip is aimed under the loom
SEAT_FWD = 16.75             # LDU a seated figure's thigh studs lie ahead of his middle (3816c's back hole, turned)
SEAT_DROP = 19.25            # LDU from the seat's top down to where a standing figure's feet would be
ROWERS = [c for c in ls.CREW if c['job'].startswith('rower')]     # (crewfigs: fourteen, each their own)
ROWER_CHESTS = (lib2.DARK_BROWN, HULL, 84)     # the sea chests' woods, in turn


def _seated(spec: dict, raises: tuple, rot: int, feet: tuple) -> list:
    """One seated figure, as longship.crewman lays a standing one (its feet at feet, LDU, facing rot), its legs turned
    up level, its arms (its own left, +x, then right) raised raises degrees: [(part, colour, origin, M)] and, last,
    each hand's grip (LDU), left then right."""
    group = ls.body(spec, seated=True)
    import lorry
    grips = []
    for (part, sx), raise_ in zip((('3819', 1), ('3818', -1)), raises):
        pin, Ma, at, Mw = ls.arm(sx, raise_)
        group.append((part, spec['arms'], pin, ls._flat(Ma)))
        group.append(('3820', ls.SKIN, at, ls._flat(Mw)))
        grips.append(tuple(at[i] + v for i, v in enumerate(lib2.apply(Mw, lorry.GRIP_AT))))
    Ry = lib2.rot_y(rot)
    out = []
    for (part, colour, pos, mat) in group:
        o, M = lib2.from_ldraw(pos, mat)
        w = lib2.apply(Ry, o)
        out.append((part, colour, tuple(feet[i] + w[i] for i in range(3)), lib2.mul(Ry, M)))
    for g in grips:
        o, _ = lib2.from_ldraw(g, (1, 0, 0, 0, 1, 0, 0, 0, 1))
        w = lib2.apply(Ry, o)
        out.append(tuple(feet[i] + w[i] for i in range(3)))
    return out


def _off_line(q: tuple, a: tuple, b: tuple) -> float:
    """LDU from point q to the segment a..b."""
    ab = _v(b, (-1.0, a))
    t = max(0.0, min(1.0, sum((q[i] - a[i]) * ab[i] for i in range(3)) / sum(v * v for v in ab)))
    return math.dist(q, _v(a, (t, ab)))


def _under(g: tuple, a: tuple, b: tuple) -> float:
    """LDU from grip g to where it is aimed: ROWER_UNDER from the loom a..b (where it crosses g's z, its nearer end
    past that), under it and on the rower's side of it (+x, he faces aft), so the loom passes clear of his face."""
    t = max(0.0, min(1.0, (g[2] - a[2]) / (b[2] - a[2])))
    q = _v(a, (t, _v(b, (-1.0, a))))
    s = ROWER_UNDER / math.sqrt(2.0)
    return math.dist(g, (q[0] + s, q[1] - s, q[2]))


def _boxes_meet(lo: tuple, hi: tuple, lo2: tuple, hi2: tuple, margin: float = 1.0) -> bool:
    return all(min(hi[i], hi2[i]) - max(lo[i], lo2[i]) > margin for i in range(3))


def _chest(studs: list, deck: set, seat: int, colour: int, half: int = 0) -> list:
    """The rower's chest under his two seat studs (cells across the ship): [(part, colour, x, y, z, rot)], a column
    from the deck beams' studs under each stud on deck (a 1 x 2 brick across both where both are), a 1 x 2 plate on
    top; [] with neither on deck. (deck: the deck's cells less the mast's fish, which a seat at ROW_SEATS[-1] clears
    by its top: a stud over the fish overhangs it.) half: the top two jumpers along the ship instead, their studs
    half a stud aft of the cells' (he sits half a stud further aft: more places, for the reach and the seams)."""
    on = [c for c in studs if c in deck]
    if not on:
        return []
    if half:
        if len(on) < 2:                                     # a jumper over a cell off deck would float
            return []
        top = [('15573', colour, c[0] - 1, seat - 1, c[1], 0) for c in studs]
    else:
        top = [('3023', colour, min(studs)[0], seat - 1, min(studs)[1], 1)]
    y, out = DECK_Y + 1, []
    lo = min(studs)
    while y + 3 <= seat - 1:
        out += [('3004', colour, lo[0], y, lo[1], 1)] if len(on) == 2 else \
            [('3005', colour, c[0], y, c[1], 0) for c in on]
        y += 3
    while y < seat - 1:
        out += [('3023', colour, lo[0], y, lo[1], 1)] if len(on) == 2 else \
            [('3024', colour, c[0], y, c[1], 0) for c in on]
        y += 1
    return out + top


def _boxes_of(pieces: list) -> list:
    """[(part, lo, hi)] of a chest's pieces and a figure's parts."""
    out = []
    for q in pieces:
        if len(q) == 6:
            part, _, x, y, z, rot = q
            M = lib2.rot_y(rot)
            lo, _ = lib2.box_of(part, M, (0, 0, 0))
            q = (part, None, (x * STUD - lo[0], y * PLATE - lo[1], z * STUD - lo[2]), M)
        out.append((q[0],) + lib2.box_of(q[0], q[3], q[2]))
    return out


_GRIPS: dict = {}


def _raise_to(rot: int, feet: tuple, arm: int, target, lo: int = 10, hi: int = 135) -> tuple:
    """(target's value, raise) for one arm (0 his left, 1 his right): the raise (every degree from lo to hi) whose
    hand's grip gives the least target(grip) (a function of the grip's place, LDU). The grips are the figure's own,
    the same for every spec: kept per turn. (hi: an arm raised past about 150 degrees comes off its pin: six fell at
    160, the audit.)"""
    if rot not in _GRIPS:
        spec = ROWERS[0]
        _GRIPS[rot] = [[_seated(spec, (r, r), rot, (0.0, 0.0, 0.0))[-2 + a] for r in range(0, 181)] for a in (0, 1)]
    best = (math.inf, float(lo))
    for r in range(lo, hi + 1):
        g = _GRIPS[rot][arm][r]
        off = target((g[0] + feet[0], g[1] + feet[1], g[2] + feet[2]))
        if off < best[0]:
            best = (off, float(r))
    return best


def rowers(m: Model, looms: list, blocked: list, deck: set, avoid: dict | None = None) -> dict:
    """Where a rower sits at each loom (oars()'s): clear of the hull, the oars and the rig in m, of blocked (boxes:
    where the crew stand) and of each other, his chest on deck cells, never a seat avoid names ({port: {(zc, seat,
    sx)}}). Lays nothing (`lay_rowers` does, once the deck is down with these cells bare): {'plan': [(chest pieces,
    figure parts, loom, its seat (zc, seat, sx))], 'cells': the chests' cells, 'figures': [cells under each],
    'missed': pivots of looms with none}."""
    avoid = avoid or {}
    info = {'plan': [], 'cells': set(), 'figures': [], 'missed': []}
    placed = [(lo, hi) for lo, hi in blocked]
    # every part of m by its boxes (Model's own index holds only what was added checked: not the rig), but the oars
    # (their looms are tested by their axes, below; outboard nobody sits)
    grid = lib2.Model('index')
    for p in m.parts:
        if p['note'] in ('oar', 'oar loom', 'oar thole'):
            continue
        for key in grid._keys(p['lo'], p['hi']):
            grid._grid[key].append(len(grid.parts))
        grid.parts.append(p)
    rot = 3                                                  # facing aft (the bow toward +x): his left is +z
    for k, loom in enumerate(sorted(looms, key=lambda lm: (-lm['side'], -lm['pivot'][0]))):
        P, d, E, side = loom['pivot'], loom['d'], loom['end'], loom['side']
        spec = ROWERS[len(info['plan']) % len(ROWERS)]           # each oar's rower the next of the fourteen
        out_arm = 0 if side > 0 else 1                      # the arm on the ship's side
        best = None
        for zc in ROWER_Z if NO_SEAT not in avoid.get(loom['port'], ()) else ():
            # the loom where his outboard hand reaches (24 LDU out from his middle): the seat a stud or so ahead of it
            q = _v(P, ((abs(P[2]) - zc - 24.0) / abs(d[2]), (-d[0], -d[1], -d[2])))
            for seat in ROW_SEATS:
                S = seat * PLATE
                for sx, half in ((x, h) for x in range(math.floor(q[0] / STUD) - 1, math.floor(q[0] / STUD) + 3)
                                 for h in (0, 1)):
                    if (zc, seat, sx, half) in avoid.get(loom['port'], ()):
                        continue
                    studs = [(sx, (zc - STUD) // STUD), (sx, zc // STUD)] if side > 0 else \
                        [(sx, -zc // STUD), (sx, -zc // STUD - 1)]
                    feet = ((sx + 0.5 - 0.5 * half) * STUD + SEAT_FWD, S - SEAT_DROP, side * zc)
                    # the outboard hand under the loom, ROWER_REACH off its axis; the other reaching toward its end
                    miss, r_out = _raise_to(rot, feet, out_arm, lambda g: _under(g, E, P))
                    g = _GRIPS[rot][out_arm][int(r_out)]
                    off = _off_line((g[0] + feet[0], g[1] + feet[1], g[2] + feet[2]), E, P)
                    if not ROWER_REACH[0] <= off <= ROWER_REACH[1]:
                        continue
                    far, r_in = _raise_to(rot, feet, 1 - out_arm, lambda g: _under(g, E, P), 10, 120)
                    raises = (r_out, r_in) if out_arm == 0 else (r_in, r_out)
                    chest = _chest(studs, deck, seat, ROWER_CHESTS[k % len(ROWER_CHESTS)], half)
                    if not chest:
                        continue
                    # himself, or where his moulded beard or helmet meets the loom, the same man with a printed beard
                    # or his hair (crewfigs' alt)
                    for who in [spec] + ([spec['alt']] if spec.get('alt') else []):
                        parts = _seated(who, raises, rot, feet)[:-2]
                        cand = (miss + far * 0.02 + (seat - ROW_SEATS[0]) * 0.5 + (who != spec), chest, parts,
                                studs, (zc, seat, sx, half))
                        if (best is None or cand[0] < best[0]) and _rower_fits(grid, chest, parts, placed, loom,
                                                                                 looms):
                            best = cand
                            break
            if best is not None:
                break
        if best is None:
            info['missed'].append(tuple(round(v) for v in P))
            continue
        _, chest, parts, studs, key = best
        boxes = _boxes_of(chest) + _boxes_of(parts)
        placed += [(lo, hi) for _, lo, hi in boxes]
        info['plan'].append((chest, parts, loom, key))
        info['cells'] |= set(studs)
        info['figures'].append({(math.floor(x / STUD), math.floor(z / STUD)) for _, lo, hi in boxes
                                for x in (lo[0] + 1, hi[0] - 1) for z in (lo[2] + 1, hi[2] - 1)})
    return info


def lay_rowers(m: Model, plan: list) -> int:
    for k, (chest, parts, _, _) in enumerate(plan):
        for part, colour, x, y, z, rot in chest:
            m.add(part, colour, x, y, z, rot, note='rower chest', check=False)
        for part, colour, origin, M in parts:
            m.add_at(part, colour, origin, M, f'rower {k}', check=False)
    return len(plan)


ROWER_SEAM_TRIES = 10         # rounds of moving the rowers off seams (two did it at viking5's build)
NO_SEAT = '*'                 # in rowers()'s avoid: no seat at all at this port (its oar is shipped)


def rower_seams(m: Model, plan: list) -> list:
    """The planned rowers beside a seam (check_design's: `signalbox.seams`, over m's parts from the deck's studs up
    and the rowers'): [(port, seat)] of each whose chest or figure holds a stud column at the line. A row of heads
    at one height, each a stud or so from the next one's hands or a shroud, stood 6 to 9 plate seams between them."""
    import signalbox
    t = Model('seams')
    floor = (DECK_Y + 1) * PLATE
    t.parts = [p for p in m.parts if p['hi'][1] > floor]
    owners = []
    for chest, parts, loom, key in plan:
        n0 = len(t.parts)
        for part, colour, x, y, z, rot in chest:
            t.add(part, colour, x, y, z, rot, note='rower chest', check=False)
        for part, colour, origin, M in parts:
            t.add_at(part, colour, origin, M, 'rower', check=False)
        owners.append((loom['port'], key, t.parts[n0:]))
    bad = []
    for plates, ax, line, began in signalbox.seams(t):
        i = 0 if ax == 'x' else 2
        for port, key, ps in owners:          # the first rower beside it (moving him moves the line's one side)
            near = False
            for p in ps:
                lo, hi = signalbox.whole_box(p)
                a, b = int(lo[i] // STUD), int((hi[i] - 0.5) // STUD)
                l0, l1 = int(lo[1] // PLATE), int((hi[1] - 0.5) // PLATE)
                near |= (a <= line - 1 <= b or a <= line <= b) and l0 < began + plates and l1 >= began
            if near:
                if (port, key) not in bad:
                    bad.append((port, key))
                break
    return bad


def _rower_fits(m: Model, chest: list, parts: list, placed: list, loom: dict, looms: list) -> bool:
    """The figure and its chest clear of the hull and oars in m (by boxes, a LDU's grace), of placed, and of every
    loom (its axis, 4 LDU round) but his own at his arms and hands."""
    boxes = _boxes_of(chest) + _boxes_of(parts)
    for part, lo, hi in boxes:
        for i in m._near(lo, hi):
            o = m.parts[i]
            if _boxes_meet(lo, hi, o['lo'], o['hi']):
                return False
        if any(_boxes_meet(lo, hi, a, b) for a, b in placed):
            return False
    for lm in looms:
        span = _v(lm['pivot'], (-1.0, lm['end']))
        for t in range(0, 101, 3):
            q = _v(lm['end'], (t / 100.0, span))
            for part, lo, hi in boxes:
                if part in ('3818', '3819', '3820') and lm is loom:
                    continue
                if all(lo[i] - 4.0 < q[i] < hi[i] + 4.0 for i in range(3)):
                    return False
    return True


def steering_oar(m: Model, x: int, z: int) -> dict:
    """The steering oar on the starboard quarter, outboard of the hull: a 2 x 2 turntable on the sea's bed (cells x,
    x + 1 and z, z + 1), a jumper on it, the shaft of round bricks on its centre stud (so it turns in place: the
    Steer motion), out of the water to over the sheer, two of its courses the blade (STEER_BLADE), and the tiller
    across its top reaching inboard. Returns
    {'turntable': the top's index, 'shaft': (x, z) LDU, 'top': LDU}."""
    b = m.add(ls.PIVOT[0][0], ls.PIVOT[0][1], x, 0, z, 0, note='steering oar boss')
    t = m.add_at(ls.PIVOT[1][0], ls.PIVOT[1][1], m.parts[b]['origin'], m.parts[b]['M'], 'steering oar boss',
                 check=False)
    m.add('18674', HULL, x, 1, z, 0, note='steering oar')      # round: a square jumper's corners swept the sea
    y = 2
    for k in range(STEER_COURSES):
        if k == STEER_BLADE[-1]:    # the blade's head: the shaft goes on, a curved slope over the blade's aft studs
            m.add('3062b', HULL, x + 0.5, y, z + 0.5, 0, note='steering oar')
            m.add(STEER_HEAD, HULL, x + 0.5 - 2, y, z + 0.5, 1, note='steering oar blade')
        elif k in STEER_BLADE:      # the blade: a 1 x 3 brick reaching aft off the shaft, its fore stud the shaft's
            m.add('3622', HULL, x + 0.5 - 2, y, z + 0.5, 0, note='steering oar blade')
        else:
            m.add('3062b', HULL, x + 0.5, y, z + 0.5, 0, note='steering oar')
        y += 3
    # (a 1 x 6, viking5: inboard to the steersman's hand, "the steersman at the steering oar", the lead's look; a
    # tile: as a plate its six studs read from the side as a column of studs going into the water, the lead's look
    # at vikingfloor's c6)
    m.add('6636', HULL, x + 0.5, y, z + 0.5 - 5, 1, note='steering oar tiller')
    return {'turntable': t, 'shaft': ((x + 1) * STUD, (z + 1) * STUD), 'top': (y + 1) * PLATE,
            'moving': list(range(t, m.count()))}


STEER_COURSES = 5
# courses of the shaft that are the blade (critic round 2, both: "a round post standing in the water, no blade")
STEER_BLADE = (1, 2, 3)        # (round 3, both: "a small square paddle": three courses, taller than long)
# The blade's head: a 2 x 1 curved slope on the top course's two aft studs, its high end at the shaft, so the blade
# tapers into the loom with no stud on it (the lead's look at c6: "a bare reddish-brown column of studs").
STEER_HEAD = '11477'


def ship(seed: int = 7, stripes: str = 'dark red') -> tuple:
    """The ship on the ground (y 0 its keel's foot): hull, deck, rig, gunwale, oars, chests, crew, steering oar."""
    m, info = hull(seed, rack=OAR_PORTS)
    rubbing_strake(m)
    rng = random.Random(seed)
    posts = {(SHROUD_POST[0], s * round(SHROUD_POST[1] / STUD - 0.5)) for s in (1, -1)} | {(SHROUD_POST[0], -5)}
    # the rowers, placed on a copy with every oar out and the rig up; an oar no rower can reach stays in (its port
    # bare); they are laid once the deck is down with their chests' cells bare
    cells = deck_cells(m, info['keel_end'])
    fish = {(x, z) for x in range(-5, 5) for z in range(-2, 2)}
    g = copy.deepcopy(m)
    looms = oars(g)['looms']
    ship_rig(g, ls.SAIL_STRIPES[stripes])
    stand = [((x * STUD, (DECK_Y + 1) * PLATE, z * STUD), ((x + 1) * STUD, (DECK_Y + 16) * PLATE, (z + 1) * STUD))
             for x, z in crew_cells()]                     # where the lookout and the helmsman stand, to a head over
    # A seat beside a seam is tried no more: the rower takes his next best. One with no other seat ships his oar,
    # and so does his twin across the ship (the two sides row alike). The two at the shrouds (x -100) sit where
    # their loom puts them, a horned helmet's width from the shroud posts, with nothing between at their height.
    avoid: dict = {}
    row, bad = rowers(g, looms, stand, cells - fish, avoid), []
    for _ in range(ROWER_SEAM_TRIES):
        bad = rower_seams(g, row['plan'])
        if not bad:
            break
        for port, key in bad:
            avoid.setdefault(port, set()).add(key)
        trial = rowers(g, looms, stand, cells - fish, avoid)
        had = {lm['port'] for _, _, lm, _ in row['plan']}
        for port in had - {lm['port'] for _, _, lm, _ in trial['plan']}:
            for twin in (port, (port[0], port[1], -port[2])):
                avoid.setdefault(twin, set()).add(NO_SEAT)
        row = rowers(g, looms, stand, cells - fish, avoid)
    info['rower_seams'] = bad
    # the skirting round the strakes' backs over the floor (vikingfloor), clear of the rig, the oars, the crew, the
    # shroud posts and each rower: his figure, his chest's lid and the inboard row its body stands on either way
    # (`sea_chests` stands it there alone where the skirting takes the outboard row)
    clear = []
    for chest, parts, loom, key in row['plan']:
        clear += [lib2.box_of(q[0], q[3], q[2]) for q in parts]
        zc, seat, sx, half = key
        zs = ((zc - STUD) // STUD, zc // STUD) if loom['side'] > 0 else (-zc // STUD - 1, -zc // STUD)
        zin = min(zs, key=lambda z: abs(z + 0.5))
        x0, x1 = (sx - 1) * STUD, (sx + 2) * STUD
        clear += [((x0, (ls.CHEST_TOP - 1) * PLATE, min(zs) * STUD), (x1, 200.0, (max(zs) + 1) * STUD)),
                  ((x0, 0.0, zin * STUD), (x1, 200.0, (zin + 1) * STUD))]
    n0 = g.count()
    decks = {(x0, z) for x0, _ in ls.HALF_DECKS.values() for z in (-1, 0)}       # the half-decks' posts
    for job, (x, z, rot) in POSTS.items():                 # the crew from their feet up
        y0 = (ls.HALF_DECK_TOP - 1) * PLATE if job == 'lookout at the prow' else (DECK_Y + 1) * PLATE
        clear.append(((x * STUD, y0, z * STUD), ((x + 1 + (rot % 2 == 0)) * STUD, 400.0, (z + 1 + rot % 2) * STUD)))
    info['skirting'] = ls.skirting(g, wall_frames(), avoid=posts | decks, boxes=clear,
                                   joints=wall_frames(joints=True))
    # a rib under the board turned two-sided in g turns so in m, found by where it stands (oars() takes parts out
    # of g: its indices are not m's)
    two = {tuple(round(v, 2) for v in p['origin']) for p in g.parts[:n0]
           if p['note'] == 'rib' and p['part'] == '47905'}
    for p in m.parts:
        if p['note'] == 'rib' and p['part'] == '87087' and tuple(round(v, 2) for v in p['origin']) in two:
            p['part'] = '47905'
            p['lo'], p['hi'] = lib2.box_of('47905', p['M'], p['origin'])
    for p in g.parts[n0:]:
        m.add_at(p['part'], p['colour'], p['origin'], p['M'], p['note'], check=False)
    row = ls.sea_chests(g, row, cells - fish)
    info['oars'] = oars(m, skip={lm['port'] for lm in looms} - {lm['port'] for _, _, lm, _ in row['plan']})
    keep = crew_cells() | info['oars']['cells'] | fish | row['cells']
    tall = crew_cells() | posts | info['oars']['cells'] | row['cells']     # what rises: gear a stud clear (no seam)
    taken = keep | {(x + a, z + b) for x, z in tall for a in (-1, 0, 1) for b in (-1, 0, 1)}
    taken |= set().union(set(), *row['figures'])
    spots = ls.cargo_spots(m, cells, taken)
    keep |= {c for s in spots for c in s[6]}
    bare = {(SHROUD_POST[0], math.floor(s * SHROUD_POST[1] / STUD - 0.5)) for s in (1, -1)}   # the posts' own
    info['deck'] = ls.ship_floor(m, info['keel_end'], keep, bare=bare)
    info['rig'] = ship_rig(m, ls.SAIL_STRIPES[stripes])
    info['rowers'] = lay_rowers(m, row['plan'])
    info['rowers_missed'] = row['missed']
    info['crew'] = crew(m)
    info['gear'] = gear(m, spots)
    # the steering oar: on the starboard quarter, the first cells clear of the hull at the waterline
    xq = STEER_X
    zq = min(z for z in range(0, 12) if {(xq, z), (xq + 1, z), (xq, z + 1), (xq + 1, z + 1)} <=
             free_cells(m, {(xq + a, z + b) for a in (0, 1) for b in (0, 1)}, 0.5, 200.0))
    info['steer'] = steering_oar(m, xq, zq)
    info['half_decks'] = ls.end_decks(m)
    info['stem_decks'] = ls.stem_decks(m)
    info['rail_caps'] = ls.rail_caps(m)
    # the oars' bursts are kept too, not read as hull: the white streaks and the light blue the sea lays along a hull
    # ringed each one ("square-cornered rings round the oar splashes", "road markings": viking5's two critics)
    splash = {(math.floor(p['lo'][0] / STUD + 0.01), math.floor(p['lo'][2] / STUD + 0.01)) for p in m.parts
              if p['note'] == 'oar splash'}
    info['sea'] = sea(m, rng, keep={(xq + a, zq + b) for a in (0, 1) for b in (0, 1)} | splash)
    info['merged'], moved = merge_hidden(m)
    for d, keys in ((info['steer'], ('turntable', 'moving')), (info['rig'], ('pivot', 'yard_parts'))):
        for k in keys:                                 # the motions' parts, by their places in the new order
            d[k] = [moved[i] for i in d[k]] if isinstance(d[k], list) else moved[d[k]]
    info['problems'] += m.problems
    return m, info


# -- the pieces no camera sees ---------------------------------------------------------------------------------------
# The Ideas pack holds 5,000 pieces at most. Some of the model's are shut in on every side: the rock's core bricks
# under its next course and inside its slopes, laid cell by cell in the rock's mixed colours (lib2.fill: mostly 1 x 2
# bricks), and the bursts' first plates under their second. Once the whole model stands, each such piece whose every
# cell has a part's foot on it and whose every side, at each of its plates, has a part against it that fills the cell
# to its top (a square part lying flat; of the rock's slopes only the cells under their studs: a slope's low end, a
# cheese slope's side, showed a core brick's side in the pack's renders) is taken out, and the cells of those of one
# course are laid again biggest first in one colour. The outside of what they fill is the same, so no camera sees
# the change (vikingnotch: the renders of the pack's framings before and after). Laid after everything, so no draw
# of the model's randomness moves. (what, its parts, the table, the colour)
HIDDEN = (('rock core', lambda p: p['note'].startswith('rock ') and p['note'].endswith(' core'), lib2.BRICKS_ALL,
           lib2.DBG),
          ('burst foot', lambda p: p['note'] == 'oar splash' and p['part'] == UNDER[0][0] and
           abs(p['lo'][1]) < 0.5, lib2.PLATES_ALL, UNDER[0][1]))
_SQUARE: set = set()      # the square parts (`_flat_square`), filled on first use (UNDER_TILES comes later)


def _plates_of(p: dict) -> range:
    return range(math.floor((p['lo'][1] + 0.5) / PLATE), math.ceil((p['hi'][1] - 0.5) / PLATE))


def _cells_of(p: dict) -> set:
    return {(x, z) for x in range(math.floor((p['lo'][0] + 1) / STUD), math.floor((p['hi'][0] - 1) / STUD) + 1)
            for z in range(math.floor((p['lo'][2] + 1) / STUD), math.floor((p['hi'][2] - 1) / STUD) + 1)}


def _flat_square(p: dict) -> bool:
    if not _SQUARE:
        _SQUARE.update(r[2] for t in (lib2.PLATES_ALL, lib2.BRICKS_ALL, lib2.TILES_ALL, UNDER_TILES) for r in t)
    return p['part'] in _SQUARE and abs(p['M'][1][1]) == 1


def _rock(p: dict) -> bool:
    return p['note'].startswith('rock ') and p['note'] != 'rock moss'


def hidden_pieces(m: Model) -> dict:
    """HIDDEN's pieces shut in (above): {what: {(note, plate, plates): [index in m.parts]}}."""
    foot, full = defaultdict(set), defaultdict(set)    # plate -> cells a part's foot covers / a part fills to its top
    for p in m.parts:
        square, ys = _flat_square(p), list(_plates_of(p))
        if not ys or not (square or _rock(p)):
            continue
        cells = _cells_of(p)
        foot[ys[0]] |= cells
        if not square:                                 # a slope fills only the cells under its studs to its top
            cells &= {(math.floor((p['origin'][0] + w[0]) / STUD), math.floor((p['origin'][2] + w[2]) / STUD))
                      for w in (lib2.apply(p['M'], q) for q in _stud_points(p['part'] + '.dat'))}
        for y in ys:
            full[y] |= cells
    out = {}
    for what, pick, _table, _colour in HIDDEN:
        course = defaultdict(list)
        for i, p in enumerate(m.parts):
            if not pick(p) or not _flat_square(p):
                continue
            cells, ys = _cells_of(p), list(_plates_of(p))
            ring = {(c[0] + a, c[1] + b) for c in cells for a, b in lib2.NB4} - cells
            if cells <= foot[ys[-1] + 1] and all(ring <= full[y] for y in ys):
                course[(p['note'], ys[0], len(ys))].append(i)
        out[what] = dict(course)
    return out


class _Mirrored(Model):
    """Lays what it is given mirrored across x = 0 into another model: a cell (x, z) at (-1 - x, z)."""

    def __init__(self, into: Model):
        super().__init__('mirrored')
        self.into = into

    def add(self, part: str, colour: int, x: float, y: float, z: float, rot: int = 0, note: str = '',
            check: bool = True) -> int:
        lo, hi = lib2.box_of(part, lib2.rot_y(rot), (0.0, 0.0, 0.0))
        return self.into.add(part, colour, -x - round((hi[0] - lo[0]) / STUD), y, z, rot, note=note, check=check)


MERGE_WAYS = (('x', False), ('z', False), ('x', True), ('z', True))    # (biggest_first's along, mirrored)


def merge_hidden(m: Model) -> tuple:
    """The pieces `hidden_pieces` finds taken out, and each course's cells laid again biggest first
    (`biggest_first`) where the first of them stood in m's order, course by course from the ground up, each the
    first of MERGE_WAYS that leaves no seam (`signalbox.seams`: the rock's courses laid alike, all big bricks, stood
    12 plates of joints in one line), else in its own pieces. Returns ({what: (pieces before, after)}, {index in m
    before: index after} of the parts kept)."""
    import signalbox
    found = hidden_pieces(m)
    courses = sorted(((what, y, note, idx, table, colour) for what, _pick, table, colour in HIDDEN
                      for (note, y, _h), idx in found[what].items()), key=lambda c: (c[1], c[2]))

    def laid(chosen: list) -> list:
        put, gone = {}, set()
        for idx, t in chosen:
            put[min(idx)] = t.parts
            gone |= set(idx)
        parts = []
        for i, p in enumerate(m.parts):
            parts += put.get(i, [])
            if i not in gone:
                parts.append(p)
        return parts

    chosen, out = [], {what: (0, 0) for what, *_ in HIDDEN}
    for what, y, note, idx, table, colour in courses:
        cells = set().union(*(_cells_of(m.parts[i]) for i in idx))
        for along, mirrored in MERGE_WAYS:
            t = Model('merged')
            biggest_first(_Mirrored(t) if mirrored else t, {(-1 - x, z) for x, z in cells} if mirrored else cells,
                          y, {}, colour, note, along=along, table=table)
            if len(t.parts) >= len(idx) or t.problems:
                continue
            trial = Model('seams')
            trial.parts = laid(chosen + [(idx, t)])
            if not signalbox.seams(trial):
                chosen.append((idx, t))
                out[what] = (out[what][0] + len(idx), out[what][1] + len(t.parts))
                break
    parts = laid(chosen)
    at = {id(p): j for j, p in enumerate(parts)}
    moved = {i: at[id(p)] for i, p in enumerate(m.parts) if id(p) in at}
    m.parts = parts
    m._grid = defaultdict(list)                        # its index by place, of the new order
    for i, p in enumerate(m.parts):
        if not p['grouped']:
            for key in m._keys(p['lo'], p['hi']):
                m._grid[key].append(i)
    return out, moved


STEER_X = -21
# The strakes in bands, stem to sternpost: the hull was "one brown mass" (viking3's critics) and still "plainer hull"
# with one dark strake under the shields, where they hid it (viking4's rank). Each strake laps 8 LDU proud of the one
# under it; in turns of colour the laps read as long lines sweeping up into the posts. From the water up: strake 1
# reddish brown, strake 2 dark brown (RUBBING), strake 3 dark tan (CARVED: the carved band under the shield rack, seen
# between the shields where the oars run out and the whole way up the bow and the stern), the sheer strake reddish
# brown. A piece not made in its strake's colour (two 4 x 2 wedge wings and the 2-wide plates behind the faces, in
# dark brown) stays reddish brown.
RUBBING = 2
DARK_BROWN = 308
BAND_STRAKE, CARVED = 3, lib2.DARK_TAN


def rubbing_strake(m: Model, strake: int = RUBBING, colour: int = DARK_BROWN) -> int:
    """The strake's pieces (its rows, its face, its laps, its scarfs' laps) in colour where it is made in it, and
    with the defaults the band's (BAND_STRAKE) in CARVED. Returns how many."""
    n = 0
    for s, c in [(strake, colour)] + ([(BAND_STRAKE, CARVED)] if (strake, colour) == (RUBBING, DARK_BROWN) else []):
        notes = {f'strake {s}', f'strake {s} face', f'strake {s} lap', f'strake {s} face scarf lap'}
        for p in m.parts:
            if p['note'] in notes and lib2.made_in(p['part'], c):
                p['colour'] = c
                n += 1
    return n


# -- the sea -------------------------------------------------------------------------------------------------------
# viking5s: the setting. The judges read the old sea as "a sea of pixel stairs" round "a lone ship", and the base's
# oval as a staircase of black plates. Now (`fjord`): the base is two rectangles (the sea's and, at one end, the
# headland's lobe), every convex corner rounded at 4 studs by round-corner plates (30565, 6003, alternating so each
# ties the layer under it) and, on top, four nested quarter rings (25269, 27925, 79393 and the black frame's 27507);
# a flush black frame of tiles all round. The water's top is tiles whose every patch has its convex corners rounded
# (a quarter round tile turned out, the plate under its cut the neighbour's colour: `_surface`), so no edge between
# two blues steps in squares. Swells cross the sea from the rim toward the hull (`_swells`): long curving bands, a
# white cap over medium azure on the lee, dark azure and blue behind, on dark blue troughs. The ship's own white
# water follows her line: foam along the hull, thickest at the bow, the bow wave's two arms spreading at the Kelvin
# angle (19.5 degrees), and the wake astern; white surf round the headland's foot and the stage's posts.
KELVIN = math.tan(math.radians(19.5))
TROUGH, SWELL, FACE, LEE, CAP = lib2.DARK_BLUE, lib2.BLUE, lib2.DARK_AZURE, lib2.MEDIUM_AZURE, lib2.WHITE
# quarter rings, inner radius 0 to 3 studs, and each one's centre from its origin at rot 0 (lib2's frame; each lies
# in the +x +z quadrant from its centre: their LDraw geometry, viking4's nape)
RINGS = ('25269', '27925', '79393', '27507')
RING_CENTRE = {'25269': (-10.0, -10.0), '27925': (-10.0, -10.0), '79393': (0.0, 0.0), '27507': (0.0, 0.0)}
CORNER_RINGS = (TROUGH, TROUGH, SWELL, None)           # None: the frame's colour (RIM)


def ring(m: Model, part: str, colour: int, centre: tuple, quad: tuple, y: int, note: str) -> int:
    """A quarter ring of RINGS round centre (x, z in LDU, a lattice point), lying in quadrant quad (dx, dz) from
    it, its foot on the top at y plates. (Nested rings' boxes overlap by design: the audit judges their shapes.)"""
    r = next(r for r in range(4) if tuple(round(v) for v in lib2.apply(lib2.rot_y(r), (1, 0, 1))[::2]) == quad)
    c = lib2.apply(lib2.rot_y(r), (RING_CENTRE[part][0], 0.0, RING_CENTRE[part][1]))
    return m.add_at(part, colour, (centre[0] - c[0], y * PLATE - lib2.body(part)[1], centre[1] - c[2]),
                    lib2.rot_y(r), note, check=False)


# The bow wave: where the stem cuts the water it piles against the strakes and falls away, a crest of white curved
# slopes each side, the high end against the hull (a stud out where the flare hangs over the water), longest at the
# cutwater (4 studs, then 3, then 2 as the hull widens aft); spray beyond each crest and ahead of the stem: a white
# plate and on it a trans clear splash or round plate, or a white swirl or petals. A curved slope stands its
# high end toward its own -z (its geometry).
CREST = {4: '61678', 3: '50950', 2: '11477'}
# the base's bottom layer: lib2's plates and the big ones it lacks (6 x 14, 8 x 8), biggest first
BASE = sorted(lib2.PLATES_ALL + [(6, 14, '3456'), (8, 8, '41539')], key=lambda r: -r[0] * r[1])
BAND = [r for r in lib2.PLATES_ALL if r[0] <= 2]                # the rim's band: 2-wide plates along it
RIM = lib2.BLACK                                                # the base and its frame
SURF, SURF_SEED = 0.65, 41   # how much of the rock's foot is white (in 2 x 2 runs), and its draw's own seed
# the top's pieces whose cut lays the plate under them bare (`_surface`: a lone cell's round tile, a corner's quarter)
SEA_CUTS = ('98138', '25269')
# the tiles under the hull's foot, biggest first: (z, x studs at rot 0, part), as lib2.PLATES_ALL
UNDER_TILES = [(4, 4, '1751'), (2, 6, '69729'), (2, 4, '87079'), (1, 8, '4162'), (2, 3, '26603'), (1, 6, '6636'),
               (2, 2, '3068b'), (1, 4, '2431'), (1, 3, '63864'), (1, 2, '3069b'), (1, 1, '3070b')]
RIM_TILES = [r for r in UNDER_TILES if r[0] == 1]                # the frame's top, a stud wide
# a corner-round piece's round corner at rot 0, (x, z) signs in lib2's frame (dev/corner.py on its geometry)
ROUND = {'25269': (1, 1), '30565': (1, 1), '6003': (1, 1)}


def round_rot(part: str, outs: list) -> int:
    """The quarter turn that puts part's round corner toward the two outward sides outs [(dx, 0), (0, dz)]."""
    want = (sum(o[0] for o in outs), sum(o[1] for o in outs))
    sx, sz = ROUND[part]
    for r in range(4):
        v = lib2.apply(lib2.rot_y(r), (sx, 0, sz))
        if (round(v[0]), round(v[2])) == want:
            return r
    return 0
# (critic round 2, both: the trans clear cones stood up off the bow wave like ice; the spray lies low)
SPRAY = (('33291', 47), ('15470', 15), ('24866', 15), ('6141', 47))


def _trough(m: Model, hullc: set, x0: int, step: int, note: str) -> None:
    """A white floor a plate under the water's top in the hull's edge cells at an end, where the stem's skin leaves
    them open at the water (`bow_wave`'s trough): from x0 six columns inward (step -1 at the bow, +1 at the stern)."""
    trough = {s: [] for s in (1, -1)}
    for d in range(6):
        x = x0 + step * d
        zs = [c[1] for c in hullc if c[0] == x]
        for s in (1, -1):
            if zs and free_cells(m, {(x, max(zs) if s > 0 else min(zs))}, 0.0, 2 * PLATE):
                trough[s].append((x, max(zs) if s > 0 else min(zs)))
    for s, cs in trough.items():
        for z in sorted({c[1] for c in cs}):
            for seg in lib2._segments(sorted(c[0] for c in cs if c[1] == z)):
                at, left = seg[0], len(seg)
                while left:
                    k = max(n for n in lib2.TILE1 if n <= left and n in lib2.PLATE1)
                    m.add(lib2.PLATE1[k], lib2.WHITE, at, 0, z, 0, note=note)
                    m.add(lib2.TILE1[k], lib2.WHITE, at, 1, z, 0, note=note)
                    at, left = at + k, left - k


def stern_trough(m: Model, hullc: set, stern: int) -> None:
    """The bow's trough at the stern too: there the base showed beside the stern post's foot under its skin, dark,
    from every view from aft (vikingfloor v5's rays: 700 a side); the wake starts white at the post."""
    _trough(m, hullc, stern, 1, 'sea trough')


def bow_wave(m: Model, hullc: set, free: set, bow: int, rng: random.Random) -> set:
    """The bow wave on the water's top layer (y 2) over free cells; returns the cells it took. Under its crests'
    inner edge, in the hull's edge cells the stem's skin leaves open at the water (it narrows to the cutwater, 14 LDU
    in from the cell's side), a white floor a plate under the water's top: there b22 showed the dark base, a seam
    between the white wedge and the hull (the lead)."""
    took, spray = set(), []
    _trough(m, hullc, bow, -1, 'bow wave trough')
    # the cutwater, a 6 x 1 curved slope stood on end, is 12.6 LDU thick at the water (its curve flares forward
    # higher up) though its box is 24: in the bow's own cells, past it, the water's three layers run on, white, up
    # to it, and close the pit the box left there (a dark hole between the crests, b22's hero). check=False: the
    # box's overlap is not one; the audit tests the shapes.
    zs = sorted(c[1] for c in hullc if c[0] == bow)
    lo, hi = (bow * STUD, 0.0, zs[0] * STUD), ((bow + 1) * STUD, 3 * PLATE, (zs[-1] + 1) * STUD)
    others = [p for p in m.parts if p['note'] != 'stem cutwater'
              and all(min(hi[i], p['hi'][i]) - max(lo[i], p['lo'][i]) > 0.5 for i in range(3))]
    if len(zs) == 2 and zs[1] == zs[0] + 1 and not others:
        for y, part in ((0, '3023b'), (1, '3023b'), (2, '3069b')):
            m.add(part, lib2.WHITE, bow, y, zs[0], 1, note='bow wave foot', check=False)
    for d in range(6):
        x = bow - d
        zs = [c[1] for c in hullc if c[0] == x]
        if not zs:
            continue
        n = 4 if d <= 1 else 3 if d <= 3 else 2
        for s in (1, -1):
            edge = max(zs) if s > 0 else min(zs)
            for k0 in (1, 2):
                run = {(x, edge + s * (k0 + k)) for k in range(n)}
                if not run <= free - took or free_cells(m, run, 2 * PLATE + 0.5, 5 * PLATE - 0.5) != run:
                    continue
                rot = 0 if s > 0 else 2
                ox, oz, cells = seat(CREST[n], rot, x, min(c[1] for c in run))
                if cells != run:
                    continue
                lay(m, CREST[n], lib2.WHITE, ox, 2, oz, rot, 'bow wave')
                took |= run
                spray.append((x, edge + s * (k0 + n)))
                break
    spray += [(bow + 1, z) for z in (-1, 0)]          # (one column: a second stood a 6-plate seam at its line)
    k = 0
    for c in spray:
        if c not in free or c in took:
            continue
        for j in range(len(SPRAY)):                 # the next in turn that fits (a splash's tabs reach round it)
            part, colour = SPRAY[(k + j) % len(SPRAY)]
            rot = rng.randrange(4)
            ox, oz, cells = seat(part, rot, *c)
            if (ox // STUD, oz // STUD) != c or free_cells(m, cells, 3 * PLATE + 0.5, 4 * PLATE - 0.5) != cells:
                continue
            m.add('3024', lib2.WHITE, c[0], 2, c[1], note='bow wave spray')
            lay(m, part, colour, ox, 3, oz, rot, 'bow wave spray')
            took.add(c)
            k += j + 1
            break
    return took


def _bare_cells(m: Model, cells) -> set:
    """The cells whose stud on the base's top (y 0) would stand in a part with no hole for it: anything there not
    upright and square to the lattice (an upright plate, brick or tile takes the stud)."""
    out = set()
    for p in m.parts:
        if p['lo'][1] > 4 or p['hi'][1] < 0.5:
            continue
        M = p['M']
        on = all(abs(p['lo'][i] / STUD - round(p['lo'][i] / STUD)) < 0.02 for i in (0, 2))
        if M[1][1] == 1 and all(abs(v) in (0, 1) for row in M for v in row) and on:
            continue                    # (off the lattice: the stem's foot, half a stud over, stands on the studs)
        for x in range(math.floor(p['lo'][0] / STUD), math.floor((p['hi'][0] - 0.01) / STUD) + 1):
            for z in range(math.floor(p['lo'][2] / STUD), math.floor((p['hi'][2] - 0.01) / STUD) + 1):
                cx, cz = x * STUD + 10, z * STUD + 10
                pts = [(cx + a, y, cz + b) for a in (-5, 0, 5) for b in (-5, 0, 5) for y in (1.0, 3.0)]
                if (x, z) in cells and _obb_hit(p, pts):
                    out.add((x, z))
    return out


def _surface(m: Model, colour: dict, y: int, rng: random.Random) -> dict:
    """The water's top over colour's cells (cell -> colour): each convex corner of a patch a quarter round tile
    turned out (the plate under its cut shows: it takes the neighbour's colour), a lone cell a round tile, the rest
    tiles in rows. Returns the colour the plate under each cell should be."""
    under = dict(colour)
    rest = set(colour)
    for c in sorted(colour):
        a = colour[c]
        near = {d: colour.get((c[0] + d[0], c[1] + d[1])) for d in lib2.NB4}
        if all(v is not None and v != a for v in near.values()):
            m.add('98138', a, c[0], y, c[1], 0, note='sea')                  # a lone cell: a round tile
            under[c] = near[(1, 0)]
            rest.discard(c)
            continue
        for dx, dz in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            q = [(c[0] + dx, c[1]), (c[0], c[1] + dz), (c[0] + dx, c[1] + dz)]
            if all(colour.get(n) not in (None, a) for n in q):
                m.add('25269', a, c[0], y, c[1], round_rot('25269', [(dx, 0), (0, dz)]), note='sea')
                under[c] = colour[q[0]]
                rest.discard(c)
                break
    for col in sorted({colour[c] for c in rest}):
        # each patch in the biggest tiles that fit, wide ones where it is two studs or more across, long sides along
        # the ship (in rows of 1-wide tiles, their joints kept off the row beside's, it took 74 more: the lead,
        # vikingrest, the figures and the deck need the room)
        biggest_first(m, {c for c in rest if colour[c] == col}, y, {}, col, 'sea', along='x', table=UNDER_TILES)
    return under


def _swells(rng: random.Random, top: set, dist, x0: int, x1: int) -> dict:
    """Swell crests crossing the sea on a slant, every 10 to 14 studs: one swell running under the ship, so a crest
    on one side goes on along the same line on the other; each a gentle curve (its slant and bend its own), medium
    azure with a white cap on one or two short stretches, dark azure and then blue behind it (astern: the swell runs
    with the wind, toward the bow), on the dark blue troughs. Each stops three studs from the hull. (The first
    draw, a sine across each side, read as zigzag lightning, and white along every crest as stripes: viking5s's
    first small render, 12-30.) Returns cell -> colour."""
    out = {}
    X = x0 + rng.randrange(0, 6)
    while X < x1 + 8:
        slant, bend = rng.uniform(0.15, 0.35), rng.uniform(-0.02, 0.02)
        for s in (1, -1):
            caps = {rng.randrange(0, 5), rng.randrange(6, 11)}       # where the white stretches start
            line = []
            for t in range(18):
                z = (13 if s > 0 else -14) - s * t
                c = (X + round(slant * z + bend * z * z), z)
                if c not in top or dist(c) < 3:
                    break
                line.append(c)
            for t, (x, z) in enumerate(line):
                out[(x, z)] = CAP if any(0 <= t - k < 2 for k in caps) else LEE     # (3 long: viking5's critics)
                for k, col in ((1, FACE), (2, SWELL), (3, SWELL)):
                    q = (x - k, z)
                    if q in top and dist(q) >= 3 and q not in out:
                        out[q] = col
        X += rng.randrange(10, 15)
    return out


def splash_cells(m: Model) -> set:
    """The cells of the oars' bursts (their columns stand plates at the water's layers)."""
    return {(math.floor(p['lo'][0] / STUD + 0.01), math.floor(p['lo'][2] / STUD + 0.01)) for p in m.parts
            if p['note'] == 'oar splash'}


def biggest_first(m: Model, cells: set, y: int, want: dict, colour: int, note: str, along: str = 'x',
                  table: list | None = None) -> int:
    """Cover cells at y plates with plates biggest first over the whole set (lib2.fill lays the biggest that fits
    at each cell in turn, so a field with holes in it came out in small plates): each size, both ways round (long
    side along `along` first), at every place it fits, scanning x then z. want: the colour a cell must show (a cell
    not in it takes any); a plate holds cells wanting one colour at most, and is made in it (else colour). table:
    (z, x studs at rot 0, part) biggest first, lib2.PLATES_ALL when None. Returns how many."""
    left = set(cells)
    n = 0
    for (a, b, part) in table or lib2.PLATES_ALL:
        turns = ((b, a, 0), (a, b, 1)) if along == 'x' else ((a, b, 1), (b, a, 0))
        for (w, d, rot) in turns if a != b else ((a, b, 0),):
            for (x, z) in sorted(left):
                if (x, z) not in left:
                    continue
                cc = [(x + i, z + k) for i in range(w) for k in range(d)]
                if not all(q in left for q in cc):
                    continue
                cols = {want[q] for q in cc if q in want}
                c = cols.pop() if len(cols) == 1 else colour if not cols else None
                if c is None or not lib2.made_in(part, c):
                    continue
                m.add(part, c, x, y, z, rot, note=note)
                left -= set(cc)
                n += 1
    return n


def sea(m: Model, rng: random.Random, keep: frozenset | set = frozenset()) -> dict:
    """The base and the water round what stands on it (cells clear of m from the ground to the water's top, less
    keep), and the headland at its end (fjord). Returns counts and the cell sets."""
    pl = fjord.plan()
    cells = pl['cells']
    land = set(pl['H']) | pl['posts']
    ring0, ring1 = lib2.edge_rings(cells)
    free = free_cells(m, cells, 0.5, 3 * PLATE - 0.5) - set(keep) - land
    water, todo = set(), [c for c in ring0 if c in free]         # reached from the rim: not the bilge in the hull
    while todo:
        c = todo.pop()
        if c in water or c not in free:
            continue
        water.add(c)
        todo += [(c[0] + a, c[1] + b) for a, b in lib2.NB4]
    hullc = cells - water - set(keep) - land
    out = {'cells': len(cells), 'hull': hullc, 'bilge': len(free - water), 'land': land}
    # the rounded corners: a 4 x 4 round-corner plate, then a 6 x 6 (its round the same) over it and the plates
    # beside it, so each ties the layer under it; where the corner is all water, a 4 x 4 at each of the water's two
    # layers and on top four nested quarter rings, the outer one the frame's
    rounds = pl['rounds']
    under4 = set().union(*(r[0] - {r[3]} for r in rounds))
    under6 = set()
    wet4 = set()
    for r in rounds:
        (x, z), (dx, dz) = r[3], r[2]
        rot = round_rot('30565', [(dx, 0), (0, dz)])
        m.add('30565', RIM, min(x, x - dx * 3), -2, min(z, z - dz * 3), rot, note='sea base')
        m.add('6003', RIM, min(x, x - dx * 5), -1, min(z, z - dz * 5), rot, note='sea base')
        under6 |= {(x - dx * i, z - dz * k) for i in range(6) for k in range(6)} - {r[3]}
        if r[0] - {r[3]} <= water:
            for y in (0, 1):
                m.add('30565', RIM, min(x, x - dx * 3), y, min(z, z - dz * 3), rot, note='sea rim')
            for part, col in zip(RINGS, CORNER_RINGS):
                ring(m, part, RIM if col is None else col, r[1], r[2], 2, 'sea rim' if col is None else 'sea')
            wet4 |= r[0] - {r[3]}
    # the base: two layers of plates, crossing; black at the rim, dark blue under the water. Where the hull's foot
    # stands on the base with no hole for a stud (a strake on its edge, a turned joint link, a tile on its side) the
    # top layer is tiles: a stud there ran 4 LDU into it, or seated a turned plate 2.9 LDU off (the audit). The top
    # layer's rim is a band two studs deep of 2-wide plates laid along it, so each runs on under the water and holds
    # the big plates under it to their neighbours.
    bare = _bare_cells(m, cells)
    band = (ring0 | ring1) - bare - under6
    lib2.fill(m, cells - under4, -2, RIM, rng, kind='plate', note='sea base', along='z', table=BASE)
    lib2.fill(m, band, -1, RIM, rng, kind='plate', note='sea rim', along='x', table=BAND)
    # (the two dark blue layers under the water are hidden: laid biggest first, they take half the plates). At the
    # stem's foot the water's top stops short of the cutwater (a part there stood in it): the base shows, a dark pit
    # beside the white bow wave (b22's hero, the lead: "a seam against the hull"), so it is white there
    xs_h = [c[0] for c in hullc]
    pit = {c for c in hullc if c[0] >= max(xs_h) - 1} if xs_h else set()
    # and under the hood ends (drakkar's SKIN_HOOD): strake 1's plank, turned 16 degrees, stops 6 LDU short of the
    # stem's skin at the water, a notch from the ground up no part fits; its floor is the base, dark (vikingfloor v5)
    hood_x = {math.floor((p['lo'][0] + p['hi'][0]) / 2 / STUD) for p in m.parts if p['note'] == 'stem skin hood'}
    pit |= {c for c in hullc if c[0] in hood_x}
    biggest_first(m, cells - band - bare - under6, -1, dict.fromkeys(pit, lib2.WHITE), lib2.DARK_BLUE, 'sea base',
                  along='x')
    # (under the hull too: lib2.fill's tiles, 2 x 4 at most, laid cell by cell, took 62)
    biggest_first(m, bare - ring0, -1, dict.fromkeys(pit, lib2.WHITE), lib2.DARK_BLUE, 'sea base under the hull',
                  along='x', table=UNDER_TILES)
    out['bare'] = bare
    frame = (ring0 & water) - wet4
    inner = water - ring0 - wet4
    lib2.fill(m, frame, 0, RIM, rng, kind='plate', note='sea rim', along='x')
    # the pit's walls, the sides of the water's two plates round it, face the Hero's camera across it: white there
    # too (its floor lies in the stem's shadow; the walls read as the dark patch, a tinted render showed)
    walls = {c for c in inner if any((c[0] + a, c[1] + b) in pit for a in (-1, 0, 1) for b in (-1, 0, 1))}
    biggest_first(m, inner, 0, dict.fromkeys(walls, lib2.WHITE), lib2.DARK_BLUE, 'sea bed', along='z')
    # white water: the bow wave's crests and spray first, against the hull at the cutwater
    bow, stern = (max(xs_h), min(xs_h)) if xs_h else (None, None)
    crest = bow_wave(m, hullc, inner, bow, rng) if xs_h else set()
    if xs_h:
        stern_trough(m, hullc, stern)
    top = inner - crest

    def dist(c):                    # studs to the nearest hull cell (Chebyshev), from 0 inside to 8 and over
        return next((r for r in range(9) if any((c[0] + a, c[1] + b) in hullc for a in range(-r, r + 1)
                                                for b in range(-r, r + 1))), 9)
    by = {c: dist(c) for c in top}
    colour = {c: SWELL if by[c] <= 2 else TROUGH for c in top}
    colour.update(_swells(rng, top, lambda c: by.get(c, 0), fjord.MAIN[0], fjord.MAIN[1]))
    # the ship's white water, in streaks three studs long (one draw each): along the hull, likelier toward the bow;
    # the bow wave's arms at the Kelvin angle; the wake astern, its middle medium azure
    streak: dict = {}

    def drawn(key, p):
        if key not in streak:
            streak[key] = rng.random() < p
        return streak[key]
    if xs_h:
        span = max(1, bow - stern)
        for c in sorted(top):
            t = (c[0] - stern) / span
            # (about half the white of viking5s's draw: both of viking5's critics, "cut the white by half or more:
            # a clean V at the bow, a thin line along the hull, a tapering wake")
            if by[c] == 1 and drawn(('hull', c[0] // 3, c[1] > 0), 0.25 + 0.45 * t):
                colour[c] = CAP
            elif by[c] == 2 and t > 0.6 and drawn(('lee', c[0] // 3, c[1] > 0), 0.8):
                colour[c] = LEE
            d = bow + 0.5 - (c[0] + 0.5)
            if d < 0:
                if abs(c[1] + 0.5) < 1.5 + 0.5 * -d and drawn(('ahead', c[0], c[1]), 0.35):
                    colour[c] = CAP                                     # the bow's own spray, ahead of the stem
                continue
            off = abs(c[1] + 0.5) - (1.0 + KELVIN * d)
            if abs(off) < 0.75 and by[c] >= 1 and drawn(('kelvin', c[0] // 3, c[1] > 0), max(0.15, 0.8 - 0.04 * d)):
                colour[c] = CAP
            elif 0.75 <= off < 1.75 and drawn(('arm', c[0] // 3, c[1] > 0), max(0.3, 0.9 - 0.02 * d)):
                colour[c] = LEE
            if c[0] < stern:
                w = 1.0 + 0.4 * (stern - c[0])
                if abs(c[1] + 0.5) < w:
                    colour[c] = LEE if abs(c[1] + 0.5) < w - 1.0 else CAP if drawn(('wake', c[0] // 3, c[1] > 0),
                                                                                    0.7) else FACE
    # surf round the stage's posts. Along the rock's foot (viking5 laid only the shallows' light blue: a white ring
    # read as snow on the pale rock; vikingrest, the lead: "wash the rocks' foot with white foam where the sea meets
    # them", the rock now darker): white in broken runs, the light blue between them and a stud further out, drawn
    # from a rng of its own, so the rest of the sea's draws, and its tiles, stay as they were
    rock = set(pl['H'])
    wash = random.Random(SURF_SEED)
    runs: dict = {}
    for c in sorted(top):
        near = min((max(abs(a), abs(b)) for a in range(-2, 3) for b in range(-2, 3)
                    if (c[0] + a, c[1] + b) in rock), default=None)
        if any((c[0] + a, c[1] + b) in pl['posts'] for a, b in lib2.NB4):
            colour[c] = CAP
        elif near == 1 and any((c[0] + a, c[1] + b) in rock for a, b in lib2.NB4):
            key = (c[0] // 2, c[1] // 2)
            if key not in runs:
                runs[key] = wash.random() < SURF
            colour[c] = CAP if runs[key] else LEE
        elif near is not None and near <= 2 and colour[c] != CAP:
            colour[c] = LEE
    out['white'] = sum(1 for v in colour.values() if v == CAP)
    n0 = len(m.parts)
    under = _surface(m, colour, 2, rng)
    # the plates under the top: a cell's colour shows only where a round tile's cut lays it bare, or at an edge of the
    # water (beside the hull, the rock, a burst, a corner's rings): there each keeps the colour `_surface` asks; every
    # other cell lies under a whole tile, so any colour does: the layer is laid in the biggest plates that fit, each
    # in the colour of the shown cells it covers, dark blue where it covers none (in the top's colours, patch by
    # patch, it took 651 plates; this lays 515)
    shown = {(round(p['lo'][0] / STUD), round(p['lo'][2] / STUD)) for p in m.parts[n0:] if p['part'] in SEA_CUTS}
    # (the frame, the corners' rings and the bursts' columns have plates of their own at this layer, side to side)
    open_side = hullc | land | set(keep) - splash_cells(m)
    shown |= {c for c in inner if any((c[0] + a, c[1] + b) in open_side for a in (-1, 0, 1) for b in (-1, 0, 1))}
    out['swell_shown'] = len(shown)
    want = {c: under.get(c, TROUGH) for c in shown & inner} | dict.fromkeys(walls, lib2.WHITE)
    out['swell'] = biggest_first(m, inner, 1, want, TROUGH, 'sea swell')
    lib2.fill(m, frame, 1, RIM, rng, kind='plate', note='sea rim', along='z')
    # (the frame's top in the longest tiles, each way round: rows along x left its ends a 1 x 1 a row)
    out['tiles'] = biggest_first(m, frame, 2, {}, RIM, 'sea rim', along='x', table=RIM_TILES)
    # the headland on its lobe
    out['headland'] = fjord.build(m, pl)
    return out


# -- the motions ---------------------------------------------------------------------------------------------------
# Each is one move a person makes, on a two-part turntable the app reads as a joint (docs/MOTIONS.md; a one-part
# turntable is one rigid part to it), written as mill.py writes them: the helmsman's Steer swings the steering oar
# and its tiller one way, the other and back; Brace the yard turns the yard and the whole sail on the mast head.
# Nothing joined to the hull also joins what turns (the shrouds go to the hounds under the turntable, the helmsman
# does not hold the tiller), or the turntable has nothing free to turn. Degrees in the app's sense: +d is yaw(-d).
STEER_DEG = 25.0
BRACE_DEG = 20.0


def motion_lines(m: Model, info: dict) -> list[str]:
    from mill import _ref
    num = lib2._num
    steer, brace = _ref(m, info['steer']['turntable']), _ref(m, info['rig']['pivot'])
    out = ['0 !BRICKWORKS MOTION "Steer" AFTER "" SECONDS 6',
           f'0 !BRICKWORKS MOTION_TRACK "Steer" 1 TURN AT 0 JOINT {steer}']
    out += [f'0 !BRICKWORKS MOTION_KEY "Steer" 1 {t} {num(d)} EASE'
            for t, d in ((0, 0), (1.5, STEER_DEG), (4.5, -STEER_DEG), (6, 0))]
    out += ['0 !BRICKWORKS MOTION "Brace the yard" AFTER "" SECONDS 4',
            f'0 !BRICKWORKS MOTION_TRACK "Brace the yard" 1 TURN AT 0 JOINT {brace}',
            '0 !BRICKWORKS MOTION_KEY "Brace the yard" 1 0 0 EASE',
            f'0 !BRICKWORKS MOTION_KEY "Brace the yard" 1 4 {num(BRACE_DEG)} EASE']
    return out


def sweeps(m: Model, info: dict) -> dict:
    """Where each turn meets what stays (mill.turn_sweep, a part's exact box every 2 degrees): {motion: hits}."""
    from mill import turn_sweep
    st, rig = info['steer'], info['rig']
    # a round part centred on the turn's axis sweeps only its own disc: its box's corners would meet the sea beside it
    c = m.parts[st['turntable']]['origin']
    # (and it turns with the oar: nothing of the oar's own is met by the rest of it, the blade's head beside the shaft)
    oar = {i for i in st['moving'] if i == st['turntable'] or not (
        m.parts[i]['part'] in ('18674', '3062b') and abs(m.parts[i]['origin'][0] - c[0]) < 0.5
        and abs(m.parts[i]['origin'][2] - c[2]) < 0.5)}
    axis = set(st['moving']) - oar
    return {'Steer +': turn_sweep(m, st['turntable'], oar, -STEER_DEG, ignore=axis),
            'Steer -': turn_sweep(m, st['turntable'], oar, STEER_DEG, ignore=axis),
            'Brace': turn_sweep(m, rig['pivot'], set(rig['yard_parts']) | {rig['pivot']}, -BRACE_DEG)}


def write(m: Model, info: dict, path, title: str = 'Running home on the wind') -> Path:
    """The ship turned to face the Hero (its bow toward -x), with its motions, as mill.write writes a model."""
    path = Path(path)
    hero = ls.turned(m, 180)
    head = [f'0 {title}', f'0 Name: {path.name}', '0 Author: BrickManBill', '0 !LDRAW_ORG Unofficial_Model']
    head += motion_lines(hero, info)
    path.write_text(ls.crew_text(path.name, head + [''] + hero.ldr_lines(), hero), encoding='utf-8')
    return path


if __name__ == '__main__':
    import signalbox
    out = Path(sys.argv[1] if len(sys.argv) > 1 else '.')
    out.mkdir(parents=True, exist_ok=True)
    m, info = ship()
    ls.write_ldr(m, out / 'ship.ldr')
    write(m, info, out / 'ship_hero.ldr')
    print('sweeps', {k: v[:2] for k, v in sweeps(m, info).items()})
    print('ship.ldr', m.count(), 'parts;', len(info['problems']), 'problems;', signalbox.seams(m)[:3], 'seams',
          'shroud off', [round(v, 2) for v in info['rig']['shroud_off']], 'steer', info['steer'])
    for p in info['problems'][:12]:
        print('  ', p)
