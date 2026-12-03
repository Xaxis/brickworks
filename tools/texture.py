#!/usr/bin/env python3
"""What a model is made of, against a real set of its size.

    tools/texture.py model.ldr
    tools/texture.py model.ldr --brief "a medieval castle with a gatehouse"

Parts, different shapes, colours, part-and-colour lots and the commonest
piece, beside what a real LEGO set with that many parts has: the median,
and the fifth or ninety-fifth percentile the app's own advice fires on.
With a brief, also how many of the parts real sets of its kind reach for
the model uses.

This is how a design run is judged — rerun a brief and count the model,
never read the diff — and it was being counted by hand.  Two things went
wrong doing that: a model read before the run ended (``--out`` is
rewritten on every build), and a lookup against the catalogue that
resolved nothing and reported zero shaped parts in a model with 64.  So
this says when it cannot resolve something, rather than counting it.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

import probe_watch
from ldraw.parser import read_text
from rebrickable import BIG_PIECE, piece_size

ROOT = Path(__file__).resolve().parent.parent
CATALOGUE = ROOT / "assets" / "generated" / "catalogue.json"
BRIEF_KINDS = "src/dev/brief_kinds.gd"


def read_ldr(path: Path) -> list[tuple[str, int]]:
    """(part id, colour code) for every part line, in an .ldr or an .mpd.

    A design in assemblies is a multi-part document: the model's own
    lines refer to its sub-models by file name, and those references are
    not parts.  Counted as parts they read as five unknown shapes and
    inflated a cruiser's 49 to 54.
    """
    text = read_text(path).splitlines()
    files = {" ".join(line.split()[2:]).lower()
             for line in text if line.split()[:2] == ["0", "FILE"]}
    parts = []
    for line in text:
        bits = line.split()
        if len(bits) >= 15 and bits[0] == "1":
            name = " ".join(bits[14:]).lower()
            if name in files:
                continue
            parts.append((name.removesuffix(".dat"), int(bits[1])))
    return parts


def without_figures(parts: list[tuple[str, int]], by_id: dict) -> list[tuple[str, int]]:
    """The parts a set's own inventory would count: not a minifigure's body
    or what it wears.  Rebrickable keeps those in each figure's inventory
    (12,423 heads there against 2,851 in sets'), and the norms are taken
    from sets', so a castle with a dozen guards is not richer for them.
    What a figure holds is a set part and stays.  Minifig.is_body_part in
    the app is the same rule."""
    def body(part: str) -> bool:
        category = by_id.get(part, {}).get("category", "")
        return category.startswith("Minifig") and category != "Minifig Accessory"
    return [(p, c) for p, c in parts if not body(p)]


def kinds_for(brief: str) -> list[str]:
    """The kinds of set a brief names, what it is first first: the app's own
    reading of it (PartLibrary.kinds_for), asked of Godot by
    src/dev/brief_kinds.gd.  This kept a Python copy of the rule, and it
    missed both of a day's fixes to it: "speedboat" and "speed boat" were
    still the speed kind here, high-speed trains, after the app read each
    as a boat (race244)."""
    subprocess.run([str(ROOT / "tools" / "fresh_import.sh")], cwd=ROOT, check=True,
                   stdout=subprocess.DEVNULL)
    with tempfile.TemporaryDirectory() as scratch:
        out = Path(scratch) / "kinds.json"
        env = dict(os.environ, XDG_DATA_HOME=str(Path(scratch) / "data"))
        # One brief's kinds, in seconds: the watchdog (tools/probe_watch.py) says a hang in
        # its words before the timeout under it would end it without any.
        done = subprocess.run([*probe_watch.command("texture.py: brief_kinds.gd", 120, 240),
                               "godot", "--headless", "--path", str(ROOT), "--script",
                               BRIEF_KINDS, "--", f"--out={out}", brief],
                              cwd=ROOT, env=env, capture_output=True, text=True, timeout=300)
        # Godot exits 0 when the script fails to load, so the file says.
        if done.returncode != 0 or not out.exists():
            raise SystemExit(f"texture: the app did not read the brief's kinds "
                             f"(exit {done.returncode}):\n{done.stdout[-2000:]}{done.stderr[-2000:]}")
        return json.loads(out.read_text())[brief]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("model", type=Path)
    parser.add_argument("--brief", default="")
    args = parser.parse_args()

    parts = read_ldr(args.model)
    if not parts:
        print(f"{args.model}: no parts in it", file=sys.stderr)
        return 1
    catalogue = json.loads(CATALOGUE.read_text())
    known = {entry["id"] for entry in catalogue["parts"]}
    unknown = sorted({p for p, _ in parts if p not in known})
    by_id = {entry["id"]: entry for entry in catalogue["parts"]}
    figures = len(parts)
    parts = without_figures(parts, by_id)
    figures -= len(parts)
    if not parts:
        print(f"{args.model}: nothing in it but minifigures", file=sys.stderr)
        return 1

    count = Counter(p for p, _ in parts)
    commonest, most = count.most_common(1)[0]
    accents = sum(1 for n in count.values() if n <= 2)
    by_colour = sorted(Counter(c for _, c in parts).values(), reverse=True)
    main = round(100 * by_colour[0] / len(parts))
    top_two = round(100 * sum(by_colour[:2]) / len(parts))
    colours = {c for _, c in parts}
    lots = set(parts)
    sizes = [piece_size(by_id[p]) for p, _ in parts if p in by_id]
    sizes = [size for size in sizes if size is not None]
    big = round(100 * sum(1 for size in sizes if size >= BIG_PIECE)
                / max(1, len(sizes)))
    print(f"{args.model.name}: {len(parts)} parts, {len(count)} shapes, "
          f"{len(colours)} colours, {len(lots)} lots, {most} of {commonest}, "
          f"{accents} shapes used once or twice, {main}% its main colour "
          f"({top_two}% in two), {big}% of its pieces as big as a 2x4 "
          f"brick")
    if figures:
        print(f"  and {figures} parts of minifigures, not counted: a set's "
              f"inventory keeps its figures apart")
    if unknown:
        print(f"  {len(unknown)} shapes are not in the catalogue, so nothing "
              f"below knows them: {', '.join(unknown[:8])}")

    band = next((b for b in catalogue["set_norms"]["bands"]
                 if b["from"] <= len(parts) < b["to"]), None)
    if band is None:
        print("  no real sets of this size to compare with")
    else:
        print(f"  a real set of {len(parts)} parts, over {band['sets']}: "
              f"{band['shapes']} shapes (thin below {band['shapes_thin']}), "
              f"{band['colours']} colours, {band['lots']} lots, "
              f"{band['most_of_one']} of one (high above "
              f"{band['most_of_one_high']}), {band.get('accents', '?')} "
              f"used once or twice, {band.get('main_colour', '?')}% its main "
              f"colour (high above {band.get('main_colour_high', '?')}%), "
              f"{band.get('big', '?')}% as big as a 2x4 brick (high above "
              f"{band.get('big_high', '?')}%)")

    if args.brief:
        kinds = catalogue["kinds"]["kinds"]
        named = kinds_for(args.brief)
        if not named:
            print("  the brief names no kind of set")
        wanted: dict[str, None] = {}
        palette: dict[int, None] = {}
        for kind in named:
            for part, _lift in kinds[kind]["parts"]:
                wanted.setdefault(part)
            for code, _lift in kinds[kind]["colors"]:
                palette.setdefault(code)
        if wanted:
            used = [p for p in wanted if p in count]
            print(f"  {' and '.join(named)} parts: {len(used)} of "
                  f"{len(wanted)} used — {', '.join(used) or 'none'}")
            print(f"  {' and '.join(named)} colours: "
                  f"{len([c for c in palette if c in colours])} of "
                  f"{len(palette)} used")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
