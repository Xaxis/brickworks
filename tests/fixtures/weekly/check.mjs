// This week (weekly, api/_weekly.js, supabase/weekly.sql) against the files
// themselves, in announce's world (its Postgres, the files answering as
// PostgREST calls them): what tests/test_weekly.py asks of them. The week's
// sources (the gallery's list, the challenge, Talk's threads, a model's card)
// are stood in for, as the database answers them; Resend is a stand-in that
// keeps what it was given, so nobody is mailed.
//
//   PG_MODULE=... PG_BIN=... node tests/fixtures/weekly/check.mjs [--no-db]
//
// Prints one JSON object: {checks: [{name, ok, saw?}]}.

const checks = [];
const check = (name, ok, saw = undefined) => checks.push({ name, ok: Boolean(ok), ...(ok ? {} : { saw }) });
process.env.NEWS_UNSUB_SECRET ||= "a-made-up-secret-for-this-check";
process.env.CRON_SECRET = "a-made-up-cron-secret";

const DAY = 864e5;
const NOW = Date.parse("2026-12-07T06:07:00Z");
const ago = (days, from = NOW) => new Date(from - days * DAY).toISOString();

// ---------------------------------------------------------------------------
// The draft, from a week: pure.
const { daysLeft, mondayOf, weeklyBy, weeklyDesign, WEEK_BUILDS } = await import("../../../api/_weekly.js");
check("pure: the week is named for its Monday, UTC, whatever day it runs",
  mondayOf(NOW) === "2026-12-07" && mondayOf(Date.parse("2026-12-13T23:59:00Z")) === "2026-12-07"
  && mondayOf(Date.parse("2026-12-14T00:00:00Z")) === "2026-12-14" && weeklyBy("2026-12-07") === "This week's draft, 2026-12-07");
check("pure: days left to the end of a day, never below 0", daysLeft("2026-12-07", NOW) === 0 && daysLeft("2026-12-19", NOW) === 12
  && daysLeft("2026-12-01", NOW) === 0, [daysLeft("2026-12-07", NOW), daysLeft("2026-12-19", NOW)]);
const week = {
  builds: [{ id: "WeekModel1", name: "Harbour crane" }, { id: "WeekModel2", name: "Tram stop" }], builds_total: 5,
  challenge: { id: 4, title: "Small houses", brief: "Build a house in at most 200 parts. ".repeat(12), state: "open",
    entries: 5, this_week: 2, until: "2026-12-19", days_left: 12 },
  threads: [{ id: 12, title: "How do I join two [plates]?", replies: 8, path: "/talk/t/12/how-do-i-join-two-plates" },
    { id: 15, title: "Show: my castle", replies: 1, path: "/talk/t/15/show-my-castle" },
    { id: 16, title: "Which hinge for a drawbridge?", replies: 0, path: "/talk/t/16" }],
};
const drafted = weeklyDesign(week, "2026-12-07");
const blocks = drafted?.mail?.blocks || [];
const text = blocks.map((one) => one.text || one.label || "").join("\n");
check("draft: the title, a summary for the bell, the home as its link", drafted?.title === "This week on Brickworks"
  && drafted.body === "5 new builds, 5 entries in “Small houses” and what Talk talked about." && drafted.link === "/", drafted);
check("draft: the subject and preview text say what is in it", drafted?.mail?.subject
  === "This week on Brickworks: 5 new builds, 5 entries in “Small houses” and what Talk talked about"
  && /^The week to 7 December: /.test(drafted.mail.preheader), drafted?.mail);
check("draft: each build shown a model block (picture and name the link), the rest counted on the one button to every new build",
  blocks.filter((one) => one.type === "model").map((one) => one.id).join() === "WeekModel1,WeekModel2"
  && blocks.some((one) => one.type === "button" && one.href === "/gallery?sort=newest" && one.label === "See every new build, and 3 more"), blocks);
check("draft: two buttons, no more: every new build and the challenge",
  blocks.filter((one) => one.type === "button").map((one) => one.label).join(" | ") === "See every new build, and 3 more | Enter the challenge",
  blocks.filter((one) => one.type === "button"));
const none = weeklyDesign({ builds: [], threads: [], challenge: { ...week.challenge, entries: 0, this_week: 0, days_left: 21 } }, "2026-12-07");
check("draft: a challenge with no entry yet says what to do, never \"0 entries\" nor that nobody entered", none?.body === "“Small houses” is open for entries."
  && /Open for entries: \*\*21 days left\*\* to enter\./.test(none.mail.blocks.map((one) => one.text || "").join("\n"))
  && !/0 entries|No entries|first/.test(JSON.stringify(none)), none?.body);
// This week's quick build leads (oneroom): its heading and Start first, the challenge then a link, two buttons still.
const led = weeklyDesign({ ...week, prompt: { id: 9, title: "Tiny workshop", brief: "A workshop on an 8x8 plate.", ends_on: "2026-12-13",
  start: "/app?copy=Templ8x8ab", page: "/challenge?id=9", entries: 1, people: 0 } }, "2026-12-07");
const ledButtons = (led?.mail?.blocks || []).filter((one) => one.type === "button");
const ledText = (led?.mail?.blocks || []).map((one) => one.text || one.label || "").join("\n");
check("draft: this week's quick build leads, Start its first button, the challenge a link, no count of none",
  led?.body?.startsWith("This week's quick build, “Tiny workshop”, 5 new builds")
  && led.mail.blocks[2]?.type === "heading" && led.mail.blocks[2].text === "This week's quick build: Tiny workshop"
  && ledButtons.map((one) => `${one.label} ${one.href}`).join(" | ") === "Start the quick build /app?copy=Templ8x8ab | See every new build, and 3 more /gallery?sort=newest"
  && ledText.includes("[Enter the challenge](/challenge)") && /publish it by \*\*13 December\*\* to enter/.test(ledText)
  && !/0 entries|so far\. Build/.test(ledText), { body: led?.body, ledButtons, ledText });
const busy = weeklyDesign({ ...week, builds_total: 40, builds_more: true }, "2026-12-07");
check("draft: a full page of this week's builds is said as over that many, never as all of them",
  busy?.body?.startsWith("Over 40 new builds") && busy.mail.blocks.some((one) => one.type === "button"
    && one.label === "See every new build, and over 38 more"), busy?.body);
const unpictured = weeklyDesign({ builds: [], builds_total: 3, threads: [], challenge: null }, "2026-12-07");
check("draft: builds with no picture of their own are counted, never shown",
  !unpictured?.mail?.blocks?.some((one) => one.type === "model")
  && unpictured?.mail?.blocks?.some((one) => one.type === "button" && one.label === "See the 3 new builds"), unpictured?.mail?.blocks);
check("draft: the challenge with its entries, this week's, the days left and its brief cut at a word",
  /\*\*5 entries\*\* so far, 2 of them this week\. \*\*12 days left\*\* to enter\./.test(text) && /…$/m.test(text)
  && blocks.some((one) => one.type === "button" && one.label === "Enter the challenge" && one.href === "/challenge"), text);
check("draft: Busiest in Talk is the answered threads only, a line each, linked, with its replies, brackets out of the words, Talk a link",
  blocks.some((one) => one.type === "heading" && one.text === "Busiest in Talk")
  && text.includes("[How do I join two plates?](/talk/t/12/how-do-i-join-two-plates): 8 replies")
  && text.includes("[Show: my castle](/talk/t/15/show-my-castle): 1 reply")
  && !text.includes("Which hinge") && text.includes("[Everything in Talk](/talk)"), text);
const turned = weeklyDesign({ ...week, threads: [week.threads[1], week.threads[2], week.threads[0]] }, "2026-12-07");
const turnedText = turned.mail.blocks.map((one) => one.text || "").join("\n");
check("draft: the most replies first, whatever order they came in",
  turnedText.indexOf("join two plates") < turnedText.indexOf("my castle"), turnedText);
const unanswered = weeklyDesign({ builds: [], threads: [week.threads[2]], challenge: null }, "2026-12-07");
check("draft: with no thread answered, the week's new ones under New in Talk, no count of replies",
  unanswered?.mail?.blocks?.some((one) => one.type === "heading" && one.text === "New in Talk")
  && unanswered.mail.blocks.some((one) => one.text === "[Which hinge for a drawbridge?](/talk/t/16)\n[Everything in Talk](/talk)")
  && unanswered.body === "New threads in Talk." && !/Busiest|repl/.test(JSON.stringify(unanswered)), unanswered?.mail?.blocks);
const noTalk = weeklyDesign({ ...week, threads: [] }, "2026-12-07");
check("draft: no thread, no Talk at all", !/Talk/.test(JSON.stringify(noTalk.mail.blocks)), noTalk.mail.blocks);
const said = [drafted?.title, drafted?.body, drafted?.mail?.subject, drafted?.mail?.preheader, ...blocks.map((one) => one.text || one.label || "")];
check("draft: nothing of any one reader in it (no name, no address, no handle of theirs, nothing filled in per reader)",
  said.every((words) => typeof words === "string" && !/\{[a-z_]+\}|@|^(Hi|Dear|Hello) /.test(words)), said);
const lastDay = weeklyDesign({ builds: [], threads: [], challenge: { ...week.challenge, entries: 1, this_week: 0, days_left: 0 } }, "2026-12-07");
check("draft: one entry and the last day said so", /\*\*1 entry\*\* so far\. \*\*Today\*\* is the last day to enter\./
  .test(lastDay?.mail?.blocks?.map((one) => one.text || "").join("\n")), lastDay);
check("draft: a quiet week drafts nothing", weeklyDesign({ builds: [], threads: [], challenge: null }, "2026-12-07") === null);
check("draft: the same week drafts the same words", JSON.stringify(weeklyDesign(week, "2026-12-07")) === JSON.stringify(drafted));

if (process.argv.includes("--no-db")) {
  console.log(JSON.stringify({ checks }));
  process.exit(0);
}

// ---------------------------------------------------------------------------
// The audience and the Monday draft, against mail_desk.sql and weekly.sql.
const { announceWorld } = await import("../announce/world.mjs");
const { askAdmin, askPlans, SUPABASE_URL, world } = await import("../billing/world.mjs");
const db = await announceWorld();
// The share card the checks give a model as its picture (web/share.png).
const shareCard = (await import("node:fs")).readFileSync(new URL("../../../web/share.png", import.meta.url));
try {
  const w = await world({ billing: "test" });
  const fromWorld = globalThis.fetch;
  const sent = [];
  // The week's sources, as the database answers them; set per run; and
  // what each was asked.
  let sources = {};
  const asked = [];
  globalThis.fetch = async (input, init = {}) => {
    const url = new URL(String(input));
    if (url.origin === "https://api.resend.com") {
      const body = JSON.parse(String(init.body || "{}"));
      sent.push(body);
      return new Response(JSON.stringify(Array.isArray(body) ? { data: body.map((_, at) => ({ id: `re_${sent.length}_${at}` })) }
        : { id: `re_test_${sent.length}` }), { status: 200 });
    }
    const call = /^\/rest\/v1\/rpc\/([a-z0-9_]+)$/.exec(url.pathname);
    if (url.origin === SUPABASE_URL && call && call[1] in sources) {
      asked.push({ name: call[1], body: JSON.parse(String(init.body || "{}")) });
      const answer = sources[call[1]];
      return answer === 404 ? new Response("{}", { status: 404 }) : new Response(JSON.stringify(answer), { status: 200 });
    }
    if (url.origin === SUPABASE_URL && call && !["oc_connect_leaving", "oc_session_of", "session_standing", "admission_snapshot_get",
      "admission_snapshot_put", "cron_noted"].includes(call[1])) {
      try {
        return new Response(JSON.stringify(await db.call(call[1], JSON.parse(String(init.body || "{}")))), { status: 200 });
      } catch (trouble) {
        const missing = /does not exist/.test(String(trouble.message));
        return new Response(JSON.stringify({ message: String(trouble.message) }), { status: missing ? 404 : 400 });
      }
    }
    if (url.origin === SUPABASE_URL && call?.[1] === "cron_noted") return new Response("null", { status: 200 });
    // A model's picture in storage: its own, the share card a check gave it, or none.
    const picture = /^\/storage\/v1\/object\/shared-models\/([A-Za-z0-9]+)\.png$/.exec(url.pathname);
    if (url.origin === SUPABASE_URL && picture) {
      const kind = (sources.pictures || {})[picture[1]];
      return kind === "own" ? new Response(Buffer.alloc(40000, `its own picture, ${picture[1]}`), { status: 200 })
        : kind === "flat" ? new Response(Buffer.alloc(300, 7), { status: 200 })
          : kind === "stand-in" ? new Response(shareCard, { status: 200 }) : new Response("{}", { status: 400 });
    }
    if (url.origin === SUPABASE_URL && /^\/rest\/v1\/shared_models$/.test(url.pathname)) {
      const id = (url.searchParams.get("id") || "").replace(/^eq\./, "");
      const card = (sources.cards || {})[id];
      return new Response(JSON.stringify(card ? [{ card }] : []), { status: 200 });
    }
    return fromWorld(input, init);
  };
  process.env.RESEND_API_KEY = "re_stand_in_key_for_this_check";
  const made = (days) => new Date(Date.now() - days * DAY).toISOString();
  const ownerId = await db.user("owner@example.com", { made: made(300) });
  const ticked = await db.user("wk-ticked@resend.dev", { made: made(3) });
  const unticked = await db.user("wk-unticked@resend.dev", { made: made(3) });
  const settings = await db.user("wk-settings@resend.dev", { made: made(90) });
  const real = await db.user("ada@example.com", { made: made(30) });
  const owner = await w.signIn({ sub: ownerId, email: "owner@example.com" });
  const host = "brickworks-weekly-xaxis-projects.vercel.app";
  const as = (who) => ({ host, authorization: `Bearer ${who}` });
  const act = (op, body, who = owner) => askAdmin({ method: "POST", query: { op }, headers: as(who), body });
  const read = (query, who = owner) => askAdmin({ query, headers: as(who) });

  // Before weekly.sql: the audience is refused in words, never a 500.
  const early = await act("announce_keep", { title: "Too soon", body: "x", audience: { kind: "news" } });
  check("sql: before weekly.sql, a draft to those who asked for news is refused in words", early.status === 503
    && /supabase\/weekly\.sql is not applied/.test(early.json?.error || ""), early);

  const { readFileSync } = await import("node:fs");
  const weeklySql = readFileSync(new URL("../../../supabase/weekly.sql", import.meta.url), "utf8");
  await db.q(weeklySql);

  // The box at sign-up, as the site and the app send it once the age answer
  // lets them in (api/people.js op=news); Settings' choice the same row.
  const { default: people } = await import("../../../api/people.js");
  const { Readable } = await import("node:stream");
  const choose = async (sub, email, news) => {
    const token = await w.signIn({ sub, email });
    let status = 0;
    let json = null;
    const response = { setHeader: () => response, status: (s) => { status = s; return response; }, json: (b) => { json = b; return response; },
      end: () => response };
    await people(Object.assign(Readable.from([]), { method: "POST", query: { op: "news" }, headers: { host, authorization: `Bearer ${token}` },
      body: { news } }), response);
    return { status, json };
  };
  const tick = await choose(ticked, "wk-ticked@resend.dev", true);
  const fromSettings = await choose(settings, "wk-settings@resend.dev", true);
  check("audience: the box ticked keeps news, as Settings does", tick.status === 200 && tick.json?.news === true
    && fromSettings.json?.news === true, [tick, fromSettings]);
  await db.q("insert into public.news_mail (account, news) values ($1, true)", [real]);
  const audience = (await db.q("select a::text as id from public.announce_audience('{\"kind\":\"news\"}', true) a")).map((one) => one.id).sort();
  check("audience: one who ticked the box is in it, one who did not is not; Settings' choice too; only the checks' pool here",
    audience.join() === [ticked, settings].sort().join(), { audience, ticked, unticked, settings });
  const counted = await db.call("announce_count", { p_audience: { kind: "news" }, p_test: true });
  check("audience: counted as the desk counts it", Number(counted.count) === 2, counted);
  const refused = async (kind) => {
    try {
      await db.q("insert into public.announcements (test, title, audience, made_by) values (true, 'x', $1, 'o')", [JSON.stringify({ kind })]);
      return false;
    } catch {
      return true;
    }
  };
  check("sql: the check takes news, still refuses a kind nobody knows", !(await refused("news")) && await refused("nobody")
    && !(await refused("everyone")));

  // The Monday draft: the cron's, with CRON_SECRET, from the week's sources.
  const recent = ago(2, Date.now());
  const old = ago(20, Date.now());
  const row = (id, name, listed, extra = {}) => ({ id, name, listed_at: listed, has_image: true, parts: 300, by: { handle: "dee", name: "Dee" },
    updated_at: listed, ...extra });
  sources = {
    gallery_models: [row("WeekModel5", "Stand-in shed", recent), row("WeekModel1", "Harbour crane", recent),
      row("WeekModel2", "Tram stop", recent, { has_image: false }), row("WeekModel3", "Old mill", old),
      row("WeekModel4", "Lighthouse", recent, { wip: true }), row("WeekModel6", "Probe square", recent)],
    pictures: { WeekModel1: "own", WeekModel3: "own", WeekModel4: "own", WeekModel5: "stand-in", WeekModel6: "flat" },
    challenge_settle_due: null,
    challenge_shown: { id: 4, title: "Small houses", brief: "Build a house.", starts_on: ago(10, Date.now()).slice(0, 10),
      ends_on: new Date(Date.now() + 12 * DAY).toISOString().slice(0, 10), test: true },
    challenge_page: { id: 4, title: "Small houses", entries: [{ model: "a", at: recent }, { model: "b", at: old }, { model: "c", at: recent }] },
    talk2_list: { threads: [{ id: 12, title: "Joining plates", replies: 3 }, { id: 13, title: "Nobody answered", replies: 0 }] },
    cards: { WeekModel1: { id: "WeekModel1", name: "Harbour crane", parts: 300, has_image: true, by: { handle: "dee", name: "Dee" } } },
  };
  const unasked = await askPlans({ query: { op: "weekly_draft" }, headers: { host } });
  check("cron: only the cron may draft", unasked.status === 401, unasked);
  const cron = { host, authorization: `Bearer ${process.env.CRON_SECRET}`, "user-agent": "vercel-cron/1.0" };
  const first = await askPlans({ query: { op: "weekly_draft" }, headers: cron });
  const id = first.json?.id;
  const kept = id ? await db.call("announce_one", { p_id: id, p_test: true }) : null;
  const models = (kept?.mail?.blocks || []).filter((one) => one.type === "model");
  check("cron: the week drafted: only a build listed this week with its own drawn picture shown, never the share card a check gave one, "
    + "a flat fill, one with none, nor one still being built; the other three counted on the button",
    first.status === 200 && first.json.outcome === "made" && first.json.week?.builds === 1 && first.json.week?.builds_total === 4
    && models.length === 1 && models[0].name === "Harbour crane" && models[0].by === "dee"
    && kept.mail.blocks.some((one) => one.type === "button" && one.label === "See every new build, and 3 more"), first.json);
  check("cron: a draft to those who asked for news, by the week's name, sending nothing",
    kept?.status === "draft" && kept.audience?.kind === "news" && kept.made_by === `This week's draft, ${mondayOf(Date.now())}`
    && kept.sent_at === null && sent.length === 0, kept);
  const words = JSON.stringify(kept?.mail || {});
  check("cron: the challenge's entries (two of them this week) and Talk's busiest, the answered ones only",
    /3 entries\*\* so far, 2 of them this week/.test(words) && /Joining plates\]\(\/talk\/t\/12\): 3 replies/.test(words)
    && !/Nobody answered/.test(words), words.slice(0, 1500));
  const again = await askPlans({ query: { op: "weekly_draft" }, headers: cron });
  check("cron: run again the same week, it finds its draft and makes none", again.json?.outcome === "had" && again.json.id === id
    && (await db.q("select count(*)::int as n from public.announcements where made_by like 'This week''s draft,%'"))[0].n === 1, again.json);
  sources = { gallery_models: [], challenge_settle_due: null, challenge_shown: null, talk2_list: { threads: [] }, cards: {} };
  const { weeklyDraft } = await import("../../../api/_weekly.js");
  const quiet = await weeklyDraft({ headers: { host }, query: {} }, Date.now() + 7 * DAY);
  check("cron: a quiet week drafts nothing and says so", quiet.outcome === "quiet", quiet);
  const shown = { id: 4, title: "Small houses", brief: "Build a house.", starts_on: ago(10, Date.now()).slice(0, 10),
    ends_on: new Date(Date.now() + 30 * DAY).toISOString().slice(0, 10), test: true };
  sources = { gallery_models: 404, challenge_settle_due: null, challenge_shown: shown, challenge_page: { id: 4, entries: [] },
    talk2_list: { threads: [{ id: 21, title: "Still talking", replies: 2 }] }, cards: {} };
  const partly = await weeklyDraft({ headers: { host }, query: {} }, Date.now() + 14 * DAY);
  check("cron: a part the database cannot answer is left out and named; the rest still drafts", partly.outcome === "made"
    && partly.missing?.length === 1 && /^builds: /.test(partly.missing[0]), partly);

  // The production draft (brickworks.diy, the live pool): every source asked
  // of the live pool only, nothing written to any source (no challenge
  // counted), and a thread or challenge marked test dropped even were a
  // source to return one. tools/weekly_live_check.mjs holds the same
  // against the live database itself.
  asked.length = 0;
  sources = { gallery_models: [row("WeekModel1", "Harbour crane", recent)], pictures: { WeekModel1: "own" },
    challenge_shown: { ...shown, title: "A test challenge", test: true }, challenge_page: { id: 4, entries: [] },
    talk2_list: { threads: [{ id: 31, title: "A test thread", replies: 4, test: true }, { id: 32, title: "Real talk", replies: 2, test: false }] },
    cards: { WeekModel1: { id: "WeekModel1", name: "Harbour crane", parts: 300, has_image: true, by: { handle: "dee", name: "Dee" } } } };
  const live = await askPlans({ query: { op: "weekly_draft" }, headers: { ...cron, host: "brickworks.diy" } });
  const liveRow = live.json?.id ? await db.call("announce_one", { p_id: live.json.id, p_test: false }) : null;
  const liveWords = JSON.stringify(liveRow?.mail || {}) + String(liveRow?.body || "");
  const askedOf = (name) => asked.filter((one) => one.name === name).map((one) => one.body);
  check("live: the production draft asks the live pool only (no test models, threads or challenges), writes to no source, "
    + "and drops a test thread or challenge even were one returned",
    live.status === 200 && live.json?.outcome === "made" && liveRow?.test === false
    && askedOf("gallery_models").length === 1 && askedOf("gallery_models").every((b) => !b.query?.tests)
    && askedOf("talk2_list").every((b) => b.p_tests === false) && askedOf("challenge_shown").every((b) => b.tests === false)
    && !asked.some((one) => /settle/.test(one.name)) && !/test thread|test challenge/i.test(liveWords) && /Real talk/.test(liveWords)
    && /Harbour crane/.test(liveWords), { live: live.json, asked, words: liveWords.slice(0, 600) });
  // The same sources in the checks' own pool keep the test thread and the
  // test challenge: the live pool's drop is what takes them out, so a draft
  // read in the live pool that held one would fail the check above.
  const { weekOf } = await import("../../../api/_weekly.js");
  const pool = await weekOf(true, Date.now(), "https://brickworks.diy");
  check("live: the checks' pool, asked of the same sources, keeps the test thread and challenge the live pool drops",
    pool.threads.some((one) => one.title === "A test thread") && pool.challenge?.title === "A test challenge", pool);

  // The owner's desk shows it with the rest; the press sends it to those who asked, and nobody else.
  sources = { cards: { WeekModel1: { id: "WeekModel1", name: "Harbour crane", parts: 300, has_image: true, by: { handle: "dee", name: "Dee" } } } };
  const desk = await read({ op: "announce" });
  const listed = desk.json?.announcements?.find((one) => Number(one.id) === Number(id));
  check("desk: the draft is under Announcements with the others, its hash to press on", listed?.status === "draft"
    && /^[0-9a-f]{64}$/.test(listed.hash || ""), listed);
  const look = await act("announce_mail_view", { title: kept.title, body: kept.body, link: kept.link, mail: kept.mail });
  check("desk: the email drawn as it is sent: the build's card, the challenge, Talk, the unsubscribe",
    look.status === 200 && /Harbour crane/.test(look.json?.html || "") && /Small houses/.test(look.json.html)
    && /Joining plates/.test(look.json.html) && /Unsubscribe/.test(look.json.html), look.json);
  const pressed = await act("announce_send", { id, hash: listed.hash, changed_at: listed.changed_at });
  const recipients = (await db.q("select account::text as a from public.announcement_to where announcement = $1", [id])).map((one) => one.a);
  check("press: Send reaches those who asked for news, the one who did not tick never", pressed.status === 200
    && pressed.json.outcome === "sent" && [...recipients].sort().join() === [ticked, settings].sort().join() && !recipients.includes(unticked),
  { pressed: pressed.json, recipients });
  check("press: the checks' pool is never mailed", sent.length === 0, sent.length);

  // Applying the file again changes nothing.
  let twice = true;
  try {
    await db.q(weeklySql);
  } catch (trouble) {
    twice = String(trouble.message);
  }
  check("sql: applying weekly.sql again changes nothing", twice === true, twice);
  void WEEK_BUILDS;
} catch (trouble) {
  check("the check ran to its end", false, String(trouble?.stack || trouble).slice(0, 1500));
} finally {
  await db.stop();
}
console.log(JSON.stringify({ checks }));
process.exit(0);
