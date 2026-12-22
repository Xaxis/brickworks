// supabase/canbuild.sql held on this machine until the lead applies it
// (canbuild, 2026-12-10): the relay's rpc/owned_shares_of answered here,
// for tools/web/canbuild_flow.mjs and a look at the pages.
//
//   node --env-file=.env tools/web/relay_server.mjs 15761 --hold=owned_shares
// (node's pg where tools/pgwhere.mjs finds it)
//
// Counted by the very sums the file's function counts with (its have and
// shaped, the same SQL), read in a read-only transaction of the project's
// own database: the person's pool (collection_pools, which api/_owned.js
// freshPool keeps as it always has) against each model's needs
// (model_needs). Only its table of kept shares is not here: every ask is
// counted afresh, so what the page shows is what the file would count; that
// the kept rows are the answer while both times hold, and are counted again
// once either moves, is tools/canbuild_try.sql's to prove, in the dry run.
// Nothing is written.
import { missing, pgModule } from "../pgwhere.mjs";

const SUPABASE = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
const REST = `${SUPABASE}/rest/v1/`;
let inner = null;
let client = null;
let asks = 0;

const reply = (status, value) => new Response(JSON.stringify(value), { status, headers: { "content-type": "application/json" } });

/// The project's database, read only.
async function connected() {
  if (client) return client;
  if (!pgModule()) throw new Error(`canbuild_stand_in: ${missing()}`);
  const pg = (await import(pgModule())).default;
  const made = new pg.Client({
    host: process.env.SUPABASE_POOLER || "aws-0-us-east-1.pooler.supabase.com", port: 5432,
    user: `postgres.${process.env.SUPABASE_PROJECT_REF}`, password: process.env.SUPABASE_DB_PASSWORD,
    database: "postgres", ssl: { rejectUnauthorized: false }, statement_timeout: 20000,
  });
  // A dropped connection is made again at the next ask; unheard, its 'error' ended the relay.
  made.on("error", (trouble) => {
    console.error(`canbuild_stand_in: the database's connection was lost: ${trouble.code || trouble.message}`);
    if (client === made) client = null;
  });
  await made.connect();
  client = made;
  return client;
}

// supabase/canbuild.sql owned_shares_of's count, word for word, less its
// writing: each asked model that is published and not barred, with its
// needs counted, for somebody with a pool.
const COUNT = `
  select k.model, k.pieces,
         coalesce((select sum(least(n.qty, p.qty))
                     from public.model_needs n
                     join public.collection_pools p
                       on p.owner = $1 and p.part = n.part and p.colour = n.colour
                    where n.model = k.model), 0)::integer as have,
         coalesce((select sum(least(w.need, (select coalesce(sum(p.qty), 0)
                                               from public.collection_pools p
                                              where p.owner = $1 and p.part = w.part)))
                     from (select n.part, sum(n.qty) as need
                             from public.model_needs n
                            where n.model = k.model
                            group by n.part) w), 0)::integer as shaped
    from public.model_needs_kept k
    join public.shared_models m on m.id = k.model and m.published and not m.barred
   where k.model = any($2::text[])
     and exists (select 1 from public.collection_pools_kept c where c.owner = $1)`;

/// owned_shares_of({account, models}): {model: {pieces, have, shaped}}.
async function sharesOf(body) {
  const account = String(body?.account || "");
  const models = Array.isArray(body?.models) ? body.models.map(String) : null;
  if (!/^[0-9a-f-]{36}$/.test(account) || !models) return reply(400, { message: "an account and a list of models" });
  if (models.length > 200) return reply(400, { message: "at most 200 models at once" });
  const db = await connected();
  await db.query("begin transaction read only");
  try {
    const { rows } = await db.query(COUNT, [account, models]);
    asks += 1;
    const out = {};
    for (const row of rows) {
      const pieces = Number(row.pieces);
      const have = Math.min(Number(row.have), pieces);
      out[row.model] = { pieces, have, shaped: Math.min(Math.max(Number(row.shaped), have), pieces) };
    }
    return reply(200, out);
  } finally {
    await db.query("rollback").catch(() => {});
  }
}

/// How many asks it answered, for a check: /__held/owned_shares.
export const rowsOf = (name) => (name === "owned_shares" ? [{ asks }] : null);

export function hold() {
  if (inner) return;
  inner = globalThis.fetch;
  globalThis.fetch = async (url, init = {}) => {
    const where = String(url);
    if (where.startsWith(`${REST}rpc/owned_shares_of`)) {
      let body = {};
      try {
        body = init.body ? JSON.parse(init.body) : {};
      } catch {
        body = {};
      }
      return sharesOf(body).catch((trouble) => reply(500, { message: String(trouble?.message || trouble) }));
    }
    return inner(url, init);
  };
  console.log("canbuild.sql held here: owned_shares_of counted read-only from the project's pools and needs");
}
