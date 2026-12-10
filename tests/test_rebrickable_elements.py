"""The element number a booklet prints under each part (tools/rebrickable.py elements).

A print's LDraw number (3626cp7c) is never Rebrickable's (3626cpr2463), so the
join by number gave every printed head and brick no element, and a seller's
parts list named them by a number no shop sells by. LDraw records Rebrickable's
number in the part's own header ("Rebrickable 3626cpr2463" among its keywords):
that record now joins them. It is a record, not a guess, and never takes a
number that is another part's own.
"""
from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import rebrickable  # noqa: E402


def _joined(monkeypatch, entries: list[dict], rows: list[dict]) -> dict:
    tables = {"parts": [{"part_num": r["part_num"], "name": r.get("name", "")} for r in rows],
              "elements": rows}
    monkeypatch.setattr(rebrickable, "_rows", lambda table: tables[table])
    monkeypatch.setattr(rebrickable, "colour_codes", lambda _colours: {15: 15, 0: 0})
    return rebrickable.elements(entries, [])


def test_a_print_is_joined_by_the_number_ldraw_records(monkeypatch):
    entries = [{"id": "3626cp7c", "name": "Minifig Head with Moustache Pattern",
                "keywords": ["BrickLink 3626pb2054", "Rebrickable 3626cpr2463", "Set 10297"]},
               {"id": "3010pt8", "name": "Brick 1 x 4 with Shop Pattern",
                "keywords": ["Bricklink 3010pb029", "rebrickable 3010pr9942"]}]
    rows = [{"element_id": "6299346", "part_num": "3626cpr2463", "color_id": "15", "design_id": ""},
            {"element_id": "4140350", "part_num": "3010pr9942", "color_id": "15", "design_id": ""}]
    pairs = _joined(monkeypatch, entries, rows)["pairs"]
    assert pairs == {"3626cp7c/15": "6299346", "3010pt8/15": "4140350"}


def test_a_print_with_no_record_stays_unknown(monkeypatch):
    entries = [{"id": "973p12", "name": "Minifig Torso with Riding Jacket Pattern", "keywords": ["Set 6419"]}]
    rows = [{"element_id": "4219500", "part_num": "973pr12", "color_id": "15", "design_id": ""}]
    assert _joined(monkeypatch, entries, rows)["pairs"] == {}


def test_a_record_never_takes_another_parts_own_number(monkeypatch):
    # 3001's own number is 3001; an old mould that records "Rebrickable 3001"
    # must not take 3001's elements from it.
    entries = [{"id": "3001old", "name": "Brick 2 x 4 old", "keywords": ["Rebrickable 3001"]},
               {"id": "3001", "name": "Brick 2 x 4", "keywords": []}]
    rows = [{"element_id": "300101", "part_num": "3001", "color_id": "15", "design_id": ""}]
    assert _joined(monkeypatch, entries, rows)["pairs"] == {"3001/15": "300101"}


def test_a_redirect_and_a_sticker_record_nothing(monkeypatch):
    entries = [{"id": "3626cp7d", "name": "~Moved to 3626cp7c", "moved_to": "3626cp7c",
                "keywords": ["Rebrickable 3626cpr2463"]},
               {"id": "004325a", "name": "Sticker Sheet", "category": "Sticker",
                "keywords": ["Rebrickable 004325"]}]
    rows = [{"element_id": "6299346", "part_num": "3626cpr2463", "color_id": "15", "design_id": ""},
            {"element_id": "777", "part_num": "004325", "color_id": "15", "design_id": ""}]
    assert _joined(monkeypatch, entries, rows)["pairs"] == {}
