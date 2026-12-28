// Search engines told each day which public pages are new or changed
// (searchreach, 2026-12-28). A model shared today waited for a crawler to
// find it in the sitemap. IndexNow is one POST that Bing (and DuckDuckGo,
// Yahoo and ChatGPT's search through it), Yandex, Seznam and Naver read.
//
// The front's cron (api/share.js feature, 00:07 UTC daily) sends it after
// its own work, once: every page the sitemaps list whose day falls in the
// last 25 hours. What it sends is built by the functions the sitemaps are
// built by (api/share.js sitePages and modelPages, api/_talk.js talkPages,
// api/_challenges.js challengePages), so a page they leave out is never
// sent: a check's model, a profile with nothing in the gallery, a list with
// nothing in it, a hidden thread, a check's challenge. indexNowBody, pure,
// holds the rest: only this site's https pages of the kinds the sitemaps
// list, never a noindex address (an older version, an embed, ?tests=1),
// never one marked noindex, at most 10,000, newest first.
//
// Only the live site tells: VERCEL_ENV production, and the request live's
// own. Every deployment of this project is a production one (deploy.sh
// deploys --prod --skip-domain, so a release's preview and a unit's are
// VERCEL_ENV production too, and the checks call crons there), and Vercel's
// cron calls the live deployment at its own *.vercel.app address, never at
// brickworks.diy (its request log, 12-26 to 12-28: vercel-cron/1.0 at
// brickworks-<id>-xaxis-projects.vercel.app). So live's own is Vercel's
// cron by its agent, or anybody with the cron's key at brickworks.diy
// (the console's Run now there); a preview's checks and Run now are neither.
//
// The key is public by design: IndexNow reads it back at keyLocation
// (web/<KEY>.txt, served at the site's root) to know the ping is the
// site's.

export const KEY = "e59c387a89546b2a7b18368de2405245";
export const SITE_HOST = "brickworks.diy";
export const SITE = `https://${SITE_HOST}`;
export const KEY_LOCATION = `${SITE}/${KEY}.txt`;
export const ENDPOINT = "https://api.indexnow.org/indexnow";
/// IndexNow takes at most 10,000 addresses a POST.
export const MOST = 10000;
/// A day's run looks back a day and an hour, so a run that comes late misses nothing.
export const WINDOW_MS = 25 * 3600e3;
const DAY = 864e5;
/// A stamp at most this far ahead of the clock still counts (two clocks); further is a bad row.
const SKEW_MS = 10 * 60e3;

/// The pages the sitemaps list, by path, in each language's copy: the home,
/// the gallery, the village, Talk, a board, a thread, the challenges and a
/// month or week (?id=N), a model, a profile and a list. Never an older
/// version (/m/X/v/N), a model's embed or steps, /talk/new, a search: each
/// is noindex or shut by robots.txt.
const LANG = "(?:/(?:de|fr|es))?";
const PAGE = new RegExp(`^${LANG}(?:/gallery|/village|/talk|/talk/b/(?:show|help|ideas|challenges|news)`
  + "|/talk/t/[1-9][0-9]{0,11}(?:/[a-z0-9-]{1,80})?|/challenge|/m/[A-Za-z0-9]{10}|/u/[a-z0-9-]{3,24}|/c/[A-Za-z0-9]{10})$");
const HOME = /^\/(?:de|fr|es)?$/;

/// Why [loc] is not a page to send, or "" when it is one: "host" for
/// another site's address (or none), "kind" for an address of this site
/// that is not a page of the kinds above (with any query but a challenge's
/// ?id=N, ?tests=1 among them). Pure.
export function notAPage(loc) {
  let url;
  try {
    url = new URL(String(loc || ""));
  } catch {
    return "host";
  }
  if (url.protocol !== "https:" || url.hostname !== SITE_HOST || url.port || url.username || url.password || url.hash) return "host";
  const challenge = /^\/(?:(?:de|fr|es)\/)?challenge$/.test(url.pathname);
  if (url.search && !(challenge && /^\?id=[1-9][0-9]{0,15}$/.test(url.search))) return "kind";
  return challenge || HOME.test(url.pathname) || PAGE.test(url.pathname) ? "" : "kind";
}

/// Whether [when] (a time, or a day "2026-12-28" whose page changed some
/// time in it) falls in the [since, now] window. Pure.
export function changedIn(when, since, now) {
  const text = String(when || "");
  if (/^\d{4}-\d{2}-\d{2}$/.test(text)) {
    const start = Date.parse(`${text}T00:00:00Z`);
    return Number.isFinite(start) && start + DAY > since && start <= now;
  }
  const at = Date.parse(text);
  return Number.isFinite(at) && at > since && at <= now + SKEW_MS;
}

/// The POST IndexNow is sent for [rows] ({loc, when, noindex?}, as the
/// sitemaps' builders give them) at [now]: {body, counts}, body null when
/// nothing is new. body is {host, key, keyLocation, urlList}: each page
/// once, newest first, at most [most]. counts says what was left out and
/// why (host, kind, noindex, old) and how many past the most. Pure.
export function indexNowBody({ rows, now = Date.now(), windowMs = WINDOW_MS, most = MOST }) {
  const at = typeof now === "number" ? now : Date.parse(now);
  const since = at - windowMs;
  const counts = { listed: 0, host: 0, kind: 0, noindex: 0, old: 0, fresh: 0, clipped: 0 };
  const newest = new Map();
  for (const row of Array.isArray(rows) ? rows : []) {
    counts.listed += 1;
    const why = row?.noindex === true ? "noindex" : notAPage(row?.loc);
    if (why) {
      counts[why] += 1;
      continue;
    }
    if (!changedIn(row.when, since, at)) {
      counts.old += 1;
      continue;
    }
    const loc = new URL(row.loc).href;
    const stamp = /^\d{4}-\d{2}-\d{2}$/.test(String(row.when)) ? Date.parse(`${row.when}T00:00:00Z`) : Date.parse(row.when);
    if (!newest.has(loc) || newest.get(loc) < stamp) newest.set(loc, stamp);
  }
  const fresh = [...newest].sort((a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : 1)).map(([loc]) => loc);
  counts.fresh = fresh.length;
  const cap = Math.max(0, Math.min(MOST, Number(most) || 0));
  counts.clipped = Math.max(0, fresh.length - cap);
  const urlList = fresh.slice(0, cap);
  return { body: urlList.length ? { host: SITE_HOST, key: KEY, keyLocation: KEY_LOCATION, urlList } : null, counts };
}

/// Whether this run may tell search engines: {ok} or {ok: false, why}.
export function mayTell({ env = process.env, request = {} } = {}) {
  if (env.VERCEL_ENV !== "production") return { ok: false, why: `not production (VERCEL_ENV ${env.VERCEL_ENV || "unset"})` };
  const headers = request.headers || {};
  const host = String(headers["x-forwarded-host"] || headers.host || "").split(",")[0].trim().toLowerCase();
  const agent = String(headers["user-agent"] || "");
  if (host === SITE_HOST || host === `www.${SITE_HOST}`) return { ok: true, by: "brickworks.diy" };
  if (/^vercel-cron\//.test(agent)) return { ok: true, by: "vercel-cron" };
  return { ok: false, why: `not live's own run (${host || "no host"}, ${agent.slice(0, 40) || "no agent"}): a preview never tells` };
}

/// Tell IndexNow what [collect](since) lists as new: {sent, status, count,
/// counts} or {sent: false, why | error}. Never throws: a failed ping is
/// said in the cron's answer and its record, and nothing else is held up.
export async function tellSearch({ gate, collect, now = Date.now(), post = fetch, endpoint = ENDPOINT }) {
  if (!gate?.ok) return { sent: false, why: gate?.why || "not asked" };
  let made;
  try {
    made = indexNowBody({ rows: await collect(now - WINDOW_MS), now });
  } catch (trouble) {
    return { sent: false, error: `the pages could not be read: ${String(trouble?.message || trouble).slice(0, 160)}` };
  }
  if (!made.body) return { sent: false, count: 0, why: "nothing new or changed in 25 hours", counts: made.counts };
  const count = made.body.urlList.length;
  try {
    const answer = await post(endpoint, { method: "POST", headers: { "content-type": "application/json; charset=utf-8" },
      body: JSON.stringify(made.body), signal: AbortSignal.timeout(15000) });
    // 200 taken, 202 taken while the key is checked; anything else is said with its words.
    const sent = answer.status === 200 || answer.status === 202;
    const said = sent ? "" : (await answer.text().catch(() => "")).replace(/\s+/g, " ").slice(0, 160);
    return { sent, status: answer.status, count, counts: made.counts, ...(said ? { said } : {}) };
  } catch (trouble) {
    return { sent: false, status: 0, count, counts: made.counts, error: String(trouble?.message || trouble).slice(0, 160) };
  }
}

/// The cron's log line for [told]: "indexnow: 200, 37 pages" or why not.
export function toldLine(told) {
  if (told?.status !== undefined && told.count !== undefined) {
    return `indexnow: ${told.status || "no answer"}, ${told.count} pages${told.sent ? "" : ` NOT taken${told.said ? `: ${told.said}` : ""}`}`
      + `${told.error ? `: ${told.error}` : ""}`;
  }
  return `indexnow: not sent: ${told?.error || told?.why || "unknown"}`;
}
