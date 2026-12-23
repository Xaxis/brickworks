// The site's one mail template (api/_mail_template.js) and the owner's mail
// desk (api/_mail_desk.js through api/admin.js and api/people.js) against
// supabase/mail_desk.sql itself, in announce's world (its Postgres, the
// files answering as PostgREST calls them): what tests/test_mail_desk.py
// asks of them. Resend is a stand-in that keeps what it was given, so
// nobody is mailed; storage is a stand-in that keeps what was put.
//
//   PG_MODULE=... PG_BIN=... node tests/fixtures/mail_desk/check.mjs [--no-db]
//
// Prints one JSON object: {checks: [{name, ok, saw?}]}.
import { Readable } from "node:stream";

const checks = [];
const check = (name, ok, saw = undefined) => checks.push({ name, ok: Boolean(ok), ...(ok ? {} : { saw }) });
const origin = "https://brickworks.diy";

// ---------------------------------------------------------------------------
// The template, every block, and every mail kind drawn in it.
process.env.NEWS_UNSUB_SECRET ||= "a-made-up-secret-for-this-check";
const { mailOf, hrefOf } = await import("../../../api/_mail_template.js");
const all = mailOf({ subject: "S <b>", preheader: "Pre & said", label: "News", origin, blocks: [
  { type: "heading", text: "A <script>alert(1)</script> heading" },
  { type: "paragraph", text: "Plain **not bold** [not a link](https://x.test)" },
  { type: "paragraph", rich: true, text: "Rich **bold** [a page](/gallery) [bad](javascript:alert(1)) [far](https://example.com/x)" },
  { type: "note", text: "A note", links: [{ label: "Turn off", href: "/settings" }, { label: "Bad", href: "javascript:x" }] },
  { type: "button", label: "Open", href: "/app" },
  { type: "button", label: "Nowhere", href: "javascript:alert(1)" },
  { type: "code", code: "482913", label: "Your code" },
  { type: "picture", src: "/img/a.webp", alt: "A <picture>", href: "/gallery", caption: "Its caption" },
  { type: "model", name: "Lighthouse", by: "ada", parts: 412, picture: "/m/AbCd123456.png", href: "/m/AbCd123456" },
  { type: "card", kind: "reply", title: "T", meta: "M", text: "X", quote: "Q", href: "/m/x", label: "See it" },
  { type: "quote", text: "Their words", by: "You wrote" },
  { type: "pre", text: "  kept\n    as is" },
  { type: "divider" },
  { type: "nonsense" },
], foot: { why: "Why it came.", unsubscribe: "/settings?u=1#email-part", links: [{ label: "Manage", href: "/settings" }],
  address: "Brickworks\n1 <Main> St" } });
const h = all.html;
check("template: a whole HTML document with the mail metas (viewport, light and dark, no reformatting)",
  h.startsWith("<!doctype html>") && /<meta name="viewport" content="width=device-width/.test(h) && /<meta name="color-scheme" content="light dark">/.test(h)
  && /x-apple-disable-message-reformatting/.test(h) && /<\/html>$/.test(h), h.slice(0, 300));
check("template: tables, a 600 px column, Outlook's fixed column", /role="presentation"/.test(h) && /max-width:600px/.test(h)
  && /<!--\[if mso\]><table role="presentation" width="600"/.test(h));
check("template: dark mode for the clients that ask (prefers-color-scheme and Outlook.com's data-ogsc)",
  /@media \(prefers-color-scheme:dark\)\{[^}]*\.bw-page\{background:#0b0c0e!important\}/.test(h) && /\[data-ogsc\] \.bw-ink\{color:#f3f4f6!important\}/.test(h));
check("template: the mark, the name, the label", /mail-mark\.png" width="28" height="28"/.test(h) && />Brickworks<\/a>/.test(h) && />News<\/td>/.test(h));
check("template: the preheader hidden, escaped", /display:none[^>]*>Pre &amp; said/.test(h));
check("template: every words escaped, nothing of a block's run", !/<script>/.test(h) && /A &lt;script&gt;alert\(1\)&lt;\/script&gt; heading/.test(h)
  && /alt="A &lt;picture&gt;"/.test(h) && /<title>S &lt;b&gt;<\/title>/.test(h));
check("template: plain words stay plain; the owner's markup makes bold and links, only to a page or https",
  /Plain \*\*not bold\*\* \[not a link\]\(https:\/\/x\.test\)/.test(h) && /<strong>bold<\/strong>/.test(h)
  && /href="https:\/\/brickworks\.diy\/gallery"[^>]*>a page<\/a>/.test(h) && /\[bad\]\(javascript:alert\(1\)\)/.test(h)
  && !/href="javascript/.test(h) && /href="https:\/\/example\.com\/x"/.test(h));
check("template: a button to a page, none to javascript:", /href="https:\/\/brickworks\.diy\/app"[^>]*>Open<\/a>/.test(h) && !/Nowhere/.test(h));
check("template: the code big, in its own box, as typed", /class="bw-ink bw-code"[^>]*>482913<\/p>/.test(h) && /font-size:38px/.test(h));
check("template: a picture whole, with its words, linked; a model's card with its picture, maker and parts, its picture and name the link, no button of its own",
  /<img src="https:\/\/brickworks\.diy\/img\/a\.webp" alt="A &lt;picture&gt;" width="520"/.test(h) && /Its caption/.test(h)
  && /by @ada · 412 parts/.test(h) && /<a href="https:\/\/brickworks\.diy\/m\/AbCd123456" style="text-decoration:none"><img src="https:\/\/brickworks\.diy\/m\/AbCd123456\.png"/.test(h)
  && /<a href="https:\/\/brickworks\.diy\/m\/AbCd123456" class="bw-ink"[^>]*>Lighthouse<\/a>/.test(h) && !/See it on Brickworks/.test(h)
  && (h.match(/bgcolor="#f2cd37" style="background:#f2cd37;border-radius:10px/g) || []).length === 1);
check("template: a card keeps its kind", /data-kind="reply"/.test(h));
check("template: an unknown block is left out", !/nonsense/.test(h));
check("template: the foot: why, Unsubscribe, the links, the address by lines, the site",
  /Why it came\. <a href="https:\/\/brickworks\.diy\/settings\?u=1#email-part"[^>]*>Unsubscribe<\/a>/.test(h)
  && /Brickworks<br>1 &lt;Main&gt; St/.test(h) && /Brickworks &middot; <a href="https:\/\/brickworks\.diy"/.test(h) && !/>Bad</.test(h));
const t = all.text;
check("template: a plain part of the same blocks, links said whole, no HTML", /Rich bold a page \(https:\/\/brickworks\.diy\/gallery\)/.test(t)
  && /Open: https:\/\/brickworks\.diy\/app/.test(t) && /Your code: 482913/.test(t) && /Unsubscribe: https:\/\/brickworks\.diy\/settings/.test(t)
  && /Brickworks\n1 <Main> St/.test(t) && !/<(p|td|table|a) /.test(t), t);
check("template: hrefOf takes a path and https, nothing else", hrefOf("/x", origin) === "https://brickworks.diy/x"
  && hrefOf("https://a.test/b", origin) === "https://a.test/b" && hrefOf("http://a.test", origin) === null && hrefOf("//evil.test", origin) === null
  && hrefOf("javascript:alert(1)", origin) === null && hrefOf("https://u:p@a.test", origin) === null);

// Every kind the site sends, drawn in it.
const kinds = {};
const { letterOf } = await import("../../../api/otp.js");
kinds.sign_in_code = letterOf("482913", origin);
const { renderMail, framedMail } = await import("../../../api/_beta.js");
kinds.beta = renderMail("approved", { spot: 7, cap: 100 }, origin);
const { replyMail } = await import("../../../api/_feedback.js");
kinds.feedback_answer = replyMail({ words: "It crashes <b>", kind: "bug", at: "2026-12-01T00:00:00Z", signed_in: true }, "Fixed.", origin);
const { announceMail } = await import("../../../api/_announce.js");
kinds.announcement = announceMail({ title: "T", body: "B", link: "/gallery" }, "00000000-0000-4000-8000-000000000001", origin, "1 Main St");
kinds.designed = announceMail({ title: "T", body: "B", link: null, mail: { subject: "Designed", preheader: "Pre",
  blocks: [{ type: "heading", text: "H" }, { type: "button", label: "Go", href: "/app" }] } }, "00000000-0000-4000-8000-000000000001", origin);
const { renderCommentDigest } = await import("../../../api/_comments.js");
kinds.digest = renderCommentDigest({ comments: [{ model: "AbCd123456", id: 1, name: "M", version: 1, by: "ada", body: "Nice" }], feed: [],
  notices: [] }, origin);
const { renderDigest } = await import("../../../api/_trust.js");
kinds.report_digest = renderDigest({ reports: [{ id: 1, reason: "spam", model: "AbCd123456", name: "M", at: "2026-12-01T00:00:00Z" }] }, origin);
const { sampleOwnerMail } = await import("../../../api/_notify.js");
kinds.owner_notify = sampleOwnerMail(origin);
for (const [kind, mail] of Object.entries(kinds)) {
  check(`every mail in the template: ${kind}`, mail.subject && mail.text && /class="bw-card"/.test(mail.html) && /mail-mark\.png/.test(mail.html)
    && /max-width:600px/.test(mail.html) && /prefers-color-scheme:dark/.test(mail.html), mail.html?.slice(0, 200));
}
check("the sign-in code: big, copied as typed, in the subject and the preheader; nothing else of sign-in changed",
  kinds.sign_in_code.subject === "482913 is your Brickworks sign-in code" && /bw-code[^>]*>482913</.test(kinds.sign_in_code.html)
  && /display:none[^>]*>Your code is 482913\./.test(kinds.sign_in_code.html) && /expires in 10 minutes/.test(kinds.sign_in_code.text));
check("news: the one-click headers, the unsubscribe link and the address at its foot", /List-Unsubscribe=One-Click/.test(kinds.announcement.headers["List-Unsubscribe-Post"])
  && /settings\?unsubscribe=00000000-0000-4000-8000-000000000001\.[A-Za-z0-9_-]+#email-part"[^>]*>Unsubscribe</.test(kinds.announcement.html)
  && /1 Main St/.test(kinds.announcement.html) && />News</.test(kinds.announcement.html));
check("news: the desk's design when there is one, its subject and preheader", kinds.designed.subject === "Designed"
  && /display:none[^>]*>Pre/.test(kinds.designed.html) && />Go<\/a>/.test(kinds.designed.html) && !/>B</.test(kinds.designed.html));
check("feedback: their own words set apart as a quote, escaped", /It crashes &lt;b&gt;/.test(kinds.feedback_answer.html)
  && /You wrote, on/.test(kinds.feedback_answer.html) && /^Fixed\.\n\nYou wrote, on /.test(kinds.feedback_answer.text));
void framedMail;

// ---------------------------------------------------------------------------
// The desk's API, against mail_desk.sql in Postgres.
if (process.argv.includes("--no-db")) {
  console.log(JSON.stringify({ checks }));
  process.exit(0);
}
const { announceWorld } = await import("../announce/world.mjs");
const { askAdmin, SUPABASE_URL, world } = await import("../billing/world.mjs");
const db = await announceWorld();
try {
  const w = await world({ billing: "test" });
  const fromWorld = globalThis.fetch;
  const sent = [];
  const stored = new Map();
  globalThis.fetch = async (input, init = {}) => {
    const url = new URL(String(input));
    if (url.origin === "https://api.resend.com") {
      const body = JSON.parse(String(init.body || "{}"));
      // A header read as HTTP reads it, whatever its spelling: api/_mail.js sends Idempotency-Key.
      sent.push({ path: url.pathname, key: new Headers(init.headers).get("idempotency-key"), body });
      return new Response(JSON.stringify(Array.isArray(body) ? { data: body.map((_, at) => ({ id: `re_${sent.length}_${at}` })) }
        : { id: `re_test_${sent.length}` }), { status: 200 });
    }
    if (url.origin === SUPABASE_URL && url.pathname.startsWith("/storage/v1/object/")) {
      const name = url.pathname.split("/").pop();
      if (init.method === "POST") {
        stored.set(name, { type: new Headers(init.headers).get("content-type"), bytes: Buffer.from(init.body) });
        return new Response("{}", { status: 200 });
      }
      const one = stored.get(name);
      return one ? new Response(one.bytes, { status: 200, headers: { "content-type": one.type } }) : new Response("{}", { status: 400 });
    }
    const call = /^\/rest\/v1\/rpc\/([a-z_]+)$/.exec(url.pathname);
    if (url.origin === SUPABASE_URL && call && !["oc_connect_leaving", "oc_session_of", "session_standing", "admission_snapshot_get",
      "admission_snapshot_put"].includes(call[1])) {
      try {
        return new Response(JSON.stringify(await db.call(call[1], JSON.parse(String(init.body || "{}")))), { status: 200 });
      } catch (trouble) {
        const missing = /does not exist/.test(String(trouble.message));
        return new Response(JSON.stringify({ message: String(trouble.message) }), { status: missing ? 404 : 400 });
      }
    }
    if (url.origin === SUPABASE_URL && /^\/rest\/v1\/shared_models$/.test(url.pathname)) {
      const id = (url.searchParams.get("id") || "").replace(/^eq\./, "");
      return new Response(JSON.stringify(id === "DeskModel1" ? [{ card: { id, name: "Desk lighthouse", parts: 412, has_image: true,
        by: { handle: "dee", name: "Dee" } } }] : []), { status: 200 });
    }
    return fromWorld(input, init);
  };
  process.env.RESEND_API_KEY = "re_stand_in_key_for_this_check";
  const ago = (days) => new Date(Date.now() - days * 86400000).toISOString();
  const ownerId = await db.user("owner@example.com", { made: ago(300) });
  const t1 = await db.user("md-t1@resend.dev", { made: ago(60) });
  const t2 = await db.user("md-t2@resend.dev", { made: ago(40) });
  const t3 = await db.user("md-t3@resend.dev", { made: ago(20) });
  const real = await db.user("ada@example.com", { made: ago(30) });
  for (const [id, handle, name] of [[t1, "desk-one", "Ann Desk"], [t2, "desk-two", "Bea Desk"], [t3, "other", "Cid"], [real, "ada", "Ada"]]) {
    await db.q("insert into public.people (account, handle, name) values ($1, $2, $3)", [id, handle, name]);
  }
  await db.q("insert into public.news_mail (account, news) values ($1, true), ($2, true)", [t1, real]);
  const owner = await w.signIn({ sub: ownerId, email: "owner@example.com" });
  const stranger = await w.signIn({ sub: t3, email: "md-t3@resend.dev" });
  const host = "brickworks-desk-xaxis-projects.vercel.app";
  const as = (who) => ({ host, authorization: `Bearer ${who}` });
  const read = (query, who = owner) => askAdmin({ query, headers: as(who) });
  const act = (op, body, who = owner) => askAdmin({ method: "POST", query: { op }, headers: as(who), body });
  const n = async (sql, args = []) => Number((await db.q(sql, args))[0].n);

  // The gate: every new op 404 to anybody but the owner, nothing kept.
  const gate = [];
  for (const [op, method] of [["announce_mail_view", "POST"], ["announce_test", "POST"], ["announce_picture", "POST"],
    ["announce_people", "GET"], ["announce_model", "GET"]]) {
    gate.push((method === "GET" ? await read({ op, q: "desk", link: "DeskModel1" }, stranger) : await act(op, { id: 1, title: "x" }, stranger)).status);
  }
  check("gate: each new op answers 404 to anybody but the owner", gate.every((s) => s === 404), gate);

  // People to pick: by handle, name or address; the checks' pool only here; barred ones never.
  const byHandle = await read({ op: "announce_people", q: "desk" });
  const byMail = await read({ op: "announce_people", q: "md-t3" });
  const realOne = await read({ op: "announce_people", q: "ada" });
  check("people: found by handle, name or email, each saying whether they chose news", byHandle.status === 200
    && byHandle.json.people.map((one) => one.handle).join() === "desk-one,desk-two" && byHandle.json.people[0].news === true
    && byHandle.json.people[1].news === false && byMail.json.people.map((one) => one.handle).join() === "other", [byHandle.json, byMail.json]);
  check("people: a preview finds only the checks' own accounts", realOne.json.people.length === 0, realOne.json);

  // A draft with a design and people picked: kept, read back with names, its hash covering the design.
  const design = { subject: "The studio, rebuilt", preheader: "Panels that fold", blocks: [
    { type: "heading", text: "Rebuilt" }, { type: "paragraph", text: "It is **here**: [open it](/app)" },
    { type: "button", label: "Open the studio", href: "/app" }, { type: "model", id: "brickworks.diy/m/DeskModel1" }, { type: "divider" }] };
  const kept = await act("announce_keep", { title: "Rebuilt", body: "The studio", link: "/app", audience: { kind: "picked", accounts: [t1, t2] },
    email: true, mail: design });
  const row = kept.json?.announcement;
  check("keep: a design and people picked are kept, the model read from the gallery", kept.status === 200 && row?.mail?.subject === "The studio, rebuilt"
    && row.mail.blocks.length === 5 && row.mail.blocks[3].name === "Desk lighthouse" && row.mail.blocks[3].by === "dee"
    && row.mail.blocks[1].rich === true && row.audience.kind === "picked" && row.audience.accounts.length === 2, kept.json);
  const desk = await read({ op: "announce" });
  const listed = desk.json?.announcements?.find((one) => one.id === row?.id);
  check("read: the draft comes back with its people by name", listed?.picked?.map((one) => one.handle).sort().join() === "desk-one,desk-two", listed);
  const look = await read({ op: "announce_preview", words: JSON.stringify({ title: "Rebuilt", audience: { kind: "picked", accounts: [t1, t2] } }) });
  check("preview: the people picked counted, those who chose news apart", look.json?.count === 2 && look.json?.chose === 0
    && look.json?.mail === 0, look.json);
  const { hashOf } = await import("../../../api/_announce.js");
  check("the press covers the design: its hash changes with it, and one with none hashes as before the desk",
    hashOf(row) !== hashOf({ ...row, mail: { ...row.mail, subject: "Other" } }) && hashOf({ ...row, mail: null }) === hashOf({ ...row, mail: undefined }));

  // The preview of the email: exactly the HTML sent, drawn from what is typed, not audited.
  const auditBefore = await n("select count(*)::int as n from public.admin_audit");
  const view = await act("announce_mail_view", { title: "Rebuilt", body: "The studio", link: "/app", mail: design });
  check("view: the email as it is sent, its subject and preheader, the model's card, the owner's own unsubscribe",
    view.status === 200 && view.json.subject === "The studio, rebuilt" && view.json.preheader === "Panels that fold"
    && /Desk lighthouse/.test(view.json.html) && /<strong>here<\/strong>/.test(view.json.html) && /Unsubscribe/.test(view.json.html)
    && /Open the studio: https:\/\/brickworks\.diy\/app/.test(view.json.text)
    && /It is here: open it \(https:\/\/brickworks\.diy\/app\)/.test(view.json.text) && !/\*\*|\]\(/.test(view.json.text), view.json);
  check("view: not an act, so not in the audit", (await n("select count(*)::int as n from public.admin_audit")) === auditBefore);
  const bad = await act("announce_mail_view", { title: "x", mail: { blocks: [{ type: "picture", src: "https://evil.test/a.png", alt: "x" }] } });
  const tooMany = await act("announce_mail_view", { title: "x", mail: { blocks: Array.from({ length: 31 }, () => ({ type: "divider" })) } });
  const noButton = await act("announce_mail_view", { title: "x", mail: { blocks: [{ type: "button", label: "Go", href: "javascript:alert(1)" }] } });
  const longWords = await act("announce_mail_view", { title: "x", mail: { blocks: [{ type: "heading", text: "h".repeat(201) }] } });
  check("view: a design not right is refused in words, never cut: a picture from elsewhere, 31 blocks, a javascript: link, 201 characters",
    /site or its own storage/.test(bad.json?.refused || "") && /at most 30 blocks/.test(tooMany.json?.refused || "")
    && /link is a path here/.test(noButton.json?.refused || "") && /201 characters: at most 200/.test(longWords.json?.refused || ""),
  [bad.json, tooMany.json, noButton.json, longWords.json]);

  // Send me a test: to the owner's own address (the checks' pool: Resend's test inbox), marked, once a version an hour.
  const before = sent.length;
  const tested = await act("announce_test", { id: row.id });
  const again = await act("announce_test", { id: row.id });
  const mail = sent[before]?.body;
  check("test: one mail to the checks' own test inbox, marked [Test], as drawn, with the hour's key", tested.status === 200
    && tested.json.outcome === "sent" && mail?.to?.join() === "delivered+brickworks-tests@resend.dev" && mail.subject === "[Test] The studio, rebuilt"
    && /Desk lighthouse/.test(mail.html) && /^announce-test-\d+-[0-9a-f]{24}-\d{4}-\d\d-\d\dT\d\d$/.test(sent[before]?.key || "")
    && sent[before + 1]?.key === sent[before].key && again.status === 200, { tested: tested.json, mail: mail?.to, key: sent[before]?.key });
  check("test: in the audit, by the draft's number", (await n("select count(*)::int as n from public.admin_audit where op = 'announce_test' and target = $1",
    [String(row.id)])) === 2);

  // A model's card for a block; a picture kept by its hash, served from the site.
  const model = await read({ op: "announce_model", link: "https://brickworks.diy/m/DeskModel1?x=1" });
  const none = await read({ op: "announce_model", link: "brickworks.diy/m/NoSuchOne1" });
  check("model: read by its link; one not published refused", model.json?.model?.name === "Desk lighthouse" && model.json.model.href === "/m/DeskModel1"
    && none.status === 404, [model.json, none.json]);
  const png = Buffer.from("89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000d4944415478da63f8ffffff7f0009fb03fd2a86e38a0000000049454e44ae426082", "hex");
  const up = await act("announce_picture", { type: "image/png", data: png.toString("base64") });
  const big = await act("announce_picture", { type: "image/png", data: Buffer.alloc(2 * 1024 * 1024 + 1).toString("base64") });
  const svg = await act("announce_picture", { type: "image/svg+xml", data: "PHN2Zy8+" });
  const lying = await act("announce_picture", { type: "image/png", data: Buffer.from("<html><script>alert(1)</script></html>").toString("base64") });
  check("picture: kept by its hash, served from the site's own /mail/p/; over 2 MB, SVG, and a page calling itself a PNG refused",
    up.status === 200 && /^\/mail\/p\/[0-9a-f]{32}\.png$/.test(up.json?.src || "") && big.status === 413 && svg.status === 400
    && lying.status === 400 && /not the PNG picture it says/.test(lying.json?.error || ""), [up.json, big.json, svg.json, lying.json]);
  const { default: people } = await import("../../../api/people.js");
  const served = {};
  const response = { setHeader: (k, v) => { served[k.toLowerCase()] = v; return response; }, status: (s) => { served.status = s; return response; },
    send: (b) => { served.bytes = b.length; return response; }, json: (b) => { served.json = b; return response; }, end: () => response };
  await people(Object.assign(Readable.from([]), { method: "GET", headers: { host }, query: { op: "mail_picture", name: up.json.src.split("/").pop() } }), response);
  check("picture: /mail/p/NAME served as an image, kept a year", served.status === 200 && served["content-type"] === "image/png"
    && /immutable/.test(served["cache-control"] || "") && served.bytes === png.length, served);
  const withPicture = await act("announce_mail_view", { title: "x", mail: { blocks: [{ type: "picture", src: up.json.src, alt: "A dot" }] } });
  check("picture: an uploaded one goes in the mail at the site's address", new RegExp(`src="https://brickworks\\.diy${up.json.src}"`).test(withPicture.json?.html || ""),
    withPicture.json);

  // What became of each mail, from the webhook's rows: delivered, opened, clicked, bounced, each person once.
  const sentRow = (await db.q(`insert into public.announcements (test, scope, title, audience, email, status, pressed_at, pressed_by, pressed_hash,
    sent_at, recipients, reach, made_by) values (true, $1, 'Stats', '{"kind":"everyone"}', true, 'sent', now(), 'o', repeat('a', 64), now(), '{}', 3, 'o')
    returning id`, [host]))[0].id;
  for (const [account, id] of [[t1, "re_a"], [t2, "re_b"], [t3, "re_c"]]) {
    await db.q("insert into public.announcement_mails (announcement, account, state, sent_id) values ($1, $2, 'sent', $3)", [sentRow, account, id]);
  }
  let ev = 0;
  for (const [id, type] of [["re_a", "delivered"], ["re_a", "opened"], ["re_a", "opened"], ["re_a", "clicked"], ["re_b", "delivered"],
    ["re_b", "opened"], ["re_c", "bounced"]]) {
    ev += 1;
    await db.q("insert into public.mail_events (event_id, email_id, type, at, test) values ($1, $2, $3, now(), true)", [`ev_${ev}`, id, type]);
  }
  const stats = await db.call("announce_mail_stats", { p_ids: [sentRow] });
  const want = { sent: 3, delivered: 2, opened: 2, clicked: 1, bounced: 1, complained: 0, failed: 0 };
  check("stats: sent 3, delivered 2, opened 2 (one person's two opens once), clicked 1, bounced 1",
    Object.entries(want).every(([key, value]) => stats[String(sentRow)]?.[key] === value), stats);
  const onList = (await read({ op: "announce" })).json?.announcements?.find((one) => Number(one.id) === Number(sentRow));
  check("stats: on the Sent list's row", onList?.mail_stats?.opened === 2 && onList.mail_stats.bounced === 1, onList?.mail_stats);

  // The audience's check: picked is 1 to 500 accounts; the six kinds as they were.
  const refused = async (audience) => {
    try {
      await db.q("insert into public.announcements (test, title, audience, made_by) values (true, 'x', $1, 'o')", [JSON.stringify(audience)]);
      return false;
    } catch {
      return true;
    }
  };
  check("sql: picked holds 1 to 500 accounts; the other kinds as before", await refused({ kind: "picked", accounts: [] })
    && await refused({ kind: "picked", accounts: Array.from({ length: 501 }, () => t1) }) && !(await refused({ kind: "picked", accounts: [t1] }))
    && !(await refused({ kind: "everyone" })) && await refused({ kind: "nobody" }));
  const reach = await db.call("announce_count", { p_audience: { kind: "picked", accounts: [t1, t2, real] }, p_test: true });
  check("sql: a picked audience reaches those picked in its own pool only", Number(reach.count) === 2, reach);
  // Applying the file again changes nothing.
  const { readFileSync } = await import("node:fs");
  let again2 = true;
  try {
    await db.q(readFileSync(new URL("../../../supabase/mail_desk.sql", import.meta.url), "utf8"));
  } catch (trouble) {
    again2 = String(trouble.message);
  }
  check("sql: applying mail_desk.sql again changes nothing", again2 === true, again2);
} catch (trouble) {
  check("the check ran to its end", false, String(trouble?.stack || trouble).slice(0, 1500));
} finally {
  await db.stop();
}
console.log(JSON.stringify({ checks }));
process.exit(0);
