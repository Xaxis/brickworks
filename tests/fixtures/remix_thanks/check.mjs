// A remix's thanks line (hostdesk; api/_remix.js, api/share.js, api/_notifications.js),
// for tests/test_remix_thanks.py: the line as it is cleaned, both pages as
// the real api/share.js makes them over the design stand-in (Jo's
// watchtower thanks Robin: tools/web/design_stand_in.mjs remix_thanks), the
// original's maker's notice, and keepThanks / thanksOf against a stub
// database. Prints one JSON object. Nothing leaves the process.
import path from "node:path";
import { fileURLToPath } from "node:url";

delete process.env.PARTS_URL;
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../..");
const out = {};

const { thanksWords, thanksHtml, THANKS_MOST } = await import("../../../api/_remix.js");
out.words = {
  plain: thanksWords("  Thanks to @robin for the arches  "),
  lines: thanksWords("Thanks\nto you"),
  none: thanksWords(null),
  long: thanksWords("x".repeat(THANKS_MOST + 1)),
  most: thanksWords("x".repeat(THANKS_MOST)).words?.length ?? null,
  object: thanksWords({ words: "x" }),
};
out.html = thanksHtml("<b>Thanks</b> & more", "Jo <Lindqvist>");

// Both pages, as the server makes them.
const stand = await import("../../../tools/web/design_stand_in.mjs");
const quiet = console.warn;
console.warn = () => {};
const errorOut = console.error;
console.error = () => {};
for (const [key, page] of [["remix", "/m/DesignRmx1"], ["original", `/m/${stand.MODEL_ID}`]]) {
  const { status, html } = await stand.serverPage(path.join(root, "api"), page);
  out[key] = { status, lines: html.match(/<p class="remix-thanks">.*?<\/p>|<span class="thanks">.*?<\/span>/g) || [] };
}
console.warn = quiet;
console.error = errorOut;

// The original's maker's notice.
const { noticeGroups } = await import("../../../api/_notifications.js");
const read = { rows: [{ kind: "remix", at: "2026-12-12T10:00:00Z", model: "Rem1xAbcd1", of: "Or1ginal01", on: "Or1ginal01",
  name: "Barn, my way", by: { handle: "ada", name: "Ada" }, thanks: "Thanks to @bo for the hayloft" },
{ kind: "remix", at: "2026-12-12T09:00:00Z", model: "Rem1xAbcd2", of: "Or1ginal01", on: "Or1ginal01",
  name: "Barn at night", by: { handle: "cy", name: "Cy" } }], seen_at: null, models: { Or1ginal01: { name: "Barn" } } };
out.notice = (noticeGroups(read, "https://brickworks.diy").groups[0]?.rows || []).map((row) => ({ who: row.who, said: row.said ?? null }));

// keepThanks and thanksOf against a stub PostgREST.
process.env.SUPABASE_URL = "https://stub.supabase.test";
process.env.SUPABASE_SECRET_KEY = "stub";
const asked = [];
let applied = true;
const realFetch = globalThis.fetch;
globalThis.fetch = async (url, init = {}) => {
  const u = new URL(String(url));
  if (u.host !== "stub.supabase.test") return realFetch(url, init);
  asked.push({ method: init.method || "GET", path: u.pathname + u.search, prefer: init.headers?.prefer || null,
    body: init.body ? JSON.parse(init.body) : null });
  if (!applied) return new Response(JSON.stringify({ message: "relation does not exist" }), { status: 404 });
  if ((init.method || "GET") === "GET") return new Response(JSON.stringify([{ model: "Rem1xAbcd1", words: "kept" }]), { status: 200 });
  return new Response("", { status: 201 });
};
const { keepThanks, thanksOf } = await import("../../../api/_remix.js");
out.kept = await keepThanks("Rem1xAbcd1", "Thanks to @bo");
out.kept_empty = await keepThanks("Rem1xAbcd1", "");
out.kept_bad_id = await keepThanks("not-an-id", "x");
out.of = Object.fromEntries(await thanksOf(["Rem1xAbcd1", "bad id"]));
out.asked = asked.map((one) => ({ method: one.method, path: one.path, prefer: one.prefer, body: one.body }));
applied = false;
out.kept_before_sql = await keepThanks("Rem1xAbcd1", "Thanks");
out.of_before_sql = Object.fromEntries(await thanksOf(["Rem1xAbcd1"]));
console.log(JSON.stringify(out));
process.exit(0);
