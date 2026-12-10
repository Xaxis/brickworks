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


def demo_thatch() -> Model:
    m = Model('Thatched roof')
    lib2.plinth(m, 0, 0, 16, 8)
    _walls(m, 3, 1, 1, 10, 6, 9, lib2.mix((lib2.WHITE, 6), (lib2.TAN, 1)), seed=1)
    lib2.stepped_roof(m, 3, 13, 1, 10, 6, 'thatch', seed=2)
    return m


def demo_slate() -> Model:
    m = Model('Slate roof')
    lib2.plinth(m, 0, 0, 16, 8)
    _walls(m, 3, 1, 1, 10, 6, 9, lib2.mix((lib2.LBG, 3), (lib2.DBG, 1)), seed=1)
    lib2.stepped_roof(m, 3, 10, 1, 10, 6, 'slate', seed=3, gable_colour=lib2.LBG)
    return m


def demo_pantile() -> Model:
    m = Model('Pantile roof')
    lib2.plinth(m, 0, 0, 16, 8)
    _walls(m, 3, 1, 1, 10, 6, 9, lib2.mix((lib2.TAN, 3), (lib2.WHITE, 1)), seed=1)
    lib2.stepped_roof(m, 3, 10, 1, 10, 6, 'pantile', seed=4, gable_colour=lib2.TAN)
    return m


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
    lib2.conifer(m, 0, 1, 0, tiers=5, seed=3)
    lib2._turf(m, {(i, k) for i in range(8) for k in range(8)} - {(3, 3), (4, 3), (3, 4), (4, 4)}, 1,
               lib2.mix((lib2.DARK_GREEN, 3), (lib2.OLIVE_GREEN, 1), (lib2.DARK_TAN, 1)), rng)
    return m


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
    lib2.stream(m, 0, 1, 0, 16, 16, [(-1, 5.5), (5, 7.5), (10, 6.5), (17, 10.5)], width=2.2, seed=4)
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
    lib2.landscaped_base(m, 0, 0, 0, 16, 12, seed=5)
    return m


def demo_props() -> Model:
    m = Model('Yard props')
    lib2.plinth(m, 0, 0, 16, 8)
    lib2.props_yard(m, 2, 1, 0, seed=2)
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
