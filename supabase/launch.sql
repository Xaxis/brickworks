-- The console's Launch section (/admin#launch, launchboard, 2026-12-23;
-- docs/ADMIN.md): how close Brickworks is to a full launch, read from real
-- state, and the owner's word on each step.
--
--   launch_facts   what the box knows and Vercel cannot see, one row a key:
--                  which signing keys the box's .env has (their names, never a
--                  value), the weekly desktop build's status line, the newest
--                  desktop build of each system, the cost guard's last day.
--                  Written by tools/launch_facts.py (desktop.sh's nightly and
--                  release.py publish run it at their end; the lead by hand).
--   launch_notes   the owner's notes, "I've done my part" and choices, one row
--                  each, never changed or deleted: the newest of an item is
--                  what it says now. The lead reads them with
--                  tools/launch_status.py.
--
-- And the functions:
--   launch_fact_put  one fact kept, in place of the one before
--   launch_note_add  one note or choice kept
--   launch_read      every fact, and the notes since a time, newest first
--   launch_counts    the counts the board reads that no other function gives:
--                    the checks' leftovers (test challenges, test models, the
--                    Talk check's profiles), crashes this week, sign-ups in
--                    fourteen days
--
-- Only the server touches any of it (the secret key), through functions that
-- are security definer and granted to the service role alone: the console's
-- server, behind its owner check, and the box's two scripts. Row security on
-- both tables, no policy; their grants taken back from every role.
--
-- Only additions: two new tables and four new functions. launch_counts reads
-- tables other files make (challenges, shared_models, people, app_crashes)
-- and says null for any that is not there. Nothing that exists is changed or
-- dropped. Applying it again changes nothing.

create table if not exists public.launch_facts (
    key   text        primary key constraint launch_facts_key check (key ~ '^[a-z][a-z0-9_.]{0,63}$'),
    value jsonb       not null constraint launch_facts_value check (pg_column_size(value) <= 65536),
    at    timestamptz not null default now()
);

create table if not exists public.launch_notes (
    id     bigint      generated always as identity primary key,
    item   text        not null constraint launch_notes_item check (item ~ '^[a-z][a-z0-9_]{0,47}$'),
    note   text        constraint launch_notes_note check (char_length(note) between 1 and 4000),
    choice text        constraint launch_notes_choice check (choice ~ '^[a-z][a-z0-9_]{0,47}$'),
    at     timestamptz not null default now(),
    by     text        not null constraint launch_notes_by check (char_length(by) between 1 and 320),
    -- A check's own (the console asked with ?tests=1): never shown with the owner's.
    test   boolean     not null default false,
    constraint launch_notes_said check (note is not null or choice is not null)
);
create index if not exists launch_notes_newest on public.launch_notes (at desc, id desc);
create index if not exists launch_notes_of_item on public.launch_notes (item, id desc);

alter table public.launch_facts enable row level security;
alter table public.launch_notes enable row level security;
revoke all on public.launch_facts from public, anon, authenticated, service_role;
revoke all on public.launch_notes from public, anon, authenticated, service_role;

-- One fact kept in place of the one before: {key, at}.
create or replace function public.launch_fact_put(p_key text, p_value jsonb)
returns jsonb
language sql
security definer
set search_path = ''
as $$
    insert into public.launch_facts (key, value, at) values (p_key, p_value, now())
    on conflict (key) do update set value = excluded.value, at = excluded.at
    returning jsonb_build_object('key', key, 'at', at)
$$;

-- One note or choice kept: {id, item, at}. Its words as typed, trimmed; an
-- empty note is no note. [p_test]: a check's own.
create or replace function public.launch_note_add(p_item text, p_note text, p_choice text, p_by text, p_test boolean)
returns jsonb
language sql
security definer
set search_path = ''
as $$
    insert into public.launch_notes (item, note, choice, by, test)
    values (p_item, nullif(btrim(p_note), ''), nullif(btrim(p_choice), ''), p_by, coalesce(p_test, false))
    returning jsonb_build_object('id', id, 'item', item, 'at', at)
$$;

-- {facts: {key: {value, at}}, notes: [{id, item, note, choice, at, by}]}:
-- the notes since [p_since] (every one when null), newest first, at most 500:
-- the owner's, or with [p_tests] the checks' own.
create or replace function public.launch_read(p_since timestamptz, p_tests boolean)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
    select jsonb_build_object(
        'facts', coalesce((select jsonb_object_agg(f.key, jsonb_build_object('value', f.value, 'at', f.at))
                             from public.launch_facts f), '{}'::jsonb),
        'notes', coalesce((select jsonb_agg(jsonb_build_object('id', n.id, 'item', n.item, 'note', n.note,
                                  'choice', n.choice, 'at', n.at, 'by', n.by) order by n.at desc, n.id desc)
                             from (select * from public.launch_notes
                                    where (p_since is null or at > p_since) and test = coalesce(p_tests, false)
                                    order by at desc, id desc limit 500) n), '[]'::jsonb))
$$;

-- What the board counts: {test_challenges, test_models, test_models_listed,
-- talk_leftovers, crashes_week, crash_newest, signups_14d, at}. A count
-- whose table is not there is null. The checks' own: a test challenge
-- (challenges.test), a test model (shared_models.test), the Talk check's
-- profiles (handles "tk-", tools/web/talk_flow.mjs's Ann and Bea); a crash
-- a person's (app_crashes not test); a sign-up anybody's but a check's
-- (a Resend test address) or the links' own account's (api/_unlisted.js).
create or replace function public.launch_counts()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
    out jsonb := jsonb_build_object('at', now());
    n bigint;
    newest timestamptz;
begin
    begin
        select count(*) into n from public.challenges where test;
        out := out || jsonb_build_object('test_challenges', n);
    exception when undefined_table or undefined_column then
        out := out || jsonb_build_object('test_challenges', null);
    end;
    begin
        select count(*) into n from public.shared_models where test;
        out := out || jsonb_build_object('test_models', n);
        select count(*) into n from public.shared_models where test and published and listed;
        out := out || jsonb_build_object('test_models_listed', n);
    exception when undefined_table or undefined_column then
        out := out || jsonb_build_object('test_models', null, 'test_models_listed', null);
    end;
    begin
        select count(*) into n from public.people where handle like 'tk-%';
        out := out || jsonb_build_object('talk_leftovers', n);
    exception when undefined_table or undefined_column then
        out := out || jsonb_build_object('talk_leftovers', null);
    end;
    begin
        select count(*) filter (where at > now() - interval '7 days'), max(at) into n, newest
          from public.app_crashes where not test;
        out := out || jsonb_build_object('crashes_week', n, 'crash_newest', newest);
    exception when undefined_table or undefined_column then
        out := out || jsonb_build_object('crashes_week', null, 'crash_newest', null);
    end;
    begin
        select count(*) into n from auth.users u
         where u.created_at > now() - interval '14 days'
           and coalesce(u.email, '') !~* '@resend\.dev$'
           and coalesce(u.raw_app_meta_data ->> 'unlisted_links', '') <> 'true';
        out := out || jsonb_build_object('signups_14d', n);
    exception when undefined_table or undefined_column then
        out := out || jsonb_build_object('signups_14d', null);
    end;
    return out;
end;
$$;

revoke all on function public.launch_fact_put(text, jsonb) from public, anon, authenticated;
revoke all on function public.launch_note_add(text, text, text, text, boolean) from public, anon, authenticated;
revoke all on function public.launch_read(timestamptz, boolean) from public, anon, authenticated;
revoke all on function public.launch_counts() from public, anon, authenticated;
grant execute on function public.launch_fact_put(text, jsonb) to service_role;
grant execute on function public.launch_note_add(text, text, text, text, boolean) to service_role;
grant execute on function public.launch_read(timestamptz, boolean) to service_role;
grant execute on function public.launch_counts() to service_role;
