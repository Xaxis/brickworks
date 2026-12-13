-- The Brickworks village, 2026-12-13 (community1's COMMUNITY.txt, item 1).
--
-- Every first build becomes a house in one shared, growing scene. The guide's
-- end card (src/ui/first_build.gd) has Put it in the village: the house is
-- published by link to the person's account, as Share it publishes it, and
-- placed here on the next plot. /village (api/_village.js) draws every house
-- on its plot, credited, the newest lit; its picture and its 3D scene are
-- made from the houses' own published files.
--
--   village_houses   one house an account: its plot (numbered from 1, in the
--                    order they moved in, one numbering for people and one
--                    for the checks' own accounts), the published model that
--                    is the house, when it moved in or last changed, and the
--                    report that hid it, if one did
--
-- A house is shown while its model is published and not barred, and while
-- no report hides it: a report made from the village (api/people.js report,
-- with village) hides the house at once and goes to the owner's list in
-- /admin › Moderation as a report on its model; dismissed there, the house
-- shows again (hidden_by's report resolved as dismissed); taken out, the
-- model is barred and the house stays hidden.
--
-- A check's account (one at resend.dev, api/_auth.js isTestAccount) places
-- its house in the test village (test true), which no person's page shows,
-- numbered on its own, so the checks never take a person's plot number.
--
-- Only additions: a table and one function. No existing row is changed,
-- nothing is dropped or renamed. The table is the server's alone.

create table if not exists public.village_houses (
    id          bigserial primary key,
    plot        integer not null check (plot >= 1),
    account     uuid not null unique references auth.users (id) on delete cascade,
    model       text not null references public.shared_models (id) on delete cascade,
    test        boolean not null default false,
    placed_at   timestamptz not null default now(),
    hidden_by   bigint references public.reports (id) on delete set null,
    unique (test, plot)
);
create index if not exists village_houses_newest on public.village_houses (test, placed_at desc);
create index if not exists village_houses_model on public.village_houses (model);
alter table public.village_houses enable row level security;
revoke all on public.village_houses from anon, authenticated;

-- [account]'s house is [model] now: placed on the next plot of its village
-- (the checks' own when [p_test]), or, when it has a house already, the new
-- house on the plot it has, its report forgotten. The model must be the
-- account's own, published and not barred. {plot, again} where again says it
-- had the plot already; refused with a word the server says in full:
--   not_yours  the model is not this account's published model
-- Plots are numbered under a lock, so two people moving in at once never get
-- one number.
create or replace function public.village_place(p_account uuid, p_model text, p_test boolean)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    had integer;
    next_plot integer;
begin
    if not exists (select 1 from public.shared_models m
                   where m.id = p_model and m.owner = p_account and m.published and not m.barred) then
        raise exception 'not_yours' using errcode = 'P0001';
    end if;
    perform pg_advisory_xact_lock(hashtext('village_houses'));
    select plot into had from public.village_houses where account = p_account;
    if had is not null then
        update public.village_houses
           set model = p_model, placed_at = now(), hidden_by = null, test = p_test
         where account = p_account;
        return jsonb_build_object('plot', had, 'again', true);
    end if;
    select coalesce(max(plot), 0) + 1 into next_plot from public.village_houses where test = p_test;
    insert into public.village_houses (plot, account, model, test) values (next_plot, p_account, p_model, p_test);
    return jsonb_build_object('plot', next_plot, 'again', false);
end;
$$;
revoke all on function public.village_place(uuid, text, boolean) from public, anon, authenticated;
