"""The app says nothing about a model inside the model's text (docbind3).

The autosave's journal (which file the work is, what that held, the bound
name, the document) lives in its own file beside the autosave
(ModelStore.JOURNAL_FILE). docbind put it in the autosave as a first line,
"0 !BRICKWORKS JOURNAL {...}", and every raw read of the autosave or of a copy
of one carried it into a model: Undo of an open, then Save, wrote it as line 1
of the person's file, one more line each round (bindrev2 F1).

So no app script may hold that line's text but the one constant the read
boundary strips older autosaves by (ModelStore.LEGACY_JOURNAL), that constant
is used nowhere but in that boundary (ModelStore.kept_of, which read_kept and
every open read through), and nothing reads the autosave raw. A write path
that could emit the line into a model's bytes fails the build here. The probes
(src/dev) write such autosaves as fixtures.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STORE = ROOT / "src/parts/model_store.gd"
STRING = re.compile(r'"(?:[^"\\\n]|\\.)*"')
RAW_READ = re.compile(r"(get_file_as_bytes|get_file_as_string|copy_absolute|FileAccess\.open)\(\s*autosave\(\)")


def _app_scripts() -> list[Path]:
    return [p for p in sorted((ROOT / "src").rglob("*.gd")) if "dev" not in p.relative_to(ROOT / "src").parts[:1]]


def _code(line: str) -> str:
    """The line without its comment (a # outside a string)."""
    out, quoted = [], False
    for n, char in enumerate(line):
        if char == '"' and (n == 0 or line[n - 1] != "\\"):
            quoted = not quoted
        if char == "#" and not quoted:
            break
        out.append(char)
    return "".join(out)


def _body(text: str, header: str) -> tuple[int, int]:
    """The line span [start, end) of the top-level function beginning with header."""
    lines = text.splitlines()
    start = next(n for n, line in enumerate(lines) if line.startswith(header))
    end = start + 1
    while end < len(lines) and (not lines[end] or lines[end][0] in "\t "):
        end += 1
    return start, end


def test_no_app_script_holds_the_journal_line_but_the_legacy_constant() -> None:
    found = []
    for path in _app_scripts():
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            for literal in STRING.findall(_code(line)):
                if "JOURNAL" in literal:
                    found.append(f"{path.relative_to(ROOT)}:{number}: {line.strip()}")
    assert len(found) == 1 and "const LEGACY_JOURNAL :=" in found[0] and found[0].startswith(
        "src/parts/model_store.gd:"), (
        "the journal line's text may live only in ModelStore.LEGACY_JOURNAL, which the read boundary strips "
        "older autosaves by; found:\n" + "\n".join(found))


def test_the_legacy_line_is_used_only_where_it_is_taken_off() -> None:
    text = STORE.read_text(encoding="utf-8")
    start, end = _body(text, "static func kept_of(")
    outside = [f"model_store.gd:{n + 1}: {line.strip()}" for n, line in enumerate(text.splitlines())
               if "LEGACY_JOURNAL" in _code(line) and not start <= n < end
               and not _code(line).startswith("const LEGACY_JOURNAL :=")]
    assert not outside, ("LEGACY_JOURNAL is for kept_of to take the line off older autosaves; "
                         "used anywhere else it could be written:\n" + "\n".join(outside))
    inside = "\n".join(_code(line) for line in text.splitlines()[start:end])
    assert "LEGACY_JOURNAL" in inside, "kept_of no longer takes the journal line off older autosaves"
    # And the autosave's read, and every open, go through it.
    for header in ("static func read_kept(", "func _file_text("):
        first, last = _body(text, header)
        assert "kept_of(" in "\n".join(_code(line) for line in text.splitlines()[first:last]), (
            f"{header.strip('(')} no longer reads through kept_of")


def test_nothing_reads_the_autosave_raw() -> None:
    raw = [f"{path.relative_to(ROOT)}:{n}: {line.strip()}" for path in _app_scripts()
           for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1)
           if RAW_READ.search(_code(line))]
    assert not raw, ("the autosave is read through ModelStore.read_kept, the one read that takes off a "
                     "journal line an older build wrote; raw reads:\n" + "\n".join(raw))


def test_the_checks_find_what_they_look_for() -> None:
    # Each check would catch the line it exists for.
    assert any("JOURNAL" in s for s in STRING.findall(_code('	var b := "0 !BRICKWORKS JOURNAL " + t')))
    assert not STRING.findall(_code("	# the \"JOURNAL\" line"))
    assert RAW_READ.search("	DirAccess.copy_absolute(autosave(), path)")
    assert RAW_READ.search("	var b := FileAccess.get_file_as_bytes(autosave())")
