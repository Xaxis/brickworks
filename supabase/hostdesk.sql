-- The host's desk, the welcome note and the remix thanks line, 2026-12-13
-- (hostdesk; bench/results/community1-2026-12-12/COMMUNITY.txt items 2, 6
-- and 7).
--
-- 2. Every first public act answered by a person within a day. A reply to a
--    newcomer's first post raised the chance they post again from 44% to
--    56% (Joyce & Kraut 2006). /admin › People › Firsts lists each
--    account's first comment, first Talk post, first published model, first
--    challenge entry and first photo of a build, oldest waiting first, with
--    a reply box that posts from the owner's own signed-in session through
--    the site's own API (web/composer.js). Answered is read, never typed: a
--    reply or comment of the owner's after it, where its maker hears of it;
--    or the owner's mark (first_marks) for one answered elsewhere.
-- 6. The welcome note: one plain mail from the owner the day after sign-up,
--    sent once. Built switched off (site_settings welcome_note, never set,
--    is off); welcome_notes keeps who was sent it, claimed before it is
--    sent, so nobody is ever sent two.
-- 7. A thanks line on a remix: one optional line its maker writes as they
--    publish it ("Thanks to @sam for the roof"), shown under the remix's
--    credit and in the original's Remixes tree, and told to the original's
--    maker. Credit written by a person nearly doubled the warm replies to a
--    remix on Scratch; automatic credit changed little (CHI 2011).
--
-- Only additions, applied after comments.sql, replies.sql, talk.sql,
-- builds.sql, challenges.sql, people.sql and test_models.sql (admin_firsts
-- reads their tables): three tables and one function. No existing row,
-- column or function is changed by this file, and nothing is dropped.
--
--   first_marks     a first the owner marked answered by hand
--     kind, ref     which first: its kind and its row's id
--     marked_at     when
--     by            who marked it (the owner's address, as the audit says)
--   welcome_notes   one row a person sent the welcome note (or claimed)
--     account       whose; it goes with their account
--     at            when it was claimed
--     state         claimed, then sent or failed
--     said          what Resend said, when it failed
--   remix_thanks    a remix's thanks line, one a remix
--     model         the remix (shared_models.id); it goes with its model
--     words         the line, 1 to 140 characters, one line
--     at            when it was written
--
-- Who may do what: only the server. Each table is written and read with the
-- secret key by api/admin.js (first_marks), the welcome note's cron step
-- (welcome_notes) and api/share.js (remix_thanks). No key a page has may
-- read or write any: no grant, no policy. admin_firsts is granted to the
-- service role alone, as every admin_* function is.
--
-- Either order works: the code before this file never reads it, and the
-- code after it says Firsts is not open yet, keeps no thanks line and
-- sends no note (which is off anyway) until it is here.
--
--   PG_MODULE=... node tools/apply_sql.mjs supabase/hostdesk.sql --dry --try=tools/hostdesk_try.sql

create table if not exists public.first_marks (
    kind       text not null check (kind in ('comment', 'talk', 'model', 'entry', 'photo')),
    ref        text not null check (ref ~ '^[A-Za-z0-9:]{1,40}$'),
    marked_at  timestamptz not null default now(),
    by         text check (by is null or char_length(by) <= 320),
    primary key (kind, ref)
);
alter table public.first_marks enable row level security;
revoke all on public.first_marks from public, anon, authenticated;
grant select, insert, delete on public.first_marks to service_role;

create table if not exists public.welcome_notes (
    account  uuid primary key references auth.users (id) on delete cascade,
    at       timestamptz not null default now(),
    state    text not null default 'claimed' check (state in ('claimed', 'sent', 'failed')),
    said     text check (said is null or char_length(said) <= 300)
);
alter table public.welcome_notes enable row level security;
revoke all on public.welcome_notes from public, anon, authenticated;
grant select, insert, update on public.welcome_notes to service_role;

create table if not exists public.remix_thanks (
    model  text primary key references public.shared_models (id) on delete cascade,
    words  text not null check (char_length(words) between 1 and 140 and words ~ '[^[:space:]]'
               and words !~ '[\x01-\x1f\x7f]'),
    at     timestamptz not null default now()
);
alter table public.remix_thanks enable row level security;
revoke all on public.remix_thanks from public, anon, authenticated;
grant select, insert, update, delete on public.remix_thanks to service_role;

-- Each account's first public act of each kind, in one pool (the checks'
-- own, whose addresses are at resend.dev, or everyone else's), made since
-- [p_since]: never the owner's ([p_owner]), the house's (Brickworks) or the
-- account that holds the links made with no account. Each says what it is,
-- whose, where, its words, and when the owner answered it: the first reply
-- or comment of the owner's after it where its maker hears of it (a reply
-- under a comment, or in the same comment's thread; a post in the same Talk
-- thread, which its writer follows; a comment on their model or entry, or
-- on the photo's model, which names them), or the owner's mark. flag: a
-- comment that is a reply, a post that starts its thread, a model listed in
-- the gallery. Oldest waiting first, then the answered, newest first; at
-- most [p_limit].
create or replace function public.admin_firsts(p_tests boolean, p_owner uuid, p_since timestamptz default null,
    p_limit integer default 200)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
with skip as (
    select u.id from auth.users u
     where u.id = p_owner or coalesce(u.raw_app_meta_data ->> 'unlisted_links', '') = 'true'
    union
    select p.account from public.people p where p.handle = 'brickworks'
),
pool as (
    select u.id, u.created_at from auth.users u
     where (lower(coalesce(u.email, '')) like '%@resend.dev') = p_tests
       and u.id not in (select s.id from skip s where s.id is not null)
),
since as (select coalesce(p_since, now() - interval '60 days') as at),
newest as (
    select v.model, max(v.n) as n from public.share_versions v group by v.model
),
firsts as (
    (select distinct on (c.author) 'comment'::text as kind, c.id::text as ref, c.author as account, c.at,
            c.model, null::bigint as thread, c.body as words, c.parent is not null as flag,
            (select min(r.at) from public.model_comments r
              where r.author = p_owner and r.removed_at is null and r.at > c.at
                and (r.parent = c.id or (c.parent is not null and r.parent = c.parent))) as answered_at,
            (select r.id::text from public.model_comments r
              where r.author = p_owner and r.removed_at is null and r.at > c.at
                and (r.parent = c.id or (c.parent is not null and r.parent = c.parent)) order by r.at limit 1) as answer
       from public.model_comments c join pool on pool.id = c.author
      where c.removed_at is null
      order by c.author, c.at, c.id)
    union all
    (select distinct on (p.author) 'talk', p.id::text, p.author, p.at, null, p.thread, p.body, p.first,
            (select min(r.at) from public.talk_posts r
              where r.author = p_owner and r.thread = p.thread and r.at > p.at and r.removed_at is null),
            (select r.id::text from public.talk_posts r
              where r.author = p_owner and r.thread = p.thread and r.at > p.at and r.removed_at is null order by r.at limit 1)
       from public.talk_posts p join pool on pool.id = p.author
       join public.talk_threads t on t.id = p.thread
      where p.removed_at is null and t.removed_at is null
      order by p.author, p.at, p.id)
    union all
    (select distinct on (m.owner) 'model', m.id, m.owner, m.created_at, m.id, null, m.name, m.listed,
            (select min(r.at) from public.model_comments r
              where r.author = p_owner and r.model = m.id and r.at > m.created_at and r.parent is null and r.removed_at is null),
            (select r.id::text from public.model_comments r
              where r.author = p_owner and r.model = m.id and r.at > m.created_at and r.parent is null and r.removed_at is null order by r.at limit 1)
       from public.shared_models m join pool on pool.id = m.owner
      where m.published and not coalesce(m.barred, false)
      order by m.owner, m.created_at, m.id)
    union all
    (select distinct on (e.owner) 'entry', e.challenge::text || ':' || e.model, e.owner, e.at, e.model, null, ch.title, false,
            (select min(r.at) from public.model_comments r
              where r.author = p_owner and r.model = e.model and r.at > e.at and r.parent is null and r.removed_at is null),
            (select r.id::text from public.model_comments r
              where r.author = p_owner and r.model = e.model and r.at > e.at and r.parent is null and r.removed_at is null order by r.at limit 1)
       from public.challenge_entries e join pool on pool.id = e.owner
       left join public.challenges ch on ch.id = e.challenge
      order by e.owner, e.at, e.model)
    union all
    (select distinct on (b.account) 'photo', b.id, b.account, b.at, b.model, null, b.words, false,
            (select min(r.at) from public.model_comments r
              where r.author = p_owner and r.model = b.model and r.at > b.at and r.parent is null and r.removed_at is null),
            (select r.id::text from public.model_comments r
              where r.author = p_owner and r.model = b.model and r.at > b.at and r.parent is null and r.removed_at is null order by r.at limit 1)
       from public.build_photos b join pool on pool.id = b.account
      where b.removed_at is null
      order by b.account, b.at, b.id)
),
shown as (
    select f.*, k.marked_at,
           least(f.answered_at, k.marked_at) as done_at
      from firsts f
      left join public.first_marks k on k.kind = f.kind and k.ref = f.ref
     where f.at >= (select at from since)
)
select coalesce(jsonb_agg(row order by listed.place), '[]'::jsonb)
  from (
    select jsonb_build_object(
               'kind', s.kind, 'ref', s.ref, 'account', s.account, 'at', s.at,
               'handle', pe.handle, 'name', pe.name, 'joined', u.created_at,
               'model', s.model, 'model_name', m.name, 'model_owner', m.owner = s.account,
               'version', coalesce(nv.n, 1),
               'thread', s.thread, 'title', t.title, 'board', t.board,
               'words', left(s.words, 400), 'flag', s.flag,
               'answered_at', s.done_at,
               'answered', case when s.answered_at is not null and (s.marked_at is null or s.answered_at <= s.marked_at)
                                then 'reply' when s.marked_at is not null then 'mark' end,
               'answer', case when s.answered_at is not null then s.answer end) as row,
           row_number() over (order by s.done_at is not null, case when s.done_at is null then s.at end, s.done_at desc) as place
      from shown s
      join auth.users u on u.id = s.account
      left join public.people pe on pe.account = s.account
      left join public.shared_models m on m.id = s.model
      left join newest nv on nv.model = s.model
      left join public.talk_threads t on t.id = s.thread
     order by s.done_at is not null, case when s.done_at is null then s.at end, s.done_at desc
     limit greatest(1, least(coalesce(p_limit, 200), 500))
  ) listed
$$;

revoke all on function public.admin_firsts(boolean, uuid, timestamptz, integer) from public, anon, authenticated;
grant execute on function public.admin_firsts(boolean, uuid, timestamptz, integer) to service_role;
