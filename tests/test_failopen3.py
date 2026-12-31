"""failopen3: the rules that close forev2's G1-G6, held where a second copy or a list could drift.

Each runs the real script (or the real function cut from it) in a yard of its own with stand-in
heavy, godot or node on PATH: the real queue is never touched. forev2's own repros are in
tests/test_forev2_gate_attacks.py; these are the cases around them.
"""

from __future__ import annotations

import importlib.util
import os
import re
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

HEAVY = """#!/bin/bash
export BOX_HEAVY_HELD=stand-in
echo "heavy: brickworks in slot.1 at load 3, 9000 MB free" >&2
exec "$@"
"""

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


def _function(script: str, name: str) -> str:
    text = (ROOT / script).read_text()
    start = text.index("\n" + name + "() {") + 1
    return text[start:text.index("\n}\n", start) + 3]


# --- G5 and G6: one reading of a battery's line, wherever it is read ------------------------

# (line, passed?) as preview_checks.sh writes them, before said= and after.
LINES = [
    ("io exit=0 fails=0 12s said=9 :: io: 9 of 9 checks pass", True),
    ("io exit=0 fails=0 12s :: io: 9 of 9 checks pass", True),             # written before said=
    ("io exit=0 fails=0 5s :: dry: 01:00:00 to 01:00:05, its bound 300s / 60", True),
    ("io exit=0 fails=0 12s said=3 :: it says said=0 fails=2 in its own words", True),
    ("io exit=0 fails=2 31s said=9 :: FAIL the file came back short", False),
    ("io exit=0 fails=10 31s said=9 :: FAIL", False),
    ("io exit=0 fails=0 2s said=0 :: proved nothing: it exited 0 having printed nothing of its own", False),
    ("io exit=1 fails=0 12s said=4 :: Error: page crashed", False),
    ("io exit=124 fails=1 2700s :: FAIL stopped at its bound of 2700s", False),
    ("io exit=75 fails=1 0s :: FAIL the live database stayed busy", False),
]


def _bash_judge(defs: str, fn: str, line: str) -> bool:
    return subprocess.run(["bash", "-c", defs + f'\n{fn} "$1"', "_", line],
                          capture_output=True, timeout=30).returncode == 0


def test_every_reader_of_a_battery_line_gives_one_answer():
    lib = _function("tools/release/preview_lib.sh", "line_passed")
    train = _function("tools/release/train.sh", "line_passed")
    here = _function("tools/release/train.sh", "passed_here")
    spec = importlib.util.spec_from_file_location("lean_f3", ROOT / "tools/release/lean.py")
    assert spec is not None and spec.loader is not None
    lean = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(lean)
    with tempfile.TemporaryDirectory() as t:
        ro = Path(t)
        for line, want in LINES:
            assert _bash_judge(lib, "line_passed", line) is want, ("preview_lib", line)
            assert _bash_judge(train, "line_passed", line) is want, ("train.sh", line)
            (ro / "t_pv.out").write_text(line + "\ndone\n")
            got = subprocess.run(["bash", "-c", here + "\npassed_here t io"], env={**os.environ, "RO": t},
                                 capture_output=True, timeout=30).returncode == 0
            assert got is want, ("passed_here", line)
            assert (lean.passed_in([ro / "t_pv.out"]) == ["io"]) is want, ("lean.py", line)


def test_a_check_failing_beside_others_and_passing_alone_is_passed_here():
    here = _function("tools/release/train.sh", "passed_here")
    with tempfile.TemporaryDirectory() as t:
        ro = Path(t)
        (ro / "t_pv.out").write_text("io exit=0 fails=1 9s said=4 :: FAIL x\n")
        (ro / "t_alone_io.out").write_text("io exit=0 fails=0 9s said=4 :: ok\n")
        os.utime(ro / "t_pv.out", (1, 1))
        run = lambda: subprocess.run(["bash", "-c", here + "\npassed_here t io"],  # noqa: E731
                                     env={**os.environ, "RO": t}, capture_output=True, timeout=30).returncode
        assert run() == 0
        (ro / "t_alone_io.out").write_text("io exit=0 fails=0 9s said=0 :: proved nothing\n")
        assert run() == 1


def test_a_live_run_that_printed_nothing_is_not_a_failure_there_nor_a_pass():
    """ship.sh's TAG_stale.failing and train.sh's fails_there: "fails there too" lets a release ship
    past a check, so only a run that reached a verdict counts; one that counted a FAIL did."""
    ran = _function("tools/release/preview_lib.sh", "line_ran")
    passed = _function("tools/release/preview_lib.sh", "line_passed")
    failing = lambda line: subprocess.run(  # noqa: E731
        ["bash", "-c", ran + passed + '\nline_ran "$1" && ! line_passed "$1"', "_", line],
        capture_output=True, timeout=30).returncode == 0
    assert failing("io exit=0 fails=2 31s said=9 :: FAIL x")
    assert failing("io exit=1 fails=1 31s said=9 :: FAIL x")
    assert not failing("io exit=0 fails=0 2s said=0 :: proved nothing")
    assert not failing("io exit=0 fails=0 2s said=7 :: ok")
    assert not failing("io exit=125 fails=1 0s :: FAIL not run")
    assert not failing("")
    there = _function("tools/release/train.sh", "fails_there")
    tl = _function("tools/release/train.sh", "line_ran") + _function("tools/release/train.sh", "line_passed")
    with tempfile.TemporaryDirectory() as t:
        for line, want in (("io exit=0 fails=2 31s said=9 :: FAIL x", True),
                           ("io exit=0 fails=0 2s said=0 :: proved nothing", False),
                           ("io exit=0 fails=0 2s said=7 :: ok", False)):
            (Path(t) / "t_stale.out").write_text(line + "\ndone\n")
            got = subprocess.run(["bash", "-c", tl + there + "\nfails_there t io"], env={**os.environ, "RO": t},
                                 capture_output=True, timeout=30).returncode == 0
            assert got is want, line


def _battery(flow_out: str, flow_code: int = 0) -> tuple[str, str]:
    """preview_checks.sh run on one check whose flow (a stand-in node) prints FLOW_OUT, under a
    heavy that says its slot on stderr as the real one does; the line, and passed()'s word on it."""
    with tempfile.TemporaryDirectory() as t:
        r = Path(t) / "repo"
        r.mkdir()
        _copy(r, "tools/release/preview_checks.sh", "tools/release/preview_lib.sh")
        _write(r, ".env", "VERCEL_BYPASS=x\n")
        _git(r, "init", "-q")
        _git(r, "add", "-A")
        _git(r, "commit", "-qm", "one")
        env = _env(Path(t), "node")
        out_dir = Path(t) / "out"
        subprocess.run(["bash", str(r / "tools/release/preview_checks.sh"), "http://127.0.0.1:9", str(r), "b", "io"],
                       env={**env, "RELEASE_OUT": str(out_dir), "FAKE_OUT": flow_out, "FAKE_CODE": str(flow_code)},
                       cwd=r, capture_output=True, text=True, timeout=120, stdin=subprocess.DEVNULL)
        line = (out_dir / "b.out").read_text().splitlines()[0]
        judged = subprocess.run(
            ["bash", "-c", '. "$1" SHIP >/dev/null 2>&1; passed "$2" 1 && echo PASSED || echo HELD',
             "_", str(r / "tools/release/preview_lib.sh"), str(out_dir / "b.out")],
            env={**env, "RELEASE_OUT": str(out_dir)}, cwd=r, capture_output=True, text=True, timeout=60)
        return line, judged.stdout.strip()


def test_a_flow_that_printed_only_heavys_line_proved_nothing():
    """The real G6: heavy's "in slot" line is the log's last, so the line's words were never empty."""
    line, judged = _battery("")
    # Proved nothing is one FAIL on its line too (guards, 12-07).
    assert re.match(r"^io exit=0 fails=1 \d+s said=0 :: proved nothing", line), line
    assert judged == "HELD", line
    line, judged = _battery("  (storage mirror: 3 cache (0.1 MB); the bucket asked 0 time(s))\\n")
    assert " said=0 " in line and judged == "HELD", line
    # The site's and a deployment's own files are the mirror's words too (owncut).
    line, judged = _battery("  (storage mirror, the site's files: 14 cache (35.3 MB); the deployment asked 6 time(s), 6 unchanged)\\n"
                            "  (storage mirror, the deployment's own files: 312 cache (4.6 MB), 77 site (0.9 MB); "
                            "the deployment asked 77 time(s), 0 unchanged)\\n")
    assert " said=0 " in line and judged == "HELD", line


def test_a_flow_that_said_its_checks_passes_and_its_words_are_kept():
    line, judged = _battery("  ok    the page opened\\nio flow: 1 of 1 checks pass\\n")
    assert re.match(r"^io exit=0 fails=0 \d+s said=2 :: io flow: 1 of 1 checks pass$", line), line
    assert judged == "PASSED", line
    line, judged = _battery("  FAIL the page\\n", 1)
    assert re.match(r"^io exit=1 fails=1 \d+s said=1 :: ", line) and judged == "HELD", line


# --- G1: suite_ran.sh reads the named runner's own line --------------------------------------

MINITEST_CUT = ("tests/test_a.py ..\n\n2 passed in 0.1s  (tools/minitest.py, not pytest)\n"
                "tests/test_b.py .\n")
MINITEST_WHOLE = MINITEST_CUT + "\n1 passed in 0.1s  (tools/minitest.py, not pytest)\n" \
    "3 passed in 0.3s over 2 files  (tools/minitest.py, not pytest)\n"
PYTEST_Q = "..F                                                                      [100%]\n" \
    "FAILED tests/test_a.py::test_x - assert 0\n1 failed, 2 passed in 0.03s\n"


def _ran(text: str, *args: str) -> int:
    return subprocess.run(["bash", str(ROOT / "tools/release/suite_ran.sh"), "/dev/stdin", *args],
                          input=text, capture_output=True, text=True, timeout=30).returncode


def test_suite_ran_reads_the_runner_the_gate_names():
    assert _ran(MINITEST_WHOLE, "2", "minitest") == 0
    assert _ran(MINITEST_WHOLE, "3", "minitest") == 2          # not over every file
    assert _ran(MINITEST_CUT, "2", "minitest") == 2            # a file's own line is not the run's
    assert _ran(MINITEST_CUT, "2") == 2
    assert _ran(MINITEST_CUT, "2", "pytest") == 2
    assert _ran(PYTEST_Q, "2", "pytest") == 0                  # failed tests ran: the exit says failed
    assert _ran(PYTEST_Q, "2", "minitest") == 2                # not the runner the gate ran
    assert _ran(MINITEST_WHOLE, "2", "pytest") == 2
    assert _ran("2 passed in 125.32s (0:02:05)\n", "", "pytest") == 0
    assert _ran("=========== 2 passed in 0.01s ===========\n", "", "pytest") == 0
    assert _ran("no tests ran in 0.01s\n", "", "pytest") == 2
    assert _ran("3 deselected in 0.01s\n", "", "pytest") == 2
    assert _ran(PYTEST_Q + "Traceback (most recent call last):\n", "", "pytest") == 2  # not its last line
    assert _ran("4 passed in 0.2s  (tools/minitest.py, not pytest)\n", "1", "minitest") == 0
    assert _ran(MINITEST_WHOLE, "2", "nose") == 2


# --- G2: probe.sh's measures ----------------------------------------------------------------

def test_each_measure_probe_sh_waives_is_a_probe_the_suite_names():
    text = (ROOT / "tools/probe.sh").read_text()
    names = re.search(r'measures="([^"]*)"', text).group(1).split()  # type: ignore[union-attr]
    assert names and len(names) == len(set(names)), names
    listed = set()
    for f in ("out.txt", "headless.txt", "windowed.txt"):
        for raw in (ROOT / "tools/suite" / f).read_text().splitlines():
            word = raw.split("#")[0].split()
            if word:
                listed.add(word[0].split(":")[0].removesuffix("_probe"))
    for n in names:
        assert (ROOT / f"src/dev/{n}_probe.gd").exists(), n
        assert n in listed, n


def test_a_check_out_txt_lists_that_said_its_check_still_passes():
    with tempfile.TemporaryDirectory() as t:
        r = Path(t) / "repo"
        r.mkdir()
        _copy(r, "tools/probe.sh", "tools/probe_watch.py", "tools/release/queue_wrap.sh", "tools/suite/out.txt",
              "src/dev/connector_probe.gd")
        _write(r, "tools/fresh_import.sh", "#!/bin/bash\nexit 0\n", 0o755)
        _write(r, "tools/suite/headless.txt", "")
        _write(r, "tools/suite/windowed.txt", "")
        env = _env(Path(t), "godot")
        out = subprocess.run(["bash", str(r / "tools/probe.sh"), "connector"], cwd=r, capture_output=True, text=True,
                             env={**env, "FAKE_OUT": "  ok    the relay answers\\n"}, timeout=120,
                             stdin=subprocess.DEVNULL)
        assert out.returncode == 0, out.stdout


# --- G3: parse_gate.sh and a deleted class named, not called -----------------------------------

# The gate's reader (tools/release/parse_all.gd -- LIST) as Godot runs it: a script that names
# Foo with src/foo.gd gone does not parse, at its file and line; every other one does.
GODOT_PARSE = """#!/bin/bash
case " $* " in *" --script tools/release/parse_all.gd -- "*) ;; *) exit 0 ;; esac
for a in "$@"; do list=$a; done
n=0; good=0
while read -r f; do
  n=$((n + 1))
  line=$(grep -n -m1 'Foo' "$f" | cut -d: -f1)
  if [ -n "$line" ] && ! [ -f src/foo.gd ]; then
    echo "$f:$line: Parse Error: Identifier \\"Foo\\" not declared in the current scope."
  else
    echo "parsed $f"; good=$((good + 1))
  fi
done < "$list"
echo "parse_all: $good of $n scripts parse in 0.1 s"
[ "$good" = "$n" ]
"""


def _parse_yard(t: Path, user: str) -> tuple[Path, dict]:
    r = t / "repo"
    r.mkdir()
    _copy(r, "tools/release/parse_gate.sh", "tools/release/parse_all.gd", "tools/callcheck.py")
    _write(r, "tools/fresh_import.sh", "#!/bin/bash\nexit 0\n", 0o755)
    _write(r, "src/foo.gd", "class_name Foo\nextends RefCounted\nfunc bar() -> int:\n\treturn 1\n")
    _write(r, "src/other.gd", "extends Node\n")
    _write(r, "src/user.gd", user)
    _git(r, "init", "-q")
    _git(r, "add", "-A")
    _git(r, "commit", "-qm", "one")
    env = _env(t)
    (t / "path/godot").write_text(GODOT_PARSE)
    (t / "path/godot").chmod(0o755)
    # callcheck reads the engine's classes from the godot on PATH, cached by that binary: the real
    # engine's (from its own cache, or one dump) is put in the yard under the stand-in's key, so no
    # engine runs in the yard.
    spec = importlib.util.spec_from_file_location("callcheck_f3", ROOT / "tools/callcheck.py")
    assert spec is not None and spec.loader is not None
    cc = importlib.util.module_from_spec(spec)
    import json
    import sys
    sys.modules[spec.name] = cc  # its dataclasses look their module up by name
    spec.loader.exec_module(cc)
    cache = t / "home/.cache/brickworks-callcheck"
    cache.mkdir(parents=True)
    (cache / f"api{cc.API_FORMAT}-{cc._godot_key(str(t / 'path/godot'))}.json").write_text(json.dumps(cc.load_api()))
    return r, env


def test_a_deleted_class_that_a_script_only_names_is_parsed_there():
    with tempfile.TemporaryDirectory() as t:
        r, env = _parse_yard(Path(t), "extends Node\nvar f = Foo.new()\n")
        _git(r, "rm", "-q", "src/foo.gd")
        _git(r, "commit", "-qm", "Foo taken out; user.gd still makes one")
        out = subprocess.run(["bash", str(r / "tools/release/parse_gate.sh"), str(r), "HEAD^1"], cwd=r, env=env,
                             capture_output=True, text=True, timeout=120, stdin=subprocess.DEVNULL)
        assert out.returncode == 3 and "src/user.gd:2: Parse Error" in out.stdout, out.stdout


def test_a_deleted_script_nobody_names_passes_and_says_so():
    with tempfile.TemporaryDirectory() as t:
        r, env = _parse_yard(Path(t), "extends Node\n")
        _git(r, "rm", "-q", "src/other.gd")
        _git(r, "commit", "-qm", "other.gd taken out")
        out = subprocess.run(["bash", str(r / "tools/release/parse_gate.sh"), str(r), "HEAD^1"], cwd=r, env=env,
                             capture_output=True, text=True, timeout=120, stdin=subprocess.DEVNULL)
        assert out.returncode == 0 and "1 GDScript files deleted" in out.stdout, out.stdout


# --- G4: ci_gate.sh finds shellcheck where it is put ---------------------------------------------

def test_ci_gate_finds_shellcheck_in_local_bin_off_path():
    with tempfile.TemporaryDirectory() as t:
        r = Path(t) / "repo"
        r.mkdir()
        _copy(r, "tools/release/ci_gate.sh", "tools/release/queue_wrap.sh", "tools/release/suite_ran.sh",
              "tools/minitest.py", "tools/failures.awk")
        _write(r, "tools/release.py", "print('one version')\n")
        _write(r, "tools/viewer/build.mjs", "process.exit(0)\n")
        _write(r, "tests/test_one.py", "def test_a():\n    assert True\n")
        _write(r, "tests/test_two.py", "def test_b():\n    assert True\n")
        env = _env(Path(t))
        for d in ("three", "esbuild"):
            (Path(t) / "deps/node_modules" / d).mkdir(parents=True)
        _write(Path(t), "home/.local/bin/shellcheck", "#!/bin/bash\necho linted >> \"$HOME/linted\"\n", 0o755)
        path = ":".join(p for p in env["PATH"].split(":") if p and not p.endswith("/.local/bin"))
        out = subprocess.run(["bash", str(r / "tools/release/ci_gate.sh"), str(r)], cwd=r, capture_output=True,
                             text=True, env={**env, "PATH": path, "VIEWER_DEPS": str(Path(t) / "deps")}, timeout=300,
                             stdin=subprocess.DEVNULL)
        last = out.stdout.strip().splitlines()[-1]
        assert out.returncode == 0 and last.startswith("ci gate: every part ran (version, python, shellcheck, viewer)"), \
            out.stdout
        assert (Path(t) / "home/linted").exists()
