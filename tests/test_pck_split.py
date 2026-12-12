"""tools/web/pck_split.py: the web export's pack cut so the start waits for
the code alone, every file in exactly one place, byte for byte.

A pack is made here in Godot's format (version 4, as 4.7 writes it: a
112-byte header, files from it at 16-byte boundaries, offsets from the
first file, the directory at the end), split, and read back.
"""

from __future__ import annotations

import importlib.util
import json
import struct
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "tools/web/pck_split.py"
_spec = importlib.util.spec_from_file_location("pck_split", SCRIPT)
pck_split = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(pck_split)

HEADER = 112

FILES = {
    "project.binary": b"ECFG settings",
    "src/main.gdc": b"GDSC tokens of main" * 40,
    "src/main.gd.remap": b'[remap]\npath="res://src/main.gdc"\n',
    "src/ui/look.gdc": b"GDSC look",
    # The assistant, which the first screen does not compile (Later), with
    # the .remap that points res:// at its tokens.
    "src/ai/assistant.gdc": b"GDSC tokens of the assistant" * 60,
    "src/ai/assistant.gd.remap": b'[remap]\npath="res://src/ai/assistant.gdc"\n',
    "assets/fonts/LiberationSans-Regular.ttf.import":
        b"[remap]\npath=\"res://.godot/imported/LiberationSans-Regular.ttf-abc.fontdata\"\n",
    ".godot/imported/LiberationSans-Regular.ttf-abc.fontdata": b"font" * 100,
    "assets/fonts/NotoEmoji-Regular.ttf.import":
        b"[remap]\npath=\"res://.godot/imported/NotoEmoji-Regular.ttf-e4e3.fontdata\"\n",
    ".godot/imported/NotoEmoji-Regular.ttf-e4e3.fontdata": b"emoji" * 100,
    "assets/ui/tools/accept.svg.import": b"[remap]\npath=\"res://.godot/imported/accept.svg-d7c.ctex\"\n",
    ".godot/imported/accept.svg-d7c.ctex": b"GST2 icon",
    "assets/web/catalogue.json": b'{"parts": {"3001": {}}}' * 50,
    # The elements to order, which no first visit reads before its Welcome.
    "assets/web/elements.json": b'{"pairs": {"3001/4": "300121"}}' * 20,
    # The kinds of build, which only the assistant reads.
    "assets/web/kinds.bin": b"castle kinds" * 20,
    "assets/web/parts/eab5.lbm": bytes(range(256)) * 3,
    "assets/web/all_order.txt": b"1 0\n3001\n",
    "assets/web/first_order.txt": b"res://src/ui/look.gd\n",
    "models/car.ldr": b"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n",
    "assets/ldraw/part_names.json": b'{"3001": "brick"}',
    "assets/ldraw/gears.json": b'{"gears": {"3647": {}}}',
    "assets/ldraw/known_fits.json": b'{"plain": {}}',
    "assets/ldraw/track_ends.json": b'{"tracks": {"74746": {}}}',
    "assets/ldraw/stud.dat": b"0 Stud\n",
    "assets/ldraw/p/stud.dat": b"0 Stud (p)\n",
    "assets/ldraw/p/48/1-4cyli.dat": b"0 Cylinder 0.25\n" * 9,
    "assets/hdri/studio_small_09.hdr.import": b"[remap]\npath=\"res://.godot/imported/studio_small_09.hdr-a7a3.ctex\"\n",
    ".godot/imported/studio_small_09.hdr-a7a3.ctex": b"GST2 texture bytes" * 20,
    # The design system (ui/), which nothing of the first screen uses yet: a
    # component's script, a theme the export wrote as binary, and its type.
    "ui/components/bw_dialog.gdc": b"GDSC dialog",
    "ui/components/bw_dialog.gd.remap": b'[remap]\npath="res://ui/components/bw_dialog.gdc"\n',
    "ui/theme/brickworks_dark.tres.remap":
        b'[remap]\n\npath="res://.godot/exported/133200997/export-5f1c-brickworks_dark.res"\n',
    ".godot/exported/133200997/export-5f1c-brickworks_dark.res": b"RSRC theme" * 30,
    "ui/theme/fonts/InterText-400.ttf.import":
        b"[remap]\npath=\"res://.godot/imported/InterText-400.ttf-806a.fontdata\"\n",
    ".godot/imported/InterText-400.ttf-806a.fontdata": b"inter" * 100,
    # Two languages' words (Language), which an English visitor never reads.
    "locale/de.po": b'msgid "Parts"\nmsgstr "Teile"\n' * 30,
    "locale/fr.po": b'msgid "Parts"\nmsgstr "Pi\xc3\xa8ces"\n' * 30,
}


def make_pack(path: Path, files: dict[str, bytes]) -> None:
    header = bytearray(b"GDPC" + struct.pack("<5I", 4, 4, 7, 2, 2))
    header += struct.pack("<QQ", HEADER, 0)
    header += bytes(HEADER - len(header))
    out = bytearray(header)
    placed = []
    for name, body in files.items():
        out += bytes(-len(out) % 16)
        placed.append((name, len(out) - HEADER, len(body)))
        out += body
    out += bytes(-len(out) % 16)
    struct.pack_into("<Q", out, 32, len(out))
    out += struct.pack("<I", len(placed))
    for name, offset, size in placed:
        raw = name.encode() + bytes(-len(name.encode()) % 4)
        out += struct.pack("<I", len(raw)) + raw + struct.pack("<QQ", offset, size) + bytes(16) + struct.pack("<I", 0)
    path.write_bytes(bytes(out))


def read_bundle(path: Path) -> dict[str, bytes]:
    data = path.read_bytes()
    assert data[:4] == b"BWP1"
    count, = struct.unpack_from("<I", data, 4)
    at = 8
    named = []
    for _ in range(count):
        length, = struct.unpack_from("<H", data, at)
        name = data[at + 2:at + 2 + length].decode()
        size, = struct.unpack_from("<I", data, at + 2 + length)
        named.append((name, size))
        at += 6 + length
    out = {}
    for name, size in named:
        out[name] = data[at:at + size]
        at += size
    assert at == len(data)
    return out


def read_pack(path: Path) -> dict[str, bytes]:
    header, data, entries = pck_split.read_pack(str(path))
    assert len(header) == HEADER
    for entry in entries:
        assert (HEADER + entry.offset) % 16 == 0
    return {e.path: pck_split.body(data, len(header), e) for e in entries}


@pytest.fixture()
def split(tmp_path: Path) -> Path:
    make_pack(tmp_path / "index.pck", FILES)
    (tmp_path / "index.html").write_text(
        # As the shell is: a comment naming the placeholders, which Godot
        # fills in too, before the engine's own config.
        '<!-- {"fileSizes":{"index.pck":999999,"index.wasm":42}} -->\n'
        '<script>const GODOT_CONFIG = {"fileSizes":{"index.pck":999999,"index.wasm":42},"executable":"index"};</script>')
    done = subprocess.run([sys.executable, str(SCRIPT), str(tmp_path)], capture_output=True, text=True)
    assert done.returncode == 0, done.stdout + done.stderr
    return tmp_path


def test_the_engine_waits_for_the_code_alone(split: Path) -> None:
    code = read_pack(split / "index.pck")
    # With the tables read as their classes load, while the scripts are
    # made and before the data pack is mounted (Mechanism, KnownFits, TrackSnap).
    assert sorted(code) == sorted(["project.binary", "src/main.gdc", "src/main.gd.remap", "src/ui/look.gdc",
                                   "assets/ui/tools/accept.svg.import", ".godot/imported/accept.svg-d7c.ctex",
                                   "assets/ldraw/gears.json", "assets/ldraw/known_fits.json",
                                   "assets/ldraw/track_ends.json",
                                   # The design system's theme and type, which
                                   # the studio's frame draws the first screen
                                   # with, and what points res:// at them.
                                   "ui/theme/brickworks_dark.tres.remap",
                                   ".godot/exported/133200997/export-5f1c-brickworks_dark.res",
                                   "ui/theme/fonts/InterText-400.ttf.import",
                                   ".godot/imported/InterText-400.ttf-806a.fontdata",
                                   # And the dialog component's script: the studio's
                                   # selection card makes its fields (BwField,
                                   # through BwDialog.scene) and a phone opens it
                                   # in a sheet, so the first screen compiles it
                                   # (studioshell, 12-06).
                                   "ui/components/bw_dialog.gdc", "ui/components/bw_dialog.gd.remap",
                                   # And the order an iPhone compiles them in, read
                                   # before any of them (BrickworksLoop.FIRST_ORDER).
                                   "assets/web/first_order.txt"])


def test_what_the_start_reads_is_a_pack_beside_it(split: Path) -> None:
    data = read_pack(split / "index.data.pck")
    # And the scripts the first screen does not compile, mounted before any
    # of them is asked for (tools/web/start_closure.py). Not the booklet's
    # type: 1.1 MB the start waited for, read only when a PDF is made.
    # The assistant is not among them: no first visit runs it before its
    # Welcome, so it comes after the start (index.code.bin, below).
    assert sorted(data) == sorted(["assets/web/catalogue.json", "assets/web/parts/eab5.lbm",
                                   "assets/web/all_order.txt", "models/car.ldr",
                                   "assets/ldraw/part_names.json", "assets/ldraw/stud.dat"])


def test_the_code_no_welcome_runs_comes_after_the_start_as_files(split: Path) -> None:
    """index.code.bin: each late script's tokens and its .remap under the path
    res:// reads them by, which the page writes at / (speed1); and the
    elements to order, out of the data pack the start waits for (speed4), and
    the catalogue's kinds of build, which only the assistant reads (speed5)."""
    assert read_bundle(split / "index.code.bin") == {
        "src/ai/assistant.gdc": FILES["src/ai/assistant.gdc"],
        "src/ai/assistant.gd.remap": FILES["src/ai/assistant.gd.remap"],
        "assets/web/elements.json": FILES["assets/web/elements.json"],
        "assets/web/kinds.bin": FILES["assets/web/kinds.bin"],
    }


def test_each_language_is_a_file_of_its_own_the_page_names(split: Path) -> None:
    """index.<code>.bin: a language's words under the path res:// reads them
    by, which the page fetches only for a visitor in that language and
    writes at / before the engine starts (speed3); GODOT_CONFIG names them."""
    assert read_bundle(split / "index.de.bin") == {"locale/de.po": FILES["locale/de.po"]}
    assert read_bundle(split / "index.fr.bin") == {"locale/fr.po": FILES["locale/fr.po"]}
    assert not any(name.startswith("locale/") for name in read_pack(split / "index.pck"))
    assert not any(name.startswith("locale/") for name in read_pack(split / "index.data.pck"))
    page = (split / "index.html").read_text()
    config = json.JSONDecoder().raw_decode(page, page.index("const GODOT_CONFIG = ") + len("const GODOT_CONFIG = "))[0]
    assert config["languages"] == ["de", "fr"]


def test_the_start_keeps_what_the_welcome_and_its_doors_run() -> None:
    """The app's own split, read from its sources: what the start loads before
    the Welcome (PartsDock, FirstWelcome...) and what the first screen loads by
    a path in a string (shell.gd's render queue, a sub-model's canonical forms)
    come with the data pack; the assistant and the booklet's makers after it.
    None of the design system's (ui/) goes late."""
    sys.path.insert(0, str(ROOT / "tools/web"))
    import start_closure
    late = start_closure.late_code()
    kept = start_closure.start_code()
    assert late and not late & kept
    assert {"res://src/ui/parts_dock.gd", "res://src/ui/first_welcome.gd", "res://src/ui/first_part.gd",
            "res://src/ui/phone_shell.gd", "res://src/ui/open_dialog.gd", "res://src/ui/render_queue.gd",
            "res://src/parts/canonical_forms.gd"} <= kept
    assert {"res://src/ai/assistant.gd", "res://src/ui/chat_panel.gd", "res://src/render/booklet_pdf.gd",
            "res://src/ui/render_dialog.gd"} <= late
    assert not [p for p in late if p.startswith("res://ui/")]
    code = pck_split.code_scripts()
    assert pck_split.where("src/ai/assistant.gdc", pck_split.later_scripts(), frozenset(), code) == "index.code.bin"
    assert pck_split.where("src/ui/parts_dock.gdc", pck_split.later_scripts(), frozenset(), code) == "index.data.pck"


def test_every_preload_of_the_first_screen_goes_with_the_engine() -> None:
    """What the first screen's scripts preload (a shader, a theme and the type
    it names, a component's scene), read from the sources, is in the pack the
    engine waits for: a preload in the data pack is no file when the script
    compiles, and the start fails (simpleshell, 12-06: StudioLook's theme).
    The design system's themes go there; a component scene nothing preloads
    waits, and one the first screen preloads does not."""
    later = pck_split.later_scripts()
    first = pck_split.first_reads()
    assert first, "the first screen preloads nothing: start_closure.first_reads read nothing"
    wrong = sorted(p for p in first if pck_split.where(p.removeprefix("res://"), later, first) != "index.pck")
    assert not wrong, wrong
    assert pck_split.where("ui/theme/brickworks_dark.tres", later, first) == "index.pck"
    assert pck_split.where("ui/theme/fonts/InterText-400.ttf", later, first) == "index.pck"
    assert pck_split.where("ui/components/bw_dialog.tscn", later, frozenset()) == "index.data.pck"
    assert pck_split.where("ui/components/bw_dialog.tscn", later,
                           frozenset({"res://ui/components/bw_dialog.tscn"})) == "index.pck"


def test_only_the_scripts_the_first_screen_compiles_stay_with_the_engine() -> None:
    """The app's own split, read from its sources: main.gd and what it names
    stay; Later's classes, and what only they name, go with the data pack."""
    later = pck_split.later_scripts()
    assert "src/main.gd" not in later and "src/ui/parts_bin.gd" not in later
    # The main loop is made before the main scene loads: in the data pack it
    # is not there yet, and the web app never starts (BrickworksLoop).
    assert pck_split.where("src/boot/brickworks_loop.gdc", later) == "index.pck"
    assert {"src/ai/assistant.gd", "src/ui/chat_panel.gd", "src/ai/shapes.gd"} <= later
    assert pck_split.where("src/main.gdc", later) == "index.pck"
    assert pck_split.where("src/ai/assistant.gdc", later) == "index.data.pck"
    assert pck_split.where("src/ai/assistant.gd.remap", later) == "index.data.pck"
    assert pck_split.where("assets/ldraw/gears.json", later) == "index.pck"
    assert pck_split.where("assets/web/first_order.txt", later) == "index.pck"


def test_an_entry_point_the_closure_cannot_place_stops_the_export(monkeypatch) -> None:
    """A main loop, autoload or main scene start_closure cannot place would
    be left in the data pack: the split stops, saying which, and the export
    with it."""
    sys.path.insert(0, str(ROOT / "tools/web"))
    import start_closure

    def cannot(*_args):
        raise ValueError("project.godot's main loop is Gone, and no script of the app is class_name Gone")
    monkeypatch.setattr(start_closure, "outside", cannot)
    try:
        pck_split.later_scripts()
    except SystemExit as stop:
        assert "main loop is Gone" in str(stop.code)
        return
    raise AssertionError("the split went on without its main loop")


def test_the_primitives_and_the_light_are_files_under_their_own_names(split: Path) -> None:
    assert read_bundle(split / "index.primitives.bin") == {
        "stud.dat": FILES["assets/ldraw/p/stud.dat"],
        "48/1-4cyli.dat": FILES["assets/ldraw/p/48/1-4cyli.dat"],
    }
    # As StudioRender asks for it (WebPacks.hdri): the source's name.
    assert read_bundle(split / "index.hdri.bin") == {
        "studio_small_09.hdr.ctex": FILES[".godot/imported/studio_small_09.hdr-a7a3.ctex"],
    }


def test_the_booklets_type_is_fetched_when_a_pdf_is_made_under_its_own_names(split: Path) -> None:
    # As BookletPdf and BookletPng ask for it (WebPacks.font): the source's
    # name, a dash in the name kept.
    assert read_bundle(split / "index.fonts.bin") == {
        "LiberationSans-Regular.ttf.fontdata": FILES[".godot/imported/LiberationSans-Regular.ttf-abc.fontdata"],
        "NotoEmoji-Regular.ttf.fontdata": FILES[".godot/imported/NotoEmoji-Regular.ttf-e4e3.fontdata"],
    }


def test_every_file_is_in_one_place_byte_for_byte(split: Path) -> None:
    found: dict[str, bytes] = {}
    for name in ("index.pck", "index.data.pck"):
        for path, body in read_pack(split / name).items():
            assert path not in found
            found[path] = body
    for name, body in read_bundle(split / "index.primitives.bin").items():
        found["assets/ldraw/p/" + name] = body
    hdri = read_bundle(split / "index.hdri.bin")
    found[".godot/imported/studio_small_09.hdr-a7a3.ctex"] = hdri["studio_small_09.hdr.ctex"]
    fonts = read_bundle(split / "index.fonts.bin")
    found[".godot/imported/LiberationSans-Regular.ttf-abc.fontdata"] = fonts["LiberationSans-Regular.ttf.fontdata"]
    found[".godot/imported/NotoEmoji-Regular.ttf-e4e3.fontdata"] = fonts["NotoEmoji-Regular.ttf.fontdata"]
    for bundle in ("index.code.bin", "index.de.bin", "index.fr.bin"):
        for name, body in read_bundle(split / bundle).items():
            assert name not in found
            found[name] = body
    # The .import that pointed res:// at a texture or a booklet's face is not
    # needed by one read from its own path, and is the only file not carried;
    # the design system's type is read through its .import, which stays.
    assert {k: v for k, v in FILES.items()
            if not k.endswith(".hdr.import") and not (k.startswith("assets/fonts/") and k.endswith(".ttf.import"))} == found


def test_the_page_counts_progress_against_the_code_pack(split: Path) -> None:
    page = (split / "index.html").read_text()
    size = (split / "index.pck").stat().st_size
    config = json.JSONDecoder().raw_decode(page, page.index("const GODOT_CONFIG = ") + len("const GODOT_CONFIG = "))[0]
    assert config["fileSizes"] == {"index.pck": size, "index.wasm": 42}
    assert config["executable"] == "index"
    # And the late code's, for the memory the page shares with its fetch.
    assert config["codeSize"] == (split / "index.code.bin").stat().st_size
    assert size < 999999


def test_an_export_without_a_table_read_as_its_class_loads_is_refused(tmp_path: Path) -> None:
    make_pack(tmp_path / "index.pck", {k: v for k, v in FILES.items() if k != "assets/ldraw/gears.json"})
    (tmp_path / "index.html").write_text('<script>const GODOT_CONFIG = {"fileSizes":{"index.pck":1}};</script>')
    done = subprocess.run([sys.executable, str(SCRIPT), str(tmp_path)], capture_output=True, text=True)
    assert done.returncode != 0
    assert "gears.json" in done.stdout + done.stderr


def test_an_export_without_the_primitives_is_refused(tmp_path: Path) -> None:
    make_pack(tmp_path / "index.pck", {k: v for k, v in FILES.items() if not k.startswith("assets/ldraw/p/")})
    (tmp_path / "index.html").write_text('{"fileSizes":{"index.pck":1}}')
    done = subprocess.run([sys.executable, str(SCRIPT), str(tmp_path)], capture_output=True, text=True)
    assert done.returncode != 0
    assert "index.primitives.bin" in done.stdout + done.stderr
