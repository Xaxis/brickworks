// A sign-in whose code's mail does not go (mailcause, 2026-12-17): the site's own pages (web/) and the
// real api/otp.js, with Supabase stood in and Resend failing as asked. For the page's dialog
// (tools/web/mail_fail_flow.mjs) and the studio's sign-in (src/dev/mail_fail_probe.gd, BRICKWORKS_API at
// this). Nothing leaves the process: Resend "unreached" is a real refused connection to 127.0.0.1, and no
// mail is ever sent.
//
//   node tools/web/mail_fail_stand_in.mjs --port=17090 [--resend=unreached] [--for=900] [--url-file=PATH]
//
// --resend: unreached (node's own "fetch failed", its cause a refused connection), limited (Resend's 429,
// every time), refused (its 422), broken (its 500), or ok; changed while it runs by GET
// /stand-in/resend?as=NAME. --for: seconds it serves before it ends itself. --port=0: a spare port, its
// address written to --url-file.
import { createServer } from "node:http";
import { writeFileSync } from "node:fs";
import { readFile } from "node:fs/promises";
import { extname, join, normalize, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { TYPES } from "./static_server.mjs";

const HERE = fileURLToPath(new URL(".", import.meta.url));
const WEB = resolve(HERE, "../../web");
export const SUPABASE = "https://stand-in.supabase.test";
// Resend's answers in its own shape (resend.com/docs/api-reference/errors).
const ANSWERS = {
  limited: [429, { statusCode: 429, name: "rate_limit_exceeded", message: "Too many requests. You can only make 2 "
    + "requests per second. See rate limit response headers for more information. Or contact support to increase rate limit." }],
  refused: [422, { statusCode: 422, name: "validation_error", message: "Invalid `to` field." }],
  broken: [500, { statusCode: 500, name: "internal_server_error", message: "An unexpected error occurred." }],
  ok: [200, { id: "stand-in" }],
};

/// Serves on [port] (0: a spare one): {url, close, asked, logged, setResend}. asked: what Resend was asked
/// (its answer each time); logged: the server's error lines, as Vercel's log would have them.
export async function serveMailFailing({ port = 0, resend = "unreached", refusedPort = 17099 } = {}) {
  process.env.SUPABASE_URL = SUPABASE;
  process.env.SUPABASE_SECRET_KEY = "stand-in";
  process.env.RESEND_API_KEY = "re_stand_in";
  for (const name of ["EMAIL_FROM", "EMAIL_FROM_FALLBACK", "VERCEL", "VERCEL_ENV"]) delete process.env[name];
  const state = { resend };
  const asked = [];
  const logged = [];
  const error = console.error;
  console.error = (...words) => {
    logged.push(words.map(String).join(" "));
    error(...words);
  };
  const realFetch = globalThis.fetch;
  const reply = (status, body) => new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });
  globalThis.fetch = async (url, init = {}) => {
    const where = new URL(String(url));
    if (where.hostname === "api.resend.com") {
      asked.push(state.resend);
      if (state.resend === "unreached") return realFetch(`http://127.0.0.1:${refusedPort}/emails`, { method: "POST" });
      const [status, body] = ANSWERS[state.resend];
      return reply(status, body);
    }
    if (where.origin === SUPABASE) {
      if (where.pathname === "/rest/v1/rpc/may_ask_for_code") return reply(200, true);
      if (where.pathname === "/auth/v1/admin/users") return reply(422, { code: 422, error_code: "email_exists" });
      if (where.pathname === "/auth/v1/admin/generate_link") return reply(200, { email_otp: "12345678" });
      return reply(404, { message: "not stood in" });
    }
    throw new Error(`mail_fail_stand_in: nothing leaves this process (${where.origin})`);
  };
  const { default: otp } = await import("../../api/otp.js");

  const server = createServer(async (request, response) => {
    const url = new URL(request.url, "http://x");
    if (url.pathname.startsWith("/api/")) {
      const chunks = [];
      for await (const chunk of request) chunks.push(chunk);
      const text = Buffer.concat(chunks).toString("utf8");
      const send = (status, body) => response.writeHead(status, { "content-type": "application/json",
        "access-control-allow-origin": "*", "access-control-allow-headers": "content-type" }).end(JSON.stringify(body));
      if (url.pathname === "/api/otp") {
        // The handler as Vercel calls it: request.query and .body, response.status().json().
        let status = 200;
        const headers = {};
        const res = { setHeader(name, value) { headers[name] = value; return res; }, status(s) { status = s; return res; },
          json(body) { response.writeHead(status, { ...headers, "content-type": "application/json" }).end(JSON.stringify(body)); return res; },
          end() { response.writeHead(status, headers).end(); return res; } };
        let body = text;
        try { body = text ? JSON.parse(text) : {}; } catch { /* the handler says so */ }
        await otp({ method: request.method, query: Object.fromEntries(url.searchParams), headers: request.headers,
          body, socket: request.socket }, res);
        return;
      }
      // Signed out, with accounts here: what the page needs to offer its sign-in.
      if (url.pathname === "/api/account") {
        return send(200, { enabled: true, url: SUPABASE, key: "stand-in", orangecheck: { ready: true, everyone: true, connect: true } });
      }
      return send(503, { error: "stood in" });
    }
    // How Resend answers from now, for a check in another process (src/dev/mail_fail_probe.gd).
    if (url.pathname === "/stand-in/resend" && (url.searchParams.get("as") in ANSWERS || url.searchParams.get("as") === "unreached")) {
      state.resend = url.searchParams.get("as");
      response.writeHead(200, { "content-type": "application/json" }).end(JSON.stringify({ resend: state.resend, asked }));
      return;
    }
    let path = decodeURIComponent(url.pathname);
    if (path.endsWith("/")) path += "index.html";
    const file = normalize(join(WEB, path));
    if (!file.startsWith(WEB)) { response.writeHead(403).end(); return; }
    for (const candidate of [file, `${file}.html`]) {
      try {
        const body = await readFile(candidate);
        response.writeHead(200, { "Content-Type": TYPES[extname(candidate)] || "application/octet-stream" }).end(body);
        return;
      } catch { /* the next */ }
    }
    response.writeHead(404, { "Content-Type": "text/plain" }).end("not found");
  });
  await new Promise((done) => server.listen(port, "127.0.0.1", done));
  return { url: `http://127.0.0.1:${server.address().port}`, close: () => server.close(), asked, logged,
    setResend: (as) => { state.resend = as; } };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const args = Object.fromEntries(process.argv.slice(2).map((a) => {
    const [k, ...rest] = a.replace(/^--/, "").split("=");
    return [k, rest.join("=") || true];
  }));
  const served = await serveMailFailing({ port: args.port === undefined ? 17090 : Number(args.port), resend: args.resend || "unreached" });
  console.log(`mail_fail_stand_in: ${served.url}, Resend ${args.resend || "unreached"}`);
  // --url-file: where a check that started this one reads its address (a spare port, --port=0).
  if (args["url-file"]) writeFileSync(String(args["url-file"]), served.url);
  setTimeout(() => { served.close(); process.exit(0); }, (Number(args.for) || 900) * 1000).unref?.();
  setTimeout(() => {}, (Number(args.for) || 900) * 1000);
}
