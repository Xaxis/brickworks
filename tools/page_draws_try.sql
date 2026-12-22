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
-- Talk's threads, a page of each.
select t.n as thread, public.page_talk_thread(t.n, 1, false) as reads
  from (values (152::bigint), (17), (16), (15), (10)) t(n);
-- Talk's lists: all its threads, and each board's.
select coalesce(b.board, 'all') as list, public.page_talk_list(b.board, 1, false) as reads
  from (values (null::text), ('show'), ('help'), ('ideas'), ('challenges'), ('news')) b(board);
-- People's pages: the two in the sitemap, the second page of one, and a handle nobody has.
select h.handle as profile, public.page_profile(h.handle, h.page, false) as reads
  from (values ('brickworks', 1), ('brickmanbill', 1), ('brickmanbill', 2)) h(handle, page);
select public.page_profile('nobody-has-this', 1, false) as no_profile;
-- The public list in the sitemap, its first page and its second.
select l.id as list_page, public.page_list(l.id, l.page, false) as reads
  from (values ('yLjjURDRpc', 1), ('yLjjURDRpc', 2)) l(id, page);
-- A thread that is not there.
select public.page_talk_thread(999999999, 1, false) as no_thread;
-- A model that is not there: its directory answer alone.
select public.page_model('noSuchMdl0') as none;
-- Nobody but the server may ask it.
select has_function_privilege('anon', 'public.page_model(text, integer)', 'execute') as anon,
       has_function_privilege('authenticated', 'public.page_model(text, integer)', 'execute') as authenticated,
       has_function_privilege('service_role', 'public.page_model(text, integer)', 'execute') as service_role,
       has_function_privilege('anon', 'public.page_talk_thread(bigint, integer, boolean)', 'execute') as talk_anon,
       has_function_privilege('service_role', 'public.page_talk_thread(bigint, integer, boolean)', 'execute') as talk_service_role
