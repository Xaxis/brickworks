"""A part has one name wherever a person reads it (words2, 12-08).

uxfixC made the app name a part one way on its main screens ("Brick 2×4",
PartWords.shown and PartWords.english) and app_words_probe reads those
screens. About 140 other places still made their own spelling of LDraw's
name: "Brick  2 x  4" with its padding, "Brick 2 x 4" tidied by
Inventory._tidy, "=Tile 1 x 2" with LDraw's mark of an alias, in the
assistant's and the MCP tools' words, the stress, mechanism and designer
reports, the collection, the prints, the booklet and the parts list.

This reads the code that makes those words. A part's name (a PartInfo's
.name) is read raw only where it is data: a search, a kind told by its
words, a file, an id. Everywhere else it goes through PartWords: english()
in words the app translates as a whole, or the AI reads; shown() for a name
alone, said in the person's language. Each raw read below is one of the
data uses listed in DATA, with why; any other is a second spelling.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# A part's name made into words by hand: the old tidy, or LDraw's padding
# squeezed out where it is read.
OLD_TIDY = re.compile(r"\bInventory\._tidy\(")
# What a PartInfo is called in a file: a var, a parameter, a loop's.
PART_INFO = re.compile(r"\b([a-z_][a-z0-9_]*)\s*:\s*PartLibrary\.PartInfo\b")
# A read of the name that only asks about it: what kind it is, not words.
ASKS = re.compile(r"^\.(to_lower|to_upper|contains|containsn|begins_with|ends_with|find|findn|"
                  r"match|matchn|length|is_empty|get_slice|count|countn)\b")
# A colour's LEGO name beside its one name ("LEGO® Bright Red" by "Red").
LEGO_NAME = re.compile(r"\.lego_name\b")

# The raw reads that are data, by file and the line's own words (stripped):
# why each is not words a person reads.
DATA: dict[tuple[str, str], str] = {}


def _data(path: str, why: str, *lines: str) -> None:
    for line in lines:
        DATA[(path, line)] = why


_data("src/parts/part_library.gd", "the library reads, keeps and classifies its own names",
      'info.name = entry.get("name", "")', "info.name = names[at]",
      "var name: String = info.name.strip_edges()")
_data("src/parts/custom_parts.gd", "a part of your own's file and its id, as LDraw keeps them",
      "var made: Dictionary = editor.make_dat(edit, mesh, info.name, category, hole())",
      "var known: PartLibrary.PartInfo = library.parts.get(info.name.strip_edges())",
      "if known != null and not known.custom and info.name.strip_edges() != id:",
      "info.name = known.name", "info.name = part.name", "info.name = one_line(built.name)")
_data("src/parts/part_search.gd", "the search's own index of the words a name is made of",
      "var name_words: PackedStringArray = words_of(info.name)",
      "and PartLibrary.decor_of(info.name, info.category) == 0:",
      "var plain: bool = PartLibrary.decor_of(info.name, info.category) == 0 \\",
      '_heads.append(_head_of(info.name) if plain else "")')
_data("src/parts/part_fits.gd", "which part is another's other half, told by their names",
      "var half: String = _other_half(info.name)")
_data("src/parts/mesh_export.gd", "an exported mesh's object name, a file's id for its part",
      'return "%s %s" % [part_id, " ".join(info.name.split(" ", false))]')
_data("src/assembly/bodies.gd", "a joint's kind, told by its part's words",
      'var shaft_name: String = shaft_info.name if shaft_info != null else ""',
      'var name: String = info.name if info != null else ""',
      "return info != null and Playable.door_named(info.name)")
_data("src/assembly/playable.gd", "a part's kind, told by its words",
      'return info.name if info != null else ""')
_data("src/assembly/simulation.gd", "a part's kind, told by its words",
      'var name: String = info.name if info != null else ""')
_data("src/assembly/split_merge.gd", "the plain parts' kinds and sizes, read off LDraw's own words "
      "(\"Slope Brick 45 2 x 2\"): read through PartWords.english, no part matched, and Split and Merge "
      "did nothing (livereds, mcphand)",
      "var name: String = _ldraw_name(info.name)")
_data("src/assembly/motion_player.gd", "a wheel, told by its words",
      "if info == null or not Playable.wheel_named(info.name):")
_data("src/assembly/flex.gd", "an LSynth part's id and kind, told by its words",
      "if info != null and _lsynth(info.name):", "return info.name.strip_edges().to_upper()",
      'if info == null or not (_a_word(info.name, "Segment") or _a_word(info.name, "Segments")',
      'out.append({"id": id, "name": info.name, "length": longest})')
_data("src/assembly/balance.gd", "a part's friction, told by its words",
      'return info.name if info != null else ""',
      "return info != null and Bodies._has_friction(info.name)")
_data("src/assembly/pose_hold.gd", "a part's kind, told by its words", "var name: String = info.name")
_data("src/ui/simple_more.gd", "a part's size, read from its words",
      "var size: Vector3 = _size_of(info.name) if info != null else Vector3.ZERO",
      "fits = size_fit(info.name, size)")
_data("src/ui/command_palette.gd", "the finder's match of what was typed against the name",
      "var whole: int = typed.size() if info.id == numbered else named_by(typed, info.id, info.name)")
_data("src/ui/element_dialog.gd", "a part made from another: its file's title, LDraw's",
      "if info.custom else ElementMaker.from_part(id, info.name, info.size.y,")
_data("src/ui/parts_bin.gd", "the given name of a print of your own, kept in its title",
      "var given: String = PartPrints.given_name(info.name)")
_data("src/ui/parts_bin.gd", "a search's and an order's score, read from the name's words",
      "var name: String = _squeeze(info.name)", "var name: String = _squeeze(info.name.strip_edges())")
_data("src/prints/print_editor.gd", "the given name of a print of your own, kept in its title",
      "if info != null and not PartPrints.given_name(info.name).is_empty():",
      "_name.text = PartPrints.given_name(info.name)")
_data("src/ui/part_pins.gd", "a pin's part, told by its words (PinPlace reads it)",
      'return info.name if info != null else ""')
_data("src/ui/stud_map.gd", "a part's shape, told by its words",
      "var name: String = info.name.strip_edges()")
_data("src/minifig/minifig.gd", "a minifigure piece's slot, told by its words",
      'if _matches(_short_name(info.name), "^(Hips|Lower Body|Centaur Body)\\\\b"):',
      "var full: String = _plain(info.name)", "by_name[_plain(info.name)] = id",
      "names[id] = _short_name(info.name)",
      'var words: PackedStringArray = _short_name(info.name).split(" ", false)',
      "var named: String = _short_name(plain.name if plain != null else info.name)",
      "var title: String = info.name.strip_edges()",
      "var short: String = _short_name(info.name)")
_data("src/minifig/mould.gd", "a mould's key, read from its piece's name",
      'mould.name = Minifig._plain(info.name).trim_prefix("~").trim_prefix("=")')
_data("src/minifig/figure_tool.gd", "which piece a description means, told by their words",
      "var own: PackedStringArray = _words_of(info.name)",
      "maxi(SetKnowledge.carried(info.id), info.in_sets), -info.name.length()]",
      "var named: PackedStringArray = _words_of(mould.name if mould != null else info.name)",
      "for word: String in _words_of(info.name):")
_data("src/prints/part_prints.gd", "a print's base, told by its words",
      'var name: String = Minifig._plain(info.name).trim_prefix("~").trim_prefix("=")')
_data("src/prints/print_studio.gd", "the search's match of what was typed",
      "var said: String = (info.id + \" \" + info.name).to_lower()")
_data("src/ai/known_fits.gd", "a part's kind, told by its words",
      'plain.name = info.name.trim_prefix("~").trim_suffix(" (Obsolete)")',
      "var short: String = Minifig._short_name(info.name)")
_data("src/ui/part_sketch.gd", "a part's shape, told by its words",
      'and info.name.get_slice(" with ", 0).contains("Inverted"):')
_data("src/assembly/instructions.gd", "a wheel or a tyre, told by its words",
      'var name: String = info.name.strip_edges().lstrip("=~_|") if info != null else ""')
_data("src/assembly/joints.gd", "a magnet, told by its words",
      "return _MAGNET_NAME.search(info.name) != null")
_data("src/collection/collection.gd", "a part's kind, told by its words",
      "var found: RegExMatch = plain.search(info.name.strip_edges())")
_data("src/collection/collection.gd", "a colour (found is a BrickColor here), its one English name",
      'return found.name.replace("_", " ") if found != null else "colour %d" % code')
_data("src/ui/parts_bin.gd", "a colour's swatch (of is a BrickColor here), its one name",
      "accessibility_name = of.name")
_data("src/render/booklet_maker.gd", "an axle's length, read from its words (actual_studs)",
      'return info.name.strip_edges() if info != null else ""')
_data("src/minifig/minifig.gd", "an order, not words", "return a.name.naturalnocasecmp_to(b.name) < 0")
_data("src/ui/simple_more.gd", "a part's size, read from its words",
      "var mine: Vector3 = _size_of(own.name) if own != null else Vector3.ZERO")
_data("src/ui/element_dialog.gd", "a part made from another: the title its file will carry, LDraw's",
      "_name.placeholder_text = Later.script(&\"PartEditor\").title_for(bare, info.name, _source_size)")


def _scripts() -> list[Path]:
    out = []
    for top in ("src", "ui"):
        for path in sorted((ROOT / top).rglob("*.gd")):
            rel = path.relative_to(ROOT).as_posix()
            if rel.startswith("src/dev/") or rel == "src/parts/part_words.gd":
                continue
            out.append(path)
    return out


def faults() -> list[str]:
    """Each place a part's name is made into words by hand: file:line, what."""
    found: list[str] = []
    for path in _scripts():
        rel = path.relative_to(ROOT).as_posix()
        text = path.read_text(encoding="utf-8")
        names = set(PART_INFO.findall(text))
        read = re.compile(r"\b(%s)\.name\b" % "|".join(sorted(names))) if names else None
        for number, line in enumerate(text.splitlines(), 1):
            code = line.split("##", 1)[0]
            if code.lstrip().startswith("#"):
                continue
            if OLD_TIDY.search(code):
                found.append(f"{rel}:{number}: Inventory._tidy, a second spelling: {line.strip()[:120]}")
                continue
            if read is None:
                continue
            for hit in read.finditer(code):
                after = code[hit.end():]
                if ASKS.match(after) or re.match(r"\s*(=[^=]|==|!=)", after):
                    continue
                before = code[:hit.start()]
                if re.search(r"PartWords\.(english|shown|part|said)\($", before):
                    continue
                if (rel, line.strip()) in DATA:
                    continue
                found.append(f"{rel}:{number}: a part's name read raw: {line.strip()[:120]}")
                break
    return found


def test_a_part_is_named_one_way_wherever_a_person_reads_it() -> None:
    found = faults()
    assert not found, (f"{len(found)} places make a part's name into words by hand, not through "
                       "PartWords (english in words, shown for a name alone), e.g.\n  "
                       + "\n  ".join(found[:12]))


def test_every_data_read_listed_is_still_there() -> None:
    """A DATA line no file has any more is a stale excuse: take it out."""
    lines: set[tuple[str, str]] = set()
    for path in _scripts():
        rel = path.relative_to(ROOT).as_posix()
        for line in path.read_text(encoding="utf-8").splitlines():
            lines.add((rel, line.strip()))
    stale = sorted(key for key in DATA if key not in lines)
    assert not stale, f"{len(stale)} DATA lines are in no file now: {stale[:5]}"


if __name__ == "__main__":
    for fault in faults():
        print(fault)
    print(len(faults()), "faults")
