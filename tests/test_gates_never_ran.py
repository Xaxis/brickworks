"""Every merge and release gate passes only on a mark that its check ran to its end.

On 2026-11-30 heavy gave merge_ready's Python suite no slot in 10800 s: heavy
exits 2 and says "heavy: no slot within ..." on stderr. The gate read the log
for FAIL lines, found none, and pushed four merges untested. Its siblings did
the same: parse_gate.sh kept only stdout, so a parse check that never ran said
"N GDScript files parse"; probe.sh passed a probe that quit 0 having checked
nothing; ci_gate.sh's exit 0 needed no verdict; the train read a probe's answer
file that its killed run never wrote as the probe before's.

Each test runs the real script in a yard of its own with a stand-in heavy (and
godot) on PATH: one that gives no slot as heavy does, one killed, one whose job
crashes, one that ran nothing, and one green run, which must still pass. None
loads the real queue.
"""

from __future__ import annotations

import os
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# heavy's own words and exit when it gives no slot (claude-core bin/heavy). A job
# it runs has BOX_HEAVY_HELD set, as heavy's own does: ci_gate.sh runs itself
# again under heavy only without it.
HEAVY = """#!/bin/bash
export BOX_HEAVY_HELD=stand-in
case "${FAKE_HEAVY:-run}" in
  noslot) echo "heavy: no slot within 10800 s (brickworks)" >&2; exit 2 ;;
  killed) exit 143 ;;
  signal) "$@" >/dev/null 2>&1; exit 241 ;;
esac
exec "$@"
"""

# godot as the gates call it: FAKE_GODOT_OUT printed, FAKE_GODOT_CODE its exit. As the parse
# gate's reader (tools/release/parse_all.gd -- LIST) with nothing else to say, it says what
# the reader says of a clean list: each script parsed, then its last line.
GODOT = """#!/bin/bash
[ -n "${FAKE_GODOT_LOG:-}" ] && echo "$*" >> "$FAKE_GODOT_LOG"
printf '%b' "${FAKE_GODOT_OUT:-}"
case " $* " in *" --script tools/release/parse_all.gd -- "*)
  if [ -z "${FAKE_GODOT_OUT:-}" ]; then
    for a in "$@"; do list=$a; done
    n=0; while read -r f; do echo "parsed $f"; n=$((n + 1)); done < "$list"
    echo "parse_all: $n of $n scripts parse in 0.1 s"
  fi ;;
esac
exit "${FAKE_GODOT_CODE:-0}"
"""


def _bin(tmp: Path) -> dict:
    home = tmp / "home"
    core = home / ".claude/claude-core/bin"
    core.mkdir(parents=True)
    for name, text in (("heavy", HEAVY), ("gpu", HEAVY)):
        (core / name).write_text(text)
        (core / name).chmod(0o755)
    path = tmp / "path"
    path.mkdir()
    (path / "godot").write_text(GODOT)
    (path / "godot").chmod(0o755)
    return {**os.environ, "HOME": str(home), "PATH": f"{path}:{os.environ['PATH']}",
            "ALLOW_QUEUE_TIMEOUT": "1", "BOX_HEAVY_HELD": "", "TMPDIR": str(tmp)}


def _copy(r: Path, *files: str) -> None:
    for f in files:
        if not (ROOT / f).exists():
            continue  # a helper a gate before failopen had not (suite_ran.sh)
        (r / f).parent.mkdir(parents=True, exist_ok=True)
        (r / f).write_text((ROOT / f).read_text())
        (r / f).chmod(0o755)


def _git(r: Path, *args: str) -> None:
    subprocess.run(["git", "-C", str(r), "-c", "user.name=t", "-c", "user.email=t@t", *args],
                   check=True, capture_output=True)


def _run(cmd: list[str], env: dict, cwd: Path, **more) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, env={**env, **more}, cwd=cwd, capture_output=True, text=True,
                          timeout=60, stdin=subprocess.DEVNULL)


# --- parse_gate.sh -----------------------------------------------------------

def _parse_yard(tmp: Path) -> tuple[Path, dict]:
    r = tmp / "repo"
    r.mkdir()
    _copy(r, "tools/release/parse_gate.sh", "tools/release/parse_all.gd")
    (r / "tools/fresh_import.sh").write_text("#!/bin/bash\nexit 0\n")
    (r / "tools/fresh_import.sh").chmod(0o755)
    (r / "a.gd").write_text("extends Node\n")
    _git(r, "init", "-q")
    _git(r, "add", "-A")
    _git(r, "commit", "-qm", "one")
    (r / "a.gd").write_text("extends Node\nvar x := 1\n")
    (r / "b.gd").write_text("extends Node\n")
    _git(r, "add", "-A")
    _git(r, "commit", "-qm", "two")
    return r, _bin(tmp)


def _gate(r: Path, env: dict, **more) -> subprocess.CompletedProcess:
    return _run(["bash", str(r / "tools/release/parse_gate.sh"), str(r), "HEAD^1"], env, r, **more)


def test_a_parse_gate_heavy_gave_no_slot_never_ran_and_fails():
    """11-30: OUT=$(heavy ...) kept stdout alone; heavy's "no slot" is on stderr, and the gate
    said "2 GDScript files parse" with nothing parsed."""
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _parse_yard(Path(t))
        out = _gate(r, env, FAKE_HEAVY="noslot")
        assert out.returncode == 2, out.stdout + out.stderr
        assert "NEVER RAN" in out.stdout and "heavy: no slot within" in out.stdout, out.stdout
        assert "files parse" not in out.stdout


def test_a_parse_gate_whose_godot_was_killed_or_crashed_never_ran_to_its_end():
    """godot's exit was lost through `| grep`: a check killed at its timeout (124) or crashed
    (139) printed no Parse Error, so it passed."""
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _parse_yard(Path(t))
        for code in ("124", "139"):
            out = _gate(r, env, FAKE_GODOT_CODE=code)
            assert out.returncode == 2, out.stdout
            assert "NEVER RAN" in out.stdout and f"exit {code}" in out.stdout, out.stdout
            assert "files parse" not in out.stdout
        # Killed while it ran (heavy passes the job's death on as 256 minus the signal).
        out = _gate(r, env, FAKE_HEAVY="signal")
        assert out.returncode == 2 and "NEVER RAN" in out.stdout, out.stdout


def test_a_parse_gate_still_fails_a_parse_error_and_passes_a_clean_run():
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _parse_yard(Path(t))
        out = _gate(r, env, FAKE_GODOT_OUT="SCRIPT ERROR: Parse Error: Expected end of statement.\\n",
                    FAKE_GODOT_CODE="1")
        assert out.returncode == 3 and "PARSE ERRORS" in out.stdout, out.stdout
        out = _gate(r, env, FAKE_GODOT_LOG=str(Path(t) / "godot.log"))
        assert out.returncode == 0, out.stdout + out.stderr
        assert "2 GDScript files parse (one Godot, 0.1 s)" in out.stdout, out.stdout
        # Both read by one Godot, not a whole start each (an hour of rel-m410, 2026-12-09).
        runs = (Path(t) / "godot.log").read_text().splitlines()
        assert len(runs) == 1 and "--script tools/release/parse_all.gd --" in runs[0], runs


def test_a_parse_gate_whose_reader_stopped_short_never_ran_to_its_end():
    """Every script parsed but no last line (killed after the last file, before it said so),
    or a last line with a script missing: neither is a pass."""
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _parse_yard(Path(t))
        out = _gate(r, env, FAKE_GODOT_OUT="parsed a.gd\\nparsed b.gd\\n")
        assert out.returncode == 2 and "NEVER RAN" in out.stdout, out.stdout
        out = _gate(r, env, FAKE_GODOT_OUT="parsed a.gd\\nparse_all: 1 of 1 scripts parse in 0.1 s\\n")
        assert out.returncode == 2 and "1 of 2 GDScript files checked" in out.stdout, out.stdout


def test_a_script_godot_holds_not_valid_fails_as_a_fault_in_the_code():
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _parse_yard(Path(t))
        out = _gate(r, env, FAKE_GODOT_CODE="1", FAKE_GODOT_OUT=(
            "parsed a.gd\\nnot parsed b.gd: Godot holds it not valid, and said no error\\n"
            "parse_all: 1 of 2 scripts parse in 0.1 s\\n"))
        assert out.returncode == 3 and "not parsed b.gd" in out.stdout, out.stdout


# --- probe.sh ----------------------------------------------------------------

def _probe_yard(tmp: Path) -> tuple[Path, dict]:
    r = tmp / "repo"
    r.mkdir()
    _copy(r, "tools/probe.sh", "tools/probe_watch.py", "tools/release/queue_wrap.sh")
    (r / "tools/fresh_import.sh").write_text("#!/bin/bash\nexit 0\n")
    (r / "tools/fresh_import.sh").chmod(0o755)
    (r / "tools/suite").mkdir()
    (r / "tools/suite/headless.txt").write_text("thing\n")
    (r / "tools/suite/windowed.txt").write_text("")
    (r / "src/dev").mkdir(parents=True)
    (r / "src/dev/thing_probe.gd").write_text(
        "## godot --headless --path . --script src/dev/thing_probe.gd\nextends SceneTree\n")
    return r, _bin(tmp)


def _probe(r: Path, env: dict, **more) -> subprocess.CompletedProcess:
    return _run(["bash", str(r / "tools/probe.sh"), "thing"], env, r, **more)


def test_a_probe_heavy_gave_no_slot_says_it_never_ran():
    """Its exit was 2 already, and the train wrote "exit=2 FAIL=0": now its words say it never
    began, apart from a probe that failed."""
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _probe_yard(Path(t))
        out = _probe(r, env, FAKE_HEAVY="noslot")
        assert out.returncode == 2, out.stdout
        assert "thing_probe NEVER RAN (heavy: no slot within" in out.stdout, out.stdout


def test_a_probe_killed_or_timed_out_says_it_never_ran_to_its_end():
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _probe_yard(Path(t))
        out = _probe(r, env, FAKE_HEAVY="signal", FAKE_GODOT_OUT="  ok    one\\n")
        assert out.returncode == 241 and "NEVER RAN to its end: ended by signal 15" in out.stdout, out.stdout
        out = _probe(r, env, FAKE_GODOT_CODE="124", PROBE_TIMEOUT="30")
        assert out.returncode == 124 and "NEVER RAN to its end: PROBE_TIMEOUT (30 s)" in out.stdout, out.stdout


def test_a_probe_that_exits_0_having_checked_nothing_fails():
    """A probe that quit 0 before its first check printed no FAIL line, and every gate read it
    as passed."""
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _probe_yard(Path(t))
        out = _probe(r, env, FAKE_GODOT_OUT="Godot Engine v4.7.2.stable\\n")
        assert out.returncode == 4, out.stdout
        assert "no check's result" in out.stdout, out.stdout


def test_a_probe_with_a_digit_in_its_name_that_skipped_itself_fails():
    """pages3 prints "pages3 probe: SKIPPED, vendor/omr is not in this checkout" and quits 0;
    the SKIPPED rule's [a-z_ ] had no digits."""
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _probe_yard(Path(t))
        out = _probe(r, env, FAKE_GODOT_OUT="pages3 probe: SKIPPED, vendor/omr is not in this checkout\\n")
        assert out.returncode == 3, out.stdout


def test_a_probe_that_ran_its_checks_passes_whatever_way_it_counts_them():
    """Each way a green release or nightly probe said it ran (16,016 runs to 11-30), as it said it:
    a summary beside its checks' lines, never the summary alone (forev F2)."""
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _probe_yard(Path(t))
        for said in ("  ok    the bar holds\\n",
                     "ok: a catalogue.bin of another format is refused\\ncatalogue_columns: PASS\\n",
                     "PASS a 1 x 1 plate is held\\n", "25 of 25 checks pass\\n",
                     "SUBMENU ok    Open recent opens\\nSUBMENU 0 failed\\n",
                     "RESULT  6 kept parts read back\\nMADE SECOND DONE: 0 finding lines\\n",
                     "  ok   es: each of the 29 reads in the language\\nwhatsthis probe: all checks passed\\n",
                     "pass cancelled, it answers so, once\\nall passed\\n",
                     "\\n355 cases over 20 parts\\ngrabseat: passed\\n",
                     "read back 6 bricks\\nround trip is lossless\\n"):
            out = _probe(r, env, FAKE_GODOT_OUT=said)
            assert out.returncode == 0, said + out.stdout


# --- ci_gate.sh --------------------------------------------------------------

def _ci_yard(tmp: Path, test: str = "def test_a():\n    assert True\n") -> tuple[Path, dict]:
    r = tmp / "repo"
    r.mkdir()
    _copy(r, "tools/release/ci_gate.sh", "tools/release/queue_wrap.sh", "tools/release/suite_ran.sh",
          "tools/minitest.py", "tools/failures.awk")
    (r / "tools/release.py").write_text("import sys\nprint('one version')\n")
    (r / "tools/ok.sh").write_text("#!/bin/bash\necho ok\n")
    (r / "tools/viewer").mkdir()
    (r / "tools/viewer/build.mjs").write_text("process.exit(0)\n")
    (r / "tests").mkdir()
    (r / "tests/test_one.py").write_text(test)
    (r / "tests/test_two.py").write_text("def test_b():\n    assert True\n")
    env = _bin(tmp)
    deps = tmp / "deps/node_modules"
    for d in ("three", "esbuild"):
        (deps / d).mkdir(parents=True)
    env["VIEWER_DEPS"] = str(tmp / "deps")
    return r, env


def _ci(r: Path, env: dict, **more) -> subprocess.CompletedProcess:
    return _run(["bash", str(r / "tools/release/ci_gate.sh"), str(r)], env, r, **more)


def test_a_ci_gate_heavy_gave_no_slot_never_ran_and_says_so():
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _ci_yard(Path(t))
        out = _ci(r, env, FAKE_HEAVY="noslot")
        assert out.returncode == 2, out.stdout
        assert "ci gate: NEVER RAN (heavy: no slot within" in out.stdout, out.stdout


def test_a_ci_gate_whose_suite_exits_0_with_no_verdict_fails():
    """An exit 0 with no "N passed ... over M files" ran nothing the gate saw."""
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _ci_yard(Path(t))
        (r / "tools/minitest.py").write_text("print('nothing')\n")
        out = _ci(r, env, PATH=env["PATH"].replace(str(Path(t) / "path") + ":", ""))
        assert out.returncode != 0, out.stdout
        assert "python the Python suite NEVER RAN to its end" in out.stdout, out.stdout


def test_a_ci_gate_that_ran_every_part_says_so_last_and_passes():
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r, env = _ci_yard(Path(t))
        out = _ci(r, env)
        assert out.returncode == 0, out.stdout + out.stderr
        assert "ci gate: python ok, 2 passed" in out.stdout, out.stdout
        assert out.stdout.strip().splitlines()[-1].startswith("ci gate: every part ran"), out.stdout


# --- suite_ran.sh (merge_unit, and the lead's merge_ready and batch_gates) ---

def test_a_suite_is_judged_by_the_whole_runs_verdict_alone():
    """A file's own "N passed" line is not the run's: a run killed after some files has them."""
    def judge(text: str, *files: str) -> subprocess.CompletedProcess:
        return subprocess.run(["bash", str(ROOT / "tools/release/suite_ran.sh"), "/dev/stdin", *files],
                              input=text, capture_output=True, text=True, timeout=30)
    out = judge("heavy: no slot within 10800 s (brickworks)\n")
    assert out.returncode == 2 and "NEVER RAN to its end: heavy: no slot within" in out.stdout
    out = judge("tests/test_a.py ..\n2 passed in 0.1s  (tools/minitest.py, not pytest)\nTerminated\n")
    assert out.returncode == 2, out.stdout
    out = judge("")
    assert out.returncode == 2 and "empty" in out.stdout
    out = judge("4 passed, 1 FAILED in 2.0s over 3 files  (tools/minitest.py, not pytest)\n", "3")
    assert out.returncode == 0 and "over 3 files" in out.stdout
    out = judge("4 passed in 2.0s over 2 files  (tools/minitest.py, not pytest)\n", "3")
    assert out.returncode == 2, out.stdout


# --- the tool list (merge_unit, merge_finish, the lead's batch_gates) ---------

def test_a_tool_list_heavy_gave_no_slot_never_ran_and_says_so():
    """`heavy godot mcp_sync_probe.gd -- --write | grep` kept grep's exit: a probe with no slot wrote
    no tools/mcp_tools.json, said nothing, and the merge went on with the old list."""
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        r = Path(t) / "repo"
        r.mkdir()
        _copy(r, "tools/release/tool_list.sh", "tools/probe_watch.py")
        env = _bin(Path(t))
        out = _run(["bash", str(r / "tools/release/tool_list.sh")], env, r, FAKE_HEAVY="noslot")
        assert out.returncode == 2, out.stdout + out.stderr
        assert "tool list: NEVER RAN to its end" in out.stdout and "heavy: no slot within" in out.stdout
        out = _run(["bash", str(r / "tools/release/tool_list.sh")], env, r, FAKE_GODOT_CODE="139")
        assert out.returncode == 2 and "NEVER RAN" in out.stdout, out.stdout
        # Ran to its end, as the probe says it (src/dev/mcp_sync_probe.gd).
        out = _run(["bash", str(r / "tools/release/tool_list.sh")], env, r,
                   FAKE_GODOT_OUT="  ok    every tool\\nthe MCP is in step with the app\\n")
        assert out.returncode == 0, out.stdout


# --- a battery's lines: preview_lib's passed() and lean.py's proofs -----------

def test_a_check_that_counted_a_fail_line_never_passes_whatever_its_exit():
    """passed() and lean.py read "NAME exit=0 fails=2" as a pass, and lean.py kept it as proof a
    later train skipped the check by. None of 5,423 real exit=0 lines had fails above 0 (11-30)."""
    import tempfile
    lib = (ROOT / "tools/release/preview_lib.sh").read_text()
    fn = ""
    for name in ("passed", "line_passed"):  # passed() reads each line with line_passed (failopen3)
        start = lib.index(f"\n{name}() {{") + 1
        fn += lib[start:lib.index("\n}\n", start) + 3]
    with tempfile.TemporaryDirectory() as t:
        out = Path(t) / "pv.out"
        def judge(text: str) -> int:
            out.write_text(text)
            return subprocess.run(["bash", "-c", fn + '\npassed "$1" 1', "_", str(out)],
                                  capture_output=True, text=True, timeout=30).returncode
        assert judge("keys exit=0 fails=0 12 s\n") == 0
        assert judge("keys exit=0 fails=2 12 s\n") == 1
        assert judge("keys exit=1 fails=0 12 s\n") == 1
        import importlib.util
        spec = importlib.util.spec_from_file_location("lean_for_test", ROOT / "tools/release/lean.py")
        assert spec is not None and spec.loader is not None
        lean = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(lean)
        out.write_text("keys exit=0 fails=2 12 s\nsite exit=0 fails=0 3 s\nio exit=0 5 s\n")
        assert sorted(lean.passed_in([out])) == ["io", "site"]


# --- train.sh's probe answers --------------------------------------------------

def _train_fns() -> str:
    """train.sh's probe_one, probe_read, probe_words and probe_ok, as written there."""
    text = (ROOT / "tools/release/train.sh").read_text()
    out = []
    for name in ("probe_one", "probe_read", "probe_words", "probe_ok"):
        start = text.index(f"\n{name}() {{") + 1
        end = text.index("\n}\n", start) + 3 if not text[start:].startswith(f"{name}() {{ [") \
            else text.index("\n", start) + 1
        out.append(text[start:end])
    return "\n".join(out)


def test_a_probe_whose_run_wrote_no_answer_never_passes_as_the_one_before():
    """read of a missing answer kept code and fails from the probe read before it, "0 0", and a
    probe whose run was killed before it wrote one passed with no rerun."""
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        ro = Path(t)
        (ro / "T_probe_good.exit").write_text("0 0\n")
        script = _train_fns() + """
RO=$1; TAG=T
probe_read good; echo "good $code $fails"
probe_read gone; echo "gone $code $fails"
probe_ok "$code" "$fails" && echo "gone PASSED" || echo "gone held$(probe_words gone "$code")"
"""
        out = subprocess.run(["bash", "-c", script, "_", str(ro)], capture_output=True, text=True, timeout=30)
        assert "good 0 0" in out.stdout, out.stdout + out.stderr
        # A missing answer is one FAIL, never "FAIL=0" (guards, 12-07).
        assert "gone none 1" in out.stdout, out.stdout
        assert "gone held (it wrote no answer: it NEVER RAN to its end)" in out.stdout, out.stdout


def test_a_probes_old_answer_is_gone_before_it_runs_again():
    import tempfile
    with tempfile.TemporaryDirectory() as t:
        ro = Path(t)
        w = ro / "w"
        (w / "tools").mkdir(parents=True)
        # A run killed before it answered: probe.sh never returns here.
        (w / "tools/probe.sh").write_text("kill -9 $PPID\n")
        (ro / "T_probe_p.exit").write_text("0 0\n")
        script = _train_fns() + """
RO=$1; TAG=T; W=$2
( probe_one p )
[ -e "$RO/T_probe_p.exit" ] && echo "answer: $(cat "$RO/T_probe_p.exit")" || echo "no answer"
"""
        out = subprocess.run(["bash", "-c", script, "_", str(ro), str(w)], capture_output=True, text=True,
                             timeout=30)
        assert "no answer" in out.stdout, out.stdout + out.stderr


# --- check.sh's reading of a probe's output ----------------------------------

def test_check_sh_never_reads_an_error_through_echo_into_grep_q():
    """Under pipefail `echo "$output" | grep -q` stops at grep's first match, echo dies of
    SIGPIPE past the pipe's 64 KB, and the pipe says 141: a SCRIPT ERROR in a long output read as
    none, and the probe as ok."""
    text = (ROOT / "tools/check.sh").read_text()
    assert "set -uo pipefail" in text
    assert 'echo "$output" | grep -q' not in text and 'echo "$parse" | grep -q' not in text
    # The rule itself, as check.sh reads it now.
    big = "SCRIPT ERROR: x\n" + ("a" * 99 + "\n") * 3000
    probe = subprocess.run(["bash", "-c", 'set -o pipefail; output=$(cat); '
                            'if grep -qE "SCRIPT ERROR" <<< "$output"; then echo caught; else echo missed; fi'],
                           input=big, capture_output=True, text=True, timeout=30)
    assert probe.stdout.strip() == "caught"
