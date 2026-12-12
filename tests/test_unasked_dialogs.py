"""No surface the app raises at no press of the person's may take the press they
are making as it comes up (modals1, 12-11; docs/APP_DESIGN_SYSTEM.md, Unasked).

sharefix (12-11): Simple's "can't change this model" came up 1-2 s after an
open, and its dim took the next press, on Share, which only closed it: Share
opened nothing. The rule: a question nobody needs to answer is a toast or a
line in the bell, never a dialog; one that needs an answer may be a BwDialog,
marked `unasked = true`, so that in its first second a press beside it goes
on to what is under it, the question staying up (or, `close_on_outside =
false`, the press does nothing and never closes it). unasked_probe presses
through each; this reads every script the app ships (src/dev left out):

- a function that raises a dialog (BwDialog.create, confirm, show_words) on a
  path no press starts (it waits for "no other question up", it is a
  lifecycle or timer callback, or it waits on the network or a timer before
  raising) marks it unasked or keeps it with close_on_outside = false, or is
  listed in ASKED with why;
- the paths read off the inventory that the above cannot see (RAISED_BY) keep
  their mark;
- the bell's list opened by anything but the bell's press says it came unasked;
- every dim outside BwDialog (the Scrim role) is listed in SCRIMS with how it
  keeps the rule;
- the offers that need no answer say, never ask (TOASTS);
- BwDialog keeps the rule's three parts.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

RAISES = re.compile(r"BwDialog\.(create|confirm|show_words)\(")
MARKED = re.compile(r"\.?\bunasked\s*=|close_on_outside\s*=\s*false")
# What starts a path no press does: the offers' wait for no other question,
# a lifecycle or timer callback, a wait on the network or a timer.
WAITS_FOR_NO_QUESTION = re.compile(r"while\b[^\n]*BwDialog\.(newest|open_now)\(\)")
LIFECYCLE = re.compile(r"^(_ready|_process|_physics_process|_notification|_enter_tree|_on_\w*timeout\w*)$")
WAITS = re.compile(r"await\s+(PageFetch\.ask\(|get_tree\(\)\.create_timer\(|create_timer\(|\w+\.request_completed)")

# Functions that raise a dialog after a wait no press made, by file and
# function, that need not mark it: each with why.
ASKED: dict[tuple[str, str], str] = {
}

# Paths the inventory found that no pattern above sees, each with the text
# that keeps its mark (bench/results/modals1-2026-12-11/TABLE.txt).
RAISED_BY: dict[str, list[tuple[str, str]]] = {
    "src/ui/shell.gd": [
        ("_review_moved(true)", "an open with a part that has no file lists it (Shell._show_moved)"),
    ],
    "src/ui/moved_parts_dialog.gd": [
        ("dialog.unasked = unasked", "the list marked as its open asks"),
    ],
    "src/ui/seat_offer.gd": [
        ("_dialog.unasked = true", "loose parts, asked once a model has opened"),
    ],
    "src/ui/reload_offer.gd": [
        ("_dialog.unasked = true", "a newer save, seen in another tab's"),
    ],
    "src/ui/update_offer.gd": [
        ("_dialog.unasked = not _reloading", "Reload's wait, raised again once it ran out"),
    ],
    "src/ui/first_welcome.gd": [
        ("dialog.close_on_outside = false", "a first visit's door: a press beside it does nothing"),
    ],
    "src/ui/dialog_content.gd": [
        ("dialog.close_on_outside = false", "a Build together link's invitation (a name to type)"),
    ],
}

# Every dim outside BwDialog (theme_type_variation = &"Scrim"), with the text
# in its file that keeps the rule.
SCRIMS: dict[str, tuple[str, str]] = {
    "src/ui/studio_start.gd": ("BwDialog.UNASKED_GRACE_MS",
                               "Welcome back, up once the account answers: in its first second a press "
                               "beside its card puts it away and goes on, as a shortcut does"),
    "src/ui/sign_in_gate.gd": ("func _unhandled_input",
                               "the sign-in gate, which the app waits behind: a press on its ground is "
                               "held and never closes it"),
}

# Offers nobody needs to answer: said in a toast, never a question, by file
# and the function that says them.
TOASTS: dict[str, str] = {
    "src/ui/update_offer.gd": "offer",
    "src/ui/simple_layer.gd": "_offer_full",
}


def scripts() -> list[Path]:
    out = []
    for folder in ("src", "ui"):
        for path in sorted((ROOT / folder).rglob("*.gd")):
            if (ROOT / "src" / "dev") in path.parents:
                continue
            out.append(path)
    return out


def functions(text: str) -> list[tuple[str, int, str]]:
    """Each top-level function of a script: its name, first line and body."""
    out: list[tuple[str, int, str]] = []
    lines = text.splitlines()
    head = re.compile(r"^(?:static\s+)?func\s+(\w+)\s*\(")
    at = None
    for number, line in enumerate(lines, 1):
        found = head.match(line)
        ends = line and not line[0].isspace() and not line.startswith("#")
        if found or ends:
            if at is not None:
                out.append((at[0], at[1], "\n".join(lines[at[1] - 1:number - 1])))
                at = None
            if found:
                at = (found.group(1), number)
    if at is not None:
        out.append((at[0], at[1], "\n".join(lines[at[1] - 1:])))
    return out


def code(body: str) -> str:
    """The body without its comments."""
    return "\n".join(line.split("#", 1)[0] if not line.lstrip().startswith("#") else ""
                     for line in body.splitlines())


def test_a_dialog_raised_at_no_press_lets_a_press_through_or_holds() -> None:
    unmarked = []
    for path in scripts():
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith("ui/components/"):
            continue
        for name, line, body in functions(path.read_text(encoding="utf-8")):
            text = code(body)
            raise_at = RAISES.search(text)
            if raise_at is None:
                continue
            before = text[:raise_at.start()]
            why = None
            if WAITS_FOR_NO_QUESTION.search(before):
                why = "waits for no other question, then asks"
            elif LIFECYCLE.match(name):
                why = f"raised from {name}"
            elif WAITS.search(before):
                why = "raised after a wait no press made"
            if why is None or MARKED.search(text) or (rel, name) in ASKED:
                continue
            unmarked.append(f"{rel}:{line}: {name}: {why}")
    assert not unmarked, (
        "a dialog raised at no press: mark it `unasked = true` (a press beside it in its first second "
        "goes on to what is under it), keep it with `close_on_outside = false`, make it a toast if "
        "nobody needs to answer it, or list it in ASKED with why:\n" + "\n".join(unmarked))


def test_the_inventorys_unasked_paths_keep_their_mark() -> None:
    lost = []
    for rel, kept in RAISED_BY.items():
        text = code((ROOT / rel).read_text(encoding="utf-8"))
        for words, why in kept:
            if words not in text:
                lost.append(f"{rel}: `{words}` ({why})")
    assert not lost, "an unasked path lost its mark (BwDialog.unasked):\n" + "\n".join(lost)


def test_the_bells_list_opened_by_the_app_came_unasked() -> None:
    bare = []
    for path in scripts():
        rel = path.relative_to(ROOT).as_posix()
        for number, line in enumerate(code(path.read_text(encoding="utf-8")).splitlines(), 1):
            if "Notices.open_list(" in line and rel != "src/ui/model_bar.gd" and rel != "src/ui/notices.gd":
                bare.append(f"{rel}:{number}: opens the list without ModelBar.open_notices")
            for call in re.finditer(r"open_notices(?:\.call_deferred)?\(([^)]*)\)", line):
                if "func open_notices" in line:
                    continue
                if call.group(1).strip() != "true":
                    bare.append(f"{rel}:{number}: {line.strip()}")
    assert not bare, ("the bell's list opened at no press of the bell: open_notices(true), so a press "
                      "beside it in its first second goes on (BwPopover.came_unasked):\n" + "\n".join(bare))


def test_every_dim_outside_a_dialog_is_listed() -> None:
    found = {}
    for path in scripts():
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith("ui/components/") or rel.startswith("ui/theme/"):
            continue
        if re.search(r'theme_type_variation\s*=\s*&"Scrim"', code(path.read_text(encoding="utf-8"))):
            found[rel] = path
    unlisted = sorted(set(found) - set(SCRIMS))
    assert not unlisted, ("a dim of its own: make it a BwDialog, or list it in SCRIMS with how a "
                          "press on it as it comes up is kept:\n" + "\n".join(unlisted))
    for rel, (words, why) in SCRIMS.items():
        assert rel in found, f"{rel} no longer dims: take it out of SCRIMS"
        assert words in found[rel].read_text(encoding="utf-8"), f"{rel} lost `{words}` ({why})"


def test_an_offer_nobody_needs_to_answer_is_said() -> None:
    for rel, name in TOASTS.items():
        bodies = {fn: code(body) for fn, _line, body in functions((ROOT / rel).read_text(encoding="utf-8"))}
        assert name in bodies, f"{rel}: no func {name}"
        body = bodies[name]
        assert "BwToast.say(" in body, f"{rel} {name}: said in a toast (BwToast.say)"
        assert not RAISES.search(body) and "_raise()" not in body and ".ask(" not in body, \
            f"{rel} {name}: a question nobody needs to answer is never a dialog"


def test_the_dialog_keeps_the_rule() -> None:
    bodies = {fn: code(body) for fn, _line, body in
              functions((ROOT / "ui/components/bw_dialog.gd").read_text(encoding="utf-8"))}
    assert "MOUSE_FILTER_IGNORE" in bodies["_begin_grace"] and "if not unasked" in bodies["_begin_grace"], \
        "an unasked dialog's ground takes no press in its first second"
    assert "UNASKED_GRACE_MS" in bodies["_on_outside"], "a press beside it in its first second never closes it"
    assert "lets_presses_through()" in bodies["_unhandled_input"], \
        "a press let through is the model's, not eaten as unhandled"
    assert "_typing_elsewhere()" in bodies["_trap_focus"], "a field typed in keeps the keys"
    for name in ("ask", "_ready"):
        assert "_begin_grace()" in bodies[name], f"BwDialog.{name} starts its grace"
    popover = {fn: code(body) for fn, _line, body in
               functions((ROOT / "ui/components/bw_popover.gd").read_text(encoding="utf-8"))}
    assert "MOUSE_FILTER_IGNORE" in popover["came_unasked"] and "_unasked_until" in popover["_input"]
