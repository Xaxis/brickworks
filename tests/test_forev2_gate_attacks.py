"""forev2's attacks on failopen2 (1a560b048): what still passes a check that never ran, and a green
run a gate now fails.

Each test runs the real script (or the real function cut from it) in a yard of its own with a
stand-in heavy, godot or node on PATH: the real queue is never touched. Each asserts what the gate
should do; the ones named G1-G6 FAIL on 1a560b048, and that failure is the finding's repro
(bench/results/forev2-2026-12-01/FINDINGS.txt). The controls after them pass there.

G1  suite_ran.sh reads `pytest -q`'s own last line ("2 passed in 0.01s", no "=" bars, as a real
    pytest 8 prints it) as a suite that NEVER RAN: on a box with pytest, ci_gate.sh and
    merge_unit.sh (which run `pytest tests/ -q` whenever it imports) fail every green run.
G2  probe.sh waives its mark for every probe tools/suite/out.txt lists, and 50 of its 62 are
    checks with ok/FAIL lines (connector, account, ppreview, simplereview2, grab...), not
    measures: connector_probe that quit 0 having checked nothing passes, "a measure".
G3  parse_gate.sh says "no GDScript changed" and passes a merge that only deletes a script, before
    its callcheck runs: a caller of the deleted class's method elsewhere is never read (live too).
G4  ci_gate.sh's last line says "every part ran (version, python, shellcheck, viewer), all ok"
    when shellcheck is not on PATH and never ran.
G5  the train's reship (passed_here) still reads "NAME exit=0 fails=2" as passed and leaves the
    check out of the reship; preview_lib, ship, nightly and lean were changed to read fails (live
    too: the sibling sweep missed it).
G6  preview_checks.sh writes "exit=0 fails=0" for a flow that exited 0 having printed nothing,
    and passed() takes it: the browser battery has no mark (live too, as the probes had none).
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

# godot (or node) as the gates call it: FAKE_OUT printed, FAKE_CODE its exit.
FAKE = """#!/bin/bash
printf '%b' "${FAKE_OUT:-}"
exit "${FAKE_CODE:-0}"
"""


def _env(tmp: Path, *fakes: str) -> dict:
    core = tmp / "home/.claude/claude-core/bin"
    core.mkdir(parents=True)
    for name in ("heavy", "gpu"):
        (core / name).write_text(HEAVY)
        (core / name).chmod(0o755)
    path = tmp / "path"
    path.mkdir()
    for name in fakes:
        (path / name).write_text(FAKE)
        (path / name).chmod(0o755)
    return {**os.environ, "HOME": str(tmp / "home"), "PATH": f"{path}:{os.environ['PATH']}",
            "ALLOW_QUEUE_TIMEOUT": "1", "BOX_HEAVY_HELD": "", "TMPDIR": str(tmp)}


def _copy(r: Path, *files: str) -> None:
    for f in files:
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


def _function(script: str, name: str) -> str:
    """A shell function as the script writes it, cut out whole."""
    text = (ROOT / script).read_text()
    start = text.index(name + "() {")
    return text[start:text.index("\n}\n", start) + 3]


# --- G1: suite_ran.sh and pytest -q ----------------------------------------------

# A real pytest 8's whole output for two passing files, run as ci_gate.sh and merge_unit.sh run it
# (`python3 -m pytest tests/ -q`), captured on 11-30 (bench/results/forev2-2026-12-01/pytest_q_real.txt).
PYTEST_Q = ("..                                                                       [100%]\n"
            "2 passed in 0.01s\n")


def test_g1_a_green_pytest_run_is_a_run():
    out = subprocess.run(["bash", str(ROOT / "tools/release/suite_ran.sh"), "/dev/stdin", "2"],
                         input=PYTEST_Q, capture_output=True, text=True, timeout=30)
    assert out.returncode == 0, out.stdout
    out = subprocess.run(["bash", str(ROOT / "tools/release/suite_ran.sh"), "/dev/stdin"],
                         input=PYTEST_Q, capture_output=True, text=True, timeout=30)
    assert out.returncode == 0, out.stdout


# --- G2: probe.sh's mark, waived by list -------------------------------------------

def _probe_yard(tmp: Path, name: str) -> tuple[Path, dict]:
    r = tmp / "repo"
    r.mkdir()
    _copy(r, "tools/probe.sh", "tools/probe_watch.py", "tools/release/queue_wrap.sh", "tools/suite/out.txt",
          f"src/dev/{name}_probe.gd")
    _write(r, "tools/fresh_import.sh", "#!/bin/bash\nexit 0\n", 0o755)
    _write(r, "tools/suite/headless.txt", "")
    _write(r, "tools/suite/windowed.txt", "")
    return r, _env(tmp, "godot")


def test_g2_a_check_out_txt_lists_that_ran_nothing_is_not_passed_as_a_measure():
    """connector_probe prints "  ok    ..." per check and "N FAILURE(S)" or its line at the end;
    out.txt lists it because it needs the relay's keys, not because it has no verdict."""
    with tempfile.TemporaryDirectory() as t:
        r, env = _probe_yard(Path(t), "connector")
        out = _run(["bash", str(r / "tools/probe.sh"), "connector"], env, r,
                   FAKE_OUT="Godot Engine v4.7.2.stable\\n")
        assert out.returncode != 0, out.stdout


def test_control_a_measure_out_txt_lists_still_passes_on_its_run_s_end():
    """forev's F3, as failopen2 answered it: open_time measures and says no verdict."""
    with tempfile.TemporaryDirectory() as t:
        r, env = _probe_yard(Path(t), "open_time")
        # Its header is a window: gpu and xvfb-run stand in too.
        (Path(t) / "path/xvfb-run").write_text('#!/bin/bash\nwhile [ "${1:-}" != godot ]; do shift; done\nexec "$@"\n')
        (Path(t) / "path/xvfb-run").chmod(0o755)
        out = _run(["bash", str(r / "tools/probe.sh"), "open_time"], env, r,
                   FAKE_OUT="10297-1: first picture 4.1 s, open 9.8 s\\n")
        assert out.returncode == 0, out.stdout


# --- G3: parse_gate.sh and a merge that only deletes ----------------------------------

def test_g3_a_merge_that_only_deletes_a_script_still_has_its_calls_read():
    with tempfile.TemporaryDirectory() as t:
        r = Path(t) / "repo"
        r.mkdir()
        _copy(r, "tools/release/parse_gate.sh", "tools/callcheck.py")
        _write(r, "tools/fresh_import.sh", "#!/bin/bash\nexit 0\n", 0o755)
        _write(r, "src/foo.gd", "class_name Foo\nextends RefCounted\nfunc bar() -> int:\n\treturn 1\n")
        _write(r, "src/user.gd", "extends Node\nvar f: Foo = Foo.new()\nfunc g() -> int:\n\treturn f.bar()\n")
        _git(r, "init", "-q")
        _git(r, "add", "-A")
        _git(r, "commit", "-qm", "one")
        _git(r, "rm", "-q", "src/foo.gd")
        _git(r, "commit", "-qm", "the merge: Foo taken out, its caller left")
        env = _env(Path(t), "godot")
        out = _run(["bash", str(r / "tools/release/parse_gate.sh"), str(r), "HEAD^1"], env, r)
        assert out.returncode == 3, out.stdout


def test_control_callcheck_names_that_caller():
    with tempfile.TemporaryDirectory() as t:
        r = Path(t)
        _write(r, "src/user.gd", "extends Node\nvar f: Foo = Foo.new()\nfunc g() -> int:\n\treturn f.bar()\n")
        out = subprocess.run(["python3", str(ROOT / "tools/callcheck.py"), "--root", str(r)],
                             capture_output=True, text=True, timeout=60)
        assert out.returncode == 1 and "src/user.gd:4: f.bar()" in out.stdout, out.stdout


# --- G4: ci_gate.sh with no shellcheck ------------------------------------------------

def test_g4_ci_gate_never_says_every_part_ran_when_shellcheck_did_not():
    with tempfile.TemporaryDirectory() as t:
        r = Path(t) / "repo"
        r.mkdir()
        _copy(r, "tools/release/ci_gate.sh", "tools/release/queue_wrap.sh", "tools/release/suite_ran.sh",
              "tools/minitest.py", "tools/failures.awk")
        _write(r, "tools/release.py", "print('one version')\n")
        _write(r, "tools/viewer/build.mjs", "process.exit(0)\n")
        # Two files: minitest says "over N files" only for more than one.
        _write(r, "tests/test_one.py", "def test_a():\n    assert True\n")
        _write(r, "tests/test_two.py", "def test_b():\n    assert True\n")
        env = _env(Path(t))
        for d in ("three", "esbuild"):
            (Path(t) / "deps/node_modules" / d).mkdir(parents=True)
        # PATH as a systemd unit or cron gives it: no ~/.local/bin, where shellcheck is.
        path = ":".join(p for p in env["PATH"].split(":") if p and not p.endswith("/.local/bin"))
        assert subprocess.run(["bash", "-c", "command -v shellcheck"], env={**env, "PATH": path},
                              capture_output=True).returncode != 0, "shellcheck is still on PATH"
        out = _run(["bash", str(r / "tools/release/ci_gate.sh"), str(r)], env, r, PATH=path,
                   VIEWER_DEPS=str(Path(t) / "deps"))
        last = out.stdout.strip().splitlines()[-1]
        assert not (last.startswith("ci gate: every part ran") and "shellcheck" in last
                    and out.returncode == 0), out.stdout


# --- G5: the train's reship reads a counted FAIL as passed --------------------------------

def test_g5_a_reship_runs_again_a_check_that_counted_a_fail():
    with tempfile.TemporaryDirectory() as t:
        ro = Path(t)
        (ro / "t-m1_pv.out").write_text("io exit=0 fails=2 31s :: FAIL the file came back short\n"
                                        "art exit=0 fails=0 12s :: art: 9 of 9 checks pass\n")
        script = _function("tools/release/train.sh", "passed_here") + (
            'passed_here t-m1 io && echo "io passed"; passed_here t-m1 art && echo "art passed"\n')
        out = subprocess.run(["bash", "-c", script], env={**os.environ, "RO": str(ro)},
                             capture_output=True, text=True, timeout=30)
        assert "art passed" in out.stdout, out.stdout
        assert "io passed" not in out.stdout, out.stdout


# --- G6: the browser battery has no mark ----------------------------------------------------

def test_g6_a_browser_check_that_printed_nothing_is_not_passed():
    with tempfile.TemporaryDirectory() as t:
        r = Path(t) / "repo"
        r.mkdir()
        _copy(r, "tools/release/preview_checks.sh", "tools/release/preview_lib.sh")
        _write(r, ".env", "VERCEL_BYPASS=x\n")
        _git(r, "init", "-q")
        _git(r, "add", "-A")
        _git(r, "commit", "-qm", "one")
        env = _env(Path(t), "node")  # the flow: exits 0, prints nothing
        out_dir = Path(t) / "out"
        run = _run(["bash", str(r / "tools/release/preview_checks.sh"), "http://127.0.0.1:9", str(r), "g6", "io"],
                   env, r, RELEASE_OUT=str(out_dir))
        line = (out_dir / "g6.out").read_text().splitlines()[0]
        # Proved nothing is one FAIL on the line too, never fails=0 (guards, 12-07).
        assert line.startswith("io exit=0 fails=1"), run.stdout + run.stderr + line
        judged = subprocess.run(
            ["bash", "-c", '. "$1" SHIP >/dev/null 2>&1; passed "$2" 1 && echo PASSED || echo HELD',
             "_", str(r / "tools/release/preview_lib.sh"), str(out_dir / "g6.out")],
            env={**env, "RELEASE_OUT": str(out_dir)}, cwd=r, capture_output=True, text=True, timeout=60)
        assert "HELD" in judged.stdout, judged.stdout + judged.stderr + line
