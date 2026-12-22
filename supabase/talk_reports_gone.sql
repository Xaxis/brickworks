-- An account that reported a Talk post can be deleted, 2026-12-22.
--
-- talk_reports.reporter goes to null when its account is deleted (on delete
-- set null), and the table's own check says a report has a reporter or a
-- visitor (check (reporter is not null or visitor is not null)). A signed-in
-- person's report has no visitor, so deleting their account broke that check
-- ("new row for relation talk_reports violates check constraint
-- talk_reports_check", 23514) and the whole delete was refused: anybody who
-- had reported a post that still stands could not delete their account,
-- from the app or the console. talk_flow's Ann, who reports Bea's reply,
-- was refused every run on a preview and stayed with her thread and model:
-- 35 of them filled the checks' pool's Latest (reds8; rel-m522 held).
--
-- Now a report whose reporter's account goes keeps standing as a visitor's
-- would: its visitor key becomes the md5 of the gone account's id (32 hex
-- characters, as talk_reports.visitor asks), so the report still counts as
-- one person's and names nobody. The moderators' queue keeps it.
--
-- Only additions: a function and a trigger on talk_reports before update of
-- reporter. No row, column or constraint is changed, nothing dropped.
-- After supabase/talk.sql.

create or replace function public.talk_reports_reporter_gone()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
  if new.reporter is null and old.reporter is not null and new.visitor is null then
    new.visitor := md5(old.reporter::text);
  end if;
  return new;
end;
$$;

revoke all on function public.talk_reports_reporter_gone() from public, anon, authenticated;

drop trigger if exists talk_reports_reporter_gone on public.talk_reports;
create trigger talk_reports_reporter_gone
  before update of reporter on public.talk_reports
  for each row execute function public.talk_reports_reporter_gone();
