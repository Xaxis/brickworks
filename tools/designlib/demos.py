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


def _cottage_demo(name, roof, seed, pitched=False, d=8, **roof_kw) -> Model:
    """A roof shown on a cottage of the library's own half-timbered walls (the roof is the technique; the
    walls show it where it belongs)."""
    m = Model(name)
    footprint = {(2 + i, 3 + k) for i in range(11) for k in range(d)}
    ground = lib2.landscaped_base(m, 0, 0, 0, 16, 16, seed=seed + 10, path=[(6.5, 17.0), (6.0, 12.0)],
                                  terrace=False, reserve=footprint, pond_at=0.8)
    lib2.cottage(m, 2, ground['top'], 3, 11, d, roof, seed=seed, pitched=pitched, **roof_kw)
    return m


# techlib2: the gable built sideways under bargeboards, and the closed ridge, on each roof texture
def demo_gable_slate() -> Model:
    return _cottage_demo('SNOT gable, closed ridge: slate', 'slate', 3, pitched=True, d=9, closed=True,
                         boards=lib2.REDDISH_BROWN, gable='snot', ridge_colour=lib2.REDDISH_BROWN)


def demo_gable_thatch() -> Model:
    return _cottage_demo('SNOT gable, closed ridge: thatch', 'thatch', 2, pitched=True, d=9, closed=True,
                         boards=lib2.REDDISH_BROWN, gable='snot')


def demo_gable_pantile() -> Model:
    return _cottage_demo('SNOT gable, closed ridge: pantile', 'pantile', 4, pitched=True, d=9, closed=True,
                         boards=lib2.REDDISH_BROWN, gable='snot')


def _branching_demo(name, size, seed, w) -> Model:
    m = Model(name)
    lib2.plinth(m, 0, 0, w, w)
    rng = random.Random(seed + 1)
    c = w // 2 - 1
    lib2.branching_tree(m, c, 1, c, size, fruit='apple', seed=seed)
    lib2._turf(m, {(i, k) for i in range(w) for k in range(w)} - _ground_taken(m), 1, rng)
    return m


def demo_tree_orchard() -> Model:
    return _branching_demo('Branching apple tree (orchard)', 'orchard', 5, 14)


def demo_tree_big() -> Model:
    return _branching_demo('Branching tree (big)', 'big', 6, 20)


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
    lib2._turf(m, {(i, k) for i in range(16) for k in range(16)} - taken, 1, rng)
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
    lib2._turf(m, {(i, k) for i in range(8) for k in range(8)} - _ground_taken(m), 1, rng,
               main=lib2.DARK_GREEN, second=lib2.GREEN)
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
    lib2._turf(m, {(i, k) for i in range(16) for k in range(16)} - set(out['H']), 1, rng,
               main=lib2.DARK_GREEN, second=lib2.GREEN)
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
    # a wide, low fall: six studs wide, about three and a half tall
    lib2.waterfall(m, 0, 1, 0, 16, 16, height=4, seed=2, fall_w=6)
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
    """The techniques composed as a set's scene (the lead's look at w8: a focal point, a height change behind, a
    path leading in from a corner, empty ground round it): a thatched cottage on hinged roof halves, its door
    the focal point, the miller at it and a visitor coming up the path, grain sacks and a barrel by the door; a
    rock outcrop rising behind on the left; an oak behind on the right, a fir in front of it; the path bending
    in from the front right corner to the door; a pond at the front left; open grass between."""
    m = Model('Thatched cottage vignette')
    W, D = 36, 24
    TOP = 5                                          # the base's ground top, in plates (two plates and a brick)
    cottage = (8, 6, 11, 8)                          # x, z, w, d: its front wall the row z + d - 1 = 13
    door_x = cottage[0] + 1                          # the door's four cells (bay 0)
    front = cottage[1] + cottage[3]                  # the first row in front of the wall
    rock = (2, 2, 5, 11)                             # left of the cottage and behind it, rising to the back
    oak = (27, 5)                                    # the trunk's corner cell
    fir = (26, 15)                                   # its 8 x 8 footprint's corner

    def place(mm, top):
        """Everything that stands on the ground: built once in a scratch model to find the cells it takes,
        then on the base."""
        lib2.cottage(mm, cottage[0], top, cottage[1], cottage[2], cottage[3], 'thatch', seed=5, pitched=True,
                     door=True)
        # a clear height change: six layers at the back stepping down unevenly to one at the front
        hr = random.Random(13)
        heights = {(i, k): max(1, min(6, round(6.4 - 0.5 * k - (1 if i in (0, rock[2] - 1) else 0)
                                              + hr.uniform(-0.6, 0.6))))
                   for i in range(rock[2]) for k in range(rock[3])}
        lib2.rockwork(mm, rock[0], top, rock[1], rock[2], rock[3], layers=6, seed=13, heights=heights)
        lib2.deciduous_tree(mm, oak[0], top, oak[1], 'oak', seed=4)
        lib2.conifer(mm, fir[0], top, fir[1], seed=6)
        rng = random.Random(8)
        # the miller at the door, facing out down the path; a visitor on the path, facing the door
        lib2.minifig(mm, door_x + 1, top, front + 1, 0, torso=lib2.WHITE, legs=lib2.DARK_TAN,
                     hair=lib2.REDDISH_BROWN, note='miller')
        lib2.minifig(mm, door_x + 6, top, front + 5, 2, torso=lib2.DARK_GREEN, legs=lib2.DARK_BROWN,
                     hair=lib2.BLACK, note='visitor')
        # his grain sacks and a barrel by the door, under the window
        mm.add('2489', lib2.REDDISH_BROWN, door_x + 5, top, front + 1, note='barrel')
        lib2.sacks(mm, door_x + 7, top, front + 1, rng)
    scratch = Model('footprint')
    place(scratch, TOP)
    reserve = _ground_taken(scratch, TOP)
    # the path from the front right corner, bending, to the door
    path = [(33.0, 25.0), (25.0, 21.5), (16.0, 20.0), (door_x + 2.0, front + 1.5)]
    ground = lib2.landscaped_base(m, 0, 0, 0, W, D, seed=21, path=path, terrace=False, reserve=reserve,
                                  pond_at=0.2, planting=0.35)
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
