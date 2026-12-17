"""The home's feed shows the builders, not one builder's newest (uxaudit14 #4).

Live on 12-16, a stranger's first screen showed three of three posts by one maker, and the studio's New in the
gallery five of five: newest first put one maker's latest in every place, though 15 makers had 80 models in the
gallery. web/home-feed.js oneEachFirst puts each maker's newest first and fills with the rest in order, and For
you (landing.js, and the first posts baked at the deploy, tools/web/home_shelf.mjs) leads with it.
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
const f = await import("./web/home-feed.js");
const m = (id, handle) => ({ id, name: id, by: handle ? { handle, name: handle } : null, has_image: true, has_thumb: true,
  image: `https://x.test/m/${id}.png`, thumb: `https://x.test/m/${id}.webp` });
const newest = [m("Bill000001", "bill"), m("Bill000002", "bill"), m("Bill000003", "bill"), m("Ann0000001", "ann"),
  m("Bill000004", "bill"), m("Cid0000001", "cid"), m("Ann0000002", "ann"), m("Anon000001", ""), m("Anon000002", "")];
const out = {};
out.spread = f.oneEachFirst(newest).map((one) => one.id);
out.oneMaker = f.oneEachFirst([m("Bill000001", "bill"), m("Bill000002", "bill")]).map((one) => one.id);
out.empty = f.oneEachFirst(null);
const items = f.compose({ newest: { models: newest }, top: { models: [] } }, { tab: "foryou" });
out.lead = items.filter((one) => one.kind === "build").slice(0, 4).map((one) => one.model.id);
const fresh = f.compose({ newest: { models: newest }, top: { models: [] } }, { tab: "new" });
out.newTab = fresh.filter((one) => one.kind === "build").slice(0, 3).map((one) => one.model.id);
console.log(JSON.stringify(out));
"""


def run() -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", CHECK], cwd=ROOT, capture_output=True, text=True, timeout=60)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_each_makers_newest_first_then_the_rest_in_order():
    out = run()
    assert out["spread"] == ["Bill000001", "Ann0000001", "Cid0000001", "Anon000001", "Anon000002",
                             "Bill000002", "Bill000003", "Bill000004", "Ann0000002"]
    # One maker alone: all theirs, in order (it fills).
    assert out["oneMaker"] == ["Bill000001", "Bill000002"]
    assert out["empty"] == []


def test_for_you_leads_with_one_a_maker_and_new_stays_newest():
    out = run()
    assert out["lead"] == ["Bill000001", "Ann0000001", "Cid0000001", "Anon000001"]
    # New is the newest, as its name says.
    assert out["newTab"] == ["Bill000001", "Bill000002", "Bill000003"]
