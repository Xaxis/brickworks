-- "You have 87%" on every model (canbuild, 2026-12-10; after discovery.sql,
-- pool_rule.sql and owned_quantity.sql).
--
-- The gallery's list already says, to somebody signed in with a
-- collection, how much of each card's model they own (gallery_models with
-- query.pool: model_needs against collection_pools, part and colour by
-- part and colour). Every other place a model is shown, the home feed's
-- Following, this week's pick, a model's own page, a profile's models,
-- asks for the models it has by id. This is that ask, and what it counts
-- is kept per person and model, so a feed scrolled again or a page opened
-- twice counts nothing again:
--
--   owned_shares        (owner, model) -> pieces, have, shaped, and the two
--                       times it was counted at: the pool's (collection_pools_kept.at)
--                       and the model's needs' (model_needs_kept.at).
--   owned_shares_of(account, models)
--                       {model: {pieces, have, shaped}} for [models] (at
--                       most 200 ids) that are published, not barred, and
--                       have their needs counted, or {} for nobody with a
--                       pool. A kept row is the
--                       answer while both times are the ones it was counted
--                       at; otherwise it is counted again and kept.
--
-- The count is gallery_models' own, so a card says the same wherever it is:
--   pieces  every piece the model needs that anybody can own on its own
--           (model_needs_kept.pieces)
--   have    sum over its part-and-colour lots of least(need, held): owned in
--           their colours, another moulding of a part standing in (the pool
--           and the needs are both spelled with a mould's letter off,
--           api/_owned.js keyed), as Collection.coverage's "owned" and
--           SetRanking.rank's "owned" count it in the app
--   shaped  sum over its parts of least(need in any colour, held in any
--           colour): Collection.coverage's and SetRanking's "in any
--           colour" (never under have)
--
-- When it is counted again (the clear invalidation): the person's
-- collection changes, so api/_owned.js freshPool counts their pool again
-- and collection_pools_kept.at moves; or the model is published again or
-- given a new version, so owned_keep_needs counts its needs again and
-- model_needs_kept.at moves. A pool forgotten (the collection emptied or
-- deleted) takes the person's kept shares with it at their next ask; an
-- account or a model deleted takes them at once (the foreign keys).
--
-- Whose: the service role's alone, as every function here; nothing a
-- browser can read. The API asks it only for the account of the session
-- that asks (api/share.js op=owned): nobody's share is ever shown to
-- anybody else.
--
-- Only additions: one table and one function. Nothing altered, nothing
-- dropped, no policy changed.

create table if not exists public.owned_shares (
    owner     uuid not null references auth.users (id) on delete cascade,
    model     text not null references public.shared_models (id) on delete cascade,
    pieces    integer not null check (pieces between 0 and 200000),
    have      integer not null check (have between 0 and 200000),
    shaped    integer not null check (shaped between 0 and 200000),
    pool_at   timestamptz not null,
    needs_at  timestamptz not null,
    primary key (owner, model),
    check (have <= pieces and shaped <= pieces and shaped >= have)
);
-- A model deleted finds its rows by the model.
create index if not exists owned_shares_model on public.owned_shares (model);
alter table public.owned_shares enable row level security;
revoke all on public.owned_shares from public, anon, authenticated, service_role;

create or replace function public.owned_shares_of(account uuid, models text[])
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    counted_at timestamptz;
begin
    if account is null or models is null then
        raise exception 'brickworks: an account and a list of models' using errcode = '22023';
    end if;
    if cardinality(models) > 200 then
        raise exception 'brickworks: at most 200 models at once' using errcode = '22023';
    end if;
    -- When the pool was counted: what a kept share must have been counted at.
    select k.at into counted_at from public.collection_pools_kept k where k.owner = account;
    if counted_at is null then
        delete from public.owned_shares s where s.owner = account;
        return '{}'::jsonb;
    end if;
    -- Counted again: each model asked whose needs are counted and whose
    -- share is not kept at this pool and these needs.
    insert into public.owned_shares as s (owner, model, pieces, have, shaped, pool_at, needs_at)
    select account, k.model, k.pieces, least(c.have, k.pieces),
           least(greatest(c.shaped, least(c.have, k.pieces)), k.pieces), counted_at, k.at
      from public.model_needs_kept k
      join public.shared_models m on m.id = k.model and m.published and not m.barred
      left join public.owned_shares kept on kept.owner = account and kept.model = k.model
     cross join lateral (
         select coalesce((select sum(least(n.qty, p.qty))
                            from public.model_needs n
                            join public.collection_pools p
                              on p.owner = account and p.part = n.part and p.colour = n.colour
                           where n.model = k.model), 0)::integer as have,
                coalesce((select sum(least(w.need, (select coalesce(sum(p.qty), 0)
                                                      from public.collection_pools p
                                                     where p.owner = account and p.part = w.part)))
                            from (select n.part, sum(n.qty) as need
                                    from public.model_needs n
                                   where n.model = k.model
                                   group by n.part) w), 0)::integer as shaped) c
     where k.model = any(models)
       and (kept.model is null or kept.pool_at <> counted_at or kept.needs_at <> k.at)
    on conflict on constraint owned_shares_pkey do update
       set pieces = excluded.pieces, have = excluded.have, shaped = excluded.shaped,
           pool_at = excluded.pool_at, needs_at = excluded.needs_at;
    return (
        select coalesce(jsonb_object_agg(s.model, jsonb_build_object('pieces', s.pieces, 'have', s.have, 'shaped', s.shaped)),
                        '{}'::jsonb)
          from public.owned_shares s
          join public.model_needs_kept k on k.model = s.model and k.at = s.needs_at
          join public.shared_models m on m.id = s.model and m.published and not m.barred
         where s.owner = account and s.model = any(models) and s.pool_at = counted_at);
end;
$$;

revoke all on function public.owned_shares_of(uuid, text[]) from public, anon, authenticated;
grant execute on function public.owned_shares_of(uuid, text[]) to service_role;
