# The app against the best tools, round thirteen

Written 2026-12-05 by uxplan13 against `pre261` at `0fd4d0b8b`. The web was
measured on the rel-m376 preview (`2811485eb`, the build live on
brickworks.diy since 5 December 02:29Z). [APP_UX12.md](APP_UX12.md) planned
round twelve; [APP_UX.md](APP_UX.md) to [APP_UX11.md](APP_UX11.md) the
rounds before it.

The owner, 5 December: "Build more effectively, we want the best website and
app ever encountered, highly performant and highly intuitive in all regards.
Beautiful perfect ui/ux and highly advanced feature set". This round is
weighted to those four words: fast, obvious, beautiful, ahead.

## The answer, short

- **The scorecard: ahead in 79 of 98 cells, level in 12, behind in 7**
  ([COMPETITIVE.md](COMPETITIVE.md), redone today). Two behinds closed:
  - Parts against StudWorx: LDraw 2026-10 and 2026-11 are in (ldrawnew,
    rel-m366).
  - The booklet against Tumbly: each step read aloud (buildalong, rel-m370).
  - Nothing in the field moved a verdict. Studio 2.26.11_1 (1 Dec) **removed
    Build Together** from every version, so live co-editing is now
    Brickworks' alone. Kinebrick Studio 0.6.4 counts 721 of 1,223 real sets'
    functions working (693 a week ago).
- **The three worst behinds:**
  1. phones against the native builders: the crash is gone, but the studio
     still takes 19 to 40 s to open on a phone, and its memory is over
     budget;
  2. motion and Technic against Kinebrick (the remedies are the owner's);
  3. the booklet against StudWorx (page tools are parked by the owner).
- **The three worst costs in time:**
  1. **The script compile is paid again on every visit.** At 1280 it is
     6.3 s cold and 6.7 s warm, on a phone 11.7 s and 10.0 s. Cached bytes
     do not help it. A warm visit is still 15.3 s to working at 1280, and
     23.1 s on a phone (this box, load 30 to 103).
  2. **Server-made site pages are cached for only 30 s.** After a minute
     with no visitor, the profile's first byte takes 1.94 s and a model
     page's 0.93 s. The model page's main picture is a 240 KB PNG; as WebP it
     would be 35 KB.
  3. **Big models stall a frame.** On 75969-1 (925 parts) in the browser,
     an orbit's worst frame is 1,008 ms and Select all is 195 ms. On the
     desktop, Orthanc's Select all is 542 ms and a part swept over 75969-1
     worst 296 ms.
- **The worst rough edges a person meets:**
  - a set's own version opens at its last step, and Next does nothing;
  - Ask the builders sits on "Asking…" for over a minute under "Working
    out its steps for the link";
  - Full's Share is 18 controls that spill over the menu bar;
  - the site has three names for the way into the studio and three or four
    yellow buttons on one phone screen;
  - every feed card carries seven controls and an empty "Nothing said yet"
    prompt.
- **What round twelve fixed holds.** Re-walked today, these are gone:
  - two notices on a phone;
  - a set in Simple without its steps;
  - Build it's 19 author controls;
  - Simple's Share opening Full's form;
  - Ask splitting a typed question;
  - Find a command missing by finger;
  - a phone's step framed on one wall.

  R with no room still puts the part in your hand.
- **Plan: eighteen units in three waves.** Wave 1 is **stepstart,
  sharefull, pagecache, feedcards and firstvisit**. **startcut**, the
  compile on every visit, ranks second and leads wave 2: it shares
  `src/main.gd` with two running units.

## Where round twelve's units stand

Read from APP_UX12's table, `git log origin/main` (`2811485eb`) and the tail
of `bench/results/lead-2026-11-05/queue.md`:

| # | unit | where | its bar, as it ended |
|---|---|---|---|
| 1 | phonefit | live as iphonemem (rel-m365) and phonefit2 (rel-m367), then phonefeel, phonespeed2 and phonesizes2 (rel-m372) and phonewalk (rel-m376) | **not met:** 0 crashes in 22 WebKit visits, but Wasm 339 MB (bar 300) and Pss about 1.6 GB (bar 1.2); the live 45-of-50 iOS count was never read |
| 2 | phonechrome | live, rel-m366 (pcfinish) | met: 390 29/29, 820 25/25, notices 47.7 pt |
| 3 | follower | live, rel-m366 | met: 19 controls down to 6, 79% of the screen at 820 |
| 4 | ldrawnew | live, rel-m366 | met: 379 of 379 found, first screen +0.27% |
| 5 | sharesimple | live, rel-m369 (`2b97b4229`) | met |
| 6 | pagetools2 | **parked** after ptrev5's third FIX FIRST (owner's choice) | not met |
| 7 | buildalong | live, rel-m370 (`526c972df`) | met: speech in 50 to 209 ms |
| 8 | mcpreach6 | never run | carried: **mcpreach6** |
| 9 | turnplace | never run (waited on the parked let-go line) | carried: **turnplace**; R with no room is still true today |
| 10 | ownparts | never run | left out this round (few people have many own parts) |
| 11 | sitewalk4 | live, rel-m370; pillroom and pillroom2 follow in rel-m377 | met: 0 of 29 touch targets small |
| 12 | bags | never run (waited on pagetools2) | carried: **bags**, now without page tools |
| 13 | onlythese | never run | carried: **onlythese** |
| 14 | pilescan | never run | carried: **pilescan**, measured first |
| 15 | simplemore3 | live, rel-m368 (smrev2 SHIP) | met; Simple goes on as simplegrow (Mirror's third try, simplegrow5b, is running) |
| 16 | design52 | lever NO-GO; its leak fix live in rel-m367 | 0 leaks met. design55 judged +51 overall but its checks are red, so design56 is running |
| 17 | snot30 | NO-GO; Brickify live to round 50 (rel-m375); rounds 51 to 53 NO-GO | snot54 next |
| 18 | photoreal42 | GO, live rel-m367; rounds 66 and 67 live, 68 to 74 NO-GO | the realism line is paused by the lead |

**The behinds named in round twelve:**
1. Phones against the native builders: **narrower.** The crash is gone and
   five clunk rounds are live, but the memory budget is unmet and a first
   visit is 19 to 40 s.
2. Motion and Technic against Kinebrick: **unchanged.** kinefuncs2 is the
   owner's choice and Pybricks is parked.
3. Parts against StudWorx: **closed** (rel-m366).
4. The booklet against StudWorx: **unchanged**, parked.
5. `.io` for Studio: **unchanged**, parked.
6. Prices against Studio: **unchanged**; they need the owner's BrickLink
   keys.
7. A pile scanned into the collection: **unchanged**, never run.
8. Read aloud against Tumbly: **closed** (rel-m370).

**Live now:** rel-m376 (`2811485eb`). **Staged:** rel-m377 from `pre261`
`0fd4d0b8b`. It carries:
- the Parts sheet in two short frames;
- the model card's tools on touch or hover;
- a lift half as long;
- Replace… opening Like this.

**Running:**
- **design56:** `src/ai/assistant.gd`, `faces_finish.gd`, `style.gd`,
  `surface_pass.gd`, `src/net/command_socket.gd`.
- **liftframe3:** `src/main.gd`, `src/render/brick_world.gd`,
  `floor_layer.gd`, `src/assembly/assemblies.gd`, `inventory.gd`,
  `model_size.gd`, `src/ui/outliner.gd`, `status_bar.gd`.
- **simplegrow5b:** `src/ui/simple_layer.gd`, `part_boxes.gd`,
  `src/assembly/builder.gd`, `mirror.gd`, `src/main.gd`.
- **showcase4:** no app code.

**Waiting:**
- **fullwalk2:** `shell.gd`'s `_replace`, `parts_bin.gd`, `phone_shell.gd`,
  and the paint and selection paths.
- **togetherred:** Build together's per-frame path.

## How it was made

- **The web**, on the rel-m376 preview, through `heavy`. Each signed-in run
  held a slot of the live database's lock (`live_db.sh`), on throwaway
  accounts minted by the password grant and deleted after.
  - **The walk** is round twelve's `walk.mjs`, its Find and Open recent
    routes moved to More's tiles on touch. It ran at Chromium 1280 x 800
    (walks 1, 2, 3 and p, whole) and 390 x 844 (walks 1 and 2, and walk 3
    to the paste across tabs).
  - **The tablet and WebKit as an iPhone never started.** They were held
    first in `heavy` and then on the lock behind rel-m377's release checks.
  - **The studio's start** was read by `load_check.mjs`: 3 cold and 3 warm
    loads at 1280 and `--phone`.
  - **A person's acts** were timed by a small script (`perf/acts.mjs`):
    place, lift, paint and orbit on the car, fenced to the GPU.
  - **Big models in the browser** are the release's own frames check on
    this build (75969-1, 1400 x 900).
- **The site:**
  - signed out, its pages' bytes, first-byte times and cache headers by
    curl;
  - its pictures from rel-m376's own site check (real data, 12-04).
  - The phone-profile vitals (LCP, INP, CLS) and the other sites' pictures
    waited 90 minutes in `heavy` without starting and were stopped. The
    script is ready: `site/run.sh`.
- **The desktop studio**, from a locked snapshot of `pre261` (`uxplan13-snap`
  at `0fd4d0b8b`, its import copied from rel-m377's tree of the same content
  and checked current), one app at a time through `gpu`:
  - `cadtask_frames` on 75969-1 and Orthanc at 1400 x 900;
  - `simplemore_probe` at 390 x 844 (4 FAIL, below) and at 1280 x 800
    with a mouse (all 103 checks passed).
  - Full's walk (`appux_walk` round 8) did not start. As in round twelve,
    the snapshot's copy of its header names no command for `probe.sh`.
    Full was walked in the browser at 1280 instead, the same studio built
    for the web.
- **The connector walk did not run.** Its first start waited an hour for
  the live database's lock, held by rel-m377's preview checks, and gave up
  (exit 75). Its second was queued too late for the bound and was stopped.
  Round twelve's three connector tasks (150 calls, every model standing) and
  their guesses stand; **mcpreach6** carries them. The prompts and script
  are ready: `mcp/prompts.txt` (a London bus, its edit, a motorised Ferris
  wheel) and `run_mcp.sh`.
- **The field** came from each tool's own pages, read on 5 December 17:06 to
  17:20Z. Copies are in `bench/results/uxplan13-2026-12-05/sources/`
  (`sources.txt`).
- **The box** ran at loads of 30 to 103 for the whole round. Seconds are
  this box's at that load, not a phone's; counts and bytes are not
  stretched.

## The web: what a person meets

Pictures are in [img/appux13/](img/appux13/). The runs' files are in
`bench/results/uxplan13-2026-12-05/web/` (`c1280/`, `c390/`).

**How long the studio takes:**

| | first visit, to controls | a set's own version | return visit | walk 3's visit |
|---|---|---|---|---|
| Chromium 1280 (walk) | 15 s | 19 s | 29.7 s | 37.9 s |
| Chromium 390 (walk) | 19 s | 21 s | 126 s | 148.5 s |
| `load_check` 1280, to interactive | 22.4 s cold | — | 15.3 s warm | — |
| `load_check --phone`, to first frame | 40.4 s cold | — | 23.1 s warm | — |

Round twelve's walk read 35 s at 1280 and 45 s at 390 for a first visit, at
loads of 55 to 104. These are not a regression measure.

**Where `load_check`'s seconds go** (medians, cold / warm):

| | engine banner | compile | catalogue | interface | first frames | load |
|---|---|---|---|---|---|---|
| 1280 | 6.3 / 2.1 s | 6.3 / 6.7 s | 1.1 / 1.1 s | 1.4 / 1.7 s | 5.7 / 2.4 s | 30 to 53 |
| phone | 9.2 / 3.3 s | 11.7 / 10.0 s | 1.7 / 1.9 s | 4.2 / 2.5 s | — | 80 to 103 |

- A first visit fetches 18.4 MB; a warm one fetches 0 MB. The largest files
  are the engine's Wasm (6.90 MB), the data pack (5.54), `index.pck` (2.92)
  and the rest of the parts (2.56).
- The main thread's own CPU is about 9.9 s at both sizes. Past that, the
  wall clock is the box's load.
- The compile is the one phase a cache does not shorten. rel-m375's own
  preview check, at a load of 3.8, read 10.5 s cold with a 2.8 s compile.

**Frames while building**, the app's own work per frame (the frame less its
time in WebGL), p50 / p95 / worst:

| act, 1280 by mouse, the car (61 parts) | app work | to what shows (fenced) | load |
|---|---|---|---|
| orbit | 18.3 / 94.8 / 124 ms | 2.1 to 3.0 s | 86 to 93 |
| place (the sweep; the put's frame) | 20.9 / 108 / 121; put 59 to 94 ms | 0.8 to 1.6 s | 84 to 90 |
| lift (the lift's frame; the carry) | 81 to 109 ms; 13.6 / 60.7 / 63 | 0.48 to 0.77 s | 70 to 76 |
| paint, 2 parts | 18.8 / 42 / 42 ms | 0.38 to 0.75 s | 65 |
| paint, all 61 | 32.4 / 44 / 44 ms | 0.66 to 0.75 s | 67 |

- At 390 by finger, an orbit of the car read 7.1 / 80.8 / 148 ms.
- 75969-1 in the browser (the release's frames check on this build,
  1400 x 900):
  - orbit 22.5 / 42 / 76.9 ms of the app's work, with a worst whole frame
    of 1,008 ms;
  - Select all, one frame of 194.6 ms;
  - a step of the timeline, at worst 86 ms.
- Lift on 61 parts still holds a frame of 81 to 109 ms. liftframe3 is on
  it.

**The desktop**, the snapshot through `gpu` at 1400 x 900 (median / worst
whole frame, load 37 to 64):

| | orbit | place | Select all | delete | a step | idle | open |
|---|---|---|---|---|---|---|---|
| 75969-1 (925 parts) | 35.7 / 269 ms | 35.1 / 296 ms | 36.3 / 150 ms | 33.0 / 188 ms | 27.7 / 112 ms | 24.3 / 50 ms | 3.13 s |
| Orthanc (9,429 parts) | 36.1 / 218 ms | 40.4 / 170 ms | 50.0 / **542** ms | 49.5 / 145 ms | 44.9 / 216 ms | 36.1 / 99 ms | 3.14 s |

**Round twelve's rough edges, re-walked:**

| round 12 | today |
|---|---|
| 2, two notices over a phone's view | gone on the phone; at 1280 two pills still sit over the view ("Winter village · 27 days left" and "Show the assistant") |
| 3, a set in Simple shows none of its steps | gone |
| 4, Build it's 19 author controls | gone: 6 |
| 5, Simple's Share opens Full's form | gone |
| 6, Ask splits a typed question | gone: the text is kept whole |
| 7, R with no room puts the part in hand | **still true**, and a colour typed next does nothing ([picture](img/appux13/r_no_room_1280.png)) |
| 11, Find a command by finger | gone: in More, 2 taps |
| 13, a phone's step framed on one wall | gone |
| 12 (tablet), 1, 8, 9, 10 | not in this walk |

**The rough edges now, worst first:**

1. **A set's own version opens at its last step.** 346-2's version opened
   at "Step 11 of 11", and Next did nothing. On the phone Next stays lit at
   the end. A person who wants to build it starts by hunting for step 1.
   This happened at both sizes.
   ![](img/appux13/set_last_step_1280.png)
2. **Ask the builders hangs.** At 390 the panel said "Asking…" for over a
   minute, under "Working out its steps for the link, and testing it…". The
   question's box is scrolled to its end, so it reads "es the white 1 x 2
   go at this step?". This was at load 100; at 1280 the ask was answered.
   ![](img/appux13/ask_stuck_390.png)
3. **Full's Share is a long form:**
   - at 1280, about 18 controls, the panel drawn over the menu bar and
     toolbar
     ([picture](img/appux13/share_full_1280.png));
   - on a phone, checkboxes a few points wide, the Licence field cut off,
     and Publish, Share progress and Enter greyed under the fold
     ([picture](img/appux13/share_full_390.png)).
4. **The phone's return visit took 126 s.** Its Continue tile drew a
   broken house, and the console logged "Lambda capture at index 0 was
   freed" at that moment. At a load near 100, so the time is not judged;
   the tile and the error are.
   ![](img/appux13/return_tile_390.png)
5. **A first visit at 1280 lands in Full, on an empty Untitled plate.**
   - What a newcomer sees: 64 red part tiles and "Show the assistant".
   - Simple's start (Describe it, Start from a picture) is not offered.
     The phone gets a welcome sheet, but it has no header and one empty
     gallery picture.
   ![](img/appux13/studio_first_1280.png)
6. **Simple's first open on a phone:**
   - the tray's tiles are drawn empty, then fill;
   - no tile has a name at any size;
   - the empty plate offers Start from a picture, with a "new model" pill
     over it.
   ![](img/appux13/simple_first_390.png)
7. **The phone's colour sheet** is 70 or more unnamed swatches over the
   model.
   ![](img/appux13/colour_sheet_390.png)
8. **An official set first says "9 parts float; leans past what holds
   it"**, then a moment later "stands up" (346-2 at 1280).
9. **Phone Full shows "Parts" and "More" twice**, and the hints wrap over
   the view. **Simple's step strip** is cramped, with cell 10 hidden.
10. **At 1280 the hint "Drag a brick onto the model…"** sits over the model
    in a set's version, and two pills sit over the view in Simple.
    ![](img/appux13/simple_pills_1280.png)
11. **Simple's Share on a phone** is a full-screen sheet with its bottom
    half empty, then a long "Not marked Tested" paragraph.
12. **The desktop's Simple at 390** (`simplemore_probe` on the snapshot): a
    1 x 8 dragged out of the sheet and let go over the plate put nothing,
    4 FAILs. This was at load 59 and is not traced: the probe may predate
    the tray's most-used-first order. At 1280 with a mouse all 103 checks
    passed. It goes to phonesheets' bar as a re-check.

fullwalk's leftovers (12-04, a newcomer in Full; its fixes are staged in
rel-m377) are still open:
- a colour chosen with a part selected paints nothing;
- no Red or Blue swatch is seen;
- one click on a set's 3004 selects 149;
- no New step;
- Replace is unreached on touch;
- Publish is silent for 2.5 s.

These are **fullwalk2**'s brief.

## The site: fast, obvious, beautiful

Pictures are from rel-m376's own site check of 12-04 (real data). The files
are in `bench/results/uxplan13-2026-12-05/site/`.

**What a first visit costs**, signed out, by curl from this box (no
throttling; compressed bytes; only what each page's HTML asks for):

| page | first byte, cached / not | KB | JS KB | image KB | requests |
|---|---|---|---|---|---|
| home | 137 / 215 ms | 421 | 125 | 231 | 27 |
| a model (`/m/j4cZU8nYT4`) | 155 / 930 ms | 677 | 170 | 422 | 35 |
| gallery | 143 / 429 ms | 231 and cards | 124 | 48 and cards | 22 and data |
| a profile (`/u/brickmanbill`) | 145 / 1,940 ms | 280 | 112 | 89 | 25 |
| Talk | 143 / 702 ms | 333 | 129 | 120 | 27 |
| docs | 140 / 138 ms | 280 | 92 | 129 | 18 |

**Not measured:**
- LCP, INP and CLS on a mid phone;
- Reddit's and Printables' pages beside ours (Reddit answers curl with a
  script challenge, Printables with 403).

pagecache's bar measures all of these first, at the same moment as the two
sites.

**The top costs:**
1. **The model page's main picture** is `/m/<id>.cutout.png`, a 240 KB PNG
   at 1200 x 630, high priority, one size for every screen. The same
   picture as WebP is 35 KB, or 22 KB at 800 px. Set pages already use
   `.cutout.webp`.
2. **Server-made pages are cached for 30 s** (`s-maxage=30,
   stale-while-revalidate=30` in `api/share.js` and `api/people.js`). After
   a minute with no visit, the next visitor waits on the server: 1,940 ms
   on the profile, 930 ms on a model.
3. **`site.css` (49 KB compressed) blocks the first paint on every page**,
   and `directory.css` (24 KB) is added on the model, profile and Talk
   pages. Both are sent with `max-age=0`, so a return visit asks again.
4. **Signed out, every page still loads the sign-in code.** `follow.js`
   imports `card.js` (81 KB) and `account.js` (65 KB, the sign-in dialogs),
   three imports deep with no preload. The model page adds `composer.js`,
   which imports `home-feed.js`.
5. **Decoration:** `mark-turn.webp` (47 KB) turns the header's mark on
   every first visit. The docs front's `index-window.webp` is 81 KB with
   `max-age=0`.

**What looks amateur, crowded or unclear**, worst first:
1. **Three names for one door:** "Open the app", "Start building, free" and
   "Open in the studio". On a feed card the yellow button is Open in the
   studio; on a model page it is Build it. A visitor has to guess which one
   matters.
2. **Three or four yellow buttons on one phone screen:** Join in (the beta
   bar), Open the app, Share yours, and the yellow challenge banner.
   ![](img/appux13/gallery_phone_yellows.png)
3. **Feed cards are crowded.** Each card carries:
   - seven controls: like, comment, share, Open in the studio, Remix,
     Build it and Parts;
   - "Nothing said yet. Say the first thing." and "Add a comment".

   The phone's home is 8,247 px, about ten screens, for three models and
   one thread.
   ![](img/appux13/home_feed_phone.png)
4. **The home's challenge panel is stretched** to its row's height, with
   about 300 px empty inside its yellow edge.
   ![](img/appux13/home_challenge_1280.png)
5. **Gallery cards do not line up.**
   - One card's two bold lines of "Moves: steering, turntable, boom…" push
     its row of icons below its neighbours'.
   - All 16 cards show "♡0 💬0 ⑂0", which reads as a dead site.
   ![](img/appux13/gallery_cards_1280.png)
6. **"With your Claude ▾" sits beside the studio's button** on a model page
   with no word on what it does, what it costs or whether it needs an
   account.
   ![](img/appux13/model_page_1280.png)
7. **The beta bar reads like a debug strip:** three pills in three styles
   across the top of every page, the first 48 px of a phone.
8. **Docs on a phone:**
   - two search controls on one screen;
   - a "Ctrl K" hint on a touch screen;
   - an eyebrow label the design system's page head forbids.

**Beside the best:**
- BrickLink, Rebrickable and Mecabricks are not prettier. Each is denser
  and older.
- The gap is to Printables and MakerWorld. There, one primary action is
  clear on each page, cards are quiet (a picture, a title, one count), and
  an item page leads with its picture. A site that is "the best ever
  encountered" has to win on calm, not on more controls.

## What the field shipped since 29 November

The full list with sources is under the scorecard in
[COMPETITIVE.md](COMPETITIVE.md).
- **Studio 2.26.11_1** (1 Dec) removed Build Together from every version.
  It also has truer Lavender and Nougat colours and security fixes; there
  are no new parts.
- **Kinebrick Studio 0.6.1 to 0.6.4** (29 to 30 Nov):
  - Connect picks a point for you, and Tab steps through a part's points;
  - a universal joint holds its two halves;
  - an Auto detail setting;
  - 721 of 1,223 functions working;
  - 60 fps at rest on its two largest models.
- **LeoCAD's** 2 December test build snaps axles into blind bores, and
  fingers and boxes. It has no collision and no release.
- **StudWorx 2026-11-29** made four small fixes.
- **Stackable 1.4.1** fixed a freeze.
- **LDraw** has had no update since 2026-11.
- **BrickBench** is unchanged: GPT-6 Astra 1297, GPT-6.1 Sol 1293, Claude
  Opus 5.5 1249, BrickWright (Astra) 1136, Claude Opus 5 1101.
- **New, none a column:**
  - **BrickBuilder AI** exports illustrated booklets in the browser, and
    sells kits of a design's parts priced for only what your earlier
    orders lacked.
  - **Brick Workshop** (iOS 1.5.0, 2 Dec) turns a 3D file into a brick plan
    layer by layer. It shows which of 300 or more designs your bricks can
    build, and takes off the bricks you use.
  - **BrickWright's Claude skill** (1 Dec) checks a chat's `.ldr` for
    overlaps and loose parts.
  - **Brickability** reads a booklet to a screen reader, and on Android its
    camera names a piece.
  - **LEGO Play** adds guided building.

## Past parity: what no tool has

Judged by how many builders would reach for it, and how often:

1. **Build something new from what you own (onlythese).**
   - A person's Claude designs using only a set's parts, or the
     collection's. Every part is checked by number and count, and a swap is
     named.
   - The field has moved toward it. Brick Workshop shows which ready-made
     designs your bricks can build, and BrickBuilder AI sells the parts you
     lack. Neither designs a new model checked against what you own.
   - The highest-value new feature: every set owner meets it. Rank 14,
     wave 3, after design56 frees `assistant.gd`.
2. **Live co-editing, now Brickworks' alone.**
   - Studio removed Build Together on 1 December.
   - Nothing to build, but the site should say it where a visitor looks:
     the home's ad, the docs and a model page's Build together. That goes to
     onecta's bar.
3. **Numbered bags (bags).** No CAD tool or booklet maker numbers bags,
   which a MOC designer who sells instructions does by hand. It no longer
   waits on the parked page tools: a bag row in the steps and a bag's parts
   list. Rank 16.
4. **A pile scanned into the collection (pilescan).** The phone builders
   have it, and Brick Workshop takes off bricks as they are used. It is
   worth it only if the camera counts well enough, so it is measured first.
   Rank 17.
5. **Kept and still unique here:**
   - a person's own Claude designing through 80 tools, every brick checked;
   - "Where does this part go?" from a photo;
   - Ask the builders at a step, with the part lit;
   - Stress, Lift and Swing;
   - steps read aloud, ticked and lit.

## The gaps and the features, by value to a person building

| rank | what | kind | who meets it |
|---|---|---|---|
| 1 | a set's version opens at its last step; Next dead | rough edge | everyone who builds a set or shared model |
| 2 | the compile on every visit: 15 to 23 s warm, 22 to 40 s cold | performance, behind (Phones) | every visitor, every visit |
| 3 | Ask hangs; Full's Share is 18 controls over the menu bar; the phone's sheet clipped | rough edge | every share and every ask |
| 4 | site pages: a 30 s cache, a 240 KB PNG, sign-in code signed out | performance | every site visitor |
| 5 | feed and gallery cards crowded, misaligned, all zeros | beauty | every site visitor |
| 6 | a newcomer's first screen: Full on an empty Untitled plate; empty tiles; a pill over the start | intuitive | every first visit |
| 7 | fullwalk's six: paint with a selection, swatches, 149 selected, New step, Replace on touch, Publish silent | intuitive | every Full builder |
| 8 | one name and one yellow button for the way in; the beta strip; "With your Claude" unexplained | intuitive, beauty | every site visitor |
| 9 | big-model frames: a 1 s orbit frame, Select all 195 to 542 ms | performance | builders of big models |
| 10 | the phone's return visit and its broken Continue tile | performance, rough edge | every returning phone visitor |
| 11 | R with no room (carried twice) | rough edge | every builder, daily |
| 12 | the phone's sheets: 70 unnamed swatches, Parts and More twice, a cramped strip | intuitive, beauty | phone builders |
| 13 | "9 parts float", then "stands up" | rough edge | everyone opening a set |
| 14 | build something new from what you own | past parity | set owners |
| 15 | the connector's guesses (round twelve's walk) | rough edge (MCP) | every person's Claude |
| 16 | numbered bags | past parity | MOC designers |
| 17 | a pile scanned into the collection | behind (Collection) | phone builders |
| 18 | Simple's next rung: a part on its side, hinges | owner's direction | first-timers |

**Left out, as the brief says:**
- payments and desktop downloads;
- BrickBench submissions;
- new languages (de, fr and es are kept whole);
- provider API keys;
- `.io` into Studio, two-builder booklets and Pybricks;
- suggested edits and faster Lift and Swing (modecopy);
- kinefuncs2 and page tools (the owner's);
- ownparts (few people meet it).

## The units

Eighteen rows: fifteen to build and three continuing tracks, in three
waves. Each unit runs in its own worktree off the next stage.

**The shared registries.** A unit adds its own lines in a block of its own
and changes no one else's:
- `src/ui/shell.gd`'s `_define` and `MENUS`;
- `src/ui/keymap.gd`'s `PRESET_KEYS`;
- `src/net/app_tools.gd`'s `COMMANDS`, `GUIDE`, its tool list and its
  dispatch;
- `tools/mcp_tools.json`;
- `src/ui/language.gd`'s tables and `locale/*.po`, each new word in German,
  French and Spanish;
- `tools/suite/*.txt`;
- `tools/release/preview_checks.sh`;
- `web/site.css`: a unit adds its own block at the end and edits only its
  own selectors.

**Units that change a model's parts or write the model file or the
collection** each get one independent review before they merge, and attack
their own save path first:
- **fullwalk2:** paint and selection change parts' colours;
- **turnplace:** a turn in place moves a part;
- **bags:** a bag line in the model file;
- **pilescan:** the collection.

**stepstart** keeps a step remembered in the app's own settings, never in
the model file; its review checks that an open with nothing changed keeps
every byte.

**The files the carried units own.** Nothing below touches them before
that unit merges, beyond the registries:
- **design56:** `src/ai/`;
- **liftframe3:** `src/render/brick_world.gd`, `src/main.gd` and the
  assembly indexes;
- **simplegrow5b:** `simple_layer.gd`, `part_boxes.gd`, `mirror.gd`,
  `builder.gd` and `src/main.gd`.

| # | unit | rank | size | risk | wave, and what it waits on | files it owns | bar |
|---|---|---|---|---|---|---|---|
| 1 | **stepstart** | 1 | S | low | 1 | `src/ui/steps_bar.gd`, `src/ui/build_mode.gd`, the step a model opens at (wherever it is set; `main.gd`'s open only by a one-line call into steps_bar) | below |
| 2 | **startcut** | 2 | L | high | 2, after liftframe3 and simplegrow5b merge (`main.gd`) | the web start: `src/main.gd`'s loads, `src/boot/`, `tools/export.sh`'s packing, `tools/web/start_closure.py` | below |
| 3 | **sharefull** | 3 | M | medium | 1 | `src/ui/share_panel.gd` | below |
| 4 | **pagecache** | 4 | M | medium | 1 | cache headers and the cutout in `api/share.js` and `api/people.js`, `vercel.json`'s headers, `web/follow.js`, `web/account.js`'s loading | below |
| 5 | **feedcards** | 5 | M | low | 1 | `web/home-feed.js`, `web/card.js`, their block of `site.css` | below |
| 6 | **firstvisit** | 6 | M | medium | 1 | `src/ui/studio_start.gd`, `src/ui/simple_start.gd`, `src/ui/model_bar.gd`'s pill | below |
| 7 | **fullwalk2** | 7 | M | medium | 2, after stepstart (New step) | the lead's brief: `shell.gd`'s `_replace`, `parts_bin.gd`, `phone_shell.gd`, the paint and selection paths | below; a review |
| 8 | **onecta** | 8 | S to M | low | 2, after pagecache (`api/share.js`) | `web/_shell.html`, `web/betabar.js`, `web/model-page.js`, the model page's buttons in `api/share.js`, `tools/docs_site.py`'s phone head | below |
| 9 | **bigframes** | 9 | M | medium | 2, after liftframe3 (`brick_world.gd`, `outliner.gd`) | Select all's frame, an orbit's long frame, the sweep's worst frame: where the trace leads, in `src/render/` and the selection's outline | below |
| 10 | **returnvisit** | 10 | M | medium | 3, after startcut (`main.gd`) | the Continue tile's picture (`main.gd`'s thumbnails, moved to its own file), the return visit's path | below |
| 11 | **turnplace** | 11 | S to M | medium | 2 | the turn in `src/ui/edit_verbs.gd`; a colour picked while a part is in hand | below; a review |
| 12 | **phonesheets** | 12 | M | low | 3, after fullwalk2 (`phone_shell.gd`) and simplegrow5b (`simple_layer.gd`) | the phone's colour sheet and More in `phone_shell.gd`; Simple's tray tiles and step strip in `simple_layer.gd` | below |
| 13 | **stablesay** | 13 | S | low | 1 or 2, any free slot | `src/assembly/stability.gd`'s first verdict | below |
| 14 | **onlythese** | 14 | M | medium | 3, after design56 (`assistant.gd`) | a parts pool in the design check (`src/ai/assistant.gd`'s check); "Build something new from this" on a set's page | below |
| 15 | **mcpreach6** | 15 | S to M | low | 2 | APP_UX12's mcpreach6: `figure_tool.gd`'s lookup, the answers of `edit_model`, `simulate_mechanism`, `lay_flex`, `replace_parts`; `claude_tab_view.gd` | APP_UX12's bar, plus this round's connector walk (`run_mcp.sh`) 0 stalls |
| 16 | **bags** | 16 | M | medium | 3, after stepstart (`steps_bar.gd`) | new `src/assembly/bags.gd`; a bag row in `steps_bar.gd`; a bag's page in `booklet_maker.gd`; `edit_steps bags` | APP_UX12's bar; a review |
| 17 | **pilescan** | 17 | M to L | high | 3, measured first | new `src/collection/pile_scan.gd`; a pile's row in `collection_dialog.gd` | APP_UX12's bar; a review |
| 18 | **simplegrow6** | track | M | low | after simplegrow5b | `src/ui/simple_*.gd` | SIMPLE_MORE rung 5 or 6 in 2 taps or fewer, nothing shown always, Simple's pairs 0 FAIL beside `pre261` at 390 and 1280 |

Tracks beside the units, as the lead runs them: design56 and its next
round, snot54, and realism when the lead unpauses it.

**Which can run at once.** At most five units run at a time.
- **Wave 1** is five: stepstart, sharefull, pagecache, feedcards and
  firstvisit. None shares a file beyond the registries. stablesay goes at
  any free slot.
- **Wave 2:**
  - startcut once liftframe3 and simplegrow5b merge;
  - fullwalk2 once stepstart merges;
  - onecta once pagecache merges;
  - bigframes once liftframe3 merges;
  - turnplace and mcpreach6 at any free slot.
- **Wave 3:**
  - returnvisit once startcut merges;
  - phonesheets once fullwalk2 and simplegrow5b merge;
  - onlythese once design56 merges;
  - bags once stepstart merges;
  - pilescan, measured first.

### The units in full

Each block is a brief the lead can paste after the common rules.

**1. stepstart (rank 1).**
- **Why:** a set's own version opened at "Step 11 of 11", Next did
  nothing, and on a phone Next stayed lit at the end. A person who opens a
  set to build it starts by hunting for step 1. It happened at 1280 and 390
  ([picture](img/appux13/set_last_step_1280.png)).
- **Task:**
  - Reproduce on 346-2's own version and 5 more sets, at 1280 and 390.
  - Find where the step a model opens at is set, and open a set at step 1.
    A model the person has built from before reopens at the step they left
    it, kept in the app's settings, never in the model file.
  - At the last step, Next is off, and it says "Done" or offers the next
    sub-model.
  - fullwalk's "no New step" is here too: New step beside the step
    controls, one undo.
- **Bars:**
  - 6 of 6 sets open at step 1, and Next moves to step 2;
  - at the last step Next is disabled at 390 and 1280;
  - a reopened model returns to its last step;
  - New step adds one step and undoes in one;
  - opening and closing with nothing changed keeps every byte of the file;
  - `follower_probe` and the step tests 0 FAIL beside `pre261`;
  - pictures at 1280 and 390.

**2. startcut (rank 2).**
- **Why:** the studio compiles its first screen's scripts on every visit.
  At 1280 that is 6.3 s cold and 6.7 s warm; on a phone, 11.7 s and 10.0 s.
  A return visit is still 15.3 s to working at 1280 and 23.1 s on a phone.
  The bytes are cached; the compile is not. This is the one cost every
  visitor pays every time.
- **Task:**
  - Measure first, at equal load, by `start_abba.mjs`.
  - Read what memory `brickworks-web-load` records was tried (lazystart,
    webstart2 to webstart16) before choosing.
  - Find whether the compiled scripts can be kept across visits, for
    example tokenised or compiled scripts in the pack, or a cache in
    IndexedDB keyed by the build.
  - Find whether the first screen's closure can shrink by a third, as
    webstart2 found it must for a 4 s warm start.
  - Build the one that measures; NO-GO with numbers if neither does.
- **Bars, by `start_abba.mjs` against `pre261`, 6 ABBA blocks at a load of
  30 or less:**
  - the warm visit's compile ×0.5 or better;
  - warm interactive ×0.75 or better at 1280 and `--phone`;
  - cold no worse;
  - the phone's peak Pss no higher (WebKit as an iPhone 13);
  - `phonewalk_flow`, `load_check` and `studiostart_flow` 0 FAIL.

**3. sharefull (rank 3).**
- **Why:**
  - At 390, Ask the builders said "Asking…" for over a minute under
    "Working out its steps for the link", its box scrolled so that it read
    "es the white 1 x 2 go at this step?".
  - Full's Share at 1280 is about 18 controls drawn over the menu bar.
  - On a phone its checkboxes are a few points wide and the Licence field
    is cut off.
  - Pictures: [ask](img/appux13/ask_stuck_390.png),
    [1280](img/appux13/share_full_1280.png),
    [390](img/appux13/share_full_390.png).
- **Task:**
  - Ask goes at once and says so. The link's step work never holds the ask,
    and a failure is said in words.
  - Full's Share shows the link, Publish and at most six more, with the
    rest under "More options". It lies under the toolbar, never over it.
  - On touch every control is 44 points or more, and the box shows its
    question from the start.
- **Bars:**
  - Ask is answered, or refused in words, within 10 s at 390 and 1280,
    measured at the same moment against `pre261`'s preview;
  - 8 controls or fewer before More options at 1280, and 0 pixels over the
    menu bar;
  - 0 controls under 44 points at 390;
  - `askhelp_probe` and `share_probe` 0 FAIL;
  - de/fr/es lines whole.

**4. pagecache (rank 4).**
- **Why:**
  - Server-made pages are cached 30 s, so after a quiet minute a profile's
    first byte takes 1.94 s and a model's 0.93 s.
  - A model page's main picture is a 240 KB PNG (35 KB as WebP).
  - `site.css` and `directory.css` block the paint and are re-asked on
    every visit (`max-age=0`).
  - Signed out, every page loads the sign-in dialogs (`account.js`, 65 KB)
    through `follow.js`, three imports deep.
- **Task:**
  - Measure first: LCP, INP, CLS, first byte and bytes on a mid phone
    (`site/run.sh`, Chromium at 412 x 915, CPU ×4, slow 4G) for home, a
    model, the gallery, a profile, Talk and docs. Measure them at the same
    moment as Reddit's r/lego and Printables' item and profile pages.
  - Then:
    - serve shared pages from the CDN for minutes, stale while it
      revalidates, with counts and likes refreshed by the page;
    - make the cutout WebP at the screen's size;
    - give `site.css` and `directory.css` hashed names and long caching;
    - load `account.js` only on a sign-in;
    - preload the module chain.
- **Bars:**
  - LCP 2.5 s or less on all six pages at the 75th centile of 5 runs;
  - INP 200 ms or less; CLS 0.05 or less;
  - first byte under 300 ms after 10 minutes idle;
  - the model's main picture 50 KB or less at 412 px;
  - a signed-out first visit's JS 30% or more lighter;
  - a like or comment shown to its author at once;
  - `site_check`, `model_page_flow`, `homefeed_flow` and `design_flow`
    0 FAIL.

**5. feedcards (rank 5).**
- **Why:**
  - Each feed card carries seven controls and an empty "Nothing said yet.
    Say the first thing." with "Add a comment". The phone's home is
    8,247 px for three models and a thread.
  - The challenge panel is stretched, with 300 px empty.
  - Gallery cards' icon rows do not line up, and "♡0 💬0 ⑂0" on all 16
    reads as a dead site.
  - Printables and MakerWorld show a picture, a title and one count.
  - Pictures: [feed](img/appux13/home_feed_phone.png),
    [challenge](img/appux13/home_challenge_1280.png),
    [gallery](img/appux13/gallery_cards_1280.png).
- **Task:**
  - A card shows its picture, title, maker, Open in the studio and an
    overflow (Remix, Build it, Parts, share).
  - The comment prompt shows only when a card has comments or on hover or
    focus.
  - Zero counts are hidden.
  - Every card in a row keeps its icon row at one height.
  - The challenge panel sizes to its content.
- **Bars:**
  - 4 or fewer controls on a card at rest at 390 and 1280;
  - the phone's home shows 2 or more builds in its first two screens;
  - icon rows within 1 px in every gallery row at 1280 and 820;
  - 0 cards showing a 0;
  - the challenge panel's empty height under 40 px;
  - `homefeed_flow`, `library_site_flow`, `design_flow` and `a11y` 0 FAIL;
  - pictures at 1280, 820 and 390 in both themes.

**6. firstvisit (rank 6).**
- **Why:**
  - At 1280, a first visit lands in Full on an empty Untitled plate, with
    64 red part tiles and "Show the assistant". Simple's start (Describe
    it, Start from a picture) is not offered.
  - The phone's welcome sheet has no header and one empty gallery picture.
  - Simple's empty plate offers one way, with a "new model" pill over it,
    and its tray tiles are drawn empty, then fill.
  - Pictures: [1280](img/appux13/studio_first_1280.png),
    [390](img/appux13/simple_first_390.png).
- **Task:** a first visit at any size shows one welcome. It has a header
  and three named ways in: Describe it, Start from a picture, and Open a
  set or a model. It has no empty pictures and nothing laid over it. The
  person's choice of Simple or Full is kept.
- **Bars:**
  - 0 empty pictures and 0 overlaps on the first screen at 1280, 820 and
    390;
  - each way in reached in 1 tap;
  - the tray's tiles drawn on first open;
  - `studiostart_flow`, `simplestart_flow` and `first_steps` 0 FAIL;
  - pictures at all three sizes.

**7. fullwalk2 (rank 7).** The lead's own brief (`brief_fullwalk2.md`),
with New step moved to stepstart, and two additions:
- the phone's Full shows "Parts" and "More" once each;
- the hints never wrap over the view.

Bars as its brief, plus 0 duplicated controls at 390.

**8. onecta (rank 8).**
- **Why:**
  - The site has three names for one door: "Open the app", "Start
    building, free" and "Open in the studio".
  - A phone screen holds three or four yellow buttons.
  - The beta bar's three pills read like a debug strip.
  - "With your Claude ▾" sits by the studio button unexplained.
  - Live co-editing is now Brickworks' alone (Studio removed Build
    Together) and the site does not say so.
- **Task:**
  - One name for the studio in every page and language.
  - One primary (yellow) button a screen.
  - The beta bar folded to one quiet line or the footer.
  - "With your Claude" says in one line what it does and that it is free
    with the person's own Claude.
  - Build together named on the home and in the docs.
- **Bars:**
  - a check counts the yellow buttons a screen at 390 and 1280 on the six
    pages: 1 or fewer each;
  - 1 name for the studio across `web/` and de/fr/es;
  - the beta bar 32 px or less;
  - `design_flow`, `site_lang --check` and `a11y` 0 FAIL.

**9. bigframes (rank 9).**
- **Why:** on 75969-1 in the browser, an orbit's worst frame is 1,008 ms
  and Select all is 195 ms in one frame. On the desktop, Orthanc's Select
  all is 542 ms, and a sweep over 75969-1 is at worst 296 ms.
- **Task:** trace the worst frame of each, and cut at the root.
- **Bars, by `cad_frames.mjs` and `cadtask_frames.gd`, same-moment pairs
  against `pre261`:**
  - Select all 100 ms or less on Orthanc on the desktop, and on 75969-1 in
    the browser;
  - an orbit's worst whole frame on 75969-1 ×0.5 or better;
  - the sweep's worst ×0.6 or better;
  - `--gate` passes.

**10. returnvisit (rank 10).**
- **Why:** the phone's return visit took 126 s in the walk, at load 100,
  and its Continue tile drew a broken house. The console said "Lambda
  capture at index 0 was freed" at that moment
  ([picture](img/appux13/return_tile_390.png)).
- **Task:**
  - Reproduce at equal load.
  - Trace the freed capture (memory `static-callable-lambda-crash`).
  - The tile is the saved model's picture.
- **Bars:**
  - 0 "Lambda capture" errors over 10 return visits;
  - the Continue tile within ΔE 5 of the saved model's own picture;
  - the return visit at 390 no slower than the first visit's controls at
    the same moment (pairs);
  - `reload_flow` and `phonewalk_flow` 0 FAIL.

**11. turnplace (rank 11).** APP_UX12's unit, carried.
- **Why:** R with no room still puts the part in hand, turned, and a colour
  typed next does nothing
  ([picture](img/appux13/r_no_room_1280.png)).
- **Bar** as APP_UX12's:
  - selected 1 to 1 after R with no room;
  - Blue typed in hand changes the colour with one undo;
  - 0 lights 1 s after a grab ends;
  - a review.

**12. phonesheets (rank 12).**
- **Why:**
  - The phone's colour sheet is 70 or more unnamed swatches over the model
    ([picture](img/appux13/colour_sheet_390.png)).
  - Simple's step strip at 390 hides cell 10.
  - Simple's tray tiles have no names.
  - The desktop's `simplemore_probe` at 390 failed 4 (a drag out of the
    sheet put nothing; untraced).
- **Task:**
  - The colour sheet leaves half the model in view, with the most-used
    colours first and named on a hold.
  - The step strip shows every step, or scrolls with the current one in
    view.
  - The tray's tiles are named on a hold.
  - Trace `simplemore_probe`'s 4: the app's or the probe's.
- **Bars:**
  - the model 50% or more in view under the colour sheet at 390;
  - 11 of 11 step cells reachable;
  - every tile named;
  - `simplemore_probe` 0 FAIL at 390 and 1280 beside `pre261`.

**13. stablesay (rank 13).**
- **Why:** 346-2 first said "9 parts float; leans past what holds it",
  then "stands up".
- **Task:** say nothing about standing until the verdict is settled, or
  settle before saying.
- **Bar:**
  - on 10 official sets the first verdict said equals the settled one, 0 of
    10 flip;
  - `stability` probes 0 FAIL.

**14. onlythese (rank 14).** APP_UX12's unit.
- **Why:** set owners want something new from what they have. Brick
  Workshop now shows which of 300 or more designs your bricks can build,
  and BrickBuilder AI sells the parts you lack. No tool designs a new model
  checked against a set or a collection.
- **Bars** as APP_UX12's:
  - on 10 sets, 0 parts outside the pool and no count over it;
  - every refusal names its swap;
  - 1 call over MCP starts it.

**15. to 18.** mcpreach6, bags and pilescan as APP_UX12 wrote them (bags
without page tools: a bag row in the steps, a bag's parts list in the
booklet, one opening page each). simplegrow6 is the next rung of
[SIMPLE_MORE.md](SIMPLE_MORE.md).

## The top ten

1. **stepstart:** a set opens at step 1; Next goes; New step.
2. **startcut:** the compile on every visit, halved (warm ×0.75 or
   better).
3. **sharefull:** Ask answered within 10 s; Share in 8 controls, never over
   the menu bar.
4. **pagecache:** site LCP 2.5 s or less on a mid phone; first byte under
   300 ms idle.
5. **feedcards:** 4 controls a card at rest; rows aligned; no zeros.
6. **firstvisit:** one welcome, three ways in, no empty tiles.
7. **fullwalk2:** paint with a selection, swatches, one click selects one
   part, Replace on touch.
8. **onecta:** one name and one yellow button for the way in.
9. **bigframes:** Select all 100 ms or less on Orthanc; orbit's worst
   halved.
10. **returnvisit:** the Continue tile true; no freed capture.

## Open questions, named

1. **startcut** is the fifth attempt on the web start (webstart2 to
   webstart16, lazystart). Can a compiled script outlive the page in Godot's
   web build at all? The unit's first hour answers that, or it is NO-GO.
2. **pagecache's stale pages:** a like or comment must show at once to its
   author but may lag for others. Is a minute's lag on another person's
   count acceptable? The plan says yes, with the page refreshing its counts
   after load.
3. **Tumbly's "camera checks each step"** is still a line on its page with
   no public demonstration. Steps against the phone builders is level until
   one appears.
4. **The connector walk did not run this round.** Round twelve's three tasks
   stand. `run_mcp.sh` is ready for the lead when the live database's lock
   is free.

## Sources

- The scorecard's sources are listed under it in
  [COMPETITIVE.md](COMPETITIVE.md), with copies in
  `bench/results/uxplan13-2026-12-05/sources/` (`sources.txt`: each file,
  URL and time read).
- This round's runs are in `bench/results/uxplan13-2026-12-05/`:
  - `web/` (`c1280.log`, `c390.log`, pictures in `c1280/1280/` and
    `c390/390/`);
  - `perf/` (`acts.mjs`, `acts/desktop-car.json`, `phone-car.json`,
    `load_1280.log`, `load_phone.log`);
  - `site/` (`static/static_costs.txt`, `fromsitecheck/`, `run.sh`);
  - `studio/` (`chain.txt`, `desktop_frames.json`, `simple_390/`);
  - the scripts: `walk.mjs`, `site_shots.mjs`, `connector_walk.mjs`,
    `run_studio.sh` and `run_mcp.sh`.
- The browser frames on 75969-1:
  `bench/results/release-out/rel-m376_pv_frames_web/web_frames.json`.
- fullwalk's walk of 12-04: `bench/results/fullwalk-2026-12-05/FINDINGS.txt`.
- The lead's record: `bench/results/lead-2026-11-05/queue.md`.
