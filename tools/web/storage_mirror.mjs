// The parts bucket as our own browsers read it: from a copy on this machine,
// each object fetched from Supabase at most once.
//
// The bucket (PARTS_URL: part geometry, exact shapes, the model library, set
// pictures, LDraw files) is Supabase's cached egress, which is billed. Every
// check starts a browser with a fresh profile, so each one downloaded every
// part, cover and model it showed again, in every train, every unit preview
// and every bench session's browser. On 2026-11-12 the owner's organisation
// went over its cached egress quota and every Supabase API answered 402.
// Real visitors are untouched: only the browsers our scripts start are
// routed, and every script here that starts Chromium imports browser.mjs,
// which imports this.
//
// An object kept here is served from here. One not kept yet is fetched from
// the bucket once and kept. One past its max-age (library/index.json, five
// minutes) is asked again with its ETag, and a 304 costs no body. The
// bucket's "no such object" (400 or 404) passes through as it came. When the
// bucket cannot answer (402, 403, 429, 5xx, offline), it is read from the
// folders the uploaders send from (tools/storage_parts.py, storage_ldraw.py,
// storage_library.py, set_pictures.py) and not kept, and asked of the bucket
// again a minute later. Each answer says where it came from in
// x-brickworks-mirror (cache, bucket, local), and a run says how many of
// each when it ends.
//
// And the site's own immutable files, the same way (sitemirror, 2026-12-21:
// below, "The site's own files"): the studio's engine and build and the
// hashed stylesheets, which every check's fresh profile downloaded from
// Vercel again, 8.5 MB a studio.
//
//   BW_STORAGE_MIRROR=DIR   where the copy is ($XDG_CACHE_HOME/brickworks-storage)
//   BW_STORAGE_MIRROR=off   no mirror: the bucket and the site themselves
//   { realStore: true }     in chromium.launch or launchPersistentContext's
//                           options: that browser reads the bucket and the
//                           site itself (load_check times a real first
//                           visit). WebKit's launch is mirrored too; its
//                           persistent contexts never are (phonetruth times
//                           first visits there)
//   { keepCache: true }     in launchPersistentContext's: its pages keep their
//                           HTTP cache (page_routes.mjs), so a return reads
//                           what the first visit kept (start_phases); the
//                           site's files are its own there
//
//   node tools/web/storage_mirror.mjs serve [PORT]
//     the same copy over HTTP for a headless probe: prints its URL, which
//     stands for PARTS_URL (tools/check.sh --network)
//   serve()                 the same from inside a process: the URL, which
//                           relay_server.mjs gives its functions as PARTS_URL
//                           (set and minifigure pictures read once, not once
//                           a request), or "" with no copy or no bucket
import { chromium, webkit } from "playwright";
import { pageRoute } from "./page_routes.mjs";
import { execFileSync } from "node:child_process";
import { mkdirSync, readdirSync, readFileSync, renameSync, rmSync, statSync, utimesSync, writeFileSync } from "node:fs";
import http from "node:http";
import https from "node:https";
import { homedir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";
import { brotliDecompress, gunzip } from "node:zlib";

const PUBLIC = "/storage/v1/object/public/parts/";
const HERE = fileURLToPath(new URL("../../", import.meta.url));
const setting = process.env.BW_STORAGE_MIRROR || "";
export const MIRROR = setting === "off" ? ""
  : setting || join(process.env.XDG_CACHE_HOME || join(homedir(), ".cache"), "brickworks-storage");

// Where each uploader sends from, by the object's name.
const SOURCES = [
  [/^[0-9a-f]+\.lbm$/, (name) => `assets/generated/parts/${name}`],
  [/^[0-9a-f]+\.bwx$/, (name) => `assets/generated/exact/${name}`],
  [/^ldraw\/parts\//, (name) => `vendor/${name}`],
  [/^sets\/(card|page)\//, (name) => `vendor/rebrickable/set_pictures/webp/${name.slice(5)}`],
  [/^figs-cut2\/(card|page)\//, (name) => `vendor/rebrickable/fig_pictures/cut2/${name.slice(10)}`],
  [/^library\//, (name) => `bench/results/library-2026-10-26/${name}`],
];
// Kept from the bucket's answer and given again with the object.
const KEPT = ["content-type", "cache-control", "etag", "last-modified", "cross-origin-resource-policy"];
const MINUTE = 60 * 1000;

const tally = { cache: [0, 0], bucket: [0, 0], local: [0, 0], passed: [0, 0] };
let asks = 0;
const asking = new Map();
// The bucket's last refusal (402, 5xx, offline), and until when it is not asked.
let bucketDown = { until: 0, why: "", answer: null };
let roots = null;
let complained = false;

// This checkout, then the main one, which a unit's worktree has no
// assets/generated or bench/results of its own without.
function rootsOf() {
  if (roots) return roots;
  roots = [HERE];
  try {
    const common = execFileSync("git", ["-C", HERE, "rev-parse", "--path-format=absolute", "--git-common-dir"],
      { encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] }).trim();
    if (`${dirname(common)}/` !== HERE) roots.push(`${dirname(common)}/`);
  } catch { /* not a checkout */ }
  return roots;
}

/// The object's name in the bucket, or null for one that could leave the copy.
function nameOf(path) {
  let name;
  try {
    name = decodeURIComponent(path);
  } catch {
    return null;
  }
  const parts = name.split("/");
  return parts.every((part) => part && part !== "." && part !== ".." && !/[\\\0]/.test(part)) ? name : null;
}

function kept(name) {
  const file = join(MIRROR, name);
  try {
    const whole = readFileSync(file);
    const cut = whole.indexOf(10);
    const head = JSON.parse(whole.subarray(0, cut).toString());
    const age = /max-age=(\d+)/.exec(head["cache-control"] || "");
    // Fresh while its lifetime is more than its age, and an age is never
    // below 0 (RFC 9111 4.2): a copy read in the millisecond it was written
    // has an mtime past Date.now()'s whole milliseconds (64% of such reads
    // here), which made a max-age=0 copy fresh and skipped its revalidation.
    const fresh = Math.max(0, Date.now() - statSync(file).mtimeMs) < (age ? Number(age[1]) : 86400) * 1000;
    return { head, body: whole.subarray(cut + 1), fresh, file };
  } catch {
    return null;
  }
}

// The head on its first line, the bytes after: one file, written whole and
// then renamed into place, so a run beside this one never reads half.
function keep(name, head, body) {
  const file = join(MIRROR, name);
  mkdirSync(dirname(file), { recursive: true });
  const part = `${file}.${process.pid}.${Math.random().toString(36).slice(2)}.part`;
  writeFileSync(part, Buffer.concat([Buffer.from(`${JSON.stringify(head)}\n`), body]));
  renameSync(part, file);
}

function local(name) {
  const source = SOURCES.find(([pattern]) => pattern.test(name));
  if (!source) return null;
  for (const root of rootsOf()) {
    try {
      return readFileSync(join(root, source[1](name)));
    } catch { /* not in this checkout */ }
  }
  return null;
}

function answer(from, status, head, body) {
  tally[from][0] += 1;
  tally[from][1] += body.length;
  return { status, body, headers: { ...head, "access-control-allow-origin": "*", "x-brickworks-mirror": from } };
}

// Until the bucket has answered this run, and again after it refuses, one
// ask at a time: a page asking for a hundred parts at once while it answers
// 402 asks it once, not a hundred times.
let trusted = false;
let probe = null;

/// The bucket's answer for [url] ({ status, head, body }), or null while it
/// refuses (402, 403, 429, 5xx, offline: bucketDown).
async function bucket(url, headers) {
  while (!trusted && probe) await probe;
  if (Date.now() < bucketDown.until) return null;
  if (trusted) return ask(url, headers);
  probe = ask(url, headers).finally(() => { probe = null; });
  return probe;
}

async function ask(url, headers) {
  asks += 1;
  try {
    const asked = await fetch(url, { headers, signal: AbortSignal.timeout(5 * MINUTE) });
    const body = Buffer.from(await asked.arrayBuffer());
    const head = Object.fromEntries(KEPT.filter((h) => asked.headers.has(h)).map((h) => [h, asked.headers.get(h)]));
    if (![402, 403, 429].includes(asked.status) && asked.status < 500) {
      trusted = true;
      return { status: asked.status, head, body };
    }
    bucketDown = { until: Date.now() + MINUTE, why: `HTTP ${asked.status}`, answer: [asked.status, head, body] };
  } catch (trouble) {
    const why = String(trouble.message || trouble);
    bucketDown = { until: Date.now() + MINUTE, why, answer: [502, { "content-type": "text/plain" }, Buffer.from(why)] };
  }
  trusted = false;
  return null;
}

async function fetched(name, url) {
  const have = kept(name);
  if (have?.fresh) return answer("cache", 200, have.head, have.body);
  const got = await bucket(url, have?.head.etag ? { "if-none-match": have.head.etag } : {});
  if (got?.status === 304 && have) {
    utimesSync(have.file, new Date(), new Date());
    return answer("cache", 200, have.head, have.body);
  }
  if (got?.status === 200) {
    try {
      keep(name, got.head, got.body);
    } catch (trouble) {
      if (!complained) console.log(`  (storage mirror: could not keep ${name}: ${trouble.message})`);
      complained = true;
    }
    return answer("bucket", 200, got.head, got.body);
  }
  // The bucket's own "no such object" (400, 404), as it came.
  if (got) return answer("passed", got.status, got.head, got.body);
  if (have) return answer("cache", 200, have.head, have.body);
  const body = local(name);
  if (body) return answer("local", 200, { "content-type": "application/octet-stream", "cache-control": "no-cache" }, body);
  return answer("passed", ...bucketDown.answer);
}

/// The object at [path] under the bucket (as a URL has it), from [url] when
/// it has to be fetched: { status, headers, body }.
export function object(path, url) {
  const name = nameOf(path);
  if (!name) return Promise.resolve(answer("passed", 400, { "content-type": "text/plain" }, Buffer.from("no such name")));
  if (!asking.has(name)) asking.set(name, fetched(name, url).finally(() => asking.delete(name)));
  return asking.get(name);
}

const PREFLIGHT = { "access-control-allow-origin": "*", "access-control-allow-methods": "GET, HEAD, OPTIONS",
  "access-control-allow-headers": "*", "access-control-max-age": "3600" };

async function routed({ url: asked, method }) {
  const url = new URL(asked);
  try {
    if (method === "OPTIONS") return { status: 204, headers: PREFLIGHT, body: "" };
    if (!["GET", "HEAD"].includes(method)) return null;
    return await object(url.pathname.slice(PUBLIC.length), `${url.origin}${url.pathname}`);
  } catch (trouble) {
    if (!complained) console.log(`  (storage mirror: ${trouble.message}; from the bucket instead)`);
    complained = true;
    return null;
  }
}

// -- The site's own files -------------------------------------------------------
//
// Every deployment of ours serves the studio's engine (/e/<hash of its
// bytes>/), its build (/b/<commit>/), the hashed stylesheets, the words'
// scripts by version and the 3D viewer by version `immutable` (deploy.sh),
// and every check's fresh profile downloaded them again: 8.5 MB (brotli) a
// studio, 7.5 GB from this machine in the 12 hours rel-m513's checks ran
// (2026-12-20), which Vercel bills as a visitor's. So they are read through
// a copy here too, keyed by path (and the words' ?v=), whichever deployment
// (a preview, the live site) served them:
// - kept only from a 200 that says immutable, and whole (its content-length
//   and its brotli read to the end): a 404 says immutable too, and a build
//   not uploaded yet answers one;
// - kept as it was sent (brotli: a build is ~13 MB so, ~80 decoded) and
//   served decoded, with its content-type, cache-control, etag and isolation
//   headers and the decoded length. The browser never decodes a fulfilled
//   answer (2026-12-21: 14 bytes of brotli came to the page as 14 bytes),
//   and the studio's count adds the bytes it reads against the build's own
//   sizes (GODOT_CONFIG.fileSizes, shell.html), so it adds up as before;
// - asked of the deployment once a run with its ETag, which a 304 answers
//   with no body, before it is served: a build's name is its commit, not its
//   bytes, and deploy.sh names every deploy of a tree with changes
//   "<commit>-dirty", so a check of a change is never served an earlier
//   deploy's code;
// - anything else (another answer, a Range, a deployment out of reach) is
//   left to the browser, which asks as it would have.
// Never for a context whose line is held (Network.emulateNetworkConditions,
// setOffline): a fulfilled answer skips Chromium's throttling, and
// phonewarn's first visit on Fast 4G times the engine coming. Never for one
// that keeps its HTTP cache (keepCache). Never the live site unless the run
// says --live (live_guard.mjs, whose LIVE is read here as it is, not
// imported: relay_server imports this, and the guard would wrap its fetch).
// Copies not read for a fortnight are let go when a new one is kept.
const SITE = "_site";
const SITE_HOST = /^(?:(?:www\.)?brickworks\.diy|brickworks-[a-z0-9-]+\.vercel\.app)$/;
const PREVIEW_HOST = /^brickworks-[a-z0-9-]+\.vercel\.app$/;
const LIVE_HOST = /^(?:[^.]+\.)*brickworks\.diy$/;
const LIVE_RUN = process.argv.includes("--live");
// deploy.sh's immutable routes: the engine and the build, the stylesheets by
// hash, the words by version (?v=, below) and the 3D viewer by version.
const IMMUTABLE = /^\/(?:[be]\/[^/]+\/.+|(?:site|directory)\.[0-9a-f]{10}\.css|[a-z]{2}\/words\.js|model-viewer-[0-9.]+\/.+)$/;
// BW_MIRROR_STAND_IN=ORIGIN takes ORIGIN for one more deployment of ours: a
// stand-in on this machine that the mirror is measured against (owncut's
// counts, below).
const STAND_IN = (process.env.BW_MIRROR_STAND_IN || "").replace(/\/+$/, "");
const SITE_ORIGINS = ["https://brickworks.diy", "https://www.brickworks.diy", "https://brickworks-*.vercel.app",
  ...(STAND_IN ? [STAND_IN] : [])];
const SITE_PATTERNS = SITE_ORIGINS
  .flatMap((origin) => ["/b/*", "/e/*", "/*.css", "/*/words.js?v=*", "/model-viewer-*"].map((path) => origin + path));
// Of the deployment's answer, what is said again with the copy: not its
// length or encoding (served decoded), nor what is the answer's own.
const SITE_DROPPED = new Set(["age", "date", "server", "connection", "keep-alive", "transfer-encoding", "content-length",
  "content-encoding", "content-disposition", "accept-ranges", "vary", "set-cookie", "strict-transport-security"]);
const FORTNIGHT = 14 * 24 * 60 * MINUTE;
// Set on a context once its line is held: its pages read the site themselves.
const OWN_LINE = Symbol.for("brickworks.siteMirror.ownLine");

const siteTally = { cache: [0, 0], site: [0, 0], passed: [0, 0] };
let siteAsks = 0;
let siteUnchanged = 0;
const siteAsking = new Map();
// Each copy a deployment has said is its own this run, by its origin and
// name: two deployments' "<sha>-dirty" builds are one name.
const siteVouched = new Set();
let pruned = false;

/// The copy's name for [address], or null for one not ours to keep.
export function siteKey(address) {
  let url;
  try {
    url = new URL(address);
  } catch {
    return null;
  }
  const standIn = Boolean(STAND_IN) && url.origin === STAND_IN;
  if (!standIn && (url.protocol !== "https:" || !SITE_HOST.test(url.hostname)
    || (LIVE_HOST.test(url.hostname) && !LIVE_RUN))) return null;
  if (!IMMUTABLE.test(url.pathname)) return null;
  const words = url.pathname.endsWith("/words.js");
  if (words ? !/^\?v=[0-9a-f]{10}$/.test(url.search) : url.search) return null;
  return nameOf(`${SITE}${url.pathname}${url.search}`);
}

function keptSite(name) {
  const file = join(MIRROR, name);
  try {
    const whole = readFileSync(file);
    const cut = whole.indexOf(10);
    return { head: JSON.parse(whole.subarray(0, cut).toString()), body: whole.subarray(cut + 1), file };
  } catch {
    return null;
  }
}

// Off this thread (a wasm is 26 MB decoded): under Playwright's routes every
// request of the page waits on it to be let go.
const unbrotli = promisify(brotliDecompress);
const ungzip = promisify(gunzip);
async function decoded(encoding, body) {
  if (encoding === "br") return unbrotli(body);
  if (encoding === "gzip") return ungzip(body);
  if (!encoding || encoding === "identity") return body;
  throw new Error(`no decoder for ${encoding}`);
}

function siteAnswer(from, head, sent, body) {
  siteTally[from][0] += 1;
  siteTally[from][1] += sent.length;
  return { status: 200, body,
    headers: { ...head.headers, "content-length": String(body.length), "x-brickworks-mirror": from } };
}

// The deployment's answer to [url] ({ status, headers, body } as sent), or
// null when it could not be had whole.
function askSite(url, given, etag) {
  const headers = { "accept-encoding": "br, gzip", "user-agent": "brickworks-check-mirror" };
  const key = Object.entries(given || {}).find(([name]) => name.toLowerCase() === "x-vercel-protection-bypass")?.[1]
    || (PREVIEW_HOST.test(url.hostname) ? process.env.BW_BYPASS : "");
  if (key) headers["x-vercel-protection-bypass"] = key;
  if (etag) headers["if-none-match"] = etag;
  return new Promise((resolve) => {
    const asked = (url.protocol === "https:" ? https : http).get(url, { headers, timeout: 5 * MINUTE }, (answer) => {
      const chunks = [];
      answer.on("data", (chunk) => chunks.push(chunk));
      answer.on("end", () => {
        const body = Buffer.concat(chunks);
        const length = answer.headers["content-length"];
        resolve(answer.complete && (length === undefined || Number(length) === body.length)
          ? { status: answer.statusCode, headers: answer.headers, body } : null);
      });
      // Cut off: no end, or an error first. After an end, nothing.
      answer.on("error", () => resolve(null));
      answer.on("close", () => resolve(null));
    });
    asked.on("timeout", () => asked.destroy(new Error("timed out")));
    asked.on("error", () => resolve(null));
  });
}

// Copies not read for a fortnight (a read touches its file), once a run.
function letGo(dir, before) {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) {
      letGo(path, before);
      if (!readdirSync(path).length) rmSync(path, { recursive: true, force: true });
    } else if (statSync(path).mtimeMs < before) {
      rmSync(path, { force: true });
    }
  }
}

async function siteFetched(name, whose, url, given) {
  const have = keptSite(name);
  if (have && siteVouched.has(whose)) {
    utimesSync(have.file, new Date(), new Date());
    return siteAnswer("cache", have.head, have.body, await decoded(have.head.encoding, have.body));
  }
  siteAsks += 1;
  const got = await askSite(url, given, have?.head.headers.etag);
  if (got?.status === 304 && have) {
    siteUnchanged += 1;
    siteVouched.add(whose);
    utimesSync(have.file, new Date(), new Date());
    return siteAnswer("cache", have.head, have.body, await decoded(have.head.encoding, have.body));
  }
  if (got?.status !== 200 || !/\bimmutable\b/.test(got.headers["cache-control"] || "")) {
    if (got) siteTally.passed[0] += 1;
    return null;
  }
  const encoding = got.headers["content-encoding"] || "";
  // Read through to its end before it is kept: a cut-off brotli is refused.
  const body = await decoded(encoding, got.body);
  const head = { encoding, headers: Object.fromEntries(Object.entries(got.headers)
    .filter(([header]) => !SITE_DROPPED.has(header) && !header.startsWith("x-vercel-"))) };
  try {
    if (!pruned) {
      pruned = true;
      letGo(join(MIRROR, SITE), Date.now() - FORTNIGHT);
    }
  } catch { /* nothing kept yet */ }
  try {
    keep(name, head, got.body);
  } catch (trouble) {
    if (!complained) console.log(`  (storage mirror: could not keep ${name}: ${trouble.message})`);
    complained = true;
  }
  siteVouched.add(whose);
  return siteAnswer("site", head, got.body, body);
}

/// The site's file at [address] as the copy serves it ({ status, headers,
/// body }, decoded), or null for the browser to ask itself. [from]: where to
/// fetch it, when not from [address] itself (a stand-in deployment).
export function siteObject(address, given = {}, from = address) {
  const name = siteKey(address);
  if (!name || Object.keys(given).some((header) => header.toLowerCase() === "range")) return Promise.resolve(null);
  const whose = `${new URL(address).origin} ${name}`;
  if (!siteAsking.has(whose)) {
    siteAsking.set(whose, siteFetched(name, whose, new URL(from), given).catch(() => null)
      .finally(() => siteAsking.delete(whose)));
  }
  return siteAsking.get(whose);
}

// -- A deployment's own files ----------------------------------------------------
//
// The rest of a deployment's static files, named for what they are and not
// for their bytes: the site's scripts (theme.js, push.js, follow.js, card.js
// and twenty more on every page), its icons, the pictures in its folders, the
// service worker and the offline page it keeps. Every check's fresh context,
// its HTTP cache off (page_routes.mjs), asked each of them again on every page
// it opened, and the service worker each fresh context installs asked six of
// them again. Of the 2.19M requests this machine made of Vercel in the week to
// 2026-12-31 (68% of all brickworks', and since that day's 11:00Z each is
// billed), 1.64M were static files; a train's preview took 69% (rel-m565) to
// 86% (rel-m537) of its requests so (owncut). A preview's own address
// (brickworks-<9>-xaxis-projects.vercel.app) is one deployment, whose files
// never change, so each is asked of it once for every run on this machine,
// whichever check asks first, and kept as it answered, headers and all:
// - only a GET with no query and no Range, of a file of the site's static
//   output (OWN_FILE), never what a function answers (the API, a model's /m/
//   pictures, the library's, the village's, a challenge's): a function answers
//   from the database, which a check changes as it runs;
// - only a whole 200; anything else is left to the browser, which asks as it
//   would have;
// - at an address that names whichever deployment is newest (brickworks.diy
//   with --live, a branch's preview alias), asked once a run with its ETag, as
//   the immutable files are above;
// - never for a context whose line is held or that keeps its HTTP cache, nor
//   in a browser launched { realSite: true } (homescreen_flow, which proves
//   the service worker's own asks) or { realStore: true }, nor with
//   BW_SITE_FILES=off.
// The serving is still the deployment's to prove: site_check fetches every
// file each page names from it, and this copy's first ask of each is real.
// A stand-in (BW_MIRROR_STAND_IN) is taken for a deployment for good.
const OWN = "_own";
const DEPLOYMENT = /^brickworks-(?!git-)[a-z0-9]{9}-xaxis-projects\.vercel\.app$/;
const OWN_ON = process.env.BW_SITE_FILES !== "off";
// deploy.sh's static output: the top-level files tools/site.py puts there and
// web/'s folders, and the offline page in each language (web/sw.js keeps it).
const OWN_FILE = new RegExp("^/(?:(?:img|minifig|docs/img|example|hero|sets)/(?:[A-Za-z0-9_-][A-Za-z0-9_.-]*/)*)?"
  + "[A-Za-z0-9_-][A-Za-z0-9_.-]*[.](?:js|mjs|css|svg|png|webp|jpg|ico|json|txt|webmanifest|bin)$"
  + "|^/(?:(?:de|fr|es)/)?offline$");
// Files at the top that a function draws (deploy.sh's routes).
const FUNCTION_FILE = /^\/(?:village|challenge)[.]png$/;
const OWN_PATTERNS = SITE_ORIGINS
  .flatMap((origin) => [...["js", "mjs", "css", "svg", "png", "webp", "jpg", "ico", "json", "txt", "webmanifest", "bin"]
    .map((type) => `${origin}/*.${type}`), `${origin}/offline`, `${origin}/*/offline`]);
// Days a deployment's copies are kept since last read: a train's checks end
// within one, a nightly's within two.
const OWN_DAYS = 3;

const ownTally = { cache: [0, 0], site: [0, 0], passed: [0, 0] };
let ownAsks = 0;
let ownUnchanged = 0;
const ownAsking = new Map();
const ownVouched = new Set();
let ownPruned = false;

/// Where the copy keeps [address], and whether its deployment is one for good
/// (durable: asked once for every run), or null for a file not ours to keep.
export function ownKey(address) {
  let url;
  try {
    url = new URL(address);
  } catch {
    return null;
  }
  const standIn = Boolean(STAND_IN) && url.origin === STAND_IN;
  if (!standIn && (url.protocol !== "https:" || !SITE_HOST.test(url.hostname)
    || (LIVE_HOST.test(url.hostname) && !LIVE_RUN))) return null;
  if (url.search || !OWN_FILE.test(url.pathname) || FUNCTION_FILE.test(url.pathname)) return null;
  const name = nameOf(`${OWN}/${url.host.replace(/[^a-z0-9.-]/g, "_")}${url.pathname}`);
  return name && { name, durable: standIn || DEPLOYMENT.test(url.hostname) };
}

function ownAnswer(from, head, sent, body) {
  ownTally[from][0] += 1;
  ownTally[from][1] += sent.length;
  return { status: 200, body,
    headers: { ...head.headers, "content-length": String(body.length), "x-brickworks-mirror": from } };
}

async function ownFetched({ name, durable }, url, given) {
  const have = keptSite(name);
  if (have && (durable || ownVouched.has(name))) {
    utimesSync(have.file, new Date(), new Date());
    return ownAnswer("cache", have.head, have.body, await decoded(have.head.encoding, have.body));
  }
  ownAsks += 1;
  const got = await askSite(url, given, have?.head.headers.etag);
  if (got?.status === 304 && have) {
    ownUnchanged += 1;
    ownVouched.add(name);
    utimesSync(have.file, new Date(), new Date());
    return ownAnswer("cache", have.head, have.body, await decoded(have.head.encoding, have.body));
  }
  if (got?.status !== 200) {
    if (got) ownTally.passed[0] += 1;
    return null;
  }
  const encoding = got.headers["content-encoding"] || "";
  const body = await decoded(encoding, got.body);
  const head = { encoding, headers: Object.fromEntries(Object.entries(got.headers)
    .filter(([header]) => !SITE_DROPPED.has(header) && !header.startsWith("x-vercel-"))) };
  try {
    if (!ownPruned) {
      ownPruned = true;
      letGo(join(MIRROR, OWN), Date.now() - OWN_DAYS * 24 * 60 * MINUTE);
    }
  } catch { /* nothing kept yet */ }
  try {
    keep(name, head, got.body);
  } catch (trouble) {
    if (!complained) console.log(`  (storage mirror: could not keep ${name}: ${trouble.message})`);
    complained = true;
  }
  ownVouched.add(name);
  return ownAnswer("site", head, got.body, body);
}

/// A deployment's own file at [address] as the copy serves it ({ status,
/// headers, body }, decoded), or null for the browser to ask itself. [from]:
/// where to fetch it, when not from [address] itself (a stand-in deployment).
export function ownObject(address, given = {}, from = address) {
  const key = ownKey(address);
  if (!key || Object.keys(given).some((header) => header.toLowerCase() === "range")) return Promise.resolve(null);
  if (!ownAsking.has(key.name)) {
    ownAsking.set(key.name, ownFetched(key, new URL(from), given).catch(() => null)
      .finally(() => ownAsking.delete(key.name)));
  }
  return ownAsking.get(key.name);
}

// A context's line held by its own CDP session or setOffline: from then on
// its pages ask the site themselves.
function minded(context) {
  const session = context.newCDPSession.bind(context);
  context.newCDPSession = async (...how) => {
    const made = await session(...how);
    const send = made.send.bind(made);
    made.send = (method, params = {}) => {
      if (String(method).startsWith("Network.emulateNetworkConditions") && (params.offline || params.latency > 0
        || params.downloadThroughput > 0 || params.uploadThroughput > 0 || params.matchedNetworkConditions)) {
        context[OWN_LINE] = true;
      }
      return send(method, params);
    };
    return made;
  };
  const offline = context.setOffline.bind(context);
  context.setOffline = (yes) => {
    if (yes) context[OWN_LINE] = true;
    return offline(yes);
  };
}

/// [context] reads the parts bucket, and the site's immutable files, from
/// the mirror. Only their requests are stopped (page_routes.mjs): a
/// Playwright route held every request of the page to the end of the task
/// that asked for it.
export async function mirrored(context, { keepCache = false, realSite = false } = {}) {
  await pageRoute(context, [`https://*.supabase.co${PUBLIC}*`], routed, { keepCache });
  if (keepCache) return context;
  minded(context);
  await pageRoute(context, SITE_PATTERNS, ({ method, url, headers }) => (method !== "GET" || context[OWN_LINE] ? null
    : siteObject(url, headers)));
  if (realSite || !OWN_ON) return context;
  // A deployment's own files, after its immutable ones (an unhashed .css is
  // left by those to these).
  return pageRoute(context, OWN_PATTERNS, ({ method, url, headers }) => (method !== "GET" || context[OWN_LINE] ? null
    : ownObject(url, headers)));
}

// Every browser this process starts, whichever script starts it.
const DONE = Symbol.for("brickworks.storageMirror");
if (MIRROR && !chromium[DONE]) {
  chromium[DONE] = true;
  // WebKit's too (phonetruth), through Playwright's routes (page_routes.mjs).
  for (const type of [chromium, webkit]) {
    const launch = type.launch.bind(type);
    type.launch = async ({ realStore = false, realSite = false, ...options } = {}) => {
      const browser = await launch(options);
      if (!realStore) {
        const made = browser.newContext.bind(browser);
        browser.newContext = async (contextOptions) => mirrored(await made(contextOptions), { realSite });
      }
      return browser;
    };
  }
  const persistent = chromium.launchPersistentContext.bind(chromium);
  chromium.launchPersistentContext = async (dir, { realStore = false, realSite = false, keepCache = false, ...options } = {}) => {
    const context = await persistent(dir, options);
    return realStore ? context : mirrored(context, { keepCache, realSite });
  };
  process.on("exit", () => {
    const said = Object.entries(tally).filter(([, [n]]) => n)
      .map(([from, [n, bytes]]) => `${n} ${from} (${(bytes / 1e6).toFixed(1)} MB)`);
    if (said.length) {
      console.log(`  (storage mirror: ${said.join(", ")}; the bucket asked ${asks} time(s)`
        + `${bucketDown.why ? `, last refusing with ${bucketDown.why}` : ""})`);
    }
    // The site's: bytes as sent (brotli), what Vercel would have sent.
    const site = Object.entries(siteTally).filter(([, [n]]) => n)
      .map(([from, [n, bytes]]) => `${n} ${from}${from === "passed" ? "" : ` (${(bytes / 1e6).toFixed(1)} MB)`}`);
    if (site.length) {
      console.log(`  (storage mirror, the site's files: ${site.join(", ")}; the deployment asked ${siteAsks} time(s),`
        + ` ${siteUnchanged} unchanged)`);
    }
    const own = Object.entries(ownTally).filter(([, [n]]) => n)
      .map(([from, [n, bytes]]) => `${n} ${from}${from === "passed" ? "" : ` (${(bytes / 1e6).toFixed(1)} MB)`}`);
    if (own.length) {
      console.log(`  (storage mirror, the deployment's own files: ${own.join(", ")}; the deployment asked ${ownAsks}`
        + ` time(s), ${ownUnchanged} unchanged)`);
    }
  });
}

function partsUrl() {
  if (process.env.PARTS_URL) return process.env.PARTS_URL;
  try {
    const line = readFileSync(join(rootsOf().at(-1), ".env"), "utf8").split("\n").find((l) => l.startsWith("PARTS_URL="));
    return line ? line.slice(10).trim().replace(/^["']|["']$/g, "") : "";
  } catch {
    return "";
  }
}

/// The copy over HTTP on 127.0.0.1:[port] (0: any free one): its URL, which
/// stands for PARTS_URL, or "" with no copy (BW_STORAGE_MIRROR=off) or no
/// bucket named.
export function serve(port = 0) {
  const bucket = partsUrl().replace(/\/?$/, "/");
  if (!MIRROR || !bucket.includes(PUBLIC)) return Promise.resolve("");
  const server = http.createServer(async (request, response) => {
    const path = new URL(request.url, "http://mirror").pathname.slice(1);
    const got = await object(path, bucket + path);
    response.writeHead(got.status, got.headers);
    response.end(request.method === "HEAD" ? undefined : got.body);
  });
  server.unref();
  return new Promise((resolve) => server.listen(port, "127.0.0.1", () => resolve(`http://127.0.0.1:${server.address().port}/`)));
}

if (process.argv[1] === fileURLToPath(import.meta.url) && process.argv[2] === "serve") {
  if (!MIRROR) throw new Error("storage mirror: BW_STORAGE_MIRROR=off, nothing to serve");
  const at = await serve(Number(process.argv[3] || 0));
  if (!at) throw new Error("storage mirror: no PARTS_URL (environment or .env)");
  console.log(at);
  // Held open while it serves: serve() lets a process that only uses it end.
  setInterval(() => {}, 1 << 30);
  for (const signal of ["SIGINT", "SIGTERM"]) process.on(signal, () => process.exit(0));
}
