"""lifeboat: a coastal lifeboat station (showcase14): bargeboards that read as two shaped boards meeting under a
finial, walls that earn relief, and ground that lives, from the sea up to the boathouse doors.

showcase13's signal box (published FEATURED) was marked down by its own judges for two things, every round:
- **The bargeboards and finials were clumsy.** Each board was 2-wide tiles end to end (2 x 6, 2 x 4, 2 x 2) on
  brackets, a strip joint every few studs, and above it the verge trim (three plates and a tile) stood 28 LDU over
  the board's top, so from the side and the Hero the rake read as a stack of green strips whose ends stepped up at
  the apex. The finial stood on an arm, a block in the boards' V, because nothing at the apex could hold it.
- **A plain base**: a flat sheet of bright green.

What answers each here (TECHNIQUES.md, "A lifeboat station"):

- **The boards** (`boards`): the same brackets hung under each half's verge column (36841: nothing under the
  overhang shows), but on them a backing of 2-wide plates in the board's colour, the longest at the top, and on the
  backing an upper lane of long tiles (1 x 8 first) and a lower lane of quarter-round tiles in pairs whose round
  corners turn outward (lobes: a fretted board's scalloped edge) or plain tiles: one board 40 LDU deep, its face 20
  past the panel's edge, no joint across it but where a rake outruns a 1 x 8. The verge trim is one flat tile run
  level with the flat slates (lib2.hinged_roof's `verge_plates=0`), in the board's colour, rising only at the top
  row to the cap's height: above the board the roof's edge is 4 LDU of the same colour, not a stack. The eave end
  is a quarter-round 2 x 2 tile, held by the backing's second row (none under its curve).
- **The meeting**: the front half's backing runs to the apex, its top corner on the apex line (within 1 LDU at
  every depth 8-14: the mitred halves end their rows there); the back half's stops against the front's lower edge,
  a carpenter's butt joint.
- **The finial on the apex** (`finial`): on the front board's top cell a round plate flush with the tiles (round,
  so what stands on it may be square to the world and meet no tile turned 45 degrees round it), on it a tile with a
  clip (15712) turned so the clip stands upright on the apex line, and in the clip the foot of a 3L bar (87994) that
  runs up through two round bricks (each one's hollow stud a bore round it) under a cone. A real connection at the
  boards' meeting, nothing in the V; its round bricks straddle the board's face, so check_design's seam rule finds
  a part across the line beside it everywhere but over the clip's three plates.
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
import gable  # noqa: E402
import ridgegap  # noqa: E402
from lib2 import Model, STUD, PLATE, run  # noqa: E402

BOARD = lib2.WHITE
# a 1 x 1 down bracket placed by its cell: its upright (4 thick, then its side stud) stands past the cell's face
lib2.BODY['36841'] = (-10, -20, -10, 10, 0, 10)
TILE1_ALONG = {8: '4162', 6: '6636', 4: '2431', 3: '63864', 2: '3069b', 1: '3070b'}
PLATE2_ALONG = {12: '2445', 10: '3832', 8: '3034', 6: '3795', 4: '3020', 3: '3021', 2: '3022', 1: '3023b'}


def _split(n: int, sizes: tuple, first: int | None = None) -> list[int]:
    """n as a run of the sizes, longest first (the first piece `first` long when given)."""
    out = []
    if first and n:
        f = min(first, n)
        while f not in sizes:
            f -= 1
        out.append(f)
        n -= f
    while n > 0:
        s = next(s for s in sorted(sizes, reverse=True) if s <= n)
        out.append(s)
        n -= s
    return out


def _tip_point(p: tuple, a: float, pin: tuple) -> tuple:
    R = lib2._rx(a)
    w = lib2.apply(R, (p[0] - pin[0], p[1] - pin[1], p[2] - pin[2]))
    return (w[0] + pin[0], w[1] + pin[1], w[2] + pin[2])


def boards(m: Model, sv: dict, y: int, colour, rng: random.Random, apex: float, lower: str = 'tiles',
           backing=None, upper=None, bracket_step: int = 1) -> dict:
    """Bargeboards down both verges of both halves (module docstring), tipped with each half. lower: the board's
    lower lane, 'tiles' (a plain board) or 'scallop' (lobes of quarter-round tiles, the backing showing between
    them: in a darker colour they read as a fretted board's cut-outs). upper: the upper lane's colour where it is
    not the board's (hut.py's snow lying on the verge, white over a dark board). bracket_step: a bracket under every
    row the backing covers (1), or each piece's first and last rows and every bracket_step-th between (hut.py's 2:
    brackets no picture shows, in a scene held to 1100 parts). Returns {'brackets', 'plates', 'tiles',
    'bosses': [(world centre, side)], 'rows': {'front -x': rows, ...}}."""
    out = {'brackets': 0, 'plates': 0, 'tiles': 0, 'bosses': [], 'rows': {}}
    backing = colour if backing is None else backing
    x0, L, overhang, pin_y = sv['x0'], sv['L'], sv['overhang'], sv['pin_y']
    for front in (True, False):          # the front first: it runs to the apex, the back stops against it
        a, n, _raise, pz, row = sv['front' if front else 'back']
        yp = y + sv.get('panel_lift', {}).get('front' if front else 'back', 0)
        u = (yp + 3) * PLATE                         # the panel's underside, LDU, in the half's flat frame
        rows = list(range(row - (n - 1), row + overhang + 1)) if front else list(range(row - overhang, row + n))
        eave_first = sorted(rows, reverse=front)    # from the eave up the rake
        tip_a, pin = (a if front else -a), (0.0, pin_y, pz)
        for vx, side in ((x0, -1), (x0 + L - 1, 1)):
            face = '-x' if side < 0 else '+x'
            bx = vx * STUD - 12 if side < 0 else (vx + 1) * STUD + 4     # the backing's low x
            tx = vx * STUD - 20 if side < 0 else (vx + 1) * STUD + 12    # the tiles' low x

            def z_of(rs):
                return min(rs) * STUD

            def tipped(part, lowx, ylo, rs, spin, note, c=None):
                local = Model('board')
                c = c if c is not None else backing if 'backing' in note else colour
                local.add_face(part, c, face, (lowx, ylo, z_of(rs)), spin, note=note, check=False)
                return gable._tip(local, tip_a, pin)[0]

            # how far up the rake: the front's backing to the row whose top corner lies nearest the apex line;
            # the back's as far as it keeps off the front's
            def top_corner_z(k):
                rs = eave_first[:k]
                zc = z_of(rs) if front else (max(rs) + 1) * STUD
                return _tip_point((bx + 4, u + 20, zc), tip_a, pin)[2]
            if front:
                k_end = min(range(4, len(eave_first) + 1), key=lambda k: abs(top_corner_z(k) - apex))
            else:
                k_end = len(eave_first)
            # the backing: 2-wide plates from the second row up (none under the tail's curve), the longest first
            laid = []
            k = 1
            # the longest piece at the top (the top row may have no bracket of its own: the other half's panel is
            # there), the short one at the eave, over the tail's bracket
            pieces = _split(k_end - 1, tuple(PLATE2_ALONG))[::-1]
            if not front:
                # the back's: shorten from the top until every piece keeps off what is laid (the front's board)
                while k_end > 3:
                    pieces = _split(k_end - 1, tuple(PLATE2_ALONG))[::-1]
                    trial, kk, ok = [], 1, True
                    for ln in pieces:
                        rs = eave_first[kk:kk + ln]
                        t = tipped(PLATE2_ALONG[ln], bx, u - 20, rs, 0 if ln == 1 else 1, 'bargeboard backing')
                        if not gable.clear(m, t[0], t[3], t[2]):
                            ok = False
                            break
                        trial.append(t)
                        kk += ln
                    if ok:
                        break
                    k_end -= 1
            held = []
            for ln in pieces:
                rs = eave_first[k:k + ln]
                laid.append(tipped(PLATE2_ALONG[ln], bx, u - 20, rs, 0 if ln == 1 else 1, 'bargeboard backing'))
                held += sorted(set(rs[::bracket_step]) | {rs[-1]}, key=rs.index)
                k += ln
            # brackets under the verge column, every row the backing covers but the eave's (under the tail's curve)
            # (spaced, the top three rows keep theirs: a top bracket may not clear the other half's board, and
            # the one under it then bridges the board's line to the panel's, check_design's seam)
            held += eave_first[max(1, k_end - 3):k_end]
            for r in (eave_first[1:k_end] if bracket_step == 1 else [r for r in eave_first[1:k_end] if r in held]):
                local = Model('bracket')
                local.add('36841', colour, vx, yp + 3 - 2.5, r, 3 if side < 0 else 1, note='bargeboard bracket',
                          check=False)
                br = gable._tip(local, tip_a, pin)[0]
                if gable.clear(m, br[0], br[3], br[2]):
                    laid.append(br)
                    out['brackets'] += 1
            for t in laid:
                m.add_at(*t[:4], note=t[4], check=False)
            out['plates'] += len(pieces)
            # the face: the eave's quarter-round tail over the first two rows (held by the backing's second row: no
            # backing under its curve, where a stud would show), then two rows of long tiles, their joints
            # staggered. The front's top cell of its upper row is left for the finial's clip: that cell's middle is
            # 14 LDU under the apex on the apex line when the backing's top corner is on it
            tail_spin = ((1 if front else 2) if side < 0 else (0 if front else 1))
            t = tipped('27925', tx, u - 20, eave_first[0:2], tail_spin, 'bargeboard tail')
            m.add_at(*t[:4], note=t[4], check=False)
            out['tiles'] += 1
            lane_end = {'upper': k_end - (1 if front else 0), 'lower': k_end}
            if lower == 'scallop':
                # the lower lane a row of lobes: quarter-round tiles in pairs, each pair's round corners on its
                # outer lower corners (25269's round corner is its own +x +z: by the face and spin, lower -z / +z)
                spins = {-1: (2, 1), 1: (1, 0)}[side]
                rs_all = eave_first[2:lane_end['lower']]
                for i in range(0, len(rs_all) - 1, 2):
                    pair = sorted(rs_all[i:i + 2])
                    for r, sp in zip(pair, spins):
                        t = tipped('25269', tx, u - 20, [r], sp, 'bargeboard scallop')
                        m.add_at(*t[:4], note=t[4], check=False)
                        out['tiles'] += 1
                if len(rs_all) % 2:
                    t = tipped('3070b', tx, u - 20, [rs_all[-1]], 0, 'bargeboard')
                    m.add_at(*t[:4], note=t[4], check=False)
                    out['tiles'] += 1
            lanes = (('upper', u, 8), ('lower', u - 20, 6)) if lower == 'tiles' else (('upper', u, 8),)
            for lane, ylo, first in lanes:
                kk = 2
                for ln in _split(lane_end[lane] - 2, tuple(TILE1_ALONG), first=first):
                    rs = eave_first[kk:kk + ln]
                    t = tipped(TILE1_ALONG[ln], tx, ylo, rs, 0 if ln == 1 else 1, 'bargeboard',
                               upper if lane == 'upper' else None)
                    m.add_at(*t[:4], note=t[4], check=False)
                    out['tiles'] += 1
                    kk += ln
            out['rows'][f"{'front' if front else 'back'} {face}"] = k_end
            if front:
                # the finial's seat: a round plate on the top cell, flush with the tiles (round, so the clip tile
                # over it may stand square to the world, not to the board, and meet none of the tiles round it)
                r = eave_first[k_end - 1]
                t = tipped('6141', tx, u, [r], 0, 'finial seat')
                m.add_at(*t[:4], note=t[4], check=False)
                face_x = tx if side < 0 else tx + 8          # the seat's studded face
                c = _tip_point((face_x, u + 10, r * STUD + 10), tip_a, pin)
                out['bosses'].append((c, side))
                out.setdefault('finial_off', []).append(round(c[2] - apex, 1))
    return out


# a tile with a clip (15712) stood on a stud facing -x or +x, its clip upright: its top's turn, by side
CLIP_UP = {-1: ((0, -1, 0), (0, 0, 1), (-1, 0, 0)), 1: ((0, 1, 0), (0, 0, 1), (1, 0, 0))}
FINIAL = lib2.WHITE


def finial(m: Model, centre: tuple, side: int, colour=FINIAL, note='finial') -> int:
    """The finial on the front board's top cell (module docstring): on the round seat's stud a tile with a clip
    (15712) turned square to the world, its clip upright; in the clip the foot of a 3L bar; on the bar just over
    the clip a collar (a round plate with an open stud, the bar through it), on the collar's stud a cone, the bar up
    its hollow. The lead's look at the module: two round bricks and a cone read as spikes from the Hero; one round
    brick still read as oversized to every critic and judge (v20): clip, collar and cone, about a quarter of the
    gable's height. centre: the seat's studded face
    (world LDU), side: -1 the stud faces -x, 1 faces +x. Nothing hangs under the clip: the finial's column then
    stands beside the board's for 3 plates only (the clip's tile to the apex), under check_design's seam rule (6).
    Returns the parts laid."""
    cx, cy, cz = centre
    M = CLIP_UP[side]
    o = (cx + 8 * side, cy, cz)                 # the clip tile's top, a plate before the board's tiles
    m.add_at('15712', colour, o, M, note=note + ' clip', check=False)
    bx = cx + 14 * side                         # the clip's bore: 6 over the tile's top
    # the collar clear of the clip's tile (it spans 10 LDU each way along the bar); the cone straight on the
    # collar's stud; the bar's foot fills the clip, its top up the cone's hollow to the cone's tip. (A round brick
    # between collar and cone made it a third of the gable's height: every critic and judge called it oversized,
    # and the lead overruled the spec.)
    collar = cy + 18                            # the collar's top (its body 8 under it)
    top = collar + 24                           # the cone's tip
    m.add_at('87994', colour, (bx, top, cz), lib2.FACE['up'], note=note + ' bar', check=False)
    m.add_at('85861', colour, (bx, collar, cz), lib2.FACE['up'], note=note + ' collar', check=False)
    m.add_at('4589', colour, (bx, top, cz), lib2.FACE['up'], note=note + ' cone', check=False)
    return 4


def roof(m: Model, x: int, y: int, z: int, length: int, depth: int, style: str = 'tile', seed: int = 1,
         board=BOARD, gable_colour=lib2.WHITE, measure: bool = True, lower: str = 'tiles', backing=None,
         timber=None) -> dict:
    """gable.closed_roof's roof (mitred hinged halves, the gable filled studs up to them) with `boards` and a
    `finial` at each apex: the halves' panels and the verge's flat tile run in the board's colour. Returns
    hinged_roof's info with 'boards', 'finials' and, measured, 'gaps' (ridgegap)."""
    rng = random.Random(seed * 7 + 3)
    info = lib2.hinged_roof(m, x, y, z, length, depth, style=gable._matched(style, board), seed=seed, closed=True,
                            boards=board, gable=None, gable_colour=gable_colour, mitre=True, verge_plates=0)
    sv = info.get('solved')
    if sv is None:
        return info
    apex = (z + depth / 2) * STUD
    info['boards'] = bd = boards(m, sv, y, board, rng, apex, lower=lower, backing=backing)
    for gx in (x, x + length - 1):
        gable.fill_gable(m, gx, y, z, depth, gable_colour, gable_colour if timber is None else timber, rng,
                         info['under'])
    n0 = m.count()
    info['gable_top'] = sum(gable.fill_gable_top(m, gx, y, z, depth, gable_colour, rng, apex, info['under'])
                            for gx in (x, x + length - 1))
    # the apex's double slope is not made in every brick colour (35464 in dark red): the nearest that is
    for p in m.parts[n0:]:
        if not lib2.made_in(p['part'], p['colour']):
            bad = f"{p['part']} is not made in colour {p['colour']}"
            p['colour'] = next(c for c in (lib2.REDDISH_BROWN, lib2.RED, lib2.DBG, lib2.BLACK)
                               if lib2.made_in(p['part'], c))
            m.problems = [q for q in m.problems if not q.startswith(bad)]
    info['finials'] = sum(finial(m, c, side) for c, side in bd['bosses'])
    if measure:
        info['gaps'] = ridgegap.measure(ridgegap.of_model(m), gables=(x * STUD, (x + length) * STUD))
    return info


def test_house(depth: int = 10, length: int = 6, style: str = 'tile', seed: int = 1, **kw) -> tuple:
    """A plain house to see the roof on (gable.house's, with this roof)."""
    import demos
    m = Model(f'bargeboards and finial: {style}, {depth} deep')
    lib2.woven(m, {(i, k) for i in range(length + 4) for k in range(depth + 4)}, 0, lib2.DBG, random.Random(seed),
               note='plinth')
    demos._walls(m, 2, 2, 2, length, depth, 12, lib2.RED, seed=seed)
    info = roof(m, 2, 14, 2, length, depth, style=style, seed=seed, **kw)
    return m, info


# -- the ground ------------------------------------------------------------------------------------------------------

WALL, DRESS, PLINTH = lib2.TAN, lib2.LBG, lib2.DBG          # sandstone walls, granite dressings
SETT = ((lib2.DBG, 5), (lib2.LBG, 3), (lib2.DARK_TAN, 1))
GRASS = ((lib2.GREEN, 6), (lib2.DARK_GREEN, 3), (lib2.OLIVE_GREEN, 1))
SHINGLE = ((lib2.TAN, 5), (lib2.DARK_TAN, 4), (lib2.LBG, 1))
WATER = ((lib2.TRANS_LIGHT_BLUE, 5), (lib2.TRANS_CLEAR, 1))
DARK_BLUE = lib2.DARK_BLUE
DBG = lib2.DBG


def woven_layer(m: Model, cells: set, y: float, colour, rng: random.Random, layer: int, origin: tuple = (0, 0),
                note: str = ''):
    """One of lib2.woven's two layers over cells (0: 2-wide runs along x, 1: along z), so a base's upper layer can
    change colour region by region (a sea's dark blue bed beside the land's earth) and stay one piece: every run of
    either layer crosses the other's, whatever region it is in. origin: the whole base's low corner (x, z), which
    sets the pairs and the lines each layer's joints keep off, the same for every region."""
    along = 'x' if layer == 0 else 'z'
    left = set(cells)
    if not left:
        return
    ax = (lambda c: c[1]) if along == 'x' else (lambda c: c[0])
    pos = (lambda c: c[0]) if along == 'x' else (lambda c: c[1])
    mk = (lambda r, p: (p, r)) if along == 'x' else (lambda r, p: (r, p))
    rows = sorted({ax(c) for c in cells})
    o_pos, o_row = (origin[0], origin[1]) if along == 'x' else (origin[1], origin[0])
    seams = {o_pos + 2 * k for k in range(1, 64)}
    start = rows[0] - ((rows[0] - o_row) % 2)
    for r in range(start, rows[-1] + 1, 2):
        ps = sorted(pos(c) for c in left if ax(c) == r and mk(r + 1, pos(c)) in left)
        for seg in lib2._segments(ps):
            if len(seg) < 2:
                continue
            at = mk(r, seg[0])
            lib2.run(m, lib2.PLATE2, colour, at[0], y, at[1], len(seg), along, rng, avoid=seams, note=note)
            left -= {mk(r, p) for p in seg} | {mk(r + 1, p) for p in seg}
    for r in rows:
        for seg in lib2._segments(sorted(pos(c) for c in left if ax(c) == r)):
            at = mk(r, seg[0])
            lib2.run(m, lib2.PLATE1, colour, at[0], y, at[1], len(seg), along, rng, avoid=seams, note=note)


def _tile_runs(m: Model, cells: set, y: float, colour_of, rng: random.Random, along: str = 'x', note='ground',
               longest: int = 4) -> int:
    """Tiles over the cells, one row at a time along `along`, each run cut in 1-4 long pieces (a joint never on
    the row below's), each piece its own colour from colour_of(rng). Returns the parts laid."""
    laid = 0
    rows = {}
    for (i, k) in cells:
        a, b = (k, i) if along == 'x' else (i, k)
        rows.setdefault(a, []).append(b)
    prev = set()
    table = {1: '3070b', 2: '3069b', 3: '63864', 4: '2431'}
    for a in sorted(rows):
        joints = set()
        for seg in lib2._segments(sorted(rows[a])):
            at = seg[0]
            n = len(seg)
            while n > 0:
                ln = min(n, rng.choice((2, 2, 3, 4)) if longest > 1 else 1, longest)
                if at + ln in prev and ln > 1 and n > ln:
                    ln -= 1
                c = colour_of(rng)
                if along == 'x':
                    m.add(table[ln], c if lib2.made_in(table[ln], c) else lib2.DBG, at, y, a, 0, note=note)
                else:
                    m.add(table[ln], c if lib2.made_in(table[ln], c) else lib2.DBG, a, y, at, 1, note=note)
                laid += 1
                at += ln
                n -= ln
                joints.add(at)
        prev = joints
    return laid


def ground(m: Model, zones: dict, y: float, rng: random.Random) -> dict:
    """Ground that lives, by technique (TECHNIQUES.md): zones maps each cell (x, z) on the base (its top at y
    plates) to one of
      'setts'   a forecourt of granite setts: 1 x 2 tiles in a running bond in two greys with a dark tan one now and
                then, flush a plate over the base;
      'kerb'    a granite kerb a plate higher than the setts: a light grey plate under a light grey tile;
      'path'    a gravel path, tan tiles, flush with the setts;
      'edge'    the path's border: dark grey 1 x 1 round tiles (cobbles) on a plate, a plate over the path;
      'lawn'    grass two plates over the base: a plate under tiles of three greens; where it meets lower ground the
                turf rolls down to it in cheese slopes facing out;
      'bed'     a bed a plate over the lawn: dark tan earth under three-leaf plants and flowers on round plates;
      'stone'   a grey stone set in the lawn: a round plate on a plate, light grey or dark grey;
      'rim'     the base's edge, a plate lower than the setts: dark tan tiles (the earth the ground stands on).
    Returns counts by zone."""
    counts = {}
    by = {}
    for c, kind in zones.items():
        by.setdefault(kind, set()).add(c)
    sett = lib2.mix(*SETT)
    grass = lib2.mix(*GRASS)
    if 'setts' in by:
        lib2.fill(m, by['setts'], y, lib2.DBG, rng, kind='plate', note='apron')
        counts['setts'] = _tile_runs(m, by['setts'], y + 1, sett, rng, 'x', note='setts')
    if 'path' in by:
        lib2.fill(m, by['path'], y, lib2.DARK_TAN, rng, kind='plate', note='path bed')
        counts['path'] = _tile_runs(m, by['path'], y + 1, lambda r: lib2.TAN, rng, 'x', note='path')
    if 'rim' in by:
        counts['rim'] = _tile_runs(m, by['rim'], y, lambda r: lib2.DARK_TAN, rng, 'x', note='rim')
    if 'kerb' in by:
        lib2.fill(m, by['kerb'], y, lib2.LBG, rng, kind='plate', note='kerb') if hasattr(lib2, 'fill') else None
        counts['kerb'] = _tile_runs(m, by['kerb'], y + 1, lambda r: lib2.LBG, rng, 'z', note='kerb')
    if 'edge' in by:
        lib2.fill(m, by['edge'], y, lib2.DBG, rng, kind='plate', note='path edge')
        for (i, k) in sorted(by['edge']):
            m.add('98138', rng.choice((lib2.DBG, lib2.DBG, lib2.LBG)), i, y + 1, k, note='cobble')
        counts['edge'] = len(by['edge'])
    if 'water' in by:
        # the sea: trans tiles straight on the dark blue bed (the base's upper layer under it), light blue with a
        # clear one now and then, laid with the swell (along z)
        counts['water'] = _tile_runs(m, by['water'], y, lib2.mix(*WATER), rng, 'z', note='sea', longest=2)
    if 'foam' in by:
        # where the sea meets the shingle: white round tiles and clear ones, a broken line of surf
        for n, (i, k) in enumerate(sorted(by['foam'])):
            c = (lib2.WHITE, lib2.TRANS_CLEAR, lib2.WHITE, lib2.TRANS_LIGHT_BLUE)[(n + rng.randrange(2)) % 4]
            m.add('98138', c, i, y, k, note='surf')
        counts['foam'] = len(by['foam'])
    if 'shingle' in by:
        # shingle straight on the base, flush with the sea: round tiles in sand, buff, grey and white, a 1 x 2 tile
        # now and then, and stones standing out of it (cheese slopes turned every way)
        stones = lib2.mix((lib2.DBG, 3), (lib2.LBG, 2))
        pebble = lib2.mix(*SHINGLE)
        cells = sorted(by['shingle'])
        left = set(cells)
        for (i, k) in cells:
            if (i, k) not in left:
                continue
            # mostly flat tiles in two sands (a beach, not a scatter of dots), round ones among them, a few stones
            r = rng.random()
            if r < 0.08:
                m.add('54200', stones(rng), i, y, k, rng.randrange(4), note='stone')
            elif r < 0.55 and (i, k + 1) in left:
                m.add('3069b', pebble(rng), i, y, k, 1, note='shingle')
                left.discard((i, k + 1))
            elif r < 0.75:
                m.add('3070b', pebble(rng), i, y, k, note='shingle')
            else:
                m.add('98138', pebble(rng), i, y, k, note='shingle')
            left.discard((i, k))
        counts['shingle'] = len(cells)
    if 'roll' in by:
        # the apron's edge, granite stepping down to the beach: cheese slopes facing the lower side
        for (i, k) in sorted(by['roll']):
            rot = next((rr for dx, dz, rr in ((0, 1, 0), (1, 0, 1), (0, -1, 2), (-1, 0, 3))
                        if zones.get((i + dx, k + dz)) in ('shingle', 'foam', 'water', 'rim')), 3)
            m.add('54200', lib2.LBG, i, y, k, rot, note='apron edge')
        counts['roll'] = len(by['roll'])
    lawn = by.get('lawn', set()) | by.get('bed', set()) | by.get('stone', set())
    if lawn:
        # the grass's plate, in long pieces that reach under what bridges; then its top
        lib2.fill(m, lawn, y, lib2.DARK_GREEN, rng, kind='plate', note='lawn')
        low = {c for c, kind in zones.items() if kind in ('setts', 'path', 'rim', 'edge', 'kerb')}
        rolled = set()
        for (i, k) in sorted(by.get('lawn', set())):
            for dx, dz, rot in ((0, 1, 0), (1, 0, 1), (0, -1, 2), (-1, 0, 3)):
                if (i + dx, k + dz) in low and (i, k) not in rolled:
                    m.add('54200', grass(rng), i, y + 1, k, rot, note='turf roll')
                    rolled.add((i, k))
        top = by.get('lawn', set()) - rolled
        counts['lawn'] = _tile_runs(m, top, y + 1, grass, rng, 'x', note='lawn')
        for (i, k) in sorted(by.get('stone', set())):
            m.add('3024', lib2.DBG, i, y + 1, k, note='stone bed')
            m.on_stud('6141', rng.choice((lib2.LBG, lib2.DBG)), i, y + 2, k, note='stone')
        bed = sorted(by.get('bed', set()))
        for n, (i, k) in enumerate(bed):
            m.add('3024', lib2.DARK_TAN, i, y + 1, k, note='bed')
            # one leafy plant at the bed's far corner, its leaves (17 LDU past its cell toward +x +z) over the flat
            # lawn beside it; flowers on the rest (a five-petal plate keeps to its cell)
            free = all(zones.get((i + dx, k + dz)) in ('lawn', 'stone', None) and (i + dx, k + dz) not in rolled
                       for dx, dz in ((1, 0), (0, 1), (1, 1)))
            if n == len(bed) - 1 and free:
                m.on_stud('32607', lib2.DARK_GREEN, i, y + 2, k, deg=0, note='plant')
            else:
                m.on_stud('24866', (lib2.WHITE, lib2.YELLOW, lib2.WHITE)[n % 3], i, y + 2, k, note='flower')
        counts['bed'] = len(by.get('bed', ()))
    return counts


# -- the module ------------------------------------------------------------------------------------------------------

def module(seed: int = 3, lower: str = 'scallop', backing=None, style: str = 'tile') -> tuple:
    """The technique close-up at the station's own scale: the boathouse's end (a gable 10 deep facing -x, toward
    the Hero) with its bargeboard pair and finial; the long wall's bay with a tall arched window; and the ground in
    front of the gable, from the sea up to the apron. Returns (model, info)."""
    import relief
    from gallery import Opening
    m = Model('lifeboat station: gable, bay and ground')
    rng = random.Random(seed)
    L, D = 8, 10
    x0, z0, y = 10, 2, 2
    W, Dp = x0 + L + 2, z0 + D + 3
    base = {(i, k) for i in range(W) for k in range(Dp)}
    sea = {(i, k) for (i, k) in base if i <= 1}
    woven_layer(m, base, 0, lib2.DBG, rng, 0, note='base')
    woven_layer(m, base - sea, 1, lib2.DARK_TAN, rng, 1, note='base')
    woven_layer(m, sea, 1, DARK_BLUE, rng, 1, note='sea bed')
    courses = 8
    kw = dict(colour=WALL, trim=DRESS, eave=1, seed=seed, plinth_colour=PLINTH)
    g = Model('gable wall')
    relief.wall(g, 0, y, 0, D, courses, openings=[Opening('front', 4, 5, y + 9, y + 15, 'window')],
                treatments=('plinth', 'quoins'), **kw)
    m.problems.extend(g.problems)
    lib2.place_model(m, g, x0 - 1, y, z0, 3)
    g = Model('gable wall back')
    relief.wall(g, 0, y, 0, D, courses, treatments=('plinth', 'quoins'), **kw)
    lib2.place_model(m, g, x0 + L - 1, y, z0, 1)
    for rot, zz, ops in ((0, z0 + D - 1, [Opening('front', 2, 3, y + 3, y + 21, 'door', top='round')]),
                         (2, z0 - 1, [])):
        e = Model('eave wall')
        relief.wall(e, 0, y, 0, L - 2, courses, openings=ops, treatments=('plinth',), plinth_ext=(2, 2), **kw)
        m.problems.extend(e.problems)
        lib2.place_model(m, e, x0 - 1, y, zz, rot)
    m.problems = [p for p in m.problems if not (p.startswith('overlap') and 'glass' in p)]
    info = roof(m, x0, y + 3 * courses, z0, L, D, style=style, seed=seed, gable_colour=WALL, lower=lower,
                backing=backing)
    # the ground in front of the gable, from the doors down to the sea: an apron of granite setts a plate up, its
    # edge stepping down to the beach in granite cheese slopes; shingle flush with the sea, stones standing out of
    # it; a broken line of surf; the sea on its dark blue bed. Across the front a gravel path between cobble borders
    # to the beach, and grass by the wall's foot with its turf rolled down to the path
    zones = {}
    taken = {(i, k) for i in range(x0 - 2, x0 + L + 1) for k in range(z0 - 2, z0 + D + 2)}
    for (i, k) in base:
        if (i, k) in taken:
            continue
        if i == 0:
            zones[(i, k)] = 'water'
        elif i == 1:
            zones[(i, k)] = 'foam'
        elif k == Dp - 3 and i >= 3:
            zones[(i, k)] = 'edge'
        elif k == Dp - 2 and i >= 3:
            zones[(i, k)] = 'path'
        elif k == Dp - 1 and i >= 3:
            zones[(i, k)] = 'edge' if i < x0 - 1 else 'lawn'
        elif k >= Dp - 3 and i < 3:
            zones[(i, k)] = 'shingle'
        elif i >= 6:
            zones[(i, k)] = 'setts'
        elif i == 5:
            zones[(i, k)] = 'roll'
        else:
            zones[(i, k)] = 'shingle'
    for (i, k) in base:
        if (i, k) not in taken and (i, k) not in zones:
            zones[(i, k)] = 'lawn'
    info['ground'] = ground(m, zones, 2, rng)
    return m, info


# -- the build: the boathouse ----------------------------------------------------------------------------------------

STONE = {1: '3005', 2: '98283', 4: '15533'}           # dressed sandstone: embossed 1 x 2 and 1 x 4, plain 1 x 1
WALLS = ('front', 'back', 'left', 'right')
NAVY = DARK_BLUE
SIDE2 = '11211'                                       # a 1 x 2 brick with two studs on one side


class Hole:
    """An opening in a ring's wall: cells a..b, y0..y1 plates; kind 'window' (an arched window: a granite sill, a
    1 x 2 x 2 frame, a round top, block jambs and a keystone), 'door' (a 1 x 4 x 6 granite frame, its navy door, a
    granite lintel), 'gate' (the boathouse doors under a raised arch), or 'blocked' (cells a part of its own fills)."""

    def __init__(self, wall: str, a: int, b: int, y0: float, y1: float, kind: str):
        self.wall, self.a, self.b, self.y0, self.y1, self.kind = wall, a, b, y0, y1, kind

    def blocks(self, wall: str, cell: int, y0: float, y1: float) -> bool:
        return wall == self.wall and self.a <= cell <= self.b and y0 < self.y1 and y1 > self.y0


def ring(m: Model, x0: int, z0: int, W: int, D: int, y: float, courses: int, colour, rng: random.Random,
         holes=(), quoin=None, table=None, walls=WALLS, avoid_lines=None, special=None, note='wall',
         string=None) -> float:
    """Walls a stud thick round x0..x0+W-1, z0..z0+D-1, from y plates up, `courses` brick courses, bonded: the
    corner cell belongs to the front and back one course and to the ends the next, and every run's joints keep off
    the course below's and off avoid_lines[wall] (the lines a facing wall's openings leave open: check_design's
    seam rule reads a line across the whole model). quoin: a colour for long-and-short quoins at all four corners
    (the wall that owns the corner lays a 1 x 2 over it and the cell beside, the other its plain end: on each face
    long and short in turn). special(wall, cell, course) -> (part, colour, length) or None: a piece of its own at a
    cell (a jamb, a side-stud brick for a door leaf). Returns the top (plates)."""
    zf, xr = z0 + D - 1, x0 + W - 1
    table = table or lib2.BRICK1
    prev = {w: set() for w in WALLS}
    extra = {w: set(v) for w, v in (avoid_lines or {}).items()}
    for c in range(courses):
        yy = y + 3 * c
        fronts_own = c % 2 == 0
        for w in walls:
            along_x = w in ('front', 'back')
            if along_x:
                lo, hi = (x0, xr) if fronts_own else (x0 + 1, xr - 1)
                fixed = zf if w == 'front' else z0
                ends = (x0, xr)
            else:
                lo, hi = (z0, zf) if not fronts_own else (z0 + 1, zf - 1)
                fixed = x0 if w == 'left' else xr
                ends = (z0, zf)
            owns = fronts_own == along_x
            cells = [cc for cc in range(lo, hi + 1) if not any(h.blocks(w, cc, yy, yy + 3) for h in holes)]
            fixed_pieces = {}                       # first cell -> (part, colour, length, rot)
            if quoin is not None and owns:
                for end in ends:
                    a = end if end == ends[0] else end - 1
                    if a in cells and a + 1 in cells:
                        fixed_pieces[a] = ('98283', quoin, 2)
            if special is not None:
                for cc in cells:
                    sp = special(w, cc, c)
                    if sp is not None and all(cc + k in cells for k in range(sp[2])) and \
                            not any(f <= cc < f + fixed_pieces[f][2] or cc <= f < cc + sp[2] for f in fixed_pieces):
                        fixed_pieces[cc] = sp
            taken = {f + k for f, sp in fixed_pieces.items() for k in range(sp[2])}
            joints = set()
            for f, sp in fixed_pieces.items():
                part, col, n = sp[:3]
                rot = sp[3] if len(sp) > 3 else None
                if along_x:
                    m.add(part, col, f, yy, fixed, (0 if w == 'front' else 2) if rot is None else rot, note=note)
                else:
                    m.add(part, col, fixed, yy, f, (3 if w == 'left' else 1) if rot is None else rot, note=note)
                joints |= {f, f + n}
            avoid = prev[w] | extra.get(w, set())
            on_string = string is not None and c == string[0] and w in string[2]
            for seg in lib2._segments([cc for cc in cells if cc not in taken]):
                a, b = seg[0], seg[-1]
                if not on_string:
                    joints |= run(m, table, colour, a if along_x else fixed, yy, fixed if along_x else a, b - a + 1,
                                  'x' if along_x else 'z', rng, avoid=avoid, note=note)
                else:
                    # side-stud bricks, their studs out (run() turns every part one way)
                    rot = {'front': 0, 'back': 2, 'right': 1, 'left': 3}[w]
                    pieces = lib2.split(b - a + 1, [4, 2, 1], rng, {j - a for j in avoid})
                    at = a
                    for k in pieces:
                        m.add(relief_side[k], colour, at if along_x else fixed, yy, fixed if along_x else at, rot,
                              note=note + ' string')
                        at += k
                    joints |= {a + j for j in lib2.joints_of(pieces)}
                joints |= {a, b + 1}
                if on_string:
                    # the string course: granite tiles on the course's side studs, 8 proud, the run's length
                    fx, _, rot, _ = _face(w, x0, z0, W, D)
                    face = {'front': '+z', 'back': '-z', 'left': '-x', 'right': '+x'}[w]
                    at = a
                    for k in lib2.split(b - a + 1, [8, 6, 4, 3, 2, 1], rng):
                        if along_x:
                            zf_ = (fixed + 1) * STUD if w == 'front' else fixed * STUD - 8
                            m.add_face(lib2.TILE1[k], string[1], face, (at * STUD, yy * PLATE + 4, zf_), 0,
                                       note='string course')
                        else:
                            xf_ = (fixed + 1) * STUD if w == 'right' else fixed * STUD - 8
                            m.add_face(lib2.TILE1[k], string[1], face, (xf_, yy * PLATE + 4, at * STUD), 1,
                                       note='string course')
                        at += k
            prev[w] = joints
    return y + 3 * courses


# bricks with studs on one side, for a string course's tiles (relief.py's)
relief_side = {4: '30414', 2: '11211', 1: '87087'}


def _face(w: str, x0: int, z0: int, W: int, D: int) -> tuple:
    """For a wall: (its fixed coordinate, along x?, the turn whose +z faces out, the cell just outside)."""
    zf, xr = z0 + D - 1, x0 + W - 1
    return {'front': (zf, True, 0, zf + 1), 'back': (z0, True, 2, z0 - 1), 'left': (x0, False, 3, x0 - 1),
            'right': (xr, False, 1, xr + 1)}[w]


def _at(w: str, cell: int, x0: int, z0: int, W: int, D: int, out: int = 0) -> tuple:
    """(x, z) of a wall's cell, `out` cells outward."""
    fixed, along_x, _, _ = _face(w, x0, z0, W, D)
    d = {'front': (0, 1), 'back': (0, -1), 'left': (-1, 0), 'right': (1, 0)}[w]
    if along_x:
        return (cell + d[0] * out, fixed + d[1] * out)
    return (fixed + d[0] * out, cell + d[1] * out)


def dress_holes(m: Model, holes: list, x0: int, z0: int, W: int, D: int, rng: random.Random) -> int:
    """What stands in each opening (Hole's docstring), its face outward. Returns the parts laid."""
    from detail import put, ID
    n0 = m.count()
    for h in holes:
        fixed, along_x, rot, _ = _face(h.wall, x0, z0, W, D)
        X, Z = _at(h.wall, h.a, x0, z0, W, D)
        if h.kind == 'window':
            # a granite sill whose lip stands proud (a door-rail plate, 10185's), on it the round-topped frame with
            # its lattice, nothing under it (a plain glazed frame under the round top read from the Hero as a white
            # door under the window: the lead's look at the module called the pair one odd white column)
            m.add('32028', DRESS, X, h.y0, Z, rot, note='window sill')
            t = m.add('30044', lib2.WHITE, X, h.y0 + 1, Z, rot, note='window top')
            put(m, t, '30046', lib2.WHITE, (0, 23, -4), ID, note='window lattice')
        elif h.kind == 'door':
            f = m.add('60596', DRESS, X, h.y0, Z, rot, note='door frame')
            put(m, f, '60623', NAVY, (-32, 0, 5), ID, note='door')
        elif h.kind == 'light':
            f = m.add('60592', lib2.WHITE, X, h.y0, Z, rot, note='window')
            put(m, f, '60601', lib2.TRANS_CLEAR, (0, 0, 0), ID, note='window glass')
    return m.count() - n0


def boathouse(m: Model, x0: int, z0: int, L: int, D: int, y: float, rng: random.Random) -> dict:
    """The boathouse: sandstone walls laid as one bonded ring with granite quoins at all four corners, 8 courses
    over a proud plinth of dark masonry (the -x side's plinth is the apron, built after). The -x gable holds the
    boat doors: an opening 6 wide and 4 courses tall under a granite raised arch (16577) whose feet stand a stud
    either side, the doors folded back flat against the wall either side as navy planks (tiles on side-stud bricks,
    a plank a course). The +z wall a tall arched window and the side door (each its own proportion: the window a
    sill, round top, block jambs and keystone; the door a granite frame and lintel, square); the -z wall two
    windows; the +x gable one. Returns {'top': plates, 'holes': [...], 'gate': (z_a, z_b, y0, y1)}."""
    zf, xr = z0 + D - 1, x0 + L - 1
    courses = 8
    gz = z0 + (D - 6) // 2                      # the boat doors' first cell
    holes = [
        # the boat doors' opening from the ground: the apron's quay runs on through it as the boathouse floor, its
        # bricks across the wall's line (alone, the quay beside the wall left a line nothing crossed for 7 plates)
        Hole('left', gz, gz + 5, y, y + 18, 'gate'),
        Hole('left', gz - 1, gz + 6, y + 18, y + 24, 'blocked'),        # the arch's two courses
        Hole('front', x0 + 3, x0 + 4, y + 12, y + 21, 'window'),
        Hole('front', x0 + 7, x0 + 10, y + 3, y + 21, 'door'),
        # the -z wall two square windows (a plain frame under a granite lintel), behind the door's two ends. The
        # app's seam rule reads a line across the whole model and counts nothing curved as crossing one (a round
        # top, an arch): each back frame's middle line is a door side, crossed by the frame itself; its sides fall
        # inside the door's frame or across the front's bricks; the round top's sides and middle across the back's
        # bricks. (Round tops at the back, their middles on the door's side, left it bare for 8 plates.)
        Hole('back', x0 + 6, x0 + 7, y + 12, y + 18, 'light'),
        Hole('back', x0 + 10, x0 + 11, y + 12, y + 18, 'light'),
        # the +x gable blind: a window's sides there stood across the boat doors' opening (the arch over it does not
        # count as bridging in the app's own reading)
    ]
    leaves = {gz - 2, gz - 1, gz + 6, gz + 7}   # the cells the folded doors lie over

    def special(w, cell, c):
        yy = y + 3 * c
        # the folded doors' side studs: one course of them, a 1 x 2 with two side studs under each leaf (course 4:
        # its studs 126 LDU up, where a 1 x 4 plank standing on end from just over the apron's flags meets one with
        # its third anti-stud; studs in any other course would meet a plank between its anti-studs)
        if w == 'left' and c == 4 and cell in (gz - 2, gz + 6):
            return (SIDE2, WALL, 2)
        # beside the side door a lamp (a headlight brick, its lens on the recessed stud), and between the window and
        # the door a life ring hung from a side stud
        door_h = [h for h in holes if h.kind == 'door'][0]
        if w == 'front' and c == 4 and cell == door_h.b + 1:
            return ('4070', WALL, 1)
        if w == 'right' and c == 6 and cell == z0 + D // 2 - 1:    # under the gable's light (beside the front
            return ('87087', WALL, 1)                               # window it crowded the window and door)
        for h in holes:
            if h.wall != w or h.kind not in ('window', 'door', 'light'):
                continue
            # granite over each opening: a keystone over a window or a light, a lintel the door's width and a stud
            # each side
            if yy == h.y1:
                if h.kind in ('window', 'light') and cell == h.a:
                    return ('98283', DRESS, 2)
                if h.kind == 'door' and cell == h.a - 1:
                    return ('15533', DRESS, 4) if h.b - h.a + 3 == 4 else ('3009', DRESS, 6)
        return None
    # the lines each wall's openings leave open, for the facing wall to bridge
    lines = {'x': set(), 'z': set()}
    for h in holes:
        if h.kind != 'blocked':
            lines['x' if h.wall in ('front', 'back') else 'z'] |= {h.a, h.b + 1}
            if h.kind == 'window':              # a round top crosses nothing in the app's reading: its middle too
                lines['x' if h.wall in ('front', 'back') else 'z'] |= set(range(h.a + 1, h.b + 1))
    lines['z'] |= {gz - 2, gz, gz + 6, gz + 8}
    avoid = {'front': lines['x'], 'back': lines['x'], 'left': lines['z'], 'right': lines['z']}
    top = ring(m, x0, z0, L, D, y, courses, WALL, rng, holes=holes, quoin=DRESS, table=STONE, avoid_lines=avoid,
               special=special, note='wall', string=(2, DRESS, ('front', 'back', 'right')))
    dress_holes(m, holes, x0, z0, L, D, rng)
    from detail import put
    for i, p in enumerate(m.parts):
        if p['note'] != 'wall':
            continue
        if p['part'] == '4070':
            put(m, i, '98138', lib2.TRANS_YELLOW, (0, 10, -14), (1, 0, 0, 0, 0, -1, 0, 1, 0), note='door lamp')
        elif p['part'] == '87087' and p['lo'][0] >= xr * STUD - 1:
            # the ring's anti-stud on the side stud (14 over the brick's foot), the ring hanging under it flat
            # against the +x gable's wall
            sz = (p['lo'][2] + p['hi'][2]) / 2
            m.add_at('30340', lib2.RED, ((xr + 1) * STUD + 8, p['lo'][1] + 14, sz), lib2.FACE['+x'],
                     note='life ring', check=False)
    # the arch over the boat doors (its feet a stud either side of the opening)
    m.add('16577', DRESS, x0, y + 18, gz - 1, 3, note='gate arch')
    # the folded doors: each leaf two navy planks, 1 x 4 tiles standing on end against the wall, 76 to 156 LDU (just
    # over the apron's flags to just under the opening's head), on the course-4 side studs (one 1 x 2 tile a course
    # read from the Hero as three navy blocks, not doors: the lead's look at v15)
    for zc in sorted(leaves):
        m.add_face('2431', NAVY, '-x', (x0 * STUD - 8, 76, zc * STUD), 0, note='door leaf')
    # the plinth: a ring of dark masonry a stud proud on the three sides the apron does not cover, a water table
    # of cheese slopes on it, a step at the side door
    door = [h for h in holes if h.kind == 'door'][0]
    ph = [Hole('front', door.a, door.b, y, y + 3, 'blocked'), Hole('front', x0 - 1, x0 - 1, y, y + 3, 'blocked'),
          Hole('back', x0 - 1, x0 - 1, y, y + 3, 'blocked')]
    ring(m, x0 - 1, z0 - 1, L + 2, D + 2, y, 1, PLINTH, rng, holes=ph, table=STONE, walls=('front', 'back', 'right'),
         note='plinth')
    for w in ('front', 'back', 'right'):
        fixed, along_x, rot, outside = _face(w, x0 - 1, z0 - 1, L + 2, D + 2)
        cells = range(x0, xr + 2) if along_x else range(z0, zf + 1)
        for cc in cells:
            if w == 'front' and door.a <= cc <= door.b:
                continue
            X, Z = (cc, fixed) if along_x else (fixed, cc)
            if along_x and cc == xr + 1:
                m.add('3070b', PLINTH, X, y + 3, Z, note='water table')
            else:
                m.add('54200', PLINTH, X, y + 3, Z, rot, note='water table')
    # the side door's step: two granite plates under a tile, level with the door's foot
    for cc in range(door.a, door.b + 1):
        m.add('3024', DRESS, cc, y, zf + 1, note='door step')
        m.add('3024', DRESS, cc, y + 1, zf + 1, note='door step')
        m.add('3070b', DRESS, cc, y + 2, zf + 1, note='door step')
    return {'top': top, 'holes': holes, 'gate': (gz, gz + 5, y + 6, y + 18), 'leaves': leaves}


BASE_W, BASE_D = 36, 24
HOUSE = (20, 6, 14, 12)                               # the boathouse: x0, z0, length (x), depth (z)
# flat slates in one dark grey, a light one now and then (the 'tile' style's mix of three read as a checker from
# the Hero: the lead's "polka dots" on the ground, the same on a roof)
QUIET_SLATE = 'tile_quiet'


_SLATE_JOINTS: dict = {}
_SLATE_N: dict = {}
OLD_DARK_GREY = 8                                     # a grey a step off the slates' dark bluish grey


def _slate_dress(m, x0, L, y, r, side, rng, k):
    """One course of flat slates in random widths, as a Welsh slate roof is laid: 1 x 2 and 1 x 3 tiles, no joint
    over one in the course below (1 x 2s alone put 124 of one part on the roof, past what check_design calls usual),
    dark bluish grey with about one in six of the 1 x 2s and 1 x 1s in old dark grey, a grey a step off it,
    scattered by each slate's place (one grey read from the Hero as one flat plane: the lead's look at v15; light
    grey or black read as pale patches, holes and camouflage, one half lighter than the other at random, and sand
    blue read as blue in a stripe: critics r1, r2, v18).
    Flat, not the signal box's 30-degree slopes: their teeth stand a plate over a verge laid flush with the slates,
    and the boards are fitted to that verge."""
    key = (x0, side)
    prev = _SLATE_JOINTS.get(key, set()) if k else set()
    joints, at = set(), 0
    while at < L:
        fits = [s for s in (3, 2, 1) if s <= L - at and (at + s == L or at + s not in prev)]
        s = (rng.choice([f for f in fits if f > 1] or fits) if fits else 1)
        _SLATE_N[key] = (_SLATE_N.get(key, 0) if k or at else 0) + 1
        # scattered, not counted (a count fell into a diagonal stripe with the courses' lengths): every slate's own
        # hash, about one in six, and only where the step-off grey is made (old dark grey: no 1 x 3)
        h = (k * 7919 + (x0 + at) * 104729 + (0 if side == 'front' else 1299709)) % 6
        c = OLD_DARK_GREY if h == 0 and s < 3 else lib2.DBG
        m.add({3: '63864', 2: '3069b', 1: '3070b'}[s], c, x0 + at, y, r, 0, note=f'slate {k}')
        at += s
        joints.add(at)
    _SLATE_JOINTS[key] = joints


# the ridge capped in terracotta, as a Victorian slate roof's ridge tiles are: the front half's top row and the two
# plates it stands on (lib2.hinged_roof's closed cap), and the back half's top row (the cap on the front alone read
# as a strip on one slope: critic r4)
lib2.ROOF_STYLES[QUIET_SLATE] = dict(lib2.ROOF_STYLES['tile'], colours=((lib2.DBG, 1),),
                                     cap_colour=lib2.REDDISH_BROWN, ridge_colour=lib2.REDDISH_BROWN,
                                     dress=_slate_dress)
APRON_TOP = 9                                         # the apron and the boathouse floor, plates
BUOY = (5, 20)                                        # the can buoy's low cell, in the cove before the Hero
DEEP = 33                                             # trans dark blue: the deeper water
BENCH = (27, 3)                                       # the bench's low cell, on the back lawn under the windows
SLIP_X = (1, 14)                                      # the slipway's cells along x, its hinges in the last
TIMBER, TIMBER2 = lib2.REDDISH_BROWN, lib2.DARK_BROWN
SAND = lib2.TAN


def shore(z: int) -> int:
    """The first land cell along x at row z: the sea's edge, curving out to the front-left corner (toward the Hero),
    where the water wraps the front."""
    # a gentle curve: one stud a row where it turns (two a row read as a stair of surf)
    table = {0: 10, 1: 10, 2: 9, 3: 9, 4: 8, 18: 9, 19: 10, 20: 11, 21: 12, 22: 13, 23: 14}
    return table.get(z, 8)


def coast_zones(x0: int, z0: int, L: int, D: int) -> dict:
    """Every base cell's ground: 'house' (walls and plinth), 'apron', 'slip', 'sea', 'surf' (the sea's cells along
    the shore), 'beach', 'path', 'border', 'grass'."""
    gz = z0 + (D - 6) // 2
    out = {}
    for x in range(BASE_W):
        for z in range(BASE_D):
            if x0 - 1 < x <= x0 + L and z0 - 1 <= z <= z0 + D:
                out[(x, z)] = 'house'
            elif 14 <= x <= x0 - 1 and z0 - 1 <= z <= z0 + D:
                out[(x, z)] = 'apron'
            elif SLIP_X[0] <= x < 14 and gz <= z <= gz + 5:
                out[(x, z)] = 'slip'
            elif x < shore(z) - 1:
                out[(x, z)] = 'sea'
            elif x == shore(z) - 1:
                out[(x, z)] = 'surf'
            elif x < shore(z) + 4 and x < 14 + max(0, z - (z0 + D)):
                out[(x, z)] = 'beach'
            else:
                out[(x, z)] = 'grass'
    # the path from the side door down to the front and along to the apron's steps, a border along its outer edge
    door = (x0 + 7, x0 + 10)
    for x in range(15, door[1] + 1):
        for z in (z0 + D + 2, z0 + D + 3):
            if out.get((x, z)) in ('grass', 'beach'):
                out[(x, z)] = 'path'
        if out.get((x, z0 + D + 4)) in ('grass', 'beach'):
            out[(x, z0 + D + 4)] = 'border'
    for x in range(door[0], door[1] + 1):
        out[(x, z0 + D + 1)] = 'path'
    for z in range(z0 + D + 1, z0 + D + 2):
        for x in range(15, 19):
            out[(x, z)] = 'steps'
    return out


LAWN_TOP = 5                                          # the lawn's top, plates: a brick over the base


def coast(m: Model, zn: dict, rng: random.Random, keep=frozenset()) -> dict:
    """Ground read as nature, in levels (the lead's look at the module): the base two layers of big plates (one
    piece); the sea its water straight on the base, long trans light blue tiles laid with the swell, trans dark blue
    from six studs out, and one white line of round tiles only at the waterline; the beach one sand, flush with the
    sea, big smooth tiles with a few larger grey stones (2 x 2 round tiles, curved slopes) and marram at the lawn's
    foot; the lawn one green turf (`turf`), its edge to the beach rolled down to the sand in green curved slopes (a
    curve, not a stair, not a stripe); the path a plate under the lawn's top, granite flags 2 x 4 and 2 x 2 with one
    dark border. Returns counts."""
    import gallery
    counts = {}
    # the sea's bed: the water lies straight on it
    gallery.big_slab(m, 0, 0, BASE_W, BASE_D, 0, DARK_BLUE, rng, note='base')
    by = {}
    for c, k in zn.items():
        by.setdefault(k, set()).add(c)
    rock = by.get('rock', set())
    # one trans light blue near the shore (a clear tile now and then showed the dark base through it as a hole)
    water = lambda r: lib2.TRANS_LIGHT_BLUE
    # deeper water out from the shore in trans dark blue, its edge six studs out all along the curve of the shore
    # (a depth line, as the surf is the waterline: one tone each side of it)
    sea = by.get('sea', set())
    spray = foam(m, by.get('surf', set()), sea, rng)
    # foam round the buoy where the water breaks on it, and either side of the slipway's foot where it runs into
    # the sea (critic r2)
    buoy = by.get('buoy', set())
    foot = {(x, z) for (x, z) in by.get('slip', set()) if x <= 3}
    breaks = {(x + dx, z + dz) for (x, z) in buoy for dx in (-1, 0, 1) for dz in (-1, 0, 1)} \
        | {(x, z + dz) for (x, z) in foot for dz in (-1, 1)}
    ring = 0
    for c in sorted(breaks & sea - spray, key=lambda c: rng.random()):
        near_buoy = any(abs(c[0] - b[0]) <= 1 and abs(c[1] - b[1]) <= 1 for b in buoy)
        if near_buoy and ring >= 3:             # a ring of petals round the buoy read as scattered paper: critic r3
            continue
        if rng.random() < 0.3:
            ring += near_buoy
            m.add(rng.choice(('25269', '98138', '24246')), lib2.WHITE, c[0], 2, c[1], rng.randrange(4),
                  note='surf spray')
            spray.add(c)
    sea = sea - spray
    deep = set()        # trans dark blue over the dark blue base read as black, its edge a hard step (critic r1)
    counts['water'] = _long_tiles(m, sea - deep, 2, water, rng, along='z', note='sea')
    counts['deep'] = _long_tiles(m, deep, 2, lambda r: DEEP, rng, along='z', note='sea')
    counts['surf'] = len(by.get('surf', ())) + len(spray)
    # the beach: smooth sand, a few larger stones flush or standing a plate proud
    beach = by.get('beach', set())
    stones = set()
    for (x, z) in sorted(beach):
        if rng.random() < 0.06 and all(c in beach and c not in stones for c in ((x, z), (x + 1, z), (x, z + 1),
                                                                               (x + 1, z + 1))):
            part = rng.choice(('14769', '15068', '15068'))
            m.add(part, rng.choice((lib2.LBG, lib2.DBG)), x, 2, z, rng.randrange(4), note='stone')
            stones |= {(x, z), (x + 1, z), (x, z + 1), (x + 1, z + 1)}
    counts['beach'] = len(beach)
    # the lawn: its edge to anything lower rolled in curved slopes (2 deep: high end in, low end at the edge, on a
    # plate), the rest big bricks in two greens
    grass = by.get('grass', set())
    low = by.get('beach', set()) | by.get('sea', set()) | by.get('surf', set()) | rock | by.get('slip', set())
    rolled = {}
    for (x, z) in sorted(grass):
        for (dx, dz, rot) in ((-1, 0, 3), (1, 0, 1), (0, -1, 2), (0, 1, 0)):
            # never along the base's own edge: there the slope's open end faced out as a hole (critic r1)
            on_edge = (z in (0, BASE_D - 1)) if dx else (x in (0, BASE_W - 1))
            if (x + dx, z + dz) in low and (x - dx, z - dz) in grass and (x, z) not in rolled \
                    and (x - dx, z - dz) not in rolled and not on_edge:
                rolled[(x, z)] = rolled[(x - dx, z - dz)] = (dx, dz, rot)
                break
    done = set()
    for (x, z), (dx, dz, rot) in sorted(rolled.items()):
        if (x, z) in done or (x + dx, z + dz) not in low:
            continue
        inner = (x - dx, z - dz)
        lo_x, lo_z = min(x, inner[0]), min(z, inner[1])
        m.add('3023b', lib2.DARK_GREEN, lo_x, 2, lo_z, 1 if dz else 0, note='lawn edge')
        m.add('11477', lib2.GREEN, lo_x, 3, lo_z, rot, note='lawn edge')
        done |= {(x, z), inner}
    dune = marram(m, beach, done, 2, rng, stones=stones)
    lib2.fill(m, beach - stones - dune, 2, SAND, rng, kind='tile', note='sand')
    counts['marram'] = len(dune)
    counts['grass'] = len(grass)
    counts['turf'] = turf(m, grass - done, 2, rng, keep=keep)
    # the path: two dark plates under granite flags, one border of dark tiles, a plate under the lawn's top
    path = by.get('path', set())
    border = by.get('border', set())
    lib2.fill(m, path | border, 2, lib2.DBG, rng, kind='plate', note='path bed')
    lib2.fill(m, path | border, 3, lib2.DBG, rng, kind='plate', note='path bed', along='x')
    lib2.fill(m, path, 4, DRESS, rng, kind='tile', note='flags')
    lib2.fill(m, border, 4, PLINTH, rng, kind='tile', note='path border')
    counts['path'] = len(path)
    return counts


def foam(m: Model, surf: set, sea: set, rng: random.Random) -> set:
    """The surf as one broken line of foam along the waterline (the lead's look at v15: a row of separate dots with
    gaps read as dots): down the shore, a 1 x 2 tile with rounded ends or a half round where two surf cells line up,
    corner rounds, rounded ends and 1 x 1 rounds between, every one touching the next, each turned its own way; now
    and then a white piece on the water a stud out. All white, one tile high, flush with the water. Returns the sea
    cells it took."""
    done, spray = set(), set()
    for (x, z) in sorted(surf, key=lambda c: (c[1], c[0])):
        if (x, z) in done:
            continue
        if (x, z + 1) in surf and (x, z + 1) not in done and rng.random() < 0.7:
            m.add(rng.choice(('1126', '1748')), lib2.WHITE, x, 2, z, rng.choice((1, 3)), note='surf')
            done |= {(x, z), (x, z + 1)}
        else:
            m.add(rng.choice(('98138', '25269', '24246')), lib2.WHITE, x, 2, z, rng.randrange(4), note='surf')
            done.add((x, z))
        if (x - 1, z) in sea and (x - 1, z - 1) not in spray and rng.random() < 0.3:
            m.add(rng.choice(('98138', '25269')), lib2.WHITE, x - 1, 2, z, rng.randrange(4), note='surf spray')
            spray.add((x - 1, z))
    return spray


def turf(m: Model, cells: set, y: int, rng: random.Random, keep=frozenset()) -> dict:
    """The lawn, one green: two layers of big plates crossed, then smooth turf of tiles in every size from 6 x 6 down
    (a lawn reads finished, not a field of studs), studded only where something stands on it (`keep`) and in a few
    rough patches. Its top is at y + 3. Returns counts."""
    cells = set(cells)
    lib2.fill(m, cells, y, lib2.GREEN, rng, kind='plate', note='lawn')
    lib2.fill(m, cells, y + 1, lib2.GREEN, rng, kind='plate', note='lawn', along='x')
    studs = set(keep) & cells
    # rough patches: a few 2 x 2 squares of studs, never touching another
    rough = set()
    for (x, z) in sorted(cells):
        sq = {(x, z), (x + 1, z), (x, z + 1), (x + 1, z + 1)}
        if rng.random() < 0.0 and sq <= cells - studs and not any(
                (a + dx, b + dz) in rough for (a, b) in sq for dx in (-1, 0, 1) for dz in (-1, 0, 1)):
            rough |= sq
    lib2.fill(m, studs | rough, y + 2, lib2.GREEN, rng, kind='plate', note='turf studs')
    lib2.fill(m, cells - studs - rough, y + 2, lib2.GREEN, rng, kind='tile', note='turf')
    return {'cells': len(cells), 'rough': len(rough)}


def marram(m: Model, beach: set, edge: set, y: int, rng: random.Random, stones=frozenset()) -> set:
    """Dune grass on the sand along the foot of the lawn's rolled edge: low tufts (a round plate with three leaves)
    in olive, sand green and green, in clumps of two or three, each a plate or two up on sand plates, so the heights
    vary. (Single tall dark stems read as periscopes or cobra heads: critic
    r1.) A tuft's leaves reach 18 LDU toward +x and +z, so no two stand within a stud of each other either way.
    Returns the cells it took from the sand."""
    sand = beach - set(stones)
    # the leaves spread over the next cells toward +x and +z at the tuft's height: those cells plain sand, a plate
    # under the tuft (on the sand's level its leaves ran into the tiles and the edge's slopes beside it)
    foot = [c for c in sorted(sand) if (c[0] + 2, c[1]) in edge
            and all((c[0] + i, c[1] + k) in sand for i in (0, 1) for k in (0, 1))]
    took, tufts = set(), []
    for (x, z) in foot:
        if rng.random() > 0.6:
            continue
        clump = [(x, z), (x, z + 2), (x - 2, z + 1)][:rng.choice((2, 3))]
        clump = [c for c in clump if c in foot
                 and all(max(abs(c[0] - t[0]), abs(c[1] - t[1])) >= 2 for t in tufts)]
        for c in clump:
            tufts.append(c)
    for (x, z) in tufts:
        colour = rng.choice((lib2.OLIVE_GREEN, lib2.OLIVE_GREEN, lib2.SAND_GREEN, lib2.GREEN))
        # a plate up or two: the heights vary
        lift = rng.choice((1, 1, 2))
        for q in range(lift):
            m.add('3024', SAND, x, y + q, z, note='dune')
        m.on_stud('32607', colour, x, y + lift, z, deg=0, note='dune grass')
        took.add((x, z))
    return took


def apron(m: Model, zn: dict, x0: int, z0: int, D: int, rng: random.Random, figures=()) -> dict:
    """The apron before the boat doors: a granite quay two courses of dark masonry high, granite flags 2 x 4 on it
    level with the boathouse floor, one dark kerb along its sea edge; steps at its front end down to the path. The
    quay runs on through the boat doors as the boathouse floor (six studs in), its bricks across the wall's line
    and the flags on over the threshold. Its sea face is broken where the slipway's hinges stand (on a stack two
    plates up). `figures`: cells (x, z) left studded for a figure's feet or the carriage's beds. Returns
    {'hinge_y': plates, 'hinge_x': cell}."""
    gz = z0 + (D - 6) // 2
    cells = {c for c, k in zn.items() if k == 'apron'} | {(x, z) for x in range(x0, x0 + 7) for z in range(gz, gz + 6)}
    xs = sorted({x for x, _ in cells})
    zs = sorted({z for _, z in cells})
    xa, za, zb = xs[0], zs[0], zs[-1]
    hinge_cells = {(xa, z) for z in range(gz, gz + 6)}
    body = cells - hinge_cells
    for course in range(2):
        yy = 2 + 3 * course
        # big bricks, each course's run the other way, so the two courses cross and tie the wall's line
        lib2.fill(m, body, yy, PLINTH, rng, kind='brick', note='quay', along='x' if course else 'z')
    # the slipway's hinge stacks: two plates up (its panel's top then meets the flags)
    for (x, z) in sorted(hinge_cells):
        m.add('3024', PLINTH, x, 2, z, note='hinge stack')
        m.add('3024', PLINTH, x, 3, z, note='hinge stack')
    # the flags: granite 2 x 4s and 2 x 2s, a dark kerb along the sea edge, studs left where figures stand
    kerb = {c for c in body if c[0] == xa}
    keep = set(figures) & body
    lib2.fill(m, body - kerb - keep, 8, DRESS, rng, kind='tile', note='flags')
    lib2.fill(m, kerb - keep, 8, PLINTH, rng, kind='tile', note='kerb')
    for c in keep:
        m.add('3024', DRESS, c[0], 8, c[1], note='flag')
    # steps at the front end down to the path: a course, a plate and a tile (the apron's 9 plates to the path's 4)
    steps = sorted(c for c, k in zn.items() if k == 'steps')
    if steps:
        xs2 = [c[0] for c in steps]
        z = steps[0][1]
        lib2.run(m, lib2.BRICK1, PLINTH, min(xs2), 2, z, len(xs2), 'x', rng, note='step')
        lib2.run(m, lib2.PLATE1, PLINTH, min(xs2), 5, z, len(xs2), 'x', rng, note='step')
        lib2.run(m, lib2.TILE1, DRESS, min(xs2), 6, z, len(xs2), 'x', rng, note='step')
    return {'hinge_y': 4, 'hinge_x': xa}


def _rz(a: float) -> tuple:
    c, s = math.cos(a), math.sin(a)
    return ((c, -s, 0), (s, c, 0), (0, 0, 1))


def slipway(m: Model, x_lo: int, x_hinge: int, gz: int, hinge_y: float, top_end: float, rng: random.Random) -> dict:
    """The timber slipway, the apron's edge down into the sea: a panel 6 wide on tilting hinges (3937/3938, turned
    so its pin runs along z: the roof's hinge, tipped down toward -x) at the apron's sea edge; on a plate of dark
    timber, planks across between two granite rails and timber sides, all flush tiles; the panel tipped so its
    far end's top meets the sea's surface; timber piles (round bricks on round plates) under its sides where the
    beach would leave it standing on nothing. Returns {'angle': degrees, 'under': f(x LDU) -> the underside}."""
    local = Model('slipway')
    L = x_hinge - x_lo + 1
    for z in (gz, gz + 2, gz + 4):
        local.add('3937', DBG, x_hinge, hinge_y, z, 3, note='slipway hinge base')
    tops = []
    for z in (gz, gz + 2, gz + 4):
        tops.append(local.add('3938', DBG, x_hinge, hinge_y + 1, z, 3, note='slipway hinge'))
    # the panel: one plate layer (6 wide), then the deck
    lib2.fill(local, {(x, z) for x in range(x_lo, x_hinge + 1) for z in range(gz, gz + 6)}, hinge_y + 3, TIMBER2,
              rng, kind='plate', note='slipway deck')
    yt = hinge_y + 4
    for z in (gz, gz + 5):
        _long_run(local, x_lo, x_hinge, z, yt, TIMBER, 'slipway side')
    for z in (gz + 1, gz + 4):
        _long_run(local, x_lo, x_hinge, z, yt, DRESS, 'slipway rail')
    # the planks one tone (every third darker read as a stripe from the Hero), their joints the texture
    for x in range(x_lo, x_hinge + 1):
        local.add('3069b', TIMBER, x, yt, gz + 2, 1, note='slipway plank')
    # the angle: the far end's top at top_end (LDU), about the hinges' pin
    pin = ((x_hinge + 0.5) * STUD, hinge_y * PLATE + 14)
    top0 = (yt + 1) * PLATE
    far = x_lo * STUD
    a = math.asin(max(0.0, (top0 - top_end) / (pin[0] - far)))
    R = _rz(a)
    for p in local.parts:
        part, colour, o, M, note = p['part'], p['colour'], p['origin'], p['M'], p['note']
        if 'hinge base' in note:
            m.add_at(part, colour, o, M, note=note, check=False)
            continue
        w = lib2.apply(R, (o[0] - pin[0], o[1] - pin[1], o[2]))
        m.add_at(part, colour, (w[0] + pin[0], w[1] + pin[1], w[2]), lib2.mul(R, M), note=note, check=False)
    under0 = (hinge_y + 3) * PLATE

    def under(xl: float) -> float:
        """The panel's underside over x (LDU)."""
        return pin[1] + (under0 - pin[1]) * math.cos(a) - (pin[0] - xl) * math.sin(a)
    return {'angle': round(math.degrees(a), 1), 'under': under}


def _long_run(m: Model, x_lo: int, x_hi: int, z: int, y: float, colour, note: str) -> None:
    at, left = x_lo, x_hi - x_lo + 1
    while left > 0:
        k = next(s for s in (8, 6, 4, 2, 1) if s <= left)
        m.add(lib2.TILE1[k], colour, at, y, z, 0, note=note)
        at += k
        left -= k


def piles(m: Model, cells: list, under, rng: random.Random) -> int:
    """A timber pile at each cell: round bricks (and round plates to make up) from the ground (y plates) up to just
    under the slipway's underside there (the lowest over the cell, 1 LDU clear). cells: [(x, z, ground y)]."""
    n = 0
    for (x, z, gy) in cells:
        top = min(under(x * STUD), under((x + 1) * STUD)) - 1.0
        yy = gy
        while (yy + 3) * PLATE <= top:
            m.add('3062b', TIMBER2, x, yy, z, note='pile')
            yy += 3
            n += 1
        while (yy + 1) * PLATE <= top:
            m.add('6141', TIMBER2, x, yy, z, note='pile')
            yy += 1
            n += 1
    return n


def boat_model() -> Model:
    """The pulling lifeboat, brick-built (a hull element's anti-studs sit inside its keel, so nothing could hold it
    to its carriage), in its own frame: 4 wide (x 0..3), its stern at z 0, its bow toward +z, 10 long. A navy
    bottom plate; white sides a brick high with a transom; the bow two sloped wedges (43720/43721, their sloped faces
    out) on the plate's last two rows, a decked bow (the double wedges 41747/41748 sat 1.2 LDU into any plate under
    them: the audit's exact shapes); two reddish brown thwarts across the gunwales, navy tiles along the rest of
    them."""
    b = Model('lifeboat')
    # double-ended, as a pulling lifeboat is: 14 long, the same sloped wedges at both ends (the stern's turned half
    # round), white sides a brick high between them, a navy bottom
    b.add('3032', NAVY, 0, 0, 2, 1, note='lifeboat bottom')              # 4 x 6, z 2..7
    b.add('3031', NAVY, 0, 0, 8, 0, note='lifeboat bottom')              # 4 x 4, z 8..11 (no navy 4 x 10)
    b.add('41768', lib2.WHITE, 0, 1, 0, 2, note='lifeboat stern')
    b.add('41767', lib2.WHITE, 2, 1, 0, 2, note='lifeboat stern')
    for x in (0, 3):
        b.add('3009', lib2.WHITE, x, 1, 4, 1, note='lifeboat side')     # z 4..9
    b.add('41767', lib2.WHITE, 0, 1, 10, 0, note='lifeboat bow')
    b.add('41768', lib2.WHITE, 2, 1, 10, 0, note='lifeboat bow')
    # floorboards between the sides, two thwarts across the gunwales, navy tiles along the rest of them
    for z in (4, 6, 8):
        b.add('3068b', TIMBER, 1, 1, z, note='lifeboat floor')
    # the ends pointed in plan, a pair of 4 x 2 wedges each (sloped wedges under a 2 x 4 deck tile read as a square
    # flat-topped box for a bow: critic r1); a red strake unbroken down each side, a 1 x 6 plate (red tiles on the
    # gunwale between the thwarts read as red seats: critic r2);
    # the thwarts across on the strake, white gunwale tiles between them
    for x in (0, 3):
        b.add('3666', lib2.RED, x, 4, 4, 1, note='lifeboat strake')
    # no wings on the ends: red, they made the bow a red deck (v18); white, their stud notches read as slots in
    # the bow's side (critic r4); the wedges' own studs are the decks
    for z in (5, 8):
        b.add('3710', TIMBER, 0, 5, z, 0, note='lifeboat thwart')
    for x in (0, 3):
        b.add('3070b', lib2.WHITE, x, 5, 4, note='lifeboat gunwale')
        b.add('3069b', lib2.WHITE, x, 5, 6, 1, note='lifeboat gunwale')
        b.add('3070b', lib2.WHITE, x, 5, 9, note='lifeboat gunwale')
    # no oars: shipped outside the gunwales in clips, their blades covered the bow and crossed the arch (critic r1)
    return b


lib2.BODY['4600'] = (-20, -8, -20, 20, 0, 20)        # a 2 x 2 plate with two wheel pins, placed by its plate
BOAT_LEN = 14


def lifeboat(m: Model, xb: int, zc: int, y: float, rng: random.Random) -> dict:
    """The lifeboat on its launching carriage: two axles under the boat's flat bottom, each a 2 x 2 stack (two dark
    plates) under a 2 x 2 plate with two wheel pins (4600) across the keel, a red wheel and black tyre on each pin at
    10159's offsets (each under one of the hull's sides, its face flush with the side, just clear of the flags), two
    more plates over it lifting the hull clear of the tyres; the boat's bottom on their studs. xb: the boat's bow
    cell along x (it points -x, toward the slipway), zc: the cell boundary its keel runs on (4 wide: zc - 2 ..
    zc + 1). The stacks stand on the flags' studded cells `cells` returns."""
    from detail import put
    beds = (xb + 6, xb + 9)                       # each axle's low x cell, under the boat's flat bottom
    for bx in beds:
        for q in (0, 1):
            m.add('3022', lib2.RED, bx, y + q, zc - 1, note='carriage bed')      # red: the chassis seen (critic r2)
        p = m.add('4600', lib2.DBG if lib2.made_in('4600', lib2.DBG) else lib2.BLACK, bx, y + 2, zc - 1, 1,
                  note='carriage axle')
        for side, rim in ((32, (0, 0, -1, 0, 1, 0, 1, 0, 0)), (-32, (0, 0, 1, 0, 1, 0, -1, 0, 0))):
            put(m, p, '4624', lib2.RED, (side, 5, 0), rim, note='carriage wheel')
            put(m, p, '3641', lib2.BLACK, (side, 5, 0), (0, 0, 1, 0, 1, 0, -1, 0, 0), note='carriage tyre')
        for q in (3, 4):
            m.add('3022', lib2.RED, bx, y + q, zc - 1, note='carriage bed')
    # the boat turned so its bow (its own +z) points -x: rot 3; placed by its low corner
    # placed by its hull's low corner (place_model's box would take the oars' blades, which hang a little lower)
    b = boat_model()
    R = lib2.rot_y(3)
    moved = [(p, lib2.apply(R, p['origin']), lib2.mul(R, p['M'])) for p in b.parts]
    los = [lib2.box_of(p['part'], M, o)[0] for (p, o, M) in moved if 'oar' not in p['note']]
    lo = tuple(min(v[i] for v in los) for i in range(3))
    shift = (xb * STUD - lo[0], (y + 5) * PLATE - lo[1], (zc - 2) * STUD - lo[2])
    for (p, o, M) in moved:
        m.add_at(p['part'], p['colour'], tuple(o[i] + shift[i] for i in range(3)), M, note=p['note'], check=False)
    return {'beds': beds, 'cells': {(x, z) for b in beds for x in (b, b + 1) for z in (zc - 1, zc)}}


def capstan(m: Model, at: tuple, lead: tuple, y: int) -> int:
    """The capstan that hauls the boat back up the slipway (the lead's look at v15: story and technique together),
    on the apron at the slipway's head: a dark round base, the drum a tan 2 x 2 round brick (the rope wound on it),
    a dark round cap and a smooth round top; its rope a tan bar from a clip on the flags before it (the fairlead)
    toward the carriage's bow axle, under the hull, clear of the tyres. Returns parts."""
    from detail import put
    n0 = m.count()
    x, z = at
    m.add('4032a', lib2.DBG, x, y, z, note='capstan')
    m.add('3941', SAND, x, y + 1, z, note='capstan drum')
    m.add('4032a', lib2.DBG, x, y + 4, z, note='capstan')
    # its bars: two timber bars out from the head in clips, a pinwheel pair (with none it read as a barrel: critic
    # r1); not toward the boat, whose hull is a stud off at this height
    for (cx, cz, rot) in ((x, z + 1, 0), (x + 1, z, 2)):
        c = m.add('61252', lib2.DBG, cx, y + 5, cz, rot, note='capstan bar clip')
        put(m, c, '87994', TIMBER, (0, 2, -20), (0, -1, 0, 1, 0, 0, 0, 0, 1), note='capstan bar')
    # the fairlead: a clip on a short dark post (a round brick), its rope 3 studs on toward the bow axle at x - 0.5
    # (turned 3, the clip's arm reaches -x: the rope runs beside the tyres, not through them)
    m.add('3062b', lib2.DBG, lead[0], y, lead[1], note='capstan fairlead post')
    c = m.add('61252', lib2.DBG, lead[0], y + 3, lead[1], 3, note='capstan fairlead')
    put(m, c, '30374', SAND, (0, 2, -20), (0, -1, 0, 1, 0, 0, 0, 0, 1), note='capstan rope')
    return m.count() - n0


def oculus(m: Model, gx: int, top: int, z: int, face: str = '-x', wall=WALL, trim=DRESS,
           glass=lib2.TRANS_LIGHT_BLUE) -> int:
    """A gable's centrepiece, a small round window in a stone surround (the lead's look at v15: "the classic face of
    these buildings"), built into a gable wall at column gx before its courses (gable.fill_gable lays them round
    it), its middle on the line z + 1. On the wall's top (plates, `top`) a plate in the wall's colour, then a 1 x 2
    with two side studs turned out (z, z + 1); on the studs a jumper in the trim turned out, its centre stud on the
    middle line; on that a 2 x 2 dish in the trim, its hollow out, and a round tile of glass in it. face: '-x' or
    '+x', the way the gable faces. (A 4 x 4 dish round a trans black one read as a loudspeaker and crowded the arch
    and the boards: critic r2; a course higher it hid under the boards as a knob: critic r3.) Returns parts."""
    n0 = m.count()
    sign = -1 if face == '-x' else 1
    m.add('3023', wall, gx, top, z, 1, note='oculus stack')
    m.add('11211', wall, gx, top + 1, z, 3 if sign < 0 else 1, note='oculus stack')
    stud = (top + 1) * PLATE + 14                   # the side studs' centre height (LDU)
    out = gx * STUD if sign < 0 else (gx + 1) * STUD   # the gable's outer face (LDU)
    mid = (z + 1) * STUD
    lo = lambda depth, thick: out - depth - thick if sign < 0 else out + depth   # a layer's low x, `depth` out
    m.add_face('3794b', trim, face, (lo(0, 8), stud - 10, z * STUD), 1, note='oculus')
    m.add_face('4740', trim, face, (lo(8, 8), stud - 20, mid - 20), 0, note='oculus surround')
    m.add_face('98138', glass, face, (lo(16, 8), stud - 10, mid - 10), 0, note='oculus glass')
    return m.count() - n0


def flagstaff(m: Model, x: int, z: int, y: float) -> int:
    """A white flagstaff on the lawn near the eaves' height: a mast of three round bricks, a 4L bar as its topmast
    (its foot in the top brick's hollow stud) and a red flag clipped to it by both clips (11055: its clips at its own
    top and 32 under). The flag flies across the +x gable's face line at the life ring's height: with nothing else
    across that line the ring left it bare (check_design's seam rule; seven bricks high, the flag flew over it)."""
    n = 3
    for k in range(n):
        m.add('3062b', lib2.WHITE, x, y + 3 * k, z, note='flagstaff')
    top = (y + 3 * n) * PLATE + 76                # the bar's top: its foot 4 LDU into the brick's hollow stud
    cx, cz = x * STUD + 10, z * STUD + 10
    m.add_at('30374', lib2.WHITE, (cx, top, cz), lib2.FACE['up'], note='flagstaff pole', check=False)
    # the flag flies toward the house (along x): flying toward the front, its sheet stood beside the life ring's
    # row with nothing across the line between (check_design's seam rule reads a line across the whole model)
    m.add_at('11055', lib2.RED, (cx, top, cz), lib2.yaw(-90), note='flag', check=False)
    return 4


def flower_bed(m: Model, cells: list, y: float, rng: random.Random) -> int:
    """A bed on the lawn under the window: dark tan earth a plate up, white and yellow five-petal flowers and green
    three-leaf plants in turn (each a stud's own; the leaves point away from the wall)."""
    n = 0
    cells = sorted(cells)
    for k, (x, z) in enumerate(cells):
        m.add('3024', lib2.DARK_TAN, x, y, z, note='bed')
        if k == len(cells) - 1:
            # the leaves reach 17 LDU toward +x and +z: at the bed's +x end, over the lawn a plate below them
            m.on_stud('32607', lib2.GREEN, x, y + 1, z, deg=0, note='bed plant')
        else:
            m.on_stud('24866', (lib2.WHITE, lib2.YELLOW)[k % 2], x, y + 1, z, note='bed flower')
        n += 2
    return n


def crew(m: Model, spots: list) -> int:
    """Crew in yellow oilskin jackets, navy trousers, orange life jackets and navy knit caps, the coxswain in a
    captain's cap: (x, z, y, rot) each, standing on two studs. (All yellow, jacket, legs and skin read as one yellow
    shape, undressed figures in hats: critic r1.)"""
    n = 0
    for k, (x, z, y, rot) in enumerate(spots):
        ids = lib2.minifig(m, x, y, z, rot, torso=lib2.YELLOW, legs=NAVY, hair=lib2.BLACK, note='crew')
        hat = m.parts[ids[-1]]
        hat['part'], hat['colour'] = ('12895' if k == 0 else '41334'), NAVY
        m.parts[ids[-2]]['part'] = '3626bp0c' if k == 0 else '3626bp01'      # a face: the coxswain's moustache
        # the life jacket at the torso's neck, as a set seats a neck accessory: the torso's own place and turn
        torso = m.parts[ids[3]]
        m.add_at('38781', 25, torso['origin'], torso['M'], note='crew life jacket', check=False)   # orange
        n += len(ids) + 1
    return n


def _long_tiles(m: Model, cells: set, y: float, colour_of, rng: random.Random, along='z', note='') -> int:
    """Long tiles over cells, row by row along `along` (1 x 8 down to 1 x 1), each its own colour."""
    rows = {}
    for (x, z) in cells:
        a, b = (x, z) if along == 'z' else (z, x)
        rows.setdefault(a, []).append(b)
    n = 0
    for a in sorted(rows):
        for seg in lib2._segments(sorted(rows[a])):
            at, left = seg[0], len(seg)
            first = rng.choice((2, 4, 6))
            while left > 0:
                c = colour_of(rng)
                # the longest tile made in the colour (trans dark blue comes no longer than 1 x 4)
                k = next(s for s in (8, 6, 4, 2, 1) if s <= min(left, first if at == seg[0] else 8)
                         and (s == 1 or lib2.made_in(lib2.TILE1[s], c)))
                if along == 'z':
                    m.add(lib2.TILE1[k], c, a, y, at, 1 if k > 1 else 0, note=note)
                else:
                    m.add(lib2.TILE1[k], c, at, y, a, 0, note=note)
                at += k
                left -= k
                n += 1
    return n


def build(seed: int = 5, measure: bool = True, parts=('house', 'roof', 'ground', 'slipway', 'boat')) -> tuple:
    """The lifeboat station (TECHNIQUES.md, "A lifeboat station"). Returns (model, info)."""
    m = Model('Lifeboat station')
    rng = random.Random(seed)
    x0, z0, L, D = HOUSE
    gz = z0 + (D - 6) // 2
    y = 2
    info = {}
    zn = coast_zones(x0, z0, L, D)
    xb = 11                                       # the boat's bow cell
    beds = (xb + 6, xb + 9)
    bed_cells = {(x, z) for b in beds for x in (b, b + 1) for z in (gz + 2, gz + 3)}
    # the coxswain at the capstan on the apron's front end, facing it (-x), a hand at its back end facing the boat
    crew_spots = [(17, z0 + D - 1, APRON_TOP, 3), (16, z0 - 1, APRON_TOP, 0)]
    figure_cells = {((x + i, z) if rot % 2 == 0 else (x, z + i)) for (x, z, _, rot) in crew_spots for i in (0, 1)}
    # the capstan at the slipway's head, beside the boat's bow axle, and the fairlead its rope runs through
    cap_at, lead_at = (14, z0 + D - 2), (16, z0 + D - 3)
    figure_cells |= {(cap_at[0] + i, cap_at[1] + k) for i in (0, 1) for k in (0, 1)} | {lead_at}
    # rocks at the waterline: one behind the slipway's foot, one out in the water before it (the Hero's foreground)
    # the outcrop behind the slipway runs from under the beach out into the sea, three layers at its heart (two
    # small heaps of slopes read as rubble on the water: critic r1); a small outlier in the water before it
    rocks = [(3, 1, ((0, 1, 1, 1, 0, 0), (1, 2, 2, 2, 1, 0), (1, 2, 3, 3, 2, 1), (1, 2, 3, 2, 2, 1),
                     (0, 1, 2, 2, 1, 0), (0, 0, 1, 1, 0, 0))),
             (1, 17, ((0, 1, 1, 0), (1, 2, 1, 1), (1, 1, 1, 0)))]
    rock_cells = {}
    for (rx, rz, rows) in rocks:
        hts = {(i, k): h for k, row in enumerate(rows) for i, h in enumerate(row) if h}
        rock_cells[(rx, rz)] = hts
        for (i, k) in hts:
            if zn.get((rx + i, rz + k)) in ('sea', 'surf', 'beach'):
                zn[(rx + i, rz + k)] = 'rock'
    for c in ((BUOY[0], BUOY[1]), (BUOY[0] + 1, BUOY[1]), (BUOY[0], BUOY[1] + 1), (BUOY[0] + 1, BUOY[1] + 1)):
        zn[c] = 'buoy'                          # no water tile: the buoy stands on the bed through the sea
    # what stands on the lawn, so the turf leaves studs there: the flagstaff, the lamp's round foot, the flower bed
    flag_at, lamp_at = (BASE_W - 3, BASE_D - 3), (16, 2)
    bed = [(x, z0 + D + 1) for x in range(x0 + 2, x0 + 6)]
    keep = {flag_at, *bed} | {(lamp_at[0] + i, lamp_at[1] + k) for i in (0, 1) for k in (0, 1)} \
        | {(BENCH[0] + i, BENCH[1] + k) for i in (0, 3) for k in (0, 1)}
    if 'ground' in parts:
        info["ground"] = coast(m, zn, rng, keep=keep)
        for n, ((rx, rz), hts) in enumerate(rock_cells.items()):
            hts = {c: h for c, h in hts.items() if zn.get((rx + c[0], rz + c[1])) == 'rock'}
            w_, d_ = max(c[0] for c in hts) + 1, max(c[1] for c in hts) + 1
            lib2.rockwork(m, rx, 2, rz, w_, d_, layers=max(hts.values()), seed=seed + n, heights=hts,
                          moss=((lib2.DARK_GREEN, 2), (lib2.OLIVE_GREEN, 1)))
    else:
        import gallery
        gallery.big_slab(m, 0, 0, BASE_W, BASE_D, 0, lib2.DBG, rng, note='base')
    bh = boathouse(m, x0, z0, L, D, y, rng)
    info['house'] = {k: v for k, v in bh.items() if k != 'holes'}
    ap = apron(m, zn, x0, z0, D, rng, figures=figure_cells | bed_cells)
    if 'slipway' in parts:
        # its far end's top 5 LDU over the sea's surface: its underside then clears the base's studs (resting on
        # them it read as a plate seated 8 degrees off its studs)
        sl = slipway(m, SLIP_X[0], ap['hinge_x'], gz, ap['hinge_y'], 4 * PLATE + 5, rng)
        info['slipway'] = {'angle': sl['angle']}
        under = sl['under']
        # piles under its sides where the ground leaves it standing on nothing, every third stud
        cells = [(x, z, 2) for x in range(SLIP_X[0] + 1, ap['hinge_x'] - 1, 3) for z in (gz, gz + 5)
                 if min(under(x * STUD), under((x + 1) * STUD)) - 1 >= 3 * PLATE]
        info['piles'] = piles(m, cells, under, rng)
    if 'boat' in parts:
        lifeboat(m, xb, gz + 3, APRON_TOP, rng)
        info['crew'] = crew(m, crew_spots)
        info['capstan'] = capstan(m, cap_at, lead_at, APRON_TOP)
    if 'ground' in parts:
        # the flagstaff on the lawn behind the apron, by the shore; a flower bed under the front window
        flagstaff(m, *flag_at, LAWN_TOP)
        flower_bed(m, bed, LAWN_TOP, rng)
        # a lamp behind the apron for a night launch; a red can buoy moored in the cove
        lib2.lamp_post(m, lamp_at[0], LAWN_TOP, lamp_at[1])
        # a crew bench on the back lawn under the windows, its back to the wall: dark legs, a reddish brown seat, a
        # lattice back
        bx, bz = BENCH
        for x in (bx, bx + 3):
            m.add('3004', TIMBER2, x, LAWN_TOP, bz, 1, note='bench leg')
        m.add('3020', TIMBER2, bx, LAWN_TOP + 3, bz, 0, note='bench')
        m.add('2431', TIMBER, bx, LAWN_TOP + 4, bz, 0, note='bench seat')
        m.add('3633', TIMBER, bx, LAWN_TOP + 4, bz + 1, 0, note='bench back')
        bx, bz = BUOY
        m.add('3941', lib2.RED, bx, 2, bz, note='buoy')
        m.add('3942b' if '3942b' in lib2.catalogue() else '3942', lib2.RED, bx, 5, bz, note='buoy top')
    if 'roof' in parts:
        # the +x gable's light, up in the gable over the walls (lower, its sides stood across the boat doors'
        # opening): a plain frame on a granite sill a stud proud... set before the roof, so the gable's sill and
        # courses go round it (gable.fill_gable), a granite lintel over it
        X, Z = x0 + L - 1, z0 + D // 2 - 1
        m.add('32028', DRESS, X, bh['top'], Z, 1, note='gable light sill')
        f = m.add('60592', lib2.WHITE, X, bh['top'] + 1, Z, 1, note='window')
        from detail import put, ID
        put(m, f, '60601', lib2.TRANS_CLEAR, (0, 0, 0), ID, note='window glass')
        m.add('98283', DRESS, X, bh['top'] + 7, Z, 1, note='gable light lintel')
        oculus(m, x0, bh['top'], z0 + D // 2 - 1)
        r = roof(m, x0, bh['top'], z0, L, D, style=QUIET_SLATE, seed=seed, gable_colour=WALL, lower='scallop',
                 measure=measure)
        info.update({k: v for k, v in r.items() if k not in ('under',)})
    return m, info


def measure(m: Model, info: dict) -> dict:
    import vocab
    import signalbox
    g = info.get('gaps', {})
    return {'parts': m.count(), 'problems': m.problems[:8],
            'boards': {k: v for k, v in info.get('boards', {}).items() if k != 'bosses'},
            'pitch': info.get('pitches') or info.get('pitch'),
            'gaps': {k: g.get(k) for k in ('gable_lo', 'gable_hi', 'ridge', 'apex_step', 'closed')},
            'seams': signalbox.seams(m)[:6], 'floating': [m.parts[i]['note'] for i in m.floating()[:8]],
            'shapes': len({p['part'] for p in m.parts if not vocab.skipped(p['part'])})}


def main(argv: list[str]) -> int:
    import json
    out = Path(argv[0]) if argv else Path('.')
    out.mkdir(parents=True, exist_ok=True)
    what = argv[1] if len(argv) > 1 else 'module'
    if what == 'house':
        m, info = test_house(*(int(v) for v in argv[2:4]))
    elif what == 'build':
        m, info = build()
    else:
        m, info = module(lower=argv[2] if len(argv) > 2 else 'scallop',
                         backing=int(argv[3]) if len(argv) > 3 else None)
    path = m.write_ldr(out / f'lifeboat_{what}.ldr', title='Kittiwake Cove Lifeboat Station' if what == 'build'
                       else 'Lifeboat station: technique close-up')
    print(json.dumps(measure(m, info), default=str))
    print(path)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
