// How a search engine reads the whole site: every kind of page's head, its
// structured data, its pictures and links, and how the pages hang together
// (seoaudit, 2026-12-10). tools/web/seo_check.mjs proves profiles and lists
// in depth; this reads every kind of page as a crawler meets it.
//
//   node tools/web/seo_audit.mjs --url=http://127.0.0.1:PORT [--sets=500] [--out=DIR]
//   BW_BYPASS=$VERCEL_BYPASS node tools/web/seo_audit.mjs --url=<a preview>
//   ... --root=DIR          the checkout whose site is read (default this one): its IndexNow
//                           key and payload (api/_indexnow.js) are the ones held to the site
//   ... --verification      the home's search-engine tags held to GOOGLE_SITE_VERIFICATION and
//                           BING_SITE_VERIFICATION as this run's environment has them (the values
//                           the site was built with): each set is in the head, exactly; none set, none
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
import { existsSync, mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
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
          // robots.txt and a sitemap read as text whatever type a server gives them.
          const text = /html|xml|text\/plain/.test(type) || /\.(txt|xml)$/.test(key.split("?")[0]) ? await answer.text()
            : (await answer.arrayBuffer(), "");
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
    og: {
      title: meta("property", "og:title") || "",
      description: meta("property", "og:description") || "",
      url: meta("property", "og:url") || "",
      image: meta("property", "og:image") || "",
      width: meta("property", "og:image:width") || "",
      height: meta("property", "og:image:height") || "",
      card: meta("name", "twitter:card") || "",
      twitterImage: meta("name", "twitter:image") || "",
    },
    blocks,
    h1: (body.match(/<h1\b/gi) || []).length,
    h1Text: unescape((/<h1\b[^>]*>([\s\S]*?)<\/h1>/i.exec(body)?.[1] || "").replace(/<[^>]+>/g, "")).replace(/\s+/g, " ").trim(),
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
  // A week's quick build and a month's challenge share /challenge?id=N:
  // which is which comes from the API (weeks, below).
  if (/^\/challenge\?id=\d+$/.test(p)) return weeks.has(Number(/id=(\d+)/.exec(p)[1])) ? "week" : "challenge";
  if (/^\/challenge\/?$/.test(p)) return "challenges";
  if (/^\/village\/?$/.test(p)) return "village";
  if (p === "/") return "home";
  if (/^\/download\/?$/.test(p)) return "download";
  if (/^\/library\/?$/.test(p)) return "library";
  return "page";
};
// The ids of the weeks' quick builds the audit has met (/challenge?id=N
// whose API answer is a prompt).
const weeks = new Set();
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
    // An event (a challenge, seorender): Google's Event needs its name, its
    // start and its place; one held online, the place a VirtualLocation with
    // its address.
    if (type === "Event") {
      need(node.name, "no name");
      need(/^\d{4}-\d{2}-\d{2}/.test(String(node.startDate || "")), "no startDate");
      need(node.location && (!typesOf(node.location).includes("VirtualLocation") || isUrl(node.location.url)), "no location, or a VirtualLocation with no url");
    }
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
  "a sitemap the index names does not answer 200",
  // seoperfect (2026-12-27): link cards, pictures, dates, robots, thin
  // pages and the kinds of page added since 12-10.
  "a page with nothing of its own is indexable", "a sitemap names a page with nothing of its own",
  "no og:title", "no og:description", "no og:image", "no og:url", "no twitter:card", "og:url is not the canonical",
  "og:image is the site's picture on a page that has its own", "og:image does not answer as a picture",
  "og:image under 200 px a side", "og:image over 5 MB", "og:image:width or height says another size",
  "og:image is an address robots.txt shuts", "a remix line its structured data does not say (isBasedOn)",
  "a model credited to its modeller whose structured data names another", "a model's title without the modeller it is credited to",
  "a sitemap row without the day its page changed (lastmod)", "a sitemap's lastmod is not a W3C date",
  "a sitemap's lastmod is ahead of today", "a sitemap dates every row today (a stamp, not a date)",
  "a model's sitemap row without its picture (image:image)", "a set's sitemap row without its picture (image:image)",
  "a sitemap of models or sets that names no picture",
  "a sitemap with pictures that names no image namespace", "a sitemap names an address robots.txt shuts",
  "a costly address robots.txt lets crawlers read", "an indexable page robots.txt shuts",
  "a kind of public page with no indexable page", "a kind of public page no sitemap names",
  "a kind of public page with no copy in a language", "the home's first posts are not in its HTML",
  // seorender (2026-12-27): a month's and a week's page drawn before any
  // script, a card of its own, titles that fit, Talk said in more than its title.
  "a challenge's h1 before scripts is not its own title", "a challenge's brief is not in its HTML before scripts",
  "a challenge's entries are not links in its HTML before scripts", "a week's template is not a link in its HTML before scripts",
  "a challenge's structured data is not its Event", "a title over 60 characters that spends them on the site's name",
  "a Talk page's description that says no more than its title",
  // searchreach (2026-12-28): search engines told of each new page (IndexNow),
  // and the site proved the owner's to Search Console and Bing.
  "no IndexNow key or payload: search engines are never told of a new page",
  "IndexNow's key file does not answer 200 with the key alone", "IndexNow's key file is shut by robots.txt",
  "a verification meta tag is empty", "a verification meta tag more than once",
  "a verification value set is not in the home's head", "a verification tag in the home's head with no value set",
  "IndexNow would send an address no sitemap lists", "IndexNow would send a page that is not indexable",
  "IndexNow would send another host's address", "IndexNow would send more than 10,000 addresses",
  "a sitemap row of the last 25 hours IndexNow would not send"]);

const vocab = await vocabulary();
const robotsText = (await get("/robots.txt")).html;
// RFC 9309 as Google reads it: the group for every crawler, "*" any run of
// characters and "$" the address's end, the longest rule that matches wins
// and Allow wins a tie. (seoperfect: a prefix match read /*/parts.csv$ as
// shutting nothing.)
const rulesOf = (kind) => robotsText.split(/\r?\n/).filter((line) => new RegExp(`^${kind}:`, "i").test(line))
  .map((line) => line.slice(line.indexOf(":") + 1).trim()).filter(Boolean)
  .map((rule) => ({ rule, test: new RegExp(`^${rule.replace(/[.+?^{}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*")}`) }));
const disallowed = rulesOf("Disallow");
const allowed = rulesOf("Allow");
const crawlable = (address) => {
  const where = pathOf(address);
  const longest = (rules) => Math.max(-1, ...rules.filter((one) => one.test.test(where)).map((one) => one.rule.length));
  const no = longest(disallowed);
  return no < 0 || longest(allowed) >= no;
};

const locsOf = (xml) => [...String(xml).matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => unescape(m[1]));
// Each <url> of a sitemap: its address, its lastmod, its pictures' addresses.
const entriesOf = (xml) => [...String(xml).matchAll(/<url>([\s\S]*?)<\/url>/g)].map((m) => ({
  loc: unescape(/<loc>([^<]+)<\/loc>/.exec(m[1])?.[1] || ""),
  lastmod: /<lastmod>([^<]*)<\/lastmod>/.exec(m[1])?.[1] ?? null,
  images: [...m[1].matchAll(/<image:loc>([^<]+)<\/image:loc>/g)].map((one) => unescape(one[1])),
}));
const sitemap = await get("/sitemap.xml");
const index = await get("/sitemaps/index.xml");
const mapped = new Set(locsOf(sitemap.html).map(pathOf));
// Every sitemap's rows by file, for lastmod and image entries below.
const sitemapRows = new Map([["/sitemap.xml", entriesOf(sitemap.html)]]);
const sitemapText = new Map([["/sitemap.xml", sitemap.html]]);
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
  sitemapRows.set(one, entriesOf(got.html));
  sitemapText.set(one, got.html);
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
// The kinds added since 12-10 (seoperfect): /challenge, each month's and
// week's page (as the hub's API names them, and as the sitemaps do), the
// village, the feed, each in every language.
const apiJson = async (where) => {
  // get() keeps only text bodies; the API answers JSON.
  try {
    const answer = await fetch(`${BASE}${where}`, { signal: AbortSignal.timeout(90_000),
      headers: bypass ? { "x-vercel-protection-bypass": bypass } : {} });
    return answer.ok ? await answer.json() : null;
  } catch {
    return null;
  }
};
const hub = await apiJson("/api/people?op=challenge");
const challengeIds = new Set([hub?.challenge?.id, hub?.next?.id, ...(hub?.past || []).map((one) => one?.id), hub?.prompt_now?.id]
  .filter((id) => Number.isFinite(Number(id)) && Number(id) > 0).map(Number));
if (hub?.prompt_now?.id) weeks.add(Number(hub.prompt_now.id));
for (const where of mapped) {
  const id = /^\/(?:(?:de|fr|es)\/)?challenge\?id=(\d+)$/.exec(where)?.[1];
  if (id) challengeIds.add(Number(id));
}
// Each one's answer, as its page's script is given it: what its page must
// say before any script (seorender).
const challengeAnswers = new Map();
for (const id of challengeIds) {
  // A week's page answers its API as a prompt (api/_challenges.js challenge).
  const answer = await apiJson(`/api/people?op=challenge&id=${id}`);
  if (answer) challengeAnswers.set(id, answer);
  if (answer?.prompt) weeks.add(id);
}
for (const at of ["", ...LANGS.map((lang) => `/${lang}`)]) {
  for (const where of ["/challenge", "/village", "/feed", "/download", ...[...challengeIds].map((id) => `/challenge?id=${id}`)]) {
    toRead.add(`${at}${where}`);
  }
}
// Each kind's copies in every language, two pages of each kind the
// sitemaps name only in English (a profile, a list, an LDraw set, a thread).
for (const kind of ["profile", "list", "library set", "thread", "docs"]) {
  for (const one of [...mapped].filter((where) => kindOf(where) === kind && langOf(where) === "en").slice(0, 2)) {
    for (const lang of LANGS) toRead.add(`/${lang}${one}`);
  }
}
console.log(`challenges: ${[...challengeIds].filter((id) => !weeks.has(id)).join(", ") || "none"}; weeks: ${[...weeks].join(", ") || "none"}`);
// The checks' own models, which the gallery shows only with tests=1: a
// page of nothing of the site's own, never one to index; and their makers'
// pages, the checks' accounts.
const galleryIds = async (extra) => ((await apiJson(`/api/share?op=list&sort=newest${extra}`))?.models || []).map((one) => one.id);
const realIds = new Set(await galleryIds(""));
const testModels = new Set((await galleryIds("&tests=1")).filter((id) => !realIds.has(id)).slice(0, 6).map((id) => `/m/${id}`));
for (const where of testModels) toRead.add(where);
console.log(`reading ${toRead.size} pages (${near.length} within two clicks of the home)`);

const pages = new Map();
await Promise.all([...toRead].map(async (where) => {
  const page = await get(where);
  if (page.status === 200 && /html/.test(page.type)) pages.set(page.path, { ...page, ...read(page) });
  else if (mapped.has(where)) note("sitemap address does not answer 200", where, `${page.status}${page.location ? ` to ${page.location}` : ""}`);
  else if (![301, 302, 307, 308].includes(page.status) && depth.has(where)) note("a link from the site does not answer 200", where, String(page.status));
}));
// And the pages of the checks' accounts that made them, and the lists those
// pages link to: where a profile or a list with nothing in it is met.
const makers = [...testModels].flatMap((one) => (pages.get(one)?.anchors || [])).map((href) => pathOf(href))
  .filter((one) => /^\/(u|c)\/[^/?#]+$/.test(one) && !pages.has(one));
await Promise.all([...new Set(makers)].slice(0, 12).map(async (where) => {
  const page = await get(where);
  if (page.status === 200 && /html/.test(page.type)) pages.set(page.path, { ...page, ...read(page) });
}));
const lists = [...pages.values()].filter((page) => kindOf(page.path) === "profile" && makers.includes(page.path))
  .flatMap((page) => page.anchors.map((href) => pathOf(href))).filter((one) => /^\/c\/[A-Za-z0-9]{10}$/.test(one) && !pages.has(one));
await Promise.all([...new Set(lists)].slice(0, 12).map(async (where) => {
  const page = await get(where);
  if (page.status === 200 && /html/.test(page.type)) pages.set(page.path, { ...page, ...read(page) });
}));

const indexable = (page) => !/noindex/i.test(page.robots) && page.canonical.length === 1 && pathOf(page.canonical[0]) === page.path;

/// Each node of a block: its @graph's nodes, each with the block's @context.
const nodesOf = (data) => [].concat(data).flatMap((node) => (node?.["@graph"]
  ? [].concat(node["@graph"]).map((one) => ({ "@context": node["@context"], ...one })) : [node]));

// The kinds of page that always have a picture of their own to show in a
// link's card and a result (a model with none draws the site's, said apart).
const OWN_PICTURE = new Set(["set", "minifigure", "library set", "profile", "list", "village", "challenge", "week", "model"]);
// And those that cannot be without one: an LDraw set's and the village's
// picture is always drawn (a catalogue set or figure with no picture says
// so, and leads with none).
// A month's and a week's page too, its own card (seorender).
const ALWAYS_PICTURED = new Set(["library set", "village", "challenge", "week"]);
const pictured = [];
const dataOf = (page) => page.blocks.map((b) => { try { return JSON.parse(b); } catch { return null; } }).flatMap(nodesOf);
/// What makes [page] a page of nothing of its own, or "".
function emptyOf(page) {
  const bare = page.path.replace(/^\/(de|fr|es)(?=\/)/, "");
  if (testModels.has(bare)) return "a check's model";
  const data = dataOf(page);
  if (kindOf(page.path) === "profile") {
    const person = data.find((node) => typesOf(node).includes("ProfilePage"))?.mainEntity;
    const made = [].concat(person?.agentInteractionStatistic || []).find((one) => /WriteAction/.test(String(one?.interactionType)));
    // No model, and no tab that counts anything (builds, lists, sets).
    if (made && Number(made.userInteractionCount) === 0 && !/<span class="n">/.test(page.html)) return "a profile with no model, build, list or set";
  }
  if (kindOf(page.path) === "list") {
    const list = data.find((node) => typesOf(node).includes("CollectionPage"));
    if (list && ![].concat(list.hasPart || []).length) return "a list with nothing in it";
  }
  return "";
}

for (const page of pages.values()) {
  const where = page.path;
  page.types = [];
  if (page.titles.length !== 1) note(page.titles.length ? "more than one <title>" : "no <title>", where);
  if (mapped.has(where) && /noindex/i.test(page.robots)) note("sitemap address is not indexable", where, page.robots);
  // A page with nothing of its own (a check's model, a profile with no
  // model and no words, a list with nothing in it) is kept out of the index
  // (seoperfect): thin pages cost a crawler's visit and the site's standing.
  const empty = emptyOf(page);
  if (empty && !/noindex/i.test(page.robots)) note("a page with nothing of its own is indexable", where, empty);
  if (empty && mapped.has(where)) note("a sitemap names a page with nothing of its own", where, empty);
  // A page kept out of the index (an account's own page, a search) needs nothing more.
  if (/noindex/i.test(page.robots)) continue;
  // How a link to it is drawn (Open Graph and X's card): every indexable
  // page names its title, words, picture and address, its address the
  // canonical, so a share and a search name one page (seoperfect).
  for (const [field, label] of [["title", "og:title"], ["description", "og:description"], ["image", "og:image"], ["url", "og:url"],
    ["card", "twitter:card"]]) {
    if (!page.og[field]) note(`no ${label}`, `${kindOf(where)}: ${where}`);
  }
  if (page.og.url && page.canonical.length === 1 && page.og.url !== page.canonical[0]) {
    note("og:url is not the canonical", where, `${page.og.url} for ${page.canonical[0]}`);
  }
  if (page.og.image) {
    pictured.push({ where, kind: kindOf(where), image: page.og.image, width: page.og.width, height: page.og.height });
    // Its own picture: the one it leads with (fetchpriority="high"), or the
    // face a kind that always has one shows.
    const lead = page.images.find((one) => one.fetchpriority === "high" && one.src && !/\/share\.png$/.test(one.src));
    if (OWN_PICTURE.has(kindOf(where)) && /\/share\.png$/.test(page.og.image)) {
      note(lead || ALWAYS_PICTURED.has(kindOf(where)) ? "og:image is the site's picture on a page that has its own"
        : "og:image is the site's picture, not the page's own", `${kindOf(where)}: ${where}`, lead?.src || "");
    }
  }
  // A model's lines: what it was remixed from is its isBasedOn, and the
  // LDraw modeller it is credited to is its author (seoperfect).
  if (kindOf(where) === "model") {
    const work = page.blocks.map((b) => { try { return JSON.parse(b); } catch { return null; } }).flat()
      .find((node) => typesOf(node).includes("CreativeWork"));
    const remixed = /<p class="from">[^<]*<a href="([^"]*\/m\/[A-Za-z0-9]{10})"/.exec(page.html)?.[1];
    if (remixed && ![].concat(work?.isBasedOn || []).some((one) => pathOf(one?.url || one) === pathOf(remixed).replace(/^\/(de|fr|es)/, ""))) {
      note("a remix line its structured data does not say (isBasedOn)", where, remixed);
    }
    const modeller = /<p class="from modelled-by">[\s\S]*?<(?:b|a)\b[^>]*>([^<]+)<\/(?:b|a)>/.exec(page.html)?.[1];
    if (modeller && unescape(modeller).trim() !== work?.author?.name) {
      note("a model credited to its modeller whose structured data names another", where, `${unescape(modeller)} / ${work?.author?.name || "none"}`);
    }
    if (modeller && !page.title.includes(unescape(modeller).trim())) note("a model's title without the modeller it is credited to", where, page.title);
  }
  if (!page.description) note("no meta description", where);
  else if (page.description.length < 50) note("description under 50 characters", where, page.description);
  if (page.title.length > 70) note("title over 70 characters (cut in results)", where, String(page.title.length));
  // A results page shows about 60 characters: an indexable page's title
  // longer than that spends none of them on the site's name, its last part
  // after " — " or " · " (seorender: 754 titles cut, a set's or theme's own
  // name ahead of 30 characters of the site's).
  if (indexable(page) && page.title.length > 60 && /\s[—·]\s[^—·]*Brickworks[^—·]*$/.test(page.title)) {
    note("a title over 60 characters that spends them on the site's name", where, `${page.title.length}: ${page.title}`);
  }
  // Talk's boards and threads said in more than their titles (seorender:
  // 13 said one line, the title again or the board's 44 characters).
  if (indexable(page) && ["talk", "thread"].includes(kindOf(where)) && page.description) {
    const bare = page.title.replace(/\s[—·]\s[^—·]*$/, "");
    if (page.description.length < bare.length + 30) note("a Talk page's description that says no more than its title", where, page.description);
    else if (page.description.length < 120) note("a Talk page's description under 120 characters", where, page.description);
  }
  // A month's and a week's page say the challenge before any script
  // (seorender): its title as the h1, its brief, its entries and a week's
  // template as links, its Event in its structured data.
  const challengeId = ["challenge", "week"].includes(kindOf(where)) ? Number(/[?&]id=(\d+)/.exec(where)?.[1]) : 0;
  const answered = challengeAnswers.get(challengeId);
  const item = answered?.prompt || answered?.challenge;
  if (item && indexable(page)) {
    const lang = langOf(where);
    const own = (field) => String((lang !== "en" && item.words?.[lang]?.[field]) || item[field] || "").replace(/\s+/g, " ").trim();
    if (page.h1Text !== own("title")) note("a challenge's h1 before scripts is not its own title", where, page.h1Text || "none");
    if (own("brief") && !unescape(page.text).includes(own("brief").slice(0, 60))) note("a challenge's brief is not in its HTML before scripts", where);
    const entries = (answered.prompt ? item.entries || [] : (item.groups || []).filter((one) => one.way === "hand").flatMap((one) => one.entries || []))
      .filter((one) => /^[A-Za-z0-9]{10}$/.test(String(one?.id || ""))).slice(0, 24);
    const linked = new Set(page.anchors.map((href) => pathOf(href).replace(/^\/(de|fr|es)(?=\/)/, "")));
    const missingEntries = entries.filter((one) => !linked.has(`/m/${one.id}`));
    if (missingEntries.length) note("a challenge's entries are not links in its HTML before scripts", where, missingEntries.slice(0, 3).map((one) => one.id).join(" "));
    if (answered.prompt && item.template?.id && !linked.has(`/m/${item.template.id}`)) {
      note("a week's template is not a link in its HTML before scripts", where, item.template.id);
    }
    const event = dataOf(page).find((node) => typesOf(node).includes("Event"));
    if (!event || event.startDate !== String(item.starts_on).slice(0, 10) || event.endDate !== String(item.ends_on).slice(0, 10)
      || !typesOf(event.location).includes("VirtualLocation") || event.location.url !== page.canonical[0]) {
      note("a challenge's structured data is not its Event", where, event ? `${event.startDate} to ${event.endDate} at ${event.location?.url}` : "none");
    }
  }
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

// ---------------------------------------------------------------------------
// Pictures a link's card and a result show (seoperfect): each og:image
// answers as a picture, from an address robots.txt lets crawlers read, at
// least 200 px a side (Facebook's least) and under 5 MB (X's most), and at
// the size its og:image:width and height say. Every kind's, up to 40 each.

/// [bytes]' width and height: PNG, JPEG, WebP (VP8, VP8L, VP8X) or GIF.
function sizeOf(bytes) {
  const b = Buffer.from(bytes);
  if (b.length > 24 && b.readUInt32BE(0) === 0x89504e47) return [b.readUInt32BE(16), b.readUInt32BE(20)];
  if (b.length > 10 && b.toString("ascii", 0, 3) === "GIF") return [b.readUInt16LE(6), b.readUInt16LE(8)];
  if (b.length > 30 && b.toString("ascii", 0, 4) === "RIFF" && b.toString("ascii", 8, 12) === "WEBP") {
    const chunk = b.toString("ascii", 12, 16);
    if (chunk === "VP8 ") return [b.readUInt16LE(26) & 0x3fff, b.readUInt16LE(28) & 0x3fff];
    if (chunk === "VP8L") {
      const bits = b.readUInt32LE(21);
      return [(bits & 0x3fff) + 1, ((bits >> 14) & 0x3fff) + 1];
    }
    if (chunk === "VP8X") return [1 + b.readUIntLE(24, 3), 1 + b.readUIntLE(27, 3)];
  }
  if (b.length > 4 && b[0] === 0xff && b[1] === 0xd8) {
    for (let at = 2; at + 9 < b.length;) {
      if (b[at] !== 0xff) return null;
      const marker = b[at + 1];
      if (marker >= 0xc0 && marker <= 0xcf && ![0xc4, 0xc8, 0xcc].includes(marker)) return [b.readUInt16BE(at + 7), b.readUInt16BE(at + 5)];
      at += 2 + b.readUInt16BE(at + 2);
    }
  }
  return null;
}
const byKind = new Map();
for (const one of pictured) {
  const list = byKind.get(one.kind) || [];
  if (list.length < 40 && !list.some((other) => other.image === one.image)) list.push(one);
  byKind.set(one.kind, list);
}
const pictures = new Map();
let picturesRead = 0;
for (const one of [...byKind.values()].flat()) {
  if (!crawlable(one.image)) note("og:image is an address robots.txt shuts", one.where, one.image);
  if (!pictures.has(one.image)) {
    pictures.set(one.image, slot(async () => {
      try {
        const answer = await fetch(new URL(pathOf(one.image), BASE), { signal: AbortSignal.timeout(90_000),
          headers: { "user-agent": "Mozilla/5.0 (compatible; Googlebot-Image/1.0) brickworks-seo-audit", ...(bypass ? { "x-vercel-protection-bypass": bypass } : {}) } });
        const bytes = new Uint8Array(await answer.arrayBuffer());
        return { status: answer.status, type: answer.headers.get("content-type") || "", bytes: bytes.length, size: sizeOf(bytes) };
      } catch (trouble) {
        return { status: 0, type: "", bytes: 0, size: null, error: trouble.message };
      }
    }));
  }
  const got = await pictures.get(one.image);
  picturesRead += 1;
  if (got.status !== 200 || !/^image\//.test(got.type)) {
    note("og:image does not answer as a picture", `${one.kind}: ${one.where}`, `${got.status} ${got.type} ${one.image}`);
    continue;
  }
  const [width, height] = got.size || [0, 0];
  if (!got.size) note("og:image of a size that cannot be read", one.where, one.image);
  else if (width < 200 || height < 200) note("og:image under 200 px a side", `${one.kind}: ${one.where}`, `${width}x${height} ${one.image}`);
  if (got.bytes > 5 * 1024 * 1024) note("og:image over 5 MB", `${one.kind}: ${one.where}`, `${got.bytes} bytes`);
  if (got.size && ((one.width && Number(one.width) !== width) || (one.height && Number(one.height) !== height))) {
    note("og:image:width or height says another size", `${one.kind}: ${one.where}`, `says ${one.width}x${one.height}, is ${width}x${height}`);
  }
  if (got.size && (!one.width || !one.height)) note("og:image without its width and height", `${one.kind}: ${one.where}`);
}

// ---------------------------------------------------------------------------
// The sitemaps' dates and pictures (seoperfect). A lastmod is a real day the
// page changed: a W3C date, never ahead of today; never one day for a whole
// file of pages that change apart (a stamp, not a date); and on every page
// whose rows keep when they changed (models, profiles, lists, Talk, the
// docs, the challenges). Each model's and set's row names its picture
// (<image:image>), so a picture search finds the page it is on.

const today = new Date().toISOString().slice(0, 10);
const DATED = new Set(["model", "profile", "list", "thread", "talk", "docs", "challenge", "week", "challenges", "village", "home"]);
let undated = 0;
for (const [file, rows] of sitemapRows) {
  const days = new Set();
  for (const row of rows) {
    const where = pathOf(row.loc);
    if (!crawlable(where)) note("a sitemap names an address robots.txt shuts", where, file);
    if (row.lastmod === null) {
      if (DATED.has(kindOf(where))) {
        undated += 1;
        note("a sitemap row without the day its page changed (lastmod)", `${kindOf(where)}: ${where}`, file);
      }
      continue;
    }
    days.add(row.lastmod);
    if (!/^\d{4}-\d{2}-\d{2}(T\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:\d{2}))?$/.test(row.lastmod)) note("a sitemap's lastmod is not a W3C date", where, row.lastmod);
    else if (row.lastmod.slice(0, 10) > today) note("a sitemap's lastmod is ahead of today", where, row.lastmod);
  }
  if (rows.length >= 20 && days.size === 1 && days.has(today)) note("a sitemap dates every row today (a stamp, not a date)", file, `${rows.length} rows`);
}
// Pictures: each model's row in /sitemap.xml and each set's in the English
// sets' sitemaps.
const imaged = { model: [0, 0], set: [0, 0] };
for (const [file, rows] of sitemapRows) {
  if (file !== "/sitemap.xml" && !/\/sitemaps\/sets-\d+\.xml$/.test(file)) continue;
  let named = 0;
  for (const row of rows) {
    const kind = kindOf(pathOf(row.loc));
    if (!imaged[kind]) continue;
    imaged[kind][1] += 1;
    if (row.images.length) {
      imaged[kind][0] += 1;
      named += 1;
      continue;
    }
    // A page read with a picture of its own (not the site's) whose row names none.
    const shown = pages.get(pathOf(row.loc))?.og.image || "";
    if (shown && !/\/share\.png$/.test(shown)) note(`a ${kind}'s sitemap row without its picture (image:image)`, pathOf(row.loc), file);
  }
  if (rows.length && !named && /\/sitemaps\/sets-\d+\.xml$|^\/sitemap\.xml$/.test(file)) note("a sitemap of models or sets that names no picture", file);
  if (rows.some((row) => row.images.length) && !/xmlns:image="http:\/\/www\.google\.com\/schemas\/sitemap-image\/1\.1"/.test(sitemapText.get(file))) {
    note("a sitemap with pictures that names no image namespace", file);
  }
}
for (const [kind, [with_, of]] of Object.entries(imaged)) console.log(`sitemap pictures: ${with_} of ${of} ${kind} rows`);

// ---------------------------------------------------------------------------
// robots.txt (seoperfect): crawlers kept off what costs a function's run or
// megabytes and is no page (the API, the studio and its engine and builds,
// a model's or set's file, scene, room and parts files, site search's
// results), and let onto every page (and parts.json, which a set's page
// fills its list from as a search engine draws it).

const someSet = sampleSets[0] || "/library/set/10305-1";
const someLibrary = [...mapped].find((one) => kindOf(one) === "library set") || "/library/omr-10001-1";
const COSTLY = ["/api/share?op=list", "/api/people?op=challenge", "/app", "/app?new=1&parts=3001", "/e/x/index.wasm", "/b/x/index.pck",
  `${someModel}.mpd`, `${someModel}/parts.csv`, `${someModel}/parts.xml`, `${someModel}/scene.json`,
  `${someModel}/room.json`, `${someModel}/changes.json`, `${someModel}/v/1.mpd`, `${someModel}/v/1/scene.json`, `${someLibrary}.mpd`,
  `${someLibrary}/scene.json`, `${someSet}/parts.csv`,
  "/search?q=castle", "/de/search?q=castle", "/gallery?q=castle", "/library?q=castle", "/de/library?q=castle", "/oauth/authorize", "/admin"];
for (const where of COSTLY) if (crawlable(where)) note("a costly address robots.txt lets crawlers read", where);
for (const page of pages.values()) {
  if (indexable(page) && !crawlable(page.path)) note("an indexable page robots.txt shuts", page.path);
}

// ---------------------------------------------------------------------------
// Every kind of public page the site has (the brief's list): met, indexable
// and named by a sitemap, in every language it has.

const KINDS = ["home", "model", "set", "minifigure", "library set", "profile", "list", "library", "talk", "thread", "challenges",
  "challenge", "week", "village", "docs", "download"];
const coverage = {};
for (const kind of KINDS) {
  const met = [...pages.values()].filter((page) => kindOf(page.path) === kind && indexable(page) && !emptyOf(page));
  const inMaps = [...mapped].filter((one) => kindOf(one) === kind);
  coverage[kind] = { indexable: met.length, inSitemaps: inMaps.length };
  if (!met.length) note("a kind of public page with no indexable page", kind);
  if (!inMaps.length && kind !== "set" && kind !== "minifigure") note("a kind of public page no sitemap names", kind);
  for (const lang of LANGS) {
    if (met.length && !met.some((page) => langOf(page.path) === lang)) note("a kind of public page with no copy in a language", `${kind}: ${lang}`);
  }
}
console.log(`kinds: ${KINDS.map((kind) => `${kind} ${coverage[kind].indexable}/${coverage[kind].inSitemaps}`).join(", ")}`);

// The home's first posts (the feed's cards, tools/web/home_shelf.mjs) are in
// its HTML before any script, each a link to its own page.
for (const at of ["/", ...LANGS.map((lang) => `/${lang}`)]) {
  const home = pages.get(at) || pages.get(`${at}/`);
  if (!home) continue;
  const cards = (home.html.match(/<article\b[^>]*class="[^"]*\bpost\b/g) || []).length;
  if (!cards) note("the home's first posts are not in its HTML", at);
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
// Search engines told and the site proved the owner's (searchreach, 2026-12-28).

// IndexNow: the key and the payload the read checkout's cron sends (--root's
// api/_indexnow.js). The key file answers 200 with the key alone, as text,
// from an address robots.txt leaves open: IndexNow reads it back.
const AUDITED = path.resolve(String(args.root || ROOT));
const nowFile = path.join(AUDITED, "api/_indexnow.js");
const indexNow = existsSync(nowFile) ? await import(pathToFileURL(nowFile).href).catch(() => null) : null;
let told = null;
if (!indexNow?.KEY || !indexNow?.indexNowBody) {
  note("no IndexNow key or payload: search engines are never told of a new page", path.relative(process.cwd(), nowFile) || nowFile);
} else {
  const keyAt = `/${indexNow.KEY}.txt`;
  const keyFile = await get(keyAt);
  if (keyFile.status !== 200 || keyFile.html !== indexNow.KEY || !/^text\/plain\b/.test(keyFile.type)) {
    note("IndexNow's key file does not answer 200 with the key alone", keyAt,
      `${keyFile.status} ${keyFile.type || "no type"}, ${JSON.stringify(String(keyFile.html).slice(0, 40))}`);
  }
  if (!crawlable(keyAt)) note("IndexNow's key file is shut by robots.txt", keyAt);
  // (pure) The cron's payload built from the sitemaps' own rows as read here,
  // at brickworks.diy as the cron builds them: only addresses the sitemaps
  // list, each indexable as read here, never another host, at most 10,000,
  // and every row of the last 25 hours of a kind it sends.
  const rows = [...sitemapRows.values()].flat().filter((one) => one.loc)
    .map((one) => ({ loc: `${PROD}${pathOf(one.loc)}`, when: one.lastmod || "" }));
  const at = Date.now();
  const { body, counts } = indexNow.indexNowBody({ rows, now: at });
  const sent = body?.urlList || [];
  const said = new Set(sent);
  for (const url of sent) {
    const where = pathOf(url);
    if (new URL(url).host !== new URL(PROD).host) note("IndexNow would send another host's address", url);
    if (!mapped.has(where)) note("IndexNow would send an address no sitemap lists", where);
    const page = pages.get(where);
    if (page && page.status === 200 && !indexable(page)) note("IndexNow would send a page that is not indexable", where, page.robots);
  }
  if (sent.length > 10000) note("IndexNow would send more than 10,000 addresses", String(sent.length));
  const due = rows.filter((row) => indexNow.changedIn(row.when, at - indexNow.WINDOW_MS, at) && !indexNow.notAPage(row.loc));
  if (due.length <= 10000) {
    for (const row of due) if (!said.has(new URL(row.loc).href)) note("a sitemap row of the last 25 hours IndexNow would not send", pathOf(row.loc), row.when);
  }
  told = { rows: rows.length, sent: sent.length, counts, examples: sent.slice(0, 12) };
  console.log(`indexnow: ${sent.length} of ${rows.length} sitemap rows would be sent today (${Object.entries(counts).map(([k, v]) => `${k} ${v}`).join(", ")})`);
}

// The home's verification tags (tools/site.py with_verification): never an
// empty one, never one twice; with --verification, each value this run's
// environment sets is in the head exactly, and none that it does not.
const homePage = await get("/");
const homeMetas = tagsOf(String(homePage.html).split(/<\/head>/i)[0], "meta");
for (const [name, meta] of [["GOOGLE_SITE_VERIFICATION", "google-site-verification"], ["BING_SITE_VERIFICATION", "msvalidate.01"]]) {
  const tags = homeMetas.filter((one) => String(one.name || "").toLowerCase() === meta);
  if (tags.some((one) => !String(one.content || "").trim())) note("a verification meta tag is empty", "/", meta);
  if (tags.length > 1) note("a verification meta tag more than once", "/", `${meta} x${tags.length}`);
  if (args.verification) {
    const want = String(process.env[name] || "").trim();
    if (want && !tags.some((one) => one.content === want)) note("a verification value set is not in the home's head", "/", meta);
    if (!want && tags.length) note("a verification tag in the home's head with no value set", "/", meta);
  }
}

// ---------------------------------------------------------------------------
// The report.

let failed = 0;
const summary = { base: BASE, pages: pages.size, sets: sampleSets.length, models: sampleModels.length, duplicateTitles,
  duplicateDescriptions, setsWithinThree: setReach, modelsWithinThree: modelReach, kinds: coverage, picturesRead,
  sitemapPictures: imaged, undated, indexnow: told, findings: {} };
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
