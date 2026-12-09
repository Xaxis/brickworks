"""The status bar speaks in short sentences (uxaudit4 item 8).

The app's status corner (ModelBar.say) read in fragments: 'downloaded
car.ldr', 'the booklet is open in a new tab, 16 steps', 'that is not an
LDraw file', and a stress line that ran 100 characters. Every message the
app hands the bar starts with a capital and fits one short line: a result
says what happened ('Downloaded car.ldr'), and the how-to lives in the
command's tooltip and the Keys sheet.

This reads every `bar.say(` / `_bar.say(` call in the files that speak
there and the literal that starts its argument (the literal part of
`"..." % [...]`, `tr("...")`, `Keymap.filled("...")`, pieces joined by
`+`, and the `else "..."` of a choice), and names file:line for any that
starts lowercase or runs past LIMIT. A message that starts with a value
('%s parts', '“%s” is open') is checked for its length only.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# The files whose say() calls land in the status corner, each fixed to the rule.
FILES = ["src/main.gd", "src/ui/shell.gd"]

# One short line: the corner holds about this many characters at 1440 wide
# before it wraps or is cut. A placeholder counts as it is written.
LIMIT = 72

CALL = re.compile(r"(?<![\w.])_?bar\.say\(")
WRAPPERS = ("tr(", "Keymap.filled(", "(")


def _literal(text: str, at: int) -> tuple[str, int] | None:
    """The string literal starting at [at] (a double quote) and the index
    after it, escapes read as GDScript reads them."""
    if at >= len(text) or text[at] != '"':
        return None
    out = []
    n = at + 1
    while n < len(text):
        c = text[n]
        if c == "\\":
            nxt = text[n + 1]
            out.append({"n": "\n", "t": "\t", '"': '"', "\\": "\\"}.get(nxt, nxt))
            n += 2
            continue
        if c == '"':
            return "".join(out), n + 1
        out.append(c)
        n += 1
    return None


def _skip_space(text: str, at: int) -> int:
    while at < len(text) and text[at] in " \t\n":
        at += 1
    return at


def _argument(text: str, start: int) -> str:
    """The say() call's argument: from [start] to its closing bracket."""
    depth = 1
    n = start
    while n < len(text) and depth > 0:
        c = text[n]
        if c == '"':
            got = _literal(text, n)
            n = got[1] if got else n + 1
            continue
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        n += 1
    return text[start:n - 1]


def _choices(arg: str) -> list[int]:
    """Where each literal after a top-level `else` starts: the other
    message of `"a" if x else "b"`, never a word inside a value's own
    choice ('all %d are' in `% ["x" if y else "all %d are"]`)."""
    out = []
    depth = 0
    n = 0
    while n < len(arg):
        c = arg[n]
        if c == '"':
            got = _literal(arg, n)
            n = got[1] if got else n + 1
            continue
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        elif depth == 0 and arg.startswith("else", n) and not arg[n - 1:n].isalnum():
            at = _skip_space(arg, n + 4)
            if arg[at:at + 1] == '"':
                out.append(at)
        n += 1
    return out


def _joined(text: str, at: int) -> str | None:
    """The literal at [at] and any literals joined to it with +."""
    got = _literal(text, at)
    if got is None:
        return None
    words, n = got
    while True:
        m = _skip_space(text, n)
        if m < len(text) and text[m] == "+":
            m = _skip_space(text, m + 1)
            more = _literal(text, m)
            if more is not None:
                words += more[0]
                n = more[1]
                continue
        return words


def messages(text: str) -> list[tuple[int, str]]:
    """(line, words) for each literal a say() call starts with."""
    found = []
    for call in CALL.finditer(text):
        line = text.count("\n", 0, call.start()) + 1
        arg = _argument(text, call.end())
        at = _skip_space(arg, 0)
        moved = True
        while moved:
            moved = False
            for wrapper in WRAPPERS:
                if arg.startswith(wrapper, at):
                    at = _skip_space(arg, at + len(wrapper))
                    moved = True
        first = _joined(arg, at)
        if first is not None:
            found.append((line, first))
        for choice in _choices(arg):
            other = _joined(arg, choice)
            if other is not None:
                found.append((line, other))
    return found


def faults(path: str, text: str) -> list[str]:
    out = []
    for line, words in messages(text):
        letter = re.search(r"[A-Za-z%{“\"]", words)
        if words and letter is not None and letter.group().isalpha() and letter.group().islower():
            out.append(f"{path}:{line}: starts lowercase: {words!r}")
        if len(words) > LIMIT:
            out.append(f"{path}:{line}: {len(words)} characters, over {LIMIT}: {words!r}")
    return out


def test_the_reader_finds_the_calls() -> None:
    text = (ROOT / "src/main.gd").read_text(encoding="utf-8")
    said = messages(text)
    assert len(said) >= 50, len(said)
    sample = 'bar.say(tr("found it") % [1])\n_bar.say(("one "\n\t+ "two") if x else "three")\n'
    assert [w for _, w in messages(sample)] == ["found it", "one two", "three"]
    assert faults("x", sample) == [
        "x:1: starts lowercase: 'found it'",
        "x:2: starts lowercase: 'one two'",
        "x:2: starts lowercase: 'three'",
    ]


def test_every_status_message_is_a_short_sentence() -> None:
    bad = []
    for path in FILES:
        bad += faults(path, (ROOT / path).read_text(encoding="utf-8"))
    assert not bad, "\n".join(bad)
