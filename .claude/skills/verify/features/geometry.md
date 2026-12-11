# Geometry

Whether a brick here is the size of a brick in your hand, and whether two of them
can occupy the same millimetre.

<!-- covers: lib:occupancy lattice, lib:sideways building, lib:angled sections, lib:turned any way on hinges, lib:shells of hinged panels, lib:stability, lib:balance, ui:balance readout, lib:round joints, lib:flexible parts along a path, lib:mechanisms, lib:motors run by their cables, lib:axles and gears on a line, ui:simulate mechanism, cli:telescope probe, cli:audit connections in real sets, lib:gear ratio search, ui:colour the hidden parts, lib:parts seen from outside, cli:audit hidden colours in real sets -->

## Sub-features

- `occupancy lattice`: every part is a set of 2 LDU cells, **stored as the boxes
  those cells came from**. `BrickLattice` keeps six ints per box, a coarse
  two-stud bucket index, and an exact box-overlap test. A part is in every
  bucket its bound reaches (`_into_buckets`), not found box by box: whoever
  reads a bucket tests the boxes, and a Technic part's hundreds of boxes made
  putting in and letting go most of a millisecond. A ray is marched only
  through the box round everything ever put in (`_extent`), so a line from the
  eye no longer walks the air cell by cell, up to 20,000 of them on a miss. An ordinary brick is one
  box; a Technic beam is 36. A stud is 20 LDU
  across (10 cells), a plate 8 LDU tall (4 cells), a brick three plates. A
  placement names its lowest-leftmost-backmost cell, across and deep of the
  whole studs it stands on. A part's boxes are counted from its origin's cell;
  for a square part placed off the lattice (a minifigure's) that sits up to a
  cell below the part, so `Builder.boxes_for` and `Stability` keep such a cover
  inside the part's own box, rounded out (`BrickLattice.within`) — it only
  ever drops cells the part is not in (a flipper on a plate read as in it).
  Turned covers stay rounded out all round: tipped sections find what they
  lean on by them (`section_probe` fails if they are cut back too). So a
  turned part's cover holds its own studs' tips as well as the part on them,
  and a tip is read past its own part (`BrickLattice.brick_but`), in the
  check's support and its piece count alike: read as in nothing, a 1 x 1 tile
  on a chamfered wing (41769b, no exact shape) in a ball's strip turned 210
  degrees was refused as not held (`turned_tips_probe` lays that ball).
  The piece count joins the very stud pairs support read
  (`Assistant._join_studs`, `Joints.studs_in`), a stud up a hollow too: with a
  copy of the rule of its own, 10179-1's loudhailer on a stud was held and a
  piece of its own, and `sections_probe` failed 3 of its sections (checks267).
  A turned cover is a box a row of cells, hundreds of them (42112's mixer
  drum, a part its file carries, is 23,309), so what two covers meet is not
  asked pair by pair (`_overlaps_pairwise`, kept as the reference): past a few
  dozen pairs only the boxes where the two bounds meet are taken
  (`_overlaps_within`), and a brick of more than `ROWS_FROM` boxes is laid out
  by the rows of cells (y, z) it covers when it is put in (`_rows`), so a box
  asks only the rows it covers (`blockers_boxes`, `collides_boxes`,
  `brick_at`); a stretched cover (a file's turns written to five places) is
  worked out once per part and basis and shifted, as a turned one is
  (`Builder.boxes_for`). Same answers, to the box: `turned_probe` checks them
  against every pair. 42112's audit was 998 s at 7970de9 and is 51 s (some 13
  of them the check, the rest opening it), 75144's 729 s and 23, 42066's 287 s
  and 30, at load 40.
- `sideways building`: a part can be held by a stud that does not point up —
  `face` (up/down/±x/±z) × `rot` (quarter turns) gives 24 orientations, and the
  occupied cells are recomputed for each. A placement names its cover's corner,
  and a cover is not always the part: on its side a wedge plate's is pulled in
  a cell at its cut end, and the 2 x 2 wedge (24299/24307) is 38 LDU across, so
  a wedge laid by its corner stands two LDU off the plate beside it. A blade
  (`Assistant._by_its_body`) seats its wedges by their mesh's bounds instead;
  `patterns_probe`'s blades have no slit between parts.
- `angled sections`: a sub-assembly built square and then carried at an angle.
  `sections: [{name,x,y,z,axis,degrees}]` plus a `section` field on a brick.
  Collision inside a section is checked in the section's own square frame;
  everything else is checked against the turned cells with a 15-axis separating
  axis test. `cells_for_turned` works out the axes once per box and, since the
  touching cells along any line are one run, finds each row's ends from the
  slabs and settles them with the exact test — every cell of the bounding box
  used to be tested, with the axes rebuilt each time, and an Orthanc of a
  thousand angled bricks took 185 s to place on the app's only thread (its
  looks timed out); 9.5 s now. `turned_probe` checks the cells are identical to
  the old way's over 300 random turned boxes, and quicker (14.3 s to 0.84 s).
  A turned cover as boxes (`BrickLattice.boxes_for_turned`, what the lattice
  keeps) is worked out a line of cells along x at a time (`_runs_of_box`,
  each slab axis once a turn, `_slabs_of`), and a cell within 0.01 of
  touching asked exactly, not cell by cell and then merged (Grab 15,
  MECHANISMS §25: a gear 40's cover was 57 of a coasted flywheel's 60 ms
  keep). `turned_probe` holds it to `compress(cells_for_turned(...))` over
  428 real parts' turns: the same boxes in the same order, 24.1 s against
  7.2. A cover worked out ahead with its bound and rows
  (`BrickLattice.cover_for`, on a worker) goes in by `occupy_moved`.
  A cover asked only where another part's boxes are (`BrickLattice.TurnedCover`,
  `Builder.turned_cover`; the grab's room test, MECHANISMS §15): each cover box
  against each box by the separating axis test, the cells asked as
  `cells_for_turned` asks them within 0.01 of a cell of touching. `turned_probe`
  holds it to the whole cover over 1,800 random parts and boxes (beside, into,
  against a face): the same answer each time, about 40 times quicker.
- `turned any way on hinges` (`src/ai/hinges.gd`, `Section` in
  `src/ai/assistant.gd`): a section turns yaw, then pitch, then roll (its +z
  the nose: yaw swings it to +x, pitch lifts it, roll lifts its +x side), or
  about any axis (`line`); is built `within` another, whose frame it rides;
  and repeats round a centre (`around`, a `yaw` step per copy, children
  copied with it). A single part's yaw/pitch/roll makes it a section of one
  (`_turned_parts`), and edit_model's `turn` turns named bricks about their
  middle, as the inspector's Turn/Tilt/Roll do (`Builder.turn_selection_basis`).
  `hinge: "tilting" | "clip" | "click"` lays both halves (`_lay_hinge`): the
  base where x, y, z say, in the parent's frame — in a frame of its own,
  `<name> hinge`, turned by the yaw about its first stud, when the yaw is off
  the square — and the top in the section, the line read off the parts'
  shaft/bore or finger/fork records (`Hinges.line_of`); "click" is offered
  only where the catalogue's 44302/44301 carry finger records. The check holds
  a leaning section only through a Joints pair with a part outside it
  (`leaning on nothing` otherwise), says a hinge asked to tip two ways, and
  reads two-axis turned bricks from a file back into a section (`_adopted`).
  `hinged_panels_probe`: two- and three-axis turns, a part turned alone,
  within, round a centre, a panel on each hinge at three yaw/pitch pairs, a
  part turned about the upright on studs (below), the shells (below), four
  sideways skins on side studs, an edit saying only a new pitch, and a part
  tipped by the window read back tipped. A `shape` dome or ellipsoid 12 studs
  across or more is answered with a nudge to the `shell` pattern (under 20,
  to the smooth dome; past 32, to skins), and a loft, revolve or extruded
  profile ten long and rounded with one to skins
  (`Assistant._round_by_panels`). A part turned off the square about the
  upright, standing (or a section's part resting) on studs from a part not
  turned with it, is refused "off its studs" unless each stud under it lands
  in a socket (`Assistant._note_turned_studs`): a 2 x 4 or 1 x 2 turned 30
  degrees on a plate is refused, the 1 x 2 on a round plate's stud, a
  jumper's centre stud or hung under a round plate holds, and a quarter turn
  holds as before. A part turning on its own shaft or bore (a turntable's
  top) is held by that (`Assistant._swivels`); `techniques_probe`'s corner
  on a turntable stood on a floor was refused without it. Only the turned
  part's underside is asked. The prism pattern's sections are judged as any
  other: it lays tiles under its turned walls on its plinth and ledges, and
  under its horns on its summit (`Assistant._smooth_under_turned`), and
  `dress_probe` opens a saved tower again and finds none off its studs.
  The quarter turns are exact (`Section.exact`) and frames lose their float
  dust (`Section.dusted`): a skin on side studs read a ten-millionth of a
  stud off was rasterised a cell away and called adrift.
  A section said `swivel: true` turns about the middle of its first stud, not
  its corner (`Section.swivel`, `Section.own`): a gate on a 1 x 1 round plate
  swings with the plate on its stud; a yaw-only section refused for an overlap
  is told to say it. The tilting hinge's 95 degrees is its own top meeting its
  base (MECHANISMS §35); past it the refusal offers hinge "clip", which turns
  past 95 until its plates meet. `swing_probe`: the gate at 90, -90 and 45,
  the hint without swivel, tilting 60/95 stand and 100/120 refused, click on
  its clicks to 90, the clip's furthest turn (120 for a plate on its plate).
  A plant a design puts down (catalogue category Plant) is seated by its hole
  from as far as a stud across (`ExactCheck.FAR_SEAT_REACH`, `far_seat`; up or
  down no further than any part), where other parts seat within 8 LDU: written
  by its box's corner a 2423's hole lands a stud off. `foliage_probe`: 10197's
  leaf tree (bar through round bricks, leaves at 30 degrees) passes opened and
  as a design; the leaf written a stud off is seated on its trunk and passes;
  fronds into a post, a brick through the trunk, a hub sunk in a brick stay
  refused. A plant that meets a stud where written but runs into solid there
  is moved across to where it meets the most and runs into nothing
  (`ExactCheck._reseat_clear`): a 3470/3471, anchored by its centre tube as a
  stud's middle, written centred on a 2 x 2 by its box came down with three
  studs in its solid; it stands on all four now, and on a 1 x 1 round neck by
  its tube it stays where written (`foliage_probe`).
- `shells of hinged panels` (`src/ai/shells.gd`, read by
  `Assistant._with_shells` before anything else in a design): `{"pattern":
  "shell", "kind": "dome" | "ball", "across", "at", "color", "frame_color"}`
  laid as the hinged sections and bricks a design would say; a dome 20 to 32
  studs across, a ball 24 to 32 (`LARGEST`: bigger is not yet shown to hold;
  built with every other strip stopping near the pole, a dome 40 and a ball 36
  ran into themselves), refused past that with a pointer to skins. Twelve
  strips on clip hinges round a ring, each base swivelling on one stud (a
  round plate's or a jumper's) at a radius where all twelve land on the
  half-stud grid (`RINGS`). The ring is a disc out past the swivels with a
  course of bricks round its edge closing the slot under the panels, capped
  with plates only where no first-band panel's wide foot comes down over it
  (`Plan._under_panels`); a ball's ring is its equator, with a second course
  hung under it (stopped inside its lines instead, it left a belt round the
  middle half open). Each band's widths come from where a panel's plane meets
  its neighbours' (`Plan._meet`), at both its ends: low strips inside that
  line, high ones two plates up reaching past the low edges as seen from the
  centre (`Plan._reach`). Lips keep a margin across and, near the pole where
  the planes meet at a slant, `CLEAR` square to the other plane
  (`Plan._room`). Wedge plates taper each panel; a panel's tile seams are laid
  each way they go until every part is held from its hinge through studs
  (`Plan._held`; a wedge's studs are on its straight edge only): one row two
  deep tied no column to the next, and domes 12 and 16 had edge plates
  floating. Plate runs never end in a stud-long piece (`_lay_run`). Where the
  strips would crowd, the crown: discs of plates in the panels' colour from
  the top band's high ends, stepping in as the sphere does, under the dish
  that covers the last (`Plan._crown`). A dish is hollow out to its rim and
  held only by the 2 x 2 under its middle, two plates up inside (`CROWNS`):
  round plates go up into that, and the last disc is tiles wherever a stud
  would reach under the dish. Set on the disc's studs, every shell's dish
  was held by nothing with a ring of studs in its rim. Every other strip
  stopping there and the rest going on a step up was tried and taken out:
  those had to be fourteen studs wide, stood out like wings, and a real
  session said so and built a stepped fill instead; one flat disc read as a
  lid on a cone.
  `hinged_panels_probe` (`-- --shells` for these alone) lays a dome 24, 29
  (the one size crowned by the 8 x 8 dish) and 32 and a ball 28, checks each
  buildable with every hinge's halves joined,
  refuses a ball 16 (pointing at skins), a dome 16 (at the smooth dome) and
  a dome 40, and casts a ray from the centre every quarter degree to measure the widest see-through gap within
  a band and between bands, and how open it is every five degrees up. Half a
  plate was the aim and is not met: a dome 24 is 0.29% open with slivers up to
  12.8 LDU at its seams, a dome 32 0.26% and 19.2, a ball 28 0.50% and 10.0,
  and `MOST_GAP` (24 LDU) and `MOST_OPEN` (3%) hold them there.
  `-- --measure=DESIGN.json,X,Y,Z,R` measures another build's design
  (4042e8f's dome: 150.7 LDU, 19.9% open on the catalogue with true covers).
  `-- --dome_ldr= --dome29_ldr= --big_ldr= --ball_ldr= --band_ldr=` write them out to look at
  (`bench_views.gd --views=corner,front,right,back,left,top`).
- `stability`: whether what was built would survive being picked up — what rests
  on what, what is floating, and what is attached by one stud at the end of a
  cantilever. It also says when the whole model tips over on what it stands
  on ("tips", from Balance's support polygon), which its levels never could on
  a baseplate: the plate is under every cut, as wide as the ground. On a
  baseplate, nothing below its top is the floor (`Balance.floor_top`, set
  from `floor_ids` or the design check's `Assistant._floor_top`): walk256's
  lighthouse read as standing on the lowest bead of a slack mooring rope
  that `lay_flex` hung through the plate, and the status bar said "2 weak
  joints (tips)" beside every answer's "it stands"; a course starting below
  the top counts from the top (`_check_levels`), which was the "leaning".
  With no plate (the grid, no floor) the ground is the floor's top
  (`Balance.GROUND`, cell 0, where the store stands every model): 6043-1's
  halberd, turned, has a box 7.7 LDU under the ground, and on the grid the
  status bar said "1 weak joint (leaning)" where the baseplate said "stands
  up" (`set_floor_probe`, section 9).
  `src/dev/mcp_agree_probe.gd` lays such a rope and holds the status bar,
  `check_design` and an edit's answer to one verdict. Masses
  count the tubes under a part; every one of seven bricks is within 6% of
  BrickLink's weight (a 2x4 2.46 g against 2.32). With `with_margins` (the
  status bar's verdict, View, Stress, `weakest_joints`, the assistant's own
  checks) a stud joint Balance weighs past its working load is a weak joint
  ("levered"), and a piece on touches alone with its weight past them is one
  ("rests on a touch"). The weight pressing down on studs is not weighed (it
  was, at 80 g a stud, and flagged only 75060-1's 1x1 plate pressed by
  160 g). What holds what is read as Balance, Tested and Sections read it
  (`Stability.stud_joints`, each joint one stud at least): two parts whose
  covers overlap (a pin in a beam, a cone on an antenna, turned plates side
  by side) are seated, joined by no stud, a pair the lift reads across an
  overlap with no stud's tip in either (a wheel on its spindle) is
  "overlapped" and hands its load on by no stud, and a stud pointing
  sideways is one. Where covers overlap a tip's cell is in several parts:
  it is in the one with a socket where the stud stands, else the first
  (`Stability._taking`; 1793-1's hinge plates in its corner panel). Studs
  into a part turned to them off the square (`Stability.turned_to`) hold
  only where it takes them, in a socket or a hole (`Stability._takes`):
  none taken, the pair only touches ("seated" and "beside"); one, it is a
  "pivot". With every tip read, a pair turned to each other that the lift
  alone stood one on the other only touches too: 6753-1's steering plate,
  laid at 30° on two hinges' tops, stands on no stud of their bases. And a
  pair the lift alone stood one on the other with no stud of either in the
  other (tip in its cover, or in a hollow, `Stability._stud_between`) is a
  face on a face: "seated", "beside" and "resting" (the part under). walk180's
  tug ladder stood on its deck so, 8 cells, and the lift had made it a stud
  (2026-10-23); 21318-1 has 711 such pairs.
  `Stability.beside` (asked by what joins a section, not by Balance) tells
  seated pairs that only touch from those seated in each other. The
  check reads a stud's tip only where the lift cannot
  tell (`stud_joints(..., false)`: parts in an overlapped pair, studs not
  pointing up); every tip doubled its cost on `stability_probe`'s 800
  bricks. Changing what it reads: compare the verdicts on real sets before
  and after (45 OMR sets, 2026-10-21: none changed but the Falcon's, whose
  4 x 6 plates hold six cones and two round bricks on ten studs, not two).
  `Stability.contacts` compares each pair of parts once, both ways
  (`BrickLattice.shared_lifted`: what rests on each and what the two share
  as they stand, a turned cover's slices against the other's z by z where
  the slices' spans meet, indexed by z, a box only against the other's
  bound): on the Cat D11, its motors' cables 2,891 turned segments, the
  graph took 19-21 s and takes under 5 s at load 40, the same graph to the
  cell on four sets; `stability_probe` holds every way of counting to box
  against box on Orthanc's turned parts.
- `balance` (`src/assembly/balance.gd`, pure; docs/MECHANISMS.md §4, phase S1):
  whether the model stands on what it stands on, by how much, and which stud
  joint gives first. The support polygon is the hull of every box within half
  a plate of the lowest cell (the baseplate, `floor_ids`, left out); the
  tipping margin is the centre of mass's distance to its nearest edge in
  studs, the force angle the tilt that carries it over (atan(margin/height),
  Papadopoulos and Rey). Stud joints that are bridges in the graph of what
  holds what (studs from `Stability.stud_joints`, pins, clips, hinges and
  turntables from `Joints`) carry everything beyond them: the moment about
  the edge they would turn on against M = Σ F·dᵢ at 1 N a stud (working) and
  where a stud lets go (`Balance.lets_go`: 1.92 N into a part two studs wide
  or more, 3.07 N into one a stud wide, set from StableLego's built
  structures by `stabletruth_probe`; it was 3 N for both until 2026-11-09),
  and the pull on a part hung under another. A bridge that
  pins or axles alone make (`Joints.through`'s lines between the two) is
  weighed as one fails (`Balance._pin_load`, docs/MECHANISMS.md §4): an axle
  keyed in its hole ("axle") or pins on two lines ("two lines") hold it
  square; on one line it turns unless its friction pins (`Bodies._has_friction`)
  hold the moment about that line, 0.75 N·cm a pin working and 1 N·cm where it
  slips (the docs' 0.5 to 1, not measured); a frictionless pin or an axle in a
  round hole holds nothing about it. `JointLoad.kind`, `pins` and `held_on()`
  say which ("on a friction pin"). walk256's D12: the Cat D11 had 14 joints
  weighed, all on studs, its pin joints "held otherwise"; now 146, 125 of them
  pins or axles, and `src/dev/technic_stress_probe.gd` holds it to that in
  under 10 s. Joints in bonded
  walls share load statics cannot split and are left to Stability's levels.
  A touch (`stud_joints`' "beside": a face on a face, turned covers side by
  side) holds nothing: it carries weight straight down into what is under it
  and nothing hangs from it or levers on it (`Balance._stand_on_touches`). It
  joins the graph only where what it would carry stands on it, its centre of
  mass over where the touches below meet what is under them: a piece no
  joint reaches (a tower on a tile, held "rests"), or everything past one
  joint, which then carries none of it. Otherwise the joint carries it all:
  walk180's tug bow, 66 g on 4 studs, reads 0.86 of their working load with
  its ladder's foot on the deck as without it. A piece held by studs alone on
  touches past them falls off ("tips off", `Report.tipping`); one with a bar,
  pin, clip or hinge the graph may not read is "nothing", as before.
  Counterweight advice is the least w at the best place (within 4 studs of
  the far edge, or the middle of the base when poses tip more than one way)
  that brings every pose half a stud inside, found by bisection, or the
  studs the base would have to widen. Poses come as `{label, transforms}`:
  `Poser.sweep` gives the Pose panel's animation frames, or every joint
  swung through its reach a 15° step at a time (room checked as the slider
  does); a mechanism's cycle will hand its frames over the same way. A pose
  that puts a part through the floor is left out. check_design weighs the
  design on the lattice it was checked on (`Assistant._weighed`, worker-safe)
  and, once it stands in the world with joints to turn, over the sweep
  (`_balance_said`), and puts the numbers and what to do in its result.
- `balance readout`: Tools, Check stability (`Shell._check_stability`). The
  margin in plain words on the status bar's line, kept there while the marks
  are up (`Shell.balance_line`); the support polygon and the centre of mass
  dropped onto it drawn on the floor over the model (`BalanceMark`, green,
  amber within half a stud, red past the edge, a second ring for the worst
  pose and a line for the margin); the part past each stud joint at half its
  working load or more tinted amber to red (`BrickWorld.set_tinted`). Working
  shows while it weighs, on a worker from 600 parts. A change to the model
  takes the marks and the tint away. Check stability shows the status
  bar's own weighing of the model as it stands, every margin with it, and
  its balance (`Main.weighed_now`, `Stability.Report.balance`), rather than
  weigh the same again: waited for when under way, begun at once on a
  worker when not, the poses found meanwhile. On the web, where the status
  bar weighs without margins unless Stress is on, and when it has none, it
  checks itself, on a worker from 600 parts (`Stability.check_paced`). On
  Orthanc (`command_probe --subjects=orthanc --only=stability`), once the
  status bar has weighed, 8.0 s became 1.0 s at a load of 30 to 40;
  straight after opening, waiting out its weighing, 10.4 s became 3.4 s at
  a load of 40. `bigmodels2_probe`: what it shows is the status bar's
  report itself, both ways, and what weighing afresh gives, on the car and
  Orthanc.
- `clutch`: whether two parts that touch could really hold each other. The
  lattice is 2 LDU and the connection system is 20, so a position can be legal
  on the grid and impossible in plastic — a brick three tenths of a stud across
  from the one below, a plate half a stud along a plain plate, or standing on a
  tile (`Assistant._note_loose`). Standing on a tile is advice. A fraction of a
  stud off is a fault ("off its studs") between two parts that each have a stud
  or tube facing up or down (`_has_a_grid`); a horn or a pane has no grid to be
  off. **Half a stud off is judged by the studs, not the grid**
  (`_underside`, `_none_off`): every stud standing where the part's underside
  is (`_studs_reaching_in` gives each one's place and way; one lower, which
  only touches it, is left out) has to be somewhere the part takes a stud
  (`_underside_of`) — a socket, a top stud's place, a tube, a vertical pin
  hole or bore, the point between two sockets of a part one stud wide (a
  1 x N's post fits a hollow stud, and a jumper's is hollow; 15573 has no
  post), or, for a foot narrower than a stud, the four studs round its tube.
  A stud half a stud along from all of those stands against a wall, a post or
  a tube's side: "half a stud off", naming a jumper and the whole stud that
  grips. One half a stud both ways is in the cavity where a tube is or would
  be, which is no fault if another stud seats the part by a socket (an angled
  tile's open end), and is the edge of a plain part half a stud both ways off
  plain studs if none does. A jumper's one stud (3794a/b, 15573; 87580 for a
  2 x 2) stands on the half, so a part on one passes, and so does a part on
  the studs of a part a jumper carries. Only parts whose underside the
  catalogue describes are judged (`PLAIN_UNDERSIDES`: bricks, plates, tiles,
  slopes and the like); an animal, a windscreen, a train base or a plant is
  hollow underneath in ways it does not record. A stud 0.8 of a stud or more
  from everywhere the part takes one is not judged either. The x and z
  offered for either fault are the least move that puts a stud reaching into
  it in one of its sockets (`_nearest_move`), not the half-stud grid: that
  offered x=0.5 for a part 0.3 off a plain plate. A part whose every stud
  reaching in stands in one of its sockets, to an LDU, is on its studs
  whatever its corner says (`_each_in_a_socket`): a moulded horse's corner is
  on the grid of the two studs on its back, and its hooves stand 6 LDU off
  that, on the plate's (10509p02, which 9469 stands on a plate). Its sockets
  are the receivers it draws (`Lbm.on_receivers`, `PartMesh.sockets_drawn`:
  each socket onto the one downward tube within 8 LDU of it, for a part with
  studs on top), and `_underside_of` leaves those where they are. The mesh
  build does the same for a part whose every stud square stands in the wall
  of an open tube it draws down to its underside (`occupancy.on_receivers`,
  2026-11-06): the scorpion's two squares 10 LDU either side of its one tube
  are that tube, the Friends foal's down its middle are its four hooves';
  `tests/test_ldraw.py` holds the scorpion, the foal, and what stays (a 2 x 2
  brick's tube between four, a helmet's and a minifigure's tube up inside).
  Across an axis whose footprint is not whole studs, the squares go on the
  part's top studs' line, or half a stud off it where more studs fit there,
  most squares off it are such places, and the line's mostly are not or are
  fewer than fit off it (`occupancy._fits`, `PartForge._fits`: the stud's
  disc under the part and air in its own voxels 4 LDU up, with plastic round
  it to grip it; 2026-11-07): the one middle stud of a rock (30596) and a
  cone (98100) is over a 2 x 2 underside's tube, so their one square is the
  four around it, and a centaur's (67638) three hooves' holes, half a stud
  off its hip studs, are its sockets; a flared roof (50948) keeps its
  studs' line. The test holds the three and the roof. It moved 169 parts'
  sockets; in real sets their studs met went 3 to 86 of 244, and none fewer.
  `animals_probe` puts all 63 by hand. Probes:
  `moulded_animal_probe` (the horse put by edit_model at whole studs, by its
  hoof's connector and moved, each standing with every hoof on a stud and
  nothing saying it is off them) and `moulded_in_sets_probe` (every moulded
  animal of the library's sets where its set has it, by edit: none called off
  its studs; `-- all` 442 of 570 placed, 434 before, 8 called off their studs
  before and none now).
- `technic joints`: pins, axles and ball joints as real attachments, alongside
  studs. Two pieces: the hole has to be *open* in the occupancy lattice (so a
  pin is not a collision), and the two connectors have to be *matched*
  (`Joints.both_ways` over `Assistant._mating_entries`, so the pinned part is
  not floating). By hand the same rule decides whether a part has room
  (`Builder.room_for`): with a pin, axle, beam, clip or bar in hand the ghost
  goes onto the connector aimed at (`JointSnap`, see `building.md`, "snap
  onto a joint"), and `technic_hand_probe` asks check_design about every
  model it builds that way, and about the same parts a stud or 2 LDU off.
  Since the covers keep holes open, a pin square in a hole shares no cell
  with it; a pin turned 45° about it (a turned cover) shares 184 with 3700,
  and a bar in a hollow stud 192 with 3062b — both forgiven, the same parts
  off the line not.
- `round joints`: something round turning in something round that fits it —
  a clip on a bar, a bar in a hollow stud, a hinge's pin in its eye, a 2x2
  turntable's top on its base, at any angle about their shared axis. The
  pipeline records each part's **shafts** (cylinders facing out) and **bores**
  (facing in, after `BFC INVERTNEXT`) with radius and length
  (`connectivity.rounds`); `Joints.rounds` pairs a shaft with a coaxial bore of
  the same size (within `ROUND_FIT` 1 LDU across and `ROUND_OFF_AXIS` 1.5 LDU off
  the axis: 20015's clip turned to 66 degrees is 1.1 off its bar as LDraw draws
  it) that it reaches into, and a click hinge's **finger** with its **fork**
  (`connectivity._HINGES`: the clh* primitives, each turning about its own x
  line; `Joints.ROUND_FAMILY` keeps a finger out of a bore and a bar out of a
  fork), and the checker forgives an overlap between
  the two only where every shared cell lies inside a bore on that axis that the
  other part reaches into, and not in plastic standing inside that bore
  (`Joints.overlap_within`, `Assistant._joints_out`) — so the same two parts
  meeting anywhere else still collide. A round joint holds both ways for
  support and pieces, as a pin does. Pins, panes and rounds are forgiven inside
  a section too, which nothing was before. Needs a catalogue built with the
  rounds; see `pipeline.md`. And an older hinge's knuckles: rounds of one size
  on one line, a round of one part ending where two of another's begin and end
  (`Joints._knuckles`: 4275b's fingers and 4276b's), held both ways and
  forgiving nothing. Each round's ends go in every box (`KNUCKLE_BOX`, 4
  LDU) they could meet a knuckle's end in, and a knuckle looks at a part only
  when a round of it ends by both of its ends; a round 2 LDU long or less
  is neither a knuckle nor a finger (`KNUCKLE_SHORTEST`: it cannot be told
  from the slack at its ends), which leaves out a cable LDraw draws as 1 LDU
  wires; and a shaft is compared only with bores of its family and size to a
  whole LDU. The Cat D11's round joints (25,602 knuckle-sized rounds, nearly
  all its cables' wires) took 22-27 s and take under 2 s, the same knuckles
  on nine sets with old hinges and the same joints and zones on seven. Joints are matched where a part is: one read off the
  world and not moved by the edit, in a section or not, is checked where it
  stands, its cover and studs as well as its joints (`Assistant._joined_at`). Read square, a hand
  turned 45 degrees in its arm had its peg nowhere near the arm's socket, so
  no hand was joined to its arm and whether a figure was one piece depended
  on which cells the squared parts shared: run 5's Orthanc had Saruman's
  raised right hand as a piece of its own. `minifig_probe`'s "one piece, as
  the design checker reads it" holds it. For pieces and for support (not
  overlaps), `Joints.pushed_in` also joins what is pushed into what without
  two connectors to pair: a bore no wider than a pin hole (6 LDU) whose middle
  another part's cover fills (anything in a hand's grip, a clip's eye, an
  arm's socket), a peg whose middle is inside another part or that has one
  other part on every side of it (a peg in a hole the cover leaves open: the
  stump 6828's in 5059), a part whose origin is on a post's axis (a cloth
  cape round a torso's neck, drawn about it), and a visor and a helmet whose
  side pivots are one point on one axis (`MinifigData.PIVOTS`). The covers
  asked are where the parts really are (`Assistant._filled_by`), not the
  square turn the checker's lattice has them at. Between two parts with exact
  shapes, the exact check's graph (BrickNet's labels) joins the connector
  joins, rounds and glue too, but not what is only pushed in or worn on a post
  (`Assistant._exact_unheld`, `jointed`): 10261's drums on the axle up each
  pillar were pieces of their own, and a beard on a headless neck still falls. And a part with no exact shape that
  meets a shaped one only in cells whose middles are the shaped one's air is
  clear of it, in the check and by hand (`ExactCheck.drop_in_air`,
  `Builder._in_air_of_one`): a pane in its frame's groove, a drawer in its
  cupboard, which the cover fills shut. `joints_probe` has both and a little
  wrong; `harvest_probe` over 1,056 real sub-models, 917 → 939 (2026-11-05).
  A stud whose tip is in no cover, up a cone's or a round plate's hollow that
  the cover leaves open, is in the part whose walls stand round it
  (`Joints._hollow_round`, read the same by Stability): `joints_probe` has
  5891's lamp, 31038's table and a cone a brick up that floats, and
  `technic_hand_probe` the stack by hand and over MCP; 939 → 957 with
  `BrickLattice.grid_cell` (realjoints2).
  A stud stops what goes onto it at its foot: a hole or tube of one part past
  the foot of another's stud it mates with, further than BrickNet joins the
  two (`Exact.SUNK_PAST`, POS_THR's 3 LDU), with their shapes meeting deeper
  there than at the stud's stop, is in that part (`Exact.sunk_pairs`). The
  check refuses it as passing that far into the part below and never seats
  it up (`ExactCheck.sunk`, `_sunk_near`), and the hand lifts what it rests
  on a cover to the stud's stop (`Builder.stud_feet_lift`, in `_aim_single`,
  `settle_figure` and `Carry._aim`): a cone's cover stops 4 LDU under its top
  (4589's 6), and a cone, round plate or dome put on its stud went that far
  down it. `technic_hand_probe` has each by hand, dragged, swapped and over
  MCP at the stop to 0.01 LDU, and a figure on two cones by hand and by
  add_minifig; `joints_probe` four parts 4 LDU down a cone's stud from a
  file, refused (conestop). The hand asks it on every aim of what is at each
  hole only, the studs there read by place (`Exact.sunk_under`,
  `Exact.studs_in`), never the parts in hand against each other: a figure's
  own parts were weighed by their shapes whenever anything was near, and
  `bigmodel_probe`'s figure aim grew 76x on the big model (figlift).
  A pose the LEGO Group's sets are built in
  (`ExactCheck.known_fit`) no deeper than a stud reaches is not sunk
  (`ExactCheck._fit_sunk`): three sets' headlights put a 6141 4 LDU into a
  4740 dish's tube, and `tested_seeds` holds 42022-1 to the faults it had
  before (checks267); a known pose 8 LDU down, one author's file in two set
  numbers, still is. A duplicate plate on the one before it is sunk its
  whole 8 LDU (851-1, 6680-1).
  A fit is what meets, not which way round it is turned: where a part is
  round about its own up axis (`ExactCheck.spins`: centred, no corner past
  1.03 of its box's least reach; a 4740, a 6141, a 3941, never a 2 x 2
  brick), a set's pose is the same fit with it turned any way about that
  axis (`KnownFits.reach`, asked again only where `KnownFits.posed` has the
  pair). A part down its stud's part's stud at all, as the sets put those
  two, is seated where they have it (`ExactCheck._past_a_foot`): the 6141s
  42088-1 and 42105-1 put 2 LDU down a half pin's stud stay there. Only the
  stud's own part says so, never another part it meets, so a saddle an LDU
  low still goes up onto its horse's studs. By hand, a part with no hole
  pointing down takes a stud in the tubes at its foot where its own shape
  fills every one of the catalogue's sockets (`Builder._takes_studs`,
  `_tubes_only`): a 4740 dish on a 6141 is on the stud's line, where the
  catalogue's corners stood it 14 LDU off; a 3960 dish, which has room on
  four studs, keeps them. `seatfix_probe`: a 4740 turned each quarter on a
  6141 by hand and over MCP, sixteen parts (bricks, plates, tiles, round
  parts) each clicked onto a stud, and four real sub-models through the
  check; `animals_probe` reads its as-set check where the set has each
  saddle, not by its cell (seatfix).
  A part that only rests on a lone stud at a hinge's free end, its stud's
  part held to it another way round, is out of the joints (`Bodies.rests`,
  `_lift_rests`): its hinge lifts it off, and it goes neither down into the
  stud nor across it while the stud is in it (`Grab._rests_let`, in the
  room test). 4096's crane boom lies on two cones up a plate's studs: read
  as held there it was locked with its turntable and Lift the boom was
  gone. `motions_probe` lifts it (offered, kept, played, saved, opened
  again); `grab_probe -- --only=mcp` lowers it into the cones and turns the
  crane's top under it (each stops at once, not held at both ends) and
  lifts it 30°, and `--only=coast` drags it down and up by hand.
  Only a part that lies on the stud with sockets to spare (`_lies_on`: the
  boom's 2 x 8 on a cone; a part with one socket sits on its stud whole),
  on a hinge whose far side reaches the stud's part off the hinge's line (on
  its line only, the far side turns and the part stays). The observatory
  of the third MCP walk hangs each quarter dome in two 1 x 1 clip plates on
  1 x 1 plates' studs: read as rests, the panel that opens carried a clip
  plate off its stud into the telescope, which stopped at 176° of 675°.
  `seated_probe` reads all eight clip plates on their studs, none a rest,
  the domes' 7 loops as built, and 6534-1's driver's leg on the car's stud
  a joint (the hips turn on the line both legs hang on); `motions_probe`'s
  Show it all puts the telescope out 675° clear (telescope).
- `axles and gears on a line`: an axle or a pin is in every hole along its
  whole length (`Joints.through`, by Mechanism's own rule: on the line to
  1.5 LDU, the hole's middle no more than 2 LDU past an end; a pin not in an
  axle hole), "grips" in an axle hole and "turns" in a round one. Those pairs
  hold and are forgiven like any pin (`Joints.pairs`), so one axle carries both
  walls of a frame and the gear between them. Gears that `Mechanism.build`
  finds in mesh (spur, crown, bevel, worm, ring, at the table's pitch to
  1 LDU) are forgiven too and hold nothing (`Joints.meshing`): in the check,
  by hand (`Builder.room_for`) and in `OpenPoints.test`. Two gears in one plane
  that overlap are told the spacing they mesh at (`Assistant._gears_apart`);
  two up to 6 LDU too far are said not to mesh, and the check says what each
  axle grips and turns in (`Assistant._drive_said`). A placement may be said
  by its line: `axis` (x, -x, y, -y, z, -z) and optional `joint` make x, y, z
  where that joint's middle goes (`Assistant._onto_lines`), and a joint part
  with no studs whose corner was written at another part's hole or axle, and
  overlaps it there, is put in it and told so (`Assistant._seat`). The owner's
  orrery session wrote 2780, 3706 and an axle through 3649 at the point
  attachment_points gave, and every one was refused before this.
  attachment_points numbers each part's joints with turns/grips;
  look_at_model says each joint part's line; a turntable's turning point is a
  joint, so its top goes on its base by one point.
- `leaning on a joint`: a section turned about x or z must turn on a joint whose
  pin lies along its axis — a hinge brick, finger hinge plates, a clip on a bar,
  a ball — with one half outside the section and the other in it, or it is
  refused as "leaning on nothing" (`Assistant._check_sections_attached`,
  `_turns_on_a_joint`). Touching was enough before, and a horn tip tipped out on
  the studs below gripped none of them. Turning about y and quarter turns are
  exempt. Two halves of a joint turned against each other, and the rest of a
  section turning on a joint against that joint's other half, are forgiven a
  shared cell at either part's surface (`Joints.overlap_within` with `own`,
  `Assistant._turns_against`): 3938 tipped ten degrees shared 99 cells with
  3937 outside the pin, all grazing. Deeper is still a collision — the top
  swung on round into its own base is refused. `hinge: true` on a section
  is the one-line way (`Section.hinge`, `Assistant._fit_hinge`): the app puts a
  3937 where the section's x, y, z say and a 3938 in it, the section's own
  0,0,0 is the top's studs, and it turns about the pin read off 3937's flat
  bore — 1.75 plates up and half a stud in, the studs 1.25 above it. A repeat
  gives each copy its own base; an edit moving the section moves its base
  (`_rehinge`). The hinge brick's top tips one way only, so the app lays it
  turned round for the other sign (`Section.hinge_rot`, from degrees, pitch
  or roll). `section_probe` ("a section on a hinge"): leans of -20 to 25
  degrees about x and z, and pitches and rolls of either sign, hold; a hinge
  laid by hand folded into its base is refused; closed it stacks exactly
  where a brick would.

- `flexible parts along a path` (`src/assembly/flex.gd`, pure): a bent hose is
  the real part's LDraw segments along the bend, as every tool that bends one
  writes it. Ribbed hose: `71944k01` ends and `71944k02` rings every 6.25 LDU
  (the 17L is 54 pieces either way). Pneumatic tube, flex-system hose: the
  one-LDU tube (`71533k03`, `77`) **stretched** piece by piece, cut wherever the
  path has turned `PIECE_TURN` (4°) and where each straight lead into a
  connector ends, end caps at the tips. Flexible axle: only the 26L (72892) has
  LDraw parts to bend (`u9011` and `u9010` rigid ends, `u9012` stretched
  between); the 7–19L are drawn from subparts and cannot be. String: `71149k01`
  stud ends on studs and `71149k02` braids every 6, hanging (its middle drops
  until it is 588 LDU, 14225's). The path is straight out of each connector,
  then a Hermite bend through any control points whose end tangents are as
  long as makes it the real part's length; too short says "the path is longer
  than this …", tighter than `bend` says so. Chains (3711) and treads (3873):
  the pin circles of `SPROCKETS` (a gear takes a link every other tooth; r =
  8 / sin(π/N)), the outer tangents between them, links chord-walked exactly 16
  apart, as many as go round rounded up, the spare hung in the longest, lowest
  run until the last link's pins are in the first one's hook. A stretched
  part's cover is its own stretched (`Builder.boxes_for`): the turned covers
  took a turn only, and gave a piece 40 long a cover one long.

- `balls in sockets`: a Joint-8 ball (joint8ball) or a towball (a whole
  `8-8sphe` 16 LDU across, facing out: 2508, 2736) in a Joint-8 socket whose
  middle is its middle, whichever way either is turned (`Joints.balls`,
  `BALL_SLACK` 2 LDU), joined as a pin is, for support and forgiveness.
  `Joints.pairs` still pairs a ball with a socket on one axis as before.
- `covers that are the part` (`tools/ldraw/occupancy.py`): past the box limit
  a cover is tried exact up to `COARSE_LIMIT` (768) boxes, then at 4, 6, 8,
  12 and 16 LDU grains, kept exact within `JOINT_ROOM` (24 LDU) of a bar or
  a hole and cut by the big flat faces of the part's hull, before it falls
  back to its bounding box: 58846 (exact, 706) and 95188 (393) were solid
  squares, 87375 a solid block (now 748 boxes at 4 LDU). Each column's ray
  is cast again a hair to either side of the cell's middle, along x and
  along z, where it runs along an edge in plan, and a cell on an upright face
  slanted in plan is inside neither side, so two parts meeting on a seam at
  45 degrees through cell middles share none; a face square to x or z keeps
  its cells (60601's pane, drawn from one cell middle to another, is three
  layers). A column with no plastic at any
  height is not filled (a ring plate's opening, a tyre lying flat), and holes
  are plugged while a layer is filled and cleared after (18897's cavity).
- `connection audit` (`src/dev/connection_audit.gd`, `tools/connection_audit.py`):
  every set in vendor/omr opened as File, Open does and checked with only
  the ground holding; each floating cluster put down to the joint it touches
  held parts by, and every overlap between standing parts the check excuses
  counted by part (`Assistant._standing_overlaps`). `docs/CONNECTIONS.md` is
  its report. A change to how fast it checks must leave every row the same
  but its two timings: run the audit over a sample (42112, 75144, 42066,
  42110, 31084 and a few small sets) before and after, `--out` apart, and
  compare the lines with `"seconds"` and `"check_seconds"` taken out
  (`check_seconds` counts the open too). The check of a part with a cover of
  thousands of boxes is what grows: a section's touch asked of every box of
  every part of it, and what sits on each part, pair by pair, were 16 of
  42112's 17 minutes.
- `parts seen from outside` (`src/render/seen_parts.gd`, `seen_codes.gdshader`):
  which parts can be seen from outside a model, measured. The model is drawn from
  128 sides (the cube's 26 and 102 on a Fibonacci spiral, underneath included),
  each twice half a pixel apart (`SAMPLES`), no
  perspective, every part a flat colour that is its own number (13,823 a picture,
  more pictures past that), a pixel of 1 LDU or as fine as 2,048 pixels allow
  (1,024 on the web). Each picture is read by sorting its pixels as integers and
  walking the distinct values by binary search, not pixel by pixel in GDScript.
  See-through parts are not drawn, so what is behind glass is seen. Each surface
  is culled as the app's plastic culls it (`seen_codes.gdshader` back faces,
  `seen_codes_two_sided.gdshader` for the surfaces `BrickWorld.Batch.two_sided`),
  so what the pictures hide is what the app's own view hides. Each side is drawn
  twice, half a pixel apart (`SAMPLES`). `Result.hidden(on_table)` leaves out the
  sides looking up from more than six degrees below level (`TABLE_BELOW`).
  `SeenParts.pictures` draws a before and an after in one world, only the colours
  changed in place (`BrickWorld.repaint_in_place`): two worlds built alike draw in
  their own order, and on seams where two parts' faces lie in one plane the order
  decides which shows. Compared that way the Colosseum's base differed by 122
  pixels with no part's visibility changed; in one world, 0.
  On the desktop the pictures are not read back: the card marks the numbers
  each holds in a tally of its own (`SeenParts._tallied`, `seen_tally.gdshader`,
  a point a pixel, the first of each run along a row), sixteen pictures a frame
  on a graphics card of its own and eight on any other (`LANES_DISCRETE`,
  `LANES`: a frame costs the app's own work besides, and each lane is about
  110 MB of video memory at 2,048 pixels; Orthanc's measure took 1.3 to 1.9 s
  with eight, 1.0 to 1.6 s with sixteen, the same parts seen),
  each lane sized and aimed as the read-back picture is, and the tally is read
  once at the end (each side's rows laid over each other for what any side
  sees). The web's renderer reads back as before (`_tallies`). `bigmodels_probe
  -- only=hidden`: the tally and the read-back (`read_back = true`) agree part
  for part, side for side and from a table, on the castle (128 sides x 2) and
  Orthanc (26 x 1); Orthanc's 128 x 2 in seconds where reading back took 17 to
  23 s. Lanes in the corner of one the biggest size were a part out on a side
  in a hundred; a picture twice as fine for both samples was slower and a part
  out on the castle.
- `colour the hidden parts` (`src/ui/hidden_colours_panel.gd` over
  `src/assembly/hidden_colours.gd`): Tools, Colour the hidden parts…, its
  panel in the column beside the model (`Main._tool_column`, `panel_room_probe`),
  and `colour_hidden_parts` over MCP (`HiddenColoursPanel.for_session`). Groups the
  hidden parts by the booklet's sections, by build stage (two unless asked,
  `COLOURS`) or by half (left and right, front and back); a group under a tenth of
  the coloured parts joins its neighbour (`SMALLEST`, `_join_small`), and no more
  than four are left to the model (`MOST_COLOURS`). One colour a group: the first
  of `ACCENTS` (Blue, Yellow, Red, Green, the modern brights, pinks and coral last)
  reaching 60% as many of its parts as the best (`GOOD_ENOUGH`); a colour is out
  only when it and the colours seen within 22 CIE76 are 2% of the outside's parts
  (`OUTSIDE_SHARE`, `_out`), and a part never takes the colour of a seen part it
  touches (`_touches`, kept "beside_seen"); each part only in a colour
  `PartInfo.colors` says it was made in. `src/dev/hidden_colours_lego.gd` and
  `tools/hidden_colours_audit.py --lego` measure the palette against LEGO's on the
  68 sets that mark their insides (docs/HIDDEN_COLOURS.md).
  Keeps see-through and other finishes, prints, figures, locked parts, unknown
  colours, parts already in a vivid colour nothing outside has, and copied
  sub-assemblies unless every copy's part is hidden (`Assemblies.counterparts`).
  The booklet's steps it groups by are worked out on a worker, from a copy of
  the model, while the card draws (`HiddenColoursPanel._steps_begun`), and the
  copies of every sub-assembly are matched in one walk of the model
  (`HiddenColours._families`, `Assemblies._begin_pass`): on Orthanc from cold,
  3.9 s became 1.75 to 1.85 s at a load of 13 to 25 on 24 cores, and 2.6 to
  2.8 s at a load of 30 to 40 (`command_probe --subjects=orthanc
  --only=hidden_colours`). With the planner's order cheaper (Suggest
  sections, APP_UX3 bigmodels2) the steps are done before the measure, and
  "Following the build steps…" is no longer said: 2.4 to 3.5 s became 1.8
  to 2.6 s at a load of 25 to 30, side by side. Where it cuts the model
  open is read off the changed parts' boxes sorted by where they begin and
  end along each axis (`HiddenColoursPanel.cut_through`), not by asking
  every box at every plane: the same cut, 337 ms to 31 ms on all of
  Orthanc (`bigmodels2_probe`).
  Shows the inside cut open before and after; Apply is one `Builder.record` step,
  after `Assemblies.unlike_copies` says no copy would be rebuilt for it (a
  symmetrical sub-assembly fits its fellows several ways, and Saturn V's three
  were rebuilt until a family whose copies no longer matched was put back).
  The scheme is saved as `0 !BRICKWORKS HIDDEN_COLOURS {...}` (`ModelStore
  .hidden_scheme`), a set as `0 !BRICKWORKS FROM_SET` (`ModelStore.from_set`); the
  booklet's marks come from `HiddenColours.live_marks`. docs/HIDDEN_COLOURS.md.
- `audit hidden colours in real sets` (`src/dev/hidden_colours_audit.gd`,
  `tools/hidden_colours_audit.py`): every set in vendor/omr opened as File, Open
  does and measured from 48 sides at up to 1,024 pixels; one JSON line a set with
  the colours seen and hidden, by sub-model, by place in the build, and mirror
  pairs. The Python adds them up as Markdown for docs/HIDDEN_COLOURS.md.

## How to reach it

GDScript: `src/assembly/lattice.gd` (cells, `cells_for_turned`, `is_square_to_grid`),
`src/assembly/stability.gd`, `src/assembly/balance.gd` (with `Poser.sweep` in
`src/assembly/pose.gd`), `src/render/balance_mark.gd`, and `Section` in
`src/ai/assistant.gd`. In the app: Tools, Check stability.
Python: `tools/ldraw/occupancy.py` (the same lattice, used by the mesh build).

## How to check it

Static: the Python half is pinned by `tests/test_ldraw.py` — stud pitch 8 mm,
brick 9.6 mm, plate a third of a brick, −Y up, and the lattice dividing every LEGO®
dimension. **The six tests that voxelise a part need numpy and scipy** and skip
without them, which is 25 of the 67 cases.

Runtime:

```sh
godot --headless --path . --script src/dev/dimensions_probe.gd   # in millimetres
godot --headless --path . --script src/dev/snap_probe.gd         # cells
godot --headless --path . --script src/dev/snot_probe.gd         # held sideways
godot --headless --path . --script src/dev/technic_probe.gd      # pins, axles and open holes, a pin in 6222/18897
godot --headless --path . --script src/dev/joints_probe.gd       # clips, bars, hinges, turntables, panes
godot --headless --path . --script src/dev/hinged_panels_probe.gd # turned any way, on hinges: a dome, a band of skins
godot --headless --path . --script src/dev/dome_probe.gd         # four 87375 clipped on four 58846, held; 58846/95188 nest (vendor/omr)
python3 tools/connection_audit.py run [--shards 6 --parallel 2]   # every real set, under heavy, hours
python3 tools/connection_audit.py report --before DIR --write docs/CONNECTIONS.md
godot --headless --path . --script src/dev/flex_probe.gd         # chains on their sprockets, hoses between holes
godot --headless --path . --script src/dev/technic_hand_probe.gd # the same joints made by hand, a clip on 2540's handle
godot --headless --path . --script src/dev/seatfix_probe.gd     # a 4740 on a 6141 by hand and over MCP at each turn; 16 parts by hand on a stud; real sub-models seated where their sets have them
godot --headless --path . --script src/dev/axle_probe.gd         # axles through holes, gears in mesh, a crank's train at 1:3
godot --headless --path . --script src/dev/gear_mesh_probe.gd    # gears pointed onto axles seat in mesh and turn by their teeth
godot --headless --path . --script src/dev/clutch_probe.gd       # positions that cannot be built
godot --headless --path . --script src/dev/angled_probe.gd       # not square to the grid
godot --headless --path . --script src/dev/section_probe.gd      # built square, carried at an angle
godot --headless --path . --script src/dev/world_view_probe.gd   # parts drawn inside their footprint sit on studs
godot --headless --path . --script src/dev/stability_probe.gd    # arrangements with known answers
godot --headless --path . --script src/dev/balance_probe.gd      # margins, joints, counterweight, poses by hand
godot --headless --path . --script src/dev/side_studs_probe.gd   # held by side studs: brackets, headlights, a sideways arm, by hand
godot --headless --path . --script src/dev/stabletruth_probe.gd  # how often the check is right: StableLego's builds, StableText2Brick's scores
python3 tools/stablelego_ldr.py stablelego                        # the builds again from StableLego's pinned files (MIT)
uv run --no-project --with pyarrow python3 -I tools/stablelego_ldr.py s2b --parquet FILE   # the sample again
MESA_VK_WSI_DEBUG=sw xvfb-run -a godot --path . --resolution 1400x900 \
  --script src/dev/balance_view_probe.gd                         # the readout and the floor marks, in shots/balance/
godot --headless --path . --script src/dev/holds_probe.gd        # and whether the assistant is told
godot --headless --path . --script src/dev/pieces_probe.gd       # a sticker, a string: one piece everywhere that counts
godot --headless --path . --script src/dev/attach_probe.gd       # are the coordinates usable
python3 tools/minitest.py tests/test_ldraw.py                    # or pytest, if installed
```

`pieces_probe` holds the one rule for what is held without a stud, a pin, a
clip or a hinge (`Joints.held_otherwise`): a sticker is held by the face it
lies on (`Stickers.lies_on`, the one it covers most); a flexible thing's
pieces are one thing (`Flex.one_thing`: a kind the flex tool lays, or a part
LDraw names a Segment, a Chain Link or a Chain Tread, or any piece LDraw draws
one element in, a "~" part numbered NNNNkNN, with the element's other pieces,
or a piece of a hose LSynth drew, named LS and a number; `Flex.strung`), held
where any of it is; and magnets that touch hold each other. It builds each case in the real
scene, the sticker put on with `print_part` and the string laid with
`lay_flex` over MCP, and asks every place that counts: the design check
(check_design, review_model, the bench's `candidate_probe`), an edit's check
of what it leaves hanging, Check stability's balance (`adrift`) and the status
bar's "stands up". A brick wall with our sticker on its +z face and one of
LDraw's on its -z is one piece; a string between two masts on a hull is one
piece with it, still one with its far mast's top taken off, and still one with
its braids loose in the model; two magnets end to end are one piece and a stud
apart two; a brick in the air and a sticker held in the air touching nothing
are pieces of their own. And a car with its driver in it is a car, not "a
figure apart" (`Assistant._a_figure`: half its parts or more a figure's) from
a bigger car beside it that nothing couples, as the sides round's locomotive
was from its tender; a figure alone on the ground is still let stand apart.
On b219bdb, before the rule, the sticker, string, magnet and driver lines
fail.

`joints_probe` ends on "the joints real sets use pass, and the same parts apart
do not": each family where real sets put it, and wrong — a bar through a brick
with no hole, a Technic axle in a clip, a hinge's top half a stud into its base
or 2 LDU off its pivot or swung into its base, a turntable's top 2 LDU or a stud
off its base, or turned 45 degrees about the wrong point. And parts turned 30
degrees about the upright read from a file, in the sections the assistant finds
for them (`Assistant._adopted`, see [assistant](assistant.md)): a frame and its
pane, a turntable's top on its base, each passing, and the pane not turned into
its groove refused. And real sets' sub-models tipped on a hinge about a flat
axis, read from a file (10179's hinge at 53 degrees with a jumper and a bar on
it, 6285's rail on three hinges, 75144's panel, 21307's hinge at 60): each in
one piece, where read square they were refused in two. On a catalogue built
before the rounds its first five lines fail, and every case that should pass
fails with them. "Stood on the ground by its shape": a wheel spun 16 degrees on
its axle through a Technic brick, opened and checked as a design, then the lot
tipped a degree about two axes as 8281's sidecar is drawn, and the wheel's
geometry fetched after the model opened (the web) — each on its tyre, held; a
turned part's box hangs below it, and on 3a39926 the model stood on the box,
floating, and the late wheel never came down (`Lbm.PartMesh.lowest_at`,
`ModelStore.lift_for` and `_settle`, the check's "below ground", Balance's
`_through_floor`). And two bricks drawn 76 LDU up: from another tool they
come down onto the ground and hold, saved by this app they keep their height.
"A part drawn from what its file carries": a plate built
from a subpart under `s\` and a primitive the file carries, a brick on it; and
two pieces of a hose LSynth drew (named LS and a number), end to end, the first
on a 1 x 1 brick, held as one thing (`Flex.strung`). "Checked where it stands": a
ski (a figure's part, read at the nearest square turn) turned 44 degrees on a
plate, and a 1 x 1 brick put down beside it where the ski read square would be:
it fits, and put down on the ski it is refused (`Assistant._joined_at` for
everything nobody has moved: its cover, its studs, its joints, whether it is on
the ground). And 6022's archer, his bow arm swung about the torso's line and not
its own, holds his bow: the arm's peg is pushed into the torso, which holds. "A retired number": 3139, whose stub
draws 3139b a quarter turn round, opens as 3139b where the stub puts it and saves
and reopens there (`PartLibrary.moved_by`, `BrickWorld._place`); it needs a
catalogue with `moved_by` (`tools/build_meshes.py`, the 68 stubs that turn or
shift what they forward to). "An older hinge's knuckles": 8849's 4276b hinged up
square on a 4275b on a 1 x 2 brick, held by its fingers' rounds lying on one line
between the other's (`Joints._knuckles`, in `Joints.rounds`, so a section leans
on them too). And a pneumatic tube's segment (71533k03) out to the side of its
end (71533k01), one thing with it. On 3a39926 the new lines fail.

`clutch_probe`'s "half a stud off" block holds the half-stud rule both ways: a
2x2 plate half along a 2x4 plate, a 2x4 brick half along a 2x4 brick, a 2x2
half both ways (one stud in its tube) and a 1x2 back on the base grid on a
jumper-offset 2x2 are refused; a 2x2 by its tube on a 3794b, a 1x2 half both
ways on an 87580 and a 1x2 on the studs of that offset 2x2 build. Against the
rule before it, six of its lines fail. Real sets, when the rule changes
(needs `tools/omr.py fetch`; a few minutes, not in the suite):

```sh
godot --headless --path . --script src/dev/half_studs_in_sets.gd -- vendor/omr/files
```

Proves it when the last line's two refused counts are equal: every seat it
refuses has the part's own plastic inside a stud in the set file. A line
ending "NOTHING IN THE WAY" is a real seat the rule refused, and the rule's to
fix. 31 of 2,828, all in the way, on 2026-10-11.

`mechanisms` (`src/assembly/mechanism.gd`, docs/MECHANISMS.md phase P1a; no UI or
MCP tool yet): gear trains read off the parts and turned. It reads the bodies and
joints from the connectors (an axle keyed in an axle hole, an axle or a pin turning
in a round hole or a bore its size, studs in sockets, a part resting on studs with no
socket for them, but a gear only where a stud is in one of its holes (`_in_a_hole`,
MECHANISMS §17), two pins through two beams, a
turntable's top on its base, a differential's planet on its casing's stub, a
driving ring on its ridged joiner and in the clutch gear it is pushed into), the
gears from `assets/ldraw/gears.json` (see [pipeline](pipeline.md), `check the gear
table`), and solves one linear equation per coupling (spur, crown, bevel, worm,
ring, chain, and a knob wheel with a knob wheel) by sparse elimination, an
equation that repeats the ones before it to the file's rounding (`RANK_SLACK`, a
part in a thousand) taken as a repeat. Gears at right angles mesh within
`BEVEL_SLACK` (3.5 LDU, Kinebrick's); one met only past `LINE_SLACK` is doubtful,
and gives way where it alone would lock the train (the probe's "cross shaft
turned by two crowns": 2.5 LDU out it turns, set aside and said; standing true it
locks). A lock no one row frees lets go, in one pass of the elimination, what the
reading is least sure of, each taken back unless it locks the train: loops and
meshes reached through a joint only a drag reads (`join_floating`) or on a piece
held by its largest part, doubtful meshes nearest first, universal joints, and a row
that repeats others but for the file's rounding; sure meshes that ask two turns
still lock and are named (kinefix; said as "taken as not meshing / not closing, or
the train would lock"). The tree reaches each body by the parts' own joints before
a drag's; those less-sure rows never stop a body the sure rows alone turn ("or the
train would stand"); and a loop's drag (`_hold_train`) places neither the driver
and what it carries nor a gear the reading turns at a rate it decides. A change to
any of it is measured by `tools/kinefuncs.py run LABEL --app=SNAPSHOT` on the change
and on cdc640d3e (before kinefuncs), compared function by function: none that
turned before may lock or stand more parts after (kinefix: 36 on pre261 905153126,
2 after, both where cdc640d3e's credit was wrong):

```sh
godot --headless --path . --script src/dev/mechanism_probe.gd       # the ratios
MESA_VK_WSI_DEBUG=sw xvfb-run -a godot --path . --resolution 1400x900 \
  --script src/dev/mechanism_probe.gd                                # and drawn, in shots/mechanism/
godot --headless --path . --script src/dev/mechanism_sets.gd        # 42055 and 42082 read whole
tools/probe.sh kinefuncs_probe                                      # n4: a train beside a bridge turns
python3 tools/kinefuncs.py run LABEL --app=SNAPSHOT [--dump] [--drag]  # Kinebrick's 186 sets, ~2 h
python3 tools/kinefuncs.py table LABEL --write                      # docs/KINEFUNCS.md
```

The probe proves it when it ends on "mechanism: gear trains read off the parts …".
Its first cases are exact ratios where the 2 LDU lattice stands gears off their
pitch: a worm 46 LDU off a 28 tooth turntable (for 45) turns it once in 28 to
1e-6, not 28.8, and is said "46 LDU apart for 45, 1 LDU loose" (`off_spacing`,
and in `Simulation.trouble_lines`); the turntable's base, resting on a 3033's
studs with no socket recorded, is held with the plate (`_rest_on_studs`); an 8
to a 40 and a 12 to a 36 three studs apart (-1/5, -1/3); a 20 to a 16 idler to a
20 on two stud diagonals (44.72 for 45), the idler -1.25 and the output exactly 1,
not said to be off. All but the 8/40 and 12/36 fail with `_gear_mesh`,
`_ring_mesh` and `_worm_mesh` putting the point at one gear's pitch circle, as
P1a did. The other cases are 8020's windmill from the OMR (9:1, crank to sails; skipped without
`tools/omr.py fetch`), an 8 driving a 24, the same axles also joined 16 to 16
(locked, both meshes named), a worm driving a 24 (1/24), a two-planet orrery
(Mars's year 1.96 Earth years against 1.8808), a 12 carried round inside four
24121 quarter rings (140/12 on its arm), a quarter held by nothing turning on its
rim (12/140, the same way), a Flex-laid chain from a 24 to an 8 (3:1, the same
way; it runs, `chainrun` below), a gearbox whose driving ring is in neutral and pushed into each clutch gear
(free, then 1:1, then 3:1), and a 62821 differential (one driver leaves one
freedom; two drivers decide it, and the sides' rates sum to twice the casing's to
1e-6, the 32-bit transforms' precision). It first checks that the catalogue it
reads has every table gear's hole: a catalogue built before `connectivity.py`
read 3648's centre axle hole fails there. The fix is a sub-build of the parts
`connectivity.py` changes, merged (`tools/build_meshes.py --only <ids and 200
unchanged controls> --out DIR`, then `tools/merge_subbuild.py DIR ids.txt`; see
[pipeline](pipeline.md)), or a full rebuild. With a display, every frame is read
back off the renderer's copy, and each output must turn its ratio times the
driver's step to 0.01°. The sets script ends on "mechanism sets: 2 read, every
gear on what it turns on or said why not": each gear that floats is a near miss
the file draws (42082 stands two 24s 2 LDU off their axles) or in a group that
touches nothing else (42055's mine truck, a second model in the file), read
again on its own with nothing floating there. Anything else fails, said with what
stands on its axis and the holes its axles nearly turn in.

`chains run` (`Mechanism.chain_runs`, `_chain_read`, `_pose_chain`;
`Simulation.drive`'s moving and `_run_links`; `Joints.chains_on`; reds15): a
Technic chain or tread on two sprockets or more is read round its loop (each
link's far pin the next one's place), carried by the deepest body that holds
both sprockets' lines (the ground, or a tellurion's arm), and as the driver
turns each link goes on round the loop by the sprocket's turn against the
carrier over its pitch, from one link's place to the next's. Simulate moves the
links and never tests them for room (each goes only where another link stood,
and on the teeth they work on); the design check, AUDIT (`roof_audit.gd`) and the
Tested mark hold each link that sits on a sprocket's pitch circle by that
sprocket (not `held_otherwise`'s: Bodies would weld the sprockets together).
ideas7's tellurion stopped Simulate at 7.5° (Earth's teeth into a link that
stood still) and failed AUDIT with 42 links held by nothing. **Check:**
`tools/probe.sh chainrun_probe` (headless; `-- --file=PATH` for a model of one's
own): a 24 and an 8 with a Flex-laid chain, a link's pitch putting every link
exactly where the next stood, the 8 at 3x the same way, nothing meeting in 3
turns, every link held from the sprocket; with `--file=` the tellurion's 42.

`gear ratio search` (`src/assembly/gear_ratios.gd`, `GearRatios`, docs/MECHANISMS.md
section 9; over MCP the assistant's `search_gear_ratio`): the trains of real spur
gears (8 to 40 teeth) nearest a ratio, every mesh at a spacing the stud grid gives
(1.25 LDU a tooth to `SPACING_SLACK`: two studs, a stud's diagonal, three studs'
diagonal), halves met in the middle; with `to=` every axle between two holes on a
grid point near the line.

```sh
godot --headless --path . --script src/dev/gear_ratio_probe.gd
```

It ends on "gear ratios: every train the search gives meshes on the grid and turns as
it says, …". It checks the meshes the grid allows against section 2's real-set
spacings, finds 1/9 exactly (an 8 to a 24 twice) and -3 (a 24 to an 8), a Mars year
in Earth's within 0.05% in four meshes, trains landing on (8, 0), (8, 2) and (0, -5)
within a stud of the line, the orrery's eight trains (each planet's ring of 140
turned by a 12 eight studs out or a 28 seven out, every period within 0.25% of
NASA's), and `search_gear_ratio` as a session calls it with its refusals. Every
train any search answers with is laid out axle by axle in beams, its meshes at their
own heights, and turned by `Mechanism`: the output must turn the train's own ratio to
1e-5 of itself (the 32-bit transforms) through exactly its meshes, or the probe fails
naming it; a mesh read at one gear's pitch circle was 1e-2 out on a diagonal.

Axles and gears: `axle_probe` ends on "axles: a pin and an axle go in the hole
attachment_points names, an axle carries every part on its line, gears in mesh are
not an overlap, and a crank turns an 8, a 24 and an arm at 1:3, and a tyre goes round
its rim by the point attachment_points gives the rim". Its tyre part: 30699's hole
and 56904's barrel are joints (`Assistant._wrap_line`, the widest of JointSnap's
wraps, both 30.4 mm), the tyre by its axis at the rim's point checks and builds with
the two middles together, look_at_model gives its line, and a rim by its axis with no
joint named still goes by its axle hole. It drives the
tools a session calls (use_tool) with the numbers they hand back: the owner's
sequence first (attachment_points on 3700 at 80, 0, 80 gives 81, 1.75, 80.5 along
z; 2780 there by a quarter turn, by face +z and by axis, axle 3706 by a quarter
turn and by axis, each applied with its middle in the hole; submit_design too; the
same pin half a stud along still overlaps), an axle through a 40's hole at the
point attachment_points gives it (grips the gear, turns in 3700); the brief's train
(a frame of 3702s, a crank liftarm with a handle, an 8 and a 24 two studs apart, a
bush and a half bush, an arm) buildable with the mesh named, then built and solved
by `Mechanism`: the arm turns -1/3 of the crank, the handle, 8 and bush with the
crank, the frame still; two 24s two studs apart refused with "60 LDU (3 studs)
apart", an 8 and a 20 said not to mesh at 35 LDU; the orrery's stages (40 with 40
five studs apart, a 24 to an 8 idler to a 24, a 20 driving a 12) with four meshes
and rates -1, 3, -1 and 5/3; a worm on a crank's axle into a turntable whose top
went on its base by the point attachment_points gave, 1/28 a turn exactly (46 LDU off
for 45), the base held still by the plate's studs it rests on; and by hand, a
24 has room two studs from an 8 and none at 36 LDU, a 28 has room on a stud's
diagonal from an 8 beside the 8's axle (its teeth clear the axle by 1.4 LDU, a cell:
`Joints.meshing` forgives a gear against the axle its partner is keyed on), and a
bare axle in a 28's square cover is in its way inside its teeth (30 LDU out) and not
past them (45.3 out on the diagonal: `Joints.past_the_teeth`, which the checker's
`_joints_out` and `Builder.room_for` both ask, reads a gear whose cover is the square
round its teeth as round). Windowed (`MESA_VK_WSI_DEBUG=sw
xvfb-run -a godot --path . --resolution 1400x900 --script src/dev/axle_probe.gd`)
the train is drawn turning, 16 frames read back off the renderer's copy with the
arm a third of the crank's step the other way to 0.01°, into `shots/axles/`. A
catalogue without 3648's centre axle hole (before mech1's connector fix) fails
the train: see `pipeline.md`.

Gears put in mesh by hand (`src/assembly/gear_mesh.gd`, `Builder._into_mesh`,
`Grab._slide_on_axle`; docs/MECHANISMS.md section 38): `tools/probe.sh
gear_mesh_probe` ends on "gear_mesh: all N checks passed". Each pair is built in
the editor's placing path (`Builder.update_preview` then `place`, a ray at the
point aimed at): a locked frame, each axle pointed into its hole, each gear onto its
axle, the second aimed half a stud or more off where it meshes and seated there (its
status line "in mesh with the 24 beside it (24 teeth to 24)"). Grab turns the first
30° and the second must turn by the teeth to 0.05°, the other way for a spur pair:
8/24, 24/24 three studs apart (walk180's), 16/16, 12/20, a 36 and a 12 double bevel,
40/8; bevels 12/12, 20/12 and double 12/20 at right angles, where the second seats
for its half, says the first "stands 22 LDU from where the axles cross, and meshes
this one at 17", and the first dragged along its axle stops in mesh; a worm and a 24
at 1:24 (the worm turned); a 24 on an axle in a crossblock's pin hole. Then the words:
two 24s four studs apart ("80 LDU apart where a 24 and a 24 mesh at 60, 20 LDU too
far", as it goes down and as the first is turned), two 24s square ("mesh only on
parallel axles"), a bush where the second would mesh ("is in the way"), and a 24
aimed 2.6 studs off ("meshing nothing here: it meshes the 24 beside it 2.6 studs
along the axle") dragged along its axle: the gear slides, the axle stays, it stops in
mesh, and then turns 1:1. On 8c0cc501, before this, 34 of 42 checks fail. Windowed
(`godot --path . --resolution 1400x900 --script src/dev/gear_mesh_probe.gd`, in the
app itself) each pair is pictured built and turned in `GEAR_MESH_OUT`
(shots/gear_mesh by default); `-- only=worm` runs the pairs whose name holds
it, `only=why`, `only=slide`.
`simulate mechanism` (`src/ui/simulate_panel.gd` over `src/assembly/simulation.gd`,
docs/MECHANISMS.md phases P1b and P1c's readout): Tools, Simulate mechanism…, beside
Check stability because both read the model and change none of it (Pose is under
Build because each slider is an undo step). It reads the mechanism (Working: "Reading
the mechanism…", on a worker from 600 parts), drives the part a sub-assembly named
Crank, Motor, Handle or Driver marks, else the one selected, else the one that turns
most of the train; a click on an axle or a crank (the Select tool is put in hand)
drives that. The panel is docked in a column beside the model's (main's
`_tool_column`, the hose tool's too), the parts column kept beside it where the model keeps its
least room (`MODEL_LEAST`; binstay, smalls4) and folded where it would not, and put back after,
so the lens centres the model on what is left and no gear is under the panel (over
the model's left edge, at 1600 x 900 at 2x it covered half the train and a click
meant for the 8's axle selected the 24). The base is the baseplate and what stands
on its studs (a socket or none: a turntable's base resting on a plate), plus any
sub-assembly named Frame, Base, Stand or Chassis. Each moving group is named by its
sub-assembly where it is most of it ("Earth", "Tilt wheel"), else by what it is: its
largest part a person sees it by, never an axle, pin or bush, a gear by its teeth, up
to "with" ("the Technic Steering Wheel Small #33", "the Wheel Rim 8×18 #36";
`Simulation._name_bodies`, `_parts_name`): a kart all in one sub-assembly named every
group "car" (polish3, 12-08). Turning parts are tinted by speed
(blue slow to orange fast), the driver white, the meshes that lock a train red, free
bodies amber, floating gears violet, keyed in the panel as Stress keys its colours. The
panel is laid out as Stress's (uxfixE, 12-09): a head (the driver by its name, never
its parts' numbers; Play, the speed, the slider and where the driver is), a table of
what turns (Name, Ratio, Real, Error; six rows until Show more), and Range, Balance,
Power, Program and Record each folded under its own heading (Range and Balance open by
themselves when something stops it or it would tip; Program and Power open on a model
with a motor). `said()` keeps the words behind it with the part numbers, for a session's
check and the page; `shown_words()` is what a person reads. Play
turns the driver at the speed chosen, the slider covers the cycle (every turning part
round at least once), Worst balance (under Balance) goes to the frame where it comes
nearest tipping. `PROBE_SIZE=1440x900 tools/probe.sh uxfixe_sim_probe --pictures=DIR`
(and `-- --light`) checks the layout and pictures it beside Stress.
The turning parts are drawn where the simulation puts them (`BrickWorld.set_drawn`):
the model, the lattice, the history and `world.revision` never move. With a body
named after a planet and another as the reference (Earth by default), periods read in
its years against NASA's sidereal periods ("Mars arm: 1.96 Earth years; real 1.8808,
+4.2%"), the planets and the bodies targets= names listed first (`Simulation.listed`; the
orrery's sixteen fastest bodies were all gear axles). The balance is `Shell.weigh_balance`
over 72 frames of the cycle, the polygon
and the centre of mass on the floor, and the turning part furthest past the base's
edge named. Record draws one turn of the reference (or the driver) through
`StudioRender.animate` into `RenderOutput` (WebP, and on the desktop frames and an
MP4). Over MCP `simulate_mechanism` (AppTools, `SimulatePanel.for_session`) says the
same with a picture of the worst frame; record=true is a job (`ToolJobs.long_call`),
its frames counted on it, polled with `job` and stopped by its cancel.

```sh
MESA_VK_WSI_DEBUG=sw xvfb-run -a --server-args="-screen 0 1600x900x24" godot --path . \
  --resolution 1600x900 --script src/dev/simulate_probe.gd   # add -- --write to write src/dev/fixtures/{orrery_two_planets,gears_locked}.ldr
MESA_VK_WSI_DEBUG=sw xvfb-run -a --server-args="-screen 0 3200x1800x24" godot --path . \
  --resolution 3200x1800 --script src/dev/simulate_probe.gd  # the same layout at 2x
godot --path . --resolution 1400x900 -- --mcp=8795 &   # under xvfb; then
tools/mcp_check.py --port=8795                 # simulate_mechanism as a session asks it
```

Where the driver closes a loop the gear reading cannot turn (a pinion's rack, a
crank's rod and slider), or the gear reading locks and the loop does not, Simulate
takes hold of the driver as Grab does (`Simulation._take_hold`, through its own gear
reading) and draws, weighs and records Grab's poses, every rate read off them; a
gear train keeps the gear reading's poses (docs/MECHANISMS.md section 27).
`tools/probe.sh telescope_probe` checks it on five rigs in `src/dev/fixtures/`
(`rack_wheel`, `crank_slider`, `tilt_cradle`, `telescope.mpd`, `friction_arms`) and
the orrery, in Simulate, in Grab and over MCP; it ends on "telescope: every check
passed, 3 gaps left as docs/MECHANISMS.md section 27 says", and fails 15 on
cde834b2.

The probe ends on "simulate: a driver clicked, played, scrubbed and recorded, …".
It builds its two models part by part on the baseplate: an 8 driving a 24 in a
3709b (with a 16 free on the 8's axle and an 8 lying loose), then two 16s meshed
too; and mechanism_probe's orrery on two pillars, its beam and turntable base named
Frame. It clicks the 24 and then the 8's axle (each its driver, 1:3 and 3:1 the
other way), plays (every played frame's 24 turns a third of the 8's step back, to
0.0000°, read off `drawn_at`), scrubs to a quarter of the cycle, records 24 frames
and reads every one back off the renderer's copy (`StudioRender.staged_transform`,
through the panel's `frame_drawn`), finds the free 16 and the loose 8 named by
number, the locked pair named and red, Mars's year "1.96 Earth years; real 1.8808,
+4.2%", the balance over 72 frames with "Furthest out: Mars arm, 3 studs past the
left edge", Worst balance going to Crank at 329°, a recording of one Earth year
(0.7143 crank turns) with Earth turning 1.4 and Mars 20/28 of every frame's crank
step, simulate_mechanism through AppTools with a picture, and every part where it
was built, the history as deep and `world.revision` unmoved throughout. Then it opens
`orrery_two_planets.ldr` and `telescope.mpd` as File, Open does (`_open`): the orrery
from its Crank turns "3 of 3 joints", Earth 1.4 and Mars 20/28, and Play plays; the
telescope's Tilt wheel, clicked, turns (not locked) and Play plays. On pre261
905153126, where kinefuncs read a named base from the model's largest body, both
lock and the probe fails 11 (kinefix). Pictures:
`shots/simulate/1_train.png` … `4_orrery_worst.png`, `5_session_picture.png` (the
hero view a session gets), the recordings in `shots/simulate/{train,orrery}/`.
On 2026-10-13 under a load of 50 on this box a 24-frame Quick recording took 79-88
s, so over MCP a recording is a job, and mcp_check polls it to its end. With the solver broken on
purpose (the two sides of a mesh pulling the same way, `_row`) eight checks fail:
both clicks' ratios, the readout, every played and every recorded frame of the
train, Earth's and Mars's rates and the recorded year; put back, all pass.
`mcp_check` opens the two fixtures (written by the probe's `--write`) as a session
can, and checks the driver, Mars's year, the balance, the picture (or, headless,
that it says why there is none), reference= and targets= (Earth 0.5102 Mars years
against 0.5 asked for, +2.0%), a refusal, record=true (a job at once, polled to its
end, the WebP and MP4 read off disk), and the locked train's meshes and floating gear
by number. Any call that becomes a job (past 20 s: a windowed app weighing and drawing
the orrery on a loaded box) is followed with `job` as a session would
(`followed`). Run the windowed app with its own `XDG_CONFIG_HOME` whose
`user-dirs.dirs` points Downloads at a scratch folder: a recording saves where
Render does.

Where the motion stops (`Simulation.begin_stops`, docs/MECHANISMS.md section 39):
over the cycle, forward and back, Simulate finds the first turn where two moving parts
meet by their exact shapes (said "MEETS", the pair tinted red), a loop's ends
(`Linkage.reach`), and a motor's stall by the weight it lifts (PF M, L, XL, E-motor,
9 V; SPIKE Prime, Robot Inventor and Technic large and medium angular, SPIKE Essential
small angular, Powered Up L, XL, simple medium and Boost medium, each at its own volts:
`Simulation.MOTORS`, sources in its comment; "STALLS ... it gives at 7.2 V ... Gear it
down", else its speed at the heaviest). A motor whose case moves and reaches the base
only through its own output (`Simulation.unfixed`) is weighed against nothing and said
"NOT FIXED: the ... is on nothing the base holds still ... Fix its body to the frame";
a case carried by a turntable or arm something else turns is weighed as before. A motor's output turns in its case
(`Simulation.split_output`, `Mechanism.OUTPUT`): its face's axle hole, or a SPIKE hub's
axle and four pin holes and the cross hole through to its back; the case's other holes
hold it to what it is pinned to. A file's own copy named for a motor ("42114 - 69730") is
that motor, and so is a sub-model of the motor's number holding its pieces and its hub.
`list_motions` names each motor with its stall, its
speed and its volts. A gear train's sweep goes a pair at a time over the whole cycle
(`Simulation._fast_one`, sweepfast; docs/MECHANISMS.md section 39): each pair the
parts' reach leaves, by rings about a line both go round (boxes, then convex pieces),
swept apart by its speed bounds and near every 2 LDU, one turn of its own if it
repeats; a drag's loop or a held train keeps the old step-together sweep.
`tools/probe.sh sweepfast_probe` ends "sweepfast: PASS (0 failed)": the orrery's
whole cycle (285.83 crank turns on, one back) in 0.5 s of work (8c0a5b28d: about 1.9
h; 2179 s for its 64 turns), no slice of the panel's 6 ms (`STOP_SLICE_MS`) past 12
ms, nothing met; the kart as the old sweep says; a 1 x 1 brick 30° ahead of Venus's
arm met by #335 at 27.3° and by #355 at -24.1° back, as the old sweep meets it.
`-- --cross` (minutes: the old sweep runs beside it) adds Venus behind, Mercury's
beam ahead, a brick inside Mercury's gear ring (its quarters' boxes sweep it, their
band never: met by neither), and the kart part furthest from its joint's line, each
crossed with the old sweep. `showcase_turns` sweeps the orrery's and the kart's whole cycles.
`tools/probe.sh sweepdiff_probe` (~3 min) ends "sweepdiff: PASS (0 failed)": 60 seeded
cases (a brick at a drawn angle, distance and height by a moving part of the two-planet
orrery, the kart and the showcase orrery), each swept the new way and the old on one
reading, the same first meeting on and back to 0.5°, or where the exact judge every 0.05°
first meets when the old sweep meets late; `-- --seed=N --cases=N` another draw, `-- --only=N`
one case with each bisection said. A pair whose next test falls past another pair's
meeting is tested at that turn (`Simulation._sweep_pair`, simopen).
Opening Simulate (simopen): the panel takes the drag's joints (`grabbing`, set as it is
made), reads the mechanism on a worker at any size where there are threads, and for a
model with a gear train up to 1,500 parts finds it read ahead
(`Main._read_simulate_ahead` on `GrabDrag.joints_read`: the panel's script compiled and
`SimulatePanel.read_ahead` on a worker; page state `simulate_ahead`); the drive's loops
come a drag a frame (`Simulation.hold_step`), and the cycle's poses, its weighing (by
parts x poses, `Shell.weigh_balance`) and the arm furthest out on workers.
`tools/probe.sh simopen_probe` ends "simopen_probe: PASS (0 failed)": Alt+U on the orrery
to the readout under 1 s (229ee0062: 1.7 s, one frame 0.9-1.1 s) and no frame past 50 ms
until the stops are said; `panel.took` / `window.brickworksSimulate.took` say each step in
ms from the press. In a browser, `tools/web/simopen_flow.mjs` (local only) on a local
export (sweepfast's FINDINGS before: 21.1 s, one 15.6 s frame). The panel's line under
the readout says it, in the theme's bad (`FieldError`) only when something stops the
driver; a train that goes all the way round with nothing meeting is said in the readout's
ink (orreryclip, 2026-12-08: motion_probe's arm checks both, alone and against the beam). **Go to the stop** turns the driver there, the slider and Play go
no further, and `simulate_mechanism` returns the same lines with its picture taken at
the stop. Over MCP the meets are checked over the cycle, or over `turns=` of the reference
when that is more (reds16: the tellurion's cycle is 24 crank turns, its Moon on the Lid's arm
is back only after 120): `tools/probe.sh simturns_probe` ends "simturns: PASS (0 failed)", a
1 x 1 round plate just outside the Moon's globe on a turn of the second year (the one nearest 30
nothing reached in the first) met only over 48 turns. `tools/probe.sh motion_probe` (`PROBE_SIZE=1280x720` for the small window,
`-- only=arm|fourbar|motor|spike|loose|pul|hub|pieces`) builds eight models part by part and ends on
"motion: an arm meeting a beam at 140° said there, a four-bar's range against its closed
form, a Power Functions M, a SPIKE Prime large and a Powered Up L motor that stall
lifting their load said and stopped at, a motor on nothing the base holds said NOT FIXED,
a beam pinned to a SPIKE hub turned by it, a
motor drawn in its pieces turning its hub, and the model never moved": the arm meets the beam at 140.54° (to 2°) and -148.23° back;
the four-bar's crank goes +80.47° / -80.48° against ±80.41° (to 1°); the PF M motor
through 9:1 stalls at 25.400°, worked 25.400°, asked 14.67 N·cm against 11, and
unloaded goes round at 397 rpm. The SPIKE Prime large angular motor, pinned through its
underside to a Technic plate, and the Powered Up L, long-pinned through its back end,
each lift ten 2x8 bricks through the same 9:1 (13 parts, 49.31 g, their middle 171.8
LDU above the arm's axle: 29.91 N·cm at the motor): the SPIKE stalls at 26.300°, worked
26.300° (25 N·cm at 7.2 V), the Powered Up L at 26.709°, worked 26.708° (26 N·cm at
9 V), each to 1°, its case held with the base; simulate_mechanism says the SPIKE's stall
too. The same SPIKE rig with its column, plate and pins left out (`only=loose`), its case
on its output's axle alone, goes all the way round and is said NOT FIXED in the panel
and over MCP, nothing weighed (on 02196167c it said STALLS at 26.1°). A beam pinned by two pins to a SPIKE
Prime medium angular motor's hub, no axle, is the driver its motor turns, on the hub's
line, the pins going round through the hub without meeting it ("turns it with nothing to
lift: 185 rpm, its speed with no load at 7.2 V"). A Technic large angular motor drawn in
its pieces, as 42114-1's steering motor is (a sub-model "69730" of u9367, u9368, u9390,
u9391 and the hub u9363p01; `Simulation.motors_in`), turns an axle in its hub, the pieces
one case held with the base. On stage225 before it, 19 checks fail;
on pre261 (e1c9a8831) the SPIKE, Powered Up L and hub models fail 17: nothing is driven.
Pictures: `shots/motion/<W>x<H>_*.png`.

A program for the model's motors (docs/MECHANISMS.md section 40, APP_UX9 hubprogram):
Simulate's row under the player, "Program", Run and a four-line box (`HubProgram`,
`SimulatePanel.run_program`). Words: `to 90° at 50%`, `turn -45° at 30%`, `run 40% for 2 s`,
`wait 1 s`, `repeat 3` with its lines indented under it, Pybricks' `run_target`/`run_angle`/
`run_time` read too; a speed is a share of the motor's no-load rpm (`Simulation.MOTORS`); with two
hub motors each line begins with its port A to F; a Power Functions or 9 V motor is refused as on
no hub. Each move goes as far as Simulate's stops let it (meets, the loop's end, the stall forward
and, by `Simulation.asked_back`, back). Kept in one `0 !BRICKWORKS PROGRAM {"text":...}` line in
the model's head (`ProgramLine.line_of`/`read_from`, `MetaIndex.as_written` so an unedited save is
the file), one undo step, a brought model's kept in its sub-model (`ModelStore.held_from`); a
program or line this build cannot run is named where an open says what it left out
(`ProgramLine.unread_words`). `simulate_mechanism` `program=` sets and runs it in one call.
`tools/probe.sh hubprogram_probe` (`-- only=words|plays|kept|stalls|motors|mcp`;
`PROBE_SIZE=390x844` for the phone row) ends "hubprogram_probe: all passed"; the save-path attacks
(undo and redo, saved twice, reopened, a copy, someone else's file with the line by hand, a new
program changing that line alone, a later build's word and form, a model put into another) are its
section 3, rerunnable alone with `-- only=kept`. `-- only=older` on a snapshot of the build before
(the probe and `src/dev/fixtures/hubprogram/arm_program.ldr` copied in) opens this build's file and
saves it: the PROGRAM line kept byte for byte (`MetaIndex.unclaimed`). Pictures:
`shots/hubprogram/<W>x<H>/`.

Simulate on real sets' functions (docs/APP_UX8.md #7, kinefuncs): `tools/kinefuncs.py
fetch` takes Kinebrick (github.com/erik-larsen/kinebrick, MIT, its data CC BY-SA) at
its pinned commit and each set's OMR file into `bench/data/kinebrick`; `jobs` reads
every function's parts as Kinebrick names them; `run LABEL --app=SNAPSHOT` opens each
of its 186 sets headless under heavy, from a locked snapshot, and drives every
function's controls in Simulate 1.5 radians each way, judged by Kinebrick's own rules
(works, partly, no); `table LABEL --write` writes docs/KINEFUNCS.md beside Kinebrick's
results. `--dump` keeps each set's gear reading (each part's body, the joints, gears
and meshes, the drag's joints, what each drive turned) in
`kinefuncs_LABEL_dump/SET.json` for reading why one failed; `--drag` drives each
control by move_part's drag as well (row field `drag`). With nothing given,
`tools/probe.sh kinefuncs_probe` is the MCP walk's n4 through the gate: a 24 driving
an 8 in a Technic-brick frame built beside the walk's bridge, which
`simulate_mechanism driver=` the 24 turns (the 8 three turns to its one, the other
way, "a piece apart from it, held by its largest part"), move_part turns 30° and 90°
and one undo puts back, a loose 24 still refused as floating; it ends "PASS: 0
failed", and on pre261 926a97e3e fails 4 ("it is floating").

Motors run by their cables (docs/APP_UX11.md row 7, wires, fixed by wfix after the wreview and
wfix2; `src/assembly/wiring.gd`, pure, a Later class the first screen never compiles, read by
`SimulatePanel.read_wiring`, `Wiring.places` (Flex.anchors_in reaches it through Later) and
lay_flex, in one pass over the parts: under 16 ms on Orthanc): each Power Functions, Powered Up and 9 V plug (58124c01/c02/c03, 23816c01/c02, 5306,
2726c01, 6625c01; whole wires 60656, 58118, 75652) is read as seated on contacts when its
origin is its lift (16 LDU; Powered Up 0, in a hub's port) over a battery box's, a receiver
output's, a pole reverser's, a 9 V motor's or another plug's contacts, within 1.5 LDU and
square to them; Power Functions: facing the contacts' +x forward, half round back, a quarter
round no contact; 9 V: its metal on a diagonal, so each quarter turn makes contact, two ways
forward and two back; Powered Up goes in one way only. A cable is an LDCad path sub-model of
two ends (start cap the motor, skin built or not), LSynth's run in the motor's own sub-model
(8258's LS70), a laid run of cable pieces (u9190, u9392, 993) with its plug, or a part with
its own cable (99499c01, 58120c01, 22169c01); only cable pieces make one (S1). Sources: PF
boxes 58119/64228, 9 V boxes 4760c01/74650c01 (off/forward/back), receivers, pole reversers,
hubs (a hub drawn in pieces, 42131's 22127, is no source). A motor with no cable of it drawn
turns by hand and says so; one whose cable is drawn runs as what it reaches gives, and
stops, said, when its plug is pulled. Simulate's Power row lists each source's switch, each
receiver output's lever and speed dial, each hub and its ports, and each motor's line, in the
person's language. A click with Select on a source's part in the view works its switch
(`EditVerbs.part_click` -> `SimulatePanel.take_click`, the receiver lever nearest the click),
inside a sub-assembly or a cable path as anywhere; a selection made any other way flips
nothing. Play on a motor whose cable reaches a source that is off switches it on and runs
(`Wiring.switch_on_for`). Switches are Simulate's, never written, and forgotten when another
model opens (`BrickWorld.generation`). Make, Cable, hose or chain lays a Power Functions cable
(a motor's own, 20 cm; extension wires 8886 20 cm and 8871 50 cm, contacts to contacts), a
Powered Up cable (25 cm, outlet only) or a 9 V wire (5306bc lengths, contacts to contacts),
the lengths offered by its ends, two outlets refused; "Turn the plug" for PF and 9 V. A laid
cable is an item (`Flex.items_among`, `ends_of_item`): Reshape after a reopen or undo, lay_flex
item=, Turn the plug; an LDCad extension wire's path (two plugs and its skin) too. Not done: a
cable laid again as a part it is on is dragged (FlexFollow), the IR remote's channels.
`lay_flex kind=pf_cable|pu_cable|9v_wire reversed=true` does the same over MCP and says what it
wired, why an end is refused: first what the ends are (two outlets make no cable), then a place
taken (its cable laid, a plug on it); item= lays a cable again, its own pieces and plug in no
end's way. Reading wiring writes nothing: an untouched file, and one Simulate read and switched,
saves byte for byte. `simulate_mechanism` runs the
driver as Play does (power= not given switches its cable's sources on; power=off none; a
pulled cable refuses). `tools/probe.sh wires_probe` ends "wires_probe: all passed" (`--
--only=hand,laid,42042,time` those parts alone, hand the pure readings); `godot --headless --path . --script
src/dev/wires_repro.gd -- FILES` ends "wires_repro: all passed" over the OMR power sets;
`tools/wires_sets.py OUT` writes the listing of KINEFUNCS' motorised sets and `wires_probe --
--sets=OUT --rows=ROWS` writes each set's clicks and each motor's row: what it is wired to,
its run, each KINEFUNCS function its output drives measured the KINEFUNCS way, and that it
stops with its plug pulled.

Stability measured: `stabletruth_probe` ends on "every check passed". StableLego's
eight structures (tests/fixtures/stability/stablelego, each on a 48 x 48 baseplate,
its outcome and the brick it broke under in its comments) are each judged as built,
brick by brick: the stairs of 19 and 20, 39 of 39 bricks; the sticks with two loads
and with three; 200 g on stairs of 3 and 4 levels. It prints what each stud needed
at the worst joint (stair_19 1.84 N, stair_20 2.06 N at brick 2, 200 g on 4 levels
2.00 N; stick 2.93 N held, 3.21 N came apart) and fails if the let-go into a part a
stud wide or wider is outside the window those allow. Then StableText2Brick's 150
structures (100 by a hash of their ids, the 50 most stressed): at least 95% of their
bricks agree, every brick the check brings down a false alarm; and the car still
stands up. On pre261 before it, the stair of 20, the 200 g on four levels and the
wide window fail.

Balance: `balance_probe` ends on "balance: the margins, the joints and the
counterweight come out as worked by hand, the shipped models stand, and the
worst pose is found". Its cases and their answers by hand: a 1x8 plate on one
stud of a 1x1 (the plate's weight on a 3 stud lever against 0.4 N·cm, and the
whole 2.13 studs past the 1x1); a staircase of 2x4 plates a stud further out
each (0.5 studs inside at 4, on the edge at 5, 0.5 past at 6; the root of 6
carries five plates on 1 stud against 7.2 N·cm); a tower of 2x2s on a 1x1
(half a stud, force angle atan(10/93.4) = 6.11°, no moment at its foot); a
1x1 hung under a plate (pulled by its weight); a 2x2 held only by a link
(adrift without it, carried by the foot with it); a 6x6 base with an arm 18
studs out (tips 2.8 past; the advice, w·L = m·d with half a stud to spare,
followed with 2x4 bricks, stands 0.6 inside, and Stability's own verdict says
"tips" before and not after); house, car, lighthouse, castle and kart
standing; a turntable arm over a 2x8 base, standing as built and 1.1 studs
past the front edge at 90° of the 24-pose sweep, its middle-of-the-base
counterweight m(1 + 2d) by hand, and the same pose found from a keyed
animation; and check_design's words. And each joint said by its kind
(drvrecheck F4): "1 joint overloaded", never "stud joint", for a pin; more
studs only when every joint past its load is on studs, else a second pin off
its line; the standing line ("stands, 5 studs inside the right edge", its
studs' load, its tipping) left in English in de, fr and es by nothing but a
part's name; tipped over each of the 8 edges, standing and dragged, the way
said whole ("bascule vers la gauche", "se vuelca hacia la izquierda", not the
edge's adjective after the preposition), and Stress's words for the part
pointed at, 17 ways, said in each with nothing but the part's name left in
English (drvcheck3 W; 5 fail on pre261 ee8773128). On 2026-10-13 every check was made to
fail once by breaking the code it guards (moment about the edge, the tubes,
Stability's tipping, the sweep's two ways, the floor, the ground edges, the
links, the hull's sign, the worst-pose pick, the advice's spare, the widen,
the animation frames, a sweep that moved the model, check_design's weigh
flag), each a one-line change, and passed again once put back.

Side studs: `side_studs_probe` ends on "side studs carry load as top studs do,
by the same rule" (25 checks, every part seated on the studs it goes on, read
off its own connectors). A 1 x 4 plate on two 99781 brackets' four side studs
held, and a beam of 24 plates out from it on four studs, 0.66 of 1.60 N·cm as
worked by hand; four 4070 headlights holding a plate; one headlight holding
eight 1 x 2 bricks out (0.72x, as an 87087 does) and twenty (4.3x, past where a
stud lets go, 1.71 N·cm by hand); a 30414's four side studs holding two bricks
out and letting go of 32 (8.27 of 1.60 N·cm, by hand); a plate a stud off an
87087's stud, and against a plain brick's side, held by nothing. On pre261
before snot6 the headlight read 2.31x with eight bricks and 17.4x with twenty:
its recessed stud was weighed flat across the 2.5 LDU of covers the lift saw.

`balance_view_probe` ends on "balance view: the readout, the polygon and the
centre of mass on the floor, the overloaded joint in red, the counterweight it
asked for holds it up, and the worst pose of a sweep is found". Look at
`shots/balance/1_tips.png` (red polygon under the 6x6 base, the white drop
line and ring 4 studs right of it, the posts and the first arm plate tinted,
the status line "Tips over, 4.1 studs past the right edge. Add 22 g …"),
`2_stands.png` (green, the ring just inside the right edge beside the stack
of 2x4s) and `3_swept.png` (a second, red ring past the front edge for "Arm
at 90°"). Broken on purpose, it fails on: no Working line, no tint, the
words gone with the message after 4 s, marks left after a change, no
counterweight in the words, the marks never shown, and no poses swept.

`hidden_colours_probe` (windowed) loads the real scene, its own 3D view off, and
prints where its time goes. On 2026-10-15 at load 50 it took 657 s: the main scene's
start was 461 s of it (every probe that loads `main.tscn` pays this, design_undo 398 s
and gallery_tool 384 s headless at the same load), the probe's own work 170 s. On a
quiet box the scene starts in about 20 s. It
checks: a closed box of walls has exactly its three inner bricks hidden; a gap in
the wall and a clear window in it each show the middle one; a preview, and apply
without `agreed`, change nothing; applied, only those three change, in one step,
the scheme saved and read back and the booklet's chip in the colour's hex; on the
castle through the panel's own Apply button, every part changed was hidden, every
hidden part is coloured or kept for a counted reason, the step is recolours only
and `copies_follow` finds nothing to rebuild, each colour is one the part was made
in, under 2% of the outside with the colours near it, and no part changed touches
a seen part in its colour, the outside drawn from eight sides (three never
measured from, one from below) is the same pixel for pixel while the cut-open
inside is not, and one Undo restores every colour; 75317 (a 294-part BrickHeadz with
a hidden core) opened from vendor/omr knows it is the set, refuses `agreed` alone
and takes `set_agreed`. It ends on
"the hidden parts, and only those, take colours a person can find their place by".
Pictures in `shots/hidden_colours/`. Broken on purpose, it fails on: a measure
from fewer sides (the box's inner bricks or the gap), see-through parts drawn as
occluders, a recolour of a seen part, apply without `agreed`.
`src/dev/hidden_colours_pictures.gd -- FILE…` (windowed, not in the suite) draws
before and after, outside and cut open, into `shots/hidden_colours/<file>/sheet.png`
and compares eight sides pixel for pixel.

Proves it when: every probe exits 0 with no `FAIL`, and `dimensions` ends on
"every measured part is the nominal size, exactly" — a 2×4 brick measured at
32.00 × 9.60 × 16.00 mm, three plates to a brick, 8.00 mm stud pitch. It prints
one `--` line on purpose: LDraw draws a 1.6 mm stud where the LEGO Group moulds 1.8 mm.

## Gotchas

- **Checking whether a model stands up cost 37 ms a brick.** `Stability.check`
  asked the lattice what was in the cell above every cell of every brick — 9,600
  a brick, ten million lookups for a thousand-brick model. **41s for a
  1,106-brick castle, 30s for the shipped fire station, six minutes for the ten
  thousand the lattice holds** — and the app runs it on every change. A brick's
  boxes lifted one cell is the space whatever rests on it occupies, so one bucket
  query plus `BrickLattice.shared_cells`, three subtractions and a product:
  **87ms and 58ms**, 730x and 520x. Checked against the cell-by-cell count on
  seven real pairs of parts first: identical.

  **Two answers changed and the old ones were wrong.** The graph took the box
  *span* of a turned part for the lower brick and the lattice's exact cells for
  the upper, so it disagreed with itself — the kart reported 41 joints where a
  cell-by-cell walk of the lattice finds 42. Both sides read `lattice.boxes_of`
  now. On the lighthouse the boxes find 58 where the walk finds 56, and that is
  the index, not the model: `brick_at` names one owner per cell, so where a tyre
  is registered around a hub the walk sees one relationship and the boxes see
  both. No risk appeared or disappeared on any of eleven models. (The
  lighthouse's two were slopes half a stud off the bricks below, reaching into
  the brick beside; seated on their studs on 2026-10-11, both counts are 53.)

  Rejected by measurement: skipping pairs whose boxes overlap, on the theory that
  a part inside another is not resting on it. A stud belongs to the brick below
  and reaches into the one above, so nearly every real joint overlaps — the kart
  went 42 joints to 14, the car 53 to 44.

  **The cost guard is not a clock and not a ratio of sizes.** The old version was
  linear in bricks too, with a constant 400x larger (100 bricks 3.7s, 800 bricks
  29.5s — the same curve). What measures a constant without a clock is something
  else on the same machine: the old check cost **84x** what building the model
  cost, the new one a tenth. `stability_probe` asserts under 3x, and the old code
  fails it.
- **A tall model made the check slow where a wide one never did.** Whether it
  leans or is top-heavy is asked at every course, of everything above and below
  it, and `_check_levels` summed every brick at every cut: on the owner's Falcon
  Heavy (4,242 parts, 332 plates, about seven hundred cuts) that was 3.3 s of a
  3.5 s check, and the app ran it after every change and, while the build
  animation played, about once a frame. The 800-brick wall above is forty
  courses and never showed it. Now the load above each cut is summed once from
  the top and the footprint below grown once from the bottom: 0.25 s, the same
  risks to four decimals on all eleven shipped models, the square Orthanc, run
  18's 8,506-part tower and run 1's Falcon. `stability_probe` holds the Falcon
  under three times the cost of building it; the old code was twelve times.
  The contact graph on Orthanc (`models/orthanc.ldr`, 8,785 parts, 5,345 of
  them turned) was 10.4 s of an 11.0 s check, four times building it: a turned
  part's cover is a slice a cell deep for every z it spans (38 boxes on
  average, 837 for the biggest turned plate), and two covers were compared box
  against box twice, once by `blockers_boxes` to find what touches and again
  by `shared_cells` to count it (3.8 s and 6.5 s). Now the candidates are
  every brick whose bounds meet (`BrickLattice.near_bounds`), the count is the
  test, and a cover of eight boxes or more is sorted into its slices once
  (`slices_of`) so each box of the other meets only the slices at its own z
  (`shared_lifted`, which counts what the two share as they stand in the same
  pass, for `stud_joints`): the graph is 1.6 s and the check 2.2 s, 0.78 times
  building it, with every pair's count the same (all 23,501, compared
  2026-10-11) and the same 7,531 joints and verdict. `stability_probe`
  compares the two counts on every joint of a thousand of Orthanc's turned
  parts and holds the check under twice the cost of building it; the old code
  was 4.4 times.
- **The lattice stores boxes, and anything that asks it per *cell* is a bug.**
  It used to be a Dictionary with one entry per 2 LDU cell — 9,600 for a single
  2x4 brick — plus `_columns` holding the same volume again. Eight thousand
  bricks took **9.24 GB**, which is more than a browser gives the whole app, so
  the size of a model was capped by how collision was stored rather than by
  anything about LEGO® bricks. Fifty thousand bricks now cost **180 MB** and 938 ms.

  The migration's whole difficulty is that `brick_at` was a dictionary lookup
  and is now a search of the boxes near a cell. Four places asked it per cell
  and each had to become one box query — `_check_support` (the whole underside,
  800 questions for a 2x4), `_section_sits` (every cell, then all 26 neighbours
  of each), `_anything_in_reach` (a whole grown bounding volume), and
  `_count_pieces` (every cell, to find what sits on top). If you add a fifth,
  it will not look slow in review; it will quietly take the checker from three
  seconds to forty. Ask the lattice about a box.

- **Cells come *out* of the boxes, never worked out twice.** A turned part's
  cover costs a separating-axis test on every candidate cell, so computing it
  once as boxes and again as cells runs the expensive half twice:
  `BrickLattice.cells_in(packed)` expands, and `Builder.boxes_for` caches turned
  covers by part and angle, so a section of two hundred bricks pays for one.

- **`PackedInt32Array` is a value type.** `(dict[key] as PackedInt32Array)
  .append(x)` appends to a copy and throws it away. That made `compress()`
  return almost nothing, so collisions and support silently vanished — 82
  failures in `attach`. Read it out, append, put it back.

- **Measure the baseline before optimising this.** `section_probe` was 28 s and
  its four-failing-sections case 6.5 s before any of this. Three rounds were
  spent optimising the hint sweep on the strength of a guess; disabling hints
  entirely still took 42 s, which proved the time had never been there.

- **"No studs on top" is not the same as "nothing grips".** The smooth-face
  advice first fired whenever no stud *reached* the part, which
  `_studs_reaching_in` answers by sampling 5 LDU past a stud's tip — and for a
  part whose underside the occupancy left open, that sample lands in the cavity.
  A flower correctly pressed onto a 2x2 round brick was told the brick had no
  studs; it has four. Then, basing it on `stud_count == 0` instead, it
  complained about both hinges in `models/car.ldr`, because a hinge base holds
  by a hinge and the library has no connector kind for one. It is now limited to
  `SMOOTH_ON_TOP` — Tile, Slope, Panel, Baseplate — which is a positive list on
  purpose. The regression guard is that all eight shipped models produce **zero**
  complaints; mutate the category guard away and `clutch_probe` reports the
  car's two hinges.

- **Reconstructing a placement from an LDraw transform needs `_corner_cell`.**
  A placement's x is the part's *corner*; an LDraw origin is wherever the author
  put it. Dividing the origin by a stud puts a 1x1 plate half a stud out and
  invents off-grid offsets — six of them, across models that have none. Invert
  `_square_transform`: `grid_cell(origin) + _corner_cell(part, id, basis)`, and
  `_corners_in_studs` does. `grid_cell`, not `to_cell`: LDraw writes three
  decimals, so 6542's panels at x 9.999 were a cell short and named 2 LDU off
  their studs; the builder's covers, Stability and the booklet name a part's
  cell by it too.

- **Half a stud is judged by where the studs went, and the socket data lies.**
  Taken at their word — sockets and 2 x N tubes only — the catalogue refused
  477 half-stud seats in the 328 fetched real sets. `half_studs_in_sets.gd`
  settles each against the upper part's own mesh: plastic inside the stud's
  ring is a file with two solids in one place, none is a real seat the rule
  refused. Sockets are measured from the part's own edge, so a part narrower
  than a stud or with an overhang has them off its grid (3957a at 2, 2; a
  tree 4 LDU; a hinge plate 2): `_underside_of` moves them onto the grid of
  its top studs or tubes, and adds the top studs' places (4488 records two
  sockets of four). A 1 x N's post fits a hollow stud (10218, 10276), 15573
  has no post at all, 60474 takes a jumper in a corner bore, a pot's narrow
  foot sits between four studs (98374, six times in 75969), an angled tile's
  open end has a stud in it (22385, five times), an inverted slope's stud 4
  LDU down only touches the plate on it (10197), and a pig, a roll cage, a
  train base and flower stems stood on nothing but air. Now 31 of 2,828,
  none on a jumper, and the mesh puts the part's plastic inside a stud in
  every one: a sub-assembly seated half a stud off the one under it, all of
  it agreeing with itself (6542's deck on its boat studs, 7735's
  platform, 31049's cockpit, 6541's crane on its turntable), or one part
  typed half a stud out between two that agree (6598's 2x2 plate at z=70
  between a 6x10 plate and a box at z=60). Each is the probe's own case, a
  plain plate half a stud off plain studs. Half-shifted data hid too: 16
  worked examples stood half a stud off any floor as a whole (all shifted
  back), "taper" put a 1x1 on a plain 2x2's middle (an 87580 now), the
  bedside lamp's tap sat half off its jumper, and the lighthouse's eight
  slopes were half off their bricks (seated; its two overlaps were two of
  them). A stud exactly on a part's edge reaches it only on its low side
  (cell rounding), so the lamp's fault showed at two of four turns; all 73
  section-free examples pass at every turn now.

- **The corner is the footprint's, not the cover's.** For a part drawn inside
  its footprint the two differ: a 4 x 4 wing (3935) starts at -38 of a -40 box, a
  turntable's top is 36 across on a 2 x 2. Named by the cover's corner, every
  one placed at whole studs stood 2 LDU off the studs below — 24 wing tips on the
  owner's tower of Orthanc — while the wing patterns had meant the footprint all
  along. `_footprint_start` moves the corner to the *nearest* line of the
  part's own stud grid (outward only on a tie — a seat's backrest overhangs 4
  LDU, and snapped outward its corner was a stud off), read off its upward
  studs (tubes where it has none). A stud is mid-square unless the cover lies
  exactly on the half-shifted grid and not on the other, which is a jumper; a
  looser test let a tap's spout win. A part with neither, a pane or a pin,
  keeps the cover's corner, and so does a minifigure part (`_figure_part`): a
  skeleton's neck stud sits on a line and figures are put together by
  transforms. Upright parts only. `world_view_probe` checks it; switch the
  snapping off and it reports 78 placements off and the ellipse's wings 2.0
  LDU off. Changing it means rewriting every worked example that names such a
  part so it stays put (15 did, most to cleaner numbers), and
  `techniques_probe` now stands each on a floor, which found three read off
  real sets a tenth or two off the grid as a whole.

- **A vertical hole was being filled solid, which refused most of Technic.**
  `fill_cavities` closes voids layer by horizontal layer, which is right for a
  brick's underside and for an arch. A hole running *horizontally* reaches the
  edge of the part within its own layer and stays open; one running *vertically*
  is a closed circle in every layer it crosses, so it filled. Technic beam holes
  run vertically, so every liftarm in the library was solid and a pin pushed into
  one read as a collision — measured: beam 2 went from 752 voxelised cells to
  1368 filled, with both holes sealed. `fill_cavities` now takes the connector
  list and puts back its own additions inside each hole's bore, and only its own
  additions, so a wrong connector can leave a cavity open but can never remove
  plastic. Plain bricks are untouched: a 2x4 is still 9,600 cells and one box.
  The cost is box count on Technic parts only — beam 3 went 25 to 36, beam 5
  37 to 54.

- **Past 64 boxes a cover was its bounding box, holes and all.** `to_boxes`
  falls back to the bounding box when a cover will not reduce to 64 boxes,
  which over-reports and was thought safe. In a hole it refuses the one
  placement the hole is for: of 2,790 parts with a pin or axle hole a primitive
  declares, 2,104 had one filled solid that way, and none any other way —
  every Technic beam from 7 up (beam 5 is 54 boxes), every Technic brick from
  1 x 8, and 6222 and 18897, the 4x4 and 6x6 round bricks with holes (118 and
  330 boxes). The checker hid most of it, because a pin is forgiven against
  the part its `pin_hole` names (`Joints.pairs`), but 6222 has no such
  connector and was refused. Now a hole brings its own boxes
  (`occupancy.to_boxes(solid, connections)`, `HOLE_BOXES` 16 a hole), which
  keeps beams 7 to 15 (72 to 144 boxes), bricks 1 x 8 to 1 x 16 and 6222
  exact; past that the cover is the bounding box except on each hole's line,
  where it is the part's own cells (18897: 42 boxes). That carving stops at
  `CARVED_LIMIT` 2,048 boxes, past which four assembled parts (2518c01,
  2536c01, 42941, 52258p01c01) keep their plain bounding box. The largest
  cover in the library went from 64 boxes to 1,444 (42938, a curved car
  track); every geometry probe below still passes.

- **Some Technic holes are drawn without a peghole.** 6222's and 18897's side
  holes are plain cylinders turned inside out, so no `pin_hole` connector
  exists and `fill_cavities` never cleared them; where 6222's meets the tube
  inside the brick the voxeliser closed 48 of the 128 cells down its middle.
  `connectivity.rounds` finds them as bores, and `occupancy.holes` takes a bore
  as a hole when it is a pin's radius (6, within 0.5), all the way round
  (`Connection.arc`: a curved top's underside is half a bore), not along the
  stud axis, and not filled by the part's own shaft (a hinge complete with its
  pin). Along the stud axis a round hole is a tube or an anti-stud, where a
  *stud* goes, and `_studs_reaching_in` finds what a stud holds by plastic past
  its tip — cleared, a stud pushed into one would hold nothing. So 87081's
  centre pin hole, which is vertical, stays solid as a tube does. A drawn hole
  is cleared along its own length only,
  since 6222's opposite holes share a line through the tube in the middle.
  `tests/test_ldraw.py` (`test_a_round_brick_cover_leaves_its_side_holes_open`,
  `test_a_pin_in_any_hole_misses_the_cover`) holds both rules to the `.lbm` the
  build writes.

- **A bar in a loop was buried in the fill.** A handle is a bar held off a
  part at both ends, and in 2540's own layers the plate's edge, the two arms
  and the bar close a ring, so `fill_cavities` filled the gap a clip goes
  into. A clip on that bar was refused by hand and by check_design, unless it
  was held with its plate straight out from the handle: its open side then
  faces the plate and its jaw stays out of the loop. Now `occupancy.bars`
  takes every shaft a bar's size (4, within 0.5) across the stud axis, and
  where nothing but the bar, air and the fill is within `CLIP_REACH` (8: the
  thick clips are 7.6 round) of its axis along it, the fill there is taken
  back out (`_clip_rooms`). Only the fill's cells: plastic never goes. The
  plastic test is what keeps it to bars a clip can go on. Without it, every
  shaft within 1 of a bar's size had its fill taken, 2,467 parts and 1,423 of
  them minifig parts: the pin of a hip inside its legs, a pump's rod inside
  its cylinder. Upright bars are left alone. The fill never closes a loop
  round one (2921's handle was always open), and what it does close round an
  upright round is a brick's underside, where a 1 x 2's post is a bar's size.
  A bar with room brings its own boxes (`HOLE_BOXES` each), and past the limit
  each bar's room is carved out of the bounding box as a hole's line is:
  69934, a 10 x 16 plate with eight handles, was one box. Of the 4,318 parts
  with a sideways shaft of radius 3 to 5, 187 had a bar's loop filled
  (handles on plates, bricks, windscreens and dishes, rod frames, grilles,
  rigging, snowshoes) and 324 more had a bar buried in a bounding box; 511
  covers changed, each only losing cells. `PartForge` does not do this, as
  it does not do drawn holes; no element fixture moved (`pipeline.md`).
  `test_a_clip_on_a_handle_misses_the_cover` holds it for 2540, 60478, 48336,
  30236, 78257 and 69934: a 4085c on each handle, its plate out, up or down,
  shares no cell outside its bore, and 2 LDU toward the plate it still does.
  `technic_hand_probe` ("a clip on a plate's handle") does it by hand.

- **A pin cannot be found the way a stud is found.** `_studs_reaching_in` samples
  just past a stud's tip and asks who owns that lattice cell, which works because
  a stud ends up inside the part above it. A pin ends up in a hole, which is
  deliberately *empty*, so the sample finds nothing. Pins, axles and balls are
  matched connector-to-connector instead: collinear within 0.95 of a dot product,
  within `OFF_AXIS` 4 LDU of the mate's axis line and `ALONG_AXIS` 20 LDU along
  it. Do not "simplify" one into the other.

- **Which way a cylinder faces is its INVERTNEXTs, not its matrix.**
  `geometry.flatten` reverses the winding under a mirrored matrix, but only
  because mirroring reversed it first; the two cancel. Counting the mirror in
  `connectivity._round_walk` made every bar of the lance 3849 a bore (its
  cylinders are laid along z by a matrix with a negative determinant) and every
  clip's eye a shaft. `test_a_mirrored_bar_is_still_a_shaft` holds it.
- **A round joint's zone has slack, and a turned part needs more.** A square
  part's cells are those whose middles are inside it, and its boxes reach half a
  cell's diagonal (1.41 LDU) past a curve, so `ROUND_SLACK` is 1.5. A turned part
  keeps every cell its boxes touch at all, another half diagonal (1.73), so
  `ROUND_SLACK_TURNED` is 3.2. Measured with `joints_probe`: at 1.5 a turntable's
  top turned 10, 30 or 45 degrees on its base is an overlap; at 2.5 it passes.
  Only the zone grows; the joint itself still needs the axes within 1 LDU.
- **A bore is empty only between its wall and what stands inside it.** 3941, a
  2x2 round brick, is a bore 16 across with its centre tube, a shaft 8 across,
  inside it. So a joint's zone is each part's bores on that axis *that the
  other's shafts reach*, less the part's own narrower shafts in them (`cores`,
  `Joints._zones_of`). Taking every coaxial bore as empty would have forgiven
  anything overlapping the tube once a pin was in its foot; the probe's
  synthetic 3941 fails without the cores.
- **A loose fit is not a joint.** A bar 4 across in a tube 6 across (the
  bottom of 3062b) is physically clear of it, but it is also what a bar pushed
  into solid plastic would look like to a looser rule, so `ROUND_FIT` stays at
  1 LDU and that lamp (31038) stays refused.
- **A section is checked against itself in its own frame.** Checked against the
  world, a tipped section collides with itself at every angle — three overlaps,
  every time, for a model that is perfectly fine.
- **An angle has to survive a save.** Direction cosines were being trimmed to
  three decimals, which quietly straightened every section. `.ldr` now carries 8
  decimals for the nine matrix elements and 4 for the position.
- **One fault must not read as three.** An overlap also makes things float and
  come adrift; `crowded` suppresses the consequences so the report names the cause.
- **The hint that says where a section would fit was what stopped a design run.**
  Thirty-two trial placements per failing section, each voxelising the section
  against the lattice: measured at 46 s for one failing section, 82 for two and
  **182 for four** — and the relay a session talks through gives up at 180. A
  starship has four candidates, two pylons and two nacelles, so a design fighting
  its pylons made a `check_design` that never came back, and a real Voyager run
  reported "the brickworks server has stopped responding" on every call after one
  edit while the app was alive and finishing normally. Two bounds now: `HINTS_WITHIN`
  caps what one check spends on hints at four seconds and says which it was when it
  runs out (silence there reads as "there is nowhere", the answer that ends runs),
  and `_section_sits` skips the twenty-six-neighbour scan for cells strictly inside
  a brick's own extent, which cannot touch anything outside it. `_anything_in_reach`
  then asks once, before sweeping at all, whether anything of anyone else's is
  inside the box the sweep could reach — grown two plates each way and one cell for
  adjacency — because a section parked in mid-air fails all thirty-two trials the
  expensive way. Four failing sections now cost **5.9 s**, and `section_probe` fails
  if a check of them takes 30.
- **The budget has to be big enough for the case it exists for.** At four seconds
  an eight-brick model with one tipped pylon was told the time had run out when the
  answer was two trials away: a rotated part is voxelised the slow way, so one
  section's sweep is about five and a half seconds of real work. Eight seconds,
  shared across sections, and the later ones get the honest "ran out of time".
- **The sweep steps in eighths of a plate, which is half a lattice cell.** A plate
  is 8 LDU and a cell is 2, so an eighth-plate step is 1 LDU and whether it changes
  any occupied cell depends on rounding inside `_cells_for`. Worth knowing before
  making the sweep cheaper by translating cached cells rather than re-voxelising —
  the obvious optimisation, and exact only on whole cells.
- **The fit window can be a quarter of a plate wide.** `_where_it_would_meet`
  sweeps ±2 plates in eighths and says "At y=3.25 it would rest against the model
  instead of running into it", because nothing else makes it findable.
- Changing the cell size changes the Python lattice *and* the GDScript one. They
  are separate implementations of the same number; `occ.CELL` and `Lattice.CELL`
  both have to move, and `tests/test_ldraw.py` is what notices.
