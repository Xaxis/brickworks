"""A saved model's versions never start again (cloudserver, 2026-12-17).

supabase/account_model_lineage.sql: a name deleted and saved again goes on
from its last version (S1), a save kept already and sent again from its
base is answered as that save (S2), and the list says what ended and what
each version was made from (S3). api/models.js runs here under node against
the stand-in Supabase (tests/fixtures/billing/world.mjs), which keeps the
account's models as those functions do. What the functions themselves do is
read back from the real database in a rolled-back dry run
(tools/account_model_lineage_try.sql); here:

- a name deleted and saved again is version 2, and Free's 25 still counts it;
- a save sent again after its answer was lost, while another device built on
  it, is answered as the version it was kept as, and nothing is kept beside;
- an old delete of version 1 never takes the newer model of that name;
- the list names what ended and each row's base, and before the file is
  applied it is word for word as before;
- the file only adds, only the server may reach its tables and functions,
  and each function it replaces keeps every line of the one before but the
  three it changes, with apply_sql.mjs's guard against the earlier files.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SQL = (ROOT / "supabase/account_model_lineage.sql").read_text()

HELPERS = """
const { gzipSync } = await import('node:zlib');
const as = async (sub, email = `${sub}@example.com`) => ({ authorization: `Bearer ${await w.signIn({ sub, email })}` });
const ldr = (name, extra = '') => `0 ${name}\\n0 Name: ${name}.ldr\\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\\n${extra}`;
const save = (headers, name, base = 0, text = ldr(name)) => askModels({ method: 'POST', headers,
  body: { name, base, model: gzipSync(Buffer.from(text)).toString('base64') } });
const del = (headers, name, version) => askModels({ method: 'DELETE', headers, query: { name, version: String(version) } });
const kept = (sub) => [...(w.models.get(sub) || new Map()).keys()].sort();
const row = (sub, name) => (w.models.get(sub) || new Map()).get(name);
"""


def run(body: str, **world) -> dict | None:
    """[body] (an async function's body that returns something JSON) run in
    a fresh node process, the world set up as [world] says."""
    if shutil.which("node") is None:
        return None
    script = (
        "import { world, askModels } from './tests/fixtures/billing/world.mjs';"
        f"const w = await world({json.dumps(world)});"
        + HELPERS
        + f"const out = await (async () => {{ {body} }})();"
        "console.log(JSON.stringify(out));"
    )
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    return {**json.loads(done.stdout.strip().splitlines()[-1]), "log": done.stderr}


def test_a_name_deleted_and_saved_again_goes_on_and_free_still_counts_it() -> None:
    got = run("""
const me = await as('u-free');
for (let i = 1; i <= 25; i += 1) await save(me, `Model ${i}`);
const gone = await del(me, 'Model 7', 1);
const again = await save(me, 'Model 7', 0, ldr('Model 7', '1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\\n'));
await del(me, 'Model 8', 1);
const barn = await save(me, 'The Barn');
// Model 8 saved again would be version 2: still a model new to the account.
const past = await save(me, 'Model 8');
return { gone: gone.json, again, barn: barn.status, past, count: kept('u-free').length, has8: kept('u-free').includes('Model 8') };
""", billing="test")
    if got is None:
        return
    assert got["gone"] == {"name": "Model 7", "deleted": True}
    assert got["again"] == {"status": 200, "json": {"name": "Model 7", "version": 2, "inserted": True}}
    assert got["barn"] == 200
    assert got["past"]["status"] == 413 and got["past"]["json"]["full"] == "plan", got["past"]
    assert got["count"] == 25 and not got["has8"]


def test_a_save_sent_again_after_its_answer_was_lost_is_that_save() -> None:
    got = run("""
const me = await as('u-a3');
await save(me, 'Lost Base');
const b2 = ldr('Lost Base', '1 2 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\\n');
const second = await save(me, 'Lost Base', 1, b2);
// Another device builds on the second save.
const third = await save(me, 'Lost Base', 2, ldr('Lost Base', '1 3 0 -48 0 1 0 0 0 1 0 0 0 1 3001.dat\\n'));
const before = w.lines.get('u-a3').saves.length;
// Here the second save's answer never came: it is sent again from base 1.
const again = await save(me, 'Lost Base', 1, b2);
// New bytes from that old base are a real fork, kept beside as before.
const fork = await save(me, 'Lost Base', 1, ldr('Lost Base', '1 5 0 -72 0 1 0 0 0 1 0 0 0 1 3001.dat\\n'));
return { second: second.json, third: third.json, again, written: w.lines.get('u-a3').saves.length - before,
         fork: fork.json, kept: kept('u-a3'), version: row('u-a3', 'Lost Base').version };
""")
    if got is None:
        return
    assert got["second"] == {"name": "Lost Base", "version": 2}
    assert got["third"] == {"name": "Lost Base", "version": 3}
    assert got["again"] == {"status": 200, "json": {"name": "Lost Base", "version": 2, "same": True}}
    # The resend wrote nothing; the real fork after it is the one save kept.
    assert got["written"] == 1 and got["version"] == 3
    assert got["fork"] == {"name": "Lost Base 2", "version": 1, "inserted": True, "conflict": "Lost Base 2"}
    assert got["kept"] == ["Lost Base", "Lost Base 2"]


def test_an_old_base_or_an_old_delete_never_reaches_the_newer_model() -> None:
    got = run("""
const me = await as('u-a6');
const house = ldr('Fort');
await save(me, 'Fort', 0, house);
// Elsewhere: deleted, and a new model saved under the name.
await del(me, 'Fort', 1);
const kart = await save(me, 'Fort', 0, ldr('Fort', '1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\\n'));
// A device that slept through it saves its edit of the house, from base 1 (A6) ...
const edit = await save(me, 'Fort', 1, ldr('Fort', '1 2 40 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\\n'));
// ... and an old delete of version 1 comes back from a stale copy (A7).
const stale = await del(me, 'Fort', 1);
// The house itself saved again from base 0 is not taken for the deleted version 1 (F2).
const houseAgain = await save(me, 'Fort', 0, house);
return { kart: kart.json, edit: edit.json, stale: stale.json, houseAgain: houseAgain.json, kept: kept('u-a6'),
         fort: row('u-a6', 'Fort').version };
""")
    if got is None:
        return
    assert got["kart"] == {"name": "Fort", "version": 2, "inserted": True}
    assert got["edit"] == {"name": "Fort 2", "version": 1, "inserted": True, "conflict": "Fort 2"}
    assert got["stale"] == {"name": "Fort", "kept": 2}
    assert got["houseAgain"]["name"] == "Fort 3" and not got["houseAgain"].get("same"), got["houseAgain"]
    # The kart, the device's edit and the house: each kept, none replaced.
    assert got["kept"] == ["Fort", "Fort 2", "Fort 3"] and got["fort"] == 2


def test_the_list_says_what_ended_and_what_each_version_was_made_from() -> None:
    got = run("""
const me = await as('u-list');
await save(me, 'Castle');
await save(me, 'Castle', 1, ldr('Castle', '1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\\n'));
await save(me, 'Barn');
await del(me, 'Barn', 1);
await save(me, 'Old');
await del(me, 'Old', 1);
await save(me, 'Old');
const list = (await askModels({ headers: me })).json;
return { list };
""")
    if got is None:
        return
    rows = {one["name"]: one for one in got["list"]["models"]}
    assert rows["Castle"]["version"] == 2 and rows["Castle"]["base"] == 1
    assert rows["Old"]["version"] == 2 and rows["Old"]["base"] == 0
    ended = got["list"]["ended"]
    assert [(one["name"], one["version"]) for one in ended] == [("Old", 1), ("Barn", 1)], ended
    assert all(isinstance(one["at"], str) and one["at"] for one in ended)
    # The old keys as they were.
    assert set(rows["Castle"]) == {"name", "version", "parts", "bytes", "sum", "saved_at", "base"}
    assert set(got["list"]) == {"models", "kept", "ended"}


def test_before_the_file_is_applied_the_list_is_as_it_was() -> None:
    got = run("""
w.noLineageSql = true;
const me = await as('u-before');
await save(me, 'Castle');
const list = (await askModels({ headers: me })).json;
return { list };
""")
    if got is None:
        return
    assert set(got["list"]) == {"models", "kept"}
    assert set(got["list"]["models"][0]) == {"name", "version", "parts", "bytes", "sum", "saved_at"}
    # Not an error worth a line in the log: the file is simply not there yet.
    assert "lineage" not in got["log"], got["log"]


def test_a_lineage_that_could_not_be_read_says_so() -> None:
    got = run("""
w.lineageDown = true;
const me = await as('u-down');
await save(me, 'Castle');
const list = await askModels({ headers: me });
return { list };
""")
    if got is None:
        return
    # Applied but not read: ended null with why, never left out, so a client
    # takes no delete from the list's silence (the review's F5); the rows as
    # ever, their base not known.
    assert got["list"]["status"] == 200
    body = got["list"]["json"]
    assert body["ended"] is None and "could not be read" in body["ended_why"], body
    assert [one["base"] for one in body["models"]] == [None]
    assert body["models"][0]["name"] == "Castle" and body["models"][0]["version"] == 1
    assert "models: lineage not read" in got["log"]


def code(text: str) -> str:
    """[text] without its SQL comments."""
    return "\n".join(line.split("--", 1)[0] for line in text.splitlines())


def function(text: str, name: str) -> str:
    start = text.index(f"create or replace function public.{name}(")
    return text[start:text.index("\n$$;", start)]


def test_the_file_only_adds_and_only_the_server_reaches_it() -> None:
    plain = code(SQL)
    lowered = plain.lower()
    for word in (r"\bdrop\b", r"\btruncate\b", r"\brename\b", r"alter column", r"create policy", r"\bgrant\b[^;]*\bto\s+(anon|authenticated|public)\b"):
        assert not re.search(word, lowered), word
    # Its only alters turn row security on, for its own two tables.
    assert re.findall(r"alter table ([a-z_.]+) ([a-z ]+);", lowered) == [
        ("public.account_model_ends", "enable row level security"),
        ("public.account_model_saves", "enable row level security")]
    for table in ("account_model_ends", "account_model_saves"):
        assert f"create table if not exists public.{table} (" in plain
        assert f"revoke all on table public.{table} from anon, authenticated, public;" in plain
        assert f"grant all on table public.{table} to service_role;" in plain
    made = re.findall(r"create or replace function public\.([a-z_]+)\(", plain)
    assert made == ["save_account_model", "save_account_model_within", "save_account_model_any",
                    "delete_account_model", "account_model_lineage"]
    signatures = {
        "save_account_model": "uuid, text, integer, text, integer, integer, text",
        "save_account_model_within": "uuid, text, integer, text, integer, integer, text, integer",
        "save_account_model_any": "uuid, text, integer, text, integer, integer, text",
        "delete_account_model": "uuid, text, integer",
        "account_model_lineage": "uuid",
    }
    for name, args in signatures.items():
        signature = re.escape(f"public.{name}({args})")
        assert re.search(rf"revoke all on function {signature}\s+from public, anon, authenticated;", plain), name
        assert re.search(rf"grant execute on function {signature}\s+to service_role;", plain), name
        assert "security definer" in function(SQL, name) and "set search_path = ''" in function(SQL, name), name
    # Every writer of the two tables under the account's one lock, taken first.
    lock = "pg_advisory_xact_lock(pg_catalog.hashtextextended('account_models ' || p_owner::text, 0))"
    for name in ("save_account_model", "save_account_model_any", "delete_account_model"):
        body = code(function(SQL, name))
        assert body.index(lock) < min(body.index(m) for m in ("public.account_model_saves", "public.account_model_ends")
                                      if m in body), name
    # A model new to the account is the one save_account_model inserted, whatever its version.
    within = code(function(SQL, "save_account_model_within"))
    assert "(kept ->> 'inserted')" in within and "'version')::integer = 1" not in within
    assert "notify pgrst, 'reload schema';" in plain


# The lines of each function the file replaces that it changes, every other
# line kept, in order: the bodies of the earlier files, which were
# production's own on 2026-12-17 (pg_get_functiondef, read only).
CHANGED = {
    "save_account_model": ("account_models.sql", [
        "values (p_owner, free, 1, p_model, p_raw_bytes, p_parts, p_sum);",
        "return jsonb_build_object('name', free, 'version', 1)"]),
    "save_account_model_any": ("account_models_any.sql", [
        "values (p_owner, free, 1, p_model, p_raw_bytes, p_parts, p_sum);",
        "return jsonb_build_object('name', free, 'version', 1)"]),
    "save_account_model_within": ("account_models_plan.sql", [
        "if p_most is not null and (kept ->> 'version')::integer = 1"]),
    "delete_account_model": ("account_models_delete.sql", []),
}


def test_each_replaced_function_keeps_every_line_of_the_one_before() -> None:
    later = [row.split("\t") for row in (ROOT / "supabase/later.tsv").read_text().splitlines()
             if row.strip() and not row.startswith("#")]
    for name, (source, changed) in CHANGED.items():
        theirs = [line.strip() for line in function((ROOT / "supabase" / source).read_text(), name).splitlines()
                  if line.strip()]
        mine = [line.strip() for line in function(SQL, name).splitlines() if line.strip()]
        assert all(line in theirs for line in changed), name
        at = 0
        for line in theirs:
            if line in changed:
                assert line not in mine, (name, line)
                continue
            # Its header on one line or several, the same words.
            assert line in mine[at:], (name, line)
            at = mine.index(line, at) + 1
        # apply_sql.mjs refuses the earlier file over this one, by words only this one has.
        rows = [row for row in later if row[:3] == [source, name, "account_model_lineage.sql"]]
        assert len(rows) == 1, name
        mark = rows[0][3]
        assert mark in function(SQL, name) and mark not in function((ROOT / "supabase" / source).read_text(), name)
