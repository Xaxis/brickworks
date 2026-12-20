// Does the download page offer each computer its own system's build where a
// release offers it, and say why not where it does not, under the site's
// rules?
//
//   node tools/web/download_check.mjs                     web/ as it is
//   node tools/web/download_check.mjs --manifest=FILE     ...with FILE as /releases.json too
//   node tools/web/download_check.mjs --url=https://brickworks.diy/download
//   VERCEL_BYPASS=… node tools/web/download_check.mjs --url=<a preview>/download
//   --shots=DIR                                           each system's page at its width and at 390 px,
//                                                         light and dark
//   --width=N                                             a computer's width (default 1280)
//   --port=N                                              serve web/ on N (default: any free)
//
// The owner, 2026-12-13: Linux now, macOS and Windows once they are signed;
// 12-19 (dlpage): the page redesigned, its main button the visitor's own
// system's. /releases.json says which systems are offered ("offered",
// tools/release.py publish), and the page follows it with no edit of its
// own. Locally the page is read three ways: with web/releases.json as
// committed (Linux alone since 0.20.0, the latest release's own lines under
// New in, a test's to keep: tests/test_download_highlights.py); with every
// system published (the committed latest with a made-up macOS disk image
// and zip and a Windows installer and zip, or --manifest's list); and with
// none offered (before 0.20.0). On a deployment, with what it serves: its
// own /releases.json says what is offered, and the page is held to it.
//
// Ten browsers: Windows, a Mac with Apple silicon, one with Intel, Safari on
// a Mac (which says neither), Linux, Linux on Arm, a Chromebook, an iPhone,
// an iPad (which says it is a Mac, with a touch screen) and an Android phone.
// A computer whose system is offered has one primary button, Download for
// it, to its first file (AppImage, disk image, installer), with its version,
// kind and size, the Mac's chip where the browser told it ("for Apple
// silicon", "for Intel": one universal disk image serves both), and a way
// to the other files and systems; how to start each and every file's
// checksum folded under them. Any other has one primary button, Open the
// studio, into the app (/app), and a line saying why: its system coming
// soon, signed (a Mac, Windows); the desktop app being for computers (a
// phone, a tablet); none for ChromeOS, none for Arm. Every one sees every
// system's card, its own marked This computer: an offered one with each of
// its files, any other Coming soon and no file. Nowhere a file of a system
// not offered, a button for one, or a word past 150 before anything is
// opened. Nothing past the edge at the system's width or at 390 px, no error
// in the console, and every link on the page answers (a made-up file's
// address only on a deployment).
// tools/web/coming_soon_check.mjs holds every other page, in every language,
// to offering no installer, and this one to offering none but the list's.
//
// Locally the page is served with a content security policy at least as
// strict as the one tools/deploy.sh sends: scripts and connections to the
// page's own origin only, no inline script. A page that works here works
// there.
//
// And the gallery, /gallery (web/gallery.html), under the same policy: its
// script draws the listed models from /api/share?op=list, a page at a time.
// Locally the list is a made-up one of 26 models — one with no picture, one
// whose name is markup — so the check sees two pages and a name that must
// be shown as the text it is; against a deployment, what it lists. The
// first page is drawn with Show more (web/pager.js), and the next only
// when it is pressed, never by itself. Brought into view, Show more asks
// for the next page ahead; pressed as a person does while that page is
// still on its way (locally a later page takes LATER_PAGE_MS to come), the
// press is kept and the page drawn as it comes, one press enough and the
// page asked for once (a press then was lost before 2026-10-29: Show more
// was disabled); locally Show more is then gone. A deployment that lists
// more than a page is paged the same way.
// No error in the console (a refused script or fetch is one), and no
// sideways scroll on a phone or a laptop. --shots gets gallery-phone.png and
// gallery-laptop.png. Locally the made-up list answers a search and a kind
// as the real one does, so the check also types in the search box, picks a
// kind, finds nothing and clears it, and opens an address asking for a kind
// there is not: the address says each question, and the page the answer.
//
// Each system is a real browser told it is that system the way a browser
// says so: the user agent, navigator.platform and the client hints, through
// the DevTools protocol. Playwright's userAgent option changes only the
// first, and the page reads the other two first, so a "Mac" would have been
// offered the Linux build and the check would have been checking nothing.
import { launch, allPictures } from "./browser.mjs";
import { createServer } from "node:http";
import { createHash } from "node:crypto";
import { execFileSync } from "node:child_process";
import { readFile, mkdir, mkdtemp, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { resolve, join, extname } from "node:path";
import { TYPES } from "./static_server.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));

// The site's own policy (tools/deploy.sh): no script from elsewhere, the
// visit counter being the site's own copy (web/ov/s.js), which reports to
// Overlook, answered here (browser.mjs quietCounter).
const CSP = "default-src 'self'; script-src 'self'; "
  + "connect-src 'self' https://overlook.technology; "
  + "style-src 'self' 'unsafe-inline'; img-src 'self' data:; object-src 'none'; "
  + "base-uri 'none'; form-action 'none'; frame-ancestors 'none'";
// A page's own inline scripts allowed by their hash alone, as tools/deploy.sh's
// site_hashes allows the site's (seo2, 2026-12: the gallery's one line that marks
// an address asking anything): without it here, /gallery's was refused, a red the
// real site never had (polishC).
const policyFor = (page) => {
  const hashes = [...String(page).matchAll(/<script>([\s\S]*?)<\/script>/g)]
    .map(([, body]) => `'sha256-${createHash("sha256").update(body).digest("base64")}'`);
  return hashes.length ? CSP.replace("script-src 'self';", `script-src 'self' ${[...new Set(hashes)].join(" ")};`) : CSP;
};

const CHROME = "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0";
const brands = [{ brand: "Chromium", version: "130" }, { brand: "Not?A_Brand", version: "99" }];
const SAFARI = "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.2";
// A computer's window (--width=1440 for a wider look); a phone is 390, a tablet 820.
const WIDE = Number(args.width) || 1280;
// Each browser: what it says (the user agent, navigator.platform, the client
// hints and their architecture, or none: Safari has no userAgentData), its
// touch points, the system it is offered where that is out ("" for none),
// and else what its line says.
const SYSTEMS = [
  { label: "windows", width: WIDE, ua: `Mozilla/5.0 (Windows NT 10.0; Win64; x64) ${CHROME} Safari/537.36`,
    platform: "Win32", hints: { platform: "Windows", mobile: false }, arch: "x86", system: "windows" },
  { label: "mac-apple", width: WIDE, ua: `Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) ${CHROME} Safari/537.36`,
    platform: "MacIntel", hints: { platform: "macOS", mobile: false }, arch: "arm", system: "macos", chip: "for Apple silicon",
    soon: /For your Mac with Apple silicon, it is coming soon, signed/ },
  { label: "mac-intel", width: WIDE, ua: `Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) ${CHROME} Safari/537.36`,
    platform: "MacIntel", hints: { platform: "macOS", mobile: false }, arch: "x86", system: "macos", chip: "for Intel",
    soon: /For your Mac with Intel, it is coming soon, signed/ },
  { label: "mac-safari", width: WIDE, ua: `Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) ${SAFARI} Safari/605.1.15`,
    platform: "MacIntel", hints: null, system: "macos", chip: "", soon: /For macOS, it is coming soon, signed/ },
  { label: "linux", width: WIDE, ua: `Mozilla/5.0 (X11; Linux x86_64) ${CHROME} Safari/537.36`,
    platform: "Linux x86_64", hints: { platform: "Linux", mobile: false }, arch: "x86", system: "linux" },
  { label: "linux-arm", width: WIDE, ua: `Mozilla/5.0 (X11; Linux x86_64) ${CHROME} Safari/537.36`,
    platform: "Linux aarch64", hints: { platform: "Linux", mobile: false }, arch: "arm", system: "", card: "",
    why: /for Intel and AMD, not Arm/ },
  { label: "chromeos", width: WIDE, ua: `Mozilla/5.0 (X11; CrOS x86_64 16002.44.0) ${CHROME} Safari/537.36`,
    platform: "Linux x86_64", hints: { platform: "Chrome OS", mobile: false }, arch: "x86", system: "", card: "",
    why: /no desktop app for ChromeOS/ },
  { label: "iphone", width: 390, ua: `Mozilla/5.0 (iPhone; CPU iPhone OS 18_2 like Mac OS X) ${SAFARI} Mobile/15E148 Safari/604.1`,
    platform: "iPhone", hints: null, touch: 5, mobile: true, system: "", card: "", why: /for computers\. On this phone/ },
  { label: "ipad", width: 820, ua: `Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) ${SAFARI} Safari/605.1.15`,
    platform: "MacIntel", hints: null, touch: 5, system: "", card: "", why: /for computers\. On this tablet/ },
  { label: "android", width: 390, ua: `Mozilla/5.0 (Linux; Android 14; Pixel 8) ${CHROME} Mobile Safari/537.36`,
    platform: "Linux armv8l", hints: { platform: "Android", mobile: true }, arch: "arm", touch: 5, mobile: true,
    system: "", card: "", why: /for computers\. On this phone/ },
];
const NAMES = { windows: "Windows", macos: "macOS", linux: "Linux" };
// Each system's first file, the one its button gives.
const FIRST = { linux: "AppImage", macos: "dmg", windows: "installer" };
let server = null;
let target = args.url;
// The list each scenario's pages were built with; a page is served as
// tools/site.py builds it for that list (tools/offered.py: every page's words
// for what is offered, and the download page's own copy of it, which it
// draws its first frame from, dlflash).
let builtFor = "none";
const builtList = join(await mkdtemp(join(tmpdir(), "download-check-")), "releases.json");
const ORDER = ["linux", "macos", "windows"];
const stateOf = (manifest) => ORDER.filter((s) => (manifest?.offered || []).includes(s)).join(",") || "none";
// A protected preview lets this check in with the bypass; production ignores
// it. And without Vercel's preview toolbar, whose script the site's security
// policy rightly refuses: it is injected for a browser that does not say it is
// headless, as this one says it is Chrome on each system, and is never on the
// real site.
const bypass = process.env.VERCEL_BYPASS
  ? { "x-vercel-protection-bypass": process.env.VERCEL_BYPASS, "x-vercel-skip-toolbar": "1" } : {};
// The gallery's made-up list, for a check with no deployment behind it.
const HOSTILE = `<img src=x onerror="document.title='owned'">Hostile & "named"`;
const LISTED = Array.from({ length: 26 }, (_, n) => ({
  id: `Gal${String(n).padStart(7, "0")}`,
  name: n === 0 ? HOSTILE : `Listed model ${n + 1}`,
  author: n % 3 === 0 ? null : `Builder ${n}`,
  parts: 12 + n * 37,
  image: n === 1 ? null : "yes",
  kind: n % 2 ? "space" : "castle",
  views: 26 - n,
}));
const KINDS = [{ id: "castle", label: "Castles and fantasy" }, { id: "space", label: "Space" }];
let galleryTarget = "";
// How long the made-up list takes to give a page after the first, and how
// many such pages it has been asked for and not yet given.
const LATER_PAGE_MS = 1500;
let laterAsked = 0;
let laterOut = 0;
if (!target) {
  const root = resolve("web");
  const picture = await readFile(join(root, "share.png"));
  server = createServer(async (request, response) => {
    const url = new URL(request.url, "http://x");
    const path = url.pathname;
    const headers = { "Content-Security-Policy": CSP, "X-Content-Type-Options": "nosniff",
      "Cross-Origin-Opener-Policy": "same-origin", "Cross-Origin-Embedder-Policy": "require-corp",
      "Cross-Origin-Resource-Policy": "same-origin" };
    if (path === "/api/share" && url.searchParams.get("op") === "list") {
      const page = Number(url.searchParams.get("page") || 1);
      const words = (url.searchParams.get("q") || "").toLowerCase();
      const kind = url.searchParams.get("kind") || "";
      if (kind && !KINDS.some((k) => k.id === kind)) {
        response.writeHead(400, { ...headers, "Content-Type": "application/json" });
        return response.end(JSON.stringify({ error: "kind is one of castle, space" }));
      }
      const found = LISTED.filter((m) => (!words || m.name.toLowerCase().includes(words))
        && (!kind || m.kind === kind));
      const models = found.slice((page - 1) * 24, page * 24).map((m) => ({ ...m,
        url: `http://x/m/${m.id}`, image: m.image ? `http://x/m/${m.id}.png` : null }));
      if (page > 1) {
        laterAsked += 1;
        laterOut += 1;
        await new Promise((done) => setTimeout(done, LATER_PAGE_MS));
        laterOut -= 1;
      }
      response.writeHead(200, { ...headers, "Content-Type": "application/json" });
      return response.end(JSON.stringify({ page, per_page: 24, more: page * 24 < found.length, models,
        kinds: KINDS, sizes: [{ id: "small", label: "Small, under 200 parts" }],
        sorts: [{ id: "newest", label: "Newest" }, { id: "views", label: "Most viewed" }] }));
    }
    // The front's shelves (a pick, small builds) are the discovery flow's to
    // check: empty here, so the list below them is what is judged. Unanswered,
    // the gallery logged a 404 for them on every load.
    if (path === "/api/share" && url.searchParams.get("op") === "shelves") {
      response.writeHead(200, { ...headers, "Content-Type": "application/json" });
      return response.end(JSON.stringify({ pick: null,
        small: { size: "small", label: "Small, under 200 parts", most: 200, models: [], more: false } }));
    }
    // The beta's bar asks on every page whether the beta is open (web/betabar.js,
    // since 2026-11-09). Off here: the bar is betahome_flow's to judge, and
    // unanswered, every page logged a 404.
    if (path === "/api/plans" && url.searchParams.get("op") === "beta_spots") {
      response.writeHead(200, { ...headers, "Content-Type": "application/json" });
      return response.end(JSON.stringify({ beta: "off" }));
    }
    // The gallery's other rooms, Builds and Lists (web/gallery.js showShelves, community1),
    // each asked for a first page to show its tab: empty here, so their tabs stay away and
    // the models' list is what is judged. Unanswered, the gallery logged a 404 for each.
    if (path === "/api/people" && ["builds", "collections"].includes(url.searchParams.get("op"))) {
      response.writeHead(200, { ...headers, "Content-Type": "application/json" });
      return response.end(JSON.stringify({ photos: [], collections: [], more: false }));
    }
    // And the site's notice (web/notice.js, since 2026-11-18), none here: unanswered,
    // every page logged a 404 (polishC).
    if (path === "/api/plans" && url.searchParams.get("op") === "notice") {
      response.writeHead(200, { ...headers, "Content-Type": "application/json" });
      return response.end(JSON.stringify({ notice: null }));
    }
    if (/^\/m\/[A-Za-z0-9]{10}\.png$/.test(path)) {
      response.writeHead(200, { ...headers, "Content-Type": "image/png" });
      return response.end(picture);
    }
    // The host's clean addresses: /changelog is changelog.html.
    const clean = path === "/" ? "index.html" : extname(path) ? path.slice(1) : `${path.slice(1)}.html`;
    const file = join(root, clean);
    try {
      let body = await readFile(file);
      if (extname(file) === ".html" && (body.includes("data-desktop=") || body.includes('id="releases-built"'))) {
        body = execFileSync("python3", ["tools/offered.py", `--state=${builtFor}`, `--releases=${builtList}`], { input: body });
      }
      response.writeHead(200, { "Content-Type": TYPES[extname(file)] || "application/octet-stream",
        "Content-Security-Policy": extname(file) === ".html" ? policyFor(body) : CSP, "X-Content-Type-Options": "nosniff",
        "Cross-Origin-Opener-Policy": "same-origin", "Cross-Origin-Embedder-Policy": "require-corp",
        "Cross-Origin-Resource-Policy": "same-origin" });
      response.end(body);
    } catch {
      response.writeHead(404).end();
    }
  });
  await new Promise((done) => server.listen(Number(args.port || 0), "127.0.0.1", done));
  target = `http://127.0.0.1:${server.address().port}/download.html`;
  galleryTarget = `http://127.0.0.1:${server.address().port}/gallery`;
}

const browser = await launch({ quiet: true, signedOut: true });  // a page of the site, not the app
const problems = [];
if (args.shots) await mkdir(args.shots, { recursive: true });
const links = new Set();

// A console error as said, and for a resource that failed, its address: "a status
// of 404" alone named nothing to fix (polishC).
const errorSaid = (m) => {
  const at = m.location()?.url || "";
  return /Failed to load resource/.test(m.text()) && at ? `${m.text()} (${at.replace(/^https?:\/\/[^/]+/, "")})` : m.text();
};

// What a person sees, read off the page as drawn.
const look = (page) => page.evaluate(() => {
  const shown = (e) => !!e && !e.hidden && e.getClientRects().length > 0;
  const main = document.querySelector("main");
  const ctas = [...main.querySelectorAll("a.cta, button.cta")].filter(shown);
  const said = (e) => (e && shown(e) ? e.innerText.replace(/\s+/g, " ").trim() : "");
  return {
    heading: main.querySelector("h1")?.textContent.replace(/\s+/g, " ").trim() || "",
    eyebrow: main.querySelector(".eyebrow")?.innerText.replace(/\s+/g, " ").trim() || "",
    primary: ctas.filter((e) => !e.classList.contains("ghost"))
      .map((e) => ({ text: e.textContent.replace(/[→\s]+/g, " ").trim(), href: e.getAttribute("href") })),
    buttons: ctas.map((e) => e.textContent.replace(/\s+/g, " ").trim()),
    every: [...document.querySelectorAll("a[href], button")].map((e) => ({ href: e.href || "",
      text: e.textContent.replace(/\s+/g, " ").trim() })),
    text: main.innerText,
    words: main.innerText.split(/\s+/).filter(Boolean).length,
    // The first screen's line under the button, and why there is none.
    meta: said(document.getElementById("offer-meta")),
    why: said(document.getElementById("why")),
    others: [...document.querySelectorAll("#others a")].filter(shown).map((a) => a.getAttribute("href")),
    // Every system's card: marked as this computer or not, its files, Coming soon.
    cards: Object.fromEntries([...main.querySelectorAll(".platform")].map((card) => [card.dataset.os, {
      here: shown(card.querySelector("[data-here]")),
      files: [...card.querySelectorAll("[data-files] a")].filter(shown).map((a) => a.getAttribute("href")),
      soon: shown(card.querySelector("[data-soon]")),
      needs: said(card.querySelector("[data-needs]")),
    }])),
    // The fold for people who have the app (uxaudit14 #8): its line, and the words it holds when opened.
    had: { shown: shown(document.getElementById("had")),
      line: document.querySelector("#had summary")?.textContent.trim() || "",
      words: document.getElementById("had")?.textContent.replace(/\s+/g, " ").trim() || "" },
  };
});
// Everything in main inside the window: no box cut off at the edge, no page
// that scrolls sideways.
const fits = (page) => page.evaluate(() => {
  const width = document.documentElement.clientWidth;
  const out = [...document.querySelectorAll("main *")].filter((e) => {
    if (!e.getClientRects().length) return false;
    const box = e.getBoundingClientRect();
    return box.right > width + 0.5 || box.left < -0.5 || e.scrollWidth > e.clientWidth + 1 && getComputedStyle(e).overflowX !== "visible";
  }).map((e) => `${e.tagName.toLowerCase()}${e.id ? "#" + e.id : ""}${e.className ? "." + String(e.className).split(" ")[0] : ""}`);
  return { out: [...new Set(out)].slice(0, 4), scrollW: document.documentElement.scrollWidth, width };
});
const hrefs = (page) => page.evaluate(() => [...document.querySelectorAll("main a[href]")].map((a) => a.href));

// The list as committed; with every system published, as tools/release.py
// publish writes a release for all three (in the feed, with a macOS disk
// image and zip and a Windows installer and zip beside Linux's three, shaped
// as 0.19.0's were); and with none offered, as before 0.20.0.
const COMMITTED = JSON.parse(await readFile(join(resolve("web"), "releases.json"), "utf8"));
function everySystem(list) {
  const latest = list.releases.find((r) => r.version === list.latest);
  const v = latest.version;
  const at = `https://github.com/Xaxis/brickworks-releases/releases/download/v${v}/`;
  const made = [["macos", "universal", "dmg", `macos-universal.dmg`, 765600904],
    ["macos", "universal", "zip", `macos-universal.zip`, 787992574],
    ["windows", "x86_64", "installer", `windows-x86_64-setup.exe`, 406686545],
    ["windows", "x86_64", "zip", `windows-x86_64.zip`, 766307323]].map(([os, arch, kind, end, size], n) => ({
    os, arch, kind, name: `Brickworks-${v}-${end}`, size, sha256: String(n + 5).repeat(64), url: `${at}Brickworks-${v}-${end}`,
    unpacked: 1652379648, ...(os === "macos" ? { min_macos: { x86_64: "10.13", arm64: "11.0" }, signed: "developer-id", notarized: true }
      : { signed: true }) }));
  return { ...list, offered: ["linux", "macos", "windows"],
    releases: [{ ...latest, in_feed: true, files: [...latest.files.filter((f) => f.os === "linux"), ...made] },
      ...list.releases.filter((r) => r !== latest)] };
}
// Each: its name, the list /releases.json serves, and the one its pages were
// built with (the same, but for a release published since the deployment,
// which the page picks up from /releases.json after its first frame).
const scenarios = args.url ? [["as served", null, null]]
  : [["as committed", COMMITTED, COMMITTED],
     ...[args.manifest ? JSON.parse(await readFile(args.manifest, "utf8")) : everySystem(COMMITTED)]
       .map((all) => [["all published", all, all], ["published since", all, COMMITTED]]).flat(),
     ...[{ ...COMMITTED, offered: [] }].map((none) => ["none offered", none, none])];
// The page's script and its list each come this late (ms) here: the page
// draws its first frame before either, so its main button is the one it ends
// with from that frame on (dlflash: on a slow line a Linux visitor saw Open
// the studio swap to Download for Linux a round trip later).
const LATE_MS = 700;
// A system's file, by its name's end.
const FILE_OF = {
  linux: /\.(?:deb|appimage|rpm)(?:$|[?#])|-linux-[\w.-]*\.(?:zip|tar\.xz)(?:$|[?#])/i,
  macos: /\.(?:dmg|pkg)(?:$|[?#])|-macos-[\w.-]*\.(?:zip|tar\.xz)(?:$|[?#])/i,
  windows: /\.(?:msi|exe)(?:$|[?#])|-windows-[\w.-]*\.(?:zip|tar\.xz)(?:$|[?#])/i,
};
const NAMED = {
  linux: /[\w-]+\.(?:deb|AppImage|tar\.xz)\b/i,
  macos: /[\w-]+\.dmg\b|-macos-[\w.-]*\.zip\b/i,
  windows: /[\w-]+\.(?:msi|exe)\b|-windows-[\w.-]*\.zip\b/i,
};

for (const [scenario, given, built] of scenarios) {
  // As served, the deployment's own /releases.json, read as its page reads
  // it: the page is held to what that list offers. Guessed from the page
  // (an AppImage linked, a Download for Linux pressed), a Mac's view, where
  // Linux is a click away and its files are linked only in the fold, read as
  // Linux not offered, and its true eyebrow and links failed (rel-m504).
  const manifest = given || await fetch(new URL("/releases.json", target), { headers: bypass, cache: "no-cache" })
    .then((answer) => (answer.ok ? answer.json() : null)).catch(() => null);
  const offered = new Set(manifest ? manifest.offered || [] : []);
  builtFor = stateOf(built || manifest);
  if (!args.url) await writeFile(builtList, JSON.stringify(built));
  const latest = manifest && (manifest.releases || []).find((r) => r.version === manifest.latest);
  const filesOf = (os) => (latest && offered.has(os) ? (latest.files || []).filter((f) => f.os === os) : []);
  // The systems this release gives a file to, as the page lists them.
  const out = ["windows", "macos", "linux"].filter((os) => filesOf(os).length);
  const tag = scenario.replace(/\s+/g, "-");
  for (const system of SYSTEMS) {
    if (["none offered", "published since"].includes(scenario)
      && !["linux", "mac-apple", "android"].includes(system.label)) continue;
    const touch = system.touch || 0;
    const context = await browser.newContext({ viewport: { width: system.width, height: 900 },
      isMobile: !!system.mobile, hasTouch: touch > 0, extraHTTPHeaders: args.url ? bypass : {} });
    const late = (route) => new Promise((done) => setTimeout(done, LATE_MS)).then(() => route);
    if (given) {
      await context.route(/\/releases\.json(?:\?|$)/, (route) => late(route).then(() => route.fulfill({
        status: 200, contentType: "application/json", body: JSON.stringify(given) })));
    } else {
      await context.route(/\/releases\.json(?:\?|$)/, (route) => late(route).then(() => route.continue()));
    }
    await context.route(/\/download\.js(?:\?|$)/, (route) => late(route).then(() => route.continue()));
    // Safari and Firefox have no userAgentData; an iPad and a phone have
    // touch points. And the main button (words, address, box) at every frame
    // from the first, read before any script of the page runs: its box from
    // <main>'s top, so the beta's strip over the header, whose room a first
    // visit holds until the beta is heard to be off (web/theme.js; off here),
    // is not the page's move.
    await context.addInitScript(({ hints, touch }) => {
      if (!hints) Object.defineProperty(Navigator.prototype, "userAgentData", { get: () => undefined, configurable: true });
      Object.defineProperty(Navigator.prototype, "maxTouchPoints", { get: () => touch, configurable: true });
      window.__mainButton = [];
      const frame = () => {
        const button = [...document.querySelectorAll("main .offer .actions .cta.big")].find((e) => e.getClientRects().length);
        const box = button?.getBoundingClientRect();
        const top = document.querySelector("main")?.getBoundingClientRect().y || 0;
        const now = button ? `${button.textContent.replace(/[→\s]+/g, " ").trim()} -> ${button.getAttribute("href")}`
          + ` at ${[box.x, box.y - top, box.width, box.height].map(Math.round).join(",")}` : "";
        if (now && window.__mainButton[window.__mainButton.length - 1] !== now) window.__mainButton.push(now);
        requestAnimationFrame(frame);
      };
      requestAnimationFrame(frame);
    }, { hints: system.hints, touch });
    const page = await context.newPage();
    const cdp = await context.newCDPSession(page);
    await cdp.send("Emulation.setUserAgentOverride", {
      userAgent: system.ua, platform: system.platform,
      ...(system.hints ? { userAgentMetadata: { brands, fullVersion: "130.0.0.0", platformVersion: "", architecture: system.arch || "x86",
        bitness: "64", model: "", ...system.hints } } : {}) });
    const said = [];
    const asked = [];
    page.on("console", (m) => { if (m.type() === "error") said.push(errorSaid(m)); });
    page.on("pageerror", (e) => said.push(String(e)));
    page.on("request", (r) => { if (/github\.com|githubusercontent/.test(r.url())) asked.push(r.url()); });
    const fail = (text) => problems.push(`${system.label}, ${scenario}: ${text}`);
    const response = await page.goto(target, { waitUntil: "load", timeout: 45000 });
    if (response && !response.ok()) {
      fail(`the page answered ${response.status()}`);
      await context.close();
      continue;
    }
    await page.waitForLoadState("networkidle", { timeout: 5000 }).catch(() => {});
    // Drawn once the list has been read: the eyebrow says more than Free.
    await page.waitForFunction(() => /·/.test(document.getElementById("state")?.textContent || ""), null, { timeout: 10000 })
      .catch(() => fail("the page never read /releases.json"));
    const seen = await look(page);
    if (seen.heading !== "Brickworks for the desktop") fail(`the heading says "${seen.heading}"`);
    // The main button from the first frame is the one it ends with, where it
    // ended (a release published since the build may change it, once).
    const frames = await page.evaluate(() => window.__mainButton || []);
    if (frames.length > (built === given ? 1 : 2)) fail(`the main button changed after the first frame: ${frames.join(" | ")}`);
    // Free, then which systems are out and which soon. (innerText: as drawn,
    // in the eyebrow's capitals.)
    const eyebrow = !out.length ? /^Free · Coming soon$/i : out.length === 3 ? /^Free · Windows, macOS and Linux$/i
      : new RegExp(`^Free · ${out.map((os) => NAMES[os]).join(" and ")} now · .* soon$`, "i");
    if (!eyebrow.test(seen.eyebrow)) fail(`the eyebrow says "${seen.eyebrow}" while ${out.join(", ") || "none"} is offered`);
    const own = out.includes(system.system) ? system.system : "";
    if (own) {
      // Its first file, its version, kind and size, and the Mac's chip.
      const first = filesOf(own).find((f) => f.kind === FIRST[own]);
      const want = `Download for ${NAMES[own]}`;
      if (seen.primary.length !== 1 || seen.primary[0].text !== want || !first || seen.primary[0].href !== first.url) {
        fail(`the primary buttons are ${JSON.stringify(seen.primary)}, not one ${want} to its ${FIRST[own]}`);
      }
      if (!seen.meta.includes(`Version ${latest.version}`) || !/\d MB|\d GB/.test(seen.meta)) fail(`its line says "${seen.meta}"`);
      if (system.chip !== undefined && (system.chip ? !seen.meta.includes(system.chip) : /Apple silicon|Intel/.test(seen.meta))) {
        fail(`its line says "${seen.meta}", ${system.chip ? `not "${system.chip}"` : "naming a chip the browser never told"}`);
      }
      if (seen.why) fail(`says why it offers the studio, "${seen.why}", while it offers ${NAMES[own]}'s file`);
      if (!seen.others.includes("#systems")) fail("the other files and systems are not one press away");
      for (const part of ["First launch", "All files and checksums"]) {
        if (!seen.text.includes(part)) fail(`no "${part}" to open`);
      }
      // An installed copy keeps itself up to date (src/net/updater.gd, Automatic
      // by default). A release for some systems alone ("in_feed": false) is
      // told only to copies of 0.20.0 and later, which read their own system's
      // entry in the feed (Updates.for_system); one from before reads the
      // feed's top, still 0.19.0, so the page says both, folded, and that one
      // is downloaded over (the fold said every earlier copy missed it, reds18).
      const fed = latest.in_feed !== false;
      const overIt = seen.had.shown && seen.had.line === "Have the desktop app already?"
        && /0\.20\.0 and later keep themselves up to date/.test(seen.had.words)
        && /from before 0\.20\.0 is not told of this one: download this one over it/.test(seen.had.words);
      if (fed !== /keeps itself up to date/.test(seen.text) || fed === overIt) {
        fail(`says ${fed ? "nothing of" : "no"} ${fed ? "updating itself" : "updating from 0.20.0 on, and downloading over an earlier copy"} `
          + `for a release ${fed ? "in" : "out of"} the update feed`);
      }
    } else {
      if (seen.primary.length !== 1 || seen.primary[0].text !== "Open the studio" || seen.primary[0].href !== "/app") {
        fail(`the primary buttons are ${JSON.stringify(seen.primary)}, not one Open the studio to /app`);
      }
      // Why, in a line: coming soon, signed, for this system; or the desktop
      // app is for other computers.
      const because = system.why || system.soon || (system.system === "linux" ? /For Linux, it is on its way/
        : new RegExp(`For ${NAMES[system.system]}, it is coming soon, signed`));
      if (!because.test(seen.why)) fail(`says "${seen.why}", not ${because}`);
      if (out.length && !out.every((os) => os === system.system || seen.others.includes(`#${os}`))) {
        fail(`${out.join(", ")} not one press away: ${JSON.stringify(seen.others)}`);
      }
      // A Mac or Windows PC may hold a copy from before (0.19.0 and earlier
      // were for every system); a phone or a Chromebook holds none, and is
      // told nothing of one.
      const copy = !!system.system;
      if (out.length && copy !== /keeps itself up to date/.test(seen.text)) {
        fail(copy ? "an installed copy here, offered nothing new, is not told it keeps itself up to date"
          : "a device no build runs on is told of an installed copy");
      }
    }
    // ...but only to those who have a copy, folded under "Have the desktop app already?": a newcomer read "It is
    // not told of this one" as updates that miss releases (uxaudit14 #8).
    if (/download this one over it|not told of/.test(seen.text)) fail("tells a first visit of earlier copies, unfolded");
    // Why it is large, beside the studio's few MB.
    if (!/every part is in it, so it builds offline/i.test(seen.text)) fail("does not say why it is large");
    // Every system a card: this computer's marked, an offered one's files
    // each a link, any other Coming soon.
    for (const os of ["windows", "macos", "linux"]) {
      const card = seen.cards[os];
      if (!card) { fail(`no card for ${NAMES[os]}`); continue; }
      const here = (system.card ?? system.system) === os;
      if (card.here !== here) fail(`${NAMES[os]}'s card ${card.here ? "says" : "does not say"} This computer`);
      const files = filesOf(os).map((f) => f.url).sort();
      if (JSON.stringify([...card.files].sort()) !== JSON.stringify(files)) {
        fail(`${NAMES[os]}'s card links ${card.files.length} files, not its ${files.length}`);
      }
      if (card.soon !== !files.length) fail(`${NAMES[os]}'s card ${card.soon ? "says" : "does not say"} Coming soon`);
      if (!card.needs) fail(`${NAMES[os]}'s card says nothing of what it needs`);
    }
    for (const os of ["windows", "macos", "linux"].filter((s) => !out.includes(s))) {
      for (const one of seen.every) if (FILE_OF[os].test(one.href)) fail(`"${one.text}" links ${one.href}, ${NAMES[os]} not offered`);
      const file = NAMED[os].exec(seen.text);
      if (file) fail(`names a file, ${file[0]}, ${NAMES[os]} not offered`);
      const button = seen.buttons.find((b) => new RegExp(`\\b${os === "macos" ? "mac(?:os)?" : os}\\b`, "i").test(b));
      if (button) fail(`a button for ${NAMES[os]}, not offered: "${button}"`);
    }
    if (!out.length && seen.every.some((one) => /releases\/(?:tag|download)\//.test(one.href))) fail("links a release, with nothing offered");
    if (asked.length) fail(`asked ${asked.slice(0, 2).join(", ")}`);
    if (seen.words > 150) fail(`${seen.words} words on the page (150 at most)`);
    for (const href of await hrefs(page)) {
      if (args.url || !/github\.com/.test(href)) links.add(href);
    }
    if (said.length) fail(`the console said: ${said.slice(0, 3).join(" | ")}`);
    // At its own width and a phone's, as drawn; and the pictures, light and
    // dark, at a laptop's and a phone's (scrolled into view, never a phone's
    // fullPage, which can draw what a finger never sees: web-flows memory).
    for (const width of [...new Set([system.width, WIDE, 390])]) {
      await page.setViewportSize({ width, height: 900 });
      const fit = await fits(page);
      if (fit.scrollW > fit.width + 1) fail(`scrolls sideways at ${width} px, ${fit.scrollW}px in ${fit.width}px`);
      if (fit.out.length) fail(`${fit.out.join(", ")} past the edge at ${fit.width} px`);
      if (args.shots && scenario !== "none offered" && (width === WIDE || width === 390)) {
        for (const colorScheme of ["light", "dark"]) {
          await page.emulateMedia({ colorScheme });
          const path = join(args.shots, `${tag}-${system.label}-${width}-${colorScheme}.png`);
          await page.screenshot({ path, fullPage: true });
          console.log(`           ${path}`);
        }
        await page.emulateMedia({ colorScheme: null });
      }
    }
    // Opened, as a person opens them: still nothing past the edge.
    if (own) {
      await page.evaluate(() => document.querySelectorAll("#more details").forEach((d) => { d.open = true; }));
      for (const width of [system.width, 390]) {
        await page.setViewportSize({ width, height: 900 });
        const fit = await fits(page);
        if (fit.scrollW > fit.width + 1 || fit.out.length) {
          fail(`opened, ${fit.out.join(", ") || `${fit.scrollW}px`} past the edge at ${width} px`);
        }
        if (args.shots && scenario !== "none offered") {
          const path = join(args.shots, `${tag}-${system.label}-${width}-opened.png`);
          await page.screenshot({ path, fullPage: true });
          console.log(`           ${path}`);
        }
      }
    }
    console.log(`  ${system.label.padEnd(10)} ${scenario}: ${seen.primary.map((p) => `"${p.text}"`).join(", ") || "no primary button"}`
      + `${seen.meta ? ` (${seen.meta})` : ""}${seen.why ? ` · "${seen.why.slice(0, 60)}…"` : ""} · ${seen.words} words`);
    await context.close();
  }
}

// -- the page's links ------------------------------------------------------------
// Every address the page links to answers: the site's own pages here (the app
// is the host's, so only on a deployment).
for (const href of [...links].sort()) {
  const url = new URL(href);
  const local = !args.url && url.origin === new URL(target).origin;
  if (local && url.pathname === "/app") continue;
  let status = 0;
  for (let attempt = 0; attempt < 2 && !(status >= 200 && status < 400); attempt++) {
    try {
      const answer = await fetch(url, { redirect: "follow", headers: url.origin === new URL(target).origin ? bypass : {} });
      status = answer.status;
    } catch (trouble) {
      status = String(trouble.cause?.code || trouble.message);
    }
  }
  if (!(status >= 200 && status < 400)) problems.push(`links: ${href} answered ${status}`);
}
console.log(`  links    ${links.size} addresses on the page${args.url ? "" : " (/app is the host's: checked only on a deployment)"}`);

// -- the gallery -------------------------------------------------------------
if (!galleryTarget) galleryTarget = new URL("/gallery", target).href;
for (const [label, width] of [["phone", 390], ["laptop", 1280]]) {
  const context = await browser.newContext({ viewport: { width, height: 900 },
    extraHTTPHeaders: args.url ? bypass : {} });
  const page = await context.newPage();
  const said = [];
  page.on("console", (m) => { if (m.type() === "error") said.push(errorSaid(m)); });
  page.on("pageerror", (e) => said.push(String(e)));
  const fail = (text) => problems.push(`gallery at ${label} width: ${text}`);
  // The list as first drawn, read as data-pages is first said.
  await page.addInitScript(() => {
    new MutationObserver((changes, watch) => {
      if (document.documentElement.dataset.pages !== "1") return;
      watch.disconnect();
      const more = document.querySelector(".pager-more");
      window.firstDrawn = { cards: document.querySelectorAll("#models .model").length, more: !more.hidden,
        top: Math.round(more.getBoundingClientRect().top), within: innerHeight * 2,
        where: location.pathname + location.search, state: document.documentElement.dataset.gallery };
    }).observe(document, { attributes: true, subtree: true, attributeFilter: ["data-pages"] });
  });
  laterAsked = 0;
  const response = await page.goto(galleryTarget, { waitUntil: "load", timeout: 45000 });
  if (!response || !response.ok()) {
    fail(`the page answered ${response && response.status()}`);
    await context.close();
    continue;
  }
  // Drawn once it says ready (or broken), not while it says asking.
  await page.waitForFunction(() => ["ready", "broken"].includes(document.documentElement.dataset.gallery), null, { timeout: 20000 })
    .catch(() => {});
  const look = () => page.evaluate(() => ({
    state: document.documentElement.dataset.gallery || "",
    // A card's size and its designer, said as one line ("86 parts, by Builder 2").
    cards: [...document.querySelectorAll("#models .model")].map((a) => ({
      href: a.querySelector("a.open").getAttribute("href"), name: a.querySelector("b").textContent,
      about: [a.querySelector(".parts")?.textContent, a.querySelector(".who")?.textContent].filter(Boolean).join(", by "),
      img: (a.querySelector("img") || {}).src || "" })),
    more: Boolean(document.querySelector(".pager-more")) && !document.querySelector(".pager-more").closest("[hidden]"),
    empty: !document.getElementById("empty").hidden,
    stray: document.querySelectorAll('#models img[src="x"], #models img:not([src*="/m/"])').length,
    title: document.title,
    scrollW: document.documentElement.scrollWidth, clientW: document.documentElement.clientWidth,
    broken: [...document.images].filter((i) => i.complete && !i.naturalWidth).map((i) => i.src),
  }));
  await allPictures(page);
  let seen = await look();
  let paged = "";
  if (seen.state !== "ready") fail(`the list did not load (${seen.state || "nothing said"})`);
  const drawn = await page.evaluate(() => window.firstDrawn || null);
  if (!args.url) {
    if (!drawn || drawn.cards !== 24 || !drawn.more) {
      fail(`the first page is ${drawn ? drawn.cards : "never drawn,"} cards, Show more ${drawn && drawn.more ? "shown" : "hidden"}`);
    }
    const first = seen.cards[0] || {};
    if (first.name !== HOSTILE || seen.stray || seen.title === "owned") fail("a name that is markup was not shown as text");
    if (first.href !== "/m/Gal0000000" || first.about !== "12 parts") fail(`the first card is ${JSON.stringify(first)}`);
    if ((seen.cards[1] || {}).img) fail("a model with no picture was given one");
    if ((seen.cards[2] || {}).about !== "86 parts, by Builder 2") fail(`a credit reads "${(seen.cards[2] || {}).about}"`);
  }
  // The next page: only when Show more is pressed. Brought into view, it
  // is asked for ahead and not drawn; pressed while it is on its way, as a
  // person does, at the place on the screen, the press is kept and the
  // page drawn when it comes, never lost. A deployment's own list too,
  // when it lists more than a page: releases check only that, and this
  // half went stale for three days unseen (2026-10-29).
  if (drawn && drawn.more) {
    await page.evaluate(() => document.querySelector(".pager-more").scrollIntoView({ block: "center", behavior: "instant" }));
    if (!args.url) {
      const until = Date.now() + 5000;
      while (!laterOut && Date.now() < until) await page.waitForTimeout(20);
    }
    const out = laterOut;
    const before = await page.evaluate(() => document.querySelectorAll("#models .model").length);
    if (before !== drawn.cards) fail(`brought into view, the list is ${before} cards before Show more is pressed, not ${drawn.cards}`);
    const box = await page.locator(".pager-more").boundingBox();
    if (box) await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
    if (!args.url && out !== 1) fail(`Show more was pressed with ${out} later pages on their way, not while the one asked ahead was`);
    const came = await page.waitForFunction((had) => document.querySelectorAll("#models .model").length > had, drawn.cards, { timeout: 10000 }).catch(() => null);
    await page.waitForTimeout(300);
    seen = await look();
    if (!came || (!args.url && (seen.cards.length !== 26 || seen.more))) {
      fail(`after Show more, ${seen.cards.length} cards, Show more ${seen.more ? "still shown" : "gone"}`);
    }
    // One page asked for: ahead, and the press served by it.
    if (!args.url && laterAsked !== 1) fail(`the second page was asked for ${laterAsked} times`);
    paged = ` (${drawn.cards}, then ${seen.cards.length - drawn.cards} by Show more, pressed while it was on its way)`;
  }
  if (!args.url) {
    // The question: typed, picked, found nothing, cleared; each in the address.
    // Answered once the address says the question and the list is drawn.
    const answered = async (where) => {
      await page.waitForFunction((want) => location.pathname + location.search === want
        && (document.documentElement.dataset.gallery === "ready"
          || document.documentElement.dataset.gallery === "broken"), where, { timeout: 10000 }).catch(() => {});
      await page.waitForTimeout(200);
      return { ...(await look()), where: await page.evaluate(() => location.pathname + location.search),
        nothing: await page.evaluate(() => !document.getElementById("nothing").hidden) };
    };
    if (label === "phone") await page.click("#filters summary");
    await page.fill("#q", "model 2");
    let asked = await answered("/gallery?q=model+2");
    if (asked.where !== "/gallery?q=model+2" || asked.cards.length !== 8
        || !asked.cards.every((c) => c.name.includes("model 2"))) {
      fail(`typing "model 2": ${asked.where}, ${asked.cards.length} cards`);
    }
    await page.click('#kinds [data-kind="space"]');
    asked = await answered("/gallery?q=model+2&kind=space");
    if (asked.where !== "/gallery?q=model+2&kind=space" || asked.cards.length !== 5) {
      fail(`then Space: ${asked.where}, ${asked.cards.length} cards`);
    }
    await page.fill("#q", "no such model");
    asked = await answered("/gallery?q=no+such+model&kind=space");
    if (asked.cards.length !== 0 || !asked.nothing || asked.empty) fail("a search that finds nothing does not say so");
    await page.click("#clear");
    asked = await answered("/gallery");
    if (asked.where !== "/gallery" || asked.cards.length !== 24) fail(`cleared: ${asked.where}, ${asked.cards.length} cards`);
    if (args.shots) await page.screenshot({ path: join(args.shots, `gallery-${label}-cleared.png`) });
    // The one answer here that is meant to be refused, which the browser
    // logs as a failed load; anything else said meanwhile still counts.
    const before = said.length;
    // Its first page as drawn.
    await page.goto(`${galleryTarget}?kind=nope&q=x`, { waitUntil: "load" });
    await page.waitForFunction(() => window.firstDrawn, null, { timeout: 10000 }).catch(() => {});
    await page.waitForTimeout(500);
    const put = await page.evaluate(() => window.firstDrawn || {});
    const meanwhile = said.splice(before).filter((line) => !/status of 400/.test(line));
    said.push(...meanwhile);
    if (put.where !== "/gallery" || put.cards !== 24 || put.state !== "ready") {
      fail(`an address asking for a kind there is not: ${put.where}, ${put.cards} cards, ${put.state}`);
    }
    await page.goto(`${galleryTarget}?kind=castle`, { waitUntil: "load" });
    asked = await answered("/gallery?kind=castle");
    const picked = await page.evaluate(() => document.querySelector('#kinds [aria-pressed="true"]')?.dataset.kind);
    if (picked !== "castle" || asked.cards.length !== 13) fail(`?kind=castle: ${picked}, ${asked.cards.length} cards`);
  } else if (!seen.cards.length && !seen.empty) {
    fail("neither cards nor the empty gallery's words");
  }
  if (said.length) fail(`the console said: ${said.slice(0, 3).join(" | ")}`);
  if (seen.scrollW > seen.clientW + 1) fail(`scrolls sideways, ${seen.scrollW}px in ${seen.clientW}px`);
  if (seen.broken.length) fail(`broken pictures: ${seen.broken.slice(0, 3).join(", ")}`);
  console.log(`  gallery  ${label}: ${seen.cards.length} cards${paged}${seen.empty ? " (nothing listed)" : ""}`
    + (seen.cards[0] ? `, first "${seen.cards[0].name.slice(0, 40)}"` : ""));
  if (args.shots) {
    const path = join(args.shots, `gallery-${label}.png`);
    await page.screenshot({ path, fullPage: true });
    console.log(`           ${path}`);
  }
  await context.close();
}

await browser.close();
if (server) server.close();
if (problems.length) {
  for (const p of problems) console.log(`  FAIL  ${p}`);
  process.exit(1);
}
console.log("  the download page offers Linux its build where a release offers it, and macOS and Windows none");
