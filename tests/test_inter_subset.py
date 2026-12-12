"""Inter's faces are cut to the characters the app shows (tools/web/inter_subset.py,
speed4): every character of a shipped string that the whole face draws is in
the cut one, so a new word with a new letter fails here until the faces are
cut again; and the cut faces are a fraction of the whole, which nothing ships.
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools/web"))

import inter_subset  # noqa: E402


def test_every_shipped_string_draws_in_the_faces() -> None:
    """The words of every language, the scripts' strings and the catalogue's
    names, and what a person types (Latin-1, Latin Extended-A, Greek,
    Cyrillic): each character the whole face has, the cut one has too."""
    assert inter_subset.missing() == {}


def test_a_new_letter_is_caught(tmp_path: Path) -> None:
    """A word of the words' files with a letter the cut faces lack (Vietnamese
    ữ, which the whole face draws) is said by weight."""
    for part in ("locale", "tools/fonts/inter", "ui/theme/fonts"):
        (tmp_path / part).mkdir(parents=True)
    for weight in inter_subset.WEIGHTS:
        for part in ("tools/fonts/inter", "ui/theme/fonts"):
            (tmp_path / part / f"InterText-{weight}.ttf").write_bytes(
                (ROOT / part / f"InterText-{weight}.ttf").read_bytes())
    (tmp_path / "locale/vi.po").write_text('msgid "Save"\nmsgstr "Lưu nữ"\n', encoding="utf-8")
    lacks = inter_subset.missing(tmp_path)
    assert sorted(lacks) == list(inter_subset.WEIGHTS)
    assert all(any("U+1EEF" in c for c in chars) for chars in lacks.values())


def test_the_faces_are_cut_from_the_whole_ones() -> None:
    """Each cut face maps only characters the whole face does, and is under
    half its size; the whole faces sit where Godot imports nothing
    (tools/fonts/.gdignore) and the export ships nothing (tools/*)."""
    assert (ROOT / "tools/fonts/.gdignore").exists()
    assert (ROOT / "tools/fonts/inter/OFL.txt").read_text().startswith("Copyright 2020 The Inter Project Authors")
    for weight in inter_subset.WEIGHTS:
        whole, cut = inter_subset.whole_face(weight), inter_subset.face(weight)
        assert inter_subset.char_map(cut) <= inter_subset.char_map(whole)
        assert inter_subset.PEOPLE & inter_subset.char_map(whole) <= inter_subset.char_map(cut)
        assert cut.stat().st_size < whole.stat().st_size / 2
    assert "tools/*" in (ROOT / "export_presets.cfg").read_text()
