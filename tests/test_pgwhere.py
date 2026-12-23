"""Where node's pg and a Postgres are (tools/pgwhere.mjs, pgtests 2026-12-22), and what a Postgres test does
without them.

rel-m525's ownedparts and canbuild exited at once, looking for pg only at /tmp/pg, and every CI gate had
skipped the Postgres tests for the same want, which hid four reds. One resolver now answers the tests, the
flows, preview_checks.sh and the SQL tools: PG_MODULE when set (and then only there), the box's own install
under ~/.local/share/brickworks/pg, then /tmp/pg. A Postgres test without them fails, unless the box says it
has none on purpose (NO_POSTGRES=1).
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
TMP_PG = Path("/tmp/pg/node_modules/pg/lib/index.js")

pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="no node")


def _where(env: dict, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["node", str(ROOT / "tools/pgwhere.mjs"), *args], capture_output=True, text=True, timeout=60,
                          env=env, stdin=subprocess.DEVNULL)


def _box(home: Path, **more: str) -> dict:
    env = {key: value for key, value in os.environ.items() if key not in ("PG_MODULE", "PG_BIN", "NO_POSTGRES")}
    return {**env, "HOME": str(home), **more}


def _pg_at(folder: Path) -> Path:
    entry = folder / "node_modules/pg/lib/index.js"
    entry.parent.mkdir(parents=True)
    entry.write_text("export default {};\n")
    return entry


def test_the_box_install_is_found_without_pg_module(tmp_path: Path) -> None:
    durable = _pg_at(tmp_path / ".local/share/brickworks/pg")
    said = _where(_box(tmp_path))
    assert said.returncode == 0 and said.stdout.strip() == str(durable)


def test_pg_module_wins_and_a_wrong_one_is_said_not_passed_over(tmp_path: Path) -> None:
    _pg_at(tmp_path / ".local/share/brickworks/pg")
    own = _pg_at(tmp_path / "elsewhere")
    assert _where(_box(tmp_path, PG_MODULE=str(own))).stdout.strip() == str(own)
    wrong = _where(_box(tmp_path, PG_MODULE=str(tmp_path / "nope.js")))
    assert wrong.returncode == 1 and wrong.stdout == ""
    assert f"PG_MODULE={tmp_path / 'nope.js'} is not there" in wrong.stderr


def test_none_anywhere_says_how_to_install_it(tmp_path: Path) -> None:
    said = _where(_box(tmp_path))
    if TMP_PG.exists():
        assert said.returncode == 0 and said.stdout.strip() == str(TMP_PG)
    else:
        assert said.returncode == 1
        assert f"npm install --prefix {tmp_path}/.local/share/brickworks/pg pg@8" in said.stderr


def test_env_names_postgres_too(tmp_path: Path) -> None:
    durable = _pg_at(tmp_path / ".local/share/brickworks/pg")
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    for tool in ("initdb", "postgres"):
        (bin_dir / tool).write_text("")
    got = json.loads(_where(_box(tmp_path, PG_BIN=str(bin_dir)), "--env").stdout)
    assert got == {"PG_MODULE": str(durable), "PG_BIN": str(bin_dir), "missing": ""}
    (bin_dir / "initdb").unlink()
    got = json.loads(_where(_box(tmp_path, PG_BIN=str(bin_dir)), "--env").stdout)
    assert got["PG_BIN"] is None and got["missing"] == f"Postgres: PG_BIN={bin_dir} has no initdb and postgres"


def _postgres_env(env: dict) -> subprocess.CompletedProcess:
    """tools/pgwhere.py's postgres_env() in a process of its own, under minitest's or pytest's skip."""
    code = ("import sys; sys.path.insert(0, 'tools'); import pgwhere\n"
            "try:\n    pgwhere.postgres_env(); print('found')\n"
            "except AssertionError as e:\n    print('failed:', e)\n"
            "except BaseException as e:\n    print('skipped:', type(e).__name__, e)\n")
    return subprocess.run([sys.executable, "-c", "import types, sys; sys.modules.setdefault('pytest', types.SimpleNamespace("
                           "skip=lambda why: (_ for _ in ()).throw(type('Skipped', (Exception,), {})(why))))\n" + code],
                          cwd=ROOT, capture_output=True, text=True, timeout=60, env=env, stdin=subprocess.DEVNULL)


def test_a_postgres_test_without_pg_fails_unless_the_box_says_it_has_none(tmp_path: Path) -> None:
    gone = str(tmp_path / "nope.js")
    failed = _postgres_env(_box(tmp_path, PG_MODULE=gone)).stdout
    assert failed.startswith("failed: a Postgres test with no Postgres here:") and f"PG_MODULE={gone} is not there" in failed
    skipped = _postgres_env(_box(tmp_path, PG_MODULE=gone, NO_POSTGRES="1")).stdout
    assert skipped.startswith("skipped: Skipped NO_POSTGRES=1:") and gone in skipped
