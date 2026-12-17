-- A saved model's versions never start again, 2026-12-17 (cloudserver, the
-- design in bench/results/clouddesign-2026-12-17/DESIGN.md, section 2,
-- Server). Additions to account_models.sql, account_models_delete.sql,
-- account_models_plan.sql and account_models_any.sql.
--
-- A model kept with an account is one row, (owner, name), whose version a
-- save names as the one it was made from (base). Until now a name deleted
-- and saved again started at version 1 again, so (name, 1) could mean two
-- different models. A device that slept through "deleted elsewhere, and a
-- new model saved under its name" still held version 1 of the old one. It
-- took the new one's version 1 for its own, and its next edit, saved from
-- base 1, replaced the new model: a real loss, on every client, the
-- installed desktop apps included (standin_pre261.log's A6). An old delete
-- of version 1 sent again took the new model too (A7). Three rules, all on
-- the server, so a desktop that is never updated is kept safe too:
--
--   S1  Versions never start again. account_model_ends keeps, for each name
--       deleted, the last version deleted (delete_account_model writes it
--       in the same transaction as the delete). A name saved anew, under
--       its own name or kept beside under "Castle 2", goes on from there:
--       version end + 1. (owner, name, version) names one save for good, so
--       an old base or an old delete can never reach a newer model.
--   S2  A save the account kept already, sent again, is answered as that
--       save. account_model_saves keeps one row for each version kept, the
--       newest 50 of each model, without the file: its version, the base it
--       was made from and its sum. When a save's sum and base are a version
--       N kept since the name's last end, it is answered {name, version: N,
--       same} and nothing is written (A3: an answer lost on the way, then
--       another device built on that save, was kept beside as "Lost Base 2").
--       Only since the last end: a model saved again after its delete is
--       never taken for the deleted one (the review's F2).
--   S3  What ended is said: account_model_lineage(owner) gives the list
--       (api/models.js) the names deleted, each with its last version, and
--       the base each kept version was made from.
--
-- A save that inserts a row answers inserted: true. save_account_model_within
-- counts a model new to the account by it, where it read version 1 before:
-- under S1 a name saved again after its delete is version 2 or more, and
-- would otherwise go past Free's 25 uncounted.
--
-- The wire stays as it is: a save, a delete and the list are asked as before,
-- and their answers only gain keys (inserted, ended, base), which older
-- clients do not read. A name never deleted still starts at version 1.
--
-- Under the same lock as every save and delete of the account, one per
-- account (an advisory lock), taken first as before: the two tables are
-- written only while it is held, so no new order of locks and no new wait.
--
-- Nothing moves: account_models stays as it is, and the two tables start
-- empty. A name deleted before this was applied has no end, so it can
-- still start at 1 once more (DESIGN.md section 4). Versions kept before it
-- have no row in account_model_saves, so S2 answers only saves made after.
--
-- What is kept, and for how long (web/privacy.html, "Your models"): for a
-- model deleted, its name, its last version number and when; for each model,
-- up to 50 of its saves' version, base and checksum, never the file. Kept
-- with the account until the account is deleted, which deletes both tables'
-- rows with it (on delete cascade from auth.users, as account_models).
--
-- Rolled back only with bench/results/lineagereview-2026-12-17/
-- rollback_lineage.sql (production's four bodies of 2026-12-17, the list's
-- function dropped, account_model_saves cleared), never by applying the
-- earlier files again: their delete writes no end, so a name deleted then
-- would start at 1 beside saves rows numbered above it (the review's F1).
--
-- Who may do what: the server alone (api/models.js, with the secret key), as
-- account_models.sql. Row security on and no policy on both tables, every
-- grant to anon, authenticated and PUBLIC taken back (supabase/
-- no_client_access.sql's rule; client_exposure() stays empty).
--
-- Each replaced function's body is production's on 2026-12-17
-- (pg_get_functiondef, read only; the same as the repo's files then), with
-- only the lines above added. Applying this again changes nothing.
--
--   set -a; . ./.env; set +a
--   PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
--     node tools/apply_sql.mjs supabase/account_model_lineage.sql --dry \
--       --try=tools/account_model_lineage_try.sql --table=account_model_ends

create table if not exists public.account_model_ends (
    owner       uuid not null references auth.users (id) on delete cascade,
    name        text not null,
    version     integer not null,
    ended_at    timestamptz not null default now(),
    primary key (owner, name),
    constraint account_model_ends_version check (version >= 1)
);

comment on table public.account_model_ends is
    'Each name an account deleted a saved model under, and the last version deleted: a name saved '
    'again goes on from it (supabase/account_model_lineage.sql). Written only by delete_account_model.';

alter table public.account_model_ends enable row level security;
revoke all on table public.account_model_ends from anon, authenticated, public;
grant all on table public.account_model_ends to service_role;

create table if not exists public.account_model_saves (
    owner       uuid not null references auth.users (id) on delete cascade,
    name        text not null,
    version     integer not null,
    base        integer not null,
    sum         text not null,
    saved_at    timestamptz not null default now(),
    primary key (owner, name, version),
    constraint account_model_saves_version check (version >= 1),
    constraint account_model_saves_base check (base >= 0),
    constraint account_model_saves_sum check (sum ~ '^[0-9a-f]{64}$')
);

comment on table public.account_model_saves is
    'Each version of a saved model an account kept, the newest 50 of each, without the file: the base '
    'it was made from and its sum, so a save sent again is answered as that version '
    '(supabase/account_model_lineage.sql). Written only by save_account_model and save_account_model_any.';

alter table public.account_model_saves enable row level security;
revoke all on table public.account_model_saves from anon, authenticated, public;
grant all on table public.account_model_saves to service_role;

-- account_models.sql's save, with S1 and S2. Its answers as before, and
-- inserted when it kept a row new to the account.
create or replace function public.save_account_model(
    p_owner uuid, p_name text, p_base integer, p_model text,
    p_raw_bytes integer, p_parts integer, p_sum text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
    most_models constant integer := 500;
    most_bytes constant bigint := 64 * 1024 * 1024;
    there public.account_models%rowtype;
    had boolean;
    kept_count integer;
    kept_bytes bigint;
    free text;
    tail text;
    n integer;
    kept_as integer;
    last_end integer;
begin
    -- One save of an account at a time: the count and the bytes below are
    -- what is there when this one writes.
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('account_models ' || p_owner::text, 0));
    select * into there from public.account_models where owner = p_owner and name = p_name;
    had := found;
    if had and there.sum = p_sum then
        return jsonb_build_object('name', there.name, 'version', there.version, 'same', true);
    end if;
    -- A save kept already as version N since the name's last end, sent
    -- again: that save, and nothing written (S2).
    if had then
        select s.version into kept_as from public.account_model_saves s
         where s.owner = p_owner and s.name = p_name and s.sum = p_sum and s.base = p_base
           and s.version > coalesce((select e.version from public.account_model_ends e
                                      where e.owner = p_owner and e.name = p_name), 0)
         order by s.version desc limit 1;
        if found then
            return jsonb_build_object('name', p_name, 'version', kept_as, 'same', true);
        end if;
    end if;
    select count(*), coalesce(sum(octet_length(m.model)), 0) into kept_count, kept_bytes
      from public.account_models m where m.owner = p_owner;
    if had and there.version = p_base then
        if kept_bytes - octet_length(there.model) + octet_length(p_model) > most_bytes then
            raise exception 'models: too big';
        end if;
        update public.account_models
           set version = there.version + 1, model = p_model, raw_bytes = p_raw_bytes,
               parts = p_parts, sum = p_sum, saved_at = now()
         where owner = p_owner and name = p_name;
        insert into public.account_model_saves as s (owner, name, version, base, sum)
        values (p_owner, p_name, there.version + 1, p_base, p_sum)
        on conflict (owner, name, version) do update set base = excluded.base, sum = excluded.sum, saved_at = excluded.saved_at;
        delete from public.account_model_saves s
         where s.owner = p_owner and s.name = p_name and s.version <= there.version + 1 - 50;
        return jsonb_build_object('name', p_name, 'version', there.version + 1);
    end if;
    free := p_name;
    if had then
        -- Kept already beside it, from the same save made again: that one.
        select * into there from public.account_models m
         where m.owner = p_owner and m.sum = p_sum and left(m.name, char_length(p_name) + 1) = p_name || ' '
         order by m.saved_at desc limit 1;
        if found then
            return jsonb_build_object('name', there.name, 'version', there.version, 'same', true,
                                      'conflict', there.name);
        end if;
        n := 2;
        loop
            tail := ' ' || n;
            free := left(p_name, 60 - char_length(tail)) || tail;
            exit when not exists (select 1 from public.account_models m where m.owner = p_owner and m.name = free);
            n := n + 1;
            if n > 999 then
                raise exception 'models: too many';
            end if;
        end loop;
    end if;
    if kept_count + 1 > most_models then
        raise exception 'models: too many';
    end if;
    if kept_bytes + octet_length(p_model) > most_bytes then
        raise exception 'models: too big';
    end if;
    -- A name deleted before goes on from its last version (S1). One kept
    -- beside under a name of its own was made from no version of that name.
    select e.version into last_end from public.account_model_ends e where e.owner = p_owner and e.name = free;
    kept_as := coalesce(last_end, 0) + 1;
    insert into public.account_models (owner, name, version, model, raw_bytes, parts, sum)
    values (p_owner, free, kept_as, p_model, p_raw_bytes, p_parts, p_sum);
    insert into public.account_model_saves as s (owner, name, version, base, sum)
    values (p_owner, free, kept_as, case when had then 0 else p_base end, p_sum)
    on conflict (owner, name, version) do update set base = excluded.base, sum = excluded.sum, saved_at = excluded.saved_at;
    delete from public.account_model_saves s
     where s.owner = p_owner and s.name = free and s.version <= kept_as - 50;
    return jsonb_build_object('name', free, 'version', kept_as, 'inserted', true)
        || case when had then jsonb_build_object('conflict', free) else '{}'::jsonb end;
end;
$$;

revoke all on function public.save_account_model(uuid, text, integer, text, integer, integer, text)
    from public, anon, authenticated;
grant execute on function public.save_account_model(uuid, text, integer, text, integer, integer, text)
    to service_role;

-- account_models_plan.sql's save within a plan: a model new to the account
-- is one save_account_model inserted, whatever its version.
create or replace function public.save_account_model_within(
    p_owner uuid, p_name text, p_base integer, p_model text,
    p_raw_bytes integer, p_parts integer, p_sum text, p_most integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
    kept jsonb;
    n integer;
begin
    kept := public.save_account_model(p_owner, p_name, p_base, p_model, p_raw_bytes, p_parts, p_sum);
    if p_most is not null and coalesce((kept ->> 'inserted')::boolean, false)
       and not coalesce((kept ->> 'same')::boolean, false) then
        select count(*) into n from public.account_models m where m.owner = p_owner;
        if n > p_most then
            raise exception 'models: plan';
        end if;
    end if;
    return kept;
end;
$$;

revoke all on function public.save_account_model_within(uuid, text, integer, text, integer, integer, text, integer)
    from public, anon, authenticated;
grant execute on function public.save_account_model_within(uuid, text, integer, text, integer, integer, text, integer)
    to service_role;

-- account_models_any.sql's save for a plan that keeps any number, with S1
-- and S2 as save_account_model has them.
create or replace function public.save_account_model_any(
    p_owner uuid, p_name text, p_base integer, p_model text,
    p_raw_bytes integer, p_parts integer, p_sum text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
    hour_models constant integer := 1000;
    hour_bytes constant bigint := 256 * 1024 * 1024;
    there public.account_models%rowtype;
    had boolean;
    recent_count integer;
    recent_bytes bigint;
    free text;
    tail text;
    n integer;
    kept_as integer;
    last_end integer;
begin
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('account_models ' || p_owner::text, 0));
    select * into there from public.account_models where owner = p_owner and name = p_name;
    had := found;
    if had and there.sum = p_sum then
        return jsonb_build_object('name', there.name, 'version', there.version, 'same', true);
    end if;
    -- A save kept already as version N since the name's last end, sent
    -- again: that save, and nothing written (S2).
    if had then
        select s.version into kept_as from public.account_model_saves s
         where s.owner = p_owner and s.name = p_name and s.sum = p_sum and s.base = p_base
           and s.version > coalesce((select e.version from public.account_model_ends e
                                      where e.owner = p_owner and e.name = p_name), 0)
         order by s.version desc limit 1;
        if found then
            return jsonb_build_object('name', p_name, 'version', kept_as, 'same', true);
        end if;
    end if;
    select count(*), coalesce(sum(octet_length(m.model)), 0) into recent_count, recent_bytes
      from public.account_models m
     where m.owner = p_owner and m.saved_at > pg_catalog.now() - interval '1 hour';
    if recent_count + 1 > hour_models or recent_bytes + octet_length(p_model) > hour_bytes then
        raise exception 'models: too fast';
    end if;
    if had and there.version = p_base then
        update public.account_models
           set version = there.version + 1, model = p_model, raw_bytes = p_raw_bytes,
               parts = p_parts, sum = p_sum, saved_at = pg_catalog.now()
         where owner = p_owner and name = p_name;
        insert into public.account_model_saves as s (owner, name, version, base, sum)
        values (p_owner, p_name, there.version + 1, p_base, p_sum)
        on conflict (owner, name, version) do update set base = excluded.base, sum = excluded.sum, saved_at = excluded.saved_at;
        delete from public.account_model_saves s
         where s.owner = p_owner and s.name = p_name and s.version <= there.version + 1 - 50;
        return jsonb_build_object('name', p_name, 'version', there.version + 1);
    end if;
    free := p_name;
    if had then
        -- Kept already beside it, from the same save made again: that one.
        select * into there from public.account_models m
         where m.owner = p_owner and m.sum = p_sum and left(m.name, char_length(p_name) + 1) = p_name || ' '
         order by m.saved_at desc limit 1;
        if found then
            return jsonb_build_object('name', there.name, 'version', there.version, 'same', true,
                                      'conflict', there.name);
        end if;
        n := 2;
        loop
            tail := ' ' || n;
            free := left(p_name, 60 - char_length(tail)) || tail;
            exit when not exists (select 1 from public.account_models m where m.owner = p_owner and m.name = free);
            n := n + 1;
            if n > 999 then
                raise exception 'models: too many';
            end if;
        end loop;
    end if;
    -- A name deleted before goes on from its last version (S1). One kept
    -- beside under a name of its own was made from no version of that name.
    select e.version into last_end from public.account_model_ends e where e.owner = p_owner and e.name = free;
    kept_as := coalesce(last_end, 0) + 1;
    insert into public.account_models (owner, name, version, model, raw_bytes, parts, sum)
    values (p_owner, free, kept_as, p_model, p_raw_bytes, p_parts, p_sum);
    insert into public.account_model_saves as s (owner, name, version, base, sum)
    values (p_owner, free, kept_as, case when had then 0 else p_base end, p_sum)
    on conflict (owner, name, version) do update set base = excluded.base, sum = excluded.sum, saved_at = excluded.saved_at;
    delete from public.account_model_saves s
     where s.owner = p_owner and s.name = free and s.version <= kept_as - 50;
    return jsonb_build_object('name', free, 'version', kept_as, 'inserted', true)
        || case when had then jsonb_build_object('conflict', free) else '{}'::jsonb end;
end;
$$;

revoke all on function public.save_account_model_any(uuid, text, integer, text, integer, integer, text)
    from public, anon, authenticated;
grant execute on function public.save_account_model_any(uuid, text, integer, text, integer, integer, text)
    to service_role;

-- account_models_delete.sql's delete, with S1: the version deleted is kept
-- as the name's end, in the same transaction, so the name saved again goes
-- on from it. An end only moves on, never back.
create or replace function public.delete_account_model(p_owner uuid, p_name text, p_version integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
    there public.account_models%rowtype;
begin
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('account_models ' || p_owner::text, 0));
    select * into there from public.account_models m where m.owner = p_owner and m.name = p_name;
    if not found then
        return jsonb_build_object('name', p_name, 'gone', true);
    end if;
    if there.version <> p_version then
        return jsonb_build_object('name', p_name, 'kept', there.version);
    end if;
    delete from public.account_models m where m.owner = p_owner and m.name = p_name;
    insert into public.account_model_ends as e (owner, name, version)
    values (p_owner, p_name, there.version)
    on conflict (owner, name) do update set version = excluded.version, ended_at = excluded.ended_at
     where e.version < excluded.version;
    return jsonb_build_object('name', p_name, 'deleted', true);
end;
$$;

revoke all on function public.delete_account_model(uuid, text, integer) from public, anon, authenticated;
grant execute on function public.delete_account_model(uuid, text, integer) to service_role;

-- S3, for the list (api/models.js): {ended: [{name, version, at}], the
-- names deleted with the last version of each, the newest 1,000 ends;
-- bases: {name: {version, base}}, the base the version kept now was made
-- from, for each model kept since this file. Read only.
create or replace function public.account_model_lineage(p_owner uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
    select jsonb_build_object(
        'ended', coalesce((select jsonb_agg(jsonb_build_object('name', e.name, 'version', e.version, 'at', e.ended_at)
                                            order by e.ended_at desc, e.name)
                             from (select * from public.account_model_ends x where x.owner = p_owner
                                    order by x.ended_at desc, x.name limit 1000) e), '[]'::jsonb),
        'bases', coalesce((select jsonb_object_agg(m.name, jsonb_build_object('version', m.version, 'base', s.base))
                             from public.account_models m
                             join public.account_model_saves s
                               on s.owner = m.owner and s.name = m.name and s.version = m.version
                            where m.owner = p_owner), '{}'::jsonb));
$$;

revoke all on function public.account_model_lineage(uuid) from public, anon, authenticated;
grant execute on function public.account_model_lineage(uuid) to service_role;

notify pgrst, 'reload schema';
