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

Either way it says so in one line, WORDS first (probe.sh passes "probe.sh:
NAME"), naming this watchdog, and that line is the run's last. The command's
whole process group goes: TERM, then KILL 10 s on.

Otherwise it is the command: the same bytes in the same order, the same exit,
a death by a signal passed on as that signal (core dumps off first, as GNU
timeout does), and a TERM, INT or HUP sent to it passed to the command's group
(KILL 10 s on). The command dies with the watchdog (PDEATHSIG): a watchdog
killed outright leaves no Godot running outside any slot.

The caller runs it inside heavy and gpu, round Godot alone (inside xvfb-run),
so the time a run waits for a slot never counts.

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

ERROR = re.compile(rb"SCRIPT ERROR|Parse Error|Failed to load script")
# Its words name it, and tools/probe.sh reads this phrase to say a run's end only once.
ENDED = "so the watchdog (tools/probe_watch.py) ended it"
GRACE, SILENCE = 120.0, 3600.0
ESCALATE = 10.0  # TERM, then KILL this long after
DRAIN = 5.0  # once the group is gone, what still holds its output open is not waited for longer
PR_SET_PDEATHSIG, PR_SET_DUMPABLE = 1, 4
LIBC = ctypes.CDLL(None, use_errno=True)
ASKED = (signal.SIGTERM, signal.SIGINT, signal.SIGHUP)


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


def _write(data: bytes) -> None:
    if GONE[0]:
        return
    view = memoryview(data)
    try:
        while view:
            view = view[os.write(1, view):]
    except BrokenPipeError:
        GONE[0] = True
        raise SinkGone() from None


def _span(seconds: float) -> str:
    return "%d min" % round(seconds / 60) if seconds >= 120 else "%d s" % round(seconds)


def _usage(why: str) -> int:
    print("probe_watch.py: %s\nusage: probe_watch.py [--label WORDS] [--grace S] [--silence S] -- COMMAND..."
          % why, file=sys.stderr)
    return 2


class Run:
    def __init__(self, cmd: list[str]):
        self.read, write = os.pipe()
        parent = os.getpid()

        def setup():
            LIBC.prctl(PR_SET_PDEATHSIG, signal.SIGKILL, 0, 0, 0)
            if os.getppid() != parent:  # the watchdog died before the line above
                os._exit(137)

        try:
            self.proc = subprocess.Popen(cmd, stdout=write, stderr=write, close_fds=False,
                                         process_group=0, preexec_fn=setup)
        finally:
            os.close(write)
        self.tail = b""
        self.erred: float | None = None
        self.last = time.monotonic()

    def read_some(self, wait: float) -> bool | None:
        """Pass on what the command printed within WAIT seconds: True, False when it printed
        nothing, None when its output closed."""
        ready, _, _ = select.select([self.read], [], [], max(0.0, wait))
        if not ready:
            return False
        data = os.read(self.read, 65536)
        if not data:
            return None
        _write(data)
        self.last = time.monotonic()
        if self.erred is None and ERROR.search(self.tail + data):
            self.erred = self.last
        self.tail = data[-32:]
        return True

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
        until = time.monotonic() + DRAIN
        while time.monotonic() < until and self.read_some(until - time.monotonic()) is not None:
            pass


def _passed_on(code: int) -> int:
    """The command's exit as the watchdog's own: a death by a signal is died again."""
    if code >= 0:
        return code
    signum = -code
    sys.stdout.flush()
    LIBC.prctl(PR_SET_DUMPABLE, 0, 0, 0, 0)  # the command dumped its core, if any; this is no crash
    signal.signal(signum, signal.SIG_DFL)
    signal.pthread_sigmask(signal.SIG_UNBLOCK, [signum])
    os.kill(os.getpid(), signum)
    return 128 + signum  # a signal that does not end a process


def main(argv: list[str]) -> int:
    label, grace, silence = "probe_watch.py: the run", GRACE, SILENCE
    args = list(argv)
    while args and args[0] != "--":
        flag = args.pop(0)
        if not args or flag not in ("--label", "--grace", "--silence"):
            return _usage("%s: not an option, or no value given" % flag)
        value = args.pop(0)
        if flag == "--label":
            label = value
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
    try:
        try:
            run = Run(cmd)
        except OSError as e:  # as a shell says it: not found 127, not runnable 126
            print("probe_watch.py: %s: %s" % (cmd[0], e.strerror), file=sys.stderr)
            return 127 if isinstance(e, FileNotFoundError) else 126
        try:
            while True:
                if run.erred is None:
                    deadline = run.last + silence
                else:
                    deadline = min(run.last + grace, run.erred + silence)
                got = run.read_some(deadline - time.monotonic())
                if got is None:  # its output closed: it ends, within the same bounds
                    try:
                        return _passed_on(run.proc.wait(max(0.0, deadline - time.monotonic())))
                    except subprocess.TimeoutExpired:
                        pass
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
