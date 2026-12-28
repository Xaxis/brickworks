"""The home page's first screen as the deploy writes it (homefeed, 2026-11-23).

tools/web/home_shelf.mjs writes the feed's first posts into web/index.html's
copy at the deploy (web/home-feed.js draws each), from the live answers or
from web/_home.json. These drive its real decide() and filled() on the pages
as they are in this checkout: a deploy that could read nothing, today's
answers, Talk once talk.sql is applied, a language's copy, a test challenge
and words typed to break the page.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent

pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="no node here")


def written(given: dict, code: str = "") -> tuple[list[dict], str]:
    """What home_shelf decides from [given] (its answers by name), and the page it writes in [code]'s language."""
    script = f"""
import {{ readFileSync }} from "node:fs";
import {{ decide, filled }} from "./tools/web/home_shelf.mjs";
const page = readFileSync("web/{code + '/' if code else ''}index.html", "utf8");
const items = decide({json.dumps(given)});
console.log(JSON.stringify({{ items: items.map((one) => ({{ kind: one.kind, id: one.model?.id || one.thread?.id || null, pick: one.pick === true }})),
  page: filled(page, {json.dumps(code)}, items, new Map()) }}));
"""
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    out = json.loads(done.stdout.strip().splitlines()[-1])
    return out["items"], out["page"]


def asks() -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e",
                           'import { ASKS } from "./tools/web/home_shelf.mjs"; console.log(JSON.stringify(ASKS));'],
                          cwd=ROOT, capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def kept() -> dict:
    """The answers web/_home.json keeps, by the names decide() takes."""
    answers = json.loads((ROOT / "web/_home.json").read_text(encoding="utf-8"))["answers"]
    return {name: answers.get(path) for name, path in asks().items()}


def feed(page: str) -> str:
    inside = re.search(r"<!--feed-->(.*?)<!--/feed-->", page, re.S)
    assert inside, "the page has its feed's markers"
    return inside.group(1)


TALK = {"ready": True, "threads": [
    {"id": 7, "board": "show", "title": "My lighthouse, with a light that turns", "said": "Twelve steps of it.",
     "path": "/talk/t/7/my-lighthouse", "at": "2026-11-22T10:00:00Z", "replies": 2,
     "by": {"handle": "ann-builds", "name": "Ann"},
     "reply": {"by": {"handle": "bea-bricks", "name": "Bea"}, "said": "The gears are lovely.", "at": "2026-11-22T11:00:00Z"}},
    {"id": 8, "board": "help", "title": "</script><b>bold</b>", "said": "", "path": "javascript:alert(1)",
     "at": "2026-11-22T09:00:00Z", "replies": 0, "by": {"handle": "cy-cyrus", "name": "Cy"}, "reply": None},
], "talking": []}


def test_nothing_read_keeps_the_skeletons():
    items, page = written({})
    assert items == []
    # Four: a row of the widest grid (four columns from 1560 px), the fourth
    # hidden below that, so no row is short while the feed comes (loadingux).
    assert feed(page).count('class="post skeleton"') == 4
    assert 'data-stream="skeleton"' in page and 'data-stream="served"' not in page


def test_todays_answers_lead_with_the_newest_real_build_and_the_challenge_third():
    given = kept()
    items, page = written(given)
    assert len(items) == 6
    # A builder's own newest first, the house's month-old seeds below it
    # (sitewalk4, 2026-11-30: the first card was the house's pick of 10-24).
    real = [one for one in given["newest"]["models"] if one["by"]["handle"] != "brickworks"]
    assert real, "web/_home.json keeps a builder's own build"
    assert items[0] == {"kind": "build", "id": real[0]["id"], "pick": False}
    # The snapshot's pick is the house's cactus of 10-24, which the showcase
    # gate FAILs (docs/showcase/GATE.txt): never called the week's pick, as
    # the server's shelves hold it (gatefix). rel-m373's preview baked live's
    # held pick as Week's pick while its own gallery had none (m373held).
    pick = given["shelves"]["pick"]["model"]["id"]
    assert not any(one["pick"] for one in items), "a pick the gate holds is never the week's pick"
    # A pick that may lead (a builder's own) heads the house's own.
    mine = {**given, "shelves": {**given["shelves"], "pick": {**given["shelves"]["pick"],
            "model": {**given["shelves"]["pick"]["model"], "by": {"handle": "ann-builds", "name": "Ann"}}}}}
    led, _ = written(mine)
    seeds = [one["id"] for one in led if one["kind"] == "build" and one["id"] not in {m["id"] for m in real}]
    assert seeds and seeds[0] == pick, "the week's pick heads the house's own"
    assert {"kind": "build", "id": pick, "pick": True} in led
    assert items[2]["kind"] == "challenge"
    assert [one["kind"] for one in items].count("try") == 1
    posts = feed(page)
    assert 'data-stream="served"' in page and "skeleton" not in posts
    # Only the first picture is asked for at once: four drawn into the
    # first frame put a laptop's first paint back (landing, 2026-11-22).
    assert len(re.findall(r'loading="eager"', posts)) == 1
    assert 'loading="eager" fetchpriority="high"' in re.search(r"<article.*?</article>", posts, re.S).group(0)
    # Each build's post carries the studio's verbs, and links a crawler follows.
    builds = [one["id"] for one in items if one["kind"] == "build"]
    assert len(builds) >= 3
    for model in builds:
        post = re.search(rf'<article class="post build" data-kind="build" data-id="{model}".*?</article>', posts, re.S).group(0)
        # The way into the studio every model's card has (card.js goLink), in
        # the row with like, comments and More: Build it where it has steps,
        # else Open in the studio; the copy of your own in More (Remix).
        # The studio's: its one address to a crawler, the whole one in data-app (crawlcut).
        assert f'data-app="/app?copy={model}"' in post and f'href="/m/{model}#parts"' in post, model
        assert not re.search(r'href="/app\?(?!lang=[a-z]{2}")', post), model
        go = re.search(r'<span class="post-go">(<a [^>]*>)[^<]*</a><details', post)
        assert go and re.search(rf'data-app="/app\?view={model}&amp;build"[^>]*data-verb="build"|data-app="/app\?copy={model}"[^>]*data-verb="open"',
                                go.group(1)), (model, "Build it or Open in the studio, beside More")
        assert '<p class="go">' not in post, (model, "one row of controls")
        assert f'<a href="/m/{model}" data-press="post_title">' in post
        assert re.search(r'class="made" href="/docs/[a-z-]+" data-made="', post), "how it was made, to its docs"
        assert f'data-like="{model}"' in post and f'data-say="{model}"' in post and 'data-follow="' in post
    # The challenge keeps the ids web/landing.js says its days left in.
    for one in ("challenge-when", "challenge-left", "challenge-h", "challenge-brief", "challenge-days", "challenge-go"):
        assert f'id="{one}"' in posts, one
    # Each id once.
    ids = re.findall(r'\sid="([^"]+)"', page)
    assert len(ids) == len(set(ids)), [one for one in ids if ids.count(one) > 1]


def test_many_builders_lead_and_the_pick_stays_on_the_first_page():
    """Six builders' own of this week and the house's seeds: four of theirs lead, newest first,
    then the week's pick, then their other two, then the house's; New is still by date alone."""
    script = """
import { compose } from "./web/home-feed.js";
const m = (id, handle, day) => ({ id, name: id, by: { handle, name: handle }, listed_at: `2026-11-${day}T10:00:00Z`, thumb: "x" });
const real = [29, 28, 27, 26, 25, 24].map((day, i) => m(`Real${i}AbCde`, `builder${i}`, day));
const seeds = [m("SeedNewAbC", "brickworks", 30), m("SeedOldAbC", "brickworks", "01")];
const pick = m("SeedPickAb", "brickworks", "02");
const given = { newest: { models: [seeds[0], ...real, seeds[1]] }, top: { models: [pick, seeds[1]] }, shelves: { pick: { model: pick } } };
const ids = (tab) => compose(given, { tab }).filter((one) => one.kind === "build").map((one) => one.model.id + (one.pick ? "*" : ""));
console.log(JSON.stringify({ foryou: ids("foryou"), placed: compose(given, { tab: "foryou" }).findIndex((one) => one.pick), newTab: ids("new") }));
"""
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr[-2000:]
    said = json.loads(done.stdout.strip().splitlines()[-1])
    assert said["foryou"][:8] == ["Real0AbCde", "Real1AbCde", "Real2AbCde", "Real3AbCde", "SeedPickAb*", "Real4AbCde", "Real5AbCde", "SeedNewAbC"]
    assert said["placed"] < 12, "the pick in the first page (web/landing.js PAGE)"
    assert said["newTab"][0] == "SeedNewAbC", "New is the newest, whoever shared it"


def test_talk_once_applied_is_in_the_first_screen_with_its_latest_reply():
    given = {**kept(), "talk": TALK}
    items, page = written(given)
    assert [one["kind"] for one in items][:6].count("talk") == 1
    posts = feed(page)
    post = re.search(r'<article class="post talk[^"]*" data-kind="talk" data-thread="7".*?</article>', posts, re.S).group(0)
    assert '<a href="/talk/t/7/my-lighthouse" data-press="thread_title">My lighthouse, with a light that turns</a>' in post
    # The latest reply as a said line, its writer a link to them; Reply
    # opens the composer in the post, the thread's box its address.
    assert "The gears are lovely." in post and '<a class="who" href="/u/bea-bricks">Bea</a>' in post
    assert 'href="/talk/t/7/my-lighthouse#reply" data-reply-thread="7"' in post


def test_text_posts_carry_something_to_look_at():
    """uxaudit7 #9: the challenge, a thread and Builders to follow were blank boxes the height of a
    build's. A thread shows the picture talk_latest gives it and never its title twice; a thread
    with none is marked bare, its first words a tile in the picture's box (samecards: every post
    one box); each builder shows one model of theirs the feed was given; a challenge with no
    entries says so in the site's empty state, in the picture's box."""
    script = """
import { compose, talkPostHtml, peoplePostHtml, challengePostHtml } from "./web/home-feed.js";
const by = { handle: "brickmanbill", name: "BrickManBill" };
const thread = { id: 152, board: "help", by, title: "How should I build this?", said: "How should I build this?",
  path: "/talk/t/152/how-should-i-build-this", picture: "/m/2nnLwPoVtQ.webp?v=mwz2912o" };
const model = { id: "oEnn3DevTk", name: "Foxglove", by, thumb: "https://x/m/oEnn3DevTk.webp?v=abc", listed_at: "2026-12-09T00:00:00Z" };
const given = { newest: { models: [model] }, top: { models: [] }, latest: { designers: [
  { ...by, models: [{ id: "Nope000000", name: "Gone" }, { id: "oEnn3DevTk", name: "Foxglove" }] },
  { handle: "brickworks", name: "Brickworks", models: [{ id: "Other00000", name: "Unknown" }] }] } };
const people = compose(given).find((one) => one.kind === "people");
console.log(JSON.stringify({
  pictured: talkPostHtml(thread), bad: talkPostHtml({ ...thread, picture: "javascript:alert(1)" }),
  other: talkPostHtml({ ...thread, id: 9, title: "What next?", said: "Tell us.", picture: "" }),
  people: peoplePostHtml(people.designers), names: peoplePostHtml([by]),
  none: challengePostHtml({ title: "Winter village", starts_on: "2026-12-01", ends_on: "2026-12-31" }, []),
}));
"""
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr[-2000:]
    said = json.loads(done.stdout.strip().splitlines()[-1])
    assert '<article class="post talk" data-kind="talk"' in said["pictured"]
    assert '<div class="post-pic"><a class="pic" href="/talk/t/152/how-should-i-build-this"' in said["pictured"]
    assert '<img src="/m/2nnLwPoVtQ.webp?v=mwz2912o"' in said["pictured"]
    assert "post-text" not in said["pictured"], "the title said once, not again as its first words"
    assert "javascript:" not in said["bad"] and 'class="post talk bare"' in said["bad"] and "<img" not in said["bad"]
    assert '<div class="post-pic post-tile" data-board="help"><a class="pic" href="/talk/t/152/how-should-i-build-this"' in said["bad"]
    assert '<p class="said-none">Be the first to reply</p>' in said["pictured"], "no reply yet: the way in, on its one line"
    assert '<p class="post-text">Tell us.</p>' in said["other"] and 'class="post talk bare"' in said["other"]
    assert '<a class="people-pic" href="/m/oEnn3DevTk"' in said["people"] and 'src="/m/oEnn3DevTk.webp?v=abc"' in said["people"]
    assert said["people"].count("<li>") == 2 and 'people-pic none' in said["people"], "a builder with no model known keeps a row"
    assert 'class="post-people" data-n="1">' in said["names"] and "people-pic" not in said["names"], "none known: the rows alone"
    assert '<div class="post-pic entries-pic"><div class="post-entries none"><span class="state-pic">' in said["none"]
    assert '<div class="post-pic people-media"><ul class="post-people pictured" data-n="2">' in said["people"]
    assert "Build one in the studio and enter it: entries show here." in said["none"]
    assert "No entries" not in said["none"] and "first" not in said["none"], "what to do, never that nobody did (oneroom)"


def test_words_typed_never_become_the_page():
    given = {**kept(), "talk": {**TALK, "threads": [TALK["threads"][1]]}}
    top = given["top"]["models"]
    given["top"] = {"models": [{**top[0], "name": '<img src=x onerror="alert(1)">', "by": {"handle": "x-y", "name": "</h3><script>"}}, *top[1:]]}
    given["shelves"] = {**given["shelves"], "pick": None}
    _, page = written(given)
    posts = feed(page)
    assert "<img src=x" not in posts and "<script>" not in posts and "</script><b>" not in posts
    assert "&lt;img src=x onerror=&quot;alert(1)&quot;&gt;" in posts
    # A thread's address from the answer that is not a thread's: its own made from its number.
    assert "javascript:" not in posts


def test_the_german_copy_says_it_in_german():
    _, page = written(kept(), "de")
    posts = feed(page)
    # Each build's way into the studio (Build it where it has steps, as
    # every one kept has) and More's.
    assert ">Bauen</a>" in posts and "Remixen" in posts and ">Teile</a>" in posts
    assert 'href="/de/m/' in posts
    # The studio is the same address in every language.
    assert 'data-app="/app?copy=' in posts


def test_a_test_challenge_is_never_written():
    given = kept()
    test = {"title": "Checks only", "state": "open", "test": True, "starts_on": "2026-11-01", "ends_on": "2026-11-30"}
    given["shelves"] = {**given["shelves"], "challenge": test}
    given["challenge"] = {"ready": True, "challenge": test}
    items, page = written(given)
    assert "challenge" not in [one["kind"] for one in items] and "Checks only" not in page


def test_an_open_challenge_is_written_with_its_days_in_french():
    given = kept()
    c = {"title": "Microscale", "brief": "Small & mighty.", "state": "open", "test": False,
         "starts_on": "2026-11-01", "ends_on": "2026-11-30", "groups": []}
    given["challenge"] = {"ready": True, "challenge": c}
    _, page = written(given, "fr")
    assert '<h3 class="post-title" id="challenge-h" lang="en">Microscale</h3>' in page
    assert '<span id="challenge-brief" lang="en">Small &amp; mighty.</span>' in page
    assert '<span class="note" id="challenge-days">1–30 novembre</span>' in page


def test_the_week_s_quick_build_is_at_the_front():
    """oneroom (community1's item 4): this week's quick build is written into the home's first screen, in the row it
    shares with the village, its example's picture marked, Start a copy of its template; people's entries counted once
    there are any, never "0"; a test week, or none, leaves the row empty (it then takes no room)."""
    week = {"id": 41, "title": "Tiny workshop", "brief": "A workshop on an 8x8 plate.", "ends_on": "2026-12-13",
            "start": "/app?copy=Templ8x8ab", "page": "/challenge?id=41", "entries": 1, "people": 0,
            "shown": [{"id": "Exampl8x8a", "name": "Toymaker's bench", "picture": "/m/Exampl8x8a.webp?v=abc", "example": True}]}
    script = f"""
import {{ readFileSync }} from "node:fs";
import {{ filled }} from "./tools/web/home_shelf.mjs";
const page = readFileSync("web/index.html", "utf8");
const week = {json.dumps(week)};
console.log(JSON.stringify({{ led: filled(page, "", [], new Map(), week), test: filled(page, "", [], new Map(), {{ ...week, test: true }}),
  none: filled(page, "", [], new Map(), null), some: filled(page, "", [], new Map(), {{ ...week, people: 3 }}),
  de: filled(readFileSync("web/de/index.html", "utf8"), "de", [], new Map(), week) }}));
"""
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    said = json.loads(done.stdout.strip().splitlines()[-1])
    row = re.search(r'<div class="home-now" id="home-now"><!--week-->(.*?)<!--/week-->', said["led"], re.S)
    assert row and 'id="home-week"' in row.group(1), "the row is on the first screen, in the band"
    # Secondary (cta ghost): the first screen's one yellow is the home's own Open the studio (rel-m540).
    assert '<a class="cta ghost small" href="/app?copy=Templ8x8ab" id="home-week-start" data-press="week_start">Start</a>' in row.group(1)
    assert 'src="/m/Exampl8x8a.webp?v=abc"' in row.group(1) and ">Example</span>" in row.group(1)
    assert ">Tiny workshop</a>" in row.group(1) and "until 13 December" in row.group(1)
    assert ">0" not in row.group(1) and "No entries" not in row.group(1) and ">See it</a>" in row.group(1)
    assert ">3 entries</a>" in said["some"]
    for k in ("test", "none"):
        assert "<!--week--><!--/week-->" in said[k], k
    assert 'id="home-week"' in said["de"]
    # Start opens the studio in the copy's language (uxaudit13 #9: /de's Loslegen opened it in English).
    assert 'href="/app?copy=Templ8x8ab&amp;lang=de" id="home-week-start" data-press="week_start">' in said["de"]


def test_a_week_with_no_entry_yet_shows_its_template():
    """uxaudit14 #6 (12-16): with no entry yet, the row showed a grey medal where the box goes, and an empty-looking
    week reads as a dead one. Whenever Start names a template, the row has a picture: the template's own, marked
    "Template", leading to the week's page; with no template either, the placeholder."""
    week = {"id": 42, "title": "What's in the box", "brief": "Build what comes out of it.", "ends_on": "2026-12-20",
            "start": "/app?copy=Nb6JdLoXYx", "page": "/challenge?id=42", "entries": 0, "people": 0, "shown": []}
    script = f"""
import {{ readFileSync }} from "node:fs";
import {{ filled }} from "./tools/web/home_shelf.mjs";
const week = {json.dumps(week)};
console.log(JSON.stringify({{ en: filled(readFileSync("web/index.html", "utf8"), "", [], new Map(), week),
  de: filled(readFileSync("web/de/index.html", "utf8"), "de", [], new Map(), week),
  bare: filled(readFileSync("web/index.html", "utf8"), "", [], new Map(), {{ ...week, start: "" }}) }}));
"""
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    said = json.loads(done.stdout.strip().splitlines()[-1])
    rows = {k: re.search(r"<!--week-->(.*?)<!--/week-->", v, re.S).group(1) for k, v in said.items()}
    assert '<a class="now-pic" href="/challenge?id=42" tabindex="-1" aria-hidden="true" data-template>' in rows["en"]
    assert '<img src="/m/Nb6JdLoXYx.png"' in rows["en"] and '<span class="pill new">Template</span>' in rows["en"]
    assert "now-pic none" not in rows["en"]
    de = json.loads((ROOT / "web/de/words.json").read_text(encoding="utf-8"))["Template"]
    assert '<img src="/m/Nb6JdLoXYx.png"' in rows["de"] and f'<span class="pill new">{de}</span>' in rows["de"]
    assert 'href="/de/challenge?id=42"' in rows["de"]
    assert "now-pic none" in rows["bare"] and "<img" not in rows["bare"]
