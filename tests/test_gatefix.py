"""Nothing the house makes goes public by any path without the showcase gate,
and only a FEATURED build of the house's is put first (gatefix, 2026-11-30;
docs/showcase/BAR.md, docs/showcase/GATE.txt, api/_showcase.js).

The owner, 2026-11-30: the builds we share must not suck. The gate held
owner_publish.mjs and gallery_seed.mjs, but the hourly quick-build cron still
published the house's two entries a week and each week's stack listed, and
tools/showcase.py's publish listed its draft. And a LISTED build (in the
gallery, no "front page" yes) could still be this week's pick, today's
featured model or the feed's first build. Each test here drives the real
path with the database stubbed, never the live site:

- the cron publishes every row unlisted, and never makes a week's entry twice
  (an unlisted entry is never entered, so prompt_house_due's 'have' stays 0);
- tools/showcase.py publishes unlisted;
- owner_publish.mjs --list lists only with a PASS line, and has no way round;
- the gate reads PASS FEATURED, PASS, FAIL and OWN, and says why in words;
- the featured cron, the shelves (pick and featured) and the home's feed never
  put a LISTED-only build of the house's first; a FEATURED one, the owner's
  OWN build and anybody else's still go first;
- tools/bench/showcase_gate.py writes the tier its numbers earned.
"""

from __future__ import annotations

import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="needs node")

GOOD = "0 FILE good.ldr\n0 Name: good.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
OTHER = "0 FILE other.ldr\n1 2 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat\n"


def sha(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


@pytest.fixture()
def gate(tmp_path: Path) -> Path:
    path = tmp_path / "GATE.txt"
    path.write_text("\n".join([
        "# a comment",
        f'PASS FEATURED {sha(GOOD)} FeatHouse1 "Good" (brickworks): share 0.6 vs bar 0.4; front page 4/6',
        f'PASS {sha(OTHER)} ListBill01 "Other" (brickmanbill): share 0.5 vs bar 0.4; front page 0/6',
        f'FAIL {"0" * 64} FailHous01 "Bad" (brickworks): share 0.0 vs bar 0.4',
        "OWN OwnBill001 (brickmanbill): the owner's own build",
        f"AUDIT PASS {sha(GOOD)} FeatHouse1: 0 faults, stands",
        f"AUDIT PASS {sha(OTHER)} ListBill01: 0 faults, stands",
        "",
    ]), encoding="utf-8")
    return path


def env_for(gate: Path) -> dict:
    env = {k: v for k, v in os.environ.items() if not k.startswith(("SUPABASE", "GALLERY", "BW_BYPASS"))}
    env["SHOWCASE_GATE"] = str(gate)
    return env


def node(script: str, env: dict | None = None) -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, env=env)
    assert done.returncode == 0, done.stderr[-3000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def card(id_: str, handle: str, **more) -> dict:
    return {"id": id_, "name": id_, "author": handle, "by": {"handle": handle, "name": handle}, "has_image": True,
            "has_thumb": True, "listed_at": "2026-11-30T10:00:00Z", "updated_at": "2026-11-30T10:00:00Z",
            "modelled_by": None, **more}


# --- every path that publishes as the house ----------------------------------

def test_the_cron_publishes_every_house_row_unlisted_and_each_entry_once() -> None:
    """The hourly quick-build cron: a template, the house's two entries of an
    open week (one made already: its name is among the house's copies), and
    an ended week's stack. pre261 published the entries and the stack listed."""
    out = node("""
      process.env.SUPABASE_URL = "https://db.test";
      process.env.SUPABASE_SECRET_KEY = "k";
      const asked = [];
      globalThis.fetch = async (url, init = {}) => {
        const name = new URL(url).pathname.replace("/rest/v1/rpc/", "");
        asked.push(name);
        const answer = {
          cron_begin: { run: 7, locked: false },
          prompt_house_due: [
            { id: 801, title: "Gift box", brief: "A box.", state: "upcoming", seed: "gift-box", template: null },
            { id: 738, title: "Snowed in", brief: "Snow.", state: "open", seed: "snowed-in", template: "Template01",
              have: 0 },
            { id: 741, title: "Habitat", brief: "Live.", state: "ended", seed: "habitat", template: "Template02",
              starts_on: "2026-11-16", ends_on: "2026-11-22", stack: null, entries: [{ model: "EntryOne01", at: "2026-11-20", name: "Pod", author: "Ann",
                                       handle: "ann" }] },
          ],
          prompt_template_set: { ok: true },
          prompt_stack_set: { kept: true },
          cron_end: true,
        }[name];
        return new Response(JSON.stringify(answer ?? null), { status: answer === undefined ? 404 : 200 });
      };
      const P = await import("./api/_prompts.js");
      const made = P.houseEntry("snowed-in", 0).name;
      const bodies = [];
      const publishAs = async ({ body }) => { bodies.push(body); return { id: `Made${String(bodies.length).padStart(6, "0")}` }; };
      const said = await P.runPrompts({ tests: false, holder: "test", publishAs,
        copies: async (template) => (template === "Template01" ? [made] : []),
        readModel: async () => "0 FILE pod.ldr\\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\\n",
        measure: async () => ({ low: 0, high: 24 }), picture: async () => null });
      console.log(JSON.stringify({ outcome: said.outcome, made,
        bodies: bodies.map((b) => ({ name: b.name, listed: b.listed, from: b.remixed_from ?? null })) }));
    """)
    bodies = out["bodies"]
    assert out["outcome"] == "done", out
    names = [one["name"] for one in bodies]
    # The template, the one entry not made yet, the stack: each published, none listed.
    assert names[0] == "Gift box: the template" and names[-1] == "Habitat: the stack", names
    entries = [one for one in bodies if one["from"] == "Template01"]
    assert len(entries) == 1 and entries[0]["name"] != out["made"], bodies
    assert [one["listed"] for one in bodies] == [False] * len(bodies), bodies


def test_showcase_py_publishes_unlisted(tmp_path: Path, monkeypatch) -> None:
    """tools/showcase.py publish RUN: the weekly AI showcase's draft is shared
    unlisted; owner_publish.mjs --list lists it after a PASS line."""
    import showcase

    run = tmp_path / "2026-11-30-cottage"
    run.mkdir()
    (run / "draft.json").write_text(json.dumps({"state": "drafted", "model": "Model0001", "title": "A cottage",
                                                "words": "a cottage", "id": "cottage"}))
    (run / "design.ldr").write_text(GOOD)
    (run / "render.png").write_bytes(b"png")
    sent = []

    class Answer:
        def __enter__(self):
            return self

        def __exit__(self, *_):
            return False

        def read(self):
            return b'{"id": "Shared0001", "url": "https://x/m/Shared0001"}'

    def urlopen(request, timeout=0):
        sent.append(json.loads(request.data.decode()))
        return Answer()

    monkeypatch.setattr(showcase, "results", lambda: tmp_path)
    monkeypatch.setattr(showcase, "session", lambda *a, **k: {"access_token": "t"})
    monkeypatch.setattr(showcase, "pictures", lambda path: ("aW1n", "dGh1bWI="))
    monkeypatch.setattr(showcase.urllib.request, "urlopen", urlopen)

    class Args:
        pass

    args = Args()
    args.run = run.name
    assert showcase.publish(args) == 0
    assert len(sent) == 1 and sent[0]["listed"] is False, sent
    assert json.loads((run / "draft.json").read_text())["state"] == "published"


STUB = """
// A database and store as owner_publish.mjs reads them: [ROW] at its link,
// unlisted, its file [FILE]; every write is kept in globalThis.writes and
// answered 500, so a run past the gate stops at its first write.
const ROW = %(row)s;
const FILE = %(file)s;
const writes = [];
process.on("exit", () => console.log(JSON.stringify({ writes })));
globalThis.fetch = async (url, init = {}) => {
  const where = new URL(String(url));
  const method = (init.method || "GET").toUpperCase();
  if (method !== "GET" && method !== "HEAD") {
    writes.push(`${method} ${where.pathname}`);
    return new Response(JSON.stringify({ message: "stub" }), { status: 500 });
  }
  if (where.pathname === "/rest/v1/people") return Response.json([{ account: "acc-bill", name: "Bill" }]);
  if (where.pathname === "/rest/v1/shared_models") return Response.json([ROW]);
  if (where.pathname === "/rest/v1/share_versions") return Response.json([{ n: 1 }]);
  if (where.pathname === "/rest/v1/share_tests") return Response.json([{ app: "0.19.0", file_hash: "f", parts: 1,
    steps: 1, tests: Object.fromEntries(["whole", "stands", "parts", "steps"].map((name) => [name, { ok: %(ok)s }])) }]);
  if (where.pathname.endsWith(`/${ROW.id}.mpd`)) return new Response(FILE);
  if (where.pathname.startsWith("/storage/")) return new Response("", { status: 404 });
  return Response.json([]);
};
"""


def owner_list(tmp_path: Path, gate: Path, model: str, *more: str, tested: bool = True) -> subprocess.CompletedProcess:
    stub = tmp_path / "stub.mjs"
    stub.write_text(STUB % {"row": json.dumps({"id": "ListBill01", "name": "Other", "author": "Bill",
                                               "listed": False}),
                            "file": json.dumps(model), "ok": json.dumps(tested)})
    env = env_for(gate) | {"SUPABASE_URL": "https://db.test", "SUPABASE_SECRET_KEY": "k"}
    return subprocess.run(["node", "--import", stub.as_uri(), "tools/web/owner_publish.mjs", "--handle=brickmanbill",
                           "--list=ListBill01", *more], cwd=ROOT, env=env, capture_output=True, text=True,
                          timeout=120)


def test_owner_publish_lists_only_with_a_pass_line_and_has_no_way_round(tmp_path: Path, gate: Path) -> None:
    for extra in ((), ("--ungated",)):
        done = owner_list(tmp_path, gate, GOOD.replace("3001", "3002"), *extra)
        said = done.stdout + done.stderr
        assert done.returncode == 1 and "refused by the showcase gate: no PASS line" in said, said
        writes = json.loads(done.stdout.strip().splitlines()[-1])["writes"]
        assert writes == [], writes
    # Its file has a PASS line and an AUDIT PASS line, but its newest version's Tested failed: refused, nothing
    # written (owner, 12-07: a picture that passed is not a build that holds together).
    done = owner_list(tmp_path, gate, OTHER, tested=False)
    said = done.stdout + done.stderr
    assert done.returncode == 1 and "Tested did not pass whole, stands, parts, steps" in said, said
    assert json.loads(done.stdout.strip().splitlines()[-1])["writes"] == [], said
    # Its file has both lines and Tested passed: past the gate, on to the publish (whose first write the stub
    # refuses).
    done = owner_list(tmp_path, gate, OTHER)
    said = done.stdout + done.stderr
    assert "refused by the showcase gate" not in said and "refused by the physical check" not in said, said
    assert json.loads(done.stdout.strip().splitlines()[-1])["writes"], said


# --- the gate's tiers ---------------------------------------------------------

def test_the_gate_reads_tiers_and_own_lines_and_says_why_in_words(gate: Path) -> None:
    out = node("""
      const G = await import("./api/_showcase.js");
      const of = (id, handle, more = {}) => ({ id, by: { handle }, modelled_by: null, ...more });
      console.log(JSON.stringify({
        tiers: ["FeatHouse1", "ListBill01", "FailHous01", "OwnBill001", "Nowhere001"].map((id) => G.tierOfLink(id)),
        gates: [of("FeatHouse1", "brickworks"), of("ListBill01", "brickmanbill"), of("FailHous01", "brickworks"),
                of("Nowhere001", "brickmanbill"), of("OwnBill001", "brickmanbill"), of("ListBill01", "ann"),
                of("Nowhere001", "brickworks", { modelled_by: { name: "An LDraw modeller" } })]
          .map((m) => G.gateOfModel(m)),
        listed: G.refusedToFeature(of("ListBill01", "brickmanbill")),
        failed: G.refusedToFeature(of("FailHous01", "brickworks")),
        none: G.refusedToFeature(of("Nowhere001", "brickworks")),
        featured: G.refusedToFeature(of("FeatHouse1", "brickworks")),
        theirs: G.refusedToFeature(of("Nowhere001", "ann")),
        own: G.refusedToFeature(of("OwnBill001", "brickmanbill")),
      }));
    """, env_for(gate))
    assert out["tiers"] == ["FEATURED", "LISTED", None, None, None]
    assert out["gates"] == ["featured", "listed", "listed", "listed", None, None, None]
    assert "ListBill01" in out["listed"] and "PASS (listed) only" in out["listed"] and "PASS FEATURED" in out["listed"]
    assert "its line is FAIL" in out["failed"] and "it has no line" in out["none"]
    assert out["featured"] is None and out["theirs"] is None and out["own"] is None


def test_the_real_gate_file_names_the_owner_s_own_builds() -> None:
    out = node("""
      const G = await import("./api/_showcase.js");
      const of = (id) => ({ id, by: { handle: "brickmanbill" }, modelled_by: null });
      console.log(JSON.stringify(["KNBYeCvR8K", "2nnLwPoVtQ", "2FoAtFa6Tn"].map((id) => G.gateOfModel(of(id)))));
    """)
    # The lighthouse and the robot are the owner's own; the Dock Loader is the house's, and failed.
    assert out == [None, None, "listed"]


# --- featuring ----------------------------------------------------------------

def test_held_from_featuring_is_the_house_s_listed_builds_without_featured(gate: Path) -> None:
    out = node("""
      const G = await import("./api/_showcase.js");
      const asked = [];
      const db = async (path) => {
        asked.push(path);
        if (path.startsWith("people?")) return [{ account: "acc-house", handle: "brickworks" },
                                                { account: "acc-bill", handle: "brickmanbill" }];
        if (path.startsWith("shared_models?")) return ["FeatHouse1", "ListBill01", "Nowhere001", "OwnBill001"]
          .map((id) => ({ id }));
        throw new Error(path);
      };
      const held = await G.heldFromFeaturing(db);
      console.log(JSON.stringify({ held: [...held].sort(), asked }));
    """, env_for(gate))
    assert out["held"] == ["ListBill01", "Nowhere001"]
    rows = out["asked"][1]
    assert "owner=in.(acc-house,acc-bill)" in rows and "listed=is.true" in rows and "modelled_by=is.null" in rows


FEATURE_DB = """
const F = await import("./api/_featured.js");
const state = { kept: [] };
const db = async (path, { body } = {}) => {
  const name = path.replace(/^rpc\\//, "");
  if (name === "cron_begin") return { run: 1, locked: false };
  if (name === "cron_end") return true;
  if (name === "gallery_features_since") return [];
  if (name === "gallery_feature_signals") return SIGNALS;
  if (name === "gallery_feature_keep") { state.kept.push(body); return { ...body, made: true }; }
  throw new Error(`no rpc ${name}`);
};
"""


def test_the_featured_cron_never_chooses_a_listed_only_house_build() -> None:
    """The house's LISTED cottage has the most likes of the gallery: pre261's
    cron makes it the week's pick. Held, it is neither the pick nor featured."""
    signals = [
        {"id": "ListBill01", "likes": 90, "builds": 9, "comments": 9, "remixes": 3, "tested": True,
         "listed_at": "2026-11-30T00:00:00Z", "has_image": True},
        {"id": "Annsbuild1", "likes": 3, "builds": 0, "comments": 1, "remixes": 0, "tested": False,
         "listed_at": "2026-11-20T00:00:00Z", "has_image": True},
        {"id": "Bobsbuild1", "likes": 1, "builds": 0, "comments": 0, "remixes": 0, "tested": False,
         "listed_at": "2026-11-10T00:00:00Z", "has_image": True},
    ]
    out = node(f"const SIGNALS = {json.dumps(signals)};\n" + FEATURE_DB + """
      const plain = await F.runFeatures({ db, sets: async () => [], now: new Date("2026-12-01T00:07:00Z"), holder: "t" });
      state.kept.length = 0;
      const held = await F.runFeatures({ db, sets: async () => [], now: new Date("2026-12-01T00:07:00Z"), holder: "t",
        held: new Set(["ListBill01"]) });
      console.log(JSON.stringify({ plain: [plain.pick.item, plain.featured.item],
        held: [held.pick.item, held.featured.item] }));
    """)
    assert "ListBill01" in out["plain"]  # the strongest signals: chosen when nothing holds it
    assert "ListBill01" not in out["held"] and set(out["held"]) == {"Annsbuild1", "Bobsbuild1"}, out


SHELVES = """
Object.assign(process.env, { SUPABASE_URL: "https://db.test", SUPABASE_SECRET_KEY: "secret",
  SUPABASE_PUBLISHABLE_KEY: "public" });
const ANSWERS = %(answers)s;
globalThis.fetch = async (url) => {
  const where = new URL(String(url));
  const rpc = where.pathname.replace("/rest/v1/rpc/", "");
  if (rpc in ANSWERS) return Response.json(ANSWERS[rpc]);
  if (where.pathname === "/rest/v1/people") return Response.json([{ account: "acc-house", handle: "brickworks" },
                                                                 { account: "acc-bill", handle: "brickmanbill" }]);
  if (where.pathname === "/rest/v1/shared_models") return Response.json(ANSWERS.house_rows);
  return Response.json([]);
};
const { default: handler } = await import("./api/share.js");
let status = 0, body = null;
const response = { setHeader() { return this; }, status(s) { status = s; return this; }, json(o) { body = o; return this; },
  end() { return this; } };
await handler({ method: "GET", query: { op: "shelves" }, headers: { host: "brickworks.test", "x-forwarded-proto": "https" } },
  response);
console.log(JSON.stringify({ status, pick: body?.pick?.model?.id ?? null, featured: body?.featured?.model?.id ?? null,
  error: body?.error ?? null }));
"""


def shelves(gate: Path, pick: dict | None, kept: dict, house_rows: list[str]) -> dict:
    answers = {"gallery_pick": pick, "gallery_features_now": kept, "house_rows": [{"id": i} for i in house_rows]}
    return node(SHELVES % {"answers": json.dumps(answers)}, env_for(gate))


def test_the_shelves_never_put_a_listed_only_house_build_first(gate: Path) -> None:
    listed = card("ListBill01", "brickmanbill")
    featured = card("FeatHouse1", "brickworks")
    anns = card("Annsbuild1", "ann")
    week = {"week": "2026-11-30"}
    # The cron kept the LISTED cottage as the pick and as today's: neither is shown; the worked-out pick is.
    out = shelves(gate, {**week, "card": anns, "chosen": False},
                  {"pick": {"day": "2026-11-30", "card": listed}, "featured": {"day": "2026-12-01", "card": listed}},
                  ["ListBill01", "FeatHouse1"])
    assert out["status"] == 200, out
    assert out["pick"] == "Annsbuild1" and out["featured"] is None, out
    # The owner's chosen pick, a LISTED build with its card's credit hidden (no by): held all the same.
    out = shelves(gate, {**week, "card": {**listed, "by": None}, "chosen": True}, {}, ["ListBill01"])
    assert out["pick"] is None, out
    # A FEATURED build of the house's, and anybody's, go first as before.
    out = shelves(gate, {**week, "card": featured, "chosen": True},
                  {"featured": {"day": "2026-12-01", "card": anns}}, ["ListBill01", "FeatHouse1"])
    assert out["pick"] == "FeatHouse1" and out["featured"] == "Annsbuild1", out


def test_the_admin_pick_asks_the_gate_before_it_chooses() -> None:
    admin = (ROOT / "api/admin.js").read_text()
    pick = admin[admin.index("async function pick("):]
    pick = pick[:pick.index("\n}\n")]
    assert pick.index("heldFromFeaturing(db)") < pick.index("gallery_choose_pick"), pick
    assert re.search(r"status\(422\)\.json\(\{ error: heldSaid\(id\) \}\)", pick), pick


def test_the_feed_never_leads_with_a_listed_only_house_build() -> None:
    out = node("""
      const { compose } = await import("./web/home-feed.js");
      const m = (id, handle, gate, at) => ({ id, name: id, by: { handle, name: handle }, thumb: `https://x/m/${id}.webp`,
        image: `https://x/m/${id}.png`, listed_at: at, ...(gate ? { gate } : {}) });
      const listed = m("ListBill01", "brickmanbill", "listed", "2026-11-30T12:00:00Z");
      const featured = m("FeatHouse1", "brickmanbill", "featured", "2026-11-30T11:00:00Z");
      const anns = m("Annsbuild1", "ann", null, "2026-11-29T12:00:00Z");
      const of = (newest, top = [], more = {}) => ({ newest: { models: newest }, top: { models: top }, ...more });
      const first = (given) => compose(given).find((item) => item.kind === "build")?.model.id ?? null;
      const lead = (given) => { const one = compose(given)[0]; return one ? `${one.kind}:${one.model?.id ?? ""}` : ""; };
      console.log(JSON.stringify({
        withAnns: first(of([listed, anns], [listed])),
        withFeatured: first(of([listed, featured])),
        onlyListedAndTalk: lead(of([listed], [listed],
          { talk: { threads: [{ id: 1, title: "Hello", at: "2026-11-30T09:00:00Z", by: { handle: "ann" } }] } })),
        onlyListed: compose(of([listed])).map((item) => item.model?.id),
        listedStillShown: compose(of([listed, anns])).filter((i) => i.kind === "build").map((i) => i.model.id),
      }));
    """)
    assert out["withAnns"] == "Annsbuild1"
    assert out["withFeatured"] == "FeatHouse1"
    assert out["onlyListedAndTalk"] == "talk:", out
    # Nothing else at all: the builds are the feed, not a blank one.
    assert out["onlyListed"] == ["ListBill01"]
    # A LISTED build is in the feed, only never first.
    assert out["listedStillShown"] == ["Annsbuild1", "ListBill01"]


def test_the_deploy_bakes_no_listed_only_house_build_first(gate: Path) -> None:
    """tools/deploy.sh bakes the home's first posts from the deployment before
    it (or web/_home.json): cards no server marked. home_shelf marks them
    from this checkout's gate before it decides."""
    out = node("""
      const { decide } = await import("./tools/web/home_shelf.mjs");
      const m = (id, handle, at) => ({ id, name: id, by: { handle, name: handle }, thumb: `https://x/m/${id}.webp`,
        image: `https://x/m/${id}.png`, listed_at: at });
      const listed = m("ListBill01", "brickmanbill", "2026-11-30T12:00:00Z");
      const own = m("OwnBill001", "brickmanbill", "2026-11-30T11:00:00Z");
      const anns = m("Annsbuild1", "ann", "2026-11-29T12:00:00Z");
      const first = (newest) => decide({ newest: { models: newest }, top: { models: newest } })
        .find((item) => item.kind === "build")?.model.id ?? null;
      console.log(JSON.stringify({ withAnns: first([listed, anns]), withOwn: first([listed, own]) }));
    """, env_for(gate))
    assert out["withAnns"] == "Annsbuild1", out
    # The owner's own build (an OWN line) leads on its merits.
    assert out["withOwn"] == "OwnBill001", out


def test_the_deploy_bakes_by_its_own_gate_not_the_deployment_before(gate: Path) -> None:
    """The deployment before marks its cards with its own gate's tiers. A release
    whose GATE.txt has moved bakes by its own (rel-m540's preview baked live's
    "listed" on a build its own gate made featured, so its served lead was not
    the one its own server gave)."""
    out = node("""
      const { decide } = await import("./tools/web/home_shelf.mjs");
      const m = (id, handle, at, gate) => ({ id, name: id, by: { handle, name: handle }, thumb: `https://x/m/${id}.webp`,
        image: `https://x/m/${id}.png`, listed_at: at, ...(gate ? { gate } : {}) });
      const first = (newest) => decide({ newest: { models: newest }, top: { models: newest } })
        .find((item) => item.kind === "build")?.model.id ?? null;
      // Featured here, listed by the deployment before: it leads.
      const promoted = first([m("FeatHouse1", "brickworks", "2026-11-30T12:00:00Z", "listed"),
        m("ListBill01", "brickmanbill", "2026-11-29T12:00:00Z")]);
      // Listed here, featured by the deployment before: it does not.
      const demoted = first([m("ListBill01", "brickmanbill", "2026-11-30T12:00:00Z", "featured"),
        m("Annsbuild1", "ann", "2026-11-29T12:00:00Z")]);
      // The owner's own (an OWN line), listed before: no tier here, it leads.
      const own = first([m("OwnBill001", "brickmanbill", "2026-11-30T12:00:00Z", "listed"),
        m("Annsbuild1", "ann", "2026-11-29T12:00:00Z")]);
      console.log(JSON.stringify({ promoted, demoted, own }));
    """, env_for(gate))
    assert out == {"promoted": "FeatHouse1", "demoted": "Annsbuild1", "own": "OwnBill001"}, out


def test_the_deploy_bakes_no_listed_only_house_build_as_the_pick(gate: Path) -> None:
    """The deployment before a gated one still names one of the house's LISTED
    builds as the week's pick in its shelves; the bake marks it and does not
    call it the pick (rel-m373's preview: Week's pick on the home, none in its
    gallery). It is still in the feed, as any listed build is."""
    out = node("""
      const { decide } = await import("./tools/web/home_shelf.mjs");
      const m = (id, handle, at) => ({ id, name: id, by: { handle, name: handle }, thumb: `https://x/m/${id}.webp`,
        image: `https://x/m/${id}.png`, listed_at: at });
      const listed = m("ListBill01", "brickmanbill", "2026-11-30T12:00:00Z");
      const anns = m("Annsbuild1", "ann", "2026-11-29T12:00:00Z");
      const own = m("OwnBill001", "brickmanbill", "2026-11-30T11:00:00Z");
      const picks = (pick) => decide({ newest: { models: [anns, listed] }, top: { models: [anns, listed] },
        shelves: { pick: { model: pick, week: { builds: 0, remixes: 0, tested: true, score: 5 } } } })
        .filter((item) => item.kind === "build" && item.pick).map((item) => item.model.id);
      const builds = decide({ newest: { models: [anns, listed] }, top: { models: [anns, listed] },
        shelves: { pick: { model: listed } } }).filter((item) => item.kind === "build").map((item) => item.model.id);
      console.log(JSON.stringify({ listed: picks(listed), anns: picks(anns), own: picks(own), builds }));
    """, env_for(gate))
    assert out["listed"] == [], out
    assert out["anns"] == ["Annsbuild1"], out
    # The owner's own build (an OWN line) may be the pick.
    assert out["own"] == ["OwnBill001"], out
    assert "ListBill01" in out["builds"], out


# --- the tool writes the tier it earned --------------------------------------

def trial(order: list[str], yes: bool) -> dict:
    n = len(order)
    shares = {who: (n - 1 - k) / (n - 1) for k, who in enumerate(order)}
    verdicts = {who: {"front_page": (who == "ours" and yes) or who == "ref:01.jpg", "score": 5, "reason": ""}
                for who in order}
    return {"order": order, "shares": shares, "verdicts": verdicts}


def test_showcase_gate_writes_the_tier_its_numbers_earned() -> None:
    from bench import showcase_gate as sg

    official = ["ref:03.jpg", "ref:04.jpg"]
    above = ["ref:01.jpg", "ref:02.jpg", "ours", "twin:ref:02.jpg", "ref:03.jpg", "ref:04.jpg"]
    below = ["ref:01.jpg", "ref:02.jpg", "ref:03.jpg", "twin:ref:02.jpg", "ours", "ref:04.jpg"]
    featured = sg.score([trial(above, True)] * 3 + [trial(above, False)] * 3, official)
    assert featured["tier"] == "FEATURED" and featured["above_official"] == 6 and featured["passed"], featured
    listed = sg.score([trial(above, True)] * 2 + [trial(above, False)] * 4, official)
    assert listed["tier"] == "LISTED", listed
    # The share bar met, but above the official sets in only half the trials: not most, no tier.
    half = sg.score([trial(above, True)] * 3 + [trial(below, True)] * 3, official)
    assert half["tier"] is None and not half["passed"] and "not most" in half["why"], half
    # No official set among the references: no tier, and why.
    none = sg.score([trial(above, True)] * 4, [])
    assert none["tier"] is None and "no official set" in none["why"], none
    assert sg.line({**featured, "key": "k"}).startswith("k: PASS FEATURED ")
    assert sg.line({**listed, "key": "k"}).startswith("k: PASS ours")


def test_showcase_gate_reads_official_sets_from_credits(tmp_path: Path) -> None:
    from bench import showcase_gate as sg

    (tmp_path / "CREDITS.txt").write_text(
        '01.jpg | MOC "Little Cottage" by somebody | https://x\n'
        "02.jpg | official set 31009 Small Cottage (271) | https://y\n"
        "03.jpg | Official set 31048 Lakeside Lodge (370) | https://z\n", encoding="utf-8")
    assert sg.officials(tmp_path) == ["ref:02.jpg", "ref:03.jpg"]
    assert sg.officials(tmp_path / "nowhere") == []
