-- What supabase/account_model_lineage.sql does, read back inside the
-- rolled-back transaction of a dry run: nothing here is kept. Every save is
-- the shared test account's (the checks' own, which keeps its models in the
-- browser: api/models.js answers it 409), under names no one else uses.
--
--   set -a; . ./.env; set +a
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node tools/apply_sql.mjs supabase/account_model_lineage.sql --dry \
--       --try=tools/account_model_lineage_try.sql --table=account_model_ends
--
-- Each statement is on one line: the dry run splits at a semicolon that ends
-- a line. One write a statement, read back in the next, so each read sees
-- it. The helpers are temporary functions (pg_temp), gone with the
-- transaction. A save's "file" is a stand-in text, its sum that text's
-- SHA-256, as api/models.js sends them.
create function pg_temp.me() returns uuid language sql stable as $f$ select id from auth.users where email = 'delivered+brickworks-tests@resend.dev' $f$;
create function pg_temp.sum(t text) returns text language sql immutable as $f$ select encode(sha256(convert_to(t, 'UTF8')), 'hex') $f$;
create function pg_temp.save(p_name text, p_base integer, t text) returns jsonb language sql as $f$ select public.save_account_model(pg_temp.me(), p_name, p_base, 'H4sIAAAA-' || md5(t), 100, 1, pg_temp.sum(t)) $f$;
create function pg_temp.save_any(p_name text, p_base integer, t text) returns jsonb language sql as $f$ select public.save_account_model_any(pg_temp.me(), p_name, p_base, 'H4sIAAAA-' || md5(t), 100, 1, pg_temp.sum(t)) $f$;
create function pg_temp.within(p_name text, p_base integer, t text, most integer) returns jsonb language sql as $f$ select public.save_account_model_within(pg_temp.me(), p_name, p_base, 'H4sIAAAA-' || md5(t), 100, 1, pg_temp.sum(t), most) $f$;
create function pg_temp.del(p_name text, v integer) returns jsonb language sql as $f$ select public.delete_account_model(pg_temp.me(), p_name, v) $f$;
create function pg_temp.attempt(q text) returns jsonb language plpgsql as $f$ declare r jsonb; begin execute q into r; return r; exception when others then return jsonb_build_object('raised', sqlerrm); end $f$;
create function pg_temp.rows_like(prefix text) returns text language sql as $f$ select coalesce(string_agg(m.name || ' v' || m.version || ' ' || left(m.sum, 8), ', ' order by m.name), 'none') from public.account_models m where m.owner = pg_temp.me() and m.name like prefix || '%' $f$;
create function pg_temp.models() returns bigint language sql as $f$ select count(*) from public.account_models m where m.owner = pg_temp.me() $f$;
create function pg_temp.saves_of(p_name text) returns bigint language sql as $f$ select count(*) from public.account_model_saves s where s.owner = pg_temp.me() and s.name = p_name $f$;
-- Where it starts: the test account and what it keeps (the new tables empty).
select (pg_temp.me() is not null) as "the test account is there", pg_temp.models() as "its models", (select count(*) from public.account_model_ends) as "ends, all accounts", (select count(*) from public.account_model_saves) as "saves, all accounts";
select left(pg_temp.sum('house'), 8) as house, left(pg_temp.sum('kart'), 8) as kart, left(pg_temp.sum('b2'), 8) as b2, left(pg_temp.sum('b3'), 8) as b3;
-- S1. A name deleted at version 1 and saved anew goes on at version 2, never 1 again.
select pg_temp.save('Try Line A', 0, 'house') as "S1: the house, new: v1, inserted";
select pg_temp.del('Try Line A', 1) as "S1: deleted at v1";
select e.version as "its end", e.ended_at is not null as "and when" from public.account_model_ends e where e.owner = pg_temp.me() and e.name = 'Try Line A';
select pg_temp.save('Try Line A', 0, 'kart') as "S1: a new model (the kart) under the name: v2, inserted";
-- A6. The device that slept through it still holds v1 of the house: its edit, from base 1, is kept beside, and the kart is not replaced.
select pg_temp.save('Try Line A', 1, 'house, edited') as "A6: the old device's edit, from base 1";
select pg_temp.rows_like('Try Line A') as "A6 rows: the kart still v2, the edit beside";
-- A7. An old delete of version 1, sent again from a stale copy: answered kept, and the kart stays.
select pg_temp.del('Try Line A', 1) as "A7: an old delete of v1 sent again";
select pg_temp.rows_like('Try Line A') as "A7 rows: the kart still v2";
-- S2 and A3. A save's answer lost, another device builds on it, the save sent again: that save (v2), nothing written.
select pg_temp.save('Try Line B', 0, 'b1') as "b1";
select pg_temp.save('Try Line B', 1, 'b2') as "b2 from v1 (its answer lost on the way)";
select pg_temp.save('Try Line B', 2, 'b3') as "b3 from v2, elsewhere";
select pg_temp.saves_of('Try Line B') as "saves of B before", pg_temp.models() as "models before";
select pg_temp.save('Try Line B', 1, 'b2') as "A3: b2 from v1 sent again";
select pg_temp.saves_of('Try Line B') as "saves of B after (as before)", pg_temp.models() as "models after (as before)", pg_temp.rows_like('Try Line B') as "rows: B v3 = b3, no B 2";
-- A save from the version there is no resend, it is a save over it: b4 from v3, v4.
select pg_temp.save('Try Line B', 3, 'b4') as "b4 from v3: v4";
-- A5 and A1, real forks: new bytes from an older version are still kept beside, as before.
select pg_temp.save('Try Line B', 2, 'b3, other tab') as "A5: new bytes from v2 while v4 is there";
select pg_temp.rows_like('Try Line B') as "A5 rows: B v4 and the fork beside";
select pg_temp.save('Try Line B', 2, 'b3, other tab') as "the same fork sent again: that copy, same";
-- F2. The house saved again after its delete is never taken for the deleted v1.
select pg_temp.save('Try Line C', 0, 'house') as "C: the house, v1";
select pg_temp.del('Try Line C', 1) as "C deleted at v1";
select pg_temp.save('Try Line C', 0, 'kart') as "C: the kart under the name, v2";
select pg_temp.save('Try Line C', 0, 'house') as "F2: the house from base 0 again (a match of the deleted v1 would answer same v1)";
select pg_temp.rows_like('Try Line C') as "F2 rows: the kart v2, the house beside";
select pg_temp.save('Try Line D', 0, 'house') as "D: the house, v1";
select pg_temp.del('Try Line D', 1) as "D deleted at v1";
select pg_temp.save('Try Line D', 0, 'house') as "F2: the same house saved anew: v2, inserted, not same v1";
-- The Free count (save_account_model_within): a name deleted and saved again counts as new to the account, whatever its version.
create temp table try_full as select pg_temp.models()::int + 1 as most;
select pg_temp.within('Try Free 1', 0, 'f1', (select most from try_full)) as "Free: one more, to the limit";
select (select most from try_full) as "the limit", pg_temp.models() as "models";
select pg_temp.attempt(format('select pg_temp.within(%L, 0, %L, %s)', 'Try Free 2', 'f2', (select most from try_full))) as "Free: one past the limit: refused";
select pg_temp.del('Try Free 1', 1) as "Free: a delete makes room";
select pg_temp.within('Try Free 1', 0, 'f1 anew', (select most from try_full)) as "Free: the name saved again fills it: v2, inserted";
select pg_temp.del('Try Line D', 2) as "Free: D deleted at v2";
select pg_temp.within('Try Free 3', 0, 'f3', (select most from try_full)) as "Free: another model fills the room";
select pg_temp.attempt(format('select pg_temp.within(%L, 0, %L, %s)', 'Try Line D', 'house', (select most from try_full))) as "Free: D saved anew at v3 (which version = 1 would not count): refused";
select pg_temp.within('Try Free 1', 2, 'f1 edited', (select most from try_full)) as "Free: a save over one it has, at the limit: kept";
select pg_temp.within('Try Free 1', 3, 'f1 edited', (select most from try_full)) as "Free: the same again: same";
select pg_temp.models() - (select most from try_full) as "Free: models past the limit (0)", pg_temp.rows_like('Try Line D') as "D: none";
-- save_account_model_any keeps the same rules.
select pg_temp.save_any('Try Any L', 0, 'l1') as "any: l1, v1";
select pg_temp.del('Try Any L', 1) as "any: deleted at v1";
select pg_temp.save_any('Try Any L', 0, 'l1 anew') as "any: saved anew, v2";
select pg_temp.save_any('Try Any L', 2, 'l3') as "any: l3 from v2 (its answer lost)";
select pg_temp.save_any('Try Any L', 3, 'l4') as "any: l4 from v3, elsewhere";
select pg_temp.save_any('Try Any L', 2, 'l3') as "any: l3 sent again: same v3";
select pg_temp.save_any('Try Any L', 1, 'l old') as "any: an edit from the deleted v1: beside";
select pg_temp.rows_like('Try Any L') as "any rows: L v4 = l4, the old edit beside";
-- Kept: the newest 50 saves of a model, without the file.
select count(*) as "60 saves of one model, each over the last", max((r ->> 'version')::int) as "its last version" from (select pg_temp.save('Try Many', g - 1, 'many ' || g) as r from generate_series(1, 60) g) x;
select count(*) as "saves kept of it", min(s.version) as "the oldest kept", max(s.version) as "the newest" from public.account_model_saves s where s.owner = pg_temp.me() and s.name = 'Try Many';
-- S3. The list's ended and base (account_model_lineage).
select e as "ended (newest first)" from jsonb_array_elements(public.account_model_lineage(pg_temp.me()) -> 'ended') e;
select public.account_model_lineage(pg_temp.me()) -> 'bases' -> 'Try Line B' as "B: v4 from v3", public.account_model_lineage(pg_temp.me()) -> 'bases' -> 'Try Line A 2' as "A 2, kept beside: from none of its own", public.account_model_lineage(pg_temp.me()) -> 'bases' -> 'Try Line A' as "A: the kart, new", public.account_model_lineage(pg_temp.me()) -> 'bases' -> 'Try Free 1' as "Free 1: v3 from v2";
-- What is kept goes with the account: each table's rows are deleted with its auth.users row (web/privacy.html).
select c.conrelid::regclass::text as "table", c.confrelid::regclass::text as "references", c.confdeltype = 'c' as "deleted with the account", (select string_agg(a.attname, ', ' order by a.attnum) from pg_attribute a where a.attrelid = c.conrelid and a.attnum > 0 and not a.attisdropped) as "columns kept" from pg_constraint c where c.contype = 'f' and c.conrelid in ('public.account_model_ends'::regclass, 'public.account_model_saves'::regclass, 'public.account_models'::regclass) order by 1;
-- What this run left, then nothing for the keys a page holds.
select (select count(*) from public.account_model_ends e where e.owner = pg_temp.me()) as "ends", (select count(*) from public.account_model_saves s where s.owner = pg_temp.me()) as "saves", pg_temp.models() as "models";
select c.relname as "table", c.relrowsecurity as rls, has_table_privilege('anon', c.oid, 'select') as anon_reads, has_table_privilege('authenticated', c.oid, 'select') as authenticated_reads, has_table_privilege('authenticated', c.oid, 'insert') as authenticated_writes, has_table_privilege('service_role', c.oid, 'select,insert,update,delete') as server_all, (select count(*) from pg_policies p where p.schemaname = 'public' and p.tablename = c.relname) as policies from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public' and c.relname in ('account_model_ends', 'account_model_saves') order by 1;
select p.proname as "function", has_function_privilege('anon', p.oid, 'execute') as anon_run, has_function_privilege('authenticated', p.oid, 'execute') as authenticated_run, has_function_privilege('service_role', p.oid, 'execute') as server_runs, p.prosecdef as definer, array_to_string(p.proconfig, ' ') as config from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname in ('save_account_model', 'save_account_model_within', 'save_account_model_any', 'delete_account_model', 'account_model_lineage', 'account_models_kept') order by 1;
select public.client_exposure() -> 'bad' as "what a page's key could reach that it should not (none)", (select count(*) from jsonb_array_elements(public.client_exposure() -> 'tables') t where t ->> 'name' like 'account_model%') as "account tables it checked";
