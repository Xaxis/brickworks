"""tools/release/resolve_shots_lock.py keeps, for each conflicted picture, the line whose bytes are the merged .webp."""
from __future__ import annotations

import importlib.util
import os
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
_spec = importlib.util.spec_from_file_location("resolve_shots_lock", ROOT / "tools/release/resolve_shots_lock.py")
rsl = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rsl)

LOCK = """# header
a aaaa 10 10 100
<<<<<<< HEAD
b ours 10 10 200
c ours 10 10 300
=======
b theirs 10 10 250
c theirs 10 10 350
>>>>>>> branch
d dddd 10 10 400
"""


def _dir_with(sizes: dict[str, int]) -> str:
    d = tempfile.mkdtemp()
    for name, n in sizes.items():
        Path(d, name + ".webp").write_bytes(b"x" * n)
    return d


def test_each_picture_keeps_the_line_of_the_webp_the_merge_kept():
    d = _dir_with({"b": 250, "c": 300})
    text, unsettled = rsl.settle(LOCK, d)
    assert unsettled == []
    assert "b theirs 10 10 250\n" in text and "c ours 10 10 300\n" in text
    assert "<<<<<<<" not in text and "b ours" not in text and "c theirs" not in text
    assert text.startswith("# header\na aaaa") and text.endswith("d dddd 10 10 400\n")


def test_a_picture_matching_neither_side_stays_a_conflict():
    d = _dir_with({"b": 999, "c": 300})
    text, unsettled = rsl.settle(LOCK, d)
    assert unsettled == ["b"]
    assert "<<<<<<< HEAD" in text


def test_main_leaves_the_file_when_one_is_unsettled():
    d = _dir_with({"b": 999, "c": 300})
    lock = os.path.join(d, "shots.lock")
    Path(lock).write_text(LOCK)
    assert rsl.main(["x", lock]) == 1
    assert Path(lock).read_text() == LOCK
