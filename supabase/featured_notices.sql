-- Being seen is told, 2026-12-27 (unit featuredtell; docs/APP_UX16.md F7 and
-- unit 8; api/_featured.js, api/admin.js, api/_notifications.js).
--
-- The gallery featured 27 models and named 4 weekly picks in the 30 days to
-- 12-25, and no maker was told. This file adds what tells them, once each:
--
--   featured_notices          one row a model a slot: today's featured model
--                             (featured) or this week's pick (pick), for the
--                             account that made it, written by the job that
--                             chose it (the daily cron's runFeatures, and the
--                             owner's own pick in /admin) the moment it was
--                             kept. Its key is the model and the slot, so a
--                             model featured again four weeks later, or a
--                             second run of the same day, is never told twice.
--   featured_notice_make      that row made, for a model the gallery shows a
--                             visitor (gallery_shows), unless its maker is one
--                             of the house's own accounts ([p_house], the
--                             handles api/_showcase.js SHOWCASE_HANDLES names:
--                             Brickworks' own and BrickManBill): {made} or
--                             {made: false, refused: not_in_gallery | house |
--                             told}.
--
-- Replaced, from production's own bodies (read 2026-12-27 02:44Z with
-- pg_get_functiondef, read only), each with its one addition:
--   notification_rows         + the featured rows, last: "featured", its
--                             model, {model, name, slot, day}, while the
--                             model is still published and not barred (one no
--                             longer public tells nothing); grouped under its
--                             model (notification_group's own else), read as
--                             its model's group is opened (notification_read)
--   notification_kind         a featured row is chosen as an achievement: its
--                             kind in Settings is "Levels you reach, and your
--                             models featured", here, pushed and mailed as
--                             that box says, so no thirteenth kind and no
--                             account whose own here set lacks it
-- notification_counts, notification_count_kept, push_collect and
-- claim_comment_digest are not replaced: each reads notification_rows and
-- notification_kind, so a featured row is counted, kept, pushed and mailed as
-- every other row is.
--
-- No row is made by this file, and featured_notice_make is called only by the
-- code that comes with it: between this file and that code going live, the
-- live API and apps of before (which have no words for the kind) never meet a
-- featured row. Code that goes live first finds featured_notice_make missing
-- (404) and features as before, telling nobody (api/_featured.js tellMaker).
--
-- Only additions: one table, one function, and two bodies that each say one
-- thing more. Nothing dropped or renamed; no row of anybody's changed.
--
-- Dry run (tools/apply_sql.mjs --dry --try=tools/featured_notices_try.sql
-- --table=featured_notices): see the try file's header for what it proves.
--
-- Who may touch what: the server alone. The table is reachable by no key a
-- page has, nor by the service role but through the function, which is
-- security definer and granted to the service role only.

create table if not exists public.featured_notices (
    model  text not null references public.shared_models (id) on delete cascade,
    slot   text not null check (slot in ('featured', 'pick')),
    owner  uuid not null,
    day    date not null,
    at     timestamptz not null default now(),
    primary key (model, slot)
);
create index if not exists featured_notices_owner on public.featured_notices (owner, at desc);
alter table public.featured_notices enable row level security;
revoke all on public.featured_notices from public, anon, authenticated, service_role;

-- [p_model] was made [p_slot] ('featured' or 'pick') for [p_day] (a pick's:
-- its week's Monday): its maker told once, unless the gallery does not show
-- it to a visitor, or its maker's handle is one of [p_house].
create or replace function public.featured_notice_make(p_slot text, p_model text, p_day date, p_house text[] default '{}')
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    m public.shared_models;
    made boolean;
begin
    if p_slot is null or p_slot not in ('featured', 'pick') then
        raise exception 'brickworks: say featured or pick' using errcode = '22023';
    end if;
    if p_day is null then
        raise exception 'brickworks: say the day it was made so' using errcode = '22023';
    end if;
    select * into m from public.shared_models s where s.id = p_model;
    if not found or not public.gallery_shows(m, false) then
        return jsonb_build_object('made', false, 'refused', 'not_in_gallery');
    end if;
    if exists (select 1 from public.people p
                where p.account = m.owner and p.handle = any (coalesce(p_house, '{}'::text[]))) then
        return jsonb_build_object('made', false, 'refused', 'house');
    end if;
    insert into public.featured_notices (model, slot, owner, day)
    values (m.id, p_slot, m.owner, p_day)
    on conflict on constraint featured_notices_pkey do nothing;
    made := found;
    return case when made then jsonb_build_object('made', true)
                else jsonb_build_object('made', false, 'refused', 'told') end;
end;
$$;
revoke all on function public.featured_notice_make(text, text, date, text[]) from public, anon, authenticated;
grant execute on function public.featured_notice_make(text, text, date, text[]) to service_role;

-- A row of notification_rows' kind as the kind a person chooses; a model
-- featured or picked as a level reached is.
CREATE OR REPLACE FUNCTION public.notification_kind(raw text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
    select case raw
        when 'talk_mention' then 'mention'
        when 'talk_reply' then 'talk'
        when 'challenge_open' then 'challenge'
        when 'challenge_closing' then 'challenge'
        when 'challenge_won' then 'result'
        when 'announcement' then 'news'
        when 'featured' then 'achievement'
        else raw
    end
$function$;

-- What happened to [viewer]'s models, who started following them, and since
-- this file which of them the gallery featured or picked (the last part).
CREATE OR REPLACE FUNCTION public.notification_rows(viewer uuid, since timestamp with time zone, until timestamp with time zone)
 RETURNS TABLE(kind text, at timestamp with time zone, model text, item jsonb)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
    with mine as (
        select m.id, m.name from public.shared_models m
         where m.owner = viewer and m.published and not m.barred),
    threads as (
        -- The conversations the viewer is in: each comment of theirs, or
        -- the one they replied to, from when they joined it.
        select coalesce(o.parent, o.id) as root, min(o.at) as joined, bool_or(o.parent is null) as theirs
          from public.model_comments o
         where o.author = viewer and o.removed_at is null
         group by coalesce(o.parent, o.id))
    select f.kind, f.at,
           case when f.kind = 'remix' then f.item->>'of' else f.item->>'model' end,
           f.item || case when k.parent is not null then jsonb_build_object('parent', k.parent) else '{}'::jsonb end
      from public.feed_rows(viewer, since, until) f
      left join public.model_comments k on f.kind = 'comment' and k.id = (f.item->>'comment')::bigint
     where (f.kind in ('comment', 'remix') or (f.kind = 'photo' and (f.item->>'yours')::boolean))
       and public.comment_parent_shown(k.parent)
       -- Told below, as a reply.
       and not exists (select 1 from threads t where t.root = k.parent and k.at > t.joined)
    union all
    -- A reply in one of those, by somebody else, in this life of its
    -- link (comments_on's rule).
    select 'reply'::text, k.at, k.model,
           jsonb_build_object('comment', k.id, 'parent', k.parent, 'yours', t.theirs, 'model', k.model,
                              'name', m.name, 'version', k.version, 'step', k.step, 'said', left(k.body, 240),
                              'by', public.feed_who(k.author))
      from threads t
      join public.model_comments k on k.parent = t.root and k.at > t.joined
      join public.shared_models m on m.id = k.model
     where k.author <> viewer and m.published and not m.barred
       and k.removed_at is null and k.hidden_at is null and public.shown_publicly(k.author)
       and public.comment_parent_shown(k.parent)
       and k.at >= coalesce((select min(v.at) from public.share_versions v where v.model = k.model), '-infinity')
       and k.at > since and k.at <= until
    union all
    select 'likes'::text, max(l.at), m.id,
           jsonb_build_object('model', m.id, 'name', m.name, 'likes', count(*),
                              'day', to_char(l.at at time zone 'UTC', 'YYYY-MM-DD'))
      from public.model_likes l
      join mine m on m.id = l.model
     where l.account <> viewer and l.at > since and l.at <= until
     group by m.id, m.name, to_char(l.at at time zone 'UTC', 'YYYY-MM-DD')
    union all
    select 'result'::text, c.settled_at, m.id,
           jsonb_build_object('model', m.id, 'name', m.name, 'challenge', c.id, 'title', c.title,
                              'way', e.way, 'won', w.model is not null, 'votes', w.votes)
      from public.challenge_entries e
      join public.challenges c on c.id = e.challenge
      join mine m on m.id = e.model
      left join public.challenge_winners w on w.challenge = c.id and w.way = e.way and w.model = e.model
     where e.owner = viewer and c.settled_at is not null
       and c.settled_at > since and c.settled_at <= until
    union all
    select 'achievement'::text, a.at, null::text,
           jsonb_build_object('track', a.track, 'level', max(a.level), 'of', cardinality(l.steps),
                              'reached', l.steps[max(a.level)], 'next', l.steps[max(a.level) + 1],
                              'read', bool_and(a.read_at is not null))
      from public.achievement_marks a
      join public.achievement_ladders() l on l.track = a.track
     where a.account = viewer and a.at > since and a.at <= until
     group by a.track, a.at, l.steps
    union all
    -- A challenge opened (or, told later, was told), and the start of its
    -- last two days, unless the viewer entered it: for an account that may
    -- enter, made before then, until the challenge ended. A test account
    -- hears of the test challenges, every other account of the others.
    select k.kind, k.at, null::text,
           jsonb_build_object('challenge', c.id, 'title', c.title, 'ends_on', c.ends_on, 'test', c.test,
                              'read', coalesce(r.at >= k.at, false))
      from public.challenges c
     cross join lateral (
            select greatest(c.starts_on::timestamp at time zone 'utc', coalesce(c.announced_at, '-infinity')) as opened,
                   (c.ends_on - 1)::timestamp at time zone 'utc' as closing) d
     cross join lateral (values ('challenge_open'::text, d.opened), ('challenge_closing'::text, d.closing)) k(kind, at)
      left join public.challenge_reads r on r.account = viewer and r.challenge = c.id
     where c.test = public.trust_is_test_account(viewer)
       and public.trust_may_go_public(viewer) and not public.is_barred(viewer)
       and k.at > since and k.at <= until and k.at <= now()
       and (c.ended_at is null or c.ended_at > k.at)
       and k.at > (select u.created_at from auth.users u where u.id = viewer)
       and (k.kind = 'challenge_open'
            or (d.closing > d.opened
                and not exists (select 1 from public.challenge_entries e where e.challenge = c.id and e.owner = viewer)))
    union all
    -- Who won, for whoever voted in it and entered nothing (an entrant
    -- hears as 'result', under their model); [picked] when a model they
    -- voted for won.
    select 'challenge_won'::text, c.settled_at, null::text,
           jsonb_build_object('challenge', c.id, 'title', c.title, 'ends_on', c.ends_on, 'test', c.test,
                              'picked', exists (select 1 from public.challenge_votes v
                                                  join public.challenge_winners w
                                                    on w.challenge = v.challenge and w.way = v.way and w.model = v.model
                                                 where v.challenge = c.id and v.voter = viewer),
                              'read', coalesce(r.at >= c.settled_at, false))
      from public.challenges c
      left join public.challenge_reads r on r.account = viewer and r.challenge = c.id
     where c.settled_at is not null and c.settled_at > since and c.settled_at <= until
       and exists (select 1 from public.challenge_votes v where v.challenge = c.id and v.voter = viewer)
       and not exists (select 1 from public.challenge_entries e where e.challenge = c.id and e.owner = viewer)
    union all
    -- A comment or a reply that names the viewer (@handle), by somebody
    -- else, as a reply is told: unless the viewer hears it already, as a
    -- comment on their own model or a reply in their own conversation.
    select 'mention'::text, k.at, k.model,
           jsonb_build_object('comment', k.id, 'parent', k.parent, 'model', k.model, 'name', m.name,
                              'version', k.version, 'step', k.step, 'said', left(k.body, 240),
                              'by', public.feed_who(k.author))
      from public.comment_mentions n
      join public.model_comments k on k.id = n.comment
      join public.shared_models m on m.id = k.model
     where n.account = viewer and k.author <> viewer and m.owner <> viewer and m.published and not m.barred
       and k.removed_at is null and k.hidden_at is null and public.shown_publicly(k.author)
       and public.comment_parent_shown(k.parent)
       and not exists (select 1 from threads t where t.root = k.parent and k.at > t.joined)
       and k.at >= coalesce((select min(v.at) from public.share_versions v where v.model = k.model), '-infinity')
       and k.at > since and k.at <= until
    union all
    -- An announcement from the owner, to each account it was sent to.
    select * from public.announcement_rows(viewer, since, until)
    union all
    -- Talk: a new post in a thread the viewer follows, and one naming them.
    select * from public.talk_notice_rows(viewer, since, until)
    union all
    -- Somebody started following the viewer (commfixA): a row each, named,
    -- grouped by the UTC day it came (notification_group). Only a follower
    -- who may be seen in public, as the count on a profile counts them
    -- (follow_state); following again after letting go is told again.
    select 'follow'::text, f.at, null::text,
           jsonb_build_object('by', public.feed_who(f.follower),
                              'day', to_char(f.at at time zone 'UTC', 'YYYY-MM-DD'))
      from public.follows f
     where f.followed = viewer and f.follower <> viewer
       and public.notification_follows_on(viewer)
       and public.trust_may_go_public(f.follower) and public.shown_publicly(f.follower)
       and f.at > since and f.at <= until
    union all
    -- A model of the viewer's that the gallery featured or picked
    -- (featuredtell): once a model a slot (featured_notices), under its model,
    -- while it is still public.
    select 'featured'::text, n.at, n.model,
           jsonb_build_object('model', n.model, 'name', m.name, 'slot', n.slot,
                              'day', to_char(n.day, 'YYYY-MM-DD'))
      from public.featured_notices n
      join mine m on m.id = n.model
     where n.owner = viewer and n.at > since and n.at <= until
$function$;
