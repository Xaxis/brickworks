"""A probe that spins on one error is stopped, its log is capped, and no summary reads a failed run as 0 FAIL.

On 2026-12-07 lookrules2's phonelook2 printed "SCRIPT ERROR: Stack overflow" with its backtrace 44,020 times
starting and kept on for its hour (PROBE_TIMEOUT), a 96 GB log that filled the disk; still talking, it never
fell quiet for the watchdog's grace. The lead's summary counted only its FAIL lines and read "phonelook2: 0
FAIL" of a run that never ended. And radial_menu's `--pictures=@out` wrote into the checkout's own @out/:
probe.sh gave the run's folder only to an argument that began with @out.

Each test runs the real script in a yard of its own with stand-ins for heavy and godot (or for probe.sh),
as tests/test_gates_never_ran.py does. None loads the real queue.
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WATCH = ROOT / "tools/probe_watch.py"
ENDED = "so the watchdog (tools/probe_watch.py) ended it"

HEAVY = """#!/bin/bash
export BOX_HEAVY_HELD=stand-in
exec "$@"
"""

# godot as probe.sh calls it: its arguments written down, FAKE_GODOT_OUT printed, a sleep, its exit.
GODOT = """#!/bin/bash
[ -n "${FAKE_GODOT_LOG:-}" ] && printf '%s\\n' "$@" > "$FAKE_GODOT_LOG"
printf '%b' "${FAKE_GODOT_OUT:-}"
sleep "${FAKE_GODOT_SLEEP:-0}"
exit "${FAKE_GODOT_CODE:-0}"
"""


def _yard(tmp: Path) -> tuple[Path, dict]:
    r = tmp / "repo"
    for f in ("tools/probe.sh", "tools/probe_watch.py", "tools/release/queue_wrap.sh"):
        (r / f).parent.mkdir(parents=True, exist_ok=True)
        (r / f).write_text((ROOT / f).read_text())
        (r / f).chmod(0o755)
    (r / "tools/fresh_import.sh").write_text("#!/bin/bash\nexit 0\n")
    (r / "tools/fresh_import.sh").chmod(0o755)
    (r / "src/dev").mkdir(parents=True)
    (r / "src/dev/thing_probe.gd").write_text(
        "## godot --headless --path . --script src/dev/thing_probe.gd\nextends SceneTree\n")
    core = tmp / "home/.claude/claude-core/bin"
    core.mkdir(parents=True)
    (core / "heavy").write_text(HEAVY)
    (core / "heavy").chmod(0o755)
    (tmp / "path").mkdir()
    (tmp / "path/godot").write_text(GODOT)
    (tmp / "path/godot").chmod(0o755)
    env = {**os.environ, "HOME": str(tmp / "home"), "PATH": f"{tmp / 'path'}:{os.environ['PATH']}",
           "ALLOW_QUEUE_TIMEOUT": "1", "BOX_HEAVY_HELD": "", "TMPDIR": str(tmp)}
    return r, env


def _probe(tmp: Path, *args: str, **more: str) -> subprocess.CompletedProcess:
    r, env = _yard(tmp)
    return subprocess.run(["bash", str(r / "tools/probe.sh"), "thing", *args], env={**env, **more}, cwd=r,
                          capture_output=True, text=True, timeout=40, stdin=subprocess.DEVNULL)


def _last(text: str) -> str:
    return [line for line in text.splitlines() if line.strip()][-1]


# --- the watchdog: one error spun on, and the log's size -------------------------------------------------

def test_a_probe_printing_one_script_error_over_and_over_is_stopped_at_once_and_fails(tmp_path):
    """60 overflows and then an hour more: stopped at the 51st, not at the end of its grace or its hour."""
    spin = "SCRIPT ERROR: Stack overflow. Check for infinite recursion in your script.\\n   at: smooth_own\\n" * 60
    out = _probe(tmp_path, FAKE_GODOT_OUT=spin, FAKE_GODOT_SLEEP="300", PROBE_GRACE="200")
    assert out.returncode == 1, out.stdout[-600:]
    assert ("probe.sh: thing_probe printed the same script error 51 times (SCRIPT ERROR: Stack overflow. Check for "
            "infinite recursion in your script.), " + ENDED + ": failed") in out.stdout
    assert out.stdout.count(ENDED) == 1


def test_a_few_script_errors_are_not_a_loop(tmp_path):
    """Five of one error and a quit: failed as a script error, never stopped as a loop."""
    out = _probe(tmp_path, FAKE_GODOT_OUT="  ok    one\\n" + "SCRIPT ERROR: Nil\\n" * 5)
    assert out.returncode == 1
    assert "printed a script error (above), so it failed" in out.stdout
    assert ENDED not in out.stdout


def test_output_past_the_cap_is_dropped_with_one_line_saying_so(tmp_path):
    out = subprocess.run([sys.executable, "-I", str(WATCH), "--label", "probe.sh: thing_probe", "--cap", "1000",
                          "--", "bash", "-c", 'for i in $(seq 400); do echo "line $i of a flood"; done; echo "ok done"'],
                         capture_output=True, timeout=30, stdin=subprocess.DEVNULL)
    text = out.stdout.decode()
    assert out.returncode == 0
    assert text.count("the rest of its output is dropped") == 1, text[-300:]
    assert "probe.sh: thing_probe printed more than 1000 bytes" in text
    assert len(out.stdout) < 1300 and "ok done" not in text


def test_a_spin_past_the_cap_is_still_stopped_on_its_repeats(tmp_path):
    """The dropped part is still read: a loop that starts after the cap is still ended."""
    out = subprocess.run([sys.executable, "-I", str(WATCH), "--label", "probe.sh: thing_probe", "--cap", "500",
                          "--repeats", "5", "--", "bash", "-c",
                          'for i in $(seq 100); do echo "filler line $i"; done; '
                          'for i in $(seq 20); do echo "SCRIPT ERROR: again"; done; sleep 60'],
                         capture_output=True, timeout=30, stdin=subprocess.DEVNULL)
    assert out.returncode == 1
    assert "printed the same script error 6 times (SCRIPT ERROR: again)" in out.stdout.decode()


# --- @out ---------------------------------------------------------------------------------------------------

def test_at_out_is_the_runs_own_folder_anywhere_in_an_argument(tmp_path):
    said = tmp_path / "godot_args.txt"
    out = _probe(tmp_path, "--pictures=@out", "@out", "--sounds=@out/wav", FAKE_GODOT_LOG=str(said),
                 FAKE_GODOT_OUT="  ok    pictures\\n")
    assert out.returncode == 0, out.stdout
    data = re.search(r"data in (\S+)", out.stdout).group(1)
    args = said.read_text().splitlines()
    assert f"--pictures={data}/thing_probe" in args, args
    assert f"{data}/thing_probe" in args
    assert f"--sounds={data}/thing_probe/wav" in args
    assert not any("@out" in a for a in args)


# --- every summary: a failed run is one FAIL at the least ----------------------------------------------------

def test_probe_sh_last_line_counts_a_passed_run(tmp_path):
    out = _probe(tmp_path, FAKE_GODOT_OUT="  ok    one\\nPASS two\\n")
    assert out.returncode == 0
    assert _last(out.stdout) == "probe.sh: thing_probe: 2 ok, 0 FAIL: passed"


def test_probe_sh_last_line_never_says_0_fail_of_a_run_that_failed(tmp_path):
    cases = {
        "never ran to its end": dict(FAKE_GODOT_OUT="Godot Engine\\n", FAKE_GODOT_SLEEP="300", PROBE_SILENCE="1"),
        "a script error": dict(FAKE_GODOT_OUT="  ok    one\\nSCRIPT ERROR: Nil\\n"),
        "a full disk": dict(FAKE_GODOT_OUT="  ok    one\\nOSError: [Errno 28] No space left on device\\n"),
        "no result": dict(FAKE_GODOT_OUT="Godot Engine\\n"),
        "a FAIL line and exit 0": dict(FAKE_GODOT_OUT="  ok    one\\nFAIL two\\n"),
    }
    for why, env in cases.items():
        sub = tmp_path / why.replace(" ", "_")
        sub.mkdir()
        out = _probe(sub, **env)
        last = _last(out.stdout)
        assert out.returncode != 0, (why, out.stdout[-400:])
        m = re.fullmatch(r"probe\.sh: thing_probe: (\d+) ok, (\d+) FAIL: failed \(exit \d+\)", last)
        assert m and int(m.group(2)) >= 1, (why, last)


def test_run_probes_counts_a_probe_that_never_ended_as_a_fail(tmp_path):
    r = tmp_path / "repo"
    (r / "tools/release").mkdir(parents=True)
    (r / "tools/release/run_probes.sh").write_text((ROOT / "tools/release/run_probes.sh").read_text())
    (r / "tools/probe.sh").write_text(
        "#!/bin/bash\necho 'probe.sh: thing_probe NEVER RAN to its end: PROBE_TIMEOUT (2400 s) stopped it'\nexit 124\n")
    (r / "tools/probe.sh").chmod(0o755)
    out = subprocess.run(["bash", str(r / "tools/release/run_probes.sh"), str(tmp_path / "out"), "thing_probe"],
                         capture_output=True, text=True, timeout=30, stdin=subprocess.DEVNULL, cwd=r)
    line = next(x for x in out.stdout.splitlines() if x.startswith("thing_probe exit="))
    assert out.returncode == 1
    assert re.match(r"thing_probe exit=124 ok=0 fail=[1-9]\d* FAILED$", line), line


def _function(path: str, name: str) -> str:
    """One shell function's text, from `NAME() {` to the `}` that closes it at the line's start."""
    text = (ROOT / path).read_text()
    m = re.search(r"^%s\(\) \{\n.*?^\}\n" % re.escape(name), text, re.S | re.M)
    assert m, f"{path} has no {name}()"
    return m.group(0)


def test_the_train_reads_a_probe_with_no_answer_or_a_failed_one_as_a_fail(tmp_path):
    w = tmp_path / "w"
    (w / "tools").mkdir(parents=True)
    (w / "tools/probe.sh").write_text("#!/bin/bash\necho 'probe.sh: thing printed a script error (above), so it failed'\n"
                                      "exit 1\n")
    script = tmp_path / "t.sh"
    script.write_text("W=%s; RO=%s; TAG=t\n%s\n%s\nprobe_one thing\nprobe_read thing\necho \"ran $code $fails\"\n"
                      "probe_read missing\necho \"none $code $fails\"\n"
                      % (w, tmp_path, _function("tools/release/train.sh", "probe_one"),
                         _function("tools/release/train.sh", "probe_read")))
    out = subprocess.run(["bash", str(script)], capture_output=True, text=True, timeout=30, stdin=subprocess.DEVNULL)
    assert "ran 1 1" in out.stdout, out.stdout + out.stderr
    assert "none none 1" in out.stdout, out.stdout


def test_a_release_check_that_failed_with_no_fail_line_counts_one(tmp_path):
    """preview_checks.sh's per-check line: exit 1 with no FAIL line, a full disk at exit 0, and nothing
    printed at exit 0 are each fails=1 at the least; a check that passed is fails=0."""
    s = tmp_path / "s"
    s.mkdir()
    node = tmp_path / "bin/node"
    node.parent.mkdir()
    node.write_text("#!/bin/bash\nprintf '%b' \"$FAKE_OUT\"\nexit \"${FAKE_CODE:-0}\"\n")
    node.chmod(0o755)
    heavy = tmp_path / "bin/heavy"
    heavy.write_text('#!/bin/bash\nexec "$@"\n')
    heavy.chmod(0o755)
    body = _function("tools/release/preview_checks.sh", "run")
    lines = {}
    for name, out, code in (("crashed", "Error: page crashed\\n", 1), ("disk", "ok one\\nENOSPC: Errno 28\\n", 0),
                            ("silent", "", 0), ("good", "ok one\\n", 0)):
        script = tmp_path / f"{name}.sh"
        script.write_text("S=%s; TAG=t; H=%s\ndeclare -A CMD=([%s]=flow.mjs)\nlive() { return 1; }\n%s\nrun %s\n"
                          % (s, heavy, name, body, name))
        subprocess.run(["bash", str(script)], env={**os.environ, "PATH": f"{node.parent}:{os.environ['PATH']}",
                                                    "FAKE_OUT": out, "FAKE_CODE": str(code)},
                       capture_output=True, text=True, timeout=30, stdin=subprocess.DEVNULL)
    for line in (s / "t.out").read_text().splitlines():
        lines[line.split()[0]] = line
    for name in ("crashed", "disk", "silent"):
        assert re.search(r" fails=[1-9]", lines[name]), lines[name]
    assert " exit=0 fails=0 " in lines["good"], lines["good"]
