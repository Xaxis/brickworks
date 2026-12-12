"""Inter's three faces cut to the characters the app shows (speed4, 2026-12-12).

  uv run --with fonttools==4.69.1 python3 tools/web/inter_subset.py    write ui/theme/fonts/InterText-*.ttf
  python3 tools/web/inter_subset.py --check                            exit 1, saying which, if a shipped
                                                                       string has a character the faces lack

The faces (ui/theme/fonts/InterText-400/500/620.ttf, BwTokens.WEIGHT) go in
the pack the engine waits for: the studio's frame draws the first screen with
them. Whole, they were 2,470 glyphs each (Latin, Latin Extended, Greek,
Cyrillic, Vietnamese and symbols), 0.45 MB a stranger's start waited for,
which a distance field's font data does not compress. Cut, each holds:

  - every character a shipped string uses that the whole face draws
    ([shipped]): the words of every language (locale/*.po), the strings of
    the app's scripts and scenes, every part, colour, set and figure name of
    the catalogue, the example models and the app's data files. A new word
    with a new letter fails --check (tests/test_inter_subset.py) until this
    is run again;
  - what a person may type in a title or a name ([PEOPLE]): Latin-1, Latin
    Extended-A, Greek, Cyrillic, general punctuation and currency signs.

Gone: Vietnamese, Latin Extended-B and Additional, and the symbols no string
uses. The whole faces are the source (tools/fonts/inter/, made from Inter's
variable font at its text size with overlapping contours merged:
docs/APP_DESIGN_SYSTEM.md "Type"); nothing ships them. Outlines, metrics and
the shaping features the engine turns on (kerning, ligatures, contextual
forms, marks) are kept as they are, so every glyph kept draws as it did.

--check reads the faces' character maps itself (no fontTools needed).
"""
from __future__ import annotations

import json
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WEIGHTS = (400, 500, 620)
WHOLE = ROOT / "tools/fonts/inter"
FACES = ROOT / "ui/theme/fonts"

# What a person may type in a title or a name, kept whatever the strings use.
# No combining accents: a name typed decomposed (e and U+0301) is drawn as its
# letter (é) by the shaper's normaliser, which composes what the face lacks.
PEOPLE = (set(range(0x20, 0x7F)) | set(range(0xA0, 0x180))        # Basic Latin, Latin-1, Latin Extended-A
          | set(range(0x370, 0x400)) | set(range(0x400, 0x530))   # Greek, Cyrillic and its supplement
          | set(range(0x2000, 0x2070)) | set(range(0x20A0, 0x20C1)))  # punctuation, currency

STRING = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
# The app's data the export ships (export_presets.cfg's include_filter) and
# the catalogue's names (assets/generated, made by tools/build_meshes.py).
DATA_FILES = ("assets/assistants.json", "assets/ldraw/part_names.json")
DATA_DIRS = ("data", "models")
CATALOGUES = ("catalogue.json", "colors.json", "set_catalog.json", "fig_catalog.json")


def whole_face(weight: int) -> Path:
    return WHOLE / f"InterText-{weight}.ttf"


def face(weight: int) -> Path:
    return FACES / f"InterText-{weight}.ttf"


def _strings_of(value: object, into: set[int]) -> None:
    if isinstance(value, str):
        into.update(map(ord, value))
    elif isinstance(value, dict):
        for item in value.values():
            _strings_of(item, into)
    elif isinstance(value, list):
        for item in value:
            _strings_of(item, into)


def shipped(root: Path = ROOT) -> set[int]:
    """Every character of the strings the app ships."""
    found: set[int] = set()
    for po in sorted((root / "locale").glob("*.po")):
        found.update(map(ord, po.read_text(encoding="utf-8")))
    for top in ("src", "ui"):
        for path in sorted((root / top).rglob("*")):
            if path.suffix in (".gd", ".tscn", ".tres") and "src/dev/" not in path.as_posix():
                for words in STRING.finditer(path.read_text(encoding="utf-8", errors="replace")):
                    found.update(map(ord, words.group(1)))
    for name in DATA_FILES:
        if (root / name).exists():
            found.update(map(ord, (root / name).read_text(encoding="utf-8", errors="replace")))
    for top in DATA_DIRS:
        for path in sorted((root / top).glob("*")):
            if path.is_file() and path.suffix in (".ldr", ".json", ".txt", ".csv"):
                found.update(map(ord, path.read_text(encoding="utf-8", errors="replace")))
    generated = root / "assets/generated"
    for name in CATALOGUES:
        if (generated / name).exists():
            _strings_of(json.loads((generated / name).read_text(encoding="utf-8")), found)
    return {c for c in found if c >= 0x20}


def char_map(path: Path) -> set[int]:
    """The characters a TrueType face maps (its cmap's Windows Unicode table:
    format 12, else format 4)."""
    data = path.read_bytes()
    tables = struct.unpack_from(">H", data, 4)[0]
    offset = None
    for n in range(tables):
        tag, _, at, _ = struct.unpack_from(">4sIII", data, 12 + 16 * n)
        if tag == b"cmap":
            offset = at
    if offset is None:
        return set()
    best: dict[int, int] = {}
    for n in range(struct.unpack_from(">H", data, offset + 2)[0]):
        platform, encoding, at = struct.unpack_from(">HHI", data, offset + 4 + 8 * n)
        kind = struct.unpack_from(">H", data, offset + at)[0]
        if platform == 3 and encoding in (1, 10) and kind in (4, 12):
            best[kind] = offset + at
    out: set[int] = set()
    if 12 in best:
        at = best[12]
        for g in range(struct.unpack_from(">I", data, at + 12)[0]):
            first, last, _ = struct.unpack_from(">III", data, at + 16 + 12 * g)
            out.update(range(first, last + 1))
    elif 4 in best:
        at = best[4]
        segments = struct.unpack_from(">H", data, at + 6)[0] // 2
        ends = struct.unpack_from(f">{segments}H", data, at + 14)
        starts = struct.unpack_from(f">{segments}H", data, at + 16 + 2 * segments)
        deltas = struct.unpack_from(f">{segments}h", data, at + 16 + 4 * segments)
        ranges_at = at + 16 + 6 * segments
        ranges = struct.unpack_from(f">{segments}H", data, ranges_at)
        for s in range(segments):
            for c in range(starts[s], ends[s] + 1):
                if c == 0xFFFF:
                    continue
                if ranges[s] == 0:
                    glyph = (c + deltas[s]) & 0xFFFF
                else:
                    glyph = struct.unpack_from(">H", data, ranges_at + 2 * s + ranges[s] + 2 * (c - starts[s]))[0]
                    glyph = (glyph + deltas[s]) & 0xFFFF if glyph else 0
                if glyph:
                    out.add(c)
    return out


def wanted(root: Path = ROOT, weight: int = 400) -> set[int]:
    """What a cut face keeps: the shipped strings' and a person's characters
    that the whole face draws."""
    whole = char_map(root / "tools/fonts/inter" / f"InterText-{weight}.ttf")
    return (shipped(root) | PEOPLE) & whole


def missing(root: Path = ROOT) -> dict[int, list[str]]:
    """Each weight's characters a shipped string or a person needs that the
    whole face draws and the cut one does not."""
    out: dict[int, list[str]] = {}
    for weight in WEIGHTS:
        lacks = sorted(wanted(root, weight) - char_map(root / "ui/theme/fonts" / f"InterText-{weight}.ttf"))
        if lacks:
            out[weight] = [f"U+{c:04X} {chr(c)!r}" for c in lacks]
    return out


def write() -> None:
    from fontTools import subset
    from fontTools.ttLib import TTFont

    for weight in WEIGHTS:
        keep = wanted(ROOT, weight)
        options = subset.Options()
        # The engine's shaping (kerning, ligatures, contextual forms, marks):
        # fontTools' default features are HarfBuzz's defaults and more.
        options.name_IDs = ["*"]
        options.name_languages = ["*"]
        options.notdef_outline = True
        options.glyph_names = True
        options.legacy_kern = True
        font = TTFont(whole_face(weight))
        cut = subset.Subsetter(options)
        cut.populate(unicodes=keep)
        cut.subset(font)
        font.save(face(weight))
        print(f"inter_subset: {face(weight).relative_to(ROOT)}: {len(keep)} characters, "
              f"{len(font.getGlyphOrder())} glyphs, {face(weight).stat().st_size / 1e3:.0f} KB "
              f"(whole {whole_face(weight).stat().st_size / 1e3:.0f} KB)")


def main() -> int:
    if sys.argv[1:] == ["--check"]:
        lacks = missing()
        for weight, chars in lacks.items():
            print(f"inter_subset: InterText-{weight}.ttf lacks {len(chars)}: {', '.join(chars[:20])}")
        if lacks:
            print("inter_subset: run `uv run --with fonttools==4.69.1 python3 tools/web/inter_subset.py`")
            return 1
        print("inter_subset: every shipped string's characters are in the faces")
        return 0
    if sys.argv[1:]:
        print(__doc__.split("\n\n")[1])
        return 2
    write()
    return 0


if __name__ == "__main__":
    sys.exit(main())
