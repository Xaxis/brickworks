-- Join a build with just a name (togetherguest, 2026-12-10; api/together.js,
-- src/net/together.gd, docs/TOGETHER.md "Guests"): somebody sent a Build
-- together link joins the session with the name they type, no account and
-- no emailed code. Nothing is kept of them but that name and the changes
-- they make in the session, and both go with it (on delete cascade, so
-- together_sweep takes them a day after it ends).
--
--   together_guests     one per guest in a session: the SHA-256 of the pass
--                       the server gave them (guest; the pass itself is never
--                       stored), the client their changes are made from
--                       (client: "g" and 15 hex digits, which no account's
--                       client is, so a change is known for a guest's by it),
--                       the name they typed (checked by the server as a
--                       profile's name is), a keyed hash of the device they
--                       joined from and of its address (device, address:
--                       sixteen hex digits each, never the address, so a guest
--                       the owner took out is kept out, and joins are counted
--                       per address), when they joined and were last heard
--                       from, whether they left, whether the owner took them
--                       out (removed_at), and where they are working now
--                       (pointer, pointer_at), as together_people has it.
--   together_sessions.link_off  the owner turned the link off: nobody new
--                       joins by it, with an account or without; whoever is
--                       in it builds on.
--
--   together_guest_join(session, guest, client, name, device, address,
--                       per_link, per_address, most_here, window_minutes)
--                       a guest let in, under the session row's lock: 'ok',
--                       or why not: 'ended', 'off' (the link is off),
--                       'barred' (the owner took out a guest from that device
--                       or address), 'link' (per_link guests joined by this
--                       link within window_minutes), 'address' (per_address
--                       from that address, every session), 'full' (most_here
--                       guests in it now). The same device in it already:
--                       its earlier row is marked left.
--   together_guest_append(session, guest, ops)  a guest's changes, numbered
--                       as together_append numbers an account's, put down
--                       under the session's owner (whose model it is, as a
--                       build party's are) from the guest's own client.
--                       Refused when the session ended, the guest is not in
--                       it or was taken out, and for any words to the others:
--                       a chat line, a pinned comment, a watcher's ask or
--                       seat. A guest builds; chat and comments need an
--                       account that answered the age question.
--
-- Only the server reaches them: row level security on with no policies, and
-- nothing granted to the publishable key's roles (no_client_access.sql).
--
-- Additions only: one new table, one new column with a default, two new
-- functions; no existing row, table or function is changed. Until it is
-- applied, joining without an account says it is not open here yet, and
-- everything else works as it does now.

create table if not exists public.together_guests (
  session    text        not null references public.together_sessions (id) on delete cascade,
  guest      text        not null check (guest ~ '^[0-9a-f]{64}$'),
  client     text        not null check (client ~ '^g[0-9a-f]{15}$'),
  name       text        not null check (char_length(name) between 1 and 40),
  device     text        not null default '' check (device ~ '^([0-9a-f]{16})?$'),
  address    text        not null default '' check (address ~ '^([0-9a-f]{16})?$'),
  joined_at  timestamptz not null default now(),
  seen_at    timestamptz not null default now(),
  left_at    timestamptz,
  removed_at timestamptz,
  pointer    jsonb,
  pointer_at timestamptz,
  primary key (session, guest),
  unique (session, client)
);
create index if not exists together_guests_address on public.together_guests (address, joined_at)
  where address <> '';

alter table public.together_sessions add column if not exists link_off boolean not null default false;

alter table public.together_guests enable row level security;
revoke all on public.together_guests from anon, authenticated;

create or replace function public.together_guest_join(p_session text, p_guest text, p_client text, p_name text,
                                                      p_device text, p_address text,
                                                      per_link integer default 10, per_address integer default 20,
                                                      most_here integer default 8, window_minutes integer default 10)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
    since timestamptz := now() - make_interval(mins => window_minutes);
    off boolean;
begin
    select s.link_off into off from public.together_sessions s
     where s.id = p_session and s.ended_at is null
       for update;
    if not found then
        return 'ended';
    end if;
    if off then
        return 'off';
    end if;
    if exists (select 1 from public.together_guests g
                where g.session = p_session and g.removed_at is not null
                  and ((p_device <> '' and g.device = p_device) or (p_address <> '' and g.address = p_address))) then
        return 'barred';
    end if;
    if (select count(*) from public.together_guests g
         where g.session = p_session and g.joined_at >= since) >= per_link then
        return 'link';
    end if;
    if p_address <> '' and (select count(*) from public.together_guests g
                             where g.address = p_address and g.joined_at >= since) >= per_address then
        return 'address';
    end if;
    -- Back from the same device (a reload): its earlier row has left.
    if p_device <> '' then
        update public.together_guests set left_at = now()
         where session = p_session and device = p_device and left_at is null and removed_at is null;
    end if;
    if (select count(*) from public.together_guests g
         where g.session = p_session and g.removed_at is null and g.left_at is null
           and g.seen_at >= now() - interval '2 minutes') >= most_here then
        return 'full';
    end if;
    insert into public.together_guests (session, guest, client, name, device, address)
    values (p_session, p_guest, p_client, p_name, coalesce(p_device, ''), coalesce(p_address, ''));
    return 'ok';
end;
$$;

create or replace function public.together_guest_append(p_session text, p_guest text, p_ops jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    n integer := jsonb_array_length(p_ops);
    first bigint;
    owned uuid;
    from_client text;
begin
    if n < 1 or n > 500 then
        raise exception 'brickworks: send between 1 and 500 changes' using errcode = '22023';
    end if;
    if exists (select 1 from jsonb_array_elements(p_ops) as o(value),
                             jsonb_object_keys(o.value->'changes') as k
                where k in ('~chat', '~ask', '~seat', '~by', '~key') or k like '~pin:%') then
        raise exception 'brickworks: a guest builds; chat and comments need an account' using errcode = 'P0001',
            hint = 'together:words';
    end if;
    select s.owner into owned from public.together_sessions s
     where s.id = p_session and s.ended_at is null
       for update;
    if not found then
        raise exception 'brickworks: that session has ended' using errcode = 'P0001',
            hint = 'together:ended';
    end if;
    select g.client into from_client from public.together_guests g
     where g.session = p_session and g.guest = p_guest and g.removed_at is null;
    if not found then
        raise exception 'brickworks: not in this session' using errcode = 'P0001',
            hint = 'together:refused';
    end if;
    update public.together_sessions
       set last_seq = last_seq + n, changed_at = now()
     where id = p_session
    returning last_seq - n into first;
    insert into public.together_ops (session, seq, author, client, cid, changes)
    select p_session, first + o.ord, owned, from_client, (o.value->>'cid')::integer, o.value->'changes'
      from jsonb_array_elements(p_ops) with ordinality as o(value, ord);
    update public.together_guests set seen_at = now(), left_at = null
     where session = p_session and guest = p_guest;
    return (select jsonb_agg(first + k order by k) from generate_series(1, n) as k);
end;
$$;

revoke all on function public.together_guest_join(text, text, text, text, text, text, integer, integer, integer, integer)
  from public, anon, authenticated;
revoke all on function public.together_guest_append(text, text, jsonb) from public, anon, authenticated;
