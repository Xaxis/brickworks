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


def test_every_command_shell_adds_has_a_home() -> None:
    """A menu row, or the bar's control BAR_HOMES names, as Commands.faults() asks of the running app.
    Notices (275016a30, 12-22) was added with neither, and only windowed probes, which no release ran,
    said "notices is in no menu" (radial_menu_phone, red on the nightly's list for four days)."""
    rows = set(re.findall(r'"([a-z_0-9]+)"', block("MENUS") + block("SUBMENUS", "{", "\n}\n")))
    bar = set(re.findall(r'"([a-z_0-9]+)":', block("BAR_HOMES", "{", "}\n")))
    # Whole names: "cut_" + axis and the like are made in a loop, each row of them a menu's.
    added = set(re.findall(r'(?<![\w.])_add\(\s*"([a-z][a-z_0-9]*[a-z0-9])"\s*,', SHELL))
    assert "notices" in added and bar == {"notices"}, (bar, len(added))
    assert not bar & rows, f"a menu row and a home at the bar: {sorted(bar & rows)}"
    assert sorted(added - rows - bar) == [], "in no menu"


def test_more_on_a_touch_screen_holds_every_menu_item_once() -> None:
    # More is a grid of feature tiles (uxfixI, uxaudit5 item 4), no menu tree:
    # each item a touch screen's menus list (Help's search is the Find tile)
    # sits in one tile, or MORE_LEFT_OUT says why not, so nothing a phone could
    # reach from the old accordions is lost.
    tiles = re.findall(r'^\t\["(\w+)", "([^"]+)", "(\w+)", \[(.*?)\]\],?$',
                       block("MORE_FEATURES"), re.M | re.S)
    assert len(tiles) >= 18, tiles
    held: dict[str, str] = {}
    for key, _word, _picture, items in tiles:
        for item in re.findall(r'"([>a-z_0-9-]+)"', items):
            if item == "-":
                continue
            assert item not in held, f"{item} in More's {held.get(item)} and {key}"
            held[item] = key
    left_out = set(re.findall(r'"([>a-z_0-9]+)":', block("MORE_LEFT_OUT", "{", "}")))
    menu_items = [i for i in re.findall(r'"([>a-z_0-9]+)"', block("MENUS")) if i != "palette"]
    missing = sorted(i for i in menu_items if i not in held and i not in left_out)
    assert not missing, f"in no tile of More: {missing}"
    for key in ["steps", "booklet", "render", "parts_list", "collection", "together", "settings"]:
        assert key in {t[0] for t in tiles}, f"More has no {key} tile"


def test_every_phone_button_has_its_word() -> None:
    bar = re.findall(r'\["(\w+)", "(\w*)", "(\w*)"\]', block("PHONE_BAR"))
    short = dict(re.findall(r'"(\w+)": "([^"]+)"', block("SHORT", "{", "}")))
    assert [b[0] for b in bar] == ["parts", "colour", "move", "turn", "delete", "more"]
    for what, command, _icon in bar:
        assert what == "more" or command in short, f"the phone's {what} ({command}) has no short word"


def test_the_generators_read_the_registry() -> None:
    toolbar = (ROOT / "src/ui/toolbar.gd").read_text(encoding="utf-8")
    assert "Commands.TOOLBAR" in toolbar and "const GROUPS" not in toolbar and "const SAYS" not in toolbar
    palette = (ROOT / "src/ui/command_palette.gd").read_text(encoding="utf-8")
    assert "Commands.home" in palette and "shell.commands.names()" in palette
    phone = (ROOT / "src/ui/phone_shell.gd").read_text(encoding="utf-8")
    assert "Commands.MORE_FEATURES" in phone and "Commands.phone_bar()" in phone
    assert "ON_A_PART_WORDS" not in SHELL and "ON_A_PART_WORDS" not in phone
    # The tables live once: Shell names them, it does not hold them.
    for name in ["MENUS", "SUBMENUS", "APP_MENU", "SUBMENU_WORDS"]:
        assert re.search(rf"^const {name} := Commands\.{name}$", SHELL, re.M), name


def test_every_right_click_menu_is_there() -> None:
    kinds = re.findall(r'^\t"(\w+)": \[', block("CONTEXT", "{", "\n}\n"), re.M)
    assert kinds == ["part", "group", "step", "empty"], kinds


# -- One name a command, and a reason for every greyed one (uxaudit4 item 8). --
# Find a command listed "Parts list" twice on an empty model, the step's and
# the model's, each with its own reason, and History greyed said "Not now".
# Commands.faults() holds the same of the running registry (command_parity,
# menus2 and radial_menu probes), the made-up names (the tools, the floors)
# with them; these read what a file can say, so they run without the app.


def _args(text: str, opened: int) -> list[str]:
    """The arguments of the call whose "(" is at [opened], split at its own
    commas: a lambda's or a string's are inside brackets or quotes."""
    depth, quote, part, out = 0, "", "", []
    at = opened
    while True:
        c = text[at]
        if quote:
            part += c
            if c == "\\":
                part += text[at + 1]
                at += 1
            elif c == quote:
                quote = ""
        elif c in "\"'":
            quote = c
            part += c
        elif c in "([{":
            depth += 1
            if depth > 1:
                part += c
        elif c in ")]}":
            depth -= 1
            if depth == 0:
                return out + [part.strip()]
            part += c
        elif c == "," and depth == 1:
            out.append(part.strip())
            part = ""
        else:
            part += c
        at += 1


def command_words(shell: str) -> dict[str, str]:
    """Each command's words, by id, as Shell adds it: _add("id", "words", …),
    and the rows of a table it adds in a loop (["booklet_parts", "words", …])
    where the id is one the menus list."""
    listed = set(re.findall(r'"([a-z][a-z_0-9]*)"', block("MENUS") + block("SUBMENUS", "{", "\n}\n")))
    words: dict[str, str] = {}
    for name, said in re.findall(r'_add\(\s*"([a-z][a-z_0-9]*)",\s*"([^"]*)"', shell):
        words.setdefault(name, said)
    for name, said in re.findall(r'\[\s*"([a-z][a-z_0-9]*)",\s*"([^"]*)"', shell):
        if name in listed:
            words.setdefault(name, said)
    return words


def same_words(shell: str) -> list[list[str]]:
    """Every two or more commands that say the same, as a row shows them:
    without a menu's "…", in any case."""
    by: dict[str, list[str]] = {}
    for name, said in command_words(shell).items():
        by.setdefault(said.removesuffix("…").strip().lower(), []).append(name)
    return sorted(names for names in by.values() if len(names) > 1)


def greyed_without_why(shell: str) -> list[str]:
    """The commands whose own test can grey them and that say nothing of
    what would let them run: no NEEDS entry, no needs set where it is added,
    and not one of the tests Shell names a reason for itself."""
    start = shell.index("const NEEDS: Dictionary")
    needs = set(re.findall(r'"(\w+)":', shell[start:shell.index("\n}\n", start)]))
    own_reason = {"Callable()", "selected", "something", "on_a_step"}
    out: list[str] = []
    for call in re.finditer(r"(?<![\w.])(?<!func )_add\(", shell):
        args = _args(shell, call.end() - 1)
        if len(args) < 5 or args[4] in own_reason:
            continue
        name = args[0].strip('"')
        # A made-up name: its needs set on the command it made, or the floor
        # colours, which Shell gives theirs by name.
        after = shell[call.start():call.start() + 900]
        if name in needs or ".needs = " in after.split("\n\t_add(")[0] or args[0].startswith('"floor_colour_'):
            continue
        out.append(name)
    return out


def test_no_two_commands_say_the_same() -> None:
    words = command_words(SHELL)
    assert len(words) >= 200, len(words)
    assert not same_words(SHELL), f"two commands of one name: {same_words(SHELL)}"


def test_a_greyed_command_says_what_would_let_it_run() -> None:
    assert not greyed_without_why(SHELL), f"greyed with no reason: {greyed_without_why(SHELL)}"
    why_not = SHELL[SHELL.index("func why_not("):SHELL.index("const NEEDS: Dictionary")]
    start = SHELL.index("const NEEDS: Dictionary")
    needs = SHELL[start:SHELL.index("\n}\n", start)]
    for generic in ['"Not now"', '"Not available"', '"Unavailable"', '"Disabled"']:
        assert generic not in why_not and generic not in needs, generic


def test_find_a_command_lists_what_can_run_first() -> None:
    palette = (ROOT / "src/ui/command_palette.gd").read_text(encoding="utf-8")
    # The sort's first key is whether the command is named by what was typed
    # ("save" finds Save, greyed or not), its second whether it can run, before
    # how well it matched.
    assert re.search(r"scored\.append\(\[names_it\(typed, score\), shell\.can\(named\), score,", palette), \
        "named-by then can-run are not the first keys"
