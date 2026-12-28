"""A model's page, /m/<id> (api/share.js, docs/SOCIAL.md U4), made by the
real handler from the design stand-in's world (tools/web/design_stand_in.mjs),
with no network: its action bar says each button's name and count and never
a count of none, and it ends with more by its designer and similar models
only when there are three of each, in the order they should come, and is
still drawn, without them, when the database will not say.

tools/web/model_page_flow.mjs proves the same page in a browser."""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


# A photo the watchtower's own designer, Robin, posted of it: the stand-in
# has none, so the test adds it to what the database answers.
OWNERS_PHOTO = {"id": "PhotoOwn01", "model": "DesignAbc1", "account": "11111111-1111-4111-8111-111111111111",
                "words": "The banner, in the evening light.", "width": 1200, "height": 900,
                "at": "2026-10-01T10:00:00Z", "hidden_at": None}


def pages(*paths: str, failing: str = "", owners_photo: bool = False) -> list[dict] | None:
    """Each of [paths] as the server makes it: {status, html}. With
    [failing], every database request whose address has it answers 500;
    with [owners_photo], the watchtower has a photo by its designer, the
    oldest of its photos."""
    if shutil.which("node") is None:
        return None
    script = (
        "const s = await import('./tools/web/design_stand_in.mjs');"
        "await s.serverPage('api', '/m/DesignAbc1');"
        f"const failing = {json.dumps(failing)};"
        "if (failing) { const real = globalThis.fetch;"
        "  globalThis.fetch = async (input, init) => String(input.url || input).includes(failing)"
        "    ? new Response('{}', { status: 500 }) : real(input, init); }"
        f"const owners = {json.dumps(OWNERS_PHOTO if owners_photo else None)};"
        "if (owners) { const real = globalThis.fetch;"
        "  globalThis.fetch = async (input, init) => { const url = String(input.url || input);"
        "    const answer = await real(input, init);"
        "    if (!/build_photos\\?model=eq\\.DesignAbc1&/.test(url)) return answer;"
        "    const rows = await answer.json(); return new Response(JSON.stringify([...rows, owners]),"
        "      { status: 200, headers: { 'content-type': 'application/json' } }); }; }"
        "const out = [];"
        f"for (const path of {json.dumps(list(paths))}) {{ const r = await s.serverPage('api', path);"
        "  out.push({ status: r.status, html: r.html }); }"
        "console.log(JSON.stringify(out));"
    )
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, check=True)
    return json.loads(done.stdout.strip().splitlines()[-1])


def row(html: str, key: str) -> list[str] | None:
    """The ids of the cards in the page's row [key] ("more-by", "similar"),
    or None for no row."""
    found = re.search(rf'<section class="next" id="{key}"[\s\S]*?</section>', html)
    # A card is an article, its id its own (web/card.js).
    return re.findall(r'<article class="model" data-id="([A-Za-z0-9]{10})"', found.group(0)) if found else None


def labels(html: str) -> list[str]:
    bar = re.search(r'<div class="action-bar" id="marks"[\s\S]*?</details></div>', html)
    assert bar, "no action bar"
    return re.findall(r'(?:<button|<summary)[^>]*aria-label="([^"]*)"', bar.group(0))


def test_the_watchtower_leads_on_to_more_by_its_designer_and_nothing_less_than_three() -> None:
    said = pages("/m/DesignAbc1")
    if said is None:
        return
    page = said[0]
    assert page["status"] == 200
    # Robin's other three, by Top builds: the gearbox (22 built, Tested), the
    # fox (14), the bridge (4).
    assert row(page["html"], "more-by") == ["DesignGea1", "DesignFox1", "DesignBrg1"]
    assert 'More by <a href="/u/design-tester">Robin Castell</a>' in page["html"]
    # Two castles share its kind and a tag, and one of them is its own remix,
    # shown in Remixes already: one card, so no row.
    assert row(page["html"], "similar") is None


def test_its_remix_leads_on_to_similar_models_by_tags_then_kind_then_top_builds() -> None:
    said = pages("/m/DesignRmx1")
    if said is None:
        return
    page = said[0]
    # Jo has no other model in the gallery: no row.
    assert row(page["html"], "more-by") is None
    # The gatehouse and the watchtower share its kind and "castle" (the
    # gatehouse first, by Top builds); the night tram only "night".
    assert row(page["html"], "similar") == ["DesignPar1", "DesignAbc1", "MikaTram01"]


def test_the_action_bar_says_each_name_and_count_and_never_a_count_of_none() -> None:
    said = pages("/m/DesignAbc1", "/m/DesignFox1")
    if said is None:
        return
    tower, fox = (one["html"] for one in said)
    # Save is a card's (web/keep.js, lists2a): Saved at a tap, and its arrow
    # for your lists, one panel on the card and the page. Comment and I built
    # it are the Comments and Builds tabs, with their counts (pagekit);
    # Download is first in More.
    assert labels(tower) == ["Like, 96 likes", "Save Riverside Watchtower", "Add Riverside Watchtower to a list", "Share", "More"]
    fox_said = labels(fox)
    assert fox_said[0] == "Like, 33 likes" and fox_said[3:] == ["Share", "More"], fox_said
    assert fox_said[1].startswith("Save ") and fox_said[2].startswith("Add ") and fox_said[2].endswith(" to a list"), fox_said
    for html in (tower, fox):
        bar = re.search(r'<div class="action-bar" id="marks"[\s\S]*?</details></div>', html).group(0)
        assert bar.count('<div class="keep" data-keep="model:') == 1 and 'id="save-panel"' not in html and 'data-mark="save"' not in bar
    for html in (tower, fox):
        assert not re.search(r'class="n"[^>]*>0<', html)
        assert not re.search(r">0 (views|likes|remixes|built)<", html)
        # What the buttons do is in their names and the FAQ, not a paragraph.
        assert "View in 3D turns it" not in html
        # The page's own two ways into the studio (its cards' one is Build
        # it where it has steps, card.js goLink; homefix).
        assert '>Build it</a>' in html and ">Make your own version</a>" in html
        more = re.search(r'<div class="menu-list">([\s\S]*?)</div>', html[html.index('id="marks"'):]).group(1)
        assert re.match(r'<a href="/m/[A-Za-z0-9]{10}\.mpd" download[^>]*>Download</a>', more), more[:200]
        # The Claude way is More's, drawn hidden (shown only with the assistant
        # on, web/model-page.js), never half of Open in the studio nor a line
        # under it (the owner's rule, 12-06; uxfixF).
        assert re.search(r'<button type="button" data-open-claude [^>]*hidden>Change it with your Claude</button>', more), more[:400]
        assert 'class="open-split"' not in html and "claude-line" not in html and "With your Claude" not in html
        # Share opens its sheet: the link and the embed code, each with Copy.
        assert 'aria-controls="share-sheet"' in html
        sheet = re.search(r'<dialog class="share-sheet" id="share-sheet"[\s\S]*?</dialog>', html).group(0)
        assert re.search(r'<input id="share-link" value="http://design\.test/m/[A-Za-z0-9]{10}" readonly', sheet)
        assert '<textarea id="share-embed" rows="4" readonly spellcheck="false">&lt;iframe src=&quot;http://design.test/m/' in sheet
        assert 'data-copy="share-link">Copy link</button>' in sheet and 'data-copy="share-embed">Copy code</button>' in sheet
        # The embed code is in the sheet, not in More.
        assert "data-embed" not in html
    # The fox has no remix and nobody has seen 0 of anything: no pill says so.
    assert "remixes</a>" not in fox


def test_the_page_is_drawn_without_what_comes_next_when_the_database_will_not_say() -> None:
    # (More by and Like this are asked of gallery_models: rankedRows.)
    said = pages("/m/DesignAbc1", failing="rpc/gallery_models")
    if said is None:
        return
    page = said[0]
    assert page["status"] == 200
    assert row(page["html"], "more-by") is None and row(page["html"], "similar") is None
    assert '<h1 class="obj-title">Riverside Watchtower</h1>' in page["html"]


def strip(html: str) -> list[str] | None:
    """What the strip under the picture links to, in order, or None when it
    is drawn hidden."""
    found = re.search(r'<div class="media-strip scroller" id="pictures"([^>]*)>([\s\S]*?)</div>', html)
    assert found, "no strip"
    if "hidden" in found.group(1):
        return None
    return re.findall(r'<a class="thumb" href="([^"]+)"', found.group(2))


def tabs(html: str) -> list[str]:
    """The page's tabs (pagekit: a tablist, each tab a link to its panel)."""
    row = re.search(r'<div class="tabs obj-tabs page-tabs" id="page-tabs" role="tablist"[\s\S]*?</a></div>', html)
    assert row, "no tabs"
    return [re.sub(r"<[^>]+>", "", one).strip() for one in re.findall(r'<a [^>]*role="tab"[^>]*>([\s\S]*?)</a>', row.group(0))]


def test_the_strip_leads_with_the_published_picture_then_the_owners_photos_then_builds() -> None:
    said = pages("/m/DesignAbc1", "/m/SamModel02", owners_photo=True)
    if said is None:
        return
    tower, bakery = (one["html"] for one in said)
    # The owner's photo is the oldest, yet it comes before the builds by
    # Priya (16 October) and Jo (12 October), newest first.
    assert strip(tower) == ["/m/DesignAbc1.cutout.png", "#photo-PhotoOwn01", "#photo-PhotoBbb02", "#photo-PhotoAaa01"]
    assert 'alt="Riverside Watchtower, a photo by its designer"' in tower
    assert re.search(r'<a class="thumb" href="/m/DesignAbc1.cutout.png"[^>]*aria-current="true"', tower)
    # The picture with nothing behind the model, on the theme's own ground
    # (docs/SOCIAL.md U15); in the strip, whose frames are four to three,
    # the cards' picture, which is too.
    # At the screen's size (pagecache, api/_cutout.js): a WebP 600 or 1200
    # wide, of this upload (at=).
    assert re.search(r'<a class="picture" [^>]*>.*?<img src="/m/DesignAbc1.cutout.webp\?w=1200&amp;at=[0-9a-z]+" '
                     r'srcset="/m/DesignAbc1.cutout.webp\?w=600&amp;at=[0-9a-z]+ 600w, '
                     r'/m/DesignAbc1.cutout.webp\?w=1200&amp;at=[0-9a-z]+ 1200w"', tower, flags=re.S)
    assert re.search(r'<a class="thumb" href="/m/DesignAbc1.cutout.png" '
                     r'data-picture="/m/DesignAbc1.cutout.png"[^>]*><img src="/m/DesignAbc1.webp\?v=[a-z0-9]+"', tower)
    # And in Built by people, the same order.
    assert re.findall(r'<figure class="build" id="photo-([A-Za-z0-9]{10})"', tower) == [
        "PhotoOwn01", "PhotoBbb02", "PhotoAaa01"]
    # No photo: drawn hidden, for its owner's Add a picture alone.
    assert strip(bakery) is None
    assert "data-add-picture hidden" in bakery


def test_the_tabs_say_each_part_and_its_count_never_one_of_none() -> None:
    said = pages("/m/DesignAbc1", "/m/SamModel02")
    if said is None:
        return
    tower, bakery = (one["html"] for one in said)
    # Comments are counted as they are listed, in the page (model-page.js).
    # Parts, counted from the file as the app counts it (api/_parts.js): the
    # stand-in's file is three bricks.
    # The owner, 23 Nov: comments the second tab. The lists it is in are the
    # end of Overview, not a tab of their own.
    assert tabs(tower) == ["Overview", "Comments", "Parts 3", "Builds 37", "Remixes 3", "Log 2"]
    assert tabs(bakery) == ["Overview", "Comments", "Parts 3", "Builds", "Remixes"]
    for html in (tower, bakery):
        for key in ("overview", "comments", "parts", "builds", "remixes"):
            # Each panel labelled by its tab, all but the first hidden.
            first = key == "overview"
            assert re.search(f'id="{key}" role="tabpanel" aria-labelledby="tab-{key}" tabindex="0"{"" if first else " hidden"}', html), key
    assert 'id="versions"' in tower and 'id="versions"' not in bakery
    # In no collection: no tab, no part, no pill.
    assert 'id="collections"' not in bakery and 'href="#collections"' not in bakery


def test_a_model_says_how_many_collections_it_is_in_and_links_them() -> None:
    """docs/SOCIAL.md U11: "In 2 lists" (collections until lists2a), a pill
    linked to its part of the page, where each public list it is in is a
    card with its cover and whose it is; a private one is neither counted
    nor shown."""
    said = pages("/m/DesignAbc1", "/m/PriyaSpc01")
    if said is None:
        return
    tower, rover = (one["html"] for one in said)
    assert '<a class="pill" href="#collections" data-lists="2">In 2 lists</a>' in tower
    assert '<h3 id="lists-h">In lists</h3>' in tower and "People put it in 2 public lists." in tower
    part = re.search(r'<div class="in-lists" id="collections"[\s\S]*?</section>', tower).group(0)
    # The end of Overview (pagekit).
    overview = re.search(r'<section class="words" id="overview"[\s\S]*?</section>', tower).group(0)
    assert overview.endswith(part)
    cards = re.findall(r'<a class="list-card" href="/c/([A-Za-z0-9]{10})"', part)
    # Sam's was put in last (updated last), then Robin's.
    assert cards == ["SamListAa1", "ListAbcde1"]
    # The footbridge has no picture yet: Sam's cover is of two.
    assert re.findall(r'<div class="mosaic n(\d)">', part) == ["2", "3"]
    assert "Castles to build" in part and "3 models · Sam Okafor" in part
    # The Lunar Rover is only in Sam's private list.
    assert 'href="#collections"' not in rover and 'id="collections"' not in rover


def test_a_collection_page_leads_with_its_cover_follow_and_share() -> None:
    """/c/<id> (api/people.js listPage): its cover of its models' pictures
    beside its name, whose, its numbers (followers once there are some),
    Follow (shown by web/follow.js), Share and More with Report it."""
    said = pages("/c/ListAbcde1", "/c/ListSmall1")
    if said is None:
        return
    castles, small = (one["html"] for one in said)
    head = re.search(r'<aside class="obj-aside list-card-aside list-head"[^>]*>[\s\S]*?</aside>', castles).group(0)
    assert '<div class="cover"><div class="mosaic n3">' in head
    assert '<h1 class="obj-title">Castles worth a weekend</h1>' in head and 'Made by <a href="/u/design-tester">Robin Castell</a>' in head
    assert '<li data-stat="models"><b>3</b> <span>models</span></li>' in head
    assert '<li data-stat="followers" data-list-followers="ListAbcde1"><b>3</b> <span>followers</span></li>' in head
    assert 'data-follow-list="ListAbcde1" hidden>Follow</button>' in head
    assert 'data-share="http://design.test/c/ListAbcde1" aria-haspopup="dialog" aria-controls="share-sheet" hidden' in head
    assert 'data-report-collection="ListAbcde1"' in head
    assert '<script src="/person.js" type="module"></script>' in castles
    # Share's sheet (docs/SOCIAL.md section 7): the collection's own link,
    # and each network's share page given it; Pinterest its first picture.
    sheet = re.search(r'<dialog class="share-sheet" id="share-sheet"[\s\S]*?</dialog>', castles).group(0)
    assert '<h2 id="share-h">Share Castles worth a weekend</h2>' in sheet
    assert 'id="share-link" value="http://design.test/c/ListAbcde1"' in sheet
    link = "http%3A%2F%2Fdesign.test%2Fc%2FListAbcde1"
    targets = dict(re.findall(r'data-to="([a-z]+)" href="([^"]+)"', sheet))
    assert sorted(targets) == ["bluesky", "email", "facebook", "pinterest", "reddit", "x"]
    assert all(link in href for href in targets.values())
    assert targets["reddit"].startswith("https://www.reddit.com/submit?url=" + link + "&amp;title=Castles%20worth%20a%20weekend")
    assert "media=http%3A%2F%2Fdesign.test%2Fm%2F" in targets["pinterest"]
    assert 'id="share-embed"' not in sheet
    # Nobody follows the small one: its count is on the page for the
    # script, hidden, never "0 followers".
    assert '<li data-stat="followers" data-list-followers="ListSmall1" hidden><b>0</b>' in small
    assert not re.search(r">0 followers<", small)


def test_a_model_nobody_has_built_or_remixed_says_so_once_with_the_way_in() -> None:
    said = pages("/m/SamModel02")
    if said is None:
        return
    page = said[0]["html"]
    builds = re.search(r'<section class="builds"[\s\S]*?<div class="add-build"', page).group(0)
    assert re.findall(r"<p[^>]*>([\s\S]*?)</p>", builds) == ["Nobody has built it yet. Built it? Add a photo of yours."]
    remixes = re.search(r'<section class="tree" id="remixes"[\s\S]*?</section>', page).group(0)
    assert "Nobody has remixed it yet." in remixes and 'data-app="/app?copy=SamModel02"' in remixes
    assert not re.search(r">0 |\b0 (views|likes|remixes|built|builds)\b", page)
    # Its ways into the studio, the picture's and its acts', are the studio's one address to a crawler,
    # nofollow, the whole one in data-app until a person points at one (crawlcut, web/theme.js).
    assert not re.search(r'href="/app\?(?!lang=[a-z]{2}")', page)
    ways = re.findall(r"<a [^>]*data-app=[^>]*>", page)
    assert len(ways) >= 4 and all('href="/app" rel="nofollow"' in way for way in ways), ways
    assert 'id="model-picture" href="/app" rel="nofollow" data-app="/app?view=SamModel02"' in page


def test_with_neither_row_the_page_ends_on_the_gallerys_own() -> None:
    said = pages("/m/SamModel02", "/m/DesignAbc1")
    if said is None:
        return
    bakery, tower = (one["html"] for one in said)
    # Sam's bakery: no credit, no kind's or tags' three; the gallery's Top.
    assert row(bakery, "more-by") is None and row(bakery, "similar") is None
    shown = row(bakery, "from-gallery")
    assert shown and 1 <= len(shown) <= 6 and "SamModel02" not in shown
    # A page with a row of its own does not add the gallery's.
    assert row(tower, "from-gallery") is None


def test_oembed_answers_a_models_link_and_nothing_else() -> None:
    """/oembed (api/share.js oembed, docs/SOCIAL.md section 7): a model's
    page names it in its head; for the model's link, on this site or
    brickworks.diy, a rich card, the embed's iframe at 560 x 420, made four
    to three within maxwidth; 501 for XML; 404 for another site's link, a
    page that is not a model's, or a model that is not shared."""
    model = "http%3A%2F%2Fdesign.test%2Fm%2FDesignAbc1"
    said = pages("/m/DesignAbc1", f"/oembed?url={model}", f"/oembed?url={model}&maxwidth=300",
                 "/oembed?url=https%3A%2F%2Fbrickworks.diy%2Fm%2FDesignAbc1%2Fv%2F1",
                 f"/oembed?url={model}&format=xml", "/oembed?url=https%3A%2F%2Fexample.com%2Fm%2FDesignAbc1",
                 "/oembed?url=http%3A%2F%2Fdesign.test%2Fu%2Fdesign-tester",
                 "/oembed?url=http%3A%2F%2Fdesign.test%2Fm%2FNoSuchOne1")
    if said is None:
        return
    page, card, small, versioned, xml, foreign, person, missing = said
    assert ('<link rel="alternate" type="application/json+oembed" '
            f'href="http://design.test/oembed?url={model}&amp;format=json" title="Riverside Watchtower">') in page["html"]
    body = json.loads(card["html"])
    assert card["status"] == 200 and body["type"] == "rich" and body["version"] == "1.0"
    assert body["title"] == "Riverside Watchtower" and body["author_name"] == "Robin Castell"
    assert body["author_url"] == "http://design.test/u/design-tester" and body["provider_name"] == "Brickworks"
    assert (body["width"], body["height"]) == (560, 420)
    assert body["html"].startswith('<iframe src="http://design.test/m/DesignAbc1/embed" width="560" height="420"')
    assert body["thumbnail_url"] == "http://design.test/m/DesignAbc1.png"
    tiny = json.loads(small["html"])
    assert (tiny["width"], tiny["height"]) == (300, 225) and 'width="300" height="225"' in tiny["html"]
    assert versioned["status"] == 200 and json.loads(versioned["html"])["title"] == "Riverside Watchtower"
    assert xml["status"] == 501
    assert foreign["status"] == 404 and person["status"] == 404 and missing["status"] == 404


def test_a_model_s_page_in_each_language_of_the_site() -> None:
    said = pages("/de/m/DesignAbc1", "/fr/m/DesignAbc1", "/es/m/DesignAbc1", "/de/m/DesignAbc1/v/1", "/m/DesignAbc1",
                 "/xx/m/DesignAbc1", "/de/m/Nosuchxxx1")
    if said is None:
        return
    *copies, older, english, unknown, missing = said
    origin = "http://design.test"
    day = {"de": "28. September 2026", "fr": "28 septembre 2026", "es": "28 de septiembre de 2026"}
    for code, page in zip(("de", "fr", "es"), copies):
        words = json.loads((ROOT / f"web/_lang/{code}.json").read_text(encoding="utf-8"))["scripts"]
        html = page["html"]
        assert page["status"] == 200 and f'<html lang="{code}">' in html
        # Its own canonical, and each copy named, English the default.
        assert f'<link rel="canonical" href="{origin}/{code}/m/DesignAbc1">' in html
        assert f'<meta property="og:url" content="{origin}/{code}/m/DesignAbc1">' in html
        for lang, where in (("en", ""), ("de", "/de"), ("fr", "/fr"), ("es", "/es"), ("x-default", "")):
            assert f'<link rel="alternate" hreflang="{lang}" href="{origin}{where}/m/DesignAbc1">' in html
        # Its chrome in the language; what its builder wrote as they wrote it.
        # Its builder in its title (seoaudit), in the language's words.
        # Said to fit a results page's 60 characters (seorender, fitTitle): the
        # first of its forms that does, the site's words the first dropped.
        forms = [words[key].replace("{name}", "Riverside Watchtower").replace("{builder}", "Robin Castell")
                 for key in ("{name} by {builder} — a Brickworks model", "{name} by {builder} — Brickworks", "{name} by {builder}")]
        name = next((form for form in forms if len(form) <= 60), forms[-1])
        assert f"<title>{name}</title>" in html
        assert f'<a href="/{code}/gallery">{words["Gallery"]}</a>' in html
        # (The Remixes tab draws its tree, the page's own "This model" in it: remixdiff.)
        for key in ("About it", "Build it", "Make your own version", "Remixes", "Log", "This model"):
            # (French writes some as English does.)
            assert f">{words[key]}<" in html and (words[key] == key or f">{key}<" not in html), key
        assert "A three-storey watchtower on a riverbank" in html
        assert day[code] in html and "28 September 2026" not in html
        # Its links stay in the language: the gallery, the remix line, cards.
        assert f'href="/{code}/m/DesignRmx1"' in html and 'class="open" href="/m/' not in html
        # The page's own scripts say the copy's words: the language's one
        # file, named by its bytes, ahead of every script after parsing;
        # none of the words in the page itself (sitewalk 12-10: 290 KB inline).
        tag = re.search(rf'<script defer src="/{code}/words\.js\?v=[0-9a-f]{{10}}"></script>', html)
        assert tag and 'id="site-words"' not in html
        assert all(tag.start() < found.start() for found in re.finditer(r'<script\b[^>]*(?:type="module"|\sdefer)', html)
                   if found.start() != tag.start())
        assert len(html.encode()) <= 1.5 * len(english["html"].encode()), (code, len(html), len(english["html"]))
    assert older["status"] == 200 and '<html lang="de">' in older["html"]
    assert f'<link rel="alternate" hreflang="fr" href="{origin}/fr/m/DesignAbc1/v/1">' in older["html"]
    # English as it was, naming its copies.
    assert '<html lang="en">' in english["html"] and ">About it<" in english["html"] and "words.js" not in english["html"]
    assert f'<link rel="alternate" hreflang="de" href="{origin}/de/m/DesignAbc1">' in english["html"]
    assert unknown["status"] == 404
    assert missing["status"] == 404 and '<html lang="de">' in missing["html"]


def test_the_models_copies_have_a_sitemap_in_each_language() -> None:
    said = pages("/sitemaps/index.xml", "/sitemaps/models-de.xml", "/sitemaps/models-es.xml", "/sitemaps/models-xx.xml")
    if said is None:
        return
    index, german, spanish, unknown = said
    for code in ("de", "fr", "es"):
        assert f"<loc>http://design.test/sitemaps/models-{code}.xml</loc>" in index["html"]
    assert german["status"] == 200 and "<loc>http://design.test/de/m/DesignAbc1</loc>" in german["html"]
    assert "<loc>http://design.test/es/m/DesignAbc1</loc>" in spanish["html"] and "/de/m/" not in spanish["html"]
    assert unknown["status"] == 404


def test_a_profile_a_library_set_and_an_embed_in_each_language() -> None:
    # The pages a model's copy links to (languages5): a profile, a set of
    # the LDraw library, and the embed, each in the language, its links
    # kept in it; what a person wrote stays as they wrote it.
    said = pages("/de/u/design-tester", "/es/u/design-tester", "/de/library/omr-6080-1", "/fr/library/omr-6080-1",
                 "/de/m/DesignAbc1/embed", "/es/m/DesignAbc1/embed", "/xx/u/design-tester", "/de/u/nobody-here",
                 "/de/m/DesignAbc1", "/u/design-tester")
    if said is None:
        return
    de_person, es_person, de_set, fr_set, de_embed, es_embed, unknown, missing, de_model, english = said
    origin = "http://design.test"
    words = {code: json.loads((ROOT / f"web/_lang/{code}.json").read_text(encoding="utf-8"))["scripts"]
             for code in ("de", "fr", "es")}
    for code, page, path in (("de", de_person, "/u/design-tester"), ("es", es_person, "/u/design-tester"),
                             ("de", de_set, "/library/omr-6080-1"), ("fr", fr_set, "/library/omr-6080-1")):
        html = page["html"]
        assert page["status"] == 200 and f'<html lang="{code}">' in html, path
        assert f'<link rel="canonical" href="{origin}/{code}{path}">' in html
        for lang, where in (("en", ""), ("de", "/de"), ("fr", "/fr"), ("es", "/es"), ("x-default", "")):
            assert f'<link rel="alternate" hreflang="{lang}" href="{origin}{where}{path}">' in html
        assert re.search(rf'<script defer src="/{code}/words\.js\?v=[0-9a-f]{{10}}"></script>', html)
        assert 'id="site-words"' not in html
    # A copy about as heavy as the English page (sitewalk 12-10: 7-27x).
    assert len(de_person["html"].encode()) <= 1.5 * len(english["html"].encode())
    for code, page in (("de", de_embed), ("es", es_embed)):
        assert re.search(rf'<script defer src="/{code}/words\.js\?v=[0-9a-f]{{10}}"></script>', page["html"])
    for code, page in (("de", de_person), ("es", es_person)):
        html = page["html"]
        for key in ("Edit profile", "Pinned", "Follows"):
            assert f">{words[code][key]}<" in html and f">{key}<" not in html, key
        # Its models in the language; its words as its person wrote them.
        assert f'href="/{code}/m/DesignAbc1"' in html and 'href="/m/' not in html
        assert "I design castles and small mechanisms" in html
    assert words["de"]["Designer"] + " · 3 " + words["de"]["models"] in de_person["html"]
    # A set of the library: its facts and its description in the language.
    assert words["de"]["About it"] in de_set["html"] and ">About it<" not in de_set["html"]
    assert "Ein LDraw-Modell des LEGO® Sets 6080-1" in de_set["html"] and 'href="/de/library/set/6080-1"' in de_set["html"]
    assert "Un modèle LDraw du set LEGO® 6080-1" in fr_set["html"]
    # The embed in the language, opening the copy; and the snippet that
    # makes it names its frame in the language too.
    for code, page in (("de", de_embed), ("es", es_embed)):
        assert page["status"] == 200 and f'<html lang="{code}" data-embed>' in page["html"]
        assert f'href="{origin}/{code}/m/DesignAbc1"' in page["html"] and f'>{words[code]["View in 3D"]}<' in page["html"]
    title = words["de"]["A Brickworks model"]
    # The model's copy opens its designer's copy, More by too.
    assert 'href="/de/u/design-tester"' in de_model["html"] and 'href="/u/' not in de_model["html"]
    # What its Share gives is the model's one address, in no language
    # (sitewalk 12-10: a French member sent every reader to French): its
    # link, every place it posts to and the embed; whoever opens it reads it
    # in their own. Its canonical and alternates stay the copy's.
    sheet = re.search(r'<dialog class="share-sheet".*?</dialog>', de_model["html"], re.S).group(0)
    assert f'id="share-link" value="{origin}/m/DesignAbc1"' in sheet and "/de/" not in sheet
    assert "%2Fde%2F" not in sheet and f'href="mailto:?subject=' in sheet
    assert f'&lt;iframe src=&quot;{origin}/m/DesignAbc1/embed&quot;' in de_model["html"]
    assert f'<link rel="canonical" href="{origin}/de/m/DesignAbc1">' in de_model["html"]
    # The embed's one address names its copies, so web/theme.js opens the reader's.
    for code, page in (("de", de_embed), ("es", es_embed)):
        for lang, where in (("en", ""), ("de", "/de"), ("fr", "/fr"), ("es", "/es")):
            assert f'<link rel="alternate" hreflang="{lang}" href="{origin}{where}/m/DesignAbc1/embed">' in page["html"]
    assert f'title=&quot;{title}&quot;' in de_model["html"] and "title=&quot;A Brickworks model&quot;" not in de_model["html"]
    assert unknown["status"] == 404
    assert missing["status"] == 404 and '<html lang="de">' in missing["html"]
    assert '<html lang="en">' in english["html"] and 'href="/m/DesignAbc1"' in english["html"]
    assert f'<link rel="alternate" hreflang="de" href="{origin}/de/u/design-tester">' in english["html"]
