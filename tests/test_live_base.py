"""live_base.sh: what the release tools diff against is what brickworks.diy serves, else a fresh
origin/main, never the main checkout's own `main`, which lagged at rel-m387 while releases went live
by hand: rel-m410's parse gate read the 506 scripts changed since then, not rel-m409's 137
(trainfast, 2026-12-09). The page is a file here (TRAIN_LIVE), so nothing asks brickworks.diy.
"""

from __future__ import annotations

import os
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def _git(r: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(r), "-c", "user.name=t", "-c", "user.email=t@t", *args],
                          check=True, capture_output=True, text=True).stdout.strip()


def _commit(r: Path, name: str) -> str:
    (r / name).write_text(name)
    _git(r, "add", name)
    _git(r, "commit", "-qm", name)
    return _git(r, "rev-parse", "HEAD")


def _base(clone: Path, page: Path) -> subprocess.CompletedProcess:
    return subprocess.run(["bash", str(ROOT / "tools/release/live_base.sh"), str(clone)], capture_output=True,
                          text=True, timeout=120, stdin=subprocess.DEVNULL,
                          env={**os.environ, "TRAIN_LIVE": f"file://{page}"})


def test_it_is_the_build_the_site_serves_else_origin_main_fetched_now_never_local_main():
    with tempfile.TemporaryDirectory() as t:
        t = Path(t)
        work = t / "work"
        work.mkdir()
        _git(work, "init", "-q", "-b", "main")
        old = _commit(work, "rel-m387")
        live = _commit(work, "rel-m409")
        subprocess.run(["git", "clone", "-q", "--bare", str(work), str(t / "origin.git")], check=True)
        subprocess.run(["git", "clone", "-q", str(t / "origin.git"), str(t / "clone")], check=True)
        clone = t / "clone"
        _git(clone, "reset", "-q", "--hard", old)  # the main checkout's `main`, left behind
        page = t / "app.html"

        page.write_text(f'<script src="/b/{live[:9]}/index.js"></script>\n')
        out = _base(clone, page)
        assert out.returncode == 0 and out.stdout.strip() == live, out.stdout + out.stderr

        # A build this repository does not know, or a site that does not answer: origin/main,
        # fetched now (a release went out since the last fetch).
        newer = _commit(work, "rel-m410")
        _git(work, "push", "-q", str(t / "origin.git"), "main")
        page.write_text('<script src="/b/0123456789abc/index.js"></script>\n')
        out = _base(clone, page)
        assert out.returncode == 0 and out.stdout.strip() == newer, out.stdout + out.stderr
        out = _base(clone, t / "no_page.html")
        assert out.returncode == 0 and out.stdout.strip() == newer, out.stdout + out.stderr
        assert _git(clone, "rev-parse", "main") == old
