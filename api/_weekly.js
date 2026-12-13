// This week (weekly, 2026-12-09; growth1's PLAN § 5, docs/ADMIN.md § The
// mail desk): every Monday the mail desk drafts the week, and only the
// owner's press sends it. 4 in 5 accounts were seen on one day only; this is
// the one reason to come back that asks nothing of anybody who did not ask.
//
// The draft is an announcement like any other the owner writes (api/_announce.js),
// kept in the desk's one template (api/_mail_desk.js designOf): the builds
// listed in the gallery in the week before, with their pictures; the
// challenge open now, its entries and the days left to enter; and Talk's
// busiest threads begun that week. For each reader nothing personal: the
// same words for everybody, their own unsubscribe at its foot.
//
// Its audience is "news" (supabase/weekly.sql): only those who asked for
// news by email, with the box at sign-up (web/sign-in.js, the app's door,
// unticked until they tick it) or under Settings › Email. It is a draft:
// the owner reads it in /admin › Announcements, changes what they like, and
// presses Send, as for anything else the desk sends. Nothing here sends.
//
//   GET /api/plans?op=weekly_draft   Vercel's cron (/api/plans/weekly-draft,
//                                    Mondays 06:07 UTC; the console's Run now):
//                                    the week's draft, once a week; a quiet
//                                    week drafts nothing and says so

import { createHash } from "node:crypto";
import { cronNoted, isCron } from "./_cron.js";
import { db, reachStorage } from "./_db.js";
import { listQuery, cardOf } from "./_directory.js";
import { siteOrigin } from "./_mail_template.js";
import { scopeOf } from "./_settings.js";
import { designOf } from "./_mail_desk.js";
import { promptNow } from "./_prompts.js";
import { NEWS_NOT_YET, testsOf, wordsOf } from "./_announce.js";

const DAY = 864e5;
/// The week looked back over, and how much of each part a mail shows.
export const WEEK_DAYS = 7;
export const WEEK_BUILDS = 4;
export const WEEK_THREADS = 3;
const BRIEF = 240;

const DATE = new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "long", timeZone: "UTC" });
const plural = (n, one, many) => `${n} ${n === 1 ? one : many}`;
const quoted = (words) => `“${String(words || "").trim()}”`;

/// The Monday a week's draft is named for: the Monday of [now]'s week (UTC),
/// as YYYY-MM-DD. Pure.
export function mondayOf(now = Date.now()) {
  const day = new Date(now);
  const back = (day.getUTCDay() + 6) % 7;
  return new Date(Date.UTC(day.getUTCFullYear(), day.getUTCMonth(), day.getUTCDate() - back)).toISOString().slice(0, 10);
}

/// Who kept a week's draft (announcements.made_by): one a week, found again
/// by it, so the cron run twice, or Run now after it, drafts nothing more.
export const weeklyBy = (monday) => `This week's draft, ${monday}`;

/// Whole days from [now] to the end of [day] (YYYY-MM-DD, UTC), at least 0.
export function daysLeft(day, now = Date.now()) {
  const end = Date.parse(`${day}T23:59:59Z`);
  return Number.isFinite(end) ? Math.max(0, Math.ceil((end - now) / DAY) - 1) : null;
}

/// The site's share card (web/share.png, by its SHA-256): what a model
/// published with no picture of its own was given as one (the checks' models
/// are), never a build's own picture. tests/test_weekly.py holds it to the
/// file.
export const STAND_IN = "7c6608e4e85c28435650c828d4fd60bf03642f2bbabd913d1540613940121bd2";
/// How many of a week's newest builds are looked at, at most.
const LOOKED_AT = 40;

const project = () => String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");

/// The fewest bytes a drawn picture has: a model's render is tens of KB or
/// more; a flat fill a check uploads as one (the probes') is a few hundred.
export const DRAWN_BYTES = 8192;

/// Whether model [id]'s picture (/m/ID.png, in shared-models) is its own:
/// there, drawn (not a flat fill), and not the share card stand-in.
async function ownPicture(id) {
  const key = process.env.SUPABASE_SECRET_KEY;
  const answer = await reachStorage("storage GET shared-models", 20, `${project()}/storage/v1/object/shared-models/${encodeURIComponent(id)}.png`,
    { headers: { apikey: key, authorization: `Bearer ${key}` } });
  if (!answer.ok) return false;
  const bytes = Buffer.from(await answer.arrayBuffer());
  return bytes.length >= DRAWN_BYTES && createHash("sha256").update(bytes).digest("hex") !== STAND_IN;
}

/// Every build the letter may show: those listed in the gallery in the week
/// before [now], newest first, not work in progress, as the gallery shows
/// them in [tests]'s pool (gallery_models, gallery_shows: the live pool
/// holds no test model): {week (cards), rows}. tools/weekly_live_check.mjs
/// reads these to prove the live letter holds nothing of the checks'.
export async function weekBuilds(tests, now = Date.now(), origin = siteOrigin()) {
  const { asked } = listQuery({ sort: "newest", ...(tests ? { tests: "1" } : {}) }, LOOKED_AT, 1);
  const rows = (await db("rpc/gallery_models", { method: "POST", body: { query: asked } })) || [];
  const since = now - WEEK_DAYS * DAY;
  return { rows, week: rows.map((row) => cardOf(origin, row)).filter((card) => !card.wip && Date.parse(card.listed_at || "") >= since) };
}

/// The builds listed in the gallery in the week before [now], newest first:
/// {shown, total}. Only one with its own picture is shown (four at most):
/// four stand-ins in a row read as an advert, and a card with no picture as
/// a gap; [total] counts every one listed that week, so the mail says how
/// many more there are.
async function buildsOf(tests, now, origin) {
  const { week, rows } = await weekBuilds(tests, now, origin);
  const shown = [];
  for (const card of week) {
    if (shown.length >= WEEK_BUILDS) break;
    if (card.image && await ownPicture(card.id)) shown.push(card);
  }
  // A full page all of this week (one more than was asked for): over
  // LOOKED_AT, said so, never a number that only counts the page.
  const full = rows.length > LOOKED_AT && week.length === rows.length;
  return { shown, total: full ? LOOKED_AT : week.length, more: full };
}

/// The challenge open now (or the next to open) as the site shows it in
/// [tests]'s pool, read only (challenge_shown; the gallery's own pages
/// count an ended one, never this cron): {id, title, starts_on, ends_on,
/// state, entries_until?}, or null; a test one never in the live pool.
async function shownChallenge(tests, now) {
  const row = await db("rpc/challenge_shown", { method: "POST", body: { tests } });
  if (!row || !row.id || (!tests && row.test === true)) return null;
  const today = new Date(now).toISOString().slice(0, 10);
  const state = row.ended_at || String(row.ends_on) < today ? "ended" : String(row.starts_on) > today ? "upcoming" : "open";
  if (state === "ended") return null;
  return { id: Number(row.id), title: String(row.title), brief: String(row.brief || ""), state, starts_on: row.starts_on,
    ends_on: row.ends_on, entries_until: /^\d{4}-\d\d-\d\d$/.test(String(row.entries_until || "")) ? row.entries_until : null };
}

/// The challenge open now (or the next to open): {id, title, brief, state,
/// entries, this_week, until, days_left}, or null.
export async function challengeOf(tests, now = Date.now()) {
  const line = await shownChallenge(tests, now);
  if (!line) return null;
  const page = line.state === "open" ? await db("rpc/challenge_page", { method: "POST", body: { tests } }) : null;
  const entries = Number(page?.id) === line.id && Array.isArray(page.entries) ? page.entries : [];
  const since = now - WEEK_DAYS * DAY;
  const until = line.entries_until || line.ends_on;
  return { id: line.id, title: line.title, brief: line.brief, state: line.state, starts_on: line.starts_on,
    entries: entries.length, this_week: entries.filter((one) => Date.parse(one?.at || "") >= since).length,
    until, days_left: daysLeft(until, now) };
}

/// Talk's threads begun in the week: the most replies, then views, three at
/// most (the letter shows those answered, else the new ones). Each linked by its number, which its page
/// answers with or without the title's words (deploy.sh's /talk/t/ route):
/// api/_talk.js's threadPath would bring the parts' table into this
/// function's package (tests/test_packaged_facts.py).
/// Never a test thread in the live pool (talk_thread_shown keeps them out;
/// a row marked test is dropped here too).
export async function threadsOf(tests) {
  const listed = await db("rpc/talk2_list", { method: "POST", body: { p_board: null, p_tests: tests, viewer: null, p_sort: "top",
    p_page: 1, p_per: WEEK_THREADS, p_q: null, p_in: "week" } });
  return (listed?.threads || []).filter((one) => Number(one?.id) > 0 && String(one?.title || "").trim() && (tests || one.test !== true))
    .map((one) => ({ id: Number(one.id), title: String(one.title || ""), replies: Number(one.replies) || 0, path: `/talk/t/${Number(one.id)}` }));
}

/// What happened in the week before [now]: {builds (those shown, each with
/// its own picture), builds_total (every one listed that week), challenge,
/// threads, missing}. Each part is asked on its own; one the database cannot
/// answer (its file not applied, a moment's trouble) is left out and named
/// in [missing], so the rest of the week still drafts.
export async function weekOf(tests, now = Date.now(), origin = siteOrigin()) {
  const missing = [];
  const part = async (name, ask, none) => {
    try {
      return await ask();
    } catch (trouble) {
      missing.push(`${name}: ${String(trouble?.message || trouble).slice(0, 120)}`);
      return none;
    }
  };
  const [builds, challenge, threads, prompt] = await Promise.all([part("builds", () => buildsOf(tests, now, origin), { shown: [], total: 0 }),
    part("challenge", () => challengeOf(tests, now), null), part("talk", () => threadsOf(tests), []),
    part("prompt", () => promptNow(origin, tests), null)]);
  return { builds: builds.shown, builds_total: builds.total, ...(builds.more ? { builds_more: true } : {}), challenge, threads,
    ...(prompt ? { prompt } : {}), missing };
}

/// The draft of [week] for the week to [monday]: {title, body, link, mail
/// (the desk's design, before designOf reads each model again)}, or null
/// when nothing happened worth a mail. Pure: the same week drafts the same
/// words.
export function weeklyDesign(week, monday) {
  const builds = week?.builds || [];
  const total = Math.max(Number(week?.builds_total) || 0, builds.length);
  const threads = week?.threads || [];
  const challenge = week?.challenge || null;
  const open = challenge?.state === "open";
  // This week's quick build leads (oneroom, community1's item 4: one weekly
  // heartbeat): the week's one thing to do, with its Start.
  const prompt = week?.prompt && week.prompt.title ? week.prompt : null;
  if (!total && !threads.length && !challenge && !prompt) return null;
  const to = DATE.format(new Date(`${monday}T00:00:00Z`));
  // A count that is only how many were looked at says so ("over 40").
  const over = week?.builds_more === true ? "over " : "";
  const said = [];
  if (prompt) said.push(`this week's quick build, ${quoted(prompt.title)}`);
  if (total) said.push(total === 1 && !over ? "a new build" : `${over}${total} new builds`);
  // Talk: the threads somebody answered, the most replies first; with none
  // answered, the week's new ones under New in Talk; with none, nothing.
  const busiest = threads.filter((one) => one.replies > 0).sort((a, b) => b.replies - a.replies);
  const talk = busiest.length ? busiest : threads;
  // The challenge's count only when there is one to give.
  if (open) {
    said.push(challenge.entries ? `${plural(challenge.entries, "entry", "entries")} in ${quoted(challenge.title)}`
      : `${quoted(challenge.title)} is open for entries`);
  }
  else if (challenge) said.push(`${quoted(challenge.title)} opening soon`);
  if (talk.length) said.push(busiest.length ? "what Talk talked about" : "new threads in Talk");
  const summary = said.length > 1 ? `${said.slice(0, -1).join(", ")} and ${said.at(-1)}` : said[0];
  const blocks = [
    { type: "heading", text: "This week on Brickworks" },
    { type: "paragraph", text: `What builders made and talked about in the week to Monday ${to}: ${summary}.` },
  ];
  // The quick build first: its brief, its days, people's entries counted
  // once there are any, and Start, the mail's first button; the month's
  // challenge then keeps a link, so the mail still has two buttons.
  if (prompt) {
    blocks.push({ type: "heading", level: 2, text: `This week's quick build: ${prompt.title}`.slice(0, 200) });
    const brief = String(prompt.brief || "").trim();
    const short = brief.length > BRIEF ? `${brief.slice(0, BRIEF).replace(/\s+\S*$/, "")}…` : brief;
    const people = Number(prompt.people ?? prompt.entries) || 0;
    const until = prompt.ends_on ? DATE.format(new Date(`${prompt.ends_on}T00:00:00Z`)) : "";
    const facts = `${people ? `**${plural(people, "entry", "entries")}** so far. ` : ""}`
      + `${until ? `Build it on its plate and publish it by **${until}** to enter.` : "Build it on its plate and publish it to enter."}`;
    blocks.push({ type: "paragraph", text: short ? `${short}\n\n${facts}` : facts });
    blocks.push({ type: "button", label: "Start the quick build", href: prompt.start || prompt.page || "/challenge" });
  }
  // The builds: each with its own picture a card (picture and name the
  // link), the rest counted on the one button under them. One of the
  // mail's two buttons; the challenge's is the other.
  if (total) {
    const more = total - builds.length;
    blocks.push({ type: "heading", level: 2, text: total === 1 ? "A new build" : "New builds" });
    for (const card of builds) blocks.push({ type: "model", id: card.id });
    blocks.push({ type: "button", href: "/gallery?sort=newest", label: !builds.length
      ? (total === 1 && !over ? "See the new build" : `See the ${over}${total} new builds`)
      : more > 0 ? `See every new build, and ${over}${more} more` : "See every new build" });
  }
  if (challenge) {
    blocks.push({ type: "heading", level: 2, text: `The challenge: ${challenge.title}`.slice(0, 200) });
    const brief = String(challenge.brief || "").trim();
    const short = brief.length > BRIEF ? `${brief.slice(0, BRIEF).replace(/\s+\S*$/, "")}…` : brief;
    // Its entries counted once there are any; before, what to do, never
    // that nobody did (oneroom).
    const facts = open
      ? (challenge.entries ? `**${plural(challenge.entries, "entry", "entries")}** so far${challenge.this_week ? `, ${challenge.this_week} of them this week` : ""}. `
        : "Open for entries: ")
        + (challenge.days_left === 0 ? "**Today** is the last day to enter." : `**${plural(challenge.days_left, "day", "days")} left** to enter.`)
      : `It opens on ${DATE.format(new Date(`${challenge.starts_on}T00:00:00Z`))}.`;
    const label = open ? "Enter the challenge" : "See the challenge";
    blocks.push({ type: "paragraph", text: `${short ? `${facts}\n\n${short}` : facts}${prompt ? `\n\n[${label}](/challenge)` : ""}` });
    if (!prompt) blocks.push({ type: "button", label, href: "/challenge" });
  }
  // Talk: a line a thread, its title the link, and Talk itself a link, not
  // a third button.
  if (talk.length) {
    blocks.push({ type: "heading", level: 2, text: busiest.length ? "Busiest in Talk" : "New in Talk" });
    blocks.push({ type: "paragraph", text: [...talk.map((one) => `[${one.title.replace(/[[\]]/g, "")}](${one.path})`
      + (one.replies ? `: ${plural(one.replies, "reply", "replies")}` : "")), "[Everything in Talk](/talk)"].join("\n") });
  }
  // Why it came and the one-click unsubscribe are the template's foot
  // (api/_announce.js NEWS_WHY, announceMail), as on all news.
  const title = "This week on Brickworks";
  const body = `${summary.charAt(0).toUpperCase()}${summary.slice(1)}.`;
  return { title, body, link: "/", mail: { subject: `This week on Brickworks: ${summary}`.slice(0, 150),
    preheader: `The week to ${to}: ${summary}.`.slice(0, 200), blocks } };
}

/// The week's draft kept, once a week: {outcome: made | had | quiet, id?,
/// monday, week (what went in, counted), missing}.
export async function weeklyDraft(request, now = Date.now()) {
  const tests = testsOf(request);
  const scope = scopeOf(request);
  const monday = mondayOf(now);
  const by = weeklyBy(monday);
  const listed = (await db("rpc/announce_list", { method: "POST", body: { p_test: tests, p_limit: 100, p_scope: tests ? scope : null } })) || [];
  const had = listed.find((one) => one?.made_by === by);
  if (had) return { outcome: "had", id: had.id, monday };
  const week = await weekOf(tests, now);
  const counted = { builds: week.builds.length, builds_total: week.builds_total, builds_more: week.builds_more === true,
    challenge: week.challenge?.title || null, prompt: week.prompt?.title || null,
    threads: week.threads.length };
  const drafted = weeklyDesign(week, monday);
  if (!drafted) return { outcome: "quiet", monday, week: counted, missing: week.missing };
  const words = wordsOf(drafted);
  const mail = await designOf(drafted.mail);
  let said;
  try {
    said = await db("rpc/announce_keep_mail", { method: "POST", body: { p_id: null, p_test: tests, p_title: words.title, p_body: words.body,
      p_link: words.link, p_audience: { kind: "news" }, p_email: !tests, p_by: by, p_scope: tests ? scope : null, p_mail: mail } });
  } catch (trouble) {
    if (/announcements_audience/.test(String(trouble?.said || ""))) throw new Error(NEWS_NOT_YET);
    throw trouble;
  }
  return { outcome: "made", id: said?.announcement?.id ?? null, monday, week: counted, missing: week.missing };
}

/// GET /api/plans?op=weekly_draft: Vercel's cron, with CRON_SECRET (the
/// console's Run now asks it the same way); written down each run.
export async function weeklyDraftRoute(request, response) {
  response.setHeader("Cache-Control", "no-store");
  if (!isCron(request)) return response.status(401).json({ error: "the week's draft is the cron's" });
  const started = new Date().toISOString();
  let out;
  try {
    out = await weeklyDraft(request);
  } catch (trouble) {
    const said = String(trouble?.message || trouble).slice(0, 200);
    console.error(`weekly: ${said}`);
    await cronNoted(request, "weekly_draft", started, "failed", { error: said });
    return response.status(500).json({ error: said });
  }
  await cronNoted(request, "weekly_draft", started, "done", out);
  return response.status(200).json(out);
}
