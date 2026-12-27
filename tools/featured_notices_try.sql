-- What supabase/featured_notices.sql does, tried inside the rolled-back
-- transaction of a dry run: nothing here is kept.
--
--   set -a; . ./.env; set +a
--   node tools/apply_sql.mjs supabase/featured_notices.sql --dry \
--     --try=tools/featured_notices_try.sql --table=featured_notices
--
-- Made-up accounts, made and gone with the transaction: Ada (a1), a person
-- with a tower in the gallery and a shed that is not listed; Hal (h1), a house
-- account by its handle (feat-try-house, given as one of the house's handles,
-- as api/_featured.js gives SHOWCASE_HANDLES). Each statement is on one line:
-- the dry run splits at a semicolon that ends a line.
insert into auth.users (id, instance_id, aud, role, email, created_at) values ('00000000-0000-4000-8000-0000000027a1', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'feat-ada@resend.dev', now() - interval '2 days'), ('00000000-0000-4000-8000-0000000027b1', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'feat-hal@resend.dev', now() - interval '2 days');
select public.answer_age('00000000-0000-4000-8000-0000000027a1', true)->>'over_13' as ada, public.answer_age('00000000-0000-4000-8000-0000000027b1', true)->>'over_13' as hal;
insert into public.people (account, handle, name) values ('00000000-0000-4000-8000-0000000027a1', 'feat-try-ada', 'Ada Try'), ('00000000-0000-4000-8000-0000000027b1', 'feat-try-house', 'Hal House');
insert into public.shared_models (id, owner, name, author, parts, bytes, listed, listed_at, test, created_at, has_image, published) values ('FeatTry0A1', '00000000-0000-4000-8000-0000000027a1', 'Try tower', 'Ada Try', 12, 100, true, now() - interval '1 day', false, now() - interval '1 day', true, true), ('FeatTry0A2', '00000000-0000-4000-8000-0000000027a1', 'Try shed', 'Ada Try', 8, 80, false, null, false, now() - interval '1 day', true, true), ('FeatTry0H1', '00000000-0000-4000-8000-0000000027b1', 'Try hall', 'Hal House', 40, 400, true, now() - interval '1 day', false, now() - interval '1 day', true, true);
-- The job features Ada's tower today: told. Run again the same day: not told twice.
select public.featured_notice_make('featured', 'FeatTry0A1', current_date, array['brickworks', 'brickmanbill', 'feat-try-house']) as "Ada's tower featured", public.featured_notice_make('featured', 'FeatTry0A1', current_date, array['brickworks', 'brickmanbill', 'feat-try-house']) as "the same, again";
-- Featured four weeks later: still one notice of that kind.
select public.featured_notice_make('featured', 'FeatTry0A1', current_date + 28, array['brickworks', 'brickmanbill', 'feat-try-house']) as "featured again in four weeks";
-- This week's pick, another kind: told once.
select public.featured_notice_make('pick', 'FeatTry0A1', (current_date - (extract(isodow from current_date)::int - 1)), array['brickworks', 'brickmanbill', 'feat-try-house']) as "Ada's tower the week's pick";
-- The house's hall featured: nobody told. A model the gallery does not show (the shed, not listed; a link never made): nobody told.
select public.featured_notice_make('featured', 'FeatTry0H1', current_date, array['brickworks', 'brickmanbill', 'feat-try-house']) as "the house's hall", public.featured_notice_make('featured', 'FeatTry0A2', current_date, array['brickworks', 'brickmanbill', 'feat-try-house']) as "Ada's shed, unlisted", public.featured_notice_make('pick', 'FeatTryNo0', current_date, array['brickworks']) as "a link never made";
select slot, day = current_date as today, owner = '00000000-0000-4000-8000-0000000027a1' as ada from public.featured_notices order by slot;
-- Her notifications: two rows, featured and pick, under the tower, chosen as an achievement; nothing for Hal.
select r.kind, r.model, r.item->>'slot' as slot, r.item->>'name' as model_name, public.notification_kind(r.kind) as chosen_as, public.notification_group(r.kind, r.model, r.item) as grp from public.notification_rows('00000000-0000-4000-8000-0000000027a1', now() - interval '1 day', now()) r order by r.item->>'slot';
select count(*) as "Hal's rows" from public.notification_rows('00000000-0000-4000-8000-0000000027b1', now() - interval '1 day', now()) r;
-- The avatar's count says them, and what notification_list gives the API (its rows and the tower's card).
select public.notification_counts('00000000-0000-4000-8000-0000000027a1') as "her count", (select jsonb_agg(x->>'kind') from jsonb_array_elements(public.notification_list('00000000-0000-4000-8000-0000000027a1', false)->'rows') x) as "her list's kinds", public.notification_list('00000000-0000-4000-8000-0000000027a1', false)->'models'->'FeatTry0A1'->>'name' as "the tower's card";
-- Settings' "Levels you reach" box off: the featured rows leave her count with the levels.
select public.notification_choose('00000000-0000-4000-8000-0000000027a1', 'achievement', 'here', false)->'here' ? 'achievement' as "achievement still here";
select public.notification_count_kept('00000000-0000-4000-8000-0000000027a1') as "her count kept, levels off";
select public.notification_choose('00000000-0000-4000-8000-0000000027a1', 'achievement', 'here', true)->'here' ? 'achievement' as "achievement back";
select public.notification_count_kept('00000000-0000-4000-8000-0000000027a1') as "her count kept, levels on";
-- The counts a week on, before she opens it: two made, none read.
select n.slot, count(*) as made, count(*) filter (where r.at >= n.at or k.read_at >= n.at) as read from public.featured_notices n left join public.notification_reads r on r.account = n.owner and r.model = n.model left join public.notification_marks k on k.account = n.owner group by n.slot order by n.slot;
-- She opens the tower's group (the bell's row): both read.
select public.notification_read('00000000-0000-4000-8000-0000000027a1', 'FeatTry0A1') as "she opens it";
select n.slot, count(*) as made, count(*) filter (where r.at >= n.at or k.read_at >= n.at) as read from public.featured_notices n left join public.notification_reads r on r.account = n.owner and r.model = n.model left join public.notification_marks k on k.account = n.owner group by n.slot order by n.slot;
-- She takes the tower out of the gallery and unpublishes it: nothing is told of it any more.
update public.shared_models set published = false, listed = false where id = 'FeatTry0A1';
select count(*) as "her featured rows, the tower no longer public" from public.notification_rows('00000000-0000-4000-8000-0000000027a1', now() - interval '1 day', now()) r where r.kind = 'featured';
-- Production's last 30 days, made again here as the job would make them (counts only): the house's days tell nobody.
select count(*) as features, count(*) filter (where (t.r->>'made')::boolean) as told, count(*) filter (where t.r->>'refused' = 'house') as house, count(*) filter (where t.r->>'refused' = 'not_in_gallery') as gone, count(*) filter (where t.r->>'refused' = 'told') as again from (select public.featured_notice_make(g.slot, g.item, g.day, array['brickworks', 'brickmanbill']) as r from public.gallery_features g where g.slot in ('featured', 'pick') and g.day > current_date - 30 order by g.day) t;
-- Nobody's real notifications moved: only the made-up rows and those of the 30 days' re-run above are in the table.
select count(*) filter (where owner in ('00000000-0000-4000-8000-0000000027a1', '00000000-0000-4000-8000-0000000027b1')) as "the tries'", count(*) as "all, inside this transaction" from public.featured_notices;
