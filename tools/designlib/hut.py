"""hut: an alpine ski hut high on a slope in deep snow (showcase18, 2026-12-30).

A one-storey refuge of logs laid flat on a rubble base, sunk into a snowy slope to its base at the back, under a
steep roof heavy with snow; a stone chimney smoking at the gable, skis in a rack by the door, a figure sweeping the
stoop, split logs stacked by the chimney, a sled, two firs grouped on the slope. The judges' and the lead's
complaints are its problems, each answered as the official sets and the better MOCs build (TECHNIQUES.md, "An
alpine ski hut"):

- **Logs that run level** (`log_walls`): 1 x 4 log bricks on their sides between timber posts of side-stud bricks,
  four logs to a band, round sawn ends at the corners, the front and back owning the corners; ties from the posts
  into the room where a line would otherwise run through six plates (check_design's seam).
- **Snow that is a load, not a lid** (`snow_dress`): thick at the eave and rolling over it in curved slopes, the
  lip run by run deeper or shallower with inverted curves and round plates hanging under it, a taper into a field
  of 2-wide tiles in two depths, the dark roof showing where the wind scoured it near the ridge, snow on the
  bargeboards' tops.
- **A chimney of stone** (`stone_chimney`): a bonded breast against the gable tapering once to a 2 x 3 stack just
  over the ridge, a slab cap, a soft plume of round parts leaning downwind.
- **Firs that taper** (`fir`): rings of 45 degree slopes narrowing up a round-brick trunk, the snow a white plate
  two studs narrower on each ring, a cone and a white tip.
- **A slope, not a stand** (`hill`, `scene`): terraces a brick apart, hollow, their faces in long bricks, drifts at
  the foot of each rise, a trodden path down from a stone stoop with a step, footprints and red snow poles.

    python3 tools/designlib/hut.py OUTDIR scene      the whole model (hut.ldr) and its motion, Close the shutters
    python3 tools/designlib/hut.py OUTDIR hutroof    the refuge alone on a stand (modules one and two)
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
import lifeboat
import signalbox  # noqa: E402
import detail  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402

SNOW = lib2.WHITE
LOG = lib2.REDDISH_BROWN          # the logs
TIMBER = lib2.DARK_BROWN          # the sill beam, the bargeboards, the gable's posts
SHUTTER = lib2.RED                # 3856 is made in red, green, reddish brown, dark orange
FRAME = lib2.WHITE                # window frames
LIT = 191                         # bright light orange: the lamp-lit wall seen through the glass
STONE = ((lib2.LBG, 5), (lib2.DBG, 4))

STONE_COURSES = 3


# -- the roof's snow -----------------------------------------------------------------------------------------------

PLATE4 = {4: '3031', 6: '3032', 8: '3035', 10: '3030', 12: '3029'}
TILE2 = {2: '3068b', 4: '87079', 6: '69729'}


def _strip(m: Model, table: dict, x0: int, L: int, y: float, z: int, rng: random.Random, note: str) -> int:
    """A strip L long along x from (x0, z) of the table's wide parts (each its width deep along z), random
    lengths; an odd stud left at the end of a 2-wide table is a 2 x 1 turned, of a 4-wide one a 4 x 1 (two 1 x 4s
    don't exist as one: a 1 x 4 plate turned)."""
    n, at = 0, 0
    while at < L:
        fits = [k for k in sorted(table, reverse=True) if k <= L - at]
        if not fits:
            depth = 4 if table is PLATE4 else 2
            part = {4: '3710', 2: '3023b' if table is lib2.PLATE2 else '3069b'}[depth]
            m.add(part, SNOW, x0 + at, y, z, 1, note=note)
            at += 1
        else:
            k = rng.choice(fits[:2])
            m.add(table[k], SNOW, x0 + at, y, z, 0, note=note)
            at += k
        n += 1
    return n


def _curves(m: Model, x0: int, L: int, y: float, z: int, rot: int, note: str) -> int:
    """Curved slopes over two rows from (x0, z) along x, rolling down toward rot's side: 2 x 2s, a 2 x 1 for an odd
    stud."""
    n, at = 0, 0
    while at < L:
        if L - at >= 2:
            m.add('15068', SNOW, x0 + at, y, z, rot, note=note)
            at += 2
        else:
            m.add('11477', SNOW, x0 + at, y, z, rot, note=note)
            at += 1
        n += 1
    return n


def snow_dress(m: Model, x0: int, L: int, y: int, r: int, side: int, rng: random.Random, k: int):
    """One course of a half's snow (lib2's dress hook: the half's flat frame, its eave toward +z on the front, side
    1, and -z on the back, side 0; y the panel's top). The lead read v4's roof as a flat white lid with a thin lip
    (look 19:30Z): the snow is now a load, thick at the eave and rolling over it. The eave course (k 0) lays, over
    the half's two outer rows and two rows past its edge, a 1 x 4 plate; on it inside a plate and a tile (the load
    three plates deep) and outside a 2 x 1 curved slope rolling down to the edge; under the overhang, most columns,
    an inverted curved slope or a round plate hanging, so the snow's edge is a rounded roll hanging past the roof,
    not a slab's square end; a run in three hangs a row further over. k 2 lays the taper over its row and the
    next: a plate and a curved slope falling toward the ridge, so the load thins into the field. The field is
    2-wide tiles in two depths stepping down the roof, and at the top a pillow rounding over to the bare dark ridge.
    Courses 1 and 3 are the eave's and the taper's."""
    out = 1 if side == 1 else -1
    rot_out, rot_in = (0, 2) if side == 1 else (2, 0)
    if k in (1, 3):
        return
    if k == 0:
        lo4 = min(r - out, r + 2 * out)
        _strip(m, PLATE4, x0, L, y, lo4, rng, 'snow cornice')
        _strip(m, lib2.PLATE2, x0, L, y + 1, min(r - out, r), rng, 'snow load')
        _strip(m, TILE2, x0, L, y + 2, min(r - out, r), rng, 'snow load')
        # the lip, run by run: mostly two rows past the panel, rolling over in curved slopes, curved 1 x 2s
        # (inverted) and round 1 x 1s hanging under it; a run in three a row further over, the roll on a plate
        # hung under the lip's edge (the lead, 20:45Z: an even lip read as a white board's edge)
        at = 0
        while at < L:
            n = min(rng.choice((2, 2, 3, 4)), L - at)
            clear = side == 1 and any(x0 + at + i in EAVE_CLEAR for i in range(n))
            deep = at and at + n < L and rng.random() < 0.35 and not clear
            x = x0 + at
            if deep:
                _strip(m, lib2.PLATE2, x, n, y - 1, min(r + 2 * out, r + 3 * out), rng, 'snow lip')
                lib2.run(m, lib2.PLATE1, SNOW, x, y, r + 3 * out, n, 'x', rng, note='snow lip')
                _curves(m, x, n, y + 1, min(r + 2 * out, r + 3 * out), rot_out, 'snow cornice')
                lib2.run(m, lib2.PLATE1, SNOW, x, y + 1, r + out, n, 'x', rng, note='snow load')
                lib2.run(m, lib2.TILE1, SNOW, x, y + 2, r + out, n, 'x', rng, note='snow load')
                for i in range(n):
                    if rng.random() < 0.6:
                        m.add('24201', SNOW, x + i, y - 3, min(r + 2 * out, r + 3 * out), rot_out,
                              note='snow cornice under')
                    else:
                        m.add('6141', SNOW, x + i, y - 2, r + 3 * out, note='snow hanging')
            else:
                _curves(m, x, n, y + 1, min(r + out, r + 2 * out), rot_out, 'snow cornice')
                for i in range(n):
                    if side == 1 and x + i in EAVE_CLEAR:
                        continue                          # over the door and the window: their light shows
                    if rng.random() < 0.65:
                        m.add('24201', SNOW, x + i, y - 2, min(r + out, r + 2 * out), rot_out,
                              note='snow cornice under')
                    elif rng.random() < 0.6:
                        m.add('6141', SNOW, x + i, y - 1, r + 2 * out, note='snow hanging')
            at += n
        return
    if k == 2:
        _strip(m, lib2.PLATE2, x0, L, y, min(r, r - out), rng, 'snow taper')
        _curves(m, x0, L, y + 1, min(r, r - out), rot_in, 'snow taper')
        return
    # the field: 2-wide tiles over two courses at once (rows of 1 x tiles were 48 parts of a 1100-part scene), in
    # two depths: the lower pair mostly a plate thicker, now and then the pair over it too, so the snow's top
    # steps down the roof in a long line that jogs (the lead's look at module 3: the field read as one slab from
    # far off; random thick runs read as a patchwork). The top pair is the pillow: curved slopes falling to the
    # ridge, the snow rounding over it on both sides, the dark ridge between (the wind took the snow off it)
    top = FIELD_TOP[side]
    pill = top - 1                                        # the pillow's pair: (top - 1, top)
    lo = r if side == 0 else r - 1
    if k == pill:
        _curves(m, x0, L, y, lo, rot_in, 'snow pillow')
        return
    if k == top or (k % 2 == 1 and k - 1 >= 4 and k - 1 != pill - 1):
        return                                            # laid with the course below
    if k + 1 == pill:
        _field_row(m, x0, L, y, r, rng, k)
        return
    p_thick = THICK.get(k, 0.0)
    at = 0
    while at < L:
        fits = [s_ for s_ in (6, 4, 2) if s_ <= L - at]
        if not fits:
            lib2.run(m, lib2.TILE1, SNOW, x0 + at, y, lo, L - at, 'x', rng, note=f'snow {k}')
            lib2.run(m, lib2.TILE1, SNOW, x0 + at, y, lo + 1, L - at, 'x', rng, note=f'snow {k}')
            break
        s_ = rng.choice(fits[:2])
        thick = rng.random() < p_thick
        if thick:
            # a lump of snow, its downhill edge rounding off (a square-ended slab read as a loose board, critic 1)
            m.add(lib2.PLATE2[s_], SNOW, x0 + at, y, lo, 0, note='snow drift layer')
            _curves(m, x0 + at, s_, y + 1, lo, rot_out, 'snow lump')
        elif side == 1 and p_thick > 0.5:
            # a thin run in the front's mostly thick course: a plate under its tiles, so the course's top runs on
            # (a white dip there read as a lost part, critics 2-3; shingles showing in it as a hatch, critic 4)
            m.add(lib2.PLATE2[s_], SNOW, x0 + at, y, lo, 0, note='snow drift layer')
            m.add(TILE2[s_], SNOW, x0 + at, y + 1, lo, 0, note=f'snow {k}')
        else:
            m.add(TILE2[s_], SNOW, x0 + at, y, lo, 0, note=f'snow {k}')
        at += s_


def _field_row(m: Model, x0: int, L: int, y: int, r: int, rng: random.Random, k: int):
    at = 0
    while at < L:
        fits = [s for s in (8, 6, 4, 3, 2, 1) if s <= L - at]
        s = rng.choice(fits[:3])
        m.add(lib2.TILE1[s], SNOW, x0 + at, y, r, 0, note=f'snow {k}')
        at += s


FIELD_TOP = {0: 8, 1: 9}          # the top course of each half's field (the back's courses run 0-8, the front's 0-9)
THICK = {4: 0.7, 6: 0.3}         # the chance a run of a field pair is a plate thicker, by the pair's lower course
EAVE_CLEAR: set = set()           # the front eave's columns over the door and window (hut() sets them): no deep lip


def _cap(m: Model, x0: int, L: int, y: int, r: int, rng: random.Random):
    """The ridge: one run of dark tiles on the front's top row, bare where the wind took the snow off it."""
    lib2.run(m, lib2.TILE1, TIMBER, x0, y, r, L, 'x', rng, note='ridge bare')


def _verge_cornice(m: Model, vx: int, side: int, y: int, rows: list, front: bool, rng: random.Random) -> bool:
    """The +x verge's snow rolling over its bargeboard (the lead's look at module 3: a cornice on one verge): a run
    of plates down the verge stud; on it, two rows at a time, a 2 x 2 plate reaching a stud past the panel's end
    over the board's top (the board stands 4 LDU over the panel, the plate's underside 4 over the board), and on that
    a curved slope falling outward (a curved slope's studs are under its low end, the audit: held over the board by
    the plate, not by the verge); one break midway in a run of six or more, tiles there (lumps alternating with
    tiles read as teeth, critic 2). The -x verge (the chimney's) keeps lib2's flat tiles. True when it laid it."""
    if side < 0:
        return False
    for seg in _segments(rows):
        lib2.run(m, lib2.PLATE1, SNOW, vx, y, seg[0], len(seg), 'z', rng, note='verge cornice bed')
        at, gap = 0, (len(seg) // 2) // 2 * 2 if len(seg) >= 6 else -1
        while at < len(seg):
            two = len(seg) - at >= 2
            if at != gap:
                m.add('3022' if two else '3023b', SNOW, vx, y + 1, seg[0] + at, 0, note='verge cornice plate')
                m.add('15068' if two else '11477', SNOW, vx, y + 2, seg[0] + at, 1, note='verge cornice')
            else:
                lib2.run(m, lib2.TILE1, SNOW, vx, y + 1, seg[0] + at, 2 if two else 1, 'z', rng, note='verge snow')
            at += 2 if two else 1
    return True


lib2.ROOF_STYLES['hut_snow'] = dict(lib2.ROOF_STYLES['tile'], under=TIMBER, colours=((SNOW, 1),), cap_colour=TIMBER,
                                    ridge_colour=TIMBER, dress=snow_dress, cap=_cap, cap_lift='match',
                                    verge_runs=True, verge_dress=_verge_cornice)


def snow_roof(m: Model, x: int, y: int, z: int, length: int, depth: int, seed: int = 1, gable_colour=LOG,
              timber=TIMBER, board=TIMBER, measure: bool = True, upper=SNOW) -> dict:
    """The hut's roof: lib2's closed hinged ridge mitred (gable.py), two eave rows past each wall for the lip, the
    snow dressing above, the verges flat white tiles over bargeboards hung on brackets (lifeboat.boards), the board's
    upper lane white (the snow lying over the verge, a band as thick as the board's dark lower lane: from the gable
    a dark board alone hid the snow's depth, v1), a timber peg at each apex (a finial's cone read as a spike, v2),
    the gables filled studs up to the halves (gable.fill_gable) in the logs' colour with dark posts. Returns
    hinged_roof's info with 'boards' and, measured, 'gaps' (ridgegap)."""
    rng = random.Random(seed * 7 + 3)
    n0 = m.count()
    # the panel two layers of the biggest plates held through the hinges' cells, two hinges an eave (the
    # woven 2-wide panel and a hinge each three were 140 parts no one sees, under 1100 for the whole)
    info = lib2.hinged_roof(m, x, y, z, length, depth, style='hut_snow', seed=seed, closed=True, boards=SNOW,
                            gable=None, mitre=True, verge_plates=0, overhang=2, hinge_step=12,
                            panel=lambda mm, cells, yy, colour, r_, note, held: bed(mm, cells, yy, colour, r_, note,
                                                                                   support=held, jitter=0.85))
    sv = info.get('solved')
    if sv is None:
        return info
    apex = (z + depth / 2) * STUD
    info['boards'] = bd = lifeboat.boards(m, sv, y, board, rng, apex, lower='tiles', upper=upper, bracket_step=3)
    info['finials'] = 0
    for c, side in bd['bosses']:
        if side < 0:                                      # the chimney's stack stands by the -x verge's apex
            continue
        o = (c[0] + 8 * side, c[1], c[2])                 # the round tile's top, a plate out from the seat's face
        m.add_at('98138', timber, o, lib2.FACE['-x' if side < 0 else '+x'], note='verge peg', check=False)
        info['finials'] += 1
    for gx in (x, x + length - 1):
        gable.fill_gable(m, gx, y, z, depth, gable_colour, timber, rng, info['under'])
    info['gable_top'] = sum(gable.fill_gable_top(m, gx, y, z, depth, gable_colour, rng, apex, info['under'])
                            for gx in (x, x + length - 1))
    # what is not made in the asked colour takes the nearest dark one (the hidden brackets, an apex slope)
    for p in m.parts[n0:]:
        if not lib2.made_in(p['part'], p['colour']):
            bad = f"{p['part']} is not made in colour {p['colour']}"
            p['colour'] = next(c for c in (LOG, lib2.BLACK, lib2.DBG, SNOW) if lib2.made_in(p['part'], c))
            m.problems = [q for q in m.problems if not q.startswith(bad)]
    if measure:
        import ridgegap
        info['gaps'] = ridgegap.measure(ridgegap.of_model(m), gables=(x * STUD, (x + length) * STUD))
    return info


# -- the walls -----------------------------------------------------------------------------------------------------

WALLS = ('front', 'back', 'left', 'right')
FACE_ROT = {'front': 0, 'back': 2, 'left': 3, 'right': 1}      # a headlight brick's stud (and a stone) outward


def _cells(wall: str, x0: int, z0: int, W: int, D: int, lo: int, hi: int) -> list:
    """The cells of a wall from place lo to hi (along x for front and back, along z for the sides; may run past
    the corners)."""
    if wall == 'front':
        return [(x0 + a, z0 + D - 1) for a in range(lo, hi + 1)]
    if wall == 'back':
        return [(x0 + a, z0) for a in range(lo, hi + 1)]
    if wall == 'left':
        return [(x0, z0 + a) for a in range(lo, hi + 1)]
    return [(x0 + W - 1, z0 + a) for a in range(lo, hi + 1)]


def _segments(places: list) -> list:
    out, cur = [], []
    for p in sorted(places):
        if cur and p != cur[-1] + 1:
            out.append(cur)
            cur = []
        cur.append(p)
    if cur:
        out.append(cur)
    return out


def _lay(m: Model, part: str, colour, wall: str, a: int, x0: int, z0: int, W: int, D: int, y: float, note: str):
    """A part n long along the wall at place a (its low end), turned to lie along it."""
    (cx, cz) = _cells(wall, x0, z0, W, D, a, a)[0]
    rot = FACE_ROT[wall] if wall in ('front', 'back') else (1 if wall == 'right' else 3)
    # 1 x n parts lie along x at rot 0/2 and along z at rot 1/3; their low corner is the cell
    return m.add(part, colour, cx, y, cz, rot, note=note)


OUT = {'front': (0, 1), 'back': (0, -1), 'left': (-1, 0), 'right': (1, 0)}
HIDDEN = {8: '3008', 6: '3009', 4: '3010', 3: '3622', 2: '3004', 1: '3005'}


def rubble_ring(m: Model, x0: int, z0: int, W: int, D: int, y: int, courses: int, rng: random.Random,
                tones=STONE, stones=((lib2.LBG, 3), (lib2.DBG, 2), (lib2.DARK_TAN, 1)), tops: dict | None = None,
                hidden_colour=lib2.DBG) -> dict:
    """A rough stone base a stud thick round four walls: courses of embossed bricks (98283, 15533), grille bricks
    and 1 x 1s in two greys, the corners bonded long and short course by course; most 1 x 1s headlight bricks
    whose recessed stud carries a stone proud (a round plate, a round tile, a quarter round or a cheese slope), some
    side-stud bricks with a round tile (detail.masonry_wall's rubble, round four walls). tops: what stands outside
    each cell, its top in plates (the hill's): a stretch of course the ground hides is plain bricks, and one it
    reaches into has no stone proud (a stone would run into the snow). Returns {'shown', 'hidden'} stretches."""
    tm = lib2.mix(*tones)
    sm = lib2.mix(*stones)
    tops = tops or {}
    joints = {w: set() for w in WALLS}
    PARTNER = {'back': 'front', 'right': 'left'}
    out = {'shown': 0, 'hidden': 0}
    for c in range(courses):
        yy = y + 3 * c
        below = {w: set(v) for w, v in joints.items()}
        for wall in WALLS:
            n = W if wall in ('front', 'back') else D
            own = (c % 2 == 0) == (wall in ('front', 'back'))
            lo, hi = (0, n - 1) if own else (1, n - 2)
            d = OUT[wall]

            def ground(a):
                (cx, cz) = _cells(wall, x0, z0, W, D, a, a)[0]
                return tops.get((cx + d[0], cz + d[1]), 0)
            # no 1 x 1 at a course's ends: the corner's long piece crosses the line inside the other wall, which
            # otherwise runs on through every course (check_design's seam, v2)
            # and never where the facing wall is jointed now and both were below: a line both walls leave open two
            # courses running is crossed by nothing for six plates (check_design's seam, v4's base)
            p = PARTNER.get(wall)
            must = {j - lo for j in (below[p] & below[wall] & joints[p])} if p else set()
            avoid = {j - lo for j in joints[wall]} | {1, hi - lo} | must

            def cut(avail, **kw):
                got = lib2.split(hi - lo + 1, avail, rng, avoid, **kw)
                return got if not lib2.joints_of(got) & must else lib2.split(hi - lo + 1, avail, rng, must, **kw)
            if all(ground(a) >= yy + 3 for a in range(lo, hi + 1)):
                pieces = cut([8, 6, 4, 3, 2])
                joints[wall] = {lo + j for j in lib2.joints_of(pieces)}
                at = lo
                for k in pieces:
                    _lay(m, HIDDEN[k], hidden_colour, wall, at, x0, z0, W, D, yy, 'stone under the snow')
                    at += k
                out['hidden'] += 1
                continue
            # rubble: split, then most of the inner 1 x 2s broken into two stones (split keeps to the longest
            # pieces that miss the joints below, and a face of long blocks read as dressed stone, v2)
            # a break never on a joint of the course below (two courses jointed alike are a line nothing crosses
            # for six plates, check_design's seam: v4's base had two)
            pieces, at = [], 0
            for k in cut([4, 2, 1], prefer_long=False):
                inner = 0 < at and at + k < hi - lo + 1
                ways = [w for w in (([1, 1],) if k == 2 else ([1, 2, 1], [2, 1, 1], [1, 1, 2]) if k == 4 else ())
                        if not {at + j for j in lib2.joints_of(w)} & avoid]
                if inner and ways and rng.random() < (0.7 if k == 2 else 0.6):
                    pieces += rng.choice(ways)
                else:
                    pieces.append(k)
                at += k
            out['shown'] += 1
            joints[wall] = {lo + j for j in lib2.joints_of(pieces)}
            at = lo
            for k in pieces:
                colour = tm(rng)
                if k == 1 and ground(at) > yy:
                    (cx, cz) = _cells(wall, x0, z0, W, D, at, at)[0]
                    m.add('3005', detail.col('3005', colour, lib2.LBG), cx, yy, cz, note='stone')
                elif k == 4:
                    _lay(m, '15533', detail.col('15533', colour, lib2.LBG), wall, at, x0, z0, W, D, yy, 'stone')
                elif k == 2:
                    part = '2877' if rng.random() < 0.3 else '98283'
                    _lay(m, part, detail.col(part, colour, lib2.LBG), wall, at, x0, z0, W, D, yy, 'stone')
                else:
                    (cx, cz) = _cells(wall, x0, z0, W, D, at, at)[0]
                    kind = rng.random()
                    if kind < 0.6:
                        i = m.add('4070', detail.col('4070', colour, lib2.LBG), cx, yy, cz, FACE_ROT[wall],
                                  note='stone headlight')
                        # square or sloped, never round: a round tile on the stone read as a button (v3)
                        stone = rng.choices(('3070b', '3024', '54200'), (3, 2, 3))[0]
                        detail.put(m, i, stone, detail.col(stone, sm(rng), lib2.LBG),
                                   detail.CHEESE_ON_HEADLIGHT if stone == '54200' else detail.ON_HEADLIGHT,
                                   detail.SIDE, note='stone proud')
                    elif kind < 0.85:
                        i = m.add('87087', detail.col('87087', colour, lib2.LBG), cx, yy, cz, FACE_ROT[wall],
                                  note='stone side stud')
                        detail.put(m, i, '3070b', detail.col('3070b', sm(rng), lib2.LBG), detail.ON_SIDE_STUD,
                                   detail.SIDE, note='stone proud')
                    else:
                        m.add('3005', detail.col('3005', colour, lib2.LBG), cx, yy, cz, note='stone')
                at += k
    return out


# 3853's two shutters (3856) folded back flat against the wall beside the frame (open), each clip on its pin
# (3853's pins stand at x +-40, z -12 in its own frame; 10036's file has them 0.3 and 3 LDU off, which the app
# reads as resting, not hinged, and its turns close them over the glass); and its glass (3855b) as 4886 seats it:
# in the frame's own LDraw frame. Closed, each turns a half turn about its pin.
SHUTTER_L = ((-40, 0, -12), (0, 0, 1, 0, 1, 0, -1, 0, 0))
SHUTTER_R = ((40, 0, -12), (0, 0, -1, 0, 1, 0, 1, 0, 0))
GLASS = ((0, 34, -4), (-1, 0, 0, 0, 1, 0, 0, 0, -1))


def window(m: Model, wall: str, a: int, x0: int, z0: int, W: int, D: int, y: float, shutter=SHUTTER,
           frame=FRAME, note: str = 'window') -> dict:
    """A 1 x 4 x 3 window with shutter tabs (3853) in the wall at place a (its low end), its glass in it and two
    shutters on its hinges, folded back flat against the logs beside it. Returns {'frame', 'shutters'}."""
    (cx, cz) = _cells(wall, x0, z0, W, D, a, a)[0]
    rot = FACE_ROT[wall]
    # the frame's low corner: along x its low end is the cell; turned to face -x or +x it lies along z
    f = m.add('3853', frame, cx, y, cz, rot, note=note + ' frame')
    detail.put(m, f, '3855b', lib2.TRANS_CLEAR, GLASS[0], GLASS[1], note=note + ' glass')
    s = [detail.put(m, f, '3856', shutter, pos, mat, note=note + ' shutter') for (pos, mat) in (SHUTTER_L, SHUTTER_R)]
    return {'frame': f, 'shutters': s}


# -- the walls of logs laid flat (the build) ------------------------------------------------------------------------
#
# The close-up's log bricks stood as LEGO sets stand them, and at full size the lead read their ridges as corrugated
# boards (look 2026-12-30 19:30Z): a log hut's logs lie flat. So each wall is a run of 1 x 4 log bricks on their
# sides, studs along the wall, one into the next (four logs a brick high, 80 LDU, a joint each 24 LDU), held at
# one end by a timber post's side stud. The front and back walls run on past the corners, their last brick's studs
# capped with round tiles: the log ends; the gable walls end flush on the inner faces between.

SIDEWAYS = {(1, 0): lib2.FACE['+x'], (-1, 0): lib2.FACE['-x'],
            (0, 1): ((0, 0, 1), (1, 0, 0), (0, 1, 0)), (0, -1): ((0, 0, -1), (1, 0, 0), (0, -1, 0))}
BAND = 80                         # a 1 x 4 log brick on its side: four logs of 20 LDU
LOG_END = lib2.DARK_TAN           # the sawn ends
POST = TIMBER


def _wall_line(wall: str, x0: int, z0: int, W: int, D: int) -> dict:
    """A wall's places: along (the unit step), out (the outward normal), cell (place -> cell), the place's
    coordinate along the wall's axis at place 0 (start), and its ends ('stub': it owns that corner and runs on past
    it; 'flush': it stops on the inner face of the wall owning the corner). The front and back own the corners;
    the gable walls stop on them (the lines where they stop are crossed by ties from the front's and back's posts:
    check_design reads a line nothing crosses for six plates as a seam)."""
    if wall in ('front', 'back'):
        row = z0 + D - 1 if wall == 'front' else z0
        return dict(along=(1, 0), out=(0, 1 if wall == 'front' else -1), n=W, start=x0, row=row,
                    cell=lambda i: (x0 + i, row), ends=('stub', 'stub'), inward=(0, -1 if wall == 'front' else 1))
    col = x0 if wall == 'left' else x0 + W - 1
    return dict(along=(0, 1), out=(-1 if wall == 'left' else 1, 0), n=D - 2, start=z0 + 1, row=col,
                cell=lambda i: (col, z0 + 1 + i), ends=('flush', 'flush'), inward=(1 if wall == 'left' else -1, 0))


def _side_piece(m: Model, part: str, colour, line: dict, t: float, s: int, b: float, note: str) -> int:
    """A part on its side in the wall, its studs toward s along the wall and its stud face at t (LDU along the
    wall's axis), its length standing from b (LDU) up."""
    ax, az = line['along']
    d = (ax * s, az * s)
    half = (lib2.body(part)[3] - lib2.body(part)[0]) / 2
    c = line['row'] * STUD + STUD / 2
    o = (t, b + half, c) if ax else (c, b + half, t)
    return m.add_at(part, colour, o, SIDEWAYS[d], note=note)


def log_run(m: Model, line: dict, i0: int, i1: int, s: int, b: float, far: str, rng: random.Random,
            colour=LOG, part: str = '30137') -> dict:
    """Places i0..i1 of a band at b filled with log bricks on their sides from the post beside them (at i0 - 1
    for s = +1, i1 + 1 for s = -1), studs toward s. far 'stub': on past the wall's end until the last brick stands
    12-36 LDU out, its four studs capped with round tiles (the log ends); otherwise the run ends flush on the next
    thing with sideways plates and a tile in the posts' colour (a log brick is 24 LDU, a place 20)."""
    L = (i1 - i0 + 1) * STUD
    A = (line['start'] + (i0 if s > 0 else i1 + 1)) * STUD
    out = {'logs': 0, 'ends': 0, 'fill': 0}
    if far == 'stub':
        n = int(-(-(L + 12) // 24))
        for k in range(n):
            _side_piece(m, part, colour, line, A + s * 24 * (k + 1), s, b, 'log')
            out['logs'] += 1
        t = A + s * 24 * n
        for j in range(4 if part == '30137' else 2):
            _side_piece(m, '98138', LOG_END, line, t + s * 8, s, b + 20 * j, 'log end')
            out['ends'] += 1
        return out
    if L % 8:
        m.problems.append(f'a run of {L} LDU cannot end flush (places {i0}-{i1})')
        return out
    n = int((L - 8) // 24)
    for k in range(n):
        _side_piece(m, part, colour, line, A + s * 24 * (k + 1), s, b, 'log')
        out['logs'] += 1
    t = A + s * 24 * n
    tile, plate = ('2431', '3710') if part == '30137' else ('3069b', '3023b')
    for k in range(int((L - 24 * n) // 8)):
        last = (k + 1) * 8 == L - 24 * n
        _side_piece(m, tile if last else plate, POST, line, t + s * 8 * (k + 1), s, b, 'log run end')
        out['fill'] += 1
    return out


def _fill_column(m: Model, cell: tuple, lo: float, hi: float, colour, note: str, ties=(), tie=None) -> int:
    """A post's stretch lo..hi (LDU, both on the plate lattice): bricks where 24 fits, plates for the rest; at a
    bottom in ties a tie instead, tie = (low cell, rot): a 1 x 2 plate from the post into the room."""
    n, y = 0, lo
    while y < hi:
        if y in ties:
            m.add('3023b', colour, tie[0][0], y / PLATE, tie[0][1], tie[1], note=note + ' tie')
            y += 8
        else:
            brick = hi - y >= 24 and not any(y < t < y + 24 for t in ties)
            part = '3005' if brick else '3024'
            m.add(part, detail.col(part, colour), cell[0], y / PLATE, cell[1], note=note)
            y += 24 if brick else 8
        n += 1
    return n


def free_layers(lo: float, hi: float, slots: dict, taken: list) -> list:
    """The plate bottoms (LDU) of a post lo..hi that its fill lays: neither a side-stud brick's nor a span's."""
    busy = [(a, a + 24) for a in slots] + list(taken)
    return [y for y in range(int(lo), int(hi), 8) if not any(a <= y < b for a, b in busy)]


def tie_layers(free: dict, lo: float, hi: float, gap: int = 4) -> dict:
    """Ties so that a line nothing else crosses from lo to hi (LDU; the layers at lo - 8 and hi are crossed) never
    goes more than gap plates bare: free {post: [plate bottoms]}. Greedy, the highest free layer in reach each
    time. Returns {post: set of bottoms}."""
    out, last = {}, lo - 8
    while last + 8 * (gap + 1) < hi:
        reach = [(y, p) for p, ys in free.items() for y in ys if last < y <= last + 8 * (gap + 1)]
        if not reach:
            break
        y, p = max(reach)
        out.setdefault(p, set()).add(y)
        last = y
    return out


def post(m: Model, cell: tuple, lo: float, hi: float, slots: dict, taken: list, colour=POST, note='post',
         ties=(), tie=None) -> dict:
    """A timber post from lo to hi (LDU): slots {bottom LDU: (part, rot)} are its side-stud bricks (24 tall), taken
    [(lo, hi)] the stretches a sill or lintel crossing it fills; the rest bricks and plates, with ties at the
    bottoms in ties (tie: (low cell, rot)). Returns {bottom: index} of the side-stud bricks."""
    marks = sorted([(a, a + 24, k) for a, k in slots.items()] + [(a, b_, None) for a, b_ in taken])
    y, out = lo, {}
    for (a, b_, k) in marks:
        if a > y:
            _fill_column(m, cell, y, a, colour, note, ties, tie)
        if k is not None:
            part, rot = k
            out[a] = m.add(part, detail.col(part, colour), cell[0], a / PLATE, cell[1], rot, note=note + ' stud')
        y = max(y, b_)
    if y < hi:
        _fill_column(m, cell, y, hi, colour, note, ties, tie)
    return out


BEAM_END = ((0, 10, -34), (1, 0, 0, 0, 0, -1, 0, 1, 0))          # a 1 x 1 brick on 87087's side stud, out
LAMP = ((0, 44, -24), (1, 0, 0, 0, -1, 0, 0, 0, -1))            # a cone hung point down from its side stud
LAMP_COLOUR = 57                  # trans orange


def beam_end(m: Model, stud_brick: int, rng: random.Random, lamp: bool = True) -> list:
    """A beam's end out of a post: a side-stud brick on the post's outward stud, its own side stud turned down, a
    sawn end (round tile) on its face and a lamp under it, a trans orange cone hung point down by the door (as
    icicles, clear and then light blue, all four critics took them for lamps, cold ones)."""
    b = detail.put(m, stud_brick, '87087', TIMBER, BEAM_END[0], BEAM_END[1], note='beam end')
    out = [b, detail.put(m, b, '98138', LOG_END, (0, -8, 0), detail.ID, note='beam end, sawn')]
    if lamp:                                        # placed in the post brick's frame, as BEAM_END is
        out.append(detail.put(m, stud_brick, '59900', LAMP_COLOUR, LAMP[0], LAMP[1], note='door lamp'))
    return out


def log_walls(m: Model, x0: int, z0: int, W: int, D: int, y: int, rng: random.Random, plan: dict) -> dict:
    """Four walls of logs laid flat, two bands (160 LDU) from y (plates) on the floor, then a wall plate.
    plan[wall] = {'posts': [places], 'open': {place: band set}, 'span': [(lo place, hi place, lo LDU, hi LDU)],
    'beams': [places]}: the posts hold the runs (each run from the post at its near end); a place open in a band
    has no logs there (a door, a window: laid by the caller); a span crosses the posts at its ends (a sill or a
    lintel, laid by the caller), which the posts leave room for; beams are posts with a beam's end and a lamp
    at the band's top. Returns {'runs', 'logs', 'ends', 'posts': {wall: {place: {bottom: index}}}, 'top'}."""
    Y = y * PLATE
    bands = (Y, Y + BAND)
    out = {'runs': 0, 'logs': 0, 'ends': 0, 'posts': {}, 'top': int(y + 2 * BAND // PLATE), 'beams': []}
    for wall in WALLS:
        line = _wall_line(wall, x0, z0, W, D)
        spec = plan.get(wall, {})
        posts = set(spec.get('posts', ()))
        opened = spec.get('open', {})
        need = {p: {} for p in posts}                        # post -> {band bottom: set of directions}
        for b in bands:
            free = [i for i in range(line['n']) if i not in posts and b not in opened.get(i, ())]
            for seg in _segments(free):
                i0, i1 = seg[0], seg[-1]
                left, right = i0 - 1, i1 + 1
                if left in posts:
                    s, anchor, far_i = 1, left, right
                elif right in posts:
                    s, anchor, far_i = -1, right, left
                else:
                    m.problems.append(f'{wall} band {b}: places {i0}-{i1} have no post to hold them')
                    continue
                far = line['ends'][0] if far_i < 0 else line['ends'][1] if far_i >= line['n'] else 'flush'
                r = log_run(m, line, i0, i1, s, b, far, rng)
                out['runs'] += 1
                out['logs'] += r['logs']
                out['ends'] += r['ends']
                need[anchor].setdefault(b, set()).add(s)
        # runs the caller asks for besides (a half band of 1 x 2 logs under a window): (i0, i1, s, bottom, part)
        for (i0, i1, s, b, part) in spec.get('runs', ()):
            r = log_run(m, line, i0, i1, s, b, 'flush', rng, part=part)
            out['runs'] += 1
            out['logs'] += r['logs']
            need[i0 - 1 if s > 0 else i1 + 1].setdefault(b, set()).add(s)
        out['posts'][wall] = {}
        ax, az = line['along']
        made = {}
        for p in sorted(posts):
            slots = {}
            beam = p in spec.get('beams', ())
            for b, dirs in need[p].items():
                for k, s in enumerate(sorted(dirs)):
                    if beam and b == Y + BAND:
                        if len(dirs) > 1:           # one stud's place left: a beam post holds one run up there
                            m.problems.append(f'{wall} post {p}: a beam and two runs in the upper band')
                        k = 1                       # the beam's end takes the lower stud's place
                    # a stud at 30 LDU up the band (the run's second stud) from a brick topped 40 up; a second
                    # direction at 70 (the fourth) from one topped at the band's top
                    slots[b + (16 if k == 0 else 56)] = ('87087', DIR_ROT[(ax * s, az * s)])
            taken = [(lo, hi) for (a, c, lo, hi) in spec.get('span', ()) if a <= p <= c]
            if beam:
                # under the eave's slope: at the band's top a beam end ran into the roof's underside
                slots[Y + BAND + 32] = ('87087', DIR_ROT[line['out']])
            made[p] = (slots, taken)
        # the front and back own the corners: the gable walls' logs stop on them, a line nothing crosses the walls'
        # height (check_design: a seam). Ties from the posts into the room cross it.
        ties = {}
        if line['ends'] == ('stub', 'stub'):
            ties = tie_layers({p: free_layers(Y, Y + 2 * BAND, *made[p]) for p in made}, Y, Y + 2 * BAND)
            out['ties'] = out.get('ties', 0) + sum(len(v) for v in ties.values())
        for p in sorted(posts):
            c = line['cell'](p)
            ix, iz = line['inward']
            tie = ((c[0] + min(ix, 0), c[1] + min(iz, 0)), 0 if ix else 1)
            out['posts'][wall][p] = post(m, c, Y, Y + 2 * BAND, *made[p], ties=ties.get(p, ()), tie=tie)
            if p in spec.get('beams', ()):
                out['beams'] += beam_end(m, out['posts'][wall][p][Y + BAND + 32], rng)
    return out


def wall_plate(m: Model, x0: int, z0: int, W: int, D: int, y: int, colour=TIMBER) -> int:
    """The plate on the walls' tops: the gable walls' run the whole depth, over the corners (crossing the lines
    where the gable walls' logs stop), the front's and back's between them in two plates each, their joints
    apart. Returns the plates laid."""
    n = 0
    for x in (x0, x0 + W - 1):
        k = 0
        for part_len in _lengths(D):
            m.add(lib2.PLATE1[part_len], colour, x, y, z0 + k, 1, note='wall plate')
            k += part_len
            n += 1
    for z, first in ((z0, True), (z0 + D - 1, False)):
        lens = _lengths(W - 2)
        k = x0 + 1
        for part_len in (lens if first else lens[::-1]):
            m.add(lib2.PLATE1[part_len], colour, k, y, z, 0, note='wall plate')
            k += part_len
            n += 1
    return n


def _lengths(n: int) -> list:
    """n studs in PLATE1 lengths, longest first (14: 10, 4)."""
    out = []
    while n:
        k = max(k for k in lib2.PLATE1 if k <= n)
        out.append(k)
        n -= k
    return out


# the plume over the pot, a stud further downwind (-x) each course: (part, colour, studs over from the pot, plates).
# (Dishes seated stud on stud read as a mushroom, v16, and a 3 x 3 dish on a round plate hovered a plate over it:
# a dish's socket is a plate up inside its dome.)
PUFFS = (('4032a', lib2.LBG, -1, 1), ('3941', SNOW, -2, 3), ('4032a', SNOW, -3, 1), ('14769', SNOW, -4, 1))


def stone_chimney(m: Model, x0: int, z0: int, y: int, wall_top: int, top: int, rng: random.Random,
                  note: str = 'chimney') -> dict:
    """A stout stone chimney against the -x gable wall (x0 the wall's column), the lead's (20:45Z: v6's free 2 x 2
    pillar with a clear plume read as a pillar with a glass bottle on top): a breast five studs out and three
    across (z0 + 3..5) from y up to the wall's top, in bonded courses of stones in two greys; there it tapers once
    (a cheese slope and tiles on its shoulder toward the wall, under the verge) to a 2 x 3 stack on its outer two
    columns, a stud clear of the verge's boards, bonded course by course, up to top (just over the ridge), a snowy
    slab cap, a dark pot and a plume leaning downwind (-x) of round plates and bricks, each a stud further over. The stack keeps a column of air between it and the verge: a stack beside the boards (a
    4-wide breast, v8) is a line nothing crosses for 24 plates (check_design's seam)."""
    import mill
    tm = lib2.mix(*STONE)
    zs = range(z0 + 3, z0 + 6)
    breast = {(i, k) for i in range(x0 - 5, x0) for k in zs}
    out = {'courses': 0}
    yy = y
    # the breast in a bond, each stone its own grey: a course across x (a 2 x 4 over the back two rows, the front
    # row a 1 x 3 and a 1 x 2 stone, either way round, and a 1 x 3 against the wall), a course across z (2 x 3s
    # and a 1 x 3), so every line inside is crossed each other course (random fills lined their joints up)
    while yy + 3 <= wall_top:
        if out['courses'] % 2 == 0:
            m.add('3001', tm(rng), x0 - 5, yy, z0 + 3, 0, note=note + ' breast')
            m.add('3004', tm(rng), x0 - 1, yy, z0 + 3, 1, note=note + ' breast')
            a, b = (3, 2) if (out['courses'] // 2) % 2 == 0 else (2, 3)
            for (x, n) in ((x0 - 5, a), (x0 - 5 + a, b)):
                part = '3622' if n == 3 else '98283'
                m.add(part, detail.col(part, tm(rng), lib2.LBG), x, yy, z0 + 5, 0, note=note + ' breast')
        else:
            m.add('3002', tm(rng), x0 - 5, yy, z0 + 3, 1, note=note + ' breast')
            m.add('3002', tm(rng), x0 - 3, yy, z0 + 3, 1, note=note + ' breast')
            m.add('3622', tm(rng), x0 - 1, yy, z0 + 3, 1, note=note + ' breast')
        yy += 3
        out['courses'] += 1
    while yy < wall_top:
        mill._rfill(m, breast, yy, lib2.DBG, rng, note=note + ' breast')
        yy += 1
    # the shoulder toward the wall, under the verge: a cheese slope falling to the wall, then two rows of tiles
    for k in zs:
        m.add('54200', lib2.LBG, x0 - 3, yy, k, 1, note=note + ' shoulder')
    for i in (x0 - 2, x0 - 1):
        m.add('63864', lib2.DBG, i, yy, z0 + 3, 1, note=note + ' shoulder')
    c = 0
    while yy + 3 <= top:
        if c % 2 == 0:
            for k in zs:
                part = '98283' if rng.random() < 0.6 else '3004'
                m.add(part, detail.col(part, tm(rng), lib2.LBG), x0 - 5, yy, k, 0, note=note)
        else:
            for i in (x0 - 5, x0 - 4):
                m.add('3622', tm(rng), i, yy, z0 + 3, 1, note=note)
        yy += 3
        c += 1
        out['courses'] += 1
    m.add('3031', SNOW, x0 - 6, yy, z0 + 2, note=note + ' cap')        # snow lies on it (a bare slab, critic 1)
    yy += 1
    m.add('3941', lib2.DBG, x0 - 5, yy, z0 + 3, note=note + ' pot')
    for (part, x, z, rot) in (('2431', x0 - 6, z0 + 2, 0), ('2431', x0 - 6, z0 + 5, 0),
                              ('3069b', x0 - 6, z0 + 3, 1), ('3069b', x0 - 3, z0 + 3, 1)):
        m.add(part, SNOW, x, yy, z, rot, note=note + ' cap snow')
    yy += 3
    out['smoke'] = 0
    for (part, colour, dx, h) in PUFFS:
        m.add(part, colour, x0 - 5 + dx, yy, z0 + 3, note=note + ' smoke')
        yy += h
        out['smoke'] += 1
    out['top'] = yy + 1
    return out


# -- the ground ------------------------------------------------------------------------------------------------------

DIRS = ((0, 1), (0, -1), (1, 0), (-1, 0))
DIR_ROT = {(0, 1): 0, (1, 0): 1, (0, -1): 2, (-1, 0): 3}      # a slope falling toward the direction


def _shapes(colour) -> list:
    out = []
    for (a, b, part) in lib2.PLATES_ALL:
        if lib2.made_in(part, colour):
            out += [(b, a, 0, part), (a, b, 1, part)] if a != b else [(a, b, 0, part)]
    return out


def _plan(cells: set, rng: random.Random, shapes: list, under: dict | None = None, jitter: float = 0.6,
          high: bool = False) -> list:
    """A layer of plates over cells, as mill._rfill lays them (cells in a random order, the biggest plate that
    fits, now and then a smaller first), but planned, not laid: [(part, x, z, rot, cells)]. With under (cell ->
    the piece below), first, pass after pass, only plates that join pieces below not yet joined."""
    left, out = set(cells), []
    group = {v: v for v in set((under or {}).values())}

    def find(v):
        while group[v] != v:
            v = group[v]
        return v
    order = sorted(left, reverse=high)
    if jitter < 0.8:                    # above: the biggest plates (near enough) from the low corner (hidden layers)
        rng.shuffle(order)
    for joining in ((True, True, True) if under else ()) + (False,):
        for (x, z) in order:
            if (x, z) not in left:
                continue
            for (w, d, rot, part) in sorted(shapes, key=lambda s: -(s[0] * s[1]) * rng.uniform(jitter, 1.0)):
                spot = None
                for (ox, oz) in ((0, 0), (1 - w, 0), (0, 1 - d), (1 - w, 1 - d)):
                    cc = frozenset((x + ox + i, z + oz + k) for i in range(w) for k in range(d))
                    if not cc <= left:
                        continue
                    roots = {find(under[q]) for q in cc if q in (under or {})}
                    if joining and len(roots) < 2:
                        continue
                    spot = (part, x + ox, z + oz, rot, cc)
                    for r in roots:
                        group[r] = min(roots)
                    break
                if spot:
                    out.append(spot)
                    left -= spot[4]
                    break
    return out


def _held(low: list, up: list, support: set) -> bool:
    """Every plate of a two-layer bed joined, through the plates it shares cells with, to a lower plate that rests
    on something (a cell of support)."""
    link = {i: set() for i in range(len(low) + len(up))}
    under = {c: i for i, p in enumerate(low) for c in p[4]}
    for j, p in enumerate(up):
        for i in {under[c] for c in p[4] if c in under}:
            link[i].add(len(low) + j)
            link[len(low) + j].add(i)
    seen = {i for i, p in enumerate(low) if p[4] & support}
    todo = list(seen)
    while todo:
        for n in link[todo.pop()] - seen:
            seen.add(n)
            todo.append(n)
    return len(seen) == len(link)


def bed(m: Model, cells: set, y: float, colour, rng: random.Random, note: str = '', top: set | None = None,
        support: set | None = None, tries: int = 60, jitter: float = 0.6, extra: tuple = ()) -> int:
    """Two plates over cells (the second over `top` only, if given): the lower the biggest plates in a random order
    (mill._rfill's way), the upper laid to join the lower's pieces first; the first hand in which every plate is
    held, through the plates over and under it, by a lower plate on support (the cells with something under them;
    all, if not given). Two random fills of a strip put their joints on the same lines, and a corner of a terrace
    fell away from the rest (v3's audit: beds beside the hut held by nothing). Returns the bed's top (plates)."""
    shapes = _shapes(colour) + [sh for (a, b, part) in extra if lib2.made_in(part, colour)
                                for sh in ((b, a, 0, part), (a, b, 1, part))]
    support = set(cells) if support is None else set(support)
    top = set(cells) if top is None else set(top)
    for t in range(tries):
        # laid from the low corner, the upper from the high one: a strip the lower leaves at its far edge is
        # crossed (a 6 x 10 over eleven rows left the last row a strip in both layers, held by nothing)
        low = _plan(cells, rng, shapes, jitter=jitter)
        up = _plan(top, rng, shapes, {c: i for i, p in enumerate(low) for c in p[4]}, jitter=jitter, high=t % 2 == 0)
        if _held(low, up, support):
            break
    else:
        m.problems.append(f'no hand of {note} at {y} holds every plate ({len(cells)} cells)')
    for layer, plates in ((y, low), (y + 1, up)):
        for (part, x, z, rot, cc) in plates:
            m.add(part, colour, x, layer, z, rot, note=note)
    return y + 2


def slab(m: Model, cells: set, y: int, colour, rng: random.Random, note: str = 'base', jitter: float = 0.6) -> int:
    """Two plates over cells, the biggest plates in a random order, the upper laid to join the lower's pieces
    (bed): a base that is one piece in few parts. Returns its top (plates)."""
    return bed(m, cells, y, colour, rng, note=note, jitter=jitter, extra=BIG_PLATES)


BIG_PLATES = ((16, 16, '91405'), (6, 16, '3027'), (2, 16, '4282'))      # a base's plates past lib2's 8 x 16
ROCK = ((lib2.DBG, 3), (lib2.LBG, 2))   # the cut face: two greys brick by brick (a tan bed read as a plinth's stripe)
DRIFTS = {4: '61678', 3: '50950'}


def terrace_top(yb: int, k: int) -> int:
    """The plates' top of terrace k (k courses of face bricks over the base at yb, then two plates of snow bed);
    its snow's surface a plate higher (tiles), a trodden path's a plate lower than that."""
    return yb + 3 * k + 2


def _face_fill(m: Model, cells: set, y: float, colour, rng: random.Random, course: int) -> int:
    """(colour: one, or ((colour, weight), ...) chosen brick by brick from the shapes made in all of them)"""
    colours = [c for c, _ in colour] if isinstance(colour, tuple) else [colour]
    pick = lib2.mix(*colour) if isinstance(colour, tuple) else (lambda r: colour)
    """A course of a hill's face (a ring a stud or two wide) in the longest bricks that fit, walked in order, from
    the low corner on even courses and the high one on odd (a random fill left the ring in 1 x 2s and 1 x 3s: 120
    of a scene's 1100 parts). Returns the bricks laid."""
    left, n = set(cells), 0
    shapes = []
    for (a, b, part) in lib2.BRICKS_ALL:
        if all(lib2.made_in(part, c) for c in colours):
            shapes += [(b, a, 0, part), (a, b, 1, part)] if a != b else [(a, b, 0, part)]
    shapes.sort(key=lambda s: -(s[0] * s[1]) - rng.random() * 0.5)
    for (x, z) in sorted(left, reverse=course % 2 == 1):
        if (x, z) not in left:
            continue
        for (w, d, rot, part) in shapes:
            for (ox, oz) in ((0, 0), (1 - w, 0), (0, 1 - d), (1 - w, 1 - d)):
                cc = [(x + ox + i, z + oz + k) for i in range(w) for k in range(d)]
                if all(q in left for q in cc):
                    m.add(part, pick(rng), x + ox, y, z + oz, rot, note='hill face')
                    left -= set(cc)
                    n += 1
                    break
            else:
                continue
            break
    return n


def hill(m: Model, level: dict, yb: int, rng: random.Random, path: set = frozenset(), keep: set = frozenset(),
         solid: set = frozenset(), wall_drift: float = 0.35, step_colour=lib2.LBG, footprint=lib2.LBG,
         bed_jitter: float = 0.6, drift_share: float = 1.0, flat: set = frozenset(), trod_colour=SNOW,
         rounded: set = frozenset(), sunk: set = frozenset()) -> dict:
    """A snowy hillside in terraces, built hollow as a MOC's hill is: level maps each cell to its terrace k (0 the
    lowest); a terrace stands a brick over the one below it. Only where a terrace's edge shows (a lower neighbour
    or the base's edge; solid: cells something else fills, the hut) does a face of bricks stand under it, its
    bricks two greys at random (ROCK), and over each terrace two woven plates of snow bed it all bears.
    Under every rise a drift: a 4 x 1 or 3 x 1 curved slope (a 2 x 1 on a plate where only two cells are free) from
    the foot of the rise away from it, lengths at random, so a terrace's edge is a soft roll with a ragged foot,
    never a step; drifts lean on the solid cells now and then. The rest of the snow is tiles, the biggest that fit.
    path cells are a plate lower (the bed's top plate left out: trodden), and where the path climbs a terrace a stone
    step lies across it, a tile of snow on it. keep cells are left as studs (a tree's foot). trod_colour: the
    path's tiles (light bluish grey: shovelled to the stones; no footprints then, footprint None). rounded: cells
    along the base's front edge whose snow rolls over it: the bed's top plate left out under them and curved
    slopes falling to the front laid two rows at a time, their high edge flush with the snow behind (the stepped
    plates of the front's edge read as a stand's, the lead's look at module 3). sunk: cells whose bed's top plate is
    left out for something set a plate into the snow (a mound). Returns counts."""
    cells = set(level)
    P = lambda k: terrace_top(yb, k)  # noqa: E731
    out = {'faces': 0, 'drifts': 0, 'wall_drifts': 0, 'steps': 0, 'tiles': 0}

    def nbr(c, d):
        return (c[0] + d[0], c[1] + d[1])
    face = {c for c in cells if any((nbr(c, d) not in cells and nbr(c, d) not in solid) or
                                    (nbr(c, d) in cells and level[nbr(c, d)] < level[c]) for d in DIRS)}
    top_k = max(level.values())
    # a patch of a terrace with no face of its own (a strip between the hut and a higher terrace, the ring round a
    # tree's foot) would lie on nothing: columns under its cells against the solid, or under all of it (v3's audit)
    for k in range(top_k + 1):
        left = {c for c in cells if level[c] == k}
        while left:
            comp, todo = set(), [left.pop()]
            while todo:
                c = todo.pop()
                comp.add(c)
                for d in DIRS:
                    n = nbr(c, d)
                    if n in left:
                        left.discard(n)
                        todo.append(n)
            if k and not comp & face:
                face |= {c for c in comp if any(nbr(c, d) in solid for d in DIRS)} or comp
    import mill
    for j in range(top_k):
        course = {c for c in face if level[c] > j}
        if course:
            out['faces'] += _face_fill(m, course, yb + 3 * j, ROCK, rng, j)
    for k in range(top_k + 1):
        reg = {c for c in cells if level[c] == k}
        bed(m, reg, P(k) - 2, SNOW, rng, note='snow bed', top=reg - path - rounded - sunk,
            support=reg & face if k else None,
            jitter=bed_jitter)
    used = set(keep) | set(rounded)
    # the front's roll: down each pair of rows a run of 2 x 2 curved slopes falling to the front (a 2 x 1 for an
    # odd stud), on the bed's lower plate
    out['rounded'] = 0
    for zz in sorted({c[1] for c in rounded}):
        if (zz - 1) in {c[1] for c in rounded}:
            continue                                      # the pair's front row: laid from the row behind
        xs = sorted(c[0] for c in rounded if c[1] == zz and (c[0], zz + 1) in rounded
                    and level[c] == level[(c[0], zz + 1)])
        for seg in _segments(xs):
            at = 0
            while at < len(seg):
                c = (seg[at], zz)
                if at + 1 < len(seg) and level[(seg[at + 1], zz)] == level[c]:
                    m.add('15068', SNOW, seg[at], P(level[c]) - 1, zz, 0, note='snow rolling over the edge')
                    at += 2
                else:
                    m.add('11477', SNOW, seg[at], P(level[c]) - 1, zz, 0, note='snow rolling over the edge')
                    at += 1
                out['rounded'] += 1
    # the path's steps: where a path cell's neighbour is path a terrace up, a stone step across the path at its foot
    # (embossed stone, a tile of snow on it: log steps read as dark holes in the snow from the front, v2)
    risers = {}
    for c in path:
        for d in DIRS:
            n = nbr(c, d)
            if n in path and level.get(n) == level[c] + 1:
                risers.setdefault((level[c], d), set()).add(c)
    for (k, d), cs in risers.items():
        along = 'x' if d[0] == 0 else 'z'
        for seg in _segments(sorted(c[0] if along == 'x' else c[1] for c in cs)):
            other = next(iter(cs))[1] if along == 'x' else next(iter(cs))[0]
            x, z = (seg[0], other) if along == 'x' else (other, seg[0])
            lib2.run(m, lib2.EMBOSSED, step_colour, x, P(k) - 1, z, len(seg), along, rng, note='path step')
            lib2.run(m, lib2.TILE1, SNOW, x, P(k) + 2, z, len(seg), along, rng, note='snow on the step')
            out['steps'] += 1
        used |= cs
    # drifts down every rise: from the cell at the rise's foot away from it, a random length that fits
    for c in sorted(cells, key=lambda c: (-level[c], c[1], c[0])):
        if c in used or c in path or c in flat or rng.random() > drift_share:
            continue
        for d in DIRS:
            n = (c[0] - d[0], c[1] - d[1])                  # the cell the drift leans on
            up = n in cells and level[n] == level[c] + 1 and n not in path
            on_wall = n in solid and rng.random() < wall_drift
            if not (up or on_wall):
                continue
            for ln in sorted((4, 3, 2), key=lambda q: rng.random() + (0.5 if q == 2 else 0)):
                run_ = [(c[0] + d[0] * i, c[1] + d[1] * i) for i in range(ln)]
                if not all(q in cells and level[q] == level[c] and q not in used and q not in path and q not in flat
                           for q in run_):
                    continue
                lo = (min(q[0] for q in run_), min(q[1] for q in run_))
                k = level[c]
                if ln == 2:
                    m.add('3023b', SNOW, lo[0], P(k), lo[1], 1 if d[0] == 0 else 0, note='snow drift bed')
                    m.add('11477', SNOW, lo[0], P(k) + 1, lo[1], DIR_ROT[d], note='snow drift')
                else:
                    m.add(DRIFTS[ln], SNOW, lo[0], P(k), lo[1], DIR_ROT[d], note='snow drift')
                used |= set(run_)
                out['wall_drifts' if on_wall and not up else 'drifts'] += 1
                break
            if c in used:
                break
    # footprints up the path: a grey round tile on one side of it, then the other, now and then one missed
    rows = sorted({c[1] for c in path})
    prints = set()
    for n, zz in enumerate(rows):
        xs = sorted(c[0] for c in path if c[1] == zz and c not in used)
        if len(xs) >= 2 and rng.random() < 0.8:
            prints.add((xs[0] if n % 2 else xs[-1], zz))
    if footprint is None:
        prints = set()
    for (px, pz) in sorted(prints):
        m.add('98138', footprint, px, P(level[(px, pz)]) - 1, pz, note='footprint')
    out['footprints'] = len(prints)
    used_tiles = used | prints
    for k in range(top_k + 1):
        for trod in (False, True):
            cs = {c for c in cells if level[c] == k and c not in used_tiles and (c in path) == trod}
            if cs:
                n0 = m.count()
                out['tiles'] += mill.big_tiles(m, cs, P(k) - (1 if trod else 0), trod_colour if trod else SNOW,
                                               note='shovelled path' if trod else 'snow')
                # a 1 x 1 at the snow's edge now and then a round corner (a soft edge, not a square's)
                for i in range(n0, m.count()):
                    if m.parts[i]['part'] == '3070b' and rng.random() < 0.5:
                        m.parts[i]['part'] = '25269'
    # each cell's top, plates: a drift's or a step's three plates over the bed, a tile's one, a kept stud's none
    out['tops'] = {c: P(level[c]) + (0 if c in keep else 3 if c in used else 0 if c in path else 1)
                   for c in cells}
    return out


# a fir in tiers, bottom up (the lead, 20:00Z: v4's fir was a bottle brush, one width from foot to top, one part
# repeated): each tier a ring of 45 degree slopes (convex corners, straight sides) falling outward, over it a white
# plate two studs narrower, the snow lying on the boughs with their green showing whole under it; the next tier the
# same size or smaller; on the last a cone and a white tip. Every second tier turned 45 degrees about the trunk on
# a jumper's one stud (the lead's look at module 3: square tiers read square from every side), so the tree reads
# round. Tiers 8, 6, 4: a tall fir; 6, 4 a young one; 4 a sapling.
EDGE = {8: '3037', 6: '3039'}          # a tier's straight side: one slope its length less the corners
SQUARE = {2: '3022', 4: '3031', 6: '3958', 8: '41539'}
TURN = math.radians(45)


def _turned(m: Model, local: Model, axis: tuple, a: float):
    """local's parts turned a about the vertical line through axis (x, z LDU) into m."""
    c, s_ = math.cos(a), math.sin(a)
    R = ((c, 0, s_), (0, 1, 0), (-s_, 0, c))
    for p in local.parts:
        o = p['origin']
        w = lib2.apply(R, (o[0] - axis[0], o[1], o[2] - axis[1]))
        m.add_at(p['part'], p['colour'], (w[0] + axis[0], w[1], w[2] + axis[1]), lib2.mul(R, p['M']),
                 note=p['note'], check=False)
    m.problems.extend(local.problems)


def fir(m: Model, cx: int, y: int, cz: int, tiers=(8, 6, 4), trunk: int = 1, note: str = 'fir',
        turns=None) -> dict:
    """A tiered fir on the studs at y, its trunk a 2 x 2 round brick (trunk of them) with (cx, cz) its low cell;
    each tier N centred on the trunk: a ring of dark green slopes (corners and straight sides) falling outward, a
    white plate two studs narrower on the ring's top studs (the snow lying on the boughs, the green slope showing
    whole under it: a white plate the tier's own width overhung the slopes, a flat tray, the lead 20:45Z). A tier
    turned from the one under it (turns: by tier; every second by default) stands on its own green plate, held at
    its middle tube by a 2 x 2 jumper's one stud on the snow below. On the last a cone and a white tip. Returns
    {'top': plates, 'parts': n, 'width': studs, 'turned': tiers turned}."""
    n0 = m.count()
    GREEN = lib2.DARK_GREEN
    if turns is None:
        turns = tuple(t % 2 == 1 for t in range(len(tiers)))
    axis = ((cx + 1) * STUD, (cz + 1) * STUD)
    h = y
    for _ in range(trunk):
        m.add('92947' if len(tiers) > 3 else '3941', LOG, cx, h, cz, note=note + ' trunk')     # the old fir's bark
        h += 3
    frames = []                                           # each tier's parts, laid square, then turned if asked
    for t, N in enumerate(tiers):
        local = Model('tier')
        a, b = cx - (N - 2) // 2, cz - (N - 2) // 2          # the tier's low cell
        e = N - 2
        if t == 0 or turns[t] != turns[t - 1]:
            if t:
                frames[-1].add('87580', GREEN, cx, h, cz, note=f'{note} jumper')     # on the snow below
                h += 1
            local.add(SQUARE[N], GREEN, a, h, b, note=f'{note} foot')
            h += 1
        for (dx, dz, rot) in ((0, 0, 2), (e, 0, 1), (0, e, 3), (e, e, 0)):
            local.add('3045', GREEN, a + dx, h, b + dz, rot, note=f'{note} bough {N}')
        if N in EDGE:
            for (dx, dz, rot) in ((2, e, 0), (2, 0, 2), (e, 2, 1), (0, 2, 3)):
                local.add(EDGE[N], GREEN, a + dx, h, b + dz, rot, note=f'{note} bough {N}')
            local.add('3003', GREEN, cx, h, cz, note=f'{note} stem')
        h += 3
        local.add(SQUARE[N - 2], SNOW, a + 1, h, b + 1, note=f'snow on {note} tier {N}')
        if t + 1 < len(tiers) and turns[t + 1] != turns[t]:
            # the next tier turned from this one leaves this snow's four corner studs bare (critic 1: studs
            # showing between the tiers): a quarter-round tile each, its round corner outward
            f = N - 3
            for (dx, dz, rot) in ((0, 0, 2), (f, 0, 1), (0, f, 3), (f, f, 0)):
                local.add('25269', SNOW, a + 1 + dx, h + 1, b + 1 + dz, rot, note=f'snow on {note} tier {N}')
        h += 1
        frames.append(local)
    if len(tiers) <= 2:                                   # a young tree: a short cone
        frames[-1].add('98100', GREEN, cx, h, cz, note=note + ' top')
        h += 3
    else:
        frames[-1].add('3942c', GREEN, cx, h, cz, note=note + ' top')
        h += 6
    for local, turned in zip(frames, turns):
        _turned(m, local, axis, TURN if turned else 0.0)
    m.on_stud('98138', SNOW, cx + 0.5, h, cz + 0.5, note=note + ' tip')       # a cone's spike read as a nozzle
    return {'top': h + 3, 'parts': m.count() - n0, 'width': tiers[0], 'turned': sum(turns)}


HUT_W, HUT_D = 16, 10          # a long low refuge: the logs' runs want even stretches between posts


def hut(m: Model, x0: int, z0: int, yb: int, rng: random.Random, seed: int = 5, tops: dict | None = None,
        roof: bool = True, measure: bool = True, chimney_y: int | None = None) -> dict:
    """The refuge: a rubble base five courses high (tops: the hill's, as rubble_ring takes them), a timber sill and
    floor, walls of logs laid flat (log_walls) with a plank door and a four-pane window with shutters in the
    front (posts at each side, beams' ends with lamps over the door), a small window in the right gable wall,
    the lamp-lit rooms behind the glass, a wall plate, the snow roof (roof) and a stone chimney outside the left
    gable. Returns what each part reports."""
    W, D = HUT_W, HUT_D
    zf = z0 + D - 1
    info = {}
    # the chimney's breast stands against the left wall's base: no stone proud there (one ran into it, audit)
    tops = dict(tops or {})
    for k in range(z0 + 3, z0 + 6):
        tops[(x0 - 1, k)] = 10 ** 6
    info['stone'] = rubble_ring(m, x0, z0, W, D, yb, STONE_COURSES, rng, tops=tops)
    ys = yb + 3 * STONE_COURSES
    cells = {(i, k) for i in range(x0, x0 + W) for k in range(z0, z0 + D)}
    inner = {(i, k) for i in range(x0 + 1, x0 + W - 1) for k in range(z0 + 1, z0 + D - 1)}
    # the sill and the floor one layer each of the biggest plates, the floor's joining the sill's pieces (woven
    # 2-wide runs were 36 parts under the walls, unseen)
    shapes = _shapes(TIMBER)
    sill = _plan(cells, rng, shapes, jitter=1.0)
    floor = _plan(inner, rng, shapes, {c: i for i, p in enumerate(sill) for c in p[4]}, jitter=1.0)
    for (yy, plates, note) in ((ys, sill, 'sill'), (ys + 1, floor, 'floor')):
        for (part, px, pz, rot, cc) in plates:
            m.add(part, TIMBER, px, yy, pz, rot, note=note)
    y = ys + 2
    Y, B = y * PLATE, y * PLATE + BAND
    door, win, side_win = 2, 10, 3
    global EAVE_CLEAR
    EAVE_CLEAR = set(range(x0 + door, x0 + door + 4)) | set(range(x0 + win, x0 + win + 4))
    # the front window stands mid-wall, under the eave's reach (at the wall's top the eave's snow hid it from the
    # Hero): two logs under it (a half band of 1 x 2 log bricks), its sill, the frame, a timber lintel over it
    plan = {'front': {'posts': [door - 1, door + 4, win - 1, win + 4],
                      'open': {i: {Y, B} for i in list(range(door, door + 4)) + list(range(win, win + 4))},
                      'span': [(win - 1, win + 4, Y + 40, Y + 48), (win - 1, win + 4, Y + 120, Y + 160)],
                      'runs': [(win, win + 3, 1, Y, '30136')],
                      'beams': [door - 1, door + 4]},
            # posts where no other wall's run stops: the back's apart from the front's, the left's from the right's
            # (check_design reads a line nothing crosses for six plates as a seam: v4's posts faced each other)
            'back': {'posts': [4, 11]},
            'left': {'posts': [0, 7]},
            'right': {'posts': [side_win - 1, side_win + 2], 'open': {side_win: {B}, side_win + 1: {B}},
                      'span': [(side_win - 1, side_win + 2, B, B + 8), (side_win - 1, side_win + 2, B + 56, B + 80)]}}
    # the floor's ring under the walls: tiles where logs lie (a log brick on its side has no hollow for a stud:
    # on studs it ran 4 LDU into the floor, audit), plates under the posts and the door
    TILES = {8: '4162', 6: '6636', 4: '2431', 2: '3069b', 1: '3070b'}
    for wall in WALLS:
        line = _wall_line(wall, x0, z0, W, D)
        spec = plan[wall]
        under_runs = {i for (i0, i1, *_r) in spec.get('runs', ()) for i in range(i0, i1 + 1)}
        studded = set(spec['posts']) | {i for i, bs in spec.get('open', {}).items() if Y in bs} - under_runs
        idx = list(range(-1, line['n'] + 1)) if wall in ('front', 'back') else list(range(line['n']))
        idx = [i for i in idx if 0 <= i < line['n']] if wall in ('left', 'right') else list(range(line['n']))
        for kind in (True, False):
            for seg in _segments([i for i in idx if (i in studded) == kind]):
                c = line['cell'](seg[0])
                lib2.run(m, lib2.PLATE1 if kind else TILES, TIMBER, c[0], ys + 1, c[1], len(seg),
                         'x' if line['along'][0] else 'z', rng, note='floor ring')
    info['walls'] = log_walls(m, x0, z0, W, D, y, rng, plan)
    # the door: a frame, the door in it (red as the shutters), a lintel of two plates over it and its posts, and
    # the lit room behind its panes
    f = m.add('60596', detail.col('60596', TIMBER), x0 + door, y, zf, 0, note='door frame')
    info['door'] = detail.put(m, f, '60623', detail.col('60623', SHUTTER, LOG), (-32, 0, 5), detail.ID, note='door')
    for k in (18, 19):
        m.add('3710', TIMBER, x0 + door, y + k, zf, 0, note='door lintel')
    for k in range(2):                              # a row back (the door's handle); 1 x 4 x 3 panels, no bricks
        m.add('60581', LIT, x0 + door, y + 9 * k, zf - 2, 0, note='lit room')
    # the front window on its sill, a lintel over it, the lit wall behind it on a dark stand
    m.add('3666', TIMBER, x0 + win - 1, y + 5, zf, 0, note='window sill')
    info['window'] = window(m, 'front', win, x0, z0, W, D, y + 6)
    m.add('3009', TIMBER, x0 + win - 1, y + 15, zf, 0, note='window lintel')
    for k in (18, 19):
        m.add('3666', TIMBER, x0 + win - 1, y + k, zf, 0, note='window lintel')
    for k in range(2):
        m.add('3010', lib2.DBG, x0 + win, y + 3 * k, zf - 1, 0, note='lit wall stand')
    m.add('60581', LIT, x0 + win, y + 6, zf - 1, 0, note='lit wall')
    # the gable window: sill, a 1 x 2 x 2 frame with its glass, a lintel brick; lit behind
    gx = x0 + W - 1
    gz = z0 + 1 + side_win
    m.add('3710', TIMBER, gx, B / PLATE, gz - 1, 1, note='gable window sill')
    t = m.add('60592', FRAME, gx, B / PLATE + 1, gz, 1, note='gable window')
    detail.put(m, t, '60601', lib2.TRANS_CLEAR, (0, 0, 0), detail.ID, note='gable window glass')
    m.add('3010', TIMBER, gx, B / PLATE + 7, gz - 1, 1, note='gable window lintel')
    for k in range(3):
        m.add('3004', lib2.DBG, gx - 1, y + 3 * k, gz, 1, note='lit wall stand')
    for k in (9, 10):
        m.add('3023b', lib2.DBG, gx - 1, y + k, gz, 1, note='lit wall stand')
    for k in range(3):
        m.add('3004', LIT, gx - 1, y + 11 + 3 * k, gz, 1, note='lit wall')
    top = info['walls']['top']
    info['plate'] = wall_plate(m, x0, z0, W, D, top)
    if roof:
        info['roof'] = snow_roof(m, x0, top + 1, z0, W, D, seed=seed, measure=measure, upper=SNOW)
        ridge = info['roof'].get('top', top + 14)
    else:
        ridge = top + 14
    # the breast against the gable to the wall's top, the stack (12 LDU clear of the verge's boards) to just over
    # the ridge
    info['chimney'] = stone_chimney(m, x0, z0, yb if chimney_y is None else chimney_y, top + 1, int(ridge) + 2, rng)
    info['top'] = top
    return info


def module_hut(seed: int = 5, roof: bool = True, measure: bool = True) -> tuple[Model, dict]:
    """Module one (and two, with roof): the refuge on a dark stand, no hill, for its own look."""
    rng = random.Random(seed)
    m = Model('alpine hut, the refuge')
    x0, z0 = 8, 2
    stand = {(i, k) for i in range(0, x0 + HUT_W + 2) for k in range(0, z0 + HUT_D + 2)}
    yb = slab(m, stand, 0, lib2.DBG, rng, note='stand')
    info = hut(m, x0, z0, yb, rng, seed=seed, roof=roof, measure=measure)
    return m, info


# -- the scene's props -------------------------------------------------------------------------------------------

def log_store(m: Model, x: int, z: int, n: int, y: int, rng: random.Random, courses: int = 3) -> dict:
    """Split logs stacked against a wall, their sawn ends out toward -x: two rows deep (x, x + 1) and n long from
    z; in each course the outer row side-stud bricks, each with a round tile (a log's end, tan or dark tan) on its
    stud, the inner row a brick; a plate over each course ties the rows (a line nothing crosses for six plates is a
    seam); on top a plank lid under snow, its lip rolling over the outer edge."""
    n0 = m.count()
    m.add(lib2.PLATE2[n], TIMBER, x, y, z, 1, note='log store floor')     # the lowest ends clear of the snow
    yy = y + 1
    for c in range(courses):
        for k in range(n):
            b = m.add('87087', detail.col('87087', TIMBER), x, yy, z + k, 3, note='log store')
            detail.put(m, b, '98138', rng.choice((lib2.TAN, lib2.DARK_TAN, lib2.DARK_TAN)), (0, 10, -18),
                       (1, 0, 0, 0, 0, -1, 0, 1, 0), note='log store, sawn end')
        lib2.run(m, LOGS_HIDDEN, TIMBER, x + 1, yy, z, n, 'z', rng, note='log store')
        yy += 3
        if c < courses - 1:
            m.add(lib2.PLATE2[n], TIMBER, x, yy, z, 1, note='log store tie')
            yy += 1
    m.add(lib2.PLATE2[n], TIMBER, x, yy, z, 1, note='log store lid')
    for k in range(0, n, 2):
        if k + 1 < n:
            m.add('15068', SNOW, x, yy + 1, z + k, DIR_ROT[(-1, 0)], note='snow on the log store')
        else:
            m.add('11477', SNOW, x, yy + 1, z + k, DIR_ROT[(-1, 0)], note='snow on the log store')
    return {'parts': m.count() - n0, 'top': yy + 3}


LOGS_HIDDEN = {4: '3010', 3: '3622', 2: '3004', 1: '3005'}


def ski_rack(m: Model, x: int, z: int, y: int, skis=(lib2.YELLOW, lib2.YELLOW), at=(1, 3), width: int = 6) -> dict:
    """A rack by the door, a row out from the wall: two posts (round bricks and plates, 64 LDU) and a 1 x width
    plate over them along x at row z; under the plate, at the cells at (from x), a side-stud brick per ski hangs by
    its side stud, its open bottom toward +z, and a ski stands upright in it, the ski's own stud in that bottom,
    its tail just off the snow and its tip over the rack (99774 has only the one stud: no other way to stand it).
    A stud apart, the two read as a pair of skis (side by side they read as one yellow board, v9)."""
    n0 = m.count()
    for px in (x, x + width - 1):
        for k in range(2):
            m.add('3062b', TIMBER, px, y + 3 * k, z, note='ski rack post')
        for k in range(2):
            m.add('4073', TIMBER, px, y + 6 + k, z, note='ski rack post')
    rail = m.add(lib2.PLATE1[width], TIMBER, x, y + 8, z, 0, note='ski rack')
    HANG = (1, 0, 0, 0, 0, 1, 0, -1, 0)
    for i, colour in zip(at, skis):
        # in the rail's frame (origin its top's middle, LDraw: y down, -z out): the cell's anti-stud under it at
        # (cx, 8, 0); the brick's side stud there, its body hanging 20 under the rail and its bottom 14 out
        cx = i * STUD - (width * STUD) / 2 + STUD / 2
        b = detail.put(m, rail, '87087', detail.col('87087', TIMBER), (cx, 18, 10), HANG, note='ski rack holder')
        detail.put(m, b, '99774', colour, (0, 24, 0), (1, 0, 0, 0, 1, 0, 0, 0, 1), note='ski')
    return {'parts': m.count() - n0}


SLATS = (0, 2)          # the sled's slat rows from its back


def sled(m: Model, x: int, z: int, y: int) -> dict:
    """A wooden sled on the snow's studs at y, pointing +z (the lead's look at module 3: v10's read as a box): two
    1 x 6 runners four studs apart, their front two studs curling up in a curved slope each; on round bricks over
    the runners at the SLATS rows, slats of 1 x 4 tiles across, the snow showing between them. Cells x..x+3,
    z..z+5. Returns {'parts': n}."""
    n0 = m.count()
    for rx in (x, x + 3):
        m.add('3666', lib2.BLACK, rx, y, z, 1, note='sled runner')
        m.add('11477', lib2.BLACK, rx, y + 1, z + 4, 2, note='sled runner tip')     # high at the front
        for dz in SLATS:
            m.add('3062b', lib2.BLACK, rx, y + 1, z + dz, note='sled stanchion')
    # brown slats across, each on two round bricks a brick over the runners, the snow showing between them (a deck
    # under the slats read as a pallet, critic 2; all brown as one slab, critic 1; slats a plate over runners flush
    # with the snow's tiles read as railway track, critic 4)
    for dz in SLATS:
        m.add('2431', lib2.REDDISH_BROWN, x, y + 4, z + dz, note='sled slat')
    return {'parts': m.count() - n0}


_HAND = ((-21.504, 8.877, -21.214), (0.80744, 0.576641, 0.120828, -0.588581, 0.77992, 0.210248, 0, -0.240924, 1.0))
_BROOM = ((-34.313, -9.271, -29.898), (0, 0.585975, -0.809556, 0, 0.809297, 0.586236, 1, 0, 0))


def _grip() -> tuple:
    (hp, hm), (bp, bm) = _HAND, _BROOM
    H = (hm[0:3], hm[3:6], hm[6:9])
    B = (bm[0:3], bm[3:6], bm[6:9])
    Ht = tuple(tuple(H[j][i] for j in range(3)) for i in range(3))
    d = tuple(bp[i] - hp[i] for i in range(3))
    pos = lib2.apply(Ht, d)
    M = lib2.mul(Ht, B)
    return pos, tuple(v for row in M for v in row)


def sweeper(m: Model, x: int, y: float, z: int, rot: int, slide: float = 26.0) -> dict:
    """A figure in a red knit cap and a blue jacket with a push broom in the right hand, held as 10182's figure
    holds 3836 (the hand's own frame), so the broom trails from the hand down behind the figure to its head on
    the step."""
    idx = lib2.minifig(m, x, y, z, rot, torso=lib2.BLUE, legs=lib2.DBG, hair=lib2.REDDISH_BROWN, note='figure')
    cap = idx[-1]
    m.parts[cap]['part'], m.parts[cap]['colour'] = '41334', lib2.RED
    pos, M = _grip()
    # slid up through the hand (a bar turns and slides in a hand's clip) till its head lies on the stoop: at
    # 10182's grip, with this figure's arms, the head ran 14 LDU into the stone
    pos = tuple(pos[i] - slide * M[3 * i + 1] for i in range(3))
    broom = detail.put(m, idx[6], '3836', lib2.REDDISH_BROWN, pos, M, note='broom')
    return {'figure': idx, 'broom': broom}


SCENE_W, SCENE_D = 31, 19


BACK_RISE = 2     # the courses the snow behind the hut stands over the slope's back: halfway up the back wall (critic 1)


def scene(seed: int = 5, measure: bool = True) -> tuple[Model, dict]:
    """Module three: the refuge sunk into a snowy slope, its back at the stone base's top and its front a course
    lower, the slope falling away in terraces toward the front; a stoop of stone at the door and a trodden path
    down from it with a step; a figure sweeping the stoop; skis in a rack by the door; split logs stacked against
    the left gable by the chimney; a sled in the snow; two firs grouped on the right (tall, young)."""
    rng = random.Random(seed)
    m = Model('alpine hut in deep snow')
    BW, BD = SCENE_W, SCENE_D
    x0, z0 = 5, 2
    W, D = HUT_W, HUT_D
    zf = z0 + D - 1
    base = {(i, k) for i in range(BW) for k in range(BD)}
    yb = slab(m, base, 0, lib2.DBG, rng, note='base', jitter=0.95)
    hut_cells = {(i, k) for i in range(x0, x0 + W) for k in range(z0, z0 + D)}
    breast = {(i, k) for i in range(x0 - 5, x0) for k in range(z0 + 3, z0 + 6)}
    door = x0 + 2
    stoop = {(i, k) for i in range(door, door + 4) for k in range(zf + 1, zf + 4)}
    step = {(i, zf + 4) for i in (door + 1, door + 2)}
    path = {(i, k) for i in (door + 1, door + 2) for k in range(zf + 5, BD)}
    solid = hut_cells | stoop | step
    # the slope: three edges falling toward the front (rows from the back), each wandering a stud or two, the path's
    # columns and the hut's front kept square (the stoop on terrace 2)
    EDGES = (z0 + 6, zf + 5)
    jit, prev = {}, None
    for e in EDGES:
        j, row = 0, {}
        for i in range(BW):
            if i not in (door + 1, door + 2, door + 3) and i and rng.random() < 0.4:
                j = max(-2, min(2, j + rng.choice((-1, 1))))
                if e == zf + 5 and x0 - 1 <= i <= x0 + W:
                    j = max(j, 1)
                if prev is not None:
                    j = max(j, prev[i] + EDGES[EDGES.index(e) - 1] - e + 2)
            row[i] = j
        jit[e], prev = row, row
    # the lowest terrace was a one-stud ledge along the front (a stand's stepped plates, the lead's look at module
    # 3): the front is terrace 1 to the edge now, its snow rolling over a face of rock there
    level = {c: max(1, sum(1 for e in EDGES if c[1] < e + jit[e][c[0]])) for c in base - solid}
    # the slope a brick higher again behind the hut and past both gables' back halves, so the refuge sits in it
    # (critic 1: the ground rose a brick front to back, the back wall stood clear)
    for c in level:
        if c[1] < 2 and x0 - 1 <= c[0] <= x0 + W:       # against the back wall itself, higher still
            level[c] += BACK_RISE
        if c[1] < 2 or (c[1] < 4 and c[0] > x0 + W + 1):          # (the log ends stand a stud past the wall)
            level[c] += 1
    # things standing on the snow bed's studs: kept cells, each group one level
    # the log store between the chimney's breast and the front wall's corner stub (a stub's end sticks out a
    # stud past the gable)
    stores = {(i, k) for i in (x0 - 2, x0 - 1) for k in range(z0 + 6, z0 + 9)}
    # the rack a row out from the wall: its holders' top studs point at the wall (in the first row, 4 LDU into the
    # logs, audit)
    rack = {(i, zf + 2) for i in range(door + 4, door + 10)}
    sled_at = (0, zf)
    sled_cells = {(sled_at[0] + i, sled_at[1] + k) for i in range(4) for k in range(6)}
    # the shovelled path's low banks, either side of it, and two soft mounds of snow on the open ground
    banks = {(i, k) for i in (door - 1, door, door + 3, door + 4) for k in range(zf + 5, BD)}
    mounds = [(17, 15)]
    mound_cells = [{(mx + i, mz + k) for i in range(4) for k in range(4)} for (mx, mz) in mounds]
    # the tall fir on one round brick: on two its lowest tier stood clear of all else for six plates, its edge a
    # line nothing crossed (check_design's seam)
    firs = [((26, 3), (8, 6, 4), 1), ((27, 11), (6, 4), 1)]
    fir_feet = [{(c[0] + i, c[1] + k) for i in (0, 1) for k in (0, 1)} for (c, _t, _n) in firs]
    # under a fir's lowest tier the ground one level (its foot plate's underside clears the snow there)
    spread = [{(c[0] - (t[0] - 2) // 2 + i, c[1] - (t[0] - 2) // 2 + k) for i in range(t[0]) for k in range(t[0])} & set(level)
              for (c, t, _n) in firs]
    # (a fir's ground raised to its highest cell: at the lowest, the tall fir stood in a pit behind the hut)
    for n_, group in enumerate([stores, rack, sled_cells, breast] + mound_cells + spread):
        lv = (max if n_ >= 4 + len(mound_cells) else min)(level[c] for c in group)
        for c in group:
            level[c] = lv
    poles = {(door - 2, zf + 5), (door + 6, BD - 1)}      # (one before the skis crossed them, critic 1)
    # the sled levelled over its whole foot, but only its runners' cells left as studs: the snow under its deck
    # tiled (bare studs showed between the runners, v12)
    runners = {c for c in sled_cells if c[0] in (sled_at[0], sled_at[0] + 3)}
    # a bank of snow against the back wall: 2 x 2 curved slopes along it, rising to the logs (a flat top on the
    # raised back read as a box, critic 1 and the trial at 22:42Z)
    back_bank = {(i, k) for i in range(x0, x0 + W) for k in (0, 1)}
    keep = stores | rack | runners | breast | poles | banks | set().union(*fir_feet) | set().union(*mound_cells)
    keep |= back_bank
    # the front's roll: the last two rows, wherever nothing else stands
    rounded = {(i, k) for i in range(BW) for k in (BD - 2, BD - 1)} - keep - path - sled_cells
    rounded = {c for c in rounded if (c[0], BD - 2) in rounded and (c[0], BD - 1) in rounded}
    info = {'level': level}
    # no drift under the skis' tails (a drift's three plates ran into a ski, the app's Tested)
    under_skis = {(i, zf + 3) for i in range(door + 4, door + 10)}
    # nor before the log store's sawn ends, which stand a plate out from its side (a drift ran 8 LDU into two)
    under_skis |= {(x0 - 3, k) for k in range(z0 + 6, z0 + 9)} | sled_cells | back_bank
    info['ground'] = hill(m, level, yb, rng, path=path, keep=keep, solid=solid, bed_jitter=0.95, wall_drift=0.2,
                          drift_share=0.5, flat=under_skis, trod_colour=lib2.LBG, footprint=None, rounded=rounded)
    tops = dict(info['ground']['tops'])
    for c in stores:
        tops[(x0 - 1, c[1])] = 10 ** 6
    for i in range(door, door + 4):                       # the stoop against the base: no stone proud there
        tops[(i, zf + 1)] = 10 ** 6
    info['hut'] = hut(m, x0, z0, yb, rng, seed=seed, tops=tops, measure=measure,
                      chimney_y=terrace_top(yb, level[(x0 - 1, z0 + 3)]))
    y_door = yb + 3 * STONE_COURSES + 2
    stone = lib2.mix(*STONE)
    # the stoop: stone from the base to the door's sill, courses bonded (a 2 x 4 and a 1 x 4, the other way round
    # each course), two plates, then tiles but for the two studs the figure stands on and a stud of swept snow
    for k in range(STONE_COURSES):
        z2 = zf + 1 if k % 2 == 0 else zf + 2
        m.add('3001', stone(rng), door, yb + 3 * k, z2, note='stoop')
        m.add('3010', stone(rng), door, yb + 3 * k, zf + 3 if k % 2 == 0 else zf + 1, note='stoop')
    m.add('3020', lib2.DBG, door, y_door - 2, zf + 1, note='stoop')
    m.add('3710', lib2.DBG, door, y_door - 2, zf + 3, note='stoop')
    top = y_door - 1
    m.add('63864', lib2.LBG, door, top, zf + 1, 1, note='stoop top')
    m.add('3023b', lib2.LBG, door + 1, top, zf + 1, 1, note='stoop top')
    m.add('3070b', lib2.LBG, door + 1, top, zf + 3, note='stoop top')
    m.add('2412b', lib2.DBG, door + 2, top, zf + 1, 1, note='boot scraper')
    m.add('3024', lib2.LBG, door + 2, top, zf + 3, note='stoop top')
    m.add('15470', SNOW, door + 2, top + 1, zf + 3, note='swept snow')
    m.add('3024', lib2.LBG, door + 3, top, zf + 1, note='stoop top')
    m.add('85861', SNOW, door + 3, top + 1, zf + 1, note='swept snow')
    m.add('3069b', lib2.LBG, door + 3, top, zf + 2, 1, note='stoop top')
    # the step down to the path, a course of stone, a plate and a slab
    for k in range(STONE_COURSES - 1):
        m.add('3004', stone(rng), door + 1, yb + 3 * k, zf + 4, note='step')
    m.add('3023b', lib2.DBG, door + 1, y_door - 5, zf + 4, note='step')
    m.add('3069b', lib2.LBG, door + 1, y_door - 4, zf + 4, note='step')
    info['sweeper'] = sweeper(m, door + 1, y_door, zf + 1, 3)
    P = lambda c: terrace_top(yb, level[c])  # noqa: E731
    info['rack'] = ski_rack(m, door + 4, zf + 2, P((door + 4, zf + 2)), skis=(lib2.YELLOW, lib2.YELLOW))
    info['store'] = log_store(m, x0 - 2, z0 + 6, 3, P((x0 - 2, z0 + 6)), rng, courses=2)
    info['sled'] = sled(m, sled_at[0], sled_at[1], P(sled_at))
    # the banks: a 2 x 1 curved slope a row, falling to the path (thrown off it by the figure's shovel)
    for k in range(zf + 5, BD):
        for (bx, rot) in ((door - 1, 1), (door + 3, 3)):
            m.add('11477', SNOW, bx, P((bx, k)), k, rot, note='snow bank')
    # a mound: four 2 x 2 curved slopes round a point, each falling outward a quarter turn on from the last (a 4 x 4
    # dome read as a snowball, two as a pair of them, v11; a dome's round foot left its corners' studs bare)
    for (mx, mz) in mounds:
        for (dx, dz, rot) in ((0, 0, 2), (2, 0, 1), (2, 2, 0), (0, 2, 3)):
            m.add('15068', SNOW, mx + dx, P((mx, mz)), mz + dz, rot, note='snow mound')
    for i in range(x0, x0 + W, 2):
        m.add('15068', SNOW, i, P((i, 0)), 0, 2, note='back wall drift')
    # red snow poles either side of the path's foot (a winter path's markers)
    for c in poles:
        m.add('3957a', lib2.RED, c[0], P(c), c[1], note='snow pole')
    for i in (0, 2, 4):                                   # snow lying on the rack's rail
        m.add('35480', SNOW, door + 4 + i, P((door + 4, zf + 2)) + 9, zf + 2, note='snow on the rack')

    info['firs'] = [fir(m, c[0], P(c), c[1], tiers=t, trunk=n, note=['fir', 'young fir'][i])
                    for i, (c, t, n) in enumerate(firs)]
    info['window'] = info['hut']['window']
    return m, info


def _ref(m: Model, i: int) -> str:
    p = m.parts[i]
    ox, oy, oz = p['origin']
    return f'PART {p["part"]} {p["colour"]} ' + ' '.join(lib2._num(v) for v in (ox, -oy, -oz))


SHUTTER_TURN = 180          # open (folded back on the logs) to closed (over the glass): a half turn about the pin


def shutter_lines(m: Model, windows: list, seconds: float = 3.0, name: str = 'Close the shutters') -> list[str]:
    """The motion: every window's two shutters swung a half turn on their pins, from folded back against the logs
    to shut over the glass, eased, the pair turning opposite ways (docs/MOTIONS.md)."""
    out = [f'0 !BRICKWORKS MOTION "{name}" AFTER "" SECONDS {lib2._num(seconds)}']
    k = 0
    for w in windows:
        for i, sign in zip(w['shutters'], (-1, 1)):
            k += 1
            out += [f'0 !BRICKWORKS MOTION_TRACK "{name}" {k} TURN AT 0 JOINT {_ref(m, i)}',
                    f'0 !BRICKWORKS MOTION_KEY "{name}" {k} 0 0 EASE',
                    f'0 !BRICKWORKS MOTION_KEY "{name}" {k} {lib2._num(seconds)} {sign * SHUTTER_TURN} EASE']
    return out


def write(m: Model, path, title: str, motions: list[str]) -> Path:
    path = Path(path)
    head = [f'0 {title}', f'0 Name: {path.name}', '0 Author: BrickManBill', '0 !LDRAW_ORG Unofficial_Model']
    path.write_text('\n'.join(head + motions + [''] + m.ldr_lines()) + '\n', encoding='utf-8')
    return path


def main(argv: list[str]) -> int:
    out = Path(argv[0]) if argv else Path('.')
    out.mkdir(parents=True, exist_ok=True)
    what = argv[1] if len(argv) > 1 else 'scene'
    if what in ('hut', 'hutroof'):
        m, info = module_hut(roof=what == 'hutroof')
        path = write(m, out / f'{what}.ldr', 'Alpine hut: the refuge' + (' under its roof' if what == 'hutroof' else ''),
                     shutter_lines(m, [info['window']]))
        w = info['walls']
        print(f"{path}: {m.count()} parts; walls {w['runs']} runs, {w['logs']} logs, {w['ends']} ends, "
              f"{len(w['beams'])} beam parts; chimney {info['chimney']}")
        if 'roof' in info:
            g = info['roof'].get('gaps', {})
            print('  roof', info['roof'].get('pitch'), g)
        print(f"  ties {w.get('ties')}; seams {signalbox.seams(m)}")
        print(f'  {len(m.problems)} problems')
        for p in m.problems[:20]:
            print('   ', p)
        return 0
    if what == 'scene':
        m, info = scene()
        path = write(m, out / 'hut.ldr', 'Alpine hut in deep snow', shutter_lines(m, [info['window']]))
        import vocab
        shapes = vocab.measure(vocab.read_ldraw(str(path)))['shapes']
        g = {k: v for k, v in info['ground'].items() if k != 'tops'}
        print(f"{path}: {m.count()} parts, {shapes} shapes; ground {g}; store {info['store']}; rack {info['rack']}; "
              f"sled {info['sled']}; firs {[f['parts'] for f in info['firs']]}")
        print(f"  seams {signalbox.seams(m)}")
        print(f'  {len(m.problems)} problems')
        for p in m.problems[:30]:
            print('   ', p)
        return 0
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
