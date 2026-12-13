// A link a check made with no account, taken down by the link's own takedown
// (api/share.js takeUnlistedDown, what the owner's /admin unlisted_down
// runs): its model unpublished, its files and versions gone, its page out of
// the CDN and saying it was taken down. Run where .env is (the service key).
//
//   node --env-file=.env tools/web/take_down.mjs ID [ID...]
//   import { takeDownUnlisted } from "./take_down.mjs"   (a flow, at its end)
//
// Only a link made with no account (takeUnlistedDown refuses a model with no
// unlisted_links row): never a person's own model. On 2026-12-12 personfixB's
// first_build run on a local relay left https://brickworks.diy/m/SJyGdQQ56K
// up in the live database, as every flow's signed-out Share would.
import { fileURLToPath } from "node:url";

const ID = /^[A-Za-z0-9]{10}$/;

/// [id] taken down: {id, taken_down: true} or {id, error}. Never throws.
export async function takeDownUnlisted(id) {
  if (!ID.test(String(id || ""))) return { id, error: "not a link's id" };
  try {
    const { takeUnlistedDown } = await import("../../api/share.js");
    return await takeUnlistedDown(id);
  } catch (trouble) {
    return { id, error: String(trouble?.message || trouble).slice(0, 200) };
  }
}

/// The links a flow makes with no account, taken down at its end, on an
/// error that ends it and when it is stopped: add(id) as each is made, and
/// await done() before it exits. A flow on a preview shares as a stranger
/// does, into the production links' account (no UNLISTED_OWNER_EMAIL there),
/// and nothing else would ever take the link down.
export function takenDownAtEnd() {
  const made = new Set();
  let ended = null;
  const done = () => ended ||= Promise.all([...made].map(async (id) => {
    const said = await takeDownUnlisted(id);
    console.log(`  (the link it made with no account, ${id}, ${said.error ? `not taken down: ${said.error}` : "taken down"})`);
  }));
  const bail = (code, trouble) => {
    if (trouble) console.error(trouble);
    done().finally(() => process.exit(code));
  };
  process.on("SIGINT", () => bail(130));
  process.on("SIGTERM", () => bail(143));
  process.on("uncaughtException", (trouble) => bail(1, trouble));
  process.on("unhandledRejection", (trouble) => bail(1, trouble));
  return { add: (id) => { if (ID.test(String(id || ""))) made.add(String(id)); }, done };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const ids = process.argv.slice(2).filter((a) => !a.startsWith("--"));
  let failed = 0;
  for (const id of ids) {
    const said = await takeDownUnlisted(id);
    console.log(`take_down: ${id}: ${said.error ? `not taken down: ${said.error}` : "taken down"}`);
    if (said.error) failed += 1;
  }
  process.exit(failed ? 1 : 0);
}
