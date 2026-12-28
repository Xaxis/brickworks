"""homefeed_check's made rule (tools/web/feed_made.mjs) judges a post by its own model (wordsfit, 2026-12-28).

rel-m541's homefeed failed on the feed's newest real build, 3bsgsHe5Du: a member's, built by hand, one step, nothing
that moves. Its post rightly drew no made pill (web/home-feed.js madeHtml) and the check wanted at least one on every
post. Now the pills a post draws must be the ones its model owes, no more and no fewer. These drive the real madeHtml
under node beside the rule, so the two are seen to agree, and the rule's verdicts on posts drawn wrong: a model that
moves with no pill, many steps with none, a hand-made one with a pill it does not owe.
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
const { madeHtml } = await import("./web/home-feed.js");
const { madeOwed, madeVerdict } = await import("./tools/web/feed_made.mjs");
const drawn = (model) => [...madeHtml(model).matchAll(/data-made="([a-z]+)"/g)].map((one) => one[1]);
const models = {
  hand: { id: "3bsgsHe5Du", steps: 1, motions: [], moves: [], tags: [], made_with: null, made_with_shown: false },
  moving: { id: "Moving0001", steps: 1, motions: ["Open the gate"], moves: [], tags: [] },
  moves: { id: "Moving0002", steps: 4, motions: [], moves: ["hinge"], tags: [] },
  steps: { id: "Steps00001", steps: 12, motions: [], moves: [], tags: [] },
  assistant: { id: "Assist0001", steps: 1, made_with: "assistant", made_with_shown: true, tags: [] },
  hidden: { id: "Assist0002", steps: 1, made_with: "assistant", made_with_shown: false, tags: ["ai-designed"] },
  brickify: { id: "Brick00001", steps: 3, made_with: null, made_with_shown: true, tags: ["brickify"], moves: [] },
  handSaid: { id: "Hand000001", steps: 1, made_with: "hand", made_with_shown: true, tags: ["ai-designed"] },
};
const out = { owed: {}, drawn: {}, right: {}, wrong: {} };
for (const [name, model] of Object.entries(models)) {
  out.owed[name] = madeOwed(model);
  out.drawn[name] = drawn(model);
  out.right[name] = madeVerdict(model, drawn(model));
}
out.wrong.movingNone = madeVerdict(models.moving, []);
out.wrong.stepsNone = madeVerdict(models.steps, []);
out.wrong.handPill = madeVerdict(models.hand, ["steps"]);
out.wrong.assistantOnlyMoves = madeVerdict({ ...models.assistant, motions: ["Spin"] }, ["moves"]);
out.wrong.noModel = madeVerdict(undefined, []);
console.log(JSON.stringify(out));
"""


def run() -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", CHECK], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert done.returncode == 0, done.stderr
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_rule_owes_what_the_feed_draws():
    out = run()
    assert out["owed"] == {
        "hand": [], "moving": ["moves"], "moves": ["moves"], "steps": ["steps"], "assistant": ["assistant"],
        "hidden": [], "brickify": ["brickify", "steps"], "handSaid": [],
    }
    # The real madeHtml draws exactly what the rule owes, model by model.
    assert out["drawn"] == out["owed"]
    assert all(one["ok"] for one in out["right"].values()), out["right"]


def test_a_hand_made_one_step_post_with_no_pill_passes():
    out = run()
    assert out["right"]["hand"] == {"ok": True, "said": "made none, its model owes none"}


def test_a_post_drawn_wrong_still_fails():
    wrong = run()["wrong"]
    assert wrong["movingNone"] == {"ok": False, "said": "made none, its model owes moves"}
    assert wrong["stepsNone"]["ok"] is False
    assert wrong["handPill"] == {"ok": False, "said": "made steps, its model owes none"}
    assert wrong["assistantOnlyMoves"]["ok"] is False
    assert wrong["noModel"] == {"ok": False, "said": "its model in no feed reply"}
