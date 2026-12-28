-- A profile's day in the sitemap is the day its page last changed: its own
-- words, or the newest of its listed models (searchreach, 2026-12-28).
--
-- sitemap_pages (supabase/test_models.sql) dated a profile by people.updated_at
-- alone, which a model shared never moves, so a maker whose first model made
-- their profile one to find was dated by the day they chose their handle, and
-- IndexNow's daily look (api/_indexnow.js) never told search of it. Now each
-- profile's updated_at is the later of its own and its newest listed model's,
-- read under the very filter that lists it; models and lists are as before.
--
-- From production's body (pg_get_functiondef, read 2026-12-28), which is
-- test_models.sql's. Run with tools/apply_sql.mjs (dry first). Reads only.

create or replace function public.sitemap_pages()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
    select jsonb_build_object(
        'models', coalesce((
            select jsonb_agg(jsonb_build_object('id', m.id, 'updated_at', m.updated_at)
                             order by m.listed_at desc)
              from (select id, updated_at, listed_at from public.shared_models s
                     where s.listed and s.published and not s.barred and not s.test
                       and not exists (select 1 from public.barred_accounts b where b.account = s.owner)
                     order by s.listed_at desc
                     limit 20000) m), '[]'::jsonb),
        'people', coalesce((
            select jsonb_agg(jsonb_build_object('handle', p.handle, 'updated_at', greatest(p.updated_at, newest.at)))
              from public.people p
             cross join lateral (select max(m.updated_at) as at from public.shared_models m
                                  where m.owner = p.account and m.listed and m.published
                                    and not m.barred and not m.test and m.author is not null) newest
             where not exists (select 1 from public.barred_accounts b where b.account = p.account)
               and newest.at is not null), '[]'::jsonb),
        'collections', coalesce((
            select jsonb_agg(jsonb_build_object('id', c.id, 'updated_at', c.updated_at))
              from public.model_collections c
             where c.public
               and not exists (select 1 from public.barred_accounts b where b.account = c.owner)
               and public.collection_count(c.id, false, false) > 0), '[]'::jsonb))
$$;

-- The server's alone, as before.
revoke all on function public.sitemap_pages() from public, anon, authenticated;
grant execute on function public.sitemap_pages() to service_role;
