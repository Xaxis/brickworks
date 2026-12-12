#!/usr/bin/env python3
"""Split the web export's pack, so the start waits only for the code.

    python3 tools/web/pck_split.py build/web

A first visit waited for one pack of 8.4 MB (brotli) before the engine
said a word, and most of it was not code: the parts' catalogue, the
models, LDraw's primitives and Studio's light. The scripts, compiled for
four seconds on the page's thread once the pack is in, could have been
compiling while the rest came (webload, 2026-10-30). So the pack Godot
exports is cut in four, by path:

  index.pck             the code the first screen compiles and what it is
                        drawn with (its scripts, shaders, scenes, icons), the
                        tables read as their classes load and the order the
                        main loop compiles it in: what the
                        engine waits for.
  index.data.pck        what the start reads once the scripts are made: the
                        catalogue and the rest of assets/web/, the models and
                        LDraw's tables (assets/ldraw/, not p/); the booklet's
                        fonts; and the scripts the first screen does not
                        compile (tools/web/start_closure.py: Later's classes
                        and what only they name). Fetched as the engine
                        starts (src/boot/shell.html) and mounted by the app
                        before its catalogue (WebPacks), before any of those
                        scripts is asked for.
  index.primitives.bin  LDraw's primitives (assets/ldraw/p/), as a bundle of
                        files: fetched the first time a part is built from
                        LDraw's text (PartForge, CustomParts).
  index.hdri.bin        Studio's photographed light, each panorama's imported
                        texture as a bundle of files: fetched the first time
                        Studio lights a picture by one (StudioRender).
  index.code.bin        the scripts no first visit runs before its Welcome
                        (start_closure.late_code: the assistant, the
                        booklet's makers, Render, prints, Brickify...), each
                        file under its own path: fetched after the data pack
                        and written where res:// finds a file the packs do
                        not have (the engine's files, at /), which the start
                        does not wait for (speed1, 2026-12-11). And the data
                        no first visit reads before its Welcome
                        (AFTER_THE_START: the elements to order, speed4).
  index.fonts.bin    the booklet's type (assets/fonts/), each face as
                        Godot imported it: fetched the first time a booklet's
                        PDF or pages are made (BookletPdf, BookletPng).
  index.<code>.bin      one language's words (locale/<code>.po: de, fr, es),
                        under its own path: fetched by the page as the
                        engine's files come only for a visitor whose address
                        or site names that language, and written where
                        res:// finds what no pack has before the engine
                        starts, so the first frame is in it; another is
                        fetched when Settings chooses it (WebPacks.words).
                        0.19 MB each that an English visitor waited for in
                        the engine's pack (speed3, 2026-12-11).

The three bundles are files, not packs, so nothing is mounted while the app
runs: a pack mounted then changes the engine's table of files while a
worker may be opening one. Their format is index.parts.bin's (web_pack.py):
"BWP1", the count, each file's name and size, then the files.

A file Godot imported (.godot/imported/) goes where its source does, as
its .import says: the .import and what it points at, together. A script
goes as its tokens (.gdc) and the .remap that points res:// at them.

The scripts the first screen does not compile were 1.6 of the code pack's
3.9 MB (brotli), which a first visit waited for before the engine said a
word: on broadband, 0.66 s of network before the compile could begin. The
data pack they join is fetched while the scripts compile, and came 2 s
before them on the box (webstart2, 2026-11-05).

The packs keep Godot's own format (version 4): its header, each file at a
16-byte boundary after it, offsets from the first file, and the directory
of paths, offsets, sizes, MD5s and flags at the end. Every file the export
put in the pack is in exactly one of the five, byte for byte; the split
fails rather than drop or double one. index.html's size for index.pck,
which the engine's progress counts against, is made the code pack's.
"""

from __future__ import annotations

import json
import os
import re
import struct
import sys

MAGIC = b"GDPC"
ALIGN = 16
BUNDLE_MAGIC = b"BWP1"

DATA = "index.data.pck"
PRIMITIVES = "index.primitives.bin"
HDRI = "index.hdri.bin"
FONTS = "index.fonts.bin"
CODE = "index.code.bin"
# A language's words (Language), each in a file of its own: index.de.bin.
WORDS = re.compile(r"locale/([a-z]{2})\.po")


def words_file(code: str) -> str:
    return f"index.{code}.bin"


class Entry:
    def __init__(self, raw_path: bytes, offset: int, size: int, md5: bytes, flags: int):
        self.raw_path = raw_path          # as stored: zero-padded to 4 bytes
        self.path = raw_path.rstrip(b"\0").decode()
        self.offset = offset
        self.size = size
        self.md5 = md5
        self.flags = flags


def read_pack(path: str) -> tuple[bytes, bytes, list[Entry]]:
    """The pack's header (up to its first file), its bytes, and its files."""
    data = open(path, "rb").read()
    if data[:4] != MAGIC:
        sys.exit(f"pck_split: {path} is not a Godot pack")
    version, = struct.unpack_from("<I", data, 4)
    if version < 3:
        sys.exit(f"pck_split: {path} is pack format {version}; this reads 3 and later")
    flags, = struct.unpack_from("<I", data, 20)
    if flags & 1:
        sys.exit("pck_split: the pack's directory is encrypted")
    if not flags & 2:
        sys.exit("pck_split: the pack's offsets are not from its first file")
    base, directory = struct.unpack_from("<QQ", data, 24)
    at = directory
    count, = struct.unpack_from("<I", data, at)
    at += 4
    entries = []
    for _ in range(count):
        length, = struct.unpack_from("<I", data, at)
        at += 4
        raw = data[at:at + length]
        at += length
        offset, size = struct.unpack_from("<QQ", data, at)
        md5 = data[at + 16:at + 32]
        at += 32
        file_flags, = struct.unpack_from("<I", data, at)
        at += 4
        if file_flags & 1:
            sys.exit(f"pck_split: {raw.rstrip(bytes(1)).decode()} is encrypted")
        entries.append(Entry(raw, offset, size, md5, file_flags))
    if at != len(data):
        sys.exit(f"pck_split: {len(data) - at} bytes after the pack's directory")
    return data[:base], data, entries


def body(data: bytes, base: int, entry: Entry) -> bytes:
    return data[base + entry.offset:base + entry.offset + entry.size]


def write_pack(path: str, header: bytes, data: bytes, entries: list[Entry]) -> None:
    """A pack of [entries], in the order they were, with [header]'s format."""
    base = len(header)
    out = bytearray(header)
    placed = []
    for entry in sorted(entries, key=lambda e: e.offset):
        out += bytes(-len(out) % ALIGN)
        placed.append((entry, len(out) - base))
        out += body(data, base, entry)
    out += bytes(-len(out) % ALIGN)
    struct.pack_into("<Q", out, 32, len(out))
    out += struct.pack("<I", len(placed))
    for entry, offset in placed:
        out += struct.pack("<I", len(entry.raw_path)) + entry.raw_path
        out += struct.pack("<QQ", offset, entry.size) + entry.md5 + struct.pack("<I", entry.flags)
    with open(path, "wb") as f:
        f.write(out)


def write_bundle(path: str, files: list[tuple[str, bytes]]) -> None:
    """index.parts.bin's format: "BWP1", the count, names and sizes, files."""
    with open(path, "wb") as f:
        f.write(BUNDLE_MAGIC + struct.pack("<I", len(files)))
        for name, content in files:
            encoded = name.encode("ascii")
            f.write(struct.pack("<H", len(encoded)) + encoded + struct.pack("<I", len(content)))
        for _, content in files:
            f.write(content)


# Tables read as their classes load, which is while the scripts are made,
# before the data pack is mounted (Mechanism._table, KnownFits._table,
# TrackSnap._table): in the data pack they would read as nothing, for good.
# 18 KB over the wire, so they stay with the code.
AT_CLASS_LOAD = {"assets/ldraw/gears.json", "assets/ldraw/known_fits.json",
                 "assets/ldraw/track_ends.json",
                 # And the order the main loop compiles the first screen in,
                 # read before any of it (BrickworksLoop.FIRST_ORDER).
                 "assets/web/first_order.txt"}

# Data no first visit reads before its Welcome, which comes with the late
# code (index.code.bin) rather than in the data pack the start waits for:
# the element to order for each part and colour, 0.45 MB brotli of the data
# pack's 3.26 (speed4, 2026-12-12). PartLibrary.elements_here says whether it
# has come; a parts list made before then (Inventory.Lot) asks for its numbers
# when they are read, and anything else that wants them waits for the code
# (PartLibrary._read_elements, WebPacks.code_for). And the catalogue's kinds
# of build, which only the assistant reads, and it is late code: 0.12 MB of
# catalogue.bin (PartLibrary.KINDS, speed5).
AFTER_THE_START = {"assets/web/elements.json", "assets/web/kinds.bin"}


def where(path: str, later: frozenset[str] = frozenset(), first: frozenset[str] = frozenset(),
          code: frozenset[str] = frozenset()) -> str:
    """Which file a file of the pack goes in, by its own path or, for
    what Godot imported, its source's (imported_from). [later]: the scripts
    the first screen does not compile, as src/....gd. [first]: the files
    besides scripts that the first screen's scripts preload (start_closure
    first_reads), as ui/....tres. [code]: those of [later] no first visit
    runs before its Welcome (start_closure.late_code)."""
    if path in AT_CLASS_LOAD:
        return "index.pck"
    words = WORDS.fullmatch(path)
    if words:
        return words_file(words.group(1))
    if script_of(path) in code or path in AFTER_THE_START:
        return CODE
    if script_of(path) in later:
        return DATA
    if path.startswith("assets/ldraw/p/"):
        return PRIMITIVES
    if path.startswith("assets/hdri/"):
        return HDRI
    # The booklet's type is read when a PDF or its pages are made, long
    # after the start, if ever (BookletPdf, BookletPng): 1.1 MB of faces
    # that do not compress, Noto Emoji 0.6 of it, which the start waited for
    # in the data pack (5.06 MB sent grew to 5.93 with the emoji, webstart9).
    if path.startswith("assets/fonts/"):
        return FONTS
    if path.startswith(("assets/web/", "assets/ldraw/", "models/")):
        return DATA
    # The design system's component scenes (ui/components/) wait for no one
    # unless the first screen preloads one; their scripts go as every
    # script does, by whether the first screen compiles them (later). Its
    # themes and type (ui/theme/) stay with the engine: the studio's frame
    # draws the first screen with them (StudioLook preloads the dark theme),
    # and in the data pack the preload found no file, so the frame's scripts
    # failed to compile on the web (simpleshell, 12-06: "Preload file
    # res://ui/theme/brickworks_dark.tres does not exist").
    if path.startswith("ui/components/") and not script_of(path) and "res://" + path not in first:
        return DATA
    return "index.pck"


def script_of(path: str) -> str:
    """The script a file of the pack is, as src/....gd: its tokens (.gdc),
    the .remap that points res:// at them, or its text."""
    for ending, cut in ((".gdc", 4), (".gd.remap", 6), (".gd", 0)):
        if path.endswith(ending):
            return path[:len(path) - cut] + (".gd" if ending == ".gdc" else "")
    return ""


def later_scripts() -> frozenset[str]:
    """The app's scripts the first screen does not compile (start_closure),
    as the pack names them."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import start_closure
    try:
        out = frozenset(path.removeprefix("res://") for path in start_closure.outside())
    except ValueError as error:
        sys.exit(f"pck_split: could not tell which scripts the first screen compiles: {error}")
    if not out or "src/main.gd" in out:
        sys.exit("pck_split: could not tell which scripts the first screen compiles (start_closure.py)")
    return out


def code_scripts() -> frozenset[str]:
    """The scripts that come after the start in index.code.bin
    (start_closure.late_code), as the pack names them."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import start_closure
    try:
        return frozenset(path.removeprefix("res://") for path in start_closure.late_code())
    except ValueError as error:
        sys.exit(f"pck_split: could not tell which scripts come after the start: {error}")


def first_reads() -> frozenset[str]:
    """The files besides scripts the first screen preloads, and theirs
    (start_closure.first_reads), as res:// paths."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import start_closure
    return frozenset(start_closure.first_reads())


def imported_from(data: bytes, base: int, entries: list[Entry]) -> dict[str, str]:
    """Each imported file under .godot/imported/ -> the path of its source,
    from the .import beside the source that points res:// at it."""
    sources = {}
    for e in entries:
        if e.path.endswith(".import"):
            text = body(data, base, e).decode("utf-8", "replace")
            for found in re.finditer(r'^path(?:\.[a-z0-9_]+)?="res://(\.godot/imported/[^"]+)"', text, re.M):
                sources[found.group(1)] = e.path.removesuffix(".import")
        # A text resource of the design system's, which the export writes as
        # a binary one under .godot/exported/ with a .remap at its own path:
        # it goes where its source does. Only ui/'s, so nothing else moves.
        elif e.path.startswith("ui/") and e.path.endswith(".remap"):
            text = body(data, base, e).decode("utf-8", "replace")
            for found in re.finditer(r'^path="res://(\.godot/exported/[^"]+)"', text, re.M):
                sources[found.group(1)] = e.path.removesuffix(".remap")
    return sources


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__.split("\n\n")[1])
    build = sys.argv[1]
    pack = os.path.join(build, "index.pck")
    header, data, entries = read_pack(pack)
    base = len(header)
    groups: dict[str, list[Entry]] = {"index.pck": [], DATA: [], PRIMITIVES: [], HDRI: [], FONTS: [], CODE: []}
    sources = imported_from(data, base, entries)
    later = later_scripts()
    first = first_reads()
    code = code_scripts()
    for entry in entries:
        groups.setdefault(where(sources.get(entry.path, entry.path), later, first, code), []).append(entry)
    languages = sorted(WORDS.fullmatch(e.path).group(1) for e in entries if WORDS.fullmatch(e.path))
    if any(len(groups[words_file(c)]) != 1 for c in languages):
        sys.exit("pck_split: a language's file of words with something else in it")
    for name in (DATA, PRIMITIVES, HDRI, FONTS, CODE):
        if not groups[name]:
            sys.exit(f"pck_split: nothing in the export for {name}")
    for kept in ["project.binary"] + sorted(AT_CLASS_LOAD):
        if not any(e.path == kept for e in groups["index.pck"]):
            sys.exit(f"pck_split: no {kept} in the code pack")
    if not any(script_of(e.path) == "src/main.gd" for e in groups["index.pck"]):
        sys.exit("pck_split: no src/main.gd in the code pack")

    primitives = [(e.path.removeprefix("assets/ldraw/p/"), body(data, base, e))
                  for e in sorted(groups[PRIMITIVES], key=lambda e: e.path)]
    # Each panorama's imported texture under its source's name
    # (studio_small_09.hdr.ctex): what StudioRender asks for. The .import
    # files that point res:// at them are not needed by a texture read
    # from its own path.
    hdri = []
    for e in sorted(groups[HDRI], key=lambda e: e.path):
        if e.path.startswith(".godot/imported/"):
            name = os.path.basename(e.path)
            source, _, rest = name.partition(".hdr-")
            hdri.append((source + ".hdr" + os.path.splitext(rest)[1], body(data, base, e)))
    if len(hdri) != sum(1 for e in groups[HDRI] if e.path.endswith(".hdr.import")):
        sys.exit("pck_split: a panorama without its imported texture, or one twice")
    # Each face as Godot imported it, under its source's name
    # (NotoEmoji-Regular.ttf.fontdata): what WebPacks.font asks for.
    fonts = []
    for e in sorted(groups[FONTS], key=lambda e: e.path):
        if e.path.startswith(".godot/imported/"):
            name = os.path.basename(e.path)
            source, _, rest = name.rpartition("-")
            fonts.append((source + os.path.splitext(rest)[1], body(data, base, e)))
    if len(fonts) != sum(1 for e in groups[FONTS] if e.path.endswith(".import")) \
            or len({name for name, _ in fonts}) != len(fonts):
        sys.exit("pck_split: a face without its imported font, or one twice")

    # Each script's tokens and the .remap that points res:// at them, under
    # the path res:// reads them by when no pack has them.
    late = [(e.path, body(data, base, e)) for e in sorted(groups[CODE], key=lambda e: e.path)]

    write_pack(os.path.join(build, DATA), header, data, groups[DATA])
    write_bundle(os.path.join(build, PRIMITIVES), primitives)
    write_bundle(os.path.join(build, HDRI), hdri)
    write_bundle(os.path.join(build, FONTS), fonts)
    write_bundle(os.path.join(build, CODE), late)
    # A language's words under the path res:// reads them by when no pack
    # has them (locale/de.po), as the late code's.
    for c in languages:
        write_bundle(os.path.join(build, words_file(c)), [(e.path, body(data, base, e)) for e in groups[words_file(c)]])
    write_pack(pack, header, data, groups["index.pck"])

    # Read back: every file once, byte for byte.
    seen: dict[str, bytes] = {}
    for name in ("index.pck", DATA):
        h, d, es = read_pack(os.path.join(build, name))
        for e in es:
            if e.path in seen:
                sys.exit(f"pck_split: {e.path} is in two packs")
            seen[e.path] = body(d, len(h), e)
    for e in groups[PRIMITIVES] + groups[HDRI] + groups[FONTS] + groups[CODE] \
            + [e for c in languages for e in groups[words_file(c)]]:
        seen[e.path] = body(data, base, e)
    for e in entries:
        if seen.get(e.path) != body(data, base, e):
            sys.exit(f"pck_split: {e.path} did not come through whole")

    # The engine's own config, not the shell's comment that names its
    # placeholders, which Godot fills in too: progress counted against the
    # whole pack's size never reached it, and what the start fetches once
    # the engine's files are here waited for the app to ask.
    page = os.path.join(build, "index.html")
    text = open(page, encoding="utf-8").read()
    found = re.search(r"const GODOT_CONFIG = ", text)
    if not found:
        sys.exit("pck_split: no GODOT_CONFIG in index.html")
    config, end = json.JSONDecoder().raw_decode(text, found.end())
    if "index.pck" not in config.get("fileSizes", {}):
        sys.exit("pck_split: no size for index.pck in index.html's GODOT_CONFIG")
    config["fileSizes"]["index.pck"] = os.path.getsize(pack)
    # The late code's size, for the memory the page shares with the worker
    # that fetches it (src/boot/shell.html, brickworksCodeNow).
    config["codeSize"] = os.path.getsize(os.path.join(build, CODE))
    # The languages with a file of their own (index.<code>.bin), which the
    # page fetches for a visitor whose address or site names one.
    config["languages"] = languages
    text = text[:found.end()] + json.dumps(config, separators=(",", ":")) + text[end:]
    open(page, "w", encoding="utf-8").write(text)

    for name in ("index.pck", DATA, CODE, PRIMITIVES, HDRI, FONTS) + tuple(words_file(c) for c in languages):
        count = len(groups[name])
        print(f"pck_split: {name:<21} {os.path.getsize(os.path.join(build, name)) / 1e6:6.1f} MB, {count} files")


if __name__ == "__main__":
    main()
