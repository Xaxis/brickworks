#!/usr/bin/env python3
"""The web build's engine script, mended so a file handed to it is kept once.

Godot 4.7.2 writes every file the page hands it (its pack, the data pack, each
file of a bundle: Engine.copyToFS) with copy_to_fs, which calls
FS.writeFile(path, new Uint8Array(buffer)) and never says the file system may
keep those bytes. Emscripten's MEMFS then copies them (buffer.slice), and the
page's own copy lives on until the collector comes round: through the scripts'
compile and the catalogue read, the height of an iPhone's start, every pack
was in the page twice (iphonemem, 2026-11-29; docs/PHONE.md, "An iPhone's
start in memory"). Nothing reads a handed buffer again, so this passes
{canOwn: true}: MEMFS keeps a view of the bytes (buffer.subarray) instead of a
copy.

Both the place in copy_to_fs and MEMFS's canOwn branch must read as 4.7.2's
Emscripten (4.0.20) builds them, once each, or the build fails here, so a new
template is looked at rather than shipped copying again or owning what it
should not.

And the Wasm heap grows to what is asked and 8 MB more, not by a fifth of what
it holds (Emscripten's MEMORY_GROWTH_GEOMETRIC_STEP, up to 96 MB past the
ask). A page's Wasm memory is never given back, and an iPhone gives a page
about 300 MB of it: the first screen asked ~330 MB at its height, and the
fifth made that 360 (300 x 1.2); a 1,000-part model's 360 made 432 (phonefit,
2026-11-29). Its place must read as 4.0.20 builds it, once, as above.

And a save of the person's files to IndexedDB that fails is saved again, and
said if it keeps failing. Emscripten's IDBFS lists the files, then reads each
for the store a moment later; a file gone in between fails the whole save.
The autosave's part file (sessions/<id>/autosave.ldr.<n>.part, ModelStore)
is renamed over the autosave in just that moment: errno 44 in loadLocalEntry,
said as "Failed to save IDB file system: undefined" (its ErrnoError has no
message), seven times in one returning builder's walk (startdrops, 12-12).
The autosave it became was listed under its old time and not stored by that
save, and only a later write saved it. Now GodotFS.sync lists and stores
again (0.1, 0.5, 2 and 5 s later), and only a save still failing after that
is said, with its error's name, errno and message; each save's outcome goes
to the page (window.brickworksSaved), which tells the app (StorageKeep).
This one in both engines: the threaded one (--threaded) keeps Godot's own
copy and growth, which a Chromium start read slower mended, and a save runs
only after the person's files change, never in the start.

And the engine's wasm is compiled from the response as it was fetched, not
from one the loader made to count its bytes, so the browser keeps the
compiled code against its address and a return does not compile it again
(hand_over; speed7). In both engines.

And an engine file that does not come, or comes cut short, fails the start
rather than leaving it waiting for ever (settle; loadsilent). In both engines.

And the threaded engine's shared memory is made at 768 MB, not at 32 MB and
grown through the visit (reserve; androidmem, 2026-12-24). On Android, V8
runs Wasm without its trap handler, so each thread bounds its accesses by a
memory size of its own, which a growth on another thread reaches only at its
next interrupt, and 32-bit Chrome reserves a shared memory 1 GiB at most:
two Android phones lost the studio inside malloc a minute in (one returned
null; one read out of bounds in emscripten_builtin_malloc, the function that
grows the heap). A phone's walk grew it 15 times in the start (32 -> 495 MB)
and once more a minute after the studio showed, as the first build began
(-> 591), the same at a phone's ratio 3 as at 1. Where the browser will not
make 768 MB in one piece, 512 and then Godot's 32 are tried. Only the
threaded engine; pages nobody writes cost a page nothing.

  python3 tools/web/engine_js_fix.py build/web-nothreads/index.js
  python3 tools/web/engine_js_fix.py --threaded build/web/index.js   (its save, hand-over, settle, reserve)
"""

from __future__ import annotations

import os
import re
import sys
from pathlib import Path

UNMENDED = "FS.writeFile(path,new Uint8Array(buffer))}"
MENDED = "FS.writeFile(path,new Uint8Array(buffer),{canOwn:true})}"
# Where it is: Godot's copy_to_fs, its last statement.
WHERE = "copy_to_fs:function(path,buffer){"
# What canOwn does in MEMFS.write: a view of the caller's bytes, never for
# the heap's own (a write from the Wasm memory is copied all the same). The
# threaded build reads HEAP8 through growMemViews; a debug build asserts.
OWNS = (re.compile(r"if\(buffer\.buffer===(?:\(growMemViews\(\),HEAP8\)|HEAP8)\.buffer\)\{canOwn=false\}"),
        re.compile(r"if\(canOwn\)\{(?:assert\([^;]*\);)?node\.contents=buffer\.subarray\(offset,offset\+length\);"
                   r"node\.usedBytes=length;return length\}"))


class Unmendable(Exception):
    pass


# Emscripten's _emscripten_resize_heap: each try grows to the larger of what is
# asked and a fifth over the heap (a tenth, a twentieth on the tries after a
# refusal), that fifth at most 96 MB past the ask. Kept at 8 MB past it.
UNGROWN = "overGrownHeapSize=Math.min(overGrownHeapSize,requestedSize+100663296)"
GROWN = "overGrownHeapSize=Math.min(overGrownHeapSize,requestedSize+8388608)"


# The threaded engine's shared Wasm memory as Godot builds it: 32 MB at first (initial_memory=32), grown by
# the heap's ask. An Android phone's V8 runs Wasm with no trap handler (v8 src/trap-handler/trap-handler.h:
# "The V8 trap handler should not be enabled on Android"), so each thread checks its accesses against a
# memory size of its own, and a shared memory grown on one thread reaches the others only at their next
# interrupt (BackingStore::BroadcastSharedWasmMemoryGrow); and 32-bit Chrome reserves a shared memory 1 GiB
# at most, less when it cannot find that much in one piece (WasmMemoryObject::New, AllocateWasmMemory).
# Two Android phones lost the studio inside dlmalloc on 12-23 (androidmem): a malloc that returned null,
# and an out-of-bounds access in emscripten_builtin_malloc. A phone's walk grew it 15 times in the start
# (32 -> 495 MB) and once more a minute after the studio showed, as Build your first model began
# (-> 591), the same at a phone's ratio 3 as at 1. Made at 768 MB, a visit like that never grows it.
# Where a browser will not make that much in one piece, 512, then Godot's 32 (as before) are tried.
UNRESERVED = 'var INITIAL_MEMORY=Module["INITIAL_MEMORY"]||33554432;'
RESERVED = 'var INITIAL_MEMORY=Module["INITIAL_MEMORY"]||805306368;'
UNMADE = "wasmMemory=new WebAssembly.Memory({initial:INITIAL_MEMORY/65536,maximum:32768,shared:true})"
MADE = ("for(var bwSizes=[INITIAL_MEMORY,536870912,33554432].filter(function(s,i,a){return i==0||s<a[0]}),bwTried=0;;"
        "bwTried++){try{wasmMemory=new WebAssembly.Memory({initial:bwSizes[bwTried]/65536,maximum:32768,shared:true});"
        "break}catch(e){if(bwTried+1>=bwSizes.length)throw e}}")
RESERVES = ((UNRESERVED, RESERVED), (UNMADE, MADE))


# Godot's GodotFS.sync (library_godot_os.js), as 4.7.2 builds it: one FS.syncfs,
# its error said by its message, and resolved.
UNSAVED = ("sync:function(){if(GodotFS._syncing){GodotRuntime.error(\"Already syncing!\");return Promise.resolve()}"
           "GodotFS._syncing=true;return new Promise(function(resolve,reject){FS.syncfs(false,function(error){"
           "if(error){GodotRuntime.error(`Failed to save IDB file system: ${error.message}`)}"
           "GodotFS._syncing=false;resolve(error)})})},")
# Saved again after each wait while it fails; said, and told to the page, once it is done.
SAVED = ("sync:function(){if(GodotFS._syncing){GodotRuntime.error(\"Already syncing!\");return Promise.resolve()}"
         "GodotFS._syncing=true;return new Promise(function(resolve,reject){var waits=[100,500,2000,5000],tries=0;"
         "var save=function(){FS.syncfs(false,function(error){"
         "if(error&&tries<waits.length){setTimeout(save,waits[tries++]);return}"
         "var said=error?String(error.name||\"Error\")+(error.errno!==undefined?\" errno \"+error.errno:\"\")"
         "+(error.message?\": \"+error.message:\"\"):\"\";"
         "if(error){GodotRuntime.error(`Failed to save IDB file system: ${said}`)}"
         "try{if(typeof window!==\"undefined\"&&window.brickworksSaved){window.brickworksSaved(said,tries)}}catch(e){}"
         "GodotFS._syncing=false;resolve(error)})};save()})},")


# Godot's loader (platform/web/js/engine/preloader.js and engine.js, not
# minified) hands WebAssembly.instantiateStreaming a Response it made itself:
# the fetched one's body piped through a stream that counts its bytes, then
# cloned into another with the type said again. A made Response has no URL,
# and Chromium keeps a module's compiled code (V8's code cache, TurboFan's
# code for what ran hot) only against the URL of the response it was compiled
# from, so every return compiled the engine again in Liftoff and ran the
# scripts' compile in it (speed7). Mended in both engines: the fetched
# response itself is handed over, its bytes counted on a clone of it for the
# page's bar, when it has a URL and says application/wasm (as deploy.sh and
# serve.py send it), and as before when not.
UNHANDED = ("\t\t\tconst tr = getTrackedResponse(response, tracker[file]);\n"
            "\t\t\tif (raw) {\n\t\t\t\treturn Promise.resolve(tr);\n\t\t\t}\n")
HANDED = ("\t\t\tif (raw && response.url && (response.headers.get('content-type') || '').toLowerCase() === 'application/wasm') {\n"
          "\t\t\t\tconst status = tracker[file];\n"
          "\t\t\t\tconst counted = response.clone().body.getReader();\n"
          "\t\t\t\tconst count = function () {\n"
          "\t\t\t\t\treturn counted.read().then(function (result) {\n"
          "\t\t\t\t\t\tif (result.value) {\n\t\t\t\t\t\t\tstatus.loaded += result.value.length;\n\t\t\t\t\t\t}\n"
          "\t\t\t\t\t\tif (result.done) {\n\t\t\t\t\t\t\tstatus.done = true;\n\t\t\t\t\t\t\treturn null;\n\t\t\t\t\t\t}\n"
          "\t\t\t\t\t\treturn count();\n"
          "\t\t\t\t\t});\n"
          "\t\t\t\t};\n"
          "\t\t\t\tcount().catch(function () {\n\t\t\t\t\tstatus.done = true;\n\t\t\t\t});\n"
          "\t\t\t\treturn Promise.resolve(response);\n"
          "\t\t\t}\n") + UNHANDED
UNPASSED = ("\t\t\t\t\t\t\tconst cloned = new Response(response.clone().body, "
            "{ 'headers': [['content-type', 'application/wasm']] });\n")
PASSED = ("\t\t\t\t\t\t\tconst cloned = response.url && (response.headers.get('content-type') || '').toLowerCase() === "
          "'application/wasm' ? response\n\t\t\t\t\t\t\t\t: new Response(response.clone().body, "
          "{ 'headers': [['content-type', 'application/wasm']] });\n")


# Godot's loader never tells the page its engine did not come (loadsilent,
# 2026-12-23). engine.js's doInit waits on the wasm's fetch, the module and
# its file system with a then and no rejection, inside a promise of its own:
# a wasm that answered 404 or failed four times over, or a module that could
# not be compiled from it (its body cut short), left init's promise waiting
# for ever, the rejection unheard, and the page at "Fetching parts…" with no
# other word (trapgap's starttrap case 5: 174 s). config.js's instantiateWasm
# hands the module a failure nobody hears the same way, and preloader.js's
# counting stream never closes or errors when its body is cut short, so the
# pack's arrayBuffer() waits for ever too. Mended in both engines: each
# failure rejects init's promise, or the pack's, and so the start's
# (src/boot/shell.html startEngine), where the page says what did not come.
UNCLOSED = ("\t\t\t\tonloadprogress(reader, controller).then(function () {\n"
            "\t\t\t\t\tcontroller.close();\n\t\t\t\t});\n")
CLOSED = ("\t\t\t\tonloadprogress(reader, controller).then(function () {\n"
          "\t\t\t\t\tcontroller.close();\n\t\t\t\t}, function (error) {\n\t\t\t\t\tcontroller.error(error);\n\t\t\t\t});\n")
UNTOLD = "getModuleConfig = function (loadPath, response) {\n"
TOLD = "getModuleConfig = function (loadPath, response, failed) {\n"
UNHEARD = ("\t\t\t\t\tWebAssembly.instantiateStreaming(Promise.resolve(r), imports).then(done);\n"
           "\t\t\t\t} else {\n\t\t\t\t\tr.arrayBuffer().then(function (buffer) {\n"
           "\t\t\t\t\t\tWebAssembly.instantiate(buffer, imports).then(done);\n\t\t\t\t\t});\n")
HEARD = ("\t\t\t\t\tWebAssembly.instantiateStreaming(Promise.resolve(r), imports).then(done, failed);\n"
         "\t\t\t\t} else {\n\t\t\t\t\tr.arrayBuffer().then(function (buffer) {\n"
         "\t\t\t\t\t\tWebAssembly.instantiate(buffer, imports).then(done, failed);\n\t\t\t\t\t}, failed);\n")
UNASKED = "Godot(me.config.getModuleConfig(loadPath, cloned)).then(function (module) {\n"
ASKED = "Godot(me.config.getModuleConfig(loadPath, cloned, reject)).then(function (module) {\n"
UNREJECTED = ("\t\t\t\t\t\t\t\t\tresolve();\n\t\t\t\t\t\t\t\t});\n\t\t\t\t\t\t\t});\n\t\t\t\t\t\t});\n"
              "\t\t\t\t\t});\n\t\t\t\t}\n\t\t\t\tpreloader.setProgressFunc(")
REJECTED = ("\t\t\t\t\t\t\t\t\tresolve();\n\t\t\t\t\t\t\t\t}, reject);\n\t\t\t\t\t\t\t}, reject);\n\t\t\t\t\t\t}, reject);\n"
            "\t\t\t\t\t});\n\t\t\t\t}\n\t\t\t\tpreloader.setProgressFunc(")
SETTLES = ((UNCLOSED, CLOSED), (UNTOLD, TOLD), (UNHEARD, HEARD), (UNASKED, ASKED), (UNREJECTED, REJECTED))


def settle(text: str) -> tuple[str, str]:
    """The script with every failure of the engine's own files heard by the start, and what was done."""
    counts = [(text.count(old), text.count(new)) for old, new in SETTLES]
    if all(found == (0, 1) for found in counts):
        return text, "already mended (a file that does not come fails the start)"
    if any(found != (1, 0) for found in counts):
        raise Unmendable(f"expected Godot's loader as 4.7.2 writes it, each place once, found {counts} "
                         "(unmended, mended): a template this does not know; read its "
                         "platform/web/js/engine/preloader.js, engine.js and config.js")
    for old, new in SETTLES:
        text = text.replace(old, new)
    return text, "mended the loader: an engine file that does not come, or comes cut short, fails the start"


def hand_over(text: str) -> tuple[str, str]:
    """The script with the fetched wasm handed to instantiateStreaming, and what was done."""
    counts = (text.count(HANDED), text.count(UNHANDED), text.count(PASSED), text.count(UNPASSED))
    if counts == (1, 1, 1, 0):
        return text, "already mended (the wasm handed over as fetched)"
    if counts != (0, 1, 0, 1):
        raise Unmendable(f"expected Godot's loadFetch and doInit as 4.7.2 writes them once each, found {counts} "
                         "(mended, unmended, handed, unhanded): a template this does not know; read its "
                         "platform/web/js/engine/preloader.js and engine.js")
    return (text.replace(UNHANDED, HANDED).replace(UNPASSED, PASSED),
            "mended the wasm's hand-over: compiled from the response as fetched, so the browser keeps its code")


def mend(text: str) -> tuple[str, str]:
    """The script with copy_to_fs's write owned, the heap grown to what is
    asked and a failed save saved again, and what was done."""
    owned, said = _own(text)
    grown, grew = _grow(owned)
    saved, saves = _save(grown)
    return saved, f"{said}; {grew}; {saves}"


def _save(text: str) -> tuple[str, str]:
    old, new = text.count(UNSAVED), text.count(SAVED)
    if (old, new) == (0, 1):
        return text, "already mended (a failed save is saved again)"
    if (old, new) != (1, 0):
        raise Unmendable(f"expected GodotFS.sync as 4.7.2 builds it once, found {old}, and {new} mended: "
                         "a template this does not know; read its platform/web/js/libs/library_godot_os.js")
    return text.replace(UNSAVED, SAVED), "mended GodotFS.sync: a failed save is saved again, and said if it keeps failing"


def _grow(text: str) -> tuple[str, str]:
    old, new = text.count(UNGROWN), text.count(GROWN)
    if (old, new) == (0, 1):
        return text, "already mended (the heap grows to what is asked)"
    if (old, new) != (1, 0):
        raise Unmendable(f"expected _emscripten_resize_heap's {UNGROWN!r} once, found {old}, and {new} mended: "
                         "a template this does not know; read Emscripten's src/lib/libcore.js")
    return text.replace(UNGROWN, GROWN), "mended the heap's growth: what is asked and 8 MB, not a fifth more"


def reserve(text: str) -> tuple[str, str]:
    """The threaded engine's script with its shared memory made at 768 MB (512, then 32, where the
    browser will not make that), and what was done."""
    counts = [(text.count(old), text.count(new)) for old, new in RESERVES]
    if all(found == (0, 1) for found in counts):
        return text, "already mended (the shared memory is made at 768 MB)"
    if any(found != (1, 0) for found in counts):
        raise Unmendable(f"expected the threaded engine's initMemory as 4.0.20 builds it, each place once, found "
                         f"{counts} (unmended, mended): a template this does not know; read Emscripten's "
                         "src/runtime_init_memory.js")
    for old, new in RESERVES:
        text = text.replace(old, new)
    return text, "mended the shared memory: made at 768 MB (512, then 32, where refused), not grown from 32"


def _own(text: str) -> tuple[str, str]:
    """The script with copy_to_fs's write owned, and what was done."""
    where = text.find(WHERE)
    if where < 0 or text.count(WHERE) != 1:
        raise Unmendable(f"expected Godot's copy_to_fs once, found it {text.count(WHERE)} times")
    for part in OWNS:
        found = len(part.findall(text))
        if found != 1:
            raise Unmendable(f"expected MEMFS.write's canOwn branch as Emscripten 4.0.20 builds it "
                             f"({part.pattern[:48]}...) once, found it {found} times")
    end = text.find("}};", where)
    body = text[where:end + 2]
    old, new = body.count(UNMENDED), body.count(MENDED)
    if (old, new) == (0, 1):
        return text, "already mended (copy_to_fs's write is owned)"
    if (old, new) != (1, 0) or text.count(UNMENDED) != 1:
        raise Unmendable(f"expected copy_to_fs to end with {UNMENDED!r} once, found {old} unmended and {new} "
                         "mended: a template this does not know; read its platform/web/js/libs/library_godot_os.js")
    mended = text[:where] + body.replace(UNMENDED, MENDED) + text[end + 2:]
    if mended.count(MENDED) != 1 or UNMENDED in mended or len(mended) != len(text) + len(MENDED) - len(UNMENDED):
        raise Unmendable("the mended script does not read back as mended")
    return mended, "mended copy_to_fs: the file system keeps the bytes it is handed"


def main(argv: list[str]) -> int:
    threaded = len(argv) == 3 and argv[1] == "--threaded"
    if len(argv) != 2 and not threaded:
        print((__doc__ or "").strip().splitlines()[0])
        print("usage: python3 tools/web/engine_js_fix.py [--threaded] path/to/index.js")
        return 2
    path = Path(argv[-1])
    text = path.read_text(encoding="utf-8")
    try:
        mended, said = _save(text) if threaded else mend(text)
        mended, handed = hand_over(mended)
        mended, settled = settle(mended)
        said = f"{said}; {handed}; {settled}"
        if threaded:
            mended, reserved = reserve(mended)
            said = f"{said}; {reserved}"
    except Unmendable as why:
        print(f"engine_js_fix: {path}: FAILED: {why}")
        return 1
    if mended != text:
        temp = path.with_name(path.name + ".mending")
        temp.write_text(mended, encoding="utf-8")
        os.replace(temp, path)
    print(f"engine_js_fix: {path}: {said}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
