#!/usr/bin/env python3
"""wasm_frames.py: name the wasm frames of a crash the studio's page told.

A crash on /admin (Feedback, Crashes; api/_crash.js, nullfn 2026-12-12)
carries the browser's stack, whose engine frames read
`wasm-function[N]:0xOFFSET`: N is the function's index in the engine's
wasm, imports counted first; OFFSET is the byte in the whole file. Our web
template (tools/web/engine_template.sh) has no name section, so N alone says
nothing. This reads the template's godot.wasm itself and, for each frame:

  - an import (N below the imported functions' count): its module and name,
    which is the JavaScript the engine was calling (a GL call, a file call);
  - a function of the engine's own: its index among them (binaryen's $D, as
    wasm-dis numbers them), its size, whether OFFSET falls inside its body
    (so the stack and the template agree), the imports it calls (hints: a
    function calling glTexImage2D is the renderer's), and its name from a
    symbol map when one is given (--symbols: emscripten's `N:name` lines,
    written by a build linked with --emit-symbol-map), demangled by c++filt
    where there is one.

  python3 tools/web/wasm_frames.py STACK.txt [--template ZIP_OR_WASM] [--symbols MAP]
  python3 tools/web/wasm_frames.py - < stack.txt
  python3 tools/web/wasm_frames.py --crash crash.json   (a row of /api/admin?op=crashes)

With no --template: build/engine/web_release.zip in this checkout, else the
newest template built here (~/.cache/brickworks/engine/templates/*/), which
is the build export.sh ships; give the crash's own engine when it was another.
"""
from __future__ import annotations

import argparse
import glob
import io
import json
import os
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FRAME = re.compile(r"wasm-function\[(\d+)\](?::0x([0-9a-fA-F]+))?")


def leb(data: bytes, at: int) -> tuple[int, int]:
    value = shift = 0
    while True:
        byte = data[at]
        at += 1
        value |= (byte & 0x7F) << shift
        shift += 7
        if byte < 0x80:
            return value, at


def name_at(data: bytes, at: int) -> tuple[str, int]:
    size, at = leb(data, at)
    return data[at:at + size].decode("utf-8", "replace"), at + size


class Module:
    """The parts of a wasm file a frame needs: its imported functions, and
    where each defined function's body starts and ends."""

    def __init__(self, data: bytes, named: dict[str, str] | None = None):
        if data[:4] != b"\0asm":
            raise ValueError("not a wasm file")
        self.data = data
        # An import's minified field, as godot.js names it (import_names).
        self.named = named or {}
        self.imports: list[str] = []
        self.bodies: list[tuple[int, int]] = []
        at = 8
        while at < len(data):
            section = data[at]
            size, at = leb(data, at + 1)
            end = at + size
            if section == 2:
                count, p = leb(data, at)
                for _ in range(count):
                    module, p = name_at(data, p)
                    field, p = name_at(data, p)
                    kind = data[p]
                    p += 1
                    if kind == 0:
                        _, p = leb(data, p)
                        said = self.named.get(field)
                        self.imports.append(f"{module}.{field}" + (f" ({said})" if said else ""))
                    elif kind == 1:
                        p += 1
                        flags, p = leb(data, p)
                        _, p = leb(data, p)
                        if flags & 1:
                            _, p = leb(data, p)
                    elif kind == 2:
                        flags, p = leb(data, p)
                        _, p = leb(data, p)
                        if flags & 1:
                            _, p = leb(data, p)
                    elif kind == 3:
                        p += 2
                    elif kind == 4:
                        p += 1
                        _, p = leb(data, p)
            elif section == 10:
                count, p = leb(data, at)
                for _ in range(count):
                    body, p = leb(data, p)
                    self.bodies.append((p, p + body))
                    p += body
            at = end

    def calls(self, defined: int, most: int = 12) -> list[str]:
        """The imports a defined function's body calls (opcode 0x10 with an
        import's index), by a plain scan: hints, not proof."""
        start, end = self.bodies[defined]
        seen: list[str] = []
        at = start
        while at < end - 1:
            if self.data[at] == 0x10:
                try:
                    index, after = leb(self.data, at + 1)
                except IndexError:
                    break
                if index < len(self.imports) and self.imports[index] not in seen:
                    seen.append(self.imports[index])
                    if len(seen) >= most:
                        break
                at = after
            else:
                at += 1
        return seen


def template_wasm(given: str | None) -> tuple[bytes, str, str]:
    """The template's wasm, where it was found, and its godot.js (beside it
    in the zip, or a .js beside a .wasm given), which names the imports."""
    candidates = [given] if given else [str(ROOT / "build/engine/web_release.zip")] + sorted(
        glob.glob(os.path.expanduser("~/.cache/brickworks/engine/templates/*/web_release.zip")), key=os.path.getmtime,
        reverse=True)
    for path in candidates:
        if path and os.path.exists(path):
            if path.endswith(".zip"):
                with zipfile.ZipFile(path) as bundle:
                    return bundle.read("godot.wasm"), path, bundle.read("godot.js").decode("utf-8", "replace")
            script = Path(path).with_suffix(".js")
            return Path(path).read_bytes(), path, script.read_text(errors="replace") if script.exists() else ""
    raise SystemExit("wasm_frames: no template found (--template ZIP_OR_WASM)")


def import_names(script: str) -> dict[str, str]:
    """emscripten's minified import fields and the JavaScript each is
    (godot.js: wasmImports={md:___call_sighandler,...})."""
    found = re.search(r"wasmImports\s*=\s*\{([^}]*)\}", script)
    if not found:
        return {}
    return {key: value for key, value in re.findall(r"([A-Za-z_$][\w$]*)\s*:\s*([A-Za-z_$][\w$]*)", found.group(1))}


def symbols_of(path: str | None) -> dict[int, str]:
    if not path:
        return {}
    out: dict[int, str] = {}
    for line in Path(path).read_text(errors="replace").splitlines():
        index, _, name = line.partition(":")
        if index.strip().isdigit():
            out[int(index)] = name.strip()
    return out


def demangle(names: list[str]) -> list[str]:
    tool = shutil.which("c++filt") or shutil.which("llvm-cxxfilt")
    if not tool or not names:
        return names
    done = subprocess.run([tool], input="\n".join(names), capture_output=True, text=True, timeout=30)
    said = done.stdout.splitlines()
    return said if len(said) == len(names) else names


def frames_of(text: str) -> list[tuple[int, int | None]]:
    return [(int(m.group(1)), int(m.group(2), 16) if m.group(2) else None) for m in FRAME.finditer(text)]


def describe(module: Module, frames: list[tuple[int, int | None]], symbols: dict[int, str]) -> list[str]:
    imported = len(module.imports)
    names = demangle([symbols.get(n, "") for n, _ in frames])
    lines = [f"{imported} imported functions, {len(module.bodies)} of the engine's own"]
    for k, ((n, offset), name) in enumerate(zip(frames, names)):
        where = f"#{k} wasm-function[{n}]" + (f":0x{offset:x}" if offset is not None else "")
        if n < imported:
            lines.append(f"{where}  import {module.imports[n]}")
            continue
        defined = n - imported
        if defined >= len(module.bodies):
            lines.append(f"{where}  not in this template ({len(module.bodies)} functions): another build's frame")
            continue
        start, end = module.bodies[defined]
        inside = "" if offset is None else ("  offset inside its body" if start <= offset < end
                                            else "  OFFSET OUTSIDE ITS BODY: another build's frame?")
        calls = module.calls(defined)
        lines.append(f"{where}  ${defined}  {end - start} bytes{inside}"
                     + (f"  {name}" if name else "")
                     + (f"  calls: {', '.join(calls)}" if calls else ""))
    return lines


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("stack", nargs="?", help="a file holding the stack, or - for standard input")
    parser.add_argument("--crash", help="a crash as /api/admin?op=crashes lists it (JSON: one row, or {crashes:[...]})")
    parser.add_argument("--template", help="the engine template: web_release.zip or its godot.wasm")
    parser.add_argument("--symbols", help="emscripten's symbol map for that template (N:name lines)")
    args = parser.parse_args()
    if args.crash:
        said = json.loads(Path(args.crash).read_text())
        row = said["crashes"][0] if isinstance(said, dict) and "crashes" in said else said
        text = f"{row.get('message', '')}\n{row.get('stack', '')}"
        print(f"crash {row.get('id', '?')} at {row.get('at', '?')}, build {row.get('build', '?')}, "
              f"{row.get('stage', '')}: {row.get('message', '')}")
    elif args.stack in (None, "-"):
        text = sys.stdin.read()
    else:
        text = Path(args.stack).read_text(errors="replace")
    frames = frames_of(text)
    if not frames:
        raise SystemExit("wasm_frames: no wasm-function[N] frame in what was given")
    data, path, script = template_wasm(args.template)
    print(f"template {path}")
    for line in describe(Module(data, import_names(script)), frames, symbols_of(args.symbols)):
        print(line)


if __name__ == "__main__":
    main()
