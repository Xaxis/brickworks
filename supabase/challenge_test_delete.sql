-- A test challenge taken down, with everything of it, by the run that made it.
--
-- The checks make test challenges (test = true, seen only by a page asked
-- with ?tests=1): tools/web/challenges_flow.mjs five a run, cheers_flow and
-- prompts_flow one or two each. Nothing could take one down: challenge_set
-- always inserts, challenge_end only sets ended_at, and no function deleted
-- one, so 635 had piled up in the live project by 2026-12-22, five more every
-- release's preview run.
--
-- challenge_test_delete(challenge_id) deletes the challenge when its test
-- flag is set, and with it, by the foreign keys' cascades, its entries,
-- votes, shortlist, winners, set parts and who has read its notice
-- (challenge_reads: the "has ended" notice is made from its winners and
-- votes, and gone with them); and its Talk threads, whose own key would only
-- let go of it (on delete set null), with their posts, follows, reads and
-- views. It answers what went: {deleted, entries, votes, threads}.
-- A challenge whose test flag is false is refused and nothing of it is
-- touched: {refused: "not_test"}; a number with no challenge, {refused: "none"}.
--
-- Granted to the service role alone, as challenge_set and challenge_end are:
-- only the server's key can call it, the key a check's run holds for the
-- admin API that deletes its throwaway accounts (tools/web/session.mjs
-- deleteAccounts; deleteTestChallenges beside it calls this). No /api op
-- calls it, so neither a page nor the owner's console can.
--
-- Additive: one new function, nothing replaced. The 635 already there are
-- left as they are: whether they go is the owner's word.
create or replace function public.challenge_test_delete(challenge_id bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    c public.challenges;
    entries integer;
    votes integer;
    threads integer;
begin
    select * into c from public.challenges x where x.id = challenge_test_delete.challenge_id for update;
    if not found then
        return jsonb_build_object('refused', 'none');
    end if;
    if c.test is not true then
        return jsonb_build_object('refused', 'not_test');
    end if;
    select count(*) into entries from public.challenge_entries e where e.challenge = c.id;
    select count(*) into votes from public.challenge_votes v where v.challenge = c.id;
    delete from public.talk_threads t where t.challenge = c.id;
    get diagnostics threads = row_count;
    delete from public.challenges x where x.id = c.id;
    return jsonb_build_object('deleted', c.id, 'entries', entries, 'votes', votes, 'threads', threads);
end;
$$;

revoke all on function public.challenge_test_delete(bigint) from public, anon, authenticated;
grant execute on function public.challenge_test_delete(bigint) to service_role;
