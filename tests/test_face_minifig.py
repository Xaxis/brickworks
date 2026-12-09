"""The studio's face draws the same minifigure as the site (uxfixJ).

An account with no profile wore minifigOf(its address) on the site and its
address's letter in the studio. The rule on both sides: your own picture,
else your minifigure, else the minifigure made from your address, a letter
only while it loads. ui/components/bw_face.gd ports web/card.js's MINIFIG
lists, hashOf and minifigOf; this holds the port to the original so the two
never drift: the same lists in the same order, the same hash's constants,
and the same recipe for the same seeds (card.js run by node; the GDScript
read as written and its hash worked through the same steps here).
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CARD = (ROOT / "web/card.js").read_text(encoding="utf-8")
FACE = (ROOT / "ui/components/bw_face.gd").read_text(encoding="utf-8")
SEEDS = ["delivered+brickworks-tests@resend.dev", "Ada", "ada-builds", "Zoë Ünïcode", "test-builder", "x@y.z"]


def _js_list(name: str) -> list:
    found = re.search(rf"\b{name}: (\[[^\]]*\])", CARD)
    assert found, f"web/card.js MINIFIG.{name}"
    return json.loads(found.group(1).replace("'", '"'))


def _gd_list(name: str) -> list:
    found = re.search(rf"const {name}: Array\[\w+\] = (\[[^\]]*\])", FACE, re.S)
    assert found, f"bw_face.gd {name}"
    return json.loads(found.group(1).replace("\t", "").replace("\n", ""))


def test_the_lists_are_card_js_lists() -> None:
    for js, gd in (("faces", "MINIFIG_FACES"), ("hair", "MINIFIG_HAIR"), ("hairColours", "MINIFIG_HAIR_COLOURS"),
                   ("prints", "MINIFIG_PRINTS"), ("colours", "MINIFIG_COLOURS")):
        assert _js_list(js) == _gd_list(gd), f"MINIFIG.{js} and BwFace.{gd} differ"
    hats_js = {k: v for k, v in re.findall(r"(\d+): (\d+)", re.search(r"hats: \{([^}]*)\}", CARD).group(1))}
    hats_gd = {k: v for k, v in re.findall(r'"(\d+)": (\d+)', re.search(r"MINIFIG_HATS: Dictionary = \{([^}]*)\}", FACE).group(1))}
    assert hats_js == hats_gd
    # The avatar colours, in the site's order: the minifigure's ground.
    tones_js = [c.lower() for c in _js_list("backgrounds")]
    tones_gd = [c.lower() for c in re.findall(r'Color\("(#[0-9a-fA-F]{6})"\)', re.search(r"const TONES[^\n]*\n[^\n]*", FACE).group(0))]
    assert tones_js == tones_gd


def _hash(text: str, salt: int) -> int:
    """bw_face.gd minifig_hash, step for step."""
    mixed = (0x811C9DC5 ^ salt) & 0xFFFFFFFF
    for c in text.lower():
        mixed ^= ord(c)
        mixed = (mixed * 0x01000193) & 0xFFFFFFFF
    mixed ^= mixed >> 15
    mixed = (mixed * 0x2C1B3C6D) & 0xFFFFFFFF
    return (mixed ^ (mixed >> 12)) & 0xFFFFFFFF


def test_the_hash_is_card_js_hash() -> None:
    body = re.search(r"static func minifig_hash.*?return [^\n]*", FACE, re.S).group(0)
    for constant in ("0x811c9dc5", "0x01000193", ">> 15", "0x2c1b3c6d", ">> 12"):
        assert constant in body, constant
    js = re.search(r"const hashOf = .*?\n};", CARD, re.S).group(0)
    for constant in ("0x811c9dc5", "0x01000193", ">>> 15", "0x2c1b3c6d", ">>> 12"):
        assert constant in js, constant


def test_the_same_seed_makes_the_same_minifigure() -> None:
    node = shutil.which("node")
    assert node, "node, to run web/card.js"
    script = ("import(process.argv[1]).then((m) => console.log(JSON.stringify(JSON.parse(process.argv[2])"
              ".map((s) => m.minifigOf(s)))))")
    said = subprocess.run([node, "-e", script, str(ROOT / "web/card.js"), json.dumps(SEEDS)],
                          capture_output=True, text=True, timeout=60)
    assert said.returncode == 0, said.stderr
    expected = json.loads(said.stdout)
    faces, colours = _gd_list("MINIFIG_FACES"), _gd_list("MINIFIG_COLOURS")
    hair = [one for one in _gd_list("MINIFIG_HAIR") if one]
    hair_colours, prints = _gd_list("MINIFIG_HAIR_COLOURS"), _gd_list("MINIFIG_PRINTS")
    # minifig_of's salts, as bw_face.gd writes them.
    salts = dict(re.findall(r'"(face|hair|hairColour|print|torso|legs)": \w+\[minifig_hash\(seed, (\d)\)', FACE))
    assert salts == {"face": "1", "hair": "2", "hairColour": "3", "print": "4", "torso": "5", "legs": "6"}, salts
    for seed, want in zip(SEEDS, expected):
        made = {"face": faces[_hash(seed, 1) % len(faces)], "hair": hair[_hash(seed, 2) % len(hair)],
                "hairColour": hair_colours[_hash(seed, 3) % len(hair_colours)],
                "print": prints[_hash(seed, 4) % len(prints)], "torso": colours[_hash(seed, 5) % len(colours)],
                "legs": colours[_hash(seed, 6) % len(colours)]}
        assert made == {k: want[k] for k in made}, (seed, made, want)
