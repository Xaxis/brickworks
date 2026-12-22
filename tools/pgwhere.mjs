// Where node's pg and a Postgres to run are, for every tool, flow and test that talks to Postgres
// (pgtests, 2026-12-22).
//
// pg is no dependency of the site (api/ reaches Supabase over HTTP), so it is installed apart from any
// checkout. Each tool looked for it on its own, at PG_MODULE or /tmp/pg, and nothing on the box put it at
// /tmp/pg: rel-m525's ownedparts and canbuild exited at once, and every CI gate before had skipped the
// Postgres tests for the same want, which hid four reds. Now each looks here, in this order:
//   pg:       PG_MODULE when it is set (and then only there), the box's own install (DURABLE, made by
//             INSTALL), /tmp/pg.
//   Postgres: PG_BIN when it is set, else Admission's embedded copy (a folder with initdb and postgres).
// A piece not found is said in a line, with how to get it (missing()).
//
//   node tools/pgwhere.mjs          pg's path, or the line on stderr and exit 1
//   node tools/pgwhere.mjs --env    {"PG_MODULE", "PG_BIN", "missing"} as JSON (tools/pgwhere.py)
import { existsSync, readdirSync } from "node:fs";
import { homedir } from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const ENTRY = "node_modules/pg/lib/index.js";
export const DURABLE = path.join(homedir(), ".local/share/brickworks/pg");
export const INSTALL = `npm install --prefix ${DURABLE} pg@8`;
const PNPM = path.join(homedir(), "Projects/admission.sh/node_modules/.pnpm");

/// node's pg's entry file, or null.
export function pgModule(env = process.env) {
  if (env.PG_MODULE) return existsSync(env.PG_MODULE) ? env.PG_MODULE : null;
  return [path.join(DURABLE, ENTRY), path.join("/tmp/pg", ENTRY)].find((one) => existsSync(one)) || null;
}

/// A folder with Postgres's initdb and postgres, or null.
export function postgresBin(env = process.env) {
  let bin = env.PG_BIN || "";
  if (!bin) {
    const made = existsSync(PNPM) ? readdirSync(PNPM).filter((one) => one.startsWith("@embedded-postgres+linux-x64@")).sort() : [];
    bin = made.length ? path.join(PNPM, made[0], "node_modules/@embedded-postgres/linux-x64/native/bin") : "";
  }
  return bin && existsSync(path.join(bin, "postgres")) && existsSync(path.join(bin, "initdb")) ? bin : null;
}

/// What is not here, in a line, or "" when pg is (and Postgres too, with [server]).
export function missing({ server = false, env = process.env } = {}) {
  const lacks = [];
  if (!pgModule(env)) {
    lacks.push(env.PG_MODULE ? `node's pg: PG_MODULE=${env.PG_MODULE} is not there` : `node's pg: none at PG_MODULE, ${DURABLE} or /tmp/pg (${INSTALL})`);
  }
  if (server && !postgresBin(env)) {
    lacks.push(env.PG_BIN ? `Postgres: PG_BIN=${env.PG_BIN} has no initdb and postgres` : `Postgres: no PG_BIN, and no embedded copy under ${PNPM}`);
  }
  return lacks.join("; ");
}

/// node's pg itself (its default export), or null; [who] names the caller in the line said when it is not here.
export async function importPg(who) {
  const found = pgModule();
  if (!found) {
    console.log(`${who}: ${missing()}`);
    return null;
  }
  return (await import(pathToFileURL(found).href)).default;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  if (process.argv.includes("--env")) {
    console.log(JSON.stringify({ PG_MODULE: pgModule(), PG_BIN: postgresBin(), missing: missing({ server: true }) }));
  } else if (pgModule()) {
    console.log(pgModule());
  } else {
    console.error(`pgwhere: ${missing()}`);
    process.exit(1);
  }
}
