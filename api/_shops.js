// A builder's own BrickLink keys at work in a browser (buyparts, 12-10;
// beatall's AHEAD #4): the price guide of each lot of a model, asked by the
// app, which BrickLink refuses to answer a page directly (its API sends no
// CORS headers). The desktop app asks BrickLink itself and never comes here.
//
//   POST /api/collection?op=shops   {shop: "bricklink", calls: [{path, auth}]}
//                                   200 {answers: [{status, body}]}, each
//                                   call's answer in the order asked;
//                                   400 {error} for a request of any other
//                                   shape, with nothing sent anywhere.
//
// The app signs each call itself (OAuth 1.0, HMAC-SHA1:
// src/collection/shop_prices.gd), so the consumer secret and the token
// secret never leave the builder's device: what comes here is the header
// BrickLink reads, good for that one call and no other. This forwards it,
// and does nothing else:
//
//   - to one host, BrickLink's API (ORIGIN): no host, port or scheme can be
//     named, only a path, and only the price guide's (PATH), parameters
//     and all, in the order the app signs them;
//   - every value's shape checked before a byte is sent: the path, each
//     part of the header (AUTH), how many calls (CALLS), the body's size;
//   - nothing kept and nothing said: no database, no cache, no log line
//     (tests/test_shops_relay.py runs every route with console watched). A
//     refusal names the shape that was wrong, never what was sent;
//   - BrickLink's answer handed back trimmed to the guide's summary (its
//     price_detail, a line a sale, left out), marked private and never
//     stored by anything between (Cache-Control: private, no-store);
//   - at most SECONDS for a call, the calls of a request at once.
//
// Prices asked with a builder's key are that key-holder's by BrickLink's
// API terms: the app keeps them on the device that asked, keyed by part,
// colour and shop with the day they were asked; nothing here or in the
// database ever holds one, and nobody else is ever shown one.

export const ORIGIN = "https://api.bricklink.com";
export const BASE = "/api/store/v1";
// The most calls one request forwards: the app sends ten a second (its
// pace, ShopPrices.PER_SECOND), one request a second.
export const CALLS = 20;
export const SECONDS = 15;
// The most bytes a request's body may be: twenty calls of a long item
// number and a header each are under 16 KB.
export const MOST_BYTES = 32 * 1024;

// The price guide of one item in one colour, its parameters sorted as
// OAuth signs them: BrickLink's GET /items/{type}/{no}/price.
export const PATH = /^\/items\/(PART|MINIFIG|GEAR)\/[A-Za-z0-9][A-Za-z0-9._-]{0,39}\/price\?color_id=\d{1,4}&currency_code=[A-Z]{3}&guide_type=(sold|stock)&new_or_used=[NU]$/;

// OAuth 1.0's header as the app writes it, each part in its place: the
// consumer key and the token (BrickLink's are 32 letters and digits; any
// of 8 to 64 is taken), HMAC-SHA1, the signature (base64, percent-encoded),
// the time in seconds and a nonce.
export const AUTH = new RegExp("^OAuth realm=\"\", "
  + "oauth_consumer_key=\"[A-Za-z0-9]{8,64}\", "
  + "oauth_token=\"[A-Za-z0-9]{8,64}\", "
  + "oauth_signature_method=\"HMAC-SHA1\", "
  + "oauth_signature=\"[A-Za-z0-9%._~-]{16,96}\", "
  + "oauth_timestamp=\"\\d{9,11}\", "
  + "oauth_nonce=\"[A-Za-z0-9]{8,64}\", "
  + "oauth_version=\"1\\.0\"$");

// What of a guide's answer goes back: its summary, not each sale.
const KEPT = ["item", "new_or_used", "currency_code", "min_price", "max_price", "avg_price", "qty_avg_price",
  "unit_quantity", "total_quantity"];

export class ShopRefusal extends Error {
  constructor(said) {
    super(said);
    this.status = 400;
  }
}

/// The calls of [body] (a request's, parsed) checked, each as the app
/// writes it: [{path, auth}], or a ShopRefusal naming what is wrong.
export function checked(body) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    throw new ShopRefusal("A request to the shops is {shop, calls}.");
  }
  for (const name of Object.keys(body)) {
    if (name !== "shop" && name !== "calls") {
      throw new ShopRefusal("A request to the shops names its shop and its calls, and nothing else.");
    }
  }
  if (body.shop !== "bricklink") throw new ShopRefusal("The only shop asked through here is BrickLink.");
  const calls = body.calls;
  if (!Array.isArray(calls) || calls.length === 0 || calls.length > CALLS) {
    throw new ShopRefusal(`A request holds 1 to ${CALLS} calls.`);
  }
  return calls.map((call, at) => {
    if (!call || typeof call !== "object" || Array.isArray(call)
        || Object.keys(call).some((name) => name !== "path" && name !== "auth")) {
      throw new ShopRefusal(`Call ${at + 1} is not {path, auth}.`);
    }
    if (typeof call.path !== "string" || !PATH.test(call.path)) {
      throw new ShopRefusal(`Call ${at + 1} asks for something other than an item's price guide.`);
    }
    if (typeof call.auth !== "string" || !AUTH.test(call.auth)) {
      throw new ShopRefusal(`Call ${at + 1}'s signature is not the shape BrickLink reads.`);
    }
    return { path: call.path, auth: call.auth };
  });
}

/// One call forwarded: BrickLink's answer, trimmed ({status, body}), or
/// {status: 0, body: null} where none came in time. [fetcher] and [origin]
/// are a test's stand-in; nothing else ever passes them.
async function forward(call, fetcher, origin) {
  try {
    const answer = await fetcher(origin + BASE + call.path, {
      method: "GET",
      headers: { authorization: call.auth, accept: "application/json" },
      redirect: "error",
      signal: AbortSignal.timeout(SECONDS * 1000),
    });
    let body = null;
    try {
      const read = JSON.parse(await answer.text());
      const data = read?.data && typeof read.data === "object" ? read.data : {};
      const kept = {};
      for (const name of KEPT) if (data[name] !== undefined) kept[name] = data[name];
      const meta = read?.meta && typeof read.meta === "object" ? read.meta : {};
      // BrickLink's code and its word for it (BAD_OAUTH_REQUEST), never its
      // longer description: the app says its own words.
      body = { meta: { code: Number(meta.code) || answer.status, message: String(meta.message || "").slice(0, 80) },
        data: kept };
    } catch {
      body = null;
    }
    return { status: answer.status, body };
  } catch {
    return { status: 0, body: null };
  }
}

/// The calls of [body] forwarded at once: {answers}, in the order asked.
export async function relay(body, { fetcher = fetch, origin = ORIGIN } = {}) {
  const calls = checked(body);
  return { answers: await Promise.all(calls.map((call) => forward(call, fetcher, origin))) };
}

/// POST /api/collection?op=shops, before any sign-in: a guest building
/// with their own keys prices a model as a member does.
export async function shopsAnswer(request, response, options = {}) {
  response.setHeader("Cache-Control", "private, no-store");
  try {
    if (request.method !== "POST") throw new ShopRefusal("Ask the shops with a POST.");
    const declared = Number(request.headers?.["content-length"] || 0);
    if (declared > MOST_BYTES) throw new ShopRefusal(`A request to the shops is at most ${MOST_BYTES} bytes.`);
    let body = request.body;
    if (typeof body === "string") {
      if (body.length > MOST_BYTES) throw new ShopRefusal(`A request to the shops is at most ${MOST_BYTES} bytes.`);
      try {
        body = JSON.parse(body);
      } catch {
        throw new ShopRefusal("A request to the shops is JSON.");
      }
    } else if (JSON.stringify(body ?? null).length > MOST_BYTES) {
      throw new ShopRefusal(`A request to the shops is at most ${MOST_BYTES} bytes.`);
    }
    return response.status(200).json(await relay(body, options));
  } catch (trouble) {
    if (trouble instanceof ShopRefusal) return response.status(trouble.status).json({ error: trouble.message });
    // Never the request, never what went wrong with it: a sentence.
    return response.status(502).json({ error: "BrickLink could not be asked just now." });
  }
}
