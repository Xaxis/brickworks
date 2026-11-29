#!/usr/bin/env python3
"""Rewrite catalogue.json and colors.json without rebuilding geometry.

The meshes are the expensive part of a build and they only change when
the geometry does. Metadata — names, categories, redirects, colour
finishes — changes far more often, and re-voxelising 24,731 parts to
correct a field is forty-five minutes spent to move some strings.

This reads the existing catalogue for the mesh hashes and per-part
geometry facts, and refreshes everything that comes from the library
headers and LDConfig around them. Then the knowledge made from the same
Rebrickable tables and the catalogue (KNOWLEDGE: the figure parts real
sets carry, the sizes of real models), so neither falls a refresh behind;
it fails, saying which and why, when either cannot be made.

    tools/refresh_catalogue.py            both, then the knowledge
    tools/refresh_catalogue.py --colours  colors.json alone
    tools/refresh_catalogue.py --dry-run  all of it in a scratch folder: says
                                          what would change, writes nothing

It writes the checkout it is run in (tree_of), whichever copy of the
script runs. Its assets/generated may be a link, as a staging tree links
a private catalogue; a file in it that is a link out of it is refused
before anything is written (tools/checkout.py). Run in a tree whose
catalogue was a private copy, the refresh went through that copy's
elements.json, a link back into the shared catalogue, and wrote the
shared one (2026-11-07).
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from bricklink_colours import NUMBERS as BRICKLINK  # noqa: E402
from checkout import Outside, inside, tree_of  # noqa: E402,F401
from ldraw.colors import Palette          # noqa: E402
from ldraw.library import Library         # noqa: E402

# The catalogue a refresh writes, in the checkout it is run in, as the
# files it writes there.
WRITES = ("catalogue.json", "colors.json", "elements.json")
# Made after the catalogue from the same tables (figs217): the tool, the
# file it writes into the checkout's assets/knowledge, and the list in it
# that is never empty.
KNOWLEDGE = (("minifig_sets.py", "minifig_sets.json", "parts"),
             ("set_sizes.py", "set_sizes.json", "models"))


class Behind(Exception):
    """A knowledge file the refresh could not make again: said, and the one
    from before kept."""


def main() -> int:
    tree = tree_of(Path.cwd())
    generated, ldraw = tree / "assets" / "generated", tree / "vendor" / "ldraw"
    try:
        for name in WRITES:
            inside(generated / name)
    except Outside as outside:
        print(f"refresh_catalogue FAILED, nothing written: {outside}", file=sys.stderr)
        return 1
    if "--colours" in sys.argv[1:]:
        # colors.json alone: the palette and its cross-references, which
        # change without the catalogue having to be read and rewritten.
        print(write_colors(generated, Palette.from_file(ldraw / "LDConfig.ldr"))[1])
        return 0
    path = generated / "catalogue.json"
    if not path.exists():
        print(f"no catalogue at {path} — run tools/build_meshes.py first")
        return 1

    document = json.loads(path.read_text())
    if "--dry-run" in sys.argv[1:]:
        return dry_run(document, tree)
    print(f"refresh_catalogue: the catalogue in {generated}")
    for line in refresh(document, generated, ldraw):
        print(line)
    path.write_text(json.dumps(document, separators=(",", ":")))
    try:
        for line in knowledge(generated, tree / "assets" / "knowledge"):
            print(line)
    except Behind as behind:
        print(f"refresh_catalogue FAILED: {behind}", file=sys.stderr)
        return 1
    return 0


def dry_run(document: dict, tree: Path) -> int:
    """The whole refresh, the knowledge too, into a scratch folder: says what
    each would change in ``tree``, writes nothing there."""
    generated, known = tree / "assets" / "generated", tree / "assets" / "knowledge"
    with tempfile.TemporaryDirectory(prefix="refresh_catalogue.") as scratch:
        out = Path(scratch)
        for line in refresh(document, out, tree / "vendor" / "ldraw"):
            print(line)
        (out / "catalogue.json").write_text(json.dumps(document, separators=(",", ":")))
        try:
            for line in knowledge(out, out):
                print(line)
        except Behind as behind:
            print(f"refresh_catalogue FAILED: {behind}", file=sys.stderr)
            return 1
        for name, here in [(name, generated) for name in WRITES] + [
                (name, known) for _tool, name, _listed in KNOWLEDGE]:
            made, had = out / name, here / name
            if not made.exists():
                continue
            same = had.exists() and had.read_bytes() == made.read_bytes()
            if not same and had.exists() and name == "catalogue.json":
                # Its time is always new: the same but for that is unchanged.
                same = ({**json.loads(had.read_text()), "generated": 0}
                        == {**json.loads(made.read_text()), "generated": 0})
            print(f"{name}: " + ("unchanged" if same else "would change, "
                  f"{had.stat().st_size if had.exists() else 0:,} -> {made.stat().st_size:,} bytes"))
    print("dry run: nothing written")
    return 0


def knowledge(generated: Path, out: Path, tools: Path = ROOT / "tools") -> list[str]:
    """Make each of KNOWLEDGE again, from the catalogue and colours in
    ``generated``, into ``out``: each tool writes beside its file and the
    file is replaced only when the tool succeeded with something in its
    list. Every one runs; then those that did not are raised as Behind,
    each named with why, the file from before kept. Returns what each said."""
    said: list[str] = []
    failed: list[str] = []
    for tool, name, listed in KNOWLEDGE:
        target = out / name
        made = target.with_name(name + ".new")
        run = subprocess.run([sys.executable, str(tools / tool), "--generated", str(generated),
                              "--out", str(made)], capture_output=True, text=True)
        why = ""
        if run.returncode != 0:
            why = f"exited {run.returncode}: " + (run.stderr.strip().splitlines() or ["(nothing said)"])[-1]
        else:
            try:
                kept = json.loads(made.read_text())
            except (OSError, ValueError) as unreadable:
                kept, why = {}, f"wrote no readable {name} ({unreadable})"
            if not why and not kept.get(listed):
                why = f"wrote {name} with no {listed}"
        if why:
            made.unlink(missing_ok=True)
            failed.append(f"tools/{tool} {why}, so {name} is the one from before this refresh")
            continue
        made.replace(target)
        said.append(f"{name}: " + (run.stdout.strip().splitlines() or ["made"])[-1]
                    .replace(str(made), str(target)))
    # Every set's parts at once (What can I build?) are counted through the
    # catalogue's moves and the parts it has, so a folder that keeps them
    # has them counted again, or a month's new numbers rank no set.
    if (generated / "sets" / "all_sets.bin").exists():
        run = subprocess.run([sys.executable, str(tools / "collection_data.py"), "--index",
                              "--generated", str(generated)], capture_output=True, text=True)
        if run.returncode != 0:
            failed.append(f"tools/collection_data.py --index exited {run.returncode}: "
                          + (run.stderr.strip().splitlines() or ["(nothing said)"])[-1]
                          + ", so all_sets.bin is the one from before this refresh")
        else:
            said.append((run.stdout.strip().splitlines() or ["all_sets.bin made"])[-1].strip())
    if failed:
        raise Behind("; ".join(failed))
    return said


def refresh(document: dict, out: Path, ldraw: Path) -> list[str]:
    """Everything above the geometry, refreshed in ``document``: its
    headers from the library in ``ldraw``, and the Rebrickable joins.
    Writes colors.json and elements.json into ``out``, leaves writing the
    catalogue to the caller (tools/update_parts.py writes it atomically),
    and returns the lines saying what changed."""
    changed, redirects = refresh_headers(document, Library(ldraw))

    colors, joined = write_colors(out, Palette.from_file(ldraw / "LDConfig.ldr"))

    made = _availability(document, colors)
    ordered = _elements(document, colors, out)
    normal = _set_norms(document)
    used = _usage(document)
    builds = _kinds(document, colors)

    document["generated"] = int(time.time())

    from collections import Counter
    buckets = Counter(c["finish"] for c in colors)
    return [f"catalogue: {len(document['parts']):,} parts, {changed:,} updated, "
            f"{redirects:,} redirects marked",
            f"colours: {len(colors)} — " +
            ", ".join(f"{k} {v}" for k, v in buckets.most_common()),
            joined, made, ordered, normal, used, builds]


def refresh_headers(document: dict, library: Library) -> tuple[int, int]:
    """Re-read what each part's header says: its name, keywords,
    category, kind and redirect, and the colour a redirect gives its part.

    Keywords too, which build_meshes.py alone used to write: a fix to
    how headers are read reached the names and left "ThÃ©oden" in the
    keywords search reads.

    Returns how many entries changed and how many are redirects.
    """
    changed = 0
    redirects = 0
    for entry in document["parts"]:
        ldfile = library.get(entry["id"] + ".dat")
        if ldfile is None:
            continue
        before = dict(entry)
        entry["name"] = ldfile.description
        entry["category"] = ldfile.category
        entry["kind"] = ldfile.part_type or "Part"
        entry["keywords"] = ldfile.keywords[:12]   # as build_meshes.py keeps them
        entry["moved_to"] = ldfile.moved_to
        # The colour a stub draws its part in, where it gives one.
        if ldfile.moved_colour is None:
            entry.pop("moved_colour", None)
        else:
            entry["moved_colour"] = ldfile.moved_colour
        if ldfile.moved_to:
            redirects += 1
        if entry != before:
            changed += 1
    return changed, redirects


def write_colors(out: Path, palette: Palette) -> tuple[list[dict], str]:
    """Write colors.json: the palette, and what Rebrickable knows of each.

    The only writer of the file — tools/build_meshes.py calls this too —
    because two copies of it had already drifted to the point where
    neither filled the cross-references the palette had fields for.

    Every colour carries LDraw's code, name, values and finish, its
    LDConfig group, and LEGO's own numbers and name where LDConfig gives
    them.  The ones the Rebrickable join reaches also carry
    rebrickable_id and rebrickable_name, the years they were in sets,
    how many sets, and whether they are current.  The ones
    tools/bricklink_colours.py has a number for carry it as bricklink,
    which a BrickLink wanted list is written in; the rest have none, and
    a guessed one would order the wrong colour.

    Returns the entries and a line saying what the joins reached.
    """
    path = inside(out / "colors.json")
    colors = palette.entries()
    said = "colour join: skipped"
    try:
        import rebrickable
        facts = rebrickable.colour_facts(colors)
    except (ImportError, FileNotFoundError) as missing:
        facts = {}
        said = f"colour join: skipped ({missing})"
    for entry in colors:
        entry.update(facts.get(entry["code"], {}))
        if entry["code"] in BRICKLINK:
            entry["bricklink"] = BRICKLINK[entry["code"]]
    if facts:
        current = sum(1 for f in facts.values() if f.get("current"))
        said = ("colour join: %d LDraw colours have a Rebrickable colour, "
                "%d of them current, %d have a LEGO number"
                % (len(facts), current,
                   sum(1 for e in colors if e.get("lego_ids"))))
    said += ", %d a BrickLink number" % sum(1 for e in colors if "bricklink" in e)
    path.write_text(json.dumps(colors, separators=(",", ":")))
    return colors, said


def _usage(document: dict) -> str:
    """Write onto each part how many real sets it is in.

    One integer per part, and only for the parts that join, because a
    part with no number is one nobody has data about.  It is what lets
    search prefer the part a designer would actually reach for over the
    one whose name happens to read plainest: "round brick 1 x 1" led
    with 71075a, which is in seventeen sets, over 3062b, which is in
    four and a half thousand.
    """
    entries = document["parts"]
    for entry in entries:                 # never leave a stale answer behind
        entry.pop("in_sets", None)
    try:
        import rebrickable
    except ImportError:
        return "usage: skipped (tools/rebrickable.py missing)"
    try:
        counts = rebrickable.usage(entries)
    except FileNotFoundError as missing:
        return f"usage: skipped ({missing})"
    for entry in entries:
        found = counts.get(entry["id"])
        if found:
            entry["in_sets"] = found
    ranked = sorted(counts.items(), key=lambda kv: -kv[1])[:3]
    return ("usage: %d parts of %d with a set count, led by %s"
            % (len(counts), len(entries),
               ", ".join("%s in %d" % (p, n) for p, n in ranked)))


def _kinds(document: dict, colors: list[dict]) -> str:
    """Record what real sets of each kind are built from.

    86 KB for 267 kinds, which is worth the room: it is the only thing
    in the catalogue that knows a castle is arches in tan and a fire
    station is trans-blue and taps.
    """
    document.pop("kinds", None)
    try:
        import rebrickable
    except ImportError:
        return "kinds: skipped (tools/rebrickable.py missing)"
    try:
        made = rebrickable.kinds(document["parts"], colors)
    except FileNotFoundError as missing:
        return f"kinds: skipped ({missing})"
    document["kinds"] = made
    biggest = max(made["kinds"].items(), key=lambda kv: kv[1]["sets"],
                  default=("none", {"sets": 0}))
    return ("kinds: %d kinds of set over %d real models, commonest %r in "
            "%d sets" % (len(made["kinds"]), made["measured_over"],
                         biggest[0], biggest[1]["sets"]))


def _set_norms(document: dict) -> str:
    """Record what a real set of each size is made of.

    Small enough to live in the catalogue header — five bands of a dozen
    numbers — and it has to travel with the app, because the question it
    answers is asked while designing.
    """
    document.pop("set_norms", None)
    try:
        import rebrickable
    except ImportError:
        return "set norms: skipped (tools/rebrickable.py missing)"
    try:
        norms = rebrickable.set_norms(document["parts"])
    except FileNotFoundError as missing:
        return f"set norms: skipped ({missing})"
    document["set_norms"] = norms
    bands = norms["bands"]
    counted = sum(band["sets"] for band in bands)
    middle = bands[len(bands) // 2] if bands else {}
    return ("set norms: %d bands over %d real sets — one of %d-%d parts has "
            "%d lots, %d shapes, at most %d of any one part"
            % (len(bands), counted, middle.get("from", 0), middle.get("to", 0),
               middle.get("lots", 0), middle.get("shapes", 0),
               middle.get("most_of_one", 0)))


def _elements(document: dict, colors: list[dict], out: Path) -> str:
    """Write the part-and-colour to LEGO element number index.

    Kept out of the catalogue and in its own file: it is 0.8 MB that only
    a parts list needs, and the catalogue is loaded at start-up by
    everything.
    """
    path = inside(out / "elements.json")
    try:
        import rebrickable
    except ImportError:
        return "elements: skipped (tools/rebrickable.py missing)"
    try:
        found = rebrickable.elements(document["parts"], colors)
    except FileNotFoundError as missing:
        return f"elements: skipped ({missing})"
    path.write_text(json.dumps(found, separators=(",", ":")))
    counts = found["counts"]
    return ("elements: %d part-and-colour pairs over %d parts, %d by mould "
            "variant, %d more elements of a pair, %.1f MB"
            % (len(found["pairs"]),
               len({key.split("/")[0] for key in found["pairs"]}),
               counts["by mould variant"], len(found["also"]),
               path.stat().st_size / 1e6))


def _availability(document: dict, colors: list[dict]) -> str:
    """Write onto each part the colours it was really made in.

    Optional on purpose.  A clone that has not run tools/fetch_data.sh
    still gets a working catalogue; it just cannot say what is buyable,
    and every reader treats a missing list as "no idea" rather than as
    "never made".
    """
    entries = document["parts"]
    document.pop("availability", None)
    for entry in entries:                 # never leave a stale answer behind
        for field in ("colors", "colors_recent", "colors_partial", "years"):
            entry.pop(field, None)
    try:
        import rebrickable
    except ImportError:
        return "availability: skipped (tools/rebrickable.py missing)"
    try:
        made = rebrickable.availability(entries, colors)
    except FileNotFoundError as missing:
        return f"availability: skipped ({missing})"

    for entry in entries:
        entry.update(made["parts"].get(entry["id"], {}))
    document["availability"] = {
        "source": made["source"],
        "recent_since": made["recent_since"],
        "colours_mapped": made["colours_mapped"],
    }
    counts = made["counts"]
    known = len(made["parts"])
    return ("availability: %d parts of %d with a colour list (%d of those "
            "partial), %d colours named, recent means %d or later"
            % (known, known + counts["unknown"], counts["partial"],
               made["colours_mapped"], made["recent_since"]))


if __name__ == "__main__":
    raise SystemExit(main())
