"""The studio's crashes told by its page, and the page's answer (nullfn, 2026-12-12).

rel-m463 stopped on the owner's loading screen with "RuntimeError: null
function", and again on rel-m462 after the rollback; the reason was in their
console alone. Now src/boot/shell.html, when the engine traps, puts its
screen back with Reload and Start without reopening your last model, and
tells the site once (POST /api/plans?op=crash, api/_crash.js), which keeps it
(supabase/app_crashes.sql) for the owner's /admin (Feedback, Crashes) with no
model, name, address or token in it; tools/web/wasm_frames.py names a
stack's wasm frames. The API runs against the SQL itself in a Postgres of its
own (tests/fixtures/crash/api_check.mjs, as test_feedback.py's), when node's
pg and Postgres are here; the rest runs everywhere.
"""

from __future__ import annotations

import functools
import glob
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SQL = (ROOT / "supabase/app_crashes.sql").read_text()
SHELL = (ROOT / "src/boot/shell.html").read_text()
API = (ROOT / "api/_crash.js").read_text()
sys.path.insert(0, str(ROOT / "tools/web"))


def _postgres() -> dict | None:
    pg_module = os.environ.get("PG_MODULE") or "/tmp/pg/node_modules/pg/lib/index.js"
    pg_bin = os.environ.get("PG_BIN") or next(iter(sorted(glob.glob(os.path.expanduser(
        "~/Projects/admission.sh/node_modules/.pnpm/@embedded-postgres+linux-x64@*/node_modules/"
        "@embedded-postgres/linux-x64/native/bin")))), "")
    if shutil.which("node") is None or not Path(pg_module).exists() or not (Path(pg_bin) / "postgres").exists():
        return None
    return {**os.environ, "PG_MODULE": pg_module, "PG_BIN": pg_bin}


@functools.cache
def api() -> dict | None:
    env = _postgres()
    if env is None:
        return None
    done = subprocess.run(["node", "tests/fixtures/crash/api_check.mjs"], cwd=ROOT, env=env, capture_output=True,
                          text=True, timeout=180)
    assert done.returncode == 0, done.stderr[-3000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_tables_are_the_servers_alone():
    for table in ("app_crashes", "app_crash_tries"):
        assert f"alter table public.{table} enable row level security;" in SQL
        assert f"revoke all on public.{table} from public, anon, authenticated, service_role;" in SQL
    for function in ("app_crash_send", "app_crashes_list", "app_crashes_sweep"):
        assert re.search(rf"revoke all on function public\.{function}\(.*?\)\s+from public, anon, authenticated;", SQL, re.S)
        assert re.search(rf"grant execute on function public\.{function}\(.*?\)\s+to service_role;", SQL, re.S)
        assert re.search(rf"create or replace function public\.{function}\(.*?security definer\s+set search_path = ''", SQL, re.S)
    # Only additions: nothing dropped, altered away or deleted but its own.
    assert not re.search(r"\bdrop\b", SQL, re.I)


def test_a_crash_is_kept_plain_and_rated():
    said = api()
    if said is None:
        return
    assert said["sent"] == {"status": 200, "json": {"id": 1}}
    assert said["no_message"]["status"] == 422 and said["get"]["status"] == 405
    # Three an hour from one place (the first was one of them), then 429; another place goes on.
    assert said["rate"] == [200, 200, 429] and said["other_place"] == 200
    assert said["stranger"]["status"] == 401
    first = [one for one in said["list"]["json"]["crashes"] if one["id"] == 1][0]
    assert first["message"] == "RuntimeError: null function" and first["stage"] == "starting"
    assert first["build"] == "91771fadb" and first["page"] == "/app" and "Apple M2" in first["gpu"]
    assert "wasm-function[12345]:0x1a2b3c" in first["stack"]
    kept = json.dumps(first)
    # No address, token, name in quotes or address query, wherever it was sent.
    for gone in ("ada@example.com", "a@b.co", "eyJhbGci", "abcdefghijklmnopqrstuvwxyz0123456789ABCD", "secret castle",
                 "copy=AbCdEfGhIj", "token="):
        assert gone not in kept, gone
    assert "<email>" in first["lines"] and "<token>" in first["lines"]
    assert set(first["details"]) == {"reached", "threads", "signed_in", "width", "note"}
    # A check's (headless Chrome) is the checks' list only.
    assert all(not one["test"] for one in said["list"]["json"]["crashes"])
    assert any(one["test"] for one in said["list_tests"]["json"]["crashes"])
    # Before the SQL: words, never a crash.
    assert said["no_sql_send"]["status"] == 503
    assert said["no_sql_list"] == {"status": 200, "json": {"crashes": [], "said": "app_crashes.sql is not applied here"}}


def test_the_page_and_the_server_take_out_the_same():
    """The page's crashPlain and the server's plain are one set of rules."""
    page = re.search(r"function crashPlain\(text\) \{(.*?)\n\t\}", SHELL, re.S).group(1)
    server = re.search(r"export function plain\(text\) \{(.*?)\n\}", API, re.S).group(1)
    rule = re.compile(r"\.replace\((/.*?/g)")
    assert rule.findall(page) == rule.findall(server) and len(rule.findall(page)) == 6


def test_the_trap_screen_is_said_in_every_language():
    words = ["Brickworks stopped. Reload to open it again.",
             "Brickworks stopped while starting. Reload to try again, or start without reopening your last model: it stays kept.",
             "Start without reopening your last model"]
    for said in words:
        # Said by the page, and given in German, French and Spanish.
        assert said in SHELL
        assert SHELL.count(f'"{said}":') == 3, said
    # A trap is heard from the window, the page's own error and a promise's.
    assert "trapped(event.error, event.message);" in SHELL and "trapped(event.reason, \"\");" in SHELL
    # Start without reopening: a new tab's session, nothing the address opened.
    assert 'here.searchParams.set("new", "");' in SHELL
    # Never sent where the page's counting is told no, nor by a driven browser that did not ask.
    assert 'kept("brickworks.counting") === "no"' in SHELL and 'kept("brickworks.crash.check") === "1"' in SHELL


def _module() -> tuple[bytes, str]:
    """A wasm of two imported functions and three of its own, the second
    calling the first import, and the godot.js line that names the imports."""
    def leb(n: int) -> bytes:
        out = bytearray()
        while True:
            byte = n & 0x7F
            n >>= 7
            out.append(byte | (0x80 if n else 0))
            if not n:
                return bytes(out)

    def section(sid: int, body: bytes) -> bytes:
        return bytes([sid]) + leb(len(body)) + body

    def name(text: str) -> bytes:
        return leb(len(text)) + text.encode()

    types = section(1, leb(1) + b"\x60\x00\x00")
    imports = section(2, leb(2) + name("a") + name("q") + b"\x00" + leb(0) + name("a") + name("r") + b"\x00" + leb(0))
    functions = section(3, leb(3) + leb(0) * 3)
    bodies = [b"\x00\x0b", b"\x00\x10\x00\x0b", b"\x00\x01\x01\x0b"]
    code = section(10, leb(3) + b"".join(leb(len(body)) + body for body in bodies))
    return b"\0asm\x01\0\0\0" + types + imports + functions + code, "var wasmImports={q:_glDrawElements,r:_godot_js_fs_read};"


def test_wasm_frames_names_imports_and_the_engines_own(tmp_path=None):
    import wasm_frames
    data, script = _module()
    module = wasm_frames.Module(data, wasm_frames.import_names(script))
    assert module.imports == ["a.q (_glDrawElements)", "a.r (_godot_js_fs_read)"]
    assert len(module.bodies) == 3
    start, end = module.bodies[1]
    said = wasm_frames.describe(module, [(1, None), (3, start + 1), (4, 1), (9, None)], {3: "_ZN4Node9add_childEv"})
    assert said[0] == "2 imported functions, 3 of the engine's own"
    assert said[1] == "#0 wasm-function[1]  import a.r (_godot_js_fs_read)"
    assert said[2].startswith(f"#1 wasm-function[3]:0x{start + 1:x}  $1  {end - start} bytes  offset inside its body")
    assert "calls: a.q (_glDrawElements)" in said[2]
    assert "Node::add_child()" in said[2] or "_ZN4Node9add_childEv" in said[2]
    assert "OFFSET OUTSIDE ITS BODY" in said[3]
    assert "not in this template" in said[4]
    assert wasm_frames.frames_of("x wasm-function[12]:0xAb y wasm-function[7] z") == [(12, 0xAB), (7, None)]
