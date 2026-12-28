"""What seorender (2026-12-27) made a search engine read, by the real handlers
with no network (seoperfect's "What is left"):

- a month's and a week's challenge page drawn into the HTML the server
  sends: the challenge's title as its h1, its brief, days and rules, its
  entries as links with their pictures, a week's template as a card to its
  page, its structured data an Event online at its own address, the head
  shown at once and the rest kept for the script;
- each challenge's own card (/challenge/N.png): a PNG of 1200 x 630 with its
  title drawn, its address changing with what it says, kept a year;
- a title fits about 60 characters by the site's words, never its own;
- Talk's boards and threads described by what is in them.

tools/web/seo_audit.mjs reads each from a running site;
tools/web/challenge_drawn_check.mjs drives the page in a browser."""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="node is not installed")


def root_tag(html: str) -> str:
    """The page's own <html> start tag, its comments left out."""
    found = re.search(r"<html\b[^>]*>", re.sub(r"<!--[\s\S]*?-->", "", html))
    return found.group(0) if found else ""


def node(script: str) -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=180, check=True)
    return json.loads(done.stdout.strip().splitlines()[-1])


# The database as the page reads it: a month open with two entries built by
# hand and rules, or a week that ended with its template; nothing else.
DB = """
process.env.SUPABASE_URL = 'https://db.test'; process.env.SUPABASE_SECRET_KEY = 'k';
const card = (id, name, who) => ({ id, name, author: who, parts: 40, has_image: true, has_thumb: false, listed: true,
  published: true, updated_at: '2026-12-10T10:00:00Z', by: { handle: who.toLowerCase(), name: who } });
const MONTH = { id: 109, title: 'Winter village', brief: 'A cabin in the snow, a market stall, a skating pond.',
  starts_on: '2026-12-01', ends_on: '2026-12-31', state: 'open', test: false, settled: false,
  rules: { most_parts: 200, set_number: null, set_name: null, tested: true },
  entries: [{ model: 'Cabin00001', way: 'hand', at: '2026-12-05T10:00:00Z', keeps: true, votes: null, card: card('Cabin00001', 'Snowy cabin', 'Ada') },
    { model: 'Stall00002', way: 'hand', at: '2026-12-06T10:00:00Z', keeps: true, votes: null, card: card('Stall00002', 'Market stall', 'Bob') }],
  winners: [] };
const WEEK = { id: 740, kind: 'prompt', title: "What's in the box", brief: 'A gift box on an 8x8 plate, opened to show what is inside.',
  starts_on: '2026-12-14', ends_on: '2026-12-20', state: 'ended', test: false, entries: [], makers: 0,
  template: card('Templ00003', "What's in the box: the template", 'Brickworks'), start: '/app?copy=Templ00003', stack: null };
globalThis.ASKED = globalThis.WANTED || 'month';
globalThis.fetch = async (input) => {
  const url = String(input.url || input);
  const json = (body) => new Response(JSON.stringify(body), { status: 200, headers: { 'content-type': 'application/json' } });
  if (url.endsWith('/rpc/prompt_page_at')) return json(globalThis.ASKED === 'week' ? WEEK : null);
  if (url.endsWith('/rpc/challenge_page_at')) return json(globalThis.ASKED === 'month' ? MONTH : null);
  if (url.includes('/rpc/')) return json(null);
  if (/\\/m\\/[A-Za-z0-9]{10}[.]png$/.test(url)) {
    // A model's picture: a small one on the renders' ground, a red brick in its middle.
    const { pngOf } = await import('./api/_flatlay.js');
    const data = new Uint8Array(120 * 63 * 4);
    for (let i = 0; i < 120 * 63; i += 1) data.set(i % 120 > 40 && i % 120 < 80 ? [200, 30, 30, 255] : [230, 233, 240, 255], i * 4);
    return new Response(pngOf({ width: 120, height: 63, data }), { status: 200, headers: { 'content-type': 'image/png' } });
  }
  return json([]);
};
"""


@needs_node
def test_a_months_page_says_the_challenge_before_any_script() -> None:
    said = node(DB + """
const { challengePageHtml } = await import('./api/_challenges.js');
const en = await challengePageHtml('https://b.test', 109, false, 'en');
const de = await challengePageHtml('https://b.test', 109, false, 'de');
console.log(JSON.stringify({ en: en.html, de: de.html }));""")
    html = said["en"]
    body = html.split("</head>")[1]
    assert re.findall(r"<h1\b[^>]*>([^<]*)</h1>", body) == ["Winter village"]
    assert '<p class="lede" id="brief">A cabin in the snow, a market stall, a skating pond.</p>' in body
    assert re.search(r"1\s*–\s*31 December 2026", body)
    assert re.search(r'<ul class="ticks" id="rules"[^>]*><li>[^<]*200 parts[^<]*</li><li>[^<]*Tested', body)
    # Each entry a link to its model with its name and a picture with its alt and size.
    for model, name in (("Cabin00001", "Snowy cabin"), ("Stall00002", "Market stall")):
        assert re.search(rf'<a class="open" href="/m/{model}"[^>]*><b title="{name}">{name}</b></a>', body)
        assert re.search(rf'<img [^>]*alt="{name}" width="1200" height="630"', body)
    # The head shown at once, the rest kept for the script; scripts off, it all shows.
    # On its own <html> tag (the style's comment names "<html data-drawn>" too), never on the hub's file.
    assert "data-drawn" in root_tag(html)
    assert "data-drawn" not in root_tag((ROOT / "web/challenge.html").read_text(encoding="utf-8"))
    assert '<div class="obj-panels">' in body
    data = [json.loads(one) for one in re.findall(r'<script type="application/ld\+json">([\s\S]*?)</script>', html)]
    graph = next(one["@graph"] for one in data if "@graph" in one)
    event = next(node for node in graph if node["@type"] == "Event")
    assert (event["name"], event["startDate"], event["endDate"]) == ("Winter village", "2026-12-01", "2026-12-31")
    assert event["location"] == {"@type": "VirtualLocation", "url": "https://b.test/challenge?id=109"}
    assert [one["url"] for one in event["workFeatured"]] == ["https://b.test/m/Stall00002", "https://b.test/m/Cabin00001"] \
        or sorted(one["url"] for one in event["workFeatured"]) == ["https://b.test/m/Cabin00001", "https://b.test/m/Stall00002"]
    assert [one["@type"] for one in graph] == ["BreadcrumbList", "Event"]
    # Its own card as its picture, never the site's.
    assert re.search(r'<meta property="og:image" content="https://b\.test/challenge/109\.png\?v=[0-9a-f]{10}">', html)
    # The German copy says it in German, at its own address.
    de = said["de"]
    assert re.findall(r"<h1\b[^>]*>([^<]*)</h1>", de.split("</head>")[1]) == ["Winter village"]
    assert re.search(r"1\.\s*–\s*31\. Dezember 2026", de)
    assert re.search(r'<meta property="og:image" content="https://b\.test/de/challenge/109\.png\?v=', de)
    assert '"url":"https://b.test/de/challenge?id=109"' in de


@needs_node
def test_a_weeks_page_links_its_template() -> None:
    said = node("globalThis.WANTED = 'week';" + DB + """
const { challengePageHtml } = await import('./api/_challenges.js');
const en = await challengePageHtml('https://b.test', 740, false, 'en');
console.log(JSON.stringify({ en: en.html }));""")
    body = said["en"].split("</head>")[1]
    assert re.findall(r"<h1\b[^>]*>([^<]*)</h1>", body) == ["What&#39;s in the box"]
    assert re.search(r'<section id="prompt-template" class="challenge-part" aria-labelledby="prompt-template-h">', body)
    assert re.search(r'<div class="models" id="prompt-template-card"><article class="model" data-id="Templ00003"', body)
    assert '<a class="open" href="/m/Templ00003"' in body
    assert re.search(r"Ran 14\s*–\s*20 December 2026", body)


@needs_node
def test_a_challenges_card_is_a_picture_of_its_own() -> None:
    said = node(DB + """
const { challengeCard, cardAddress } = await import('./api/_challenges.js');
const sent = { headers: {}, statusCode: 0, body: null };
const response = { setHeader: (k, v) => { sent.headers[k] = v; }, status: (code) => { sent.statusCode = code; return response; },
  end: (bytes) => { sent.body = Buffer.from(bytes); return response; }, json: (b) => { sent.body = Buffer.from(JSON.stringify(b)); return response; } };
await challengeCard({ query: { id: '109' } }, response, { origin: 'https://b.test' });
const png = sent.body;
const { pictureOfPng } = await import('./api/_challenge_card.js');
const picture = pictureOfPng(png);
// Ink where the title is drawn (left, under the eyebrow), the ground where nothing is.
let dark = 0;
for (let y = 230; y < 310; y += 1) for (let x = 72; x < 560; x += 1) {
  const at = (y * picture.width + x) * 4;
  if (picture.data[at] < 80 && picture.data[at + 1] < 80) dark += 1;
}
const page = { id: 109, title: 'Winter village', starts_on: '2026-12-01', ends_on: '2026-12-31' };
console.log(JSON.stringify({ status: sent.statusCode, type: sent.headers['Content-Type'], cache: sent.headers['Cache-Control'],
  size: [picture.width, picture.height], dark,
  same: cardAddress('https://b.test', page) === cardAddress('https://b.test', { ...page }),
  renamed: cardAddress('https://b.test', page) !== cardAddress('https://b.test', { ...page, title: 'Spring village' }),
  german: cardAddress('https://b.test', page, 'de') }));""")
    assert said["status"] == 200 and said["type"] == "image/png"
    assert said["size"] == [1200, 630]
    assert said["dark"] > 3000
    assert "s-maxage=31536000" in said["cache"]
    assert said["same"] and said["renamed"]
    assert said["german"].startswith("https://b.test/de/challenge/109.png?v=")


@needs_node
def test_a_title_fits_by_the_sites_words_never_its_own() -> None:
    said = node("""
const { fitTitle } = await import('./api/_directory.js');
const long = 'LEGO® Store Grand Opening Exclusive Set, South Coast Plaza, Costa Mesa, CA';
console.log(JSON.stringify({
  short: fitTitle(['Metroliner, LEGO® set 10001-1: every part — Brickworks', 'Metroliner, LEGO® set 10001-1']),
  middle: fitTitle(['Riverside Watchtower von Robin Castell — ein Brickworks-Modell', 'Riverside Watchtower von Robin Castell — Brickworks',
    'Riverside Watchtower von Robin Castell']),
  long: fitTitle([`${long}, LEGO® set COSTAMESA-1: every part — Brickworks`, `${long}, LEGO® set COSTAMESA-1`]) }));""")
    assert said["short"] == "Metroliner, LEGO® set 10001-1: every part — Brickworks"
    assert said["middle"] == "Riverside Watchtower von Robin Castell — Brickworks"
    # Its own words whole, however long: the name and its number.
    assert said["long"] == "LEGO® Store Grand Opening Exclusive Set, South Coast Plaza, Costa Mesa, CA, LEGO® set COSTAMESA-1"


@needs_node
def test_talk_says_what_is_in_a_board_and_a_thread() -> None:
    said = node("""
const { boardAbout, boardSaid, threadAbout } = await import('./api/_talk.js');
const board = boardAbout(boardSaid('ideas'), { total: 1, threads: [{ title: 'What should Brickworks do next?',
  said: 'Tell us what you would like the studio or the site to do, and what gets in your way.' }] });
const thread = threadAbout({ thread: { title: 'How should I build this?', board: 'help',
  ask: { name: 'A friendly maintenance robot', parts: [{ name: 'Dome 4 x 4 Smooth' }] } }, total: 1,
  first: { first: true, by: 'BrickManBill', body: 'How should I build this?' }, posts: [] });
console.log(JSON.stringify({ board, thread }));""")
    assert said["board"].startswith("Ideas for models, and for Brickworks itself. 1 thread, the newest: “What should Brickworks do next?”.")
    assert 120 <= len(said["board"]) <= 155
    assert "A friendly maintenance robot" in said["thread"] and "BrickManBill" in said["thread"] and "Help" in said["thread"]
    assert 120 <= len(said["thread"]) <= 155
