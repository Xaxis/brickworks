# Challenges and quick builds: why nobody enters, and the next eight weeks

Written 2026-12-25 by challengecycle, after [APP_UX16.md](APP_UX16.md)'s F6
and F7 and units 7 (weekplan) and 8 (featuredtell). The owner asked on 25
December: "cycle and make new challenges, think critically, layer this in to
all your gamification work and perfect ui/ux".

The words and templates live in `api/_prompt_plan.js`. They are set live by
`tools/challenges/plan_set.py` (run `--dry-run` first). January's It moves
stays as the owner set it; one sentence for a first model waits on the
owner's yes on the Launch board. The Launch board also shows a line when either
calendar is about to run out.

## Why nobody enters today

This is read from the live pages (curl, 2026-12-25) and from the code at
`cae268608`, as a newcomer meets them.

- **The week is gone.** The last quick build, What's in the box, ended on 20
  December. The four weeks the house wrote were set one at a time, and then
  nothing came after them. So the home's week card is not drawn
  (`weekRowHtml` returns ""). Welcome back says "No quick build this week".
  The first build's last card leaves out "This week: … · Start". The live
  `/api/share?op=shelves` says `prompt_now: null`.
- **The month asks for five things before an entry:**
  1. an account, signed in by emailed code;
  2. a model shared with Show it in the gallery ticked;
  3. your name on that model;
  4. the one question every account answers first;
  5. on the challenge page, the model chosen and then "How did you build
     it?".

  If you have no model yet, the page says "You have no model in the gallery
  with your name on it yet. Build one in the app, share it with Show it in
  the gallery ticked, then enter it here."
- **The month's themes are big, and nothing is there to start from.**
  Winter village, Microscale and Haunted house are open briefs on an empty
  plate. January's told brief, "Build it to move with hinges, turntables,
  pins and axles, and show it moving with Play", asks for three skills a
  newcomer does not have yet.
- **Nobody is there.** No person has ever entered a quick build or a monthly
  challenge (APP_UX16, `q3_outcomes.sql`). The past challenges list
  Microscale and Haunted house with 0 entries. An empty room tells the next
  visitor not to bother.

## What makes a first entry likely

- **Small enough to finish in one sitting.** Each week is 10 to 20 minutes on
  a small plate, from a 2×4 sill to an 8×8. A newcomer who has just built the
  guide's house can do it.
- **Something already on the plate.** Every template has its first parts
  laid: a chimney, a chassis on four wheels, a mat and a bowl, a plate and a
  cup, a lighthouse's first ring, a road, a flowerpot, a landing pad. Start
  opens a copy, so nobody begins at an empty plate. Roblox's guide: players
  "don't like to read instructions", and showing beats describing
  [roblox-onboarding].
- **One act to enter, as now.** Publishing the copy with the gallery ticked
  enters it. Nothing else is asked. This is kept.
- **Rewards that are real.**
  - Your model is on the week's page at once.
  - It goes into the week's stack when the week ends.
  - Two weeks in a row reach the Streak honour (`prompt_streak`).
  - The first 100 people to make anything public are founding builders, and
    an entry counts (`claimFounder(…, "entry")`).
  - A featured model's maker is told (featuredtell).

  No points, no number that is not counted, no countdown other than the
  week's real last day. The FTC names fake countdowns a dark pattern
  [ftc-dark]. Duolingo warns that fear of losing a streak can stop people
  starting [duo-streak]. So the Streak is only ever reached, never lost
  aloud.
- **A steady supply.** LEGO Life's challenges are its hook, and "kids who
  aren't obsessed might run out of reasons to log in" when they thin
  [csm-lego-life]. Ours ran out once. Now eight weeks are written ahead, and
  the Launch board says so 7 days before they run out.

## How it touches the rest of onboarding

- **The first build's next build.** The guide's last card says "This week:
  … · Start" whenever a week is open (`src/ui/first_build.gd`). From 28
  December it always is. Until nextbuild's line of guided builds lands, the
  week's template is the second build. It is small, it has a start, and it
  teaches one thing the house did not: building on what is there.
- **Welcome back's one next thing.** Its This week row comes back on its own
  once a week is open. returnnext can make that row the one next thing for a
  builder with no model in progress.
- **The village.** The guide's house goes in the village, and the week's
  build goes in the gallery. Either one makes a founding builder.
- **Being featured.** An entry in the gallery can be the day's featured model
  or the week's pick. featuredtell tells its maker, so a newcomer's first
  public model has a real way to be noticed.
- **The month.** Week 2, Wheels, is a chassis on four wheels. A car built on
  it rolls, so it can also be entered in January's It moves, whose own brief
  names "a car whose wheels turn". Each challenge keys its entries by
  (challenge, model), so one model can be in both. The two pages link each
  other in plain words, under the brief: Wheels says "A car whose wheels turn
  is an entry to It moves: once yours is in the gallery, enter it there
  too", and It moves says "A car whose wheels turn is an entry. To start on
  four wheels, build Wheels, the quick build of 4 to 10 January". Each is in
  German, French and Spanish too, and each shows only while both are set as
  the plan says and neither has ended. That makes the week a newcomer's way
  into the month.

## The eight weeks, from Monday 28 December 2026

| week | title | plate | already on it | why this one |
|---|---|---|---|---|
| 28 Dec to 3 Jan | Rooftop at midnight | 6×6 dark bluish grey | a chimney (two dark red 1×2 bricks, a tile) | New Year's Eve; a scene, not an object |
| 4 to 10 Jan | Wheels | 2×6 red chassis | two 4600 wheel plates, four wheels and tyres, placed as LDraw's `car.ldr` places them | a vehicle; it doubles as an entry to It moves |
| 11 to 17 Jan | Pets | 4×4 tan | a mat (2×2 tile) and a bowl (1×1 round plate) | a creature: round plates for eyes and noses |
| 18 to 24 Jan | Breakfast | 4×6 reddish brown | a plate (2×2 round tile) and a cup (1×1 round brick) | still life; teaches tiles for a smooth top |
| 25 to 31 Jan | Lighthouse | 4×4 blue sea | a grey rock, two stones, the first white ring | tall and narrow: up to 15 bricks |
| 1 to 7 Feb | Tiny town | 6×6 green | the main road (1×6 tile) | microscale: a 1×1 brick is a house |
| 8 to 14 Feb | Flowers for someone | 2×4 white sill | one dark orange pot (2×2 round brick) | the week of 14 February, said without a date: a gift |
| 15 to 21 Feb | Landing site | 8×8 dark orange | a landing pad (four 2×2 tiles) | space; the biggest plate, last |

- Every subject is different, and the plates run from 2×4 to 8×8. Each one
  can be finished in 10 to 20 minutes.
- There is no licensed theme, character or set.
- Each brief is in German (du), French (vous) and Spanish (tú), as
  `supabase/challenge_words.sql` writes them.
- There are no house entries. An example goes up only once it passes the
  showcase gate (`docs/showcase/BAR.md`), so each week starts with its
  template and nothing it does not have.
- `node tools/prompts_check.mjs OUT` lays each template as the hourly run
  lays it. It checks every part against the catalogue and that each part
  sits on the plate or on a part below. It draws each template's picture.

## January: It moves, as the owner set it

January already has a monthly challenge. The owner's year of themes set It
moves (challenge 110), and it has been told since 1 December. The plan
keeps it exactly as it is: its title, days and brief, and no rule. A part
cap would shut out the experts its brief invites. Its two groups are every
challenge's: Built by hand and Built with the assistant, judged apart, in
one round where people vote until it ends. `plan_set.py` holds it, with
nothing to change.

The way in for a newcomer comes from the week's side: Wheels and the two
pages' links, above. One sentence would help on its own page too, so it is
proposed to the owner on the Launch board (`it_moves_first_model`), not
written:

- **the sentence:** "A first model counts too: a car whose wheels turn is an
  entry."
- **what it changes:** challenge 110's brief gains that sentence at its end.
  Its title, days, rules and groups stay as they are.
- **its brief would read:** "A crane that lifts, a drawbridge that drops, a
  car whose wheels turn. Build it to move with hinges, turntables, pins and
  axles, and show it moving with Play. A first model counts too: a car whose
  wheels turn is an entry."

On Add the lead adds the sentence; on Keep, or once January has ended, the
board parks it. Nothing writes to challenge 110 by itself.

## The month's way in (challengedoor, 27 December)

Counted read-only for the 14 days to 27 December: 276 views of the home, 3
of /challenge, 0 presses of the month card's Enter (ever), 0 entries to any
month in October, November or December. The card a stranger met was a grey
box: "Build one in the studio and enter it: entries show here."
`bench/results/challengedoor-2026-12-27/FINDINGS.txt` walks every way in and
counts it: 12 or more taps and 4 things asked from the home card, and a
person with no model sent to an empty plate.

- **No empty box.** A month with no entries shows, where its entries would
  be, in this order of what there is (`web/card.js` `challengeDoor`): the
  month's own cover (`cover`, the owner's choice in /admin); else the week
  open now whose plan runs beside it (Wheels beside It moves), its template's
  picture marked *A start* with *Start with Wheels*; else the open week's
  template as the home's week card finds it (Rooftop at midnight's chimney
  beside Winter village); else the plain empty state. The same on the home's
  card (`challengePostHtml`), on /challenge's empty entries and in its Enter
  dialog for a person with no model. Start opens the copy in the studio in
  the page's language, as a crawler-safe studio link (`studioAttrs`). Enter
  stays, secondary. No count, entry or countdown is made up.
- **One tap where the model is.** A finished publish in the gallery, while a
  month takes entries and the model keeps its rules, is answered with the
  month (`api/share.js` `month`, `api/_challenges.js` `monthOffer`, asked
  beside the founder's claim and the mail, never after them), and Share
  offers it right under what Publish said: *Enter It moves*, with a line
  saying first what the press does (*Enters it as published, with your name
  on it: Ada*), the group asked beside it where the assistant is on. A copy
  of a week's template is offered it too: one model can be in both. The one
  press enters the link exactly as published. When it cannot (no name on
  it, out of the gallery, changed since it was published) it takes nothing
  back and sends nothing: it opens More options and says what entering
  needs, and only the next press, *Publish and enter*, lists it with the
  name, publishes it again as it is now and enters it. Its entry is
  `POST ?op=enter` with the offered month's number: if the month turned over
  between the offer and the press (31 December to 1 January), it is refused
  (`moved`) before anything is written, read from `challenge_for_model`;
  nothing is ever taken back after, since `challenge_withdraw` empties the
  model's entries in every open challenge, the week's too. A turn-over in
  the instant between that read and the entry is kept and said by its
  title. On the
  model's own page, Enter enters at once when the month has no rules, in
  the group its own record says (`made`, from `challenge_entry`), never by
  the browser's Assistant switch.
- **Somebody else's model never enters.** A model credited to its LDraw
  Library modeller (`modelled_by`) is never offered, and `op=enter` refuses
  it (`modelled`) before anything is written.
- **No start once entries close.** A month in rounds whose judges are
  choosing, or whose fan vote is open, shows no Start (`challengeEntering`).
- **What it earned, as counted.** The entry's answer carries the founding
  builder's number only when this entry gave it (`founder`):
  `supabase/founder_claim_said.sql`'s claim says which call inserted the row,
  so two entries at once never both say it; before that file is applied,
  only when the founders read found none, and nothing when it failed. Both
  places say *You are founding builder no. N.* An entry featured or picked in the gallery is told in the
  bell as any model is (featuredtell); the Streak is the weeks', reached by
  a week's entry.
- **Counted presses:** `challenge_start`, `challenge_start_picture`,
  `challenge_cover` (the home card), `challenge_page_start`,
  `challenge_page_start_picture`, `challenge_page_enter`,
  `challenge_dialog_start`, `challenge_dialog_studio` (/challenge),
  `model_enter_month`, `model_enter_ask` (a model's page), and the studio's
  `share_month_enter`, `share_month_way`.

Proof: `tools/web/challengedoor_flow.mjs` (local only, through
`challengedoor_run.sh`), `tests/test_challenge_door.py`,
`tests/test_challenge_door_api.py`.

## What would change the plan

Count these the first two weeks the plan runs, with
`bench/results/onboard16-2026-12-25/funnel/q7_house_apart.sql`:

- `week_start` presses (the home's week card has been counted since 23
  December);
- people's entries to a prompt, the house left out;
- people's entries to It moves.

If Start is pressed and nothing is published, the trouble is the publish
step (sign-in, the gallery tick), not the brief. If Start is not pressed,
the trouble is the card and the brief.

## Sources

The quotes below are as APP_UX16 found them with curl on 2026-12-25. Its
Sources section has the full addresses.

- [roblox-onboarding] create.roblox.com, Onboarding techniques: "Players
  generally don't like to read instructions"; "Highlighting something that
  players should look at is more effective than describing it in text".
- [csm-lego-life] Common Sense Media's review of LEGO Life: "kids who aren't
  obsessed might run out of reasons to log in."
- [duo-streak] blog.duolingo.com, How the streak builds habit: "the fear of
  losing a streak could prevent learners from even attempting one".
- [ftc-dark] The FTC's "Bringing Dark Patterns to Light" (2022-09-14):
  countdown timers that fake a limited time.
- LDraw's own `models/car.ldr` (in `vendor/ldraw`): where Wheels' wheels go
  on the 4600's pins.
