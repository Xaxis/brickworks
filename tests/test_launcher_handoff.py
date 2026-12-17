"""A Linux package's launcher hands a second open to the window that is up.

tools/release.py's launcher (HAND_OFF_SH) runs before the engine starts its
window, which took 31 s of a second start's 37 on the walk's box (deskfiles,
desktopwalk 5). With a studio window up (a session held by a live process
whose inbox's listener holds that process's id), the one file or link it was
given is renamed into that window's inbox and waited on; taken, the launcher
ends without starting the app. These play the window with a live process and
a thread that takes what lands in its inbox, as src/parts/desk_handoff.gd
does, and the app with a script that says it was started.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import threading
import time
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import release  # noqa: E402


class Window:
    """A studio window up: its session held by a live process, listening, and
    (taking) a thread that takes each request from its inbox."""

    def __init__(self, home: Path, name: str = "abcdef", taking: bool = True, kind: str = "sessions") -> None:
        self.process = subprocess.Popen(["sleep", "60"])
        if kind == "viewers":
            name = str(self.process.pid)
        session = home / ".local/share/godot/app_userdata/Brickworks" / kind / name
        (session / "held").mkdir(parents=True)
        (session / "inbox").mkdir()
        (session / "held" / "pid").write_text(str(self.process.pid))
        (session / "inbox" / "listener").write_text(str(self.process.pid))
        (session / "front").write_text("1")
        self.inbox = session / "inbox"
        self.taken: list[dict] = []
        self.stop = False
        self.thread = threading.Thread(target=self._take, daemon=True) if taking else None
        if self.thread:
            self.thread.start()

    def _take(self) -> None:
        while not self.stop:
            for request in self.inbox.glob("*.json"):
                mine = request.with_suffix(".taken")
                try:
                    request.rename(mine)
                except OSError:
                    continue
                self.taken.append(json.loads(mine.read_text()))
                mine.unlink()
            time.sleep(0.02)

    def left(self) -> list[str]:
        return sorted(p.name for p in self.inbox.iterdir() if p.name != "listener")

    def close(self) -> None:
        self.stop = True
        self.process.kill()
        self.process.wait()


@pytest.fixture
def place(tmp_path: Path) -> tuple[Path, Path, Path]:
    """A home (its name with a space), the launcher, and the file the app
    stand-in writes when it is started."""
    home = tmp_path / "a home"
    home.mkdir()
    app = tmp_path / "app.sh"
    app.write_text('#!/bin/sh\necho "started $*" >> "%s/started.txt"\n' % tmp_path)
    app.chmod(0o755)
    script = tmp_path / "brickworks"
    script.write_text(release.launcher('"%s"' % app, "a test's launcher"))
    script.chmod(0o755)
    return home, script, tmp_path / "started.txt"


# A start the launcher did not hold: under its 5 s wait by a margin a loaded box
# keeps (1-2 s ceilings broke at load ~150, rel-m486's gate, 12-16).
NO_WAIT = 4.0


def run(home: Path, script: Path, *args: str, cwd: Path | None = None) -> tuple[int, float]:
    env = {"HOME": str(home), "PATH": os.environ["PATH"]}
    began = time.monotonic()
    done = subprocess.run([str(script), *args], env=env, cwd=cwd, timeout=30)
    return done.returncode, time.monotonic() - began


def test_a_file_is_handed_to_the_window_up(place) -> None:
    home, script, started = place
    window = Window(home)
    try:
        model = home / "Red \"car\" \\ one.ldr"
        model.write_text("0 Car\n")
        code, took = run(home, script, str(model))
        assert code == 0 and took < NO_WAIT, (code, took)
        assert not started.exists(), "the app was started as well"
        assert window.taken == [{"arg": str(model), "from": window.taken[0]["from"]}]
        assert window.left() == []
    finally:
        window.close()


def test_a_relative_path_is_handed_whole(place) -> None:
    home, script, started = place
    window = Window(home)
    try:
        (home / "Bay.io").write_bytes(b"PK")
        code, _took = run(home, script, "Bay.io", cwd=home)
        assert code == 0 and not started.exists()
        assert window.taken[0]["arg"] == str(home / "Bay.io")
    finally:
        window.close()


def test_a_link_is_handed_as_it_is(place) -> None:
    home, script, started = place
    window = Window(home)
    try:
        code, _took = run(home, script, "brickworks://brickworks.diy/m/AbCdEfGh12")
        assert code == 0 and not started.exists()
        assert window.taken[0]["arg"] == "brickworks://brickworks.diy/m/AbCdEfGh12"
    finally:
        window.close()


def test_a_file_goes_to_a_viewer_when_no_studio_window_is_up(place) -> None:
    # desktopwalk2 L3: with only a link's viewer up, a double-clicked model
    # started a whole studio stacked over it. The viewer listens in
    # viewers/<pid>/ (DeskHandoff.listen_viewer) and opens it in the studio.
    home, script, started = place
    viewer = Window(home, kind="viewers")
    try:
        model = home / "Red car.ldr"
        model.write_text("0 Car\n")
        code, took = run(home, script, "file://" + str(model).replace(" ", "%20"))
        assert code == 0 and took < NO_WAIT, (code, took)
        assert not started.exists(), "the app was started as well"
        assert viewer.taken[0]["arg"] == "file://" + str(model).replace(" ", "%20")
    finally:
        viewer.close()


def test_a_studio_window_comes_before_a_viewer(place) -> None:
    home, script, started = place
    viewer = Window(home, kind="viewers")
    window = Window(home)
    try:
        # The viewer in front since: a studio window up takes it all the same.
        os.utime(viewer.inbox.parent / "front", (time.time() + 60, time.time() + 60))
        code, _took = run(home, script, str(home / "x.ldr"))
        assert code == 0 and not started.exists()
        assert len(window.taken) == 1 and viewer.taken == []
    finally:
        viewer.close()
        window.close()


def test_a_link_is_never_handed_to_a_viewer(place) -> None:
    home, script, started = place
    viewer = Window(home, kind="viewers")
    try:
        code, took = run(home, script, "brickworks://brickworks.diy/m/AbCdEfGh12")
        assert code == 0 and took < NO_WAIT and started.exists()
        assert viewer.taken == []
    finally:
        viewer.close()


def test_no_window_up_starts_the_app_at_once(place) -> None:
    home, script, started = place
    code, took = run(home, script, str(home / "x.ldr"))
    assert code == 0 and took < NO_WAIT, took
    assert started.read_text().strip() == "started %s" % (home / "x.ldr")


def test_a_window_gone_is_no_window(place) -> None:
    home, script, started = place
    window = Window(home)
    window.close()
    code, took = run(home, script, str(home / "x.ldr"))
    assert code == 0 and took < NO_WAIT and started.exists()
    assert window.left() == []


def test_a_window_that_takes_nothing_is_waited_on_then_the_app_starts(place) -> None:
    home, script, started = place
    window = Window(home, taking=False)
    try:
        code, took = run(home, script, str(home / "x.ldr"))
        # At least the launcher's 5 s wait. The ceiling only catches a wait that
        # never ends: the wait is short sleeps, which stretch on a loaded box
        # (12.4 s at load ~150 held rel-m486's gate, 12-16; 5.7 s alone).
        assert code == 0 and 4.5 < took < 25.0, took
        assert started.exists(), "the app was never started"
        assert window.left() == [], "the request was left in the inbox"
    finally:
        window.close()


@pytest.mark.parametrize("args", ["", "-- --new-session", "a.ldr b.ldr", "--headless"])
def test_anything_but_one_file_or_link_starts_the_app(place, args: str) -> None:
    home, script, started = place
    window = Window(home)
    try:
        code, took = run(home, script, *args.split())
        assert code == 0 and took < NO_WAIT and started.exists()
        assert window.taken == []
    finally:
        window.close()


def _tar_folder(tmp_path: Path) -> tuple[Path, Path, Path]:
    """An unpacked .tar.xz as build_linux lays it: the launcher (TAR_LAUNCHER)
    beside a program that says it was started, in a folder with a space."""
    folder = tmp_path / "My apps" / "Brickworks-9.9.9-linux-x86_64"
    folder.mkdir(parents=True)
    program = folder / "brickworks.x86_64"
    program.write_text('#!/bin/sh\necho "started $*" >> "%s/started.txt"\n' % tmp_path)
    program.chmod(0o755)
    runner = folder / release.TAR_LAUNCHER
    runner.write_text(release.tar_launcher())
    runner.chmod(0o755)
    return folder, runner, tmp_path / "started.txt"


def test_the_tar_xz_launcher_hands_a_second_open_over(tmp_path: Path) -> None:
    # desktopwalk2 L3: the .tar.xz's menu entry ran the program itself, a
    # whole engine start for every second open (13.5 s); its entry now runs
    # this launcher (src/boot/desktop_entry.gd DesktopEntry.command).
    home = tmp_path / "a home"
    home.mkdir()
    _folder, runner, started = _tar_folder(tmp_path)
    window = Window(home)
    try:
        model = home / "Red car.ldr"
        model.write_text("0 Car\n")
        code, took = run(home, runner, str(model))
        assert code == 0 and took < NO_WAIT, (code, took)
        assert not started.exists(), "the program was started as well"
        assert window.taken[0]["arg"] == str(model)
    finally:
        window.close()


def test_the_tar_xz_launcher_starts_the_program_beside_it_through_a_link(tmp_path: Path) -> None:
    # No window up: the program beside the launcher's real path, its
    # arguments as given, run through a link to it as from ~/bin.
    home = tmp_path / "a home"
    home.mkdir()
    _folder, runner, started = _tar_folder(tmp_path)
    linked = tmp_path / "bin" / "brickworks"
    linked.parent.mkdir()
    linked.symlink_to(runner)
    code, took = run(home, linked, str(home / "x.ldr"))
    assert code == 0 and took < NO_WAIT, took
    assert started.read_text().strip() == "started %s" % (home / "x.ldr")


def test_the_app_names_the_tar_xz_launcher_as_release_py_lays_it() -> None:
    # The entry --install-desktop writes runs DesktopEntry.LAUNCHER beside
    # the program: the file build_linux writes there.
    source = (ROOT / "src" / "boot" / "desktop_entry.gd").read_text()
    assert 'const LAUNCHER := "%s"' % release.TAR_LAUNCHER in source
    built = (ROOT / "tools" / "release.py").read_text()
    assert "(folder / TAR_LAUNCHER).write_text(tar_launcher())" in built
    assert release.HAND_OFF_SH in release.tar_launcher()


def test_the_launcher_draws_a_thumbnail_from_a_data_folder_of_its_own(tmp_path: Path) -> None:
    # desktopwalk2 L4: the AppImage registered no thumbnailer. Add to apps
    # menu now writes one whose Exec is the AppImage's (or the .tar.xz
    # launcher's) --thumbnail MODEL PICTURE SIZE (DesktopEntry.thumbnailer_for):
    # the app headless, its data, settings and cache a folder made for it and
    # removed after, its exit the launcher's; never handed to a window up.
    home = tmp_path / "a home"
    home.mkdir()
    app = tmp_path / "app.sh"
    app.write_text('#!/bin/sh\necho "$* | $XDG_DATA_HOME | $XDG_CONFIG_HOME | $XDG_CACHE_HOME" > "%s/drew.txt"\n'
                   'test -d "$XDG_DATA_HOME" || exit 9\nexit 3\n' % tmp_path)
    app.chmod(0o755)
    script = tmp_path / "brickworks"
    script.write_text(release.launcher('"%s"' % app, "a test's launcher"))
    script.chmod(0o755)
    window = Window(home)
    try:
        code, _took = run(home, script, "--thumbnail", "/tmp/in.ldr", "/tmp/out.png", "128")
        args, data, config, cache = (tmp_path / "drew.txt").read_text().strip().split(" | ")
        assert code == 3, code
        assert args == "--headless --thumbnail /tmp/in.ldr /tmp/out.png 128"
        assert Path(data).name.startswith("brickworks-thumbnail.") and data == config == cache
        assert not Path(data).exists(), "its data folder was left"
        assert window.taken == []
        run(home, script, "--thumbnail", "/tmp/in.ldr", "/tmp/out.png")
        assert (tmp_path / "drew.txt").read_text().split(" | ")[0].endswith(" 256"), "no size: 256"
    finally:
        window.close()
