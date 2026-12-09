"""preview_checks.sh begins its checks longest first, by what each took when it last passed here.

rel-m410's dialogs_1024, 1,555 s of its battery's 6,495, was named last, began 10.5 minutes in,
and the battery ended with it (trainfast, 2026-12-09). Run in its own dry mode (PC_DRY: each
check a sleep, no browser, no slot, no database), one at a time, so the order they ran is the
order they began.
"""

from __future__ import annotations

import os
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# What each took when it last passed here, in a battery of a release before.
HISTORY = """app_menu exit=0 fails=0 112s said=22 :: ok
site exit=1 fails=1 900s said=144 :: FAIL a run that failed is not its time while it has a pass
bin exit=0 fails=0 538s said=66 :: ok
dialogs_1024 exit=0 fails=0 1555s said=308 :: ok
site exit=0 fails=0 645s said=144 :: ok
done
"""


def _battery(names: list[str], **env: str) -> list[str]:
    with tempfile.TemporaryDirectory() as t:
        r = Path(t) / "repo"
        for f in ("tools/release/preview_checks.sh", "tools/release/live_db_lib.sh"):
            (r / f).parent.mkdir(parents=True, exist_ok=True)
            (r / f).write_text((ROOT / f).read_text())
        (r / ".env").write_text("VERCEL_BYPASS=stand-in\n")
        subprocess.run(["git", "init", "-q", str(r)], check=True)
        out = Path(t) / "out"
        out.mkdir()
        (out / "rel-m1_pv.out").write_text(HISTORY)
        (out / "bounds").write_text("".join(f"{n} 1\n" for n in names))
        run = subprocess.run(
            ["bash", str(r / "tools/release/preview_checks.sh"), "https://dry.invalid", str(r), "t_pv", *names],
            env={**os.environ, "RELEASE_OUT": str(out), "PC_DRY": "2", "PC_AT_ONCE": "1",
                 "PC_BOUNDS": str(out / "bounds"), "TMPDIR": t, **env},
            capture_output=True, text=True, timeout=120, stdin=subprocess.DEVNULL)
        assert run.returncode == 0, run.stdout + run.stderr
        ran = [line.split()[0] for line in (out / "t_pv.out").read_text().splitlines() if " exit=" in line]
        assert sorted(ran) == sorted(names), ran
        return ran


def test_the_longest_check_begins_first_and_one_never_timed_before_it():
    """art has no line here: at its bound (2,700 s) it begins first, as it may be the longest."""
    assert _battery(["app_menu", "site", "bin", "dialogs_1024", "art"]) == [
        "art", "dialogs_1024", "site", "bin", "app_menu"]


def test_a_caller_that_orders_its_own_list_keeps_it():
    """nightly.sh puts the checks proven longest ago first, for the time it has."""
    names = ["app_menu", "site", "bin", "dialogs_1024"]
    assert _battery(names, PC_KEEP_ORDER="1") == names
