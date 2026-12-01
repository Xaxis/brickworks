# Slow devices

On a weak device a frame of Brickworks takes 0.3 to 3 s. Chromium drawing in
software (SwiftShader) is what the release checks use for one. The app's own
work in such a frame is a few milliseconds. So the lever is what a frame
draws.

`FrameBudget` (`src/render/frame_budget.gd`) times the frames the app draws.
Where they are slow, it draws less. Where they are quick, it changes nothing
and writes nothing to the renderer. There are no new controls.

## How the app decides

- It times each drawn frame that follows a drawn frame: the time from the
  end of one drawing to the end of the next, less that frame's own work
  (from process_frame to frame_pre_draw).
- Two seconds after the window is up, it draws frames on purpose until ten
  are timed (a write of what the renderer already has wakes a frame). It
  skips two warm frames, then keeps timing every frame it draws anyway.
- It judges by the second fastest of the last six frames, so a quick
  device's rare long frames (a shader compiled, a model read in) never
  count. Over SLOW_MS (50 ms), it cuts the next rung. At 4x over it cuts
  two, at 16x three. Then, while a rung is left, it looks again: after
  the last a look could cut nothing.
- **In a browser each frame waits for the drawing.** A browser hands each
  frame to its GPU process and goes on; the frame is drawn there later. In
  software, a dozen frames were handed over at the display's 17 ms each
  while SwiftShader took 0.3 to 3 s to draw each one. So on the web each
  frame of a look has a fence after it (`GpuFence`), and is timed from when
  the card had done the frame before it (or from its own start, if later)
  to when its fence is seen passed, less its own work; frames seen done
  together share the time. The look draws its next frame only while fewer
  than two of its frames are still to be drawn (`IN_FLIGHT`), skips no
  warm frames, and when three in a row are each over 200 ms (`SOON`,
  `FAR_MS`) judges at once by the second fastest of them; under that it
  judges by six, as on the desktop (Judged a frame at a time, below). A
  hold (`GpuFence`, while the parts bin reads its pictures back) cannot
  make a frame timed by its own fence read slow or quick. On the desktop
  there is no fence.
- It only lowers the look, never raises it within a session. Probes leave it
  off unless they call `watch()`, as IdleDraw does. It is also off when
  headless.
- The ladder, in order (why, below): ssao (Forward+ only), dense (the 3D at
  one pixel to the point on a screen over 1.25x), msaa (edges one sample
  deep), scale (the 3D at half a pixel to the point), shadow (the sun casts
  none, lit at `BrickWorld.light_energy(…, false)`), glow.

## Two things that made the first numbers wrong

**The 26 -> 719 ms jump was the page, not the cut.** The first round timed
frames by when the page handed them over. On rel-m87, with nothing cut and
no FrameBudget, the first turn of the view in the empty editor read 37 to
49 ms a frame and the next ones 270 to 700 ms. One look on this branch drew
four frames at 12 to 25 ms and then six at 382 to 864 ms, nothing changed in
between. Timed instead up to a WebGL fence after each turn (the page puts
one in and waits until the GPU process has passed it), the page's gaps were
17 to 33 ms in every turn while each frame took 336 to 1,903 ms to draw, and
SwiftShader finished a turn 4 to 27 s after the page had moved on. "none"
was measured first, while the GPU process still had room, and "msaa" second,
paying for its own frames and for none's. Measured with fences and "none"
between cuts, msaa off costs 0.6 to 0.8 of the "none" either side, not 27
times more.

**look_cost hung because a look counted frames drawn, not frames timed.**
Only a frame drawn right after a drawn frame is timed, and `GpuFence` holds
the drawing while the parts bin's pictures are read back. Recorded frame by
frame (`window.lookFrames` with each engine frame's WebGL calls), one look
of ten drew only four frames in 4.6 s, each apart from the last; the hung
run's look ended with `timed: [23, 31.2]`, and the check waited for a third
that nothing would draw. Now a look counts the frames it timed, and ends
after drawing three times as many as it meant to. The check waits for the
look to end, not for a count.

Also found and fixed in the check: a turn that ended 10 px below where it
began tilted the view over the model in a run's 17 turns, and "none" fell
from 1,004 to 126 ms a frame at a steady load. Each turn now presses at the
middle and comes back to it. And each cut is drawn once before any is
measured: the first frames with a look SwiftShader has not drawn before
build its programs.

## What each rung buys

Measured with `tools/web/look_cost.mjs --mode=cuts` on local exports of
this branch (before the order and the fence below; each cut is pinned, so
its cost does not depend on them) and of rel-m87, in Chromium on
SwiftShader, at the laptop size (1280 x 800 at 1x) and the phone size (390
x 844 at 3x), in the empty editor, the editor with 6392-1 (500 parts) and
8808-1 in the shared viewer. Three chains ran side by side, one heavy slot
each, each A B A B: rel-m87, this branch, rel-m87, this branch. Load 20 to
73 on 24 cores; a release was shipping and other agents were running.

Each cut's frame against the "none" just before and after it in the same
page, round 1 / round 2 (1.00 is no saving, 0.50 halves a frame):

| cut | laptop empty | laptop model | laptop share | phone empty | phone model | phone share | mean |
|---|---|---|---|---|---|---|---|
| dense | - | - | - | 0.38 / 0.37 | 0.75 / 0.79 | 0.50 / 0.53 | 0.56 |
| msaa | 0.74 / 0.73 | 0.47 / 0.45 | 0.73 / 0.69 | 0.79 / 0.78 | 0.57 / 0.56 | 0.72 / 0.60 | 0.65 |
| scale | 0.58 / 0.60 | 0.91 / 0.93 | 0.60 / 0.59 | 0.31 / 0.30 | 0.73 / 0.73 | 0.39 / 0.46 | 0.59 |
| shadow | 0.85 / 0.78 | 0.77 / 0.94 | 0.75 / 0.75 | 0.70 / 0.91 | 0.85 / 0.84 | 0.80 / 0.97 | 0.83 |
| glow | 1.06 / 0.94 | 0.80 / 0.94 | 0.89 / 0.95 | 0.77 / 0.95 | 1.09 / 0.91 | 0.97 / 0.98 | 0.94 |
| shadow_soft | 0.83 / 0.89 | 0.86 / 0.89 | 0.89 / 0.91 | 0.93 / 0.94 | 1.15 / 0.81 | 0.79 / 0.89 | 0.90 |
| shadow_size | 0.93 / 1.01 | 0.96 / 0.99 | 1.00 / 0.89 | 1.09 / 1.00 | 0.89 / 1.08 | 0.97 / 1.10 | 0.99 |
| ui | 1.05 / 0.95 | 0.84 / 1.02 | 0.99 / 1.09 | 1.01 / 0.94 | 1.08 / 1.01 | 0.98 / 0.68 | 0.97 |
| ladder | 0.23 / 0.22 | 0.28 / 0.27 | 0.27 / 0.26 | 0.17 / 0.16 | 0.24 / 0.24 | 0.15 / 0.13 | 0.22 |

"ladder" is every rung at once (dense, msaa, scale, shadow, glow and, in
these runs, the two dropped below); "ui" is the interface not drawn, to see
what it costs: nothing measurable. With every rung cut a frame still took
167 to 513 ms: SwiftShader on this box is over the budget whatever is cut,
so the app ends there with every rung down.

The look as it is, a frame (median of six turns, each up to its fence; the
first turn of each page is a warm-up and not counted):

| size, scene | base r1 | branch r1 | base r2 | branch r2 |
|---|---|---|---|---|
| laptop empty | 636 ms (load 20-28) | 1065 ms (load 42-48) | 1023 ms (load 42-47) | 1005 ms (load 43-50) |
| laptop model | 1137 ms (load 35-40) | 1810 ms (load 47-69) | 1825 ms (load 59-63) | 1253 ms (load 32-48) |
| laptop share | 1127 ms (load 41-43) | 1033 ms (load 44-50) | 1194 ms (load 49-56) | 800 ms (load 30-43) |
| phone empty | 1865 ms (load 40-46) | 2056 ms (load 47-69) | 1828 ms (load 46-54) | 1432 ms (load 31-48) |
| phone model | - | 1881 ms (load 42-56) | 2514 ms (load 56-62) | 1857 ms (load 42-49) |
| phone share | 1818 ms (load 43-47) | 1864 ms (load 43-62) | 1787 ms (load 43-47) | 1278 ms (load 28-43) |

At the same load the branch's "none" is rel-m87's: laptop empty 1,023 ms
(base, load 42-47) against 1,065 and 1,005 (branch, 42-50); phone share
1,818 and 1,787 (base, 43-47) against 1,864 (branch, 43-62). The base's own
rounds moved with the load (laptop empty 636 ms at 20-28, 1,023 at 42-47),
which is why a cut is read against its neighbours and not against another
run. dense, msaa, scale and everything cut agree within 0.05 between the
rounds in every cell but the phone viewer's (msaa 0.72 / 0.60, scale 0.39 /
0.46), and are trusted; shadow and glow moved by up to 0.2 between rounds
and are said as "about". rel-m87's first phone run with the model never
finished copying the set in (900 s), so that cell has one base round.

## The ladder's order

dense, msaa, scale, shadow, glow; ssao before them on Forward+.

- dense (0.56 on average, 0.37 to 0.79) and scale (0.59) buy the most: in
  software a frame costs its pixels.
- msaa (0.65) goes before scale. On the laptop it bought more (0.64 against
  0.70 on average, and 0.46 against 0.92 with the model in), and edges
  drawn one sample deep are seen far less than the whole view at half.
- shadow, about 0.83: the sun casts none, and is lit up to match.
- glow, about 0.94: next to nothing in software, last.
- ssao is not measured (the web has none) and stays first on Forward+,
  where a desktop on a weak card would have it.

A device a little over the budget loses one rung, the one that buys the
most; one far over loses two or three at once (4x, 16x); SwiftShader at
0.4 to 2 s a frame loses them all within a few looks.

## The two global shadow rungs: dropped

shadow_soft (the sun's shadow filtered from one sample) and shadow_size (its
atlas at half across) were set through
`RenderingServer.directional_soft_shadow_filter_set_quality` and
`directional_shadow_atlas_set_size`, which are global: every directional
light in every viewport, the photo-real render's sky light among them. They
are dropped, not guarded. Measured, shadow_soft bought about 0.90 and
shadow_size 0.99 (the atlas at half across bought nothing), while "shadow"
bought 0.83 and takes the sun's shadow from the main view only. Guarding
them would have meant lifting both for every render and proving the render
unchanged, for rungs that buy nothing "shadow" (the sun's own
`shadow_enabled`, which the render's lights do not share) does not.

## A capable device looks the same

`tools/probe.sh look_probe -- --shots=DIR` on the RX 6700 XT, on this branch
and on rel-m87, three views of the house, compared with `cmp`:

- Forward+ (Vulkan on the card): view_0, view_1 and view_2 identical. The
  probe's first look timed frames at 8 to 12 ms, judged them quick and cut
  nothing; the window was still four samples deep at full scale, with glow
  and the sun's shadow.
- Compatibility, through Mesa's zink (OpenGL ES on the card's Vulkan; the
  env is in look_probe's header): identical, all three. Under Xvfb without
  zink, Compatibility drew on llvmpipe, in software, where FrameBudget
  rightly lowers the look, so that run cannot prove a capable device.
- One run differed, in view_0 only, in 4,750 pixels, all in the status
  line (rows 783 to 796): "opened House — 71 bricks" against the Select
  hint. The bar shows a message for 4 s and that run's first look ended
  sooner. The probe now waits 5 s after opening before its pictures, and
  base and branch were run again with it.
- Forward+ pictures of rel-m86 and rel-m87 taken two hours apart were
  identical too: the pictures are steady from run to run.

For the first look timed from its last hold (2026-10-19), this branch
against main (7299b56d), the same way: view_0, view_1 and view_2 identical
on Forward+ and on Compatibility through zink. The probe now also stops
the drawing for three frames inside a look and lets it go, as GpuFence
does on the web: with too few frames after the hold to judge, the look is
taken again (the check fails with the second look turned off), and on the
card it cuts nothing.

The probe's "every frame timed is quick" check failed once on
Compatibility (two of six first-look frames at 48 and 75 ms, the rest 17 to
27) while the app, judging by the second fastest, rightly cut nothing. It
now checks the judgment the app makes, and says the worst frame.

## While a finger moves (phonespeed, 2026-11-30)

The ladder judges a device once and keeps what it cut. A phone whose
frames take 20 to 50 ms is never cut, so it shades every pixel of a 3x
screen, four samples deep, for every frame of a turn: 2.25 times the
pixels of 2x, while the eye follows the motion and not the pixels.

So, apart from the ladder, while a finger moves the view (one turning, two
turning or pinching) or carries a part, on a screen of more than 2 device
pixels to the point, the 3D is drawn at 2 pixels to the point
(`FrameBudget.lighten`, `MOVING_PER_POINT`). It is whole again 300 ms after
the finger stops (`MOVING_REST_MS`), so a second turn straight after the
first does not make the 3D's targets twice. The interface keeps every
pixel, because only the 3D is scaled. A finger that is only down, as a
tap's is, changes nothing, so a tap's outline is drawn at full size. A
desktop, a 2x iPad and anything a cut already holds at or under 2x draw
exactly as before. Main asks for this every frame from `_finger_moving()`.
The page's `brickworksState.look` says `moving`, `scale` and `lightened` (how
many times it has engaged), and `window.brickworksLookAsk = {lighten:
false}` turns it off. That lets `tools/web/phonespeed_flow.mjs --whole=a`
time one build both ways at the same moment.

One more thing stood between a touch and its answer, on any device:

- **Telling the page.** `Main._tell_page` writes `brickworksState`,
  `Controls`, `Share`, `Account` and `Claude` through `JavaScriptBridge.eval`
  whenever something changed, and a touch always changes something. That is
  10 to 35 ms of the main thread on a phone, and it ran inside the frame that
  drew the touch's answer. Now, in a frame where `Wake` heard input
  (`Wake.take_heard()`), Main asks `setTimeout(0)` to tell the page
  (`_tell_after_frame`), which runs after the browser has the frame. While
  the finger keeps moving it tells at most every `TELL_MOVING_MS`, as before.
  Frames with no input tell at once, as before, so a check that waits on the
  page state sees the same values a frame later at most.

Not done: the first tap's outline. `SelectionOutline` draws through three
targets of its own, and their shaders compile in the frame that answers the
first tap on a part: 580 to 640 ms of WebGL on an iPhone-sized WebKit.
Drawing it once, hidden, at 64 x 64 as the studio opened cut the
compiles in that tap's window at 390 (48-56 to 18). But it ran just as the
page heard the studio was working, which is when a person taps. At 430 and
on an iPad it landed inside the first tap and made it slower (1.2-1.3 s
to 2.2-2.3 s, and once 8.6 s). It was taken out
(bench/results/phonespeed-2026-11-30/FINDINGS.txt, OPEN 3).

## A person's acts, before and after

`look_cost.mjs --mode=acts --gate` on local exports of rel-m87 and this
branch's final build, A B A B, each act timed up to a fence after it: a turn
of the view, a part dragged (and undone), a 2 x 4 brick in hand swept over
the model, and in the viewer Play's steering wheel turned. A frame, by the
fence:

| size, scene, act | base r1 | branch r1 | base r2 | branch r2 |
|---|---|---|---|---|
| laptop empty, orbit | 908 ms (load 38) | 512 ms (load 26) | 668 ms (load 26) | 370 ms (load 21) |
| laptop empty, drag | 887 ms (load 38) | 175 ms (load 26) | 644 ms (load 26) | 187 ms (load 21) |
| laptop empty, place | 669 ms (load 38) | 153 ms (load 26) | 693 ms (load 26) | 187 ms (load 21) |
| laptop model, orbit | 1043 ms (load 35) | 274 ms (load 30) | 883 ms (load 27) | 151 ms (load 19) |
| laptop model, drag | 1007 ms (load 35) | 253 ms (load 30) | 840 ms (load 27) | 150 ms (load 19) |
| laptop model, place | 1021 ms (load 35) | 208 ms (load 30) | 881 ms (load 27) | 154 ms (load 19) |
| laptop share, play_drag | 768 ms (load 43) | 191 ms (load 27) | 483 ms (load 22) | 120 ms (load 18) |
| phone empty, orbit | 1636 ms (load 36) | 327 ms (load 29) | 862 ms (load 22) | 256 ms (load 19) |
| phone empty, drag | 1024 ms (load 36) | 187 ms (load 29) | 659 ms (load 22) | 115 ms (load 19) |
| phone empty, place | 1190 ms (load 36) | 262 ms (load 29) | 771 ms (load 22) | 151 ms (load 19) |
| phone model, orbit | 1228 ms (load 32) | 259 ms (load 27) | 920 ms (load 19) | 156 ms (load 21) |
| phone model, drag | 944 ms (load 32) | 139 ms (load 27) | 632 ms (load 19) | 162 ms (load 21) |
| phone model, place | 1216 ms (load 32) | 203 ms (load 27) | 744 ms (load 19) | 334 ms (load 21) |
| phone share, play_drag | 1430 ms (load 29) | 214 ms (load 26) | 879 ms (load 19) | 212 ms (load 24) |

The gate, "drawn in software, the app chose a lighter look by the end of
the acts": this branch 6 of 6 in both rounds; rel-m87 0 of 6 in both, as a
build without FrameBudget must. With the look lowered a frame took 0.15
to 0.30 of rel-m87's in the same round (round 2 ran at much the same load
on both, 18 to 27), but for the empty editor's first turn (0.55) and one
phone place (0.45): 115 to 512 ms against 483 to 1,636. In
the model and the viewer every rung was already cut by the time the page
had loaded (the judgments at 10 to 32 s); in the empty editor at the end of
the first turn, so that turn is the dearest of the branch's (370 and 512 ms
on the laptop).

## The editor's first look

The editor's first look was drawn while the parts bin read its pictures
back, so no fence judged it and the app cut during the first turn of the
view instead. Recorded second by second on main (7299b56d), laptop size:
the look's frames came at 6.0, 7.6 and 8.4 s with the drawing held 1.6 and
0.6 s between them; its six timed frames, handed over at 17 to 24 ms, said
quick; and nothing was cut in the 100 s the page was then left alone.

Then, until 2026-10-20, the look was timed to its fence from its last
frame after a hold (the nine frames after 8.4 s there), and cut by that.
Measured with
`look_cost.mjs --mode=acts --scenes=empty`, main and this branch in turn,
A B A B, in Chromium on SwiftShader. `--from=30` begins both builds' acts
30 s after the engine started, so both are turned at the same moment. A
frame by the fence, and the cuts in force when the act began:

| size, act | main r1 | branch r1 | main r2 | branch r2 |
|---|---|---|---|---|
| laptop, first turn | 1,866 ms, none (load 17-49) | 158 ms, all four (load 20-30) | 379 ms, none (load 17-20) | 202 ms, all four (load 9-12) |
| laptop, drag | 206 ms | 163 ms | 126 ms | 162 ms |
| laptop, place | 205 ms | 158 ms | 131 ms | 142 ms |
| phone, first turn | 275 ms, three of five | 211 ms, all five | 244 ms, three of five | 140 ms, all five |
| phone, drag | 130 ms | 203 ms | 151 ms | 158 ms |
| phone, place | 165 ms | 228 ms | 187 ms | 332 ms |

The branch's first turn is at the cost of the acts after it: every rung
was cut before it, at 14.5 and 14.9 s on the laptop and 21.9 and 21.6 s on
the phone, with nobody touching the page. Main cut nothing on the laptop
until the turn (every rung at 49.9 and 40.4 s, during it); main r1's turn
ran while the box's load went from 17 to 49. On the phone main's first look
is not always held apart (the bin's first hold there came after it), so
main had cut three rungs by its fence (at 26.5 and 17.7 s) and the rest
during the turn.

By default the acts begin once the page is quiet, 10 to 17 s after it
began loading on either build. Turned that early, the laptop's first turn
was 265 and 270 ms on the branch against 505 and 526 on main (loads 12 to
26, the branch's cuts landing 1 to 2 s into the turn), and the phone's 352
and 262 against 287 and 348: the phone's first look is judged by its fence
15 to 19 s in, whichever build, as its eight frames take SwiftShader 1.3 s
each (Next, below).

Tried first, as Next 1 said: a look held apart taken again a second after
the bin's last read. Its first cuts came at 15.4 to 19.7 s on the laptop,
against 11.1 to 13.6 s on this branch and 15.9 to 26.8 s on main (during
the turn), three runs of each interleaved: the second look drew twelve
more frames at full cost, and its fence waited behind the first look's
frames too. Its first turns read better by default (505, 181 and 193 ms,
against 486, 265 and 457 here and 652, 649 and 485 on main) only because
those twelve frames kept the page from going quiet, so its acts began
later, after its cuts. It stayed for a look with too few frames after its
last hold to judge, until each frame was timed by its own fence (below).

## Judged a frame at a time

A look handed its frames over at the page's pace, a dozen queued in the
GPU process, and its one fence waited for all of them. Recorded every
quarter second on main (3b813832, m105), the phone at 390 x 844 at 3x with
its CPU slowed four times, in Chromium on SwiftShader: the first look began
at 20.4 s (the engine took 20 s to start on the slowed CPU), its frames
went over within half a second at 11 to 21 ms each and said quick, and its
fence passed at 28.6 s, 8.1 s later: 972 ms a frame, three rungs cut.
The bin's first read-back waited behind them, holding the drawing 4.7 s.

Now each frame of a look has its own fence, the next is drawn only while
at most one is still to be drawn, and three over 200 ms are judged at once
(How the app decides, above). The same recording on this branch: the look
began at 21.1 s, its frames were timed at 2,436 ms (it waited for what the
page had queued while loading), 739 and 847, and three rungs were cut at
24.5 s, 3.4 s after the look began; one more at 27.5 and the last at 28.6
s, against 28.6 and 30.4 on main.

`look_cost.mjs --mode=acts --gate --scenes=empty --throttle=4` (the
phone's CPU slowed four times, the laptop's not), local exports of main
(3b813832) and this branch, interleaved main, branch, branch, main, one
heavy slot each. When the cuts landed, by the engine's clock, and the
first turn of the view, begun as soon as the page was quiet: a frame by
the fence, and the cuts in force when it began.

| | main r1 | branch r1 | branch r2 | main r2 |
|---|---|---|---|---|
| phone, first cut | 28.5 s, three | 24.3 s, three | 24.0 s, three | 28.8 s, three |
| phone, every rung | 33.0 s | 31.5 s | 30.1 s | 34.0 s |
| phone, first turn | 187 ms at 28.9 s, three cut | 178 ms at 25.9 s, three | 169 ms at 25.7 s, three | 187 ms at 28.4 s, none |
| laptop, first cut | 10.7 s, two | 7.8 s, two | 7.8 s, two | 10.4 s, two |
| laptop, every rung | 13.2 s | 12.1 s | 12.1 s | 13.1 s |
| laptop, first turn | 167 ms at 10.5 s, none | 170 ms at 7.4 s, none | 160 ms at 8.0 s, two | 161 ms at 10.4 s, none |
| load (uptime, before / after) | 2.8 / 10.5 | 10.5 / 10.4 | 10.4 / 10.4 | 10.4 / 11.6 |

The first cut lands 4.2 to 4.8 s sooner on the phone and 2.6 to 2.9 s on
the laptop; every rung 1.5 to 3.9 s and 1.0 to 1.1 s sooner. The page is
quiet about 3 s sooner, so the first turn comes 3 s sooner and costs no
more: 169 and 178 ms against 187 on the phone, 160 and 170 against 161 and
167 on the laptop. Turned with `--from` (26 s on the phone, 9 on the
laptop, once each): the phone's first turn 124 ms at 26.8 s with four rungs
cut, against main's 158 at 29.0 s with three; the laptop's 136 ms at 9.2
s with two, against 168 at 10.8 s with none. Main's turns there came later
than asked: its page was quiet only then. The acts after, with every rung
cut on both, cost the same: drags 101 to 109 ms a frame, the brick swept
142 to 144 on the phone and 105 to 113 on the laptop.

Two things this build got wrong first, each found in these runs:

- Fences seen passed in the same page frame were timed one by one, the
  second at nothing. A phone turned while a look was open, its frames
  queued at the page's pace, was judged at 82 ms a frame while each took
  200, and cut one rung where it wanted two. They share their time now.
- Judged at once by the fastest of the three, the phone's first look read
  585 to 606 ms and cut two rungs; by the second fastest, as six are,
  862 to 878 and three, and every rung was cut by 30.1 to 31.5 s instead
  of 33.1 (main 31.5 to 34.0 in four runs).

Checked on this branch's final export, load 2.7 to 12 on 24 cores:
`look_cost.mjs --mode=acts --gate` on every page, 6 of 6 (every rung cut
by 11.0 to 20.5 s; the phone's CPU not slowed there). `idle_check.mjs`
settled 12 s after the view showed, then drew 0 of 901 engine frames in
15 s standing still; a wheel notch, the - key and the ghost of 3001 in
hand were each drawn and quiet again. `outline_check.mjs` over Orthanc: 0
frames of the window in 5 s with the wizard outlined, none off screen, at
1x and 2x (292 and 1,220 yellow pixels round him). The frames gate on
75969-1 passed: the orbit's own work 17.5 ms at the 95th percentile
(median 12.5), select all 34.2 ms (922 selected), Next at most 10 ms.
`look_probe` on the RX 6700 XT, on Forward+ and on Compatibility through
zink: view_0, view_1 and view_2 byte for byte as main's; the first look
timed 6.1 to 6.7 ms and cut nothing. Its fourth check, a look held apart
taken again, went with the look held apart; it now gives the app's own
budget fences of a card of its own (`FrameBudget.fence_by`): a quick card,
the drawing stopped for three frames inside the look, judged quick (1.8
and 6.6 ms) and cut nothing; a card at 400 ms a frame was judged after
three frames, 1,214 and 1,215 ms after the look began, never more than two
frames behind, two rungs cut.

## Standing still: Render's set made ready

What drew a frame of the window as each hold ended, standing still over
Orthanc, was not the parts bin. Traced by GpuFence's callers on
2026-10-19 (local export of main, m101, Chromium on SwiftShader): the bin's
32 pictures went in two holds within 10 s of the model opening, a frame
each; the six holds after them, 4 to 5 s each, were Render's panel making
its set ready while nobody used the window (`RenderDialog._warm_when_idle`,
`StudioRender.warm_up`). Each step drew a set eight pixels square in a
frame of the whole window, model and all, and the hold was that frame
rasterised. FrameBudget's look, wanting frames, got one at the end of each
hold, so it was held apart until the set was ready, 40 s in.

Now the set is drawn alone: a draw forced with the window's viewport left
out, the window put back as its next frame begins
(`StudioRender._draw_alone`), and only when nothing else has changed since
the window's last frame. Each step waits until nothing else wants a frame,
the look included, so the look runs first and the set after it. One frame
of the window is still drawn, once, for the set's own nodes laid out after
they are made (`render_probe.gd -- --first-open`: 1 on Forward+ and on
Compatibility in software, 7 and 9 before).

`tools/web/outline_check.mjs` counts frames of the window apart from those
drawn off screen alone (a draw, clear or copy into the page's own picture
is the window's). Standing still with the wizard outlined, frames of the
window in 5 s, at 1x and 2x:

| build | run 1 | run 2 |
|---|---|---|
| main (m101) | 5 and 5 (load 17) | 5 and 5 (load 21) |
| this branch | 0 and 0, 4 and 5 off screen (load 10-17) | 0 and 0, 2 and 4 off screen (load 21) |

The outline round the wizard was drawn in every run (292 and 1,220 yellow
pixels, as on main), and the bin's pictures in sight with it. Against the
same exports: `idle_check.mjs` 0 of 902 frames drawn in 15 s standing
still, a wheel notch, the - key and the ghost each drawn and quiet after;
`render_open_check.mjs` the same on both builds (75 programs linked before
the press, the first open 6, its longest frame 82 ms here and 84 on main,
the second open none); the frames gate on 75969-1 passed (orbit 17.3 ms at
the 95th percentile, select all 32.3 ms, Next at most 10.2 ms).
`look_probe` on the GPU drew its three views byte for byte as main's, and
`placeholder_probe` saw every tile in sight become its picture.
`render_probe.gd -- --first-open` under Compatibility in software is over
its 100 ms on both builds at load 19 (main 109 and 107 ms, this 148 and
117), its warm-up drawing the window once here and 9 times on main.

## Standing still: the audio thread that spun a core

Until 2026-11-05 the web app took a whole core for as long as its tab was
open, model or no model, building or not (spinworker). On a laptop or a
phone that is battery, heat and a fan, and a core taken from the page.

It was the engine's audio. Brickworks makes no sound, so it runs Godot's
dummy driver (project.godot `[audio]`). That driver still mixes silence on
a thread and sleeps 4096 / mix rate seconds between mixes. On the web the
mix rate is 0 by default, meaning the browser's own, which a dummy has none
of. So the sleep was infinite. It reached `nanosleep` as 0xFFFFFFFF
microseconds, which `OS_Unix::delay_usec` turns into a negative nanosecond
count through a 32-bit `long`. `nanosleep` refused it at once, and the
thread mixed 4096 frames of silence again, without pause. Now
`audio/driver/mix_rate.web=44100`, the engine's default everywhere else,
and the thread sleeps 93 ms between mixes.

The template has no names, so each was read from its code (4.7.2's
`web_release.zip`, shipped byte for byte as `index.wasm`; wasm-dis, the
function bodies matched against the engine's source at 4.7.2-stable):
wasm $9528, the hot function in lazycompile's traces, is
`AudioDriver::audio_server_process` with `AudioServer::_driver_process`
inlined; its caller $47402 is `AudioDriverDummy::thread_func` (its fields
at 84, 88, 100 and 101 are `buffer_frames`, `mix_rate`, `active` and
`exit_thread`); $69057 is `OS_Unix::delay_usec` (a signed `rem_s` for the
nanoseconds) and $11245 is emscripten's `nanosleep`, which returns EINVAL
before it waits. The excerpts are in
`bench/results/spinworker-2026-11-05/names`. A project setting is the whole
fix; the engine's two faults (a dummy driver dividing by a mix rate of 0,
and `delay_usec` wrapping past 2^31 us on a 32-bit build) would each need
a web template built here, and the templates here are Godot's own
downloads.

Each thread of the page's renderer as the kernel counts it
(`tools/web/thread_cpu.mjs`, `/proc`), a minute standing still with the
example model open, then a minute of building (a part searched and taken,
put down three times, one dragged, a wheel notch: 3 to 13 parts a minute
put down), base (302e9eb3) and the fix in turn, base fix fix base, at load
11 to 20. % of one core, medians of two runs each:

| | desktop still | desktop building | phone still | phone building |
|---|---|---|---|---|
| the page's renderer, all threads | 106.7 → 6.8 | 114.4 → 15.2 | 107.2 → 7.2 | 111.3 → 13.2 |
| the audio mix thread | 99.8 → 0.0 | 97.9 → 0.0 | 99.8 → 0.1 | 98.0 → 0.0 |
| the page's main thread | 6.0 → 6.0 | 12.5 → 11.9 | 6.5 → 6.2 | 10.1 → 10.1 |
| WorkerThreadPool, each of 4 | 0 | 0.3-0.6 | 0 | 0.3-0.5 |
| the IP resolver, two unused engine threads | 0 | 0 | 0 | 0 |
| the browser's own 28 in the page | 0.8 | 1.7 | 0.8 | 1.7 |
| the GPU process (SwiftShader) | 0.6 | 588 → 500 | 0.6 | 372 → 441 |

Phone is 390 x 844 at 3x by a finger. The engine starts eight threads, and
those are all of them: the audio thread, WorkerThreadPool's four, the name
resolver (IP), two never given work. Parked, they wait in `Atomics.wait`
and cost nothing. The shell's pack fetcher is a JS worker of its own and
is done in the first seconds; the connector's clock worker runs only while
the tab is hidden and connected. Building, the cost is the GPU process
rasterising in software, which a real card does not pay; the page's own
threads are 13-15% of a core.

Nothing saw it. `idle_check` counted Chromium's CPU whole (renderer 107%)
and put it down to drawing in software; features/web.md even said a
worker "runs at about a core, not yet traced". A trace says every engine
worker is 100% busy, because V8's sampler counts a thread parked in
`Atomics.wait` as busy in the wasm function that waits. `idle_check` now
reads each worker's CPU from `/proc` (`tools/web/proc_cpu.mjs`) and fails
on one over 10% of a core standing still: base FAIL (99.8%), the fix ok
(0.1%), the rest of the check the same on both.

Nothing slower. `load_check --warm --pick=3001` on the same two exports,
12 cold and 12 warm loads of each, at load 17 to 65 (one A B B A set of
three each, then B A A B three times of one each, a minute apart):

| medians | base | fix |
|---|---|---|
| interactive, cold | 14.4 s | 14.3 s |
| interactive, warm | 8.25 s | 7.5 s |
| the first part in hand (3001, cold and warm) | 392 ms | 283 ms |
| the main thread's CPU before interactive, cold | 8.3 s | 8.1 s |
| all threads' CPU before interactive, cold | 25.4 s | 16.4 s |
| all threads' CPU before interactive, warm | 20.1 s | 12.0 s |

In the six pairs a minute apart the fix was usable sooner in four, cold
and warm (paired medians -3.0 s and -0.6 s); the box's load swung from 17
to 51 under them, so the gain is not claimed, only that nothing is slower.
The first set's fix arms fell at load 27 and 65 against the base's 22 and
35, and read 1.4 s later cold. The spinning thread cost 8-9 s of CPU in
every load. The first search (the bin listing 3001 first) and the longest
frame of the first drag, timed by `thread_cpu` on the way, are inside each
other's spread: search 1.9-3.1 s base and 1.2-3.0 s fix (the page is told
the app's state twice a second), the drag's longest frame 0.8-2.3 s base
and 0.9-1.2 s fix. The audio thread serves none of the together,
connector-hidden-tab or hidden_start paths, so those were not rerun.

## The frames gate

`tools/web/cad_frames.mjs --gate --arrive=300 --only=orbit,select_all,step`
on 75969-1 (925 parts), as the release runs it, on local exports of
rel-m87 and this branch's final build, two pairs (base then branch, then
branch then base), load 28 to 39: every check passed on both, both times.
The app's own work, base / branch:

| | pair 1 | pair 2 |
|---|---|---|
| orbit, 95th percentile (bar 200 ms) | 25.7 / 31.4 ms | 30.8 / 24.3 ms |
| orbit, median | 19.2 / 19.6 ms | 17.9 / 18.1 ms |
| select all, worst frame (bar 400 ms) | 56.9 / 75.7 ms | 54.8 / 52.2 ms |
| Next, worst of five (bar 200 ms) | 17.5 / 14.4 ms | 19.4 / 28.0 ms |

The pairs disagree on which is slower, by as much each way: no change in
the app's own work that this can see.

With the first look timed from its last hold (2026-10-19), the same run on
this branch's build, load 38 to 51: every check passed. Orbit 35.5 ms at
the 95th percentile (median 22), select all 68.8 ms (922 selected), Next
11.7 to 25.6 ms. `tools/web/idle_check.mjs` against the same local server:
settled 27 s after the view showed, then 0 frames drawn in 15 s standing
still (902 engine frames), and a wheel notch, the - key and the ghost of
3001 in hand each drawn and quiet again. The acts gate on every page
(`look_cost.mjs --mode=acts --gate`, load 20 to 57): 6 of 6, every rung
cut before the acts in the model and the viewer at both sizes.

## Also run

What `featuremap affected` lists against rel-m87, with `tools/probe.sh` on
the final code: typing 8/0, offgrid, share_play 40/0, share_view 173/0,
placing 38/0, quit 17/0, empty_save 8/0, update 7/0, unrestored 18/0,
versions 28/0, page_places 7/0, design_undo 20/0, viewer_tools 36/0,
gallery_tool 48/0, mcp_sync 12/0, bigmodel 43/0 (ok/FAIL), cadtask_frames
on the house (every act timed); `-- --about` and `-- --model=models/car.ldr
--out=…` (61 parts in, 61 out).

For the first look timed from its last hold, `featuremap affected` against
main (7299b56d) lists this feature and look_cost alone: look_probe passed
on Forward+ and Compatibility (above), and look_cost is what measured it.

## What got worse

- **The look on a slow device**, by design. In software every rung is cut
  within half a minute: no multisampling, no sun shadow, no glow, and the
  3D drawn at half a point (a quarter of a laptop's pixels; on a 3x phone,
  a thirty-sixth) and stretched. The interface stays sharp. SwiftShader is
  still over the budget with all of it cut (167 to 513 ms a frame), so
  that is where it ends there.
- **A turn before the first cut still runs at full cost.** The editor's
  first look is judged while the page loads (above), and since 2026-10-20
  a frame at a time: the first cut at 24 s on the phone with its CPU
  slowed (its engine takes 20 s to start) and 8 s on the laptop, against
  28.5 to 28.8 and 10.4 to 10.7 on main. The page is quiet sooner too, so
  a turn begun as soon as it was quiet came before the laptop's first cut
  in one run of two (170 ms a frame, against main's 167 turned 3 s later).
  The frames the page draws by itself while it loads still queue ahead of
  the look (Next 5).
- **A capable device in a browser is not seen.** Each frame of a look is
  timed to the page frame its fence is seen in. Reasoned to read the
  page's pace, as before, and proved only with the probe's own fences on
  the desktop (Next 6).
- **Frames drawn on purpose.** A look draws frames nobody asked for: in
  software up to 10 to 20 of them, 0.3 to 3 s each, over the first half
  minute; since 2026-10-20 one at a time as the card finishes them, 5 to
  7 a look on the slowed phone against main's twelve, about as many in
  all (20 by 28.6 s, main 19 by 30.4). None is drawn
  after the last rung is cut. One was, until m93 moved the cuts into the
  page's loading: over Orthanc (9,541 parts) in software the last cut was
  judged 80 s in, between the parts bin's read-backs, and the look after it
  drew 12 frames in the 5 s `tools/web/outline_check.mjs` stands still
  with a figure outlined (bar: one a second). On m87 and m91 it drew 1.
  Without that look it drew 4 and 5 (two runs at 1x and 2x), one frame as
  each hold ended. Those were put down to the parts bin's pictures; they
  were Render's set made ready (Standing still, below), and draw none now.
- Nothing measurable in the app's own work (the frames gate above), and
  nothing on a capable device (the pictures above).

## How to measure

```
python3 tools/web/serve.py BUILD PORT --parts assets/generated/parts --delay 0 \
    --share L00kM0del1=vendor/omr/files/6392-1.mpd --share Pl4yFl0w01=vendor/omr/files/8808-1.mpd &
set -a; . ./.env; set +a
node tools/web/look_cost.mjs --url=http://127.0.0.1:PORT --out=DIR --mode=cuts --rounds=1 --base=7 \
    --sizes=laptop --cuts=dense,msaa,scale,shadow,glow,ui,ladder
```

Run the base and the branch in turn, A B A B, each in one heavy slot, and
record `uptime` with each (the rows carry the load too). A cut is read
against the "none" just before and after it in the same page, which cancels
the box's load as it drifts; the first measurement of each page is a
warm-up and is not counted. A cut's number is trusted when its two rounds
agree; the base's runs beside the branch's, at the same load, show that
the look as it is costs what it did before.

The editor's first look, with both builds turned at the same moment:

```
node tools/web/look_cost.mjs --url=http://127.0.0.1:PORT --out=DIR --mode=acts --gate \
    --scenes=empty --from=30
```

`--throttle=4` slows the phone's CPU four times (Chromium's
`Emulation.setCPUThrottlingRate`), as a phone's is; the laptop's is not.
Each act's row says when it began by the engine's clock (`at_s`).

Each act says the cuts in force when it began. Without `--from` the acts
begin once the page is quiet, which comes when a build stops drawing, so
a build that draws more while it loads is turned later.

## Next

1. Done (2026-10-19): a look held apart is timed from its last hold, and
   taken again when too few frames follow it (The editor's first look,
   above). Replaced by 2.
2. Done (2026-10-20): each frame of a look timed by its own fence, at most
   two queued, three far over judged at once (Judged a frame at a time,
   above).
3. Measure on a real weak device, a phone and a laptop's integrated card.
   SwiftShader stands in for one: there a frame costs its pixels, and on a
   real card multisampling, glow and the shadow atlas may weigh more.
4. ssao (Forward+, the desktop) is first on the ladder and not measured:
   the web has none to measure.
5. The frames the page draws by itself while it loads still queue ahead
   of a look: on the slowed phone the first look's first frame waited
   2.4 s behind them, and after the first cut the next look's first frame
   waited about 2 s behind three more. Only the look's own frames are
   paced.
6. A capable device in a browser is not measured: every browser here
   draws in software. A frame timed by its fence is read to the page frame
   the fence is seen in; with two in flight the page frame or two that
   takes is counted once, so a capable device's frames read as the page's
   pace, as they did when the page timed them. `look_probe`'s quick card
   (the desktop, fences of its own) read 2.6 to 7.9 ms and cut nothing,
   but a real browser on a real card has not been seen to.

## Proposal: a switch for the look

Not built (the owner keeps the interface as it is). If wanted later, a
Settings choice of Draw: Automatic / Full / Light would let a person on a
slow device keep the full look for a screenshot, or choose the light one
on a capable device to save battery.
