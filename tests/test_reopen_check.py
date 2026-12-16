"""tools/release/reopen_check.py drives only the app it started.

Desktop 0.20.1's tar.xz and AppImage smokes ran at once on one port, and
each run placed bricks in and read answers from the other's app: L1 and L2
failed on packages that keep both. A start now refuses a port another
program answers on, waits until its own process listens there, and never
leaves its app running when it gives up. These play the app with a small
script.
"""

from __future__ import annotations

import socket
import subprocess
import sys
import time
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "release"))

import reopen_check  # noqa: E402

pytestmark = pytest.mark.skipif(not Path("/proc/net/tcp").exists(), reason="reads /proc (Linux)")


def _free() -> int:
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        return probe.getsockname()[1]


def _app(tmp_path: Path, body: str) -> list[str]:
    script = tmp_path / "app.py"
    script.write_text("import socket, sys, time\nport = int(sys.argv[-1].split('=')[1])\n" + body)
    return [sys.executable, str(script)]


def _refusal(home: reopen_check.Home) -> str:
    try:
        home.start(None)
    except RuntimeError as refused:
        return str(refused)
    return "(started)"


def test_a_port_another_program_holds_is_refused_before_the_start(tmp_path):
    with socket.socket() as held:
        held.bind(("127.0.0.1", 0))
        held.listen()
        port = held.getsockname()[1]
        said = _refusal(reopen_check.Home(tmp_path, _app(tmp_path, "time.sleep(60)\n"), port))
    assert said.startswith("port %d is taken before start 1" % port), said
    assert not (tmp_path / "home_start1.log").exists()


def test_an_app_that_finds_its_port_taken_is_stopped_at_once(tmp_path):
    # As the app says it (command_socket.gd), then lives on headless.
    body = ("open(sys.argv[0] + '.pid', 'w').write(str(__import__('os').getpid()))\n"
            "print('ERROR: command socket: port %d is not available (Already in use).' % port, flush=True)\n"
            "time.sleep(120)\n")
    began = time.time()
    said = _refusal(reopen_check.Home(tmp_path, _app(tmp_path, body), _free()))
    assert "never listened" in said and "another program took the port" in said, said
    assert time.time() - began < 20
    pid = int((tmp_path / "app.py.pid").read_text())
    assert not Path("/proc/%d" % pid).exists(), "the app was left running"


def test_listens_is_the_process_s_own_socket_not_any_answer(tmp_path):
    port = _free()
    owner = subprocess.Popen(_app(tmp_path, "s = socket.socket(); s.bind(('127.0.0.1', port)); s.listen()\n"
                                            "time.sleep(60)\n") + ["--mcp=%d" % port])
    other = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(60)"])
    try:
        began = time.time()
        while not reopen_check.listening(port) and time.time() - began < 10:
            time.sleep(0.1)
        assert reopen_check.listens(owner.pid, port)
        assert not reopen_check.listens(other.pid, port)
        assert not reopen_check.listens(owner.pid, _free())
    finally:
        owner.kill()
        other.kill()
        owner.wait()
        other.wait()
