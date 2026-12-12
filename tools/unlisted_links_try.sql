-- What supabase/unlisted_links.sql does, tried inside the rolled-back transaction of a dry run: nothing here is kept.
--
--   set -a; . ./.env; set +a
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node tools/apply_sql.mjs supabase/unlisted_links.sql --dry --try=tools/unlisted_links_try.sql --table=unlisted_links
--
-- Made-up accounts, made and gone with the transaction: the links' own account (at a Resend test address) and Ada,
-- who signs in later in the same browser. Every model a test model. Each statement is on one line: the dry run
-- splits at a semicolon that ends a line. Inside one transaction now() never moves.
insert into auth.users (id, instance_id, aud, role, email) values ('00000000-0000-4000-8000-0000000000f1', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'unlisted-links-try@resend.dev'), ('00000000-0000-4000-8000-0000000000f2', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'unlisted-ada-try@resend.dev');
-- A stranger's house, shared with no account: an unlisted model of the links' account, and its link's row.
insert into public.shared_models (id, owner, name, author, parts, bytes, listed, test, published) values ('UnlTry0001', '00000000-0000-4000-8000-0000000000f1', 'My first house', null, 9, 400, false, true, true);
insert into public.unlisted_links (model, claim) values ('UnlTry0001', repeat('a', 64));
select model, claim = repeat('a', 64) as "claim kept as its hash", made_at is not null as made, claimed_by, taken_down_at from public.unlisted_links where model = 'UnlTry0001';
-- Its counts: a device and an address, five in the last hour, one of them a day old.
insert into public.unlisted_shares (device, address) values (repeat('b', 64), repeat('c', 64)), (repeat('b', 64), repeat('c', 64)), (repeat('b', 64), ''), (repeat('b', 64), ''), (repeat('b', 64), repeat('c', 64));
update public.unlisted_shares set at = now() - interval '25 hours' where id = (select min(id) from public.unlisted_shares where device = repeat('b', 64));
select count(*) filter (where at >= now() - interval '1 hour') as "device, this hour", count(*) as "device, kept" from public.unlisted_shares where device = repeat('b', 64);
select count(*) as "address, this day" from public.unlisted_shares where address = repeat('c', 64) and at >= now() - interval '1 day';
-- Refused as the table says: a key not 64 hex digits, an address that is not a hash.
do $$ begin insert into public.unlisted_links (model, claim) values ('UnlTry0001', 'not a hash'); raise exception 'took a claim that is not a hash'; exception when check_violation then raise notice 'claim refused: ok'; end $$;
do $$ begin insert into public.unlisted_shares (device, address) values (repeat('b', 64), '10.0.0.1'); raise exception 'took an address'; exception when check_violation then raise notice 'address refused: ok'; end $$;
-- Another browser's link, of another claim: no sign-in in Ada's browser ever takes it.
insert into public.shared_models (id, owner, name, author, parts, bytes, listed, test, published) values ('UnlTry0002', '00000000-0000-4000-8000-0000000000f1', 'Someone else''s shed', null, 4, 300, false, true, true);
insert into public.unlisted_links (model, claim) values ('UnlTry0002', repeat('d', 64));
-- Bob signs in in a browser with no claim of Ada's: nothing.
insert into auth.users (id, instance_id, aud, role, email) values ('00000000-0000-4000-8000-0000000000f3', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'unlisted-bob-try@resend.dev');
select count(*) as "adopted by a claim that is no browser's" from public.unlisted_adopt(repeat('e', 64), '00000000-0000-4000-8000-0000000000f3', '00000000-0000-4000-8000-0000000000f1');
-- Ada signs in in her browser: her link alone becomes hers (op=adopt), marked and moved in the one statement.
select array_agg(id) as "adopted by Ada's claim" from public.unlisted_adopt(repeat('a', 64), '00000000-0000-4000-8000-0000000000f2', '00000000-0000-4000-8000-0000000000f1') as id;
select s.id, s.owner = '00000000-0000-4000-8000-0000000000f2' as "hers now", s.listed, l.claimed_by = s.owner as "marked by her", l.claimed_at is not null as adopted from public.shared_models s join public.unlisted_links l on l.model = s.id where s.id like 'UnlTry%' order by s.id;
-- Her claim again, from Bob's account (a second sign-in at once): it was adopted, so nothing.
select count(*) as "adopted the second time" from public.unlisted_adopt(repeat('a', 64), '00000000-0000-4000-8000-0000000000f3', '00000000-0000-4000-8000-0000000000f1');
select has_function_privilege('anon', 'public.unlisted_adopt(text, uuid, uuid)', 'execute') as "anon adopts", has_function_privilege('authenticated', 'public.unlisted_adopt(text, uuid, uuid)', 'execute') as "a session adopts", has_function_privilege('service_role', 'public.unlisted_adopt(text, uuid, uuid)', 'execute') as "server adopts";
-- The site's owner takes it down from /admin: marked, the model unpublished as op=unpublish does.
update public.unlisted_links set taken_down_at = now() where model = 'UnlTry0001';
update public.shared_models set published = false where id = 'UnlTry0001';
select model, taken_down_at is not null as "taken down" from public.unlisted_links order by made_at desc limit 5;
-- The publishable key's roles reach neither table; the server's does.
select has_table_privilege('anon', 'public.unlisted_links', 'select') as "anon reads links", has_table_privilege('authenticated', 'public.unlisted_shares', 'select') as "a session reads counts", has_table_privilege('service_role', 'public.unlisted_links', 'update') as "server updates links", has_table_privilege('service_role', 'public.unlisted_shares', 'insert') as "server counts";
-- Gone with its model.
delete from public.shared_models where id = 'UnlTry0001';
select count(*) as "links left of it" from public.unlisted_links where model = 'UnlTry0001';
