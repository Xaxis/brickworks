-- What storage holds, counted at most every six hours (dbload, 2026-12-22).
--
-- admin_usage (supabase/console3.sql) summed every file's size in
-- storage.objects on each call: 320,000 rows, mostly the parts bucket's
-- meshes, 2 s a call and up to 8 s (pg_stat_statements, 1,079 calls from
-- 11-14 to 12-22), once an hour from the owner's notices (api/_notify.js
-- lookQuota) and on every look at /admin#data. Storage moves slowly and the
-- quota notice is once a day, so the buckets' counts are kept here and read
-- again only when six hours old. The answer is as before, with buckets_at:
-- when they were counted.
--
-- The function's body is production's (pg_get_functiondef, 12-22), with the
-- buckets read from the kept counts. It now writes, so it is volatile; its
-- callers ask it by POST, as PostgREST asks a volatile function.

create table if not exists public.storage_usage (
    bucket text primary key,
    files bigint not null,
    bytes bigint not null,
    read_at timestamptz not null
);

alter table public.storage_usage enable row level security;
revoke all on table public.storage_usage from public, anon, authenticated;

create or replace function public.admin_usage()
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
    tables jsonb;
    buckets jsonb;
    counted timestamptz;
begin
    select coalesce(jsonb_agg(jsonb_build_object('name', t.relname, 'bytes', t.bytes, 'rows', t.reltuples) order by t.bytes desc),
                    '[]'::jsonb)
      into tables
      from (select c.relname, pg_catalog.pg_total_relation_size(c.oid) as bytes, greatest(c.reltuples, 0)::bigint as reltuples
              from pg_catalog.pg_class c
             where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p')
             order by 2 desc
             limit 15) t;
    select max(u.read_at) into counted from public.storage_usage u;
    if counted is null or counted < now() - interval '6 hours' then
        begin
            -- Two at once both count; the later one's rows stand.
            execute $q$
                insert into public.storage_usage (bucket, files, bytes, read_at)
                select o.bucket_id, count(*),
                       coalesce(sum(case when (o.metadata ->> 'size') ~ '^\d{1,18}$' then (o.metadata ->> 'size')::bigint end), 0),
                       now()
                  from storage.objects o
                 group by o.bucket_id
                on conflict (bucket) do update set files = excluded.files, bytes = excluded.bytes, read_at = excluded.read_at
            $q$;
            -- A bucket no longer there.
            delete from public.storage_usage u where u.read_at < now();
            counted := now();
        exception when undefined_table or undefined_column or insufficient_privilege then
            null;
        end;
    end if;
    -- Never counted (no storage here): null, as before.
    select case when counted is null then null
                else coalesce(jsonb_agg(jsonb_build_object('bucket', u.bucket, 'files', u.files, 'bytes', u.bytes)
                                        order by u.bytes desc), '[]'::jsonb) end
      into buckets
      from public.storage_usage u;
    return jsonb_build_object('database', pg_catalog.pg_database_size(pg_catalog.current_database()), 'tables', tables,
        'buckets', buckets, 'buckets_at', counted, 'at', now());
end;
$$;

revoke all on function public.admin_usage() from public, anon, authenticated;
grant execute on function public.admin_usage() to service_role;
