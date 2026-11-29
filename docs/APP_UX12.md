# The app against the best tools, round twelve

Written 2026-11-29 by uxplan12 against `pre261` at `1a3a1c055`. The web was
measured on the rel-m363 preview (`5cc4e4ef3`, the build live on
brickworks.diy since 29 November 09:02Z). [APP_UX.md](APP_UX.md) to
[APP_UX11.md](APP_UX11.md) planned rounds one to eleven.

## The answer, short

- **The scorecard holds: ahead in 79 of 98 cells, level in 10, behind in
  9** ([COMPETITIVE.md](COMPETITIVE.md), redone today). Two cells moved:
  - Render against Kinebrick Studio went from behind to ahead. Camera keys
    are live.
  - Parts against StudWorx went from level to behind. LDraw put out 379 new
    parts in two updates, and Brickworks has neither update.
- **The worst behind is worse.** On 29 November the owner's iPhone crashed
  loading the studio. iOS ends a tab that holds more than about 1.4 GB,
  and the studio holds 1.5 to 1.8 GB. No release since rel-m313 has been
  under that line. Threads are off on phones since 08:56Z (1,515 MB), and
  iphonemem is cutting further. Until it lands, the studio cannot be relied
  on to open on an iPhone: 5 of 6 recent iOS visits never came up.
- **Kinebrick Studio is the fastest-moving tool.** It shipped three
  releases in six days: balls through Great Ball Contraption modules, Make
  it move, chain cams, every Pybricks device, and an agent over MCP. Motion
  and Technic stay behind. Their remedies (kinefuncs2, Pybricks) are the
  owner's choice.
- **The walk found nothing of the crash's size, but many small rough
  edges.** Most are appwalk2's proposals of 28 November, still open on
  rel-m363: two notices stacked over a phone's view, one cut to
  "Microscale · …"; Simple's Share opening Full's whole form; Ask the
  builders splitting a typed question into its default text; Build it's 19
  author controls under a follower's view. Each is a unit below.
- **Through the connector, a person's Claude did all three tasks**, in 150
  calls and 35 minutes, with every model saved and standing:
  - a fire engine that reads as a City set, in 78 calls;
  - the engine edited (a longer ladder, lights, doors on hinges) in 26;
  - a motorised windmill run in Simulate at 38 rpm, in 46.

  It never stalled. The costs were these:
  - the designer's first build laid three features from real sets that
    were wrong in kind: a car's windscreen piece standing on the roof, a
    1992 roll bar for a light bar, and slopes for a ladder;
  - a minifigure asked for "fire extinguisher" came out holding a dragon
    shield;
  - a slow PF motor could only be run by changing to a hub;
  - the panel kept naming the tab by an earlier model.
- **Plan: eighteen units in three waves.** Wave 1 is **phonechrome,
  follower, ldrawnew, sharesimple and pagetools2**. **phonefit**, the
  iPhone's memory after iphonemem, is first in rank and leads wave 2: it
  waits on iphonemem's files.

## Where round eleven's units stand

Of APP_UX11's thirteen rows, six are done and on `main`. webstart13's line
ended NO-GO and has gone on as iphonemem. Three are parked by the owner's
choice, two never ran, and one ended NO-GO. Read from
APP_UX11's table, `git log origin/main` (`5cc4e4ef3`) and `queue.md`'s
tail:

| # | unit | where | its bar, as it ended |
|---|---|---|---|
| 1 | designmeasure | merged 22 Nov | met: the ladder's adjacent rungs ordered in 322 of 328 verdicts, each set over its naive stack in 88 of 88. It let the design track see steps again: design50 is GO (+121 ELO, 95% interval +67 to +142), live in rel-m362; design51 is running |
| 2 | webstart13 | proofs inconclusive (23 Nov); **webstart14** merged its start cuts; webstart15 stopped; **webstart16 NO-GO** (28 Nov) | not met: Wasm ≤300 MB and a 15 s first visit. On 29 Nov iphonecrash found the real limit, memory: WebKit as an iPhone 13 peaks at 1.72 to 1.83 GB, and iOS ends the tab past about 1.4 GB. **iphonemem** is running: threads off (1,515 MB, Wasm 360), the packs fetched once (held 1,071 to 979 MB), MEMFS keeping the given bytes (held median 977 MB) |
| 3 | studioio | **parked** after siorev8's FIX FIRST (owner's choice) | its crash-safe writer went on as atomicsave; atomicsave2 is in its fresh review |
| 4 | mcpreach4 | done, then **mcpreach5** and exactfix | mcpreach5's walk 0 FAIL after exactfix |
| 5 | camfix | live, rel-m318 (camerakeys `51ddeb97e`) | camreview's findings fixed; a motion flies the camera |
| 6 | pagetools | live, rel-m319 (`62a161879`) | met: an inspector, a page locked or frozen, the outline's width, the booklet as web pages; Page setup's cover and styles |
| 7 | wires | on `main` (wfix2 `88768d7a7`, wirekeep `9f15e7eee`) | met: PF, Powered Up and 9 V cables laid by their ends; a motor runs only when wired |
| 8 | partstep | live, rel-m319 (`ef8a24cda`) | met: "Where does this part go?" from a photo |
| 9 | smalls13 | **never spawned** | its four items are carried: LDraw 2026-10 (now with 2026-11, **ldrawnew**), steps read aloud (**buildalong**), ghost timing and driver taps (dropped: neither was hit in this round's walk) |
| 10 | pybricks | **parked**: pyvm READY, then pyrev3's FIX FIRST, the third (owner's choice) | the branch and its probes are kept |
| 11 | pilescan | **never run** | carried to wave 3, measured first |
| 12 | photostep | **NO-GO** (22 Nov) | the camera could not tell a step's parts apart well enough. Tumbly's page now says its camera "checks each step": an open question |
| 13 | twobuilders | **parked** after tworev3's third FIX FIRST (owner's choice) | the branch and its probes are kept |

**The behinds named in round eleven**, one line each:
1. Phones against the native builders: **worse**. An iPhone crashes; see
   row 2.
2. Motion and Technic against Kinebrick: **wider**. Kinebrick added balls,
   Make it move and Pybricks devices; kinefuncs2 and Pybricks are the
   owner's.
3. Files against Studio: **unchanged**, parked.
4. The booklet against StudWorx: **closed, then reopened narrower.**
   pagetools matched StudWorx's 19 November tools; StudWorx's 27 November
   release added six more (**pagetools2**).
5. The collection against Studio: **unchanged.** BrickLink is back, but
   prices need its API keys, which are the owner's.
6. The collection against the phone builders: **unchanged** (pilescan never
   ran).
7. The booklet against Tumbly: **unchanged** (smalls13 never ran).
8. Render against Kinebrick: **closed**, camera keys live.

Since round eleven the lead also ran many units off the plan, most live by
rel-m363:
- Simple mode in rounds;
- the social site: Talk, challenges, the feed, inline replies;
- photoreal rounds 31 to 40 and SNOT rounds to 28;
- design rounds to 51;
- autosave without a stutter, sections taken out;
- iphonecrash.

Running now: iphonemem, simplemore2, grabclear2 (after gcrev), atomicsave2,
newask3, sectgap3, bootbricks, photoreal41, snot29 and design51.

## How it was made

- **The web, on the rel-m363 preview** (`5cc4e4ef3`, its `version.json`
  read at the start), through `heavy`, each run holding a slot of the live
  database's lock (`live_db.sh`). Each run used throwaway accounts minted by
  the password grant and deleted at the end.
  - **The walk** is appwalk2's `walk.mjs`, three walks plus the proposals'
    re-check:
    - 1, a first-timer: home, Simple, a little house, Save, Share;
    - 2, a set's fan: 346-2, its own version, steps, Ask the builders;
    - 3, a returning builder: a sub-model, Find a command, a copy across
      two tabs, Import, Open recent, an export.
  - Sizes and engines: 1280 x 800, 820 x 1180 and 390 x 844 on Chromium,
    and 390 x 664 on WebKit as an iPhone 13 (touch, 3x). WebKit ran walk 1
    only (below).
  - **The site**, signed out (no writes): ten pages, two screens each, at
    1280, 820 and 390 on Chromium and at 390 on WebKit as an iPhone
    (`site_shots.mjs`).
- **The connector, as a person's Claude goes.** The studio was open in a
  browser tab of the preview, signed in as a throwaway account. Its private
  connector address was switched on and copied by the panel's own buttons.
  Claude Code was given only that address (`claude -p` on the subscription,
  `--tools ""`, `--restricted`, no API key, `connector_walk.mjs`). Three
  tasks ran, each a turn of at most 25 minutes:
  - c1, a fire engine at City set quality;
  - c2, editing it;
  - c3, a windmill turned by a motor in Simulate.
- **The desktop studio** came from a locked snapshot of `pre261` at
  `1a3a1c055` (`uxplan12-snap`, imported), one app at a time through `gpu`:
  - Simple's sheets (`simplemore_probe`) at 1280 x 800 with a mouse and at
    390 x 844;
  - the walk (`appux_walk`, Full) at 1280 x 720, which did not run inside
    the bound (below).
- **The field** came from each tool's own pages, releases, commits and
  store listings, read on 29 November between 09:58 and 10:25Z. Copies are
  in `bench/results/uxplan12-2026-11-29/sources/`.
- **Not run:**
  - Studio, Kinebrick and the phone apps themselves;
  - the in-app assistant on a key (it spends money);
  - a real iPhone (none here). The owner's crash and iphonecrash's
    telemetry stand in.
- **The box was shared** at loads of 55 to 112, and the GPU queue held
  about 19 brickworks jobs. Seconds are stretched by the load; counts are
  not.

## The web: what a person meets

Pictures are in [img/appux12/](img/appux12/). The runs' own files are in
`bench/results/uxplan12-2026-11-29/web/`.

**How long the studio takes**, from the address to its first controls:

| | first visit | a set's own version | walk 3's visit |
|---|---|---|---|
| WebKit as an iPhone 13, 390 x 664 | 26 s | 24 s | 40 s to the start screen |
| Chromium, 820 x 1180 | 42 s | 41 s | — |
| Chromium, 390 x 844 | 45 s | 28 s | — |
| Chromium, 1280 x 800 | 35 s | 36 s | 48 s to the start screen |

The tablet's later visits took 266 s (walk 2's return) and 218 s (walk 3)
to the start screen, at a load near 100. The 1280 runs at the same time
took 40 to 48 s. That was not traced.

Round eleven read 20.3 s for an iPhone's first visit at a lower load. This
round's runs were at loads of 55 to 104. These are not a regression
measure; phonefit's bar below is.

**What worked whole** at 1280, and at the other sizes as far as each walk
went:
- Simple's own Save and Share, one tap each, at all three sizes.
- A set's own version opening with all 165 parts, and steps 2 and 5, at
  all three sizes.
- Going inside a sub-model, then painting, saving and opening again (1280
  and 820).
- Find a command ("hide": one row lit, three acts) at 1280.
- A copy pasted across two tabs, and an `.mpd` exported, at 1280.

No tab had a script error. WebKit's walks 2 and 3 stopped at a step the
harness can only do on Chromium (a CDP session); the app had not failed.

**The rough edges**, worst first. Items marked appwalk2 were among its
proposals of 28 November and are still open on rel-m363.

1. **The iPhone crash** is not reproducible here (Playwright's WebKit is
   not iOS). It is the first row of the plan.
2. **Two notices stacked over the view on a phone and a tablet**
   (appwalk2 P10). "Show the assistant ×" and the challenge's chip take 95
   of an iPhone's 664 points. On the iPhone the challenge's words are cut
   to "Microscale · …", so they cannot be read. At 820 the two chips sit
   on two rows, centred, with most of each row empty.
   ![](img/appux12/iphone_simple_chips.png) ![](img/appux12/tablet_chips.png)
3. **A set opened in Simple shows none of its steps** (appwalk2 P3). The
   walk reached them only by Full in the header, at all three sizes. In
   Full on the iPhone, the view is 44% of the screen. The step strip draws
   16 cells for 11 steps.
   ![](img/appux12/iphone_steps.png)
4. **Build it at 1280 puts the author's 19 step controls under a
   follower's view** (appwalk2 P4, appwalk P3): Merge, Order, Plan, Name,
   Delete and the rest, beside Back and Next.
   ![](img/appux12/build_it_1280.png)
5. **Simple's Share opens Full's whole form:** Show who made it, the
   gallery, About it, Tags, Kind, Licence, Publish, Share progress, Enter
   Microscale, Built by hand, and Ask the builders. That is 14 controls for
   a person who chose Simple.
   ![](img/appux12/simple_share_1280.png)
6. **Ask the builders splits a typed question** (appwalk2 P6). The box
   holds "How should I build step 5?" as text, not as a hint. A click puts
   the caret where it lands, so the walk's question went in as "How should
   I build ste**Where does the white 1 x 2 go at this step?**p 5?". On
   the tablet the typing never reached the box, and the ask went as "How
   should I build step 5?".
   ![](img/appux12/ask_prefilled.png)
7. **R with no room puts the part in your hand, turned** (appwalk P2).
   It says so now: "no room to turn it there (what it would hit is lit
   up): it is in hand turned — click where it goes, Esc puts it back". The
   selection is gone, though, and a colour typed next does nothing (undo
   unchanged, nothing said).
   ![](img/appux12/r_no_room.png)
8. **The connector's panel names the tab by an earlier model.** It said
   "This tab is c7a5d ("Car")" through the fire engine's whole build, while
   the model, the title and the save were "Fire Engine". Over the windmill
   it said ("Fire Engine").
   ![](img/appux12/connector_fire_engine.png)
9. **The site's front page leads with month-old seeds.** Signed out at
   1280, the feed's first two cards are Brickworks' own of 24 October.
   BrickManBill's builds of 5 and 2 days ago come below them.
   ![](img/appux12/home_feed_1280.png)
10. **Talk on an iPhone is quiet, and its Reply is small.** Its first screen
    holds two past challenges' threads ("Oct · Castles", "Sept · Animals")
    at "0 replies, 0 views". Each row's Reply is a text link under 32
    points tall.
    ![](img/appux12/talk_iphone.png)
11. **A tablet and a phone have no Find a command** (appwalk2 P1). At 820
    and at 390, More's rows had none, so walk 3's "hide" did nothing. At
    390 two more steps were long by finger:
    - going into the house took 8 taps by More, because a hold on it
      offered no Edit inside (in the steps, walk 2's hold did);
    - Show all left More's sheet up, so Done was needed to see the model.
12. **The tablet's walk put down 3 of 4 bricks** by tile then two taps. After
    the fourth's taps the brick was still in hand under "Tap where it
    goes", and nothing was said. This was seen once and not traced, so it
    goes to phonechrome's bar as a re-check.
13. **A phone's steps open framed on one wall** (Chromium, 390 x 844). The
    set's version opened in Simple framed whole. After Full in the header
    and the timeline, the view sat so close that one window filled it.
    Steps 2 and 5 stayed there; the tablet framed the whole house at the
    same step. The walk then found no part to tap inside the house, so its
    edit at step 5 did nothing there. Not traced: the switch to Full or the
    step view. It goes to follower's bar.
    ![](img/appux12/phone_step5_close.png)

## The desktop studio, Full and Simple

The snapshot of `pre261` (`1a3a1c055`) was run on the GPU, one app at a
time. It waited 956 s behind 17 other jobs in the GPU queue.

**Simple, 1280 x 800 with a mouse** (`simplemore_probe --desktop`): all
passed, 103 checks.
- **Every brick, first open:** no frame over 50 ms on a CPU (worst
  26.3 ms). Every colour: worst 39.6 ms.
- **Finding:** "2x4" found 591 parts in 55.7 ms, "slope" 700 in 65.8 ms.
- **Every colour:** 320, found by name. Each row of the tray ends in a
  fingertip-sized More.
- **What Simple refuses:** parts that cannot stand on their own. By kind
  that is 31 of 1,361 bricks, 52 of 702 plates, 10 of 673 slopes, 1 of
  1,809 tiles and 3,572 of 13,644 other parts. A refused part stays in the
  sheet, and nothing is put down.
- **Saving:** a Simple model opened in Full has the same parts, colours
  and places. Full's save is byte for byte Simple's (186 and 186 bytes).

![](img/appux12/simple_colours_desktop.png)

**Simple, 390 x 844 by finger** (`simplemore_probe`): all passed, 92
checks, at a load near 72.
- **Every brick, first open:** no frame over 50 ms on a CPU (worst
  23.1 ms). One drawn frame took 273.7 ms; the GPU was shared.
- **Finding:** "2x4" found 591 in 132.9 ms.
- **Sheets:** each sheet lists the most used first: 1,361 bricks, 320
  colours, and the same refusals as the desktop.
- **The tray** is two rows of colours and one of parts with More at its
  end. The sheet leaves the tray in sight beneath it.

![](img/appux12/simple_bricks_phone.png)

**Full, the walk (`appux_walk`) at 1280 x 720** did not run in the bound.
Its first start stopped at once, because the script's header named no
command for `probe.sh` (the snapshot's copy was fixed). Its second start
queued behind Simple's runs in the GPU queue, and was still waiting when
this was written. Full was walked in the browser at 1280 instead (the web
walk's walks 2 and 3, and the connector's tab), the same studio built for
the web.

## Over MCP: a person's Claude through the connector

The panel's own buttons gave the address on the first try: Private
address, then Claude here, then Copy (108 characters). The studio was up
35.5 s after the address.

**c1: "Design a small red fire engine, about 24 studs long, with a ladder on
its roof and a cab with windows, at LEGO City set quality."**
- **Planning, 4 calls.** The session read how real sets build a fire
  engine and the shapes guide, then planned the scale (9 m comes to 19.5
  studs at minifigure scale). Then it asked the designer.
- **The designer's two builds** (229, then 222 bricks) read as "a red truck
  or bus with a glass-fronted cab, plain and boxy". Three features it laid
  from real sets' parts did not fit (the session's words: "I turned down
  three pieces the app suggested from real sets"):
  - a "Ferrari F40 piece" stood upright on the cab roof;
  - the light bar was a 1992 roll bar on the rear roof;
  - the ladder was slopes on a plate, which "read as a bench".
- **The session rebuilt them by hand, about 60 calls:**
  - headlamps and a grille;
  - a light bar of two trans-blue round plates on a plate;
  - a real ladder part (70646) on a turntable;
  - grey shutter lockers on both sides;
  - a seat and a steering wheel;
  - a rear panel;
  - a fire logo tile;
  - a firefighter.
- **Where it guessed or stalled:**
  - **The grille tiles came out standing up.** The first edit gave them no
    face. It took a second edit and a look at the part.
  - **`add_minifig` with accessory "fire extinguisher" gave a dragon
    shield** (2586p4n). The session searched the parts, undid, and asked
    again by number for an axe (3835).
  - **A steering column too tall for the cab** was dropped.
- **The save check caught a real fault.** Hollowing the cab for the seat
  had taken out the column that held the roof, so the roof, light bar and
  glass would lift off. The session put a column back and saved
  (`fire_engine.ldr`, 275 bricks, it stands).
- **It ended in 16 minutes, 79 turns.** In its own words it "reads as a red
  City-style fire engine, but it's not at full set quality yet". The gaps
  it named:
  - square wheel arches;
  - a ladder that cannot reach over the taller cab;
  - grille tiles standing in for roller doors;
  - no steering wheel;
  - about 9 colours, with no livery stripe or tail lights.

**c2, the same chat: "Make the ladder two studs longer and point it to the
back, add two blue lights on the cab roof, make the cab's doors open on
hinges; say exactly what changed and whether anything floats or
overlaps."** Done in 26 calls and 8 minutes, saved, "nothing floating and
nothing overlapping", 258 parts.
- **The ladder.** No real 18-stud ladder exists, so the session made one
  from 70646 with `make_part` and said so: "It's a custom part, not a real
  one, so you couldn't buy it". It offered the real alternative. It read
  "point to the back" as moving the pivot, and said that too.
- **The doors** were found by `move_part` with no part named, which lists
  what moves. The door swung into the roof after 1°, then into a corner
  column after 4°. The session took both rear columns out, and then both
  doors swung 80° clear. It saved the swing as a motion, "Open the cab
  doors".
- **Two edits were refused as overlaps** and never applied, each naming
  the brick hit and the course it fills.
- **Nothing stalled.** The one guess was the reading of "point to the
  back", and it was said.

**c3, a new chat: "Clear the baseplate; build a small windmill about 15 cm
tall whose four sails turn on a Technic axle driven by a motor; run it in
Simulate turning slowly; say how fast and anything that stopped them."**
Done in 46 calls and 11 minutes, saved (`motorised_windmill.ldr`, 177
parts, 16.6 cm to the top sail).
- **How fast:** at 30% power the motor turns 684°/s and the sails
  228°/s, about 38 rpm, through an 8 to 24 gear pair. Simulate confirmed
  the ratio as 0.3333.
- **The first run jammed after 5.8°.** The session's own cap plates were
  laid the wrong way round, so the bearing wall turned with the axles. It
  found this from the stall, turned the plates, and the second run went the
  full 6 s.
- **Where it guessed or stalled:**
  - **A Power Functions motor cannot run "slowly" by a program.** The
    answer was "plugs into no hub (a battery box or an IR receiver runs
    it), so a program does not drive it: Play turns it". The session never
    found the PF battery box's speed dial, which wires put in Simulate's
    panel. It swapped to a Powered Up motor and a City Hub instead.
  - **`replace_parts` for that swap changed nothing** ("1 has no room").
    The session removed and added by hand.
  - **The cable took three tries:** a PU cable to a part with no PU
    socket, then a PF cable to a PU motor, then a hub search. Each refusal
    named what the end takes, but not the parts that would take it.
  - **Simulate does not check a cable against moving parts.** The session
    said so, and checked the cable by eye.
- **The tab, once more, names the wrong model.** At the end the panel read
  "This tab is c7a5d ("Fire Engine")" over the windmill. It also read
  "Claude is building — 150 calls in 34:43" and "No chat is working in
  this tab" at once. The status bar read 98 bricks where the tab's state
  and the session read 177. That was seen once and not traced.
  ![](img/appux12/connector_windmill.png)

**Over the three tasks:** 150 calls in 35 minutes, 0 script errors in the
tab, and every model saved and standing. The person's Claude did not stall
once. Its guesses were each said. The costs were the designer's three
wrong-in-kind features (about 60 calls), an accessory chosen by a wrong
word, and a slow motor's route through PF.

## Round eleven's walk proposals, item by item

appwalk2 (28 November) left eleven proposals. On rel-m363:

| P | proposal | today | unit |
|---|---|---|---|
| 1 | Find a command by finger | **still true**: at 820 More has no such row; at 1280 "hide" is one row | phonechrome |
| 2 | Open recent in More on touch | not re-walked by touch | phonechrome |
| 3 | a set's own version in Simple shows its steps | **still true** at all three sizes | follower |
| 4 | a follower's step bar | **still true**: 19 controls at 1280 | follower |
| 5 | turn in place, never into hand | **still true**, now said in words | turnplace |
| 6 | Ask's default as a hint | **still true**: split in two at 1280; never reached the box at 820 | sharesimple |
| 7 | a hold that misses | not hit this round (the 820 hold brought the sheet) | — |
| 8 | Show all in one tap on touch | not re-walked | phonechrome |
| 9 | a grab's lights off when it ends | not re-walked; grabclear2 is in that code | turnplace |
| 10 | fold the two pills | **still true**, and the iPhone cuts the second | phonechrome |
| 11 | a copy's full state across tabs | LDraw text pastes at 1280; full state not re-checked | — |

## What the field does that Brickworks does not, yet

The nine behinds are in [COMPETITIVE.md](COMPETITIVE.md), worst first. The
field's week, briefly:
- **Kinebrick Studio 0.4.0 to 0.6.0** (22 to 28 Nov):
  - balls through GBC modules;
  - Make it move (Shift+Q);
  - chain cams and a cam maker;
  - every Pybricks device;
  - PF motors over infrared;
  - square snapping;
  - Freeze model into a sub-model;
  - an agent over MCP that opens, saves, selects, sets the camera, fits
    cables, writes hub programs, runs balls and renders.

  Its status page counts 693 of 1,223 real sets' functions working, a
  recount of 22 Nov.
- **StudWorx 2026-11-27**, for the booklet:
  - part counts on the cover, the parts list and every step;
  - a sub-model's finished picture with its count;
  - a watermark;
  - fields filled from the model (%title, %author, %version);
  - pointers drawn L, Z or U, and a callout wedge;
  - a reserved parts area;
  - Show Boundaries;
  - a step view (ROTSTEP);
  - PDF and pages from the command line;
  - a turntable;
  - a spinning thumbnail in file managers.
- **LDraw 2026-11** (29 Nov): 250 new parts, after 2026-10's 129.
- **The phone apps:**
  - Brick Creator 3D 1.1.2: a menu by colour;
  - Stackable 1.4.0: its chat offers a build it can make;
  - Tumbly 1.0.12: its page now names a camera that checks each step,
    spoken requests, a picture-book print and a browser version.
- **LeoCAD's** test build keeps parts' connection data. Stud snapping is
  still not in a release.
- **New hobby tools**, none changing a cell. One iPad booklet ticks off
  each step's parts and makes the next piece glow; that shaped
  **buildalong**'s bar.

## Past parity: what no tool has

Judged by how many builders would reach for it, and how often:

1. **Build along: a booklet that follows you.** Each step read aloud, its
   parts ticked off as you find them, the next part glowing in 3D, and Next
   by a tap anywhere or a spoken word.
   - Tumbly reads steps aloud, and one hobby iPad booklet ticks and glows.
     No tool does all four.
   - "Where does this part go?" from a photo is here already (partstep).
   - This closes the Tumbly behind and goes past it. It is for every
     person who builds from a screen, children and parents most.
     **buildalong**, rank 7.
2. **Numbered bags, as LEGO packs a set.**
   - Steps are grouped into bags, worked out by sub-model and size or set
     by hand.
   - Each page carries its bag number, and each bag gets its parts list
     and a "Bag 2" opening page.
   - No CAD tool or booklet maker numbers bags. A MOC designer who sells or
     shares instructions does it by hand today, and a builder sorting a
     MOC's parts would use it. **bags**, rank 12.
3. **Build something else from this set.** A person's Claude designs using
   only one set's parts, or a collection's. The check refuses any part
   outside the pool and names a swap.
   - Stackable 1.4.0 offers "a build it can make" from a scanned pile; no
     tool does it from a set's inventory with every part checked.
   - Brickworks has the pieces already: the designer, the collection and
     What can I build?. **onlythese**, rank 13.
4. **Kept from round eleven and still unique here:**
   - one model edited live in browsers and the desktop;
   - "Where does this part go?" from a photo;
   - a person's own Claude designing through 80 tools;
   - Stress, Lift and Swing;
   - Ask the builders at a step, with the part lit.

## The design track

design50 is GO, +121 ELO over a kept base on 24 held-out subjects (95%
interval +67 to +142), and live in rel-m362. design51 ("the defining
part", `fc7615019`) is on its bench now.

The connector walk shows what a person meets after the designer's first
build. Three features came from real sets' parts that were wrong in kind
for the subject:
- a car's windscreen standing on a truck's roof;
- a roll bar from a 1992 set for a light bar;
- slopes for a ladder.

The session spent about 60 of its 78 calls on these and the detail around
them. **design52** takes its lever from design51's verdicts. It also puts
the walk's three cases in its look: a part whose real uses are a
different kind of thing from the subject is named to the session before
it is laid.

## The gaps and the features, by value to a person building

| rank | what | kind | who meets it |
|---|---|---|---|
| 1 | an iPhone crashes loading the studio | behind (Phones) | every iPhone visitor |
| 2 | a phone's notices, More and Find by finger | rough edge | every phone and tablet visitor |
| 3 | a follower's steps: in Simple, at 1280 without the author's 19, and framed whole on a phone | rough edge | everyone who builds a set or a shared model |
| 4 | LDraw 2026-10 and 2026-11, 379 parts | behind (Parts) | builders of 2026's sets |
| 5 | Simple's Share and Ask's box | rough edge | every first share and every ask |
| 6 | the booklet: StudWorx 27 Nov's six | behind (Steps) | MOC designers who publish instructions |
| 7 | build along: read aloud, ticks, the next part glowing | behind (Steps vs Tumbly) and past parity | everyone who builds from a screen |
| 8 | the connector's guesses (accessories, a tile's face, a slow PF motor, a cable's ends, the tab's name) | rough edge (MCP) | every person's Claude |
| 9 | R with no room, a colour in hand, a grab's lights | rough edge | every builder, daily |
| 10 | own parts read whole at each start (~0.1 s a part) | rough edge | builders with many own parts |
| 11 | the front page and Talk on a phone | rough edge (site) | every visitor |
| 12 | numbered bags | past parity | MOC designers and their builders |
| 13 | build something else from this set | past parity | set owners |
| 14 | a pile scanned into the collection | behind (Collection) | phone builders |
| 15 | Simple, round three | owner's direction | first-timers, children |
| 16 to 18 | design, SNOT and photoreal rounds | tracks | everyone |

**Left out, as the brief says:**
- payments and desktop downloads;
- BrickBench submissions and new languages;
- provider API keys and BrickLink's (so no prices);
- `.io` into Studio, two-builder booklets and Pybricks;
- suggested edits and faster Lift/Swing (modecopy);
- kinefuncs2.

## The units

Eighteen rows: fifteen to build and three continuing tracks, in three
waves. Each unit runs in its own worktree off the next stage. The shared
registries are round eleven's. A unit adds its own lines in a block of its
own and changes no one else's:
- `src/ui/shell.gd`'s `_define` and `MENUS`;
- `src/ui/keymap.gd`'s `PRESET_KEYS`;
- `src/net/app_tools.gd`'s `COMMANDS`, `WINDOW_ONLY`, `GUIDE`, its tool
  list and its dispatch, and each tool's own answer function;
- `tools/mcp_tools.json`, written by `mcp_sync_probe --write`;
- `docs-site/generated/menus.json`;
- `src/ui/language.gd`'s tables and `locale/*.po`, each new word in German,
  French and Spanish as today (no new languages);
- `tools/suite/*.txt`, one line a new probe.

Every feature added gets its entry in `.claude/skills/verify/` in the same
commit. Every unit runs `tools/release/unit_preview.sh` on its final sha, on
the 10 to 15 checks its change drives, before it says ready, and attacks
its own work first (`briefs/self_attack.md`).

**Units that write the model file or the collection** each get one
independent review before they merge, and attack their own save path
before they say ready:
- **pagetools2** writes the model file: its counts, watermark, fields,
  pointer shapes and parts area are page-setup lines;
- **bags** writes the model file: a bag line at each bag's first step;
- **pilescan** writes the collection;
- **ownparts** writes beside the person's own parts (an index it keeps),
  so it is reviewed as a save path too.

The rest write neither. **ldrawnew** changes the shared catalogue: it is
rebuilt and refreshed as movedparts' was, with its backup kept, and every
saved model that names a renamed part must still open.

**The files the carried units own.** Nothing below touches them before
that unit merges, beyond the registries:
- iphonemem and bootbricks: `src/boot/shell.html` (the loader, and the
  logo) and the export's packing in `tools/export.sh`;
- simplemore2: `src/ui/simple_layer.gd`, `simple_tray.gd`, `simple_more.gd`;
- grabclear2: Grab's clear and its siblings (`src/ui/grab_drag.gd` and the
  let-go check);
- atomicsave2 and newask3: `src/parts/model_store.gd`'s writer and its
  `untouched()` and baseline;
- sectgap3: `src/assembly/sections.gd` and Grab's room prefilters;
- photoreal41: the path tracer's shaders; snot29: `src/ai/shapes.gd`;
  design51: its lever in `src/ai/`.

| # | unit | rank | size | risk | wave, and what it waits on | files it owns | bar a probe checks |
|---|---|---|---|---|---|---|---|
| 1 | **phonefit** | 1 | L | high | 2, once iphonemem and bootbricks merge (`shell.html`) and phonechrome merges (`main.gd`) | the web start after iphonemem: the loader in `src/boot/`, what loads before the first screen (`src/main.gd`'s loads), the catalogue's first read, `tools/web/start_phases.mjs` | below |
| 2 | **phonechrome** | 2 | M | medium | 1 | the notices: `src/main.gd`'s `_offer_show` block and `src/ui/challenge_line.gd`'s chip; More on touch: `src/ui/phone_shell.gd` (Find a command, Open recent, Show all); new `src/dev/phonechrome_probe.gd` | below |
| 3 | **follower** | 3 | M | medium | 1; Simple's half after simplemore2 merges | `src/ui/steps_bar.gd` (a follower's bar, the author's behind "Edit steps", one cell a step); Simple's step bar after simplemore2; the step view's framing, wherever rough edge 13 traces; new `src/dev/follower_probe.gd` | below |
| 4 | **ldrawnew** | 4 | M | medium | 1 | `tools/update_parts.py`, the catalogue and its web pack, part pictures (partpics' pipeline), movedparts' renames | below |
| 5 | **sharesimple** | 5 | S | low | 1 | `src/ui/share_panel.gd` | below |
| 6 | **pagetools2** | 6 | M | medium | 1 | `src/ui/page_editor.gd`; `src/render/booklet_maker.gd`, `booklet_pdf.gd`, `booklet_png.gd`, `booklet_html.gd`; `src/assembly/booklet_looks.gd`; new `src/dev/pagetools2_probe.gd` | below; a review |
| 7 | **buildalong** | 7 | M | medium | 2, after follower (Build's step flow) | `src/ui/build_mode.gd`; new `src/ui/build_voice.gd`; the web's speech in the JS bridge's own file | below |
| 8 | **mcpreach6** | 8 | S to M | low | 2 | `add_minifig`'s words (`src/minifig/figure_tool.gd`'s lookup); the answers of `edit_model` (a tile's face), `simulate_mechanism` (a PF motor's speed), `lay_flex` (a cable's ends) and `replace_parts`, each its own function; `src/ui/claude_tab_view.gd`'s tab words and status | below |
| 9 | **turnplace** | 9 | S to M | medium | 2, after grabclear2 | the turn in `src/ui/edit_verbs.gd`; a colour picked while a part is in hand; a grab's lights at its end (after grabclear2) | below |
| 10 | **ownparts** | 10 | S to M | medium | 2 | `src/parts/custom_parts.gd` (`load_all` to an index read at start, a part's mesh at first use) | below; a review |
| 11 | **sitewalk4** | 11 | S to M | low | 2 | `web/home-feed.js`, `web/talk.js` and their CSS; the challenge row's empty state | below |
| 12 | **bags** | 12 | M | medium | 3, after pagetools2 and follower | new `src/assembly/bags.gd`; a bag row in `steps_bar.gd`; a bag's page in `booklet_maker.gd`; `edit_steps bags` over MCP | below; a review |
| 13 | **onlythese** | 13 | M | medium | 3, after design51 | a parts pool in the design check (`src/ai/assistant.gd`'s check, called by `submit_design` and `edit_model`); "Build something else" on a set's page (`web/`'s set page) | below |
| 14 | **pilescan** | 14 | M to L | high | 3, measured first | new `src/collection/pile_scan.gd`; a pile's row in `src/ui/collection_dialog.gd`; `collection_store.gd` called, not changed | below; a review |
| 15 | **simplemore3** | 15 | M | low | 3, after simplemore2 and follower's Simple half | `src/ui/simple_*.gd` | each item reached in 2 taps or fewer, no new control shown always, Simple's pairs 0 FAIL beside `pre261` at 390 and 1280 |
| 16 | design52 | track | M | medium | after design51 | its lever in `src/ai/` | GO by its interval on the 24 held-out subjects, 0 leaks; the walk's three wrong parts named before they are laid |
| 17 | snot30 | track | M | medium | after snot29 | `src/ai/shapes.gd` | as snot29 leaves it: the judge over A/A, 0 joints over load |
| 18 | photoreal42 | track | M | medium | after photoreal41 | the path tracer | as photoreal41 leaves it: every look bar, Best ≤1.05x |

**Which can run at once.** At most five units run at a time, and the
lead's ten carried units come first.
- **Wave 1** is five: phonechrome, follower, ldrawnew, sharesimple and
  pagetools2, each as a slot frees. None shares a file with another
  beyond the registries.
- **Wave 2:**
  - phonefit once iphonemem, bootbricks and phonechrome merge (and
    ldrawnew, if its cut touches the catalogue's pack);
  - buildalong once follower merges;
  - turnplace once grabclear2 merges;
  - mcpreach6, ownparts and sitewalk4 at any free slot.
- **Wave 3:**
  - bags once pagetools2 and follower merge;
  - onlythese once design51 ends;
  - pilescan, measured first;
  - simplemore3 once simplemore2 and follower's Simple half merge.
- design52, snot30 and photoreal42 follow their rounds as the lead's
  tracks.

### The units in full

**1. phonefit (rank 1).** iPhone visitors reach a studio that stays open.
- iphonemem's cuts are the start. phonefit cuts what loads before the
  first screen, and what the first screen holds, until the bar holds on
  three models.
- Bar, on WebKit as an iPhone 13 with threads off, five runs each, the
  worst taken, at a load of 60 or less:
  - Pss at its peak is 1.2 GB or less across Car, 346-2 and a 1,000-part
    gallery model opened in turn;
  - Wasm is 300 MB or less;
  - the first visit is working in 18 s or less, and a return in 12 s or
    less.
- On live, after the release, 45 of the first 50 iOS visits reach working
  by the site's own start beacons. Today it is about 1 in 6.
- No act of `phonewalk_flow` fails beside `pre261`.

**2. phonechrome (rank 2).** A phone's chrome gives the model the screen.
- One row of notices that never cuts its words: one chip with a count, or
  each said in full on two lines.
- On touch, Find a command and Open recent are in More's first rows, and
  "Show all" is a chip over the model while parts are hidden.
- Bar, at 390 x 664 on WebKit and at 820 on Chromium:
  - notices take 48 points or fewer, and no chip's text ends in "…";
  - Find a command "hide" works by finger in 3 taps or fewer, and the
    newest save opens from More in 3 taps or fewer;
  - at 390, a hold on 346-2's house (149 parts, out of the steps) offers
    Edit inside (`phone_shell.gd`'s `_fill_context`, walk 3's 8 taps), and
    Show all closes More;
  - every control is 44 points or more;
  - the tablet's four walls go down 4 of 4, or a refusal is said;
  - 1280's pictures match `pre261`'s.

**3. follower (rank 3).** A person following steps sees a follower's bar.
- At 1280 and 820 that bar is Back, Next, the step's parts and Jump. The
  author's 19 controls and the booklet rows sit behind "Edit steps".
- A set or shared model opened in Simple shows its steps. The strip draws
  one cell a step.
- Bar:
  - Build it at 1280 shows 6 controls or fewer until Edit steps is pressed;
  - at 820 the view keeps 60% of the screen while following;
  - 346-2 opened in Simple reaches step 5 in 5 taps or fewer;
  - the strip has 11 cells for 11 steps;
  - at 390 x 844, after Full in the header and the timeline, step 5 shows
    the whole of its model in the view (the walk's close frame, rough
    edge 13, reproduced first);
  - every step test in the suite is 0 FAIL beside `pre261`.

**4. ldrawnew (rank 4).** LDraw 2026-10 and 2026-11 in the catalogue.
- Bar:
  - each of the 379 new parts (129 and 250) is found by number in the bin,
    in Find and by `search_parts`, and drawn with its picture;
  - every 2026-09 part is still present or moved with its rename, and the
    10 gallery models and 10 sets open with the same counts;
  - the web catalogue's first-screen bytes grow 3% or less;
  - the parts tests are 0 FAIL.

**5. sharesimple (rank 5).** Simple's Share is simple, and Ask's box keeps
what you type.
- Bar:
  - Simple's Share shows 5 controls or fewer before "More options", and a
    link to copy in 1 tap;
  - Ask's box is empty with "How should I build step N?" as its hint, and
    sent as that when left empty;
  - the walk's typed question arrives whole, at 390 and 1280;
  - the "about" line names the part's colour after a recolour;
  - askhelp's probe is 0 FAIL.

**6. pagetools2 (rank 6).** StudWorx's 27 November six.
- The six:
  - part counts on the cover, the parts list and every step;
  - a sub-model's finished picture with its count where it begins;
  - a watermark;
  - fields from the model (%title, %author, %version, %date);
  - pointers drawn L, Z, U or as a wedge;
  - a reserved parts area.
- Bar:
  - each of the six in PDF, PNG and HTML on 10 sets;
  - the counts equal the parts list's;
  - a booklet look saved and applied carries them;
  - a save with nothing changed keeps every byte;
  - the review's own probes pass.

**7. buildalong (rank 7).** Build mode reads each step aloud, in the app's
language, by the browser's speech or the desktop's.
- It ticks each part as it is tapped off, lights the next part, and goes
  to the next step on a tap anywhere on the view.
- Bar, on 5 sets at 390 WebKit and 1280:
  - a step's words start within 300 ms of Next;
  - the tick list equals the step's parts;
  - the next part is lit;
  - with sound off, nothing is spoken;
  - build_mode's probes are 0 FAIL.

**8. mcpreach6 (rank 8).** The connector's guesses.
- Bar:
  - 20 accessory and headwear words (fire extinguisher, walkie-talkie, hose
    nozzle, axe, helmet with visor and the like) each give the named part,
    or a refusal naming the 3 nearest; 0 wrong parts;
  - a tile asked for on a vertical face lies on it on the first call;
  - the panel's tab words follow the model's name within 1 s of a save,
    a rename or a clear, and "building" ends when the chat does;
  - "run slowly" on a PF motor is 1 call: the answer offers the battery
    box's dial, which wires put in Simulate;
  - a cable with no end names the 3 nearest parts that take it;
  - `replace_parts` with "no room" names what is in the way;
  - the status bar's brick count equals the tab's state (98 against 177
    on the windmill), or the difference is traced and said;
  - mcpreach5's walk is 0 FAIL.

**9. turnplace (rank 9).** R with no room turns the part in place if any
fit is within a stud, or says why and keeps it selected.
- A colour picked while a part is in hand paints it. A grab's lights are
  off when it ends.
- Bar: the proposals' re-check (`walk.mjs`, walk p) reads:
  - selected 1 to 1 after R with no room;
  - Blue typed while in hand changes the colour and adds one undo;
  - 0 lights 1 s after a grab ends.
- grabclear's probes are 0 FAIL.

**10. ownparts (rank 10).** A person's own parts are read by an index at
start and built at first use.
- Bar:
  - a start with 1,000 own parts comes within 1 s of one with none
    (desktop, release template);
  - every own part is found by name in the bin, in search and in an opened
    file;
  - the own parts' files are unchanged byte for byte;
  - moulds4's probe is 0 FAIL.

**11. sitewalk4 (rank 11).** The front page's feed leads with the newest
real builds, and month-old seeds go below them.
- Talk's rows' Reply and links are 44 points tall on touch. Past
  challenges fold into one row. The month's challenge with no entries says
  how to enter in one line.
- Bar: `site_check` and the site's flows are 0 FAIL, and at 390 WebKit:
  - the first card is the newest public build;
  - 0 controls under 44 points in Talk's first screen;
  - pictures at 1280, 820 and 390.

**12. bags (rank 12).** Numbered bags.
- Worked out by sub-model and size, or set by hand. Each page carries its
  bag number, and each bag has its parts list and an opening page.
- Over MCP: `edit_steps bags`.
- Bar:
  - on 10 sets the bags are steps in order, and every part is in exactly
    one bag;
  - each bag's parts list sums to the whole;
  - a bag line saved, opened and undone keeps its bytes;
  - the review's probes pass.

**13. onlythese (rank 13).** Build something else from this set.
- The design check takes a parts pool (a set's inventory or the
  collection). It refuses any part outside it, by number and count, and
  names a swap.
- Bar:
  - on 10 sets, a person's Claude's design uses 0 parts outside the pool
    and no count over it;
  - every refusal names its swap;
  - over MCP, 1 call starts it.

**14. pilescan (rank 14).** Measured first.
- On 20 photographs of real piles, a part's count is right within 1 for 80%
  of the parts seen, before a line of the store is written.
- Then: a pile adds to the collection in one undo, and its byte-for-byte
  undo is checked by the review.

## The top ten

1. **phonefit:** an iPhone keeps the studio open (Pss ≤1.2 GB, Wasm ≤300
   MB, 45 of 50 iOS visits working).
2. **phonechrome:** one row of notices, never cut; Find, Open recent and
   Show all by finger.
3. **follower:** a follower's bar at 1280 and 820; a set's steps in Simple.
4. **ldrawnew:** LDraw's 379 new parts.
5. **sharesimple:** Simple's Share in 5 controls; Ask's box keeps what you
   type.
6. **pagetools2:** StudWorx 27 November's six in the booklet.
7. **buildalong:** steps read aloud, ticked, the next part lit.
8. **mcpreach6:** the connector's accessories, faces and tab name.
9. **turnplace:** R with no room keeps the part selected; a colour in hand
   paints it.
10. **ownparts:** own parts read by an index at start.

## Open questions, named

1. **phonefit's live bar** reads the site's start beacons. Do they record
   an iOS visit that iOS kills before it reports? If not, a visit that
   never says "working" within 60 s counts as a crash.
2. **Tumbly's camera that "checks each step"** is a line on its page; no
   review or video shows it. photostep was NO-GO on 22 November. Re-measure
   only if a public demonstration appears.
3. **bags:** does a bag's parts list go on a page of its own, or at the
   bag's first step? LEGO does both. The plan does the first and offers the
   second.
4. **onlythese:** a set's inventory, or any parts list (a collection, a
   pile, a BrickLink XML)? The plan takes any pool; a set is the first
   button.
5. **Kinebrick's lead in motion** grows each release. kinefuncs2 and
   Pybricks stay the owner's choice. Motion and Technic will stay behind
   until one is chosen.

## Sources

- The scorecard's sources are listed under it in
  [COMPETITIVE.md](COMPETITIVE.md), with copies in
  `bench/results/uxplan12-2026-11-29/sources/`.
- This round's runs are in `bench/results/uxplan12-2026-11-29/`:
  - `web/chromium.log`, `web/webkit.log` and their `walk.json`;
  - `web/site/` and `web/site_webkit/` (`site.json`);
  - `mcp/run/` (`c1.jsonl` to `c3.jsonl`, `walk.txt`, pictures);
  - `studio/` (`chain.txt`, the walk and Simple's pictures);
  - the scripts: `walk.mjs`, `site_shots.mjs`, `connector_walk.mjs`,
    `calls.py` and the `run_*.sh` files.
- appwalk2's walk of 28 November:
  `bench/results/appwalk2-2026-11-28/WALK.md`.
- iphonecrash's findings: `bench/results/iphonecrash-2026-11-29/`.
- The lead's record: `bench/results/lead-2026-11-05/queue.md`.
