"""site_check's sitemap pass never sets off a burst of the site's draws.

A page the CDN answers STALE is drawn again after its answer, so the pass's
eight readers, flying through kept copies, set off as many draws as they
met: 51 in one second on 2026-12-22 (rel-m520's live run), and the live
database answered nothing for 15-27 s (bench/results/dbload-2026-12-22).
The pass itself is run here, cut from tools/web/site_check.mjs, against a
stand-in site whose model pages answer STALE.
"""
from __future__ import annotations

import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

HARNESS = r"""
import { readFileSync } from "node:fs";
const source = readFileSync("tools/web/site_check.mjs", "utf8");
const from = source.indexOf("const STALE_GAP_MS");
const to = source.indexOf("if (stales)");
if (from < 0 || to < from) throw new Error("the sitemap pass's pacing is not in site_check.mjs");
const SITE = "https://brickworks.diy";
// 14 model pages kept stale among 26 the CDN holds fresh.
const listed = Array.from({ length: 40 }, (_, n) => `${SITE}/${n % 3 === 0 && n < 42 ? "m" : "library/set"}/${n}`);
const answered = [];
const fail = (text) => answered.push({ fail: text });
const get = async (path) => {
  await new Promise((done) => setTimeout(done, 5));
  const stale = path.startsWith("/m/");
  if (stale) answered.push({ at: Date.now() });
  return { status: 200, headers: new Headers({ "x-vercel-cache": stale ? "STALE" : "HIT" }), body: "" };
};
const pass = new Function("listed", "get", "fail", "SITE",
  `return (async () => { ${source.slice(from, to)}; return stales; })();`);
const stales = await pass(listed, get, fail, SITE);
const times = answered.filter((one) => one.at).map((one) => one.at);
console.log(JSON.stringify({ stales, fails: answered.filter((one) => one.fail).length, times }));
"""


def test_stale_answers_take_their_turn_four_a_second() -> None:
    done = subprocess.run(["node", "--input-type=module", "-e", HARNESS], cwd=ROOT, check=True, capture_output=True,
                          text=True, timeout=60)
    got = json.loads(done.stdout)
    assert got["stales"] == 14 and got["fails"] == 0, got
    times = sorted(got["times"])
    # Eight readers may each meet one at once; past those, four a second.
    for n, at in enumerate(times, start=1):
        assert n <= 9 + 4 * (at - times[0]) / 1000, (n, at - times[0], [t - times[0] for t in times])
    # Without the pacing all fourteen came within a few milliseconds.
    assert times[-1] - times[0] >= 1200, times
