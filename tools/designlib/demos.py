"""Each technique of lib2 shown alone on a small plinth, as the file its proof picture is drawn from.

    python3 tools/designlib/demos.py OUTDIR [NAME ...]

writes OUTDIR/<name>.ldr for each demo (all of them when no NAME is given) and prints each one's part count and
any problem lib2's own checks found.
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lib2  # noqa: E402
from lib2 import Model  # noqa: E402


def _walls(m: Model, x, y, z, w, d, h, colour, seed=0, note='wall'):
    """Plain closed walls one stud thick, h plates of bricks in a running bond (for a demo's roof to sit on)."""
    rng = random.Random(seed)
    for course in range(h // 3):
        yy = y + 3 * course
        par = course % 2
        # front and back rows along x, the sides between them along z (corners alternate by course)
        if par == 0:
            lib2.run(m, lib2.BRICK1, colour, x, yy, z, w, 'x', rng, note=note)
            lib2.run(m, lib2.BRICK1, colour, x, yy, z + d - 1, w, 'x', rng, note=note)
            lib2.run(m, lib2.BRICK1, colour, x, yy, z + 1, d - 2, 'z', rng, note=note)
            lib2.run(m, lib2.BRICK1, colour, x + w - 1, yy, z + 1, d - 2, 'z', rng, note=note)
        else:
            lib2.run(m, lib2.BRICK1, colour, x, yy, z, d, 'z', rng, note=note)
            lib2.run(m, lib2.BRICK1, colour, x + w - 1, yy, z, d, 'z', rng, note=note)
            lib2.run(m, lib2.BRICK1, colour, x + 1, yy, z, w - 2, 'x', rng, note=note)
            lib2.run(m, lib2.BRICK1, colour, x + 1, yy, z + d - 1, w - 2, 'x', rng, note=note)


MEADOW = lib2.mix((lib2.DARK_GREEN, 4), (lib2.GREEN, 3), (lib2.OLIVE_GREEN, 1))


def _cottage_demo(name, roof, seed, pitched=False) -> Model:
    """A roof shown on a cottage of the library's own half-timbered walls (the roof is the technique; the
    walls show it where it belongs)."""
    m = Model(name)
    footprint = {(2 + i, 3 + k) for i in range(11) for k in range(8)}
    ground = lib2.landscaped_base(m, 0, 0, 0, 16, 16, seed=seed + 10, path=[(6.5, 17.0), (6.0, 12.0)],
                                  terrace=False, reserve=footprint, pond_at=0.8)
    lib2.cottage(m, 2, ground['top'], 3, 11, 8, roof, seed=seed, pitched=pitched)
    return m


def demo_thatch() -> Model:
    # pitched on hinges, as 21343's straw roof: the critic read the stepped courses as a staircase
    return _cottage_demo('Thatched roof', 'thatch', 2, pitched=True)


def demo_slate() -> Model:
    return _cottage_demo('Slate roof', 'slate', 3, pitched=True)


def demo_pantile() -> Model:
    return _cottage_demo('Pantile roof', 'pantile', 4)


def _tree_demo(name, species, seed) -> Model:
    m = Model(name)
    lib2.plinth(m, 0, 0, 16, 16)
    rng = random.Random(seed + 1)
    lib2.deciduous_tree(m, 7, 1, 7, species, seed=seed)
    taken = set()
    for p in m.parts:
        if p['lo'][1] <= 9 and p['hi'][1] > 8:
            for i in range(int(p['lo'][0] // 20), int((p['hi'][0] - 0.01) // 20) + 1):
                for k in range(int(p['lo'][2] // 20), int((p['hi'][2] - 0.01) // 20) + 1):
                    taken.add((i, k))
    lib2._turf(m, {(i, k) for i in range(16) for k in range(16)} - taken, 1, MEADOW, rng)
    return m


def demo_oak() -> Model:
    return _tree_demo('Broadleaf tree', 'oak', 4)


def demo_blossom() -> Model:
    return _tree_demo('Blossom tree', 'blossom', 9)


def demo_fir() -> Model:
    m = Model('Fir tree')
    lib2.plinth(m, 0, 0, 8, 8)
    rng = random.Random(7)
    lib2.conifer(m, 0, 1, 0, seed=3)
    lib2._turf(m, {(i, k) for i in range(8) for k in range(8)} - _ground_taken(m), 1,
               lib2.mix((lib2.DARK_GREEN, 3), (lib2.OLIVE_GREEN, 1), (lib2.DARK_TAN, 1)), rng)
    return m


def _ground_taken(m: Model, level: int = 1) -> set:
    """Cells something already stands in at the ground's top (level plates up): the turf goes round them."""
    taken = set()
    y = level * lib2.PLATE
    for p in m.parts:
        if p['lo'][1] <= y + 1 and p['hi'][1] > y:
            for i in range(int(p['lo'][0] // 20), int((p['hi'][0] - 0.01) // 20) + 1):
                for k in range(int(p['lo'][2] // 20), int((p['hi'][2] - 0.01) // 20) + 1):
                    taken.add((i, k))
    return taken


def demo_rock() -> Model:
    m = Model('Rock outcrop')
    lib2.plinth(m, 0, 0, 16, 16)
    out = lib2.rockwork(m, 1, 1, 1, 14, 14, layers=6, seed=11)
    rng = random.Random(3)
    lib2._turf(m, {(i, k) for i in range(16) for k in range(16)} - set(out['H']), 1,
               lib2.mix((lib2.DARK_TAN, 2), (lib2.DARK_GREEN, 2), (lib2.OLIVE_GREEN, 1)), rng)
    return m


def demo_stream() -> Model:
    m = Model('Stream')
    lib2.plinth(m, 0, 0, 16, 16)
    # it runs from the back toward the viewer, so the camera looks down its sunk bed between the banks
    lib2.stream(m, 0, 1, 0, 16, 16, [(4.5, -1), (6.5, 5), (9.5, 9.5), (8.5, 17)], width=2.4, seed=4)
    return m


def demo_waterfall() -> Model:
    m = Model('Waterfall')
    lib2.plinth(m, 0, 0, 16, 16)
    lib2.waterfall(m, 0, 1, 0, 16, 16, height=6, seed=2)
    return m


def demo_timber() -> Model:
    m = Model('Half-timbered wall')
    lib2.plinth(m, 0, 0, 16, 6)
    lib2.timber_wall(m, 0, 1, 2, 16, units=3, bays=3, seed=3)
    return m


def demo_base() -> Model:
    m = Model('Landscaped base')
    lib2.landscaped_base(m, 0, 0, 0, 16, 14, seed=5, path=[(11.5, 15.0), (9.5, 10.0), (11.5, 7.0), (10.0, 4.5)])
    return m


def demo_props() -> Model:
    m = Model('Yard props')
    lib2.plinth(m, 0, 0, 16, 8)
    lib2.props_yard(m, 0, 1, 0, seed=2, w=16)
    return m


def demo_vignette() -> Model:
    """Seven of the techniques composed on one base, as a set's scene would be: the landscaped base with its
    pond and bending path, a thatched cottage of half-timbered walls, an oak, a fir, a rock outcrop with moss,
    and barrels, crates and sacks at the cottage's side."""
    m = Model('Thatched cottage vignette')
    W, D = 30, 20
    TOP = 5                                          # the base's ground top, in plates (two plates and a brick)
    cottage = (2, 3, 8, 7)                           # x, z, w, d
    rock = (24, 1, 5, 6)
    fir = (21, 11)                                   # its 8 x 8 footprint's corner
    oak = (18, 5)                                    # the trunk's corner cell

    def place(mm, top):
        """Everything that stands on the ground: built once in a scratch model to find the cells it takes,
        then on the base."""
        lib2.cottage(mm, cottage[0], top, cottage[1], cottage[2], cottage[3], 'thatch', seed=5, pitched=True)
        lib2.rockwork(mm, rock[0], top, rock[1], rock[2], rock[3], layers=3, seed=13)
        lib2.conifer(mm, fir[0], top, fir[1], seed=6)
        lib2.deciduous_tree(mm, oak[0], top, oak[1], 'oak', seed=4)
        rng = random.Random(8)
        lib2.barrel(mm, 12, top, 11, tall=True)
        lib2.barrel(mm, 14, top, 11, colour=lib2.REDDISH_BROWN)
        lib2.crate(mm, 12, top, 13)
        lib2.sacks(mm, 14, top, 14, rng)
    scratch = Model('footprint')
    place(scratch, TOP)
    reserve = _ground_taken(scratch, TOP)
    ground = lib2.landscaped_base(m, 0, 0, 0, W, D, seed=21, path=[(8.0, 23.0), (9.5, 16.0), (8.0, 10.5)],
                                  terrace=False, reserve=reserve, pond_at=0.5)
    assert ground['top'] == TOP
    place(m, TOP)
    return m


DEMOS = {name[5:]: fn for name, fn in globals().items() if name.startswith('demo_')}


def scene(name: str = 'Technique library: all the demos') -> Model:
    """Every demo side by side on a grid of 16-stud squares (about 2,100 parts): a big file to time the app's
    open, save and Tested on, as an Ideas-sized model would be."""
    out = Model(name)
    for n, key in enumerate(sorted(DEMOS)):
        m = DEMOS[key]()
        dx, dz = (n % 4) * 17 * lib2.STUD, (n // 4) * 17 * lib2.STUD
        for p in m.parts:
            o = p['origin']
            out.add_at(p['part'], p['colour'], (o[0] + dx, o[1], o[2] + dz), p['M'], note=f"{key}: {p['note']}",
                       check=False)
    return out


def main(argv: list[str]) -> int:
    out = Path(argv[0])
    out.mkdir(parents=True, exist_ok=True)
    names = argv[1:] or list(DEMOS)
    if names == ['--scene']:
        m = scene()
        path = m.write_ldr(out / 'techlib_scene.ldr', m.name)
        print(f'scene: {m.count()} parts -> {path}')
        return 0
    bad = 0
    for name in names:
        m = DEMOS[name]()
        path = m.write_ldr(out / f'techlib_{name}.ldr', m.name)
        fl = m.floating()
        print(f'{name}: {m.count()} parts, {len(m.problems)} problems, {len(fl)} with nothing under -> {path}')
        for p in m.problems[:12]:
            print('   ', p)
        for i in fl[:8]:
            p = m.parts[i]
            print('    floating?', p['part'], p['note'], p['lo'])
        bad += bool(m.problems)
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
