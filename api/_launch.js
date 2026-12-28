// What a full launch of Brickworks needs, every step in one list: the console's
// Launch section (/admin#launch, api/_console_launch.js) and the lead's
// terminal (tools/launch_status.py) both draw this board, so an item's words
// change in one place, here. Pure: no read, and no import but the challenge
// plan's words (api/_prompt_plan.js PROPOSALS). Each item's status is
// worked out from what is given (launchBoard's state), never set by hand:
//
//   env       {names: {NAME: true | false}, how, at}: which variables the site
//             has, by name only (the console: this deployment's own; the
//             terminal: Vercel's list as the release train last wrote it)
//   billing   "off" | "test" | "live": plans' mode (api/_billing.js)
//   releases  web/releases.json: which systems the download page offers
//   live      the live web release (site_releases): {tag, sha, title, live_at}
//   counts    launch_counts() (supabase/launch.sql)
//   facts     launch_facts: what the box knows (tools/launch_facts.py)
//   notes     launch_notes: the owner's notes and choices, newest first
//   site      {terms, privacy, license}: the deployment's own files
//   challenges {weeks, months}: the live quick builds (prompt_list) and
//             monthly challenges (challenge_list), each {id, title, brief,
//             starts_on, ends_on, ended_at}, the checks' own left out
//
// A part that could not be read is null, and an item that needs it says
// "Not known" and why, never a guess.

import { PROPOSALS } from "./_prompt_plan.js";

/// Each status, its words and its look (a site.css pill).
export const STATES = {
  done: { said: "Done", pill: "good" },
  lead: { said: "In progress (the lead)", pill: "wip" },
  you: { said: "Waiting on you", pill: "new" },
  todo: { said: "Not started", pill: "" },
  parked: { said: "Parked (your call)", pill: "finished" },
  unknown: { said: "Not known", pill: "" },
};

export const AREAS = [
  { id: "web", title: "Web app" },
  { id: "desktop", title: "Desktop downloads" },
  { id: "signin", title: "Sign-in" },
  { id: "payments", title: "Payments" },
  { id: "legal", title: "Legal" },
  { id: "ops", title: "Operations" },
  { id: "launch", title: "Launch day" },
];

/// The general note to the lead, at the top of the board: not an item.
export const GENERAL = "general";
/// "I've done my part", on an owner's step.
export const DONE_MARK = "done";

const VERCEL_ENV = "https://vercel.com/xaxis-projects/brickworks/settings/environment-variables";
const VERCEL_BILLING = "https://vercel.com/teams/xaxis-projects/settings/billing";
const DOC = (name) => `https://github.com/Xaxis/brickworks/blob/main/docs/${name}`;
/// A doc a fact names ("docs/LAUNCH_DAY.md"), on GitHub's main; [fallback] when it names none we know.
const DOC_OF = (path, fallback) => (/^docs\/[A-Z][A-Z0-9_]*\.md$/.test(String(path || "")) ? DOC(String(path).slice(5)) : DOC(fallback));
const APPLE = ["APPLE_SIGN_P12", "APPLE_SIGN_P12_PASSWORD", "APPLE_NOTARY_KEY", "APPLE_NOTARY_KEY_ID", "APPLE_NOTARY_ISSUER"];
const AZURE = ["AZURE_TENANT_ID", "AZURE_CLIENT_ID", "AZURE_CLIENT_SECRET", "AZURE_SIGNING_ENDPOINT", "AZURE_SIGNING_ACCOUNT",
  "AZURE_SIGNING_PROFILE"];
/// The signing names tools/launch_facts.py looks for in the box's .env.
export const SIGNING_NAMES = [...APPLE, ...AZURE, "WINDOWS_SIGN_COMMAND"];
const SYSTEMS = { linux: "Linux", macos: "macOS", windows: "Windows" };
const DAY = 864e5;

// ---------------------------------------------------------------------------
// What each item reads, as helpers over the state.

const tagNumber = (tag) => Number((/^rel-m(\d+)/.exec(String(tag || "")) || [])[1]) || 0;
/// A time as ISO; a calendar day ("2026-12-19", a release's) kept as that day.
const when = (iso) => (/^\d{4}-\d{2}-\d{2}$/.test(String(iso || "")) ? String(iso)
  : iso && Number.isFinite(Date.parse(iso)) ? new Date(iso).toISOString() : null);
const short = (iso) => (when(iso) ? `${when(iso).slice(0, 10)} ${when(iso).slice(11, 16)}Z` : "");
const plural = (n, one, many) => `${Number(n).toLocaleString("en")} ${n === 1 ? one : many}`;

/// The variables [names], all of them here (true), some missing (false), or not known (null).
function envHas(s, names) {
  if (!s.env?.names) return null;
  return names.every((name) => s.env.names[name] === true);
}

function envHow(s) {
  return s.env ? s.env.how : "the site's variables (not read)";
}

/// What releases.json offers: {offered: Set, latest: {system: {version, date}}} or null.
function releasesOf(s) {
  const r = s.releases;
  if (!r || !Array.isArray(r.releases)) return null;
  const offered = new Set(Array.isArray(r.offered) ? r.offered : []);
  const latest = {};
  for (const release of r.releases) {
    for (const file of release.files || []) {
      const system = file.os === "mac" ? "macos" : file.os;
      if (!SYSTEMS[system] || latest[system]) continue;
      latest[system] = { version: release.version, date: release.date };
    }
  }
  return { offered, latest, newest: r.latest || r.releases[0]?.version || null,
    date: r.releases.find((one) => one.version === r.latest)?.date || r.releases[0]?.date || null };
}

const fact = (s, key) => (s.facts && s.facts[key] ? s.facts[key] : null);

/// The box's signing names: {present: Set, at} or null.
function signingOf(s) {
  const f = fact(s, "signing.keys");
  if (!f) return null;
  return { present: new Set(Array.isArray(f.value?.present) ? f.value.present : []), at: f.at };
}

/// An item's notes: its newest choice of [choices], and its newest "I've done my part".
function notesOf(s, item, choices = []) {
  const mine = (s.notes || []).filter((one) => one.item === item);
  const chose = mine.find((one) => one.choice && choices.includes(one.choice)) || null;
  const mark = mine.find((one) => one.choice === DONE_MARK) || null;
  return { chose: chose?.choice ?? null, chose_at: chose?.at ?? null, done_at: mark?.at ?? null };
}

/// The last day ("2027-02-21") of the unbroken run of [rows] ({starts_on, ends_on, ended_at}) that is open on
/// [now]'s day or begins within the next 7 days, or null when none is. One the owner ended early counts no more.
/// Pure; tools/challenges/plan_set.py covered_through says the same of a plan.
export function coveredThrough(rows, now) {
  const dayOf = (iso) => Date.parse(`${String(iso).slice(0, 10)}T00:00:00Z`);
  const spans = (rows || []).filter((one) => one && !one.ended_at && one.starts_on && one.ends_on)
    .map((one) => [dayOf(one.starts_on), dayOf(one.ends_on)]).filter(([a, b]) => Number.isFinite(a) && Number.isFinite(b));
  const today = dayOf(String(now).slice(0, 10));
  let at = null;
  for (let k = 0; k <= 7 && at === null; k += 1) {
    const d = today + k * DAY;
    if (spans.some(([a, b]) => a <= d && d <= b)) at = d;
  }
  if (at === null) return null;
  for (;;) {
    const reach = Math.max(...spans.filter(([a, b]) => a <= at && at <= b).map(([, b]) => b));
    if (!Number.isFinite(reach)) return new Date(at - DAY).toISOString().slice(0, 10);
    at = reach + DAY;
  }
}

/// A day as the board says it: "21 February 2027".
const sayDay = (iso) => new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" })
  .format(new Date(`${iso}T00:00:00Z`));

/// Whether [kind] ("weeks" or "months") is set for the week ahead: done while it runs unbroken at least 7 days
/// from now, the lead's when none is open or begins within 7 days, or the run ends sooner.
function aheadRead(s, kind, { none, short, done, how }) {
  const rows = s.challenges?.[kind];
  if (!Array.isArray(rows)) return status("unknown", "They could not be read.", how);
  const through = coveredThrough(rows, s.now);
  if (!through) return status("lead", none, how);
  const left = Math.round((Date.parse(`${through}T00:00:00Z`) - Date.parse(`${String(s.now).slice(0, 10)}T00:00:00Z`)) / DAY);
  if (left < 7) return status("lead", short(sayDay(through)), how);
  return status("done", done(sayDay(through)), how);
}

/// An item's status; [links], when what it read names a page to open (the lead's draft), go beside the item's own.
const status = (state, next, how, at = null, links = null) => ({ state, next, how, at: when(at), ...(links ? { links } : {}) });

// ---------------------------------------------------------------------------
// The items. Each: id, area, title, why (one line on why it matters for a
// launch), owner (an owner's step: "I've done my part"), choices (the
// owner's decision, when it is theirs), steps (an owner's, with links) and
// values (what to paste: never a secret), and read(s, n) its status from the
// state and its own notes (notesOf).

function signingItem({ id, system, title, why, names, alt, steps, values, doc }) {
  return {
    id, area: "desktop", title, why, owner: true,
    choices: [{ id: "wait", said: "Wait for signing" }, { id: "unsigned", said: `Offer it unsigned, with the ${system === "macos" ? "Open Anyway" : "Run anyway"} steps` }],
    steps, values, links: [{ href: doc, said: "docs/SIGNING.md" }],
    read(s, n) {
      const keys = signingOf(s);
      const has = keys && (names.every((name) => keys.present.has(name)) || (alt && keys.present.has(alt)));
      if (has) return status("done", `The keys are in the box's .env: the next build of ${SYSTEMS[system]} is signed.`, "the box's .env, by name (tools/launch_facts.py)", keys.at);
      if (n.chose === "unsigned") return status("parked", `You chose to offer ${SYSTEMS[system]} unsigned: its build item is the lead's.`, "your choice", n.chose_at);
      if (n.done_at && (!keys || Date.parse(n.done_at) > Date.parse(keys.at))) {
        return status("lead", "You said it is done: the lead reads the box's .env again (tools/launch_facts.py) and builds signed.", "your word", n.done_at);
      }
      if (!keys) return status("unknown", "The box's facts have not been written yet: the lead runs tools/launch_facts.py.", "launch_facts (nothing written yet)");
      return status("you", `Make the account and put its ${alt ? "six names (or the one command)" : "five names"} in the box's .env: the steps are below.`,
        `the box's .env, by name: ${keys.present.size ? [...keys.present].filter((name) => names.includes(name)).join(", ") || "none of them" : "none of them"}`, keys.at);
    },
  };
}

function buildItem({ id, system, title, signing, names, alt }) {
  return {
    id, area: "desktop", title,
    why: `A ${SYSTEMS[system]} person can install what the download page offers without a warning that reads like danger.`,
    read(s) {
      const r = releasesOf(s);
      if (r?.offered.has(system)) return status("done", `${SYSTEMS[system]} ${r.latest[system]?.version || r.newest} is published.`, "web/releases.json", r.latest[system]?.date || r.date);
      const chose = notesOf(s, signing, ["wait", "unsigned"]);
      const keys = signingOf(s);
      const signed = keys && (names.every((name) => keys.present.has(name)) || (alt && keys.present.has(alt)));
      const build = fact(s, "desktop.builds")?.value?.[system] || null;
      const buildAt = fact(s, "desktop.builds")?.at || null;
      if (signed && build?.signed) {
        return status("lead", `${build.version} is built and signed: the lead runs it on real ${system === "macos" ? "Macs" : "Windows"} (real_systems.sh) and publishes.`,
          "the box's newest build (tools/launch_facts.py)", buildAt);
      }
      if (signed) return status("lead", "The keys are here: the lead builds a signed release (desktop.sh), runs it on real machines (real_systems.sh), then publishes.", "the box's .env, by name", keys.at);
      if (chose.chose === "unsigned") return status("lead", `The lead publishes ${SYSTEMS[system]} unsigned, with the steps past the warning on /download.`, "your choice", chose.chose_at);
      return status("todo", `Waits on signing (above). Built and checked every week meanwhile${build ? `: ${build.version}, ${build.verdict || "built"}` : ""}.`,
        build ? "the box's newest build (tools/launch_facts.py)" : "web/releases.json", build ? buildAt : null);
    },
  };
}

export const ITEMS = [
  // --- The web app -----------------------------------------------------------
  {
    id: "studio_returning", area: "web", title: "The studio starts for a returning builder",
    why: "A returning builder with a custom part met a studio that would not start: a launch brings back many at once.",
    since: "rel-m528",
    read(s) {
      if (!s.live) return status("unknown", "The live release could not be read.", "site_releases");
      const live = `${s.live.tag} (${s.live.sha}) live since ${short(s.live.live_at)}`;
      return tagNumber(s.live.tag) >= 528 ? status("done", "Live since rel-m528.", `the live release: ${live}`, s.live.live_at)
        : status("lead", "rel-m528 carries the fix: the lead ships it.", `the live release: ${live}`, s.live.live_at);
    },
  },
  {
    id: "start_says_why", area: "web", title: "A start that fails says why",
    why: "When the studio cannot start, the person reads which file did not come and can send the report, instead of a blank page.",
    read(s) {
      if (!s.live) return status("unknown", "The live release could not be read.", "site_releases");
      const live = `${s.live.tag} (${s.live.sha}) live since ${short(s.live.live_at)}`;
      return tagNumber(s.live.tag) >= 529 ? status("done", "Live since rel-m529.", `the live release: ${live}`, s.live.live_at)
        : status("lead", "rel-m529 carries it: the lead ships it.", `the live release: ${live}`, s.live.live_at);
    },
  },
  {
    id: "crash_reports", area: "web", title: "Crash reports arrive",
    why: "A crash on someone's own computer is how we hear of what the checks missed.",
    read(s) {
      const c = s.counts;
      if (!c || c.crashes_week === null || c.crashes_week === undefined) return status("unknown", "The crashes could not be counted.", "launch_counts");
      const brave = "Brave sends one only when its person presses Send.";
      if (!c.crash_newest) return status("lead", `No report from a person has arrived yet: the lead sends one from a check to prove the way. ${brave}`, "app_crashes", c.at);
      return status("done", `${plural(c.crashes_week, "report", "reports")} from people this week, the newest ${short(c.crash_newest)}: each in Site. ${brave}`,
        "app_crashes (launch_counts)", c.crash_newest);
    },
  },

  {
    id: "quick_builds_ahead", area: "web", title: "A weekly quick build set for the week ahead",
    why: "The home's week card, the studio's This week, the first build's last line and the Streak all wait on one: "
      + "they went dark from 21 December, when the weeks set one at a time ran out.",
    read(s) {
      const next = "the lead writes the next weeks in api/_prompt_plan.js and sets them with tools/challenges/plan_set.py "
        + "(--dry-run first).";
      return aheadRead(s, "weeks", { how: "prompt_list (the live quick builds)",
        none: `No quick build is open or set to start in the next 7 days: ${next}`,
        short: (day) => `Quick builds are set only through ${day}: ${next}`,
        done: (day) => `Quick builds are set through ${day}.` });
    },
  },
  {
    id: "challenge_ahead", area: "web", title: "A monthly challenge set for the month ahead",
    why: "The challenge page, the home's challenge card and the bell name this month's challenge and the next; with "
      + "none they say nothing is coming.",
    read(s) {
      const next = "the lead sets the next months (/admin's Challenges, a year at a time, or tools/challenges/plan_set.py).";
      return aheadRead(s, "months", { how: "challenge_list (the live monthly challenges)",
        none: `No monthly challenge is open or set to start in the next 7 days: ${next}`,
        short: (day) => `Monthly challenges are set only through ${day}: ${next}`,
        done: (day) => `Monthly challenges are set through ${day}.` });
    },
  },

  // A change to a month the owner set, proposed and never made without their yes (api/_prompt_plan.js PROPOSALS).
  ...PROPOSALS.map((asked) => ({
    id: asked.id, area: "web", title: `${asked.month.title}: one sentence for a first model`,
    why: `No person has entered a monthly challenge yet, and the brief of ${asked.month.title} asks for hinges, turntables and Play. `
      + "One sentence would tell a newcomer that a first car counts. Week 2's quick build, Wheels, already links to it.",
    choices: [{ id: "add", said: "Add the sentence" }, { id: "keep", said: `Keep ${asked.month.title} as it is` }],
    values: [
      { name: "The sentence", value: asked.sentence },
      { name: "What it changes", value: `Challenge ${asked.month.id}'s brief gains that sentence at its end. Its title, days, rules `
        + "and groups stay as they are." },
      { name: "Its brief would read", value: asked.brief },
    ],
    read(s, n) {
      const months = s.challenges?.months;
      const how = "challenge_list (the live monthly challenges)";
      if (!Array.isArray(months)) return status("unknown", "The monthly challenges could not be read.", how);
      const month = months.find((one) => one && String(one.starts_on).slice(0, 10) === asked.month.starts_on
        && one.title === asked.month.title);
      if (!month) return status("parked", `${asked.month.title} is not set as it was: nothing to decide.`, how);
      if (String(month.brief || "").includes(asked.sentence)) return status("done", `The sentence is in the brief of ${asked.month.title}.`, how);
      if (month.ended_at || String(s.now).slice(0, 10) > String(month.ends_on).slice(0, 10)) {
        return status("parked", `${asked.month.title} has ended as it was set.`, how);
      }
      if (n.chose === "keep") return status("parked", `You chose to keep ${asked.month.title} as it is.`, "your choice", n.chose_at);
      if (n.chose === "add") {
        return status("lead", `You said yes: the lead adds “${asked.sentence}” to the end of challenge ${asked.month.id}'s brief, `
          + "and nothing else.", "your choice", n.chose_at);
      }
      return status("you", `Your call: add one sentence to the end of the brief of ${asked.month.title}, “${asked.sentence}” Only the `
        + "brief changes: its title, days, rules and groups stay. Or keep it as it is.", how);
    },
  })),

  // Search Console and Bing Webmaster Tools say what each engine indexed and why it left a page out; both need
  // the owner's own account (searchreach). The release's deploy puts each tag in the home page's head when Vercel's
  // production variables hold its value (tools/release/site_verification.py, tools/site.py with_verification).
  {
    id: "search_verify", area: "web", title: "Search engines: verify brickworks.diy with Google and Bing", owner: true,
    why: "Search Console and Bing Webmaster Tools show what Google and Bing indexed, what they left out and why. "
      + "Both need your own account to prove the site is yours.",
    steps: [
      { said: "Search Console: add a URL-prefix property https://brickworks.diy/, choose the HTML tag, and put its content value "
        + "in Vercel (Production, Sensitive off: it is public) as GOOGLE_SITE_VERIFICATION.", href: "https://search.google.com/search-console" },
      { said: "Bing Webmaster Tools: “Import from Search Console”, or its meta tag's content as BING_SITE_VERIFICATION.",
        href: "https://www.bing.com/webmasters" },
      { said: "After the next release, press Verify. Then submit https://brickworks.diy/sitemap.xml in both, and press I've done my part.",
        href: VERCEL_ENV },
    ],
    values: [
      { name: "Property (URL prefix)", value: "https://brickworks.diy/" },
      { name: "GOOGLE_SITE_VERIFICATION", value: "the HTML tag's content value, in Vercel" },
      { name: "BING_SITE_VERIFICATION", value: "Bing's meta tag content, in Vercel (none needed when Bing imports from Search Console)" },
      { name: "Sitemap", value: "https://brickworks.diy/sitemap.xml" },
    ],
    read(s, n) {
      const google = envHas(s, ["GOOGLE_SITE_VERIFICATION"]);
      const bing = envHas(s, ["BING_SITE_VERIFICATION"]);
      if (google === null) return status("unknown", "The site's variables could not be read.", envHow(s));
      const tags = google && bing ? "Google's and Bing's values are" : google ? "Google's value is" : bing ? "Bing's value is" : "";
      if (google && n.done_at) {
        return status("done", `${tags} in Vercel and you said both are verified and the sitemap is submitted: Search Console and Bing `
          + "Webmaster Tools now say what each indexed.", `${envHow(s)}; your word`, n.done_at);
      }
      if (google) {
        return status("you", `${tags} in Vercel: after the next release its home page carries ${google && bing ? "both tags" : "the tag"}. `
          + `Then press Verify${bing ? " in each" : " (and in Bing, or import from Search Console there)"}, submit `
          + "https://brickworks.diy/sitemap.xml in both, and press I've done my part.", envHow(s), s.env.at);
      }
      if (n.done_at) {
        return status("lead", "You said it is done, and GOOGLE_SITE_VERIFICATION is not in Vercel's production variables: the lead "
          + "looks after the next release (Google may have been verified another way).", `${envHow(s)}; your word`, n.done_at);
      }
      return status("you", `Add https://brickworks.diy/ in Search Console and put its HTML tag's value in Vercel as `
        + `GOOGLE_SITE_VERIFICATION${bing ? " (Bing's value is there already)" : "; Bing can import it from Search Console"}.`,
        envHow(s), s.env.at);
    },
  },

  // --- Desktop ---------------------------------------------------------------
  {
    id: "linux", area: "desktop", title: "Linux: AppImage, .deb and tar.xz",
    why: "The one system the download page offers today; installed copies update themselves from it.",
    read(s) {
      const r = releasesOf(s);
      if (!r) return status("unknown", "web/releases.json could not be read.", "web/releases.json");
      if (!r.offered.has("linux")) return status("lead", "Linux is not offered: the lead publishes the next release for Linux.", "web/releases.json");
      const latest = r.latest.linux || { version: r.newest, date: r.date };
      const age = latest.date ? Math.floor((Date.parse(s.now) - Date.parse(`${latest.date}T00:00:00Z`)) / DAY) : null;
      const live = s.live ? ` The web is at ${s.live.tag}.` : "";
      if (age !== null && age > 14) {
        return status("lead", `${latest.version} is ${age} days old: the lead publishes a newer release so the download keeps up with the web.${live}`, "web/releases.json", latest.date);
      }
      return status("done", `${latest.version} of ${latest.date} is offered.${live} The lead publishes each release when the week's web work has landed.`, "web/releases.json", latest.date);
    },
  },
  {
    id: "desktop_weekly", area: "desktop", title: "Every package built and checked each week",
    why: "Keeps all seven packages working, so macOS and Windows can go out the day signing is in place.",
    read(s) {
      const f = fact(s, "desktop.nightly");
      if (!f) return status("unknown", "The box's facts have not been written yet: the lead runs tools/launch_facts.py.", "launch_facts (nothing written yet)");
      const line = String(f.value?.line || "");
      const ran = Date.parse(f.value?.ran_at || f.at);
      // "0.0.1223 of 78e1f4bb6 78e1f4bb6: READY desk-0.0.1223 in 85 min: ...; build/desktop-nightly/..." said once, without its folder.
      const said = line.replace(/^\S+\s+desktop nightly\s+/, "").replace(/ of (\S+) \1:/, " of $1:").replace(/;\s*build\/desktop-nightly\/\S+$/, "")
        .slice(0, 220);
      if (Number.isFinite(ran) && Date.parse(s.now) - ran > 8 * DAY) {
        return status("lead", `The weekly build has not run since ${short(new Date(ran).toISOString())}: the lead looks at its timer.`, "build/desktop-nightly/status", f.at);
      }
      if (/running since/.test(line)) return status("lead", `Running now: ${said}`, "build/desktop-nightly/status", f.at);
      if (!/NOT READY/.test(line) && /: READY\b/.test(line)) {
        return status("done", `Last: ${said}`, "build/desktop-nightly/status (tools/launch_facts.py)", f.value?.ran_at || f.at);
      }
      return status("lead", `It did not pass: ${said}. The lead fixes what failed.`, "build/desktop-nightly/status (tools/launch_facts.py)", f.value?.ran_at || f.at);
    },
  },
  signingItem({
    id: "mac_signing", system: "macos", title: "macOS: an Apple Developer account and its keys",
    why: "Without a Developer ID a Mac will not open the download until its person finds Open Anyway in System Settings.",
    names: APPLE, doc: DOC("SIGNING.md"),
    steps: [
      { said: "Join the Apple Developer Program ($99 a year).", href: "https://developer.apple.com/programs/enroll/" },
      { said: "Make a Developer ID Application certificate and save it as a .p12 with a password (docs/SIGNING.md, step 2).", href: "https://developer.apple.com/account/resources/certificates" },
      { said: "In App Store Connect: Users and Access, Integrations, Team Keys, +, role Developer. Download the .p8 once; note its Key ID and the Issuer ID.", href: "https://appstoreconnect.apple.com/access/integrations/api" },
      { said: "Put both files on the box (~/.config/brickworks/signing/, mode 600) and the five names in /mnt/Projects/brickworks/.env. Then press I've done my part." },
    ],
    values: APPLE.map((name) => ({ name, value: { APPLE_SIGN_P12: "the .p12 file's path", APPLE_SIGN_P12_PASSWORD: "the password you chose",
      APPLE_NOTARY_KEY: "the .p8 file's path", APPLE_NOTARY_KEY_ID: "the key's ID", APPLE_NOTARY_ISSUER: "the Issuer ID" }[name] })),
  }),
  buildItem({ id: "mac_build", system: "macos", title: "macOS: a signed build, run on real Macs, published", signing: "mac_signing", names: APPLE }),
  signingItem({
    id: "win_signing", system: "windows", title: "Windows: Azure Trusted Signing and its keys",
    why: "Without a signature SmartScreen stops the installer, and the person must press More info, then Run anyway.",
    names: AZURE, alt: "WINDOWS_SIGN_COMMAND", doc: DOC("SIGNING.md"),
    steps: [
      { said: "An Azure subscription, pay as you go.", href: "https://portal.azure.com" },
      { said: "Create a Trusted Signing account, Basic tier ($9.99 a month); note its account name and Account URI." },
      { said: "Verify your identity: Identity validation, New identity, Public. Microsoft answers within a few days." },
      { said: "Create a certificate profile (Public Trust), named brickworks." },
      { said: "Entra ID, App registrations, New registration brickworks-signing: note its client and tenant IDs, make a client secret, and give it the Trusted Signing Certificate Profile Signer role." },
      { said: "Put the six names in /mnt/Projects/brickworks/.env (or WINDOWS_SIGN_COMMAND for a certificate on a token). Then press I've done my part." },
    ],
    values: [...AZURE.map((name) => ({ name, value: { AZURE_TENANT_ID: "the Directory (tenant) ID", AZURE_CLIENT_ID: "the Application (client) ID",
      AZURE_CLIENT_SECRET: "the secret's value", AZURE_SIGNING_ENDPOINT: "the Account URI, e.g. https://eus.codesigning.azure.net/",
      AZURE_SIGNING_ACCOUNT: "the account name", AZURE_SIGNING_PROFILE: "brickworks" }[name] }))],
  }),
  buildItem({ id: "win_build", system: "windows", title: "Windows: a signed build, run on real Windows, published", signing: "win_signing", names: AZURE, alt: "WINDOWS_SIGN_COMMAND" }),
  {
    id: "download_all", area: "desktop", title: "The download page offers every system",
    why: "A visitor on a Mac or a Windows computer is told “coming soon” today.",
    read(s) {
      const r = releasesOf(s);
      if (!r) return status("unknown", "web/releases.json could not be read.", "web/releases.json");
      const offered = Object.keys(SYSTEMS).filter((one) => r.offered.has(one));
      if (offered.length === 3) return status("done", "Linux, macOS and Windows are offered.", "web/releases.json", r.date);
      const missing = Object.keys(SYSTEMS).filter((one) => !r.offered.has(one)).map((one) => SYSTEMS[one]).join(" and ");
      return status("todo", `${offered.length} of 3 offered (${offered.map((one) => SYSTEMS[one]).join(", ") || "none"}): ${missing} follow their builds above.`, "web/releases.json", r.date);
    },
  },

  // --- Sign-in ---------------------------------------------------------------
  ...[["google", "Google", "Google Cloud", "https://console.cloud.google.com/apis/credentials", "GOOGLE"],
    ["github", "GitHub", "GitHub", "https://github.com/settings/applications/new", "GITHUB"]].map(([way, name, where, href, prefix]) => ({
    id: `${way}_sign_in`, area: "signin", title: `Sign in with ${name}`, owner: true,
    why: `People who try to keep a model leave at the emailed code; ${name} is one press. Built, and dark until its keys are in Vercel.`,
    steps: [
      { said: `Make the OAuth ${way === "google" ? "client" : "app"} in your ${where} account: the steps are in Switches, Sign in with Google and GitHub.`, href: "#switches" },
      { said: `Open ${where}.`, href },
      { said: "Put its two keys in Vercel (Production), then redeploy. Then press I've done my part.", href: VERCEL_ENV },
    ],
    values: [
      { name: way === "google" ? "Authorized redirect URI" : "Authorization callback URL", value: `https://brickworks.diy/auth/callback/${way}` },
      { name: `${prefix}_CLIENT_ID`, value: "the client ID, in Vercel" },
      { name: `${prefix}_CLIENT_SECRET`, value: "the client secret, in Vercel" },
    ],
    read(s, n) {
      const keys = envHas(s, [`${prefix}_CLIENT_ID`, `${prefix}_CLIENT_SECRET`]);
      const signups = s.counts?.signups_14d;
      const told = Number.isFinite(signups) ? ` ${plural(signups, "sign-up", "sign-ups")} in 14 days.` : "";
      if (keys === null) return status("unknown", `The site's variables could not be read.${told}`, envHow(s));
      if (keys) return status("done", `Its keys are in Vercel: it is offered wherever Switches has not turned it off.${told}`, envHow(s), s.env.at);
      if (n.done_at) return status("lead", `You said it is done, and the keys are not here yet: the lead looks after the next redeploy.${told}`, `${envHow(s)}; your word`, n.done_at);
      return status("you", `Make the ${name} OAuth ${way === "google" ? "client" : "app"} and put its two keys in Vercel.${told}`, envHow(s), s.env.at);
    },
  })),

  // --- Payments --------------------------------------------------------------
  {
    id: "pro", area: "payments", title: "Pro on sale: $8 a month or $80 a year",
    why: "Unlimited cloud saves and a commercial-use licence; parked by you on 11-05, platform first.",
    choices: [{ id: "parked", said: "Keep it parked" }, { id: "sell", said: "Go on sale at $8 / $80" }],
    links: [{ href: "#plans", said: "Plans" }, { href: DOC("PLANS.md"), said: "docs/PLANS.md" }],
    read(s, n) {
      const mode = s.billing || null;
      const how = mode ? `BRICKWORKS_BILLING here (plans ${mode})` : "BRICKWORKS_BILLING (not read)";
      if (mode === "live") return status("done", "Plans are live: people can buy Pro.", how);
      if (n.chose === "sell") {
        return status("lead", "You chose to sell: the lead lines up counsel's review (Legal) and Admission's live prices, and asks your yes on the exact prices before any goes live.", `${how}; your choice`, n.chose_at);
      }
      return status("parked", "Parked since 11-05. Admission has Free and Pro as drafts and no live price (read 12-23).", n.chose ? `${how}; your choice` : how, n.chose_at);
    },
  },

  // --- Legal -----------------------------------------------------------------
  {
    id: "name_search", area: "legal", title: "A clearance search for the name Brickworks",
    why: "Only a knock-out screen was done (11-03, docs/TRADEMARKS.md decision 2); a launch puts the name in front of everyone.",
    choices: [{ id: "search", said: "Have counsel run a clearance search" }, { id: "screen", said: "Launch on the knock-out screen" }],
    links: [{ href: DOC("TRADEMARKS.md"), said: "docs/TRADEMARKS.md, For counsel" }],
    owner: true,
    read(s, n) {
      if (n.chose === "screen") return status("parked", "You chose to launch on the knock-out screen.", "your choice", n.chose_at);
      if (n.chose === "search" && n.done_at && Date.parse(n.done_at) >= Date.parse(n.chose_at)) return status("done", "You said counsel's search is done: tell the lead what it found in a note.", "your word", n.done_at);
      if (n.chose === "search") return status("you", "Book counsel for a clearance search (US, EU, UK; classes 9, 28, 42), then press I've done my part.", "your choice", n.chose_at);
      return status("you", "Your call: a clearance search before launch, or launch on the screen.", "docs/TRADEMARKS.md");
    },
  },
  {
    id: "commercial_review", area: "legal", title: "Counsel's review before anything paid",
    why: "The LEGO Group's Fair Play covers non-commercial use only (docs/TRADEMARKS.md decision 6): Pro needs it first.",
    owner: true, links: [{ href: DOC("TRADEMARKS.md"), said: "docs/TRADEMARKS.md, For counsel" }],
    read(s, n) {
      if (n.done_at) return status("done", "You said counsel has reviewed it: put what they said in a note.", "your word", n.done_at);
      const pro = notesOf(s, "pro", ["parked", "sell"]);
      if (pro.chose === "sell" || s.billing === "live") return status("you", "Book counsel's review of commercial use (For counsel, questions 6 and 7), then press I've done my part.", "your choice on Pro (sell)", pro.chose_at);
      return status("parked", "Needed only before Pro goes on sale.", "the Pro step (parked)");
    },
  },
  {
    id: "license", area: "legal", title: "A licence for the code",
    why: "Says what people may do with Brickworks' own code and files.",
    read(s) {
      if (!s.site) return status("unknown", "The deployment's files could not be read.", "the deployment's files");
      return s.site.license ? status("done", `LICENSE: “${s.site.license.replace(/\.+$/, "")}”.`, "the deployment's files")
        : status("lead", "No LICENSE: the lead adds one.", "the deployment's files");
    },
  },
  {
    id: "terms_privacy", area: "legal", title: "Terms and privacy, live",
    why: "Anybody who makes an account agrees to the terms; the privacy page says what is kept.",
    read(s) {
      if (!s.site) return status("unknown", "The deployment's files could not be read.", "the deployment's files");
      return s.site.terms && s.site.privacy ? status("done", "/terms and /privacy are on the site.", "the deployment's files")
        : status("lead", `Missing: ${[!s.site.terms && "/terms", !s.site.privacy && "/privacy"].filter(Boolean).join(" and ")}.`, "the deployment's files");
    },
  },

  // --- Operations ------------------------------------------------------------
  {
    id: "cost_guard", area: "ops", title: "Daily cost, and the guard",
    why: "A launch brings traffic; the guard turns on the surge rule past 150k requests or 6 GB an hour, and alerts past $6 a day.",
    read(s) {
      const f = fact(s, "cost.guard");
      if (!f) return status("unknown", "The box's facts have not been written yet: the lead runs tools/launch_facts.py.", "launch_facts (nothing written yet)");
      const v = f.value || {};
      const last = Date.parse(v.last_run || "");
      const day = v.today_usd !== undefined && v.today_usd !== null ? `$${Number(v.today_usd).toFixed(2)} today (Los Angeles ${v.day || "day"}), $${Number(v.cycle_usd || 0).toFixed(2)} this cycle` : "today's cost not read yet";
      const alerts = Number(v.alerts_today) || 0;
      if (!Number.isFinite(last) || Date.parse(s.now) - last > 2 * 3600e3) {
        return status("lead", `${day}. The guard has not run since ${Number.isFinite(last) ? short(v.last_run) : "it was set up"}: the lead looks at its timer.`, "the cost guard's log (tools/launch_facts.py)", f.at);
      }
      if (alerts) return status("lead", `${day}. ${plural(alerts, "alert", "alerts")} today: the lead reads them.`, "the cost guard's log (tools/launch_facts.py)", f.at);
      return status("done", `${day}. The guard runs every 15 minutes.`, "the cost guard's log (tools/launch_facts.py)", f.at);
    },
  },
  {
    // A red the night saw stands out here: on 12-26, 44 probes had gone red on the live app with
    // nobody seeing it, as the summary listed every probe the time left unrun under "failed:" (livereds).
    id: "nightly_reds", area: "ops", title: "Every check and probe each night, and its reds",
    why: "The night runs every browser check and headless probe on what the next release holds: a red there is a fault a person may meet.",
    read(s) {
      const f = fact(s, "checks.nightly");
      const how = "the night's summary (tools/release/nightly.sh status, tools/launch_facts.py)";
      if (!f) return status("unknown", "No night's summary written yet: the lead runs tools/launch_facts.py after tools/release/nightly.sh.", "launch_facts (nothing written yet)");
      let v = f.value || {};
      // A night still running is never the night's result (searchreach: nightly-20261228 under way at 0 of 194 checks
      // read "Checks 0 of 194 passed"): the result is the last night that ended, and the one running is said beside it.
      // A fact written before launch_facts.py knew this holds the running night's counts so far: read as under way.
      let going = v.under_way && Number.isFinite(Date.parse(v.under_way.since)) ? v.under_way : null;
      const head = /^nightly (\S+): .*?, (\d+) minutes, under way\b/.exec(String(v.line || ""));
      if (!going && head && Number.isFinite(Date.parse(v.ran_at || f.at))) {
        going = { tag: head[1], since: new Date(Date.parse(v.ran_at || f.at) - Number(head[2]) * 60e3).toISOString(), line: v.line };
        v = { line: null, under_way: going };
      }
      const since = going ? `${new Date(Date.parse(going.since)).toISOString().slice(11, 16)}Z` : "";
      const running = going ? ` The next is under way since ${since}${Date.parse(s.now) - Date.parse(going.since) > DAY ? ` (${short(going.since)})` : ""}.` : "";
      if (going && Date.parse(s.now) - Date.parse(going.since) > 12 * 3600e3) {
        return status("lead", `The night under way since ${short(going.since)} has not ended in 12 hours: the lead looks at it (nightly.sh status).`, how, going.since);
      }
      if (going && !v.line) return status("lead", `A night is under way since ${since}, and none that ended is read yet.`, how, going.since);
      const ran = Date.parse(v.ran_at || f.at);
      const when = Number.isFinite(ran) ? new Date(ran).toISOString() : f.at;
      if (!v.checks || !v.probes) return status("lead", `The last night's summary says no counts: the lead reads it (nightly.sh status).${running}`, how, when);
      const counts = `Checks ${v.checks.passed} of ${v.checks.of} passed, probes ${v.probes.passed} of ${v.probes.of}`;
      if (!going && Number.isFinite(ran) && Date.parse(s.now) - ran > 2 * DAY) {
        return status("lead", `No night has run since ${short(when)}: the lead looks at its timer. ${counts}.`, how, when);
      }
      const reds = v.checks.failed + v.probes.failed;
      const named = [...(v.failed_probes || []), ...(v.failed_checks || [])].slice(0, 12).join(", ");
      const night = going ? `the last night that ended (${short(when)})` : "last night";
      if (reds) {
        return status("lead", `${plural(reds, "red", "reds")} ${night}: ${named}${reds > 12 ? ` and ${reds - 12} more` : ""}. The lead fixes each. ${counts}.${running}`, how, when);
      }
      const unrun = v.checks.not_run + v.probes.not_run;
      if (unrun * 2 > v.checks.of + v.probes.of) {
        return status("lead", `None red, but ${going ? night : "the night"} reached only ${counts.toLowerCase()}: the lead looks at what held it.${running}`, how, when);
      }
      return status("done", `None red. ${counts}; ${unrun} not run, the next night's first.${running}`, how, when);
    },
  },
  {
    id: "observability", area: "ops", title: "Vercel's Observability Plus",
    why: "Its events were $37.90 of brickworks' $128.56 in the last cycle (the lead's reading of 12-21).",
    owner: true, choices: [{ id: "keep", said: "Keep it" }, { id: "off", said: "Turn it off" }],
    steps: [{ said: "Vercel: Team settings, Billing, Observability Plus.", href: VERCEL_BILLING }],
    read(s, n) {
      if (n.chose === "keep") return status("done", "You chose to keep it.", "your choice", n.chose_at);
      if (n.chose === "off" && n.done_at && Date.parse(n.done_at) >= Date.parse(n.chose_at)) return status("done", "You turned it off.", "your word", n.done_at);
      if (n.chose === "off") return status("you", "Turn it off in Vercel's billing, then press I've done my part.", "your choice", n.chose_at);
      return status("you", "Your call: keep it, or turn it off.", "the lead's reading of the bill");
    },
  },
  {
    id: "budget_pause", area: "ops", title: "Vercel's budget pause",
    why: "The team's $200 budget alerts, and its pause is off: on, it would stop all of the team's ~35 projects, not only Brickworks.",
    owner: true, choices: [{ id: "leave", said: "Leave the pause off" }, { id: "on", said: "Turn the pause on" }],
    steps: [{ said: "Vercel: Team settings, Billing, Spend Management.", href: VERCEL_BILLING }],
    read(s, n) {
      if (n.chose === "leave") return status("done", "You chose to leave the pause off; the guard and the alerts watch the cost.", "your choice", n.chose_at);
      if (n.chose === "on" && n.done_at && Date.parse(n.done_at) >= Date.parse(n.chose_at)) return status("done", "You turned the pause on.", "your word", n.done_at);
      if (n.chose === "on") return status("you", "Turn it on in Spend Management, then press I've done my part.", "your choice", n.chose_at);
      return status("you", "Your call: leave it off, or turn it on.", "the lead's reading of the bill");
    },
  },
  {
    id: "test_data", area: "ops", title: "The checks' leftovers in the live database",
    why: "What the checks made and left: never shown to visitors, but it fills the database and the console's counts.",
    choices: [{ id: "delete", said: "Delete them" }, { id: "keep", said: "Keep them" }],
    read(s, n) {
      const c = s.counts;
      if (!c || c.test_challenges === undefined) return status("unknown", "They could not be counted.", "launch_counts");
      const parts = [
        c.test_challenges !== null && plural(c.test_challenges, "test challenge", "test challenges"),
        c.test_models !== null && `${plural(c.test_models, "test model", "test models")} (${c.test_models_listed} listed)`,
        c.talk_leftovers !== null && plural(c.talk_leftovers, "Talk check profile (tk-…)", "Talk check profiles (tk-…)"),
      ].filter(Boolean);
      const left = (c.test_challenges || 0) + (c.test_models || 0) + (c.talk_leftovers || 0);
      const said = parts.join(", ");
      if (!left) return status("done", "None left.", "launch_counts", c.at);
      if (n.chose === "delete") return status("lead", `${said}: the lead deletes them, each by its own function, and counts again.`, "launch_counts; your choice", c.at);
      if (n.chose === "keep") return status("parked", `${said}: kept, as you chose.`, "launch_counts; your choice", c.at);
      return status("you", `${said}. Delete them, or keep them?`, "launch_counts", c.at);
    },
  },

  // --- Launch day ------------------------------------------------------------
  {
    id: "announce", area: "launch", title: "Where and when Brickworks is announced",
    why: "The launch is the day people hear of it: the right places, on a day the site is ready for them.",
    choices: [{ id: "approve", said: "Post it as drafted" }, { id: "hold", said: "Not yet" }],
    read(s, n) {
      const plan = fact(s, "launch.plan");
      if (!plan) return status("todo", "The lead drafts where (the communities and posts) and when, for your yes. Nothing is posted without it.", "the lead's drafts (none yet)");
      const doc = [{ href: DOC_OF(plan.value?.doc, "LAUNCH_DAY.md"), said: `The draft: ${plan.value?.doc || "docs/LAUNCH_DAY.md"}` }];
      // The draft's own time, not the fact's: launch_facts.py writes the fact again at every run, and a yes
      // given to a draft stands until the draft changes.
      const drafted = Number.isFinite(Date.parse(plan.value?.drafted || "")) ? plan.value.drafted : plan.at;
      const how = `the lead's draft of ${short(drafted)} (tools/launch_facts.py)`;
      if (n.chose === "approve" && Date.parse(n.chose_at) >= Date.parse(drafted)) {
        return status("lead", "You said yes: you post each one on its day, as drafted, and answer the comments; the lead watches the site.", "your choice", n.chose_at, doc);
      }
      const at = plan.value?.at ? ` When: ${plan.value.at}.` : "";
      return status("you", `Read the draft and say yes, or what to change. Where: ${plan.value?.where || "the lead's draft"}.${at}`, how, drafted, doc);
    },
  },
  {
    id: "launch_capacity", area: "launch", title: "The site holds a launch day",
    why: "A launch is the day traffic jumps: what that day costs and what breaks first, measured before it comes.",
    choices: [{ id: "raise", said: "Raise the surge line for the day" }, { id: "keep", said: "Keep it at 6 GB an hour" }],
    read(s, n) {
      const f = fact(s, "launch.capacity");
      if (!f) return status("todo", "The lead measures what a launch day costs and what breaks first, from the cost guard, Vercel and the database.", "the lead's reading (none yet)");
      const v = f.value || {};
      const doc = [{ href: DOC_OF(v.doc, "LAUNCH_DAY.md"), said: `The reading: ${v.doc || "docs/LAUNCH_DAY.md"}, What a launch day costs` }];
      // The reading's own time (the doc's verdict line), for the same reason as the draft's above.
      const read = Number.isFinite(Date.parse(v.read_at || "")) ? v.read_at : f.at;
      const how = `the lead's reading of ${short(read)}`;
      const first = `First to break: ${v.first || "not said"}, at ${v.at || "a number not said"}.`;
      const lead = Array.isArray(v.open_lead) ? v.open_lead : [];
      const yours = Array.isArray(v.open_yours) ? v.open_yours : [];
      const chosen = n.chose && Date.parse(n.chose_at) >= Date.parse(read) ? n.chose : null;
      const chose = chosen ? ` You chose: ${this.choices.find((c) => c.id === chosen)?.said || chosen}.` : "";
      if (yours.length && !chosen) return status("you", `${first} Your call: ${yours.join("; ")}.${lead.length ? ` The lead's: ${lead.join("; ")}.` : ""}`, how, read, doc);
      if (lead.length) return status("lead", `${first} The lead's: ${lead.join("; ")}.${chose}`, how, read, doc);
      return status("done", `${first} Nothing open.${chose}`, how, read, doc);
    },
  },
];

/// Every variable the items read, so a deployment says which it has, by name.
export const ENV_NAMES = ["GOOGLE_CLIENT_ID", "GOOGLE_CLIENT_SECRET", "GITHUB_CLIENT_ID", "GITHUB_CLIENT_SECRET",
  "BRICKWORKS_BILLING", "ADMISSION_KEY", "ADMISSION_READ_TOKEN", "GOOGLE_SITE_VERIFICATION", "BING_SITE_VERIFICATION"];

/// [item]'s choices a note may carry: its own, and "I've done my part" on an owner's step.
export function choicesOf(item) {
  const one = ITEMS.find((it) => it.id === item);
  if (!one) return item === GENERAL ? [] : null;
  return [...(one.choices || []).map((c) => c.id), ...(one.owner ? [DONE_MARK] : [])];
}

/// The board: {done, total, you, lead, areas: [{id, title, items: [...]}], items: [...]}, each item
/// {id, area, title, why, owner, choices, steps, values, links, state, said, pill, next, how, at, notes}.
export function launchBoard(state) {
  const s = { ...state, now: state.now || new Date().toISOString() };
  const items = ITEMS.map((item) => {
    const n = notesOf(s, item.id, (item.choices || []).map((c) => c.id));
    let read;
    try {
      read = item.read(s, n);
    } catch (trouble) {
      read = status("unknown", `It could not be worked out: ${String(trouble?.message || trouble).slice(0, 120)}`, "the board");
    }
    const look = STATES[read.state] || STATES.unknown;
    return {
      id: item.id, area: item.area, title: item.title, why: item.why, owner: Boolean(item.owner),
      choices: item.choices || [], steps: item.steps || [], values: item.values || [], links: [...(item.links || []), ...(read.links || [])],
      state: read.state, said: look.said, pill: look.pill, next: read.next, how: read.how, at: read.at,
      chose: n.chose, done_at: n.done_at,
      notes: (s.notes || []).filter((one) => one.item === item.id),
    };
  });
  const count = (state) => items.filter((one) => one.state === state).length;
  return {
    done: count("done"), total: items.length, you: count("you"), lead: count("lead"), parked: count("parked"),
    todo: count("todo"), unknown: count("unknown"),
    areas: AREAS.map((area) => ({ ...area, items: items.filter((one) => one.area === area.id) })),
    items,
    general: (s.notes || []).filter((one) => one.item === GENERAL),
    live: s.live || null,
    now: s.now,
  };
}
