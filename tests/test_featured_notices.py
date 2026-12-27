"""Being seen is told (featuredtell, 2026-12-27; docs/APP_UX16.md F7, unit 8).

The gallery featured 27 models and named 4 weekly picks in 30 days, and no maker
was told. Now the job that features (api/_featured.js runFeatures, and the
owner's own pick in api/admin.js) tells the maker in their bell, once a model a
slot, never one of the house's own, never a model the gallery does not show; and
a telling that fails never fails the featuring. The SQL that keeps it
(supabase/featured_notices.sql) may only add, and replaces two bodies from
production's own, each with one thing more; tools/featured_notices_try.sql
proves it in a rolled-back dry run. These drive the real code with a database of
their own, as the SQL answers.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SQL = (ROOT / "supabase/featured_notices.sql").read_text()
REACH = (ROOT / "supabase/responses_reach.sql").read_text()
LATER = [line.split("\t") for line in (ROOT / "supabase/later.tsv").read_text().splitlines()
         if line.strip() and not line.startswith("#")]

pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="no node here")


def node(script: str) -> object:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


# The gallery's database as the SQL answers it: the lock, the kept choices,
# the signals, the owner's open pick, and featured_notice_make's rules (a model
# the gallery shows, not the house's, once a model a slot).
FAKE_DB = """
import * as F from "./api/_featured.js";
const MAKERS = { Kiln000001: "ada-builds", Mill000003: "bob-builds", Quay000002: "brickworks", Hall000005: "brickmanbill" };
export function fakeDb(signals, { chosen = null, missing = false } = {}) {
  const state = { lock: null, runs: [], kept: [], told: [], asked: [] };
  const db = async (path, { body } = {}) => {
    const name = path.replace(/^rpc\\//, "");
    if (name === "cron_begin") {
      const took = !state.lock;
      if (took) state.lock = body.holder;
      state.runs.push({ run: state.runs.length + 1, outcome: took ? null : "locked" });
      return { run: state.runs.length, locked: !took };
    }
    if (name === "cron_end") {
      const run = state.runs[body.run - 1];
      run.outcome = body.outcome; run.said = body.said;
      if (state.lock === body.holder) state.lock = null;
      return true;
    }
    if (name === "gallery_features_since") {
      return state.kept.filter((row) => row.slot === body.slot && row.day >= body.since)
        .sort((a, b) => b.day.localeCompare(a.day)).map(({ day, item, why }) => ({ day, item, why }));
    }
    if (name === "gallery_feature_signals") return signals;
    if (name === "gallery_feature_keep") {
      const there = state.kept.find((row) => row.slot === body.slot && row.day === body.day);
      if (there) return { ...there, made: false };
      const row = { slot: body.slot, day: body.day, item: body.item, why: body.why };
      state.kept.push(row);
      return { ...row, made: true };
    }
    if (name === "gallery_pick") return chosen ? { chosen: true, card: { id: chosen } } : { chosen: false, card: { id: "Mill000003" } };
    if (name === "featured_notice_make") {
      state.asked.push(body);
      if (missing) throw new Error("database POST rpc/featured_notice_make: 404");
      if (!MAKERS[body.p_model]) return { made: false, refused: "not_in_gallery" };
      if (body.p_house.includes(MAKERS[body.p_model])) return { made: false, refused: "house" };
      if (state.told.some((one) => one.p_model === body.p_model && one.p_slot === body.p_slot)) {
        return { made: false, refused: "told" };
      }
      state.told.push(body);
      return { made: true };
    }
    throw new Error(`no rpc ${name}`);
  };
  return { db, state };
}
"""

# The house's hall the best of the week: this week's pick, its maker never told;
# Ada's kiln today's featured model.
SIGNALS = [
    {"id": "Kiln000001", "likes": 9, "builds": 2, "comments": 1, "remixes": 0, "tested": False,
     "listed_at": "2026-10-20T00:00:00Z", "has_image": True},
    {"id": "Quay000002", "likes": 50, "builds": 50, "comments": 0, "remixes": 0, "tested": True,
     "listed_at": "2026-10-01T00:00:00Z", "has_image": True},
    {"id": "Mill000003", "likes": 1, "builds": 0, "comments": 0, "remixes": 0, "tested": False,
     "listed_at": "2026-09-01T00:00:00Z", "has_image": True},
]


def test_the_job_tells_a_person_once_and_the_house_never() -> None:
    said = node(FAKE_DB + f"""
const {{ db, state }} = fakeDb({json.dumps(SIGNALS)});
const sets = async () => [];
const first = await F.runFeatures({{ db, sets, now: new Date("2026-10-29T00:07:00Z"), holder: "test" }});
const second = await F.runFeatures({{ db, sets, now: new Date("2026-10-29T13:00:00Z"), holder: "test" }});
console.log(JSON.stringify({{ first, second, told: state.told, asked: state.asked, runs: state.runs }}));
""")
    first, second = said["first"], said["second"]
    assert first["pick"]["item"] == "Quay000002" and first["featured"]["item"] == "Kiln000001"
    # One notice, for Ada's kiln, as today's featured model; none for the house's hall.
    assert first["told"] == {"featured": {"made": True}, "pick": {"made": False, "refused": "house"}}
    assert [(one["p_model"], one["p_slot"], one["p_day"]) for one in said["told"]] == [("Kiln000001", "featured", "2026-10-29")]
    # The house's own handles go with every ask (api/_showcase.js SHOWCASE_HANDLES).
    assert all(sorted(one["p_house"]) == ["brickmanbill", "brickworks"] for one in said["asked"])
    # A second run of the day: nobody told again.
    assert second["outcome"] == "unchanged"
    assert second["told"] == {"featured": {"made": False, "refused": "told"}, "pick": {"made": False, "refused": "house"}}
    assert len(said["told"]) == 1
    # Written down with the run, for /admin's crons.
    assert said["runs"][0]["said"]["told"] == first["told"]


def test_the_pick_told_is_the_one_a_visitor_sees() -> None:
    # The owner chose Bob's mill: its maker is told it is the week's pick,
    # under the week's Monday, and the kept pick (the house's) is not.
    said = node(FAKE_DB + f"""
const {{ db, state }} = fakeDb({json.dumps(SIGNALS)}, {{ chosen: "Mill000003" }});
const run = await F.runFeatures({{ db, sets: async () => [], now: new Date("2026-10-29T00:07:00Z"), holder: "test" }});
console.log(JSON.stringify({{ run, told: state.told }}));
""")
    assert said["run"]["told"]["pick"] == {"made": True}
    assert ("Mill000003", "pick", "2026-10-26") in [(one["p_model"], one["p_slot"], one["p_day"]) for one in said["told"]]


def test_a_telling_that_fails_never_fails_the_featuring() -> None:
    # Before supabase/featured_notices.sql is applied the function is not
    # there (404): the gallery is featured as before, and nobody is told.
    said = node(FAKE_DB + f"""
const {{ db, state }} = fakeDb({json.dumps(SIGNALS)}, {{ missing: true }});
const run = await F.runFeatures({{ db, sets: async () => [], now: new Date("2026-10-29T00:07:00Z"), holder: "test" }});
const broken = await F.tellMaker(async () => {{ throw new Error("database POST rpc/featured_notice_make: 500"); }},
  "featured", "Kiln000001", "2026-10-29");
const none = await F.tellMaker(async () => {{ throw new Error("asked"); }}, "featured", undefined, "2026-10-29");
console.log(JSON.stringify({{ run, kept: state.kept.length, broken, none }}));
""")
    assert said["run"]["outcome"] == "done" and said["kept"] == 2
    assert said["run"]["told"] == {"featured": {"made": False, "refused": "missing"}, "pick": {"made": False, "refused": "missing"}}
    assert said["broken"] == {"made": False, "refused": "failed"}
    assert said["none"] == {"made": False, "refused": "none"}


def test_the_owners_pick_tells_its_maker() -> None:
    admin = (ROOT / "api/admin.js").read_text()
    pick = admin[admin.index("async function pick("):admin.index("export const PICK_NOTE_MOST")]
    # After the choice is made, never before (a refused pick tells nobody).
    assert pick.index("gallery_choose_pick") < pick.index('tellMaker(db, "pick", id, mondayOf(dayOf()))')
    assert "maker_told: maker.made" in pick


def test_what_it_says_in_each_language() -> None:
    said = node("""
import { noticeSaid, noticeGroups, kindOf, keptRows } from "./api/_notifications.js";
import { inLanguage, siteWords } from "./api/_directory.js";
const now = Date.parse("2026-12-27T10:00:00Z");
const rows = [
  { kind: "featured", at: "2026-12-27T00:07:00Z", on: "SamModel01", model: "SamModel01", name: "Harbour Tram", slot: "featured", day: "2026-12-27" },
  { kind: "featured", at: "2026-12-21T00:07:00Z", on: "SamModel01", model: "SamModel01", name: "Harbour Tram", slot: "pick", day: "2026-12-21" },
  { kind: "featured", at: "2026-12-26T00:07:00Z", on: "SamModel02", model: "SamModel02", name: "Corner Bakery", slot: "featured", day: "2026-12-26" },
  { kind: "featured", at: "2026-12-14T00:07:00Z", on: "SamModel02", model: "SamModel02", name: "Corner Bakery", slot: "pick", day: "2026-12-14" },
];
const lines = Object.fromEntries(["en", "de", "fr", "es"].map((lang) =>
  [lang, inLanguage(lang, siteWords(lang), () => rows.map((row) => noticeSaid(row, "https://x", now).line))]));
const said = noticeSaid(rows[0], "https://x", now);
const page = noticeGroups({ rows, models: { SamModel01: { name: "Harbour Tram", has_image: true } }, seen_at: null, read_at: null },
  "https://x", now);
console.log(JSON.stringify({ lines, said, kind: kindOf("featured"),
  off: keptRows(rows, { here: ["comment"], muted: [], done: {} }).length,
  on: keptRows(rows, { here: ["achievement"], muted: [], done: {} }).length,
  groups: page.groups.map((one) => ({ key: one.key, model: one.model, name: one.name, picture: Boolean(one.picture),
    rows: one.rows.length })), unread: page.unread }));
""")
    # The model is the title wherever it is told (its group, a push, the
    # day's email), so the line says what happened, as it is when read.
    assert said["lines"]["en"] == ["Featured on Brickworks today", "This week's pick on Brickworks",
                                   "Featured on Brickworks yesterday", "The pick of the week of 14 December"]
    assert said["lines"]["de"] == ["Auf Brickworks heute als Tagestipp vorgestellt", "Tipp der Woche auf Brickworks",
                                   "Auf Brickworks gestern als Tagestipp vorgestellt", "Tipp der Woche vom 14. Dezember"]
    assert said["lines"]["fr"] == ["À la une de Brickworks aujourd’hui", "Le choix de la semaine sur Brickworks",
                                   "À la une de Brickworks hier", "Le choix de la semaine du 14 décembre"]
    assert said["lines"]["es"] == ["Destacado en Brickworks hoy", "La selección de esta semana en Brickworks",
                                   "Destacado en Brickworks ayer", "La selección de la semana del 14 de diciembre"]
    # Its page, nobody named, and no words of anybody's.
    assert said["said"]["link"] == "https://x/m/SamModel01" and said["said"]["who"] is None and said["said"]["said"] == ""
    # Chosen as a level reached is: off with that box, on with it.
    assert said["kind"] == "achievement" and said["off"] == 0 and said["on"] == 4
    # Under its model, with its picture, unread until the group is opened.
    assert [(one["key"], one["rows"]) for one in said["groups"]] == [("SamModel01", 2), ("SamModel02", 2)]
    assert said["groups"][0]["picture"] and said["unread"] == 4


def test_the_file_only_adds_and_replaces_two_bodies_from_production() -> None:
    code = "\n".join(line.split("--", 1)[0] for line in SQL.splitlines()).lower()
    assert not re.search(r"\b(drop|truncate|delete\s+from|rename|alter\s+table\s+\S+\s+(drop|alter))\b", code)
    assert re.findall(r"create or replace function public\.([a-z_]+)\(", code) == [
        "featured_notice_make", "notification_kind", "notification_rows"]
    # The table and the function are the server's alone.
    assert "revoke all on public.featured_notices from public, anon, authenticated, service_role;" in SQL
    assert "grant execute on function public.featured_notice_make(text, text, date, text[]) to service_role;" in SQL
    assert "primary key (model, slot)" in SQL
    # notification_rows is responses_reach.sql's (production's, read 12-27) with the featured rows last.
    def rows_body(text: str) -> str:
        start = text.index("CREATE OR REPLACE FUNCTION public.notification_rows(")
        return text[start:text.index("$function$;", start)]
    flat = lambda text: re.sub(r"\s+", " ", re.sub(r"--[^\n]*", "", text)).strip()
    mine = rows_body(SQL)
    added = mine.index("    union all\n    -- A model of the viewer's that the gallery featured")
    assert flat(mine[:added]) == flat(rows_body(REACH))
    assert "public.featured_notices n" in mine[added:] and "join mine m on m.id = n.model" in mine[added:]
    assert "when 'featured' then 'achievement'" in SQL
    # Applying an earlier file alone again is refused (tools/apply_sql.mjs).
    guarded = {(earlier, name) for earlier, name, later, _ in LATER if later == "featured_notices.sql"}
    assert ("responses_reach.sql", "notification_rows") in guarded and ("notification_prefs.sql", "notification_kind") in guarded


def test_the_site_and_the_stand_in_say_it() -> None:
    view = (ROOT / "web/notice-view.js").read_text()
    assert '"result", "achievement", "challenge_won", "featured"].includes(one.kind) ? "award"' in view
    page = (ROOT / "web/notifications.js").read_text()
    assert 'achievements: ["achievement", "featured"]' in page
    # The stand-in answers as the API does (noticeGroups): the bakery's week's
    # pick, read with the bakery, for every flow; the tram featured today, new
    # and first, only for the flow that asks (featured_flow.mjs).
    said = node("""
import * as stand from "./tools/web/design_stand_in.mjs";
const ask = (op, state) => stand.apiAnswer({ url: new URL(`${stand.ORIGIN}/api/people?op=${op}`), method: "GET",
  state: { signedIn: true, ...state } }).json;
const lines = (page) => page.groups.flatMap((one) => one.rows.filter((row) => row.kind === "featured")
  .map((row) => [one.key, row.line, row.unread]));
console.log(JSON.stringify({ plain: lines(ask("notifications", {})), today: lines(ask("notifications", { featured_today: true })),
  first: ask("notifications", { featured_today: true }).groups[0].key,
  counts: [ask("feed_count", {}).notifications, ask("feed_count", { featured_today: true }).notifications] }));
""")
    assert said["plain"] == [["SamModel02", "The pick of the week of 5 October", False]]
    assert said["today"][0] == ["SamModel01", "Featured on Brickworks today", True]
    assert said["first"] == "SamModel01" and said["counts"][1] == said["counts"][0] + 1
    # Every word it says is in German, French and Spanish.
    for code in ("de", "fr", "es"):
        words = json.loads((ROOT / f"web/_lang/{code}.json").read_text())
        flat = {key: value for part in words.values() if isinstance(part, dict) for key, value in part.items()}
        for key in ("Featured on Brickworks {day}", "This week's pick on Brickworks", "The pick of the week of {day}",
                    "Levels you reach, and your models featured"):
            assert key in flat and flat[key] != key and ("{day}" in flat[key]) == ("{day}" in key), (code, key)
