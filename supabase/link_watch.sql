-- Email me when someone opens it or makes their own version (growthA, 2026-12-17; uxaudit14's first fault and
-- THE ONE CHANGE). Since build first took the sign-in wall off (12-09), accounts fell from 1.5 a day to 0.6; of
-- the links made with no account since 11-18, none was ever claimed; and "1 view · 1 remix" was said only in the
-- browser that made the link, so the sharer never heard that their friend opened it or made their own version.
-- Under every link the studio makes, one line now asks: "Email me when someone opens it or makes their own
-- version", through the sign-in door (the code by mail). The link is adopted by the account (unlisted_links,
-- op=adopt) and watched here.
--
--   link_watch   one per link whose owner asked (api/share.js op=watch): the account that asked, when, when it
--                was turned off (the mail's unsubscribe, or the panel's Turn off), when its last mail went
--                (mailed_at), whether something happened since that is not mailed yet (waiting), and the
--                link's opens and own versions as they were at that mail (views_mailed, remixes_mailed), so the
--                next mail says what is new; and asker, a keyed hash of the browser that asked (its address
--                and user agent, through this server's secret, never either itself), so the sharer's own
--                look at their page right after asking is not mailed to them as "someone opened it". Gone
--                with its model or its account.
--   link_mail    one per mail made of it (api/_link_watch.js): its link, its account, what it told (opened,
--                remixed, summary), whether it was sent, recorded dry (a check's account) or failed, its subject
--                and when. What /admin and a check read back; never the address.
--
-- The rule (api/_link_watch.js): the first open or own version mails at once; at most one mail a link a day,
-- claimed by one filtered update (mailed_at null or a day old), so two opens at the same moment send one; what
-- comes after it in that day waits, and the hourly knock (api/people.js op=knock) sends one summary once the
-- day is out. Only to the account in link_watch.account, while it still owns the model and the watch is on.
--
-- Only the server reaches them: row level security on with no policies, and nothing granted to the
-- publishable key's roles. Additions only: two new tables and an index; no existing row, table, column or
-- function is changed. Until it is applied, the panel's line says the email is not open here yet and nothing
-- is mailed.
--
-- Applied by the lead, before the release that carries growthA:
--
--   set -a; . ./.env; set +a
--   node tools/apply_sql.mjs supabase/link_watch.sql
--
-- and tried first, rolled back:
--
--   node tools/apply_sql.mjs supabase/link_watch.sql --dry --try=tools/link_watch_try.sql --table=link_watch

create table if not exists public.link_watch (
    model          text        primary key references public.shared_models (id) on delete cascade,
    account        uuid        not null references auth.users (id) on delete cascade,
    asked_at       timestamptz not null default now(),
    off_at         timestamptz,
    mailed_at      timestamptz,
    waiting        boolean     not null default false,
    views_mailed   integer     not null default 0,
    remixes_mailed integer     not null default 0,
    asker          text        not null default '' check (asker ~ '^([0-9a-f]{64})?$')
);
create index if not exists link_watch_waiting on public.link_watch (mailed_at) where waiting and off_at is null;

create table if not exists public.link_mail (
    id      bigint      generated always as identity primary key,
    model   text        not null references public.shared_models (id) on delete cascade,
    account uuid        not null references auth.users (id) on delete cascade,
    kind    text        not null check (kind in ('opened', 'remixed', 'summary')),
    state   text        not null check (state in ('sent', 'dry', 'failed')),
    subject text        not null default '',
    at      timestamptz not null default now()
);
create index if not exists link_mail_model on public.link_mail (model, at desc);

alter table public.link_watch enable row level security;
alter table public.link_mail enable row level security;
revoke all on public.link_watch from public, anon, authenticated;
revoke all on public.link_mail from public, anon, authenticated;
grant select, insert, update, delete on public.link_watch to service_role;
grant select, insert, delete on public.link_mail to service_role;
grant usage, select on sequence public.link_mail_id_seq to service_role;
