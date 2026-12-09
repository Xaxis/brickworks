-- The minifigures a person wants (collect1, 2026-12-09): I want it on a
-- minifigure's card and page in the gallery's Minifigures (api/_figs.js),
-- beside the sets they want, which are their wishlist (lists.sql,
-- model_collections of kind 'want'). A minifigure is not a set: the
-- wishlist's collection_sets holds a set by Rebrickable's set number
-- ('10497-1'), and a minifigure's number is Rebrickable's figure number
-- ('fig-000123'), which that table's check refuses. So they are a table of
-- their own, read and written by api/_mylists.js alone with the secret key:
--
--   wanted_figs   (account, fig, at): one row a minifigure wanted, since when
--
-- Owned minifigures are not here: they are My collection's
-- (collections.sets, {"set": "fig-000123", "fig": true}), as the app keeps
-- one (api/collection.js op own with fig: true).
--
-- Only additions: a new table, deleted with its account, its row security on
-- and every grant but the server's taken away. Nothing existing is touched,
-- and the api live before this reads none of it.
--
--   node --env-file=.env tools/apply_sql.mjs supabase/wanted_figs.sql --dry --try=tools/wanted_figs_try.sql --table=wanted_figs
--   node --env-file=.env tools/apply_sql.mjs supabase/wanted_figs.sql --table=wanted_figs

create table if not exists public.wanted_figs (
    account  uuid not null references auth.users (id) on delete cascade,
    fig      text not null check (fig ~ '^fig-[0-9]{6}$'),
    at       timestamptz not null default now(),
    primary key (account, fig)
);

comment on table public.wanted_figs is
    'The minifigures (Rebrickable''s fig-NNNNNN) each person wants: I want it in the gallery''s Minifigures. '
    'Written only by api/_mylists.js (wanted_figs.sql).';

-- The server's alone, as collection_sets is: what anybody sees of it they
-- see through api/people.js.
alter table public.wanted_figs enable row level security;
revoke all on public.wanted_figs from anon, authenticated, public;
grant all on public.wanted_figs to service_role;
