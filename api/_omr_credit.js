// Who modelled a shared model somebody else made (gallery261, 2026-10-25):
// never what the file says of itself, which anyone can type, but the app's
// own Library, the index of LDraw's Official Model Repository it opens
// from (tools/library_build.py: library/index.json in the parts store, and
// each model's file beside it).
//
// The app writes "0 !BRICKWORKS CREDIT {by, licence, page, from}" into a
// model its Library opened, and the Share panel publishes it with it. Here
// only its page is read, to find the index's models of that page (a set's
// models share one); then each one's own file is fetched from the store
// and the shared file is held to it: the same name inside (an .mpd's first
// FILE, or a single model's "0 Name:", which the app keeps as it writes a
// model out again), and at least
// half of each one's parts, by part and colour, in the other. The name,
// the LDraw page and the licence are then the index's. A model the sharer
// changed keeps its credit and says it was changed (changed: true): its
// parts are not exactly the library model's. Anything else is nobody's.
//
// Proved by tests/test_modelled_by.py (a forged credit line gets nothing),
// and on a deployment by publishing a library model (gallery261's proof).

/// Whose words a library model's licence is in, as the site names it.
export const SITE_LICENCE = { "CCAL 2.0": "cc-by-2.0", "CC BY 4.0": "cc-by-4.0" };
/// Of a model's parts, the least that must be the library model's, and of
/// the library model's the least that must be in it.
export const LEAST_SHARED = 0.5;
/// A page names a set; a set has at most a few models.
const MOST_CANDIDATES = 8;
const INDEX_FOR_MS = 10 * 60 * 1000;

/// Where the store is, ending in "/": as api/_viewer.js partsRoot says it
/// (that module carries the viewer's page, too big to load for this).
export function storeRoot(env = process.env) {
  const named = env.PARTS_URL || (env.SUPABASE_URL ? `${env.SUPABASE_URL.replace(/\/+$/, "")}/storage/v1/object/public/parts/` : "");
  return named ? named.replace(/\/?$/, "/") : "";
}

/// How many times a read the store is too busy for is asked, and the first
/// wait between: Supabase Storage answers a burst, as a page of 24 new
/// pictures at once is, with 429 SlowDown ("too many connections issued to
/// the database"), and fails with a 5xx now and then.
const STORE_TRIES = 3;
const STORE_WAIT_MS = 300;

/// [path] in the store: its bytes, or null for none. Asked again, a moment
/// later each time, while the store is too busy (429) or failing (5xx); a
/// read that takes past [seconds] is given up.
export async function storeBytes(path, { seconds = 20 } = {}) {
  const root = storeRoot();
  if (!root) return null;
  for (let tried = 1; ; tried += 1) {
    const answer = await fetch(`${root}${path}`, { signal: AbortSignal.timeout(seconds * 1000) }).catch(() => null);
    if (answer && answer.ok) return answer.arrayBuffer().then((body) => Buffer.from(body), () => null);
    await answer?.body?.cancel().catch(() => {});
    if (!answer || (answer.status !== 429 && answer.status < 500) || tried === STORE_TRIES) return null;
    await new Promise((resolve) => setTimeout(resolve, STORE_WAIT_MS * tried * (1 + Math.random())));
  }
}

let kept = { at: 0, models: null };

/// The library's models, as the app's Library reads them; kept a while.
/// The site's LDraw library reads them too (api/_library.js).
export async function storeIndex() {
  if (kept.models && Date.now() - kept.at < INDEX_FOR_MS) return kept.models;
  const bytes = await storeBytes("library/index.json");
  if (!bytes) return [];
  const said = JSON.parse(bytes.toString("utf8"));
  kept = { at: Date.now(), models: Array.isArray(said?.models) ? said.models : [] };
  return kept.models;
}

/// A library model's own file, as LDraw has it, or null. A set's page reads
/// it too (api/share.js), for its parts and steps.
export async function storeFile(entry) {
  if (typeof entry.file !== "string" || !/^library\/omr\/[A-Za-z0-9._-]+\.mpd$/.test(entry.file)) return null;
  const had = files.get(entry.file);
  if (had && Date.now() - had.at < INDEX_FOR_MS) return had.text;
  // The largest is 36 MB.
  const bytes = await storeBytes(entry.file, { seconds: 120 });
  if (!bytes) return null;
  keepFile(entry.file, bytes.toString("utf8"));
  return files.get(entry.file).text;
}

/// The files this instance has read lately, oldest first, FILES_BYTES at
/// most in all and each as long as the index: a set's page, its parts and
/// its scene each ask for the same file, and every read of the store is
/// Supabase egress.
const FILES_BYTES = 128 * 1024 * 1024;
const files = new Map();
let filesBytes = 0;

function keepFile(file, text) {
  const was = files.get(file);
  if (was) filesBytes -= was.text.length;
  files.delete(file);
  files.set(file, { at: Date.now(), text });
  filesBytes += text.length;
  for (const [old, kept] of files) {
    if (filesBytes <= FILES_BYTES || old === file) break;
    files.delete(old);
    filesBytes -= kept.text.length;
  }
}

/// The page the file's own credit line names, as a hint where to look; ""
/// for none.
function pageSaid(text) {
  const found = /^0 !BRICKWORKS CREDIT (\{.*\})[ \t\r]*$/m.exec(String(text || ""));
  if (!found) return "";
  try {
    const said = JSON.parse(found[1]);
    return typeof said?.page === "string" && said.page.startsWith("https://library.ldraw.org/") ? said.page : "";
  } catch {
    return "";
  }
}

/// What a library model is called inside its file, as a reader compares
/// names: an .mpd's first FILE, or, for a single model with none (17 of the
/// library's), its "0 Name:"; "" for neither. The app keeps both as it
/// writes a model out again.
export function nameInside(text) {
  const said = String(text || "");
  const found = /^[ \t]*0[ \t]+FILE[ \t]+(.+?)[ \t\r]*$/m.exec(said)
    || /^[ \t]*0[ \t]+Name:[ \t]*(.+?)[ \t\r]*$/m.exec(said);
  return found ? found[1].toLowerCase() : "";
}

/// [needs] ([[part, colour, count]], as checkModel counts them) as counts by
/// part and colour, and their sum.
function counted(needs) {
  const by = new Map();
  let all = 0;
  for (const [part, colour, n] of needs || []) {
    const key = `${part}/${colour}`;
    by.set(key, (by.get(key) || 0) + n);
    all += n;
  }
  return { by, all };
}

/// Whether [text], with [needs], is [entry]'s model, held to its own file
/// [theirs]: {changed} when it is, null when it is not.
export function heldTo(text, needs, theirs, needsOf) {
  const named = nameInside(text);
  if (!named || named !== nameInside(theirs)) return null;
  const ours = counted(needs);
  const library = counted(needsOf(theirs));
  if (!ours.all || !library.all) return null;
  let shared = 0;
  for (const [key, n] of ours.by) shared += Math.min(n, library.by.get(key) || 0);
  if (shared < LEAST_SHARED * ours.all || shared < LEAST_SHARED * library.all) return null;
  const same = shared === ours.all && shared === library.all;
  return { changed: !same };
}

/// Who modelled [text] (its parts counted as [needs]), from the library:
/// {name, page, licence, changed, set, alternate_of (the index's: the set
/// it is a model of, and the set it is another model of, or null)}, or null. [needsOf] counts a file's parts
/// as the publish does (share.js checkModel); [index] and [file] read the
/// store, and a test gives its own. Never throws: anything the store will
/// not say is nobody's.
export async function libraryCredit(text, needs, { needsOf, index = storeIndex, file = storeFile } = {}) {
  try {
    const page = pageSaid(text);
    if (!page || typeof needsOf !== "function") return null;
    const models = (await index()).filter((one) => one && one.page === page && typeof one.author === "string"
      && one.author.trim() && SITE_LICENCE[one.licence]).slice(0, MOST_CANDIDATES);
    for (const entry of models) {
      const theirs = await file(entry);
      if (!theirs) continue;
      const held = heldTo(text, needs, theirs, needsOf);
      if (held) {
        // Which of the page's models it is, for its count (api/_alts.js
        // countRows: a set's own model is no alternate of it), never kept.
        return { name: entry.author.trim().slice(0, 80), page: entry.page, licence: SITE_LICENCE[entry.licence],
          changed: held.changed, set: typeof entry.set === "string" ? entry.set : null,
          alternate_of: typeof entry.alternate_of === "string" ? entry.alternate_of : null };
      }
    }
    return null;
  } catch {
    return null;
  }
}
