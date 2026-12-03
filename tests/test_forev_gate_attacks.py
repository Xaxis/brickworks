"""forev's attacks on failopen (2026-11-30): gates that still pass a check that never ran, and
one that now names a code fault as a check that never ran.

Each test runs the real script in a yard of its own with a stand-in heavy and godot on PATH (the
real queue is never touched), and asserts what the gate should do. On failopen's 79e676de0 each
of these FAILS: that failure is the finding's repro.

F1  ci_gate.sh prints "ci gate: every part ran" after a Python suite that was cut mid-run (exit
    137, no verdict line), and ship.sh's ci_held ships past the suite's judged failures beside
    that line: the files after the cut never ran.
F2  probe.sh's mark is met by a summary that counts nothing: a probe that ran no check and
    printed "all checks passed" (copyfaults' words when _failures == 0, whatever ran) or
    "0 of 0 checks pass" passes.
F3  probe.sh fails a measure listed in tools/suite/out.txt ("no pass or fail") with exit 4 after
    a good run: open_time's recipe in the verify skill now ends "proved nothing: failed".
F4  parse_gate.sh calls fresh_import's refusal of two scripts with one class_name (a code fault
    no import can mend) "NEVER RAN" (exit 2, merge_unit's 8, the lead's "run it again"), where
    it was exit 3.
"""

from __future__ import annotations

import os
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# heavy and gpu as they behave when they give a slot: the job runs with BOX_HEAVY_HELD set.
HEAVY = """#!/bin/bash
export BOX_HEAVY_HELD=stand-in
exec "$@"
"""

# godot as the gates call it: FAKE_GODOT_OUT printed, FAKE_GODOT_CODE its exit.
GODOT = """#!/bin/bash
printf '%b' "${FAKE_GODOT_OUT:-}"
exit "${FAKE_GODOT_CODE:-0}"
"""


def _env(tmp: Path) -> dict:
    core = tmp / "home/.claude/claude-core/bin"
    core.mkdir(parents=True)
    for name in ("heavy", "gpu"):
        (core / name).write_text(HEAVY)
        (core / name).chmod(0o755)
    path = tmp / "path"
    path.mkdir()
    (path / "godot").write_text(GODOT)
    (path / "godot").chmod(0o755)
    return {**os.environ, "HOME": str(tmp / "home"), "PATH": f"{path}:{os.environ['PATH']}",
            "ALLOW_QUEUE_TIMEOUT": "1", "BOX_HEAVY_HELD": "", "TMPDIR": str(tmp)}


def _copy(r: Path, *files: str) -> None:
    for f in files:
        if not (ROOT / f).exists():
            continue  # a helper a tree before failopen had not (suite_ran.sh), so these run there too
        (r / f).parent.mkdir(parents=True, exist_ok=True)
        (r / f).write_text((ROOT / f).read_text())
        (r / f).chmod(0o755)


def _write(r: Path, f: str, text: str, mode: int = 0o644) -> None:
    (r / f).parent.mkdir(parents=True, exist_ok=True)
    (r / f).write_text(text)
    (r / f).chmod(mode)


def _git(r: Path, *args: str) -> None:
    subprocess.run(["git", "-C", str(r), "-c", "user.name=t", "-c", "user.email=t@t", *args],
                   check=True, capture_output=True)


def _run(cmd: list[str], env: dict, cwd: Path, **more: str) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, env={**env, **more}, cwd=cwd, capture_output=True, text=True,
                          timeout=120, stdin=subprocess.DEVNULL)


def _ci_held() -> str:
    """ship.sh's ci_held, as written there."""
    text = (ROOT / "tools/release/ship.sh").read_text()
    start = text.index("ci_held() {")
    return text[start:text.index("\n}\n", start) + 3]


# --- F1 ------------------------------------------------------------------------

def test_f1_a_suite_cut_mid_run_is_never_shipped_past_on_its_judged_failures():
    """The suite printed a judged failure (SHIP_GATE_OK names its file) and was then killed (the
    kernel's OOM kill inside heavy's scope, a crash of the runner): exit 137, no "N passed ... over
    M files". ci_gate.sh judges suite_ran.sh only when the suite exited 0, so it says "python
    FAILED", runs shellcheck and the viewer, and ends "every part ran". ship.sh ships past judged
    failures beside that line, with test_two.py never run."""
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        r = tmp / "repo"
        r.mkdir()
        _copy(r, "tools/release/ci_gate.sh", "tools/release/queue_wrap.sh", "tools/release/suite_ran.sh",
              "tools/failures.awk")
        _write(r, "tools/release.py", "print('one version')\n")
        _write(r, "tools/ok.sh", "#!/bin/bash\necho ok\n", 0o755)
        _write(r, "tools/viewer/build.mjs", "process.exit(0)\n")
        _write(r, "tests/test_one.py", "def test_a():\n    assert False, 'a known red'\n")
        _write(r, "tests/test_two.py", "def test_b():\n    assert False, 'never run'\n")
        # The runner: test_one.py's failure printed, then killed before test_two.py and the verdict.
        _write(r, "tools/minitest.py",
               "import os, signal, sys\n"
               "print('tests/test_one.py F')\nprint('')\n"
               "print('FAIL  tests/test_one.py::test_a')\nprint('  AssertionError: a known red')\n"
               "sys.stdout.flush()\nos.kill(os.getpid(), signal.SIGKILL)\n")
        env = _env(tmp)
        for d in ("three", "esbuild"):
            (tmp / "deps/node_modules" / d).mkdir(parents=True)
        env["VIEWER_DEPS"] = str(tmp / "deps")
        out = _run(["bash", str(r / "tools/release/ci_gate.sh"), str(r)], env, r)
        log = tmp / "t_ci_gate.log"
        log.write_text(out.stdout + out.stderr)
        Path(str(log) + ".code").write_text(f"{out.returncode}\n")
        assert out.returncode != 0, out.stdout
        # The ship holds, whatever SHIP_GATE_OK says of test_one.py: test_two.py never ran.
        judged = subprocess.run(
            ["bash", "-c", _ci_held() + '\nif ci_held; then echo HELD; else echo SHIPS; fi'],
            env={**env, "CI_PID": "1", "CI_LOG": str(log), "TAG": "t", "CI_JUDGED": "",
                 "SHIP_GATE_OK": "tests/test_one.py"},
            capture_output=True, text=True, timeout=30)
        assert judged.stdout.strip().splitlines()[-1] == "HELD", out.stdout + "\n---\n" + judged.stdout
        # And the gate's own last line does not say every part ran: the Python part was cut.
        assert "ci gate: every part ran" not in out.stdout, out.stdout


# --- F2 and F3: probe.sh --------------------------------------------------------

def _probe_yard(tmp: Path, out_txt: str = "") -> tuple[Path, dict]:
    r = tmp / "repo"
    r.mkdir()
    _copy(r, "tools/probe.sh", "tools/probe_watch.py", "tools/release/queue_wrap.sh")
    _write(r, "tools/fresh_import.sh", "#!/bin/bash\nexit 0\n", 0o755)
    _write(r, "tools/suite/headless.txt", "" if out_txt else "thing\n")
    _write(r, "tools/suite/windowed.txt", "")
    _write(r, "tools/suite/out.txt", out_txt)
    _write(r, "src/dev/thing_probe.gd",
           "## godot --headless --path . --script src/dev/thing_probe.gd\nextends SceneTree\n")
    return r, _env(tmp)


def _probe(r: Path, env: dict, said: str) -> subprocess.CompletedProcess:
    return _run(["bash", str(r / "tools/probe.sh"), "thing"], env, r, FAKE_GODOT_OUT=said)


def test_f2_a_probe_that_ran_no_check_fails_whatever_summary_it_prints():
    """44 probes print "all checks passed" when _failures == 0 and 102 print "%d failed": both are
    printed by a probe whose early way out reached its summary having checked nothing (a folder
    of models it found empty, a catalogue it never loaded). Each summary below counts no check."""
    with tempfile.TemporaryDirectory() as t:
        r, env = _probe_yard(Path(t))
        for said in ("thing probe: no models here\\nthing probe: all checks passed\\n",
                     "thing: 0 of 0 checks pass\\n",
                     "thing: no models here\\n\\nthing_probe: 0 failed, 0 notes\\n"):
            out = _probe(r, env, said)
            assert out.returncode == 4, said + " -> " + out.stdout


def test_f3_a_measure_in_out_txt_is_not_failed_for_saying_no_verdict():
    """tools/suite/out.txt lists the probes with "no pass or fail" (open_time, gallery, daylight,
    roundtrip, the simplereview2 pictures...). The verify skill runs open_time as `tools/probe.sh
    open_time_probe`; its good run prints times and no ok line, and now exits 4, "proved nothing:
    failed", which a pair's exits (timing_ab.sh) read as a failure.
    failopen3: the waiver is probe.sh's own list of measures, not every name out.txt lists (forev2
    G2): open_time is on it and passes; a probe out.txt lists that is not on it is asked for a mark."""
    said = ("opening 10030-1 (3412 parts) in the window\\n"
            "  first picture 812 ms, the open ended 2400 ms, fully open 3100 ms\\n")
    with tempfile.TemporaryDirectory() as t:
        r, env = _probe_yard(Path(t), out_txt="open_time   # a measure: no pass or fail\n")
        _write(r, "src/dev/open_time_probe.gd",
               "## godot --headless --path . --script src/dev/open_time_probe.gd\nextends SceneTree\n")
        out = _run(["bash", str(r / "tools/probe.sh"), "open_time"], env, r, FAKE_GODOT_OUT=said)
        assert out.returncode == 0, out.stdout
    with tempfile.TemporaryDirectory() as t:
        r, env = _probe_yard(Path(t), out_txt="thing   # needs the relay's keys\n")
        out = _probe(r, env, said)
        assert out.returncode == 4, out.stdout


# --- F4: parse_gate.sh ------------------------------------------------------------

def test_f4_two_scripts_of_one_class_name_is_a_code_fault_not_a_gate_that_never_ran():
    """fresh_import.sh exits 1 without importing when two scripts name one class: no import or
    rerun mends it. parse_gate.sh now says "NEVER RAN: the import did not finish" (exit 2), which
    merge_unit and merge_finish turn into exit 8 and the lead's merge_ready into "run it again",
    a queued rerun that ends the same way; before failopen it was exit 3, a fault in the code."""
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        r = tmp / "repo"
        r.mkdir()
        _copy(r, "tools/release/parse_gate.sh", "tools/fresh_import.sh")
        _write(r, "project.godot", "config_version=5\n")
        _write(r, "src/a.gd", "class_name Twin\nextends Node\n")
        _git(r, "init", "-q")
        _git(r, "add", "-A")
        _git(r, "commit", "-qm", "one")
        _write(r, "src/b.gd", "class_name Twin\nextends Node\n")
        _git(r, "add", "-A")
        _git(r, "commit", "-qm", "two")
        out = _run(["bash", str(r / "tools/release/parse_gate.sh"), str(r), "HEAD^1"], _env(tmp), r)
        assert "two scripts are class_name Twin" in out.stdout + out.stderr, out.stdout + out.stderr
        assert out.returncode == 3, out.stdout
