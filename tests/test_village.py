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
