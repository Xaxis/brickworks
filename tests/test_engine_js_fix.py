"""tools/web/engine_js_fix.py: the web build's engine keeps a file the page
hands it (Engine.copyToFS) as those bytes, not a copy of them, so no pack is in
an iPhone's page twice through its start (iphonemem, 2026-11-29).

A stand-in of Godot's copy_to_fs and MEMFS.write as 4.7.2's Emscripten builds
them is mended and run in node: before, the file is a copy; after, it is the
handed bytes. Each of the real templates, where they are installed, mends in
one place, and a second run leaves it as it is.

And the Wasm heap grows to what is asked and 8 MB, not a fifth more (phonefit):
Emscripten's _emscripten_resize_heap, run in node over a 300 MB heap asked for
305, grows it to 360 MB before and to 313 MB after.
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
    "var GodotFS={ENOENT:44," + fix.UNSAVED + "copy_to_fs:function(path,buffer){const idx=path.lastIndexOf(\"/\");let dir=\"/\";"
    "if(idx>0){dir=path.slice(0,idx)}try{FS.stat(dir)}catch(e){if(e.errno!==GodotFS.ENOENT){GodotRuntime.error(e)}"
    "FS.mkdirTree(dir)}FS.writeFile(path,new Uint8Array(buffer))}};var GodotOS={request_quit:function(){}};"
)
RUN = (
    "const handed=new Uint8Array([7,8,9]).buffer;GodotFS.copy_to_fs('/packs/index.pck',handed);"
    "const node=files['/packs/index.pck'];"
    "console.log(JSON.stringify({same:node.contents.buffer===handed,bytes:Array.from(node.contents)}));"
)
# Emscripten 4.0.20's _emscripten_resize_heap as the templates have it, over a stand-in heap of [size] bytes
# that grows to what growMemory is asked.
RESIZE = (
    "var size=0;var HEAPU8={get length(){return size}};var getHeapMax=()=>2147483648;"
    "var alignMemory=(size,alignment)=>Math.ceil(size/alignment)*alignment;"
    "var growMemory=to=>{size=to;return 1};"
    "var _emscripten_resize_heap=requestedSize=>{var oldSize=HEAPU8.length;requestedSize>>>=0;"
    "var maxHeapSize=getHeapMax();if(requestedSize>maxHeapSize){return false}"
    "for(var cutDown=1;cutDown<=4;cutDown*=2){var overGrownHeapSize=oldSize*(1+.2/cutDown);"
    "overGrownHeapSize=Math.min(overGrownHeapSize,requestedSize+100663296);"
    "var newSize=Math.min(maxHeapSize,alignMemory(Math.max(requestedSize,overGrownHeapSize),65536));"
    "var replacement=growMemory(newSize);if(replacement){return true}}return false};"
)
# A save of user:// to IndexedDB (GodotFS.sync over FS.syncfs) whose first [fails] tries fail as Emscripten's
# IDBFS fails one when a file it listed is gone as it reads it (the autosave's part file, renamed over the
# autosave: an ErrnoError, errno 44, with no message). The waits are run at once and kept.
SAVES = (
    "var said=[],told=[],waited=[],tries=0;var GodotRuntime={error:m=>said.push(m)};"
    "class ErrnoError{constructor(errno){this.name='ErrnoError';this.errno=errno}}"
    "FS.syncfs=(populate,done)=>{tries++;Promise.resolve().then(()=>done(tries<=fails?new ErrnoError(44):null))};"
    "globalThis.window={brickworksSaved:(error,again)=>told.push([error,again])};"
    "globalThis.setTimeout=(go,ms)=>{waited.push(ms);Promise.resolve().then(go)};"
)
SAVE = ("GodotFS.sync().then(error=>console.log(JSON.stringify({error:error?error.errno:null,tries,said,told,waited,"
        "syncing:GodotFS._syncing})));")
# Godot's loader as 4.7.2 writes it (preloader.js's getTrackedResponse and loadFetch, engine.js's doInit, cut
# down to the Response it hands the module), around the two places hand_over mends.
LOADER = (
    "function getTrackedResponse(response, load_status) {\n"
    "\tfunction onloadprogress(reader, controller) {\n"
    "\t\treturn reader.read().then(function (result) {\n"
    "\t\t\tif (load_status.done) { return Promise.resolve(); }\n"
    "\t\t\tif (result.value) { controller.enqueue(result.value); load_status.loaded += result.value.length; }\n"
    "\t\t\tif (!result.done) { return onloadprogress(reader, controller); }\n"
    "\t\t\tload_status.done = true;\n\t\t\treturn Promise.resolve();\n\t\t});\n\t}\n"
    "\tconst reader = response.body.getReader();\n"
    "\treturn new Response(new ReadableStream({ start: function (controller) {\n"
    "\t\tonloadprogress(reader, controller).then(function () { controller.close(); }); } }),"
    " { headers: response.headers });\n}\n"
    "function loadFetch(file, tracker, fileSize, raw) {\n"
    "\t\ttracker[file] = { total: fileSize || 0, loaded: 0, done: false };\n"
    "\t\treturn fetch(file).then(function (response) {\n"
    "\t\t\tif (!response.ok) {\n\t\t\t\treturn Promise.reject(new Error(`Failed loading file '${file}'`));\n\t\t\t}\n"
    + fix.UNHANDED + "\t\t\treturn tr.arrayBuffer();\n\t\t});\n\t}\n"
    "function doInit(response) {\n" + fix.UNPASSED + "\t\t\t\t\t\t\treturn cloned;\n}\n"
)
# The engine's wasm fetched as a browser fetches it (a Response with its address), sent as [kind]; the
# Response the module would be compiled from, its address, whether it is the fetched one, its bytes, and the
# bytes the page's bar was told.
FETCHED = (
    "let fetched=null;globalThis.fetch=async(file)=>{fetched=new Response(new Uint8Array(70000),"
    "{headers:{'content-type':kind}});Object.defineProperty(fetched,'url',{value:'http://127.0.0.1/'+file});"
    "return fetched};const tracker={};"
    "loadFetch('index.wasm',tracker,70000,true).then(doInit).then(async(given)=>{const bytes=(await given.arrayBuffer())"
    ".byteLength;await new Promise(r=>setTimeout(r,50));console.log(JSON.stringify({url:given.url,"
    "fetched:given===fetched,bytes,told:tracker['index.wasm'].loaded,done:tracker['index.wasm'].done}))});"
)
WASM = "const kind='application/wasm';"
# Godot's loader around the places settle mends, as 4.7.2 writes them (preloader.js's counting stream,
# config.js's instantiateWasm, engine.js's doInit), with a stand-in module factory (Godot) that compiles
# what it is handed through instantiateWasm.
SETTLE_LOADER = (
    "function tracked(response, load_status) {\n"
    "\tfunction onloadprogress(reader, controller) {\n"
    "\t\treturn reader.read().then(function (result) {\n"
    "\t\t\tif (result.value) { controller.enqueue(result.value); load_status.loaded += result.value.length; }\n"
    "\t\t\tif (!result.done) { return onloadprogress(reader, controller); }\n"
    "\t\t\treturn Promise.resolve();\n\t\t});\n\t}\n"
    "\tconst reader = response.body.getReader();\n"
    "\treturn new Response(new ReadableStream({\n\t\t\tstart: function (controller) {\n"
    + fix.UNCLOSED + "\t\t\t},\n\t\t}), { headers: response.headers });\n}\n"
    "const config = {};\n"
    "config." + fix.UNTOLD + "\t\tlet r = response;\n\t\treturn {\n"
    "\t\t\t'instantiateWasm': function (imports, onSuccess) {\n"
    "\t\t\t\tfunction done(result) {\n\t\t\t\t\tonSuccess(result['instance'], result['module']);\n\t\t\t\t}\n"
    "\t\t\t\tif (typeof (WebAssembly.instantiateStreaming) !== 'undefined') {\n"
    + fix.UNHEARD + "\t\t\t\t}\n\t\t\t\tr = null;\n\t\t\t\treturn {};\n\t\t\t},\n\t\t};\n\t};\n"
    "function Godot(module) { return new Promise(function (resolve) { module.instantiateWasm({},"
    " function () { resolve({ initFS: function () { return Promise.resolve(); } }); }); }); }\n"
    "function init(promise) {\n\t\t\t\tconst me = { config: config }; const loadPath = 'index';\n"
    "\t\t\t\tconst preloader = { setProgressFunc: function () {} };\n"
    "\t\t\t\tfunction doInit(promise) {\n"
    "\t\t\t\t\treturn new Promise(function (resolve, reject) {\n"
    "\t\t\t\t\t\tpromise.then(function (response) {\n"
    "\t\t\t\t\t\t\tconst cloned = response;\n"
    "\t\t\t\t\t\t\t" + fix.UNASKED
    + "\t\t\t\t\t\t\t\tmodule['initFS']([]).then(function (err) {\n"
    + fix.UNREJECTED + "function () {});\n"
    "\t\t\t\treturn doInit(promise);\n}\n"
)
# How each start ends, at most a second after: a promise that waits for ever says "waiting".
SETTLED = (
    "const ended=(promise)=>Promise.race([promise.then(()=>'came',(e)=>'failed: '+String(e).slice(0,40)),"
    "new Promise((r)=>setTimeout(()=>r('waiting'),1000))]);process.on('unhandledRejection',()=>{});"
    "const wasm=(bytes)=>Promise.resolve(new Response(bytes,{headers:{'content-type':'application/wasm'}}));"
    "const cut=new ReadableStream({start(c){c.enqueue(new Uint8Array(1000));setTimeout(()=>c.error("
    "new TypeError('network error')),20);}});"
    "Promise.all([ended(init(Promise.reject(new Error(\"Failed loading file 'index.wasm'\")))),"
    "ended(init(wasm(new Uint8Array([0,97,115,109,1,0,0,0,1,4,1,96])))),"
    "ended(init(wasm(new Uint8Array([0,97,115,109,1,0,0,0])))),"
    "ended(tracked(new Response(cut),{loaded:0}).arrayBuffer())])"
    ".then(([gone,short,whole,pack])=>console.log(JSON.stringify({gone,short,whole,pack})));"
)
MB = 1 << 20
# The threaded engine's initMemory as 4.0.20 builds it (web_release.zip's godot.js): the shared memory the
# page and every worker share, made before the module runs; its size in MB and whether it is shared.
MEMORY = ('var Module={};var wasmMemory;function initMemory(){if(Module["wasmMemory"]){wasmMemory=Module["wasmMemory"]}'
          'else{' + fix.UNRESERVED + fix.UNMADE + '}}')
# A browser that makes a shared memory of at most [most] MB in one piece and refuses more as V8 does
# ("WebAssembly.Memory(): could not allocate memory"), then initMemory run: the size made, whether it is
# shared, and the sizes asked; or what it threw.
def refusing(most: int) -> str:
    return ("const Real=WebAssembly.Memory;const asked=[];WebAssembly.Memory=function(d){asked.push(d.initial/16);"
            f"if(d.initial*65536>{most * MB})throw new RangeError('WebAssembly.Memory(): could not allocate memory');"
            "return new Real(d)};")
MADE_IT = ("try{initMemory();console.log(JSON.stringify({mb:wasmMemory.buffer.byteLength/1048576,"
           "shared:wasmMemory.buffer instanceof SharedArrayBuffer,asked}))}"
           "catch(e){console.log(JSON.stringify({threw:String(e.message),asked}))}")
# A heap of 300 MB asked for 305: the first screen's at its height on an iPhone (phonefit).
GROW = f"size={300 * MB};_emscripten_resize_heap({305 * MB});console.log(JSON.stringify({{size}}));"


def run(source: str, then: str = RUN) -> dict:
    node = shutil.which("node")
    if not node:
        pytest.skip("no node")
    assert node
    done = subprocess.run([node, "-e", source + then], capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr
    return json.loads(done.stdout)


def test_before_the_mend_the_file_is_a_copy():
    assert run(MEMFS_WRITE + FS + GODOT) == {"same": False, "bytes": [7, 8, 9]}


def test_after_it_the_file_is_the_handed_bytes():
    mended, said = fix.mend(MEMFS_WRITE + GODOT + RESIZE)
    assert "mended copy_to_fs" in said
    assert run(FS + mended) == {"same": True, "bytes": [7, 8, 9]}


def test_before_the_mend_the_heap_grows_by_a_fifth():
    assert run(RESIZE, GROW) == {"size": 360 * MB}


def test_after_it_the_heap_grows_to_what_is_asked_and_8_mb():
    mended, said = fix.mend(MEMFS_WRITE + GODOT + RESIZE)
    assert "mended the heap's growth" in said
    assert run(mended, GROW) == {"size": 313 * MB}


def test_before_the_reserve_the_threaded_engine_makes_its_shared_memory_at_32_mb():
    # And grows it through the visit, 16 times in a phone's walk to 591 MB (androidmem): on Android each
    # growth reaches the other threads only at their next interrupt.
    assert run(MEMORY + refusing(2048), MADE_IT) == {"mb": 32, "shared": True, "asked": [32]}


def test_after_it_the_shared_memory_is_made_at_768_mb_past_what_a_phones_walk_grew_it_to():
    mended, said = fix.reserve(MEMORY)
    assert "made at 768 MB" in said
    assert run(mended + refusing(2048), MADE_IT) == {"mb": 768, "shared": True, "asked": [768]}
    # A browser that will not make 768 MB in one piece (32-bit Chrome reserves 1 GiB at most, less in a
    # broken-up address space) is given 512, then Godot's 32 as before; one that will not make 32 says so.
    assert run(mended + refusing(600), MADE_IT) == {"mb": 512, "shared": True, "asked": [768, 512]}
    assert run(mended + refusing(300), MADE_IT) == {"mb": 32, "shared": True, "asked": [768, 512, 32]}
    assert run(mended + refusing(16), MADE_IT) == {"threw": "WebAssembly.Memory(): could not allocate memory",
                                                    "asked": [768, 512, 32]}
    # A page that sets its own size has it, and nothing larger is tried after a refusal.
    own = mended.replace("var Module={};", f"var Module={{INITIAL_MEMORY:{64 * MB}}};")
    assert run(own + refusing(2048), MADE_IT) == {"mb": 64, "shared": True, "asked": [64]}
    assert run(own + refusing(48), MADE_IT) == {"mb": 32, "shared": True, "asked": [64, 32]}
    assert fix.reserve(mended)[0] == mended
    try:
        fix.reserve(MEMORY.replace("33554432", "16777216"))
        refused = False
    except fix.Unmendable:
        refused = True
    assert refused, "a size this does not know is mended blind"


def test_before_the_mend_a_file_renamed_under_a_save_fails_it_and_says_undefined():
    assert run(FS + GODOT + "var fails=1;" + SAVES, SAVE) == {
        "error": 44, "tries": 1, "said": ["Failed to save IDB file system: undefined"], "told": [], "waited": [],
        "syncing": False}


def test_after_it_the_save_is_made_again_and_goes_through_unsaid():
    mended, said = fix.mend(MEMFS_WRITE + GODOT + RESIZE)
    assert "mended GodotFS.sync" in said
    assert run(FS + mended + "var fails=1;" + SAVES, SAVE) == {
        "error": None, "tries": 2, "said": [], "told": [["", 1]], "waited": [100], "syncing": False}


def test_a_save_that_keeps_failing_is_said_by_its_error_and_told_to_the_page():
    mended, _ = fix.mend(MEMFS_WRITE + GODOT + RESIZE)
    assert run(FS + mended + "var fails=99;" + SAVES, SAVE) == {
        "error": 44, "tries": 5, "said": ["Failed to save IDB file system: ErrnoError errno 44"],
        "told": [["ErrnoError errno 44", 4]], "waited": [100, 500, 2000, 5000], "syncing": False}


def test_a_second_run_changes_nothing():
    mended, _ = fix.mend(MEMFS_WRITE + GODOT + RESIZE)
    again, said = fix.mend(mended)
    assert again == mended and said.startswith("already mended") and said.count("already mended") == 3


def refused(text: str) -> bool:
    try:
        fix.mend(text)
    except fix.Unmendable:
        return True
    return False


def test_a_template_it_does_not_know_fails_the_build():
    # MEMFS without the canOwn branch: owning would mean nothing, so say so.
    assert refused(MEMFS_WRITE.replace("if(canOwn){", "if(false){") + GODOT + RESIZE)
    # copy_to_fs written another way.
    assert refused(MEMFS_WRITE + GODOT.replace("new Uint8Array(buffer))", "buffer)") + RESIZE)
    # Two of them.
    assert refused(MEMFS_WRITE + GODOT + GODOT + RESIZE)
    # The heap grown another way, or not here at all.
    assert refused(MEMFS_WRITE + GODOT + RESIZE.replace("requestedSize+100663296", "requestedSize+50331648"))
    assert refused(MEMFS_WRITE + GODOT)
    # The save written another way.
    assert refused(MEMFS_WRITE + GODOT.replace("FS.syncfs(false,", "FS.syncfs(false ,") + RESIZE)
    # ...and the stand-in itself is mended, so each refusal is its change's.
    assert not refused(MEMFS_WRITE + GODOT + RESIZE)


def test_before_the_hand_over_the_module_is_compiled_from_a_response_with_no_address():
    # Chromium keeps a module's compiled code only against its response's URL: none here, so none kept.
    assert run(LOADER + WASM, FETCHED) == {"url": "", "fetched": False, "bytes": 70000, "told": 70000, "done": True}


def test_after_it_the_module_is_compiled_from_the_response_as_fetched_and_the_bar_still_counts_it():
    mended, said = fix.hand_over(LOADER)
    assert "mended the wasm's hand-over" in said
    assert run(mended + WASM, FETCHED) == {"url": "http://127.0.0.1/index.wasm", "fetched": True, "bytes": 70000,
                                          "told": 70000, "done": True}
    # Sent as something else, the module could not be compiled from it as it came: made as before.
    assert run(mended + "const kind='application/octet-stream';", FETCHED) == {
        "url": "", "fetched": False, "bytes": 70000, "told": 70000, "done": True}
    assert fix.hand_over(mended) == (mended, "already mended (the wasm handed over as fetched)")
    try:
        fix.hand_over(LOADER.replace(fix.UNPASSED, ""))
        raise AssertionError("a loader written another way was mended")
    except fix.Unmendable:
        pass


def test_before_the_settle_an_engine_file_that_does_not_come_leaves_the_start_waiting_for_ever():
    # trapgap's starttrap case 5: the page sat at "Fetching parts…" for 174 s with no other word.
    assert run(SETTLE_LOADER, SETTLED) == {"gone": "waiting", "short": "waiting", "whole": "came", "pack": "waiting"}


def test_after_it_each_fails_the_start_and_a_whole_engine_still_comes():
    mended, said = fix.settle(SETTLE_LOADER)
    assert "an engine file that does not come" in said
    got = run(mended, SETTLED)
    assert got["gone"] == "failed: Error: Failed loading file 'index.wasm'", got
    assert got["short"].startswith("failed: CompileError"), got
    assert got["pack"] == "failed: TypeError: network error", got
    assert got["whole"] == "came", got
    assert fix.settle(mended) == (mended, "already mended (a file that does not come fails the start)")
    try:
        fix.settle(SETTLE_LOADER.replace(fix.UNASKED, "Godot(me.config.getModuleConfig(loadPath)).then(function (module) {\n"))
        raise AssertionError("a loader written another way was mended")
    except fix.Unmendable:
        pass


def test_the_command_mends_in_place(tmp_path):
    js = tmp_path / "index.js"
    js.write_text(MEMFS_WRITE + GODOT + RESIZE + LOADER + SETTLE_LOADER, encoding="utf-8")
    done = subprocess.run(["python3", str(SCRIPT), str(js)], capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stdout
    text = js.read_text(encoding="utf-8")
    assert fix.MENDED in text and fix.GROWN in text and fix.HANDED in text and fix.PASSED in text
    assert fix.CLOSED in text and fix.TOLD in text and fix.HEARD in text and fix.ASKED in text and fix.REJECTED in text
    js.write_text("var nothing;", encoding="utf-8")
    done = subprocess.run(["python3", str(SCRIPT), str(js)], capture_output=True, text=True, timeout=60)
    assert done.returncode == 1 and "FAILED" in done.stdout


def test_the_threaded_engine_mends_its_save_and_hand_over_alone(tmp_path):
    # --threaded (tools/export.sh's threaded engine): the save saved again, the wasm handed over as
    # fetched and the shared memory made at 512 MB; Godot's own copy and growth kept.
    js = tmp_path / "index.js"
    js.write_text(MEMFS_WRITE + GODOT + RESIZE + LOADER + SETTLE_LOADER + MEMORY, encoding="utf-8")
    done = subprocess.run(["python3", str(SCRIPT), "--threaded", str(js)], capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stdout
    assert "made at 768 MB" in done.stdout
    text = js.read_text(encoding="utf-8")
    assert fix.SAVED in text and fix.UNMENDED in text and fix.UNGROWN in text and fix.RESERVED in text and fix.MADE in text
    expected = (MEMFS_WRITE + GODOT + RESIZE + LOADER + SETTLE_LOADER + MEMORY).replace(fix.UNSAVED, fix.SAVED) \
        .replace(fix.UNHANDED, fix.HANDED).replace(fix.UNPASSED, fix.PASSED)
    for old, new in fix.SETTLES + fix.RESERVES:
        expected = expected.replace(old, new)
    assert text == expected


@pytest.mark.parametrize("template", ["web_release", "web_nothreads_release", "web_debug", "web_nothreads_debug",
                                      "ours/web_release", "ours/web_nothreads_release"])
def test_each_installed_template_mends_in_one_place(template):
    # ours/: our own build, which the web presets use (tools/web/engine_template.sh), put there by an export.
    zipped = (ROOT / "build/engine" / f"{template.removeprefix('ours/')}.zip" if template.startswith("ours/")
              else TEMPLATES / f"{template}.zip")
    if not zipped.exists():
        pytest.skip(f"no {zipped}")
    with zipfile.ZipFile(zipped) as z:
        text = z.read("godot.js").decode("utf-8")
    mended, said = fix.mend(text)
    assert "mended copy_to_fs" in said and "mended the heap's growth" in said and "mended GodotFS.sync" in said
    assert len(mended) == len(text) + len(fix.MENDED) - len(fix.UNMENDED) + len(fix.GROWN) - len(fix.UNGROWN) \
        + len(fix.SAVED) - len(fix.UNSAVED)
    assert fix.mend(mended)[0] == mended
    handed, said = fix.hand_over(text)
    assert "mended the wasm's hand-over" in said
    assert len(handed) == len(text) + len(fix.HANDED) - len(fix.UNHANDED) + len(fix.PASSED) - len(fix.UNPASSED)
    settled, said = fix.settle(handed)
    assert "an engine file that does not come" in said
    assert len(settled) == len(handed) + sum(len(new) - len(old) for old, new in fix.SETTLES)
    # The threaded engines' shared memory, made in one place (the one without threads has none to make).
    if "nothreads" not in template:
        reserved, said = fix.reserve(settled)
        assert "made at 768 MB" in said
        assert len(reserved) == len(settled) + sum(len(new) - len(old) for old, new in fix.RESERVES)
