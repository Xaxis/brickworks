// Every page of the site and the states each is left in, for the checks
// that visit them all: design_flow.mjs (does every control look right)
// and a11y_flow.mjs (can everyone use it). One list, so a page added for
// one is judged by both.
//
//   import { onDeployment, sitePages, visit } from "./site_pages.mjs";
//   const PAGES = sitePages({ remote });
//   const remoteDb = await onDeployment(PAGES, remote, headers);
//   const context = await visit(browser, one, { width, theme, signedIn, web, api, remote, headers, remoteDb });
//
// Each page: where it is, what it waits for before it is judged (ready),
// and what it opens (open), which returns the states it left the page in
// as [label, the part to judge, or null for the whole page]. A label
// ending "(missing)" fails: what was to be opened was not there. open is
// given { width, signedIn, judge }: judge(what, scope) judges a state
// there and then, for one that does not last (First steps' own steps).
// local: the stand-in's alone; signedInOnly, dialogOnly, askAge, admin,
// nobody and fresh say how the page is visited (design_stand_in.mjs).
import * as stand from "./design_stand_in.mjs";

const AUTHORIZE = "/oauth/authorize?response_type=code&client_id=design-flow&redirect_uri="
  + encodeURIComponent("https://claude.ai/api/mcp/auth_callback")
  + "&state=s1&code_challenge=E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM&code_challenge_method=S256";

export const until = (page, test, ms = 8000) => page.waitForFunction(test, null, { timeout: ms }).then(() => true, () => false);

/// The pages, as visited here (remote "") or on a deployment.
export function sitePages({ remote = "" } = {}) {
  return [
    { name: "home", path: "/" },
    { name: "gallery", path: "/gallery",
      ready: (page) => until(page, () => document.querySelectorAll("#models .model").length > 0),
      // Filters, a sheet over the cards at every width (docs/SOCIAL.md U3).
      open: async (page) => {
        await page.click("#filters summary");
        return [["filters", "#filters"]];
      } },
    // The gallery's Builds tab (/builds, web/gallery.js): photos of real
    // builds as the gallery's cards, newest first.
    { name: "builds", path: "/builds",
      ready: (page) => until(page, () => ["ready", "none"].includes(document.documentElement.dataset.builds)) },
    // The gallery's Sets and Minifigures tabs (/library, /minifigures):
    // shelves of their own (sitefixB), each card with Have and Want.
    { name: "sets", path: "/library",
      ready: (page) => until(page, () => ["ready", "none"].includes(document.documentElement.dataset.library)
        && document.querySelectorAll("#models .model").length > 0) },
    { name: "minifigures", path: "/minifigures",
      ready: (page) => until(page, () => ["ready", "none"].includes(document.documentElement.dataset.figs)
        && document.querySelectorAll("#models .model").length > 0) },
    { name: "model", path: `/m/${stand.MODEL_ID}`,
      // The comments listed (in their tab, unseen until it is chosen:
      // pagekit), and signed out Report it made live in More. On a
      // deployment the page is its own model, whose comments the stand-in
      // answering the API has none of: there, the comments asked and either
      // listed or said why not, in their place with Retry (p.state, the one
      // loading pattern, since 39add5d66) or on the status line.
      ready: (page, { signedIn }) => until(page, signedIn
        ? (remote ? () => !document.querySelector("#comments .comments-body")?.hidden
          || Boolean(document.querySelector("#comments .comments-said")?.textContent)
          || Boolean(document.querySelector("#comments p.state[role=alert]:not([hidden])")?.textContent)
          : () => !document.querySelector("#comments .comments-body")?.hidden)
        : () => !document.querySelector('[data-report="this model"]')?.hidden),
      open: async (page, { signedIn, judge }) => {
        // Share's sheet (web/model-page.js, docs/SOCIAL.md U14): the link and
        // the embed code, judged open, then closed as a person closes it.
        await page.click("#marks [data-share]");
        const sheet = await until(page, () => document.querySelector("dialog.share-sheet[open]"));
        await page.waitForTimeout(200);
        await judge(sheet ? "share" : "share (missing)", "dialog.share-sheet");
        if (sheet) {
          await page.keyboard.press("Escape");
          await until(page, () => !document.querySelector("dialog.share-sheet[open]"));
        }
        if (!signedIn) {
          await page.click("#more > summary");
          const shown = await until(page, () => document.querySelector("#more[open]"));
          // Judged open, before Report's dialog covers it: the menu, as
          // every other More is. The side under it is judged closed; judged
          // open, axe failed a pill the menu drops over ("In 1 collection")
          // for the sliver left showing under it (site324).
          if (!shown) return [["more (missing)", "#more"]];
          await page.waitForTimeout(200);
          await judge("more", "#more");
          await page.click('[data-report="this model"]');
          const opened = await until(page, () => document.querySelector("dialog.report[open]"));
          return [[opened ? "report" : "report (missing)", "dialog.report"]];
        }
        // Save: the card's control (web/keep.js, lists2a), its arrow's
        // panel of your lists, Saved first; judged open, then closed.
        await page.click("#marks .keep [data-keep-more]");
        const saved = await until(page, () => document.querySelector("dialog.keep-panel[open]"));
        await page.waitForTimeout(200);
        await judge(saved ? "save" : "save (missing)", "dialog.keep-panel");
        if (saved) {
          await page.keyboard.press("Escape");
          await until(page, () => !document.querySelector("dialog.keep-panel[open]"));
        }
        const states = [];
        // Add a photo is in the Builds tab (pagekit): chosen first.
        await page.click('#page-tabs [data-tab="builds"]');
        const add = page.locator("[data-add-build]");
        if (await add.isVisible().catch(() => false)) {
          await add.click();
          const opened = await until(page, () => !document.querySelector("form.build-form")?.hidden);
          states.push([opened ? "add a photo" : "add a photo (missing)", "#builds"]);
        } else states.push(["add a photo (missing)", "#builds"]);
        return states;
      } },
    // A designer's own model in the gallery, signed in: Enter this month's
    // challenge, and its dialog (web/model-page.js enterDialog). Here only:
    // a deployment has no model of the stand-in's account.
    { name: "model-mine", path: "/m/SamModel01", signedInOnly: true,
      ready: (page) => until(page, () => document.querySelector("button[data-enter]")),
      open: async (page) => {
        await page.click("button[data-enter]");
        const opened = await until(page, () => document.querySelector("dialog.enter[open]"));
        return [[opened ? "enter" : "enter (missing)", "dialog.enter"]];
      } },
    { name: "model-older", path: `/m/${stand.MODEL_ID}/v/1` },
    // A model nobody has remixed or liked yet, as most of the live gallery
    // is: its page says no count of none ("0 remixes").
    { name: "model-quiet", path: "/m/DesignFox1", local: true },
    { name: "embed", path: `/m/${stand.MODEL_ID}/embed` },
    // A Build together link's own page (invitepage), on the stand-in's one
    // live link: the build, who invites and Join the build.
    { name: "together", path: `/together/${stand.INVITE_SECRET}`, local: true,
      ready: (page) => until(page, () => (window.brickworksInvite || {}).state === "invited") },
    // Judged once More like (web/follow.js) has asked who is alike, drawn
    // or not; a profile with no model in the gallery has no such section.
    { name: "person", path: `/u/${stand.HANDLE}`,
      ready: (page) => until(page, () => !document.querySelector("[data-alike]") || Boolean(document.documentElement.dataset.alike)) },
    // A person's other tabs (api/people.js profilePage, docs/SOCIAL.md U5):
    // photos of real builds in columns, and collections as cards; the house
    // account, credited "Brickworks" as the live gallery's models are, and
    // somebody with nothing yet, whose one section, Models (a heading, not a
    // row of one tab), says what goes there (an empty tab is not offered on
    // somebody else's page). Its More
    // menu open. Here only: the stand-in's people.
    { name: "person-builds", path: `/u/${stand.HANDLE}?tab=builds`, local: true },
    { name: "person-lists", path: `/u/${stand.HANDLE}?tab=lists`, local: true,
      open: async (page) => {
        await page.click(".profile-head .more-menu summary");
        const opened = await until(page, () => document.querySelector(".profile-head .more-menu[open]"));
        return [[opened ? "more" : "more (missing)", ".profile-head .more-menu"]];
      } },
    { name: "person-house", path: "/u/brickworks?tests=1", local: true },
    // The models Robin liked, which Robin chose to show (supabase/avatars.sql):
    // a Likes tab of their cards, and Robin's own picture as the avatar.
    { name: "person-likes", path: `/u/${stand.HANDLE}?tab=likes`, local: true },
    { name: "person-new", path: "/u/new-here", local: true },
    // A public collection (docs/SOCIAL.md U11): its cover, Follow (Following,
    // signed in as Sam, who follows it) and its count, Share and More. On a
    // deployment, whose collection the stand-in does not know, Follow is
    // not waited for.
    { name: "collection", path: `/c/${stand.LIST_ID}`,
      ready: (page, { signedIn }) => (signedIn && !remote ? until(page, () => document.querySelector("[data-follow-list]")?.hidden === false) : true),
      open: async (page) => {
        await page.click(".list-head .more-menu summary");
        const opened = await until(page, () => document.querySelector(".list-head .more-menu[open]"));
        return [[opened ? "more" : "more (missing)", ".list-head .more-menu"]];
      } },
    // The gallery's Lists tab (/gallery-lists, web/collections.js, walk256
    // W12; Collections at /collections until lists2a): their cards, each
    // with Follow once signed in.
    { name: "collections", path: "/gallery-lists",
      ready: (page, { signedIn }) => until(page, signedIn && !remote
        ? () => [...document.querySelectorAll("button[data-follow-list]")].some((button) => !button.hidden)
        : () => ["ready", "none"].includes(document.documentElement.dataset.collections)) },
    { name: "collections-followed", path: "/gallery-lists?sort=followed", local: true,
      ready: (page) => until(page, () => ["ready", "none"].includes(document.documentElement.dataset.collections)) },
    { name: "challenge", path: "/challenge",
      ready: (page) => until(page, () => document.documentElement.dataset.challenge === "open") },
    // A challenge that ran, on its own page (supabase/challenge_year.sql):
    // its winner's card, under the crumbs back to the hub.
    { name: "challenge-past", path: "/challenge?id=2", local: true,
      ready: (page) => until(page, () => document.documentElement.dataset.challenge === "ended") },
    // The feed as posts with pictures (docs/SOCIAL.md U9): signed in, what
    // the people Sam follows made, and designers to follow beside it; signed
    // out and following nobody, Latest on Brickworks too.
    { name: "feed", path: "/feed",
      ready: (page, { signedIn }) => (signedIn
        ? until(page, () => document.documentElement.dataset.feed === "ready" && document.querySelectorAll(".feed-row").length > 0)
        : until(page, () => document.documentElement.dataset.feed === "signed-out" && document.querySelectorAll("#latest .model").length > 0)) },
    { name: "feed-nobody", path: "/feed", nobody: true, signedInOnly: true, local: true,
      ready: (page) => until(page, () => document.documentElement.dataset.feed === "ready"
        && document.querySelectorAll("#latest .model").length > 0) },
    // Notifications (docs/SOCIAL.md U7): a group a model, with its picture;
    // and signed in, the account menu open from the avatar (Menu on a phone).
    { name: "notifications", path: "/notifications",
      ready: (page, { signedIn }) => (signedIn ? until(page, () => document.querySelectorAll("#groups .notice").length > 0)
        : until(page, () => document.documentElement.dataset.notifications === "signed-out")),
      open: async (page, { signedIn }) => {
        if (!signedIn) return [];
        const where = (page.viewportSize()?.width || 1280) <= 860 ? ".site-head .menu" : ".site-head .account-menu";
        await page.click(`${where} summary`);
        const opened = await page.waitForFunction((at) => document.querySelector(`${at}[open] .account-part`), where,
          { timeout: 8000 }).then(() => true, () => false);
        return [[opened ? "account menu" : "account menu (missing)", where]];
      } },
    // Your lists (docs/LISTS.md): signed in, a list of yours with its
    // cards and each card's Save; its Edit and New list dialogs; and a
    // card's panel of every list (web/keep.js). Signed out, the way in.
    { name: "lists", path: remote ? "/lists" : "/lists?list=SamListAa1",
      ready: (page, { signedIn }) => until(page, signedIn ? () => document.documentElement.dataset.lists === "ready"
        : () => document.documentElement.dataset.lists === "signed-out"),
      open: async (page, { signedIn, judge }) => {
        if (!signedIn) return [];
        await page.click((page.viewportSize()?.width || 1280) < 900 ? "#new-list-pick" : "#new-list");
        const made = await until(page, () => document.querySelector("dialog.lists-dialog[open]"));
        await page.waitForTimeout(200);
        await judge(made ? "new list" : "new list (missing)", "dialog.lists-dialog");
        if (made) await page.keyboard.press("Escape");
        if (remote) return [];
        await page.click("#items .model .keep [data-keep-more]");
        const panel = await until(page, () => document.querySelector("dialog.keep-panel[open] .keep-row"));
        await page.waitForTimeout(200);
        return [[panel ? "a card's lists" : "a card's lists (missing)", "dialog.keep-panel"]];
      } },
    // Your profile (docs/SOCIAL.md U6): your page's head and its first tab;
    // Edit profile's dialog; and the tabs only you see, each its own page.
    // Signed out, the page with its own Sign in, which opens the sign-in
    // over it (sifix, 2026-11-15: by itself only when asked, ?sign-in).
    { name: "account", path: "/profile",
      ready: (page, { signedIn }) => (signedIn ? until(page, () => document.documentElement.dataset.profile === "ready")
        : until(page, () => document.documentElement.dataset.profile === "signed-out"
          && document.getElementById("sign-in")?.checkVisibility())),
      open: async (page, { signedIn }) => {
        if (signedIn) {
          await page.click("#edit");
          const opened = await until(page, () => document.querySelector("dialog#edit-dialog[open]")
            && document.querySelector("#name")?.value);
          return [[opened ? "edit" : "edit (missing)", "dialog#edit-dialog"]];
        }
        await page.click("#sign-in");
        if (!(await until(page, () => document.querySelector("dialog.sign-in[open]")))) return [["sign-in (missing)", "dialog.sign-in"]];
        const states = [["sign-in", "dialog.sign-in"]];
        await page.fill("dialog.sign-in input", stand.EMAIL);
        await page.click('dialog.sign-in button[type="submit"]');
        const coded = await until(page, () => /code sent/.test(document.querySelector("dialog.sign-in label")?.textContent || ""));
        states.push([coded ? "sign-in code" : "sign-in code (missing)", "dialog.sign-in"]);
        return states;
      } },
    // A picture of your own as your avatar (web/picture.js): one chosen in
    // Edit profile opens the circle to crop it to. Here only: the picture is
    // made here, and sent nowhere.
    { name: "account-picture", path: "/profile", signedInOnly: true, local: true,
      ready: (page) => until(page, () => document.documentElement.dataset.profile === "ready"),
      open: async (page) => {
        await page.click("#edit");
        if (!(await until(page, () => document.querySelector("dialog#edit-dialog[open]")))) return [["edit (missing)", "dialog#edit-dialog"]];
        await page.setInputFiles("#avatar-file", { name: "me.jpg", mimeType: "image/jpeg", buffer: stand.PORTRAIT });
        const opened = await until(page, () => document.querySelector("dialog#crop-dialog[open]")
          && document.querySelector("#crop")?.dataset.zoom);
        return [[opened ? "crop" : "crop (missing)", "dialog#crop-dialog"]];
      } },
    { name: "account-saved", path: "/profile?tab=saved", signedInOnly: true,
      ready: (page) => until(page, () => document.documentElement.dataset.profile === "ready"
        && document.querySelectorAll("#favourites .model").length > 0) },
    { name: "account-sets", path: "/profile?tab=sets", signedInOnly: true,
      ready: (page) => until(page, () => document.documentElement.dataset.profile === "ready") },
    { name: "account-insights", path: "/profile?tab=insights", signedInOnly: true,
      ready: (page) => until(page, () => document.documentElement.dataset.profile === "ready") },
    // Your level on each track (supabase/achievements.sql), a tile each.
    { name: "account-achievements", path: "/profile?tab=achievements", signedInOnly: true,
      ready: (page) => until(page, () => document.documentElement.dataset.profile === "ready"
        && document.querySelectorAll("#achievements li").length > 0) },
    // Your settings, apart from your profile (docs/SOCIAL.md U6): the same
    // rows the account page ended with.
    { name: "settings", path: "/settings",
      ready: (page, { signedIn }) => (signedIn ? until(page, () => document.documentElement.dataset.settings === "ready")
        : until(page, () => document.documentElement.dataset.settings === "signed-out")),
      open: async (page, { signedIn }) => {
        if (!signedIn) return [];
        await page.click("#delete-part summary");
        const opened = await until(page, () => document.querySelector("#delete-part details[open]"));
        return [[opened ? "delete" : "delete (missing)", "#delete-part"]];
      } },
    // The age question, which a signed-in page asks once of an account that
    // has not answered it: the owner's example. Only the dialog is judged.
    { name: "age", path: "/profile", askAge: true, signedInOnly: true, dialogOnly: true,
      open: async (page) => {
        const opened = await until(page, () => document.querySelector("dialog.age[open]"));
        return [[opened ? "age" : "age (missing)", "dialog.age"]];
      } },
    // First steps after a first sign-in (docs/SOCIAL.md U10, web/first-steps.js):
    // a new account answers the age question on /profile, and each of the
    // three steps is judged, skipped to the next.
    { name: "first-steps", path: "/profile", fresh: true, signedInOnly: true, dialogOnly: true, local: true,
      open: async (page, { judge }) => {
        if (!(await until(page, () => document.querySelector("dialog.age[open]")))) return [["age (missing)", "dialog.age"]];
        await page.selectOption("#age-month", "3");
        await page.selectOption("#age-year", String(new Date().getUTCFullYear() - 30));
        await page.click("#age-go");
        // The first two judged here, before each is skipped; the last as any
        // page's open state is.
        for (const step of ["profile", "kinds", "start"]) {
          const shown = await page.waitForFunction((want) => document.querySelector("dialog.first-steps[open]")?.dataset.step === want
            && (want !== "start" || document.querySelectorAll("dialog.first-steps .model").length > 0), step, { timeout: 8000 })
            .then(() => true, () => false);
          if (!shown) return [[`${step} (missing)`, "dialog.first-steps"]];
          if (step === "start") return [[step, "dialog.first-steps"]];
          await page.waitForTimeout(200);
          await judge(step, "dialog.first-steps");
          await page.click("#first-skip");
        }
        return [];
      } },
    // The owner's console (web/admin.html, docs/ADMIN.md): each section at
    // its address, the account's panel opened from People, signed in as the
    // owner; signed out, the gate. Each section is drawn when it shows its
    // rows or its own words for having none (a table's row of words, or the
    // section's note); a read that failed is neither, and says so in place.
    { name: "admin", path: "/admin", admin: true,
      ready: (page, { signedIn }) => (signedIn ? until(page, () => !document.getElementById("view")?.hidden
        && (document.querySelectorAll("#needs li").length > 0
          || /Nothing needs you/.test(document.getElementById("needs-said").textContent))) : true) },
    { name: "admin-people", path: "/admin#people", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#people tr").length > 0),
      open: async (page) => {
        if (!(await page.$("#people tr[data-account] th a"))) return [];
        await page.click("#people tr[data-account] th a");
        const opened = await until(page, () => document.querySelector("dialog.sheet[open] .facts"));
        return [[opened ? "account" : "account (missing)", "dialog.sheet"]];
      } },
    // Part C (console3): Moderation's one queue, Gallery's own, Challenges,
    // Data and Switches.
    { name: "admin-moderation", path: "/admin#moderation/queue", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#reports tr").length > 0
        || /^Nothing is reported/.test(document.getElementById("reports-note").textContent)) },
    { name: "admin-gallery", path: "/admin#gallery/listed", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#gallery tr").length > 0
        || /^Nothing is listed/.test(document.getElementById("gallery-note").textContent)) },
    { name: "admin-challenges", path: "/admin#challenges", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#challenges tr").length > 0) },
    { name: "admin-data", path: "/admin#data", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#buckets tr").length > 0
        && document.querySelectorAll("#db-tables tr").length > 0) },
    { name: "admin-switches", path: "/admin#switches", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#variables tr").length > 0
        && document.querySelectorAll("#settings tr").length > 0) },
    { name: "admin-beta", path: "/admin#beta", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#apps li.app").length > 0
        || !document.getElementById("empty").hidden) },
    { name: "admin-testers", path: "/admin#beta/testers", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#testers tr.tester").length > 0
        || !document.getElementById("testers-empty").hidden) },
    { name: "admin-feedback", path: "/admin#feedback", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#fb-list > li").length > 0
        || /^0 shown/.test(document.getElementById("fb-note").textContent)) },
    // Part B (console2): each read drawn, its rows or its own words.
    { name: "admin-plans", path: "/admin#plans", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.getElementById("plans-setup").children.length > 0) },
    { name: "admin-mail", path: "/admin#mail", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#mail-list tr").length > 0
        && document.getElementById("mail-setup").children.length > 0) },
    { name: "admin-connector", path: "/admin#connector", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#cx-accounts tr").length > 0),
      open: async (page) => {
        if (!(await page.$("#cx-accounts tr[data-account] th a"))) return [];
        await page.click("#cx-accounts tr[data-account] th a");
        const opened = await until(page, () => document.querySelector("dialog.sheet[open] .facts"));
        return [[opened ? "connector" : "connector (missing)", "dialog.sheet"]];
      } },
    { name: "admin-site", path: "/admin#site", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#crons tr").length > 0
        && document.querySelectorAll("#health tr").length > 0) },
    { name: "admin-audit", path: "/admin#audit", admin: true, signedInOnly: true,
      ready: (page) => until(page, () => document.querySelectorAll("#audit tr").length > 0
        || !document.getElementById("audit-none").hidden),
      open: async (page) => {
        if (!(await page.$("#audit tr button"))) return [];
        await page.click("#audit tr button");
        const opened = await until(page, () => document.querySelector("dialog.sheet[open] dl"));
        return [[opened ? "act" : "act (missing)", "dialog.sheet"]];
      } },
    // The beta's hub (web/beta.html): a tester's, with what we know is
    // wrong, signed in; signed out, Sign up and join's dialog, as a person
    // opens it.
    { name: "beta", path: "/beta",
      ready: (page) => until(page, () => document.documentElement.dataset.betaPage),
      open: async (page, { signedIn }) => {
        if (signedIn) return [];
        await page.click("#beta-acts [data-visitor=out] [data-beta-join]");
        const opened = await until(page, () => document.querySelector("dialog.sign-in[open]"));
        return [[opened ? "sign in" : "sign in (missing)", "dialog.sign-in"]];
      } },
    { name: "authorize", path: AUTHORIZE,
      ready: (page) => until(page, () => [...document.querySelectorAll("main section")].some((s) => !s.classList.contains("hide"))) },
    // The review sign-in (web/review.html), signed out: the form.
    { name: "review", path: "/review", ready: (page) => until(page, () => document.getElementById("sign-in-step")) },
    { name: "compare", path: "/compare" },
    // Plans (web/plans.html): its interest form open from Pro's Tell me
    // when it's ready, as a person opens it.
    { name: "plans", path: "/plans",
      open: async (page) => {
        await page.click('[data-interest="pro"]');
        const opened = await until(page, () => document.querySelector("dialog#interest[open]"));
        return [[opened ? "interest" : "interest (missing)", "dialog#interest"]];
      } },
    { name: "download", path: "/download" },
    { name: "faq", path: "/faq" },
    { name: "changelog", path: "/changelog" },
    { name: "terms", path: "/terms" },
    { name: "guidelines", path: "/guidelines" },
    { name: "privacy", path: "/privacy" },
    { name: "takedown", path: "/takedown" },
    // Share a model you made (/share-model, web/share-model.js): an LDD
    // file's way to the app, then a file read in the page and its form.
    // Nothing is sent: the form is judged, not submitted.
    { name: "share-model", path: "/share-model",
      ready: (page) => until(page, () => window.brickworksShare),
      open: async (page, { judge }) => {
        await page.setInputFiles("#file", { name: "model.lxf", mimeType: "application/octet-stream", buffer: Buffer.from("PK\u0003\u0004") });
        const ldd = await until(page, () => !document.getElementById("ldd").hidden);
        await judge(ldd ? "LDD file" : "LDD file (missing)", "#ldd");
        await page.setInputFiles("#file", { name: "brick.ldr", mimeType: "text/plain",
          buffer: Buffer.from("0 A brick\r\n0 Name: brick.ldr\r\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n") });
        const form = await until(page, () => !document.getElementById("details").hidden);
        return [[form ? "its form" : "its form (missing)", "#details"]];
      } },
    // The studio's tool pages (searchpages, filepages), their drop zones and
    // See it with an example (makerpages); /instructions-maker's example laid
    // out on the page as a person opens it, its booklet's page and controls.
    { name: "instructions-maker", path: "/instructions-maker",
      open: async (page) => {
        await page.click("[data-example-show]");
        const shown = await until(page, () => (window.brickworksExample?.drawn || []).includes(1));
        return [[shown ? "its example" : "its example (missing)", "[data-example]"]];
      } },
    { name: "parts-list", path: "/parts-list" },
    { name: "mosaic-maker", path: "/mosaic-maker" },
    { name: "3d-to-bricks", path: "/3d-to-bricks" },
    { name: "open-io", path: "/open-io" },
    { name: "404", path: "/no-such-page-here" },
    // Every component once (web/_kit.html, never published): what no page
    // uses yet is judged as the pages are, its "more" menu open.
    { name: "kit", path: "/_kit", local: true,
      ready: (page) => until(page, () => document.querySelectorAll("#cards .model").length === 3),
      open: async (page) => {
        await page.click("#more summary");
        const opened = await until(page, () => document.querySelector("#more[open]"));
        const states = [[opened ? "more" : "more (missing)", "#more"]];
        // Copy link says so in the toast (web/kit.js), judged and pictured
        // with the menu still open.
        if (opened) {
          await page.click("#copy");
          const said = await until(page, () => document.querySelector("body > .toast.shown")?.textContent === "Link copied");
          states.push([said ? "toast" : "toast (missing)", "body > .toast"]);
        }
        return states;
      } },
  ];
}

/// On a deployment, its own model, person and collection: the stand-in's
/// are not there. Found the way a visitor finds them: the gallery's newest,
/// who shared it, and a collection on their page. Marks the pages it has
/// none of to skip; returns the Supabase project the deployment names
/// ("" when it says none).
export async function onDeployment(PAGES, remote, headers) {
  let remoteDb = "";
  try {
    remoteDb = new URL((await (await fetch(`${remote}/api/account`, { headers })).json()).url).origin;
  } catch { /* none: the stand-in's own */ }
  const text = async (address) => {
    try {
      const reply = await fetch(remote + address, { headers });
      return reply.ok ? await reply.text() : "";
    } catch {
      return "";
    }
  };
  let listed = {};
  try {
    listed = JSON.parse(await text("/api/share?op=list&page=1")) || {};
  } catch { /* none */ }
  const id = (listed.models || [])[0]?.id || "";
  const modelPage = id ? await text(`/m/${id}`) : "";
  const handle = (/\/u\/([a-z0-9-]{3,24})"/.exec(modelPage) || [])[1] || "";
  const personPage = handle ? await text(`/u/${handle}`) : "";
  const list = (/\/c\/([A-Za-z0-9]{10})"/.exec(personPage) || [])[1] || "";
  const found = { model: id && `/m/${id}`, "model-mine": "", "model-older": "", embed: id && `/m/${id}/embed`,
    person: handle && `/u/${handle}`, collection: list && `/c/${list}` };
  for (const one of PAGES) {
    if (!(one.name in found)) continue;
    if (found[one.name]) one.path = found[one.name];
    else {
      one.skip = true;
      console.log(`  skip  ${one.name}: none on this deployment to visit`);
    }
  }
  return remoteDb;
}

/// A browser context for visiting [one] as it asks: [width] (a phone's,
/// with touch, under 600), [theme], signed in or out, the site served by
/// design_stand_in.mjs (or a deployment's, its API answered there).
export async function visit(browser, one, { width, theme, signedIn, web, api, remote = "", headers = {}, remoteDb = "", touch = false }) {
  const phone = width < 600;
  // A phone's width is a touch screen; [touch] makes a wider one a tablet's (an iPad's 820).
  const finger = phone || touch;
  const context = await browser.newContext({ viewport: { width, height: phone ? 844 : touch ? 1180 : 900 },
    colorScheme: theme, extraHTTPHeaders: headers,
    ...(finger ? { deviceScaleFactor: 2, isMobile: true, hasTouch: true } : {}) });
  await stand.serveSite(context, { web, api, remote, headers, remoteDb,
    state: { askAge: Boolean(one.askAge), admin: Boolean(one.admin), nobody: Boolean(one.nobody),
      ...(one.fresh ? { fresh: { aged: false, profile: null, follows: new Set() } } : {}) } });
  if (signedIn) {
    const asProject = (text) => (remoteDb ? text.split(stand.DB).join(remoteDb) : text);
    const kept = JSON.parse(asProject(JSON.stringify(stand.signedInStorage())));
    await context.addInitScript(([session, access]) => {
      try {
        localStorage.setItem("brickworks.session", session);
        sessionStorage.setItem("brickworks.access", access);
      } catch { /* a browser that keeps nothing */ }
    }, [JSON.stringify(kept.session), JSON.stringify(kept.access)]);
  }
  return context;
}
