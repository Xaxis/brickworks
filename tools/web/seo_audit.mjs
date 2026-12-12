// How a search engine reads the whole site: every kind of page's head, its
// structured data, its pictures and links, and how the pages hang together
// (seoaudit, 2026-12-10). tools/web/seo_check.mjs proves profiles and lists
// in depth; this reads every kind of page as a crawler meets it.
//
//   node tools/web/seo_audit.mjs --url=http://127.0.0.1:PORT [--sets=500] [--out=DIR]
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/seo_audit.mjs --url=<a preview>
//
// Never against brickworks.diy: a local relay (relay_server.mjs over
// tools/site.py's site) or a preview of a branch. Reads only, four at a time.
//
// What it reads: every address of /sitemap.xml and the models' language
// sitemaps, --sets sets spread over the sets' sitemaps with each one's
// German, French and Spanish copies, a few LDraw library sets, Talk and a
// thread from it, the minifigures and documentation the site links to, and
// every page within two clicks of the home (for what lies within three).
//
// What it says, each a count with examples (and pages.json in --out):
//   - each page: answers 200, one <title> and description, a canonical to
//     itself, <html lang> its hreflang's, and its structured data valid
//     schema.org (schema_org.mjs) and what Google needs of the rich result
//     its type is (BreadcrumbList, VideoObject, DiscussionForumPosting,
//     ProfilePage, FAQPage, SoftwareApplication, Dataset);
//   - titles and descriptions the same on two pages of one language, and a
//     set's or model's head that does not say what is its own (a set's
//     number, name, year and parts; a model's name and builder);
//   - pictures with no alt, or no width and height;
//   - hreflang: each copy names itself, x-default, and every copy names
//     the same copies back;
//   - the sitemaps: each address answers 200, indexable, its canonical the
//     address; indexable pages the sitemaps leave out;
//   - addresses that are not there answer 404 (never 200 saying so);
//   - how many clicks from the home each set and model page is;
//   - the LEGO® mark in titles and descriptions as docs/TRADEMARKS.md says
//     (tools/trademarks.py), and no word that implies the LEGO Group's
//     endorsement.
// Exits 1 when anything an index needs fails (a page that does not answer,
// a canonical elsewhere, a broken block, a 200 for what is not there, a
// duplicate title, hreflang that does not return).
// Never the live site without --live (live_guard.mjs).
import "./live_guard.mjs";
import { execFileSync } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { conformance, vocabulary } from "./schema_org.mjs";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const BASE = String(args.url || "").replace(/\/+$/, "");
if (!BASE || /brickworks\.diy/.test(BASE)) {
  console.log("seo_audit: --url=<a local relay or a preview>, never brickworks.diy");
  process.exit(2);
}
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const PROD = "https://brickworks.diy";
const SETS = Number(args.sets || 500);
const LANGS = ["de", "fr", "es"];
const bypass = process.env.BW_BYPASS || "";

// ---------------------------------------------------------------------------
// Fetching, four at a time.

const fetched = new Map();
let running = 0;
const waiting = [];
async function slot(work) {
  while (running >= 4) await new Promise((go) => waiting.push(go));
  running += 1;
  try {
    return await work();
  } finally {
    running -= 1;
    waiting.shift()?.();
  }
}
/// An address of this site as a path ("/m/X?y"), whatever host it names.
const pathOf = (address) => {
  const where = new URL(String(address).replace(PROD, BASE), BASE);
  return `${where.pathname}${where.search}`;
};
function get(address) {
  const key = pathOf(address);
  if (!fetched.has(key)) {
    fetched.set(key, slot(async () => {
      for (let attempt = 0; ; attempt++) {
        try {
          const answer = await fetch(`${BASE}${key}`, { redirect: "manual", signal: AbortSignal.timeout(90_000),
            headers: { "user-agent": "Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html) brickworks-seo-audit",
              ...(bypass ? { "x-vercel-protection-bypass": bypass } : {}) } });
          const type = answer.headers.get("content-type") || "";
          const text = /html|xml|text\/plain/.test(type) ? await answer.text() : (await answer.arrayBuffer(), "");
          return { path: key, status: answer.status, type, html: text, location: answer.headers.get("location") || "",
            robotsHeader: answer.headers.get("x-robots-tag") || "" };
        } catch (trouble) {
          if (attempt >= 2) return { path: key, status: 0, type: "", html: "", location: "", error: String(trouble.message) };
        }
      }
    }));
  }
  return fetched.get(key);
}

// ---------------------------------------------------------------------------
// Reading a page.

const unescape = (text) => String(text).replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"')
  .replace(/&#0?39;/g, "'").replace(/&#x27;/g, "'").replace(/&nbsp;/g, " ").replace(/&amp;/g, "&");
const attrsOf = (tag) => {
  const found = {};
  for (const m of tag.replace(/^<[a-zA-Z0-9]+/, "").matchAll(/([a-zA-Z_:][-a-zA-Z0-9_:.]*)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+)))?/g)) {
    found[m[1].toLowerCase()] = unescape(m[2] ?? m[3] ?? m[4] ?? "");
  }
  return found;
};
// A tag to its end, past a ">" inside a quoted value (sizes="(width >= 900px) 56vw").
const tagsOf = (html, name) => [...html.matchAll(new RegExp(`<${name}\\b(?:[^>"']|"[^"]*"|'[^']*')*>`, "gi"))].map((m) => attrsOf(m[0]));

function read(page) {
  const html = page.html;
  const head = html.split(/<\/head>/i)[0];
  const metas = tagsOf(head, "meta");
  const meta = (key, value) => metas.find((one) => one[key] === value)?.content;
  const links = tagsOf(head, "link");
  const blocks = [...html.matchAll(/<script type="application\/ld\+json"[^>]*>([\s\S]*?)<\/script>/gi)].map((m) => m[1]);
  // What a crawler reads before any script runs: no scripts, templates or noscript copies.
  const body = html.slice(head.length).replace(/<script\b[\s\S]*?<\/script>/gi, "").replace(/<template\b[\s\S]*?<\/template>/gi, "")
    .replace(/<noscript\b[\s\S]*?<\/noscript>/gi, "");
  const titles = [...head.matchAll(/<title>([\s\S]*?)<\/title>/gi)].map((m) => unescape(m[1]).trim());
  return {
    lang: /<html\b[^>]*\blang="([^"]+)"/i.exec(html)?.[1] || "",
    titles,
    title: titles[0] || "",
    description: meta("name", "description") || "",
    robots: `${meta("name", "robots") || ""} ${page.robotsHeader || ""}`.trim(),
    canonical: links.filter((one) => one.rel === "canonical").map((one) => one.href),
    alternates: links.filter((one) => one.rel === "alternate" && one.hreflang).map((one) => ({ lang: one.hreflang, href: one.href })),
    ogTitle: meta("property", "og:title") || "",
    ogImage: meta("property", "og:image") || "",
    blocks,
    h1: (body.match(/<h1\b/gi) || []).length,
    images: tagsOf(body, "img"),
    anchors: tagsOf(body, "a").map((one) => one.href).filter(Boolean),
    text: body.replace(/<[^>]+>/g, " ").replace(/\s+/g, " ").trim(),
  };
}

const kindOf = (where) => {
  const p = where.replace(/^\/(de|fr|es)(?=\/|$)/, "") || "/";
  if (/^\/m\/[A-Za-z0-9]{10}\/?$/.test(p)) return "model";
  if (/^\/library\/set\/[^/]+$/.test(p)) return "set";
  if (/^\/library\/fig\/[^/]+$/.test(p)) return "minifigure";
  if (/^\/library\/[a-z]{2,8}-[^/]+$/.test(p)) return "library set";
  if (/^\/u\/[^/]+$/.test(p)) return "profile";
  if (/^\/c\/[^/]+$/.test(p)) return "list";
  if (/^\/talk\/t\//.test(p)) return "thread";
  if (/^\/talk(\/b\/[a-z]+)?\/?$/.test(p)) return "talk";
  if (/^\/docs(\/|$)/.test(p)) return "docs";
  return "page";
};
const langOf = (where) => /^\/(de|fr|es)(?=\/|$)/.exec(where)?.[1] || "en";

// ---------------------------------------------------------------------------
// What Google needs of each rich result the site's types are
// (developers.google.com/search/docs/appearance/structured-data).

const typesOf = (node) => [].concat(node?.["@type"] || []);
const isUrl = (value) => typeof value === "string" && /^https?:\/\//.test(value);
function richProblems(node, where = "") {
  const out = [];
  const need = (ok, what) => { if (!ok) out.push(`${where}${typesOf(node).join("/")}: ${what}`); };
  for (const type of typesOf(node)) {
    if (type === "BreadcrumbList") {
      const items = [].concat(node.itemListElement || []);
      need(items.length >= 1, "no itemListElement");
      items.forEach((item, at) => {
        need(typesOf(item).includes("ListItem") && item.position === at + 1, `item ${at + 1} is no ListItem at position ${at + 1}`);
        need(item.name, `item ${at + 1} has no name`);
        need(at === items.length - 1 || isUrl(item.item), `item ${at + 1} has no item address`);
      });
    }
    if (type === "VideoObject") {
      need(node.name, "no name");
      need(node.thumbnailUrl, "no thumbnailUrl");
      need(node.uploadDate, "no uploadDate");
      need(node.contentUrl || node.embedUrl, "no contentUrl or embedUrl");
    }
    if (type === "DiscussionForumPosting" || type === "Comment" || type === "SocialMediaPosting") {
      need(node.author?.name, "no author.name");
      need(node.datePublished, "no datePublished");
      need(node.text || node.image || node.video, "no text, image or video");
    }
    if (type === "ProfilePage") need(node.mainEntity?.name && /Person|Organization/.test(typesOf(node.mainEntity).join()), "no mainEntity Person with a name");
    if (type === "FAQPage") {
      const questions = [].concat(node.mainEntity || []);
      need(questions.length > 0 && questions.every((q) => q.name && q.acceptedAnswer?.text), "a Question without name or acceptedAnswer.text");
    }
    if (type === "SoftwareApplication" || type === "WebApplication") {
      need(node.name, "no name");
      need(node.offers?.price !== undefined || node.aggregateRating || node.review, "no offers.price, aggregateRating or review");
    }
    if (type === "Dataset") need(node.name && String(node.description || "").length >= 50, "no name, or a description under 50 characters");
    if (type === "Product") need(node.offers || node.review || node.aggregateRating, "a Product with no offers, review or aggregateRating");
  }
  for (const [key, value] of Object.entries(node || {})) {
    if (key.startsWith("@")) continue;
    for (const one of [].concat(value)) if (one && typeof one === "object") out.push(...richProblems(one, `${where}${key}.`));
  }
  return out;
}

// ---------------------------------------------------------------------------
// Findings.

const findings = new Map();
const note = (what, page, detail = "") => {
  if (!findings.has(what)) findings.set(what, []);
  findings.get(what).push(detail ? `${page} (${detail})` : page);
};
// What fails the run: an index cannot use the page as it is.
const BLOCKING = new Set(["does not answer 200", "no canonical, or more than one",
  "structured data is not JSON", "structured data is not schema.org", "rich result missing what Google needs",
  "not there, yet answers 200", "duplicate title", "hreflang does not return", "hreflang names no x-default",
  "hreflang does not name itself", "sitemap address does not answer 200", "sitemap address is not indexable",
  "sitemap address's canonical is another", "the LEGO® mark written wrong", "more than one <title>",
  "a sitemap the index names does not answer 200"]);

const vocab = await vocabulary();
const robotsText = (await get("/robots.txt")).html;
const disallowed = robotsText.split(/\r?\n/).filter((line) => /^Disallow:/i.test(line)).map((line) => line.split(":")[1].trim()).filter(Boolean);
const allowed = robotsText.split(/\r?\n/).filter((line) => /^Allow:/i.test(line)).map((line) => line.split(":")[1].trim()).filter(Boolean);
const crawlable = (address) => {
  const where = pathOf(address);
  const no = Math.max(-1, ...disallowed.filter((rule) => where.startsWith(rule)).map((rule) => rule.length));
  const yes = Math.max(-1, ...allowed.filter((rule) => where.startsWith(rule)).map((rule) => rule.length));
  return no < 0 || yes >= no;
};

const locsOf = (xml) => [...String(xml).matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => unescape(m[1]));
const sitemap = await get("/sitemap.xml");
const index = await get("/sitemaps/index.xml");
const mapped = new Set(locsOf(sitemap.html).map(pathOf));
// Every sitemap the index names (the site's, the sets', the minifigures', the
// models' copies, Talk's, the docs'), each address of each.
const allSets = [];
const allFigs = [];
let sitemaps = 0;
for (const one of locsOf(index.html).map(pathOf).filter((x) => x !== "/sitemap.xml")) {
  const got = await get(one);
  if (got.status !== 200) {
    note("a sitemap the index names does not answer 200", one, String(got.status));
    continue;
  }
  sitemaps += 1;
  const locs = locsOf(got.html).map(pathOf);
  if (/\/sitemaps\/sets-\d+\.xml$/.test(one)) allSets.push(...locs);
  if (/\/sitemaps\/figs-\d+\.xml$/.test(one)) allFigs.push(...locs);
  locs.forEach((loc) => mapped.add(loc));
}
// --sets of them spread evenly over the catalogue, each with its copies,
// and a fifth as many minifigures.
const spread = (list, n) => list.filter((_, at) => at % Math.max(1, Math.floor(list.length / n)) === 0).slice(0, n);
const sampleSets = spread(allSets, SETS);
const sampleFigs = spread(allFigs, Math.round(SETS / 5));
console.log(`sitemaps: ${sitemaps + 1}, ${mapped.size} addresses (${allSets.length} sets and ${allFigs.length} minifigures in English); `
  + `reading ${sampleSets.length} sets and ${sampleFigs.length} minifigures in 4 languages`);

// What is read: the sitemap's pages (but a dozen LDraw library sets, whose
// pages read whole files), the sampled sets and minifigures in each
// language, and what the home leads to within two clicks.
const listed = [...mapped].filter((one) => !/\/library\/(set|fig)\//.test(one));
const library = listed.filter((one) => kindOf(one) === "library set");
const toRead = new Set([...listed.filter((one) => kindOf(one) !== "library set"), ...library.slice(0, 12),
  ...[...sampleSets, ...sampleFigs].flatMap((one) => [one, ...LANGS.map((lang) => `/${lang}${one}`)])]);

// Clicks from the home, through the links a crawler reads before scripts.
const depth = new Map([["/", 0]]);
const SKIP = /^\/(api|app|admin|oauth|b|e|parts)(\/|$)|\.(png|webp|jpg|jpeg|svg|mpd|json|xml|csv|mp4|webm|zip|ldr|pdf|rss|js|css)(\?|$)/;
let frontier = ["/"];
for (let level = 0; level < 3; level++) {
  const next = [];
  const pages = await Promise.all(frontier.slice(0, 1500).map((one) => get(one)));
  for (const page of pages) {
    if (page.status !== 200 || !/html/.test(page.type)) continue;
    for (const href of read(page).anchors) {
      let target;
      try {
        target = new URL(href, `${BASE}${page.path}`);
      } catch {
        continue;
      }
      if (target.origin !== new URL(BASE).origin && target.origin !== PROD) continue;
      const where = `${target.pathname}${target.search}`;
      if (SKIP.test(target.pathname) || depth.has(where)) continue;
      depth.set(where, level + 1);
      next.push(where);
    }
  }
  frontier = next;
}
const near = [...depth.entries()].filter(([, d]) => d <= 2).map(([where]) => where);
for (const where of near) toRead.add(where);
// Talk's first thread and every board, whether or not they were reached.
for (const where of ["/talk", "/talk/b/show", "/talk/b/help", "/de/talk"]) toRead.add(where);
console.log(`reading ${toRead.size} pages (${near.length} within two clicks of the home)`);

const pages = new Map();
await Promise.all([...toRead].map(async (where) => {
  const page = await get(where);
  if (page.status === 200 && /html/.test(page.type)) pages.set(page.path, { ...page, ...read(page) });
  else if (mapped.has(where)) note("sitemap address does not answer 200", where, `${page.status}${page.location ? ` to ${page.location}` : ""}`);
  else if (![301, 302, 307, 308].includes(page.status) && depth.has(where)) note("a link from the site does not answer 200", where, String(page.status));
}));

const indexable = (page) => !/noindex/i.test(page.robots) && page.canonical.length === 1 && pathOf(page.canonical[0]) === page.path;

/// Each node of a block: its @graph's nodes, each with the block's @context.
const nodesOf = (data) => [].concat(data).flatMap((node) => (node?.["@graph"]
  ? [].concat(node["@graph"]).map((one) => ({ "@context": node["@context"], ...one })) : [node]));

for (const page of pages.values()) {
  const where = page.path;
  page.types = [];
  if (page.titles.length !== 1) note(page.titles.length ? "more than one <title>" : "no <title>", where);
  if (mapped.has(where) && /noindex/i.test(page.robots)) note("sitemap address is not indexable", where, page.robots);
  // A page kept out of the index (an account's own page, a search) needs nothing more.
  if (/noindex/i.test(page.robots)) continue;
  if (!page.description) note("no meta description", where);
  else if (page.description.length < 50) note("description under 50 characters", where, page.description);
  if (page.title.length > 70) note("title over 70 characters (cut in results)", where, String(page.title.length));
  if (page.canonical.length !== 1) note("no canonical, or more than one", where);
  else if (pathOf(page.canonical[0]) !== where && !mapped.has(where)) {
    // A copy that names the page it copies (the newest version's /v/N, a
    // paged or filtered list) is how a duplicate is meant to be folded in;
    // one the sitemaps list is a fault, said below.
    note("canonical folds it into another page (by design for a copy)", where, pathOf(page.canonical[0]));
  }
  if (mapped.has(where)) {
    if (page.canonical.length === 1 && pathOf(page.canonical[0]) !== where) note("sitemap address's canonical is another", where, pathOf(page.canonical[0]));
  } else if (indexable(page) && !new URL(where, BASE).search) note("indexable, not in any sitemap", `${kindOf(where)}: ${where}`);
  if (page.h1 !== 1) note(page.h1 ? "more than one <h1>" : "no <h1> before scripts run", where, String(page.h1));
  const lang = langOf(where);
  if (!page.lang.startsWith(lang)) note("<html lang> is not the page's language", where, page.lang || "none");
  // Structured data.
  for (const block of page.blocks) {
    let data;
    try {
      data = JSON.parse(block);
    } catch (trouble) {
      note("structured data is not JSON", where, trouble.message);
      continue;
    }
    const nodes = nodesOf(data);
    const problems = conformance(vocab, nodes);
    if (problems.length) note("structured data is not schema.org", where, problems.slice(0, 3).join("; "));
    for (const node of nodes) {
      const rich = richProblems(node);
      if (rich.length) note("rich result missing what Google needs", where, rich.slice(0, 3).join("; "));
    }
    const shut = JSON.stringify(data).match(/https?:\/\/[^"\s]+/g)?.filter((one) => (one.startsWith(PROD) || one.startsWith(BASE)) && !crawlable(one)) || [];
    if (shut.length) note("structured data names an address robots.txt shuts", where, shut[0]);
    page.types.push(...nodes.flatMap(typesOf));
  }
  const types = page.types;
  if (!types.includes("BreadcrumbList") && ["model", "set", "minifigure", "thread", "library set", "list"].includes(kindOf(where))) {
    note("no BreadcrumbList", `${kindOf(where)}: ${where}`);
  }
  if (kindOf(where) === "model" && /<meta property="og:video"/.test(page.html) && !types.includes("VideoObject")) {
    note("a model's clip with no VideoObject", where);
  }
  // Pictures.
  for (const image of page.images) {
    if (image.alt === undefined) note("picture with no alt", where, image.src);
    if (!(image.width && image.height) && !/aspect-ratio/.test(image.style || "")) note("picture with no width and height", where, String(image.src || "").slice(0, 80));
  }
  // What each page says of its own.
  if (kindOf(where) === "set" && lang === "en") {
    const number = /\/library\/set\/([^/]+)$/.exec(where)[1];
    const said = `${page.title} ${page.description}`;
    if (!page.title.includes(number)) note("a set's title without its number", where, page.title);
    if (!/\b(19|20)\d\d\b/.test(said)) note("a set's head without its year", where, page.description);
    if (!/\d+ (parts?|pieces?)/.test(said)) note("a set's head without its parts", where, page.description);
  }
  if (kindOf(where) === "model") {
    const data = page.blocks.map((b) => { try { return JSON.parse(b); } catch { return null; } }).flat().find((n) => n?.author?.name);
    const builder = data?.author?.name || "";
    if (builder && !`${page.title} ${page.description}`.includes(builder)) note("a model's head without its builder", where, page.title);
  }
}

// Titles and descriptions the same on two pages of one language.
let duplicateTitles = 0;
let duplicateDescriptions = 0;
for (const [field, label] of [["title", "duplicate title"], ["description", "duplicate description"]]) {
  const groups = new Map();
  for (const page of pages.values()) {
    if (!indexable(page) || !page[field]) continue;
    const key = `${langOf(page.path)}\u0000${page[field].toLowerCase().replace(/\s+/g, " ")}`;
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(page.path);
  }
  for (const [key, group] of groups) {
    if (group.length < 2) continue;
    if (field === "title") duplicateTitles += group.length;
    else duplicateDescriptions += group.length;
    note(label, group.slice(0, 4).join(", "), `${group.length} pages: "${key.split("\u0000")[1].slice(0, 70)}"`);
  }
}

// hreflang: each copy names itself and x-default, and every copy it names
// names the same copies back.
const ofLang = (page) => new Map(page.alternates.map((one) => [one.lang, pathOf(one.href)]));
for (const page of pages.values()) {
  if (!page.alternates.length || !indexable(page)) continue;
  const mine = ofLang(page);
  if (!mine.has("x-default")) note("hreflang names no x-default", page.path);
  if (![...mine.entries()].some(([lang, at]) => lang !== "x-default" && at === page.path)) note("hreflang does not name itself", page.path);
  for (const [lang, at] of mine) {
    if (lang === "x-default" || at === page.path) continue;
    const other = pages.get(at);
    if (!other) continue;
    const theirs = ofLang(other);
    const same = mine.size === theirs.size && [...mine].every(([l, a]) => theirs.get(l) === a);
    if (!same) note("hreflang does not return", page.path, `${lang}: ${at}`);
    if (!other.lang.startsWith(lang)) note("an hreflang copy's <html lang> is another", at, `${other.lang} for ${lang}`);
  }
}

// What is not there answers 404.
const someModel = [...mapped].find((one) => kindOf(one) === "model" && langOf(one) === "en") || "/m/AAAAAAAAAA";
const GONE = ["/m/ZzZzZzZzZz", "/de/m/ZzZzZzZzZz", "/m/short", `${someModel}/v/99999`, "/m/ZzZzZzZzZz/embed",
  "/library/set/99999999-9", "/de/library/set/99999999-9", "/library/fig/fig-999999", "/library/zz-no-such-set",
  "/u/nobody-has-this-handle", "/de/u/nobody-has-this-handle", "/c/ZzZzZzZzZz", "/talk/t/999999999", "/talk/t/999999999/a-thread",
  "/talk/b/nope", "/no-such-page", "/de/no-such-page", "/docs/no-such-page", "/challenge?id=999999999"];
for (const where of GONE) {
  const page = await get(where);
  if (page.status === 200) note("not there, yet answers 200", where, read(page).title);
  else if (page.status >= 300 && page.status < 400) note("not there, sent elsewhere", where, `${page.status} to ${page.location}`);
  else if (page.status !== 404 && page.status !== 410) note("not there, answers neither 404 nor 410", where, String(page.status));
  else if (!/noindex/i.test(read(page).robots) && /html/.test(page.type)) note("a 404 page without noindex", where);
}

// Clicks from the home to each set and model page.
const sampleModels = [...mapped].filter((one) => kindOf(one) === "model" && langOf(one) === "en");
const reach = (list) => {
  const within = list.filter((one) => (depth.get(one) ?? 99) <= 3).length;
  return { within, of: list.length };
};
const setReach = reach(sampleSets);
const modelReach = reach(sampleModels);
if (setReach.within < setReach.of) note("set pages more than three clicks from the home", `${setReach.of - setReach.within} of ${setReach.of} sampled`);
if (modelReach.within < modelReach.of) {
  note("model pages more than three clicks from the home", `${modelReach.of - modelReach.within} of ${modelReach.of}`,
    sampleModels.filter((one) => (depth.get(one) ?? 99) > 3).slice(0, 4).join(" "));
}

// The LEGO® mark (tools/trademarks.py), and no word that says the LEGO Group stands behind this.
// A set's theme, as "(2024, LEGO® Art)", is the LEGO Group's own line named
// as the set is filed, which the mark's rules allow (docs/TRADEMARKS.md).
const words = [...pages.values()].flatMap((page) => [page.title, page.description, page.ogTitle].filter(Boolean)
  .map((text) => [page.path, text.replace(/\((\d{4}), ([^()]*)\)/g, (_, year) => `(${year})`)]));
const marks = JSON.parse(execFileSync("python3", ["-c", `
import json, sys
sys.path.insert(0, ${JSON.stringify(path.join(ROOT, "tools"))})
from trademarks import MARK_FAULTS
out = []
for where, text in json.load(sys.stdin):
    for pattern, why, _ in MARK_FAULTS:
        if pattern.search(text):
            out.append([where, why, text])
            break
print(json.dumps(out))
`], { input: JSON.stringify(words), maxBuffer: 64 << 20 }).toString());
for (const [where, why, text] of marks) note("the LEGO® mark written wrong", where, `${why}: ${text.slice(0, 80)}`);
for (const [where, text] of words) {
  // Next to the mark ("official LEGO®", "LEGO® approved"); LDraw's
  // Official Model Repository is LDraw's own name.
  const claim = "(?:official|offizielle?[rsn]?|officiel(?:le)?|oficial|authori[sz]ed|endorsed|approved|certified|licensed|partner)";
  if (new RegExp(`\\b${claim}\\s+LEGO|LEGO®?\\s+${claim}\\b`, "i").test(text)) {
    note("words implying the LEGO Group's endorsement", where, text.slice(0, 80));
  }
}

// ---------------------------------------------------------------------------
// The report.

let failed = 0;
const summary = { base: BASE, pages: pages.size, sets: sampleSets.length, models: sampleModels.length, duplicateTitles,
  duplicateDescriptions, setsWithinThree: setReach, modelsWithinThree: modelReach, findings: {} };
const ordered = [...findings.entries()].sort(([a], [b]) => Number(BLOCKING.has(b)) - Number(BLOCKING.has(a)));
for (const [what, where] of ordered) {
  const blocking = BLOCKING.has(what);
  if (blocking) failed += 1;
  summary.findings[what] = { count: where.length, blocking, examples: where.slice(0, 8) };
  console.log(`  ${blocking ? "FAIL" : "note"}  ${what}: ${where.length}`);
  for (const one of where.slice(0, 3)) console.log(`          ${one}`);
}
console.log(`duplicate titles: ${duplicateTitles} pages; duplicate descriptions: ${duplicateDescriptions} pages`);
console.log(`within three clicks of the home: ${setReach.within} of ${setReach.of} sampled sets, ${modelReach.within} of ${modelReach.of} models`);
if (args.out) {
  const out = path.resolve(String(args.out));
  mkdirSync(out, { recursive: true });
  writeFileSync(path.join(out, "summary.json"), `${JSON.stringify(summary, null, 1)}\n`);
  writeFileSync(path.join(out, "pages.json"), `${JSON.stringify([...pages.values()].map((page) => ({ path: page.path,
    kind: kindOf(page.path), lang: page.lang, title: page.title, description: page.description, canonical: page.canonical,
    robots: page.robots, types: page.types, depth: depth.get(page.path) ?? null, h1: page.h1, images: page.images.length })), null, 1)}\n`);
}
console.log(`${failed ? "FAIL" : "PASS"}: ${pages.size} pages read, ${findings.size} kinds of finding, ${failed} of them blocking`);
process.exit(failed ? 1 : 0);
