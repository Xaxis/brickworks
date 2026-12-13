-- What supabase/hostdesk.sql does, tried inside the rolled-back transaction
-- of a dry run: nothing here is kept. Made-up accounts at Resend's test
-- addresses (the checks' pool), made and gone with the transaction: Ada, a
-- newcomer; Bo, who shared a model; Oz, the console's owner here (never the
-- real owner); and Eve at example.com (everyone else's pool).
--
--   set -a; . ./.env; set +a
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node tools/apply_sql.mjs supabase/hostdesk.sql --dry --try=tools/hostdesk_try.sql
--
-- Each statement is on one line: the dry run splits at a semicolon that
-- ends a line. Inside one transaction now() never moves, so Ada's and Bo's
-- acts are moved back in time after they are made, and Oz's answers stay at
-- now(), after them.
create function pg_temp.tries(statement text) returns text language plpgsql as $$ begin execute statement; return 'allowed'; exception when others then return 'refused: ' || sqlerrm; end $$;
grant execute on function pg_temp.tries(text) to anon, authenticated, service_role;
-- Row security on, no policy; the server's key alone reads and writes the three tables.
select c.relname, c.relrowsecurity as row_security, (select count(*) from pg_policies p where p.tablename = c.relname) as policies, has_table_privilege('anon', c.oid, 'select') as anon_reads, has_table_privilege('authenticated', c.oid, 'select') as signed_in_reads, has_table_privilege('service_role', c.oid, 'select') as server_reads, has_table_privilege('service_role', c.oid, 'insert') as server_writes from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname in ('first_marks', 'welcome_notes', 'remix_thanks') order by c.relname;
-- admin_firsts is the server's alone, security definer.
select p.proname, has_function_privilege('anon', p.oid, 'execute') as anon, has_function_privilege('authenticated', p.oid, 'execute') as signed_in, has_function_privilege('service_role', p.oid, 'execute') as server, p.prosecdef as security_definer from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = 'admin_firsts';
-- The made-up four, each 13 or over, with profiles.
insert into auth.users (id, instance_id, aud, role, email, created_at, email_confirmed_at) values ('00000000-0000-4000-8000-0000000cd001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'host-try-ada@resend.dev', now() - interval '2 days', now()), ('00000000-0000-4000-8000-0000000cd002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'host-try-bo@resend.dev', now() - interval '3 days', now()), ('00000000-0000-4000-8000-0000000cd003', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'host-try-oz@resend.dev', now() - interval '90 days', now()), ('00000000-0000-4000-8000-0000000cd005', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'host-try-eve@example.com', now() - interval '2 days', now());
select public.answer_age('00000000-0000-4000-8000-0000000cd001', true)->>'over_13' as ada, public.answer_age('00000000-0000-4000-8000-0000000cd002', true)->>'over_13' as bo, public.answer_age('00000000-0000-4000-8000-0000000cd003', true)->>'over_13' as oz, public.answer_age('00000000-0000-4000-8000-0000000cd005', true)->>'over_13' as eve;
insert into public.people (account, handle, name) values ('00000000-0000-4000-8000-0000000cd001', 'host-try-ada', 'Ada Try'), ('00000000-0000-4000-8000-0000000cd002', 'host-try-bo', 'Bo Try'), ('00000000-0000-4000-8000-0000000cd003', 'host-try-oz', 'Oz Try'), ('00000000-0000-4000-8000-0000000cd005', 'host-try-eve', 'Eve Try');
-- Bo's model, then Ada's: Ada's first public acts are a comment on Bo's, a Talk thread and a model of her own; Eve comments too.
insert into public.shared_models (id, owner, name, author, parts, bytes, published, listed, listed_at, test, created_at, has_image) values ('HostTry002', '00000000-0000-4000-8000-0000000cd002', 'Try barn', 'Bo Try', 30, 100, true, true, now(), true, now() - interval '5 hours', false), ('HostTry001', '00000000-0000-4000-8000-0000000cd001', 'Try lighthouse', 'Ada Try', 40, 100, true, false, null, true, now() - interval '3 hours', false);
select (public.add_comment('00000000-0000-4000-8000-0000000cd001', 'HostTry002', 1, null, 'I love the hayloft. How did you do the roof?') -> 'comment' ->> 'id') is not null as ada_commented, (public.add_comment('00000000-0000-4000-8000-0000000cd005', 'HostTry002', 1, null, 'Nice barn') -> 'comment' ->> 'id') is not null as eve_commented;
select (public.talk_start('00000000-0000-4000-8000-0000000cd001', 'help', 'How do I make a sloped roof?', 'I am new here. Which parts make a gentle slope?') ->> 'refused') is null as ada_started_a_thread;
update public.model_comments set at = now() - interval '4 hours' where author in ('00000000-0000-4000-8000-0000000cd001', '00000000-0000-4000-8000-0000000cd005');
update public.talk_posts set at = now() - interval '2 hours' where author = '00000000-0000-4000-8000-0000000cd001';
update public.talk_follows set at = now() - interval '2 hours' where account = '00000000-0000-4000-8000-0000000cd001';
-- A page's keys are refused the function and the tables.
set local role anon;
select pg_temp.tries($q$select public.admin_firsts(true, '00000000-0000-4000-8000-0000000cd003')$q$) as anon_lists_firsts, pg_temp.tries($q$select count(*) from public.first_marks$q$) as anon_reads_marks, pg_temp.tries($q$insert into public.remix_thanks (model, words) values ('HostTry001', 'forged')$q$) as anon_writes_thanks;
reset role;
set local role authenticated;
select pg_temp.tries($q$select public.admin_firsts(true, '00000000-0000-4000-8000-0000000cd003')$q$) as signed_in_lists_firsts, pg_temp.tries($q$select count(*) from public.welcome_notes$q$) as signed_in_reads_notes;
reset role;
-- The checks' pool, Oz the owner: Ada's three firsts and Bo's model, each waiting, oldest first; Eve is not in this pool; Oz's own are never listed.
select f ->> 'kind' as kind, f ->> 'handle' as who, f ->> 'words' as words, f ->> 'title' as title, f ->> 'model_name' as model, f ->> 'flag' as flag, f ->> 'answered' as answered from jsonb_array_elements(public.admin_firsts(true, '00000000-0000-4000-8000-0000000cd003')) f where f ->> 'handle' like 'host-try-%';
-- Everyone else's pool: Eve's comment, and none of the checks' own.
select f ->> 'kind' as kind, f ->> 'handle' as who from jsonb_array_elements(public.admin_firsts(false, '00000000-0000-4000-8000-0000000cd003')) f where f ->> 'handle' like 'host-try-%';
-- Oz answers Ada's comment with a reply, her thread with a post, and her model with a comment, as the console's reply box does through the API.
select (public.add_reply('00000000-0000-4000-8000-0000000cd003', (select id from public.model_comments where author = '00000000-0000-4000-8000-0000000cd001'), 'Welcome, Ada! The roof is cheese slopes on a hinge.') ->> 'refused') is null as oz_replied_to_the_comment;
select (public.talk_reply('00000000-0000-4000-8000-0000000cd003', (select thread from public.talk_posts where author = '00000000-0000-4000-8000-0000000cd001'), 'Welcome! 33909 tiles make the gentlest slope.', (select id from public.talk_posts where author = '00000000-0000-4000-8000-0000000cd001')) ->> 'refused') is null as oz_answered_the_thread;
select (public.add_comment('00000000-0000-4000-8000-0000000cd003', 'HostTry001', 1, null, 'A fine first model, Ada.') ->> 'refused') is null as oz_commented_on_her_model;
-- Bo's model marked answered by hand (answered elsewhere).
insert into public.first_marks (kind, ref, by) values ('model', 'HostTry002', 'host-try-oz@resend.dev');
-- Now each of Ada's three is answered by a reply, with the reply's id, and Bo's by the mark; the answered come after any waiting.
select f ->> 'kind' as kind, f ->> 'handle' as who, f ->> 'answered' as answered, (f ->> 'answer') is not null as has_answer, (f ->> 'answered_at') is not null as answered_at from jsonb_array_elements(public.admin_firsts(true, '00000000-0000-4000-8000-0000000cd003')) f where f ->> 'handle' like 'host-try-%';
-- Ada hears of each answer in her own Notifications (the reply, the comment on her model; her thread's post through Talk's rows).
select kind, item ->> 'by' as by, left(coalesce(item ->> 'body', item ->> 'said', item::text), 60) as said from public.notification_rows('00000000-0000-4000-8000-0000000cd001', now() - interval '1 day', now() + interval '1 minute');
select kind, left(item::text, 160) as item from public.talk_notice_rows('00000000-0000-4000-8000-0000000cd001', now() - interval '1 day', now() + interval '1 minute');
-- A thanks line: one a remix, one line of 1 to 140 characters.
insert into public.shared_models (id, owner, name, author, parts, bytes, published, listed, test, created_at, has_image, remixed_from) values ('HostTry003', '00000000-0000-4000-8000-0000000cd001', 'Try barn, my way', 'Ada Try', 32, 100, true, false, true, now(), false, 'HostTry002');
insert into public.remix_thanks (model, words) values ('HostTry003', 'Thanks to @host-try-bo for the hayloft idea');
select pg_temp.tries($q$insert into public.remix_thanks (model, words) values ('HostTry002', E'two\nlines')$q$) as two_lines, pg_temp.tries($q$insert into public.remix_thanks (model, words) values ('HostTry002', repeat('x', 141))$q$) as too_long, pg_temp.tries($q$insert into public.remix_thanks (model, words) values ('HostTry003', 'again')$q$) as a_second_line;
-- The welcome note: once an account, claimed before it is sent.
insert into public.welcome_notes (account) values ('00000000-0000-4000-8000-0000000cd001');
select pg_temp.tries($q$insert into public.welcome_notes (account) values ('00000000-0000-4000-8000-0000000cd001')$q$) as claimed_twice;
-- An account deleted takes its rows with it.
delete from auth.users where id = '00000000-0000-4000-8000-0000000cd001';
select (select count(*) from public.welcome_notes where account = '00000000-0000-4000-8000-0000000cd001') as notes_left, (select count(*) from public.remix_thanks where model = 'HostTry003') as thanks_left;
