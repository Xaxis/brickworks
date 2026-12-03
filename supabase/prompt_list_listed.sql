-- The week's quick build counts only the entries anybody can see (gatefix,
-- 2026-11-30; docs/showcase/BAR.md).
--
-- The hourly cron (api/_prompts.js runPrompts) publishes the house's two
-- entries of each week unlisted now: nothing the house makes is listed
-- without a PASS line in docs/showcase/GATE.txt, and only
-- tools/web/owner_publish.mjs --list lists one, after it. prompt_list
-- counted every row of challenge_entries, so the hub, the console and the
-- home's week line said "2 entries" over a page that shows none.
--
-- What it changes: prompt_list's 'entries' and 'makers' count an entry only
-- while its model is in the gallery and its maker shown in public
-- (gallery_shows and shown_publicly, as prompt_page_at's page and
-- prompt_house_due's stack read them). Nothing else: its rows, their order,
-- its other fields and its grants are production's body as it is
-- (pg_get_functiondef, 2026-11-30: bench/results/gatefix-2026-11-30/
-- production_defs.txt). No table, no row, nothing dropped.
--
-- Safe in either order with the code: before this, an unlisted house entry
-- is never entered (prompt_enter refuses one not in the gallery), so the
-- counts are the same; the cron tells its own entries made by their names
-- among the house's copies of the template, not by prompt_house_due's
-- 'have', so it never makes a week's two twice.

create or replace function public.prompt_list(tests boolean default false)
returns setof jsonb
language sql
stable
security definer
set search_path = public
as $$
    select jsonb_build_object('id', c.id, 'kind', c.kind, 'title', c.title, 'brief', c.brief,
               'starts_on', c.starts_on, 'ends_on', c.ends_on, 'state', public.challenge_state(c), 'test', c.test,
               'ended_at', c.ended_at, 'created_at', c.created_at, 'template', c.template, 'stack', c.stack,
               'seed', c.seed,
               'entries', (select count(*) from public.challenge_entries e
                             join public.shared_models m on m.id = e.model
                            where e.challenge = c.id and public.gallery_shows(m, prompt_list.tests)
                              and public.shown_publicly(e.owner)),
               'makers', (select count(distinct e.owner) from public.challenge_entries e
                            join public.shared_models m on m.id = e.model
                           where e.challenge = c.id and public.gallery_shows(m, prompt_list.tests)
                             and public.shown_publicly(e.owner)))
      from public.challenges c
     where c.kind = 'prompt' and (not c.test or coalesce(prompt_list.tests, false))
     order by case public.challenge_state(c) when 'open' then 0 when 'upcoming' then 1 else 2 end,
              case when public.challenge_state(c) = 'upcoming' then c.starts_on end asc,
              c.starts_on desc, c.id desc
     limit 24
$$;

revoke all on function public.prompt_list(boolean) from public, anon, authenticated;
grant execute on function public.prompt_list(boolean) to service_role;
