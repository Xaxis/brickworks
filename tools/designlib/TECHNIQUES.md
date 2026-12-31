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
- Here (redone after the lead's look at v7, which read as a random grey/black grid): 1 x 2 cheese slopes
  (85984) in a running bond, every second course starting with a 1 x 1 half slate so the joints break; each
  course laps the one below by a plate, its lip throwing a shadow line; dark bluish grey with one in twelve
  black, the eave course all black; no moss; the ridge capped with 2 x 1 double slopes (3044b).
- Why it reads: each row's lip throws a shadow line, the bond hides the grid, the black eave grounds it.

### Thatch (`style='thatch'`)
- Source: no official set in the OMR has a thatched roof (all 1,576 files checked for tilted slope, cheese,
  tile and grille parts in tan, dark tan, nougat, yellow and browns). Built from 2a's staggered courses in
  thatch colours, with what photographs of thatched sets and MOCs show: a thick, rounded eave and a rolled
  ridge.
- Here (redone after the lead's look at v7, which read as smooth tan tiles, then after the critic's "rubble,
  low boxy cap"): straw laid in courses, each mostly one tone, tan and dark tan in turn with a little olive;
  every second course a band of grille tiles lying flat between cheese lips, the others a full row of cheese
  slopes, so each course reads as a row of bundles with a shadow line under it; the verges turned sideways; a
  deep eave overhanging two studs on two layers of inverted 45-degree slopes (3665b) in dark tan, each
  standing on the outer stud of the one below, the walls ending two bricks under the roof; a plump scalloped
  ridge of 2 x 2 domes (30367b) along the ridge strip. (Two rolled ridges failed
  the audit: curved 4 x 1 double slopes, 93273, and 2 x 2 curved slopes back to back, 15068, both hover 8 LDU
  over the strip's studs, their tubes a plate up inside them.)
- Pitched (the demo since the lead's look at w8, `hinged_roof`): the same courses laid on the tilted panel,
  quieter (no round-plate dots, a course's tone held, little olive), two studs of eave overhang, and the
  ridge one continuous roll of dark tan grille tiles along the cap (the domes read as a row of buttons).

### Clay pantiles (`style='pantile'`)
- Source: 75980's hip roof (no tilted pantile roof exists in the OMR): 45-degree slopes studs up in dark
  orange and dark red, every course a different mix of widths so no two line up, a red double slope at each
  hip, cheese 1 x 2s along the ridge, grey patches; the whole top tilted 2.6 degrees for age.
- Here: each course alternates round 1 x 1 tiles (98138) and cheese slopes, in columns, so the round tiles
  run down the roof as barrel ribs over troughs; dark orange, reddish brown, a little dark red; the ridge
  capped with dark orange 2 x 1 double slopes.

### Pitched on hinges (`hinged_roof`, `cottage(..., pitched=True)`)
- Source: 21325's roof halves on tilting joints, 21343's straw roof a tilted panel of tiles; the app's own
  `src/ai/roofs.gd`, which pitches halves on the tilting hinge 3937/3938. Why: a fresh critic read every
  stepped, studs-up roof as a staircase.
- Here: tilting hinges along both eave walls (3937 on the wall, 3938 under the half; a tilting hinge tips one
  way only, so the back's pair is turned half round, as a probe found), each half a panel of two plates woven
  across each other and dressed in the style's courses as on a flat (thatch bands, the slate bond, pantile
  ribs), then tipped as one about the hinges' pins. The back half's dressed top edge stands half an LDU under
  the front half's underside, the front running on past it as the ridge's cap; the pitch is solved for each
  length of the back half and the one nearest 40 degrees (at most 45) is laid, 37.9 on an 8-deep cottage.
  Gables: plates stepped up the gable walls to just under both halves, studs clear, half-timbered (white
  plaster, a dark brown post every third row, each column's top plate dark brown, so a rafter line follows
  the roof and the steps read as timber, as the lead asked). The thatch and slate demos
  and the vignette's cottage use it; the pantiles keep their stepped courses (approved).
- The weave's joints keep off the other layer's pair lines: a panel whose two layers broke on one line came
  apart in two pieces in the audit.

### A closed ridge (`hinged_roof(..., closed=True)`)
- Why: ideas3's fresh critic, all 19 rounds on Pippin Hollow: "the halves don't meet", "the ridge off-centre", "a
  step at the ridge". The hinged roof's front half ran a stud past where the back half's top edge met its
  underside, so from the back its end stood a course proud.
- Source: 21325's ridge closes over both halves (a row of sand green plates along the apex); 10350's roofs meet
  in one sharp line under a dark ridge.
- Here: the front half ends where its end face lies on the line of the back half's dressed top: at 45 degrees a
  square end and the other half's face are one plane, so from the back the courses run on into the front's end
  with no step. The pitch is solved for each length of the back half, and for the back's top course standing on
  0, 1 or 2 plates (a raised ridge course), and the one whose front rows end nearest that line (and nearest 45
  degrees) is laid: within 6 LDU for depths 6-14 (0.6 at depth 8, 4.9 at 13). No studs or holes show.
- The cap (after the lead's look: "a cap row that clearly sits on top of the ridge along its whole length"): the
  front half's top row stands on two plates, its tiles a plate over every course (a slate or cheese lip is two
  plates), in the style's darker `cap_colour` (slate dark bluish grey, thatch dark tan, pantile reddish brown),
  the verge trim level with it. Its end runs on along the front's normal past the back's top edge; under 45
  degrees that line is steeper than the back's face (48 against 42 degrees at 42), so it stands clear. Seen from
  the front it is the roof's top line; from the side, a step at the apex.
- Slate in two greys by course, light bluish grey with every third course dark, the eave course dark; no black
  (the lead: "the scattered black tiles are back").

### Gables built sideways under bargeboards (`hinged_roof(..., boards=colour, gable='snot')`, `snot_gable`)
- Why: the critic's other standing ask: "stair-stepped gables", "the bargeboards a staircase". Studs-up plates
  stepped under a pitched roof always read as stairs, and a 45-degree edge of 2 x 2 triangular tiles (35787)
  cannot be held on side studs (its one tube needs two studs; the cells along the edge leave room for one).
- Source: 10350 Tudor Corner's gables: smooth white faces of tiles under dark verge boards; 21325's thick
  reddish brown bargeboards standing proud of the roof's edge.
- Here, three parts:
  - The verge trim: each course ends a stud short of the verge, the end stud a 1 x 1 plate and tile in the
    boards' colour, standing a plate over the courses: the roof's edge is a clean raised band, not the courses'
    teeth (the back half's top row, which bears the front's underside, keeps its trim no prouder than its cap).
    The panel under the courses keeps the roof's colour: in the boards' colour, roof, trim and frame read as one
    brown mass (the second critic), and the slates as "a tray" inside a brown box.
  - The face: a dark sill plate, then in every row a column of 32952s turned out (two side studs each 20 LDU
    apart), each column on its own 0-4 plates so its top comes within 8 LDU of the roof; tiles stand on end up
    the columns (smooth plaster, two dark posts symmetric about the middle); the eave corners, too low for a
    32952, are plates up to the roof so no dark gap shows the hinges.
  - The bargeboards (the demos and Pippin: boards and verge trim one dark colour, dark brown, as the lead asked):
    on each side a 2-wide plate (2 x 4 to 2 x 12) tiled smooth in the boards' colour, turned in
    the gable's plane to the roof's pitch about one stud of the face (a 1 x 1 plate, or a jumper over two cells
    for a half-stud place, instead of a tile there). The pivot is chosen so the board's top edge runs 1-4 LDU
    under the roof all along and its end stops nearest where it must: the front board at the apex, the back
    board against the front board's lower edge (a carpenter's butt joint); the lower end reaches the eave.
    (A lower row in the plaster's colour read as "loose white tiles turned 45 degrees" to the critic.) It stands
    16 LDU proud of the face, 4 past the roof's verge: a chimney set just clear of the verge meets its tiles
    (Pippin leaves those tiles off; the plate behind is hidden by the stack). Dark brown 2-wide plates stop at
    2 x 6: a longer board's plate, hidden under its tiles but for an 8 LDU edge, is the nearest dark colour that
    has the length (black first). Before, such a board was left off without a word, and a depth-13 gable showed
    its stepped top bare ("jagged plaster"); a board no colour can make is now a problem said.
- One plane with the roof's own trim, the boards hide the face's stepped top; at depth 8 a small gable has few
  pivot cells and the boards can stop 7-10 LDU short of the apex (depth 9: 2, depth 13: 0.8).
- Still open: both rounds of critics want a slim, 1-wide board flush under the verge (10350's). A 1 x N plate
  grips only along its middle, and no face cell's middle comes nearer than about 15 LDU under the roof (square
  to it: the column's top stays 1 LDU clear of the roof across the whole stud, the cell's middle 10 under that).
  Tried, a 1-wide board found no place at depth 9 or 18 and stopped 15-19 LDU short of the apex at others. A
  slim board wants a pivot above the face's top cells (a bracket or clip on the sill, or a hinge plate at the
  eave), not a face stud.

### A branching tree (`branching_tree(..., size='orchard' | 'big' | 'young')`)
- Why: the critic on every earlier tree: "a topiary", "coral or a Christmas tree", "a head of broccoli", "no
  limbs visible": the crowns were tiers of leaves stacked on a straight post.
- Source: 21318 Tree House's crown, eleven arms on hinge plates each carrying 6 x 5 leaves; 21325's apple tree:
  a dark trunk forking into limbs with leaf clusters and apples among them; 10281's bonsai: foliage pads at the
  ends of bent branches.
- Here: flared roots and a bark-dressed 2 x 2 trunk; at each fork a 2 x 6 plate across the trunk carries tilting
  hinges (3937/3938, the roof's hinge) on its end rows, a stud clear of the trunk climbing on between them in
  round bricks; on each hinge a limb of log bricks (30136) leans out at its own angle (12-44 degrees off
  upright) in its own direction; at its end a crown of small leaves, as 21325's apple tree (round 3, the lead:
  "the big 8-point fan clusters read as plastic stars"): a 4 x 4 hub plate centred on the limb, a 4 x 3 leaf on
  each corner stud (corners 60 LDU apart, so no leaf covers another's twig), fanned out along the limb (the inner
  pair 35 degrees off it, the outer 12; turned square across it, the crowns met the other fork's limbs), climbing
  a plate apart on twigs of round plates and turned up to 10 degrees more; over them a centre twig of two round
  bricks with a leaf pointing out; a lime three-leaf plate on each leaf's tip stud and one side stud (densest at
  the outer crown); red apples on the hub's inner studs under the leaves. Dark green low, green over, lime at the
  tips. A 4 x 3's studs, from its file: (0, 0), (+-20, 20), (+-20, 40), (0, 60) (a guess at (+-20, 60) left
  every tuft in the air in the audit). A smaller crown: the two outer corners; the smallest (the young tree's):
  a 2 x 2 hub with a leaf, and a second on that leaf's own middle stud, turned half a right angle. Each part is
  checked against what the crown has laid (no twig through a leaf). The hub's open studs take dark green round
  tiles: bare, the 4 x 4 hubs read from the hero as brown platforms of studs (three-leaf plates there reached
  under the corner leaves, 1.2 LDU into one in the audit).
  The open centre
  is capped with a tile (an apple tree is pruned to an open centre). 'orchard': 4 limbs on 2 forks, about 12
  studs across; 'upright': the orchard tree's limbs at 16-24 degrees, its crown about half as wide and higher
  (for a tree that must stand within a base's edge: at 44 degrees with the crowns of small leaves, a limb's
  leaves reached 11 studs out); 'big': 5 limbs on 3 forks, the last nearly upright, about 18 across; 'young': 4
  short limbs, two 4 x 3 leaves each, no root buttresses.
- Every part is checked as an oriented box against what is laid (and `clear`: what stands near, as a house or
  another tree); a limb takes the nearest lean that clears, then a smaller cluster, else it is left off and said;
  `away` names sides no limb grows toward (a wall there). The roots yield to what already stands (a wall, a
  base's edge): a root that would run into it is left off. A limb's crown keeps off what the trunk lays after
  it too (the round bricks up to the next forks, their ledges, the sawn top), computed before they are laid.
- Near a roof: the roof audit takes any tilted plates, bricks and hinges leaning one way, joined in one piece,
  for a roof's half. A limb leans like a half, and its limbs only lean along x or z, as the roofs do. A limb
  leaning opposite a roof's half within 80 LDU, on the side it leans to, is read as its other half ("ridge gap"),
  and one leaning the same way, steeper and below it, as a gambrel's lower half. Pippin's v27 failed so, the
  orchard tree beside the store. Keep a limb that leans along a roof's line 80 LDU from that roof, or turn
  the limb a quarter turn (`away`); a limb leaning across the roof's line never pairs.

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
- The oak (improved after the lead's look at v7, whose crown read as one flat layer): its crown opens into
  clumps, each leaf standing on a branch of reddish brown round bricks and plates 3 or 5 plates over the leaf
  below, so the tiers sit at different heights with branches showing between them; dark green low, green in
  the middle, bright green on top where the light falls. The blossom keeps its close crown.

### Fir (`conifer`)
- Source: 561412 and 31038's pinwheel conifers: 33-degree 3 x 1 slopes round a 2 x 2 core at one tier,
  45-degree 2 x 1s at the next, a 75-degree cap; tiers 32 LDU apart, each a quarter turn on. Winter Village
  sets' firs: inverted dishes stacked on their middle studs.
- Now (the lead's look at w8, the classic technique): eight layers of 6 x 5 and 4 x 3 leaves on the stem,
  each turned 45 degrees (now and then 90) from the last on its single stud, narrowing unevenly (6x5 pairs,
  a single, a pair, 4x3 pairs, a single 6x5 high up, 4x3 at the top), dark green with one in four green.
- Before (redone three times: the slope tiers read as a pagoda; a stack of inverted dishes as a cake, even with
  leaves between, the critic's "toy topiary"): tiers of drooping fronds up a reddish brown stem standing on a
  jumper plate's middle stud on the trunk: each tier two leaves back to back on the stem's stud (a leaf's own
  stud sits over its tube, so the stack goes on), 6 x 5 leaves (2417) for three tiers, 4 x 3 (2423) for the
  next two, one 4 x 3 at the top under a cone; each tier turned a quarter or three from the one below; a round
  brick of stem (or two round plates) showing between tiers; dark green with one leaf in four green; the
  trunk's bark and roots at the foot. A ragged, narrowing silhouette of layered fronds, as Winter Village and
  Alpine Lodge firs are built from leaf elements. (Learned on the way: a dish holds by one anti-stud in its
  middle; a 3 x 3 dish's anti-stud sits a plate up inside its rim.)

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
- Here (redone after the lead's look at v7: the water sat level with the banks, its reeds read as palms): the
  stream sunk between stepped banks: the bed dark blue in the middle and blue at the edges under trans light
  blue (deep) and trans clear (shallow) tiles running with the flow; a shore a plate over the water of grey
  round tiles and plates and tan and dark tan sand and gravel; behind it a bank a brick of earth higher, the
  grass's edge rolling over it in cheese slopes, three plates over the water; three-leaf water plants in dark
  green and olive a cell in from the shore where the stream is wide enough; boulders with foam round them;
  lily pads; turf of one main green with dark green and olive accents, tufts and flowers. (Tried and dropped
  after the critic: grass stems, 15279, whose curled tips read as fern fronds or tentacles; a line of white
  foam round plates over open water, which read as snow.)

### Ground (`_turf`)
- The lead's look at w8: every base was a camouflage mosaic of four or five greens and tans. Now one main
  green in big tiles, a second green in a patch here and there, a few studded plates, a rare olive or lime
  1 x 1 round tile; texture from plants, not from colour. Rock and fir ground: dark green main, green second.

### Waterfall (`waterfall`)
- Now (the lead's look at w8: still a narrow white pillar): `fall_w` columns wide on a low cliff, the demo six
  studs wide and about three and a half tall, wider than it is tall; each column's tiles a different trans
  colour and split, so the joints stagger; white foam round tiles on the row behind the lip; white round
  plates and clear round bricks for spray across the whole foot.
- Source: 40782's stepped cascade: pools at four heights, each lip a bracket holding two trans light blue
  cheese slopes studs out, bulging 4-15 LDU over the edge, three cheese slopes hanging at the last spill.
- Here (redone after the lead's look at v7, whose falling column read as a ladder): rockwork rising to the
  back with a two-stud notch in its face; down the notch a smooth sheet of 1 x 4 tiles on end, trans light
  blue and trans clear, on the side studs of a white column of 32952s (white behind the trans tiles reads as
  white water, where dark grey showed as a grid of studs); below the sheet clear round bricks and white round
  plates for spray; the lip a clear cheese slope; a channel of tiles across the cliff's top; a pool shaded by
  depth with white foam at the fall's foot.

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
- Here (redone after the lead's look at v7, which was still a rectangle with a brown rim): an outline that is
  never a rectangle, two corners cut away in steps; a frame of dark brown bricks following it with a trim of
  dark tan tiles; a pond at the front edge where the frame drops to the water's level, its bed all dark blue
  (a bright blue bed read as an opaque plate) under the biggest trans tiles that fit, trans light blue over
  the deep and trans clear at the edge, a lily pad; a shore of grey stones on earth plates round it, the bank behind it a brick
  up with the grass rolling down to the shore in cheese slopes; the ground a brick up, tiled in patches of
  three greens, a few mounds a plate higher; a path of tan and dark tan tiles with round stepping stones
  bending across, edged with gravel; turf spilling over the frame here and there; a terrace a brick higher at
  the back behind a course of embossed stone with a coping; flowers in clumps of one colour; tufts. The
  earth is two plates woven across each other (`woven`: 2-wide runs along x below, along z above), so the
  base is one piece whatever stands on it: two greedy fills of big plates left an edge column one stud wide
  in both layers, an island the audit lifted off. A run's joints keep off the other layer's pair lines
  (`split`'s avoid): 18 studs with every even joint barred needs an odd piece first (3 + 12 + 3), which the
  longest-three tries never pick, so `split` then takes the fewest pieces that bar none. Without it a hinged
  roof 16 long broke both layers on one line, half of it held by nothing (wallroof, 12-10).

## Props (`barrel`, `crate`, `sacks`, `lamp_post`, `log_pile`, `fence`, `props_yard`)
- Source: 21325: barrels (2489) upright with a lid tile, or lying with a tap; firewood of round bricks lying
  studs out, rows nesting in each other's gaps; a lantern of a trans yellow round brick under black; the anvil
  of five black parts (98100, 47905, 59900, 60897, 54200). 10243: spindled fence sections (30055) every 80 LDU
  following the edge.
- Now (the lead's look at w8: the tall tan stack read as plates): the barrel element (2489) beside two short
  hooped casks, crates single, nothing stacked.
- Before (improved after the lead's look at v7): banded casks, dark round bricks for the staves between round
  plates in a metal grey for the hoops (one tall with a waist hoop), a round tile for the head; slatted crates
  of 1 x 2 bricks with grilles (the grooves are the slats) under a lighter tile lid, one stacked on a lidless
  one; grain sacks of 2 x 2 domed cylinders in tan and dark tan; firewood of round bricks stood on end with tan
  round tiles for the cut faces; a street lamp (a round foot, a post of black round bricks, a trans yellow round
  brick under an inverted dish hat, a cone); spindled fences; a bench on round-brick legs; on cobbles of tiles
  and round tiles in greys and tans. Not done: a cart wheel. The 8-spoke wagon wheel (2470) mounts on a wheel
  pin, and a wheel leaning on a wall needs an angle the grid cannot give; the audit's seating of a wheel on a
  pin was not tried in the time.

## Composed (`demos.py vignette`)
- A scene on one 36 x 24 base (about 1,300 parts), laid out as the lead asked at w8: the focal point the
  cottage's door (a 1 x 4 x 6 frame and door, `timber_wall(..., door_bay=0)`), the miller standing at it and a
  visitor coming up the path toward him, grain sacks and a barrel under the window; a height change behind,
  a rock outcrop five layers high left of and behind the cottage; the oak behind on the right with the fir in
  front of it; the path bending in from the front right corner to the door; a pond at the front left; open
  grass between (`landscaped_base(..., planting=0.35)`). The cottage is thatched on hinged halves. Each
  structure is built once in a scratch model to find the ground cells it takes, which the base leaves as
  open studs for it.
- Figures (`minifig`): a standing figure's parts at the places a standing figure in an OMR file has them
  (10020's minifig 1: legs, hips, torso, arms turned out 10 degrees, hands, head, hair), placed by the file's
  own origin (the feet's middle) rather than by a box, with today's legs (3816c/3817c, 1.25 LDU back of the
  obsolete ones, by their own help line). Placed by a box they hovered 4 LDU and stood 1 LDU off their studs.

## Rules every module keeps (what the physical check taught)
- A part stands on a stud: a slope's sloped part and a cheese slope's face carry nothing; a layer above sits
  only on studs of the layer below (a slope's high end, a brick, a plate).
- Parts that reach past their own cell (a 33291's tabs by 2 LDU, a 32607's leaves by 17, a 2417 leaf's 50 back
  and 70 forward) get their own height: a plate up on a round plate, or two plates over the leaf below.
- Sideways parts stand on side studs: 32952 columns for vertical tiles (studs every 20 LDU), bricks with side
  studs for horizontal tiles (the stud 14 over the brick's foot).
- Copy a group from the official file whose parts sit in each other (a pane in its frame) rather than placing
  them by box. Never a mirrored part: the app's joints do not seat one.
- A part with no studs on top (a 2 x 2 x 2 crate) carries nothing; curved slopes (93273, 15068) hover a plate
  over a flat strip in the audit; bricks with studs on four sides cannot stand side by side (their inner studs
  meet).
- A dish holds by one anti-stud in its middle: it needs a stud there (a jumper plate on a 2 x 2); a 3 x 3
  dish's anti-stud sits a plate up inside its rim.
- A plate layer whose top carries only tiles and plates is tied to nothing beyond its own pieces: lay the
  layer under it in long pieces that reach under something that bridges (a brick, a long plate).

## Proof (2026-12-10, bench/results/techlib-2026-12-10/)
- `audit/a13.log` (the app as of pre261 with buildlimits): all twelve demos and the vignette `AUDIT PASS`
  (held, no intersections, roofs seated, hinges joined, ridges met, stands, one piece). Earlier: `audit/a11.log`
  all `AUDIT PASS` (held, no intersections, roofs seated,
  stands, one piece).
- `renders/<tag>_*/answers.txt`: each opened in the app, `check_design` says "One piece" and "stands".
- `contact_sheet_*.jpg`: each demo's Best render beside the reference photograph (`refs/`); `critic_*/`: a
  fresh critic's verdict on each, module beside reference ("does it read as an official set's or a top MOC's
  technique?").
- `timing/TIMING.txt`: a 2,232-part and a 3,111-part file open in 1-2 s, check in 5-6 s and save in under a
  second; the gate's audit with Tested's stands takes 7.5 s on the first.

## Proof of techlib2's three (2026-12-10, bench/results/techlib2-2026-12-10/)
- `audit/a7.log`: `gable_slate`, `gable_thatch`, `gable_pantile` (a cottage 11 x 9 under a closed hinged roof of
  each texture, SNOT gables, bargeboards); `audit/a8.log`: `tree_orchard` and `tree_big`: `AUDIT PASS`, 0
  faults, one piece, stands. Without the new options all thirteen earlier demos are byte-identical.
- `renders/r7/`, `renders/r8/`: each opened in the app and Best renders; `sheets/techlib2_modules.jpg`: each
  beside the official photograph; `critics/`: two rounds of a fresh critic per module (all said no: the slim
  board and a cap standing over the ridge are the gable's and ridge's asks, taper and smaller leaf clumps the
  trees'). `final/pippin_hollow_cider_house.ldr`: Pippin Hollow rebuilt with the three (`pippin/gen8.py`, from
  ideas3's generator): 2,176 parts with its five figures, `audit/p28.log` `AUDIT PASS`, one piece, stands;
  `critics/pippin_v28.txt` on `final/pippin_hero.png` (the model 70% of the frame).
- Two tools there: `tools/clash.py FILE.ldr` lists parts whose bodies, as oriented boxes, run into each other
  (the audit's collision check in a second, before queueing it); `pippin/treespot.py` places trees in a scene,
  and `pippin/treespot2.py` adds the roof audit's reading of a limb as a roof's half (above).

## Read from the sets' own files (ideas4, 2026-12-10)

Every fresh critic of Pippin Hollow (techlib2's v33, 30 rounds) said no for the same four things: bargeboards that
read as heavy slabs with square ends, no ridge cap seen, trees with no readable trunk and crown, a plain base.
Those had been built from memory. These four are read from the official models in LDraw's Official Model
Repository (CCAL 2.0): 21325 Medieval Blacksmith, modelled by Vincent Messenet [Cheenzo], and 21318 Tree House,
modelled by Orion Pobursky [OrionP]. Each part's place was read in the roof's own frame (along the slope, out of
it) from the flattened file; the reference renders and sheets are in bench/results/ideas4-2026-12-10/.


### Bargeboards on the roof's own edge (`beam_roof`)
- Source: 21325 "Steps 213 to 230" and "220 and 228". The board is not a plate turned in the gable's plane: it is
  a 1 x 12 brick (6112) standing studs-out on the roof panel's outermost stud column, tilted with the half (58
  degrees), a 1 x 6 tile (6636) on it, all reddish brown, the panel's own plates reddish brown too, so panel edge,
  brick side and tile read as one band about 48 LDU deep. Its eave end runs on past the roof: under it an inverted
  curved slope (24201) and an inverted 45 (3665a) make a bracket, a curved-top brick (6091) turns up at the tip.
- Here: on each half's verge columns, every row from the eave to the beam's corner, one straight run in one
  colour: `board_rise` plates under the tiles (3, the default: 21325's brick, two plates proud; 1, a plate, flush
  with the slates) over the panel. The panel is laid in the boards' colour, as 21325's: a fascia line along the
  eave. A verge two studs out (`gable_overhang` 2, or a pair for the low and high ends) also hangs a 1-wide brick
  under the panel (not under the top two rows, where the halves' hung bricks would meet). The gable under it is
  best `gable='slope'` (below), which needs no hung brick to hide a stepped top.
- The audit: with the brick (board_rise 3) the modules and Pippin pass (p14: 0 faults); with a plate (board_rise
  1) it finds a "ridge gap" between the halves (22-31 LDU, nothing over it), on a verge two studs out (p6, p7,
  mod/a5) and one stud out alike (p14t; mod t1_9, t1_13 under the flat 'tile' dress), with or without a ridge-board
  brick hung under the beam's end. The critics keep asking for a board "one plate thick"; it fails the audit.
- The audit reads any group of parts turned off the grid as a roof half: a tree's limb leaning exactly opposite a
  roof's half within about two studs of it (Pippin's young tree's -x limb before the apple store's right half, 15
  LDU by the audit's measure, nearer than the store's own other half) is paired with it as a ridge and failed as
  "ridge gap" (p10-p13). Keep limbs that lean along the same axis as a roof's halves out of its reach (`away=`).
- Tried and dropped, after fresh critics: two plates and a tile over the panel with the hung brick and a kicked
  foot past the eave (i2: "thick, stepped stacks of plates that fan out like the pages of a book", "a curled
  hook"); 21325's brick and tile with a curved slope easing the eave end (i4: "thick separate slabs", "they kink
  partway down, they flare out at the bottom": the curved slope stands a plate over the tiles).

### Flat slates on the halves (`beam_roof(..., style='tile')`)
- Here: each course of a half dressed in flat 1 x 2 tiles in a running bond (every second course starts with a
  1 x 1), each tile's tone drawn on its own: dark grey mostly, light grey one in eight, sand green now and then. One
  smooth plane with its joints showing, where the 'slate' style's rows of 30-degree 1 x 2 slopes read to the
  critics as stairs (i12: "each slate course is a plate stacked one step back from the one below, so every roof
  face looks like a staircase"; "cover it in staggered 1x2 and 1x3 tiles... so nothing stepped shows"). An even
  mix of the three tones (6:3:1) read as a camouflage patchwork in the hero.

### A ridge beam over both halves (`beam_roof`)
- Source: 21325 "Steps 150 to 309", "Step 308": the halves stop about four studs apart; across the gables a level
  beam of 2-wide plates (2 x 12, 2 x 3) stands on 1 x 1 round-brick posts (3062b) down between the halves, plates
  over them, sand green 2 x 6 and 2 x 2 plates on top: the ridge cap, a row seen the length of the roof. At each
  end a horn: a 1 x 1 brick, an inverted 1 x 3 x 2 arch and a curved-top brick standing on the beam's end.
- Here: the beam on the apex, 4 studs wide over an even depth, 3 over an odd one (a 4-wide beam half a stud off
  the apex left no pitch at which both halves meet it: searched); a lower layer of 1 x 4 (1 x 3) plates across
  every stud, strips of plates along it; the cap in the slate's dark grey: 45-degree 2 x 1 slopes back to back
  (3040b) over four rows, cheese slopes turned out on a plate-and-tile middle over three. Each half's pitch is
  solved on its own (near 45; 58.9 over depths 8-10, 21325's own 58) so its top edge stands at the beam's lower
  edge, 0-4 LDU outside it (the bargeboard's top end then passes outside the beam's corner), and its end 1-1.9 LDU
  off the ridge board: a run of bricks hung under the beam between the halves, which the audit reads as the cap
  joining them (within its 2 LDU, box to box; at up to 3 LDU off the audit said "ridge gap"). The beam stands on
  the gables' middle rows (`snot_gable(..., exact=)` builds those columns up to its underside).
- Over three rows the cap's verge columns are in the boards' colour, so the grey ridge stops at the bargeboards
  and the two boards meet over the apex in one brown cap (i10: "a flat grey strip running past the gable ends...
  an official ridge stops at the bargeboards"). Finials only when asked for (`finials=True`).
- Tried and dropped after the critics: tiles on a 3-wide beam with a turned finial on each end (i2: "a wide flat
  slab carrying cone spikes"; "a single row of double 45-degree slopes" asked); a round brick and cone on every
  ridge end (i8: "the same cone finial on every gable makes it look repetitive"; i10: "a spiky cone finial at
  every end").

### A gable filled studs up to the roof line (`slope_gable`, `beam_roof(..., gable='slope')`)
- Source: 21325 "Steps 213 to 230": under the bargeboards the gable's white infill ends in slopes, white 45-degree
  2 x 1s (3040b) and 65-degree 2 x 1 x 2s (60481), the plaster's top edge one diagonal under the board, with
  reddish brown timbers in it.
- Here: on the gable wall's top a timber sill, then courses of 1-wide bricks, each as wide as the roof over it
  allows with 1 LDU to spare, each end a 33-degree 3 x 1 (4286) or a 45-degree 2 x 1 slope (3040b) running down and
  out under the halves; two rows symmetric about the middle in the timber's colour (posts); a ridge beam's middle
  rows built up to its underside in timber wherever they stand alone over the plaster (a king post: in the
  plaster's colour the critic saw "a column of white wall bricks poking up between the boards to the ridge", i8).
  Rows only partly under the halves (open above them to the beam) rise to the lowest underside over them.
- Under a steep roof (58.9 degrees, 21325's store pitch) an end is a 65-degree 2 x 1 x 2 (60481) wherever its high
  cell stands clear two courses up and the course over it would lay no brick beside it: it fills both courses at
  that end. 45-degree ends a course apart under that pitch read to the critics as "a staircase edge with brown
  holes along its lower edge" (i13, i14). Shallow roofs keep their 45 and 33-degree ends.
- Two roofs side by side: where a lower roof's verge runs up toward a higher roof's (Pippin's apple store under
  the house's eave), the two boards cross in an X from the front (i8); leave the lower roof's board off that verge.
- Why: the SNOT gable (`snot_gable`), smooth plaster tiles on side studs, steps a whole stud each row; under the
  beam roof's boards the fresh critics saw it every time ("the white infill climbs in one-stud steps... a jagged
  staircase edge", i7; "the plaster fills the gable in visible stair-steps", i4). Its tops in the timber's colour
  (i7) read as a dark zigzag; a brick hung under the board (a verge two studs out) hid the steps but made the board
  64-72 LDU deep ("thick slabs", i5).

### An apple tree's crown (`branching_tree(..., size='apple' | 'apple_small' | 'young_dense')`)
- Source: 21325's apple tree (in the main model and "Steps 70 to 94"): a curved dark brown trunk of two 5 x 5
  corner rounds (24599) on their sides and curved slopes, limbs of plant stems with bars (24855, 87994) and
  animal tails, and a cloud of 1 x 1 leaves on every twig end: 29 lime and 11 bright green three-leaf plates
  (32607), 25 bright green five-petal plates (24866), apples (33051) hung among them. 21318's crown: arms on hinge
  plates, each with 6 x 5 leaves.
- Here: techlib2's limbs on hinges kept (a curved trunk of corner rounds on their sides was not tried in the
  time), each crown now clouded the way 21325's is: a three-leaf or five-petal plate on every free stud of every
  leaf (lime, green, bright green), apples (red round plates) hung out on the leaves' studs as well as on the hub,
  and five-petal sprouts on each fork's open studs (the critic's "flat brown plates across the trunk like
  shelves"; the fork's plate laid in the leaves' dark green read as "flat green plates with leaves on top", tables,
  and went back to reddish brown). 'apple' and
  'apple_small' stand on a round trunk of 2 x 2 round bricks (the bark-dressed square trunk read as "square
  bricks stacked in steps"); 'apple': four limbs on two forks over a four-brick trunk; 'young_dense': the young
  tree's two-leaf crowns clouded the same way. `fill_studs` (on for the three apple sizes): every stud still bare
  on a leaf, and every open stud of a limb's 4 x 4 hub, carries a five-petal plate (else a green round plate), so
  no flat leaf or hub shows its studs: the hub's dark green round tiles and the 4 x 3s' bare studs read to the
  fresh critic as "a flat disc of green plates with leaves pinned round the rim" (i8). The hub itself is then dark
  green, so its edge reads as the crown's underside (brown, "flat brown plates with almost no leaves", i14).
- Still short of the bar after ideas4 (every fresh critic, i8-i14): limbs of tipped log bricks on hinges read as
  "a staircase of stacked brown bricks" and the crown hubs as trays; the critics ask for 21325's own method, branches
  of bars and clips with leaves clipped at mixed angles, which this library does not build yet.

### A base's edge (`edge_rings`, `edge_course`)
- Source: 21325's base (the main model's ground): low, its edge of earth-toned round tiles (19 dark tan 98138),
  sand green and olive plates and lime leaves at the rim, no tall skirt; 21318: the turf rolling over the edge in
  slopes facing out.
- Here: no border; the ground steps down a plate at a time and every top is flush in tiles. Round the outer ring,
  in patches of four to nine studs, the grass reaches the very edge (an earth brick under a grass tile) or stops a
  stud short over an earth step a plate below it (two earth plates under an earth tile); beside each corner always
  the step, and the corner itself a plate lower again under a round tile. The ring inside is always the grass's.
  Each straight stretch is one run of long bricks, plates and tiles (1 x 1s and 1 x 2s all round with a grey stone
  now and then read as "a thick stack of short tan plates with stray grey 1x1s... patchy", i14). The earth under
  it all is the base's own colour (dark tan).
- Tried and dropped, after fresh critics: the outline cut in and out by up to two studs a brick at a time, the
  corners cut two deep (i12: "square stair-steps like pixel terrain... step down one plate at a time, and finish
  the edge with tiles"); a stud-deep ragged edge of cheese slopes rolled over earth banks with a
  round pebble one cell in four (i10: "a sawtooth of olive-green slopes at uneven heights, sprinkled with single
  tan round plates... take the upward-pointing slopes off the rim"); a pebble ledge and a dry-stone kerb of grey
  embossed bricks all round
  (i8: "a framed, striped rectangle... layered like a cake: a dark tan edge, an unbroken ring of tan and grey round
  tiles, a grey stone strip, then olive grass"); pebbles in six colours all round and one unbroken row of slopes
  ("a picture frame"); one even ring of round tiles in two tones over a dark brown rim ("a display border"). 21325's
  own edge has 19 dark tan round tiles, but its ground is a raised, irregular mound; on a flat rectangle the same
  ring reads as a frame.

## The part vocabulary (`vocab.py`, `detail.py`; partvocab, 2026-12-13)

ideas20's Monkey Onsen, 2,334 parts, used 70 different shapes; real buildings and scenes of 1,500-2,500 parts
(Modular Buildings, LEGO Ideas, Icons: 26 sets, OMR files and Rebrickable inventories) use a median of 224, and
blind judges ranked it 7/6/8 of 8 for "rougher", "simpler", "generic". `vocab.py compare FILE.ldr --scenes` says
which families a model is short in against those sets and which parts most of them use that it never places;
`vocab.py model FILE.ldr` counts a model's shapes by family as check_design does (figures' bodies and stickers
out). Onsen v4 against the median scene set (shapes): round 6 / 20.5, Technic 0 / 13.5, utensils 0 / 13, modified
plates 0 / 10.5, clips 0 / 8, bars 1 / 8, printed 1 / 8, arches 0 / 7, brackets 0 / 6, rails and handles 0 / 5,
jumpers 1 / 5, curved slopes 0 / 4.5, panels 0 / 4, containers 2 / 4, inverted slopes 0 / 2.5.

`detail.py` places those families. Every pair of parts that sit in each other is placed by the offset official
sets use (`put`: the second part's LDraw position and matrix in the first's frame, read from vendor/omr/files with
bench/results/partvocab-2026-12-13/tools/pairs.py), never by box: a tile on a bracket's upright (0, -2, -22), a 1 x 1
on a headlight brick's recessed stud (0, 10, -14; a cheese slope's foot at -6), a pin in a Technic brick's hole, a
pin joiner over it, a half pin in the joiner's far end, a bar in a clip (a 4L bar from 10 LDU behind one clip's bore
to the next, 60 LDU on), a pane in its frame, drawers in a cupboard. Each helper is built facing +z; `turned` lays
one facing another way (the low corner of its lattice parts only). Demos (`detail.py OUTDIR`), each AUDIT PASS:
masonry (rubble with stones on side studs), band (brackets with grille, plain and round tiles), window (2 x 2, 2 x 3
under an arch, round with a lattice, a casement with both panes), screen (sliding screens), railing (bars in clips),
deck (boards half a stud over on jumpers), lantern (round parts; on a turntable), foliage, stones, rim (with a koi
pond), gate (a torii), shelf (cubbies, cupboard, cups), spout (a Technic bamboo pipe), shrine (a hipped roof of
convex corners), wash (a crate, a bowl, a bottle), turned.

What the audit taught (each a fault in a first try):
- A door-rail plate's (32028) lip hangs 4 LDU below its plate in front of the course under it: lay it on a wall,
  never on a base plate with studs in front (10185 lays it over its windows and panels).
- A container box's floor (4345b) takes one stud in its middle: stand it on a 2 x 2 jumper (87580), whose single
  stud also lifts it a plate so the door's foot (4 LDU below the box) clears the studs in front.
- Side-stud stones stand 4 LDU over the ground at a plinth's first course and up to 12 LDU proud: the ground next
  to such a wall must be bare studs (no tiles), and nothing else stands in the row in front at that height.
- Two bars in one clip run into each other (7.9 LDU): one bar a clip; sections of two posts.
- A 2 x 2 bucket (48245) reaches 6 LDU past its 2 x 2, a mixing bowl (97791) 5 past its cell across: each needs a
  clear cell round it. The minifig lantern (37776) is not held on a stud; a bucket's handle (95344) seated as
  10251 seats it is held by nothing in the app's joints.
- A cup's handle reaches 24 LDU behind it: turn cups toward the room (180 degrees).
- Leaves reach past their cells (32607 17 LDU toward +x and +z at 0 degrees; 33291's tabs 2): turn them off the
  earth, a plate up, or a cell clear.
- A 1 x 2 - 1 x 2 bracket's (99780) upright stands 4 LDU in front of its row and 12 over its plate: the course over
  it is full width (10233 tiles straight onto the bracket's studs).

Rebuilt with them (bench/results/partvocab-2026-12-13/build/gen5.py: v4's bathhouse and the middle pool's
front-right corner, the rest unchanged): see that folder's FINDINGS.txt for the counts, the audit and the rank.

## A galleried town house (`gallery.py`; showcase11, 2026-12-26)

A French Quarter town house is known by its cast-iron galleries, tall shuttered openings to the floor and a stucco
face under a slate hip roof. Each is laid as the official files lay its parts (patterns only, offsets read with
partvocab's `pairs.py`):

- **The gallery** spans the whole sidewalk, five studs deep, its columns on the kerb line. Three deep with the
  posts mid-pavement read as a balcony on stilts (critic round 3).
- **The railing** (10270 Bookshop's balcony: black ornamented fences, 19121, a tile on their studs): one unbroken
  run of fences end to end along the deck's front edge, one row of tiles on them, the posts a row behind, and one
  fence turned along each end row back to the wall (four rows between the wall and the front fence). Fences
  between posts read to the lead as "heavy black boxes, one per bay with gaps at every column" (module m5); fences
  hung under the decks as a frieze made three rows of black panels, a cage that hid the front (m2).
- **The posts** (10297's columns): a cone foot (59900), a round plate with an open stud (85861), a round tile with a
  pin (20482) whose pin goes up into a stack of slim cylinders (37762, each one's bar in the next one's hole), a
  round-plate neck. Stacked round bricks (3062b) read as stacked barrels (m3).
- **No arches**: every arch tried under the galleries' edges read as black mass round the lace: a 1 x 4 x 2 arch
  (6182) as a block (m1), inverted curves (24201) as nubs (critic round 1), 1 x 4 arches (3659) under both decks
  and then under the roof alone as a solid band (critic rounds 2 and 3). The railing carries the iron.
- **Openings**: a 1 x 2 x 3 frame with its glass (60593, 60602 at 10197's offset) on a dark sill plate, a
  round-topped frame with its diamond lattice over it (30044, 30046 at 10243's offset); a lamp-lit back wall and a
  white curtain behind the glass, or the door reads as a black hole (the lead, m5).
- **Shutters**: louvred 1 x 2 x 2 shutters (3582) on shutter-holder bricks (3581) at 1591's offset, three high,
  folded flat beside each door; closed shutters are grille bricks (2877) filling the opening. Grille tiles stood on
  end beside the doors read as green bars or pipes (the lead, m5). 3581's body for placing is its brick without the
  holder knob (`lib2.BODY`): with the knob a holder turned to face -x or -z stood half a stud inside the house.
- **Walls**: courses in a running bond, the corner brick owned by the front and the sides course by course, quoins
  long and short on both faces of the front corners laid only by the wall that owns the corner that course, the
  brick ground floor in embossed masonry (98283) with plates only at the lintel band (a plate every few bricks read
  as clapboard: critic round 2).
- **The ground**: two plates of big plates, flagstone tiles, a straight kerb of tiles. A row of cheese slopes read
  as a pie crust and a fleur-de-lis tile set in the flags as a doormat (critic round 3).
- **The hip roof** (the way sets build one studs up): a ring of 45-degree slopes per course, each ring a stud in on
  the last's studs, double convex corners at the hips (3045), the ridge of double slopes (3043) closed by triple
  slopes (3048b at 10030's offset). It stands on roof plates carried a stud past the walls as an eave, a cornice of
  inverted slopes (3665b, 3676 at the corners) under it on all four walls. The gallery roof sits a brick below the
  eave on the posts at the door heads, white plates under dark tiles, a stud clear of the wall under the cornice's
  lip, so the white cornice runs the width above it (level with the eave and as thick, the gallery roof joined the
  side eaves in one hat brim round the house and hid the front's cornice: critic rounds 3 and 4). Dormers
  are built into the first two rings (cheeks, a framed window with a lit brick behind it and a plate over its round
  top, a 2 x 3 brick carrying the second ring, a gable of two 45-degree slopes with a double slope as its ridge; a
  little hip of two convex corners read as a mailbox). Chimneys rise four bricks over the eave under a plate and a
  tile, the rings closed round them on bricks (eight bricks, or twin pots, read as English Georgian).
- **Floors**: two plates, big plates (6 x 16 down to 4 x 4) in bands under 2-wide plates running across them whose
  joints keep off the bands' lines (`big_slab`): one piece in far fewer parts than two layers of 2-wide plates.

What the audit taught (each a fault in a first try): a round-topped frame's one stud runs into an inverted slope
laid over it (the side windows took a transom under the cornice); a container box (4345b) stands on a 2 x 2 jumper
(partvocab's rule again); a 1 x 4 x 6 door's leaf stands into the row behind its frame (leave that row open); a pin
in a Technic brick's hole must meet the next brick at one of its holes (a 1 x 2's hole at -10 meets no hole of a
1 x 4); a figure on a three-deep gallery puts its hands through the railing or the shutters (on the five-deep one
it stands a row back from the rail); a tile cannot carry what needs a stud (the piano's top became a plate with
tiles round its board).

## A gingerbread house (`ginger.py`; showcase12, 2026-12-27)

A gingerbread house is known by brown cookie walls outlined in piped white icing, candy-glass windows, a roof of
chocolate laced with icing, icing dripping from the eaves and candy at the door. Each is laid the way the official
files lay its parts (10267 Gingerbread House read for what it uses: 6141, 98138 and 25269 round parts, side-stud
bricks, 24201 and 15068 curved slopes in white on brown roof panels, peppermint tiles 98138p0d; patterns only):

- **Piped icing** (`iced_course`): a course of bricks with studs on one side (87087, 11211, 30414, as 10224 and
  10297 seat tiles on them) turned to the wall's outside; `dots` a 1 x 1 round tile on every side stud (a string of
  piped beads), `scallop` two quarter-round tiles (25269) on each 11211 turned so their round corners meet below in a
  lobe (25269's round corner is its own (+x, -z): stood by SIDE it shows lower right, turned a quarter first lower
  left). The corners are a bead of white round bricks (3062b) the walls' height.
- **Candy glass** (`window`): a 1 x 2 x 2 frame with its glass in a boiled-sweet colour at 10197's offset, on a white
  1 x 4 sill plate, under a curved-top brick (6091, turned to lie along the wall) as an iced crown, a bead at the
  window's top and foot each side (three a side read as ears) and a swag of scallops under the sill.
- **The door** (`door`): 10185's 1 x 4 x 6 frame and door, a white tile over the frame's top studs, between candy
  sticks of 1 x 1 round plates striped red and white, under a white thin-top arch (15254) whose feet stand on the
  sticks; behind the arch's opening the wall carried on a row in, hung from a top plate two wide (bricks standing on
  nothing there floated in the audit).
- **The roof** (`ROOF_STYLES['ginger']`, dressed through lib2's `_dress` hook): each course from the eave up: the
  eave white tiles with drips of one and two round plates hung under its edge, every third course white
  quarter-round tiles lying flat in pairs whose round corners point down the roof (a swag of icing across it), the
  fifth course a row of peppermints set in the chocolate, the rest chocolate 1 x 2 tiles in a running bond. On
  `beam_roof` (the default) the panel and both bargeboards are white, so every eave has a fascia of icing and the
  gable is outlined the same on both sides up to a white ridge beam; the cap slopes' top studs are tiled over (bare,
  the beam read as a white studded slab). The eave overhangs two studs: hung under a one-stud eave, the drips ran
  into the wall's top under a 43-degree hinged half.
- **Gable-on**: `house()` builds with the ridge along x and the door in the +x gable; `module()` turns it so the
  door faces the viewer and a long wall and its roof show beside it, as a gingerbread house is shown. `transplant`
  places it by its footprint: placed by its parts' boxes, a gable face's tiles (8 LDU past the lattice) set the
  whole house 8 LDU off its studs.

### The build's roof, gable, tower and ground (after the lead's look at the module)
- **A thin iced ridge** (the lead: "a thick white lid"): lib2's closed hinged ridge with the style's own cap
  (`ROOF_STYLES[...]['cap']`, `cap_lift` 1): one white plate under piped round tiles with a red or green candy
  button every fourth, one plate over the courses; the course under it a swag of scallops, icing dripping from the
  ridge.
- **Thin verges with hanging scallops** (the lead: "heavy slabs"): the verge trim as one run of plates under one of
  tiles down each verge (`verge_runs`, 80 parts per roof became 24), and under each verge column an inverted curved
  slope (24201) hung by its studs in the panel every second course: a scalloped fringe. It stops two courses short
  of the top: there it ran into the other half's cap.
- **A gable closed against the rake** (`iced_gable`): courses of bricks studs up, each as wide as the roof allows,
  each end's last cell a 45-degree 2 x 1 slope's high end with its low end a cell further out (the slope falls a
  brick a stud, steeper than a 43-degree rake, so it stays under it), then plate courses to the apex while a cell
  fits; in the door's gable an iced round-topped window (30044 with its lattice at 10243's offset) on a white sill,
  a lit wall behind it standing on the two-wide top plate the door's arch needs.
- **Casements** (`window4`): 10185's 1 x 4 x 3 frame with two latticed panes at the set's offsets (closed, turned,
  never mirrored), a curved-top 1 x 4 brick as the crown, a white 1 x 6 sill, the sill-height scallop course as its
  drip, a lit room of two 1 x 4 x 3 bricks a row in. Shutters (3581/3582) folded flat beside two such windows met
  each other between them.
- **The tower** (`tower`): masonry rings (1 x 4 and 1 x 2 embossed bricks lapped at the corners) up to the link's
  top, then candy-stick corners of round bricks striped red and white, masonry faces, bands of beads on headlight
  bricks' recessed studs, round-topped lattice windows on a one-plate floor with a lit 2 x 2 core seen through all
  four, white lintels over them (a band brick on a round top ran 3 LDU into it), a white cornice of inverted slopes,
  a chocolate first ring with white double convex hips and a steep top of four 75-degree double convex corners
  (two 45-degree rings read as a flat white hat), a striped spire and a star. It stands past the far gable's verge
  and a link of 1 x 4 bricks joins it to the house under the rake's scallops.
- **The chimney** (`chimney`, turned onto the back wall with `transplant_box`): a breast three studs out under the
  eave and the stack beyond the eave's dressing (the tipped half carries its dressing a stud past its own rows),
  embossed chocolate masonry, an iced weathering, a white cap a stud past the stack with drips and dollops.
- **The ground**: a chocolate board of two crossed layers of big plates (one layer left an edge plate loose), a
  chocolate rim of tiles, smooth snow tiles, an iced step, a short path of a round candy and a doughnut on white
  plates, two dome gumdrops. No bare studs anywhere: the walls' top courses are tiled beside the hinges.

### Where the build ended (v13, after four critics and the gate; bench/results/showcase12-2026-12-27/FINDINGS.txt)
- **The ridge**: lib2's closed hinged ridge always runs one half a cap's width past the other at each gable (two
  critics running put it first). `iced_roof(kind='beam')` (the default now) uses `beam_roof` over a depth of 12,
  where its pitch is 50.2 degrees, a 2 x 1 slope's own face, so the beam's white cap of such slopes carries both
  planes through the ridge; piped round tiles and candy on the cap's two rows of top studs. At 58.9 degrees (depth
  8-10) the same cap stood on the roof as a lid. Still open: from the hero a dark notch shows between the back
  half's top edge and the beam at the gable; every gate trial named it.
- **Bargeboards**: two plates and a tile on each half's verge, all white (`board_rise` 2). One plate fails the
  audit's ridge ("ridge gap 42.7 LDU"), as ideas4 found; three (21325's brick) read as heavy planks.
- **The gable under a beam** (`iced_gable(..., beam=)`): where no half reaches, the beam's underside is the roof,
  only over its middle rows (its posts); a rake slope is laid only where its toe clears the roof line (under a beam
  the halves' top edges come low and a toe ran 2.6 LDU into one), else the high cell alone.
- **Dropped after critics**: drips hung under the rakes (first curved slopes: "loose bits"; then round plates:
  "stray parts in dark holes"), pairs of beads anywhere ("eyes"), lanterns of headlight bricks ("brown knobs"),
  snow banks of cheese slopes ("broken parts"), a chimney outside the eave ("a pole with a tabletop"), shutters
  folded flat between two windows (they met each other).

## How closed a roof is, as a number (`ridgegap.py`; techridge, 2026-12-27)

The roof audit asks whether two halves meet a ridge or a cap joins them; it passed showcase12's v13, whose every gate
trial named "a roof gap at the gable". `ridgegap.measure(parts)` (or `python3 tools/designlib/ridgegap.py FILE.ldr
[--gables X0,X1] [--pictures DIR]`) looks as a camera does: each part its exact shape (`assets/generated/exact/*.bwx`,
the convex pieces the app's build check reads), the roof found from its tipped halves (a ridge along z is turned a
quarter first), the attic the room under both halves inside the walls, the ridge's room the space between two
halves' top ends where both stop short (under a beam). From the app's Hero, Side, Back, Front and Top cameras and
square onto each half, a ray is open where it reaches the attic through the roof or through a gable's plane within
two plates of the roof (not a window in a wall), or runs on more than 6 LDU inside the ridge's room (a pocket at the
gable). Open pixels are joined into regions; a region's size is the widest disc that fits in it (LDU), and each is
the gable's whose plane its ray came in by, else the ridge's. Square on each gable along the ridge it also says what a
ray sees past the gable wall's thickness, or past the verge's end inside the roof's thickness (`square`, stricter
than any camera). `apex_step`: how much more stands out of the roof's outline on one side of the apex than the other,
or how far the peak stands off the line where the two faces meet. Closed: every camera's gap, the apex step and the
verges' mismatch at most 2 LDU (the lattice's own).
- showcase12's v13: door gable 13.0 LDU from the Hero (17.0 square on), the tower gable 1.0 (10.2 square on; the tower
  hides it), ridge 0: the pocket under the ridge beam's end at the door gable, between the halves' top ends and the
  beam, and a band 8-12 LDU wide down both rakes between the gable's stepped top and the halves.
- lib2's demos before this unit: `techlib_gable_slate` (closed ridge, SNOT gable, turned boards) 7.4 LDU from the
  Side camera, 9.4 square on; `techlib_slate` (plates stepped up the gable) 12.2 / 15.0 from the cameras, 18.6
  square on: the stair's teeth.

## A gable closed at its ridge and both rakes (`gable.py`; techridge, 2026-12-27)

Read from the officials (bench/results/techridge-2026-12-27/FINDINGS.txt): none fits its gable to its roof. 10267
Gingerbread House leaves 3-17 LDU between its studs-up infill (65-degree slopes, two cheese slopes back to back at the
apex) and the halves, 21325 11-22 and a 24 x 40 slot under its ridge; both hide it: the halves overhang the face by a
stud and the verge is deeper than the gap (10267: a plate on the underside of each half at the verge only, a
three-layer stripe; 21325: a rake a stud thick in front of the face), and a part of its own closes the apex.
`closed_roof(m, x, y, z, length, depth, style)` on lib2's closed hinged ridge:
- **Mitred** (`hinged_roof(..., mitre=True)`): the closed ridge's front half runs on past the back's top; off 45
  degrees its square end stood past the back's face, a second peak from the gable (the "half a cap's width past"
  every critic named). Now the two pitches are searched each (the back's in fifths of a degree, the front's solved so
  the back's dressed top edge meets its underside), with the back's top course on 0-2 plates and the front's panel on
  0-2 spacer plates over its hinges (each a different set of ends), for the least proud end: over depths 8-14 the
  pitches add to 90 within 1.2 degrees, stay within 2.3 of each other (43.9-46.2), and the front's rows end within
  0.5 LDU of the back's face. `cap_lift: 'match'`: the front's top row on as many plates as the back's, so both top
  rows stand alike (flush with the courses, or both a plate proud at depths 8 and 11).
- **The verge stripe** (10267's): under each half's two verge columns plates hung from the panel, two deep over the
  eave wall and the row in from it (one plate left a 3 LDU triangle open beside the gable's first course there).
  The front's stripe stops where the back half begins.
- **The gable** (`fill_gable`, `fill_gable_top`): studs up under the halves, every cell as high as it clears them: a
  timber sill, courses of 1-wide bricks in a running bond (two timber posts), then bricks and plates cell by cell,
  cheese slopes facing out, a 45-degree 2 x 1 where two cells stand level, and the apex closed by a double slope
  (3044b across an even span's middle, 35464 1 x 1 double over an odd span's middle cell: without it a 4.6 LDU notch
  stayed under the apex). Each part is laid only where its exact shape (studs off) keeps 1 LDU off every part's body.
- Measured (bench/results/techridge-2026-12-27/gable/, 21 houses 10 long): slate, tile and pantile at every depth 8-14
  CLOSED: 0-1.8 LDU from every camera, apex step 0.0-0.5, verges level, 303-551 parts. Square on the gables 9.4-13.0
  LDU remains (slivers along the boards and the gable's stepped edge behind the stripe), which no camera sees.
- Tried and dropped: closing lib2's beam roof at its ends (plates and bricks hung under the beam's end, the stripe):
  the halves' top ends leave a triangle under each outer row of the beam that no lattice part fills at 50-59 degrees
  (5-12 LDU from the side camera); a 45-degree beam roof nesting the halves' ends under a 4 x 1 double inverted slope
  (32802) needs the halves' inner corners on the lattice within 2 LDU, which no depth 8-14 gave.

## Walls with relief (`relief.py`; techridge, 2026-12-27)

From 10264, 10251, 10297, 10270 and 21325 (FINDINGS.txt): three or more depths a bay, the main step a stud (20 LDU),
tiles and rails 8-9, moulded texture 2. `wall(m, x, y, z, length, courses, colour, trim, openings, treatments)` lays a
wall along x facing +z, one stud thick, and what stands proud in the row in front:
- **plinth**: the bottom course two studs deep in embossed stone (98283, 15533), a water table of cheese slopes on its
  front row: 20 proud. `plinth_ext` runs it on round a corner the next wall owns.
- **piers**: a stud wide, 20 proud, every `piers` studs (or at given cells), tied in every other course by a 1 x 2
  turned across the wall (10264's): the wall between reads as recessed panels.
- **string**: a course of side-stud bricks (30414, 11211, 87087) carrying tiles turned out, 8 proud, only where the
  row in front is free (beside piers and lintels it is plain bricks).
- **quoins**: long and short in turn at each end, a 1 x 2 tile on 11211, a 1 x 1 on 87087, 8 proud (21325's).
- **surrounds**: jambs of 1 x 2s across the wall each course beside an opening, a sill block two deep under it with
  cheese slopes shedding water, a lintel block two deep over it with a drip of tiles: 20 proud.
- **cornice**: two-deep plates over the top with tiles on the front row (none under an eave: `eave=` top courses
  stand clear of a roof's overhang, which on a hinged half at 45 degrees comes down past the wall's face).
- Openings are `gallery.Opening`s on brick courses (`facade('q.w.p.d.p.w.q')` lays a front's rhythm). Demos
  (`relief.py OUTDIR`): each treatment alone and all together, 110-181 parts, 19-26 shapes.

## The vignette (`relief.vignette()`)
A gabled house 8 x 8 on a dark tan plate, 370 parts, 31 shapes: the -x gable (toward the Hero) a glazed door framed a
stud proud between quoins, the +x gable a window, each long wall a window, the plinth two deep all round, under a
slate roof closed at its ridge and both gables (0 LDU from every camera, apex step 0.3).

## A signal box (`signalbox.py`; showcase13, 2026-12-27)

The lead's look at the vignette above named four things (bench/results/showcase13-2026-12-27/FINDINGS.txt): plate
tubes under the far half's verge from the Hero, surrounds too heavy for the scale, a rake that read as a stair of
plate edges, and corners laid apart. Then at the module (m4): windows moved to dodge check_design's seam rule had
broken the base's rhythm, the weatherboarding's corners read serrated, the cab was glazed on one side, a stack of
trim ends showed at the apex. What answers each:

- **Bargeboards** (`bargeboards`): under every row of each half's verge column a bracket hangs from the panel by its
  top stud (36841, its upright 4 LDU past the panel's edge, a side stud facing out), and 2-wide tiles stand on those
  side studs along the rake (2 x 6, 2 x 4, 2 x 2, 1 x 2 on end): one smooth board 40 LDU deep, from 20 under the panel
  to 20 over it, its face 12 past the panel's edge; the verge trim (plate and tile) stands over it set back. A Hero
  ray from the panel's underside falls 0.41 LDU per LDU toward -x, so from the verge column's far edge it is 13 down
  when it meets the board: nothing under the overhang shows, and no soffit is needed. The eave end is a quarter-round
  2 x 2 tile (27925, its round corner its own +x +z) turned so the curve takes the lower corner. The board's pieces
  are chosen from the eave up for the most rows in the fewest pieces, each held by at least one bracket (a top row
  whose bracket would meet the other half rides on a longer tile held lower); the front's board is laid first and
  runs to the apex, the back's stops a row short under it.
- **The finial** (`finial_arms`, `finial_posts`): a 2 x 4 brick laid before the gable's fill, in one of its courses
  (y + 1 + 3k: a plate there left the courses over it standing on nothing), carries out under the boards' V a 2 x 2
  jumper whose middle stud is on the apex's line and on the boards' column line; on it 10297's slim column (a round
  tile with a pin, slim cylinders at gallery.slim_post's offsets) rises in front of the boards' meeting point. Round
  parts a stud across there run 2 LDU into the boards above the V (Tested whole refused them); a stem a stud before
  the boards read as a pole beside the gable; a stem past the boards' top holds their column alone beside the roof's,
  a line check_design finds nothing crossing (an antenna to the ridge's height left one of 7 plates; a third slim
  cylinder, 7.2 LDU round and so clear of the boards, one of 6). The boards stop at the apex's z, each its own side
  (the front half runs on past the apex to lap the ridge, and its board followed it over the back's like a slab):
  a mirrored pair whose top corners meet over the finial's tip.
- **An even base** (`locking_room`): three equal bays a face (c . w w . p w w p . w w . c over 16 studs), matched 1 x 2
  x 2 windows at one sill height on door-rail sills (32028, 9 proud), flush buff lintels a stud wider (a 1 x 4 arch,
  3659, left the frame's two top studs bare in its curve), piers a stud proud between the bays and wrapping every
  corner (a 1 x 2 across the diagonal and the long face's cell, a 1 x 1 on the end face, then the other way round;
  neighbouring corners in turn so each outside line is crossed every course), all the base's height up to the string
  course; the plinth a ring of engineering-brick masonry a stud proud under a water table of cheese slopes. Sills the
  window's width, lintels a stud wider: a sill a stud wider started at the corner's own line, open in the courses the
  end walls own.
- **The seam rule met by structure**: check_design reads a line across the whole model, so matched windows on facing
  walls leave their sides open through the window's six plates. The locking frame inside closes them: a plate run
  along the room at mid-window and a plate across it a plate lower (black, on brick pillars), each spanning every
  window's sides; every wall's runs keep their joints off the lines the facing wall's openings leave (`ring(...,
  avoid_lines=)`); the cab's back sashes sit on even lines, the front's on odd. `seams(model)` is the rule in Python
  (it matched the app's lines on m3 to the stud), so a layout is checked before it is rendered.
- **The string course** (`string_floor`): the operating floor, two woven plates over the walls and a stud past them
  all round (and over the landing's deck, one piece with it), its edge buff, its ledge cheese slopes facing out with
  quarter-round tiles (25269) at the corners, the piers' tops under it.
- **The cab** (`cab`): two courses of weatherboarding (grille bricks 2877) whose corners stay smooth (the wall that
  owns the corner that course lays a plain 1 x 2 over it; the other wall's grille joints then fall a stud apart),
  1 x 2 x 3 sashes with their glass under 1 x 2 x 2 top lights, side by side post to post round the front (seven), the
  -x end (three) and the back (four); the door (1 x 4 x 6, four panes) onto the landing at the +x end under two top
  lights, a door lamp (gallery's sconce), a plain buff nameboard on bricks with side studs (no lettering reads at
  this scale), the clock (a printed 2 x 2 round tile) on the back wall inside.
- **Inside** (`interior`): the lever frame along the front wall on a riser two courses high, so the levers (4592 base,
  4593 stick at 10019's offset; red, black, a white spare, two pulled back 35 degrees) stand in the sashes' lower
  panes; the signalman behind it facing the line; the register desk under the -x end's windows.
- **The scene** (`build`): a base of two layers of big plates whose joints cross (a woven base of 2-wide plates took
  129 parts), the landing (on 1 x 1 x 5 posts with knee braces of inverted slopes, a spindled rail) and the open stair
  (30134) a stud clear of the plinth (beside it, nothing crosses the line between), its top tab tied to the deck by a
  plate and a 2 x 4 tile (held at its foot alone, check_design read its two studs past their working load); the
  semaphore (a slim white post, gallery.slim_post: round bricks read as a column of drums; a headlight brick carrying
  the red arm with its white band and a clear-red spectacle) clear of the box and under the eaves' height (beside a
  wall or under the roof's reach a post leaves a line nothing crosses); the line laid as a real one (**`gallery.
  laid_track`**, any length): a tiled ballast bed, dark brown 1 x 4 sleepers every third stud between the rails,
  each rail a light grey tile on a dark grey plate, the shoulder 2 x 2 curved slopes falling across it (LEGO's 53401
  read as a studded grey road; a 1 x 2 cheese slope falls along its length, so a row of them is teeth, and a water
  table of them would fall along the wall); a cinder path ending in a round stone and a path on past the stair's
  foot to the ballast, the rodding (a 4L bar in clips on round-brick stools, detail.BAR_IN_CLIP) beside a tiled
  cinder strip; the lawn in 2-wide tiles, a third of the short ones dark green (6 x 6s read as one glossy sheet,
  dark 2 x 6s as mown stripes), run under the open stair up to its foot by its exact treads and stringers
  (`_keeps_off`; its body box refused every tile under it); low shrubs of leaf plates read as litter and came out.
- **Yard furniture** (**`detail.fire_buckets`, `coal_bunker`, `telegraph_pole`, `potted_plant`**; the lead's look
  at v17: shapes from a building's own things, kept calm): buckets a stud apart (their rims are wider than a stud;
  handles on 10251's offset rested on nothing in the audit), a bunker of two panels with a jumper for the coal, a
  pole on a jumper across the line by a building's row (a pole a row out stood alone against the back wall: an
  18-plate seam), a crossarm and two insulators, leaves on a terracotta round brick a stud off the plinth (big
  leaves ran into the water table, tall grass by the wall held a column alone against it, flower plates' tabs ran
  into the tiles beside them). Parts paid for by corner bricks (2357; a corner plate in the plate course) in the
  corner piers, one part a course where a 1 x 2 and a 1 x 1 in turn took two, 1 x 1 x 3 bricks in the piers and
  frame pillars, and the fence and the cab's register desk (hidden behind the glass).
- **The finial over the apex** (**`gallery.collar_post`**, beside `slim_post`): below the boards' top the slim stem
  on the apex line; over its bar a neck (85861) and a jumper collar half a stud out; on the collar the turned head
  past the ridge, in the column before the boards' where nothing beside it is held. A bar into a 1 x 2 plate's tube
  was no connection to the audit. Its arm a white 2 x 3 in the gable's courses, its face half a stud before the
  boards (a green 2 x 4 a stud past them read as a block under the finial). **The raised verge**:
  `lib2.hinged_roof(verge_plates=3)` stands the verge trim level with the slate courses' peaks, so their teeth do
  not show over it from the side camera.
- **Open, for the next build** (the gate's judges on the published v21, two of six; the critic; the lead): the
  bargeboards and finials read clumsy (the verge trim's ends step up behind the finial above the boards' meeting,
  four layers each side; the finial's arm is still a small white block in the V; a finial anchored from behind with
  no arm was not found: brackets fill the overhang column under the meeting, the ridge and verge tops are tiles
  tipped 45 degrees, and a post on the boards' line breaks the seam rule); and the base reads plain (a flat bright
  green sheet; most judges said so). Start the next gabled build there: a verge whose top course ends square at the
  apex under a cap, and ground with height and texture.

## A lifeboat station (`lifeboat.py`; showcase14, 2026-12-27)

The signal box's open items, answered first in a close-up (bench/results/showcase14-2026-12-27/module/m5), then in the
station after the lead's look at it (finial too tall, ground busy, a window stacked on a door, walls to be one
bonded ring):

- **One board a verge** (`boards`): 36841 brackets hung under the verge column, a 2-wide plate backing from the second
  row up with its longest piece at the top (so its top corner lands on the apex line within 1 LDU at every depth from
  8 to 14), long 1 x 6 and 1 x 8 tiles in the upper lane, 25269 quarter-round pairs scalloping the lower lane, a 27925
  tail at the eave, and no verge trim over it at all: `lib2.hinged_roof(verge_plates=0)` lays the verge as a flat
  white tile run level with the slates, rising to the cap at the top row.
- **A finial fixed at the apex** (`finial`): a round plate on the front board's top cell, a clip tile (15712) on it
  turned square to the world so its clip stands upright on the apex line, a bar in the clip, and on the bar a collar
  and a cone, the bar up the cone's hollow: 42 LDU over the apex, about a quarter of the gable's height (five stacked
  pieces read as spikes from the Hero; with one round brick between collar and cone, a third, every critic and gate
  judge called it oversized, and none did once it went). Nothing stands in the boards' V, so no line beside it is
  left bare.
- **Walls as one bonded ring** (`ring`): every course laid round all four walls, corners bonded long and short with
  granite quoins, each wall's joints kept off the lines the facing wall's openings leave (`avoid_lines`), and a
  string course of granite tiles on a course of side-stud bricks. Facing openings never share a side: the front's
  round-topped window and square-headed door, the back's two square lights behind the door's two ends (each light's
  middle line a door side, crossed by the light's own frame). check_design leaves out every curved part and fills no
  cell with a side stud, so a round top, an arch or a plank on side studs crosses no line in its reading;
  `signalbox.seams` now reads it the same way (re-reading v6, v7 and v9 gives the app's own findings).
- **Distinct openings**: the window a round-topped lattice frame alone on a door-rail sill under a granite keystone,
  its sill well above the door's foot (a plain glazed frame under the round top read as a white door under it); the
  door a granite 1 x 4 x 6 frame and navy door under a 1 x 4 lintel; the +x gable's light up in the gable over the
  walls (`gable.fill_gable` now lays its sill and courses round what stands there before it).
- **The sea end** (the lead's look at v15): the boat doors folded back as two navy planks a leaf, 1 x 4 tiles on
  end from just over the apron's flags to just under the opening's head, on one course of side studs (course 4: a
  plank's third anti-stud meets its studs; studs in any other course would meet a plank between its anti-studs);
  over the arch an oculus (`oculus(face='-x'|'+x')`): a plate in the gable's tan, a 1 x 2 with two side studs, a
  granite jumper turned out on them so its centre stud is on the gable's middle line, a granite 2 x 2 dish on it,
  hollow out, and a trans light blue round tile in that, set before the gable's courses so they go round it (a 4 x 4
  dish round a trans black one read as a loudspeaker; a course higher it hid under the boards as a knob).
- **The roof**: flat slates in random widths (1 x 2, 1 x 3, no joint over one below), dark bluish grey with about
  one in six of the 1 x 2s and 1 x 1s old dark grey, scattered by a hash of each slate's place (one grey read as one
  flat plane; light grey or black as patches and holes; a count fell into a diagonal stripe; sand blue read as
  blue), under a terracotta ridge (the closed roof's cap row and the plates under it, and the back half's top row);
  flat, not 30-degree slopes, whose teeth would stand a plate over the boards' flush verge.
- **Ground read as nature** (`coast`, `turf`, `marram`): the sea's trans tiles straight on a dark blue base, laid with
  the swell, trans light blue near the shore and trans dark blue from six studs out (a depth line following the
  shore's curve; that colour comes no longer than 1 x 4, so `_long_tiles` takes the longest tile made in each tile's
  colour); one broken line of foam along the waterline (`foam`, `shore`: 1 x 2 rounded-end and half-round tiles where
  two surf cells line up, corner rounds, rounded ends and 1 x 1 rounds between, all touching, each turned its own
  way, a white piece on the water a stud out now and then, three at most round the buoy, and either side of the
  slipway's foot; a row of 1 x 1 rounds read as dots with gaps); the shallows one trans light blue (trans dark blue
  over the dark base read as black); a rock outcrop three layers high from the beach into the sea; the beach
  one sand tone with a few larger
  grey stones; the lawn one green, two layers of big plates under smooth turf, studded only under what stands on it
  (no rough patches: stray studs read as a missing tile), its edge to the beach rolled down in curved slopes, never
  along the base's own edge (the slope's open end faced out as a hole); dune tufts (32607 in olive and sand green, a
  plate or two up, never within a stud of each other) on the sand at the foot of that edge (tall dark stems read as
  periscopes); the path granite flags with one dark border.
- **The launch**: the slipway on tilting hinges (3937/3938) at the apron's edge, dark timber with granite rails, on
  round piles where it leaves the ground; a double-ended pulling boat built from bricks (a hull element's anti-studs sit
  inside its keel, so nothing holds it), its ends decked with a 2 x 4 tile over the wedges' studs (their outer columns
  are studless slopes), on a carriage of inboard wheels on red beds; after the critics its ends are 4 x 2 wedges
  pointed in plan (41767/41768, their studs the decks: sloped wedges under a deck tile read as a box, wings on top
  as slots), a red 1 x 6 strake down each side under the thwarts and white gunwale tiles (red tiles between the
  thwarts read as seats), no oars (they hid the bow); crew in yellow oilskin jackets, navy trousers and orange life
  jackets (38781 at the torso's own place: all yellow read as undressed figures); the capstan that
  hauls it back up (`capstan`) at the slipway's head, a tan drum between dark round plates, its rope a tan bar in a
  clip on a short post (the fairlead) running toward the bow axle beside the tyres, two timber bars in clips on its
  head (not toward the hull, a stud off at that height), the coxswain at it.

- **Where the build ended** (v21; bench/results/showcase14-2026-12-27/FINDINGS.txt): published as BrickManBill's
  Un5j9TLxCa, the gate's FEATURED tier (share 0.625 vs bar 0.208, above 6387 and 7739 in 6 of 6, front page 6 of 6),
  1101 parts, 91 shapes against a bar of 107. The reusable pieces, each tested on its own: `_slate_dress` (the slate
  scatter), `foam`, `oculus`, `capstan` (and its fairlead), `finial` (the clip finial), `marram` (dune tufts).
- **Open, for the next build** (every gate judge on v20 and v21, all four critics): **the boat is blocky**, a
  slab-sided white box with a blunt studded bow, no sheer, no stem, no curve under it, its carriage small wheels hid
  in shadow; and **the rocks are piles**, tidy heaps of small slopes in mixed greys sitting on the water like rubble.
  Start the next build with a vehicle or vessel there: shape the hull first (paired curved wedges to a one-stud stem,
  inverted slopes under the bow, a plate or two of sheer, tiles over its studs, the strake as SNOT tiles), and build
  rock from a dark core of large slopes and wedges all leaning one way, a dark wet lowest course and weed at the tide
  line. Also still said: the lawn a flat shiny shelf; the boat doors flat and hidden (open them on hinges); the sea a
  studded grid (a swell of curved slopes, a lighter layer under the trans).

```sh
python3 tools/designlib/lifeboat.py $OUT build   # the station: parts, shapes, problems [], seams [], gaps closed
python3 tools/minitest.py tests/test_designlib_lifeboat.py
```

## A post mill whose sails and body both move (`mill.py`; showcase15, 2026-12-28)

January's challenge is "It moves", and a post mill moves twice: its sails turn, and the whole body (the buck) turns
on its post to face the wind. Both are joints the app plays from the file (docs/MOTIONS.md), so the model page shows
them moving.

- **The sails on a geared windshaft** (`sail_cross`, `windshaft`): the cross is built flat, studs out, round a 2 x 2
  round brick gripped on a Technic axle (the poll end), then stood up in front of the breast. The axle turns in a
  Technic brick in the breast wall and a Technic beam across the buck (both round holes); between them a 24-tooth
  crown gear meshes an 8-tooth wallower at the offset 8032-1's file has them, the wallower turned half a tooth (in the
  file's own pose their teeth ran 2.9 LDU into each other); the wallower's spindle stands on a two-part 2 x 2
  turntable under the runner stone (a one-part turntable is one rigid part to the app: the gears locked). The sails
  are light: three studs wide, a one-stud whip and hemlath, 1 x 3 tile bars every fourth stud (bays 1 x 3), all
  four open lattices in dark brown against the reddish brown timber; two carry their cloth reefed along the whip as
  tan tiles between the bars (a cloth panel of plates under the frame showed its plates' undersides from behind;
  round tan tiles read as buttons; a tile a stud as piano keys). Built sideways, the cross's plate layers must not
  end on a stud line (check_design read a 68-plate seam): the poll end stands 58 LDU off the breast.
- **The buck on its post** (`trestle`, `stair`, `tailpole`): a two-part 4 x 4 turntable on the post; "Turn into the
  wind" is a track on its top. Everything joined to the ground must not also join the buck, or the turntable has
  nothing free to turn: the stair hangs from the landing (a plate on its tab, a 2 x 4 over tab and top step, a 4 x 4
  doorstep with printed planks to the floor) and its foot rests on tiles on the knoll; a tread tile on each step and
  a 1-wide stringer down each side on a hinge at the doorstep (`tilt_beam`, row=). The tailpole is a plate-and-tile
  beam on a tilting hinge (3937/3938), tipped about the hinge's pin, the miller at its end on a turf flat.
- **Proving a turn before rendering** (`sweep`, `turn_sweep`): the sails laid every 5 degrees through a full turn,
  and everything that turns with the buck every 2-3 degrees through its quarter turn, each part's exact box against
  everything that stays: play_motion stops a turn where they meet. They found the first rock in the sails' disc,
  the stair tying the buck down, the miller's hands round the tailpole's end, a cheese lip on the knoll proud of the
  stair's foot, and a crate behind it (the other way round).
- **The rise** (`rise_plan`, `outcrop`, `strata`): a plateau three bricks up in turf banks a stud a course, their long
  slopes curved 3 x 1s where nothing stands on the top cell; toward the Hero and down its left flank its cut face,
  rock in beds (a brick of dark bluish grey, a plate of light grey in broken runs, a brick, a plate of dark tan soil)
  under the turf's plate, its lip broken now and then (`lip_gaps`, `broken`), its corner cut. Two builders meet at
  the face, so each is told the other's ground (`beside=`). Nothing else on the ground. Lessons: ball boulders
  (30294c01) read as jars; slopes turned off the grid on single studs as boxes; a noisy terrace outline, tufts,
  curled grass stems, a millstone in the grass, low stones and props as dots and dropped pieces (the lead); a face
  stepped back along its length as buttresses, one light bed as a ruled stripe (the critics). The plateau's outline
  steers where its courses' joints fall: signalbox.seams over a few outlines finds a whole one.
- **The weatherboarded buck** (`clapboard`): tiles on side-stud bricks with their joints off the bricks', corner
  posts of 1 x 2 bricks across the line between the boards' cell and the wall, laid long and short a course each,
  in the boards' own white (in brown they read as a zipper up every corner).
- **The trestle** (`trestle`, `tilt_beam`): carpentry with nothing Technic (pinned Technic beams with half-pin bolts
  read as machinery and a chain): embossed-stone piers on dark pads, two crosstrees ten long crossing at one level
  under a 4 x 4 tie, the post dark brown with a 4 x 4 collar, four 1-wide timbers on hinges at the collar's edges
  falling 47 degrees to rest 1.6 LDU over the crosstrees' tiled ends. Hinged at the crosstrees and rising, a
  timber's own foot swings into its hinge's base; 2 wide, four close into a tent; further off their ends, the audit
  pairs two as an unrested roof. Build the buck before the trestle: lifeboat.roof's measure takes falling timbers
  under it for a roof's halves.

```sh
python3 tools/designlib/mill.py $OUT build      # both sail positions: parts, shapes, seams [], sweep [], turn []
python3 tools/minitest.py tests/test_designlib_mill.py
```

## A 1930s dairy lorry at a churn stand (`lorry.py`; showcase16, 2026-12-28)

BrickManBill's first vehicle, for the house week "Wheels": a long-nosed lorry whose wheels roll on Technic axles and
whose near dropside lowers on tilting hinges, its driver lifting a churn across from a timber stand on the verge.

- **Wheels that roll** (`axle`): four Technic bricks 1 x 2 across the chassis, an axle through all their holes and
  through the whole of each steel wheel's hub (55982 in a tall 30391 tyre) to a red half bush past it, the hub's cap.
  An axle that stops mid-hub is no grip to the app: the wheel is a piece of its own and the motion moves nothing.
  Axle 9 is made only in light grey and yellow; inside the hubs its colour does not show.
- **A period front** (`front`): a tall radiator whose face is all grille (2877 stacked) inside a thin pearl shell,
  a small round badge in its top band and a double curved slope (93273) across its top for the shell's crown; a
  narrow bonnet of curved slopes in one profile to the scuttle; separate wings a stud outboard (6005 arches) and a
  1 x 2 curved slope (11477) from each arch's tail down onto the running board in one line (a curved-top brick with
  a plate's jog under it read as an S-hook from the side); a thin bumper on the dumb irons' side studs, a starting
  handle (a bar in a horizontal clip plate) out under it. The core is dark grey: black read as a hole. A flat top
  with tiles and a filler cap on a jumper read as "a flat slab" in every trial of two gate rounds; the crown ended it.
- **Headlamps on the wings** (`front`): a headlight brick (4070) on each wing's crown beside the radiator, a pearl
  round plate (6141) on its stud for the rim and a clear round tile (98138) on that. Drum lamps (two 2 x 2 rounds)
  on a lamp bar on stays read as "oversized" in all six trials of gate round 1, small lamps on the bar as "a
  disjointed stack of grey slabs" with the bumper in round 2; on the wings, a stud across, the front is one piece.
  Clear 1 x 1 rounds on grey bricks read as eyes on stalks, and a black headlight brick behind a drum as a block.
- **A radiator shell one stud deep** (`front`): its sides are 1 x 4 tiles (2431) stood up on the side studs of a
  column of bricks and plates in the grille's own cells (a 2 x 2 tile on a mount read as a grey box), its head a
  pearl 2 x 4 plate across the shell and back over the bonnet's front, which also binds the front across the line
  where the shell meets the bonnet (with the shell a stud deep nothing else crossed it: a seam of 8 plates).
  Pearl is made in no curved part, so the shell's top corners step in by a tile, not a curve.
- **The split windscreen** (`_split_screen`): a 4863 plane frame (black only) with two 4862 panes 20 LDU either
  side of its middle, as 10159 seats them: upright and period. A wraparound 4594 ran into the steering wheel.
- **Mirrors on arms**: a round plate with a bar (32828) as a windscreen post's foot, its bar out past the cab's
  side, a tile with a clip (15712) on the bar's end facing back: the clip's bar sits 6 over the tile's top.
- **A curve's hollow row** (`cab`): 15068 holds by its thin row; its thick row is hollow a plate deeper and open at
  the sides, so on plain studs a stud shows in a slot each side. A plate inside the hollow closes it (the audit
  seats it there).
- **A dropside that lowers clear** (`bed`, `turn_sweep`): 3937/3938 put the pin 10 under the board and 10 inside its
  face, so the board's foot swings down through the 10 nearest the pin. The rave between the hinges stops a plate
  under the board (the red line moved into the board). `turn_sweep` lays the board every 2 degrees against
  everything that stays; the audit of stills every 15 degrees (and the wheels every 30) checks the exact meshes.
- **A lowered side that tells the story** (`bed`, `stand`, `DROP`): flat at 90 degrees the board was a shelf that
  bridged nothing. The churn stand stands against the bed's side at the deck's height with its front row bare, and
  the board lowers 95 degrees (at 96 its foot meets the rave between its hinges, which the sweep finds) to lie on
  that row a hair over the planks: the bridge the churns slide across. The driver lifts from the verge beyond the
  stand: on the stand he read as a man standing on a table among his churns, and at minifig scale a platform at the
  bed's height stands at his shoulders.
- **A churn's outline** (`churn`): judged alone and in a lineup of five beside a photograph of a real one and the
  figure. A round plate for the foot ring, a round brick, a round plate with tabs for the shoulder band with its
  handles hugging it (2 LDU proud), a round tile for the lid: 48 tall, the photograph's 2.4 to 1, waist high to
  the figure. A round plate with a handle at mid-body stood out like arms; a 1 x 1 cone over the body read as a
  vase, then 72 tall as a bottle as tall as the figure's chest; a lid held a stud's height over the band (a 20482
  turned over, its bar in the band's open stud: the audit seats it) showed its open underside, a ring that read as
  a pipe fitting; a lid with a handle (77813) as a kettlebell. No grey 1 x 1 part closes over a neck.
- **A figure lifting by a handle** (`lifting_driver`): the arm swung about its shoulder (-45 = forearm level), the
  wrist turned until the hand's grip axis lies level, the churn placed so its handle's bar centre (26047, (0,2,-20)
  in its own frame) is the grip's centre (3820, (0,-0.82,-9.89)). A 26047 turned two or three quarter turns is
  placed by its box's low corner, which its handle moves: offset the cell (rot 2: z-1; rot 3: x-1).
- **The seam rule reads the whole projection** (`ground`, `chassis_rear`): anything standing beside the model holds
  columns in check_design's reading. Two grass stems (15279) side by side made a seam; so did the churn stand's post
  moved beside the line where the cab's back and the bed meet, which nothing crossed from the rails to the deck (a
  plate under the cab now does). The same clump stamped at even spacing read as a pattern, and tiles of two
  heights as a stepped edge: the verge is one height, its edge one line.
- **A verge under the knee** (`ground`, `VERGE_GROWTH`, `EARTH`, `TRACK`): low leafy tufts (32607) in two
  greens and a few white flowers gathered round the stand's legs and one other place, each on a plate filling its
  cell (in the tiles' hole it stood in a dark square), each tuft turned so its leaves reach away from its
  neighbours and the posts (a tuft placed by its box's corner moves off its stud when turned: place it by its
  origin). Grass stems (15279) a figure tall read as giant fiddleheads standing in front of the lorry's side; they
  read badly on two builds before, and lib2's `MISREAD` now says so as a problem. A plain sheet of verge in front
  left a third of the Hero empty: a worn patch of dark tan tiles where the driver works, and a farm track (two ruts
  of dark tan tiles, grass between) from the road to the base's edge at the far end. The base ends a row past the
  driver. A milestone read as an egg or a shark's fin (a white quarter dome), a quarter round in the grass (a 2 x 1
  curved-top brick) or a headstone (a 1 x 2 curved top); the track says the same "a lane in the country" in tiles.
  Its ruts bend a stud halfway out (straight, they read as two stripes). Round each clump the verge's cells are
  plates, studs up, rough grass about the plants with mown tiles between, all one height: tiles everywhere read
  as "a flat, shiny floor".
- **A load being unloaded** (`bed`, `churn`): the near row's two churns by the stand are gone to it, bare planks in
  their place, and every other churn's handled band turned 45 degrees on its stud. Fifteen churns alike in a grid
  read as "repetitive posts" in four gate rounds.
- **A closed near side** (`bed`): a dropside that swings down leaves a plate-high slot between the rave and the
  board's foot, its swing; through it the churns showed and two critics read open pockets. A dark green kerb
  inside the dropside at the pin's inner side (which the board never sweeps) closes it; the hinges are black, a
  red row read as a row of holes.
- **What the lorry failed on** (showcase16, parked: four critics and the gate, 0 of 30 trials above the official
  sets 40586 and 40681): the nose read as parts, not one shape. A band of tiles on side-stud bricks stands 8 proud
  of the grille and a badge on a jumper 16; with a curve on top and lamps on headlight bricks beside it, every
  judge named "a flat slab", "a stack", "blocks". Plan a radiator as one flush frame from the start (its face, band
  and crown in one plane, the badge sunk in it), and lamps on a slim bar or clip, never on a brick. The cab, a
  brick box with one-stud pillars, read "boxy" in every trial whatever was added to it: thin pillars (bars, 1 x 1
  panels) and a door line belong in the first build. A dropside on 3937/3938 tilting hinges shows them as pockets
  in the side (they come in no green); hinge such a board under its floor line instead.
- **A solid chassis channel** (`chassis_rear`): plain bricks for the rails under the bed; a row of Technic holes
  along them read as unfinished in the three-quarter rear. Only the axle's own bricks have holes.
- **Period trousers** (`lifting_driver`): dark bluish grey legs; classic blue read as 1980s Town.
- **No false "Moves"** (`ground`, `cab`): the Share panel names what moves from the app's joints. A 1 x 1 part on
  one stud turns there: the lorry on round 1 x 1 posts read as one body turning on a stud and carrying its wheels,
  and the card said "Moves: steering" (a steering wheel's stand on a column of 1 x 1 bricks would too). Posts side
  by side became one post two studs wide, the column 1 x 2 bricks. `godot --headless --path . --script
  src/dev/moves_probe.gd -- dump FILE` tells each body it reads and the words; the dump said none after.
- **The scene's things where the Hero sees past them** (`lorry`): the Hero looks from the front, so a thing nearer
  the camera falls to the right of where it stands; the stand beside the bed's middle hid the rear wheel. It stands
  by the bed's front.

```sh
python3 tools/designlib/lorry.py $OUT full     # lorry.ldr with both motions, stills, sweep/ stills; seams, turn_sweep
python3 tools/minitest.py tests/test_designlib_lorry.py
```

## A Viking longship under full sail (`longship.py`; viking1, 2026-12-29)

BrickManBill's LEGO Ideas concept, built as five technique modules before any whole ship (`python3
tools/designlib/longship.py OUT` writes each module as the techniques look judged it). The hull's own lines are in
the module's docstring; in short:

- **The hull as one sweep** (`hull_end`, `panel`, `scarfs`): the sides drawn in elevation, SNOT panels of plates on
  edge, studs outward, four clinker strakes each a plate prouder than the one under it. Every line on a side is a
  wedge plate's slanted edge (`WEDGES`), so the sheer rises 0 -> 1/4 -> 1/3 -> 1/2 into the stem with no step. In
  plan the side is a chain of flat panels touching at their backs (the midbody, two turns of 5.42 degrees, the bow
  at 16.26). A strake's face is the longest tiles (1 x 8); short planks in running bond read as masonry (v9), and a
  strake ending at every joint as stacked blocks (v6). Each panel joint is a scarf: odd strakes run a stud on over
  the next panel, even ones a stud back, over a pocket left in the layer under them.
- **The bow stays a grid of wedges** (`panel`, `BOW`): a planked bow (v13: spines on single-stud posts at the
  sheer's rise, tiles on them) read as "one flat board leaning on the hull: a ramp", so the bow is the grid's (v9),
  every line a wedge's edge. A tile laid along a wedge's slant is the same ramp, and no wedge tile matches the 1/4,
  1/3 or 1/2 wedge plates (only the 2 x 2 triangle, 35787), so the wedge ends stay bare. The bow panel's pairings
  are searched (`panel(tries=200)`): seed 7's starboard bow needs 114 tries, and at 80 a wedge and a tile were left
  unheld. The shield rack ends before the bow, where the sheer rises off its row (on the bow, shields stood in each
  other), and with the rack on, the bow's sheer strake butts at its joint too: its scarf ran back a stud into the
  rack's last jumper and shield.
- **The cutwater** (`stem`): 6 x 1 curved slopes (42022) stood on side studs, each a stud ahead of the one under it,
  one curve from the ground past the sheer. The 4 x 1 and 3 x 1 curves are hollow under their thick ends, and
  stood on a face that is a hole through the stem.
- **The stem's head as one carved board** (`dragon_board`, `board_face`, `board_core`, `BOARD_*`): a Viking stem is a
  carved plank, so the neck and head are drawn in elevation the way the hull is. An outline (`board_outline`) whose
  every slanted edge is a wedge plate's (`wedge_for`: 1 in 4, 1 in 3 and 1 in 2, either way up, so an edge can
  lean 1 in 4 off upright as well as off level). Over its whole cells go plates on edge, studs out. Then come tiles
  laid one row at a time over the plates and over the wedges' whole cells. Their joints sit off the plates' joints and
  off each wedge's ends, so each row's tiles tie its wedges to its plates. With rows paired, a 2 x 2 tile took the
  plates' cells and left the wedge's row its own tile, and the jaw fell. The two faces stand on a core a stud thick: a
  47905 (studs on two opposite sides) every second row with two plates between, and a 1 x 3 under the next where the
  core steps forward. A part joined to the core by no chain of studs is reported (`_drop_unheld`). The eye, a gold 1
  x 1 round tile on each face, goes in a cell where it splits no row of tiles between a wedge and the plates: on the
  snout's row it cut the snout's wedge loose. The root stands on the stem's top studs (x 32, 33). Two studs further
  aft it floated (audit v12). The shape: it leans out of the cutwater 1 in 2, stands upright, a stud and a half wide
  under the head, then the chin reaches forward 1 in 4. The jaws are open, the upper jaw's underside is 1 in 2, the
  snout's top 1 in 3, and the crest is swept back 1 in 3 past the head's back. What it costs: the faces are two skins
  a stud apart, so from above and from the bow the gap between them shows, and the wedges' cut cells keep their
  studs. v9's curved slopes, convex on both faces, read as a stack of beads going straight up (a periscope), with
  the element head a pin head on its pole.
- **A purpose-made head** (`head_element`, `HEAD_ELEMENT`): 51344p01, the Horntail head, made in reddish brown, sits on
  a 1 x 1 round post on the board's core, cut off under it (`BOARD_TOP`), through its own tube (`HEAD_TUBE`: the
  tube's opening is 2 LDU over its origin; at 18, its inner end, the head floated). Kept to compare with the board. It
  has no horn now: the tan horn stood up out of the carving. At this size it reads as a printed toy head on a post
  and not as part of the carving, so the board's own head is the pick.
- **The sternpost's tail** (`sternpost`): the same neck leaning aft, curled over by a 1 x 3 x 2 arch with a curved
  top (6005) and a gold round tile in its eye. Its box overlaps the arch's box (the box check flags it); the audit
  seats it.
- **A shield rack** (`_rack_layout`, `_rack_row`): the sheer strake's face is jumpers (3794b) where it is not tiles,
  and each jumper's stud holds a 4740 dish a plate out, centred on the joint between the sheer strake's row and
  the one under it, with a grey round tile for the iron boss (gold bosses read as eggs). The shields run edge to
  edge, two studs apart, across every panel joint too: an odd stud left in a panel goes to a 1 x 1 tile at its aft
  end, so the last shield of one panel and the first of the next stay two studs apart (with the tile at the fore
  end a shield went missing at the joint, v1). Three colours in turn (dark red, tan, black). A bare port is a black
  round tile on its jumper's stud. The jumpers' joints are kept out of the layer under them (`_rack_joints`).
- **Oars stowed in one bundle** (`oar_bundle`): two slim crutches on the keelson, CRUTCH_GAP studs apart, each four
  1 x 2 bricks across the keelson's rows and a 1 x 4 brick with four side studs facing forward; on each side stud a
  1 x 1 clip plate (60897) with its clip up, and four oars (2542) side by side, each shaft in one clip on each
  crutch, blades forward. The trees before it (2 x 2 rounds, a plate across, four side-stud bricks) read as "trees of
  studs". The clips' bar is 4 LDU off its side stud and 20 over it; an oar's shaft is the first 80 of its 144 LDU.
- **A sail bellied by wind** (`_yard_group`, `_arm`, `rig`): fourteen stripe columns, each one smooth surface: 2-wide
  tiles on 2-wide plates in SNOT (`CLOTH`, two layouts so neighbours' joints never line up), 24 studs tall, dark red
  and white in turn. Bricks stacked for a column (1 x 2 x 5s, v3) showed a joint across every stripe. Each column
  hangs by one stud from a 1 x 1 side-stud brick (87087) under a plate arm off the yard, so it may turn to any
  angle; a 1 x 2 hanger's back corners met its neighbour's when they turned. The arms' depths (`DEPTHS`, 40 to 80 LDU
  forward of the yard) and the columns' turns (`YAWS`, 15 degrees at the wings to 0 in the middle, mirrored) came from
  a search over all pairs whose neighbours meet with seams of 1.4 to 4.6 LDU and no overlap; a deeper belly (60 or 80
  more) opens 7 to 8 LDU. Chord turns (14, 14, 14, 14, 0...) gave flat facets. The arms are tiles on half-stud
  jumpers where a depth is odd. The yard sits on a turntable (3680 under, 3679 over) whose top turns with the brace
  (BRACE, 6 degrees): turned only the yard, its seat stood 1.1 LDU in the turntable and the sail was "floating".
  Over the turntable the yard's middle piece is a 2 x 6 on all four studs (`YARD_SEAT_PLATE`): the 1 x 6 on two of
  them was "held on 2 studs past where it lets go", the cloth hanging forward of the yard's line. A
  masthead stands over the yard with a side stud facing forward for the forestay. The catalogue's cloth sails
  (64991c01 and its kin) come in one colour, never striped, so the sail is built.
- **The mast in its fish** (`fish`): the mast is 2 x 2 round bricks on a crossbeam over the keel, the fish a course
  of bricks along the centre line with 4 x 4 plates over and 2 x 2 curved slopes (15068) for its tapered ends, the
  mast through it.
- **Shrouds as strings** (`_shroud`): a 14225 string's ends are 1 x 1 rounds 8 LDU thick, each with its socket under
  it, 600 LDU apart; each must sit within a seat of a side stud. Here they run from the mast's side studs to
  chainplates (a jumper, a 1 x 1 round brick, a round plate, a side-stud brick) on the crossbeam's ends, 9 studs out
  either side, 0.28 LDU off at each end. **A side stud's centre is 10 LDU under its brick's top** (`SIDE_STUD`, 14
  over its foot), not at the brick's middle: at 12 every end stood 2 LDU off and its stud cut into the end's ring
  (sail v1's audit), and the oar clips were off the same way. No forestay: it would cross the belly; in the ship the
  masthead stands above the yard and the forestay runs to the stem.
- **A crew posed for its jobs** (`crewman`, `CREW`, `PROPS`): lib2's figure group with each arm turned about its
  shoulder pin (Rx(-a); the hand rides on the arm, its place and matrix turned with it). Iron helmets with nose guards
  (53450), hoods (30381), a cowl (4505a), beards (93223, 15501) and wool colours; never horns. A plain head read as
  faceless: each figure has a printed face. A hood or cowl drapes over neck and shoulders, so a moulded beard passes
  into it and so does an arm raised past 90 degrees (`HOODS`). A cape at the neck lifts the head and beard 2 LDU
  (`CAPE_LIFT`). Raised arms read as waving, so no arm is past 75 degrees and each figure holds its job, both arms
  forward: a rope or the tiller is a 3L bar (87994, tan or reddish brown) in one hand, on the grip's own axis, the
  hand turned on its wrist till the grip lies level (lorry's search), the bar 30 LDU inboard of the grip and 34 out
  (`BAR_INBOARD`: longer, it met the next man's hand five studs on). **GRIP_AT and GRIP_AXIS are in 3820's own
  LDraw frame**, as the figure group is: turned into lib2's by mistake, the grip stood 20 LDU off, every bar passed
  6.5 LDU into its hand and none was held (crew v5's audit); a test reading the parts in lib2's frame turns them
  (y and z) there. **One bar cannot lie in both hands**: the audit joins a bar to a grip within 2.6 degrees and 1.5
  LDU (joints.gd's COAXIAL, ROUND_OFF_AXIS), and the arms hang canted 10 degrees out, so two levelled grips' axes
  stand 15 degrees apart; a search over both arms' raise and wrist (bench scratch viking1/crew/twohand.py) found no
  pose with both on one line. The bucket (12884c01, no socket under it) hangs upright from one hand by its handle,
  whose bar crosses its origin; the arm at 50 degrees holds it clear ahead of the legs and below the hood (at 60 and
  over it met the hood's drape).

```sh
python3 tools/designlib/longship.py $OUT       # hull, dragon_board, stern, gunwale, sail_red, sail_darkred, crew
python3 tools/minitest.py tests/test_designlib_longship.py
```

## The whole longship on its sea (`viking_ship.py`; viking2, 2026-12-29)

The modules above joined into one ship (two hull ends, the bow's turned about, meeting midships in a scarf), with a
deck, the rig, the crew at their jobs, deck gear, a steering oar and a thin sea. What the whole file's audits taught:

- **A part's body is not its grip** (`seat`, `_grid`, `lay`): `Model.add` lays a body's low corner on a cell, right
  for a body square about its studs. A cup's handle or a hinged box's lip adds half a stud on one side, so the part
  landed half a stud off its studs, 4 LDU into them; a 2 x 2 round splat (80677) grips four studs with its lobes a
  half stud past them both ways. `seat` puts the origin where the part's own studs say (on a line between studs or
  on a stud's middle, from its catalogue bounds' nearer edge) and returns every cell its bounds reach, a clip's or
  a handle's too, so nothing is laid there (a clip plate's clip met the plank beside it, the audit).
- **What a stud cannot enter stands on tiles** (`_bare_cells`): under a strake on its edge, a turned joint link, and a
  plate half a stud off the lattice (the stem's foot over the centre line), the base's top layer is tiles: a stud
  there ran 4 LDU into the part or seated it 2.9 LDU off.
- **A carved board's spine on even rows** (`board_spine`): a row is a stud and the middle's courses are plates, so a
  spine brick on an odd row hovers 4 LDU over its plate, and 15 parts of the tail with it. It is refused now.
- **A string's length is exact** (`string`, `STRINGS`): the audit puts an end off its stud at 1.3 LDU, and no spacing
  on the lattice gave a 31L string's 600 from the mast head to a post. A 21L from the hounds (a mast course of a 1 x
  2 with side studs, under the turntable) to posts 392 lower and 80 across sits 0.08 off.
- **Nothing joined to the hull joins what turns**: the shrouds go to the hounds under the turntable, the helmsman
  holds no tiller, so the Steer and Brace turntables are free. The steering oar's first part on its turntable is a
  round jumper (18674): a square jumper's corners swept into the sea at 4 degrees. No forestay: from the masthead it
  turns with the yard, and from the hounds it runs through the sail.
- **Deck beams join through the planks** (`deck`): each row's beam is at most three 1-wide plates, one over the
  centre line on the sleeper, their joints off the last row's; a beam that no plank ties to the sleeper is found
  (union-find over the planks) and reported. A beam ending under no plank was held by nothing.
- **check_design's seams between neighbours**: two tall things in neighbouring stud columns with nothing over both
  make a seam however far apart they stand along the other axis. A 1 x 1 x 5 yard crutch beside a crewman made a
  7-plate one, so the crutches went; a log brick (30136) in each shroud post, a stud inboard across the midship
  joint, is the cleat the shroud is made fast to and the one part over that line above the sheer.
- **The sea's white water** (`bow_wave`, `SWIRLS`): the bow wave is white curved slopes (61678, 50950, 11477) laid
  across the water against the hull, longest at the cutwater, the high end against the strakes (a curved slope's
  high end is its own -z), with spray beyond each (a white plate under a trans clear splash, cone or round plate, a
  white swirl or petals). Where the water runs clear, white quarter rounds and cut corners lie a plate under the
  clear tiles, churned water seen through them; laid on the top, white plates' studs read as ice floes (the first
  Hero). A list of pieces laid "each kind in turn" must skip to the next kind that fits: a 6 x 6 that fits nowhere
  held the turn and no other kind was ever laid.
- **A corner-round tile's turn read from its geometry** (`round_rot`, `ROUND`): the rim's quarter-round tiles had
  rots 1 and 3 swapped; the round corner is the box corner with no vertex near it (tests read it from the .dat).
- **Deck gear** (`GEAR`, `gear_spots`): biggest first so the small fill the gaps. The bollard (37762) stands on a bar
  hole and the 2 x 2 x 2 box (4345b) on a flat floor: the audit found each held by nothing and in the beam under it.
  A thick C-clip (61252, 63868) hangs 1.45 LDU under its plate (catalogue `bounds_min` under `body`): beside it on
  a deck of beams there is always a beam, 4 LDU in. So it is with anything reaching past its own cells under the
  deck's studs' tops: the clips of 4081b and 6019 and the grips of 2540, 48336, 60478 and 26047 ran 1 to 2 LDU into
  the next stud (Tested). A sack (10169) stands on no stud and fell. What stays: crates, barrels, a basket, a hinged
  chest, a cask, a cup, a goblet, a grille and cleats with clips on their tops (the test reads each part's .dat).
- **Crew a stud clear of what stands near them**: a brace's rope, a 3L bar in the hand, reaches a stud and a half
  aft, and a hand a stud to the side; a rope 2.5 LDU into a shroud's string and a hand 2.1 into its log cleat, and
  a hatch's grip (2432) 1 LDU into the bailer's held bucket, are Tested's, not the audit's: the audit's collision
  pass leaves figures out.
- **The bilge is dry** (`sea`): the water is a flood fill from the oval's rim through the cells the hull leaves
  free, so the 164 cells inside the hull are not sea; filled, the sea's plates stood in the bilge under the deck.
- **A cut end's footing held from above** (`longship.hull_end`): where the scarf leaves a strake's first stud for
  the other end's face, the footing brick's stud there holds nothing, and the bow's whole midbody (159 parts) stood
  on the base held by nothing. A rib two bricks tall (87087 at the cut) holds the panel by the strake over it.
- **A base Tested can lift as one** (`sea`, `BAND`): Tested lifts the model and every piece not joined to the rest
  "stands against" it. Each layer is filled whole, rim and all: filled apart, the rim's two layers were a ring of
  57 short stacks of their own. The top layer's rim is a band two studs deep of 2-wide plates along it, so each runs
  on under the water. At the oval's tips the fills (each piece reaching +x, +z from its first cell) laid every
  column a 1 x n of its own in every layer; a 1 x n plate along x across the last four columns, row by row,
  stitches them. One piece now (the test joins each part to the studs under it).
- **A turned part takes its corners' cells** (`free_cells`, `_obb_in_box`): points on a grid inside each cell miss
  a turned plate's corner that reaches 1 LDU past the middle cells; the bow's turned faces stood 1.1 LDU into the
  sea's tiles and joint links 1.3 into a deck plate (Tested). A turned part is now tested as a box against the
  cell's box (separating axes).
- **A corner plate's open cells** (`stud_cells`, `_ride`): a 2 x 2 corner, a cut corner or a round corner reaches
  cells it has no stud over (`stud_cells` reads the top studs from the .dat: stud.dat and the stug- groups, through
  subparts). A 1 x 1 tile laid over one is held by nothing (four of them, the audit). Lay a curl only where each
  open cell has a neighbour with a stud, held for it when the curl is laid (a neighbour only checked free was made
  open by a later curl, or taken by another's ride: one build in four), then a 1 x 2 over each held pair before the
  rest are tiled; a round 2 x 2 tile's
  one tube needs two studs. An inverted 4 x 4 dish (3960) stands on its middle stud and the studs round it run
  3.6 LDU into its bowl: not on a stud field.
- **A gull on the yard** (12891p01): its foot's tube on one of the yard's top studs; it turns with Brace.
- **A carved neck is a line, not a stair** (`BOARD_NECK`, `BOARD_BACK`, the lead's look and both first critics):
  a front that leaned, stood, then leaned again read as a stair of blocks, and a tall head with a square snout as
  a T-rex. Each side of the neck is now one lean, 2 rows up for 1 on, two wedges each, parallel; the head a row
  lower (each jaw a row thick, the mouth a slot, the snout's top falling from the crown). A wedge's body is two
  studs deep inside its slant, so a slant over a slant needs four rows between them: the mouth's top is level,
  which frees the snout's top to slant. The tail's foot takes the same lean, so bow and stern rise alike.
- **No crest on a board head**: a crest one or two rows thick swept back past the head's back read to all four
  critics of two rounds as "a slab jutting off the skull like a cap peak", the animal "a duck-bill". The head's
  back rounds over instead, a stud aft of the nape. Each wedge at the crown needs its own spine brick (two at row
  8): a wedge on no seed, tied only by 1 x 1 tiles, was held by nothing in every pairing.
- **A mark must not cut a tie**: a tooth plate in the tail's tip took the cell of the 1 x 2 tile that tied the
  tip's plate to the hook, and left both held by nothing. A mark goes where the tile it replaces ties nothing.
- **Wedges bridge no seam** (`BOARD_FAR`): check_design counts a wedge plate as a curve, which neither holds nor
  crosses a line, so on the lean neck no part crossed x 33|34 for 8 plates. The far face's tiles laid a row at a
  time cross it; the near face's, paired over rows 1 and 2, tie the neck's foot to its spine. The board is one
  whole by both faces together, so they need not be mirrors in their tile layer.
- **A calm sea** (`sea`): white only where the ship makes it (along the hull, the bow wave, the wake, the wake's
  clear tiles over white curls) and the swell graded by distance from the hull, dark azure, then blue, then dark
  blue to the rim, with a few long thin streaks of blue (blobs stretched 6 to 1): blobs of three colours and white
  islands read as a quilt with ice floes (both first critics).
- **One deck colour** (`DECK`): reddish brown boards among dark tan made the deck a jumble the reddish brown cargo
  vanished into. The planks are all dark tan; the hatches (2432, not made in dark tan) stay reddish brown.
- **A carved board's marks** (`BOARD_MARKS`, `board_face`): a flat board reads as a box; a few 1 x 1s in its tile
  layer carve it. A tooth plate (49668, its tooth a stud long in its own plane) up from the lower jaw and one down
  from the upper, a stud apart, cross the open mouth; a black round tile is a nostril; a cheese slope over the eye
  stands 8 LDU proud, a brow. Each sits on the plate layer's stud as the tile it replaces did, and is placed at its
  cell's own origin and turned about its stud (`Model.add` lays a body's low corner on the cell: a tooth plate
  turned down landed a stud high).
- **Foam in streaks, a base that is not a beach** (`sea`, `RIM`): white drawn cell by cell along the hull read as
  chips; one draw for every three studs makes streaks (the wake's lines too: lone squares offshore read as dropped
  tiles). Clear tiles over a dark tan rim read as sand with clear studs; over black, with the ring inside a plate
  lower again, as "unfinished terraces". The water runs at full height to the rim, and the rim is black tiles, a
  plain border a plate under it.
- **Slim crutches, a blade on the oar** (`oar_bundle`, `STEER_BLADE`): a 1 x 2 brick stack under each crutch read
  as a pier; two 1 x 1 round posts read as a trestle, and two courses of them (not four) bring the bundle to the
  gunwale's height: four made it "the tallest thing forward". A steering oar of round bricks read as a bollard:
  three of its courses are 1 x 3 bricks reaching aft off the shaft, a blade that turns with it (the sweeps stay
  clear).
- **Open water is tiles, not tiles over studs** (`sea`): trans light blue tiles over the swell's plates showed "an
  even grid of studs seen through tiles". The open water is the swell itself, tiles in its three blues; plates
  only where something stands (the white water, the bow wave, the wake's curls and clear tiles). 160 fewer parts.
- **Carve a mark in the board's own colour**: white, then tan tooth plates read as buck teeth, then as "square
  blocks with bare studs": the carrier plate shows whole. In the head's colour only the tooth's point reads, in
  the open mouth, as a carved fang.

```sh
python3 tools/designlib/viking_ship.py $OUT    # ship.ldr (bow +x) and ship_hero.ldr (turned, with the motions)
python3 tools/minitest.py tests/test_designlib_viking_ship.py
```

## The carved ends sculpted, a round yard, a backstay (`drakkar.py`; viking3, 2026-12-29)

viking2's ship ranked 7 of 8 among real 10K-supporter Ideas entries; every judge named "a blocky, stepped hull and a
simple dragon head". The ends were boards of plates on edge, their outlines staircases. Each part below was built
alone at full size and audited before the ship (`python3 tools/designlib/drakkar.py OUT`: dragon.ldr, end.ldr,
tail.ldr).

- **A neck as a leaning band of courses** (`NECK`, `_neck`): studs-up courses, each a stud or two further forward
  than the one under it, every step capped so no corner shows: a 45 degree slope (3040b, turned to look back) on the
  nape's step, a tile where a foot would show, an inverted 2 x 1 curve (24201) under the throat's step, its foot's
  stud in the course and its lip reaching out. Cells under a lip stay open (the curve shows), and a plate laid
  there floated. A stud under the inverted curve's foot runs 3.7 LDU into it: a tile goes under the foot.
- **A head from curved slopes** (`_head`): a lower jaw (a 1 x 3 across, plates along), tan teeth (cheese slopes) and
  a dark red tongue tile, cheeks, the upper jaw a plate course with fangs (15070) at its corners, and over it the
  snout: three 4 x 1 curved slopes (61678) abreast, falling to the nose. The 61678's thick end is an arch (a hole
  through it from side to side, 12 LDU tall): a 1 x 2 plate under it, its studs up in the arch (a tile left a 4 LDU
  slot before the eye; a plate and a tile run 4 LDU into it). The skull is bricks (3004 with 3005s), the eye a gold
  round tile on a side stud (87087), the crown a curved slope and cheese slopes, the horns curved horns (87747) on
  open-studded round plates, the bar's origin 10 LDU up or it sinks 3. The snout ends where its curved slopes thin
  out: a stud of flat plates and tiles past them read as "a duck's bill". Over the eyes the crown's course reaches a
  stud out each side (a 1 x 2 across from each side column), a cheese slope falling outward on each end: a brow
  ridge standing over the eye (without it the critics read the face as "startled rather than fierce").
- **The throat stays curved** (24201): an inverted 45 degree slope (3665b) makes it one straight edge, but the line
  between it and the course's one-stud run lies on the next course's line between its nape and run, 6 plates that
  nothing crosses (the seam check_design reports); a curve neither holds nor bridges. A brick with a curved bottom
  (5847) shows the studs inside it through square holes in its sides.
- **Strakes that run on into the stem** (`longship.hull_end(sheer_face=True)`, `_panel_try`): the last wedge of
  each strake laid again one layer out, a face over the stem's foot, but only where every cell is held by the layer
  behind; a wedge the audit finds unheld (`unheld ... in layer n at [(u, ...`) is skipped on the panel's next pass
  (`sheer_skip`). Ahead of the faces a skin covers the stem's courses: 47905 bricks in the stem (studs both sides,
  `SKIN_STUDS`) carry plates on edge and tiles over them (`stem_skin`), so no brick course shows at the waterline.
- **A sternpost that rolls inward** (`_scroll`): the post is the neck's first five courses; on its top a 1 x 8
  plate reaching three studs in, a run of bricks on it, and the crown two 4 x 1 curved slopes back to back, peaking
  two studs in from the post, the outer one falling to the post's outer face (a cheese slope and a 3 x 1 there stood
  out past it as "a beak-like point"). Under the plate's inner end 1 x 1 bricks hang (each stud in the one over it)
  down to an inverted curve whose underside rises back toward the post; in the curl's hollow a brick with a stud on
  each side (47905) carries a gold 1 x 1 round tile on each face, the eye of the curl (a round plate under the arch
  read as "a yellow speck"; a 2 x 2 round there as an animal's eye, "a second head"). A click hinge's audit treatment was unknown and the 1 x 6 curved-top arch (15967)
  has its short leg off the plate lattice, so it stays studs-up.
- **The stem's cutwater without caps** (`longship.stem(caps=False)`): the 1 x 2 tile on each curved slope's head
  stands 8 proud of the curve, "two patches" to both critics; bare, its two studs stand 4.
- **A round yard of bars** (`viking_ship.yard_group`, `YARD_BARS`): eight 4L bars end to end, each in the clips on
  top of 1 x 2 clip plates (44861) on the columns' hangers and on the sling. A 1 x 1 clip tile (2555) has a bore and
  no grip, and the audit held nothing with it. Bars end to end hold nothing to each other: a batten of tiles on the
  clip plates' inboard studs ties the columns, each of its joints between two clips no bar joint falls between, so
  each tile run shares a bar with the next (`YARD_TILES`; the test walks the chain, and a batten whose joint shared
  a gap with a bar's let 73 parts fall in the audit). The bars reach 34 LDU past the cloth at both ends.
- **No daylight under the yard** (`yard_group`): the hangers, one stud wide every two, left daylight between them,
  "a crenellated row of brown plate stacks" to both critics. Each column's other stud of width is closed by two 1 x 2
  plates under a 1 x 1 plate and tile in the clip line (held by the batten over it). All in the yard's colour: in
  the cloth's, the straight line under the yard does not follow the cloth's belly and read as "a ragged checker of
  misaligned blocks", and check_design called the small dark red parts speckle on a dark red wall.
- **One dark brown strake** (`viking_ship.rubbing_strake`): strake 3's rows, face and laps in dark brown where made
  in it (two 4 x 2 wings at each end are not), a band under the shields; the hull read as "one brown mass".
- **Braced to show the sail** (`SHIP_BRACE`, 18 degrees): at longship's 6 the broadside saw the sail's edge. The
  Hero file is turned 180 degrees (`write`) so the Hero looks at the bow quarter, the bellied sail's tiled face and
  the dragon near.
- **A string may lean a little** (`string`, `LEAN`): the seats allow a stud's way 2.5 degrees off (`Seats.FLAT`,
  0.999) and an end 1 LDU across (`SEAT`). So a 41L string runs from the mast head's side studs (a course of two 1 x
  2s along the ship under the turntable, studs 20 out) to the scroll's side stud (10 out), leaning 0.7 degrees,
  1.5 LDU short, each end 0.77 off: the backstay (`backstay`). Still no forestay: from the fixed mast it cuts the
  sail, which hangs forward of the mast, from the masthead it turns with the yard, and from above the yard no
  string made (41L the longest) reaches the stem and clears the yard.

```sh
python3 tools/designlib/drakkar.py $OUT        # dragon.ldr, end.ldr, tail.ldr: each module alone
python3 tools/minitest.py tests/test_designlib_drakkar.py tests/test_designlib_viking_ship.py
```

## The neck built sideways, a sheer rail into the stem (`drakkar.sideways_neck`, `longship.rail_runs`; viking4, 2026-12-29)

viking3 ranked 7 of 8, and every judge and critic named the same two things: the dragon's neck and head were
blocky, and the hull's ends stepped, because both were built studs up in courses. Each module was built alone at
full size and audited before the ship (`bench/results/viking4-2026-12-29/neck`, `ends`).

- **A neck built sideways** (`sideways_neck`, `NECK_CORE`): the core is studs-up courses with side studs. A brick
  with studs on two opposite sides (47905) stands at every fifth plate, two plates over it, so its side studs fall
  on a 20 LDU row lattice that starts 4 LDU up (`NECK_Y0`). On each side a skin hangs on those studs: plates on
  edge (`SKIN_A`) and tiles over them (`SKIN_B`), their outer face 26 LDU off the centre line. The S is drawn by the
  parts' own curves, never by course ends. The nape is a quarter disc of three round tiles, each set inside the next
  (79393 is a ring of radius 2 to 3, 27925 a ring of 1 to 2, 25269 a disc of radius 1, all with one centre:
  `ARC_CENTRE`). The throat is a 4 x 4 plate with a quarter circle cut from it (35044), running into the jaw. The
  curved parts are placed by the quadrant their body lies in from the arc's centre (`_skin_arc`), not by a guessed
  spin. The 3 x 3 round tile alone is a ring: the render showed the studs inside it.
- **The skull's back rounded the same way** (`_skull`): a side-stud brick in the skull carries a 1 x 2 plate on
  edge and the nested 2 x 2 and 1 x 1 round tiles over it, so the occiput is a radius-2 curve. It replaces the 45
  degree slope it was. The upper jaw's side runs under it are tiles, or their studs run 4 LDU into the skins.
- **Hinge plates turn one way** (`bench/results/viking4-2026-12-29/hinge`): a 1 x 2 hinge
  plate pair (2429 and 2430) audits at 0 and -12 degrees. At +6, +12 and +25 the halves collide: the top half swings
  only toward its knuckle side. For a sheer that bends up, the knuckle would stand 10 LDU over the sheer at each
  joint. So the rail turns on one stud instead.
- **A sheer rail of runs turned on one stud each** (`rail_runs`, `rail_place`, `hull_end(rail=...)`,
  `drakkar.RAIL`): over the bow panel's top strake, tiles two rows deep (`RAIL_TILES`) are each turned in the
  panel's plane on a single pivot. The pivot is a 1 x 1 round plate, a jumper or a 2 x 2 jumper (`PIVOTS`) that
  takes face-tile cells, so it stands at a cell's centre, an edge or a corner. Each run starts within 0.15 stud of
  where the last one ended, does not overlap it, and keeps its top edge within (-0.15, +0.3) rows of the sheer.
  The chosen chain bends least: the sum of the squares of its bends, counting the first run's bend from the flat
  sheer. The best chain is four runs, at 13.0, 14.9, 21.7 and 26.8 degrees, from 0.75 to 12.95 studs. The greedy
  farthest reach gave two runs and a 12 degree kink.
  The doubled sheer wedges (`sheer_face`) are gone with it, and so are their bare studs. A pivot also grips the
  layer under it, as a face tile would, so it counts in the hold check (`_drop_unheld`'s occ). Without that, a sheer
  wedge near the stem that the face tile had tied in read as unheld. `panel` tries the next chain
  (`RAIL_PICKS`) while any part is unheld. `rail_runs` keeps its answers by their cells, since a panel's 200 tries
  all ask the same question.
- **A scroll built sideways** (`drakkar._scroll_sideways`, `SCROLL_*`): both critics named viking3's scroll first,
  calling it "a hammer or a bird's head" and "a flat-topped hook with a square-cut drop". It is now built the way
  the neck is. On the post's top sits a core of side-stud bricks at rows 0 and 2. On each side is a skin whose
  rim is round tiles: a half ring of three studs (two 79393) over the curl's eye, a ring of two (27925) falling
  inboard, and a quarter disc (25269) turning back under the eye. The eye is dark brown round tiles that fill the
  ring, with a gold 1 x 1 round boss where the curl ends. The rim's stem is two studs wide over the post's outer
  face, so the post rises into it. The backstay's end is a 1 x 1 plate on the skin, its stud where viking3's side
  stud was (row 0 of the skin lattice is that stud's row). The string is 1.57 LDU short, as viking3's was, and it
  stands 26 out against the mast head's 20, so it leans 0.4 degrees. Not done: the post's top courses still sweep
  outward under the scroll (the neck's old throat), which leaves a notch under its stem.
- **The throat closed** (`THROAT_FILL`): a plate a stud long, a plate under the jaw's plates. Before it, the slot
  between the skins under the jaw showed the plates' raw ends.
- **A deck of tan and dark tan** (`viking_ship.PLANK`): both critics still read the deck as "brown on brown". Two
  boards in five are now tan. They come from the same draw as before, so the layout is unchanged.

```sh
python3 tools/designlib/drakkar.py $OUT        # dragon.ldr, end.ldr, tail.ldr: each module alone
python3 tools/minitest.py tests/test_designlib_drakkar.py tests/test_designlib_viking_ship.py
```

## An alpine ski hut in deep snow (`hut.py`; showcase18, 2026-12-30)

A one-storey log refuge sunk into a snowy slope: log walls between posts, a steep roof heavy with snow over a
bare ridge, a stone chimney with a plume, warm lit windows with shutters that close (the motion), skis in a rack,
a log store, a sled, three firs, and a figure sweeping the stoop.

- **Curved slopes are held under their LOW end.** The audit seats a curved slope (15068, 11477) by the anti-studs
  under its low end, whichever way it falls (`DIR_ROT`: rot 0 falls +z, 1 +x, 2 -z, 3 -x). A roll over the verge
  laid on the bare bargeboards floated. It now sits on a 2 x 2 plate that reaches a stud past the panel's end over
  the board (`_verge_cornice`, through lib2's new `verge_dress` hook), the curve's low end over that plate.
- **Snow pillowed over a bare ridge** (`snow_dress`, `_cap`): the ridge cap is dark timber tiles (the wind took
  the snow off), and the course under it on both sides is curved slopes rising to it, so the ridge reads round.
  The field below steps down in long horizontal courses (`FIELD_TOP`, `THICK`); a thick run ends in a curved lump
  (a square end read as a loose board), and a thin run in the front's thick course gets a plate under it (a white
  dip there read as a lost part, brown shingles in it as a hatch). No lip hangs over the door and window (`EAVE_CLEAR`): the critics twice
  said the eave hid the best part.
- **Spaced bargeboard brackets** (`lifeboat.boards(bracket_step=3)`): a bracket every third row, but every
  backing piece keeps its last row and the top three rows keep theirs. Spacing them alone opened a 6-7 plate seam
  under the ridge (signalbox.seams: a side-stud bracket's box bridges the board line to the panel).
- **A fir is a tall cone of corner-slope tiers** (`fir`, `_turned`, `CORNER`, `FIR_SNOW`): each tier is four
  corner slopes whose studs meet in a 2 x 2 over the trunk's line, 33 degree 3 x 3 ones (3675) for a tier six wide
  and 45 degree 2 x 2 ones (3045) for four. Every second tier is built in its own Model, turned 45 degrees about
  the trunk and added unchecked: it stands on a 2 x 2 plate held at its middle tube by a jumper's one stud
  (87580) on the tier below. The snow is two of each tier's corners in white, the pair alternating tier by tier,
  never a plate: square slope rings with flat white plates between them read as a green pagoda (the lead, v19).
  Tiers 6-6-4-4-4 under a 2 x 2 cone and a white round tile stand 2.2 times as tall as wide; three firs grouped
  by the gable, the tallest a row behind the young one, so its crown rises past the roof's end.
- **Skis that read as skis** (`ski_rack`, `SKI`): the 6L minifig ski (90509), its curled tip up, hung by its one
  stud in a side-stud brick under the rack's rail; dark ski poles (90540) beside it in round plates with an open
  stud. The flat 4L ski (99774) upright read as a paddle (the lead, v19); red poles beside the red snow poles
  read as more markers.
- **A slope the hut is sunk into** (`scene`, `BACK_RISE`): the ground a course higher behind the hut and past the
  gables' back halves, two more against the back wall, and a bank of 2 x 2 curved slopes along the back wall
  rising to the logs (a flat top on the raised back read as a box). The cut faces are two greys brick by brick
  (`ROCK`; a tan bed read as a plinth's stripe).
- **A shovelled path** (`hill(trod_colour=, rounded=)`): light grey tiles from the step to the front edge, a
  curved slope bank either side, the front's last two rows rolled over the edge in curved slopes (a one-stud
  ledge along the front read as a stand's stepped plates), and a pinwheel mound of four 2 x 2 curved slopes, each
  falling a quarter turn on from the last (a 4 x 4 dome read as a snowball).
- **A sled** (`sled`): 1 x 6 runners, their front two studs curled up in a 1 x 2 curved slope each, two slats a
  brick up on black round bricks with the snow showing between (a deck under the slats read as a pallet; slats a
  plate over runners flush with the snow's tiles read as railway track).
- **Door lamps, not icicles** (`beam_end`, `LAMP_COLOUR`): a cone hung point down under each beam's end by the
  door. Clear, then light blue, all four critics took them for lamps, and cold ones; trans orange makes them
  lamps. A studded 4 x 4 cap round the chimney pot read as a tray: tiles round the pot.
- **A chimney pot and a leaning plume** (`PUFFS`): a dark 2 x 2 round brick as the pot on the snowy cap, then
  round plates and bricks a stud further downwind each course. Not dishes: a 3 x 3 and a 4 x 4 inverted dish
  seated stud on stud read as a mushroom (v16), and a dish's socket is a plate up inside its dome, so one set on
  a round plate's stud hovered a plate over it (audit).

```sh
python3 tools/designlib/hut.py $OUT scene      # hut.ldr: the whole scene; 'hut' and 'hutroof' build parts alone
python3 tools/minitest.py tests/test_designlib_hut.py
```

## A houseboat whose roof lifts (`houseboat.py`; showcase17, 2026-12-30)

- **A barge's rounded ends as one line**: at each corner the 4 x 4 corner-round bricks (48092), the deck's 30565
  (its white edge is the sheer line), and the gunwale's and deck's nested quarter tiles (27507, 79393, 27925, 25269)
  all share their arc's centre, so the sides, the sheer and the gunwale run round the bow with no step. The deck
  plate covers every hull cell. The small dark slots on the curve are the parts' own pry notches.
- **Water meets a hull**: the hull's shell stands on footing plates flush with the water's tiles, so no base shows at
  the waterline. Where a round only partly covers a footing cell, a white quarter tile on its stud follows the curve.
  Ripples are broken lines of plain white 1 x 2 to 1 x 4 tiles along each side and across each end, with every third
  run stepped one row out. Rows of even dashes read as a road's markings, clear tiles over a studded base show its
  studs, and round 1 x 2 tiles read as pills.
- **Weatherboard square on**: 1-wide plates in the wall colour, one plate per board, twelve courses up the wall, each
  board's joints off the joints of the one below. They give the finest line square on, with no studs on the face,
  and the white trim (1 x 1 corner posts, window frames, 1 x 4 sills, one tile course for the wall plate) sits flush
  in the boards. Board tiles on side-stud bricks, a brick apart, read as three log rows and stood proud of the posts.
  At an inside corner, nothing crosses the line between a post and its boards, so the wall's first board turns in a
  stud in two layers per wall direction (`STUB_X`, `STUB_Z`). The turn-in is unseen and keeps check_design's seam rule.
- **A lid roof on hinges**: 6 x 2 curved slopes back to back over a plate layer, with the crown tiled and inverted
  tiles underneath, so the lifted lid shows a ceiling. It sits on three tilting hinges on corbels in the back wall's
  top boards. The motion "Lift the roof" turns it 95 degrees, played clear both ways. Everything over the walls is in
  the lid, and the flue meets the chimney's cell.
- **A furnished inside at minifig scale**, from bow to stern:
  - a bed with headboard, sheet, pillow and quilt, a jumper-topped bedside cabinet with a lamp, and a chest of drawers
    (92410 with 4536 drawers);
  - a galley: drawers, a worktop, a hob with a kettle, a sink with a tap, and a pan;
  - a sitting room: a stove with its flue, a log store, an armchair, a table with a teapot, a rug and a cat.
  The sitting room is placed in the far half at the hero's end, so the open hero sees the stove, chair and table over
  the near wall.
- **Reeds**: clusters of 3L and 4L bars in olive and dark green, on black open-stud round plates (a shadow in the
  water), with dark brown lightsaber hilts (15556a) slid down a few as cattail heads. Each of these read as something
  else: sea grass fans as cacti, clear feet as glass tubes, telescopes as pipes, grass stems (15279) as fiddleheads.
- **What Tested (the Share panel) refuses**, each one found by the strict audit:
  - a part that only stands on its own shape: a bicycle on its wheels, a lantern on a plate, a pan on a hob;
  - a part wider than its one stud, among tiles: a cat, a bucket, a duckling or a lily pad in the water's layer.
    Fix it with a round plate under it, so it clears the tiles round it.
  - tabbed 1 x 1 flowers side by side, at 24 LDU each; five-petal plates (24866) fit a stud;
  - a tuft whose leaves reach into a cell something stands in.
  roof_audit's --json lists every pair (`tested.whole_all`); the gate line names only the first.
- **Misreads at this scale**:
  - a lamp post (723) read as a lattice pylon;
  - a gold cone on a tiller post read as a trophy;
  - a frog face-on read as a vase;
  - white 1 x 4 dashes at even gaps on opaque dark blue read as a road's lane line, and medium azure 1 x 3s there as
    cyan markings;
  - 1 x 1 red round bricks under a dome read as a fire hydrant (a pillar box is 2 x 2 round under a dish);
  - the oval tree part (3470) has its own green stem and disc: "a ball on a stick, a toy topiary".
- **Water with depth** (`water`, `long_tiles`): trans light blue tiles straight on a dark blue base show its studs
  as a grid, "a studded tray". The shallows are opaque medium blue tiles in a clean band two studs round the hull
  (a ragged edge of single cells made the water a pixel mosaic), dark blue beyond; the ripples are medium azure on
  the shallows, a step lighter, one to three studs, singles as round and quarter-round tiles, and the quarter tiles
  on the rounds' footing azure too (white there read as loose blocks). Water rows start with a 4, 6 or 8 so their
  joints stagger in fewer parts.
- **A barge's bow** (`deck(bulwark=True)`): both ends the same round with a level sheer read as a bathtub. The bow's
  round is carried a brick over the deck (4 x 4 macaroni brick, capped), a brick across between the rounds with
  two black bitts on it.
- **Fenders and a life ring on SNOT** (`fenders`, `side_tile`, LIFE_RING): a 2 x 2 round tile with a hole (15535)
  on the side stud of a 1 x 1 brick (87087) is an old tyre fender in black on the hull's top course, and a life
  ring in white between the windows. 87087's side stud stands 10 LDU under the brick's top, not at its middle. The
  tile must be turned with its top looking out (lib2.FACE['+z'], its origin a plate out from the brick's face).
  Turned FACE['-z'], its top lay on the brick and Tested read it as falling; 14769 at the middle missed the stud
  by 2. A white disc without a hole reads as no ring.
- **The part cap pays for detail**: at 1100 the base's tie layer of 2-wide strips (50-odd plates) became 6-wide
  bands whose lines are kept off the lower layer's (`slab`): 75 plates to 43.

```sh
python3 tools/designlib/houseboat.py $OUT     # houseboat.ldr and _open, _half, _off (the roof lifted, half, off)
python3 tools/minitest.py tests/test_designlib_houseboat.py
```
- **A tree in tiers** (`bank`, CROWN): leaf plates threaded on a round-brick trunk, a brick between each and the
  next, broad leaves low and small high, each turned off the one under. All on top of a bare trunk read as a palm;
  two leaf plates stacked straight on each other ran 1.1 LDU into each other (Tested).
- **A sheer that rises to the bow** (`deck(bulwark=True)`): a 4 x 1 curved slope (61678) on a 1 x 4 plate, its
  high end against the bow's raised bulwark, its low end at the gunwale: the bulwark no longer starts with a square
  step. Turned 1, its high end is to -x.
- **Window boxes** (`deck_life`, TROUGHS): a 1 x 4 log brick on the gunwale under each window, leaf plates at its
  ends turned off the box's ends (a stud aside they run into the flowers), flowers between. Round bricks as
  stems under the flowers read as bottles.
- **A stone bank in tones** (`staithe`, STONES): masonry bricks recoloured after the run, dark tan twice as often
  as each grey. One colour read as a cut section; but long 1 x 4 masonry still reads as stripes.
- **Water without confetti**: single round glints only in the rows by the hull, the outer rows in 2 and 3 long
  runs. Dots scattered across the water read as confetti, and quarter tiles leave a dark hole in their cell.
- **No stud under the water** (`test_no_stud_shows_in_the_water_and_nothing_on_it_is_trans_or_white`): every part
  on the water is opaque and none is white, and every stud at or under the water's top outside the hull has a part
  over it. Trans tiles over a studded layer show its studs. White dashes at even gaps read as a road's markings.
  The test reads each part's box against the catalogue's stud count, so a removed tile fails it.
- **For the next build: what the gate and the critics still found** (PASS FEATURED, 0.583 vs a bar of 0.222, but
  every one of 6 trials gave the same faults):
  - "A tub-like hull": both ends the same round on a level deck read as a bathtub for four critic rounds. A curved
    slope rising to the bow is not enough. A barge's bow wants its own shape from the first module: a raked stem
    (wedge plates or bows meeting at a point), a sheer that rises over its last third, and a stern unlike the bow.
    Plan the hull's plan and side line before the cabin, and judge it alone in a side view.
  - "A plain tree and bank": leaf plates on a round-brick trunk read as a pole with discs. A bank of one stone run
    and a grass top reads thin. A tree wants a branched trunk (bars and clips, or bricks turned out) with leaves
    in clumps at their ends. A bank wants layers: stone, then soil, then turf over its edge, with plants in it.
  - Shapes 110 by vocab.py against a bar of 152: 42 short at 1075 parts, near the 1100 cap. The cap is spent on
    plain area (base, water, walls). Plan the shape count with the part count. Use bigger plain parts (6 x 16
    plates, 1 x 8 tiles) to buy room for detail, and count shapes per module from the first look, not at the end.
