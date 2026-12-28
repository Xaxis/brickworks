"""Every set three clicks from the home (seo2, 2026-12-10): /library names
every top theme as a plain link (api/_sets.js themesHtml, written into the
page at deploy by tools/web/library_themes.mjs), and each theme has a page of
its own, /library?theme=<name> (api/share.js op=library_hub), drawn by the
server from /library's own page: the theme's first page of sets as cards, a
pager with rel="prev"/"next" and numbered links, and on its first page every
set of the theme by year, each a link. A crawler that runs no script reads
home > /library > a theme > a set. seoaudit found no set within three clicks.

These drive the real code with a catalogue of their own (tests/test_sets.py's).
tools/web/seo_audit.mjs proves the depth on a served site.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Any

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
sys.path.insert(0, str(ROOT / "tools"))

from test_sets import CATALOG  # noqa: E402

needs_node = pytest.mark.skipif(shutil.which("node") is None, reason="no node here")

# Thirty Star Wars sets more, so the theme has two pages of 24.
MORE = [[f"75{n:03d}-1", f"Ship {n}", 2000 + n % 3, 158, 100 + n, 0, 10, 0] for n in range(30)]
WIDE = {**CATALOG, "sets": CATALOG["sets"] + MORE}


def node(script: str) -> Any:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


SITE = f"""
Object.assign(process.env, {{ SUPABASE_URL: "https://db.test", SUPABASE_SECRET_KEY: "secret",
  SUPABASE_PUBLISHABLE_KEY: "public", PARTS_URL: "https://store.test/parts/" }});
delete process.env.PUBLIC_ORIGIN;
const S = await import("./api/_sets.js");
S.useCatalog({json.dumps(WIDE)});
globalThis.fetch = async (url) => String(url).endsWith("library/index.json")
  ? new Response(JSON.stringify({{ models: [] }})) : new Response("", {{ status: 404 }});
const {{ default: handler }} = await import("./api/share.js");
async function call(query) {{
  const said = {{}};
  let status = 200, body = "";
  const response = {{
    setHeader(k, v) {{ said[k.toLowerCase()] = v; return this; }},
    status(s) {{ status = s; return this; }},
    json(o) {{ body = o; return this; }},
    end(b) {{ body = String(b); return this; }},
  }};
  await handler({{ method: "GET", query, headers: {{ host: "brickworks.test", "x-forwarded-proto": "https" }} }}, response);
  return {{ status, cache: said["cache-control"], body }};
}}
"""


@needs_node
def test_a_theme_s_page_lists_its_sets_as_links_with_a_pager_and_every_set_by_year() -> None:
    said = node(SITE + """
const one = await call({ op: "library_hub", theme: "Star Wars" });
const two = await call({ op: "library_hub", theme: "Star Wars", page: "2" });
const narrow = await call({ op: "library_hub", theme: "Star Wars", size: "small" });
const de = await call({ op: "library_hub", theme: "Star Wars", lang: "de" });
const none = await call({ op: "library_hub", theme: "No Such Theme" });
const past = await call({ op: "library_hub", theme: "Star Wars", page: "9" });
const map = await call({ op: "sitemap_themes" });
const index = await call({ op: "sitemap_index" });
console.log(JSON.stringify({ one, two, narrow, de, none: [none.status, none.body.includes('content="noindex"')],
  past: past.status, map: map.body, index: index.body }));""")
    one, two = said["one"]["body"], said["two"]["body"]
    assert said["one"]["status"] == 200 and said["one"]["cache"].startswith("public, max-age=3600, s-maxage=86400")
    # Its own head: the theme in its title and description, its own canonical and copies.
    # Said to fit a results page (seorender, fitTitle): ", in Brickworks" would make it 61.
    assert "<title>Star Wars sets · Every LEGO® set and its parts</title>" in one
    assert 'content="Every LEGO® Star Wars set there is, 32 sets, each with its whole parts list' in one
    assert '<link rel="canonical" href="https://brickworks.test/library?theme=Star%20Wars">' in one
    for code in ("de", "fr", "es"):
        assert f'hreflang="{code}" href="https://brickworks.test/{code}/library?theme=Star%20Wars"' in one
    assert 'hreflang="x-default" href="https://brickworks.test/library?theme=Star%20Wars"' in one
    assert '<link rel="next" href="https://brickworks.test/library?theme=Star%20Wars&amp;page=2">' in one
    assert 'rel="prev"' not in one.split("</head>")[0]
    # Its first page's cards in place of the skeletons, each a link to its set, and the pager's numbers.
    models = one.split('<div id="models">')[1].split('<!-- The front')[0]
    assert "skeleton" not in models and len(re.findall(r'<article class="model', models)) == 24
    assert 'href="/library/set/10179-1"' in models
    assert '<ol class="pager-pages">' in one and 'href="/library?theme=Star%20Wars&amp;page=2" rel="next"' in one
    assert 'data-pages="2" data-total="32"' in one and ">32 sets</p>" in one
    # Every set of the theme by year, each its number and name a link: 32, none of another theme.
    # (Said with its theme, so web/library.js hides it when another theme is asked in place.)
    assert 'aria-labelledby="set-years-h" data-list="sets" data-theme="Star Wars"' in one
    years = one.split('id="set-years-h"')[1].split("</section>")[0]
    assert "Every Star Wars set, by year" in years and "<h3>2007</h3>" in years
    assert len(re.findall(r'<li><a data-press="lib_year_set" href="/library/set/', years)) == 32
    assert '<a data-press="lib_year_set" href="/library/set/10179-1">10179-1 Millennium Falcon</a>' in years and "42115-1" not in years
    # And /library's every theme under it.
    assert 'href="/library?theme=Technic"' in one and 'id="set-themes-h">Every theme<' in one
    # Page 2: its own title, canonical and rel prev, no year index (page 1 has it).
    assert "<title>Page 2 · Star Wars sets" in two and 'rel="canonical" href="https://brickworks.test/library?theme=Star%20Wars&amp;page=2"' in two
    assert '<link rel="prev" href="https://brickworks.test/library?theme=Star%20Wars">' in two and 'rel="next"' not in two.split("</head>")[0]
    assert 'id="set-years-h"' not in two
    # A narrower question is a copy of the theme's page: its canonical is the page's.
    assert '<link rel="canonical" href="https://brickworks.test/library?theme=Star%20Wars">' in said["narrow"]["body"]
    assert 'id="set-years-h"' not in said["narrow"]["body"]
    # In German: the copy's words, its links in the copy.
    de = said["de"]["body"]
    assert "<title>Star Wars-Sets · Jedes LEGO® Set und seine Teile</title>" in de
    assert 'href="/de/library/set/10179-1"' in de and 'href="/de/library?theme=Technic"' in de
    # Not there: a 404 that says noindex; and every top theme's page in its sitemap, named by the index.
    assert said["none"] == [404, True] and said["past"] == 404
    assert "<loc>https://brickworks.test/library?theme=Star%20Wars</loc>" in said["map"]
    assert "<loc>https://brickworks.test/es/library?theme=Technic</loc>" in said["map"]
    assert said["map"].count("<loc>") == 3 * 4  # Technic, Star Wars, Icons; Gear has no set with parts
    assert "<loc>https://brickworks.test/sitemaps/themes.xml</loc>" in said["index"]


@needs_node
def test_a_theme_s_last_page_links_no_page_after_it_and_the_page_after_is_a_cheap_kept_404() -> None:
    # 12-23: the last page's hidden Show more still named the page after it, a 404 crawlers asked ~600 times a
    # day (pokemon's page 2 linked page 3; a one-page theme its page 2), each a call that read the store.
    said = node(SITE.replace("const { default: handler }", """let stored = 0;
const fetched = globalThis.fetch;
globalThis.fetch = async (url) => { if (String(url).endsWith("library/index.json")) stored += 1; return fetched(url); };
const { default: handler }""") + """
const past = await call({ op: "library_hub", theme: "Star Wars", page: "3" });
const pastDe = await call({ op: "library_hub", theme: "Star Wars", page: "3", lang: "de" });
const none = await call({ op: "library_hub", theme: "No Such Theme", page: "2" });
const reads = stored;
const last = await call({ op: "library_hub", theme: "Star Wars", page: "2" });
const lastDe = await call({ op: "library_hub", theme: "Star Wars", page: "2", lang: "de" });
const alone = await call({ op: "library_hub", theme: "Technic" });
const first = await call({ op: "library_hub", theme: "Star Wars" });
console.log(JSON.stringify({ past: [past.status, past.cache], pastDe: pastDe.status, none: [none.status, none.cache], reads,
  last: last.body, lastDe: lastDe.body, alone: alone.body, first: first.body, stored }));""")
    # Past the end, and no such theme: 404s said from the catalogue, the store never read, kept as long as the
    # catalogue's pages.
    assert said["past"] == [404, "public, max-age=3600, s-maxage=86400, stale-while-revalidate=604800"]
    assert said["pastDe"] == 404 and said["none"] == said["past"] and said["reads"] == 0 and said["stored"] == 1
    for page in ("last", "lastDe"):
        body = said[page]
        # The last page names no page after it: no Show more address, no rel="next", in the head or the pager.
        assert "page=3" not in body, page
        assert '<a class="cta ghost pager-more" data-pager-go="more" hidden>' in body and 'rel="next"' not in body
        assert 'data-pages="2"' in body and 'data-more="0"' in body and "page=2" in body
    # A theme of one page: no pager at all, and no address of a second page.
    assert "theme=Technic&amp;page=2" not in said["alone"] and 'rel="next"' not in said["alone"]
    assert '<a class="cta ghost pager-more" data-pager-go="more" hidden>' in said["alone"]
    # A page with one after it names it, once in the head and in the pager.
    assert '<a class="cta ghost pager-more" href="/library?theme=Star%20Wars&amp;page=2" data-pager-go="more">' in said["first"]


@needs_node
def test_the_pager_names_a_next_page_only_when_there_is_one() -> None:
    # web/pager.js pagerHtml is every server page's pager (the library's themes, a profile's models and likes, a
    # collection, Talk's lists and threads): Show more's address and rel="next" only before the last page.
    said = node("""
const { pagerHtml, pagerLinks } = await import("./web/pager.js");
const href = (n) => `/x?page=${n}`;
const drawn = (o) => { const m = pagerHtml({ id: "models", href, ...o }); return m.earlier + m.after; };
console.log(JSON.stringify({
  lastKnown: drawn({ first: 2, last: 2, shown: 7, pages: 2, total: 31 }),
  moreKnown: drawn({ first: 1, last: 1, shown: 24, pages: 2, total: 31 }),
  lastByMore: drawn({ first: 3, shown: 5, more: false }),
  moreByMore: drawn({ first: 3, shown: 24, more: true }),
  alone: drawn({ first: 1, shown: 20, pages: 1, total: 20 }),
  links: [pagerLinks({ at: 2, more: false, href }), pagerLinks({ at: 2, more: true, href })],
}));""")
    for name, after in (("lastKnown", "/x?page=3"), ("lastByMore", "/x?page=4"), ("alone", "/x?page=2")):
        assert after not in said[name] and 'rel="next"' not in said[name], name
        assert '<a class="cta ghost pager-more" data-pager-go="more" hidden>' in said[name], name
    assert '<a class="cta ghost pager-more" href="/x?page=2" data-pager-go="more">' in said["moreKnown"]
    assert '<a class="cta ghost pager-more" href="/x?page=4" data-pager-go="more">' in said["moreByMore"]
    assert 'href="/x?page=4" rel="next"' in said["moreByMore"]
    assert said["links"] == ['<link rel="prev" href="/x?page=1">\n',
                             '<link rel="prev" href="/x?page=1">\n<link rel="next" href="/x?page=3">\n']


@needs_node
def test_a_theme_the_lego_group_names_for_itself_keeps_the_mark_right_in_every_language() -> None:
    # "LEGO Art" as a theme: the head says "Art" where LEGO® is said beside it already, never
    # "LEGO® LEGO® Art" or German's "LEGO® Art-Sets" (tools/trademarks.py MARK_FAULTS).
    art = {**CATALOG, "themes": {**CATALOG["themes"], "709": ["LEGO Art", None]},
           "sets": CATALOG["sets"] + [["31197-1", "Andy Warhol's Marilyn Monroe", 2021, 709, 3341, 0, 20, 0]]}
    said = node(SITE.replace(json.dumps(WIDE), json.dumps(art)) + """
const heads = [];
for (const lang of ["en", "de", "fr", "es"]) {
  const page = (await call({ op: "library_hub", theme: "LEGO Art", lang })).body;
  heads.push(page.match(/<title>([^<]*)/)[1], page.match(/<meta name="description" content="([^"]*)"/)[1]);
}
console.log(JSON.stringify(heads));""")
    from trademarks import MARK_FAULTS
    assert said[0] == "Art sets · Every LEGO® set and its parts, in Brickworks"
    assert said[1].startswith("Every LEGO® Art set there is, 1 set,")
    for head in said:
        assert not [why for pattern, why, _ in MARK_FAULTS if pattern.search(head)], head


@needs_node
def test_library_names_every_theme_as_a_link_at_deploy(tmp_path: Path) -> None:
    # tools/web/library_themes.mjs fills the mark tools/browse_pages.py leaves in /library and its copies.
    page = (ROOT / "web/library.html").read_text(encoding="utf-8")
    assert page.count("<!--set-themes-->") == 1
    for code in ("de", "fr", "es"):
        assert (ROOT / f"web/{code}/library.html").read_text(encoding="utf-8").count("<!--set-themes-->") == 1
    (tmp_path / "de").mkdir()
    (tmp_path / "library.html").write_text(page, encoding="utf-8")
    (tmp_path / "de/library.html").write_text((ROOT / "web/de/library.html").read_text(encoding="utf-8"), encoding="utf-8")
    done = subprocess.run(["node", "tools/web/library_themes.mjs", str(tmp_path)], cwd=ROOT, capture_output=True, text=True,
                          timeout=120)
    assert done.returncode == 0, done.stdout + done.stderr
    english = (tmp_path / "library.html").read_text(encoding="utf-8")
    german = (tmp_path / "de/library.html").read_text(encoding="utf-8")
    assert "<!--set-themes-->" not in english and "<!--set-themes-->" not in german
    # Every top theme of the shipped catalogue, each once, a link to its page.
    themes = re.findall(r'<li><a class="pill" data-press="lib_theme" href="/library\?theme=([^"]+)">', english)
    assert len(themes) > 100 and len(set(themes)) == len(themes) and "Star%20Wars" in themes
    assert 'href="/de/library?theme=Star%20Wars"' in german
    # A name with an apostrophe ("Pharaoh's Quest") is %27 in its address, never &#39;: a checker that reads
    # the address as written (tools/web/site_check.mjs) took "&#39;s..." for a fragment and the rest for a 404.
    assert not [one for one in themes if "&" in one or "'" in one]
    assert "Pharaoh%27s%20Quest" in themes
