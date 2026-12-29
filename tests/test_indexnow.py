"""Search engines told each day of the site's new and changed pages (searchreach, 2026-12-28; api/_indexnow.js).

The front's daily cron (api/share.js feature) sends IndexNow what the sitemaps list whose day is in the last
25 hours, built by the sitemaps' own functions. Only live's own run sends: VERCEL_ENV production and the
request Vercel's cron (at the deployment's own address, as Vercel calls it) or anybody at brickworks.diy; a
preview's checks, which run the cron as production too, never do. A failed send is said and changes nothing
else. indexNowBody, pure, never lets through another host, a noindex address or more than 10,000.

Everything here runs the real handlers with fetch answered in-process: nothing reaches IndexNow or a database.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from robots_rules import allows  # noqa: E402
needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="node is not installed")
KEY = "e59c387a89546b2a7b18368de2405245"


def node(script: str, env: dict | None = None) -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=180, env={**os.environ, **(env or {})})
    assert done.returncode == 0, done.stderr[-3000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_key_file_is_the_key_alone_at_the_sites_root() -> None:
    assert (ROOT / f"web/{KEY}.txt").read_bytes() == KEY.encode()
    source = (ROOT / "api/_indexnow.js").read_text()
    assert f'export const KEY = "{KEY}";' in source
    robots = (ROOT / "web/robots.txt").read_text()
    # Nothing in robots.txt shuts it from the engines IndexNow tells (they read it back to know the ping is ours).
    for agent in ["*", "Bingbot", "YandexBot", "Seznambot", "Naver"]:
        assert allows(robots, f"/{KEY}.txt", agent), agent


@needs_node
def test_the_body_sends_only_this_sites_new_pages_of_the_kinds_the_sitemaps_list() -> None:
    said = node("""
const { indexNowBody, MOST } = await import('./api/_indexnow.js');
const now = Date.parse('2026-12-28T00:07:00Z');
const at = (hours) => new Date(now - hours * 3600e3).toISOString();
const rows = [
  { loc: 'https://brickworks.diy/m/FreshModl1', when: at(2) },
  { loc: 'https://brickworks.diy/de/m/FreshModl1', when: at(2) },
  { loc: 'https://brickworks.diy/m/FreshModl1', when: at(3) },              // the same page twice: once
  { loc: 'https://brickworks.diy/u/new-maker', when: at(20) },
  { loc: 'https://brickworks.diy/c/ListFresh1', when: at(24.5) },
  { loc: 'https://brickworks.diy/challenge?id=109', when: '2026-12-28' },   // a day: changed some time in it
  { loc: 'https://brickworks.diy/fr/challenge?id=108', when: '2026-12-27' },
  { loc: 'https://brickworks.diy/talk/t/12/hinges-at-45', when: at(1) },
  { loc: 'https://brickworks.diy/', when: '2026-12-27' },
  { loc: 'https://brickworks.diy/es', when: '2026-12-27' },
  // Too old, or no day kept:
  { loc: 'https://brickworks.diy/m/OldModel01', when: at(26) },
  { loc: 'https://brickworks.diy/challenge?id=100', when: '2026-12-25' },
  { loc: 'https://brickworks.diy/challenge?id=101', when: '2026-12-26' },   // its day reaches into the 25 hours
  { loc: 'https://brickworks.diy/library/omr-10001-1', when: '' },
  // Another host, or not https:
  { loc: 'https://evil.example/m/FreshModl1', when: at(1) },
  { loc: 'https://www.brickworks.diy/m/FreshModl1', when: at(1) },
  { loc: 'http://brickworks.diy/m/HttpModel1', when: at(1) },
  { loc: 'https://brickworks.diy:8443/m/PortModel1', when: at(1) },
  { loc: 'not an address', when: at(1) },
  // noindex by its address: an older version, an embed, a check's page, a new thread's form, a search, the studio:
  { loc: 'https://brickworks.diy/m/FreshModl1/v/2', when: at(1) },
  { loc: 'https://brickworks.diy/m/FreshModl1/embed', when: at(1) },
  { loc: 'https://brickworks.diy/u/new-maker?tests=1', when: at(1) },
  { loc: 'https://brickworks.diy/talk/new', when: at(1) },
  { loc: 'https://brickworks.diy/search?q=castle', when: at(1) },
  { loc: 'https://brickworks.diy/app', when: at(1) },
  { loc: 'https://brickworks.diy/challenge?id=109&tests=1', when: at(1) },
  { loc: 'https://brickworks.diy/m/FreshModl1/steps', when: at(1) },
];
const made = indexNowBody({ rows, now });
const none = indexNowBody({ rows: rows.slice(10, 12), now });
console.log(JSON.stringify({ made, none, MOST }));
""")
    body = said["made"]["body"]
    assert body["host"] == "brickworks.diy" and body["key"] == KEY
    assert body["keyLocation"] == f"https://brickworks.diy/{KEY}.txt"
    # Newest first, each once.
    assert body["urlList"] == [
        "https://brickworks.diy/challenge?id=109",
        "https://brickworks.diy/talk/t/12/hinges-at-45",
        "https://brickworks.diy/de/m/FreshModl1", "https://brickworks.diy/m/FreshModl1",
        "https://brickworks.diy/u/new-maker",
        "https://brickworks.diy/", "https://brickworks.diy/es", "https://brickworks.diy/fr/challenge?id=108",
        "https://brickworks.diy/c/ListFresh1",
        "https://brickworks.diy/challenge?id=101",
    ]
    counts = said["made"]["counts"]
    assert counts == {"listed": 27, "host": 5, "kind": 9, "old": 2, "fresh": 10, "clipped": 0}
    assert said["none"]["body"] is None and said["MOST"] == 10000


@needs_node
def test_at_most_ten_thousand_the_newest_kept() -> None:
    said = node("""
const { indexNowBody } = await import('./api/_indexnow.js');
const now = Date.parse('2026-12-28T00:07:00Z');
const rows = Array.from({ length: 10050 }, (_, k) => ({ loc: `https://brickworks.diy/talk/t/${k + 1}`,
  when: new Date(now - k * 1000).toISOString() }));
const made = indexNowBody({ rows, now });
const asked = indexNowBody({ rows, now, most: 50000 });
console.log(JSON.stringify({ n: made.body.urlList.length, first: made.body.urlList[0], last: made.body.urlList.at(-1),
  clipped: made.counts.clipped, asked: asked.body.urlList.length }));
""")
    assert said["n"] == 10000 and said["asked"] == 10000
    assert said["first"] == "https://brickworks.diy/talk/t/1" and said["last"] == "https://brickworks.diy/talk/t/10000"
    assert said["clipped"] == 50


CRON = r"""
for (const [k, v] of Object.entries({ SUPABASE_URL: 'https://db.test', SUPABASE_SECRET_KEY: 'k', SUPABASE_PUBLISHABLE_KEY: 'k',
  CRON_SECRET: 'right' })) process.env[k] = v;
const now = Date.now();
const iso = (hours) => new Date(now - hours * 3600e3).toISOString();
const today = new Date(now).toISOString().slice(0, 10);
const monday = (() => { const d = new Date(`${today}T00:00:00Z`); d.setUTCDate(d.getUTCDate() - ((d.getUTCDay() + 6) % 7)); return d.toISOString().slice(0, 10); })();
const ended = [];
const posted = [];
let answerWith = 200;
const RPC = {
  cron_begin: () => ({ locked: false, run: 7 }),
  cron_end: (body) => { ended.push(body); return null; },
  gallery_features_since: ({ slot }) => [{ day: slot === 'pick' ? monday : today, item: 'KeptModel1' }],
  featured_notice_make: () => ({ made: false, refused: 'none' }),
  sitemap_pages: () => ({
    models: [{ id: 'FreshModl1', updated_at: iso(2) }, { id: 'OldModel01', updated_at: iso(40) }],
    people: [{ handle: 'new-maker', updated_at: iso(3) }, { handle: 'old-maker', updated_at: iso(400) }],
    collections: [{ id: 'ListFresh1', updated_at: iso(5) }, { id: 'ListOld001', updated_at: iso(300) }] }),
  talk_threads_of: () => ({ more: false, threads: [
    { id: 12, board: 'help', title: 'Hinges at 45', at: iso(4), last_at: iso(1) },
    { id: 13, board: 'show', title: 'Gone', at: iso(2), last_at: iso(2), hidden: today },
    { id: 5, board: 'news', title: 'Old news', at: iso(200), last_at: iso(200) }] }),
  challenge_page: () => ({ id: 109, title: 'Winter village', starts_on: '2026-12-01', ends_on: '2099-12-31' }),
  challenge_next: () => null,
  challenge_past: () => [{ id: 90, title: 'A check', starts_on: today, ends_on: today, test: true },
    { id: 108, title: 'Microscale', starts_on: '2026-11-01', ends_on: '2026-11-30' }],
  prompt_list: () => [],
};
globalThis.fetch = async (input, init = {}) => {
  const url = String(input.url || input);
  if (url.startsWith('https://api.indexnow.org/')) {
    posted.push({ url, type: init.headers?.['content-type'], body: JSON.parse(init.body) });
    if (answerWith === 'throw') throw new Error('connect ECONNREFUSED');
    return new Response(answerWith === 200 ? '' : 'Too many requests', { status: answerWith });
  }
  const name = url.split('/rest/v1/rpc/')[1]?.split('?')[0];
  const body = JSON.parse(init.body || '{}');
  const answer = name ? (RPC[name] ? RPC[name](body) : null) : [];
  return new Response(JSON.stringify(answer), { status: 200, headers: { 'content-type': 'application/json' } });
};
const share = (await import('./api/share.js')).default;
const people = (await import('./api/people.js')).default;
const call = async (handler, query, headers) => {
  const response = { statusCode: 200, headers: {}, setHeader(k, v) { this.headers[k] = v; return this; },
    status(c) { this.statusCode = c; return this; }, json(b) { this.body = b; return this; }, end(b) { this.body = b; return this; } };
  await handler({ method: 'GET', query, headers }, response);
  return response;
};
const cron = async (env, headers) => {
  process.env.VERCEL_ENV = env;
  const before = posted.length;
  const answer = await call(share, { op: 'feature' }, { authorization: 'Bearer right', ...headers });
  return { status: answer.statusCode, indexnow: answer.body?.indexnow ?? null, outcome: answer.body?.outcome,
    record: ended.at(-1)?.said?.indexnow ?? null, recordOutcome: ended.at(-1)?.outcome, sent: posted.slice(before) };
};
const live = { host: 'brickworks-9pv70jdt3-xaxis-projects.vercel.app', 'user-agent': 'vercel-cron/1.0' };
const out = {
  live: await cron('production', live),
  // The console's Run now at brickworks.diy is live's own too.
  liveByHand: await cron('production', { host: 'brickworks.diy', 'user-agent': 'brickworks-console' }),
  // A release's or a unit's preview is VERCEL_ENV production as well (deploy --prod --skip-domain): its checks
  // and its Run now ask at its own address, never as Vercel's cron.
  previewCheck: await cron('production', { host: 'brickworks-lqfb147u8-xaxis-projects.vercel.app', 'user-agent': 'node' }),
  previewConsole: await cron('production', { host: 'brickworks-lqfb147u8-xaxis-projects.vercel.app', 'user-agent': 'brickworks-console' }),
  notProduction: await cron('preview', live),
  local: await cron('', { host: '127.0.0.1:14300', 'user-agent': 'vercel-cron/1.0' }),
};
answerWith = 429;
out.refused = await cron('production', live);
answerWith = 'throw';
out.unreached = await cron('production', live);
answerWith = 200;
// The sitemaps as the same database answers them, at brickworks.diy.
const at = { host: 'brickworks.diy' };
const xml = [
  (await call(share, { op: 'sitemap' }, at)).body,
  ...await Promise.all(['de', 'fr', 'es'].map(async (lang) => (await call(share, { op: 'sitemap_models', lang }, at)).body)),
  (await call(people, { op: 'talk_sitemap' }, at)).body,
  (await call(people, { op: 'challenge_sitemap' }, at)).body,
].join('\n');
out.listed = [...xml.matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => m[1].replace(/&amp;/g, '&'));
console.log(JSON.stringify(out));
"""


@needs_node
def test_live_s_cron_tells_what_the_sitemaps_list_and_nothing_they_leave_out() -> None:
    said = node(CRON)
    live = said["live"]
    assert live["status"] == 200 and live["outcome"] == "unchanged"
    assert len(live["sent"]) == 1
    sent = live["sent"][0]
    assert sent["url"] == "https://api.indexnow.org/indexnow" and sent["type"].startswith("application/json")
    body = sent["body"]
    assert body["host"] == "brickworks.diy" and body["key"] == KEY and body["keyLocation"] == f"https://brickworks.diy/{KEY}.txt"
    urls = body["urlList"]
    langs = ("", "/de", "/fr", "/es")
    want = {f"https://brickworks.diy{at}/m/FreshModl1" for at in langs}
    want |= {"https://brickworks.diy/u/new-maker", "https://brickworks.diy/c/ListFresh1"}
    want |= {f"https://brickworks.diy{at}{path}" for at in langs
             for path in ("/talk", "/talk/b/help", "/talk/t/12/hinges-at-45", "/challenge", "/challenge?id=109")}
    # The home and the gallery are dated by the newest model (seoperfect), so they changed too.
    want |= {"https://brickworks.diy/", "https://brickworks.diy/gallery"}
    want |= {f"https://brickworks.diy/{code}" for code in ("de", "fr", "es")} | {f"https://brickworks.diy/{code}/gallery" for code in ("de", "fr", "es")}
    assert set(urls) == want, sorted(set(urls) ^ want)
    assert len(urls) == len(set(urls))
    # Never a hidden thread, a check's challenge, an old page, a board with nothing new.
    assert not any("/talk/t/13" in u or "id=90" in u or "OldModel01" in u or "old-maker" in u or "ListOld001" in u
                   or "/talk/b/news" in u or "/talk/b/show" in u or "id=108" in u for u in urls)
    # Every address sent is one the sitemaps list, as they list it.
    assert set(urls) <= set(said["listed"]), sorted(set(urls) - set(said["listed"]))
    # Said in the answer and kept in the run's record, the same.
    assert live["indexnow"] == live["record"]
    assert live["indexnow"]["sent"] is True and live["indexnow"]["status"] == 200 and live["indexnow"]["count"] == len(urls)
    assert said["liveByHand"]["indexnow"]["sent"] is True and len(said["liveByHand"]["sent"]) == 1


@needs_node
def test_a_preview_never_tells_and_a_failed_send_holds_nothing_up() -> None:
    said = node(CRON)
    for name in ("previewCheck", "previewConsole", "notProduction", "local"):
        run = said[name]
        assert run["sent"] == [], name
        assert run["status"] == 200 and run["outcome"] == "unchanged", name
        assert run["indexnow"]["sent"] is False and run["indexnow"]["why"], name
    assert "a preview never tells" in said["previewCheck"]["indexnow"]["why"]
    assert said["notProduction"]["indexnow"]["why"] == "not production (VERCEL_ENV preview)"
    for name, status in (("refused", 429), ("unreached", 0)):
        run = said[name]
        # Tried once, said in the answer and the record, and the front's run ends as it would have.
        assert len(run["sent"]) == 1, name
        assert run["status"] == 200 and run["outcome"] == "unchanged" and run["recordOutcome"] == "unchanged", name
        assert run["indexnow"]["sent"] is False and run["indexnow"]["status"] == status, name
        assert run["indexnow"] == run["record"], name
    assert said["refused"]["indexnow"]["said"] == "Too many requests"
    assert "ECONNREFUSED" in said["unreached"]["indexnow"]["error"]


@needs_node
def test_the_log_line_says_the_status_and_the_count() -> None:
    said = node("""
const { toldLine } = await import('./api/_indexnow.js');
console.log(JSON.stringify([
  toldLine({ sent: true, status: 200, count: 37 }),
  toldLine({ sent: false, status: 429, count: 37, said: 'Too many requests' }),
  toldLine({ sent: false, status: 0, count: 3, error: 'connect ECONNREFUSED' }),
  toldLine({ sent: false, why: 'not production (VERCEL_ENV preview)' }),
  toldLine({ sent: false, count: 0, why: 'nothing new or changed in 25 hours' }),
]));
""")
    assert said == ["indexnow: 200, 37 pages", "indexnow: 429, 37 pages NOT taken: Too many requests",
                    "indexnow: no answer, 3 pages NOT taken: connect ECONNREFUSED",
                    "indexnow: not sent: not production (VERCEL_ENV preview)", "indexnow: not sent: nothing new or changed in 25 hours"]
