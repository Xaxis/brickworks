-- Share with no account: an unlisted link from this browser (uxfixW, 2026-12-11; uxaudit10's eleventh line, the
-- lead's decision). In 28 days 163 landed, 17 put a part down, 1 saved and 0 shared; 0 of 37 new accounts
-- shared. Share's one button was "Sign in to publish", then an emailed code and a birth month and year. Now one
-- press of Share it (the guided house's end card, the top bar, the share panel) publishes the model from this
-- browser at once, by link only, and shows the link with Copy.
--
-- The link is an ordinary shared model (shared_models, its versions, its files, its page at /m/<id>) that is
-- never listed (listed false: never in the gallery, feed, search, sitemap or anybody's profile; its page says
-- noindex), credited to nobody (author null), and owned by one account kept for these links, unlisted-links@
-- brickworks.diy, which has no profile and nobody signs in as: the API makes it with the admin API the first
-- time one is shared (api/_unlisted.js linksOwner), so every rule and function that reads a model's owner
-- reads one, as it always has. What this file adds is what such a link alone needs:
--
--   unlisted_links    one per link made with no account: its model; the SHA-256 of the browser's own claim key
--                     (claim: the key never leaves the browser but in the request, and is never stored), so a
--                     later sign-in in that browser adopts the link into the account (api/share.js op=adopt:
--                     the model's owner becomes the account, claimed_by and claimed_at say when); and when the
--                     site's owner took it down from /admin (taken_down_at; the page then says the link is no
--                     longer shared). Gone with its model.
--   unlisted_shares   one per link made or updated with no account, kept a day, to count them: a keyed hash of
--                     the browser's claim key (device) and of the address the request came from (address,
--                     '' for none): never the address, never the key. api/_unlisted.js mayMake allows a device
--                     5 an hour and 20 a day, and an address 20 an hour and 60 a day.
--
-- Nothing personal is asked or kept: no name, no email, no address. The model's name passes the words a
-- published name passes (api/_names.js namesTrouble), and is never a web address or an email; its file loses
-- what it says of its builder (api/_private_lines.js); its size is capped as every shared model's is.
--
--   unlisted_adopt    the adoption at a sign-in, marked and moved in one statement (below).
--
-- The links' account is nobody: its app_metadata says unlisted_links = true from the moment the API makes it
-- (with the admin API, its address confirmed, no invitation and no confirmation mail), and every list of
-- people and count of accounts leaves it out (api/_console.js allUsers, api/admin.js report); it has no row in
-- people (its profiles row, the sign-up trigger's, never has its age answered), so no profile, search, follow
-- or Building now ever names it; no mail is ever sent to
-- its address nor a code made for it (api/_unlisted.js mailable, api/otp.js). In SQL:
--   auth.users.raw_app_meta_data->>'unlisted_links' = 'true'.
--
-- Only the server reaches them: row level security on with no policies, and nothing granted to the
-- publishable key's roles. Additions only: two new tables, their indexes, one new function; no existing row,
-- table, column or function is changed. Until it is applied, a signed-out Share says sharing without an account is not open
-- here yet and offers the sign-in, as today.
--
-- Applied by the lead, before the release that carries uxfixW:
--
--   set -a; . ./.env; set +a
--   node tools/apply_sql.mjs supabase/unlisted_links.sql
--
-- and tried first, rolled back:
--
--   node tools/apply_sql.mjs supabase/unlisted_links.sql --dry --try=tools/unlisted_links_try.sql

create table if not exists public.unlisted_links (
    model         text        primary key references public.shared_models (id) on delete cascade,
    claim         text        not null check (claim ~ '^[0-9a-f]{64}$'),
    made_at       timestamptz not null default now(),
    claimed_by    uuid        references auth.users (id) on delete set null,
    claimed_at    timestamptz,
    taken_down_at timestamptz
);
create index if not exists unlisted_links_claim on public.unlisted_links (claim) where claimed_at is null;
create index if not exists unlisted_links_made on public.unlisted_links (made_at desc);

create table if not exists public.unlisted_shares (
    id      bigint      generated always as identity primary key,
    device  text        not null check (device ~ '^[0-9a-f]{64}$'),
    address text        not null default '' check (address ~ '^([0-9a-f]{64})?$'),
    at      timestamptz not null default now()
);
create index if not exists unlisted_shares_device on public.unlisted_shares (device, at);
create index if not exists unlisted_shares_address on public.unlisted_shares (address, at) where address <> '';
create index if not exists unlisted_shares_at on public.unlisted_shares (at);

alter table public.unlisted_links enable row level security;
alter table public.unlisted_shares enable row level security;
revoke all on public.unlisted_links from public, anon, authenticated;
revoke all on public.unlisted_shares from public, anon, authenticated;
grant select, insert, update, delete on public.unlisted_links to service_role;
grant select, insert, delete on public.unlisted_shares to service_role;

-- A sign-in adopting this browser's links (api/share.js op=adopt), in one statement: the links whose claim is
-- p_claim's hash, not adopted nor taken down, and still the links' account's (p_owner), are marked adopted by
-- p_account and given to it together, so no link is ever marked and not moved, or moved and not marked. Two
-- sign-ins at once with the same claim: the second waits on the rows the first locked, finds them adopted,
-- and takes nothing. A claim hash is only ever its own browser's, so no sign-in takes another browser's links.
-- Answers the links it moved.
create or replace function public.unlisted_adopt(p_claim text, p_account uuid, p_owner uuid)
returns setof text
language sql
security definer
set search_path = public
as $$
    with marked as (
        update public.unlisted_links l
           set claimed_by = p_account, claimed_at = now()
         where l.claim = p_claim and l.claimed_at is null and l.taken_down_at is null
           and exists (select 1 from public.shared_models s where s.id = l.model and s.owner = p_owner)
        returning l.model
    )
    update public.shared_models s
       set owner = p_account
      from marked
     where s.id = marked.model and s.owner = p_owner
    returning s.id
$$;
revoke all on function public.unlisted_adopt(text, uuid, uuid) from public, anon, authenticated;
grant execute on function public.unlisted_adopt(text, uuid, uuid) to service_role;
