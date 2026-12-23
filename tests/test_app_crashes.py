"""The studio's crashes told by its page, and the page's answer (nullfn, 2026-12-12).

rel-m463 stopped on the owner's loading screen with "RuntimeError: null
function", and again on rel-m462 after the rollback; the reason was in their
console alone. Now src/boot/shell.html, when the engine traps, puts its
screen back with Reload and Start without reopening your last model, and
tells the site once (POST /api/plans?op=crash, api/_crash.js), which keeps it
(supabase/app_crashes.sql) for the owner's /admin (Feedback, Crashes) with no
model, name, address or token in it; tools/web/wasm_frames.py names a
stack's wasm frames. The API runs against the SQL itself in a Postgres of its
own (tests/fixtures/crash/api_check.mjs, as test_feedback.py's), with node's
pg and Postgres found by tools/pgwhere.mjs; without them it fails (skips
only on a box set NO_POSTGRES=1). The rest runs everywhere.
"""

from __future__ import annotations

import functools
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SQL = (ROOT / "supabase/app_crashes.sql").read_text()
SHELL = (ROOT / "src/boot/shell.html").read_text()
API = (ROOT / "api/_crash.js").read_text()
sys.path.insert(0, str(ROOT / "tools/web"))
sys.path.insert(0, str(ROOT / "tools"))
from pgwhere import postgres_env  # noqa: E402


@functools.cache
def api() -> dict:
    env = postgres_env()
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
    assert rule.findall(page) == rule.findall(server) and len(rule.findall(page)) == 7


def test_a_file_of_the_start_that_did_not_come_is_said_in_every_language_and_never_reported():
    # loadsilent (2026-12-23): a wasm that never came left the page at "Fetching parts…" with no word.
    words = ["The studio's engine did not come.", "The studio's own files did not come.", "The parts catalogue did not come.",
             "The site did not have it (404).", "The site answered with an error ({status}).",
             "The connection failed or cut it short.", "Reload to try again.",
             "This is taking longer than it should: nothing has come for {n} s. Still waiting."]
    for said in words:
        assert f'"{said}"' in SHELL.replace(f'"{said}":', ""), said
        assert SHELL.count(f'"{said}":') == 3, said
    # Gone from every table with its last use: the catalogue's old words.
    assert "Brickworks could not fetch its parts catalogue" not in SHELL
    body = re.search(r"\tfunction fetchFailed\(what, address, trouble\) \{(.*?)\n\t\}\n", SHELL, re.S).group(1)
    # Its own Reload, never the stop screen or a report; counted only where counting is allowed.
    assert 'button.id = "load_reload";' in body and "trapScreen" not in body and "crashTold" not in body
    assert "if (mayCount()) {" in body and 'import("/tally.js")' in body
    assert '"studio_failed_" + (gone ? "gone" : what) + "_" + (record.threads ? "threads" : "nothreads")' in body
    # The engine's script, its wasm and pack, and the catalogue all come here.
    assert 'fetchFailed("engine", chosen.at + ".js", "");' in SHELL
    assert 'throw startFile(trouble, "engine", wasm);' in SHELL and 'throw startFile(trouble, "files", pack);' in SHELL
    assert 'fetchFailed("data", GODOT_CONFIG.executable + PACKS.data, state.failed);' in SHELL
    # A stall is said after STALL_MS of nothing, the page's held time not counted, and taken back.
    assert "const STALL_MS = 15000;" in SHELL and "if (held > 250) stallSince += held;" in SHELL


def test_the_trap_screen_is_said_in_every_language():
    words = ["Brickworks stopped. Reload to open it again.",
             "Brickworks stopped while starting. Reload to try again, or start without reopening your last model: it stays kept.",
             "Start without reopening your last model",
             # The report under the buttons (trapgap, 2026-12-23).
             "Details", "Copy details", "Copied", "Send this report",
             "This browser asks us not to count anything, so nothing was sent. Sending this report gives us only the details below: no model, name or address.",
             "Sending this report to Brickworks…",
             "This report was sent to Brickworks: the details below, with no model, name or address.",
             "This report could not be sent. A screenshot of the details below tells us the same."]
    for said in words:
        # Said by the page, and given in German, French and Spanish.
        assert f'"{said}"' in SHELL.replace(f'"{said}":', ""), said
        assert SHELL.count(f'"{said}":') == 3, said
    # A trap is heard from the window, the page's own error and a promise's.
    assert "trapped(event.error, event.message);" in SHELL and "trapped(event.reason, \"\");" in SHELL
    # And from the start's own promise, whose rejection the start handles (trapgap: the owner's Brave start
    # trapped in the engine's main() and the loader only wrote "RuntimeError: null function").
    # Anything else: a file of the start that did not come says which (loadsilent), the rest its own words.
    assert "&& !trapped(error, String(error))) {" in SHELL
    assert "if (error && error.startFile) fetchFailed(error.startFile.what, error.startFile.address, String(error));" in SHELL
    assert "else fail(String(error));" in SHELL
    # Told no, the screen offers Send this report, the person's own press.
    assert 'send.id = "trap_send";' in SHELL and "went(crashSend(crash));" in SHELL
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
