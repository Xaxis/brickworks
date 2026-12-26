"""The quick builds written ahead, and the month they run beside (challengecycle, 2026-12-25; docs/CHALLENGES.md).

api/_prompt_plan.js holds the words and templates; api/_prompts.js lays each week's template from it as the hourly
run publishes it, and a week's page and its month's link each other (beside); tools/challenges/plan_set.py sets the
weeks live through the functions /admin calls, adding rows and never changing one, against a stand-in PostgREST here
that keeps the rows as supabase/challenge_prompts.sql's prompt_set and challenges.sql's challenge_set would (and
refuses as they do). January's It moves stays as the owner set it: the plan holds it, and its one proposed sentence
is the owner's to accept on the Launch board (tests/test_launch.py).
"""
from __future__ import annotations

import datetime as dt
import importlib.util
import json
import os
import re
import subprocess
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def _plan_set():
    spec = importlib.util.spec_from_file_location("plan_set", ROOT / "tools/challenges/plan_set.py")
    assert spec and spec.loader
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


plan_set = _plan_set()
OLD_SEEDS = {"habitat", "snowed-in", "workshop", "gift-box"}


def node(script: str):
    run = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert run.returncode == 0, run.stderr[-2000:]
    return json.loads(run.stdout)


PLAN = node("import { WEEKS, MONTHS, PROPOSALS } from './api/_prompt_plan.js';"
            "import { templateText } from './api/_prompts.js';"
            "process.stdout.write(JSON.stringify({ weeks: WEEKS.map((w) => ({ ...w, template: templateText({ seed: w.seed, "
            "title: w.title, brief: w.brief }) })), months: MONTHS, proposals: PROPOSALS }));")


def test_eight_weeks_a_week_apart_from_monday_28_december() -> None:
    weeks = PLAN["weeks"]
    assert len(weeks) == 8
    starts = [dt.date.fromisoformat(w["starts_on"]) for w in weeks]
    assert starts[0] == dt.date(2026, 12, 28) and all(d.weekday() == 0 for d in starts)
    assert all(b - a == dt.timedelta(days=7) for a, b in zip(starts, starts[1:]))
    seeds = [w["seed"] for w in weeks]
    assert len(set(seeds)) == 8 and not set(seeds) & OLD_SEEDS
    assert all(re.fullmatch(r"[a-z0-9-]{2,40}", s) for s in seeds)
    # Every subject its own, and the plates of more than one size.
    assert len({w["title"] for w in weeks}) == 8
    assert len({tuple(sorted(w["plate"]["studs"])) for w in weeks}) >= 5


def test_every_title_and_brief_as_admin_and_the_words_check_take_them() -> None:
    plan_set.checked(PLAN)
    for one in PLAN["months"]:
        assert 1 <= len(one["title"]) <= 80 and 1 <= len(one["brief"]) <= 600, one["title"]
    for one in PLAN["weeks"]:
        assert 1 <= len(one["title"]) <= 80 and 1 <= len(one["brief"]) <= 600, one["title"]
        assert set(one["words"]) == {"de", "fr", "es"}, one["title"]
        assert plan_set.words_trouble(one["words"]) is None, one["title"]
        # French keeps a no-break space before a colon, a semicolon and a question mark, as the site's copies do.
        assert not re.search(r" [:;?]", one["words"]["fr"]["brief"] + one["words"]["fr"]["title"]), one["title"]


def test_no_licensed_name_and_no_promise_the_week_does_not_keep() -> None:
    licensed = re.compile(r"\b(LEGO|Star Wars|Marvel|Disney|Harry Potter|Ninjago|Minecraft|Pok[eé]mon|Batman|Friends|"
                          r"Technic|Duplo|Jurassic|Nintendo|Mario)\b", re.I)
    for one in PLAN["weeks"] + PLAN["months"]:
        everything = json.dumps({k: one.get(k) for k in ("title", "brief", "words", "beside")}, ensure_ascii=False)
        assert not licensed.search(everything), one["title"]
        # No example promised: none has passed the showcase gate.
        assert not re.search(r"example|prize|win\b", one["brief"], re.I), one["title"]
    # Wheels says it can go into January's challenge: it is January's, and a car on wheels is what its brief counts.
    wheels = next(w for w in PLAN["weeks"] if w["seed"] == "wheels")
    january = PLAN["months"][0]
    assert "It moves" in wheels["brief"] and january["title"] == "It moves"
    assert dt.date.fromisoformat(january["starts_on"]) <= dt.date.fromisoformat(wheels["starts_on"]) <= dt.date.fromisoformat(january["ends_on"])
    # It moves as the owner set it: its told brief already names a car whose wheels turn, and it has no rule.
    assert "a car whose wheels turn" in january["brief"] and january["most_parts"] is None and not january.get("words")
    proposal = PLAN["proposals"][0]
    assert proposal["brief"] == f"{january['brief']} {proposal['sentence']}" and len(proposal["brief"]) <= 600
    assert proposal["month"] == {"starts_on": january["starts_on"], "title": january["title"], "id": 110}


def test_each_template_is_its_plate_then_what_is_on_it() -> None:
    for week in PLAN["weeks"]:
        lines = [line for line in week["template"].splitlines() if line.startswith("1 ")]
        plate = week["plate"]
        turned = "0 0 1 0 1 0 -1 0 0" if plate.get("turned") else "1 0 0 0 1 0 0 0 1"
        assert lines[0] == f"1 {plate['colour']} 0 0 0 {turned} {plate['part']}.dat", week["seed"]
        assert len(lines) == 1 + len(week["start"]) + len(week.get("under") or []), week["seed"]
        assert week["template"].count("0 STEP") == (2 if len(lines) > 1 else 1), week["seed"]
        assert f"0 Name: {plan_set_slug(week['title'])}-template.ldr" in week["template"]
    # The chassis' wheels on 4600's pins as LDraw's own car.ldr puts them: 30 LDU out and 6 below the plate's top.
    car = (ROOT / "vendor/ldraw/models/car.ldr")
    wheels = next(w for w in PLAN["weeks"] if w["seed"] == "wheels")
    rims = [one for one in wheels["under"] if one[0] == "4624"]
    holders = {one[4]: one[3] for one in wheels["under"] if one[0] == "4600"}
    assert len(rims) == 4 and all(abs(r[2]) == 30 and r[3] == holders[r[4]] + 6 for r in rims)
    if car.exists():
        said = car.read_text()
        assert "1 7 -30 6 60 0 0 1 0 1 0 -1 0 0 4624.dat" in said and "1 7 30 6 60 0 0 -1 0 1 0 1 0 0 4624.dat" in said


def plan_set_slug(title: str) -> str:
    return re.sub(r"^-+|-+$", "", re.sub(r"[^a-z0-9]+", "-", title.lower()))[:40]


def test_the_house_templates_and_entries_hold_part_by_part() -> None:
    """tools/prompts_check.mjs with no network: every template part in the catalogue, on the plate or a part below,
    none in another's place; the house's old entries and their stack as before."""
    if not (ROOT / "assets/generated/parts").is_dir():
        return
    run = subprocess.run(["node", "tools/prompts_check.mjs"], cwd=ROOT, capture_output=True, text=True, timeout=300)
    assert run.returncode == 0 and run.stdout.rstrip().endswith("all held"), run.stdout[-3000:]
    for week in PLAN["weeks"]:
        assert f"{week['seed']}: the template," in run.stdout


def test_an_old_weeks_template_is_as_it_was() -> None:
    got = node("import { templateText } from './api/_prompts.js';"
               "process.stdout.write(JSON.stringify([templateText({ seed: 'habitat', title: 'Habitat', brief: 'A home.' }),"
               " templateText({ seed: null, title: 'Set by hand', brief: 'Anything.' })]));")
    assert got[0].splitlines()[-2:] == ["1 2 0 0 0 1 0 0 0 1 0 0 0 1 41539.dat", "0 STEP"]
    assert got[1].splitlines()[-2:] == ["1 19 0 0 0 1 0 0 0 1 0 0 0 1 41539.dat", "0 STEP"]


def test_the_hourly_run_publishes_a_planned_weeks_template_and_no_entry_of_the_house() -> None:
    """runPrompts over a stand-in database: week 1 due with no template is given its template (its plate and the
    chimney), unlisted; once open with its template, nothing more is published and the house's copies are not read."""
    got = node(r"""
process.env.SUPABASE_URL = 'https://db.test'; process.env.SUPABASE_SECRET_KEY = 'k';
const asked = []; let due = [];
globalThis.fetch = async (url, init = {}) => {
  const name = String(url).split('/rpc/')[1];
  const body = JSON.parse(String(init.body || '{}'));
  asked.push(name);
  const reply = (v) => new Response(JSON.stringify(v), { status: 200, headers: { 'content-type': 'application/json' } });
  if (name === 'cron_begin') return reply({ locked: false, run: 1 });
  if (name === 'cron_end') return reply(null);
  if (name === 'prompt_house_due') return reply(due);
  if (name === 'prompt_template_set') return reply({ kept: body.model_id === 'Tmpl000001' });
  return new Response('{}', { status: 404 });
};
const { runPrompts } = await import('./api/_prompts.js');
const { WEEKS } = await import('./api/_prompt_plan.js');
const w = WEEKS[0];
const published = []; let copies = 0;
const run = (state, template) => {
  due = [{ id: 901, title: w.title, brief: w.brief, starts_on: w.starts_on, ends_on: '2027-01-03', state, seed: w.seed,
    test: false, template }];
  return runPrompts({ publishAs: async ({ body }) => { published.push(body); return { id: 'Tmpl000001' }; },
    copies: async () => { copies += 1; return []; }, readModel: async () => null, measure: async () => ({ low: 0, high: 0 }),
    picture: async () => null });
};
const first = await run('upcoming', null);
const second = await run('open', 'Tmpl000001');
process.stdout.write(JSON.stringify({ first, second, published, copies, asked }));
""")
    assert got["first"] == {"outcome": "done", "did": [{"prompt": 901, "template": "Tmpl000001"}]}
    assert got["second"] == {"outcome": "unchanged", "did": []}
    assert len(got["published"]) == 1 and got["copies"] == 0
    body = got["published"][0]
    assert body["listed"] is False and body["name"] == "Rooftop at midnight: the template" and body["author"] == "Brickworks"
    parts = [line.split()[-1] for line in body["model"].splitlines() if line.startswith("1 ")]
    assert parts == ["3958.dat", "3004.dat", "3004.dat", "3069b.dat"]
    assert "prompt_template_set" in got["asked"]



def test_wheels_and_it_moves_link_each_other_in_plain_words() -> None:
    """A week that runs beside a month names it on its page, and the month names the week, each in every language
    with the other's title a link; once either ends, or the month is not as the week says, neither does."""
    wheels = next(w for w in PLAN["weeks"] if w["seed"] == "wheels")
    assert [w["seed"] for w in PLAN["weeks"] if w.get("beside")] == ["wheels"]
    for key, slot in (("week", "{month}"), ("month", "{week}")):
        said = wheels["beside"]["said"][key]
        assert set(said) == {"en", "de", "fr", "es"} and all(text.count(slot) == 1 for text in said.values()), key
        assert not re.search(r" [:;?]", said["fr"]), key
    assert wheels["beside"]["month"] == {"starts_on": "2027-01-01", "title": "It moves"}
    assert wheels["beside"]["said"]["week"]["en"].startswith("A car whose wheels turn is an entry to {month}")
    got = node(r"""
process.env.SUPABASE_URL = 'https://db.test'; process.env.SUPABASE_SECRET_KEY = 'k';
const reply = (v) => new Response(JSON.stringify(v), { status: 200, headers: { 'content-type': 'application/json' } });
let monthState = 'upcoming'; let weekState = 'upcoming'; let monthTitle = 'It moves';
globalThis.fetch = async (url, init = {}) => {
  const name = String(url).split('/rpc/')[1];
  const body = JSON.parse(String(init.body || '{}'));
  if (name === 'challenge_list') return reply([
    { id: 109, title: 'Winter village', starts_on: '2026-12-01', ends_on: '2026-12-31', state: 'open', test: false },
    { id: 110, title: monthTitle, starts_on: '2027-01-01', ends_on: '2027-01-31', state: monthState, test: false }]);
  if (name === 'prompt_list') return reply([
    { id: 2002, title: 'Wheels', seed: 'wheels', starts_on: '2027-01-04', ends_on: '2027-01-10', state: weekState, test: false }]);
  if (name === 'challenge_words') return reply(body.ids.includes(2002) ? { 2002: { de: { title: 'Räder', brief: 'x' } } } : {});
  return new Response('{}', { status: 404 });
};
const { besideOfWeek, besideOfMonth } = await import('./api/_prompts.js');
const wheels = { id: 2002, title: 'Wheels', starts_on: '2027-01-04', test: false };
const month = { id: 110, title: 'It moves', starts_on: '2027-01-01', test: false };
const out = { week: await besideOfWeek(wheels, false), month: await besideOfMonth(month, false),
  other: await besideOfWeek({ id: 2001, title: 'Rooftop at midnight', starts_on: '2026-12-28', test: false }, false) };
weekState = 'ended'; out.week_ended = await besideOfMonth(month, false);
monthState = 'ended'; out.month_ended = await besideOfWeek(wheels, false);
monthState = 'upcoming'; monthTitle = 'Something else'; out.retitled = await besideOfWeek(wheels, false);
process.stdout.write(JSON.stringify(out));
""")
    assert got["week"] == {"id": 110, "title": "It moves", "state": "upcoming", "said": wheels["beside"]["said"]["week"]}
    assert got["month"] == {"id": 2002, "title": "Wheels", "state": "upcoming", "said": wheels["beside"]["said"]["month"],
                            "words": {"de": {"title": "Räder", "brief": "x"}}}
    assert got["other"] is None and got["week_ended"] is None and got["month_ended"] is None and got["retitled"] is None

# ---------------------------------------------------------------------------
# plan_set.py against a stand-in PostgREST.

class Stand:
    """The rows and the functions plan_set.py calls, kept as the SQL keeps them; every call recorded."""

    def __init__(self, today: dt.date):
        self.today = today
        self.calls: list[tuple[str, dict]] = []
        self.prompts: list[dict] = [
            {"id": 739, "title": "Tiny workshop", "seed": "workshop", "starts_on": "2026-12-07", "ends_on": "2026-12-13",
             "state": "ended", "test": False, "ended_at": None},
            {"id": 740, "title": "What's in the box", "seed": "gift-box", "starts_on": "2026-12-14", "ends_on": "2026-12-20",
             "state": "ended", "test": False, "ended_at": None},
        ]
        told = PLAN["months"][0]["brief"]
        self.months: list[dict] = [
            {"id": 109, "title": "Winter village", "brief": "A cabin in the snow.", "starts_on": "2026-12-01",
             "ends_on": "2026-12-31", "state": "open", "test": False, "ended_at": None, "announced_at": None,
             "rules": {"most_parts": None, "set_number": None, "set_name": None, "tested": False}},
            {"id": 110, "title": "It moves", "brief": told, "starts_on": "2027-01-01", "ends_on": "2027-01-31",
             "state": "upcoming", "test": False, "ended_at": None, "announced_at": "2026-12-01T00:00:00+00:00",
             "rules": {"most_parts": None, "set_number": None, "set_name": None, "tested": False}},
        ]
        self.words: dict[int, dict] = {}
        self.next_id = 1000

    def answer(self, name: str, body: dict):
        self.calls.append((name, body))
        if name == "prompt_list":
            return 200, [p for p in self.prompts if body.get("tests") or not p["test"]]
        if name == "challenge_list":
            return 200, [m for m in self.months if body.get("tests") or not m["test"]]
        if name == "challenge_words":
            return 200, {str(i): w for i, w in self.words.items() if i in body.get("ids", [])}
        if name == "prompt_set":
            first = dt.date.fromisoformat(body["starts_on"])
            last = dt.date.fromisoformat(body["ends_on"]) if body.get("ends_on") else first + dt.timedelta(days=6)
            if last < self.today:
                return 200, {"refused": "past"}
            if last < first or last > first + dt.timedelta(days=13):
                return 200, {"refused": "days"}
            clash = next((p for p in self.prompts if p["test"] == bool(body.get("test")) and not p["ended_at"]
                          and dt.date.fromisoformat(p["starts_on"]) <= last and dt.date.fromisoformat(p["ends_on"]) >= first), None)
            if clash:
                return 200, {"refused": "overlap", "with": {"id": clash["id"], "title": clash["title"]}}
            if any(p["seed"] == body.get("seed") and p["test"] == bool(body.get("test")) for p in self.prompts if p.get("seed")):
                return 409, {"code": "23505", "message": "duplicate key value violates unique constraint \"challenges_seed\""}
            self.next_id += 1
            self.prompts.append({"id": self.next_id, "title": body["title"], "seed": body.get("seed"), "starts_on": first.isoformat(),
                                 "ends_on": last.isoformat(), "state": "upcoming", "test": bool(body.get("test")), "ended_at": None})
            return 200, {"challenge": self.next_id, "starts_on": first.isoformat(), "ends_on": last.isoformat()}
        if name == "challenge_set":
            first, last = dt.date.fromisoformat(body["starts_on"]), dt.date.fromisoformat(body["ends_on"])
            clash = next((m for m in self.months if m["test"] == bool(body.get("test")) and not m["ended_at"]
                          and dt.date.fromisoformat(m["starts_on"]) <= last and dt.date.fromisoformat(m["ends_on"]) >= first), None)
            if clash:
                return 200, {"refused": "overlap", "with": {"id": clash["id"], "title": clash["title"]}}
            self.next_id += 1
            self.months.append({"id": self.next_id, "title": body["title"], "brief": body["brief"], "starts_on": body["starts_on"],
                                "ends_on": body["ends_on"], "state": "upcoming", "test": False, "ended_at": None,
                                "rules": {"most_parts": body.get("most_parts"), "set_number": None, "tested": False}})
            return 200, {"challenge": self.next_id, "starts_on": body["starts_on"], "ends_on": body["ends_on"]}
        if name == "challenge_words_set":
            known = {p["id"] for p in self.prompts} | {m["id"] for m in self.months}
            if body["challenge_id"] not in known:
                return 200, {"refused": "none"}
            self.words[body["challenge_id"]] = body["words"]
            return 200, {"set": True, "words": body["words"]}
        return 404, {"message": f"no function {name}"}


def serve(stand: Stand):
    class Handler(BaseHTTPRequestHandler):
        def do_POST(self):  # noqa: N802
            assert self.headers["apikey"] == "test-key"
            body = json.loads(self.rfile.read(int(self.headers["content-length"] or 0)) or b"{}")
            name = self.path.rsplit("/", 1)[-1]
            status, said = stand.answer(name, body)
            data = json.dumps(said).encode()
            self.send_response(status)
            self.send_header("content-type", "application/json")
            self.send_header("content-length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def log_message(self, format, *args):  # noqa: A002 (the base class's name)
            pass

    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


def run_plan(stand: Stand, *args: str) -> subprocess.CompletedProcess:
    server = serve(stand)
    try:
        env = {"PATH": "/usr/bin:/bin:/usr/local/bin", "HOME": str(Path.home()),
               "SUPABASE_URL": f"http://127.0.0.1:{server.server_address[1]}", "SUPABASE_SECRET_KEY": "test-key"}
        env["PATH"] = os.environ.get("PATH", env["PATH"])
        return subprocess.run([sys.executable, "tools/challenges/plan_set.py", f"--today={stand.today}", *args], cwd=ROOT, env=env,
                              capture_output=True, text=True, timeout=120)
    finally:
        server.shutdown()


WRITES = {"prompt_set", "challenge_set", "challenge_words_set"}


def test_a_dry_run_reads_and_says_every_row_and_writes_nothing() -> None:
    stand = Stand(dt.date(2026, 12, 26))
    run = run_plan(stand, "--dry-run")
    assert run.returncode == 0, run.stderr
    assert [name for name, _ in stand.calls] == ["prompt_list", "challenge_list", "challenge_words"]
    for week in PLAN["weeks"]:
        row = {"title": week["title"], "brief": week["brief"], "starts_on": week["starts_on"],
               "ends_on": (dt.date.fromisoformat(week["starts_on"]) + dt.timedelta(days=6)).isoformat(), "template": None,
               "seed": week["seed"], "test": False}
        assert f"ADD  week {week['seed']}: " in run.stdout
        assert f"prompt_set {json.dumps(row, ensure_ascii=False)}" in run.stdout
        assert f"challenge_words_set (on the row it makes) {json.dumps(week['words'], ensure_ascii=False)}" in run.stdout
    assert "HELD month It moves, 1 January 2027 to 31 January 2027" in run.stdout
    assert "differs in: nothing" in run.stdout and "change: nothing to change: kept as it was set" in run.stdout
    proposal = PLAN["proposals"][0]
    assert (f"the owner's to accept on the Launch board (it_moves_first_model): add \"{proposal['sentence']}\"; its brief "
            f"would read: {json.dumps(proposal['brief'], ensure_ascii=False)}") in run.stdout
    assert "8 to add, 1 held. With them, quick builds are set through 2027-02-21." in run.stdout
    assert "test-key" not in run.stdout + run.stderr and "127.0.0.1" not in run.stdout + run.stderr


def test_a_run_adds_the_weeks_and_their_words_and_never_touches_january_then_adds_nothing() -> None:
    stand = Stand(dt.date(2026, 12, 26))
    run = run_plan(stand)
    assert run.returncode == 0, run.stderr + run.stdout
    names = [name for name, _ in stand.calls]
    assert names.count("prompt_set") == 8 and names.count("challenge_words_set") == 8 and "challenge_set" not in names
    made = [p for p in stand.prompts if p["id"] > 1000]
    assert [p["seed"] for p in made] == [w["seed"] for w in PLAN["weeks"]]
    assert {i for i in stand.words} == {p["id"] for p in made}
    assert stand.months[1]["brief"] == PLAN["months"][0]["brief"] and stand.months[1]["rules"]["most_parts"] is None
    assert 110 not in stand.words
    stand.calls.clear()
    again = run_plan(stand)
    assert again.returncode == 0 and not {name for name, _ in stand.calls} & WRITES, stand.calls
    assert again.stdout.count("HELD week") == 8 and "its seed is quick build" in again.stdout


def test_a_week_sharing_a_day_with_one_set_already_is_held_and_the_rest_go_in() -> None:
    stand = Stand(dt.date(2026, 12, 26))
    stand.prompts.append({"id": 800, "title": "Set by hand", "seed": None, "starts_on": "2027-01-06", "ends_on": "2027-01-12",
                          "state": "upcoming", "test": False, "ended_at": None})
    run = run_plan(stand)
    assert run.returncode == 0, run.stderr
    assert "HELD week wheels" in run.stdout and "HELD week pets" in run.stdout
    assert "shares a day with quick build 800" in run.stdout
    assert sorted(p["seed"] for p in stand.prompts if p["id"] > 1000) == sorted(
        w["seed"] for w in PLAN["weeks"] if w["seed"] not in ("wheels", "pets"))


def test_a_dry_run_cannot_write_even_when_asked() -> None:
    db = plan_set.Database("http://127.0.0.1:9", "k", dry=True)
    for name in WRITES:
        try:
            db.rpc(name, {})
        except plan_set.Refused as said:
            assert "dry run" in str(said)
        else:
            raise AssertionError(name)
    try:
        plan_set.Database("http://127.0.0.1:9", "k", dry=False).rpc("challenge_end", {"challenge_id": 110})
    except plan_set.Refused as said:
        assert "not a function this script calls" in str(said)
    else:
        raise AssertionError("challenge_end")


def test_how_far_ahead_matches_the_launch_boards() -> None:
    d = dt.date
    cases = [
        ([], d(2026, 12, 26)),
        ([(d(2026, 12, 28), d(2027, 1, 3)), (d(2027, 1, 4), d(2027, 1, 10))], d(2026, 12, 26)),
        ([(d(2027, 1, 4), d(2027, 1, 10))], d(2026, 12, 26)),
        ([(d(2026, 12, 21), d(2026, 12, 27)), (d(2027, 1, 4), d(2027, 1, 10))], d(2026, 12, 26)),
        ([(d(2027, 1, 1), d(2027, 1, 31)), (d(2026, 12, 1), d(2026, 12, 31))], d(2026, 12, 26)),
    ]
    rows = [[{"starts_on": a.isoformat(), "ends_on": b.isoformat(), "ended_at": None} for a, b in spans] for spans, _ in cases]
    js = node("import { coveredThrough } from './api/_launch.js';"
              f"const cases = {json.dumps(rows)}; const days = {json.dumps([t.isoformat() for _, t in cases])};"
              "process.stdout.write(JSON.stringify(cases.map((rows, k) => coveredThrough(rows, days[k] + 'T12:00:00Z'))));")
    py = [plan_set.covered_through(spans, today) for spans, today in cases]
    assert js == [one.isoformat() if one else None for one in py]
    assert js == [None, "2027-01-10", None, "2026-12-27", "2027-01-31"]
