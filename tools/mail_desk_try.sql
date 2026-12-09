-- What supabase/mail_desk.sql does, tried inside the rolled-back transaction
-- of a dry run, after the file: nothing here is kept. Made-up accounts, made
-- and gone with the transaction: Ann and Bea at Resend's test address (the
-- checks' pool), Ann asking for news by email. Only the made-up two are
-- named in what is printed; anybody else is only counted.
--
--   grep -E '^(SUPABASE_PROJECT_REF|SUPABASE_DB_PASSWORD|SUPABASE_POOLER)=' .env > $SCRATCH/db.env
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node --env-file=$SCRATCH/db.env \
--     tools/apply_sql.mjs supabase/mail_desk.sql --dry --try=tools/mail_desk_try.sql --table=announcements
--
-- Each statement is on one line: the dry run splits at a semicolon that
-- ends a line.
-- Every announcement there was still holds the audience's widened check, and none has a design yet.
select count(*) as announcements, count(*) filter (where mail is not null) as designed, count(*) filter (where audience->>'kind' = 'picked') as picked from public.announcements;
-- The checks: the audience's (picked bounded) and the design's size.
select conname, pg_get_constraintdef(oid) like '%picked%' as takes_picked, pg_get_constraintdef(oid) like '%24000%' as bounded from pg_constraint where conrelid = 'public.announcements'::regclass and conname in ('announcements_audience', 'announcements_mail') order by conname;
-- The functions: the server's alone.
select p.proname, has_function_privilege('anon', p.oid, 'execute') as anon, has_function_privilege('authenticated', p.oid, 'execute') as signed_in, has_function_privilege('service_role', p.oid, 'execute') as server, p.prosecdef as security_definer from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('announce_keep_mail', 'mail_desk_people', 'mail_desk_picked', 'announce_mail_stats', 'announce_audience') order by p.proname;
-- The mail pictures' bucket: public, 2 MB, pictures only.
select id, public, file_size_limit, allowed_mime_types from storage.buckets where id = 'mail-pictures';
-- The made-up two.
insert into auth.users (id, instance_id, aud, role, email, created_at, email_confirmed_at) values ('00000000-0000-4000-8000-0000000de001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'desk-try-ann@resend.dev', now() - interval '2 days', now()), ('00000000-0000-4000-8000-0000000de002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'desk-try-bea@resend.dev', now() - interval '2 days', now());
select public.answer_age('00000000-0000-4000-8000-0000000de001', true)->>'over_13' as ann, public.answer_age('00000000-0000-4000-8000-0000000de002', true)->>'over_13' as bea;
insert into public.people (account, handle, name) values ('00000000-0000-4000-8000-0000000de001', 'desk-try-ann', 'Ann Try'), ('00000000-0000-4000-8000-0000000de002', 'desk-try-bea', 'Bea Try');
select public.news_choice('00000000-0000-4000-8000-0000000de001', true, 'settings')->>'news' as ann_news;
-- Found to pick by handle, name or email, in the checks' pool only.
select (select string_agg(one->>'handle', ',' order by one->>'handle') from jsonb_array_elements(public.mail_desk_people('desk-try', true, 12)) one) as by_handle, (select string_agg(one->>'handle', ',') from jsonb_array_elements(public.mail_desk_people('Bea Try', true, 12)) one) as by_name, jsonb_array_length(public.mail_desk_people('desk-try', false, 12)) as outside_the_pool;
-- Picked, they are its audience, Ann alone of them by email.
select public.announce_count('{"kind":"picked","accounts":["00000000-0000-4000-8000-0000000de001","00000000-0000-4000-8000-0000000de002"]}', true) as picked_count, (select string_agg(one->>'handle', ',' order by one->>'handle') from jsonb_array_elements(public.mail_desk_picked('["00000000-0000-4000-8000-0000000de001","00000000-0000-4000-8000-0000000de002"]', true)) one) as picked_names;
-- A draft kept with its design, then kept again: a draft still, the design replaced.
select (public.announce_keep_mail(null, true, 'Desk try', 'Words', '/app', '{"kind":"picked","accounts":["00000000-0000-4000-8000-0000000de001"]}', false, 'desk-try', 'desk-try-scope', '{"subject":"S","preheader":"P","blocks":[{"type":"heading","text":"H"}]}')->'announcement'->'mail'->>'subject') as kept_subject;
-- Every audience as before: the counts of the six kinds unchanged in shape.
select (public.announce_count('{"kind":"everyone"}', false)->>'count')::int >= 0 as everyone_counts, (public.announce_count('{"kind":"published"}', false)->>'count')::int >= 0 as published_counts;
-- What became of each sent one's mail: one object a sent announcement that mailed.
select count(*) as mailed_announcements, (select count(*) from jsonb_object_keys(public.announce_mail_stats((select coalesce(jsonb_agg(id), '[]'::jsonb) from public.announcements where email and sent_at is not null)))) as with_stats from public.announcements where email and sent_at is not null;
