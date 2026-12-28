// A model's or a set's steps on a page of their own (pagesteps, APP_UX14
// rank 2): /m/<id>/steps and /library/<id>/steps, in each site language at
// /<code>/m/<id>/steps.
//
// A person who wants to follow a shared model or a set pressed Build it and
// waited for the whole studio, 18.4 MB and 15 to 40 s; LEGO's Builder app
// opens a set's steps in 3D at once. This page carries what the follower
// needs and nothing of the studio: the model packed as its page's 3D view
// packs it (api/_parts.js sceneOf) and the step each of its parts is put
// down in, in the page itself, so the 3D view (web/viewer3d.js, the model
// page's) draws step 1 with no fetch but the parts' geometry, and the first
// step's geometry is asked for in the head, beside the code. web/steps.js
// does the rest: Back and Next, a step bar, the keys and swipes, the step
// in the link (?step=12) and on the device, the step's new parts with their
// pictures and counts, and Print, a page a step.
//
// Whose steps: a shared model's are the ones the studio carried in its file
// when it was shared (carriedSteps, src/net/shared_pages.gd), so step 12
// here is step 12 in the studio, and Build it in the studio opens there. A
// file without them (an LDraw library set, an old share) is followed by its
// author's own STEP lines (authoredSteps), as every LDraw viewer reads them,
// each sub-model built in its own steps before the step that puts it on.

import { inflateSync } from "node:zlib";
import { authoredSteps, carriedSteps, partsTable, sceneOf, sceneTable } from "./_parts.js";
import { asText, escapeHtml, linkPicture, linkPictureSized, sayHtml, studioAttrs, wordsScript } from "./_directory.js";
import { counted, number, say } from "./_card.js";

/// What is kept of each file's steps, by the file: a model's page asks for
/// it again on every visit the CDN does not answer.
const kept = new Map();
const KEPT = 24;

/// The model in [file] packed for the 3D view, with its steps:
/// {scene, steps, at, from}, [at] the step each brick of the scene is put
/// down in (an array), [from] "app" for the studio's own steps, "author" for
/// the file's STEP lines. Null where it cannot be drawn.
export function stepsOf(file, root, of, given = partsTable(), table = sceneTable()) {
  const text = Buffer.isBuffer(file) ? file.toString("utf8") : String(file || "");
  const key = `${of}/${text.length}/${text.slice(0, 64)}/${text.slice(-64)}`;
  if (kept.has(key)) return kept.get(key);
  let made = null;
  try {
    const scene = root ? sceneOf(text, root, of, given, table) : null;
    if (scene && scene.count > 0) {
      const carried = carriedSteps(text, given, table);
      const useCarried = carried && carried.steps > 0 && carried.at.length === scene.count;
      const authored = useCarried ? null : authoredSteps(text, given, table);
      const steps = useCarried ? carried : authored;
      if (steps && steps.at.length === scene.count) {
        made = { scene, steps: Math.max(1, steps.steps), at: Array.from(steps.at), from: useCarried ? "app" : "author" };
      }
    }
  } catch {
    made = null;
  }
  kept.set(key, made);
  if (kept.size > KEPT) kept.delete(kept.keys().next().value);
  return made;
}

/// The parts the step [n] puts down, by kind and colour: [{mesh, colour,
/// count}], [mesh] and [colour] the scene's indexes, the most first.
export function newParts(made, n) {
  if (!made) return [];
  const bricks = sceneBricks(made.scene);
  const counts = new Map();
  made.at.forEach((step, i) => {
    if (step !== n) return;
    const key = `${bricks.mesh[i]}:${bricks.colour[i]}`;
    counts.set(key, (counts.get(key) || 0) + 1);
  });
  return [...counts].map(([key, count]) => {
    const [mesh, colour] = key.split(":").map(Number);
    return { mesh, colour, count };
  }).sort((a, b) => b.count - a.count || a.mesh - b.mesh || a.colour - b.colour);
}

/// Each brick's mesh and colour index, read back from the packed scene
/// (tools/viewer/scene.js unpack, its columns): for the check and newParts.
function sceneBricks(scene) {
  const n = scene.count;
  const raw = inflateSync(Buffer.from(scene.bricks, "base64"));
  const mesh = new Uint16Array(n);
  const colour = new Uint16Array(n);
  for (let i = 0; i < n; i += 1) {
    mesh[i] = raw.readUInt16LE(n * 4 + i * 2);
    colour[i] = raw.readUInt16LE(n * 6 + i * 2);
  }
  return { mesh, colour };
}

/// The step a link asks for (?step=N), held to the steps there are; 0 for
/// none asked, so the page opens where this device was (web/steps.js).
export function askedStep(value, steps) {
  const n = /^[1-9][0-9]{0,5}$/.test(String(value || "")) ? Number(value) : 0;
  return n ? Math.min(n, steps) : 0;
}

/// The page. [given]: origin, lang, words (the copy's, for its scripts),
/// chrome ({head, header, footer}, siteChrome), kind ("model" or "set"), id,
/// name, by (who made it, words), back (its own page's address), app (the
/// studio's address for it, without a step), made (stepsOf), step (asked,
/// 0 for none), styles ({site, directory}).
export function stepsPage(given) {
  const { origin, lang, words, chrome, kind, id, name, by, back, app, made, step, styles } = given;
  const at = lang === "en" ? "" : `/${lang}`;
  // Its own address, unprefixed: the copies' are made from it below.
  const place = kind === "set" ? "library" : "m";
  const own = `/${place}/${id}/steps`;
  const shown = Math.max(1, step || 1);
  const title = say("{name}: step-by-step instructions", { name });
  const about = say("Build {name} step by step, in 3D: {steps}, {parts}, no app to install.",
    { name, steps: counted(made.steps, "step"), parts: counted(made.scene.count, "part") });
  // The steps' data, for web/steps.js: the scene, each brick's step, the
  // studio's address. In the page, so step 1 waits on no fetch of its own.
  const data = JSON.stringify({ kind, id, name, back: `${at}${back}`, app, steps: made.steps, from: made.from, at: made.at,
    scene: made.scene }).replace(/</g, "\\u003c");
  const scriptWords = words ? wordsScript(lang) : "";
  // The first step's geometry asked for beside the code: each is named by
  // its content, immutable, a year in the browser's cache, and the view
  // asks for it the same way (view.js shapes: no credentials).
  const firstMeshes = new Set();
  const bricks = sceneBricks(made.scene);
  made.at.forEach((s, i) => { if (s <= shown && firstMeshes.size < 24) firstMeshes.add(bricks.mesh[i]); });
  const preloads = [...firstMeshes].map((m) => made.scene.meshes[m]?.[1]).filter((hash) => /^[0-9a-f]{8,64}$/.test(String(hash || "")))
    .map((hash) => `<link rel="preload" as="fetch" crossorigin="anonymous" href="${escapeHtml(`${made.scene.root}${hash}.lbm`)}">`).join("\n");
  // And x-default, the English (seoaudit: every other page's copies name one).
  const alternates = ["en", "de", "fr", "es", "x-default"].map((code) => `<link rel="alternate" hreflang="${code}" href="${escapeHtml(`${origin}${["en", "x-default"].includes(code) ? "" : `/${code}`}${own}`)}">`).join("\n");
  // Its card's picture: the set's cover, the model's link card picture (1200 x 630, linkPicture).
  const picture = kind === "set" ? `${origin}/library/${id}.cover.webp` : linkPicture(`${origin}/m/${id}.png`);
  const stepWords = sayHtml("Step {n} of {steps}", { n: `<span data-step-n>${number(shown)}</span>`, steps: `<span data-step-of>${number(made.steps)}</span>` });
  return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${escapeHtml(title)}</title>
<meta name="description" content="${escapeHtml(about)}">
<link rel="canonical" href="${escapeHtml(`${origin}${at}${own}`)}">
${alternates}
<meta property="og:type" content="website">
<meta property="og:site_name" content="Brickworks">
<meta property="og:title" content="${escapeHtml(title)}">
<meta property="og:description" content="${escapeHtml(about)}">
<meta property="og:url" content="${escapeHtml(`${origin}${at}${own}`)}">
<meta property="og:image" content="${escapeHtml(picture)}">
${linkPictureSized(picture) ? '<meta property="og:image:width" content="1200">\n<meta property="og:image:height" content="630">\n' : ""}<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${escapeHtml(title)}">
<meta name="twitter:description" content="${escapeHtml(about)}">
<meta name="twitter:image" content="${escapeHtml(picture)}">
<link rel="icon" href="/icon.svg" type="image/svg+xml">
<link rel="icon" href="/favicon-32.png" sizes="32x32" type="image/png">
${scriptWords}${chrome.head}
<link rel="modulepreload" href="/viewer3d.js">
<link rel="modulepreload" href="/steps.js">
${preloads}
<link rel="stylesheet" href="${styles.site}">
<link rel="stylesheet" href="/view3d.css">
<script src="/steps.js" type="module"></script>
<script src="/follow.js" type="module"></script>
<script type="application/json" id="steps-data">${data}</script>
</head>
<body class="steps-body" data-steps="${made.steps}" data-step="${shown}" data-asked="${step || 0}">
<a class="skip" href="#main">${asText(say("Skip to content"))}</a>
${chrome.header}
<main id="main" class="wrap wide steps-page">
<header class="steps-top">
  <a class="steps-back" href="${escapeHtml(`${at}${back}`)}" data-press="steps_back">${asText(say(kind === "set" ? "The set’s page" : "The model’s page"))}</a>
  <h1>${escapeHtml(name)}</h1>
  <p class="steps-said">${asText(say("Instructions"))} · ${asText(counted(made.steps, "step"))} · ${asText(counted(made.scene.count, "part"))}${by ? ` · ${escapeHtml(by)}` : ""}</p>
</header>
<div class="steps-layout">
  <section class="steps-stage" aria-label="${asText(say("The model at this step, in 3D"))}">
    <div class="view3d steps-3d" data-state="loading" aria-busy="true"><div class="stage" tabindex="0" role="application" aria-roledescription="${asText(say("3D view"))}" aria-label="${asText(say("{name} in 3D", { name }))}"></div><div class="view3d-bar" aria-hidden="true"><span></span></div><p class="view3d-said" role="status">${asText(say("Getting the model in 3D…"))}</p></div>
  </section>
  <aside class="steps-side" aria-labelledby="steps-title">
    <h2 id="steps-title" aria-live="polite">${stepWords}</h2>
    <p class="steps-new" data-new>${asText(say("The parts this step adds:"))}</p>
    <ul class="steps-parts" data-parts aria-label="${asText(say("The parts this step adds"))}"></ul>
    <div class="steps-acts">
      <a class="cta ghost" data-build data-press="steps_build" ${studioAttrs(`${app}${app.includes("?") ? "&" : "?"}step=${shown}`)}>${asText(say("Build it in the studio"))}</a>
      <button type="button" class="cta ghost" data-print data-press="steps_print">${asText(say("Print"))}</button>
    </div>
  </aside>
</div>
<nav class="steps-bar" aria-label="${asText(say("Steps"))}">
  <button type="button" class="cta ghost steps-prev" data-prev data-press="steps_prev" aria-keyshortcuts="ArrowLeft">${asText(say("Back"))}</button>
  <label class="steps-range"><span class="visually-hidden">${asText(say("Step"))}</span><input type="range" data-range min="1" max="${made.steps}" step="1" value="${shown}"></label>
  <button type="button" class="cta steps-next" data-next data-press="steps_next" aria-keyshortcuts="ArrowRight">${asText(say("Next"))}</button>
</nav>
<p class="steps-keys">${asText(say("The arrow keys or space go from step to step; on a phone, swipe across the parts."))}</p>
<section class="steps-print" data-print-pages aria-hidden="true"></section>
</main>
${chrome.footer}
</body>
</html>`;
}
