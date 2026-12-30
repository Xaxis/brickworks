"""A local relay writes to the live database only when started --live-db.

tools/web/relay_server.mjs runs the deployment's real functions against the
real database, so a write through it is a write to production: on 2026-12-12 a
first_build run on a relay left https://brickworks.diy/m/SJyGdQQ56K up under
the production links' account. Without --live-db the relay only reads: any
function asked anything but GET, HEAD or OPTIONS answers 403 and says why,
before the function runs. With it, a link made with no account belongs to an
account of the relay's own at a Resend test address, never the production
links' account. Nothing here reaches any database: no write is let through,
and the relay runs with no database named.
"""

from __future__ import annotations

import http.server
import json
import os
import re
import signal
import socket
import subprocess
import threading
import time
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RELAY = ROOT / "tools" / "web" / "relay_server.mjs"


def free_port() -> int:
    with socket.socket() as one:
        one.bind(("127.0.0.1", 0))
        return one.getsockname()[1]


def relay(*args: str) -> tuple[subprocess.Popen, int, Path]:
    port = free_port()
    log = Path(os.environ.get("TMPDIR", "/tmp")) / f"relay_live_db_{port}.log"
    env = {k: v for k, v in os.environ.items() if not k.startswith(("SUPABASE", "UNLISTED", "VERCEL", "RESEND"))}
    started = subprocess.Popen(["node", str(RELAY), str(port), *args], cwd=ROOT, env=env,
                               stdout=log.open("w"), stderr=subprocess.STDOUT, start_new_session=True)
    # Up once its start says what it writes to: the line after "functions on", a write of its own, which a box
    # at load 150 left unwritten when the log was read at the first (n130's merge suite, 12-19).
    for _ in range(100):
        said = log.read_text(errors="replace")
        if "writing to the live database" in said or "reading only:" in said:
            break
        time.sleep(0.1)
    return started, port, log


def ask(port: int, method: str, path: str) -> tuple[int, str]:
    asked = urllib.request.Request(f"http://127.0.0.1:{port}{path}", method=method, data=b"{}" if method != "GET" else None,
                                   headers={"content-type": "application/json"})
    try:
        with urllib.request.urlopen(asked, timeout=20) as reply:
            return reply.status, reply.read().decode()
    except urllib.error.HTTPError as refused:
        return refused.code, refused.read().decode()


def test_a_relay_not_started_live_db_refuses_every_write_and_says_why() -> None:
    started, port, log = relay()
    try:
        for method, path in (("POST", "/api/share?op=unlisted"), ("POST", "/api/otp"), ("DELETE", "/api/share?id=x"),
                             ("POST", "/api/account?op=delete"), ("PUT", "/api/collection")):
            code, body = ask(port, method, path)
            assert code == 403 and "--live-db" in json.loads(body)["error"], (method, path, code, body)
        said = log.read_text()
        assert said.count("refused: this relay only reads") == 1, said
        assert "reading only: start it --live-db" in said, said
    finally:
        started.terminate()
        started.wait(timeout=20)


def test_started_live_db_its_links_are_an_account_of_its_own_at_resend_dev() -> None:
    started, port, log = relay("--live-db")
    try:
        said = log.read_text()
        assert "writing to the live database (--live-db)" in said, said
        assert "links made with no account belong to delivered+bw-relaylinks-" in said and "@resend.dev" in said, said
    finally:
        started.terminate()
        started.wait(timeout=20)


class FakeProject(http.server.BaseHTTPRequestHandler):
    """A database of this test's own: its admin API lists the relay's links account once the test names it, and
    answers that account's delete a second late, as the real one can be."""

    asked: list[str] = []
    user: dict | None = None

    def log_message(self, *_args) -> None:
        pass

    def answer(self, body: str) -> None:
        data = body.encode()
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self) -> None:
        FakeProject.asked.append(f"GET {self.path}")
        if self.path.startswith("/auth/v1/admin/users"):
            return self.answer(json.dumps({"users": [FakeProject.user] if FakeProject.user else []}))
        self.answer("[]")

    def do_POST(self) -> None:
        self.rfile.read(int(self.headers.get("content-length") or 0))
        FakeProject.asked.append(f"POST {self.path}")
        self.answer("false" if self.path.endswith("/rpc/oc_connect_leaving") else "[]")

    def do_DELETE(self) -> None:
        self.rfile.read(int(self.headers.get("content-length") or 0))
        if self.path.startswith("/auth/v1/admin/users/"):
            time.sleep(1.5)
        FakeProject.asked.append(f"DELETE {self.path}")
        self.answer("{}")

    do_PATCH = do_POST


def test_stopped_by_a_signal_it_erases_its_links_account_before_it_exits() -> None:
    """12-16 (uxaudit14): a --live-db relay stopped with TERM exited before its links account's delete ran, and
    the account's three links stayed up on the live database. Its end is now awaited, and erases the account
    as Delete account does: its models first, then the account."""
    project = http.server.ThreadingHTTPServer(("127.0.0.1", 0), FakeProject)
    threading.Thread(target=project.serve_forever, daemon=True).start()
    FakeProject.asked, FakeProject.user = [], None
    port = free_port()
    log = Path(os.environ.get("TMPDIR", "/tmp")) / f"relay_live_db_end_{port}.log"
    env = {k: v for k, v in os.environ.items()
           if not k.startswith(("SUPABASE", "UNLISTED", "VERCEL", "RESEND", "ADMISSION", "BRICKWORKS_BILLING"))}
    env |= {"SUPABASE_URL": f"http://127.0.0.1:{project.server_address[1]}", "SUPABASE_SECRET_KEY": "not-a-key"}
    started = subprocess.Popen(["node", str(RELAY), str(port), "--live-db"], cwd=ROOT, env=env,
                               stdout=log.open("w"), stderr=subprocess.STDOUT, start_new_session=True)
    try:
        # The relay prints its ready line and then, in a second write, the links account's address: wait for the
        # second, or a loaded box reads between the two, as relay() above already knows (picguess's merge, 12-30).
        for _ in range(200):
            if "writing to the live database" in log.read_text(errors="replace"):
                break
            time.sleep(0.1)
        said = log.read_text()
        email = re.search(r"delivered\+bw-relaylinks-[0-9a-f]{6}-\d+-[0-9a-f]+@resend\.dev", said)
        assert email, said
        account = "0b1c2d3e-4f50-4617-8899-aabbccddeeff"
        FakeProject.user = {"id": account, "email": email.group(0), "created_at": "2026-12-16T00:00:00Z"}
        started.send_signal(signal.SIGTERM)
        assert started.wait(timeout=30) == 0
        asked = FakeProject.asked
        assert f"DELETE /auth/v1/admin/users/{account}" in asked, asked
        assert any(one.startswith(f"GET /rest/v1/shared_models?owner=eq.{account}") for one in asked), asked
        assert "links account erased" in log.read_text(), log.read_text()
    finally:
        if started.poll() is None:
            started.kill()
            started.wait(timeout=20)
        project.shutdown()
