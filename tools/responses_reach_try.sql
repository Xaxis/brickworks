-- What supabase/responses_reach.sql does, tried inside the rolled-back
-- transaction of a dry run: nothing here is kept.
--
--   set -a; . ./.env; set +a
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node tools/apply_sql.mjs supabase/responses_reach.sql --dry \
--       --try=tools/responses_reach_try.sql --table=notification_prefs
--
-- Made-up accounts, made and gone with the transaction: Ada (a1) lists a
-- tower, is asked at it and says yes; Bob (b2) follows her and comments on
-- the tower; Cy (c3) is asked and says no. Each statement is on one line:
-- the dry run splits at a semicolon that ends a line.
insert into auth.users (id, instance_id, aud, role, email) values ('00000000-0000-4000-8000-0000000019a1', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'reach-ada@resend.dev'), ('00000000-0000-4000-8000-0000000019b2', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'reach-bob@resend.dev'), ('00000000-0000-4000-8000-0000000019c3', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'reach-cy@resend.dev');
select public.answer_age('00000000-0000-4000-8000-0000000019a1', true)->>'over_13' as ada, public.answer_age('00000000-0000-4000-8000-0000000019b2', true)->>'over_13' as bob, public.answer_age('00000000-0000-4000-8000-0000000019c3', true)->>'over_13' as cy;
insert into public.people (account, handle, name) values ('00000000-0000-4000-8000-0000000019a1', 'reach-try-ada', 'Ada Try'), ('00000000-0000-4000-8000-0000000019b2', 'reach-try-bob', 'Bob Try');
insert into public.shared_models (id, owner, name, author, parts, bytes, listed, listed_at, test, created_at, has_image, published) values ('ReachTry01', '00000000-0000-4000-8000-0000000019a1', 'Try tower', 'Ada Try', 12, 100, true, now() - interval '1 hour', true, now() - interval '1 hour', true, true);
insert into public.share_versions (model, n, at, parts, bytes, steps) values ('ReachTry01', 1, now() - interval '1 hour', 12, 100, 6);
-- Never asked: not asked yet, nothing on, and no digest of hers to claim.
select public.responses_mail('00000000-0000-4000-8000-0000000019a1') as "Ada, before the ask";
-- The old path (the live API and apps of before this file): Ada, never asked, is followed by Bob first.
select public.follow_person('00000000-0000-4000-8000-0000000019b2', 'reach-try-ada', true)->>'followers' as "Bob follows Ada, before her ask";
select count(*) filter (where r.kind = 'follow') as "follow rows for her", (public.notification_counts('00000000-0000-4000-8000-0000000019a1')->>'notifications')::int as "her count", public.notification_prefs_of('00000000-0000-4000-8000-0000000019a1')->'here' ? 'follow' as "follow in her here" from public.notification_rows('00000000-0000-4000-8000-0000000019a1', now() - interval '1 day', now()) r;
-- A here box changed as a site of before this file changes it (likes off): follows stay off for her.
select public.notification_choose('00000000-0000-4000-8000-0000000019a1', 'likes', 'here', false)->'here' as "her here, likes off", public.notification_follows_on('00000000-0000-4000-8000-0000000019a1') as "hears of follows", public.notification_count_kept('00000000-0000-4000-8000-0000000019a1') as "her count kept";
select public.notification_choose('00000000-0000-4000-8000-0000000019a1', 'likes', 'here', true)->'here' ? 'follow' as "likes back on, follow still not in";
-- Bob lets her go: her follow is told from her ask on.
select public.follow_person('00000000-0000-4000-8000-0000000019b2', 'reach-try-ada', false)->>'followers' as "Bob lets go";
-- The twelve kinds, follow after likes as Settings shows them; a follow's group is its day.
select public.notification_kinds() as kinds, public.notification_mailed_here() as mailed_here, public.notification_group('follow', null, '{"day": "2026-12-19"}'::jsonb) as follow_group;
-- Ada says yes at her publish.
select public.responses_mail('00000000-0000-4000-8000-0000000019a1', true) as "Ada says yes";
select public.notification_prefs_of('00000000-0000-4000-8000-0000000019a1')->'email' as "her email kinds", public.mail_kinds('00000000-0000-4000-8000-0000000019a1') as "her day's email", public.notification_follows_on('00000000-0000-4000-8000-0000000019a1') as "hears of follows now", public.notification_prefs_of('00000000-0000-4000-8000-0000000019a1')->'here' ? 'follow' as "her own here set before, a follow in it now";
-- Inside one transaction now() never moves: her yes is put a minute back, as it came before Bob's follow.
update public.notification_prefs set email_since = now() - interval '1 minute' where account = '00000000-0000-4000-8000-0000000019a1';
-- Cy says no: asked, nothing on.
select public.responses_mail('00000000-0000-4000-8000-0000000019c3', false) as "Cy says no";
-- Bob follows her and comments on the tower.
select public.follow_person('00000000-0000-4000-8000-0000000019b2', 'reach-try-ada', true) as "Bob follows Ada";
select public.add_comment('00000000-0000-4000-8000-0000000019b2', 'ReachTry01', 1, null, 'Try: Bob on the tower')->'comment'->>'id' is not null as "Bob comments";
-- Her notifications: the comment, and the follow naming Bob, grouped by its day.
select r.kind, r.model, r.item->'by'->>'name' as who, public.notification_kind(r.kind) as chosen_as, public.notification_group(r.kind, r.model, r.item) as grp from public.notification_rows('00000000-0000-4000-8000-0000000019a1', now() - interval '1 day', now()) r order by r.kind;
select public.notification_counts('00000000-0000-4000-8000-0000000019a1') as "her count", public.notification_count_kept('00000000-0000-4000-8000-0000000019a1') as "her count kept";
-- Done takes a day of follows.
select public.notification_done('00000000-0000-4000-8000-0000000019a1', 'follows-' || to_char(now() at time zone 'UTC', 'YYYY-MM-DD'), now(), false)->>'group' as "done group";
select public.notification_count_kept('00000000-0000-4000-8000-0000000019a1') as "her count kept, the follows done";
-- The day's email claims hers: the comment, and the follow among the notices.
select d->>'owner' = '00000000-0000-4000-8000-0000000019a1' as hers, jsonb_array_length(d->'comments') as comments, (select jsonb_agg(n->>'kind') from jsonb_array_elements(d->'notices') n) as notices from jsonb_array_elements(public.claim_comment_digest('00000000-0000-4000-8000-0000000019a1')) d;
-- Cy said no: nothing of hers to claim.
select jsonb_array_length(public.claim_comment_digest('00000000-0000-4000-8000-0000000019c3')) as "Cy's digests";
-- Bob, who was never asked, is not mailed: no digest of his.
select jsonb_array_length(public.claim_comment_digest('00000000-0000-4000-8000-0000000019b2')) as "Bob's digests";
-- The one-press stop: everything off, asked kept.
select public.digest_stop('00000000-0000-4000-8000-0000000019a1') as stop, public.responses_mail('00000000-0000-4000-8000-0000000019a1') as "Ada after the stop", public.digest_stop('00000000-0000-4000-8000-0000000019ff') as "an account that is gone";
-- Settings' box opts an account in: Bob, never asked, ticks a follow here (a statement apart: a stable function reads the statement's start).
select public.notification_follows_on('00000000-0000-4000-8000-0000000019b2') as "Bob before", public.notification_choose('00000000-0000-4000-8000-0000000019b2', 'follow', 'here', true)->'here' ? 'follow' as "Bob ticks it";
select public.notification_follows_on('00000000-0000-4000-8000-0000000019b2') as "Bob after";
-- Today's follows on production (both of the house account, which never hears of follows): rows the live API would count.
select count(*) as "production follows", count(*) filter (where public.notification_follows_on(f.followed)) as "told to anybody today" from public.follows f where f.followed not in ('00000000-0000-4000-8000-0000000019a1', '00000000-0000-4000-8000-0000000019b2', '00000000-0000-4000-8000-0000000019c3');
-- Nobody else's choice moved: no real account is asked or mailed by the file.
select count(*) filter (where mail_asked_at is not null) as "asked (Ada and Cy alone)", count(*) filter (where 'follow' = any (coalesce(email, '{}'))) as "mailed follows" from public.notification_prefs;
