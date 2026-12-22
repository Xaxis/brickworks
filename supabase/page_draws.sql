-- A page's reads in one round trip, a function a page kind (pagedraw,
-- 2026-12-22): page_model for /m/<id>, page_talk_thread for /talk/t/<n>,
-- page_talk_list for /talk and its boards, page_profile for /u/<handle>,
-- page_list for /c/<id>.
--
-- At 11:23:44Z on 12-22, 51 STALE answers from the CDN set off 51 fresh
-- draws of /m/<id> at once. Each draw asked PostgREST 20-21 times, in seven
-- waves one after another (the model, its versions, its owner, then fourteen
-- at once, then the remix thanks, the owner's blocks and the faces): about a
-- thousand requests against a pool sized for the 60 connections of a Micro
-- database, and 59 requests waited 15-28 s, talk pages and a publish among
-- them. Each read is cheap in the database (a draw is 100-150 ms of it in
-- all); what the burst ran out of was connections held across the round trips.
--
-- page_model answers every read that draw makes, in one call: a list of
-- {rpc, args, answer} and {get, answer}, each the request api/share.js would
-- make and what PostgREST would have answered it, made here by the same
-- functions and the same selects. api/_db.js keeps them for the draw
-- (withReads): a read the page makes that is not among them is asked of
-- PostgREST as before, so a read added to the page later costs a round
-- trip, never a wrong answer. avatars_of is answered for every handle in
-- the other answers, and any of those asked is read from it ("subset").
--
-- Read only: stable, and it calls only the stable functions the page
-- already called (each security definer, as before). For the server's key
-- alone, as every read it stands in for.

create or replace function public.page_model(p_model text, p_version integer default null)
returns json
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
    reads json[] := '{}';
    page jsonb;
    versions json;
    own json;
    own_owner uuid;
    has_own boolean := false;
    tests boolean := false;
    newest integer;
    shown integer;
    photos json;
    accounts text[];
    one_account text;
    is_library boolean;
    tags text[];
    by_rows jsonb;
    kin_rows jsonb;
    tag_rows jsonb := '[]'::jsonb;
    one_tag text;
    rows_now jsonb;
    by_ids text[];
    shown_ids text[];
    like_count integer;
    lists jsonb;
    one_list jsonb;
    items jsonb;
    list_models text[] := '{}';
    tree jsonb;
    thanked text[];
    answer json;
    handles text[];
    id_pattern constant text := '^[A-Za-z0-9]{10}$';
begin
    if p_model is null or p_model !~ id_pattern then
        return '[]'::json;
    end if;

    -- The model as the directory has it: none, and the page is the gone one,
    -- whose reads are asked as before.
    page := public.directory_model(p_model);
    reads := reads || json_build_object('rpc', 'directory_model', 'args', json_build_object('model_id', p_model), 'answer', page);
    if page is null or jsonb_typeof(page) <> 'object' then
        return array_to_json(reads);
    end if;
    is_library := coalesce(page -> 'library', 'null'::jsonb) not in ('null'::jsonb, 'false'::jsonb, '""'::jsonb, '0'::jsonb);

    -- Whether supabase/wip.sql's columns are there (api/_wip.js wipReady):
    -- they are, or the select below would not compile.
    reads := reads || json_build_object('get', 'share_versions?select=wip,finished_at,talk_post,finished_post,has_thumb&limit=0',
        'answer', '[]'::json);

    -- Its versions (api/share.js versionsOf).
    select coalesce(json_agg(t), '[]'::json) into versions
      from (select v.n, v.at, v.note, v.parts, v.steps, v.bytes, v.has_image, v.changes, v.first_changed,
                   v.remixed_from_version, v.wip, v.finished_at, v.has_thumb, v.talk_post
              from public.share_versions v where v.model = p_model order by v.n desc limit 100) t;
    reads := reads || json_build_object('get', 'share_versions?model=eq.' || p_model
        || '&select=n,at,note,parts,steps,bytes,has_image,changes,first_changed,remixed_from_version,wip,finished_at,has_thumb,talk_post'
        || '&order=n.desc&limit=100', 'answer', versions);
    newest := coalesce((versions -> 0 ->> 'n')::integer, 1);
    shown := coalesce(p_version, newest);

    -- Whose it is.
    select coalesce(json_agg(t), '[]'::json) into own
      from (select m.owner, m.test, m.listed, m.barred from public.shared_models m where m.id = p_model) t;
    reads := reads || json_build_object('get', 'shared_models?id=eq.' || p_model || '&select=owner,test,listed,barred', 'answer', own);
    if json_array_length(own) > 0 then
        has_own := true;
        own_owner := (own -> 0 ->> 'owner')::uuid;
        tests := coalesce((own -> 0 ->> 'test')::boolean, false);
    end if;

    -- The mark the version shown passed (api/_tested.js markOf).
    select coalesce(json_agg(t), '[]'::json) into answer
      from (select s.n, s.at, s.app, s.parts, s.steps, s.tests, s.passed, s.cleared_at, s.cleared_why
              from public.share_tests s where s.model = p_model and s.n = shown) t;
    reads := reads || json_build_object('get', 'share_tests?model=eq.' || p_model || '&n=eq.' || shown
        || '&select=n,at,app,parts,steps,tests,passed,cleared_at,cleared_why', 'answer', answer);

    -- Its builds' photos, whether each builder may be shown, and their names
    -- (api/_builds.js photosWhere).
    select coalesce(json_agg(t), '[]'::json) into photos
      from (select b.id, b.model, b.account, b.words, b.width, b.height, b.at, b.hidden_at
              from public.build_photos b where b.model = p_model and b.removed_at is null order by b.at desc limit 48) t;
    reads := reads || json_build_object('get', 'build_photos?model=eq.' || p_model
        || '&removed_at=is.null&select=id,model,account,words,width,height,at,hidden_at&order=at.desc&limit=48', 'answer', photos);
    select array_agg(a.account order by a.first) into accounts
      from (select e ->> 'account' as account, min(i) as first
              from json_array_elements(photos) with ordinality as x(e, i)
             where e ->> 'hidden_at' is null and e ->> 'account' is not null group by 1) a;
    if accounts is not null then
        foreach one_account in array accounts loop
            reads := reads || json_build_object('rpc', 'shown_publicly', 'args', json_build_object('account', one_account),
                'answer', to_json(public.shown_publicly(one_account::uuid)));
        end loop;
        select coalesce(json_agg(t), '[]'::json) into answer
          from (select p.account, p.handle, p.name from public.people p where p.account = any (accounts::uuid[])) t;
        reads := reads || json_build_object('get', 'people?account=in.(' || array_to_string(accounts, ',') || ')&select=account,handle,name',
            'answer', answer);
    end if;

    -- What the page ends with (api/share.js nextOf): their other models, and
    -- those like it by its kind and its first three tags.
    if has_own then
        select coalesce(array_agg(x.tag order by x.i), '{}') into tags
          from (select t.tag, t.i from jsonb_array_elements_text(case when jsonb_typeof(page -> 'tags') = 'array'
                    then page -> 'tags' else '[]'::jsonb end) with ordinality as t(tag, i)
                 where t.tag not in ('ai-designed', 'brickify') order by t.i limit 3) x;
        by_rows := '[]'::jsonb;
        if coalesce(page -> 'by', 'null'::jsonb) not in ('null'::jsonb, 'false'::jsonb, '""'::jsonb, '0'::jsonb) then
            select coalesce(jsonb_agg(r), '[]'::jsonb) into by_rows
              from public.gallery_models(jsonb_build_object('sort', 'top', 'tests', tests, 'owner', own_owner, 'size', 7)) r;
            reads := reads || json_build_object('rpc', 'gallery_models', 'args', json_build_object('query',
                json_build_object('sort', 'top', 'tests', tests, 'owner', own_owner, 'size', 7)), 'answer', by_rows::json);
        end if;
        kin_rows := '[]'::jsonb;
        if coalesce(page ->> 'kind', '') <> '' then
            select coalesce(jsonb_agg(r), '[]'::jsonb) into kin_rows
              from public.gallery_models(jsonb_build_object('sort', 'top', 'tests', tests, 'kind', page ->> 'kind', 'size', 24)) r;
            reads := reads || json_build_object('rpc', 'gallery_models', 'args', json_build_object('query',
                json_build_object('sort', 'top', 'tests', tests, 'kind', page ->> 'kind', 'size', 24)), 'answer', kin_rows::json);
        end if;
        foreach one_tag in array tags loop
            select coalesce(jsonb_agg(r), '[]'::jsonb) into rows_now
              from public.gallery_models(jsonb_build_object('sort', 'top', 'tests', tests, 'tag', one_tag, 'size', 12)) r;
            reads := reads || json_build_object('rpc', 'gallery_models', 'args', json_build_object('query',
                json_build_object('sort', 'top', 'tests', tests, 'tag', one_tag, 'size', 12)), 'answer', rows_now::json);
            tag_rows := tag_rows || rows_now;
        end loop;
        -- Neither row three long: the gallery's own Top, as many as it shows
        -- and those the page already has.
        select coalesce(array_agg(x.id), '{}') into by_ids
          from (select r ->> 'id' as id from jsonb_array_elements(by_rows) with ordinality as t(r, i)
                 where jsonb_typeof(r) = 'object' and r ->> 'id' is distinct from p_model order by t.i limit 6) x;
        select array_agg(distinct x.id) into shown_ids
          from (select p_model as id
                union all select r ->> 'id' from jsonb_array_elements(case when jsonb_typeof(page -> 'remixes_listed') = 'array'
                    then page -> 'remixes_listed' else '[]'::jsonb end) r
                union all select unnest(case when cardinality(by_ids) >= 3 then by_ids else '{}'::text[] end)) x;
        select count(distinct r ->> 'id') into like_count
          from jsonb_array_elements(kin_rows || tag_rows) r
         where jsonb_typeof(r) = 'object' and not ((r ->> 'id') = any (shown_ids));
        if cardinality(by_ids) < 3 and like_count < 3 then
            select coalesce(jsonb_agg(r), '[]'::jsonb) into rows_now
              from public.gallery_models(jsonb_build_object('sort', 'top', 'tests', tests,
                    'size', 6 + cardinality(array_remove(shown_ids, null)))) r;
            reads := reads || json_build_object('rpc', 'gallery_models', 'args', json_build_object('query',
                json_build_object('sort', 'top', 'tests', tests, 'size', 6 + cardinality(array_remove(shown_ids, null)))),
                'answer', rows_now::json);
        end if;
    end if;

    -- The public collections it is in, and their covers (api/_lists.js
    -- listsOf, coversOf).
    lists := public.model_lists(p_model, tests, 12);
    reads := reads || json_build_object('rpc', 'model_lists', 'args', json_build_object('model', p_model, 'tests', tests, 'most', 12),
        'answer', lists);
    if jsonb_typeof(lists -> 'lists') = 'array' then
        for one_list in select l from jsonb_array_elements(lists -> 'lists') with ordinality as t(l, i)
                         where l ->> 'id' ~ id_pattern order by t.i limit 24 loop
            items := public.list_items(one_list ->> 'id', false, tests);
            reads := reads || json_build_object('rpc', 'list_items', 'args', json_build_object('list', one_list ->> 'id',
                'private', false, 'tests', tests), 'answer', items);
            if not (one_list ? 'cover') then
                select coalesce(json_agg(t), '[]'::json) into answer
                  from (select c.cover from public.model_collections c where c.id = one_list ->> 'id') t;
                reads := reads || json_build_object('get', 'model_collections?id=eq.' || (one_list ->> 'id') || '&select=cover',
                    'answer', answer);
            end if;
            if jsonb_typeof(items) = 'array' then
                list_models := list_models || array(select e ->> 'key' from jsonb_array_elements(items) with ordinality as t(e, i)
                    where t.i <= 12 and e ->> 'kind' = 'model' and e ->> 'key' ~ id_pattern order by t.i);
            end if;
        end loop;
        select array_agg(x.id order by x.first) into list_models
          from (select u.id, min(u.i) as first from unnest(list_models) with ordinality as u(id, i) group by 1) x;
        if list_models is not null then
            select coalesce(json_agg(t), '[]'::json) into answer
              from (select m.id, m.has_image, m.has_thumb, m.updated_at, m.test from public.shared_models m
                     where m.id = any (list_models) and m.published is true and m.listed is true and m.barred is false) t;
            reads := reads || json_build_object('get', 'shared_models?id=in.(' || array_to_string(list_models, ',')
                || ')&published=is.true&listed=is.true&barred=is.false&select=id,has_image,has_thumb,updated_at,test', 'answer', answer);
        end if;
    end if;

    -- What it is based on (api/_bases.js basesOf).
    select coalesce(json_agg(t), '[]'::json) into answer from public.model_bases_of(array[p_model]) t;
    reads := reads || json_build_object('rpc', 'model_bases_of', 'args', json_build_object('model_ids', array[p_model]), 'answer', answer);

    -- The set its parts come from (api/_alts.js altRowsOf).
    reads := reads || json_build_object('rpc', 'alt_of', 'args', json_build_object('model_ids', array[p_model]),
        'answer', public.alt_of(array[p_model]));

    if not is_library then
        -- Its clip, on the newest version's page.
        if shown = newest then
            select coalesce(json_agg(t), '[]'::json) into answer
              from (select c.version, c.kind, c.width, c.height, c.ms, c.bytes, c.made_at
                      from public.model_clips c where c.model = p_model) t;
            reads := reads || json_build_object('get', 'model_clips?model=eq.' || p_model
                || '&select=version,kind,width,height,ms,bytes,made_at', 'answer', answer);
        end if;
        -- Its remixes' tree and their thanks lines (api/_remix.js treeOf).
        tree := public.remix_tree(p_model);
        reads := reads || json_build_object('rpc', 'remix_tree', 'args', json_build_object('model_id', p_model), 'answer', tree);
        if jsonb_typeof(tree) = 'object' then
            select array_agg(x.id order by x.first) into thanked
              from (select u.id, min(u.i) as first
                      from unnest(array[p_model] || array(select coalesce(d ->> 'id', '') from jsonb_array_elements(
                          case when jsonb_typeof(tree -> 'down') = 'array' then tree -> 'down' else '[]'::jsonb end)
                          with ordinality as t(d, i) order by t.i)) with ordinality as u(id, i)
                     where u.id ~ id_pattern group by 1 order by 2 limit 200) x;
            select coalesce(json_agg(t), '[]'::json) into answer
              from (select r.model, r.words from public.remix_thanks r where r.model = any (thanked)) t;
            reads := reads || json_build_object('get', 'remix_thanks?model=in.(' || array_to_string(thanked, ',') || ')&select=model,words',
                'answer', answer);
        end if;
        -- The challenge open now (api/_challenges.js enteredIn), and the
        -- owner's note while it is the week's pick.
        reads := reads || json_build_object('rpc', 'challenge_page', 'args', json_build_object('tests', tests),
            'answer', public.challenge_page(tests));
        reads := reads || json_build_object('rpc', 'gallery_pick_note_of', 'args', json_build_object('p_model', p_model),
            'answer', public.gallery_pick_note_of(p_model));
    end if;

    -- Whom its owner blocked (api/_blocks.js blockedHandles).
    if own_owner is not null then
        reads := reads || json_build_object('rpc', 'block_list', 'args', json_build_object('account', own_owner),
            'answer', public.block_list(own_owner));
    end if;

    -- Every person any of these names, with their picture where they show
    -- one (api/_faces.js facesOf): a page asks for some of them.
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

revoke all on function public.page_model(text, integer) from public, anon, authenticated;
grant execute on function public.page_model(text, integer) to service_role;

-- A thread's page in Talk as anybody sees it (/talk/t/N, ?page=N), its reads
-- in one call as page_model's (api/_talk.js talkPage, threadFor): the page,
-- whether asks are there, the thread's ask and each post's part, whom posts
-- name, and the faces. Its links' models are asked as before (the page
-- finds them by this site's hosts, which only the request knows).
create or replace function public.page_talk_thread(p_thread bigint, p_page integer default 1, p_tests boolean default false)
returns json
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
    reads json[] := '{}';
    page jsonb;
    post_ids bigint[];
    named bigint[];
    handles text[];
    answer json;
begin
    if p_thread is null or p_thread < 1 then
        return '[]'::json;
    end if;
    page := public.talk2_page(p_thread, coalesce(p_tests, false), null, coalesce(p_page, 1), 20, null);
    reads := reads || json_build_object('rpc', 'talk2_page', 'args', json_build_object('p_thread', p_thread,
        'p_tests', coalesce(p_tests, false), 'viewer', null, 'p_page', coalesce(p_page, 1), 'p_per', 20, 'p_post', null), 'answer', page);
    -- Whether supabase/talk_asks.sql is there (api/_asks.js asksReady).
    reads := reads || json_build_object('rpc', 'talk_asks_of', 'args', json_build_object('thread_ids', '{}'::bigint[]),
        'answer', public.talk_asks_of('{}'::bigint[]));
    -- None: the page asks talk.sql's own as well, which says the same.
    if page is null then
        reads := reads || json_build_object('rpc', 'talk_thread_page', 'args', json_build_object('p_thread', p_thread,
            'p_tests', coalesce(p_tests, false), 'viewer', null),
            'answer', public.talk_thread_page(p_thread, coalesce(p_tests, false), null));
    end if;
    if page is null or jsonb_typeof(page) <> 'object' or jsonb_typeof(page -> 'thread') <> 'object'
            or (page -> 'thread' ->> 'id') !~ '^[0-9]{1,18}$' then
        return array_to_json(reads);
    end if;
    -- A post that links a challenge: the challenges as the page finds them (api/_talk.js foundFor).
    if exists (select 1 from jsonb_array_elements(case when jsonb_typeof(page -> 'posts') = 'array' then page -> 'posts'
                   else '[]'::jsonb end) p where coalesce(p ->> 'body', '') like '%/challenge%') then
        reads := reads || json_build_object('rpc', 'challenge_list', 'args', json_build_object('tests', coalesce(p_tests, false)),
            'answer', (select coalesce(json_agg(r), '[]'::json) from public.challenge_list(coalesce(p_tests, false)) r));
    end if;
    -- The thread's ask, and each post's part (api/_asks.js withAsks).
    reads := reads || json_build_object('rpc', 'talk_asks_of', 'args', json_build_object('thread_ids',
        array[(page -> 'thread' ->> 'id')::bigint]), 'answer', public.talk_asks_of(array[(page -> 'thread' ->> 'id')::bigint]));
    select array_agg((p ->> 'id')::bigint order by i) into post_ids
      from jsonb_array_elements(case when jsonb_typeof(page -> 'posts') = 'array' then page -> 'posts' else '[]'::jsonb end)
           with ordinality as t(p, i)
     where (p ->> 'id') ~ '^[0-9]{1,18}$';
    if post_ids is not null then
        reads := reads || json_build_object('rpc', 'talk_pins_of', 'args', json_build_object('post_ids', post_ids),
            'answer', public.talk_pins_of(post_ids));
    end if;
    -- Whom its posts name (api/_talk.js withMentions): those with an @.
    select array_agg((p ->> 'id')::bigint order by i) into named
      from jsonb_array_elements(case when jsonb_typeof(page -> 'posts') = 'array' then page -> 'posts' else '[]'::jsonb end)
           with ordinality as t(p, i)
     where (p ->> 'id') ~ '^[0-9]{1,18}$' and coalesce(p ->> 'body', '') like '%@%';
    if named is not null then
        reads := reads || json_build_object('rpc', 'talk_mentions_of', 'args', json_build_object('post_ids', named),
            'answer', public.talk_mentions_of(named));
    end if;
    -- The faces of everybody these name (api/_faces.js facesOf).
    select array_agg(distinct h) into handles
      from (select jsonb_path_query(to_jsonb(e -> 'answer'), 'lax $.**.handle') #>> '{}' as h from unnest(reads) e) x
     where h ~ '^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$';
    if handles is not null then
        select coalesce(json_agg(t), '[]'::json) into answer from public.avatars_of(handles) t;
        reads := reads || json_build_object('rpc', 'avatars_of', 'args', json_build_object('handles', handles), 'answer', answer,
            'subset', json_build_object('arg', 'handles', 'row', 'handle'));
    end if;
    return array_to_json(reads);
end;
$$;

revoke all on function public.page_talk_thread(bigint, integer, boolean) from public, anon, authenticated;
grant execute on function public.page_talk_thread(bigint, integer, boolean) to service_role;

-- A list of Talk's threads as anybody sees it (/talk, /talk/b/<board>, Latest,
-- ?page=N), its reads in one call (api/_talk.js talkPage, listFor): the
-- threads, the boards' counts, what is being talked about, the newest models,
-- the challenges' pictures where a thread is about one, the asks of threads
-- with no picture and their models, and the faces. A model a thread only
-- links is asked as before (found by this site's hosts).
create or replace function public.page_talk_list(p_board text default null, p_page integer default 1, p_tests boolean default false)
returns json
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
    reads json[] := '{}';
    tests boolean := coalesce(p_tests, false);
    listed jsonb;
    threads jsonb;
    challenge_ids numeric[];
    open_page jsonb;
    bare bigint[];
    asks jsonb;
    asked_models text[];
    handles text[];
    answer json;
begin
    listed := public.talk2_list(p_board, tests, null, 'latest', coalesce(p_page, 1), 30, null, null);
    reads := reads || json_build_object('rpc', 'talk2_list', 'args', json_build_object('p_board', p_board, 'p_tests', tests,
        'viewer', null, 'p_sort', 'latest', 'p_page', coalesce(p_page, 1), 'p_per', 30, 'p_q', null, 'p_in', null), 'answer', listed);
    reads := reads || json_build_object('rpc', 'talk_board_counts', 'args', json_build_object('p_tests', tests),
        'answer', public.talk_board_counts(tests));
    reads := reads || json_build_object('rpc', 'talk_talking', 'args', json_build_object('p_tests', tests, 'viewer', null, 'p_limit', 8),
        'answer', public.talk_talking(tests, null, 8));
    select coalesce(json_agg(t), '[]'::json) into answer
      from (select m.id, m.name, m.author, m.modelled_by, m.has_image, m.has_thumb, m.updated_at from public.shared_models m
             where m.listed is true and m.published is true and m.barred is false and m.test is not distinct from tests
             order by m.listed_at desc limit 4) t;
    reads := reads || json_build_object('get', 'shared_models?listed=is.true&published=is.true&barred=is.false&test=is.' || tests::text
        || '&order=listed_at.desc&limit=4&select=id,name,author,modelled_by,has_image,has_thumb,updated_at', 'answer', answer);
    if listed is null or jsonb_typeof(listed) <> 'object' then
        return array_to_json(reads);
    end if;
    threads := case when jsonb_typeof(listed -> 'threads') = 'array' then listed -> 'threads' else '[]'::jsonb end;

    -- The challenges the threads are about, their pictures (api/_challenges.js challengeCards).
    select array_agg(distinct (t -> 'challenge' ->> 'id')::numeric) into challenge_ids
      from jsonb_array_elements(threads) t
     where (t -> 'challenge' ->> 'id') ~ '^[0-9]{1,18}$' and (t -> 'challenge' ->> 'id')::numeric <> 0;
    if challenge_ids is not null then
        reads := reads || json_build_object('rpc', 'challenge_past', 'args', json_build_object('tests', tests),
            'answer', (select coalesce(json_agg(r), '[]'::json) from public.challenge_past(tests) r));
        open_page := public.challenge_page(tests);
        reads := reads || json_build_object('rpc', 'challenge_page', 'args', json_build_object('tests', tests), 'answer', open_page);
        if (open_page ->> 'id') ~ '^[0-9]{1,18}$' and (open_page ->> 'id')::numeric = any (challenge_ids) then
            reads := reads || json_build_object('rpc', 'challenge_rounds_of', 'args', json_build_object('challenge_id', open_page -> 'id'),
                'answer', public.challenge_rounds_of((open_page ->> 'id')::bigint));
        end if;
    end if;

    -- Whether asks are there (api/_asks.js asksReady), the asks of the threads
    -- with no picture of their own, and the models they ask about
    -- (api/_talk.js linkedModels).
    reads := reads || json_build_object('rpc', 'talk_asks_of', 'args', json_build_object('thread_ids', '{}'::bigint[]),
        'answer', public.talk_asks_of('{}'::bigint[]));
    select array_agg((t ->> 'id')::bigint order by i) into bare
      from (select t, i from jsonb_array_elements(threads) with ordinality as x(t, i)
             where coalesce(t -> 'model' ->> 'id', '') in ('', '0', 'false') and coalesce(t -> 'photo' ->> 'id', '') in ('', '0', 'false')
               and coalesce(t -> 'challenge' ->> 'id', '') in ('', '0', 'false')
               and (t ->> 'id') ~ '^[0-9]{1,15}$' and (t ->> 'id')::bigint > 0
             order by i limit 60) y;
    if bare is not null then
        asks := public.talk_asks_of(bare);
        reads := reads || json_build_object('rpc', 'talk_asks_of', 'args', json_build_object('thread_ids', bare), 'answer', asks);
        select array_agg(x.model order by x.first) into asked_models
          from (select a -> 'ask' ->> 'model' as model, min(i) as first
                  from jsonb_array_elements(case when jsonb_typeof(asks) = 'array' then asks else '[]'::jsonb end) with ordinality as t(a, i)
                 where (a -> 'ask' ->> 'model') ~ '^[A-Za-z0-9]{10}$' group by 1 order by 2 limit 40) x;
        if asked_models is not null then
            select coalesce(json_agg(t), '[]'::json) into answer
              from (select m.id, m.has_image, m.has_thumb, m.updated_at from public.shared_models m
                     where m.id = any (asked_models) and m.published is true and m.barred is false) t;
            reads := reads || json_build_object('get', 'shared_models?id=in.(' || array_to_string(asked_models, ',')
                || ')&published=is.true&barred=is.false&select=id,has_image,has_thumb,updated_at', 'answer', answer);
        end if;
    end if;

    -- The faces of everybody these name (api/_faces.js facesOf).
    select array_agg(distinct h) into handles
      from (select jsonb_path_query(to_jsonb(e -> 'answer'), 'lax $.**.handle') #>> '{}' as h from unnest(reads) e) x
     where h ~ '^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$';
    if handles is not null then
        select coalesce(json_agg(t), '[]'::json) into answer from public.avatars_of(handles) t;
        reads := reads || json_build_object('rpc', 'avatars_of', 'args', json_build_object('handles', handles), 'answer', answer,
            'subset', json_build_object('arg', 'handles', 'row', 'handle'));
    end if;
    return array_to_json(reads);
end;
$$;

revoke all on function public.page_talk_list(text, integer, boolean) from public, anon, authenticated;
grant execute on function public.page_talk_list(text, integer, boolean) to service_role;

-- A person's page (/u/<handle>, its Models tab, ?page=N), its reads in one
-- call (api/people.js profilePage): who they are and whether they may be
-- shown, their models, what their page says, their builds' photos and those
-- models' names, follows, what they designed, won and earned, what they chose
-- to show (links, banner, pins, likes, sets), the week's pick's note, their
-- lists' sets, what their models and pins won, and the faces. The sets they
-- show and another tab's cards are asked as before.
create or replace function public.page_profile(p_handle text, p_page integer default 1, p_tests boolean default false)
returns json
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
    reads json[] := '{}';
    tests boolean := coalesce(p_tests, false);
    person json;
    who uuid;
    may boolean;
    rows_now jsonb;
    photos json;
    built_models text[];
    shows json;
    pins text[];
    banner text;
    wanted text[];
    shown jsonb;
    pinned text[];
    one_pin text;
    about jsonb;
    lists text[];
    model_ids text[];
    choice json;
    handles text[];
    answer json;
    id_pattern constant text := '^[A-Za-z0-9]{10}$';
begin
    if p_handle is null or p_handle !~ '^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$' then
        return '[]'::json;
    end if;
    -- Who they are, and whether they may be shown (api/people.js personOf).
    select coalesce(json_agg(t), '[]'::json) into person
      from (select p.account, p.handle, p.name, p.bio, p.created_at from public.people p where p.handle = p_handle) t;
    reads := reads || json_build_object('get', 'people?handle=eq.' || p_handle || '&select=account,handle,name,bio,created_at',
        'answer', person);
    if json_array_length(person) = 0 then
        return array_to_json(reads);
    end if;
    who := (person -> 0 ->> 'account')::uuid;
    may := public.shown_publicly(who);
    reads := reads || json_build_object('rpc', 'shown_publicly', 'args', json_build_object('account', who), 'answer', to_json(may));
    if may is not true then
        return array_to_json(reads);
    end if;

    -- Their models, a page of the Models tab (api/people.js models).
    select coalesce(jsonb_agg(r), '[]'::jsonb) into rows_now
      from public.directory_models(jsonb_build_object('owner', who, 'tests', tests, 'sort', 'top', 'size', 25,
            'skip', (greatest(coalesce(p_page, 1), 1) - 1) * 24)) r;
    reads := reads || json_build_object('rpc', 'directory_models', 'args', json_build_object('query', json_build_object('owner', who,
        'tests', tests, 'sort', 'top', 'size', 25, 'skip', (greatest(coalesce(p_page, 1), 1) - 1) * 24)), 'answer', rows_now::json);
    -- What their models won (api/_challenges.js withWins): the cards shown.
    select array_agg(x.id order by x.first) into model_ids
      from (select r ->> 'id' as id, min(i) as first from jsonb_array_elements(rows_now) with ordinality as t(r, i)
             where i <= 24 and (r ->> 'id') ~ id_pattern group by 1) x;
    if model_ids is not null then
        reads := reads || json_build_object('rpc', 'challenge_wins', 'args', json_build_object('models', model_ids, 'tests', tests),
            'answer', (select coalesce(json_agg(r), '[]'::json) from public.challenge_wins(models => model_ids, tests => tests) r));
    end if;

    -- What their page says (profile_page), and their lists' sets (api/_mylists.js setCounts).
    about := public.profile_page(wanted => p_handle, tests => tests);
    reads := reads || json_build_object('rpc', 'profile_page', 'args', json_build_object('wanted', p_handle, 'tests', tests),
        'answer', about);
    select array_agg(x.id order by x.i) into lists
      from (select l ->> 'id' as id, i from jsonb_array_elements(case when jsonb_typeof(about -> 'collections') = 'array'
                then about -> 'collections' else '[]'::jsonb end) with ordinality as t(l, i) where (l ->> 'id') ~ id_pattern) x;
    if lists is not null then
        select coalesce(json_agg(t), '[]'::json) into answer
          from (select s.collection from public.collection_sets s where s.collection = any (lists) order by s.collection, s.set_num) t;
        reads := reads || json_build_object('all', 'collection_sets?collection=in.(' || array_to_string(lists, ',')
            || ')&select=collection&order=collection,set_num', 'answer', answer);
    end if;

    -- Their builds' photos, and the models they are of (api/people.js builtBy, api/_builds.js photosWhere).
    select coalesce(json_agg(t), '[]'::json) into photos
      from (select b.id, b.model, b.account, b.words, b.width, b.height, b.at, b.hidden_at
              from public.build_photos b where b.account = who and b.removed_at is null order by b.at desc limit 48) t;
    reads := reads || json_build_object('get', 'build_photos?account=eq.' || who
        || '&removed_at=is.null&select=id,model,account,words,width,height,at,hidden_at&order=at.desc&limit=48', 'answer', photos);
    if exists (select 1 from json_array_elements(photos) e where e ->> 'hidden_at' is null) then
        select coalesce(json_agg(t), '[]'::json) into answer
          from (select p.account, p.handle, p.name from public.people p where p.account = who) t;
        reads := reads || json_build_object('get', 'people?account=in.(' || who || ')&select=account,handle,name', 'answer', answer);
        select array_agg(x.model order by x.first) into built_models
          from (select e ->> 'model' as model, min(i) as first
                  from (select e, i from json_array_elements(photos) with ordinality as t(e, i)
                         where e ->> 'hidden_at' is null order by i limit 24) y group by 1) x;
        select coalesce(json_agg(t), '[]'::json) into answer
          from (select m.id, m.name, m.test from public.shared_models m
                 where m.id = any (built_models) and m.published is true and m.barred is false and m.listed is true) t;
        reads := reads || json_build_object('get', 'shared_models?id=in.(' || array_to_string(built_models, ',')
            || ')&published=is.true&barred=is.false&listed=is.true&select=id,name,test', 'answer', answer);
    end if;

    -- Follows, what they designed, won and earned, and the week's pick's note.
    reads := reads || json_build_object('rpc', 'follow_state', 'args', json_build_object('asker', null, 'wanted', p_handle),
        'answer', public.follow_state(null, p_handle));
    reads := reads || json_build_object('rpc', 'follow_list', 'args', json_build_object('wanted', p_handle),
        'answer', public.follow_list(p_handle));
    reads := reads || json_build_object('rpc', 'designer_page', 'args', json_build_object('wanted', p_handle, 'tests', tests),
        'answer', public.designer_page(p_handle, tests));
    reads := reads || json_build_object('rpc', 'challenge_wins', 'args', json_build_object('owner', who, 'tests', tests),
        'answer', (select coalesce(json_agg(r), '[]'::json) from public.challenge_wins(owner => who, tests => tests) r));
    reads := reads || json_build_object('rpc', 'achievement_levels', 'args', json_build_object('account', who, 'tests', tests),
        'answer', public.achievement_levels(who, tests));
    select coalesce(json_agg(t), '[]'::json) into answer from (select f.no from public.founders f where f.account = who) t;
    reads := reads || json_build_object('get', 'founders?account=eq.' || who || '&select=no', 'answer', answer);
    reads := reads || json_build_object('rpc', 'gallery_pick_note_now', 'args', '{}'::json, 'answer', public.gallery_pick_note_now());

    -- Whether they show what they liked, and how many (api/_avatars.js likesChoiceOf, likesCount).
    select coalesce(json_agg(t), '[]'::json) into choice
      from (select c.shows_likes from public.profile_choices c where c.account = who) t;
    reads := reads || json_build_object('get', 'profile_choices?account=eq.' || who || '&select=shows_likes', 'answer', choice);
    if (choice -> 0 ->> 'shows_likes') = 'true' then
        reads := reads || json_build_object('rpc', 'profile_likes_count', 'args', json_build_object('whose', who, 'tests', tests),
            'answer', to_json(public.profile_likes_count(who, tests)));
    end if;

    -- What they chose to show: links, banner and pins, and whether their sets
    -- (api/people.js showsOf, showcaseOf, ownShown; api/_mylists.js ownedShown).
    select coalesce(json_agg(t), '[]'::json) into answer
      from (select s.owned from public.profile_shows s where s.account = who) t;
    reads := reads || json_build_object('get', 'profile_shows?account=eq.' || who || '&select=owned', 'answer', answer);
    select coalesce(json_agg(t), '[]'::json) into shows
      from (select s.links, s.banner, s.pins from public.profile_shows s where s.account = who) t;
    reads := reads || json_build_object('get', 'profile_shows?account=eq.' || who || '&select=links,banner,pins', 'answer', shows);
    select array_agg(x.pin order by x.i) into pins
      from (select p #>> '{}' as pin, i from json_array_elements(case when json_typeof(shows -> 0 -> 'pins') = 'array'
                then shows -> 0 -> 'pins' else '[]'::json end) with ordinality as t(p, i)) x where x.pin ~ id_pattern;
    banner := case when coalesce(shows -> 0 ->> 'banner', '') ~ id_pattern then shows -> 0 ->> 'banner' end;
    select array_agg(x.id order by x.first) into wanted
      from (select u.id, min(u.i) as first from unnest(coalesce(pins, '{}') || case when banner is null then '{}'::text[] else array[banner] end)
                with ordinality as u(id, i) group by 1) x;
    if wanted is not null then
        select coalesce(jsonb_agg(t), '[]'::jsonb) into shown
          from (select m.id, m.has_image, m.test from public.shared_models m
                 where m.id = any (wanted) and m.owner = who and m.published is true and m.listed is true and m.barred is false
                   and m.author is not null) t;
        reads := reads || json_build_object('get', 'shared_models?id=in.(' || array_to_string(wanted, ',') || ')&owner=eq.' || who
            || '&published=is.true&listed=is.true&barred=is.false&author=not.is.null&select=id,has_image,test', 'answer', shown::json);
        select array_agg(p order by i) into pinned
          from unnest(coalesce(pins, '{}')) with ordinality as u(p, i)
         where exists (select 1 from jsonb_array_elements(shown) s where s ->> 'id' = p and (tests or (s ->> 'test') is distinct from 'true'));
        if pinned is not null then
            foreach one_pin in array pinned loop
                reads := reads || json_build_object('rpc', 'directory_model', 'args', json_build_object('model_id', one_pin),
                    'answer', public.directory_model(one_pin));
            end loop;
            select array_agg(x.id order by x.first) into model_ids
              from (select u.id, min(u.i) as first from unnest(pinned) with ordinality as u(id, i)
                     where exists (select 1 from public.directory_model(u.id) d where d ->> 'id' = u.id) group by 1) x;
            if model_ids is not null then
                reads := reads || json_build_object('rpc', 'challenge_wins', 'args', json_build_object('models', model_ids, 'tests', tests),
                    'answer', (select coalesce(json_agg(r), '[]'::json) from public.challenge_wins(models => model_ids, tests => tests) r));
            end if;
        end if;
    end if;

    -- The faces of everybody these name (api/_faces.js facesOf).
    select array_agg(distinct h) into handles
      from (select jsonb_path_query(to_jsonb(e -> 'answer'), 'lax $.**.handle') #>> '{}' as h from unnest(reads) e) x
     where h ~ '^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$';
    if handles is not null then
        select coalesce(json_agg(t), '[]'::json) into answer from public.avatars_of(handles) t;
        reads := reads || json_build_object('rpc', 'avatars_of', 'args', json_build_object('handles', handles), 'answer', answer,
            'subset', json_build_object('arg', 'handles', 'row', 'handle'));
    end if;
    return array_to_json(reads);
end;
$$;

revoke all on function public.page_profile(text, integer, boolean) from public, anon, authenticated;
grant execute on function public.page_profile(text, integer, boolean) to service_role;

-- A public list's page (/c/<id>, ?page=N), its reads in one call
-- (api/people.js listPage; api/_mylists.js listShown, itemsOf; api/_lists.js
-- coversOf, listFollowsOf): the list, whether its owner is out of the
-- gallery, whose it is, what is in it and the page's cards, its cover's
-- pictures, its follows, and the faces. One opened by its link is read as
-- before.
create or replace function public.page_list(p_list text, p_page integer default 1, p_tests boolean default false)
returns json
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
    reads json[] := '{}';
    tests boolean := coalesce(p_tests, false);
    list json;
    owner_id uuid;
    barred json;
    items jsonb;
    shown_models text[];
    cover_models text[];
    handles text[];
    answer json;
    id_pattern constant text := '^[A-Za-z0-9]{10}$';
begin
    if p_list is null or p_list !~ id_pattern then
        return '[]'::json;
    end if;
    select coalesce(json_agg(t), '[]'::json) into list
      from (select c.id, c.owner, c.name, c.description, c.public, c.kind, c.sort, c.cover, c.taken_down_at, c.updated_at
              from public.model_collections c where c.id = p_list) t;
    reads := reads || json_build_object('get', 'model_collections?id=eq.' || p_list
        || '&select=id,owner,name,description,public,kind,sort,cover,taken_down_at,updated_at', 'answer', list);
    if json_array_length(list) = 0 or (list -> 0 ->> 'public') is distinct from 'true' then
        return array_to_json(reads);
    end if;
    owner_id := (list -> 0 ->> 'owner')::uuid;
    select coalesce(json_agg(t), '[]'::json) into barred
      from (select b.account from public.barred_accounts b where b.account = owner_id) t;
    reads := reads || json_build_object('get', 'barred_accounts?account=eq.' || owner_id || '&select=account', 'answer', barred);
    if json_array_length(barred) > 0 then
        return array_to_json(reads);
    end if;
    select coalesce(json_agg(t), '[]'::json) into answer
      from (select p.handle, p.name from public.people p where p.account = owner_id) t;
    reads := reads || json_build_object('get', 'people?account=eq.' || owner_id || '&select=handle,name', 'answer', answer);

    -- What is in it, and the page's cards (itemsOf): its models of the page.
    items := public.list_items(p_list, false, tests);
    reads := reads || json_build_object('rpc', 'list_items', 'args', json_build_object('list', p_list, 'private', false, 'tests', tests),
        'answer', items);
    select array_agg(e ->> 'key' order by i) into shown_models
      from jsonb_array_elements(case when jsonb_typeof(items) = 'array' then items else '[]'::jsonb end) with ordinality as t(e, i)
     where i > (greatest(coalesce(p_page, 1), 1) - 1) * 24 and i <= greatest(coalesce(p_page, 1), 1) * 24
       and e ->> 'kind' = 'model' and (e ->> 'key') ~ id_pattern;
    if shown_models is not null then
        reads := reads || json_build_object('rpc', 'list_model_cards', 'args', json_build_object('list', p_list, 'models', shown_models,
            'private', false, 'tests', tests),
            'answer', (select coalesce(json_agg(r), '[]'::json) from public.list_model_cards(p_list, shown_models, false, tests) r));
    end if;
    -- Its cover's pictures (coversOf): the first twelve put in, its models as the gallery shows them.
    select array_agg(x.id order by x.first) into cover_models
      from (select e ->> 'key' as id, min(i) as first
              from jsonb_array_elements(case when jsonb_typeof(items) = 'array' then items else '[]'::jsonb end) with ordinality as t(e, i)
             where i <= 12 and e ->> 'kind' = 'model' and (e ->> 'key') ~ id_pattern group by 1) x;
    if cover_models is not null then
        select coalesce(json_agg(t), '[]'::json) into answer
          from (select m.id, m.has_image, m.has_thumb, m.updated_at, m.test from public.shared_models m
                 where m.id = any (cover_models) and m.published is true and m.listed is true and m.barred is false) t;
        reads := reads || json_build_object('get', 'shared_models?id=in.(' || array_to_string(cover_models, ',')
            || ')&published=is.true&listed=is.true&barred=is.false&select=id,has_image,has_thumb,updated_at,test', 'answer', answer);
    end if;
    -- Its follows.
    reads := reads || json_build_object('rpc', 'list_follow_state', 'args', json_build_object('asker', null, 'list', p_list),
        'answer', public.list_follow_state(null, p_list));

    -- The faces of everybody these name (api/_faces.js facesOf).
    select array_agg(distinct h) into handles
      from (select jsonb_path_query(to_jsonb(e -> 'answer'), 'lax $.**.handle') #>> '{}' as h from unnest(reads) e) x
     where h ~ '^[a-z0-9][a-z0-9-]{1,22}[a-z0-9]$';
    if handles is not null then
        select coalesce(json_agg(t), '[]'::json) into answer from public.avatars_of(handles) t;
        reads := reads || json_build_object('rpc', 'avatars_of', 'args', json_build_object('handles', handles), 'answer', answer,
            'subset', json_build_object('arg', 'handles', 'row', 'handle'));
    end if;
    return array_to_json(reads);
end;
$$;

revoke all on function public.page_list(text, integer, boolean) from public, anon, authenticated;
grant execute on function public.page_list(text, integer, boolean) to service_role;
