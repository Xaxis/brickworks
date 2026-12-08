"""The site's pictures of the app can't go stale unseen again (siteshots, 2026-12-07).

The home's and the compare page's pictures showed a studio two months gone
and nothing said so. tools/site/site_shots.py --check (and so docs_site
--check) fails when a picture of tools/site/shots.jsonl is missing or not
on the page the list says, and when docs/STUDIO_LAYOUT.md is not the layout
tools/site/shots.stamp says they were last taken at. These run the real
check on a small tree of its own.
"""

from __future__ import annotations

import importlib.util
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOL = ROOT / "tools" / "site" / "site_shots.py"


def tool(tree: Path):
    spec = importlib.util.spec_from_file_location("site_shots_under_test", TOOL)
    module = importlib.util.module_from_spec(spec)
    sys.modules["site_shots_under_test"] = module
    spec.loader.exec_module(module)
    module.ROOT = tree
    module.SCENES = tree / "shots.jsonl"
    module.LOCK = tree / "shots.lock"
    module.STAMP = tree / "shots.stamp"
    module.PLANS = []
    return module


def tree_with_one_picture(tree: Path):
    (tree / "docs").mkdir()
    (tree / "docs/STUDIO_LAYOUT.md").write_text("# The studio, as drawn\n")
    (tree / "web/img").mkdir(parents=True)
    (tree / "web/index.html").write_text('<img src="/img/hero-1200.webp" alt="">')
    (tree / "web/img/hero-1200.webp").write_bytes(b"RIFF")
    (tree / "shots.jsonl").write_text(
        "# a comment line\n"
        + json.dumps({"id": "hero", "out": "web/img/hero-{w}.webp", "sizes": ["1200x675"],
                      "shown": ["web/index.html"], "setup": [{"frames": 1}]}) + "\n")
    (tree / "shots.lock").write_text("hero " + "0" * 64 + " 1200 675\n")
    module = tool(tree)
    module.STAMP.write_text(module.layout_now() + "\n")
    return module


def test_a_picture_made_shown_and_stamped_passes(tmp_path):
    assert tree_with_one_picture(tmp_path).problems() == []


def test_a_layout_changed_since_the_pictures_fails(tmp_path):
    module = tree_with_one_picture(tmp_path)
    (tmp_path / "docs/STUDIO_LAYOUT.md").write_text("# The studio, drawn again: the tool bar moved\n")
    found = module.problems()
    assert len(found) == 1 and "docs/STUDIO_LAYOUT.md changed" in found[0]


def test_no_stamp_fails(tmp_path):
    module = tree_with_one_picture(tmp_path)
    module.STAMP.unlink()
    assert any("STUDIO_LAYOUT.md changed" in p for p in module.problems())


def test_a_missing_file_fails(tmp_path):
    module = tree_with_one_picture(tmp_path)
    (tmp_path / "web/img/hero-1200.webp").unlink()
    assert any(p.startswith("web/img/hero-1200.webp is missing") for p in module.problems())


def test_a_page_that_no_longer_shows_it_fails(tmp_path):
    module = tree_with_one_picture(tmp_path)
    (tmp_path / "web/index.html").write_text("<p>no picture</p>")
    assert any("web/index.html shows none of hero's files" in p for p in module.problems())


def test_a_picture_never_made_fails(tmp_path):
    module = tree_with_one_picture(tmp_path)
    module.LOCK.write_text("")
    assert any("hero was never made" in p for p in module.problems())


def test_a_size_of_another_shape_is_cut_from_the_middle(tmp_path):
    from PIL import Image
    module = tree_with_one_picture(tmp_path)
    wide = Image.new("RGB", (400, 100), (255, 0, 0))
    wide.paste(Image.new("RGB", (100, 100), (0, 0, 255)), (150, 0))
    cut = module.cover(wide, (50, 50))
    assert cut.size == (50, 50)
    assert cut.getpixel((25, 25)) == (0, 0, 255)
