"""tools/release/landing_times.py: the hours from a unit's queue line to brickworks.diy, from what the box keeps.

A repository of its own with an origin: units merged into pre261 and pushed at set times (the reflog of
origin/pre261 keeps when), releases' specs in a release-out whose files carry set times, main pushed at a set
time, a queue line's mtime, and a session transcript that wrote another queue line. What they prove: each gap is
the difference of the right two moments; a unit merged after its release was staged counts as staged when it
merged; a unit first staged in a release that stopped keeps that staging and train start when the next release
ships it; a queue line lost with /tmp is found in the transcript that wrote it; and the week's medians count only
units of releases live in that week, never a mainback merge.
"""

from __future__ import annotations

import json
import os
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOL = ROOT / "tools" / "release" / "landing_times.py"
T0 = 1797760800  # 2026-12-20T10:00:00Z
H = 3600


def _env(t: int | None = None) -> dict:
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    env.update(GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_NOSYSTEM="1",
               GIT_AUTHOR_NAME="Xaxis", GIT_AUTHOR_EMAIL="xaxis@example.invalid",
               GIT_COMMITTER_NAME="Xaxis", GIT_COMMITTER_EMAIL="xaxis@example.invalid")
    if t is not None:
        env["GIT_COMMITTER_DATE"] = env["GIT_AUTHOR_DATE"] = "@%d +0000" % t
    return env


def git(where: Path, *args: str, t: int | None = None) -> str:
    return subprocess.run(["git", "-C", str(where), *args], env=_env(t), check=True,
                          capture_output=True, text=True).stdout.strip()


def put(path: Path, text: str, t: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    os.utime(path, (t, t))


class Box:
    def __init__(self, where: Path) -> None:
        self.r = where / "repo"
        self.ro = self.r / "bench/results/release-out"
        self.q = where / "q"
        self.q.mkdir()
        git(where, "init", "-q", "--bare", "--initial-branch=main", str(where / "origin.git"))
        git(where, "init", "-q", "--initial-branch=main", str(self.r))
        git(self.r, "commit", "-q", "--allow-empty", "-m", "the start", t=T0 - 10 * H)
        git(self.r, "remote", "add", "origin", str(where / "origin.git"))
        git(self.r, "push", "-q", "origin", "main", t=T0 - 10 * H)
        git(self.r, "push", "-q", "origin", "main:pre261", t=T0 - 10 * H)
        git(self.r, "fetch", "-q", "origin", t=T0 - 10 * H)
        git(self.r, "branch", "-q", "pre261", "origin/pre261")

    def unit(self, name: str, done: int) -> str:
        git(self.r, "branch", "-q", name, "pre261")
        git(self.r, "checkout", "-q", name)
        (self.r / (name + ".txt")).write_text(name + "\n")
        git(self.r, "add", name + ".txt")
        git(self.r, "commit", "-q", "-m", name + "'s work", t=done)
        git(self.r, "checkout", "-q", "main")
        return git(self.r, "rev-parse", name)

    def merge(self, name: str, title: str, pushed: int) -> str:
        git(self.r, "checkout", "-q", "pre261")
        git(self.r, "merge", "-q", "--no-ff", "-m", title, name, t=pushed - 60)
        git(self.r, "push", "-q", "origin", "pre261", t=pushed)
        git(self.r, "checkout", "-q", "main")
        return git(self.r, "rev-parse", "pre261")

    def release(self, tag: str, tip: str, staged: int, start: int | None, live: int | None,
                result: str, main_at: int | None = None) -> None:
        spec = self.ro / (tag + ".train")
        put(spec / "branch", tag + "src\n", staged)
        put(spec / "title", tag + "'s title\n", staged)
        put(spec / "lane", "full: an app file changed\n", staged)
        if start is not None:
            put(spec / "tip", tip + "\n", start)
        put(spec / "result", result + "\n", live or start or staged)
        if main_at is not None:
            git(self.r, "merge", "-q", "--no-ff", "-m", "Merge: " + tag, tip, t=main_at - 60)
            git(self.r, "push", "-q", "origin", "main", t=main_at)
        if live is not None:
            put(self.ro / (tag + "_lead.out"), "SHIP: deploy: brickworks.diy serves abc\n", live)
            put(self.ro / (tag + "_prod.log"), "promoted\n", live)

    def run(self, *args: str) -> str:
        out = subprocess.run(["python3", "-B", str(TOOL), "--repo", str(self.r), "--release-out", str(self.ro),
                              "--queue", str(self.q), *args], env=_env(), capture_output=True, text=True,
                             timeout=120)
        assert out.returncode == 0, out.stderr
        return out.stdout

    def data(self, *args: str) -> dict:
        return json.loads(self.run("--json", *args))


def _unit(d: dict, tag: str, name: str) -> dict:
    rel = next(r for r in d["releases"] if r["tag"] == tag)
    return next(u for u in rel["units"] if u["name"] == name)


def test_each_gap_is_the_hours_between_its_two_moments(tmp_path):
    b = Box(tmp_path)
    sha = b.unit("alpha", T0)
    put(b.q / "n1_alpha.line", "alpha|%s|-|Merge: alpha's title\n" % sha[:9], T0 + H)
    tip = b.merge("alpha", "Merge: alpha's title", T0 + 2 * H)
    # Staged 1.5 h after its merge, started at once, main and live 1 h later.
    b.release("rel-m2", tip, T0 + int(3.5 * H), T0 + int(3.5 * H), T0 + int(4.5 * H) + 30, "live",
              main_at=T0 + int(4.5 * H))
    d = b.data("--from", "rel-m2", "--to", "rel-m2", "--weeks", "2026-12-20,2026-12-21")
    u = _unit(d, "rel-m2", "n1_alpha")
    assert u["queued"] == T0 + H and u["merged"] == T0 + 2 * H
    g = u["gaps"]
    assert round(g["queued>merged"], 2) == 1.0
    assert round(g["merged>staged"], 2) == 1.5
    assert round(g["staged>start"], 2) == 0.0
    assert round(g["start>main"], 2) == 1.0
    assert 0 <= g["main>live"] < 0.02
    assert round(g["total"], 1) == 3.5
    w = d["weeks"][0]
    assert w["units"] == 1 and round(w["medians"]["merged>staged"], 2) == 1.5


def test_a_unit_merged_after_staging_counts_as_staged_when_it_merged(tmp_path):
    b = Box(tmp_path)
    b.unit("alpha", T0)
    tip = b.merge("alpha", "Merge: alpha", T0 + 2 * H)
    # Staged before the merge (its branch moved on to the merge before the train began).
    b.release("rel-m2", tip, T0 + H, T0 + 3 * H, T0 + 4 * H, "live", main_at=T0 + 4 * H)
    u = _unit(b.data("--from", "rel-m2", "--to", "rel-m2"), "rel-m2", "alpha")
    assert u["at"]["staged"] == T0 + 2 * H
    assert round(u["gaps"]["merged>staged"], 2) == 0.0
    assert round(u["gaps"]["staged>start"], 2) == 1.0


def test_a_unit_first_staged_in_a_release_that_stopped_keeps_that_staging(tmp_path):
    b = Box(tmp_path)
    b.unit("alpha", T0)
    tip = b.merge("alpha", "Merge: alpha", T0 + H)
    # rel-m2 staged it at +2 h, began at once and stopped; rel-m3 staged at +9 h ships it.
    b.release("rel-m2", tip, T0 + 2 * H, T0 + 2 * H, None, "stopped: probes failed")
    b.release("rel-m3", tip, T0 + 9 * H, T0 + 9 * H, T0 + 10 * H, "live", main_at=T0 + 10 * H)
    d = b.data("--from", "rel-m2", "--to", "rel-m3")
    u = _unit(d, "rel-m3", "alpha")
    assert u["at"]["staged"] == T0 + 2 * H and u["at"]["start"] == T0 + 2 * H
    # The eight hours are the train's (its hold), not a wait to be staged.
    assert round(u["gaps"]["merged>staged"], 2) == 1.0
    assert round(u["gaps"]["start>main"], 2) == 8.0


def test_a_queue_line_lost_with_tmp_is_read_from_the_transcript_that_wrote_it(tmp_path):
    b = Box(tmp_path)
    sha = b.unit("beta", T0)
    tip = b.merge("beta", "Merge: beta's title", T0 + 2 * H)
    b.release("rel-m2", tip, T0 + 3 * H, T0 + 3 * H, T0 + 4 * H, "live", main_at=T0 + 4 * H)
    cmd = "printf '%%s\\n' 'beta|%s|-|bench/results/beta-2026-12-20/|Merge: beta's title' > $S/q/n7_beta.line" % sha[:9]
    line = {"timestamp": "2026-12-20T10:30:00.000Z", "message": {"content": [
        {"type": "tool_use", "name": "Bash", "input": {"command": cmd}}]}}
    tr = tmp_path / "session.jsonl"
    tr.write_text(json.dumps({"timestamp": "2026-12-20T10:00:00.000Z", "message": {"content": "hello"}}) + "\n"
                  + json.dumps(line) + "\n")
    cache = tmp_path / "queue.json"
    d = b.data("--from", "rel-m2", "--to", "rel-m2", "--transcripts", str(tr), "--queue-cache", str(cache))
    u = _unit(d, "rel-m2", "n7_beta")
    assert u["queued"] == T0 + 1800 and u["queued_from"] == "transcript"
    assert round(u["gaps"]["queued>merged"], 2) == 1.5
    # The cache stands in for the transcript after.
    d = b.data("--from", "rel-m2", "--to", "rel-m2", "--queue-cache", str(cache))
    assert _unit(d, "rel-m2", "n7_beta")["queued"] == T0 + 1800


def test_the_weeks_count_only_units_of_releases_live_in_them_never_a_mainback(tmp_path):
    b = Box(tmp_path)
    b.unit("alpha", T0)
    tip1 = b.merge("alpha", "Merge: alpha", T0 + H)
    b.release("rel-m2", tip1, T0 + 2 * H, T0 + 2 * H, T0 + 3 * H, "live", main_at=T0 + 3 * H)
    # main merged back into pre261, then a unit a day later.
    git(b.r, "checkout", "-q", "pre261")
    git(b.r, "merge", "-q", "--no-ff", "-m", "Merge main into pre261: rel-m2's own", "main", t=T0 + 4 * H)
    git(b.r, "push", "-q", "origin", "pre261", t=T0 + 4 * H)
    git(b.r, "checkout", "-q", "main")
    b.unit("gamma", T0 + 24 * H)
    tip2 = b.merge("gamma", "Merge: gamma", T0 + 25 * H)
    b.release("rel-m3", tip2, T0 + 30 * H, T0 + 30 * H, T0 + 31 * H, "live", main_at=T0 + 31 * H)
    d = b.data("--from", "rel-m2", "--to", "rel-m3", "--weeks", "2026-12-20,2026-12-21,2026-12-22")
    kinds = {u["title"]: u["kind"] for r in d["releases"] for u in r["units"]}
    assert kinds["Merge main into pre261: rel-m2's own"] == "mainback"
    w1, w2 = d["weeks"]
    assert (w1["releases"], w1["units"]) == (1, 1)
    assert (w2["releases"], w2["units"]) == (1, 1)
    assert round(w2["medians"]["merged>staged"], 2) == 5.0
    # rel-m3's unit merged at +25 h, every train before it had ended (rel-m2, live at +3 h), and it was staged at
    # +30 h: five hours with work merged and nothing staged or in flight.
    rel3 = next(r for r in d["releases"] if r["tag"] == "rel-m3")
    assert round(rel3["idle"], 2) == 5.0 and w2["idle"] == [rel3["idle"]]
    text = b.run("--from", "rel-m2", "--to", "rel-m3", "--weeks", "2026-12-20,2026-12-21,2026-12-22")
    assert "the biggest: merged>staged" in text.splitlines()[-1]
