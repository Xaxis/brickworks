"""train.sh's merge message: each check a release ships past, with the lead's reason and what was seen there.

A check that cannot run on brickworks.diy (ship.sh's TAG_stale.never) was never seen failing there, so its
line says the lead judged it; rel-m532's devicewalk read "fails on brickworks.diy too" (2026-12-24).
"""

from __future__ import annotations

import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def _merge_message(ro: Path, tag: str) -> str:
    script = (ROOT / "tools/release/train.sh").read_text()
    body = re.search(r"^merge_message\(\) \{\n.*?^\}\n", script, re.S | re.M)
    assert body, "train.sh has no merge_message()"
    run = f'RO="{ro}"; SPEC="{ro}/{tag}.train"\n{body.group(0)}merge_message'
    return subprocess.run(["bash", "-c", run], capture_output=True, text=True, check=True).stdout


def test_a_check_seen_failing_there_and_one_that_cannot_run_there_are_said_apart(tmp_path):
    spec = tmp_path / "t-m9.train"
    spec.mkdir()
    (spec / "title").write_text("the memory made whole\n")
    (spec / "accept").write_text("load\tbusy box, live as slow\ndevicewalk\tdifferent touch steps each run\n")
    (tmp_path / "t-m9_stale.never").write_text("devicewalk\n")
    assert _merge_message(tmp_path, "t-m9").splitlines() == [
        "Merge: the memory made whole",
        "",
        "Ships past load where it fails on brickworks.diy too: busy box, live as slow",
        "Ships past devicewalk, which cannot run on brickworks.diy, as the lead judged: different touch steps each run",
    ]


def test_nothing_shipped_past_is_the_title_alone(tmp_path):
    (tmp_path / "t-m9.train").mkdir()
    (tmp_path / "t-m9.train" / "title").write_text("pages only\n")
    assert _merge_message(tmp_path, "t-m9") == "Merge: pages only\n"
