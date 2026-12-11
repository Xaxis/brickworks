-- A challenge's title and brief in German, French and Spanish (sitefixA,
-- 2026-12-11; after challenges.sql, challenge_year.sql, challenge_rounds.sql
-- and challenge_prompts.sql).
--
-- sitewalk (12-10): the month's challenge, the site's main monthly call to
-- act, was English mid-page on /de, /fr and /es (the home feed's card, the
-- gallery's strip, /<code>/challenge), because a challenge has one title and
-- one brief. Now it may have its words in each language beside them:
--
--   challenges.words    null, or {"de": {"title", "brief"}, "fr": ..., "es": ...}:
--                       any of the three languages, each with both, a title
--                       of 1 to 80 characters and a brief of 1 to 600, as
--                       title and brief are (challenge_words_ok)
--   challenge_words(ids)
--                       {"<id>": words} for those of [ids] (at most 100)
--                       that have words: what the site's pages read
--                       (api/_challenges.js challengeWords)
--   challenge_words_set(challenge_id, words)
--                       the console's (api/admin.js, /admin's Challenges):
--                       {set: true, words} with words put in place of what
--                       it had, null or {} taking them all out;
--                       {refused: "words"} for words that are not as above,
--                       {refused: "none"} for no such challenge
--
-- A language with no words is said in English, marked lang="en", as every
-- challenge was before this file. The site reads challenge_words and treats
-- its absence (404) as no words at all, so the pages are the same before
-- and after this file until the console gives a challenge its words.
--
-- Additive only: one nullable column, its check, and three new functions.
-- No existing column, row, function or grant is changed. Only the service
-- role reaches the functions, as every challenge function (challenges.sql:
-- the tables themselves are closed even to it).
--
-- At its end, the words of the challenge open on 2026-12-11 and of the next
-- one told, each set only where the row is still the one translated (its id
-- and its title) and has no words yet.

-- ---------------------------------------------------------------------------
-- The words, and what they may be.

alter table public.challenges add column if not exists words jsonb;

-- Whether [words] are a challenge's words in other languages: an object of
-- de, fr and es only (any of them), each an object with a title of 1 to 80
-- characters and a brief of 1 to 600, and nothing else.
create or replace function public.challenge_words_ok(words jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
    select jsonb_typeof(words) = 'object'
        and not exists (
            select 1
            from jsonb_each(words) as one(code, said)
            where one.code not in ('de', 'fr', 'es')
                or jsonb_typeof(one.said) <> 'object'
                or exists (select 1 from jsonb_object_keys(one.said) as k(key) where k.key not in ('title', 'brief'))
                or jsonb_typeof(one.said -> 'title') is distinct from 'string'
                or jsonb_typeof(one.said -> 'brief') is distinct from 'string'
                or char_length(btrim(one.said ->> 'title')) not between 1 and 80
                or char_length(btrim(one.said ->> 'brief')) not between 1 and 600
        )
$$;

do $$
begin
    if not exists (select 1 from pg_constraint where conname = 'challenges_words_check') then
        alter table public.challenges add constraint challenges_words_check
            check (words is null or public.challenge_words_ok(words));
    end if;
end
$$;

-- ---------------------------------------------------------------------------
-- What the pages read.

create or replace function public.challenge_words(ids bigint[])
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
    select coalesce(jsonb_object_agg(c.id::text, c.words), '{}'::jsonb)
    from public.challenges c
    where c.id = any ((coalesce(ids, '{}'::bigint[]))[1:100])
        and c.words is not null
        and c.words <> '{}'::jsonb
$$;

-- ---------------------------------------------------------------------------
-- What the console sets.

create or replace function public.challenge_words_set(challenge_id bigint, words jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
    given jsonb := case when words is null or words = '{}'::jsonb or jsonb_typeof(words) = 'null' then null else words end;
    made jsonb;
begin
    if given is not null and not public.challenge_words_ok(given) then
        return jsonb_build_object('refused', 'words');
    end if;
    -- Each title and brief kept as given but for the space around it.
    if given is not null then
        select jsonb_object_agg(one.code, jsonb_build_object('title', btrim(one.said ->> 'title'),
            'brief', btrim(one.said ->> 'brief')))
        into given
        from jsonb_each(given) as one(code, said);
    end if;
    update public.challenges c set words = given where c.id = challenge_id returning c.words into made;
    if not found then
        return jsonb_build_object('refused', 'none');
    end if;
    return jsonb_build_object('set', true, 'words', made);
end
$$;

revoke all on function public.challenge_words_ok(jsonb) from public, anon, authenticated;
grant execute on function public.challenge_words_ok(jsonb) to service_role;
revoke all on function public.challenge_words(bigint[]) from public, anon, authenticated;
grant execute on function public.challenge_words(bigint[]) to service_role;
revoke all on function public.challenge_words_set(bigint, jsonb) from public, anon, authenticated;
grant execute on function public.challenge_words_set(bigint, jsonb) to service_role;

-- ---------------------------------------------------------------------------
-- The words of the challenge open now and of the next one told.
-- (Pending: their rows as production has them, which this unit may not
-- read; each update below will name its row by id and title and write the
-- new column only while it is null.)
