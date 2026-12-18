"""The visit counter names every page the site serves, in every language
(sitefixA, 2026-12-11).

funnel (12-10) found 92 visits in 28 days whose first page the server could
not name, almost all de/fr/es, desktop, about 2 seconds, rising from 12-06:
web/tally.js named a minifigure's page and a model's or a set's steps by
their canonical, with the id in it, which api/_analytics.js nameKnown
refuses, so each such visit was kept with no page at all. The language's
redirect was not it: a German browser sent off / counts /de, with its page.
Every page, its English and its three copies, must name itself as one of
NAMES.exact.site.view (tools/insights_names.py), with its language its own
field; and a crawler drawing a page to read it is no visit.
"""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# The pages the server makes (tools/deploy.sh's routes), by an address of each.
SERVED = ["/m/AbCdEfGh12", "/m/AbCdEfGh12/v/2", "/m/AbCdEfGh12/steps", "/u/robin-castell", "/c/AbCdEfGh12",
          "/library/set/10497-1", "/library/fig/fig-000123", "/library/omr-6080-1", "/library/omr-6080-1/steps",
          "/talk", "/talk/t/42/a-thread", "/talk/b/show", "/talk/new"]

SCRIPT = r"""
import { readFileSync, readdirSync } from "node:fs";
const src = readFileSync("web/tally.js", "utf8");
const body = src.slice(src.indexOf("const LANGS ="), src.indexOf("// ---------------------------------------------------------------------------\n// The visit."))
  .replace("export function pageOf", "function pageOf");
const pageOf = new Function("location", "document", `${body}; return pageOf;`)({ pathname: "/" },
  { querySelector: () => null, documentElement: { lang: "en" } });
const { NAMES } = await import("./api/_insights_names.js");
const known = new Set(NAMES.exact.site.view);
const SERVED = JSON.parse(process.argv[1]);
const out = [];
for (const code of ["", "de", "fr", "es"]) {
  for (const file of readdirSync(`web/${code}`).filter((f) => f.endsWith(".html") && !f.startsWith("_"))) {
    if (!code && !readdirSync("web/de").includes(file)) continue;
    const html = readFileSync(`web/${code}/${file}`, "utf8");
    const canonical = (/<link rel="canonical" href="([^"]+)"/.exec(html) || [])[1];
    const lang = (/<html lang="([a-z]{2})/.exec(html) || [])[1];
    const path = `${code ? `/${code}` : ""}/${file === "index.html" ? "" : file.replace(/\.html$/, "")}`.replace(/(.)\/$/, "$1");
    out.push({ path, ...pageOf(path, canonical, lang) });
  }
  for (const page of SERVED) {
    const path = `${code ? `/${code}` : ""}${page}`;
    out.push({ path, ...pageOf(path, `https://brickworks.diy${path}`, code || "en") });
  }
}
console.log(JSON.stringify({ named: out.map((one) => ({ ...one, known: known.has(one.name) })) }));
"""


def run(script: str, *args: str) -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", script, *args], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stdout + done.stderr
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_every_page_in_every_language_is_named_as_the_server_knows() -> None:
    if shutil.which("node") is None:
        return
    named = run(SCRIPT, json.dumps(SERVED))["named"]
    assert len(named) > 4 * len(SERVED)
    unknown = [f"{one['path']} -> {one['name']}" for one in named if not one["known"]]
    assert not unknown, unknown
    # The language is its own field; the name is the English page's.
    by_path = {one["path"]: one for one in named}
    for code in ("de", "fr", "es"):
        for page in SERVED + ["/gallery", "/download"]:
            english, copy = by_path[page], by_path[f"/{code}{page}"]
            assert copy["name"] == english["name"] and copy["lang"] == code and english["lang"] == "en", page
    assert by_path["/de/library/fig/fig-000123"]["name"] == "/library/fig/:fig"
    assert by_path["/fr/m/AbCdEfGh12/steps"]["name"] == "/m/:id/steps"
    assert by_path["/es/library/omr-6080-1/steps"]["name"] == "/library/:id/steps"


def test_a_crawler_drawing_the_page_is_no_visit() -> None:
    if shutil.which("node") is None:
        return
    said = run(r"""
const { crawler } = await import("./web/counting.js");
const agents = JSON.parse(process.argv[1]);
console.log(JSON.stringify(agents.map((one) => crawler(one))));""", json.dumps([
        "Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)",
        "Mozilla/5.0 AppleWebKit/537.36 (KHTML, like Gecko; compatible; Googlebot/2.1; +http://www.google.com/bot.html) Chrome/131.0 Safari/537.36",
        "Mozilla/5.0 (compatible; bingbot/2.0; +http://www.bing.com/bingbot.htm)",
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15 (Applebot/0.1)",
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
        "Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.1 Mobile/15E148 Safari/604.1",
        "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/131.0.0.0 Safari/537.36",
    ]))
    assert said == [True, True, True, True, False, False, False]
    # And the counter asks it first, before anything is counted.
    counting = (ROOT / "web/counting.js").read_text(encoding="utf-8")
    assert "navigator.globalPrivacyControl === true || crawler();" in counting


def test_a_headless_crawler_with_a_persons_name_is_no_visit_and_no_person_is_dropped() -> None:
    """guestask (12-18): 678 of the week's 779 landings were one crawler on
    12-17 whose every beacon came as a person's Chrome on Linux, from rented
    networks. Its page (web/counting.js headless: the brands, the window it
    has none of) and its request (api/_analytics.js crawlerRequest: a named
    crawler's or headless Chromium's user agent or brands) keep it out; a
    person's every browser, and every user agent of the week's real beacons,
    is still counted."""
    if shutil.which("node") is None:
        return
    done = subprocess.run(["node", "tests/fixtures/insights/crawler_check.mjs"], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stdout + done.stderr
    out = json.loads(done.stdout.strip().splitlines()[-1])
    # A person's browser: never a crawler, at either end.
    wrong = {name: said for name, said in out["people"].items() if any(said.values())}
    assert not wrong and len(out["people"]) >= 12, wrong
    # Headless Chromium given a person's name: its page never sends; the
    # shell's request says it too, and the full browser's page alone does.
    assert all(said["headless"] for said in out["headless"].values()), out["headless"]
    assert out["headless"]["shell_context_ua"]["request"] and out["headless"]["shell_switch_ua"]["request"]
    assert out["headless"]["new_untouched"]["request"]
    assert not out["headless"]["new_context_ua"]["crawler"]
    # The week's real beacons' user agents (12-17's crawler's among them, a
    # person's Linux Chrome's to the letter): none is refused by name.
    assert out["week"]["agents"] >= 10 and out["week"]["beacons"] >= 100, out["week"]
    assert out["week"]["refused"] == [], out["week"]["refused"]
    assert out["week"]["named"] == [], out["week"]["named"]
    # What among them was no person's (a check's headless browser, a script,
    # Meta's crawler) is refused at the route.
    assert out["week"]["not_people"] >= 4 and out["week"]["let_through"] == [], out["week"]
    # The route: a person's beacon is kept, a crawler's never reaches a row,
    # and a check that asked to be counted is kept (as a check's).
    route = out["route"]
    assert route["person"]["kept"] and route["person_firefox"]["kept"], route
    assert not route["googlebot"]["kept"] and not route["headless_named"]["kept"] and not route["shell_hiding"]["kept"], route
    assert route["check_asked"]["kept"], route
    assert all(one["status"] == 204 for one in route.values()), route
    # The counter's state says a headless browser that did not ask is a
    # driven one, and the cheap no before the counter loads says it too.
    assert "(navigator.webdriver === true || headlessNow()) && kept(CHECK) !== \"1\"" in counting_js()
    for page in ("web/theme.js", "src/boot/shell.html"):
        assert "HeadlessChrome" in (ROOT / page).read_text(encoding="utf-8"), page


def counting_js() -> str:
    return (ROOT / "web/counting.js").read_text(encoding="utf-8")
