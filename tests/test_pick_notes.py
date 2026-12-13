"""The week's pick with the owner's note (oneroom, 2026-12-13; supabase/pick_notes.sql).

community1's item 4: recognition by a person, with a reason, works with one entrant. The owner picks a model for
the week in /admin › Challenges with two sentences why; the note shows on the pick's card (the gallery's front, the
home's post), on its page and on its maker's profile; a pick with no note, or the rule's pick, says only its why line.
These drive the real web/card.js, web/home-feed.js and api/admin.js, and read the SQL file as text.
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


def node(script: str) -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_note_is_said_on_the_card_and_the_home_post_only_for_the_owners_pick() -> None:
    said = node("""
import { pickNoteHtml, pickParts } from "./web/card.js";
import { buildPostHtml } from "./web/home-feed.js";
const model = { id: "DesignAbc1", name: "Riverside Watchtower", thumb: "/m/DesignAbc1.webp?v=1", listed_at: "2026-12-01T00:00:00Z" };
const note = "Its stair is hinge plates. <b>Build it</b> once.";
console.log(JSON.stringify({
  quote: pickNoteHtml(note), none: pickNoteHtml(""), blank: pickNoteHtml("   "),
  chosen: pickParts({ chosen: true, note, model, week: {} }).under,
  rule: pickParts({ chosen: false, note, model, week: {} }).under,
  post: buildPostHtml(model, { pick: true, note }), plain: buildPostHtml(model, { pick: false, note }),
}));
""")
    assert "data-pick-note" in said["quote"] and "&lt;b&gt;Build it&lt;/b&gt;" in said["quote"] and "<b>" not in said["quote"]
    assert said["none"] == "" and said["blank"] == ""
    assert "Its stair is hinge plates." in said["chosen"] and "Chosen by Brickworks" in said["chosen"]
    assert "data-pick-note" not in said["rule"], "the rule's pick says only its why line"
    assert "data-pick-note" in said["post"] and "data-pick-note" not in said["plain"]


def test_a_note_is_two_sentences_at_most_400_characters() -> None:
    said = node("""
process.env.SUPABASE_URL ||= "https://stub.supabase.test";
process.env.SUPABASE_SERVICE_ROLE_KEY ||= "stub";
const { pickNote, PICK_NOTE_MOST } = await import("./api/admin.js");
console.log(JSON.stringify({ most: PICK_NOTE_MOST, kept: pickNote("  Two   sentences.\\nWhy. "), none: pickNote(undefined),
  long: pickNote("x".repeat(401)), edge: pickNote("x".repeat(400)).length }));
""")
    assert said["most"] == 400 and said["kept"] == "Two sentences. Why." and said["none"] == ""
    assert said["long"] is False and said["edge"] == 400


def test_the_sql_only_adds() -> None:
    """Additive: a new table and three new functions, none another file defines (a replaced function would have to
    start from production's body)."""
    text = (ROOT / "supabase/pick_notes.sql").read_text(encoding="utf-8")
    assert not re.search(r"\b(drop|truncate|delete\s+from|alter\s+table\s+\S+\s+drop)\b", text, re.I)
    made = set(re.findall(r"create or replace function public\.(\w+)", text))
    assert made == {"gallery_pick_note_set", "gallery_pick_note_now", "gallery_pick_note_of"}
    for other in (ROOT / "supabase").glob("*.sql"):
        if other.name == "pick_notes.sql":
            continue
        body = other.read_text(encoding="utf-8")
        for name in made:
            assert f"function public.{name}" not in body, f"{other.name} defines {name} too"
    assert "create table if not exists public.gallery_pick_notes" in text and "char_length(note) between 1 and 400" in text


def test_the_overview_asks_for_the_weeks_pick_from_three_days_before_it_ends_until_one_is_chosen() -> None:
    """uxaudit13 #10: the weekly heartbeat hung on the owner remembering the pick on Friday. From three days before the
    quick build open now ends, through its last day, Needs you now says how many entries wait, until a choice is made
    after the week began; one chosen the week before does not count."""
    said = node("""
const { pickDue } = await import("./api/_console.js");
const at = (s) => Date.parse(s);
const week = { title: "Tiny workshop", starts_on: "2026-12-07", ends_on: "2026-12-13", people: 3 };
console.log(JSON.stringify({
  wed: pickDue(week, [], at("2026-12-09T23:59:00Z")), thu: pickDue(week, [], at("2026-12-10T00:00:00Z")),
  sun: pickDue(week, null, at("2026-12-13T23:00:00Z")), mon: pickDue(week, [], at("2026-12-14T00:00:00Z")),
  chosen: pickDue(week, [{ chosen_at: "2026-12-11T09:00:00Z" }], at("2026-12-12T00:00:00Z")),
  before: pickDue(week, [{ chosen_at: "2026-12-05T09:00:00Z" }], at("2026-12-12T00:00:00Z")),
  none: pickDue(null, [], at("2026-12-12T00:00:00Z")), empty: pickDue({ ...week, people: 0 }, [], at("2026-12-12T00:00:00Z")) }));
""")
    due = {"title": "Tiny workshop", "ends_on": "2026-12-13", "entries": 3}
    assert said["wed"] is None and said["mon"] is None and said["none"] is None and said["chosen"] is None
    assert said["thu"] == due and said["sun"] == due and said["before"] == due
    # With no entries yet it still asks: any model in the gallery can be the pick.
    assert said["empty"] == {**due, "entries": 0}


def test_the_desk_says_a_first_model_that_is_a_house_in_the_village() -> None:
    """uxaudit13 #10: Firsts listed a village house as a "first model", with nothing saying it is a house on a plot."""
    said = node("""
const { housesMarked } = await import("./api/_console_firsts.js");
const firsts = [{ kind: "model", model: "House00001", place: "/m/House00001" }, { kind: "model", model: "Other00001", place: "/m/Other00001" },
  { kind: "comment", model: "House00001", place: "/m/House00001#comment-1" }];
const houses = [{ model: "House00001", plot: 4, test: false }, { model: "Other00001", plot: 9, test: true }];
console.log(JSON.stringify({ live: housesMarked(firsts, houses, false), tests: housesMarked(firsts, houses, true), none: housesMarked(firsts, null, false) }));
""")
    assert said["live"][0]["house"] == 4 and said["live"][0]["place"] == "/village?house=4"
    assert "house" not in said["live"][1] and "house" not in said["live"][2]
    assert said["tests"][1]["house"] == 9 and said["tests"][1]["place"] == "/village?house=9&tests=1" and "house" not in said["tests"][0]
    assert all("house" not in one for one in said["none"])
