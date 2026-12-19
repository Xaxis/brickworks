-- A response reaches the member, 2026-12-19 (unit commfixA; uxaudit16's
-- TEN.md 1 and 2; api/_notifications.js, api/_comments.js, api/share.js).
--
-- Today no member has made anything public (0 founders), so a member's first
-- act is the first anyone makes, and each response to it was silent until
-- they came back by chance: a follow told nobody, and the day's email was off
-- for every kind until they found Settings. This file adds:
--
--   follow                    a twelfth kind: "{who} started following you",
--                             in the bell and /notifications (a group a day,
--                             follows-YYYY-MM-DD), and in the day's email for
--                             those who chose it. Told once the account hears
--                             of follows (notification_follows_on): asked at
--                             its first public act, either answer, or a follow
--                             chosen in Settings; then here by default, never
--                             pushed or mailed unless chosen. Until then no
--                             follow row is made for it, so the live API and
--                             apps of before this file never count or list
--                             one they have no words for (the lead, 12-19).
--                             Who follows you stays nobody else's to read:
--                             only the person followed is told, and only of
--                             a follower who may be seen in public
--                             (follow_state's own rule for the count).
--   notification_prefs.mail_asked_at
--                             when the account was asked, at its first public
--                             act (Share > List it in the gallery > Publish),
--                             "Email me once a day when someone comments,
--                             makes their own version or follows me".
--   responses_mail            that answer kept (comments and remixes in
--                             mail_choices, follow in notification_prefs.email)
--                             and read back: {asked, comments, remixes,
--                             follow, email}. Nobody is mailed who was not
--                             asked: nothing is turned on for anybody here.
--   digest_stop               the day's email's one-press stop (the mail's
--                             List-Unsubscribe and its Stop these emails
--                             link): every kind of it off at once.
--
-- Replaced, from production's own bodies (read 2026-12-19 06:50Z with
-- pg_get_functiondef), each with its one addition:
--   notification_kinds        + 'follow'
--   notification_mailed_here  + 'follow' (its email is chosen in Settings'
--                             grid, as a reply's is)
--   notification_group        a follow's group is follows-<its UTC day>
--   notification_done         its key pattern takes follows-YYYY-MM-DD
--   notification_rows         + the follow rows, last, for an account that
--                             hears of follows
--   notification_prefs_of     its default here: notification_here_default
--   notification_choose       a here box starts from notification_here_default,
--                             so one changed on a site of before this file
--                             never turns follows on
-- claim_comment_digest, notification_counts, notification_count_kept and
-- push_collect are not replaced: each reads notification_rows and the kinds
-- through the functions above, so a follow is counted, kept, chosen, mailed
-- and pushed as every other kind is, and for nobody who does not hear of them.
--
-- Only additions: one column (nullable, no default), four functions, and
-- seven bodies that each say one thing more. No row is changed, nothing
-- dropped or renamed. (Read 06:55Z: no notification_prefs row has a here set
-- of its own, so nobody's chosen kinds leave the new one out. Read 07:15Z:
-- production has 2 follows, both of the house account, which never hears of
-- follows: today's live API would count none.)
--
-- Dry run (tools/apply_sql.mjs --dry --try=tools/responses_reach_try.sql
-- --table=notification_prefs), 2026-12-19 07:19Z, rolled back: the file ran;
-- the kinds twelve, follow after likes, its group follows-2026-12-19. Ada, never
-- asked: {asked false, all off}. The old path first: Bob follows her before
-- her ask, and she has no follow row, a count of 0 and no follow in her here;
-- a here box changed as a site of before changes it (likes off, then on)
-- leaves follows off. Bob lets go. She says yes: comments and remixes on in
-- mail_choices, email ["follow"], she hears of follows, and her own here
-- (set by the likes box) has a follow. Bob follows her and comments: her rows
-- are the comment and the follow, both naming "Bob Try"; her count 2, kept 2,
-- and 1 once that day's follows are Done. Bob, never asked, ticks a follow
-- here in Settings: he hears of follows. Production's 2 follows (both of the
-- house): told to nobody. claim_comment_digest(Ada): her
-- digest with 1 comment and notices ["follow"]. Cy said no, and Bob was never
-- asked: no digest for either. digest_stop(Ada): all off, asked kept; an
-- account that is gone: refused nobody. Of production's own rows none was
-- asked or mailed a follow (only the tries' Ada and Cy were asked).
--
-- Who may touch what: the server alone, as notification_prefs.sql's: each
-- function security definer and granted to the service role only.

alter table public.notification_prefs add column if not exists mail_asked_at timestamptz;

-- The twelve kinds a person chooses, in the order Settings shows them.
create or replace function public.notification_kinds()
 RETURNS text[]
 LANGUAGE sql
 IMMUTABLE
AS $function$
    select array['comment', 'reply', 'mention', 'photo', 'remix', 'likes', 'follow', 'talk', 'challenge', 'result',
                 'achievement', 'news']::text[]
$function$;

-- The kinds whose email is chosen here (the rest by mail_choices and news).
create or replace function public.notification_mailed_here()
 RETURNS text[]
 LANGUAGE sql
 IMMUTABLE
AS $function$
    select array['reply', 'mention', 'likes', 'talk', 'challenge', 'result', 'achievement', 'follow']::text[]
$function$;

-- A row's group of the page; a day's follows are one.
create or replace function public.notification_group(raw text, model text, item jsonb)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
    select case
        when raw = 'achievement' then 'achievements'
        when raw in ('challenge_open', 'challenge_closing', 'challenge_won') then 'challenge-' || coalesce(item->>'challenge', '0')
        when raw = 'announcement' then 'announcement-' || coalesce(item->>'announcement', '0')
        when raw in ('talk_reply', 'talk_mention') then 'talk-' || coalesce(item->>'thread', '0')
        when raw = 'follow' then 'follows-' || coalesce(item->>'day', '')
        else coalesce(model, '')
    end
$function$;

create or replace function public.notification_done(viewer uuid, p_group text, p_at timestamp with time zone, p_undo boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
    p public.notification_prefs;
    was timestamptz;
    mark timestamptz;
begin
    if viewer is null then
        return null;
    end if;
    if p_group is not null and p_group !~ '^(?:[A-Za-z0-9]{10}|achievements|(?:challenge|announcement|talk)-[0-9]{1,12}|follows-[0-9]{4}-[0-9]{2}-[0-9]{2})$' then
        raise exception 'brickworks: say which group: a model, achievements, follows- and its day, or challenge-, announcement- or talk- and its number'
            using errcode = '22023';
    end if;
    if p_at is null and not coalesce(p_undo, false) then
        raise exception 'brickworks: say up to when: at' using errcode = '22023';
    end if;
    if p_at is not null and (p_at > now() + interval '5 minutes' or p_at < now() - interval '91 days') then
        raise exception 'brickworks: at is a time of the last 90 days' using errcode = '22023';
    end if;
    if not public.may_act(viewer::text, 'notification_done', 600, 5000) then
        return jsonb_build_object('refused', 'busy');
    end if;
    perform pg_advisory_xact_lock(hashtext('notification_prefs:' || viewer::text));
    insert into public.notification_prefs (account) values (viewer) on conflict (account) do nothing;
    select * into p from public.notification_prefs n where n.account = viewer;
    was := case when p_group is null then p.done_all else (p.done->>p_group)::timestamptz end;
    mark := case when coalesce(p_undo, false) then p_at
                 else greatest(coalesce(was, '-infinity'::timestamptz), p_at) end;
    if p_group is null then
        update public.notification_prefs n set done_all = mark, at = now() where n.account = viewer;
    else
        -- Kept 91 days, as long as anything is listed.
        update public.notification_prefs n
           set done = (select coalesce(jsonb_object_agg(e.key, e.value), '{}'::jsonb)
                         from jsonb_each(n.done) e
                        where e.key <> p_group and (e.value #>> '{}')::timestamptz > now() - interval '91 days')
                      || case when mark is null then '{}'::jsonb else jsonb_build_object(p_group, mark) end,
               at = now()
         where n.account = viewer;
    end if;
    return jsonb_build_object('group', p_group, 'at', mark, 'before', was);
end;
$function$;

-- Whether [viewer] hears of follows: once asked at their first public act
-- (Share's ask, either answer: mail_asked_at), or once they chose a follow
-- here or by email in Settings. Until then no follow row is made for them,
-- so a site or an app of before this file, which has no words for one, never
-- counts or lists one: between this file and its code going live, the live
-- API's bell and /notifications are as they were (the lead, 12-19).
create or replace function public.notification_follows_on(viewer uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
    select exists (select 1 from public.notification_prefs p
                    where p.account = viewer
                      and (p.mail_asked_at is not null
                           or 'follow' = any (coalesce(p.here, '{}'::text[]))
                           or 'follow' = any (coalesce(p.email, '{}'::text[]))))
$$;
revoke all on function public.notification_follows_on(uuid) from public, anon, authenticated;
grant execute on function public.notification_follows_on(uuid) to service_role;

-- The kinds here of an account that never chose its own: every kind, and a
-- follow once it hears of follows (notification_follows_on).
create or replace function public.notification_here_default(viewer uuid)
returns text[]
language sql
stable
security definer
set search_path = public
as $$
    select case when public.notification_follows_on(viewer) then public.notification_kinds()
                else array_remove(public.notification_kinds(), 'follow') end
$$;
revoke all on function public.notification_here_default(uuid) from public, anon, authenticated;
grant execute on function public.notification_here_default(uuid) to service_role;

-- What [viewer] chose, the default here as notification_here_default says.
create or replace function public.notification_prefs_of(viewer uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
    select jsonb_build_object(
        'kept', p.account is not null,
        'here', to_jsonb(coalesce(p.here, public.notification_here_default(viewer))),
        'push', to_jsonb(coalesce(p.push, array['reply', 'mention']::text[])),
        'email', to_jsonb(coalesce(p.email, '{}'::text[])),
        'muted', to_jsonb(coalesce(p.muted, '{}'::text[])),
        'done', coalesce(p.done, '{}'::jsonb),
        'done_all', p.done_all)
      from (select 1) one
      left join public.notification_prefs p on p.account = viewer
     where viewer is not null
$function$;

-- One choice, the here it changes starting from notification_here_default:
-- a here box changed on a site of before this file never turns follows on.
create or replace function public.notification_choose(viewer uuid, p_kind text, p_channel text, p_on boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
    p public.notification_prefs;
    now_on text[];
begin
    if viewer is null then
        return null;
    end if;
    if p_kind is null or not (p_kind = any (public.notification_kinds())) then
        raise exception 'brickworks: say a kind: %', array_to_string(public.notification_kinds(), ', ') using errcode = '22023';
    end if;
    if p_channel is null or p_channel not in ('here', 'push', 'email') then
        raise exception 'brickworks: say here, push or email' using errcode = '22023';
    end if;
    if p_on is null then
        raise exception 'brickworks: say on: true or on: false' using errcode = '22023';
    end if;
    if p_channel = 'email' and not (p_kind = any (public.notification_mailed_here())) then
        raise exception 'brickworks: the email of % is chosen with the day''s email', p_kind using errcode = '22023';
    end if;
    if not public.may_act(viewer::text, 'notification_prefs', 240, 2000) then
        return jsonb_build_object('refused', 'busy');
    end if;
    perform pg_advisory_xact_lock(hashtext('notification_prefs:' || viewer::text));
    insert into public.notification_prefs (account) values (viewer) on conflict (account) do nothing;
    select * into p from public.notification_prefs n where n.account = viewer;
    now_on := case p_channel when 'here' then coalesce(p.here, public.notification_here_default(viewer))
                             when 'push' then coalesce(p.push, array['reply', 'mention']::text[])
                             else coalesce(p.email, '{}'::text[]) end;
    now_on := case when p_on then array(select distinct k from unnest(now_on || p_kind) k order by k)
                   else array_remove(now_on, p_kind) end;
    update public.notification_prefs n
       set here = case when p_channel = 'here' then now_on else n.here end,
           push = case when p_channel = 'push' then now_on else n.push end,
           email = case when p_channel = 'email' then now_on else n.email end,
           email_since = case when p_channel = 'email' and p_on and cardinality(coalesce(n.email, '{}'::text[])) = 0
                              then now() else n.email_since end,
           at = now()
     where n.account = viewer;
    return public.notification_prefs_of(viewer);
end;
$function$;

-- What happened to [viewer]'s models, and since this file who started
-- following them (the last part), once they hear of follows.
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
$function$;

-- ---------------------------------------------------------------------------
-- The ask, and its answer.

-- [p_account]'s answer to "Email me once a day when someone comments, makes
-- their own version or follows me" (p_on true or false), kept; with p_on
-- null only read. {asked, comments, remixes, follow, email}: [asked] once
-- they answered, or already have any of the three by email (chosen in
-- Settings), so they are not asked again. Yes turns on the day's email of
-- comments on their models and own versions of them (mail_choices, as
-- Settings' boxes do) and of follows (notification_prefs.email); no turns
-- those three off. Nothing else they chose is touched.
create or replace function public.responses_mail(p_account uuid, p_on boolean default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    p public.notification_prefs;
    m jsonb;
begin
    if p_account is null then
        return null;
    end if;
    if p_on is not null then
        if not public.may_act(p_account::text, 'notification_prefs', 240, 2000) then
            return jsonb_build_object('refused', 'busy');
        end if;
        perform public.mail_kinds(p_account, jsonb_build_object('comments', p_on, 'remixes', p_on));
        perform pg_advisory_xact_lock(hashtext('notification_prefs:' || p_account::text));
        insert into public.notification_prefs (account) values (p_account) on conflict (account) do nothing;
        update public.notification_prefs n
           set email = case when p_on
                            then array(select distinct k from unnest(coalesce(n.email, '{}'::text[]) || 'follow'::text) k order by k)
                            else array_remove(coalesce(n.email, '{}'::text[]), 'follow') end,
               email_since = case when p_on and cardinality(coalesce(n.email, '{}'::text[])) = 0
                                  then now() else n.email_since end,
               -- Asked, either answer, it hears of follows from now: a here
               -- set of its own before then (with no follow, which it could
               -- not choose) has a follow from the first ask on.
               here = case when n.mail_asked_at is null and n.here is not null and not ('follow' = any (n.here))
                           then array(select distinct k from unnest(n.here || 'follow'::text) k order by k)
                           else n.here end,
               mail_asked_at = coalesce(n.mail_asked_at, now()),
               at = now()
         where n.account = p_account;
    end if;
    m := public.mail_kinds(p_account, null);
    select * into p from public.notification_prefs n where n.account = p_account;
    return jsonb_build_object(
        'asked', p.mail_asked_at is not null or (m->>'comments')::boolean or (m->>'remixes')::boolean
                 or 'follow' = any (coalesce(p.email, '{}'::text[])),
        'comments', (m->>'comments')::boolean,
        'remixes', (m->>'remixes')::boolean,
        'follow', 'follow' = any (coalesce(p.email, '{}'::text[])),
        'email', (select u.email from auth.users u where u.id = p_account));
end;
$$;
revoke all on function public.responses_mail(uuid, boolean) from public, anon, authenticated;
grant execute on function public.responses_mail(uuid, boolean) to service_role;

-- The day's email stopped, from its own link (api/_comments.js digestStop,
-- which checks the link's signature first): every kind it can tell of off,
-- the feed's and Settings' grid's alike. {stopped: true}, or {refused:
-- nobody} for an account that is gone. News is its own choice and stays.
create or replace function public.digest_stop(p_account uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
    if p_account is null or not exists (select 1 from auth.users u where u.id = p_account) then
        return jsonb_build_object('refused', 'nobody');
    end if;
    perform public.mail_kinds(p_account, '{"comments": false, "models": false, "versions": false, "photos": false, "remixes": false}'::jsonb);
    perform pg_advisory_xact_lock(hashtext('notification_prefs:' || p_account::text));
    insert into public.notification_prefs (account) values (p_account) on conflict (account) do nothing;
    update public.notification_prefs n
       set email = '{}'::text[], mail_asked_at = coalesce(n.mail_asked_at, now()), at = now()
     where n.account = p_account;
    return jsonb_build_object('stopped', true);
end;
$$;
revoke all on function public.digest_stop(uuid) from public, anon, authenticated;
grant execute on function public.digest_stop(uuid) to service_role;
