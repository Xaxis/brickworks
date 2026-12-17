-- What supabase/link_mail_why.sql does, tried inside the rolled-back transaction of a dry run: nothing here is kept.
--
--   set -a; . ./.env; set +a
--   node tools/apply_sql.mjs supabase/link_mail_why.sql --dry --try=tools/link_mail_why_try.sql --table=link_mail
--
-- A made-up account and test model, made and gone with the transaction. One statement a line.
insert into auth.users (id, instance_id, aud, role, email) values ('00000000-0000-4000-8000-0000000000f1', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'why-ada-try@resend.dev');
insert into public.shared_models (id, owner, name, author, parts, bytes, listed, test, published) values ('WhyTry0001', '00000000-0000-4000-8000-0000000000f1', 'Tower', null, 9, 400, false, true, true);
-- A row as the code wrote it before (no why): the column's default.
insert into public.link_mail (model, account, kind, state, subject) values ('WhyTry0001', '00000000-0000-4000-8000-0000000000f1', 'opened', 'sent', 'Someone opened “Tower”');
-- A failed one with its why.
insert into public.link_mail (model, account, kind, state, subject, why) values ('WhyTry0001', '00000000-0000-4000-8000-0000000000f1', 'opened', 'failed', 'Someone opened “Tower”', 'unreached: fetch failed (EAI_AGAIN getaddrinfo EAI_AGAIN api.resend.com)');
select state, why from public.link_mail where model = 'WhyTry0001' order by id;
-- What giveBack counts: the failed sends since the last mail.
select count(*) as "failed since" from public.link_mail where model = 'WhyTry0001' and state = 'failed' and at > now() - interval '1 day';
-- Refused past 300 characters.
do $$ begin insert into public.link_mail (model, account, kind, state, why) values ('WhyTry0001', '00000000-0000-4000-8000-0000000000f1', 'opened', 'failed', repeat('x', 301)); raise exception 'took a why of 301'; exception when check_violation then raise notice 'long why refused: ok'; end $$;
