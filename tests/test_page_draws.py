"""A page's reads answered by one round trip (pagedraw, 2026-12-22).

At 11:23:44Z on 12-22, 51 stale model pages were drawn again at once, each
with 20 PostgREST requests in seven waves; 59 requests then waited 15-28 s for
a connection. supabase/page_draws.sql page_model answers every read a model's
draw makes in one call, and api/_db.js withReads answers the draw's db() calls
from it. Held here with fetch stubbed: a read among them asks nothing and is a
fresh copy each time; a body's key order does not matter; one not among them is
asked of PostgREST and named in the log; avatars_of answers any of the handles
it was asked for; with no reads (before the file) every read is asked; and a
function not there yet (404) is null, so the page is drawn as before.

tools/page_draws_compare.mjs proves the function's answers equal PostgREST's
(bench/results/pagedraw-2026-12-22: 105 of 105), and the relay's diff that a
model's page is the same bytes drawn either way."""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

SCRIPT = r"""
process.env.SUPABASE_URL = "https://db.example";
process.env.SUPABASE_SECRET_KEY = "k";
const asked = [];
let answer = (url) => new Response(JSON.stringify([{ fetched: url }]), { status: 200 });
globalThis.fetch = async (url, init = {}) => { asked.push(`${init.method || "GET"} ${String(url).replace("https://db.example/rest/v1/", "")} ${init.body || ""}`.trim()); return answer(String(url)); };
const logged = [];
console.error = (line) => logged.push(String(line));
const { db, withReads, drawReads } = await import("./api/_db.js");
const reads = [
  { get: "share_versions?model=eq.AbcdeFghij&select=n,at&order=n.desc&limit=100", answer: [{ n: 2, at: "x" }] },
  { rpc: "gallery_models", args: { query: { sort: "top", tests: false, kind: "town", size: 24 } }, answer: [{ id: "A" }] },
  { rpc: "avatars_of", args: { handles: ["amy", "bob", "cat"] }, answer: [{ handle: "amy", avatar: "1" }, { handle: "cat", avatar: "3" }],
    subset: { arg: "handles", row: "handle" } },
];
const out = {};
await withReads(reads, async () => {
  const first = await db("share_versions?model=eq.AbcdeFghij&select=n,at&order=n.desc&limit=100");
  first[0].n = 99;
  out.again = await db("share_versions?model=eq.AbcdeFghij&select=n,at&order=n.desc&limit=100");
  out.reordered = await db("rpc/gallery_models", { method: "POST", body: { query: { size: 24, kind: "town", tests: false, sort: "top" } } });
  out.faces = await db("rpc/avatars_of", { method: "POST", body: { handles: ["cat", "bob"] } });
  out.askedBefore = asked.length;
  out.outside = await db("rpc/avatars_of", { method: "POST", body: { handles: ["amy", "dan"] } });
  out.missed = await db("shared_models?id=eq.AbcdeFghij&select=owner");
});
out.asked = [...asked];
out.logged = logged;
asked.length = 0;
await withReads(null, async () => { out.none = await db("share_versions?model=eq.AbcdeFghij&select=n,at&order=n.desc&limit=100"); });
out.noneAsked = asked.length;
answer = () => new Response(JSON.stringify({ message: "Could not find the function" }), { status: 404 });
out.notYet = await drawReads("page_model", { p_model: "AbcdeFghij", p_version: null });
console.log(JSON.stringify(out));
"""


def run() -> dict | None:
    if shutil.which("node") is None:
        return None
    done = subprocess.run(["node", "--input-type=module", "-e", SCRIPT], cwd=ROOT, capture_output=True, text=True,
                          timeout=60, check=True)
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_a_read_among_the_draws_asks_nothing_and_is_a_fresh_copy() -> None:
    said = run()
    if said is None:
        return
    assert said["again"] == [{"n": 2, "at": "x"}], said["again"]
    assert said["reordered"] == [{"id": "A"}], said["reordered"]
    assert said["askedBefore"] == 0, said["asked"]


def test_faces_are_answered_for_any_handles_it_was_asked_for() -> None:
    said = run()
    if said is None:
        return
    assert said["faces"] == [{"handle": "cat", "avatar": "3"}], said["faces"]
    # A handle it was not asked for is asked of PostgREST, whole.
    assert said["asked"][0].startswith("POST rpc/avatars_of") and '"dan"' in said["asked"][0], said["asked"]


def test_a_read_besides_them_is_asked_and_named_without_its_values() -> None:
    said = run()
    if said is None:
        return
    assert said["asked"][1].startswith("GET shared_models?id=eq.AbcdeFghij"), said["asked"]
    assert len(said["asked"]) == 2, said["asked"]
    line = [one for one in said["logged"] if one.startswith("reads:")]
    assert line == ["reads: asked besides its function: POST rpc/avatars_of, GET shared_models"], said["logged"]


def test_with_no_reads_every_read_is_asked_as_before() -> None:
    said = run()
    if said is None:
        return
    assert said["noneAsked"] == 1 and said["none"][0]["fetched"].endswith("limit=100"), said
    # Before supabase/page_draws.sql is applied: null, and the page is drawn as before.
    assert said["notYet"] is None
