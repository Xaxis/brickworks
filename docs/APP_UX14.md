# The app against the best tools, round fourteen

Written 2026-12-06 by uxplan14 against `pre261` at `bb3cfb2ee`. The web was
measured on the rel-m376 preview (`2811485eb`), the build people meet on
brickworks.diy (live since 5 December 02:29Z as rel-m376, with rel-m378's
three orangecheck fixes on top since 20:06Z). [APP_UX13.md](APP_UX13.md) planned round
thirteen; [APP_UX.md](APP_UX.md) to [APP_UX12.md](APP_UX12.md) the rounds
before it. Round fifteen, an LDraw expert's first 15 minutes, is
[APP_UX15.md](APP_UX15.md).

The owner, 6 December: "Keep building, I know we can do better, and make all
features amazing and ui/ux amazing". And on 5 December: "the best website
and app ever encountered, highly performant and highly intuitive in all
regards. Beautiful perfect ui/ux and highly advanced feature set". Round
thirteen ranked the worst rough edges. This round goes feature by feature:
every feature a person can reach, judged against the best product that does
the same thing, with the one change that would make ours amazing rather than
adequate.

## The answer, short

- **The scorecard: ahead in 79 of 98 cells, level in 12, behind in 7**
  ([COMPETITIVE.md](COMPETITIVE.md), redone today). No cell moved: no tool
  shipped a version since 5 December. Studio's help centre now says no
  older Studio with Build Together can be downloaded; Tumbly's camera check
  is a staged demo marked "Sample data".
- **Feature by feature: 106 features, ahead in 58, level in 33, behind in
  15** (below, each against the best product doing it, with the one change
  that would make ours amazing). The 33 levels are where "amazing" is won.
- **The three worst behinds:**
  1. the studio's start against native phone builders and Figma's cached
     start: 15 to 23 s back, 22 to 40 s first, the compile paid every visit;
  2. no search in the site's header, where GitHub, Printables and every
     large site put one;
  3. a newcomer gets a plate and a bin, where Tinkercad guides a first build
     inside its editor.
  (Behind and out of this round's hands: Kinebrick's physics and drawn
  paths, StudWorx's booklet, Studio's prices and `.io`.)
- **The three worst costs in time:**
  1. **the studio's compile on every visit** (6.3 to 11.7 s of each start);
  2. **the model page's 240 KB PNG**: LCP 5.1 s on a mid phone (Google's
     "good" is 2.5 s); fixed in `pre261` by pagecache, not yet released;
  3. **the gallery's and profiles' first pictures found late**, LCP 3.3 and
     3.1 s, behind script-drawn cards and two render-blocking stylesheets.
  Every page answers a tap within 120 ms and nothing shifts; Bluesky's
  pages took 19.4 s to LCP on the same phone.
- **What looks amateur:** three or four yellow buttons on every phone
  screen; a phone home eighteen screens long with no build on the first;
  zeros ("0 replies") and one maker filling the gallery's front row; small
  targets on Talk's rows.
- **Plan: twenty units in five waves.** Wave 1 is **startcut, pagesteps,
  turnplace and stablesay**. The top six: startcut, pagesteps (any model's
  or set's steps on its own page, no studio), headsearch, phonefirst,
  firstbuild (a guided first build), turnplace.

## Where round thirteen's units stand

Read from APP_UX13's table, `git log origin/main` (`0064cd215`, rel-m378),
`git log origin/pre261` (`bb3cfb2ee`) and the tail of
`bench/results/lead-2026-11-05/queue.md` (06:28Z):

| # | unit | where it is | its bar, as it stands |
|---|---|---|---|
| 1 | stepstart | in `pre261` (wave 54, `e91e445b8`); in rel-m380, staged | met on its proofs: a set opens at step 1 or where it was left, Next stops at the last step, New step on the bar |
| 2 | startcut | never run: it waited on liftframe3 (merged, wave 48) and simplegrow5b (Mirror parked by its third FIX FIRST), so it is free now | carried: **startcut**, rank 1 here |
| 3 | sharefull | CODE DONE `0ef3aa319`, merging in wave 61 | met on the lead's look: Full's Share compact under the toolbar, More options, 390 fits; Ask publishes without step work |
| 4 | pagecache | in `pre261` (wave 59, `bb3cfb2ee`); not in any preview yet | met: a model page from the CDN in 60 ms, its picture 34 KB; nothing private, unlisted or taken down cached |
| 5 | feedcards | in `pre261` (wave 57); in rel-m380 | met: 4 controls a card and More, no zeros, the challenge sized to its words |
| 6 | firstvisit | CODE DONE `3a26c950e`, proofs then the lead's look | one welcome at every size (Describe it, Start from a picture, Open a set or model), no empty tiles |
| 7 | fullwalk2 | CODE DONE `4a57d5a61`, merging after proofs | a wrapping sub-assembly opens entered (397 of 1,575 sets); the click rule kept |
| 8 | onecta | CODE DONE `49523178f` (08:13Z), merging | met on its proofs: "Open the studio" everywhere, at most one yellow button a screen on 6 pages and de at 390 and 1280 in both themes, the beta bar 32 px |
| 9 | bigframes | briefed, next free slot | carried: **bigframes** |
| 10 | returnvisit | never run (waits on startcut) | folded into **startcut**'s return-visit bar |
| 11 | turnplace | briefed, next free slot | carried: **turnplace** |
| 12 | phonesheets | briefed, next free slot | carried: **phonesheets** |
| 13 | stablesay | briefed, next free slot | carried: **stablesay** |
| 14 | onlythese | never run | carried: **onlythese**, and no longer past parity (below) |
| 15 | mcpreach6 | never run | carried: **mcpreach6** |
| 16 | bags | never run | left for round fifteen (MOC sellers; few meet it) |
| 17 | pilescan | never run | left for round fifteen (measured first) |
| 18 | simplegrow6 | Mirror in Simple parked (mirrev3's FIX FIRST, the third) | Simple's growth goes on as the owner's track |

Beside the units, in `pre261` since round thirteen: design56 (an AI
design's plain faces finished by the app), asframe (a made part's frame no
longer waits on the search index), roofpitch (a roof hung on real hinges),
claimlink and ocbutton (orangecheck's claim link and button), sheetswipe
(the phone's Parts sheet swipes to full), docs8 (12-05's features in the
docs), and five BrickManBill originals.

**Live now:** rel-m378 (`0064cd215`): rel-m376 and the orangecheck consent
fix. **Staged:** rel-m380 from `pre261` `a04d4c75c` (stepstart, feedcards,
design56, ocbutton, asframe, roofpitch, claimlink, sheetswipe); its swoosh
probe reships alone.

## How it was made

- **Every feature** was listed from the verify feature map (106 groups of
  its ~950 sub-features, one line each), and judged against the best
  product doing the same thing. Three research passes read each product's
  own help pages, docs and release notes on 5 and 6 December, and each
  verdict on ours was checked against the feature's recipe in
  `.claude/skills/verify/features/`.
- **The field** was read again on 6 December, 06:33 to 06:40Z: every page
  round thirteen read, each compared with its copy of 5 December
  (`sources/`, `sources.txt`).
- **The site**, signed out, on the rel-m376 preview, in one `heavy` job:
  - pictures of ten pages at 1280, 820 and 390 in Chromium, and at 390 in
    WebKit as an iPhone 13 (`site_shots13.mjs`);
  - the best sites' pages at 1280 and 390 (`others_shots.mjs`): most
    refused the box's browser;
  - LCP, INP, CLS and bytes on a mid phone, three rounds, beside Bluesky
    (`perf.mjs`), and Sketchfab in a second job (`perf14b.mjs`);
  - first bytes and what each page's HTML asks for, by curl, on rel-m376
    and on rel-m380's preview (`static_costs14.py`).
- **Signed in** (a throwaway account each, by the password grant, deleted
  after; each run holding a slot of the live database's lock through
  `live_db.sh`): WebKit as an iPhone at 390 and the tablet at 820 walking
  round twelve's three walks (`walk.mjs`); the connector walk (a person's
  Claude Code on the subscription, given only the studio tab's connector
  address, `connector_walk.mjs`); the studio's first and return visit
  (`load_check.mjs`, 1280 and `--phone`) and a person's acts (`acts.mjs`).
  **None of these ran.** They were queued at 06:31Z, given `heavy` slots at
  06:58Z, and waited an hour on the live database's lock, which rel-m380's
  train held from 06:08Z (its reshipped checks, then its checks that need
  the database alone); they gave up at 07:58Z (exit 75), were started again
  with a 90-minute wait, and were stopped at the bound, still waiting.
  `relaunch.sh` starts all four again when the lock is free; round
  thirteen's numbers on this same build stand in below, marked as its.
- **The desktop studio** from a locked snapshot of `pre261`
  (`uxplan14-snap` at `bb3cfb2ee`, its import copied from the `pre261` tree
  of the same code and checked current by `fresh_import.sh --check`), one
  app at a time through `tools/probe.sh`: Simple at 390 by finger and at
  1280 by mouse (`simplemore_probe`, both ran), and frames while building on
  75969-1 and Orthanc (`cadtask_frames`, ran at 08:35Z after 90 minutes in
  the queue; `probe.sh` calls it failed only because a measure prints no
  "ok" line). Full was judged in the browser, the same studio built for the
  web, as in round thirteen.
- **The box** ran at loads of 10 to 93 (93 at the start, 10 to 20 after 08:00Z). Seconds are this box's
  at that load, not a phone's; counts and bytes are not stretched.

## Every feature against the best

Every feature a person can reach, grouped from the verify feature map
(`.claude/skills/verify/features/*.md`, each area's "Sub-features"; the list
with each recipe's place is `bench/results/uxplan14-2026-12-06/features_list.txt`).
For each: the best product doing the same thing, with a source; where ours
stands; and the one change that would make ours amazing, with a bar a unit
can be held to. Where a unit of this round owns the change, it is named in
bold.

How a verdict is judged: **ahead** means ours does what the best does there
and more; **level**, near enough the same; **behind**, the best does
something a person reaches for that ours does not. Sources in brackets are
COMPETITIVE.md's tags; a site name is a page read on 5 or 6 December
(`research*/` in the round's scratch lists each URL).

**106 features: ahead in 58, level in 33, behind in 15.** Level is not
amazing: the 33 level rows are where a person can feel that another product
does the same thing as well, and each row's last column is the change that
would put ours past it.

### The studio: building

| # | feature | the best at it | ours | what would make ours amazing |
|---|---|---|---|---|
| S1 | Place and remove | Studio 2.26.11_1: the part stays in hand and snaps and turns to fit [sc-st-snap] | **level**: Select at rest, a ghost, repeat insert, a red striped ghost where it cannot go; but the frame that puts a part down took 59 to 94 ms in the browser (round 13, load 84 to 90) | the brick lands in the frame you click: the put's frame 16 ms or less of app work on the car in the browser (**bigframes**) |
| S2 | Select | Figma: Ctrl-click takes the layer inside any group (help.figma.com) | **ahead**: by colour, part, joined or name, an outline round the silhouette, a hover line; one click on a set's 3004 took 149 parts (fullwalk; fullwalk2 enters a wrapping sub-assembly) | Ctrl-click, or a long press on touch, takes the one part under the pointer at any depth: 1 part in 1 action on 10179 and Orthanc |
| S3 | Move and turn | SketchUp: a length or angle typed while moving (help.sketchup.com) | **ahead**: typed moves (3x, -2py, 30t), handles that snap to 90°, 5° and 1°; R with no room still puts the part in hand (carried twice) | **turnplace**: R turns in place or to the nearest fit and names what blocks it: 0 of 20 presses leave a part in hand |
| S4 | Copy, paste, patterns | SketchUp: copy with Move, then "5x" or "/5" | **ahead**: 11x and /4 as in SketchUp, plus Pattern in a row, round, along a hose or as a grid; every copy checked for room; one undo | patterns stay linked: a 12-post fence restyled by one edit, one undo |
| S5 | Undo and history | Onshape: click a history entry to see the model as it was, before restoring (cad.onshape.com) | **level**: History in words, newest first; Undo says what it took back | a History row hovered shows the model as it was, ghosted, within 100 ms on Orthanc |
| S6 | Snapping to joints | Kinebrick Studio 0.6.4: Connect picks the point; Tab steps through a part's points [sc-kb] | **level**: studs, pins, axles, clips, hinges, track, 1,109 of 1,109 ball joints; a part seats by the joint it was picked up by; N steps | the first aim takes the joint meant: 95% seat on the first aim over `placing_probe`'s real-set pairs |
| S7 | Collision | LDD 4.3 (retired) never let parts overlap; Studio makes collision optional and warns of its cost [sc-st-snap] | **ahead**: an exact 2 LDU lattice, always on | **slidefit**: a refused aim slides to the nearest fit and names what blocks it: 90% of red aims seat within 1 stud |
| S8 | Hide, Show only, Lock | Figma: lock and hide kept in the file (help.figma.com) | **level**: Hide, Show only, Lock, eyes and locks in the tree; a lock is not saved with the model | locks kept in the file and in a shared link: 20 of 20 survive Save, Open and Build together |
| S9 | Replace, Find and replace | Studio 2.26: Replace, and compatible or alternative parts from the status line (studiohelp, Build mode interface) | **ahead**: Replace from the hand or Like this; Find and replace into every sub-model, room checked, one undo; unreached on touch | a held part's sheet offers Swap: a part replaced on a phone in 3 taps or fewer (fullwalk2 brings Replace to touch) |
| S10 | Mirror | Studio 2.26: a mirrored copy of the selection | **ahead**: Shift-M mirrors in place, swaps handed parts (3816 for 3817), keeps the half-stud plane | one press makes the mirrored copy on the far side of the model's centre: 1 action, every handed part swapped |
| S11 | Split, merge, measure | LDCad 1.7: the distance and angle between parts | **ahead**: split and merge by Studio's rules, each part checked; a ruler that snaps to connector centres, angles to 0.1° | two parts selected show their gap and angle in the status bar, with no ruler |
| S12 | Sub-assemblies and the tree | SketchUp: editing inside a component fades the rest (blog.sketchup.com) | **level**: Ctrl-G, a tree with counts, nested `.mpd`, edit inside under a banner, a row dragged to nest it | editing inside fades the rest to 30% and clicks pass through it: 0 wrong-level picks in `grabselect_probe` |
| S13 | Menus, Find a command, keys | Figma's Actions (Ctrl-K): commands, plugins and assets in one box (help.figma.com) | **level**: Ctrl+/ finds every command, greys what cannot run and says why, the last 8 first; your own keys, or Studio's, Mecabricks' or LDCad's; What's this | **cmdparts**: the same box finds parts and colours ("red 1x2 brick", Enter puts it in hand): 95% right on the first row |
| S14 | Properties and panels | Figma: a number field's label dragged scrubs its value | **ahead**: docked columns that fit the window, a layout kept per device, X, Y and Z typed or stepped | the X, Y, Z or Turn label dragged slides the part live, stopping at the last place with room |
| S15 | Phone and tablet layouts | Brick Creator 3D 1.1.2 and Tumbly 1.0.12: native, open at once, within an iPhone's memory [sc-bc3d] [sc-tumbly] | **behind**: made for fingers, 44 pt targets, two fingers undo; but 19 to 40 s to a first visit, 23 s to a return, Pss about 1.6 GB | **startcut**: a return visit on a phone usable in 12 s or less on this box (23.1 s in round 13) |
| S16 | Simple mode | Brick Creator 3D 1.1.2: tap to place on a grid, up to 3,700 parts [sc-bc3d] | **ahead**: every part and colour behind More, More like this, Describe it, Start from a picture; the tray's tiles carry no names | SIMPLE_MORE's next rung: a placed hinge carries one round handle that tilts it in its clicks; an opening door in 4 touches without Full |
| S17 | Posing | StudWorx: joints with a lock and named poses [sc-sw]; Studio poses figures only [sc-st-pose] | **ahead**: hinges, ball joints by hand, a chain by hold-and-drag, keyed Motions, a pose that holds its weight | a pose shelf, named poses kept with the model and ready sit, wave and run: a figure seated in 2 actions |
| S18 | Grab and move on a joint | Kinebrick 0.6.4: gravity, friction and contact [sc-kb] | **behind** Kinebrick, ahead of the rest: bodies turn about their joints, closed loops hold, models tip, swing and coast; only the floor stops them | not this round: faster Lift and Swing and kinefuncs2 are the owner's |
| S19 | Hoses, chains, bands | LDCad 1.7: Bézier paths, bands, springs, length matched to a real part [sc-ld] | **level**: laid by their ends with bend points, the shortest real part that fits; a hose picked in the bin does not start laying (only bands and springs do) | any hose, tube or chain picked in the bin starts laying: 3 actions, no menu |
| S20 | Gears, racks, worms | Kinebrick 0.6.4: gears mesh as they snap; chains and pneumatics run [sc-kb] | **behind**: gears turn at their ratio, racks, self-locking worms, actuators to their stroke; a laid chain drives nothing | not this round: kinefuncs2 is the owner's |
| S21 | Train track | StudWorx: lays track by LDCad's library [sc-sw] | **ahead**: ends join in one drag to 0.5 LDU; 16 curves close a circle to 1 LDU | a loop dragged on the floor fills with track and closes: an oval in 1 drag (20 clicks today) |
| S22 | Stability | Studio 2.26: a stability check that colours weak parts | **ahead**: clutch per joint, Stress, Strengthen, balance; but 346-2 first says "9 parts float", then "stands up" | **stablesay**: the first verdict is the true one: 0 of 50 sets wrong in their first 5 s |
| S23 | Size and weight | Fusion: Properties gives mass and the box's sizes | **ahead**: studs, plates, cm and grams on the status bar | one click draws width, depth and height on the model, in cm |
| S24 | Accessibility and languages | no LEGO CAD works with a screen reader; LeoCAD 26.09 has high-contrast drawing | **ahead** on the desktop (every control named, keys alone, Reduce motion); in the browser a screen reader reaches nothing in the canvas | toolbar, menus, bin and status line read by NVDA and VoiceOver in Chrome: 95% named |
| S25 | First run | Tinkercad's Let's Learn: guided lessons inside the editor, outlines where each shape goes | **behind**: a one-line "Build your first model", never on a phone; firstvisit (proofs) gives one welcome with three ways in, but no guided build | **firstbuild**: a guided first build with ghosts where each brick goes: 8 of 10 scripted newcomers finish 6 bricks in 90 s at 390 and 1280 |

### The studio: parts

| # | feature | the best at it | ours | what would make ours amazing |
|---|---|---|---|---|
| P1 | Part search | Studio 2.26: by number, words, size and `=compatible()` | **ahead**: 28,319 parts across LDraw, BrickLink and Rebrickable names, misspellings, element numbers; 98% of 63 expert queries in the top three | right on builders' own words: 95% in the top three on 200 queries taken from Talk and Ask, 50 ms a key on a phone |
| P2 | The parts bin | Studio 2.26: a building palette, custom palettes, New parts (studiohelp) | **ahead**: categories, Recent, Favourites, Studio-style palettes, 91 techniques, 282 new | Recent, Favourites and palettes follow the account: a star set on the desktop shows on the phone within 5 s (**cloudsync**) |
| P3 | Fits and Like this | Studio 2.26: compatible or alternative parts; Bricksmith's Insert Related | **ahead**: fits by connector, Like this by footprint, kind and height | **fitghosts**: the best fits drawn as ghosts at the selected part's free joints, a click puts one on: a tyre onto its rim in 1 click |
| P4 | Colours | Studio 2.26: every BrickLink colour, and a check for combinations never made | **ahead**: 322 colours drawn as their finish, the years each was made, rare ones flagged; a swatch chosen with parts selected painted nothing (fullwalk2), and the phone's sheet is 70 or more unnamed swatches | **phonesheets**: twelve common colours first and named, a tap paints the selection: Red painted in 1 tap at 390 and 1280 |
| P5 | A part from a photo | Brickognize names a part and its colour; Brickit scans a pile | **level**: Brickognize in the bin's search, the colour it sees put in your hand | the camera live: a part lands in the hand in its colour without a shutter press, 2 s, 80% right on 50 photos |
| P6 | Element numbers | Studio 2.26: element numbers in the list and search; Rebrickable writes a Pick a Brick list | **level**: 41,376 element numbers, in the CSV, the booklet and search | a LEGO Pick a Brick list by element number from the parts list: 95% of lots matched |
| P7 | The element maker | Studio's PartDesigner, a separate app [sc-st-pd] | **ahead**: bricks, slopes, brackets, side-stud and Technic bricks at any size, in the app, with real connectors | a part's handle dragged (a 1 x 4 out to a 1 x 7) makes that element on the spot |
| P8 | Prints and stickers | Mecabricks' Part Manager; Studio's decals on 28 parts | **ahead**: prints on any face of any part, stickers with a true-size PDF, saved as LDraw | a picture dropped on a part's face is printed there, fitted to the face: 1 drag |
| P9 | Own moulds and 3D files | Studio's PartDesigner: OBJ and DAT in with connections | **ahead**: sculpted moulds keep their connectors; a mould maker; your own part from a 3D file | a 3D file's studs, anti-studs and pin holes found by themselves: 90% on 20 test STLs |
| P10 | Minifigures | LEGO's Create a Minifigure: three steps, real parts (lego.com) | **ahead**: 15 slots, every mould, prints, your own hair; the site's maker | a figure described ("knight, blue cape, red plume") is dressed by your Claude from real parts: 8 of 10 right on a blind look |

### The studio: seeing it

| # | feature | the best at it | ours | what would make ours amazing |
|---|---|---|---|---|
| V1 | The camera | Studio 2.26's navigation; the view cube of Onshape and Fusion | **ahead**: three control schemes, a view cube with a pan pad, a split orthographic view, a two-finger twist | **bigframes**: an orbit of a set stays smooth in the browser: the worst frame 50 ms or less on 75969-1 (1,008 ms in round 13) |
| V2 | Cut-away and x-ray | Fusion's Section Analysis | **ahead** of the LEGO tools, level with Fusion: cuts along an axis or by a box, sphere or cylinder; x-ray | with K, a face clicked lays the cut on it: 2 actions |
| V3 | Connection points | Kinebrick 0.6.4: Tab steps a part's points; anti-studs drawn only where a stud fits [sc-kb] | **level**: marks lit where the part in hand fits; N steps | a lit mark tapped or clicked seats the part there: a pin into a chosen hole in 2 actions |
| V4 | Reference picture | Fusion's Calibrate: two points on the picture and their real distance | **level**: on the floor or standing, width in studs, opacity, lock, saved | two points clicked and "32 studs" typed scales it to 1 LDU, in 3 actions |
| V5 | Saved views | SketchUp's Scenes keep camera, cuts, hidden geometry and style | **level**: named views in the file, keys, each rendered; the camera only | a saved view keeps the cut, x-ray, hidden parts and step, and glides there in 400 ms |
| V6 | Big models | Kinebrick 0.6.4: 60 fps at rest, picking 9 times faster [sc-kb] | **ahead**: 200,000 bricks at 131 fps; Orthanc opens in a browser; but Select all took 542 ms on Orthanc and 195 ms on 75969-1 in the browser | **bigframes**: Select all on Orthanc in one frame of 33 ms or less |

### Steps, render and motion

| # | feature | the best at it | ours | what would make ours amazing |
|---|---|---|---|---|
| B1 | Build steps | Studio 2.26's Step Editor: "Divide into steps", best on simple studs-up builds [sc-st-im] | **ahead**: any model's steps worked out, the author's kept, a step found by part in 72 ms; a set opens at step 1 (stepstart, staged) | worked-out steps as easy as LEGO's own: a blind judge ties the real booklet on 10 of 20 held-out sets |
| B2 | Editing steps | Studio's Step Editor: parts dragged between steps | **ahead**: move, merge, split, name, New step, one undo each | a part dragged onto any cell of the step row moves there: one drag, one undo |
| B3 | The booklet | StudWorx 2026-11-29: counts on every step, a sub-model's picture, a watermark, fields, pointer shapes [sc-sw] | **behind**, narrower: pages by hand, a cover, callouts, parts lists; page tools are parked (the owner's) | numbered bags, each with its own parts page (round thirteen's **bags**, left for round fifteen) |
| B4 | The booklet out | Studio 2.26: PDF and PNG from Page Layout | **ahead**: a PDF with its fonts, 300 dpi PNG, and a web page with no script | the 1,895-part castle's PDF in the browser in 60 s |
| B5 | Build along | LEGO Builder app: 3D steps, progress kept; Tumbly reads steps aloud [sc-tumbly] | **level**: steps read aloud, parts ticked, the next lit | **voicesteps**: "next", "back", "again" said aloud: 95% of 50 commands acted on within 1 s |
| B6 | The building video | Studio 2.26's Eyesight animation [sc-st-render] | **ahead**: the camera follows each step; WebP and GIF, MP4 on the desktop | sub-assemblies built beside the model, then flown in at their step |
| R1 | Render | KeyShot Studio 2026.2 | **ahead** of the LEGO tools: path traced in the app and in the browser; behind a photograph (the judge still picks it 18 to 19 times in 20) | not this round: realism is paused by the lead until a new angle |
| R2 | Turntable, GIF, video | KeyShot 2026.2: turntables and camera paths on a timeline | **level**: 24 to 72 frames, GIF, a render queue, a camera flown by motion keys; MP4 on the desktop only | **reel**: one press makes a 9:16 MP4 in the browser: 15 s at 1080 x 1920 in 60 s, playing in iOS Photos |
| R3 | Line art and comic | Blender 5.2's Line Art and Freestyle | **ahead** of the LEGO tools: Line art and Comic looks, as pictures | line art saved as SVG for colouring pages and cutters |
| R4 | Lights and HDRIs | KeyShot Studio: an HDRI library and editor | **behind** on choice: up to 8 lamps in the model, but 3 fixed HDRIs | any `.hdr` dropped in (paused with realism) |
| R5 | Mosaics and LEGO Art | LEGO Art; BrickArt and Mosaic Designer apps | **ahead**: tiles, quarter circles, relief, your colours, Claude revising its plan | a LEGO Art set you own remade into your photo from its own pieces, by count |
| M1 | Motions | Mecabricks' animation editor; Blender's Graph Editor [sc-mb] | **ahead** of LEGO CAD: named motions, Record by dragging, eased keys, sequences; no lanes | one timeline with each motion and the camera as a lane: 3 motions retimed in 3 drags |
| M2 | Simulate | Kinebrick 0.6.4: gravity, friction, contact, pneumatics, chains, ball runs [sc-kb] | **behind**: gears, motors to their stall, hub programs; 391 functions to its 721 | not this round: kinefuncs2 is the owner's |
| M3 | Driving a path | Kinebrick (0.3 and on): carts follow a drawn path [sc-kb] | **behind**, narrowly: legs typed (straight 32, left 90), wheels roll true, the rack steers | a route drawn on the floor is driven, the camera following (left for later) |

### Files, the collection, together and the AI

| # | feature | the best at it | ours | what would make ours amazing |
|---|---|---|---|---|
| F1 | Save and reopen | LDCad 1.7: full MPD, its meta kept [sc-ld] | **ahead**: untouched lines kept byte for byte | a live LDraw text pane beside the 3D, edits both ways |
| F2 | The library and versions | Onshape: versions, branches, Compare (cad.onshape.com) | **level**: 1,575 sets and community models, 20 saves kept, compare with ghosts; versions on one device | **cloudsync**: a model's saves kept with the account, any one opened on another device |
| F3 | Studio and LDD files in | Studio 2.26 opens `.io` and imports `.lxf` [sc-st-export] | **level**: reads `.io` (locked too) and `.lxf`; a part with no match is named | 50 random Studio gallery files open whole: 0 missing parts |
| F4 | 3D out | Mecabricks: Blender export with logos and bevels [sc-mb] | **ahead**: instanced GLB, OBJ, STL, 3MF at real size; AR | Best's geometry out (logo studs, rounded edges), so Blender matches |
| F5 | Lists for shops | Studio 2.26: a wanted list uploaded in a click, with prices [sc-st-coll] | **behind**: XML and CSV files; upload and prices need BrickLink's keys (the owner's) | one press into the person's own Rebrickable account with their token: every lot matched |
| F6 | Kept with the account | Google Docs: every change kept, on any device | **level**: autosave on each device, Save to the account, a return opens the latest Save | **cloudsync**: the phone opens where the laptop stopped: another device shows the last edit within 10 s |
| F7 | Tabs and windows | Figma: file tabs, paste across files | **level**: a new tab or window, paste across tabs, a model put into this one | a second model open beside, sub-assemblies dragged across |
| F8 | Rename and delete | Google Drive: rename in place, Trash for 30 days | **level**: renamekit2 (in review) renames in place; a delete is kept only in that tab | a Trash kept with the account for 30 days |
| K1 | Brickify | NiemanSculpt 2.4.3: slopes, wedges, SNOT six ways; Brick Workshop 1.5.0 | **ahead**: SNOT four ways, each checked, a stand, steps, from a collection | a blind judge prefers ours to NiemanSculpt's on 10 of 14 (the snot track) |
| C1 | My collection | Rebrickable; Stackable 1.4.1 and Brickit scan a pile [sc-stackable] | **behind** the phone apps: sets, loose parts, Rebrickable and BrickLink in; no camera | a pile photographed adds its parts (round thirteen's **pilescan**, left for round fifteen) |
| C2 | What can I build | Rebrickable's Build; BrickBuilder AI, whose README says "Pip can build ... from your own parts inventory" | **level**: 20,183 sets and 1,575 models ranked by what you own; the assistant hears what you own, but nothing checks the design against it | **onlythese**: a design made only from what you own, checked by part, colour and count: 12 of 12 briefs |
| C3 | Missing parts, compare | Rebrickable's inventories | **ahead**: missing marks kept across imports; In both, Only in A, Only in B, buy lists for three shops | a missing part flagged at its step in Build it, with a swap from your own |
| C4 | Where each part is kept | Brickit Pockets: numbered bags (brickit.app) | **ahead**: a place per part and colour, in the booklet as "from drawer 3" | Gather by drawer: the next bag's parts in drawer order |
| T1 | Build together | Figma: live cursors, follow, spotlight; Studio removed Build Together [sc-st-rel] | **ahead**, alone: each their own undo, locks, pointers, Follow, Point it out | the other screen sees an edit within 150 ms at p95 |
| T2 | Pins on parts | Google Docs: assign, resolve, reopen, mail | **ahead** on where it sits: pinned to a part, across versions, resolved, notified | open pins drawn on their parts in the author's studio, Resolve beside each |
| A1 | Design from a sentence | BrickBuilder AI: text or picture to a checked model | **ahead** in depth: 80 tools, every brick checked, a real CAD; a design takes 10 to 34 minutes | a standing first draft within a minute, refined in place (the design track) |
| A2 | Start from a picture | BrickBuilder AI: a picture to a 3D brick model | **behind** on intent: Simple's Start from a picture lays a flat mosaic | a photograph made a 3D model by your Claude, the mosaic second (the design track) |
| A3 | Claude on the selection | Photoshop's Generative Fill: select, type, pick a variation | **ahead**: a chip naming the selection, edits fenced to it, changes outside refused | three checked variants in place, one tap to swap |
| A4 | The connector and MCP | MCP Apps (26 January): interactive pages inside Claude and ChatGPT chats | **ahead** in reach: 80 tools in claude.ai, Claude Code and ChatGPT; a build needs a studio tab open | a design made with no studio tab open, turnable in the chat (named under past parity; not this round); this round, **mcpreach6**: 0 stalls and 0 guesses on the round's three connector tasks |
| A5 | Sketch first | Midjourney V8: a grid, Vary, pick | **ahead** in substance: three checked sketches, a blind second design; the sketches took 132 s of a 622 s session | three sketches that turn, in 30 s |

### The site

| # | feature | the best at it | ours | what would make ours amazing |
|---|---|---|---|---|
| W1 | The home as the feed | MakerWorld: a grid of builds, one count a card [SOCIAL.md] | **level**: one stream of builds, Talk and challenges, four controls a card (feedcards); a stranger's phone meets the pitch first | **phonefirst**: 2 whole builds in a 390 x 844 first screen |
| W2 | Header and search | GitHub: a search box atop every page (docs.github.com) | **behind**: a typo-proof engine, but no search in the header; the home's box is for the signed-in | **headsearch**: one box on every page, "/" anywhere, rows within 150 ms |
| W3 | The gallery | Sketchfab: Staff Picks, Popular by time window | **level**: a pick in 3D, Top builds, windows, filters, You can build now, no zeros | the first row drawn by the server: LCP 2.5 s or less on a mid phone (below) |
| W4 | A model's page | Sketchfab: the viewer is the page | **ahead**: 3D, steps, versions, Tested, shop lists; from the CDN in 60 ms (pagecache) | **clipall**: the picture dragged turns at once |
| W5 | Into the studio | Printables: one "Open in PrusaSlicer" (help.prusa3d.com) | **behind**: four or five names for the way in | onecta's bar (CODE DONE, merging): one name, one yellow button a screen |
| W6 | Embeds and link previews | Sketchfab: a player card that plays in X, Discord, Slack | **ahead** in kind: a 3D embed, oEmbed, a turning og:video, a post kit; a clip only once the designer comes back | **clipall**: the clip made at publish: every listed link turns when pasted |
| W7 | Play, open at a step | Sketchfab: `?annotation=N` opens at a point (help.sketchfab.com) | **ahead** on play; but steps live only in the studio, 18.4 MB away | **pagesteps**: a model's or set's steps on its own page in 3D: step 1 within 1.5 s, 0 studio bytes |
| W8 | In your room | Sketchfab: AR on a phone, a QR code on a computer | **level**: Quick Look and WebXR; nothing offered on a computer | a QR code on a computer into the room: 2 taps on the phone |
| W9 | Comments | Figma: comments pinned to a spot | **ahead**: replies, mentions, on a step, hide, report, block | a comment on a part in the page's 3D, in 3 taps |
| W10 | Likes and follows | Bluesky: starter packs of up to 150 people and 3 feeds (bsky.social) | **level**: likes, follows, Following, a designers' rail, a list followed | **starterpacks**: theme packs with Follow all: Following filled in 1 tap |
| W11 | Notifications | GitHub: Done, Saved, each kind to web, email or push | **level**: grouped, 11 kinds, the newest five, mute, push, a daily mail | a notice's More sets its kind per place, 2 taps |
| W12 | A person's page | Printables: tabs, badges, levels | **level** to ahead: a banner, a 3D minifig, pins, never a 0, achievements, More like | **phonefirst**: the head folded to one row, 2 builds in the first phone screen |
| W13 | Settings | GitHub: account data exported | **level**: one panel; no export | Download everything: one press, 60 s for 100 models |
| W14 | Sign-in | GitHub: passkeys, one step | **level**: 8 code boxes filled from the mail; orangecheck an equal way in | passkeys after the first code (named, not planned: sign-in's risk) |
| W15 | Talk | Discourse: likes, Summarize, Solved (discourse.org) | **level**: boards, pages, sorts, unread, answers, quotes, drafts; no like on a post | **talklikes**: a ♥ on every post, 1 tap |
| W16 | Ask the builders | Discourse's Solved | **ahead**: asked at a step in 3D, parts lit, Answer on this part; it hung over a minute in round 13 (sharefull asks without the step work) | sharefull's bar holds: answered or refused within 10 s |
| W17 | Challenges | Strava: Join, progress, a trophy case (support.strava.com) | **ahead** on the page, thin on entries; Enter lists only gallery models | a file entered from the dialog, in 3 taps |
| W18 | Lists | Letterboxd: three marks on every poster, lists | **level** with Letterboxd, ahead of the LEGO sites | "You own 7 of 24, 3 buildable now" on every list |
| W19 | Remixes | Printables: parents and children credited | **ahead**: what changed in words and 3D, the tree, alternates counted | "changed 14 parts" on every remix card |
| W20 | Work in progress | GitHub: any two commits compared | **ahead**: WIP and Finished versions, a log with pictures | Compare on each log row, 1 tap |
| W21 | Build photos | Printables' Makes | **level**: I built it, a Builds tab, a photo strip | I built it opens the camera: 2 taps |
| W22 | The library and set pages | Brickset: set pages with ratings and inventory | **ahead** in 3D: 1,576 LDraw sets in 3D, Build it, Ask its builders | **pagesteps**: a set's instructions on its own page |
| W23 | Designers | Dribbble: designers by skill and place (dribbble.com) | **behind**: designer pages and numbers, but no page to browse builders | **starterpacks**: /builders by theme |
| W24 | Share from a file | MakerWorld's web upload | **level**: `.io`, `.ldr` and `.mpd` read in the browser, pictures drawn from the scene | a file dropped on any page shares it |
| W25 | The docs | Stripe's docs (docs.stripe.com) | **level**: generated pictures, Ctrl-K, `llms.txt`; on a phone two searches and a Ctrl K hint | "Do it in the studio" on every how-to |
| W26 | Safety | Instagram's Hidden Words | **ahead** of the LEGO sites: report, a silent block, the names filter, takedown | a designer's own hidden words |
| W27 | Theme and languages | GitHub's themes | **ahead**: the theme kept with the account; the main pages in de, fr and es; profiles in English | `/de/u/<handle>`: 0 English words in a German page's chrome |
| W28 | The site for everyone | GitHub's themes and keyboard paths | **ahead**: axe 0 serious on 356 states, 79 keyboard checks | a text booklet of every model's steps, as LEGO's Audio and Braille instructions |
| W29 | The owner's console | Discourse's review queue | **ahead** for its size | one review queue, 2 keys an item |
| W30 | The studio's first visit | Figma: its Wasm start cut threefold (figma.com blog) | **behind**: a brick-built loading page; but 15 to 22 s cold to controls, 15 s warm, a 6.7 s compile each visit | **startcut** |
| W31 | Watching a build live | Figma's Spotlight | **ahead**: live watching, chat, a seat, Building now | a follower told "<name> is building live" within 30 s |

**The behinds among them, worst first:** the studio's first and return
visit (S15, W30); no header search (W2); four names for the way into the
studio (W5, onecta CODE DONE); a first run with no guided build (S25); no page
to browse builders (W23); Start from a picture lays a mosaic (A2); the
collection without a camera (C1); shop lists without upload (F5, the
owner's keys); the booklet against StudWorx (B3, page tools parked); HDRIs
(R4, realism paused); and Kinebrick's physics and drawn paths (S18, S20, M2,
M3, the owner's).

## The web: what a person meets

Round thirteen walked this same build (rel-m376) at 1280 and 390 the day
before; its rough edges and pictures stand, and those `pre261` fixes are in
"Where round thirteen's units stand". This round added the site's pages at
four sizes, WebKit as an iPhone included, and the desktop's Simple.

**WebKit as an iPhone (390) and the tablet (820), signed in:** never ran,
held behind rel-m380's checks on the live database's lock
(`web/webkit_1.log`, `web/webkit.log`, `web/tablet*.log`); round
thirteen's walks at 1280 and 390 stand for this build until they run.

**Signed out at 390 in WebKit** (the site's ten pages): every page answered
200 and drew; 0 controls under 44 points on nine pages, 7 on Talk's rows
(above); the model page drew in 5.0 s in WebKit against 19 s in Chromium at
the same size, whose 3D view starts behind the picture.

**Still true on live, and not yet fixed in `pre261`** (round thirteen's
list, re-read against `git log origin/pre261`):
- R with no room puts the part in hand, and a colour typed next does
  nothing (**turnplace**, carried three rounds;
  [picture](img/appux13/r_no_room_1280.png));
- an official set first says "9 parts float; leans past what holds it",
  then "stands up" (**stablesay**);
- the phone's colour sheet: 70 or more unnamed swatches over the model;
  Simple's tray tiles unnamed; its step strip hides cell 10
  (**phonesheets**; [picture](img/appux13/colour_sheet_390.png));
- the desktop's Simple at 390: a 1 x 8 dragged out of the sheet and let go
  over the plate puts nothing, 4 FAILs again today on the snapshot (load 60)
  (**phonesheets**);
- the phone's return visit and its broken Continue tile (**startcut**,
  which takes returnvisit's bar; [picture](img/appux13/return_tile_390.png));
- a 1 s frame orbiting a set in the browser; Select all 195 ms on 75969-1
  (**bigframes**).

**Fixed in `pre261` and waiting for a release:** a set at its last step
(stepstart), Full's Share over the menu bar and Ask hanging (sharefull),
seven controls a feed card and zeros (feedcards), a 30 s page cache and a
240 KB picture (pagecache), a newcomer dropped into Full (firstvisit), one
click taking 149 parts in a set (fullwalk2), four names for the studio and
four yellow buttons (onecta, CODE DONE and merging).

## The connector: a person's Claude designing

Three tasks on the rel-m376 preview, as a person runs them: the studio open
in a browser tab signed in as a throwaway account, its connector address
copied as a person copies it, and Claude Code on the subscription (no API
key) given only that address (`connector_walk.mjs`, `mcp/prompts.txt`):
1. a red London double-decker bus at Creator quality, then where it guessed;
2. the bus's roof on hinges, a driver, steering front wheels;
3. a motorised Ferris wheel run in Simulate.

**It never ran**, for the third round running: held behind rel-m380's
checks on the live database's lock (`mcp/run_1.log`, `mcp/run.log`; the
second start cut to tasks 1 and 2, `mcp/prompts14.txt`). Tasks and script
are ready for the lead (`run_mcp2.sh`). A connector walk that never runs
because releases hold the lock is itself a gap: mcpreach6 should run it
first thing, between trains, before it changes anything. Round twelve's
walk (150 calls, every model standing)
named the guesses mcpreach6 carries: accessories and headwear found by the
wrong word, a tile laid flat when asked for on a face, a PF motor's speed
taking four calls, a cable's free end, and `replace_parts` saying "no room"
without naming what is in the way.

## Speed

### The site on a mid phone

Signed out, cold, on the rel-m376 preview; Chromium emulating a Moto G
class phone (412 x 915 at 2.625x, CPU slowed 4 times, Lighthouse's slow 4G:
150 ms, 1.6 Mbps); three rounds, medians (`site/perf/medians.json`,
`site/perf/costs.txt`). Reddit and Printables answered the box's browser
with a challenge page, so Bluesky stands in as the first social site, and
Sketchfab, a model-sharing site with a 3D viewer like ours, is the second
(a second job, `site/perf_sketchfab/`). Sketchfab's own pages gave no
largest paint on two of its three pages in all three rounds (the viewer's
area stayed blank, and no picture loaded after the first round), so only
its first feed visit gives an LCP.

| page | LCP | INP (one tap) | CLS | first byte | KB | JS KB | what the LCP waits on |
|---|---|---|---|---|---|---|---|
| home | 1,884 ms | 32 ms | 0 | 142 ms | 423 | 145 | the studio's phone picture (20 KB) |
| a model (`/m/j4cZU8nYT4`) | **5,072 ms** | 40 ms | 0.001 | 130 ms | 803 | 191 | `.cutout.png`, 240 KB, 3.7 s on the wire |
| gallery | **3,348 ms** | 64 ms | 0 | 138 ms | 475 | 154 | the first card's picture, found only once the cards are drawn by script |
| a profile (`/u/brickmanbill`) | **3,124 ms** | 32 ms | 0 | 137 ms | 452 | 131 | first paint itself: `site.css` (49 KB) and `directory.css` (24 KB) both block it |
| Talk | 1,996 ms | 48 ms | 0 | 132 ms | 383 | 149 | text |
| docs | 1,092 ms | 32 ms | 0 | 133 ms | 351 | 111 | text |
| Bluesky's feed | 19,416 ms | 184 ms | 0 | 301 ms | 3,371 | 2,999 | its app's 3 MB of script |
| Bluesky's post | 19,520 ms | 464 ms | 0.336 | 443 ms | 3,373 | 2,999 | the same |
| Bluesky's profile | 19,532 ms | 320 ms | 0 | 472 ms | 3,375 | 2,999 | the same |
| Sketchfab's popular (first visit) | 9,128 ms | — | 0 | 119 ms | 1,625 | 971 | a card's picture behind 1 MB of script |
| Sketchfab's model page | none painted | — | 0 | 52 ms | 355 | 321 | its viewer, blank at load |
| Sketchfab's profile | none painted | — | 0 | 746 ms | 308 | 303 | — |

- **Every page answers a tap within 120 ms** at its worst run, and nothing
  shifts. Ours beat Bluesky on every measure, by ten times on LCP, and
  Sketchfab's popular page by almost three times on its one measured visit;
  Sketchfab's model page shows its viewer's space blank while ours shows the
  model's picture at once.
- **Three pages miss Google's 2.5 s "good" LCP:** the model page (5.1 s),
  the gallery (3.3 s) and a profile (3.1 s).
- By curl from this box (unthrottled, `site/static_m376/`), first bytes are
  123 to 275 ms when the CDN holds the page, and 842 ms (Talk) to 1,822 ms
  (a model) when it does not: rel-m376 keeps server-made pages for 30 s.

**The site's top costs, each with its cause:**
1. **The model page's picture is a 240 KB PNG** (`/m/<id>.cutout.png`),
   at high priority, one size for every screen: 3.7 s of the 5.1 s on slow
   4G. **Fixed in `pre261`** by pagecache (a 34 KB WebP at the screen's
   size); not yet in any preview, so not measured here. The next release's
   preview should read about 2 s.
2. **The gallery's and a profile's first pictures are found late.** Their
   cards are drawn by `card.js` after it and `follow.js` load, so the
   browser learns of the first picture only then. A first row in the
   server's HTML with its picture preloaded, as the home's hero is, would
   take each under 2.5 s (W3's bar).
3. **Two stylesheets block first paint** on the model, profile and Talk
   pages: `site.css` (49 KB, 1.4 to 1.8 s on slow 4G) and `directory.css`
   (24 KB). Their first screen's rules inline, the rest after, is the usual
   cure.
4. **Signed out, every page still loads the sign-in code:** `account.js`
   (21 KB) and `card.js` (29 KB) through `follow.js`. pagecache split the
   sign-in dialogs out in `pre261` (99 to 86 KB of first-visit script on the
   home).
5. **Decoration on every first visit:** `mark-turn.webp` (47 KB) turns the
   header's mark.

### The studio: first and return visit

This round's `load_check` (3 cold and 3 warm loads at 1280 and
`--phone`) and acts never ran, held behind rel-m380's checks on the live
database's lock (`perf/`). Round thirteen measured the same build
(rel-m376) by `load_check`, and nothing in the start has changed on live
since:

| | engine banner | compile | catalogue | interface | to working, cold / warm | load |
|---|---|---|---|---|---|---|
| 1280 | 6.3 / 2.1 s | 6.3 / 6.7 s | 1.1 / 1.1 s | 1.4 / 1.7 s | 22.4 / 15.3 s | 30 to 53 |
| phone | 9.2 / 3.3 s | 11.7 / 10.0 s | 1.7 / 1.9 s | 4.2 / 2.5 s | 40.4 / 23.1 s (first frame) | 80 to 103 |

- A first visit fetches 18.4 MB; a return fetches nothing. **The compile is
  the one phase a cache does not shorten**, and it is paid on every visit.
- The cost a person meets first, every time: **startcut**. pagesteps takes
  the follower, who only wants the steps, off this path altogether.

### Frames while building

**The desktop, this round,** from the `pre261` snapshot through `gpu` at
1400 x 900 (`cadtask_frames`, `studio/desktop_frames.json`; median / worst
whole frame; load 16 to 17, a quiet box):

| | orbit | place | Select all | delete | undo | a step | idle | open | timeline open |
|---|---|---|---|---|---|---|---|---|---|
| 75969-1 (925 parts) | 13.4 / 19.0 ms | 14.4 / **130.8** ms | 15.2 / 62.2 ms | 14.7 / 42.4 ms | 19.7 / 40.0 ms | 14.8 / 22.0 ms | 12.4 / 15.1 ms | 1.06 s | 0.78 s |
| Orthanc (9,429 parts) | 19.1 / 70.8 ms | 18.1 / 25.2 ms | 27.7 / **440.4** ms | 19.6 / 80.4 ms | 20.2 / **122.9** ms | 17.9 / 24.9 ms | 19.2 / 24.0 ms | 1.51 s | **2.22 s** |

- Round thirteen read Orthanc's Select all at 542 ms and 75969-1's sweep
  at 296 ms worst, at loads of 37 to 64; today's quiet box reads 440 and
  131 ms. A different load, so not a measure of change, but **Select all
  on Orthanc is still the longest frame in the studio, near half a
  second**, and Orthanc's timeline takes 2.2 s to open.
- Every median is under 28 ms, inside two frames at 60 Hz.

Round thirteen's frames on the same build, the app's own work per frame
(p50 / p95 / worst), at 1280 by mouse on the car (61 parts), loads 65 to 93:

| act | app work | to what shows (fenced) |
|---|---|---|
| orbit | 18.3 / 94.8 / 124 ms | 2.1 to 3.0 s |
| place (the sweep; the put's own frame) | 20.9 / 108 / 121 ms; the put 59 to 94 ms | 0.8 to 1.6 s |
| lift (its frame; the carry) | 81 to 109 ms; 13.6 / 60.7 / 63 ms | 0.48 to 0.77 s |
| paint, 2 parts / all 61 | 18.8 / 42 / 42 ms; 32.4 / 44 / 44 ms | 0.38 to 0.75 s |

- 75969-1 (925 parts) in the browser at 1400 x 900: an orbit's worst whole
  frame 1,008 ms; Select all one frame of 194.6 ms.
- On the desktop: Orthanc's Select all 542 ms; a part swept over 75969-1 at
  worst 296 ms.
- liftframe3 (in `pre261`) cut pick, lift and put-back on a big copied
  model by a third to a fifth; asframe (in `pre261`) took a made part's
  frame off the search index's lock.

**The top costs in the studio, each with its cause:**
1. **The compile on every visit** (above): Godot's web build compiles every
   script the first screen names, each visit; the cache holds the bytes,
   not the compiled code (**startcut**).
2. **A put's frame of 59 to 94 ms, a lift's of 81 to 109 ms in the
   browser**: each re-reads what a placed part touches on the main thread
   (liftframe3 cut the lift's floor walk; the put is next) (**bigframes**).
3. **Big models' long frames:** Select all outlines every part in one
   frame (440 ms on Orthanc on the desktop today, 195 ms on 75969-1 in the
   browser); an undo on Orthanc 123 ms; an orbit of a set in the browser
   redraws every part's outline mask (**bigframes**).

## Beauty

The site's pages at 1280, 820 and 390 in Chromium, and at 390 in WebKit as
an iPhone 13, signed out, on the rel-m376 preview (`site/shots/`,
`site/shots_webkit/`). The best sites beside them could not be pictured
this round: Printables and Rebrickable answered the box's browser with a
Cloudflare challenge, BrickLink with an error page, and Mecabricks drew an
empty page in the time given. Round thirteen's look at Printables and
MakerWorld stands: one primary action a page, quiet cards (a picture, a
title, one count), an item page that leads with its picture.

**What looks amateur, crowded or off the design system, worst first:**
1. **Yellow everywhere on a phone.** Every first screen at 390 has three
   or four yellow buttons: the beta bar's Join, the header's Open the app,
   and the page's own (Start building, free; View in 3D and Build it; Start
   a thread; Share yours). Yellow means "the one thing to do"; four of them
   mean none. onecta (CODE DONE 08:13Z, merging) makes it one yellow a screen.
   ![](img/appux14/home_iphone.png) ![](img/appux14/model_iphone.png)
2. **The phone home is 15,421 px long**, eighteen screens (8,247 in round
   thirteen), and its first screen holds the pitch, a narrow paragraph
   squeezed beside a phone picture four words to a line, and no build
   (**phonefirst**).
3. **Zeros and one maker.** On live, every gallery card reads "♡ 0 💬 0 ⑂ 0"
   (feedcards removes the zeros in `pre261`), Talk's rows still read
   "0 replies · 1 view", and the gallery's Top row is four of four by
   BrickManBill. A newcomer reads a site nobody uses. Talk's zeros go to
   **talklikes**' bar; the one-maker row to **starterpacks**' (builders to
   follow) and the lead's showcase slot (more makers' builds featured).
   ![](img/appux14/gallery_1280.png)
4. **The model page's right column stops** at 560 px, leaving an empty
   column beside the description at 1280; "2 views" sits as the only count.
   Printables' and MakerWorld's item pages keep the actions and the maker
   in a column that stays in view as the page scrolls.
   ![](img/appux14/model_page_1280.png)
5. **Talk's rows have small targets on a phone:** WebKit counted 7 controls
   under 44 points on `/talk` at 390 (the thread's title, its board, its
   writer, Reply, "11 more challenges"); every other page had 0 or 1.
   sitewalk4's 0-of-29 did not cover Talk's rows. It goes to **talklikes**'
   bar.
   ![](img/appux14/talk_iphone.png)
6. **The desktop's Simple at 390:** the "Every brick" sheet covers the
   whole model, and the tray's tiles carry no names, while the sheet's
   tiles do ("1×2", "2×4"). A 1 x 8 dragged out of the sheet and let go
   over the plate put nothing: the same 4 FAILs as round thirteen
   (`simplemore_probe`, load 60) (**phonesheets**). At 1280 by mouse all
   103 checks passed, but the tray stretches six tiles 200 px wide, each a
   40 px brick in an empty box, under a plate in a sea of grey: room for
   twice the parts, named.
   ![](img/appux14/simple_sheet_390.png) ![](img/appux14/simple_1280.png)

**What is good, and should be kept:** the 1280 home's live studio picture
beside a short pitch; the model page's large picture with View in 3D on it;
the brick-built mark; the gallery's Tested badges and photographed-looking
cards; the docs' calm pages. BrickLink, Rebrickable and Mecabricks are
denser and older; the gap is still to Printables and MakerWorld, and it is
calm, not features.

## What the field shipped since 5 December

The full list with sources is under the scorecard in
[COMPETITIVE.md](COMPETITIVE.md). Every page round thirteen read was read
again on 6 December (copies in `bench/results/uxplan14-2026-12-06/sources/`).

- **No tool shipped a version.** Studio is 2.26.11_1, Kinebrick Studio
  0.6.4 (still 721 of 1,223 functions working), LeoCAD 26.09 (no commit since
  4 December on master or `snap`), LDCad 1.7 b2b, StudWorx 2026-11-29, Brick
  Creator 3D 1.1.2, Stackable 1.4.1, Tumbly 1.0.12. LDraw's newest is still
  2026-11. BrickBench's leaders are unchanged: GPT-6 Astra 1297, GPT-6.1 Sol
  1293, Claude Opus 5.5 1249, BrickWright (Astra) 1136, Claude Opus 5 1101.
- **Studio's help centre**, readable again (it answered 403 on 5 December),
  says in "Required update for Studio" (updated 5 December 16:59Z): "Build
  Together is no longer available in these versions" and "Download links for
  previous versions have been removed from BrickLink.com". No one can get a
  Studio with Build Together now.
- **Tumbly's blocks page was rewritten** as a tap-through T. rex marked
  "Sample data": "Done with a step? Snap it. The camera checks the build and
  shows where a brick goes if one is off". The camera check now has a staged
  demonstration, not a working one.
- **BrickBuilder AI** (10 commits on 5 December): its designer Pip is capped
  at six rounds and repairs drafts on demand, and a viewer can open and check
  a shared draft. Its README says "Pip can build from the full parts catalog
  or from your own parts inventory".
- **New, none a column:** BrickVault (a self-hosted collection tracker with
  BrickLink wanted lists), affinemess-lego (mathematical surfaces in bricks
  with steps), HubDrive (files and sounds to SPIKE hubs from a browser), and
  two empty "LEGO editor" repositories. BrickAGI, a benchmark from April
  (gpt-5.5 leads with 76 of 2,631 points), was found but is not new.

## Past parity: what no tool has

Judged by how many builders would reach for it, and how often:

1. **Any model's or set's steps on its own page, at once (pagesteps).**
   LEGO's Builder app shows official sets' steps in 3D, in a native app.
   Rebrickable and BrickLink offer PDFs; Sketchfab and Mecabricks no steps.
   No site opens every community model's and every set's steps in 3D in the
   browser in a second and a half. Every follower meets it: the highest
   value of the new ones. Rank 2, wave 1.
2. **The next part shown where it goes (fitghosts).** Studio and Bricksmith
   list related parts; none draws them on the free joints to take in one
   click. It makes building faster for everyone and teaches a newcomer what
   fits what. Rank 14: it needs care, and a review.
3. **A refused aim that finds its fit (slidefit).** LDD stopped overlaps
   and Studio leaves collision off; none moves a refused part to the nearest
   fit and names what is in the way. Every builder meets a red ghost daily.
   Rank 11, after turnplace.
4. **A first build guided by ghosts (firstbuild).** Tinkercad teaches inside
   its editor; LEGO's Builder app guides sets. No LEGO CAD teaches a
   newcomer by building with them. Rank 5.
5. **Steps that listen (voicesteps).** Tumbly takes a spoken request and
   reads steps aloud, as Build along does here. Nothing takes "next" said
   with full hands. Rank 16: a smaller audience.
6. **A design built inside the chat, with no tab open.** MCP Apps
   (26 January) lets a server show interactive pages inside Claude and
   ChatGPT. A person's Claude building a model they can turn in the chat,
   with no studio open, is something no tool has. It needs the app's
   checks to run without a browser tab, which is an architecture change, so
   it is named here and not planned this round.
7. **Kept, and still unique here:**
   - live co-editing (Studio removed Build Together on 1 December, and its
     older versions can no longer be downloaded);
   - a person's own Claude designing through 80 tools, every brick checked;
   - Ask the builders at a step, with the part lit;
   - Stress, Lift and Swing;
   - "Where does this part go?" from a photo.
8. **No longer unique:** a design from what you own. BrickBuilder AI's Pip
   "can build ... from your own parts inventory". Round thirteen counted
   onlythese as past parity; it is catching up (rank 19), and its counted
   checks are what would put ours ahead.

## The gaps and the features, ranked

By what a person notices first. "Fixed in `pre261`" rows are listed where
they still show on brickworks.diy, so the release that carries them is
known.

| rank | what | kind | who meets it | unit |
|---|---|---|---|---|
| 1 | the studio's compile on every visit: 15 to 23 s back, 22 to 40 s first | performance, behind (S15, W30) | every studio visitor, every visit | **startcut** |
| 2 | to follow a model's steps a person must open the whole studio | feature, past parity (W7, W22) | every follower, most on phones | **pagesteps** |
| 3 | no search in the header | behind (W2) | every site visitor | **headsearch** |
| 4 | a stranger's phone meets the pitch before any build | intuitive (W1, W12) | every phone visitor signed out | **phonefirst** |
| 5 | a newcomer is given a plate and a bin, no guided build | behind (S25) | every first visit | **firstbuild** |
| 6 | R with no room puts the part in hand (carried three rounds) | rough edge (S3) | every builder, daily | **turnplace** |
| 7 | an official set first says "9 parts float", then "stands up" | rough edge (S22) | everyone opening a set | **stablesay** |
| 8 | the put's frame 59 to 94 ms; an orbit of a set 1 s; Select all 195 to 542 ms | performance (S1, V1, V6) | every builder in a browser; big models | **bigframes** |
| 9 | a part or colour means the bin or palette, not the command box | level (S13) | every builder, daily | **cmdparts** |
| 10 | the phone's colour sheet: 70 unnamed swatches; a swatch with a selection paints nothing; a drag out of Simple's sheet puts nothing (4 FAIL again today) | rough edge (P4) | phone builders | **phonesheets** |
| 11 | a red ghost stays red | past parity (S7) | every builder | **slidefit** |
| 12 | nobody to follow; no page of builders | behind (W10, W23) | every newcomer to the site | **starterpacks** |
| 13 | a link turns only once the designer comes back; the page's picture is still | level (W4, W6) | everyone a link is sent to | **clipall** |
| 14 | the next part never offered in place | past parity (P3) | every builder | **fitghosts** |
| 15 | no like on a Talk post | level (W15) | Talk's readers | **talklikes** |
| 16 | steps cannot be told "next" with full hands | past parity (B5) | followers | **voicesteps** |
| 17 | the connector's guesses and stalls (below) | rough edge (A4) | every person's Claude | **mcpreach6** |
| 18 | no upright MP4 for a reel | level (R2) | sharers | **reel** |
| 19 | a design from what you own, checked | level (C2) | set owners | **onlythese** |
| 20 | the phone opens on the last Save, not the last edit | level (F2, F6, P2) | people on two devices | **cloudsync** |
| — | four names for the way into the studio; three yellow buttons a phone screen; the beta strip | behind (W5) | every site visitor | onecta, CODE DONE and merging |
| — | a set opened at its last step; Full's Share 18 controls; Ask hanging; feed cards of 7 controls; pages cached 30 s; a newcomer in Full on an empty plate | rough edges round 13 named | fixed in `pre261` (stepstart, sharefull, feedcards, pagecache, firstvisit) | the next release |

**Left out, as the brief says:**
- payments and desktop downloads;
- BrickBench submissions;
- new languages (de, fr and es are kept whole);
- provider API keys;
- `.io` into Studio, two-builder booklets and Pybricks;
- suggested edits and faster Lift and Swing (modecopy);
- kinefuncs2, page tools and realism (the owner's, or paused by the lead);
- bags and pilescan (few meet them; round fifteen);
- passkeys (W14): sign-in is where a mistake locks people out; named for a
  later round with its own review.

## The units

Twenty rows in five waves of four, one slot beside them always a
BrickManBill build. Thirteen are new; seven are round thirteen's, carried
with their blocks in [APP_UX13.md](APP_UX13.md): startcut, turnplace,
stablesay, bigframes, phonesheets, onlythese and mcpreach6 (four already
briefed by the lead: bigframes, stablesay, turnplace, phonesheets). Each unit runs in its own
worktree off the next stage.

**The shared registries.** A unit adds its own lines in a block of its own
and changes no one else's:
- `src/ui/shell.gd`'s `_define` and `MENUS`;
- `src/ui/keymap.gd`'s `PRESET_KEYS`;
- `src/net/app_tools.gd`'s `COMMANDS`, `GUIDE`, its tool list and dispatch;
- `tools/mcp_tools.json`;
- `src/ui/language.gd`'s tables and `locale/*.po` (each new word in German,
  French and Spanish);
- `tools/suite/*.txt`, `tools/release/preview_checks.sh`;
- `vercel.json`'s rewrites (one line a route);
- `web/site.css`: a unit adds its own block at the end and edits only its
  own selectors;
- `api/_insights_names.js`.

**Units that change a model's parts, or write the model file, the account's
saves or the collection,** each get one independent review before they
merge, and attack their own save path first:
- **turnplace:** a turn in place moves a part;
- **slidefit** and **fitghosts:** each places parts;
- **phonesheets** and **cmdparts:** each paints parts;
- **cloudsync:** writes the account's saves and a model's file.

**SQL** (written as `supabase/*.sql`, dry-run with `tools/apply_sql.mjs
--dry`, applied by the lead; a replaced function starts from production's
body): **talklikes** (likes on posts), **starterpacks** (a theme's builders,
read-only), **cloudsync** (an autosave row per model, additive).

**The files running units own.** Nothing below touches them until that unit
merges, beyond the registries:
- **onecta** (CODE DONE, merging): `web/_shell.html`, `web/betabar.js`,
  `web/model-page.js`, the model page's buttons in `api/share.js`,
  `web/home-feed.js`'s verbs, `web/view3d.css`, `docs-site`'s phone head;
- **fullwalk2** (merging): `shell.gd`'s `_replace`, `parts_bin.gd`,
  `phone_shell.gd`, the paint and selection paths;
- **firstvisit** (merging): `src/ui/studio_start.gd`,
  `src/ui/simple_start.gd`, `src/ui/model_bar.gd`'s pill;
- **sharefull** (merging): `src/ui/share_panel.gd`;
- **renamekit2** (in review): the name field at its 12 sites;
- **designfric8** (running): `src/ai/`'s check and the design tools.

| # | unit | rank | size | risk | wave, and what it waits on | files it owns | bar |
|---|---|---|---|---|---|---|---|
| 1 | **startcut** | 1 | L | high | 1 | `src/main.gd`'s loads and preloads, `src/boot/`, `tools/export.sh`'s packing, `tools/web/start_closure.py`, the Continue tile's picture | APP_UX13 block 2, plus the return tile |
| 2 | **pagesteps** | 2 | M | medium | 1; its two links after onecta merges | new `web/steps.js` and `api/_steps_page.js`, their route, their `site.css` block; one link on the model page and one on a set's page | below |
| 3 | **headsearch** | 3 | M | low | 2, after onecta (`_shell.html`) | `_shell.html`'s header search, new `web/site-search.js`, a suggest op beside `api/_search.js` | below |
| 4 | **phonefirst** | 4 | M | low | 2, after onecta (`home-feed.js`) | `web/landing.js`'s hero, the feed's first rows, `web/profile.js`'s head | below |
| 5 | **firstbuild** | 5 | M | medium | 2, after firstvisit (`studio_start.gd`) | new `src/ui/first_build.gd`, one entry in the welcome | below |
| 6 | **turnplace** | 6 | S to M | medium | 1 | the turn in `src/ui/edit_verbs.gd`; a colour picked while a part is in hand | APP_UX13 block 11; a review |
| 7 | **stablesay** | 7 | S | low | 1 | `src/assembly/stability.gd`'s first verdict | APP_UX13 block 13, on 50 sets |
| 8 | **bigframes** | 8 | M | medium | 2 | Select all's frame, an orbit's long frame, the put's frame: `src/render/` and the selection's outline | APP_UX13 block 9, plus the put's frame |
| 9 | **cmdparts** | 9 | S to M | low | 3 | `src/ui/command_palette.gd`, new `src/ui/command_parts.gd` | below; a review of its paint |
| 10 | **phonesheets** | 10 | M | low | 3, after fullwalk2 (`phone_shell.gd`) | the phone's colour sheet and More in `phone_shell.gd`; Simple's tray tiles and step strip in `simple_layer.gd` | APP_UX13 block 12, plus a tap paints; a review |
| 11 | **slidefit** | 11 | M | medium | 4, after turnplace | the refused aim's search in `src/assembly/builder.gd`, its words in the status bar | below; a review |
| 12 | **starterpacks** | 12 | M | low | 3 | new `web/builders.js` and its page, an op in `api/_designers.js`, First steps' block in `web/first-steps.js` | below |
| 13 | **clipall** | 13 | M | medium | 4, after sharefull, onecta and pagesteps | the clip at publish in `share_panel.gd`, `api/_clip.js`'s backfill, the picture's drag on the model page | below |
| 14 | **fitghosts** | 14 | M to L | medium | 4 | new `src/ui/fit_ghosts.gd`, a hook where a selection is made | below; a review |
| 15 | **talklikes** | 15 | S | low | 3 | `web/talk.js`'s post row, an op in `api/_talk.js`, `supabase/talk_likes.sql` | below |
| 16 | **voicesteps** | 16 | S to M | low | 4 | the follower's bar in `src/ui/build_mode.gd`, new `web/voice.js` | below |
| 17 | **mcpreach6** | 17 | S to M | low | 5 | APP_UX12's files; this round's connector findings | APP_UX12's bar, plus this round's walk |
| 18 | **reel** | 18 | M | medium | 5 | new `src/render/reel.gd`, the web's encoder bridge | below |
| 19 | **onlythese** | 19 | M | medium | 5, after designfric8 (`src/ai/`) | a parts pool in the design check; "Build something new from this" on a set's page | APP_UX13 block 14 |
| 20 | **cloudsync** | 20 | L | high | 5 | the autosave's upload and the library's account side; Recent, Favourites and palettes kept with the account | below; a review |

**Which can run at once.** Four at a time beside a BrickManBill build.
- **Wave 1:** startcut, pagesteps, turnplace and stablesay. None shares a
  file beyond the registries. Ranks 3 to 5 wait on onecta and firstvisit.
- **Wave 2:** headsearch and phonefirst once onecta merges; firstbuild once
  firstvisit merges; bigframes.
- **Wave 3:** cmdparts, phonesheets (once fullwalk2 merges), starterpacks,
  talklikes.
- **Wave 4:** slidefit once turnplace merges; clipall once sharefull,
  onecta and pagesteps merge; fitghosts; voicesteps.
- **Wave 5:** mcpreach6, reel, onlythese once designfric8 merges, cloudsync.
- **Any free slot:** stablesay, talklikes and starterpacks share no file
  with anything running, and may be pulled forward.

### The units in full

Each block is a brief the lead can paste after the common rules. Every bar
is measured beside `pre261` at the same moment, never against an old number.

**1. startcut (rank 1).** Round thirteen's block 2, carried, with
returnvisit folded in.
- **Why:** the studio compiles its first screen's scripts on every visit.
  It is the one cost every visitor pays every time: in round thirteen, on
  this build, 6.3 s cold and 6.7 s warm at 1280, 11.7 s and 10.0 s on a
  phone; a return visit 15.3 s to working at 1280 and 23.1 s on a phone.
  Figma, a CAD in the browser too, caches its compiled code between visits.
- **Task:** APP_UX13 block 2, as written. Add round thirteen's return
  visit: the Continue tile drew a broken house on the phone, and the console
  logged "Lambda capture at index 0 was freed" at that moment.
- **Bars:** APP_UX13 block 2's (warm compile ×0.5 or better, warm
  interactive ×0.75 or better at 1280 and `--phone`, cold no worse, the
  phone's peak Pss no higher), plus:
  - the Continue tile shows the model it opens, in 5 of 5 return visits at
    390 and 1280;
  - 0 "Lambda capture" errors in those visits' consoles.

**2. pagesteps (rank 2).**
- **Why:** a person who wants to build a shared model or a set presses
  Build it and waits for the whole studio: 18.4 MB and 15 to 40 s on this
  box. LEGO's Builder app opens a set's 3D steps at once, and Sketchfab opens
  a model at any point by its link. The page already has the model in 3D and
  the server already answers `scene.json?step=N`.
- **Task:**
  - `/m/<id>/steps` and `/library/<id>/steps`: the model's own 3D at step
    N, the step's new parts with their pictures and counts, Back and Next,
    a step bar, and the step in the link (`?step=12`).
  - Keys (arrows, space) and swipes; the step a person reached kept on
    their device, as the studio keeps it.
  - "Build it in the studio" from any step opens the studio at that step.
  - Printing gives one page a step.
  - Once onecta has merged: an "Instructions" link on the model page and on
    a set's page, beside Build it, for every model with steps.
- **Bars:**
  - on the mid phone profile of this round's `perf.mjs` (slow 4G, CPU ×4),
    step 1's 3D within 1.5 s of the page's first byte, and 0 bytes of the
    studio fetched;
  - Next and Back show the next step within 100 ms on the car and on
    75969-1 (fenced to the GPU);
  - 20 random library sets and 10 gallery models with steps each open at
    steps 1, middle and last, with the right new parts;
  - de, fr and es; axe 0 serious; 44 px on touch;
  - pictures at 1280, 390 and WebKit as an iPhone, light and dark;
  - a docs page with a picture, and the link on the home's cards if the
    lead's look asks.

**3. headsearch (rank 3).**
- **Why:** no page has a search in its header. A visitor on a model page, a
  profile or Talk cannot search the site; the home's box is for the
  signed-in. GitHub, Printables, Reddit and every large site put one box at
  the top of every page. The engine (`api/_search.js`) already reads what a
  builder means ("deathstar", "milenium falcon").
- **Task:**
  - One box in the header of every page, "/" to focus it anywhere, a
    magnifier on a phone that opens it full width.
  - Suggestions as a person types, grouped: builds, builders, sets, Talk
    threads, docs; Enter opens a results page with the same groups as tabs.
  - Recent searches kept on the device.
- **Bars:**
  - on every page in `site_check`'s list, signed out and in;
  - the first suggestions within 150 ms of a key at p95, from the CDN;
  - 20 builders' queries (taken from Talk and the gallery's own searches)
    right in the first group on 18;
  - 44 px on touch; no layout shift added (CLS +0);
  - de, fr, es; axe 0 serious; pictures at 1280 and 390, light and dark.

**4. phonefirst (rank 4).**
- **Why:** a stranger on a phone meets the pitch first; builds start at the
  foot of the first screen, and a person's page puts a tall head before
  their work. MakerWorld's and Dribbble's phones lead with the work.
  On the iPhone today the first screen is the beta bar, the header, a
  headline, a paragraph squeezed four words to a line beside a phone
  picture, and no build; the home runs 15,421 px
  ([picture](img/appux14/home_iphone.png)).
- **Task:**
  - Signed out at 390 x 844, the hero is one band (the mark and one line),
    and two whole build cards are on the first screen.
  - A person's page folds its head to one row on a phone; their builds start
    on the first screen.
  - 1280 keeps the hero as it is, unless the lead's look asks.
- **Bars:**
  - 2 whole build cards in the first 390 x 844 screen of the home signed
    out and of `/u/brickmanbill`;
  - LCP 2.5 s or less and CLS 0.05 or less on the mid phone profile, beside
    `pre261` at the same moment;
  - `homefeed_check`, `landing_check` and `profile_flow` 0 FAIL;
  - pictures at 390 and 1280, light and dark, and de once.

**5. firstbuild (rank 5).**
- **Why:** a newcomer meets a plate and a bin. Tinkercad starts people with
  guided lessons inside the editor, outlines showing where each shape goes;
  no LEGO tool guides a first build. firstvisit gives one welcome with three
  ways in; none of them teaches building.
- **Task:**
  - A fourth way in on the welcome, "Build your first model": six bricks
    (a small house or car), each shown as a ghost where it goes, one line of
    words at a time, the part already in hand.
  - It teaches place, turn, colour and undo by doing them, never by a page
    of words.
  - Skipped in one tap, and never offered again once done or skipped.
  - At the end it is a normal model, saved and shareable.
  - Simple and Full alike, finger and mouse.
- **Bars:**
  - a scripted newcomer (a probe by finger at 390 and by mouse at 1280, and
    a browser flow) finishes in 90 s or less, 8 of 10 runs;
  - no step needs a key or a menu;
  - skipped in 1 tap; not shown again after a reload;
  - de, fr, es; pictures at 390 and 1280.

**6. turnplace (rank 6).** Round thirteen's block 11, carried as written,
with a review.

**7. stablesay (rank 7).** Round thirteen's block 13, carried, its sets
raised from 10 to 50.

**8. bigframes (rank 8).** Round thirteen's block 9, carried, with the put's
frame added: the frame that puts a part down took 59 to 94 ms of app work in
the browser on the car (round 13), so add "the put's frame 16 ms or less of
app work on the car at 1280 in the browser, same-moment pairs". liftframe3
(in `pre261` since wave 48) already cut pick, lift and put-back on big
models by a third to a fifth; bigframes measures from there.

**9. cmdparts (rank 9).**
- **Why:** Find a command (Ctrl+/) finds every command, but a part means
  going to the bin and a colour to the palette. Figma's Actions box finds
  commands, plugins and assets in one place. The part search behind the bin
  already reads "1x2 brick red" and misspellings.
- **Task:**
  - The same box finds parts and colours as well as commands: "red 1x2
    brick", "2x4 plate blue", "3001", "slope 45".
  - Enter puts the part in hand, in the colour named; "paint blue" paints
    the selection through the existing Paint command, one undo.
  - Parts and commands in one list, the best first, each row saying what
    Enter will do.
  - On touch, the same under More's Find.
- **Bars:**
  - the 63 `search_rank` queries plus 30 colour and verb phrases right on
    the first row, 95%;
  - 50 ms a key at 1280 in the browser;
  - `command_palette` probes 0 FAIL; de, fr, es;
  - a review of the paint path.

**10. phonesheets (rank 10).** Round thirteen's block 12, carried, plus
from fullwalk: "a tap on a swatch paints the selection" (Red painted in one
tap at 390), and a review.

**11. slidefit (rank 11).**
- **Why:** a part aimed where it does not fit goes red and stays there. LDD
  never let parts overlap but never helped; Studio leaves collision off. A
  person moves the mouse about until the red goes.
- **Task:**
  - A refused aim tries the nearest places within one stud (and the next
    quarter turn) and shows the ghost there, with a faint line from where
    the pointer is.
  - The status bar names what blocks the first place ("the 1 x 2 below").
  - A click puts the part where the ghost is; nothing moves that was placed.
- **Bars:**
  - `placing_probe`'s refused aims: 90% seat within 1 stud on their own;
  - 0 overlaps in 200 aims on 10 sets; the blocker named on each;
  - the sweep's app work 16 ms or less a frame on the car in the browser,
    same-moment pairs;
  - a refused aim leaves the model's bytes as they were;
  - a review.

**12. starterpacks (rank 12).**
- **Why:** a newcomer on the site has nobody to follow, and there is no
  page to browse builders. Bluesky's starter packs give a newcomer 150
  people in a tap; Dribbble lists designers by skill.
- **Task:**
  - `/builders`: every builder with a listed model, by theme (Castle,
    Space, Town, Technic, Trains, Vehicles), their three newest builds a
    row, Follow beside.
  - Four packs drawn from it, each with Follow all.
  - First steps and an empty Following offer them.
  - A link from the designers' rail on the home; the header link once
    headsearch has merged.
- **Bars:**
  - every builder with a listed model is on `/builders`;
  - Following is filled after 1 tap;
  - LCP 2.5 s or less on the mid phone profile;
  - `follows_flow` and `first_steps_flow` 0 FAIL under `live_db.sh`;
  - de, fr, es; pictures at 390 and 1280.

**13. clipall (rank 13).**
- **Why:** a model's link turns in its preview only once its designer has
  come back to the studio after sharing; and a model page's picture does not
  turn until the 3D loads. Sketchfab's cards play wherever they are pasted.
- **Task:**
  - The turntable clip is made at publish, in the studio, before the link
    is shown.
  - The listed models without one get one by a backfill the lead runs.
  - On a model page, a drag on the picture scrubs the clip's frames at once,
    then the 3D takes over when ready.
- **Bars:**
  - 100% of listed models have a clip of 1.5 MB or less, and their
    `og:video` answers;
  - the first turned frame within 100 ms of a drag on a mid phone;
  - `turntable_flow` and `model_page_flow` 0 FAIL.

**14. fitghosts (rank 14).**
- **Why:** to put a tyre on a rim, a person selects the rim, opens Fits,
  finds the tyre, takes it and aims it. Studio and Bricksmith list related
  parts; no tool shows them where they go.
- **Task:**
  - With one part selected, the three best fits for its free joints are
    drawn as faint ghosts on those joints, in the part's own colour family.
  - A click or tap on a ghost puts that part there; Esc or any other click
    hides them.
  - Off by a setting; quiet while a part is in hand.
- **Bars:**
  - a tyre onto its rim in 1 click; a 1 x 2 onto a stud in 1;
  - on 40 real-set pairs, the true next part among the 3 ghosts in 70%;
  - frame app work 16 ms or less while ghosts show, on 75969-1;
  - a review.

**15. talklikes (rank 15).**
- **Why:** Talk has boards, pages, answers and quotes, but no way to say
  "good post" without writing one. Discourse puts a heart on every post.
- **Task:**
  - A ♥ on every post and reply; its count shown from 1, never 0; the
    writer told (grouped with their other notices); Top weighs likes.
  - Talk's rows lose their zeros ("0 replies" today) as feedcards' cards
    did, and every row's controls reach 44 points on touch (WebKit counted
    7 under it at 390).
- **Bars:**
  - 1 tap; the heart answers within 100 ms (INP);
  - 0 zero counts on `/talk` and a thread; 0 controls under 44 points at
    390 in WebKit;
  - the writer's notice within 30 s;
  - `talk_flow` and `talk2_flow` 0 FAIL under `live_db.sh`;
  - the SQL dry-run clean.

**16. voicesteps (rank 16).**
- **Why:** a person building from steps has bricks in both hands. Build
  along reads each step aloud; nothing listens back.
- **Task:**
  - In Build along, a microphone button; once on, "next", "back", "again"
    and "which part" act, in en, de, fr and es.
  - In the browser by its speech recognition; off until pressed; a word on
    the screen for each heard.
- **Bars:**
  - 50 spoken commands (recorded, played into the page) acted on within 1 s,
    95%;
  - nothing heard while off;
  - `follower_probe` 0 FAIL.

**17. mcpreach6 (rank 17).** APP_UX12's unit, carried. Its first act is
the connector walk that has not run for three rounds
(`bench/results/uxplan14-2026-12-06/run_mcp2.sh`, under `live_db.sh`,
between trains), before it changes anything; its findings join the bar.
Its bar as APP_UX12 wrote
it: 20 accessory words each give the named part or a refusal naming the 3
nearest; a tile asked for on a vertical face lies on it at the first call;
the tab's words follow the model's name within 1 s; "run slowly" on a PF
motor in one call; a cable with no end names the 3 nearest parts that take
it; `replace_parts` with no room names what is in the way; plus this
round's three tasks with 0 stalls and every guess it named answered.

**18. reel (rank 18).**
- **Why:** builders share on Instagram, TikTok and YouTube Shorts, which
  want an upright MP4. Ours makes GIFs, and MP4 only on the desktop.
- **Task:** one press, "Make a reel": a 15 s upright video of the model
  turning and building up, made in the browser by its own video encoder,
  and on the desktop the same.
- **Bars:**
  - a 15 s 1080 x 1920 MP4 of the car within 60 s in the browser at 1280;
  - it plays in WebKit as an iPhone and in iOS Photos (by file);
  - the desktop's the same, by `gpu`.

**19. onlythese (rank 19).** Round thirteen's block 14, carried. It is no
longer past parity: BrickBuilder AI's README says "Pip can build from the
full parts catalog or from your own parts inventory". The bar's checks (every
part by number, colour and count) are what would put ours ahead.

**20. cloudsync (rank 20).**
- **Why:** the phone opens on the last Save, not the last edit; Recent,
  Favourites and palettes stay on the device they were made on. Google Docs
  and Figma keep every change with the account.
- **Task:**
  - A model's autosave kept with the account as it is made (debounced),
    and a return on any device opens where the person stopped.
  - Recent, Favourites and palettes kept with the account.
  - Two devices editing one model at once: the second is told, never
    silently written over.
- **Bars:**
  - device B shows A's last edit within 10 s, with no Save pressed;
  - a star set on the desktop shows on the phone within 5 s;
  - 0 bytes lost in the review's attacks (kill mid-upload, two devices,
    offline then online);
  - a review.

## The top ten

1. **startcut:** the compile on every visit halved; a return visit on a
   phone usable in 12 s on this box; the Continue tile true.
2. **pagesteps:** any model's or set's steps on its own page, step 1 in
   1.5 s on a mid phone, no studio.
3. **headsearch:** one search in every page's header, rows in 150 ms.
4. **phonefirst:** two whole builds on a stranger's first phone screen;
   LCP 2.5 s.
5. **firstbuild:** a newcomer guided through six bricks in 90 s, 8 runs of
   10.
6. **turnplace:** R never leaves a part in hand (three rounds carried).
7. **stablesay:** an official set's first verdict is its true one, 50 of 50.
8. **bigframes:** the put's frame 16 ms; Select all on Orthanc 100 ms or
   less; an orbit's worst halved.
9. **cmdparts:** "red 1x2 brick" and Enter puts it in hand; 95% right first.
10. **phonesheets:** twelve named colours, a tap paints; the model half in
    view; the sheet's drag puts the part.

## Open questions, named

1. **startcut is the sixth try at the web start** (webstart2 to webstart16,
   lazystart). Can a compiled script outlive the page in Godot's web build
   at all? Its first hour answers that, or it is NO-GO with numbers; then
   pagesteps carries the phone's follower, who needs no studio.
2. **pagesteps and the studio's own steps:** two places to follow steps.
   The plan says the page is for following and the studio for building or
   changing; "Build it in the studio" from any step joins them.
3. **Tumbly's camera check** is a staged demo marked "Sample data". Steps
   against the phone builders stays level until it works in the app.
4. **BrickBuilder AI's "from your own parts inventory"** is a README line;
   whether it checks counts is not shown. onlythese's bar (every part by
   number, colour and count) is what would decide the cell.
5. **The gallery's front row is one maker's.** Ten BrickManBill builds fill
   Top; the site looks run by one person. More makers is a community
   question, not a unit; starterpacks and the challenges help, and the
   lead's showcase slot could feature other people's builds as they come.
6. **Comparisons with the best sites** need a browser they let in.
   Printables, Rebrickable and MakerWorld refuse the box's; Reddit too.
   Sketchfab and Bluesky answer. A unit that must stand beside Printables
   (phonefirst's look) should picture it from a person's browser, or judge
   by round thirteen's pictures.

## Sources

- The scorecard's sources are listed under it in
  [COMPETITIVE.md](COMPETITIVE.md), with copies in
  `bench/results/uxplan14-2026-12-06/sources/` (`sources.txt`: each file,
  its URL, the time read, its status, and notes on what changed against
  round thirteen's copy).
- Each feature's best product and its page: the round's scratch notes
  `research/sources_S_P_V.txt`, `research2/rows.txt` and
  `research3/W_lines.txt` (copied to
  `bench/results/uxplan14-2026-12-06/research/`), and the source tags in
  COMPETITIVE.md.
- The feature list: `bench/results/uxplan14-2026-12-06/features_list.txt`,
  grouped from `.claude/skills/verify/features/*.md`.
- This round's runs are in `bench/results/uxplan14-2026-12-06/`:
  - `site/` (`perf/medians.json`, `perf/costs.txt`, `perf/runs.jsonl`;
    `shots/` and `shots_webkit/` with `site.json`; `static_m376/` and
    `static_m380/` by curl; `others/`, the best sites, mostly refused);
  - `studio/` (`chain.txt`, `simple_390/`, `simple_1280/`,
    `desktop_frames.json`);
  - `web/` (`webkit.log`, `tablet.log` and their pictures), `mcp/`
    (`run.log`, `run/`), `perf/` (`steps.sh`, `load_*`, `acts/`);
  - the scripts: `launch.sh`, `run_web.sh`, `run_mcp.sh`, `run_studio.sh`,
    `perf/run_all.sh`, `site/run.sh`, `site/perf14b.mjs`, `walk.mjs`,
    `connector_walk.mjs`.
- Round thirteen's runs on the same build (rel-m376): 
  `bench/results/uxplan13-2026-12-05/` (its walks at 1280 and 390, its
  studio start and frames).
- The lead's record: `bench/results/lead-2026-11-05/queue.md`.
