// A stand-in for BrickLink's API (buyparts, 12-10): the price guide, as the
// app's own keys ask it, for every check of prices. No check ever asks the
// real shop, and none holds a key of anyone's: the stand-in's keys are made
// up here (KEYS) and only the stand-in knows them.
//
//   node tools/web/shops_stand_in.mjs --port=15871 [--latency=250] [--relay]
//     --relay: POST /api/collection?op=shops answered by api/_shops.js too,
//     forwarding here, as a browser's app asks it; GET /stats: how many
//     calls, how many refused (429), the most in any second, how many
//     relayed and how many badly signed
//   import { shopsStandIn } from "./shops_stand_in.mjs";
//   const shop = await shopsStandIn({ port: 0, latency: 250 });  // shop.url, shop.seen, shop.close()
//
// It answers GET /api/store/v1/items/{type}/{no}/price as BrickLink
// documents it ({meta, data} with the guide's prices as strings of four
// decimals, and price_detail a line a sale), and only to a call signed by
// OAuth 1.0 with KEYS: it works the HMAC-SHA1 signature out again from the
// call as it came, by its own code here, so an app that signs wrongly is
// refused as BrickLink refuses it (401, BAD_OAUTH_REQUEST).
//
// At the published limits the app is held to: 5,000 calls a day for a key
// (BrickLink's), and here at most PER_SECOND in any second (the pace the
// app keeps, as Brick Owl publishes 600 a minute): past either it answers
// 429. Each answer waits [latency] ms (± a third), as a shop's server does.
//
// Its prices are made from the item and colour (the same each run): some
// colours have no sales (NO_SALES), and an item numbered "zz…" is not in
// the catalogue (404).
import { createHmac } from "node:crypto";
import http from "node:http";

export const KEYS = Object.freeze({
  consumer_key: "C0FFEE0000STANDIN0000000000000001",
  consumer_secret: "5EC12E7000STANDIN0000000000000002",
  token: "70CE40000STANDIN00000000000000003",
  token_secret: "5EC12E7000STANDIN0000000000000004",
});
export const PER_SECOND = 10;
export const SIGNED_FOR = "https://api.bricklink.com";
export const PER_DAY = 5000;

const enc = (text) => encodeURIComponent(text).replace(/[!'()*]/g, (c) => "%" + c.charCodeAt(0).toString(16).toUpperCase());

function hash(text) {
  let h = 2166136261;
  for (const c of text) h = Math.imul(h ^ c.charCodeAt(0), 16777619) >>> 0;
  return h;
}

/// Whether [header] signs [method] [url] (the full address asked) with KEYS.
export function signedRight(method, url, header) {
  const said = {};
  for (const part of String(header || "").replace(/^OAuth\s+/, "").split(/,\s*/)) {
    const m = part.match(/^([a-z_]+)="([^"]*)"$/);
    if (m) said[m[1]] = decodeURIComponent(m[2]);
  }
  if (said.oauth_consumer_key !== KEYS.consumer_key || said.oauth_token !== KEYS.token) return false;
  if (said.oauth_signature_method !== "HMAC-SHA1" || said.oauth_version !== "1.0") return false;
  const address = new URL(url);
  const params = [];
  for (const [k, v] of address.searchParams) params.push([enc(k), enc(v)]);
  for (const k of ["oauth_consumer_key", "oauth_nonce", "oauth_signature_method", "oauth_timestamp", "oauth_token",
    "oauth_version"]) params.push([k, enc(said[k] || "")]);
  params.sort((a, b) => (a[0] === b[0] ? (a[1] < b[1] ? -1 : 1) : a[0] < b[0] ? -1 : 1));
  const base = [method, enc(address.origin + address.pathname), enc(params.map(([k, v]) => `${k}=${v}`).join("&"))]
    .join("&");
  const key = enc(KEYS.consumer_secret) + "&" + enc(KEYS.token_secret);
  const wanted = createHmac("sha1", key).update(base).digest("base64");
  return wanted === said.oauth_signature;
}

/// Its guide for [no] in [colour]: [qty_avg, sold] (sold 0: no sales).
export function guideOf(no, colour, used) {
  const h = hash(`${no}|${colour}|${used ? "U" : "N"}`);
  if (h % 9 === 0) return [0, 0];
  const cents = 2 + (h % 180) + (no.length > 5 ? 40 : 0) + (Number(colour) > 100 ? 25 : 0);
  return [cents / 100, 20 + (h % 900)];
}

export async function shopsStandIn({ port = 0, latency = 250, relay = false } = {}) {
  const seen = [];
  const times = [];
  const stats = { calls: 0, refused: 0, most_in_a_second: 0, relayed: 0, unsigned: 0 };
  let day = 0;
  // With [relay], this deployment's own relay too (api/_shops.js), as a
  // browser's app asks it, forwarding to this stand-in.
  const shops = relay ? await import("../../api/_shops.js") : null;
  const server = http.createServer(async (request, response) => {
    const url = `http://${request.headers.host}${request.url}`;
    const address = new URL(url);
    const now = Date.now();
    if (address.pathname === "/stats") {
      response.writeHead(200, { "content-type": "application/json" });
      return response.end(JSON.stringify(stats));
    }
    if (shops && address.pathname === "/api/collection" && address.searchParams.get("op") === "shops") {
      stats.relayed += 1;
      let text = "";
      for await (const chunk of request) text += chunk;
      const out = { headers: {} };
      const fake = { setHeader(k, v) { out.headers[k] = v; return fake; }, status(s) { out.status = s; return fake; },
        json(j) { out.json = j; return fake; } };
      await shops.shopsAnswer({ method: request.method, headers: request.headers, body: text }, fake,
        { origin: `http://${request.headers.host}` });
      response.writeHead(out.status, { "content-type": "application/json", ...out.headers });
      return response.end(JSON.stringify(out.json));
    }
    seen.push({ path: address.pathname + address.search, at: now, auth: Boolean(request.headers.authorization) });
    stats.calls += 1;
    const answer = (status, meta, data) => {
      const wait = latency > 0 ? latency * (2 / 3 + Math.random() * 2 / 3) : 0;
      setTimeout(() => {
        response.writeHead(status, { "content-type": "application/json" });
        response.end(JSON.stringify({ meta, data }));
      }, wait);
    };
    while (times.length && now - times[0] >= 1000) times.shift();
    times.push(now);
    stats.most_in_a_second = Math.max(stats.most_in_a_second, times.length);
    day += 1;
    if (times.length > PER_SECOND || day > PER_DAY) {
      stats.refused += 1;
      return answer(429, { code: 429, message: "TOO_MANY_REQUESTS", description: "API call limit exceeded" }, {});
    }
    const m = address.pathname.match(/^\/api\/store\/v1\/items\/(PART|MINIFIG|GEAR)\/([^/]+)\/price$/);
    if (request.method !== "GET" || !m) {
      return answer(404, { code: 404, message: "RESOURCE_NOT_FOUND", description: "no such resource" }, {});
    }
    // Signed for BrickLink's own address, as the app signs every call
    // wherever it is sent (the relay, or a check's stand-in).
    if (!signedRight("GET", SIGNED_FOR + request.url, request.headers.authorization)) {
      stats.unsigned += 1;
      return answer(401, { code: 401, message: "BAD_OAUTH_REQUEST", description: "signature invalid" }, {});
    }
    const no = decodeURIComponent(m[2]);
    if (no.startsWith("zz")) {
      return answer(404, { code: 404, message: "RESOURCE_NOT_FOUND", description: "item not found" }, {});
    }
    const colour = address.searchParams.get("color_id") || "0";
    const used = address.searchParams.get("new_or_used") === "U";
    const currency = address.searchParams.get("currency_code") || "USD";
    const [price, sold] = guideOf(no, colour, used);
    const four = (n) => n.toFixed(4);
    return answer(200, { code: 200, message: "OK", description: "OK" }, {
      item: { no, type: m[1] }, new_or_used: used ? "U" : "N", currency_code: currency,
      min_price: four(price * 0.6), max_price: four(price * 2.1), avg_price: four(price * 1.05),
      qty_avg_price: four(price), unit_quantity: Math.ceil(sold / 7), total_quantity: sold,
      price_detail: Array.from({ length: Math.min(sold, 40) }, (_, n) => ({ quantity: 1 + (n % 5),
        unit_price: four(price), seller_country_code: "US", buyer_country_code: "DE", date_ordered: "2026-11-01" })),
    });
  });
  await new Promise((done) => server.listen(port, "127.0.0.1", done));
  return {
    url: `http://127.0.0.1:${server.address().port}`,
    seen,
    stats,
    close: () => new Promise((done) => { server.closeAllConnections?.(); server.close(done); }),
  };
}

if (process.argv[1] && import.meta.url === `file://${process.argv[1]}`) {
  const arg = (name, fallback) => {
    const found = process.argv.find((a) => a.startsWith(`--${name}=`));
    return found ? found.slice(name.length + 3) : fallback;
  };
  const shop = await shopsStandIn({ port: Number(arg("port", "15871")), latency: Number(arg("latency", "250")),
    relay: process.argv.includes("--relay") });
  process.stdout.write(`shops stand-in at ${shop.url}\n`);
  const quit = async () => { await shop.close(); process.exit(0); };
  process.on("SIGTERM", quit);
  process.on("SIGINT", quit);
  // Gone with the run that started it: a probe killed before its end left its
  // stand-in holding the port, and the next run counted that one's calls.
  const parent = process.ppid;
  setInterval(() => { if (process.ppid !== parent) quit(); }, 2000).unref();
}
