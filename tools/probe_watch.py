#!/usr/bin/env python3
"""probe_watch.py [--label WORDS] [--grace S] [--silence S] -- COMMAND...

Runs COMMAND, a Godot probe or headless script, passing its output and its
errors through as they come, and ends it when it can no longer end on its own:

- It printed a script error (SCRIPT ERROR, Parse Error or Failed to load
  script, the lines tools/probe.sh fails a run for) and then nothing for GRACE
  seconds, or it is still running SILENCE seconds after that error. Exit 1: the
  run failed. A GDScript error inside a coroutine ends that function, not
  Godot, so the probe never reaches its quit(): rel-m373's surface_probe printed
  its error at surface_probe.gd:143 and then nothing for 7 h 20 min at 0.5% CPU,
  holding heavy's solo slot while 24 to 43 brickworks jobs waited (12-03).
- It printed nothing at all for SILENCE seconds. Exit 124, as `timeout`'s: it
  never ran to its end.
- It printed one script error line more than REPEATS times (50): a loop, ended
  at once. Exit 1. lookrules2's phonelook2 printed "SCRIPT ERROR: Stack
  overflow" with its backtrace 44,020 times starting and kept on for its hour,
  a 96 GB log that filled the disk; still talking, it was never quiet enough
  for GRACE, and the lead read its log's "0 FAIL" (12-07).
- It printed the settle guard's line (src/ui/settle_guard.gd, "LAYOUT LOOP:"):
  a frame whose layout went past the guard's ceiling, which may never end.
  Ended at once, exit 1: three such loops in a day ran the message queue out
  of memory minutes later, or held the run quiet until SILENCE (layoutloop,
  12-08).

Any of these says so in one line, WORDS first (probe.sh passes "probe.sh:
NAME"), naming this watchdog, and that line is the run's last. The command's
whole process group goes: TERM, then KILL 10 s on.

And what it passes on is capped at CAP bytes (200 MB, past any good run's
log on record): the rest is dropped, said in one line where it begins, and
still read for the errors above.

Otherwise it is the command: the same bytes in the same order, the same exit,
a death by a signal passed on as that signal (core dumps off first, as GNU
timeout does), and a TERM, INT or HUP sent to it passed to the command's group
(KILL 10 s on). The command dies with the watchdog (PDEATHSIG): a watchdog
killed outright leaves no Godot running outside any slot. And whatever the
command started in a session of its own (Godot's OS.create_process does, so a
probe's stand-in server is outside its group) and left running when it ended,
however it ended, comes to the watchdog as its subreaper and is ended with it,
said in one line ("left N processes running"); the run ends when the command
does, not when such a leftover lets go of its output.

The caller runs it inside heavy and gpu, round Godot alone (inside xvfb-run),
so the time a run waits for a slot never counts. Its output and its errors
reach where the command's would: one place in their order when the caller
joined them (2>&1), each its own when not.

The Python tools that start Godot themselves put it in their command the same
way, command(LABEL, GRACE, SILENCE) just before `godot`, with bounds fitted to
their runs: tools/bench and tools/*.py named in tests/test_probe_watch.py,
each with its numbers and why (bench/results/probewatch2-2026-12-03). A
design session, a long bench run or a sweep of sets is quiet for longer than
a probe is, and their bounds say so.

The numbers, from the runs on record (bench/results, 12-03):
- GRACE 120 s of quiet after a script error. 328 of the 329 probe runs on
  record that printed a script error ended on their own, and 200 of them went
  on checking after it (pagetools4's 563 checks, the grab probes' 358): a
  script error outside a coroutine returns from its function and the probe
  carries on, so a fixed deadline from the error would cut runs the units read
  against pre261. A run that is still talking is let be; one that falls quiet
  after its error has lost its way to quit(), as surface_probe did (no line
  after its backtrace). A probe that errs at its end still quits inside 120
  s: Godot's quit after a probe's last line, leak report and all, takes
  seconds (the real runs' quits: bench/results/probewatch-2026-12-03). A
  quiet stretch of a run already failed costs only the lines after it.
- SILENCE 3600 s. The longest quiet in a passing probe on record is
  turned_probe's cell-by-cell baseline: "1443454 ms cell by cell, 118122 ms by
  lines", 26 min with no line, in rel-m372 at load 96 (10.5 min in rel-m373).
  An hour is 2.3x that.
"""

from __future__ import annotations

import ctypes
import os
import re
import select
import signal
import subprocess
import sys
import time
from pathlib import Path

ERROR = re.compile(rb"SCRIPT ERROR|Parse Error|Failed to load script")
# The settle guard's line (src/ui/settle_guard.gd's MARK): a frame that may never end.
LOOP = re.compile(rb"LAYOUT LOOP:[^\n]*")
# Its words name it, and tools/probe.sh reads this phrase to say a run's end only once.
ENDED = "so the watchdog (tools/probe_watch.py) ended it"
GRACE, SILENCE = 120.0, 3600.0
REPEATS = 50  # the same script error line more often than this is a loop
CAP = 200 * 1024 * 1024  # bytes passed on, the rest dropped
ESCALATE = 10.0  # TERM, then KILL this long after
DRAIN = 5.0  # once the group is gone, what still holds its output open is not waited for longer
PR_SET_PDEATHSIG, PR_SET_DUMPABLE, PR_SET_CHILD_SUBREAPER = 1, 4, 36
# Woken this often while the command runs, to see whether it ended with its output still held open.
LOOK = 1.0
# Windows has no SIGHUP: the ones this system has, so the import holds there too.
ASKED = tuple(getattr(signal, name) for name in ("SIGTERM", "SIGINT", "SIGHUP") if hasattr(signal, name))
_LIBC: ctypes.CDLL | None = None


def libc() -> ctypes.CDLL:
    """The C library, for prctl: loaded at its first use, which is the
    watchdog's, on Linux alone. tools/release.py imports this module on every
    system (release.yml's smoke on a real Windows), and Windows has no C
    library to load by None: 0.20.0's Windows job stopped there, at import,
    when this was loaded with the module."""
    global _LIBC
    if _LIBC is None:
        _LIBC = ctypes.CDLL(None, use_errno=True)
    return _LIBC


class Asked(Exception):
    """A signal sent to the watchdog, to be passed to the command's group."""

    def __init__(self, signum: int):
        super().__init__(signum)
        self.signum = signum


class SinkGone(Exception):
    """What read the output (probe.sh's tee) is gone: the command would have died of SIGPIPE."""


def _asked(signum, _frame):
    for s in ASKED:  # once: the first one is what is passed on
        signal.signal(s, signal.SIG_IGN)
    raise Asked(signum)


GONE = [False]


def _write(data: bytes, sink: int = 1) -> None:
    if GONE[0]:
        return
    view = memoryview(data)
    try:
        while view:
            view = view[os.write(sink, view):]
    except BrokenPipeError:
        GONE[0] = True
        raise SinkGone() from None


def _one_sink() -> bool:
    """Its output and its errors go to one place (2>&1, stderr=STDOUT): read through one pipe,
    so they keep the order they were written in. Apart (a Python tool's capture_output, or
    errors left on the terminal), each keeps its own, as the command's would: a tool reading
    Godot's output for its answer reads no error line in it."""
    try:
        out, err = os.fstat(1), os.fstat(2)
    except OSError:
        return True
    return (out.st_dev, out.st_ino) == (err.st_dev, err.st_ino)


def command(label: str, grace: float = GRACE, silence: float = SILENCE) -> list[str]:
    """This watchdog as a Python tool puts it in its command: just before `godot`, inside heavy,
    gpu, xvfb-run and any timeout, so a wait for a slot never counts. LABEL begins its line."""
    return [sys.executable, "-I", os.path.abspath(__file__), "--label", label,
            "--grace", "%g" % grace, "--silence", "%g" % silence, "--"]


def verdict(text: str) -> str:
    """The watchdog's line in a run's output, when it ended the run, else ''."""
    return next((line for line in text.splitlines() if ENDED in line), "")


def verdict_in(log: str | os.PathLike) -> str:
    """The watchdog's line when it is a log's last, as it is of a run it ended: a log that runs
    are appended to holds an earlier run's too."""
    try:
        with open(log, "rb") as f:
            f.seek(max(0, os.fstat(f.fileno()).st_size - 4096))
            lines = f.read().decode(errors="replace").rstrip("\n").splitlines()
    except OSError:
        return ""
    return verdict(lines[-1]) if lines else ""


def _span(seconds: float) -> str:
    return "%d min" % round(seconds / 60) if seconds >= 120 else "%d s" % round(seconds)


def _size(count: int) -> str:
    return "%d MB" % (count // (1024 * 1024)) if count >= 1024 * 1024 else "%d bytes" % count


def _usage(why: str) -> int:
    print("probe_watch.py: %s\nusage: probe_watch.py [--label WORDS] [--grace S] [--silence S] [--repeats N] "
          "[--cap BYTES] -- COMMAND..." % why, file=sys.stderr)
    return 2


class Run:
    def __init__(self, cmd: list[str], label: str = "probe_watch.py: the run", repeats: int = REPEATS,
                 cap: int = CAP):
        self.label, self.repeats, self.cap = label, repeats, cap
        self.passed = 0  # bytes passed on
        self.capped = False
        self.seen: dict[bytes, int] = {}  # each script error line, how often
        self.repeated: tuple[bytes, int] | None = None  # the first said more than REPEATS times
        self.looped: bytes | None = None  # the settle guard's first line, once it ends
        self.partial: dict[int, bytes] = {}  # each pipe's line not yet ended
        out_read, out_write = os.pipe()
        err_read, err_write = (out_read, out_write) if _one_sink() else os.pipe()
        parent = os.getpid()

        def setup():
            libc().prctl(PR_SET_PDEATHSIG, signal.SIGKILL, 0, 0, 0)
            if os.getppid() != parent:  # the watchdog died before the line above
                os._exit(137)

        try:
            self.proc = subprocess.Popen(cmd, stdout=out_write, stderr=err_write, close_fds=False,
                                         process_group=0, preexec_fn=setup)
        finally:
            os.close(out_write)
            if err_write != out_write:
                os.close(err_write)
        # Each pipe still open, to where its bytes go.
        self.sinks = {out_read: 1} if err_read == out_read else {out_read: 1, err_read: 2}
        self.tails = dict.fromkeys(self.sinks, b"")
        self.tail = b""  # what went last to the output, where this watchdog's line goes
        self.erred: float | None = None
        self.last = time.monotonic()

    def read_some(self, wait: float) -> bool | None:
        """Pass on what the command printed within WAIT seconds: True, False when it printed
        nothing, None when its output and its errors closed."""
        until = time.monotonic() + max(0.0, wait)
        while self.sinks:
            ready, _, _ = select.select(list(self.sinks), [], [], max(0.0, until - time.monotonic()))
            if not ready:
                return False
            printed = False
            for read in ready:
                data = os.read(read, 65536)
                if not data:
                    del self.sinks[read]
                    continue
                self._pass_on(data, self.sinks[read])
                printed = True
                self.last = time.monotonic()
                if self.erred is None and ERROR.search(self.tails[read] + data):
                    self.erred = self.last
                self.tails[read] = data[-32:]
                self._count_errors(read, data)
            if printed:
                return True
        return None

    def _pass_on(self, data: bytes, sink: int) -> None:
        """DATA passed on up to CAP bytes in all; at CAP, one line says the rest is dropped."""
        if self.capped:
            return
        room = self.cap - self.passed
        if len(data) > room:
            data = data[:room]
            self.capped = True
        self.passed += len(data)
        _write(data, sink)
        if sink == 1 and data:
            self.tail = data[-32:]
        if self.capped:
            said = ("%s printed more than %s; the rest of its output is dropped here "
                    "(tools/probe_watch.py's cap), still read for its errors" % (self.label, _size(self.cap)))
            _write(("\n" if self.tail[-1:] not in (b"", b"\n") else "").encode() + (said + "\n").encode())
            self.tail = b"\n"

    def _count_errors(self, read: int, data: bytes) -> None:
        """Each whole script error line counted; the first said more than REPEATS times kept."""
        text = self.partial.get(read, b"") + data
        lines = text.split(b"\n")
        self.partial[read] = lines.pop()[-4096:]  # the line not yet ended
        if self.looped is None and b"LAYOUT LOOP:" in text:
            for line in lines:
                found = LOOP.search(line)
                if found:
                    self.looped = found.group(0)[:300]
                    break
        if self.repeated is not None or not ERROR.search(text):
            return
        for line in lines:
            if ERROR.search(line):
                key = line.strip()[:300]
                n = self.seen[key] = self.seen.get(key, 0) + 1
                if n > self.repeats:
                    self.repeated = (key, n)
                    return

    def signal_group(self, signum: int) -> None:
        try:
            os.killpg(self.proc.pid, signum)
        except (ProcessLookupError, PermissionError):
            pass

    def end(self, signum: int = signal.SIGTERM) -> None:
        """SIGNUM to the command's group, KILL if it outlives ESCALATE, its last words passed on."""
        self.signal_group(signum)
        until = time.monotonic() + ESCALATE
        while self.proc.poll() is None and time.monotonic() < until:
            if self.read_some(min(0.2, until - time.monotonic())) is None:
                try:
                    self.proc.wait(max(0.0, until - time.monotonic()))
                except subprocess.TimeoutExpired:
                    pass
                break
        if self.proc.poll() is None:
            self.signal_group(signal.SIGKILL)
            self.proc.wait()
        self.signal_group(signal.SIGKILL)  # what it started in its group and left behind
        self.end_leftovers()
        self.drain()

    def finish(self) -> None:
        """After the command ended on its own: its last words passed on, then whatever it started
        and left running ended and said, and what they still printed passed on."""
        self.drain()
        self.end_leftovers()
        self.drain()

    def drain(self) -> None:
        until = time.monotonic() + DRAIN
        while time.monotonic() < until and self.read_some(until - time.monotonic()) is not None:
            pass

    def end_leftovers(self) -> None:
        """What the command started outside its group and left running when it ended, handed to
        the watchdog as their subreaper: TERM to each one's group, KILL ESCALATE s on, reaped, and
        said in one line. Godot's OS.create_process starts a child in a session of its own (setsid),
        so the group's TERM above never reached the stand-in server a probe started: a probe the
        watchdog ended left library_search's on port 8934 for the next run, which then talked to
        it and failed 17 checks (reds19, 12-11), and a server holding the output open kept this
        watchdog waiting on it."""
        left = _adopted(self.proc.pid)
        if not left:
            return
        said = [_cmdline(pid) for pid in left]
        for pid in left:
            _signal_own_group(pid, signal.SIGTERM)
        until = time.monotonic() + ESCALATE
        while left and time.monotonic() < until:
            time.sleep(0.05)
            left = [pid for pid in left if not _reaped(pid)]
        for pid in left:
            _signal_own_group(pid, signal.SIGKILL)
            try:
                os.waitpid(pid, 0)
            except ChildProcessError:
                pass
        line = "%s left %d process%s running when it ended (%s): ended %s" % (
            self.label, len(said), "" if len(said) == 1 else "es", "; ".join(said)[:400],
            "it" if len(said) == 1 else "them")
        _write(("\n" if self.tail[-1:] not in (b"", b"\n") else "").encode() + (line + "\n").encode())
        self.tail = b"\n"


def _adopted(own: int) -> list[int]:
    """The watchdog's children but the command: processes the command started and left, which
    came here when their parent ended (PR_SET_CHILD_SUBREAPER). Zombies among them are reaped."""
    me, found = os.getpid(), []
    for entry in os.listdir("/proc"):
        if not entry.isdigit() or int(entry) == own:
            continue
        try:
            fields = Path("/proc/%s/stat" % entry).read_text().rsplit(")", 1)[1].split()
        except (OSError, IndexError):
            continue
        if int(fields[1]) != me:
            continue
        if fields[0] == "Z":
            _reaped(int(entry))
        else:
            found.append(int(entry))
    return found


def _reaped(pid: int) -> bool:
    try:
        done, _ = os.waitpid(pid, os.WNOHANG)
    except ChildProcessError:
        return True
    return done == pid


def _signal_own_group(pid: int, signum: int) -> None:
    """SIGNUM to PID's group when it leads one (a session of its own), else to PID alone."""
    try:
        if os.getpgid(pid) == pid:
            os.killpg(pid, signum)
        else:
            os.kill(pid, signum)
    except (ProcessLookupError, PermissionError):
        pass


def _cmdline(pid: int) -> str:
    try:
        words = Path("/proc/%d/cmdline" % pid).read_bytes().split(b"\0")
    except OSError:
        return str(pid)
    # One line: an argument may hold its own (python3 -c's script).
    return " ".join(" ".join(w.decode(errors="replace") for w in words if w).split())[:160] or str(pid)


def _passed_on(code: int) -> int:
    """The command's exit as the watchdog's own: a death by a signal is died again."""
    if code >= 0:
        return code
    signum = -code
    sys.stdout.flush()
    libc().prctl(PR_SET_DUMPABLE, 0, 0, 0, 0)  # the command dumped its core, if any; this is no crash
    signal.signal(signum, signal.SIG_DFL)
    signal.pthread_sigmask(signal.SIG_UNBLOCK, [signum])
    os.kill(os.getpid(), signum)
    return 128 + signum  # a signal that does not end a process


def main(argv: list[str]) -> int:
    label, grace, silence, repeats, cap = "probe_watch.py: the run", GRACE, SILENCE, REPEATS, CAP
    args = list(argv)
    while args and args[0] != "--":
        flag = args.pop(0)
        if not args or flag not in ("--label", "--grace", "--silence", "--repeats", "--cap"):
            return _usage("%s: not an option, or no value given" % flag)
        value = args.pop(0)
        if flag == "--label":
            label = value
        elif flag in ("--repeats", "--cap"):
            if not value.isdigit() or int(value) <= 0:
                return _usage("%s %s: not a whole number" % (flag, value))
            if flag == "--repeats":
                repeats = int(value)
            else:
                cap = int(value)
        else:
            try:
                seconds = float(value)
            except ValueError:
                return _usage("%s %s: not a number of seconds" % (flag, value))
            if seconds <= 0:
                return _usage("%s %s: not a number of seconds" % (flag, value))
            if flag == "--grace":
                grace = seconds
            else:
                silence = seconds
    if len(args) < 2:
        return _usage("no command")
    cmd = args[1:]
    for s in ASKED:
        signal.signal(s, _asked)
    # What the command starts in a session of its own comes here when the command ends, to be
    # ended with it (Run.end_leftovers).
    libc().prctl(PR_SET_CHILD_SUBREAPER, 1, 0, 0, 0)
    try:
        try:
            run = Run(cmd, label, repeats, cap)
        except OSError as e:  # as a shell says it: not found 127, not runnable 126
            print("probe_watch.py: %s: %s" % (cmd[0], e.strerror), file=sys.stderr)
            return 127 if isinstance(e, FileNotFoundError) else 126
        try:
            while True:
                if run.erred is None:
                    deadline = run.last + silence
                else:
                    deadline = min(run.last + grace, run.erred + silence)
                got = run.read_some(min(LOOK, deadline - time.monotonic()))
                if run.looped is not None:  # a frame whose layout never settles: ended at once
                    run.end()
                    said = "%s printed a layout that never settles (%s), %s: failed" % (
                        label, run.looped.decode(errors="replace")[:200], ENDED)
                    _write(("\n" if run.tail[-1:] not in (b"", b"\n") else "").encode() + (said + "\n").encode())
                    return 1
                if run.repeated is not None:  # a loop of one error: ended at once
                    run.end()
                    line, times = run.repeated
                    said = "%s printed the same script error %d times (%s), %s: failed" % (
                        label, times, line.decode(errors="replace")[:160], ENDED)
                    _write(("\n" if run.tail[-1:] not in (b"", b"\n") else "").encode() + (said + "\n").encode())
                    return 1
                # Its output closed: it ends, within the same bounds. Or it ended with its output
                # held open by what it started and left running.
                if got is None or run.proc.poll() is not None:
                    try:
                        code = run.proc.wait(max(0.0, deadline - time.monotonic()))
                    except subprocess.TimeoutExpired:
                        pass
                    else:
                        run.finish()
                        return _passed_on(code)
                elif got or time.monotonic() < deadline:
                    continue
                now = time.monotonic()
                run.end()
                if run.erred is None:
                    said = "%s NEVER RAN to its end: it printed nothing for %s, %s" % (
                        label, _span(now - run.last), ENDED)
                    code = 124
                elif now - run.last >= grace:
                    said = "%s printed a script error (above) and then nothing for %s, %s: failed" % (
                        label, _span(now - run.last), ENDED)
                    code = 1
                else:
                    said = "%s printed a script error (above) and was still running %s after it, %s: failed" % (
                        label, _span(now - run.erred), ENDED)
                    code = 1
                _write(("\n" if run.tail[-1:] not in (b"", b"\n") else "").encode() + (said + "\n").encode())
                return code
        except Asked as a:
            run.end(a.signum)
            return _passed_on(run.proc.returncode)
        except SinkGone:
            run.end()
            return _passed_on(-signal.SIGPIPE)
    except Asked as a:  # before the command began
        return _passed_on(-a.signum)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
