"""Our own browsers read the parts bucket from this machine's copy.

Every check starts a browser with a fresh profile, so each one downloaded
every part, cover and model it showed from Supabase's storage again, which is
billed as cached egress; on 2026-11-12 the owner's organisation went over its
quota and every Supabase API answered 402. tools/web/storage_mirror.mjs keeps
each object it fetches and serves it again from disk, and browser.mjs imports
it, so every browser a script there starts is routed through it. Held here:
an object is fetched from the bucket once and then served from the copy; a
mutable one is asked again with its ETag; the bucket's "no such object" passes
through and is not kept; a bucket that refuses is asked once, not once an
object, and the copy or this checkout's build outputs answer instead; a name
cannot reach outside the copy; each way a script opens a browser serves a kept
object without the network; and no script opens a browser without browser.mjs.

And the site's own immutable files the same way (sitemirror, 2026-12-21: 7.5
GB of engine and build from Vercel in 12 hours of one train's checks): only
our deployments' engine, build and hashed files are kept, only from a whole
200 that says immutable; each is asked of the deployment once a run with its
ETag and served decoded with its own headers; a 404, a cut-off answer, a
mutable one or a Range is left to the browser; and the copy answers pages and
the site's service worker in every browser but one whose line is held or
that reads the site itself (realStore).
"""

from __future__ import annotations

import json
import os
import re
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
PLAYWRIGHT = ROOT / "tools/web/node_modules/playwright"
OWN_BROWSER = re.compile(r"\b(?:chromium|firefox|webkit)\s*\.\s*"
                         r"(?:launch|launchPersistentContext|launchServer|connect|connectOverCDP)\b")
BROWSER_MJS = re.compile(r"""from\s+["']\./browser\.mjs["']""")


def own_browsers() -> list[Path]:
    found = []
    for pattern in ("*.mjs", "*.js", "*.cjs"):
        for path in (ROOT / "tools").rglob(pattern):
            if "node_modules" in path.parts or "axe-core" in path.parts or path.name in ("browser.mjs", "storage_mirror.mjs"):
                continue
            if OWN_BROWSER.search(path.read_text(errors="replace")):
                found.append(path)
    return sorted(found)


def test_every_script_that_opens_a_browser_brings_the_mirror_in() -> None:
    stray = [str(path.relative_to(ROOT)) for path in own_browsers()
             if not BROWSER_MJS.search(path.read_text(errors="replace"))]
    assert not stray, (f"{', '.join(stray)}: each opens a browser and never imports ./browser.mjs, which brings "
                       "in storage_mirror.mjs, so its pages draw every part from Supabase's storage again")
    assert 'import "./storage_mirror.mjs";' in (ROOT / "tools/web/browser.mjs").read_text()


OBJECTS = r"""
import http from "node:http";
import { utimesSync } from "node:fs";
import { join } from "node:path";
import { object } from "./storage_mirror.mjs";

// argv: "healthy" or "refusing" (the bucket answers 402 from the start), and
// a name this checkout's build outputs have.
const [refusing, localName] = [process.argv[1] === "refusing", process.argv[2]];
const asked = [];
const bucket = http.createServer((request, response) => {
  const name = request.url.slice(1);
  asked.push(`${name}${request.headers["if-none-match"] ? " if-none-match" : ""}`);
  if (refusing) {
    response.writeHead(402, { "content-type": "application/json" });
    return response.end('{"message":"exceed_cached_egress_quota"}');
  }
  if (name === "missing.lbm") {
    response.writeHead(400, { "content-type": "application/json" });
    return response.end('{"statusCode":"404","error":"not_found"}');
  }
  const etag = `"${name}-1"`;
  if (request.headers["if-none-match"] === etag) {
    response.writeHead(304, { etag });
    return response.end();
  }
  response.writeHead(200, { "content-type": name.endsWith(".json") ? "application/json" : "application/octet-stream",
    "cache-control": `public, max-age=${name.endsWith(".json") ? 0 : 31536000}`, etag });
  return response.end(`the bytes of ${name}`);
});
await new Promise((ready) => bucket.listen(0, "127.0.0.1", ready));
const base = `http://127.0.0.1:${bucket.address().port}/`;
const get = async (name) => {
  const got = await object(name, base + name);
  return [got.status, got.headers["x-brickworks-mirror"], got.body.toString(), got.headers["content-type"] || ""];
};
const said = {};
if (refusing) {
  said.burst = await Promise.all(Array.from({ length: 20 }, (_, n) => get(`burst${n}.lbm`)));
  said.kept = await get("0a1b2c.lbm");
  if (localName) said.local = await get(localName);
} else {
  said.first = await get("0a1b2c.lbm");
  said.again = await get("0a1b2c.lbm");
  said.index = await get("library/index.json");
  // As a read in the same millisecond as the write sees it: the copy's mtime a
  // little past now. A max-age=0 copy is still asked again with its ETag.
  const soon = (Date.now() + 500) / 1000;
  utimesSync(join(process.env.BW_STORAGE_MIRROR, "library/index.json"), soon, soon);
  said.indexAgain = await get("library/index.json");
  said.missing = await get("missing.lbm");
  said.missingAgain = await get("missing.lbm");
  said.outside = await get("../../outside.lbm");
}
said.asked = asked;
bucket.close();
console.log(JSON.stringify(said));
"""


def node(script: str, *args: str, mirror: Path, timeout: int = 120) -> dict:
    """[script] run from tools/web with the copy at [mirror]: the JSON it printed."""
    run = subprocess.run(["node", "--input-type=module", "-e", script, *args], cwd=ROOT / "tools/web",
                         capture_output=True, text=True, timeout=timeout,
                         env={**os.environ, "BW_STORAGE_MIRROR": str(mirror)})
    assert run.returncode == 0, run.stderr[-2000:]
    return json.loads(next(line for line in reversed(run.stdout.splitlines()) if line.startswith("{")))


@pytest.mark.skipif(not PLAYWRIGHT.exists(), reason="no Playwright in tools/web/node_modules")
def test_an_object_comes_from_the_bucket_once_then_from_the_copy(tmp_path: Path) -> None:
    mirror = tmp_path / "mirror"
    said = node(OBJECTS, "healthy", mirror=mirror)
    assert said["first"] == [200, "bucket", "the bytes of 0a1b2c.lbm", "application/octet-stream"]
    assert said["again"] == [200, "cache", "the bytes of 0a1b2c.lbm", "application/octet-stream"]
    # Past its max-age, asked again with its ETag: a 304, and the copy.
    assert said["index"][:3] == [200, "bucket", "the bytes of library/index.json"]
    assert said["indexAgain"][:3] == [200, "cache", "the bytes of library/index.json"]
    assert said["missing"][:2] == said["missingAgain"][:2] == [400, "passed"]
    assert said["outside"][:2] == [400, "passed"]
    assert said["asked"] == ["0a1b2c.lbm", "library/index.json", "library/index.json if-none-match",
                             "missing.lbm", "missing.lbm"]
    kept = sorted(p.relative_to(mirror).as_posix() for p in mirror.rglob("*") if p.is_file())
    assert kept == ["0a1b2c.lbm", "library/index.json"], kept


@pytest.mark.skipif(not PLAYWRIGHT.exists(), reason="no Playwright in tools/web/node_modules")
def test_a_bucket_that_refuses_is_asked_once_and_the_copy_answers(tmp_path: Path) -> None:
    mirror = tmp_path / "mirror"
    node(OBJECTS, "healthy", mirror=mirror)
    parts = ROOT / "assets/generated/parts"
    mesh = next(iter(sorted(parts.glob("*.lbm"))), None) if parts.is_dir() else None
    said = node(OBJECTS, "refusing", mesh.name if mesh else "", mirror=mirror)
    # Twenty objects at once, one ask: its refusal passed on for each.
    assert len(said["asked"]) == 1, said["asked"]
    assert {(status, source) for status, source, *_ in said["burst"]} == {(402, "passed")}
    assert said["kept"][:3] == [200, "cache", "the bytes of 0a1b2c.lbm"]
    if mesh:
        assert said["local"][:2] == [200, "local"]


BROWSERS = r"""
import http from "node:http";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { chromium } from "playwright";
import { launch, SOFTWARE } from "./browser.mjs";
import { object } from "./storage_mirror.mjs";

// Kept from a stand-in bucket, then asked for at the real bucket's address,
// which no request reaches: the copy answers it.
const bucket = http.createServer((request, response) => {
  response.writeHead(200, { "content-type": "application/octet-stream", "cache-control": "public, max-age=31536000" });
  response.end("kept bytes");
});
await new Promise((ready) => bucket.listen(0, "127.0.0.1", ready));
await object("feedc0de.lbm", `http://127.0.0.1:${bucket.address().port}/feedc0de.lbm`);
bucket.close();
const AT = "https://mirror-test.supabase.co/storage/v1/object/public/parts/feedc0de.lbm";
async function read(context) {
  const page = await context.newPage();
  await page.route("http://page.test/", (route) => route.fulfill({ contentType: "text/html", body: "<p>page</p>" }));
  await page.goto("http://page.test/");
  const heard = page.waitForResponse(AT);
  const body = await page.evaluate((at) => fetch(at).then((r) => r.text(), (e) => `failed: ${e}`), AT);
  const response = await heard;
  return [body, response.headers()["x-brickworks-mirror"] || "", await response.serverAddr()];
}
const said = {};
const shared = await launch({ signedOut: true });
said.launch = await read(await shared.newContext());
await shared.close();
const own = await chromium.launch({ args: SOFTWARE });
said.chromiumLaunch = await read(await own.newContext());
await own.close();
const dir = mkdtempSync(join(tmpdir(), "mirror-test-"));
const persistent = await chromium.launchPersistentContext(dir, { args: SOFTWARE });
said.persistent = await read(persistent);
await persistent.close();
rmSync(dir, { recursive: true, force: true });
console.log(JSON.stringify(said));
"""


@pytest.mark.skipif(not PLAYWRIGHT.exists(), reason="no Playwright in tools/web/node_modules")
def test_every_way_a_script_opens_a_browser_reads_the_copy(tmp_path: Path) -> None:
    said = node(BROWSERS, mirror=tmp_path / "mirror", timeout=240)
    for way in ("launch", "chromiumLaunch", "persistent"):
        assert said[way] == ["kept bytes", "cache", None], f"{way}: {said[way]}"


SITE_OBJECTS = r"""
import http from "node:http";
import { brotliCompressSync } from "node:zlib";
import { siteObject } from "./storage_mirror.mjs";

// A deployment of ours as the copy names it, answered by a stand-in here.
const AT = "https://brickworks-mirror-test-xaxis-projects.vercel.app";
const IMMUTABLE = "public, max-age=31536000, immutable";
const code = Buffer.from("the engine's script ".repeat(500));
const asked = [];
const deployment = http.createServer((request, response) => {
  asked.push(`${request.url}${request.headers["if-none-match"] ? " if-none-match" : ""}`);
  if (request.url === "/e/feedc0de/index.js") {
    if (request.headers["if-none-match"] === '"one"') {
      response.writeHead(304, { etag: '"one"' });
      return response.end();
    }
    const body = brotliCompressSync(code);
    response.writeHead(200, { "content-type": "application/javascript", "cache-control": IMMUTABLE, etag: '"one"',
      "content-encoding": "br", "content-length": body.length, "cross-origin-embedder-policy": "require-corp",
      "x-vercel-id": "pdx1::test", age: "5" });
    return response.end(body);
  }
  // A build not uploaded yet: Vercel's 404 says immutable too.
  if (request.url === "/b/abc1234/index.pck") {
    response.writeHead(404, { "content-type": "text/html", "cache-control": IMMUTABLE });
    return response.end("<h1>404</h1>");
  }
  // Cut off part way.
  if (request.url === "/b/abc1234/index.code.bin") {
    response.writeHead(200, { "content-type": "application/octet-stream", "cache-control": IMMUTABLE, "content-length": 1000 });
    response.write("only a part");
    return setTimeout(() => response.destroy(), 50);
  }
  response.writeHead(200, { "content-type": "text/css", "cache-control": "public, max-age=0, must-revalidate" });
  return response.end("body {}");
});
await new Promise((ready) => deployment.listen(0, "127.0.0.1", ready));
const base = `http://127.0.0.1:${deployment.address().port}`;
const get = async (path, headers = {}) => {
  const got = await siteObject(AT + path, headers, base + path);
  return got && [got.status, got.headers["x-brickworks-mirror"], got.body.equals(code), got.headers["content-length"],
    got.headers["content-type"], got.headers.etag, got.headers["cache-control"], got.headers["cross-origin-embedder-policy"],
    got.headers["content-encoding"] || "", got.headers["x-vercel-id"] || "", got.headers.age || ""];
};
const said = {};
said.first = await get("/e/feedc0de/index.js");
said.again = await get("/e/feedc0de/index.js");
if (process.argv[1] !== "again") {
  said.missing = await get("/b/abc1234/index.pck");
  said.cut = await get("/b/abc1234/index.code.bin");
  said.mutable = await get("/site.0123456789.css");
  said.ranged = await get("/e/feedc0de/index.wasm", { Range: "bytes=0-9" });
}
said.length = String(code.length);
said.asked = asked;
deployment.close();
console.log(JSON.stringify(said));
"""


@pytest.mark.skipif(not PLAYWRIGHT.exists(), reason="no Playwright in tools/web/node_modules")
def test_a_site_file_is_kept_whole_asked_once_a_run_and_served_decoded(tmp_path: Path) -> None:
    mirror = tmp_path / "mirror"
    said = node(SITE_OBJECTS, mirror=mirror)
    served = [200, "site", True, said["length"], "application/javascript", '"one"',
              "public, max-age=31536000, immutable", "require-corp", "", "", ""]
    assert said["first"] == served, said["first"]
    assert said["again"] == [200, "cache", *served[2:]], said["again"]
    # A 404, a cut-off answer and a mutable one are the browser's to ask; a
    # Range is never asked here at all.
    assert said["missing"] is None and said["cut"] is None and said["mutable"] is None and said["ranged"] is None
    assert said["asked"] == ["/e/feedc0de/index.js", "/b/abc1234/index.pck", "/b/abc1234/index.code.bin",
                             "/site.0123456789.css"], said["asked"]
    kept = sorted(p.relative_to(mirror).as_posix() for p in mirror.rglob("*") if p.is_file())
    assert kept == ["_site/e/feedc0de/index.js"], kept
    # Kept as sent (brotli), so much smaller than served.
    assert (mirror / kept[0]).stat().st_size < int(said["length"]) / 10
    # The next run asks the deployment once, with the ETag: a 304, and the copy.
    again = node(SITE_OBJECTS, "again", mirror=mirror)
    assert again["first"] == again["again"] == [200, "cache", *served[2:]], again
    assert again["asked"] == ["/e/feedc0de/index.js if-none-match"], again["asked"]


SITE_KEYS = r"""
import { siteKey } from "./storage_mirror.mjs";
const P = "https://brickworks-gfaywuuex-xaxis-projects.vercel.app";
console.log(JSON.stringify(Object.fromEntries([
  `${P}/e/c97ed592177b27bf/index.wasm`, `${P}/b/1d6fb01fc/index.pck`, `${P}/b/1d6fb01fc-dirty/index.code.bin`,
  `${P}/site.4f4d559675.css`, `${P}/de/words.js?v=0123456789`, `${P}/model-viewer-4.4.0/model-viewer.min.js`,
  `${P}/site.css`, `${P}/card.js`, `${P}/app`, `${P}/img/hero/one.webp`, `${P}/de/words.js`, `${P}/b/1d6fb01fc/index.pck?x=1`,
  `http://brickworks-x.vercel.app/b/1/index.pck`, "https://brickworks-x.vercel.app.example.com/b/1/index.pck",
  "https://other.vercel.app/b/1/index.pck", "https://brickworks.diy/b/1d6fb01fc/index.pck",
  "https://www.brickworks.diy/e/c97ed592177b27bf/index.wasm",
].map((address) => [address.replace(P, "P"), siteKey(address)]))));
"""


@pytest.mark.skipif(not PLAYWRIGHT.exists(), reason="no Playwright in tools/web/node_modules")
def test_only_our_deployments_immutable_files_are_the_copys(tmp_path: Path) -> None:
    said = node(SITE_KEYS, mirror=tmp_path / "mirror")
    kept = {address: name for address, name in said.items() if name}
    assert kept == {
        "P/e/c97ed592177b27bf/index.wasm": "_site/e/c97ed592177b27bf/index.wasm",
        "P/b/1d6fb01fc/index.pck": "_site/b/1d6fb01fc/index.pck",
        "P/b/1d6fb01fc-dirty/index.code.bin": "_site/b/1d6fb01fc-dirty/index.code.bin",
        "P/site.4f4d559675.css": "_site/site.4f4d559675.css",
        "P/de/words.js?v=0123456789": "_site/de/words.js?v=0123456789",
        "P/model-viewer-4.4.0/model-viewer.min.js": "_site/model-viewer-4.4.0/model-viewer.min.js",
    }, kept
    # The live site's only for a run that says --live (live_guard.mjs).
    live = node(SITE_KEYS.replace('import { siteKey }', 'process.argv.push("--live");\nconst { siteKey } = await import("./storage_mirror.mjs");\n//'),
                mirror=tmp_path / "mirror")
    assert live["https://brickworks.diy/b/1d6fb01fc/index.pck"] == "_site/b/1d6fb01fc/index.pck", live


SITE_BROWSERS = r"""
import http from "node:http";
import { brotliCompressSync } from "node:zlib";
import { chromium } from "playwright";
import { launch, oneResolverRule, SOFTWARE } from "./browser.mjs";
import { pageRoute } from "./page_routes.mjs";
import { siteObject } from "./storage_mirror.mjs";

// Kept this run from a stand-in deployment, then asked for at a deployment's
// address that no request reaches: the copy answers it.
const AT = "https://brickworks-mirror-test-xaxis-projects.vercel.app";
const FILE = "/e/feedc0de/index.js";
const deployment = http.createServer((request, response) => {
  response.writeHead(200, { "content-type": "application/javascript", "cache-control": "public, max-age=31536000, immutable",
    "content-encoding": "br", etag: '"one"' });
  response.end(brotliCompressSync(Buffer.from("kept engine")));
});
await new Promise((ready) => deployment.listen(0, "127.0.0.1", ready));
await siteObject(AT + FILE, {}, `http://127.0.0.1:${deployment.address().port}${FILE}`);
deployment.close();
const NOWHERE = oneResolverRule([...SOFTWARE, "--host-resolver-rules=MAP brickworks-mirror-test-xaxis-projects.vercel.app ~NOTFOUND"]);
const PAGE = { status: 200, headers: { "content-type": "text/html" }, body: "<p>page</p>" };
const asked = (file) => fetch(file).then(async (r) => [await r.text(), r.headers.get("x-brickworks-mirror") || ""], () => ["failed", ""]);
const said = {};

// browser.mjs's launch, whose own routes hand the copy to Playwright's: a
// page, the site's service worker's own fetch, and a page whose line is held.
const shared = await launch({ signedOut: true, args: NOWHERE });
const context = await shared.newContext();
await context.route(`${AT}/`, (route) => route.fulfill({ contentType: "text/html", body: PAGE.body }));
await context.route(`${AT}/sw.js`, (route) => route.fulfill({ contentType: "text/javascript", body: "self.onfetch = () => {};" }));
const page = await context.newPage();
await page.goto(`${AT}/`);
said.launch = await page.evaluate(asked, FILE);
const started = context.waitForEvent("serviceworker", { timeout: 30000 });
await page.evaluate(() => navigator.serviceWorker.register("/sw.js"));
said.serviceWorker = await (await started).evaluate(asked, FILE);
const line = await context.newCDPSession(page);
await line.send("Network.emulateNetworkConditions", { offline: false, latency: 40, downloadThroughput: 1e6, uploadThroughput: 1e6 });
said.heldLine = await page.evaluate(asked, FILE);
await shared.close();

// chromium.launch's, answered by the browser's own session (page_routes.mjs),
// and one that reads the site itself.
for (const [way, realStore] of [["chromiumLaunch", false], ["realStore", true]]) {
  const browser = await chromium.launch({ args: NOWHERE, realStore });
  const own = await browser.newContext();
  await pageRoute(own, [`${AT}/`], () => PAGE);
  const tab = await own.newPage();
  await tab.goto(`${AT}/`);
  said[way] = await tab.evaluate(asked, FILE);
  await browser.close();
}
console.log(JSON.stringify(said));
"""


@pytest.mark.skipif(not PLAYWRIGHT.exists(), reason="no Playwright in tools/web/node_modules")
def test_every_browser_reads_the_sites_files_from_the_copy_but_a_held_line(tmp_path: Path) -> None:
    said = node(SITE_BROWSERS, mirror=tmp_path / "mirror", timeout=240)
    for way in ("launch", "serviceWorker", "chromiumLaunch"):
        assert said[way] == ["kept engine", "cache"], f"{way}: {said[way]}"
    # A held line, and a browser told to read the site itself, ask it: here
    # an address that leads nowhere.
    assert said["heldLine"] == said["realStore"] == ["failed", ""], said


# A deployment's own files (owncut, 2026-12-31): the site's scripts, icons,
# pictures and offline page, which every fresh context asked again on every
# page (1.64M of this machine's 2.19M requests to Vercel in a week). At a
# preview's own address, one deployment for good, each is asked once for every
# run; at an address that names the newest (a branch's alias, the live site
# with --live), once a run with its ETag; only a whole 200 of a static path is
# kept, and a function's answer, a query, a Range or anything but a 200 is the
# browser's to ask.
OWN_OBJECTS = r"""
import http from "node:http";
import { gzipSync } from "node:zlib";
import { ownObject } from "./storage_mirror.mjs";

const ONE = "https://brickworks-ab12cd34e-xaxis-projects.vercel.app";
const NEWEST = "https://brickworks-git-pre261-xaxis-projects.vercel.app";
const script = Buffer.from("document.documentElement.dataset.theme = 'dark';\n".repeat(40));
const asked = [];
const deployment = http.createServer((request, response) => {
  asked.push(`${request.url}${request.headers["if-none-match"] ? " if-none-match" : ""}`);
  if (request.url === "/missing.js") {
    response.writeHead(404, { "content-type": "text/html" });
    return response.end("<h1>404</h1>");
  }
  if (request.headers["if-none-match"] === '"t1"') {
    response.writeHead(304, { etag: '"t1"' });
    return response.end();
  }
  const body = gzipSync(script);
  response.writeHead(200, { "content-type": "application/javascript; charset=utf-8", "content-encoding": "gzip",
    "content-length": body.length, etag: '"t1"', "cache-control": "public, max-age=0, must-revalidate",
    "cross-origin-resource-policy": "same-origin", "x-vercel-cache": "HIT", age: "9" });
  return response.end(body);
});
await new Promise((ready) => deployment.listen(0, "127.0.0.1", ready));
const base = `http://127.0.0.1:${deployment.address().port}`;
const get = async (at, path, headers = {}) => {
  const got = await ownObject(at + path, headers, base + path.replace(/\?.*/, ""));
  return got && [got.status, got.headers["x-brickworks-mirror"], got.body.equals(script), got.headers["content-type"],
    got.headers["cross-origin-resource-policy"], got.headers["content-encoding"] || "", got.headers["x-vercel-cache"] || "",
    got.headers.age || ""];
};
const said = {};
said.first = await get(ONE, "/theme.js");
said.again = await get(ONE, "/theme.js");
said.newest = await get(NEWEST, "/theme.js");
said.newestAgain = await get(NEWEST, "/theme.js");
if (process.argv[1] !== "again") {
  said.missing = await get(ONE, "/missing.js");
  said.ranged = await get(ONE, "/img/hero/loop.webp", { Range: "bytes=0-9" });
  said.query = await get(ONE, "/theme.js?v=2");
  said.picture = await get(ONE, "/m/abcdefghij.webp");
  said.village = await get(ONE, "/village.png");
  said.api = await get(ONE, "/api/plans.js");
}
said.asked = asked;
deployment.close();
console.log(JSON.stringify(said));
"""


@pytest.mark.skipif(not PLAYWRIGHT.exists(), reason="no Playwright in tools/web/node_modules")
def test_a_deployments_own_file_is_asked_once_for_every_run(tmp_path: Path) -> None:
    mirror = tmp_path / "mirror"
    said = node(OWN_OBJECTS, mirror=mirror)
    served = [200, "site", True, "application/javascript; charset=utf-8", "same-origin", "", "", ""]
    assert said["first"] == said["newest"] == served, said
    assert said["again"] == said["newestAgain"] == [200, "cache", *served[2:]], said
    # A 404 is asked and left to the browser; a Range, a query and what a
    # function draws are never asked here at all.
    assert all(said[one] is None for one in ("missing", "ranged", "query", "picture", "village", "api")), said
    assert said["asked"] == ["/theme.js", "/theme.js", "/missing.js"], said["asked"]
    kept = sorted(p.relative_to(mirror).as_posix() for p in mirror.rglob("*") if p.is_file())
    assert kept == ["_own/brickworks-ab12cd34e-xaxis-projects.vercel.app/theme.js",
                    "_own/brickworks-git-pre261-xaxis-projects.vercel.app/theme.js"], kept
    # The next run: the deployment for good is not asked again; the alias is,
    # once, with its ETag.
    again = node(OWN_OBJECTS, "again", mirror=mirror)
    assert again["first"] == again["again"] == again["newest"] == again["newestAgain"] == [200, "cache", *served[2:]], again
    assert again["asked"] == ["/theme.js if-none-match"], again["asked"]


OWN_KEYS = r"""
import { ownKey } from "./storage_mirror.mjs";
const P = "https://brickworks-cxg6sagop-xaxis-projects.vercel.app";
console.log(JSON.stringify(Object.fromEntries([
  "/theme.js", "/icons.svg", "/favicon-32.png", "/site.webmanifest", "/sw.js", "/offline", "/de/offline", "/site.css",
  "/img/hero/mark-turn.webp", "/minifig/128/legs-2.webp", "/docs/img/connect-allow.webp", "/sets/10179-1.json",
  "/oc-button.mjs", "/version.json",
  "/", "/gallery", "/app", "/api/people", "/m/oEnn3DevTk.webp", "/m/oEnn3DevTk", "/library/omr-10294-1.webp",
  "/library", "/village.png", "/challenge.png", "/challenge/3.png", "/sitemap.xml", "/talk/p/abcdefghijkl.jpg",
  "/mail/p/0123456789abcdef0123456789abcdef.png", "/u/ada", "/theme.js?v=1", "/img/hero/studio.av1.mp4", "/ov/s.js",
].map((path) => [path, ownKey(P + path)?.durable ?? null]).concat([
  "https://brickworks-git-main-xaxis-projects.vercel.app/theme.js", "https://brickworks.diy/theme.js",
  "http://brickworks-cxg6sagop-xaxis-projects.vercel.app/theme.js", "https://other.vercel.app/theme.js",
].map((address) => [address, ownKey(address)?.durable ?? null])))));
"""


@pytest.mark.skipif(not PLAYWRIGHT.exists(), reason="no Playwright in tools/web/node_modules")
def test_only_a_deployments_static_files_are_its_own(tmp_path: Path) -> None:
    said = node(OWN_KEYS, mirror=tmp_path / "mirror")
    own = {path for path, durable in said.items() if durable is not None}
    assert own == {"/theme.js", "/icons.svg", "/favicon-32.png", "/site.webmanifest", "/sw.js", "/offline", "/de/offline",
                   "/site.css", "/img/hero/mark-turn.webp", "/minifig/128/legs-2.webp", "/docs/img/connect-allow.webp",
                   "/sets/10179-1.json", "/oc-button.mjs", "/version.json",
                   "https://brickworks-git-main-xaxis-projects.vercel.app/theme.js"}, own
    # A preview's own address is one deployment for good; an alias names the newest.
    assert said["/theme.js"] is True and said["https://brickworks-git-main-xaxis-projects.vercel.app/theme.js"] is False
    # The live site's only for a run that says --live, and then asked once a run.
    live = node(OWN_KEYS.replace('import { ownKey }', 'process.argv.push("--live");\nconst { ownKey } = await import("./storage_mirror.mjs");\n//'),
                mirror=tmp_path / "mirror")
    assert live["https://brickworks.diy/theme.js"] is False, live


OWN_BROWSERS = r"""
import http from "node:http";
import { launch, oneResolverRule, SOFTWARE } from "./browser.mjs";
import { ownObject } from "./storage_mirror.mjs";

// Kept from a stand-in for a deployment for good, then asked for at its
// address, which no request reaches: the copy answers it.
const AT = "https://brickworks-ab12cd34e-xaxis-projects.vercel.app";
const deployment = http.createServer((request, response) => {
  response.writeHead(200, { "content-type": "text/javascript", etag: '"k"' });
  response.end("kept script");
});
await new Promise((ready) => deployment.listen(0, "127.0.0.1", ready));
await ownObject(`${AT}/follow.js`, {}, `http://127.0.0.1:${deployment.address().port}/follow.js`);
deployment.close();
const NOWHERE = oneResolverRule([...SOFTWARE, "--host-resolver-rules=MAP brickworks-ab12cd34e-xaxis-projects.vercel.app ~NOTFOUND"]);
const asked = (file) => fetch(file).then(async (r) => [await r.text(), r.headers.get("x-brickworks-mirror") || ""], () => ["failed", ""]);
const said = {};
for (const [way, options] of [["launch", {}], ["realSite", { realSite: true }]]) {
  const browser = await launch({ signedOut: true, args: NOWHERE, ...options });
  const context = await browser.newContext();
  await context.route(`${AT}/`, (route) => route.fulfill({ contentType: "text/html", body: "<p>page</p>" }));
  const page = await context.newPage();
  await page.goto(`${AT}/`);
  said[way] = await page.evaluate(asked, "/follow.js");
  await browser.close();
}
console.log(JSON.stringify(said));
"""


@pytest.mark.skipif(not PLAYWRIGHT.exists(), reason="no Playwright in tools/web/node_modules")
def test_a_browser_reads_a_deployments_own_files_from_the_copy_unless_told_not_to(tmp_path: Path) -> None:
    said = node(OWN_BROWSERS, mirror=tmp_path / "mirror", timeout=240)
    assert said["launch"] == ["kept script", "cache"], said
    # Told to read the site itself (homescreen_flow), it asks: here an address that leads nowhere.
    assert said["realSite"] == ["failed", ""], said
    off = subprocess.run(["node", "--input-type=module", "-e", OWN_BROWSERS], cwd=ROOT / "tools/web", capture_output=True,
                         text=True, timeout=240, env={**os.environ, "BW_STORAGE_MIRROR": str(tmp_path / "mirror"),
                                                      "BW_SITE_FILES": "off"})
    assert off.returncode == 0, off.stderr[-2000:]
    said_off = json.loads(next(line for line in reversed(off.stdout.splitlines()) if line.startswith("{")))
    assert said_off["launch"] == ["failed", ""], off.stdout
