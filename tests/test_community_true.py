"""What a stranger and a new member see says what is true (uxaudit16 #4, #6, #7, #8).

On 12-19 every listed model was the owner's or the house account's (LDraw's copies of LEGO® sets), 5 people had made
a profile and none had listed a model, and the village had one house, Brickworks' own. The home said "Every first
build becomes a house in the Brickworks village" beside that street, its follow lists named the house as a builder,
its first screen named no person, and a new profile offered its first public act as a sentence of directions.

These drive the real code under node: api/_follows.js designersFrom (the home's Builders to follow, /feed's
Designers to follow, First steps), api/_village.js founderNext (the number founder_claim gives next), web/home-feed.js
villageSaid, newestByPerson, personLineHtml and buildPostHtml, tools/web/home_shelf.mjs filled on the pages as they
are, and web/profile.html's first-act card.
"""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="needs node")

CHECK = r"""
import { readFileSync } from "node:fs";
const f = await import("./web/home-feed.js");
const { designersFrom } = await import("./api/_follows.js");
const { founderNext } = await import("./api/_village.js");
const { filled } = await import("./tools/web/home_shelf.mjs");
const m = (id, handle, extra = {}) => ({ id, name: `Model ${id}`, by: handle ? { handle, name: handle === "brickworks" ? "Brickworks" : `Name ${handle}` } : null,
  thumb: `/m/${id}.webp?v=1`, listed_at: "2026-12-14T10:00:00Z", ...extra });
const newest = { models: [m("House00001", "brickworks"), m("Anon000001", ""), m("Gate000001", "bill", { gate: "listed" }), m("Bill000001", "bill"), m("Ann0000001", "ann")] };
const out = {};
out.designers = designersFrom([{ id: "House00001", by: { handle: "brickworks", name: "Brickworks" }, builds: 90 },
  { id: "Bill000001", by: { handle: "bill", name: "Bill" }, builds: 1 }]).map((one) => one.handle);
out.next = [founderNext([]), founderNext([{ no: 3 }, { no: 7 }]), founderNext([{ no: 99 }]), founderNext([{ no: 100 }])];
out.village = {
  open: f.villageSaid({ count: 0, next: 2, founders: 0, founder_next: 1 }),
  many: f.villageSaid({ count: 3, next: 5, founders: 100, founder_next: null }),
  before: f.villageSaid({ count: 0, houses: [], founders: 0 }),
};
out.person = f.newestByPerson(newest)?.id || null;
out.nobody = f.newestByPerson({ models: [m("House00001", "brickworks"), m("Anon000001", "")] });
out.line = f.personLineHtml(f.newestByPerson(newest));
out.noLine = f.personLineHtml(null);
out.ldraw = f.buildPostHtml(m("House00002", "brickworks", { modelled_by: { name: "Willy Tschager", page: "https://library.ldraw.org/omr/sets/1" } }));
out.own = f.buildPostHtml(m("Bill000001", "bill"));
const village = { count: 0, next: 2, founders: 0, founder_next: 1, houses: [] };
const person = f.newestByPerson(newest);
out.en = filled(readFileSync("web/index.html", "utf8"), "", [], new Map(), null, { person, village });
out.de = filled(readFileSync("web/de/index.html", "utf8"), "de", [], new Map(), null, { person, village });
out.bare = filled(readFileSync("web/index.html", "utf8"), "", [], new Map(), null, { person: null, village: { count: 0, houses: [] } });
console.log(JSON.stringify(out));
"""


def run() -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", CHECK], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_house_is_no_builder_to_follow():
    assert run()["designers"] == ["bill"]


def test_the_next_founding_number_is_the_one_founder_claim_gives():
    # One past the highest given (an account that goes leaves its number unused), none past 100.
    assert run()["next"] == [1, 8, 100, None]


def test_the_village_row_says_the_next_plot_and_the_founding_number_open():
    said = run()["village"]
    assert said["open"] == ("Build a house in two minutes and it takes the next plot in the village: plot no. 2 is waiting. "
                            "Founding builder no. 1 is still open.")
    assert said["many"] == "3 builders have a house in the Brickworks village: plot no. 5 is waiting for yours."
    # An answer that names no next plot (a deployment before this one): the page's own words stay.
    assert said["before"] == ""


def test_the_first_screens_person_is_a_builders_newest_never_the_houses():
    out = run()
    # Not the house's, not one with no page, not one of the house's builds the showcase gate only listed.
    assert out["person"] == "Bill000001"
    assert out["nobody"] is None
    assert 'href="/u/bill">Name bill</a> shared <a href="/m/Bill000001">Model Bill000001</a>' in out["line"]
    assert '<img src="/m/Bill000001.webp?v=1"' in out["line"] and "14 Dec" in out["line"]
    assert out["noLine"] == ""


def test_a_copy_of_an_ldraw_set_is_said_as_one():
    out = run()
    assert "shared a model from the LDraw library" in out["ldraw"] and "shared a build" not in out["ldraw"]
    assert "shared a build" in out["own"]


def test_the_deploy_writes_the_person_and_the_numbers_into_each_home():
    out = run()
    assert '<!--person--><p class="home-person" id="home-person" data-model="Bill000001">' in out["en"]
    # Marked numbered: web/landing.js says the numbers again as they are now only on such a row.
    assert ('<span data-village-said="numbered">Build a house in two minutes and it takes the next plot in the village: plot no. 2 is waiting. '
            "Founding builder no. 1 is still open.</span>") in out["en"]
    assert '<a class="who" href="/de/u/bill">Name bill</a> hat <a href="/de/m/Bill000001">Model Bill000001</a> geteilt' in out["de"]
    assert "Grundstück Nr. 2 wartet. Gründungsmitglied Nr. 1 ist noch frei.</span>" in out["de"]
    # Nothing known: no person, and the page's own words, which name no number.
    assert "<!--person--><!--/person-->" in out["bare"]
    assert "<span data-village-said>Build a house in two minutes and it takes the next plot in the village.</span>" in out["bare"]
    assert "Every first build becomes a house" not in out["bare"]


def test_a_new_profile_offers_its_first_public_act():
    page = (ROOT / "web/profile.html").read_text(encoding="utf-8")
    card = page.split('id="first-act"', 1)[1].split("</section>", 1)[0]
    assert 'href="/app?share"' in card and 'href="/app?tour"' in card and "Put your first model where builders see it" in card
    empty = page.split('id="no-models"', 1)[1].split("</div>", 1)[0]
    assert 'href="/app?share"' in empty and 'href="/app?tour"' in empty
    script = (ROOT / "web/profile.js").read_text(encoding="utf-8")
    assert "Founding builder no. {n} is still open" in script and "drawFirstAct();" in script
