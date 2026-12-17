// The site's sign-in when the code's mail does not go (mailcause, 2026-12-17): the page's dialog, served
// with the real api/otp.js and Resend failing (tools/web/mail_fail_stand_in.mjs), at 1440 and 390, in
// each of the site's languages. A person who asks for a code that never left is told so, in their
// language, on the address step, and is never moved to the code's boxes as if it had gone. Then Resend
// takes it, and the same press moves on. Exits 1 on any FAIL; pictures in --out.
//
//   heavy node tools/web/mail_fail_flow.mjs --out=DIR [--port=17092]
import { launch } from "./browser.mjs";
import { serveMailFailing } from "./mail_fail_stand_in.mjs";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const out = args.out || "mail_fail_out";
mkdirSync(out, { recursive: true });
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const ENGLISH = "We could not send the email just now. Try again in a minute.";
// The words each language's page shows (web/<code>/words.json, the scripts' words it loads), read here so a
// change of them is a change of this check's bar too.
const WORDS = { en: ENGLISH };
for (const code of ["de", "fr", "es"]) WORDS[code] = JSON.parse(readFileSync(path.join(ROOT, `web/${code}/words.json`), "utf8"))[ENGLISH];

const served = await serveMailFailing({ port: Number(args.port) || 17092, resend: "unreached" });
const results = [];
let failed = 0;
const note = (what, ok, detail = "") => {
  results.push({ what, ok, detail });
  if (!ok) failed += 1;
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${detail ? `: ${typeof detail === "string" ? detail : JSON.stringify(detail)}` : ""}`);
};
const until = (page, test, ms = 8000) => page.waitForFunction(test, null, { timeout: ms, polling: 100 }).then(() => true, () => false);

const browser = await launch({ signedOut: true });
const said = (page) => page.evaluate(() => {
  const dialog = document.querySelector("dialog.sign-in");
  const words = dialog?.querySelector("form .said");
  return { open: Boolean(dialog?.open), said: words?.textContent?.trim() || "", tone: words?.dataset.tone || "",
    shown: Boolean(words?.checkVisibility?.()), boxes: Boolean(dialog?.querySelector(".code-boxes input")?.checkVisibility()),
    address: Boolean(dialog?.querySelector("input[type=email]")?.checkVisibility()), lang: document.documentElement.lang };
});

for (const [width, height] of [[1440, 900], [390, 844]]) {
  for (const code of ["en", "de", "fr", "es"]) {
    const context = await browser.newContext({ viewport: { width, height }, ...(width < 600 ? { isMobile: true, hasTouch: true } : {}) });
    const page = await context.newPage();
    const errors = [];
    page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));
    served.setResend(code === "fr" ? "limited" : code === "es" ? "broken" : "unreached");
    const before = served.asked.length;
    const logsBefore = served.logged.length;
    await page.goto(`${served.url}${code === "en" ? "" : `/${code}`}/faq`, { waitUntil: "load" });
    // A phone's header keeps Sign in in its menu (sirev_standin's phone case).
    if (width < 600) {
      await page.locator(".site-head .menu summary").tap();
      await page.locator(".site-head .menu a[data-account]").tap();
    } else {
      await page.locator(".site-head .nav a[data-account]").click();
    }
    const opened = await until(page, () => document.querySelector("dialog.sign-in")?.open);
    const tag = `${width} ${code}`;
    note(`${tag}: the sign-in dialog opens`, opened);
    await page.locator("dialog.sign-in input[type=email]").fill("delivered+mailcause@resend.dev");
    await page.locator("dialog.sign-in form.by-email button[type=submit]").click();
    await until(page, () => (document.querySelector("dialog.sign-in form .said")?.textContent || "").trim().length > 0);
    const now = await said(page);
    await page.screenshot({ path: path.join(out, `${width}_${code}_not_sent.png`) });
    note(`${tag}: told the code's mail did not go, in ${code}`, now.said === WORDS[code] && now.shown, now.said);
    note(`${tag}: said as a problem`, now.tone === "bad", now.tone);
    note(`${tag}: kept on the address, never moved to the code's boxes`, now.address && !now.boxes, now);
    note(`${tag}: Resend was asked, and the server logged why in one line`,
      served.asked.length > before && served.logged.slice(logsBefore).length === 1
      && /^mail sign-in code: not sent: (unreached: fetch failed \(ECONNREFUSED|Resend (429 rate_limit_exceeded|500 internal_server_error))/
        .test(served.logged[logsBefore] || ""), served.logged.slice(logsBefore));
    // Resend takes it now: the same press moves on to the code's boxes.
    if (code === "en") {
      served.setResend("ok");
      await page.locator("dialog.sign-in form.by-email button[type=submit]").click();
      const moved = await until(page, () => document.querySelector("dialog.sign-in .code-boxes input")?.checkVisibility());
      await page.screenshot({ path: path.join(out, `${width}_${code}_sent.png`) });
      note(`${tag}: asked again once Resend takes it, it moves on to the code`, moved);
    }
    note(`${tag}: no page errors`, errors.length === 0, errors);
    await context.close();
  }
}
await browser.close();
served.close();
writeFileSync(path.join(out, "results.json"), JSON.stringify({ failed, results }, null, 2));
console.log(`\n${failed ? `${failed} FAIL` : "0 FAIL"} of ${results.length}`);
process.exit(failed ? 1 : 0);
