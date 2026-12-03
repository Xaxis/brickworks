"""pick_pairs.py run: a pair with no pick fails the run, since `report` reads only what was written."""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from bench import pick_pairs  # noqa: E402


def _run(monkeypatch, tmp_path, answers):
    monkeypatch.setattr(pick_pairs, "RESULTS", tmp_path)
    monkeypatch.setattr(pick_pairs, "design", lambda arm, number: {"key": f"{arm}:{number}"})
    said = iter(answers)

    def ask(first, second, number, out):
        return {"number": number, "first": first["key"], "second": second["key"], **next(said)}
    monkeypatch.setattr(pick_pairs, "ask", ask)
    args = argparse.Namespace(out="o", arms="a:1,b:1", subjects="1-1", jobs=1)
    return pick_pairs.run(args)


def test_every_pair_picked_passes_and_says_nothing_more(monkeypatch, tmp_path, capsys):
    assert _run(monkeypatch, tmp_path, [{"keep": "A", "kept": "a:1:1-1"},
                                        {"keep": "B", "kept": "a:1:1-1"}]) == 0
    assert "got no pick" not in capsys.readouterr().out


def test_a_pair_the_watchdog_ended_fails_the_run_and_says_how_many(monkeypatch, tmp_path, capsys):
    ended = ("pick_pairs.py: pick_pair.gd printed a script error (above) and then nothing for 2 min, "
             "so the watchdog (tools/probe_watch.py) ended it: failed")
    assert _run(monkeypatch, tmp_path, [{"keep": "A", "kept": "a:1:1-1"}, {"error": ended}]) == 1
    out = capsys.readouterr().out
    assert "1 of 2 asks got no pick (above); run again to ask only those" in out
    assert "so the watchdog" in out
