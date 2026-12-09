"""Every dialog the app asks a task in has a foot with its primary in view.

uxaudit5 #9 (12-09): Brickify was a hand-built panel of the HUD with no dim,
its Brickify and Cancel scrolled out of sight under seven settings, so it
seemed to have no way on; Page setup was `BwDialog.create(self, "Page setup",
"", "")`, no foot at all. Both are BwDialogs now, their answers in the
dialog's one foot (BwDialog.foot, held under a body that scrolls).

What this reads in every script the app ships (src/dev left out):
- each `BwDialog.create(...)` gives a primary answer (its fourth word), or is
  one of WORDS_ONLY: a dialog that only shows or lists something and closes
  by its x (About, a licence, a list whose rows are its acts);
- each `BwPanel.hold(...)` names a panel whose script has a `dialog_foot()`,
  or is one of LIVE: a panel whose changes are made as they are chosen, or
  whose acts are its rows, so it closes by its x;
- no script dresses a control of its own in the dialog's face
  (`theme_type_variation = &"Dialog"`) to stand in for a BwDialog, but the
  two that lay a face over a dialog as its next step (FACED).
A new dialog that fits none of these fails here, with its file and line, until
it has a foot or is listed with why.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# BwDialog.create calls with no primary, by file: each shows or lists and
# closes by its x.
WORDS_ONLY = {
    "src/ui/saved_models_dialog.gd": "a list of saved models; a row opens one",
    "src/ui/first_welcome.gd": "the welcome; its cards are its acts",
    "src/ui/shell.gd": "About Brickworks and a licence's words",
    "src/ui/history_timeline.gd": "the History sheet, scrubbed with the model in view",
    "src/ui/steps_bar.gd": "a phone's sheet of the timeline's own rows",
    "src/ui/sections_ui.gd": "a section's report, words to read",
}

# BwPanel.hold calls whose panel has no foot, by the words they are held
# under: each makes its changes as they are chosen, or its rows are its acts.
LIVE = {
    "Library": "a row opens a model",
    "This month's challenge": "words and a link",
    "Your account": "a menu off the bar",
    "Parts list": "its buttons are its rows' exports",
    "Minifigure": "each choice is made as it is chosen",
    "Settings": "each setting is made as it is chosen",
    "Build this picture": "the mosaic's own steps",
    "Share this model": "its link and its rows",
    "Open": "a row opens a model",
    "My collection": "its tabs and rows",
    "Compare two sets or models": "a table to read",
    "Draw a print": "an editor, every stroke kept as drawn",
    "Sticker sheet": "an editor, every sticker kept as placed",
    "Printed versions": "a list; a row applies",
}

# Controls dressed in the dialog's face by hand: only those laid over a
# dialog as its next step (BwDialog.cover) or a card of the same kind.
FACED = {
    "src/ui/minifig_dialog.gd": "the print and mould editors laid over the builder's dialog",
    "src/ui/reference_image.gd": "the reference picture's settings card",
    # Screens, not questions: each a card of the dialogs' face over the dim,
    # drawn from the theme of the moment (polish6, themefaces), with nothing
    # to answer in a foot.
    "src/ui/sign_in_gate.gd": "the sign-in screen's card: the form is the screen, its ways in its own buttons",
    "src/ui/studio_start.gd": "Welcome back: a screen of doors (Continue, New model, the gallery), closed by its ×",
}


def scripts() -> list[Path]:
    out = []
    for folder in ("src", "ui"):
        for path in sorted((ROOT / folder).rglob("*.gd")):
            if (ROOT / "src" / "dev") in path.parents:
                continue
            out.append(path)
    return out


def calls(text: str, name: str) -> list[tuple[int, list[str]]]:
    """Each call of [name] in [text]: its line and its arguments, split at
    the commas that are not inside brackets or quotes."""
    found = []
    start = 0
    while True:
        at = text.find(name + "(", start)
        if at < 0:
            return found
        start = at + len(name) + 1
        line = text.count("\n", 0, at) + 1
        if text[text.rfind("\n", 0, at) + 1:at].lstrip().startswith("#"):
            continue
        depth, quote, word, words = 0, "", "", []
        for char in text[start:]:
            if quote:
                word += char
                if char == quote:
                    quote = ""
                continue
            if char in "\"'":
                quote = char
                word += char
            elif char in "([{":
                depth += 1
                word += char
            elif char in ")]}":
                if depth == 0:
                    words.append(word.strip())
                    break
                depth -= 1
                word += char
            elif char == "," and depth == 0:
                words.append(word.strip())
                word = ""
            else:
                word += char
        found.append((line, [w for w in words if w]))


def quoted(word: str) -> str | None:
    """The words of a string literal, plain or in tr(), else None."""
    match = re.fullmatch(r'(?:tr\()?"([^"]*)"\)?', word.strip())
    return match.group(1) if match else None


def test_every_question_has_a_primary() -> None:
    bare = []
    for path in scripts():
        rel = path.relative_to(ROOT).as_posix()
        if rel == "ui/components/bw_dialog.gd":
            continue
        for line, words in calls(path.read_text(encoding="utf-8"), "BwDialog.create"):
            primary = words[3] if len(words) > 3 else '"OK"'
            if quoted(primary) == "" and rel not in WORDS_ONLY:
                bare.append(f"{rel}:{line}: BwDialog.create({', '.join(words)})")
    assert not bare, ("a dialog with no primary answer and no foot (give it one, or list it in "
                      "WORDS_ONLY with why):\n" + "\n".join(bare))


def test_every_held_panel_has_a_foot_or_is_live() -> None:
    feet = {}
    for path in scripts():
        text = path.read_text(encoding="utf-8")
        if "func dialog_foot(" in text:
            match = re.search(r"^class_name (\w+)", text, re.M)
            if match:
                feet[match.group(1)] = path
    held = []
    unlisted = []
    for path in scripts():
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith("ui/components/"):
            continue
        for line, words in calls(path.read_text(encoding="utf-8"), "BwPanel.hold"):
            title = quoted(words[1]) if len(words) > 1 else None
            held.append(title)
            if title in LIVE:
                continue
            # Its panel's script has a foot: the class the panel was made
            # from, read off its last assignment before the call.
            panel = words[2] if len(words) > 2 else ""
            text = path.read_text(encoding="utf-8")
            if panel == "self":
                if "func dialog_foot(" in text:
                    continue
            else:
                before = text[:sum(len(row) + 1 for row in text.splitlines()[:line - 1])]
                made = re.findall(rf"{re.escape(panel)}\s*(?::[^=\n]*)?=\s*(?:Later\.make\(&\"(\w+)\"\)"
                                  rf"|(\w+)\.new\(\))", before)
                if made and (made[-1][0] or made[-1][1]) in feet:
                    continue
            unlisted.append(f"{rel}:{line}: BwPanel.hold({', '.join(words)})")
    assert "Brickify" in held, "Brickify is held as a dialog (Main._make_brickify)"
    assert not unlisted, ("a panel held in a dialog with no foot (give its script a dialog_foot(), "
                          "or list it in LIVE with why):\n" + "\n".join(unlisted))


def test_no_hand_made_dialog_face() -> None:
    faced = []
    for path in scripts():
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith("ui/components/") or rel == "src/ui/bw_theme.gd":
            continue
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if line.lstrip().startswith("#"):
                continue
            if re.search(r'theme_type_variation\s*=\s*&"Dialog"', line) and rel not in FACED:
                faced.append(f"{rel}:{number}: {line.strip()}")
    assert not faced, ("a control dressed as a dialog by hand: make it a BwDialog or hold it in "
                       "one (BwPanel), its answers in the foot:\n" + "\n".join(faced))


def test_brickify_and_page_setup_have_feet() -> None:
    brickify = (ROOT / "src/ui/brickify_dialog.gd").read_text(encoding="utf-8")
    assert "func dialog_foot(" in brickify and "BwDialog.foot(" in brickify
    setup = (ROOT / "src/ui/page_setup_dialog.gd").read_text(encoding="utf-8")
    assert "hold_foot(BwDialog.foot(" in setup
    assert 'BwDialog.create(self, "Page setup", "", "")' not in setup
