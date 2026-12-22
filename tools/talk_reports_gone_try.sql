-- What supabase/talk_reports_gone.sql does, tried inside the rolled-back transaction of a dry run: nothing here is kept.
--
--   set -a; . ./.env; set +a
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node tools/apply_sql.mjs supabase/talk_reports_gone.sql --dry --try=tools/talk_reports_gone_try.sql --table=talk_reports
--
-- Made-up accounts at Resend test addresses, made and gone with the transaction: Bea starts a test thread and posts in
-- it, Ann reports Bea's post, then Ann's account is deleted while the post stands (as talk_flow's finally did: there
-- the thread was Ann's, but Bea's post stood all the same once the earlier statements had committed; in one
-- transaction a post of Ann's own thread goes with her thread before the report's new row is checked). Each
-- statement is on one line: the dry run splits at a semicolon that ends a line.
insert into auth.users (id, instance_id, aud, role, email) values ('00000000-0000-4000-8000-0000000000a1', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'rg-ann@resend.dev'), ('00000000-0000-4000-8000-0000000000a2', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'rg-bea@resend.dev');
insert into public.talk_threads (board, title, author, test) values ('show', 'Reports gone try', '00000000-0000-4000-8000-0000000000a2', true);
insert into public.talk_posts (thread, author, body) values ((select id from public.talk_threads where title = 'Reports gone try'), '00000000-0000-4000-8000-0000000000a2', 'Bea says');
insert into public.talk_reports (post, reporter, reason) values ((select id from public.talk_posts where body = 'Bea says'), '00000000-0000-4000-8000-0000000000a1', 'spam');
-- Ann's account deleted while Bea's reply stands: refused before this file (23514); now gone, her report kept as one person's.
delete from auth.users where id = '00000000-0000-4000-8000-0000000000a1';
select (select count(*) from auth.users where email = 'rg-ann@resend.dev') as "ann left", r.reporter, r.visitor = md5('00000000-0000-4000-8000-0000000000a1') as "visitor is her md5", r.reason from public.talk_reports r join public.talk_posts p on p.id = r.post where p.body = 'Bea says';
-- Bea's own account still goes, her post and its report with it.
delete from auth.users where id = '00000000-0000-4000-8000-0000000000a2';
select (select count(*) from public.talk_posts where body = 'Bea says') as "bea's posts", (select count(*) from public.talk_reports r where r.visitor = md5('00000000-0000-4000-8000-0000000000a1')) as "the report";
