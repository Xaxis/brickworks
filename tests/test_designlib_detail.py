"""The detail helpers (tools/designlib/detail.py) and the vocabulary measure (tools/designlib/vocab.py).

The physical proof is src/dev/roof_audit.gd --gate on the demos' files (bench/results/partvocab-2026-12-13/demos):
every demo AUDIT PASS. These hold the generator to what that check passed: real parts in colours they are made in,
nothing through another by lib2's boxes, nothing with nothing under it, the same for a seed, and each helper
placing the part families it is for (the reason it exists: real sets use them and lib2 never did).
"""

from __future__ import annotations

import random
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "designlib"))

import detail  # noqa: E402
import lib2  # noqa: E402
import vocab  # noqa: E402

NAMES = sorted(detail.DEMOS)


@pytest.mark.parametrize("name", NAMES)
def test_each_detail_demo_is_clean(name: str) -> None:
    m = detail.DEMOS[name]()
    assert m.count() > 3, f"{name}: only {m.count()} parts"
    assert m.problems == [], f"{name}: {m.problems[:5]}"
    assert m.floating() == [], f"{name}: parts with nothing under them: {m.floating()[:5]}"
    for p in m.parts:
        assert p["part"] in lib2.catalogue(), p["part"]
        assert lib2.made_in(p["part"], p["colour"]), (name, p["part"], p["colour"], p["note"])


@pytest.mark.parametrize("name", NAMES)
def test_each_detail_demo_is_the_same_twice(name: str) -> None:
    assert detail.DEMOS[name]().ldr_lines() == detail.DEMOS[name]().ldr_lines()


# What each helper is for: the families (vocab.py's) it must place.
FAMILIES = {
    "masonry": {"masonry_texture", "snot_brick", "round"},
    "band": {"snot_bracket", "tile_grille", "round"},
    "window": {"window_door", "arch", "handle_rail", "snot_brick"},
    "screen": {"panel", "handle_rail", "tile_grille", "snot_brick", "snot_bracket", "printed"},
    "railing": {"clip", "bar", "round"},
    "deck": {"jumper", "plate_modified", "printed"},
    "lantern": {"round", "jumper", "turntable"},
    "foliage": {"plant"},
    "stones": {"round", "tile_modified", "tooth_modified", "wedge", "plate_modified", "printed"},
    "rim": {"curved_slope", "cheese", "printed", "animal", "plant"},
    "gate": {"arch", "curved_slope"},
    "shelf": {"container", "accessory", "panel", "jumper"},
    "spout": {"technic", "round"},
    "shrine": {"slope", "panel"},
    "wash": {"container", "accessory"},
}


@pytest.mark.parametrize("name", NAMES)
def test_each_helper_places_its_families(name: str) -> None:
    m = detail.DEMOS[name]()
    have = {vocab.family(p["part"]) for p in m.parts}
    want = FAMILIES.get(name, set())
    assert want <= have, f"{name}: missing {sorted(want - have)} (has {sorted(have)})"


def test_a_tile_on_a_bracket_stands_where_10242_puts_it() -> None:
    """put() seats a part in another's LDraw frame: a 1 x 2 tile on 99780's upright sits 22 LDU out from the
    bracket's origin, studs-out toward +z (LDraw -z), as the OMR files have it."""
    m = lib2.Model("one")
    b = m.add("99780", lib2.WHITE, 0, 0, 0)
    t = detail.put(m, b, "2412b", lib2.WHITE, detail.ON_BRACKET, detail.SIDE)
    (bp, bL), (tp, tL) = detail.ld(m, b), detail.ld(m, t)
    assert [round(tp[i] - bp[i], 3) for i in range(3)] == [0, -2, -22]
    assert tuple(tuple(round(v) for v in row) for row in tL) == ((1, 0, 0), (0, 0, -1), (0, 1, 0))


def test_turned_faces_the_way_asked() -> None:
    """A railing built facing +z and laid turned 3 quarter turns has its bars to -x of its posts."""
    m = lib2.Model("turned")
    detail.turned(m, 3, 5, 0, 0, detail.clip_railing, 1, random.Random(1))
    posts = [p for p in m.parts if p["note"] == "railing post"]
    bars = [p for p in m.parts if p["note"] == "railing bar"]
    assert posts and bars
    assert min(p["lo"][0] for p in posts) == 5 * lib2.STUD, "the posts' column is the low corner asked"
    assert max(b["hi"][0] for b in bars) <= min(p["lo"][0] for p in posts), "bars stand to -x of the posts"


def test_a_short_rim_shows_several_stones() -> None:
    m = lib2.Model("rim")
    detail.rounded_rim(m, 0, 0, 0, 6, random.Random(3), kinds=["tall", "small", "facet"])
    assert {"6091", "35464", "87620"} <= {p["part"] for p in m.parts}


def test_vocab_families_read_ldraw_and_rebrickable_names() -> None:
    cases = {
        "Bracket  1 x  2 -  1 x  2 Up": "snot_bracket",
        "Brick Special 1 x 1 with Stud on 1 Side": "snot_brick",
        "Plate Special 1 x 2 with 1 Stud with Groove (Jumper)": "jumper",
        "Plate  1 x  1 with Clip Horizontal (Thick C-Clip)": "clip",
        "Bar  4L Lightsaber Blade": "bar",
        "Slope Brick Curved  2 x  1": "curved_slope",
        "Slope Brick 31  1 x  2 x  0.667": "cheese",
        "Tile  1 x  2 Grille with Groove": "tile_grille",
        "Tile  1 x  2 with Groove": "tile",
        "Plate  2 x  2 Corner": "plate_modified",
        "Brick  1 x  2": "brick",
        "Tile  1 x  2 with Letter Pattern": "printed",
        "Wing  2 x  2 Left": "wedge",
        "Technic Pin with Friction and Slots": "technic",
        "Arch  1 x  4": "arch",
    }
    for name, fam in cases.items():
        assert vocab.family_of(name) == fam, (name, vocab.family_of(name), fam)


def test_vocab_counts_shapes_as_check_design_does(tmp_path: Path) -> None:
    """Different part numbers, figures' bodies left out; a sub-model's parts counted where it is used."""
    f = tmp_path / "m.mpd"
    f.write_text("0 FILE main.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 sub.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 sub.ldr\n"
                 "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3626b.dat\n0 FILE sub.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
                 "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3794.dat\n")
    ids = vocab.read_ldraw(f)
    m = vocab.measure(ids)
    assert m["parts"] == 4, ids              # two 3001 and two 3794 (now 3794a); the head is a figure's
    assert m["shapes"] == 2
    assert "3794a" in ids, "a moved part counts as its current number"
