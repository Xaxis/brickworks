"""Building now's cards ask only for a picture that is there (leftover1230,
2026-12-30).

web/live-now.js guessed /m/<model>.webp for every show open to watchers, on
the home feed and a designer's profile: a model shared from the site has no
.webp, so each was a 404 on every page view and poll, then a blank box.
api/together.js op=live now names each show's picture as /m/ serves it
(pictureOfShow: its .webp at its version, else its page's .png, else null),
read from shared_models beside the listing's other reads, published links
only. tests/fixtures/together/live_pictures_check.mjs runs the real handler
against a database kept in the fixture; the page's side is
tools/web/live_pictures_flow.mjs.
"""

from __future__ import annotations

import functools
import json
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent

pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="needs node")


@functools.cache
def _run() -> dict:
    done = subprocess.run(["node", "tests/fixtures/together/live_pictures_check.mjs"], cwd=ROOT, capture_output=True,
                          text=True, timeout=120, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stderr[-3000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_each_show_names_the_picture_its_model_has_and_none_it_lacks():
    said = _run()
    assert said["status"] == 200
    pictures = said["pictures"]
    assert pictures["Pict0Both1"] == "/m/Pict0Both1.webp?v=mx3xkao0"
    assert pictures["Pict0Png01"] == "/m/Pict0Png01.png"
    assert pictures["Pict0None1"] is None
    # /m/ serves a published link's alone: a link taken down has none to show.
    assert pictures["Pict0Priv1"] is None
    assert pictures["none"] is None


def test_the_pictures_cost_one_read_and_none_without_a_model():
    said = _run()
    assert len(said["reads"]) == 1
    read = said["reads"][0]
    assert "published=is.true" in read and "select=id,has_image,has_thumb,updated_at" in read
    assert said["bare"] == {"shows": 1, "reads": 0}
