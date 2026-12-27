"""No static var may keep a lambda: one kept there corrupts the heap at quit.

A GDScript static var lives until the engine unloads the scripts, after the
tree and after the script that made the lambda. Freed then, a lambda in a
static (a Callable, a list's action, a connection to a static object's
signal) aborts the app as it quits: "malloc_consolidate(): unaligned fastbin
chunk" or "corrupted size vs. prev_size", exit 250 through probe.sh. It
happened three times: a probe's hook in SaveTo (export193, 2026-10-23), the
sound hub kept safe only by a comment saying "never a lambda" (buildsound),
and the bell's list keeping main.gd's lambda for a note's button, which
aborted every quit of the desktop app (quitcrash, 2026-12-07). A three-file
repro showed a static holding a Node, or a method's Callable, quits cleanly,
and one holding another script's lambda, directly or by a signal of the
object it holds, aborts every time.

So every static var in src/ is read: one typed Callable (or a list of
them), or holding an object whose class takes Callables in (a signal, or a
member typed Callable), fails, unless it is a property whose value lives on
the app's tree (TreeKept, src/core/tree_kept.gd) or is named below with why
it is safe.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# path:var -> why its object never keeps another script's lambda past the tree.
SAFE = {
    "src/assembly/split_merge.gd:_for":
        "the catalogue, compared by identity; its signals are connected by methods and self lambdas,"
        " let go with their nodes",
    "src/assembly/mirror.gd:_indexed": "the catalogue, as split_merge.gd:_for",
    "src/collection/collection.gd:_sized_for": "the catalogue, as split_merge.gd:_for",
    "src/ai/rounds.gd:_parts": "the catalogue, as split_merge.gd:_for",
    "src/net/model_library.gd:_inventories": "SetInventories' one signal is awaited, never connected",
    "src/net/page_fetch.gd:_the": "the web build's alone, whose page is closed, never quit by the engine",
    "src/prints/stickers.gd:_drawn": "its BrickGrid's measure is stickers.gd's own lambda, freed with this static",
    "src/render/fiber.gd:_running": "held only while a run is under way, and null again at its end",
    "src/parts/part_words.gd:name_of": "only ever a method of the catalogue (PartLibrary._name_of), set as it"
        " loads: a method's Callable is an object id and a name, never a lambda",
    "src/assembly/assemblies.gd:labelled": "only ever a method of the shell (Shell._copy_label), set as it"
        " builds and let go in its _exit_tree: a method's Callable is an object id and a name, never a lambda",
    "src/parts/model_store.gd:brought_opened": "only ever a method of Main (Main._credit_from_disk), set as"
        " its UI builds: a method's Callable is an object id and a name, never a lambda",
}

STATIC = re.compile(r"^static var (\w+)\s*(?::\s*([^=:\n]*[^=:\s]))?\s*(:=|=|:)?\s*(.*)$")
CALLABLES = re.compile(r"^(Callable|Array\[Callable\]|Dictionary\[[^\]]*Callable\])$")


def without_comment(line: str) -> str:
    """[param line] up to a # that is not in a string."""
    quote = ""
    i = 0
    while i < len(line):
        c = line[i]
        if quote:
            if c == "\\":
                i += 1
            elif c == quote:
                quote = ""
        elif c in "\"'":
            quote = c
        elif c == "#":
            return line[:i]
        i += 1
    return line


def takes_callables(body: list[str], indent: str) -> bool:
    """Whether a class whose own lines at [param indent] are [param body] declares a signal or a Callable member."""
    for line in body:
        if not line.startswith(indent) or line[len(indent):len(indent) + 1] in ("\t", " "):
            continue
        own = line[len(indent):]
        if own.startswith("signal ") or re.match(r"var \w+\s*:\s*(Callable|Array\[Callable\])\b", own):
            return True
    return False


def holder_classes(files: dict[str, str]) -> set[str]:
    """The names (class_name, inner class, and Outer.Inner) of every reference-counted class that
    takes Callables in. A Node's are let go with the tree (or never, if it is not in one), so a
    static holding one is safe."""
    takes: set[str] = set()
    base: dict[str, str] = {}
    for text in files.values():
        lines = text.split("\n")
        named = re.search(r"^class_name\s+(\w+)", text, re.M)
        if named:
            extends = re.search(r"^extends\s+([\w.]+)", text, re.M)
            base[named.group(1)] = extends.group(1) if extends else "RefCounted"
            if takes_callables(lines, ""):
                takes.add(named.group(1))
        for at, line in enumerate(lines):
            inner = re.match(r"^class (\w+)(?:\s+extends\s+([\w.]+))?", line)
            if not inner:
                continue
            body: list[str] = []
            for rest in lines[at + 1:]:
                if rest.strip() and not rest.startswith(("\t", " ")):
                    break
                body.append(rest)
            extends = inner.group(2) or next(
                (m.group(1) for m in (re.match(r"\textends\s+([\w.]+)", b) for b in body) if m), "RefCounted")
            names = [inner.group(1)] + ([named.group(1) + "." + inner.group(1)] if named else [])
            for name in names:
                base.setdefault(name, extends)
                if takes_callables(body, "\t"):
                    takes.add(name)

    def counted(name: str) -> bool:
        for _ in range(32):
            if name not in base:
                return name in ("RefCounted", "Resource")
            name = base[name]
        return False

    return {name for name in takes if counted(name)}


def risky_statics(files: dict[str, str]) -> list[str]:
    """Each static var that may keep a lambda past the tree: "path:line: text"."""
    holders = holder_classes(files)
    found: list[str] = []
    for path, text in sorted(files.items()):
        for n, raw in enumerate(text.split("\n"), 1):
            m = STATIC.match(without_comment(raw).rstrip())
            if not m:
                continue
            name, typed, op, value = m.group(1), (m.group(2) or "").strip(), m.group(3) or "", m.group(4)
            if op == ":" and not value:
                continue  # a property: get and set say where its value lives
            if not typed:
                made = re.match(r"([\w.]+)\.new\(", value)
                typed = made.group(1) if made else ""
            if CALLABLES.match(typed) or typed in holders:
                if "%s:%s" % (path, name) not in SAFE:
                    found.append("%s:%d: %s" % (path, n, raw.strip()))
    return found


def sources() -> dict[str, str]:
    return {str(p.relative_to(ROOT)): p.read_text(encoding="utf-8", errors="replace")
            for p in sorted((ROOT / "src").rglob("*.gd"))}


def test_finds_each_way_round():
    planted = {
        "src/a.gd": "\n".join([
            "class_name Hub",
            "extends RefCounted",
            "signal fired",
            "static var _hub: Hub = null",
            "static var _made := Hub.new()",
            "static var hook: Callable = Callable(OS, \"shell_open\")",
            "static var waiting: Array[Callable] = []",
            "static var kept: Callable:",
            "\tget:",
            "\t\treturn Callable()",
            "static var plain: Control = null",
            "static var count: int = 0",
            "class Box:",
            "\tvar act: Callable",
            "static var box: Box = null",
            "# static var said: Callable",
            "class Ender extends Node:",
            "\tsignal ended",
            "static var ender: Ender = null",
        ]),
        "src/b.gd": "class_name Plain\nextends RefCounted\nvar n: int = 0\nstatic var one: Plain = null\n"
                    "static var boxed: Hub.Box = null\n",
    }
    found = [line.split(":")[1] for line in risky_statics(planted)]
    assert found == ["4", "5", "6", "7", "15"] + ["5"], risky_statics(planted)


def test_every_safe_entry_is_still_there():
    files = sources()
    for key in SAFE:
        path, name = key.split(":")
        assert path in files and re.search(r"^static var %s\b" % name, files[path], re.M), key


def test_no_static_keeps_a_lambda():
    found = risky_statics(sources())
    assert not found, (
        "A static var that may keep a lambda past the tree aborts the app at quit. Keep it on the tree "
        "(TreeKept.one) or say in SAFE why it never holds one:\n  " + "\n  ".join(found))
