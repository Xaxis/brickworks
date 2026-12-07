"""A model write after a wait goes through the intent that began it.

Two reviews in a row (editrev, editrev2, 2026-12-06) found writers that
waited, then changed the model with no ticket or a ticket taken late: a
session's edit_steps and move_part landed in the model opened meanwhile.
Since docedit3 a ticket is part of the acting context (Builder.Intent):
code that waits carries it (Builder.carry) and enters it again after the
wait (Builder.by, Builder.on, by_wait, on_wait), where a stale one refuses.
After a wait the code runs at the root, so a write made there is checked
against nothing.

This sweep reads every function in src/ (probes aside) that waits, and
every line after its first wait that calls one of the model's writers. Such
a line passes when it is inside an entry to an intent (on the line, or in a
lambda or a continuation under it). The rest are the writers listed in
REVIEWED below, each with why it is safe at the root; a new one fails here
until it carries its intent or is reviewed and listed.
"""
from __future__ import annotations

import importlib.util
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# A question's answer awaited is no wait: BwDialog dismisses one given once the model it was
# asked over is no longer open (test_late_tickets says how a question is known).
_spec = importlib.util.spec_from_file_location("late_tickets", Path(__file__).with_name("test_late_tickets.py"))
_late = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_late)

# Calls that change the model's parts or steps, as the edit door counts them.
WRITERS = re.compile(
    r"\b\w*world\.(add_brick|remove_brick|add_bricks|remove_bricks|move_brick|recolor_brick|clear|rotate_model)\("
    r"|\b\w*builder\.(place|put_part|paint_selection|remove_selection|replace_selection|replace_bricks"
    r"|swap_bricks|mirror_bricks|regroup|paint_brick|remove_brick_id|move_bricks|put_at|undo|redo"
    r"|put_figure|drag_end|swing_selection|record)\("
    r"|\bedit_world\(|\.change_steps\(|\.change_look\(|\bclear_model\(")
# Entering an intent: what a write after a wait goes through.
ENTRIES = re.compile(r"\bBuilder\.(by|on|by_wait|on_wait)\(|\bBuilder\.laid_as\(\"\w+\",\s*Builder\.by")
FUNC = re.compile(r"^(\s*)(static )?func (\w+)")

# file:function -> why a write after its wait at the root is safe. Each was
# read by hand (docedit2's sweep, after_await.py and after_await2.py, and
# docedit3's): a new entry needs the same.
REVIEWED: dict[str, str] = {
    "src/main.gd:_key_pressed": "the paint is a key whose branch never waits; another key's branch does",
    "src/main.gd:_on_touch_tool": "redo's branch never waits; undo's waits and enters its intent (_touch_undo)",
    "src/net/app_tools.gd:_define_motion": "the wait is the sequence's branch, which returns; the record's never waits",
    "src/net/app_tools.gd:_edit_steps_on": "entered as its call by _edit_steps (Builder.by_wait); the op that waits "
    "(list) writes nothing, the ops that write never wait",
    "src/net/command_socket.gd:_run_own": "clear_model's branch never waits; it runs in its call's first stretch",
    "src/net/together.gd:check_edit": "the wait is run_tool's branch, which returns; place and the rest never wait",
    "src/parts/model_store.gd:_open_into": "the open's own laying after its clear (entered as its opener, "
    "Builder.on): each slice after a wait is stopped by laying_in, the generation its own clear made, which "
    "another's open, New or Clear moves",
    "src/ui/edit_verbs.gd:press": "paint's branch never waits; undo, redo and delete wait and enter the press",
    "src/ui/model_bar.gd:_on_clear": "the person's own Clear after it is said first: it clears whatever model is "
    "open, as asked, and that is the change that stales every other intent",
    "src/ui/model_bar.gd:_start_new": "the person's own New after it is said first, as _on_clear",
    "src/ui/page_editor.gd:_pressed": "put back's branch never waits; the sizes' branch waits after its change",
}


def _indent(line: str) -> int:
    return len(line) - len(line.lstrip("\t "))


def _functions(lines: list[str]):
    """(start, end, name) of each function, top level or a class's, by indentation."""
    starts = []
    for n, line in enumerate(lines):
        found = FUNC.match(line)
        if found:
            starts.append((n, _indent(line), found.group(3)))
    for k, (n, depth, name) in enumerate(starts):
        end = len(lines)
        for m in range(n + 1, len(lines)):
            text = lines[m]
            if text.strip() and not text.lstrip().startswith("#") and _indent(text) <= depth:
                end = m
                break
        yield n, end, name


def _unentered_writes(path: Path) -> dict[str, list[int]]:
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    held = _late._questions(lines)
    content = any(re.match(r"extends DialogContent\b", line) for line in lines)
    found: dict[str, list[int]] = {}
    for start, end, name in _functions(lines):
        body = range(start + 1, end)
        first = next((n for n in body if re.search(r"\bawait\b", lines[n].split("#")[0])
                      and not _late._is_question_wait(lines[n].split("#")[0], held, content)), None)
        if first is None:
            continue
        entered_until = -1
        entered_depth = -1
        for n in range(first + 1, end):
            text = lines[n]
            code = text.split("#")[0]
            if not code.strip():
                continue
            if n <= entered_until or (entered_depth >= 0 and _indent(text) > entered_depth):
                if WRITERS.search(code):
                    continue
                continue
            entered_depth = -1
            if ENTRIES.search(code):
                entered_depth = _indent(text)
                continue
            if WRITERS.search(code):
                found.setdefault(name, []).append(n + 1)
    return found


def sweep() -> dict[str, list[int]]:
    hits: dict[str, list[int]] = {}
    for path in sorted((ROOT / "src").rglob("*.gd")):
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith("src/dev/"):
            continue
        for name, at in _unentered_writes(path).items():
            hits["%s:%s" % (rel, name)] = at
    return hits


def test_every_write_after_a_wait_enters_its_intent() -> None:
    hits = sweep()
    new = {key: at for key, at in hits.items() if key not in REVIEWED}
    assert not new, ("%d functions write the model after a wait outside any intent (Builder.carry before "
                     "the wait, Builder.by or Builder.on after it): %s" % (len(new), "; ".join(
                         "%s lines %s" % (key, at[:4]) for key, at in sorted(new.items())[:12])))


def test_only_an_intent_enters() -> None:
    """A name entered after a wait began a fresh intent on whatever model was open then, so a
    session's edit_model landed in the model opened while it was checked (editrev3 F1). Each entry
    takes an Intent, typed, so a String handed to one fails to parse rather than pass this sweep."""
    builder = (ROOT / "src/assembly/builder.gd").read_text(encoding="utf-8")
    for entry in ("by", "by_wait", "on", "on_wait"):
        assert re.search(r"^static func %s\(\w+: Intent, act: Callable\)" % entry, builder, re.M), (
            "Builder.%s must take an Intent, never a name" % entry)


def test_every_reviewed_writer_is_still_one() -> None:
    gone = sorted(key for key in REVIEWED if key not in sweep())
    assert not gone, "listed as reviewed but no longer writing after a wait (take them off the list): %s" % gone


if __name__ == "__main__":
    for key, at in sorted(sweep().items()):
        print(key, at)
