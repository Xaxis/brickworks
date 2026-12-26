"""The Brickworks village (api/_village.js, supabase/village.sql, founders.sql).

Every first build is a house on the next plot of one shared village: the
plots are laid out in rows along a road, a house stands in the middle of its
plot's baseplate with its own ground left out, a house wider or taller than
its plot is refused with why, the village's file credits every house, and the
picture rings the house asked for. The first 100 to make something public are
founding builders: the profile says so first among its awards.
"""
from __future__ import annotations

import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

HOUSE = "\n".join([
    "0 FILE my-first-house.ldr", "0 My first house", "1 2 0 4 0 1 0 0 0 1 0 0 0 1 3811.dat",
    "1 15 0 -20 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 15 0 -20 40 1 0 0 0 1 0 0 0 1 3001.dat",
    "1 4 -10 -44 10 1 0 0 0 1 0 0 0 1 3039.dat", ""])


def run(script: str) -> dict:
    return json.loads(subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, check=True,
                                     capture_output=True, text=True).stdout)


def test_a_house_stands_on_its_plot_and_the_file_credits_it() -> None:
    out = run(f"""
const v = await import("./api/_village.js");
const {{ placedOf }} = await import("./api/_parts.js");
const text = {json.dumps(HOUSE)};
const box = v.houseBox(placedOf(text));
const houses = [1, 2, 6].map((plot) => ({{ plot, model: `House0000${{plot}}`, name: "My first house", by: plot === 2 ? null : "Ann", text, box }}));
const made = v.villageText(houses);
console.log(JSON.stringify({{ box, trouble: v.houseTrouble(box), at: [1, 5, 6].map(v.plotAt), plots: made.plots,
  lines: made.text.split("\\n"), ground: v.isGround("3811"), brick: v.isGround("3001") }}));
""")
    # The baseplate the studio laid under it is not the house: two bricks and a slope.
    assert out["ground"] is True and out["brick"] is False
    box = out["box"]
    assert out["trouble"] is None
    # Rows of five along x, the next row behind the first with the road between.
    assert out["at"] == [{"x": 0, "z": 0}, {"x": 1280, "z": 0}, {"x": 0, "z": 480}]
    lines = out["lines"]
    # Each plot its 16 x 16 baseplate and its road in front; each house a sub-model, its ground left out.
    assert sum(1 for line in lines if line.endswith(" 3867.dat")) == 3
    assert sum(1 for line in lines if line.endswith(" 92438.dat")) == 3
    assert not any(line.endswith("3811.dat") for line in lines)
    assert "0 House no. 2: My first house by a builder, https://brickworks.diy/m/House00002" in lines
    assert "0 House no. 1: My first house by Ann, https://brickworks.diy/m/House00001" in lines
    # Its middle on its plot's, its foot on the plate's top (y 0): the box is
    # x -40..40, z -20..60 and its foot at y 4, so it moves (0, -4, -20).
    assert box == {"x0": -40, "x1": 40, "y0": -48, "y1": 4, "z0": -20, "z1": 60}
    placed = [line for line in lines if line.startswith("1 16 ")]
    assert len(placed) == 3 and placed[0].split()[2:5] == ["0", "-4", "-20"] and placed[1].split()[2:5] == ["320", "-4", "-20"]
    assert out["plots"][2] == {"plot": 6, "x": 0, "z": 480, "top": -52, "across": 80, "deep": 80}


def test_a_house_over_its_plot_is_refused_with_why() -> None:
    out = run("""
const v = await import("./api/_village.js");
console.log(JSON.stringify({
  wide: v.houseTrouble({ x0: 0, x1: 400, y0: -24, y1: 0, z0: 0, z1: 40 }),
  tall: v.houseTrouble({ x0: 0, x1: 40, y0: -600, y1: 0, z0: 0, z1: 40 }),
  fits: v.houseTrouble({ x0: 0, x1: 280, y0: -480, y1: 0, z0: 0, z1: 280 }),
  none: v.houseTrouble(null) }));
""")
    assert out["wide"] == "Your house is 20 studs across, and a plot takes 14: make it smaller to put it in the village."
    assert out["tall"] == "Your house is 25 bricks tall, and a plot takes 20: make it lower to put it in the village."
    assert out["fits"] is None and "build your house first" in out["none"]


def test_the_picture_rings_the_house_asked_for() -> None:
    out = run("""
const v = await import("./api/_village.js");
const width = 200, height = 100;
const picture = { width, height, data: new Uint8ClampedArray(width * height * 4).fill(128) };
v.ring(picture, { x0: 60, x1: 140, y0: 30, y1: 70 });
const at = (x, y) => Array.from(picture.data.slice((y * width + x) * 4, (y * width + x) * 4 + 3));
// The ring's yellow on its edge, the middle and the corners untouched.
console.log(JSON.stringify({ edge: at(100, Math.round(50 - 20 * 1.18)), middle: at(100, 50), corner: at(2, 2) }));
""")
    assert out["edge"] == [255, 207, 26] and out["middle"] == [128, 128, 128] and out["corner"] == [128, 128, 128]


def test_the_pages_picture_leaves_its_ground_to_the_theme() -> None:
    """uxaudit14 #10 (12-16): the village's picture was a bright box on the dark page, its light ground drawn in. Asked
    ?ground=none (the page's own), it is drawn with no ground: what no part covers is clear, the ring and the waiting
    plot's dashes are drawn whole over it, and its PNG keeps its alpha. A chat's card asks without, and gets the
    ground, opaque."""
    out = run("""
const f = await import("./api/_flatlay.js");
const v = await import("./api/_village.js");
const clear = f.drawModel([], {}, { width: 200, height: 100, clear: true });
const ground = f.drawModel([], {}, { width: 200, height: 100 });
v.ring(clear, { x0: 60, x1: 140, y0: 30, y1: 70 });
const px = (p, x, y) => Array.from(p.data.slice((y * 200 + x) * 4, (y * 200 + x) * 4 + 4));
const kind = (p) => f.pngOf(p)[25];
console.log(JSON.stringify({ corner: px(clear, 2, 2), edge: px(clear, 100, Math.round(50 - 20 * 1.18)), groundCorner: px(ground, 2, 0),
  kinds: [kind(clear), kind(ground)] }));
""")
    assert out["corner"] == [0, 0, 0, 0]
    assert out["edge"] == [255, 207, 26, 255]
    assert out["groundCorner"] == [237, 239, 244, 255]
    # PNG colour types: 6 is RGBA, 2 is RGB.
    assert out["kinds"] == [6, 2]


def test_the_street_is_drawn_with_nobody_yet_and_its_next_plot_waits() -> None:
    # villageseed: never an empty room. A row of plots with no house, the next one waiting.
    out = run(f"""
const v = await import("./api/_village.js");
const {{ placedOf }} = await import("./api/_parts.js");
const text = {json.dumps(HOUSE)};
const box = v.houseBox(placedOf(text));
const empty = v.villageText([], "https://brickworks.diy", undefined, {{ through: v.streetEnd(1) }});
const one = v.villageText([{{ plot: 1, model: "House00001", name: "The first house", by: "Brickworks", text, box }}],
  "https://brickworks.diy", undefined, {{ through: v.streetEnd(2) }});
const width = 200, height = 100;
const picture = {{ width, height, data: new Uint8ClampedArray(width * height * 4).fill(40) }};
v.markOut(picture, [[40, 50], [100, 20], [160, 50], [100, 80]]);
let white = 0;
for (let k = 0; k < picture.data.length; k += 4) if (picture.data[k] === 255) white += 1;
const at = (x, y) => Array.from(picture.data.slice((y * width + x) * 4, (y * width + x) * 4 + 3));
const page = (houses, next) => v.villageMainHtml({{ houses, founders: {{ count: 0, wall: [] }}, next }});
const house = {{ plot: 1, model: "House00001", name: "The first house", by: "Brickworks", handle: "brickworks", at: "2026-12-13T00:00:00Z" }};
const person = {{ plot: 2, model: "House00002", name: "My first house", by: "Ann", handle: "ann", at: "2026-12-14T00:00:00Z" }};
console.log(JSON.stringify({{ ends: [1, 2, 5, 6, 12].map(v.streetEnd), emptyLines: empty.text.split("\\n"), emptyWaiting: empty.waiting,
  oneWaiting: one.waiting.map((w) => w.plot), onePlots: one.plots.map((p) => p.plot), white, middle: at(100, 50),
  houses: [house, person].map(v.isHouses), nobody: page([], 1), housesOnly: page([house], 2), withAnn: page([house, person], 3) }}));
""")
    # A row long while it is short, and always through the next plot.
    assert out["ends"] == [5, 5, 5, 6, 12]
    lines = out["emptyLines"]
    assert sum(1 for line in lines if line.endswith(" 3867.dat")) == 5 and sum(1 for line in lines if line.endswith(" 92438.dat")) == 5
    assert [w["plot"] for w in out["emptyWaiting"]] == [1, 2, 3, 4, 5] and out["emptyWaiting"][1] == {"plot": 2, "x": 320, "z": 0}
    assert out["oneWaiting"] == [2, 3, 4, 5] and out["onePlots"] == [1]
    # The waiting plot is marked out by a dashed white line, its middle untouched.
    assert 60 < out["white"] < 400 and out["middle"] == [40, 40, 40]
    assert out["houses"] == [True, False]
    # The page with nobody: the street's picture, never none, and the first plot waiting.
    nobody = out["nobody"]
    assert '<img src="/village.png?ground=none"' in nobody and "Plot no. 1 is waiting for your house." in nobody
    assert '<p class="village-waiting" data-plot="1">' in nobody
    assert 'href="/app?tour">Build your house</a>' in nobody and 'class="houses"' not in nobody
    # The house's own on plot 1: no builder counted, plot 2 waiting; with Ann, one builder.
    assert "Brickworks built the first house" in out["housesOnly"] and "Plot no. 2 is waiting" in out["housesOnly"]
    assert "moved in so far" not in out["housesOnly"]
    assert "One builder has moved in so far" in out["withAnn"] and "Plot no. 3 is waiting" in out["withAnn"]


def test_a_house_tried_on_the_next_plot_stands_there_and_is_laid_over_the_street() -> None:
    """villagedoor (docs/APP_UX16.md F3): signed out, Put it in the village showed a door and nothing of the plot.
    op=village_try draws the street with the person's house standing on the next free plot, marked out round it:
    the house laid as villageText lays a placed one, its own ground left out and no plot of its own drawn twice, and
    drawn over the street so the ground's dashes never cross it. Too much to draw, or nothing sent, is refused before
    the database is asked."""
    out = run(f"""
const v = await import("./api/_village.js");
const text = {json.dumps(HOUSE)};
const tried = v.triedHouse(3, text);
const own = v.standingOn(tried);
const frame = v.triedGround(own.at);
const width = 4, height = 1;
const under = {{ width, height, data: new Uint8Array([10, 10, 10, 255, 10, 10, 10, 255, 10, 10, 10, 255, 10, 10, 10, 255]) }};
const over = {{ width, height, data: new Uint8Array([200, 0, 0, 255, 200, 0, 0, 0, 0, 200, 0, 128, 0, 0, 0, 0]) }};
v.laidOver(under, over);
const answer = (resolve) => {{ const r = {{ code: 0, body: null, headers: {{}}, setHeader(k, val) {{ this.headers[k] = val; return this; }},
  status(c) {{ this.code = c; return this; }}, json(b) {{ this.body = b; resolve(this); return this; }} }}; return r; }};
const ask = (body) => new Promise((resolve) => v.villageTry({{ body, query: {{}} }}, answer(resolve), {{}}));
const none = await ask({{}});
const huge = await ask({{ model: "0 x\\n".repeat(v.TRY_MOST_TEXT) }});
const many = await ask({{ model: Array.from({{ length: v.TRY_MOST_PARTS + 1 }}, (_, k) => `1 15 ${{k * 20}} -24 0 1 0 0 0 1 0 0 0 1 3001.dat`).join("\\n") }});
console.log(JSON.stringify({{ plot: tried.plot, box: tried.box, at: own.at, parts: own.placed.map((one) => one.part).sort(), frame,
  laid: Array.from(under.data), none: [none.code, none.headers["Cache-Control"]], huge: [huge.code, huge.body.refused],
  many: [many.code, many.body.refused] }}));
""")
    assert out["plot"] == 3 and out["box"] == {"x0": -40, "x1": 40, "y0": -48, "y1": 4, "z0": -20, "z1": 60}
    # On plot 3's middle (x 640), its foot on the plate: the two bricks and the slope, no baseplate, no road.
    assert out["at"] == {"plot": 3, "x": 640, "z": 0, "top": -52, "across": 80, "deep": 80}
    assert out["parts"] == ["3001", "3001", "3039"]
    # Its ground marked out round its footprint, two studs of the plot round it, at the studs' tops.
    assert out["frame"] == {"x0": 560, "x1": 720, "y0": -4, "y1": -4, "z0": -80, "z1": 80}
    # The house's pixels over the street's, as much as each covers; where it is clear, the street.
    assert out["laid"][:4] == [200, 0, 0, 255] and out["laid"][4:8] == [10, 10, 10, 255]
    assert out["laid"][8:12] == [5, 105, 5, 255] and out["laid"][12:] == [10, 10, 10, 255]
    assert out["none"] == [400, "no-store"]
    assert out["huge"] == [413, "too_much"] and out["many"] == [413, "too_much"]


def test_trying_a_house_on_a_plot_is_limited_kept_and_drawn_near_the_plot() -> None:
    """The lead, 12-26 (the owner's cost rule): op=village_try asks no session and draws about a second of the
    server's time, so a script could run up the bill. One address may have 10 drawn an hour, everyone together 300
    (may_act counts both, its own first); over either, 429 with words, and nothing is read or drawn. The same house
    asked again within two minutes is answered from what was drawn, nothing drawn or counted. And only the street near
    the plot is drawn, however long the village grows."""
    out = run(f"""
const v = await import("./api/_village.js");
const text = {json.dumps(HOUSE)};
// may_act as supabase/moderation.sql has it: under both limits, counted and true.
const counts = new Map();
const mayAct = async (actor, act, limits) => {{
  const k = `${{actor}}|${{act}}`;
  const now = (counts.get(k) || 0);
  if (now >= limits.per_hour || now >= limits.per_day) return false;
  counts.set(k, now + 1);
  return true;
}};
let read = 0, drawn = 0;
const housesOf = async () => {{ read += 1; return {{ houses: [], next: 3 }}; }};
const deps = (address, limits) => ({{ origin: "https://example.test", getFile: async () => null, storeRoot: () => "https://store.test/",
  storeBytes: async () => Buffer.from("lbm"), paletteOf: () => ({{}}), jpegOf: () => Buffer.from("jpeg"),
  drawModel: (placed, palette, {{ width, height }}) => {{ drawn += 1; return {{ width, height, data: new Uint8Array(width * height * 4) }}; }},
  address, mayAct, housesOf, limits }});
const answer = (resolve) => {{ const r = {{ code: 0, body: null, headers: {{}}, setHeader(k, val) {{ this.headers[k] = val; return this; }},
  status(c) {{ this.code = c; return this; }}, json(b) {{ this.body = b; resolve(this); return this; }} }}; return r; }};
const ask = (body, address, limits) => new Promise((resolve) => v.villageTry({{ body, query: {{}} }}, answer(resolve), deps(address, limits)));
const one = (k) => text.replace("My first house", `House ${{k}}`);
// One address: ten drawn, the eleventh refused, nothing read or drawn for it.
const codes = [];
for (let k = 0; k < 10; k += 1) codes.push((await ask({{ model: one(k) }}, "addr-a")).code);
const before = {{ read, drawn }};
const eleventh = await ask({{ model: one(10) }}, "addr-a");
const afterRefused = {{ read, drawn }};
// The same house again: what was drawn, nothing read, drawn or counted.
const countedBefore = counts.get("village_try:all|village_try_all");
const again = await ask({{ model: one(3) }}, "addr-a");
const afterAgain = {{ read, drawn }};
const countedAfter = counts.get("village_try:all|village_try_all");
// Everyone's limit: with three for all, the fourth address is refused though its own limit is untouched.
counts.clear();
const small = {{ address: v.TRY_PER_ADDRESS, all: {{ per_hour: 3, per_day: 3 }} }};
const all = [];
for (const a of ["b", "c", "d", "e"]) all.push((await ask({{ model: one(`all-${{a}}`) }}, a, small)).code);
const fourth = await ask({{ model: one("all-f") }}, "f", small);
// Near the plot only: a part three plots off along the row, or two rows behind, is not drawn.
const at = v.plotAt(3);
const placed = [[at.x, at.z], [at.x + 3 * v.PLOT, at.z], [at.x + 3 * v.PLOT + 20, at.z], [at.x, at.z + 2 * (v.PLOT + v.ROAD) + 20]]
  .map(([x, z]) => ({{ m: [x, 0, z, 1, 0, 0, 0, 1, 0, 0, 0, 1] }}));
console.log(JSON.stringify({{ codes, before, eleventh: [eleventh.code, eleventh.body.refused, eleventh.body.error], afterRefused,
  again: [again.code, again.body.kept, again.body.plot], afterAgain, countedBefore,
  countedAfter, all, fourth: [fourth.code, fourth.body.refused],
  near: v.nearTried(placed, at).length, limits: [v.TRY_PER_ADDRESS, v.TRY_ALL] }}));
""")
    assert out["limits"] == [{"per_hour": 10, "per_day": 30}, {"per_hour": 300, "per_day": 1500}]
    assert out["codes"] == [200] * 10 and out["before"] == {"read": 10, "drawn": 20}
    assert out["eleventh"][:2] == [429, "address"] and "Sign in" in out["eleventh"][2]
    assert out["afterRefused"] == out["before"]
    assert out["again"] == [200, True, 3] and out["afterAgain"] == out["before"]
    assert out["countedBefore"] == 10 and out["countedAfter"] == 10
    assert out["all"] == [200, 200, 200, 429] and out["fourth"] == [429, "all"]
    assert out["near"] == 2


def test_a_copy_of_the_village_opens_the_guide_at_the_app_in_its_language() -> None:
    # uxaudit13 #2: /de/village's Build your house went to /de/app?tour, a 404
    # live: the deploy routes /app alone (tools/deploy.sh), in every language.
    out = run("""
const v = await import("./api/_village.js");
const house = { plot: 1, model: "House00001", name: "The first house", by: "Brickworks", handle: "brickworks", at: "2026-12-13T00:00:00Z" };
console.log(JSON.stringify(Object.fromEntries(["en", "de", "fr", "es"].flatMap((lang) => [[lang, v.villageMainHtml({ houses: [], founders: { count: 0, wall: [] }, lang })],
  [`${lang}-house`, v.villageMainHtml({ houses: [house], founders: { count: 0, wall: [] }, lang, next: 2 })]]))));
""")
    import re
    for key, page in out.items():
        lang = key.split("-")[0]
        apps = re.findall(r'href="([^"]*/app\b[^"]*)"', page)
        want = "/app?tour" if lang == "en" else f"/app?lang={lang}&amp;tour"
        # The waiting plot's link, the button and the picture: all three the guide, at /app.
        assert len(apps) == 3 and set(apps) == {want}, (key, apps)
        assert f'"/{lang}/app' not in page


def test_every_page_the_server_makes_with_the_header_shows_who_is_signed_in() -> None:
    # uxaudit13 #8: the village drew the site's header without web/follow.js,
    # which turns its Sign in into the person, so a member just signed in was
    # asked to sign in again; the build-along steps and a minifigure's page too.
    import re
    for path in sorted((ROOT / "api").glob("*.js")):
        text = path.read_text(encoding="utf-8")
        if re.search(r"\$\{(?:chrome\.)?header\}", text):
            assert '<script src="/follow.js" type="module"></script>' in text, f"{path.name} draws the header without follow.js"


def test_a_founding_builder_is_said_first_on_the_profile() -> None:
    out = run("""
const { achievementsOf } = await import("./api/people.js");
const { founderChipHtml } = await import("./api/_village.js");
console.log(JSON.stringify({ with: achievementsOf({ about: { models: 1 }, earned: null, built: [], wins: [], levels: [], founder: 7 }),
  without: achievementsOf({ about: { models: 1 }, earned: null, built: [], wins: [], levels: [], founder: null }),
  chip: founderChipHtml(7), none: founderChipHtml(null) }));
""")
    assert out["with"][0]["id"] == "founder" and out["with"][0]["name"] == "Founding builder · no. 7"
    assert out["with"][0]["said"] == "One of the first 100 builders to make something public on Brickworks"
    assert all(one["id"] != "founder" for one in out["without"])
    assert ">Founding builder · no. 7</span>" in out["chip"] and out["none"] == ""


def test_the_sql_only_adds() -> None:
    for name in ("village", "founders"):
        sql = (ROOT / f"supabase/{name}.sql").read_text().lower()
        for word in ("drop ", "alter table public.shared_models", "delete from", "truncate"):
            assert word not in sql, f"{name}.sql: {word}"
        assert "enable row level security" in sql and "revoke all on" in sql
