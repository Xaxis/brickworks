-- How many makers were told their model was featured or picked, and how many
-- read it (featuredtell, 2026-12-27; supabase/featured_notices.sql). Counts
-- only: no account, handle, model or name leaves the database. READ ONLY.
--
-- A notice is read once its model's group was opened after it came (the bell's
-- row, /notifications, the studio's bell: notification_reads), or Mark all
-- read was pressed after it (notification_marks.read_at). Run it a week after
-- the code ships, inside a read-only transaction, as the funnel's queries run:
--
--   set -a; . ./.env; set +a
--   node bench/results/funnel-2026-12-10/ro_sql.mjs tools/featured_notices_counts.sql
--
-- name: featured_notices_7d
select n.slot,
       count(*) as made,
       count(*) filter (where r.at >= n.at or k.read_at >= n.at) as read,
       count(distinct n.owner) as makers,
       min(n.at)::date as first_day,
       max(n.at)::date as last_day
  from public.featured_notices n
  left join public.notification_reads r on r.account = n.owner and r.model = n.model
  left join public.notification_marks k on k.account = n.owner
 where n.at > now() - interval '7 days'
 group by n.slot
 order by n.slot;
-- name: featured_notices_ever
select n.slot,
       count(*) as made,
       count(*) filter (where r.at >= n.at or k.read_at >= n.at) as read,
       count(distinct n.owner) as makers
  from public.featured_notices n
  left join public.notification_reads r on r.account = n.owner and r.model = n.model
  left join public.notification_marks k on k.account = n.owner
 group by n.slot
 order by n.slot;
