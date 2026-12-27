"""relief: walls with real depth, as the official modulars build them.

showcase12's gingerbread house lost the blind gate with "plain walls" in every trial, and showcase11's town house was
"compact and plain": both laid flat walls of one plane, their trim flush (quoins and bands a change of colour only,
read by the critic as "a pilaster painted on"). How official sets give a wall depth, read from their files
(bench/results/techridge-2026-12-27/FINDINGS.txt): three or more depths a bay, the main step a stud (20 LDU), tiles
and rails 8-9, moulded texture 2: 10264 Corner Garage's piers stand 20 proud of the window wall, its spandrel
scallops 12; 10251 Brick Bank's quoins are tiles on side-stud bricks 8 proud of the piers; 21325's quoins tiles on
corner bricks 8 proud, long and short swapping each course; 10297 Boutique Hotel's window hoods 40 proud, sills 36;
door-rail plates as mouldings 9 proud. Every treatment here stands at least half a plate (4 LDU) off the face:

    plinth      the bottom course two studs deep in embossed stone (98283, 15533), its front row's top a water
                table of cheese slopes facing out: 20 proud
    piers       pilasters a stud wide every `piers` studs, 20 proud, bonded into the wall every other course by a
                1 x 2 turned across it (10264's piers, tied in); the wall between them reads as recessed panels
    string      a string course at a floor line: bricks with side studs in the wall's course carrying tiles turned
                out, 8 proud (lib2's beam, 21325's sill; 10251's door-rail moulding is 9)
    quoins      at each end, long and short in turn course by course: a 1 x 2 tile on a side-stud 1 x 2, then a 1 x 1
                on a 1 x 1, 8 proud (21325 steps 60-62)
    surrounds   each opening framed a stud proud: jambs of 1 x 2s turned across the wall each course, a sill block
                two deep under it with cheese slopes shedding water, a lintel block two deep over it with a drip of
                tiles (10297's hoods and sills, 20 here)
    cornice     two-deep plates over the whole top tying the piers in, a tile over the front row

Frame (lib2's): the wall runs along x (cells x .. x + length - 1), one stud thick in row z, its face toward +z, from
y (plates) up `courses` bricks; what stands proud stands in row z + 1. Openings are gallery.Opening('front', a, b,
y0, y1, kind) on brick courses (y0, y1 multiples of 3 from y), filled by gallery.fill_openings (1 x 2 x 2 windows
with glass, 1 x 4 x 3 casements with latticed panes, 1 x 4 x 6 doors).

    python3 tools/designlib/relief.py OUTDIR        one demo wall a treatment, and all of them together
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import lib2  # noqa: E402
from lib2 import Model, STUD, PLATE, made_in, TAN, WHITE, DBG, LBG, MEDIUM_NOUGAT, DARK_TAN  # noqa: E402
import gallery  # noqa: E402
from gallery import Opening  # noqa: E402

SIDE_STUD = {4: '30414', 2: '11211', 1: '87087'}     # bricks with studs on one side
MASONRY = {1: '3005', 2: '98283', 4: '15533'}         # embossed stone
BRICK1 = lib2.BRICK1
BRICK2 = lib2.BRICK2
PLATE2 = lib2.PLATE2
TILE1 = lib2.TILE1
PROUD = {'plinth': 20, 'piers': 20, 'surrounds': 20, 'cornice': 20, 'string': 8, 'quoins': 8}
TREATMENTS = ('plinth', 'piers', 'string', 'quoins', 'surrounds', 'cornice')


def _c(part: str, colour, *fallbacks) -> int:
    for c in (colour,) + fallbacks:
        if made_in(part, c):
            return c
    return lib2.catalogue()[part].get('colors_recent', [colour])[0] if lib2.catalogue().get(part) else colour


def _table(table: dict, colour) -> dict:
    return {k: p for k, p in table.items() if made_in(p, colour)} or table


def _runs(cells: list, inside: set) -> list:
    """Consecutive cells split where they go in or out of a set: [(cells, in it)]."""
    out = []
    for c in cells:
        if out and (c in inside) == out[-1][1] and c == out[-1][0][-1] + 1:
            out[-1][0].append(c)
        else:
            out.append(([c], c in inside))
    return out


def pier_cells(x: int, length: int, every: int, openings: list, quoins: bool, surrounds: bool) -> list:
    """Where the piers stand: every `every` studs from the wall's ends, clear of the quoins and of each opening (and
    its surround)."""
    if not every:
        return []
    out = []
    lo, hi = (x + 2, x + length - 3) if quoins else (x, x + length - 1)
    for p in range(x + every // 2, x + length, every):
        if not lo <= p <= hi:
            continue
        pad = 1 if surrounds else 0
        if any(o.a - pad - 1 <= p <= o.b + pad + 1 for o in openings):
            continue
        out.append(p)
    return out


def wall(m: Model, x: int, y: int, z: int, length: int, courses: int, colour=TAN, trim=WHITE, openings=(),
         treatments=TREATMENTS, piers: int = 4, string=(), plinth_colour=None, masonry: bool = False,
         frame=WHITE, eave: int = 0, plinth_ext: tuple = (0, 0), seed: int = 1) -> dict:
    """A wall with relief (above). treatments: which of TREATMENTS to lay; piers: their spacing in studs (or the
    cells); string: the courses (counted from the foot) a string course runs at; eave: top courses with nothing
    standing proud (under a roof's overhang: a hinged half's eave comes down past the wall's face there). Returns
    {'top': plates of the wall's top (the cornice's when laid), 'piers': cells, 'proud': {treatment: LDU}}."""
    top_c = courses - eave                      # the courses relief may stand in
    rng = random.Random(seed)
    ops = [o for o in openings]
    for o in ops:
        assert (o.y0 - y) % 3 == 0 and (o.y1 - y) % 3 == 0, 'openings stand on brick courses'
    T = set(treatments)
    pc = plinth_colour if plinth_colour is not None else DBG
    taken = {}                                  # (cell, course) of the wall's own row a treatment lays itself
    front = set()                               # (cell, plate) of the row in front that something stands in

    def take(cell, c):
        taken[(cell, c)] = True

    def stand(cell, y0, plates):
        front.update((cell, y0 + q) for q in range(plates))

    def course_of(yy):
        return (yy - y) // 3

    # openings: their cells in the wall's row
    for o in ops:
        for c in range(course_of(o.y0), course_of(o.y1)):
            for cell in range(o.a, o.b + 1):
                take(cell, c)
    base = 1 if 'plinth' in T else 0
    if 'piers' not in T:
        pier_at = []
    elif isinstance(piers, (list, tuple)):
        pier_at = list(piers)
    else:
        pier_at = pier_cells(x, length, piers, ops, 'quoins' in T, 'surrounds' in T)
    # piers: a 1 x 1 in front, and every other course a 1 x 2 across the wall tying it in
    for p in pier_at:
        for c in range(base, top_c):
            yy = y + 3 * c
            if (c - base) % 2 == 0:
                m.add('3004', _c('3004', trim), p, yy, z, 1, note='pier tie')
                take(p, c)
            else:
                m.add('3005', _c('3005', trim), p, yy, z + 1, note='pier')
            stand(p, yy, 3)
    # surrounds: jambs of 1 x 2s across the wall beside each opening, a sill block under it, a lintel block over it
    if 'surrounds' in T:
        for o in ops:
            c0, c1 = course_of(o.y0), course_of(o.y1)
            for c in range(c0, c1):
                for cell in (o.a - 1, o.b + 1):
                    # a jamb of tiles on side studs, 8 proud, the sill and lintel blocks a stud: a jamb of 1 x 2s
                    # across the wall 20 proud made every opening a heavy white box with a hole in it
                    yy = y + 3 * c
                    m.add(SIDE_STUD[1], _c(SIDE_STUD[1], colour, TAN, WHITE), cell, yy, z, note='jamb brick')
                    m.add_face(TILE1[1], _c(TILE1[1], trim), '+z', (cell * STUD, yy * PLATE + 4, (z + 1) * STUD), 0,
                               note='jamb')
                    take(cell, c)
                    stand(cell, yy, 3)
            w = o.b - o.a + 3
            for c, note in ((c0 - 1, 'sill'), (c1, 'lintel')):
                if c < base or c >= top_c:
                    continue
                lib2.run(m, _table(BRICK2, trim), trim, o.a - 1, y + 3 * c, z, w, 'x', rng, note=note)
                for cell in range(o.a - 1, o.b + 2):
                    take(cell, c)
                    stand(cell, y + 3 * c, 3)
            if c0 - 1 >= base:
                # the sill sheds water: cheese slopes facing out on its front row, under the opening
                for cell in range(o.a, o.b + 1):
                    m.add('54200', _c('54200', trim), cell, o.y0, z + 1, 0, note='sill slope')
                    stand(cell, o.y0, 1)
            # the drip: tiles over the lintel's front row (its studs bare read as a toy's), in the course over it
            # (a tile a plate high, well under an eave's overhang), or on the wall's top with no cornice there
            if c1 < top_c and (c1 + 1 < courses or ('cornice' not in T and not eave)):
                lib2.run(m, _table(TILE1, trim), trim, o.a - 1, y + 3 * (c1 + 1), z + 1, w, 'x', rng,
                         note='lintel drip')
                for cell in range(o.a - 1, o.b + 2):
                    stand(cell, y + 3 * (c1 + 1), 1)
    # quoins: long and short in turn at each end, tiles on side-stud bricks
    quoin_cells = {}
    if 'quoins' in T:
        for c in range(base, top_c):
            long_ = (c - base) % 2 == 0
            for end in (x, x + length - 1):
                if any((cell, c) in taken for cell in (end, end + (1 if end == x else -1))):
                    continue
                if long_:
                    lo = end if end == x else end - 1
                    quoin_cells[(lo, c)] = 2
                    take(lo, c)
                    take(lo + 1, c)
                else:
                    quoin_cells[(end, c)] = 1
                    take(end, c)
        for (cell, c), n in quoin_cells.items():
            yy = y + 3 * c
            m.add(SIDE_STUD[n], _c(SIDE_STUD[n], colour, TAN, WHITE), cell, yy, z, note='quoin brick')
            m.add_face(TILE1[n], _c(TILE1[n], trim), '+z', (cell * STUD, yy * PLATE + 4, (z + 1) * STUD), 0,
                       note='quoin')
            for k in range(n):
                stand(cell + k, yy, 3)
    # the plinth's front row: embossed stone two studs deep, a water table of cheese slopes over it
    if 'plinth' in T:
        # (plinth_ext: cells it runs on past each end, round a corner the next wall owns)
        px0, pn = x - plinth_ext[0], length + plinth_ext[0] + plinth_ext[1]
        lib2.run(m, _table(MASONRY, pc), pc, px0, y, z + 1, pn, 'x', rng, note='plinth')
        for cell in range(px0, px0 + pn):
            if (cell, y + 3) not in front:
                m.add('54200', _c('54200', pc, trim), cell, y + 3, z + 1, 0, note='water table')
                stand(cell, y + 3, 1)
    # the wall's own courses in a running bond; a string course's bricks have side studs where the row in front is
    # free for its tiles (8 LDU proud, over the course's height)
    seams = frozenset()
    for c in range(courses):
        yy = y + 3 * c
        free = [cell for cell in range(x, x + length) if (cell, c) not in taken]
        string_here = 'string' in T and c in string
        joints = set()
        for seg in lib2._segments(free):
            if string_here:
                open_ = {cell for cell in seg if not any((cell, yy + q) in front for q in range(3))}
                for cells, is_open in _runs(seg, open_):
                    table = _table(SIDE_STUD, colour) if is_open else _table(BRICK1, colour)
                    js = lib2.run(m, table, colour, cells[0], yy, z, len(cells), 'x', rng, avoid=seams,
                                  note='string course' if is_open else 'wall')
                    joints |= set(js) | {cells[0], cells[-1] + 1}
                    if is_open:
                        at = 0
                        for k in lib2.split(len(cells), lib2.lengths(TILE1, trim), rng):
                            m.add_face(TILE1[k], trim, '+z', ((cells[0] + at) * STUD, yy * PLATE + 4, (z + 1) * STUD),
                                       0, note='string course')
                            at += k
                        for cell in cells:
                            stand(cell, yy, 3)
            else:
                table = _table(MASONRY, colour) if masonry and c < courses // 2 else _table(BRICK1, colour)
                js = lib2.run(m, table, colour, seg[0], yy, z, len(seg), 'x', rng, avoid=seams, note='wall')
                joints |= set(js)
        seams = frozenset(joints)
    top = y + 3 * courses
    if 'cornice' in T and not eave:             # (under an eave the roof's overhang is the wall's top)
        lib2.run(m, _table(PLATE2, trim), trim, x, top, z, length, 'x', rng, note='cornice')
        lib2.run(m, _table(TILE1, trim), trim, x, top + 1, z + 1, length, 'x', rng, note='cornice tile')
        top += 1
    gallery.fill_openings(m, ops, x, z, length, 1, rng, frame=frame)
    proud = {t: PROUD[t] for t in TREATMENTS if t in T and (t != 'piers' or pier_at) and
             (t != 'string' or string) and (t != 'surrounds' or ops) and (t != 'cornice' or not eave)}
    return {'top': top, 'piers': pier_at, 'proud': proud}


# -- demos -----------------------------------------------------------------------------------------------------------

def _base(m: Model, w: int, d: int, seed: int):
    lib2.woven(m, {(i, k) for i in range(w) for k in range(d)}, 0, DBG, random.Random(seed), note='base')


def facade(x: int, y: int, bays: str) -> tuple:
    """A front's rhythm as the modulars lay one: bays written left to right, 'q' quoins (two cells), 'p' a pier,
    '.' a cell of plain wall, 'w' a window bay (jamb, a 1 x 2 x 2 window, jamb), 'c' a casement bay (jamb, 1 x 4 x 3,
    jamb), 'd' a door bay (jamb, a 1 x 4 x 6 door, jamb). Returns (length, openings, piers)."""
    at, ops, piers = x, [], []
    for ch in bays:
        if ch == 'q':
            at += 2
        elif ch == 'p':
            piers.append(at)
            at += 1
        elif ch == '.':
            at += 1
        elif ch == 'w':
            ops.append(Opening('front', at + 1, at + 2, y + 9, y + 15, 'window'))
            at += 4
        elif ch == 'c':
            ops.append(Opening('front', at + 1, at + 4, y + 9, y + 18, 'casement'))
            at += 6
        elif ch == 'd':
            ops.append(Opening('front', at + 1, at + 4, y + 3, y + 21, 'door4'))
            at += 6
    return at - x, ops, piers


def demo(treatments=TREATMENTS, name='relief', bays='q.w.p.d.p.w.q', courses=8, colour=TAN, trim=WHITE,
         seed=1) -> Model:
    """One wall eight bricks tall on a plate, laid out by `bays` (facade()), with the treatments asked."""
    m = Model(f'wall with relief: {name}')
    y = 2
    length, ops, piers = facade(1, y, bays)
    _base(m, length + 2, 4, seed)
    wall(m, 1, y, 1, length, courses, colour=colour, trim=trim, openings=ops, treatments=treatments, piers=piers,
         string=(6,), seed=seed)
    return m


def vignette(seed: int = 3, style: str = 'slate', L: int = 8, D: int = 8, colour=TAN, trim=WHITE) -> tuple:
    """One small gabled house showing both techniques: walls with relief (an embossed plinth two deep all round,
    quoins on the gable faces, a door and windows framed a stud proud, sills and lintels two deep) under a roof
    closed at its ridge and both gables (gable.closed_roof). The gables face -x (the door, toward the Hero) and +x
    (a window); the long walls a window each. Returns (model, info) with the roof's measured gaps."""
    import gable
    m = Model(f'closed gable and walls with relief: {style}')
    rng = random.Random(seed)
    x0, z0, y = 2, 2, 2
    lib2.woven(m, {(i, k) for i in range(x0 + L + 2) for k in range(z0 + D + 2)}, 0, DARK_TAN, rng, note='base')
    courses = 6                         # the plinth, a sill course, two of window (three of door), a lintel, the eave
    kw = dict(colour=colour, trim=trim, eave=1, seed=seed)
    # the gables own the corners: built facing +z along their own x, turned to face out
    for rot, gx, kind in ((3, x0 - 1, 'door'), (1, x0 + L - 1, 'window')):
        g = Model('gable wall')
        o = (Opening('front', 3, 4, y + 3, y + 12, 'door', sill=False) if kind == 'door' else
             Opening('front', 3, 4, y + 6, y + 12, 'window'))
        wall(g, 0, y, 0, D, courses, openings=[o], treatments=('plinth', 'quoins', 'surrounds'), **kw)
        m.problems.extend(g.problems)
        lib2.place_model(m, g, gx, y, z0, rot)
    # the long walls between them, their plinth run on round the corners
    for rot, zz in ((0, z0 + D - 1), (2, z0 - 1)):
        e = Model('eave wall')
        ops = [Opening('front', 2, 3, y + 6, y + 12, 'window')]
        wall(e, 0, y, 0, L - 2, courses, openings=ops, treatments=('plinth', 'surrounds'), plinth_ext=(2, 2), **kw)
        m.problems.extend(e.problems)
        lib2.place_model(m, e, x0 - 1, y, zz, rot)
    # a pane sits in its frame as its set lays it (place_model's box check reads that as an overlap)
    m.problems = [p for p in m.problems if not (p.startswith('overlap') and 'glass' in p)]
    info = gable.closed_roof(m, x0, y + 3 * courses, z0, L, D, style=style, seed=seed)
    return m, info


DEMOS = {
    'all': TREATMENTS,
    'piers': ('plinth', 'piers', 'cornice'),
    'string': ('plinth', 'string', 'cornice'),
    'quoins': ('plinth', 'quoins'),
    'surrounds': ('plinth', 'surrounds'),
}


def main(argv: list[str]) -> int:
    out = Path(argv[0]) if argv else Path('.')
    out.mkdir(parents=True, exist_ok=True)
    for name, tr in DEMOS.items():
        m = demo(tr, name, bays='.p..w..p..w..p.' if name == 'piers' else 'q.w.p.d.p.w.q')
        p = m.write_ldr(out / f'relief_{name}.ldr')
        print(f'{p.name}: {m.count()} parts, {len(m.problems)} problems, {len(m.floating())} with nothing under')
        for pr in m.problems[:5]:
            print('   ', pr)
    m, info = vignette()
    g = info.get('gaps', {})
    p = m.write_ldr(out / 'vignette_closed_gable_relief.ldr')
    print(f"{p.name}: {m.count()} parts, {len(m.problems)} problems, {len(m.floating())} with nothing under; roof "
          f"gaps {g.get('gable_lo')} / {g.get('gable_hi')} LDU, ridge {g.get('ridge')}, apex step {g.get('apex_step')},"
          f" {'CLOSED' if g.get('closed') else 'OPEN'}")
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
