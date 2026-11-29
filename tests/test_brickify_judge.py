"""Tests for the Brickify picture judge's verdict (tools/bench/brickify_judge.py, snot30).

A round is refused when a model draws under 6 of 16, and Spot, laid part for part as pre261 and
drawn to the same pixels, drew 10, 5, 5, 3 and 6 over five judgings: the judge's noise alone can
refuse a round. So a model both builds lay alike is "same" and never asked; only the models laid
otherwise are judged, each also against itself (its own A/A), and the verdicts already taken on a
model laid alike are set aside when they are scored again.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from bench import brickify_judge  # noqa: E402

BRICK = ["3001", 4, [1, 0, 0, 0, 0, 1, 0, 24, 0, 0, 1, 0]]
PLATE = ["3020", 1, [1, 0, 0, 20, 0, 1, 0, 0, 0, 0, 1, 0]]


def _lay(run: Path, model: str, placed: list) -> None:
    """A model's lay as brickify_bench.gd writes it under pair4.sh: RUN/MODEL/MODEL/48/smooth.json."""
    where = run / model / model / "48"
    where.mkdir(parents=True)
    (where / "smooth.json").write_text(json.dumps({"placed": placed, "coverage": 1.0}))


def _pictures(where: Path, model: str, shade: int, source: bool = False) -> None:
    where.mkdir(parents=True, exist_ok=True)
    for view in brickify_judge.VIEWS:
        name = f"{model}_source_{view}.png" if source else f"{model}_{view}.png"
        Image.new("RGB", (64, 64), (shade, shade, shade)).save(where / name)


def _runs(tmp_path: Path) -> dict:
    """Two models: "spot" laid alike (its parts in another order), "fox" laid otherwise."""
    a, b = tmp_path / "lay_a", tmp_path / "lay_b"
    _lay(a, "spot", [BRICK, PLATE])
    _lay(b, "spot", [PLATE, BRICK])
    _lay(a, "fox", [BRICK])
    _lay(b, "fox", [BRICK, PLATE])
    for model in ("spot", "fox"):
        _pictures(tmp_path / "source", model, 200, source=True)
        _pictures(tmp_path / "views_a", model, 90)
        _pictures(tmp_path / "views_b", model, 120)
    return {"a": a, "b": b}


def test_a_model_laid_part_for_part_alike_is_same_and_one_laid_otherwise_is_not(tmp_path):
    runs = _runs(tmp_path)
    assert brickify_judge.laid_alike(runs["a"], runs["b"], "spot")
    assert not brickify_judge.laid_alike(runs["a"], runs["b"], "fox")
    # A part moved one plate is another lay.
    moved = tmp_path / "moved"
    _lay(moved, "spot", [BRICK, ["3020", 1, [1, 0, 0, 20, 0, 1, 0, 8, 0, 0, 1, 0]]])
    assert not brickify_judge.laid_alike(runs["a"], moved, "spot")
    # A model either run lacks is judged, not called the same.
    assert not brickify_judge.laid_alike(runs["a"], tmp_path / "nothing", "spot")
    assert not brickify_judge.laid_alike(tmp_path / "nothing", tmp_path / "nothing", "spot")


def test_ask_judges_only_the_changed_models_each_beside_its_own_aa(tmp_path, monkeypatch):
    runs = _runs(tmp_path)
    asked = []

    def answer(where, model, first, second, judge_model):
        asked.append(where)
        return {"picked": "A", "confidence": 60, "reason": "", "faults_a": [], "faults_b": [],
                "looked_at": [], "seconds": 0.1, "model": judge_model}

    monkeypatch.setattr(brickify_judge, "_ask_in", answer)
    out = tmp_path / "judge"
    code = brickify_judge.ask(tmp_path / "source", ("arm", tmp_path / "views_a"),
                              ("pre261", tmp_path / "views_b"), "t", 4, None, 2, "opus", 1, out,
                              runs["a"], runs["b"], aa=True)
    assert code == 0
    record = json.loads((out / "judge_t.json").read_text())
    assert record["unchanged"] == ["spot"]
    # Spot is never asked, neither against pre261 nor against itself.
    assert {v["shot"] for v in record["verdicts"] + record["aa_verdicts"]} == {"fox"}
    assert len(record["verdicts"]) == 4 and len(record["aa_verdicts"]) == 4
    assert len(asked) == 8
    # The A/A puts pre261 beside itself, under two labels.
    assert {(v["first"], v["second"]) for v in record["aa_verdicts"]} <= {
        ("pre261", "pre261 again"), ("pre261 again", "pre261")}
    assert set(record["scores"]["models"]) == {"fox"}
    assert set(record["aa_scores"]["models"]) == {"fox"}
    # Picking A every time, each order half the draws: half the verdicts prefer each.
    assert record["scores"]["models"]["fox"]["mean"] == 0.5


def test_a_models_draws_do_not_hang_on_which_others_are_judged(tmp_path, monkeypatch):
    runs = _runs(tmp_path)
    monkeypatch.setattr(brickify_judge, "_ask_in", lambda *a: {
        "picked": "B", "confidence": 55, "reason": "", "faults_a": [], "faults_b": [],
        "looked_at": [], "seconds": 0.1, "model": "opus"})
    draws = []
    for name, laid in (("with", runs), ("alone", None)):
        brickify_judge.ask(tmp_path / "source", ("arm", tmp_path / "views_a"),
                           ("pre261", tmp_path / "views_b"), name, 6, None, 1, "opus", 3,
                           tmp_path / name, *((laid["a"], laid["b"]) if laid else (None, None)))
        record = json.loads((tmp_path / name / f"judge_{name}.json").read_text())
        draws.append(sorted((v["first"], tuple(v["framings"])) for v in record["verdicts"]
                            if v["shot"] == "fox"))
    assert draws[0] == draws[1]


def test_score_sets_aside_verdicts_on_a_model_laid_alike(tmp_path, capsys):
    runs = _runs(tmp_path)
    verdicts = [{"shot": "spot", "preferred": "pre261", "confidence": 60}] * 13 \
        + [{"shot": "spot", "preferred": "arm", "confidence": 60}] * 3 \
        + [{"shot": "fox", "preferred": "arm", "confidence": 60}] * 9 \
        + [{"shot": "fox", "preferred": "pre261", "confidence": 60}] * 7
    old = tmp_path / "judge_old.json"
    old.write_text(json.dumps({"a": ["arm", "x"], "b": ["pre261", "y"], "same": {"spot": True},
                               "verdicts": verdicts}))
    brickify_judge.score_files([old])
    before = capsys.readouterr().out
    assert "spot" in before and "UNDER 6 of 16" in before
    brickify_judge.score_files([old], runs["a"], runs["b"])
    after = capsys.readouterr().out
    # Spot's 3 of 16 was noise on one picture: set aside, named, and not under the floor.
    assert "same, not judged (1, laid part for part as pre261): spot" in after
    assert "UNDER 6 of 16" not in after
    # The fox's verdicts are scored exactly as before.
    fox = [line for line in after.splitlines() if line.startswith("fox")][0]
    assert fox == [line for line in before.splitlines() if line.startswith("fox")][0]
    assert "0.562" in fox
