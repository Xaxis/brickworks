"""The nightly reaches every probe within two nights, and its reds are seen.

Four nights to 12-26 ran the first 6 to 92 of headless.txt's 502 probes and never the rest:
the order was oldest-first alone (lean.py oldest), which with hundreds unproven fell back to
the list's own, and the summary listed every probe the time left out (exit 125) under
"failed:", so 12-23's 10 real reds sat among 423 never begun (livereds, 2026-12-26).

Now an odd night begins headless.txt's first half first and an even night its second
(lean.py night_order), after whatever failed when it last ran (last_reds); the probes run on
past the browsers, more at once (nightly.sh's tail); and the summary says "failed:" and
"not run:" apart. These run lean.py's rules on lists, and nightly.sh's summary, order and
dry scheduling on a copy of its scripts in a folder of their own: no slot, no browser.
"""

from __future__ import annotations

import importlib.util
import os
import re
import subprocess
import time
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
LEAN = ROOT / "tools" / "release" / "lean.py"
SCRIPTS = ("nightly.sh", "lean.py", "preview_lib.sh", "deploy_reads.sh", "preview_checks.sh", "live_db_lib.sh")


@pytest.fixture()
def lean(tmp_path, monkeypatch):
    spec = importlib.util.spec_from_file_location("lean", LEAN)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    monkeypatch.setattr(module, "out_dir", lambda: tmp_path)
    return module


def names(n: int) -> list[str]:
    return [f"p{i:03d}" for i in range(n)]


def answer(folder: Path, day: str, name: str, said: str) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"nightly-{day}_probe_{name}.exit").write_text(said + "\n")


def test_an_odd_and_an_even_night_begin_every_probe_between_them(lean):
    listed = names(503)
    odd = lean.night_order(listed, [], 1, [])
    even = lean.night_order(listed, [], 0, [])
    for order in (odd, even):
        assert sorted(n for n, _ in order) == sorted(listed), "each night holds every probe once"
    own_odd = [n for n, why in odd if why == "own"]
    own_even = [n for n, why in even if why == "own"]
    assert own_odd == listed[:252] and own_even == listed[252:], "an odd night's own half is the list's first"
    assert not set(own_odd) & set(own_even)
    assert set(own_odd) | set(own_even) == set(listed)
    # Its own half first: no "other" before the last "own".
    for order in (odd, even):
        whys = [why for _, why in order]
        assert whys == sorted(whys, key=["red", "own", "other"].index)


def test_what_failed_when_it_last_ran_goes_first_and_leaves_its_half(lean):
    listed = names(10)
    order = lean.night_order(listed, [], 1, ["p007", "p002"])
    assert order[:2] == [("p002", "red"), ("p007", "red")], "the reds first, in the list's order"
    assert [n for n, why in order if why == "own"] == ["p000", "p001", "p003", "p004"]
    assert len(order) == 10


def test_inside_a_half_those_proven_longest_ago_go_first(lean):
    now = time.time()
    proofs = [{"passed": ["p000"], "time": now - 3600}, {"passed": ["p001"], "time": now - 20 * 3600}]
    order = lean.night_order(names(6), proofs, 1, [])
    # p002 never proven, then p001 (20 h ago), then p000 (an hour ago): oldest's lots.
    assert [n for n, why in order if why == "own"][0] == "p002"
    assert [n for n, why in order if why == "own"][-1] == "p000"


def test_night_numbers_alternate_across_the_new_year(lean):
    days = ["20261230", "20261231", "20270101", "20270102"]
    parities = [lean.night_number(d) % 2 for d in days]
    assert parities in ([0, 1, 0, 1], [1, 0, 1, 0]), parities


def test_a_red_is_the_last_answer_that_ran_not_one_the_time_left_out(tmp_path, lean):
    out = tmp_path
    answer(out, "20261223", "flaky", "1 2")
    answer(out, "20261224", "flaky", "0 0")      # it passed since: cleared
    answer(out, "20261223", "still", "1 3")
    answer(out, "20261225", "still", "125 1")    # never begun since: still red
    answer(out, "20261224", "hung", "124 0")     # stopped by its bound: a red
    answer(out, "20261225", "printed", "0 2")    # exited 0 with FAIL lines: a red
    answer(out / "archive", "20261221", "old", "1 1")   # archived nights count
    answer(out, "20261210", "stale", "1 1")      # past the 7 nights before
    answer(out, "20261226", "tonight", "1 1")    # the night itself is not before it
    answer(out, "20261225", "green", "0 0")
    (out / "nightly-dry-20261225_probe_dry.exit").write_text("1 1\n")
    assert lean.last_reds(out, "20261226") == ["hung", "old", "printed", "still"]


def test_the_night_command_prints_every_probe_with_why(tmp_path):
    answer(tmp_path, "20261225", "p004", "1 1")
    run = subprocess.run(["python3", str(LEAN), "night", "--day", "20261226", "--parity", "even", *names(6)],
                         capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL,
                         env={**os.environ, "RELEASE_OUT": str(tmp_path)})
    assert run.returncode == 0, run.stderr
    assert run.stdout.split("\n")[:5] == ["p004 red", "p003 own", "p005 own", "p000 other", "p001 other"]


def tree(tmp_path: Path) -> tuple[Path, Path]:
    """A repo holding nightly.sh and what it sources, a headless.txt of 9 probes, and its output folder."""
    repo = tmp_path / "repo"
    for f in SCRIPTS:
        (repo / "tools/release" / f).parent.mkdir(parents=True, exist_ok=True)
        (repo / "tools/release" / f).write_text((ROOT / "tools/release" / f).read_text())
        (repo / "tools/release" / f).chmod(0o755)
    (repo / "tools/suite").mkdir(parents=True)
    (repo / "tools/suite/headless.txt").write_text(
        "# the list\n" + "".join(f"{n}   # probe {n}\n" for n in names(8)) + "p008:--phone   # with args\n")
    (repo / ".env").write_text("VERCEL_BYPASS=stand-in\n")
    git = lambda *a: subprocess.run(["git", "-C", str(repo), *a], check=True, capture_output=True)  # noqa: E731
    git("init", "-q", "-b", "main")
    git("add", "-A")
    git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "t")
    out = tmp_path / "out"
    out.mkdir()
    return repo, out


def nightly(repo: Path, out: Path, *args: str, timeout: int = 120, **env: str) -> subprocess.CompletedProcess:
    """nightly.sh ARGS, its words through a file: a dry run's recorder leaves a sleep holding a pipe."""
    said = out.parent / "said.txt"
    with said.open("w") as f:
        run = subprocess.run(["bash", str(repo / "tools/release/nightly.sh"), *args], stdout=f, stderr=subprocess.STDOUT,
                             text=True, timeout=timeout, stdin=subprocess.DEVNULL,
                             env={**os.environ, "RELEASE_OUT": str(out), "TMPDIR": str(out), **env})
    run.stdout, run.stderr = said.read_text(), ""
    return run


def test_the_order_command_shows_both_halves_and_the_reds_first(tmp_path):
    repo, out = tree(tmp_path)
    # The order command's night is today's (UTC): its red failed the night before.
    answer(out, time.strftime("%Y%m%d", time.gmtime(time.time() - 86400)), "p006", "1 4")
    seen = {}
    for parity in ("odd", "even"):
        run = nightly(repo, out, "order", parity, "main")
        assert run.returncode == 0, run.stdout + run.stderr
        rows = [line.split() for line in run.stdout.splitlines() if re.match(r"^\s+\d+ ", line)]
        assert [r[2] for r in rows][0] == "p006" and rows[0][1] == "red", run.stdout
        assert sorted(r[2] for r in rows) == names(9)
        seen[parity] = {r[2] for r in rows if r[1] in ("red", "own")}
        assert f"run as an {parity} night" in run.stdout
    assert seen["odd"] | seen["even"] == set(names(9)), "every probe begins in one of the two nights"
    assert seen["odd"] & seen["even"] == {"p006"}, "the halves meet only in the red"


def test_the_summary_says_failed_apart_from_not_run(tmp_path):
    repo, out = tree(tmp_path)
    tag = "nightly-20261223"
    (out / f"{tag}_pv.out").write_text(
        "site exit=0 fails=0 120s said=40 :: ok\n"
        "bin exit=1 fails=2 300s said=30 :: FAIL\n"
        "art exit=125 fails=0 0s said=0 :: not run: the run's time\n"
        "digest exit=1 fails=1 300s said=10 :: FAIL\n")
    (out / f"{tag}_alone_bin.out").write_text("bin exit=1 fails=1 200s said=30 :: FAIL\n")
    # Its rerun alone never got a slot: it never began, so it is not run, not a red.
    (out / f"{tag}_alone_digest.out").write_text("digest exit=2 fails=1 104s said=0 :: heavy: no slot within 103 s (brickworks)\n")
    for name, said in (("p000", "0 0"), ("p001", "1 3"), ("p002", "125 1"), ("p003", "250 0"), ("p004", "125 1")):
        answer(out, "20261223", name, said)
    (out / f"{tag}.summary").write_text(f"nightly {tag}: origin/pre261 at abc, 239 minutes, ended, preview https://x\nold lines\n")
    run = nightly(repo, out, "summary", tag)
    assert run.returncode == 0, run.stdout + run.stderr
    lines = run.stdout.splitlines()
    assert lines == [
        f"nightly {tag}: origin/pre261 at abc, 239 minutes, ended, preview https://x",
        "checks: 1 of 4 passed, 1 failed, 2 not run",
        "probes: 1 of 5 passed, 2 failed, 2 not run",
        "failed: 1 checks, beside others and alone: bin; 2 probes: p001 p003",
        "not run: 2 checks: art digest; 2 probes: p002 p004",
    ], run.stdout
    # An archived night is found the same, and one with nothing failed says so.
    archived = out / "archive"
    answer(archived, "20261220", "p000", "0 0")
    answer(archived, "20261220", "p001", "125 1")
    run = nightly(repo, out, "summary", "nightly-20261220")
    assert run.returncode == 0, run.stdout + run.stderr
    assert "failed: none" in run.stdout.splitlines() and "not run: 1 probes: p001" in run.stdout.splitlines()


def test_the_probes_run_on_past_the_browsers_more_at_once(tmp_path):
    """A dry run, its scale 600: the checks' 6 s (an hour), then 12 s (two) of probes
    alone. Each probe sleeps 2 s; one at a time beside the checks, four in the tail."""
    repo, out = tree(tmp_path)
    probes = names(30)
    run = nightly(repo, out, "dry", "age", "builds", timeout=180, NIGHTLY_DRY_SCALE="600", NIGHTLY_HOURS="1",
                  NIGHTLY_PROBE_HOURS="2", NIGHTLY_PROBES_AT_ONCE="1", NIGHTLY_TAIL_AT_ONCE="4",
                  NIGHTLY_DRY_FAIL="none", NIGHTLY_DRY_PROBES=" ".join(probes), NIGHTLY_DRY_PROBE="1200",
                  NIGHTLY_DRY_PROBE_FAIL="p003", NIGHTLY_UNTIL="23:59")
    assert run.returncode == 0, run.stdout + run.stderr
    assert "the probes alone now, 4 at a time" in run.stdout, run.stdout
    dry = out / "dry"
    spans, tail, unrun = {}, set(), []
    for p in probes:
        log = next(dry.glob(f"nightly-dry-*_probe_{p}.log")).read_text()
        code = next(dry.glob(f"nightly-dry-*_probe_{p}.exit")).read_text().split()[0]
        if code == "125":
            unrun.append(p)
            continue
        began = re.search(r"^began (\S+)( in the tail)?$", log, re.M)
        spans[p] = (float(began.group(1)), float(re.search(r"^ended (\S+)$", log, re.M).group(1)))
        if began.group(2):
            tail.add(p)
        assert code == ("1" if p == "p003" else "0"), (p, code, log)

    def running(at: float) -> int:
        return sum(1 for b, e in spans.values() if b <= at < e)
    beside = [p for p in spans if p not in tail]
    assert beside and tail, (beside, tail)
    assert all(running(spans[p][0]) <= 1 for p in beside), "one at a time beside the checks"
    assert all(running(spans[p][0]) <= 4 for p in tail)
    assert max(running(spans[p][0]) for p in tail) >= 2, "more at once in the tail"
    summary = (dry / next(dry.glob("nightly-dry-*.summary")).name).read_text().splitlines()
    assert "p003" in next(line for line in summary if line.startswith("failed:"))
    not_run = next(line for line in summary if line.startswith("not run:"))
    assert all(p in not_run.split() for p in unrun) and "p003" not in not_run.split()
