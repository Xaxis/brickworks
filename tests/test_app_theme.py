"""The app's two themes (ui/theme/brickworks_light.tres, brickworks_dark.tres),
read as files: every role is in both, every pressable role has its states and a
focus ring, and its words read over its own box (WCAG AA, measured from the
colours the files hold). app_theme_probe checks the same and more in the engine;
this is the suite's, which a merge runs without one.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
THEMES = {"light": ROOT / "ui/theme/brickworks_light.tres", "dark": ROOT / "ui/theme/brickworks_dark.tres",
          "light touch": ROOT / "ui/theme/brickworks_light_touch.tres",
          "dark touch": ROOT / "ui/theme/brickworks_dark_touch.tres"}
BUILDER = ROOT / "ui/theme/bw_theme_builder.gd"
COLOUR = re.compile(r"Color\(([-0-9.e]+), ([-0-9.e]+), ([-0-9.e]+), ([-0-9.e]+)\)")


def read(path: Path) -> tuple[dict[str, dict[str, str]], dict[str, str]]:
    """The file's sub-resources by id (their properties) and its [resource] items."""
    subs: dict[str, dict[str, str]] = {}
    items: dict[str, str] = {}
    current: dict[str, str] | None = None
    for line in path.read_text().splitlines():
        head = re.match(r'\[sub_resource type="(\w+)" id="([^"]+)"\]', line)
        if head:
            current = {"type": head.group(1)}
            subs[head.group(2)] = current
            continue
        if line.startswith("[resource]"):
            current = items
            continue
        if line.startswith("[") or current is None or " = " not in line:
            continue
        key, value = line.split(" = ", 1)
        current[key] = value
    return subs, items


def colour(text: str) -> tuple[float, float, float, float]:
    found = COLOUR.search(text)
    assert found, text
    return tuple(float(found.group(i)) for i in range(1, 5))  # type: ignore[return-value]


def luminance(c: tuple[float, ...]) -> float:
    def lin(v: float) -> float:
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * lin(c[0]) + 0.7152 * lin(c[1]) + 0.0722 * lin(c[2])


def ratio(a: tuple[float, ...], b: tuple[float, ...]) -> float:
    la, lb = luminance(a), luminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def over(top: tuple[float, ...], under: tuple[float, ...]) -> tuple[float, ...]:
    return tuple(under[i] + (top[i] - under[i]) * top[3] for i in range(3)) + (1.0,)


def roles() -> dict[str, str]:
    """BwThemeBuilder.ROLES, read from its source."""
    text = BUILDER.read_text()
    block = text[text.index("const ROLES"):text.index("const HELPERS")]
    return dict(re.findall(r'"(\w+)": "(\w+)"', block))


def surface(items: dict[str, str], subs: dict[str, dict[str, str]], role: str) -> tuple[float, ...]:
    box = subs[items[f"{role}/styles/panel"].split('"')[1]]
    return colour(box["bg_color"])


def test_every_role_is_a_variation_of_its_control_in_both_themes() -> None:
    wanted = roles()
    assert len(wanted) >= 22, wanted
    for name, path in THEMES.items():
        _, items = read(path)
        for role, base in wanted.items():
            assert items.get(f"{role}/base_type") == f'&"{base}"', (name, role)


def test_each_pressable_role_has_every_state_and_a_ring_outside_it() -> None:
    pressable = [r for r, b in roles().items() if b in ("Button", "OptionButton")]
    for name, path in THEMES.items():
        subs, items = read(path)
        for role in pressable:
            for state in ("normal", "hover", "pressed", "disabled", "focus"):
                assert f"{role}/styles/{state}" in items, (name, role, state)
            ring = subs[items[f"{role}/styles/focus"].split('"')[1]]
            assert ring.get("draw_center") == "false" and int(ring.get("border_width_top", 0)) >= 2, (name, role)
            if role not in ("ListRow", "DocTab", "PanelTab"):  # BwThemeBuilder.INSET_RINGS: rows and tabs edge to edge
                assert float(ring.get("expand_margin_top", 0)) >= 2, (name, role)


def test_every_buttons_words_read_over_its_own_box_on_the_panel() -> None:
    """4.5:1 for the words of 13 units in rest, hover, pressed and focus; the
    disabled state is exempt (WCAG 1.4.3) and reported only."""
    pressable = [r for r, b in roles().items() if b in ("Button", "OptionButton")]
    low = []
    for name, path in THEMES.items():
        subs, items = read(path)
        panel = surface(items, subs, "Dialog")
        for role in pressable:
            for state, item in (("normal", "font_color"), ("hover", "font_hover_color"),
                                ("pressed", "font_pressed_color"), ("normal", "font_focus_color")):
                box = subs[items[f"{role}/styles/{state}"].split('"')[1]]
                fill = over(colour(box["bg_color"]), panel) if "bg_color" in box else panel
                r = ratio(colour(items[f"{role}/colors/{item}"]), fill)
                if r < 4.5:
                    low.append(f"{name} {role} {state} {r:.2f}")
    assert not low, low


def test_a_dialogs_words_and_a_fields_edge_read() -> None:
    for name, path in THEMES.items():
        subs, items = read(path)
        panel = surface(items, subs, "Dialog")
        for role in ("DialogTitle", "DialogBody", "SectionHeader", "FieldLabel", "FieldHelp", "FieldError",
                     "NoticeText", "NoticeButton"):
            assert ratio(colour(items[f"{role}/colors/font_color"]), panel) >= 4.5, (name, role)
        # A field's edge is the line role's hairline (lookrules, 12-07: the
        # owner called the bright grey edges wrong), the field told by its own
        # ground; the keyboard's ring round it is what must stand out, 3:1.
        field = subs[items["Field/styles/normal"].split('"')[1]]
        edge = [float(v) for v in field["border_color"].split("(")[1].rstrip(")").split(",")]
        line = token_line(name.startswith("dark"))
        assert all(abs(a - b) < 0.003 for a, b in zip(edge, line)), (name, edge, line)
        ring = subs[items["Field/styles/focus"].split('"')[1]]
        assert ratio(colour(ring["border_color"]), panel) >= 3.0, name


def token_line(dark: bool) -> list[float]:
    """The line role's colour, RGBA 0-1, from BwTokens."""
    tokens = (ROOT / "ui/theme/bw_tokens.gd").read_text()
    table = tokens.split("const LIGHT")[0 if dark else 1]
    hexa = table.split('"line": "#')[1][:8]
    return [int(hexa[i:i + 2], 16) / 255 for i in range(0, 8, 2)]


def test_the_type_is_three_faces_of_inter_drawn_as_a_distance_field() -> None:
    """One face per weight, each imported as MSDF (its .import committed: a
    fresh checkout would import a plain font), and no face with overlapping
    contours, which MSDF draws with notches (make_themes.gd)."""
    assert (ROOT / "ui/theme/fonts/OFL.txt").read_text().startswith("Copyright 2020 The Inter Project Authors")
    for weight in (400, 500, 620):
        face = ROOT / f"ui/theme/fonts/InterText-{weight}.ttf"
        assert face.read_bytes()[:4] == b"\x00\x01\x00\x00"
        # A static face: no variation table, whose overlaps could not be merged.
        assert b"fvar" not in face.read_bytes()[:400]
        imported = Path(str(face) + ".import").read_text()
        assert "multichannel_signed_distance_field=true" in imported
        for path in THEMES.values():
            assert f'path="res://ui/theme/fonts/InterText-{weight}.ttf"' in path.read_text()


def test_the_app_does_not_use_the_themes_yet() -> None:
    """themecore changes nothing the app shows: the project's theme stays the
    engine's until a unit moves the app onto it."""
    assert "gui/theme/custom" not in (ROOT / "project.godot").read_text()


def test_a_touch_theme_pads_every_target_to_a_finger() -> None:
    """The touch themes are the desk's with every target taller: a button's
    and a field's room above and below grows by 6 units (32 to 44 exactly, the
    size scale's: it was a unit spare each side, 46, off the scale, lookrules),
    a list row's by 8 (28), an icon button's by 6 (32), a menu's rows to 28
    between. app_theme_probe measures each at 44 or more."""
    for colour in ("light", "dark"):
        desk_subs, desk = read(THEMES[colour])
        touch_subs, touch = read(THEMES[colour + " touch"])
        for role, grows in (("SecondaryButton", 6), ("Field", 6), ("ListRow", 8), ("IconButton", 6)):
            box = f"{role}/styles/normal"
            before = float(desk_subs[desk[box].split('"')[1]]["content_margin_top"])
            after = float(touch_subs[touch[box].split('"')[1]]["content_margin_top"])
            # A field grows 0.01 more: an empty one lays out Inter's 15.98, not 16.
            assert abs(after - before - grows) < 0.02, (colour, role, before, after)
        # A menu's row: 30 units at a desk (menus2, menu.png), a finger's 44 on touch:
        # the gap round Inter at 13's 16-unit line (redprobes: it was set for 14).
        assert touch["Menu/constants/v_separation"] == "28" and desk["Menu/constants/v_separation"] == "14"


def test_the_engines_own_controls_are_styled() -> None:
    """A model tree, a parts list, tabs, words at length, a slider and the
    file chooser take the theme's look, not the engine's grey."""
    for name, path in THEMES.items():
        _, items = read(path)
        for key in ("Tree/styles/selected", "Tree/icons/arrow", "ItemList/styles/selected", "TabBar/styles/tab_selected",
                    "TabContainer/styles/panel", "HSlider/styles/slider", "HSlider/icons/grabber",
                    "RichTextLabel/colors/default_color", "RichTextLabel/fonts/italics_font",
                    "FileDialog/colors/folder_icon_color", "VScrollBar/styles/grabber", "PopupMenu/styles/hover"):
            assert key in items, (name, key)
