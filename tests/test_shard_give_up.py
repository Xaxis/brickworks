"""A shard tool whose shard the watchdog ended fails the run: its report reads only the rows written."""
from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import connection_audit  # noqa: E402
import steps_score  # noqa: E402

ENDED = ("shard 0 printed a script error (above) and then nothing for 15 min, "
         "so the watchdog (tools/probe_watch.py) ended it: failed")


def _fake(said: str, code: int) -> list[str]:
    return [sys.executable, "-c", f"import sys; print({said!r}); sys.exit({code})"]


def test_connection_audit_fails_a_run_with_a_shard_given_up(monkeypatch, tmp_path, capsys):
    monkeypatch.setattr(connection_audit.time, "sleep", lambda s: None)
    monkeypatch.setattr(connection_audit, "_shard_command", lambda *a, **k: _fake(ENDED, 1))
    assert connection_audit.run(1, tmp_path / "out", [], data=tmp_path / "data") == 1
    out = capsys.readouterr().out
    assert "shard 0: " + ENDED + "; given up" in out
    assert "1 of 1 shards given up (above): their files are not in the rows" in out


def test_connection_audit_run_that_finishes_says_nothing_more(monkeypatch, tmp_path, capsys):
    monkeypatch.setattr(connection_audit.time, "sleep", lambda s: None)
    monkeypatch.setattr(connection_audit, "_shard_command", lambda *a, **k: _fake("ok", 0))
    assert connection_audit.run(1, tmp_path / "out", [], data=tmp_path / "data") == 0
    assert "given up" not in capsys.readouterr().out


def test_steps_score_fails_a_run_with_files_never_scored(monkeypatch, tmp_path, capsys):
    monkeypatch.setattr(steps_score.time, "sleep", lambda s: None)
    monkeypatch.setattr(steps_score, "HEAVY", Path(sys.executable))
    fake = tmp_path / "fake.py"
    fake.write_text(f"import sys; print({ENDED!r}); sys.exit(1)\n")
    monkeypatch.setattr(steps_score.probe_watch, "command", lambda *a: [str(fake)])
    code = steps_score.run("x", tmp_path / "out", 1, 1, project=tmp_path, files=["a.ldr", "b.ldr"])
    out = capsys.readouterr().out
    assert code == 1, out
    assert "2 of 2 files never scored (shards given up, above)" in out
