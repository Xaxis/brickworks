"""A month with no entries is never an empty box (challengedoor, 2026-12-27; web/card.js challengeDoor,
web/home-feed.js challengePostHtml): its picture is its cover, else the week its plan runs beside, else the
open week's template, marked A start with Start with {week} over it, else the site's empty state. Enter stays.
"""
from __future__ import annotations

import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

SCRIPT = """
import { challengeDoor } from "./web/card.js";
import { challengePostHtml, compose } from "./web/home-feed.js";
const month = { id: 109, title: "Winter village", brief: "A village in the snow.", state: "open", starts_on: "2026-12-01",
  ends_on: "2026-12-31", groups: [{ way: "hand", entries: [] }] };
const moves = { ...month, id: 110, title: "It moves", starts_on: "2027-01-01", ends_on: "2027-01-31",
  beside: { id: 935, title: "Wheels", state: "open", said: {} } };
const rooftop = { id: 934, title: "Rooftop at midnight", start: "/app?copy=MgJTRoRjUZ", ends_on: "2027-01-03" };
const wheels = { id: 935, title: "Wheels", start: "/app?copy=WheelsTp01", ends_on: "2027-01-10",
  words: { de: { title: "Räder" } } };
const entry = { id: "EntryOne01", name: "A cottage", thumb: "/m/EntryOne01.webp?v=1" };
const given = (c, week) => ({ newest: { models: [] }, top: { models: [] }, challenge: { challenge: c, prompt_now: week } });
const out = {
  week: challengePostHtml(month, [], rooftop),
  linked: challengePostHtml(moves, [], wheels),
  cover: challengePostHtml({ ...month, cover: { id: "CoverMod01", name: "The square", picture: "/m/CoverMod01.png" } }, [], rooftop),
  testWeek: challengePostHtml(month, [], { ...rooftop, test: true }),
  noTemplate: challengePostHtml(month, [], { ...rooftop, start: null }),
  upcoming: challengePostHtml({ ...month, state: "upcoming" }, [], rooftop),
  entered: challengePostHtml(month, [entry], rooftop),
  bad: challengePostHtml(month, [], { ...rooftop, start: "javascript:alert(1)" }),
  doorLinked: challengeDoor(moves, wheels),
  doorNone: challengeDoor(month, null),
  composed: compose(given(month, rooftop)).find((one) => one.kind === "challenge")?.week?.id ?? null,
  testShown: compose(given({ ...month, test: true }, null)).some((one) => one.kind === "challenge"),
  testAsked: compose(given({ ...month, test: true }, null), { tests: true }).some((one) => one.kind === "challenge"),
};
globalThis.brickworksLang = { code: "de", app: () => "de" };
out.de = challengeDoor(moves, wheels).start;
console.log(JSON.stringify(out));
"""


def said() -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", SCRIPT], cwd=ROOT, capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_open_weeks_template_is_the_way_in():
    got = said()
    week = got["week"]
    assert '<ul class="post-entries start" data-n="1" data-door="week" aria-label="A start">' in week
    assert '<img src="/m/MgJTRoRjUZ.png"' in week and '<span class="pill new entries-mark">A start</span>' in week
    # Start into the studio as every studio link of the site is (crawlcut): the copy in data-app.
    # Secondary (cta ghost): the home's screen has one yellow, its own Start building or Share a build (rel-m540).
    assert 'class="cta ghost small entries-start" href="/app" rel="nofollow" data-app="/app?copy=MgJTRoRjUZ" id="challenge-start" data-press="challenge_start"' in week
    assert "<span>Start with Rooftop at midnight</span>" in week
    assert 'id="challenge-go" data-press="challenge_enter">Enter the challenge</a>' in week, "Enter stays, secondary"
    assert "entries show here" not in week and "post-entries none" not in week


def test_the_week_its_plan_links_is_said_so():
    got = said()
    assert 'data-door="linked"' in got["linked"] and "<span>Start with Wheels</span>" in got["linked"]
    assert got["doorLinked"]["linked"] is True and got["doorLinked"]["template"] == "WheelsTp01"
    assert got["doorNone"] is None
    assert got["de"] == "/app?copy=WheelsTp01&lang=de", "Start opens the copy in the page's language"


def test_a_cover_comes_first_and_has_no_start():
    cover = said()["cover"]
    assert '<ul class="post-entries" data-n="1" aria-label="Cover"><li><a href="/m/CoverMod01" data-press="challenge_cover">' in cover
    assert 'src="/m/CoverMod01.png"' in cover and "challenge-start" not in cover


def test_nothing_to_start_from_is_the_plain_empty_state():
    got = said()
    for case in ("testWeek", "noTemplate", "upcoming", "bad"):
        assert '<div class="post-entries none">' in got[case], case
        assert "Build one in the studio and enter it: entries show here." in got[case], case
        assert "challenge-start" not in got[case] and "javascript:" not in got[case], case


def test_entries_are_the_picture_once_there_are_any():
    entered = said()["entered"]
    assert '<ul class="post-entries" data-n="1" aria-label="Entries"><li><a href="/m/EntryOne01">' in entered
    assert "challenge-start" not in entered and "A start" not in entered


def test_the_feed_carries_the_week_and_a_test_month_only_where_asked():
    got = said()
    assert got["composed"] == 934
    assert got["testShown"] is False and got["testAsked"] is True
