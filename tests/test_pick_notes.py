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
