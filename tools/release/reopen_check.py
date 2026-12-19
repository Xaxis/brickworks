#!/usr/bin/env python3
"""Does a desktop start given a file keep what the person left, and bring the
file's tab back as that file (deskreopen, desktopwalk2's L1 and L2)?

    tools/release/reopen_check.py --source=TREE --out=DIR [--port=N]
    tools/release/reopen_check.py --app=PROGRAM --out=DIR [--port=N]

PROGRAM is a package's own program (the tar.xz's brickworks.x86_64, or the
.deb's /usr/bin/brickworks unpacked); TREE a checkout run with `godot`. Every
start is a real one, headless, in a clean home of its own under DIR, driven
over its MCP port as a session builds (tools/brickworks_mcp.py), and stopped
with SIGKILL once its work is written, as a quit that keeps the work for the
next start does (Ctrl+Q, a forced stop):

1. A plain start: the sample cleared, three bricks placed, never saved.
2. A start given "My first house.ldr", as a double-click with Brickworks
   closed gives it; a brick added to it, not saved.
3. A plain start. L1: the three bricks of start 1 are in one of its tabs
   (0.20.0 took a new session for the file, and they were never offered
   again). L2: the house is a tab called "My first house", bound to the
   file, with its 71 parts and the brick, unsaved.
4. A start given "Red car.ldr", not edited, then 5. a plain start: the car is
   a tab called "Red car" with its 61 parts (0.20.0: an empty Untitled).
Neither 3 nor 5 has a tab called by a hash, by a name with a number added,
or an empty Untitled. In homes of their own: 6. Red car.ldr given alone, not
edited, then a plain start: Red car is back. 7. A Studio
.io given and changed (the window's first tab, its work in the autosave),
then Red car.ldr given: the .io's work is still a tab beside Red car.
8. Lighthouse.ldr, headed "Author: Brickworks", given alone, not edited: its
autosave is the file byte for byte; a plain start brings it back with no dot,
and a brick added there is the file with that line put in, every line of the
file kept in its order (deskfloor: such a file was written whole, its floor
said and its parts bottom to top, and came back with the dot).
A tab brought back unchanged (Red car in 5, a tab of its own, and in 6, the
window's first) has no unsaved dot; one brought back with unsaved changes
(My first house in 3, the .io in 7) keeps it.

What a start brought back is read from the files it keeps (its session's
tabs.json, autosave and journals), as the next start reads them.
"""

from __future__ import annotations

import contextlib
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from mcp_check import Relay, listening  # noqa: E402

PATIENCE = 300.0
failures = 0


def check(what: str, ok: bool) -> bool:
    global failures
    print("  %s  %s" % ("ok  " if ok else "FAIL", what), flush=True)
    if not ok:
        failures += 1
    return ok


def parts_in(path: Path) -> int:
    if not path.is_file():
        return -1
    return sum(1 for line in path.read_text(errors="replace").splitlines() if re.match(r"\s*1\s", line))


def listens(pid: int, port: int) -> bool:
    """Whether PID's own process (or one it started) listens on PORT: the
    port's listening sockets in /proc/net, held among those processes' open
    files. Any answer on the port is not enough: it may be another app's."""
    sockets: set[str] = set()
    for table in ("/proc/net/tcp", "/proc/net/tcp6"):
        try:
            rows = Path(table).read_text().splitlines()[1:]
        except OSError:
            continue
        for row in rows:
            field = row.split()
            if len(field) > 9 and field[3] == "0A" and int(field[1].rsplit(":", 1)[1], 16) == port:
                sockets.add("socket:[%s]" % field[9])
    family, seen = [pid], set()
    while sockets and family:
        each = family.pop()
        if each in seen:
            continue
        seen.add(each)
        try:
            for fd in Path("/proc/%d/fd" % each).iterdir():
                if os.readlink(fd) in sockets:
                    return True
            for task in Path("/proc/%d/task" % each).iterdir():
                family += [int(c) for c in (task / "children").read_text().split()]
        except OSError:
            continue
    return False


class Home:
    def __init__(self, out: Path, command: list[str], port: int, name: str = "home") -> None:
        self.name = name
        self.home = out / name
        shutil.rmtree(self.home, ignore_errors=True)
        (self.home / "Documents" / "Brickworks").mkdir(parents=True)
        (self.home / ".config").mkdir()
        (self.home / ".config" / "user-dirs.dirs").write_text('XDG_DOCUMENTS_DIR="$HOME/Documents"\n')
        self.data = self.home / ".local" / "share" / "godot" / "app_userdata" / "Brickworks"
        self.command = command
        self.port = port
        self.out = out
        self.starts = 0
        self.env = {"HOME": str(self.home), "PATH": os.environ.get("PATH", "/usr/bin:/bin"),
                    "LANG": "en_US.UTF-8", "BRICKWORKS_API": "http://127.0.0.1:9",
                    "BRICKWORKS_UPDATES": "off", "XDG_CONFIG_HOME": str(self.home / ".config")}

    def model(self, fixture: str, named: str) -> Path:
        to = self.home / "Documents" / "Brickworks" / named
        shutil.copyfile(ROOT / "models" / fixture, to)
        return to

    def start(self, given: Path | None) -> tuple[subprocess.Popen, Relay]:
        self.starts += 1
        # Another program on the port would be driven and read as this start
        # (desktop 0.20.1: the tar.xz's and the AppImage's smokes ran at once
        # on one port, and each placed bricks in the other's app).
        if listening(self.port):
            raise RuntimeError("port %d is taken before start %d: another program listens there"
                               % (self.port, self.starts))
        log = open(self.out / ("%s_start%d.log" % (self.name, self.starts)), "w")
        arguments = self.command + ["--headless"] + ([str(given)] if given else []) \
            + ["--", "--mcp=%d" % self.port]
        app = subprocess.Popen(arguments, stdout=log, stderr=subprocess.STDOUT, env=self.env,
                               cwd=str(self.home), start_new_session=True)
        began = time.time()
        while not listens(app.pid, self.port):
            # The app says so at once when another took the port between.
            taken = "port %d is not available" % self.port in Path(log.name).read_text(errors="replace")
            if taken or app.poll() is not None or time.time() - began > PATIENCE:
                # Never left running: it is in a session of its own.
                with contextlib.suppress(ProcessLookupError):
                    os.killpg(app.pid, signal.SIGKILL)
                app.wait(timeout=30)
                raise RuntimeError("start %d never listened on %d itself (%s); see %s"
                                   % (self.starts, self.port, "another program took the port" if taken
                                      else "exit %s" % app.returncode, log.name))
            time.sleep(0.5)
        relay = Relay(self.port)
        relay.call("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                                  "clientInfo": {"name": "reopen_check", "version": "1"}})
        relay.notify("notifications/initialized")
        # The start's own restore and tabs.json, written every 2 s once ready.
        self.settle(app)
        return app, relay

    def session(self, app: subprocess.Popen) -> Path | None:
        for held in self.data.glob("sessions/*/held/pid"):
            if held.read_text().strip() == str(app.pid):
                return held.parent.parent
        return None

    def settle(self, app: subprocess.Popen, seconds: float = 6.0) -> None:
        last = ""
        steady = time.time()
        began = time.time()
        while time.time() - began < 90:
            folder = self.session(app)
            now = ""
            if folder is not None:
                now = "|".join("%s:%d" % (f.name, f.stat().st_mtime_ns) for f in sorted(folder.rglob("*"))
                               if f.is_file() and "held" not in f.parts)
            if now != last:
                last, steady = now, time.time()
            elif now and time.time() - steady >= seconds:
                return
            time.sleep(0.5)

    def stop(self, app: subprocess.Popen, relay: Relay) -> None:
        relay.stop()
        os.killpg(app.pid, signal.SIGKILL)
        app.wait(timeout=30)
        # Its port let go; one still answered for after 30 s is another
        # program's, which the next start refuses.
        gone = time.time()
        while listening(self.port) and time.time() - gone < 30:
            time.sleep(0.2)


def call(relay: Relay, name: str, arguments: dict) -> str:
    answer = relay.call("tools/call", {"name": name, "arguments": arguments})
    result = answer.get("result", {})
    return " ".join(str(c.get("text", "")) for c in result.get("content", []) if isinstance(c, dict)) \
        or json.dumps(answer)[:300]


def tabs_of(home: Home, folder: Path | None) -> list[dict]:
    """The tabs a start keeps, each with the parts its work file holds."""
    if folder is None or not (folder / "tabs.json").is_file():
        return []
    said = json.loads((folder / "tabs.json").read_text())
    out = []
    for entry in said.get("tabs", []):
        work = folder / "autosave.ldr"
        if not entry.get("home"):
            journal = str(entry.get("journal", ""))
            work = home.data / journal[len("user://"):] if journal.startswith("user://") else Path("/nonexistent")
        disk = entry.get("disk") or {}
        out.append({"title": str(entry.get("title", "")), "parts": parts_in(work), "dirty": bool(entry.get("dirty")),
                    "file": Path(str(disk.get("path", ""))).name if isinstance(disk, dict) else ""})
    return out


GAP_FLOOR = "BASEPLATE 48 48 2"


def new_floor(home: Home, floor: str) -> None:
    """The floor new models start on, as Settings keeps it (shell.cfg's new_floor; floorrev's gap_starts.py)."""
    home.data.mkdir(parents=True, exist_ok=True)
    path = home.data / "shell.cfg"
    lines = path.read_text().splitlines() if path.is_file() else ["[meta]", "", "version=2", ""]
    lines = [line for line in lines if not line.startswith("new_floor=")]
    if "[shell]" not in lines:
        lines += ["", "[shell]", ""]
    lines.insert(lines.index("[shell]") + 1, 'new_floor="%s"' % floor)
    path.write_text("\n".join(lines) + "\n")


def kept_in_order(lines: list[str], work: list[str]) -> bool:
    """Whether every one of LINES is in WORK, in their order: the file patched,
    not written whole (a whole write puts the parts bottom to top)."""
    at = 0
    for line in work:
        if at < len(lines) and line == lines[at]:
            at += 1
    return at == len(lines)


def wrong_titles(tabs: list[dict]) -> list[str]:
    return [t["title"] for t in tabs if re.fullmatch(r"[0-9a-fA-F ]{20,}", t["title"])
            or re.search(r" \d+$", t["title"]) or (t["title"] == "Untitled" and t["parts"] <= 0)]


def main(argv: list[str]) -> int:
    options = dict(a[2:].split("=", 1) for a in argv[1:] if a.startswith("--") and "=" in a)
    if "out" not in options or not ("app" in options or "source" in options):
        print(__doc__)
        return 2
    out = Path(options["out"]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    command = [str(Path(options["app"]).resolve())] if "app" in options \
        else ["godot", "--path", str(Path(options["source"]).resolve())]
    home = Home(out, command, int(options.get("port", "16940")))
    house = home.model("house.ldr", "My first house.ldr")
    car = home.model("car.ldr", "Red car.ldr")

    print("== 1. a plain start: three bricks, never saved")
    app, relay = home.start(None)
    first = home.session(app)
    print("    session %s; %s" % (first and first.name, call(relay, "clear_model", {})[:120]))
    said = call(relay, "edit_model", {"add": [{"part": "3001", "color": 1, "x": 40 * n, "y": 0, "z": 0}
                                              for n in range(3)]})
    print("    edit_model: %s" % said[:160])
    home.settle(app)
    check("the three bricks are in the session's autosave: %d" % parts_in(first / "autosave.ldr"),
          first is not None and parts_in(first / "autosave.ldr") == 3)
    home.stop(app, relay)

    print("== 2. a start given My first house.ldr, a brick added, not saved")
    app, relay = home.start(house)
    second = home.session(app)
    print("    session %s (the first was %s)" % (second and second.name, first.name))
    said = call(relay, "edit_model", {"add": [{"part": "3001", "color": 4, "x": 2000, "y": 0, "z": 2000}]})
    print("    edit_model: %s" % said[:160])
    home.settle(app)
    print("    its tabs: %s" % tabs_of(home, second))
    home.stop(app, relay)
    check("the file itself is not written: %d parts" % parts_in(house), parts_in(house) == 71)

    print("== 3. a plain start")
    app, relay = home.start(None)
    third = home.session(app)
    tabs = tabs_of(home, third)
    print("    session %s; its tabs: %s" % (third and third.name, tabs))
    check("L1: the three unsaved bricks of the first start are in a tab",
          any(t["parts"] == 3 for t in tabs))
    check("L2: My first house is a tab of its own name, bound to its file, 72 parts, unsaved",
          any(t["title"] == "My first house" and t["file"] == "My first house.ldr" and t["parts"] == 72
              and t["dirty"] for t in tabs))
    check("no tab is called by a hash, a number added, or an empty Untitled: %s" % wrong_titles(tabs),
          bool(tabs) and not wrong_titles(tabs))
    home.stop(app, relay)

    print("== 4. a start given Red car.ldr, not edited")
    app, relay = home.start(car)
    home.stop(app, relay)
    print("== 5. a plain start")
    app, relay = home.start(None)
    fifth = home.session(app)
    tabs = tabs_of(home, fifth)
    print("    session %s; its tabs: %s" % (fifth and fifth.name, tabs))
    check("L2: Red car, never edited, is a tab called Red car with its 61 parts, bound to its file, "
          "with no unsaved dot",
          any(t["title"] == "Red car" and t["file"] == "Red car.ldr" and t["parts"] == 61 and not t["dirty"]
              for t in tabs))
    check("...and the work of the first two starts is still there",
          any(t["parts"] == 3 for t in tabs) and any(t["parts"] == 72 for t in tabs))
    check("no tab is called by a hash, a number added, or an empty Untitled: %s" % wrong_titles(tabs),
          bool(tabs) and not wrong_titles(tabs))
    home.stop(app, relay)

    print("== 6. a home of its own: a start given Red car.ldr alone, not edited, then a plain start")
    alone = Home(out, command, home.port, "home2")
    red = alone.model("car.ldr", "Red car.ldr")
    app, relay = alone.start(red)
    alone.stop(app, relay)
    app, relay = alone.start(None)
    tabs = tabs_of(alone, alone.session(app))
    print("    its tabs: %s" % tabs)
    check("L2: Red car is back, called Red car, with its 61 parts, bound to its file, with no unsaved dot",
          any(t["title"] == "Red car" and t["file"] == "Red car.ldr" and t["parts"] == 61 and not t["dirty"]
              for t in tabs))
    check("no tab is called by a hash, a number added, or an empty Untitled: %s" % wrong_titles(tabs),
          bool(tabs) and not wrong_titles(tabs))
    alone.stop(app, relay)

    print("== 7. a home of its own: a Studio .io given, a brick added, not saved; then Red car.ldr given")
    studio = Home(out, command, home.port, "home3")
    bay = studio.home / "Documents" / "Harbour bay.io"
    shutil.copyfile(ROOT / "tests" / "fixtures" / "studio" / "bay_2025.io", bay)
    red = studio.model("car.ldr", "Red car.ldr")
    app, relay = studio.start(bay)
    said = call(relay, "edit_model", {"add": [{"part": "3001", "color": 4, "x": 2000, "y": 0, "z": 2000}]})
    print("    edit_model: %s" % said[:120])
    studio.settle(app)
    before = tabs_of(studio, studio.session(app))
    print("    its tabs: %s" % before)
    edited = max([t["parts"] for t in before if t["file"] == "Harbour bay.io"] or [-2])
    studio.stop(app, relay)
    app, relay = studio.start(red)
    tabs = tabs_of(studio, studio.session(app))
    print("    its tabs: %s" % tabs)
    check("the .io's unsaved work is still a tab, called Harbour bay, bound to the .io, %d parts, unsaved"
          % edited, edited > 0 and any(t["title"] == "Harbour bay" and t["file"] == "Harbour bay.io"
                                       and t["parts"] == edited and t["dirty"] for t in tabs))
    check("...with Red car beside it", any(t["title"] == "Red car" and t["parts"] == 61 for t in tabs))
    studio.stop(app, relay)

    print("== 8. a home of its own: Lighthouse.ldr, which Brickworks wrote, given alone, not edited; "
          "a plain start; a brick added there")
    beacon = Home(out, command, home.port, "home4")
    light = beacon.model("lighthouse.ldr", "Lighthouse.ldr")
    original = light.read_bytes()
    parts = parts_in(light)
    app, relay = beacon.start(light)
    beacon.settle(app)
    session = beacon.session(app)
    kept = session / "autosave.ldr" if session is not None else Path("/nonexistent")
    check("its autosave, never edited, is the file byte for byte (%d bytes, the file %d)"
          % (kept.stat().st_size if kept.is_file() else -1, len(original)),
          kept.is_file() and kept.read_bytes() == original)
    beacon.stop(app, relay)
    app, relay = beacon.start(None)
    session = beacon.session(app)
    tabs = tabs_of(beacon, session)
    print("    its tabs: %s" % tabs)
    check("Lighthouse is back, called Lighthouse, with its %d parts, bound to its file, with no unsaved dot" % parts,
          any(t["title"] == "Lighthouse" and t["file"] == "Lighthouse.ldr" and t["parts"] == parts
              and not t["dirty"] for t in tabs))
    said = call(relay, "edit_model", {"add": [{"part": "3001", "color": 4, "x": 2000, "y": 0, "z": 2000}]})
    print("    edit_model: %s" % said[:120])
    beacon.settle(app)
    kept = session / "autosave.ldr" if session is not None else Path("/nonexistent")
    work = kept.read_text(errors="replace").split("\n") if kept.is_file() else []
    check("...a brick added there: its work is the file with the brick's line put in, every line of the file "
          "kept as it was, in its order (%d parts)" % parts_in(kept),
          parts_in(kept) == parts + 1 and kept_in_order(original.decode(errors="replace").split("\n"), work))
    beacon.stop(app, relay)
    check("the file itself is not written", light.read_bytes() == original)

    print("== 9. homes of their own: the update over a Lighthouse tab 0.20.5 kept whole, on a 48 x 48 floor that "
          "new models also start on, left with its dot and without")
    whole = (ROOT / "src" / "dev" / "fixtures" / "lighthouse_kept_whole.ldr").read_text().replace(
        "0 !BRICKWORKS FLOOR BASEPLATE 32 32 288", "0 !BRICKWORKS FLOOR " + GAP_FLOOR)
    for dirty in (True, False):
        gap = Home(out, command, home.port, "home5" if dirty else "home6")
        light = gap.model("lighthouse.ldr", "Lighthouse.ldr")
        app, relay = gap.start(light)
        gap.settle(app)
        session = gap.session(app)
        gap.stop(app, relay)
        if session is None:
            check("a session for the given Lighthouse", False)
            continue
        # As 0.20.5 left it: its work written whole, its floor the one new
        # models start on, its dot as the strip showed it.
        (session / "autosave.ldr").write_text(whole)
        said = json.loads((session / "tabs.json").read_text())
        for entry in said.get("tabs", []):
            if entry.get("home"):
                entry["dirty"] = dirty
        (session / "tabs.json").write_text(json.dumps(said))
        new_floor(gap, GAP_FLOOR)
        app, relay = gap.start(None)
        gap.settle(app)
        tabs = tabs_of(gap, gap.session(app))
        print("    left %s: its tabs %s" % ("dotted" if dirty else "with no dot", tabs))
        check("left %s: Lighthouse is back, 84 parts, %s" % ("dotted" if dirty else "with no dot",
                                                            "with the dot" if dirty else "with no dot"),
              any(t["title"] == "Lighthouse" and t["parts"] == 84 and t["dirty"] == dirty for t in tabs))
        gap.stop(app, relay)
        check("...the file itself is not written", light.read_bytes() == (ROOT / "models" / "lighthouse.ldr").read_bytes())
    print("\nreopen_check: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
