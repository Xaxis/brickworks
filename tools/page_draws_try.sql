-- What supabase/page_draws.sql answers, tried inside the rolled-back transaction of a
-- dry run on the live database: nothing here is kept.
--
--   set -a; . ./.env; set +a
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node tools/apply_sql.mjs supabase/page_draws.sql --dry --try=tools/page_draws_try.sql > OUT
--   node tools/page_draws_compare.mjs OUT
--
-- Five listed models' reads; the compare asks PostgREST every one of them as the page
-- did and says whether each answer is the same.
select m.id as model, public.page_model(m.id) as reads
  from (values ('oEnn3DevTk'), ('Ly3sqTawCS'), ('aWxeVoBLKr'), ('fshBPgi7wn'), ('qT7YMGiaAy')) m(id);
-- A model that is not there: its directory answer alone.
select public.page_model('noSuchMdl0') as none;
-- Nobody but the server may ask it.
select has_function_privilege('anon', 'public.page_model(text, integer)', 'execute') as anon,
       has_function_privilege('authenticated', 'public.page_model(text, integer)', 'execute') as authenticated,
       has_function_privilege('service_role', 'public.page_model(text, integer)', 'execute') as service_role
