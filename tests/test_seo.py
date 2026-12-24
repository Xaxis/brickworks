"""What a search engine reads of the site, beyond profiles and lists
(tools/web/seo_check.mjs's): each fix of seoaudit (2026-12-10,
bench/results/seoaudit-2026-12-10/AUDIT.md), made by the real handlers with
no network.

- a model's page names its builder in its title, in each language, and says
  the way to it (BreadcrumbList) and, with a clip, the clip (VideoObject),
  each with what Google's rich results need;
- a minifigure's page names its copies (hreflang) and says what it is, with
  the way to it, as a set's page does;
- a set's page cites a Dataset that has a description;
- a thread's page says the way to it;
- /challenge?id=N of no challenge answers 404 with noindex, and the page as
  it was when the database does not answer;
- the sitemap index names the minifigures', Talk's and the docs' sitemaps,
  each of which lists what it should, and nothing hidden.

tools/web/seo_audit.mjs reads all of it from a running site."""

from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="node is not installed")


def node(script: str) -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=180, check=True)
    return json.loads(done.stdout.strip().splitlines()[-1])


def blocks(html: str) -> list[dict]:
    """Every node of the page's JSON-LD blocks."""
    found = []
    for block in re.findall(r'<script type="application/ld\+json">([\s\S]*?)</script>', html):
        data = json.loads(block)
        found.extend(data if isinstance(data, list) else [data])
    return found


def words(code: str) -> dict:
    return json.loads((ROOT / "web" / code / "words.json").read_text(encoding="utf-8"))


# A clip of the stand-in's watchtower, of its newest version (2) and made
# after it, as model_clips holds one.
CLIP = {"version": 2, "kind": "mp4", "width": 768, "height": 432, "ms": 4200, "bytes": 90000,
        "made_at": "2026-10-16T09:00:00Z"}


@needs_node
def test_a_models_page_names_its_builder_and_the_way_to_it() -> None:
    said = node("""
const s = await import('./tools/web/design_stand_in.mjs');
await s.serverPage('api', '/m/DesignAbc1');
const real = globalThis.fetch;
let clip = false;
globalThis.fetch = async (input, init) => String(input.url || input).includes('/rest/v1/model_clips?') && clip
  ? new Response(JSON.stringify([""" + json.dumps(CLIP) + """]), { status: 200, headers: { 'content-type': 'application/json' } })
  : real(input, init);
const plain = await s.serverPage('api', '/m/DesignAbc1');
const german = await s.serverPage('api', '/de/m/DesignAbc1');
clip = true;
const clipped = await s.serverPage('api', '/m/DesignAbc1');
console.log(JSON.stringify({ plain: plain.html, german: german.html, clipped: clipped.html }));""")
    title = re.search(r"<title>([^<]*)</title>", said["plain"]).group(1)
    assert title == "Riverside Watchtower by Robin Castell — a Brickworks model"
    de = words("de")
    assert f"<title>{de['{name} by {builder} — a Brickworks model'].format(name='Riverside Watchtower', builder='Robin Castell')}</title>" \
        in said["german"]
    # The way to it: the gallery, its builder's page, the model; in German at /de/.
    for html, at, gallery in ((said["plain"], "", "Gallery"), (said["german"], "/de", de["Gallery"])):
        trail = [one for one in blocks(html) if one["@type"] == "BreadcrumbList"]
        assert len(trail) == 1
        assert [(i["position"], i["name"], i["item"]) for i in trail[0]["itemListElement"]] == [
            (1, gallery, f"http://design.test{at}/gallery"), (2, "Robin Castell", f"http://design.test{at}/u/design-tester"),
            (3, "Riverside Watchtower", f"http://design.test{at}/m/DesignAbc1")]
    # No clip, no VideoObject; with one, the clip as Google's video results need it.
    assert not [one for one in blocks(said["plain"]) if one["@type"] == "VideoObject"]
    video = [one for one in blocks(said["clipped"]) if one["@type"] == "VideoObject"]
    assert len(video) == 1
    video = video[0]
    assert video["name"] == "Riverside Watchtower" and video["uploadDate"] == CLIP["made_at"]
    assert video["thumbnailUrl"] == "http://design.test/m/DesignAbc1.png" and video["duration"] == "PT4S"
    assert video["contentUrl"].startswith("http://design.test/m/DesignAbc1.mp4?v=2&c=")
    assert video["embedUrl"] == "http://design.test/m/DesignAbc1/embed?autoplay=1" and video["description"]
    # The model itself is still the one CreativeWork it was.
    assert [one["@type"] for one in blocks(said["clipped"])] == ["CreativeWork", "BreadcrumbList", "VideoObject"]
    # A block each, the model's first, as site_check and the release's checks read it.
    assert said["clipped"].count('<script type="application/ld+json">') == 3
    assert json.loads(re.search(r'<script type="application/ld\+json">(.*?)</script>', said["plain"])[1])["@type"] == "CreativeWork"


@needs_node
def test_a_model_shared_by_link_only_names_no_gallery_on_its_page() -> None:
    """uxaudit14 #5 (12-16): a link "listed nowhere" opened on a page whose crumbs said "Gallery › Castles". A
    model shared by link only says so in its crumbs, and links no /gallery crumb, in no language."""
    said = node("""
const s = await import('./tools/web/design_stand_in.mjs');
await s.serverPage('api', '/m/MikaDraft1');
const en = await s.serverPage('api', '/m/MikaDraft1');
const de = await s.serverPage('api', '/de/m/MikaDraft1');
const listed = await s.serverPage('api', '/m/DesignAbc1');
console.log(JSON.stringify({ en: en.html, de: de.html, listed: listed.html, status: [en.status, de.status] }));""")
    assert said["status"] == [200, 200]
    for html, phrase in ((said["en"], "Shared by link, not in the gallery"),
                         (said["de"], words("de")["Shared by link, not in the gallery"])):
        crumbs = re.search(r'<nav class="crumbs"[^>]*>(.*?)</nav>', html, flags=re.S)[1]
        assert "/gallery" not in crumbs and phrase in crumbs, crumbs
        assert [one["@type"] for one in blocks(html)] == ["CreativeWork"]
        assert '<meta name="robots" content="noindex">' in html
    # A listed model's crumbs still lead to the gallery.
    crumbs = re.search(r'<nav class="crumbs"[^>]*>(.*?)</nav>', said["listed"], flags=re.S)[1]
    assert 'href="/gallery"' in crumbs


@needs_node
def test_a_minifigures_page_names_its_copies_and_says_what_it_is() -> None:
    said = node("""
import { figCatalog } from './api/_figs.js';
const s = await import('./tools/web/design_stand_in.mjs');
const fig = figCatalog().figs.find((one) => one.theme.length && one.year);
const en = await s.serverPage('api', `/library/fig/${fig.fig}`);
const fr = await s.serverPage('api', `/fr/library/fig/${fig.fig}`);
console.log(JSON.stringify({ fig: fig.fig, name: fig.name, en: en.html, fr: fr.html, status: [en.status, fr.status] }));""")
    fig = said["fig"]
    assert said["status"] == [200, 200]
    # Its number in its title: most minifigures share their short name with another.
    assert re.search(rf"<title>[^<]*, LEGO® minifigure {fig} — Brickworks</title>", said["en"])
    fr = words("fr")["{name}, LEGO® minifigure {fig} — Brickworks"].replace("{fig}", fig)
    assert re.search(rf"<title>[^<]*{re.escape(fr.split('{name}')[1])}</title>", said["fr"])
    for html, at in ((said["en"], ""), (said["fr"], "/fr")):
        for code, where in (("en", ""), ("de", "/de"), ("fr", "/fr"), ("es", "/es"), ("x-default", "")):
            assert f'<link rel="alternate" hreflang="{code}" href="http://design.test{where}/library/fig/{fig}">' in html
        data = blocks(html)
        assert [one["@type"] for one in data] == ["CreativeWork", "BreadcrumbList"]
        work, trail = data
        assert work["identifier"] == fig and work["url"] == f"http://design.test{at}/library/fig/{fig}"
        assert said["name"] in work["name"] and "LEGO®" in work["name"] and work["dateCreated"].isdigit()
        items = trail["itemListElement"]
        assert [i["position"] for i in items] == list(range(1, len(items) + 1)) and len(items) == 4
        assert items[0]["item"] == f"http://design.test{at}/gallery" and items[-1]["item"] == work["url"]


@needs_node
def test_a_sets_page_cites_a_dataset_that_says_what_it_is() -> None:
    said = node("""
const s = await import('./tools/web/design_stand_in.mjs');
const en = await s.serverPage('api', '/library/set/10497-1');
const es = await s.serverPage('api', '/es/library/set/10497-1');
console.log(JSON.stringify({ en: en.html, es: es.html }));""")
    for html, code in ((said["en"], "en"), (said["es"], "es")):
        cited = blocks(html)[0]["citation"]
        assert cited["@type"] == "Dataset" and cited["name"] and len(cited["description"]) >= 50
        if code == "es":
            assert cited["description"] == words("es")[
                "Rebrickable’s catalogue of LEGO® sets, their parts and minifigures, from which this page’s parts list is made."]


@needs_node
def test_a_catalogue_name_carries_the_mark_in_the_head_alone() -> None:
    said = node("""
import { markedName } from './api/_sets.js';
import { figCatalog } from './api/_figs.js';
const s = await import('./tools/web/design_stand_in.mjs');
const page = await s.serverPage('api', '/library/set/3221-1');
const steps = await s.serverPage('api', '/m/DesignAbc1/steps');
console.log(JSON.stringify({ names: ['LEGO Truck', 'LEGO® Truck', 'The LEGO Group Store', 'Small Brick Set (Lego Mursten)',
  'Legoland Train'].map(markedName),
  html: page.html, status: page.status, steps: steps.html }));""")
    assert said["names"] == ["LEGO® Truck", "LEGO® Truck", "The LEGO Group Store", "Small Brick Set (LEGO® Mursten)",
                             "Legoland Train"]
    if said["status"] == 200:  # the stand-in's catalogue has the set
        html = said["html"]
        assert "<title>LEGO® Truck, LEGO® set 3221-1: every part — Brickworks</title>" in html
        assert 'content="LEGO® set 3221-1 LEGO® Truck' in html
        # Its heading as Rebrickable names it: what the page says is unchanged.
        assert re.search(r'<h1 class="obj-title"[^>]*>LEGO Truck</h1>', html)
    # A model's steps page names x-default among its copies, as every other page does.
    assert '<link rel="alternate" hreflang="x-default" href="http://design.test/m/DesignAbc1/steps">' in said["steps"]


@needs_node
def test_a_threads_page_says_the_way_to_it() -> None:
    said = node("""
import { threadTrail } from './api/_talk.js';
import { inLanguage, siteWords } from './api/_directory.js';
const thread = { id: 7, board: 'help', title: 'How do I hinge a roof?' };
console.log(JSON.stringify({
  en: JSON.parse(threadTrail(thread, 'https://b.test', '', 'https://b.test/talk/t/7/how-do-i-hinge-a-roof')),
  de: JSON.parse(inLanguage('de', siteWords('de'), () => threadTrail(thread, 'https://b.test', '/de', 'https://b.test/de/talk/t/7'))),
  hostile: threadTrail({ ...thread, title: '</script><script>alert(1)</script>' }, 'https://b.test', '', 'https://b.test/talk/t/7'),
}));""")
    assert [(i["name"], i["item"]) for i in said["en"]["itemListElement"]] == [
        ("Talk", "https://b.test/talk"), ("Help", "https://b.test/talk/b/help"),
        ("How do I hinge a roof?", "https://b.test/talk/t/7/how-do-i-hinge-a-roof")]
    assert said["de"]["itemListElement"][0] == {"@type": "ListItem", "position": 1, "name": words("de")["Talk"],
                                                "item": "https://b.test/de/talk"}
    assert "</script>" not in said["hostile"] and "\\u003c/script>" in said["hostile"]


@needs_node
def test_a_challenge_that_is_not_there_answers_404() -> None:
    said = node("""
process.env.SUPABASE_URL = 'https://db.test'; process.env.SUPABASE_SECRET_KEY = 'k';
let down = false;
globalThis.fetch = async (input) => {
  const url = String(input.url || input);
  if (down) return new Response('{}', { status: 500 });
  if (url.endsWith('/rpc/prompt_page_at') || url.endsWith('/rpc/challenge_page_at')) return new Response('null', { status: 200,
    headers: { 'content-type': 'application/json' } });
  return new Response('[]', { status: 200, headers: { 'content-type': 'application/json' } });
};
const { challengePageHtml } = await import('./api/_challenges.js');
const missing = await challengePageHtml('https://b.test', 999999, false, 'en');
const hub = await challengePageHtml('https://b.test', null, false, 'en');
down = true;
const unread = await challengePageHtml('https://b.test', 7, false, 'de');
console.log(JSON.stringify({ missing: [missing.missing, missing.html.includes('<meta name="robots" content="noindex">')],
  hub: [hub.missing, hub.html.includes('noindex')], unread: [unread.missing, unread.html.includes('noindex')] }));""")
    assert said["missing"] == [True, True]
    assert said["hub"] == [False, False]
    # A database that does not answer is never "not there": the CDN would keep the 404.
    assert said["unread"] == [False, False]
    people = (ROOT / "api/people.js").read_text()
    assert "response.status(missing ? 404 : 200).end(body)" in people


@needs_node
def test_the_sitemaps_name_the_minifigures_talk_and_the_docs() -> None:
    said = node("""
const s = await import('./tools/web/design_stand_in.mjs');
const index = await s.serverPage('api', '/sitemaps/index.xml');
const figs = await s.serverPage('api', '/sitemaps/figs-1.xml');
const german = await s.serverPage('api', '/sitemaps/figs-de-2.xml');
const past = await s.serverPage('api', '/sitemaps/figs-9.xml');
const other = await s.serverPage('api', '/sitemaps/figs-xx-1.xml');
// Talk's, from talk_threads_of as nobody signed in sees it: a hidden
// thread is never named; the next page is asked before the oldest.
process.env.SUPABASE_URL = 'https://db.test'; process.env.SUPABASE_SECRET_KEY = 'k';
const asked = [];
globalThis.fetch = async (input, init) => {
  const body = JSON.parse(init?.body || '{}');
  asked.push(body);
  const page = body.p_before === null
    ? { threads: [{ id: 1, board: 'news', title: 'Welcome!', at: '2026-11-01T00:00:00Z', last_at: '2026-11-01T00:00:00Z', pinned: '2026-11-01' },
        { id: 2, board: 'help', title: 'Hinges?', at: '2026-11-20T00:00:00Z', last_at: '2026-11-27T10:00:00Z' },
        { id: 3, board: 'show', title: 'Gone', at: '2026-11-21T00:00:00Z', last_at: '2026-11-26T00:00:00Z', hidden: '2026-11-22' }], more: true }
    : { threads: [{ id: 4, board: 'ideas', title: 'A roof tool', at: '2026-10-01T00:00:00Z', last_at: '2026-10-02T00:00:00Z' }], more: false };
  return new Response(JSON.stringify(page), { status: 200, headers: { 'content-type': 'application/json' } });
};
const { talkSitemap } = await import('./api/_talk.js');
const response = { headers: {}, statusCode: 200, setHeader(k, v) { this.headers[k] = v; return this; },
  status(c) { this.statusCode = c; return this; }, end(b) { this.body = b; return this; } };
await talkSitemap(response, 'https://b.test');
console.log(JSON.stringify({ index: index.html, figs: [figs.status, (figs.html.match(/<loc>/g) || []).length],
  german: [german.status, (german.html.match(/<loc>[^<]*<\\/loc>/g) || []).slice(0, 2)], past: past.status, other: other.status,
  talk: [response.statusCode, response.headers['Cache-Control'], response.body], before: asked.map((one) => one.p_before),
  viewer: asked.map((one) => [one.viewer, one.p_tests]) }));""")
    index = said["index"]
    for name in ("figs-1", "figs-2", "figs-de-1", "figs-fr-2", "figs-es-2", "talk", "docs"):
        assert f"<loc>http://design.test/sitemaps/{name}.xml</loc>" in index, name
    assert "figs-3.xml" not in index
    assert said["figs"] == [200, 10000]
    assert said["german"][0] == 200 and all(loc.startswith("<loc>http://design.test/de/library/fig/fig-") for loc in said["german"][1])
    assert said["past"] == 404 and said["other"] == 404
    status, cache, xml = said["talk"]
    assert status == 200 and "s-maxage=3600" in cache
    locs = re.findall(r"<loc>([^<]+)</loc>", xml)
    for code in ("", "/de", "/fr", "/es"):
        assert f"https://b.test{code}/talk" in locs and f"https://b.test{code}/talk/b/help" in locs
        assert f"https://b.test{code}/talk/t/2/hinges" in locs and f"https://b.test{code}/talk/t/4/a-roof-tool" in locs
        assert f"https://b.test{code}/talk/t/1/welcome" in locs
    # Never a hidden thread; never a test one, or one only its viewer may see.
    assert not any("/talk/t/3" in loc for loc in locs)
    assert said["viewer"] == [[None, False], [None, False]]
    # The second page is everything active before the first's oldest (the pinned one leads it whatever its age).
    assert said["before"] == [None, "2026-11-26T00:00:00Z"]
    assert "<loc>https://b.test/talk/t/2/hinges</loc><lastmod>2026-11-27</lastmod>" in xml


def test_the_docs_sitemap_lists_every_docs_page(tmp_path: Path) -> None:
    sys.path.insert(0, str(ROOT / "tools"))
    import docs_site  # noqa: E402

    _, pages = docs_site.load()
    xml = docs_site.docs_sitemap(pages)
    locs = re.findall(r"<loc>([^<]+)</loc>", xml)
    assert locs[0] == "https://brickworks.diy/docs" and len(locs) == len(pages) == len(set(locs))
    assert all(loc.startswith("https://brickworks.diy/docs/") for loc in locs[1:])
    # And tools/docs_site.py writes it where the deployment serves it.
    docs_site.build(tmp_path)
    assert (tmp_path / "sitemaps" / "docs.xml").read_text(encoding="utf-8") == xml
    # The deployment routes each address the index names.
    deploy = (ROOT / "tools/deploy.sh").read_text()
    assert '"/sitemaps/talk[.]xml", "dest": "/api/people?op=talk_sitemap"' in deploy
    assert '"/sitemaps/figs-([1-9][0-9]{0,2})[.]xml", "dest": "/api/share?op=sitemap_figs&n=\\$1"' in deploy


def robots_allows(text: str, path: str) -> bool:
    """Whether robots.txt's `User-agent: *` group lets a crawler fetch path, as RFC 9309 reads it: `*` is any run of
    characters, a final `$` ends the path, the longest matching rule wins, and Allow wins a tie."""
    rules, ours = [], False
    for line in text.splitlines():
        line = line.split("#", 1)[0].strip()
        if not line or ":" not in line:
            continue
        key, value = (part.strip() for part in line.split(":", 1))
        if key.lower() == "user-agent":
            ours = value == "*"
        elif ours and key.lower() in ("allow", "disallow") and value:
            ended = value.endswith("$")
            pattern = "".join(".*" if c == "*" else re.escape(c) for c in value.rstrip("$"))
            rules.append((len(value), key.lower() == "allow", re.compile(pattern + ("$" if ended else ""))))
    found = [(length, allow) for length, allow, pattern in rules if pattern.match(path)]
    return max(found)[1] if found else True


def test_robots_keeps_crawlers_off_the_parts_files_and_on_the_pages() -> None:
    text = (ROOT / "web/robots.txt").read_text()
    # A set's and a model's parts as files are downloads (PerplexityBot took both for every set it read, 12-24).
    for path in ["/library/set/10497-1/parts.csv", "/library/set/10497-1/parts.xml", "/de/library/set/10497-1/parts.csv",
                 "/m/DesignAbc1/parts.xml", "/m/DesignAbc1/v/1/parts.csv", "/m/DesignAbc1/parts-pab.csv",
                 "/m/DesignAbc1/parts-pab-2.csv"]:
        assert not robots_allows(text, path), path
    # The pages and pictures stay open: search and ChatGPT send people to them.
    for path in ["/", "/library", "/library/set/10497-1", "/de/library/set/10497-1", "/library/set/10497-1.webp",
                 "/library/set/10497-1/parts.json", "/m/DesignAbc1", "/library/fig/fig-000522", "/instructions-maker",
                 "/api/people?op=avatar&u=x", "/app-icon-512.png"]:
        assert robots_allows(text, path), path
    # What was closed stays closed.
    for path in ["/app", "/app?new=1", "/e/769123cc/index.js", "/b/abc/index.pck", "/api/share", "/admin", "/oauth/x"]:
        assert not robots_allows(text, path), path
