"""The environment for a test that runs the site's SQL in a Postgres of its own (pgtests, 2026-12-22).

Fourteen test files each looked for node's pg and Postgres on their own and, finding neither, returned or
skipped: every CI gate skipped them for want of pg at /tmp/pg, and four reds (rel-m525) went unseen for a
week. Where the two are is tools/pgwhere.mjs's to say, the same answer the flows and preview_checks.sh get.

A test that cannot find them now fails, saying what is missing and how to install it. Only a box told it
has no Postgres on purpose (NO_POSTGRES=1, as CI on GitHub) skips them, and minitest and pytest count and
name each skip.
"""

from __future__ import annotations

import functools
import json
import os
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


@functools.cache
def _found() -> tuple[str, str, str]:
    if shutil.which("node") is None:
        return "", "", "no node here"
    done = subprocess.run(["node", str(ROOT / "tools/pgwhere.mjs"), "--env"], capture_output=True, text=True, timeout=60,
                          stdin=subprocess.DEVNULL)
    if done.returncode != 0:
        return "", "", f"tools/pgwhere.mjs failed: {done.stderr.strip()[-300:]}"
    got = json.loads(done.stdout.strip().splitlines()[-1])
    return got["PG_MODULE"] or "", got["PG_BIN"] or "", got["missing"]


def postgres_env() -> dict:
    """os.environ with PG_MODULE and PG_BIN set, for a fixture's node. Without them: a skip on a box set
    NO_POSTGRES=1, else an AssertionError naming what is missing."""
    pg_module, pg_bin, missing = _found()
    if not missing:
        return {**os.environ, "PG_MODULE": pg_module, "PG_BIN": pg_bin}
    if os.environ.get("NO_POSTGRES") == "1":
        import pytest  # minitest's stand-in, where there is no pytest

        pytest.skip(f"NO_POSTGRES=1: {missing}")
    raise AssertionError(f"a Postgres test with no Postgres here: {missing} (NO_POSTGRES=1 on a box without one on purpose)")
