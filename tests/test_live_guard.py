"""No script under tools/web reaches the live site unless told --live.

brickworks.diy is production. On 2026-12-12 two runs made accounts there
without meaning to: the engine's probes fell back to it (src/net/deployment.gd,
held by src/dev/liveguard_probe.gd) and the flows default to it
(`args.url || "https://brickworks.diy/app"`). tools/web/live_guard.mjs, which
browser.mjs and session.mjs import first, refuses it: an argument naming it
exits 2 before anything is made, node's own fetch of it is rejected, and every
Chromium started with SOFTWARE resolves its hosts to nothing, while a route a
flow answers itself (docs_shots_flow's site at brickworks.diy's address) still
answers. --live lets each through. None of these asks the network: the
fetches go to a stand-in, and the browser's page is at port 16650 of the live
host, where nothing answers even if the guard failed (port 9, which Chromium
calls unsafe, is refused before any name is looked up).
"""

from __future__ import annotations

import json
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "tools" / "web"
GUARD = WEB / "live_guard.mjs"
PLAYWRIGHT = WEB / "node_modules" / "playwright"
SAID = "flow: the live site is refused; pass --live"


def run(tmp_path: Path, body: str, *args: str, timeout: int = 60) -> subprocess.CompletedProcess:
    """[body] as a script of its own in tmp_path, run with [args] as a flow's."""
    script = tmp_path / "flow.mjs"
    script.write_text(body)
    return subprocess.run(["node", str(script), *args], cwd=WEB, capture_output=True, text=True, timeout=timeout)


def test_a_flow_pointed_at_the_live_site_refuses_before_anything_is_made(tmp_path: Path) -> None:
    body = f'import {json.dumps(str(GUARD))};\nconsole.log("went on");\n'
    for pointed in ("--url=https://brickworks.diy/app", "--origin=https://www.brickworks.diy",
                    "--arm=live=https://brickworks.diy/app", "https://brickworks.diy/m/abc"):
        refused = run(tmp_path, body, pointed, "--out=x")
        assert refused.returncode == 2 and "went on" not in refused.stdout, (pointed, refused.stdout, refused.stderr)
        assert refused.stderr.count(SAID) == 1, (pointed, refused.stderr)
    for elsewhere in (["--url=http://127.0.0.1:16650/app"], ["--url=https://brickworks-abc-xaxis-projects.vercel.app"],
                      ["--url=https://notbrickworks.diy"], ["--url=https://brickworks.diy/app", "--live"]):
        went = run(tmp_path, body, *elsewhere)
        assert went.returncode == 0 and "went on" in went.stdout and SAID not in went.stderr, (elsewhere, went.stderr)


FETCHES = """
const asked = [];
globalThis.fetch = async (input) => { asked.push(String(input?.url ?? input)); return new Response("stand-in"); };
const guard = await import(%s);
const said = {};
for (const address of ["https://brickworks.diy/api/otp", "https://api.brickworks.diy/x", "http://127.0.0.1:16651/api/otp"]) {
  try { said[address] = await (await fetch(address)).text(); } catch (error) { said[address] = String(error.message); }
}
try { said.request = await (await fetch(new Request("https://brickworks.diy/api/account"))).text(); }
catch (error) { said.request = String(error.message); }
console.log(JSON.stringify({ said, asked, live: guard.LIVE }));
"""


def fetches(tmp_path: Path, *args: str) -> dict:
    done = run(tmp_path, FETCHES % json.dumps(str(GUARD)), *args)
    assert done.returncode == 0, done.stderr
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_node_fetch_of_the_live_site_is_refused_and_any_other_goes_through(tmp_path: Path) -> None:
    refused = fetches(tmp_path)
    assert refused["asked"] == ["http://127.0.0.1:16651/api/otp"], refused
    for address in ("https://brickworks.diy/api/otp", "https://api.brickworks.diy/x"):
        assert refused["said"][address].startswith(SAID), refused
    assert refused["said"]["request"].startswith(SAID), refused
    allowed = fetches(tmp_path, "--live")
    assert allowed["live"] is True and len(allowed["asked"]) == 4, allowed
    assert all(value == "stand-in" for value in allowed["said"].values()), allowed


BROWSER = """
import { launch, SOFTWARE, NO_PROVIDERS, oneResolverRule } from %s;
const said = { args: oneResolverRule([...SOFTWARE, ...NO_PROVIDERS, "--host-resolver-rules=MAP example.test ~NOTFOUND"]) };
const browser = await launch({ signedOut: true });
const context = await browser.newContext();
await context.route("https://routed.brickworks.diy/**", (route) => route.fulfill({ status: 200, body: "answered here" }));
const page = await context.newPage();
try { await page.goto("http://brickworks.diy:16650/", { timeout: 8000 }); said.page = "loaded"; }
catch (error) { said.page = String(error.message).split("\\n")[0]; }
const routed = await context.newPage();
await routed.goto("https://routed.brickworks.diy/x");
said.routed = await routed.textContent("body");
await browser.close();
console.log(JSON.stringify(said));
"""


@pytest.mark.skipif(not PLAYWRIGHT.exists(), reason="no Playwright in tools/web/node_modules")
def test_every_browser_resolves_the_live_site_to_nothing_but_routes_still_answer(tmp_path: Path) -> None:
    done = run(tmp_path, BROWSER % json.dumps(str(WEB / "browser.mjs")), timeout=180)
    assert done.returncode == 0, done.stderr[-2000:]
    said = json.loads(done.stdout.strip().splitlines()[-1])
    rules = [a for a in said["args"] if a.startswith("--host-resolver-rules=")]
    # One switch, as Chromium keeps only the last: the live site's, the
    # providers' and a flow's own all in it.
    assert len(rules) == 1, said["args"]
    for rule in ("MAP brickworks.diy ~NOTFOUND", "MAP *.brickworks.diy ~NOTFOUND", "MAP accounts.google.com ~NOTFOUND",
                 "MAP example.test ~NOTFOUND"):
        assert rule in rules[0], rules
    assert "ERR_NAME_NOT_RESOLVED" in said["page"], said
    assert said["routed"] == "answered here", said
