// One look for every mail Brickworks sends (mailer1, 2026-12-09; docs/ANNOUNCE.md
// § One template). The owner: "a tasteful consistent Brickworks template used
// for all emails". Every mail is a list of blocks drawn here and nowhere else:
// the sign-in code (api/otp.js), the beta's and feedback's (api/_beta.js
// framedMail), news (api/_announce.js, and the desk's own designs), the
// comment digest (api/_comments.js), the owner's notifications and report
// digest (api/_notify.js, api/_trust.js), and the sign-in notices and the
// canary's alarm (api/_oc.js, api/_canary.js).
//
// What a mail is: the site's mark and name over a white card (the site's own
// panel), the words in the site's type stack with mail-safe fallbacks, one
// accent (the mark's yellow, on the one button), and under the card a foot:
// why it came, the unsubscribe link where the mail is news, the owner's postal
// address, and brickworks.diy. Drawn as tables, which Gmail, Apple Mail and
// Outlook (Word's renderer, given a fixed 600 px column) all lay out the same,
// every style inline; dark mode by prefers-color-scheme for the clients that
// honour it (Apple Mail, iOS, Outlook.com and its apps), whose classes the
// light inline styles stand behind. Each mail has its plain-text part, made
// from the same blocks.
//
// Blocks ({type, ...}):
//   heading    {text, level?: 1 | 2}
//   paragraph  {text, rich?}    rich: the owner's own words, **bold** and
//                               [label](https://... or /path) made so;
//                               anything else is shown as it was typed
//   note       {text, rich?, links?: [{label, href}]}   smaller, softer
//   button     {label, href}    the one accent
//   code       {code, label?}   a sign-in code: big, and copied as typed
//   picture    {src, alt, href?, width?, height?, caption?}
//   model      {name, by?, parts?, picture?, href}      a model's card, its
//                               picture and name the link (no button)
//   card       {title?, meta?, text?, quote?, href?, label?, kind?}  one
//                               item of a list (a comment, an event)
//   quote      {text, by?}      someone's words, set apart
//   pre        {text}           lines kept as they are (the canary's)
//   divider    {}

export const FONT = "ui-sans-serif,system-ui,-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif";
export const MONO = "ui-monospace,SFMono-Regular,Menlo,Consolas,'Liberation Mono',monospace";

/// The site's colours (web/site.css), as mail carries them: light inline,
/// dark in the <style> for the clients that ask for it.
export const LOOK = Object.freeze({
  page: "#f4f4f1", card: "#ffffff", ink: "#111317", soft: "#4b5260", faint: "#6b717b", line: "#e4e5e8",
  accent: "#f2cd37", onAccent: "#17130a", tint: "#fbf6dc", tintEdge: "#efe3a8", box: "#f6f7f9", ground: "#edeff4",
  dark: { page: "#0b0c0e", card: "#15171b", ink: "#f3f4f6", soft: "#b4b9c2", faint: "#8b929d", line: "#2a2e35",
    tint: "#221e0f", tintEdge: "#3d3517", box: "#1c1f24", ground: "#1d222a" },
});
/// The column: 600 wide, 40 of margin a side inside the card (20 on a phone).
export const WIDTH = 600;
const INNER = WIDTH - 2 * 40;

/// The site's address, for links in a mail: production's, never a preview's,
/// so a person is never sent to one.
export function siteOrigin(env = process.env) {
  return String(env.PUBLIC_ORIGIN || "").replace(/\/+$/, "") || "https://brickworks.diy";
}

export const escapeHtml = (text) => String(text ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;",
  '"': "&quot;", "'": "&#39;" })[c]);

/// [href] as a mail may link it: a path on this site made whole with
/// [origin], an https (or mailto) address as it is; null for anything else.
export function hrefOf(href, origin) {
  const given = String(href ?? "").trim();
  if (!given || /[\s<>"]/.test(given)) return null;
  if (given.startsWith("/") && !/^\/[/\\]/.test(given)) return `${String(origin || "").replace(/\/+$/, "")}${given}`;
  if (/^mailto:[^@\s]+@[^@\s]+$/i.test(given)) return given;
  try {
    const url = new URL(given);
    return url.protocol === "https:" && url.hostname && !url.username && !url.password ? url.href : null;
  } catch {
    return null;
  }
}

/// Words as HTML: escaped, lines kept. [rich]: the owner's own markup too,
/// **bold** and [label](link), a link only to an address hrefOf takes.
function inline(text, rich, origin) {
  let html = escapeHtml(String(text ?? ""));
  if (rich) {
    html = html.replace(/\[([^\]\n]{1,200})\]\(([^)\s]{1,500})\)/g, (all, label, link) => {
      const to = hrefOf(link.replace(/&amp;/g, "&"), origin);
      return to ? `<a href="${escapeHtml(to)}" class="bw-ink" style="color:inherit;text-decoration:underline">${label}</a>` : all;
    }).replace(/\*\*([^*\n]{1,300})\*\*/g, "<strong>$1</strong>");
  }
  return html.replace(/\r?\n/g, "<br>");
}

/// The same words as plain text: [label](link) said as "label (link)".
function plainOf(text, rich, origin) {
  const words = String(text ?? "");
  if (!rich) return words;
  return words.replace(/\[([^\]\n]{1,200})\]\(([^)\s]{1,500})\)/g, (all, label, link) => {
    const to = hrefOf(link, origin);
    return to ? `${label} (${to})` : all;
  }).replace(/\*\*([^*\n]{1,300})\*\*/g, "$1");
}

const font = (weight, size, line, family = FONT) => `font-family:${family};font-size:${size}px;line-height:${line}px;font-weight:${weight}`;
/// One row of the card: [inner] with the card's margins, [gap] under it.
const row = (inner, gap = 16, extra = "") => `<tr><td class="bw-pad" style="padding:0 40px ${gap}px 40px${extra}">${inner}</td></tr>`;

/// A button: a cell of the accent with its link inside, which Outlook draws
/// as a block of colour where it ignores the link's padding.
export function buttonHtml(label, href, { small = false } = {}) {
  const pad = small ? "9px 16px" : "13px 22px";
  return `<table role="presentation" border="0" cellpadding="0" cellspacing="0" style="border-collapse:separate"><tr>`
    + `<td bgcolor="${LOOK.accent}" style="background:${LOOK.accent};border-radius:10px;mso-padding-alt:${pad}">`
    + `<a href="${escapeHtml(href)}" style="display:inline-block;padding:${pad};${font(650, small ? 14 : 16, 20)};color:${LOOK.onAccent};`
    + `text-decoration:none;border-radius:10px;mso-padding-alt:0">${escapeHtml(label)}</a></td></tr></table>`;
}

/// Each block's HTML (a row of the card) and its plain text.
function blockOf(block, origin) {
  const b = block && typeof block === "object" ? block : {};
  switch (b.type) {
    case "heading": {
      const two = Number(b.level) === 2;
      return { html: row(`<h${two ? 2 : 1} class="bw-ink${two ? "" : " bw-h1"}" style="margin:0;${font(700, two ? 18 : 24, two ? 26 : 31)};`
        + `color:${LOOK.ink};letter-spacing:-0.01em">${inline(b.text, false, origin)}</h${two ? 2 : 1}>`, two ? 10 : 16),
      text: String(b.text ?? "") };
    }
    case "paragraph":
      return { html: row(`<p class="bw-ink" style="margin:0;${font(400, 16, 26)};color:${LOOK.ink}">${inline(b.text, b.rich, origin)}</p>`),
        text: plainOf(b.text, b.rich, origin) };
    case "note": {
      const links = (Array.isArray(b.links) ? b.links : []).map((one) => ({ label: one?.label, href: hrefOf(one?.href, origin) }))
        .filter((one) => one.label && one.href);
      const html = [b.text ? inline(b.text, b.rich, origin) : "", ...links.map((one) => `<a href="${escapeHtml(one.href)}" class="bw-soft" `
        + `style="color:${LOOK.soft};text-decoration:underline">${escapeHtml(one.label)}</a>`)].filter(Boolean).join(" &middot; ");
      return { html: row(`<p class="bw-soft" style="margin:0;${font(400, 14, 21)};color:${LOOK.soft}">${html}</p>`),
        text: [b.text ? plainOf(b.text, b.rich, origin) : "", ...links.map((one) => `${one.label}: ${one.href}`)].filter(Boolean).join("\n") };
    }
    case "button": {
      const href = hrefOf(b.href, origin);
      if (!href || !b.label) return null;
      return { html: row(buttonHtml(b.label, href), 20, ";padding-top:4px"), text: `${b.label}: ${href}` };
    }
    case "code": {
      const code = String(b.code ?? "");
      return { html: row(`<table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0" style="border-collapse:separate"><tr>`
        + `<td class="bw-tint" align="center" bgcolor="${LOOK.tint}" style="background:${LOOK.tint};border:1px solid ${LOOK.tintEdge};`
        + `border-radius:12px;padding:22px 12px">`
        + (b.label ? `<p class="bw-soft" style="margin:0 0 6px;${font(600, 13, 18)};color:${LOOK.soft};letter-spacing:0.04em">${escapeHtml(b.label)}</p>` : "")
        + `<p class="bw-ink bw-code" style="margin:0;${font(700, 38, 46, MONO)};letter-spacing:0.2em;color:${LOOK.ink}">`
        + `${escapeHtml(code)}</p></td></tr></table>`, 20), text: `${b.label ? `${b.label}: ` : ""}${code}` };
    }
    case "picture": {
      const src = hrefOf(b.src, origin);
      if (!src) return null;
      const width = Math.min(INNER, Number(b.width) || INNER);
      const img = `<img src="${escapeHtml(src)}" alt="${escapeHtml(b.alt || "")}" width="${width}" style="display:block;width:100%;`
        + `max-width:${width}px;height:auto;border:0;border-radius:12px;outline:none;text-decoration:none">`;
      const href = hrefOf(b.href, origin);
      const caption = b.caption ? `<p class="bw-soft" style="margin:8px 0 0;${font(400, 13, 19)};color:${LOOK.soft}">${escapeHtml(b.caption)}</p>` : "";
      return { html: row(`${href ? `<a href="${escapeHtml(href)}" style="text-decoration:none">${img}</a>` : img}${caption}`, 20),
        text: [b.alt ? `[${b.alt}]` : "", href || "", b.caption || ""].filter(Boolean).join(" ") };
    }
    case "model": {
      const href = hrefOf(b.href, origin);
      const picture = hrefOf(b.picture, origin);
      if (!href || !b.name) return null;
      const by = b.by ? `by @${String(b.by).replace(/^@/, "")}` : "";
      const facts = [by, Number(b.parts) > 0 ? `${Number(b.parts).toLocaleString("en-US")} parts` : ""].filter(Boolean).join(" · ");
      return { html: row(`<table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0" class="bw-line" `
        + `style="border-collapse:separate;border:1px solid ${LOOK.line};border-radius:14px">`
        + (picture ? `<tr><td class="bw-ground" bgcolor="${LOOK.ground}" style="background:${LOOK.ground};border-radius:13px 13px 0 0;padding:0">`
          + `<a href="${escapeHtml(href)}" style="text-decoration:none"><img src="${escapeHtml(picture)}" alt="${escapeHtml(b.name)}" width="${INNER - 2}" `
          + `style="display:block;width:100%;max-width:${INNER - 2}px;height:auto;border:0;border-radius:13px 13px 0 0"></a></td></tr>` : "")
        + `<tr><td style="padding:16px 18px 18px"><p class="bw-ink" style="margin:0;${font(700, 17, 24)};color:${LOOK.ink}">`
        + `<a href="${escapeHtml(href)}" class="bw-ink" style="color:${LOOK.ink};text-decoration:none">${escapeHtml(b.name)}</a></p>`
        // Its picture and its name are the link, never a button of its own:
        // the mail's one accent is its one button (weekly, 2026-12-09: four
        // cards made five yellow buttons).
        + (facts ? `<p class="bw-soft" style="margin:2px 0 0;${font(400, 14, 20)};color:${LOOK.soft}">${escapeHtml(facts)}</p>` : "")
        + `</td></tr></table>`, 20),
      text: `${b.name}${facts ? ` (${facts})` : ""}: ${href}` };
    }
    case "card": {
      const href = hrefOf(b.href, origin);
      const parts = [];
      if (b.title) parts.push(`<p class="bw-ink" style="margin:0 0 2px;${font(650, 15, 22)};color:${LOOK.ink}">${inline(b.title, false, origin)}</p>`);
      if (b.meta) parts.push(`<p class="bw-faint" style="margin:0 0 6px;${font(400, 13, 19)};color:${LOOK.faint}">${inline(b.meta, false, origin)}</p>`);
      if (b.text) parts.push(`<p class="bw-ink" style="margin:0 0 6px;${font(400, 15, 22)};color:${LOOK.ink}">${inline(b.text, false, origin)}</p>`);
      if (b.quote) parts.push(`<p class="bw-soft" style="margin:0 0 6px;${font(400, 15, 22)};color:${LOOK.soft}">“${inline(b.quote, false, origin)}”</p>`);
      if (href) parts.push(`<p style="margin:4px 0 0;${font(600, 14, 20)}"><a href="${escapeHtml(href)}" class="bw-ink" style="color:${LOOK.ink};`
        + `text-decoration:underline">${escapeHtml(b.label || "See it")}</a></p>`);
      return { html: row(`<table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0" class="bw-box" `
        + `bgcolor="${LOOK.box}" style="border-collapse:separate;background:${LOOK.box};border:1px solid ${LOOK.line};border-radius:12px"`
        + `${b.kind ? ` data-kind="${escapeHtml(b.kind)}"` : ""}><tr><td style="padding:12px 16px">${parts.join("")}</td></tr></table>`, 10),
      text: [b.title, b.meta, b.text, b.quote ? `“${b.quote}”` : "", href].filter(Boolean).map((line, at) => (at ? `  ${line}` : `- ${line}`)).join("\n") };
    }
    case "quote":
      return { html: row(`<table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0"><tr>`
        + `<td width="3" bgcolor="${LOOK.accent}" style="background:${LOOK.accent};width:3px;font-size:0;line-height:0">&nbsp;</td>`
        + `<td style="padding:2px 0 2px 14px"><p class="bw-soft" style="margin:0;${font(400, 15, 23)};color:${LOOK.soft}">${inline(b.text, false, origin)}</p>`
        + (b.by ? `<p class="bw-faint" style="margin:4px 0 0;${font(400, 13, 19)};color:${LOOK.faint}">${escapeHtml(b.by)}</p>` : "")
        + `</td></tr></table>`), text: `${String(b.text ?? "").split("\n").map((line) => `> ${line}`).join("\n")}${b.by ? `\n  ${b.by}` : ""}` };
    case "pre":
      return { html: row(`<pre class="bw-box bw-ink" style="margin:0;padding:12px 14px;background:${LOOK.box};border:1px solid ${LOOK.line};`
        + `border-radius:10px;${font(400, 13, 19, MONO)};color:${LOOK.ink};white-space:pre-wrap;word-break:break-word">${escapeHtml(b.text)}</pre>`),
      text: String(b.text ?? "") };
    case "divider":
      return { html: row(`<div class="bw-rule" style="height:1px;line-height:1px;font-size:0;background:${LOOK.line}">&nbsp;</div>`, 20, ";padding-top:4px"),
        text: "----" };
    default:
      return null;
  }
}

const DARK = LOOK.dark;
/// The dark set, for prefers-color-scheme and Outlook.com's [data-ogsc].
const darkRules = (pre) => [
  `${pre}.bw-page{background:${DARK.page}!important}`,
  `${pre}.bw-card{background:${DARK.card}!important;border-color:${DARK.line}!important}`,
  `${pre}.bw-ink{color:${DARK.ink}!important}`, `${pre}.bw-soft{color:${DARK.soft}!important}`, `${pre}.bw-faint{color:${DARK.faint}!important}`,
  `${pre}.bw-line{border-color:${DARK.line}!important}`, `${pre}.bw-rule{background:${DARK.line}!important}`,
  `${pre}.bw-tint{background:${DARK.tint}!important;border-color:${DARK.tintEdge}!important}`,
  `${pre}.bw-box{background:${DARK.box}!important;border-color:${DARK.line}!important}`,
  `${pre}.bw-ground{background:${DARK.ground}!important}`,
].join("");

const STYLE = `:root{color-scheme:light dark;supported-color-schemes:light dark}`
  + `body{margin:0!important;padding:0!important;width:100%!important;-webkit-text-size-adjust:100%;-ms-text-size-adjust:100%}`
  + `table,td{mso-table-lspace:0pt;mso-table-rspace:0pt}img{-ms-interpolation-mode:bicubic}`
  + `a[x-apple-data-detectors]{color:inherit!important;text-decoration:none!important}`
  + `@media (max-width:620px){.bw-pad{padding-left:20px!important;padding-right:20px!important}`
  + `.bw-h1{font-size:22px!important;line-height:29px!important}.bw-code{font-size:32px!important;letter-spacing:0.14em!important}}`
  + `@media (prefers-color-scheme:dark){${darkRules("")}}${darkRules("[data-ogsc] ")}`;

/// A mail in the template: {subject, html, text}.
///   subject, preheader (the line a mail list shows after the subject),
///   label (a word at the head's right: "News", "Sign in", "For the owner"),
///   blocks, foot: {why, unsubscribe (a page), links: [{label, href}],
///   address (lines)}, origin (where its links go).
export function mailOf({ subject, preheader = "", label = "", blocks = [], foot = {}, origin = "https://brickworks.diy" }) {
  const site = String(origin || "https://brickworks.diy").replace(/\/+$/, "");
  const drawn = blocks.map((one) => blockOf(one, site)).filter(Boolean);
  const unsubscribe = hrefOf(foot.unsubscribe, site);
  const links = (Array.isArray(foot.links) ? foot.links : []).map((one) => ({ label: one?.label, href: hrefOf(one?.href, site) }))
    .filter((one) => one.label && one.href);
  const address = String(foot.address || "").split("\n").map((line) => line.trim()).filter(Boolean);
  const host = site.replace(/^https?:\/\//, "");
  const footLine = (inner, gap = 6) => `<p class="bw-faint" style="margin:0 0 ${gap}px;${font(400, 13, 20)};color:${LOOK.faint}">${inner}</p>`;
  const footLink = (text, href) => `<a href="${escapeHtml(href)}" class="bw-faint" style="color:${LOOK.faint};text-decoration:underline">${escapeHtml(text)}</a>`;
  const feet = [
    ...(foot.why || unsubscribe ? [footLine([foot.why ? escapeHtml(foot.why) : "", unsubscribe ? footLink("Unsubscribe", unsubscribe) : ""]
      .filter(Boolean).join(" "))] : []),
    ...(links.length ? [footLine(links.map((one) => footLink(one.label, one.href)).join(" &middot; "))] : []),
    ...(address.length ? [footLine(address.map(escapeHtml).join("<br>"))] : []),
    footLine(`Brickworks &middot; ${footLink(host, site)}`, 0),
  ];
  // The preheader, then enough blank characters that no client pulls the
  // body's first words in after it.
  const pre = String(preheader || "").trim();
  const hidden = pre ? `<div style="display:none;font-size:1px;line-height:1px;max-height:0;max-width:0;opacity:0;overflow:hidden;mso-hide:all">`
    + `${escapeHtml(pre)}${"&#8199;&#65279;&#847; ".repeat(60)}</div>` : "";
  const mark = `${site}/mail-mark.png`;
  const html = `<!doctype html>
<html lang="en" xmlns="http://www.w3.org/1999/xhtml" xmlns:v="urn:schemas-microsoft-com:vml" xmlns:o="urn:schemas-microsoft-com:office:office">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="x-apple-disable-message-reformatting">
<meta name="format-detection" content="telephone=no,date=no,address=no,email=no,url=no">
<meta name="color-scheme" content="light dark">
<meta name="supported-color-schemes" content="light dark">
<title>${escapeHtml(subject)}</title>
<!--[if mso]><noscript><xml><o:OfficeDocumentSettings><o:PixelsPerInch>96</o:PixelsPerInch></o:OfficeDocumentSettings></xml></noscript><![endif]-->
<style>${STYLE}</style>
</head>
<body class="bw-page" style="margin:0;padding:0;background:${LOOK.page};word-spacing:normal">
${hidden}
<table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0" class="bw-page" bgcolor="${LOOK.page}" style="background:${LOOK.page}">
<tr><td align="center" style="padding:28px 12px 32px">
<!--[if mso]><table role="presentation" width="${WIDTH}" align="center" border="0" cellpadding="0" cellspacing="0"><tr><td><![endif]-->
<table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0" style="max-width:${WIDTH}px;margin:0 auto">
<tr><td style="padding:0 4px 16px">
<table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0"><tr>
<td valign="middle" style="width:30px;padding-right:10px"><a href="${escapeHtml(site)}" style="text-decoration:none"><img src="${escapeHtml(mark)}" width="28" height="28" alt="" style="display:block;width:28px;height:28px;border:0"></a></td>
<td valign="middle"><a href="${escapeHtml(site)}" class="bw-ink" style="${font(700, 17, 22)};color:${LOOK.ink};text-decoration:none;letter-spacing:-0.01em">Brickworks</a></td>
${label ? `<td valign="middle" align="right" class="bw-faint" style="${font(500, 13, 18)};color:${LOOK.faint}">${escapeHtml(label)}</td>` : ""}
</tr></table>
</td></tr>
<tr><td class="bw-card" bgcolor="${LOOK.card}" style="background:${LOOK.card};border:1px solid ${LOOK.line};border-radius:16px">
<table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0">
<tr><td style="height:36px;font-size:0;line-height:0">&nbsp;</td></tr>
${drawn.map((one) => one.html).join("\n")}
<tr><td style="height:20px;font-size:0;line-height:0">&nbsp;</td></tr>
</table>
</td></tr>
<tr><td class="bw-pad" style="padding:20px 4px 0">
${feet.join("\n")}
</td></tr>
</table>
<!--[if mso]></td></tr></table><![endif]-->
</td></tr>
</table>
</body>
</html>`;
  const body = drawn.map((one) => one.text).filter(Boolean).join("\n\n");
  const tail = [
    ...(foot.why ? [foot.why] : []),
    ...(unsubscribe ? [`Unsubscribe: ${unsubscribe}`] : []),
    ...links.map((one) => `${one.label}: ${one.href}`),
    ...(address.length ? ["", ...address, ""] : []),
    `Brickworks · ${site}`,
  ].join("\n");
  return { subject: String(subject ?? ""), html, text: `${body}\n\n-- \n${tail}`.replace(/\n{3,}/g, "\n\n") };
}

/// Plain words (paragraphs split on a blank line) as paragraph blocks: for a
/// mail that was only ever text (a sign-in notice).
export function paragraphsOf(words) {
  return String(words ?? "").split(/\n{2,}/).map((one) => one.trim()).filter(Boolean).map((text) => ({ type: "paragraph", text }));
}
