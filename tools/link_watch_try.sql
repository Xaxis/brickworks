-- What supabase/link_watch.sql does, tried inside the rolled-back transaction of a dry run: nothing here is kept.
--
--   set -a; . ./.env; set +a
--   node tools/apply_sql.mjs supabase/link_watch.sql --dry --try=tools/link_watch_try.sql --table=link_watch
--
-- Made-up accounts, made and gone with the transaction: Ada, who made a link and asked to be told, and Bob.
-- Every model a test model. Each statement is on one line: the dry run splits at a semicolon that ends a line.
-- Inside one transaction now() never moves, so "a day ago" is set by hand.
insert into auth.users (id, instance_id, aud, role, email) values ('00000000-0000-4000-8000-0000000000e1', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'watch-ada-try@resend.dev'), ('00000000-0000-4000-8000-0000000000e2', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'watch-bob-try@resend.dev');
insert into public.shared_models (id, owner, name, author, parts, bytes, listed, test, published) values ('WchTry0001', '00000000-0000-4000-8000-0000000000e1', 'My first house', null, 9, 400, false, true, true);
-- Ada asks (op=watch).
insert into public.link_watch (model, account) values ('WchTry0001', '00000000-0000-4000-8000-0000000000e1');
select model, account = '00000000-0000-4000-8000-0000000000e1' as "hers", asked_at is not null as asked, off_at, mailed_at, waiting from public.link_watch where model = 'WchTry0001';
-- The first open claims the day's mail: one row back.
update public.link_watch set mailed_at = now(), waiting = false, views_mailed = 1 where model = 'WchTry0001' and off_at is null and (mailed_at is null or mailed_at < now() - interval '1 day') returning model as "first open claims the mail";
insert into public.link_mail (model, account, kind, state, subject) values ('WchTry0001', '00000000-0000-4000-8000-0000000000e1', 'opened', 'dry', 'Someone opened “My first house”');
-- A second open the same day claims nothing, and waits.
with claimed as (update public.link_watch set mailed_at = now() where model = 'WchTry0001' and off_at is null and (mailed_at is null or mailed_at < now() - interval '1 day') returning model) select count(*) as "second open claims" from claimed;
update public.link_watch set waiting = true where model = 'WchTry0001';
-- A day later the knock finds it waiting and claims the summary.
update public.link_watch set mailed_at = now() - interval '25 hours' where model = 'WchTry0001';
select model as "waiting, a day out" from public.link_watch where waiting and off_at is null and mailed_at < now() - interval '1 day';
-- The mail's unsubscribe turns it off: nothing claims it after.
update public.link_watch set off_at = now() where model = 'WchTry0001';
with claimed as (update public.link_watch set mailed_at = now() where model = 'WchTry0001' and off_at is null and (mailed_at is null or mailed_at < now() - interval '1 day') returning model) select count(*) as "claims once off" from claimed;
-- Refused as the table says: a kind or state it does not know.
do $$ begin insert into public.link_mail (model, account, kind, state) values ('WchTry0001', '00000000-0000-4000-8000-0000000000e1', 'liked', 'sent'); raise exception 'took a kind it does not know'; exception when check_violation then raise notice 'kind refused: ok'; end $$;
do $$ begin insert into public.link_mail (model, account, kind, state) values ('WchTry0001', '00000000-0000-4000-8000-0000000000e1', 'opened', 'queued'); raise exception 'took a state it does not know'; exception when check_violation then raise notice 'state refused: ok'; end $$;
-- One watch a link.
do $$ begin insert into public.link_watch (model, account) values ('WchTry0001', '00000000-0000-4000-8000-0000000000e2'); raise exception 'took a second watch'; exception when unique_violation then raise notice 'second watch refused: ok'; end $$;
-- The publishable key's roles reach neither table; the server's does.
select has_table_privilege('anon', 'public.link_watch', 'select') as "anon reads watches", has_table_privilege('authenticated', 'public.link_mail', 'select') as "a session reads mail", has_table_privilege('service_role', 'public.link_watch', 'update') as "server updates watches", has_table_privilege('service_role', 'public.link_mail', 'insert') as "server records mail";
-- Gone with its model.
delete from public.shared_models where id = 'WchTry0001';
select (select count(*) from public.link_watch where model = 'WchTry0001') as "watches left of it", (select count(*) from public.link_mail where model = 'WchTry0001') as "mail left of it";
