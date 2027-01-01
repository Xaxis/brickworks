# Building

Pointing at a stud and getting a brick there, selecting several, taking it back.

<!-- covers: scene:main, ui:place and remove, ui:box select, ui:selection outline, cli:selection outline in a browser, ui:the hover drawn at the device's pace, ui:selection edits, ui:undo and redo, ui:copy paste and duplicate, ui:patterns, ui:wall and roof tools, ui:move and turn a selection, ui:select by colour part or connection, ui:hide and show only, ui:menus and toolbar, ui:the studio frame, ui:the frame folds in a narrow window, cli:narrowfit probe, ui:the model as a tab, ui:the tool bar, ui:the left panel, ui:side panels fold to their edge, ui:the inspector, ui:the bell's notices, ui:columns sized by a drag, cli:studio2 probe, cli:studio3 probe, cli:timelinemore probe, ui:the app menu, cli:app menu probe, cli:app menu in a browser, cli:submenus probe, cli:submenus in a browser, ui:one header in every mode, cli:appchrome probe, ui:tooltips let clicks through, ui:tool modes, ui:properties panel, ui:properties under the bin, ui:status bar, ui:model size and weight, ui:accessibility, ui:snap and turn step, ui:lock parts, ui:stud grid, ui:tour, ui:remembered layout, ui:assistant on or off, cli:no AI in a browser, ui:interface languages, cli:languages probe, cli:english left probe, ui:replace part, ui:undo history, ui:mirror a selection, ui:place under a part and on side studs, ui:snap onto a joint, ui:ball joints by hand, ui:on by the joint it was picked up by, ui:a pose that holds its own weight, ui:swing on a hinge, ui:typed place and hinge, cli:off-grid probe, cli:placing probe, cli:placing in a browser, ui:hoses and chains by hand, cli:hoses and chains by hand in a browser, ui:bands and springs by hand, cli:springs probe, ui:sub-assemblies, ui:model tree, ui:sections, lib:sections suggested, cli:sections in a browser, ui:measure, ui:docked panels, ui:what the app is busy with, ui:floor, cli:floor in a browser, cli:build a real set by hand in a browser, ui:grab and move on a joint, lib:rigid bodies and joints, lib:moving a body on its joint, cli:grab in a browser, lib:moving a chain of joints, lib:closed loops of joints, lib:racks and their pinions, lib:worms hold their gears, lib:linear actuators, lib:a model that tips falls, lib:swinging on a free joint, lib:coasting when flung, lib:hoses follow a grab, cli:the builder's frames after a change, ui:gears put in mesh by hand, ui:train tracks end to end, ui:meet on hinges, ui:type a number while moving, cli:typed moves probe, ui:find a command, ui:one command registry, ui:right-click menus, cli:palette probe, cli:first build probe, cli:firstpart probe, cli:palette in a browser, ui:connect by a point, cli:connect probe, ui:handles on the selection, cli:handles probe, cli:set walk probe, ui:split and merge parts, cli:splitmerge probe, ui:a dragged part carries what rests on it, cli:carryrest probe, ui:measure and handles by finger, cli:fingertools probe, ui:more's first rows and adding to a selection by finger, cli:smalls2 probe, ui:a phone's chrome gives the model the screen, cli:phonechrome probe, cli:challengefit probe, ui:find and replace everywhere, cli:swapfind probe, cli:swapfind phone probe, ui:copies follow only where a person could, cli:followfix probe, cli:mirrorwarm probe, cli:wingplace probe, cli:room steady probe, cli:walkfix probe, ui:rare lots swapped for common ones, ui:a model rebuilt from what you own, cli:rareswap probe, cli:ownswap probe, cli:rsreview probe, cli:rsreview phone probe, ui:finish the surfaces, cli:finishpass probe, cli:fpfix probe, cli:fpjudge probe, cli:seatswap probe, cli:smalls9 probe, cli:grabselect probe, ui:edit at a step, cli:stepedit probe, cli:stepreview probe, cli:paste from another tab, cli:pastereview probe, cli:pastereview flow, cli:simgrab probe, cli:wide150 probe, cli:studio words probe, ui:simple's controls swapped in live, cli:simple_switch probe, ui:simple mode, cli:simplep1 probe, cli:simple2 probe, cli:simple3 probe, cli:simplereview3 probe, cli:simple4 probe, cli:simpletap probe, cli:steproom probe, cli:simplereview4 probe, cli:simplesides probe, cli:simplestart probe, cli:simplesave probe, cli:simplestart2 probe, cli:carreview probe, cli:simplestart3 probe, cli:carrev2 probe, cli:simplestart4 probe, cli:carfix probe, ui:every part and every colour in simple, cli:simplemore probe, ui:more like this and the stack in simple, cli:simplemore2 probe, cli:simplemore3 probe, cli:smrev probe, ui:start from a picture or a description in simple, cli:simplestart5 probe, cli:simplestart browser flow, cli:appwalk3 probe, cli:railfit probe, cli:simpleshort probe, cli:uprightfit probe, cli:langpat probe, cli:ipadtap probe, cli:framefit probe, cli:framefit tablet probe, cli:plurals probe, cli:lang_lazy probe, cli:phonewalk probe, cli:framesize probe, cli:framesize tablet probe, cli:phonewalk2 probe, ui:radial menu, cli:radial menu probe, scene:ui/components/bw_radial_menu, cli:simpleshell probe, cli:simpletray probe, ui:the selection card, ui:sound and touch, cli:feel_audio probe, cli:sound_settings probe, cli:sound and touch in a browser, cli:menus2 probe, cli:undotimeline probe, cli:app words probe, cli:uxfixc probe, cli:modelsteps probe, cli:cadfix probe, cli:the hand in the model in a browser, cli:lduinspector probe -->

## Sub-features

- `scene:main`: the one scene. It restores whatever was on the baseplate last
  time, falls back to a sample model, lays the baseplate under it and frames it.
- `place and remove`: as BrickLink Studio does it (2026-10-11; the owner: "it's
  super awkward to switch between selecting a placed piece and placing a new
  piece"). Select is where the app rests, with nothing in hand: a click on a
  part selects it, a **drag** on a part moves it on the studs, `Ctrl`-drag
  copies it, a drag on empty space boxes, `Alt`-click (or `G`) takes that part
  into hand. Choosing a part in the bin, or `Q` for the last one, puts it in
  hand: its ghost follows the pointer and each click puts one down, staying in
  hand for the next as Studio's "repeat inserting" does by default. `Esc` or a
  right click lets go, back to Select, leaving nothing behind. Taking a part off
  is `Delete` (or the Delete tool). At rest, a right click on a part (not a
  right drag, which turns the view) selects it, unless it is in the selection
  already, and opens its menu (`Shell.open_context`): Select everything joined
  to it, Hide, Show only the selection, Paint with the colour in hand (named),
  Copy, Delete, Make a sub-assembly…, Properties, each Edit's or Build's own
  command, greyed where it would do nothing. It did nothing (2026-10-12). The mode is always on the toolbar (Select or Place lit, Place's
  tooltip naming the part), in the status bar's hint and in the pointer.
  `tools/web/controls_flow.mjs` counts a person's first tasks in clicks and keys
  on a build, the old way (`--recipe=old`) or this one. On a touch screen a
  finger held 0.48 s on a part, with a part in hand, takes it off; held is what
  the frames saw (`main.gd` `_touch_hold`, `src/ui/press_hold.gd`: from the
  first frame after the one that handled the touch), so a tap across one
  slow frame is a tap, and so is one whose own frame does 600 ms of work
  before the app sees it or after, drawing (`src/dev/slow_frames_probe.gd`,
  windowed on the GPU).
- `build feel` (`src/render/build_feel.gd`, buildfeel 12-06, NEXTGEN 3 and 7):
  placing feels physical, the picture only. The ghost eases onto the place it
  snaps to in `BwTokens.MOTION["snap"]` (75 ms), never more than 24 px behind
  it (so a finger's ghost stays over the finger), while `Builder.ghost_transform`,
  where a click puts it, is that place at once; the studs it goes on are lit
  (`Builder._seats_lit`: each seat with a stud of a part down in it, or the
  joint's mouth); refused, the part in its way is outlined red
  (`Builder._in_the_way`); put down in Full, its picture presses 2.5 px onto its
  studs and back in `"settle"` (110 ms) through `BrickWorld.set_drawn`, the part
  never moving, Undo stopping it at once (Simple seats its own way,
  `SimpleLayer._seat`); the settle begins on the seat FeelEvents says
  (`Main._settle_on_seat`), the same event FeelAudio's snap plays on. View, Weak joints (`weak_joints`, on in Full,
  `weak_joints_simple` off in Simple): after each weighing (`Main._tint_weak`,
  the status bar's own on a worker) the parts `StressView.tints_of` finds weak
  are drawn a little towards amber or red (`BrickWorld.set_weak`), never in a
  picture. Nothing moves under reduced motion, nor in a headless run, so headless probes see what they
  saw. Check: `tools/probe.sh buildfeel_probe` (1280x800, `-- --pictures=DIR`
  for the frames and a strip; `--feel-bytes=FILE` thirty placed and written,
  compare its sha256 with nextgen's; `--feel-big` aim and tint times over
  10218-1).
- `box select`: `Ctrl`-drag (`Cmd` on a Mac) from empty space, and every brick
  whose screen position falls inside the box is selected (Shift adds to the
  selection). A plain drag there turns the view instead (`left-button
  navigation`). Releasing over a panel still ends the box.
- `selection outline` (`src/render/selection_outline.gd`): what is selected has
  one yellow line round its silhouette, as Studio, Fusion and Onshape draw it,
  2.5 points wide (twice the pixels at 2x), over whatever hides it so a
  selection is never lost; with Select in hand, the part a click would take
  (its whole sub-assembly or figure) has a paler, finer blue line while the
  pointer is on it, and the share viewer outlines the part it names the same way.
  It was a box round every brick: a chain of 29 links came out as a yellow
  scribble over the links (live, 2026-10-12). Drawn by the window, not in the
  world: the selected parts go again, plain white, into a mask (a SubViewport
  with a world of its own, looking through the view's own camera, attached by
  `RenderingServer.viewport_attach_camera`, so a lens that shifts its frustum
  is followed for free), then two passes over the selection's rectangle on
  screen find each pixel's distance to the mask, along its row then down its
  column (`outline_rows.gdshader`, `outline_line.gdshader`). Follows the cut-away
  (what is cut off is not outlined, unless the cut leaves ghosts) and x-ray;
  never in a picture, render or booklet, which draw the world in viewports of
  their own. `outline_probe` asks the picture: one brick, a chain alone and on
  its gears, Gandalf and Saruman on Orthanc, all 9,429 of Orthanc (a frame within
  twice the bare one, nothing drawn standing still; then nothing selected, the
  window-sized targets let go of at once and no frame drawn for it after), a
  guard cut through and in x-ray, and the hover — what selecting changed must lie round the parts, not
  over them, and go all the way round. It finds the parts' inside with the
  view's anti-aliasing and glow off: they smear a part's colour into a gap
  between two selected parts that the line rightly fills (Saruman's hand at
  his robe read as 2 of his 190 pixels inside outlined). Run it at `--resolution 2800x1800 --
  --tag=2x` for a 2x screen. `tools/web/outline_check.mjs` is the browser's
  picture at 1x and 2x, and its frames of the window standing still (what is
  drawn off screen alone counted apart); before the picture it
  leaves the page 6 s (`--idle`) with no input and looks at the selection
  four times a second, which nothing but input may take away. It failed on
  the live site with the selection there all along: the parts bin's
  read-backs held the drawing (`GpuFence`) and the picture was of the frame
  before the click; a person's input is now drawn through the hold. The mask and the
  passes are drawn again only when the selection, the lens, the cut or the
  window changed, and the overlay otherwise lays the line it has; the mask is
  depth-tested, so a fragment behind more of the selection is not drawn. A
  selection of over 100,000 triangles (`MOST_WHILE_MOVING`), and in a
  software renderer any selection, has its line put away while the view
  moves and drawn again once it rests. All of Orthanc outlined made every
  frame several times dearer in a browser drawing in software, the progress
  bar's too: a frame 8 s, Mirror's bar 11.4 s to appear (2026-10-13). A
  batch of the world's whose every part is selected goes into the mask as the
  world's own MultiMesh (`BrickWorld.drawn_as`), not copied a part at a time.
  `outline_cost_probe` times it by the processor (a busy machine stretches
  the clock, not that), once the app's workers have gone quiet after Orthanc
  opens (a core each for about 4 s): with all of Orthanc selected a frame with
  the view still within a twentieth of the bare one and turning within a
  tenth, and the line back each time the view rests. Selecting all of it, and
  every part of one colour, is timed by the main thread alone (the clock less
  its wait for a core), under 400 ms: the worst of five 159 to 278 ms at
  load 15 to 34. Timed by the whole process it counted the workers too, 430
  to 1,010 ms. Measured under heavy on llvmpipe:
  still 6,090 ms against 5,532 bare before, 5,832 against 5,600 after;
  turning 6,098 against 5,498 before, 5,925 against 5,735 after. In Chromium
  on SwiftShader the browser's processor time for a frame where only the
  interface changed, all of Orthanc selected: 150 to 290 s before, 9 to 18 s
  after, against 5 to 10 s with nothing selected.
- `the hover drawn at the device's pace` (`src/render/pointer_pace.gd`): on a
  device whose drawn frames cost over 50 ms (`FrameBudget.SLOW_MS`), the
  hover's outline and the status line's words for what is under the pointer
  are drawn once the pointer has been still for 100 ms (`REST_MS`), or once
  they have waited a drawn frame's cost, not at every step onto another
  part. Still for a frame was not at rest: a browser hands over a mouse's
  steps a frame or two apart, and the frame between the together check's
  two steps drew the outline and held the second step 200 ms.
  What is under the pointer is known at once either way (a click acts on
  it, Together says it). A browser hands the page a mouse step only once
  the frame before it is drawn: on the together check's rich car (a floor
  of 49 baseplates, 2.4 million triangles, 180 to 550 ms a frame in
  software) the outline drawn at the mouse's first step held the second,
  and Together said where the pointer was 412 ms after the mouse moved
  (median, rel-m229). A device that draws quickly draws it in the frame it
  changed, as before. A drawn frame's cost is to the next frame, and in a
  browser to when the card passed a fence put in after it (`GpuFence`): the
  page hands frames over at its own pace, so timed to the next frame the
  rich car's said 17 to 60 ms and the outline was still drawn at the steps.
  What a click would take (`Builder.takes`, the part's whole sub-assembly)
  is found from `Assemblies`' index, made on the second question about a
  model and kept between hovers until the model or its sub-assemblies
  change (`BrickWorld.paths_written`): it walked all 10,101 bricks of
  Orthanc for each step onto another sub-assembly, 9 to 15 ms; made for
  every question of an edit, the index took `bigmodel_probe`'s redo of a
  big set's move to 1,233 ms. `hover_cost_probe` (on the GPU, Orthanc)
  times each step's frame and each piece alone, then pretends a slow
  device and checks the steps, a still frame between them, draw nothing
  and the part the pointer rests on is outlined; `tools/web/hover_cost.mjs`
  is the browser's measure. On the rich car in Chromium on SwiftShader, the
  two builds in turn at load 14 to 21: the mouse's second step reached the
  page 22 ms after the move at the median against 48 before, 35 against 71
  at p95, the first step's frame spending 0 ms in WebGL against 24. In the
  together check (`together_flow.mjs` 5f, its "send" stage) a unit preview
  said where the pointer was 34 and 31 ms after the move, two runs begun at
  load 17 and 9, against 713 on brickworks.diy that hour at load 8
  (2026-10-31).
- `selection edits`: with bricks selected, `C` paints them the current colour
  (so does a colour clicked in the palette, see [parts](parts.md)'s `palette`),
  the arrow keys and W A S D move them across the ground by the snap, Page Up
  and Down raise and lower them, `R` turns them by the turn step and `T` tips
  them over, `Delete` or `Backspace` removes them. `shift-click` or `Ctrl`-click
  adds to the selection; `G` takes the part under the pointer into hand, `X`
  lifts it off into hand.
- `undo and redo`: `Cmd/Ctrl-Z` and `Cmd/Ctrl-Shift-Z` (and `Ctrl-Y` for redo, as
  Windows' programs, Studio and Mecabricks have it: `Shell.handle_key`,
  `command_for_key`; a key a person gave Ctrl+Y keeps it; ux16), over placements, removals,
  paints, nudges and whole assistant designs. Each says in the status line what
  it took back or put back ("undid: made the sub-assembly Body of 2 parts"),
  the keys and Edit's Undo alike (`EditVerbs.press`, `Builder.redo_words`): it
  said nothing, and undoing a sub-assembly made changes nothing on screen. Undo belongs to the model it was
  recorded against: open a different model and the stack goes with the old one,
  and so does the selection (its ids would name the new model's bricks).
  Undo with parts lifted off the model in hand (Move, a drag, a minifig by X)
  while the lift is the newest thing done is that lift: they go back where
  they were and are let go, as Esc does ("put back where it was";
  `Builder.lift_newest`). Undoing the lift's step under the hand left them
  held, and the next click put a second of each down (phonefingers_probe,
  section 3). On a phone
  a two-finger tap undoes and three redo, the same verbs (`finger taps to
  undo and redo and turn`, view.md).
  A part an undo or redo puts back keeps its number (`BrickWorld.add_brick`
  `as_id`), so what named it still does: a session's next edit, the
  assistant's record, the surface pass's pieces (`undo_ids_probe`).
  It goes back where it stood among the model's parts, too: the world keeps
  its bricks in the order they were placed, which is the order of their
  numbers (`BrickWorld._in_order`). Put back last, the build steps worked out
  from that order were saved differently, the house's 18 steps as 20, after a
  part was taken off and put back. `undo_count_probe` takes parts off, one
  and five at a time and a sub-assembly, from the house, a model on its own
  baseplate and Orthanc, changes the floor and makes it part of the model,
  undoes, redoes and undoes each, and checks the count, the scenery, the
  parts in order and a save byte for byte against the model before. It does
  the same for a sub-assembly made (as Make a sub-assembly names it) and
  taken apart, a 2 x 4 split and merged, a session's make_sections, and a
  copy made unique by the menu and by make_unique, undone by the menu, the
  keys and a session's undo. A sub-assembly undone is gone at the next
  frame; the language probe's "Probe group" stayed only because its walk of
  the commands pressed Redo next.
  `brick_count()` counts the floor's plates (scenery, never saved): Orthanc
  on its four is 10,105 for 10,101 parts from the moment it opens. A probe
  that opens a model by `Main._open` alone gets no floor until its first
  edit lays one, which is how see_inside saw four bricks appear on an undo.
  On a big model an undo or redo is the parts' own work and nothing more: a
  part moved by whole cells (a nudge, its undo and redo) has its lattice cover
  moved (`BrickLattice.shift`, `occupy_moved`), not worked out again from the
  part, and a part taken off carries its cover in the step for the undo that
  puts it back; the step an undo or redo leaves newest is `Builder.settled`,
  so `Assemblies.after_edit` does not match every sub-model copy again.
  42082-1 (4,139 parts here): Ctrl-A, D, Ctrl-Z took 2.8 s and Ctrl-Shift-Z
  6.8 s headless, now 0.5 s each; the move 12.6 s, now 1.4 s (`bigmodel`
  probe; docs/CADTASK.md). A part shifted by whole cells leaves only the
  buckets it no longer reaches and joins only the new ones
  (`BrickLattice._rebucket`); the probe checks every part's cover against its
  part's own after the moves.
- `the ghost`: the part about to go down is drawn in its own colour, shaded,
  translucent; refused, it is red and striped (`src/render/ghost.gdshader`). It
  was 55% green, so a green brick's ghost and the colour about to be placed
  could not be told apart.
- `copy paste and duplicate` (`src/assembly/carry.gd`): `Ctrl-C` copies the
  selection, `Ctrl-V` holds a copy as one ghost, `Ctrl-X` cuts. A copy goes
  on the system clipboard as LDraw on a desktop; in a browser, which lets a
  page write that only inside its own key handling, into the site's
  localStorage (`EditVerbs.SHARED_COPY`), so a copy in one tab pastes in
  another and the newest copy in any tab wins (`paste from another tab`:
  `tools/web/tabpaste_flow.mjs` against a local export, two tabs,
  each copy told apart by its colour; appwalk: Paste in a second tab said
  "nothing copied yet"). The tabs keep the clipboard whole
  (`Carry.whole_text`: a `0 !BRICKWORKS CLIPBOARD` line before the copy's
  LDraw, with each part's sub-assembly, group and step, the sub-models' lights
  and views and the parts the app can't show, as JSON deflated into base64:
  all of 10030-1 is 472,292 characters of the 5.2 million a browser keeps for
  the site), so a paste in another tab is
  the same tab's paste; it is the copying account's alone, and a sign-out
  forgets it, in the app (`EditVerbs.account_changed`) and on the site
  (`web/account.js` signOut). A paste whose parts' shapes this tab has not
  fetched says "fetching N parts to paste — Esc stops" and holds them once
  they are here, or says it could not and puts nothing down: never part of a
  copy (appfix, from pastereview's F1 to F3; `pastereview probe` headless,
  `pastereview flow` on a local export at 1280 and 390). `Ctrl-D`
  (Edit, Clone, named Duplicate before uxaudit2; `EditVerbs.duplicate_beside`, `Builder.put_copy_beside`,
  ux14) puts a copy down at once beside the selection, seated where the
  original stood and selected, one undo, the clipboard untouched; with no room
  on any side it holds the copy instead (`ux12_walk_probe --only=x14`: 8 car
  parts, none floating; "2x" then makes a row along the floor, 69 to 77,
  one undo for the copy and its row). A click puts a held copy down
  as one step and selects it; `R` turns it; `Esc` puts it away. After
  a click with the Clone tool another copy stays in hand (`Carry.repeats`,
  APP_UX A6), as Studio's Clone does, until `Esc`, a right click or another
  tool; a paste and a `Ctrl`-drag copy go once (`typed_moves_probe -- only=clones`:
  five copies in six actions, one undo each). The group's frame
  is a stud centre or corner at its bottom, so whole-stud moves and quarter turns
  keep every part on the studs; it drops onto whatever is highest under any of
  its parts, and a side face pushes it out until its edge meets the face. Copy
  also writes LDraw lines to the system clipboard (where they were in the model),
  and LDraw another program put there pastes in. The ghost is drawn as
  instances, one MultiMesh a surface mesh in its parts' colours
  (`Carry._build_ghost`, `ghost.gdshader`'s `instanced`), and where it would go
  is worked out again only when the pointer, the turn or the model changed
  (`Carry.aim`), its footing and bound kept a turn (`_covers_for`,
  `BrickLattice.collides_moved`): all of Orthanc (10,105 parts) in hand was
  10,124 ghost nodes and 260 ms an aim. `bigmodels_probe -- only=ghost`; the
  times are `command_probe --subjects=orthanc --within=paste:1,duplicate:1`.
- `wall and roof tools` (`src/ui/house_tool.gd` HouseTool, `src/assembly/house_kit.gd`
  HouseKit; wallroof, 12-10, beatall's AHEAD.md change 3): a house drawn, not
  stacked. Wall (tool bar, Shift-W, EditVerbs mode "wall"): a drag on the plate
  (or a top) lays a 1-stud wall along the line, an L round a corner, a room on a
  Shift-drag; a drag from the end of the wall just drawn carries it on (laid again
  whole, one undo; begun on the wall standing there, HouseTool._end_held), and one
  back to its start closes it. On a phone (More, Tools, Wall) a finger draws the
  same, two drags round a corner each for a room; the tool keeps the finger, so a
  drag is no phone hold (main._tool_has_the_finger, as for the ruler and Flex),
  and the phone's line says what Wall and Roof do. Height in bricks by the
  wheel while dragging, typed digits or the panel's stepper; until one is chosen
  a wall is one storey (7) and a first room, on a model with none of the tool's
  standing, is as high as its footprint (HouseKit.courses_for: 7, two storeys of
  11 from a shorter side of 12), the house's height after it, and the bar and
  panel then say "Click a wall for a window, low down for a door" (uxaudit9 #5;
  house_probe section 8, house_flow's proportion check). On a phone the panel is
  sized by the point (Main._size_for_a_finger) in a sheet only as tall as it is
  (Main.SHEET_FITS), its words a finger's (no Shift, wheel or keys; uxaudit9 #1,
  phone_flow's wall_tool audit). HouseKit.wall lays 1 x N bricks in a running bond off the course
  below's joints, every corner woven (a corner cell one leg's on a course, the
  other's on the next), on a plinth of embossed stone two courses high, mossy at
  its foot. The panel's Style (kept in ShellPrefs wall_style): Brick, the
  default, in the colour in hand (white lintels and frames); Timber frame,
  techlib's half-timber look (lib2.timber_wall: dark posts at corners and
  between bays of 4-5, sill, rail and head beams, white plaster); or Stone. The
  three words are a wall's materials, drawn in context "wall" (`HouseKit.LOOK_CONTEXT`,
  msgctxt "wall"): German Ziegel | Fachwerk | Naturstein, never the part's
  "Stein" twice (uxaudit9 #2; `tests/test_choice_words.py` holds every `*_WORDS`
  set to different words in de/fr/es, in its declared context). A
  click on a wall it laid sets a window (60594 + latticed 60607) in that bay
  (the same bays in every style), a door (60596 + 60623) when low down; the
  courses are cut round it and a 1 x 6 lintel laid over it (the next bay's
  lintel shared over the post between); a click on one takes it out. Roof
  (tool bar, Shift-U): a click on a room's wall lays HouseKit.roof, a stud of
  overhang at eaves and gables, the ridge along the longer side: Pantile is
  lib2.stepped_roof (2-deep plate courses up the pitch, round tiles and cheese
  troughs, a ridge of 3044b; an odd span across is refused, said why); Slate and
  Thatch are lib2.hinged_roof (two woven panels dressed in slates or straw
  courses, tipped on 3937/3938 tilting hinges until the back's top edge meets
  the front's underside, the front running on as the cap; the pitch solved
  nearest 25, 35 or 45 degrees). The gables are built up under it in the walls'
  own colour, a dark rafter plate over each step and a dark post every third
  row. Low, Medium, Steep and the look in its panel lay the last roof again. Each
  act is one undo step (Builder.swap_bricks then record); everything is checked
  by Builder.room_for first (a wall through the house is refused, naming what is
  in the way). What it laid is kept by brick ids (HouseTool.laid; the newest
  standing record wins, so Undo and Redo keep it right). `house_probe` (1280 x
  800 by the mouse; `-- --by-tool` headless, the suite's): 16 x 12 two-storey
  room, a door and 4 windows, a roof, in 9 actions; brick in the colour in hand,
  bond, weave, lintels, overhang, ridge, framed gables, Undo/Redo, Steep, slate
  and thatch on hinges, a timber room beside it drawn as an L and carried round,
  a roof run into its neighbour's refused, refusal, Tested;
  `--pantile-file=`, `--slate-file=`, `--house-file=` for `roof_audit --gate`.
  In the browser: `tools/web/house_flow.mjs` (preview check `house`), by the
  mouse at 1280 (10 actions or fewer, 3 minutes or less) and `--phone` by the
  finger at 390 x 844 (15 or fewer).
- `patterns` (`src/assembly/pattern.gd`, `src/ui/pattern_dialog.gd`; APP_UX B6):
  copies laid out at once. Straight after a `Ctrl-D` or Clone copy is put down,
  `11x` (or `11*`, `*11`) makes it one of 11 in the row, each the same move
  again, and `/4` cuts the gap from where it came from in four; read through
  `TypedEntry.reads` (`EditVerbs._copies_read`) while that copy is still the last
  change, and folded with it into one undo. `x 11` stays a move. Edit,
  Pattern… (`Ctrl+Shift+D`): In a row (along x, z or up, every so many studs or
  plates), Round (what it stands on, the joint it hangs on, or the floor's
  middle; each turn the whole way round shared out until one is typed), Along a
  hose (a laid hose, tube or chain's centreline, the copies turned as it
  turns). "In all" counts the selection. Every copy is checked by
  `Builder.room_for` against the model and the copies before it (stood in the
  lattice under negative ids), drawn as ghosts, red where it has no room, and a
  refusal says which copy and what is in the way; nothing is put down unless all
  fit. `grid_probe` (its patterns section, reds19): a fence of 12 posts in 5
  actions through the tool bar's Clone, `/4`, a row through a brick refused, a
  ring of 16 bricks on turntables in 6 actions, four along a pneumatic tube, each
  one Ctrl+Z. Return in any kind's numbers puts it down, the fields a kind shows
  after the dialog opened too (BwDialog answers Return in every one-line field it
  holds; since 12-06 only those shown at the start did). In a grid (APP_UX4 grid, LeoCAD's
  Array): columns along x, rows along z and levels up, each a count from the
  selection's own and a spacing in studs or plates (starting at the selection's
  size), laid by `Pattern.grid` over `Pattern.grid_places` (capped at 501 so a huge
  count is refused as too many, not counted out), and a copy with no room said by
  its column, row and level (`Pattern.refusal`'s `places`). `grid_probe` (1400 x
  900; `PROBE_SIZE=1280x720` too): a 2 x 2 brick in 4 columns, 3 rows and 2 levels,
  3 studs, 3 studs and 9 plates apart, in one dialog by a click, Ctrl+Shift+D, In a
  grid, six numbers with Tab and Enter: 24 bricks each at its place to the LDU, none
  in another's room, one step to undo, redo; a 1 x 4 brick in column 3, row 2,
  level 1's way refused with that place and its name, nothing put down.
- `move and turn a selection`: `X` with a selection picks it up to follow the
  pointer; a click puts it down (lifting and putting down are one undo); `Esc`
  puts it back. `R` / `Shift-R` turn a selection where it stands, about the
  same point each time, so four turns come back exactly. Where a turn (`R`, `T`,
  the Rotate tool) has no room, the parts in the way are tinted red (amber on a red part) for a second
  (`Builder.refused_by`, `EditVerbs._flash`) and the selection comes into hand
  already turned (`Carry.reshape`): a click puts it down where it fits, lifting
  and putting down one undo, and `Esc` puts it back as it was (APP_UX A3;
  `typed_moves_probe -- only=wall`: the walk's brick down at 15 degrees in R, an
  aim and a click). Half round (the
  properties panel's Turn of 180) goes round the middle on a half stud each
  way and lands on its own footprint, as Mirror does (`mirror_probe`).
- `a dragged part carries what rests on it` (`Carry.riders`, `EditVerbs.drag_start`
  and `drag_alone`, main.gd's drag; APP_UX7 #20 carryrest, after Brickyard): a
  drag on a part with the Select tool that is no joint's lifts it with every
  part resting on it that nothing else holds: what sits on its top, and all
  joined to that (above, below and by side studs) leaving it out, unless any
  of that reaches lower than its top less a stud (held from below: what it
  stands on, and what is beside it), is the scenery, locked or hidden. A plate
  across it to a brick beside stays, and so does all on that plate; a
  sub-assembly comes whole or not at all (`Builder.takes`). Shift held as it
  goes (the motion's or the key's) puts what rests on it back and carries it
  alone; let go of, takes them up again; each switch is the drag's one lift,
  so one undo puts all back. The bar says which ("moving 1 part and the 3
  parts resting on it — Shift moves it alone", short enough for a 1280 window's
  bar). Shift at the
  press still slides the view; a Ctrl-drag copy is the selection alone; a
  finger's drag carries as the mouse's. Escape, or a drop with no room, puts
  them all back with the dragged part alone selected (`EditVerbs.put_away`). The look asks above and below, the
  lowest first, and the sides only once nothing that stays is found: from one
  part of 10179 it took 3.1 s asking every side, 52 ms at most now (p95
  1.5 ms). Past 1,500 parts asked it stops, and what it had not finished
  stays, the bar saying so. Probe: `carryrest_probe`.
  Each move of what is carried (`Carry._aim`) asks only where it meets the
  model (perfdrag): its footing is laid out once in hand by its columns
  (`BrickLattice.Footing`, `rise_footing`: the column buckets its keys reach,
  those whose parts could lift it most first, against the top of each bucket
  the lattice keeps as parts come and go, `_column_top_at`), its holes once
  (`Builder.held_holes`, `held_lift`: only parts with a hole under something
  that reaches it, and a part under only where one of its studs is on that
  hole's line), and the room test against the model's parts is left out
  where it was dropped onto the highest of them under every column. Each is
  the answer the whole asked gave, to the cell. A press on 10218-1 carries
  970 to 1,070 parts: a move was 63 ms (p95 80, worst 366) and on 10297-1 90
  ms (p95 761, worst 2.5 s). Probe: `perfdrag_probe`.
  While parts lifted off the model are in hand (a drag, a move; `BrickWorld.hand()`
  not empty) the model is not weighed (`Main._weigh`, unless Check stability or
  View, Weak joints asks) and the joints are not read ahead (`GrabDrag._ready_ahead`):
  both happen once they are put down or back (bigdrag). A drag of 50 parts on Orthanc
  weighed the model without them on workers for 1.8 s and copied it for the joints
  2.5 to 4 ms of every frame of the drag. Off the web the marks round the hand and
  Select by are compiled on a worker after the start (`Main`, beside `_warm_first_pick`):
  the corner shop's first lift held its frame 0.97 s. Measured by `bigframes_probe
  --drag-only` (the 50 parts nearest the model's top dragged through Main's input, each
  frame split by handler and by `FrameLaps`, `hand.aim` and `marks.follow` among them;
  `--drag-bars` holds the median frame to 8 ms on Orthanc and 4 ms on the shop) and in a
  browser by `cad_frames.mjs --only=drag` (each move timed until its frame is drawn).
  On a device FrameBudget judged slow (it cut something: a browser drawing in software)
  a drag of lifted parts draws the model once and only the hand each frame
  (`src/render/hand_freeze.gd`): the model into a SubViewport once, the hand (Carry's
  ghost and JointMarks on `HandFreeze.HAND_LAYER`, the pivot mark on `SplitView.MAIN_ONLY`)
  into a transparent one every frame, laid over it on a CanvasLayer under the interface
  with the window's own 3D off (`Viewport.disable_3d`). Drawn whole again when the view
  moves, the model's revision or the window or the cuts change, and at the let-go. While
  the pointer moves the hand shows in front of the model; once it rests
  `HandFreeze.REST_MS` (120 ms, from the input events, not the window's pointer) the model
  is drawn whole, the hand behind the walls in front of it, and the picture kept is shown
  again when it moves on. The page's `freeze` says `{frozen, stills, rests}`.
  Carry tells its ghost's transform and fit only when they change (`Carry._show_at`), so a
  pointer moving within a stud draws nothing. With parts carried, JointMarks finds the marks
  round the hand again only once it stands a frame (`_carried_at`, `_waiting_still`),
  showing none of the old ones while it moves, and
  `BrickLattice.rise_footing` reads each column bucket highest top first, sorted once a
  revision (`_column_by_top`), stopping where nothing can lift it more (perfdrag `--cross`
  holds every aim to the old answer). Probe: `handfreeze_probe` (windowed,
  `HandFreeze.always`; `PROBE_COMPAT=1` on the web's renderer), pictures `normal_`,
  `frozen_`, `difference_`, and `behind_frozen_`/`behind_rested_` (the hand stood beside
  the shop, the view turned to look through the shop at it: over the walls frozen,
  behind them rested). A rest is two frames without a move as well as 120 ms, since a
  frame slower than that can see no move while the hand moves steadily. `cad_frames.mjs
  --only=drag` also times a steady drag (6 s of a move every 16 ms sent without waiting
  on the page, as a mouse sends them: `steady_frame_ms`).
- `select by colour part or connection` (`src/assembly/select_by.gd`): the
  toolbar's Select by (and Edit, Select by) takes the same colour, the same part, both, everything
  joined by studs (a brick beside another is not joined; a sideways part is
  across its stud axis), the opposite, all, none. The baseplate is never taken.
  And a part by what it is called: Part number or name… opens the parts list
  with its find to type into (`SelectBy.wanted`: "3004", "3023" for 3023b,
  "brick 1x2" with every word as the parts bin searches, a colour of the
  model's by name, or both, "blue 1x2 brick"); Enter selects every row it
  kept. The find is shown and has the keys in Ctrl-F's own press
  (`Shell.TYPED_AFTER`), before the list is taken: what is typed while the
  rows come is kept and found in them, and an Enter meanwhile chooses once
  they are in (`InventoryPanel._fill_finding`); typed ten frames on, the
  hotel's find had lost "30" of "3004" and C painted the selection.
  In the list each row shows its part's picture in its colour
  (`ThumbTile`, drawn as it comes into sight), and a click selects that lot's
  every piece (a hose's every segment), frames them and says how many, with I
  for a buried one; the list opens again where it was. Parts inside
  sub-models are taken as any other. A row clicked twice selects as once:
  the second click, which lands on the model once the list has gone, is the
  list's (`Main._found_at`, `_eat_release`); it went into the sub-model under
  the pointer and left nothing selected on the Cat D11 (walk256 D10,
  `find_submodels_probe`). Escape over the list
  closes it before it clears a selection under it. In a shared model's viewer
  a row does the same, and Escape then lets go of them (`share_view_probe`). The MCP's twin is
  look_at_model's `part=` and `color=`, which list where each one is: no
  session tool sets the person's selection (`AppTools.WINDOW_ONLY`).
  Everything joined stops once it holds every part, and asks across a side
  only of a part that may be joined there (`SelectBy.sideways`: the parts
  whose studs point that way and what stands beside them), after its first
  256: on Orthanc, joined from all 10,101 took 6.1 to 7.5 s, now a third of a
  second. From one part, what is found already is not asked about again, a
  part's slabs are written in place (`SelectBy._shell`), and a neighbour of a
  few boxes is asked slab by slab, the first pair that meets answering
  (`BrickLattice._scan`, the same answer as before on all 119,237 pairs of
  Orthanc and the castle): joined from one part of Orthanc took 1.5 to 2.1 s,
  now 0.75 to 0.95 s headless and 1.1 s in a window at a load of 40 on 24
  cores. `bigmodels_probe -- only=joined`: from one part it finds what asking
  every side of every part finds.
- `hide and show only`: `Ctrl-H` hides the selection (`H` alone is the Pan
  tool), `Shift-H` hides everything else, `Alt-H` (or `Ctrl-H` with nothing
  selected) shows all, and the status line names those keys. Hidden parts are not
  drawn, the pointer passes through them (`BrickLattice.unseen`) and boxes and
  `Ctrl-A` skip them, but they still take up their room. The timeline's end
  puts them back hidden.
- `the studio frame` (`src/ui/studio/studio_frame.gd`, studio2 12-07; the target is
  docs/STUDIO_LAYOUT.md and its pictures in docs/layout/): Full on a desktop's width (never
  a phone, whose frame is PhoneShell) in six fixed zones, each a container of the window's
  column, so none can lie over another or over the model. The app bar (ModelBar, 44): the
  mark, the menus (folding into "…" rather than shrinking, `ModelBar._fit_header` with
  `framed`), `the model as a tab` (`src/ui/studio/doc_tabs.gd`: a dot while
  `ModelStore.has_unsaved_work`, × and + ask as New does; `topbar_probe` at 320x568 to
  768x1024), Find a command (300 wide, 200 under 1200), Undo, Redo, Simple | Full, Share,
  `the bell's notices` (`ModelBar.bell`, `src/ui/studio/notices.gd`: a yellow dot while a
  line is new; NoticesList's popover where menus2 made it, else a plain menu), Account.
  `the tool bar` (`src/ui/studio/tool_bar.gd`, 40 since toolbar 12-19, the owner's #426; it
  was 56, a picture over each word): Select Place Wall Roof Move Rotate Hinge Connect | Paint
  Clone Hide Delete | the Snap and Turn pickers (`picker_snap`, `picker_turn`) | and at its
  right Steps Stability Booklet Render, a thin line (20 high) between the groups, each
  `tool_<command>` and its picture the registry's (`Commands.TOOLBAR`, words
  `Commands.SHORT`); the tools and edits a 32 square, the picture (20) alone, what is made
  its word beside its picture (`BwToolButton.Lay.BESIDE`) on one line, pictures alone under
  1200 units; every tooltip `ToolBar._tell`: "Move   Shift+X" (name, key as the menus write it)
  over the command's help, told again as the pointer comes on (a key set in Settings);
  the tool on raised with the accent's line; Wall and Roof into More under 720
  (`house_tools`). Where the pointer is a finger (`ToolBar.finger`: the touch theme or a
  browser's `pointer: coarse` outside the phone's layout) the row is 52 and every target 44
  (`set_finger`). `toolbar probe` (`PROBE_SIZE=1920x1080 tools/probe.sh toolbar_probe
  --pictures=DIR`): 40 high under the app bar at 1920, 1440 and 1280, every tool a square,
  the model's room 16 taller than with the bar at 56, Rotate lit, pictures dark and light;
  every tool pressed by its button and by its key; every tooltip's first line its name and
  key and Move's shown on rest; More at 700, 560 and 440 holding what left the bar, a row
  run; 52/44 for a finger; `-- --tablet` (PROBE_SIZE=1024x768) and `-- --phone`
  (390x844): the phone's layout, every target 44 points. `the left panel`
  (`src/ui/studio/left_panel.gd`, 288, 260 under 1200, 240-420 dragged): Parts (the parts
  browser, `Main.parts_dock()`, its kinds wrapping, three tiles across, the part in hand's
  colours at its foot), Model (the Outliner), Steps (`src/ui/studio/steps_list.gd`,
  uxfixG: a row a step, counted as the timeline counts them (uxaudit9 #6: "151 steps"
  beside "Step 40 of 87"): a sub-assembly built in steps of its own is the one step that
  puts it on, "Step 6 · Crank goes in" with "Built in 3 steps · 6 parts" under it, its own
  steps rows nested under it, folded until the timeline is on one of them or its line is
  pressed (`StepsList._refold`, `Row.fold_rect`), and no row says "0 parts"; the page is
  told `steps_list` (`StepsList.state`) while it shows, `stepsnest probe` (1440x900, the
  orrery) and `steps browser flow` check the count; the booklet's picture of it drawn by
  `BookletStudio` for the rows in sight, the top row's first on a stage of just its bricks
  (`step_pictures.gd` `_need`), "Step 3" and how many parts, the parts as the parts
  browser's pictures with how many; a press shows the timeline on it, the row of the step
  it shows lit and followed; the plan the booklet's, worked out at once under 120 parts, a
  light slice a frame over, and ahead as a model of up to 2,500 opens, so 10194-1's 86
  rows open in under 100 ms; the phone's Parts sheet's Steps tab is the same list,
  finger-sized: `modelsteps_probe`, `PROBE_SIZE=390x844 ... -- --phone`; uxfixI8: a picture
  under way never asked again, the last plan's pictures standing in through a re-plan of as
  many steps, a brick's shape (`brick_shape.gd`) where one is still coming, the booklet
  page's too; the Model tab's counts in a column of their own (`Outliner.COUNT`), the name
  giving way, its eye and lock only on the row under the pointer or where it is hidden or
  locked (`Outliner.hover`, every row on a touch screen), a long part name fitted keeping
  its end (`PartWords.cut`: "with" out, the kind's words, then the middle), whole in its
  tooltip; the bin's tiles, scanned by kind, keep the kind and size first (`cut`'s
  `kind_first`: "Slope 45 2×2 … Flat Pin", then cut at the end, "Slope 45 4×6×0.667 …",
  the kind given way only where neither fits), and two cut alike are told apart by the
  word one has that the other has not, still after their kind and size
  (`PartWords.apart`, `PartsDock.Cell.fit_apart`: "Hinge Plate 1×2 … 1 Finger on Side",
  where tiles read "Holes and Flat … Pin" and "1×4 Car Roof Holder", uxaudit14 #9,
  `cadfixb_probe`), beside the most like of them, never in words another tile in sight
  shows, and where the kind and size leave no room the size gives way, then the kind
  after its first word ("Technic … Housing": a desk's tile read "Technic Gear 24 …"
  eight times; its name wraps 2 units into the tile's right pad, the room the scroll
  gutter took, trainfix, `uxfixl_probe`'s "none alike"); the 797-part corner shop framed whole as "Opened" is said, the parts on
  their way framed with it (`ModelStore.awaited_box`, `Main._frame_opened`), its turn
  timed beside the car's: `bigshop_probe`, `PROBE_SIZE=390x844 ... -- --phone`). The model's
  zone: the view cube and the scene's gizmos only.
  `the inspector` (`src/ui/studio/inspector_panel.gd`, 300, always there; with Build
  together docked or a tool open its head has tabs, Inspector | Together | the tool's
  name and ×, in a room that asks for no width: short of room each gives way to its
  picture alone, the rail's, Inspector first, then Together, then the tool, its name in
  its tooltip and accessible name, but never the open tab (Inspector open in German
  at 1280: Together and the tool give way), never past the window: uifit1229, `colfit_probe` at
  1366, 1280 and 1024 in English and German, light and dark, 14 FAIL on 2d9d235b8,
  307 wide at 1280 and 325 in German; the tool's words said in the language of the
  moment, not the one it opened in): the selection
  card (`selection_card.gd`: picture, name, number, colour swatches, X Y Z Turn Tilt Roll,
  step, note; the colour named with its LDraw code, "4 Red", a file's own !COLOUR or an
  unknown code by its number alone, "500", a direct colour "0x2FF8000"
  (`PartWords.colour_coded`, as the parts list's colour column); Position's units a
  BwSegmented, studs · plates out of the box or LDU (ShellPrefs `position_ldu`, kept for
  the device), in LDU the part's line's own x, y and z as the file writes them, Y down,
  the file's words where its line still says where it stands, a sub-model's part its
  line in the sub-model (`ModelStore.line_place`), a number typed there moving that line
  alone (lduinspector, APP_UX15 F4: `lduinspector_probe`); several parts in more than one colour say "3 colours", their names on rest,
  no swatch ringed, from `SelectionFacts` once whole: docshots2, `studio3_probe`
  `_several_colours`; a whole sub-assembly taken by a click named as one, "Wing" over
  "Sub-assembly of 3 parts" (`Assemblies.selected_assembly`, reds6: `assembly_probe`, the
  right column opened by its rail at 1100); under Rotation the Hinge row, θ and Meet, where they apply),
  `inspect_duplicate`, `inspect_hide`, `inspect_delete`, and the model's parts,
  size, weight and whether it stands, read off the status line's own facts; with nothing
  selected, a library or gallery model's Credit row ("LDraw model by …, CCAL 2.0", the
  licence's ask) with Its LDraw page, told as `prop_credit_page` (`appbugs_probe`, library
  flow). The status line
  (28): what was said for a while, else what the tool does; the counts, weight, snap and
  turn (`StatusBar.framed` leaves the selection's count and size to the inspector). The
  side docks are `SideDock.fix_in_place`: no strip of their own, sized by their grip
  (`ShellPrefs` parts_width / properties_width / frame_inspector), side by side from 1350
  points, taking turns under it (`Main._fit_frame_sides`). `side panels fold to their edge`
  (panelfold, `src/ui/studio/fold_rail.gd`, `Main.fold_side` and the panelfold section of
  main.gd): one chevron (`FoldRail.fold_button`, IconButton) at the outer corner of each
  head, `fold_left` on the left panel, `fold_right` on the inspector and the assistant, a
  tool's panel's (`Main._give_fold`: first in the row of the panel's title, its first
  Label down the panel, a title standing alone given a row of its own; apphunt2: breadth
  first it took Cable, hose or chain's hidden Add a bend row and floated over Done;
  `tool_fold_probe`, windowed, every tool of the column) and the timeline's `Fold` (StepsBar.set_folded, its bar
  `timeline_unfold`); folded, a 40-wide rail (`FrameLeft`/`FrameRight` `rail_width`) at the
  window's edge, `rail_left_parts|model|steps|<tool>|unfold`, `rail_right_inspector|
  assistant|unfold` (`FoldRail.controls_by_name`), the unfold chevron at the rail's TOP in
  the very spot the head's fold was (stepsbar: `FoldRail.at_edge` puts each head's fold
  (RAIL-FOLD_SIZE)/2 from the window's edge; it was at the rail's foot); a 150 ms slide to
  the rail's width (`SideDock._slide_zone`, none with Reduce motion). Commands `panel_left` (Ctrl+[),
  `panel_right` (Ctrl+]), `panel_timeline`, `focus_model` (Ctrl+\; Tab never folds since
  uxfixM, it moves the keys: `FocusGuard._tab_in`) in View ›
  Panels, handled in `Shell.handle_key`; kept as parts_open / frame_inspector /
  assistant_open / narrow_side / timeline_folded; `?panels=folded` (`--panels=folded`) opens
  every side folded. `sidefold probe` drives all of it at 1440x900, 1280x800 and 1100x700
  with pictures. `the steps timeline is one strip` (stepsbar, 12-07,
  `StepsBar._build_strip`): a desk's and a tablet's timeline in FrameTimeline, in the
  theme of the moment (`StepsBar.retheme`, BwTheme.FOLLOWS; it was dark in light), a
  scrubber line (`ScrubLine`: the steps a tick each, `_draw_scrubber`, the slider over the
  bricks only in As made and History; its caption) and one row (`Controls`): First, Back,
  Play/Pause, Next, Last (IconButton, line pictures `first|play|pause|last`), the speed
  picker `steps_speed` (its menu the speeds and Play backwards, Reverse's home), Find; at
  rest Edit steps (`steps_edit`) and Done (`steps_done`); Edit steps a mode
  (`is_editing_steps`): New step, Merge with next, Move to step…, Delete step (words where
  `_fit_strip` finds room), `steps_edit_more` (its `edit_menu`: Step earlier, Step later,
  Name the step…, Plan steps, Order) and `steps_edit_done`. The booklet's page tools are
  the Booklet's panel (`StepsBar._build_booklet`, seated in Main's tool column), opened by
  the tool bar's Booklet (`booklet_tools`, Build › Booklet page › Booklet tools; tool bar name `booklet`):
  `booklet_*` and `steps_name`, Page setup… and Print instructions… (`booklet_print`,
  `steps_booklet`). A phone keeps its five and its More. `stepsbar probe` (1440x900;
  PROBE_SIZE=1280x720) drives it dark and light with pictures, the folds' chevrons and Tab. The strip of notices over the model never shows under the
  frame: each note in it is a line of the bell's list (`Main._notes_to_bell`), "Opened Car"
  too. Every desktop window draws a pixel a unit (`Main.screen_factor`), short ones (1280 x 720,
  1100 x 700: 0.92 until shortscreen) and big ones (1920 x 1080: 1.2 until shortscreen) too, so
  the 12 of the layout's words are 12 px; `tools/web/fit_check.mjs` holds the app bar, the tool bar (`tool_bar` in
  `Main._panels_by_name`) and the status line to 44, 40 and 28 points at every desktop size. Simple in the same frame (`SimpleLayer.framed`): the tool
  bar its Turn, Clone, Delete and Fit (`simple_tool_<command>`, run by
  `SimpleLayer.run_command`), the left panel its tray (`Main.lend_simple_tray`), no
  inspector, the empty plate's offer a line of the bell's list; nothing of it floats over
  the model. No bar floats beside the selection anywhere: its acts are the inspector's, the
  tool bar's in Simple, the right-click menu's and the ring's. Every control takes its look
  from the Theme by role (FrameBar, FrameTool, FramePicker, FrameLeft, FrameRight, PanelTab,
  PanelTitle, PanelNote, FrameStatus, FramePage and the containers' roles), no override in
  code. `the frame folds in a narrow window` (narrowfit, 12-07, `src/ui/studio/folds.gd`,
  docs/STUDIO_LAYOUT.md "Narrow windows"): one table of folds, each a zone's (tools, app,
  sides) and the width in units under which it holds: what is made's words (1200), Snap's and
  Turn's names (920), Wall and Roof into More (720); the search 200 saying Search with the History's chevron gone (1200),
  the search its picture (1040), Simple | Full one control (`mode_one`, the mode on now and
  a chevron, both modes in its menu; 1000), Share its picture (960), the menus one Menu
  (900); the side panels 260 (1200), the right column on its rail (1350), the left panel on
  its rail too (800, put back as the window widens if the fold put it there). Under the
  frame's least width (walkfix, 12-10: a 390 window's tool bar stood 702 wide and held the
  whole column, status bar and all, past its right edge) the groups after the six tools fold
  into More (`tool_more`, its menu `tool_more_menu` under it): Steps, Stability, Booklet and
  Render (700), Paint, Clone, Hide and Delete (580), Snap and Turn as submenus of their
  choices (440). `walkfix probe` (PROBE_SIZE=390x844 and 360x740 -- --only=fit) fails the
  window's column or the status bar wider than the window in en/de/fr/es and prints what
  asks for the width, child by child. A bar still
  wider than the window takes its zone's next folds in order until it fits (`Folds.fit`:
  `ToolBar._fit`, `ModelBar._fit_folds` with `row_needs`), so another language or a larger
  Interface size folds sooner, never off the edge. A desktop browser window under 1024
  points is a unit a point like the desktop app (`Main.screen_factor` gives the 720-unit
  scale to the phone's layout alone); before, 933 x 600 was 746 units and its bars ran off.
  `narrowfit probe` (PROBE_SIZE=2200x1600) sizes one window through 760-1100 x 600/700/800
  and 760 x 560 at 1x and 2x, then German, French and Spanish in Full and all four in
  Simple at each width 600 down at 1x (`--langs=de --simple` for one), and fails any
  control of the bars cut or outside the window, any overlap, or bars not 44/56/28; fit_check asks 1024x640@1x, 933x600@2x (in --quick too)
  and 800x600@1x, with every bar control whole on the page. `studio2 probe` checks the zones at 1440x900, 1280x800, 1024x768 and 390x844
  (`--phone`): their sizes, the 14 tools in order, no control over another, nothing but
  the view cube over the model, no words cut or under 12 px, a phone's targets 44, and takes
  pictures dark and light, a part selected and none, and Simple (`--pictures=DIR`).
  `studio3 probe` (PROBE_SIZE=1440x900) holds the inspector and the parts panel to desk.png:
  Position in studs and plates and Rotation in degrees, a box per axis with its letter inside
  and no arrows; a number typed and a drag on the letter each move the part as one undo; the
  Step one stepper; Colour the swatches and All colours; the parts' foot the palette (never
  a part, no +N); the search's words fit its field; the tiles' counts inside their corners.
  Light or dark is one switch for every surface (`BwTheme.set_dark(tree, dark)` calls
  `retheme()` on `BwTheme.FOLLOWS`); the app bar is dark in both
  (`StudioLook.header_theme`). The ring's hint says a key only where it is another word
  than the item's (`BwRadialMenu.key_beside`). On a phone (PhoneShell) the dock along the
  foot is 64 (Parts, Colour, Move, Rotate, Select, Delete, More, `Commands.PHONE_BAR`; the
  control names stay phone_turn and the rest), one of them pressed, the open sheet's, and the
  tool in use inked in the accent and not while a sheet is open (`PhoneShell._in_use`), Share
  at the top bar's right, and no line, bar or toast over the model, upright or on its side
  (phoneparts 2026-12-07). One status line (uxfixA 2026-12-08, uxaudit3 items 1, 2, 9): a
  28-point strip over the dock (along the foot beside a phone's rail; over Simple's tray in
  Simple: `PhoneShell.strip_rect`, `SimpleLayer.strip_rect`), a zone the model's room ends
  over (`PhoneShell.foot_height` holds it, sheets stand on it): what was just said ("Opened
  Car", "Saved", undid…) for 4 s, else `PhoneShell.hint()` (Measure's words while the ruler
  is out), else the facts (`PhoneShell.status_words`, "phone_status", the phone's state
  `said` and `status`); the model's name never gives way to it. Fit is the top bar's after
  Redo on a tablet or a phone on its side (`_share_top`), More's upright; the unsaved dot
  is Save ("phone_save", a fingertip round it). How a finger moves what is selected is said
  there the first two times (`PhoneShell._tell_selected`). In Simple on a touch screen the
  bar is Simple's (`SimpleLayer._bar_owns`, `PhoneShell._run_bar`, `_share_simple`): its
  own Save, Share, Undo, Redo, Fit and line held out of sight (`_into_bar`), simple_undo and
  the rest naming the bar's. At a desk Measure says itself on the status line
  (`EditVerbs.hint`), no pill over the model. Move's arrows, panes and Connect's points
  (`ViewOverlays`, layer 0) draw under the HUD, the outline (layer -1) under them. Probe:
  uxfixa (390x844 --touch; 1366x1024, 1024x768 --touch and 1440x900 by hand).
  Its Parts sheet holds the parts browser (`PhoneShell._mount_browser`). Every phone and
  tablet sheet (Parts, Colour, More, This part, Open recent: `PhoneShell.Sheet`) wears a
  question's sheet look (phonelook 2026-12-07): its face is the touch theme's Sheet role
  (FrameLeft/FrameRight beside the model), SheetHandle grip, DialogTitle and the × a
  question's sheet has (`Sheet.done`, IconButton, tooltip and name Done, still
  `phone_sheet_<title>_done`), rows ListRow, laid out by
  the point in `Sheet.face` and drawn PhoneShell.p(1) to the point; the browser in it brings
  no face (`DockInSheet`, `DockBodyInSheet`, `DockFootInSheet`), and its strip shows only
  chips whole, More… the strip's last chip straight after them, the rest under More…
  (`PartsDock._fit_strip`, places by their twins there; Techniques one tap under it).
  Pictured by bench/results/phonelook-2026-12-07/shots.mjs. To its drawn target since
  phonelook2 (2026-12-07, phone.png and menu.png): a phone's sheets stand on the dock
  (`Sheet._under`), its tools in reach with one up; the Parts sheet's head is the tabs
  Parts, Model and Steps (`Sheet.add_tabs`, `PhoneShell._show_page`: Model lends the
  model tree from its drawer, drawn in the window's units by `PhoneShell.Unscaled`, and
  gives it back as the page or the sheet goes; Steps a row a step, a tap showing the
  timeline there), and its half stop is whole rows of tiles and the colours' line
  (`PhoneShell._parts_half`, `Sheet.half_wants`): two where they leave the model a
  quarter of the screen above the sheet (`HALF_MODEL_LEAST`), else one, and a sheet at
  its half stop cuts the model's room (`PhoneShell.model_room`), so the view frames the
  model above it (polish3, 12-08: the car sat behind the sheet); More is a grid of the
  app's features since uxfixI (see `more as feature tiles`), no Share; and Settings' rows give
  way on a phone's sheet (`ControlsDialog._fit_rows`), so at 150% on a 390 phone it is
  inside the window. Checked by `phonelook2 probe` (`--pictures=DIR`; PROBE_SIZE 360x780,
  430x932, 1024x1366). The leftovers a person met (phonefix, 2026-12-07) by `phonefix
  probe` (`--pictures=DIR`, 390 x 844): the dock without Select, Delete putting back what is
  in hand, a hold's Select more (`row_select_more`) adding by taps until a tap on nothing; a
  part's colours in `PartsBin.part_colours`' fixed order; File's Open cutting a long saved
  name with "…" (`TouchSizing._trim`); Draw a print stacked inside a phone's sheet
  (`PrintEditor._fit_room`). The integrated studio
  is walked as a person builds by `ngint_walk probe` (`--walk=full|simple|phone`,
  `--only=dark|light`, `--pictures=DIR`): a new model, 20 parts from the browser (the first
  seat both settling and snapping in its frame), select and drag, turn and colour by the
  bar, the ring and the keys, Replace, a hinge, the steps, save and open again, Share, a
  picture after each, and checks that nothing of the old frame or twice is on the screen,
  the rail's order and the ring's Delete hint.
- `menus and toolbar` (`src/ui/shell.gd`, `src/ui/toolbar.gd`): the bar across
  the top holds File, Edit, View, Build, Tools and Help, the model's name and
  Account; every command is defined once in `Shell._define` with its words, its
  key (shown beside it in the menu, never answered by the menu: the keys stay
  the app's own) and whether it can be used now — greyed when not, ticked when
  it is a setting that is on. Each command is in one menu (appux371 A7; the
  `palette probe` counts every menu's ids): File: New, Open, Open recent,
  Import (LDraw, Studio `.io`; LDD `.lxf` greyed, not yet), Save, Save as,
  Export, Render… (see [view](view.md)), Clear, Quit. Edit (25 rows) keeps
  the clipboard, the selection, hide, lock, paint and replace; Build the
  steps (Next step, Build steps), Instructions, the sub-assemblies and the
  sections (Exploded view); Help is Keys and the tour, and About, Send feedback,
  the docs, the website, Beta hub (a tester's) and Account are in the app
  menu. A phone's More lists the
  app menu's rows under Help (`Shell.touch_menus`). The toolbar under it: New/Open/Save, Undo/Redo/History,
  the tools, Copy/Paste/Mirror/Select by/Show all, snap and turn step, grid,
  orthographic, fit and three views, Measure, Properties, Timeline,
  Instructions, Render, Parts list — each tooltip its name, key and what it does.
  Narrower than it needs, it folds its least-needed groups (all in the menus
  too); on a phone the file, history and tools stay.
  One name, one command: Edit's Cut is `cut_parts` and the cut-away (`K`) is
  `cut`, which had replaced it, so Edit, Cut sliced the model open
  (`Shell._add` now refuses a second command of a name).
  A key is shown as the binding a press really reaches, written as a person
  writes it (`Shell.key_text`: Shift+Q turns the model, `` ` `` is
  orthographic, `,` Settings; never the engine's "QuoteLeft" or "Comma"). The
  menus can only draw the engine's name for a key, so one it misnames is
  handed the character it then draws (`Shell.menu_accel`).
  Submenus (menufix, 2026-11-27) open 0.08 s after the pointer rests on their
  row (`Shell.SUBMENU_DELAY`), and every pointer move reaches them with a
  speed (`Shell._pointer_moved` on the root window's `window_input`): the
  engine's PopupMenu skips a move whose velocity is zero, which every move in
  the first tenth of a second after the pointer stood still was. A row the
  engine timed, and the pointer left by the menu's side before it opened, is
  woken when the pointer comes back (`Shell._wake_submenus` restarts the
  engine's own timer, `Shell.submenu_timer`): the engine times a row only
  once until the pointer visits another. Open recent reads no model as it
  opens: `ModelStore.recent_saved` counts only the eight
  it lists, each kept by its file's time and size (`_counted`), and they are
  counted 3 s after the start and 0.5 s after a save, removal or rename.
  `submenus probe` (headless, `-- --saves=50`) times each submenu of File,
  Edit and View from the pointer's rest (150 ms bar, no frame over 50 ms),
  drives a straight and a slanted way into it to its third row, a rest on
  Open recent then down to Import, and Import crossed, left by the side and
  come back to; its `--paths` headless are the train's (headless.txt). A
  probe that emits a bar menu's `about_to_popup` to read its rows emits its
  `popup_hide` after (greenreds2): a MenuButton told only the first stays
  pressed and, every frame, opens the title under the pointer, so File,
  Edit and View opened and shut once a frame under this probe;
  `submenus in a browser` (preview_checks
  `submenu`) does the same by pictures and a screencast, 50 models saved.
- `the app menu` (`ModelBar.mark`, `Shell.APP_MENU`): the mark (web/icon.svg,
  drawn from its copy `assets/ui/mark.svg`, which `tools/web/make_icons.mjs`
  writes and `tests/test_mark.py` holds byte for byte) and the app's name,
  first in the menu bar, where the name in words was. It opens About
  Brickworks, Brickworks website, Documentation, Account and, in a browser
  only (`Shell.WEB_ONLY`), Back to brickworks.diy, which takes this tab to the
  site's own `/` (a preview's on a preview). F6 from the model goes to it
  first; Return opens it. Where the bar has no room for the name on one line
  (`ModelBar._fit_mark`), the mark alone, and then the model's name box gives
  way from 200 units to 120 (the Make menu took the 40 the bar had to spare
  at 720 units across). Never on the model, a render or an
  export. `app menu probe` (windowed) checks it first at the bar's left at
  the window's width and narrower to 720 units, the bar one line and the
  bar and toolbar exactly as with the old name in words, the rows, About from
  them, the keys, and every row of it and of Select by running its own
  command after the assistant is turned on (`Shell._fill` gives a command one
  id for good; a menu made again once handed its ids to others).
  `app menu in a browser` (preview check `app_menu`) does it in a browser at
  1280 and 390 wide, reads the mark's colours off the canvas, opens the
  rows from Menu at the right, and follows the mark to the site's header
  (before appchrome, Back to brickworks.diy). Under the studio's frame in a
  browser (12-06) a wide window has no Menu beside Account and no Report a
  bug button: the app's own rows are at the end of Help (`Shell.menu_rows`,
  page state `help_menu`), Find a command and Account being the bar's own,
  and the flow opens Help there; the viewer, Build it and a narrow window keep Menu.
- `one header in every mode` (`src/ui/app_header.gd`, appchrome 2026-11-23):
  the menu bar is the site's header (web/site.css `.site-head`, 60 points and
  a line, `--bg`, the 26-point mark and 18-point name, 44-point controls,
  16/24-point gutters) in the studio, the viewer (`Main._enter_view` keeps
  the bar, plain: no menus or model name), Build it (`BuildMode` under it,
  `Main._under_header`), after Build it's Close, Lay out page
  (`PageEditor` under it) and after its Done, and a phone's top bar
  (`PhoneShell._top`). In a browser (`AppHeader.web_layout`) the mark is
  `app_home`, the site's `/` in this tab (`AppHeader.go_home`), and Menu
  (`app_menu`) beside Account; on the desktop the mark is the menu. In the
  viewer Account opens the site's /settings. Account's feed count sits over
  its corner (`ModelBar._count`), so nothing in the header moves when it
  comes; the header's points are capped so the studio's row stays one line
  (`ModelBar._fitting_pt`), the same cap in every mode. `tests/test_app_header.py`
  holds the numbers to site.css; `appchrome probe` (windowed) opens every
  mode in both layouts at 1280 x 800 and 390 x 844 and compares the
  header's rect, mark and right controls with the viewer's.
- `the studio's rows give way` (wide150b 2026-11-25): no row of the studio is
  wider than its window, in any language at 100% or 150%, and no word is cut
  inside (a cut is at a word, with "…"). The header's menus fold into "…"
  (`more_menus`), the last first, before the row's points drop below a
  fingertip (`ModelBar._fold_menus`); the editing banner's words wrap beside
  Done, measured by what the window leaves it (`LaidOut.offered`); a
  category chip wider than its row is cut at a word with its whole name in
  its tooltip (`PartsBin._fit_chips`); a finger's tile is never narrower
  than its "+N" and a word of its name beside it, so a bin shows a tile
  fewer to a line (`PartsBin._tile_wide`), the "+N" kept at the foot, off
  the picture a finger taps (`ux15_phone_probe --phone` p16); a phone's busy
  line gives way as the desktop's (`StatusBar`); the status bar's hint gives Working its
  place (`StatusBar`, `Working.give_way`); the desktop's step bar stops at
  55% of the window and scrolls (`StepsBar._cap_height`), its Edit steps,
  Instructions and Done on one line where the window leaves the bar room and
  wrapped at its end where not (`StepsBar._fit_ends`, wide366: at 150% in
  de/fr/es the three held the column 322-360 wide in a 300 window), the
  follower's bar walked too (Edit steps off); a phone's step bar
  keeps its widest sign whole (`StepsBar._fit_thumbs`); the bin and colours
  have no least of their own, their buttons and toggles go onto a line under
  in flows, and a wrapping box or label is never narrower than its longest
  word (`LaidOut.hold_a_word`), the colours' "Only parts made in it" one line
  where the window leaves it room (its `whole`); a phone's row drops its words, then shrinks
  its pictures (`PhoneShell._share_row`); a sheet's tiles go fewer to a line
  (`Sheet._fewer_columns`), More's two across where a word would break
  (`PhoneShell._more_columns`); a phone's top bar gives Redo, then Share's
  word, to the name (`PhoneShell._share_top`), and the name is cut again as
  its field narrows (`DocTabs.show_name`). `wide150 probe` (windowed) walks
  en/de/fr/es at both sizes; 320 and 390 wide are laid out as a browser lays
  them out, a phone's, 768, 1024 and 1280 the desktop's (its frame is laid out
  from 760 x 560, reds5), `--phone` a tablet's.
- `one command registry` (`src/core/commands.gd`, cmdregistry 2026-12-06):
  every command once, as a `Commands.Command` record (words, help, icon, key,
  group, run, can, ticked) bound in `Shell._define`, and every place it shows
  listed once in `Commands`: `MENUS`/`SUBMENUS`/`APP_MENU`, the toolbar's
  labelled groups `TOOLBAR` (File, Edit, Select, Place, Transform, Snap, Colour,
  View, Model, Steps), the right-click menus `CONTEXT` (part, group, step,
  empty) and `PART_BY_USE`, the phone's `PHONE_BAR` with `SHORT` words,
  `MORE_TILES`, `SIMPLE`, `SYNONYMS`, `ICONS`. Shell makes the menus and the
  right-click menus, `Toolbar` the toolbar, `CommandPalette` Find a command,
  `PhoneShell` the phone's bar and More; none keeps a list of its own.
  `Commands.faults()` refuses a name no command has, a command in two menus,
  a picture that is not there. Proof: `tools/probe.sh command_parity_probe --
  --places=AFTER.json` here and the same probe copied into a nextgen tree
  (`--places=BEFORE.json`), then `python3 tools/command_parity.py AFTER.json
  BEFORE.json`: 0 commands lost from the menus, toolbar, Find a command or the
  keys, 0 shown under two names (18 were before, among them Same part as
  Select the same part on a part and Select tool as Select on the toolbar),
  every key where it was; the probe also times each menu, the toolbar, each
  right-click menu and Find a command opening (at most 50 ms, its first make
  excepted) and asserts the registry has no faults. `tests/test_commands.py`
  holds the layout's file-level rules.
- `right-click menus` (`Shell.open_context(at, kind)`, `Main._right_click`,
  `StepsBar._input`): in Select with nothing in hand, a right click on a part
  opens the part's menu, on a sub-assembly taken whole (`Assemblies.
  selected_assembly`) the sub-assembly's, on empty space round the model the
  empty space's (Paste, Select all, Show everything, Fit the model, Find a
  command…); on the timeline, the step's (Name the step…, Next step, earlier,
  later, merge, delete, Instructions…). Every row its command's own words and
  key, the Select rows under a labelled line, a picture where the command has
  one, Paint's row the swatch of the colour in hand; made ahead one a frame
  two seconds after the start (`Shell._warm_contexts`). Simple has none.

- `radial menu` (`ui/components/bw_radial_menu.gd` + `.tscn`, the scene
  `scene:ui/components/bw_radial_menu`; its rings `src/ui/radial_rings.gd`;
  mounted by `Main._make_radial`): the right button held still on the model
  for `BwRadialMenu.ARM_MS` (110 ms; the view stops turning with it) shows
  the ring at `SHOW_MS` (230 ms) in that frame, round the press, the hole
  sized round the part's or the selection's box on the screen. Items are
  the command registry's (`Commands.RADIAL`: part, parts, empty, each way a
  command, `Command.radial` its ways; second rings colour, hide, view; `Commands.SIMPLE_RADIAL` in Simple,
  run by `SimpleLayer.run_key`), chosen through `Shell.run` (a colour as
  `PartsBin.choose_colour`, a swatch's press); a lit colour is shown on the
  selection by `BrickWorld.set_painted` and put back. A right button let go
  before the ring shows is the plain right click (the part's menu); a flick
  out of the hole between the arm and the ring chooses by its way unseen;
  the hole or Esc cancel. A finger's long press (260/420 ms) by `_radial_press`
  from `_unhandled_input`'s touch, the camera let go of the finger; lifted
  in the hole the ring stays up (sticky). Menu key / Shift+F10:
  `_radial_by_key`, arrows step round, 1-8 and the keypad choose, Tab goes
  round, Return chooses, Backspace back a ring, Menu again = More. AccessKit:
  the ring ROLE_MENU, each item a focusable ROLE_MENU_ITEM named by its
  command's words. `radial menu probe` (windowed, 1280x800, `--pictures=DIR`)
  and `radial_menu_phone_probe` (390x844, by finger) prove it; their
  pictures are the lead's sheet.
- `the bell's notices` (`src/ui/notices.gd`): what used to be a banner or a
  toast over the model (the challenge, the tour's offer, a model kept from
  an autosave, an update, "Opened Car") is posted by id with its one action
  (`Notices.post`; a repost replaces); the frame's bell opens the list
  (`Notices.open_list(bell)`, a BwPopover in the menus' look) and draws its
  dot from `Notices.unread()`. Signed in, the feed's count is the bell's too
  (`ModelBar.show_feed_count`: the count pill over the bell in the dot's
  place, and a "N new in your feed" line, `FEED_NOTICE`, whose Open opens
  /feed); Account shows the face alone (uxfixC: news had two places, "22" on
  Account beside the bell's dot). `brickworksState.feed.bell` says
  "Notices · N" (follows_flow), `.account` "Account". `uxfixc probe` checks
  it. Honours (featuredtell, APP_UX16 F7): when feed_count's `notifications`
  moves, `AccountPanel._ask_honours` asks `op=notifications&most=5&lang=` once
  and `tell_honours` posts each unread group whose newest line is a level
  reached or a model featured or picked (`honours_of`, pure) as
  `honour_<model>` / `honour_achievements`, the server's own words, Open and
  the trophy; the same words again leave it as it was (seen stays seen), a
  group read since is dropped, Open opens its page and POSTs
  `op=notifications_read` ({model} or {achievements: true}). `featuredtell
  probe` (windowed, `tools/probe.sh featuredtell_probe --pictures=DIR`, and
  `PROBE_SIZE=390x844` for the phone's Menu row) checks it on a canned
  answer and pictures the list dark and light. A bell row's Open stands at
  the right of its words' first line and the words wrap beside it at every
  width (`NoticeRows`: the row beside the words wherever it takes no more
  than half the line; a long line dropped Open onto a line of its own at 390
  and at 1280, backpolish), and the list is as wide as the window has room
  for, 340 at most (`Notices.open_list`: at 320 it ran past the window's
  edge); the probe checks it each run (run it at PROBE_SIZE 320x640,
  360x800, 390x844 and 1280x800). `menus2 probe` (windowed, `PROBE_SIZE=1440x900
  tools/probe.sh menus2_probe --pictures=DIR`) pictures every top menu, the
  menu on a part and on empty space, the search and the list in dark and
  light, and checks every menu is 300 wide with 30-unit rows, every command
  in exactly one of the six menus, and a notice's act and replace. The one
  command with no menu row is Notices, whose home is the bell
  (`Commands.BAR_HOMES`; a phone's Menu holds its row, `Shell.app_rows`);
  `tests/test_commands.py` holds every command Shell adds to a menu row or
  such a home, as `Commands.faults()` does in the radial_menu, cmdwords and
  menus2 probes.
  A menu is placed by its face, the panel it draws (`BwMenu.face_of`), never
  by its window, which the engine grows round the face by the e3 shadow's
  room (28 left and right, 14 above, 42 below): TouchSizing lays a finger's
  menus by the face, and the face, not the window, stays inside the screen
  (loose410). `menuface probe` (windowed, `tools/probe.sh menuface_probe
  --pictures=DIR`, 1280 x 800) and `menuface_phone probe` (390 x 844, a
  phone's layout) open the app's menu, File, the tool bar's Snap choices,
  a right click at four places and, on a phone, File's Open by a pointer and
  by a finger, dark then light, each face at its opener's foot or where
  `TouchSizing.beside` puts a menu its size; on pre261 1c768d071 the mark's
  menu stood 4 right at a desk (BwMenu pushed its window in) and a phone's
  menus placed at a point 28 right and 14 down. Laid out for a finger a
  menu shows no keys (`Shell._show_key` under `Phone.on()`), each row is a
  fingertip tall by room round its words (`TouchSizing._spaced`), and a line
  between groups keeps the desktop's room round it, a point thick in the
  theme of the moment (it was a fingertip's empty row); the same probes
  read both. Settings is Ctrl+, (Cmd+, on a Mac; none in a Mac's browser,
  whose Cmd+, is its own), shown so in Tools; the bare comma still opens it.
  Errors take one pattern (uxfixE, `ModelBar.trouble`): a sentence of what
  went wrong and the way on, kept in the bell (by id, with its action), on
  the status line for 30 s, and inline where it happened: a model link that
  leads nowhere (`--model=`, the page's ?model=, a copy's 404) says "There is
  no model at this link." with See the gallery and opens the bell's list
  itself; it makes and names no tab: the window keeps what it had open (its
  other tabs too), or a first visit's plain new model Untitled
  (`Main._link_led_nowhere`, polish5); a file that is not a model
  says "“name” is not a model Brickworks can open." with Choose another file,
  and Open comes back with it at its head (`OpenDialog.trouble`,
  `ModelBar.not_opened_words`); offline (`src/net/online.gd`: the page's
  online/offline events, and every answer to a request of Brickworks through
  `PageFetch.ask`) shows the app bar's Offline mark before the bell and the
  bell's line with Retry. `uxfixe_err probe` (windowed, `PROBE_SIZE=1440x900
  tools/probe.sh uxfixe_err_probe --model=res://models/not_a_model_zz.ldr
  --pictures=DIR`, `--light` too) checks all three against a stand-in server.
- `find a command` (`src/ui/command_palette.gd`, `Shell.palette`): Ctrl+K
  (Search commands and parts; the app bar's field opens it under itself,
  `open_under`), or Help, Search commands and parts, opens one popover in
  the menus' look with the keys in it.
  Typing filters every command by the words of its name and of its menu
  (each word typed begins a word there, or is inside the name; at three
  letters a word of its tooltip): "same colour", "turn left", "xray".
  Words are compared lowered with their accents off (`words_of`,
  `PartWords.plain`): German "stabilitat" finds Stabilität prüfen. Nothing
  found says so in the language, the typed words in their place ("Kein
  Befehl und kein Teil hat die Wörter „…“."). In a browser, words that come
  as text and not as keys (dictation, the emoji picker, a check's
  keyboard.type of ä) reach the field: `src/boot/shell.html` hands each
  `beforeinput` insertText on Godot's IME element to Godot as an IME's
  finished words (uxaudit9 #3: "Stabilität prüfen" came in "Stabilitt
  prfen"), after a stand-in for the key a composition begins with (keydown
  "Process", keyCode 229), which Godot drops at a composition's start in
  place of the last key it holds unheard (lastletter: without it the letter
  typed just before the words went when both came within one frame,
  "Ll1704 qr" saved as "Ll1704qr" 2 of 3 with frames 160 ms apart).
  `palette_flow.mjs`'s German part types it at `?lang=de`, 1024.
  Each row says its key and its menu ("Edit › Select by"); one that cannot
  be used now stays, greyed, saying why (`Shell.why_not`, `Command.needs`),
  and Return runs nothing. Return runs the lit row through `Shell.run`, as
  its menu row does; Up, Down, Page Up and Down move; Escape puts it away.
  The last eight run from it come first (`ShellPrefs` `palette_recent`).
  It opens 24 units under the top of `Shell.model_area`, in the middle of it
  across, wholly in the window, and never moves while it is open; its list
  holds as many rows as the room under it does, up to ten (`_rows_room`),
  and its foot is two lines whatever it says, so its first open is measured
  right (palfix: in a browser it stood at the window's top, over the menu
  bar, as tall as the window). One row is lit: the pointer lights the one it
  is on (`_on_list_input`), and the Tree draws no hover of its own. A part's
  number or name lists the part under the commands, three at most, only
  where its name or number has every word typed and of those the ones with
  most words whole (`CommandPalette.named_by`: "mirror" lists Hand Mirror,
  no spoon by its keyword); the key column is as wide as its keys, the names
  as wide as the widest of them while the middle column keeps 28% of the row
  (`_fit_columns`), so a name is cut only past that; no tooltips over rows
  (the foot says the lit row's words); one row and no scroll bar beside it.
  `palette probe` (windowed, 1280 x 720; 1400 x 900 by `PROBE_SIZE`) walks
  every command in `Shell._commands`: typed by its words, reached by Down,
  Return hands exactly it to the run (a stand-in, so no file dialog,
  browser or network) or, greyed, nothing; Render opens for real in five
  presses (Ctrl+/, R, E, N, Return). It also checks no command in two menus
  (none excepted: Instructions… is in File › Export alone since greenreds2,
  and Find a command names that row), Edit at most 25 rows and 63% of the window, and the menu on a part's
  Duplicate, Replace, Select the same part and colour, the step moves and
  Swing on its hinge (`swing`, J), each run from the menu; and the box's
  place on its first open and as rows change, rows of one height, its height
  as the keys go down, the pointer's row the one lit, the parts "mirror"
  lists and a long part name whole. `palette in a browser` (preview check
  `palette`) drives it by keys in a browser (`brickworksState.palette`, its
  `rect`, `room` and `floor`): in the window and under the toolbar at its
  first open and every later one, the pointer lighting the third row.
  Pictures in a browser at 1280, 1920 and a phone's 390:
  `bench/results/palfix-2026-11-27/palette_look.mjs`.
- `tool modes` (`EditVerbs.mode`): Select (the default) and Place (a part in
  hand), and Move, Rotate, Hinge, Clone, Paint, Hide, Delete — a click on a part
  does that tool's one thing to it, or to the whole selection when the part is
  in it (`EditVerbs.click`). Move and Rotate first pick a part out that is not
  selected, its handles on it (`handles on the selection`); a click on it again
  picks it up or turns it a turn step, as before. The tool in use is lit on the toolbar and ticked
  in Tools. Only Place shows the ghost; a part carried by a drag, Move or Clone
  shows its own. `V` is Select, `Q` Place; `Esc` closes whatever is up and goes
  back to Select with nothing in hand, in one press.
- `properties panel` (`src/ui/inspector.gd`): in the right-hand column, under
  the model tree (`docked panels`); View, Panels, Properties with the column folded,
  or showing the assistant, opens it on them (`SideDock.of`). Nothing
  selected, it is its header and the floor alone ("nothing selected",
  `Inspector.is_idle`) and the tree has the column. With a part selected it
  is as tall as all it holds (`PanelStack.keep_whole`), the tree giving back
  room: at 1280 x 720 every field is in sight, where in the left column it
  showed X and Y and the rest behind a scroller (appux371, 2026-10-30).
  Probe: `columns_probe`. One part: its name, LDraw and BrickLink numbers, its colour by
  LDraw's code and name, "4 Red" (`PartWords.colour_coded`, a phone's Properties:
  `PROBE_SIZE=390x844 tools/probe.sh lduinspector_probe -- --phone`), LEGO's name and
  number, BrickLink's and Rebrickable's; X, Y, Z in LDU where the part stands in the
  world (Y up, the model's lift on it; the line's own numbers are the studio inspector's
  LDU) and its turn in degrees, typed over or stepped to move or turn
  it (refused and put back where there is no room); what it is joined to
  (up to 500, counted 4 ms a frame, `FramePace.LIGHT_US`, the first 2 ms on
  the click, and given up when another part is shown, `Inspector._count_joined`;
  at half a frame from 12 ms a slice it held frames of up to 97 ms; a part of many
  boxes is asked a piece of its faces at a time, `SelectBy._joined_to_paced`,
  since 10030's 6 x 12 plate asked whole was one frame of 130-370 ms, and the
  sideways table a count that may reach every part builds is built between
  slices, `SelectBy.sideways_paced` (20 ms in one frame on 6685-1); "Joined to …
  other parts, directly or through others" holds its line until then, wrapped
  as most counts are, so Joined, Lock and Hide stay put: on
  the click it held 10030's window 1.2-1.7 s, and Simple's way back to Full as
  long; `clickfast_probe` (headless) times five clicks on 10030-1, 6685-1,
  5972-1 and Orthanc to the next frame under one, reads the line against a whole
  look on the spot, holds every frame after the click's, of the count and of the
  steps, to one (16.7 ms of the main thread's time on a CPU, from
  /proc/thread-self/schedstat, each said beside its time in all and the load)
  and the buttons where they were, and switches parts
  mid-count; `simple_switch_probe --case=models` reads it after the switch),
  which way its studs face, its sub-model, its step in the instructions (models
  of 600 parts or fewer, worked out 4 ms a frame from once the click's frame is
  drawn, `Inspector._plan_steps`: on the click, the first click after each edit
  held 6685-1 and 5972-1 80-110 ms. `Instructions.plan_paced` plans a copy
  taken a slice at a time, `BrickWorld.copy_paced`: read from the model itself
  across frames, a part deleted under it was a script error, and so was a
  cancel, an untyped [] handed to an Array[Step]) and whether it is locked;
  Joined, Lock, Hide. Several:
  how many of what, the colours, the size in studs and bricks, the group's
  corner to type over. Folds to its header; scrolls when the column gives it
  less room than it needs. Asked for from a part's actions or its More
  (Shell `show_properties`), its place and turn are scrolled into sight
  (`Inspector.show_place`): a tablet's drawer, 1024 x 768, has it over the
  colours with Z, Turn, Tilt and Roll under its fold, and phonewalk's typed
  turn tapped the bar under it three runs of three (smalls4 item 6). Probes:
  `typedturn_probe` (tablet) and `typedturn_phone_probe` (phone): the brick
  tapped, held, Properties tapped; Turn in sight, a tap gives it the keys,
  15 typed and Enter turn it 15°.
- `properties under the bin` (`Inspector.compact`, `Main._bin_props`,
  2026-10-30, docs/APP_UX2.md gap 5): where the columns take turns (a
  laptop's 1280 x 720 and 1400 x 900, and 1920 x 1080), opening the properties folded the bin
  and the bin folded them, so a part put down and typed to its place, and the
  next one, cost a rail click each way. A second, compact Properties sits
  between the bin and its colours (`PanelStack.keep_whole`), shown only while
  something is selected and the full one is out of sight (`Main._fit_bin`:
  `_columns` "turns", or "wide" with the right column folded or on the
  assistant; roomfit, 2026-11-05): the selection's name in
  its header, its colour by name, X, Y, Z three across and Turn, Tilt, Roll
  under them (Hinge and Meet when they apply), the same typing as the full
  one. A colour clicked in the bin's colours under it paints the selection.
  **More** runs `show_properties`, the full one down the right. Its boxes are
  published as `prop_x`… and `prop_colour`, `prop_more` while it shows (the
  full one is folded then), so a flow types into whichever is in sight.
  Probe: `laptop_probe` (1280 x 720 and
  PROBE_SIZE=1400x900: five parts from tiles in sight, each selected and
  typed to its place, the first turned and painted, 0 rail clicks, 12 parts
  or more in sight, the model's 60%); `columns_probe` checks it after the
  Parts rail brings the bin back.
- `docked panels` (`src/ui/panel_stack.gd`, `src/ui/side_dock.gd`,
  `Main._fit_panels`, 2026-10-30, appux371's A10): the left column is the
  parts bin with its colours under it, as Studio keeps its parts palette down
  the left, as many tiles across as the model's share leaves room for
  (`Main._fit_bin`, `PartsBin._tiles_across`: six at 1280 x 720, five at
  1100 x 700; where both columns show, seven at 1400 x 900 and eight at
  1600 x 900 with the right column folded, four while it is open; four at the
  least and on a phone; the grid's scroller never takes the grid's width as
  its least, or a bin once seven across never narrowed and was cut off at
  the column's edge);
  the right column is the model tree over the properties, as
  Figma, Blender and Onshape keep the inspector on the right, with the
  assistant as a tab beside them (`SideDock.share_edge`: the two rails one
  over another in one strip, one of the two showing; opening one while the
  other shows swaps them where they stand). In one column with the bin the
  tree and the properties left it 8 parts in sight at 1280 x 720 and the
  properties X and Y. The colours are as tall as the column says, and never
  fill it (`PanelStack.never_fills`: a phone's drawer, with no bin, had the
  colours at 995 of its 1558 units and one row of the tree in sight)
  (`PartsBin._fit_palette`: 14% of it, two category rows from a 700-unit
  column; under that, on a desktop, a row and a half of colours and one
  row of categories, so a laptop's 1280 x 720 has four rows of six parts
  in sight), so a part taken into hand moves the parts grid's foot and never
  the palette. In the right column a choice never moves the split: with
  nothing selected the tree has the column (`PanelStack._filler`); the first
  time the properties fill they get only the room under the tree's last row
  (`Outliner.spare_height`, `PanelStack._first_fill`), and from then on, or
  once a bar was dragged on any visit (`PanelStack._split`), the tree keeps
  its height and the properties the rest. Taking the tree's height to show
  every field (`keep_whole`) moved a chosen row 128 to 557 px from under the
  pointer and a double click then opened its parent (tdcheck); the
  properties under the bin, where nothing else is, are still kept whole.
  The bar between two drags the height of the one that does not fill. Every
  stacked section folds and sizes one way (panelfold, 2026-11-13,
  `PanelStack.Head`, `PanelStack.Bar`, `PanelStack.Fold`): one header (a
  chevron, the name, its count or state; a click, Enter or Space folds it to
  that header, its tooltip and screen-reader name saying Fold or Unfold; the
  row itself, pressed too, named for the section it heads with what that is,
  smalls6: unnamed, the four headers failed a11y_names_probe), and
  one bar between two open sections (the resize cursor, a grip lit on hover,
  laid over the line and taking no room on a desktop, a 44-point handle in a
  strip of its own on a phone; never a section under its header and a row,
  nor the filler under its header and a row, nor Colour taller than all its
  swatches; a double click puts the split back; Tab reaches it, the arrows
  move it). Colour folds to the column's foot naming the colour in hand, the
  bin taking the room; dragged up it covers most of the bin, its swatches
  flowing into the room (`colour_height`, the column's own height until
  dragged; `colour_open`, `bin_open`). With every other section folded the
  colours have the column (`never_fills` holds while another is open). In a
  phone's drawer Colour gives what the tree and the properties need at their
  least, its foot never past the drawer's (`PanelStack.room_for`). View,
  Panels, Colour folds it; View, Panels, Reset panel layout
  (`reset_panels`, `PanelStack.reset`) puts every section back. At a desk the
  studio's frame stacks nothing (studio2): those columns are made and out of
  sight, so there View, Panels, Colour opens the left panel on Parts, its
  palette at the foot, ticked while it shows, and Reset panel layout
  (`Main.reset_frame`) opens every side at its first width, the left panel on
  Parts (apphunt3: both acted on the hidden sections alone). Probes:
  `panelfold_probe` (1280 x 720, the frame: Colour, the Model page whole,
  Reset; PROBE_SIZE=1920x1080) and `panelfold_phone_probe` (390 x 844, the
  drawer's stack). The tree
  comes out of its fold once, the first time a device has the right column
  (`right_column`): folded, the column was an empty Properties. The model's
  part of the window is what is left, with nothing over it but the view cube:
  the tree and the properties floated over its top corners, where clicks
  meant for a part landed on them. The sub-assembly banner and the offer to
  seat old parts are in a strip above the model (`Main._notices`), not over
  it. The panels that work on the model as it is seen (Build, Motions…; Tools,
  Simulate mechanism…; Make, Cable, hose or chain…; Tools, Colour the hidden
  parts…; View, Stress's legend) are in one more column, beside the model's on
  its left (`Main._tool_column`), shown while any is open: opening one folds
  the parts bin and closing the last puts it back, and where nothing folds
  the view steps back so what was in sight stays in sight
  (`Main._keep_in_sight`). At (12, 48) over the model, and Stress's under the
  view cube, they covered the parts a person clicks (keys3): `panel_room_probe`
  turns round a model at 24 views with each open, and `flex_room_probe` and
  `simulate_probe` do the same for theirs. On a touch screen held upright
  (a phone, a tablet upright) the column is a sheet under the model
  instead, and beside it again as the screen turns (`Main._place_tool_column`,
  `Main.PHONE_SHEET`): beside it, a panel sized for a finger ran the layout
  past the screen's right edge (Simulate's took the model off a 390-point
  phone, Colour the hidden parts' its buttons off a 768-point tablet). On a
  tablet on its side it goes under the model while beside it would leave the
  model under `MODEL_LEAST`, reckoned from under it at the width it stood
  beside (`_tool_beside_across`, not Simulate's 360), and it moves at most
  once a frame: rel-m405's dialogs_1024 had Colour the hidden parts, about
  680 points wide, go under and back beside for ever in one frame after
  Sign out, and the wasm trapped. Proved in the web build only
  (`tools/web/dialogs_flow.mjs --sizes=1024x768` on a local export behind
  `relay_server.mjs --static`, .env sourced): headless, the column never
  crowds the model. Its
  panels are kept to the screen's width there, and beside the model on a
  touch screen to what the rest of the row leaves (`Main._fit_tool_panel`:
  words wrapped, rows let flow and pictures narrowed, `TouchSizing.fit_panel`),
  and the hint pill sits above the
  sheet; beside the model
  on a touch screen it ends above the foot's row of tools, and the pill is
  over the model's room, not the column; `dialogs_flow`
  says "0 off the screen" for Colour the hidden parts at all four sizes.
  On a tablet the parts panel, down the same side, is put away while the
  column shows and given back as it goes (`PhoneShell.dock_toggled`, as the
  model tree's drawer does): Colour the hidden parts' Close was under its
  Done; and the notices strip is kept in from its own edges, not the
  window's (`PhoneShell._lay_beside`), which counted the column twice and
  ran the layout 28 units past a 1024 x 768 tablet's edge (dialogs_1024,
  uifix). `tools/probe.sh tablet_fit_probe` (1024 x 768, the tablet's layout
  made in a window): the parts out, the browser's warning up and the app
  busy, the panel opened, the layout no wider than the window, no line of
  it narrower than its longest word, the busy line's Cancel clear of the
  foot's row, its Close tapped by a finger and put away. Both columns show at
  once from about 1350 points across (a 1366 x 768 laptop's, 1400 x 900,
  1920 x 1080), wherever both fit with the model keeping half the window
  (`Main.BOTH_SHARE`, docs/APP_UX.md A10, roomfit 2026-11-05): the bin gives
  the right column its room while that is open (four across at 1400 x 900;
  with the bin six across the model had 41%), and takes it back when it
  folds (the model's 55%, `WIDE_SHARE`). The assistant turned on opens there
  as the right column's tab, beside the bin. Narrower (1280 x 720, 1100 x 700)
  the model keeps 60% of the window's width (`Main.MODEL_SHARE`, what
  `tools/web/fit_check.mjs` asks of a laptop's window) and the columns take
  turns, opening one folding the other side's (`Main._column_opening`, the
  assistant folding the bin), and a part put in hand (Q, the bin, the
  eyedropper) brings the bin out (`Main._bring_out_bin`). A first visit opens
  on the bin, the right column folded to its rail (`properties_open` off);
  the Properties rail brings out the tree and every property, folding the bin
  where they take turns. With a part selected the bin has its place, turn and
  colour under it as well (`properties under the bin`), so building needs
  neither rail. On a phone or a tablet they are drawers, as before: the drawer down the
  left holds the tree, the properties and the colours, and there is no right
  column. Each rail carries its icon and its name ("Parts", "Properties",
  "Assistant"), tinted with the accent down its edge while folded, and
  switching is one click on it. The tools' column (Stress, Simulate, Motions,
  the hose tool, Colour the hidden parts) takes its room out of the bin's, not
  the model's (`Main._tool_room` in `_fit_bin`): beside Stress the bin is
  four across at 1280 x 720, where it kept six and ran the row past the
  window. And the model keeps its least room, 440 units (400 px at the
  smallest the interface is drawn): where both columns show, one opened beside
  the other and the tools' column that would leave it less folds the other
  side's, as where they take turns (`Main.MODEL_LEAST`, `_room_beside`, in
  `_column_opening`; at 1400 x 900 the bin, Stress and the assistant together
  left it 393 px). The tools' column opening beside an open bin keeps the
  bin, narrowed, while the model keeps that least; the right-hand column
  folds first where that keeps it, and the bin only where even that leaves
  too little; closing it puts back what it folded (`Main._tool_column_shown`,
  `_room_with_bin`; binstay, APP_UX9 #2: it folded the bin every time, and
  round eight's walk lost the bin it was picking from as Stress opened).
  On a tablet on its side the tools' column goes under the
  model while, beside it, it would leave the model less than that, with a
  drawer or the parts out, and back beside it when they go
  (`Main._place_tool_column`, `_tool_crowds_model`): Stress and the
  assistant's drawer left a 1024 x 768 tablet's model 233 px. Nothing the
  person opened is put away for the room. From under the model the column is
  reckoned as wide as it would stand beside it now (`_tool_column_beside`:
  its panels' least, frame, scroll bar and the row's gap), never kinder than
  beside; it is placed on the model's room's own resize (`_over_model`, which
  `_model_rect` reads), and moves at most once a frame. Reckoned at 360, More >
  Colour the hidden parts on a 1024 x 768 tablet went under and back without
  end and the live site's tab crashed (rel-m401, "Message queue out of
  memory"; partmaker, signoutfix); placed on the model's column's resize, it
  read the room before it was laid out and stood beside a model 322 across.
  `toolcolumn_settle_probe` (windowed, 1024 x 768 laid out as a tablet's
  browser) opens Hidden colours from its command, then Simulate in its place:
  each settles, and the column never stands beside a model under its least.
  `tools/web/dialogs_flow.mjs --sizes=1024x768 --only=rest
  --rows=hidden_colours` is the same on a web export. `timelinefit_probe` (APP_UX6
  timelinefit) opens them in two orders at 1280 x 720 and 1400 x 900, and
  `timelinefit_tablet_probe` the tablet's own at 1024 x 768, and reads every
  control along the window's edges inside it. Probe: `roomfit_probe` (1280 x 720,
  1400 x 900, 1600 x 900 and 1920 x 1080 in one window, made each size in
  turn: 24 parts in sight at the first and 40 at the rest, the selected
  part's boxes with the bin, the assistant beside the bin from 1400 px with
  12 parts or more, nothing in the bin's column wider than the column, the
  model half the width or 60%), `columns_probe` (1280 x 720: 24 parts in
  sight with the bin open, every property with theirs, the model's 60% at
  every step) and `columns_saved_probe` (a layout kept before the right
  column). A folded column's
  content is hidden, not clipped: its fields cannot take the keys and the
  page is not told its buttons are there. The 3D view is centred on the
  model's part of the window, and glides over as a column folds or opens
  ([view](view.md)'s `centred on the model's column`).
  `Main.model_cover()` samples a 12 x 8 grid over the model and says
  what a click at each point would reach instead (the app's own list of
  panels, and any control on any canvas layer that takes the mouse);
  `roomfit_probe` (nothing but the view cube over the model), `flex_room`,
  `panel_room`, `split` and `handles` call it, and
  `tools/web/fit_check.mjs` reads it on the page (`window.brickworksLayout`,
  asked for with `brickworksAskLayout`). From a build that publishes only
  centres it works the model's rectangle out from the rails and the toolbar,
  so it fails on a build with floating panels.
- `phone layout` (`src/ui/phone.gd`, `src/ui/phone_shell.gd`, 2026-10-23): on a
  phone the app was the desktop shrunk (walk180 P1: 14-point buttons, 9-point
  swatches, a drawer over half the model, "right-click" and "Shift-drag").
  `Phone.on()`, decided once at start: the web, a touchscreen, the main
  pointer coarse with no fine one, and the screen under 600 points in its
  short direction; a touch laptop and every desktop keep the desktop layout
  to the pixel. And any browser window a phone's size (short side under 600
  points, long under `Phone.PHONE_LONG`, 1000), whatever points at it: the
  desktop drawn there was 0.54 of a pixel to the unit at 390 x 844 (a 9 x 15
  mark, six-pixel words) and ran off the foot at 844 x 390 (phone,
  2026-10-30); a laptop's 1280 x 590 keeps the desktop. Then
  `Main._dress_for_phone` puts the menus, toolbar, key strip, status line
  (shown only while busy, over the foot's row: under it, its Cancel was
  where the row took the finger) and view cube away, and `PhoneShell` lays out in
  points (`Phone.px`, about 1.85 units a point at 390): along the top the mark
  (`phone_app_menu`, published as `app_menu`: the desktop's app menu dropped
  under it, About to Back to brickworks.diy), the model's name, the
  assistant's spark while it is on (`phone_assistant`, View, Panels, Assistant: its
  drawer's rail shows only while it is open, so a phone that turned it on had
  no way to it), Undo and Redo (the name field gives way to them down to 80
  points, and past that Redo leaves the bar for More's Edit: at 150% a
  390-point phone's Redo was half off it, `PhoneShell._share_top`); "Show the assistant" opens its drawer, as it
  says, the screen's width less its rail, sized for a finger and scrolled
  whole (`ChatPanel`) where it is taller than the room; both drawers stop
  above the row of tools (`SideDock.set_phone_rail`'s foot), and Fit and the
  line over the model step aside while one is open; along the foot one row,
  Parts, Colour (the colour in hand), Turn, Tip, Select (lets go, as a right
  click), Delete (the selection, else the Delete tool) and More; a line over
  the model in touch words (what was just said, `Phone.touch_words`, or what a
  finger does now; one line on a phone held sideways); Fit in the corner. Sheets from the foot: the parts bin
  (Main's own, `PartsBin.zoom`, a finger's drag scrolling it), half the
  screen, its handle swiped to the whole screen or away, gone with a pick.
  A swipe begun anywhere on a sheet's head moves it: on the Parts sheet's
  search, which fills the head's middle, a finger's press is held until it is
  a tap (`FlingScroll.DRAGS`, as a field in a list is held), and on Done or
  More's Settings and Account the press is let go past a tap's wobble
  (`Sheet._button_input`, `NOTIFICATION_SCROLL_BEGIN`), so the lift closes
  nothing. In rel-m379 a swipe on the search focused it and left the sheet
  half (phone_flow "its handle swiped up", sheetswipe; the probes swipe by
  the grip strip above it, which still worked).
  On a phone on its side (wider than tall, not a tablet: `PhoneShell.side`,
  decided again as it turns, phonesizes) the row is a rail down the right
  edge, its seven tools laid out by one rule for every short window
  (`_lay_rail`, railfit): every picture whole at 100%'s 24 points and every
  word whole, each button laid out the first of `RAIL_MODES` that fits down
  the window: "over" (picture over word, one or two columns, as at 100%),
  then "beside" (picture beside word, a fingertip tall, up to `RAIL_MOST`
  columns); only where neither fits, or the rail would leave the model
  under `MODEL_LEAST`, "alone" (pictures in fingertip cells, 48 x 44
  points, up to four columns, each still named for a screen reader and by
  its tooltip). Each column as wide as the longest word in the language
  shown plus `RAIL_AIR`; each button's height read from the button with its
  full picture and word (`_rail_cell_for`: an estimate came out 10 points
  short, and `_share_row` shrank every picture to 21 points at 100%). Laid
  out again whenever the window changes with the points to the unit kept,
  as Settings, Interface size does, and when the language changes. Colour's
  swatch and More's dots are drawn at the button's picture, as big, over or
  beside its word (`RowPicture`). livereds373 shrank one column's buttons
  to fit at 130% and 150%: its pictures were specks and Colour's swatch lay
  over its word; before it, More lay under the window's foot (app_a11y at
  844 x 390). `railfit_probe --phone` reads 844 x 390, 667 x 375 and
  932 x 430 at 100-150% in en/de/fr/es and prints each case's mode. And
  the sheets stand beside the model as a tablet's panels do: Parts on the
  left, Colour, More and the rest against the rail, each as wide as
  `SIDE_PHONE` where the model keeps `MODEL_LEAST` (423 points at
  844 x 390); the model's room, the line and Fit are what the rail and the
  panel leave (`model_room`, `rail_width`, Main's `PhoneRailRoom` spacer);
  pre261 laid the row along the foot and Parts over the whole screen, 22%
  of the model in sight. Simple on its side puts its tray in a column down
  the right (`SimpleLayer._side`, `SIDE_TRAY` 232 points, its colours,
  groups and parts bottom-aligned for the thumb) where the column fits the
  height, else along the foot as before; the model 52% in sight at
  844 x 390 where it was 32%. Under `PartsBin.SHORT_SCREEN` (500 points
  tall), or given under `SHORT_ROOM` (400 points) of its own height (a half
  sheet on a 667-point iPhone SE gave it 277: no whole row of parts, the part
  a search found first under the foot and not tapped; devicewalk2,
  2026-12-03), the bin is `short` (`_lay_short`, decided again as it turns):
  Prints and List at the top of its list (`_place_foot_buttons`), the status said only where
  no row is listed, parts, constructions or palettes (`_fit_foot_line`,
  `_first_row`: Techniques' two-line status cut an SE's first construction),
  and the chips' window as tall as the shelves' rows and no taller: where
  pre261's chips and four status lines left a sliver, a whole row of parts
  under the search and the chips at every phone size (`sizes_probe
  --only=parts`, `bin_list_top_probe`). The shelves wrap under the search
  short as everywhere (`_fit_shelves`), each whole in the chips' window and
  a drag of the sheet's list from sight: the short layout once put the chips
  in one line beside the search that a finger slid sideways, and at
  390 x 844 Techniques, Fits and Like this lay past the screen's edge, so
  bin_flow's tap on Techniques at 557 showed nothing (rel-m374 held;
  binphone). A new list is held at its search, or lower by as little as
  shows its first row whole where the search, the shelves and a row are
  taller than the list (`_search_top`: a short sheet at 130% or 150%, a phone
  on its side), but at the search while it is typed in; a chip a finger
  presses ends the typing (`_end_typing`). `binshelf_phone_probe` lays
  375 x 667, 390 x 844, 430 x 932, 844 x 390 and 667 x 375 at 100, 130 and
  150%: each shelf whole in the chips' window, unscrolled, and brought whole
  into sight by a drag of the list after a tap on More where folded (each in
  sight or folded behind a More in sight as the sheet opens), the head's
  buttons one height, Techniques tapped
  where a finger sees it lists "window in a wall" with its first
  construction whole, the first row of parts whole above the foot after a
  search, and with the keyboard up at 375 x 667 and 390 x 844. The first
  Parts a finger opens draws the sheet, its search and chips in one frame
  and its tiles in the next, their room kept under the chips so nothing
  shown moves and no second page is made while they wait
  (`PartsBin._first_shown`); later opens show the tiles already laid out,
  in one frame (`sheetspeed_probe`: 2 frames the first time and 1 after,
  none over 33 ms of the main thread's own, the search and chips still;
  PROBE_SIZE=430x932, 844x390 and 820x1180 by hand). A sheet from the foot stands on the screen's
  foot, taller than asked where what it holds needs more, up to the whole
  screen, and back down when it needs less (`Sheet._place`, on every change
  of its least size): it was placed from a fixed top and grew down past the
  screen, keeping the 1,800 points its wrapped status asked on its first
  frame, so the bin's Prints and List sat at 801 on an 844-tall phone and
  its whole foot under a phone on its side (rel-m226). On a phone the
  search stands in the Parts sheet's head before Done (`PartsBin.set_head`,
  `Sheet.head_for_field`: the title hidden, the sheet dragged by its grip
  over the row; put back in the bin before `PhoneShell._rebuild` frees the
  sheet), kept in place as the list scrolls: in the list it scrolled away,
  cut in half under Done at 390 x 844 150% and gone above the chips at
  375 x 667 150% (binsearch150). The sheet has one scroller, the list: the
  chips sit at its top and scroll with the parts, their window never
  scrolling rows of its own. The shelves fold to as many rows as leave a
  whole row of parts under them as the sheet opens, the rest behind a More
  chip that unfolds every shelf and category (Fewer folds them again; the
  chosen chip always shown), and where no row is left (a phone on its side at
  150%) More stands in the head beside the search (`PartsBin._fold_chips`,
  `_chip_rows_room`, on the list's and the chips' `resized`). The chips'
  window is as tall as where its last chip ends, rounded up
  (`_fit_chip_window`, on the row's `sort_children`): a FlowContainer lays
  its rows in whole units, and a fingertip's chip, a fraction of a unit
  taller, ran past a window given the row's height: Techniques, Fits and
  Like this outside it at
  430 x 932 (binshelf_phone) and 390 x 844 (binrow_phone; binsearch152).
  `bin_list_top_probe` taps More first for a shelf folded behind it (on its
  side Palettes' line takes a row's room). binsearch150
  pinned the chips over the list instead: at 150% their window scrolled its
  own rows beside the list's bar (two scrollers), and binrow_phone counted
  the shelves out of sight above the list (binsearch151).
  `binsearch_phone_probe` lays the five phone sizes at 100, 130 and 150%,
  opens a new list and scrolls it a view's height by the wheel: the search
  whole on screen, 44 points, nothing drawn over it, a tap at its middle
  types in it, the first row whole as it opens, each shelf whole in sight or
  folded behind a More in sight, and no window in the sheet with a scroll
  bar but the list's. In the bin the rows
  above the parts (the set's lines, the chips where not kept over the list)
  scroll with the parts and its foot (the status, Prints, List) stays; a
  new list is put at its search (`PartsBin._to_list_top`), so a search
  with few parts still shows them whole, and held there until a finger or
  the wheel moves it (`PartsBin._input`): put back each time the layout
  changes how far the list scrolls (`PartsBin._hold_at_search`, on the scroll
  bar's `changed`) and each time the page lays its rows out (its
  `sort_children`: a row over the search taking its height after the bar was
  told moves the search with no change to the bar; held on the bar alone, a
  phone on its side opened its first Parts 47 units above its search,
  phonesizes2), with the room under the parts made in that layout
  (`PartsBin._fit_foot`). On a phone on its side the Parts sheet is as wide
  as the tiles it shows and no wider (`PartsBin.snug_across`, from
  `Sheet._lay`): three across at 844 x 390 with no empty column, the model
  the rest. The search's hint is the fullest that fits whole
  (`PartsBin._show_search_hint`: "Search 28,040 parts…", else "Search
  parts…", else "Search…"; "Narrow…" for the narrowing hints), chosen again
  as the search is resized. Turned with Parts open, the bin is drawn again
  at the new points to the unit (`PartsBin.draw_at` from `PhoneShell._build`,
  `FINGER_ZOOM`; its zoom was set once, so a phone made on its side and
  turned upright had 29-point targets) and shows the part it showed
  (`first_in_sight`, `scroll_back`); what was typed stays. Dialogs open
  across a turn (Share, Comments, the minifigure maker) are sized again for
  the new points and placed again (`TouchSizing._sized_again`, its `_open`
  list; they kept the old side's sizes). `sizes_probe --turn=390x844,844x390`
  (PROBE_SIZE=844x844) checks the turn both ways. Put there for three frames instead, a list made
  while the sheet was put away opened at its head, 52 units off: the first
  Parts on a phone, a shut sheet's list shorter than the last, and upright a
  sheet swiped up to the whole screen (`bin_list_top_probe`, at 844x390 in
  the suite, PROBE_SIZE=390x844, 430x932, 768x1024 and 1024x768 by hand);
  the colours, 46-point swatches by group (`PartsBin.choose_colour`, what a
  swatch press does: it paints a selection); More, every menu's commands a
  row each, greyed and lit as the menus are, a greyed row saying why under
  its name and a why shared by greyed tiles said once above them
  (`PhoneShell._row`, `add_tiles`, `tiles_why`; ux14, `ux12_walk_probe
  --only=x14 --phone`); and a finger held still on a
  part (`Main._on_phone_hold`, `HOLD_MS`) brings its actions, the right-click
  menu's rows; with the whole of a sub-assembly selected (a tap on a set's
  tower takes all of it) the first row is Edit inside it and the line over
  the model says so (`PhoneShell._whole_assembly`; ux15, `ux15_phone_probe
  --only=p17 --phone`, King's Castle at 390 x 844). Two fingers turn the view and pinch zooms
  (`CadCamera.phone`); a finger that lands on a part with Select moves it and
  the view stays (`finger_taken`). A second finger makes the gesture the
  view's (`Main._second_finger`, touchfix): the first finger's press on a
  part ends, a part it had begun to carry goes back with the selection as it
  was, and its lifting is no click; on pre261 a twist or a pinch begun on a
  part carried it off with the first finger and selected it (`twist_probe`
  section 5). The shared viewer keeps its own. The
  notices strip is drawn for a finger (`Main._for_a_finger`). Proved by
  `tools/web/phone_flow.mjs` (preview check `phone`), at 390 x 844,
  430 x 932 and 844 x 390 at 3x with touch events (each picture once the
  drawing has caught up, `browser.mjs` `caughtUpPicture`, as tablet, dialogs,
  house, sharesimple, phonewalk and simplestart take theirs: 3 s after the
  app said Welcome back was up its picture was the studio before it, reds22), in a person's browser signed
  in at plain /app: Welcome back over a bare baseplate put away by a tap on its x (personflows), then More,
  New; the parts sheet
  half, swiped full and back (on its side a panel beside the model, the
  model past its edge); searched 3001 and picked; six bricks, a door and a roof
  slope tapped down; Select, a brick tapped, Colour, blue painting it, Undo;
  a held finger's actions; two fingers turning and spreading; at each step
  the app's own audit (`window.brickworksAskPhone`, `Main._phone_audit`):
  every target 44 points or more, no text under 12, nothing off the screen
  (a control wholly under the screen counts: the audit passed over those,
  and so missed the bin's foot on a phone on its side). A target its scrolls
  cut also carries `seen`, the box of what they show (devicewalk2: a list's
  last row half under its own edge is not under what lies past it). The
  device walk (`tools/web/devicewalk_flow.mjs`, five devices, clunks.json
  with a picture each) reads the same audit: a control of the screen before
  a sheet (`phone_panel_<t>`) or a panel came over it is not counted under
  it, two targets overlap by their `seen` boxes and one may sit inside
  another by a point, and Save is judged by the model's name in the page
  state (`storage.title`). Its two fingers turning the view come down on a
  free row of the plate (`freeRow`: clear of every named control and of
  what Layout says covers it; at 0.85 down one came down on Simple's Redo),
  and a More section or tile below the sheet's fold is dragged into view
  first as a finger does (`reachIn`): unscrolled, New and Share were out of
  reach on a phone on its side and counted dead (phonewalk2).
  That audit, and every other ask of the app's in tools/web (Phone, Layout,
  Words: `askApp` in `tools/web/browser.mjs`), is waited for by the app's
  tellings, not the clock: it fails once the app has told the page 20 times
  (and 10 s) without answering, or told it nothing for 5 minutes. A fixed
  10 s held rel-m236 on "ready: the app said what is on the screen" at
  load 40, where one frame of a page just up at 2048 x 2732 took longer than
  that; a picture is not judged, so it waits as long as a page has to come up.
  `tools/web/fit_check.mjs` opens its phone sizes (390 x 844, 844 x 390) as
  phones, and 844 x 390 again with a mouse (appux2 saw the desktop's key
  strip over most of a 128-px model there), the model keeping half the
  height or more (`PHONE_TALL`), and asks the same audit at first and with the assistant turned on in
  Settings (scrolled into sight, above Done, on a phone on its side): every
  target 44 or more and on the screen, the mark, the name, Undo, Redo, Parts,
  More and the assistant's button shown, and nothing over the model but the
  round Fit in its corner, kept there as the desktop's view cube is
  (`Main.model_cover`). `tools/web/app_menu_flow.mjs` at 390 x 844 with a
  mouse: the phone's mark a fingertip square, its menu's rows, About, Back.
  Every control's icon (the toolbar's, the mark, the phone's bars, the model
  tree's, orangecheck's, the library's magnifier) is `Icons.icon_for`: drawn
  at the pixels it is shown at and said to be its size in units, so it is
  that size at any density. A Button draws an icon a texel to a unit and
  `icon_max_width` only shrinks it, so below a pixel to the unit (0.54 at a
  phone's size and 1x) every icon was half size.
  The dialogs More opens are sized for a finger too (`touch dialogs`, below).
  walk256 (T1, T2, 2026-10-25): More is the menus' names, File to Help, each
  a row that a tap opens to its commands and folds again
  (`Sheet.add_section`, `phone_section_<menu>`; every menu folded each time
  More opens), not every command in one list a hundred rows long; Fit keeps
  under the notices strip on a phone as on a tablet (`PhoneShell._fit_top`:
  at 390 it sat over "Show the assistant"); and a part's "+N" of folded
  prints is a fingertip in its tile's foot, right of its number, clear of
  its picture (`PartsBin._fold_badge` by finger): in the top corner it
  covered the picture's middle and the first tap opened the prints. The
  flows check each: Fit clear of the strip, More's six names and no rows,
  File opened to its rows; 3004's picture tapped takes it and opens
  nothing, its "+N" opens and folds the prints.
  Words the bar says with keys after a
  dash ("1 selected — Ctrl-C copies, X moves...") are said without them
  (`Phone.touch_words`), and a count of the selection alone is left to the
  hint. The bin's fold badges ("+42") are 11 units by a finger, not 10, which
  came out 11.4 points. Two fingers turn by how far each went from where it
  was seen last (`CadCamera`, `moved`), not the event's relative: on the web a
  second finger's first relative was its whole position, and a level drag
  turned the view to look from under the baseplate (`tablet_flow` checks the
  tilt is kept).
- `tablet layout` (`Phone.wide`, `PhoneShell.wide`, 2026-10-24): a tablet (the
  short side 600 to 1100 points, touch the only pointer) was the desktop driven
  by fingers: buttons 24 to 37 points, 38 of the 39 named controls under 44 at
  768 x 1024, tooltips that never came, nothing for a right click. The
  desktop's toolbar alone (21 buttons) is wider than any tablet at 44 points a
  button, so the phone layout is laid out wide instead, with all its gestures
  and touch words: the sheets are panels between the bars, 400 points wide, the
  parts down the left (kept open while building: a pick does not close it;
  its bin counts tiles and chips across the panel's 400, `LaidOut.ACROSS` and
  `LaidOut.frame`, not the window's 768, which held it 452 wide: greenreds2,
  `binrow_tablet_probe` checks it under 56% of the window) and
  Colour, More and a held part's actions down the right; where both would leave
  the model under 300 points one puts the other away until it goes
  (`PhoneShell._make_room`, `Sheet.set_aside`). The model is framed in the room
  between them (`PhoneShell.model_room`, through `Main._model_rect`), and the
  hint, Fit and the notices strip's words keep to that room. The row's buttons
  are 96 points, in the middle; the name field 320. A point is 720 units over
  the short side whichever way round (`Phone.tablet_factor`, in
  `Main._match_screen_density`), so turning it lays nothing out again; the
  shell looks again twice a second in case the browser said its new size late,
  and keeps what was open when it does lay out again. The app's page has
  `minimum-scale=1` (`src/boot/shell.html`): turned from landscape, Chromium
  zoomed out to fit the canvas's old width and the app stayed laid out 1024
  wide. Proved by `tools/web/tablet_flow.mjs` (preview check `tablet`), at
  768 x 1024, 1024 x 768 and 1024 x 1366 at 2x with touch events, a person's browser signed in at plain
  /app (Welcome back over a bare baseplate put away by a tap on its x, personflows): the phone's
  steps (More, New; Parts; 3001 searched and picked, the panel kept; Fit and
  six bricks tapped down beside it; a door and a roof slope; Select, a brick,
  Colour, blue, Undo; a held finger's actions; two fingers turning, the tilt
  kept, and spreading), then the tablet turned round with the parts open, each step
  audited as the phone's (`window.brickworksAskPhone`, now with `wide` and
  `sheets`). On base it fails at once with the desktop's named controls
  counted. The desktop is unchanged: `tools/web/desktop_same.mjs` (local only:
  it needs a base build served beside) shoots 1280 x 800 by a mouse, ready,
  3001 searched and the File menu, against a base build, 0 pixels different
  and the base against itself 0.
  Standing still it draws nothing (2026-10-25, m174's tablet check: its first
  picture waited 30 s for a frame). The row's colour in hand redrew itself
  every frame (`PhoneShell.RowPicture`) and the hint was laid out every frame,
  set to nothing and back, so the whole window was drawn every frame
  (IdleDraw): 2 to 5 s a frame in software at 768 x 1024 at 2x, frozen from
  the moment it showed, which since the sign-in went behind the model is the
  moment it is used. Now each is set only when it changes. Proved by
  `tools/probe.sh phone_idle_probe` (windowed, the tablet's layout made in a
  window; `-- --phone` the phone's): settled, at most a frame a second standing
  still; a new colour in hand drawn, its picture the new colour; words over the
  model drawn, then still again. On the base standing still draws every frame.
- `the walk by finger` (`tools/web/phonewalk_flow.mjs`, APP_UX8 unit 6,
  2026-11-13): a measure, not a check (local only in preview_checks.sh: its
  two sizes take about 25 minutes). The desktop walk's acts done by touch
  alone at 390 x 844 (3x) and 1024 x 768 (2x), signed in as an account of the
  run's own: a part to the last step, Render, a booklet page, Like this,
  Check stability, Cut away, My collection, Measure, the page editor (open,
  move, resize, words, Done), split and merge, a 15° turn, the wall of eight
  and three painted, Motions (play, record, a joint's slider) and Simulate
  (play, scrub, driver). Each is counted in taps beside the desktop's presses;
  what a finger cannot do, or needs over twice the presses for, is named with
  the file its touch belongs in. Every result is read from the app
  (`brickworksState`, `brickworksMotions`, `brickworksSimulate`,
  `brickworksControls`, `brickworksAskPhone`), never a picture. Run it on a
  preview through heavy: `BW_BYPASS=$VERCEL_BYPASS heavy node
  tools/web/phonewalk_flow.mjs --url=<preview>/app --out=DIR` (`--only=ACT,…`,
  `--sizes=`, `PHONEWALK_DEBUG=1` for a picture per drag); it writes
  DIR/phonewalk.md and .json. Exit 1 only when an act could not run; `--bar`
  fails on any act not done by finger in twice the presses (phonepanels' and
  fingertools' bar). Its table of 2026-11-13 is
  `docs/app_ux8/phonewalk.md`. `--engine=webkit --device="iPhone 13"`,
  `--cpu=4`, `--net=fast4g` walk it on docs/PHONE.md's stand-ins; as an
  Apple device it selects all with Command+A, as Godot's web build reads
  shortcuts there, and a control cut by the top of its panel's list is
  scrolled down into sight (phonetruth, 2026-11-18). Motions' list is in
  sight between the edges the app names it by (`motions_list`, its scroller;
  by finger its foot, the hold, Render animation and the status, scrolls
  with it, smalls7), and `motions_play` says how many rows it shows ("the
  list N points tall in sight, R rows of 47"); a build before smalls7 names
  no list, and the walk falls back to the title's row and Render animation.
- `touch dialogs` (`src/ui/touch_sizing.gd`, `TouchSizing`, 2026-10-24): on a
  phone or a tablet (`Phone.on`) every dialog and panel over the model takes
  the layout's sizing, one rule for all as `Access` is for the keys: its text
  grown from the desktop's units to points (the desktop's 11 is 12 points,
  the rest in proportion, none under 12), every target 44 points or more each
  way, a list's and a tree's rows and a menu's items too (a menu's words
  shrunk to fit the screen across, never under 12), a Window's title bar and
  close button a fingertip, an AcceptDialog's words wrapped and its buttons
  sized through its theme (`buttons_min_height`). Godot's dialogs are found as
  they are made (`node_added`) and sized each time they show; Main's panels
  over the model come through `Main._inset` (`TouchSizing.place_panel`). Placed
  for a finger: on a phone a dialog is a sheet along the foot, as wide as the
  screen, and a panel the whole screen; on a tablet both in the middle. Above
  the on-screen keyboard while one is up (the visual viewport's lost height,
  `window.brickworksKeyboardNow`, read while a field in a dialog has the
  focus), the field scrolled into sight once the dialog is laid out in the
  room above the keyboard (`TouchSizing._show_focus`, `LaidOut.into_view`):
  scrolled at once, it was measured against the room before the keyboard,
  and Settings, AI's Model field was left under the keyboard 8 times in 8
  (`keyboard_field_probe`, 390x844, Model and Max output 24 times). A field in
  no dialog is read the same way (`TouchSizing.typed_field`: the Parts sheet's
  search, the assistant's box): the phone's sheet holding it is laid out in the
  room above the keyboard, its whole height there (`PhoneShell.Sheet._room`,
  `TouchSizing.keyboard_over`, told by `keyboard_moved`), and back at its own
  height as the keyboard goes; before, only a dialog's field was, and on an
  iPhone SE the parts' search sat under the keyboard (devicewalk, 2026-12-01;
  `PROBE_SIZE=375x667 tools/probe.sh keyboard_field_probe --phone`, the Parts
  sheet's search 6 times, then the dialog's 24). Raised over the keyboard on an
  SE the sheet's head sits over Simple's chips, so every sheet's body is
  opaque (the phone's `Sheet` face, its bars' and Simple's tray `BACK`, More
  like this and Share in Simple: at 0.985 "Show the assistant" read through
  behind Done), and Prints and List in the head take the row's height as Done
  does (`PartsBin._place_foot_buttons`; List stood 5 points short). The probe
  checks both with the keyboard up (devicewalk2). A dialog wider than the screen is
  made narrower (`TouchSizing._narrower`): a line too long wraps, and a row of
  buttons too long flows onto a second line inside its own row. And again
  whenever what it holds grows wider than it was laid out while it is open
  (`TouchSizing._grew`, on the panel's or the window's
  `minimum_size_changed`, fig257): Render's status line, told the picture's
  file name once it was downloaded, ran it and its Close off a 430-point
  phone. A window or a panel freed while it shows never says it hid, so it
  stays listed (a Save dialog cancelled is not one: Godot's Cancel hides it
  before `SaveTo` frees it): every loop over the open dialogs takes each
  untyped until it is checked, as a freed one put in a `Node` raised a script
  error and laid out nothing after it (timelinefit's tablet; `twist_probe`
  section 6). So does every call put off a frame or bound to a signal
  (`_size_later`, `_window_shown`, `_panel_shown`, `_grew`,
  `_place_after_layout`): a list filled afresh twice in a frame frees its
  first rows before their sizing's call, which raised an error for each
  (fingertools; `fingertools_probe` section 4, 20 dialogs and more, 0 errors
  naming touch_sizing). A menu opened at a point (`TouchSizing.popup_beside`: the
  model tree's row menu, a part's right-click menu, File, Open's) keeps the
  point (`BESIDE`) and is placed by it again at the size it is given here
  (`TouchSizing.beside`): a pointer's at its corner, turned back where the
  window has no room; a finger's above it (the hand is under the finger),
  half a fingertip away where there is room and no nearer than
  `TouchSizing.NEAREST` points, else below it, never over it. A menu a hold
  opened is chosen from by a tap or the keyboard (a key's press lets the hold
  go, as a tap's does: held, lifted, then Down and Enter chose nothing,
  se4check): the holding finger's own lift chooses
  nothing wherever it lifts (`TouchSizing.chosen`, asked by the menu's
  handler), as Godot's menu took a held button let go over an item 400 ms on
  as a choice and a finger slid onto the menu below a top row exported a file. Placed once at the desktop's size, the tree's
  menu grew down over the finger holding its row (se3check; proved by
  `subexport_phone_probe` and `subexport_tablet_probe`). A dialog already placed never moves under a finger
  (`TouchSizing._place`, `finger_down`, press271): laid out again while a
  finger or a mouse button is down, it waits for the lift. Pressing Save or
  Rename takes the keys from the field, so the keyboard counted as gone and
  the dialog moved from under the finger before it lifted: a finger rolled a
  pixel was let go and nothing was saved or renamed (dialogs_1024 on m175,
  Save as at 390). The Minifigure builder's figure comes back after the
  search the same way (`MinifigDialog._make_way`). Proved by
  `dialogs_flow.mjs --only=save_as,saved --hold=150` and `--hold=600`, whose
  held tap rolls 2 px before it lifts: on the base, held 150 ms, Rename is
  missed at 390 and at 1024 x 768 and every delete check after it fails
  (Rename left open over the list); held 600, Save as is missed at both.
  Targets in a
  scrolling list pass a
  finger's drag to the list (`MOUSE_FILTER_PASS`), so More's list and a
  dialog's rows scroll under a finger; they did not. A notice's words and
  buttons in a row are laid words over buttons on a phone (`Main._words_over_buttons`):
  the browser's warning about keeping models ran off the screen. The model
  tree and the properties' drawer is sized the same (`TouchSizing.size_panel`,
  with Motions, Colour the hidden parts, Simulate, Stress, the busy line and
  the sign-in screen, whose card is as wide in points as the desktop's,
  `SignInGate._fit`: its address field was 199 x 20 points on a phone);
  on a phone it is the screen beside its rail (the notices strip waits while
  it is open), and on a tablet it takes the parts panel's place while it is
  open (`PhoneShell.dock_toggled`). The booklet's bar is a fingertip under
  `(pointer: coarse)` (`src/assembly/booklet.gd`), and on the web
  Instructions runs in the tap's own frame (`Shell.OPENS_A_TAB`): said first,
  it waited for its busy line, and under load the tap's leave to open the
  booklet's tab had gone. The audit
  (`Main._phone_audit`) now walks into Godot's dialogs (their internal
  buttons, title, close button), a menu's items and a tree's rows, says what
  is open (`dialogs`), the keyboard and the field typed in (`typing`), and
  counts a dialog's part under the keyboard as off the screen. A target
  that is its dialog's way out says `close`: a window's title-bar ×, a
  question's own × (BwDialog), and a panel's × made by
  `BwDialog.close_control` (Colour the hidden parts': only a question's was
  told until dlgold, 12-08, so the check found "no way out"). A BwPanel's
  dialog is named by its title (My collection, not CollectionDialog).
  `touch_ways_out_probe` (in a 1024 x 768 window only, pictures with
  `--pictures=DIR`; headless the root stays 1600 x 1200 with no tablet's
  sizing) opens My collection, Colour the hidden parts
  and the Minifigure builder's search with the keyboard up and reads that
  audit. Proved by
  `tools/web/dialogs_flow.mjs` (preview checks `dialogs`, `dialogs_430`,
  `dialogs_768` and `dialogs_1024`, a size each), at 390 x 844,
  430 x 932 (3x), 768 x 1024 and 1024 x 768 (2x) with touch events: from More,
  scrolled to by a finger (each menu's name too, before its tap: at 1024 x 768
  Make, Tools and Help stand below the list's foot, and taps where they were
  drawn went to the row of tools, livereds373), Save as typed into above the keyboard and saved;
  Open's menu, Rename or delete saved models, one renamed and deleted and its
  Undo; a version opened from Versions; Share's name typed, published by link
  where signed in; Settings, Reduce motion changed and back; Build together
  started where signed in; a 3D model and an LDraw model exported (downloads);
  Find typed into; the booklet's tab, asked for inside the tap's activation
  (`navigator.userActivation` read at the app's `window.open`: the headless
  shell has no popup blocker, so any ask opened one) and heard from before
  More is scrolled (a wait begun then ran out while More's drags took two
  minutes under load, booklet262); its Save as PDF (its bar measured in the
  tab, a PDF downloaded); Model tree and Properties (on a tablet the parts
  panel not under them, and back as they fold); Library, "UNICEF" typed
  above the keyboard and the van opened, its 65 parts in a tab of its own
  (fig257); Render, a quick picture made and downloaded; Parts list, My
  collection, Part maker, Colour the hidden parts, Keys and controls, About,
  Clear and Floor size opened and put away by their own close buttons; the
  Minifigure builder (below), a torso searched for above the keyboard, chosen
  by its tile and the figure placed by a tap on an empty baseplate; and last
  Account's Sign out, the sign-in screen up and audited where the test
  account was signed in; each step audited. Each size's check has an hour
  (`preview_checks.sh`; the rest have 45 minutes): with the main actions a
  size took about 2,600 s. Locally the server is given the parts bucket
  (`--parts-url`), where the live library is. On base it fails with the
  named controls under 44 counted and no dialogs said. The desktop is
  unchanged (`desktop_same.mjs`, 0 pixels).
- `a thrown list glides as a phone's` (`src/ui/fling_scroll.gd`, `FlingScroll`,
  fling272): Godot's ScrollContainer slows a finger's throw by a fixed 1,000
  units a second every second, so its glide grows as the square of the
  speed: on a phone (1.85 units a point) 237, 931, 3,707 and 14,741 points
  thrown at 0.5, 1, 2 and 4 points a ms, where iOS's UIScrollView ("normal",
  0.998 a ms) glides 250, 500, 1,000 and 2,000 (first258: a 434-point drag
  on More threw it 8,500 points, end to end). On a phone or a tablet
  (`Phone.on`, Main makes it) the root window's `window_input` hears every
  press and lift first, a dialog's (Saved models) and the parts bin's too
  (its cells scroll it themselves and take the lift); while a finger is down
  every list showing that it came down on is looked at once a frame (a list
  the app moved while the finger was elsewhere was thrown at the lift: the
  Parts sheet's handle dragged up laid the bin out whole, the bin put its
  list at its search, and the lift threw it off, `bin_list_top` 375 x 667
  6 swipes in 16; `FlingScroll._under`, binsearch152), and on a lift moving the
  list's speed (least squares over its last 100 ms of frames, or three
  frames, from where it set off; not the lift's own look) goes on and slows
  by 0.998 a ms, Godot's own glide cancelled first (setting a scroll cancels
  its drag). Lifted still (100 ms, and twice the time between its last two
  moves, as `Grab.fling_rate` has it) it stays; a press catches a glide; a
  list scrolled by anything else stops gliding; nothing runs a frame once
  the glides end. A finger's move reaches a list twice on the web, as the
  touch's (`DEVICE_ID_EMULATION`) and as the page's pointermove of type
  touch, which Godot's web input reads as a mouse's: the list and the parts
  bin went 2.00 points for each the finger went, and threw twice as fast.
  The list's own `gui_input` takes the second while a finger is down; the
  bin scrolls by the pressing device's moves alone. `tools/probe.sh
  fling_probe` (headless; events through `Input.parse_input_event`, each
  move twice as the web sends it) throws a 72,800-unit list at 0.5 to 4
  pt/ms at a phone's and a tablet's scale, again at 8 frames a second as a
  browser drawing in software draws, and a list that grows as it is
  scrolled, its foot met mid-glide: each glide within 25% of iOS's, the
  list 1:1 under the finger, a drag held still 200 ms not gliding, a tap
  tapping, and nothing processing after. On ada7c2aa 12 checks fail (2.00
  a point, glides +34% to +1,847%); with it every throw is within 2%.
  The bin let go of the tile's press as it scrolls
  (`NOTIFICATION_SCROLL_BEGIN`): the touch's own lift came after the
  mouse's and tapped the tile still under the finger, taking the part and
  shutting the sheet, which the base hid by running the grid away at
  twice the finger's pace. A glide waits three frames at a list's foot,
  for the bin's next page of tiles. In the web build (`--parts-url`, 390 x
  844, CDP touch, a device ratio of 1 so that SwiftShader keeps up; a
  throw whose moves the browser held up 120 ms is thrown again), More's
  list glides 243 to 254 points at 0.5 pt/ms, 405 to 728 at 1 and 1,020
  to 1,048 at 2 (iOS 250, 499, 999; 10 of 12 within 25%, the two outside
  where CDP's moves landed 37 to 50 ms off the frames), in 3.3 to 5.0 s
  to its last frame drawn (iOS 3.1 to 3.8 to under half a point left);
  the parts bin 282 and 328, 391 and 579, 954 and 1,162 (5 of 6); Saved
  models (12 saves, a 383-point list) 168 and 259 at 0.5 pt/ms, faster
  throws stopping at its foot. Each list 1.00 a point under a drag held
  still, and that drag not gliding. On ada7c2aa More ran to its end on
  every throw (2,090, 1,970, 1,760 points), the bin and Saved models went
  2.00 a point, and the bin glided nothing. Standing still after each
  list, 0 frames drawn in 6 s on both. A tap on More's View folds it.
- `a drag begun on a text field scrolls its list` (`src/ui/fling_scroll.gd`,
  `FlingScroll._on_field_input`, uifix): a LineEdit takes a finger's press
  for itself (it accepts it, and its window focuses it first, which puts
  the keyboard up), so the list round it never heard a drag begin: on a
  phone or a tablet Properties, Settings' AI page, the parts' search, the
  assistant's drawer and a dialog's form scrolled only from the gaps
  between their fields, and a drag on one focused it and selected its
  words. FlingScroll watches every LineEdit added. A finger's press on one
  in a ScrollContainer is held, and no field in a list can take focus from
  that press: moved past 8 points it drags the lists round it as
  ScrollContainer does, innermost first, and glides on the lift as any list
  does; lifted where it came down, the field is given the press and the
  lift (focus, the caret where the finger was, the keyboard); held still
  480 ms (`Main.HOLD_MS`), it is given the press, and the drag after
  selects. A mouse's press, and a field in no list, are untouched (a drag
  on one still selects). `tools/probe.sh field_drag_probe --phone` and
  `field_drag_tablet_probe` (windowed; 390 x 844 and 1024 x 768) open
  Properties with a part selected, Settings' AI page on your own key, the
  parts' search, the assistant and every dialog with a field the menus
  open, and drag each field showing in a list 100 points; once a list, a
  drag beside the fields (the measure), a tap at the field's end and a
  hold then a drag along it. On stage225's 81f82757 the phone's 9 fields
  in 4 lists that scroll each moved their list 0 units (Properties' six 0
  of 176 and 0 of -185, focused, their words selected), the 10 in lists
  with nothing to scroll at that size (Settings' AI page, Share, the part
  maker) took focus, and the tablet's 19 in 7 lists each moved 0: 19
  checks fail on each. With it every one moves its list as far as a drag
  beside the fields does (176 of 176, -185 of -185, 94 of 94, 53 of 53),
  unfocused with nothing selected; one in a list with nothing to scroll is
  left alone; and in each list a tap at the field's end focuses it with
  the caret there, and a hold then a drag along it selects its words, the
  list still (phone 33 checks, tablet 42). A phone's 22 fields in no list
  (Save as, Find, the library's search, the command palette) keep a drag
  that selects. In the web build `tools/web/field_drag_flow.mjs` (preview
  check `field_drag`; CDP touch, three to the point) drags the assistant's
  drawer at 844 x 390 and at 390 x 844 at Interface size 150%, then
  Settings' AI page on your own key at both: beside the fields, then back
  by the key field, nothing typed in after; a tap types in the field; a
  hold then a drag leaves the list. A local export of 2f78d2b9 fails all
  four: the drawer 0 of 117 and 0 of 252, the AI page 0 of 117 and 0 of
  253 with its key field typed in (rel-m234 live: the drawer 0 of 117);
  with it 110 of 117 and 252 of 252 (the drawer), 109 of 117 and 253 of 253
  (the AI page). By hand against a preview, `BW_BYPASS=$VERCEL_BYPASS`
  (preview_checks.sh sets it): without it the app never comes up. The
  probe's drag beside the fields keeps off what scrolls itself (the AI
  page's ItemList of models), not off a tile's "+N" any more (next entry).
- `a drag begun on anything in a list scrolls it` (uifix,
  `PartsBin._hands_drags`, `TouchSizing._lets_drags_by`,
  `ControlsDialog._settable`): Godot hands a press on to the list round a
  control only through what lets it pass, so on a phone or a tablet a drag
  begun on a tile's "+N" in the parts bin, the buttons over the parts, a
  category, a library card (its panel, cover, words and Open), a colour
  swatch in Properties, a line between rows, a Settings label, a choice
  (Navigate like, the assistant's model, Provider, Share's Space) or a key's
  chip on the keys sheet moved nothing. The bin (not sized by TouchSizing;
  its tiles scroll the grid themselves, `_cell_input`) hears every node
  added under it in a list that stops a press: a finger's drag past 8
  units from one scrolls the lists round it, innermost first, through the
  tile's own `_finger_scrolls`, and lets go of its press; a tap is still
  its own (a tap on a "+N" opens its folds and takes no part). Everywhere
  TouchSizing sizes, what only shows something (Panel, PanelContainer,
  ColorRect, TextureRect, Label, Separator, a plain Control or box, with
  no `_gui_input`, `_get_drag_data` or gui_input of its own) is let pass
  like a target; an OptionButton or MenuButton in a list opens as the
  finger lifts, not as it comes down; a key's chip is set as the press
  lifts where it came down. `field_drag_probe` (above) now drags, in each
  list showing in each container it opens (and the library's sets once
  they come), the first in sight of each kind of thing a finger comes down
  on (what it is, what it is in, what further up stops a press), and taps
  a button on a button (the "+N": its press, not the tile's). On stage225's
  d6348e59 15 fail at each size (phone: the "+9" 0 of 185, "Make a part…",
  Properties' swatch, Navigate like, Settings' spacer, the assistant's
  model and its line, five of a library card, Need's swatch, a key's chip;
  tablet: the "+9" 0 of 94, a category 0 of 94, Provider, Share's Space and
  the rest); with it 0 (phone 65 checks, tablet 80). In the web build
  `field_drag_flow.mjs` ends at each size with the parts: a tile's "+N"
  brought up the bin by a drag on its tile, then a drag begun on the "+N"
  back down. A local export of d6348e59: 0 of 78 (844 x 390) and 0 of 169
  (390 x 844 at 150%); with it 76 of 78 and 175 of 169.
- `minifig builder by finger` (`MinifigDialog._arrange`, fig257): the
  builder's three columns want 860 units across at the least, and a phone
  has 720 (a tablet held upright too): its figure, Keep and Place in model
  were off a phone's screen. On a phone or a tablet (`Phone.on`) it is laid
  out for the room there is before it shows, and again as the screen turns:
  where the columns fit (900 units across, a tablet held sideways) as on the
  desktop; where they do not, the slots and a slot's choices take turns in
  one column (a slot pressed shows its choices, Back the slots again), and
  on a phone the figure is over them a fifth of the screen tall, with Keep
  and Place in model along the foot, the name on a line of its own and the
  figures kept under the slots. The search row's moulds and Draw a print…
  go on a second line, the colours scroll in a list of their own two and a
  half rows tall (84 at a fingertip each are taller than a phone), and the
  grid's columns are worked out with a fingertip's cell. While the keyboard
  is up on a phone the figure and the colours make way for what the search
  finds (`_make_way`: the keyboard over its own field, `TouchSizing
  .keyboard_over(self)`; held in a BwPanel the dialog typed in is the one
  round it, so asking `typing_in(self)` made no way and 25 colours stood
  under a 1024 tablet's keyboard until dlgold, 12-08; `touch_ways_out_probe`
  checks it at 1024 x 768). The same controls moved, never made again; nothing is
  moved on a desktop. The page is told the figure on the bench and whether
  one is held (`bench`, `figure_held` in `window.brickworksState`).
- `tooltips kept inside the window` (`Tooltips.keep_inside`, 2026-10-25):
  every tooltip put up is moved inside the window, and one with a line
  longer than `Tooltips.WIDEST` (480 units, or the window less its edges) is
  laid out as lines that wide (`autowrap` on Godot's own label, once it has
  placed it). A technique's hover text was one line of three hundred
  letters and ran off the window at 1280 (walk256 TQ1). `tooltip_fit_probe`
  rests the pointer on Techniques rows found for "door" and on a part's tile,
  at 1280 x 800 and at 390 x 844, and reads each tooltip's rect against the
  window's. Never over the pointer (above it, else beside it): one over it
  is the pointer's, and Godot takes it away. On a phone or a tablet no
  tooltip comes at all (`PhoneShell`), and none is fitted there: fitting
  each one Godot put up and PhoneShell put away kept a phone drawing two
  frames a second (86 drawn in 40 s against 13).
- `tooltips let clicks through` (`src/ui/tooltips.gd`, `Tooltips.let_clicks_through`,
  2026-10-15): a tooltip never takes a click meant for what is under it. Godot's
  tooltip is a window of its own embedded in the app's, and a pointer on it is
  over it, not over the button below, which then ignores the press; a plain one
  closes when the pointer enters it, but only at the end of the frame, so a move
  and a click in one frame (Playwright's, or a quick hand on the web) found it
  there, and a press on one over a dialog or a menu took the window's focus, which
  closes a menu. Account's Open in Claude over Disconnect Claude was the case found
  (oauth_flow). Every press, and a pointer moving onto one, now closes it before
  the window routes the event (`Window.window_input`, which comes first). Proves
  it: `tooltip_probe` (windowed, the real scene): a link with a tooltip stacked
  over a button, the button clicked through the tooltip moved-then-clicked and in
  one go, the same in a dialog and a menu, then every panel a person opens (the
  window, Properties, the assistant, Account, Settings, Render) rested on control
  by control, a click through each tooltip that covers something clickable caught
  at that control with the pointer over it, and the menus' rows that cover the row
  under them said. Fails on b79d427: the click in one go pressed nothing. On
  Xvfb it moves the system's pointer with its events (as `cursor_probe` does):
  the app's look-again replay (`Cursors._process`) goes where the system says
  the pointer is, and with it left mid-screen no tooltip in the window came.
  And the control a press lands on keeps its tooltip down until the pointer
  leaves it (2026-10-31): Claude Code's tooltip came back up over the
  "Copied." its click had just shown (oauth_flow's 2a). `connect_form_probe`
  rests on Claude Code until its tooltip shows, clicks, rests and nudges on it
  and finds none, then moves off and back and finds it again; without the fix
  the tooltip was up over "Copied.".
- `sound and touch` (`src/core/feel_audio.gd`, buildsound 12-06; the owner:
  "an appealing audio tactile addition... configurable feature obviously"):
  building heard and felt. `FeelEvents` (`src/core/feel_events.gd`) says each
  moment of the person's hand where it happens: `seat` (main.gd's
  `_builder.placed`), `lift` (`Builder._take_into_hand`), `refuse`
  (`Builder.refuse`), `step` (R and T on the part in hand, a turn, a swing on a
  hinge, a ring's stop in `Handles._sweep`), `undo` and `redo`
  (`EditVerbs.press`), `save` (`ModelBar._on_save`) and `done` (Build, Next
  step: `Shell._close_step`); never a session's (`Builder.acting`). `FeelAudio`
  plays each from a bank `FeelSynth` makes in idle frames (35 sounds, no
  recording: a part's body as damped modes, its click a noise burst, a pin's
  and an axle's rasp a swept band), shaped by the part (pitch by size, bright
  for trans and chrome, a thud for a tyre), never two alike, at most 4 voices.
  On a phone (`Phone.on`) a buzz: a tap on a seat, two on a refusal, a tick on
  a step. Settings, Sound and touch (`src/ui/sound_settings.gd`, on the design
  system's theme), Tools, Sound (ticked) and the status line's speaker (a
  right click opens the page). The desktop plays through the engine's own
  driver; a browser's engine keeps the dummy one (project.godot) and the page
  plays the bank (`FeelAudio.PAGE_PLAYER`, `window.bwFeel`), its AudioContext
  made at the first press. A check hears nothing unless it sets
  `FeelAudio.heard_by_a_check`.
- `status bar` (`src/ui/status_bar.gd`): along the foot. What was just said, or
  the tool's hint when nothing was; then, while a part is in hand, where it
  goes if put down now ("x 2½, z −1 studs · 3 plates up": its middle from the
  middle of the floor, to the half stud, its foot over the ground, to the
  quarter plate; several carried, the box round them all), as LeoCAD's says
  where its preview stands (whatsthis, APP_UX4 10); then the parts count and
  stability, how many are selected, the snap and turn step, and how big a
  stud is on screen. `whatsthis_probe` puts a brick at four places on the
  ground, one on another, a turned 1 x 2 plate, and two parts carried by
  Ctrl+D, each read off the bar, clicked down and measured. Where the fields
  would not all fit beside the line on the left, the zoom goes first, then
  the snap and turn, then the size, the weight and the selection, then where
  the part in hand goes, and last the counts (`StatusBar._fit`), so the bar is
  never wider than the window; its lines are cut at a word, never inside one.
  Something said (not the tool's standing hint) keeps the width its words take
  while it stands, the fields giving way in that order and coming back when it
  goes; on a phone's bar (under 900) as before. So does the hint of a part in
  hand on a joint or a track's end, while it is there, as it says what R, T
  and N do there (`EditVerbs.hint_wants_room`). The whole line is its tooltip.
  At 1280 "no room to turn it there … Esc puts it back", Connect's "— 2
  points, Esc stops" and an axle over a beam's "Placing Technic Axle 4 on the
  pin hole of Technic Beam 5: …" were cut (ux16; `ux16_desktop_probe` p19/p21
  pictures, and its p21 check "the joint's line is drawn whole").
  A bar wider than the window widened the window's whole column, the header
  with it: at 390 points the header's row came onto one line from two while
  the bar was 623 units or more, and the model's room jumped 22 units after
  each put and undo (room390). `room_steady_probe` (windowed, 390x844; `--
  --phone` for the phone's layout, PROBE_SIZE=1280x800 too) puts parts down
  and undoes them 20 times, on the ground and inside a copied wing, reads
  every frame's layout, and fails on any change of the room's height, a
  column wider than the window, or a status line cut mid-word; its pictures
  are before and after a put.
- `model size and weight` (`src/assembly/model_size.gd`, APP_UX5 modelinfo):
  under the studio's frame the inspector says it (`src/ui/studio/inspector_panel.gd`;
  the status line keeps the bricks and the weight, docs/STUDIO_LAYOUT.md): the
  model's size in its facts beside Parts, the car's "4.5 ×
  10.8 studs, 15 plates high · 3.60 × 8.64 × 4.96 cm" (the plates to the
  highest part's body, an upright part's top studs left off, as a wall's
  height is counted, so a tyre on its edge is 4½; the centimetres with
  them, as a shelf needs), the baseplate left out; one part selected, its studs and plates on its
  card's number line; several, their size together under the card
  (`SelectionFacts`, under "N selected"); worked out by the
  status line (`StatusBar._size`, hidden under the frame) in the frame the model
  or the selection changes, and said by the inspector that frame
  (`StatusBar.size_said`). The facts' Weight is the status line's grams;
  `in_view` says the size in
  centimetres and the weight, and the selection's size. The weight is each
  part's from its shape (`Stability.grams`): the catalogue lists no part's
  weight. `tools/probe.sh modelinfo_probe` (windowed, 1400x900 by its
  header, made 1280x720 too, the inspector shown by View, Properties where the
  columns take turns) judges every number within 0.1 mm of the box
  round every vertex of the car's meshes, the inspector's size the frame after Delete,
  Ctrl+Z and Ctrl+Shift+Z, nothing on the status line cut and the size in the
  window (nothing selected, a part selected, a brick in hand), the facts' weight, in_view
  over MCP, the words in de, fr and es, and Orthanc's 9,429 parts measured in
  under a frame. By hand: open the car, read the inspector's Model facts; click a
  part and read the Size under its card.
  - One weight, one style of number (APP_UX6 #4 weighsure). The weight after
    the counts ("61 bricks · stands up · 52 g") is the status bar's own
    label (`StatusBar._weight`), the model as it is in that frame
    (`ModelSize.of_model`), not the stability check's sum, which was made at
    most once a second on a worker and said an earlier model's. A part still
    on its way (`ModelStore.awaited`, `ModelSize.coming`) is weighed and
    measured from the catalogue, in the status bar, Properties and `in_view`
    alike; while a model is laid the last weight stays, and one just opened
    says none until it is down. `Stability.Report.summary` is the verdict
    alone, and `Balance` weighs a part whose shape is not to hand from the
    catalogue. A line of studs and plates is in quarters only when every
    number on it is a whole quarter, else decimals (`StatusBar.amounts`, the
    place in hand too); centimetres to two places. `tools/probe.sh
    weighsure_probe` (windowed, 1280x720 by its header, PROBE_SIZE=1400x900
    too) reads the bar in every frame as drawn: the car 52 g from the app's
    start and from Open; the walk's wall of eight 1 x 4s built by the
    search and clicks, its weight the same in every frame from the last
    placed, through the ghost swept with the next part in hand and R on a
    brick put down turned; every model `tested_models` opens weighed the
    same with no shapes (a library of the catalogue alone: every part on its
    way) and with all, and the balance's weight with half the shapes on a
    worker; the car's size string, and every size and place said in one
    style. By hand: build eight 1 x 4s quickly and watch the weight; it does
    not move once the last is down.
- `accessibility` (`src/ui/access.gd`, `src/ui/focus_guard.gd`, Settings,
  2026-10-24; docs/COMPETITIVE.md item 14). A screen reader hears every
  control by its name (Godot 4.7's AccessKit: `accessibility_name`, or a
  button's words, a field's placeholder): the toolbar's words and key
  ("Select, V"), a part tile's title and number ("Brick 2 x 4, 3001"), a
  colour's name, a technique's, every dialog's sliders, numbers and fields;
  one made with no name (a number, a slider, a choice, a field with no
  placeholder, a button drawn as a picture) `Access.name_from_words` names
  as it is made from the words beside it: its label in the form, else its
  tooltip's first line, else the label before it in its row (a button: its
  tooltip's first line), again when the keys come to it unless someone
  named it since; Godot says it through the translation, so in German in
  German (a11ynames, 2026-11-09: My collection's How many had a tooltip
  alone). A choice says what is chosen, so it is always named. What's
  This? reads a name from a tooltip as none of its own. `Access` names the
  parts of Godot's own file dialog it leaves unnamed (the favourites'
  arrows, the bars between its panes, the kind of file). The
  status line is a live region, read out as it is said. Tab from the model
  goes into the frame, always (uxfixM, uxaudit6 #4: it folded both panels
  without a screen reader; `FocusGuard._tab_in`), and never folds a panel
  (Ctrl+[, Ctrl+], Focus the model's Ctrl+\ do): the name field, then (Tab
  in a field gives the keys back to the model, as the owner asked, the
  model's ring drawn; the next Tab goes on) the toolbar, the bin's buttons,
  tabs, parts and colours, the model's room (`FocusGuard.MODEL_STOP` on
  `Main._over_model`: nothing focused, the keys the model's, an arrow turns
  the view, the ring round the view), the view cube's buttons; arrows walk a
  row or the grid, Return presses. F6 and Shift+F6 go from region to region,
  `FocusGuard.regions` from `Main._keyboard_regions` (the app bar, the tool
  bar, the left panel, the right column, the timeline, the model), each
  region's first control; in a browser Ctrl+F6 (the browser keeps F6), and
  the Keys sheet says which. Every control the keys are on is ringed by the
  design system's ring (`FocusGuard.ring`, the theme's focus colour of light
  or dark, FOCUS_OFFSET out): its own focus box, or FocusGuard's `FocusRing`
  over the frame for one that draws none; a click leaves no ring. A part
  taken by the keys says "Enter puts one down" (`EditVerbs.aimed_by_keys`).
  `PROBE_SIZE=1440x900 tools/probe.sh uxfixm_keys_probe --pictures=DIR`
  drives all of it, dark then light. Under the studio's
  frame (toolcolumn, 12-07) Tab and Shift+Tab walk its zones in their drawn
  order, `FocusGuard.zones` from `Main._keyboard_zones` (the app bar, the
  tool bar, the left rail and panel, the tools' column, the model's room,
  the view cube, the right column, the timeline), round from the last to the first; Left and
  Right walk the app bar and the tool bar (`FocusGuard.bars`) and a row
  marked `FocusGuard.along` (the parts' palette) round their ends; every
  button of the frame's bars, its menus, the left panel's tabs, the
  palette, the inspector's actions, the timeline's and the rails' is
  `by_keyboard`, ringed in the theme's focus colour while the keys are on
  it (`tools/probe.sh toolcolumn_probe --parts=keys --pictures=DIR`:
  keys_NN_ZONE.png at each zone's first, keys_ring_select.png). A click never keeps
  the keys on these (`FocusGuard.by_keyboard`), and `Access` puts every
  button made with no focus in reach as it is made: menus, dialogs, the
  sign-in screen. The sign-in screen and Main's inset dialogs are
  `FocusGuard.OVER`: while one shows, F6 and Tab go into it and Tab in its
  fields goes on (`a11y_keys_probe` walks the sign-in screen offline;
  `BRICKWORKS_API=http://127.0.0.1:PORT tools/probe.sh a11y_keys_probe live`,
  with `tools/web/relay_server.mjs PORT` and .env, signs in by keys alone
  with a minted code and deletes the account). Return on a part takes it with its
  ghost at the middle of the view; W, A, S, D and the arrows move the view
  under it, Return puts it down (`Main._aim_by_keys`). Settings, Interface
  size (85 to 150%, `ShellPrefs.interface_size`) multiplies
  `Main.screen_factor`, as far as the frame keeps 620 units down
  (`Main.sized_factor`: 150% is 140% on a 1280 x 800 laptop); a phone's
  point-sized controls too (`Phone.per_point`; the row of tools shares its
  width and goes to pictures alone where its words do not fit,
  `PhoneShell._share_row`). Settings, Reduce motion, or the OS asking for
  less with Settings unset (`BwTheme.reduce_motion`, every caller since
  uifit1229): no build animation, no shimmer on a waiting picture, no camera
  easing or first house's turn, no column slide, no code boxes' shake, no
  seat drop in Simple, a link's motion once, kept, and Buzz as you build off
  unless chosen.
  Checks: `tools/probe.sh a11y_names_probe` (windowed, 1400x900 and
  `PROBE_SIZE=1280x720`, signed in as a throwaway account through the
  sign-in screen, needs .env: every operable control has a name in English
  and in German, German as the app's own de.po reads it, then the window
  put in German and read again; through the sign-in screen, the frame, the
  bin's tabs, a selection and the dialogs it asks for, every dialog and
  panel the menus open, the assistant's with it shown, My collection's
  rows with parts owned, a11y_modal_probe's and dialog_look_probe's
  dialogs and every other dialog in the window, 116 walked; a name a screen
  reader alone hears with no German is no name, a part's, colour's or
  model's name and words drawn on the control excepted; `-- --shots=DIR`
  keeps a picture of each walk. 0 of 2,937 without, in either language, at 1400x900 (smalls6; 4 and 3 in German before it: the panels' header rows and the program box); on pre261
  45 of 2,792 without and 273 without in German, How many among them;
  666 of 1,888 on m166), `a11y_keys_probe` (from
  launch by keys alone: toolbar, a part, put down, a colour, the view cube),
  `a11y_motion_probe` (each of the three moving, then still), `reduce_motion_probe` (headless, 19 checks;
  the design system's `BwTheme.reduce_motion` from each answer: the engine's -1, which the web and Linux give,
  is no preference and motion plays, its 1 and a browser's prefers-reduced-motion keep still, Settings' Reduce
  motion wins over all, a check's `reduce_override` stands in for the system, headless keeps still; on pre261 3
  FAIL: no answer by parts, Settings never reached the design system; run in a window it reads the engine's own
  answer there; (c), 18 checks more, each of the app's ten motions that read Settings alone, with the OS asking
  for less and Settings unset, then with motion allowed: camera glide, turn_round, BuildPlayback play and
  play_new, the frame's SideDock, CodeBoxes.shake, SimpleLayer's seat, FeelAudio.touch, Main's link motion; on
  2d9d235b8 9 FAIL, the OS's ask unheard; playlink_probe's case 6 plays the link once, kept, by the OS's ask),
  `a11y_size_probe` (85% and 150% at 1280 x 800, nothing off the window,
  pictures in shots/a11y_size/), `a11y_modal_probe` (APP_UX7 #15,
  2026-11-08, `bench/results/a11ymodal-2026-11-08/`: windowed, 1280x720 and
  `PROBE_SIZE=1400x900`; the app run again under `dbus-run-session` by
  `tools/a11y_tree.py`, which sets the private bus's
  `org.a11y.Status.ScreenReaderEnabled` as Orca does, so Godot's own "auto"
  accessibility comes on, and reads each window back over AT-SPI as Orca
  finds it: pointed at (its title bar's middle and its own) and read up
  through the parents, or else from the last focus event;
  signed in as
  a throwaway account through the sign-in screen, needs .env: About, New's
  question, Import's chooser, Save as and its "replace it?", Reference
  picture and a11y_names_probe's openers each up in turn, and every window
  over the app judged: a dialog `ModalDialogs` holds, or a dialog's own
  question, is MODAL, anything else is not, and the focus is inside the top
  one, also after the keys are taken from the window and given back. On
  pre261 every held dialog read as a plain dialog: dialogclose had made them
  not exclusive, and Window's accessibility update says FLAG_MODAL is
  `exclusive`); `a11y_tree_probe` (a11ytree, 2026-11-09,
  `bench/results/a11ytree-2026-11-09/`: windowed, 1280x720 and
  `PROBE_SIZE=1400x900`, the same private bus and sign-in; `--dump=DIR`
  also writes Godot's node tree and the browse as JSON). Three faults of
  Godot 4.7.2 / AccessKit 0.22, each put right in `src/ui/access_tree.gd`
  (`AccessTree`, added beside `Access` by `Shell.build`, inert until a
  screen reader is on, and on the web, which has no screen reader tree):
  browsing the window from its root (as Orca's flat review walks each
  element's children) reaches the menus, toolbar, parts bin and its search,
  the view (the view cube, a panel, and its buttons), the properties and
  the status line, in the order they are laid out (accesskit_consumer
  0.38's `next_filtered_sibling` ends a list where an element of no role
  and no children is followed by a hidden one with children: on pre261 the
  window's list ended at Model name, 0 of 34 toolbar buttons reached; each
  such element is given an empty internal child); each panel a person puts
  away (Escape, its command, its Close button) is gone from the tree the
  frame after, and Clear the baseplate's question brought up where it was
  is found by pointing (`CanvasItem::set_visible` queues no accessibility
  update in 4.7.2; on pre261 the pointer found the panel put away); every
  embedded window and menu is said where it is drawn, within 2 px
  (`Window::get_accessibility_transform` undoes only its parent's own
  offset: the File menu was said 121 px right of where it is drawn; each
  window without a script is given `src/ui/placed_window.gd`, and
  `AccessTree.place` sets its transform in its own update). A fourth,
  not put right: AccessKit hit-tests an embedded window below the
  elements after its parent, so a menu over the toolbar is not found by
  pointing (browse it instead); `tools/web/app_a11y_flow.mjs` (preview
  check `app_a11y`: both sizes at 1280, every size on a phone at 390 x 844
  and 844 x 390 and at 150% with the assistant's drawer open (fitted again
  as the size changes, `Main._fit_drawers`: least widths given for more
  room brought down to the drawer's and a link too long for it ending in an
  ellipsis, `TouchSizing._fit_least`; the panel's 340 and the Console
  link's 332 held a 230-unit drawer 360 wide at 150% on a 390-point
  phone; a control below the screen in the drawer is scrolled to by a
  finger on the list the app says it is in (its `list` rect: Settings'
  sections down the dialog's left at 844 x 390 and 150% stood still under
  a drag at the screen's middle, rel-m401), dragging the list by its words: a field keeps a press for itself,
  Godot's LineEdit, so a list dragged by its key field does not move; each
  size measured once Settings' Done is heard and the controls have held
  still across two tellings, 2.5 s: under load rel-m430 and rel-m434 read the
  closing Settings' rows as clipped, reds12; `--size=844x390 --throttle=N`
  runs one size on a slowed CPU), and whether a
  screen reader in the browser hears the app: it does not, Godot builds no
  AccessKit for the web). Orca on the desktop: in a private
  `dbus-run-session` (never the owner's bus) start an Xvfb,
  `/usr/libexec/at-spi-bus-launcher --launch-immediately`, `orca --replace
  --debug-file=FILE -u PREFS` with HOME and XDG_* in a scratch folder, and
  `godot --path . --accessibility always --script HOLD.gd` (a script that
  instantiates `src/main.tscn` and waits: under `--script` there is no
  sign-in); give its window the keyboard with `XSetInputFocus` (no window
  manager) and press Tab through XTest. FILE's `SPEECH OUTPUT:` lines are
  what Orca says: "Model name entry", "New, Ctrl+N push button", ...,
  "Select, V toggle button pressed", and the status line's "opened Car — 61
  bricks" as it is said.
- `what the app is busy with` (`src/ui/working.gd`, `Working`, 2026-10-12): the
  one progress pattern for every slow thing, at the left of the status bar in
  place of the hint while it lasts — the words ("Laying out 9,429 parts in
  steps… 3,200 of 9,429"), a bar that fills where the work is counted and a
  block that runs along it where it is not, and Cancel where stopping makes
  sense; gone when it is done. The owner asked for it after pressing Timeline
  on a big model and seeing nothing for seconds. Work reports to a
  `Working.Job` (`begin`, `say`, `count`, `due`/`next` for FramePace slices,
  `shown`, `end`; a probe or the command line has a job and no bar); the bar
  is brought up to date at most every 250 ms, and on the web not again until
  the card has drawn its last change (`GpuFence.put`/`passed`, the fence the
  picture reads wait on), since every frame drawn draws the model too: in a
  browser drawing in software over Orthanc, redrawn every 250 ms regardless,
  the frames queued up behind each other and the timeline took 77 s instead
  of 8, and the booklet's first part picture waited 17 s for them. `shown()` waits for a frame to be
  drawn, not for the next process_frame: a press is handled before its
  frame's processing, so that is the same frame, still to be drawn. Reporting now: Timeline (`StepsBar.start`, worked out by
  `Instructions.plan_paced`, Cancel or Timeline again stops it, and an edit
  meanwhile does), Instructions (`BookletMaker.job`: planning, the parts, the
  views, the steps, counted, with Cancel, and the line also in the tab the
  booklet goes to on the web), LEGO Art's Build (`MosaicArt.put_down_paced`),
  Brickify (beside its panel's own line; its spinning preview stands still
  while it works and on the web turns only once the card has drawn the last
  turn, so it queues no frames ahead of the bar — though the bar still waits
  for whatever else the card has in hand, a picture being read among it:
  125 ms and 4.9 s in two runs, 4.3 s before, 2026-10-13), opening a model (from a file, Open's list or Recent,
  `ModelBar.open_with_progress`), one long frame, said first. Put down a
  slice at a time with the bar counting, Orthanc's open in a browser
  drawing in software took 15.7 s against 3.7 s in one frame, with the
  page's state told only every two seconds (it was 15.9 s without that, so
  that was not it), and 8.8 s in slices of a tenth of a second (2026-10-13):
  every frame given back cost more than the work done in it, so it is one
  frame again, and a delete, undo, redo,
  New or Clear of 300 parts or more (`EditVerbs.BIG_CHANGE`), one long frame
  each, said first. Made a slice at a time, a delete of all of Orthanc in a
  browser drawing in software took 231 s instead of 1.2 and its undo 19 s
  instead of 2.3, with an 8 s frame after the delete not yet explained;
  each slice changed what is on screen, the selection's outline among it,
  which is the likeliest cost (2026-10-12), so they are one frame again. Not the parts bin's pictures: their tiles say they are
  coming, and a line as well came and went with every scroll and drew the
  window again each time; each is read back after the card's fence instead
  (`PartThumbnails._render`), which took the bin's first open from eight
  seconds of the page held to half a second. In the shared model's viewer
  the status bar is hidden except while there is work (`StatusBar.only_the_work`).
  The page reads it as `brickworksState.working` and `window.brickworksWork`
  (when each job was first drawn and when it ended, in the page's clock), and
  Cancel as `brickworksControls.work_cancel`. Proves it: `progress_probe`
  (windowed, Orthanc and the car: the bar up in the frame pressed, before the
  work; the timeline's longest frame against 200 ms; the sub-assembly
  search's longest frame of its own, process to drawing, against 100 ms,
  judged in software too (one frame of 161 ms on b79d427: `_find_assemblies`,
  `_contract` and its loop walk `_cycles` are a slice at a time now, and the
  flexible things' search `_find_bundles` too, 120 ms to 58 ms windowed on
  2026-10-16); the same steps as
  `Instructions.plan`; Cancel and a second press stop it; Open's list says
  "Opening…" before Orthanc lands; delete all and undo say so first; Check
  stability and Everything connected through `Shell.run` on Orthanc, and
  Everything connected as the properties panel hands it to `Shell.attend`,
  the bar up every frame until their work is done, the cost kept for them
  at least as long as the work was seen going, and no "async function
  without await" caught from the engine (an `OS.add_logger` Logger); the
  car's booklet counted and stoppable) and
  `tools/web/progress_check.mjs` ([web](web.md)).
  Every command, too, without asking (2026-10-13, the owner: "when I clicked
  'Save and then new' it seemingly froze the app … for probably all actions
  comprehensively"): `Shell.run` (the menus, the toolbar, the context menu),
  every key that is a command's shortcut (`Main._unhandled_key_input` →
  `Shell.command_for_key`), and the dialogs' and the properties panel's
  buttons (`Shell.attend`, `ModelBar.attend`) go through `Working.attend`.
  It keeps what each command cost by how much it had to do (`Shell.work_size`:
  the selection for one that works on it, what is in hand for Paste, else
  the model's parts, in sizes going up by fours), kept between visits in
  `user://command_costs.json` (not read or written under `--script`); one
  known to be slow — the least of its last and its average cost over
  `SAY_FIRST_MS` (150), or `Shell.SLOW_FROM` before it has ever run — has
  the bar up with its own words (`Shell.DOING`: "Saving…", "Mirroring…")
  and drawn before it runs, the frame after. `SLOW_FROM` was swept on
  Orthanc with `command_probe --judge` (2026-10-15): every command holding a
  frame a fifth of a second or more there unsaid is in it (Versions, the
  cut-away by axis, Make a sub-assembly, Same sub-model, Copy, Settings and
  Keys, Print on a part, the tour, the picture), and the minifigure builder
  and What do I need? from nothing, since they cost the same on the car (415
  and 385 ms). A command that goes on after
  it returns (a coroutine) is awaited to its end (`Working._Going`, called
  without await so only what it does before its first await counts as
  inside it), its cost timed to that end, and when it goes on more than two
  frames with no job of its own its words are on the bar until then. Every
  command's work awaits what it sets going (the menu lambdas, `_key_pressed`,
  `_save_named`, `ask_for_new`; the exports and Timeline call their work
  straight off rather than through a signal). Until 2026-10-13 it took a
  coroutine's result without await and looked for its
  GDScriptFunctionState, as Godot 3 did, so every async command (Check
  stability, Save of a big model, Everything connected) was timed only to
  its first await; and a debug build stops a caller that takes it with
  "Trying to call an async function without await", so there `Shell.run`
  took every one for finished at once, and one handed straight to
  `Working.attend` (a dialog's button, the properties panel's) stopped
  `Working.attend` itself, leaving every later command taken for one inside
  it. A command a browser only lets happen inside the press (a file dialog,
  full screen, a page) is never put off (`Shell.IN_THE_PRESS`).
  A probe that runs a command (`_shell.run`, a key) and reads the model a
  frame or two later reads it before a command said first has run: once it
  has been timed slow there, it runs only after "Undoing…" is drawn, up to
  three frames on. Read once `Working.is_busy()` is false. flreview's probe
  (bench/results/flreview-2026-11-15) read 10179 a frame after Undo, where
  an Undo of a nudge costs 240 to 440 ms (its copies following, the save,
  the steps): it found #894, #898, #944 and #952 "a plate up after one
  Undo, put back by the next", and there was no next; the Undo it pressed
  ran in the next part's turn. `nudge_undo_probe` (headless, 10179;
  `NUDGE_IDS`, `NUDGE_READ=frames` for the review's reading) presses Ctrl+Z
  once per nudge and reads once Working is done: each part and its copies'
  twins back exactly, by transform, the history as deep as before (smalls5,
  2026-11-18).
  Save, the exports and Share work out a big model's build order a slice at
  a time (`ModelStore.to_text_paced`, `text_for_file`, `save_as_paced`,
  `export_paced`; `ModelBar._on_save` returns whether it saved), with
  Cancel; "Save, then start new" starts new only once the save is made.
  Each is bound to the model it was pressed on (`ModelStore.model_now`, the
  world's generation, which every open and New moves on): after any wait,
  with another model on the baseplate it writes nothing and says "not saved:
  another model was opened" (`ModelStore.ANOTHER_OPENED`; Export, Share,
  Studio and Test it say theirs). Up to wholetext2 a Save or Export still
  writing when another model opened could write that model under the first
  one's name (wholereview2 F1). `wholetext2_probe` cases `save_during`,
  `export_during`, `text_during`, `paced_during` open another model or begin
  New a frame into each.
  Publish is the model's from the press to the server's answer (pubbind):
  its link, remix and moves are taken with its text, and the model is
  checked again after every wait. Opened before the send, nothing is sent
  ("“A” was not published: another model was opened."); after, the model
  open now is given nothing and the status names where the first went
  ("Published “A” at …, but another model was opened meanwhile"). wholereview3 F1 had 10030-1 sent as the other's next
  version and the other given its link. The same binding: Ask in Talk,
  Enter (the entry goes to the link published), Take down (the link pressed
  on), Clear (asked about one model, never empties another), Save's
  name-taken question (the name never lands on another), a link's copy and
  MCP open_model link= (never saved into the person's models as the copy),
  and a design run of the assistant (`Assistant._model_gone`: its reply,
  stream and next tool never build on a model opened meanwhile; its model
  is its document's, the ticket `Builder.carry` takes of the document
  shown, so `pubbind_probe --cases=assistant` clears the shown document's
  world: a world of the probe's own, in no document, ended nothing, 4 FAIL
  from the documents until dlgold, 12-08). The share
  panel shows the model on the baseplate while it is open
  (`SharePanel._show_model`, `_follow_model`): nothing typed for one model
  is published with another. Every act of the panel (Publish, Share
  progress, Enter, Ask in Talk, Take down) runs between `_begin_act` and
  `_end_act` (pubbind2): the panel holds the pressed model while any runs,
  and every way out (done, refused, signed out, failed, another opened)
  ends with the model open shown, the status naming the pressed model
  ("“A” was published at … but not entered", "The question about “A” was
  not asked: …"), in de/fr/es too. pubreview F1-F3 were exits that skipped
  it. `pubbind_probe` (headless) drives each with the server stubbed
  (`ask_fail`, `ask_moved`, `enter_server`, `enter_enter` are F1-F3);
  pubreview's own probe (branch pubreview e4c8e004c); wholereview3's p3
  (`wholereview3_probe --cases=publish_during,publish_small`, branch
  wholereview3) both ways.
  Instructions are the model's they were pressed on too (instrbind):
  `main._export_booklet` takes `model_now` at the press, and BookletMaker
  is bound (`maker.bound = ModelStore.still_as_now()`, the model's
  `edition`: generation, edits less the open's own landings, outside
  changes, the history's depth and last step). Another opened, or an edit,
  while it plans or draws stops it (`_stopped`, `_PlanJob` cancels the paced
  plan): the part file and the tab are freed, nothing is written, and the
  bar says "Instructions stopped: the model changed", never "wrote". Up to
  instrbind the Brandenburg Gate's booklet was drawn of the fox opened over
  it (tworev3 plainswitch). The same binding: a session's booklet pages
  (`SeeTools._booklet_page`), its layout reads and page edits
  (`AppTools._laying_maker`, `LAID_CHANGED`), the page editor's pictures
  (drawn again), a picture and a 3D file (`Exports.take_picture`,
  `model_3d`, `MeshExport.bound` checked in `_between_parts`: "not exported:
  the model changed while it was written"), and a render, a mechanism's
  recording and a pose animation (bound to the generation only: an edit is
  drawn as it comes; another opened cancels the renderer, keeps no frame,
  and says "Not rendered: another model was opened."). `tworev3_book_probe`
  (windowed) opens the fox or deletes a part as the maker begins
  (plainswitch, plainedit) and mid-draw (midswitch, midedit), then presses
  again for the whole booklet of the model now; `whole` is the control.
  The audit is `src/dev/command_probe.gd` (windowed or headless; `--judge`
  fails a command over 250 ms of its own work in one frame that was not
  said first): every command in the shell's table on Orthanc and the car,
  the selection everything where one is needed, undone after, its exports
  into `user://command_probe_downloads` (`Download.folder`), never
  Downloads. It found, on Orthanc on the desktop: taking all of it off
  (Delete, Cut) a minute on one frame, because every part removed ran the
  whole model's after-edit work (`Main._edited_soon` now runs it once a
  frame); Same colour, Same part, Same part and colour over a minute each
  with all of it selected, asked part by part (`SelectBy.matching_any`);
  Everything connected 14 s (`EditVerbs.select_connected`, paced, with
  Cancel; the properties panel counts the joined parts up to 500,
  `Inspector.JOINED_MOST`, since every click on one part of Orthanc counted
  all 9,428); and Save 2.7 s with its build order on one frame. Writing a
  file sorts by a key the engine compares and writes whole numbers straight
  off (`ModelStore._in_file_order`, `LdrModel._line_numbers`): the same
  bytes, checked on car, castle, Orthanc, house and station, Orthanc's
  text in 300 ms instead of 390. In Chromium on SwiftShader on a loaded box
  (`progress_check.mjs`, Orthanc): Save held the page 3.3 s with nothing on
  screen, and now has the bar up in 100 ms and holds it 0.9 s at most; "Save,
  then start new" the same, 139 ms and 0.9 s; Delete of all of it 130 s,
  now 1.3 s; Mirror of all of it 125 s, now 20 s, most of it drawing all of
  Orthanc outlined as selected (an 8 s frame in software, which also holds
  the bar back: the selection outline's cost, not the command's); Shift-E
  4.6 s unsaid, now said in 69 ms.
  Each row also prints what the status bar said the command came to, so a
  quicker command is seen to answer as before, and for the booklet the
  planner's and the booklet's laps and when its first page of steps was
  written; `--within=instructions.first:15` holds that first page, not the
  whole booklet, to its seconds (APP_UX3 bigmodels2).
- `snap and turn step`: the toolbar's Snap (stud, ½ stud, ½ plate, free, 1 LDU) sets
  where a part in hand or a carried group can land across the ground
  (`Builder.snap_across`) and how far the arrows nudge a selection across and,
  with Shift, up (20/8, 10/8, 10/4, 2/2, 1/1 LDU; 1 LDU, finer than the lattice's
  2 LDU cell, nudges by `Builder.move_selection_by` through `Main._nudge_ldu`).
  Turn (90°, 45°, 22.5°, 15°, 5°, 1°, written "22.5°" by `Toolbar.turn_said`) is how far
  `R` and the Rotate tool turn a selection (`Builder.turn_selection_by`; off a
  right angle the parts stand off the grid as turned covers). 1 LDU, 22.5° and 1°
  since lduinspector (APP_UX15 F4): `lduinspector_probe` (PROBE_SIZE=1440x900) reads
  both menus, R at 22.5° writing 0.92388 and 0.382683 and the 1 LDU arrow moving the
  line 1 LDU. The part in hand
  turns a quarter on the studs; on a round joint 45°, or the turn step if
  finer (`snap onto a joint`).
- `lock parts`: `L` (Edit, Lock the selection) locks it: no click, box,
  select-by, tool, paint or removal touches it until `Shift-L` unlocks
  everything (`Builder.locked`). Not saved with the model; Open forgets it.
- `stud grid` (`src/ui/stud_grid.gd`): View, Stud grid, or the grid button:
  lines between the baseplate's studs, every fourth brighter; with no
  baseplate, over the ground the floor covers (`FloorLayer.area`).
- `floor` (`src/render/floor_layer.gd`, `src/parts/model_floor.gd`): what the
  model stands on, per model, laid by every open a person makes (the bar's
  `opened`, as the open's own; `Main._open` leaves it to its caller, and the
  docs' windows opened there alone, so a file whose floor was a baseplate
  stood on nothing laid and View, Floor's same baseplate did nothing: their open
  step now opens as File, Open does and refuses a picture whose floor
  `FloorLayer.is_stale`, apphunt2; `floor_lay_probe`, headless). View, Floor: Baseplate 16, 32 or 48 square, or
  any size in eights (Baseplate, other size…, cut into the baseplates LDraw
  has: 24 x 24 is a 3334 and a 3497), in a colour baseplates come in
  (Baseplate colour); Grid floor (no plate: a faint ground with a line
  between every stud); No floor. With no plate the model's shadow still falls
  on the ground (`floor_shadow.gdshader`: a quad at y = 0 lit by the sun alone,
  in the grey of the view's background where the sun reaches it — its own
  grey under Forward+ (`FloorLayer.LINEAR_SHADOW_TINT`), as the web's
  Compatibility grey drew a pale disc on a GPU — faded out
  round the model as far as its shadow goes, refitted as it grows by
  `FloorLayer.follow`), so a part on nothing does not float; on the grid
  floor the grid's own ground takes it, lit by the sun alone. `floor_probe`
  compares the view with and without what takes the shadow (the pair in
  `shots/floor/shadow_<floor>_with.png`, `_without.png`), on the GPU under
  `gpu` as the suite runs it and in software for the web's renderer, and
  `idle_check --floor=none` that it costs no frame standing still. Godot's
  shadow to opacity drew nothing in the Compatibility renderer. The same in the properties with nothing
  selected (`FloorPicker`, two rows under the header), and Settings, New
  models start on (`ShellPrefs` `new_floor`; also View, Floor, Start new
  models on this floor). Each choice is one undo (`Builder` step `floor`) and
  nothing built moves; plates are centred on the model and tiled to cover it,
  as the one 32 x 32 always was. A baseplate is scenery (`ModelStore.scenery`):
  not saved, not counted. The baseplate is part of the model (View, Floor, or
  Part of the model in the properties) makes it a real part — counted in the
  parts list and shop lists, saved, step 1 of the booklet, in a shared link's
  count — and back, one undo each (`Builder` step `scenery`), nothing moving. A
  model with a baseplate of its own lying at the ground (`FloorLayer.own_plates`,
  a set opened from elsewhere) gets no plate laid under it, and is not lifted by
  its plate's thickness on open (`ModelStore.lift_for`); deleting the model's
  own plate brings the floor's back, and undoing that takes it away. With no
  plate a part aimed at nothing falls to the ground at y = 0 and settles on the
  same studs, so the first part lands exactly where it would on a plate; the
  box, Fit, the cut-away and stability all work against the ground. Saved as
  `0 !BRICKWORKS FLOOR BASEPLATE 32 32 288` / `GRID` / `NONE` in the head of
  the model (`ModelFloor.written_into`), in the autosave, saves, LDraw and
  Studio exports and shared links. A file that says nothing stands on the grid
  when another program made it — a set from the library (the Library, a set
  page's Open in the app, `open_model library=`, File, Open, a double-click,
  its autosave, Build together), a community .ldr (the first visit's car),
  an .io, an .lxf — and on the floor new models start on when Brickworks did
  (its `0 Author: Brickworks` line, saved before floors): `ModelFloor.unsaid`.
  A set had a 32 x 32 green baseplate under it, a car on a lawn (the owner,
  2026-11-04). `src/dev/set_floor_probe.gd` opens a set every way one opens,
  files made elsewhere, Brickworks' own of each floor and from before floors,
  6689-1 on its own plate, View, Floor's baseplate under a set (one undo,
  saved with the copy), and holds the status bar's verdict on the grid to the
  baseplate's (6043-1). A set's autosave and what a joiner is sent say no
  floor line, as the set's file, since metalines (an unedited save of someone
  else's file gains no `FLOOR GRID`): the grid goes beside the autosave
  (`ModelStore._floor_unsaid`) and in the snapshot's `~floor`, and both come
  back on the grid. Pictures are of the model: renders, Export picture, the
  share card, the Studio thumbnail, the booklet and the designer's own pictures
  show a baseplate only when it is part of the model (it is in the box), on the
  studio's clean floor otherwise, and never the grid or the shadow's ground;
  the view keeps the floor as chosen. `floor_probe` draws the example car on
  the default floor, with its plate made part of it, and on no floor. The designer chooses
  (`submit_design` `floor`, `floor_colour`): none for a vehicle, a baseplate
  in its ground's colour for a scene, made part of the build when the design
  is done, and says so in the chat.
- First visit's welcome (`src/ui/first_welcome.gd`, `FirstWelcome`, reached through `Later`;
  `Main._welcome`, firstbuild4): signed in with nothing saved here or in the account, one BwDialog over
  a bare baseplate, never the example car (`Main._maybe_start`: the car the start opened behind the
  sign-in screen comes off untouched; studiostart's rule for a new device), a BwSheet under 600 units
  across, the same family as Welcome back. Three doors, building first: **Build your first model**
  (`welcome_guide`, left out once the house was done or skipped), **Start from a blank plate**
  (`welcome_blank`: File, New, nothing asked), **Open a file** (`welcome_open`: File, Open, called inside
  the press so a browser's file chooser opens; "A model from this computer", "this phone" where the phone
  shell is up, "this device" on a tablet: `FirstWelcome.device`, `open_line`, uxaudit14 #9); at its foot Build with Simple | Full (`start_simple`,
  `start_full`: `Main.use_controls`, switched at once and kept, the welcome still up). No AI on it. ×
  or Escape puts it away; a model opened behind it (the bar's `opened`) puts it away too. It replaced
  StudioStart's first-visit card (Start in Simple, New model) and the old FirstBuild offer line.
  `firststart probe` checks it at 390 and 1280, `carrev2 probe` the bare start. Its doors are
  named in its `controls_by_name` itself, so the counter keeps which one a first visit took
  (funnel: named only where they were made, all three were dropped as unknown names).
- First part in hand (`src/ui/first_part.gd`, `FirstPart`, reached through `Later`; `Main._welcome_answered`,
  `Main._offer_first_part`; funnel, 12-10): the welcome put away by its × or Escape, or Start from a blank
  plate, with the plate still bare and the controls Full: a Brick 2×4 in hand (`Main._on_part_chosen`, the
  Place tool) and the first build's card (`FirstBuild.Callout`) over the plate's middle, "Your first part ·
  A Brick 2×4 is in your hand: click the baseplate to put it down. Parts has every other part." (a tap's
  words on a phone), its × (`first_part_close`, Not now) putting the brick back. Gone at the first part put
  down, Escape or another tool, another model opened, or the first build begun. Offered only within 20 s of
  the welcome's answer. The page is told `first_part` (web/tally.js counts it as the panel `first_part`).
  With any part in hand (the Place tool) over a bare plate, the status line's facts say what a click does
  with it, the part named, as the card says: "Click the baseplate to put the Brick 2×4 down" (a tap's
  words by touch, "the ground" with no plate; `Outliner.hand_words`, `Main._hand_part`; uxaudit9 #7: it
  said "Nothing built yet: pick a part"); the page is told it as `counts`. By a finger the part's ghost
  waits at the plate's middle where the card points until the first touch (`Main._aim_plate`,
  `FirstPart.aim_point`), never where the Welcome's × was tapped. `firstpart probe` checks it at 1280 and
  390, the status line at 1280 and the ghost at 390.
- `tour` (`src/ui/first_build.gd`, `FirstBuild`): Build your first model (firstbuild4), a house of eight
  parts (four 2 x 4 bricks, four 2 x 2 slopes: every one in Simple's tray as well as Full's Parts) in
  the studio's own places, nothing over the model; the tab says "My first house" from the first step,
  and the view is framed on the house once for the whole guide (`FirstBuild._frame_house`: beside the
  card its footprint about a quarter of the free width, over it three studs round). Every control the line names is named as its button names itself
  (`FirstBuild._named`: the registry's `bar_label`, its SHORT word; `_menu_of` for More's File;
  `PartsBin.said_name` for a part), never a literal.
  `/app?tour` (`--tour`) begins it as the studio opens. A card beside the glow (`FirstBuild.Callout` in
  the HUD, the theme's Popover drawn by the point, its tail on the glow, inside `Main._model_rect`, under
  a phone's sheets; uxaudit5 item 3) says the one next thing to do with the step ("Part 2 of 8") and
  **Skip**, the same at every size; while it runs the status line says no hint of its own (`StatusBar
  ._guiding`, `PhoneShell.status_words`, `SimpleLayer.hint`). The part in hand is drawn onto the glow
  from two studs round it (`FirstBuild.PULL`), and a part put down off the glow is refused gently
  (`Builder.may_put` -> `FirstBuild._may_put`: nothing placed, no undo step, the hand keeps it, the card
  shakes and says "Not there: put it on the glowing brick."); the control it names is ringed where it lives (`FirstBuild.Ring` in the
  HUD): the part's tile in the parts finder (`Main.parts_finder`, `PartsDock.show_part` /
  `PartsBin.show_part` scroll it into sight) or a phone's Parts, the
  colour at the panel's foot (`parts_hand_colour15`/`4`) or a phone's Colour, Rotate on the tool bar
  (with a part in hand it turns it, as R does) or a phone's or Simple's Turn, the app bar's Undo, the
  tab's Save dot (a phone's More, Save), Share at the end; a ghost in the scene glows where the part
  goes, and the hand is drawn onto it (`Builder.magnet`). The lesson comes from the house and the hand,
  never the input: part not in hand, wrong colour, wrong turn, then the glowing place; Undo is taught
  after the fourth part and the part put back; the person's own Save ends it (kept as done, "My first
  house"); Done or a part put down after puts the line away, or 20 s. Skip in one press, kept as
  skipped; Help, Take the tour (`tour`) begins it again on a plate of its own (File, New asks over
  unsaved work). Simple: its tray's tile (`SimpleLayer.tile_of`), its colours, its Turn; a finger's tap
  on the ghost puts the part (`SimpleLayer._guide_catches`). Simple's Turn (its button, the tool bar's,
  R) turns the brick in hand first (`SimpleLayer.turns_in_hand`), the selection only with none: it
  turned the brick just put down while the next was in hand. `first build probe` (windowed; PROBE_SIZE
  1280x800, 1440x900, 390x844, 360x800; `--simple`, `--light`, `--skip`, `--pictures=DIR`) checks the
  welcome (dialog or sheet, three doors, Build first, whole, no AI), the house finished by pressing what
  the card names in 40 presses or fewer, the ring never over the model's room, the card in it beside the
  glow at every step, no status-line hint under it, a place 4.5 studs off the glow refused (h), saved,
  kept as done, and Skip then Help.
  **Its own hand** (guidefix, docs/APP_UX16.md F1, 12-25: 8 of 25 who began finished): the part just put
  down shows no hand at all until the step has moved on from it, and then none over it while the pointer or
  finger stays on it (`FirstBuild._may_put` keeps its box as `_resting`; `FirstBuild._magnet` answers false,
  and `Builder.magnet` returning false hides the hand; Undo taking it back lets go of it in `_step`), so the
  next part in hand no longer stands there red and striped after every part. By finger on the web the aim
  after a tap was read at the page's pointer, not the tap's, which once drew a slope red on the slope just
  put down and once on the plate behind the house (guide_walk at 390). The turn and
  the colour are each taught once (`_turn_taught`, `_colour_taught`: the step their lesson was first on the
  card); from the next step each part comes into the hand turned to its glow and in its colour, once a
  step (`FirstBuild._ready_hand`; Simple through `SimpleLayer.hand_colour`), so Rotate is pressed once in
  the house (part 3) and the roof's red is never asked. Undo's lesson says "Part 4 of 8", the part it
  takes back (`FirstBuild._step_said`). Eight marks under the step (`FirstBuild.Marks`, a segmented line
  as thick as `BwProgress.THICK`, accent for a part in, `line_strong` for one to come), as many filled as
  parts stand. The card stands beside the whole house's box (`Callout.place`'s third argument, its tail
  still on the glow), and the house is framed in the room the card leaves (`FirstBuild._card_room`: a
  strip down the right where the room is wide, across the top on an upright phone, as tall as the card
  fitted at the width it stands at (`Callout.fit`; its own minimum read before its first fit was its
  words at no width, and at 390 in Simple the house went below the screen, simplefix), added to
  `CadCamera.over` for that framing alone). The page is told `guide.house`, `guide.marks`,
  `guide.standing` and `guide.hand_red`. `first build probe` (n) checks, just after each part goes down
  with the pointer where it pressed, no red hand (a picture `*_put_N.png` each), one press of Rotate, one
  colour lesson, the card's box clear of the house's at every step, the marks, and Undo's "Part 4 of 8".
  In Simple on a phone Rotate shows by the thumb while the card asks for the turn, with no brick chosen
  (`SimpleLayer._guide_asks_turn`), and is the step's ring (`simple_turn`): the house stopped at its
  third part there before (cae268608 the same). The card's head keeps "Part N of 8" first and Skip guide
  at its end at every step and size (`Callout._held_away` no longer moves Skip to the end away from the
  glow, which swapped them part to part on a phone); only the tail moves. Beside the card (a desk) the
  house is framed once for the whole guide, its footprint `FirstBuild.FILL` (0.27) of the free width
  (`_frame_house` fits a square round it with `CadCamera.frame_corners`); over it (an upright phone)
  `AROUND` studs round. `first build probe` measures the footprint's share at every step (0.25 at
  1280x800, 0.26 at 1680x1050) and that the camera's aim never moves between parts.
  **Made theirs** (yourhouse, docs/APP_UX16.md F2 and unit 3: every first house was the same eight parts):
  two last steps before Save. "Choose your roof" (`FirstBuild.ROOF_AT`, lesson `roof_colour`): six swatches
  on the card (`first_build_roof_N`, `FirstBuild.ROOFS`), a press painting all four slopes as one step
  (`Builder.paint_bricks`, one Undo); slopes in any roof colour still stand. "Add something of your own"
  (`OWN_AT`, lessons `own` then `own_put`): four chips (`first_build_own_door|window|chimney|flowers`,
  `FirstBuild.OWN`) and each part's glow at once (`_offer_ghosts`, placed by `_plan_own` from the side the
  view looks at: door and flowers before the front wall, the window by the side wall, the chimney across
  the ridge); a chip puts its part in hand turned and coloured (`_own_chosen`, Simple through
  `SimpleLayer.hand_part`), its glow takes it in any colour. Nine parts, "Part N of 9", nine marks; the
  page's `guide.step` is 1-8 parts, 9 the roof, 10 the own part, 11 Save, 12 the end, with `guide.roof`,
  `guide.own`, `guide.offers` and `guide.turning`. On a phone in Full every part comes in its colour
  (`_ready_hand`): Full's colours are a sheet of their own, and part 1 opened two. At Save the view turns
  once round the house in 2 s (`CadCamera.turn_round`, `round_share`; none under Settings' or the OS's
  Reduce motion, `BwTheme.reduce_motion`), the end card standing still beside it all the while (its boxes
  held from the turn's first frame, `FirstBuild._turn_held`: kept beside the turning house it slid under a
  press, housepolish), and the end card's head is a title (`Callout.title`, DialogTitle), the card staying
  until a choice (no 45 s while). Welcome back's village rows show the person's own house, drawn from the
  device's `first_house` file, else the village link's picture (`StudioStart._house_lead`; api's
  studioStart village gives `model`). `first build probe` (y): `--roof=CODE --own=NAME` (two runs give
  two part lists, "parts: ..."), a picture of the turn's middle, `--calm` (no turn), `--stay` (the card
  still up at 120 s). FILL is 0.35.
  **Tested whichever part is theirs** (housepolish, 12-26): the door, window and flowers stand on the
  baseplate's studs against the wall, and the share's test now stands the model on the baseplate its
  text says (`SharedPages._floor_laid`, `FloorLayer.laid_under`), holding what its studs take
  (`Tested._on_studs_of`); the flowers' one hollow foot goes on a stud, as the real flower's does
  (`_plan_own`), not between four. By finger a part just come into the hand (the parts sheet, a chip)
  is drawn nowhere until a finger is on the model (`FirstBuild._finger_waits` in `_magnet`): it stood in
  the screen's corner where the sheet's tile was tapped. `housetested probe` (headless): the house with
  each own part Tested, four held-by-nothing cases still caught, the note in German;
  `sharer probe` builds with the door and checks the updated link is marked Tested.
  **Counted** (guidecount, docs/APP_UX16.md unit 2): `FirstBuild._tell` pushes `{name, n, ms}` to
  `window.brickworksActs`, and web/tally.js counts each as a row of its own (GUIDE_ACTS, not once a
  visit): `studio.guide_begun` (n: 1 the Welcome, 2 `/app?tour`, 3 Help › Take the tour; Bring it back is
  none), `studio.guide_step` (n: the parts in a row from the first, ms since begun, each told once a run,
  so 9 is the own part in, Save next), `studio.guide_done` (ms) and `studio.guide_skipped` (n: the step the card
  said, 11 at Save; ms). The server keeps their n as which, not how many (`api/_analytics.js WHICH`: a row
  costs act's beacon budget one, n up to 64). The Welcome shown is the panel `first_welcome`. `first build
  probe` (m) reads what the guide told and the beacon web/tally.js builds of it in node
  (`tests/fixtures/insights/guide_acts_check.mjs`): begun, steps 1-9 rising, done; `--skip-at=5` begun,
  steps 1-4, skipped n 5; `--skip` the Welcome's begun, two End guides, Help's begun 3.
  `tests/test_insights.py::test_the_first_builds_guide_is_counted_step_by_step` holds the names, the rows
  and the server's keep.
  **In a browser** (uxfixR, 12-10, uxaudit8 #1): the page is told where it is
  (`window.brickworksState.guide`, `FirstBuild.page_state`: step 1-8 a part, 9 the roof, 10 the own part, 11 Save, 12 the end, 0 not running;
  lesson, the card's words, away, kept, and the glow's and card's boxes on the page), so a check puts a
  part on the glow's middle. uxaudit8's walk aimed round the card and its second click, 20 px left of
  Skip's word, was inside Skip's box: the guide ended with nothing said, and read as vanishing after one
  brick. Skip ("Skip guide") now stands at the card's head end away from the glow, and the card steps
  back along its side until Skip is `Callout.MIN_AWAY` (80) points from the glow (`Callout._held_away`,
  the tail reaching all the way). After Skip the card stays `FirstBuild.BACK_MS` (10 s) saying "The guide
  ended here: Help, Take the tour brings it back." with **Bring it back** (`first_build_back`,
  `FirstBuild._resume`: the guide on its model again at the part it was at, Undo's lesson kept, no longer
  kept as skipped); another model or tab, or the time ends it (`_end_back`), and when its time runs out
  the status line keeps those words 30 s. A part put down meanwhile no longer takes it away (uxaudit9
  #10: the click the hand was about to make put the brick down and took the offer). Skip asks once
  (uxaudit9 #10, a walk's click round the card the third time): "End the guide? Help, Take the tour
  brings it back any time." with **End guide** (`first_build_end`) and **Keep going** (`first_build_go_on`,
  the card's primary) in its foot, the guide going on under the question (`FirstBuild.asking`, the page's
  `guide.asking`), which goes with Keep going, the step moving on or `ASK_MS` (12 s). Both whiles are the
  person's clock (`FirstBuild._seen`, polish1): counted from the frame after the card shows the offer,
  each frame `SEEN_FRAME_MS` (50 ms) of it at most, so a slow phone's or a loaded box's long frames take
  none of it; the page tells `guide.back_left`/`back_ended` and `guide.ask_left`/`ask_ended` ("time" when
  its while ran out). `first build probe` checks Skip's distance at every step and, with `--skip`, the
  question, a 4 s frame taking under 1 s of the question and of Bring it back, Keep going, End guide, a
  part put down keeping Bring it back, the step it returns to, the card going when left alone (never
  before its 10 s on the wall) and the status line's words after (the lead, 12-11). `first build browser flow` (`tools/web/first_build_flow.mjs
  --url=<relay with --static=build/web> --out=DIR`, preview check `first_build`; `--walk` replays the
  walk's presses for the record) checks a stranger's plain /app (a person's browser, nothing kept, the theme
  the system's) at 1024 light and 1440 dark: Part 1 of 8
  beside the glow, two parts each on the glow's middle and the next part's card and glow within 10 s,
  Skip 80 px or more from the glow at each, then Skip asking, End guide ending it with those words, a
  part put down where the glow was keeping Bring it back, and Bring it back returning the guide, the
  next part's card within 10 s of its part put down. Flows that put the guide away press
  `first_build_skip` then `first_build_end`.
  **Its own tab's** (uxfixN, 12-10, uxaudit7 #2): `FirstBuild._doc` is the document shown as it began
  and its glow lives under that tab's builder; another tab shown (`DocumentManager.active_changed` ->
  `FirstBuild._on_tab`), its card, ring and glow go, that tab's hand is free (`Main._make_document`
  clears the copied `magnet` and `may_put`, which every new tab was refusing parts through), and
  `FirstBuild.guiding()` is false, so the status line, Simple's tray and a phone's bar say their own
  hints (`is_running` is the lifecycle, `guiding` the UI's question); back on its tab it carries on at
  the step it was at. A model opened into a tab of its own leaves it waiting; its tab closed, the next
  Take the tour begins afresh. On an empty model Save says "Nothing to save yet: put a part on the
  baseplate first" and asks no name (`ModelBar._on_save` on `ModelStore.has_parts`, which leaves the
  baseplate out: counting it kept an empty named model), and Share, greyed at a desk and on a phone
  alike, says "Nothing to share yet…" in its tooltip and when pressed (`ModelBar._share_waits`,
  `PhoneShell._share_waits`). `firstbuild tabs probe` (windowed; PROBE_SIZE 1440x900, 1024x768
  `--light`, 390x844; `--pictures=DIR`) checks all of it on a new tab and back.
  **The next build, a small car** (nextbuild, docs/APP_UX16.md F4 and unit 5): the house is the first of a
  short line of guided builds (`FirstBuild.build`: `BUILD_HOUSE` 1, `BUILD_CAR` 2). Offered once
  (`FirstBuild.next_offerable`: the house "done", the car's own pref `next_build` neither done nor
  skipped): on the house's last card as a quiet **Next build: a small car** (`first_build_next`) under Keep
  building, and in Welcome back as the card that leads it (`start_next`, `StudioStart._next_card`,
  page state `next_offer`). Pressed, the house is kept as done and the car begins on a plate of its own in a
  tab beside it (File › New's), named "My first car" (`FirstBuild.begin_next`, begun's n 4 from the card, 5
  from Welcome back). Nine parts (`FirstBuild.CAR`): a 2×8 plate held in the air where the car will stand
  ("air"), a 2×2 plate with wheel pins under each end ("under", "under_other"), four wheels 4624c01 on
  the pins ("wheel"), the seat and the windscreen ("seat", "windscreen"); each part comes in hand turned
  and coloured (the house taught both), no Undo lesson. **Search**: the wheel (Full only: Simple's
  Specials hold it), the seat and the windscreen are found by name (`FirstBuild.SEARCHED`): lesson
  `search` rings the search where the person types (the parts browser's, a phone's Parts then its
  sheet's, Simple's More then `simple_more_search`), then `pick` rings the tile the search listed
  (`_found_tile`); the words the card says to type are each language's (de Rad/Sitz/Windschutzscheibe,
  PartWords hears them; `seat` was added to `PartWords.NOUNS`). **Play** (step 10, lesson `play`, head
  "Drive it"): the card's **Play** (`first_build_play`) drives the car out and back
  (`FirstBuild._play_it`: `MotionPlayer.drive_path` 6 studs, frames drawn by `BrickWorld.set_drawn`,
  nothing kept, no step), its wheels turning on their pins; then Save, the view's turn, and the end card
  "Your first car is built" with Share it its primary and no village. Every end card's answers are one column
  (`FirstBuild._end_answer`, in the Callout's foot under the steps' own row): each the card's width, the
  one primary at the head (the house's Put it in the village, the car's Share it), every other one a
  SecondaryButton, Keep building last (the car's had a pair at the right over two quiet link rows at the
  left, backpolish). Done tells `studio.guide_done` n 2
  (the house's n 1). Simple offers a part on the guide's glow wherever it is (`SimpleLayer._offered` asks
  `FirstBuild.holds_hand`), so the plate in the air and the holders under it go down there; and a guide's
  glow takes a wheel aimed at its pin (`Builder.update_preview`'s joint path asks the magnet). A whole
  wheel (rim and tyre one part, `Bodies._whole_wheel`) turns on its pin as its rim does: read as a bare
  tyre held on its wheel, 4624c01 was joined to the holder and no car of them rolled; a gallery card's words
  are as before (`Playable._carries_whole_wheel`: a body with whole wheels on its pins still holds a tyre, so
  5761-1's swivel is no steering, `moves probe`). `next build probe`
  (windowed; PROBE_SIZE 1280x800, 390x844 `--simple`, `--return` through Welcome back;
  `--pictures=DIR`) walks it by presses: the offer, every step's ring and card, the searches typed, the
  holders under the plate, Play's four wheels turning more than a round and the car back where it was
  built, Save, the end card, what was told (done n 2, the beacon in node), the saved car Tested with four
  wheels found, and the offer gone after; at the house's end and the car's, the answers one column, one
  primary first and the rest secondary, pictured light and dark (`<tag>_01_house_end_<theme>.png`,
  `<tag>_end_<theme>.png`).
  **Coming back: one next thing, and what was made** (returnnext, docs/APP_UX16.md F5 and unit 6): Welcome
  back (`StudioStart`) leads with one next thing in `_lead_slot` (`StartLead`, `StudioStart._lead_now`,
  page state `lead`): the next guided build while one waits ("next": the car's card under "Next build",
  Start building `start_next`), else this week's quick build ("prompt": the week's box `_prompt_box` moved
  up from beside What came back, Start `start_prompt`), else Continue ("continue": one button, Continue
  “the newest model”, `start_continue`, its tile staying in Continue). Its button is the screen's one
  primary: under a next build the week's Start is a secondary button beside What came back; with Continue
  leading the week's box is not shown and What came back has the width. While the server is asked, or
  when it did not answer, the week is expected where the last answer had one (`start_seen` "prompt"); not
  answered ("away", `StudioStart._week_unknown`), the week's place stays with its Retry beside What came back
  even while Continue leads (`loading probe` (c)). The saved models are headed **Your models** (as File › Open
  heads them; it said "Continue" over a button "Continue “My first car”", backpolish), and under that heading,
  in `StartModelsHead`, one quiet line, the line of what this device has made (it stood between the lead's
  card and the heading, read as that card's caption),
  `StudioStart.made_line` (`StartMade`, page state `made`): "First house", "First car", the models saved on
  this device and their parts, and "built on N days this week" from two (the days a part was put down here,
  `MadeHere.built_now` on `Builder.placed`, ShellPrefs `built_days`, the last 14, the device's own calendar);
  a count of nothing left out, no streak. The studio tells the site in its browser the first house's state
  (`MadeHere.tell_page`, localStorage `brickworks.house`: {built, put} or {built, plot}; at every start, at
  the house's save and when it goes in), and `/app?village` (`--village`, `Main._maybe_start`) opens the
  house this device built to be put in (`Main.village_back`). `return next probe` (windowed; PROBE_SIZE
  1280x800, 390x844 `--simple`; `--pictures=DIR`) builds the house, comes back (the car leads), builds the
  car on the next day by a moved clock (`MadeHere.now_said`), comes back with no quick build (Continue
  leads) and with one (the week leads), checks the one primary each time, the line equal to what it built,
  "built on" gone eight days on, and /app?village opening the house. At each return, with the server answering
  and then away (`FakeShared.away`, the answer forgotten), it checks "Continue" said once at most (once where
  it leads), the line under Your models, the week's box and What came back level at their headings and first
  cards, and the week's card with no room under its button (its Start at the card's foot; the skeleton's brief
  as many lines as the last week's took, `start_seen` "brief"), and pictures each light and dark
  (`back_<w>_<state>[_away]_<theme>.png`).
- `settings` (`src/ui/controls_dialog.gd`, "," and Tools, Settings…; a BwDialog since
  12-06 through BwPanel, a sheet on a phone): its sections down the left (General,
  Navigation, Look, Sound and touch, Assistant, Updates; `settings_section_<id>`)
  and one section's labels and controls on the right, what each does its tooltip;
  on a phone the list alone, a section pushed over it with Back. Opens at General
  (`open_at(id)` for another); closed by its × (`settings_done`) and Escape. Every
  setting keeps its prefs key. `panels_probe` pictures it at 1280 and 390.
- `assistant on or off` (`src/ui/controls_dialog.gd`, `ShellPrefs.assistant_shown`,
  `Main.set_assistant`): Tools, Settings…, **Assistant**: one switch, "Show
  the assistant" (off builds by hand only; since uxfixF), kept on this device
  (`assistant` in `user://shell.cfg`) and, in a browser, in `localStorage`
  `brickworks.assistant` ("on"/"off", `ShellPrefs.site_assistant`), the one
  choice the site's Settings, Assistant shares and its model pages read
  (Change it with your Claude in More only while on). Who designs (AI:
  Claude…) shows only while on. Off, nothing of AI is anywhere in the window: no
  assistant column or rail (its key form, Sketch first and the connector's
  switch are in it), no Ask Claude in Edit or on a part and Ctrl+Shift+K (its
  key; Ctrl+K is Search commands and parts, the assistant on or off) does
  nothing, no View, Panels, Assistant or Tools, Claude connector…, no brief or Design
  with Claude in Brick Art, no Claude in Account, the sign-in screen, My
  collection or About, and Build your first model without its last line about it. The connector is held
  off (`ClaudeConnector.hold`): nothing switches it on, a sign-in or a
  connection to the account included, and Settings says "Claude connections
  are off while the assistant is off". On again, all of it is back and the
  connector as it was; its column opens, since it was asked for. A first visit
  builds by hand (a builder on Reddit, 2026-10-13: "a LOT of us… building
  freely and building things that are not AI designed"), and nothing over the
  model offers the assistant (docs/NEXTGEN.md 6, 12-06): Settings or Tools turn
  it on (`Main._offer_assistant` puts its line up only for a probe that asks,
  `offer_for_probe`). Anyone who comes for the assistant or the connector reaches
  it in one step: `/app?assistant=on` (`--assistant=on` on the desktop,
  `Main._assistant_from_address`) turns it on and remembers it before
  anything is built, opens its column, and takes the parameter off the
  address with `history.replaceState`; the site's links about Claude and the
  connector use it. Claude at a connector whose tab is not open, or whose
  assistant is off, is told by the relay (`api/mcp.js` `NOT_OPEN`,
  `notOpenFor`) how to turn it on: "Settings, Assistant, or open
  brickworks.diy/app?assistant=on". A device that has used Claude before (its
  key, its connector or its choice of model kept on it) keeps the assistant
  until someone chooses. A probe is a first visit and sees the button only
  with `offer_for_probe`; a probe about the assistant's own panel turns it on
  (`set_assistant(true)`). The desktop's `--mcp` port is asked for on the
  command line and is not held.
- `interface languages` (`src/ui/language.gd`, `Language`, `locale/de.po`,
  `fr.po`, `es.po`): German, French and Spanish. Tools, Settings…,
  **Language**, beside Interface size: English (the default), Deutsch,
  Français or Español, kept on this device (`language` in
  `user://shell.cfg`) and applied at the settings' first read, before
  anything is drawn; `/app?lang=de` (`--lang=de` on the desktop) chooses one
  and comes off the address. Godot draws every control's words through the
  chosen file, so a control's `text` stays English and every probe and
  browser check reads English in any language. Words made at the moment are
  patterns (`%s`, `%d`); a row's key, a tooltip's lines, a status line's
  parts (" · ", " — ", ". ", "; ", and " › " a menu's path) and the keys
  sheet's lowered words are found piece by piece, a part found nowhere kept
  as it is, as a name is ("House — 71 bricks"); of several partial ways the
  one leaving the fewest English letters wins. Parts and colours are named
  as LEGO's own sites in each language name them, through a glossary of
  LDraw's formulaic words (`src/parts/part_words.gd`, `PartWords`): the
  kind, its size as written, the adjectives agreeing with it (Brique ronde,
  Ladrillo redondo; Stein 2×2 rund) and the nouns after with, without, on
  and for in their number and German's case ("Plaque lisse 1×4 avec
  rainure", "Stein 1×2 ohne untere Röhre"; "Gris bleuté clair",
  "Transparent-Rot"); a name it cannot word whole (a print's, a sticker's, a
  minifigure's) stays as LDraw wrote it, never half in each, and so does a
  colour with its finish ("Rouge, opaque" or "Bright Light Orange, solid",
  `Words._finished`). The bin's tiles are said before they are fitted
  (`PartsBin.said_name`, said again when the language changes), and the
  bin's search reads the language's words back, accents or none, beside
  LDraw's (`PartWords.spoken`, `PartSearch.terms_of`'s `spoken`): "brique
  1x2" is 3004, as "brick 1x2" and "3004" still are. Names stay as they
  are: models, sets, keys (Ctrl, Shift), files, licences, and whatever an
  entry's English quotes (“%s”: a model named Car stays Car). Find a command matches a command's words as
  drawn too ("speichern" finds Save, `CommandPalette._score`). The status
  line after an action, and every dialog (the way in: signing in by email or
  orangecheck, the age question and what the server answers; Open's list and
  Godot's file dialog, the Library, Save as, Versions, Export, Share, Build
  together, Comments, Your account, Render and its queue, the booklet's, the
  collection's, the minifigure builder, the part maker, the print editor,
  Send feedback, About, the confirmations, the assistant panel) are
  translated too, and the model tree's own row ("Model"); not yet the web
  pages. Names a person or a set gave are drawn as they are, kept out of the
  translation (`auto_translate_mode` off): the model tree's sub-models, the
  Library's set names; and every theme by its entry in the context "theme"
  (`ModelLibrary.theme_said`; the po has one for every theme of the
  catalogue, which `tests/test_site_lang.py` holds it to): the words
  translated (Collectible Minifigures, Seasonal, City's Police, a film's
  title), the product lines' and licences' names as they are (City, Friends,
  Technic), the list in the language's order (`LibraryDialog._say_themes`);
  the site's library draws the same entries; and a model's or a sub-model's name in a
  line of the interface (`Language.keep_name`: "opened Car — 61 bricks" is
  "Car geöffnet — 61 Steine", not "Auto"). A count in the thousands, which
  the interface groups the English way wherever it is made ("1,575 of 1,575
  sets"), is drawn as the language groups it (`Language.THOUSANDS`: 1.575 in
  German and Spanish, 1 575 with a no-break space in French: the font has
  no narrow one, which a browser draws 1.4 px wide). Only a line written in
  English and said as it is drawn is grouped so: `tr(...) % count` puts the
  count into words already in the language, and a French start's parts
  search read "Rechercher parmi 28,548 pièces" (reds22); a count beside
  words already said (a kind's chip) takes `Language.grouped`.
  `tools/probe.sh start_numbers_probe` (headless) starts the app in German
  and in French (`--lang=`, as `/app?lang=` does) and holds the parts
  panel's search and line and every control in sight to it, then switches
  language mid-session. A word with a second sense has
  an entry of its own by context: Render's backdrop "White" (`msgctxt
  "backdrop"`, `tr("White", "backdrop")`) beside LDraw's colour White,
  which the glossary says.
  `english left probe` (`tools/probe.sh english_left_probe`, 1280 x 720,
  and `english_left_phone_probe`, 390 x 844, for a phone's layout and its
  sheets; langsweep) reaches
  what languages_probe's list does not: every surface uxaudit walks (the
  frame with nothing, one and six chosen, the left panel's pages, every top
  menu and its submenus, the right-click menus, the command search, the
  bell, every command that opens a dialog, a panel or a sheet, each page of
  Settings with its AI page for Claude and for another AI on a key of one's
  own, the keys sheet, Simple, Welcome back), reads every word drawn there in
  English, and in each of de, fr and es fails on any that is no name and has
  no entry, listing each with where it was drawn and the script line that
  set it (a Translation of its own, asked for every word while English is
  in use, reads the stack); `--missing=FILE` writes them out, and `--lang=de
  --pictures=DIR` walks in a language for its pictures. Settings › AI drew
  "Who designs", its rows and notes, the keys sheet its gestures ("drag",
  "shift-click") and the why of a command that cannot run in English until it.
  It also walks the states past a first visit (langsweep2): signed in with no
  AI, Claude connected before, once and several apps (Account › Your AI's
  names joined by each language's own "and", `Language.named`), the tab
  listening with no chat, one and two, the relay out of reach, the notices
  the studio posts in the bell's list, and Share signed in. And a language
  chosen live: it starts the app in German, walks everything, chooses
  French as Settings does and walks again, then Spanish, then English, and
  fails in each on a word the language before writes and this one never
  does ("live fr after de"): a panel that said its words once as it was
  made (tr() handed to a label that says them again as it draws them) kept
  German in French. Plain words go to controls in English; what is put
  together is said again on NOTIFICATION_TRANSLATION_CHANGED. `--live=no`
  walks English alone. Each language's walk fails unless the left panel's
  Parts is in sight as its rail brings it out (polish7: uxaudit's put-away
  hid the column Search the parts brought out, and no desk picture after the
  first walk had it; a column is folded as its chevron folds it now). On a
  phone, whose top bar has no bell, the notices are read where a phone has
  them: Menu, then its row Notices (Shell's `notices`, the list under Menu,
  a dot on Menu while one is new), a FAIL if Menu has no such row.
  `languages_probe` reads them all in English, then in each language: 63
  common actions with the status line heard after each, Settings with the
  assistant on and off, the properties with two parts selected and with a
  sub-assembly selected whole (its name drawn as it is), and 40-odd dialogs opened one by one (`DIALOGS`; the
  sign-in screen, which a probe's window never shows, made in each of its
  faces), each word drawn on them read; a word added to a menu, a tooltip, a
  panel, a dialog or a status message with no entry fails it, as does
  Render's backdrop not reading its own entry or a sub-model named Car
  reading Car's translation, in the tree or in a status line, or the
  Library's sets and themes not reached (the walk waits for them), a theme
  word drawn without its entry or the themes out of the language's order,
  a release's version line in Settings and About ("released 2026-10-31",
  the probe giving the run a release's stamp) without its entry, the
  Library's count of sets not grouped as the language groups it,
  `--about` not saying its line in the language chosen, a bin tile not
  named as the language names it (3004 "Brique 1×2", 2431 "Plaque lisse
  1×4 avec rainure") or half in each, a search typed in the language
  ("plaque lisse 1x4 avec rainure") not finding its part or English's words
  and the part's number no longer finding it, the properties' title of a
  part not in the language or a print's not as LDraw writes it, the
  colour under the palette not whole with its finish either way, or the
  colour finder (Shift-C) not naming a colour first by its name in the
  language ("gris bleute clair" is 71); it says
  how many of the catalogue's parts the glossary names whole; a control set to draw its words as they are
  shows a name and is not read. `--missing=FILE` writes the entries to
  translate, each partial one with
  the whole it was in ("#. in:"). `--shots=DIR` pictures ten dialogs (the
  sign-in screen's two steps first) and a status line in each language.
  `tests/test_locale.py` checks the files (places kept, LEGO® an adjective,
  no language short of another).
  Words made while the studio is used are each one whole English pattern
  filled with `%` ("placed %s", "Editing %s  ·  %s"), never a verb or an
  "s" joined on, so each has its entry (langsweep: German read "rückgängig
  gemacht: placed Plate 1 x 2" and the banner in English). `studio words
  probe` (headless, the desktop's then a phone's layout in a run of its
  own) uses the studio in en, de, fr and es: a part in hand, a put, a move
  by a key, an undo, a redo, History's rows, inside a copied sub-assembly
  (its banner), a put and an undo there, a delete and a save. It fails on
  any line said (status line, a phone's toast) or shown (labels, buttons,
  tooltips, the phone's line and row) with no entry or with words of the
  interface kept in English; names (parts, colours, the model, a
  sub-model), keys and brands pass. `--words-to=FILE` writes every line
  read (lang, English, drawn), so the English can be compared byte for
  byte with a run of the commit before.
  A pattern whose own words name its sentence ("opened %s — %d bricks",
  "Press %s to save “%s”.") takes whatever its places hold, a title or a
  part's name said or as it is. A bare connective, whose own words are all
  Language.CONNECTIVES or none ("%s as %s", "%d in %s", "by %s", "the %s in
  %s", "%s: %s"), takes words with no entry only when none of them is the
  interface's own English (a lowercase word of the msgids, NAME_JOINS
  aside): a kept name, a key, a code or a handle is held; anything else
  leaves the line whole in English, never mixed ("%s as %s" took "… so it
  was kept as it was: it is in Files", German "… kept als it was …",
  langpat). A line joined by " — ", " · ", ". " keeps a part found nowhere
  whole beside the parts said ("A small modular corner shop — 797
  Steine"), and holds it like a bare place where those parts are only
  counts or connectives ("3 of 5 · …"); a way a bare place refuses still
  lets the pattern's other splits be tried (langpat2). A bare place said
  through another pattern counts as said only as far as that pattern's own
  places are said or held ("the %s in %s" took "this file is kept" through
  "%s kept" and drew "Teil (this file is behalten)"); and a worded pattern
  with its place at an edge that served one call site with known words
  gives way to that site's whole lines (the key's line in Settings, Keys;
  "no room to tip it over there"; "hanging from a friction pin"; "3 of your
  models are"; the report's thanks; file and host names quoted in "could
  not read “%s”", "could not reach “%s”") (langfix). `langpat probe`
  (`tools/probe.sh langpat_probe --words`, headless) draws 20 such
  sentences in de/fr/es and fails on any not drawn as written, then 20
  lines the patterns must keep ("opened Car — 61 bricks", "Press Ctrl+S to
  save “Car”.", "View › Show everything", "Save   Ctrl+S", "copied 1 part
  — Ctrl-V to paste", "by brickmanbill", the four examples' titles beside
  their counts, Ask's line, …), each said with only its names in English,
  and the twelve lines a worded pattern with an open place at its edge
  tore while they had no entry ("paste again to try again" in "%s again",
  "Undo takes it out." in "Undo %s", "Not saved: there are no parts …" in
  "Not saved: %s.", "each side is 1 to 32 studs" in "%s studs", …), each
  said whole by its own entry (locale390),
  and model_store's notices of a last model that did not open said whole. With `PROBE_SIZE=390x844 … --pictures=DIR`
  (a window) start-up keeps a model none of whose parts this build has
  and the notice is pictured in en/de/fr/es (`DIR/390x844_<code>_notice.png`).
  What a language costs a start (phonestart, 2027-01-01): `Language.Words`
  keeps each entry with a place unmade until a line asks for its first
  word (`_raw`, `_bucket`), makes a pattern whole only when a line begins
  and ends with its own words (`_whole`), learns the interface's words when
  `_holds` first asks, and answers a (depth, line) asked again inside one
  find from that find's memory (`_memos`, per thread). `lang_lazy probe`
  (`tools/probe.sh lang_lazy_probe`, headless) checks each of those and 52
  lines in de/fr/es against the base's Words' answers; a start's lookups
  timed against the base's: `bench/results/phonestart-2026-12-31/tools/`
  `lang_bench.gd` (lang_texts_*.json, lang_corpus_es.json: 0 differ).
- `remembered layout` (`src/ui/shell_prefs.gd`): the columns open or folded
  (`parts_open`, and the right column's tab, `assistant_open` or else
  `properties_open`, for a wide window; `narrow_side`, "parts", "properties"
  or "assistant", for which one a narrow window shows; a first visit opens on
  the parts and the properties, the assistant folded until asked for; a
  layout kept before the right column loads as it was, the assistant open
  being its tab), the model tree and the properties folded and their heights
  in their column (`tree_height`, `properties_height`), the key
  strip, the grid, the snap and the turn step are kept in `user://shell.cfg`
  and come back next time; a narrow window shows one column without
  forgetting how a wide one had them. Not read or written under
  `--script`, so a probe neither sees nor changes anyone's layout. Since
  tabfix (12-07) the file holds `[meta] version=2` and only what differs from
  `ShellPrefs.DEFAULTS`; a file with no version was written whole (every
  default of its day), and a value there equal to one of
  `ShellPrefs.FORMER_DEFAULTS` (outliner_open, assistant_open, narrow_side,
  tree_height, properties_open, key_strip: defaults live changed) reads as
  unset, so today's default applies; `prefs_migrate_probe` (headless) holds
  each, and a version-2 file keeping them as chosen.
- `replace part`: (A part inside a sub-model used more than once is swapped in
  every copy, and the line says "— 3 parts more in its other copies", as a
  paint's does: `EditVerbs.replace`, `_laid_in`; ux16's walk 2, a knight's
  helmet in King's Castle, `ux16_desktop_probe --only=p20`.)
  Edit, Replace… with a part in hand (the Place tool) swaps every selected
  part for it at once; with none it opens the bin's Like this for the
  selection and a click there swaps (`Shell._replace`; see `like this` in
  parts.md). The swap puts the new part in place of each, each
  in its own colour, centred on the stud grid for its own footprint and standing
  where the old one stood. One step; a part with no room is left. Room is asked
  with the old part standing and left out of the question
  (`collides_boxes(packed, brick_id)`), so a refused part is never taken out and
  put back. `bigmodels_probe -- only=replace`: a 2 x 4 for every part of
  Orthanc, the parts left standing where they were in the lattice, one undo.
  From 600 parts selected, where each fits is asked on a worker of a copy of
  the lattice changed as the swaps would change it
  (`Builder.replace_selection_paced`), and the swaps made as planned; a model
  changed meanwhile is asked again as it is. `replace_cost_probe`: all of
  Orthanc replaced from the menu (`Shell.run`), its longest frame under 100 ms
  of its own (it was 0.6 to 1.1 s), every try the same save byte for byte and
  the same words, each undo the file before it; `--into=DIR` writes the save
  to diff against another checkout's.
- `finish the surfaces` (`src/ui/finish_bar.gd`, over `src/ai/surface_pass.gd`; APP_UX10 #9
  finishpass): Edit, Finish the surfaces… opens a bar over the view showing first
  what the surface pass would lay (`SurfacePass.find`, the reading a session's
  `review_model {"surface": true}` hands): a count per kind (tiles, slopes,
  rounded edges, smooth sides; the ground, offered, unticked) and each kind's
  parts drawn as a ghost on the model (`Strengthen.ghost_mesh`). The reading
  runs on a fiber (`src/render/fiber.gd`: a thread taking turns with the main
  thread, never beside it, `Fiber.pause` in the pass's loops), so Orthanc and
  10179 go on drawing, the status bar saying "Reading the model's studs…".
  One reading at a time: closed, read again, or overtaken by another model
  opened or any edit (an Undo, a Together peer's), the reading is stopped
  (`Fiber.stop`: `Fiber.pause` says so and `SurfacePass.find`'s stages and
  `OpenPoints.points_of`'s loops return) and the next waits for it by frames,
  never run whole on the main thread (fpfix H1); each reading has an
  assistant of its own (M1); the ghost comes down the frame the world
  changes and the model is read again (M2). Untick a kind to leave it out;
  Lay puts the ticked ones down as one undo step, tried part by part and
  laid part by part (`FinishBar._swap_paced`: a place's parts taken off in
  one `Builder.swap_bricks`, then each part it lays in one of its own), the
  frame after each slice of parts left to the world's own work on the change
  and the status bar counting the parts (M5). The scripts that read and draw
  the ghost are compiled on a worker first (`Later.script_in_background`). Each kind's ghost goes up a piece at a time, a piece at
  most 12 parts and 6,000 corners. Frames are timed less the wait for a CPU
  of the main thread and of a fiber's (`Fiber.count_waits`, which a
  `ProbeTime.Frames` sets): the main thread sleeps through a fiber's turn. Every part a swap lays takes the sub-model
  and step of the part it stands in the place of (the one whose box holds it,
  else the nearest), so no sub-model loses a part to the main model (M3); a
  tile on open studs goes where a part put down by hand goes. Undo puts the
  file back byte for byte. A place is left as it is, said, when a part it
  lays has no room, or what stood on a part it takes off would be left loose.
  With a selection only what is on it is finished. On a touch screen the bar
  is one of the tools' panels (`Main._seat_tool_panel`): on a phone held
  upright a sheet under the model, the model and its ghost above it, Lay
  and each tick 44 points (M4). Without threads (the iPhone engine, off) the
  reading still runs whole, in one frame: `SurfacePass.find` answers the AI's
  path at once, and a coroutine with an answer must be awaited, so pacing it
  there needs the reading made a resumable stage list (fpfix, not done). `tools/probe.sh finishpass_probe` (10
  models; `-- --phone` by hand) and `fpfix_probe` (the review's attacks, a
  case each; `-- --phone` for the sheet). `fpjudge_probe` asks Lay's file of
  the model as it is kept: saved, opened from its file as File, Open does,
  saved again unedited byte for byte, every part in colour, place and
  sub-model copy. Never judge a reopen by `ModelStore.saved_text()` alone: it
  is the save's whole write, and a model whose steps are no one's (the app's
  own, "Author: Brickworks", no AUTHORED_STEPS line) has its steps, and the
  IN lines opening each run of a copy's parts, planned afresh from the parts
  as they stand, so the same parts read back plan to other steps (the
  castle's 398 of 400, a part taken off by hand and no Lay at all); an
  unedited Save writes the kept text. fpreview's `files` and fpreview2's
  checks failed so (fpjudge). `FPJ_CASES=byturns` by hand sets Lay's longest
  frames on Orthanc against ten parts put down by hand at the same moment.
- `find and replace everywhere` (`src/ui/find_replace_bar.gd`, `src/assembly/find_replace.gd`;
  APP_UX8 #9 swapfind): Edit, Find and replace… (`Ctrl-Shift-H`, answered by
  `Shell.handle_key`, which `EditVerbs` leaves it to; under LDCad's keys, whose
  Ctrl-Shift-H shows everything, `Ctrl-Shift-F`; Shift-H stays Show only the
  selection, Ctrl-H Hide, smalls4) opens a bar over the view, across the top of the
  model's room and seated again whenever that room moves or narrows
  (`Main._seat_find_replace`; binrow's binstay opens Stress beside it). A part's number or name (3023 finds 3023a
  and 3023b) and/or a colour to find, as it is seen: a copy placed by a
  mirror shows the other hand of a handed part, and is found as that. It
  lists where they are (the model's own parts, each sub-model with its
  count and copies, a row selecting them) and each colour, a part in two
  colours flagged ("Used in 2 colours: each keeps its own"). Replace with a
  part, a colour or both, everywhere, in the sub-model being edited and its
  copies, or in the selection: one undo step (`Builder.replace_bricks`, then
  `Assemblies.after_edit` for the copies, folded by `fold_since`). Said
  before: "Changes all 2 copies of Sill", and where the new part won't sit
  the same (another box or other connection points, `FindReplace._points`),
  would hold onto nothing (`SelectBy._joined_to`), or has no room (left as
  it is). A part in a copy goes with its twin in every other copy
  (`FindReplace._twins`, laid as `Assemblies.copies_follow` lays them): one
  twin with no room, or locked, keeps them all ("Pl has no room in 1 of its
  2 copies, so all 2 stay", "1 left out: locked in one copy of Sill, so its
  2 copies stay"), so no follow lays a part through another; two new parts
  that would meet each other are refused too. Each found part counted once
  (changed, no room, locked or "All 4 are that already", Replace then off);
  the undo step says what changed after the copies followed
  (`Builder.name_newest`), the status what stayed. Under Replace with, the
  part it puts in is named ("Puts in: Brick 1 x 2 (3004)", or "No part
  3023x" and Replace off). A printed version of the
  same mould goes exactly where the plain one stood. A session's
  `replace_parts` (`AppTools._replace_parts`) gives the same file in one
  call, and leaves the person's selection theirs, each part of it the chat
  swapped followed by the part now in its place (`Builder._select_swapped`,
  for `replace_bricks` and a replace of the selection): it selected the 604
  it changed, and the person's C painted those, not their 5
  (`savereview4_attack_probe` M3, `undokeep_probe` select); the person's own
  Replace selects what it changed. `preview: true` lists and says the fit and changes nothing; it takes
  a part only by a number the library has (`FindReplace.known_part`, named in
  the answer), a direct colour (0x2RRGGBB), and refuses 16, 24, colours
  below -1 and a find= or replace= that is no object, showing the shape to
  give. Locked parts are left and said. On a phone More, Edit lists it and
  the bar is laid out for a finger (`TouchSizing.place_panel`), its list
  scrolled by a finger's drag.
- `undo history` (`src/ui/history_timeline.gd`, undotimeline2): the History hangs from the app bar's Undo
  and Redo like a menu (a BwPopover; a BwSheet on a phone, the model left undimmed above it). Opened by
  holding either arrow or right-clicking it (`HoldOpens`: the press it was is forgotten, so it does not also
  undo), the chevron after Redo, Edit, History or `Ctrl+Alt+Z`; on the phone by holding its Undo or Redo; in
  Simple only by holding its Undo. A scrubber, one tick a step, and the steps oldest first with Undo's words,
  who made each (you, or an assistant's session: `Builder.BY`) and when (`Builder.KEPT`); the point lit, the
  steps after it dimmed under "Redo brings these back; a new change replaces them". Dragging moves the model
  step by step; a click on a row or the bar jumps; arrows step, Home and End. It moves the model only by
  `Builder.undo_steps` and `redo`, the world's drawing held through a jump (one rebuild). It reads
  `DocumentManager.active_doc(main)` and closes when another model comes to the front. Check:
  `tools/probe.sh undotimeline_probe` (exact against Edit, Undo and Redo at every point, SHA-256 of the save
  after, 10297-1 timings); pictures: `PROBE_SIZE=1280x800 tools/probe.sh undotimeline_probe --pictures=DIR`
  and `PROBE_SIZE=390x844 ... --pictures=DIR --phone`.
- `mirror a selection` (`src/assembly/mirror.gd`): `Shift-M` or Edit, Mirror makes the
  selection its mirror image left to right as the view sees it, in place, one
  step. A reflection is not something plastic can do, so each part goes where
  its reflection would and is turned to look reflected; a handed part (a
  "Left"/"Right" in its name, a wing or wedge plate) becomes its other hand,
  of several named so the one whose number is nearest, each of a pair the
  other's (`Mirror.counterpart`: 3816b, a right leg, went to another mould's
  3817 and came back as 3816). The plane is the selection's middle on that axis, on a half stud, so it
  lands on its own footprint. `tools/probe.sh mirror_probe` (headless, ~1
  min): all of Orthanc both ways, each of its figures, its first step on the
  timeline among its neighbours, the same two bricks built between theirs,
  and a reflection onto a part not selected refused; and a design's mirror
  pattern making what Mirror makes (assistant.md, `shapes said as patterns`). The point a turn goes
  round (`Carry.pivot_of`) was the plane until 2026-10-19: chosen as much by
  the other axis, it put Orthanc's first step a stud over, onto the 2 x 8s
  beside it, and progress_check's mirror step said "no room to mirror it
  there" on every build back to m87. Which way a part is turned is read off
  its shape, the corners of its surfaces (`Mirror.image`): the turn of its
  own axes that lays it on its reflection, in its colours, connectors alike
  (a bar or a hole through read from either end), about its corners' middle;
  the other hand turned the way it lies on the reflection. The same is as a
  person sees it: all but 2% of a part's corners in each colour (`Mirror.SAME`;
  2401's cut 0.16 LDU off its diagonal, 1750's lip 0.5 LDU), so a print that
  reads backwards or a hair parted on one side is not. Read off its connectors
  alone, a headlight brick (4070) and a cheese slope (54200) faced the way they
  were on a pod mirrored over MCP (seeing2, 2026-11-06). A part made in one hand
  and the same no way round is turned as near as it goes, by a turn that is its
  own undoing weighed both ways so it mirrors back where it was, and named,
  never done in silence: the bar ("1 has no mirror image, turned as near as it goes: ...")
  and mirror_parts' answer (`Builder.no_image`). A file's mirrored reference is
  put down the same way (`Assemblies.unmirror`), a moved number resolved
  first: 43722 ("~Moved to 43722a"), a right wing, in a reflected copy is
  43723a, not 43722a turned (im3check; `whole_write_probe` opens, saves whole
  and as a patch, and opens again). `tools/probe.sh mirrorparts`
  (windowed, `PROBE_SIZE=1280x720` too): the walk's pod by submit_design and
  mirror_parts, every corner on its reflection to 0.01 LDU, the headlight's face
  and the slope's fall out on both pods, one undo; the car's left half by Mirror
  and by mirror_parts alike; a sample of the bin's shapes in three poses and
  back, each 95% of its corners within an eighth of an LDU of its reflection
  (`SEEN`, Mirror's cell: a file's two sides are often that far apart) or
  named. `-- --library=DIR` (headless) does every shape the bin offers and
  writes those with no mirror image.
- `split and merge parts` (`src/assembly/split_merge.gd`, APP_UX2 gap 6): `Alt-S`
  splits the selection by Studio's rules (a plate, brick or tile into 1 x 1s, a
  1 x 1 brick into three plates, a slope into the 1-wide slope of its angle,
  length and height, a curved one into the 1-wide curved one); `Alt-M` merges the
  selected plates, bricks and tiles of each colour into the fewest real parts made
  in that colour (`PartInfo.colors`), biggest first, three plates high a brick, as
  far as it goes in one press (Studio merges once a press). Both are on the menu on
  a part and in Find a command, not in Edit (Edit is at its 25 rows). Each split
  is checked once a part against the part itself (`SplitMerge._fills`: inside its
  box, filling its cover, its studs and the places beneath it kept), so a slope
  is turned the way it slopes; a part a split or merge would run into something
  with is left. One undo; no session tool (`AppTools.WINDOW_ONLY`).
  `tools/probe.sh splitmerge_probe` (windowed 1400x900, `PROBE_SIZE=1280x720`
  too, about 2 min): every bar of APP_UX2 §6 by the real keys, with the joins
  (`SelectBy.connected`) and the lattice read after each.
- `measure`: `U` (or Measure on the toolbar) takes out a ruler (`src/ui/measure.gd`):
  click a point, then another, and the label over the model says the
  distance in millimetres and across each axis in studs and plates; points
  snap to half a stud across and a cell up. A point within 14 px of a
  connector's middle on the part under it (`JointSnap.ends_for`: a pin, hole,
  axle, bar, clip or hinge) goes on that middle (`Measure._end_near`), its axis
  drawn through it; a point within 14 px of a stud's top goes on the top's
  middle (`Measure._stud_near`, fingertools: the lattice has no studs, so a
  click on one went through to the part's top and read 2 to 4 LDU low); with both points on one the label adds the angle between
  their axes to 0.1° ("37.9° between the two pin holes", `Measure.angle`: the
  lines' angle, 0 to 90°, unless both are pins or axles), as LDCad's
  (APP_UX2 7). Works in either view through the camera clicked in. While it is
  out a click places nothing; the right and middle buttons still turn the
  view; `U` or `Esc` puts it away. Probe: `handles2_probe` (`angle`). By
  finger see `measure and handles by finger`.
- `sub-assemblies`: `Ctrl-G` (Edit or Build, Make a sub-assembly) asks for a
  name and makes the selection a sub-assembly inside the one being edited; a
  click with Select then takes all of it, and every move, turn, hinge, copy,
  mirror, hide and lock takes it whole. The status line names it and says a
  double-click edits inside ("Wall selected, 2 parts — double-click edits
  inside a sub-assembly", as a phone's line does; on a phone, whose double
  tap turns, only its own line, "hold, then Edit inside"; `PROBE_SIZE=1280x720
  tools/probe.sh grabselect_probe` section 4, and at 390x844 by a tap; appwalk: a set's house taken
  whole at its fifth step was said as "149 selected — … C paints"). A double-click (or `Enter`) edits inside
  it — a banner above the model says which (`AssemblyBanner`: the path from
  the model, each level above a way back, then Done; where the levels do not
  all fit, those nearest the model give way to "…", back to the level above
  the first shown, or with no room for that the level being edited alone,
  never a level cut at the room's edge: `_fit_path`,
  `wide150_probe` inside the wing at 150%, reds7; the copies' words take what
  the path leaves, whole or not at all, and the bar's row stands in a room
  that asks for no width, so the bar is never wider than the model's column:
  at 390 with the parts panel open it held the column 485 wide, then 398,
  `room_steady_probe` inside the wing, reds12), the model staying where it was
  under the pointer, so a second double-click there goes a level deeper
  (view.md's `centred on the model's column`), a click takes one part, a part put
  down goes into it — and `Esc` steps out a level. The parts bin searched for a
  sub-assembly's name lists it first as a row of its own (`PartsBin._own_row`,
  `own_assembly_chosen`, `Main._hold_own_assembly`; ux14): a click holds a copy
  of its first copy, each click puts one down (`ux12_walk_probe --only=p7`).
  `Ctrl-D`/`Ctrl-C` of one is
  another copy of the same definition (`Wing#2`), and after any edit the other
  copies follow it part by part, mirrored where they were mirrored, in the
  same undo step (`Assemblies.after_edit`, each part paired with its twin's by
  `best_match` and `_laid_on`, colour-blind): a part moved or turned moves its
  twin's, one painted paints its twin's only if the two were one colour (a
  part in the placing colour, 16, keeps each copy's own), one taken off goes
  from the twin, and one put down goes in the twin's placing colour if it was
  put down in the copy's, else in its own; a step edit changes the twins'
  steps only, and no other part of a twin changes number, colour or order
  (`copyfaults_probe` twin_*, `cfcheck_probe`). One pass makes each edit
  once in each copy of each definition, however deep: every part a follow
  lays is claimed for the pass (`Assemblies._follow`, `_put_already`), so a
  plate put down on Car#1/Wheel#1 is one plate on Car#2/Wheel#3, not one for
  the wheel's plan and one more for each car's (cffix, cf2check's F1). The
  first step edit on a model with no steps follows too (its steps made and
  the edit in one step: `Assemblies.ensured`, the step's "ensured"), and the
  copies inside copies get their steps by read order
  (`AuthorSteps._copies_alike`), so Car#2's wheels, Wheel#3 and #4, step as
  Car#1's. `copyfaults_probe` twin_every checks it as one invariant: every
  edit kind, by hand and over MCP, in a copy at depth 1, 2 and 3
  (cf2_nest_same, cfc_nested, cf2_axles), leaves every copy of each
  definition the same parts (count, part, colour rule, place in its own
  frame, step) over undo, redo, save, open and a second save;
  `cf2check_probe` is cf2check's attack, kept. A session's `edit_model`
  is followed the same way (`CommandSocket._one_step`). An assembly every part of which the edit moved alike (all of
  it nudged or turned) is the shape it was, and its copies are left alone; an
  undo or redo brings its copies' steps with it and builds none again. The
  pass reads the model once (`Assemblies._begin_pass`), not once an assembly.
  A follow is made only where every copy can take it (followfix): the copies'
  change made, then asked of each (`Assemblies._cannot_take`): a part it
  would change, take off or swap that is locked in any copy refuses the
  edit in all ("Locked in one copy of Sill: Plate 1 x 2. Unlock it, or use
  Build › Make this copy unique"), and a part it moves or lays where a part
  put there by hand would have no room (`Builder.room_for`, grounded, the
  part itself left out) refuses it too ("No room in Sill (copy 2): Plate 1 x
  1 is in the way there. Move it, or use Build › Make this copy unique"; "it
  would go below the ground" for the ground). Not in a twin's way
  (`Assemblies._new_blocker`, flfix): its own copy (laid on the edited one
  whole, so the edited part's own check judged it: a tilted copy's cover is
  drawn a cell off), nor a part outside it that it met where it stood, unless
  they now share more cells; real sets stand parts in each other (10179's
  axles through a plate of another sub-model). Refused, the follow is
  taken back and then the edit (`Builder.take_back`, the redo it cleared
  given back; a lifted selection put back out of the hand), so the file is
  as it was and no history step is left, nor the model marked changed
  (`ModelStore.unchanged`: no autosave, the floor left as it was); a lift
  refused puts nothing in hand (`EditVerbs.lift` is 0, so a drag does not
  begin); the bar says why (`ModelBar.say_over`, over the verb's own line)
  and a session reads "Not done, and nothing changed: …"
  (`CommandSocket.refused_answer`, naming `make_unique`). A copy is tried
  mirrored (`Assemblies.best_match`, whose mirrored pass has Mirror weigh
  each shape the first time, about 10 ms a shape) only where the mirror
  could lay it better: a copy that every part laid as it is but whose
  colours differ (a paint in one copy) is not, as a mirror never
  recolours (`Assemblies._same_colours`; `exact_match` the same), so the
  lift after a paint on Orthanc weighs no shape (209 ms of it before,
  reds376); `mirrorwarm_probe` holds the ask under 50 ms cold of its own
  (ProbeTime) and its answers to pre261's (`src/dev/lift_same_old.gd`). In a
  Build together room an edit still to be followed at the frame's end is
  followed, or taken back, before the session reads the model
  (`Together.settle_edit`, `Main._settle_edit`), so nothing refused is sent
  and nothing waits a frame. Find and replace shares the lock rule
  (`Assemblies.locked_twins`). `followfix_probe` holds it. The ghost asks
  the same before the click (wingplace): inside an edited sub-assembly with
  copies, whatever is in hand (a part from the bin, dragged from it, moved
  by a typed number, a paste, a clone, a part dragged inside it) is laid in
  each copy as the follow will lay it (`Assemblies.room_in_copies`: the
  follow's `best_match`, `_laid` and `in_the_way`, a retired number laid as
  the part that replaced it, a copy's own parts and those of a copy round it
  that lies on the one round the edited copy left out as `_own_copy` leaves
  them, newest copy first; each copy's fit read once per model and level,
  the parts in hand where they stood, still the model's, listed last in the
  hand's order as the put's follow reads them, `Assemblies._hand_then`, and
  a copy whose every part is in hand counted as moved whole,
  `Assemblies._keeps_one`; the hand's old cells free to the ask as at the
  click, `BrickLattice.hand_free`; wingkeep: after handkeep2 a lift made no
  step and the ask died on the gone `_lift_on_top`, green where the click
  refused), and a part X took into hand is asked as the move it is, in its
  own sub-model, at the model's level too (`Builder._going_down`), and where one has no room the
  ghost is red, `Builder.can_place` false (the pointer,
  `brickworksState.can_place` and a session's hand tool say so, the typed
  number's line names why) and the bar says why as it turns red, in the
  words the click's refusal says (`Builder.copies_refuse`,
  `copies_refused`); an aim asks for 4 ms a frame (`COPIES_ASK_US`) and an
  ask not done goes on next frame where it stopped, the ghost as it was till
  then, never "room" for being cut short; a click is still the follow's to
  judge. Not asked: locked parts in a copy (the click's refusal says those),
  train-track sleepers laid with a track, and parts whose shape is still on
  its way. Ctrl+D lays a copy beside (ux14), and a
  mirrored copy beside its original leaves a strip between them where a
  part's twin lands on it: the web's assembly flow put down nothing there
  from rel-m324 and nobody saw why. `wingplace_probe` (windowed) aims a plate
  from the bin and a pasted brick all round such a wing, and drags the wing's
  own brick there, once inside the wing and once picked out from outside it
  (a lifted part goes back into its own sub-assembly, `Builder._going_down`,
  and is asked of the copies of the innermost one round it that keeps a
  part, `Assemblies._changed_level`: a copy dragged whole asks nothing of its
  own twins, and Wing#2 dragged whole at the model's level is never red; 200
  of a 2,000-part sub-assembly's parts lifted and dragged cost an aim under
  2 ms of ask, the hand read once and under the ask's clock
  (`Assemblies._hand_plan`, `Builder._going_down` the same array each aim)
  and a twin met only by what goes down near it (`Assemblies._meets`); a number typed
  on a red spot says why, and a paste or a lift's hint never covers the why,
  `EditVerbs._click_line`): every green ghost is put down (or moved)
  with its twin, every red one takes nothing and said why, each drawn as it
  is; an ask cut a microsecond at a time answers as one in one go; on 10179
  what the ask adds to the app's own aim stays under a frame and each ghost
  says what its click does; plus a plate put down inside fresh and after a
  save and an open, the reopened file compared part by part. And the wing's
  brick picked out from outside the wing and dropped a stud along its length,
  each way, and where it stood: a part lifted from a copy takes its twins off
  with it, and one put down in its own box reads as swapped, so its twin,
  off already, is laid again as a part put down is (`Assemblies._follow`,
  room390: Wing#2 was left with 2 of its 3), and only a twin that lift's
  follow took off (`Assemblies._follow_took`, its steps marked "followed"
  as `after_edit` folds them in): a twin the person lifted too is theirs.
  One step that changes two copies of a sub-model by hand (both twins of a
  part, Alt-A taking every copy's, dragged or nudged) is made only where the
  two still lie on each other part for part after the follow
  (`Assemblies._unlike_by_hand`): along a mirrored copy's axis, a turned
  copy's, or with a third copy, it is refused, "Moved in two copies of Wing
  at once, and differently: move it in one and the others follow, or use
  Build › Make this copy unique", and the ghost is red with those words
  before the click (`Assemblies._twins_in_hand`, the twins found by where
  each stood when lifted, Carry's "was"); along the axis a mirror keeps, or
  back where they stood, it goes through and an untouched third copy gets
  it once (wingfix2, wingreview3 F1: 7 parts became 9 and Save kept them;
  F2: a part lost or doubled). `wf2_probe` (headless) holds it, with
  wingreview3's follow table, and X's part typed a stud along: the other copy
  follows, and where its twin has no room the ghost says "No room in ..."
  first; `wf2_shots_probe` pictures both at 1280 and 390. The pointer is steered by where
  the hand stands, and the check fails if the brick went down anywhere else;
  each drop is undone, redone and undone again, the model compared part by
  part. Make unique cuts a copy loose (a session's `make_unique`,
by the copy's path, name or a part in it: `EditVerbs.make_unique(path)`); `F2` renames a definition in
  every copy; `Ctrl-Shift-G` takes one apart a level. The tree is nothing but
  each brick's `unit` path (`"Plane#1/Wing#2"`), the booklet's interface too,
  so undo, save and the timeline carry it. Saved, it is a nested `.mpd`: each
  definition once, each copy a `1` line, a mirrored copy by a reflecting matrix
  (`LdrModel.write_tree`), each with `0 !BRICKWORKS COPY n` before it, as
  the file is in build order and copies read back by their place in it swapped
  (`LdrModel.COPY_META`), and after it the numbers of the copies inside a copy
  its section was not written from (`COPY 2 Wing#2=3`, copyorder); read back, a mirrored reference is put in the other
  hand (`Assemblies.unmirror`). Probe: `assembly_probe` (windowed), which saves
  as Save does (with the steps) and finds each copy the one it was, and also
  opens `vendor/omr`'s 31037 and finds its two propellers as two copies.
  What the model keeps by a copy's path goes with it through every edit of
  the tree, in the same undo step (`Builder.regroup`'s carry, unitsteps): the
  step each copy is put on in or `IN_PARENT` (`BrickWorld.unit_steps`), a
  section broken out, a motion's joint on a sub-assembly, and a renamed or
  cut-loose sub-model's step looks (`BookletLooks.renamed`). A sub-assembly
  made (`Ctrl-G`, Sections' Accept, `make_sections`) in a model with steps of
  its own is built in its parent's steps, so no part changes step, and the
  booklet makes no callout of a copy built so however well it holds together
  (`Instructions._authored_from`); one built in steps of its own taken apart has them made its parent's in the order
  they were built, after the copies its step built before it
  (`AuthorSteps.inlined`, its looks by `BookletLooks.inlined`, a figure's
  callout's facing kept as a turn). What any other edit of the tree moves
  into another section goes in the step that one built it in, or after its
  last (`AuthorSteps.rehomed`, from `Builder.regroup`): a sub-model dragged
  out of its parent, parts taken out by Ungroup. A copy following an edit of
  its twin keeps each part's step, a part it gains taking the step its
  neighbours were built in (`Assemblies._voted`), and a
  sub-model renamed to a gone one's name drops that one's looks
  (`BookletLooks.renamed`). A model nobody gave steps (an app's own file:
  `0 Author: Brickworks`, no `AUTHORED_STEPS`) is planned again after every
  edit of what holds what; up to stepkeep2 it was planned again on open too,
  from parts numbered in the order the file's lines come: a nested drop saved
  and opened again showed 4 of its 8 parts in other steps (tdcheck; open,
  treerows). Since, an open keeps the steps the file was saved in (see
  [view](view.md) `the author's steps`), so the counts it notes are 0. Probe:
  `unit_steps_probe` (headless; `UNIT_STEPS_ONLY=castle`, `copies`, `7140`,
  `siblings` or `own` for one; own drives a drag in the tree, Ungroup,
  Ctrl-G, Make unique, Rename, parts taken out, a paste and a delete on
  `tests/fixtures/steps/nested_own.ldr` and on 7140-1 as the app saves it
  with its steps taken out: undone as it was, saved and opened again with
  every part where it was, the steps it moved noted,
  `UNIT_STEPS_OUT=DIR` keeping each case's files for another LDraw reader;
  siblings
  drives the seven edits that reach a sibling's steps: a twin painted, a
  rename, a drag in the tree, a partway Ungroup, Ctrl-G, a reused name's
  looks, a figure taken apart) renames, ungroups, makes and cuts loose copies
  of the castle (its steps made its own) and 7140-1 (as its author stepped
  it) by the menu and over MCP: no part in another step by the plan and
  `edit_steps`, the steps test as before, undo and redo exact, and the save
  opened again with every part, colour and place in its step (a whole save
  lists the copies one step puts on in the order the booklet builds them,
  `LdrModel.write_tree` by each instance's `first`).
- `edit at a step` (stepedit, 2026-11-24): while the timeline shows a step, the
  parts it has not put on yet (`BrickLattice.ahead`, set by `Main.
  _steps_revealed_upto`) are in no selection: `Builder.takes`, `select_brick`,
  `select_in`, `select_alike` and `EditVerbs.select_found` leave them out
  (`Builder.shown_only`), `Builder._living_selection` drops any before an
  edit, and `Builder.keep_shown` lets go of them when a step back takes them
  off, and puts them back when a step on or the timeline put away shows them
  again, unless the selection was changed in between. The rule (stepfix,
  2026-11-24): an edit that changes what a part is (a colour, Delete,
  Replace, Cut, Copy, Ctrl-G, a print, Make unique) reaches only what is on
  show; a rigid move of a sub-assembly taken whole (an arrow, a turn, a
  drag, a lift and put-down, Mirror) moves all of it, its later parts too,
  so it never tears, and says how many went with it (`Builder.
  _moving_selection`, `_let_go`, `hold_unseen`, `riding_said`). What is
  in hand never leaves the model's file until it is put down (handkeep,
  2026-11-25): a minifig lifted by X (the innermost copy round the part that
  is a figure, `Builder.figure_of`: X over a car's driver lifts the driver)
  and a selection picked up (`lift_selection`) go into the hand, each part
  still the model's where it stood, in its step, sub-model and file line,
  drawn nowhere and out of the lattice (`Builder._take_into_hand`,
  `BrickWorld.take_in_hand`). So the autosave, Ctrl+S, close, export, share
  and a session's read and save tools write it where it stood, a crash or a
  reload finds it there, it counts as unsaved work (`ModelStore.
  has_unsaved_work`), the timeline is never worked out without it, and the
  lift is no step in the history. Put down, each part is the same part
  moved, one "move" step each in one Undo ("moved N parts"), a figure's
  later parts with it (`_figure_parts`), seated and judged whole
  (`_figure_whole`), and aimed back within a stud of where it stood, where
  the studs nearest do not take it, back exactly where it stood, each part
  to the place it had (`_figure_home`, `_ghost_at_home`: a driver sat off
  the studs goes back in its seat). A step edit waits while anything is in hand, as for a copy
  (`Shell._steps_wait`); put down past the step showing, the timeline goes to
  that step and says so ("moved N parts to step 4", `Main._show_put_unseen`).
  Every let-go puts back first and changes nothing: Escape, Undo while the
  lift is the newest thing done (`Builder.lift_newest`), lifting another
  figure, a tool chosen, Open/New/reload (`forget_history`), and any change
  to a part in hand by something else (a session's edit, an undo reaching
  it: `BrickWorld.hand_touched`, `Builder._hand_touched`, `_apply`). An edit
  between the lift and the put-down is its own step: two Undos, the file
  byte for byte. Every path in or out of the hand goes through it
  (handkeep2, 2026-11-26): X over one plain part lifts it into hand too
  (`Builder.holds_lifted_part`, put down as a move by `_put_lifted_part`), never
  off the model; what is in hand keeps its cells in the way of everything but
  the hand's own ghost (`BrickLattice.take_in_hand`, `_hand_cells`,
  `hand_free`), so no paste, add or nudge lands where it stood; every new hold
  lets go first (`Carry.hold`'s `let_go`, the `held_part` setter, a bin part);
  the model's turn lets go before it turns (`BrickWorld.rotate_model`); a part
  put back ends the step reveal so the timeline draws it at its own step
  (`put_from_hand`); a session's undo takes back its own step and leaves the
  person's lift (`Builder.undo(false)`, `EditVerbs.press(name, false)`,
  `history_words(n, false)`); Connect refuses a figure's part. A held part's
  place or colour written round the hand counts in `BrickWorld.round_the_hand`
  with an error; `tests/test_hand_paths.py` fails when new code writes a
  part outside BrickWorld, a BrickWorld write skips `_hand_change`, the hand's
  doors are opened elsewhere, a lift removes or records, or a session presses
  the person's undo: its probes are `figreview3_probe` (every case) and
  `handkeep2_probe` (X turned, let go by a bin part, Undo per actor, the held
  cells, the guard). Probes: `PROBE_SIZE=1280x720 tools/probe.sh handkeep_probe
  --case=between` (a carried selection with a session's edit and a nudge
  between: Escape, put down, Undo), and `--case=kill --kind=carry|figure`
  then `--case=reopen` with one `PROBE_DATA` (the autosave in hand, the
  process killed, the model opened again: nothing lost); `figreview2_probe`
  (every case); `PROBE_SIZE=1280x720 tools/probe.sh stepfast2_probe` (a
  figure in its own sub-model lifted at its step and at the last: in hand,
  put back, put elsewhere, saved, undone once; aimed back where it stood on a
  brick; its later plate over a cone or round brick judged as the plate on
  show), and at `390x844`. `keep_shown` looks only at the parts
  a step flipped and tells the selection's listeners once, 0.3 s after the
  stepping stops (`SETTLE_SECONDS`); the line is said at once. A sub-assembly taken whole is its parts
  on so far and says so ("House selected, 56 of its 149 parts on at this step
  — double-click edits inside…"; a phone's line the same before "hold, then
  Edit inside"; the properties "Sub-assembly of 149 parts, 56 on at this
  step"; `Assemblies.selected_assembly`, `Main._say_selected`). A paint
  says the parts its copies took too ("— 2 parts more in its other copies,
  in a later step"). Select
  all takes the parts on show and says how many later ones it left out;
  the same again takes every step (`EditVerbs.every_step`, the timeline to
  its end). Find and replace leaves later steps' parts out and counts them
  (`FindReplace.find_among`'s "later"). A session's `edit_model` (and so
  `edit_selection`), `mirror_parts`, `split_parts`, `merge_parts`,
  `pattern_parts`, `print_part`, `make_unique` and `move_part` naming a later
  step's part are refused before anything changes, at most ten named, unless
  `all_steps: true` (`Builder.later_refusal`); `replace_parts` leaves them out
  and counts them, `all_steps: true` finds them too, and leaves the
  selection only what is on show. `all_steps` is checked at the tool's edge
  (`Builder.all_steps_read`, from `AppTools.refusal` and `Assistant.
  _run_tool`): only JSON's true reaches later parts, false or none leaves
  them out, and anything else ("true", 1, "1", null) is refused, "all_steps
  must be true or false", before any write. Off the timeline, or at its last step,
  nothing is ahead and nothing changes. Probe: `PROBE_SIZE=1280x720
  tools/probe.sh stepedit_probe` (346-2 at step 5: the house clicked and
  painted, Select all and Delete, a session's edit refused and then made,
  each undone exactly, saved and opened again part by part; a step back and
  on, and the timeline put away, the selection let go of and put back), and at
  `390x844` by a tap. The review's own: `PROBE_SIZE=1280x720 tools/probe.sh
  stepreview_probe` (the house nudged, turned and dragged at step 6 moves
  all 149 or none, the line and properties counts true, each tool on a later
  part refused, a paint's copies said, a minifig lifted at a step, the
  selection on another model, undo of a carried move, and a step's time with
  the house selected), and at `390x844`.
- `model tree`: at the top of the right-hand column, over the properties
  (View, Panels, Model tree, or its header) lists the
  model and its sub-assemblies inside one another with their part counts, and
  the loose parts of the model and of the sub-assembly being edited a row a kind
  (uxfixG: the parts browser's picture, the name, how many, its eye and lock; a
  row selects them; lit in the selection's tint as far as they are selected, from
  the view too; other sub-assemblies' rows stay as they were, so the tree keeps
  its shape); an empty model says what to do once (`Outliner.empty_words`): in
  the Model tab while it shows (`ModelEmpty`, never "Model 0"), else the status
  line's facts (`Main._model_tab_shown`), the inspector's Parts "0 bricks" and its
  other facts hidden (`modelsteps_probe`). A
  row selects its parts, a double-click edits inside it, `F2`
  renames it in place, its eye and lock (the model's row too; shown under the
  pointer, or where hidden or locked) hide and
  lock it whole, and dragging a row onto
  another nests it there (onto Model, back to the top), one undo step, the
  row it would go into outlined (none where it may not: itself, its parent,
  a row inside it, a row inside another copy of itself or of a sub-model it
  holds, `Assemblies.into_itself`, said on the status line as the row is
  reached, "Not moved: ... would go inside another copy of itself"). No way
  in makes a sub-model hold itself (`Assemblies.held_twice`): Builder.regroup
  refuses such a move ("Not moved: a copy of d3 would be inside a copy of
  itself"), and a paste or duplicate into a copy of itself puts nothing down
  ("Not put down: ..."), the paths of what it carries unshown asked too
  (`Carry.held`; heldpaste). Moved so, the copies following it took parts nobody
  moved out of the model and the file reopened 16 LDU lower (c16r2's fuzz
  round 106, #463, writereview #1, #2; `wholewrite_probe`'s cycle, twin,
  cyclepaste and heldpaste); a suggestion dragged onto another merges them. The drag
  begins from the row the press was on (`Outliner._carry_input`): the mouse
  past the window's drag threshold, a finger held still `FlingScroll.HOLD_MS`
  and then moved (moved at once, it scrolls the tree), heard by the window
  first (`Outliner._heard`), as a menu its hold puts up takes the window's
  input; a finger moved onto that menu, or on its way there, is the menu's:
  it stays up and the lift there chooses nothing (`Outliner._on_menu`;
  `subexport_probe`'s F5 slide, then the keys choosing from it); moved
  anywhere else, the menu goes as the row lifts, and as Godot then lets go of the
  mouse it makes of the finger, the finger's moves and lift carry and drop
  it (`Outliner._follow`); held at the tree's top or bottom edge, a carry scrolls it
  (`Outliner._edge_scroll`; Godot's own is off: 4 units deep, and never at
  the top of a tree below its header); a model shared to look
  at or being laid takes none (`Shell.why_frozen`); Escape while carrying a
  row puts it back with nothing changed and the selection kept
  (`Outliner._input`, ahead of Main's Escape). The menu key or Shift+F10
  opens the chosen row's menu beside its name (`Outliner._menu_by_keys`),
  the arrows and Enter choosing in it, and choosing a row partly out of
  sight scrolls the tree only when its middle is out of sight
  (`Outliner._in_sight`). A sub-model carried into another while edited
  inside is still the one edited (`Assemblies.move_into` carries `entered`,
  as `make_unique` does). Probe: `tree_rows_probe` (headless; 7140-1 at
  1280x720, 1400x900 and 1920x1080: a row at the top, middle and bottom,
  scrolled or not, chosen and then a second, 0 px moved and a double click
  editing inside it; a small model's first choice; Escape mid-carry; the
  menu key and Shift+F10; `--phone`, and `--tablet` held upright). Probe: `treedrag_probe`
  (headless: the mouse's drops with Undo, Redo, Save and a reopen,
  sereview's scrolled row drags at 1400x900 and 1280x720 (alone with
  `--rows`), the gates; by hand `--phone` and `--tablet`: a finger's,
  held with a menu of the tree's own put up and then moved too).
  Folded or open as it
  was left (`outliner_open`). It looks again at every redraw of the world and
  twice a second, and works itself out again only when what it is made from
  has changed: the model's revision and undo history, how many parts are
  hidden and locked, the sub-assembly being edited, what is broken out and
  selected; folded, its header's count is the counts line's
  (`Inventory.pieces_of_model`). Worked out only while it is shown, it is
  worked out as it is shown (`Outliner._notification`, its panel opened):
  it stood empty, or the last model's, up to half a second (se4check 8).
  A right click on a row, or on a Mac a Ctrl-click (`EditVerbs.mac_right_click`,
  the view's and a part's rule too), opens its row menu. Probe: `assembly_probe`; `see_inside_probe`
  drags the cut up Orthanc with it folded and open, and has it say a
  sub-model hidden and locked by the keys and a part taken off and put back.
  Someone else's LDraw file of sub-models (`ModelStore.opened_source`) is
  listed as its file instead (`src/ui/file_models.gd`, APP_UX15 F6): the root
  row its first section's FILE name, then one row a `0 FILE` section in the
  file's order, by the name its FILE line gives it, "×N" after one the model
  places N times with each copy folded under it, said by where it is placed
  ("in Tow Truck.ldr, line 9"), never "(copy 2)"; a section nothing places
  (`ModelStore.unplaced_sections`, what a write carries as it is) is "(not
  placed)", its part lines its count; pressed (a click or a tap; Enter, or
  Right and Left as on any row) it opens to list what its lines place, read
  only (`FileModels.unplaced_parts`: "3001 Brick 2×4 ×1", a sub-model by its
  FILE name): nothing of it is selected, carried or renamed, and no tab opens.
  Editing such a section is a later unit (the review of 12-26 took the tab
  that held one alone out). Outside the tab a copy of such a file is named as the tab names
  it, everywhere a copy is named (`Assemblies.label`, which asks the shell's
  `Assemblies.labelled`, `FileModels.copy_said`): the status line "Z Chassis.ldr
  in m cab.ldr selected", or where its sub-model holds two, "a wheels.ldr, 2 of
  2"; "Editing …"; the inspector's head; the path over the model a file name a
  step (Tow Truck › m cab.ldr › Z Chassis.ldr, `Assemblies.said(path, true)`);
  the row's menu "Export “Z Chassis.ldr” as its own file…"; the history, a
  refusal's words and a session's answers. Never "(copy 2)", and never one
  name for two copies; a model made here keeps `Assemblies.numbered`'s
  "Wing (copy 2)", and a session that types that form still finds the copy.
  The file's parts
  (a FILE that declares itself a library file) are no row. A sub-model's row
  placed more than once selects every copy at the level holding them all,
  and a double click edits inside its first. Every count in the tree is
  parts as a builder counts them (`Inventory.pieces_among`: a flexible part
  one), and where that is not the LDraw lines it places, both over the tree
  in one place (`ModelLines`: "252 parts · 358 LDraw lines" on 5540, the
  flexible parts in its tooltip). A loose part's row leads with its number
  ("3024 Plate 1×1"), kept whole as the name is cut; the loose parts are the
  list's last rows, the model's own and then those of the sub-model being
  edited, so a row chosen (which enters the sub-model its copy is in) stays
  under the pointer (`tree_rows_probe`). A model made here keeps its tree of
  copies. Probe: `modeltree_probe` (headless: expert_order.mpd's
  rows, presses and names outside the tab, its unplaced section's parts listed
  and folded, the file exported as it opened; 5540's counts; 10179's rows; the
  castle's tree).
- `sections`: a model split as a builder builds it, one section at a time
  (`src/assembly/sections.gd`, `src/ui/sections_ui.gd`). Build, Suggest
  sections (or the model tree's Suggest sections) lists suggestions under
  the tree's rows, numbered in build order, each with its part count: a
  click selects its parts, a double-click (on a row chosen or not, in a
  browser too, where both presses come in one frame) or `F2` renames it, dragging one
  onto another or Merge joins it to the one it is held to most, Split
  parts it where it is held least, the tick or Accept makes it a
  sub-assembly, Accept all makes every one in one undo step. A copy the
  sections split is a copy in each, each piece but the first numbered as a
  new copy is (`Assemblies.numbered_apart`, and Make sub-assembly's for a
  copy only some of whose parts it takes): a file opened again numbers a
  sub-model's copies across the whole model, so seven pieces of the
  castle's tower each still "#1" came back 1 to 7 and the next save was
  another file (sectmove; `splitname_probe`'s numbers check). A copy all
  of whose placed parts one section takes keeps its number, what it holds
  that is not on the baseplate going with it (`sectmove3_probe`'s n1
  cases; snrev4 N1 saved Wing#2 as "Wing 3"). A suggestion asked again,
  put away (another model opened, New, closed) or acted on while it is
  worked out lets the first go: each ask its own number and list, shown
  only while the latest on the same model (`Sections._asked`); the tally
  read the shared list across its frame waits, so a second ask mid-run
  stopped it with script errors and its MCP job never ended
  (`suggestrace_probe`, 10 rounds on 10179-1, its slices a millisecond by
  `FramePace.slice_us_for_probe`: the naming fits one 12 ms slice on a fast
  box and gives no frame back, so no round reached it; sectmove3b). How it
  decides: the booklet planner's reading (`Instructions._survey`,
  supports, `_find_assemblies`, `_find_bundles`; the reading the booklet
  and the timeline keep when the model's shape is the one they read,
  `Instructions.read_shape`, so read once for all three) and the build check's
  joint graph as Balance builds it (`Stability.contacts` studs, `Joints`
  pins, axles, clips); a sub-model the file has that fits a section and is
  one piece, and the planner's sub-builds, stay whole; the booklet's own
  order is cut near every bag's worth (about one section for every 90
  parts, 2 to 40) where least holds the parts before to the parts after,
  each run split into its pieces so each section is one piece, numbered so
  each comes after what it needs; minifigures are a
  section of their own. `Y` (Build, Break out the section, or the tree's
  Break out) pulls the chosen sub-assembly up off the studs it stands on,
  or out the side of the model it is on, two studs clear, by whole studs
  and bricks, one undo step; `Y` again (or Edit, Put every section back)
  puts each part back exactly. Where each stood is kept on the world
  (`BrickWorld.broken_out`, carried by the history's `sectionout` step) and
  a file is written with every section in place (`BrickWorld.home_of`,
  `ModelStore`). While it is out its place is kept for it, as a part's
  is: the lattice reads the homes off `broken_out` (`BrickLattice.kept_from`)
  and every room test asks the one question, `kept_met`, never forgiven
  (`collides_boxes`, `collides_moved`, the drag's `_clear_round`, J,
  `Pose._has_room`, `HingeAlign`, Mirror, a merge's split, the AI's rooms,
  and Grab's box tests that let a part near nothing pass untested:
  `_boxes_meet`, `_never_meet`'s sweep and `_room_for` ask it of the box,
  `Grab._kept_near`, so a beam turned level over a wall by a drag on its
  joint or `move_part` is stopped at the home);
  on a worker it reads the reserve as a snapshot taken on the window's
  thread when the work began (`keep_for_worker`: GrabDrag's session moves
  and big-section check, a motion worked out off the frame), and lattice
  copies carry it. So a ghost there is red naming the part whose place it is (aimed at the
  studs in the gap it is seated there, red, not lifted onto the section
  over it: `room_for`'s `keep`), and a click,
  `put_part`, a figure, the arrows, the Move handle's drag, J, Pose and
  `pose_model`, mirror, `move_bricks`, a session's `move_part` on its worker,
  a copy in hand (paste,
  Duplicate, Into this model), Grab, Simple's tray, the AI's design check
  (`edit_model`, the command socket: "is where X goes back to") and
  Brickify's spot are all refused there; the section's own parts entered,
  and the whole of it, move over its home freely, but what goes back with
  the section entered must have room where it would go back to (above the
  ground, clear of other sections' homes and the model, what it met as
  built aside, as Put back allows), and the rest is kept from every home,
  the one entered's too. What goes back with it is decided by membership
  (`kept_met`'s `ignore` and `joins`, never "no id yet"): a part of it, or
  a new part only where the act puts it into the section (the hand from
  the bin, paste and Duplicate, Strengthen, a pattern, a session's palette
  put, a copy that follows into it, `Builder.joins_entered`);
  `put_part` (a sticker, a print, Fit), the AI's add, a figure from the bin
  and a lifted part of the model keep their own group, so they are asked
  every home (sgrev F1/F2: with a section entered, Select all and the
  arrows, a hinge drag, `edit_model` and `move_bricks` moved outside parts
  into its home, and `put_part` and `edit_model` add put parts there).
  Select all, Select by and The opposite keep to the sub-assembly entered,
  as a click and a box do. The whole entered turned (R, T, a typed turn)
  goes back turned and is asked where (`BrickLattice.turning`); slid, it
  is let through. Put back refused names what is in the way (a
  part of it going below the ground, another section's part, or the part
  built there: `Sections._stopped`), and Put every section back says the
  same (`SectionsUi._put_back_all`, never "nothing is broken out" with
  one out); Put back always lands,
  and the place is free again once it is back, undone, another model open
  or New (nothing is stored: `sectgap_probe --cases` on its own tower,
  each path with pre261 beside it, and `--pictures=DIR [--simple]` in a
  window for the ghost red in the gap, aimed by Main's pointer as a pointer
  event sets it; `sectrev4_probe
  --phase=gap,release,entered` every way in on a wall, its covers read
  rather than its boxes, an outside part moved into WallTop's home with it
  entered by number and by the arrows, and `--phase=cost` Orthanc's aim and
  handle drag with one out against none, by hand; `sgrev_probe
  --phase=entered,adds,pointer,grab,cost` each way an outside part or a new
  one gets into an entered section's home, judged by Put back, the bytes,
  Undo and Redo; `sgrev2_probe --phase=turn,member,touch,regroup` the same
  for a section not entered: turned whole, a member moved by number and by
  `edit_model`, one moved onto what it met as built, and a sub-assembly put
  into it in the model tree; `sectgap5_probe --phase=lets,into,together,flex`
  what the one gate, `BrickLattice.kept_met` by membership, lets through: a
  member moved alone with room going back takes its home with it, a part put
  into a section out (`Assemblies.move_into`, `Builder.regroup`) keeps its
  place in the file or is refused with `Builder.regroup_refused`'s words, and
  Build together's own place onto a home is refused, and a session's
  `lay_flex` across a home is refused with "Not laid"; `sgrev3_probe
  --phase=tag,swap,select,held,nudge,nested,two,reopen,words` a session's
  assemblies tagged into a section out, `edit_model` and `edit_selection`
  swaps and adds that join it, and an arrow nudge's words; `sectgap6_probe
  --phase=undo,defer,room,nudge,replace,words` what those must still do: a
  tag is one step Undo takes back, a tag into a section out waits for Put
  back and is said (`Assistant.tag_refused`), a swap and an add with room
  going back are made in the section, the nudge names what is in the way and
  lights it (`Builder.refused_words`), and Find and Replace's longer part is
  refused at a home). So is every reader of the model as built: the plans
  (`copy_paced` twins at home; `Instructions.plan` plans a copy at home),
  the booklet, the build video, a 3D file, the model's size, and Copy
  (`Carry.gather` as_built); a lift and Duplicate take what is shown.
  `Shift+Y` (View or Build, Exploded view) draws every
  section apart, lifted by its place in the stack and spread from the
  middle, over 0.6 s, and back; framed on what is drawn, and a click
  picks what is drawn under the pointer (`SectionsUi.pick_drawn` through
  `EditVerbs.brick_at`), so a section is chosen where it is seen: only while
  the world draws what the view drew, so in Simple, which sets the view
  aside and draws every part where it stands, a tap picks the part where it
  stands, and back in Full the view and its picks are as they were
  (`simplefix5_probe`: apart, then every other piece of Full's view a pick
  reads). A model of
  600 parts or more is suggested on a worker, with Cancel, the window
  drawing meanwhile
  (`BrickWorld.set_drawn`: nothing of the model moves). On Orthanc 18.1 s
  became 9.2 s at a load of 40 to 48, and 6 s headless once the booklet
  has read the model; then 8.4 to 10.0 s became 4.8 to 7.3 s at a load of
  17 to 25, side by side, with the joint graph read on a worker of its own
  beside the order (`Sections._cut_on_a_worker`) and the planner asking
  only where an answer can be: a part under one by the height of tops
  (`Instructions._hangers_of`), loops again only among parts on one, the
  next part among its region's own ready (`_sequence_into`)
  (`command_probe --subjects=orthanc --only=suggest_sections`). Then
  3.1 to 4.0 s became 2.3 to 2.8 s of its own, the same half hour at a
  load of 6 to 16: a region's ready kept lowest first, looked through only
  as high as the best so far can beat (`Instructions.Ready`, `_best_low`),
  whether a part is near the step kept from one part of it to the next
  (`_near_step_kept`), and what the step pictures read of each part from
  where it is alone read on a third worker beside the order
  (`Pictures.read`, `take`) (`sections_cost_probe`: under 3 s of its own
  on the tower; with `--into=DIR` each model's sections and the planner's
  steps written, the same byte for byte before and after on the tower,
  10179-1, 42093-1 and 31025-1). The
  reading, the booklet's steps and the sections are the same, hash for
  hash, on the car, house, tower, kart, corner shop, castle, Orthanc,
  orrery, barn owl and station, with their authored steps and without, and
  part for part cut on one worker or two (`bigmodels2_probe` on Orthanc).
  Evaluate the
  section… shows the chosen one alone: parts as the parts list counts
  them, lots, weight, one piece by the joint graph and by the build check
  on it alone (`Assistant._checked`), whether it stands on its own base
  (Balance), the studs and pins that join it to the rest and what that
  carries (80 g a stud, Stability; the studs read as the suggestion reads
  them, `Stability.stud_joints` over the section and the parts beside it,
  so two parts whose covers overlap are no stud joint; a pair the lift reads
  only across an overlap, no stud's tip in either, is one pin, axle or clip
  joint, held by its pin, axle, hinge or turntable or seated, there and in a
  suggestion's "joined by": 1793-1's turntable no longer stands on 18
  studs; a part seated in another by no stud and no named joint, 6753-1's
  control stick in its base, is one such joint, weighed as one stud,
  `Sections.SEATED`, and two turned covers that only touch,
  `Stability.beside`, are joined by nothing), and its own steps;
  with its parts list,
  BrickLink wanted list and booklet (`_export_booklet` with the rest left
  out). All of it works with the assistant off. For other code:
  `Sections.graph_of` (the joint graph, static: studs, turns, pins, fixed)
  and `break_out_parts(ids)` for parts that are no sub-assembly. Probes:
  `sections_probe`, and `seated_probe` for parts seated in each other,
  only touching, or turned to each other on real sets (6753-1, 1793-1);
  in a browser, `tools/web/sections_flow.mjs`.
- `swing on a hinge`: `J` / `Shift-J` (or the Hinge tool) turns the
  selection 15° about the joint it hangs from — a hinge's pin, a clip on a
  bar, a turntable's disc: a shaft of a selected part in a bore of an
  unselected one (`Joints.rounds`). It may press only on the part it is joined
  to; anything else refuses it, and what it would hit is named and lit
  (`Builder.refused_by`, `EditVerbs.swing`). The parts stand off the grid afterwards, held
  as turned covers (`Builder.swing_selection`). A selection on no round it reads
  is turned on the joint a drag turns it on (`GrabDrag.swing_for_key`, Bodies: a
  door lodged in its frame hangs on the hinge BrickNet's labels name), kept where
  it is turned; with the part it turns on selected too it says which to select
  alone (`GrabDrag._joint_inside`), and what it meets at once is named and lit
  (cadfixA, uxaudit14 #1). With the Hinge tool on, every part that swings on a
  hinge, a click hinge, a turntable or a pin, no minifigure's, is outlined in the
  pale hover line and the line says so (`Main._outline_swings`, `swing_outlined`,
  `brickworksState.swings`). Simulate on a model with nothing driven names what
  swings and how (`SimulatePanel._swings_words`, Playable's doors, booms,
  turntables, steerings) and offers no Play; Play is greyed while it reads. The selection's bar offers
  Hinge at every selection by `Builder.hinge_offered` (perfselect): a part
  with no round of any kind reads none of its neighbours, one with a round
  asks only whether a round of it turns in another's (`Joints.joined_across`);
  the angle is worked out only where it is shown or used. `hinge_offer_probe`
  (headless) holds the offer to the whole angle's answer over 200 seeded
  selections on 10030-1, 10297-1 and 6685-1 (`--list=FILE` to set beside a
  run from an older tree: the same lines).
- `meet on hinges` (`src/assembly/hinge_align.gd`, the inspector's `prop_meet`
  in its Hinge row with two parts selected, `SelectionCard._met`; Properties'
  `Hinges  Meet` before the frame put it away, back in the card by docshots2;
  docs/APP_UX.md B4): every hinge, clip and
  turntable between the two (Bodies' tree, each side back to the body both
  hang from) swings so a free end of the one meets a free end of the other
  that takes it — a click hinge's finger in a fork, a pin in its eye, a clip
  on a bar — with the least bending, the new joint's bend counted too, so a
  line of eight hinges closes into a regular octagon. Click hinges end on
  their 22.5° clicks; every part must have room where it ends up and stay
  above the model's lowest point. One step to undo. Otherwise nothing moves
  and the status bar says why: not joined, nothing between them turns, no
  free ends that take each other, "the nearest leaves them N plates apart",
  "they meet only between the hinges' clicks", or what would run into what.
  Probes: `hinge_align_probe` (a ring of eight click hinge plates, a wing
  and its strut, the build check on each, the refusals) and, in a window,
  `hinge_align_ui_probe` (the ring closed in three actions, one Ctrl+Z).
- `grab and move on a joint` (`src/ui/grab_drag.gd` over `src/assembly/grab.gd`;
  owner, 2026-10-17): with the Select tool a drag on a part that hangs on a
  joint moves its whole rigid body and everything beyond it about that joint,
  as the real thing moves; no tool or panel first. A click still selects; a
  drag on a part held rigidly to what stays still carries it (`EditVerbs.
  drag_start`), as does Ctrl's copy-drag and a locked part. Either way the
  part pressed ends selected (`Main._grab_on_joint` selects it once the grab
  has taken hold, so a selection never changes what the grab moves; a second
  finger puts the selection back): `PROBE_SIZE=390x844 tools/probe.sh
  grabselect_probe` by finger and `PROBE_SIZE=1280x720` by the mouse (appwalk:
  the car's headlights turn on one stud, and a phone's Turn, Colour and
  Delete stayed greyed after a drag on one). Turn: a hinge, a
  clip, a turntable, a pin or an axle in a round hole, a 1x1 part on one stud;
  a click hinge on 22.5° clicks. Slide: a drag along the line of a clip on a
  bar or a hole on an axle (the first few pixels decide). Ball: every way.
  It stops at the last angle the lattice has room for (`Grab.turn_to`
  bisects). A gear drives its train by the teeth (`Mechanism`, as Simulate),
  and what hangs on a driven body by a joint of its own goes round with it
  (`Grab._follow_driven`). A closed loop moves as it allows (`Linkage`, below);
  a locked train or a loop with no freedom is said, not moved, with the way
  to move it anyway ("…: not moved · X takes it into hand to put anywhere",
  `GrabDrag` keep; ux16's walk 2, King's Castle's Back Left wall on its
  hinge pin, `ux16_desktop_probe --only=p20` then lifts it by X). While dragging the model
  is drawn moved (`BrickWorld.set_drawn`; revision, lattice and history
  untouched), weighed each 50 ms (`Balance.weigh_pose`): polygon and centre of
  mass on the floor, loaded stud joints tinted, the model leaning 4° when it
  would tip, a status line. Let go: a joint without friction (a pin without
  ridges, an axle, a turntable) swings down under its weight (`Grab.settle`),
  and so does every free joint inside what moved ("2 free joints inside it
  swung down too"); one undo step ("turned the arm, 2 parts, on its hinge to
  45°"), and the status bar says how it stands. A model then past its edge
  falls over (`Topple`, below) in 0.5 s, in the same step. Escape puts it
  back. Past 40 moving parts a frame's room test stops at 10 ms and the rest
  is checked on pauses and, let go, on a worker (`Grab.verify_step`,
  "checked when you pause"), and kept with its cells, bounds and rows worked
  out on a worker (`BrickLattice.cover_for`; Grab 15: 7191-1's keeping frame
  107 ms to 18, `grab_probe -- --only=big`); a stop met and not yet found is dropped once
  the section stands where its whole test finds room (`Grab._shown_on_trust`),
  and a slide drawn on past a stop is not tested again; a press on a big model
  before its joints are read says so. A turned part whose cover is not kept is
  asked where something is, not worked out whole (`Grab._blocked_turned`,
  `BrickLattice.TurnedCover`): `grab_probe -- --check-covers` works each out
  whole too and fails where the two answer differently. Over MCP: `move_part` (degrees=, along=, or to= [x, y, z]
  studs: the part drawn there by its chain, `GrabDrag._chain_for_session`).
  Headless gear check without a pointer: `grab_probe -- --gears` (8020's
  crank turns the sails 1 in 9). A model cleared while a let-go is still being
  checked (Clear, New in place, an open over it, a session's clear_model) drops
  the let-go first and keeps nothing of it (`BrickWorld.clearing`,
  `GrabDrag._world_clearing`): left running, the check read parts the clear took
  away (81 script errors in `Grab._swing_inner` as grab_probe opened its next
  set, reds14). grab_probe's own presses go through the root's final transform,
  so a headless run lands them on the part (they landed 25x off: ~40 FAIL);
  headless it still fails what reduced motion and undrawn frames change
  (falling, coasting, ~14 checks): its bar is the window run.
  A copy of a shared sub-assembly posed is made its own first, in the same
  step (`GrabDrag._own_copies`; `grab_probe -- --only=copies`, two alike
  minifigures and move_part). Held still 0.4 s, then dragged: the part by its
  chain of joints (`src/assembly/grab_chain.gd`, "chain" in the status bar;
  `grab_probe -- --only=chain`, a hand and 4096's crane end). Held is what a
  frame saw (`main.gd` `_press_hold`, `src/ui/press_hold.gd`): pressed and
  dragged at once across one 600 ms frame it is an ordinary grab, as in a
  browser drawing a frame a second. The hold is timed from the first frame
  after the one that handled the press, so that frame's own work is never
  held: a press whose own frame does 600 ms of work before the app's
  process (`src/dev/press_frame_work.gd`, as a slow page reads the bodies
  there), then a drag, is an ordinary grab, and so is one whose frame draws
  for 600 ms, the pointer still where it was pressed in the next frame (the
  browser sends the move a frame late), then a drag. Timed from the press,
  or from that frame's process, each was a chain, and grab_flow's flywheel
  on m81's preview said "Chain: the Technic Gear 40 Tooth…" and never spun.
  Turned and turned back over MCP: `grab_probe -- --only=steer` builds a real
  session's buggy (`tests/fixtures/mcpwalk/steering_buggy.json`) and turns its
  steering wheel +30, -60 and +30, back where it was built, the chassis still.
  Two parts askew to each other (`Bodies._askew`) hold by more than one stud
  only where the studs go into sockets or holes (`Bodies._takes_stud`); a
  lone stud the turned part does not take holds nothing (6753-1's fifth
  wheel, tipped 19° on its axle over a chassis brick's stud, turns on its
  axle), and one it takes is a joint that turns on that stud, as a plate
  swung on one stud does (`Stability.turned_to`; `seated_probe`). A
  joint whose line stands upright says its weight does not turn it
  (`GrabDrag.for_session`). `grab_probe -- --only=kart` (in the full run; G8,
  MECHANISMS §17): a session's kart (`steering_kart.json`) turned the same
  way, its front axle checked to turn with the column one for one, then the
  same kart with its front axle put back as a section as the session did,
  made a sub-assembly (`Assemblies.make`), and with its bushes on the deck
  (`steering_kart_bushes.json`). A tyre stands on no baseplate stud (58090's
  tread gaps read as sockets: the turn back swung the chassis, the section's
  turn locked its gears); a part with no socket takes a stud only in a hole
  (`Bodies._no_sockets`: the bush on the deck locked the column). Then what
  holds a part that will not move: a round brick 2 x 2 gripping the column on
  the deck's studs, and move_part and the status bar (`GrabDrag.press`, carried
  instead) must name it and the deck's studs (`Bodies.held_words`); the deck
  and a front tyre locked, the gears lock and both are named
  (`Bodies.what_stays`); unlocked, it turns again (`GrabDrag.is_ready` compares
  the locked parts). `grab_probe -- --only=kart2` (in the full run and in
  `--only=kart`): the G8 re-run session's own kart, saved from its app where
  its turn back failed (`steering_kart2.ldr`), turned +60, -120 and +60, its
  pivot's 24 a third of the wheel's turn the other way each time (a gear on
  studs stands on them only through its holes, `Mechanism._in_a_hole`).
  `grab_probe -- --only=steering` (in the full run): every
  steering in the probe's sets (8020-1_Jeep, 8841-1, 8808-1, 8054-1, 8828-1,
  8062-1) turned +30, -60 and +30 over MCP from where it stands: each moves,
  the rack goes one way then the other, every part back within 0.1 LDU, what
  stays still; `--steer-set=FILE` for another. 42050-1 and 8273-1 too (G9:
  a block with pins on two lines, 48989, is not a lone pin,
  `Bodies._pins_on_lines`). G11 (MECHANISMS §19) adds 42076-1 (half pins in
  a steering rack's groove, `Bodies._in_a_groove`), 8862-1 (a shaft on a
  loop's line, `Grab._thin_on`),
  8832-1 (the round rack 2790a, loose in its holder) and 42043-1 (18942 in
  its housing 18940). Each turns back by the turn measured from where it
  stood. `-- --only=moving` (in the full run): 8074-1's crane on its
  turntable (a cable bends out of the way; G13b: its inner free joints swing
  180° on the first turn, and the turn back turns aside the one it presses)
  and 10220-1's door (what touched as built is forgiven in each later grab,
  as a pair: G13) moved +30, -60 and back, and
  10295-1's right door (G12, MECHANISMS §20: two parts block a move only
  where their exact shapes overlap, `Grab._clear_exactly`), and 6765-1's
  safe door on the hinge only BrickNet's labels name (G14b,
  `Bodies._labelled_hinge`); each also
  checks that no turn stopped where only the two parts' covers met.
  `-- --only=grooved` (in the full run): 8448-1's racer, turned at its
  steering wheel through its column's two 4L universal joints, and 5533-1,
  at its pinion: the rack with holes (32185, 6630) slides on the studs
  standing in its groove and comes back on the next turn
  (`Bodies._grooves_by_shape`; Grab 19, MECHANISMS §30); and 8466-1, turned
  at the pinion at its rack's end +30, -60 and back as the sweep turns it:
  the turn back still turns the loop, and the rack comes back within 0.05
  LDU (a loop carries no pinion off its rack, `Linkage._within`; Grab 22,
  MECHANISMS §36). Both 5533-1 and 8466-1 come back within the sweep's 0.02
  LDU (a loop measured from how it was built, `Linkage._from_built`), and
  8466-1's four universal joints drawn as one part (9244) are each a cross on
  two hinges square to each other (`Bodies._whole_crosses`; Grab 23,
  MECHANISMS §37). `-- --only=kingpin` (in the full run):
  9392-1's steering arm on two balls turns on the line through them
  (`Grab._kingpin`).
  `-- --only=swept` (in the full run): 41999-1 (a pinion lodged where no hole
  names its axle turns on its axis, `Bodies._driving_pinion`) steers as the
  sweep turns it (`_sweep_one`), both ways and back. `-- --only=meets` (in the full run): a move
  stopped by the model names the two parts that met (`GrabDrag._met_words`),
  and (G13) a made arm turned 90° towards a plate over its way stops at the
  plate, which a test of the end alone went through, and the other way stops
  6° round on its hinge's own base (`-- --only=path`). `-- --only=beams` (in the full run, and with
  `--only=moving`): 10205-1's and 10183-1's buffer beam is one body with the
  plate it sits on and turns with it. `-- --only=gapjudge` (or
  `--gap=FILE:DRIVER:MOVER:OTHER` for another pair) writes, for the
  eight stops G12 left (MECHANISMS §20), where the two parts stand, what
  holds the part met, and their exact shapes' overlap each half degree, to
  `gapjudge.jsonl`; `tools/shape_gap.py` (numpy and scipy) sets that against
  the parts' own solids, voxelised with their studs at 0.5 LDU;
  `-- --only=sockets`: 42111-1's steering links (2739a, sockets drawn as
  plain rounds) hang on their towballs by ball joints. Every OMR set with a
  steering: `tools/steer_sweep.py run LABEL` (181 files, four headless jobs
  under heavy, ~20 min; `--only=SET,...`, `--shots` windowed with pictures
  from above) runs `grab_probe -- --only=sweep --list=FILE` and writes
  `sweep_LABEL.jsonl` and `.md` to bench/results/grab13-2026-10-19 (G9's in
  grab9-2026-10-18, G11's in grab11-2026-10-18, G12's in grab12-2026-10-18); `table LABEL --against=OTHER`
  sets two side by side (MECHANISMS §20: 51 of 168 before G12; §22: 55
  before G13). Each row says how far the steering
  arms turned; every shared sub-assembly is made its own before the turns;
  each Godot it starts gets a data folder of its own (`.scratch-data`), never
  the owner's app data (opening a real set saves the parts it carries).
  The other moving things: `tools/move_sweep.py run LABEL` (the OMR files
  with a turntable, a door, ramp, hatch, gate, flap or lid, or a crane;
  `grab_probe -- --only=movesweep`) moves a turntable's top, a door and the
  biggest boom or arm on a hinge, pin or axle +30, -60 and back, and writes
  `movesweep_LABEL.jsonl` and `.md`. Each turn stopped where two parts meet
  is judged again by the two parts' exact shapes, the moving one a degree on
  (a click hinge a click on): `meeting` in its row, "real", "false" (their
  covers only) or "unjudged", and the table splits the meetings so; a thing
  that moves as far as its real parts let it counts as moving to its stop
  (G12). `--shots` runs it windowed under heavy and the GPU lease, with
  pictures of each thing before and at each turn (`move_SET_KIND_*.png`).
  Why a rack does not go: `grab_probe --
  --only=steerdebug --steer-set=FILE [--turn=ID or SET:ID] [--pair=A,B]
  [--links=ID] [--first=ID:DEG,...]`
  prints the rack's joins to the part its pinion turns in, every shaft near
  it, how far a turn's loop closes, where two parts stand and whose studs
  reach which, a part's body's joints (`--links`), after moves made first
  over MCP (`--first`), and pictures of the rack's neighbourhood when
  windowed.
  `-- --only=stays` (in the full run): 42081-1's tyre "23798" named from the
  catalogue, and what stays the biggest body, not its bucket (535 g by its
  box).
  Probe: `grab_probe` (real sets, simulated pointer events; windowed, the
  pointer cases need a window); browser: `tools/web/grab_flow.mjs`. Each case
  starts clean (`_clean_slate`: no button down, drag, grab, part in hand or
  selection left by the last) and presses only once the view has stopped
  easing (`_camera_still`); a case that dies on a script error counts as a
  failure. `-- --only=cases` runs the single-joint cases in the full run's
  order; `-- --only=coast,big` runs each named in turn in one run. A turn stopped by the model names the two parts that met, in the
  status bar and in move_part's answer. A tyre scrubs on the baseplate and a
  part that bends (a hose, a cable or rubber band skin) is never in a move's
  way; what touched where the model was built is forgiven in each later
  grab as in the first (`Grab._built_touching`), pair by pair and only
  where their exact shapes overlap as built or one has none; what a moving
  part's cover overlaps where a grab begins is forgiven for that part alone
  (`Grab._pair_forgiven`, G13: 10220-1's door went on through the tile one
  of its parts had stopped at). A loop's own joints turn their two parts
  against each other, and each pair that can meet as its joint turns is
  tested against each other by exact shapes (`Grab._meeting_pairs`,
  `_pair_clear_at`; not a pin, an axle or a round part on the joint's line,
  nor two parts a plane square to it keeps apart), asked only past the turns
  and slides already found clear, and in a loop's drag on the pause, not each
  frame (Grab 15, MECHANISMS §25), and not at all where no piece of one shares
  a place along the line and a distance from it with a piece of the other
  (`Grab._about_line`, `_pieces_apart`, Grab 16: 8808-1's six pairs). A pause
  checks a loop's way 4 ms a frame (`GrabDrag.PAUSE_BUDGET_MS`,
  `Grab.pause_budget_ms`). `-- --only=clipped` (MECHANISMS §26): 4002020-1's
  turntable, whose loop holds a clip on a bar with a ball end, turns +13°,
  -44° and back to 0.0001 LDU; 21019-1's, whose clip fills its handle's bar,
  is locked; neither clip ends into its bar's part by their exact shapes.
- `rigid bodies and joints` (`src/assembly/bodies.gd`): the model as rigid
  bodies (two studs or more, an axle in an axle hole, glue: one body; two
  joints on different lines between two bodies: one body) and the joints
  between them, from `Joints`' rules (studs_in, through, rounds, balls,
  held_otherwise). Resting with no stud in it holds nothing; resting on a
  joint's half with its studs under the foot is carried by it (a hinge brick
  on a turntable's top). A joint between two parts overrides their shared
  studs and cells (turntable top and base, hinge halves, click halves); a
  tyre is one with its wheel (a tyre drawn with no connector by the bore
  `occupancy.ring_bore` gives it), and a stud against a tyre holds nothing
  (rubber, no socket: 8054-1's steering wheel, a rim with its tyre, read as
  held by two dash studs, locked its column); a lone pin is part of the
  first thing it is in.
  tyre is one with its wheel; a lone pin is part of the first thing it is in
  (which pins are alone is read before any is joined). A piece nothing holds
  where it is (no part on the baseplate's studs, or with no baseplate on the
  ground; none locked; not the biggest, at most 300 parts) lodged in another
  is held by what it is lodged
  in (`Bodies._lodge`, MECHANISMS §16): an axle in a pin's stop bush or a
  joiner, a gear a file carries as a part of its own, a log in a gripper.
  A lone part sharing no cell with anything, where it or what it is in has
  no exact shape, is held by what goes through its middle, else by what its
  box is most into (G13: 8074-1's belt wheel on its axle, 10015-1's magnet in
  its coupling). One standing in round holes of two parts or more (a stud
  or a shaft in a bore no joint names, `Bodies._in_a_bore`) is lodged in
  each of them, and holds them together: 8808-1's side panels, each on two
  headlight bricks' side studs, are one with the chassis (of grab_probe's
  47 sets, only 8808-1 has such a part).
  A hose, a tube or a chain (`Flex.strung`) bends: it closes no loop, carries
  nothing on and is tested for room by nothing (`Bodies.flexible`).
  Racks (MECHANISMS §19): a rack in its housing (18942 in 18940) slides on
  the housing's line ("housing"); studs standing up into a grooved steering
  rack (87761, 64781, and the racks with holes 6630, 6592 and 32185, G12)
  ride in its groove ("groove"), found from the rack's shape wherever it
  has slid to (`Bodies._grooves_by_shape`); a piece with a rack its
  pinion holds slides where it rests instead of being lodged ("rests"); the
  round rack 2790a is loose in its holder; a socket drawn as plain rounds a
  ball's size holds a ball (`Joints.balls`). G14b (MECHANISMS §24): a
  pinion lodged in a piece whose rack it stands in turns on its own axis
  (`Bodies._driving_pinion`); a door, a hatch, a lid, a shutter or a
  window's pane held by nothing hangs on the part it is lodged in, where
  that part is in its piece's biggest body and BrickNet's labels name a
  hinge between the two (`Bodies._labelled_hinge`, `Exact.hinge_between`,
  `Bodies._stays`; door184 added shutters and panes, which were lodged).
  Each piece's anchor: a locked part's body, else what stands on the
  baseplate (a stud in a socket; never a tyre), or with no baseplate (a set
  on the grid, setfloor) what stands on the ground (an upright part's socket
  within 2 LDU of it, or of the model's lowest point where that is higher,
  as Balance weighs it; of parts there, the one a plate's stud would be in,
  `Bodies._nearest_face`: a turntable's base, not its top, whose sockets are
  read at its pin's foot, so flex_pose's turret turns; "ground", said
  "stands on the floor"; grabfloor:
  on the grid 21019-1's deck stayed, not its base, and a tower an arm was
  pressed into was lodged in the arm). Of the bodies on the ground that
  joints carry as one only the biggest stays, where every body on a
  baseplate's studs does: the ground holds nothing (suitegrab: with each
  kept still, hinge_align's ring of click hinges lying flat was eight
  anchors, "not joined"). A hose carries nothing on, so a brick on the
  floor only a tube joins stays as well (`Bodies._carried`; grab_probe's
  hoses: the tube pulled to its length holds the arm). A part
  of what stays that is not its anchor's own part says what joins it there
  (`Bodies.held_words`: mcp_walk3's door at 90°, its studs gripping the wall
  brick, said only that a brick of the wall stands on the floor). The ground holds nothing up: let go
  past its edge a model on it falls (`GrabDrag._fall_of` asks the plate's
  studs alone, `Bodies._standing`, not `_on_ground`). Else the body with the most
  parts, unless a body standing on the floor (within 2 LDU of the piece's
  lowest point, not by a tyre) is heavier (`Bodies.anchor_why`; not the
  heaviest outright, which a shell's box fools; MECHANISMS §18). Studs pressed on a part with no socket hold only in
  its holes (`Bodies.pressed_on`), or in one of BrickNet's holes or tubes
  (`Bodies._in_a_hole_exactly`, G13: a train's buffer beam 4022 takes the
  plate's studs in its cap, above its bottom face, where the catalogue reads
  no socket); a stud's tip is in every part but its own whose cover has its
  cell (`BrickLattice.bricks_at`), of several the first with a socket where
  the stud stands, facing it (`Joints.socket_at`; 9470-1's plate on Shelob's
  wedge turned with the winch axle over it); a stud the lattice finds in two
  parts that turn against each other is in the one its foot meets the face
  of, of those that reach the stud and take it by a socket or a hole (plates
  on 8836-1's Technic bricks held axles 35-70 LDU off that turn in them),
  but where that one has no socket, in the one the lattice found with a
  BrickNet hole for it (`Bodies._sits_on`); why parts are one body is kept
  (`Bodies.joined_by`) for the words of what holds one (`held_words`). Read ahead once a
  revision, on a worker wherever there are threads, from a copy of the model
  that keeps each part's sub-model path (`BrickWorld.copy_for_reading`: one
  without it read 42080-1's pneumatic tubes as one thing glued to the parts
  round them, its cylinders in no triangle; grab_probe missed it while every
  set opened on a baseplate, whose laying left the worker's reading stale,
  and the probe read the model again on the main thread) (`GrabDrag._ready_ahead`;
  from 300 parts until 2026-10-21), the parts' exact shapes read first on the
  main thread. The copies are made a slice a frame (`BrickWorld.ReadingCopy`,
  `GrabDrag._copy_step`, FramePace's light slice; a change meanwhile drops
  it), and they, a reading not kept and the reading a new one replaces are
  let go of on a worker (`WorkerTasks.let_go`): made and freed in one frame
  each, Orthanc's held a frame 97 ms after it opened and 40 to 75 ms where the
  worker ended (`tools/probe.sh grabtake_probe`, in a window, about 6 min:
  Orthanc, 6660-1 and 10176-1 opened, left standing and a part on a joint
  dragged, no frame of GrabDrag's own over 16 ms, and a press while the
  joints are read taking hold of the parts one after does, or saying they
  are being read from 300 parts). A press before it is done waits for the rest below 300 parts
  (`GrabDrag._ready_now`) and says so from 300. A reading on the main thread
  reads only the shapes of the parts on joints, and the rest, with the part
  in hand's, are read on a worker after it (`GrabDrag._read_shapes_ahead`):
  read at the first room test that met them, 8808-1's steering wheel's first
  stop took 16 ms of its 24 ms frame, and a Technic beam 15's first aim 36 ms
  (`drag_cost_probe`, headless, about 1 min: three turns of the wheel, every
  frame under the grab's budget, the first turn's as the others'). The status bar's weighing
  (`Main._weigh`) is on a worker too, its copies made and let go of the same way
  (`Main.weigh_joints`: a change while they are copied is weighed next; `tools/probe.sh weighsame_probe`,
  headless, prints WEIGHSAME md5 lines of every margin, what stands and the Stress tints after
  the same edits, to match against a checkout from before). Without threads (the iPhone's engine,
  a prerendered studio) it and Check stability weigh a slice a frame on the main thread instead
  (`Stability.check_stepped`, `Stability.Weighing`, 8 ms slices; since paceweigh 2026-12-10: in one
  frame the shop's 797 parts held it ~0.1 s and Orthanc's 2.3 s after every edit), a change before it
  is done giving null and a weigh again; `tools/probe.sh paceweigh_probe` (headless, about 1 min:
  section 4's smallest slices run unslept, `OS.low_processor_usage_mode_sleep_usec` 0, as a run with
  no screen sleeps each frame 6.9 ms and Orthanc's ~210,000 slept 25 min, nightred1230) holds
  pre261's Stability (`src/dev/fixtures/stability_before.gd.txt`), the new one in one go and in
  slices as small as they go to one report on 20 models and three that do not stand, and no 8 ms
  slice past 20 ms on Orthanc. GrabDrag's reading ahead of the joints (Bodies, Balance, gear trains),
  which without threads held a frame longer still (0.7-0.9 s on the shop, 5.9-7.6 s on Orthanc, 250 ms
  after every edit), is read a slice a frame there too (`GrabDrag._read_paced`, `_read_all_paced`,
  `Bodies.read_paced`, `Balance.prepare_paced`, and `Stability._stud_joints`, `Joints._studs_in`,
  `_balls` paced; the sync callers reach the same code with no pace): the probe's section 4 holds the
  bodies, joints, anchors, weights, balance and gears paced to those in one go on six models, and a
  part moved while it reads stops it. Stress's and Check stability's margins are weighed a slice a
  frame there too (`Balance.measure_paced`, from `check_stepped`; the probe holds them to one go's
  and pre261's on the shop and Orthanc). A slice is 8 ms, or an eighth of a slow frame up to 50 ms
  (`Stability.step_us`, `ModelPace`, which asks the work's own stop when the model changes). An open
  gives the frame back between its reading's steps (`ModelStore._between_phases`). The page's
  `weigh` ([revision, changed at, revision said for, said at], engine ms) lets `cad_frames.mjs` time
  the weigh's answer after each edit (`weigh_ms`); `cad_frames.mjs --iphone` walks it in WebKit as
  an iPhone 13; bench/results/paceweigh-2026-12-10/pair.sh runs the two engines at the same moment.
  A slow frame on the web carries what held it by name (`FrameLaps`,
  `Main._watch_own_frames`' fifth field), and `tools/web/cad_frames.mjs` prints each act's slowest
  frames' laps (`slow_laps`). Both read a version of the library
  (`PartLibrary.begin_reading`, since libread 2026-11-28), so a model
  opened with parts of its own adds them at once and neither is stopped:
  the add copies a table a version still shares before it writes it
  (8202-1 after 42082-1: 7 to 13 s to 1.2 s before; `bigmodel_probe`'s
  "opened while 42082-1 was weighed"; `libread_probe` times the add beside
  each reader, under 50 ms, the reader's answer the same). `the builder's frames after a change`
  (`tools/probe.sh ahead_probe -- --most-ms=50`, headless, about 3 min):
  move_part, Ctrl+Z and a click placing a part on the Ducati, 8808-1 and
  42004-1, each act's longest main-thread frame under 50 ms (9 to 18; on
  85bd1c4a 0.17 to 2.2 s), a press while the worker reads taking hold with
  its reading, and one during a session's move saying why it does nothing.
  `grab_probe -- --survey FILE` prints the bodies and joints.
- `moving a body on its joint` (`src/assembly/grab.gd`, `Grab`): one grab's
  state, pure until `commit`: `begin` (what moves, on what, or "rigid",
  "loop", "locked" with `why`), `turn_to`/`slide_to`/`ball_to` (tested along
  the way in steps that move no point more than 2 LDU, `Grab._walk`, and
  bisected to the last pose with room from the first step with none; G13,
  MECHANISMS §22; a loop is put back as it was after the walk,
  `Linkage.kept_state`, so its end is solved as if there were no steps; a
  free joint inside what moves that the model presses is turned aside,
  `Grab._push_aside`; a small section's drag tests its way for 2 ms a frame,
  `walk_budget_ms`, and what a move's frame had no time for in each frame
  after that no move tests in, as long, from where it was checked
  (`Grab.verify_step`), so it stops where it would on a faster machine; a
  click hinge stops at the last click short of what is in the way
  (`Grab._click_short`), let go as dragged too; `grab_probe -- --only=click
  --slow-walk=US` makes every room test with a budget that many
  microseconds slower (`Grab.slow_usec`): before, at 150 it stopped at
  67.5° in its base, at 250 to 1500 went through it to 157.5°, let go at
  -144°; each turned joint's drag checks that where nothing stopped it
  nothing is in its way, that a click hinge is let go on a click, and that
  GrabDrag's own work in the drag's frames keeps to a 60 fps frame (three
  past the box's cores); a loop's turn is put on a
  quarter-degree grid in a drag only, a session's goes where it asks; what
  stands near each moving part is asked of the lattice for its cells and four
  more, at the press, and sifted from that, `Grab._near`, G14a, MECHANISMS
  §23; what stays across a joint is forgiven only for its partner,
  `Grab._across`, a slide tests what its turn's sweeps left out,
  `_turn_only`, and a pair whose covers overlap where a grab begins, one
  with no exact shape, goes no deeper than it began, `_no_deeper`, Grab
  17, MECHANISMS §28, `grab_probe -- --only=bearing` and `--only=path`; the
  joint turned alone's two parts are judged by their exact shapes but the
  pieces its line goes through and what was built into each other, worked
  out at the press and asked along the way where due, a click hinge's at
  each click, `_meeting_pairs`, `_pair_forgives`, `_pairs_due`, hinge77,
  MECHANISMS §35, `--only=hingerange`: a 3937/3938 top stops 6° the wrong
  way and 95° the other),
  `follow` (the pointer's ray to an angle, a slide
  or a ball's turn), `settle` (a free joint down under its weight), `commit`
  (one undo step). `grab_probe` checks each on real sets.
- `closed loops of joints` (`src/assembly/linkage.gd`, `Linkage`; MECHANISMS
  §11): a part held at both ends (Bodies' closing links; not a part that
  only rests on a stud at a hinge's free end, `Bodies.rests`) moves as its
  loop allows: the loop's joint angles (and slides, and a ball's three turns)
  solved by damped Gauss-Newton with exact derivatives, from the last pose,
  in steps sized by the fastest turning joint (0.5 rad), each started along
  the last step's slope, closed to 0.5 LDU on the way and 0.05 at the end; a
  part that spins on its own (a screw's input and what it drives) solved
  after the rest (`Linkage._reach_parted`; MECHANISMS §15). Stops at the
  nearest pose that closes ("its loop closes no
  further that way"); "Locked: this loop has no freedom" when it closes
  neither a degree one way nor the other. An engine's piston slides in its
  cylinder and its rod's ball end sits in it (`Bodies._slide_within`,
  `Bodies._bores_across`). A clip slides along its bar, and a hole along its
  axle, only as far as the two parts' rounds let it (`Bodies._rounds_room`: a
  flange, a ball end, the plate a handle is on); a loop's clip is held inside
  that by the solve (`Linkage._bounded`), by the two parts' exact shapes where
  they are at hand (`Bodies.exact_room`); an axle's slide and a piston's are
  not (MECHANISMS §26). The joints solved are those between groups of
  bodies their joints hold as one (`Bodies.held_together`: a frame on four
  pins is one), each group placed with its lead, so a steering in a chassis
  of pins takes in the joints that move (42125-1: 35 of 257); an axle's
  slide is damped a thousand times a turn (`SLIDE_WEIGHT`), a friction
  bearing, and an axle a part of the loop slides along in what carries it
  (`Linkage._carried`: `motions_probe`'s observatory, its telescope played
  out and back), a thousand times that; a rack hung on balls alone rests
  on what it lies on (`Bodies._rest_racks`), and a universal joint's
  centre turned off its end's fork, 3L or 4L, is pinned in it (`Bodies._cross_in_forks`), Grab
  18, MECHANISMS §29: `grab_probe -- --only=groups` checks them on 42125-1
  (knuckles 11.5° each way) and a tyre judged by its round on 8820-1. Each
  step starts along the loop's least change (`Linkage._tangent`, Grab 19,
  MECHANISMS §30): `grab_probe -- --only=bigstep` turns 8808-1's wheel 90,
  -180 and 90 in three moves and back within 0.01 LDU. `grab_probe -- --only=loops`: 8020-1_Jeep's
  steering (a four-bar: the rocker against two circles meeting) and 8218-1's
  engine (a crank-slider: the piston against the quadratic, the stroke twice
  the throw); `-- --debug` prints the joints, residuals and the derivatives
  against finite differences. `-- --only=fourbar` (windowed) also takes the
  drag's frames apart: the window's idle frame (30 before the press), the
  renderer's CPU and GPU time, the drag's own work and the batches rewritten,
  and checks the drawing's share of a frame under 4 ms, each frame's own time
  less the main thread's wait for a CPU (`ProbeTime`, 12 ms at a load past
  the box's cores). Whole frames depend
  on the box's load (MECHANISMS §13): read them on a quiet box.
- `racks and their pinions` (`src/assembly/racks.gd`, `Racks`; MECHANISMS
  §12): a pinion standing in a gear rack (the gear table's `racks`: teeth 8
  LDU apart, each rack's pitch line as measured on the OMR's sets) is one
  more equation of a loop in `Linkage`: the rack goes a tooth for each tooth
  of the pinion's turn against it. A 1980s steering turns from its column.
  `grab_probe -- --only=racks` (windowed): 8841-1_Chassis, 8808-1, and
  8054-1 and 8828-1 turned at the column above their bevels (the train's
  meshes offered to the loop, `Grab._train_to_racks`; the pinion's turn
  against the bevels' teeth), the steering turned by the pointer, every frame the rack
  against its teeth and both arms against the track rod's pins and the
  rack's place, by hand; pictures cut over the pinion. A loop that can only
  slide its grabbed joint is driven by the slide: `-- --only=scissor` makes a
  two-stage scissor lift and drags its foot along its rail, the top against
  2·sqrt(160² − x²). The loop pictures hide the drag's balance mark. A gear
  mesh offered to a loop is read against the line between the two gears'
  axes (`Linkage._gear_turns`), so a column riding on joints the loop moves
  turns its pinion exactly: 8062-1's column in its cab of hinges is in the
  racks run (the pinion against the column, both against the column's
  carrier); what carries the driver is held first (`Linkage._carrying`).
- `worms` (`Mechanism.worms_back_driven`, `Grab._worm_holding`; MECHANISMS
  §13): a worm turns its gear a tooth a turn and holds it; a grab on the
  gear's side is refused in words ("Held by a worm … self-locking").
  `grab_probe -- --only=worms` (windowed): 42042-1's winch (1/8), 8063-1's
  sower (1/24, its gear's side a loop), 8049-1's grabber and 8062-1's crane
  winch, each worm turned two turns by the pointer and its gear checked
  against the teeth its name gives every frame, then the gear's side
  pressed, first with nothing selected and again after the worm's turn: the
  sub-assembly a grab selects (`Main._grab_chose`) is the grab's choice, not
  a selection to move whole, so a press on its gear takes the gear (reds15:
  42042-1's winch was carried off its studs, 8063-1's 718-part tractor swung
  on its hitch). On 8062-1 the winch's shafts go through two universal joints
  (`Bodies.universals`, `Mechanism.join_universals`, `Grab._pose_crosses`;
  MECHANISMS §15): every frame the shaft past each joint turns as the one
  before it (in line, one for one), with pictures of the driveline drawn
  alone before and after (`u_before`, `u_turned`). `--worm-set=FILE` tries
  another set. A joint at an angle turns its far shaft and the gears past
  it by Cardano's relation (`Grab._cardan`; MECHANISMS §16): `grab_probe --
  --only=cardan` (headless will do) makes 8062-1's joint with its far half
  turned 30°, both towers locked, turns the crank two turns, and holds the
  far shaft to tan ψ2 = tan ψ1 cos β worked by hand (the mean is 4.1° off).
- `linear actuators` (the gear table's `actuators`, `Bodies._actuators`,
  `Racks.screws`; MECHANISMS §13): a rod in its actuator or cylinder slides
  and does not turn, never past the stroke the library's contracted and
  extended files draw (`tools/gears.py check`, `tests/test_gears.py`); in a
  loop it is a joint of the tree; the small actuator's input drives the rod
  a stroke over 19.9 turns; the loop's other joints are held by the screw,
  said; a pneumatic cylinder has no screw, so what its rod raises taken
  hold of and turned draws the rod (MECHANISMS §16).
  `grab_probe -- --only=actuators` (windowed): 42081-1's digging arm,
  42024-1's small actuator and 42080-1's crane on its two pneumatic
  cylinders (their rods pinned to the cab: the pointer drags the cylinder
  along its rod), the rod dragged past both ends, the arm
  against the law of cosines by hand, nothing it carries left behind (no
  part that stays lodged in one that moved, with no joint between them; a
  hose bends), the drag's own work a frame (mean and
  95% under 33 ms: about 11 and 18 on 42081-1, 10 and 23 on 42024-1, from
  253 and 148 mean before G6; the worst frame is printed, and passes 33 now
  and then on a loaded box), let go checked and kept in under 10 s (about 6
  and 0.5, from 19 and 3) and kept where it was let go, the arm grabbed and
  refused, the input turned over MCP. Each frame's pose is written to
  `poses_<set>.json` in the results folder, to set a run before a change
  against one after. `--actuator-set=FILE` tries another set.
- `a model that tips falls` (`src/assembly/topple.gd`, `Topple`): let go past
  its edge, the model turns about that edge until another corner of its
  cover reaches the floor, again while it still does not stand, and kept in
  the grab's undo step; "tipped over to the left and lies on its side,
  falling for 0.21 s". How it gets there is `Topple.timed`: a rigid body
  turning about the edge from rest under gravity, its moment of inertia from
  the parts, drawn by the clock (`GrabDrag._fall_frame`). What hangs on a
  free joint in it is held while it falls and swings on as it lands
  (`Grab.land_begin`, `Swing.carry`). Not on a baseplate's studs, which hold
  it ("It does not fall: it stands on the baseplate's studs"), nor a model
  Balance reads as past its edge where it stood.
  `grab_probe -- --only=falling` (windowed): a made crane (a tall arm on a
  hinge on a 2x2 tower) dragged out on no floor falls 42.79° as atan2 over
  every drawn vertex says, in 0.2110 s against 0.2109 by the energy integral
  by hand, no frame below the floor, then stays standing on a baseplate's
  studs; then a crane with a beam 3 on a free pin at its tower's side
  falls (0.1970 s against 0.1974) and the beam swings on as it lands and
  hangs within its friction (`-- --only=landing` alone); pictures before,
  falling, fallen, and a sequence of the landing. `-- --only=tipping` scans
  real sets through move_part. `-- --only=follow`: an arm hung on a driven
  axle turns by the tooth ratio (a made 8:24 train, 8418's B model).
- `swinging on a free joint` (`src/assembly/swing.gd`, `Swing`; MECHANISMS
  §14): let go, a section on a pin without friction, an axle in a round hole
  or a free turntable swings as a rigid pendulum about its joint, a chain of
  free joints together (Newton-Euler in the joints' turns, semi-implicit
  Euler at 1 ms), losing 2μr/d a half swing to the joint's friction, stopped
  dead by the room test, at rest within asin(μr/d) of hanging; drawn by the
  clock (`GrabDrag._swing_frame`, 8 ms a frame at most), one undo step with
  the drag, a click catches it (`GrabDrag.catch`), Escape puts it back;
  move_part runs it to rest and says how it swung.
  `grab_probe -- --only=swing` (windowed): a made beam 7 on a free pin, its
  period against 2π√(I/(m g d)) worked by hand from its parts and lengthened
  by the elliptic integral (under 1%), its loss a half swing against 2μr/d,
  its rest against statics and the settle, its energy never above where it
  was let go; 75° out with a sequence of pictures; caught by a press; over
  MCP; a column in its swing stopping it where a drag stops. `-- --only=double`:
  two beams on two free pins swinging together, the outer coming to rest
  where the settle hangs it, with pictures. The swing's frames' own work
  (the clock less the main thread's wait for a CPU, `ProbeTime`; three times
  the bar at a load past the box's cores) is checked under 33 ms and written
  to timings.json; the pointer stands still 60 ms by the clock, not a timer
  a loaded frame can spend at once, before it lets go. A stop pushes on the
  stopped joint alone (through the inverse mass) and a meet keeps the other
  joints' momentum, so a wheel on a free axle in a stopped frame does not
  spin up; move_part's run stops after `Swing.RUN_MOST_MS` (8 s) by the
  clock, kept where it was last tested, and says so:
  `swing_bound_probe` (headless, by hand without a model; each check fails
  on the code before it). A session's move_part is worked out on a worker
  (`GrabDrag.for_session`, a coroutine: the joints read from copies, the part
  taken hold of, its turn, its swing or settle, its cells; the words and the
  step on the main thread), so the window draws and a move past 20 s answers
  as a job (ToolJobs); a press meanwhile says it is reading the joints
  (`GrabDrag.READING_WORDS`) and does nothing (`is_settling`).
  `src/dev/replay_session.gd` replays a session's calls on the real scene,
  each with its time and its longest frame, a job followed to its answer, and
  the calls with a frame over 100 ms listed at the end; `--idle=MS` waits as
  a session thinks between calls (else the app's own work after a change,
  its weigh and its joints read ahead, falls in the next call). The technic
  lever's Ducati (hang60's calls, 191 of them): before, 13 calls held a frame
  over 1 s, the chassis turned 40° 16.8-19.7 s; after, with `--idle=1000`,
  none, and no move_part over 150 ms. A technic4 loader session (127 calls):
  14 over 1 s before, one after (review_model surface, 1.7 s).
- `coasting when flung` (`Grab.fling_rate`, `Swing.fling`, `Swing.add_geared`;
  MECHANISMS §16): let go while the pointer turns it, a section on a free
  joint starts at the pointer's rate (the slope of the turn against the
  clock over its last steady moves, within 0.1 s; still for 60 ms, or slower
  than 11° a second, is from rest; still is what the frames saw,
  `GrabDrag._held_seen_usec`, so a release read a slow frame late still
  coasts: `grab_probe -- --only=coast`, "let go across a 600 ms frame") and coasts against its bearing's
  friction; a gear train the joint drives turns with it, each gear at its
  ratio (its inertia times the ratio squared, its bearing's friction times
  the ratio); a turntable bears at two thirds of its disc's radius. A joint
  that holds by friction does not coast. The status bar says "coasting at
  1.8 turns a second, 2.3 turns so far"; the step "let go turning at …, it
  coasted … turns in … s against its bearing's friction, and came to rest
  at …";
  `move_part spin=` (degrees a second) over MCP.
  `grab_probe -- --only=coast` (windowed): a made gear 40 on an axle turned
  by the pointer at 1,080° a second by the clock and let go turning (each
  move put to the app as it is made, as a frame begins, as a real pointer's
  are read; the grab notes each move's time as it comes), its
  start against the pointer's rate, its coasting frames' own work under
  33 ms, its coast against ω²/2α and ω/α worked
  by hand from its parts, then the same with a gear 8 it drives (the 8 at
  rest where five times the 40's turn puts it), a picture mid-coast and at
  rest, one undo, move_part spin=720 against the hand form, and 4096's hinge
  flicked the same way staying where it was let go (spin= says it does not
  coast). Each fails with its fix taken out. Before the flick, 4096's boom
  on its rest by hand: dragged 10° down into its cones it stays, dragged up
  it lifts 20°, one step (`Bodies.rests`).
- `hoses follow a grab` (`src/assembly/flex_follow.gd`, `FlexFollow`;
  MECHANISMS §18): a pneumatic tube, a ribbed hose, a flex-system hose, a
  flexible axle or a string (Flex's swept kinds, and the same parts LDCad laid:
  165 and 166 read as 71533k01 and k03, 79 and 80 as 71944k01 and k02) whose
  one end is held by a part a grab moves and the other by one it does not is
  read at the press (`Grab._chosen`): its ends off its own end pieces
  (`Flex.ends_of_item`, which way each points told by its pieces, LDCad's
  bulged end being the other way round), the part across the hose's joint
  nearest each tip, its length along its pieces, its bend (`Flex.fit_bend`, as
  Reshape reads one). Each drawn frame (`Grab.drawn`, from every
  `world.set_drawn` of a drag, a swing, a coast, a settle) it is laid again
  between its ends' new places by `Flex.lay_swept`, its bend points carried by
  both ends, the length search started from the last laying's (`hint`): in a
  drag's frame for 2 ms at most (`FlexFollow.BUDGET_MS`, by 50 points), the
  rest carried from their last laying by their ends' moves (`_carry`) and laid
  in the next frames or while the pointer rests; kept, every one in full (100
  points, `FlexFollow.POINTS`). A pose that puts its
  ends further apart than it reaches (straight runs plus the line between)
  is no pose (`Grab._test`): the drag stops there and the status bar and
  move_part say "the pneumatic tube from the … holds it". Kept, it moves piece
  for piece, or is laid afresh in its place (`FlexFollow.swap`) when its layout
  lays more or fewer pieces, own end parts and colours kept, in the grab's one
  undo step. Saved, a hose LDCad laid gets its `PATH_POINT`s and `PATH_CAP`s
  where it now lies (`src/parts/ldcad_path.gd`), in a file written back over
  its source and in one written whole. `grab_probe -- --only=hoses` (windowed
  for pictures; `--hose=made|42080|42043|42050`, `--debug` prints the fit): a
  tube the app lays from the floor to an arm on a hinge, turned 20° (its ends
  in their holes, its length kept), kept, one undo, saved and opened again,
  then a tube 3% longer than the way between its holes stopping the arm
  and named by move_part; 42080-1's arm lowered 6° with its tubes from the cab
  (its T-pieces, held by nothing, hold nothing by a tube's length)
  (saved and reopened, LDCad's path between the new ends), 42043-1's cylinder,
  42050-1's ribbed hoses. Each pose is kept as a drag keeps it (the probe's
  `_keep`: `GrabDrag._own_copies`, `Grab.commit`, one step): kept by
  `Grab.commit` alone, 42043-1's rod turned in one copy of the cylinder
  19466c01 was an edit to every copy, `Assemblies.after_edit` took it back at
  the frame's end, and its hose stood where it was (4.682 LDU from its
  fitting, red from 12-10 to 12-28). A copy made its own is renamed, so the
  kept hose is read under its new path (8285-1's bonnet). What laying them costs a frame is judged by each
  hose laid again where it stands, the fastest of seven layings
  (`FlexFollow.lay_cost`), each of its own time (`ProbeTime`): a hose's mean
  at most 2 ms, and the budget plus the costliest laying within 3.5, the
  costliest given three times the 1.5 past the budget at a load past the
  box's cores. The drag's worst frame, a wall-clock figure
  other jobs on the box inflate, is said, not judged (G13b). `--slow-lay=US`
  makes every laying that many microseconds slower (`FlexFollow.slow_usec`):
  the cost checks fail, as they must, at 3000 on a box under its cores' load
  and at 7000 past it.
  `grab_probe -- --flex-survey FILE...` lists every
  flexible thing held at both ends and the joint between its ends (FLEX rows).
- `grab in a browser` (`tools/web/grab_flow.mjs`): opens a crane from a file,
  takes the arm by mouse where `window.brickworksGrab.handles` says it is,
  drags it up (turns on its hinge mid-drag, kept on release, said; its far
  end, a handle's `far_x`/`far_y`, stands 5 px or more elsewhere), Ctrl+Z
  puts it back (the far end within 2 px), then turns the turret on its turntable, then drags a crank of
  a flat four-bar beside it round and the loop carries the coupler and the
  other crank, then drags a beam 3 on a free pin out and lets go: it swings
  and comes to rest, and the swing's own frame cost is read from the page;
  then takes a gear 40 on a free axle by its rim, turns it round at half a
  turn a second by the clock and lets go turning: it coasts and says how far
  (`coast_deg_s` on the page), its coasting frames' own work under 33 ms;
  then opens a tube laid from the floor to an arm on a hinge
  (`tests/fixtures/grab10/made_hose.ldr`) and drags the arm: the page says the
  tube was laid again (`hoses`, `hose_worst_ms`) and the drag frames' own work
  stays under 33 ms
  (eight handles at most; the page asks for them with
  `window.brickworksGrabAsk`, and the app finds none unless asked); the
  app's frame cost of a drag and the page's longest wait (said with its ratio
  to a frame of the view turning; it fails only past a minute, a frozen page,
  since drawing in software grows with the box's load). `--big=FILE
  --only-big` opens a big model instead, waits for the page to go quiet,
  and times its frames standing still, the page not asking for handles (no
  frame past 100 ms; none found), then asks (found once, its cost said). On
  42082-1 drawn by SwiftShader: 1,201 frames in 20 s, none past 17 ms; the
  build before the page had to ask drew 20, each over a second. The swing
  also reports its frames against turning the view, both in frames the app
  drew a second (`window.brickworksGrab.drawn`; the page's median gap is
  mostly frames with nothing drawn), said and not gated: on SwiftShader on
  this box every drawn frame of the crane, a swing's, a turn's or a drag's,
  costs 0.1 to 1 s with the same WebGL calls (MECHANISMS §14). The swing is
  gated on the app's own work in its frames (under 33 ms), no page wait
  past 5 s, and coming to rest; it and the flywheel's coast on the app's
  own work at the let-go and at the keep (`let_go_ms`, `kept_ms` on the
  page), each under 100 ms (`--keep=MS`), and on the joints read again
  after it (`ready_ms`) under 250 ms (`--read=MS`). The crane's: 0.2 to 0.3,
  15 (the flywheel's 66) and 51 to 82 ms. Grab 15 (MECHANISMS §25): the
  flywheel's keep 30 to 34 ms, against m98's 91 to 152 run beside it, its
  gear's turned cover worked out a line of cells at a time. The page's wait
  at a let-go is SwiftShader drawing the swing's first frames, and grows
  with the box's load: with the browser held to three cores
  (`taskset -c`), m78 and m79 alike waited 8 s (MECHANISMS §14, letgo).
  `--trace=FILE`, `--trace-drag=FILE`, `--trace-view=FILE`
  write Chromium performance traces of the swing, the arm's drag and the view
  turning. In `preview_checks.sh`'s map as
  `grab`. Its waits over 250 ms come under load, on live's build as on new
  ones, mostly in the first drag (MECHANISMS §13): the balance mark's shaders
  are built before the press (`BalanceMark.warm`); what is left is the GPU
  process drawing in software, which a Chromium trace of the drag shows
  (`browser.startTracing` round the drag; long `FireAnimationFrame` tasks
  waiting in `GetBooleanv`).
- `snap onto a joint` (`src/assembly/joint_snap.gd`, `Builder._onto_a_joint`):
  as BrickLink Studio does it. With a part in hand that has a Technic or a
  bar end, aimed at a connector it fits, the ghost goes onto it: a pin into a
  pin hole (collar at the near mouth), an axle into an axle hole or a round
  one (through it, its tip at the far mouth), a beam's or a gear's hole onto
  a pin (against the collar) or an axle's tip (flush), a clip onto a bar
  where the pointer is along it (half-plate steps), a bar into a clip or
  a hollow stud, and a tyre round a rim (2026-10-17): a part's `tyre` end is
  a bore wider than a Technic hole's counterbore or a pin's collar (over 8
  LDU, `JointSnap.WIDE`), across its stud axis, that nothing
  of its cover comes inside, and a `rim` end a shaft that nothing reaches
  outside (`JointSnap._wraps`, the bores or shafts on one line at one size
  as one end); a tyre goes on a rim whose barrel is its hole's size, within
  1 LDU, the middles of their rounds together, either way round (`T`),
  turned about the rim by `R`, and a rim into a tyre the same way. A tyre
  drawn with no primitive, and so with no connector, has its hole as a bore
  (`occupancy.ring_bore`: a ring round a line along x or z through its
  middle), so it is joined to its rim (`Joints.rounds`) and turns with its
  wheel: unjoined, 8020-1's and 8808-1's steering stopped against their own
  tyres once their holes were open (`grab_probe -- --only=fourbar`,
  `--only=racks`). A wheel
  that comes with its tyre on has neither end, and goes on its pin or axle
  by its hub as a rim does. Aimed at the rim's middle. The connector aimed at is the one nearest the pointer's
  line, within 12 LDU, and not behind what the line met. `R` turns the part
  about the joint — a cross in a cross by quarters, anything round by 45°
  or the toolbar's turn step if finer, stopping too where it also joins
  another part (`swung onto a second joint`) — and `T` takes the next way onto it
  (in from the other face, the other way up, the next hole of a beam,
  the other end of a bar). Until either is pressed, the way with room that
  joins the most parts is found (a beam aimed at one of two pins goes on
  both). Whether it has room is `Builder.room_for`, check_design's own rule
  (`Assistant._joints_out`): nothing in its way but a part it is pinned to
  (`Joints.both_ways`), a frame it nests in, or something round it fits
  where the two meet inside the round — and, on a joint, not below the
  ground. The same rule now decides the ordinary ghost too. The status
  bar says what it is on ("Placing Technic Pin on the pin hole of Technic
  Brick 1 x 2 with Hole") and what R and T do there. A door, a shutter or a
  window's pane goes on its holder's hinge (door184, 2026-10-23: walk180's
  door stood beside its frame or on its studs): the halves are BrickNet's
  labels from the exact shapes (`JointSnap.hinges_of`; the catalogue's
  connectors have none, a door's pins being drawn as bumps), one half on
  the other of its subtype, laid frame on frame as `Attach.pose` lays them,
  hung shut over the holder's middle (`JointSnap._shut`), R swinging it
  open about the hinge. Aimed at the hinge's line within 12 LDU, or
  anywhere through the holder's box, its hinges nearest where the line
  enters first, the first one with room some way (`JointSnap.framed`,
  `Builder._has_room_on`: a shutter over 3853's middle goes on the hinge
  outside, not a pane's inside). A hinge's halves are let into each other's
  covers where their exact shapes are clear (`Builder._hinged_clear`). In a
  browser a shape that comes after its part was put down measures that
  part again (`Builder._on_exact_fetched`, `BrickGrid.remeasure`). Probe:
  `technic_hand_probe`; `door_probe` (seven doors, shutters and panes on
  their holders, shut where real sets have them, held, and swung by Grab);
  `placing_probe -- only=wheels` puts 8643-1's tyres
  on their rims where the file has them, and wheels with their tyres on a
  wheel pin and an axle; `-- only=doors` the doors and a shutter by the
  pointer, pictures in shots/placing/door_ghost_*.png. In a browser: `tools/web/technic_flow.mjs`, which
  aims each part at the connector where the page says it is
  (`brickworksState.joints`, with `on_joint` and `can_place`).
- `ball joints by hand` (`JointSnap` ball and socket ends, `Builder._balled_clear`,
  `JointSnap.ball_hung`, APP_UX9 balljoints, 2026-11-16): a ball takes a socket
  of its size (a towball or Joint-8, 8 LDU; a Technic ball, sub 100), at any
  turn. Ends come from the catalogue's ball and socket connectors, its 8 LDU
  bores of a ball's depth (a steering link's ring, its stem along the bore),
  and BrickNet's ball labels (`JointSnap.balls_of`: a towball socket drawn as
  a solid ring, 3730, 3183a), each with its stem's way (`JointSnap._stem`).
  Aimed at a ball, the socket goes on as held when it has room (as LDCad
  keeps the turn), lined up on the ball second (as Studio does); `T` steps
  between them and a link's other end, `R` turns it about the ball's own
  line. Of a ball and a hole on one line as near, the hand takes the ball
  (`JointSnap.aimed_at`: 32005's socket is on its axle hole's line). A socket meets its ball's part only
  inside the joint, by check_design's rule (`ExactCheck.at_joint`, 9.5 LDU of
  the centre), or by the covers where one has no exact shape
  (`Builder._balled_clear`, in `room_for` after the hinge's): 3730 tilts 40°
  on a towball and swings 60° across. The rotate handle stands on the ball's
  centre for a part on one (`Handles.pivot_is() == "ball"`); Pose lists a
  sub-assembly on a ball as three joints, its turns about x, y and z;
  `move_part` with `axis` turns a part about its ball (Bodies reads the exact
  halves); `pose_model` with nothing to pose, and the reply to a design or a
  placement, name each part on a ball and the `move_part` that turns it
  (`JointSnap.balls_said`); `move_part` with `picture: true` answers with the
  whole model pictured, what moved edged. A part attached on a ball with
  `align` end for end (`["-z", "+z"]`) turns half round about up, studs up
  (`Attach._arc`). A design's named assemblies tag its parts once, by where
  they stand as they are named; a posed or dragged part keeps its assembly
  (`Assistant._tag_assemblies`), so a ball swung by `pose_model` swings again;
  each swing's answer says how many plates the parts' middle went higher or
  lower. Probe: `balljoints_probe` (`--only=app` runs its handle, Pose and
  session parts in one app).
- `on by the joint it was picked up by` (`src/assembly/grip.gd`,
  `Builder.grip` / `carry_grip` / `_onto_by_grip` / `seat_carried`, APP_UX9
  grabseat, 2026-11-17): X over a part (`lift_brick` with the pointer's line)
  or a Select drag begun on one part alone (`lift_selection` with the press's
  line, `Carry._posed`) holds it by the joint nearest the pointer's line where
  it met the part (`Grip.picked`): a stud or a stud's hole facing the line, a
  pin, an axle, a hole, a bar, a clip, a ball or a socket at the face struck,
  within 10 LDU; a hollow stud is its stud and its clip, a Technic hole's mouth
  its pin hole and its stud's hole. Aimed at something that takes that joint,
  the part goes on by it alone: its ends through `_onto_a_joint`'s `only`,
  its studs and holes on the stud or hole nearest the line of the part
  pointed at (`_onto_studs_by`, `Grip.pose`: the two at one place, one way, as
  `Exact.meets` joins them), turned least from how it stood, red where it has
  no room. Where nothing there takes it, it goes on as from the bin. `R` turns
  it about the joint, `T` lets go of it. A part from the bin, a copy, a group
  and Connect seat as before (`held_part`'s setter clears the grip). Probe:
  `grabseat_probe` (`--only=PART,PART`, `--debug`; `--out=DIR` writes every
  case, `--bin-was=FILE` holds the bin's seats to a run on today's code).
- `a pose that holds its own weight` (`src/assembly/pose_hold.gd`,
  `Balance._hold_load` / `_pin_load`, `PoseHold.pose_words`, APP_UX9 posehold,
  2026-11-18): each friction joint Balance finds alone holding what is past it
  is weighed against what one of its kind was measured to hold
  (`data/joint_hold.json`, written and checked by `tools/joint_hold_table.py`):
  a Technic ball 2.85 N·cm about its centre, a friction pin 1.04 about its
  line. Past it, the joint droops: red, with the share it holds ("holds 74% of
  what hangs on it") in Check stability's message, Stress's list, a drag's
  status, Pose's hold lines and the pin's row, and `pose_model`'s answer;
  between what every one measured held and the median, "a loose joint of its
  kind may not". Small balls, click hinges (47455 click joints too), hinges,
  turntables and clips are named with what they carry, never given a number.
  Weighed at the pose as it stands, not over Check stability's sweep. A model
  with no friction joint is weighed as before. Probe: `posehold_probe`
  (`--only=table|built|sets|app`).
- `a joint locked` (`Motions.Lock`, `Motions.lock_split` / `lock_broken`,
  `Builder.refused_lock`, `Grab._lock_holds`, `Poser.lock_words`,
  `Simulation._lock_turned`, `PosePanel.set_lock`, APP_UX10 jointlock,
  2026-11-19): a joint locked by the Lock on its row in Build › Motions… (New
  motion lists every joint), or by `pose_model` `lock=true`, keeps its angle and
  its slide. A drag of either part, a drag on its joint, R / T, a handle,
  Simulate's driver, `move_part` and `pose_model` are each refused with the
  joint's name and how to unlock it; moving both its parts together is not.
  Saved as one `0 !BRICKWORKS LOCK PART … ON PART …` line (its two parts by
  number, colour and place), kept byte for byte unedited and through an edit
  elsewhere; a line it cannot read is named at the open and kept. One undo a
  lock or an unlock. The list's Joints locked has an Unlock each; `lock=false`
  with nothing locked is as if absent. A lock is of its two parts only: a copy
  is not locked; a lock in one copy of a sub-model says which copy and that
  the others still move. A joint locked keeps its row (it is listed as it
  would move unlocked, `GrabDrag.locks_off`), its slider still. `move_part
  to=` (`GrabChain.locked_why`) refuses with the lock's words, or names the
  joint it left. Building together carries locks in the room's `~motions`
  words (`Together._motion_words`, `_put_motions`, `Motions.find_lock_parts`):
  a lock or an unlock by either person holds for both. A save while a section
  is broken out writes the lock's and every motion joint's ref where it is
  built (`Motions.stands`, jlfix 2026-11-19; a motion's joint and a slide's
  AT were written at the broken-out place before); a turn of a locked part
  broken out is refused for what it stands on and names the lock
  (`GrabDrag._lock_on`). A LOCK line naming parts
  the model has not got is named at the open and kept byte for byte. A locked
  part swapped by Find and Replace, Use what I own or a rare colour's swap
  keeps its lock on the part that took its place, in the swap's one undo
  (`Builder._carry_locks`; the lock was dropped at the next save before).
  Probes: `jointlock_probe` (windowed; `-- together breakout replace
  motion_breakout chain copies dangling` runs the review's cases alone), `jointlock_time_probe`
  (headless, Orthanc: the lock's work each frame under 16 ms); in a session,
  `together_probe -- --api=… --only=lock`.
- `placed by its sockets` (`Builder._socket_phase`, `Builder._hangs_below`,
  2026-10-16): a part whose box is not its plate — a clip plate's clip, a
  bracket's arm, anything that hangs past or below where it stands — goes
  across the stud grid where its sockets say, not where its box's size says,
  and down onto its plate where that leaves room, not onto the bottom of what
  hangs below. 5762-1's two 4081b clip plates stood half a stud aside and 2
  to 10 LDU up, and could not be put where the set has them by hand.
  Plain parts, whose box and sockets agree, are placed as before, and only
  sockets on the half-stud grid count: a wedge plate's (51739) and 6157's are
  not, and taken at their word put those 2 to 16 LDU off their studs in the
  build flow's run. `placing_probe` (its parts section) aims both clips by the
  pointer and checks place and turn exactly. The tally of every upright part of
  the CAD task's three sets against where its file has it across the grid (99 of
  140 by the sockets' rule, 87 by the box alone, worse for none, on 12-11) is
  `placing_probe`'s too, at the end of its parts section (handbuild_probe's
  until 12-11, re-homed in reds20).
- `seated where it takes studs` (`Builder._takes_studs`,
  `Builder._on_struck_studs`, `Builder._studded_clear`, 2026-11-05): a part
  goes on studs by where it takes them, the receivers it draws
  (`Lbm.receivers_of`) or else the holes its exact shape has lowest
  (BrickNet's "hole"), not by the stud squares the catalogue guessed from its
  foot's edge, which put a crouching cat (6251) 11 LDU and a saddle (4491a) 6
  from where their sets have them, and laid none under a wolf (48812). Aimed
  at the top of a part, a ghost with none of those places on that part's
  studs goes onto them, wherever they stand, nearest the pointer and never
  higher than it was: a horse on a plate has its back's studs off the grid
  (4493's hooves are 5 LDU off their grid, 10509p02's 6), and a saddle went
  aside or 34 LDU up; a frog on a dish's one stud went 14 aside. A part on
  another's studs by BrickNet's labels has room where their exact shapes are
  clear (`room_for`, as check_design clears them): a saddle on a horse's back
  had none where every set has it. `moulded_in_sets_probe -- all` by hand,
  upright animals that take a stud from underneath put where their sets have
  them: 59 of 63 (7 before); the four left were the scorpion (30169), whose
  one receiver is a tube, and 10176-1's wolf, 4 LDU off its studs in the
  file (the probe's `ACROSS`). `animals_probe` (2026-11-06) is all 63 by
  hand, 63 of 63: a creature whose every stud square stands in the wall of
  an open tube it draws down to its underside takes its studs in the tube
  (`occupancy.on_receivers`, in the mesh build: the scorpion, the Friends
  foal, a spider; 53 parts' sockets moved, the rest already where the app
  moved them, `Lbm.on_receivers`), and a set whose file stands an animal off
  its studs (the wolf) counts the ghost on the studs it stands over. And every
  saddle and barding on its horse, written as a session writes it (an LDU
  low: a horse's back is an odd number of LDU up), is seated where its set
  has it, 27 of 27 to 0.05 LDU (9 before), refused for nothing the check
  does not refuse it for where its set has it: the seat takes the move that
  seats the most of a part's connectors, not the nearest, which was the
  sword's bar sliding in the saddle's clip (`Exact.seat_move`), a bar in its
  clip alone is no seat while a stud or hole stands short of its mate
  (`ExactCheck._meets_exactly`), and a seat may take a part as far into
  another as it was into anything (a barding into its rider's leg, an LDU, as
  it was into its horse). The seat leaves a part a bar holds where its set
  has it: no seat onto a part one that slides is seated in, and none where
  one that does not slide is seated already (`Exact._seating_most`); seating
  10267-1's candle (37762), its bar down a flower plate's hollow stud, lifted
  it 3 LDU into its flame and refused one of the 957 real sub-models, and the
  probe builds it. The seat pairs a bar and a clip anywhere the two overlap
  along their line, as BrickNet's `Exact.meets` does, not only within reach
  of the bar's middle (`Exact._move_to_meet`, techfix 2026-11-07): 30374
  stands in 3062b's hollow stud 36 LDU from its middle, and unpaired it was
  moved off the stud onto a clip pressed 2 LDU into its side, which
  `technic_hand_probe`'s "a clip on a bar" refuses by hand and by
  check_design. Run it from a checkout whose catalogue was built
  with on_receivers: on an older one the scorpion's three fail. The 140-part
  tally across the grid (99, worse for none) and 8643-1's bracket under its
  plate and 5762-1's clip plates on theirs are `placing_probe`'s.
- `rests by its own shape` (`Builder._sinks_by`, 2026-10-17): a part
  dropped onto what is under it rests where each box of its cover meets what
  is under that box's own columns (`BrickLattice.rise_onto`, as a copy in
  hand rests), not where its box's rectangle first meets something. A part
  that is not a box has room its box has not: 8643-1's two 2420 corner
  plates go round the arm of a wheel holder (6157) in their missing corners,
  and by their box they stood on the arm, a plate up, in the build flow and
  by hand. Only ever lower than by the box, never below what is under it,
  and the box's rest is kept only where a socket is seated at it and none
  at its cover's (`Builder._seated_by_sockets`, bigghost 2026-11-28): held
  by nothing at either, the box stood on what is under the room the part
  has not, and stood the part in the air, so it rests by its cover.
  corner_shop's inverted slope (3665a) aimed at a tile stood 52 LDU up on a
  minifig's arm under the far edge of its sloped underside, 14 LDU over the
  hand under it, and over a double slope's ridge 18 LDU off it, in Simple
  and in Full. 5762-1's 4488 on its wing stood so as well (kept on
  2026-10-17 as the file has it): its sockets are under its pin block, the
  block past the wing's straight edge, and its plate a plate over the wing,
  touching nothing; it rests by its plate on the wing's studs, the block
  hanging past the edge. Every plain part, one box across, rests as
  before. Probe: `placing_probe -- only=parts` (the two corner plates
  beside a 6157, as the set has them, aimed at their corner studs; the
  4488 on its wing as the set has them, on the wing and into nothing); `simplereview5_probe
  -- --headless-ok --case=ghosts` (the two inverted slopes' rays alone over
  corner_shop, Simple and Full; fails with the rule undone).
- `held below the ground` (`Builder._held_below_ground`, `place`,
  2026-10-17, never moving the model since 2026-10-24): a part the model
  holds below the ground (resting on a part of it with what hangs past it
  lower, on a joint, hung under it, on its side studs) has its ghost there,
  the floor's baseplate not in its way (`room_for(..., held)`,
  `_not_scenery`); put down, it goes there through the floor and nothing
  else moves, and the status line says how far below the floor it reaches
  (`Builder.below`). A model is built up from its first part on the ground,
  and 8643-1's front bracket hangs 4 LDU below that part, its wheels 3 and
  its tyres 8. Until walk239 the model rose to stand on such a part: a 24
  on an axle in a Technic brick on the baseplate lifted the brick off the
  baseplate's studs, and the gears could not be turned by hand. Never under
  the floor's own baseplate. Probes: `placing_probe -- only=parts` (a 2436a
  on the edge of the plate a model stands on: its ghost below the ground,
  put there with the plate unmoved, one undo back); `floor_gears_probe`
  (two 24s on axles in a Technic brick on the floor: nothing moves as they
  go down, they mesh, a press grabs the first on its axle and turning it
  turns the other; red with the rise put back).
- `on studs off the grid, by its own studs, against a side`
  (`Builder._on_studs_off_the_grid`, `_on_its_own_grid`, `_out_from_face`,
  2026-10-18): a part aimed at the top of a part sits on that part's studs
  where they stand off the stud grid (a jumper plate's middle stud, and
  every stud of a part on one: 5762-1's tail fin and the slope on it); a
  part whose box is not whole studs across takes its phase across that axis
  from its own top studs, and a part with no socket on the grid its box's
  middle where the box's count puts one (8643-1's flared cab roof, 50948);
  a part aimed at a side face goes against it by whole studs as a carried
  group does, at the plate the pointer is on, and not up onto what
  overhangs it (8841-1's 1 x 12 beam beside the 1 x 2 under the 1 x 4's
  end). Probe: `placing_probe -- only=wholeset` (the fin and its slope on
  three jumpers, the roof on the cab's two 1 x 4s, the beam beside the
  1 x 2; each fails with its rule taken out). A hole goes on an axle
  anywhere along it, a whole LDU at a time, where the pointer is along the
  shaft (`JointSnap.End.back`, `ways`): an axle and nothing else has the
  shaft behind each tip, and a wheel, a bush or a beam on it slides
  (8841-1's belt wheel halfway along its axle; probe: the same section).
  An axle in hand goes through a hole and stops flush with its far face
  wherever the hole is aimed at; aimed past that face, its tip goes on
  through to the pointer, a whole LDU at a time, as far as its shaft runs
  (`JointSnap._pushed`, the second way's slide, so `Builder._joint_asked`
  keys the pose on every way's): 8841-1's axle stands 1 LDU past its
  1 x 16 and took a typed rest. Probe: `placing_probe -- only=axle` (fails
  without `_pushed`: the tip stayed flush). A 1 x 1 round plate on its side
  on a light clip's ring seats flush, as 314 of the 325 such seats in the
  OMR's files are (the plane's four are 1 LDU proud, its author's own);
  probe: `placing_probe -- only=ring`.
  The build flow's side of it:
  `tests/test_cadtask.py` (a part on its side aimed at by its underside; a
  beam hung from its middle out).
- `what the ghost shows is where it goes` (`Main._true_point`, 2026-10-16):
  a click aims before it puts (a finger has no move before it), and in a
  browser the click was aimed somewhere else: Godot reads a move from the
  browser's pointermove, to the fraction of a CSS pixel, and a press or
  release from mousedown and mouseup, whose clientX Chrome cuts to the whole
  pixel. On the edge of a face, or against a side where the place steps by
  2 LDU, that put the part other than where its ghost stood: the plane's
  clip plates a stud forward and 2 LDU up, and 16 of 35 clicks stepped
  across a plate's edge. A press, a release, the system's pointer (a ghost
  re-aimed after a key, a fetched part, a closed box) and a part dropped
  from the bin within a CSS pixel of the last move are taken at that move's
  place (`Main._pointer`, `Main._pointed`). The page tells the ghost's whole
  pose and the pose of the last part put down
  (`brickworksState.ghost_pose`, `.put`), and where the app last saw the
  pointer and where the system says it is (`.pointer`). A ghost re-aimed with
  no event of its own (a part's shape arriving, a colour, a key) is aimed
  where the app last saw the pointer move or press, not at the system's
  pointer, unless that has moved since over a window of the app's own
  (`Main._pointer`): with a probe's events, a part whose shape arrived after
  the move onto the model had its ghost put back 260 pixels off. And a move
  the app never saw is followed from the system's pointer once the moves
  stop (`Main._follow_unseen_move`): in a browser the last move off a part's
  tile went to the tile's tooltip, and the ghost stood 500 LDU off behind the
  bin until the next move (not while a button is down or a menu or dialog is
  up; docs/CADTASK.md section 5). Probe: `placing_probe` (a
  part taken from its tile and moved onto the model in one move and two; each click
  sent as a browser sends one, the move fractional and the press cut down:
  35 clicks across the edge, then a clip plate, a bar in its clip, a hinge,
  slopes, a pin in a hole, and 8841-1's Technic plates; every put-down
  equal to its ghost to 0.01 LDU). In a browser: `tools/web/placing_flow.mjs`.
- `swung onto a second joint` (`Builder._closings`, 2026-10-16): a part on
  something round in something round (a hole on a pin, on an axle's tip) is
  turned about it to where another of its ends comes onto an end of a part
  down that takes it, as Studio turns a part to fit its connections: found
  for the person until R or T is pressed, a stop of R's on the way round,
  and where `T`'s next way onto the joint lands when it can. 8841-1's two
  4262s hang from an axle at 66.4 degrees with their lower holes on two
  pins, off the 24 turns and the whole LDU: aimed at a pin, each stands
  where the file has it to 0.001 LDU (one with one `T`). A round hole a pin's
  size through a plate's thickness that LDraw draws as a plain cylinder
  (4262's steering ends) is a pin hole, its mouth a collar's half out from a
  Technic hole's (`JointSnap.ends_of`, `COUNTERBORE`). Probe: `placing_probe
  -- only=balance`; in a browser, `placing_flow.mjs --only=balance` opens the
  set's file up to its plates and puts both through the interface.
- `type a number while moving` (`src/ui/typed_entry.gd`, `EditVerbs._begin_typing`,
  `Builder.pin_hand` / `typed_hand`, `Carry.pin` / `show_moved`, APP_UX B1):
  with a part or a copy in hand (its ghost aimed), or straight after `R` or `T`,
  a digit, `.` or `-` opens a field at the pointer. What is in hand stays where
  its ghost stood; the text is read whole after every key (`TypedEntry.parse`:
  `3x`, `-2z`, `2py`, `-14ly`, `5mm x`, `23.58r`, `30t`, `40/2+1lx`, `2x-1py`; a
  stud the unit, a number alone along `Builder.last_way`, or after `R`/`T` a turn
  or tilt taking their step's place) and shown in hand, red where `room_for` (a
  part) or the lattice (a group) refuses. `Enter` puts it down through `place()`,
  one undo; `Esc` leaves it as before typing. On the model, straight after `R`/`T`
  turned a selection, the turn is undone and the selection lifted where it stood
  to type its turn instead. The field reads only the keys' characters
  (`InputEventKey.unicode`, the keypad's codes), as a browser sends them. While it
  is open it takes every key, so a digit is not a view key then; with nothing in
  hand the digits are views as before. `R` or `T` stays "just pressed" until the
  pointer moves 6 px from where it was pressed (`EditVerbs._input`): a number
  after aiming again moves the part as `R` left it. The field opens under the
  ghost's screen box (`TypedEntry.clear_of`), not on it. Probe: `typed_moves_probe`
  (headers its command; sections reading, clones, wall, typed, sets; `only=` takes
  several, comma-separated). In a browser: `tools/web/typed_flow.mjs` against a
  local export (`tools/export.sh web`, then `tools/web/serve.py build/web PORT
  --parts assets/generated/parts --delay 0`): Q, "3x", Enter, Ctrl-Z, "-1py", Esc,
  read through `window.brickworksState` and `brickworksWords`.
- `typed moves probe` (`src/dev/typed_moves_probe.gd`): windowed 1400x900, about
  four minutes. `sets` opens each set's file for the truth, puts the parts before
  the one typed (found by its line among the file's parts: the runs typed their
  places in a model lifted on the floor), takes it into hand, aims, turns it with
  `R`/`T` to the nearest quarter only if the ghost is not turned as it goes,
  aims again and types the difference; its rows go to `shots/typed/sets.json`
  with the actions counted (point, click, key, a typed number one; characters
  beside). Each section starts on an empty floor.
- `connect by a point` (`src/ui/connect_tool.gd`, `EditVerbs.start_connect`,
  `Builder.connect_end` / `hold_still` / `follow_by`, APP_UX B2): with a part in hand,
  `N` (or the toolbar's Connect, Build's tool row) holds it still where its ghost
  stood (where the view looks if it stood nowhere) and draws its ends
  (`JointSnap.ends_for`: pins, axles, pin and axle holes, bars, clips, tyres,
  rims, hinge halves) as blue rings (holes, clips) and dots (pins, axles, bars)
  on a 2D layer over the view (`ConnectPoints`); the one under the pointer
  lights amber. A click on one makes it the only end the hand goes
  on by (`_onto_a_joint` takes `[connect_end]`), so a 1 x 16 on a pin has two
  ways, not thirty, and of ways joining as many parts `_best_on_joint` takes the
  one above the floor and then the one turned least from how it stood
  (`_turned_from_picked`); a pin or an axle picked goes in from the face
  pointed at while it has room there, not on through to a beam behind for one
  join more (`_best_on_joint` stops after the first way); the click on a point and its release are eaten
  (`ConnectTool._unhandled_input`), and `place()` refuses while points are
  offered. `R` turns about the joint, `T` the other way on, `N` again picks
  another point, `Esc` back to placing. A part in hand on a joint says N on
  the status line ("N picks which of its points goes on (Connect)", `EditVerbs.hint`
  "place"): nothing named Connect where it is needed (ux16's walk 3, an axle
  over a beam, `ux16_desktop_probe --only=p21`). With nothing in hand the tool waits for
  a part: a click takes it off the model into hand where it stands
  (`lift_brick`), and its putting down folds with that into one undo
  (`fold_since`, "connected …"); `Esc` or Undo puts it back. Studs go by the
  stud grid as before (a part with no ends is said so). In a browser the stage
  and the points on the page are `window.brickworksState.connect`.
- `handles on the selection` (`src/ui/handles.gd`, `Builder.drag_begin` /
  `drag_fits` / `drag_room` / `drag_end` / `hung_from`, APP_UX B3): with the Rotate tool, rings
  on the selection; with Move, arrows. They are on the first selected part's own
  axes, the model's or the view's: the tag beside them ("Part axes") says which,
  and a click on it goes to the next (`Handles.frame`). They stand where the
  selection hangs from: the round joint `_joint_of` finds (60 parts or fewer),
  else the stud R turns about (`Carry.pivot_of`), else the middle of a part off
  the grid; Alt-click on the model picks another point (a pin, hole or bar of the
  part there if one is within a few pixels), Alt-click on nothing goes back
  (`EditVerbs.pick_at` → `Handles.pick_pivot`). Rings are 64 to 120 px round the
  selection on the screen. A ring's drag snaps to 90° inside 0.6 of its radius,
  the toolbar's turn step on it, 5° past 1.3 and 1° past 2.0 (`Handles.ZONES`,
  guide circles drawn while dragging); an arrow's to the snap, or 2 LDU further
  than a radius from its line. While the button is held the model does not
  change: the selection is drawn moved (`BrickWorld.set_drawn`), out of the
  lattice (`drag_begin`), each snapped stop and the way to it weighed by
  `room_for` (5° or 4 LDU apart, 3 ms a frame and one part over at most:
  `drag_room` goes on part by part in the frames after, and a part with nothing
  near it is cleared without its cover worked out, `_clear_round`; 92 parts of
  4883-1 turned 90° take about 45 frames of 20 ms, not one of 1.4 s; let go, the
  rest of the way is weighed then; a selection over 300 parts is weighed once
  when let go), and it stops at the last with room, the part in
  the way lit (`EditVerbs._flash`). Let go, one step to undo (`drag_end`, "turned
  1 part +23.58° about its own x"). A digit while dragging, or straight after
  (until the pointer moves 6 px or another key), opens the typed field for the
  handle (`TypedEntry`, routed by `Handles.wants_typing` / `is_typing`): degrees
  for a ring, a length along an arrow (`3`, `2p`, `x 1`); after a drag it takes
  the drag's place in one undo, and Esc puts the drag back as it was let go. Esc
  or a right click while dragging puts it back; the release that follows is eaten,
  or Move would pick the part up. A press and release on a handle with no move is
  the tool's click. Drawn again only when what it shows changed (IdleDraw).
  Probe: `handles_probe`.
  Panes, a free turn and angles (APP_UX2 7, `Handles.screen_extras`): Move draws
  three panes between the arrows (0.28 to 0.68 of an arrow's reach on each of
  two axes, coloured as the axis they are square to, left out nearer edge on
  than a quarter of their face), each sliding the selection on its two axes at
  once, snapped on each (`_on_pane`, `_sweep_on`: grid stops on the straight
  way, weighed 4 LDU at a time, stopped at the last with room); "x +3 studs, z
  -2 studs" in the tag and the history; a number typed names the axes, the
  handles' own ("2x -1z"). Rotate draws a fourth ring at 1.25 of the radius
  about the view's own axis (`VIEW_AXIS`, the view it is drawn in), its stops
  measured in its own radius; inside the rings a press is the trackball
  (`kind "ball"`): a drag rolls it about the line square to the pointer's way
  in the view's plane, a quarter turn a radius, free, weighed 5° at a time, one
  undo, no number; a press and release there is still the tool's click. A ring
  or arrow under the pointer wins over a pane, any of them over the trackball.
  Probe: `handles2_probe`.
- `handles2 probe` (`src/dev/handles2_probe.gd`): windowed, about two minutes,
  `PROBE_SIZE=1280x720` for the small window. `panes`: a 2 x 4 turned 30° slid
  3 studs along its own x and 2 back along its z by its x-z pane (click, drag:
  2 actions, one undo), the model's x-z pane, `2x -1z` typed mid-drag, a
  slanted drag into a 2 x 4 stopped short and the one in the way lit. `outer`:
  the outer ring dragged 32° turns it 30° about the view's axis (2 actions),
  `12.5` straight after. `ball`: half the radius to the right rolls it 45°
  about the view's up; a click inside the rings still turns it the turn step.
  `angle`: Measure from a 3701's middle hole to one turned 23° and tipped 31°
  says the angle to 0.1° and the distance between the hole middles; from a
  point on its top, no angle. `second`: View, Split from the top, the x-z pane
  dragged in the second view. Pictures in `shots/handles2/WxH/`.
- `carryrest probe` (`src/dev/carryrest_probe.gd`): windowed 1400x900, about two
  minutes, `PROBE_SIZE=1280x720` too; `carryrest_phone_probe` (390x844) and
  `carryrest_tablet_probe` (1024x768) drive the same by finger (cases 1 only).
  Through the sign-in screen with a throwaway account; `--no-gate` without one
  (Supabase down). A 2 x 4 on a 2 x 4, a 2 x 2 brick, a 2 x 2 plate and a 1 x 1
  stacked on it, a 2 x 4 plate across its other half to a black brick beside
  with a 1 x 1 on the plate: dragged onto the ground, the three come 0.00 LDU
  from where they were on it and the five others stay; one undo, one redo.
  Shift from the start; Shift pressed and let go of half way (4, 1, 4 in
  hand, still one undo); Escape half way (the brick alone selected again); then 10179's every third part asked
  what rests on it (95% in 5 ms, the slowest in 100). Pictures in
  `shots/carryrest/` or `CARRYREST_OUT`.
- `perfdrag probe` (`src/dev/perfdrag_probe.gd`): headless, 10 to 25 minutes.
  Thirty drags of parts already on 10218-1, 10297-1, 7641-1 and 75969-1, each
  pressed as Main's handler presses (its sub-assembly carried), moved 60
  times over the model and let go where it last stood clear, the model
  hashed, undone and hashed again. Each move timed as the main thread's own;
  bars on 10218-1 and 10297-1: under 8 ms at p95, none over 16 ms. `PERFDRAG`
  lines give each drag's trace and model hash: the same in two builds is
  the same drags landing the same. `--cross` aims each move again as before
  perfdrag (`rise_onto`, `stud_feet_lift`, a room test of every box) and
  fails on any that differs; `--sets=`, `--moves=`, `--perfdrag-out=FILE`.
- `handles probe` (`src/dev/handles_probe.gd`): windowed, about three minutes,
  `PROBE_SIZE=1280x720` for the small window. `rings`: a 2 x 4 turned 20° and
  tipped 10° turned about each of its own axes by 23.58, -41.2 and 67.5° (click,
  drag, number: 3 actions each, one undo each), and a 1 x 16 on an axle through a
  3701 turned 30° and tilted 25°, its rings on the joint, turned 23.58° about the
  axle, its hole still on it. `arrows`: each of its own axes, on the snap; `3`
  typed mid-drag; Esc mid-drag. `axes`: the tag's three, then each ring and arrow
  of the model's and the view's axes. `pivot`: Alt-click on its end, a turn about
  it, Alt-click on nothing. `snaps`: the view's z ring swept at 0.4, 1.0, 1.65 and
  2.4 of its radius (90, 15, 5 and 1° stops). `typed`: `30` after a drag, then
  `12` and Esc. `stopped`: a 1 x 4 turned into a 1 x 1, a 2 x 4 slid into another,
  each stopped and the one in the way lit. Pictures in `shots/handles/WxH/`.
  `cadtask_frames` times the rings drawn on 100 parts while the view turns
  (`handles`) and one dragged round (`handle_drag`).
- `measure and handles by finger` (`src/ui/measure.gd`, `src/ui/handles.gd`,
  APP_UX8 #10 fingertools): on a phone or a tablet (`Phone.on`) a finger is
  told from the mouse by the click the engine raises from it
  (`InputEvent.DEVICE_ID_EMULATION`). Measure: a tap puts its point on the stud
  top or the connector middle nearest it within half a fingertip (22 points,
  `Measure._finger_point`: the parts under the fingertip, their spots in sight),
  read as a click there reads; nothing near, as a click; slop 10 points; while
  the ruler is out a finger held down takes no part off and opens no part's
  actions (`Measure.takes` takes the touch first); its words say tap, not Esc
  (new de/fr/es entries). Handles: every target 44 points or more across
  (arrows and rings 23 points each side, rings 120 to 140 points round fitted to
  the view, the outer ring 46 points out, panes 0.25 to 0.75 of an arrow's
  reach, nearest wins and a pane's face counts as on it, a ring's far half
  only where no near half is within reach, a pane thinner than half a
  fingertip left out, the tag 48 points each way); the finger that
  presses a handle is the handles' till it lifts (`Handles._finger_input`: the
  view does not turn under it, a rest on it before the drag opens nothing);
  a second finger down puts the drag back and the view takes both; slop 10
  points. The mouse's sizes and behaviour on the desktop are as before. Probe:
  `fingertools_probe`.
- `fingertools probe` (`src/dev/fingertools_probe.gd`): windowed, 390 x 844
  laid out for a phone at a browser's scale, through the sign-in screen with a
  throwaway account (.env), about three minutes. `measure`: two top studs of
  the car, the view framed on them, measured by the mouse at each stud's top,
  then by two taps on them and 8 points off in 8 ways, each reading within 0.1
  LDU of the mouse's; two slow taps (0.65 s) keep the ruler out and select and
  open nothing. `drag`: a 2 x 4's x arrow dragged 3 studs by the mouse, undone,
  then by a finger rested on it 0.65 s first: the same 60 LDU, the view as it
  was, the Move tool and the selection kept, no sheet, one undo; a second
  finger mid-drag puts it back. `targets`: every Move and Rotate handle's
  widest circle where a press takes it (sampled every point), 44 or more,
  printed as a table; a tap on the tag cycles the axes. `dialogs`: 17 of the
  app's opened and closed from their commands (none a platform file dialog)
  and made ones freed while open, a list filled twice in a frame, one popped
  and freed at once: 0 errors naming touch_sizing. Pictures in `--shots=DIR`.
- `more's first rows and adding to a selection by finger` (`src/ui/phone_shell.gd`,
  `src/ui/edit_verbs.gd`, `src/ui/steps_bar.gd`, `src/ui/phone.gd`, `src/main.gd`,
  smalls2, against docs/app_ux8/phonewalk.md's counts): on a phone or a tablet
  (`Phone.on`) only. More opens on its first rows, two to a line
  (`PhoneShell.QUICK`, `phone_quick_<command>` in `controls_by_name`), each
  in its menu too: two taps where the walk counted 4 to 11. Settings and
  Account stand in More's head beside Done (`_head_more`,
  `Sheet.head_button`, `phone_sheet_more_settings` and
  `phone_sheet_more_account`, railfit): Settings was the last row of Tools,
  below a 1024 x 768 tablet's fold behind 13 tiles and five menus. Account
  (who is signed in, and Sign out) gives way where the head has no room
  (`Sheet.fit_head`, measured, never shown to try) and stays in Help; a
  bare Sign out beside Done was not put there, one tap from signing out by
  mistake. On a phone the head grows by the grip's room, so the grip lies
  on no button; the title is whole or not drawn, never a cut word ("Meh",
  "Mor"). `railfit_tablet_probe` (1024 x 768, 768 x 1024, 1280 x 800) and
  `railfit_probe` (844 x 390, 390 x 844) at 100% and 150% in en and de:
  Settings on the screen with no scroll, pressed it opens Settings. The dock
  has no Select (phone.png, phonefix): a hold's sheet's Select more
  (`row_select_more`) turns `EditVerbs.adding` on (the hint says "tap parts
  to add or take out · tap nothing when done"): each tap adds a part or takes
  it out, a tap on nothing keeps them and ends it, as another tool does; the
  dock's Delete puts back what is in hand (`PhoneShell._chose`). The
  timeline: its Booklet row shown on a model as it first opens
  (`StepsBar.start` sets the order's rows every time); its buttons a
  fingertip (`TouchSizing.size_panel`), on a phone held upright its rows of
  choices one line sliding sideways (`StepsBar._line`) with Lay out the
  page… first; the room the phone's bars take set again each time they are
  laid out at another scale (`Main._phone_bars_room`, `PhoneShell.laid_out`),
  so the timeline ends above the row of tools. Every English line drawn says
  tap, hold and double-tap for click, right-click and double-click, with
  their endings (`Phone.finger_words`, a translation, `speak_to_a_finger`);
  a name with Click in it is kept. A check that holds a browser's scale sets
  `PhoneShell.holds_scale`, never stops the shell. Probe: `smalls2_probe`;
  the walk: `tools/web/phonewalk_flow.mjs --only=render,cut,stability,simulate_play,page_open,paint`.
- `smalls2 probe` (`src/dev/smalls2_probe.gd`): windowed, 390 x 844 laid out
  for a phone at a browser's scale, no sign-in, about two minutes; each act's
  taps counted as phonewalk_flow.mjs counts them. `more`: the quick rows
  shown, each 44 points or more, Cut away and Check stability each in two
  taps. `timeline`: from its row in two taps, the Booklet row shown at once,
  the timeline above the row of tools, Lay out the page… on the screen, 44
  points each way, a tap opening the page editor (else what took the press
  printed). `select`: three of the car's parts selected by a tap, Select and
  two taps, painted in at most 8, one taken out, a tap on nothing keeping
  them, Select ending it. `line`: "opened Car" not left over Motions.
  `words`: Simulate's and Measure's lines drawn without click, names kept, no
  visible label saying click with Simulate open. `--only=` any of those.
- `phonewalk probe` (`src/dev/phonewalk_probe.gd`, phonewalk 2026-12-04):
  windowed (940 x 940 by its header), laid out as railfit's is, at 390 x 844
  (100% and 130%), 430 x 932 and 844 x 390 (100% and 130%). FAIL where, in
  Simple, the header's Menu has no Settings… (a phone has no menu bar, and
  Simple no More: `Shell.app_rows`), Settings… opens no Settings, or a brick
  taken from the tray is not in hand after Settings is shut; where, in Full,
  the new model (its 32 x 32 plate) fitted fills under 80% of the room the
  bars leave, across or down (`CadCamera.fits_by_corners`, on for the phone's
  view: a framing with no margin of its own fits the corners; ball-framed it
  was 37% across at 390); or where Simple's Bricks row lacks the 2 x 4 or
  2 x 2 on the screen (`SimpleLayer.GROUPS` most built with first, so a row
  cut short at 130% or on its side keeps them). `MEASURE|size|full_fit_fill|`
  lines; pictures of each in `--pictures=DIR`.
- `phonewalk2 probe` (`src/dev/phonewalk2_probe.gd`, phonewalk2 2026-12-04):
  windowed (940 x 940 by its header), laid out as phonewalk's is, at the same
  five sizes. FAIL where Save's name, asked on an unnamed model and typed in
  with the keyboard up as a browser tells it (336 CSS px upright, 209 on its
  side, kept in points: CSS px over Settings, Interface size), has its field,
  Save, Cancel or its top off the screen or under the keyboard; where the
  field no longer takes a letter with the keyboard up; where its title and
  question are not back once the keyboard goes (`TouchSizing._bare`: a
  dialog with a Cancel gives up its title bar only while typed in with no
  room for it, and its words too if still short, as at 130% on its side,
  its one question then the empty field's hint until they are back);
  or where, in Simple, a notice's line stays up under More's sheet, or is
  not back once the sheet is shut. `MEASURE|size|save_top|` lines;
  pictures in `--pictures=DIR`. `PROBE_TIMEOUT=1500`.
- `railfit probe` (`src/dev/railfit_probe.gd`, railfit): windowed, laid out
  as a browser of each size lays the studio out (the window sized inside
  Xvfb's larger screen, the browser's scale set, Interface size and the
  language chosen as Settings chooses them); about ten minutes, in the
  suite. A phone (940 x 940 by its header): 844 x 390, 667 x 375 and
  932 x 430 at 100, 115, 130 and 150% in en, de, fr and es, FAIL on a rail
  button off the window or under the header, over another, under 44 points
  either way, its picture under the app's own 24 points in that window
  (whole units: 23.3 at 932 x 430) or under 23, its word cut or without
  its room beside or under the picture, Colour's swatch reaching its word,
  or some words shown and some not; a line per case with the columns, the
  mode (over, beside, alone), the pictures' points, the rail's and the
  model's width. Then More at 844 x 390 and 390 x 844 (100% and 150%, en
  and de). `railfit_tablet_probe` (1280 x 1024 by its header, the same
  script with `--tablet`): More at 1024 x 768, 768 x 1024 and 1280 x 800;
  then Colour, Open recent and a part's sheet at 1024 x 768, each printing
  which rows stand below its foot. More's checks: wholly on the screen,
  Settings in its head on the screen with no scroll and a fingertip, its
  word whole, pressed it opens Settings and More goes; Account beside it
  where it fits; More's title whole or not drawn. A picture of each in
  `--pictures=DIR`.
- `sizes probe` (`src/dev/sizes_probe.gd`, phonesizes): windowed, at
  PROBE_SIZE laid out as a phone's browser lays it out from its first frame
  (Main.scaled_as_web), or a tablet's past 600 points; about eight minutes.
  Opens each studio screen in turn (the sheets, More and File, a part's
  menu, every command More's rows run, Simple and its sheets) and counts
  with Main's own audit: targets under 44 points, controls off the screen,
  text under 12 points, words cut, the share of the model in sight and
  tools out of a thumb's reach; each screen's own panels put away before
  the next. `--shots=DIR` a picture of each, `--json=FILE` the counts,
  `--only=name,...`, `--bar` fails on any count. Run at each of 360x780,
  390x844, 430x932, 507x1080, 844x390, 820x1180 and 1180x820 for the phone
  round's table (bench/results/phonesizes-2026-11-30/FINDINGS.txt). The
  desktop's file dialog Mosaic and Brickify open is put away, the web opening
  the browser's picker instead. A field's hint or text wider than the field
  is counted cut. `--turn=AxB,CxD` (phonesizes2; PROBE_SIZE the larger
  square, e.g. 844x844, so the window can be either) lays the window out at
  AxB, opens Parts, Share, Comments and the minifigure maker in turn (or
  `--only=`'s), types in each one's first field, scrolls the parts list,
  then turns the window to CxD and back with each open: a reading and a
  picture at each (`<screen>@<WxH>`, `_back` the last), FAIL on a target
  off the screen or under 44 points after a turn, on typed words lost, or
  on the parts list showing another part than before the turn.
- `a phone's chrome gives the model the screen` (`src/main.gd`'s
  `_make_chips`/`_lay_chips`/`chips_state`, `src/ui/challenge_line.gd`'s
  `lines`/`set_lines`, `Phone.fold_words`, `src/ui/phone_shell.gd`'s QUICK,
  `_show_recent` and `_show_all`; docs/APP_UX12.md unit 2, phonechrome): on
  touch only (`_phone` set; the desktop's strip is pre261's). The notices
  over the model (the first visit's Show the assistant, the challenge's
  line) are chips in one row, each said whole on one line, else two
  (`fold_words`: the narrowest even break, a "·" kept at a line's end), else
  one "N notices" chip (`notices_count`) that opens them one under another,
  each on as few lines as fit, up to three (`_fit_chip`); never "…" but for
  a challenge's name of one word longer than the room (`ChallengeLine.
  _cut_name`: the name cut, the days left and rules kept said whole); the
  strip 48 points or less: 1.5 points above and below a chip, set on the
  strip's own copy of its FrameNotices box (`BwTheme.own_room`, which
  PhoneShell's side room shares), never the theme's. The row's room is the strip's own width
  (`_chips_room`), which the row never widens (`ChipsRoom`): beside a
  tablet's model tree or properties drawer the strip is the narrower
  column's (challenge768). More is a grid of tiles (bd58e69a0): Find a
  command (`phone_quick_palette`) among its first four, opening the
  desktop's box; Open's tile (`phone_tile_open`) a sheet whose Open recent
  row (`phone_row_recent`) is a sheet of the saves newest first
  (`phone_row_recent_N`, `Shell._open_recent`). While parts are
  hidden, "Show everything · N hidden" (`phone_show_all`) sits over the
  model's top left across from Fit; a tap shows every part and puts away an
  open sheet. Words in de/fr/es ("%d notices", "%d hidden"). Probe:
  `phonechrome_probe` at 390x664, 820x1180 (`--tablet`) and 1280x800
  (`--desktop`, pictures only, beside pre261's).
- `phonechrome probe` (`src/dev/phonechrome_probe.gd`): windowed, 390x664 by
  its header, by finger (touch events), no sign-in, a fake api/people.js for
  the challenge, about three minutes. `notices`: strip points, no "…", every
  chip whole in the window, the count opening and folding them. `find`:
  More, Find a command, the "hide" row: three taps, the part hidden.
  `show_all`: the chip over the model, a fingertip; with More up a tap shows
  every part and puts More away. `recent`: a save opened from More, Open,
  Open recent in four taps. `house` (phone): 346-2's house tapped (149 parts, out of the
  steps), a hold offers Edit inside. `walls` (`--tablet`): four 2 x 4s down
  in Simple by tile and taps, or why not said. Every step: no control under
  44 points. `--only=` any of those; `--pictures=DIR`.
- `challengefit probe` (`src/dev/challengefit_probe.gd`, challenge768):
  windowed, 768x1024 by its header with `--tablet`, by finger, a fake
  api/people.js, about five minutes. Beside nothing, the Parts panel, the
  model tree's and the properties' drawer and the assistant (a phone: none
  and Parts; `--desktop`: none and the model tree), in en/de/fr/es, the line
  said four ways ("Microscale · last day", a month with two rules, an
  80-character title, one unbreakable word in en/de): every control of every
  chip in the window and in `Main._model_rect`, 44 points, a finger at its
  middle and corners hit-testing onto it, no "…" but the unbreakable name's.
  Then its rules opened and folded by taps on its words, every control of
  them in the room, and its × hiding it. Run it at 768x1024 and 820x1180
  (`--tablet`), 390x844 and 1280x800 (`--desktop`); `--langs=en,de`,
  `--pictures=DIR`.
- `seatswap probe` (`src/dev/seatswap_probe.gd`): headless, about five
  minutes (smalls10). A part seated in a joint, swapped by replace_parts for
  a part of its shape, is laid: 2780 for 4459 in a beam's hole, 3815 for
  3815b under the legs, and real sets' axle pin, ball joint, hinge plate, two
  clips back to back and bar in a clip; each in one undo step,
  the undo saving the bytes saved before (less the MCP's MADE line). 3701 for
  3894 against a wall still has no room; the hand's Replace lays the pin
  alone. Each case prints what the old part meets where it stands and what
  the new one would (`Builder.has_room_swapped`: no collision, or joined as
  a part of its box laid where it stands, by `room_for`'s joint rule). A
  part of another box with no room where Replace moves it to sit its own way
  is laid where the old part stood when it makes every joint the old one
  made there and meets nothing else (`Builder.swap_place`, `_keeps_joints`;
  smalls12): 4991-1's 32209 for 59426 in the holes the old axle was in, and
  6690-1's 3404 for 3404b on its base. The hand's Replace of 600 parts on a worker lays what it does on the main
  thread, byte for byte.
- `swapfind probe` (`src/dev/swapfind_probe.gd`): headless, about four
  minutes; `SWAPFIND_CASES=car,mcp` for some. The car
  (`src/dev/fixtures/swapfind_car.mpd`, the app's own settled save: each side
  a Side, the left one placed by a mirror, a Sill in each; each axle an
  Axle of two Wheels) opens and saves to the byte, so every undo is held to
  the save before, to the byte. `car`: its every Black 3023, the model's and
  its sub-models', made Dark Bluish Grey from the bar in one undo step, the
  bar's list and copies note read, the save's 3 colour lines changed and
  each sub-model written once, opened again as shown, a redo the save after.
  `mcp`: `replace_parts` in one call the bar's file. `two_colours`, `mirror`
  (a 3822 door and the mirrored side's 3821, both ways round: the same
  file), `three_deep` (a cap in a post placed 3 times), `wheels` (4 copies 2
  deep), `printed` (3068bdx0 where the 3068b stood), `footprint` (3623 and
  3794b said before, those with no room left, a mirrored copy with them),
  `crlf` (CRLF and a tab kept through the replace and its undo), `live`
  (LIVE_SAVED: the car as live's build saved it, replaced here; LIVE_OURS
  writes ours; LIVE_READ: live's save of ours, opened here as shown; it
  skips without them), `together` (a Build together room's sent parts and
  its own undo), `words` (de, fr, es), `room_selection` (one copy selected,
  its twin crowded, then locked: nothing changes, said), `big_room` (10179's
  every 3023 a 3069b: each counted once, nothing laid through another part,
  the step said by what changed, the undo to the byte), `key` (the bar's
  key pressed as an input event under each preset, nothing and a part
  selected: the bar up, nothing hidden, the selection kept; Edit's row and
  the keys sheet name LDCad's Ctrl-Shift-F; Shift-H, Ctrl-H, Alt-H and
  LDCad's H and Ctrl-Shift-H still do theirs). Every case opens the bar by
  its key, not the menu. `swreview_probe`
  (`SWREVIEW_CASES=room_copies,big`) holds the review's attacks: a copy with
  no room, a sub-model in two parents, colour 16 and 24, direct colours, a
  locked twin, what a typed part resolves to, a session's wrong shapes.
  `swapfind_phone_probe` also scrolls a 37-row list by finger at 390 x 844
  and taps its last row. For the live round trip, a worktree
  at the live sha opens and saves a file with a one-off script
  (`godot --headless --script` that opens through `ModelBar.open_text_with_progress`
  and writes `ModelStore.to_text(title, true)`).
- `mirrorwarm probe` (`src/dev/mirrorwarm_probe.gd`): headless. Orthanc
  with liftsame's copies; a paint in the nested copy and in the copy round
  it, a part of the twin locked, the copy lifted whole and but one part:
  each ask cold (Mirror forgotten) under 50 ms of its own (ProbeTime: the
  clock less the CPU wait, 3x past the box's cores) and weighing no shape,
  its words as pre261's; a move timed and printed (a moved copy may still
  be tried mirrored); 24 frames of paint, lock, pick and lift, none over 33
  ms of its own; every pair of copies, painted and one short, and wings laid by hand
  on their mirror image, answered by `best_match` and `exact_match` as
  pre261's (`src/dev/lift_same_old.gd`); prints each guard shape's first
  look ("MIRRORWARM first looks").
- `followfix probe` (`src/dev/followfix_probe.gd`): headless, about three
  minutes; `FOLLOWFIX_CASES=paint,mcp_move,mirror` for some. Sill (a 2 x 4,
  a black 1 x 2 plate and a yellow 1 x 1 on it) placed twice; each edit made
  in the first copy as a person makes it (`paint`, `replace` with the part
  in hand, `drag`, `rotate`, `delete`, `paste` into the copy) and as a
  session does (`mcp_paint`, `mcp_swap`, `mcp_move`, `mcp_turn`,
  `mcp_delete`), each with its twin `free` (followed, one step, one undo the
  file to the byte, the redo as made), `locked` in the second copy (the
  file to the byte, no history step, the lock kept, "Locked in one copy of
  Sill" on the bar or in the answer) or with a blue 1 x 1 in its `room`
  ("No room in Sill (copy 2)"); nothing through a part before or after.
  Then `mirror`, `nested` (Sill inside Win, placed 3 times), `own_definition`
  (Sill2, alike but its own: a lock there refuses nothing), `together`
  (`Together.check_alone`: a refused paint and a refused Delete-mode click
  send nothing, an allowed paint both copies' parts), `undo_redo` (an undo
  after a refusal takes back the step before; the redo outlives a refusal),
  `reopen` (saved, opened, one Sill, nothing through, saved again the same),
  `met` (a 1 x 2 brick outside the far copy through its yellow: dragged so
  the twin shares no more cells with it, made in both; deeper, refused),
  `real` (10179's #1028, #1030, #1076 and 10030's #446 nudged a plate by the
  handles, each made with its twin in every copy, one undo the file back;
  each from the set as it opens, so about eight minutes in all), `unchanged`
  (a refused paint, pointer lift and paste leave `ModelStore._dirty_at` where
  it was; the lift's drag does not begin).
- `swapfind phone probe` (`src/dev/swapfind_phone_probe.gd`): windowed, 390 x
  844 laid out for a phone at a browser's scale, no sign-in, about a
  minute. More, Edit, Find and replace… in 3 taps; the bar inside the
  screen and every button and field in it 44 points or more, its rows too
  once filled; 3023 typed, Black and Dark Bluish Grey picked from the lists
  a tap opens, Replace tapped: all 4 changed in one undo step; Close tapped;
  the undo the file opened, to the byte.
- `rare lots swapped for common ones` (`src/collection/rare_swap.gd`, the
  parts list's row in `src/ui/inventory_panel.gd`; APP_UX9 #12 rareswap,
  defaults by rsfix): P, the parts list. Over its rows a row says how many
  lots come in their colour in 3 sets or fewer (`PartLibrary.sets_in_colour`,
  Rebrickable's set inventories, `RARE_IN`), "so few sellers have them";
  each such row is tagged "rare: in 2 sets". A sticker, a custom part, a
  piece LDraw draws a bigger part with and a part in no set in any colour
  are left out; on the web, counts still on their way say "Counting the
  sets each part comes in…" and the row fills when `colour_sets_came`
  fires. Pressed (not in a shared model's viewer), the rows give way to
  each rare lot with its swap in 20 sets or more (`RareSwap.COMMON_IN`),
  every count an offer reads asked for and waited on first (up to
  `RareSwap.WAIT_MS`, and offered again as a file comes in): the same
  colour in an equal part first (a print's own plain part, still made in
  its colour even in fewer, then another mould of its number by
  `PartLibrary.moulds_of`, still made first, that sits where the old one
  stood with every connection point of it, `RareSwap.fits`, "holding all
  its connections and 1 more"), else the nearest colour by CIEDE2000 of the
  same see-through (clear or clouded) and the same finish exactly, never
  conductive plastic or an ink (`RareSwap.keeps_finish`, osfix: Milky White
  is not Trans-Clear, Neon Yellow not Bright Light Yellow, metallic not
  pearl; ownswap's rule too), one colour for a
  source colour's lots where their parts allow (red_fox's Orange all White),
  a close one (ΔE `CLOSE_DE` 10 or under) first; a colour across them only
  where none is (Chrome Black to Black, "loses its chrome"). Only a swap
  that keeps the look starts picked (`RareSwap.keeps_look`: the same shape
  in its colour, or a close colour of its finish); every other says what it
  changes ("a different colour", "not see-through") and is unpicked, a
  print's plain part too. A box each, named by its lot and described by
  what it becomes; a touch anywhere on its row toggles it (ROW_TAP_SLOP).
  Swap N lots puts the picked in through Find and Replace
  (`FindReplace.replace`, every copy of a sub-model, the mirrored one too),
  a part in hand put back first (`FindReplace.put_back_held`), folded into
  one undo step named by what changed; a locked part stays and the status
  bar says so. The row then says "Swapped 3 rare lots for common ones, 9
  parts" and what is still rare. A session's `replace_parts rare=true`
  lists the same lots and swaps those the panel picks, each other listed
  "kept: it would change how the model looks" (`preview: true` changes
  nothing; `lots: ["3622/379"]` swaps only those named, whatever they
  change, a print among them to its plain part) in one call; rare= takes no
  find=, replace= or where=; rare=false is a plain replace, and lots=
  without rare=true is refused.
- `rareswap probe` (`src/dev/rareswap_probe.gd`): headless, about ten
  minutes; `RARESWAP_CASES=gallery,mcp` for some, `scout` counts the 19
  gallery seeds. `gallery`: the ten seeds with the most rare lots (TEN),
  each lot the probe counts in 3 sets or fewer on the row and tagged, each
  swap re-read in 20 sets or more (a part's fit held to the old one's),
  picked only where it keeps the look; the defaults swapped (the rare count
  after them) and undone; then every swap ticked and Swap pressed: one undo
  step, the row's count before and after the probe's own, what is left the
  prints kept; the undo the save before and the redo the swap's save, to
  the byte; `RARESWAP_OUT=DIR` writes `gallery.tsv`. `mcp`: on the kept
  fixture `replace_parts rare=true` in one call the panel's defaults' file
  (the moulds only), the others said kept, preview nothing, `lots=` one lot
  only, a find= refused. `kept` (`src/dev/fixtures/rareswap_kept.mpd`,
  someone else's file: author, licence, history, comments, a line spaced
  twice, a wing placed twice, once by a mirror, a tip inside it), every
  swap ticked: saved as it came, swapped in its swapped lines only, each
  sub-model once, both wings' parts changed, 3665a to 3665b, the print
  kept, saved and opened again as shown with the same rare count, undo and
  redo to the byte. `printed` (2431p70 to 2431 picked alone), `locked` (a
  locked 3622 stays, said), `picks` (picked at first the two moulds alone;
  all ticked, one box off: it stays rare), `words` (de, fr, es; each box's
  description drawn as its row's).
- `a model rebuilt from what you own` (`src/collection/own_swap.gd`, the
  parts list's row in `src/ui/inventory_panel.gd`, `replace_parts mine=true`
  in `src/net/app_tools.gd`; APP_UX10 #2 ownswap): with a collection (signed
  in, or kept on this device), P, the parts list. Over its rows a row says
  how many lots the person owns too few of, the pieces short and the share
  that is theirs ("62% of its 1,204 pieces are yours (746)"), counted as
  `submit_design mine=true` and My bricks count it (`SetBin.used_in`,
  `Collection.allocate`, a mould's siblings as one; `OwnCounts.over`); each
  such row is tagged "3 not yours" (not where it is already marked over the
  bin). Pressed (not in a shared model's viewer), the rows give way to each
  lot short, the biggest shortfall first, with its swap from the pieces the
  rest of the model does not use (`OwnSwap.offer_all`): the same mould in
  its colour first (a print's own plain part, another mould that sits where
  it stood with every connection, `RareSwap.fits`), else the same part in an
  owned colour within ΔE 10 (`RareSwap.CLOSE_DE`) of the same see-through
  and finish exactly (`RareSwap.keeps_finish`, rareswap's rule) and rubber,
  else "none you own"
  with the nearest it has and its ΔE. Each says how many of the person's
  free it takes ("3 of your 5 free") and how many are still missing; what
  one lot takes is gone for the next, so no owned piece is used twice. Only
  the pieces short change (a lot of 13 with 11 free: 11 change, 2 stay), and
  a part in a sub-model's copies changes with every copy or stays
  (`OwnSwap.pieces_for`, FindReplace's twin groups); a group that holds
  another lot's part (a mirrored twin, 41769a beside 41770a) is passed over,
  "none you own for these alone", so a lot's swap changes only its own
  bricks. A print's plain part is offered unpicked. The list and Use what I
  own are worked out a slice of a frame at a time (one FramePace for the
  whole act, every part judged counted against it, one look at the model for
  every lot, kept from the list to Use what I own while the model is
  unchanged, the model asked after every wait), the status bar saying
  "Finding a part or colour of yours for each…" and "Swapping in the parts
  you own…" once a slice is spent. Use what
  I own puts the picked in, a part in hand put back first, as one undo step
  named "swapped 3 lots for parts you own, 9 parts"; the row then says that
  and "Still missing: 4 lots, 9 pieces, which What do I need? lists", or
  "Every piece is yours now". A collection changed since the list (a part
  given away) swaps nothing and offers again from what is owned now, saying
  so (`InventoryPanel.STALE_WORDS`); a model changed mid-swap swaps nothing
  (`OwnSwap.CHANGED_WORDS`). A session's
  `replace_parts mine=true` does the same in one call: the share before,
  each lot with its swap or "none you own", the share after and each piece
  still missing; `preview: true` changes nothing, `lots: ["3009/71"]` swaps
  only those named (a print among them), mine= takes no find=, replace= or
  where= and not rare=true, mine=false is a plain replace; with no
  collection it says so and changes nothing. Every argument is checked
  before a part in hand is put back (`AppTools._replace_refused`: lots="x"
  or [] leaves the hand as it was), and the answer names at most 10 lots and
  counts the rest (`OWN_LINES`).
- `ownswap probe` (`src/dev/ownswap_probe.gd`): headless, about fifteen
  minutes; `OWNSWAP_CASES=gallery,mcp` for some. A collection of 3 sets
  (10698-1, 31120-1, 6086-1) and 40 loose lots kept on this device
  (`CollectionStore.where`). `gallery`: the ten gallery models (rareswap's
  ten), every lot the probe counts short as mine=true does listed with its
  shortfall, each swap re-measured (CIEDE2000, transparency, finish family,
  rubber, a part's fit), nothing taken past what was free of a part and
  colour, Use what I own one undo step, the owned share up by exactly what
  the swaps covered and the row saying what is still missing, the undo the
  save before and the redo the swap's save, to the byte; `OWNSWAP_OUT=DIR`
  writes `gallery.tsv`. `partial` (13 short, 11 free: 11 change), `contest`
  (3665a and 3665b after the last 15 of one: taken once), `copies` (a
  sub-model placed once more than is free: every copy stays), `held` (a
  part in hand put back first, one step), `mcp` (mine=true in one call the
  panel's file, preview, refusals, mine=false, lots=), `words` (de, fr, es),
  `time` (Orthanc and 10179, listed and then Use what I own: no frame with
  more than 16 ms of its own work, ProbeTime.Frames, and the status bar
  saying so, the totals printed; on 501e38ab9 it fails, a 2.1 s frame, and
  its bar is the parts list's, no frame over 100 ms of its own, and the
  16 ms target is said as KNOWN. Use what I own's change itself, every lot's
  replace and the copies' follow in one change of the model, is still one
  frame (160 to 184 ms at load 60 to 66, smalls12): that frame is held to
  300 ms and said as KNOWN against 100, every other frame held to 100.
- `smalls9 probe` (`src/dev/smalls9_probe.gd`): headless, about five
  minutes. Orthanc and 10179: Find and Replace everywhere as the bar's
  refresh does it, and the parts list as P opens it, each with no frame of
  more than 100 ms of the app's own work (ProbeTime.Frames) and the status
  bar saying so; the frames kept are Assemblies.file_frames', the find what
  FindReplace.find_among gives over them, the rows and counts Inventory.of's
  in its order; typed again on the model unchanged the frames are kept, a
  part recoloured they are worked out again; P twice while the list is taken
  leaves it hidden; Mirror's index of handed parts made a slice at a time is
  the one made at once. The first working out of 10179's frames is held to
  the 100 ms bar too: each copy is tried first, and each cover or mirror
  image the try wants is worked out in a slice of its own before the copy is
  written (smalls12; a copy's first fit was one frame of 130 to 175 ms, its
  tilted parts' stretched covers). On b80bc2c45 the frames were one
  frame of 0.2 to 0.96 s on 10179 and the list one of 0.34 to 0.9 s.
- `rsreview probe` (`src/dev/rsreview_probe.gd`): headless; `RSR_CASES=`
  names its cases (the suite runs them all but `speed`), `RSR_OUT=DIR`
  writes `lots.tsv` and `catalogue.tsv`. `lpub`, `inherit`, `motion`:
  someone else's file swapped in its lines only, one undo to the byte;
  `mcp_edges`: a close colour swapped by default (drive's rim to Light
  Grey), the kept fixture's Sand Blue kept and said, `rare: false` a plain
  replace, `lots=` alone refused, "3622.DAT/379 " tidied; `held` and
  `control`: a part in hand put back first, by the panel, a plain replace
  and rare=true, one step, undo to the byte; `shapes`: 3626cpbb to 3626c,
  3665a to 3665b; `webshard`: a candidate's colours file late, the same
  offer; `trans`, `sample` (the ten models: nothing picked over ΔE 10 or
  across a finish, red_fox one colour), `catalogue` (every rare part colour:
  none picked across), `speed2` (the first rare row press's worst frame
  under 50 ms), `attrib`.
- `rsreview phone probe` (`src/dev/rsreview_phone_probe.gd`): windowed
  430x932: the rare row and its swaps by finger, 44-point targets inside
  the window, a touch on a row's words toggles its box, each box named and
  described, Swap by touch one undo step.
- `connect probe` (`src/dev/connect_probe.gd`): windowed, about five minutes;
  `PROBE_SIZE=1280x720` for the small window. `column`: 8841-1's parts 1 to 20
  from the file, the column taken, aimed at its pin, `N`, its end hole, the pin,
  a click (bar 6 actions), against the build flow's 25 presses of `T`/`R`
  without Connect; one undo; another hole puts it on the pin by that hole. `turned`: a
  1 x 16 by its fourth hole onto a pin in a 1 x 4 turned 30° and tilted 25°, `R`
  about the joint. `through`: a 3L pin into the front hole of two 1 x 4s,
  turned and tilted, through both; the belt wheel by its axle hole onto each end
  of an axle through a turned 1 x 4, where it is pointed at. `model`: the toolbar's Connect on a column lying on the floor,
  `Esc` puts it back, then moved onto its pins in one undo. `walk`: 8841-1's nine
  joint parts of section 9's 25 by Connect, counted, and the run's 744 actions
  with them in (each part its run's take and colour overhead plus Connect's
  count less the tile's click the overhead holds, where that is fewer and lands
  where the file has it; bar 18 a part). The view turns to the side the joint is
  in sight from (`_look_at_joint`), and the point picked is the one whose hole's
  middle is on the other's shaft (`_gap`): #17's pin into the back of its beam,
  #25's belt wheel by its hole on the axle, each a check. Rows in
  `shots/connect/walk.json`, pictures in `shots/connect/WxH/`.
- `set walk probe` (`src/dev/setwalk_probe.gd`): windowed, about ten
  minutes for both sets; `PROBE_SIZE=1400x900` for the big window. Builds
  8841-1's 25 walk parts (section 9's order) and 5762-1's first 25 from the
  set's bin: the bin's search clicked, the set's number typed, and the
  model built (`8841-1_Balance`, `5762-1_Plane`) clicked under "Follow a
  booklet:", which builds from the set and puts each step's parts first;
  then each part's tile (wheel notches, or the scroll bar dragged when it is
  more than a row off), `R` and `T` to its turn, the view by its keys or the
  cube, the pointer aimed with up to four corrections and a click, a joint
  part by its joint or by Connect (`N`, its end, the point it goes on), and
  a typed rest (`-1lz`, Enter) where the pointer cannot slide it. Every
  input is counted as CADTASK counts it (a click elsewhere a point and a
  click, a key or character 1, a wheel notch 1, a scroll-bar drag 3); the
  view and the turns are judged uncounted and then pressed counted. Bar:
  8841-1 at 5.5 actions a part or fewer and 5762-1 at 6.36 (without the
  booklet 6.56 and 6.36; with it 5.12 and 5.88 on 2026-10-30), every part
  exact (the set's number and colour, place to 0.05 LDU, turn to 0.002 or
  one the part looks the same in, by its own mesh). The walker looks for a
  tile once the bin has counted the last part in, and drags the bar down to
  one the bin has not made yet. `-- only=8841-1|5762-1`, `shots=1` for
  pictures in `shots/setwalk/WxH/`, `from=library` for the same walk taken
  from the whole library (search, the number, the tile, the swatch), the
  figure before the set's bin. Rows in `shots/setwalk/<set>.json`.
- `typed place and hinge` (under the studio's frame `src/ui/studio/selection_card.gd`:
  Position in studs and plates, Rotation, and its Hinge row, `prop_hinge` θ shown
  where `Builder.hinge_offered`, its angle a frame after the click, typed or dragged
  on by the turn step, one undo; `hinge_align_ui_probe` types 30 and undoes it,
  `offgrid_probe` types its places and Hinges there; before the frame
  `src/ui/inspector.gd`, `Builder.move_selection_by`,
  `Builder.hinge_angle`, 2026-10-17): Properties' X, Y and Z move the
  selection by exactly the difference typed, to the hundredth of an LDU
  (whole cells go through `move_selection`, which keeps each cover); they
  moved by whole 2 LDU cells only. Hinge, shown only when the selection
  hangs from a round joint (`Builder._joint_of`: a hinge's pin, a clip on a
  bar, a pin or an axle in a round hole), is its turn about that joint in
  degrees off square; a number typed swings it there (`swing_selection`, as
  J does by 15). And a part aimed at the studs, the underside or the side of a part
  that stands square but off the 2 LDU lattice is put in that part's frame
  (`Builder._in_frame_of`: the part's place past its cell added to what
  the lattice found, since its cover is counted from that cell), where it
  went up to a cell off. Probe: `offgrid_probe` puts the 39 parts the CAD
  task's three sets have off the grid through the interface, part by part:
  8841-1's two pans (each 4262 onto the axle, Hinge typed to 23.58,
  its slide along the axle typed; the pins, 3651s, plates and the second
  4262 aimed and clicked), its axle 1 LDU along, 5762-1's lights and
  propellers, 8643-1's wheels and tyres; each against the file to 0.05
  LDU and 0.002 of its matrix, rows in `shots/offgrid/offgrid.json`. A part
  the run cannot put is put from the file for the parts after it. 8643-1's
  eight tyres go on their rims by their ghosts (`snap onto a joint`), their
  holes open (`tools/ldraw/occupancy.py`: a seam counted once, a tyre's
  hole carved out of a coarse cover).
- `place under a part and on side studs`: aimed at a part's underside, the part
  in hand hangs under it, the top of its body against it (never below the
  ground). A part tipped with `T` so its underside faces a wall with studs on it
  (a brick with studs on its side) goes onto those studs: a socket on the stud
  nearest the pointer, flat on the face (`Builder._onto_side_studs`).
- `hoses and chains by hand` (`src/ui/flex_tool.gd`, the laying itself in
  `src/assembly/flex.gd`): Make, Cable, hose or chain… opens a panel in a column
  beside the model's (main's `_tool_column`, Simulate's too), never over it:
  over the model's left edge it covered the left one of two gears a chain was
  to go round at 1400 x 900 (keys3). Opening it keeps the parts column beside
  it where the model keeps its least room and folds it where it would not
  (binstay, smalls4), Done puts back what it folded; where nothing folds and the column would take a part in sight
  out of the model's room, the view steps back by as much as the room
  narrowed. In the panel, what to lay (pneumatic tube, ribbed hose, flex-system
  hose, flexible axle, string with end studs, Technic chain, tread) and how long
  a real part ("The shortest that fits" by default: the shortest that neither
  falls short nor bends tighter than it goes). The tool has the left button,
  as the ruler does (`Main._unhandled_input` asks `FlexTool.takes` first):
  pointing lights a connector it takes, a click picks it (the face of a hole
  looking at the camera unless the other end says otherwise), the second click
  lays it. A chain: click two or more sprockets or gears, each click lays it
  again. Then Add a bend puts a ball on the path where it lies; dragging it
  draws the new path blue, or amber where it would kink, and letting go lays
  it — unless that bends it tighter than the real part goes, which leaves it
  as it was and says so. Each lay is one undo step ("laid …", "reshaped …").
  The item is a sub-assembly of its segments ("Pneumatic Tube 9L#1", a name of
  its own so it is never taken for a copy of another), so a click takes all of
  it and it saves as its own LDraw sub-model of segments. Make, Reshape the
  hose or chain reopens it; after an undo or a reopen it is read off its own
  pieces (`Flex.ends_of_item`, `centreline`): ends on the connectors they are
  at, length the nearest real one's, the fewest bend points that lay it within
  a few LDU of where it lies. `window.brickworksFlex` says the stage, the item,
  and where on screen each connector, sprocket and bend point is. Probes:
  `flex_ui_probe` (windowed); `flex_room_probe` (windowed, 1280 x 720 and
  `PROBE_SIZE=1400x900`) turns round flex_pose_flow's model at two heights and
  finds every pin hole and gear in the model's room with nothing over it, lays
  the chain by two clicks, and keeps a zoomed-in model's edge parts in sight
  when the column narrows the room. The parts list, the shop lists, the counts line,
  the booklet and a shared link count a laid hose, tube, flexible axle or
  string as the one part sold (`Flex.items_in`, `Flex.real_part`, see
  [model-io](model-io.md)); a chain or a tread as its links.
- `bands and springs by hand` (`src/assembly/bands.gd`, the tool's part in
  `src/ui/flex_tool.gd`, LDCad's path and spring the reference): a rubber belt
  (85543, 85545, 85546, u151) or a shock absorber picked in the bin opens the
  flexible part tool on it instead of putting it down (`Main._on_part_chosen`,
  `FlexTool.lays_part`); a bare spring is Build, Cable, hose or chain…, Spring
  or shock. A band: click the pulleys, wheels, bushes or axles it goes round in
  order (pointing lights one yellow; a groove before an axle). Each click lays
  it again: tangent runs and arcs (`Bands.loop`), each round wrapped on the
  side the order turns at it, its centreline the band's half thickness out of
  the groove measured off the part's mesh (`Bands.round_of`, so it needs a
  renderer: a headless run finds nothing round). The band is "The band that
  fits" (the longest no longer than the loop) or one chosen; slack or more
  than twice stretched is said. A spring: two clicks on pin holes, pins, axle
  holes or axles; its coil gets as many turns as its length gives at its
  pitch, and keeps them when stretched or squeezed; a shock is its cylinder,
  coil and rod on pins beside the holes, 88 to 110 LDU between its eyes. Both
  are sub-assemblies of pieces the app makes (`bw-belt-<band>`, `bw-coil-
  <spring>-<turns>`, saved inside the file as LDraw can read them, never in
  the bin), counted as the real band or shock. Making or reshaping is one undo
  step however many clicks. Nudging or moving a part one is on lays it again
  there in the same undo step (`FlexTool.follow_moved`, from
  `Main._on_model_edited`); its pieces never stop that move
  (`Builder._only_bands`). Reshape reads one back off its pieces. Probe:
  `springs_probe` (windowed; `PROBE_SIZE=1280x720` for a laptop). It saves
  the model and has a second app, a process of its own with an empty data
  folder (`--reopen=FILE`, beside FILE's `.json` of what it should hold),
  open it: the three bands bands again, as long, no piece loose, the spring
  and shock with their turns, and Reshape on each. Then a copy with the made
  pieces' FILE sections stripped, as another tool may save it, in a fresh app
  too (made again from their names: 247 of 247); and one band's pieces renamed
  to one nothing can make, opened: said (named once, counted), the rest open,
  and a save keeps its lines in their own sub-model.
- `build a real set by hand in a browser` (`tools/web/cad_task_flow.mjs`,
  `tools/bench/cadtask_klm.py`, 2026-10-16; run by `tools/bench/cadtask.py
  build`, written up in `docs/CADTASK.md`): three small real sets (20 to 80
  parts, the author's steps, no sub-models, hash order: 5762-1, 8643-1,
  8841-1) built one after another from their steps with only what a person
  has: the parts search and its first tile, a colour swatch found on screen
  by its look (the app's palette, `assets/generated/colors.json`, not
  LDConfig's, whose old greys are other values: the run of 2026-10-16 found a
  brown for 8 by them) and taken only when plainly that colour, the note under
  the palette read back (`brickworksState.colour`), else its name typed
  (`Shift-C`, the name until the line over the palette names it first,
  `brickworksState.colour_first`, Enter), R/T to the file's turn, the pointer moved
  until the ghost (`brickworksState.ghost`) stands where the file has the
  part, a click, and `E` once a step's parts are down. A step's parts go
  lowest first, but a part whose middle is inside a bigger part of the step
  after the smallest such (`handOrder`, from the catalogue's boxes; a part's
  middle is its box's, not its origin, which is a plate's top): a pin
  after the brick it goes in; and of those, the lowest that is held by what
  is down already (into it, on it or under it, not only beside it), an
  earlier step's parts, this step's put before it or the floor, asked in a
  swung part's own frame where it is off the square, and
  a part that touches before the part its middle is in (`handOrders`): a
  balance's pans built down from the arms they hang on, a pin, its
  connector, the plates, not their plates first in the air. The pointer goes first under the
  part's origin, at the bottom of the part (`footOf`: the spot on what it
  stands on, as a person points there), then at the origin itself, as it
  first did; a brick's origin is the top of it, and aimed there a 1 x 4
  brick on a stack one stud wide went past the stack (8841-1, 2026-10-17).
  A part off the 24 turns or off the whole LDU is held at the nearest of the
  24 and tried, not skipped: on a joint the app swings it onto a second one
  and puts it in the frame of a part off the lattice. A part with holes and
  no pin of its own is aimed at the pins over its place on the page last,
  when the studs would not take it (a Technic brick on its side; `within`),
  and on a joint a ghost
  turned as the file has it but along the joint from its place is slid
  there by the pointer, as a wheel along its pin. A part still not down is
  tried again from its own side of the model (a view key, 1 to 4, tipped
  up 20 degrees by Up twice, and 0 after: a wheel on the far side's pin is
  behind the body; `sideKey`), a part near the middle from the side it
  leans to; the view waited for until it stops moving (`settledView`). The
  foot is along the part's own down, and for a part on its side a stud's
  height out from its underside (a light in a clip's ring). Before typing,
  the part is aimed at the faces of the parts down it meets
  (`contactsOf`, `atContacts`: a side at the lowest plate they share, an
  underside from below with the model framed first). Of parts that hang
  at one height the most held goes first, and a plate that hangs waits for
  the parts of its step it also hangs from (`tests/test_cadtask.py`;
  docs/CADTASK.md section 9).
  Where the pointer cannot say it, the part goes down where its ghost may go within 60 LDU of its
  place, is selected by a click on it, and its Hinge (its swing off square
  about its joint, worked out from the file's turn, either sign) and X, Y, Z
  are typed in Properties (`putNearAndType`, `typeTo`), as offgrid_probe
  types them; read back from where the app says the part stands
  (`brickworksState.put`), and undone if it does not come to its place. A part that goes into or round another's
  (`brickworksState.held_ends` has a pin, an axle, a tyre or a rim) and is
  not where the file has it at the first aim is aimed at the joints on the
  page that take it (`brickworksState.joints`), nearest where it goes
  first, and on one, R and T until its ghost stands at the file's place and
  turn (`onItsJoint`, `ghost_pose`): a pin into its hole, not aimed as a
  brick (8841-1's pins, 2026-10-17). A ghost on a joint is put down only
  turned as the file has it, else, standing in the file's place, R and T
  there first: a pin the other way round in its hole stands in the same
  place (four ways onto a pin: either end in, from either face). The comparison takes each
  kind of match (exact, recoloured, turned, moved) over the whole file
  before the next, so a part not built cannot take an exact one's as
  moved. At the end, Right on
  the timeline after a tile was clicked (`focus`), and whether each of the
  file's steps came out one step of the model's (`compared.steps`).
  Every input is counted by kind; a part the UI cannot get to its place in a
  few tries is a gap, with why, and nothing is put there. The model is then
  exported by File, Export, LDraw and compared part by part with the file,
  up to the one shift a baseplate gives; the set's own file is opened beside
  it for a side-by-side picture. `cadtask_klm.py --merge` adds a
  keystroke-level model of the same parts in Brickworks and in Studio
  (modelled, not measured; Studio's sequence from its help pages, every
  assumption listed) and how the measured run differs from its own model.
  `tests/test_cadtask_klm.py` pins the model. A `stop` file in `--out` ends
  the building early. On this box a part takes about a minute.
- `simple's controls swapped in live` (`Main.use_controls`, `SimpleLayer`,
  `AppHeader.controls_switch`; Simple's phase 0 and 1,
  bench/results/simplemode-2026-11-24/PLAN.md): "Simple | Full" in the
  studio's header on every device (`ModelBar.controls`, the phone's
  `PhoneShell._switch`), one tap each way, remembered on the device
  (ShellPrefs `controls`); Full until somebody picks Simple. Also
  `?controls=simple` in a browser's address or `--controls=simple`; live
  from a page, `window.brickworksUseControls = "simple"` (or `"full"`),
  heard as the page is next told, and `brickworksState.controls` says which.
  A timeline left on one model is not opened on another opened in Simple.
  Into Simple the header stays (under the studio's frame, simpleshell, the
  same slim bar: `set_simple` puts only the menus and Find a command away,
  the model's tab, Undo, Redo and Share stay and Save comes in, each running
  Simple's own act, `SimpleLayer.run_command`; without the frame it goes
  plain, the menus and name away; the phone's keeps its mark, the switch and
  Menu) and
  the rest of the studio's own controls (the desktop's column, the phone's
  foot row, pill and buttons, an open sheet but a part's menu opened again
  on the way back) are put away, each as it was, and Simple's
  layer goes over the model with the notices strip lent to it; the model is
  framed in Simple's room, under the header and over the tray, and Full's
  view comes back on leaving if Simple's was not moved. The model, its
  undo, what is in Full's hand and the save are the same objects either
  side; Full's selection is set aside in Simple (nothing chosen there) and
  back in Full if nothing was chosen in Simple meanwhile; a brick chosen in
  Simple is Full's selection, and back in Simple with no edit and that
  selection unchanged it is chosen again and Simple's view put back
  (simpleshell: `_left_with`; `simpleshell_probe` checks the round trip and
  that each switch is one frame), and so is Full's
  placing context (simple3: the sub-assembly being edited, snap, turn, tool,
  the hand's facing, ruler, x-ray; `SimpleLayer._set_full_aside`,
  `_put_full_back`), and Simple's own moment (a tray drag, a ghost, a move)
  is let go of at the switch, a moved part back where it was. The
  timeline is put away going in (the whole model shown; its key opens
  nothing in Simple) and opens again on the same step coming back
  (`StepsBar.show_step`), or on a later step that holds a part put in
  Simple where that part could not go in the step left on (another model's
  steps), so it is never out of sight (`Main._timeline_back`; simple_switch's
  steps case on 6685-1). A finger's hold opens nothing in Simple, nor a
  right click (Full's part menu), nor First acts' Add parts, and of the
  studio's keys Simple keeps only `Main.SIMPLE_KEEPS` (file, undo, redo,
  copy, paste, Duplicate, Delete, turn the part in hand, Fit, the app's) and
  the view's: the rest opened Full's panels hidden behind it. A field still
  on screen keeps the keyboard across the switch (one put away lets go as it
  hides), so the next keys are its, not the studio's. A desktop started in
  Simple makes no tiles in the hidden parts bin (`PartsBin` grows its grid
  only while seen).
  `simple_switch_probe` at 1280 x 720 and 390 x 844: P2's four real models
  (10030-1, 6685-1's steps, 5972-1's LSynth hoses, 4005-1 with two parts the
  library lacks), each edited in Simple and undone across the switch, saved
  byte for byte as the same edits in Full alone and every untouched line
  kept; a drag, a part in hand, a lift and the name being typed through the
  switch. The switch each way within a frame (the least of three), a part
  selected in Full included: both properties panels are put away with the
  studio while Simple shows (`Inspector.put_away`), so Full's selection put
  back on the way out is what they show already (redrawn for nobody, the
  part's view and its Hinge's joint were 6-15 ms of the way back), and
  back in Full the properties' joined count says what a look finds. The
  notices strip goes over Simple's model only while a note in it shows
  (`Main._show_notices`, `_notices_over_simple`), put away with the column
  otherwise (moving it was 3-8 ms each way); the layer case shows another
  window's save there and reads it back in its place in Full.
- `simple mode` (`src/ui/simple_layer.gd`; Simple mode phase 1, simple1,
  2026-11-26; docs-site/simple.md): on every device once the header's Simple is
  picked, the model not a viewer's. A tray along the foot: 12 solid colours
  (`SimpleLayer.COLOURS`; one row where the screen is 600 points across, two
  under it), five group tabs (Bricks, Plates, Slopes, Tiles, Specials) and
  the six parts of the group shown (`GROUPS`, 30 in all, pictures from
  `PartThumbnails` in the chosen colour). Undo and Redo as 60-point buttons
  over the tray's corner on a phone, up the left side at the model's middle
  where the window is 600 points or more across, Fit (48) under the header. A new model in Simple
  (and Simple entered on an empty one) stands on a 16 x 16 plate framed to
  fill the room (`new_sketch`, `ModelBar.started_new`); the view is never
  let pull back so far a stud is under 12 points (`LEAST_STUD`,
  `CadCamera.max_distance`), unless the model itself needs more to be seen
  whole. A brick dragged out of the tray puts its ghost on the nearest legal
  studs a lift (`lift_points`) over the finger, eased in over the first 40
  points, and lifting puts it there (`Main._drop_dragged`'s rules, refused:
  "No room there") with a 14-LDU drop drawn onto its studs over 160 ms; let
  go over the tray or a second finger down puts nothing down; a tap on a
  tile then a finger's tap on the model shows its ghost there and waits
  (`SimpleLayer.ghost_waits`): a tap on the ghost puts it down, a tap
  elsewhere shows it there, and a tap that would show it where it already
  stands puts it down too (ipadtap: a 2 x 4 aimed beside a brick rises onto
  it, off the finger's line, and on an iPad two taps there put nothing
  down); a drag from it carries it and lets go as from the tray (a mouse's
  click puts one down at once). A tap with a brick in hand while a model is
  still laid in says so, as a drop does. One finger builds and two
  move the view: a tap on a placed part selects it (Turn, Copy, Delete come
  up on the right), a drag moves it with what rests on it and lets it snap
  again, over the red bin that shows while it moves it is deleted; Turn is a
  quarter about up where it stands (no room: what is in the way is lit and
  it stays), a double tap on the selected part turns it too, Copy puts one
  beside it selected (`EditVerbs.duplicate_beside`; no room beside: a copy
  in hand, put by a tap), a colour tapped paints the selection; a held
  finger deletes nothing. Two fingers tapped undo, three redo. A finger on
  nothing says "Two fingers turn the view" once. With a mouse the left
  button is the finger, a left drag on nothing turns the view and the wheel
  zooms. A model opened in Full is framed whole; parts in sub-assemblies,
  turned off the quarter or tilted, and bendy ones (`left_alone`) are drawn
  and left as they are, said once per model ("Simple leaves N parts as they
  are...", counted a slice a frame after the switch) and again when one is
  tapped; a part locked in Full is left alone too, and a tap on it says
  "That part is locked: Full unlocks it". With Full picked nothing of it is
  made (`Later`) and the studio is the same to the pixel but the header's
  switch. Simple owns four things (simple2, after simplereview2's S1-S6, and
  simple3, after simplereview3's T1-T4): where it places
  (`SimpleLayer._set_full_aside` going in: the model's top, never the
  sub-assembly Full is editing inside, its banner and x-ray put away; the
  stud grid and a quarter turn, by `EditVerbs.set_snap` so the prefs keep
  Full's; Select, the ruler and a bend let go of; a part from the tray
  upright and on the quarter; `_put_full_back` coming out: each of Full's as
  it was, inside its sub-assembly again with its x-ray unless a part was
  chosen in Simple, which is at the model's top; a ghost a finger left
  waiting taken down, and the mouse's aimed again, when the model changes
  under it, Undo, Redo or another window's);
  what it acts on (`SimpleLayer.acts_on`: every verb, the colours, Turn,
  Copy, Delete, a drag and the kept keys Delete, Ctrl+D and Fit via
  `run_key`, on what is chosen in Simple, never a part it leaves alone;
  Full's selection is set aside going in and back on leaving if nothing was
  chosen meanwhile; a drag chooses the brick the finger moved, not its
  riders); its world (`world_box`: the plate or an opened model's own
  floor with what is built on it; a ghost, a drop or a move only over it or
  on a part, else nothing goes down and "Put it on the plate or on a brick";
  first framing, Fit and the far cap from it). Why an act was refused
  ("Put it on the plate or on a brick", "No room there", "No room to turn
  it there", a part left alone or locked) stays on Simple's line until the
  next act (`SimpleLayer._say_why`, ended by `_acted` at a press, a key or
  a drop, 30 s at most): what the studio says (`_hear`) never covers it, so
  a brick dragged off the plate, put back and chosen again, says why, not
  "1 selected" (sitereds390; simple2_probe movedoff). No part is refused
  for reaching into the plate under it: walk4's into-plate refusal was
  parked by walk7 (w6rev F1: wheels, bogies and Technic parts stand 1 LDU
  under their cover, so a carried set was refused wherever it went). Since
  walk6 (w5rev F3, F4) a refused place has one
  outcome, decided in `Builder.place()` by `Builder.refuse` for every caller
  (Simple, Full's click, drag, Enter and bin drop, a typed move, a session's
  open_model into=true): the model as before, no undo step, the hand empty
  (a move back where it was, a copy or a paste not put, through
  `EditVerbs.put_away_unsaid`; a part chosen in Full's bin stays chosen, a
  tool), and why said (`Builder.refusal` {refused, why, held, words},
  `place_refused`: Simple's line through `SimpleLayer.refused`, Full's
  status line, the MCP answer's words). A tray or bin pick and the person's
  Undo put a copy in hand away first: `tools/probe.sh walk6_probe --
  --headless-ok` (MCP's open_model into=true, a copy's ways out, Full
  beside pre261) and `w5rev_probe -- --headless-ok`; a drop that puts nothing
  down always says why (aimed over a button, the model still opening, a
  tapped ghost taken down because the model changed under it, aimed at
  nothing: `tools/probe.sh walk4_simple_probe -- --headless-ok`); and the
  below-the-floor line is in plates and bricks, never LDU (`Main.below_words`,
  floor_gears_probe); and one reset of the moment
  (`reset`: the tray's choice, a ghost, a move, fingers, a half-made
  gesture, and the camera's fingers by `CadCamera.let_go_of_fingers`, so two
  fingers put down on one side of the switch and lifted on the other are
  nobody's tap and undo nothing), run going in and out, on every open and
  New, and by Escape before Full's ladder. `Main._hover_again` aims nothing in Simple, and
  `Main._select_hover` outlines nothing there (Full's hover went round a part's whole
  sub-assembly, which Simple leaves alone); it asks again once Full is back. Where
  Full's header has no room for Simple | Full (a phone 390 across, a narrow
  window, a long language), the switch is put away rather than take Redo or
  fold a menu, and Simple is a tile of More or a row of "…"
  (`Shell` command `simple_mode`, `ModelBar.switch_folded`). What Full
  shows is set aside too (simple4, after simplereview4's F1-F3 and H1):
  `SimpleLayer._set_view_aside` shows parts hidden in Full, lifts the cut
  and x-ray (`SeeInside.set_aside`: the model's `cut_kept`, its file's
  CUT_AWAY line, kept, so a save writes it, and a model opened meanwhile
  keeps its cut for Full), draws the exploded view together
  (`SectionsUi.set_aside`) and turns Stress and Stud directions off, all
  quietly; `_put_view_back` gives each back on the same model (the hidden
  parts still there hidden, the same cut, the same parts seen through, the
  sections apart, or together where the model changed). Simulate and
  Motions, whose column Simple puts away while each panel stays open, are
  set aside the same way (simplesib: `SimulatePanel.set_aside`,
  `PosePanel.set_aside`): only what each drew itself (the world's own drawn
  and tinted sets, by identity) is drawn where it stands, nothing turns on,
  a part chosen in Simple drives nothing, and the hidden panel hears no
  keys; back in Full Simulate plays on from where it was and the pose is
  drawn as it was. A motion playing is stopped, as a grab stops it. Every
  replaced model leaves no sub-assembly entered (`Shell` hears
  `BrickWorld.cleared`, not the bar, which Main's `_open`, `_open_given`,
  `clear_model`, a mosaic and a Brick Art picture never told) and ends the
  last model's exploded view (`SectionsUi._model_replaced`)
  (`simplesib_probe`: moving, open, lens). A part put down in
  Simple goes in the step Full's timeline was left on (`Main._place_step`,
  `StepsBar.place_where`/`step_for`), and `Main._timeline_back` steps on to
  any part made in Simple the step does not show. No part goes down in the
  air in Simple, whatever face it is aimed at: `Builder.stands_only` (on
  while Simple is up; `Carry.aim` reads it too) rests a part aimed at a side
  or an underside on what is under it, where Full puts it beside the face at
  its height or hangs it under, and offers no side studs; and
  `SimpleLayer._offered` offers a ghost or a dragged brick over the plate
  only standing on a part (`_stands`, `Carry.rests`, each by the part's own
  cover, never its box: an inverted slope's box stood on a minifig's arm
  under its sloped underside, the part 14 LDU over it, bigghost) or held on
  a joint (a wheel on its axle). A carry under way goes
  down on a tap whatever Full's tool (Place kept for a part Full picked).
  Simple | Full is made with the controls' own chosen
  (`AppHeader.controls_switch`'s layer), pressed and described "Chosen".
- `simple4 probe` (`src/dev/simple4_probe.gd`; headless, `tools/probe.sh
  simple4_probe -- --headless-ok --desktop`, or without `--desktop` for a
  phone's layout; `--case=cut,shape,xray,explode,tints,planned,steps,switch`):
  a plane and a box cut in Full are off in Simple, the model's text byte for
  byte with its cut line, a brick put on a part the cut took away joined to
  it, the same cut back in Full and after Undo; x-ray of a selection off in
  Simple and the same parts seen through in Full; the exploded view drawn
  together in Simple, apart again in Full, together after a brick put in
  Simple; Stress and Stud directions off in Simple with nothing said of them
  and on again in Full; a stepless model's timeline on its first step, a
  brick put in Simple on a part it leaves for later on show in Full; the
  author's steps on step 1, the brick put in Simple in step 1 before the
  file's first STEP, Full back on step 1 showing it; the switch made with
  Full chosen and following the controls.
- `simpletap probe` (`src/dev/simpletap_probe.gd`; headless, `tools/probe.sh
  simpletap_probe`, `-- --desktop` for a desktop's layout; sharetap): in
  Simple nothing moves from under a finger on its way, and a press goes to
  the control the person saw under it (`SimpleLayer.routed_press`, from
  `_input`; every button of the layer, its step bar and its notices, noted
  where it stood when a frame was drawn after a `_lay_out`, never at a pass
  between two draws: an opened notice is laid twice before it is first
  drawn, and the first, never seen, once made a tap on Got it Report this's
  or Fit's, uprightfit2). A control that came into view under the finger
  before it came down is the press's: that is what the person saw there
  (Got it over Fit's place a moment after the step's parts moved the row).
  A set's step bar, worked out seconds after Simple
  opened on a loaded phone, came in over Save and Share and put them 160
  points lower, and a tap on Share as it went opened nothing (8 of 20 at
  390 in WebKit, rel-m372). The row of Fit, Save and Share stands under the
  header and the bar (`steps_slot`) under the row, the notices under that;
  where Undo and Redo stand up the left side (600 points across or more,
  a phone on its side too) the bar leaves their column:
  a bar of 160 points put in the slot moves none of the nine buttons and
  stands under the row. The tray 160 points taller (its rows wrapping)
  moves the round buttons higher: a finger down before the new place was
  drawn (by the touch's own time, `Main.touch_down_ago_ms`,
  `window.brickworksTouchDownAgoMs`; the probe's stand-in is
  `Main.touch_down`) on Undo's old place is one press of Undo for its touch
  and the click Godot raises from it, and the same on Redo's; down 300 ms
  after Redo's new place was drawn is Redo's, 800 ms after lands where it
  does (Turn, Copy, Delete and the bin show only with a part chosen or
  carried, and a hidden button's move is not noted); a panel drawn over the
  old place has the press; a second finger on Redo's old place while a brick
  is carried from the tray puts the brick back and presses Redo; a drag
  aside, a press on the model and one on Undo where it is now go where they
  land; a mouse's click on the place Undo left when the tray went back is
  Undo's. With the Simple start screen (sharetap2): Describe it's field
  opened goes under the row and a notice under the field, the row unmoved;
  a tap on the field where the notice stood a moment before is the field's
  (the layer's own controls are never "drawn over" it); shut, the notice
  goes back. A bar of 160 points put in over a notice moves the notice under
  it (came, uprightfit2): a finger down on the notice's old place before the
  bar's place there was drawn is the notice's, one down after it was drawn
  goes where it lands (the bar). The notice comes into a slot already as
  tall as one, so nothing resizes and nothing lays out: either slot sorted
  again notes its buttons' places (`sort_children`), or the notice was never
  noted and the press went to neither (ipadtap). Headless the window's input never reaches the layer: each press
  is given to `routed_press` (or `_input`) as the window gives it.
- `simple click probe` (`src/dev/simple_click_probe.gd`; headless, `tools/probe.sh
  simple_click_probe`): Simple's line says click to a mouse and tap to a finger
  (`SimpleLayer.fingers`: a phone's layout or a screen that takes touch).
  desktopwalk (12-15) built with a mouse on Linux and was told "Tap the model to
  put one there". On a desktop's layout nothing chosen, a part selected and a
  part held never say Tap (`Click the model to put one there`, `Drag it to move
  it · click a colour to paint it`); with a phone's layout the same states say
  `Tap where it goes` and `... tap a colour ...`. More like this's line says
  `Click one to swap it in` to a mouse too.
- `ipadtap probe` (`src/dev/ipadtap_probe.gd`; windowed,
  `PROBE_SIZE=1180x820 tools/probe.sh ipadtap_probe -- --tablet`, an iPad on
  its side as the suite runs it; `820x1180 -- --tablet` upright and `390x844`
  a phone by hand; `--pictures=DIR`): a tap on the model with a brick in hand
  does what the line says ("Tap it to put it down") or says why. devicewalk's
  act (a notice over the model, Fit, the tray's 2 x 4, two taps at the
  model's middle, 80 points right of it and 80 left; 55 under 600 across):
  one brick down at each spot. A brick on the plate, then at 63 points over
  the whole model's room a tap and a second at the same point: down, or why
  said, never nothing. A tap on the ghost where it stands puts it down
  there; a tap while the model is still laid in says why.
- `steproom probe` (`src/dev/steproom_probe.gd`; windowed, `tools/probe.sh
  steproom_probe` at 390 x 844, `PROBE_SIZE=820x1180` or `1280x800` too,
  `-- --pictures=DIR`; sharetap): 346-2 opened in Simple from a stand-in
  library (`tools/web/serve.py` on `--serve-port`, 13944 unless named) as
  Make your own version opens it. Every frame from the model in to 2 s after
  its step bar is up, and with the bar three steps on and back (it grows and
  shrinks with a step's parts), Fit, Save, Share, Undo, Redo, Turn, Copy,
  Delete and the bin stay where they first stood (each move named, frame and
  points); the bar under the row of Fit, Save and Share, over none of the
  layer's buttons (at 844 x 390 it once came down over Undo and Redo up the
  left), inside the window; the model's room (`SimpleLayer.model_room`)
  under the bar, its size before and with the bar printed. Pictures of the window and its top as the model is in and with the
  bar up. On rel-m372 Share moves 160 points down as the bar comes.
- `simpleshort probe` (`src/dev/simpleshort_probe.gd`; windowed,
  `PROBE_SIZE=844x390 tools/probe.sh simpleshort_probe`, `667x375` and
  `932x430` too, `390x844` for a tall window's layout unchanged, `--
  --pictures=DIR --serve-port=N --sizes=100,115,130,150`; simpleshort): Simple
  on a short window (under 500 points tall: any phone on its side, at any
  interface size) keeps the model the biggest thing on the screen. One rule
  (`SimpleLayer.SHORT_DOWN`, `StepsBar.SHORT_DOWN`): Save, Share and Fit in
  the header's row after Simple | Full (`PhoneShell.header_room`,
  `SimpleLayer._lay_in_header`); a set's step bar one line, the row of steps
  (96 points at the least) beside the five, the step's parts and words folded
  into Parts (off on a short window, its own switch), the row folded into the
  step's number (Go to a step) where the line has no room for it; a notice a
  line of its words (`simple_notice_line`) that opens the whole notice;
  Simple's line under them, never past the view's middle; the tray down the
  side at every short window, its colours folded into one swatch of the
  chosen colour by the tabs (`_colours_folded`, `_paint_well`) where a row of
  them does not fit. 346-2 opened from a stand-in library (`tools/web/serve.py`)
  with its steps up, Simple's line saying what it leaves, then a restore
  notice too, at each size: "share" lines (the model's view uncovered, and the
  tallest band whose middle half nothing crosses: at least half on a short
  window), every one of Save, Share, Fit, Undo, Redo and the five shown in the
  window a fingertip each way over none of the others, the line and notices
  over none of them and not on the bar; the notice's line opens it and Got it
  is a fingertip in the window, then takes it away. Pictures
  `WxH_S_line.png`, `WxH_S_notice.png`, `WxH_S_opened.png`. pre261 fails
  the half at every short window (18 to 28% at 100 to 130%; 0% at 150%, the
  tray along the foot). Held upright too since uprightfit (`PROBE_SIZE=390x844`,
  `430x932`, `375x667`, `-- --langs=en,de,fr,es` lays each size out in each
  language, pictures `WxH_S_xx_*.png`): the half and the notice's line are
  checked on every phone window, either way round, and the layout printed
  (Save, Share and Fit under the header or, `_row_under`, over the model's
  top under the bar; the tray's colours on fewer rows, `_colours_given`, or
  folded). At every size (uprightfit2): the opened notice is not laid again
  after its first drawn frame (each control's place read every frame for 30
  frames after), its buttons are noted as come into view (from no place, not
  from where the strip last sorted them for the size before), and a press on
  Got it is Got it's; the moves of the notice's coming, its opening and the
  step's parts shown from More are printed. On uprightfit (8011f44ea) a press
  on Got it went to Report this or Fit at 390 x 844 130% and 150%, 375 x 667
  115% and 150%. Since noticeline the folded line says the notice's title
  (`SimpleLayer.NOTICE_TITLE`, a meta each notice sets: "Model kept",
  "Loose parts", "Update", ...), never the first words of its sentence: the
  line is checked to say the restore notice's title whole, every notice's
  title (read from the scripts that set them) is checked to fit whole in the
  line's room at each size and language and to have a de/fr/es entry, and
  every notice shown to carry one. Tight (375 x 667 at 150%) the line takes
  the row under the bar, Save, Share and Fit a line lower while a notice
  shows (`_line_first`); beside Undo and Redo only where even that does not
  fit (`_line_beside`, its words ending at a whole word). On d01ab71be the
  line said "The m" at 375 x 667 150% and every line began "The model you
  were working on".
- `framefit probe` and `framefit tablet probe` (`src/dev/framefit_probe.gd`,
  `src/dev/framefit_tablet_probe.gd`; windowed, `tools/probe.sh
  framefit_probe` for the phones in a 940 x 940 Xvfb, `tools/probe.sh
  framefit_tablet_probe` for the tablets in 1180 x 1180, `--
  --models=small,tall,house --pictures=DIR`; framefit, framefit2): in Simple
  the model is framed in the middle of the room the bars leave, as large as
  that room lets it be. One list of what Simple lays over the view
  (`SimpleLayer.over_view`: Save, Share and Fit's row, Undo and Redo, the
  notices or their line with the month's challenge in it, Turn, Copy, Delete
  and the bin while they show, the empty plate's offers, Describe it's field,
  Stop, and the band of Simple's line of what a finger does next), each as the
  band it takes along the room's edge (`SimpleLayer.band_of`: the top's row
  the whole width down to it, Undo and Redo the foot or a tablet's left side,
  Turn, Copy and Delete their corner), handed to the camera
  (`Main._model_over`, `CadCamera.over`), which fits into the clear part the
  picture is largest in (`CadCamera.clear_rect`, `free_rects`). The line's
  band is as tall as its resting words (two lines at most) whatever it says
  (`_band_tall`): words change, its place does not. The model is framed by
  what is drawn (`SimpleLayer._shape`: the world's box cut 6 ways each way,
  the box of what lies in each cell, `CadCamera.frame_corners`' shape), not
  by its box, which for 346-2 is as tall as the aerial across the whole
  plate; a world over 1,500 parts has its shape read a slice a frame, framed
  by its box meanwhile and again once it is read. Simple frames again when a
  bar comes, goes or moves while the view is where it put it
  (`SimpleLayer._keep_framed`), never under a finger or a held part. Laid out
  as railfit does at 375 x 667, 390 x 844, 430 x 932, 844 x 390, 820 x 1180
  and 1180 x 820, a part on the new sketch's plate, a tower of 24 and 346-2:
  after Fit with the challenge and a notice shown or not, "measure" lines by
  pixels (the 3D view drawn with no 2D over it, with the world and floor and
  without: the share of the model's picture under each thing over the view,
  the header, the tray or off the window; how far its middle is from the
  free room's, the room less each thing's band; how much of it the picture
  fills; and where the points framed by are drawn) and none under any, the
  middle within 8 points; the challenge and a notice coming after Fit, the
  model framed again clear of them; a finger down as they come, the view
  still until it is lifted, then clear. Pictures `WxH_house_challenge.png`
  at 390 x 844, 820 x 1180 and 1180 x 820. Full keeps its own framing: the
  strip over the room's top and as much at its foot, at most a quarter each
  (centring probe). On pre261 the house's top was under the challenge's
  line on an iPad (ipadtap's pictures); on framefit the house was framed low
  and small and the line lay across its plate.
  framefit3: only what spans the view takes the model's room
  (`SimpleLayer.over_view`: the notices or their line, Describe it's field;
  the header and the tray bound the room); what floats over it
  (`SimpleLayer.floats_view`: Save, Share, Fit, Undo, Redo, the line's band,
  the offers, Turn, Copy, Delete and the bin) goes to `CadCamera.floats`
  (`Main._model_floats`). `CadCamera._round_floats` keeps the model clear of
  those only where that draws it no smaller than its box framed in the room
  the bars leave (the size before framefit2); where the clear part is too
  small, the model keeps that size, as near the clear part as the room lets
  it, and they lie over its edge. So framefit's judge: never under what spans
  the view or past the window's edge; under what floats only where the
  picture is larger than the room they leave (fill at least 98%); clear of
  them, the middle within 8 points.
- `framesize probe` and `framesize tablet probe` (`src/dev/framesize_probe.gd`,
  `src/dev/framesize_tablet_probe.gd`; windowed, `tools/probe.sh
  framesize_probe` for the phones in 940 x 940, `tools/probe.sh
  framesize_tablet_probe` for the tablets in 1180 x 1180, `--
  --models=empty,tall,house --texts=1,1.3,1.5 --pictures=DIR`; framefit3): in
  Simple at 375 x 667, 390 x 844, 430 x 932, 844 x 390 (or 820 x 1180, 1180 x
  820), each at Interface size 100%, 130% and 150%, the empty new plate, a
  tower of 24 and 346-2, after Fit with the month's challenge shown and not:
  `SIZE|WxH|text|model|challenge|across|down|span|float|names` lines (the
  picture's share of the window by pixels, the share of it under what spans
  the view and under what floats) and none of it under what spans the view;
  at 390 x 844 at 130% (820 x 1180 at 130% on tablets) ten drags of a 1 x 2
  aimed at the empty plate's picture a fingertip's slip off
  (`SimpleLayer._take`, `_drop_from_tray` with the ghost lifted over the
  finger), every one put down (`DRAG|` lines). Sizes judged against another
  tree's run by `bench/results/framefit3-2026-12-04/compare.py BASE PRE MINE`
  (never under 0.99 of 41d29a0c2's). Pictures `WxH_TEXT_empty.png` and
  `WxH_TEXT_house.png` at 390 x 844 (100%, 130%) and 1180 x 820 (100%, 130%).
- `uprightfit probe` (`src/dev/uprightfit_probe.gd`; windowed, `tools/probe.sh
  uprightfit_probe -- --pictures=DIR` for a phone at 390 x 844,
  `PROBE_SIZE=1280x1024 ... -- --tablet` for a tablet at 1024 x 768; railfit
  probe's layout): at 100% and 150% a part's sheet (This part, from a finger
  held on a part) has Delete, Paint, Duplicate and Copy
  (`Shell.ON_A_PART_BY_USE`, tests/test_part_sheet_order.py) in sight without
  a scroll, the rows below the foot named; Colour's first swatch, a solid
  colour, in sight. Then in Full and Simple a part lifted off a three-part
  model: Settings (More's head in Full, the menu's command in Simple) keeps
  it in hand, a pointer move and a tap on Settings neither move it nor put it
  down, closed it is still in hand and Delete puts it back where it stood;
  Account's Sign out puts it back where it stood, nothing in hand. Every part
  where it stood each time. Pictures `part_*`, `colour_*`, `hand_*`.
- `simplesides probe` (`src/dev/simplesides_probe.gd`; `PROBE_SIZE=390x844
  tools/probe.sh simplesides_probe`, `PROBE_SIZE=1280x800 ... -- --desktop`,
  headless with `--headless-ok`): a red 2 x 4, a blue 2 x 4 on it, a 1 x 2
  plate, a 2 x 2 slope and a 1 x 1 round brick on Simple's plate, seen from
  four sides high and low; a 7 x 7 grid over each part's picture aimed by
  Simple's own aim with a 2 x 4 and a 1 x 1; every fourth point a 2 x 4 let
  go and every eighth a part dragged there, each undone. Counts points,
  ghosts offered, drops and drags, and those in the air (a foot over the
  plate's face with no part's box under it across the footprint): none is
  a pass, and the scene comes back byte for byte. On pre261 it finds the
  side-face drops standing in the air.
- `simplestart probe` (`src/dev/simplestart_probe.gd`, appwalk2, windowed:
  `PROBE_SIZE=390x844 tools/probe.sh simplestart_probe`, `PROBE_SIZE=820x1180
  ... -- --tablet`, `PROBE_SIZE=1280x800 ...`; `-- --pictures=DIR`): signed in
  with nothing saved (studio_start_probe's stand-in server). On a phone or
  tablet the first visit's welcome (`FirstWelcome`) offers Simple at its foot
  and Start from a blank plate; Simple, then the blank plate: the welcome
  gone, Simple up and kept (ShellPrefs controls), an empty plate, nothing
  asked. On a desktop the header's Simple over the first visit's bare plate:
  Simple's own empty plate, nothing asked, no Build your first model begun. Then Simple's Save and Share (`SimpleLayer._save`,
  `_share`, `button("save")`): at least 44 points tall, inside the window,
  over none of Fit, Undo, Redo, Turn, Copy, Delete, the tray or the header,
  dimmed while only the plate is there; two bricks put down light them; Save
  asks the name (ModelBar.ask_name), answered it saves under it, still in
  Simple; Share opens the share panel in front of Simple's layer; to Full and
  back the saved house and its name stay; a model opened over the untouched
  car through `Main._open` (as File, Open and a docs picture open one) clears
  the car's flag, and Simple keeps it (g). On pre261 it finds no Start in
  Simple, the car still under Simple, and no Save in Simple. In a browser:
  `simple_save`, `simple_share` and `start_simple` are in
  window.brickworksControls.
- The example car's untouched rule (simplestart2, after simplesave's review
  of appwalk2): one rule, `Main.car_untouched()`. It is true while the first
  visit's flag (`_sample_untouched`, cleared on `BrickWorld.cleared`, so at
  the moment an open replaces the world, not when it says opened) holds,
  no saved view is up (`_viewing`), and `ModelStore.as_shipped()` holds, by
  content (simplestart4): the example opened from `first_visit_example`
  (`_example_file`), and what Save would write of it now (`saved_text`, every
  line the file keeps: parts, steps, cut, lights, views, program, floor, name)
  is that file byte for byte (61 parts, 15 ms headless), with nothing to undo
  or redo and nothing in hand. The whole answer, counts and bytes, is kept
  (`_written_of`) and worked out again only when the world's generation,
  revision or `outside`, `BrickWorld.paths_written`, the title, `_said_now()`,
  the parts on their way or held or the floor's plates moved: simplestart4's
  100 asks again cost under 5 ms, where counting at each ask cost 213. The bytes
  are compared only once everything countable is the car's
  (`_counts_as_shipped`, carfix after carrev3 F1): the part count first and
  alone, then no cut, light, view or program (the car's file has no app
  lines), then how many parts are in a sub-assembly and how many of each part
  in each colour go on in each step, against the car's file read once as an
  open reads it (`_read_shipped`, `_as_placed`). So no ask writes more than the
  car's 61 parts: Orthanc put into the car and Brick Art over it are answered
  in under a millisecond. A write never moves what the answer is kept by: the
  copies `_source_asked` makes keep their paths uncounted
  (`BrickWorld._same_paths`), where a car holding a sub-assembly was written
  again at every ask. Never by
  counting what happened: simplestart2/3's `[generation, outside]` stamps went
  (carrev2 F1-F3). `has_unsaved_work` asks the same of the car; another
  example and a model as it was opened keep pre261's clauses
  (`_opened_whole`), each also false once steps Undo could take back were
  forgotten over the model (`Builder.forgot_hook` -> `ModelStore.forgot`:
  `_forgot_in` is the world's generation, and the store is touched), so a file
  painted and then a session begun is unsaved work. A forget over an emptied
  world (every open, Clear, a design, a mosaic) marks nothing. Simple's start, `_make_room`,
  the connector, opening another's model, Start in Simple's offer
  (`_offer_simple`, first visit only, never over a saved model) and First
  steps' room all read it. The autosave never writes the car untouched
  (`ModelStore.unkept`, pending until it is touched), and an older build's
  autosave of the car's bytes (`first_visit_example`) restores as nothing.
- `simplesave probe` (`src/dev/simplesave_probe.gd`, the review's, headless:
  `tools/probe.sh simplesave_probe -- --headless-ok`, `--desktop`;
  `--boot=full --case=restart` for the autosave across a restart): Simple's
  Save beside Full's byte for byte, the name dialog, Share, the car under every
  touch, Start in Simple over saved work. On appwalk2's code it finds F1-F6.
- `simplestart2 probe` (`src/dev/simplestart2_probe.gd`, headless:
  `tools/probe.sh simplestart2_probe -- --headless-ok`, `--desktop`;
  `--case=kept,autosave,oldsave,offer,refused`): a light placed or a program
  typed keeps the car in Simple, nothing asked; a view kept by its Save and
  taken out again, and a light set past the store and taken out, give
  Simple's plate (the car as it ships, simplestart4); the autosave holds nothing for the car
  untouched or only turned, and holds the touched car (renamed, painted, a
  view kept); an older build's autosave of the car brings back nothing;
  Start in Simple is offered on a phone over the car alone; a refused open
  leaves the car untouched. On appwalk2's code it finds Simple asking over a
  light or a program, the untouched car autosaved, an older build's autosave of
  the car brought back (61 parts), and on a phone the offer over a renamed car
  and over a saved model.
- `carreview probe` (`src/dev/carreview_probe.gd`, the review's, headless:
  `tools/probe.sh carreview_probe -- --headless-ok [--desktop]
  [--case=together,mcp,person,bytes]`; `PROBE_DATA=DIR ... --case=kill
  --arm=guests|ended|paint`, then `--case=after` in the same DIR): a guest's
  parts in Build together (live and ended), the host's own part, a session
  begun over a painted car, a design asked for over the guests' parts, a
  session's MCP edits, duplicate and paste, a part moved and back; each
  judged touched and autosaved when Save would write other than the car, and
  a kill then a start brings every part back. On simplestart2's code it finds
  the guests' car untouched (0 of 64 parts after a kill) and cleared by
  Simple and by a design.
- `simplestart3 probe` (`src/dev/simplestart3_probe.gd`, headless:
  `tools/probe.sh simplestart3_probe -- --headless-ok [--desktop]
  [--case=chat,socket,paste,reopen,own,together,mcp,person,bytes]`): carreview's
  cases, each also judged by New (`has_unsaved_work` the same answer), and the
  chat's edit_model (`Assistant._run_tool`), a connected session's call as the
  connector runs it (`CommandSocket._run`, added and refused, the room a design
  makes over the car untouched and over the car a session changed), a paste
  put down, and an open over the car taken back (the car as shipped asks
  nothing; the guests' car comes back whole and New asks), and the person's
  own file painted, then a session begun and ended (New asks each time).
- `carrev2 probe` (`src/dev/carrev2_probe.gd`, the second review's, headless:
  `tools/probe.sh carrev2_probe -- --headless-ok [--desktop]
  [--case=start,library,lift,refused,race,cut]`): a signed-in start's car is
  untouched; a set opened from its page or a session's open_model asks
  nothing at New (F1); a part lifted and put back, and a session's refused
  call, change nothing (F2); an edit in the frame a file opens, then a
  session begun, asks; a cut kept with the car is the person's and autosaved
  (F3). On simplestart2's stamps (535bceb3c) it finds F1-F3.
- `simplestart4 probe` (`src/dev/simplestart4_probe.gd`, headless:
  `tools/probe.sh simplestart4_probe -- --headless-ok [--desktop]
  [--case=bytes,cache,redo,forget,example]`): Save writes the fresh car's file
  byte for byte; the rule asked 100 times again costs no write, and a light
  set past the store or a view kept is read at once; a paint undone keeps its
  Redo (not untouched, New asks, Simple keeps it), and the Redo forgotten is
  the car again; a file opened over a model with history asks nothing, and
  a file painted then forgotten over (Together.start, _stop, a bare
  forget_history) asks and is autosaved; another example likewise.
- `carfix probe` (`src/dev/carfix_probe.gd`, headless: `tools/probe.sh
  carfix_probe -- --headless-ok [--desktop]
  [--case=cold,files,carback,held,art,big,subcache]`): carrev3's review cases
  (the person's files and the car under a paint, a guest's paint, a cut kept, a
  session's floor; the car painted back; a part held; Brick Art; Orthanc as an
  example and put into the car), with New's ask and the rule's timed after
  every change, each under 16 ms; the car with a sub-assembly asked three times
  under 16 ms and a write of it moving none of paths_written, revision, outside
  or generation; the fresh car's first ask costing no more than its own write.
  Two FAILs per open in `files` (a guest's paint and a cut kept on the person's
  own file, New not asking) and one in `art` (Brick Art over house.ldr) are
  carrev3's F2 and F3, the same on pre261. On simplestart4 354a6c7aa Orthanc in
  the car cost 3,241 ms an ask and Brick Art 864 ms.
- The tray on the parts browser's pieces (simpletray, 12-06;
  `SimpleLayer._build`, `_fill_parts_row`, `_swatch`; `SimpleLook`): a colour
  is a `SwatchButton` with a dot from `PartsDock.swatch_icon(..., round)`, the
  chosen one alone pressed and no box set by hand; the kinds are one
  `BwSegmented` a row (`_segments`; a row's track shows none chosen, -1, when
  the kind is in the other row), a press refilling only the parts row so the
  track's choice slides; a part is a `CardButton` round a `ThumbTile` (its
  sketch until the picture fades in), the chosen tile pressed; each More is
  pressed while its sheet is up; the tray's ground is the theme's `Sheet` at
  Simple's margins (`SimpleTray`, `SimpleTraySide`). The sheet of more wears
  `Sheet`, `DialogTitle`, `Field`, `IconButton`, `StatusText` and the
  browser's `CardButton`/`ThumbTile`/`TileName`, and its grip (`_grip`) puts
  it away dragged down past `BwSheet.LET_GO`; it stays modeless, as the
  tray's kinds and colours drive it and a part is dragged from it onto the
  model. Check: `tools/probe.sh simpletray_probe -- --headless-ok
  --tray-bytes=FILE` on the branch and on pre261 (the bytes case runs on the
  old tray too), the two sha256 equal; `simpleshell_probe` pictures the sheet
  (`_6_light_more`, `_7_more`, `_8_colours`).
- `every part and every colour in simple` (`src/ui/simple_more.gd`
  SimpleMore, `src/ui/simple_tray.gd` SimpleTray, the More tiles in
  `SimpleLayer._build`; simplemore, 2026-11-29; docs-site/simple.md#more,
  docs/SIMPLE_MORE.md for the ladder it starts): the tray's parts row ends in
  a 48-point More (`simple_more_<group>`) and the colours in a swatch-sized
  More (`simple_colour_more`). Each opens a sheet over the model, above the
  tray (the tray stays; its tabs switch the sheet's kind): every part of the
  group's kind by LDraw category (`SimpleMore.kind_of`), ordered once in
  light slices by `PartsBin`'s staple and usage scores, tiles made 28 at a
  time and pictured only in sight; or every colour by plain name, solid
  first. The search finds by size ("2x4", "2 x 4"), words or number, this
  kind's first; "Nothing found: try a size ..." when nothing does. A tap
  chooses (the sheet shuts, the part in the tray's hand), a drag rides the
  part onto the model through the tray's own drop (`more_drop`, the sheet
  faded while carrying); a finger holds 480 ms (`HOLD_MS`) before lifting
  since a finger's drag scrolls. A part taken leads its row
  (`SimpleTray.row`, 30 parts and 12 colours kept newest first in
  user://simple_tray.cfg). Refused (`SimpleLayer.refuses`): bendy parts
  ("Bendy parts are laid in Full") and parts with no stud socket ("That part
  does not sit on studs: Full places it"), shown at 0.38 alpha, never ridden
  out. Keys: "/" opens the group shown, Shift+C every colour, both with the
  search focused (Main.SIMPLE_KEEPS); Escape shuts only the sheet, and while
  a part rides Main's Escape lets it go. While the sheet shows, what of
  Simple's own its room meets gives way, each group whole
  (`SimpleLayer._giving_way`: the row of Save, Share and Fit, Undo and
  Redo, Turn, Copy and Delete, the start's offers), back as it shuts or a
  part rides out of it; on an iPad its search lay under Save and Fit and its
  tiles under Undo and Redo (devicewalk2 walk6 `off` 4; touchfit,
  2026-12-04). A short window's row in the header is clear of it and stays.
- `simplemore probe` (`src/dev/simplemore_probe.gd`, headless:
  `tools/probe.sh simplemore_probe -- --headless-ok [--desktop]`,
  `--case=tray,parts,refuse,colours,keys,save,again`, `--tray=FILE` to keep
  the rows in a file and `--case=again` on it in a second run to read them
  back after a restart; windowed `PROBE_SIZE=390x844 tools/probe.sh
  simplemore_probe -- --pictures=DIR` and `PROBE_SIZE=1280x800 ... --desktop`
  add timing of the sheets' opening and pictures): each tray row's More at
  the row's end a fingertip's size; every brick 1,361, plate 702 and colour
  320 listed, the tray's own among the first twelve; finding 2x4, 2 x 4, 3001,
  1x6 and brick 1x8 first; a tap and a drag taking into the row, a drag over
  the tray putting nothing; a refused part dimmed, said why and never ridden;
  Sand Green into hand and Dark Red painting with one Undo back; Simple's
  save of two sheet parts opened in Full and saved again byte for byte.
- `more like this and the stack in simple` (`src/ui/simple_layer.gd`
  `_holding_now`/`_take_hold`/`open_like`/`more_swap`/`_swap_why`,
  `src/ui/simple_more.gd` `open_like`/`family_key`/`family_of`; simplemore2,
  2026-11-29; docs-site/simple-editing.md#hold, docs/SIMPLE_MORE.md rungs 3 and 4):
  a finger or the mouse held within the drag slop for 480 ms
  (`SimpleMore.HOLD_MS`) on a placed part takes hold (`counts.held`): the part
  and its riders (`Carry.riders`, parts Simple leaves as they are taken out
  and remembered as `_hold_alone`) chosen and drawn 6 LDU up
  (`BrickWorld.set_drawn`), the hint "Let go for more like it · drag to lift
  the stack". Let go unmoved opens the sheet in like mode (title "More like
  this", the part first and lit, then its family sorted by sizes differing in
  one way first, then the rest of its kind). Before every part's order is
  made (`SimpleMore.ordered()` false, "Finding every part…") it lists the
  part and the tray row's; when the order comes to a list shown 250 ms
  (`SEEN_MS`) or more, those tiles stay where they are and the rest comes
  after them (`_relist(true)`): laid out again, the family moved under a
  finger on its way and a 1 x 1 tapped swapped in a 2 x 2 (devicewalk2,
  2026-12-03). Its scroll keeps the bar's room whether the bar shows or not
  (`SCROLL_MODE_RESERVE`): the tiles stretch to the width, and the list grown
  past an iPad's sheet brought the bar and moved the top row 5 to 8 points.
  A tap in it calls `more_swap`:
  `_swap_why` first (no room with the blockers flashed, off the plate, would
  stand on nothing by `BrickLattice.rise_onto`, a part it holds left in the
  air by `Builder.left_in_the_air`, flashed: every part joined to it by
  `SelectBy._joined_to`, over, under and at a studded side, followed through
  what hangs from it (`_hanging`, at most 256 parts) to the ground, the
  scenery, a part that stays or the new part's cover; and every sticker on it
  by `_films_left`, the points behind its film each still on a part;
  simplemore3, 2026-11-29), then `Builder.replace_selection(part)` (laid by
  `swap_place`), one undo group, counts `swapped`/`swap_refused`. Full's
  Replace (`_replace_from`, `_land_replace`) asks the same test, leaves such a
  part as it was in `Builder.air_left`, and `EditVerbs.replace` flashes and
  counts it ("— 1 would leave a part held by nothing"). The hold chooses the
  stack with `Builder.select_bricks` (one `selection_changed`, so one
  outline), the stickers on it with it (`Builder.films_on`); a sticker on a
  side, which `left_alone` calls tilted, refuses the lift. A drag from the hold runs Full's
  `EditVerbs.drag_start`, and the whole stack is chosen after
  (`counts.stack_lifted`); a left-alone rider refuses it (`lift_refused`, "A
  part on it is one Simple leaves as it is: Full moves them"). Simple's whole
  layer is built again on `NOTIFICATION_TRANSLATION_CHANGED`; tabs take 14,
  13 or 12 points on one or two rows (`_tab_fit`), the parts row 3 to 6 tiles
  (`_tile_count`), Turn/Copy/Delete a row up where one row overflows
  (`_acts_raised`), Save and Share fall back to their pictures.
- `simplemore2 probe` (`src/dev/simplemore2_probe.gd`, headless:
  `tools/probe.sh simplemore2_probe -- --headless-ok [--desktop] [--lang=de]`,
  `--case=words,like,refuse,rider,slope,stack,two,side,save`; windowed
  `PROBE_SIZE=390x844 tools/probe.sh simplemore2_probe -- --lang=de
  --pictures=DIR` and `PROBE_SIZE=1280x800 ... --desktop --lang=es` add 150%
  and pictures): every Simple control inside the window, no word cut, none
  over another, in en/de/fr/es from the start and after `Language.apply`
  mid-session; a 1 x 4 on two posts held, More like this with it first and
  1 x 2/1 x 6 near, the 1 x 2 refused "would stand on nothing", the 1 x 6
  swapped on its studs, one Undo back byte for byte; a 1 x 6 refused "No
  room" between two walls with them flashed, a 1 x 2 swapped; a rider on the
  end refusing the 1 x 2 "left in the air"; Slope 45 2 x 2 for 33 3 x 2; a
  three-high stack held by its bottom, dragged and laid on studs together,
  copied whole, each one Undo; a brick across two others left when one is
  held; a part on its side from Full on top refusing the lift; saved in
  Simple, opened in Full, Full's save byte for byte.
- `simplemore3 probe` (`src/dev/simplemore3_probe.gd`, extends smrev's;
  headless: `tools/probe.sh simplemore3_probe -- --headless-ok
  [--case=plates,family,full,chain,select,sticker]`): 1 x 4 plates laid at a
  plate's height (8 LDU: a part's origin is its top) on a 2 x 4, on the
  baseplate, beside a plate, under a 1 x 2 and put by the tray, each held
  before, swapped for 3666 and 3023b, held after, one Undo back; smrev's own
  plate laid a brick high held by nothing and refused "would stand on
  nothing"; a 1 x 4 plate's family, at least half swapped; Full's Replace
  (selection + `held_part` + `EditVerbs.replace`) refusing a 1 x 2 for a 1 x 4
  with a 1 x 1 under its end and a 1 x 2 for a 1 x 4 with a sticker on its
  side, the text unchanged, the line "held by nothing", a 1 x 6 that still
  holds them swapped; a plain 1 x 1 for an 87087 with a plate on its side
  stud swapped (the plate's back on its side a joint as Select by reads
  one); two 1 x 1s hanging one under the other both flashed; a hold on a
  40-high stack one `selection_changed`, 40 chosen; `select_bricks` skipping
  locked and repeated ids; a sticker on a 1 x 4's top lifted with it.
- `smrev probe` (`src/dev/smrev_probe.gd`, review smrev's attacks on Simple
  round 2, also run on pre261 where a swap is Full's Replace; headless
  `tools/probe.sh smrev_probe -- --headless-ok [--case=...]`, windowed
  `PROBE_SIZE=390x844 tools/probe.sh smrev_probe -- --case=time,holdcost`):
  swaps leaving a part under, by a side stud or a sticker in the air; every
  family member of a brick, plate and slope; stacks lifted, let go every way,
  copied, saved through someone else's file; the hold's frames on a 40-high
  stack.
- `start from a picture or a description in simple` (`src/ui/simple_start.gd`
  SimpleStart `plate_empty`/`describe_ready`/`take_picture`/`plan`/`_lay`/
  `describe`/`stop`/`_designed`, `src/ui/simple_layer.gd`
  `_show_offers`/`_lay_offers`/`open_describe`/`send_describe`/`landed`,
  `src/ui/chat_panel.gd` `ask_design`/`working`/`run_line`/`stop_run`/
  `last_run`; simplestart5, 2026-12-02; docs-site/simple.md#start,
  docs/SIMPLE_MORE.md rungs 9 and 10): on an empty plate (no part but the
  scenery) with the hand empty, the pills `simple_from_picture` and, while
  the person's own assistant can send (`describe_ready`, cached a second),
  `simple_describe` show at the model's foot by the tray (a row or a column,
  over the Undo row where none fits beside it; the line rises over them);
  gone the moment a part is chosen or put down, back when the plate is empty
  again. Start from a picture: PickImage (`undecoded`) from the press, the
  chooser shut says nothing; `plan` off the main thread (32 studs on the long
  side, short side to the nearest 8, centred cut, `Mosaic.make` mixed, no
  dither); the plate grown by `FloorLayer.put`, the plates laid a slice a
  frame (`FramePace` light) as top-level parts, input on the model refused
  while they go down and an Undo between slices taking back what was laid;
  one `Builder.record` step of removes plus the floor step, `last_laid`.
  Describe it: the `simple_describe_panel` across the top under Fit (not
  `simple_describe`, its button's name: a sibling of the same name came
  to the page as an @-name), made before the controls so its field
  joins the window (simplestart6), kept
  across a resize (made again only for a new size of interface or
  language), Enter or Build it sending once, `tidy_words`, 500 letters;
  `ChatPanel.ask_design` with sketches off on a fresh conversation;
  `SimpleStart.step` puts "Building it · " and the run's line on Simple's
  line; `simple_stop_run` presses the run's own Stop; at the end every
  actor's steps since it began folded to one (`Builder.fold_since`) and
  `last_design` built/stopped/failed/not started. `run_key`: brickify and
  ask_claude (kept in `SIMPLE_KEEPS`) open the two where shown, else say why.
- `simplestart5 probe` (`src/dev/simplestart5_probe.gd`; headless
  `tools/probe.sh simplestart5_probe -- --headless-ok [--desktop]`, a
  phone's layout by default; windowed with `--pictures=DIR` at
  `PROBE_SIZE=390x844`, `844x390`, `820x1180 ... --tablet` and
  `1280x800 ... --desktop`): Simple entered over the untouched car, the
  plate empty, Start from a picture offered, Describe it only with the
  assistant shown and something of the person's own to design with: their
  key (`OwnKey._this_visit`, written nowhere), another AI on its key
  (`ProviderSettings` who = key, `not_ready` empty), their own Claude Code
  or Copilot (`ChatPanel.designing_locally`); never with none, the
  assistant hidden, or another AI chosen with no key; each on
  the screen, a fingertip tall, clear of Undo, Redo, Save, Share, Fit and the
  tray; a 3001 chosen hides them, put down they stay gone, Undo brings them
  back; a 640 x 480 picture through `take_picture`: reading said on the
  line, laid in more than 50 plates on a 32 x 24 plate as one step, every
  plate acted on and on the plate's top, painted and built on from the tray,
  Undo twice back to the picture, once more to an empty 16 x 16 and the
  offers, Redo the same words; Describe it's field at the top (its foot over
  45% of the room), a fingertip tall, 501 letters refused with words; a
  black wall answered by a stand-in Messages API on ports 13810-13819
  (`submit_design`), designing, field shut, Stop shown, the line building,
  landed as one step and undone in one; a second run held at its request
  and stopped, the plate as it was; Ctrl+K opening the field, Ctrl+I over a
  part saying why. Its header names the windowed command first: probe.sh
  runs the first, and a picture asked of a headless run fails.
- `simplestart browser flow` (`tools/web/simplestart_flow.mjs`; against a
  local export behind `node tools/web/relay_server.mjs PORT
  --static=build/web` with `.env` loaded, or a preview with BW_BYPASS;
  `--picture=FILE`, run under `tools/release/live_db.sh`): at 390 by a
  finger in WebKit as an iPhone and in Chromium, as the checks' test
  account: Simple on the plate the studio opens with offers Start from a
  picture and not Describe it; the file chooser answered, the picture laid
  in plates, Undo back to the empty plate and the offer; a key pasted in
  Full's assistant (Anthropic answered in the page), Describe it offered
  in Simple, words typed, Build it held while pictured, the wall landed,
  Undo. Pictures `<engine>_390_<n>_<moment>.png`.
- `appwalk3 probe` (`src/dev/appwalk3_probe.gd`, extends smrev's; headless
  `tools/probe.sh appwalk3_probe -- --headless-ok [--case=roof,tabs]`,
  pictures `PROBE_SIZE=390x844 tools/probe.sh appwalk3_probe --
  --pictures=DIR`): "roof" in the parts search and in Simple's every slope
  answers with a 45 or 33 degree Slope Brick first (ROOF_TILES in
  PartSearch's NICKNAMES), two of 3039/3037/3038/3040b/3298 in the first six,
  never the Roof 6 x 8 x 9 Half Pyramid, which "roof 6 x 8 x 9" still finds;
  a tray tile chosen on Bricks let go of when Slopes is shown (chosen empty,
  Select), a slope chosen on Slopes kept when Slopes is pressed again, a
  roof taken from the sheet let go of when Bricks is shown, and a tap on the
  wall then picks the wall, puts nothing down and shows no ghost; a 2 x 4
  chosen, a roof found by words in Bricks' own More and dragged out onto
  the model: the tray turns to Slopes and the 2 x 4 is let go of (the
  let-go is in `SimpleLayer._rebuild`, so every path that changes the row
  shown takes it). On pre261 the roof and tabs checks fail (the walk's two
  frictions).
- `simplereview4 probe` (`src/dev/simplereview4_probe.gd` and
  `simplereview4t_probe.gd`, the fourth review's, headless: `tools/probe.sh
  simplereview4_probe -- --headless-ok --desktop`, phone without `--desktop`,
  `--tablet`; `--case=ctx,undo,unsaved,same,steps,carry,peer,hidden,session`):
  Full's whole context into Simple and back field by field; Undo and Redo
  across the switch byte for byte; Save after Simple byte for byte and beside
  the same act in Full; F1 steps, F2 hidden and F3 carry (part+bin,
  paste+bin) as simple4 fixed them; another window's edit under a ghost; a
  session's floor. `simplereview4t_probe` runs simplereview3's subedit, snap,
  locked and undomid by the layer's own calls (`--headless-ok`).
- `simple2 probe` (`src/dev/simple2_probe.gd`; `PROBE_SIZE=390x844
  tools/probe.sh simple2_probe -- --pictures=DIR`, `--tablet` at 820x1180,
  `--desktop` at 1280x800; `--case=offworld,fitone,movedoff,setaside,keys,fingers,header`):
  drops let go off the plate put nothing down and say why, a tap off it
  shows no ghost; Fit after one brick keeps the plate whole; a brick dragged
  off the plate goes back, no step, still chosen; Full's selection set aside
  in Simple and back in Full; Delete and Ctrl+D on what Simple chose; two
  fingers across the switch either way undo nothing, and after it a tap
  still chooses and two fingers tapped still undo; Full's
  header keeps Redo and every menu it had, Simple in More or "…", in
  en/de/fr/es. Runs on `simplereview2_probe`'s start (`_start`).
- `simple3 probe` (`src/dev/simple3_probe.gd`; `PROBE_SIZE=390x844
  tools/probe.sh simple3_probe -- --pictures=DIR`, `--desktop` at 1280x800,
  headless with `--headless-ok`; `--case=context,chosen,hover`): Full inside the
  sub-assembly with Half on the toolbar (so in the prefs), a 45 degree turn,
  Paint, the part in hand on its side, x-ray; in Simple the model's top
  (`place_group` ""), the banner away, the studs, a quarter turn, Select, no
  x-ray, the prefs still Half; a tray brick on a plain red one in the model,
  upright, joined; back in Full each setting as it was, inside the
  sub-assembly with its banner and x-ray, or (chosen) at the top with the
  part chosen in Simple selected. `hover` (a window only): the pointer on a
  part of a sub-assembly outlines what a click takes in Full, nothing in any
  of 40 frames into Simple, and the outline again back in Full with the
  pointer not moved.
- `simplereview3 probe` (`src/dev/simplereview3_probe.gd`;
  `PROBE_SIZE=390x844 tools/probe.sh simplereview3_probe -- --pictures=DIR`,
  `--desktop` at 1280x800; `--case=subedit,snap,locked,undomid,wayback`):
  simplereview3's T1-T4 and T6. A tray brick while Full edits inside a
  sub-assembly goes into the model, a tap selects it and a finger drags it,
  the sub-model's FILE saved as it came; Full's Half and Free give way to
  the studs; a locked part tapped says so; Undo by two fingers while a
  tap's ghost waits takes it down. wayback: 10030-1 and Orthanc in Full with
  a part selected inside a sub-assembly, the way into Simple and back frame
  by frame, none over 50 ms on a CPU, back inside it with its count. Its
  taps reach the layer only in a window: headless, subedit's tap and drag
  fail by the probe, not the app (simplereview3 FINDINGS T1).
- `simplep1 probe` (`src/dev/simplep1_probe.gd`; `PROBE_SIZE=390x844
  tools/probe.sh simplep1_probe -- --pictures=DIR`, `PROBE_SIZE=430x932`,
  `PROBE_SIZE=820x1180 ... --tablet`, `PROBE_SIZE=1280x800 ... --desktop
  --walks=0`): the layer's counts (5 groups, 6 shown, 12 colours, 30 parts
  in the library), 44-point targets on the screen, the tray under a third of
  it; a tray drag's ghost valid and over the finger, put down in the chosen
  colour on the stud grid and seated; let go over the tray and a second
  finger put nothing down; the big Undo and Redo byte for byte; one finger
  on nothing turns nothing and says so, a part taken 14 points off it, two
  fingers turn and zoom, Fit; tap then tap; the header's switch both ways,
  remembered, byte for byte; the sketch's 16 x 16 plate filling the room, a
  stud 12 points or more pinched out as far as it goes; a placed brick
  selected, dragged onto the studs, turned, copied, deleted, held (nothing),
  binned and undone; two- and three-finger taps; a model with a turned
  brick and a sub-assembly opened in Full, whole in Simple, its three said
  once and left alone. Then three newcomer walks (careful, hurried, tapper)
  placing a 10-brick house with no words (each group's tab tapped as
  needed), moving the round brick, then turning the roof's slope,
  recolouring a brick, deleting one (the hurried walker by the bin) and
  undoing it (the careful one's button, the others' two-finger tap): the
  fingers land with each walker's scatter, the ghost is looked at and put
  right unless the finger hides it, a wrong drop is fixed by a drag or by
  Undo found control by control; modelled seconds (Fitts's law, a = 0.10 s,
  b = 0.15 s, and a 1.35 s think, as `tools/bench/cadtask_klm.py`), drops
  that land wrong, camera moves not asked for and whether Undo was found,
  in `DIR/<size>_simple[_tablet].json` with a picture at each moment.
  `--lifts=0,32,56,80` walks each lift; `--full [--desktop]` pictures the
  studio in Full (the car and a new model), compared byte for byte with a
  tree without the layer.

## How to reach it

```sh
godot --path .                  # click places, right-click removes, left-drag boxes,
                                # right-drag turns the view, Cmd/Ctrl-Z undoes
godot --path . -- --model=models/car.ldr   # with a known model loaded
```

`,` lists every binding the app advertises — `controls_probe` presses all of them,
so that list and the behaviour cannot drift apart.

## How to check it

Static: `tools/check.sh` runs all of the below. `pyright` does not reach GDScript;
the only static check for this area is that the project parses.

Runtime:

```sh
# the real gestures, in a real window — this is the one that catches feel
# (a box let go over a column, whichever side it is: the parts bin's, on the
# left, on a first visit)
godot --path . --resolution 1400x900 --script src/dev/feel_probe.gd
# what a dragged box catches, which needs a camera with a viewport to project into
godot --path . --resolution 1200x800 --script src/dev/marquee_probe.gd
# a tooltip never takes a click meant for what is under it: stacked, in a
# dialog, in a menu, and every panel's tooltips over what they cover
# (-- --no-sweep for the stacks alone, a few minutes; the sweep is half an
# hour in software and its panels may cover each other: it says what the
# pointer was over where no tooltip came)
MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 1400x900x24" godot --path . \
  --resolution 1400x900 --script src/dev/tooltip_probe.gd
# a long hover text inside the window: Techniques for "door" and a part's
# tile, at 1280 x 800 and (PROBE_SIZE=390x844) as a phone is wide
tools/probe.sh tooltip_fit_probe
# several bricks worked on at once, and taken back at once
godot --headless --path . --script src/dev/select_probe.gd
# a part found in the Boutique Hotel: the list's pictures, a row clicked (57
# selected, framed, said), Select by, Part number or name… typed key by key
# ("blue 1x2 brick"; "3004" and Enter, and "no such part zzq", typed the moment
# Find is asked, the list still coming: every key the find's, the parts
# selected not painted or moved), Escape, look_at_model part=; then Orthanc's
# 1,074-piece row against Select all, longest frame (-- --no-time, --time-only,
# --rounds=N; on a base checkout only Select all). shots/findpart_*.png
tools/probe.sh find_part_probe
# Find on the Cat D11 (42131-1, 188 sub-models) opened as the Library opens
# it: "liftarm 1 x 5" and Enter (98), "11478" and Enter (49, all inside
# sub-models), a row clicked (14 black), a row clicked twice (35 yellow;
# on base 0: the second click went into the sub-model under the pointer).
# shots/findsub_*.png
tools/probe.sh find_submodels_probe
# the selection's outline round its silhouette, never over it, for one brick,
# a chain and Orthanc, through the cut and x-ray, and the hover's; its targets
# let go of at once when nothing is outlined, with no frame drawn; at 1x and
# at 2x (2800x1800 is the app at twice the pixels). Pictures in shots/outline/
MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 1400x900x24" godot --path . \
  --resolution 1400x900 --script src/dev/outline_probe.gd
MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 2800x1800x24" godot --path . \
  --resolution 2800x1800 --script src/dev/outline_probe.gd -- --tag=2x
# ...and in a browser, at 1x and 2x: a click's selection kept through 6 s with no
# input and drawn round, and standing still drawing nothing
node tools/web/outline_check.mjs --dir=build/web   # after tools/export.sh web, .env sourced
# what the outline costs a frame with all of Orthanc selected, still and turning,
# by the processor's time, against the same frames with nothing selected; and
# selecting all of it, by the main thread's time
MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 1400x900x24" godot --path . \
  --resolution 1400x900 --script src/dev/outline_cost_probe.gd
# what the model stands on: each floor saved and read back, one undo each, the
# model never moving; the first part on the grid floor and on none landing on
# the same studs as on a plate, stacking, standing up; the stud grid, a box,
# Fit and the cut-away with no plate; the plate made part of the model
# (counted, saved, the booklet's step 1, reopened with none under it) and back;
# a file's own plate; pictures on each floor. Pictures in shots/floor/
MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 1400x900x24" godot --path . \
  --resolution 1400x900 --script src/dev/floor_probe.gd
# ...and in a browser: View > Floor switched to none, grid and a 16 x 16, a part
# put down on each, Tan, and the plate made part of the model
PARTS_URL=http://127.0.0.1:8761/parts/ tools/export.sh web
python3 tools/web/serve.py build/web 8761 --parts assets/generated/parts &
node tools/web/floor_flow.mjs --url=http://127.0.0.1:8761/index.html --out=shots/floor_web
# building by hand as a person does (handbuild_probe until 12-11, retired by
# reds18: its sections are checked by typed_moves, pasteexact, handkeep,
# handkeep2, keys, keys3, swapfind, undotimeline, partsdock, mirror, steps3,
# palette, floor, columns, studio2 and handles; the seven only it checked were
# re-homed by reds19: Pattern's fence, ring and hose in grid, the seat offer in
# seat_offer, a turn where it stands, the lock, Snap's half stud, Ctrl-H's keys
# and the key strip in keys, under an overhang and onto a side stud in placing,
# Recent in partsdock, a typed tilt in studio3)
tools/probe.sh typed_moves_probe
tools/probe.sh handkeep_probe
tools/probe.sh keys_probe
tools/probe.sh grid_probe
tools/probe.sh seat_offer_probe
# what the ghost shows is where the part goes: each click sent as a browser
# sends one (the move fractional, the press cut to the whole pixel), 35 across
# a plate's edge, then a clip plate, a bar in its clip, a hinge, slopes, a pin
# in a hole and 8841-1's 4262s swung onto their axle; every put-down equal to
# its ghost. Pictures in shots/placing/ (-- only=edge|parts|balance)
MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 1400x900x24" godot --path . \
  --resolution 1400x900 --script src/dev/placing_probe.gd
# a door, a shutter and a pane each pointed onto its holder's hinge, shut where
# real sets have it, held by check_design and swung by Grab (seven pairs)
godot --headless --path . --script src/dev/door_probe.gd
# every part the CAD task's three sets have off the grid (39) put where the
# file has it through the interface: aimed and clicked, Hinge or X, Y, Z
# typed in Properties where the pointer cannot say it (-- only=5762|8643|8841)
MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 1400x900x24" godot --path . \
  --resolution 1400x900 --script src/dev/offgrid_probe.gd
# ...and in a browser: the ghost's pose (brickworksState.ghost_pose) against
# the part each click put down (.put); edge, parts, and 8841-1's file opened up
# to its plates and both put through the interface
PARTS_URL=x tools/export.sh web
python3 tools/web/serve.py build/web 8931 --parts assets/generated/parts --delay 0 &
node --env-file=.env tools/web/placing_flow.mjs --url=http://127.0.0.1:8931/ --out=shots/placing_web
# the assistant off: the first run on the parts bin with the model in view and
# its one button offering the assistant; nothing of AI by name or by text in
# the window, any menu, the menu on a part, Brick Art, Account, My collection,
# the tour, About, the keys list, the sign-in screen, Check stability, the
# parts list or Simulate; Ctrl+K inert; the connector held off; then the
# button pressed, everything back; off and on by clicks in Settings; and a
# build by hand to a step, the booklet, an LDraw file and a GLB. Pictures in
# shots/noai/. Again with --assistant=on, as /app?assistant=on: on, kept, its
# column open, no button
godot --path . --resolution 1280x800 --script src/dev/noai_probe.gd
godot --path . --resolution 1280x800 --script src/dev/noai_probe.gd -- --assistant=on
# ...and in a browser, against a local export and the deployment's functions,
# with .env sourced: the first visit, every word the window shows searched for
# AI (window.brickworksWords), the button pressed, Settings off by clicks, a
# build by hand to the booklet's tab and a downloaded LDraw file, the setting
# kept when the page is opened again; a fresh visitor at /app?assistant=on
# (on, column open, the parameter gone from the address, kept); and the
# relay's words to Claude when no tab is open (--relay)
tools/export.sh web
node tools/web/relay_server.mjs 8790 --static=build/web &
node tools/web/noai_flow.mjs --url=http://127.0.0.1:8790/index.html --relay --out=shots/noai_web
# the interface in German, French and Spanish: every menu row, tooltip, panel
# title, panel word, the keys sheet, Settings and the first build translated
# in each and drawn so; in German at 1280 x 720 every menu at most 25 rows and
# 60% high (or no taller than in English), the menu bar and every control the
# page asks for on the page, the widest toolbar tooltips wrapped inside the
# window; Find a command finding Save by its translated name; Deutsch chosen
# in Settings and kept in a run of its own; English again. --missing=FILE
# writes the words with no entry, as .po entries. Any probe in German:
# tools/probe.sh palette_probe --lang=de
tools/probe.sh languages_probe --shots=shots/languages --missing=shots/languages/missing.po
python3 tools/minitest.py tests/test_locale.py
# sub-assemblies and the model tree, at any window size: nothing over the
# model, and the tree opened by its header
godot --path . --resolution 1100x700 --script src/dev/assembly_probe.gd
# the model clear at every size and density, in a browser (fails on a build
# whose panels float over the model)
node tools/web/fit_check.mjs --url=<preview>/app --bypass=…
# sections on four real sets (21016-1 one model, 31025-1 its author's
# sub-models, 42093-1 Technic, 10179-1 big): suggestions cover the model,
# each connected and one piece by the build check alone, parts and weight
# adding up; accepted in one undo; broken out and put back to the bit, one
# undo each, the file written meanwhile unchanged; the exploded view moving
# nothing; suggest/evaluate/make/break out over MCP. --shots=DIR for the
# GPU's pictures (windowed, under xvfb-run)
godot --headless --path . --script src/dev/sections_probe.gd
MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 1400x900x24" godot --path . \
  --resolution 1400x900 --script src/dev/sections_probe.gd -- --shots=shots/sections
# the bytes Save writes with a section broken out, against Save with it put
# back, before it came out and undone home, on 31025-1, 42093-1, 10179-1
# and 21016-1: all one file (each kept in --keep=DIR to diff). Red, a copy at
# home missing the file's sub-model names framed every copy anew: 5,312 of
# 10179-1's lines rewritten, every part where it was (greenreds2)
tools/probe.sh sectionsave_probe [--sets=31025-1.mpd,...] [--keep=DIR]
# every other reader of the model as built, with a section out against put
# back: the paced plan (model bar Save, File > Export, .io, Share, Tested),
# the one-frame plan and its kept numbers, the model's size, a 3D file, the
# booklet's layout, the build video, the autosave reopened, and Copy (the
# clipboard, its frames, Carry.as_file, another tab's whole_text); red on
# pre261 before sectout (F1: 42093-1's paced plan 115 steps for 110; F2:
# 10179-1's 183 section parts copied pulled away). --phase=shared,writes,
# edits,clip,cost
tools/probe.sh sectreview_probe [--phase=writes,clip] [--keep=DIR]
# two out at once, one inside a sub-model, edits made while out (a part
# moved, added, deleted and undone, duplicated, the whole section slid on)
# and Copy, each against put back; cf3_cars' two car copies out in either
# order write wing.ldr's light and view in its own frame (red before
# sectfix: 180 LDU off once two moved before the window's follow ran, as
# Put back all does); 21016-1's Base then Middle out go back in that order
# (red: Middle refused, Base's studs where it goes). cost (by hand, the
# box's load times it): Orthanc's of_model and copy_paced with one out
# within 1.2x of none out (sectout's twins: 214 ms against 23)
tools/probe.sh sectrev2_probe [--phase=two,nested,edits,clip,cars,order,cost] [--keep=DIR]
# ...and in a browser, by clicks and keys on 21016-1: suggested, renamed,
# split, merged, accepted, evaluated, Y out and back, undone and redone,
# Shift+Y apart and together
node tools/web/sections_flow.mjs --url=<preview>/app --bypass=… --out=shots/sections_web
# Suggest sections on the Wizard's Tower under 3 s of its own, each try
# suggesting what the first did, and on 10179-1, 42093-1 and 31025-1;
# --into=DIR writes each model's sections and plan, to diff against
# another checkout's
godot --headless --path . --script src/dev/sections_cost_probe.gd
# Replace all of the Wizard's Tower with a 2 x 4 from the menu, its longest
# frame under 100 ms of its own, each try saving what the first did, each
# undo the file before it; --into=DIR writes the save and the status words,
# to diff against another checkout's
MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 1400x900x24" godot --path . \
  --resolution 1400x900 --script src/dev/replace_cost_probe.gd
# undo belongs to the model it was recorded against
godot --headless --path . --script src/dev/history_probe.gd
# an undo puts back what was taken and nothing more: count, scenery, the
# parts in order and a save byte for byte, on the house, its own plate, Orthanc
godot --headless --path . --script src/dev/undo_count_probe.gd
# where a brick lands when you point at a stud
godot --headless --path . --script src/dev/snap_probe.gd
# Technic by hand: a pin into a hole, an axle through a beam with a gear on
# it, a beam onto two pins, a clip on a bar, a clip on 2540's handle (room
# with its plate out, up or down, not into the plate) and a bar in a clip,
# each aimed at, clicked, joined, and passed by check_design; the same pin a
# stud off and the same clip or bar 2 LDU off the line refused by both. And
# cones (3942c, 4589, 59900), a round plate and a dome 2 x 2 on a cone's or
# round plate's stud, clicked, dragged, swapped in, stood on by a figure and
# sent over MCP, each at the stud's stop to 0.01 LDU
godot --headless --path . --script src/dev/technic_hand_probe.gd
# a pneumatic tube laid by clicking two pin holes, bent by a dragged ball,
# refused past its bend, undone; Pose offering the laid tube no slider; a chain
# round two gears by two clicks; saved, reopened and reshaped from its pieces.
# Pictures in shots/flex/
MESA_VK_WSI_DEBUG=sw xvfb-run -a godot --path . --resolution 1400x900 --script src/dev/flex_ui_probe.gd
# the hose tool's panel beside the model, over no pin hole or gear at any of
# 24 views, a chain laid by two clicks, a zoomed-in model kept in sight.
# Pictures in shots/flex_room/
bash tools/probe.sh flex_room_probe; PROBE_SIZE=1400x900 bash tools/probe.sh flex_room_probe
# Motions, Colour the hidden parts and Stress's legend beside the model, over
# no part at any of 24 views, the part furthest left reached by a click, a
# zoomed-in model kept in sight. Pictures in shots/panel_room/
bash tools/probe.sh panel_room_probe; PROBE_SIZE=1400x900 bash tools/probe.sh panel_room_probe
# a band from the bin round two wedge belt wheels and three, within 1 LDU of
# the tangents and arcs by hand; turned and tilted; following a wheel nudged;
# a spring stretched 4 to 6 studs keeping its turns; a shock; saved and opened,
# there and by a fresh app (a second process, nothing built or kept).
# Pictures and the saved file in shots/springs/
bash tools/probe.sh springs_probe; PROBE_SIZE=1280x720 bash tools/probe.sh springs_probe
# ball joints by hand: every ball in its socket the stability reads in the
# real sets' files (src/dev/balljoints_real.json, written by
# src/dev/balljoints_scan.gd) seated by hand both ways round, the socket held
# onto the ball and the ball onto the socket, T and R for a link's other end
# or a turn with room, the rest of the set's turn by a drag about the ball:
# at the set's place and turn to 0.01 LDU and 0.1° (1,109 of 1,111; the two
# 9396-1 links whose own file meets past the ball's round, which
# check_design refuses, counted apart). Eleven catalogue pairs the same, at
# a turn check_design builds; f1's arm and a
# Technic socket turned 30° about two axes by the rotate handle's rings, which
# stand on the ball's centre; R about the ball's own line; Pose's three turns
# of a sub-assembly on a ball; move_part raising f1's arm 30° about its ball.
# --only=real|catalogue|turn|pose|session runs one part; --only=real
# --set=NAME the joints of those sets, each refusal said
bash tools/probe.sh balljoints_probe
# the picture: 3730 in hand aimed at f1's towball, then seated, in
# shots/balljoints/1280x720/
~/.claude/claude-core/bin/gpu env MESA_VK_WSI_DEBUG=sw xvfb-run -a --server-args="-screen 0 1280x720x24" godot --path . --resolution 1280x720 --script src/dev/balljoints_probe.gd -- --only=picture --picture
# on by the joint it was picked up by: 20 parts with joints on more than one
# face, each stood in the model and picked up by each of its joints, by X and
# by a Select drag, aimed at a target that takes that joint and put down: the
# joint held lands on the target's to 0.01 LDU. Run first on today's code
# with --out=DIR (the gap: which joint each went on by), then on the change
# with --bin-was=DIR/bin.json: the same parts from the bin seat as today's did
bash tools/probe.sh grabseat_probe
# a pose that holds its own weight: the table as the code reads it; arms built
# on a Technic ball and a friction pin weighed against the hand's sum within 1%
# (holds, may droop, droops); a small ball and a click hinge named, not
# weighed; 11 real sets hold at the box's pose, 6 more named; in the app the
# droop marked with its share in Check stability, pose_model and Pose (the
# pin's row), gone once swung up 60°
bash tools/probe.sh posehold_probe
# a joint locked: a minifig's knee, a Technic hinge and a sliding axle, each
# locked (its row's Lock, pose_model lock=true), refused by name through a drag
# of either part, Grab, R, a handle, Simulate, move_part and pose_model; saved,
# reopened, edited elsewhere and undone byte for byte; unlocked, each moves;
# then the review's cases: Together both ways, saved broken out (the lock and
# a motion's joints), move_part to=, a copy of three, a lock of absent parts
bash tools/probe.sh jointlock_probe
# the lock's work a frame on Orthanc, each act under 16 ms
bash tools/probe.sh jointlock_time_probe
```

Proves it when: each exits 0 with no `FAIL` line, and ends on its sentence —
`snap` says "hand placement lands where the assistant would put it",
`springs` says "springs: bands round two wheels and three, ...",
`flex_room` says "flex room: the hose tool's panel is beside the model and over
none of it", `panel_room` says "panel room: Motions, Colour the hidden parts,
Stress's legend beside the model and over none of it" (look at `shots/flex_room/*.png`: the panel in a dark column at the
left, the gears and bricks to its right),
`technic_hand` says "by hand: a pin into a hole, ... and check_design agrees",
`grabseat` says "grabseat: passed" (the gap run on code without a grip says
"grabseat: gap run done" and fails nothing),
`posehold` says "posehold: each friction joint weighed against its kind's
measured hold, ..." (exit 0, no `FAIL`),
`jointlock` says "jointlock: each joint locked held through a drag of either
part, ..." (exit 0, no `FAIL`), `jointlock_time` says "jointlock_time: on
Orthanc no frame does more than 16 ms of the lock's work",
`balljoints` says "balljoints: a ball joint is seated by hand as the real sets
seat it, ..." (look at `shots/balljoints/1280x720/2_seated.png`: the red
socket plate on the towball out in front of the grey stand, lined up),
`typed_moves` says "typed moves: every check passed", `keys` says "keys probe:
all checks passed", `grid` says "grid probe: a block of copies in one dialog
...", `seat_offer` says "seat_offer probe: an old model's loose parts offered,
seated in a click, one undo back", `outline` says
"a selection is drawn as a line round its silhouette, never over it, ..." (look
at `shots/outline/<tag>/*.png`: a thin yellow line hugging each selection, the
chain's inner edge too, no box anywhere). Look at `shots/typed/*.png`,
`shots/grid/fence_after_*.png` and `ring_after_*.png` (12 posts in a row, 16
turntables in a ring), `shots/seat_offer/seat_offer.png` (the Loose parts
question saying how many, of a model headed "0 Author: Brickworks" as every
save before 2026-10-10 was), `shots/seat_offer/someone_elses.png` (the same
parts in a file someone else wrote: no question, the parts as the file put
them; looseask, uxplan15 F2: the official 10179-1.mpd was asked),
`shots/seat_offer/no_author_0.png` and `no_author_1.png` (their file with no
Author line, written afresh by a Save, gains none in any sub-model, and
opened again is asked nothing: LdrModel.author is the main model's head's
alone, every reader's, ModelStore._with_header; the looseask review's F2),
and an older build's whole write of such a file, its sub-models headed
"0 Author: Brickworks", kept byte for byte and written afresh with its
header once and those lines kept (the recheck's NEW 1)
and keys' `--shots=DIR` pictures (`turned_in_place`,
`key_strip`) too. In a browser, the deploy's `fit_check.mjs` finds New
and Save on the toolbar at every size, and on a preview

```sh
node tools/web/technic_flow.mjs --url=<preview>/app --bypass=$VERCEL_BYPASS   # .env sourced
```

builds two beams joined by pins, an axle through the upper one with a gear
on its top, and a bar in a hollow stud with a clip on it, every part aimed
at its connector and clicked, and ends "technic flow (1x): two beams joined
by pins, an axle with a gear and a clip on a bar, built by hand" with
pictures in `shots/technic_web/` (2026-10-12: 33 checks, nine parts,
"stands up").
and Save on the toolbar at every size, and nothing over the model: each case
prints "nothing over the model (model [x,y,w,h], 96 points, columns turns, N%
of the width)", and the pictures in its `--out` show the columns.

For the scene itself, launch it and read the brick count in the status bar: with
`--model=models/car.ldr` it is 61 parts, which is what
`godot --headless --path . -- --model=models/car.ldr --out=/tmp/car.ldr` writes.

## Gotchas

- **A windowed probe needs a display.** `feel` and `marquee` cannot run headless:
  the preview is drawn by a SubViewport and what a box catches depends on where
  each brick lands on screen.
- **The ghost aims at the event, not the cursor.** `_refresh_preview(at)` takes
  the position from the event being handled. A probe that synthesises a click
  without moving the real mouse used to place the brick wherever the OS cursor
  happened to be.
- **Clicks need the preview settled.** `feel_probe` waits for
  `_builder.hovered_brick() != 0` after `hide_preview()` rather than counting
  frames; counting frames passed on a fast machine and failed on a slow one.
- **The baseplate is scenery, not model.** `_lay_baseplate()` removes the previous
  scenery bricks as well as forgetting them. It once only forgot them, and a
  stale baseplate blocked every edit underneath it.
- ~15–20s of catalogue loading before anything appears. Not a hang.
- **The system clipboard is the person's.** `typed_moves_probe` and
  `radial_menu_probe` copy, which writes LDraw to it, and neither puts back what
  was there (handbuild_probe did, until 12-11). tools/probe.sh runs them under
  Xvfb, whose clipboard is its own; run by hand on a real desktop they replace
  the person's.
- **A connector is aimed at by the pointer's line, not by the lattice.** A
  hole is empty in the cover, so a line looking down it meets nothing, or
  the baseplate behind; the hole is found by its distance from the line
  (`JointSnap.aimed_at`), limited to a little past whatever the line did
  meet. Hidden parts' connectors are skipped as their cells are.
- **Connector conventions differ by kind, so the pose reads the part.** A
  pin's connector is at its collar, an axle's at each tip (3705) but an
  axle pin's at its collar (3749), a pin hole's at its middle, 6632's axle
  hole at its face. `JointSnap.ends_of` takes a hole's depth from its own
  bores (a pin hole is a bore 6 across with an 8 counterbore at each mouth)
  or the part's thickness through it, and whether a male end is a collar or
  a tip from how far the part goes on past it.
- **A plate with a handle (2540) takes no clip, by hand or by check_design.**
  Its cover fills the loop of the handle, as `fill_cavities` fills any hole
  running upright, so a clip round that bar overlaps it outside the round.
  A free bar (30374 in a 3062b's hollow stud, or in a clip) takes one.
- **New `class_name` files need `godot --headless --path . --import --quit`** before
  a probe can name them; a checkout's class cache is only refreshed by an import.


### Gears put in mesh by hand

`tools/probe.sh gear_mesh_probe`: each gear pair is pointed onto its axles the way the editor places it, the second seats where it meshes (GearMesh, src/assembly/gear_mesh.gd), and Grab turns one: the other turns at the teeth's ratio. Spur 8/12/16/20/24/36/40, double bevels at right angles, a worm with a 24, a 24 in a crossblock. Fails on a build before gears186 (34 of 42), passes after; ends "gear_mesh probe:" with its count.

### Train tracks end to end

`tools/probe.sh tracks_probe` (and `PROBE_SIZE=1400x900`): a 9V curve dragged from the bin to within 12 px of a 9V straight's free end joins it in one drag, ends within 0.5 LDU and facing within 0.1 degree; R on the curve in hand over a free end puts its other end to the joint; two 12V curves joined get the sleeper their joint needs, and one undo takes both off; sixteen curves by sixteen clicks close a circle within 1 LDU; a session's oval of 16 curves and 4 straights in two calls (clear_model, submit_design with `attach: {to: "t3.track[1]", by: "track[0]"}`). The ends come from `assets/ldraw/track_ends.json` (TrackSnap, src/assembly/track_snap.gd; `tools/track_ends.py check`), read by the probe on its own, so a build without the joints fails each bar line and says by how much. Pictures in shots/tracks/<size>/.

### Sound and touch

`tools/probe.sh feel_audio_probe --sounds=DIR` (headless, on main.tscn, the mixer heard through an AudioEffectCapture on the master bus): the bank made in idle frames, no frame over 4 ms, none silent; a brick put down by its ghost, lifted, a click with nowhere to go, R on the part in hand, Undo, Redo, Save and Next step each say their event and play its sound in the same frame within 1 ms, and the mixer is not silent after; 20 snaps none alike; each kind off, the mute and the volume at 0 play nothing; 100 snaps one a frame within 4 voices and 16 ms; a phone (Phone._on = 1) buzzes a tap, two and a tick, a desktop never; the model's sha256 the same with sound on and off. DIR/sounds.wav holds the sounds in turn. `tools/probe.sh sound_settings_probe --pictures=DIR` (and `PROBE_SIZE=390x844 ... --phone`): Settings' link, the page, a kind and Sound pressed off, Back, the status line's speaker; pictures settings_W, sound_W, speaker_W.

In a browser: `tools/web/buildsound_flow.mjs` on a local export's relay (its header): no AudioContext before the first press, one running after it with the 35 sounds made into buffers, Settings' Lifting a part off and on plays on the page and reaches the speakers (an AnalyserNode on the destination), a part clicked down plays its snap; at 390 x 844 a tap on Parts snapping on buzzes [12] (navigator.vibrate stood in for).

### The system's words, sizes and themes (uxfixC, 12-08)

- `app words probe`: `tools/probe.sh app_words_probe --headless`. One name for a part
  (`PartWords.shown`: LDraw's, tidied, sizes as builders write them, "Brick 2×4", in the language in use; a
  tile drops its brackets, `PartsBin.tile_name`), one for a colour (`PartWords.colour_shown`; LEGO's own only as
  "LEGO® name: …" in the inspector's tooltip), the colours' act "All colours" everywhere, the parts browser's
  search naming the whole catalogue (`PartsDock.catalogue_count`, the site's 28,548) and the line under it two
  numbers that add up to it ("10,466 parts · 18,082 more: prints, versions and older parts"). Settings' list
  marks only the section shown (`BwSegmented.press_only`: a ButtonGroup keeps one pressed only for a press). It
  reads every word under the window in five states and every command's,
  and fails on an unfilled `{token}`, a size written apart, a second spelling of a part or colour of the model,
  or a count on the colours' act. A new string that names a part goes through `PartWords.shown`.
  Since words2 (12-08) it also reads the MCP tools' answers a session tells a person from (parts_list,
  selection, search_parts, find_parts_like, weakest_joints, list_motions, in_view, booklet_page, look_at_model,
  where_to_attach) and the Stress, Weak joints, Stability and My sets panels, and fails on LDraw's padding
  ("Brick  2 x  4") or marks ("=Tile") too: 144 faults at bd4d67b45, 0 after. A count before a part is
  "4 × 3024", never "4 x 3024". `tests/test_one_part_name.py` (108 at bd4d67b45, 0 after) reads the code
  behind the rest: a PartInfo's
  `.name` read raw outside the data uses it lists (a search, a kind told by its words, a file) is a second
  spelling; words go through `PartWords.english` (in a sentence the app translates whole, or the AI reads) or
  `PartWords.shown` (a name alone). `Inventory._tidy` is gone; the site's twin is `tidy` in `api/_parts.js`
  and a pin's "the 2×4 brick" is `PinPlace.part_said` and `partSaid` in `web/card.js`.
- `modelsteps probe`: `tools/probe.sh modelsteps_probe -- --pictures=DIR` (1440 x 900; `PROBE_SIZE=390x844
  ... -- --phone` the Parts sheet's tabs): the Model and Steps tabs a builder works from (uxfixG, uxaudit4 #6).
  An empty model's one line; the car's kinds a row each with picture, count, eye and lock, a row selecting
  them, the view's selection lighting them; Steps' rows with the booklet's picture and the parts' pictures, a
  press showing the timeline there with its row lit, stepping on lighting the next; 10194-1's 86 rows opening
  in under 100 ms (worked out ahead as it opens); a phone's rows 44 points at least.
- `cadfix probe`: `tools/probe.sh cadfix_probe [-- --cases=doors,tile,move,wash,simulate]` (headless, the
  corner shop; cadfixA, uxaudit14 #1 #2 #3 #4 #7): J on door and frame says the frame is selected with it and
  moves nothing; J on the door alone swings it on its labelled hinge, one step; a 1 x 1 brick stood in its way
  is named and lit; the Hinge tool outlines the door and not its frame; a 3070b on one stud swivels while the
  pointer circles over it (`GrabDrag.pulls_off`), and dragged three studs is pulled off, carried and put down
  square in one step; Move on, the selected part pressed off its arrows and dragged is carried, the view
  unturned; a second after a door dragged on its hinge is let go nothing is tinted and the balance mark is
  gone (`GrabDrag._keep` clears it); Simulate names the door, says J or the Hinge tool, and Play is not offered.
  `finger` (the app made again in a tablet's layout): a 1 x 1 plate and the door tapped and dragged by a
  finger that pauses 8 px on while the radial ring arms; the ring, put away for the part taken, hands the
  finger back (`BwRadialMenu.cancel(true)`, `Main._radial_armed`), so the part follows and is kept on the lift.
- `the hand in the model in a browser` (`tools/web/cadhand_flow.mjs`, preview check `cadhand`): the corner
  shop at 1024 by the mouse and at 1180 by a finger (`brickworksState.chosen`, `.tinted`, `.ghost`): a 1 x 1
  tile dragged 74 px carried and put down square a stud or more away; a part on its joint let go, nothing
  tinted a second after; Move's press on the selected part carries it (in hand mid-drag) and the view keeps
  its yaw and pitch; a finger's drag carries a part drawn under it and puts it down where it lifts, one step.
- `uxfixc probe`: `PROBE_SIZE=1440x900 tools/probe.sh uxfixc_probe -- --pictures=DIR`: the theme's three ways in,
  the bell's count, the cube's row, a name question's first state, Versions and a short Parts list hugging what
  they hold (`VersionsDialog` sizes its list by its rows, `InventoryPanel.LIST_MOST` caps the Parts list's).
- `more as feature tiles` (`src/core/commands.gd` `MORE_FEATURES`/`more_faults`/`more_map`, `src/ui/phone_shell.gd`
  `_fill_more`/`_fill_tiles`/`_fill_feature`, `Sheet.add_tile`/`show_back`/`say_why`; uxfixI 2026-12-09, uxaudit5 item 4):
  on every touch screen More is a grid of the app's features, a picture over a word, three or more across
  (`phone_tile_<key>`; one command's tile also `phone_quick_<command>`, Settings and Account also
  `phone_sheet_more_settings`/`_account`). A tile of one command runs it (`Commands.more_runs`); the others open
  their own sheet in More's place, titled with the feature, a back chevron (`phone_sheet_more_back`), their rows
  `phone_row_<command>`; a greyed row is one line and says its reason on the status line when tapped. The page is
  told `more` (the feature shown) and, while the grid shows, `more_map` (command -> tile) in the Phone state, so
  a browser check taps its way to a row (phone_flow, tablet_flow, dialogs_flow, phonewalk_flow, devicewalk_flow).
  The top bar's menu button is menu.svg at every touch size (`app_menu`, no `app_home` on a touch screen).
  `tests/test_commands.py` and `Commands.more_faults` hold every touch menu item to one tile (or `MORE_LEFT_OUT`).
  Checked by `phonemore probe` (`--pictures=DIR`; 390x844, PROBE_SIZE 844x390 and 1180x820).
- `a phone on its side` (`src/ui/phone_shell.gd` `_sheet`/`side_across`/`strip_rect`/`IDLE_TIP_KEY`,
  `src/ui/parts_dock.gd` `fold_filters`, `src/ui/shell_prefs.gd` `used`; uxfixI 2026-12-09, uxaudit5 item 5):
  every sheet from the left, down to the screen's foot, 344 points across (`SIDE_PHONE`, three columns of parts);
  the status line under the model alone; the chips folded into one filter button beside the search
  (`parts_filter`, its words the place or kind shown, opening the places and kinds), the count line only for an
  empty list's reason, tiles a shorter picture over the name alone (`TILE_WORDS_FOLDED`), two rows in sight.
  The status line's first hint at rest goes for good once a part is picked or selected (every touch size).
  Checked by `PROBE_SIZE=844x390 tools/probe.sh phonemore_probe`.
