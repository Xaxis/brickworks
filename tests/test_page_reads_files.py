"""src/main.gd's _PAGE_READS_FILES: the reader of the tab's own files the app
puts on the page from the engine's scope (window.brickworksFileHeld), which the
page's storage watch asks whether a write it waits on is still the tab's to
store (src/boot/shell.html; pfrev3 F1, phonefeel4).

The script, cut from main.gd as written, is run in node over a stand-in of
Emscripten's FS as 4.0.20 builds it (stat throwing an ErrnoError whose errno
is GodotFS.ENOENT for no such file, isFile, readFile): no file is null, a file
of another length is true without being read, a file of the length asked is
its bytes, and anything else throws, which the page takes as "keep waiting".
Each installed web template has the FS calls it makes, under those names, in
the scope a JavaScriptBridge.eval(..., false) runs in.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
import zipfile
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
MAIN = ROOT / "src/main.gd"
TEMPLATES = Path.home() / ".local/share/godot/export_templates/4.7.2.stable"


def reader() -> str:
    found = re.search(r'const _PAGE_READS_FILES := """(.*?)"""', MAIN.read_text(encoding="utf-8"), re.S)
    assert found, "main.gd has no _PAGE_READS_FILES"
    return found.group(1)


# A stand-in FS: files by path; a folder at /userfs/dir.
STAND_IN = """
var window = {};
var calls = [];
function ErrnoError(errno) { this.errno = errno; }
var GodotFS = { ENOENT: 44 };
var files = { '/userfs/a.ldr': new Uint8Array([1, 2, 3]) };
var FS = {
  stat(path) {
    calls.push('stat');
    if (path === '/userfs/dir') return { mode: 16877, size: 4096 };
    if (path === '/userfs/locked') throw new ErrnoError(2);
    if (!(path in files)) throw new ErrnoError(44);
    return { mode: 33206, size: files[path].length };
  },
  isFile(mode) { return (mode & 61440) === 32768; },
  readFile(path) { calls.push('read'); return files[path].slice(); },
};
"""

RUN = """
const out = {};
out.installed = installed;
out.none = window.brickworksFileHeld('/userfs/none.ldr', 3);
calls.length = 0;
out.other_length = window.brickworksFileHeld('/userfs/a.ldr', 5);
out.other_length_read = calls.includes('read');
const held = window.brickworksFileHeld('/userfs/a.ldr', 3);
out.same_length = Array.from(held);
out.is_bytes = held instanceof Uint8Array;
for (const [name, path] of [['dir', '/userfs/dir'], ['other_error', '/userfs/locked']]) {
  try { window.brickworksFileHeld(path, 3); out[name] = 'answered'; } catch (e) { out[name] = 'threw'; }
}
console.log(JSON.stringify(out));
"""


def run(source: str) -> dict:
    node = shutil.which("node")
    if not node:
        pytest.skip("no node")
    assert node
    done = subprocess.run([node, "-e", source], capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr
    return json.loads(done.stdout)


def test_the_reader_answers_as_the_page_reads_it():
    got = run(STAND_IN + "var installed = " + reader() + ";" + RUN)
    assert got == {
        "installed": True,
        "none": None,
        "other_length": True,
        "other_length_read": False,
        "same_length": [1, 2, 3],
        "is_bytes": True,
        "dir": "threw",
        "other_error": "threw",
    }


def test_without_the_engines_file_system_it_puts_nothing_there():
    got = run("var window = {}; var installed = " + reader() + ";"
              "console.log(JSON.stringify({installed, put: 'brickworksFileHeld' in window}));")
    assert got == {"installed": False, "put": False}


@pytest.mark.parametrize("template", ["web_release", "web_nothreads_release", "web_debug", "web_nothreads_debug"])
def test_each_installed_template_has_what_it_calls(template):
    zipped = TEMPLATES / f"{template}.zip"
    if not zipped.exists():
        pytest.skip(f"no {zipped}")
    with zipfile.ZipFile(zipped) as z:
        text = z.read("godot.js").decode("utf-8")
    # FS and GodotFS in the one scope a non-global JavaScriptBridge.eval runs in.
    wanted = ["var FS={", "var GodotFS={ENOENT:44,", "eval_ret=eval(js_code)",
              "stat(path,dontFollow){", "isFile(mode)", "readFile(path,opts={})"]
    assert {what: text.count(what) for what in wanted} == {what: 1 for what in wanted}
