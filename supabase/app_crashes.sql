-- The studio's crashes, told by the page that saw them (nullfn, 2026-12-12).
--
-- rel-m463 went live and the owner's browser said "RuntimeError: null
-- function" on the loading screen, signed in; reloaded after the rollback it
-- said it again. No check, the canary or 30 browser starts saw it, and the
-- console that held the reason was the owner's alone. Now, when the engine
-- traps, the page (src/boot/shell.html) sends what it knows once: the error,
-- its wasm stack, the engine's last printed lines, the build, the browser and
-- its GPU, and where it was in the start. Nothing a person made, named or
-- typed: no model, no name, no address, no token (the page leaves them out
-- and api/_crash.js takes them out again). The owner reads them on /admin
-- (Feedback, Crashes), and tools/web/wasm_frames.py names each wasm frame.
--
--   app_crashes       one a crash told: what the page sent, checked at the
--                     edge (api/_crash.js), and whether it came from a check
--                     (a driven browser: test).
--   app_crash_tries   the rate: one row a crash told, by a key made from
--                     where it came from (an HMAC with the server's secret,
--                     as feedback_tries). Kept a day. No IP address is kept.
--
-- At most 3 an hour from one place and 300 a day from everywhere; a crash
-- past either is not kept, and the page is told so. Each is erased after 90
-- days, a check's after a day (app_crashes_sweep, the beta's daily cron).
--
-- Only the server touches any of it, through the functions below, each
-- security definer and granted to the service role alone. Row security on,
-- no policy, every grant on the tables taken back. Only additions: two new
-- tables and new functions. Applying it again changes nothing.

create table if not exists public.app_crashes (
    id       bigint      generated always as identity primary key,
    at       timestamptz not null default now(),
    test     boolean     not null default false,
    build    text        not null constraint app_crashes_build check (build ~ '^[0-9a-f]{0,40}$'),
    message  text        not null constraint app_crashes_message check (char_length(message) between 1 and 300),
    stack    text        not null default '' constraint app_crashes_stack check (char_length(stack) <= 6000),
    lines    text        not null default '' constraint app_crashes_lines check (char_length(lines) <= 8000),
    agent    text        not null default '' constraint app_crashes_agent check (char_length(agent) <= 300),
    gpu      text        not null default '' constraint app_crashes_gpu check (char_length(gpu) <= 200),
    page     text        not null default '' constraint app_crashes_page check (char_length(page) <= 100),
    stage    text        not null default '' constraint app_crashes_stage check (stage in ('', 'starting', 'up')),
    details  jsonb       not null default '{}'::jsonb
                         constraint app_crashes_details check (jsonb_typeof(details) = 'object'
                                                              and char_length(details::text) <= 2000)
);
create index if not exists app_crashes_recent on public.app_crashes (test, at desc);

create table if not exists public.app_crash_tries (
    id   bigint      generated always as identity primary key,
    who  text        not null constraint app_crash_tries_who check (char_length(who) between 1 and 300),
    at   timestamptz not null default now()
);
create index if not exists app_crash_tries_recent on public.app_crash_tries (who, at desc);

alter table public.app_crashes enable row level security;
alter table public.app_crash_tries enable row level security;
revoke all on public.app_crashes from public, anon, authenticated, service_role;
revoke all on public.app_crash_tries from public, anon, authenticated, service_role;

-- A crash told from [p_place] (the server's key for where it came from):
-- {id} kept, or {refused: 'busy'} past the rate.
create or replace function public.app_crash_send(p_place text, p_test boolean, p_build text, p_message text,
    p_stack text, p_lines text, p_agent text, p_gpu text, p_page text, p_stage text, p_details jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
    made bigint;
begin
    delete from public.app_crash_tries t where t.at < now() - interval '1 day';
    if (select count(*) from public.app_crash_tries t
         where t.who = p_place and t.at >= now() - interval '1 hour') >= 3
       or (select count(*) from public.app_crash_tries t where t.at >= now() - interval '1 day') >= 300 then
        return jsonb_build_object('refused', 'busy');
    end if;
    insert into public.app_crash_tries (who) values (p_place);
    insert into public.app_crashes (test, build, message, stack, lines, agent, gpu, page, stage, details)
    values (coalesce(p_test, false), coalesce(p_build, ''), p_message, coalesce(p_stack, ''), coalesce(p_lines, ''),
            coalesce(p_agent, ''), coalesce(p_gpu, ''), coalesce(p_page, ''), coalesce(p_stage, ''),
            coalesce(p_details, '{}'::jsonb))
    returning id into made;
    return jsonb_build_object('id', made);
end;
$$;

-- The newest [p_limit] (1 to 200) crashes, a check's too when [p_tests]: the
-- owner's list (/api/admin?op=crashes).
create or replace function public.app_crashes_list(p_tests boolean, p_limit integer)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
    select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'at', c.at, 'test', c.test, 'build', c.build,
        'message', c.message, 'stack', c.stack, 'lines', c.lines, 'agent', c.agent, 'gpu', c.gpu, 'page', c.page,
        'stage', c.stage, 'details', c.details) order by c.at desc), '[]'::jsonb)
    from (select * from public.app_crashes c
          where coalesce(p_tests, false) or not c.test
          order by c.at desc
          limit greatest(1, least(coalesce(p_limit, 50), 200))) c
$$;

-- Erased after 90 days, a check's after a day: how many.
create or replace function public.app_crashes_sweep()
returns integer
language sql
security definer
set search_path = ''
as $$
    with gone as (
        delete from public.app_crashes c
        where c.at < now() - interval '90 days' or (c.test and c.at < now() - interval '1 day')
        returning 1)
    select count(*)::integer from gone
$$;

revoke all on function public.app_crash_send(text, boolean, text, text, text, text, text, text, text, text, jsonb)
    from public, anon, authenticated;
revoke all on function public.app_crashes_list(boolean, integer) from public, anon, authenticated;
revoke all on function public.app_crashes_sweep() from public, anon, authenticated;
grant execute on function public.app_crash_send(text, boolean, text, text, text, text, text, text, text, text, jsonb)
    to service_role;
grant execute on function public.app_crashes_list(boolean, integer) to service_role;
grant execute on function public.app_crashes_sweep() to service_role;
