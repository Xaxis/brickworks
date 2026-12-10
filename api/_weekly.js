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

import { cronNoted, isCron } from "./_cron.js";
import { db } from "./_db.js";
import { listQuery, cardOf } from "./_directory.js";
import { challengeLine } from "./_challenges.js";
import { siteOrigin } from "./_mail_template.js";
import { scopeOf } from "./_settings.js";
import { designOf } from "./_mail_desk.js";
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

/// The builds listed in the gallery in the week before [now], newest first,
/// each with a picture: cards as the gallery draws them.
async function buildsOf(tests, now, origin) {
  const { asked } = listQuery({ sort: "newest", ...(tests ? { tests: "1" } : {}) }, WEEK_BUILDS * 4, 1);
  const rows = (await db("rpc/gallery_models", { method: "POST", body: { query: asked } })) || [];
  const since = now - WEEK_DAYS * DAY;
  return rows.map((row) => cardOf(origin, row))
    .filter((card) => card.image && !card.wip && Date.parse(card.listed_at || "") >= since)
    .slice(0, WEEK_BUILDS);
}

/// The challenge open now (or the next to open): {id, title, brief, state,
/// entries, this_week, until, days_left}, or null.
async function challengeOf(tests, now) {
  const line = await challengeLine(tests);
  if (!line) return null;
  const page = line.state === "open" ? await db("rpc/challenge_page", { method: "POST", body: { tests } }) : null;
  const entries = Number(page?.id) === line.id && Array.isArray(page.entries) ? page.entries : [];
  const since = now - WEEK_DAYS * DAY;
  const until = line.entries_until || line.ends_on;
  return { id: line.id, title: line.title, brief: line.brief, state: line.state, starts_on: line.starts_on,
    entries: entries.length, this_week: entries.filter((one) => Date.parse(one?.at || "") >= since).length,
    until, days_left: daysLeft(until, now) };
}

/// Talk's busiest threads begun in the week: the most replies, then views;
/// only those somebody answered. Each linked by its number, which its page
/// answers with or without the title's words (deploy.sh's /talk/t/ route):
/// api/_talk.js's threadPath would bring the parts' table into this
/// function's package (tests/test_packaged_facts.py).
async function threadsOf(tests) {
  const listed = await db("rpc/talk2_list", { method: "POST", body: { p_board: null, p_tests: tests, viewer: null, p_sort: "top",
    p_page: 1, p_per: WEEK_THREADS, p_q: null, p_in: "week" } });
  return (listed?.threads || []).filter((one) => Number(one?.replies) > 0)
    .map((one) => ({ id: Number(one.id), title: String(one.title || ""), replies: Number(one.replies) || 0, path: `/talk/t/${Number(one.id)}` }));
}

/// What happened in the week before [now]: {builds, challenge, threads,
/// missing}. Each part is asked on its own; one the database cannot answer
/// (its file not applied, a moment's trouble) is left out and named in
/// [missing], so the rest of the week still drafts.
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
  const [builds, challenge, threads] = await Promise.all([part("builds", () => buildsOf(tests, now, origin), []),
    part("challenge", () => challengeOf(tests, now), null), part("talk", () => threadsOf(tests), [])]);
  return { builds, challenge, threads, missing };
}

/// The draft of [week] for the week to [monday]: {title, body, link, mail
/// (the desk's design, before designOf reads each model again)}, or null
/// when nothing happened worth a mail. Pure: the same week drafts the same
/// words.
export function weeklyDesign(week, monday) {
  const builds = week?.builds || [];
  const threads = week?.threads || [];
  const challenge = week?.challenge || null;
  const open = challenge?.state === "open";
  if (!builds.length && !threads.length && !challenge) return null;
  const to = DATE.format(new Date(`${monday}T00:00:00Z`));
  const said = [];
  if (builds.length) said.push(builds.length === 1 ? "a new build" : `${builds.length} new builds`);
  if (open) said.push(`${plural(challenge.entries, "entry", "entries")} in ${quoted(challenge.title)}`);
  else if (challenge) said.push(`${quoted(challenge.title)} opening soon`);
  if (threads.length) said.push("what Talk talked about");
  const summary = said.length > 1 ? `${said.slice(0, -1).join(", ")} and ${said.at(-1)}` : said[0];
  const blocks = [
    { type: "heading", text: "This week on Brickworks" },
    { type: "paragraph", text: `What builders made and talked about in the week to Monday ${to}: ${summary}.` },
  ];
  if (builds.length) {
    blocks.push({ type: "heading", level: 2, text: builds.length === 1 ? "A new build" : "New builds" });
    for (const card of builds) blocks.push({ type: "model", id: card.id });
    blocks.push({ type: "button", label: "See every new build", href: "/gallery?sort=newest" });
  }
  if (challenge) {
    blocks.push({ type: "heading", level: 2, text: `The challenge: ${challenge.title}`.slice(0, 200) });
    const brief = String(challenge.brief || "").trim();
    const short = brief.length > BRIEF ? `${brief.slice(0, BRIEF).replace(/\s+\S*$/, "")}…` : brief;
    const facts = open
      ? `**${plural(challenge.entries, "entry", "entries")}** so far${challenge.this_week ? `, ${challenge.this_week} of them this week` : ""}. `
        + (challenge.days_left === 0 ? "**Today** is the last day to enter." : `**${plural(challenge.days_left, "day", "days")} left** to enter.`)
      : `It opens on ${DATE.format(new Date(`${challenge.starts_on}T00:00:00Z`))}.`;
    blocks.push({ type: "paragraph", text: short ? `${facts}\n\n${short}` : facts });
    blocks.push({ type: "button", label: open ? "Enter the challenge" : "See the challenge", href: "/challenge" });
  }
  if (threads.length) {
    blocks.push({ type: "heading", level: 2, text: "Busiest in Talk" });
    blocks.push({ type: "paragraph", text: threads.map((one) => `[${one.title.replace(/[[\]]/g, "")}](${one.path}): `
      + `${plural(one.replies, "reply", "replies")}`).join("\n") });
    blocks.push({ type: "button", label: "Open Talk", href: "/talk" });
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
  const counted = { builds: week.builds.length, challenge: week.challenge?.title || null, threads: week.threads.length };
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
