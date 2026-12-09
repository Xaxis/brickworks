-- supabase/wanted_figs.sql's dry run: a figure wanted, the same again kept
-- once, a set number refused, and nobody but the server reaching it.
with somebody as (select id from auth.users order by created_at limit 1),
put as (
    insert into public.wanted_figs (account, fig)
    select id, 'fig-000123' from somebody
    on conflict (account, fig) do nothing
    returning fig)
select 'put in' as what, count(*)::text as n from put
union all
select 'anon may read', has_table_privilege('anon', 'public.wanted_figs', 'select')::text
union all
select 'authenticated may read', has_table_privilege('authenticated', 'public.wanted_figs', 'select')::text
union all
select 'service_role may write', has_table_privilege('service_role', 'public.wanted_figs', 'insert')::text
union all
select 'a set number fits', ('10497-1' ~ '^fig-[0-9]{6}$')::text;
