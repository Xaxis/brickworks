"""The gallery's shelves drawn from one round trip (pagecost, 2026-12-22).

A draw of /api/share?op=shelves asked PostgREST 13 times, one of them
challenge_settle_due's write. supabase/page_shelves.sql answers all 13 in one
call (the write first), and api/share.js shelves draws from its reads
(api/_db.js withReads). Held here by the real handler over the design
stand-in's database (tools/web/design_stand_in.mjs): the shelves drawn as before,
every PostgREST request and its answer kept; then drawn again with page_shelves
answering those reads and every other request failing. The answer is the same
bytes and nothing but page_shelves was asked (a function the stand-in has not,
which answers 404, is asked as before). Before the file (page_shelves 404) the
shelves are drawn as they were.

tools/page_draws_compare.mjs proves page_shelves' answers equal PostgREST's on
the live database (bench/results/pagecost-2026-12-22/page_shelves_dry_compare.out),
and the relays' diff that the shelves are the same bytes drawn either way."""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

SCRIPT = r"""
const s = await import('./tools/web/design_stand_in.mjs');
await s.serverAsk('api', { name: 'share', query: { op: 'shelves' } });
const stand = globalThis.fetch;
const rest = (url) => { const at = String(url).indexOf('/rest/v1/'); return at < 0 ? null : String(url).slice(at + 9); };
let mode = 'record';
const seen = [];
const asked = [];
let reads = [];
globalThis.fetch = async (input, init = {}) => {
  const url = typeof input === 'string' || input instanceof URL ? String(input) : input.url;
  const path = rest(url);
  if (path === null) return stand(input, init);
  const method = String(init.method || 'GET').toUpperCase();
  asked.push(`${method} ${path.split('?')[0]}`);
  if (path === 'rpc/page_shelves') {
    if (mode === 'record') return new Response('{"message":"Could not find the function"}', { status: 404 });
    return new Response(JSON.stringify(reads), { status: 200, headers: { 'content-type': 'application/json' } });
  }
  if (mode === 'replay') {
    const before = seen.find((one) => one.method === method && one.path === path && one.body === (init.body || ''));
    if (!(before && before.status === 404)) return new Response('{"message":"down"}', { status: 503 });
  }
  const answer = await stand(input, init);
  const text = await answer.clone().text();
  if (mode === 'record') seen.push({ method, path, body: init.body || '', status: answer.status, text });
  return answer;
};
const first = await s.serverAsk('api', { name: 'share', query: { op: 'shelves' } });
const firstAsked = [...asked];
reads = seen.filter((one) => one.status === 200).map((one) => (one.method === 'POST'
  ? { rpc: one.path.replace('rpc/', ''), args: JSON.parse(one.body || '{}'), answer: one.text ? JSON.parse(one.text) : null }
  : { get: one.path, answer: JSON.parse(one.text) }));
mode = 'replay';
asked.length = 0;
const second = await s.serverAsk('api', { name: 'share', query: { op: 'shelves' } });
console.log(JSON.stringify({ first: { status: first.status, body: first.html }, second: { status: second.status, body: second.html },
  firstAsked, secondAsked: [...asked], notThere: seen.filter((one) => one.status === 404).map((one) => `${one.method} ${one.path.split('?')[0]}`),
  reads: reads.length }));
"""


def test_the_shelves_are_drawn_from_page_shelves_alone() -> None:
    if shutil.which("node") is None:
        return
    done = subprocess.run(["node", "--input-type=module", "-e", SCRIPT], cwd=ROOT, capture_output=True, text=True,
                          timeout=180, check=True, stdin=subprocess.DEVNULL)
    said = json.loads(done.stdout.strip().splitlines()[-1])
    # Before the file: page_shelves answers 404 and every read is asked, as it was.
    assert said["first"]["status"] == 200 and said["firstAsked"][0] == "POST rpc/page_shelves", said["firstAsked"][:3]
    assert len(said["firstAsked"]) > 5 and said["reads"] > 5, said["firstAsked"]
    # With it: the same bytes, and nothing asked but page_shelves and the
    # functions the stand-in has not (404 either way).
    assert said["second"] == said["first"]
    besides = [one for one in said["secondAsked"] if one != "POST rpc/page_shelves" and one not in said["notThere"]]
    assert besides == [], besides
    assert said["secondAsked"].count("POST rpc/page_shelves") == 1


def test_page_shelves_sql_makes_the_write_first_and_is_for_the_server_alone() -> None:
    text = (ROOT / "supabase" / "page_shelves.sql").read_text()
    body = text[text.index("as $$"):text.index("\n$$;")]
    # The settle before any read, so the reads see what it counted.
    assert body.index("public.challenge_settle_due(tests)") < body.index("public.gallery_pick(tests)")
    assert "\nvolatile\n" in text and "security invoker" in text
    assert "revoke all on function public.page_shelves(boolean) from public, anon, authenticated;" in text
    assert "grant execute on function public.page_shelves(boolean) to service_role;" in text
