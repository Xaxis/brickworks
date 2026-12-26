-- Run after supabase/challenge_january.sql in apply_sql.mjs's rolled-back dry run: January's row as the file
-- leaves it (its rule, its brief's first words, which languages it has words in), and that it is the only row
-- the file touched (every other challenge's brief and rule as they were is not checked here: the update names
-- one id).
select id, title, starts_on, ends_on, most_parts, left(brief, 60) as brief, (select array_agg(k order by k)
  from jsonb_object_keys(coalesce(words, '{}'::jsonb)) k) as languages
  from public.challenges where id = 110;
