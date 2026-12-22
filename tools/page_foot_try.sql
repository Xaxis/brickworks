-- What supabase/page_foot.sql's page_model answers, tried inside the rolled-back
-- transaction of a dry run on the live database: nothing here is kept.
--
--   set -a; . ./.env; set +a
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node tools/apply_sql.mjs supabase/page_foot.sql --dry --try=tools/page_foot_try.sql > OUT
--   node tools/page_draws_compare.mjs OUT
--
-- The five listed models of the sitemap's pages; the compare asks PostgREST every read
-- as the page did and says whether each answer is the same.
select m.id as model, public.page_model(m.id) as reads
  from (values ('oEnn3DevTk'), ('Ly3sqTawCS'), ('aWxeVoBLKr'), ('fshBPgi7wn'), ('qT7YMGiaAy')) m(id);
-- A model that is not there: its directory answer alone.
select public.page_model('noSuchMdl0') as none;
-- Nobody but the server may ask it, and it reads as its caller.
select p.provolatile as volatile, p.prosecdef as definer, p.proacl::text as acl
  from pg_proc p where p.oid = 'public.page_model(text, integer)'::regprocedure;
