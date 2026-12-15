// The studio's crashes, told by the page that saw them (nullfn, 2026-12-12;
// supabase/app_crashes.sql says how they are kept).
//
// When the engine traps ("RuntimeError: null function" and the like), the
// page (src/boot/shell.html, brickworksCrash) sends once what it knows: the
// error, its wasm stack, the engine's last printed lines, the build, the
// browser and its GPU, the page's path and whether the studio was still
// starting. The owner's crash on rel-m463 lived only in their console; this
// is how the next one reaches /admin. Nothing a person made, named or typed
// is kept: the page leaves models, names, addresses and tokens out, and this
// file takes out again anything that looks like one (plain), whatever sent it.
//
// Routes (ops of existing API files: Vercel's plan stops at 12 functions):
//
//   POST /api/plans?op=crash   {message, stack, lines: [text], build, agent,
//                              gpu, page, stage, details}: 200 {id}; 422 with
//                              no message; 429 past the rate (3 an hour from
//                              one place, 300 a day); 503 before the SQL
//   GET  /api/admin?op=crashes[&tests=1][&limit=N]   the owner's list
//                              (api/admin.js gates it), newest first
//
// Swept by the beta's daily cron (api/_beta.js): 90 days, a check's a day.
import { db, dbConfigured } from "./_db.js";

export const MOST = Object.freeze({ message: 300, stack: 6000, line: 200, lines: 40, agent: 300, gpu: 200, page: 100,
  details: 12, detail: 120 });

/// [text] with what could be a person's taken out: an email address, a
/// token (a JWT, a long run of key characters), an address's query and
/// fragment, words in quotes (a model's or a part's name, as the app's
/// lines quote them), and the owner's name in a home folder's path
/// (/home/NAME, /Users/NAME, C:\Users\NAME), which the desktop app's
/// backtraces carry (src/net/crash_report.gd takes them out first).
/// Control characters go too.
export function plain(text) {
  return String(text ?? "")
    .replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, " ")
    .replace(/((?:^|[\s"'(=:[])(?:\/var\/home|\/home|\/Users|\/usr\/home|\/run\/media|\/media)\/)[^\/\\\s"':)]+|([A-Za-z]:[\\\/](?:Users|Documents and Settings)[\\\/])[^\\\/"':)\n]+/g, "$1$2<user>")
    .replace(/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/g, "<email>")
    .replace(/\beyJ[A-Za-z0-9_-]{8,}(?:\.[A-Za-z0-9_-]+){0,2}/g, "<token>")
    .replace(/(https?:\/\/[^\s?#"')]+)[?#][^\s"')]*/g, "$1")
    .replace(/\b[A-Za-z0-9_-]{32,}\b/g, (run) => (/^[0-9a-f]{40}$/.test(run) ? run : "<token>"))
    .replace(/“[^”\n]{0,200}”|"[^"\n]{0,200}"|«[^»\n]{0,200}»|„[^“\n]{0,200}“/g, "\"…\"");
}

const cut = (text, most) => plain(text).slice(0, most);

/// What a POST of a crash asks, checked at the edge: the row to keep, or
/// null when it says nothing (no message).
export function crashOf(body) {
  if (!body || typeof body !== "object") return null;
  const message = cut(body.message, MOST.message).trim();
  if (!message) return null;
  const lines = (Array.isArray(body.lines) ? body.lines : String(body.lines ?? "").split("\n"))
    .slice(-MOST.lines).map((line) => cut(line, MOST.line)).join("\n");
  const details = {};
  if (body.details && typeof body.details === "object" && !Array.isArray(body.details)) {
    for (const [name, value] of Object.entries(body.details).slice(0, MOST.details)) {
      if (!/^[a-z_]{1,30}$/.test(name)) continue;
      if (typeof value === "number" && Number.isFinite(value)) details[name] = value;
      else if (typeof value === "boolean") details[name] = value;
      else if (typeof value === "string") details[name] = cut(value, MOST.detail);
    }
  }
  const build = String(body.build ?? "").toLowerCase();
  const agent = cut(body.agent, MOST.agent);
  return {
    build: /^[0-9a-f]{0,40}$/.test(build) ? build : "",
    message,
    stack: cut(body.stack, MOST.stack),
    lines: lines.slice(-8000),
    agent,
    gpu: cut(body.gpu, MOST.gpu),
    // The path alone: an address's query names what it opened.
    page: String(body.page ?? "").split(/[?#]/)[0].replace(/[^A-Za-z0-9/_.-]/g, "").slice(0, MOST.page),
    stage: ["starting", "up"].includes(body.stage) ? body.stage : "",
    details,
    // A driven browser (a check) says so, and so does headless Chromium.
    test: body.test === true || /HeadlessChrome/.test(agent),
  };
}

const say = (response, status, error) => response.status(status).json({ error });
const notYet = (trouble) => /: 404$/.test(String(trouble?.message || ""));

function bodyOf(request) {
  if (typeof request.body !== "string") return request.body || {};
  try {
    return JSON.parse(request.body);
  } catch {
    return {};
  }
}

/// POST /api/plans?op=crash. [place]: where it came from, as a key only
/// this server can make (api/plans.js placeOf), never the address.
export async function crashRoute(request, response, place) {
  response.setHeader("Cache-Control", "no-store");
  if (request.method !== "POST") return say(response, 405, "POST a crash");
  if (!dbConfigured()) return say(response, 503, "Not kept here.");
  const crash = crashOf(bodyOf(request));
  if (!crash) return say(response, 422, "A crash says what it was (message).");
  try {
    const kept = await db("rpc/app_crash_send", { method: "POST", body: { p_place: place || "nowhere",
      p_test: crash.test, p_build: crash.build, p_message: crash.message, p_stack: crash.stack, p_lines: crash.lines,
      p_agent: crash.agent, p_gpu: crash.gpu, p_page: crash.page, p_stage: crash.stage, p_details: crash.details } });
    if (kept?.refused === "busy") return say(response, 429, "That is a lot of crashes from here in an hour.");
    const id = Number(kept?.id);
    if (!Number.isSafeInteger(id)) throw new Error("app_crash_send said no id");
    return response.status(200).json({ id });
  } catch (trouble) {
    console.error(`crash: ${String(trouble?.message || trouble).slice(0, 160)}`);
    if (notYet(trouble)) return say(response, 503, "Not kept here yet.");
    return say(response, 503, "Not kept just now.");
  }
}

/// GET /api/admin?op=crashes[&tests=1][&limit=N] (api/admin.js, after its
/// owner check): {crashes}, newest first.
export async function crashList(request, response) {
  response.setHeader("Cache-Control", "no-store");
  const query = request.query || {};
  const limit = Math.max(1, Math.min(200, Number.parseInt(String(query.limit || "50"), 10) || 50));
  try {
    const crashes = await db("rpc/app_crashes_list", { method: "POST",
      body: { p_tests: String(query.tests || "") === "1", p_limit: limit } });
    return response.status(200).json({ crashes: Array.isArray(crashes) ? crashes : [] });
  } catch (trouble) {
    if (notYet(trouble)) return response.status(200).json({ crashes: [], said: "app_crashes.sql is not applied here" });
    throw trouble;
  }
}

/// The daily sweep (api/_beta.js): how many went.
export async function sweepCrashes() {
  return Number(await db("rpc/app_crashes_sweep", { method: "POST", body: {} })) || 0;
}
