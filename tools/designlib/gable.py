"""gable: a pitched roof closed at its ridge and both gables, by the official sets' rule, measured by ridgegap.

Every blind trial of showcase12's gingerbread house said "the roof panels gap visibly at the gable", and
ridgegap.py measures what they saw on its v13: from the Hero a pocket 13 LDU wide under the ridge beam's end at the
door gable, between the halves' top ends and the beam (17 LDU square on, with a band 8-12 LDU wide between the
gable's stepped top and the halves' undersides down both rakes, open into the attic). The roof audit passed the
file: it asks whether the halves meet a cap, not whether anyone can see into the roof.

How the official sets close a gable (bench/results/techridge-2026-12-27/FINDINGS.txt, read from their files): none
fits its gable infill to the roof. 10267 Gingerbread House leaves 3-17 LDU between its studs-up infill and the
halves; 21325 Medieval Blacksmith 11-22 and a 24 x 40 slot under its ridge. Each hides it: the halves overhang the
gable face by a stud, and the verge is deeper than the clearance (10267: a plate on the underside of each half at
the verge only, under the panel and the tiles, a three-layer stripe; 21325: a rake a stud thick in front of the
face, its inner edge past the infill's); the apex is closed by a part of its own (10267's infill ends in two cheese
slopes back to back under its ridge; 21325's finial on the ridge's end).

`closed_roof` lays that on lib2.hinged_roof's closed ridge (two halves on tilting hinges, the front one running on
past the back's top edge):

- mitred (lib2.hinged_roof(..., mitre=True)): the two pitches add to 90 degrees within a fraction of one, so the
  front's square end lies on the back's top face and its rows end at it (within 0.5 LDU over depths 8-14): one peak
  seen from either gable, not the step the closed ridge left (its front ran a cap's width past the back). The
  pitches stay within 2.3 degrees of each other, near 45; the front's panel stands on 0-2 spacer plates over its
  hinges where that is what makes its end meet (cap_lift 'match': its top row on as many plates as the back's);
- the verge stripe (10267's): under each half's two verge columns plates hung from the panel, two deep over the
  eave wall and the row in from it, so the rake's edge is a band deeper than the gap behind it;
- the gable (fill_gable, fill_gable_top): studs up under the halves, every cell as high as it clears them: a sill,
  courses of 1-wide bricks in a running bond, then bricks and plates cell by cell, cheese slopes facing out, a
  double slope across the apex (3044b over an even span, 35464 1 x 1 over an odd one's middle cell). A part is laid
  only where its exact shape keeps 1 LDU off every part's body.
- then it measures itself (ridgegap.measure, the gables given) and returns the numbers.

Styles: slate, tile, pantile, thatch (lib2.ROOF_STYLES); depths 8-14.

    python3 tools/designlib/gable.py OUTDIR [STYLE DEPTH ...]   a small house a style and depth, its .ldr and gaps
"""
from __future__ import annotations

import json
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
import ridgegap  # noqa: E402
from lib2 import Model, STUD, PLATE  # noqa: E402


def _obbs(m: Model, lo: tuple, hi: tuple) -> list:
    """The bodies of every part of m whose box reaches into lo..hi (LDU), as oriented boxes."""
    out = []
    for p in m.parts:
        if all(p['hi'][i] >= lo[i] - 1 and p['lo'][i] <= hi[i] + 1 for i in range(3)):
            out.append(lib2._obb_of(p['part'], p['M'], p['origin']))
    return out


def clear(m: Model, part: str, M: tuple, origin: tuple) -> bool:
    """Does the part keep off every part of m (by more than the 1 LDU two lattice parts may share)? The part by its
    exact convex pieces without its studs (a slope's sloped face, not its box), the others by their bodies as
    oriented boxes (separating axes: the piece's faces and the box's)."""
    lo, hi = lib2.box_of(part, M, origin)
    others = _obbs(m, lo, hi)
    if not others:
        return True
    top = lib2.body(part)[4]
    pieces = []
    for verts, normals in ridgegap.shape(part):
        if max(v[1] for v in verts) > top + 0.5:
            continue                    # its studs: they go into what stands on it
        wv = [tuple(a + b for a, b in zip(ridgegap._mv(M, v), origin)) for v in verts]
        pieces.append((wv, [ridgegap._unit(ridgegap._mv(M, n)) for n in normals]))
    for c, A, h in others:
        for wv, normals in pieces:
            for L in normals + list(A):
                pv = [ridgegap._dot(v, L) for v in wv]
                cc = ridgegap._dot(c, L)
                r = sum(h[k] * abs(ridgegap._dot(A[k], L)) for k in range(3))
                if max(pv) <= cc - r + 1.0 or cc + r <= min(pv) + 1.0:
                    break
            else:
                return False
    return True


def _tip(local: Model, a: float, pin: tuple) -> list:
    """A half's local parts tipped as hinged_roof tips them: turned a about the hinges' pin line."""
    R = lib2._rx(a)
    out = []
    for p in local.parts:
        o = p['origin']
        w = lib2.apply(R, (o[0] - pin[0], o[1] - pin[1], o[2] - pin[2]))
        out.append((p['part'], p['colour'], (w[0] + pin[0], w[1] + pin[1], w[2] + pin[2]), lib2.mul(R, p['M']),
                    p['note']))
    return out


def _fits_tipped(m: Model, part: str, colour, vx: int, yy: int, r: int, a: float, pin: tuple) -> bool:
    cell = Model('cell')
    cell.add(part, colour, vx, yy, r, note='probe')
    (p, _c, o, M, _n), = _tip(cell, a, pin)
    return clear(m, p, M, o)


def verge_stripe(m: Model, sv: dict, y: int, colour, rng: random.Random) -> int:
    """10267's verge: under each half's two verge columns a run of plates hung from the panel's underside, tipped
    with the half, over every row where it clears what is laid (the front half runs on past the back's top, and its
    stripe stops where the back half begins); two plates deep over the eave wall and the row in from it, where the
    gable's first courses stand lowest under the half (one plate left a 3 LDU triangle open there). Returns the
    parts laid."""
    laid = 0
    x0, L, overhang, pin_y = sv['x0'], sv['L'], sv['overhang'], sv['pin_y']
    for front in (False, True):
        a, n, _raise, pz, row = sv['front' if front else 'back']
        yp = y + sv.get('panel_lift', {}).get('front' if front else 'back', 0)
        rows = list(range(row - (n - 1), row + overhang + 1)) if front else list(range(row - overhang, row + n))
        tip_a, pin = (a if front else -a), (0.0, pin_y, pz)
        for vx in (x0, x0 + L - 1):
            ok = [r for r in rows if _fits_tipped(m, '3024', colour, vx, yp + 2, r, tip_a, pin)]
            local = Model('stripe')
            for seg in lib2._segments(ok):
                lib2.run(local, lib2.PLATE1, colour, vx, yp + 2, seg[0], len(seg), 'z', rng, note='verge stripe')
            for r in ok:
                if abs(r - row) <= 1 and _fits_tipped(m, '3024', colour, vx, yp + 1, r, tip_a, pin):
                    local.add('3024', colour, vx, yp + 1, r, note='verge stripe')
            for (part, c, o, M, note) in _tip(local, tip_a, pin):
                m.add_at(part, c, o, M, note=note, check=False)
                laid += 1
    return laid


def _tops(m: Model, gx: int, rows: list, y: int) -> dict:
    """The top (plates) of what stands studs up in each cell (gx, row) over the walls' top y."""
    out = {}
    for r in rows:
        top = y
        for p in m.parts:
            if ridgegap.tipped(p['M']):
                continue
            lo, hi = p['lo'], p['hi']
            if lo[0] < (gx + 1) * STUD - 1 and hi[0] > gx * STUD + 1 and lo[2] < (r + 1) * STUD - 1 and \
                    hi[2] > r * STUD + 1 and lo[1] >= y * PLATE - 1:
                top = max(top, round(hi[1] / PLATE))
        out[r] = top
    return out


def _under_roof(under, r: int, top: float) -> bool:
    """Is cell row r under the halves all across, their underside over `top` (LDU)?"""
    us = [under((r + f) * STUD) for f in (0, 0.5, 1)]
    return all(u is not None and u > top for u in us)


def _runs(cells: list, inside: set) -> list:
    """Consecutive cells split where they go in or out of a set: [(cells, in it)]."""
    out = []
    for c in cells:
        if out and (c in inside) == out[-1][1] and c == out[-1][0][-1] + 1:
            out[-1][0].append(c)
        else:
            out.append(([c], c in inside))
    return out


def fill_gable(m: Model, gx: int, y: int, z: int, depth: int, colour, timber, rng: random.Random, under) -> int:
    """A gable wall studs up under the halves: a timber sill, then courses of 1-wide bricks in a running bond over
    the cells a brick still clears (two rows symmetric about the middle in the timber's colour, posts). under: z
    (LDU) -> the halves' underside. The sill and every course go round what already stands there (a window set in
    the gable on its own sill, before). Returns the courses laid."""
    sill = []
    for r in range(z, z + depth):
        probe = Model('p')
        p = probe.parts[probe.add('3024', timber, gx, y, r, note='probe')]
        if clear(m, p['part'], p['M'], p['origin']):
            sill.append(r)
    for seg in lib2._segments(sill):
        lib2.run(m, lib2.PLATE1, timber, gx, y, seg[0], len(seg), 'z', rng, note='gable sill')
    mid = depth / 2
    posts = {z + i for i in range(depth) if abs(i + 0.5 - mid) in (1.5, 2.0)}
    seams = frozenset()
    yy, courses = y + 1, 0
    while True:
        ok = []
        for r in range(z, z + depth):
            if not _under_roof(under, r, (yy + 3) * PLATE):
                continue
            probe = Model('p')
            p = probe.parts[probe.add('3005', colour, gx, yy, r, note='probe')]
            if clear(m, p['part'], p['M'], p['origin']):
                ok.append(r)
        if not ok:
            break
        joints = set()
        for seg in lib2._segments(ok):
            for cells, post in _runs(seg, posts):
                js = lib2.run(m, lib2.BRICK1, timber if post else colour, gx, yy, cells[0], len(cells), 'z', rng,
                              avoid=seams, note='gable post' if post else 'gable plaster')
                joints |= set(js) | {cells[0], cells[-1] + 1}
        seams = frozenset(joints)
        yy += 3
        courses += 1
    return courses


def fill_gable_top(m: Model, gx: int, y: int, z: int, depth: int, colour, rng: random.Random, apex: float,
                   under) -> int:
    """Up into the gable's top under the halves, as 10267's is closed (its infill ends in two cheese slopes back to
    back at the apex): over fill_gable's courses each cell stacked with bricks and plates while they clear the
    halves, then cheese slopes facing out, 45-degree slopes where two cells stand level, and a double slope under
    the apex. apex: the ridge's z (LDU). Returns the parts laid."""
    rows = list(range(z, z + depth))
    laid = 0
    changed = True
    while changed:
        changed = False
        tops = _tops(m, gx, rows, y)
        for r in rows:
            for part, h in (('3005', 3), ('3024', 1)):
                if not _under_roof(under, r, (tops[r] + h) * PLATE):
                    continue
                probe = Model('p')
                p = probe.parts[probe.add(part, colour, gx, tops[r], r, note='gable top')]
                if clear(m, p['part'], p['M'], p['origin']):
                    m.add_at(p['part'], p['colour'], p['origin'], p['M'], note='gable top', check=False)
                    laid += 1
                    changed = True
                    break
    tops = _tops(m, gx, rows, y)
    for r in rows:
        cands = []
        if r + 1 in rows and tops[r] == tops[r + 1] and abs((r + 1) * STUD - apex) <= STUD / 2:
            cands.append(('3044b', 0, r))                        # an even span: a double slope across the apex
        if abs((r + 0.5) * STUD - apex) <= STUD / 2:
            cands += [('35464', 0, r), ('35464', 1, r)]           # an odd span's middle cell: a 1 x 1 double
        side = 0 if (r + 0.5) * STUD > apex else 2                # a slope at rot 0 runs down toward +z
        if side == 0 and r + 1 in rows and tops[r + 1] == tops[r]:
            cands.append(('3040b', 0, r))
        if side == 2 and r - 1 in rows and tops[r - 1] == tops[r]:
            cands.append(('3040b', 2, r - 1))
        cands.append(('54200', side, r))
        for part, rot, low in cands:
            probe = Model('p')
            p = probe.parts[probe.add(part, colour, gx, tops[low], low, rot, note='gable top')]
            if clear(m, p['part'], p['M'], p['origin']):
                m.add_at(p['part'], p['colour'], p['origin'], p['M'], note='gable top', check=False)
                laid += 1
                tops = _tops(m, gx, rows, y)
                break
    return laid


def _matched(style: str, boards=None) -> str:
    """The style with its closed ridge's front top row on as many plates as the back's (cap_lift 'match'), and its
    panel in the boards' colour (as beam_roof lays 21325's: the panel shows only at the eave and the verges, so its
    edge, the verge trim over it and the stripe under it read as one board; in the slates' grey the verge's end read
    from the Hero as a stack of grey plates), registered once."""
    name = f'{style}_closed' + (f'_{boards}' if boards is not None else '')
    if name not in lib2.ROOF_STYLES:
        # the verge trim one run of plates under one of tiles down each verge (as ginger.py's): a board, not a 1 x 1
        # plate and tile a row
        st = dict(lib2.ROOF_STYLES[style], cap_lift='match', verge_runs=True)
        if boards is not None:
            st['under'] = boards
        lib2.ROOF_STYLES[name] = st
    return name


def closed_roof(m: Model, x: int, y: int, z: int, length: int, depth: int, style: str = 'slate', seed: int = 1,
                boards=lib2.DARK_BROWN, gable_colour=lib2.WHITE, timber=lib2.DARK_BROWN, measure: bool = True) -> dict:
    """A pitched roof closed at its ridge and both gables (above), ridge along x. x, y, z: the outer corner of the
    walls' tops (y plates up); length along the ridge (x), depth eave wall to eave wall (8-14). Returns
    hinged_roof's info with 'closure' (parts laid: the stripe, the gables' tops) and, measured, 'gaps'
    (ridgegap.measure: gable_lo, gable_hi, ridge, apex_step, closed)."""
    rng = random.Random(seed * 7 + 3)
    info = lib2.hinged_roof(m, x, y, z, length, depth, style=_matched(style, boards), seed=seed, closed=True,
                            boards=boards,
                            gable=None, gable_colour=gable_colour, timber=timber, mitre=True)
    sv = info.get('solved')
    if sv is None:
        return info
    stripe = verge_stripe(m, sv, y, boards, rng)
    for gx in (x, x + length - 1):
        fill_gable(m, gx, y, z, depth, gable_colour, timber, rng, info['under'])
    apex = (z + depth / 2) * STUD
    tops = sum(fill_gable_top(m, gx, y, z, depth, gable_colour, rng, apex, info['under'])
               for gx in (x, x + length - 1))
    info['closure'] = {'stripe': stripe, 'gable_top': tops}
    if measure:
        info['gaps'] = ridgegap.measure(ridgegap.of_model(m), gables=(x * STUD, (x + length) * STUD))
    return info


def house(style: str = 'slate', depth: int = 10, length: int = 10, seed: int = 1, wall=lib2.TAN,
          boards=lib2.DARK_BROWN, measure: bool = True) -> tuple[Model, dict]:
    """A plain house to show the roof on: closed walls a stud thick, four bricks tall, on a plate, the roof on."""
    import demos
    m = Model(f'closed gable: {style}, {depth} deep')
    lib2.woven(m, {(i, k) for i in range(length + 4) for k in range(depth + 4)}, 0, lib2.DBG, random.Random(seed),
               note='plinth')
    demos._walls(m, 2, 2, 2, length, depth, 12, wall, seed=seed)
    info = closed_roof(m, 2, 14, 2, length, depth, style=style, seed=seed, boards=boards, measure=measure)
    return m, info


def main(argv: list[str]) -> int:
    out = Path(argv[0]) if argv else Path('.')
    out.mkdir(parents=True, exist_ok=True)
    pairs = argv[1:] or ['slate', '10']
    rows = []
    for style, depth in zip(pairs[::2], pairs[1::2]):
        m, info = house(style, int(depth))
        g = info.get('gaps', {})
        path = m.write_ldr(out / f'closed_{style}_{depth}.ldr')
        rows.append({'style': style, 'depth': int(depth), 'parts': m.count(), 'problems': m.problems[:5],
                     'pitch': info.get('pitches') or info.get('pitch'), 'closure': info.get('closure'),
                     'gable_lo': g.get('gable_lo'), 'gable_hi': g.get('gable_hi'), 'ridge': g.get('ridge'),
                     'apex_step': g.get('apex_step'), 'square': g.get('square'), 'closed': g.get('closed')})
        print(f"{path.name}: {m.count()} parts, pitch {rows[-1]['pitch']}, gables {g.get('gable_lo')} / "
              f"{g.get('gable_hi')} LDU, ridge {g.get('ridge')} LDU, apex step {g.get('apex_step')}, "
              f"{'CLOSED' if g.get('closed') else 'OPEN'}, {len(m.problems)} problems")
    (out / 'gaps.json').write_text(json.dumps(rows, indent=1))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
