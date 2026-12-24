"""tools/probe_watch.py ends a probe that can no longer end on its own, and is the probe otherwise.

rel-m373's surface_probe printed "SCRIPT ERROR: Invalid access to property or key 'verdict' on a
base object of type 'Nil'" inside an awaited coroutine and then nothing for 7 h 20 min at 0.5% CPU,
holding heavy's solo slot while 24 to 43 brickworks jobs waited (12-03): a GDScript error ends its
function, not Godot. Each test runs the real watchdog round a small bash stand-in for Godot, with
its bounds in seconds; tools/probe.sh's words are proved in a yard with a stand-in heavy and godot.
"""

from __future__ import annotations

import os
import re
import signal
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WATCH = ROOT / "tools/probe_watch.py"
ENDED = "so the watchdog (tools/probe_watch.py) ended it"


def _watch(script: str, *opts: str, timeout: float = 30) -> tuple[subprocess.CompletedProcess, float]:
    began = time.monotonic()
    out = subprocess.run([sys.executable, "-I", str(WATCH), "--label", "probe.sh: thing_probe", *opts,
                          "--", "bash", "-c", script], capture_output=True, timeout=timeout,
                         stdin=subprocess.DEVNULL)
    return out, time.monotonic() - began


def _alive(pid: int) -> bool:
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    # A zombie is gone but for its parent's wait, and a process reaped between the kill above and this
    # read has no stat left to read.
    try:
        stat = Path("/proc/%d/stat" % pid).read_text()
    except OSError:
        return False
    return stat.rsplit(")", 1)[1].split()[0] != "Z"


def _gone(pid: int, seconds: float = 15.0) -> bool:
    """Whether [pid] is gone within [seconds]: a signalled process dies a moment after its
    sender returns, and later on a loaded box (rel-m488's merge suite at load ~70, 12-16)."""
    end = time.monotonic() + seconds
    while _alive(pid):
        if time.monotonic() > end:
            return False
        time.sleep(0.1)
    return True


# Python on Windows, as far as an import can tell: what it lacks of a POSIX
# system's, made so here before tools/release.py is imported. Its signal
# module has these signals and no other; ctypes.CDLL(None) raises as
# 0.20.0's Windows job saw ("argument of type 'NoneType' is not iterable");
# fcntl, termios, resource, pwd and grp are not there to import; and
# sys.platform says win32. os.name stays: pathlib makes its paths by it, and
# no Linux can make a Windows one.
AS_WINDOWS = """
import base64, concurrent.futures, ctypes, datetime, hashlib, json, lzma, mmap, os, pathlib, plistlib, re
import select, shutil, signal, socket, stat, struct, subprocess, sys, tarfile, tempfile, time, typing
import urllib.request, zipfile, zlib
for name in [n for n in dir(signal) if n.startswith("SIG") and not n.startswith("SIG_")]:
    if name not in ("SIGABRT", "SIGFPE", "SIGILL", "SIGINT", "SIGSEGV", "SIGTERM", "SIGBREAK"):
        delattr(signal, name)
def refused(name, *a, **k):
    if name is None:
        raise TypeError("argument of type 'NoneType' is not iterable")
    raise OSError("no such library on Windows: %%s" %% name)
ctypes.CDLL = refused
for posix_only in ("fcntl", "termios", "resource", "pwd", "grp"):
    sys.modules[posix_only] = None
sys.platform = "win32"
sys.path.insert(0, %r)
import release
print("imported release.py, libc loaded:", release.probe_watch._LIBC is not None, "ASKED", release.probe_watch.ASKED)
"""


def test_release_py_imports_on_windows():
    # release.yml runs tools/release.py smoke on a real Windows. 0.20.0's
    # Windows job stopped before any smoke, at the import: probe_watch loaded
    # the C library by None, and the line after it names SIGHUP, which Windows
    # has not. With either back, this fails here, on Linux.
    out = subprocess.run([sys.executable, "-I", "-c", AS_WINDOWS % str(ROOT / "tools")], capture_output=True,
                         text=True, timeout=60, cwd=ROOT)
    assert out.returncode == 0 and "imported release.py, libc loaded: False" in out.stdout, out.stdout + out.stderr
    assert "SIGHUP" not in out.stdout and "SIGTERM" in out.stdout, out.stdout


def test_a_run_that_ends_on_its_own_is_passed_through_byte_for_byte():
    """Output and errors each where the caller keeps them, no line added, the exit its own: a
    Python tool that reads Godot's output for its answer (capture_output) reads no error in it."""
    out, _ = _watch("printf 'a\\n'; printf 'b\\n' >&2; printf 'c'; exit 3")
    assert out.returncode == 3
    assert out.stdout == b"a\nc"
    assert out.stderr == b"b\n"


def test_output_and_errors_joined_by_the_caller_keep_their_order():
    """probe.sh's 2>&1 and a tool's stderr=STDOUT: one log, in the order written."""
    script = "for i in 1 2 3 4 5; do printf \"o$i\\n\"; sleep 0.05; printf \"e$i\\n\" >&2; sleep 0.05; done; exit 4"
    done = subprocess.run([sys.executable, "-I", str(WATCH), "--", "bash", "-c", script],
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=30, stdin=subprocess.DEVNULL)
    assert done.returncode == 4
    assert done.stdout == b"".join(b"o%d\ne%d\n" % (i, i) for i in range(1, 6))


def test_a_script_error_on_the_error_stream_alone_is_heard():
    """Godot prints SCRIPT ERROR on stderr: with the streams apart it still starts the grace."""
    out, took = _watch("echo 'running'; echo 'SCRIPT ERROR: x' >&2; sleep 300", "--grace", "2", "--silence", "60")
    assert out.returncode == 1, out
    assert out.stderr == b"SCRIPT ERROR: x\n"
    assert out.stdout.decode().splitlines()[-1].endswith(ENDED + ": failed")
    assert 2 <= took < 2 + 10 + 5


def test_a_python_tool_puts_the_watchdog_just_before_godot():
    """command() is what the tools put before `godot`: this watchdog, its label and bounds."""
    sys.path.insert(0, str(ROOT / "tools"))
    import probe_watch
    words = probe_watch.command("steps_score.py: shard 2", grace=900, silence=3000)
    assert words == [sys.executable, "-I", str(WATCH), "--label", "steps_score.py: shard 2",
                     "--grace", "900", "--silence", "3000", "--"]
    done = subprocess.run(words + ["bash", "-c", "echo hi"], capture_output=True, timeout=30)
    assert done.stdout == b"hi\n" and done.returncode == 0
    said = "x\nsteps_score.py: shard 2 NEVER RAN to its end: it printed nothing for 50 min, " + ENDED + "\n"
    assert probe_watch.verdict(said) == said.splitlines()[1]
    assert probe_watch.verdict("x\ny\n") == ""


# Tools that name godot and do not run it under the watchdog, and why
# (the measures: bench/results/probewatch2-2026-12-03/FINDINGS.txt).
NOT_WATCHED = {
    "tools/bench/busy_tab.py": "an app a check drives over --mcp; its socket and wait timeouts bound it",
    "tools/bench/claudelink.py": "an app a session drives over --mcp; its quiet is the session's",
    "tools/bench/leased_shots_check.py": "an app a check drives over --mcp; 600 s to listen, then killed",
    "tools/design_ladder.py": "an app asked over --mcp under timeout 600, then killed",
    "tools/mcp_check.py": "apps a check drives over --mcp; its socket timeouts bound it",
    "tools/windows_check.py": "apps a check drives over --mcp; killed at the end",
    "tools/showcase.py": "an app asked over --mcp with a timeout on each ask, then killed",
    "tools/callcheck.py": "--dump-extension-api and --doctool: no script, timeout 120",
    "tools/update_check.py": "an exported release, its own QUIET_S loop and SIGKILL",
    "tools/release/thumbnail_check.py": "names godot only to find a window, starts none",
    "tools/release/reopen_check.py": "apps a check drives over --mcp, PATIENCE to listen, then SIGKILLed",
}


def test_every_tool_that_runs_godot_runs_it_under_the_watchdog():
    """A tool that starts Godot and waits on it puts probe_watch.command just before godot,
    or is named above with why: a new one that does neither fails here."""
    names = re.compile(r"""["']godot["']""")
    unsaid = []
    for path in sorted((ROOT / "tools").rglob("*.py")):
        where = path.relative_to(ROOT).as_posix()
        text = path.read_text(errors="replace")
        if where == "tools/probe_watch.py" or not names.search(text):
            continue
        if "probe_watch.command(" in text:
            assert where not in NOT_WATCHED, f"{where} is watched now: take it out of NOT_WATCHED"
        elif where not in NOT_WATCHED:
            unsaid.append(where)
    assert not unsaid, f"run godot under probe_watch.command, or say why not in NOT_WATCHED: {unsaid}"
    assert [w for w in NOT_WATCHED if not (ROOT / w).exists()] == []


def test_a_script_error_then_nothing_is_ended_at_the_grace_and_fails_once():
    """surface_probe's shape: the error, its backtrace, then nothing at all."""
    out, took = _watch("echo 'accept, adjusted plain'; echo \"SCRIPT ERROR: Invalid access to property or key "
                       "'verdict' on a base object of type 'Nil'.\"; echo '   at: _run (res://x.gd:143)'; sleep 300",
                       "--grace", "2", "--silence", "60")
    text = out.stdout.decode()
    assert out.returncode == 1, text
    assert 2 <= took < 2 + 10 + 5, took  # the grace, and well inside the TERM-then-KILL
    last = text.rstrip("\n").splitlines()[-1]
    assert last == "probe.sh: thing_probe printed a script error (above) and then nothing for 2 s, " + ENDED + ": failed"
    assert text.count(ENDED) == 1


def test_a_run_that_errs_and_quits_within_the_grace_is_unchanged():
    out, _ = _watch("echo 'SCRIPT ERROR: x'; sleep 0.5; echo after; exit 5", "--grace", "3")
    assert out.returncode == 5
    assert out.stdout == b"SCRIPT ERROR: x\nafter\n"


def test_a_run_that_errs_and_goes_on_checking_is_let_be():
    """200 of 328 runs on record that printed a script error went on checking after it."""
    out, took = _watch("echo 'SCRIPT ERROR: x'; for i in 1 2 3 4 5 6; do sleep 0.5; echo \"  ok    check $i\"; done; exit 0",
                       "--grace", "2")
    assert out.returncode == 0, out.stdout
    assert out.stdout.decode().count("  ok    check") == 6
    assert ENDED.encode() not in out.stdout


def test_a_run_that_errs_and_never_stops_talking_is_ended_at_the_silence_bound():
    out, took = _watch("echo 'SCRIPT ERROR: x'; while :; do echo again; sleep 0.2; done", "--grace", "2", "--silence", "3")
    text = out.stdout.decode()
    assert out.returncode == 1
    assert 3 <= took < 3 + 10 + 5
    assert text.rstrip("\n").splitlines()[-1] == (
        "probe.sh: thing_probe printed a script error (above) and was still running 3 s after it, " + ENDED + ": failed")


LOOP_LINE = ("LAYOUT LOOP: Main/HUD/Column heard resized 100 times in one frame (frame 912): in "
             "main._place_tool_column; heard by main._place_tool_column (resized)")


def test_a_layout_that_never_settles_is_ended_at_once_and_fails():
    """The settle guard's line (src/ui/settle_guard.gd): the frame it names may never end, and a
    debug run's deferred calls fill the queue minutes later, so the run ends at once (layoutloop)."""
    out, took = _watch(f"echo '  ok    one'; echo '{LOOP_LINE}'; sleep 300", "--grace", "60", "--silence", "60")
    text = out.stdout.decode()
    assert out.returncode == 1, text
    assert took < 10 + 5, took  # at once, inside the TERM-then-KILL
    last = text.rstrip("\n").splitlines()[-1]
    assert last == ("probe.sh: thing_probe printed a layout that never settles (" + LOOP_LINE + "), " + ENDED
                    + ": failed"), last
    assert text.count(ENDED) == 1


def test_a_layout_loop_said_while_still_talking_is_ended_too():
    """Its frame still printing (the engine's "Message queue out of memory" lines) is no reprieve."""
    out, took = _watch(f"echo '{LOOP_LINE}'; while :; do echo 'ERROR: Message queue out of memory'; sleep 0.1; done",
                       "--grace", "60", "--silence", "60")
    assert out.returncode == 1
    assert took < 10 + 5, took
    assert "printed a layout that never settles" in out.stdout.decode().rstrip("\n").splitlines()[-1]


def test_a_silent_run_never_ran_to_its_end():
    out, took = _watch("echo 'Godot Engine'; sleep 300", "--silence", "2")
    text = out.stdout.decode()
    assert out.returncode == 124
    assert 2 <= took < 2 + 10 + 5
    assert text == "Godot Engine\nprobe.sh: thing_probe NEVER RAN to its end: it printed nothing for 2 s, " + ENDED + "\n"


def test_a_line_left_open_gets_its_own_end_before_the_verdict():
    out, _ = _watch("printf 'half a line'; sleep 300", "--silence", "1")
    assert out.stdout.decode().splitlines()[0] == "half a line"
    assert out.stdout.decode().splitlines()[1].startswith("probe.sh: thing_probe NEVER RAN")


def test_the_whole_group_goes_and_a_run_deaf_to_term_is_killed(tmp_path):
    """What the probe started goes with it, and a Godot that ignores TERM is KILLed 10 s on."""
    pids = tmp_path / "pids"
    out, took = _watch(f"trap '' TERM; sleep 300 & echo $! > {pids}; echo $$ >> {pids}; "
                       "echo 'SCRIPT ERROR: x'; while :; do sleep 1; done", "--grace", "1")
    assert out.returncode == 1
    assert 1 + 10 <= took < 1 + 10 + 5, took
    for pid in map(int, pids.read_text().split()):
        assert _gone(pid), pid


## A stand-in server as Godot's OS.create_process starts one: in a session of its own (setsid),
## holding the run's output open, quiet between requests.
_SERVER = "python3 -c 'import os, time\nos.setsid()\ntime.sleep(300)' & echo $! > {pids}; "


def test_a_server_the_probe_left_running_is_ended_when_it_quits(tmp_path):
    """library_search's stand-in store outlived its run and held port 8934 for the next (reds19):
    the run still ends when the command does, not when its output closes, and what it left goes,
    said in a line of its own; the exit is the command's."""
    pids = tmp_path / "pids"
    out, took = _watch(_SERVER.format(pids=pids) + "sleep 1; echo 'all checks passed'; exit 0")
    text = out.stdout.decode()
    assert out.returncode == 0, text
    assert took < 1 + 5 + 10 + 5, took  # its drain and the TERM, never the hour of SILENCE
    server = int(pids.read_text())
    assert _gone(server), server
    left = [line for line in text.splitlines() if " left 1 process running when it ended " in line]
    assert len(left) == 1 and "os.setsid()" in left[0] and left[0].endswith(": ended it"), text
    assert ENDED not in text


def test_a_server_left_by_a_run_the_watchdog_ends_goes_too_and_the_verdict_stays_last(tmp_path):
    """The run probe.sh saw: a script error, quiet, the watchdog's end; the server went on."""
    pids = tmp_path / "pids"
    out, _ = _watch(_SERVER.format(pids=pids) + "echo 'SCRIPT ERROR: x'; exec sleep 300", "--grace", "2")
    text = out.stdout.decode()
    assert out.returncode == 1, text
    assert _gone(int(pids.read_text()))
    assert text.rstrip("\n").splitlines()[-1].endswith(ENDED + ": failed"), text
    assert " left 1 process running when it ended " in text


def test_a_run_that_leaves_nothing_says_nothing_more():
    out, _ = _watch("echo 'all checks passed'")
    assert out.returncode == 0
    assert out.stdout == b"all checks passed\n"


def test_a_death_by_a_signal_is_passed_on_as_that_signal():
    """heavy says a job's death by a signal as 256 minus it, and probe.sh reads both forms."""
    out, _ = _watch("echo x; kill -TERM $$")
    assert out.returncode == -signal.SIGTERM
    assert out.stdout == b"x\n"


def test_a_term_sent_to_the_watchdog_reaches_the_probe_and_ends_both(tmp_path):
    """`timeout` (PROBE_TIMEOUT) and heavy pass TERM to the watchdog: the group gets it."""
    pids = tmp_path / "pids"
    proc = subprocess.Popen([sys.executable, "-I", str(WATCH), "--", "bash", "-c",
                             f"sleep 300 & echo $! > {pids}; wait"], stdout=subprocess.PIPE, stdin=subprocess.DEVNULL)
    # Signal only once the probe has its child: sent while bash was between forking the sleep and writing
    # its pid, the group's TERM missed the sleep, which ran on (rel-m532's gate at load 101 waited 5 s here).
    end = time.monotonic() + 120
    while not (pids.exists() and pids.read_text().strip()):
        assert time.monotonic() < end, "the probe never started its child"
        time.sleep(0.05)
    proc.send_signal(signal.SIGTERM)
    assert proc.wait(15) == -signal.SIGTERM
    # The group's TERM lands as the watchdog ends; under load the sleep can
    # still be dying a moment after (failed once in 9 runs at load 20).
    child = int(pids.read_text())
    assert _gone(child), child


def test_a_watchdog_killed_outright_takes_godot_with_it(tmp_path):
    pids = tmp_path / "pids"
    proc = subprocess.Popen([sys.executable, "-I", str(WATCH), "--", "bash", "-c", f"echo $$ > {pids}; exec sleep 300"],
                            stdout=subprocess.PIPE, stdin=subprocess.DEVNULL)
    for _ in range(100):
        if pids.exists() and pids.read_text().strip():
            break
        time.sleep(0.05)
    child = int(pids.read_text())
    proc.kill()
    proc.wait(5)
    assert _gone(child), child


def test_a_command_not_found_says_so_as_a_shell_would():
    out = subprocess.run([sys.executable, "-I", str(WATCH), "--", "no-such-godot-here"], capture_output=True, timeout=10)
    assert out.returncode == 127
    assert b"no-such-godot-here" in out.stderr


# --- tools/probe.sh's words ---------------------------------------------------------------------

HEAVY = """#!/bin/bash
export BOX_HEAVY_HELD=stand-in
exec "$@"
"""

GODOT = """#!/bin/bash
printf '%b' "${FAKE_GODOT_OUT:-}"
sleep "${FAKE_GODOT_SLEEP:-0}"
exit "${FAKE_GODOT_CODE:-0}"
"""


def _probe(tmp: Path, **env: str) -> subprocess.CompletedProcess:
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
    full = {**os.environ, "HOME": str(tmp / "home"), "PATH": f"{tmp / 'path'}:{os.environ['PATH']}",
            "ALLOW_QUEUE_TIMEOUT": "1", "BOX_HEAVY_HELD": "", "TMPDIR": str(tmp), **env}
    return subprocess.run(["bash", str(r / "tools/probe.sh"), "thing"], env=full, cwd=r, capture_output=True,
                          text=True, timeout=60, stdin=subprocess.DEVNULL)


def test_probe_sh_says_a_hung_script_error_once_in_the_watchdogs_words(tmp_path):
    out = _probe(tmp_path, FAKE_GODOT_OUT="  ok    one\\nSCRIPT ERROR: Nil\\n", FAKE_GODOT_SLEEP="300", PROBE_GRACE="1")
    assert out.returncode == 1, out.stdout
    assert out.stdout.count("script error") == 1, out.stdout
    assert ("probe.sh: thing_probe printed a script error (above) and then nothing for 1 s, " + ENDED + ": failed"
            in out.stdout)
    assert "NEVER RAN" not in out.stdout
    assert "probe.sh: its data kept in" in out.stdout


def test_probe_sh_says_a_silent_run_never_ran_to_its_end_once(tmp_path):
    out = _probe(tmp_path, FAKE_GODOT_OUT="Godot Engine\\n", FAKE_GODOT_SLEEP="300", PROBE_SILENCE="1")
    assert out.returncode == 124, out.stdout
    assert out.stdout.count("NEVER RAN") == 1, out.stdout
    assert "probe.sh: thing_probe NEVER RAN to its end: it printed nothing for 1 s, " + ENDED in out.stdout
    assert "PROBE_TIMEOUT" not in out.stdout


def test_probe_sh_fails_a_layout_that_never_settles_in_the_watchdogs_words(tmp_path):
    out = _probe(tmp_path, FAKE_GODOT_OUT="  ok    one\\n" + LOOP_LINE + "\\n", FAKE_GODOT_SLEEP="300")
    assert out.returncode == 1, out.stdout
    assert "probe.sh: thing_probe printed a layout that never settles (LAYOUT LOOP: Main/HUD/Column" in out.stdout
    assert out.stdout.count("never settles") == 1, out.stdout
    assert out.stdout.rstrip("\n").splitlines()[-1] == "probe.sh: thing: 1 ok, 1 FAIL: failed (exit 1)" \
        or "1 FAIL: failed (exit 1)" in out.stdout.rstrip("\n").splitlines()[-1]


def test_probe_sh_words_for_an_error_that_quits_are_as_before(tmp_path):
    out = _probe(tmp_path, FAKE_GODOT_OUT="  ok    one\\nSCRIPT ERROR: Nil\\n", PROBE_GRACE="5")
    assert out.returncode == 1, out.stdout
    assert "probe.sh: thing_probe printed a script error (above), so it failed" in out.stdout
    assert ENDED not in out.stdout


def test_probe_sh_runs_the_watchdog_inside_heavy_round_godot_alone():
    """The queue's wait never counts: heavy (and gpu, xvfb-run) outside it, Godot its only command."""
    text = (ROOT / "tools/probe.sh").read_text()
    assert '"${heavy[@]}" "${limit[@]}" "${held[@]}" XDG_DATA_HOME="$data"\n      "${watch[@]}" godot --headless' in text
    assert 'xvfb-run -a --server-args="-screen 0 ${size}x24"\n      "${watch[@]}" godot --path .' in text
