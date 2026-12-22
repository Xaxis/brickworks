-- What supabase/page_shelves.sql answers, tried inside the rolled-back transaction of a
-- dry run on the live database: nothing here is kept (its one write, challenge_settle_due,
-- rolled back with the rest).
--
--   set -a; . ./.env; set +a
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node tools/apply_sql.mjs supabase/page_shelves.sql --dry --try=tools/page_shelves_try.sql > OUT
--   node tools/page_draws_compare.mjs OUT      (it asks no read that writes: challenge_settle_due)
--
-- The shelves as everybody is shown them, and as the checks' are (tests=1).
select 'everybody' as shelves, public.page_shelves(false) as reads;
select 'tests' as shelves, public.page_shelves(true) as reads;
-- Nobody but the server may ask it.
select p.provolatile as volatile, p.prosecdef as definer, p.proacl::text as acl
  from pg_proc p where p.oid = 'public.page_shelves(boolean)'::regprocedure;
