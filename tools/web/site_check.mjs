// Does the website around the app answer at the right addresses, and hold
// together on a phone and a laptop?
//
//   node tools/web/site_check.mjs --url=https://<deployment> [--out=shots/site] [--no-app]
//   (VERCEL_BYPASS in the environment for a protected preview)
//
// What it asks of a deployment, every answer read off the wire:
//
//   the pages answer 200 at their bare names (/, /gallery, /download, /changelog,
//     /compare, /faq, /privacy, /admin, /profile), each with its own title, description and canonical link and
//     an Open Graph card whose picture is really there; and so does the page
//     of the gallery's newest model, /m/<id>, made by api/share.js;
//   each old .html address answers 308 to its bare one, query and all, and
//     /authorize.html to /oauth/authorize; /download/ and /app/ lose the slash;
//   /app is the app itself — 200, no redirect — naming its build under
//     /b/<sha>/, with the isolation headers and the security policy the
//     build gets, and not cached; the build's files under /b/<sha>/ are;
//   an address with nothing at it answers 404 with the 404 page, at any
//     depth, inside /b/<sha>/ too; /parts/ and /sets/ keep their plain 404s;
//   sitemap.xml lists only pages that answer 200, and robots.txt keeps
//     /admin out;
//   every link, picture, clip, poster and script on every page resolves,
//     and every #fragment is an id on its page;
//   in a browser: no page logs an error, none scrolls sideways at 390 px,
//     and /app boots with the address bar still saying /app and its Help
//     panel's version.json found beside the build;
//   /docs/connect and every AI app's page, one for each row of
//     assets/assistants.json (docs/ANY_ASSISTANT.md U4), at 390 and 1280 px,
//     light and dark: each answers with its five headings, drawn in the
//     theme's colours, nothing sideways, no error logged.
//
// Screenshots of every page at phone and laptop size go to --out.
import { launch, allPictures, bypassCookie } from "./browser.mjs";
import { mkdirSync, readdirSync, readFileSync } from "node:fs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
if (!args.url) {
  console.error("site_check: --url is required");
  process.exit(2);
}
const base = String(args.url).replace(/\/+$/, "");
const out = args.out || "shots/site";
mkdirSync(out, { recursive: true });
const bypass = args.bypass || process.env.VERCEL_BYPASS || "";
// The preview toolbar is Vercel's, never on the real site, and its script is
// refused by the site's own policy; skipped, so an error logged is the site's.
const headers = bypass ? { "x-vercel-protection-bypass": bypass, "x-vercel-skip-toolbar": "1" } : {};
const SITE = "https://brickworks.diy";

const problems = [];
const fail = (text) => { problems.push(text); console.log(`  FAIL  ${text}`); };
const ok = (text) => console.log(`  ok    ${text}`);

async function get(path, method = "GET") {
  const url = path.startsWith("http") ? path : base + path;
  for (let attempt = 0; ; attempt += 1) {
    try {
      const response = await fetch(url, { method, headers, redirect: "manual" });
      const body = method === "GET" ? await response.text() : "";
      return { status: response.status, headers: response.headers, body };
    } catch (trouble) {
      if (attempt >= 2) return { status: 0, headers: new Headers(), body: String(trouble) };
      await new Promise((done) => setTimeout(done, 1500));
    }
  }
}

// The answer to [path] by [method], asked once a run however many pages name
// it: every page names theme.js, the icons, the stylesheet and the card's
// picture, and each was asked again for each of 36 pages, 572 HEADs and 31
// GETs of /share.png a run (owncut, 2026-12-31). A deployment's file answers
// the same all run, so each page's line still says what it answered.
const answers = new Map();
function once(path, method = "GET") {
  const key = `${method} ${path}`;
  if (!answers.has(key)) answers.set(key, get(path, method));
  return answers.get(key);
}

function meta(html, attr, name) {
  const tag = html.match(new RegExp(`<meta[^>]*${attr}="${name}"[^>]*>`, "i"));
  const content = tag && tag[0].match(/content="([^"]*)"/i);
  return content ? content[1] : "";
}

// -- the pages --------------------------------------------------------------

const PAGES = [
  { path: "/", canonical: `${SITE}/` },
  { path: "/download", canonical: `${SITE}/download` },
  { path: "/gallery", canonical: `${SITE}/gallery` },
  { path: "/changelog", canonical: `${SITE}/changelog` },
  { path: "/compare", canonical: `${SITE}/compare` },
  { path: "/plans", canonical: `${SITE}/plans` },
  { path: "/library", canonical: `${SITE}/library` },
  { path: "/faq", canonical: `${SITE}/faq` },
  { path: "/privacy", canonical: `${SITE}/privacy` },
  { path: "/takedown", canonical: `${SITE}/takedown` },
  // The pages in each language (tools/site_lang.py PAGES).
  ...["de", "fr", "es"].flatMap((code) => [
    { path: `/${code}`, canonical: `${SITE}/${code}` },
    ...["download", "plans", "faq", "compare", "gallery", "library"]
      .map((where) => ({ path: `/${code}/${where}`, canonical: `${SITE}/${code}/${where}` })),
  ]),
  { path: "/admin", private: true },
  { path: "/profile", private: true },
  { path: "/settings", private: true },
];
// The newest model in the gallery, whose page is the site's too.
// Asked past the CDN, which keeps the list for up to a minute: a model a
// probe has just taken down could still be first in a kept answer.
const newest = await get(`/api/share?op=list&page=1&fresh=${Date.now()}`);
let modelId = "";
try {
  modelId = (JSON.parse(newest.body).models || [])[0]?.id || "";
} catch {
  modelId = "";
}
if (newest.status !== 200) fail(`/api/share?op=list answered ${newest.status}`);
if (/^[A-Za-z0-9]{10}$/.test(modelId)) {
  // Its canonical address is the deployment's own: a preview's on a preview.
  PAGES.push({ path: `/m/${modelId}`, canonical: `${base}/m/${modelId}`, model: true });
} else {
  console.log("  note  nothing is listed, so no model's page is checked");
}
const pageHtml = {};
console.log("pages");
for (const page of PAGES) {
  const r = await get(page.path);
  pageHtml[page.path] = r.body;
  const type = r.headers.get("content-type") || "";
  if (r.status !== 200 || !type.startsWith("text/html")) {
    fail(`${page.path} answered ${r.status} ${type}`);
    continue;
  }
  const title = (r.body.match(/<title>([^<]*)<\/title>/i) || [])[1] || "";
  if (!title.trim()) fail(`${page.path} has no title`);
  if (page.private) {
    if (!/<meta[^>]*name="robots"[^>]*noindex/i.test(r.body)) fail(`${page.path} is not marked noindex`);
    ok(`${page.path} 200, "${title}", noindex`);
    continue;
  }
  const canonical = (r.body.match(/<link[^>]*rel="canonical"[^>]*href="([^"]*)"/i) || [])[1];
  if (canonical !== page.canonical && !(page.model && canonical === `${SITE}${page.path}`)) {
    fail(`${page.path} canonical is ${canonical}, not ${page.canonical}`);
  }
  const description = meta(r.body, "name", "description");
  if (description.length < 50) fail(`${page.path} has no real description`);
  const card = {};
  for (const name of ["og:title", "og:description", "og:url", "og:image", "og:type"]) {
    card[name] = meta(r.body, "property", name);
    if (!card[name]) fail(`${page.path} has no ${name}`);
  }
  for (const name of ["twitter:card", "twitter:image"]) {
    if (!meta(r.body, "name", name)) fail(`${page.path} has no ${name}`);
  }
  if (card["og:url"] && card["og:url"] !== canonical) fail(`${page.path} og:url ${card["og:url"]} is not its canonical`);
  if (card["og:image"]) {
    const home = page.model ? new URL(page.canonical).origin : SITE;
    if (!card["og:image"].startsWith(`${home}/`) && !card["og:image"].startsWith(`${SITE}/`)) {
      fail(`${page.path} og:image is not absolute: ${card["og:image"]}`);
    }
    const picture = await once(card["og:image"].replace(SITE, "").replace(base, ""));
    const kind = picture.headers.get("content-type") || "";
    if (picture.status !== 200 || !kind.startsWith("image/")) fail(`${page.path} og:image answers ${picture.status} ${kind}`);
  }
  ok(`${page.path} 200, "${title}", canonical, description, card with its picture`);
}

// A model's page's structured data, which has to parse too.
if (modelId) {
  const block = (pageHtml[`/m/${modelId}`] || "").match(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/);
  try {
    const data = JSON.parse(block ? block[1] : "");
    if (data["@type"] !== "CreativeWork" || !data.name || !data.url) fail(`/m/${modelId} JSON-LD is not a CreativeWork with a name and a url`);
    else ok(`/m/${modelId} JSON-LD: CreativeWork "${data.name}"`);
  } catch (trouble) {
    fail(`/m/${modelId} JSON-LD does not parse: ${trouble.message}`);
  }
}

// The landing page's structured data, which is data and so has to parse.
{
  const block = (pageHtml["/"] || "").match(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/);
  try {
    const data = JSON.parse(block ? block[1] : "");
    const types = (data["@graph"] || [data]).map((d) => d["@type"]);
    if (!types.includes("SoftwareApplication")) fail(`/ JSON-LD has no SoftwareApplication (${types})`);
    else ok(`/ JSON-LD: ${types.join(", ")}`);
  } catch (trouble) {
    fail(`/ JSON-LD does not parse: ${trouble.message}`);
  }
}

// Where the landing page lists the site's places, the challenge is one: the
// month's, or the next told (walk239's W10: the landing page linked none).
if (!/<nav class="foot-links"[^>]*>[\s\S]*?<a href="\/challenge">Challenges?<\/a>[\s\S]*?<\/nav>/.test(pageHtml["/"] || "")) {
  fail("/ does not link /challenge among the site's places");
} else ok("/ links /challenge among the site's places");

// -- old addresses ----------------------------------------------------------

console.log("redirects");
for (const [from, to] of [
  ["/index.html", "/"],
  ["/download.html", "/download"],
  ["/gallery.html", "/gallery"],
  ["/changelog.html", "/changelog"],
  ["/compare.html", "/compare"],
  ["/faq.html", "/faq"],
  ["/takedown.html", "/takedown"],
  ["/admin.html", "/admin"],
  ["/profile.html", "/profile"],
  ["/settings.html", "/settings"],
  ["/download.html?os=macos", "/download?os=macos"],
  ["/authorize.html", "/oauth/authorize"],
  ["/download/", "/download"],
  ["/app/", "/app"],
  ["/app/?view=AAAAAAAAAA", "/app?view=AAAAAAAAAA"],
  // The challenges are one page, its past ones under it (walk239's W10:
  // /challenges was a 404).
  ["/challenges", "/challenge"],
  ["/challenges/", "/challenge"],
  ["/challenges?id=3", "/challenge?id=3"],
  // The testers' hub became the beta's own page (betahome).
  ["/beta-hub", "/beta"],
  ["/de/beta-hub", "/de/beta"],
  // The owner's beta page became the console's Beta (console1).
  ["/beta-admin", "/admin#beta"],
]) {
  const r = await get(from);
  const where = (r.headers.get("location") || "").replace(base, "").replace(SITE, "");
  if (r.status !== 308 || where !== to) fail(`${from} answered ${r.status} -> ${where || "nowhere"}, not 308 -> ${to}`);
  else ok(`${from} 308 -> ${to}`);
}

// -- the app ----------------------------------------------------------------

console.log("the app");
const app = await get("/app");
// The build's own files under /b/<sha>/, and the engine's under an address
// of its bytes, /e/<hash>/, kept across releases (tools/web/place_build.py).
// The page names its build in GODOT_CONFIG's executable and fetches the pack
// ahead from there (brickworksAhead; a <link rel=preload> in the head named
// it until iphonemem, 2026-11-29). It names its engines in GODOT_CONFIG too
// and asks for the one it chose (src/boot/shell.html, brickworksEngine): the
// threaded one, and the one without threads that iPhones and iPads start
// while the owner's switch is on (nothreads, 2026-11-19).
const config = ((app.body || "").match(/const GODOT_CONFIG = (\{.*?\});/) || [])[1] || "{}";
let executable = "";
try { executable = String(JSON.parse(config).executable || ""); } catch { /* named below as no build */ }
const sha = (executable.match(/^\/b\/([^/]+)\/index$/) || [])[1] || "";
const engine = ((app.body || "").match(/"engine":"\/e\/([0-9a-f]{16})\/index"/) || [])[1] || "";
const engineNoThreads = ((app.body || "").match(/"nothreads":\{"engine":"\/e\/([0-9a-f]{16})\/index"/) || [])[1] || "";
let appCsp = "";
if (app.status !== 200) {
  fail(`/app answered ${app.status}${app.headers.get("location") ? " -> " + app.headers.get("location") : ""}, not the app`);
} else if (!sha || !engine) {
  fail(`/app does not name ${!sha ? `its build under /b/<sha>/ (GODOT_CONFIG's executable: ${executable || "none"})` : "its engine under /e/<hash>/"}`);
} else {
  appCsp = app.headers.get("content-security-policy") || "";
  const want = { "cross-origin-opener-policy": "same-origin", "cross-origin-embedder-policy": "require-corp" };
  for (const [name, value] of Object.entries(want)) {
    if (app.headers.get(name) !== value) fail(`/app sends ${name}: ${app.headers.get(name)}`);
  }
  if (!/base-uri 'none'/.test(appCsp) || !/script-src 'self' 'unsafe-eval' 'wasm-unsafe-eval' 'sha256-/.test(appCsp)) {
    fail(`/app's security policy is not the app's: ${appCsp.slice(0, 120)}`);
  }
  if (!/no-cache|no-store|max-age=0/.test(app.headers.get("cache-control") || "")) {
    fail(`/app is cached: ${app.headers.get("cache-control")}`);
  }
  ok(`/app 200, build ${sha}, isolated, its own policy, not cached`);

  // Visits counted by Overlook: on the public pages and the app, with the
  // per-person and secret paths left out, and never on admin or a model's
  // page. Its script is the site's own copy (web/ov/s.js), its hits sent to
  // Overlook: the policy must let them go, or it counts nothing without a
  // word, and must run no script from anywhere else, where a person's own
  // AI key is kept in the site's storage (tools/deploy.sh).
  const counter = /<script defer src="\/ov\/s\.js" data-api="https:\/\/overlook\.technology\/e" data-site="ws_3frcuzvdsh" data-exclude="\/m\/\*\*,\/u\/\*\*,\/c\/\*\*,\/oauth\/\*\*,\/admin"><\/script>/;
  const counted = PAGES.filter((p) => !p.model && p.path !== "/admin").map((p) => p.path);
  for (const path of counted) {
    if (!counter.test(pageHtml[path] || "")) fail(`${path} does not count visits, or counts paths it must not`);
  }
  for (const path of PAGES.filter((p) => p.model || p.path === "/admin").map((p) => p.path)) {
    if (/\/ov\/s\.js|overlook\.technology/.test(pageHtml[path] || "")) fail(`${path} loads the visit counter`);
  }
  if (!counter.test(app.body || "")) fail("/app does not count visits");
  const home = await get("/");
  const siteCsp = home.headers.get("content-security-policy") || "";
  for (const [whose, policy] of [["the app's", appCsp], ["the site's", siteCsp]]) {
    const scripts = (policy.match(/script-src ([^;]*)/) || [])[1] || "";
    if (!scripts || /(^|\s)(https?:|\*|'unsafe-inline')/.test(scripts)) {
      fail(`${whose} policy runs a script from elsewhere, or none: script-src ${scripts || "missing"}`);
    }
    if (!/connect-src [^;]*https:\/\/overlook\.technology/.test(policy)) {
      fail(`${whose} policy does not let the visit counter report`);
    }
  }
  // Its own scripts, and an inline one only by its hash (the gallery's head line that marks an asked address
  // before the first frame, 44c51aef8): never 'unsafe-inline' or a script from elsewhere.
  if (!/^default-src 'self'; script-src 'self'( 'sha256-[A-Za-z0-9+\/]+=*')*;/.test(siteCsp)) fail(`the site's policy is not its own: ${siteCsp.slice(0, 120)}`);
  // The providers a person's own key goes to, straight from the app.
  for (const host of ["https://api.anthropic.com", "https://api.openai.com",
      "https://generativelanguage.googleapis.com", "https://openrouter.ai", "https://api.mistral.ai"]) {
    if (!new RegExp(`connect-src [^;]*${host.replace(/[.]/g, "[.]")}`).test(appCsp)) fail(`the app may not reach ${host}`);
    if (siteCsp.includes(host)) fail(`the site's pages may reach ${host}, which only the app has a key for`);
  }
  ok(`visits counted on ${counted.length} pages and the app, not on admin or a model's page; no script from elsewhere`);

  const built = await get(`/b/${sha}/`);
  if (built.status !== 200 || built.headers.get("content-security-policy") !== appCsp) {
    fail(`/b/${sha}/ answered ${built.status}, or with another policy`);
  }
  // The code pack and what the start reads beside it, the code and the parts
  // after it, what is fetched when wanted, and each language's words, which
  // the page names in GODOT_CONFIG.languages (tools/web/pck_split.py).
  let languages = [];
  try { languages = JSON.parse(config).languages || []; } catch { /* none named: said below */ }
  if (!languages.includes("de")) fail(`/app names no language's words to fetch (GODOT_CONFIG.languages: ${JSON.stringify(languages)})`);
  for (const file of ["index.pck", "index.data.pck", "index.code.bin", "index.parts.bin",
      "index.primitives.bin", "index.hdri.bin", "index.fonts.bin", "version.json", ...languages.map((code) => `index.${code}.bin`)]) {
    const r = await get(`/b/${sha}/${file}`, "HEAD");
    const cache = r.headers.get("cache-control") || "";
    if (r.status !== 200) fail(`/b/${sha}/${file} answered ${r.status}`);
    else if (!cache.includes("immutable")) fail(`/b/${sha}/${file} is not cached for good: ${cache}`);
  }
  // The engine's: sent as brotli, cached for good, and its script under the
  // app's own policy, which each of the engine's threads runs by: a worker
  // takes the policy its script was sent with, and the site's has no wasm.
  if (!engineNoThreads) fail("/app names no engine without threads for iPhones and iPads (GODOT_CONFIG.nothreads)");
  for (const [at, file] of [engine, engineNoThreads].filter(Boolean).flatMap((one) => [[one, "index.js"], [one, "index.wasm"]])) {
    const r = await get(`/e/${at}/${file}`, "HEAD");
    const cache = r.headers.get("cache-control") || "";
    if (r.status !== 200) fail(`/e/${at}/${file} answered ${r.status}`);
    else if (!cache.includes("immutable")) fail(`/e/${at}/${file} is not cached for good: ${cache}`);
    else if (r.headers.get("content-encoding") !== "br") fail(`/e/${at}/${file} is not sent as brotli`);
    else if (!(r.headers.get("content-type") || "").startsWith(file.endsWith(".js") ? "application/javascript" : "application/wasm")) {
      fail(`/e/${at}/${file} is sent as ${r.headers.get("content-type")}, where nosniff runs only a script sent as one`);
    }
    else if (r.headers.get("content-security-policy") !== appCsp) fail(`/e/${at}/${file} is sent under another policy than the app's`);
    else if (r.headers.get("cross-origin-embedder-policy") !== "require-corp") fail(`/e/${at}/${file} is not sent for a cross-origin-isolated page`);
  }
  ok(`/b/${sha}/ and its files 200, cached for good; the engine at /e/${engine}/${engineNoThreads ? ` and the one without threads at /e/${engineNoThreads}/` : ""}, as brotli, under the app's policy`);
}

// -- nothing there ----------------------------------------------------------

console.log("not found");
for (const path of ["/no-such-page", "/deep/no/such/page", "/download/extra",
    `/b/${sha || "x"}/no-such-file.js`, "/img/none.webp"]) {
  const r = await get(path);
  if (r.status !== 404 || !r.body.includes("This brick is missing")) {
    fail(`${path} answered ${r.status}${r.headers.get("location") ? " -> " + r.headers.get("location") : ""}, not the 404 page`);
  } else ok(`${path} 404, the 404 page`);
}
for (const path of ["/parts/no-such-part.lbm", "/sets/no-such-shard.json"]) {
  const r = await get(path);
  if (r.status !== 404 || !(r.headers.get("content-type") || "").startsWith("text/plain")) {
    fail(`${path} answered ${r.status} ${r.headers.get("content-type")}, not a plain 404`);
  } else ok(`${path} 404, plain`);
}

// -- sitemap and robots -----------------------------------------------------

console.log("sitemap and robots");
// The CDN keeps the sitemap an hour (api/share.js), so one kept from
// before a model was published cannot list it: m163's house models held
// a release that way (2026-10-24). What a crawler is served must answer;
// what lists the newest model is the sitemap made now.
const kept = await get("/sitemap.xml");
if (kept.status !== 200 || !/<loc>/.test(kept.body)) fail(`sitemap.xml answered ${kept.status} with no pages`);
const sitemap = await get(`/sitemap.xml?fresh=${Date.now()}`);
const listed = [...sitemap.body.matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => m[1]);
if (sitemap.status !== 200 || !listed.length) fail(`sitemap.xml answered ${sitemap.status} with ${listed.length} pages`);
// Every model in the gallery is in it, the newest among them.
if (modelId && !listed.some((loc) => loc.endsWith(`/m/${modelId}`))) fail(`sitemap.xml does not list the newest model, /m/${modelId}`);
// Eight at a time. One at a time, the 1,641 pages took 525 ms each with
// the CDN cold, as a release's new deployment has it, and 145 s in all
// warm, in a check that took 612-649 s in every release's battery and
// live run (rel-m215 to m217); eight at a time, 42 ms each cold and 29 s
// in all warm, and the whole check 185 s on brickworks.diy (2026-10-30).
// But a page the CDN answers STALE is drawn again after its answer, out of
// the readers' sight, so eight readers flying through kept copies set off
// any number of draws at once: on 2026-12-22 at 11:23:44Z rel-m520's live
// run set off 51 in one second (each model's page a dozen database reads),
// the database answered nothing for 15-27 s, and share_probe's read beside
// it 502'd (bench/results/dbload-2026-12-22). So each STALE answer takes
// its turn, four a second, about what eight readers waiting on MISSes draw.
const STALE_GAP_MS = 250;
let staleNext = 0;
let stales = 0;
const unread = [...listed];
await Promise.all(Array.from({ length: 8 }, async () => {
  for (let loc = unread.shift(); loc; loc = unread.shift()) {
    const r = await get(loc.replace(SITE, "") || "/");
    if (r.status !== 200) fail(`sitemap lists ${loc}, which answers ${r.status}`);
    if (!/^STALE$/i.test(r.headers.get("x-vercel-cache") || "")) continue;
    stales += 1;
    const turn = Math.max(staleNext, Date.now());
    staleNext = turn + STALE_GAP_MS;
    if (turn > Date.now()) await new Promise((done) => setTimeout(done, turn - Date.now()));
  }
}));
if (stales) console.log(`  (${stales} of the sitemap's pages were stale copies, drawn again at most four a second)`);
const robots = await get("/robots.txt");
if (robots.status !== 200 || !/Disallow: \/admin/.test(robots.body) || !/Sitemap: https:\/\/brickworks\.diy\/sitemap\.xml/.test(robots.body)) {
  fail(`robots.txt answered ${robots.status} without Disallow: /admin and the sitemap`);
}
if (!problems.some((p) => /sitemap|robots/.test(p))) ok(`sitemap.xml lists ${listed.length} pages, all 200; robots.txt keeps /admin out`);

// Every page of the site's own (web/sitemap.xml, the file; the models',
// sets' and people's pages are the gallery's to link) is linked from the
// home, its header and footer included, in its own language: /de/<page>
// from /de. The four search pages had no link but /compare's and each
// other's, so a search engine knew them by the sitemap alone (uxaudit15 #4,
// the footer's Tools since toolsB). A tab of the gallery, or a page that is
// another's part, is linked from that page instead (PART_OF), and that page
// from the home.
const PART_OF = { "/builds": "/gallery", "/minifigures": "/gallery", "/linux": "/download", "/counting": "/privacy" };
{
  const own = [...readFileSync(new URL("../../web/sitemap.xml", import.meta.url), "utf8").matchAll(/<loc>([^<]+)<\/loc>/g)]
    .map((m) => m[1].replace(SITE, "") || "/");
  const linksOf = (html) => new Set([...String(html || "").matchAll(/<a\b[^>]*\shref="([^"]+)"/g)]
    .map((m) => m[1].replace(SITE, "").replace(base, "").replace(/[?#].*$/, "") || "/"));
  const read = new Map();
  const linksAt = async (path) => {
    if (!read.has(path)) read.set(path, pageHtml[path] !== undefined ? pageHtml[path] : (await get(path)).body);
    return linksOf(read.get(path));
  };
  let unlinked = 0;
  for (const page of own) {
    const lang = (page.match(/^\/(de|fr|es)(?=\/|$)/) || [])[1] || "";
    const home = lang ? `/${lang}` : "/";
    if (page === home) continue;
    const bare = lang ? page.slice(lang.length + 1) || "/" : page;
    const parent = PART_OF[bare];
    const from = parent ? (lang ? `/${lang}${parent}` : parent) : home;
    const links = await linksAt(from);
    if (!links.has(page)) {
      unlinked += 1;
      fail(`${page} is in the sitemap but ${from} does not link it${parent ? "" : " (its body, header or footer)"}`);
    } else if (parent && !(await linksAt(home)).has(from)) {
      unlinked += 1;
      fail(`${page} is linked from ${from}, which ${home} does not link`);
    }
  }
  if (!unlinked) ok(`each of the sitemap's ${own.length} own pages is linked from its language's home or footer (or its page, PART_OF)`);
}

// -- links and pictures -----------------------------------------------------

console.log("links and pictures");
const checked = new Map();
async function answer(href) {
  try {
    const r = await fetch(href, { method: "GET", redirect: "follow", headers: { "user-agent": "Mozilla/5.0 brickworks-site-check" } });
    return r.status;
  } catch { return 0; }
}
// Whether somebody else's whole site is down: its own front page fails too.
// forums.ldraw.org answered 404 to every post while it was going down
// (12-12), then 521 and refused; a page is gone only when its site is up.
const hostDown = new Map();
async function siteDown(origin) {
  if (!hostDown.has(origin)) hostDown.set(origin, answer(origin + "/").then((s) => s === 0 || s >= 400));
  return hostDown.get(origin);
}
async function resolves(href, from) {
  const url = new URL(href, base + from);
  const local = url.origin === new URL(base).origin || url.origin === SITE;
  if (!local) {
    if (!checked.has(url.href)) checked.set(url.href, await answer(url.href));
    const status = checked.get(url.href);
    // Somebody else's site: only a page that is gone is ours to fix. A
    // 403 or 429 is a bot wall, and a timeout is the network.
    if ((status === 404 || status === 410) && !(await siteDown(url.origin))) fail(`${from} links to ${url.href}, which is gone (${status})`);
    else if (status === 0 || status >= 400) console.log(`  note  ${from} links to ${url.href}: ${status || "no answer"}${status === 404 || status === 410 ? " (its site's front page fails too: the site is down)" : ""}`);
    return;
  }
  const key = url.pathname + url.search;
  if (!checked.has(key)) checked.set(key, (await get(key)).status);
  if (checked.get(key) !== 200) fail(`${from} links to ${key}, which answers ${checked.get(key)}`);
  if (url.hash && url.hash.length > 1) {
    const id = url.hash.slice(1);
    const target = url.pathname === "/" ? pageHtml["/"] : (pageHtml[url.pathname] || (await once(url.pathname)).body);
    const made = MADE_BY[`${url.pathname.replace(COPY, "")}#${id}`];
    const there = new RegExp(`id="${id}"`).test(target || "")
      || (made && new RegExp(`\\.id = "${id}";`).test((await once(made)).body || ""))
      || routedTo(url.pathname, id, target || "");
    if (!there) fail(`${from} links to ${url.pathname}${url.hash}, and there is no such id`);
  }
}
// Ids a page's own script makes once it runs, with the script, as deployed:
// /settings is drawn for whoever is signed in, so its plan's row is not in
// its HTML. Read in that script, an id renamed there still fails here.
// /plans' Upgrade links to it, unchecked until its copies in each language
// joined PAGES (rel-m240). A copy (/de/settings) runs the same scripts, so
// it is looked up by its English address.
const MADE_BY = { "/settings#plan": "/plan.js" };
// A page whose address after # is where its script goes, not an element's
// id: the owner's console (web/admin.js route()), #<section>[/<tab>], one
// of its [data-section]s and a [data-tab] in it.
const ROUTED = new Set(["/admin"]);
const routedTo = (pathname, id, html) => {
  const [section, tab] = id.split("/");
  return ROUTED.has(pathname) && html.includes(`data-section="${section}"`) && (!tab || html.includes(`data-tab="${tab}"`));
};
const COPY = new RegExp(`^/(?:${readdirSync(new URL("../../web/_lang/", import.meta.url))
  .filter((name) => name.endsWith(".json")).map((name) => name.slice(0, -5)).join("|")})(?=/)`);
for (const page of [...PAGES.map((p) => p.path), "/no-such-page"]) {
  const html = pageHtml[page] || (await get(page)).body;
  // Each address as a browser or a crawler reads it, &amp; an &: read as
  // written, a theme's ?theme=X&amp;page=3 asked for page 1, which is
  // there, and the 404 crawlers met behind it went unseen (pagerend).
  const hrefs = [...html.matchAll(/<a\b[^>]*href="([^"]+)"/g)].map((m) => m[1].replace(/&amp;/g, "&"));
  const pictures = [...html.matchAll(/<img\b[^>]*\ssrc="([^"]+)"/g)].map((m) => m[1]);
  for (const set of html.matchAll(/srcset="([^"]+)"/g)) {
    for (const item of set[1].split(",")) pictures.push(item.trim().split(/\s+/)[0]);
  }
  // The clips too (/compare's), their posters, and every script a page names:
  // a clip that is not there shows only its poster, and nothing says so.
  for (const m of html.matchAll(/<(?:source|script|video)\b[^>]*\s(?:src|poster)="([^"]+)"/g)) pictures.push(m[1]);
  // A model page's oEmbed discovery link (api/share.js) is not loaded by the
  // page: it names its answer by its question, so it is asked for whole.
  const alternates = [...html.matchAll(/<link\b[^>]*\brel="alternate"[^>]*\bhref="([^"]+)"/g)].map((m) => m[1]);
  const styles = [...html.matchAll(/<link\b[^>]*href="([^"]+)"/g)].map((m) => m[1]).filter((one) => !alternates.includes(one));
  let count = 0;
  for (const href of new Set(alternates)) {
    const key = new URL(href.replace(/&amp;/g, "&"), base + page);
    if (key.origin !== new URL(base).origin && key.origin !== SITE) continue;
    const r = await once(key.pathname + key.search);
    if (r.status !== 200) fail(`${page} names ${key.pathname}${key.search}, which answers ${r.status}`);
    count += 1;
  }
  for (const href of new Set(hrefs)) {
    if (href.startsWith("mailto:")) continue;
    if (href.startsWith("#")) {
      if (href.length > 1 && !html.includes(`id="${href.slice(1)}"`) && !routedTo(page, href.slice(1), html)) {
        fail(`${page} links to ${href}, and there is no such id`);
      }
      continue;
    }
    await resolves(href, page);
    count += 1;
  }
  for (const src of new Set([...pictures, ...styles])) {
    const key = new URL(src.replace(/&amp;/g, "&"), base + page);
    if (key.origin !== new URL(base).origin && key.origin !== SITE) continue;
    // With its query: a person's own picture is /api/people?op=avatar&id=...,
    // and asked without it the API answers 400 (the home's feed, nightreds
    // unit preview 3, 2026-11-24).
    const r = await once(`${key.pathname}${key.search}`, "HEAD");
    if (r.status !== 200) fail(`${page} loads ${key.pathname}${key.search}, which answers ${r.status}`);
    count += 1;
  }
  ok(`${page}: ${count} links, pictures and files resolve`);
}

// -- in a browser -----------------------------------------------------------

console.log("in a browser");
const browser = await launch({ signedOut: true });
const SHOTS = [["/", "home"], ["/gallery", "gallery"], ["/download", "download"], ["/changelog", "changelog"],
  ["/compare", "compare"], ["/faq", "faq"], ["/privacy", "privacy"], ["/admin", "admin"], ["/profile", "profile"], ["/settings", "settings"], ["/takedown", "takedown"], ["/no-such-page", "404"], ...(modelId ? [[`/m/${modelId}`, "model"]] : [])];
for (const [label, width, height] of [["phone", 390, 844], ["laptop", 1280, 900]]) {
  for (const [path, name] of SHOTS) {
    const context = await browser.newContext({ viewport: { width, height }, extraHTTPHeaders: headers });
    bypassCookie(context, headers);
    const page = await context.newPage();
    const said = [];
    page.on("console", (m) => { if (m.type() === "error") said.push(m.text().slice(0, 160)); });
    page.on("pageerror", (e) => said.push(String(e).slice(0, 160)));
    try {
      await page.goto(base + path, { waitUntil: "load", timeout: 60000 });
      // The gallery's tabs draw their cards after load, from the API; the page
      // says "asking" (data-browse) until the tab's answer comes.
      await page.waitForFunction(() => !document.getElementById("models")
        || ["ready", "broken"].includes(document.documentElement.dataset.browse), null, { timeout: 20000 }).catch(() => {});
      // Every lazy picture in, so the full-page shot shows the page as read.
      await allPictures(page);
      await page.waitForTimeout(400);
      // The home feed draws its cards from the API after load, so their
      // pictures can start after the first wait: wait for those too. Broken
      // is a picture that finished with nothing (complete, no width), as
      // download_check reads it. One still on its way is not: rel-m330's second
      // live run named six home pictures that answer 200 image/webp in 0.2 s,
      // read in flight on a loaded box, as sitewalk2's preview run did three
      // (2026-11-24).
      await allPictures(page);
      const seen = await page.evaluate(() => ({
        scrollW: document.documentElement.scrollWidth,
        clientW: document.documentElement.clientWidth,
        broken: [...document.images].filter((i) => i.complete && !i.naturalWidth).map((i) => i.currentSrc || i.src),
      }));
      // A page's clips (/compare's): none fetched before it is scrolled to,
      // and each, scrolled to, playing on its own, muted. Playwright's
      // Chromium has no H.264, so this is the AV1; the H.264 MP4 is checked
      // above as a file that answers.
      // How far a clip has played is the length of what it has played, not
      // where it is now: the clips loop, and at 1280 x 900 the next clip is
      // already a third on screen while the one before it is centred, so it
      // starts 4 s before its own turn and is read 8 s in. Stability, 7.7 s
      // long, had looped just before and read 0.12 to 0.26 s on every
      // release from rel-m407 on, though it began within 40 ms of showing
      // (loose410, at six times slower too).
      const clips = await page.evaluate(() => [...document.querySelectorAll("video[data-play]")]
        .map((v) => ({ below: v.getBoundingClientRect().top > innerHeight, loading: v.networkState === 2 })));
      if (clips.length) {
        const early = clips.filter((c) => c.below && c.loading).length;
        if (early) fail(`${path} at ${label} width fetches ${early} clips before they are scrolled to`);
        const played = [];
        for (let n = 0; n < clips.length; n++) {
          await page.evaluate((i) => document.querySelectorAll("video[data-play]")[i].scrollIntoView({ block: "center" }), n);
          await page.waitForTimeout(4000);
          played.push(await page.evaluate((i) => {
            const v = document.querySelectorAll("video[data-play]")[i];
            let span = 0;
            for (let r = 0; r < v.played.length; r++) span += v.played.end(r) - v.played.start(r);
            return { time: v.currentTime, played: Math.round(span * 100) / 100, paused: v.paused, muted: v.muted,
              src: v.currentSrc.split("/").pop() };
          }, n));
        }
        const still = played.filter((p) => p.paused || p.played < 0.5 || !p.muted);
        if (still.length) fail(`${path} at ${label} width: ${still.length} of ${clips.length} clips did not play, muted: ${JSON.stringify(still)}`);
        else ok(`${path} at ${label} width: ${clips.length} clips play muted when scrolled to (${played.map((p) => p.src).join(", ")})`);
        await page.evaluate(() => window.scrollTo(0, 0));
      }
      if (seen.scrollW > seen.clientW + 1) fail(`${path} at ${label} width scrolls sideways (${seen.scrollW}px in ${seen.clientW}px)`);
      if (seen.broken.length) fail(`${path} at ${label} width has broken pictures: ${seen.broken.slice(0, 3).join(", ")}`);
      // A 404 is the page's own answer here, not an error in it.
      const errors = said.filter((t) => !(name === "404" && /404/.test(t)));
      if (errors.length) fail(`${path} at ${label} width logged: ${errors.slice(0, 2).join(" | ")}`);
      await page.screenshot({ path: `${out}/${name}-${label}.png`, fullPage: true, timeout: 30000 });
    } catch (trouble) {
      fail(`${path} at ${label} width: ${trouble.message.split("\n")[0]}`);
    }
    await context.close();
  }
  ok(`${label}: ${SHOTS.length} pages, shots in ${out}/`);
}

// The AI apps' pages, made from the table the app's Connect your AI reads:
// a person on a phone in dark mode reads the same steps as on a laptop.
const ASSISTANTS = JSON.parse(readFileSync(new URL("../../assets/assistants.json", import.meta.url), "utf8")).assistants;
const CONNECT = ["/docs/connect", ...ASSISTANTS.map((row) => `/docs/connect-${row.id.replaceAll("_", "-")}`)];
const SHOWN = new Set(["/docs/connect", "/docs/connect-claude", "/docs/connect-chatgpt"]);
for (const [width, height] of [[390, 844], [1280, 900]]) {
  for (const theme of ["light", "dark"]) {
    let drawn = 0;
    for (const path of CONNECT) {
      const context = await browser.newContext({ viewport: { width, height }, extraHTTPHeaders: headers,
        colorScheme: theme, isMobile: width < 600, hasTouch: width < 600 });
      bypassCookie(context, headers);
      const page = await context.newPage();
      const said = [];
      page.on("console", (m) => { if (m.type() === "error") said.push(m.text().slice(0, 160)); });
      page.on("pageerror", (e) => said.push(String(e).slice(0, 160)));
      try {
        const answer = await page.goto(base + path, { waitUntil: "load", timeout: 60000 });
        await page.waitForTimeout(300);
        const seen = await page.evaluate(() => ({
          scrollW: document.documentElement.scrollWidth, clientW: document.documentElement.clientWidth,
          bg: getComputedStyle(document.body).backgroundColor,
          heads: [...document.querySelectorAll(".docs-article h2")].map((h) => h.id),
        }));
        const want = theme === "dark" ? "rgb(11, 12, 14)" : "rgb(251, 251, 250)";
        const five = path === "/docs/connect" || ["before", "add", "sign-in", "build", "trouble"].every((id) => seen.heads.includes(id));
        if (answer?.status() !== 200) fail(`${path} at ${width} ${theme} answered ${answer?.status()}`);
        else if (seen.scrollW > seen.clientW + 1) fail(`${path} at ${width} ${theme} scrolls sideways (${seen.scrollW}px in ${seen.clientW}px)`);
        else if (seen.bg !== want) fail(`${path} at ${width} ${theme} is drawn in ${seen.bg}, not the theme's ${want}`);
        else if (!five) fail(`${path} at ${width} ${theme} has not its five headings: ${seen.heads.join(", ")}`);
        else if (said.length) fail(`${path} at ${width} ${theme} logged: ${said.slice(0, 2).join(" | ")}`);
        else drawn += 1;
        if (SHOWN.has(path)) {
          await page.screenshot({ path: `${out}/${path.slice(6)}-${width}-${theme}.png`, fullPage: true, timeout: 30000 });
        }
      } catch (trouble) {
        fail(`${path} at ${width} ${theme}: ${trouble.message.split("\n")[0]}`);
      }
      await context.close();
    }
    if (drawn === CONNECT.length) ok(`${width} px ${theme}: /docs/connect and ${ASSISTANTS.length} AI apps' pages drawn whole, nothing sideways`);
  }
}
await browser.close();

// The visit counter itself, as a visitor's browser runs it: the site's own
// copy loaded, and a page view sent to Overlook under the page's policy and
// isolation. The view is answered here, never counted: a check is not a
// visit. The counter counts nothing in a browser a program drives
// (navigator.webdriver), and launch() makes a person's, whose is false.
{
  const real = await launch({ signedOut: true, realCounter: true });
  const context = await real.newContext({ viewport: { width: 1280, height: 900 }, extraHTTPHeaders: headers });
  bypassCookie(context, headers);
  const sent = [];
  await context.route("https://overlook.technology/**", (route) => {
    sent.push({ url: route.request().url(), body: route.request().postData() || "" });
    return route.fulfill({ status: 202, body: "",
      headers: { "cross-origin-resource-policy": "cross-origin", "access-control-allow-origin": "*" } });
  });
  const page = await context.newPage();
  const errors = [];
  page.on("console", (m) => { if (m.type() === "error") errors.push(m.text().slice(0, 160)); });
  const counter = page.waitForResponse((r) => r.url() === base + "/ov/s.js", { timeout: 30000 }).catch(() => null);
  await page.goto(base + "/", { waitUntil: "load", timeout: 60000 }).catch(() => {});
  const answer = await counter;
  await page.waitForTimeout(1500);
  const view = sent.find((one) => one.url === "https://overlook.technology/e" && /"n":"pageview"/.test(one.body)
    && /"s":"ws_3frcuzvdsh"/.test(one.body));
  if (!answer || answer.status() !== 200) fail(`the visit counter did not load from the site: ${answer ? answer.status() : "no answer"}`);
  else if (!view) fail(`the visit counter sent no page view to Overlook: ${sent.map((one) => one.url).join(", ") || "nothing"}`);
  else if (errors.length) fail(`the page with the visit counter logged: ${errors[0]}`);
  else ok("the visit counter runs from the site's own copy and reports to Overlook");
  await real.close();
}

// The app, signed in as anyone using it is, at its own address.
if (sha && args["no-app"] === undefined) {
  const appBrowser = await launch();
  const context = await appBrowser.newContext({ viewport: { width: 1280, height: 800 }, extraHTTPHeaders: headers });
  bypassCookie(context, headers);
  const page = await context.newPage();
  try {
    await page.goto(`${base}/app?view=AAAAAAAAAA`, { waitUntil: "domcontentloaded", timeout: 120000 });
    await page.goto(`${base}/app`, { waitUntil: "domcontentloaded", timeout: 120000 });
    await page.waitForSelector("#boot.done", { state: "attached", timeout: 240000 });
    const where = await page.evaluate(() => location.pathname + location.search);
    if (where !== "/app") fail(`after it booted the address bar says ${where}, not /app`);
    const version = await page.evaluate(async () => {
      const at = new URL("version.json", new URL(GODOT_CONFIG.executable, location.href)).href;
      const r = await fetch(at);
      return { at, status: r.status, body: r.ok ? await r.json() : null };
    });
    if (version.status !== 200 || !version.body || !String(sha).startsWith(String(version.body.commit).replace(/-dirty$/, ""))) {
      fail(`the Help panel's version.json (${version.at}) answered ${version.status}: ${JSON.stringify(version.body)}`);
    } else ok(`/app booted at /app; version.json ${new URL(version.at).pathname} says ${version.body.commit}`);
    await page.screenshot({ path: `${out}/app-laptop.png`, timeout: 20000 }).catch(() => {});
  } catch (trouble) {
    fail(`/app did not boot: ${trouble.message.split("\n")[0]}`);
  }
  await appBrowser.close();
}

if (problems.length) {
  console.log(`site_check: ${problems.length} problem(s)`);
  process.exit(1);
}
console.log(`site_check ok: ${base}`);
