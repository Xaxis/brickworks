-- This week (weekly, 2026-12-09; growth1's PLAN § 5, docs/ADMIN.md § The
-- mail desk, api/_mail_desk.js weeklyDraft): an announcement's audience of
-- its own for the people who asked for news, so the Monday draft reaches
-- only them. They asked with the box at sign-up ("Tell me about challenges
-- and new builds, once a week", unticked until they tick it) or under
-- Settings › Email; nobody else is ever in it.
--
-- Only additions: the audience's check widened to take "news" (every row it
-- held before still holds it: nothing is dropped or narrowed), and
-- announce_audience replaced, from production's body of 2026-12-09 (read
-- with pg_get_functiondef: mail_desk.sql's, picked and all) with one more
-- kind and nothing else. Applying it again changes nothing.
--
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node --env-file=.env tools/apply_sql.mjs supabase/weekly.sql --table=announcements
--
-- Dry run, made-up accounts in a rolled-back transaction:
--
--   ... node --env-file=.env tools/apply_sql.mjs supabase/weekly.sql --dry --try=tools/weekly_try.sql --table=announcements

do $$
begin
    -- The audience's check, widened: the six kinds as they were, and
    -- "news" beside them (a kind with nothing else to say: 500 bytes);
    -- "picked" as mail_desk.sql made it. Replaced in the one statement, so
    -- no moment is without it.
    if not exists (select 1 from pg_constraint where conname = 'announcements_audience'
                     and conrelid = 'public.announcements'::regclass and pg_get_constraintdef(oid) like '%''news''%') then
        alter table public.announcements drop constraint if exists announcements_audience,
            add constraint announcements_audience check (jsonb_typeof(audience) = 'object' and (
                (audience->>'kind' in ('everyone', 'plan', 'beta', 'since', 'published', 'person', 'news')
                    and octet_length(audience::text) <= 500)
                or (audience->>'kind' = 'picked' and jsonb_typeof(audience->'accounts') = 'array'
                    and jsonb_array_length(audience->'accounts') between 1 and 500
                    and octet_length(audience::text) <= 24000)));
    end if;
end $$;

-- Who an announcement is for: as mail_desk.sql's (production's body), with
-- "news": the accounts whose choice of news by email is on now, barred ones
-- left out as from every group. Mail still goes only as announce.sql's
-- announce_mail_take says (chosen before it went, an address that takes
-- mail); this is who sees it on their Notifications page too.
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
             when 'news' then exists (select 1 from public.news_mail n where n.account = u.id and n.news)
             when 'plan' then p_audience->>'mode' in ('test', 'live') and coalesce((
                    select case when pg_input_is_valid(s.value, 'jsonb') then s.value::jsonb->'value'->'plan'->>'key' end
                      from public.admission_snapshots s
                     where s.key = 'admission:v2:brickworks:' || (p_audience->>'mode') || ':c:' || u.id::text
                       and s.value <> ''),
                    case when (p_audience->>'default') = 'true' then p_audience->>'plan' end) = p_audience->>'plan'
             else false
           end
$$;

revoke all on function public.announce_audience(jsonb, boolean, timestamptz) from public, anon, authenticated;
grant execute on function public.announce_audience(jsonb, boolean, timestamptz) to service_role;
