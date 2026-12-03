-- Hold the gallery's daily featured slot empty from 2026-12-01 to 2026-12-07 (showcase2, 2026-11-30).
--
-- The owner (11-30): the builds the house shares must not suck. The lead: a build passed only as LISTED is never
-- featured. The daily cron (api/_featured.js runFeatures, 00:07 UTC) features one of every listed model, and the
-- two just listed (Honeystone Cottage dKrX9X33QV, the tractor 57f5AAf5ax) are LISTED only: new and Tested, they
-- would top it. Until gatefix's refusal is live, each day's slot is kept here with a model out of the gallery
-- (wSoUzq5qXL, the Harbour Chip Shop, unlisted on 11-30), as 11-30's is: the cron finds the day kept and changes
-- nothing, and the shelf, which shows only what is in the gallery, shows no featured model, as it does today.
--
-- gallery_feature_keep refuses a model out of the gallery ('not_in_gallery') and the API's key has no grant on the
-- table, so the rows go in here. Rows only: nothing is made, changed or dropped. A day already kept is left as it is.
--
-- Undo (each row says it is this hold):
--   delete from public.gallery_features
--    where slot = 'featured' and day between date '2026-12-01' and date '2026-12-07'
--      and why ->> 'held' = 'showcase2';

insert into public.gallery_features (slot, day, item, why)
select 'featured', d::date, 'wSoUzq5qXL',
       jsonb_build_object('held', 'showcase2', 'reason', 'no LISTED-only build featured before gatefix')
  from generate_series(date '2026-12-01', date '2026-12-07', interval '1 day') as d
    on conflict on constraint gallery_features_pkey do nothing;

-- The week's pick of 2026-12-07 likewise: that Monday's run picks a week from the past seven days' listings, which
-- are these two. Held with this week's own pick (rtqf6Xtpb4, unlisted on 11-30).
-- Undo: delete from public.gallery_features where slot = 'pick' and day = date '2026-12-07' and why ->> 'held' = 'showcase2';
insert into public.gallery_features (slot, day, item, why)
values ('pick', date '2026-12-07', 'rtqf6Xtpb4',
        jsonb_build_object('held', 'showcase2', 'reason', 'no LISTED-only build picked before gatefix'))
    on conflict on constraint gallery_features_pkey do nothing;
