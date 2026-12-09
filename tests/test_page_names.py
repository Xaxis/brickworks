"""The names the app's code puts on the page (window.brickworks*): no name is
owned twice over as two different things.

pfrev4 F1 (2026-11-30): src/main.gd put its reader of the tab's own files, a
function, at window.brickworksHolds, the name GpuFence._tell_page
(src/render/gpu_fence.gd) already kept its record of each time the drawing was
held under, an array. Every let_go then threw "h.push is not a function" on
every studio load, and the record the timing tools read was gone. Each half
passed its own checks; only the two read together showed it.

Every assignment to a window.brickworks* name in src/ is read: JavaScript in
GDScript strings, GDScript's own (JavaScriptBridge.get_interface("window")),
the page (shell.html) and page_tracer.js. Each one's kind is read from what is
assigned: a function, an array, an object, a string, a number, a boolean, the
browser window a tab opened, or a clear (null, undefined), which fits any.
A name assigned in two or more files must be one kind in all of them, every
one of them readable; a name assigned in one file must not be two known kinds
there. A third use of a name as something else fails here.
"""

from __future__ import annotations

import functools
import re
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"

# Receivers of a .brickworksX that are not the page's window.
NOT_WINDOW = {"GodotFS", "node"}
# The text after the = is looked at, not taken, so a second assignment on the
# line (a = b = c) is read too.
ASSIGN = re.compile(r"(?P<recv>[\w$]+|\))\s*\.\s*(?P<name>brickworks[A-Z]\w*)\s*(?:\|\|=|\?\?=|=(?![=>]))(?=(?P<rhs>.*))")


def kind(rhs: str, gdscript: bool, own: bool) -> str:
    """What [rhs], the text after an assignment's =, puts there. [gdscript]:
    the line is in a .gd file; [own]: GDScript's own assignment (not
    JavaScript in one of its strings)."""
    r = rhs.strip()
    fallback = re.match(r"(?:window|w)\.brickworks\w+\s*\|\|\s*(.*)", r)
    if fallback:
        return kind(fallback.group(1), gdscript, own)
    if re.match(r"(?:null|undefined)\b", r):
        return "clear"
    if re.match(r"(?:async\s+)?function\b|\([^()]*\)\s*=>|[A-Za-z_$][\w$]*\s*=>", r):
        return "function"
    if r.startswith("["):
        return "array"
    if r.startswith("{"):
        return "object"
    if re.match(r"(?:true|false)\b|[\w.]+\s*===", r):
        return "boolean"
    if re.match(r"-?\d|(?:Date|performance)\.now\(\)|%d", r):
        return "number"
    if re.match(r"['`]|\\\"", r) or (r.startswith('"') and not gdscript):
        return "string"
    # A tab window.open made, or a frame's own window (BookletTab.open_frame:
    # the booklet drawn in a frame of the app's page): either is a window.
    if r.startswith("window.open(") or re.match(r"[A-Za-z_$][\w$.]*\.contentWindow\b", r):
        return "window"
    if own and re.fullmatch(r"[A-Za-z_][\w.]*", r):
        # A JavaScriptBridge.create_callback the app holds.
        return "function"
    # A value spliced in (%s, a GDScript string ended and joined), or a
    # variable: its kind is not in the text.
    return "unread"


def assignments(path: Path, text: str) -> list[tuple[str, str, int, str]]:
    """[(name, kind, line, text)] of every window.brickworks* assignment."""
    gdscript = path.suffix == ".gd"
    found = []
    for number, line in enumerate(text.splitlines(), 1):
        if "brickworks" not in line:
            continue
        stripped = line.strip()
        if stripped.startswith(("#", "//", "*", "/*", "<!--")):
            continue
        for match in ASSIGN.finditer(line):
            recv = match.group("recv")
            if recv in NOT_WINDOW:
                continue
            own = gdscript and (recv in (")", "_window")) and not line[:match.start()].count('"') % 2
            found.append((match.group("name"), kind(match.group("rhs"), gdscript, own), number, stripped))
    return found


def page_files() -> list[Path]:
    return sorted(p for p in SRC.rglob("*") if p.suffix in (".gd", ".html", ".js", ".mjs") and p.is_file())


def owners(files: dict[str, str]) -> dict[str, dict[str, list[tuple[str, int, str]]]]:
    """name -> file -> [(kind, line, text)]."""
    table: dict[str, dict[str, list[tuple[str, int, str]]]] = defaultdict(lambda: defaultdict(list))
    for label, text in files.items():
        for name, what, number, line in assignments(Path(label), text):
            table[name][label].append((what, number, line))
    return table


def clashes(table: dict[str, dict[str, list[tuple[str, int, str]]]]) -> list[str]:
    said = []
    for name, by_file in sorted(table.items()):
        sites = [(label, what, number, line) for label, rows in by_file.items() for what, number, line in rows]
        kinds = {what for _, what, _, _ in sites if what not in ("clear", "unread")}
        if len(by_file) > 1:
            unread = [s for s in sites if s[1] == "unread"]
            if len(kinds) > 1 or unread:
                said.append(f"window.{name} is assigned in {len(by_file)} files as "
                            + ", ".join(f"{what} ({label}:{number})" for label, what, number, _ in sites)
                            + (": one name, two things" if len(kinds) > 1 else
                               ": its kind is not readable where more than one file owns it"))
        elif len(kinds) > 1:
            said.append(f"window.{name} is assigned as " + ", ".join(
                f"{what} ({label}:{number})" for label, what, number, _ in sites) + ": one name, two things")
    return said


@functools.cache
def source_table() -> dict[str, dict[str, list[tuple[str, int, str]]]]:
    return owners({str(p.relative_to(ROOT)): p.read_text(encoding="utf-8", errors="replace") for p in page_files()})


def test_no_page_name_is_two_things():
    said = clashes(source_table())
    assert not said, ("Give each its own name (pfrev4 F1: main.gd's reader at gpu_fence.gd's "
                      "window.brickworksHolds made every let_go throw):\n" + "\n".join(said))


def test_it_reads_the_names_there_are():
    # Not vacuous: the scan finds the page's names and reads their kinds.
    table = source_table()
    assert len(table) >= 80, sorted(table)
    expected = {
        ("brickworksHolds", "src/render/gpu_fence.gd"): {"array"},
        ("brickworksFileHeld", "src/main.gd"): {"function"},
        ("brickworksWrote", "src/boot/shell.html"): {"function"},
        ("brickworksKeepNow", "src/main.gd"): {"function"},
        ("brickworksFences", "src/render/gpu_fence.gd"): {"object"},
        ("brickworksBoot", "src/boot/brickworks_loop.gd"): {"object"},
        ("brickworksTracerState", "src/render/page_tracer.js"): {"string"},
        ("brickworksLots", "src/net/lot_pictures.gd"): {"clear"},
        ("brickworksBooklet", "src/net/booklet_tab.gd"): {"window", "clear"},
    }
    got = {key: {what for what, _, _ in table[key[0]][key[1]]} for key in expected}
    assert got == expected
    assert "brickworksInTurn" not in table and "brickworksKeptOut" not in table


def test_the_holds_clash_of_9d26242ee_is_caught():
    # src/main.gd and src/render/gpu_fence.gd as phonefeel4 (9d26242ee) had them.
    main = '''const _PAGE_READS_FILES := """(function () {
	if (typeof FS === 'undefined' || typeof GodotFS === 'undefined') return false;
	window.brickworksHolds = function (path, size) {
		let stat;
	};
	return true;
})()"""
'''
    fence = '''static func _tell_page(ms: int) -> void:
	JavaScriptBridge.eval(("(function (w) { var h = w.brickworksHolds || (w.brickworksHolds = []);"
		+ " h.push([%d, %d]); if (h.length > 200) h.splice(0, h.length - 200); })(window)")
		% [_held_from, ms], true)
'''
    said = clashes(owners({"src/main.gd": main, "src/render/gpu_fence.gd": fence}))
    assert len(said) == 1 and "brickworksHolds" in said[0] and "one name, two things" in said[0], said
    # A third file clearing it, or keeping the same array, is no clash.
    same = 'JavaScriptBridge.eval("window.brickworksHolds = null", true)\n'
    assert clashes(owners({"src/render/gpu_fence.gd": fence, "src/x.gd": same})) == []
    # A third file whose value cannot be read where two own it is.
    spliced = 'JavaScriptBridge.eval("window.brickworksHolds = %s" % said, true)\n'
    assert len(clashes(owners({"src/render/gpu_fence.gd": fence, "src/x.gd": spliced}))) == 1


if __name__ == "__main__":
    for name, by_file in sorted(source_table().items()):
        print(name, "; ".join(f"{label}: {','.join(sorted({w for w, _, _ in rows}))}" for label, rows in sorted(by_file.items())))
