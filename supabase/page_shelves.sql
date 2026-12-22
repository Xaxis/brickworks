-- The gallery's shelves in one round trip (pagecost, 2026-12-22): page_shelves
-- answers every read api/share.js shelves makes, as supabase/page_draws.sql's
-- functions do for a model's, a person's, a list's and Talk's pages.
--
-- A draw of /api/share?op=shelves (the gallery's front and the home's tiles)
-- asked PostgREST 13 times: the week's pick, the small shelf, the month's
-- challenge, what the cron chose, the week's quick build, the pick's note, the
-- house's builds held from featuring (two reads, one after the other), the
-- challenge's words, the small shelf's wins, the pick's description and the
-- faces. Each is cheap (48-57 ms of database time a draw in all); what a burst
-- runs out of is connections held across round trips (12-22, page_draws.sql).
--
-- One of the 13 writes: challenge_settle_due counts a month's challenge that
-- ended and was never counted, so its winners are the pick the week after even
-- when nobody opens its page. It stays, here, first: the shelves are its only
-- clock (no cron calls it; cron.job has the digest and the pushes), and a draw
-- that settles must read the pick after it, which the 13 calls in parallel did
-- not promise. So this function is volatile (PostgREST runs it in a read-write
-- transaction, as it ran challenge_settle_due); everything after that is a
-- read by the functions and selects the draw asked for. The reads say what
-- each answered, as the server asked it: the server answers its draw from them
-- (api/_db.js withReads) and asks PostgREST for any read not among them, so a
-- read the shelves gain later costs a round trip, never a wrong answer.
--
-- The shelf's size (9, SHELF + 1) and the small shelf's most (199,
-- api/_directory.js SIZES.small) are the server's; a change there is a read
-- asked besides until this changes with it. The pick's description is read
-- for both picks the draw may show (the cron's and the week's): it chooses
-- which by the showcase gate's file, which only the server reads.
--
-- For the server's key alone, as every read it stands in for.

create or replace function public.page_shelves(p_tests boolean default false)
returns json
language plpgsql
volatile
security invoker
set search_path = ''
as $$
declare
    reads json[] := '{}';
    tests boolean := coalesce(p_tests, false);
    id_pattern constant text := '^[A-Za-z0-9]{10}$';
    pick jsonb;
    small jsonb;
    kept jsonb;
    prompts jsonb;
    open_prompt jsonb;
    shown jsonb;
    people jsonb;
    owners text;
    model_ids text[];
    pick_id text;
    handles text[];
    answer json;
begin
    -- The month's challenge that ended and was never counted, counted first
    -- (api/_challenges.js challengeLine): the one write.
    reads := reads || json_build_object('rpc', 'challenge_settle_due', 'args', json_build_object('tests', tests),
        'answer', public.challenge_settle_due(tests));

    -- The week's pick, the cron's choices and the owner's note.
    pick := public.gallery_pick(tests);
    reads := reads || json_build_object('rpc', 'gallery_pick', 'args', json_build_object('tests', tests), 'answer', pick::json);
    kept := public.gallery_features_now(tests);
    reads := reads || json_build_object('rpc', 'gallery_features_now', 'args', json_build_object('tests', tests),
        'answer', kept::json);
    reads := reads || json_build_object('rpc', 'gallery_pick_note_now', 'args', json_build_object(),
        'answer', public.gallery_pick_note_now()::json);

    -- The small shelf, by Top (api/share.js rankedRows), and what each won.
    select coalesce(jsonb_agg(r), '[]'::jsonb) into small
      from public.gallery_models(case when tests then jsonb_build_object('most', 199, 'sort', 'top', 'size', 9, 'tests', true)
                                      else jsonb_build_object('most', 199, 'sort', 'top', 'size', 9) end) r;
    reads := reads || json_build_object('rpc', 'gallery_models', 'args', json_build_object('query',
        case when tests then json_build_object('most', 199, 'sort', 'top', 'size', 9, 'tests', true)
             else json_build_object('most', 199, 'sort', 'top', 'size', 9) end), 'answer', small::json);
    select array_agg(x.id order by x.first) into model_ids
      from (select r ->> 'id' as id, min(t.i) as first
              from jsonb_array_elements(small) with ordinality as t(r, i)
             where t.i <= 8 and jsonb_typeof(r) = 'object' and (r ->> 'id') ~ id_pattern group by 1) x;
    if model_ids is not null then
        reads := reads || json_build_object('rpc', 'challenge_wins', 'args', json_build_object('models', model_ids, 'tests', tests),
            'answer', (select coalesce(json_agg(r), '[]'::json) from public.challenge_wins(models => model_ids, tests => tests) r));
    end if;

    -- The month's challenge open now, or the next, and its words.
    select to_json(c) into answer from public.challenge_shown(tests) c;
    reads := reads || json_build_object('rpc', 'challenge_shown', 'args', json_build_object('tests', tests), 'answer', answer);
    shown := answer::jsonb;
    if shown ->> 'id' is not null then
        reads := reads || json_build_object('rpc', 'challenge_words', 'args', json_build_object('ids', json_build_array((shown ->> 'id')::bigint)),
            'answer', public.challenge_words(array[(shown ->> 'id')::bigint])::json);
    end if;

    -- The week's quick build (api/_prompts.js promptNow): the first open one,
    -- its words, and its entries when it has any.
    select coalesce(jsonb_agg(r), '[]'::jsonb) into prompts from public.prompt_list(tests) r;
    reads := reads || json_build_object('rpc', 'prompt_list', 'args', json_build_object('tests', tests), 'answer', prompts::json);
    select r into open_prompt from jsonb_array_elements(prompts) with ordinality as t(r, i)
     where jsonb_typeof(r) = 'object' and r ->> 'state' = 'open' and (tests or coalesce(r ->> 'test', 'false') <> 'true')
     order by t.i limit 1;
    if open_prompt ->> 'id' is not null then
        if (open_prompt ->> 'id') is distinct from (shown ->> 'id') then
            reads := reads || json_build_object('rpc', 'challenge_words', 'args',
                json_build_object('ids', json_build_array((open_prompt ->> 'id')::bigint)),
                'answer', public.challenge_words(array[(open_prompt ->> 'id')::bigint])::json);
        end if;
        if coalesce((open_prompt ->> 'entries')::numeric, 0) > 0 then
            reads := reads || json_build_object('rpc', 'prompt_page_at', 'args', json_build_object('challenge_id',
                (open_prompt ->> 'id')::bigint, 'tests', tests),
                'answer', public.prompt_page_at((open_prompt ->> 'id')::bigint, tests)::json);
        end if;
    end if;

    -- The house's own builds, held from featuring unless the showcase gate
    -- says otherwise (api/_showcase.js heldFromFeaturing): its accounts, then
    -- their builds, asked by the accounts as they were answered.
    -- (json, not jsonb: its keys in the order the select names them, as PostgREST's.)
    select coalesce(json_agg(t), '[]'::json) into answer
      from (select p.account, p.handle from public.people p where p.handle in ('brickworks', 'brickmanbill')) t;
    reads := reads || json_build_object('get', 'people?handle=in.(brickworks,brickmanbill)&select=account,handle',
        'answer', answer);
    people := answer::jsonb;
    select string_agg(e ->> 'account', ',' order by t.i) into owners
      from jsonb_array_elements(people) with ordinality as t(e, i) where e ->> 'account' is not null;
    if owners is not null then
        select coalesce(json_agg(t), '[]'::json) into answer
          from (select m.id from public.shared_models m
                 where m.owner = any (string_to_array(owners, ',')::uuid[]) and m.listed is true and m.published is true
                   and m.modelled_by is null) t;
        reads := reads || json_build_object('get', 'shared_models?owner=in.(' || owners
            || ')&listed=is.true&published=is.true&modelled_by=is.null&select=id', 'answer', answer);
    end if;

    -- Each pick's own words, for its half of the gallery's width.
    for pick_id in select distinct x.id from (select kept -> 'pick' -> 'card' ->> 'id' as id
                                              union all select pick -> 'card' ->> 'id') x
                    where x.id ~ id_pattern loop
        select coalesce(json_agg(t), '[]'::json) into answer
          from (select m.description from public.shared_models m where m.id = pick_id) t;
        reads := reads || json_build_object('get', 'shared_models?id=eq.' || pick_id || '&select=description', 'answer', answer);
    end loop;

    -- Every person any of these names, with their picture where they show
    -- one (api/_faces.js facesOf): the shelves ask for some of them.
    select array_agg(distinct h) into handles
      from (select jsonb_path_query(to_jsonb(e -> 'answer'), 'lax $.**.handle') #>> '{}' as h
              from unnest(reads) e) x
     where h ~ '^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$';
    if handles is not null then
        select coalesce(json_agg(t), '[]'::json) into answer from public.avatars_of(handles) t;
        reads := reads || json_build_object('rpc', 'avatars_of', 'args', json_build_object('handles', handles), 'answer', answer,
            'subset', json_build_object('arg', 'handles', 'row', 'handle'));
    end if;

    return array_to_json(reads);
end;
$$;

revoke all on function public.page_shelves(boolean) from public, anon, authenticated;
grant execute on function public.page_shelves(boolean) to service_role;
