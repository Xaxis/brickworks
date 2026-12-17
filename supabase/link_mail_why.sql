-- Why a link-watch mail failed (polishC, 2026-12-17). growthA's 1440 run of recipient_flow --ask recorded its one
-- mail in link_mail as "failed", and the function logged only "link watch: a mail did not go: fetch failed":
-- whether Resend refused it or the call never got through, nobody could tell afterwards. api/_link_watch.js now
-- says it in a line (whyFailed): Resend's status, error name and message ("Resend 429 rate_limit_exceeded: Too
-- many requests..."), or a call that never got through and its cause ("unreached: fetch failed (EAI_AGAIN
-- getaddrinfo EAI_AGAIN api.resend.com)"), or "unanswered" after 10 s. It goes to the function's log and, with
-- this column, into the failed mail's own row, where /admin and a check read it. Never an address: the words
-- are Resend's about the request, and the cause is about the connection.
--
-- And a failed send is tried again (the code alone): its claim of the link's day and its counts are given back,
-- so the next open or the hourly knock sends it, up to three tries since the last mail, then the day's summary.
--
-- Additions only: one column with a default, on a table only the server reaches (row level security on, no
-- policies, service_role only, as supabase/link_watch.sql made it). Until it is applied the code writes the row
-- without it, as before, and the reason is in the function's log.
--
-- Applied by the lead, after supabase/link_watch.sql:
--
--   set -a; . ./.env; set +a
--   node tools/apply_sql.mjs supabase/link_mail_why.sql
--
-- and tried first, rolled back:
--
--   node tools/apply_sql.mjs supabase/link_mail_why.sql --dry --table=link_mail

alter table public.link_mail add column if not exists why text not null default ''
    check (char_length(why) <= 300);
