"""This part's sheet lists a part's rows by use, and loses none.

A finger held on a part on a phone or a tablet opens This part, a sheet of
the commands the desktop's right-click menu has (Shell.ON_A_PART). At
1024 x 768 the list was 1006 points tall in a room of 538, and Delete and
Paint stood at its foot behind Comment, Point and the Selects (railfit).
The sheet now reads Shell.ON_A_PART_BY_USE (uprightfit): the same commands,
the edits of the part first. A command added to the menu and not to the
sheet's order would be missing from the sheet, so the two are read here
from shell.gd and held to the same commands.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def constant(name: str) -> list[str]:
    """The strings of the Array constant [name] in src/ui/shell.gd, in order."""
    text = (ROOT / "src/ui/shell.gd").read_text()
    found = re.search(r"^const " + re.escape(name) + r": Array = \[(.*?)\]", text, re.S | re.M)
    assert found, f"no const {name} in shell.gd"
    return re.findall(r'"([^"]*)"', found.group(1))


def test_by_use_holds_every_command_once() -> None:
    menu = [item for item in constant("ON_A_PART") if item != "-"]
    by_use = constant("ON_A_PART_BY_USE")
    assert len(by_use) == len(set(by_use)), "a command twice in ON_A_PART_BY_USE"
    assert "-" not in by_use
    assert sorted(by_use) == sorted(menu), (
        f"missing from the sheet: {sorted(set(menu) - set(by_use))}; "
        f"not on the menu: {sorted(set(by_use) - set(menu))}")


def test_the_part_edits_come_first() -> None:
    assert constant("ON_A_PART_BY_USE")[:4] == ["delete", "paint", "duplicate", "copy"]


def test_the_sheet_reads_the_order_by_use() -> None:
    text = (ROOT / "src/ui/phone_shell.gd").read_text()
    body = text[text.index("func _fill_context("):]
    body = body[:body.index("\nfunc ")]
    assert "Shell.ON_A_PART_BY_USE" in body
    assert "Shell.ON_A_PART)" not in body
