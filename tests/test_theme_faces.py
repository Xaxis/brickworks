"""No new colour drawn by hand in the app's interface (src/ui): a face, its
words and its lines take their colours from the design system's roles and
tokens (ui/theme/: BwTheme, BwTokens, the themes' type variations), so they
follow light and dark and a turn between them (docs/APP_DESIGN_SYSTEM.md).

themefaces (12-09): the strip above the model and its six lines (a model
kept, the browser's storage, the account full, moved parts, an update, a
sub-assembly), the sign-in card and a tablet's Simple | Full each drew a
dark, a blue or an amber face of their own, and stayed dark in light.

A colour literal is Color(0.1, ...), Color("#..."), Color8(...),
Color.html("#..."), Color.from_hsv(0.5, ...) or a named one (Color.WHITE),
in code (comments and strings aside). Color(token, alpha), a token's own
colour faded, is the token's and not counted.

Exempt, as the brief has it, only what is not the interface's face: the 3D
view's own colours (the view cube, the gizmos and handles, the marquee and
the measure drawn over the model, the stud grid) and parts' colours (a
part's swatch, its picture). Every other file may hold no more literals than
it holds today (CEILING), and a new file none: a file brought onto the
theme lowers its number here in the same change (as tools/check.sh's
ratchets are lowered), and one that reaches 0 leaves the table.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
UI = ROOT / "src/ui"

LITERAL = re.compile(
    r"\bColor\(\s*(?:[-+]?[0-9.]|\"|')"
    r"|\bColor8\("
    r"|\bColor\.html\(\s*[\"']"
    r"|\bColor\.from_(?:hsv|ok_hsl|rgba8|rgbe9995|string)\(\s*(?:[-+]?[0-9.]|[\"'])"
    r"|\bColor\.(?!html\b|from_|TRANSPARENT\b)[A-Z][A-Z_]+\b"
)

# The 3D view's own colours and parts' colours: not the interface's face.
EXEMPT = {
    "view_cube.gd": "the view cube's faces, drawn in the view",
    "handles.gd": "the move and turn gizmos in the scene",
    "marquee.gd": "the selection rectangle drawn over the model",
    "measure.gd": "the measure's line in the scene",
    "stud_grid.gd": "the stud grid on the baseplate",
    "colour_face.gd": "a part colour's swatch",
    "part_thumbnails.gd": "a part's picture, its colour and light",
    "picture.gd": "a picture of the model: a shared link's card, its warm ground and the shadow round its foot",
}

# Every other file's literals today: each may only fall (themefaces, 12-09:
# 498 in 72 files, from 577 in 76 before the strip, Welcome back, the busy
# line, the typed move, What's This?, the code boxes and Simple's notice line
# were drawn from the theme, and polish6's sign-in card and challenge line).
CEILING = {
    "ai_settings.gd": 2,
    "app_header.gd": 15,
    "brickify_dialog.gd": 4,
    "build_mode.gd": 28,
    "challenge_line.gd": 1,
    "chat_panel.gd": 22,
    "claude_tab_view.gd": 4,
    "collection_dialog.gd": 5,
    "compare_view.gd": 7,
    "connect_tool.gd": 3,
    "connector_form.gd": 5,
    "controls_dialog.gd": 4,
    "controls_hint.gd": 7,
    "edit_verbs.gd": 2,
    "element_dialog.gd": 9,
    "feedback_dialog.gd": 2,
    "find_replace_bar.gd": 4,
    "finish_bar.gd": 2,
    "first_acts.gd": 6,
    "first_build.gd": 1,
    "flex_tool.gd": 13,
    "floor_picker.gd": 3,
    "inspector.gd": 8,
    "inventory_panel.gd": 5,
    "key_form.gd": 3,
    "library_dialog.gd": 6,
    "look.gd": 16,
    "make_card.gd": 12,
    "mesh_part_dialog.gd": 18,
    "minifig_dialog.gd": 2,
    "model_bar.gd": 7,
    "mosaic_dialog.gd": 7,
    "outliner.gd": 4,
    "page_editor.gd": 35,
    "page_setup_dialog.gd": 2,
    "panel_stack.gd": 3,
    "part_pins.gd": 3,
    "part_pins_panel.gd": 10,
    "part_sketch.gd": 1,
    "part_step.gd": 4,
    "parts_bin.gd": 24,
    "parts_dock.gd": 7,
    "parts_dock_look.gd": 1,
    "phone_shell.gd": 4,
    "picture_marks.gd": 3,
    "pins_view.gd": 3,
    "pose_panel.gd": 1,
    "reference_image.gd": 1,
    "render_dialog.gd": 11,
    "see_inside.gd": 9,
    "share_view.gd": 40,
    "sign_in_form.gd": 8,
    "sign_in_gate.gd": 1,
    "simple_layer.gd": 4,
    "simple_look.gd": 3,
    "simple_more.gd": 1,
    "simulate_panel.gd": 3,
    "status_bar.gd": 1,
    "step_comments.gd": 20,
    "steps_bar.gd": 9,
    "stress_panel.gd": 3,
    "stress_view.gd": 1,
    "stud_map.gd": 13,
    "studio/doc_tab.gd": 1,
    "studio/doc_tabs.gd": 2,
    "studio/selection_card.gd": 2,
    "studio/step_pictures.gd": 1,
    "thumb_tile.gd": 7,
    "toolbar.gd": 12,
    "touch_tools.gd": 2,
    "whats_this.gd": 1,
}


def code_of(text: str) -> list[str]:
    """Each line's code: comments, strings and lines inside a triple-quoted
    string taken out."""
    out: list[str] = []
    in_long = False
    for line in text.splitlines():
        kept: list[str] = []
        i = 0
        quote = ""
        while i < len(line):
            if in_long:
                end = line.find('"""', i)
                if end < 0:
                    i = len(line)
                    break
                in_long = False
                i = end + 3
                continue
            c = line[i]
            if quote:
                if c == "\\":
                    i += 2
                    continue
                if c == quote:
                    quote = ""
                    kept.append(c)
                i += 1
                continue
            if line.startswith('"""', i):
                in_long = True
                kept.append('""')
                i += 3
                continue
            if c == "#":
                break
            if c in "\"'":
                quote = c
                kept.append(c)
                # A string's opening quote and, for Color("..."), its first
                # character's kind is all the pattern reads of it.
                i += 1
                continue
            kept.append(c)
            i += 1
        out.append("".join(kept))
    return out


def literals(path: Path) -> int:
    return sum(len(LITERAL.findall(line)) for line in code_of(path.read_text()))


def counts() -> dict[str, int]:
    found: dict[str, int] = {}
    for path in sorted(UI.rglob("*.gd")):
        name = str(path.relative_to(UI))
        if name in EXEMPT:
            continue
        n = literals(path)
        if n:
            found[name] = n
    return found


def test_the_pattern_reads_a_literal_and_not_a_token() -> None:
    sample = "\n".join([
        "var a := Color(0.1, 0.2, 0.3)",
        'var b := Color("#ffffff")',
        "var c := Color.WHITE",
        'var d := Color.html("#102030")',
        "var e := Color8(10, 20, 30)",
        'var f := Color(BwTokens.colour("ink", BwTheme.dark), 0.5)',
        "var g := Color.TRANSPARENT",
        "# Color(1, 1, 1) in a comment",
        'var h := "Color(1, 1, 1) in words"',
        '## Color.WHITE in a doc line',
        'const SVG := """<svg fill="#fff">',
        "Color(1, 0, 0) inside the string",
        '"""',
    ])
    found = sum(len(LITERAL.findall(line)) for line in code_of(sample))
    assert found == 5, found


def test_no_new_colour_drawn_by_hand_in_the_interface() -> None:
    now = counts()
    grown = {name: (n, CEILING.get(name, 0)) for name, n in now.items() if n > CEILING.get(name, 0)}
    assert not grown, (
        "colours drawn by hand in src/ui (file: now, most): take them from the theme's roles and tokens "
        "(BwTheme, BwTokens, a theme_type_variation; docs/APP_DESIGN_SYSTEM.md), or for the 3D view's own "
        f"and parts' colours add the file to EXEMPT with why: {grown}")


def test_the_exempt_files_are_there() -> None:
    """An exempt file renamed or gone leaves the table, not a name that
    exempts the next file to take it."""
    for name in EXEMPT:
        assert (UI / name).exists(), name
