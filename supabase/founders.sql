-- Founding builders, 2026-12-13 (community1's COMMUNITY.txt, item 5).
--
-- The first 100 people who make something public on Brickworks carry a mark
-- for good: "Founding builder · no. 7" on their profile, their house in the
-- village and the feed's card when they move in. It is earned by the first
-- public act (a house in the village, a model in the gallery, an entry in a
-- challenge or a quick build, a post in Talk: api/_village.js claimFounder,
-- called where each is made) and closes for good at 100. Being early is the
-- one thing a cold start can offer that a big site cannot (Ideas' Pioneer
-- badge, Dribbble's invites).
--
--   founders   each founding builder: their number (1 to 100, never given
--              twice, not given again when an account goes), the act that
--              made them one, and when
--
-- The house's own account (talk_house, handle brickworks) is never one. A
-- check's account (resend.dev, api/_auth.js isTestAccount) is numbered among
-- the checks' own (test true), which no person's page shows.
--
-- achievements.sql's track check is a closed list, so the founders go in a
-- table of their own, not a new track. Only additions: a table and one
-- function. No existing row is changed, nothing is dropped or renamed. The
-- table is the server's alone.

create table if not exists public.founders (
    account     uuid primary key references auth.users (id) on delete cascade,
    no          integer not null check (no between 1 and 100),
    act         text not null check (act in ('house', 'model', 'entry', 'talk')),
    test        boolean not null default false,
    earned_at   timestamptz not null default now(),
    unique (test, no)
);
alter table public.founders enable row level security;
revoke all on public.founders from anon, authenticated;

-- [p_account]'s founding number, given now by [p_act] when it has none and
-- fewer than 100 are given (in [p_test]'s numbering), else the one it has;
-- null when the hundred are given, or for the house's own account. Numbers
-- are given under a lock and never twice: the next is one past the highest
-- ever given, so an account that goes leaves its number unused.
create or replace function public.founder_claim(p_account uuid, p_act text, p_test boolean)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
    had integer;
    next_no integer;
begin
    select no into had from public.founders where account = p_account;
    if had is not null then
        return had;
    end if;
    if p_account is not distinct from public.talk_house() then
        return null;
    end if;
    perform pg_advisory_xact_lock(hashtext('founders'));
    select no into had from public.founders where account = p_account;
    if had is not null then
        return had;
    end if;
    select coalesce(max(no), 0) + 1 into next_no from public.founders where test = p_test;
    if next_no > 100 then
        return null;
    end if;
    insert into public.founders (account, no, act, test) values (p_account, next_no, p_act, p_test);
    return next_no;
end;
$$;
revoke all on function public.founder_claim(uuid, text, boolean) from public, anon, authenticated;
