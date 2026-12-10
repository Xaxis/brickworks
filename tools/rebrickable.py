#!/usr/bin/env python3
"""What LEGO actually made, as opposed to what LDraw can draw.

LDraw models geometry.  It has no idea what was ever moulded, so it will
happily render a 4x12 wedge plate in sand green that never existed, and
a designer following that picture gets a parts list they cannot buy.

Rebrickable publishes the other half: every set inventory ever catalogued,
part by part and colour by colour.  Joining the two gives, for each part
we can draw, the colours it was really made in and the years it appeared.

The join is the whole difficulty.  The two projects number parts and name
colours independently, so this matches on normalised names, then on exact
RGB, then on part numbers stripped of print and mould suffixes.  Anything
unmatched stays *unknown*, and unknown must read as silence everywhere
downstream: half the library has no inventory data, and a checker that
turns silence into "that colour does not exist" is worse than no checker.

Reads vendor/rebrickable/*.csv.gz (tools/fetch_data.sh).  Nothing here is
redistributed; the index is derived locally.
"""

from __future__ import annotations

import csv
import gzip
import io
import re
from collections.abc import Callable, Iterable
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VENDOR = ROOT / "vendor" / "rebrickable"

# How far back still counts as "you could plausibly buy this".  LEGO
# retires colours and parts continuously; a part last seen in a 1994 set
# is history, not a shopping list.
RECENT_YEARS = 12


def _rows(table: str) -> list[dict[str, str]]:
    path = VENDOR / f"{table}.csv.gz"
    if not path.exists():
        raise FileNotFoundError(f"{path} missing — run tools/fetch_data.sh")
    with gzip.open(path, "rb") as raw:
        text = io.TextIOWrapper(raw, encoding="utf-8", newline="")
        return list(csv.DictReader(text))


## Rebrickable's abbreviations, and LEGO's word for what both projects
## call "trans".  "Trans-Very Lt Blue" is LDraw's Trans_Very_Light_Blue,
## "Speckle DBGray-Silver" its Speckle_Dark_Bluish_Grey_Silver, and LEGO
## writes "Transparent Brown Opal" for Rebrickable's "Opal Trans-Brown".
_SPELLED = {"lt": "light", "dk": "dark", "dbgrey": "dark bluish grey",
            "transparent": "trans"}


def _words(name: str) -> list[str]:
    """A colour name as words both projects agree on.

    LDraw writes "Dark_Bluish_Grey", Rebrickable "Dark Bluish Gray".
    """
    out: list[str] = []
    for word in re.split(r"[^a-z0-9]+", name.lower().replace("gray", "grey")):
        if word:
            out.extend(_SPELLED.get(word, word).split())
    return out


def _named(name: str) -> tuple[str, ...]:
    """The key two names of one colour share: the same words, in any
    order.  "Trans-Light Bright Green" is LDraw's Trans_Bright_Light_Green."""
    return tuple(sorted(_words(name)))


# What an *undecorated* part is numbered like: an optional u or x prefix,
# digits, an optional single mould letter, an optional assembly suffix.
# 3001, 3069b, 43722a, 11293c01.
#
# Everything else carries a decoration marker — 3068bpfy, 3070bp60,
# 973pyx, 4858d02 — and exists only in the colour it was printed on.
# Testing for the plain shape is the only reliable way round: a first
# attempt listed the decoration markers instead, required a digit before
# the "p", and so read 3068bpfy as a plain 2x2 tile.
PLAIN = re.compile(r"^[ux]?\d+[a-z]?(c\d+)?$")

# One trailing letter and nothing after it: a mould variant.  3069a and
# 3069b are both the 1x2 tile, one with a groove; 3626a/b/c are the three
# minifig head mouldings.  Collapsing those is safe.  A "c01" assembly
# suffix is not: 17454c01 is a windscreen *in a frame*, and dropping the
# suffix matched it to a train front.
MOULD = re.compile(r"^(.*?\d)[a-z]$")

# Other product lines that number their parts in the same range.  LDraw
# part 2710 is a Technic figure body; Rebrickable 2710L is a Modulex
# 10x10 brick, and one letter of suffix is all that separates them.
OTHER_LINES = ("duplo", "modulex", "primo", "znap", "quatro", "fabuland",
               "scala", "belville", "mursten", "galidor")


def _bare(part: str) -> str:
    """A part number with a mould-variant suffix removed, or itself.

    Leading zeros are *not* stripped.  LDraw numbers sticker sheets with
    them, and "004324b" is a sticker, not part 4324 — which is a Fabuland
    rake.  Stripping them matched hundreds of parts to unrelated bricks.
    """
    stem = part.lower()
    hit = MOULD.match(stem)
    return hit.group(1) if hit else stem


def _guessable(entry: dict) -> bool:
    """Whether this catalogue entry is a part a buyer could hold.

    Redirects ("~Moved to 3068bp10"), aliases and obsolete subparts are
    bookkeeping inside the library, and a sticker's colour is its sheet,
    not a moulding.  Guessing availability for any of them puts another
    brick's colours on the screen.
    """
    if entry.get("moved_to"):
        return False
    if entry.get("name", "")[:1] in ("~", "="):
        return False
    if entry.get("category", "").startswith("Sticker"):
        return False
    return bool(PLAIN.match(entry["id"].lower()))


## Rebrickable's two entries that are not a colour: "[Unknown]" and
## "[No Color/Any Color]", which is what figures, stickers and gear are
## filed under.
NOT_A_COLOUR = frozenset({-1, 9999})

## LDConfig sections that are not plastic (see tools/ldraw/colors.py).
## Glitter Milky White was matched to the sticker film that shares its
## #FFFFFF.
NOT_PLASTIC = frozenset({"internal common material", "obsolete"})

## LDraw colour families kept for one material or one product line, and
## the word a Rebrickable name has to carry to match inside one.
## Rebrickable has no rubber colours — a tyre is Black.
_LINES = {"rubber": "rubber", "transparent rubber": "rubber",
          "fabric": "canvas", "modulex": "modulex"}

## Words that say how light or how finished a colour is rather than
## which colour it is.
_MODIFIERS = frozenset("light dark medium bright very trans pearl metallic "
                       "flat chrome glitter opal speckle".split())

## What each kind of evidence is worth.  See colour_matches.
_WEIGHT = {"LDraw name": 4, "LEGO name": 3, "id": 6, "id, renamed since": 1,
           "RGB": 2}
_ENOUGH = 2


def _line_ok(words: list[str], colour: dict) -> bool:
    line = _LINES.get(colour.get("group", ""))
    if line is not None:
        return line in words
    return "modulex" not in words


def _finishes(words: list[str]) -> set[str]:
    """The LDraw finishes a Rebrickable colour of this name can have."""
    for word, finish in (("chrome", {"chrome"}), ("opal", {"opalescent"}),
                         ("glitter", {"glitter"}), ("speckle", {"speckle"}),
                         ("glow", {"glow"}), ("pearl", {"pearlescent", "metal"}),
                         ("metallic", {"pearlescent", "metal"}),
                         ("trans", {"transparent"})):
        if word in words:
            return finish
    return {"solid"}


def _narrowed(alike: list[dict], words: list[str]) -> list[dict]:
    """Of several LDraw colours with one RGB value, the ones this name
    can mean.  #3E3C39 is three of them; "Pearl Titanium" is the
    pearlescent one called titanium, not the paint or Conductive Black."""
    if len(alike) > 1:
        finish = [c for c in alike if c.get("finish") in _finishes(words)]
        alike = finish or alike
    if len(alike) > 1:
        def extra(c: dict) -> int:
            return len(set(_words(c["name"])) - set(words) - _MODIFIERS)
        fewest = min(extra(c) for c in alike)
        alike = [c for c in alike if extra(c) == fewest]
    return alike


def colour_matches(ldraw_colours: list[dict]) -> dict[int, dict]:
    """Which LDraw colour each Rebrickable colour is, and on what evidence.

    Returns {rebrickable id: {"code": LDraw code, "why": [...]}}.

    Rebrickable numbered its colours by LDraw's codes when it began, and
    LDraw has changed since in two ways that point opposite ways.  It
    renamed some codes, so the id is right and the name is stale: LDraw
    85 was Dark_Purple and is Medium_Lilac now, the colour of 17,000
    Rebrickable parts.  And it moved some plastics to new codes, so the
    name is right and the id is stale: Rebrickable's 41 "Trans-Light
    Blue" is LDraw's 43 now, and LDraw 41 is another colour.  The two
    are told apart by asking whether the name belongs to some other code
    today.  If it does, the plastic moved; if no LDraw colour has the
    name, the code was only renamed and the id stands.

    The evidence, worth what _WEIGHT says: LDraw's name; LEGO's own name
    for the colour, from LDConfig's LEGOID comments ("Vibrant Yellow"
    is LDraw 368 Neon_Yellow); the id, as above; and an exact RGB value,
    which Rebrickable copied from LDraw for many colours it added later
    ("Pearl Blue" #0059A3 is LDraw 185).  An RGB shared by several LDraw
    colours is narrowed by finish and by name, and is no evidence if
    that leaves more than one.

    Then one Rebrickable colour per LDraw code, strongest claim first,
    and two kinds of evidence beating one at equal weight: Rebrickable's
    125 "Light Orange" is LDraw 125 by its id and LEGO's name, not LDraw
    121, which is only called Light_Orange.  A claim below _ENOUGH, or
    a colour whose best two claims tie, is left out rather than guessed.
    """
    real = [c for c in ldraw_colours if c.get("group", "") not in NOT_PLASTIC]
    by_code = {int(c["code"]): c for c in real}
    by_name: dict[tuple[str, ...], set[int]] = {}
    by_rgb: dict[str, list[dict]] = {}
    lego_names: dict[int, set[tuple[str, ...]]] = {}
    for c in real:
        by_name.setdefault(_named(c["name"]), set()).add(int(c["code"]))
        by_rgb.setdefault("%02x%02x%02x" % tuple(c["rgb"]), []).append(c)
        lego_names[int(c["code"])] = {
            _named(n) for n in c.get("lego_name", "").split(" / ") if n.strip()}

    claims: list[tuple[int, int, int, int, list[str]]] = []
    for row in _rows("colors"):
        rb = int(row["id"])
        if rb in NOT_A_COLOUR:
            continue
        words = _words(row["name"])
        key = tuple(sorted(words))
        trans = row["is_trans"] == "True"
        found: dict[int, list[str]] = {}
        for c in real:
            if not _line_ok(words, c):
                continue
            code = int(c["code"])
            if code in by_name.get(key, ()):
                found.setdefault(code, []).append("LDraw name")
            if key in lego_names[code]:
                found.setdefault(code, []).append("LEGO name")
        same = by_code.get(rb) if rb < 1000 else None
        if same is not None and _line_ok(words, same) \
                and (same["alpha"] < 255) == trans:
            moved = any(code != rb for code in by_name.get(key, ()))
            found.setdefault(rb, []).append("id, renamed since" if moved else "id")
        alike = [c for c in by_rgb.get(row["rgb"].strip().lower(), [])
                 if (c["alpha"] < 255) == trans and _line_ok(words, c)]
        alike = _narrowed(alike, words)
        if len(alike) == 1:
            found.setdefault(int(alike[0]["code"]), []).append("RGB")
        for code, why in found.items():
            claims.append((sum(_WEIGHT[w] for w in why), len(why), rb, code, why))

    claims.sort(key=lambda c: (-c[0], -c[1], c[2], c[3]))
    matched: dict[int, dict] = {}
    taken: set[int] = set()
    refused: set[int] = set()
    for score, kinds_of, rb, code, why in claims:
        if rb in matched or rb in refused or code in taken:
            continue
        if score < _ENOUGH:
            continue
        rival = any(s == score and k == kinds_of and r == rb and other != code
                    and other not in taken
                    for s, k, r, other, _w in claims)
        if rival:
            refused.add(rb)
            continue
        matched[rb] = {"code": code, "why": why}
        taken.add(code)

    # Then the colours Rebrickable keeps twice.  It has two entries for
    # one LEGO colour where the colour changed era or vendor: "Maersk
    # Blue" for the 1974-2006 ships and "Pastel Blue" — LEGO's name for
    # LDraw 313 — for the 2005-2011 ones, which is 47 of the 200 most
    # used parts.  A colour left with nowhere to go may share a code, but
    # only on a name: a shared RGB is not enough, which keeps HO Medium
    # Blue off LDraw's Medium Blue.
    named = [c for c in claims if c[0] >= _ENOUGH
             and ("LDraw name" in c[4] or "LEGO name" in c[4])]
    for score, kinds_of, rb, code, why in named:
        if rb in matched or rb in refused:
            continue
        if any(s == score and k == kinds_of and r == rb and other != code
               for s, k, r, other, _w in named):
            refused.add(rb)
            continue
        matched[rb] = {"code": code, "why": why + ["shared"]}
    return matched


def colour_codes(ldraw_colours: list[dict]) -> dict[int, int]:
    """Rebrickable colour id -> LDraw colour code.  See colour_matches."""
    return {rb: found["code"]
            for rb, found in colour_matches(ldraw_colours).items()}


## How recent a colour's last set has to be for it to count as current:
## within this many years of the newest set in the tables.  The tables
## run a little ahead of the calendar — they list 2027 sets in October
## 2026 — so the newest year alone would retire every colour that has
## not yet been announced for next year.
CURRENT_YEARS = 2


def colour_facts(ldraw_colours: list[dict]) -> dict[int, dict]:
    """LDraw code -> what Rebrickable knows about that colour.

    {"rebrickable_id", "rebrickable_name", "years": [first, last], "sets",
    "current", "matched_by"} for every LDraw colour the join reaches.
    The years and the count of sets are measured from the set
    inventories, spare parts included — a spare is still that colour in
    that box — rather than read from colors.csv's summary.
    """
    matched = colour_matches(ldraw_colours)
    year_of = _years()
    newest = max(year_of.values(), default=0)
    set_of = {r["id"]: r["set_num"] for r in _rows("inventories")}
    first: dict[int, int] = {}
    last: dict[int, int] = {}
    sets: dict[int, set] = {}
    for row in _rows("inventory_parts"):
        colour = int(row["color_id"])
        year = year_of.get(row["inventory_id"], 0)
        if colour not in matched or not year:
            continue
        first[colour] = min(first.get(colour, year), year)
        last[colour] = max(last.get(colour, 0), year)
        sets.setdefault(colour, set()).add(set_of.get(row["inventory_id"]))
    name = {int(r["id"]): r["name"] for r in _rows("colors")}
    facts: dict[int, dict] = {}
    in_sets: dict[int, set] = {}
    # The colour that holds a code first, then any that share it, whose
    # years and sets are the same LDraw colour's too.
    for rb, found in sorted(matched.items(),
                            key=lambda kv: ("shared" in kv[1]["why"], kv[0])):
        code = found["code"]
        fact = facts.get(code)
        if fact is None:
            fact = facts[code] = {"rebrickable_id": rb,
                                  "rebrickable_name": name[rb],
                                  "matched_by": found["why"]}
            in_sets[code] = set()
        else:
            fact.setdefault("rebrickable_also", []).append(rb)
        if rb in last:
            low, high = fact.get("years", [first[rb], last[rb]])
            fact["years"] = [min(low, first[rb]), max(high, last[rb])]
            in_sets[code] |= sets[rb]
            fact["sets"] = len(in_sets[code])
        fact["current"] = fact.get("years", [0, 0])[1] >= newest - CURRENT_YEARS
    return facts


def _years() -> dict[str, int]:
    """Rebrickable inventory id -> the year of the set it belongs to."""
    year_of_set = {r["set_num"]: int(r["year"]) for r in _rows("sets") if r["year"]}
    years: dict[str, int] = {}
    for row in _rows("inventories"):
        year = year_of_set.get(row["set_num"])
        if year:
            years[row["id"]] = year
    return years


def _seen() -> tuple[dict[str, dict[int, tuple[int, int]]], int]:
    """Rebrickable part -> {colour id: (first year, last year)}, and the latest year.

    Set inventories are the broad signal: 1.5 million rows covering every
    catalogued set.  elements.csv is the narrow one — the parts with a
    known LEGO element number — and it carries no year, so a pair known
    only from there gets a window of (0, 0), meaning "made, year unknown".
    """
    year_of = _years()
    newest = max(year_of.values(), default=0)
    seen: dict[str, dict[int, tuple[int, int]]] = {}
    for row in _rows("inventory_parts"):
        colour = int(row["color_id"])
        if colour in NOT_A_COLOUR:
            continue
        year = year_of.get(row["inventory_id"], 0)
        colours = seen.setdefault(row["part_num"], {})
        first, last = colours.get(colour, (0, 0))
        colours[colour] = (
            min(first, year) if first and year else (year or first),
            max(last, year),
        )
    for row in _rows("elements"):
        colour = int(row["color_id"] or -1)
        if colour in NOT_A_COLOUR:
            continue
        for part in (row["part_num"], row["design_id"]):
            if part:
                seen.setdefault(part, {}).setdefault(colour, (0, 0))
    return seen, newest


def _agrees(ldraw: str, rebrickable: str) -> bool:
    """Whether two descriptions of a part are describing the same part.

    A mould-variant match is a guess, so it has to be corroborated, and
    the only other thing both projects hold is the name.  Sharing one
    real word is a low bar deliberately: the cost of refusing a good
    match is silence about one part, and the cost of accepting a bad one
    is telling a designer that an electric motor comes in sand green.
    """
    def words(text: str) -> set[str]:
        return {w for w in re.split(r"[^a-z0-9]+", text.lower()) if len(w) >= 4}
    return bool(words(ldraw) & words(rebrickable))


def _lines() -> dict[str, str]:
    """Rebrickable part -> the product line its name starts with.

    LDraw part 2710 is a Technic figure body; Rebrickable 2710L is a
    Modulex 10x10 brick.  Only the names say so, so the names are what
    has to be read.
    """
    lines: dict[str, str] = {}
    for row in _rows("parts"):
        first = row["name"].split()[0].strip(",/").lower() if row["name"] else ""
        if first in OTHER_LINES:
            lines[row["part_num"]] = first
    return lines


## The sizes real sets come in, as the bands norms are measured over.
SET_BANDS = ((60, 150), (150, 350), (350, 800), (800, 1800), (1800, 5000))

## Themes whose sets are not a model of anything: a pile of parts to
## build from, a picture made of tiles, or another system's bricks.
## A set is left out if any theme above it is one of these.
##
## Decided by what the product is, never by how varied it is, because
## leaving out the thin sets for being thin would move the threshold
## for thinness.  What it fixes was measured: the thinnest twenty sets
## of 1,800 parts or more were mosaics, LEGO Art and bulk tubs, so the
## fifth percentile of shapes there was 21 — where the median is 240 —
## and a 1,828-part castle with 30 shapes was never told it was thin.
NOT_A_MODEL = frozenset({
    "Universal Building Set", "Educational and Dacta", "Service Packs",
    "Supplemental", "Bulk Bricks", "Make & Create", "Classic", "DOTS",
    "LEGO Art", "Mosaic", "Brick Sketches", "Database Sets",
    "FIRST LEGO League", "Collectible Minifigures", "Gear", "Books",
    "Duplo", "Primo", "Quatro", "Soft Bricks", "Jumbo Bricks", "Scala",
    "Clikits", "Modulex", "Znap",
})
## And the same said in a set's name, for the ones filed elsewhere:
## LEGO put its bulk tubs under Creator in the 2000s, and a mosaic of a
## film character goes under the film.
NAMED_NOT_A_MODEL = frozenset({"mosaic", "bucket", "tub", "canister", "bulk"})


def _models() -> set[str]:
    """The set numbers whose product is a model."""
    themes = {r["id"]: (r["name"], r["parent_id"]) for r in _rows("themes")}

    def is_model(theme: str) -> bool:
        while theme:
            name, theme = themes.get(theme, ("", ""))
            if name in NOT_A_MODEL:
                return False
        return True

    def named_one(name: str) -> bool:
        return not NAMED_NOT_A_MODEL.isdisjoint(
            re.split(r"[^a-z0-9]+", name.lower()))

    return {r["set_num"] for r in _rows("sets")
            if is_model(r["theme_id"]) and not named_one(r["name"])}


## How big a piece has to be to count as a big one: a 2 x 4 brick, in
## plates — studs across, by studs deep, by plates tall with its studs.
## A 1 x 8 brick and a 4 x 4 plate are as big; a 1 x 6 and a 2 x 3 are not.
BIG_PIECE = 24
## What is not a building piece, so has no size worth counting.
NOT_BUILT = {"Baseplate", "Figure", "Animal"}


def piece_size(entry: dict) -> float | None:
    """How big a building piece is, in plates; None for what is not one.

    A box measure, so a corner brick counts as its square.  The app
    measures a design with the same rule (Assistant._piece_size), which
    is the only reason a design and a real set can be compared on it.
    """
    category = entry.get("category", "")
    if category in NOT_BUILT or category.startswith(("Minifig", "Sticker")):
        return None
    size = entry.get("size_ldu")
    if not size:
        return None
    across, tall, deep = size
    return (across / 20) * (deep / 20) * max(tall, 8) / 8


def set_norms(entries: list[dict] | None = None) -> dict:
    """What a real LEGO set of a given size is actually made of.

    The checker can say whether a model stands up.  It cannot say
    whether it reads as a set, and that judgement was resting on taste.
    This measures it instead, over every catalogued set: how many
    distinct part-and-colour lots a set of five hundred parts has, how
    many different shapes, and how many of one part is normal.

    The numbers are worth stating plainly because they are not what a
    designer guesses.  A real five hundred part set has about a hundred
    and forty lots and a hundred different shapes, and its most repeated
    part appears about twenty times — where a model built to be merely
    buildable will happily use eighty-six of one brick.

    Spare parts are left out: they are packaging, not design.  Only the
    first version of each inventory is counted, so a set revised later
    is one set.  And only models: see NOT_A_MODEL.
    """
    models = _models()
    inventories = {r["id"]: r["set_num"] for r in _rows("inventories")
                   if r["version"] == "1" and r["set_num"] in models}
    # How big each Rebrickable part is, through the one join there is.
    size_of: dict[str, float] = {}
    if entries:
        match = _matcher(r["part_num"] for r in _rows("parts"))
        for entry in entries:
            found = match(entry)
            size = piece_size(entry)
            if found is not None and size is not None:
                size_of.setdefault(found, size)
    per_set: dict[str, list] = {}
    for row in _rows("inventory_parts"):
        set_num = inventories.get(row["inventory_id"])
        if set_num is None or row["is_spare"] != "False":
            continue
        per_set.setdefault(set_num, []).append(
            (row["part_num"], row["color_id"], int(row["quantity"])))

    def at(values: list[float], share: float) -> float:
        """The value this far along the sorted list, 0.5 being the median."""
        if not values:
            return 0.0
        values.sort()
        return values[min(len(values) - 1, int(len(values) * share))]

    def middle(values: list[float]) -> float:
        return at(values, 0.5)

    bands = []
    for low, high in SET_BANDS:
        lots, shapes, most, colours, accents, main = [], [], [], [], [], []
        big = []
        for items in per_set.values():
            total = sum(q for _, _, q in items)
            if not (low <= total < high):
                continue
            lots.append(float(len(items)))
            shapes.append(float(len({p for p, _, _ in items})))
            most.append(float(max(q for _, _, q in items)))
            colours.append(float(len({c for _, c, _ in items})))
            # Shapes a set uses only once or twice.  This is where most
            # of a set's variety is: a real set of 1,100 parts has some
            # 177 shapes and 85 of them are one or two of a part, where
            # the best castle built here had 71 and 21.  The shapes used
            # many times were close; the gap was nearly all of this.
            per_part: dict[str, int] = {}
            for p, _, q in items:
                per_part[p] = per_part.get(p, 0) + q
            accents.append(float(sum(1 for q in per_part.values() if q <= 2)))
            # How much of it is its commonest colour, by parts.  A real
            # castle set is a median 31% its main colour and 52% at the
            # 95th; every castle built here was 49-55%, with 72-86% in its
            # top two where a real one has 49%.
            per_colour: dict[str, int] = {}
            for _p, c, q in items:
                per_colour[c] = per_colour.get(c, 0) + q
            main.append(100.0 * max(per_colour.values()) / total)
            # How many of its pieces are as big as a 2 x 4 brick.  A real
            # set is a median 10% at every size from 350 parts up, and
            # more than about 20% is coarser than all but one in twenty;
            # every castle built here was 39-56%, its walls laid in 2 x 10
            # bricks.  Only pieces whose size is known are counted.
            sized = [(size_of[p], q) for p, _c, q in items if p in size_of]
            if sized:
                big.append(100.0 * sum(q for v, q in sized if v >= BIG_PIECE)
                           / sum(q for _v, q in sized))
        if len(lots) < 25:          # too few to be a norm
            continue
        # The medians say what a real set of this size is like, and are
        # what a designer wants told.  The tails are what a *check* must
        # use, and that distinction cost something: thresholds set at
        # six tenths of the median and twice the median fired on 29-34%
        # of real LEGO sets, band by band.  A third of real sets told
        # they are repetitive is noise, not advice.
        #
        # The fifth and ninety-fifth bring it to 8.5-10%, and catch
        # models/station.ldr, whose thirty shapes sit at the 1.1st
        # percentile of real models and whose eighty-six of one brick at
        # the 95.8th.  Measured with the mosaics still in, the thirty
        # shapes sat at the 4.2nd and the second and ninety-eighth missed
        # it on both counts.
        bands.append({
            "from": low, "to": high, "sets": len(lots),
            "lots": round(middle(lots)),
            "shapes": round(middle(shapes)),
            "most_of_one": round(middle(most)),
            "colours": round(middle(colours)),
            "lots_thin": round(at(lots, 0.05)),
            "shapes_thin": round(at(shapes, 0.05)),
            "colours_thin": round(at(colours, 0.05)),
            "most_of_one_high": round(at(most, 0.95)),
            "accents": round(middle(accents)),
            "accents_thin": round(at(accents, 0.05)),
            "main_colour": round(middle(main)),
            "main_colour_high": round(at(main, 0.95)),
        })
        if big:
            bands[-1]["big"] = round(middle(big))
            bands[-1]["big_high"] = round(at(big, 0.95))
    return {"source": "Rebrickable set inventories", "bands": bands}


# Words in a set's name that say nothing about what it is: product
# lines, packaging, sizes, and the colours a set happens to be named for.
# A kind has to be a thing somebody builds.
NOT_A_KIND = set("""
the a an and or of with for in on at to from set mini micro midi maxi
build buildable ii iii jr junior polybag promo pack edition exclusive
series collection value kit box bag blister foil card cards sticker
stickers magnet keychain key chain backpack pencil pen eraser case
bucket tub canister shoes shoe watch clock lamp torch light up bricks
brick lego duplo belville scala znap primo quatro fabuland modulex
accessory accessories figure figures minifigure minifig polybags
exclusive limited anniversary special promotional giveaway sample
assorted miscellaneous other spare spares replacement part parts piece
pieces random bulk lot lots sealed new used complete incomplete
red blue green yellow black white grey gray orange purple pink brown
tan silver gold bronze clear trans transparent light dark bright medium
sand metallic pearl classic basic creator ideas super world movie
adidas nike levi puma reebok vans converse
large small big giant huge tiny first second final ultimate deluxe
starter grand great opening play playset fun creative challenge
version variant alternate battle attack defence defense chase rescue
team man woman boy girl kids adult plates baseplate calendar advent
mobile portable transformable buildable collectible display
""".split())

# Why this is a word list and not a measurement.  A kind whose parts are
# not distinctive ought to be the useless one, and it is not: measured
# over all 367, "play" tops out at 190x and "version" at 121x — above
# castle's 26 — while farm is 3.3, car 4.2 and fire 4.5.  A lift
# threshold deletes farm and car and keeps play.  "A kind of thing
# somebody builds" is a meaning, and the meaning is not in the
# inventories.  It mattered because a brief like "a large castle"
# matched both and the most specific-looking kind goes first, so the
# useless word outranked the real one.

# Categories that are never an answer to "what is this built from":
# decals, retired numbers, and another product line's bricks.
NOT_A_PART = {"Sticker", "Sticker Shortcut", "Moved", "Obsolete",
              "Duplo", "Figure"}
# And the ones that are what a set carries rather than what it is made
# of.  A pirate set really does have four cutlasses, and a designer
# asking what a pirate set is built from should not be told about them
# first: measured, swords and flintlocks took the top four places and
# the hull and the barrels came after.
A_PROP = {"Minifig", "Minifig Accessory", "Minifig Headwear", "Animal"}

## How many sets a kind has to cover before it is a kind at all, and how
## much of a kind's sets a part has to be in before it is characteristic
## of it rather than an accident of one set.
KIND_FLOOR = 20
PART_FLOOR = 0.15
## How many of a kind's most used parts to keep, by how many of its sets
## use them rather than by lift.  See kinds().  Forty was used up: a
## castle told about them came out with 37 of the 40, so a pass now
## reaches down the list as the top of it is used.
COMMON = 100
## And the accents: parts a kind's sets use one or two of, in at least a
## tenth of them, no bigger than a 2 x 3 — a big plate is used once as a
## base, which is not what an accent is.
ACCENTS = 40
ACCENT_SHARE = 0.10
ACCENT_AREA = 6.5
REAL_MODEL = 20          # parts; below this a "set" is merchandise


def kinds(entries: list[dict], ldraw_colours: list[dict]) -> dict:
    """What real sets of a kind are actually built from.

    The prompt can tell a designer to tile a roof and curve a bonnet.
    It cannot tell it that castle sets reach for 40066, the arch panel,
    sixty-five times as often as sets at large do, and build in tan and
    pearl gold; that space sets reach for brackets, antennas and
    cut-corner wedge plates in white and light grey; that a tractor is
    Technic gears and bent beams.  Nothing in this project knew that,
    and thirty thousand set inventories do.

    A "kind" is a word in a set's name — castle, fire, space, tractor,
    pirate, train — which is crude and is also what a brief says.  What
    makes it useful is lift rather than count: the parts a kind reaches
    for *more than other kinds do*, so the answer is what is
    characteristic and not the plates every set is made of.

    Only sets of REAL_MODEL parts or more, or the kinds are keychains
    and backpacks.  Only parts that join to an LDraw id, because a part
    this app cannot place is not a recommendation.  Only colours with an
    LDraw code, for the same reason.

    Returns {"kinds": {word: {"sets": n, "parts": [[ldraw id, lift]],
    "colors": [[code, lift]], "props": [[ldraw id, lift]]}}, ...}.
    """
    import collections
    import re

    codes = colour_codes(ldraw_colours)
    other_line = _lines()
    ldraw_of: dict[str, str] = {}
    size_of = {entry["id"]: entry.get("size_ldu") for entry in entries
               if entry.get("size_ldu")}
    a_prop: dict[str, bool] = {}
    for entry in entries:
        if entry.get("category") in NOT_A_PART:
            continue
        a_prop[entry["id"]] = entry.get("category") in A_PROP
    seen, _newest = _seen()
    match = _matcher(seen)
    for entry in entries:
        if entry["id"] not in a_prop:
            continue
        found = match(entry)
        # Another product line's brick is not an answer either, and
        # LDraw files Duplo train track under Train: "train" came back
        # led by two Duplo tracks at seventy times the base rate.
        if found is not None and found not in ldraw_of \
                and other_line.get(found) is None:
            ldraw_of[found] = entry["id"]

    # A castle mosaic or a castle bucket is not how a castle is built.
    models = _models()
    big = {r["set_num"]: r["name"] for r in _rows("sets")
           if r["num_parts"] and int(r["num_parts"]) >= REAL_MODEL
           and r["set_num"] in models}
    inventories = {r["id"]: r["set_num"] for r in _rows("inventories")
                   if r["version"] == "1" and r["set_num"] in big}
    per_set: dict[str, list] = {}
    for row in _rows("inventory_parts"):
        set_num = inventories.get(row["inventory_id"])
        if set_num is None or row["is_spare"] != "False":
            continue
        per_set.setdefault(set_num, []).append(
            (row["part_num"], int(row["color_id"]), int(row["quantity"])))

    words: dict[str, list[str]] = {}
    for set_num in per_set:
        for word in re.split(r"[^a-z0-9]+", big[set_num].lower()):
            if len(word) >= 3 and word not in NOT_A_KIND and not word.isdigit():
                words.setdefault(word, []).append(set_num)
    words = {w: s for w, s in words.items() if len(s) >= KIND_FLOOR}

    # What every kind does, to divide out of what one kind does.
    everywhere: collections.Counter = collections.Counter()
    colour_everywhere: collections.Counter = collections.Counter()
    all_pieces = 0
    for items in per_set.values():
        # Sets, not lots: a set with the 1 x 2 plate in four colours is
        # one set that uses it.  Counted by lot, the castle's "share" of
        # 1 x 2 plates came to 346%, and the 15% floor below was a floor
        # on lots.
        for part in {p for p, _c, _q in items}:
            everywhere[part] += 1
        for part, colour, quantity in items:
            colour_everywhere[colour] += quantity
            all_pieces += quantity
    sets_total = len(per_set)

    out: dict[str, dict] = {}
    for word, members in words.items():
        in_sets: collections.Counter = collections.Counter()
        colours: collections.Counter = collections.Counter()
        pieces = 0
        for set_num in members:
            for part in {p for p, _c, _q in per_set[set_num]}:
                in_sets[part] += 1
            for _p, colour, quantity in per_set[set_num]:
                colours[colour] += quantity
                pieces += quantity
        if not pieces:
            continue
        floor = max(3, int(len(members) * PART_FLOOR))
        ranked: list[tuple[float, str]] = []
        props: list[tuple[float, str]] = []
        for part, count in in_sets.items():
            if count < floor or part not in ldraw_of:
                continue
            base = everywhere[part] / sets_total
            if base <= 0:
                continue
            lift = round((count / len(members)) / base, 1)
            # A part no more common here than anywhere else says nothing
            # about the kind.  Without this the thinner kinds padded
            # their twelve out with ordinary plates: 68 entries across
            # the 367 kinds, every one of them true and useless.
            if lift <= 1.0:
                continue
            id_of = ldraw_of[part]
            (props if a_prop[id_of] else ranked).append((lift, id_of))
        ranked.sort(reverse=True)
        props.sort(reverse=True)
        tinted = []
        for colour, quantity in colours.items():
            code = codes.get(colour)
            if code is None or quantity < pieces * 0.01:
                continue
            base = colour_everywhere[colour] / all_pieces
            if base <= 0:
                continue
            lift = round((quantity / pieces) / base, 1)
            if lift <= 1.0:               # as above, for the palette
                continue
            tinted.append((lift, code))
        tinted.sort(reverse=True)
        if not ranked:
            continue
        # And what most of them use at all, which lift cannot say.  Lift
        # finds what makes a castle a castle; a castle of 1,895 parts also
        # has some 260 shapes, and most of them are ordinary — the 1 x 2
        # plate is in 80% of castle sets.  Measured on the best castle the
        # assistant had built: 24 of the 40 parts castle sets use most,
        # missing the 1 x 1 and 2 x 3 plates, both jumpers and both cheese
        # slopes, each in more than half of them.
        common = []
        # Ties by number: most_common() keeps them in the order the sets'
        # parts were counted, which is a set's, so every refresh shuffled
        # them and rewrote every kind (2026-10-22).
        for part, count in sorted(in_sets.items(), key=lambda pc: (-pc[1], pc[0])):
            if part not in ldraw_of or a_prop[ldraw_of[part]]:
                continue
            common.append([ldraw_of[part], round(100 * count / len(members))])
            if len(common) == COMMON:
                break
        # The one-off pieces, which is where nearly all of the gap to a
        # real set was: a set of 1,100 parts has some 85 shapes it uses
        # once or twice, and the best castle built here had 21.  Props
        # are kept here, unlike above: a goblet on a table is an accent.
        how_many: dict[str, list[int]] = {}
        for set_num in members:
            per_part: dict[str, int] = {}
            for p, _c, q in per_set[set_num]:
                per_part[p] = per_part.get(p, 0) + q
            for p, q in per_part.items():
                how_many.setdefault(p, []).append(q)
        accents = []
        for part, counts in sorted(how_many.items(),
                                   key=lambda kv: -len(kv[1])):
            if len(counts) < len(members) * ACCENT_SHARE:
                break
            if part not in ldraw_of or sorted(counts)[len(counts) // 2] > 2:
                continue
            size = size_of.get(ldraw_of[part])
            if size is None or (size[0] / 20) * (size[2] / 20) > ACCENT_AREA:
                continue
            accents.append([ldraw_of[part], round(100 * len(counts) / len(members))])
            if len(accents) == ACCENTS:
                break
        out[word] = {
            "sets": len(members),
            "parts": [[part, lift] for lift, part in ranked[:12]],
            "colors": [[code, lift] for lift, code in tinted[:6]],
            "common": common,
            "accents": accents,
        }
        if props:
            out[word]["props"] = [[part, lift] for lift, part in props[:5]]
    return {"source": "Rebrickable set inventories",
            "measured_over": sets_total, "kinds": out}


def elements(entries: list[dict], ldraw_colours: list[dict]) -> dict:
    """LDraw part and colour -> the LEGO element number you would order.

    A design is not orderable until each line of its parts list names a
    real element.  "Brick 2x4 in Bright Red" is a description; 300521 is
    the thing a warehouse picks.  Rebrickable's elements table carries
    them, keyed by their part number and colour.

    Returns {"pairs": {"<id>/<code>": "<element>"}, "also": {"<element>":
    "<id>/<code>"}, "counts": {...}}: "also" every other element of a pair,
    by which a search finds a part in its colour from the number a booklet
    prints (PartLibrary.part_of_element), and which a pair's first is not
    always (300123 and 300173 are both a blue 2 x 4).
    Only exact and corroborated matches go in: ordering the wrong brick
    is worse than ordering from a description, so a part whose number
    only matches after a mould suffix is dropped has to agree by name
    as well, exactly as availability() requires.
    """
    codes = colour_codes(ldraw_colours)
    rb_name = {r["part_num"]: r["name"] for r in _rows("parts")}

    ## Rebrickable spelling -> the LDraw entry it belongs to.
    exact: dict[str, dict] = {}
    loose: dict[str, dict] = {}
    whole: dict[str, dict] = {e["id"].lower(): e for e in entries}
    for entry in entries:
        if not _guessable(entry):
            continue
        low = entry["id"].lower()
        exact.setdefault(low, entry)
        exact.setdefault(low.lstrip("0") or low, entry)
        bare = _bare(low)
        if bare != low and bare not in loose:
            loose[bare] = entry

    # LDraw's own record of a part's Rebrickable number, "Rebrickable
    # 3626cpr2463" among its keywords: a print's, which its LDraw number
    # (3626cp7c) never matches, so the corner shop's printed heads and bricks
    # had no element number (sellerbook, 12-10). A record, not a guess, so a
    # print may have it; after every LDraw number, so a number that is
    # another part's own stays that part's.
    for entry in entries:
        if entry.get("moved_to") or entry.get("name", "")[:1] in ("~", "=") \
                or entry.get("category", "").startswith("Sticker"):
            continue
        for word in entry.get("keywords") or []:
            shop, _, number = str(word).strip().partition(" ")
            if shop.lower() == "rebrickable" and number and " " not in number:
                exact.setdefault(number.lower(), entry)

    # Which moulding a bare number means, according to LDraw rather than
    # according to the alphabet.  3023a and 3023b are both "Plate 1 x 2"
    # and both reduce to 3023, so the first one seen took the number and
    # every 3023 element went to 3023a — while every model in the repo
    # uses 3023b.  LDraw settles it: part 3023 is "~Moved to 3023b", so
    # the redirect names the current part and the guess becomes a fact.
    for entry in entries:
        target = entry.get("moved_to")
        if not target:
            continue
        current = whole.get(target.lower())
        if current is not None and _guessable(current):
            low = entry["id"].lower()
            loose[low] = current
            loose[low.lstrip("0") or low] = current

    pairs: dict[str, str] = {}
    also: dict[str, str] = {}
    how = {"exact": 0, "by mould variant": 0, "not a colour": 0,
           "no colour": 0, "no part": 0}
    for row in _rows("elements"):
        colour = int(row["color_id"] or -1)
        if colour in NOT_A_COLOUR:      # figures, stickers and gear
            how["not a colour"] += 1
            continue
        code = codes.get(colour)
        if code is None:
            how["no colour"] += 1
            continue
        entry = None
        route = "exact"
        for candidate in (row["part_num"], row["design_id"]):
            if not candidate:
                continue
            entry = exact.get(candidate.lower())
            if entry is not None:
                break
            guess = loose.get(candidate.lower())
            if guess is not None and _agrees(
                    guess.get("name", ""), rb_name.get(row["part_num"], "")):
                entry = guess
                route = "by mould variant"
                break
        if entry is None:
            how["no part"] += 1
            continue
        key = "%s/%d" % (entry["id"], code)
        if key not in pairs:
            pairs[key] = row["element_id"]
            how[route] += 1
        elif pairs[key] != row["element_id"]:
            also[row["element_id"]] = key
    return {"source": "Rebrickable elements", "counts": how, "pairs": pairs, "also": also}


def _matcher(rb_parts: Iterable[str]) -> Callable[[dict], str | None]:
    """An LDraw catalogue entry -> the Rebrickable part it is, or None.

    The one join between the two libraries.  Two readers want it — which
    colours a part was moulded in, and how many sets it is in — and two
    copies of a join drift apart, so it is built once here.

    Every spelling of a Rebrickable part that an LDraw id might use.  The
    loose index keeps the shortest candidate for each key, which is the
    undecorated base part when there is one; picking whichever row came
    first gave a printed tile some sibling print's colours.
    """
    other_line = _lines()
    _line_of = other_line.get
    rb_name = {r["part_num"]: r["name"] for r in _rows("parts")}
    direct: dict[str, str] = {}
    loose: dict[str, str] = {}
    for part in rb_parts:
        low = part.lower()
        direct.setdefault(low, part)
        direct.setdefault(low.lstrip("0") or low, part)
        if not PLAIN.match(low) or _line_of(part) is not None:
            continue
        key = _bare(part)
        if key not in loose or len(part) < len(loose[key]):
            loose[key] = part

    def match(entry: dict) -> str | None:
        if not _guessable(entry):
            return None
        low = entry["id"].lower()
        found = direct.get(low) or direct.get(low.lstrip("0") or low)
        if found is not None:
            return found
        guess = loose.get(_bare(entry["id"]))
        if guess and _agrees(entry.get("name", ""), rb_name.get(guess, "")):
            return guess
        return None

    return match


def usage(entries: list[dict]) -> dict:
    """How many catalogued sets each part is really in.

    Returns {ldraw id: sets}, and only for the parts that join, because
    a part with no entry is one nobody has data about rather than one
    nobody used.  Four fifths of the LDraw library is in that position,
    so an absence may never be read as "never used": this promotes the
    parts known to be staples and says nothing at all about the rest.

    Filling the gap with explicit zeros, so that a part Rebrickable
    knows and no set contains could be pushed down, was written and
    measured and taken out.  It moved 221 parts and changed no ranking.

    Why it is worth having: a search ranked by what a name looks like
    led "round brick 1 x 1" with 71075a, which is in seventeen sets,
    over 3062b, which is in four and a half thousand — and both are
    named like the ordinary thing.  A name cannot tell you that.  Thirty
    thousand set inventories can.

    Spare parts are left out and only the first version of each
    inventory is counted, the same way set_norms does it, so a set
    revised later is one set.
    """
    inventories = {r["id"]: r["set_num"] for r in _rows("inventories")
                   if r["version"] == "1"}
    in_sets: dict[str, set] = {}
    for row in _rows("inventory_parts"):
        set_num = inventories.get(row["inventory_id"])
        if set_num is None or row["is_spare"] != "False":
            continue
        in_sets.setdefault(row["part_num"], set()).add(set_num)
    counts = {part: len(sets) for part, sets in in_sets.items()}
    match = _matcher(counts)
    out: dict[str, int] = {}
    for entry in entries:
        found = match(entry)
        if found is not None:
            out[entry["id"]] = counts[found]
    # A redirect is not a dead end, for the same reason as in
    # availability: the target's count is exactly this part's count.
    for entry in entries:
        target = entry.get("moved_to")
        if target and target in out and entry["id"] not in out:
            out[entry["id"]] = out[target]
    return out


def availability(entries: list[dict], ldraw_colours: list[dict]) -> dict:
    """Join the two libraries.

    Returns {"recent_since": year, "parts": {ldraw id: {"colors": [...],
    "colors_recent": [...], "years": [first, last]}}, "counts": {...}}.
    Only matched parts appear; the rest are unknown and get no entry.
    """
    codes = colour_codes(ldraw_colours)
    seen, newest = _seen()
    recent_since = newest - RECENT_YEARS

    matched = _matcher(seen)
    parts: dict[str, dict] = {}
    how = {"matched": 0, "unknown": 0, "not a part": 0}
    for entry in entries:
        part_id = entry["id"]
        if not _guessable(entry):
            how["not a part"] += 1
            continue
        match = matched(entry)
        if match is None:
            how["unknown"] += 1
            continue

        ever: list[int] = []
        lately: list[int] = []
        first_year = 0
        last_year = 0
        unnamed = 0
        for rb_colour, (first, last) in seen[match].items():
            code = codes.get(rb_colour)
            if code is None:
                unnamed += 1
                continue
            ever.append(code)
            if last >= recent_since:
                lately.append(code)
            if first:
                first_year = min(first_year, first) if first_year else first
            last_year = max(last_year, last)
        if not ever:
            how["unknown"] += 1
            continue

        how["matched"] += 1
        made: dict[str, object] = {
            "colors": sorted(set(ever)),
            "colors_recent": sorted(set(lately)),
            "years": [first_year, last_year],
        }
        # A part made in a Rebrickable colour the join cannot name has a
        # list that is right as far as it goes and silent beyond, and
        # whoever reads it must not read a gap in it as proof the colour
        # was never made.  That was sixty-nine colours, Dark Purple among
        # them, and 49 of the 50 most used parts; with the join reading
        # LEGO's names and Rebrickable's ids it is sixty-one colours, all
        # HO, vintage, Clikits, Duplo-only and the like, and two of the
        # fifty.
        #
        # And a list from element numbers alone is short by nature: the
        # elements table is the parts somebody gave a LEGO number, not
        # every colour a part came in, and with no set inventory behind
        # it a missing colour is merely unrecorded.  Panel 30413 is listed
        # in four trans colours that way and is in real sets in grey.
        if unnamed or not last_year:
            made["colors_partial"] = True
        parts[part_id] = made

    # A redirect is not a dead end.  "43722" is the wedge plate 2x3 right,
    # renamed to "43722a" when a second moulding appeared, and the AI will
    # write either number.  The target's colours are exactly right for it,
    # and following the pointer is not a guess.
    for entry in entries:
        target = entry.get("moved_to")
        if target and target in parts and entry["id"] not in parts:
            parts[entry["id"]] = parts[target]
            how["redirect"] = how.get("redirect", 0) + 1

    how["partial"] = sum(1 for m in parts.values() if m.get("colors_partial"))
    return {
        "source": "Rebrickable set inventories",
        "recent_since": recent_since,
        "colours_mapped": len(codes),
        "counts": how,
        "parts": parts,
    }
