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

import json
import os
import socket
import subprocess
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
    for _ in range(100):
        if "functions on" in log.read_text(errors="replace"):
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
