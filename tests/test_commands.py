"""The command registry's layout (src/core/commands.gd) holds together.

Every command shows where Commands lists it, each list once: the menus,
the toolbar's labelled groups, the right-click menus, the phone's bar and
More's tiles. The running app's own check is Commands.faults(), which
command_parity_probe asserts; these are the parts of it a file can say: a
picture that is there, one home a command, a phone button with its word, the
generators reading the registry and not lists of their own.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAYOUT = (ROOT / "src/core/commands.gd").read_text(encoding="utf-8")
SHELL = (ROOT / "src/ui/shell.gd").read_text(encoding="utf-8")


def block(name: str, opener: str = "[", closer: str = "\n]\n") -> str:
    start = LAYOUT.index(f"const {name}")
    start = LAYOUT.index(opener, start)
    return LAYOUT[start:LAYOUT.index(closer, start)]


def test_every_toolbar_picture_is_there() -> None:
    pairs = re.findall(r'\["([>@a-z_]+)", "([a-z_]+)"\]', block("TOOLBAR"))
    assert len(pairs) >= 30, pairs
    for name, icon in pairs:
        assert (ROOT / f"assets/ui/tools/{icon}.svg").exists(), f"{name}'s picture {icon}.svg"


def test_the_toolbar_is_labelled_groups() -> None:
    captions = re.findall(r'^\t\["(\w+)", \d+, \[', block("TOOLBAR"), re.M)
    for wanted in ["Select", "Place", "Transform", "Colour", "View", "Steps"]:
        assert wanted in captions, captions
    names = [n for n, _ in re.findall(r'\["([>@a-z_]+)", "([a-z_]+)"\]', block("TOOLBAR"))]
    assert len(names) == len(set(names)), "a command twice on the toolbar"


def test_a_command_has_one_menu_home() -> None:
    menus = re.findall(r'"([a-z_0-9]+)"', block("MENUS"))
    subs = re.findall(r'"([a-z_0-9]+)"', block("SUBMENUS", "{", "\n}\n"))
    named = [n for n in menus if not n[0].isupper()]
    rows = named + subs
    # A submenu's own name is a key of SUBMENUS, written beside its rows.
    keys = set(re.findall(r'^\t"([a-z_]+)": \[', block("SUBMENUS", "{", "\n}\n"), re.M))
    rows = [r for r in rows if r not in keys]
    twice = sorted({r for r in rows if rows.count(r) > 1})
    assert not twice, f"in two menus: {twice}"


def test_every_phone_button_has_its_word() -> None:
    bar = re.findall(r'\["(\w+)", "(\w*)", "(\w*)"\]', block("PHONE_BAR"))
    short = dict(re.findall(r'"(\w+)": "([^"]+)"', block("SHORT", "{", "}")))
    assert [b[0] for b in bar] == ["parts", "colour", "move", "turn", "select", "delete", "more"]
    for what, command, _icon in bar:
        assert what == "more" or command in short, f"the phone's {what} ({command}) has no short word"


def test_the_generators_read_the_registry() -> None:
    toolbar = (ROOT / "src/ui/toolbar.gd").read_text(encoding="utf-8")
    assert "Commands.TOOLBAR" in toolbar and "const GROUPS" not in toolbar and "const SAYS" not in toolbar
    palette = (ROOT / "src/ui/command_palette.gd").read_text(encoding="utf-8")
    assert "Commands.home" in palette and "shell.commands.names()" in palette
    phone = (ROOT / "src/ui/phone_shell.gd").read_text(encoding="utf-8")
    assert "Commands.MORE_TILES" in phone and "Commands.phone_bar()" in phone
    assert "ON_A_PART_WORDS" not in SHELL and "ON_A_PART_WORDS" not in phone
    # The tables live once: Shell names them, it does not hold them.
    for name in ["MENUS", "SUBMENUS", "APP_MENU", "SUBMENU_WORDS"]:
        assert re.search(rf"^const {name} := Commands\.{name}$", SHELL, re.M), name


def test_every_right_click_menu_is_there() -> None:
    kinds = re.findall(r'^\t"(\w+)": \[', block("CONTEXT", "{", "\n}\n"), re.M)
    assert kinds == ["part", "group", "step", "empty"], kinds
