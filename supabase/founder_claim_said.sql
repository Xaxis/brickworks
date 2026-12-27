-- The founding builder's number said only by the act that gave it, 2026-12-27
-- (unit challengedoor, its review's ninth line; api/_challenges.js enter).
--
-- founder_claim (supabase/founders.sql) answers the account's number whether
-- this call gave it or the account had it already, so a caller that wants to
-- say "you are founding builder no. 12" only when this act earned it had to
-- read founders first, and two entries of one newcomer at the same moment both
-- read none and both said it. This file adds, and replaces nothing:
--
--   founder_claim_said        founder_claim's own body (production's, read
--                             2026-12-27 with pg_get_functiondef, read only,
--                             the same as founders.sql's), answering
--                             {no, new}: new true only for the call that
--                             inserted the row, under the same advisory lock;
--                             null as founder_claim's null (the house, or all
--                             hundred given).
--
-- The server's alone: only the service role may run it. Before this file the
-- API reads founders before founder_claim, as it did.
create or replace function public.founder_claim_said(p_account uuid, p_act text, p_test boolean)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    had integer;
    next_no integer;
begin
    select no into had from public.founders where account = p_account;
    if had is not null then
        return jsonb_build_object('no', had, 'new', false);
    end if;
    if p_account is not distinct from public.talk_house() then
        return null;
    end if;
    perform pg_advisory_xact_lock(hashtext('founders'));
    select no into had from public.founders where account = p_account;
    if had is not null then
        return jsonb_build_object('no', had, 'new', false);
    end if;
    select coalesce(max(no), 0) + 1 into next_no from public.founders where test = p_test;
    if next_no > 100 then
        return null;
    end if;
    insert into public.founders (account, no, act, test) values (p_account, next_no, p_act, p_test);
    return jsonb_build_object('no', next_no, 'new', true);
end;
$$;
revoke all on function public.founder_claim_said(uuid, text, boolean) from public, anon, authenticated;
grant execute on function public.founder_claim_said(uuid, text, boolean) to service_role;
