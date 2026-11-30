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

  python3 tools/web/engine_js_fix.py build/web/index.js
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


def mend(text: str) -> tuple[str, str]:
    """The script with copy_to_fs's write owned and the heap grown to what is
    asked, and what was done."""
    owned, said = _own(text)
    grown, grew = _grow(owned)
    return grown, f"{said}; {grew}"


def _grow(text: str) -> tuple[str, str]:
    old, new = text.count(UNGROWN), text.count(GROWN)
    if (old, new) == (0, 1):
        return text, "already mended (the heap grows to what is asked)"
    if (old, new) != (1, 0):
        raise Unmendable(f"expected _emscripten_resize_heap's {UNGROWN!r} once, found {old}, and {new} mended: "
                         "a template this does not know; read Emscripten's src/lib/libcore.js")
    return text.replace(UNGROWN, GROWN), "mended the heap's growth: what is asked and 8 MB, not a fifth more"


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
    if len(argv) != 2:
        print((__doc__ or "").strip().splitlines()[0])
        print("usage: python3 tools/web/engine_js_fix.py path/to/index.js")
        return 2
    path = Path(argv[1])
    text = path.read_text(encoding="utf-8")
    try:
        mended, said = mend(text)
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
