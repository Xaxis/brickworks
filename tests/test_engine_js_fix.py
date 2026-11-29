"""tools/web/engine_js_fix.py: the web build's engine keeps a file the page
hands it (Engine.copyToFS) as those bytes, not a copy of them, so no pack is in
an iPhone's page twice through its start (iphonemem, 2026-11-29).

A stand-in of Godot's copy_to_fs and MEMFS.write as 4.7.2's Emscripten builds
them is mended and run in node: before, the file is a copy; after, it is the
handed bytes. Each of the real templates, where they are installed, mends in
one place, and a second run leaves it as it is.
"""

from __future__ import annotations

import importlib.util
import json
import os
import shutil
import subprocess
import zipfile
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "tools/web/engine_js_fix.py"
_spec = importlib.util.spec_from_file_location("engine_js_fix", SCRIPT)
assert _spec and _spec.loader
fix = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(fix)

TEMPLATES = Path(os.path.expanduser("~/.local/share/godot/export_templates/4.7.2.stable"))

# As 4.0.20 builds them (web_nothreads_release.zip's godot.js), cut down to
# what a write of a handed buffer runs through.
MEMFS_WRITE = (
    "var MEMFS={write(stream,buffer,offset,length,position,canOwn){if(buffer.buffer===HEAP8.buffer){canOwn=false}"
    "if(!length)return 0;var node=stream.node;if(buffer.subarray&&(!node.contents||node.contents.subarray)){"
    "if(canOwn){node.contents=buffer.subarray(offset,offset+length);node.usedBytes=length;return length}"
    "else if(node.usedBytes===0&&position===0){node.contents=buffer.slice(offset,offset+length);"
    "node.usedBytes=length;return length}}throw new Error('not this stand-in')}};"
)
FS = (
    "var HEAP8=new Int8Array(16);var files={};"
    "var FS={stat(dir){},mkdirTree(dir){},writeFile(path,data,opts={}){var node={contents:null,usedBytes:0};"
    "files[path]=node;MEMFS.write({node},data,0,data.byteLength,0,opts.canOwn)}};"
)
GODOT = (
    "var GodotFS={ENOENT:44,copy_to_fs:function(path,buffer){const idx=path.lastIndexOf(\"/\");let dir=\"/\";"
    "if(idx>0){dir=path.slice(0,idx)}try{FS.stat(dir)}catch(e){if(e.errno!==GodotFS.ENOENT){GodotRuntime.error(e)}"
    "FS.mkdirTree(dir)}FS.writeFile(path,new Uint8Array(buffer))}};var GodotOS={request_quit:function(){}};"
)
RUN = (
    "const handed=new Uint8Array([7,8,9]).buffer;GodotFS.copy_to_fs('/packs/index.pck',handed);"
    "const node=files['/packs/index.pck'];"
    "console.log(JSON.stringify({same:node.contents.buffer===handed,bytes:Array.from(node.contents)}));"
)


def run(source: str) -> dict:
    node = shutil.which("node")
    if not node:
        pytest.skip("no node")
    assert node
    done = subprocess.run([node, "-e", source + RUN], capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr
    return json.loads(done.stdout)


def test_before_the_mend_the_file_is_a_copy():
    assert run(MEMFS_WRITE + FS + GODOT) == {"same": False, "bytes": [7, 8, 9]}


def test_after_it_the_file_is_the_handed_bytes():
    mended, said = fix.mend(MEMFS_WRITE + GODOT)
    assert "mended" in said
    assert run(FS + mended) == {"same": True, "bytes": [7, 8, 9]}


def test_a_second_run_changes_nothing():
    mended, _ = fix.mend(MEMFS_WRITE + GODOT)
    again, said = fix.mend(mended)
    assert again == mended and said.startswith("already mended")


def refused(text: str) -> bool:
    try:
        fix.mend(text)
    except fix.Unmendable:
        return True
    return False


def test_a_template_it_does_not_know_fails_the_build():
    # MEMFS without the canOwn branch: owning would mean nothing, so say so.
    assert refused(MEMFS_WRITE.replace("if(canOwn){", "if(false){") + GODOT)
    # copy_to_fs written another way.
    assert refused(MEMFS_WRITE + GODOT.replace("new Uint8Array(buffer))", "buffer)"))
    # Two of them.
    assert refused(MEMFS_WRITE + GODOT + GODOT)
    # ...and the stand-in itself is mended, so each refusal is its change's.
    assert not refused(MEMFS_WRITE + GODOT)


def test_the_command_mends_in_place(tmp_path):
    js = tmp_path / "index.js"
    js.write_text(MEMFS_WRITE + GODOT, encoding="utf-8")
    done = subprocess.run(["python3", str(SCRIPT), str(js)], capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stdout
    assert fix.MENDED in js.read_text(encoding="utf-8")
    js.write_text("var nothing;", encoding="utf-8")
    done = subprocess.run(["python3", str(SCRIPT), str(js)], capture_output=True, text=True, timeout=60)
    assert done.returncode == 1 and "FAILED" in done.stdout


@pytest.mark.parametrize("template", ["web_release", "web_nothreads_release", "web_debug", "web_nothreads_debug"])
def test_each_installed_template_mends_in_one_place(template):
    zipped = TEMPLATES / f"{template}.zip"
    if not zipped.exists():
        pytest.skip(f"no {zipped}")
    with zipfile.ZipFile(zipped) as z:
        text = z.read("godot.js").decode("utf-8")
    mended, said = fix.mend(text)
    assert "mended copy_to_fs" in said
    assert len(mended) == len(text) + len(fix.MENDED) - len(fix.UNMENDED)
    assert fix.mend(mended)[0] == mended
