"""The month offered where a model is, and its one-tap entry, held at the server's edge (challengedoor, round 2):
api/_challenges.js monthOffer, enter (POST ?op=enter) and challengeEntry (?op=challenge_entry), run as the API runs
them over a stand-in database (fetch answered here) and a real signature check (a key made for the run).

- monthOffer offers the month only while it takes entries, the model keeps its rules, is not in it and its maker has
  under three in it, and never for a model credited to somebody else (an LDraw Library model's modeller);
- op=enter refuses a model credited to somebody else before anything is written, refuses (and takes back) an entry
  that landed in another challenge than the one offered, and says founder only when this entry gave it;
- challengeEntry says how the model was made (its own record), and offers nothing for a credited model;
- the home's card offers no start for a month whose entries have closed.
"""
from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

HARNESS = r"""
import { webcrypto } from "node:crypto";
process.env.SUPABASE_URL = "https://db.test";
process.env.SUPABASE_SECRET_KEY = "k";
process.env.SUPABASE_PUBLISHABLE_KEY = "p";
const keys = await webcrypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
const jwk = { ...(await webcrypto.subtle.exportKey("jwk", keys.publicKey)), kid: "k1", alg: "ES256" };
const b64 = (bytes) => Buffer.from(bytes).toString("base64url");
async function token(sub) {
  const head = b64(JSON.stringify({ alg: "ES256", kid: "k1", typ: "JWT" }));
  const claims = b64(JSON.stringify({ sub, email: "delivered+door@resend.dev", aud: "authenticated",
    iss: "https://db.test/auth/v1", exp: Math.floor(Date.now() / 1000) + 600 }));
  const signed = await webcrypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, keys.privateKey, new TextEncoder().encode(`${head}.${claims}`));
  return `${head}.${claims}.${b64(signed)}`;
}
const OWNER = "00000000-0000-4000-8000-000000000001";
const MONTH = { id: 109, title: "Winter village", starts_on: "2026-12-01", ends_on: "2026-12-31",
  rules: { most_parts: null, set_number: null, set_name: null, tested: false } };
let world = {};
let calls = [];
const reply = (body, status = 200) => new Response(body === undefined ? "" : JSON.stringify(body), { status });
globalThis.fetch = async (url, init = {}) => {
  const at = new URL(url);
  const path = at.pathname + at.search;
  calls.push(`${init.method || "GET"} ${at.pathname}`);
  if (at.pathname.endsWith("/jwks.json")) return reply({ keys: [jwk] });
  const rpc = at.pathname.replace("/rest/v1/rpc/", "");
  if (rpc === "challenge_for_model") return world.forModel instanceof Error ? reply({ message: "x" }, 500) : reply(world.forModel);
  if (rpc === "challenge_rounds_of") return reply(world.rounds ?? null);
  if (rpc === "challenge_words") return reply({});
  // challenge_entries as the database keeps them (world.table: week and month entries in the one table), each
  // function changing it as its SQL does: an entry made in the challenge it lands in; challenge_withdraw takes
  // the model's entries out of every open challenge (supabase/challenges.sql), the week's with the month's.
  const sent = init.body ? JSON.parse(init.body) : {};
  if (rpc === "challenge_enter_round") {
    if (world.entered?.entered && world.table) world.table.push({ challenge: world.entered.challenge, model: sent.model_id, owner: sent.account });
    return reply(world.entered);
  }
  if (rpc === "challenge_withdraw") {
    if (world.table) world.table = world.table.filter((row) => !(row.model === sent.model_id && row.owner === sent.account));
    return reply(true);
  }
  if (rpc === "founder_claim") return reply(world.claim ?? null);
  if (rpc === "founder_claim_said") return world.claimSaid === undefined ? reply({ message: "no such function" }, 404) : reply(world.claimSaid);
  if (at.pathname === "/rest/v1/founders") return world.founders instanceof Error ? reply({ message: "x" }, 500) : reply(world.founders ?? []);
  if (at.pathname === "/rest/v1/shared_models") return reply(world.rows ?? []);
  return reply(null);
};
const api = await import("./api/_challenges.js");
const { challengePostHtml } = await import("./web/home-feed.js");
function respond() {
  const out = { status: 0, body: null };
  return { out, response: { setHeader() {}, status(s) { out.status = s; return this; }, json(b) { out.body = b; return this; } } };
}
async function enter(given) {
  calls = [];
  const { out, response } = respond();
  try {
    await api.enter({ method: "POST", headers: { authorization: `Bearer ${await token(OWNER)}` }, body: given, query: {} }, response);
  } catch (trouble) {
    out.status = trouble.status || 400;
    out.body = { thrown: String(trouble.message || trouble) };
  }
  return { ...out, calls: [...calls] };
}
async function entry(row) {
  world.rows = [row];
  const { out, response } = respond();
  await api.challengeEntry({ method: "GET", headers: { authorization: `Bearer ${await token(OWNER)}` }, query: { id: row.id } }, response);
  return out.body;
}
const offer = async (forModel, extra = {}) => {
  world = { forModel, ...extra };
  return api.monthOffer("https://x", OWNER, "ModelOne01", extra.options || {});
};
const keeps = { ok: true };
const out = {};
out.offered = await offer({ challenge: MONTH, entry: null, entries: 0, check: keeps });
out.inIt = await offer({ challenge: MONTH, entry: { way: "hand" }, entries: 1, check: keeps });
out.breaks = await offer({ challenge: MONTH, entry: null, entries: 0, check: { ok: false } });
out.three = await offer({ challenge: MONTH, entry: null, entries: 3, check: keeps });
out.none = await offer({ challenge: null });
out.judging = await offer({ challenge: MONTH, entry: null, entries: 0, check: keeps },
  { rounds: { rounds: true, round: "judging", entries_until: "2026-12-20", votes_from: "2026-12-24" } });
out.unread = await offer(new Error("down"));
out.credited = await offer({ challenge: MONTH, entry: null, entries: 0, check: keeps },
  { options: { modelled: { name: "Some Modeller", page: "https://library.ldraw.org/omr/sets/1" } } });

const credit = { name: "Some Modeller", page: "https://library.ldraw.org/omr/sets/1" };
world = { rows: [{ owner: OWNER, modelled_by: credit }], entered: { entered: true, challenge: 109, title: "Winter village" } };
out.enterCredited = await enter({ model: "ModelOne01", way: "hand", challenge: 109 });
world = { rows: [{ owner: OWNER, modelled_by: null }], forModel: { challenge: { ...MONTH, id: 110, title: "It moves" }, entry: null, entries: 0, check: { ok: true } },
  entered: { entered: true, challenge: 110, title: "It moves" }, founders: [], claim: 7 };
out.enterMoved = await enter({ model: "ModelOne01", way: "hand", challenge: 109 });
world = { rows: [{ owner: OWNER, modelled_by: null }], entered: { entered: true, challenge: 109, title: "Winter village" }, founders: [], claim: 7 };
out.enterFirst = await enter({ model: "ModelOne01", way: "hand", challenge: 109 });
world = { rows: [{ owner: OWNER, modelled_by: null }], entered: { entered: true, challenge: 109, title: "Winter village" }, founders: [{ no: 7 }], claim: 7 };
out.enterHad = await enter({ model: "ModelOne01", way: "hand", challenge: 109 });
world = { rows: [{ owner: OWNER, modelled_by: null }], entered: { entered: true, challenge: 109, title: "Winter village" }, founders: new Error("down"), claim: 7 };
out.enterUnread = await enter({ model: "ModelOne01", way: "hand", challenge: 109 });
world = { rows: [{ owner: OWNER, modelled_by: null }], entered: { entered: true, challenge: 109, title: "Winter village" }, claimSaid: { no: 8, new: true } };
out.enterSaidNew = await enter({ model: "ModelOne01", way: "hand", challenge: 109 });
world = { rows: [{ owner: OWNER, modelled_by: null }], entered: { entered: true, challenge: 109, title: "Winter village" }, claimSaid: { no: 8, new: false } };
out.enterSaidHad = await enter({ model: "ModelOne01", way: "hand", challenge: 109 });
world = { rows: [{ owner: OWNER, modelled_by: null }], entered: { entered: true, challenge: 109, title: "Winter village" }, founders: [], claim: 7 };
out.enterBadId = await enter({ model: "ModelOne01", way: "hand", challenge: "x" });
// A model in this week's quick build (940), pressed for the month offered (109) after It moves (110) opened.
const weekEntry = { challenge: 940, model: "ModelOne01", owner: OWNER };
world = { rows: [{ owner: OWNER, modelled_by: null }], table: [{ ...weekEntry }],
  forModel: { challenge: { ...MONTH, id: 110, title: "It moves" }, entry: null, entries: 0, check: keeps },
  entered: { entered: true, challenge: 110, title: "It moves" }, founders: [], claim: 7 };
out.staleWeek = { ...(await enter({ model: "ModelOne01", way: "hand", challenge: 109 })), table: world.table };
// The month turning over in the instant between that read and the entry: kept where it landed, said so, nothing taken back.
world = { rows: [{ owner: OWNER, modelled_by: null }], table: [{ ...weekEntry }],
  forModel: { challenge: MONTH, entry: null, entries: 0, check: keeps },
  entered: { entered: true, challenge: 110, title: "It moves" }, founders: [], claim: 7 };
out.raceWeek = { ...(await enter({ model: "ModelOne01", way: "hand", challenge: 109 })), table: world.table };

world = { forModel: { challenge: MONTH, entry: null, entries: 0, check: keeps } };
out.entryMade = await entry({ id: "ModelOne01", owner: OWNER, listed: true, author: "Ada", barred: false, made_with: "assistant", tags: [], modelled_by: null });
out.entryTagged = await entry({ id: "ModelOne01", owner: OWNER, listed: true, author: "Ada", barred: false, made_with: null, tags: ["ai-designed"], modelled_by: null });
out.entryCredited = await entry({ id: "ModelOne01", owner: OWNER, listed: true, author: "Ada", barred: false, made_with: "hand", tags: [], modelled_by: credit });

const week = { id: 934, title: "Rooftop at midnight", start: "/app?copy=MgJTRoRjUZ" };
const month = { id: 109, title: "Winter village", state: "open", starts_on: "2026-12-01", ends_on: "2026-12-31", groups: [] };
out.cardJudging = challengePostHtml({ ...month, rounds: true, round: "judging", entries_until: "2026-12-20", votes_from: "2026-12-24" }, [], week);
out.cardEntries = challengePostHtml({ ...month, rounds: true, round: "entries", entries_until: "2099-12-30", votes_from: "2099-12-31" }, [], week);
out.cardPast = challengePostHtml({ ...month, entries_until: "2020-01-01", votes_from: "2020-01-02" }, [], week);
console.log(JSON.stringify(out));
"""


def said() -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", HARNESS], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr[-3000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_month_is_offered_only_while_it_may_be_entered() -> None:
    if shutil.which("node") is None:
        return
    got = said()
    assert got["offered"] and got["offered"]["id"] == 109 and got["offered"]["title"] == "Winter village"
    for case in ("inIt", "breaks", "three", "none", "judging", "unread"):
        assert got[case] is None, case


def test_a_model_credited_to_somebody_else_is_never_offered_nor_entered() -> None:
    if shutil.which("node") is None:
        return
    got = said()
    assert got["credited"] is None
    refused = got["enterCredited"]
    assert refused["status"] == 422 and refused["body"]["refused"] == "modelled", refused
    assert "Some Modeller" in refused["body"]["error"]
    assert not any("challenge_enter" in call for call in refused["calls"]), "refused before anything is written"
    assert got["entryCredited"]["challenge"] is None


def test_a_stale_month_press_writes_nothing_and_keeps_the_weeks_entry() -> None:
    if shutil.which("node") is None:
        return
    got = said()
    stale = got["staleWeek"]
    assert stale["status"] == 409 and stale["body"]["refused"] == "moved", stale
    assert stale["body"]["challenge"] == 110 and stale["body"]["title"] == "It moves"
    assert {"challenge": 940, "model": "ModelOne01", "owner": "00000000-0000-4000-8000-000000000001"} in stale["table"], \
        "the week's entry is still there"
    assert not any(row["challenge"] in (109, 110) for row in stale["table"]), "no month entry made or left"
    assert not any("challenge_enter" in call or "challenge_withdraw" in call for call in stale["calls"]), \
        "refused before anything is written, and nothing taken back"
    race = got["raceWeek"]
    assert race["status"] == 201 and race["body"]["challenge"] == 110 and race["body"]["title"] == "It moves", race
    assert len(race["table"]) == 2 and not any("challenge_withdraw" in call for call in race["calls"]), \
        "a turn-over between the read and the entry keeps both entries and says where it landed"


def test_an_entry_lands_only_in_the_challenge_it_was_offered() -> None:
    if shutil.which("node") is None:
        return
    got = said()
    moved = got["enterMoved"]
    assert moved["status"] == 409 and moved["body"]["refused"] == "moved", moved
    assert not any("challenge_enter" in call or "challenge_withdraw" in call for call in moved["calls"]), "refused before writing"
    assert "founder" not in moved["body"]
    assert got["enterBadId"]["status"] == 400, got["enterBadId"]


def test_the_founding_number_is_said_only_when_this_entry_gave_it() -> None:
    if shutil.which("node") is None:
        return
    got = said()
    first = got["enterFirst"]
    assert first["status"] == 201 and first["body"]["challenge"] == 109 and first["body"]["founder"] == 7, first
    assert got["enterHad"]["status"] == 201 and "founder" not in got["enterHad"]["body"]
    assert got["enterUnread"]["status"] == 201 and "founder" not in got["enterUnread"]["body"], "unknown before: not said"
    # With supabase/founder_claim_said.sql: the claim itself says whether this call gave it (two at once: one says it).
    assert got["enterSaidNew"]["body"].get("founder") == 8, got["enterSaidNew"]
    assert got["enterSaidHad"]["status"] == 201 and "founder" not in got["enterSaidHad"]["body"]
    assert not any(call.endswith("/founders") for call in got["enterSaidNew"]["calls"]), "no read first once the file is there"


def test_the_models_own_record_says_how_it_was_made() -> None:
    if shutil.which("node") is None:
        return
    got = said()
    assert got["entryMade"]["made"] == "assistant" and got["entryMade"]["challenge"]["id"] == 109
    assert got["entryTagged"]["made"] == "assistant"


def test_no_start_on_the_card_once_entries_have_closed() -> None:
    if shutil.which("node") is None:
        return
    got = said()
    assert "challenge-start" not in got["cardJudging"] and "post-entries none" in got["cardJudging"]
    assert 'id="challenge-start"' in got["cardEntries"]
    assert "challenge-start" not in got["cardPast"], "the shelves' line: its last day of entries gone by"
