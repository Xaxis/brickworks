# A newcomer's first build, and what brings them back: round sixteen

Written 2026-12-25 by onboard16 against `pre261` at `beeb7d7e9`, walked on
the web export of `da08366c6` (the onboarding code is the same in both).
[APP_UX15.md](APP_UX15.md) walked an LDraw expert's first 15 minutes;
[APP_UX.md](APP_UX.md) to [APP_UX14.md](APP_UX14.md) are the rounds before
it.

The owner asked on 25 December: "you need more gamified onboarding paths for
new users including building tutorials and incentives, critically examine
and keep building". This round walks a newcomer from the home page, through
the guided first build, to what comes next and what they find when they come
back, on a laptop and on a phone. It reads the funnel from the live database, counts only, maps
every path and reward the code has, and compares them with the best building
and creative apps. It ends in eight units.

## The answer, short

- **The first build is of the right kind, and it loses two in three.** A
  real house in the real studio, the next part glowing, a step that moves on
  when done, a Skip that can be undone: Studio's snail tutorial does the
  same. In 14 days 25 visits started it, 8 finished it, 12 pressed Skip. Its
  own hand works against it: a red striped brick after every part put down,
  three Rotates for one slope (F1).
- **The finish is a small grey line, and every first house is the same
  house.** Nothing marks it, nothing is kept, and the village is the guide's
  eight parts repeated (F2).
- **The best reward needs an emailed code, shown nothing.** Put it in the
  village: 3 pressed it in 14 days and 1 house went in. The village holds
  one person's house, ever (F3).
- **After the house, nothing is next** (F4), and **coming back is arriving
  again** (F5): the home tells a builder to build their house, Welcome back
  has no next thing, and 1 of 10 signed-in accounts came on two days.
- **The incentives that exist are out of reach or dark.** The weekly quick
  build has been empty since 20 December and no person has ever entered one
  or a monthly challenge; Streak and Challenger have never been given; a
  model featured in the gallery is featured without a word to its maker
  (F6, F7).
- **The plan: eight units**, ranked at the end: guidefix, guidecount (lands
  first), yourhouse, villagedoor, nextbuild, returnnext, weekplan,
  featuredtell. No kid mode, no new mode or menu, no points, no streak to
  lose, no number on screen that isn't real.

## How it was walked

- **The build.** The nightly web export of `da08366c6`
  (`.claude/worktrees/nightly-20261225/build/web`, made 2026-12-24), copied to
  this unit's scratch. Between it and `beeb7d7e9` only the LDraw nudge code in
  `src/main.gd` changed; the Welcome, the guide, Welcome back, the home and
  the village are the same.
- **The servers.** The real API (`tools/web/relay_server.mjs --static`, read
  only: it refuses every write) beside that export, and a small proxy so the
  site's home is at `/` and the studio at `/app` on one origin, as on the
  deployment (`bench/results/onboard16-2026-12-25/relay.sh`, `proxy.mjs`).
  Its reads are the live database's, so the village, the feed and the
  challenges are what brickworks.diy showed that day. Nothing ran against
  brickworks.diy.
- **The browsers.** One at a time, on SwiftShader, under `heavy`, each a
  fresh profile signed out: 1280 × 800 by mouse, then 390 × 844 by finger (a
  phone's agent, touch, device pixel ratio 2), which ran last, at 22:45Z
  (below). Held open by `bench/results/onboard16-2026-12-25/drive.mjs`
  (uxplan15's, with taps and swipes added), one act at a time, each looked
  at before the next. The page
  was read only for where controls are drawn and what the guide says
  (`brickworksControls`, `brickworksState.guide`).
- **The box** ran at a load of 60 to 180 on 24 cores. Seconds in the walk are
  this box's, not a person's.

## The walk

### At 1280 × 800, by mouse

Pictures `bench/results/onboard16-2026-12-25/out/lap/shots/`, each looked at.

| # | what the newcomer did | what they saw | picture |
|---|---|---|---|
| 1 | Arrived at `/` | "Design LEGO® models in your browser", Open the studio in yellow, a loop of a house being built ("Drop a brick on the studs"). Under the five cards, in small type: "Your first house takes plot no. 3 in the village. Founding builder no. 2 is still open. See the village · Build yours", beside two tiny identical houses and an empty plot. No quick build card (none is open) | `l01_home` |
| 2 | Scrolled | The feed: every build is BrickManBill's; the month's challenge, Winter village, "7 days left … entries show here", none yet; "A builder moved into the village"; "Builders to follow: BrickManBill" | `l02_home_feed` |
| 3 | Pressed Open the studio | 31 s later (on this loaded box), the Welcome: three doors of equal weight; Build your first model first; Full chosen. The village, the reward the home named, is not mentioned | `l03_welcome` |
| 4 | Build your first model | 12 s to the first step. "Part 1 of 8 · Click Brick 2×4 in Parts", the brick's tile ringed, a pale glow on the plate. The house is to be built in the middle of the whole green baseplate, small in the view | `l04_guide_step1` |
| 5 | Brick 2×4, then white | "Make it white: click white under the parts", white ringed | `l05_guide_colour` |
| 6 | Clicked the glow | "Part 2 of 8 · And one more beside it". **Where the brick just went, a red striped brick sits under the pointer**: the next one in hand, refused there because the first is in the way. It looks like an error at the moment of success, and it comes after every part (`l08`, `l11`, `l14`) | `l07_guide_part2` |
| 7 | Second brick | "Part 3 of 8 · Turn it to match the glow: click Rotate, or press R"; Rotate ringed | `l09_guide_turn` |
| 8 | Rotate, then the glow | "The next one goes across"; part 4 the same | `l10_guide_turned`, `l11_guide_part4` |
| 9 | Fourth brick | "**Part 5 of 8** · Undo takes back what you did last: click Undo, or press Ctrl+Z" (it is part 4 that goes); Undo ringed | `l12_guide_undo` |
| 10 | Undo, then the glow | "Gone, and just as easy to put back" | `l13_guide_undone` |
| 11 | Slope 45 2×2, then red | "Turn it to match the glow" with **3 turns left**: the hand kept the last brick's turn, and Rotate turns one way only. Then "Turn it 2 more times" | `l14_guide_roof_colour`, `l15_guide_roof`, `l16_guide_turn_more` |
| 12 | Three Rotates, then the slopes | The card covers part of the roof at 1280; the last two glows sit behind the first slopes, small | `l17_guide_slope_ready`, `l19_guide_part7` |
| 13 | Part 7 needed 2 more turns (R twice); part 8 | "Save · Every part is in. Save keeps your house as yours (or press Ctrl+S)". Skip guide still offered | `l20_guide_part8`, `l21_save_card` |
| 14 | Save | "Your first house is built" in the card's small grey head, then Build it with a friend, Share it, **Put it in the village** (yellow), Keep building. The house stays where it was, small; nothing moves, sounds or is marked. No quick build line (none open) | `l22_end_card` |
| 15 | Put it in the village | The sign-in door over the house: "Sign in to put your house in the Brickworks village · It goes on the next plot of one shared village … Building needs no account", an address and Email me a code, or orangecheck. Behind it the card already says "Putting your house in the village…". No plot number, no street, no picture of the house | `l23_village_door` |
| 16 | Not now | Back to the last card as it was | `l24_after_not_now` |
| 17 | Keep building | The studio with every part and nothing next. The bell holds one line: "Winter village · 7 days left · Rules" | `l25_keep_building`, `l26_bell` |
| 18 | Went to `/village` | "One builder has moved in so far: yours could be next door." Two houses on a long street, **the same house twice**: every first house is the guide's own eight parts in white and red. "Two minutes, no account to start. The guide's last card puts your house on the next plot, with your name on it." | `l27_village` |
| 19 | Came back to `/` | The same page as a stranger's: "Your first house takes plot no. 3 … Build yours", to a person who has built it | `l28_home_return` |
| 20 | Came back to `/app` | Welcome back: Continue "My first house · 8 parts · 1 min ago"; "This week's quick build · No quick build this week: the month's challenge is on its page"; "Your house is not in the village yet · Put it in"; the gallery. **Nothing next to build**; nothing says what they have done | `l29_studio_return` |
| 21 | `/challenge` | Winter village, "Ends in 6 days 04 hours" (a real end: 31 December), "Entries show here as they come in" | `l30_challenge` |

My walk took 364 s from Build your first model to the Save card. Every act
waited on my tools and a loaded box, so that is not a person's time; a
person's guide is counted nowhere (F1).

### At 390 × 844, by finger

The phone's browser was queued under `heavy` at 19:41Z, behind the box's
load gate (load 73 to 181 on 24 cores, over the gate's 30 threads). Another
unit's kill by pattern ended it, still queued, at 20:41Z (that unit reported it);
it was queued again at 21:51Z and 21:55Z (the first on a port another relay
had just taken) and walked from 22:45Z. Pictures
`bench/results/onboard16-2026-12-25/out/phone/shots/`, each looked at.

| # | what the newcomer did | what they saw | picture |
|---|---|---|---|
| 1 | Arrived at `/` | The same hero; the village row ("Your first house takes plot no. 3…") at the foot of the first screen | `p01_home` |
| 2 | Tapped Open the studio | 27 s later, the Welcome as a sheet: the same three doors, and **Full** chosen, not Simple, on a phone | `p02_welcome` |
| 3 | Build your first model | "Part 1 of 8 · Tap Parts, then Brick 2×4": two acts in one step. The parts sheet takes the lower half; the card moves above it, Brick 2×4 ringed (`p04_parts_sheet`) | `p03_guide_step1` |
| 4 | Brick 2×4 | "Make it white: tap Colour, then white": a second sheet, full height, "Common" colours, white ringed | `p05_after_pick`, `p06_colour_sheet` |
| 5 | White, then the glow | "Part 2 of 8". **The red striped brick is there by finger too**, over the brick just put down, where the finger last was: on a phone there is no pointer to move off it | `p07_put`, `p08_part2` |
| 6 | Rotate, the glows, Undo, the glow | As at 1280, by the tool bar's Rotate and the top bar's Undo | (steps 3 to 4) |
| 7 | "Tap Parts, then Slope 45 2×2", then Colour, red | Two sheets again | `p09_roof_pick`, `p10_parts_slope`, `p11_colour_red` |
| 8 | Rotate | "Turn it to match the glow" with **3 turns left**; on a phone Rotate is the only turn, so it is three taps (then 2 for part 7) | `p12_slope_turn` |
| 9 | The roof's glows | "Save · Every part is in." | `p13_save_card` |
| 10 | Save | The same last card: small grey "Your first house is built", Put it in the village in yellow, Keep building; "Saved “My first house”" in the status line | `p14_end_card` |
| 11 | Put it in the village | The sign-in sheet over the house: an address and Email me a code only (no orangecheck on a phone), "Building needs no account" | `p15_village_door` |

By finger the guide asks for four sheets (Parts and Colour, twice) and nine
taps of Rotate-or-glow beyond the eight parts. Counted, 14 days
(`funnel_by_device_14d_30d`, `home_to_studio_14d`): 48 visits landed on the
home from a phone and 14 went on to the studio; of 40 phone studio visits,
21 put a part down, 9 started the guide and 2 reached its Save card
(desktop: 89, 47, 14, 5). The median phone studio visit lasted 101 s
(desktop 209 s).

## The funnel, counted

Read on 2026-12-25 from the live database, read only, counts only, by
`bench/results/funnel-2026-12-10/ro_sql.mjs`. The query files and their
answers are in `bench/results/onboard16-2026-12-25/funnel/` (`q0_schema.sql`
to `q8_featured_makers.sql`, each with its `.out`).

**What a visit is.** A visit the server did not mark as a check's
(`insights_visits.test` false), that is not a fragment (a studio visit that
never counted `/app`, as `funnel-2026-12-10/q4` defines it), and that is not
the 12-17 to 12-20 crawler's shape (Chrome on a Linux desktop, direct, one
beacon, never the studio, from 12-17: `funnel-2026-12-18/q15`). Windows go
by the visit's first moment. Each column is "this visit did it, whatever
else it did".

**When each name began to be counted** (`q6_counting_since`): the guide's
presses (`first_build_*`) and Welcome back's (`start_*`) since 28 November,
the Welcome's doors (`welcome_*`) since 10 December, the home page's presses
(`home_*`) only since 23 December. So a home press's "14 days" is really
two and a half days, and `week_start` could never have been counted while a
quick build was open (the last ended 20 December).

### Visits, 14 and 30 days (`q2_funnel.sql` funnel_windows)

| | 14 days | 30 days | what it counts |
|---|---|---|---|
| visits | 354 | 642 | real visits, as above |
| first page `/` | 187 | 300 | the home |
| studio | 137 | 187 | counted the studio's view `/app` |
| came up | 136 | 186 | milestone `studio` |
| pressed a Welcome door | 56 | 61 | `welcome_*`, `start_simple`, `start_full` |
| started the guide | 25 | 25 | `welcome_guide` or the `tour` command |
| reached the guide's Save card | 8 | 8 | `first_build_save`: all 8 parts in |
| pressed the guide's last card | 7 | 7 | `first_build_village`, `_friend`, `_share`, `_keep`, `_week` |
| pressed Skip or End guide | 12 | 16 | `first_build_skip`, `first_build_end` |
| put a part down | 71 | 88 | milestone `first_part`, `part placed`, `studio.guest_part` |
| saved | 41 | 41 | a save, `first_save`, `studio.guest_kept`, `studio.kept_by_name` (the studio's own keep at 8 parts) |
| shared | 6 | 6 | a share press or act (funnel-2026-12-10's list) |
| signed in | 11 | 15 | `account.signed_in`, `account.signed_up`, `orangecheck.signin` |
| with an account | 15 | 18 | the visit carried a signed-in account (`insights_visits.account`) |

### The guide, 14 days (`q4_followups.sql` guide_path_14d)

Of the 25 studio visits that pressed "Build your first model" (or ran
`tour`):

| step | visits |
|---|---|
| started | 25 |
| put a part down | 20 |
| pressed Skip guide | 12 |
| then Keep going | 4 |
| then End guide | 3 |
| pressed Bring it back | 2 |
| reached the Save card (8 of 8 parts) | 8 |
| pressed anything on the last card | 7 |
| pressed Put it in the village | 3 |
| had a house placed (`share.village_place`) | 1 |
| signed in during the visit | 1 |

- The median visit that started the guide lasted 284 s; the median that
  reached the Save card, 664 s. These are whole visits, load included: the
  guide's own time is not counted anywhere.
- The first part came down at a median 76 s after the studio came up for
  guide visits, and 61 s for the rest (`first_part`'s ms).
- The 17 who never reached the Save card left last on `press:view` (5),
  `part:placed` (3), `tool:place` (2) and one each of eight others
  (`guide_lastact_14d`).
- By device (`funnel_by_device_14d_30d`): desktop 89 studio visits, 14
  guide starts, 5 Save cards; phone 40, 9, 2; tablet 8, 2, 1.

### The Welcome's doors, 14 days (`welcome_door_14d`)

Of the 136 studio visits that came up:

| door pressed | visits | put a part down | the studio kept a model |
|---|---|---|---|
| none | 73 | 26 | 16 |
| Build your first model | 22 | 19 | 9 |
| × (close) | 18 | 11 | 3 |
| Start from a blank plate | 8 | 7 | 4 |
| Welcome back's tiles instead | 7 | 5 | 3 |
| Open a file | 3 | 0 | 1 |
| two doors | 5 | 1 | 0 |

"None" mixes visits that never saw the Welcome (a model link, `?tour`, a
returning device) with visits that saw it and left: whether the Welcome was
shown is not counted.

### The home (`home_to_studio_14d`)

| device | first page `/` | went to the studio | pressed a home control | pressed week, try or challenge |
|---|---|---|---|---|
| desktop | 117 | 55 | 14 | 0 |
| phone | 48 | 14 | 11 | 0 |
| tablet | 23 | 3 | 2 | 0 |

Home presses count only since 23 December.

### Accounts, shares, the village (`q3_outcomes.sql`, `q7_house_apart.sql`)

| | 14 days | 30 days | what it counts |
|---|---|---|---|
| accounts made | 24 | 52 | `auth.users` rows, as `launch_counts().signups_14d` counts them (not `@resend.dev`, not the links account) |
| of them, signed in once | 22 | 46 | `last_sign_in_at` set |
| of the new accounts, shared anything | 2 | 2 | a `shared_models` row, not a check's |
| of the new accounts, a house in the village | 1 | 1 | a `village_houses` row |
| of the new accounts, entered a challenge | 0 | 0 | a `challenge_entries` row |
| accounts whose first share was in the window | 2 | 2 | first `shared_models.created_at` |
| houses placed in the village | 1 | 1 | `village_houses`, not a check's, plot 1 (the house's own) left out; **1 ever** |
| founding builders | 1 | 1 | `founders` rows, not a check's; **1 ever** (by a house) |
| people's entries to a weekly quick build | 0 | 0 | `challenge_entries` on a `prompt`, the house's own (handle `brickworks`) left out; **0 ever**. The house made 2 in 30 days |
| people's entries to a monthly challenge | 0 | 0 | the same on a `month`; **0 ever** |
| signed-in accounts seen on 2 or more days | 1 of 10 | 3 of 13 | `insights_visits.account` (the server's hash) over distinct days |

**The quick build's calendar** (`challenge_calendar_60d`, what /challenges
shows anyone): Habitat (23 to 29 November), Snowed in (30 November to 6
December), Tiny workshop (7 to 13 December), What's in the box (14 to 20
December). **None since.** The months are written to October 2027 (It moves,
Tiny homes, Robots and mechs…).

**Honours given** (`q5_honours.sql`, `achievement_marks`): Streak 0 ever,
Challenger 0 ever. Designer 38 marks ever to 36 accounts (28 in 30 days, 2
in 14); Builder 3, Tested 3, Built 1, Remixed 1. The gallery featured 27
models on 30 days and named 4 weekly picks; nobody is told (below).

**The keep ask** (14 days, `q1_names`): shown to 21 visits, pressed by 2,
Not now by 2.

## What exists today

Read from the code at `beeb7d7e9`. Each beacon is the name the counter keeps.

**The way in**
- **The home, signed out** (`web/index.html`): "Design LEGO® models in your
  browser", Open the studio (`home_studio`), See the gallery
  (`home_gallery`); five picture cards (`home_card_*`); a village row,
  "Build a house in two minutes and it takes the next plot in the village",
  rewritten from the live count (`web/home-feed.js` 475-484); the week's
  quick build card, which is **empty and not drawn** when no quick build is
  open (`weekRowHtml` returns ""); the feed "What builders are making" with
  a "Try the studio, right here" post (`try_here`, `try_studio`,
  `try_help`).
- **The studio's Welcome** (`src/ui/first_welcome.gd`): "Welcome to
  Brickworks · Pick a way in. Each one starts a model of your own." Three
  doors: **Build your first model** ("A small house, one part at a time: the
  next step is always said"), Start from a blank plate, Open a file; Build
  with Simple | Full under them. Shown on a plain `/app` start to a device
  with nothing saved and nobody signed in (`src/main.gd` 19766-19811), on
  every such visit. Its showing is not counted; its presses are
  (`welcome_*`, `start_simple`, `start_full`).
- **"Your first part"** (`src/ui/first_part.gd`): after × or a blank plate,
  in Full, "A Brick 2×4 is in your hand: click the baseplate to put it
  down." (panel `first_part`).

**The guide: the first build** (`src/ui/first_build.gd`)
- A house of 8 parts: four white Brick 2×4 (3001) and four red Slope 2×2
  (3039). A card says "Part N of 8" and one thing to do: pick the brick in
  Parts, pick white, click the glowing brick, turn it to match the glow (R),
  and once, after part 4, Undo and put it back. A wrong place says "Not
  there: put it on the glowing brick."
- Skip guide asks "End the guide?", and Help › Take the tour (or `/app?tour`)
  brings it back.
- The end: a Save card ("Every part is in. Save keeps your house as yours"),
  then **"Your first house is built · Saved as yours. Put it in the village
  beside everyone's first house, share it with a link, or keep building."**
  with Put it in the village, Build it with a friend, Share it, Keep
  building, and "This week: … · Start" when a quick build is open. The card
  stays 45 s. No sound, motion or mark.
- **Counted:** its presses only (`first_build_*`). Starting it, each step,
  finishing and where a Skip came are kept only in the device's preference
  `first_build`; no beacon says them.

**The village** (`api/_village.js`, `/village`)
- A house a person: the next plot, 16 × 16 studs, five to a row. "Every
  house here is someone's first build." The first 100 people to make
  anything public are founding builders, numbered for good (house, gallery
  model, challenge entry or Talk post: `supabase/founders.sql`).
- Putting the house in needs an account: signed out, the sign-in door says
  "Sign in to put your house in the Brickworks village"
  (`src/account/account.gd` 299), with an emailed code (Google and GitHub
  are built and dark: no OAuth clients).
- Then "Your house is no. N in the village… You are founding builder no. N.
  Whose name goes on its plot?" Welcome back leads with "Your house is no. N
  in the village · Founding builder no. N · N builders have moved in since"
  (`src/ui/studio_start.gd` 1056-1135).
- The live page on 2026-12-25 (curl): "One builder has moved in so far:
  yours could be next door … Two minutes, no account to start … Plot no. 3
  is waiting for your house."
- `/village` is not a view the counter keeps, and its links have no
  `data-press`.

**Challenges and the week**
- **The monthly challenge** (`/challenge`), written ahead to October 2027;
  entered from Share's Enter button (`share_enter`). Judges, a fan vote,
  honours.
- **The weekly quick build** (`api/_prompts.js`): a brief and a template;
  Start opens a copy; publishing the copy enters it; at the end every entry
  is stacked into one model. Set by the owner one at a time
  (`api/admin.js` prompt_set); the house's four seeded prompts ran 23
  November to 20 December. **None is open now.**
- **Build-along** is the Build it step player for a shared model
  (`src/ui/build_mode.gd`), not a lesson.

**Simple mode's ladder** (`docs/SIMPLE_MORE.md`): rungs 1 to 4 (every
part, every colour, More like this, copy what stands on it) and 9 to 10
(Start from a picture, Describe it, on an empty plate) are built; 5 to 8 are
not. Each rung is there from the first minute behind a quiet way in.
Nothing opens with progress.

**Honours** (`web/card.js` TRACKS, `supabase/achievements.sql`)
- Seven tracks with levels, on a profile's Achievements tab: Designer
  (models listed), Built (others finished your build), Builder (photos of
  real builds), Remixed, Tested, Challenger, and Streak ("weeks in a row with
  a quick build"). The site's bell says "You reached {name}, level {level}
  of {of}".
- None can be earned in a first visit, and none is shown in the studio.
- The gallery's daily featured model and weekly pick (`api/_featured.js`):
  the maker is never told (no such kind in `api/_notifications.js` KINDS).

**Sign-up asks**
- The studio keeps a model by itself at 8 parts of their own after a 12 s
  pause ("Kept as “My build” on this device", `studio.kept_by_name`).
- A guest's first save: "Saved on this device. Sign in to keep it on every
  device" (`notice_act_keep_offer`).
- The keep pill: "Only in this browser · Keep it on every device: free", at
  15 parts or 10 minutes (`studio.keep_ask_*`).
- After a first sign-in on the site: the beta's welcome, then "First steps
  · N of 3" (profile, what do you build, designers to follow), with no
  beacon of its own (`web/first-steps.js`).

**A returning visitor**
- **Studio:** Welcome back ("Pick up where you left off, or see what came
  back from other builders"), with Continue tiles ("N parts · 2 hours ago"),
  the village row if they have a house, views and remixes of their links,
  and the week's quick build when one is open (`start_*`).
- **Site:** nothing tells a returning visitor from a new one but signing in.

**Lessons:** the docs' Getting started pages (`/docs/first-model`,
`/docs/simple`…). A Techniques category in Full's Parts
(`src/ai/techniques.gd`), written for the AI designer, which nothing points
a newcomer to. No lesson follows the house.

## What the best do

Read on 2026-12-25 from their public pages (Sources, at the end). None was
installed. Each is judged for an adult or teen who chose to build, not for a
child.

| product | how it teaches | what it rewards | what brings a person back | what transfers here |
|---|---|---|---|---|
| **BrickLink Studio** | At first sign-in "you'll be prompted to launch our snail building tutorial", which can be dismissed and started again from the Welcome Screen [studio-welcome]. A step moves on by itself once its requirements are met, and "The green line shows your progression in the tutorial" [studio-tutorial] | Finishing the snail; nothing kept | The Welcome Screen's Gallery, "what other members are building" [studio-welcome] | Ours is level: a real model, the next part shown, a step that moves on when done. Studio shows progress as a line; ours says "Part N of 8" in words |
| **LEGO Builder** | Numbered 3D steps: "you can get a full view of your LEGO set in 3D, zoom and rotate your build" [lego-builder] | "Save your progress, build a digital collection of your LEGO® sets, and track your total number of bricks" [lego-builder-store] | The collection and the next set | A record of what you finished, in pieces: a real number, kept |
| **LEGO Life** (under 13) | Building challenges set by LEGO's own builders: they "share creations and issue a variety of building challenges" [lego-life] | Being seen; emoji replies | Challenges, though "kids who aren't obsessed might run out of reasons to log in" [csm-lego-life] | A themed prompt is the hook; it needs a steady supply, and a reward of being noticed |
| **Minecraft** | Tutorial hints that come in order (move, look, break a tree, open the inventory, craft planks), each with progress, and after the planks hint they "never again appear in any world" [mc-hints] | None in the tutorial | The open world itself | Teach one control at the moment it is needed, then get out of the way for good |
| **Roblox Studio** | "Get acclimated with Studio by downloading and launching the onboarding tour", then templates "that you can edit and play without prior knowledge" [roblox-exp]; a first-game course in chapters, each with a sample place so you can "see the end result of each chapter" [roblox-core]. Its own design guide: "Players generally don't like to read instructions", and "Highlighting something that players should look at is more effective than describing it in text" [roblox-onboarding] | Your own game, playable | The next chapter | After the tour, a ladder of builds, each with its finished result to compare against |
| **Tinkercad** | "Everyone should start with Starters, regardless of your age or experience"; then Lessons ("your first objects, including shirt buttons"), then Projects [tinkercad-tsi] | The object made | The next lesson in a visible series | Starters, then lessons, then projects: a short ladder an adult takes without feeling taught down to |
| **Duolingo** | One path, because learners were "not sure whether they're using Duolingo the 'correct' or 'best' way" [duo-path] | Streaks, XP, leagues. Learners who reach a 7-day streak are "3.6 times more likely to complete their course" (a correlation); a milestone animation raised 7-day retention of new learners by 1.7%; two freezes at once raised daily learners 0.38% [duo-streak]. One lesson counting toward the streak gave "a 3.3% increase in Day 14 retention"; a set goal "appeared to be a barrier to forming a daily habit" [duo-streak2] | The streak and the path's next lesson | A milestone marked is worth a little. A streak works only if one small act keeps it, with slack. Duolingo itself warns "the fear of losing a streak could prevent learners from even attempting one" [duo-streak] |
| **Mecabricks** | In the browser, "you don't need to install anything"; the Snap tool is "probably the most important function" [mecabricks-brickset]. Its home offers Start and "Discover thousands of models" [mecabricks] | None found | The gallery | Nothing to copy: no first-run teaching found |

**On fairness.** Streaks can turn into the goal: "extending their streak as
more important than engaging in the underlying activity", and a broken one
can have "a demotivating effect" [streak-critique]. Misused gamification
"wastes users' precious time" [gamification-misuse]. The FTC names countdown
timers that fake a deadline as a dark pattern [ftc-dark]. Apple's guide for
games: "let them start self-directed gameplay as soon as possible", "teach
one step at a time", and "Present non-essentials after onboarding"
[apple-onboarding].

**What this says for Brickworks:**
- The first build is already of the best kind: a real model in the real
  studio, the next part glowing, a step that moves on when done, a Skip that
  can be undone. What the best add is a line of progress you can see, and a
  **next** build: Tinkercad's ladder, Roblox's chapters.
- The rewards adults respect are real records (LEGO Builder's sets and
  bricks), being seen (Studio's gallery, LEGO Life's challenges), and a
  milestone marked once. Not points.
- A weekly prompt only works with a steady supply (LEGO Life's weakness).
- A streak, if any, must be kept by one small act, forgive a missed day and
  never scold.

## The findings

Ranked by what most keeps a newcomer from finishing a first build and coming
back. Each gives what was done and seen (pictures under
`bench/results/onboard16-2026-12-25/out/`), what the best do, one change, and
bars that can pass.

### F1. Two in three who start the guide don't finish, and its own hand works against them (rank 1)

- **Did:** followed Build your first model to the end at 1280 by mouse and
  390 by finger; read the guide's counts.
- **Saw:**
  - 25 visits started the guide in 14 days, 20 put a part down, 12 pressed
    Skip, 8 reached the Save card. Where the other 17 stopped is counted
    nowhere: only presses are, and the guide's steps live in a device
    preference.
  - **A red striped brick after every success.** Each part put down is
    followed, under the pointer, by the next one in hand, refused because
    the last is in the way: red, striped, where the person just did right
    (`l07_guide_part2`, `l08_guide_part3`, `l11_guide_part4`).
  - **Three turns for one slope.** The hand keeps the last part's turn, and
    the guide counts turns one way only (`FirstBuild.turns_left`,
    `posmod(target - now, 4)`), so the first slope asks "3 turns" where
    Shift+R would take one, and the seventh part 2 more (`l15_guide_roof`,
    `l16_guide_turn_more`). Six presses of Rotate in an eight-part house.
  - **Small things that read wrong:** "Part 5 of 8" while it is part 4 that
    Undo takes back (`l12_guide_undo`); the card over part of the roof at
    1280 (`l19_guide_part7`); the house small in the middle of the plate.
  - **On phones it is worse:** 9 phone visits started it in 14 days and 2
    reached the Save card (desktop 14 and 5). By finger the red brick
    stays where the finger last was, with no pointer to move off it; each
    part asks two sheets (Parts, then Colour), and the first slope three
    taps of Rotate, the only turn a phone has (`p08_part2`, `p06_colour_sheet`,
    `p12_slope_turn`). The Welcome chooses Full, not Simple, on a phone
    (`p02_welcome`).
- **The best:** Studio's tutorial moves on when a step is met, and "The
  green line shows your progression" [studio-tutorial]. Roblox:
  "Highlighting something that players should look at is more effective than
  describing it in text" [roblox-onboarding]. Minecraft teaches each act
  once, then never again [mc-hints].
- **One change:** count the guide's steps (unit 2); and in the guide, the
  hand is hidden over the part just put down until the pointer moves off it;
  after the first turn is taught, each later part comes in hand already
  turned to its glow; the view frames the house; the card's "Part N of 8"
  becomes 8 marks.
- **Bars:** see units 1 and 2.

### F2. The finish is a small grey line, and every first house is the same house (rank 2)

- **Did:** pressed Save at the end, then looked at the village.
- **Saw:**
  - "Your first house is built" in the card's small grey head; the house
    stays small where it was; nothing moves, sounds or is kept; the card goes
    after 45 s (`l22_end_card`).
  - The village is two houses on a long street, and they are **the same
    house**: the guide's eight parts, white walls, red roof (`l27_village`).
    "Every house here is someone's first build" — and nobody's first build
    is their own.
- **The best:** LEGO Builder keeps every set finished and "your total number
  of bricks" [lego-builder-store]; Duolingo's milestone animation raised
  seven-day retention by 1.7% [duo-streak]; Tinkercad's first lessons end in
  an object of your own, "shirt buttons" [tinkercad-tsi].
- **One change:** the guide's last step makes the house theirs: the roof's
  colour chosen from six, and one part of their own from four (a door, a
  window, a chimney, a flower box), each placed on a glow. Then the view
  turns once round it, and the card stays until a choice.
- **Bars:** unit 3.

### F3. The village's plot is behind an emailed code, and the door shows nothing of it (rank 3)

- **Did:** pressed Put it in the village, signed out.
- **Saw:**
  - "Sign in to put your house in the Brickworks village", an address and
    Email me a code, over the house (`l23_village_door`). No plot number, no
    street, no picture of their house. Behind it the card already says
    "Putting your house in the village…".
  - Counted: 3 visits pressed it in 14 days and 1 house went in. The
    village holds **one** person's house ever. Of 24 accounts made in 14
    days, 1 has a house.
  - Google and GitHub sign-in are built and dark (no OAuth clients: the
    owner's step).
- **The best:** Studio's Welcome shows other members' builds
  [studio-welcome]: being seen is the reward. Here the reward is only words,
  and the ask comes before anything of it is shown.
- **One change:** the press shows the street first, with their own house
  drawn on the next free plot ("Plot no. 3 · not in yet: sign in to keep
  it"), and the sign-in comes back and places it with no second press.
- **Bars:** unit 4.

### F4. After the house, there is nothing next (rank 4)

- **Did:** pressed Keep building.
- **Saw:** the whole studio, 28,548 parts, and nothing to do next
  (`l25_keep_building`). The bell's one line is the month's challenge
  (`l26_bell`). Welcome back on return offers Continue and the gallery, no
  next build (`l29_studio_return`).
- **The best:** Tinkercad's Starters lead to Lessons, then Projects,
  "regardless of your age or experience" [tinkercad-tsi]; Roblox's chapters
  each come with the finished place [roblox-core]; Duolingo's path exists
  because learners were not sure they were using it "the “correct” or
  “best” way" [duo-path].
- **One change:** the guide becomes the first of a short line of guided
  builds, offered one at a time ("Next build: a small car"), each teaching
  one thing the last did not. Not a menu of lessons.
- **Bars:** unit 5.

### F5. Coming back is arriving again (rank 5)

- **Did:** after the house, went back to `/` and to `/app`.
- **Saw:**
  - The home says "Your first house takes plot no. 3 … Build yours" to the
    person who built it (`l28_home_return`).
  - Welcome back: Continue, "No quick build this week", "Your house is not
    in the village yet", the gallery (`l29_studio_return`). Nothing says what
    they have made, and nothing is next.
  - Counted: of 10 signed-in accounts seen in 14 days, 1 came on two days
    or more (3 of 13 in 30).
- **The best:** LEGO Builder's collection and brick count; Duolingo's
  streak, kept by one small act ("a 3.3% increase in Day 14 retention" when
  one lesson counted) with its own warning that fear of losing it stops
  people starting [duo-streak2, duo-streak].
- **One change:** Welcome back leads with one next thing and a quiet line of
  what they have made, real counts kept on the device; the home's village
  row says their plot (or "your house is built: put it in") once they have
  one.
- **Bars:** unit 6.

### F6. The weekly quick build went dark on 21 December, and no person has ever entered one (rank 6)

- **Saw:**
  - The last quick build, What's in the box, ended 20 December; none is
    set. The home's week card is not drawn; Welcome back says "No quick
    build this week"; the guide's end line "This week: … · Start" does not
    show.
  - People's entries, ever: 0 to a quick build, 0 to a monthly challenge.
    The Streak honour has never been given.
  - Home presses are counted only since 23 December, so whether anyone
    pressed Start on a week is unknown.
  - The months are written ahead to October 2027; the weeks were set one at
    a time and ran out.
- **The best:** LEGO Life's challenges are its hook, and "kids who aren't
  obsessed might run out of reasons to log in" when they thin
  [csm-lego-life].
- **One change:** write the weeks ahead like the months, and make entering
  the week one press from the guide's end and Welcome back.
- **Bars:** unit 7.

### F7. Being seen goes untold (rank 7)

- **Saw:**
  - The gallery featured 27 models and named 4 weekly picks in 30 days; no
    maker was told (`api/_notifications.js` has no such kind). Those models
    came from two accounts: the house's (18 of the 30 featured days) and one
    other (`q8_featured_makers.sql`). So today this reaches one person; it
    matters once newcomers share.
  - The seven honour tracks live on a profile's tab; none can be earned in a
    first visit and none is said in the studio.
- **The best:** Studio's Welcome Screen gallery; LEGO Life's reward of
  being seen.
- **One change:** tell a maker when their model is featured or picked, in
  the site's bell and the studio's.
- **Bars:** unit 8.

## The units

Eight units, each bounded at five hours, ranked by what would most help a
newcomer finish a first build and come back. Each one's bars are pictures at
390 × 844 (touch) and 1280 × 800, a probe or flow, and a count from the
beacons, measured beside `pre261` at the same moment. Counts are read with
this round's filters (`funnel/q2_funnel.sql`, `q4_followups.sql`).

**Order of landing.** Unit 2, guidecount, is small and should merge first,
so unit 1's before and after are counted by step. Units 1 to 3 change the
guide (`src/ui/first_build.gd`) and must merge one after another. No unit
here writes into a model file a person brought, so none needs a save-path
review; units 3, 4 and 6 touch the account or the village, so each is walked
signed in on a `--live-db` relay with a throwaway account.

**1. guidefix (rank 1).**
- **Why:** F1. 8 of 25 finished. The walk found the guide's own hand
  working against the person: a red striped brick after every part put
  down, three presses of Rotate for one slope, "Part 5 of 8" for part 4, the
  card over the roof.
- **Task:**
  - During the guide, the next part in hand is not drawn over the part just
    put down until the pointer or finger moves off it (`src/assembly/builder.gd`'s
    refused ghost, `src/render/ghost.gdshader`).
  - The first turn is taught as now; from then on each part comes into the
    hand already turned to its glow (taught once, as Minecraft's hints).
  - The Undo step says the part it takes back ("Part 4 of 8").
  - The view frames the house and the card keeps off it at 1280 and 390.
  - "Part N of 8" becomes eight marks beside the words, filled as parts go
    in (Studio's green line).
  - Colour is taught once, on the first brick; later parts come in their
    colour, so on a phone each later part is one sheet, not two.
  - On a phone: no red brick where the finger last was, and the Welcome
    chooses Simple, whose tray holds every part of the house.
  - If it runs past five hours, the phone items go to a follow-up unit;
    the hand, the turns and the marks come first.
- **Bars:**
  - a walk of the guide at 1280 and 390 shows no red ghost in any of the 8
    pictures taken just after a part goes down;
  - Rotate is pressed once in the whole guide (`first_build_probe` counts
    turns asked), and by finger each part opens at most one sheet;
  - the card's box and the house's box do not overlap at 1280 × 800 and
    390 × 844 (read from `brickworksState.guide`);
  - `first_build_probe` and `tools/web/first_build_flow.mjs` pass;
  - count: guide finishes over starts (`studio.guide_done` over
    `studio.guide_begun`, unit 2), by device, for two weeks after, against
    the two before (phones: 2 of 9 in the 14 days to 2026-12-25).

**2. guidecount (rank 2; lands first).**
- **Why:** F1. Where 17 of 25 stopped, how long the guide takes, and whether
  the Welcome was even shown are counted nowhere. The village page promises
  "Two minutes", and the home's row as first sent "Build a house in two
  minutes"; nothing measures it.
- **Task:**
  - Acts with `n` and `ms` (insights_events has both), named in
    `tools/insights_names.py`: `studio.guide_begun` (n: 1 the Welcome, 2
    `?tour`, 3 Help › Take the tour), `studio.guide_step` (n: the part
    reached, ms since begun), `studio.guide_done` (ms), `studio.guide_skipped`
    (n: the step).
  - Panel `first_welcome` when the Welcome is shown.
  - `/village` kept as a view, and its three buttons given `data-press`
    (`village_build`, `village_find`, `village_share`).
- **Bars:**
  - a probe walks the guide to the end and, again, to a Skip at step 5: the
    beacon it builds carries begun, steps 1 to 8 with rising ms, done; then
    skipped with n 5;
  - `python3 tools/insights_names.py --check` and `tests/test_insights.py`
    pass;
  - a week after it ships, the doc's guide table is read again with the step
    each leaver reached and the median guide time; the "two minutes" line
    stays only if the median finish is under 150 s.

**3. yourhouse (rank 3).**
- **Why:** F2. The house is finished with a small grey line, and every
  first house is the same eight parts, so the village is one house repeated.
- **Task:**
  - Two last steps in the guide, before Save: "Choose your roof" (six
    colours as swatches; the four slopes repaint) and "Add something of your
    own" (four parts offered: a door, a window, a chimney, a flower box, each
    with its own glow).
  - At the eighth part's Save, the view turns once round the house in
    about two seconds (none under Reduce motion), and the last card stays
    until a choice. Its head reads "Your first house is built" at the card's
    title size.
  - The house's picture in the village and on Welcome back is drawn from
    the person's own house.
- **Bars:**
  - pictures of both new steps and of the turn's middle frame at 390 and
    1280;
  - two probe runs choosing different roofs and parts give two different
    houses (part lists differ), both 9 parts;
  - the card is still there at 120 s;
  - count: `first_build_village`, `_share` and `_friend` presses per
    `studio.guide_done`, two weeks before and after.

**4. villagedoor (rank 4).**
- **Why:** F3. Put it in the village is the guide's strongest reward and its
  only press that needs an account. 3 pressed it in 14 days and 1 house went
  in; the door shows nothing of the plot.
- **Task:**
  - Signed out, the press first shows the street (the village page's own
    picture, `api/_village.js`), with the person's house drawn on the next
    free plot and the line "Plot no. N is free: sign in to put your house
    there". N is the live next plot, never held or promised.
  - Signing in from there (code or orangecheck) comes back to the card and
    places the house with no second press.
  - The card says "Putting your house in the village…" only once it is.
- **Bars:**
  - pictures of the street preview and of the card after sign-in at 390 and
    1280;
  - on a `--live-db` relay with a throwaway account: one press, the code
    typed, and `share.village_place` follows with no other press;
  - count: `share.village_place` visits over `first_build_village` visits,
    1 of 3 in the 14 days to 2026-12-25.

**5. nextbuild (rank 5).**
- **Why:** F4. Keep building drops a person into 28,548 parts with nothing
  next. The guide's engine already glows the next part.
- **Task:**
  - `FirstBuild`'s house (`HOUSE`, `TEACH`) becomes the first of a list of
    guided builds, each its parts, colours, turns and the one thing it
    teaches.
  - One more build: **a small car** (a plate, two wheel holders, four
    wheels, a windscreen, a seat), teaching a part found by Search, a part
    put under another, and Play (its wheels turn).
  - Offered once on the house's last card and in Welcome back: "Next build:
    a small car". Never a menu of lessons.
- **Bars:**
  - the car guided start to finish in Full at 1280 and in Simple at 390,
    with pictures of its first step, its search step and its end;
  - the house's guide unchanged (`first_build_probe` passes);
  - count: `studio.guide_done` with n 2 against n 1.

**6. returnnext (rank 6).**
- **Why:** F5. Coming back is arriving again: the home says "Build yours" to
  someone who has, and Welcome back has nothing next and nothing of what they
  made. 1 of 10 signed-in accounts came on two days.
- **Task:**
  - Welcome back leads with one next thing: the next guided build (unit 5),
    else this week's quick build, else Continue.
  - Under it, a quiet line of real counts kept on the device: "First house
    · 3 models · 214 parts · built on 2 days this week". No streak to lose,
    no red, no "don't break it".
  - The home's village row, on a device that has built the house, says
    "Your house is built: put it in the village" or "Your house is no. N".
- **Bars:**
  - pictures of Welcome back after the house, after the car, and with a
    quick build open, at 390 and 1280; the home's row after the house;
  - the counts equal what the probe built (models, parts, days on a moved
    clock);
  - count: Welcome back's presses (`start_*`, a new `start_next`) and the
    visits of a device after its `studio.guide_done`, two weeks.

**7. weekplan (rank 7).**
- **Why:** F6. No quick build since 20 December; the home's week card, the
  studio's This week, the guide's "This week" line and the Streak honour all
  wait on one. No person has entered one, ever.
- **Task:**
  - Eight more weeks written ahead in the house's way (`api/_prompts.js`
    HOUSE and `challenge_prompts.sql`'s seeds): title, brief, plate and
    template. House entries optional.
  - A Launch board line when no quick build is set for the next 7 days.
  - The lead or the owner sets them live through /admin (prompt_set); the
    unit writes nothing to the live database.
- **Bars:**
  - the prompts cron on the stand-in publishes week 5's template, and
    `/challenge?id=` shows it at 390 and 1280;
  - the Launch board's line shows with no prompt in the next 7 days and
    goes with one;
  - count: `week_start` presses and people's `prompt` entries
    (`q7_house_apart.sql`), the first two weeks it runs.

**8. featuredtell (rank 8).**
- **Why:** F7. 27 models featured and 4 picked in 30 days; no maker told.
  Today that is one account besides the house's; it is cheap, and it is the
  reward a newcomer's first shared model can earn.
- **Task:**
  - A notification kind `featured` in `api/_notifications.js`: "“{name}” is
    featured on Brickworks today" or "…is this week's pick", with its page,
    in the site's bell and the studio's. Never for the house's own models.
  - The studio's bell says a level reached, as the site's does.
- **Bars:**
  - the featured cron on the stand-in makes one notification for a person's
    model and none for the house's;
  - pictures of both bells at 390 and 1280;
  - count: notifications of kind `featured` made and read, the week after.

**Not ranked:** Google and GitHub sign-in are built and dark; the owner's two
OAuth clients would help the village door (unit 4) more than any code. A
streak of days is left out on purpose: Duolingo's gains were a few percent,
its own post warns that fear of losing one stops people starting
[duo-streak], and nothing here should scold.

## Not walked

- **Signing in.** The relay was read only, so the village door was seen and
  closed with Not now; no house was placed, no code sent. What a signed-in
  newcomer sees after the house (the plot, the founding number, the name
  asked) was read from `src/ui/first_build.gd`, not seen.
- **A person's time.** The guide's seconds in this walk are this box's and
  my tools'. A person's are not counted anywhere (unit 2).
- **The site's First steps after a first sign-in** (`web/first-steps.js`) and
  the beta's welcome: they come after a sign-in this walk did not make.
- **The phone past the village door.** The finger walk stopped at the
  sign-in sheet (it ran last, after its waits); Keep building,
  `/village` and Welcome back were seen at 1280 only.
- **The desktop app.** Its first start is the same Welcome; not walked again.
- **Languages.** The walk was in English; the guide's and the village's words
  are translated (`atr`, `say`), not checked here.

## Sources

Read on 2026-12-25. Each quote was found on its page with curl except where
marked.

- [studio-welcome] https://studiohelp.bricklink.com/hc/en-us/articles/5406122578711-The-Studio-Welcome-Screen:
  "you'll be prompted to launch our snail building tutorial"; the Gallery,
  "what other members are building".
- [studio-tutorial] https://studiohelp.bricklink.com/hc/en-us/articles/6476848743447:
  "The green line shows your progression in the tutorial."
- [lego-builder] https://www.lego.com/en-gb/service/help-topics/article/lego-builder-app-3d-building-instructions:
  "you can get a full view of your LEGO set in 3D, zoom and rotate your
  build". The site refuses scripts (403); read through a fetch tool only.
- [lego-builder-store] https://apps.apple.com/app/id1486159728: "Save your
  progress, build a digital collection of your LEGO® sets, and track your
  total number of bricks."
- [lego-life] https://www.lego.com/en-us/aboutus/news/2019/october/lego-life:
  LEGO's builders "share creations and issue a variety of building
  challenges". 403 to scripts; read through a fetch tool only.
- [csm-lego-life] https://www.commonsensemedia.org/app-reviews/lego-life-create-share-discover:
  "kids who aren't obsessed might run out of reasons to log in."
- [mc-hints] https://minecraft.wiki/w/Tutorial_hints (the community wiki):
  the hints in order, and after the planks hint they "never again appear".
- [roblox-exp] https://create.roblox.com/docs/experiences: "the onboarding
  tour"; templates "that you can edit and play without prior knowledge".
- [roblox-core] https://create.roblox.com/docs/tutorials/curriculums/core:
  sample places to "see the end result of each chapter".
- [roblox-onboarding] https://create.roblox.com/docs/production/game-design/onboarding-techniques:
  "Players generally don't like to read instructions"; "Highlighting
  something that players should look at is more effective than describing
  it in text".
- [tinkercad-tsi] https://help.mytsi.org/v2/knowledge-base/getting-started-in-tinkercad/
  (a school's guide; tinkercad.com draws its pages by script): "Everyone
  should start with Starters, regardless of your age or experience"; "shirt
  buttons".
- [duo-path] https://blog.duolingo.com/new-duolingo-home-screen-design: "not
  sure whether they’re using Duolingo the “correct” or “best” way".
- [duo-streak] https://blog.duolingo.com/how-duolingo-streak-builds-habit:
  "3.6 times more likely", the milestone animation's 1.7%, two freezes'
  0.38%, "the fear of losing a streak".
- [duo-streak2] https://blog.duolingo.com/improving-the-streak: "a 3.3%
  increase in Day 14 retention"; a goal "appeared to be a barrier to forming
  a daily habit".
- [mecabricks-brickset] https://brickset.com/article/52336/let-s-build-in-mecabricks:
  "you don't need to install anything"; Snap "probably the most important
  function".
- [mecabricks] https://www.mecabricks.com/: "Discover thousands of models".
- [streak-critique] https://thedecisionlab.com/insights/consumer-insights/streak-creep-the-perils-of-too-much-gamification:
  "more important than engaging in the underlying activity", "demotivating".
- [gamification-misuse] https://arxiv.org/abs/2203.16175: misuse "wastes
  users' precious time".
- [apple-onboarding] https://developer.apple.com/app-store/onboarding-for-games/:
  "self-directed gameplay as soon as possible", "one step at a time",
  "Present non-essentials after onboarding".
- [ftc-dark] https://www.ftc.gov/news-events/news/press-releases/2022/09/ftc-report-shows-rise-sophisticated-dark-patterns-designed-trick-trap-consumers
  and its report "Bringing Dark Patterns to Light" (2022-09-14): countdown
  timers that fake a limited time. The page refuses scripts; read through a
  web search's summary only.
- `https://brickworks.diy/village`, read with curl.
- Everything measured is in `bench/results/onboard16-2026-12-25/`:
  `funnel/` (the queries and their answers), `out/lap/shots/` (the pictures),
  `out/phone/shots/`, `out/*/console.log`, `logs/` (the relay's, the phone's
  queues, the docs tests'), and the scripts
  (`relay.sh`, `proxy.mjs`, `drive.mjs`, `run_drive.sh`, `d.sh`).
