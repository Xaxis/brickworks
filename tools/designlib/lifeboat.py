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
from lib2 import Model, STUD, PLATE  # noqa: E402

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
           backing=None) -> dict:
    """Bargeboards down both verges of both halves (module docstring), tipped with each half. lower: the board's
    lower lane, 'tiles' (a plain board) or 'scallop' (lobes of quarter-round tiles, the backing showing between
    them: in a darker colour they read as a fretted board's cut-outs). Returns {'brackets', 'plates', 'tiles',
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

            def tipped(part, lowx, ylo, rs, spin, note):
                local = Model('board')
                c = backing if 'backing' in note else colour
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
            for ln in pieces:
                rs = eave_first[k:k + ln]
                laid.append(tipped(PLATE2_ALONG[ln], bx, u - 20, rs, 0 if ln == 1 else 1, 'bargeboard backing'))
                k += ln
            # brackets under the verge column, every row the backing covers but the eave's (under the tail's curve)
            for r in eave_first[1:k_end]:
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
                    t = tipped(TILE1_ALONG[ln], tx, ylo, rs, 0 if ln == 1 else 1, 'bargeboard')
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
    (15712) turned square to the world, its clip upright; in the clip the foot of a 3L bar that runs up through two
    round bricks stacked just over the clip (each one's hollow stud a bore round the bar) to the top one's hollow
    stud, a cone over them. centre: the seat's studded face (world LDU), side: -1 the stud faces -x, 1 faces +x.
    Nothing hangs under the clip: the finial's column then stands beside the board's for 3 plates only (the clip's
    tile to the apex), under check_design's seam rule (6). Returns the parts laid."""
    cx, cy, cz = centre
    M = CLIP_UP[side]
    o = (cx + 8 * side, cy, cz)                 # the clip tile's top, a plate before the board's tiles
    m.add_at('15712', colour, o, M, note=note + ' clip', check=False)
    bx = cx + 14 * side                         # the clip's bore: 6 over the tile's top
    # the round bricks clear of the clip's tile (it spans 10 LDU each way along the bar); the bar's foot fills the
    # clip, its top 2 LDU under the upper brick's top, in that brick's hollow stud
    top = cy + 58                               # the upper round brick's top
    m.add_at('87994', colour, (bx, top - 2, cz), lib2.FACE['up'], note=note + ' bar', check=False)
    m.add_at('3062b', colour, (bx, top - 24, cz), lib2.FACE['up'], note=note, check=False)
    m.add_at('3062b', colour, (bx, top, cz), lib2.FACE['up'], note=note, check=False)
    m.add_at('4589', colour, (bx, top + 24, cz), lib2.FACE['up'], note=note + ' cone', check=False)
    return 5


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
    else:
        m, info = module(lower=argv[2] if len(argv) > 2 else 'scallop',
                         backing=int(argv[3]) if len(argv) > 3 else None)
    path = m.write_ldr(out / f'lifeboat_{what}.ldr', title='Lifeboat station: technique close-up')
    print(json.dumps(measure(m, info), default=str))
    print(path)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
