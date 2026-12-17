// A signed-in person's saved models, kept with their account as well as in
// the browser (2026-10-23, supabase/account_models.sql).
//
//   GET  /api/models          the account's models: {models: [{name,
//                             version, parts, bytes, sum, saved_at}],
//                             kept: {models, bytes, most_models,
//                             most_bytes}}, bytes as stored (left out
//                             until account_models_delete.sql is applied),
//                             never the files themselves; {models: [],
//                             off: <why>} where none are kept here. With
//                             supabase/account_model_lineage.sql each row
//                             has base too, the version it was made from
//                             (null where not known), and the list ended:
//                             [{name, version, at}], each name deleted and
//                             the last version deleted, newest first; or
//                             ended: null and ended_why when that could not
//                             be read just now (no delete is to be taken
//                             from the list then)
//   GET  /api/models?name=X   one model: {name, version, parts, sum, model},
//                             model the .ldr gzipped, in base64
//   POST /api/models          a save: {name, base, model}, model the same
//                             way, base the version it was made from (0 for
//                             a model this browser has never had from the
//                             account). {name, version}, with same when it
//                             was kept already, and conflict when it was
//                             made from an older version than the one there:
//                             then it is kept beside that one under a name
//                             of its own ("Castle 2"), and neither is lost;
//                             inserted when it is a model new to the account.
//                             A save kept already, sent again from the same
//                             base (its answer lost), is answered as the
//                             version it was kept as, same; and a name
//                             deleted and saved again goes on from its last
//                             version, never 1 again, so an old base or an
//                             old delete never reaches the newer model
//                             (account_model_lineage.sql)
//   DELETE /api/models?name=X&version=N
//                             a model deleted in the app, as it was at
//                             version N: {name, deleted}, or {name, gone}
//                             when the account had none; {name, kept: M}
//                             when version M was saved since elsewhere,
//                             which is kept and never deleted unseen
//                             (supabase/account_models_delete.sql). A
//                             rename is a delete and a save under the new
//                             name.
//
// The app saves into the browser as it always has, and sends each save
// here once it is made (src/account/cloud_models.gd); every browser the
// person signs in to puts the account's models in File, Open.
//
// Checked at this edge, before anything is kept: a sign-in; a name of one
// line, 1 to 60 characters, none a file name may not have; base a whole
// number; the model gzip of UTF-8 text with no NUL in it, at most MOST_RAW
// once unzipped and MOST_STORED as sent. Its part count and its sum are
// worked out here from the file, never taken from the client. How many
// models and how much an account may keep is held by the database, in one
// transaction per account, so no script of requests at once gets past it
// (save_account_model: 500 models, 64 MB as stored).
//
// And how many a plan keeps, while plans are on (api/_billing.js): Free
// keeps 25, Pro and the owner any number (Admission's saved_models). Only a
// model new to the account counts, held in the same transaction
// (save_account_model_within, supabase/account_models_plan.sql): a save
// over one it has never does, and a delete makes room at once. Past it the
// save is answered 413 {full: "plan", error, pro: "/plans"}, and kept in
// the browser or on the computer as before. Plans off, Admission is not
// asked and the save is as it always was; a plan not known refuses nothing.
//
// Any number is any number: a plan that keeps any number (Pro, a comp of
// it, the owner) is not held to the 500 and 64 MB either
// (save_account_model_any, supabase/account_models_any.sql), and its list
// names no totals. What holds it is each model's own size and a guard
// against scripts, 1,000 models or 256 MB saved in an hour, past which the
// save is answered 429 {full: "too fast"} and the app sends it again later.
//
// The database is reached as the server alone (api/_db.js): no key a page
// holds can read or write the table. Until account_models.sql is applied
// the list says off and the rest 503, and the app keeps its models in the
// browser as before.
//
// A test account (a Resend test address, api/_auth.js isTestAccount) keeps
// models like any other, but for the one every browser flow's pages are
// signed in as (tools/web/session.mjs): dozens of pages at once, each of
// which would be sent every model the others saved. Its list is answered
// as a deployment without the table answers it, {models: [], off}, and its
// pages keep their models in the browser alone. Not an error status: a
// page check fails on any request answered with one (tools/web/check.mjs),
// and nothing is wrong. tools/web/cloud_library_flow.mjs signs in as an
// account of its own.
const SHARED_TEST = "delivered+brickworks-tests@resend.dev";

import { noted } from "./_noted.js";
import { createHash } from "node:crypto";
import { gunzipSync } from "node:zlib";
import { AuthError, authConfigured, bearer, verify } from "./_auth.js";
import { entitlementOf, keepsAny, mostModels, reportOwner } from "./_billing.js";
import { db, dbConfigured, reach } from "./_db.js";
import { afterFields, keyOf, sectionKey, trimSpace } from "./_subfiles.js";

// As supabase/account_models.sql holds them.
export const MOST_STORED = 4 * 1024 * 1024;
export const MOST_RAW = 32 * 1024 * 1024;
export const MOST_MODELS = 500;
export const MOST_BYTES = 64 * 1024 * 1024;
// A name as the app names a model's file (ModelStore._safe_name), and as
// the table's check has it.
const NAME_BAD = /[\u0000-\u001f\u007f/\\:*?"<>|]/;

export function nameOf(raw) {
  const name = typeof raw === "string" ? raw : "";
  if (!name || name.length > 60 || name !== name.trim() || NAME_BAD.test(name) || name === "." || name === "..") {
    return null;
  }
  return name;
}

/// The model's text from what was sent, or a reason it is not one.
export function modelOf(sent) {
  if (typeof sent !== "string" || !sent || sent.length > MOST_STORED || !/^[A-Za-z0-9+/]+=*$/.test(sent)) {
    return { trouble: "The model is gzipped LDraw in base64, at most 4 MB." };
  }
  let raw;
  try {
    raw = gunzipSync(Buffer.from(sent, "base64"), { maxOutputLength: MOST_RAW });
  } catch (trouble) {
    if (/maxOutputLength|buffer/i.test(String(trouble?.message || trouble))) {
      return { trouble: "That model is too big to keep with your account (more than 32 MB). It is kept in this browser." };
    }
    return { trouble: "The model is gzipped LDraw in base64." };
  }
  const text = raw.toString("utf8");
  if (text.includes("\u0000") || text.includes("�")) return { trouble: "The model is LDraw text." };
  return { text, raw };
}

/// How many parts a model's text opens as, counted as the app counts them
/// (ModelStore.count_in): each copy of a sub-model as the parts in it, and
/// not the lines inside a part the file carries. Line for line its rule:
/// each section keyed as the open keys it (sectionKey: the model's own by
/// none, so a later block of its name is the one a reference means), the
/// model the first FILE section, its lines split on any space (a file of
/// tabs counted 2 of the 4 the app counts, ofcheck F3), a part a section
/// that says it is one. Up to 2026-11-12 a shortcut or a primitive was a
/// part too, and 10265-1 was 1,357 parts here and 1,362 in the app. A
/// leading byte order mark is no part of the first line, as every reader
/// here takes it: 4558-1 was 85 parts of 856.
export function partsIn(text) {
  const refs = new Map();
  const isPart = new Map();
  const order = [];
  const blocks = new Map();
  let name = "";
  let named = false;
  let model = null;
  let lines = [];
  let head = [];
  for (const raw of `${String(text).replace(/^﻿/, "")}\n0 NOFILE`.split("\n")) {
    const line = trimSpace(raw);
    const words = line.split(/\s+/);
    const word = words[0] === "0" && words.length >= 2 ? words[1].toUpperCase() : "";
    if (word === "FILE" || word === "NOFILE") {
      if ((named || lines.length) && !refs.has(name)) {
        refs.set(name, lines);
        isPart.set(name, head.some((h) => h.startsWith("0 !LDRAW_ORG") && /part/i.test(h)));
        order.push(name);
      }
      if (named && model === null) model = name;
      named = word === "FILE";
      name = named ? sectionKey(afterFields(raw, 2), blocks) : "";
      lines = [];
      head = [];
      continue;
    }
    if (head.length < 16) head.push(line);
    if (words[0] === "1" && words.length >= 15) lines.push(keyOf(afterFields(raw, 14)));
  }
  const count = (section, depth) => {
    let n = 0;
    for (const placed of refs.get(section)) {
      if (depth < 32 && refs.has(placed) && placed !== section && !isPart.get(placed)) n += count(placed, depth + 1);
      else n += 1;
    }
    return n;
  };
  if (model !== null) return count(model, 0);
  if (!order.length) return 0;
  return count(order[0], 0);
}

function bodyOf(request) {
  let body = request.body;
  if (typeof body === "string") {
    try {
      body = JSON.parse(body);
    } catch {
      body = {};
    }
  }
  return body && typeof body === "object" ? body : {};
}

// PostgREST's answer when the table or the function is not there:
// account_models.sql not applied.
const NOT_HERE = /: 404$|: 400$/;

async function handler(request, response) {
  if (request.method === "OPTIONS") {
    return response
      .status(204)
      .setHeader("Access-Control-Allow-Origin", "*")
      .setHeader("Access-Control-Allow-Headers", "content-type, authorization")
      .setHeader("Access-Control-Allow-Methods", "GET, POST, DELETE, OPTIONS")
      .end();
  }
  response.setHeader("Access-Control-Allow-Origin", "*");
  response.setHeader("Cache-Control", "private, no-store");
  if (!["GET", "POST", "DELETE"].includes(request.method)) {
    return response.status(405).json({ error: "GET, POST a save, or DELETE one" });
  }
  if (!authConfigured() || !dbConfigured()) {
    return response.status(503).json({ error: "Accounts are not configured here." });
  }
  let claims;
  try {
    claims = await verify(bearer(request), request);
  } catch (error) {
    const status = error instanceof AuthError ? error.status : 401;
    return response.status(status).json({ error: error.message });
  }
  // Kept nowhere here: the list says so, and the app keeps them in the
  // browser alone, as before (CloudModels).
  const off = (why) => response.status(200).json({ models: [], off: why });
  if (String(claims.email || "").trim().toLowerCase() === SHARED_TEST) {
    return request.method === "GET" ? off("The shared test account keeps its models in the browser.")
      : response.status(409).json({ error: "The shared test account keeps its models in the browser." });
  }
  const owner = claims.sub;
  const unreached = (trouble, doing) => {
    const words = String(trouble?.message || trouble);
    if (NOT_HERE.test(words)) {
      console.error("models: supabase/account_models.sql is not applied here; models are kept in the browser only");
      if (request.method === "GET" && request.query?.name === undefined) {
        return off("Your account does not keep models here yet. They are kept in this browser.");
      }
      return response.status(503).json({ error: "Your account does not keep models here yet. They are kept in this browser." });
    }
    console.error(`models: ${doing}: ${words.slice(0, 120)}`);
    return response.status(502).json({ error: "Brickworks could not reach your models just now. They are kept in this browser." });
  };

  if (request.method === "GET") {
    const wanted = request.query?.name;
    if (wanted !== undefined) {
      const name = nameOf(String(wanted));
      if (!name) return response.status(422).json({ error: "That is not a model's name." });
      try {
        const rows = await db(`account_models?owner=eq.${owner}&name=eq.${encodeURIComponent(name)}`
          + "&select=name,version,parts,sum,model");
        if (!rows?.length) return response.status(404).json({ error: `Your account has no model “${name}”.` });
        return response.status(200).json(rows[0]);
      } catch (trouble) {
        return unreached(trouble, "not read");
      }
    }
    try {
      const [rows, kept, plan, lineage] = await Promise.all([
        db(`account_models?owner=eq.${owner}&select=name,version,parts,raw_bytes,sum,saved_at`
          + "&order=saved_at.desc"),
        keptBy(owner),
        entitlementOf(owner),
        lineageOf(owner),
      ]);
      return response.status(200).json({
        models: (rows || []).map((one) => ({ name: one.name, version: one.version, parts: one.parts,
          bytes: one.raw_bytes, sum: one.sum, saved_at: one.saved_at,
          ...(lineage ? { base: baseOf(lineage, one) } : {}) })),
        kept: { models: (rows || []).length, ...(kept ? { bytes: kept.bytes } : {}),
          ...(keepsAny(plan) ? {} : { most_models: MOST_MODELS, most_bytes: MOST_BYTES }) },
        ...(!lineage ? {} : lineage.unread ? { ended: null, ended_why: lineage.unread } : { ended: lineage.ended }),
      });
    } catch (trouble) {
      return unreached(trouble, "not listed");
    }
  }

  if (request.method === "DELETE") {
    const name = nameOf(String(request.query?.name ?? ""));
    if (!name) return response.status(422).json({ error: "That is not a model's name." });
    const version = Number(request.query?.version);
    if (!Number.isInteger(version) || version < 1) {
      return response.status(422).json({ error: "version is the version that was deleted." });
    }
    try {
      return response.status(200).json(await db("rpc/delete_account_model",
        { method: "POST", body: { p_owner: owner, p_name: name, p_version: version } }));
    } catch (trouble) {
      return unreached(trouble, "not deleted");
    }
  }

  const body = bodyOf(request);
  const name = nameOf(body.name);
  if (!name) return response.status(422).json({ error: "A model's name is one line of 1 to 60 characters, without / \\ : * ? \" < > |." });
  const base = Number(body.base ?? 0);
  if (!Number.isInteger(base) || base < 0) return response.status(422).json({ error: "base is the version the save was made from, or 0." });
  const model = modelOf(body.model);
  if (model.trouble) return response.status(/too big/.test(model.trouble) ? 413 : 422).json({ error: model.trouble });
  // The plan's limit: nothing asked while plans are off.
  await reportOwner(claims);
  const plan = await entitlementOf(owner);
  const most = mostModels(plan);
  let kept;
  try {
    kept = await saved({
      p_owner: owner, p_name: name, p_base: base, p_model: body.model, p_raw_bytes: model.raw.length,
      p_parts: partsIn(model.text), p_sum: createHash("sha256").update(model.raw).digest("hex"),
    }, most, keepsAny(plan));
  } catch (trouble) {
    return unreached(trouble, "not saved");
  }
  if (kept.full === "plan") {
    return response.status(413).json({ full: "plan", pro: "/plans", error: keepsAtMost(plan.plan.name, most) });
  }
  // full says which, for the app to word it for where the model is kept
  // (a browser, a computer) and to offer to delete old ones.
  if (kept.full === "too many") {
    return response.status(413).json({ full: "too many",
      error: `Your account keeps ${MOST_MODELS} models at most. This one is kept in this browser.` });
  }
  if (kept.full === "too big") {
    return response.status(413).json({ full: "too big",
      error: "Your account keeps 64 MB of models at most, and this one would go past it. It is kept in this browser." });
  }
  if (kept.full === "too fast") {
    return response.status(429).json({ full: "too fast",
      error: "That is a lot of models saved in an hour. This one is kept in this browser, and sent again later." });
  }
  return response.status(200).json(kept);
}

/// How many models [owner] keeps and how much, as stored: {models, bytes},
/// or null where account_models_delete.sql is not applied yet.
async function keptBy(owner) {
  try {
    return await db("rpc/account_models_kept", { method: "POST", body: { p_owner: owner } });
  } catch {
    return null;
  }
}

/// What [owner] deleted, and what each version kept was made from
/// (supabase/account_model_lineage.sql): {ended: [{name, version, at}],
/// bases: {name: {version, base}}}; null where that file is not applied yet
/// (its function answers 404), and the list goes out as it did before it;
/// or {unread: why} where it is there but could not be read just now (an
/// outage, a timeout, an answer not its shape): the list then says ended:
/// null and why, so a client tells "not read" from "not here" and infers no
/// delete from it (the review's F5).
async function lineageOf(owner) {
  const unread = { unread: "What the account deleted could not be read just now." };
  let got;
  try {
    got = await db("rpc/account_model_lineage", { method: "POST", body: { p_owner: owner } });
  } catch (trouble) {
    const words = String(trouble?.message || trouble);
    if (/: 404$/.test(words)) return null;
    console.error(`models: lineage not read: ${words.slice(0, 120)}`);
    return unread;
  }
  if (Array.isArray(got?.ended) && got.bases && typeof got.bases === "object") return got;
  console.error("models: lineage not read: an answer not its shape");
  return unread;
}

/// The version [one] (a list row) was made from, as [lineage] has it, or
/// null where it is not known: a version kept before account_model_lineage.sql,
/// or a save that landed between the list's two reads.
export function baseOf(lineage, one) {
  const known = lineage?.bases?.[one.name];
  return known && known.version === one.version && Number.isInteger(known.base) ? known.base : null;
}

/// What a save past the plan's limit is answered with.
export function keepsAtMost(plan, most) {
  return `${plan} keeps ${most} models in your account. Delete one, or get Pro for unlimited.`;
}

/// save_account_model, as the server, save_account_model_within for a
/// plan that keeps at most [most], or save_account_model_any for one that
/// keeps any number ([any]): what it kept, or {full} with its refusal
/// ("too many", "too big", "plan", "too fast"), which PostgREST answers 400
/// with the words that api/_db.js does not pass on.
async function saved(args, most = null, any = false) {
  const within = most !== null;
  const name = any ? "save_account_model_any" : within ? "save_account_model_within" : "save_account_model";
  const base = String(process.env.SUPABASE_URL || "").replace(/\/+$/, "");
  const key = process.env.SUPABASE_SECRET_KEY;
  const answer = await reach(`database POST rpc/${name}`, 20, `${base}/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: { apikey: key, authorization: `Bearer ${key}`, "content-type": "application/json" },
    body: JSON.stringify(within ? { ...args, p_most: most } : args),
  });
  if (answer.ok) return answer.json();
  const said = await answer.json().catch(() => ({}));
  const full = /^models: (too many|too big|plan|too fast)$/.exec(String(said?.message || ""));
  if (answer.status === 400 && full) return { full: full[1] };
  // A mistake of ours is never the person's to pay for: kept without the
  // plan's limit until the file is applied, and within the totals until
  // the other is.
  if (any && answer.status === 404) {
    console.error("models: supabase/account_models_any.sql is not applied here; saved within the account's totals");
    return saved(args);
  }
  if (within && answer.status === 404) {
    console.error("models: supabase/account_models_plan.sql is not applied here; saved without the plan's limit");
    return saved(args);
  }
  throw new Error(`database POST rpc/${name}: ${answer.status}`);
}

// Each 5xx kept for the owner's server-errors notification (api/_noted.js).
export default noted("models", handler);
