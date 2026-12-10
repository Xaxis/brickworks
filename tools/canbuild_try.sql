-- What supabase/canbuild.sql does, tried inside the rolled-back
-- transaction of a dry run: nothing here is kept.
--
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node --env-file=.env \
--     tools/apply_sql.mjs supabase/canbuild.sql --dry --try=tools/canbuild_try.sql --table=owned_shares
--
-- Two made-up accounts at Resend test addresses, made and gone with the
-- transaction. Each statement is on one line: the dry run splits at a
-- semicolon that ends a line.
--
--   Three real listed models with their needs counted (A, B, C, the first
--   three by id of 20 to 400 pieces). Ada's pool: every lot of A, half of
--   each lot of B (rounded down), none of C, and 999 of a part none of
--   them needs. Bob has no pool.
insert into auth.users (id, instance_id, aud, role, email) values ('00000000-0000-4000-8000-0000000000c1', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'canbuild-try-ada@resend.dev'), ('00000000-0000-4000-8000-0000000000c2', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'canbuild-try-bob@resend.dev');
create temp table try_models on commit drop as select k.model, k.pieces, row_number() over (order by k.model) as n from public.model_needs_kept k join public.shared_models m on m.id = k.model where m.published and m.listed and not m.barred and not m.test and m.wip_at is null and k.pieces between 20 and 400 order by k.model limit 3;
select n, model, pieces from try_models order by n;
select public.owned_keep_pool('00000000-0000-4000-8000-0000000000c1', (select jsonb_agg(jsonb_build_object('part', x.part, 'colour', x.colour, 'qty', x.qty)) from (select n.part, n.colour, sum(case when t.n = 1 then n.qty else n.qty / 2 end) as qty from public.model_needs n join try_models t on t.model = n.model and t.n in (1, 2) group by n.part, n.colour having sum(case when t.n = 1 then n.qty else n.qty / 2 end) > 0 union all select 'canbuild-none', 0, 999) x), '{}', 2) as "Ada's pool kept";
-- Ada's shares: A whole, B about half, C what A's and B's lots give it; the same numbers gallery_models gives her cards.
select public.owned_shares_of('00000000-0000-4000-8000-0000000000c1', (select array_agg(model order by n) from try_models)) as "Ada: A, B, C";
select t.n, t.model, (s.v->>'pieces')::int as pieces, (s.v->>'have')::int as have, (s.v->>'shaped')::int as shaped, (g.card->'owned'->>'pieces')::int as gallery_pieces, (g.card->'owned'->>'have')::int as gallery_have, (s.v->>'have')::int = (g.card->'owned'->>'have')::int and (s.v->>'pieces')::int = (g.card->'owned'->>'pieces')::int as same from try_models t cross join lateral (select public.owned_shares_of('00000000-0000-4000-8000-0000000000c1', array[t.model])->t.model as v) s left join lateral (select c as card from public.gallery_models(jsonb_build_object('pool', '00000000-0000-4000-8000-0000000000c1', 'sort', 'owned', 'size', 49)) c where c->>'id' = t.model) g on true order by t.n;
-- The same numbers over every listed model the gallery counts for her (its first 49 by share): how many differ (0).
select count(*) as gallery_cards, count(*) filter (where (public.owned_shares_of('00000000-0000-4000-8000-0000000000c1', array[c->>'id'])->(c->>'id')->>'have')::int is distinct from (c->'owned'->>'have')::int) as differ from public.gallery_models(jsonb_build_object('pool', '00000000-0000-4000-8000-0000000000c1', 'sort', 'owned', 'size', 49)) c where c->'owned'->>'pieces' is not null;
-- Kept: one row a model asked, at the pool's and the needs' times.
select count(*) as kept_rows, bool_and(s.pool_at = (select at from public.collection_pools_kept where owner = '00000000-0000-4000-8000-0000000000c1')) as at_the_pool, bool_and(s.needs_at = k.at) as at_the_needs from public.owned_shares s join public.model_needs_kept k on k.model = s.model where s.owner = '00000000-0000-4000-8000-0000000000c1';
-- Answered from what is kept while both times hold: a kept row changed by hand is what comes back (A said 1 here).
update public.owned_shares set have = 1, shaped = 1 where owner = '00000000-0000-4000-8000-0000000000c1' and model = (select model from try_models where n = 1);
select public.owned_shares_of('00000000-0000-4000-8000-0000000000c1', (select array_agg(model) from try_models where n = 1)) as "A from what is kept";
-- The collection changed (freshPool counts the pool again, a later at): counted again, A whole again.
update public.collection_pools_kept set at = at + interval '1 second' where owner = '00000000-0000-4000-8000-0000000000c1';
select public.owned_shares_of('00000000-0000-4000-8000-0000000000c1', (select array_agg(model) from try_models where n = 1)) as "A after the pool moved";
-- The model changed (owned_keep_needs counts its needs again, a later at): counted again.
update public.owned_shares set have = 1, shaped = 1 where owner = '00000000-0000-4000-8000-0000000000c1' and model = (select model from try_models where n = 1);
update public.model_needs_kept set at = at + interval '1 second' where model = (select model from try_models where n = 1);
select public.owned_shares_of('00000000-0000-4000-8000-0000000000c1', (select array_agg(model) from try_models where n = 1)) as "A after its needs moved";
-- Bob, with no pool: nothing, and nothing of Ada's. A model never counted, and one that is no model: not in the answer.
select public.owned_shares_of('00000000-0000-4000-8000-0000000000c2', (select array_agg(model) from try_models)) as "Bob: none", public.owned_shares_of('00000000-0000-4000-8000-0000000000c1', array['NoSuchMdl0', 'x']) as "Ada: no such models";
-- Her pool forgotten (collection emptied): her kept shares go at her next ask.
select public.owned_forget_pool('00000000-0000-4000-8000-0000000000c1') as forgotten;
select public.owned_shares_of('00000000-0000-4000-8000-0000000000c1', (select array_agg(model) from try_models)) as "Ada after forgetting";
select count(*) as kept_left from public.owned_shares where owner = '00000000-0000-4000-8000-0000000000c1';
-- Who may call it: the service role alone; nobody may read the table.
select p.proname, has_function_privilege('anon', p.oid, 'execute') as anon, has_function_privilege('authenticated', p.oid, 'execute') as authenticated, has_function_privilege('service_role', p.oid, 'execute') as service_role from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'owned_shares_of';
select has_table_privilege('anon', 'public.owned_shares', 'select') as anon_reads, has_table_privilege('authenticated', 'public.owned_shares', 'select') as authenticated_reads, has_table_privilege('service_role', 'public.owned_shares', 'select') as service_role_reads;
-- How long a feed's 24 models take, counted from nothing (a pool of every listed model's needs at once).
select public.owned_keep_pool('00000000-0000-4000-8000-0000000000c1', (select jsonb_agg(jsonb_build_object('part', x.part, 'colour', x.colour, 'qty', x.qty)) from (select n.part, n.colour, sum(n.qty) as qty from public.model_needs n join try_models t on t.model = n.model group by n.part, n.colour) x), '{}', 2) as "Ada's pool again";
explain (analyze, costs off, timing off, summary on) select public.owned_shares_of('00000000-0000-4000-8000-0000000000c1', (select array_agg(k.model) from (select model from public.model_needs_kept order by pieces desc limit 24) k));
-- And again, every one kept: the feed scrolled back to.
explain (analyze, costs off, timing off, summary on) select public.owned_shares_of('00000000-0000-4000-8000-0000000000c1', (select array_agg(k.model) from (select model from public.model_needs_kept order by pieces desc limit 24) k));
select count(*) as kept_rows_after_24 from public.owned_shares where owner = '00000000-0000-4000-8000-0000000000c1'
