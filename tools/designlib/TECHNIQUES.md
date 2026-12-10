# Techniques: how official sets build what our generated builds made boxy

Every build the designers generated read boxy and plain (owner, 12-10: "not like the slop garbage youve made so
far"): their toolkit laid one-texture walls, smooth tile roofs, rectangular plates, lollipop plate trees and flat
tiled water. This file says how real sets build each of those things, from LDraw's Official Model Repository
files (`vendor/omr/files/*.mpd`: patterns only, never a set's recreation) and from photographs of the sets, and
which `tools/designlib/lib2.py` function lays it. Each function lays its technique at a place and a size, in
parts made in the colours asked, every part seated on a stud or a side stud, so check_design and
`src/dev/roof_audit.gd --gate` pass it. `tools/designlib/demos.py OUT` writes one small file per technique,
the file its proof picture is drawn from.

Frame used below: LDU (a stud 20, a plate 8, a brick 24); "proud" is out from a wall's face.

## Roofs

All three roof styles share one structure (`stepped_roof`), the one that read as a real roof in our renders:
courses climbing the pitch studs up, each a 2-deep plate strip whose front row is dressed and whose back row
carries a filler plate the next course stands on, two plates higher a stud in (38.7 degrees on average). The
dressing parts are 31-degree cheese slopes two plates tall, so each course's slope meets the next course's
lip: a continuous slope of overlapping rows, not a stair. The two top courses share one strip that the ridge
caps. Gable walls are built up under each course. Joints are staggered course to course.

### Slate (`stepped_roof(..., style='slate')`)
- Source: 21325 Medieval Blacksmith, "steps 286 to 307": rows of 3 x 2 angled-end tiles (22385) on tilted
  panels, each row 8 LDU higher and 40 further up than the last, so 20 of each tile hides under the next; odd
  and even rows staggered half a tile; colour random per tile (dark blue, blue, black, sand green); sand green
  moss plates near the ridge; a kicked eave (the lower panel 20 degrees shallower on towball joints); gable
  verges a 1 x 12 brick and 1 x 6 tile with inverted curved slopes as rafter tails. 10270 Bookshop's hoods:
  fish scales of 1 x 1 round-corner tiles (25269) on 1 x 3 plates stepped 20 up, 8 out.
- Here: 1 x 1 and 1 x 2 cheese slopes (54200, 85984) in dark bluish grey with one in five black, olive green
  moss low on the roof; the ridge a row of 2 x 1 double slopes (3044b).
- Why it reads: each row's lip throws a shadow line, the stagger hides the grid, the colour scatter reads as
  weathered stone.

### Thatch (`style='thatch'`)
- Source: no official set in the OMR has a thatched roof (all 1,576 files checked for tilted slope, cheese,
  tile and grille parts in tan, dark tan, nougat, yellow and browns). Built from 2a's staggered courses in
  thatch colours, with what photographs of thatched sets and MOCs show: a thick, rounded eave and a rolled
  ridge.
- Here: cheese slopes in tan and dark tan (5:4), a little olive moss low down; the eave thickened by inverted
  45-degree slopes (3665b) standing on the eave walls a brick below the roof and running out under the
  overhang; the ridge capped with 2 x 1 double slopes in tan. (A rolled ridge of curved 4 x 1 double slopes,
  93273, was tried: the audit found each hovering 8 LDU over the strip's studs, held by nothing, as its
  underside's pin sits a plate up.)

### Clay pantiles (`style='pantile'`)
- Source: 75980's hip roof (no tilted pantile roof exists in the OMR): 45-degree slopes studs up in dark
  orange and dark red, every course a different mix of widths so no two line up, a red double slope at each
  hip, cheese 1 x 2s along the ridge, grey patches; the whole top tilted 2.6 degrees for age.
- Here: each course alternates round 1 x 1 tiles (98138) and cheese slopes, in columns, so the round tiles
  run down the roof as barrel ribs over troughs; dark orange, reddish brown, a little dark red; the ridge
  capped with dark orange 2 x 1 double slopes.

### Shown on a cottage (`cottage`)
- The three roofs' demos stand on a cottage of the library's own walls: four `timber_wall`s turned to face out
  on every side (`place_model` turns and places a part list built along x), the front with the window and
  flower box, plaster gables built up under the courses. A roof's technique reads where it belongs.

## Trees

### Broadleaf: oak, blossom, apple (`deciduous_tree(..., species=...)`)
- Source: 21318 Tree House: a trunk of 1 x 12 bricks round a Technic core with panels hung on side studs
  (eight flats read as round), root buttresses of inverted arches and slopes reaching 184 LDU from the axis,
  dark brown only as streaks; the crown 11 arms in three tiers on hinge plates, each arm carrying 6 x 5 leaves
  (2417) in bright green and dark green (53:35) stepping down and out, leaves turned in 15-degree steps. 21325's
  tufted fruit tree: stems of 3 leaves at three heights, apples (33051). 10281 Bonsai: blossom pads of pink and
  white on leaf studs.
- Here: roots of 45 and 33-degree slopes, cheese slopes and double-convex corners round the trunk's foot in
  reddish brown and dark brown; a 2 x 2 trunk of bricks with studs on four sides (4733) whose every outward
  side stud carries a round plate, a tile or a cheese slope turned out (bark); a cross of 2 x 8 limb plates;
  twigs of round bricks two heights so the four low leaf clusters step past each other; a hub, then four high
  leaves climbing in a spiral, two plates a step, so none touches another and the crown rounds off; small
  three-leaf plates (oak), flowers (blossom) or red round plates (apple) on the leaves' studs, never where a
  leaf above would meet them.

### Fir (`conifer`)
- Source: 561412 and 31038's pinwheel conifers: 33-degree 3 x 1 slopes round a 2 x 2 core at one tier,
  45-degree 2 x 1s at the next, a 75-degree cap; tiers 32 LDU apart, each a quarter turn on.
- Here: tiers on 4 x 4 plates round a 2 x 2 round core: wide tiers of 3 x 2 33-degree slopes with 3 x 3
  double-convex corners at the foot, 45-degree 2 x 2 slopes and 2 x 2 double-convex corners above, each tier
  overhanging the slopes of the one below like whorls; dark green with some green; a 2 x 2 cone on top; the
  trunk shows under the first tier.

## Rockwork (`rockwork`)
- Source: 40782's cliff: 45-degree pieces at the foot, 65 and 75 above, dark bluish grey to light bluish grey
  to tan 17 : 8 : 2. 5770's shoreline: one brick-high ring alternating grey and pitch every 40, its toe
  wandering. 10315's rock bank: wedges and slopes in two layers, a piece built studs up and hung on its side.
- Here: a heightmap of lumps, higher at the back; each layer a brick, its edge ringed with slopes running down
  and out over the layer below (45-degree 1 and 2 wide, 33-degree 3 long where nothing stands on their sloped
  middle, double-convex corners, cheese slopes on a plate), its middle bricks; every part above stands only on
  a stud of the layer below (the layer below's bricks and slopes' high ends); dark bluish grey, light bluish
  grey and dark tan 6 : 3 : 1; the top's open studs covered in moss (sand green, olive, dark green) and grey
  tiles, a tuft here and there.

## Water

### Stream (`stream`)
- Source: 21318's stream: trans clear 1 x 2 plates over dark azure, a plate below the grass, 1 x 2s running
  with the flow, turned at the bends, dark green wedge plates overlapping the water's edge. 10315's pond:
  trans light blue tiles 32-40 below the lawn, the bed's colour telling the depth (black under the deepest).
- Here: the bed plates shaded by distance from the stream's line (dark blue, blue, dark azure, then tan sand),
  trans light blue tiles over the deep and trans clear over the shallows, a plate over the bed, running along
  the flow; stones of round bricks breaking it with foam of white and clear round plates round them; lily pads;
  banks a plate over the water with their edge rolled down to it in green cheese slopes; reeds (grass stems on
  a plate), tufts and flowers at the edge; turf of three greens in patches, round tiles, a few studded plates.

### Waterfall (`waterfall`)
- Source: 40782's stepped cascade: pools at four heights, each lip a bracket holding two trans light blue
  cheese slopes studs out, bulging 4-15 LDU over the edge, three cheese slopes hanging at the last spill.
- Here: rockwork rising to the back with a two-stud notch in its face; down the notch, columns of trans clear
  round bricks in front of a sheet of trans light blue bricks, the lip curling over in a clear cheese slope; a
  channel of tiles across the cliff's top feeding it; a pool shaded by depth with white and clear foam round
  the fall's foot.

## Walls

### Half-timbering on a stone plinth (`timber_wall`)
- Source: 21325's walls: posts are vertical 1 x 8 tiles every 100 LDU on stacks of 32952 (1 x 1 x 1 2/3 with
  two side studs, so tiles of any length seat on its 20-LDU pitch), 8 LDU proud of white infill; a sill of two
  horizontal 1 x 8 tiles, rails of 1 x 4 tiles; braces are 4 x 4 macaroni tiles; a few tan embossed bricks in
  the white read as worn plaster. Its ground floor: six courses of embossed bricks (98283) in a running bond,
  sand green thinning upward (12/0, 4/2, 2/1, 0/2...), quoins of tiles on 26604 corner bricks. 10246: a dark
  embossed plinth course and a light band course.
- Here: a plinth of embossed-stone courses (98283, 15533, 1 x 1s) in two greys with sand green moss at the foot
  thinning upward; a sill beam of horizontal tiles on bricks with side studs (30414, 11211, 87087); posts of
  vertical tiles on 32952 columns; plaster panels of white bricks and plates (a tan brick now and then); a
  mid rail and a head beam of tiles on side-stud courses; posts and beams dark brown.

## Windows and doors
- Note: the set's right-hand pane is the left one mirrored (a matrix that turns the part inside out); the app's
  joints do not read a mirrored pane as seated in its frame, and the audit finds it held by nothing. The
  library lays the left pane only: the casement stands open on the right.
- Source: 21325 Step 50: a 1 x 4 x 3 window (60594) with two latticed panes (60607) set in it (offsets copied
  from the file), sill and lintel of door-rail plates (32028) standing proud. 10243: French windows with
  shutters of 1 x 3 and 1 x 2 bricks on door-rail jambs; a flower box of a 1 x 10 ledge, cheese end caps, a
  soil plate, leaf plates turned across each other, flowers stacked on alternate studs. Its door: a 1 x 4 x 6
  frame (60596) with the door (60623) 32 LDU along and 5 back in it.
- Here (`place_group` with `WINDOW_1x4x3`, `DOOR_1x4x6`, used by `timber_wall`): the latticed casement on a
  2 x 4 sill plate standing a stud proud of the wall, a flower box on the sill's front row: a dark plate of
  soil, three-leaf plates on every second stud turned away from the wall, a round plate of colour on each.

## Landscaped bases (`landscaped_base`)
- Source: 21318: turf rolling over the edge: a one-plate rim, a stud of slope on it, the ground a plate higher,
  27 of 29 slopes facing out, 33 and 45 degrees mixed, green, dark green and dark tan (9 : 5 : 3). 21325: the
  base edge broken into two levels, half the edge cells showing the lower plate, round tiles. 10315: a curved
  SNOT plinth, one moulded profile and no studs.
- Here: a plate of earth; the turf rolling out over a one-stud rim in slopes (45 and 33 degrees, one and two
  wide) and double-convex corners, mostly green, some earth; the ground a brick up, tiled in patches of three
  greens with a few studded plates and round tiles; a winding path of tan and dark tan tiles with round
  stepping stones; a terrace a brick higher at the back behind a retaining course of embossed stone with a
  coping of tiles; flowers in clumps of one colour, each a plate up on a round green plate; tufts.

## Props (`barrel`, `crate_stack`, `lamp_post`, `log_pile`, `fence`, `props_yard`)
- Source: 21325: barrels (2489) upright with a lid tile, or lying with a tap; firewood of round bricks lying
  studs out, rows nesting in each other's gaps; a lantern of a trans yellow round brick under black; the anvil
  of five black parts (98100, 47905, 59900, 60897, 54200). 10243: spindled fence sections (30055) every 80 LDU
  following the edge.
- Here: barrels with round lids, 2 x 2 x 2 crates side by side (a crate has no studs on top: one stacked on
  another, or a lid, is held by nothing), firewood of round bricks stood on end with tan round tiles for the
  cut faces, a street lamp (a round foot, a post of black round bricks, a trans yellow round brick under an
  inverted dish hat, a cone), spindled fences, a bench on round-brick legs, on cobbles of tiles and round tiles
  in greys and tans.

## Rules every module keeps (what the physical check taught)
- A part stands on a stud: a slope's sloped part and a cheese slope's face carry nothing; a layer above sits
  only on studs of the layer below (a slope's high end, a brick, a plate).
- Parts that reach past their own cell (a 33291's tabs by 2 LDU, a 32607's leaves by 17, a 2417 leaf's 50 back
  and 70 forward) get their own height: a plate up on a round plate, or two plates over the leaf below.
- Sideways parts stand on side studs: 32952 columns for vertical tiles (studs every 20 LDU), bricks with side
  studs for horizontal tiles (the stud 14 over the brick's foot).
- Copy a group from the official file whose parts sit in each other (a pane in its frame) rather than placing
  them by box. Never a mirrored part: the app's joints do not seat one.
- A part with no studs on top (a 2 x 2 x 2 crate) carries nothing; a curved 4 x 1 double slope seats a plate
  lower than its box says (it hovers over a flat strip); bricks with studs on four sides cannot stand side by
  side (their inner studs meet).

## Proof (2026-12-10, bench/results/techlib-2026-12-10/)
- `audit/a6.log`: all twelve demos `AUDIT PASS` (held, no intersections, roofs seated, stands, one piece).
- `renders/v8_*/answers.txt`: each opened in the app, `check_design` says "One piece" and "stands".
- `contact_sheet.jpg`: each demo's Best render beside the reference photograph (`refs/`).
- `timing/TIMING.txt`: a 2,232-part and a 3,111-part file open in 1-2 s, check in 5-6 s and save in under a
  second; the gate's audit with Tested's stands takes 7.5 s on the first.
