"""The status bar speaks in short sentences (uxaudit4 item 8).

The app's status corner (ModelBar.say) read in fragments: 'downloaded
car.ldr', 'the booklet is open in a new tab, 16 steps', 'that is not an
LDraw file', and a stress line that ran 100 characters. Every message the
app hands the bar starts with a capital and fits one short line: a result
says what happened ('Downloaded car.ldr'), and the how-to lives in the
command's tooltip and the Keys sheet.

This reads every call that says into the bar in the files that speak
there: `bar.say(`, `_bar.say(`, `shell.bar.say(`, `bar._say(` and the
bar's say_over/say_fact/say_hint; the `say` Callable Main and Shell hand a
tool (`say.call(`, `verbs.say.call(`, `view.say.call(`); a file's own
`say(`/`_say(` that passes to it; `_phone.say(`; and a `said.emit(` the
bar is connected to. For each it takes the literal that starts its
argument (the literal part of `"..." % [...]`, `tr("...")`,
`Keymap.filled("...")`, pieces joined by `+`, the `else "..."` of a
choice, and both forms of a `Language.count(n, "one", "many")`), and
names file:line for any that starts lowercase or runs past LIMIT. A
message that starts with a value ('%s parts', '“%s” is open') is checked
for its length only. A progress line's `job.say(`/`progress.say(` is said
inside "Working on …" and is not read.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# The files whose say() calls land in the status corner, each fixed to the rule.
FILES = [
    "src/main.gd",
    "src/ui/shell.gd",
    "src/account/cloud_models.gd",
    "src/ui/brickify_dialog.gd",
    "src/ui/collection_dialog.gd",
    "src/ui/colour_keys.gd",
    "src/ui/compare_view.gd",
    "src/ui/connect_tool.gd",
    "src/ui/edit_verbs.gd",
    "src/ui/exports.gd",
    "src/ui/find_replace_bar.gd",
    "src/ui/finish_bar.gd",
    "src/ui/flex_tool.gd",
    "src/ui/handles.gd",
    "src/ui/hidden_colours_panel.gd",
    "src/ui/history_timeline.gd",
    "src/ui/inspector.gd",
    "src/ui/inventory_panel.gd",
    "src/ui/library_dialog.gd",
    "src/ui/model_bar.gd",
    "src/ui/outliner.gd",
    "src/ui/parts_bin.gd",
    "src/ui/pattern_dialog.gd",
    "src/ui/reference_image.gd",
    "src/ui/reload_offer.gd",
    "src/ui/saved_models_dialog.gd",
    "src/ui/saved_views.gd",
    "src/ui/seat_offer.gd",
    "src/ui/sections_ui.gd",
    "src/ui/see_inside.gd",
    "src/ui/steps_bar.gd",
    "src/ui/stress_panel.gd",
    "src/ui/stress_view.gd",
    "src/ui/stud_map.gd",
    "src/ui/studio/selection_card.gd",
]

# One short line: the corner holds about this many characters at 1440 wide
# before it wraps or is cut. A placeholder counts as it is written.
LIMIT = 72

CALL = re.compile(
    r"(?<![\w.])(?:(?:shell\.)?_?bar\.|(?:_?verbs|view|_?phone)\.)?"
    r"(?:_?say|say_over|say_fact|say_hint)(?:\.call)?\("
    r"|(?<![\w.])said\.emit\("
)
COUNT = "Language.count("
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
        found += [(line, form) for form in _counted(arg)]
    return found


def _counted(arg: str) -> list[str]:
    """Both forms of each `Language.count(n, "one", "many")` in a say()
    call's argument: its literals at the count's own depth."""
    out = []
    at = arg.find(COUNT)
    while at >= 0:
        inner = _argument(arg, at + len(COUNT))
        depth = 0
        n = 0
        while n < len(inner):
            c = inner[n]
            if c == '"':
                got = _literal(inner, n)
                if got is None:
                    break
                if depth == 0:
                    out.append(got[0])
                n = got[1]
                continue
            if c in "([{":
                depth += 1
            elif c in ")]}":
                depth -= 1
            n += 1
        at = arg.find(COUNT, at + len(COUNT))
    return out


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
    # Every way a message reaches the bar, and a progress line's say not.
    forms = (
        'say.call("a")\nverbs.say.call(Keymap.filled(Language.count(n, "b %d", "c %d")) % n)\n'
        'shell.bar.say("d")\n_say("e")\nbar._say("f")\nsaid.emit("g")\n_phone.say("h")\n'
        '_bar.say_hint("i")\njob.say("working")\nprogress.say("measuring")\n'
    )
    assert [w for _, w in messages(forms)] == ["a", "b %d", "c %d", "d", "e", "f", "g", "h", "i"]


def test_every_status_message_is_a_short_sentence() -> None:
    bad = []
    for path in FILES:
        bad += faults(path, (ROOT / path).read_text(encoding="utf-8"))
    assert not bad, "\n".join(bad)


# Lines that reach the status line or a dialog's progress line as a value, not
# as a say() call's literal (uxaudit5 #0): "downloaded house.ldr" came back
# from Exports._give_bytes and was said by its caller, and Render's "setting
# up the model..." was a progress signal's words. Each function here hands
# its result to the bar, a dialog's status or a session; every literal it
# returns, or puts in the variable it returns, is a sentence.
RETURNS = {
    "src/net/download.gd": ["give", "give_bytes", "save", "_write", "wrote_line"],
    "src/ui/exports.gd": None,  # every function: each answers File › Export or a session
    "src/ui/picture.gd": ["keep"],
    "src/ui/model_bar.gd": ["export_now"],
    "src/render/render_output.gd": ["keep_picture", "close_now", "give", "finish_turntable",
                                    "_gif", "_mp4"],
    "src/main.gd": ["_export_booklet", "_booklet_pdf_said", "save_booklet_as",
                    "_save_booklet_html", "_open_booklet"],
    # A step edit's answer, said by Shell.edit_steps and the timeline as a
    # value: "made a new step of 1 part; now in step 21" and "step 20 is done:
    # the next part starts step 21" came this way (uxaudit6 #0). And what the
    # booklet's page commands, the page editor and edit_booklet say of
    # Shell.change_look (reds6): its refusals, and the history's words raised
    # at its last return (test_booklet_lines_are_raised_once_recorded).
    "src/ui/shell.gd": ["_change_steps_now", "_close_step", "_plan_again", "_steps_wait",
                        "_held_apart", "_apart", "_stays", "_change_look_now", "_held_refusal"],
    "src/assembly/author_steps.gd": ["blocked_swap"],
    "src/assembly/booklet_looks.gd": ["name_refused"],
}
# A file's own constants that are said as they are (Download.DOWNLOADED); None
# for every one.
CONSTANTS = {"src/net/download.gd": None,
             "src/render/studio_render.gd": ["TRACING_BEHIND", "STILL_REFINING"],
             "src/ui/shell.gd": ["AS_THEY_WERE"]}
# The progress line Render, the queue and a session's job show: the words of
# each call here, at the argument given.
PROGRESS = {
    "src/render/studio_render.gd": {"progress.emit(": 1, "_waited_on(": 0, "_picture(": 3},
    "src/render/page_tracer.gd": {"doing.call(": 0},
}
DEF = re.compile(r"^(?:static )?func (\w+)\(", re.M)


def _bodies(text: str, names: list[str] | None) -> list[tuple[int, str]]:
    """(offset, text) of each named function's body, or of every function."""
    heads = list(DEF.finditer(text))
    out = []
    for n, head in enumerate(heads):
        if names is not None and head.group(1) not in names:
            continue
        end = heads[n + 1].start() if n + 1 < len(heads) else len(text)
        out.append((head.start(), text[head.start():end]))
    if names is not None:
        found = {DEF.match(body).group(1) for _, body in out}
        assert found == set(names), f"not found: {set(names) - found}"
    return out


def _expression(text: str, at: int) -> str:
    """The expression from [at] to the end of its logical line: through open
    brackets and a line ending in a backslash."""
    depth = 0
    n = at
    while n < len(text):
        c = text[n]
        if c == '"':
            got = _literal(text, n)
            n = got[1] if got else n + 1
            continue
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        elif c == "\\" and text[n + 1:n + 2] == "\n":
            n += 2
            continue
        elif c == "\n" and depth <= 0:
            break
        n += 1
    return text[at:n]


def _words_of(arg: str) -> list[str]:
    """What [arg] starts with when it is a literal (through the wrappers), and
    the other message of each top-level `else`."""
    at = _skip_space(arg, 0)
    moved = True
    while moved:
        moved = False
        for wrapper in WRAPPERS:
            if arg.startswith(wrapper, at):
                at = _skip_space(arg, at + len(wrapper))
                moved = True
    found = []
    first = _joined(arg, at)
    if first is not None:
        found.append(first)
    for choice in _choices(arg):
        other = _joined(arg, choice)
        if other is not None:
            found.append(other)
    return found


def _nth_argument(arg: str, index: int) -> str | None:
    """The [index]th top-level argument of a call's argument text."""
    depth = 0
    n = 0
    start = 0
    count = 0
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
        elif c == "," and depth == 0:
            if count == index:
                return arg[start:n]
            count += 1
            start = n + 1
        n += 1
    return arg[start:] if count == index else None


def returned(text: str, names: list[str] | None) -> list[tuple[int, str]]:
    """(line, words) of each literal the functions return: `return "..."`,
    and what is put in, or appended to, a variable they return."""
    found = []
    for offset, body in _bodies(text, names):
        kept = set(re.findall(r"\breturn (\w+)\s*$", body, re.M))
        starts = [m.end() for m in re.finditer(r"\breturn\s+", body)]
        for name in kept:
            starts += [m.end() for m in re.finditer(
                rf"(?:\bvar )?\b{name}\b(?:\s*:\s*\w+)?\s*:?=(?!=)\s*", body)]
            starts += [m.end() for m in re.finditer(rf"\b{name}\.append\(", body)]
        for at in starts:
            line = text.count("\n", 0, offset + at) + 1
            found += [(line, words) for words in _words_of(_expression(body, at))]
    return found


def progress_words(text: str, calls: dict[str, int]) -> list[tuple[int, str]]:
    found = []
    for call, index in calls.items():
        for m in re.finditer(re.escape(call), text):
            if text[m.start() - 1:m.start()].isalnum() or text[m.start() - 1:m.start()] == "_":
                continue
            arg = _nth_argument(_argument(text, m.end()), index)
            if arg is None:
                continue
            line = text.count("\n", 0, m.start()) + 1
            found += [(line, words) for words in _words_of(arg)]
        # The words a frame says in turn, put in `said` before it is emitted.
    for m in re.finditer(r"\bsaid\b(?:\s*:\s*String)?\s*:?=(?!=)\s*", text):
        line = text.count("\n", 0, m.start()) + 1
        found += [(line, words) for words in _words_of(_expression(text, m.end()))]
    return found


def constants(text: str, names: list[str] | None = None) -> list[tuple[int, str]]:
    found = [(text.count("\n", 0, m.start()) + 1, m.group(1), m.group(2))
             for m in re.finditer(r'^const ([A-Z_]+) := "((?:[^"\\]|\\.)*)"', text, re.M)]
    if names is not None:
        assert {name for _, name, _ in found} >= set(names), names
    return [(line, words) for line, name, words in found if names is None or name in names]


def _sentence_faults(path: str, said: list[tuple[int, str]]) -> list[str]:
    out = []
    for line, words in said:
        # A piece said after a line, not one of its own: " — 22 elements".
        if words[:1] in (" ", ",", ";", ":", "—", "·", "("):
            continue
        letter = re.search(r"[A-Za-z%{“\"]", words)
        if words and letter is not None and letter.group().isalpha() and letter.group().islower():
            out.append(f"{path}:{line}: starts lowercase: {words!r}")
    return out


def test_the_reader_finds_returned_and_progress_lines() -> None:
    sample = (
        'func one() -> String:\n\tif x:\n\t\treturn "nothing here"\n\tvar line: String = "a" \\\n'
        '\t\tif y else "b"\n\tline += " more"\n\treturn line\n\n'
        'func two() -> PackedStringArray:\n\tvar lines := PackedStringArray()\n'
        '\tlines.append("c %s" % x)\n\treturn lines\n\n'
        'func three() -> void:\n\tprogress.emit(0.5, "d")\n\tdoing.call("e")\n'
        '\tvar said: String = words if w else "f"\n'
    )
    assert [w for _, w in returned(sample, ["one", "two"])] == ["nothing here", "a", "b", "c %s"]
    assert [w for _, w in progress_words(sample, {"progress.emit(": 1, "doing.call(": 0})] \
        == ["d", "e", "f"]
    # The lines uxaudit5 found, each read where it is made.
    download = (ROOT / "src/net/download.gd").read_text(encoding="utf-8")
    assert ("Downloaded %s" in [w for _, w in constants(download)])
    studio = (ROOT / "src/render/studio_render.gd").read_text(encoding="utf-8")
    heard = [w for _, w in progress_words(studio, PROGRESS["src/render/studio_render.gd"])]
    assert "Setting up the model" in heard and "Frame %d of %d" in heard, heard


def test_every_returned_and_progress_line_is_a_sentence() -> None:
    bad = []
    for path, names in RETURNS.items():
        bad += _sentence_faults(path, returned((ROOT / path).read_text(encoding="utf-8"), names))
    for path, names in CONSTANTS.items():
        bad += _sentence_faults(path, constants((ROOT / path).read_text(encoding="utf-8"), names))
    for path, calls in PROGRESS.items():
        bad += _sentence_faults(path, progress_words((ROOT / path).read_text(encoding="utf-8"), calls))
    assert not bad, "\n".join(bad)


def test_booklet_lines_are_raised_once_recorded() -> None:
    """A booklet look's words are the history's, lowercase after "Undid: "
    ("hid step 1's parts list", polish6), and the status line's, a sentence:
    change_look records them as they are and answers them raised. Every
    answer of _change_look_now is a literal the test above reads or the
    recorded words raised: none goes out lowercase by another way (reds6:
    "step 3 turned to 45°" reached the status line as it was recorded)."""
    text = (ROOT / "src/ui/shell.gd").read_text(encoding="utf-8")
    (_, body), = _bodies(text, ["_change_look_now"])
    # Its own returns, each on a line of its own (a lambda's is on its func's line).
    answers = [m.group(1).strip() for m in re.finditer(r"^\t+return\s+(.+)$", body, re.M)]
    assert "_as_sentence(words)" in answers, answers
    loose = [a for a in answers if not a.startswith('"') and a not in (
        "_as_sentence(words)", "waits", "refused", "held")]
    assert not loose, loose
    raised = re.search(r"static func _as_sentence\(words: String\) -> String:\n\treturn (.+)\n", text)
    assert raised and raised.group(1) == "words.left(1).to_upper() + words.substr(1)", raised
