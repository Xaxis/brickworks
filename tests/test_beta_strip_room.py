"""The beta strip's room, decided before a page is drawn (2026-11-23).

A set's page on a phone held 48 px at its top for the beta strip, then let it
go half a second in, when the server said the beta was off (checkdrift). Each
page the server makes now says the beta in its head, just before
web/theme.js (api/_settings.js sayBeta), so theme.js holds the room or holds
none before the first frame. tools/web/betahome_flow.mjs --only=steady
watches the header's top over the first second in a browser; this file holds
what the server writes.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
THEME = '<script src="/theme.js"></script>'
PAGES = ["/m/DesignAbc1", "/de/m/DesignAbc1", "/library/set/30476-1", "/u/design-tester", "/c/ListAbcde1",
         "/talk", "/challenge"]


def pages(beta: str, *paths: str) -> list[dict] | None:
    """Each of [paths] as the server makes it, with the project's beta
    [beta] and no switch set in the console: {status, html}."""
    if shutil.which("node") is None:
        return None
    script = (
        f"process.env.BRICKWORKS_BETA = {json.dumps(beta)};"
        "const s = await import('./tools/web/design_stand_in.mjs');"
        "const out = [];"
        f"for (const path of {json.dumps(list(paths))}) {{ const r = await s.serverPage('api', path);"
        "  out.push({ status: r.status, html: r.html }); }"
        "console.log(JSON.stringify(out));"
    )
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, check=True)
    return json.loads(done.stdout.strip().splitlines()[-1])


def said(html: str) -> list[str]:
    return re.findall(r'<meta name="brickworks-beta" content="([a-z]+)" data-at="[0-9]{13}">', html)


def test_each_page_the_server_makes_says_the_beta_just_before_theme_js() -> None:
    for beta in ("open", "off"):
        answered = pages(beta, *PAGES)
        if answered is None:
            return
        for path, page in zip(PAGES, answered):
            assert page["status"] == 200, (beta, path, page["status"])
            assert said(page["html"]) == [beta], (beta, path, said(page["html"]))
            assert re.search(f'<meta name="brickworks-beta" content="{beta}" data-at="[0-9]{{13}}">\n{re.escape(THEME)}',
                             page["html"]), (beta, path)


def test_an_embeds_card_says_nothing_of_it() -> None:
    answered = pages("open", "/m/DesignAbc1/embed")
    if answered is None:
        return
    assert answered[0]["status"] == 200 and not said(answered[0]["html"])


def test_the_stamp_needs_theme_js_and_a_beta_it_knows() -> None:
    if shutil.which("node") is None:
        return
    script = (
        "const { sayBeta, betaSaid } = await import('./api/_settings.js');"
        f"const page = '<head>\\n{THEME}\\n</head>';"
        "delete process.env.SUPABASE_URL;"
        "console.log(JSON.stringify({ open: sayBeta(page, 'open', 1764000000000), none: sayBeta('<head></head>', 'open'),"
        "  odd: sayBeta(page, 'maybe'), nodb: await betaSaid({ headers: {} }, { BRICKWORKS_BETA: 'open' }) }));"
    )
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=60, check=True)
    out = json.loads(done.stdout.strip().splitlines()[-1])
    assert out["open"] == f'<head>\n<meta name="brickworks-beta" content="open" data-at="1764000000000">\n{THEME}\n</head>'
    assert out["none"] == "<head></head>"
    assert out["odd"] == f"<head>\n{THEME}\n</head>"
    # No database, no beta: as ?op=beta_spots answers (api/_beta.js).
    assert out["nodb"] == "off"


# The pages served as files (pagefinish, 2026-12-28): the deploy writes the
# beta into them (tools/web/beta_stamp.mjs), and theme.js holds no room on a
# guess. Before, /profile and every other file page held 32 px at 1280 on a
# first visit and let them go when the beta was heard off (CLS 0.023).

def _site(tmp: Path) -> Path:
    page = f"<!DOCTYPE html>\n<html lang=\"en\"><head>\n{THEME}\n</head><body></body></html>\n"
    for name in ["index.html", "profile.html", "de/profile.html", "docs/first-model.html", "b/abc123/index.html",
                 "e/0123/index.html"]:
        (tmp / name).parent.mkdir(parents=True, exist_ok=True)
        (tmp / name).write_text(page, encoding="utf-8")
    (tmp / "plain.html").write_text("<!DOCTYPE html>\n<html><head></head><body></body></html>\n", encoding="utf-8")
    return tmp


def _stamp(site: Path, *how: str) -> str:
    done = subprocess.run(["node", "tools/web/beta_stamp.mjs", str(site), *how], cwd=ROOT, capture_output=True,
                          text=True, timeout=60, check=True)
    return done.stdout


def test_the_deploy_writes_the_beta_into_every_file_page_but_the_apps(tmp_path: Path) -> None:
    if shutil.which("node") is None:
        return
    site = _site(tmp_path)
    said = _stamp(site, "--beta=off")
    assert "4 pages say so" in said and "1 without theme.js" in said, said
    for name in ["index.html", "profile.html", "de/profile.html", "docs/first-model.html"]:
        html = (site / name).read_text(encoding="utf-8")
        assert said_of(html) == ["off"], name
        assert re.search(f'<meta name="brickworks-beta" content="off" data-at="[0-9]{{13}}">\n{re.escape(THEME)}', html), name
    # The app's builds are the app's: never written.
    for name in ["b/abc123/index.html", "e/0123/index.html", "plain.html"]:
        assert not said_of((site / name).read_text(encoding="utf-8")), name
    # Run again, nothing is said twice.
    again = _stamp(site, "--beta=open")
    assert "0 pages say so, 4 said it already" in again, again
    assert said_of((site / "profile.html").read_text(encoding="utf-8")) == ["off"]


def said_of(html: str) -> list[str]:
    return said(html)


def _answering(status: int, body: str):
    import http.server
    import threading

    class Answer(http.server.BaseHTTPRequestHandler):
        def do_GET(self):  # noqa: N802 (the server's name for it)
            ok = self.path == "/api/plans?op=beta_spots"
            self.send_response(status if ok else 404)
            self.send_header("content-type", "application/json")
            self.end_headers()
            self.wfile.write(body.encode() if ok else b"{}")

        def log_message(self, *_):
            pass

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Answer)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


def test_the_beta_is_read_where_the_pages_will_be_served(tmp_path: Path) -> None:
    if shutil.which("node") is None:
        return
    server = _answering(200, '{"beta":"open","cap":100,"left":40}')
    try:
        said = _stamp(_site(tmp_path), f"--from=http://127.0.0.1:{server.server_address[1]}")
    finally:
        server.shutdown()
    assert "the beta open (as http://127.0.0.1:" in said and "4 pages say so" in said, said
    assert said_of((tmp_path / "de/profile.html").read_text(encoding="utf-8")) == ["open"]


def test_a_beta_not_read_is_said_by_no_page(tmp_path: Path) -> None:
    if shutil.which("node") is None:
        return
    server = _answering(503, '{"beta":"unknown"}')
    try:
        said = _stamp(_site(tmp_path), f"--from=http://127.0.0.1:{server.server_address[1]}")
    finally:
        server.shutdown()
    assert "not read" in said, said
    assert not said_of((tmp_path / "profile.html").read_text(encoding="utf-8"))


# web/theme.js run as a page's head runs it, its storage and its page's meta
# given: whether it holds the strip's room (<html data-betabar>) before the
# first frame, and whether it asks for the strip's script at all.
THEME_RUN = r"""
import { readFileSync } from "node:fs";
import vm from "node:vm";
const source = readFileSync("web/theme.js", "utf8");
const cases = JSON.parse(process.argv[1]);
const now = Date.now();
const out = {};
for (const [name, one] of Object.entries(cases)) {
  const store = {};
  if (one.heard) store["brickworks.beta"] = JSON.stringify({ beta: one.heard.beta, at: now + one.heard.at });
  store["brickworks.counting"] = "no";
  const storage = { getItem: (k) => (k in store ? store[k] : null), setItem: (k, v) => { store[k] = String(v); },
    removeItem: (k) => { delete store[k]; } };
  const meta = one.meta ? { content: one.meta.beta, dataset: { at: String(now + one.meta.at) } } : null;
  const dataset = {};
  const root = { dataset, lang: "en", hasAttribute: () => false, setAttribute() {}, removeAttribute() {} };
  const asked = [];
  const document = {
    documentElement: root, readyState: "loading", referrer: "",
    querySelector: (sel) => (sel === 'meta[name="brickworks-beta"]' ? meta : null),
    querySelectorAll: () => [], addEventListener: (type) => asked.push(type), createElement: () => ({}),
    head: { append() {} },
  };
  const page = { document, localStorage: storage, sessionStorage: storage, navigator: { languages: ["en-US"] },
    location: { pathname: "/profile", search: "", hash: "", hostname: "brickworks.diy" },
    addEventListener() {}, matchMedia: () => ({ matches: false }), URLSearchParams, URL, Intl, JSON, Date, Number,
    String, Object, Array, Math, Promise, CustomEvent: class {} };
  page.window = page;
  vm.runInNewContext(source, page);
  out[name] = { room: dataset.betabar || "", beta: dataset.beta || "", off: page.brickworksBeta === "off",
    strip: asked.filter((type) => type === "DOMContentLoaded").length };
}
console.log(JSON.stringify(out));
"""


def test_theme_js_holds_the_room_only_where_the_beta_is_known_open() -> None:
    if shutil.which("node") is None:
        return
    hour, day = 3_600_000, 86_400_000
    cases = {
        # A file page the deploy wrote nothing into, first visit: no room on a guess (before: held, then let go).
        "unsaid": {},
        "said open": {"meta": {"beta": "open", "at": -hour}},
        "said off": {"meta": {"beta": "off", "at": -hour}},
        # A page's word is taken for a day: a file page with no deploy since asks again (the owner opened the beta).
        "said off two days ago": {"meta": {"beta": "off", "at": -2 * day}},
        "said open two days ago": {"meta": {"beta": "open", "at": -2 * day}},
        "heard open, unsaid": {"heard": {"beta": "open", "at": -hour}},
        "heard off an hour ago, unsaid": {"heard": {"beta": "off", "at": -hour}},
        # Heard after the page was written: what was heard is taken over it.
        "said open, heard off since": {"meta": {"beta": "open", "at": -hour}, "heard": {"beta": "off", "at": -60_000}},
        "said off, heard open since": {"meta": {"beta": "off", "at": -hour}, "heard": {"beta": "open", "at": -60_000}},
        # Said after it was heard: the page's word stands.
        "heard open, said off since": {"meta": {"beta": "off", "at": -60_000}, "heard": {"beta": "open", "at": -day}},
    }
    done = subprocess.run(["node", "--input-type=module", "-e", THEME_RUN, json.dumps(cases)], cwd=ROOT,
                          capture_output=True, text=True, timeout=60, check=True)
    out = json.loads(done.stdout.strip().splitlines()[-1])
    assert out["unsaid"]["room"] == "" and not out["unsaid"]["off"], out["unsaid"]
    assert out["said open"]["room"] == "held" and out["said open"]["beta"] == "open"
    assert out["said off"]["room"] == "" and out["said off"]["off"]
    for old in ("said off two days ago", "said open two days ago"):
        assert out[old]["room"] == "" and not out[old]["off"] and out[old]["strip"] == out["unsaid"]["strip"], (old, out[old])
    assert out["heard open, unsaid"]["room"] == "held"
    assert out["heard off an hour ago, unsaid"]["room"] == "" and not out["heard off an hour ago, unsaid"]["off"]
    assert out["said open, heard off since"]["room"] == "" and out["said open, heard off since"]["off"]
    assert out["said off, heard open since"]["room"] == "held"
    assert out["heard open, said off since"]["room"] == "" and out["heard open, said off since"]["off"]
    # Off as said: the strip's script is not asked for at all; anything else asks it (one DOMContentLoaded more).
    assert out["said off"]["strip"] < out["unsaid"]["strip"]
