// api/together.js op=live, its handler as Vercel calls it, against a
// database kept here: five shows open now, each on a model with other
// pictures (both, its page's .png alone, none, one not published, and no
// model at all). Prints one line of JSON (tests/test_live_pictures.py):
// each show's picture, and the reads of shared_models each listing made.
// TOGETHER_API names another api/together.js (the base's, to see it fail).
process.env.SUPABASE_URL = "http://db.test";
process.env.SUPABASE_SECRET_KEY = "secret";

const OWNER = "22222222-2222-4222-8222-222222222222";
const NOW = new Date().toISOString();
const MODELS = {
  Pict0Both1: { has_image: true, has_thumb: true, published: true },
  Pict0Png01: { has_image: true, has_thumb: false, published: true },
  Pict0None1: { has_image: false, has_thumb: false, published: true },
  Pict0Priv1: { has_image: true, has_thumb: true, published: false },
};
const UPDATED = "2026-12-01T00:00:00.000Z";
let shows = [];
const asked = [];

const answer = (value, status = 200, headers = {}) =>
  new Response(value === undefined ? "" : JSON.stringify(value), { status, headers });
globalThis.fetch = async (url, options = {}) => {
  const where = new URL(String(url));
  const table = where.pathname.replace("/rest/v1/", "");
  const q = where.searchParams;
  const listed = (key) => (q.get(key) || "").replace(/^in\.\(|\)$/g, "").split(",");
  if (table === "together_watch") return answer(shows);
  if (table === "together_sessions") return answer(listed("id").map((id) => ({ id, title: `Show ${id}` })));
  if (table === "together_people") {
    return answer(listed("session").map((session) => ({ session, account: OWNER, seen_at: NOW, left_at: null })));
  }
  if (table === "people") return answer([{ account: OWNER, handle: "pic-builder", name: "Pic Builder" }]);
  if (table === "rpc/shown_publicly") return answer(true);
  if (table === "together_watchers") return answer(undefined, 200, { "content-range": "0-0/3" });
  if (table === "shared_models") {
    asked.push(`${where.pathname}${where.search}`);
    const published = q.get("published") === "is.true";
    return answer(listed("id").filter((id) => MODELS[id] && (!published || MODELS[id].published))
      .map((id) => ({ id, has_image: MODELS[id].has_image, has_thumb: MODELS[id].has_thumb, updated_at: UPDATED })));
  }
  return answer(null);
};

const { default: handler } = await import(process.env.TOGETHER_API || "../../../api/together.js");

async function listing() {
  const response = {
    statusCode: 200, body: null, headers: {},
    setHeader(name, value) { this.headers[name.toLowerCase()] = value; return this; },
    status(code) { this.statusCode = code; return this; },
    json(value) { this.body = value; return this; },
    end() { return this; },
  };
  await handler({ method: "GET", query: { op: "live", tests: "1" }, headers: {} }, response);
  return { status: response.statusCode, live: response.body?.live || [] };
}

const show = (n, model) => ({ session: `0000000${n}-0000-4000-8000-00000000000${n}`, watch: `Watch0000Ab${n}`,
  owner: OWNER, title: `Show ${n}`, model, opened_at: NOW, closed_at: null, peak: 0 });
const out = {};
shows = [show(1, "Pict0Both1"), show(2, "Pict0Png01"), show(3, "Pict0None1"), show(4, "Pict0Priv1"), show(5, null)];
const all = await listing();
out.status = all.status;
out.pictures = Object.fromEntries(all.live.map((one) => [one.model || "none", one.picture === undefined ? "absent" : one.picture]));
out.reads = asked.splice(0);
// Shows with no model ask nothing of shared_models.
shows = [show(5, null)];
const bare = await listing();
out.bare = { shows: bare.live.length, reads: asked.splice(0).length };
console.log(JSON.stringify(out));
