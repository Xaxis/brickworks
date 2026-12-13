-- The owner's note on this week's pick (oneroom, 2026-12-13; community1's
-- item 4, "the Friday pick with a note"): recognition by a person, with a
-- reason, is what works with one entrant (barnstars, Staff Picks). The
-- owner chooses a pick as before (discovery.sql gallery_choose_pick, from
-- /admin › Challenges or › Gallery) and writes two sentences why; the note
-- shows on the pick's card (the gallery's front, the home's feed), on the
-- model's page and on its maker's profile while the pick is open, and the
-- maker is told (an announcement to them, api/admin.js pick). A pick with
-- no note is the rule's, as before.
--
-- Additive: one table and three functions, none of which existed. Nothing
-- here replaces a function another file made. Applied with
-- tools/apply_sql.mjs; run twice, it changes nothing.
--
--   gallery_pick_notes          a choice's note: one per choice, kept with it
--   gallery_pick_note_set       the owner's note on choice [p_pick] written
--   gallery_pick_note_now       the open choice with a note, newest first, or null
--   gallery_pick_note_of        [p_model]'s note while its choice is open, or null

create table if not exists public.gallery_pick_notes (
    pick        bigint primary key references public.gallery_picks (id) on delete cascade,
    note        text not null check (char_length(note) between 1 and 400),
    written_at  timestamptz not null default now()
);
alter table public.gallery_pick_notes enable row level security;
revoke all on public.gallery_pick_notes from public, anon, authenticated, service_role;

-- Choice [p_pick]'s note set to [p_note] (1 to 400 characters, written
-- again over an older one): {pick, note, written_at}, or null when there is
-- no such choice.
create or replace function public.gallery_pick_note_set(p_pick bigint, p_note text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    kept public.gallery_pick_notes;
begin
    if p_note is null or char_length(btrim(p_note)) < 1 or char_length(btrim(p_note)) > 400 then
        raise exception 'brickworks: a pick''s note is 1 to 400 characters' using errcode = '22023';
    end if;
    if not exists (select 1 from public.gallery_picks p where p.id = p_pick) then
        return null;
    end if;
    insert into public.gallery_pick_notes (pick, note) values (p_pick, btrim(p_note))
    on conflict (pick) do update set note = excluded.note, written_at = now()
    returning * into kept;
    return jsonb_build_object('pick', kept.pick, 'note', kept.note, 'written_at', kept.written_at);
end;
$$;

-- The open choice that has a note, the newest first: {pick, model, name,
-- note, chosen_at, until, owner}, or null. Open as gallery_pick reads it:
-- not ended, begun, not yet over. Its maker's profile names it.
create or replace function public.gallery_pick_note_now()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
    select jsonb_build_object('pick', p.id, 'model', p.model, 'name', m.name, 'note', n.note, 'chosen_at', p.chosen_at,
                              'until', p.until, 'owner', m.owner)
      from public.gallery_picks p
      join public.gallery_pick_notes n on n.pick = p.id
      join public.shared_models m on m.id = p.model
     where p.ended_at is null and p.chosen_at <= now() and p.until > now()
     order by p.chosen_at desc, p.id desc
     limit 1
$$;

-- Model [p_model]'s note while a choice of it with one is open: {pick,
-- note, until}, or null. What its page says.
create or replace function public.gallery_pick_note_of(p_model text)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
    select jsonb_build_object('pick', p.id, 'note', n.note, 'until', p.until)
      from public.gallery_picks p
      join public.gallery_pick_notes n on n.pick = p.id
     where p.model = p_model and p.ended_at is null and p.chosen_at <= now() and p.until > now()
     order by p.chosen_at desc, p.id desc
     limit 1
$$;

revoke all on function public.gallery_pick_note_set(bigint, text) from public, anon, authenticated;
revoke all on function public.gallery_pick_note_now() from public, anon, authenticated;
revoke all on function public.gallery_pick_note_of(text) from public, anon, authenticated;
grant execute on function public.gallery_pick_note_set(bigint, text) to service_role;
grant execute on function public.gallery_pick_note_now() to service_role;
grant execute on function public.gallery_pick_note_of(text) to service_role;
