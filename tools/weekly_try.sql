-- What supabase/weekly.sql does, tried inside the rolled-back transaction of
-- a dry run, after the file: nothing here is kept. Made-up accounts, made and
-- gone with the transaction: Ann and Bea at Resend's test address (the
-- checks' pool), Ann ticking the box at sign-up (news by email), Bea not.
-- Only the made-up two are named in what is printed; anybody else is only
-- counted.
--
--   grep -E '^(SUPABASE_PROJECT_REF|SUPABASE_DB_PASSWORD|SUPABASE_POOLER)=' .env > $SCRATCH/db.env
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node --env-file=$SCRATCH/db.env \
--     tools/apply_sql.mjs supabase/weekly.sql --dry --try=tools/weekly_try.sql --table=announcements
--
-- Each statement is on one line: the dry run splits at a semicolon that
-- ends a line.
-- Every announcement there was still holds the audience's widened check.
select count(*) as announcements, count(*) filter (where audience->>'kind' = 'news') as to_news from public.announcements;
-- The check: news taken, picked still bounded.
select conname, pg_get_constraintdef(oid) like '%''news''%' as takes_news, pg_get_constraintdef(oid) like '%picked%' as takes_picked from pg_constraint where conrelid = 'public.announcements'::regclass and conname = 'announcements_audience';
-- The function: the server's alone.
select p.proname, has_function_privilege('anon', p.oid, 'execute') as anon, has_function_privilege('authenticated', p.oid, 'execute') as signed_in, has_function_privilege('service_role', p.oid, 'execute') as server, p.prosecdef as security_definer from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = 'announce_audience';
-- The made-up two.
insert into auth.users (id, instance_id, aud, role, email, created_at, email_confirmed_at) values ('00000000-0000-4000-8000-0000000ee001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'weekly-try-ann@resend.dev', now() - interval '2 days', now()), ('00000000-0000-4000-8000-0000000ee002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'weekly-try-bea@resend.dev', now() - interval '2 days', now());
select public.news_choice('00000000-0000-4000-8000-0000000ee001', true, 'settings')->>'news' as ann_ticked, public.news_choice('00000000-0000-4000-8000-0000000ee002')->>'news' as bea_ticked;
-- The news audience: Ann in it, Bea not.
select exists (select 1 from public.announce_audience('{"kind":"news"}', true) a where a = '00000000-0000-4000-8000-0000000ee001') as ann_in, exists (select 1 from public.announce_audience('{"kind":"news"}', true) a where a = '00000000-0000-4000-8000-0000000ee002') as bea_in;
-- A draft to them is kept; a kind nobody knows is still refused.
select (public.announce_keep_mail(null, true, 'This week try', 'Words', '/', '{"kind":"news"}', false, 'weekly-try', 'weekly-try-scope', null)->'announcement'->'audience'->>'kind') as kept_kind;
-- Every audience as before: the counts of the other kinds unchanged in shape, and the real news audience counted.
select (public.announce_count('{"kind":"everyone"}', false)->>'count')::int >= 0 as everyone_counts, (public.announce_count('{"kind":"published"}', false)->>'count')::int >= 0 as published_counts, (public.announce_count('{"kind":"news"}', false)->>'count')::int as news_now, (public.announce_count('{"kind":"news"}', false)->>'mail')::int as news_mailable;
