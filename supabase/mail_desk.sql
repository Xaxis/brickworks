-- The owner's mail desk (mailer1, 2026-12-09; docs/ANNOUNCE.md § The desk,
-- api/_mail_desk.js, /admin › Announcements). The owner: "design and preview
-- and draft emails (with a tasteful consistent Brickworks template used for
-- all emails) and then choose which users to send them out to".
--
-- An announcement's mail gets a design of its own (announcements.mail: its
-- subject, the line an inbox shows after it, and its blocks), kept with the
-- draft and pressed with it; and an audience of people the owner picks by
-- name, handle or email ("picked": their accounts, at most 500). Every other
-- rule of announce.sql and announce2.sql holds as it was: the press on the
-- exact words (whose hash now covers the design), the day's most, the fixed
-- reach, and mail only to those who chose news, paced, with the daily most
-- and the quota's stop.
--
-- Only additions: one new column, nullable, with its check; the audience's
-- check widened to take "picked" (every row it held before still holds it:
-- nothing is dropped or narrowed); announce_audience replaced, from
-- production's body of 2026-12-09 with one more kind and nothing else; and
-- new functions. Applying it again changes nothing.
--
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node --env-file=.env tools/apply_sql.mjs supabase/mail_desk.sql --table=announcements
--
-- Dry run, made-up accounts in a rolled-back transaction:
--
--   ... node --env-file=.env tools/apply_sql.mjs supabase/mail_desk.sql --dry --try=tools/mail_desk_try.sql --table=announcements

-- ---------------------------------------------------------------------------
-- The design, and the people picked.

alter table public.announcements add column if not exists mail jsonb;

do $$
begin
    if not exists (select 1 from pg_constraint where conname = 'announcements_mail' and conrelid = 'public.announcements'::regclass) then
        alter table public.announcements add constraint announcements_mail
            check (mail is null or (jsonb_typeof(mail) = 'object' and octet_length(mail::text) <= 24000));
    end if;
    -- The audience's check, widened: the six kinds as they were (500 bytes),
    -- and "picked", a list of at most 500 accounts. Replaced in the one
    -- statement, so no moment is without it.
    if not exists (select 1 from pg_constraint where conname = 'announcements_audience'
                     and conrelid = 'public.announcements'::regclass and pg_get_constraintdef(oid) like '%picked%') then
        alter table public.announcements drop constraint if exists announcements_audience,
            add constraint announcements_audience check (jsonb_typeof(audience) = 'object' and (
                (audience->>'kind' in ('everyone', 'plan', 'beta', 'since', 'published', 'person')
                    and octet_length(audience::text) <= 500)
                or (audience->>'kind' = 'picked' and jsonb_typeof(audience->'accounts') = 'array'
                    and jsonb_array_length(audience->'accounts') between 1 and 500
                    and octet_length(audience::text) <= 24000)));
    end if;
end $$;

-- The pictures the owner uploads for a mail: public, as a mail client loads
-- them with no key, named by their bytes' hash (api/_mail_desk.js), at most
-- 2 MB, written only by the server with the secret key.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('mail-pictures', 'mail-pictures', true, 2097152, array['image/png', 'image/jpeg', 'image/webp', 'image/gif'])
on conflict (id) do nothing;

-- Who an announcement is for: as announce2.sql's (production's body), with
-- "picked": the accounts the owner chose, those still here, barred ones
-- left out as from every group.
create or replace function public.announce_audience(p_audience jsonb, p_test boolean, p_at timestamptz default now())
returns setof uuid
language sql
stable
security definer
set search_path = public
as $$
    select u.id
      from auth.users u
     where (coalesce(u.email, '') ~* '@resend\.dev$') = coalesce(p_test, false)
       and u.created_at <= coalesce(p_at, now())
       -- Barred, an account hears only what is said to it alone.
       and (p_audience->>'kind' = 'person' or not exists (select 1 from public.barred_accounts b where b.account = u.id))
       and case p_audience->>'kind'
             when 'everyone' then true
             when 'beta' then exists (select 1 from public.beta_testers t where t.account = u.id and t.state = 'tester')
             when 'since' then pg_input_is_valid(p_audience->>'since', 'timestamptz')
                               and u.created_at >= (p_audience->>'since')::timestamptz
             when 'published' then exists (select 1 from public.shared_models m where m.owner = u.id)
             when 'person' then exists (select 1 from public.people p where p.account = u.id
                                                                   and p.handle = lower(p_audience->>'handle'))
             when 'picked' then jsonb_typeof(p_audience->'accounts') = 'array'
                    and u.id::text in (select e from jsonb_array_elements_text(p_audience->'accounts') e)
             when 'plan' then p_audience->>'mode' in ('test', 'live') and coalesce((
                    select case when pg_input_is_valid(s.value, 'jsonb') then s.value::jsonb->'value'->'plan'->>'key' end
                      from public.admission_snapshots s
                     where s.key = 'admission:v2:brickworks:' || (p_audience->>'mode') || ':c:' || u.id::text
                       and s.value <> ''),
                    case when (p_audience->>'default') = 'true' then p_audience->>'plan' end) = p_audience->>'plan'
             else false
           end
$$;

-- A draft kept with its mail's design: announce.sql's announce_keep (as
-- production has it) with [p_mail] ({subject, preheader, blocks}, or null
-- for none) kept beside the words. A scheduled one kept is a draft again.
create or replace function public.announce_keep_mail(p_id bigint, p_test boolean, p_title text, p_body text, p_link text,
                                                     p_audience jsonb, p_email boolean, p_by text, p_scope text, p_mail jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    a public.announcements;
    was text;
begin
    if p_id is null then
        insert into public.announcements (test, scope, title, body, link, audience, email, made_by, mail)
        values (coalesce(p_test, false), case when p_test then p_scope end, p_title, coalesce(p_body, ''), nullif(p_link, ''), p_audience,
                coalesce(p_email, false), p_by, p_mail)
        returning * into a;
        return jsonb_build_object('announcement', to_jsonb(a) - 'recipients', 'was', null);
    end if;
    select x.status into was from public.announcements x where x.id = p_id and x.test = coalesce(p_test, false) for update;
    if not found then
        return jsonb_build_object('refused', 'nobody');
    end if;
    if was not in ('draft', 'scheduled') then
        return jsonb_build_object('refused', 'gone');
    end if;
    update public.announcements x
       set title = p_title, body = coalesce(p_body, ''), link = nullif(p_link, ''), audience = p_audience,
           email = coalesce(p_email, false), mail = p_mail, status = 'draft', pressed_at = null, pressed_by = null,
           pressed_hash = null, send_at = null, said = null, changed_at = clock_timestamp()
     where x.id = p_id
    returning * into a;
    return jsonb_build_object('announcement', to_jsonb(a) - 'recipients', 'was', was);
end;
$$;

-- ---------------------------------------------------------------------------
-- Finding people to pick, and the picked ones by name.

-- Up to [p_limit] accounts whose handle, name or address has [p_q] in it
-- (the checks' own pool only, or only the rest): {account, handle, name,
-- email, news}, handles first, barred ones not offered.
create or replace function public.mail_desk_people(p_q text, p_test boolean, p_limit integer default 12)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
    with q as (select lower(trim(coalesce(p_q, ''))) as words),
    found as (
        select u.id, u.email, p.handle, p.name, coalesce(n.news, false) as news,
               case when p.handle = (select ltrim(words, '@') from q) then 0
                    when p.handle like (select ltrim(words, '@') from q) || '%' then 1
                    when lower(coalesce(p.name, '')) like (select words from q) || '%' then 2
                    else 3 end as rank
          from auth.users u
          left join public.people p on p.account = u.id
          left join public.news_mail n on n.account = u.id
         where char_length((select words from q)) >= 2
           and (coalesce(u.email, '') ~* '@resend\.dev$') = coalesce(p_test, false)
           and not exists (select 1 from public.barred_accounts b where b.account = u.id)
           and (strpos(coalesce(p.handle, ''), ltrim((select words from q), '@')) > 0
                or strpos(lower(coalesce(p.name, '')), (select words from q)) > 0
                or strpos(lower(coalesce(u.email, '')), (select words from q)) > 0)
         order by rank, p.handle nulls last, u.email
         limit greatest(1, least(coalesce(p_limit, 12), 50))
    )
    select coalesce(jsonb_agg(jsonb_build_object('account', f.id, 'handle', f.handle, 'name', f.name, 'email', f.email,
                                                 'news', f.news) order by f.rank, f.handle nulls last, f.email), '[]'::jsonb)
      from found f
$$;

-- The accounts [p_accounts] (a JSON list of their ids) as the desk shows
-- them picked: {account, handle, name, email, news}, those still here.
create or replace function public.mail_desk_picked(p_accounts jsonb, p_test boolean)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
    select coalesce(jsonb_agg(jsonb_build_object('account', u.id, 'handle', p.handle, 'name', p.name, 'email', u.email,
                                                 'news', coalesce(n.news, false)) order by p.handle nulls last, u.email), '[]'::jsonb)
      from auth.users u
      left join public.people p on p.account = u.id
      left join public.news_mail n on n.account = u.id
     where jsonb_typeof(p_accounts) = 'array'
       and u.id::text in (select e from jsonb_array_elements_text(p_accounts) e)
       and (coalesce(u.email, '') ~* '@resend\.dev$') = coalesce(p_test, false)
$$;

-- ---------------------------------------------------------------------------
-- What became of each announcement's mail, from Resend's own word of each
-- (console2.sql's mail_events, which its webhook keeps): {id: {sent,
-- delivered, opened, clicked, bounced, complained, failed}}, each a count of
-- people, each counted once however often their mail was opened.
create or replace function public.announce_mail_stats(p_ids jsonb)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
    select coalesce(jsonb_object_agg(s.announcement::text, jsonb_build_object(
               'sent', s.sent, 'delivered', s.delivered, 'opened', s.opened, 'clicked', s.clicked,
               'bounced', s.bounced, 'complained', s.complained, 'failed', s.failed)), '{}'::jsonb)
      from (
        select m.announcement,
               count(*) filter (where m.state = 'sent') as sent,
               count(*) filter (where exists (select 1 from public.mail_events e where e.email_id = m.sent_id and e.type = 'delivered')) as delivered,
               count(*) filter (where exists (select 1 from public.mail_events e where e.email_id = m.sent_id and e.type in ('opened', 'clicked'))) as opened,
               count(*) filter (where exists (select 1 from public.mail_events e where e.email_id = m.sent_id and e.type = 'clicked')) as clicked,
               count(*) filter (where exists (select 1 from public.mail_events e where e.email_id = m.sent_id and e.type = 'bounced')) as bounced,
               count(*) filter (where exists (select 1 from public.mail_events e where e.email_id = m.sent_id and e.type = 'complained')) as complained,
               count(*) filter (where m.state = 'failed'
                                   or exists (select 1 from public.mail_events e where e.email_id = m.sent_id and e.type = 'failed')) as failed
          from public.announcement_mails m
         where jsonb_typeof(p_ids) = 'array'
           and m.announcement in (select e::bigint from jsonb_array_elements_text(p_ids) e where e ~ '^[0-9]{1,18}$')
         group by m.announcement
      ) s
$$;

revoke all on function public.announce_audience(jsonb, boolean, timestamptz) from public, anon, authenticated;
grant execute on function public.announce_audience(jsonb, boolean, timestamptz) to service_role;
revoke all on function public.announce_keep_mail(bigint, boolean, text, text, text, jsonb, boolean, text, text, jsonb) from public, anon, authenticated;
grant execute on function public.announce_keep_mail(bigint, boolean, text, text, text, jsonb, boolean, text, text, jsonb) to service_role;
revoke all on function public.mail_desk_people(text, boolean, integer) from public, anon, authenticated;
grant execute on function public.mail_desk_people(text, boolean, integer) to service_role;
revoke all on function public.mail_desk_picked(jsonb, boolean) from public, anon, authenticated;
grant execute on function public.mail_desk_picked(jsonb, boolean) to service_role;
revoke all on function public.announce_mail_stats(jsonb) from public, anon, authenticated;
grant execute on function public.announce_mail_stats(jsonb) to service_role;
