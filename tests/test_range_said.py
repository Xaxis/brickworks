"""A date range reads the same from the server and the browser (rangefix, 2026-12-29; web/card.js rangeSaid).

Node's ICU writes thin spaces (U+2009) round a range's dash and Chromium's writes plain ones, so the days the
server drew (api/_challenge_page.js) grew wider when the page's script (web/challenge.js) said them again: the
German week of 28 December to 3 January wrapped, and the bar under it moved (rel-m547's challengedrawn). Every
formatRange of the site's goes through rangeSaid, which says a range one way whatever the ICU wrote.
tools/web/challenge_drawn_check.mjs drives it in a browser."""

from __future__ import annotations

import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

NODE = "28. Dezember 2026\u2009\u2013\u20093. Januar 2027"


def node(script: str) -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_every_icus_shape_is_one_string() -> None:
    got = node(r"""
import { rangeSaid } from "./web/card.js";
// A format that writes [words] for the range asked, as an ICU would.
const as = (words) => ({ formatRange: (from, to) => (from === 1 && to === 2 ? words : `asked ${from} to ${to}`) });
const shapes = {
  node: "28. Dezember 2026\u2009\u2013\u20093. Januar 2027",
  chromium: "28. Dezember 2026 \u2013 3. Januar 2027",
  noBreak: "28. Dezember 2026\u00a0\u2013\u00a03. Januar 2027",
  narrow: "28. Dezember 2026\u202f\u2013\u202f3. Januar 2027",
  doubled: "28. Dezember 2026  \u2013 \u2009 3. Januar 2027",
};
const out = Object.fromEntries(Object.entries(shapes).map(([name, words]) => [name, rangeSaid(as(words), 1, 2)]));
out.tight = rangeSaid(as("1.\u201331. Dezember 2026"), 1, 2);
out.oneSide = rangeSaid(as("1 \u201331 December"), 1, 2);
out.real = rangeSaid(new Intl.DateTimeFormat("de", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" }),
  Date.parse("2026-12-28T00:00:00Z"), Date.parse("2027-01-03T00:00:00Z"));
console.log(JSON.stringify(out));
""")
    # Node's shape and Chromium's (and any other run of spaces) say one string: a thin space each side.
    for name in ("node", "chromium", "noBreak", "narrow", "doubled", "real"):
        assert got[name] == NODE, (name, got[name])
    # Only the spaces beside the dash: the words keep their own.
    assert got["node"].startswith("28. Dezember 2026\u2009") and got["node"].count(" ") == 4
    # A range with no space round its dash keeps none; a space on one side stays on that side.
    assert got["tight"] == "1.\u201331. Dezember 2026"
    assert got["oneSide"] == "1\u2009\u201331 December"


# The server's drawn page and the home's feed under an ICU shaped as Node's or as Chromium's: Chromium's
# writes U+0020 where Node's writes U+2009 round a range's dash, and nothing else differs
# (bench/results/rangefix-2026-12-29/icu_shapes_before.log, the check's Chromium 153 beside Node 24).
DRAWN = r"""
import { readFileSync } from "node:fs";
if (globalThis.SHAPE === "chromium") {
  const own = Intl.DateTimeFormat.prototype.formatRange;
  Intl.DateTimeFormat.prototype.formatRange = function (from, to) { return own.call(this, from, to).replace(/\u2009/g, " "); };
}
globalThis.brickworksLang = { code: "de", say: (words) => words };
const { drawnChallenge } = await import("./api/_challenge_page.js");
const { daysOf } = await import("./web/home-feed.js");
const week = { id: 934, kind: "prompt", title: "Rooftop at midnight", brief: "A rooftop at night.", state: "open",
  starts_on: "2026-12-28", ends_on: "2027-01-03", test: false, entries: [], makers: 0, template: null, start: null };
const drawn = drawnChallenge(readFileSync("web/challenge.html", "utf8"), { prompt: week },
  { origin: "https://b.test", now: Date.parse("2026-12-29T12:00:00Z") });
const days = /<[^>]*\bid="days"[^>]*>([^<]*)</.exec(drawn)?.[1] ?? null;
console.log(JSON.stringify({ days, week: daysOf("2026-12-28", "2027-01-03"), month: daysOf("2026-12-01", "2026-12-31") }));
"""


def test_the_server_and_the_browser_say_the_same_days() -> None:
    as_node = node("globalThis.SHAPE = 'node';" + DRAWN)
    as_chromium = node("globalThis.SHAPE = 'chromium';" + DRAWN)
    # The German week of 28 December to 3 January, as the server draws it, whichever ICU drew it.
    assert as_node["days"] == as_chromium["days"], (as_node["days"], as_chromium["days"])
    assert as_node["days"].startswith(NODE + " \u00b7 "), as_node["days"]
    # The home's feed says a range the same way (its years too, across one), and a month in German keeps its dash tight.
    assert as_node["week"] == as_chromium["week"] == NODE
    assert as_node["month"] == as_chromium["month"] == "1.\u201331. Dezember"


def test_every_date_range_goes_through_range_said() -> None:
    # A new caller of formatRange would bring the two shapes back: the site's code calls it only in rangeSaid.
    callers = []
    for folder in ("api", "web"):
        for path in sorted((ROOT / folder).rglob("*")):
            if path.suffix in {".js", ".mjs", ".html"} and not path.name.endswith(".min.js") and path.is_file():
                text = path.read_text(encoding="utf-8", errors="replace")
                callers += [f"{path.relative_to(ROOT)}:{n}" for n, line in enumerate(text.splitlines(), 1)
                            if re.search(r"\.formatRange\(", line)]
    assert [one.split(":")[0] for one in callers] == ["web/card.js"], callers
