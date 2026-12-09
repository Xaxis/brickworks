// Pictures of Brickworks' mail in its one template (api/_mail_template.js),
// and of the desk that writes it (/admin › Announcements), for a look by eye:
// desktop and phone, light and dark, with a contact sheet of each.
//
//   node tools/web/mail_shots.mjs --out=DIR [--port=15310] [--desk=URL] [--relay=URL] [--model=ID]
//
// With SUPABASE_URL and the secret key in the environment the news mail's
// model card (--model, Kingfisher Lock by default) is read from the gallery
// as the desk reads it, and --relay=URL (a local relay_server) serves its
// picture; without them the news mail has no model card.
//
// The mails are drawn by the site's own renderers (otp.js letterOf,
// _notify.js render, _announce.js announceMail and the desk's blocks), over
// this checkout's web/ served on this machine, so their pictures come from
// here and nothing is asked of brickworks.diy. --desk=URL: the desk itself
// at that address (a local relay_server's, signed in by --session=FILE as
// tools/web/session.mjs keeps one), else no desk pictures.
import { createServer } from "node:http";
import { mkdirSync, readFileSync, writeFileSync, existsSync } from "node:fs";
import path from "node:path";
import { launch } from "./browser.mjs";
import { mailOf } from "../../api/_mail_template.js";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), "../..");
const out = path.resolve(String(args.out || "/tmp/mail_shots"));
const port = Number(args.port || 15310);
mkdirSync(out, { recursive: true });
const origin = `http://127.0.0.1:${port}`;

/// The mails to picture: {name: {subject, html}}, each from its own renderer.
async function mails() {
  const { letterOf } = await import("../../api/otp.js");
  const { announceMail } = await import("../../api/_announce.js");
  const { sampleOwnerMail } = await import("../../api/_notify.js");
  process.env.NEWS_UNSUB_SECRET ||= "pictures-only-not-a-secret";
  // The design as the desk keeps it (api/_mail_desk.js designOf): every
  // paragraph the owner's, so its marks are drawn; the model's card read
  // from the gallery by its link (SUPABASE_URL and the secret key in the
  // environment, read only), its picture the model's own (/m/ID.png, from
  // --relay when given). No postal address: none stands in for the owner's.
  const { designOf } = await import("../../api/_mail_desk.js");
  const blocks = [
    { type: "heading", text: "The studio, rebuilt from the ground up" },
    { type: "paragraph", text: "Every panel now has its own place, folds to the edge with one press, and remembers how you left it. "
      + "The menus read the same everywhere, and the **parts browser** finds any of 60,000 parts as you type." },
    { type: "picture", src: "/img/hero/studio-desktop-1440.webp", alt: "The new studio", href: "/app" },
    { type: "button", label: "Open the studio", href: "/app" },
    { type: "divider" },
    { type: "heading", text: "Built this week", level: 2 },
    ...(process.env.SUPABASE_URL ? [{ type: "model", id: String(args.model || "aWxeVoBLKr") }] : []),
    { type: "paragraph", text: "Questions or ideas? [Tell us in Talk](/talk), or reply to this email." },
  ];
  const mail = await designOf({ subject: "The studio, rebuilt from the ground up",
    preheader: "Fixed panels that fold, one menu, and a parts browser that finds anything.", blocks }, "https://brickworks.diy");
  const news = announceMail({ id: 1, title: "The studio, rebuilt", body: "", link: "/app", mail },
    "00000000-0000-4000-8000-000000000000", "https://brickworks.diy", "");
  return {
    news: { ...news, html: news.html.replaceAll("https://brickworks.diy/", `${origin}/`) },
    code: (() => { const m = letterOf("482913"); return { ...m, html: m.html.replaceAll("https://brickworks.diy/mail-mark.png", `${origin}/mail-mark.png`) }; })(),
    owner: (() => { const m = sampleOwnerMail("https://brickworks.diy"); return { ...m, html: m.html.replaceAll("https://brickworks.diy/mail-mark.png", `${origin}/mail-mark.png`) }; })(),
  };
}

const drawn = await mails();
for (const [name, one] of Object.entries(drawn)) {
  writeFileSync(path.join(out, `${name}.html`), one.html);
  writeFileSync(path.join(out, `${name}.txt`), `Subject: ${one.subject}\n\n${one.text}`);
}

const TYPES = { ".html": "text/html; charset=utf-8", ".css": "text/css", ".js": "text/javascript", ".svg": "image/svg+xml",
  ".png": "image/png", ".webp": "image/webp", ".json": "application/json" };
/// A mail's HTML in one scheme, as the desk's preview shows it: its dark
/// rules always (dark) or never (light), whatever the viewer's own.
export function inScheme(html, scheme) {
  if (scheme !== "dark" && scheme !== "light") return html;
  return html.replace("@media (prefers-color-scheme:dark){", scheme === "dark" ? "@media all{" : "@media not all{");
}

/// --mock=FILE (with --mockcss=FILE): the console's page with FILE as the
/// Announcements' Write tab, nothing run: a drawing of the desk before it is
/// built, in the console's own styles.
function deskMock(size, scheme) {
  const fill = (text) => text.replaceAll("__DESKTOP__", String(size === "desktop")).replaceAll("__PHONE__", String(size === "phone"))
    .replaceAll("__LIGHT__", String(scheme === "light")).replaceAll("__DARK__", String(scheme === "dark"))
    .replaceAll("__FRAME__", `${size === "phone" ? "phone" : ""} ${scheme}`).replaceAll("__SCHEME__", scheme);
  const mock = fill(readFileSync(String(args.mock), "utf8"));
  const css = args.mockcss ? readFileSync(String(args.mockcss), "utf8") : "";
  const fit = `<script>for (const frame of document.querySelectorAll(".mail-frame")) { const f = frame.querySelector("iframe");
    const wide = frame.classList.contains("phone") ? 378 : 660; f.style.width = wide + "px";
    f.addEventListener("load", () => { const h = f.contentDocument.documentElement.scrollHeight; const k = Math.min(1, frame.clientWidth / wide);
      f.style.height = h + "px"; f.style.transform = "scale(" + k + ")"; frame.style.height = Math.ceil(h * k) + "px"; }); }</script>`;
  return readFileSync(path.join(root, "web/admin.html"), "utf8")
    .replace(/<script\b[^>]*>[\s\S]*?<\/script>/g, "")
    .replace("</style>", `${css}</style>`)
    .replace('<section data-section="announcements" aria-labelledby="h-announcements" hidden>', '<section data-section="announcements" aria-labelledby="h-announcements">')
    .replace('<a href="#announcements/write" data-tab-link="write">', '<a href="#announcements/write" data-tab-link="write" aria-current="page">')
    .replace('<div data-tab="write" hidden></div>', `<div data-tab="write">${mock}</div>`)
    .replace('<div id="gate" class="card">', '<div id="gate" class="card" hidden>')
    .replace('<div id="view" class="hide" hidden>', '<div id="view">')
    .replace("</body>", `${fit}</body>`);
}

const server = createServer(async (request, response) => {
  const url = new URL(request.url, origin);
  // A model's own picture, as the site serves it: from --relay (a local
  // relay_server, which reads it from storage as /m/ID.png does live).
  if (/^\/m\/[A-Za-z0-9_-]+\.png$/.test(url.pathname) && args.relay) {
    const got = await fetch(`${String(args.relay).replace(/\/+$/, "")}${url.pathname}`).catch(() => null);
    if (!got?.ok) return response.writeHead(404).end();
    return response.writeHead(200, { "content-type": "image/png" }).end(Buffer.from(await got.arrayBuffer()));
  }
  if (url.pathname.startsWith("/__mail/")) {
    const name = url.pathname.slice(8).replace(/\.html$/, "");
    if (!drawn[name]) return response.writeHead(404).end();
    return response.writeHead(200, { "content-type": TYPES[".html"] }).end(inScheme(drawn[name].html, url.searchParams.get("scheme")));
  }
  if (url.pathname === "/__desk.html" && args.mock) {
    return response.writeHead(200, { "content-type": TYPES[".html"] })
      .end(deskMock(url.searchParams.get("size"), url.searchParams.get("scheme")));
  }
  if (url.pathname.startsWith("/__shots/")) {
    const file = path.join(out, path.basename(url.pathname));
    if (!existsSync(file)) return response.writeHead(404).end();
    return response.writeHead(200, { "content-type": TYPES[path.extname(file)] || "application/octet-stream" }).end(readFileSync(file));
  }
  const file = path.join(root, "web", path.normalize(url.pathname).replace(/^(\.\.[/\\])+/, ""));
  if (!file.startsWith(path.join(root, "web")) || !existsSync(file)) return response.writeHead(404).end();
  response.writeHead(200, { "content-type": TYPES[path.extname(file)] || "application/octet-stream" }).end(readFileSync(file));
});
await new Promise((done) => server.listen(port, "127.0.0.1", done));

const browser = await launch({ signedOut: true });
const SIZES = { desktop: { width: 1280, height: 900 }, phone: { width: 390, height: 844 } };
const shots = [];
try {
  for (const name of Object.keys(drawn)) {
    for (const [size, viewport] of Object.entries(SIZES)) {
      for (const scheme of ["light", "dark"]) {
        const context = await browser.newContext({ viewport, colorScheme: scheme, deviceScaleFactor: size === "phone" ? 2 : 1,
          isMobile: size === "phone" });
        const page = await context.newPage();
        await page.goto(`${origin}/__mail/${name}.html`, { waitUntil: "load" });
        const file = `${name}-${size}-${scheme}.png`;
        await page.screenshot({ path: path.join(out, file), fullPage: true });
        shots.push({ group: "mail", name, size, scheme, file });
        await context.close();
      }
    }
  }
  if (args.desk || args.mock) {
    const session = args.session ? JSON.parse(readFileSync(String(args.session), "utf8")) : null;
    for (const [size, viewport] of Object.entries(SIZES)) {
      for (const scheme of ["light", "dark"]) {
        const context = await browser.newContext({ viewport, colorScheme: scheme, isMobile: size === "phone", hasTouch: size === "phone" });
        if (session) {
          await context.addInitScript(([key, value]) => { localStorage.setItem(key, value); }, [session.key, JSON.stringify(session.value)]);
        }
        const page = await context.newPage();
        await page.goto(args.mock ? `${origin}/__desk.html?size=${size}&scheme=${scheme}` : String(args.desk), { waitUntil: "load" });
        if (args.mock) await page.evaluate(() => document.querySelector('[data-section="announcements"]').scrollIntoView());
        await page.waitForSelector("#announce-mail-frame iframe", { timeout: 60000 }).catch(() => null);
        await page.waitForTimeout(2500);
        const file = `desk-${size}-${scheme}.png`;
        await page.screenshot({ path: path.join(out, file), fullPage: size === "desktop" });
        shots.push({ group: "desk", name: "desk", size, scheme, file });
        await context.close();
      }
    }
  }
  // A contact sheet a group: each picture under its name, light beside dark.
  for (const group of [...new Set(shots.map((one) => one.group))]) {
    const mine = shots.filter((one) => one.group === group);
    const html = `<!doctype html><style>body{margin:0;padding:24px;background:#d9dbdf;font:14px system-ui}
      .grid{display:grid;grid-template-columns:repeat(4,auto);gap:16px;align-items:start}
      figure{margin:0;background:#fff;padding:8px;border-radius:8px}figcaption{margin:0 0 6px;font-weight:600}
      img{display:block;max-height:1500px}img.desktop{width:640px}img.phone{width:300px}</style>
      <div class="grid">${mine.map((one) => `<figure><figcaption>${one.name} · ${one.size} · ${one.scheme}</figcaption>`
        + `<img class="${one.size}" src="/__shots/${one.file}"></figure>`).join("")}</div>`;
    writeFileSync(path.join(out, `${group}-sheet.html`), html);
    const context = await browser.newContext({ viewport: { width: 2000, height: 1200 } });
    const page = await context.newPage();
    await page.goto(`${origin}/__shots/${group}-sheet.html`, { waitUntil: "load" });
    await page.waitForTimeout(500);
    await page.screenshot({ path: path.join(out, `${group}-sheet.png`), fullPage: true });
    await context.close();
  }
} finally {
  await browser.close();
  server.close();
}
console.log(`mail_shots: ${shots.length} pictures in ${out}`);
