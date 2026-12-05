"""Tests for tools/bench/realset.py: what is left out, how the halves are drawn, the brief.

The test against real sets is worth something only if its subjects are ones
no round was tuned on, its two halves are the same every time and never
share a set, each half has its characters, and the brief says the subject
and its scale without the set's own file. Each of those is pinned here on
names and pools written by hand, so a rule that quietly stops working (or a
function that returns nothing) fails a test rather than a round.
"""

from __future__ import annotations

import functools
import json
import os
import random
import shutil
import sys
from pathlib import Path
from types import SimpleNamespace

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import style  # noqa: E402
from bench import realset, suite  # noqa: E402
from style import PartInfo, Parts  # noqa: E402

CANNED = ROOT / "tests" / "fixtures" / "bench" / "pair_reply.json"
needs_sets = pytest.mark.skipif(not realset.FILES.is_dir() or not realset.INDEX.exists(),
                                reason="no vendor/omr (tools/omr.py fetch)")


# -- what is left out -----------------------------------------------------------


def test_every_suite_subject_is_left_out_by_its_kind():
    for subject in suite.SUITE:
        assert realset.excluded(subject.title, "") is not None, subject.title


def test_kinds_rounds_touched_are_left_out_whatever_the_set_is_called():
    touched = [("Fire Station", "Town"), ("Police Car", "Town"), ("Barn Owl", "Creator"),
               ("Medieval Knights", "Town"), ("Space Cruiser", "Creator"),
               ("Pirate Ship", "Creator"), ("Lighthouse Island", "Creator"),
               ("Steam Engine", "Creator"), ("Flower Bouquet", "Icons"),
               ("Dachshund Puppy", "Creator"), ("Robot Workshop", "City"),
               ("Wizard's Tower", "Harry Potter"), ("Off Road Command Center", "City"),
               ("Statue of Liberty", "Architecture"), ("Hook Loader", "Technic")]
    for name, theme in touched:
        said = realset.excluded(name, theme)
        assert said is not None and said.startswith("touched"), (name, said)


def test_a_theme_that_is_one_kind_is_left_out_whole():
    assert "train" in (realset.excluded("Emerald Night", "Train") or "")
    assert "spaceship" in (realset.excluded("Galaxy Explorer", "Space") or "")
    assert realset.excluded("Anything", "Castle > Lion Knights") is not None


def test_a_name_that_hides_its_kind_is_found_by_its_sub_models():
    # 5892 Sonic Boom is a jet; only its author's names for its parts say so.
    parts = ["Airplane", "Bottom section", "Nose gear", "Center support", "Switch arm",
             "Nose section", "Left wing", "Right wing", "Tail fin"]
    assert realset.excluded("Sonic Boom", "Creator", parts) is not None
    # One car among a vet clinic's rooms is not what the set is.
    clinic = ["Sophie", "Horse", "Puppy Cart", "Vet Clinic", "Signboard", "Fish Tank",
              "Examination Table", "Treatment Room", "Signboard Base"]
    assert realset.excluded("Heartlake Vet", "Friends", clinic) is None


def test_the_sets_rounds_showed_are_left_out_by_number_too():
    numbers = realset.looked_at()
    assert {"10242-1", "10194-1", "75895-1", "6286-1"} <= numbers
    assert realset.excluded("Emerald Night", "Creator > Creator Expert", (), "10194-1")


def test_untouched_subjects_stay_in():
    for name, theme in [("Lion", "Creator"), ("Telehandler", "Technic"),
                        ("Tokyo", "Architecture"), ("Robin", "Brickheadz"),
                        ("Cathedral", "Town"), ("Batman", "Brickheadz"),
                        ("Scatter Hall", "City")]:
        assert realset.excluded(name, theme) is None, name


def test_what_is_not_one_model_is_left_out():
    assert realset.excluded("Advent Calendar 2014", "Seasonal") is not None
    assert realset.excluded("World Map", "Creator") is not None
    assert realset.excluded("Marilyn Monroe", "LEGO Art") is not None


def test_sub_model_names_lose_figures_numbers_and_parts():
    text = "\n".join(["0 FILE 5892 - main.ldr", "1 16 0 0 0 1 0 0 0 1 0 0 0 1 5892 - Airplane.ldr",
                      "0 FILE 5892 - Airplane.ldr", "0 FILE 5892 - Minifig - Pilot.ldr",
                      "0 FILE 5892 - 12.ldr", "0 FILE 3626bp01.dat", "0 FILE 5892 - Left wing.ldr"])
    assert realset.submodels(text) == ["Airplane", "Left wing"]


# -- characters -----------------------------------------------------------------


def test_characters_are_what_the_name_is_of():
    assert realset.character("Lion", "Creator > Designer Sets") == "animal"
    assert realset.character("Year Of The Sheep", "Seasonal") == "animal"
    assert realset.character("Wolf Legend Beast", "Legends of Chima") == "creature"
    assert realset.character("Steve & Creeper", "Brickheadz") == "creature"
    assert realset.character("Robin", "Brickheadz") == "person"
    assert realset.character("Mickey Mouse", "Brickheadz") == "person"
    # A playset with a dinosaur in it is not a dinosaur.
    assert realset.character("Dino Explorer", "Adventurers") is None
    assert realset.character("Telehandler", "Technic") is None


# -- the halves -----------------------------------------------------------------


def _pool() -> list[realset.Candidate]:
    rng = random.Random(7)
    pool = []
    themes = ["Technic", "City", "Architecture", "Friends", "Creator", "Ideas"]
    for n in range(120):
        pool.append(realset.Candidate(f"{9000 + n}-1", f"{9000 + n}-1.mpd", f"Thing {n}",
                                      themes[n % len(themes)], 2010, rng.randint(80, 1500)))
    for n, (name, theme) in enumerate([("Lion", "Creator"), ("Tiger", "Creator"),
                                       ("Giraffe", "Creator"), ("Robin", "Brickheadz"),
                                       ("Batgirl", "Brickheadz"), ("Belle", "Brickheadz"),
                                       ("Thanos", "Brickheadz"), ("Beast", "Brickheadz"),
                                       ("Flain", "Mixels")]):
        pool.append(realset.Candidate(f"{8000 + n}-1", f"{8000 + n}-1.mpd", name, theme, 2015,
                                      100 + n))
    return pool


def test_halves_are_full_disjoint_and_hold_their_characters():
    halves = realset.choose(_pool())
    tune, proof = halves["tune"], halves["proof"]
    assert len(tune) == len(proof) == realset.PER_HALF
    assert not {c.number for c in tune} & {c.number for c in proof}
    for half in (tune, proof):
        kinds = [c.kind for c in half]
        for kind in realset.CHARACTERS:
            assert kind in kinds, (kind, kinds)
        sizes = {realset._size(c) for c in half if c.kind is None}
        assert sizes == set(range(len(realset.SIZES))), sizes


def test_halves_are_the_same_whatever_order_the_sets_come_in():
    pool = _pool()
    first = realset.choose(pool)
    shuffled = list(pool)
    random.Random(3).shuffle(shuffled)
    again = realset.choose(shuffled)
    for which in realset.HALVES:
        assert [c.number for c in first[which]] == [c.number for c in again[which]]


def test_a_half_spreads_over_themes():
    for half in realset.choose(_pool()).values():
        others = [realset.top_theme(c.theme) for c in half if c.kind is None]
        assert len(set(others)) >= min(len(others), 6) - 1, others


@functools.lru_cache(maxsize=None)
def _real() -> tuple[list, dict]:
    """The repository's eligible sets and their halves, read once a file: reading
    1,235 models took 9 s, and two tests read them (2026-11-07)."""
    pool = realset.eligible(realset.candidates())
    return pool, realset.choose(pool)


@needs_sets
def test_the_real_halves_are_fixed_eligible_and_apart():
    pool, halves = _real()
    assert len(pool) > 2 * realset.PER_HALF
    for which, half in halves.items():
        assert len(half) == realset.PER_HALF, which
        assert {c.kind for c in half} >= set(realset.CHARACTERS), which
        for c in half:
            assert realset.FEWEST <= c.parts <= realset.MOST and c.year >= realset.SINCE
            assert realset.excluded(c.name, c.theme, c.submodels, c.number) is None
    assert not {c.number for c in halves["tune"]} & {c.number for c in halves["proof"]}


# The halves every result before 2026-10-19 was run on, ten a half.
FIRST_TEN = {
    "tune": ["40148-1", "41587-1", "70127-1", "3932-1", "42061-1", "21051-1", "7327-1",
             "7410-1", "9470-1", "21107-1"],
    "proof": ["40270-1", "41630-1", "41612-1", "3936-1", "7992-1", "42062-1", "21017-1",
              "5934-1", "41072-1", "7326-1"],
}


def test_a_grown_half_starts_with_the_half_it_was():
    pool = _pool()
    small, grown = realset.choose(pool, realset.FIRST), realset.choose(pool)
    for which in realset.HALVES:
        assert len(grown[which]) > len(small[which]) == realset.FIRST
        assert [c.number for c in grown[which][:realset.FIRST]] == \
            [c.number for c in small[which]], which


@needs_sets
def test_the_real_halves_start_with_the_ten_old_results_were_run_on():
    pool, halves = _real()
    for which, numbers in FIRST_TEN.items():
        assert [c.number for c in halves[which][:realset.FIRST]] == numbers, which
    # Every set but the characters past one of each kind a half is in a half.
    taken = {c.number for half in halves.values() for c in half}
    assert {c.number for c in pool if c.kind is None} <= taken


# -- the brief ------------------------------------------------------------------


def test_the_brief_says_subject_style_and_scale_and_nothing_of_the_set():
    c = realset.Candidate("4903-1", "4903-1.mpd", "Lion (Polybag)", "Creator > Designer Sets",
                          2005, 200)
    text = realset.brief(c, (12, 20))
    assert text.startswith("Lion, in the style of LEGO® Creator sets")
    assert "12 x 20 studs" in text and "150 to 250 pieces" in text
    assert "4903" not in text and "Polybag" not in text and ".mpd" not in text


def test_names_are_cleaned_of_bags_and_promotions():
    assert realset.clean_name("Small Red Helicopter (Polybag)") == "Small Red Helicopter"
    assert realset.clean_name("Apple - Suntory Promotional") == "Apple"
    assert realset.clean_name("WALL•E [Original Version]") == "WALL•E"
    assert realset.theme_words("Brickheadz") == "BrickHeadz"


def test_the_band_is_a_quarter_either_side_to_tens():
    assert realset.band(200) == (150, 250)
    assert realset.band(99) == (70, 120)
    low, high = realset.band(1189)
    assert low < 1189 < high and low % 10 == 0 and high % 10 == 0


def test_the_footprint_is_read_from_the_parts_boxes():
    brick = PartInfo("Brick 2 x 4", "Brick", ((-40.0, -4.0, -20.0), (40.0, 24.0, 20.0)))
    head = PartInfo("Minifig Head", "Minifig", ((-10.0, -4.0, -10.0), (10.0, 20.0, 10.0)))
    parts = Parts.of({"3001": brick, "3626": head})
    text = "\n".join(["1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
                      "1 4 0 -24 60 1 0 0 0 1 0 0 0 1 3001.dat",
                      "1 14 300 0 0 1 0 0 0 1 0 0 0 1 3626.dat"])     # a figure far off
    assert realset.footprint(text, parts) == (4, 5)


def test_the_subject_holds_out_the_set_by_its_number_and_name():
    """--held-out= and --held-out-name= (src/dev/holdout_probe.gd): 21035-1's own name kept
    21004-1, the same museum, out of its session."""
    c = realset.Candidate("40148-1", "40148-1.mpd", "Year Of The Sheep (Polybag)", "Seasonal", 2015, 99)
    subject = realset.subject_of(c, (9, 13))
    assert subject.id == "40148-1"
    assert subject.title == "Year Of The Sheep"
    assert subject.brief == realset.brief(c, (9, 13))


# -- the judge and the reading --------------------------------------------------


def test_a_reply_is_read_for_every_visual_dimension_and_nothing_says_set():
    verdict = realset.parse(json.loads(CANNED.read_text()), "ours", "set")
    assert set(verdict.winners) == set(realset.DIMS)
    assert verdict.winners["likeness"] == "ours" and verdict.winners["surface"] == "set"
    try:
        realset.parse({"likeness": {"better": "C"}}, "ours", "set")
        refused = ""
    except ValueError as error:
        refused = str(error)
    assert "likeness" in refused
    text = realset.prompt("Lion, in the style of LEGO® Creator sets.", (), ())
    assert "real set" not in text.lower() and "set designer" in text


def test_shares_and_win_rate_count_a_subject_with_no_model_as_lost():
    won = {"first": "ours", "second": "set", "winners": {d: "ours" for d in realset.DIMS}}
    lost = {"first": "set", "second": "ours", "winners": {d: "set" for d in realset.DIMS}}
    records = [{"keys": {"ours": "ours"}, "verdicts": [won, lost]},
               {"keys": {"ours": "ours"}, "verdicts": [won, won]},
               {"verdicts": []}]
    assert realset.shares(records, "overall") == [0.5, 1.0, 0.0]
    rate, low, high = realset.win_rate([0.5, 1.0, 0.0])
    assert rate == pytest.approx(0.5) and 0.0 < low < 0.5 < high < 1.0


def test_a_paired_gap_has_its_interval_round_it():
    gap, low, high = realset.paired_gap([1.0, 0.5, 1.0, 0.5], [0.0, 0.5, 0.0, 0.0])
    assert gap == pytest.approx(0.625) and low <= gap <= high


# -- the judge: a fresh name and folder for every verdict (design34) -------------


def _views(where: Path, tag: str) -> list[Path]:
    where.mkdir(parents=True, exist_ok=True)
    out = []
    for view in realset.VIEWS:
        (where / f"views_{view}.png").write_bytes(f"{tag} {view}".encode())
        out.append(where / f"views_{view}.png")
    return out


def test_every_verdict_sees_fresh_names_in_a_fresh_folder_outside_any_checkout(tmp_path, monkeypatch):
    # photoreal16: a name kept for every verdict is a seed, and realset read each pair's
    # verdict back under its two fixed names, so asking again repeated one draw. Each verdict
    # must see the pictures under names and a folder no other verdict saw, outside the
    # checkout (whose branch and commits Claude Code puts in the judge's context), gone after.
    ours = ("ours", realset.shown("ours", _views(tmp_path / "ours", "ours")))
    real = ("set:1-1", realset.shown("set:1-1", _views(tmp_path / "set", "set")))
    assert all(p.path.parent == tmp_path / "ours" for p in ours[1])     # shown copies nothing
    seen = []

    def fake_call(text, cwd, readable, model="opus", timeout=900, schema=None):
        assert readable == [cwd] and not any((p / ".git").exists() for p in (cwd, *cwd.parents))
        files = sorted(cwd.iterdir())
        assert len(files) == 2 * len(realset.VIEWS)
        for path in files:
            assert path.name in text and "ours" not in path.name and "set" not in path.name
        seen.append((cwd, {p.name for p in files}, {p.read_bytes() for p in files}))
        return json.loads(CANNED.read_text()), 1.0

    monkeypatch.setattr(realset.judge, "call", fake_call)
    into = tmp_path / "judged"
    # a verdict kept the old way, under the two fixed names: never read back or counted
    (into).mkdir()
    (into / "aaaaaa-bbbbbb.json").write_text(json.dumps(
        {"first": "ours", "second": "set:1-1", "winners": {d: "ours" for d in realset.DIMS}}))
    found = realset.both_orders("a lion", "1-1", ours, real, into, "opus", per_order=3)
    assert len(found) == 6 and len(seen) == 6
    assert len({cwd for cwd, _, _ in seen}) == 6                      # a folder a verdict
    assert len(set().union(*(names for _, names, _ in seen))) == 6 * 2 * len(realset.VIEWS)
    assert all(not cwd.exists() for cwd, _, _ in seen)               # taken away after
    assert all(contents == seen[0][2] for _, _, contents in seen)    # the same pictures each time
    files = [json.loads(p.read_text()) for p in into.glob("fresh-*.json")]
    assert len(files) == 6 and all(f["blind"] == realset.FRESH for f in files)
    assert {tuple(sorted(f["shown_as"])) for f in files} == {("ours", "set:1-1")}
    # asked again for 3 a way round: nothing new asked; for 4, one more each way, never a reread
    assert len(realset.both_orders("a lion", "1-1", ours, real, into, "opus", per_order=3)) == 6
    assert len(seen) == 6
    assert len(realset.both_orders("a lion", "1-1", ours, real, into, "opus", per_order=4)) == 8
    assert len(seen) == 8
    assert len(realset.kept(into, "ours", "set:1-1")) == 4


def test_the_judges_folders_are_refused_inside_a_checkout(tmp_path, monkeypatch):
    (tmp_path / ".git").mkdir()
    monkeypatch.setattr(realset.tempfile, "gettempdir", lambda: str(tmp_path / "tmp"))
    try:
        realset._judge_root()
        refused = False
    except SystemExit:
        refused = True
    assert refused


def _record(folder: Path, number: str, made: bool, won: list[bool], into: str = "judged") -> None:
    folder.mkdir(parents=True, exist_ok=True)
    record = {"number": number, "arm": folder.parent.name, "date": "D", "brief": "b",
              "design": {"model": "design.ldr"} if made else {}}
    (folder / "record.json").write_text(json.dumps(record))
    ours = f"{folder.parent.name}:D:{number}"
    for i, w in enumerate(won):
        first, second = (ours, f"set:{number}") if i % 2 == 0 else (f"set:{number}", ours)
        (folder / into).mkdir(exist_ok=True)
        (folder / into / f"fresh-{into}{i}.json").write_text(json.dumps(
            {"first": first, "second": second, "blind": realset.FRESH,
             "winners": {d: ours if w else f"set:{number}" for d in realset.DIMS}}))


def test_a_screen_scores_over_subjects_counts_no_model_as_lost_and_reads_only_fresh(tmp_path):
    arm = tmp_path / "armx"
    _record(arm / "1-1", "1-1", True, [True, True, False, False])     # 0.5
    _record(arm / "2-1", "2-1", True, [True, True, True, True])       # 1.0
    _record(arm / "3-1", "3-1", False, [])                             # no model: 0
    (arm / "4-1").mkdir()                                              # nothing recorded: left out
    (arm / "2-1" / "judged" / "aaaaaa-bbbbbb.json").write_text(json.dumps(
        {"first": "set:2-1", "second": "armx:D:2-1", "winners": {d: "set:2-1" for d in realset.DIMS}}))
    groups = realset.screen_groups([(arm, "judged")], ["1-1", "2-1", "3-1", "4-1"], "overall")
    assert set(groups) == {"1-1", "2-1", "3-1"}
    assert sorted(groups["1-1"]["armx"]) == [0.0, 0.0, 1.0, 1.0]
    assert groups["2-1"]["armx"] == [1.0] * 4 and groups["3-1"]["armx"] == [0.0]
    found = realset.interval(groups)
    assert found["mean"] == pytest.approx(0.5) and found["low"] < 0.5 < found["high"]
    assert found["subjects"] == 3


def test_a_paired_lift_is_found_and_twins_hold_nothing_between_them():
    rng = random.Random(5)
    subjects = [f"{k}-1" for k in range(16)]
    base = {s: {"b": [float(rng.random() < 0.2 + 0.03 * k) for _ in range(8)]}
            for k, s in enumerate(subjects)}
    lifted = {s: {"l": [float(rng.random() < 0.6 + 0.02 * k) for _ in range(8)]}
              for k, s in enumerate(subjects)}
    gain = realset.interval(lifted, base)
    assert gain["mean"] > 0.2 and gain["low"] > 0.05 and gain["subjects"] == 16
    # the same designs judged twice by the same judge: their difference's interval holds 0
    twin = {s: {"b": [float(rng.random() < 0.2 + 0.03 * k) for _ in range(8)]}
            for k, s in enumerate(subjects)}
    found = realset.interval(base, twin)
    assert found["low"] < 0 < found["high"] and 0.03 < found["half_width"] < 0.2
    # drawn as 64 subjects like these, the interval narrows by about half
    wide = realset.interval(base, twin, draw=64)
    assert wide["half_width"] < 0.7 * found["half_width"]


# -- what the sessions reached --------------------------------------------------


def test_measures_count_the_parts_turned_off_the_grid():
    brick = PartInfo("Brick 2 x 4", "Brick", ((-40.0, -4.0, -20.0), (40.0, 24.0, 20.0)))
    parts = Parts.of({"3001": brick})
    square = ["1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
              "1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat",
              "1 4 100 0 0 1 0 0 0 1 0 0 0 1 3001.dat"]
    # A third brick turned 30 degrees about the vertical, as a facade turned to a wedge.
    turned = square[:2] + ["1 4 100 0 0 0.866 0 0.5 0 1 0 -0.5 0 0.866 3001.dat"]
    assert realset.measures("\n".join(square), parts)["angled"] == 0
    assert realset.measures("\n".join(turned), parts)["angled"] == pytest.approx(1 / 3, abs=0.01)
    assert realset.turned_share("\n".join(turned), parts) == pytest.approx(1 / 3, abs=0.01)
    assert "angled" in realset.MEASURES and "angled" in realset.SHARE_MEASURES


def _turn(role: str, blocks: list[dict]) -> str:
    return json.dumps({"type": role, "message": {"role": role, "content": blocks}})


def test_a_session_is_read_for_what_it_reached_each_call_once():
    use = lambda i, name, given: {"type": "tool_use", "id": i,  # noqa: E731
                                  "name": f"mcp__brickworks__{name}", "input": given}
    answer = lambda i, text: {"type": "tool_result", "tool_use_id": i,  # noqa: E731
                              "content": [{"type": "text", "text": text}]}
    facade = {"sections": [{"name": "facade", "x": 5, "y": 1, "z": 0, "yaw": 18.4}],
              "floor": "none", "features": ["eyes", "beak", "wings"]}
    square = {"sections": [{"name": "ramp", "x": 5, "y": 1, "z": 0, "pitch": 90}]}
    lines = [json.dumps({"type": "user", "message": {"role": "user", "content": "A tower."}}),
             _turn("assistant", [use("a", "read_guide", {"section": "angle"})]),
             _turn("assistant", [use("a", "read_guide", {"section": "angle"})]),   # written twice
             _turn("assistant", [use("b", "submit_design", facade)]),
             _turn("user", [answer("b", "Not applied — it does not hold together yet.")]),
             _turn("assistant", [use("c", "submit_design", facade)]),
             _turn("user", [answer("c", "Built. 300 bricks on the baseplate.")]),
             _turn("assistant", [use("d", "edit_model", square)]),
             _turn("assistant", [use("e", "settle_feature", {"feature": "eyes",
                                                             "verdict": "accept"}),
                                 use("e2", "settle_feature", {"feature": "eyes",
                                                              "verdict": "accept"}),
                                 use("f", "settle_feature", {"feature": "beak, wings",
                                                             "verdict": "reject"}),
                                 use("g", "place_technique", {"id": "21004-1/cluster-1"}),
                                 use("h", "place_technique", {"id": "21012-1/cluster-1"})]),
             _turn("user", [answer("g", "21004-1/cluster-1: 12 parts, laid whole at x=1. As "
                                        "laid:\n{}"),
                            answer("h", "Not applied: nothing holds 21012-1/cluster-1 within 4 "
                                        "studs")])]
    reach = realset.session_reach(lines)
    assert reach["guide"] == ["angle"]
    assert reach["turned_builds"] == 2 and reach["turned_refused"] == 1   # pitch 90 is square
    assert reach["techniques"] == {"find_techniques": 0, "show_technique": 0,
                                   "place_technique": 2}
    assert reach["placed"] == 1                         # the one refused laid nothing
    assert reach["features"] == {"accept": 2, "reject": 1}
    assert reach["features_listed"] == 3 and reach["features_accepted"] == 1   # eyes, once
    assert reach["floor"] == "none" and reach["calls"] == 9


def test_a_session_is_read_for_whether_it_worked_by_the_method():
    use = lambda i, name, given: {"type": "tool_use", "id": i,  # noqa: E731
                                  "name": f"mcp__brickworks__{name}", "input": given}
    answer = lambda i, text: {"type": "tool_result", "tool_use_id": i,  # noqa: E731
                              "content": [{"type": "text", "text": text}]}
    built_first = [_turn("assistant", [use("a", "submit_design", {"name": "tower"})]),
                   _turn("assistant", [use("b", "how_real_sets_build_this", {"subject": "tower"})])]
    method = realset.session_reach(built_first)["method"]
    assert not method["real_first"] and not method["told"] and not method["parts"]
    by_the_method = [
        _turn("assistant", [use("a", "plan_scale", {"longest_metres": 30})]),
        _turn("user", [answer("a", "Tab k7qd, “Car”."),
                       answer("a", realset.METHOD_SAID + " as this chat begins")]),
        _turn("assistant", [use("b", "how_real_sets_build_this", {"subject": "tower"})]),
        _turn("assistant", [use("c", "submit_design", {"name": "tower", "parts": 300})]),
        _turn("assistant", [use("d", "review_model", {}), use("e", "settle_feature", {"verdict": "accept"}),
                            use("f", "review_model", {"surface": True})])]
    method = realset.session_reach(by_the_method)["method"]
    assert method == {"real_first": True, "reviews": 2, "settled": 1, "passes": ["surface"],
                      "parts": True, "told": True}


# -- a session the relay dropped ---------------------------------------------------


def test_a_session_that_ended_on_the_relays_lost_connection_is_no_design(tmp_path):
    def answer(text: str) -> str:
        return _turn("user", [{"type": "tool_result", "tool_use_id": "t", "is_error": True,
                               "content": [{"type": "text", "text": text}]}])
    lost = 'Error POSTing to endpoint: {"error":"fetch failed"}'
    ended_on_it, came_back = tmp_path / "ended.jsonl", tmp_path / "back.jsonl"
    ended_on_it.write_text("\n".join([answer("Built."), answer(lost), answer(lost)]) + "\n")
    came_back.write_text("\n".join([answer(lost), answer("Written to x.ldr.")]) + "\n")
    assert realset.relay_lost(ended_on_it)
    assert not realset.relay_lost(came_back)
    # The real stream of critic315's excavator, 2026-10-28, ended so.
    assert lost.endswith(realset.RELAY_LOST)


def test_a_session_that_reached_none_of_the_apps_tools_is_designed_again_once(tmp_path, monkeypatch):
    def answer(text: str) -> str:
        return _turn("user", [{"type": "tool_result", "tool_use_id": "t", "is_error": True,
                               "content": f"<tool_use_error>Error: {text}</tool_use_error>"}])
    missed = "No such tool available: how_real_sets_build_this"
    none, recovered = tmp_path / "none.jsonl", tmp_path / "recovered.jsonl"
    none.write_text("\n".join([answer(missed), answer(missed)]) + "\n")
    recovered.write_text("\n".join([answer(missed), _turn("user", [
        {"type": "tool_result", "tool_use_id": "u", "content": [{"type": "text",
                                                                 "text": "Tab k7qd."}]}])]) + "\n")
    assert realset.no_tool_reached(none)
    assert not realset.no_tool_reached(recovered)
    assert not realset.no_tool_reached(tmp_path / "never-written.jsonl")

    c = realset.Candidate("21023-1", "21023-1.mpd", "Flatiron Building", "Architecture", 2015, 471)
    monkeypatch.setattr(realset, "arm_dir", lambda date, arm: tmp_path / arm)
    monkeypatch.setattr(realset, "set_side", lambda *a, **k: {"plan": [10, 20], "views": []})
    monkeypatch.setattr(realset, "subject_of", lambda c, plan: suite.Subject(
        id=c.number, title=c.name, brief="Build the Flatiron Building.", scale="minifig",
        against="buildings"))
    args = SimpleNamespace(date="2026-11-02", arm="again", rejudge=False, software=False,
                           audit_later=True, dry_run=False, via="relay", timeout=60,
                           checkout=ROOT, instructions="all", no_claude_code=True)
    sessions: list[str] = []

    def design(subject, *rest):
        sessions.append(subject.id)
        if len(sessions) < answers_after:
            raise realset.NoToolReached(f"design {subject.id}: no tools")
        return {"model": False}

    answers_after = 2
    monkeypatch.setattr(realset, "design_via_relay", design)
    record = realset.one(c, args, None)
    assert sessions == ["21023-1", "21023-1"]
    assert record["note"].startswith("no model")      # the second session's, recorded

    sessions.clear()
    answers_after = 3
    args.arm = "twice"
    assert realset.one(c, args, None) == {}
    assert sessions == ["21023-1", "21023-1"]         # once more, not on and on
    assert not (tmp_path / "twice" / "21023-1" / "record.json").exists()


# -- the tab's tools ------------------------------------------------------------

TAB_TOOLS = ("claude", "xvfb-run", "godot", "gpu")


def _found(env: dict[str, str]) -> dict[str, bool]:
    return {name: shutil.which(name, path=env["PATH"]) is not None for name in TAB_TOOLS}


def _tab_finds_its_tools_for_as_long_as_it_runs(env: dict[str, str], data: Path) -> None:
    home = data / "relay-7732-1-9871"
    (home / "godot" / "app_userdata" / "Brickworks").mkdir(parents=True)  # as design_via_relay
    tab = realset._tab_env(env, home, claude_code=False)
    every = {"claude": False, "xvfb-run": True, "godot": True, "gpu": True}
    assert tab["HOME"] == str(home)
    assert _found(tab) == every, "while the tab runs"
    # As design_via_relay ends a design. Its drawers (`gpu --brief xvfb-run ... godot`)
    # are found on this PATH when the lease's queue lets them start, and one still
    # queued when the tab ended failed on 'xvfb-run' (d19base 7732-1, d19lev 21031-1
    # and 42111-1, 2026-11-05, and 41 relay designs before them).
    shutil.rmtree(home)
    assert _found(tab) == every, "after the tab's home is removed"
    # The next tab of the run finds the same, and its stand-ins are the first's.
    second = realset._tab_env(env, data / "relay-21031-1-9873", claude_code=False)
    assert _found(second) == every and second["PATH"] == tab["PATH"]
    assert realset._tab_env(env, home, claude_code=True) is env


def test_a_tab_without_claude_code_finds_every_other_tool_for_as_long_as_it_runs(tmp_path):
    # Laid out as the box has them: claude beside xvfb-run and godot, gpu in a folder
    # of its own.
    local, core = tmp_path / "local-bin", tmp_path / "core-bin"
    for folder, names in ((local, ("claude", "xvfb-run", "Xvfb", "godot")), (core, ("gpu",))):
        folder.mkdir()
        for name in names:
            (folder / name).write_text("#!/bin/sh\n")
            (folder / name).chmod(0o755)
    env = {"PATH": os.pathsep.join([str(local), str(core), "/usr/bin", "/bin"]),
           "HOME": str(tmp_path / "person")}
    _tab_finds_its_tools_for_as_long_as_it_runs(env, tmp_path / "data")


@pytest.mark.skipif(not all(shutil.which(name) for name in TAB_TOOLS),
                    reason="this machine has not claude, xvfb-run, godot and gpu on its PATH")
def test_a_tab_without_claude_code_on_this_box_finds_every_other_tool(tmp_path):
    _tab_finds_its_tools_for_as_long_as_it_runs(
        {"PATH": os.environ["PATH"], "HOME": str(Path.home())}, tmp_path / "data")


def test_a_dry_run_designs_into_a_folder_of_its_own_never_the_real_arms(monkeypatch):
    # design34: a dry run of d34lev, stopped by a timeout, left a canned 60-part design in
    # realset-2026-11-24-d34lev/42006-1; the real run after it found design.json there, took
    # it as made, and the judge was asked about the fixture eight times.
    ran: list[str] = []
    monkeypatch.setattr(realset.bench, "classes_current", lambda *a: None)
    monkeypatch.setattr(realset, "_imported", lambda *a: None)
    monkeypatch.setattr(realset, "run", lambda args: ran.append(args.arm) or 0)
    common = ["--which", "tune", "--date", "2026-11-24", "--subjects", "42006-1",
              "--via", "relay", "--instructions", "none", "--no-claude-code"]
    realset.main(["run", "--arm", "d34lev", "--dry-run", *common])
    realset.main(["one", "--arm", "d34lev-dry", "--dry-run", *common])  # as run starts each
    realset.main(["run", "--arm", "d34lev", *common])
    assert ran == ["d34lev-dry", "d34lev-dry", "d34lev"]
    assert realset.arm_dir("2026-11-24", ran[0]) != realset.arm_dir("2026-11-24", ran[2])


class _GatedTab:
    """An app on a bench run as its save gates answer: features not settled until skipped,
    then the pieces gate twice, then written."""

    def __init__(self, features: bool, pieces: int):
        self.features, self.pieces, self.calls = features, pieces, []

    def __call__(self, port: int, tool: str, arguments: dict, wait: float = 180) -> dict:
        self.calls.append((tool, dict(arguments)))
        if tool == "settle_feature":
            self.features = False
            return {"content": "Skipped 3 features."}
        if self.features:
            return {"content": [{"type": "text", "text": "Not saved yet: 3 of its 3 features are "
                                 "not settled (bucket, cab, exhaust). For each, ..."}]}
        if self.pieces > 0:
            self.pieces -= 1
            return {"content": "Not saved yet: BrickBench counts it as 2 pieces, ..."}
        return {"content": f"Written to {arguments['name']}, with the app's models (/x)."}


def test_the_benchs_own_save_is_never_lost_to_a_gate(monkeypatch):
    # 8 sessions of design32-35 left no model: the harness's one save after the session met
    # "features not settled" and nothing was kept. The features are skipped, the pieces gate
    # asked until it saves (its third time), and a save that passes is asked once.
    for features, pieces, saves in ((True, 0, 2), (True, 2, 4), (False, 2, 3), (False, 0, 1)):
        tab = _GatedTab(features, pieces)
        monkeypatch.setattr(realset, "_ask_app", tab)
        saved = realset._save_end(12750, "realset-x.ldr")
        assert "Written to realset-x.ldr" in json.dumps(saved["content"])
        assert [t for t, _ in tab.calls].count("save_model") == saves
        skips = [a for t, a in tab.calls if t == "settle_feature"]
        assert skips == ([{"feature": "all", "verdict": "skip",
                           "reason": "the bench saves the model the session left"}] if features else [])
