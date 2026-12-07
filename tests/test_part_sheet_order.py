"""This part's sheet lists a part's rows by use, and loses none.

A finger held on a part on a phone or a tablet opens This part, a sheet of
the commands the desktop's right-click menu on a part has (Commands.CONTEXT's
"part"). At 1024 x 768 the list was 1006 points tall in a room of 538, and
Delete and Paint stood at its foot behind Comment, Point and the Selects
(railfit). The sheet now reads Commands.PART_BY_USE (uprightfit): the same
commands, the edits of the part first. A command added to the menu and not
to the sheet's order would be missing from the sheet, so the two are read
here from src/core/commands.gd and held to the same commands.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAYOUT = ROOT / "src/core/commands.gd"


def constant(name: str) -> list[str]:
    """The strings of the Array constant [name] in src/core/commands.gd, in order."""
    text = LAYOUT.read_text()
    found = re.search(r"^const " + re.escape(name) + r": Array = \[(.*?)\]", text, re.S | re.M)
    assert found, f"no const {name} in commands.gd"
    return re.findall(r'"([^"]*)"', found.group(1))


def part_menu() -> list[str]:
    """The menu on a part's rows, the lines ("-", "-Select") left out and a
    submenu's rows in its place (Change parts ›, menus2)."""
    text = LAYOUT.read_text()
    found = re.search(r'^\t"part": \[(.*?)\],\n', text, re.S | re.M)
    assert found, "no menu on a part in Commands.CONTEXT"
    out = []
    for item in re.findall(r'"([^"]*)"', found.group(1)):
        if item.startswith(">"):
            sub = re.search(r'^\t"' + re.escape(item[1:]) + r'": \[(.*?)\],\n', text, re.S | re.M)
            assert sub, f"no submenu {item} in Commands.SUBMENUS"
            out += [row for row in re.findall(r'"([^"]*)"', sub.group(1)) if not row.startswith("-")]
        elif not item.startswith("-"):
            out.append(item)
    return out


def test_by_use_holds_every_command_once() -> None:
    """Every command of the desk's menu on a part is on a finger's sheet,
    once; the sheet lists whole what the desk folds (Select by ›, Steps ›,
    Change parts ›), and keeps rows the desk's shorter menu left to the
    inspector (Properties) and to the sub-assembly's menu (Point it out)."""
    by_use = [item for item in constant("PART_BY_USE") if not item.startswith("-")]
    assert len(by_use) == len(set(by_use)), "a command twice in PART_BY_USE"
    text = LAYOUT.read_text()
    found = re.search(r'^\t"part": \[(.*?)\],\n', text, re.S | re.M)
    top = [item for item in re.findall(r'"([^"]*)"', found.group(1)) if not item[0] in "->"]
    assert set(top) <= set(by_use), f"missing from the sheet: {sorted(set(top) - set(by_use))}"
    assert set(by_use) <= set(part_menu()) | {"show_properties", "together_point"}, (
        f"not on the menu: {sorted(set(by_use) - set(part_menu()))}")


def test_the_part_edits_come_first() -> None:
    assert constant("PART_BY_USE")[:4] == ["delete", "paint", "duplicate", "copy"]


def test_the_sheet_reads_the_order_by_use() -> None:
    text = (ROOT / "src/ui/phone_shell.gd").read_text()
    body = text[text.index("func _fill_context("):]
    body = body[:body.index("\nfunc ")]
    assert "Commands.PART_BY_USE" in body
    assert 'CONTEXT["part"]' not in body
