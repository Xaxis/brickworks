-- A model page's foot read in one pass (pagecost, 2026-12-22): page_model as
-- supabase/page_draws.sql made it, with the rows the page ends with (their
-- other models, and those like it by its kind and its first three tags) worked
-- out in one query instead of four or five calls of gallery_models.
--
-- After page_draws.sql a model's draw was one call, but 75-90% of that call's
-- database time was those gallery_models calls (60-67 ms of ~80 for each of
-- the five real models in the sitemap's pages; pagedraw parts_time.out, and
-- bench/results/pagecost-2026-12-22). gallery_models is a SQL function, so
-- Postgres plans its one large query again at every call: 5.3 ms, more than it
-- runs for one tag. And each call scored the gallery and made its cards
-- again, so the owner's models, which are also its kind's, had their cards made
-- twice or three times. No index helps: 545 models, all in memory.
--
-- Here the plan is kept by page_model (plpgsql keeps its queries' plans for
-- the connection), the gallery is scored once and each card is made once,
-- by the same functions (gallery_score, model_tested, directory_card) and in
-- gallery_models' order. The reads still name the gallery_models calls they
-- stand for, each with the answer gallery_models gives: the page and the
-- server's code are unchanged. The gallery's own Top, asked when neither row
-- has three, still calls gallery_models (rare, and any order of size).
--
-- Its rules are gallery_models' for these asks (sort top, all time, listed,
-- not private, no words or filters): if gallery_models' rules change, this
-- must change with it. tools/page_foot_compare.mjs asks both for every listed
-- model and says whether each answer is the same, byte for byte.
--
-- Replaces page_model only; everything outside its foot is production's body
-- (pg_get_functiondef, 12-22 15:50Z, the same as page_draws.sql's).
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
    want_by boolean;
    kind_asked text;
    foot jsonb;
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
        want_by := coalesce(page -> 'by', 'null'::jsonb) not in ('null'::jsonb, 'false'::jsonb, '""'::jsonb, '0'::jsonb);
        kind_asked := nullif(page ->> 'kind', '');
        -- Every row of it in one pass over the gallery (pagecost, 2026-12-22):
        -- what gallery_models answers for Top by its owner (7), its kind (24)
        -- and each tag (12), the same cards in the same order, and the reads
        -- say so as before. Asked one by one, the five calls were 75-90% of a
        -- draw's database time (60-67 ms of ~80): gallery_models, a SQL
        -- function, is planned again at every call (5.3 ms each, more than it
        -- runs for a tag), and each call scored the gallery and made its cards
        -- again, the same model's card up to five times. Here the plan is kept
        -- by this function's session, the gallery is scored once and each card
        -- made once (11-17 ms). Its rules are gallery_models' for these asks:
        -- sort top, no days, not private, no words, filters, pool or following
        -- (tools/page_foot_compare.mjs checks the two answer alike).
        with asked as (
            select tests as tests_asked, own_owner as owner_asked, kind_asked as kind_now, tags as tags_asked,
                   want_by as by_asked
        ),
        scored as materialized (
            select m.id, m.owner, m.author, m.kind, m.tags, m.listed_at, m.updated_at,
                   public.gallery_score(coalesce(s.builds, 0), rx.n, public.model_tested(m.id)) as k_top,
                   coalesce(s.builds, 0) as k_top_builds
              from asked a
             cross join public.shared_models m
              left join public.model_stats s on s.model = m.id
              left join lateral (
                  select count(*) as n from public.shared_models r
                   where r.remixed_from = m.id and r.published) rx on true
             where m.published and not m.barred and m.listed and m.wip_at is null
               and not exists (select 1 from public.barred_accounts b where b.account = m.owner)
               and (not m.test or a.tests_asked)
               and ((a.by_asked and m.owner = a.owner_asked and m.author is not null)
                    or m.kind = a.kind_now
                    or m.tags && a.tags_asked)
        ),
        ranked as (
            select 0 as row_of, c.id, row_number() over (order by c.k_top desc nulls last,
                       c.k_top_builds desc nulls last, c.listed_at desc nulls last, c.updated_at desc, c.id desc) as place
              from scored c, asked a
             where a.by_asked and c.owner = a.owner_asked and c.author is not null
            union all
            select 1, c.id, row_number() over (order by c.k_top desc nulls last,
                       c.k_top_builds desc nulls last, c.listed_at desc nulls last, c.updated_at desc, c.id desc)
              from scored c, asked a
             where c.kind = a.kind_now
            union all
            select 1 + t.i::integer, c.id, row_number() over (partition by t.i order by c.k_top desc nulls last,
                       c.k_top_builds desc nulls last, c.listed_at desc nulls last, c.updated_at desc, c.id desc)
              from scored c, asked a, unnest(a.tags_asked) with ordinality as t(tag, i)
             where t.tag = any (c.tags)
        ),
        kept as materialized (
            select r.row_of, r.id, r.place from ranked r
             where r.place <= case r.row_of when 0 then 7 when 1 then 24 else 12 end
        ),
        cards as materialized (
            select m.id, public.directory_card(m) as card
              from public.shared_models m where m.id in (select k.id from kept k)
        )
        select coalesce(jsonb_object_agg(f.row_of, f.cards), '{}'::jsonb) into foot
          from (select k.row_of, jsonb_agg(c.card order by k.place) as cards
                  from kept k join cards c on c.id = k.id group by k.row_of) f;
        by_rows := '[]'::jsonb;
        if want_by then
            by_rows := coalesce(foot -> '0', '[]'::jsonb);
            reads := reads || json_build_object('rpc', 'gallery_models', 'args', json_build_object('query',
                json_build_object('sort', 'top', 'tests', tests, 'owner', own_owner, 'size', 7)), 'answer', by_rows::json);
        end if;
        kin_rows := '[]'::jsonb;
        if kind_asked is not null then
            kin_rows := coalesce(foot -> '1', '[]'::jsonb);
            reads := reads || json_build_object('rpc', 'gallery_models', 'args', json_build_object('query',
                json_build_object('sort', 'top', 'tests', tests, 'kind', kind_asked, 'size', 24)), 'answer', kin_rows::json);
        end if;
        for tag_at in 1 .. coalesce(cardinality(tags), 0) loop
            rows_now := coalesce(foot -> (1 + tag_at)::text, '[]'::jsonb);
            reads := reads || json_build_object('rpc', 'gallery_models', 'args', json_build_object('query',
                json_build_object('sort', 'top', 'tests', tests, 'tag', tags[tag_at], 'size', 12)), 'answer', rows_now::json);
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
