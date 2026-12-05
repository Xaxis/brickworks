# Brickify: the field, where we stand, and the plan

Read on **2026-10-15**, against `main` at `7a55e86`. The owner forwarded a
comment:

> "If you want to make something with widespread demand that doesn't either
> encroach on or risks redundancy to what already exists, you should make
> something that takes a preexisting 3D model (generic formats) and
> serializes it into a build schematic, minimally with greedy-meshed standard
> bricks but ideally with SNOT and unique curve/'illegal' techniques (it's a
> big rabbit hole, but it'd be worth it)"

Brickworks has this already: **Brickify**
([brickify.gd](../src/assembly/brickify.gd),
[the panel](../src/ui/brickify_dialog.gd)). This file surveys every tool and
paper that does the same, measures ours against a greedy brick stack and
the best free outside tool on 14 models, and ranks the units that would make
it the best 3D-to-brick converter there is.

**How it was made.**
- Three research passes on 2026-10-15: tools and products, research papers,
  and where builders ask for this. Each kept a short quote for every claim.
  The claims the plan rests on were then read again by hand: Studio's
  Sculpture help, NiemanSculpt's pages, BrickSolvr, ObjToSchematic's README,
  legolization's README, Lambrecht's paper, Berard's slides, and three Reddit
  threads. All matched.
- *Unverified* marks a claim seen only in a search summary or on a page that
  refused us. Reddit was read through the Arctic Shift archive [arctic].
  Rebrickable was not fetched at all.
- The measurements are [brickify_bench.gd](../src/dev/brickify_bench.gd) and
  [brickify_bench.py](../tools/bench/brickify_bench.py); "Repeat it" at the end
  gives the commands. Downloaded models were only ever read as data.
- [RESEARCH.md](RESEARCH.md) (2026-10-14) covers AI design and the CAD tools at
  large; [COMPETITIVE.md](COMPETITIVE.md) is the feature matrix. Neither is
  repeated here.

## In one page

**The field.** About forty tools turn a mesh into bricks. Most give a
voxel stack of standard bricks: Studio's Sculpture, Bricker, BrickSolvr and a
dozen small repositories. Three go further. NiemanSculpt (free for
non-commercial use; Windows and macOS) lays slopes, wedges and SNOT in six
directions, with connectivity only in its paid version. legolization (GPL,
Python, August 2026) bonds bricks by the papers' methods, checks a full force
balance and writes a booklet, but lays three slopes. Research is further
behind on parts: every learned system lays rectangular bricks one brick
tall, and the one automatic SNOT method leaves loose plates. **No other
tool or paper lays slopes, curves, inverted slopes, wedges, tiles and
sideways studs together and then checks the build as a design. Brickify
does; what it lacks is reliability, colour and economy, not parts.**

**The demand.** Real but particular. People without the craft ask, one at a
time, for their model as a set "including instructions and colored bricks".
Builders reject a stack of bricks ("Isn't this just a voxelise algorithm?")
and ask for plates, slopes and SNOT, a parts list and a price, and to build
from what they own. The comment the owner forwarded is that builder's view.

**Where we stand, measured** on 14 freely licensed models at 24 and 48
studs, against a greedy stack of standard bricks and legolization:
- **It loses models.** It laid nothing for 3 of 14 at 24 studs (a fox, a
  figure, an aircraft: thin legs and gear never reach its grid, the body
  floats, and the mend takes every part out). It kept the whole model in 13
  of 28 runs; legolization kept every one it finished.
- **What it keeps holds together, mostly.** Every build it laid is one piece
  and passes the check; Balance says 4 of the 24 would tip, and the panel
  says "buildable" without weighing.
- **Its surface is the smoothest we measured:** 99% of its tops are slopes,
  curves and tiles, a third the studs of a plain build. But it is no closer
  to the model than a greedy stack (silhouette IoU 0.950 against 0.948 at 48
  studs), and only 3° better in shading.
- **Colour is its weakest point:** 1.5 to 2.5 times the palette's floor,
  worse than its own plain mode and than legolization; a cow's black patches
  come out brown.
- **It uses 2.6 times the greedy stack's parts,** 38% of them 1x1s, with
  fewer seams bridged (42% against 55%).
- **It is fast:** 4 s at 24 studs and 32 s at 48, where legolization took
  12 minutes on average at 24 and ran out of time on 5 of 14.

**The plan**, ranked (section 4):
1. **Keep the whole model**: join or support what it now drops; never place
   nothing. *Done 2026-10-15, section 5: whole in 25 of 28 from 13.*
2. **Colour that reads right**: a hue-keeping match, faces voted by what is
   seen, only colours the part is made in. *2026-10-16, section 6: 1.28 times
   the floor at 48 studs from 1.54, every part with an element number. Unit
   2b, section 7: whole again, smooth in 28 of 28 and plain in 27, colour
   kept, the forty-stud bunny 0.82 times `main`'s time; a figure's hair
   top and smooth against plain at 48 not there yet.*
3. **Bond like a builder**: fewer, longer parts and staggered seams in the
   hidden core. *2026-10-16, section 8: the hidden core in 39% fewer parts,
   the builds 2.42 times the greedy stack's at 48 studs from 2.74, seams
   bridged 45% from 42%; three quarters of the parts show, so 1.6 times
   needs unit 4's surface.*
4. **Fit the surface by distance**, with the slope angles it lacks.
   *2026-10-17, section 9: each slope chosen by how near it lays the
   model, a quarter fewer of them, every one in a colour it is sold in;
   smooth 4.6% nearer the model than plain at 48 studs and turned 3.8%
   less, short of 20% and 30%: half of what is seen faces out, where only
   SNOT reaches.*
5. **SNOT that holds**: Lambrecht's turned cubes, tied to the core.
   *2026-10-17, section 10: steep sides laid on their sides on side studs,
   every build still whole and one piece in 8% more parts; where turned, a
   side turns from the model 10° less, but that is 30% of the steep faces,
   and over them all 4.1% less, short of 30%. 2026-10-21, its fourth round:
   the cubes cut again at every plate's phase and a thin cap held by the
   core, 42% of the steep faces turned on three models at 48 studs from
   27%, in 4% more parts, still short of 80%; nothing faces down yet. Its
   fifth round: a side two cubes deep where it leans out, 44%; from 60
   degrees and the bands between phases 58%, but those leave the model out
   and are not in. Its sixth round found why: the core beside a shell, cut
   off before the stitch could join it. Joined, and turned from 65 degrees,
   46% and 7.2% nearer the model than studs up, every run 98% or more in a
   part, in 8% more parts and m137's time. 2026-11-23, its seventh round:
   the named causes screened on every mesh, and none holds. A shell across
   depths, the bands, a shallower core, from 63 degrees and a looser cover
   turn up to 55% on the three but each breaks a joint, the mend, the probe
   or the other eleven models; the 80% needs 3DBenchy's walls (47905) and
   the 30% a side's lean laid nearer, not more cubes. 2026-11-26, its eighth
   round: Balance weighs side studs as top studs (a headlight brick's was
   misread, now right), and the core a stud deep still fails: the fox's
   piece hangs from one stud and the figure's hands float, both real. Its
   ninth round: a piece met side by side is tied back across the plane, a
   cube on a stud of core turned only where that core runs on, and the core
   a stud deep holds as the default: 44.8% of the fourteen's steep faces
   turned at 48 studs from 39.6%, 6.7% nearer than studs up from 5.6%, every
   one whole, none past its load, in at most 1.06 times the parts. Its tenth
   round counted why the rest stay stacked. The largest single cause is the
   whole model laid again studs up when the turned build leaves a region out
   (13.0%, on the Bell X-1 and the temple). Laying only that region again
   keeps the Bell X-1 at 95.8% in a part, under 97%, so it was not shipped.
   The cube rule's five tests leave 23.4% together.*
6. **Show it**: the homepage, /compare with the bench, and a first run with
   CC0 samples and a staged panel.
7. **Buy it, or build it from what you own**: booklet, wanted list, price,
   collection. *Done 2026-10-17, section 11: every Brickify build goes down
   with steps of its own, a course a step, its side panels built on the
   side, and every partial build stands on all 28 bench runs; Booklet,
   BrickLink and Rebrickable from the panel, a press each; laid from set
   10698's parts, the grey Stanford bunny draws 15.8% of its parts from it
   at 0.18 ΔE2000 where it shows (26.9% at 5.7 taking any colour). No price:
   BrickLink's price guide needs a seller's keys.*
8. **Model and sculpture modes**, to 128 studs, the second tier of
   techniques behind an option.
9. **Every file people have**: PLY, 3MF, VOX, FBX. *Done 2026-10-20,
   section 12: all four read from bytes in the desktop app and the
   browser, and an OBJ chosen with its picture coloured by it; the bench's
   PLY originals and Spot lay cell for cell as their converted copies; 26
   bad files refused, each saying why, in under a millisecond but one.*

What makes it clearly the best is a public bench on which it is the only
tool that lays every model whole, in one piece, standing, closer to the
model than a voxel stack, in colours within 1.3 times the palette's floor,
with a price and a booklet attached (section 4, "The target").

## 1. The field

### Tools that turn a mesh into bricks

**Parts** means real LEGO® parts a person can buy (LDraw or Studio files);
**voxels** means brick-shaped blocks for a picture. Every row was read
2026-10-15; *unverified* marks a claim seen only in a search summary.

| Tool | Price, platform, last release | Makes | Slopes, curves | SNOT | Stability, bond | Colour | Instructions, parts, price | Out |
|---|---|---|---|---|---|---|---|---|
| **BrickLink Studio, Sculpture** [st-sculpture] | Free; Windows and macOS | Parts: bricks, "1x1 only" or the bricks you pick, walls and base a set thickness [st-sculpture] | None mentioned | No | Suggests its Connectivity Check when it fails [st-sculpture]; ResemBrick measured its output 75.0% stable [resem] | From the OBJ's `.mtl` or by layer; "can use bricks in colors that are not available" [st-sculpture] | One step a layer; Studio's own instruction maker and BrickLink cart | `.io`, LDraw. In: OBJ, STL only [st-sculpture] |
| **NiemanSculpt** [nieman] [nieman-guide] | Free for non-commercial use, Pro paid; Windows, macOS, v2.4.3 Sept 2026 [nieman-dl] | Parts, "elements in 160+ shapes"; OBJ and STL in [nieman] [nieman-guide] | Styles "Standard slopes", "All slopes", "Wedge plates" [nieman-guide] | "100% collision-free SNOT generation in all six directions", SNOT bricks inside to hold them [nieman] [nieman-guide] | Pro only: connectivity "99.5% to 100%" studs up, "98.5% to 99.7%" with SNOT; no force check [nieman-guide] | Textures and material colours; Pro: only colours LEGO® parts are made in, and price limits per part [nieman] [nieman-guide] | — | LDraw |
| **Bricker** (Blender) [bricker] | $65, GPL, no public repository; Blender 2.93–5.0, v3.2.1 Jan 2026 [bricker] | Bricks and plates, plus studs, cylinders, cones or custom objects as "bricks" [bricker] | One brick at a time, by hand ("Change Brick Type") [bricker-docs] | No | Merge "Random" or "Greedy" ("fewest amount of bricks possible") [bricker-docs] | From UV textures; LEGO® colours need a second paid add-on [bricker] | Brick count and weight; no instructions or list [bricker-docs] | LDraw since 1.3 [bricker-docs] |
| **Mecalizer** (Blender) [mecalizer] | $35 on Mecabricks' shop; Blender 3.4 and later [mecalizer] | Parts, as presets: "bricks, plates, slopes, and angles", or any part you add [mecalizer] | Presets | — | — | Texture or vertex colour to Mecabricks' palette [mecalizer] | — | Blender scene |
| **legolization** (Python) [lz] | Free, GPL-3.0, PyPI 0.5.0 Aug 2026; one maintainer, 9 stars [lz] | Parts: bricks, plates, tiles [lz] | Three slopes (45° 2x1, 2x2; 33° 3x1), placed only where cells match exactly [lz] | `--snot`: sideways 1x1 tiles on brackets, free-standing wall columns only [lz] | Seven layout strategies from the papers (Luo, Kollsker, Bao, Lee, Min); a rigid-block force check as a linear program; repair [lz] | Nearest vertex colour, to the LDraw palette [lz] | Steps, a bill of materials, an HTML or PDF booklet (with LeoCAD) [lz] | `.ldr`, `.mpd`. In: OBJ, STL, PLY, VOX |
| **BrickSolvr** (web) [bricksolvr] | Free, in the browser, no upload [bricksolvr] | Bricks, from STL, OBJ, GLB or PLY [bricksolvr] | No | No | "nothing is left floating, and weak spots are reinforced" [bricksolvr] | A colour cap, or only colours you own [bricksolvr] | A layer-by-layer guide; a CSV of sizes, colours and counts [bricksolvr] | CSV |
| **drububu Legolizer** [drububu] | A paid service; the software "not available for download" [drububu] | Bricks and plates | — | — | — | 16 colours | Layer instructions, a parts list with cost [drububu] | OBJ, STL, LXF, IO, LDR and more |
| **LSculpt** [lsculpt] [lambrecht] | Free, about 2008, Windows | 1x1 plates turned to face out: "oriented in any of the principle Cartesian directions" [lambrecht] | No | Yes: the whole surface | "may be poorly connected" (the builder adds the core) [lambrecht] | No | No | LDraw |
| **Brick My World** (iOS) [bmw] | Free with in-app purchases; 2.3 stars from 12 ratings [bmw] | Bricks or plates from a phone scan or OBJ, USDZ, glTF [bmw] | ? | ? | ? | Recolour by hand | PDF, brick list, BrickOwl wishlist [bmw] | LDraw |
| **HPI Brickify / faBrickation** [fabrickation] (our feature's name, taken first) | Research, no licence | LEGO® bricks for the bulk, 3D-printed parts for the detail [fabrickation] | Printed | — | — | — | Building instructions and an OpenSCAD file [hpi] | STL, SCAD |
| **Blender voxel add-ons** (a free brick generator, Legolizer, LegoIT) [lego-gen] | Free or paid | Voxels for a render | No | No | No | Texture | No | Mesh |
| **AI stylisers** (Tripo "Stylize", Neural4D) [tripo-node] | Paid | A mesh styled as bricks, voxels or Minecraft blocks [tripo-node] | No | No | No | Texture | No | GLB |
| **Small open repositories** [img2lego] [brickalize] [brickr-qt] [cv2ldr] | Mostly no licence, 0–48 stars | Bricks (img2lego claims slopes, wedges, curved slopes) | Rarely | No | Connectivity at most | Some | Some write a BrickLink wanted list | LDraw or images |
| **Brickworks Brickify** ([brickify.gd](../src/assembly/brickify.gd)) | Free, browser and desktop | Parts on the plate grid: bricks inside, plates at the surface | Straight, curved and inverted slopes, wedges, corner rounds, tiles | In four directions: steep sides laid as plates, slopes and tiles on their sides, every one held by a side stud (87087, 11211, 30414) and checked; 46% of the steep faces of Bob, the Stanford bunny and 3DBenchy at 48 studs, from 65 degrees, each 98% or more of it in a part (section 10's sixth round); none facing down | Checked as a design is (overlaps, support, one piece; not weighed), then mended: what fails is taken out | Oklab match to 41 current solid colours | The booklet; a BrickLink wanted list and Rebrickable CSV of any model | LDraw, `.io`, glTF, OBJ, STL. In: OBJ, STL, glTF, GLB, PLY, 3MF, VOX, FBX |

Not found anywhere: a mesh converter inside Mecabricks, LeoCAD, LDCad or
Bricksmith; the LEGO Group's own is a photo mosaic of 1x1 plates [mosaic40179].

### ObjToSchematic, the Minecraft tool whose flow is admired

ObjToSchematic (BSD-3-Clause, 527 stars) turns an OBJ into Minecraft blocks
[o2s]. Its 1.0 code "will no longer receive any updates or bug fixes"; 2.0 is a
web app that converts "on your machine" [o2s] [o2s2]. What is worth copying is
the flow: five steps in order, each with its own button, so a later step runs
again without the earlier ones [o2s]:

1. **Import**: the file and its rotation.
2. **Materials**: each material Solid or Textured, its filtering and wrap.
3. **Voxelise**: the axis the size is set along, the size, multisampling, how
   overlapping voxels share colour; ambient occlusion as a "purely visual"
   preview.
4. **Assign**: the block palette, dithering (off, ordered, random), colour
   accuracy, "smart averaging" (colour from visible faces only), lighting.
5. **Export**: four game formats and OBJ.

### Research

| Work | Input to output | Parts | Slopes | SNOT | Colour | Stability | Measured, and result | Code |
|---|---|---|---|---|---|---|---|---|
| Gower et al. 1998 [gower] | Voxels to bricks, one height | Bricks | No | No | No | Penalties: bricks not crossing the joints below | Penalty only | — |
| Testuz, Schwartzburg, Pauly 2013 [testuz] | Mesh to 1x1s, merged | Bricks | No | No | Nearest texture point, then LEGO® colour | A brick joining two parts of the graph is a "weak articulation point", split and merged again | One piece; weak points; 2–27 s; a 1,315-brick bust built | GPL ([brickr][brickr-qt]) |
| **Legolization**, Luo et al. 2015 [luo] [luo-slides] | Voxels to bricks | 11 bricks, 1x1 to 2x8 | No | No | Colour constraints | Force balance per brick; refine around the weakest brick by splitting and merging its neighbours | 1,642 bricks in 19 s, built in 8 h; 8,277 in 22 min [luo-slides]. Built, 76.5% stable by ResemBrick's solver [resem] | None public |
| Kollsker, Malaguti, Stidsen 2021 [kollsker] | Voxels to bricks | Bricks (plates in the thesis) | No | No | — | Integer programming with a static-equilibrium QP | Up to 77,000 brick positions; part-funded by the LEGO Group [kollsker] | Data only |
| Zhou, Chen, Xu 2019, "Vivid LEGO® Architectural Sculptures" [zhou] | Mesh to bricks | 11 bricks, 13 slopes, 5 round | **Yes**, four yaw turns | No: "Bricks aligned in multiple orientations… are not supported" [zhou] | — | Re-layout, then plate support layers | Qualitative; four built | — |
| Ljubič, Bohak 2025 [ljubic] | Car meshes to bricks | Bricks, plates, slopes, tiles | On top surfaces only | No | — | — | Time only, 8–31 s [ljubic] | — |
| **Lambrecht** 2006 [lambrecht] | Mesh to oriented 1x1 plates | 1x1 plates | No | **Yes**: cubes of 20 plates each turned to the surface | No | None | The full bunny (69,451 triangles) in under 0.5 s [lambrecht] | A free program ([LSculpt][lsculpt]) |
| Image2Lego 2021 [image2lego] | Image to voxels to bricks | Bricks | No | No | Nearest RGB, k-means | Not measured; hollow faces "collapsed" when built [image2lego] | IoU 0.700 at 16³ | — |
| StableLego 2024 [stablelego] | A layout to its stability | 1xN, 2xN bricks | No | No | No | Force balance (Gurobi) | 99.56% right on 225 built [stablelego] | MIT |
| BrickGPT 2025 [bgpt] | Text to bricks, 20³ | 8 bricks | No | No | Optional | StableLego, roll back | 98.8% stable [bgpt] | MIT |
| LegoACE 2025 [legoace] | Text or normals to LDraw | 28 parts incl. slopes, curves, 87087 | Yes | Yes, learned | — | None | CLIP | MIT |
| STABLE 2026 [stable] | Point cloud to bricks | 8 bricks | No | No | No | Rewards + StableLego | IoU 0.907 [stable] | MIT |
| **BrickAnything** 2026 [banything] | Mesh or points to bricks | 8 bricks | No | No | No | StableLego, roll back to the parent | Stable set: IoU 0.788, Chamfer 0.128, 100% stable; hard set 0.586, 0.130, 83.4% [banything] | MIT |
| **ResemBrick** 2026 [resem] | Photos to mesh to bricks | Rectangles | No | No | CIELAB palette | Gurobi + a learned surrogate | 198 objects at R=24: MS-SSIM 0.955, LPIPS 0.075, 100% stable; **Studio 0.733, 0.204, 75.0%** [resem] | None |
| LEGO®-Maker 2025 [legomaker] | Image to LDraw | "&gt;100 unique brick types" | ? | ? | Yes | Collision rollback | User study | None found |

**What the field has not done** (each a gap Brickworks can lead in):
- **SNOT that holds.** The one automatic studs-out method lays loose 1x1
  plates and leaves the core to the builder [lambrecht]. "There is no fully
  automated solution available for generating studs-out sculptures" [bbh].
  No stability solver models side studs: StableLego "only considers cubic
  blocks" [stablelego].
- **Every surface part at once.** Zhou fits slopes and rounds with yaw turns
  only [zhou]; Ljubič slopes the top only [ljubic]; no paper fits inverted
  slopes or wedges. Brickify already lays all of these.
- **Plate-height rows.** Every learned system works in one-brick-tall cells
  [bgpt] [stable] [banything] [resem].
- **Scale.** Learned methods stop at 20³ or R=24; the classical ones reach
  17,755 bricks [luo-slides].
- **A measure that sees a slope.** Voxel IoU cannot reward one; nobody scores
  the surface against the parts' real geometry.
- **Built for real.** Few builds, and no study of how long a brickified model
  takes to build or how often a builder errs.

### Where the demand shows

Reddit was read through the Arctic Shift archive [arctic] (reddit.com refuses
automated readers); the links go to reddit.com. Rebrickable was not fetched
(the owner allows it once a day). Counts are lower bounds.

- **People without the craft ask for it, one at a time.** Eight r/lego
  requests in 2024–25 to turn a 3D model, a scan or a house into a build,
  0–2 upvotes each: "including instructions and colored bricks" [r-house];
  "I just need the list of parts… so that I can calculate how much the total
  thing will cost me", for a 9,648-part brick-stack figure [r-parts].
- **Builders reject filler.** On the launch of HPI's Brickify web app
  (r/DigitalLego, Jan 2026), the top comment (+20) asks where the thinking is
  in a model built of bricks alone; the next (+5): "a neat idea with really
  no audience" [r-brickify]. On BrickFormer (r/lego, 85 upvotes): "does only
  'fill' with bricks or uses smart techniques" (+6) and "Isn't this just a
  voxelise algorithm?" [r-brickformer]. On Hacker News: "Using bricks other
  than 2x2 and 2x4 blocks creatively… is really important" [hn-legogpt-c].
- **They name what is missing.** Plates: "I can only use bricks, not plates,
  so all the vertical detail is lost" [r-plates]. Studio's Sculpture "won't
  use plates, tiles, curves, slopes, hinges, just basic bricks" [r-legofy].
  Size: "maybe I don't want to build a duck that is 100 bricks tall"
  [r-brickformer]. Seams: a September 2026 converter's author cut badly
  aligned seams "from 38% to 3%" [r-seams].
- **Research and "build from what you own" draw far more than converters.**
  BrickGPT's launch on Hacker News: 596 points [hn-legogpt]; Image2Lego 98
  [hn-image2lego]; Brickit, which reads your pile, 646 and 659 [hn-brickit1]
  [hn-brickit2]. Brick converters posted there drew 1–5 points [hn-conv].
  Under an AI generator's launch in October 2026: "It would be useful to be
  able to create designs using only parts which are on hand" [hn-onhand].
- **People pay.** Bricker sells at $65 with "1000+" sales [bricker-ratings];
  sculpture kits sell for $90–$1,600 [bricker-builds]. The LEGO Group's own
  model builders use internal "LEGOizer software" [vice-legoizer].
- **The legality question is the biggest of all.** r/lego's "is this
  illegal?" posts reach 824 to 4,076 upvotes [r-illegal] [r-illegal2], far
  above any converter post.

**What follows.** The market is not "a converter": BrickSolvr, Studio and a
dozen repositories give away bricks-only stacks, and builders call them
ugly. It is a converter whose output an experienced builder would not be
ashamed of, that holds together, that comes with a booklet and a price, and
that can be built from what you own. That is a narrow target. Brickworks has more of
its pieces than any other tool (the parts, a check, a booklet, wanted lists,
a collection); section 3 measures what is missing.

## 2. What "illegal" means, and what Brickify should do with it

**The meaning.** The LEGO Group has internal design rules for how parts
may connect, "for stability and to avoid unnecessary stress" [lego-illegal].
The source builders cite is a 2006 talk by Jamie Berard, a designer at the
LEGO Group, *Stressing the Elements* [berard]. Its tests:

- whether a part is under stress that could damage it over time;
- whether a child can still take the parts apart;
- "Can it be built and played with by a 7 year old?";
- "Can one brick replace the need for 5?", which "Reduces Tolerance
  Accumulation";
- "Support Everything!" [berard].

Berard now says the word "was never meant to be official" [bn-illegal]. In
LEGO® Ideas challenges "all building techniques are allowed" unless that
challenge says otherwise [lego-illegal]. So "illegal" means *out of the
system*: it may hold on a shelf, but it depends on a part flexing, on a
tolerance, or on friction.

**Three tiers for a converter.**

| Tier | Techniques | Why |
|---|---|---|
| **Use by default** | Plates and bricks with staggered seams; slopes, curved and inverted slopes, wedge plates, tiles; SNOT on the 5-plates-to-2-studs rule with brackets, bricks with studs on the side (87087, 11211, 4733, 32952) and the headlight brick [ba-snot] [ward]; jumper and headlight offsets; click hinges on a click, "in multiples of 22.5 degrees" [berard]; walls angled on Pythagorean triples (set 10297) [bn-math]; turntables; bars, clips and hands as designed; one stud in a Technic hole, as decoration [berard] | Each snaps into place, stays in the system, and appears in official sets |
| **Behind an option**, each use named in the check | A tile between studs (not illegal: "a tiny bit thinner than a plate" [bn-illegal]); a plate wedged between studs, legal in old sets and illegal now (Berard's frigate: "1x2 plates wedged between two studs" [berard]); friction hinges carrying load; a side stud in a Technic hole ("technically legal… not recommended" [berard]); parts held only by gravity | They hold for display, but depend on tolerance or friction, cannot be checked by snapping, and change from part to part |
| **Never** | A plate forced into a tile's, slope's or open brick's underside; a pin half seated or pushed into a round brick; more than one stud in Technic holes; a cone on an underside pin; a sideways brick sitting directly on a stud (the logo adds 0.14 mm); interlocked headlight bricks; a click hinge between clicks; bent rigid parts; glue, cutting or paint [berard] [bn-illegal] [stonewars-t] | They deform or break parts, or cannot be taken apart |

**For Brickify.**
- Everything Brickify lays is meant to be first tier: plates, bricks,
  slopes, tiles and studs-sideways bricks on the grid. Its check refuses an
  overlap on a 2 LDU lattice, which catches a part forced into another by
  more than that, but not a 0.14 mm interference such as a sideways brick on
  a stud's logo.
- The SNOT the comment asks for is legal, and is what official sets do. The
  "unique curve and illegal techniques" a sculptor would add are mostly the
  second tier. They belong in a *sculpture* mode, off by default, each use
  named, because Brickify's promise is that what it lays can be built and
  will hold.
- Builders want the check itself. A 23,000-piece model drew 1,001 upvotes
  after its builder found that BrickLink's Studio "didn't flag the illegal
  technique" [r-illegal]. A check that names a tier-two or
  tier-three connection, in any model and not only a brickified one, is
  something no CAD offers.

## 3. Our standing, measured

### The models

Fourteen models, chosen to span what people bring: scans, sculpts, low-poly
game models, textured vehicles, a figure, a print-test boat and a whole
scene. Each was downloaded from its primary source on 2026-10-15 and kept
outside the repository; `LICENCE.json` beside each records its source, its
licence word for word, and its file. Pictures in this file are of the
CC0 and CC-BY models only.

| Model | What it tests | Source | Licence | Triangles, format |
|---|---|---|---|---|
| Stanford bunny [m-stanford] | the classic scan; PLY | Stanford 3D Scanning Repository | Research use; no commercial use without permission. Not pictured, not committed | 69,451, PLY |
| Armadillo [m-stanford] | a dense scan, thin limbs | the same | the same | 345,944, PLY |
| Utah teapot [m-teapot] | thin handle and spout | Newell, 1975, as hosted in common-3d-test-models | No licence documented. Not pictured | 6,320, OBJ |
| Spot [m-crane] | texture colours on an animal | Keenan Crane | CC0 | 5,856, OBJ and PNG, no `.mtl` |
| Bob [m-crane] | a textured blob | Keenan Crane | CC0 | 10,688, OBJ, MTL, PNG |
| Fox [m-fox] | a low-poly animal on thin legs | PixelMannen; rig by tomkranis; glTF by AsoboStudio and scurest | CC0 model, CC-BY 4.0 rig | 576, GLB |
| Milk truck [m-truck] | a textured vehicle | Cesium | CC-BY 4.0 | 3,624, GLB |
| Toy car [m-toycar] | a detailed vehicle (its display cloth left out) | Guido Odendahl, Eric Chadwick | CC0 | 108,936, GLB |
| Avocado [m-avocado] | a textured organic shape | Microsoft, via Khronos | CC0 | 682, GLB |
| Figure [m-kenney] | a game character | Kenney, Mini Characters | CC0 | 876, OBJ, MTL, PNG |
| Hayes bust [m-hayes] | a scanned sculpture | Smithsonian, NPG.76.27 | CC0 | 150,000, GLB |
| Bell X-1 [m-x1] | thin wings, landing gear | Smithsonian, NASM A19510007000 | CC0 | 99,586, OBJ, MTL, JPG |
| 3DBenchy [m-benchy] | the 3D-printing test boat | Creative Tools | CC0 | 225,706, STL |
| Greek tholos [m-tholos] | a whole scene: temple, ground, trees | nicolioos, via Objaverse and Sketchfab | CC-BY 4.0 | 38,122, GLB |

Brickify reads OBJ, STL, glTF and GLB. The two PLY scans were written as OBJ
for it, Spot was given a three-line `.mtl` naming its picture, and the toy
car's display cloth was left out; [brickify_bench.py](../tools/bench/brickify_bench.py)
`prepare` does all three.

### How it was measured

Each model was laid at two sizes, 24 and 48 studs along its longest side
(about 19 and 38 cm), four ways:

- **smooth**: Brickify as the panel lays it by default (Surface smooth,
  the model's own colours, not hollow), checked and mended.
- **plain**: Brickify with Surface set to plain bricks and plates.
- **greedy**: the baseline the comment asks for at the least: the same
  measured model cut into whole-brick cells (a stud across, a brick tall),
  each course covered by the largest of the 11 standard bricks (1x1 to 2x8)
  of one colour that fits, studs up, the long way turned on alternate
  courses. It shares Brickify's measuring and colours, so what differs is the
  layout alone. Nothing mended.
- **outside**: legolization 0.5.0 [lz], at 24 studs only, at the same scale
  (its `--pitch` set to Brickify's), with every finishing pass it has on:
  `--slopes --tiles --snot --mesh-colour-mode sampled
  --largest-component-only`, one seed, and a step a layer
  (`--steps layer --no-subassemblies`: its default smart steps more than
  doubled its time on the avocado, 1,151 s against 501 s, for the same 917
  parts; the avocado and the fox kept their first, default runs). Each run
  had 30 minutes. Its build is moved onto the model by its box and nudged
  (translation only) toward the surface, which can only help it. At 48
  studs it was not run: at 24 it took 12 minutes on average.

The measures ([brickify_bench.py](../tools/bench/brickify_bench.py)):

- **Likeness.** Model and build are ray cast from 14 directions (6 faces, 8
  corners), orthographic, 320 x 320. *Silhouette IoU* is the mean over the
  views. The hit points are each one's visible surface: *Chamfer* is the mean
  of the two mean nearest-point distances, *Hausdorff95* the larger of the two
  95th percentiles, *F@0.5* the F-score of points within half a stud of the
  other surface. Distances in studs, and the build's real part geometry is
  used, studs and all.
- **Parts.** Count, distinct part-and-colour lots, the share that are shaped
  (slopes, curves, wedges, tiles), the share of the plan whose top part is
  shaped, studs left showing, the share of 1x1s, and parts in a colour no element
  of theirs comes in (by Rebrickable's element list, `elements.json`).
- **Validity and stability.** Our check as `check_design` runs it (overlaps,
  floating, pieces), weighed by Balance (bridge stud joints past their
  working load, tipping margin). *Seams bridged*: of the pairs of parts side
  by side in a course, the share a third part joins from above or below.
  *Weak points*: parts whose removal splits the model (Testuz's weak
  articulation points [testuz]).
- **Colour.** For the 10 models with colours of their own: each visible point
  of the model against the nearest visible point of the build, mean
  CIEDE2000, and the *floor*: the model's colour against the nearest colour
  in the palette, which no layout can beat.
- **Time.** Measure, lay and check (legolization: its whole run, for the
  runs that finished), on a box shared with other jobs (load 20 to 60 on
  24 threads), so read as an upper bound.

### What it found

**Did it lay the model, and all of it?**

Of the models, at each size: laid at all; whole (95% of the model's visible surface within a stud of the build's); in one piece with the check passing; that, and standing by Balance with no stud joint past its working load; parts the mend took out (mean).

| Studs | Arm | Laid | Whole | One piece, check passes | And stands, no joint past its load | Mended (mean) | Seconds (mean) | Seconds (most) |
|---|---|---|---|---|---|---|---|---|
| 24 | smooth | 11/14 | 4/14 | 11/14 | 8/14 | 53 | 4.0 | 8 |
| 24 | plain | 11/14 | 7/14 | 11/14 | 6/14 | 32 | 2.3 | 6 |
| 24 | greedy | 14/14 | 9/14 | 0/14 | 0/14 | 0 | 0.0 | 0 |
| 24 | outside | 9/14 | 9/14 | 7/14 | 5/14 | 0 | 706.0 | 1536 |
| 48 | smooth | 13/14 | 9/14 | 13/14 | 11/14 | 160 | 32.1 | 159 |
| 48 | plain | 13/14 | 9/14 | 13/14 | 11/14 | 136 | 23.1 | 127 |
| 48 | greedy | 14/14 | 10/14 | 0/14 | 0/14 | 0 | 0.1 | 0 |

**The layout, where all three of ours kept the model whole.**

At 24 studs, 4 models: avocado, bob, milk-truck, spot.
At 48 studs, 9 models: armadillo, avocado, benchy, bob, milk-truck, smithsonian-1, spot, stanford-bunny, utah-teapot.

| Studs | Arm | Parts | Lots | Shaped parts | Tops shaped | Bare studs | IoU | Chamfer (studs) | Lost95 (studs) | Added95 (studs) | F@0.5 stud | Normal error (°) | ΔE2000 (coloured) | Seams bridged | Weak points | 1x1 share | Not a real element |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 24 | smooth | 878 | 110 | 21% | 99% | 38 | 0.916 | 0.23 | 0.60 | 0.52 | 0.950 | 35.5 | 17.4 | 37% | 23.7% | 41% | 1.9% |
| 24 | plain | 722 | 74 | 0% | 0% | 210 | 0.911 | 0.24 | 0.50 | 0.50 | 0.958 | 35.7 | 16.3 | 39% | 23.6% | 39% | 0.2% |
| 24 | greedy | 312 | 45 | 0% | 0% | 219 | 0.905 | 0.26 | 0.45 | 0.63 | 0.902 | 36.6 | 19.3 | 56% | 20.9% | 22% | 0.6% |
| 24 | palette floor |  |  |  |  |  |  |  |  |  |  |  | 7.0 |  |  |  |  |
| 48 | smooth | 4,330 | 149 | 24% | 99% | 338 | 0.950 | 0.23 | 0.46 | 0.56 | 0.943 | 37.8 | 10.1 | 42% | 23.5% | 38% | 1.7% |
| 48 | plain | 3,452 | 87 | 0% | 0% | 1,016 | 0.953 | 0.21 | 0.38 | 0.48 | 0.973 | 38.9 | 8.8 | 49% | 26.7% | 39% | 0.2% |
| 48 | greedy | 1,664 | 49 | 0% | 0% | 1,019 | 0.948 | 0.23 | 0.40 | 0.62 | 0.932 | 41.0 | 9.3 | 55% | 16.2% | 16% | 0.6% |
| 48 | palette floor |  |  |  |  |  |  |  |  |  |  |  | 6.8 |  |  |  |  |

**Against the outside tool, on the models it laid.**

At 24 studs, 7 models both Brickify and it laid: avocado, benchy, bob, spot, stanford-bunny, toy-car, utah-teapot.

| Studs | Arm | Parts | Lots | Shaped parts | Tops shaped | Bare studs | IoU | Chamfer (studs) | Lost95 (studs) | Added95 (studs) | F@0.5 stud | Normal error (°) | ΔE2000 (coloured) | Seams bridged | Weak points | 1x1 share | Not a real element |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 24 | smooth | 750 | 70 | 27% | 98% | 37 | 0.871 | 0.35 | 1.48 | 0.85 | 0.884 | 42.0 | 16.9 | 41% | 29.6% | 44% | 1.5% |
| 24 | plain | 580 | 43 | 0% | 0% | 222 | 0.896 | 0.27 | 0.78 | 0.79 | 0.917 | 43.2 | 15.4 | 46% | 33.3% | 44% | 0.1% |
| 24 | greedy | 272 | 27 | 0% | 0% | 235 | 0.893 | 0.28 | 0.68 | 0.88 | 0.898 | 43.7 | 15.6 | 53% | 26.7% | 24% | 0.2% |
| 24 | outside | 1,108 | 61 | 19% | 31% | 335 | 0.806 | 0.48 | 0.70 | 1.14 | 0.518 | 39.1 | 13.3 | 42% | 23.2% | 41% | 7.9% |
| 24 | palette floor |  |  |  |  |  |  |  |  |  |  |  | 6.5 |  |  |  |  |

**What the numbers say.**
1. **It drops what it cannot hold, and sometimes all of it.** Brickify
   laid nothing for the fox, the figure and the Bell X-1 at 24 studs, and 2
   parts for the fox at 48. It kept the whole model (95% of the model's
   surface within a stud of the build) for 4 of 14 at 24 studs and 9 of 14
   at 48. The Hayes bust kept 37% of itself at 24 studs (plain kept 75%),
   the toy car 73%, the tholos 67% at 48 (its temple and trees went), and
   the teapot lost its spout and handle at both sizes, which Brickify's own
   coverage figure (98%) hides. legolization kept every model it finished,
   the fox's legs included; the greedy stack kept 9 and 10, but every one of
   its 28 builds has parts floating.
2. **What it keeps is one piece, but does not always stand.** All 24 builds
   it laid pass the check in one piece. Weighed by Balance, 3 of the 11 at
   24 studs (the armadillo, the avocado, the milk truck) and 1 of the 13 at
   48 (the avocado) would tip, and the milk truck has two stud joints past
   their working load at both sizes. The panel's status line says
   "buildable in one piece" for all of them: it checks but does not weigh,
   and it does not say what it left out. For the fox it would say "0 parts
   in 0 colours — no bricks", and not why
   ([brickify_dialog.gd](../src/ui/brickify_dialog.gd)).
3. **The surface is what it promises, and shading shows a little of it.**
   99% of the top of every model it kept is a slope, curve or tile,
   against none for plain and greedy, and the studs left showing fall from
   about 1,016 to 338 at 48 studs (from 210 to 38 at 24). The surface's
   normal error, what shading shows, is 37.8° against plain's 38.9° and the
   greedy stack's 41.0° at 48 studs: better, by little.
4. **But it is no closer to the model.** Where all three of ours kept the
   model, they are within 0.005 of each other in silhouette IoU (0.950,
   0.953 and 0.948 at 48 studs) and 0.02 studs in Chamfer (0.23, 0.21,
   0.23). The slopes are chosen per stud by a flat-or-curved flag, and the
   side faces are one-stud staircases in every arm.
5. **Colour is 1.5 to 2.5 times the floor, and smooth is worse than
   plain.** CIEDE2000 averages 10.1 for smooth at 48 studs, 8.8 for plain
   and 9.3 for greedy, against a floor of 6.8 (the model's colours matched
   to the nearest in the palette); at 24 studs, 17.4, 16.3 and 19.3 against
   7.0. Spot's black patches came out Reddish Brown and the figure's black
   hair dark blue: in Oklab a 25% grey is nearer Reddish Brown (8.3) than
   Black (9.8). 1.7% of smooth's parts are in a colour no element of that
   part comes in; and the commonest plate is laid as 3023, which LDraw moved
   to 3023b, so it has no element number in a parts list.
6. **It uses many small parts.** At 48 studs smooth used 2.6 times the
   greedy stack's parts (4,330 against 1,664), 38% of them 1x1s against
   16%. Of the pairs of parts side by side, 42% are bridged by a third part,
   against 55% for greedy, and 23.5% of parts are weak points whose loss
   splits the model, against 16.2%.
7. **It is slow on big scenes.** 32 s on average at 48 studs, 159 s for the
   tholos, on a box shared with other jobs; plain 23 s; the greedy stack
   under a second.
8. **The outside tool, legolization, against Brickify at 24 studs.** It
   finished 9 of 14 within 30 minutes each (125 s to 26 minutes; the
   figure, the milk truck, the armadillo, the bust and the tholos ran out of
   time), and 7 of its 9 are one piece. On the 7 models both laid:
   - **Ours is nearer the model's shape**: IoU 0.871 against 0.806, Chamfer
     0.35 against 0.48 studs. Its builds come out fat, half a stud and more
     past the model on every side (added95 1.14 studs against our 0.85).
   - **It loses less of the model**: lost95 0.70 studs against our 1.48;
     it laid the fox and the toy car's roof, where we laid nothing and an
     open shell.
   - **Its colour is better**: CIEDE2000 13.3 against our 16.9, and Spot's
     patches are black. But 7.9% of its parts are in a colour the part is
     not made in, against our 1.5%.
   - **Its shading is a little better**: normal error 39.1° against 42.0°,
     from SNOT tiles on flat walls; but 31% of its top is shaped against
     our 98%, and its slope pass laid between 0 and 53 slopes a model.
   - **It uses more parts**, 1,108 against 750 (its builds are fatter and
     hollow), and bonds them about as we do: 42% of neighbours bridged
     against our 41%, fewer weak points (23% against 30%), as many 1x1s
     (41% against 44%).
   - **It is two orders slower**: 706 s on average, against 4 s.

### Side by side

Each row is one model from the same corner, lit the same: the model, then
Brickify smooth, Brickify plain, the greedy stack and legolization, each
labelled with its part count. Drawn by `brickify_bench.py pictures` from the
parts' own geometry, studs and all.

**Where it works.** Spot, at 24 studs. Brickify's top is slopes and tiles
where the others show studs; its black patches are Reddish Brown (unit 2).

![Spot at 24 studs: the model, Brickify smooth, Brickify plain, the greedy stack and legolization](brickify/spot-24.jpg)

Bob, at 24 studs.

![Bob at 24 studs, five ways](brickify/bob-24.jpg)

3DBenchy, at 24 studs.

![3DBenchy at 24 studs, five ways](brickify/benchy-24.jpg)

The avocado, at 24 studs.

![The avocado at 24 studs, five ways](brickify/avocado-24.jpg)

**Where it loses the model.** The fox, at 24 studs (model CC0 by
PixelMannen; rig CC-BY 4.0 by tomkranis): Brickify lays nothing (its legs
are thinner than a stud, the body floats, and the mend takes it all out);
the greedy stack keeps the body, floating; legolization keeps the legs.

![The fox at 24 studs: Brickify smooth and plain empty, the greedy stack and legolization](brickify/fox-24.jpg)

The Hayes bust, at 24 studs: smooth kept 37% of it, plain 75%; legolization
ran out of time (30 minutes).

![The Hayes bust at 24 studs, five ways](brickify/smithsonian-1-24.jpg)

The toy car, at 24 studs: its body is an open shell; legolization closes
the roof, ours leave it open.

![The toy car at 24 studs, five ways](brickify/toy-car-24.jpg)

The Greek tholos, at 48 studs ("Greek Tholos" by nicolioos, CC-BY 4.0,
drawn here in bricks): the temple on its thin columns and the trees are
gone from both of Brickify's builds; the greedy stack keeps them, floating.

![The Greek tholos at 48 studs, four ways](brickify/objaverse-48.jpg)

## 4. The plan

Nine units, ranked by how much each moves the measures above toward the
target below, with what builders ask for as the tie-breaker. Each is one
agent's bounded task; each ends with the bench run again
(`brickify_bench.py`, the same 14 models) and its numbers put beside today's.
Units 1 to 3 come first because the others are worth little while Brickify
drops a fox's body or paints a cow brown.

### The target: clearly the best, by measure

On the 14-model bench at 24 and 48 studs, against the greedy stack and every
outside tool that can be run:

| Measure | Today (smooth) | Target |
|---|---|---|
| Laid at all | 24 of 28 | 28 of 28 |
| Whole (95% of the model's surface within a stud of the build) | 13 of 28 | 28 of 28 |
| One piece, our check passes | 24 of 28 | 28 of 28 |
| And standing, no stud joint past its load (Balance) | 19 of 28 | 28 of 28, and passing an independent force check (StableLego's, or legolization's `analyze`) |
| Likeness, where all arms keep the model | IoU equal to the greedy stack's | Silhouette IoU and normal error better than every other arm on every model |
| Colour (ΔE2000 against the palette's floor) | 1.5 times at 48 studs, 2.5 at 24; legolization better | at most 1.3 times, and better than every other arm |
| Parts, against the greedy stack | 2.6 times as many, 38% of them 1x1 | at most 1.6 times, at most 20% 1x1 |
| Side-by-side seams bridged | 42% | at least 60% |
| Parts in a colour that exists | 98.3% | 100%, each with its element number |
| Time at 48 studs (desktop) | 32 s mean, 159 s most | 15 s mean, 60 s most |
| What it hands over | The model; any booklet or list by hand | Booklet, wanted list with a price, and what you already own subtracted, in one press |

Then say so: the bench, its models' licences and the numbers go on
/compare, so anyone can run it against us.

### 1. Keep the whole model

**Why.** The worst result of the bench. A fox, a figure and an aircraft came
out with nothing at 24 studs, and the fox as 2 parts at 48; the bust kept
37% of itself at 24 and the toy car 73%; the teapot lost its spout and
handle at both sizes, which Brickify's coverage figure (98%) hides. Whole,
it was 13 of 28. legolization kept every model it finished, the fox's legs
included, because it fills every cell the surface touches; the greedy stack
kept them too, floating. The cause, read from the runs: legs and stands
thinner than a stud never reach the grid (the fox's grid starts 9 plates
up, the figure's 12), so the largest piece kept is a body in the air; the check then finds every part floating and `mend` takes
them all out. `mend` removes what does not hold; it never joins it.

**What.** (a) Measure thin parts conservatively: a stud column is in where
any of its nine sub-columns is, and a part thinner than a plate is
thickened to one, so nothing of the mesh vanishes. (b) Join, don't drop: a
piece apart is tied to the body by the smallest legal joint that reaches
(a plate across, a bracket, a column of 1x1 rounds as a leg), and only
dropped if none does, and then named. (c) A model that would float or
tip (Balance found 4 of the 24 it laid would tip), or stands on less than a
few studs, gets what a set gives it: a stand, on by default and said; and
the status line weighs before it says "buildable". (d) Never place
nothing: say what could not be held and why.

**Measure.** Laid 28 of 28; whole 28 of 28 (lost95 at most a stud); one
piece and standing, by Balance, on all 28, the status line saying so and
naming any stand added; the teapot's spout and handle and the fox's legs
present (a probe each, with CC0 fixtures for the fox and the figure).

**Touches.** `brickify.gd` (voxelise, `_one_piece`, `mend`), `shapes.gd`
(stitch), `brickify_probe.gd`.

### 2. Colour that reads right

**Why.** ΔE2000 is 1.5 times the palette's floor at 48 studs and 2.5 times at
24, smooth is worse than plain (10.1 against 8.8 at 48), and legolization,
matching by the nearest vertex's colour, beats us (13.3 against 16.9 on the
seven both laid). Two causes, both reproduced: Oklab's straight-line
distance sends a dark neutral to a coloured neighbour (a 25%
grey is 8.3 from Reddish Brown and 9.8 from Black; CIEDE2000 picks Black),
so Spot's black patches came out brown and the figure's black hair blue;
and the smooth surface's slopes and tiles show colours sampled for the
cell, not the face they show, which is why smooth scores worse than plain.
Separately, 1.7% of smooth's parts are in a colour no element comes in,
and Shapes lays retired numbers (3023, which LDraw moved to 3023b), so
`PartLibrary.element_for` finds no element number for the commonest plate
and the parts list goes without one.

**What.** Match with a hue-keeping distance (CIEDE2000, or Oklab with
chroma weighted up for near-neutrals); vote each cell's colour by the
visible faces only (ObjToSchematic's "smart averaging" [o2s]); give a
surface part the colour of the surface it shows; choose among the colours
the part is actually made in (Rebrickable's elements), else the nearest it
is; resolve a moved number before looking up its element; offer ordered
dithering on flat panels.

**Measure.** ΔE2000 at most 1.3 times the floor at 48 studs; smooth no worse
than plain; no neutral source turned chromatic on Spot or the figure;
parts in a colour that exists 100%, each with an element number.

### 3. Bond like a builder

**Why.** Where all three of ours kept the model, smooth used 4,330 parts at
48 studs to the greedy stack's 1,664; 38% were 1x1s (greedy 16%); 42% of the
pairs side by side were bridged by a third part (greedy 55%); and 23% of
parts were weak points whose loss splits the model (greedy 16%). Builders
say "we usually don't want to stack 1x1 bricks" [r-brickformer] and judge
a converter by its seams [r-seams]. Legolization's refinement, splitting and
merging around the weakest brick, is the published method [luo-slides];
Kollsker's lookahead and staggering reward [kollsker] and legolization's
seven strategies [lz] are the open ones.

**What.** After Shapes lays the surface, refine the hidden core: merge runs
into the longest brick of one colour (the core is one colour already),
offset each course's seams from the one below, split and merge again
around each weak point, keep 1x1s to where the surface needs them, and keep
every change only if the check still passes.

**Measure.** Parts at most 1.6 times the greedy stack's; 1x1 share at most
20%; seams bridged at least 60%; weak points no more than greedy's;
Balance's bridge joints past their load still 0; likeness unchanged.

### 4. Fit the surface by distance

**Why.** Where nothing is lost, smooth is no closer to the model than plain
(Chamfer 0.23 against 0.21 studs at 48, IoU 0.950 against 0.953), and its
normal error, what shading shows, is only 1.1° better (37.8° against
38.9°). Slopes are chosen per stud from a flat or curved flag, not by how
near each puts the surface.

**What.** Score every candidate surface part (slope, curve, inverted,
wedge, tile, round) by its distance to the mesh at the third-of-a-stud
samples Brickify already takes, and by its normal, and keep the best; add
the angles it lacks: 65° and 75° slopes, double curves, round 2x2 bricks
and domes, wedge slopes, quarter tiles.

**Measure.** Chamfer 20% and normal error 30% below plain's at both sizes;
smooth no worse than plain on any model.

### 5. SNOT that holds

**Why.** It is what the comment asks for, and what no tool yet does in a way
that holds: NiemanSculpt lays SNOT in six directions but reports
connectivity "98.5% to 99.7%" [nieman-guide]; the one published method
lays loose plates [lambrecht]; no stability solver models side studs
[stablelego]. In Brickify, sideways parts are 2 to 3% of a build, on flat
flanks only; every steep face is a one-stud staircase in every arm.
legolization's SNOT tiles on flat walls give it a lower normal error than
ours (39.1° against 42.0° on the seven both laid), though 31% of its top is
shaped against our 98%: the walls are where the error is.

**What.** Lambrecht's cubes on the lattice Brickworks already has: 2 x 2
studs by 5 plates, each surface cube turned to its area-weighted normal and
laid as plates, slopes and curves facing out, each tied to the core by
bricks with studs on the side (87087, 11211, 30414), brackets or headlight
bricks, and checked by the same check. First-tier connections only.

**Measure.** Normal error on faces steeper than 60° down by 30%;
Hausdorff95 in the side views down; one piece; parts at most 15% more.

### 6. Show it: first run, the homepage, /compare

**Why.** Neither the homepage nor /compare mentions Brickify, and the tour
does not reach it ([index.html](../web/index.html),
[compare.html](../web/compare.html), [tour.gd](../src/ui/tour.gd)).
ObjToSchematic's admired flow is five steps, each re-run on its own [o2s].

**What.** After units 1 to 3, so what is shown holds up:
- **Homepage**: "Any 3D model, in parts you can buy": a model beside its
  Brickify build and a greedy stack, with the bench's numbers.
- **/compare**: a table of what each converter lays (Studio's Sculpture,
  NiemanSculpt, Bricker, legolization, BrickSolvr, Brickworks), and the
  bench, with its models and licences, for anyone to repeat.
- **First run**: a "Brickify a model" card with three CC0 samples (Spot,
  Bob, the avocado). The panel as stages, Model, Size, Colours, Lay,
  Check, Booklet and buy, each re-run alone; a preview before it is
  placed; what was lost drawn over the model, never silently.

**Measure.** `brickify_flow.mjs`: a sample placed from a cold start in 3
clicks and under 60 s on a preview; the pages pass the trademark test; the
tour has a Brickify step.

### 7. Buy it, or build it from what you own

**Why.** "I just need the list of parts… so that I can calculate how much the
total thing will cost me" [r-parts]; "create designs using only parts which
are on hand" [hn-onhand]; Brickit, which works from your pile, drew 646
and 659 points [hn-brickit1] [hn-brickit2]. Brickworks has the booklet, the BrickLink
wanted list, the Rebrickable list and the collection's shortfall, but none
is offered from Brickify, and no price is shown (BrickLink's price guide
wants a seller's keys). NiemanSculpt Pro limits parts by price
[nieman-guide].

**What.** From the placed build, in one press: the booklet by courses, with
SNOT panels as sub-assemblies and every step's partial build checked to
stand (Balance), the wanted list, and a price where the owner chooses a
source (a BrickLink key, or BrickOwl's API). "Lay from my collection": the
collection as a constraint, parts and colours on hand first, stand-ins by
colour then by size, the shortfall said.

**Measure.** Every step's partial build stands, on the bench's builds; with a
test collection (set 10698's 790 parts), the share of parts drawn from it
and what that costs in ΔE2000.

*Done 2026-10-17, section 11, all but the price.*

### 8. Model and sculpture

**Why.** A playable model and a display sculpture want different things,
and the size cap (64 studs) and the times (159 s at 48) stop sculptures.

**What.** *Model*: a solid, bonded core, first-tier connections only.
*Sculpture*: a hollow shell, SNOT, sizes to 128 studs, a stand, and, behind an option,
the second tier from section 2, each use named in the check. Both run in the
background on the web as now. And the check learns the tiers for any
model, brickified or not: it names a second- or third-tier connection where
it finds one, which builders ask of Studio and do not get (section 2).

**Measure.** 96 studs under 2 minutes on the desktop; plastic and price per
mode reported; second-tier uses counted and named; a probe model with one
connection of each tier, each named right.

### 9. Every file people have

**Why.** Scans come as PLY (2 of the 14 had to be converted; BrickSolvr and
legolization read it [bricksolvr] [lz]); Spot came as an OBJ and a picture
with no `.mtl`, and came in grey until we wrote one; 3D printing sites
default to 3MF; voxel artists save VOX; FBX is the animation tools' format;
Brick My World reads USDZ [bmw].

**What.** PLY (text and binary, either byte order), 3MF (a zip of XML, with
colours), VOX (MagicaVoxel's colours, a voxel to a stud), FBX through
Godot's `FBXDocument`, and a picture picked for an OBJ that names none.
USDZ only if Godot gains a reader: its USDC is a binary crate with none in
the engine.

**Measure.** The bench's 14 read with no conversion; a fixture of each format
in `brickify_probe`.

*Done 2026-10-20 (section 12).* PLY, 3MF, VOX and FBX are read, and an OBJ
chosen with one picture takes it; the fixtures are in a probe of their own,
`mesh_formats_probe`, beside ten real files from public sources. A voxel
is a stud when the size is the model's longest side in voxels. USDZ is
refused, saying so: Godot has no reader for it.

### What each unit moves

| Unit | Laid, whole | Likeness | Colour | Parts, bond, stability | Cost | Experience |
|---|---|---|---|---|---|---|
| 1 Keep the whole model | **28/28** | lost95 | — | one piece and standing, by joining | — | nothing silently lost |
| 2 Colour | — | — | **ΔE2000 ≤ 1.3 x floor** | — | real elements | the colours look right |
| 3 Bond | — | — | — | **−40% parts, 1x1s, seams** | fewer parts | sturdier |
| 4 Fit by distance | — | **Chamfer, normals** | — | — | — | smoother |
| 5 SNOT | — | **steep faces** | — | holds | — | the comment's ask |
| 6 Show it | — | — | — | — | — | **found, tried in 60 s** |
| 7 Buy, own | — | — | — | partial builds stand | **price, shortfall** | one press to buy |
| 8 Modes | — | — | — | per mode | plastic | sculptures to 128 studs |
| 9 Files | — | — | colour of bare OBJs | — | — | **any file opens** |

## 5. Unit 1, done: Brickify keeps the whole model (2026-10-15)

Unit 1 of the plan, and a bug. Brickify laid nothing for the fox, the
Kenney figure and the Bell X-1 at 24 studs, kept the whole model in 13 of 28
runs, called a model buildable without weighing it, and laid the commonest
plate as 3023, a number LDraw has moved to 3023b. Branch
`worktree-agent-af9a21f60d09d744a`, with `main` at `4138091` merged.

**In short.** On the same 14 models it now lays all 28 runs (from 24), keeps
25 of them whole (from 13), and all 28 are in one piece with the check
passing (from 24). None tips (4 of the 24 laid did), 8 of them standing on
a stand they were given, each said with its reason; 22 stand with no stud
joint past its working load (from 19), and 6 still have one or more (from 2:
the joins and the parts now laid carry weight on few studs). What it leaves
out it says: how much, where, and why.
The target was 26 of 28 whole; it falls one short (below, and "What is
left"). It is slower: 12 s on average at 24 studs and 72 s at 48, against
6.7 and 47 on `main` today.

**What changed** ([brickify.gd](../src/assembly/brickify.gd),
[shapes.gd](../src/ai/shapes.gd), [the panel](../src/ui/brickify_dialog.gd)):

1. **Thin parts measured conservatively** (`_touched`, `_thin`). A cell was the
   model's only where the middle of its stud was inside, so a leg a third of
   a stud across never reached the grid. Now every cell the surface passes
   through is found as well (each triangle against each cell its box
   reaches, by separating axes), and one counts where nothing measured is
   among the 26 cells round it: a part thinner than a stud or a plate, at the
   size chosen. The cells it passes through between such a part and the body
   join the two, and a part one plate thick is made two, so its plates cross
   each other's joints. A thick body comes out no fatter: its own surface
   cells always have a measured cell beside them. The columns of thin parts
   are laid plain (`plain_at`: no slope, wedge or top tile there): a wing two
   plates thick in tiles, wedges and slopes came apart into bits nothing held.
2. **Join, don't drop.** On the grid (`_join`), each piece apart is joined to
   the rest by the cheapest way, along the model's own thin surface first,
   else through the air, a plate up or down costing less than a stud across,
   so a join is a pillar more than a bridge; it starts beside the piece's
   middle and is two studs square. A largest piece standing on nothing is
   stood on the ground. In the plan, Shapes no longer prunes Brickify's pieces
   (`keep_pieces`: that prune was where the teapot's spout went), and once its
   own first ways are spent it lays the plates, then the slopes, about each
   joint again as plates crossing it (`rejoin`), each way kept only if it
   leaves fewer pieces. Once laid and
   checked, what is still apart or held by nothing (floating to the lattice,
   or not held by the parts' real shapes, which main's exact check now
   reports by index) is joined by the least that reaches (`_tie`): a 1 x 2
   plate under or over a joint where two parts stand side by side, or the
   shortest pillar of 1 x 1s onto anything held, each stud checked against
   the part's real cover. A round of joins that joins nothing is taken back.
   Only dust, a piece too far to join, or what nothing joins is taken out,
   and never the body; each is said: how much, where on the model, and why.
   What no part fills, a hundredth of the model or more, is said too.
3. **Never nothing.** A size that lays nothing says why and gives the
   smallest size that lays it whole (half again a try, to 64 studs), and the
   panel sets the size to it.
4. **A stand** (`_stance`, `lay_stand`). A model that stands only on feet of
   three studs or fewer (a fox's legs, an aircraft's wheels), comes within
   half a stud of tipping, or stands in pieces only the ground would join is
   laid on a stand under its feet and its centre of mass, a stud and a half
   round and a stud more: two plates whose joints cross (strips along x under
   strips along z), tiled where the model does not stand, black, or the one
   colour asked for, or the darkest of the colours it is cut to. Weighed with
   Balance once laid; if it would tip after all, or all but, it gets one
   then. A sphere on its twelve studs does not: feet decide, not a share of
   the plan. A stud joint past its working load is propped by a pillar under
   what it carries, kept only if fewer are past their load. A Stand choice
   on the panel (and `stand=` on the tool) turns stands off.
5. **Weighed before "buildable"** (`Brickify.said`). The panel's line and the
   tool's answer say whether it is one piece, whether it stands (Balance,
   its margin and edge), on what (its own studs, or the stand and why), what
   was joined and propped, and what was left out, where and why.
   "Buildable" only when it is one piece, passes the check, stands, and no
   stud joint is past its working load.
6. **Today's numbers** (`Shapes.current`). Shapes lays each part by the number
   LDraw gives it now, read from the catalogue's stubs: 3023 goes down as
   3023b, and so would a part LDraw moves later. Only stubs that move a part
   nowhere are followed (all but 68 of 1,161); the probe checks that none of
   the 86 parts Brickify may lay is one of the 68.
7. **Fewer checks.** Each check on a big model is seconds, more since the
   exact check; the mend takes what collides out in one round, joins in at
   most two, and takes what is still loose out in one more.

### The bench again

The research's bench, measuring what it measured: the same 14 models,
prepared the same way, at 24 and 48 studs, smooth, plain and the greedy
stack, measured by `brickify_bench.py` (legolization was not run again).
There are two befores. The research's own run on `7a55e86`. And `main` at
`4138091`, whose check now also asks every part's real shape (the exact
check), so every check costs more; that one is the fair before for time.
The box was shared with other jobs at a load of 30 to 55 on 24 threads
throughout, so read times as upper bounds.

The bench changed in three ways, all so it measures the model and not its
base: a stand's parts are left out of likeness, bond and the count of shaped
tops; the model is lowered by the stand's two plates so it lines up with the
model it came from (`stand_of`, `build_mesh`); and the pictures draw the
stand. Parts and time count the stand. The greedy stack is laid over the new
measuring's grid, so it now has the thin parts too. `report` adds a column
for runs standing on a stand.

**Smooth, the panel's default: laid, whole, one piece, standing.**

| Run | Studs | Laid | Whole | One piece, check passes | And stands, no joint past its load | On a stand | Seconds (mean) | Seconds (most) |
|---|---|---|---|---|---|---|---|---|
| research | 24 | 11/14 | 4/14 | 11/14 | 8/14 | 0 | 4.0 | 8 |
| main | 24 | 11/14 | 4/14 | 10/14 | 7/14 | 0 | 6.7 | 13 |
| after | 24 | 14/14 | 12/14 | 14/14 | 13/14 | 5 | 12.1 | 27 |
| research | 48 | 13/14 | 9/14 | 13/14 | 11/14 | 0 | 32.1 | 159 |
| main | 48 | 13/14 | 9/14 | 13/14 | 11/14 | 0 | 47.1 | 210 |
| after | 48 | 14/14 | 13/14 | 14/14 | 9/14 | 2 | 71.6 | 298 |

**Plain, Surface set to plain bricks and plates.**

| Run | Studs | Laid | Whole | One piece, check passes | And stands, no joint past its load | On a stand | Seconds (mean) | Seconds (most) |
|---|---|---|---|---|---|---|---|---|
| research | 24 | 11/14 | 7/14 | 11/14 | 6/14 | 0 | 2.3 | 6 |
| main | 24 | 11/14 | 7/14 | 11/14 | 6/14 | 0 | 3.6 | 10 |
| after | 24 | 14/14 | 14/14 | 14/14 | 9/14 | 4 | 8.0 | 26 |
| research | 48 | 13/14 | 9/14 | 13/14 | 11/14 | 0 | 23.1 | 127 |
| main | 48 | 13/14 | 9/14 | 13/14 | 11/14 | 0 | 32.1 | 170 |
| after | 48 | 14/14 | 13/14 | 14/14 | 9/14 | 2 | 54.9 | 205 |

**The layout, smooth, on the models whole in every run**, so likeness and
cost are of the same models. Parts count the stand where one was given.

At 24 studs, the 4 models whole in every run: avocado, bob, milk-truck, spot.

| Run | Parts | 1x1 share | Seams bridged | Weak points | Tops shaped | IoU | Chamfer | Lost95 | Added95 | Normal (°) | ΔE2000 | Seconds |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| research | 878 | 41% | 37% | 23.7% | 99% | 0.916 | 0.23 | 0.60 | 0.52 | 35.5 | 17.4 | 4.7 |
| main | 878 | 41% | 37% | 23.7% | 99% | 0.916 | 0.23 | 0.60 | 0.52 | 35.5 | 17.4 | 6.9 |
| after | 972 | 41% | 37% | 24.1% | 98% | 0.925 | 0.21 | 0.46 | 0.52 | 35.3 | 17.1 | 8.9 |

At 48 studs, the 9 models whole in every run: armadillo, avocado, benchy, bob, milk-truck, smithsonian-1, spot, stanford-bunny, utah-teapot.

| Run | Parts | 1x1 share | Seams bridged | Weak points | Tops shaped | IoU | Chamfer | Lost95 | Added95 | Normal (°) | ΔE2000 | Seconds |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| research | 4,330 | 38% | 42% | 23.5% | 99% | 0.950 | 0.23 | 0.46 | 0.56 | 37.8 | 10.1 | 23.7 |
| main | 4,311 | 38% | 42% | 23.6% | 99% | 0.949 | 0.23 | 0.46 | 0.56 | 37.8 | 10.1 | 37.9 |
| after | 4,359 | 39% | 42% | 24.3% | 99% | 0.950 | 0.23 | 0.44 | 0.56 | 37.8 | 10.1 | 55.1 |

**Each model, smooth**: parts, lost95 in studs (whole is at most 1), and
whether it stands (by Balance with no stud joint past its working load; "on
a stand" where it was given one).

| Model | Studs | research: parts, lost95, stands | main: parts, lost95, stands | after: parts, lost95, stands |
|---|---|---|---|---|
| armadillo | 24 | 493, 4.04, tips | 493, 4.04, tips | 603, 1.26, stands |
| armadillo | 48 | 2,686, 0.50, stands | 2,684, 0.50, stands | 2,740, 0.46, stands |
| avocado | 24 | 829, 0.73, tips | 827, 0.73, tips | 855, 0.73, on a stand |
| avocado | 48 | 4,514, 0.40, tips | 4,511, 0.40, tips | 4,561, 0.40, on a stand |
| benchy | 24 | 467, 1.13, stands | 465, 1.13, stands | 555, 0.63, stands |
| benchy | 48 | 2,782, 0.43, stands | 2,775, 0.42, stands | 2,833, 0.42, stands |
| bob | 24 | 910, 0.42, stands | 910, 0.42, stands | 1,062, 0.31, stands |
| bob | 48 | 4,029, 0.35, stands | 4,029, 0.35, stands | 4,151, 0.35, stands |
| character | 24 | nothing laid | nothing laid | 627, 0.46, stands |
| character | 48 | nothing laid | nothing laid | 2,869, 0.58, 3 joints over |
| fox | 24 | nothing laid | nothing laid | 224, 0.50, on a stand |
| fox | 48 | 2, 31.63, stands | 2, 31.63, stands | 967, 0.39, 2 joints over |
| milk-truck | 24 | 768, 0.91, 2 joints over | 768, 0.91, 2 joints over | 889, 0.45, on a stand |
| milk-truck | 48 | 4,261, 0.56, 2 joints over | 4,261, 0.56, 2 joints over | 4,314, 0.56, 2 joints over |
| objaverse | 24 | 970, 6.48, stands | 970, 6.48, stands | 2,213, 0.75, 16 joints over |
| objaverse | 48 | 4,962, 13.92, stands | 4,960, 13.92, stands | 10,986, 2.43, 57 joints over |
| smithsonian-1 | 24 | 407, 11.29, stands | 407, 11.29, stands | 1,218, 0.60, stands |
| smithsonian-1 | 48 | 7,713, 0.40, stands | 7,707, 0.40, stands | 7,782, 0.39, stands |
| smithsonian-2 | 24 | nothing laid | nothing laid | 171, 1.08, on a stand |
| smithsonian-2 | 48 | 405, 13.34, stands | 405, 13.34, stands | 650, 0.85, stands |
| spot | 24 | 1,005, 0.35, stands | 1,005, 0.35, stands | 1,081, 0.34, on a stand |
| spot | 48 | 4,787, 0.39, stands | 4,787, 0.39, stands | 4,956, 0.39, on a stand |
| stanford-bunny | 24 | 985, 1.59, stands | 985, 1.59, stands | 1,011, 0.91, stands |
| stanford-bunny | 48 | 4,887, 0.39, stands | 4,864, 0.39, stands | 4,902, 0.39, stands |
| toy-car | 24 | 444, 4.95, stands | 444, 4.95, not one piece | 756, 0.50, stands |
| toy-car | 48 | 2,745, 4.13, stands | 2,742, 4.13, stands | 3,437, 0.90, 3 joints over |
| utah-teapot | 24 | 607, 1.20, stands | 597, 1.20, stands | 668, 0.33, stands |
| utah-teapot | 48 | 3,310, 0.70, stands | 3,178, 0.70, stands | 2,996, 0.65, stands |

**What the numbers say.**
1. **Nothing is laid as nothing.** The fox, the figure and the X-1 are laid
   at both sizes. The fox at 24 studs keeps all four legs and stands on a
   4 × 12 stand, because its legs reached the ground as two pieces. The fox
   at 48 is 967 parts, where it was 2.
2. **Whole in 25 of 28, from 13.** The Hayes bust at 24 studs went from
   lost95 11.3 to 0.60, the toy car from 4.95 and 4.13 to 0.50 and 0.90,
   the teapot (spout and handle) from 1.20 to 0.33, the tholos at 24 from
   6.48 to 0.75. Plain is whole in 27 of 28.
3. **Every build is one piece and passes the check, and every one stands.**
   Eight were given a stand: the avocado at both sizes and the X-1 at 24
   would tip; the fox at 48, Spot at both sizes and the milk truck at 24
   stand on feet of three studs or fewer; the fox at 24 stood in two pieces.
   Six still have a stud joint past its working load: 2 to 3 on the figure,
   the fox and the toy car at 48, the milk truck's 2 at 48 as before, and 16
   and 57 on the tholos, whose columns and trees are now laid.
4. **Nothing else got worse on the models whole before.** IoU, Chamfer,
   normal error, colour, seams bridged and the share of 1x1s are equal or a
   little better; lost95 is lower. Parts rise by 1% at 48 studs and 11% at 24,
   mostly stands. Weak points rise by under a point.
5. **Time is the cost.** On those same models, 8.9 s against 6.9 at 24
   studs and 55 s against 38 at 48. Across all 28 runs it is 12.1 s and 72 s
   on average, 27 s and 298 s at most, against `main`'s 6.7 and 47, 13 and
   210. Joining in the plan and the mend's extra checks are most of it, and
   the models laid now (the tholos keeps its temple: 10,986 parts at 48 where
   it laid 4,960) are bigger.

### Proof

- `brickify_probe` (headless), new section "the whole model", written
  against what `main` has too so it runs there. The fox at 24 studs
  (`tests/fixtures/brickify/fox.obj`: a CC0 model, CC BY 4.0 conversion,
  credited in the file) is laid with each of its four legs there from the
  foot up, with 97% of it in a part and nothing left out, one piece, standing.
  A body with a cube floating a stud and a half over it
  (`BrickifySamples.floating`) has a part at the cube's middle. A post with
  a block past its edge (`BrickifySamples.overhang`) is given a stand and
  stands on it. Every number laid in the probe's builds is the one LDraw
  gives the part today, and none of the 86 parts Brickify may lay has a stub
  that turns it. **On `main` `4138091` it fails 7 checks** (the fox lays
  nothing, the cube is dropped, the post tips with no stand, 3023 is laid).
  On the branch it passes; the forty-stud bunny takes 12.9 s.
- `brickify_ui_probe` (windowed): the panel's line weighs now: "buildable in
  one piece; it stands on a stand 12 × 9 studs, added because it would tip,
  its centre of mass 1.4 studs past what it stands on …". `shapes`,
  `patterns`, `cabins`, `exact`, `app_tools`, `example_name` and `mcp_sync`
  pass (the tool's schema has `stand` now).
- In a browser on a preview (`https://brickworks-fkmqo20xu-xaxis-projects.vercel.app`),
  `tools/release/preview_checks.sh` runs `brickify` (the bunny) and the new
  `brickify_fox` (the fox at 24 studs, whose line must say it stands on a
  stand). Both pass. The fox read "263 parts in 9 colours, buildable in one
  piece; it stands on a stand 4 × 12 studs … nothing of it left out".

### What is left

- **Three runs not whole.** The armadillo at 24 (lost95 1.26) and the X-1 at
  24 (1.08): small surface parts on thin parts (cheese slopes on wedges,
  1x1 plates, tiles) that nothing holds, taken out and said. Plain keeps both
  whole. An experiment that lays the columns about such loose parts again
  plain made the armadillo whole (0.53) but left the X-1's wing seams worse
  until it was made to keep only the lay that keeps more; it was not benched
  at full size and is not in this branch. The tholos at 48 (2.43): a scene of
  columns and trees, 782 parts taken out, and not whole in plain either.
- **Joints past their load** on six runs. Props are tried and kept only when
  they help; on these they rarely did. Bracing such joints belongs with unit
  3 (bond).
- **A hollow model's floor**: the hollow sphere's bottom cap is a piece that
  nothing joins (on `main` too, silently); now it is said.
- **Time**, above. Faster joining in the plan, by keeping the pieces between
  rounds, is the next lever.
- **The colour of a cell** and the smooth surface's look are unit 2's; this
  unit did not touch them, and ΔE2000 is unchanged.

## 6. Unit 2: colour that reads right (2026-10-16)

Unit 2 of the plan, and the time unit 1 cost. Brickify matched each sampled
colour to the palette by Oklab's straight line, which sends a 25% grey to
Reddish Brown before Black. It gave a cell the colour of samples stepped a
fixed way into the model, so the cell that shows often took its colour from
the cells round it or from a surface nobody sees. It gave a slope the colour
of the stud above it. 1.3% of smooth's parts on `main` today are in a colour
no element of theirs comes in. Branch `worktree-agent-a9905a5be6483ab5d`,
from `main` at `2789cd0`.

**In short.** On the 10 bench models with colours of their own, ΔE2000 at 48
studs is 1.28 times the palette's floor, from 1.54 (9.5 against 11.4; floor
7.4), and at 24 studs 1.54 times, from 2.00. Spot's black patches are black:
none of its neutral surface is laid in a strong colour, from 40%. The
figure's hair is black, not Dark Blue, but 8% of its neutral surface is still
laid in a colour, from 72% (18% at 24 studs, from 70%). Every part of all 56
runs has an element number, from 98.7% of smooth's. Two targets are missed.
Smooth is still a little worse than plain at 48 studs (9.5 against 9.0; it
was 11.4 against 10.6), though level at 24 (11.5 against 11.6). And the
forty-stud bunny is slower, not faster: 17.7 s against `main`'s 15.8 in the
same batch. One more run is not whole than on `main`: 24 of 28, from 25.

**What changed** ([brickify.gd](../src/assembly/brickify.gd),
[shapes.gd](../src/ai/shapes.gd)):

1. **Matched as an eye judges** (`HiddenColours.de2000`, `_nearest`). Each
   sampled colour goes to the palette colour nearest by CIEDE2000, the
   measure the bench scores by, weighed among the few nearest in a straight
   line in L\*a\*b\*. A 25% grey goes to Black (11.0 away), not Reddish
   Brown (17.7); a 38% grey to Dark Bluish Grey.
2. **A cell coloured by what shows of it** (`_shown_at`): ObjToSchematic's
   "smart averaging", by visible faces only [o2s]. A sample votes for the
   cell whose face shows it: out from just inside the surface along its
   normal, the last of the model's cells before the air, or, where the grid
   stops short of the surface, the first going in. A surface buried in
   another part of the model (inside it a quarter of a stud ahead and behind:
   a figure's head under its hair) or with more than a stud and a half of the
   model in front of it (a truck's inside) votes for nothing. A face wound
   the wrong way round is read the other way.
3. **A slope in the colour of the surface it stands for** (`Plan._shown`,
   Brickify's grids only): the top plate of each stud it covers, the colour
   most of them are, a tie to the stud above. A design's shapes keep the
   colour above, as before.
4. **Every part in a colour the LEGO Group sells it in.** A slope sold in none of the
   palette's colours is not laid (`sold_in`): the inverted 2 x 2 slope laid
   under overhangs, 3660a, has no element at all. Any other part with no
   element in its colour is laid in the nearest colour, by CIEDE2000, that it
   has one in (`made_colours`, after laying and again after the mend). One
   colour asked for is kept as asked.
5. **Measured where the time goes** ([brickify_phases.gd](../src/dev/brickify_phases.gd)),
   and two cuts. The stitch maps the plan once a round, not once for each
   piece it tries, and the mend weighs a check (Balance) only once it passes
   in one piece (`weigh_whole` in `Assistant._check`): on the 48-stud scans
   weighing was 0.6 to 4.5 s of each of their three checks.
6. **The bench** measures what the plan asks: the share of the model's
   neutral surface (CIELAB chroma under 5) laid in a strong colour (chroma 20
   or more: Reddish Brown is 37, Dark Blue 27, Black 9). Each run records its
   phases, and `pictures --before RUN` draws each arm before and after.

**Tried and taken out.** Pairing every piece the stitch could in one round
halved the 48-stud scans' pairing, but changed which joins were made: the
probe's hollow sphere came out with more parts than the solid one (1,682
against 1,624). Filtering every plate, brick and edge part by the colours it
is sold in as Shapes lays it, and swapping 3660a for the mould the LEGO Group sells,
3660b, ran only together with that pairing and were taken out with it,
unmeasured alone.

### The bench again

The same 14 models at 24 and 48 studs, smooth and plain; `main` laid in its
own checkout at a load of 45 to 60, the branch in two processes at once at a
load of 10 to 45, so the seconds are not a fair ratio; the bunny below is.
The greedy stack was not laid again.

| Run | Arm | Studs | Laid | Whole | One piece, check passes | And stands, no joint past its load | On a stand | Parts | Seconds (mean) | Seconds (most) |
|---|---|---|---|---|---|---|---|---|---|---|
| main | smooth | 24 | 14/14 | 12/14 | 14/14 | 13/14 | 5 | 11,933 | 12.0 | 39 |
| after | smooth | 24 | 14/14 | 11/14 | 14/14 | 11/14 | 5 | 12,241 | 9.6 | 25 |
| main | smooth | 48 | 14/14 | 13/14 | 14/14 | 9/14 | 2 | 58,145 | 73.8 | 374 |
| after | smooth | 48 | 14/14 | 13/14 | 14/14 | 9/14 | 2 | 57,947 | 59.0 | 241 |
| main | plain | 24 | 14/14 | 14/14 | 14/14 | 9/14 | 4 | 10,056 | 8.2 | 30 |
| after | plain | 24 | 14/14 | 13/14 | 14/14 | 9/14 | 5 | 10,377 | 7.2 | 25 |
| main | plain | 48 | 14/14 | 13/14 | 14/14 | 9/14 | 2 | 48,390 | 54.8 | 248 |
| after | plain | 48 | 14/14 | 12/14 | 14/14 | 9/14 | 4 | 47,505 | 40.3 | 205 |

**Colour**, mean CIEDE2000 over the 10 models with colours of their own
(avocado, Bob, the figure, the fox, the milk truck, the tholos, both
Smithsonian models, Spot, the toy car), against the palette's floor (7.4).
Per model, the ratio to the floor at 48 studs went from a median of 1.39
(1.09 to 2.97) to 1.21 (0.93 to 2.33); at 24, from 1.81 (1.30 to 3.30) to
1.39 (1.18 to 2.89).

| Studs | Arm | ΔE2000 main | ΔE2000 after | Times the floor, main | Times the floor, after |
|---|---|---|---|---|---|
| 24 | smooth | 14.9 | 11.5 | 2.00 | 1.54 |
| 24 | plain | 14.0 | 11.6 | 1.89 | 1.56 |
| 48 | smooth | 11.4 | 9.5 | 1.54 | 1.28 |
| 48 | plain | 10.6 | 9.0 | 1.43 | 1.21 |

**Each coloured model, smooth**: ΔE2000, and the share of its neutral surface
laid in a strong colour (how much of it is neutral in brackets).

| Model | Studs | ΔE2000 main → after | Floor | Neutral laid in a colour, main → after |
|---|---|---|---|---|
| avocado | 24 | 18.2 → 11.2 | 8.2 | (none neutral) |
| avocado | 48 | 9.0 → 9.6 | 8.2 | (none neutral) |
| Bob | 24 | 12.7 → 11.0 | 3.8 | (under 1% neutral) |
| Bob | 48 | 11.4 → 8.9 | 3.8 | (under 1% neutral) |
| figure | 24 | 15.9 → 14.5 | 12.3 | 70% → 18% (of 21%) |
| figure | 48 | 14.3 → 11.5 | 12.3 | 72% → 8.0% (of 21%) |
| fox | 24 | 7.7 → 6.7 | 4.6 | 21% → 17% (of 17%) |
| fox | 48 | 6.0 → 5.9 | 4.6 | 8.7% → 8.0% (of 17%) |
| milk truck | 24 | 25.8 → 11.0 | 7.8 | 23% → 4.3% (of 80%) |
| milk truck | 48 | 12.3 → 7.9 | 7.8 | 20% → 2.0% (of 80%) |
| tholos | 24 | 16.8 → 13.6 | 10.9 | 37% → 24% (of 16%) |
| tholos | 48 | 17.8 → 12.2 | 10.9 | 37% → 16% (of 16%) |
| Hayes bust | 24 | 11.5 → 10.8 | 5.9 | (under 1% neutral) |
| Hayes bust | 48 | 7.4 → 7.4 | 5.9 | (under 1% neutral) |
| Bell X-1 | 24 | 10.2 → 9.6 | 7.0 | 80% → 52% (of 6%) |
| Bell X-1 | 48 | 10.3 → 9.6 | 7.0 | 79% → 46% (of 6%) |
| Spot | 24 | 11.6 → 9.9 | 8.1 | 33% → 0.0% (of 22%) |
| Spot | 48 | 10.2 → 9.0 | 8.1 | 40% → 0.0% (of 22%) |
| toy car | 24 | 18.3 → 16.3 | 5.7 | 48% → 38% (of 26%) |
| toy car | 48 | 15.7 → 13.1 | 5.7 | 34% → 19% (of 26%) |

**Parts with an element number**: smooth 934 of 70,078 without one on `main`
(1.3%), none of 70,188 after; plain 110 of 58,446 (0.19%), none of 57,882.
**Parts**: at 24 studs smooth uses 2.6% more (avocado 23%, fox 28%, milk truck
15% more: more colours told apart), at 48 0.3% fewer.

**Where the time goes**, the forty-stud bunny (the probe's) laid three times
by `main` and by the branch in one job, side by side (medians, seconds):

| | Total | Measure (colour) | Lay (core, stitch) | Check (checks) |
|---|---|---|---|---|
| main | 15.8 (15.6 to 18.0) | 0.9 | 10.0 | 5.3 (1) |
| branch | 17.7 (17.7 to 18.0) | 1.1 (0.8) | 8.0 (3.5, 4.2) | 8.3 (2) |

The lay is 2 s faster: the stitch's 35 rounds now map the plan once each.
Of the stitch, the rejoin (21 tries, each a piece count of the whole plan) is
2.2 s and finding the pieces each round 0.9. The check is 3 s slower: the
branch lays the bunny differently (2,069 parts against 2,249), and its mend
takes 3 parts out and checks again where `main`'s passes at once. On the 48-stud scans the stitch
runs out of its 96 rounds on `main` and on the branch alike.

**What the numbers say.**
1. **The colours read as the model's.** Spot's patches are black where they
   were Reddish Brown; the figure's hair black where it was Dark Blue; the
   milk truck's white side white, with its logo, where it was black. The
   colour target, 1.3 times the floor at 48 studs, is met: 1.28.
2. **A slope's colour helps, but smooth is not yet level with plain at 48
   studs**: 9.5 against 9.0 (0.5 apart, from 0.8). At 24 they are level.
3. **Neutral stays neutral on Spot, not yet on the figure**: 8% of its
   neutral surface at 48 studs and 18% at 24 is laid in a colour; in the
   pictures, the top of its hair is in the skin's Dark Orange.
4. **Every part is one the LEGO Group sells in that colour.** The cost shows on the
   uncoloured models: a part not sold in Light Bluish Grey (on `main` the
   commonest was the 3 x 3 brick without corner, 30505, 132 of them) is laid
   in the nearest colour it is sold in, Dark Bluish Grey, so the grey Stanford
   bunny has a few dark corners.
5. **Finer colour costs a little wholeness.** A thin part in more colours
   than one is laid in more parts that hold each other less: the Bell X-1 at
   48 studs lost its undercarriage (53 parts nothing could hold up, lost95
   10.4 studs) and stands on a stand; the tholos at 24 lost 72 parts (2.1).
   The tholos at 48 is now whole (from 2.43). Smooth whole: 24 of 28, from
   25; plain 25, from 27.
6. **Time is not back.** The lay is faster and the scans' seconds are lower,
   but the same-batch measure of the bunny is 12% slower, all of it the
   second check.

Spot at 48 studs (Keenan Crane, CC0):

![Spot at 48 studs: the model, then Brickify smooth before and after](brickify/unit2-spot-48.jpg)

The Kenney figure at 48 studs (CC0): the hair black, its top still the
skin's colour.

![The figure at 48 studs: the model, then smooth before and after](brickify/unit2-character-48.jpg)

The milk truck at 24 studs (Cesium, CC-BY 4.0): its white side was black.

![The milk truck at 24 studs: the model, then smooth before and after](brickify/unit2-milk-truck-24.jpg)

The Bell X-1 at 48 studs (Smithsonian, CC0): its undercarriage is gone.

![The Bell X-1 at 48 studs: the model, then smooth before and after](brickify/unit2-smithsonian-2-48.jpg)

### Proof

- `brickify_probe` (headless): all 57 checks pass, with a new section,
  colour that reads right: CIEDE2000 against Sharma, Wu and Dalal's test
  pair (2.0425); the greys from black to white matched to Black, Dark Bluish
  Grey, Light Bluish Grey and White and nothing else; every part of the
  28-stud bunny with an element number. The hollow sphere is 1,599 parts
  against the solid's 1,606.
- `brickify_ui_probe` (in a window, on the GPU), `shapes_probe`,
  `exact_probe` (29 passed) and `patterns_probe`: all pass.
- `tools/web/brickify_flow.mjs` needs a preview, and was not run.

### What is left

- **The figure's hair top**, laid in the skin's colour, and the neutral
  surfaces of the Bell X-1 and the toy car still laid in a colour.
- **Wholeness with finer colour**: lay a thin part in one colour, or let a
  plate reach across a colour edge where that holds the part, before the
  mend takes it out (the X-1 at 48, the tholos at 24).
- **Smooth level with plain**: the tiles and wedges still show the colour of
  their cell, not of the face they show.
- **Time**: the bunny's second check, and the rejoin's piece counts (each
  try counts the whole plan's pieces).
- **Dithering on flat panels** was not tried.

## 7. Unit 2b: whole and fast again (2026-10-16)

Unit 2 made the colours read right and cost two things. Smooth kept the
whole model in 24 of 28 runs (from 25) and plain in 25 (from 27): the Bell
X-1 at 48 studs lost its undercarriage, the fox laid plain at 24 lost 21
parts, the temple at 24 lost 72 and its moon. And the forty-stud bunny took
1.12 times `main`'s time, where the target was 12 s. Branch
`worktree-agent-a7d8073d80103c257`, from `main` at `69a0d1d` with unit 2
(`49a4769`) merged.

**In short.** Smooth keeps the whole model in all 28 runs (from 24) and
plain in 27 (from 25); all 56 are in one piece with the check passing, as
before. The mend takes 598 parts out over the bench, from 2,569, in 124
checks, from 182, and the bench's runs take 16 to 26% less time. Colour is
kept: ΔE2000 at 48 studs is 1.27 times the floor for smooth (from 1.28) and
1.23 for plain (from 1.21); at 24, 1.49 and 1.45 (from 1.54 and 1.56).
The forty-stud bunny takes 0.82 times `main`'s time in the same batch
(12.0 s against 14.6), from 1.12: 12 s by the clock, but 12.9 s against
the 15.8 `main` took in unit 2's batch, so the target is met only just, if
at all. Parts rise 2 to 6%. The figure's hair top is still the skin's
colour, and smooth is still a little worse than plain at 48 studs (9.46
against 9.11).

**What was wrong.** Three faults, each older than unit 2; its colours
brought them out. Unit 2's lead, a thin part laid in the one colour most of
its cells are, was tried first and is not among them: it joined nothing
more (the fox still lost its 21 parts, the X-1 its gear) and cost the
temple 2 ΔE.

1. **The stitch spun.** Shapes joins a sculpt's pieces first by two cheap
   ways it keeps unchecked (two plates side by side laid again with one
   across the joint; an edge part laid again in plain parts), then by ways
   it keeps only if they leave fewer pieces (`rejoin`). On 41 of the 56
   runs the first ways laid the same pair again and again until all 96
   rounds ran out, and the rejoin was never tried. What was still apart
   went to the mend, which took it out and checked again: the fox's 21
   parts, the X-1's gear. Unit 2's colours moved the joints; the spin was
   there on `main` too.
2. **No join crossed a colour's edge.** Every way of joining lays its parts
   in one colour, so a piece that met the rest only where the colour
   changed could not be joined. With the stitch mended, the avocado, the
   milk truck and the Hayes bust at 24 studs still had 4 to 17 parts taken
   out each this way.
3. **The first check came back unweighed.** A check that finds dressing
   that gave way (a tile on a side stud) checks again without it, and that
   second check dropped unit 2's "weigh it once it is whole": the mend got
   an unweighed report and checked a third time to weigh it. And every
   check worked out its advice (a quarter of its time on the bunny), which
   nothing in Brickify reads.

**What changed** ([shapes.gd](../src/ai/shapes.gd),
[brickify.gd](../src/assembly/brickify.gd),
[assistant.gd](../src/ai/assistant.gd)):

1. **A stitch that stops spinning** (`Plan.stitch`). It keeps the plan at
   its fewest pieces. When a round's pieces apart are ones it has seen
   before, or twelve rounds in a row leave no fewer (`STALLED`), it goes
   back to that plan, and from then on tries the first ways with the
   rejoin's, each kept only if it leaves fewer pieces. The stitch now runs
   out of rounds on 6 runs (the temple and the toy car at 48, the temple at
   24), each joining a piece a round to the end.
2. **A plate across a colour's edge**, the rejoin's last way
   (`_pair_across` with colours): two plates of two colours side by side
   laid again with one across the joint, the one that lays fewest studs in
   the other side's colour first, the rest of each side in its own colour.
   A stud or two change colour where a piece would otherwise be lost.
3. **One check where there were two or three.** The check again without
   dressing asks what the first was asked (`_without_dressing`), and
   Brickify's checks skip the advice (`_check`'s `advise`; the faults are
   the same).
4. **Pieces counted in packed arrays** (`Plan.pieces`, walked in the same
   order, so the stitch makes the same joins), and what the rejoin may lay
   again mapped once a round, not once a way tried (`_replatable_at`).

**Tried and taken out.** Each thin part in its cells' commonest colour
(above), and the same with each laid part then coloured by its own cells'
vote: the same joins, so the same losses. Plates about the joint laid
again with the colour's edge turned stud by stud, plate by plate: no run
joined that the plate across did not. Going back to the unchecked first
ways after each stall: the temple at 48 stalled 13 times in its 96 rounds
and lost its moon. For the hair, a face with another just over it in its
column (the head under the cap), which changed nothing; and of the faces
colouring a cell from one side, only the one in front, which laid the top
of her hair in its own greys but cost Bob, Spot, the toy car and the
temple up to 1 ΔE, and Bob's neutral surface went 32% to 69% coloured at
48.

### The bench again

The same 14 models at 24 and 48 studs, smooth and plain, against unit 2's
own run: this branch's base lays what unit 2 laid, part for part (`main`'s
changes since do not touch Brickify). Both ran in two processes at once, at
a load of 10 to 45 then and 15 to 45 now; only the bunny below is a fair
ratio.

| Run | Arm | Studs | Whole | One piece, check passes | And stands, no joint past its load | On a stand | Parts | Taken out (mean) | Checks (mean) | Stitch out of rounds | Seconds (mean) | Seconds (most) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| unit 2 | smooth | 24 | 11/14 | 14/14 | 11/14 | 5 | 12,241 | 39.9 | 3.0 | 9 | 9.6 | 25 |
| after | smooth | 24 | 14/14 | 14/14 | 11/14 | 5 | 12,944 | 1.9 | 2.1 | 1 | 8.1 | 26 |
| unit 2 | smooth | 48 | 13/14 | 14/14 | 9/14 | 2 | 57,947 | 68.8 | 3.6 | 11 | 59.0 | 241 |
| after | smooth | 48 | 14/14 | 14/14 | 9/14 | 2 | 59,156 | 18.9 | 2.4 | 2 | 48.6 | 224 |
| unit 2 | plain | 24 | 13/14 | 14/14 | 9/14 | 5 | 10,377 | 20.4 | 3.1 | 10 | 7.2 | 25 |
| after | plain | 24 | 14/14 | 14/14 | 10/14 | 5 | 10,807 | 1.2 | 2.0 | 1 | 5.6 | 24 |
| unit 2 | plain | 48 | 12/14 | 14/14 | 9/14 | 4 | 47,505 | 54.4 | 3.3 | 11 | 40.3 | 205 |
| after | plain | 48 | 13/14 | 14/14 | 9/14 | 3 | 48,598 | 20.8 | 2.4 | 2 | 29.9 | 147 |

Whole again: the armadillo, the temple and the X-1 at 24 smooth; the X-1
at 48 smooth and plain (lost95 10.4 and 10.7 studs to 0.68 and 0.63, and
no stand needed now); the fox at 24 plain (3.9 to 0.48). Still not whole:
the temple at 48 plain (2.24, from 2.97), which loses its moon on its
stick, as it did.

**Colour**, mean CIEDE2000 over the 10 models with colours of their own,
against the palette's floor (7.4):

| Studs | Arm | ΔE2000 unit 2 | ΔE2000 after | Times the floor, unit 2 | Times the floor, after | Per model, median (range) |
|---|---|---|---|---|---|---|
| 24 | smooth | 11.47 | 11.07 | 1.54 | 1.49 | 1.39 (1.18 to 2.89) → 1.39 (1.06 to 2.86) |
| 24 | plain | 11.58 | 10.77 | 1.56 | 1.45 | 1.44 (1.12 to 2.80) → 1.38 (1.06 to 2.76) |
| 48 | smooth | 9.51 | 9.46 | 1.28 | 1.27 | 1.21 (0.93 to 2.33) → 1.21 (0.93 to 2.34) |
| 48 | plain | 9.03 | 9.11 | 1.21 | 1.23 | 1.20 (0.91 to 2.14) → 1.21 (0.91 to 2.10) |

Every coloured run is within 0.05 of unit 2's or closer but one, the
temple at 48 plain: 14.7 from 13.3, the moon lost in both. The fox at 24
plain goes 12.0 to 6.7, the figure at 24 from 14.5 to 13.0, the temple at
24 smooth 13.6 to 12.9. Spot's patches stay
black (none of its neutral surface in a colour), the figure's hair top is
as it was (7.8% of its neutral surface in a colour at 48, from 8.0%).
Every part still has an element number.

**Where the time goes**, the forty-stud bunny laid three times by `main`
and by the branch in one job, side by side, then again the other way
round (medians of the six, seconds):

| | Total | Measure (colour) | Lay (core, stitch) | Check (checks) |
|---|---|---|---|---|
| main | 14.6 (13.6 to 18.1) | 0.9 | 9.0 | 4.8 (1) |
| branch | 12.0 (11.2 to 13.8) | 1.3 (0.9) | 7.1 (3.7, 3.0) | 3.6 (1) |

The check is one now, weighed the first time (unit 2's were two, 8.3 s in
its batch). Of the stitch, the rejoin is 2.0 s: once the first ways stall
(the bunny's do once, early), each is tried with the rejoin's and counted. A
stall of four rounds with the first ways left unchecked after it was
faster still (0.71 times `main`'s time in its own batch), but lost the
temple's moon at 48.

**What the numbers say.**
1. **The whole model again, colours kept.** Smooth 28 of 28 and plain 27
   of 28, against targets of 25 and 27, with ΔE no worse but at 48 plain
   (0.08). The mend takes out a quarter of what it did.
2. **Faster, and for the right reason.** The bunny's one check is weighed
   the first time, and the stitch's rounds join pieces rather than lay the
   same pair again. The bench's 48-stud runs take 18 to 26% less time,
   though they now do the rejoin's work.
3. **A few more parts.** 2 to 6% more: the rejoin lays bricks about a
   joint again as plates, where the mend once took the piece out. The
   hollow sphere is 1,670 parts against the solid's 1,606; it was 1,599
   only because the mend took 45 parts of it out.

The temple at 24 studs (Objaverse, CC-BY 4.0): smooth keeps its moon now.

![The temple at 24 studs: the model, then smooth and plain before and after](brickify/unit2b-objaverse-24.jpg)

The Bell X-1 at 48 studs (Smithsonian, CC0): its undercarriage back, and no
stand needed.

![The Bell X-1 at 48 studs: the model, then smooth and plain before and after](brickify/unit2b-smithsonian-2-48.jpg)

The fox at 24 studs (CC0 model, CC BY 4.0 conversion): laid plain, whole.

![The fox at 24 studs: the model, then smooth and plain before and after](brickify/unit2b-fox-24.jpg)

The temple at 48 studs: smooth keeps its moon; plain loses it, as it did.

![The temple at 48 studs: the model, then smooth and plain before and after](brickify/unit2b-objaverse-48.jpg)

### Proof

- `brickify_probe` (headless): all 60 checks pass, three of them new: every
  stitch of the probe's nine builds ends before its 96 rounds run out (the
  hollow sphere's and the 20-stud bunny's ran all 96 before); the fox laid
  plain is whole; two plates of two colours side by side are joined by a
  plate across the edge, red keeping 4 studs and blue 2. The hollow
  sphere's check now asks for nothing taken out and at most a tenth more
  parts than the solid (1,670 against 1,606): it met "no more parts" once
  only because the mend took 45 of its parts out.
- `shapes_probe` (78), `exact_probe` (29) and `patterns_probe` (215): all
  pass, headless; `brickify_ui_probe` in a window on the GPU: all pass. For
  the check's change: `dress_probe` (dressing that gives way, 26),
  `responsive_probe` (a big check on a worker, 8) and `angled_probe` (7):
  all pass.
- On the commit, `brickify_probe` lays every build part for part as above;
  its forty-stud bunny took 22.0 s beside three other probes at a load of
  30 to 50, past the probe's 20 s; alone, at a load of 50, all 60 pass and
  the bunny takes 12.3 s.
- `tools/web/brickify_flow.mjs` (`brickify`, `brickify_fox` in the preview
  checks) needs a preview, and was not run.

### What is left

- **The figure's hair top**, in the skin's colour. The cap of her hair is
  a surface 0.44 studs over the top of her head, not a solid, so the head
  is not buried and votes for the same top cell as the hair. Neither test
  tried here was right for every model (above).
- **Smooth level with plain at 48 studs**: 9.46 against 9.11. The tiles
  and wedges show their cell's colour, not the face they stand for.
- **The temple at 48 plain**, and the stitch's budget: it joins a piece a
  round, and on the temple at 48 424 pieces are still apart when its 96
  rounds run out. The mend takes 219 parts out (smooth) and 235 (plain,
  with the moon).
- **Parts**: the rejoin's plates cost 2 to 6% more parts.
- **Time**: the core's lay (3.5 s of the bunny's) and one check (3.5 s)
  are most of what is left.

## 8. Unit 3: bond like a builder (2026-10-16)

Unit 3 of the plan. On `main` today (`a1d1998`), over all 14 models at 48
studs, smooth used 59,156 parts to the greedy stack's 21,574 (2.74 times),
37.8% of them 1 x 1s (greedy 19.5%), with 42.1% of the seams side by side
bridged (greedy 52.9%) and 25.9% of its parts weak points (greedy 18.8%).
Branch `worktree-agent-a6d1f2bc253969c28`, from `main` at `aad2371` with the
m39 release (`a1d1998`) merged.

**In short.** The hidden core is laid in 39% fewer parts, and the builds in
12% fewer at 48 studs (52,160 from 59,156) and at 24: 2.42 times the greedy
stack's at 48 (from 2.74), plain 1.84 (from 2.25). 1 x 1s are 35.1% (from
37.8%), seams bridged 44.9% (from 42.1%). Weak points rose, 27.2% of the
parts from 25.9%, though there are fewer of them. The four targets on the
bond (1.6 times the parts, 20% 1 x 1s, 60% of seams bridged, greedy's weak
points) are all missed, and measured why: three quarters of smooth's parts
are not hidden. With no hidden part at all, smooth at 48 studs would still
be 2.04 times the greedy stack's parts, 41% of them 1 x 1s. The rest holds:
smooth whole in 28 of 28 runs and plain in 27, as on `main`; likeness and
ΔE2000 unchanged (1.27 times the floor at 48 smooth); stud joints past their
working load fewer or as many on all but 4 runs (22 from 29 at 48 plain).
The bonded temple at 48 studs lost the moon on its stick, so a bonded build
that leaves a region of the model out is laid again by the colours measured
(item 5 below): the temple is `main`'s build again, and on the bench's
largest scene that doubles its time. The forty-stud bunny takes 1.03 to
1.08 times `main`'s time in three batches.

**What was wrong.** Two faults, and a limit.

1. **The hidden core was laid in colours nobody sees.** The measuring colours
   the cells two studs and plates in from the surface with the surface's
   colour, and the model's main colour beyond, so the plan took the core to
   be "one colour already". But Shapes laid a brick only where the three
   plates of a course were one colour, so wherever two colours met out of
   sight, the course was three layers of plates, cut into 1 x 1s at each
   colour's edge. The probe's forty-stud bunny, white with pink and black,
   had a hidden core of 203 bricks and 159 plates; at 48 studs, 9,059 of
   smooth's parts over the bench were hidden plates.
2. **A course of bricks was laid largest first.** The largest brick that
   fits, tried stud by stud, takes the open ground and leaves the studs
   hemmed in to 1 x 1 bricks. The plates had been laid the other way, the
   studs with the fewest free beside them first, since a bird's body showed
   why; the bricks had not.
3. **The limit: most parts show.** On `main` at 48 studs, a quarter of
   smooth's parts (14,883 of 58,916, stands left out) are plain plates and
   bricks with a part on all six sides. 37% are plates that show: the plate
   staircase under each stud's slope, rings one or two studs wide whose
   corners are 1 x 1s. 22% are the surface's own parts, a slope or tile a
   stud. Of the weak points, 54% are a part that alone holds another (29%
   a slope or tile, 25% the next plate of the staircase), which no layout of
   the core changes.

**What changed** ([shapes.gd](../src/ai/shapes.gd); Brickify's pattern asks
for it with `bond`, and a design's shapes lay as before):

1. **What shows decides a brick's colour** (`Plan.shows`, `shown_colour`,
   `full`). A plate shows where the model is not on one of its six sides. A
   course is a brick wherever its three plates are body and what shows of
   them is one colour; the brick is that colour, and a brick nothing of
   which shows is the model's main colour. A thin part's columns
   (`plain_at`) keep the old rule, so their plates still cross.
2. **A course laid fewest free studs first** (`_bonded`): each stud, those
   hemmed in first, under the first brick of the table (2 x 8 down to
   1 x 1, turned on alternate courses) that covers it in one colour where it
   shows and is sold in that colour (`_made`).
3. **Merged once stitched** (`merge`): two plain parts side by side in a
   course whose studs together are a part we lay (two 1 x 2 plates, a 2 x 2),
   and three plates of one footprint stacked (a brick), in one colour where
   they show and sold in it. A merge only joins: whatever held either part
   holds the one, so the plan is in no more pieces.
4. **A shape that is its own mirror** (a sphere, a fox) keeps its strip
   across the middle and its halves mirrored, its hidden bricks in the main
   colour: laid as the others are, a plain sphere's seams bridged fell from
   67% to 57%.
5. **A bonded build is kept only if it keeps as much of the model**
   (`Options.bond`, `build`). Where it leaves a region of the model out, it
   is laid again by the colours measured and the one that fills more of the
   model kept, the time of both counted. On the bench this lays 4 of the
   56 runs twice and keeps the unbonded build on one: the temple at 48
   studs smooth, whose moon comes back.
6. **The bench** draws a build cut in half (`pictures --cut`), its parts
   shaded apart, to see the courses inside.

**Tried and taken out.**
- *Plates laid the same way* (hidden in any colour, fewest free first): 1%
  fewer parts again, but the teapot's spout tip came apart from the spout
  and the mend took its 7 parts out.
- *Kollsker's staggering* [kollsker], each brick placed where the course
  under it bridges its joints and it bridges theirs: it changed nothing.
  With the hemmed-in studs first, only one placement of the chosen brick
  fits a stud.
- *Each course filled from the other end*, so a run's joints move: seams
  bridged moved a point either way, model by model.
- *Hidden plates in the main colour*, and *the old largest-first bricks with
  hidden bricks in the main colour*: as many parts, more 1 x 1s.
- *Laying a plan again unbonded where the stitch ran out of rounds*, keeping
  the one with fewer parts apart: on the temple at 48 studs the bonded plan
  had fewer parts apart (1,045 against 1,107) and still lost its moon to the
  mend, and the lay took twice as long.
- *Rounds that follow the work*: a round for each piece the plan began
  apart in, on top of the 96, counted in rounds, not seconds, so a model
  lays the same on a busy box and in a browser. The temple at 48 studs
  began 543 pieces apart; its stitch ran 443 rounds of the 639 and stopped
  because nothing more joined, 108 pieces still apart, in 332 s where its
  96 rounds took 30. The mend took out 143 parts, not 349, but the moon was
  among them: no way the stitch has joins it in the bonded layout.
- *What of a course holds a thin part laid as it was*, and the merge kept
  off thin parts: the moon still lost, and the toy car at 48 kept 210 more
  parts.
- *Splitting and merging about each weak point* (legolization's refinement
  [luo-slides]) was not tried: over half the weak points hold a surface
  part or the staircase's next plate alone (above).
- An avocado laid with longer bricks first came out Green where its flesh
  is Bright Green: no 1 x 8 brick is sold in Bright Green, so the colours
  pass recoloured it, and its ΔE2000 rose 0.4. Hence item 2's `_made`.

### The bench again

The same 14 models at 24 and 48 studs, smooth and plain, `main` (`a1d1998`)
laid in its own checkout and the branch in another, each in two processes;
the greedy stack laid with `main`. Both runs measured by `brickify_bench.py`.

**Bond, all 14 models.** Parts summed (stands left out of the bond figures,
counted in parts), the shares the mean of the models', as section 3 measures
them.

| Studs | Arm | Run | Parts | Times greedy's (per model, median and range) | 1x1 share | Seams bridged | Weak points |
|---|---|---|---|---|---|---|---|
| 24 | smooth | main | 12,944 | 3.26 (3.28, 2.86 to 5.27) | 43.4% | 40.2% | 33.2% |
| 24 | smooth | after | 11,353 | 2.86 (2.98, 2.16 to 4.94) | 42.4% | 44.6% | 32.8% |
| 24 | plain | main | 10,807 | 2.72 (2.73, 2.16 to 3.97) | 40.9% | 42.2% | 34.0% |
| 24 | plain | after | 9,185 | 2.31 (2.34, 1.78 to 3.70) | 39.2% | 46.4% | 35.1% |
| 24 | greedy | | 3,974 | 1.00 | 27.1% | 46.7% | 29.6% |
| 48 | smooth | main | 59,156 | 2.74 (2.87, 2.28 to 4.28) | 37.8% | 42.1% | 25.9% |
| 48 | smooth | after | 52,160 | 2.42 (2.45, 1.84 to 4.14) | 35.1% | 44.9% | 27.2% |
| 48 | plain | main | 48,598 | 2.25 (2.21, 1.63 to 3.80) | 38.0% | 47.0% | 28.3% |
| 48 | plain | after | 39,597 | 1.84 (1.89, 1.36 to 3.26) | 34.0% | 51.2% | 30.6% |
| 48 | greedy | | 21,574 | 1.00 | 19.5% | 52.9% | 18.8% |

**Each model, smooth at 48 studs.** The models with colours of their own
gain most: the Hayes bust 29% fewer parts, the avocado 25%, Bob 20%, the
milk truck 19%. The four in one colour (the armadillo, 3DBenchy, the
Stanford bunny, the teapot) change by under 4%, the armadillo by 14 parts
more: their hidden core was bricks already, and the change there is fewer
1 x 1s.

| Model | Parts, main → after (times greedy's) | 1x1 share | Seams bridged | Weak points | Joints past their load | Taken out by the mend |
|---|---|---|---|---|---|---|
| armadillo | 2,973 → 2,987 (2.86 → 2.87) | 40% → 36% | 48% → 49% | 34% → 32% | 0 → 0 | 4 → 5 |
| avocado | 4,919 → 3,671 (2.47 → 1.84) | 45% → 48% | 34% → 46% | 20% → 26% | 0 → 0 | 0 → 0 |
| 3DBenchy | 2,833 → 2,800 (2.91 → 2.88) | 33% → 30% | 49% → 48% | 25% → 24% | 0 → 0 | 0 → 0 |
| Bob | 4,329 → 3,468 (2.77 → 2.22) | 38% → 37% | 41% → 47% | 23% → 28% | 0 → 0 | 2 → 2 |
| figure | 2,695 → 2,393 (2.92 → 2.60) | 35% → 32% | 45% → 44% | 25% → 26% | 4 → 3 | 2 → 2 |
| fox | 945 → 834 (3.06 → 2.70) | 37% → 37% | 38% → 42% | 40% → 42% | 1 → 2 | 2 → 2 |
| milk truck | 4,149 → 3,348 (2.28 → 1.84) | 20% → 22% | 45% → 54% | 11% → 11% | 2 → 0 | 8 → 4 |
| temple | 10,867 → 10,867 (2.88 → 2.88), laid again unbonded | 51% → 51% | 37% → 37% | 33% → 33% | 35 → 35 | 219 → 219 |
| Hayes bust | 7,720 → 5,476 (3.19 → 2.26) | 56% → 50% | 26% → 32% | 22% → 31% | 0 → 0 | 3 → 4 |
| Bell X-1 | 650 → 630 (4.28 → 4.14) | 27% → 25% | 47% → 47% | 28% → 28% | 0 → 0 | 9 → 4 |
| Spot | 5,082 → 4,405 (2.70 → 2.34) | 37% → 34% | 47% → 49% | 21% → 24% | 0 → 0 | 0 → 0 |
| Stanford bunny | 5,122 → 5,116 (2.32 → 2.32) | 34% → 30% | 52% → 52% | 27% → 25% | 0 → 0 | 0 → 0 |
| toy car | 3,737 → 3,152 (2.87 → 2.42) | 34% → 26% | 41% → 44% | 22% → 22% | 0 → 2 | 15 → 17 |
| teapot | 3,135 → 3,013 (2.57 → 2.47) | 40% → 35% | 38% → 37% | 31% → 30% | 6 → 6 | 0 → 0 |

**Where the parts are**, smooth at 48 studs, all 14 models, stands left out:
plain plates and bricks hidden (a part on all six sides of each plate of
them) or showing, and the surface's own parts.

| | Hidden bricks | Hidden plates | Bricks that show | Plates that show | Surface parts | All |
|---|---|---|---|---|---|---|
| main | 5,824 | 9,059 | 9,387 | 21,954 | 12,692 | 58,916 |
| after | 5,513 | 3,503 | 9,490 | 20,756 | 12,658 | 51,920 |
| of them 1 x 1, main | 1,534 | 4,565 | 3,482 | 9,834 | 4,843 | 24,258 |
| of them 1 x 1, after | 1,000 | 1,539 | 2,172 | 10,431 | 4,852 | 19,994 |

**Whole, standing, and the time.**

| Run | Arm | Studs | Whole | One piece, check passes | And stands, no joint past its load | On a stand | Joints past their load | Parts | Taken out by the mend (mean) | Seconds (mean) | Seconds (most) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| main | smooth | 24 | 14/14 | 14/14 | 11/14 | 5 | 8 | 12,944 | 1.9 | 6.3 | 20 |
| after | smooth | 24 | 14/14 | 14/14 | 11/14 | 5 | 3 | 11,353 | 1.7 | 6.5 | 23 |
| main | smooth | 48 | 14/14 | 14/14 | 9/14 | 2 | 48 | 59,156 | 18.9 | 36.4 | 171 |
| after | smooth | 48 | 14/14 | 14/14 | 9/14 | 2 | 48 | 52,160 | 18.5 | 48.0 | 332 |
| main | plain | 24 | 14/14 | 14/14 | 10/14 | 5 | 18 | 10,807 | 1.2 | 4.9 | 18 |
| after | plain | 24 | 14/14 | 14/14 | 10/14 | 5 | 11 | 9,185 | 1.2 | 4.9 | 21 |
| main | plain | 48 | 13/14 | 14/14 | 9/14 | 3 | 29 | 48,598 | 20.8 | 23.2 | 111 |
| after | plain | 48 | 13/14 | 14/14 | 11/14 | 3 | 22 | 39,597 | 16.4 | 36.7 | 323 |

Every run laid the model, in one piece, its check passing, in both. The
seconds are not a fair ratio: `main` and the branch were laid two hours
apart on a box shared with other jobs (a load of 25 to 40 each time); the
bunny below is. The four runs that leave a region out (the temple at 48,
smooth and plain, the X-1 at 24 smooth, the toy car at 24 plain) are laid
twice: the temple at 48 took 332 s smooth and 323 plain, from 171 and 111.
The temple, the X-1 and the toy car are counted above from the run that
laid them again, the other eleven models from the first after run. Joints past their working
load fell on 8 runs and rose on 4 (the toy car at 48 smooth 0 to 2, the fox
at 48 smooth 1 to 2, the temple at 24 plain 3 to 5, the figure at 48 plain
3 to 4).

**Likeness and colour**, the means of every model (ΔE2000 over the 10 with
colours of their own).

| Studs | Arm | Run | IoU | Chamfer (studs) | Lost95 | Added95 | F@0.5 | Normal (°) | ΔE2000 | Times the floor |
|---|---|---|---|---|---|---|---|---|---|---|
| 24 | smooth | main | 0.877 | 0.235 | 0.43 | 0.78 | 0.916 | 41.0 | 11.07 | 1.49 |
| 24 | smooth | after | 0.877 | 0.236 | 0.43 | 0.78 | 0.915 | 41.1 | 11.07 | 1.49 |
| 24 | plain | main | 0.877 | 0.235 | 0.42 | 0.74 | 0.928 | 41.8 | 10.77 | 1.45 |
| 24 | plain | after | 0.876 | 0.238 | 0.42 | 0.75 | 0.926 | 41.8 | 10.77 | 1.45 |
| 48 | smooth | main | 0.927 | 0.264 | 0.47 | 0.98 | 0.906 | 37.4 | 9.46 | 1.27 |
| 48 | smooth | after | 0.927 | 0.263 | 0.47 | 0.98 | 0.906 | 37.3 | 9.47 | 1.27 |
| 48 | plain | main | 0.926 | 0.267 | 0.54 | 0.93 | 0.928 | 38.5 | 9.11 | 1.23 |
| 48 | plain | after | 0.927 | 0.265 | 0.53 | 0.93 | 0.929 | 38.3 | 9.08 | 1.22 |

The temple at 48 smooth is `main`'s build part for part, its moon on its
stick (lost95 0.817 studs, measured again). Model by model, ΔE2000 is
within 0.1 of `main`'s on every coloured run but three: the toy car at 48
(13.19 from 12.98 smooth, 12.07 from 11.86 plain) and the avocado at 48
plain, better (8.66 from 8.96).

**Where the time goes**, the forty-stud bunny laid three times by `main`
and by the branch side by side, twice in turn (medians of the six,
seconds):

| | Total | Measure | Lay (core, stitch, merge) | Check |
|---|---|---|---|---|
| main | 9.53 (8.68 to 10.36) | 1.05 | 5.56 (3.11, 2.16, —) | 2.86 |
| branch | 9.98 (8.87 to 10.80) | 1.08 | 5.74 (3.32, 1.96, 0.07) | 3.12 |

1.05 times `main`'s time, the ranges overlapping; in an earlier batch on a
calmer box, 5.87 s against 5.70 (1.03); after the last commit, which lays
the bunny the same, three each side by side, 6.93 s against 6.40 (1.08). The core's lay is 0.2 s more (what
shows is asked of every plate), the stitch 0.2 s less, the merge 0.07 s;
the check 0.26 s more, on 35 fewer parts.

**What the numbers say.**
1. **The hidden core is bricks.** At 48 studs smooth its plates fell from
   9,059 to 3,503 and its parts from 14,883 to 9,016, 39% fewer; over the
   whole build, 12% fewer parts (6,996), 12% at 24 studs. Plain, whose core
   is a larger share, 19% and 15%. The temple at 48 smooth, laid again
   unbonded, keeps none of it.
2. **The targets were set on the core, and the parts are in the surface.**
   Parts are 2.42 times the greedy stack's at 48 studs smooth (target 1.6)
   and 1.84 plain; laid plain, three models reach it (the milk truck 1.36,
   the avocado 1.48, Spot 1.60), and none smooth (the nearest 1.84). 1 x 1s
   are 35.1% (target 20%): of the 19,994 left at 48 smooth, 10,431 are plates
   of the staircase and 4,852 slopes and tiles a stud wide. Seams bridged
   44.9% (target 60%), weak points 27.2% (target greedy's 18.8%), the share
   up because the parts fell faster than the weak points did.
3. **It stands as well or better.** Stud joints past their working load fell
   from 29 to 22 at 48 studs plain, 8 to 3 and 18 to 11 at 24, and stayed 48
   at 48 smooth (35 of them the temple's, `main`'s build); standing runs are
   as many or more (plain at 48, 11 of 14 from 9).
4. **Likeness, colour and the whole model are unchanged.** Smooth is whole
   in 28 of 28 runs and plain in 27; IoU within 0.012 of `main`'s on every
   run, Chamfer within 0.03 studs, lost95 within 0.05 (the largest each the
   temple laid plain, or the Hayes bust at 24); ΔE2000 within 0.1 but for
   the toy car at 48 (0.2 worse) and the avocado plain at 48 (0.3 better).
5. **Time**: the bunny takes 1.03 to 1.08 times `main`'s time in three
   batches. The four runs that leave a region out are laid twice; the
   temple at 48 studs, the bench's largest, takes about twice as long.

Spot at 48 studs (Keenan Crane, CC0): from outside, the same build, its
patches where they were, in 4,405 parts from 5,082 (smooth) and 3,008 from
3,910 (plain).

![Spot at 48 studs: the model, then smooth and plain before and after](brickify/unit3-spot-48.jpg)

The milk truck at 48 studs (Cesium, CC-BY 4.0), cut in half across its
length and seen nearly head on, each part a shade apart (`pictures --cut`):
before, the core's courses are bands of plates; after, long bricks.

![The milk truck at 48 studs cut in half: the model, then smooth before and after](brickify/unit3-milk-truck-48-cut.jpg)

The temple at 48 studs (Objaverse, CC-BY 4.0): laid bonded, smooth lost
the moon on its stick; laid again by the colours measured, it keeps it, as
`main` does. Plain loses it before and after.

![The temple at 48 studs: the model, then smooth and plain before and after](brickify/unit3-objaverse-48.jpg)

### Proof

- `brickify_probe` (headless): all 66 checks pass, six of them new, in a
  section "bonded as a builder bonds". A block four studs square and six
  plates tall, red only where nothing shows, is two courses of white bricks,
  4 parts (by the colours measured, 15). Three 2 x 4 plates stacked merge
  into a 2 x 4 brick and two 1 x 2 plates side by side into a 2 x 2. The
  forty-stud bunny's hidden core is 280 bricks and 118 plates (on `main`, 203
  and 159). And the sphere, the plain sphere and the forty-stud bunny each
  in fewer parts and fewer 1 x 1s than on `main`, seams bridged and weak
  points within two points of `main`'s: 1,548 parts from 1,606, 1,218 from
  1,266, 2,027 from 2,062; weak points 32.0% against 30.9%, 36.9% against
  36.3%, 30.2% against 31.2%. Measured as the bench measures them (`_bond`).
- `brickify_ui_probe` in a window on the GPU: all pass; the bunny lands as
  1,214 parts and the hollow sphere as 1,097 (1,177 in unit 2b's run).
- `shapes_probe` (78): all pass. A design's shapes do not ask for `bond`,
  so they lay as they did.
- `featuremap affected` over this branch's own commits names only
  `lib:brickify`.
- `tools/web/brickify_flow.mjs` (`brickify`, `brickify_fox` in the preview
  checks) needs a preview, and was not run.

### What is left

- **Parts and 1 x 1s are in the surface now.** At 48 studs smooth, 39% of
  the parts are plates that show, the staircase under each stud's slope,
  and half of them are 1 x 1s; 25% are the surface's own parts, a slope or
  tile a stud. Unit 4 (fit the surface by distance) is where they fall:
  longer slopes over a run of studs, and a slope two or three plates tall
  where the staircase now steps a plate at a time.
- **Weak points**: most hold a surface part or the staircase's next plate
  alone. A slope that stands on two parts, or a staircase plate that reaches
  under the next stud, would take them out; the core cannot.
- **The temple at 48 studs**: bonded, its stitch cannot join the moon on
  its stick, with 96 rounds or 443, and plain loses it either way. Laying
  it twice keeps the moon but doubles the time of the bench's largest
  scene; joining a piece a round is the limit (unit 2b's "what is left").
- **Seams bridged** rose 3 to 4 points, short of 60%. With the hemmed-in
  studs first, a course has one placement for each brick; a stagger needs
  the choice made over the whole course (Kollsker's lookahead), not stud by
  stud.
- **Mirror shapes** keep the old courses, and so fewer of the gains.

## 9. Unit 4: fit the surface by distance (2026-10-17)

Unit 4 of the plan. On `main` today (`d55251d`), smooth is no nearer the
model than plain (Chamfer 0.263 against 0.265 studs at 48 studs) and turns
from it about as much (normal error 37.3° against 38.3°): each stud's
slope is chosen by a flag that says whether the model is flat or curved
there, against the height of the stud's middle in whole plates. Branch
`worktree-agent-a1f62b437d9f19743`, from `main` at `5e082bd` with the m43
and m44 releases (`d55251d`) merged.

**In short.** The bar is missed by far. Smooth is now 4.6% nearer the model
than plain at 48 studs and 2.5% at 24 (the bar: 20%), and turns from it
3.8% and 2.6% less (the bar: 30%); it is further from the model or turned
more than plain on 13 of the 28 runs, from 21. Half of what the bench sees
of a model faces out, within 30 degrees of level, and there no part this
unit lays reaches: smooth and plain turn from it by the same 36°. Were
every surface facing up laid perfectly, the normal error at 48 studs would
still be about 29°, 24% under plain's. What did change: the surface parts
are chosen by how near they lay the model, a quarter fewer of them at 48
studs (3,430 from 4,492), a quarter fewer cheese slopes, every one in a
colour it is sold in, and ΔE2000 at 48 studs 1.23 times the floor from 1.27.
The rest holds: smooth whole in 28 of 28 and the temple's moon kept, every
run one piece with its check passing, standing in 24 of 28 from 20, the
bond's figures within a point and a half of unit 3's, the stops.

**Where the error is.** The model's visible points sorted by which way
their surface faces (`brickify_bench.py faces`, the means of the 14
models): normal error in degrees, and the distance from the model to the
build in studs.

| 48 studs | Up | Up and out | Out | Down and out | Down |
|---|---|---|---|---|---|
| Share of what is seen | 8% | 16% | 53% | 13% | 10% |
| Plain, normal | 27.6 | 47.9 | 35.4 | 50.2 | 35.5 |
| Smooth before, normal | 21.1 | 38.9 | 36.6 | 48.0 | 38.0 |
| Smooth after, normal | 20.5 | 38.1 | 36.4 | 48.9 | 35.2 |
| Plain, distance | 0.15 | 0.17 | 0.30 | 0.19 | 0.16 |
| Smooth before, distance | 0.16 | 0.19 | 0.24 | 0.21 | 0.17 |
| Smooth after, distance | 0.14 | 0.16 | 0.24 | 0.19 | 0.16 |

At 24 studs the shares are the same and the out faces' normal error 40.4°
after, 40.5° before, 39.8° plain. The slopes and tiles do their work on
the quarter that faces up; the sides are one-stud staircases in every arm,
and the overhangs' inverted slopes turn from the model by 48° to 51°
whichever way they are chosen.

**What changed** ([shapes.gd](../src/ai/shapes.gd),
[brickify.gd](../src/assembly/brickify.gd); a design's shapes lay as
before):

1. **The model's own surface at thirds of a stud** (`Grid.fine`). Brickify
   already casts a ray up through every third of a stud; each stud now
   hands Shapes the nine heights where those rays leave the model nearest
   its top (or enter it nearest its foot), in plates, not rounded.
2. **Each surface part read off its own mesh** (`Plan.SLOPES` and
   `Plan.INVERTED`, the last column): its top at each third of a stud along
   its fall, studs and all. The heights written by hand for the stud's
   middle were a plate out in places: the curved 4 x 1 is 2.9 plates over
   its second stud, not 2.2, and an inverted slope's deep end is hollow.
3. **Fitted by distance** (`Plan._fit_near`). At each place a slope could
   start, every slope, curved slope and inverted one, in every turn and at
   every height that stands on the shape, is laid against the model's
   surface at the thirds of a stud it covers: how far its surface is from
   the model's, in studs, and how far it turns from it, at 0.004 studs a
   degree. The nearest is kept, or the longest within 0.12 studs of it, and
   only if it is nearer than the plates it would take the place of. The flag
   is not asked.
4. **Only in a colour it is sold in** (unit 3's `_made`, asked of each
   surface part as it is fitted): a slope not made in the colour it shows
   is not laid there. It used to be laid and recoloured after, the nearest
   colour it is made in: a grey hull's inverted slopes came out Sand Green.
5. **The angles it lacked**: the 65 degree slope 2 x 1 x 2 (60481a) and
   2 x 2 x 2 (3678b), and the curved top 1 x 3 x 2 (33243), each fitted
   only this way.
6. **A build that leaves a region out** is laid again as `main` lays it,
   unbonded and its slopes by the flag (`Options.near`), and the fuller
   kept (unit 3's rule, a step further). Fitted by distance, the temple at
   48 studs lost its moon bonded and again unbonded (Chamfer 0.61 studs
   from 0.39); now it is `main`'s build, as in unit 3.

**Tried and taken out.** Measured on Spot and the Stanford bunny at 48
studs (200 x 200 views, the means of the two), and the probe's own sphere
and forty-stud bunny; the bench's figures above are the final build's.

| On Spot and the bunny at 48 | Normal (°) | Chamfer (studs) | Seams bridged | Probe's sphere: seams bridged (`main` 53.9%) |
|---|---|---|---|---|
| `main` | 40.0 | 0.229 | 50.5% | |
| Fitted by distance, longer preferred by 0.10 studs | 39.7 | 0.214 | 51.4% | 53.1% |
| And the 65 degree slopes, by 0.12 (the final build) | 39.6 | 0.213 | 51.3% | 52.9% |
| And the 75 degree slopes, by 0.10 | 39.1 | 0.211 | 48.8% | 49.3% |
| And stacked as a roof is, by 0.10 | 38.1 | 0.206 | 45.5% | 48.4% (the brick-tall slopes alone stacked) |

- *Stacked as a roof is*: a straight slope's flat top under the last stud
  of the slope above, so a flank is one face and not a stud flat and a stud
  sloped all the way down; under an overhang, the next inverted slope out
  on the last stud of the one deeper. The nearest of all, but the slope
  underneath takes the place of the core's plates that bridged its
  neighbours: the probe's sphere took 1,697 parts to `main`'s 1,606, and
  the forty-stud bunny's hidden plates rose from 98 to 145. Without
  stacking, a 65 degree slope is a stud flat and a stud at 65 degrees, and
  on a face falling five plates a stud all the way down nothing beats the
  plates; it is laid where a flank's edge steps down a plate and then falls
  (128 times at 48 studs).
- *75 degree slopes* (4460b, and 2449 inverted), three bricks tall on a
  stud: nothing beside them is bridged to them. The sphere's seams bridged
  fell to 49.3% and the forty-stud bunny's to 47.3% (`main` 49.7%). The top
  one was hardly laid unless stacked; the inverted one 50 to 75 times a
  model, and the overhangs turned from the model no less.
- *Preferring longer* by 0.04 studs: the bunny at 48 studs had 276 cheese
  slopes 1 x 1 (`main` 320); by 0.10, 201, as near. At 0.10 the probe's sphere took 5 parts
  more than `main`'s; at 0.15 and 0.20 a point fewer of its seams were
  bridged than `main`'s, and fewer of its tops curved. 0.12 holds both.
- *Twice the weight on turning* (0.008 studs a degree): within 0.2° and
  0.002 studs of 0.004.
- *A slope only where it beats the plates by 0.02 studs*: the same sphere,
  5 parts too many.
- *A straight slope's flat top flush with the stud above it* (a slope
  starting on the plateau's edge, not the first stud lower): a stud on
  top where there was a tile; Spot and the bunny turned 0.1° more.

**Not done.** Double curves (93273, 1762), round 2 x 2 bricks and domes
(3941, 30367), wedge slopes (43720, 43721, 42862) and quarter tiles were on
the list. A double curve falls both ways, so Shapes reads no fall off its
mesh and has no turn to lay it in; a round brick or a dome caps a round
column, not a fall; a wedge slope falls across the diagonal. Each needs a
fit of its own, in two directions, and none was started.

### The bench again

The same 14 models at 24 and 48 studs, smooth and plain, `main`
(`d55251d`) laid in its own checkout and the branch in this one, each in
two processes, the box calm (a load of 2 to 24), both measured by
`brickify_bench.py`.

**Likeness**, the means of every model.

| Studs | Run | Chamfer, smooth | Chamfer, plain | Smooth against plain | Normal, smooth (°) | Normal, plain (°) | Smooth against plain | IoU, smooth | F@0.5, smooth |
|---|---|---|---|---|---|---|---|---|---|
| 24 | `main` | 0.236 | 0.238 | −0.7% | 41.0 | 41.8 | −1.9% | 0.877 | 0.915 |
| 24 | after | 0.232 | 0.238 | −2.5% | 40.7 | 41.8 | −2.6% | 0.879 | 0.919 |
| 48 | `main` | 0.263 | 0.265 | −0.7% | 37.3 | 38.3 | −2.6% | 0.927 | 0.906 |
| 48 | after | 0.253 | 0.265 | −4.6% | 36.9 | 38.3 | −3.8% | 0.931 | 0.913 |
| | the bar | | | −20% | | | −30% | | |

Plain lays no surface part and is the same build before and after. Smooth
is nearer the model than before on 21 of the 28 runs and turns less on 20;
Bob at 48 turns 1.3° more. It is still further from the model, or turned
more, than plain on 13: the avocado, 3DBenchy, the fox and the milk truck
at both sizes, the figure and the teapot at 24, and the Hayes bust, Spot
and the toy car at 48 (Spot 0.203 against 0.201 studs). The most is 0.03
studs (the avocado and the milk truck at 48) and 3° (the milk truck at 24,
whose flat roof and sides plain lays as well).

**Whole, standing, the bond, colour.**

| Studs | Run | Whole | Standing, no joint past its load | Joints past their load | Parts | Times greedy's | 1x1 share | Seams bridged | Weak points | ΔE2000 | Times the floor |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 24 | `main` | 14/14 | 11/14 | 3 | 11,353 | 2.86 | 42.4% | 44.6% | 32.8% | 11.07 | 1.49 |
| 24 | after | 14/14 | 14/14 | 0 | 10,975 | 2.76 | 40.7% | 43.3% | 33.0% | 11.04 | 1.49 |
| 48 | `main` | 14/14 | 9/14 | 48 | 52,160 | 2.42 | 35.1% | 44.9% | 27.2% | 9.47 | 1.27 |
| 48 | after | 14/14 | 10/14 | 42 | 51,531 | 2.39 | 34.1% | 45.4% | 27.8% | 9.17 | 1.23 |

Every run is laid, in one piece, its check passing; plain is whole in 27
of 28 as before (the temple at 48 loses its moon). The temple at 48 smooth
is `main`'s build part for part, its 35 joints past their load with it.

**The surface parts**, all 14 models at 48 studs, smooth (24 studs in
brackets).

| Part | `main` | After |
|---|---|---|
| 65° 2 x 1 x 2 and 2 x 2 x 2 (60481a, 3678b) | 0 (0) | 128 (42) |
| Curved top 1 x 3 x 2 (33243) | 0 (0) | 16 (9) |
| 45°, 33° and 18° slopes | 407 (51) | 322 (68) |
| Curved slopes, 2, 3 and 4 long | 316 (30) | 570 (95) |
| Cheese slopes 1 x 1 and 1 x 2 | 2,959 (880) | 2,174 (473) |
| Inverted slopes | 810 (111) | 220 (30) |
| All surface slopes | 4,492 (1,072) | 3,430 (717) |

The inverted slopes that went were further from the model than the plates,
or not made in the colour they show: 4287a is sold in 7 of the palette's
41 colours, none of them white, grey or black.

**Time.** The forty-stud bunny laid three times by `main` and by the
branch side by side, twice in turn (`brickify_phases.gd`, medians of the
six): 5.41 s for `main` (5.25 to 5.73) and 5.12 s for the branch (5.00 to
5.42), 0.95 times. The fit takes 0.07 s where the flag took 0.03; the
stitch is 0.2 s quicker on 84 fewer parts (1,943 from 2,027). On the
bench, smooth averaged 38 s at 48 studs from 52 and 4.2 s at 24 from 6.8,
`main` and the branch an hour apart on a box at a load of 2 to 24: read
the bunny's ratio, not these.

**Pictures.** Spot, 3DBenchy, Bob, the avocado, the milk truck and the
Stanford bunny at 48 studs, drawn on the GPU by the app's own camera
(`bench_views.gd`), `main` beside the branch (in
`bench/results/brickify5-2026-10-17/renders`, not committed). Spot's back
and Bob's tube read rounder: curved slopes two and three studs long where
cheese slopes stepped a plate a stud. The pieces in a colour the model
does not have are gone: Spot's tan at the chest and legs, the avocado's
dark red under its seed and olive under its foot, 3DBenchy's Sand Green
under its bow, each an inverted slope recoloured to one it is sold in.
Under 3DBenchy's bow there are plain plates there now, and a pillar of
1 x 1 bricks to the ground props them, where the slopes had no joint past
their load. The sides are the staircases they were. The milk truck is the
same build but for its bonnet's front edge.

Spot at 48 studs (Keenan Crane, CC0), the model, then smooth before and
after:

![Spot at 48 studs: the model, then smooth before and after](brickify/unit4-spot-48.jpg)

3DBenchy at 48 studs (Creative Tools, CC0): no Sand Green under the bow,
and the pillar that props it.

![3DBenchy at 48 studs: the model, then smooth before and after](brickify/unit4-benchy-48.jpg)

### Proof

- `brickify_probe` (headless): all 73 checks pass, seven of them new, in a
  section "the surface fitted by distance": every one of the 1,379 slopes
  laid in the probe's builds is sold in its colour; a ledge whose edge
  steps down a plate and then falls 65 degrees over a stud is laid with
  65 degree slopes; a ramp at 18 degrees in slopes three and four studs
  long (24 of them), not a cheese slope. Unit 3's bond checks hold: the
  sphere in 1,589 parts (`main` 1,606), 52.9% of its seams bridged
  (53.9%), 30.9% weak points (30.9%); the forty-stud bunny's hidden core
  242 bricks and 98 plates.
- `shapes_probe`: all pass; a design's shapes do not hand Shapes a model's
  surface, so they keep the flag and lay as they did.
- `brickify_ui_probe` in a window on the GPU: all pass; the bunny lands as
  1,214 parts and the hollow sphere as 1,058.
- `quit_probe --only=brickify`: the app gone 0.4 s after the window closed
  mid-run. The fit asks the run's stop every 256 studs.
- `featuremap affected` names `lib:brickify` and the bench
  (`brickify_bench.py faces`, run on both runs above; `pyright` clean).
- `tools/web/brickify_flow.mjs` (`brickify`, `brickify_fox` in the preview
  checks), on a local export (`tools/export.sh web`, `tools/web/serve.py`),
  not a preview: both pass, the bunny landing as 6,028 parts and the fox as
  1,926. Neither ran at the size it typed: the box took 30 and 24 as 64
  studs, so the fox stood on its own and its "stand" passed on "stands". On
  `main`'s own export the fox flow does the same (1,953 parts at 64 studs):
  the flow's typing, not this unit.

### What is left

- **The sides.** Half of what the bench sees faces out, and both arms turn
  from it by 36° at 48 studs; the bar's 30% cannot be had from the top.
  Unit 5 (SNOT) is there: a flank in plates and tiles turned to face it.
- **The overhangs** turn from the model by 48° to 51° with inverted slopes
  or without. Most inverted slopes are sold in few colours, and the 75
  degree one costs the bond.
- **Stacked slopes** were the nearest of all and are out for the bond. A
  stack whose lower slope stands on a plate reaching under its neighbours
  would keep both; the core is laid after the surface and does not know to.
- **Plan diagonals**: every slope falls along x or z. A flank facing 45
  degrees between them is laid as two staircases at right angles; corner
  and wedge slopes would follow it.

## 10. Unit 5: steep sides on their sides (2026-10-17)

Unit 5 of the plan. On `main` today (`d24d4d6`), a side steeper than 60
degrees is laid upright in every arm: a staircase a stud a step, its studs
up, with tiles on studs-sideways panels only where a flank is flat. Those
steep faces are 53% of what the bench sees, and at 48 studs smooth turns
from them by 36.4°. Branch `worktree-agent-a3af909f3f0a35703`, from `main`
at `c7ebe80` with the m52 to m54 releases (`d24d4d6`) merged.

**In short.** The bar is missed by far. Steep faces turn from the model
4.1% less at 48 studs (34.9° from 36.4°) and 3.0% less at 24 (39.2° from
40.4°); the bar was 30%. Seen from the four sides, the build is no nearer
the model: Hausdorff95 0.86 studs from 0.84 at 48 and 0.74 from 0.73 at 24,
down on 3 of the 14 models at 48, up on 5. What turning does where it
reaches: 30% of the steep faces at 48 studs are now nearest a part on its
side, and there they turn from the model by 29.0°, where the rest, upright,
turn 38.7°. Everything units 3 and 4 made true holds: every run whole (28
of 28, the temple's moon kept), every run one piece with its check
passing, standing in 24 of 28 as before, ΔE2000 within 0.06, every slope
in a colour it is sold in, the stops. Parts are 8.1% more at 48 studs and
6.5% at 24 (the bar: 15%). The forty-stud bunny takes 1.06 times `main`'s
time.

**Why a staircase on its side is no better.** A staircase's faces point
along the axes whatever the size of its steps, so a side laid as plates on
their sides, two fifths of a stud a step, turns from the model as much as
the same side in studs: on a wall leaning 20 degrees, both are, by area,
73% faces 20 degrees off and 27% faces 70 degrees off. Only parts that tilt
(slopes, curved slopes, a tile turned to face the side) take the error
down, and on its side a cube's surface is a top 0 to 45 degrees off its
face, where unit 4 found slopes leave 20° to 38°. What the smaller step
does change is the distance.

**What changed** ([brickify.gd](../src/assembly/brickify.gd),
[shapes.gd](../src/ai/shapes.gd); a design's shapes lay as before):

1. **The cubes** (`Brickify._cubes`). The model's triangles, each cut into
   pieces a stud or less across, are summed into the cubes they lie in, two
   studs by five plates by two studs (40 LDU every way, as Lambrecht's are
   [lambrecht]), by area and the way each faces, half a stud inside the
   surface. A cube faces out where the sum is within 21 degrees of level (a
   side steeper than 69 degrees), covers a square stud or more and mostly
   agrees; its way out is x or z, whichever the sum leans to more.
2. **A shell for each depth** (`Plan._cube_shells`, `_cube_shell`). The
   cubes facing one way at one depth are one shell, laid as a design's
   curved side is (`lay_shell`): a plan of its own, a stud along the side by
   a plate out by a row down, its parts then turned so their up points out.
   A cube goes in where it is the side's outermost (where the model reaches
   into the cube past it, that one is taken instead), the core is behind it
   two studs deep, it has four of the model's plates or more, and no cap or
   ledge of the core a plate or two thick stands on it or hangs from it.
3. **Held by side studs, first tier only** (`Plan._anchored`, as a design's
   shell is held). In the core's wall behind each cube's top row, a 1 x 4,
   1 x 2 or 1 x 1 brick with studs on its side (30414, 11211, 87087), its
   stud at the row's middle. Every joint is a stud in a plate's underside.
4. **Fitted by distance on its side** (`Brickify.Grid.side`). Rays are cast
   across the model along x and along z through every third of a stud, as
   they are cast up; each shell fits its slopes, curved slopes and tiles by
   how near they lay its side (unit 4's `_fit_near`), and one on the core's
   face only where a side stud grips it.
5. **Kept where held** (`CUBE_KEEPS`, `_give_back`). Each shell is tried
   before the core is laid. A cube its kept parts cover under 60% of goes
   back to the core and the shell is cut again; then what of a kept cube no
   part of the shell reaches, in that row and lane at any depth, goes back
   too, and the core lays it upright. Laid after the core where the core kept
   every side stud, the shell is the one tried, not laid again.
6. **Nothing in the way** (`Plan.cut_off`, `_stands_at`, `lay_shell`). A
   piece of the core of 16 parts or fewer that a shell cuts off is taken out
   before the check, as the mend would take it out, so the check is asked
   once; one whose every part touches a shell goes before the stitch, which
   on a bunny at 48 studs tried 86 joins for them where it had tried 27. No
   slope of the core is laid under a shell, where its studs ran into the
   plate on its side over it, and nothing of a shell over a side-stud
   brick's top studs.
7. **Laid again without** (`Options.snot`). A build with its sides turned
   that leaves a region of the model out is laid again with them upright,
   which is unit 4's build, and that lays itself again unbonded and by the
   flag where it too leaves a region out (unit 3's rule): the fuller kept,
   the time of each counted. A blue bunny, laid straight to unbonded and by
   the flag, came back with inverted slopes no one sells in blue; checking
   the colour on the flag's path instead changed the temple's fallback, and
   it lost its moon.
8. **The bench** (`faces`): the steep faces split by whether the part
   nearest each lies on its side, and the Hausdorff95 seen from the four
   sides alone.

**Tried and taken out.** Spot and the Stanford bunny at 48 studs, and in
brackets the milk truck at 24 and 48: the steep faces' normal error, the
side views' Hausdorff95, and the parts. Each row against the one it names.

| Spot, Stanford bunny at 48 (milk truck at 24, 48) | Steep faces (°) | Sides, Hausdorff95 (studs) | Parts |
|---|---|---|---|
| `main` | 38.6, 40.0 (18.3, 19.3) | 0.54, 0.55 (0.48, 0.65) | 4,227, 5,137 (805, 3,117) |
| A first build, a shell's slopes by the flag | 35.8, 39.0 | 0.56, 0.58 | 4,839, 5,968 |
| The same, its slopes fitted by distance | 34.8, 38.0 | 0.53, 0.58 | 4,811, 6,040 |
| Later rules: from 60 degrees, a cap of one plate turned, bonded on its side (A) | 35.9, 38.0 | 0.56, 0.59 | 4,783, 5,998 |
| A, but a side square to x or z left upright | 36.8, 38.6 | 0.56, 0.59 | 4,779, 6,091 |
| that, and no cube moved out to the side's outermost | 37.6, 38.6 | 0.56, 0.59 | 4,662, 6,057 |
| that, measured a quarter stud inside, not half | 37.1, 39.0 | 0.56, 0.59 | 4,788, 6,013 |
| A, a cap of one plate left upright (kept) | 34.5, 38.2 | 0.55, 0.58 | 4,845, 5,942 |
| A, not bonded or merged on its side (kept) | 35.0, 37.8 | 0.54, 0.58 | 4,761, 6,020 |
| A, from 69 degrees (kept) | 35.1, 38.1 | 0.53, 0.57 | 4,806, 6,001 |
| A, nothing cut off taken out before the check | 35.9, 37.9 | 0.55, 0.58 | 4,788, 6,006, the mend taking out 12 and 4 in 43 s and 70 s, from 9 and 2 in 23 s and 48 s |
| The kept rules together (B) | 35.1, 38.0 (13.3, 14.4) | 0.53, 0.57 (1.02, 0.63) | 4,785, 5,982 (952, 3,688) |
| B, a cube kept only where 90% covered | 35.7, 38.5 (13.2, 16.2) | 0.52, 0.55 (0.49, 0.65) | 4,701, 5,680 (982, 3,456) |
| B, what no part reaches given back (kept) | 35.2, 37.9 (11.3, 13.6) | 0.52, 0.55 (0.48, 0.52) | 4,857, 6,068 (1,003, 3,684) |
| that, and 80% covered | 35.5, 38.9 (12.5, 13.5) | 0.52, 0.54 (0.49, 0.51) | 4,762, 5,712 (1,021, 3,685) |

- *Square sides upright*: a side within 10 degrees of facing along x or z
  is flat laid upright, but Spot's flanks turned 0.9° more left so.
- *A cap of one plate turned*: the tile over the shell's edge is held by
  nothing and goes with what is cut off; Spot turned 1.4° more for it.
- *Bonded and merged on its side*, as the core is: more parts and a turn
  more, not fewer.
- *From 60 degrees*: between 60 and 69 the 65 degree slopes laid upright
  do as well (unit 4); turned, the sides stood further off.
- *What no part reaches left out*: the milk truck's flat side had holes to
  the core a stud in, and its side views' Hausdorff95 at 24 studs went from
  0.48 to 1.02. Given back first, a 1 x 4 with studs on its side ran into
  the plates given back in front of its open studs, and the bunny lost 16
  parts to the mend: the rows and lanes with a side stud are the shell's.

**Where the error is now**, the means of the 14 models (`faces`):

| Studs | Run | Steep faces (°) | Of them nearest a part on its side | There (°) | The rest (°) | Steep faces' distance (studs) |
|---|---|---|---|---|---|---|
| 24 | `main` | 40.4 | 6% | 41.1 | 40.0 | 0.220 |
| 24 | after | 39.2 | 15% | 32.6 | 41.1 | 0.225 |
| 48 | `main` | 36.4 | 13% | 36.3 | 36.5 | 0.241 |
| 48 | after | 34.9 | 30% | 29.0 | 38.7 | 0.228 |

On `main` the parts on their sides are the panels' tiles on flat flanks.
Turned, a cube's side turns from the model 10° less than the upright rest;
but 70% of the steep faces are still nearest an upright part. Some lie in
no cube that faces out (its surface mixed, or under a square stud), and
about half the cubes that do are left upright (`Shapes.last["cubes"]`: on
Spot at 48 studs 279 of 519 turned; left upright, counted each time a
shell is cut, 110 under or over a cap or ledge of the core, 56 with the
model past them, 37 with too little of it, 36 their shell did not cover,
27 no side stud held). The faces left upright are the harder ones, 38.7°
where all of them were 36.5°.

### The bench again

The same 14 models at 24 and 48 studs, smooth, `main` (`d24d4d6`) laid in
its own checkout and the branch (`ea6dc87`; the stops added since change
nothing laid) in another, each half of the models a process; the greedy
stack laid with `main`; both measured by `brickify_bench.py`. Plain lays
no part on its side and is `main`'s build.

**Likeness**, the means of every model.

| Studs | Run | Steep faces (°) | Sides, Hausdorff95 (studs) | Normal, all (°) | Hausdorff95 (studs) | Chamfer (studs) | IoU |
|---|---|---|---|---|---|---|---|
| 24 | `main` | 40.4 | 0.73 | 40.7 | 0.77 | 0.232 | 0.879 |
| 24 | after | 39.2 | 0.74 | 39.9 | 0.78 | 0.235 | 0.879 |
| 48 | `main` | 36.4 | 0.84 | 36.9 | 0.96 | 0.253 | 0.931 |
| 48 | after | 34.9 | 0.86 | 36.1 | 0.94 | 0.244 | 0.932 |
| | the bar | −30% | lower | | | | |

Model by model at 48 studs, the steep faces turn less on 11 of 14: the milk
truck 13.5° from 19.3°, the fox 31.4° from 36.1°, Spot 35.0° from 38.6°, the
Stanford bunny 37.7° from 40.0°, Bob 40.5° from 42.7°; more on the figure
(32.1° from 31.3°) and the Bell X-1 (35.1° from 34.4°); the temple is
`main`'s build. The side views are nearer on the milk truck (0.54 from 0.65
studs), Spot (0.51 from 0.54) and Bob, and further on the Bell X-1 (1.90
from 1.54: 16 parts of props to the ground where `main` had 10, each a
pillar the model does not have), the figure (0.76 from 0.71), the fox (0.54
from 0.50), and the avocado and the toy car by 0.01.

**Whole, standing, the bond, colour.**

| Studs | Run | Whole | One piece, passes | Standing, no joint past its load | Joints past their load | Parts | Times greedy's (median) | On their sides | 1x1 share | Seams bridged | Weak points | ΔE2000 | Times the floor |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 24 | `main` | 14/14 | 14/14 | 14/14 | 0 | 10,975 | 2.76 (2.93) | 209 | 40.7% | 43.3% | 33.0% | 11.04 | 1.48 |
| 24 | after | 14/14 | 14/14 | 14/14 | 0 | 11,685 | 2.94 (3.09) | 1,112 | 39.2% | 40.9% | 31.3% | 11.06 | 1.49 |
| 48 | `main` | 14/14 | 14/14 | 10/14 | 42 | 51,531 | 2.39 (2.45) | 1,626 | 34.1% | 45.4% | 27.8% | 9.17 | 1.23 |
| 48 | after | 14/14 | 14/14 | 10/14 | 47 | 55,696 | 2.58 (2.71) | 5,949 | 32.9% | 38.9% | 25.4% | 9.23 | 1.24 |

Parts are 6.5% and 8.1% more (the bar: 15%); model by model up to 24%
(the milk truck at 24, 805 to 1,001), and at 48 studs the milk truck 18%,
the Stanford bunny and the fox 16%, Spot 14%. Seams
bridged and weak points read the parts' boxes on the stud grid, and a plate
on its side is two fifths of a stud thick: it falls between the grid's
cells, counts as no seam and is no one's weak point. So both fall, and
neither says the bond is better: each cube's shell hangs on the side studs
of one row, and every such brick is a joint the shell's parts all hang
from. Balance does not model side studs either ("no stability solver models
side studs" [stablelego]): stud joints past their load are 47 at 48 studs
from 42 (the toy car 6 from none, the fox 4 from 2, the figure 2 from 4,
Bob none from 1, the temple's 35 as on `main`), and the props under such
joints more (the Bell X-1 16 parts from 10).

**Time.** The forty-stud bunny laid three times by `main` and by the branch
side by side, twice in turn (`brickify_phases.gd`, medians of the six):
8.27 s for `main` (6.12 to 9.10) and 8.76 s for the branch (5.46 to 9.45),
1.06 times, in 2,146 parts from 1,943. The shells take 0.46 s, the check
0.7 s less. On the bench, the temple at 48 studs is laid three times (with
its sides turned it loses its moon; upright, by unit 4's rules, again; then
unbonded and by the flag it keeps it) and took 538 s where `main` took 267;
the bench's means, the box at a load of 10 to 35, are not a fair ratio.

**Pictures.** Spot, the Stanford bunny, the milk truck, 3DBenchy, Bob and
the avocado at 48 studs, drawn on the GPU by the app's own camera
(`bench_views.gd`), `main` beside the branch (in
`bench/results/brickify6-2026-10-17/renders`, not committed). The milk
truck's flat side is a skin of plates on their sides with its logo laid
in them, where `main` had panels of tiles standing proud of it and rows of
studs at the door; its grille is laid on its side too, and a white 1 x 1
tile on a side stud the shell left open shows on the logo. Spot's rear and
chest and the bunny's chest show curved slopes on their sides facing out,
and the dark slots in the bunny's haunch are gone. 3DBenchy's hull and
cabin read as before, a few curved slopes on their sides at the bow; Bob
and the avocado change little to the eye.

The milk truck at 48 studs (Cesium, CC-BY 4.0), `main` and the branch:

![The milk truck at 48 studs: main, then its sides on their sides](brickify/unit5-milk-truck-48.jpg)

Spot at 48 studs (Keenan Crane, CC0), from behind:

![Spot at 48 studs from behind: main, then its sides on their sides](brickify/unit5-spot-48.jpg)

### Second round: no slower, and the joints

Asked of the first round: no stud joint past its load that `main` does not
have (42 at 48 studs, 47 after it), and no model more than 1.3 times
`main`'s time (the temple was twice it, laid three times), the forty-stud
bunny at most 1.1 times.

**What changed.**
1. **Two lays at most.** A build that leaves a region out is laid again
   unbonded and by the flag at once, as `main` lays it again, not first
   upright and bonded: the temple, which loses its moon either way it is
   bonded, was laid three times.
2. **One colour asked for keeps its slopes to that colour on every path**
   (Shapes' `sold_only`): `made_colours` does not recolour it, and laid again
   by the flag the blue bunny had inverted slopes no one sells in blue.
   Checked so for every sculpt instead, the temple's fallback changed and it
   lost its moon.
3. **The core three studs deep behind a turned cube** (`CUBE_BACK`, and not
   another shell's): the fox at 48 studs, two deep, hung its head on 4
   joints past their load, `main`'s 2; three deep, 2. Spot and the Stanford
   bunny lay as before (34.9° and 37.7°).
4. **Rays across only through a cube facing that way**: the rest were most
   of measuring the cubes (0.76 s of a 24-stud bust's 7 s). The fox lays the
   same 972 parts.

Tried and taken out: a shell beside a piece of the core that the shells
cut off (face to face) given back. On the toy car it gave back none; its
weak column has no part on its side within four studs of it.

**Joints past their load**, each run at 48 studs that has any (none at 24,
before or after), the branch at `8c627ca`:

| Model | `main` | After | Steep faces (°), `main` → after | Parts |
|---|---|---|---|---|
| Bob | 1 | 0 | 42.7 → 40.6 | 3,423 → 3,737 |
| the figure | 4 | 2 | 31.3 → 32.5 | 2,377 → 2,598 |
| the fox | 2 | 2 | 36.1 → 31.5 | 853 → 972 |
| the toy car | 0 | 6 | 35.8 → 34.9 | 3,020 → 3,090 |
| the temple (`main`'s build) | 35 | 35 | 39.8 → 39.8 | 10,867 → 10,867 |
| All | 42 | 45 | | |

The toy car's 6 are one column of 1 x 1s a stud across under a piece of
225 g, each joint of it 26 times past its load. No part on its side is
within four studs of it; laid upright (`Options.snot` false) the car has
none, and its 5 shells buy 0.9° on its steep faces. The trade is that car's
6 against the figure's and Bob's 3 fewer.

**Time**, each model laid by `main` and by the branch one after the other
(the box shared, at a load of 10 to 46): over all 28 runs 864 s for `main`
and 859 s for the branch; the temple at 48 studs 391 s and 349 s. The six
runs over 1.3 times, each laid again four times by each (two processes
each, in turn, `brickify_phases.gd`; medians, `b63bcf8`):

| Run | `main` (s) | Branch (s) | Times |
|---|---|---|---|
| the Hayes bust at 24 | 14.5 | 11.1 | 0.77 |
| the toy car at 24 | 8.0 | 8.2 | 1.02 |
| the Bell X-1 at 24 | 3.2 | 3.3 | 1.04 |
| 3DBenchy at 48 | 19.3 | 21.8 | 1.13 |
| the temple at 24 | 16.3 | 21.7 | 1.33 |
| the avocado at 48 | 20.2 | 28.7 | 1.42 |

The temple at 24 turns 5 to 13 ms of shells; the rest is its stitch, which
took 7 to 19 s run to run on the same build, the box at a load near 46. The
avocado at 48 is real: its shells take 1.5 s, its stitch 3 s more, and a
1 x 1 plate and a tile left apart at its top (on `main`, none) send its
mend to a second check, 4 to 6 s. The forty-stud bunny, six each side by
side: 5.60 s for `main` (5.44 to 6.22) and 5.59 s for the branch (4.79 to
6.44), 1.00 times, in 2,143 parts.

**The bench again, second round** (`8c627ca`, the same models and sizes):

| Studs | Run | Steep faces (°) | Nearest on its side | There (°) | Sides, Hausdorff95 | Whole | One piece | Standing | Joints past load | Parts | ΔE2000 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 24 | `main` | 40.4 | 6% | 41.1 | 0.73 | 14/14 | 14/14 | 14/14 | 0 | 10,975 | 11.04 |
| 24 | after | 39.3 | 14% | 34.2 | 0.73 | 14/14 | 14/14 | 14/14 | 0 | 11,647 | 11.04 |
| 48 | `main` | 36.4 | 13% | 36.3 | 0.84 | 14/14 | 14/14 | 10/14 | 42 | 51,531 | 9.17 |
| 48 | after | 35.0 | 29% | 29.5 | 0.87 | 14/14 | 14/14 | 10/14 | 45 | 55,460 | 9.22 |

Parts 6.1% and 7.6% more; 1 x 1s 39.4% and 33.0%, seams bridged 40.8% and
39.1%, weak points 31.4% and 25.6% (read as above).

Neither ask is met in full: the toy car's 6 joints (the trade above), and
the avocado at 48 studs at 1.42 times. What would close them: a pillar
under the heavy piece a weak column carries, at its centre of mass, where
`_prop` now props each joint of the column under the column itself; and
the pieces the shells leave apart at a model's top found before the check.

### Third round: propped where the weight is

**What changed.**
1. **A pillar under the weight** (`Brickify._prop`, `_beyond`,
   `_prop_under`). For each stud joint past its working load, worst first,
   the piece beyond it, what its studs alone hold up, is found on the graph
   of parts on parts, and the shortest pillar of 1 x 1s is laid from under
   the parts of it nearest its centre of mass, those with nothing of the
   piece under them first, down onto a stud of the rest of the model (not
   the ground: a pillar from the figure's arm to the floor held it, and its
   side views went from 0.71 to 1.84 studs); failing that, under the part
   beyond the joint, as before. Kept only if fewer joints are past their
   load, as before. It is the same for a build with its sides upright.
2. **No sliver at the core's top left for the mend** (`Plan.caps_apart`):
   with sides turned, a piece of the core of three parts or fewer apart from
   the rest, with nothing its studs could hold over it (air, a shell, or a
   tile's smooth top), goes before the check. The avocado at 48 studs is
   checked once, from twice.

**Joints past their load**, at 48 studs (none at 24, before or after),
the branch at `c7cdd00`:

| Model | `main` | Second round | Third round |
|---|---|---|---|
| Bob | 1 | 0 | 0 |
| the figure | 4 | 2 | 0 |
| the fox | 2 | 2 | 2 |
| the toy car | 0 | 6 | 0 |
| the temple (`main`'s build) | 35 | 35 | 35 |
| All | 42 | 45 | 37 |

The toy car's column now has a pillar under the fender's weight, and the
car stands with none past its load; standing with no joint past its load,
12 of 14 at 48 studs from 10.

**The bench again, third round** (`c7cdd00`):

| Studs | Run | Steep faces (°) | Nearest on its side | There (°) | Sides, Hausdorff95 | Hausdorff95 | Whole | One piece | Standing | Joints past load | Parts | ΔE2000 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 24 | `main` | 40.4 | 6% | 41.1 | 0.73 | 0.77 | 14/14 | 14/14 | 14/14 | 0 | 10,975 | 11.04 |
| 24 | after | 39.3 | 14% | 34.2 | 0.72 | 0.77 | 14/14 | 14/14 | 14/14 | 0 | 11,558 | 11.08 |
| 48 | `main` | 36.4 | 13% | 36.3 | 0.84 | 0.96 | 14/14 | 14/14 | 10/14 | 42 | 51,531 | 9.17 |
| 48 | after | 35.0 | 28% | 29.3 | 0.86 | 0.95 | 14/14 | 14/14 | 12/14 | 37 | 55,365 | 9.21 |

Parts 5.3% and 7.4% more; 1 x 1s 39.4% and 33.1%, seams bridged 40.7%
and 38.9%, weak points 31.2% and 25.4%.

**Time**, laid four times each side by side (`brickify_phases.gd`, two
processes each in turn, medians; `c7cdd00`):

| Run | `main` (s) | Branch (s) | Times |
|---|---|---|---|
| the avocado at 48 | 18.4 | 25.1 | 1.37 |
| the Bell X-1 at 48 | 9.5 | 14.4 | 1.51 |

The avocado is checked once now (from twice), but its shells take 1.4 to
2.6 s and its stitch 2.8 to 6.0 s where `main`'s takes 0.8 to 1.6. The X-1
at 48 is laid twice: with its sides turned it leaves a region out, and is
laid again unbonded and by the flag, where `main` lays it once. The
forty-stud bunny is 1.00 times (second round; the prop step changes nothing
of a build with no joint past its load). The bar of 1.3 times is missed on
these two. What would meet it: for the X-1, finding the region a shell
loses before the core is laid (a cube given back where its model is thinner
than the shell's rows) so it is laid once; for the avocado, the stitch told
which pieces a shell made, so it does not try to join pieces the shells
will hold.

### Fourth round: SNOT in every direction (2026-10-21)

Asked of unit 5 again, on m137 (`85bd1c4a`): every face that faces out
sideways, steeply or down laid by parts turned to face it, 80% of them
(from 30%); the steep faces 30% nearer the model than the build with its
sides studs up, measured as above; every build one piece, its turned parts
tied to the core by real connections, passing the check and Balance; its
steps buildable; in at most 1.15 times today's parts and 1.5 times its
time at 48 studs. Branch `snot82`. Proved on three of the bench's models,
one round (Bob), one sculpture (the Stanford bunny) and one with overhangs
(3DBenchy), at 24 and 48 studs; the fourteen are handed over (below).

**In short.** Not met. 42% of the steep faces at 48 studs are laid by parts
turned to face them, from 27%, and 33% at 24, from 13%; on Bob and the
bunny half and more (50% and 57% at 48), on 3DBenchy 19%. Faces that face
down are hardly turned (2%): nothing here lays studs down. The steep
faces turn from the model 5.6% less than the studs-up build's at 48 studs
(36.7° against 38.9°), from 3.9%, and 4.5% at 24, from 2.1%; the bar was
30%. The rest holds or nearly: every build one piece and passing the
check, whole (lost95 at most 0.40 studs), its steps standing; parts 1.04
times today's at 48 studs and 1.06 at 24; time 1.31 times today's at 48,
laid side by side, but the bunny 1.55 times; 3DBenchy at 48 has one stud
joint past its working load, where today's has none.

**The measure.** `faces` now says, for each face facing out within 30
degrees of level or down, whether the part nearest it has its top turned to
face it, its up within 60 degrees of the way the face looks:
`turned_out` for the steep faces, `turned_down` for those facing down
(more than 30 degrees below level), `turned` for both. Section 10's
`out_on_side` asks only whether that part lies on its side, either way
round; the two agree within two points on every run here. The build with
its sides studs up is an arm of the bench now (`upright`, `Options.snot`
false), and each smooth arm records which cubes faced out and which were
turned, at every phase, and each stud joint past its load, what on what.

**Where the steep faces were.** Each steep face's cube, half a stud inside
it, against the cubes Brickify said face out and those it turned (what each
smooth arm now records), at 48 studs, before and after:

| 48 studs | In no cube facing out | In a cube left upright | In a cube turned | Turned where the cube is |
|---|---|---|---|---|
| Bob | 31% → 10% | 41% → 38% | 27% → 52% | 85% → 87% |
| Stanford bunny | 32% → 15% | 30% → 29% | 39% → 56% | 89% → 90% |
| 3DBenchy | 75% → 59% | 19% → 28% | 6% → 13% | 84% → 78% |

Before, a third of Bob's and the bunny's steep surface lay in no cube that
faced out: a cube five plates tall at a side's top or foot holds the side
and the top or underside it turns into, which face different ways, and
summed it faces neither. Of the cubes facing out, more were left upright
for a cap a plate or two thick over them than for any other reason (91 of
287 on Bob, 115 of 571 on the bunny). 3DBenchy's hull and cabin are walls
a stud or two thick: a cube holds both their faces, and has no core three
studs deep behind it.

**What changed** ([brickify.gd](../src/assembly/brickify.gd),
[shapes.gd](../src/ai/shapes.gd)):

1. **Cut again a few plates up** (`CUBE_PHASES`, `Grid.cube_phases`,
   `Plan._phase`). The surface is summed a plate at a time, and the cubes
   cut from those sums with their courses started 0, 2, 4, 1 and 3 plates
   up, in one pass over the model. Each later cut is laid as the first is,
   in shells of its own, only where no shell before it has any plate of
   the cube or the air round it (`_cube_shelled`): half a cube on a shell's
   edge would be a cap of its own. A side's top or foot that the first cut
   mixed with the top is a cube of its own at another phase; at 48 studs
   69% of Bob's steep surface lay in a cube facing out at the first cut and
   90% at one of the five.
2. **A cap that runs on back over the core** (`_cube_shell`). A cube with a
   plate or two of the core over it, then air, was left upright unless a
   brick or more of the core stood there. Now it is turned where that cap,
   and the core under it, run on back past the cube: the core's plates
   bridge the cap to it. The same under a cube, for a ledge.
3. **A shell pruned again** (`lay_shell`). Parts of a cube's shell over
   another shell's side-stud bricks are taken out after the shell is
   pruned to what its side studs hold, so what only they held stayed,
   resting on the core and held by no stud: on the probe's bunny four such
   parts, which its steps put last as held by nothing. The shell is pruned
   again after.

**Tried and taken out**, on the three at 48 studs (the steep faces turned,
and their normal error against the studs-up build's 38.9°):

| At 48 studs | Turned | Steep faces (°) |
|---|---|---|
| m137 | 27% | 37.4 |
| A cube faced by its steep surface alone, half of it or a third | 27%, 28% | 37.4 |
| A cap's cube laid with the shell, any plate of it a row | 28% to 30% | 37.9 to 38.2 |
| A cube of one plate of the model | 28% | 37.4 |
| Cut again two plates up | 31% | 37.3 |
| At every phase (kept) | 37% | 37.2 |
| And the core two studs deep behind a cube | 37% | 37.1 |
| And a cap held where it runs on back (kept) | 42% | 36.7 |

- *Faced by its steep surface*: a cube at a side's rim is mostly top, and
  its strip of side too little; 13 cubes more on Bob.
- *A cap laid with its cube*: a cap one plate thick is two fifths of a row
  on its side, and a row laid for it stood a plate and a half proud. The
  turned faces turned from the model 2 to 5° more, the bunny's shells failed
  their cover and fell back whole, 40% turned to 35%.
- *The core two studs deep*: a point on 3DBenchy, the bunny and Bob each,
  for the joints a shallower core puts the shell's weight on; left at three.

**Where the error is**, the bunny at 48 studs, the steep faces by the part
nearest each, read off the run: half are nearest a part turned to face them, and
turn from the model by 33°, a fifth less than the 42° of the rest; but of
those, 29% are nearest the side of a part on its side, the steps of the
shell's own plan, at 66°. Where turned and nearest a part's top they turn
20°, as the top's slopes do. The bar's 30% wants nearly every steep face
turned and a shell with few steps of its own.

**The bench again** (smooth, the three models; the studs-up build is
m137's laid with `Options.snot` false; time against m137 laid beside it in
one batch, at a load near 20):

| Studs | Run | Steep faces turned | Section 10's on its side | Out and down turned | Steep faces (°) | Against studs up | Sides, Hausdorff95 | Parts | Seconds |
|---|---|---|---|---|---|---|---|---|---|
| 24 | m137 | 13% | 14% | 9% | 40.5 | −2.1% | 0.52 | 2,671 | 12.9 |
| 24 | after | 33% | 33% | 21% | 39.5 | −4.5% | 0.57 | 2,828 | 15.5 |
| 48 | m137 | 27% | 28% | 18% | 37.4 | −3.9% | 0.56 | 12,600 | 61.6 |
| 48 | after | 42% | 43% | 28% | 36.7 | −5.6% | 0.58 | 13,090 | 80.9 |
| | the bar | 80% | | | | −30% | | 1.15 times | 1.5 times at 48 |

| Model | Studs | Turned | Steep faces (°), m137 → after (studs up) | Parts | Seconds | Holds |
|---|---|---|---|---|---|---|
| Bob | 24 | 15% → 49% | 42.1 → 40.4 (43.7) | 880 → 928 | 3.2 → 3.8 | one piece, stands |
| Bob | 48 | 28% → 50% | 40.6 → 39.2 (42.7) | 3,737 → 3,850 | 18.8 → 18.6 | one piece, stands |
| Stanford bunny | 24 | 22% → 44% | 41.5 → 40.1 (42.4) | 1,183 → 1,280 | 5.8 → 5.5 | one piece, stands |
| Stanford bunny | 48 | 40% → 57% | 37.7 → 37.0 (40.0) | 5,959 → 6,228 | 23.4 → 36.3 | one piece, stands; 2 parts mended, 7 propping |
| 3DBenchy | 24 | 3% → 4% | 38.1 → 38.2 (38.1) | 608 → 620 | 3.9 → 6.2 | one piece, stands; 7 propping |
| 3DBenchy | 48 | 14% → 19% | 33.9 → 34.0 (34.1) | 2,904 → 3,012 | 19.5 → 26.0 | one piece; 1 stud joint past its load; 3 mended |

Likeness is unchanged: IoU within 0.005 and Chamfer within 0.008 studs on
every run, lost95 0.31 to 0.40 studs, and the normal error over every face
0.3° less at 48 studs. Seen from the four sides alone the builds stand a
little further off (Hausdorff95 0.02 studs more at 48, 0.04 at 24).
The bunny's time at 48 is a second check and a prop: two shell parts that
run into each other by their real shapes (a plate and the tile on it, both
on their side) are taken out and the build checked again, 8 s, and a joint
past its load is propped, 6 s more. 3DBenchy's joint at 48 is a 1 x 2
brick hung on one stud of a brick with studs on its side, 59 g past it;
the props tried did not lessen it.

**Pictures.** The three at 24 and 48 studs from every side and from under
(`pictures --views corner,front,back,left,right,under`), and each drawn
with its parts coloured by which way they face, in
`bench/results/brickify8-2026-10-21` (not committed). Bob's flank is a band
of plates on their side all round where it was patches; the bunny's chest
and haunch the same; 3DBenchy reads as before. Nothing hangs loose, and
from under, the undersides are the plates' as before.

![Bob at 48 studs, its parts on their sides in orange: m137, then after](brickify/unit5-bob-48-turned.jpg)

**Not done: studs down.** No part here faces down. A studs-down panel under
an overhang hangs on studs pointing down, and a core laid upright has none:
the first-tier ways turn twice from the core, a bracket on a side stud or on
a plate already on its side. Each is a new kind of shell with its own
anchor; none was started.

**The fourteen, handed over.** All fourteen models at 24 and 48 studs take
over an hour, m137 and the branch each, and are the lead's to run. The jobs
files are in `bench/results/brickify8-2026-10-21` (`R` below), each half of
the models a process; m137's lays smooth and the studs-up build, the
branch's smooth alone:

```sh
R=<the main checkout>/bench/results/brickify8-2026-10-21; PY=<a venv with numpy scipy trimesh embreex pillow>
# in a checkout of m137 (85bd1c4a), then in this branch's, OUT before and after:
XDG_DATA_HOME=$R/data-a heavy godot --headless --path . --script src/dev/brickify_bench.gd -- $R/jobs-before-a.json $R/before
XDG_DATA_HOME=$R/data-b heavy godot --headless --path . --script src/dev/brickify_bench.gd -- $R/jobs-before-b.json $R/before
#   ...and jobs-after-a.json, jobs-after-b.json into $R/after; then, for each:
heavy $PY -I tools/bench/brickify_bench.py faces $R/after; heavy $PY -I tools/bench/brickify_bench.py measure $R/after
python3 $R/bar.py $R/after $R/before    # each model and size, then the means at 24 and 48
```

`bar.py` prints, against m137: the steep faces turned (`turned_out`), all
that face out or down turned (`turned`), the steep faces' normal error
against the studs-up build's, parts and time (laid in one batch, the two
side by side, for a fair ratio), and whether each is one piece, its check
passing, with no joint past its load. The bar: 80% turned; 30% less
error than studs up; every run one piece and passing; parts at most 1.15
times m137's; time at 48 at most 1.5 times. On the three here: 42%, 5.6%,
6 of 6 (one with a joint past its load), 1.04 times and 1.31 times.

### Fifth round: a side two cubes deep (2026-10-21)

Asked again on m137, the fourth round's bar unchanged, with what that round
left: the bands one to four plates tall between shells cut at different
phases, 3DBenchy's thin walls, and faces that look down. Branch `snot84`,
from `snot82` (`401e5af2`). The three models at 24 and 48 studs.

**In short.** Not met, and nothing here is ready. Three changes turned
more of the steep faces at 48 studs than the fourth round's 42%: cubes
facing out from 60 degrees (51%), with shells two cubes deep (54%), and
with the bands between phases (58%), the steep faces 6.8% to 8.4% nearer
the model than the studs-up build's (the fourth round 5.6%; the bar 80%
and 30%). Each leaves more of the model in no part, and `brickify_probe`
fails it: its low-poly bunny at 28 studs 96.4%, 95.7% and 95.5% in a part,
held to 97%. The branch keeps the shells two deep alone, which on the three
models holds the rest of the bar (one piece, the check, Balance, no joint
past its load, 3DBenchy's at 48 gone; parts 1.06 times m137's at 48 and
1.08 at 24; time 1.27 times m137's at 48 laid side by side, the bunny's
1.42) and turns 44% at 48 studs, 6.3% nearer than studs up, 32% and
4.5% at 24; but the probe's blue bunny at 20 studs, one colour, has 4 parts
mended out and 96.6% of it in a part. Nothing here lays studs down, and
3DBenchy's walls are as they were.

**Where the steep faces were left upright**, on Bob and the Stanford bunny
at 48 studs (each smooth arm's `cubes_why`, the first cut's reasons, laid
with cubes facing out from 60 degrees): of the steep faces in a cube left upright, 38%
and 28% were in a cube with the model past it at the same height (`beyond`),
and in 137 of Bob's 143 such cubes and 223 of the bunny's 234 the cube past
it faced out too. A side that leans out down a cube's height is one cube
for its upper plates and the one past it for its lower ones; each depth was
its own shell, so the outer cube turned and the inner one, the model past
it, stayed upright. The faces between 60 and 69 degrees, which no cube
turns, were a quarter of the steep surface of each (28%, 25%), turned 11%
and 32%, and 46 degrees from the model.

**What changed** ([shapes.gd](../src/ai/shapes.gd)):

1. **A shell two cubes deep** (`CUBE_DEEP`, `Plan._cube_shells_at`,
   `_cube_shell`). A cube facing out and the one past it at the same height
   facing the same way are one shell, counted out from the innermost in
   twos. The cube past it is decided first; the inner one is no longer
   refused for the model past it where that cube is kept. The shell's own
   plan runs as deep as its cubes (`"depth"` in the shell, five plates on
   their sides a cube), and its parts stack out from the core's side studs
   as before.
2. **The probe's bound is the bench's bar** (`brickify_probe`, `_sideways`).
   The sphere and the forty-stud bunny laid with their sides turned are
   held to 1.15 times m137's parts (1,948 and 2,143), where the bunny was
   held to 15% more than itself upright when m137's turned sides were the
   first; it is now 15.8% more, 1.05 times m137's.

**Tried and taken out**, the three at 48 studs and at 24, and the probe's
low-poly bunny at 28 studs, which `brickify_probe` holds to 97% of it in a
part:

| Run | Turned at 48 | Nearer than studs up, 48 | Turned at 24 | Parts at 48 | The probe's bunny in a part |
|---|---|---|---|---|---|
| m137 | 27% | 3.9% | 13% | 1 | 98.7% |
| The fourth round (`401e5af2`) | 42% | 5.6% | 33% | 1.04 | over 97% |
| Cubes facing out from 60 degrees, not 69 (A) | 51% | 6.8% | | 1.07 | 96.4% |
| A, two deep | 54% | 8.4% | 31% | 1.10 | 95.7% |
| A, two deep, and the bands (B) | 58% | 8.3% | 43% | 1.12 | 95.5% |
| A, two deep, a cube kept only where 80% covered | | | | | 97.0% short |
| Two deep (the branch) | 44% | 6.3% | 32% | 1.06 | 98.0%; the blue bunny at 20 studs 96.6% |

- *From 60 degrees*: every cube whose surface leans up to 30 degrees from
  level faces out, every face the bench calls steep. The faces between 60
  and 69 were turned 43% and 45% on Bob and the bunny where they had been
  11% and 32%, and 3DBenchy's joint past its load went; but on the probe's
  bunny at 28 studs 3.6% of the model was in no part. More shells leave
  more out: a cube is kept where its parts cover 60% of its plates, and
  what they leave in a lane and row the shell has a part in is no one's.
  Kept only where 80% covered, the bunny was still 96.99%.
- *The bands* (`_cube_free`): a cube of a later cut that a shell before has
  some plates of was trimmed to the run of three or more plates no shell
  has, and those cubes in one band at one depth laid as a shell a row tall.
  A row on its side is two and a half plates, so a band leaves half a plate
  of the model in no part all along it: Bob and the bunny at 24 studs a
  point and a half less in a part, the side views standing 0.1 studs
  further off (Hausdorff95 0.66 against 0.56), and four inverted slopes
  4287a laid in white, which is not sold.

**The bench again** (smooth, the three; the studs-up build is m137's laid
with `Options.snot` false; time against m137 laid beside it in one batch):

| Model | Studs | Turned, m137 → after | Steep faces (°), m137 → after (studs up) | Parts | Seconds | Holds |
|---|---|---|---|---|---|---|
| Bob | 24 | 15% → 47% | 42.1 → 40.5 (43.7) | 880 → 983 | 2.1 → 2.7 | one piece, stands |
| Bob | 48 | 28% → 54% | 40.6 → 38.5 (42.7) | 3,737 → 4,052 | 12.4 → 12.8 | one piece, stands |
| Stanford bunny | 24 | 22% → 44% | 41.5 → 39.9 (42.4) | 1,183 → 1,286 | 3.7 → 3.9 | one piece, stands; 4 mended |
| Stanford bunny | 48 | 40% → 59% | 37.7 → 36.9 (40.0) | 5,959 → 6,237 | 17.9 → 25.4 | one piece, stands |
| 3DBenchy | 24 | 3% → 4% | 38.1 → 38.2 (38.1) | 608 → 620 | 3.0 → 3.7 | one piece, stands |
| 3DBenchy | 48 | 14% → 19% | 33.9 → 34.0 (34.1) | 2,904 → 3,019 | 11.9 → 15.2 | one piece, stands, no joint past its load; 3 mended |

Likeness is the fourth round's: seen from the four sides, Hausdorff95
within 0.02 studs of it on each run, and of each model 98.0% to 99.7% in a
part, within 0.3 points of it (the bunny at 24 studs 98.0%, Bob 98.1%).

**Pictures.** The three at 24 and 48 studs from every side and from under,
m137 beside the branch (`pictures --views corner,front,back,left,right,under`),
and each at 48 drawn with its parts coloured by which way they face (not
committed). Bob's flank is one band of plates on their sides where the
fourth round had it in patches; the bunny's flank the same; 3DBenchy as
before. Nothing hangs loose, and from under, the undersides are upright
plates as before: nothing faces down.

![Bob at 48 studs, its parts on their sides in orange: m137, then the fifth round](brickify/unit5-bob-48-fifth.jpg)

### Sixth round: what a turned side leaves out (2026-10-21)

Asked again on m137, the bar unchanged: first find why a cube turned into a
shell leaves some of the model it should cover in no part, which held back
the fifth round's cubes from 60 degrees (51% turned), its shells two deep
(54%) and its bands (58%), and fix it at the root, so a turned cube covers
at least what the upright one did; then bring those back where 97% of each
model stays in a part. Branch `snot85`, from `snot84` (`44fde7cd`). The
three models at 24 and 48 studs.

**In short.** The root is found and fixed: what a turned side lost was
mostly the core beside it, not the shell. Slivers of the side's surface past
a shell's end, and the plates of its own rows it laid nothing in, met the
core only side by side and were cut off before the stitch could join them;
and the stitch, left to join them, laid a shell's side-stud brick again as a
plain one. Joined now in one pass, with sides turned from 65 degrees (from
60 the probe's blue bunny is still under 97%): 46% of the steep faces at 48
studs are turned (the fifth round 44%, m137 27%), 7.2% nearer the model than
the studs-up build (6.3%), and at 24 studs 34% and 5.4%. Every run is one
piece, passes, stands with no joint past its load, and is 98.2% or more in
a part (the fifth round 98.0%); the armadillo at 24 studs, which the fourth
and fifth rounds left with a joint past its load that no prop could reach,
is laid again with the side about that joint upright, and has none; parts 1.08 times m137's at 48 and 1.09 at
24; time 1.01 times m137's at 48, laid side by side (1.27). The bar's 80%
and 30% are not met. The fifth round's bands, laid on this, hold 97% in a
part now and turn 51%, but no nearer the model, and Bob at 24 studs takes
1.151 times m137's parts: not in. Nothing here lays studs down or reaches
3DBenchy's walls.

**Where the model went** (`src/dev/snot_gaps.gd`, new: each model cell no
part fills with the sides turned that the build with them upright fills,
told by why). The blue bunny at 20 studs, on the fifth round's branch: 70
cells of 2,072 in no part where the upright build leaves 10.

| Why, the blue bunny at 20 studs, fifth round | Cells | Of the model |
|---|---|---|
| A piece of the core cut off beside a shell before the stitch (`cut_off`, every part beside a shell) | 43 | 2.08% |
| of them, past a shell's end, a stud on | 23 | 1.11% |
| of them, a shell's own plate given back to the core (`_give_back`) | 10 | 0.48% |
| of them, over, under or off a corner of a shell | 10 | 0.48% |
| A shell's plate no part of it fills | 9 | 0.43% |
| Taken out by the mend | 9 | 0.43% |
| The upright build misses it too | 9 | 0.43% |

Every piece cut off was face to face with the core (the core's cells beside
the shells are one region), so the core could hold it; it was a column of
1 x 1 plates, bricks and a tile or slope a stud wide beside a shell, meeting
the core only side by side, where no part crossed. The cut before the stitch
(the first round's, so the stitch would not spend its rounds on them) took
them out unjoined. Left to the stitch, two more things showed. The stitch's
first way pairs a plate of a piece with one of the rest beside it and lays
the two again across; it took a shell's brick with studs on its side for a
plain brick and laid it again plain, and that shell lost 7 of its 10 parts.
And it joins one piece a round: Bob at 48 studs stitched in 11.6 s where it
had taken 4.5, and the Stanford bunny at 48 ran out of its 96 rounds.

From 60 degrees, the shells' own plates were most of it: on the bunny at 28
studs 101 cells (1.8%), none within half a stud of a part of the shell. A
row on its side is two and a half plates and is laid only where every plate
it reaches is the shell's: a side's edge three plates tall between two rows
was laid by neither. What was left on the blue bunny from 60 was slivers
past a shell's end beside other slivers, or beside only a tile under another
shell: where two shells meet at a corner, a column a stud wide between them.

**What changed** ([shapes.gd](../src/ai/shapes.gd),
[brickify.gd](../src/assembly/brickify.gd)):

1. **The slivers joined, all at once** (`Plan.join_cut_off`). Before the cut,
   each piece of the core of 16 parts or fewer that touches a shell (what
   `cut_off` takes out) is joined to the rest where one of its plates meets
   one of the rest's side by side, the two laid again across (the stitch's
   first way, `_pair`, `_across`); where a brick of the rest stands beside a
   plate of one, that brick is laid again as three plates and paired on the
   next pass. Four passes at most, each one map of the pieces; only what is
   left is cut. Joined only where every part was beside a shell, the bunny at
   48 studs from 65 degrees left the stitch 59 pieces (12.3 s of stitching);
   any part, 22 (5.8 s).
2. **A brick with studs on its side is not plain** (`Plan._plain`): the
   stitch no longer lays a shell's side-stud brick again as a plain one.
3. **From 65 degrees** (`Brickify.STEEP`, the sine 0.42 from 0.36).
4. **What a turned side left, told** (`Shapes.last`: `shelled`,
   `given_back`, `cut_cells`, `shell_frames`), for `snot_gaps.gd`, which also
   draws the cells round one (`GAPS_AT`), says why the cubes there stayed
   upright (`GAPS_WHY`) and lays it as `Brickify.build` does (`GAPS_BUILD`).
5. **A joint the props cannot take, laid again upright about it**
   (`Brickify._past_load_by_shells`, `_upright_about`). The fourth and fifth rounds left the armadillo at 24
   studs with one stud joint past its working load, and so does this
   branch: a 1 x 2 plate (3023b) hung on one stud of another, 20.7 g, 1.24
   times its load. Laid with its sides upright it has none. Turned, it had
   five; the prop pass propped the piece round them under its centre of
   mass, took four, and was kept. The fifth was inside that piece, and the
   pass marks every part of a piece it propped as done, so it was never
   tried; tried, no pillar reaches it: it hangs 40 plates over the ground,
   and a pillar stops at 24 (to the floor, a figure's arm stood a stud and
   more off the figure). Upright, the core bonds that overhang across the
   plates the shell beside it took. Now a joint past its load left after
   the props, with a part of it beside a shell's plates, has the cubes
   turned within a stud and two plates of either part laid again upright,
   and the build with fewer joints past their load is kept.

   At first (`95d179ba`) the whole model was laid again with those cubes
   upright. The fourteen showed what that cost: the figure at 48 studs
   (`character`) took 38.4 s against m137's 17.7, 2.17 times where the bar
   is 1.5, and the armadillo at 24 studs 6.7 s from 3.1. Timed, the second
   lay cost as much as the first (the figure 18.2 s of 36.8, the armadillo
   3.5 of 6.8), and the figure had one joint past its load as well: a 1 x 4
   brick hung on two studs of a 2 x 2 plate, 189 g, 9.7 times its load.
   Now only that place is laid again (`_upright_about`), on the build
   itself, as a wall is patched: every part with a plate in those cubes, or
   within two studs of the joint's parts and up to five plates over them
   (`UPRIGHT_STUDS`, `UPRIGHT_PLATES`: what they hang from), is taken out,
   and with it whatever reaches into the plates they leave (a turned tile's
   holder, whose side stud ran into every upright plate laid there); the
   model's plates those parts filled are laid again in plates, largest
   first, a course at a time, each course the other way from the one under
   it, in the colours they had; then mended and propped as the build is.
   With the cube alone the armadillo's 1 x 2 hung again, a plate higher, on
   one stud; within a stud and three plates its patch came loose and 94.4%
   of it stayed in a part. The patch costs 0.4 s on the armadillo at 24
   studs and 3.0 s on the figure at 48, beside m137 laid at once: the figure
   21.4 s against 17.7 (1.21 times), none past its load, 98.7% in a part
   (laid whole again 98.65%), 2,689 parts (2,650), 24.3% of its steep faces
   turned (24.8%); the armadillo at 24 studs 3.8 s against 3.0, none past
   its load, 98.3% in a part (98.1%), 732 parts (733), 22.3% turned
   (23.0%). The armadillo at 48 has nothing to patch, and lays as before.

**Tried**, the probe's bunnies (held to 97% in a part) and the three at 48
studs (turned, nearer than studs up, parts and time against m137):

| Run | Blue bunny at 20 | Bunny at 28 | Bunny at 40 | The three at 48 |
|---|---|---|---|---|
| The fifth round (`44fde7cd`) | 96.6% | 98.0% | 98.6% | 44%, 6.3%, 1.06, 1.27 |
| No cut before the stitch, side-stud bricks not plain | 98.1% | 98.6% | | Bob's stitch 11.6 s from 4.5; the bunny's runs out of rounds |
| From 69, joined where every part is beside a shell | 97.3% | 98.6% | 98.8% | 43%, 6.4%, 1.07, 1.31 |
| That, a row half a plate proud | 97.2% | 98.6% | 98.9% | 42%; 3DBenchy at 48 a 1 x 2 on one stud, 8.4 times its load |
| From 60, joined | 96.2% | 97.1% | 98.4% | 52%, 8.6%, 1.12 (Bob 1.16), 1.26 |
| From 60, joined, half a plate proud | 96.3% | 98.4% | | |
| From 60, joined, a shell taking what it cuts off past its end | 96.4% | 97.1% | | |
| From 63 (sine 0.46) | 96.6% | 97.7% | | 50%, 7.9%, 1.11 |
| From 65, joined where every part is beside a shell | 97.6% | 98.1% | 98.7% | 46%, 7.2%, 1.09; the bunny's stitch 59 tries |
| From 65, joined where any part is (kept) | 97.8% | 98.3% | 98.8% | 46%, 7.2%, 1.08, 1.01 |
| That, and the fifth round's bands | 97.9% | 97.8% | 98.5% | 51%, 7.1%, 1.11 (Bob at 24 studs 1.151), 1.21 |

- *Half a plate proud*: a row's half plate at its foot or head may be the
  shell's own air. From 60 degrees it took the bunny at 28 studs from 97.1%
  to 98.4% (its shells' own plates 101 cells to 27); from 69 it moved the
  bunnies a tenth of a point, and 3DBenchy's core at 48 studs, laid round the
  new rows, hung a 1 x 2 brick on one stud of a 1 x 4, 54 g, 8.4 times its
  working load. Out.
- *A shell taking what it cuts off*: a piece left after the join whose every
  plate is in a shell's rows and depth, in its lanes or the lane past either
  end, given to that shell and the shell tried again with it. 3 cells of the
  blue bunny's 77 lost. Out.
- *From 60 and 63 degrees*: the blue bunny stays under 97%, and from 60 Bob
  at 48 studs is 1.16 times m137's parts. Out; 65 holds every check here.
  The blue bunny at 20 studs is the narrowest: 97.6% from 65, 96.6% from 63.
- *The bands*, the fifth round's (`_cube_free`), laid on this: they hold 97%
  in a part now (with the join; the fifth round's 95.5% on the bunny at 28
  studs), and turn 5 points more at 48 studs and 4 at 24; but the steep
  faces come no nearer the model (7.1%), Bob at 24 studs takes 1.151 times
  m137's parts, over the bar, and Bob at 48 is seen further off from the
  sides (Hausdorff95 0.61 studs from 0.58). A row on its side is two and a
  half plates, so a band of three or four plates is a staircase of its own.
  Out, by a part in a thousand; the first to try again.

**The bench again** (smooth, the three; the studs-up build is m137's laid
with `Options.snot` false; m137 and the branch at `f209a60a` laid side by
side in one batch, at a load of 14):

| Model | Studs | Turned, m137 → after | Steep faces (°), m137 → after (studs up) | In a part | Parts | Seconds | Holds |
|---|---|---|---|---|---|---|---|
| Bob | 24 | 15% → 49% | 42.1 → 40.1 (43.7) | 98.2% | 880 → 978 | 2.9 → 3.5 | one piece, stands |
| Bob | 48 | 28% → 56% | 40.6 → 38.4 (42.7) | 99.3% | 3,737 → 4,029 | 14.7 → 14.6 | one piece, stands |
| Stanford bunny | 24 | 22% → 48% | 41.5 → 39.2 (42.4) | 98.4% | 1,183 → 1,310 | 4.5 → 4.9 | one piece, stands; 4 mended |
| Stanford bunny | 48 | 40% → 59% | 37.7 → 36.4 (40.0) | 99.3% | 5,959 → 6,494 | 23.8 → 26.1 | one piece, stands |
| 3DBenchy | 24 | 3% → 6% | 38.1 → 38.2 (38.1) | 99.5% | 608 → 615 | 3.9 → 3.2 | one piece, stands |
| 3DBenchy | 48 | 14% → 23% | 33.9 → 33.5 (34.1) | 99.6% | 2,904 → 3,126 | 12.4 → 10.5 | one piece, stands |

| Studs | Turned | Out and down turned | Steep faces (°) | Against studs up | Parts | Time |
|---|---|---|---|---|---|---|
| 24, m137 → after | 13% → 34% | 9% → 23% | 40.5 → 39.2 | −5.4% (the fifth round −4.5%) | 1.09 times | 1.03 times |
| 48, m137 → after | 27% → 46% | 18% → 30% | 37.4 → 36.1 | −7.2% (−6.3%) | 1.08 times | 1.01 times |
| the bar | 80% | | | −30% | 1.15 times | 1.5 times at 48 |

No run has a stud joint past its working load. "In a part" is 1 less the
bench's `lost_share`; the fifth round's was 98.0% to 99.7%. The time is a
ratio of two runs side by side at a load of 14, where the fifth round's was
at 3 to 10: the bunny at 48 studs stitches 22 pieces now, from 59 with the
first join alone, which is most of what it saved. Seen from the four sides
the builds stand where the fifth round's did (Hausdorff95 0.52 to 0.58 studs,
against the studs-up build's 0.50 to 0.59).

**Pictures.** The three at 24 and 48 studs from every side and from under,
m137 beside the branch (`pictures --views corner,front,back,left,right,under`,
not committed). The bunny's flank and haunch and Bob's body are plates on
their sides further round than before, and the dark slots by m137's bunny's
eye are gone; 3DBenchy reads as m137's. From under, the undersides are
upright plates as before, and nothing hangs loose.

**Not done.** Studs down (inverted brackets 99780 and 99781, 2436 hung
under a shell, held to the core above) and 3DBenchy's walls (47905 through
the wall), both asked: the round went to the root cause and to what it let
in, and neither was started. 3DBenchy is 23% turned at 48 studs, faces
looking down 2%.

**The fourteen, handed over.** In `bench/results/brickify8-2026-10-21`
(`R` below). The studs-up build the steep faces are measured against is the
`upright` arm (`brickify_bench.gd`: smooth with `Options.snot` false), which
lays as m137's on any branch since: none of this round's or the fifth's
changes reach a build with nothing turned. The fifth round's jobs files lay
it into `$R/before` beside m137's smooth there. For a fair time, m137's
smooth is laid again in the same batch as the branch's, each half of the
models a process beside the same half:

```sh
R=<the main checkout>/bench/results/brickify8-2026-10-21; O=$R/after6; PY=<a venv with numpy scipy trimesh embreex pillow>
J=<the fifth round's scratch>/snot84    # jobs-upright-a.json and -b.json: the 14, arm "upright"
B=<a checkout of m137, 85bd1c4a>; W=<a checkout of this branch>
# the studs-up arm into $R/before, once (m137's smooth is there already):
cd $W && XDG_DATA_HOME=$R/data-g heavy godot --headless --path . --script src/dev/brickify_bench.gd -- $J/jobs-upright-a.json $R/before
cd $W && XDG_DATA_HOME=$R/data-h heavy godot --headless --path . --script src/dev/brickify_bench.gd -- $J/jobs-upright-b.json $R/before
# the branch's smooth, each half beside m137's smooth laid again for the time:
for h in a b; do
  (cd $W && XDG_DATA_HOME=$R/data-e-$h heavy godot --headless --path . --script src/dev/brickify_bench.gd -- $R/jobs-after-$h.json $O) &
  (cd $B && XDG_DATA_HOME=$R/data-t-$h heavy godot --headless --path . --script src/dev/brickify_bench.gd -- $R/jobs-after-$h.json $R/m137-timed) &
  wait
done
cd $W && heavy $PY -I tools/bench/brickify_bench.py faces $R/before && heavy $PY -I tools/bench/brickify_bench.py faces $O
heavy $PY -I tools/bench/brickify_bench.py measure $O
python3 $R/bar-timed.py $O $R/before $O $R/m137-timed    # bar.py, with parts and time from the pair laid together
```

Each half is about 40 minutes on a quiet box. Every model must hold the
guardrails: one piece, its check passing, no stud joint past its working
load (`over 0`), 97% or more in a part (`lost` at most 0.03 on `bar.py`'s
line), parts at most 1.15 times m137's, and time at 48 studs at most 1.5
times. The fourth round missed two of these, the armadillo at 24 studs (its
joint, taken above) and the bunny at 48's time (1.10 times here, beside
m137); turning from 65 degrees is new to the eleven models not run here,
which is what this run would show.

### Where SNOT stands, and the next approach (2026-10-22)

A study, not a round: each steep face of the fourteen as `main` lays them
(r7), seen from `faces`' views, followed to its cube at every phase and why
that cube was refused (`cubes_why`), against m137's studs-up build (r6). The
cube rule run again from the mesh agrees with each run's record on 94% to 99%
of its steep faces. Scripts and output in
`bench/results/brickify8-2026-10-21/study`.

**In short.** The cube approach is near its end. At 48 studs 40% of the steep
faces are turned, 5.6% nearer the model than studs up; with every refusal a
better rule could win, about 64% and 13%; with every steep face turned, 23%.
Neither 80% nor 30% is in reach, and the turned share is the wrong bar: a
surface turned to the nearest of six axes scores 100% and comes no nearer the
model. The error is in how a leaning surface is laid, whichever way its parts
face; the next approach lays that lean first.

**The seventh round on the fourteen, not shipped.** snot88 turned 37% at 48
studs and 22% at 24 (r7: 40% and 23%), 5.6% and 5.1% nearer than studs up
(5.6% and 4.6%), and missed two guardrails: the avocado at 48 studs took 1.16
times m137's parts, the Utah teapot at 48 1.55 times its time.

**Where the steep faces are** (the mean of the fourteen):

| What holds a steep face | 48 studs | 24 studs | At 48, now / studs up (°, every face alike) | |
|---|---|---|---|---|
| Turned | 39.7% | 23.0% | 24.3 / 31.1 | |
| Laid again whole, sides upright (temple, Bell X-1; fox at 24) | 13.0% | 21.0% | 39.2 / 38.8 | rule |
| In a turned cube, nearest an upright part: a shell's end | 5.2% | 4.3% | 47.3 / 38.4 | rule |
| In no cube facing out: it leans too far (rims, 60 to 65 degrees) | 4.2% | 2.3% | 43.9 / 43.5 | rule |
| Refused: the model past it (`beyond`, `moved`) | 6.4% | 4.2% | 42.0 / 42.0 | rule |
| Refused: its shell's cover or anchor, a cap, too little model | 4.7% | 4.7% | 44.1 / 43.7 | rule |
| In no cube facing out: its faces cancel (thinner than a cube) | 9.4% | 23.2% | 36.4 / 36.5 | inherent |
| In no cube facing out: under a square stud of surface | 1.6% | 1.5% | 47.8 / 46.5 | inherent |
| Refused: no core three studs behind (`backed`, thin walls) | 11.4% | 12.2% | 32.4 / 32.0 | inherent |
| Refused: a band between phases (`shelled`) | 4.5% | 3.6% | 40.3 / 40.2 | inherent |

Inherent to cubes: a cube faces one way or none, so anything under two studs
thick cancels; a shell hangs from the core behind it; a row on its side is
two and a half plates, so a band of one to four plates between two phases'
shells is laid by neither. That is 27% of the steep faces at 48 studs, 40% at
24. The largest rule loss is the fallback: a turned side that leaves a region
out throws every turned side away, where a patch about the region would do
(as `_upright_about` does for a joint). The faces by a shell's end stand 9°
further off than studs up, 0.4° over every steep face at 48 studs: the most
any cause makes the build worse.

**The ceilings.** *Turned:* 80% of the steep faces at 48 studs lie in a cube
facing out at some phase (85% from 60 degrees), and 88% of a turned cube's
faces are turned: 70% to 75% with every such cube turned, about 64% with the
inherent causes left (73% of the faces are free of them). At 24 studs, 54% to
56% and about 50%. *Error:* turned faces stand 28.8° from the model at 48
studs and a top leaning as far from its studs 26.0° (the fourteen's mean; at
24, 34.3° and 34.2°): a shell lays a side as well as the core lays a top, and
a face turned to its nearest axis keeps its lean from that axis.

| Steep faces at 48 studs, by lean from the nearest axis | 0-10° | 10-20° | 20-30° | 30-40° | 40-55° |
|---|---|---|---|---|---|
| Share of the steep faces | 32% | 17% | 23% | 16% | 11% |
| Turned now, and there (°) | 57%, 10.5 | 47%, 28.0 | 36%, 33.9 | 33%, 39.3 | 30%, 43.9 |
| Studs up (°) | 19.9 | 36.3 | 41.8 | 46.6 | 48.4 |
| A top leaning as far (°) | 13.1 | 27.9 | 32.0 | 39.2 | 42.4 |

Every rule cause won, turned as the turned are now: 12.7% nearer than studs up
at 48 studs, 14.9% at 24. Every steep face turned, as a top of its lean: 23.1%
and 16.1%. 30% is beyond any rule inside the cubes.

**The others, by our measure.** A face counts as turned when the part nearest
it has its up within 60 degrees of the face's way out, and every direction is
within 54.7 degrees of one of six axes: a surface turned to its nearest axis
scores 100%. So do Lambrecht's 1 x 1 plates, "in any of the principle
Cartesian directions", which "may be poorly connected" [lambrecht], and
NiemanSculpt's "six directions" at "98.5% to 99.7% connectivity in SNOT mode"
[nieman-guide], its torus and apple studs out every way, the apple's slopes
and curves on their sides too [nieman]; its error cannot be measured here
(Windows and macOS). legolization turns tiles on free-standing wall columns
only [lz]. A staircase turned is no nearer the model (the first round). So 80%
turned rewards what two tools do already. The bar should be the error and
distance over every face against the studs-up build, held by the side views
(which the line moved the wrong way: Hausdorff95 0.88 studs against 0.84 at
48, further on 7 of 14) and a blind look at the pictures; to say it beats
NiemanSculpt, the same look against its build of our CC0 models, which the
owner can make.

**Where the error is: the lean.** 66% of everything seen leans 10 degrees or
more from all six ways a part can face, at both sizes, and 0% to 7% of it is
within 10 degrees of the part face nearest it (studs-up tops leaning 10 to 40
degrees, 13% to 22%): there 6° off the model, elsewhere 36° to 50°. From 20
degrees on, a diagonal lean stands 3° to 10° further off than one along an
axis. Matched as well as those are, each 10 points of the matched share at 10
to 40 degrees is about 5% of the error over every face: 35% matched, 15% lower;
50%, 23%. The SNOT line moved it 2.6%.

**The next approach: lay the lean, surface first.** In every frame at once,
studs up and the four turned: the surface cut into patches by its nearest axis
and its lean from it, each laid first as runs of the slope or curved slope
whose face matches that lean, fitted to the mesh by angle as well as distance
(corner slopes where it leans diagonally), then the core and its side-stud
anchors behind them; today the core's plan decides where a slope may go. The
cubes stay as the turned frames' anchors. Expected: the matched share from
about 6% toward 35%, 15% off the error over every face. The screen: Bob, Spot
and 3DBenchy at 24 and 48 studs beside `main` (all CC0; 3DBenchy's square
walls the control), by the matched share (new in `faces`), the error and
distance over every face, the side views, a blind look, and the guardrails as
now. On to the fourteen only if Bob and Spot at 48 studs reach 20% matched
(about 9% now) and 5% lower error over every face; else stop, and write down
what held it. The rule wins left in the cubes, 7 to 10 points of steep-face
error at most, are not the next unit.

### Laying the lean first: the screen fails (2026-10-22)

**The measure.** `brickify_bench.py faces` now gives each arm a `matched`
share: of the points seen that lean 10 to 40 degrees from all six axes, the
share whose nearest part face is within 10 degrees of the model's. It also
gives `every`, the error and distance over every face. On `main` at 48 studs
Bob has 8.3% matched and Spot 9.2%, the study's "about 9%".

**Where the lean is lost.** On `main`, Bob's and Spot's leaning faces were
traced to the part nearest each (`why.py`; it, the runs and every try on the
way are in `bench/results/brickify8-2026-10-21/lean97`). Where a
slope in the right plane is nearest, 61% of them are matched: the fit is
right. But 72% of those a slope could match are nearest a flat face (a
tile, a plate, a brick's side): no slope was laid there. Bob's yellow
underside had almost none at all. Its inverted 3 x 1 and 2 x 2 were laid
as 4287a and 3660a, two moulds sold in almost no colour: 72 went down,
and 259 more places fitted one not sold in the colour there.

**What was screened** (`3bf21553`). `Shapes.Plan._fit_near` fitted a slope
only where the stud behind it stood a plate higher, so the voxels' steps
decided where a lean could go. In every frame at once (studs up, under an
overhang, and in the turned shells, which fit the same way), each slope
was also tried at the height that lays it nearest the model, wherever the
surface falls away. It had to stay within 1.5 plates of the model at every
third of a stud, with its high end no more than a plate over the stud
behind it. The angle was weighed 25 times as much (`TURN` 0.004 to 0.1)
and a longer part had to be nearer to win (`LONGER` 0.12 to 0.06). The
inverted slopes went down in the moulds sold now (4287c, 3660b). Plates
filled in under a slope that stood over its stud were tried and dropped:
they matched no more and stood out in the side views.

**The screen**, laid beside `main` at the same time, from locked
checkouts of each:

| | matched | error over every face | distance | sides95 (studs) | parts | time |
|---|---|---|---|---|---|---|
| Bob 48 | 8.3% to **22.3%** | 39.6° to 35.5° (**10.3% lower**) | 3.3% nearer | 0.58 to 0.55 | 1.02x | 1.01x |
| Spot 48 | 9.2% to **16.2%** | 36.3° to 35.3° (**2.7%**) | 0.2% | 0.52 to **0.56** | 1.00x | 1.24x |
| 3DBenchy 48 | 4.1% to 8.3% | 33.1° to 32.3° (2.3%) | 0.1% further | 0.57 to **0.61** | 1.01x | **1.60x** |
| Bob 24 | 4.8% to 13.6% | 41.1° to 37.9° (7.8%) | 1.7% | 0.53 to **0.58** | 0.96x | 0.97x |
| Spot 24 | 5.4% to 11.0% | 36.2° to 35.7° (1.4%) | 3.4% | 0.48 to **0.50** | 0.95x | 1.07x |
| 3DBenchy 24 | 0.8% to 1.1% | 37.7° to 37.2° (1.3%) | 1.6% further | 0.56 to **0.60** | 0.96x | 1.22x |

All six are one piece, pass the check, have no joint past its load and are
97.8% or more in a part. Spot at 48 had 4 parts mended out and 3DBenchy at
48 had 2 (`main` 0). **It fails.** Bob passes both bars. Spot reaches 16%
and 2.7%, short of 20% and 5%. The side views stand 0.02 to 0.05 studs
further off on five of the six, and 3DBenchy at 48 took 1.6 times `main`'s
time on a loaded box. Nothing went on to the fourteen or the probes. The
code is reverted on the branch; `3bf21553` keeps it.

**Why Spot falls short.** 74% of Spot's leaning faces are on its sides,
against Bob's 53%. Bob's tops and undersides take the new slopes well: of
the faces a part could match, 65% of its tops and 36% of its undersides are
matched (from 31% and 0.1%). On the sides Spot gets to 21%. The sides are
laid in the turned shells, each in its own frame over only the cubes it
was given, so a run of slopes stops at the shell's edge. Within a shell a
fitted slope lost to the shell's own staircase 446 times against 1,154
laid (a run before the last tuning). Of what a part could match on Spot's
sides, 59% is still nearest a flat face. And 34% of Spot's leaning faces
(43% of Bob's) lean so far between two axes that no part facing an axis
comes within 10 degrees of them. The side views worsen where the new
curved 4 x 1s and inverted curved 4 x 1s (61678, 93606, 13547) end past
the model's edge: they are now among the farthest points seen from the
side.

**Kept from it.** The inverted slopes in the moulds sold now help without
the rest. On `main` with only that change, Bob at 48 is 10.3% matched and
3.5% lower in error over every face. Spot is 9.8% and 1.4% lower. Parts are
1.01 times, the side views are no worse (0.57 and 0.52), and nothing is
mended out. Two ids in `Shapes.Plan.INVERTED` change, 4287a to 4287c and
3660a to 3660b. Read off their meshes they are the same size and turn,
but the new moulds' studs on top read over every row (4287c's over all
three), which changes what the check counts as held. It needs the probes
run before it ships.

**Shipped** (`slopes98`, 2026-10-22). Before the swap, each id was checked
against the library and Rebrickable's elements. 4287a is sold in 7 of
Brickify's 41 colours, none of white, black, the greys, red or yellow;
3660a in none. 4287c is sold in 22 and 3660b in 33, and both are the
numbers Rebrickable's 3660 and 4287 elements are filed under. Read with
`Shapes.part(..., true)`, each falls the same way, as deep and as tall
(turn 0; 3 and 2 studs; 3 plates), and grips from below on the same rows.
3660b's collision boxes are 3660a's. Under 4287c is 3747b's underside
exactly, 0.1 to 1 LDU higher than 4287a's, so the 3 x 1 row's thirds are
4287c's now (0.22 to 2.41 plates, from 0.21 to 2.29); 3660b's are 3660a's
to the hundredth. Their studs on top read over every row, where 4287a's and
3660a's read over the first only: a part over the slope is held by each.

On `main` (`7fa2c471`) not one 4287a, 3660a or 3747b went down in the four
models below: a slope is fitted only where its one-wide part is sold in
the colour (`Plan._slope_id`), so no 3 x 1 was, and the 3 x 2 is laid only
where two fitted 3 x 1s stand side by side. With the moulds sold now, Bob lays 48
4287c, 24 3747b and 11 3660b, nearly all yellow; 3DBenchy 14 4287c; every
one sold in its colour. Laid beside `main` at the same time from locked
checkouts, at 48 studs (`brickify_bench.py faces`):

| | matched | error over every face | distance | sides95 (studs) | parts |
|---|---|---|---|---|---|
| Bob | 8.3% to **10.5%** | 39.6° to 38.2° (**3.5% lower**) | 0.152 to 0.150 | 0.58 to 0.57 | 1.010x |
| Spot | 9.2% to **10.0%** | 36.3° to 35.8° (1.4%) | 0.168 to 0.167 | 0.52 to 0.52 | 1.009x |
| Stanford bunny | 7.0% to 7.2% | 37.8° to 37.5° (0.8%) | 0.169 to 0.168 | 0.55 to 0.55 | 1.007x |
| 3DBenchy | 4.1% to 4.1% | 33.1° to 33.0° (0.3%) | 0.183 to 0.184 | 0.57 to 0.57 | 0.998x |

Faces leaning down and out gain most: Bob's error there falls from 48.5° to
42.8°, Spot's from 48.6° to 45.7°. All eight builds are one piece, buildable,
with nothing mended. The worked constructions that laid 3660a (the tree,
the oversail) lay 3660b, and in a collection 3660a, 3660c (what set
inventories give) and 4287a stand in for both (`Collection.family_of`).
`brickify_probe` 84 of 84, `brickify_buy_probe` 25, `brickify_ui_probe`
21, `snot_probe` 11, `shapes_probe` 82 (its new check, each inverted slope
sold in white, black, both greys, red and yellow, fails on `main` for
4287a and 3660a), `techniques_probe` 116 and `collection_probe` 70 pass.
The runs are in `bench/results/brickify8-2026-10-21/slopes98`.

**What next for the lean.** It cannot get further while the turned
shells' cubes decide where a run of slopes may lie. A side has to be laid
as the tops now are: cut into patches by its lean, each a run as long as
the surface holds, anchored where the core can hold it. For faces that
lean between two axes, the wedges and corner slopes that face that way
(43710 and 43711, 6564 and 6565, wedge plates on a diagonal edge) would
need their own fit. Neither is a tuning of the cubes.

### A side turned by its nearest axis: the lean passes, the guardrails fail (2026-10-22)

Lean97's change (`3bf21553`) again, with the sides it left upright turned and
the parts it pushed past their room kept in; screened beside `main`, both from
locked checkouts laid at the same time. Scripts, runs and pictures in
`bench/results/brickify8-2026-10-21/snot99`; the code screened is `cab8395e`.

**Where Spot's lean was lost.** Each of Spot's leaning faces at 48 studs
(10 to 40 degrees from every axis) on lean97's build, by whether a turned cube
holds it (`incube.py`). 74% of them are on its sides; of those:

| Spot 48, leaning side faces | share | matched | error |
|---|---|---|---|
| Leaning along one axis, in a turned cube | 39% | 35% | 25.9° |
| Leaning along one axis, in no turned cube | 23% | 1.4% | 42.8° |
| Leaning between two axes (both 10° or more), any | 37% | 0.3% | 40.5° |

Of the 23% in no cube, 43% were never asked to turn: most lean 20 to 40
degrees toward up or down, a side 50 to 70 degrees steep, under the cube
rule's 65. Upright nothing matches them: a slope stands on two studs with a
flat stud at its high end, so a side falling four or five plates a stud is a
staircase whatever is fitted. A further 36% were refused as a band between
phases (`shelled`), 10% for no core behind (`backed`).

**Between two axes, no part matches.** Every slope, curved slope and wedge
turned any of 24 ways has its faces in a plane of two axes. Read off their
meshes, the parts named for it have no face that leans 10 to 40 degrees
off those planes: 13548's corner leans 55 degrees from every axis, 43710 and
43711 have one face 12 degrees off a plane at a 44 degree lean, 6564 and 6565
lean in a plane. Only domes and curved corners (88293, 49612) turn through
those directions, and only at their own radius. That is 37% of Spot's
leaning side faces and 51% of Bob's: no part rule reaches them.

**What was screened** (`cab8395e`), on lean97's change:

1. **Sides by their nearest axis.** A cube faces out where its surface leans
   under 37 degrees from level (`Brickify.STEEP`, sine 0.6, from 0.42): a
   side steeper than 53 degrees, not only 65. At sine 0.71 (every side whose
   nearest axis is level) Bob at 48 took 1.18 times `main`'s parts and 7 were
   mended out, for no more matched.
2. **Nothing past a part's own room.** A slope fitted to the lean stood up to
   a plate over its stud, in whatever was there: on Bob at 48 a curved 4 x 1
   of a shell stood past its box into a cheese slope of the side beside it, and
   a curved 3 x 1 in free air the core then laid a cheese slope in. Now every
   plate a surface part stands in past its stud's top is free, and in a shell
   its own (`Plan.room`, `_stands_at`), and a straight slope's stud on its
   high end stands in nothing of another side's. Bob's parts mended out went
   from 3 to 0.
3. **No lean-fitted curved 4 x 1s, and held within a plate.** Their tips were
   the farthest of anything seen from the side (lean97); fitted to the lean,
   the curved four-long ones are left to the steps alone, and every part is
   held within a plate of the model at each third of a stud (`PROUD` 1.0).

**The screen**, each against `main` (7fa2c471) laid at the same time:

| | matched | error over every face | distance | sides95 (studs) | parts | time |
|---|---|---|---|---|---|---|
| Bob 48 | 8.3% to **22.2%** | 39.6° to 34.4° (**13.3% lower**) | 4.0% nearer | 0.58 to 0.57 | **1.12x** | 1.14x |
| Spot 48 | 9.2% to **20.2%** | 36.3° to 33.9° (**6.4% lower**) | 0.2% further | 0.52 to **0.56** | 1.08x | 1.23x |
| 3DBenchy 48 | 4.1% to 15.6% | 33.1° to 30.9° (6.5%) | 2.4% nearer | 0.57 to **0.59** | **1.12x** | **1.37x** |
| Bob 24 | 4.8% to 11.7% | 41.1° to 38.8° (5.6%) | **4.9% further** | 0.53 to **0.74** | 0.98x | 1.01x |
| Spot 24 | 5.4% to 14.5% | 36.2° to 34.4° (5.0%) | 0.8% further | 0.48 to **0.54** | 1.01x | **2.11x** |
| 3DBenchy 24 | 0.8% to 6.8% | 37.7° to 35.9° (5.0%) | 0.0% | 0.56 to **0.58** | **1.11x** | 0.92x |

All six are one piece, pass the check and have no joint past its load. A
part was mended out of 3DBenchy at 48 and of Spot at 24 (`main` none), and
Bob at 24 kept 96.4% of itself in a part (`main` 98.2%), Spot at 24 97.5%
(99.1%). **It fails.** For the first time both lean bars pass at 48 studs:
Bob and Spot each over 20% matched and 5% lower in error, and every one of
the six is nearer the model in its shading. But the side views stand further
off on five of the six, three take more than 1.10 times the parts, two more
than 1.30 times the time, and two lost a part. Nothing went on to the
fourteen or the probes. The code is reverted on the branch.

**The pictures** (`pics/`, `main` then the branch). Seen from the side and
from a corner, Spot's flank and Bob's ring read smoother: turned plates where
`main` has a staircase. The outline is no nearer.

**The tries on the way** (Bob and Spot at 48, `tries/`): lean97 alone 22.3%
and 16.2% matched, Spot 2.7% lower in error, Spot's sides 0.56; with sides
turned from 53 degrees 24.5% and 20.4%, 12.9% and 5.9% lower, 3 parts mended
out of Bob, Spot's sides 0.58; from 45 degrees 25.2% and 20.0%, Bob 1.18
times the parts and 7 mended out; with nothing past its room 24.6% and 20.3%,
Bob 2 mended out; held within a plate 24.9% and 20.5%, Bob's sides 0.57 and
Spot's 0.59. Leaving the curved four-long ones out took Bob back to 22.2%.

**What holds it.** The lean is laid once the sides that are 53 to 65
degrees steep are turned, so the lean is in reach. What fails is what comes
with turning more of a side as cubes:

- *The side views.* Seen from the side the turned parts stand about as far
  off as `main`'s (95% within 0.49 studs on Spot at 48, `main` 0.47; 0.56 and
  0.51 on Bob at 24); the upright parts left among them do not (0.63 from
  0.54 on Spot, 0.84 from 0.54 on Bob at 24; `proud2.py`). Among the upright
  parts over half a stud out the new ones are side-stud bricks (30414, 87087,
  11211), the plain 1 x 4s laid where a shell let go of its side studs
  (3010, 0.9% of Bob's side points at 24), and slopes fitted upright between
  the shells (13547 under Spot's flank; 11477, 24309, 50950 on Bob).
- *Parts and time.* More cubes turned is more shells, each laid on trial and
  held by its own side-stud bricks: Spot's shells took 11.7 s at 48 from 6.2,
  Spot at 24 2.1 times `main`'s time, and Bob and 3DBenchy at 48 1.12 times
  its parts.
- *What is lost at 24 studs.* A shell takes the cube's plates out of the core
  and keeps what its side studs hold: at 24 studs a cube is most of a thin
  part, and Bob's ring lost 1.8 points of itself.

All three are the cube: the side's surface cut into 2 x 5 x 2 boxes, each
turned or not. So the next step is the one lean97 named, and this round
supports it with numbers: a side cut into patches by its nearest axis and
lean, each a shell as large as its patch (one set of anchors, no corners
upright at its seams), laid where the core can hold it. And it is a larger
unit than one time-box: the shell, its anchors, its give-back and the cut-off
pieces all take a cube's box as given (`_cube_shell`, `_anchored`,
`_give_back`, `cut_off`). Two pieces of this round carry over as they are:
nothing laid past its own room (it removed every overlap the lean-fitted
slopes made), and leaving the curved four-long ones to the steps.

### Turned sides cut as patches: the screen fails (2026-10-22)

snot99's change again (`cab8395e` on lean97's `3bf21553`), with a turned side
cut as a patch instead of a cube at a time; screened beside `bbecd818`, both
from locked checkouts laid at the same time. Scripts, runs and pictures in
`bench/results/brickify8-2026-10-21/snot100`; the code screened is `46a630d8`.

**What was screened.** Each of the five cuts of the cube lattice
(`Brickify.CUBE_PHASES`) made its own shells, and a cube of a later cut was
refused where an earlier shell had any of it: on Spot at 48 studs 2,725 cubes
were refused so, and 2,209 more came to no shell with the rest of their group.
Now the cubes of every cut that face one way at one depth are one patch
(`Plan._cube_shells`, `_group_cut`), tried and laid once. Its rows run two and
a half plates down from the top of the cut most of its cubes are in, and a row
of a stud is the patch's where the cubes kept hold that row's whole plates
(`_cube_shell`): its outline is any set of lanes and rows of its own frame,
not a set of 2 x 5 x 2 boxes. The checks of each cube (the side's outermost,
the core behind it, no cap over it, plates enough, its plates covered) stay as
they were. Spot's cubes refused for a band fell to 700 and those lost with
their group to 151; Bob at 48 studs is 31 patches, Spot 29. Laid for real,
the patches' parts cover 98% of the plates they take.

**The screen**, each against `bbecd818` laid at the same time:

| | matched | error over every face | distance | sides95 (studs) | parts | time | in a part |
|---|---|---|---|---|---|---|---|
| Bob 48 | 10.5% to **23.9%** | 38.2° to 33.6° (**12.0% lower**) | 3.4% nearer | 0.57 to **0.67** | 1.09x | **1.43x** | 99.3% to **98.4%** |
| Spot 48 | 10.0% to **20.7%** | 35.8° to 33.4° (**6.6% lower**) | 1.8% further | 0.52 to **0.64** | 1.04x | **1.96x** | 99.1% to **98.2%** |
| 3DBenchy 48 | 4.1% to 15.4% | 33.0° to 31.0° (5.9%) | 1.6% nearer | 0.57 to **0.62** | **1.11x** | **1.99x** | 99.6% to **98.6%** |
| Bob 24 | 5.0% to 11.8% | 39.8° to 38.7° (2.7%) | 4.8% further | 0.52 to **0.66** | 1.00x | **1.42x** | 98.2% to **96.3%** |
| Spot 24 | 6.1% to 15.0% | 35.6° to 34.6° (2.9%) | 4.1% further | 0.48 to **0.59** | 1.04x | 1.30x | 99.1% to **97.2%** |
| 3DBenchy 24 | 0.8% to 6.0% | 37.7° to 35.8° (5.1%) | 1.2% nearer | 0.56 to **0.58** | 1.09x | 0.69x | 99.5% to **98.3%** |

All six are one piece, pass the check and have no joint past its load.
3DBenchy had a part mended out at 24 studs and three at 48 (`bbecd818`
none). **It fails.** Both lean bars pass at 48 studs, by more than snot99's
cubes: Bob 23.9% matched and 12.0% lower, Spot 20.7% and 6.6%. Every other
bar is missed: the side views stand 0.02 to 0.14 studs further off on all
six, 3DBenchy at 48 takes 1.11 times the parts, four of the six more than 1.30
times the time (Spot and 3DBenchy at 48 near twice), 3DBenchy loses parts to
the mend, and every run keeps 0.9 to 1.9 points less of the model in a part.
snot99's cubes brought back onto `bbecd818` (`tries/s99`) stand 0.59, 0.59,
0.73, 0.56, 0.54 and 0.56 studs off in the side views (the table's order) and
keep 99.1%, 99.5%, 96.6%, 98.9%, 97.5% and 98.8%: the patch is further off
from the side at 48 studs and keeps less everywhere; only Bob at 24 is nearer
(0.66 against 0.73). Nothing went on to the fourteen or the probes.

**The pictures** (`pics/`, the base then the patch). At 48 studs Bob's ring
and Spot's flank read smoother, more of each turned: Bob's steep faces 84%
turned, from 56% (snot99 73%). At 24 studs Bob's head has a hole where a
patch took its plates, and upright bricks stand with their studs open along
the ring's top edge, over the turned rows.

**The tries** (the same six, one checkout, the patch with a flag at a time,
`tries/`):

- *Cut by cut, as snot99* (`phased`): snot99's numbers to within run noise,
  so the patch's code lays a side as the cubes did when its cuts are kept
  apart.
- *Every lean-fitted part over the model at every third of a stud* (`full`):
  no change on any run. The lean-fitted slopes seen past the model's outline
  are not tips over nothing.
- *A patch solid from its face out* (`solid`, a row of a lane that stands
  further out taking the model between it and the face): no change. Laid for
  real, the patches cover 98% of their plates; they do not hang from nothing.
- *A cube kept only where its parts cover 80% of its plates* (`keeps8`):
  3DBenchy at 48 had 25 parts mended out and Spot fell to 15.1% matched and
  0.2% worse in error.
- *A row kept only where its own surface faces the patch's way* (`rowface`,
  Brickify's surface summed a plate at a time): side views 0.54 to 0.71, Spot
  18.3% matched.

**What holds it.** Not the cube's outline. Seen from the four sides
(`farkind.py`, `fardiag.py`, Spot at 48 studs), the build's points over half
a stud from the model's go from 6.1% to 8.8%. Those sunk behind the model's
surface go from 4.5% to 7.1%, nearly all upright bricks: plain 2 x 4s,
side-stud bricks (30414) and the plain bricks a patch's unused side studs
become (3005, 3004, 3003). Two thirds of the rise is on the 27% of the surface
that leans 30 degrees or more up or down, where a side turns into a top or an
underside: a patch's first and last rows. Points proud of the model or past
its outline are as many as before (1.7%). On Bob at 24 the
same: 5.9% to 9.6%, sunk 4.4% to 6.7%; there 1.2% are past the outline
(from 0.1%), 3710s and lean-fitted curved slopes on the ring's top.

Across every try the side views and the share kept moved with how much of
each side was turned, whatever its outline: each way that turned more lost
more. A patch turns more than the cubes because it no longer refuses a cut's
cube for touching another cut's shell, and what it gains in lean it loses
where its rows end against a top or an underside: the bricks behind those
rows show, set back from the model's surface. So the next step is that seam, not the cut: where a side
leans past 30 degrees into a top or an underside, laid by the core's
lean-fitted slopes and stopped there by the patch, with the side-stud bricks
held back from its first and last rows. Kept from this round: grouping a
side's cubes across cuts (its refusals fall from 4,934 to 851 on Spot at 48)
is the outline that seam would need. The code is reverted on the branch;
`46a630d8` keeps it, with its try flags (`Shapes.TRY`).

### The seventh round: the named causes on every mesh, and no lever holds (2026-11-23)

The owner asked on 22 October whether SNOT was done, and to make it better
than any competitor's. The bar: at 48 studs, 80% of the steep faces turned
and 30% nearer the model than the studs-up build, holding every guardrail
above (one piece, the check, no joint past its load, time within 1.5 times,
parts within 25% of studs up, the side views, 97% in a part on the probe).
The named causes (the bands, a side stud lower down, corner and wedge slopes
on their sides, shells across depths, 3DBenchy's walls, a check that sees
side studs) in the order they would move the most faces, each measured by
the arms' own `cubes_why`. Two were not laid: a side stud lower down answers
`unanchored`, 0.1% or less of the steep faces of each of the six studied, and slopes on their
sides lay a turned face nearer, not more of them (the third item at the end).
Unit `snot5`, from `pre261` (`c5ac2a28`, the sixth
round's code). Bob, the Stanford bunny and 3DBenchy at 24 and 48 studs, and
the other eleven at 48, each lever laid from a locked snapshot with a
screen flag (`SNOT_TRY`), `pre261` from its own; time only from runs laid
at the same moment, on a box at a load of 50 to 175 on 24 cores. Scripts,
runs and pictures in `bench/results/snot5-2026-11-23`.

**In short. Not met: NO-GO.** `pre261` turns 45.9% of the three's steep
faces at 48 studs (Bob 56%, the bunny 59%, 3DBenchy 23%), 7.1% nearer than
studs up; over the fourteen, 39.6% and 5.6%. No lever here holds both the
guardrails and the other models: the most turned with every guardrail held
on the three was 47.7% (one shell across depths, with what its wedge
refused tried at its own depth, 9.1% nearer), but over the fourteen it
turns 39.4% and stands 5.6% nearer, as `pre261` does: what it gains on the
three it loses on the fox, the armadillo and the milk truck. Nothing is
landed; the code is `pre261`'s (B is `8aa3d6b2`, the screen flags
`e316355a`).
The 80% needs 3DBenchy's walls, which no cube rule reaches: 57% of its
steep faces lie in a cube whose two faces cancel (40.3%) or that has no
core behind it (16.7%). And 30% is past the study's ceiling, 23.1% with
every steep face laid as well as a top of its lean.

**Where the steep faces stand on `pre261`**, at 48 studs (`study.py` on
each arm's `cubes_why`, every cut):

| Of the steep faces | Bob | Stanford bunny | 3DBenchy |
|---|---|---|---|
| Turned | 55.9% | 59.1% | 22.7% |
| In a turned cube, nearest an upright part | 10.6% | 6.7% | 3.5% |
| A band between cuts (`shelled`) | 13.4% | 6.1% | 3.4% |
| The model past it (`moved`, `beyond`) | 11.9% | 8.0% | 2.9% |
| No core three studs behind (`backed`) | 0.7% | 5.9% | 16.7% |
| In no cube facing out: its faces cancel | 0% | 3.9% | 40.3% |
| Too few plates, too little model, a cap, its shell's cover (`uncovered`) | 4.9% | 6.3% | 5.5% |
| Leaning too far for a cube (60 to 65 degrees) | 2.4% | 3.4% | 4.7% |

**What was screened**, each against `pre261` at 48 studs (the three, then the
other eleven where it was laid on them):

| Lever | Turned | Nearer than studs up | Sides95 (studs) | Parts, times studs up | The other eleven | Fails |
|---|---|---|---|---|---|---|
| `pre261` | 45.9% | 7.1% | 0.565 | 1.205 | 37.9%, 5.2% | the bunny 1.27, the armadillo 1.26, the milk truck 1.25 times studs up already |
| One shell across depths (snot88's `CUBE_ACROSS`, A) | 46.0% | 9.1% | 0.532 | 1.193 | 34.8%, 4.6% | turns less on 7 of the 11; the fox 14.3% nearer to 7.0% |
| A and the bands (the fifth round's `_cube_free`) | 51.3% | 8.8% | 0.578 | 1.222 | 37.8%, 4.6% | `brickify_probe` 82 of 84; Bob seen from the sides 0.62 (0.57); the bunny 1.26 times |
| A, the bands and a core a stud deep | 55.0% | 9.2% | 0.563 | 1.225 | | the bunny: a 1 x 4 plate on one stud, 11.9 times its load |
| A and a core a stud deep (`CUBE_BACK` 1) | 49.3% | 9.3% | 0.526 | 1.196 | | 3DBenchy 9 parts mended out; the bunny at 24 two joints 1.6 times |
| A and a core two studs deep | 46.9% | 9.0% | 0.536 | 1.198 | | the bunny 27 parts mended out |
| A, from 63 degrees (`STEEP` sine 0.46) | 49.0% | 9.4% | 0.549 | 1.202 | | 3DBenchy 10 mended out |
| A, a core a stud deep, from 63 degrees | 52.8% | 9.8% | 0.538 | 1.205 | | 3DBenchy 5 mended out |
| A, a cube kept at 40% covered | 46.0% | 9.2% | 0.534 | 1.194 | | no gain |
| A core a stud deep alone | 49.3% | 7.7% | 0.552 | 1.210 | 43.8%, 6.4% | the fox two joints (10.3 and 2.9 times), the figure 39 mended out, the Hayes bust 97.2% in a part (99.0%) |
| A core two studs deep alone | 46.6% | 7.2% | 0.562 | 1.210 | | the bunny a joint 1.2 times |
| A, what its wedge refused at its own depth (B) | 47.7% | 9.1% | 0.539 | 1.203 | 37.1%, 4.6% | the fourteen 39.4% (39.6%); the fox 14.3% nearer to 6.4%; the avocado 1.29 and the milk truck 1.30 times studs up (1.20, 1.25) |
| B, bands two cubes deep | 47.6% | 8.8% | 0.549 | 1.193 | five of them: 47.8%, 6.3% (49.3%, 7.7%) | the fox 14.3% nearer to 6.4%, as three deep; the milk truck 23.5% to 21.3% |

"The other eleven" is the mean of their turned share and nearness (the
armadillo, the avocado, the figure, the fox, the milk truck, the Greek
tholos, the Hayes bust, the Bell X-1, Spot, the toy car and the Utah
teapot); the tholos comes out the same on every arm, 4% turned in as many
parts as studs up, as on `pre261`. At 24 studs the three move less: `pre261` 34.4% and 5.2%,
A 32.7% and 5.3%, A and the bands 36.3% and 5.5%, B 32.7% and 5.6%.

- *Across depths* (A, snot88's code brought onto `pre261`; its branch,
  `b41fd80e1`, is not merged): on the three it is what snot88 found, two points nearer and seen nearer from the
  sides (0.532 against 0.565), in no more parts or time; the faces in a
  turned cube left nearest an upright part fall from 10.6% to 7.0% of Bob's
  and 6.7% to 3.6% of the bunny's. But it turns fewer cubes on every model:
  each cube's checks reach into its wedge, the core between it and the
  band's face, so a cube is refused where the wedge runs through another
  shell's plates (`crossed`: 7.9% of the bunny's steep faces, 7.6% of the
  armadillo's), where a cap stands over it, or where the core behind the
  band's face is thin (`backed`: the armadillo 8.5% to 14.3%). The fox at 48
  studs turned 51 of its cubes where `pre261` turns 86, the armadillo 204 of
  279, the Utah teapot 91 of 135.
- *Its refusals at their own depth* (B): each cube a band refused for its
  wedge alone is tried again as every depth was before. The cubes come back
  (Bob 255 of 258, the bunny 474 of 494), but not the error: where turned,
  the fox's steep faces stand 25.6° from the model against `pre261`'s 21.5°,
  the milk truck's 10.0° against 8.8°. A shell three cubes deep lays the
  outer cubes' wedges as plates on their sides from the band's face out,
  and on a thin or flat body those stand further off than the same side laid
  a depth at a time. All 84 of `brickify_probe` pass on it (the blue bunny
  at 20 studs 97.7% in a part), and so do `brickify_buy_probe`,
  `snot_probe`, `shapes_probe`, `balance_probe`, `stability_probe`,
  `brickify_worker_probe` and `techniques_probe`: it fails on likeness and
  parts, not on holding.
- *The bands*: five points more on the three, as the sixth round found, but
  `brickify_probe`'s hollow sphere lost 8 parts to the mend and its ramp
  came out in cheese slopes, and Bob stands further off from the sides. A
  row on its side is two and a half plates; a band of three or four plates
  is still a staircase of its own.
- *A shallower core* is the only lever that reaches 3DBenchy (23% to 31% a
  stud deep), and alone it is the only one that turns more on every model:
  44.9% of the fourteen's steep faces and 6.7% nearer, against 39.6% and
  5.6%. But the joints it leaves are what the second round found at two
  studs: the weight of a shell on side studs in a core a stud thick, on stud
  joints Balance weighs without the side studs (the fox at 48, a 1 x 2 brick
  on one stud of a 1 x 3 plate, 110 g, 10.3 times its load), and the mend
  takes the figure's loose parts out (39 against 6).
- *From 63 degrees*: Bob 74% turned with the bands, but the mend takes parts
  out of 3DBenchy every time.

**Parts.** `pre261` itself is over the bar's 25% on three of the fourteen at
48 studs (the bunny 1.27, the armadillo 1.26, the milk truck 1.25 times
their studs-up builds): a turned side is plates on their sides where studs
up lays bricks. The bar was first set against m137's turned build (1.15
times it); against studs up it holds a model that is mostly side.

![Bob, the Stanford bunny and 3DBenchy at 48 studs: studs up, pre261, then across depths with its refusals at their own depth](brickify/unit5-seventh-48.jpg)

*Bob, the Stanford bunny and 3DBenchy at 48 studs, drawn by the app's camera
on the GPU: studs up, `pre261`, then B. Turned, Bob's ring and the bunny's
back lose the studs-up build's terraces; between `pre261` and B little
changes to the eye. 3DBenchy's hull is the same stack of studs-up rows in all
three: its walls, which no cube reaches. Front views with the runs.*

**What is next, and why it is not this unit.** Each is a construct or a
check of its own, not a rule inside the cubes.

1. **3DBenchy's walls** (57% of its steep faces, 19 points of the three's
   mean): a wall one or two studs thick has no core behind its cube and its
   two faces cancel in it. Laid on its side it needs its own construct: a
   column of bricks with studs on two opposite sides (47905) on the wall's
   middle line, plates on their sides on both faces, held through the wall,
   and the cubes cut again a stud across so a two-stud wall's faces fall in
   two cubes. Without it, every cube facing out turned would give 3DBenchy
   at most 53%, and the three 80% only with every one of Bob's and the
   bunny's turned too (96% and 91%); a turned cube turns 88% of its faces,
   so about 70%.
2. **A Balance that sees side studs**: a core a stud deep already turns
   more on all fourteen (above), and every lever that turned more of a thin
   body left a stud joint past its load in the core behind a shell. With
   side studs weighed, a shell could hang from what really holds it, and
   3DBenchy's and the bunny's `backed` cubes (16.7%, 5.9%) could turn.
3. **The seam where a shell ends** (snot100's finding, and A's): across
   depths takes the faces left nearest an upright part down by a third, but
   lays a thin body's turned faces worse. A shell across depths whose outer
   cubes keep their own face, the wedge laid by the core as bricks, would
   keep both.

The 30% bar cannot be met by turning more: in the study of 2026-10-21 the
turned faces stood 28.8° from the model at 48 studs and a top of the same
lean 26.0° (the fourteen's mean), so even every steep face turned and laid
as well as a top is 23.1% nearer. Beating it needs the lean itself laid
nearer, a side's slopes along its rows and across its depths, not more
cubes.

### The eighth round: Balance sees side studs, and the core a stud deep still fails (2026-11-26)

The seventh round's second cause, taken up: teach Balance the side studs,
then lay the core a stud deep again (`SNOT_TRY=back1`, the seventh round's
"alone" arm) and make it the default if every guardrail holds. Unit
`snot6`, from `pre261` (`e9d97319`). Both arms laid from one locked snapshot
(`f3adb076`, the Balance below) at the same moment, the fourteen at 48
studs, measured by the arms' own `cubes_why`, `bar.py`, `hold.py` and
`means.py`. Scripts, runs, diagnostics and pictures in
`bench/results/snot6-2026-11-26`.

**In short. NO-GO, and not for want of side studs.** Balance already
weighed a part held by its side studs as it weighs one on top: the joint
square to the studs, where they are, at 1 N a stud times its lever, and let
go of where a stud of that part lets go. Brackets (99781), 87087, 11211 and
30414 came out as worked by hand. One holder did not: a headlight brick
(4070), now fixed. With it, the core a stud deep turns 44.9% of the
fourteen's steep faces against `pre261`'s 39.6% and stands 6.7% nearer than
studs up against 5.6%. But the fox still hangs a piece from one stud at 10.3
times its load, and the figure still loses both hands to the mend. Balance
reads both right. So the code stays `pre261`'s; the flags are at `f8d0d754`.

**Balance's rule for a side stud** (`Stability.stud_joints`, then
`Balance._bridge_of_studs`): where every stud joining two parts points
sideways, the joint is a plane square to them, through their feet, its
corners half a stud past the outer studs. The moment about each corner is
weighed against the same working load as studs on top, 1 N a stud times its
lever (0.4 N·cm for one stud). `side_studs_probe` builds each case from the
parts' own connectors and checks it against the rule worked by hand:

| Held by | Load | Balance | By hand |
|---|---|---|---|
| Two 99781 brackets' four side studs, a 1 x 4 plate, 24 plates out from it | 1.60 N·cm on four studs | 0.66 N·cm, holds | 0.66 |
| One 4070 headlight's side stud, eight 1 x 2 bricks out | 0.40 N·cm on one stud | 0.72x, holds | |
| The same, twenty bricks out | 0.40 N·cm | 1.71 N·cm, 4.3x, past where it lets go (1.23) | 1.706 |
| One 87087's side stud, the same eight and twenty | 0.40 N·cm | 0.72x and 1.71 N·cm, as the headlight | |
| A 30414's four side studs, two bricks out, then 32 | 1.60 N·cm | holds, then 8.27 N·cm | 8.27 |
| A plate a stud off an 87087's stud, and against a plain brick's side | | held by nothing | |

**The headlight.** A 4070's stud stands in a recess, and a plate on it
reaches back into the brick's cover. The lift (the cells one part covers
over another) counted that as one resting on the other, with as many studs
as the side stud's tip found, and the tip's reading gave way to it: the
joint was weighed flat, across the 2.5 LDU the covers overlap. Eight bricks
out read 2.31 times the working load where on an 87087 they read 0.72, and
twenty read 17.4 times against 4.3. Now, where every stud joining a pair
points sideways and none up or down, the joint is weighed where those studs
are (`f3adb076`).

**The lever over the fourteen**, at 48 studs, `pre261` against the core a
stud deep, laid at the same moment:

| | `pre261` | A stud deep |
|---|---|---|
| The three's steep faces turned | 45.9% | 49.3% |
| The three, nearer than studs up | 7.1% | 7.7% |
| The fourteen's steep faces turned | 39.6% | 44.9% |
| The fourteen, nearer than studs up (the study's ceiling 23.1%) | 5.6% | 6.7% |
| More turned | | 12 of 14 (the tholos and the Bell X-1 the same) |
| Nearer, by 0.05° or more | | 9 of 14 (the avocado and milk truck within it, the tholos and the Bell X-1 the same, Spot 0.06° further) |
| The three seen from the sides (Hausdorff95, studs) | 0.565 | 0.552 |
| Parts, times studs up (the fourteen) | 1.132 | 1.140 |

**The guardrails.**

- *A joint past its load*: the fox, two (a 1 x 2 brick on one stud of a 1 x 3
  plate, 110 g, 10.3 times; a 1 x 4 brick on two studs of a 1 x 2, 109 g,
  2.9 times), where `pre261` has one, 1.8 times. Everything else none.
- *Time*: the fox 2.76 times `pre261`'s (19.4 s against 7.0): 11.2 s of it
  laying the cubes about its joint upright again, which leaves it no lighter.
  3DBenchy 1.46 times; the rest 0.69 to 1.24.
- *The mend*: the figure 39 parts out against 6, the armadillo 4 against 0.
- *In a part*: the Hayes bust 97.2% (99.0%), the toy car 97.6% (98.3%),
  over the 97%.
- *Parts*: the bunny 1.27 and the armadillo 1.27 times studs up, as on
  `pre261` (1.27, 1.26).

**Why each fails, read off the parts' own shapes** (`side_studs_diag.gd`,
`side_studs_diag2.gd`: every stud of a part into a socket of another, from
the connectors, not the lattice):

- *The fox*: the 1 x 2 brick's joint holds a piece of 181 parts, the turned
  side facing -x with its thirteen 87087 and six 11211 and the core a stud
  thick behind it. That piece has one stud into the rest of the fox. Where
  it meets the body, along a plane across z, 70 pairs of parts touch with no
  stud between them. Balance weighs the one stud there is.
- *The figure*: before the mend, both hands at the ends of the arms float,
  59 parts. A stud deep, each hand's front (-z) turns, two 11211 with a
  1 x 2 plate on their side studs; the plates that ran from the arm into
  the hand are gone, and what is left of the hand meets the arm side by side
  and under tiles and slopes, no stud of either into the other (0 of the 59).
  On `pre261` the hands are held and 4 other parts float; a stud deep, the
  figure's cubes refused for no core behind (`backed`) fall from 504 to 272
  and those turned rise from 86 to 151.

So the seventh round's guess, that Balance left the side studs out, was
wrong for these: both are a thinner core leaving too few studs across a
cut, and the check is right that they would come apart. A shell turned on a
core a stud deep needs a bond of its own: a brick or plate laid across the
plane where the thinner core meets the body, or, where a joint is past its
load beside a shell, a prop that takes side studs too (`Brickify._prop`
reaches only studs that point up).

![Bob, the Stanford bunny and 3DBenchy at 48 studs: studs up, pre261, then the core a stud deep](brickify/unit6-eighth-48.jpg)

*Bob, the Stanford bunny and 3DBenchy at 48 studs, drawn by the app's camera
on the GPU: studs up, `pre261`, then the core a stud deep. 3DBenchy's bow
turns (23% to 31% of its steep faces); Bob and the bunny change little to
the eye. Front views with the runs.*

### The ninth round: tied back across the thin core, the core a stud deep holds (2026-11-26)

The eighth round's two causes taken up, and the core a stud deep made the
default. Units `snot7` (from the eighth round's `fd9fa8a5`: the bond, the
cube rule, the default, `0073022a`) and `snot8` (`pre261` merged at
`b7489338`, two faults mended, `9d5fa9b4`). The fourteen at 48 studs laid
from locked snapshots, `pre261` (`snot7base`) and this (`snot8final`), the
two arms of each set started at the same moment, and measured by the arms'
own `cubes_why`, `bar.py`, `hold.py` and `means.py`; the four slowest timed
again as pairs, both builds started together in one heavy slot, three each.
Scripts, runs and logs in `bench/results/snot8-2026-11-26`.

**In short. GO.** At 48 studs the fourteen turn 44.8% of their steep faces
(`pre261` 39.6%), lay them 6.7% nearer the model than studs up (5.6%),
turn less on none and lay nearer on 11. Every one is one piece and passes
its check with no joint past its load, 97.4% or more in a part, in at most
1.055 times the parts, and the six timed as pairs take at most 1.24 times
(median). The three (Bob, the bunny, 3DBenchy) turn 49.2%, 7.8% nearer
(`pre261` 45.9%, 7.1%): more than any round before with its guardrails
held, and still far from the 80% and 30% the plan asks.

**The bond** (`Brickify.Laid.bond`). Where a piece meets the rest side by
side along a plane with no stud across it, a builder ties it back with a
plate or brick laid across, and Brickify now does the same: a plain plate or
brick of the piece and one of the rest beside it, of one colour, laid again
as that level of the two with a part of the core's that crosses the plane, a
stud or more on each side and its studs in both (a brick whose course is
not the other's is laid as the three plates it is). The strongest
tie first (the most studs on its weaker side, then the fewest parts more),
then each as far up or down the plane from those laid as there is, two
plates or more apart: three levels for a joint past its load (`BOND_TIES`,
in the props, before a pillar), two for a piece nothing holds
(`BOND_TIES_LOOSE`, in the mend, before it takes the piece out).
`bond_probe` builds each case by hand and reads every tie off the parts' own
connectors (16 checks). The fox's head, hung from one stud of a 1 x 3 plate
at 10.3 times its load, is tied back: nothing of the fox is past its load.

**The cube rule** (`Shapes.Plan`). A cube is turned with a stud of core
behind it (`CUBE_BACK` 1, was 3); backed by less than three
(`CUBE_HOLDS`), only where the studded core behind it runs on into the
model for 600 plates (`CUBE_REACH`, `_runs_on`) without passing through the
cube or another shell. A stud deep, the figure's right hand, set a stud back
from its arm, was turned at its front and held to the arm through that cube
alone; it is refused there now (4 cubes, `cut`), and the figure mends 7
parts out (studs up 6, the eighth round 39).

**Two faults `snot8` mended.**

- *The turned block's studs.* `brickify_probe`'s turned block at 24 studs
  was 96.5% in a part, under the 97%: 201 of its 6,480 studs and plates were
  a shell's, with no part of the shell there (`snot_gaps.gd -- block:24`). A
  cube's shell gives up the plates over the side-stud bricks other shells
  laid in the core, as their studs stand into those plates, but it read
  those bricks by column, and a shell lays one every second row: only the
  last one laid in a column was seen. A stud deep, the block's shells facing
  +z lie a step in front of others; they took 15 plates over those bricks'
  studs, the parts there were let go at the last lay, after the core had
  been laid without them, and the prune let go of what they held. Every brick
  in a column is seen now, in the plain shells' rule too: the block 99.2%
  in a part (`pre261` 99.7%), the forty-stud bunny 99.1% (98.8%).
- *What a tie leaves past its load.* `snot7`'s own runs had the toy car with
  seven joints past their load at 34 times (a 1 x 2 plate's column under a
  fender) and Smithsonian-2 one at 1.1, where `pre261` had none. The props
  tie first, and a tie lays the parts beside its joint again, so the rest of
  that piece's joints wait for the next weighing; with one weighed round, the
  toy car, tied once, was no better, and the whole round was undone. A second
  weighed round now lays pillars alone for what is left: the toy car 6 parts
  propping and none past, Smithsonian-2 4 tied and 4 propping and none past.

**The fourteen at 48 studs**, `pre261` against this, laid at the same moment:

| Model | Steep faces turned | Nearer than studs up | Parts (x `pre261`) | In a part | Mended |
|---|---|---|---|---|---|
| Bob | 56% → 56% | +9.5% → +9.7% | 4,067 (1.000) | 99.3% → 99.3% | 1 → 1 |
| Stanford bunny | 59% → 60% | +9.1% → +9.5% | 6,629 (1.013) | 99.4% → 99.5% | 1 → 1 |
| 3DBenchy | 23% → 31% | +1.6% → +3.4% | 3,159 (1.013) | 99.6% → 99.5% | 1 → 1 |
| Armadillo | 49% → 51% | +5.2% → +6.3% | 3,698 (1.010) | 98.4% → 98.2% | 0 → 4 |
| Avocado | 58% → 59% | +6.0% → +6.3% | 4,373 (1.005) | 98.9% → 99.2% | 0 → 0 |
| Figure | 24% → 31% | -4.4% → -2.6% | 2,678 (0.999) | 98.7% → 98.3% | 6 → 7 |
| Fox | 47% → 53% | +14.3% → +15.3% | 1,027 (1.019) | 98.4% → 97.8% | 8 → 8 |
| Milk truck | 69% → 69% | +23.5% → +23.7% | 3,885 (0.996) | 99.5% → 99.5% | 0 → 0 |
| Objaverse | 4% → 4% | +0.0% → +0.3% | 10,875 (1.010) | 97.0% → 97.5% | 351 → 221 |
| Smithsonian-1 | 23% → 40% | +1.0% → +6.0% | 6,207 (1.055) | 99.0% → 97.4% | 3 → 0 |
| Smithsonian-2 | 14% → 14% | -3.2% → -5.0% | 633 (0.969) | 99.1% → 98.4% | 9 → 18 |
| Spot | 63% → 64% | +12.9% → +12.9% | 5,241 (1.003) | 99.1% → 99.1% | 0 → 0 |
| Toy car | 31% → 47% | +4.9% → +8.5% | 3,131 (1.020) | 98.3% → 97.5% | 20 → 20 |
| Utah teapot | 35% → 47% | +5.7% → +7.0% | 3,611 (1.031) | 99.4% → 99.4% | 0 → 0 |
| **The fourteen** | **39.6% → 44.8%** | **+5.6% → +6.7%** | 1.132 → 1.147 x studs up | | |

It turns less on none and lays nearer on 11 (`snot7` 44.9%, +6.7%, nearer on
10). The turned block's fix changes no model of the fourteen but by a few
parts: each is in a part as much as on `snot7` or 0.2 points more (Benchy,
the bunny, Smithsonian-1, Spot, the teapot, the avocado). Smithsonian-1
turns most (23% to 40%: 1,305 of its steep faces were refused for want of
core behind them, three studs on `pre261`; a stud deep, 78) and gives up most in a part (99.0% to 97.4%; not
traced here, `snot_gaps.gd` would say which). Smithsonian-2 lays a little
farther (-3.2% to -5.0%) on the same 14% turned, and mends 18 parts out
against 9, as on `snot7`.

**The guardrails.** Every one of the fourteen is one piece, its check
passing, with no joint past its working load (`pre261` had two on Objaverse
and one on the fox; `snot7` seven on the toy car and one on Smithsonian-2),
97% or more in a part (least Smithsonian-1 97.4%, Objaverse and the toy car
97.5%), and at most 1.055 times `pre261`'s parts.

**Time.** The bench's two arms start together but lay their models in turn,
`pre261`'s with studs up beside each, so a model's two builds meet other
loads: there Smithsonian-2 took 1.64 times on `snot7` doing the same work,
and on this the toy car and the teapot 1.69. So the four slowest of `snot7`'s
runs, and the toy car and Smithsonian-2 from this one, were laid again as
pairs, both builds started together in one heavy slot (together 85% to 99%
of the longer's span), three each, at loads of 37 to 107:

| Model | `pre261` | This | Each pair | Median |
|---|---|---|---|---|
| Utah teapot | 23.4-32.5 s | 27.4-36.6 s | 1.16, 1.17, 1.12 | 1.16 |
| Spot | 34.7-38.4 s | 35.4-39.5 s | 1.02, 1.02, 1.03 | 1.02 |
| Armadillo | 34.3-42.9 s | 42.0-60.6 s | 1.22, 1.24, 1.41 | 1.24 |
| Smithsonian-1 | 66.6-92.4 s | 68.9-106.2 s | 1.06, 1.03, 1.15 | 1.06 |
| Toy car | 117.4-132.2 s | 121.4-142.0 s | 1.13, 1.07, 1.03 | 1.07 |
| Smithsonian-2 | 23.9-38.3 s | 29.7-49.4 s | 1.16, 1.29, 1.24 | 1.24 |

Each is within 1.5 times. The armadillo is the slowest, its third pair the
widest (1.41) at the lightest load; where its time goes was not traced.

### The tenth round: what leaves steep faces stacked, and a lost region laid again in place (2026-11-26)

This round counts every steep face the ninth round leaves stacked, sorted by
why, and tries one lever on the largest single cause. Unit `snot9`, from
`pre261` at `29c04776`. The count reads `pre261`'s own turned builds of the
fourteen at 48 studs. These are the ninth round's runs from `snot8final`;
Brickify lays a model the same way each time. Each steep face the bench sees
from its 14 views (`brickify_bench.py faces`) gets one cause:

- If the face lies in a cube that was asked for, the cause is whatever that
  build's own `cubes_why` records for the cube.
- Where no cube was asked, the cube rule is worked again from the mesh.

Scripts, logs and pictures are in `bench/results/snot9-2026-11-26`.

**In short: NO-GO.** The largest single cause is not one of the cube rule's
refusals. It is the fallback that lays the whole model again:

- Two of the fourteen, the Bell X-1 and the temple, are laid again whole with
  every side studs up, because their turned build leaves a region of the
  model out.
- That leaves 13.0% of the fourteen's steep faces stacked (the mean of the
  models, as the bar takes it; 8.1% of all their faces).

The lever lays only that region again upright, as a joint past its load is.
It did not hold:

- On the Bell X-1 it keeps 35 of the 40 turned cubes, but only 95.8% of the
  model is in a part, under the 97% guardrail.
- On the temple the lost region is its moon on its stick. Every build loses
  it, turned or not, so the patch has nothing to undo there.

Nothing shipped. The patch is kept on the branch `snot9-patch` (`3c84b38e`).

#### The count

| Model | Steep faces | Turned | In a turned cube, nearest part upright | In a part (laid again whole) | Joint load | Too thin | Too small | Past the model | Band between phases | Cap or cover | Core behind | Leans too far | No anchor | Unsure |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Armadillo | 41,634 | 51.2% | 7.2% | 0.0% | 0.0% | 7.0% | 2.6% | 8.3% | 7.8% | 3.1% | 4.1% | 7.6% | 0.8% | 0.3% |
| Avocado | 76,696 | 59.2% | 8.6% | 0.0% | 0.0% | 0.0% | 2.9% | 5.6% | 4.3% | 4.9% | 2.2% | 11.3% | 0.0% | 1.0% |
| 3DBenchy | 53,016 | 31.0% | 5.4% | 0.0% | 0.0% | 40.4% | 2.4% | 3.0% | 6.9% | 3.3% | 2.6% | 4.7% | 0.1% | 0.2% |
| Bob | 36,234 | 56.3% | 10.8% | 0.0% | 0.0% | 0.0% | 2.4% | 11.9% | 13.5% | 2.5% | 0.0% | 2.4% | 0.0% | 0.3% |
| Character | 41,156 | 31.2% | 4.9% | 0.0% | 0.0% | 20.0% | 3.2% | 9.2% | 4.6% | 9.6% | 12.5% | 3.1% | 0.9% | 0.7% |
| Fox | 32,362 | 52.9% | 6.5% | 0.0% | 0.0% | 13.4% | 2.6% | 4.9% | 8.4% | 3.9% | 2.6% | 4.5% | 0.0% | 0.2% |
| Milk truck | 86,355 | 68.9% | 3.2% | 0.0% | 0.0% | 14.1% | 0.6% | 2.7% | 4.1% | 2.5% | 2.9% | 0.7% | 0.1% | 0.2% |
| Temple (Objaverse) | 48,348 | 4.0% | 0.0% | 96.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| Smithsonian-1 | 49,824 | 40.3% | 10.5% | 0.0% | 0.0% | 8.2% | 3.5% | 7.6% | 9.1% | 8.6% | 2.0% | 9.2% | 0.5% | 0.4% |
| Bell X-1 (Smithsonian-2) | 9,924 | 13.6% | 0.0% | 86.4% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% | 0.0% |
| Spot | 57,073 | 64.4% | 7.8% | 0.0% | 0.0% | 0.6% | 2.4% | 7.2% | 6.1% | 3.5% | 2.1% | 5.7% | 0.1% | 0.1% |
| Stanford bunny | 56,078 | 60.4% | 7.3% | 0.0% | 0.0% | 3.8% | 2.5% | 7.7% | 6.7% | 4.4% | 3.0% | 3.4% | 0.2% | 0.6% |
| Toy car | 43,767 | 46.9% | 16.4% | 0.0% | 0.0% | 14.2% | 1.1% | 7.5% | 4.0% | 8.1% | 0.1% | 1.3% | 0.0% | 0.5% |
| Utah teapot | 45,237 | 47.0% | 6.6% | 0.0% | 0.0% | 8.0% | 3.7% | 11.4% | 5.0% | 9.6% | 3.5% | 4.6% | 0.2% | 0.3% |
| **Mean of the models** | | **44.8%** | **6.8%** | **13.0%** | **0.0%** | **9.3%** | **2.1%** | **6.2%** | **5.8%** | **4.6%** | **2.7%** | **4.2%** | **0.2%** | **0.3%** |
| **All, faces** | 677,704 | 328,794 | 47,163 | 54,988 | 0 | 65,463 | 14,830 | 42,024 | 39,055 | 31,795 | 18,809 | 30,920 | 1,396 | 2,467 |
| **All, share** | | 48.5% | 7.0% | 8.1% | 0.0% | 9.7% | 2.2% | 6.2% | 5.8% | 4.7% | 2.8% | 4.6% | 0.2% | 0.4% |

What each cause is, as the code has it:

- **Turned**: the nearest part faces out the way the face does.
- **In a turned cube, nearest part upright**: the face lies in a cube laid on
  its side, but the part nearest the face is an upright one, such as a
  shell's end or the seam between two shells.
- **In a part (laid again whole)**: a guardrail. The turned build left a
  region of the model out (`_lost`), so the whole model was laid again with
  the bond, near and turning all off, and the build that filled more was
  kept.
- **Joint load**: a guardrail. The face was laid again upright about a joint
  past its load. There is none at 48 studs.
- **Too thin**: in every cube phase, the face's sides cancel; the wall is
  thinner than a cube.
- **Too small**: there is too little surface in a cube, or too few plates
  (`few`).
- **The cube rule**, its five tests:
  - past the model (`beyond`, `moved`);
  - a band between two phases (`shelled`, `crossed`);
  - a cap, or its shell's cover (`capped`, `uncovered`, `lost`);
  - too little core behind (`backed`, `cut`);
  - leaning too far for any cube to face out (60 to 65 degrees, rims).
- **No anchor**: no side studs to hang the cube from (`unanchored`).
- **Part count and time**: no faces. Nothing in the plan refuses a cube for
  either; both are judged afterwards, on the whole build.

Grouped by the brief's reasons:

| Reason | Mean of the models |
|---|---:|
| The cube rule's five tests | 23.4% |
| The guardrails | 13.0% |
| Too thin or too small | 11.4% |
| No anchor | 0.2% |

The cube rule is five tests, each with its own root. The largest single cause
is the whole model laid again, and it is the one lever this round takes. Both
models it falls on are shown below:

- green: steep faces turned;
- red: faces stacked because the whole model was laid again;
- amber: faces stacked for any other reason;
- grey: faces not steep.

![The Bell X-1 at 48 studs on pre261, its steep faces by cause: 14% turned (green), 86% stacked because the whole was laid again (red)](brickify/unit6-tenth-bell-x1-48.jpg)

![The temple at 48 studs on pre261: 4% turned, 96% stacked because the whole was laid again](brickify/unit6-tenth-temple-48.jpg)

#### Why the whole is laid again

Both turned builds leave cells unfilled beside their cubes.

The Bell X-1:

- Its turned build has 92.75% of its cells in a part.
- It leaves three regions out (67, 47 and 38 cells): its two wings, beside
  its turned flanks, and a third thin region.
- Laid again whole and upright, it has 98.37% in a part, with 52 cells still
  left out.

The temple:

- Its turned build has 94.63% in a part (96.49% before the mend). It loses
  the moon on its stick, 475 cells.
- Laid upright with nothing turned, it has 97.47% (99.99% before the mend),
  and the moon is still lost (456 cells).
- So the moon is not the turned build's loss. The 2.8 points between the two
  builds lie elsewhere, among the cubes.

#### The lever, and why it fails

The change is in `Brickify.build`. Where the turned build leaves a region
out, that region alone is laid again with its sides upright about it, by the
joint relay's own `_upright_about`. The turned build is kept everywhere else.
The patched build is kept only if all three hold:

- it leaves no region out;
- it puts no joint further past its load;
- it fills at least as much as before.

The patch never runs on the twelve models that leave no region out, so their
builds are unchanged. On the Bell X-1:

| Variant (Bell X-1, 48 studs) | Turned cubes | In a part | Left out | Kept |
|---|---:|---:|---|---|
| `pre261`: the whole laid again | 0 | 98.37% | 52 cells | as now |
| The lost regions laid again upright | 35 of 40 | 95.80% | no region | yes: under 97% |
| The same, small capped pieces dropped only beside a shell | 35 of 40 | 95.54% | no region | yes: under 97% |
| The same, plus every cell left within a stud of a turned cube | 8 of 40 | 97.43% | a 59-cell region in a wing | no: the whole laid again |

On the temple, no turned cube lies near the moon. `_upright_about` has
nothing to undo, so the whole model is laid again as before.

The one model the lever changes fails the in-a-part guardrail, so the
fourteen were not laid again: twelve are unchanged by construction, and the
temple is unchanged. No time pairs or probes were run, since nothing ships.
The patch costs 5.4 to 9.1 s on the Bell X-1.

### The eleventh round: what a shell cuts off goes to the stitch, and a part a plate thick is laid two (2026-11-26)

This round finds why a turned build leaves cells unfilled beside its cubes,
on the two models it is thrown away for, and fixes the root. Unit `snot10`,
from `pre261` at `9d63bb90`. Scripts, logs and pictures are in
`bench/results/snot10-2026-11-26`.

**In short: GO.** The Bell X-1 at 48 studs keeps its sides turned (35
cubes, 98.4% of it in a part, no region lost) where `pre261` threw them
away and laid it again studs up. Over the fourteen, turned rises from
44.8% to 45.5%, and every model has more of it in a part (up to 1.5 points
more). One guardrail is missed on its letter: the Bell X-1 has 1.10 times
`pre261`'s parts, because `pre261`'s build of it was laid studs up (its
own turned build has 1.12 times its studs-up build's parts; the other
thirteen models have 1.08 to 1.29 times).

#### Why the cells are left

`diag10.gd` lays a model as `snot_gaps.gd` does and names, for each region
of cells no part fills after the mend, what took its cells: a cut before
the check, a shell's plate with no part, the mend, or nothing.

The Bell X-1 (3,187 cells; turned, 92.75% in a part and three regions out):

- **Its two wings beside the turned flanks** (67 and 47 cells) **and its
  tail** (38 cells). These were pieces of the core lying wholly beside a
  shell, and `Shapes.lay` took them out before the stitch ran
  (`cut_off(true)`). The stitch never saw them. Given to the stitch, it
  joins all of them but one wing's tip.
- **That wing's tip** (42 cells), which the build laid again studs up also
  leaves out. It is measured one plate thick. `_thin` made a part two
  plates thick only where the surface passed through cells it had not
  measured. A cell measured one plate thick stayed one plate thick, its
  plates side by side in one layer held nothing, and the check took them
  out.
- What is left once both are fixed: 26 plates of shells that no part fills,
  22 tiles under a shell's foot with air under them, and a dozen single
  cells.

The temple (31,631 cells; turned 94.63%, laid again studs up 97.47%):

- **The moon on its stick** (456 to 475 cells) is lost by every build,
  turned or upright.
- **The rest of the gap** is pieces that the cuts after the stitch
  (`cut_off`, `caps_apart`) take out before the check, among them bricks
  standing on the ground at its base. Kept for the mend, it ties them back:
  97.20% with every cut kept, but 35 joints past their load.

Keeping every cut for the mend is too blunt. The cuts after the stitch take
out what the mend would take out anyway, one check sooner:

- the hollow sphere at 24 studs loses the same 16 parts either way, and
  `brickify_probe`'s "nothing taken out" fails when the mend does it;
- on Bob, the bunny and 3DBenchy at 48 the mend then takes out 31 to 36
  parts where `pre261` takes out 1, at 1.38 to 1.63 times the time.

| Variant (turned, not laid again) | Bell X-1 in a part | Regions out | Temple in a part | Temple's joints past load |
|---|---:|---|---:|---:|
| `pre261` | 92.75% | 67, 47, 38 | 94.63% | 4 |
| every cut kept for the mend | 96.17% | 42 (wing tip) | 97.20% | 35 |
| every cut kept, a part a plate thick laid two | 98.24% | none | 97.93% | 0 |
| a part a plate thick laid two only | 97.04% | 42 (the tail) | | |
| **no cut before the stitch, a part a plate thick laid two (this round)** | **98.36%** | **none** | **95.69%** | **0** |

#### The change

1. **No cut before the stitch.** `Shapes.lay` still joins at once what a
   shell cuts off where it meets the core (`join_cut_off`). It no longer
   takes out what lies wholly beside a shell before the stitch runs. What
   the stitch leaves apart is taken out before the check as before
   (`cut_off`, `caps_apart`).
2. **A part a plate thick is laid two** (`Brickify._two_plates`). Every
   cell with nothing over or under it, measured or thin, gets the cell
   under it (over it on the ground), and its column is laid plain, as only
   the thin parts' were.
3. **Laid again only to win something back** (`Brickify._wins_back`). A
   build laid again studs up and unbonded, because the first left a region
   out, is kept only if it wins back a region the first left out, or fills
   more than half a point more. It changes nothing on the fourteen today:
   the temple's turned build is 2.5 points short of its upright one.

**The fourteen at 48 studs**, `pre261` against this, each set of models
laid by both at once (snot8's judge):

| Model | Steep faces turned | Nearer than studs up | Parts (x `pre261`) | In a part | Mended |
|---|---|---|---|---|---|
| Bob | 56% → 55% | +9.7% → +9.5% | 4,104 (1.009) | 99.3% → 99.5% | 1 → 1 |
| Stanford bunny | 60% → 60% | +9.5% → +9.5% | 6,631 (1.000) | 99.5% → 99.5% | 1 → 1 |
| 3DBenchy | 31% → 31% | +3.3% → +3.1% | 3,164 (1.002) | 99.5% → 99.5% | 1 → 1 |
| Armadillo | 51% → 50% | +6.4% → +6.5% | 3,752 (1.015) | 98.2% → 98.6% | 4 → 0 |
| Avocado | 59% → 58% | +6.3% → +7.3% | 4,411 (1.009) | 99.2% → 99.5% | 0 → 0 |
| Figure | 31% → 31% | -2.7% → -2.5% | 2,733 (1.021) | 98.3% → 99.1% | 7 → 3 |
| Fox | 53% → 51% | +15.3% → +15.4% | 1,049 (1.021) | 97.8% → 98.3% | 8 → 8 |
| Milk truck | 69% → 68% | +23.7% → +25.2% | 3,895 (1.003) | 99.5% → 99.6% | 0 → 0 |
| Objaverse (the temple) | 4% → 4% | +0.0% → -0.3% | 10,744 (0.988) | 97.5% → 98.2% | 221 → 179 |
| Smithsonian-1 | 40% → 40% | +6.0% → +5.7% | 6,286 (1.013) | 97.4% → 98.4% | 0 → 1 |
| **Smithsonian-2 (the Bell X-1)** | **14% → 31%** | +0.0% → +0.4% | **697 (1.101)** | 98.4% → 98.4% | 18 → 0 |
| Spot | 64% → 64% | +12.9% → +12.8% | 5,270 (1.006) | 99.1% → 99.2% | 0 → 0 |
| Toy car | 47% → 47% | +8.3% → +8.4% | 3,267 (1.043) | 97.5% → 99.0% | 20 → 2 |
| Utah teapot | 47% → 46% | +7.0% → +7.1% | 3,625 (1.004) | 99.4% → 99.4% | 0 → 0 |
| **The fourteen** | **44.8% → 45.5%** | **+7.0% → +7.1%** | 1.144 → 1.152 x studs up | | |

Every model is one piece, with no joint past its load, and at least 98.2%
of it in a part (`pre261`: 97.4%). Timed in same-moment pairs, two for each
of the six models that took longest in the bench, it takes 1.07 to 1.41
times as long: 3DBenchy 1.07, the bunny 1.16, Bob 1.17, the avocado 1.20,
Spot 1.40 and Smithsonian-1 1.41. The other eight took at most 0.99 times
as long in the bench, the Bell X-1 0.36 (it is no longer laid twice).

The extra time is the stitch's, which now gets the pieces once cut before
it. On Smithsonian-1 its rejoining goes from 25 to 48 s and the mend from
16 to 29 s; on Spot the rejoining goes from 4 to 21 s.

- **It turns less on seven models**, by one or two points. The same cubes
  are turned: the fox 105 against 104, the milk truck 529 against 529
  (`why.txt`). The judge counts a steep face as turned when the part
  nearest it lies on its side. The pieces once cut before the stitch are
  now kept, and some of them are nearer a steep face than the turned part
  beside them.
- **The Bell X-1 turns 35 cubes.** The judge gives it 31% turned, against
  the 14% it gives `pre261`'s studs-up build. Its turned build has 697
  parts, 1.12 times its studs-up build's 624.
- **The temple is still laid again studs up.** Its turned build is 95.69%
  in a part, its studs-up one 98.17%; the region rule does not change
  that.

![The Bell X-1 at 48 studs: on pre261 laid again with its sides upright (left, 633 parts), on snot10 with 35 cubes turned and its right wing's tip held (right, 697 parts)](brickify/unit6-eleventh-bell-x1-48.jpg)

### The twelfth round: a sliver of the model past a turned cube is laid by the cube's shell (2026-11-27)

This round counts what leaves a steep face stacked on today's `pre261`, with
the cube rule split into its five tests, and changes the largest of them at
its root. Unit `snot11b`, from `pre261` at `87461726`. Scripts, logs and
pictures are in `bench/results/snot11-2026-11-27`.

**In short: GO.** A sliver of the model, fewer than four plates, standing
in the cube past a steep cube no longer leaves that side stacked: the
cube's shell lays it. Over the fourteen at 48 studs, turned rises from
45.5% to 47.6% and nearer than studs up from +6.8% to +7.3%. Every model
is one piece, with no joint past its load, at least 97.6% of it in a part,
and at most 1.023 times `pre261`'s parts. In same-moment pairs it takes at
most 1.26 times as long (Spot). "Past the model" goes from 7.8% of the
steep faces to 3.4%.

#### What leaves a steep face stacked

`study11.py` (the tenth round's `study9.py`, every reason kept per phase)
read both arms of the bench at 48 studs, and `refusals.py` and `coarse.py`
made the table. Each share is the mean over the fourteen models of their
steep faces.

| Why a steep face is left stacked | `pre261` | This round |
|---|---:|---:|
| **Turned** (the part nearest it on its side) | **45.5%** | **47.6%** |
| In a turned cube, the part nearest it upright | 7.5% | 7.6% |
| The whole laid again studs up (the temple) | 6.9% | 6.9% |
| Too thin | 9.9% | 9.9% |
| Too small | 2.3% | 2.1% |
| **Cube rule: past the model** | **7.8%** | **3.4%** |
| Cube rule: a band between phases | 6.4% | 7.4% |
| Cube rule: a cap or cover | 5.9% | 6.6% |
| Cube rule: too little core behind | 2.8% | 3.3% |
| Cube rule: leans too far | 4.5% | 4.5% |
| *The cube rule, all five* | *27.4%* | *25.3%* |
| No anchor | 0.2% | 0.3% |
| Unsure | 0.3% | 0.3% |

Of the 4.4 points that "past the model" gives up, 2.1 are turned; most of
the rest now stop at the cube rule's other tests (a band, a cap, the core
behind), which the newly asked cubes meet as any other cube does.

"Past the model" is the largest of the cube rule's five tests. It has two
parts:

- **The ask moved out and refused, 4.7 points.** Where the model reaches
  into the cube past a steep cube, that cube is asked to face out instead.
  Most of these cubes past (2.6 points) then held fewer than four plates of
  the model (`CUBE_LEAST`) and were refused for it ("few"). The side was
  left stacked.
- **The model beyond the shell, 3.1 points.** The cube was refused because
  the model stands in the cell past its shell.

#### As a builder: a sliver past the cube, or a slab

![Two refused cubes in a slice through the model, a stud a column and a plate a row, the cube blue and the model in the cube past it red. Left, Bob: one plate of the model past the cube, refused. Right, the Stanford bunny: 15 plates past it, refused](brickify/unit6-twelfth-sliver-or-slab.png)

- **A sliver is stricter than needed.** Bob's cube at (4, 30, 7) holds 20
  of its own 20 plates and has one plate of the model in the cube past it.
  Refusing the cube leaves the whole side stacked for that plate. A builder
  turns the side and lays that plate with it, one stud further out on the
  shell's own plates.
- **A slab is a real failure.** The bunny's cube at (4, 71, 15) has 15
  plates of the model past it. That is a body of the model standing in
  front of the shell. The shell would not be at the surface, and the body
  would hang on the shell's face with nothing under it. It is still
  refused.

#### The change

1. **A sliver past the cube is its shell's** (`Plan._cube_shell`). Where
   the cube past holds fewer than `CUBE_LEAST` plates of the model and is
   not turned itself, its plates go to this cube's shell instead of
   refusing the cube "beyond". Glass is still refused. More than a sliver
   refuses the cube as before.
2. **The ask is not moved into a sliver** (`Plan._cube_shells_at`,
   `_cube_plates`). The cube with the side's surface keeps it, and its
   shell takes the sliver.
3. **The shell keeps the air round the sliver** as it keeps its own cube's.
   Without it, the Utah teapot at 48 studs took 1.65 times `pre261`'s time
   in a same-moment pair. Its mend took 2 parts out ("it ran into the part
   beside it") and propped a third: another shell's parts reached into the
   air beside the sliver, which no shell held, and ran into its plates
   (`left11.gd`).

A second change tried with the third refused a sliver that has more of the
model past it again. That gave the Bell X-1 a 1 × 6 plate held on one stud
at 2.3 times its working load. It is not kept.

| Variant, at 48 studs (`build.gd`) | Teapot: mended | Spot: mended | Avocado: mended | Bell X-1: joints past load |
|---|---:|---:|---:|---:|
| the sliver to the shell (`39d4a8cc`) | 2 | 2 | 1 | 0 |
| and refused with the model past it | 2 | 2 | 1 | 1 |
| and its air kept too (`9147b194`) | 0 | 1 | 0 | 1 |
| **the sliver to the shell, its air kept (this round)** | **0** | **1** | **0** | **0** |

**The fourteen at 48 studs**, `pre261` against this round, each set of
models laid by both at once (snot8's judge):

| Model | Steep faces turned | Nearer than studs up | Parts (x `pre261`) | In a part | Past load | Mended |
|---|---|---|---|---|---|---|
| **Bob** | **55% → 64%** | +9.9% → +12.7% | 4,198 (1.023) | 99.5% → 99.4% | 0 | 1 |
| **Stanford bunny** | **60% → 64%** | +9.8% → +10.5% | 6,543 (0.987) | 99.5% → 99.4% | 0 | 1 |
| 3DBenchy | 31% → 32% | +3.2% → +3.1% | 3,179 (1.005) | 99.5% → 99.5% | 0 | 0 |
| **Armadillo** | **50% → 53%** | +6.5% → +6.8% | 3,764 (1.003) | 98.6% → 98.4% | 0 | 0 |
| **Avocado** | **58% → 61%** | +7.3% → +7.5% | 4,370 (0.991) | 99.5% → 99.3% | 0 | 0 |
| Figure | 31% → 32% | -2.4% → -2.7% | 2,749 (1.006) | 99.1% → 98.7% | 0 | 3 |
| Fox | 51% → 52% | +16.4% → +18.1% | 1,052 (1.003) | 98.3% → 98.8% | 0 | 8 |
| Milk truck | 68% → 69% | +25.2% → +25.7% | 3,911 (1.004) | 99.6% → 99.5% | 0 | 0 |
| Objaverse (the temple) | 4% → 4% | -5.9% → -5.9% | 10,744 (1.000) | 98.2% → 98.2% | 0 | 179 |
| Smithsonian-1 | 40% → 35% | +5.9% → +4.3% | 6,335 (1.008) | 98.4% → 98.4% | 0 | 4 |
| **Smithsonian-2 (the Bell X-1)** | **31% → 36%** | -1.0% → -0.1% | 702 (1.007) | 98.4% → 97.6% | 0 | 0 |
| **Spot** | **64% → 67%** | +12.9% → +13.6% | 5,274 (1.001) | 99.2% → 99.1% | 0 | 1 |
| Toy car | 47% → 47% | +9.4% → +8.4% | 3,304 (1.011) | 99.0% → 98.9% | 0 | 2 |
| **Utah teapot** | **46% → 50%** | +7.2% → +8.5% | 3,607 (0.995) | 99.4% → 99.3% | 0 | 0 |
| **The fourteen** | **45.5% → 47.6%** | **+6.8% → +7.3%** | 1.175 → 1.177 x studs up | | | |

Timed in same-moment pairs, one for each model and three for the teapot,
Spot and the avocado, it takes 0.81 to 1.26 times as long: Spot 1.21, 1.26
and 1.23, the Bell X-1 1.09, Bob and the milk truck 1.07, the teapot 0.94
to 0.98, the rest 0.81 to 1.04. The temple has no pair (no job file); in
the bench it took 1.37 times as long, its two arms not started together.
Spot's extra time is its mend: one part runs into another and is taken
out, and the check runs twice (28 s against 16 s).

- **Smithsonian-1 turns less**, 40% to 35%, though it turns 348 cubes
  against 342 (`why.txt`). Its mend takes out 4 parts where `pre261`'s
  takes out 1. Where the judge's nearest part went upright is not found
  here.
- **The Bell X-1 is 97.6% in a part** against 98.4%, 41 cubes turned
  against 35.

![Bob at 48 studs, its steep faces coloured by why they are where they are, from +x, from +z and a corner: on pre261 (top) 55% turned (green) and 12% past the model (red); this round (bottom) 64% turned and 1% past the model](brickify/unit6-twelfth-bob-48.png)

![The Utah teapot at 48 studs, coloured the same way: on pre261 (top) 46% turned and 11% past the model; this round (bottom) 50% turned and 3% past the model](brickify/unit6-twelfth-teapot-48.png)

### The thirteenth round: a wall the lattice cut whole turns one face (2026-11-27)

This round counts again what leaves a steep face stacked on today's
`pre261`, takes the largest reason a builder would turn, and changes it at
its root. It also finds why Smithsonian-1 lost five points in the twelfth
round. Unit `snot12`, from `pre261` at `0d060bc5`. Scripts, logs and
pictures are in `bench/results/snot12-2026-11-27`.

**In short: GO.** A wall a stud and a half to two studs thick no longer
stays stacked only because the 2-stud cube lattice happened to fall across
it whole: the cubes are cut again a stud across there, and one face is
laid on its side. Smithsonian-1 gets back what it lost: a group's shell is
laid again up to eight times before it is given up. Over the fourteen at
48 studs, turned rises from 47.6% to 48.7%, and nearer than studs up from
+7.3% to +7.6%. 3DBenchy goes from 32% to 39% and Smithsonian-1 from 35%
to 41%. Every model is one piece, with no joint past its load, at least
97.6% of it in a part, and at most 1.030 times `pre261`'s parts. In
same-moment pairs no model's median is over 1.10 times as long. The milk
truck turns 0.7 points less (see below).

#### What leaves a steep face stacked

The twelfth round's study (`study11.py`) read both arms of the bench at 48
studs on today's `pre261` (the same Brickify code), and `fine.py` split the
cube rule into its own reasons. "Mean" is the mean over the fourteen models
of their steep faces; "by area" pools every model's steep faces.

| Why a steep face is left stacked | Mean | By area | Over 5% on |
|---|---:|---:|---:|
| **Turned** (the part nearest it on its side) | **47.6%** | **50.0%** | |
| **Too thin: its faces cancel in every cube** | **9.9%** | **9.8%** | 9 models |
| In a turned cube, the part nearest it upright (a seam) | 7.6% | 7.4% | 12 |
| A band between phases (shelled) | 7.4% | 6.8% | 9 |
| The whole laid again studs up (the temple) | 6.9% | 6.9% | 1 |
| Leans too far (60 to 65 degrees) | 4.5% | 4.6% | 4 |
| Its shell's cover too thin (uncovered) | 4.0% | 3.9% | 3 |
| Too little core behind (backed) | 3.2% | 3.4% | 2 |
| A cap on it (capped) | 2.1% | 1.4% | 2 |
| The model past the cube (beyond) | 2.0% | 1.2% | 1 |
| The ask moved out and refused (moved) | 1.5% | 1.2% | 1 |
| Too little surface in a cube | 1.3% | 1.3% | 0 |
| Too few plates (few) | 0.8% | 0.8% | 0 |
| Its group lost | 0.5% | 0.6% | 1 |
| Unsure, no anchor, cut | 0.7% | 0.8% | 0 |

"Too thin" is the largest. It is 40% of 3DBenchy's steep faces, 20% of the
figure's, 14% of the milk truck's, the toy car's and the fox's.

#### As a builder: a wall the lattice happened to cut whole

A cube is two studs by five plates by two studs. Where a wall's two faces
fall in one cube, they point opposite ways, their sum cancels, and no cube
is asked. Where the same wall falls across two cubes, each cube holds one
face, and one of them is turned with the other half of the wall as its
core. So a wall 1.5 to 2 studs thick is stacked or turned only by where
the 2-stud lattice falls.

`thick.py` cast a ray from each steep face straight into the model and
measured how far it runs inside:

| Model | Too thin: 1 to 2 studs thick | Turned: 1 to 2 studs thick |
|---|---:|---:|
| 3DBenchy | 81% (71% at 1.5 to 2) | 44% |
| Fox | 84% | 1% |
| Figure | 48% | 19% |
| Milk truck | 17% (33% at 2 to 2.5) | 1% |
| Toy car | 5% (78% under a stud) | 0% |

On Benchy, 42% of the faces it already turns stand on walls 1.5 to 2 studs
thick, the same as the ones it stacks. Refusing them is stricter than
needed: it is the lattice, not the wall.

![A plan slice of 3DBenchy at 48 studs, plate 37, a stud a square: grey the model, blue the cubes of the first cut that face out, orange the cubes cut a stud across where a wall's faces cancelled](brickify/unit6-thirteenth-benchy-slice.png)

Walls under a stud thick are different. The toy car's fins (78% of its
thin faces) and part of the Bell X-1 have no core at all behind a turned
face. Those would need bricks with studs on both sides (47905), which
Brickify does not lay. They are left as they are.

#### The change

1. **The cubes are cut again a stud across** (`CUBE_ACROSS`,
   `Brickify._cubes_cut`). After the cuts at the five plate phases, the
   model's surface is binned a stud at a time and the cubes cut again one
   stud along x and one stud along z. Only cubes over a cube whose faces
   cancelled are asked, and only those facing along the cut. A wall's two
   faces then fall in two cubes and one is laid on its side, as it would
   have been had the lattice fallen there. Each cut is tried only where no
   shell before it has any of the cube (`_cube_shelled`), like the plate
   phases.
2. **The wall's other half must stand on the model** (`Plan._stands`).
   Cut a stud across, the core behind such a cube is only the wall's other
   half. It is kept only where that half runs down under the cube for most
   of a cube's height, on the model or the ground, as a wall does. Without
   this the figure at 48 studs turned the faces of its outstretched arms,
   and each arm hung a 2 × 4 plate on one stud at 24.9 times its working
   load (9 joints past load, 15 pieces).
3. **A group's shell is laid again up to eight times** (`CUBE_ROUNDS`,
   three before). See Smithsonian-1 below.

#### Why Smithsonian-1 lost five points in the twelfth round

Two of its groups were lost whole: its face, 38 cubes facing +z, and a
group of 36 facing -x. A group's shell is laid, the cubes it covers under
`CUBE_KEEPS` are given back to the core, and the shell is laid again. Each
lay gave back a cube or two more at the shell's edge (the face: 6, then 1
with 6 of 12 plates covered, then 1 with 3 of 8). The third lay still gave
one back, so the group was given up whole. Those faces went from turned to
"lost": 6.9 points of Smithsonian-1's steep faces, all of what it lost and
more. The twelfth round's slivers changed the shells enough to need a
fourth lay; the root is the cap of three. With up to eight both groups
settle on their fourth lay, with 30 and 24 cubes: 356 cubes turned, 98.2%
in a part, nothing past its load, 1 part mended (`diag/r8s1.log`).

**The fourteen at 48 studs**, `pre261` against this round, each set of
models laid by both at once (snot8's judge):

| Model | Steep faces turned | Nearer than studs up | Parts (x `pre261`) | In a part | Past load | Mended |
|---|---|---|---|---|---|---|
| Bob | 64% → 64% | +12.7% → +12.7% | 4,198 (1.000) | 99.4% → 99.4% | 0 | 1 |
| Stanford bunny | 64% → 65% | +10.5% → +10.5% | 6,529 (0.998) | 99.4% → 99.3% | 0 | 1 |
| **3DBenchy** | **32% → 39%** | +3.1% → +4.1% | 3,273 (1.030) | 99.5% → 99.5% | 0 | 0 |
| Armadillo | 53% → 53% | +6.8% → +6.9% | 3,759 (0.999) | 98.4% → 98.4% | 0 | 0 |
| Avocado | 61% → 61% | +7.5% → +7.5% | 4,370 (1.000) | 99.3% → 99.3% | 0 | 0 |
| **Figure** | **32% → 33%** | -2.7% → -3.0% | 2,812 (1.023) | 98.7% → 98.6% | 0 | 1 (was 3) |
| Fox | 52% → 52% | +18.1% → +18.1% | 1,052 (1.000) | 98.8% → 98.8% | 0 | 8 |
| Milk truck | 69% → 68% | +25.7% → +26.8% | 3,937 (1.007) | 99.5% → 99.5% | 0 | 0 |
| Objaverse (the temple) | 4% → 4% | -5.9% → -5.9% | 10,744 (1.000) | 98.2% → 98.2% | 0 | 179 |
| **Smithsonian-1** | **35% → 41%** | +4.3% → +6.1% | 6,388 (1.008) | 98.4% → 98.1% | 0 | 2 |
| Smithsonian-2 (the Bell X-1) | 36% → 36% | -0.1% → -0.1% | 702 (1.000) | 97.6% → 97.6% | 0 | 0 |
| Spot | 67% → 67% | +13.6% → +13.7% | 5,275 (1.000) | 99.1% → 99.1% | 0 | 1 |
| Toy car | 47% → 48% | +8.4% → +9.3% | 3,298 (0.998) | 98.9% → 98.9% | 0 | 2 |
| Utah teapot | 50% → 50% | +8.5% → +8.6% | 3,607 (1.000) | 99.3% → 99.3% | 0 | 0 |
| **The fourteen** | **47.6% → 48.7%** | **+7.3% → +7.6%** | 1.177 → 1.181 x studs up | | | |

Timed in same-moment pairs, one for each of the fourteen and four for the
milk truck and the fox, it takes 0.78 to 1.18 times as long: the milk
truck 0.95, 1.07, 1.12 and 1.43 (its first pair 86% together, every phase
of the build 1.3 to 1.5 times longer, its colour measure too, which this
round does not touch), the fox 0.97, 1.05, 1.05 and 1.18, the Bell X-1
1.05, the temple 1.01, the rest 0.78 to 1.00.

What moved, by reason (`fine.py`, the study against the count above):

| Why | `pre261` | This round |
|---|---:|---:|
| Turned | 47.6% | 48.7% |
| Too thin | 9.9% | 8.6% |
| In a turned cube, the part nearest it upright | 7.6% | 8.6% |
| Its group lost | 0.5% | 0.0% |

- **3DBenchy:** too thin falls from 40.4% to 28.9%. 7.2 points are turned.
  Another 5.8 move to "in a turned cube, the part nearest it upright": the
  bench marks both cubes of the first cut that a cube cut across lies in,
  so the wall's other face, whose part stays upright, counts there now.
- **Smithsonian-1:** its face and its -x group are kept. "Lost" falls by
  6.9 points and turned rises by 5.8.
- **The milk truck turns 0.7 points less.** Its wheels' faces lie in cubes
  whose faces cancel. On `pre261`, tiles lay on their sides on both faces
  of each wheel all the same. Now a shell turns one face of the wheel. At
  the right wheel looked at (z 150 to 250 LDU) it lies a stud inside the
  wheel's outer face (its plates at x 460 to 479 LDU, the face at 480 to
  499), so the parts nearest the outer face are upright. 2,291 points lose
  turned, 1,658 gain it, most of both on the wheels' outer faces.

![3DBenchy at 48 studs, its steep faces coloured by why they are where they are, from +x, from +z and a corner: on pre261 (top) 32% turned (green) and 40% too thin (red); this round (bottom) 39% turned and 29% too thin, the hull's sides now mostly green](brickify/unit6-thirteenth-benchy-48.png)

![Smithsonian-1 at 48 studs, coloured the same way with its shells' covers and lost groups red: on pre261 (top) 35% turned and 17% cover or lost, the face red; this round (bottom) 41% turned and 10%, the face green](brickify/unit6-thirteenth-smithsonian-1-48.png)

### The fourteenth round: a turned side's rows between side studs (2026-11-27)

This round counts again what leaves a steep face stacked on today's
`pre261`, takes the largest reason a builder would turn, and changes it at
its root. Unit `snot13`, from `pre261` at `3c264d6f`. Scripts, logs and
pictures are in `bench/results/snot13-2026-11-27`.

**In short: GO.** In a turned cube, a row of the shell that no side stud
reaches is now laid in one part with the row beside it that a stud holds,
as a builder lays a panel on its side. Before, it was laid a row tall,
held by nothing, pruned, and its plates stood upright inside the turned
cube. A cube that would then keep holes is stacked instead. Over the
fourteen at 48 studs, turned rises from 48.7% to 49.8%, and nearer than
studs up from +7.6% to +8.0%. Smithsonian-1 goes from 41% to 45%, the milk
truck from 68% to 71%, the avocado, Bob, the figure, the Bell X-1 and the
toy car up 1.3 to 2.4 points each. Every model is one piece, with no joint
past its load, at least 97.2% of it in a part, and at most 1.020 times
`pre261`'s parts. In same-moment pairs no model's median is over 1.18
times as long. The teapot turns 1.0 point less and the Stanford bunny 0.6
(see below).

#### What leaves a steep face stacked

Today's `pre261` is the thirteenth round's build, and the count of both
arms at 48 studs (`study11.py`, `fine.py`) is that round's "after":

| Why a steep face is left stacked | Mean | By area | Over 5% on |
|---|---:|---:|---:|
| **Turned** (the part nearest it on its side) | **48.7%** | **51.1%** | |
| Too thin: its faces cancel in every cube | 8.6% | 8.3% | 9 models |
| **In a turned cube, the part nearest it upright (a seam)** | **8.6%** | **8.8%** | 13 |
| A band between phases (shelled) | 7.2% | 6.6% | 9 |
| The whole laid again studs up (the temple) | 6.9% | 6.9% | 1 |
| Leans too far (60 to 65 degrees) | 4.5% | 4.6% | 4 |
| Its shell's cover too thin (uncovered) | 3.9% | 3.9% | 3 |
| Too little core behind (backed) | 3.2% | 3.4% | 3 |
| A cap on it (capped) | 2.1% | 1.4% | 2 |
| The model past the cube (beyond) | 1.9% | 1.1% | 1 |
| The ask moved out and refused (moved) | 1.5% | 1.2% | 1 |
| Too little surface in a cube | 1.3% | 1.3% | 0 |
| Too few plates (few) | 0.8% | 0.8% | 0 |
| Unsure, no anchor, cut | 0.7% | 0.7% | 0 |

"Too thin" and the seam tie.

#### As a builder: the thin walls, and the seam

**What is left of "too thin" is walls under a stud and a half.** The
thirteenth round took the walls 1.5 to 2 studs thick that the lattice cut
whole. `thick.py` on today's `pre261` measures the rest: 59% of the fox's
thin faces stand on walls 1 to 1.5 studs thick, 24% of the milk truck's
under half a stud, the figure's spread from half a stud to two. A cube's
faces are sampled half a stud in (`CUBE_IN`), so such a wall's two faces
fall in one cube in every cut and cancel. Turned on one face, the wall has
nothing behind it but its other face: no core for a side-stud brick to
stand in. A builder turns such a wall with bricks studded on both sides
(47905) or builds the wall itself on its side. Brickify lays neither, so
this is not a rule stricter than it needs to be but a technique not yet
built. It is left as it is.

**The seam is real where its upright part is inside the turned cube.**
`seam2.py` split each seam face by where the upright part nearest it is:

| Where the upright part nearest a seam face is | Mean of the fourteen | After this round |
|---|---:|---:|
| Past the turned cube: the cube above, below or beside reaches nearer | 3.6% | 3.4% |
| Inside the turned cube | 3.0% | 2.1% |
| No part of the shell in that half of the cube (a cube cut a stud across marks both) | 2.1% | 2.0% |

"Past the cube" is a neighbour's part at the boundary, and "no shell here"
is the judge counting the thirteenth round's cuts across. "Inside" is a
plate standing upright where the shell should be: 73% to 97% of them in
the cube's lowest three plates, tiles and plates a stud wide (3069b,
3070b, 3023b, 2431, 3710). Smithsonian-1 has the most, 6.6% of its steep
faces.

A shell is held by bricks with a stud on one side (87087) in the core's
outer wall, every second row of the shell (`_anchored`): the brick is three
plates tall and a row on its side two and a half, so a side stud meets
every second row. The row between was laid in plates a row tall, held by
nothing, pruned to what a side stud holds, and given back to the core
(`_give_back`), which stood its plates upright. In six models' builds,
92% of the plates given back were in such a row (Smithsonian-1 537 of 578,
Spot 380 of 418, the avocado 272 of 305, Bob 223 of 235, the toy car 97 of
107, the Bell X-1 all 38; `diag/d1-*`, `d2-*`, `d3-*`).

That guards nothing. In a set, the row between studs is never laid alone:
a 1 x 2 or 2 x 2 plate on its side spans the held row and the one beside
it, and one side stud holds both. It was only stricter than the build
needs.

![A vertical section through Bob at 48 studs, across two turned cubes at each side, a part a box: green on its side, grey upright, blue frames the turned cubes. On pre261 (top) the lower half of each lower cube is grey plates standing upright, 21% of the turned cubes cut; this round (bottom) it is plates on their side, 4%](brickify/unit6-fourteenth-bob-rows.png)

#### The change

1. **A row no side stud reaches is laid with the row a stud holds**
   (`Plan._rows_paired`). In a turned cube's shell, in its first layer
   against the core, each such row with the row over it first, then with
   the row under it, in one part two rows tall where that row's side stud
   holds it: plates, or tiles where both rows are the shell's outside. In
   one colour; where both are hidden under the layers over them, in the
   colour of the row the stud holds.
2. **A cube that would keep holes is stacked** (`CUBE_HOLES`,
   `Plan._returned`). Paired, more cubes came up to the share their parts
   must cover (`CUBE_KEEPS`) and kept the rest of their plates as holes,
   neither in a part of the shell nor given back to the core. The Bell X-1
   at 48 studs fell from 97.6% to 96.5% in a part (`diag/d4-bell*`). A cube
   whose holes are more than a fifth of its plates now goes back to the
   core, as one short of the share does.
3. **Only a cube's shell pairs** (`pairs_rows`). A shape's own flank, laid
   on its side over the parts the shape laid under it, has no tiled core
   under its lowest row. Paired, a ship's hull's planked bow stood that row
   on the studs of the inverted slopes under it: 14 collisions in
   `shapes_probe` (`hull.gd`).

Tried and dropped (`diag/d6-*` to `d9-*`): pairing the bricks of the
shell's first course too, two rows tall (no more cubes on any model; the
teapot from 99.3% to 98.5% in a part with 12 parts mended); a tenth for
the holes instead of a fifth (the Bell X-1 down to 33 cubes with a joint
past its load, the toy car from 169 cubes to 118); `CUBE_KEEPS` 0.7 in
place of the holes rule (fewer cubes on every model).

#### Smithsonian-1

Its five points lost in the twelfth round were found and fixed in the
thirteenth (a group's shell laid again up to eight times: 35% to 41%).
This round it gains the most: 41% to 45%, its seam 12.7% to 11.0% and
"uncovered" 9.6% to 7.9%.

**The fourteen at 48 studs**, `pre261` against this round, each laid by
snot8's bench and judged by its judge:

| Model | Steep faces turned | Nearer than studs up | Parts (x `pre261`) | In a part | Past load | Mended |
|---|---|---|---|---|---|---|
| **Bob** | **64% → 66%** | +12.7% → +14.0% | 4,168 (0.993) | 99.4% → 99.4% | 0 | 1 |
| Stanford bunny | 65% → 64% | +10.5% → +10.2% | 6,566 (1.006) | 99.3% → 99.4% | 0 | 2 (was 1) |
| 3DBenchy | 39% → 39% | +4.1% → +4.4% | 3,337 (1.020) | 99.5% → 99.5% | 0 | 0 |
| Armadillo | 53% → 53% | +6.9% → +6.8% | 3,787 (1.007) | 98.4% → 98.4% | 0 | 0 |
| **Avocado** | **61% → 63%** | +7.5% → +9.1% | 4,298 (0.984) | 99.3% → 99.3% | 0 | 0 |
| **Figure** | **33% → 35%** | -3.0% → -1.1% | 2,798 (0.995) | 98.6% → 98.8% | 0 | 1 |
| Fox | 52% → 52% | +18.1% → +17.9% | 1,067 (1.014) | 98.8% → 98.7% | 0 | 8 |
| **Milk truck** | **68% → 71%** | +26.8% → +30.3% | 3,873 (0.984) | 99.5% → 99.5% | 0 | 0 |
| Objaverse (the temple) | 4% → 4% | -5.9% → -5.9% | 10,744 (1.000) | 98.2% → 98.2% | 0 | 179 |
| **Smithsonian-1** | **41% → 45%** | +6.1% → +6.6% | 6,396 (1.001) | 98.1% → 98.3% | 0 | 3 (was 2) |
| **Smithsonian-2 (the Bell X-1)** | **36% → 38%** | -0.1% → +0.3% | 712 (1.014) | 97.6% → 97.2% | 0 | 0 |
| Spot | 67% → 68% | +13.7% → +14.0% | 5,279 (1.001) | 99.1% → 99.2% | 0 | 1 |
| **Toy car** | **48% → 50%** | +9.3% → +8.7% | 3,299 (1.000) | 98.9% → 99.0% | 0 | 2 |
| Utah teapot | 50% → 49% | +8.6% → +8.0% | 3,616 (1.002) | 99.3% → 99.5% | 0 | 0 |
| **The fourteen** | **48.7% → 49.8%** | **+7.6% → +8.0%** | 1.181 → 1.181 x studs up | | | |

Timed in same-moment pairs, two for each of the thirteen it touches (the
temple's build is the same part for part) and four for the three slowest,
the medians are 0.69 to 1.18 times as long: the Stanford bunny 1.18 (1.07,
1.18, 1.17, 1.26; 37 more parts, and one more mended), the milk truck 1.17 (1.31, 1.13, 1.17, 1.16), the Bell
X-1 1.08, Smithsonian-1 1.04, the rest 0.69 to 1.02.

What moved, by reason (`fine.py`, the study of this round against the
count above):

| Why | `pre261` | This round |
|---|---:|---:|
| Turned | 48.7% (51.1% by area) | 49.8% (52.3%) |
| In a turned cube, the part nearest it upright | 8.6% (8.8%) | 7.5% (7.6%) |
| Too thin | 8.6% | 8.7% |
| Its shell's cover too thin (uncovered) | 3.9% | 3.9% |

- **The seam falls on all thirteen** that turn a cube, by 0.2 to 2.3
  points. Turned rises on nine and falls on four, the armadillo and
  3DBenchy by 0.2 and 0.1.
- **The teapot and the Stanford bunny turn less** (-1.0 and -0.6). Their
  seam falls too, but "uncovered" rises (+0.4 and +1.2), where the holes
  rule is counted: it stacks cubes they kept on `pre261` with more than a
  fifth of their plates neither covered nor given back.
- **The Bell X-1 is 0.4 points less in a part** (97.6% to 97.2%) while
  turning 1.9 points more: a cube kept with holes under a fifth of its
  plates still leaves them out (81 cells by a turned cube against 70,
  `diag/d10-bell*`, `d1-bell*`).

![The milk truck at 48 studs, its steep faces coloured by why they are where they are, from +x, from +z and a corner, red the seam: on pre261 (top) 68% turned (green) and 7% seam, red patches on the van's side; this round (bottom) 71% turned and 5%, the side green](brickify/unit6-fourteenth-milk-truck-48.png)

![Smithsonian-1 at 48 studs, coloured the same way, red the seam: on pre261 (top) 41% turned and 13% seam; this round (bottom) 45% turned and 11%, the head and shoulders greener](brickify/unit6-fourteenth-smithsonian-1-48.png)

### The fifteenth round: a thin wall turned round a core of two-sided studs, held (2026-11-27)

Units `snot14` (from `pre261` at `e8a72622`) and `snot15` (from `pre261`
at `c91875ee`) turned thin walls on their sides and judged them as snot8
did on all fourteen. **The lead held the round on its look, and none of
its code is in `pre261`.** The code is on branch `snot14` (`900c9f6b`, the
walls; `133d235d`, below) and branch `snot15` (`a3573753`, the walls kept
only where they stay as near as studs up). Scripts, logs and pictures are
in `bench/results/snot15-2026-11-27` (`snot14/` holds what `snot14`'s
runs are cited for here).

**In short: held for a slot a builder can see.** A wall a stud or two
thick, whose two faces cancel in every cube, was turned as a builder
turns one: bricks studded on two opposite sides (47905, or 52107 for two
side by side) in its middle, a shell on its side on their studs each
way. `snot14` turned the fourteen's steep faces from 49.8% to 51.1%,
3DBenchy from 39% to 50%, but its walls stood out past the model, and
3DBenchy came out further from its surface than studs up (nearer than
studs up +4.4% to -0.1%). `snot15` kept a wall turned only where it stays
as near as studs up: the fourteen from 49.8% to 50.0% (the fox 52.1% to
54.0%, 3DBenchy 39.0% to 39.6%), no model further off, every guardrail
held (one piece, no joint past its load, at least 97.2% in a part, parts
at most 1.017 times `pre261`'s, same-moment pair medians at most 1.17
times). The lead held it for what the fox shows from the front: its
turned back legs stand on the studs of their foot plates, and a slot the
height of a stud shows through both legs where `pre261`'s are solid. A hole a
builder can see is worse than a stacked wall, and 0.2 points turned over
the fourteen, 3DBenchy all but unchanged, does not pay for it.

![The fox's back legs at 48 studs from the front, close: pre261 (left), each leg stacked and solid down to its foot plate; snot15 (right), the turned part of each back leg narrower, standing on the stud of the foot plate under it, the background seen through the slot round the stud](brickify/unit6-fifteenth-fox-legs.png)

![The fox at 48 studs from the front, rendered whole: pre261 (left), the legs stacked; snot15 (right), the back legs turned, over foot plates whose studs show in a slot the height of a stud](brickify/unit6-fifteenth-fox-front.png)

![3DBenchy at 48 studs from the front, rendered: pre261 (left), the chimney's round bricks and the cabin stacked; snot15 (right), the same chimney and cabin, a few walls of the hull turned](brickify/unit6-fifteenth-benchy-front.png)

**The next lever is the seam and the bands, not thin walls.** "Too thin"
is still 8.7% of the steep faces on `pre261`, but what Brickify could turn
of it as near the model as studs up came to 0.2 points over the fourteen:
most walls asked are refused for no core cell five plates up or for the
round parts studs up lays there, and the walls that turned most stood out
past the model. The seam (a face in a turned cube whose nearest part is
upright, 7.5%) and the bands between phases (7.2%), 14.7% together, both
in cubes already turned, are now the larger part left to reach:

| Why a steep face is left stacked, `pre261` at 48 studs | Mean | Over 5% on |
|---|---:|---:|
| **Turned** (the part nearest it on its side) | **49.8%** | |
| Too thin: its faces cancel in every cube | 8.7% | 9 models |
| In a turned cube, the part nearest it upright (a seam) | 7.5% | 12 |
| A band between phases (shelled) | 7.2% | 9 |
| The whole laid again studs up (the temple) | 6.9% | 1 |
| Leans too far (60 to 65 degrees) | 4.5% | 4 |
| Its shell's cover too thin (uncovered) | 3.9% | 4 |
| Too little core behind (backed) | 3.2% | 2 |
| A cap on it (capped) | 2.1% | 2 |
| The model past the cube (beyond) | 1.9% | 1 |
| The ask moved out and refused (moved) | 1.5% | 1 |
| Too little surface in a cube | 1.3% | 0 |
| Too few plates, unsure, no anchor, cut | 1.5% | 0 |

#### Wall by wall: where the turned walls stood out

`stand.py` takes each part a build adds over `pre261`'s, groups the parts
that touch (a wall, as Shapes laid it), and measures how far the group's
seen surface stands out past the model (along the nearest model point's
normal) and what it adds to the steep faces' mean normal error
(`diag/stand1.txt`, on `snot14`'s build). Three things stood out:

- **A skin of tiles on a core that is the face.** Where a wall was only
  the core thick on one side, `snot14` covered the core's studs with a
  plate of tiles, a plate proud of the model: a fox's leg stood out 14.2
  LDU at the 95th percentile against 9.6 for `pre261`'s parts there.
- **A flat wall square to x or z** met the stacked parts round it in
  half-plate steps (3DBenchy's cabin and its side, +0.29 and +0.25
  degrees on the whole model's steep faces).
- **Round parts laid square.** 3DBenchy's chimney, round corner bricks
  stacked, became plates on their sides, its faces 13 degrees further off
  (+0.49 degrees on the whole model).

`snot15` took each away, measured one at a time on 3DBenchy (`quick/q1`
to `q5`): skins only where the model's face stands a quarter of a stud
past the core, 48.5% turned and +0.8% nearer; flat walls left stacked,
44.5% and +1.5%; no wall where studs up lays round parts or wedges, in a
plate 41.0% and +3.2%, in a course of bricks too 40.9% and +3.9%; no skin
at all (the core's plain side the face, a brick studded on the other side
alone, 87087 or 11211, holding the one shell), 39.6% and +4.4%, as
`pre261`. What was left turned 4 of 3DBenchy's 592 walls asked, 8 of the
fox's 96 and 6 of the milk truck's 181; nine of the fourteen lay none and
are laid part for part as on `pre261` (`diag/walls-q8.txt`, `quick/q8`).

![The fox at 48 studs, its steep faces coloured by why, from the side, the front and a corner, red too thin: on pre261 (top) 52% turned (green) and 13% too thin, the legs red; snot15 (bottom) 54% and 8%, the legs mostly amber](brickify/unit6-fifteenth-fox-48.png)

![3DBenchy at 48 studs, coloured the same way: on pre261 (top) 39% turned and 29% too thin, the cabin's walls and the chimney red; snot15 (bottom) 40% and 28%, the chimney and the cabin left as on pre261](brickify/unit6-fifteenth-benchy-48.png)

**The slot.** A turned wall's shell stands on the plate under its cube.
Where that plate is the leg's lowest, it keeps its stud (a tile there has
nothing under it in the plan, `Plan.is_top`), and the turned parts stand
on it: a slot the stud's height through the leg, the stud showing in it.
`snot14`'s legs had it too. A tile or a jumper there, or no wall turned
over a plate that keeps its studs with air beside it, might close it; none
was tried.

Tried and dropped besides: walls only where the faces are square to x or
z within 30 or 40 degrees (the fox kept 2 or 6 of its 8 walls); tiles over
a core only where the model's face is half a plate past it, by the rays
across (the fox laid none of its walls); flat walls turned again with no
skins (3DBenchy 40.1% and +4.2%, further off than `pre261`). A thinner
shell, plates on their sides one deep, 1 x 1 brackets, or two shells
sharing one core of half-width parts were not tried.

**`133d235d`, a build laid again about a joint past its load.** `pre261`
lays the cubes round a joint past its load upright again
(`_upright_about`), and keeps that build without weighing it against the
build with its sides upright, the comparison every other build that
leaves a region out goes through. No run here shows it on `pre261`'s own
builds: with the commit, the nine models no wall reaches, the temple among
them, are laid part for part as on `pre261` (`quick/q8`). It bit with
`snot14`'s walls: the temple came back with one joint past its load and
95.5% in a part, 9,857 parts (`900c9f6b` alone, `snot14`'s `bench1`,
`snot14/bench1-judge/hold-rest-b.txt`); with the commit it is `pre261`'s,
10,744 parts, 98.2%, none past (`bench2`). No run lays it alone on
`pre261`. It is held with the round.

### The sixteenth round: the band over a turned side turns with it, held for its colours (2026-11-27)

This round splits the seam and the bands between phases on today's
`pre261`, names what a builder sees in them, and turns the largest part.
Unit `snot16`, from `pre261` at `dc345ed8`. Scripts, logs and pictures are
in `bench/results/snot16-2026-11-27`.

**In short: NO-GO, held.** Every bar the round set holds, but the renders
show a builder what those bars do not: where the turned band reaches across
a change of colour, its rows take the turned side's colour. A side steep for twelve plates fills two cubes of five
and leaves two plates in the next cube up, where the side turns into the
model's top. That cube is too level as a whole, so the turned side stopped
a cube short and its last steep plates stayed stacked: a band of plates on
their studs along the top of every turned side. Brickify now turns the
cube over a turned one with it where that cube's lowest two plates face out
the same way, and the cube beside a turned one along its side where its
stud next to it does, each only on a core three studs deep. Over the
fourteen at 48 studs, turned rises from 49.8% to 51.3%, nearer than studs
up from +8.0% to +8.4%, and the bands fall from 7.2% to 5.6%. Bob goes from
66% to 72%, the fox from 52% to 55%, the armadillo from 53% to 55%; ten
models come nearer. Every model is one piece, with no joint past its load,
at least 97.3% of it in a part, and at most 1.013 times `pre261`'s parts;
no same-moment pair median is over 1.19 times as long. The milk truck
turns 0.3 points less (and comes 0.8 nearer); the toy car comes 0.4 points
less near (its steep faces 33.3 to 33.4 degrees off, turned +0.6), inside
the 0.6 the fourteenth round's teapot and toy car moved. What holds it
falls outside those bars, in colour: Bob's beak is yellow at its root,
the milk truck's left mirror dark green where it was dark grey and black,
and a white slab crosses its black grille (below). A gain of 1.5 points
turned is not worth a mirror in the body's colour.

#### What is left of the seam and the bands

`seambands.py` and `bandwhy.py` split each on `pre261` at 48 studs (the
thirteenth round's study of the same Brickify code; `diag/m2`, `diag/w1`):

| A steep face left stacked, `pre261` at 48 studs | Mean of the fourteen | Bob |
|---|---:|---:|
| **A band: over a turned cube** (none under) | **2.9%** | 9.4% |
| A band: under a turned cube (none over) | 2.7% | 6.5% |
| A band with no turned cube within a cube | 1.3% | 1.1% |
| A band between two turned cubes | 0.2% | 0.0% |
| The seam: inside the turned cube | 2.1% | 2.2% |
| The seam: no shell in that half (the judge cutting a cube across) | 2.0% | 2.1% |
| The seam: past the cube beside it, along the side | 1.8% | 1.2% |
| The seam: past the cube over it, not turned | 0.8% | 1.9% |
| The seam: past the cube under it, not turned | 0.7% | 1.5% |

**The band is a turned side stopping a cube short.** Of Bob's band over a
turned cube, 7.9 of its 9.4 points lie in a cube its cut does not ask for
because, as a whole, it is too level, though its lowest plates are as steep
as the side under them: 3.8 points one plate over the turned cube, 3.3 two
(`diag/w1/bob.txt`). Under a turned side, 5.9 of 6.5. Every other cut that
would hold those plates overlaps the shell and is refused. The seam past
the cube over or under is the same cube seen from the seam's side; the
seam beside is a turned side's edge, the next cube along not asked.

#### The change

`Brickify._fringes` (`CUBE_FRINGE`, 2 plates): once a cut's cubes are
asked, each cube over one that faces out, in the same cut, faces out with
it where its lowest two plates face out the same way, steeper than `STEEP`
and agreeing as a cube must; and each cube beside one, along its side,
where its stud next to it does. They reach the plan as `Grid.cube_fringes`,
and `Plan._cube_shell` turns a fringe only on a core `CUBE_HOLDS` deep
behind it, not on one that only runs on (`_runs_on`): its side is the
body's, not a limb's.

![Bob at 48 studs, its steep faces coloured by why, from the front, the side and a corner, red a band between phases: on pre261 (top) 66% turned (green) and 17% in a band, red rows along the top and the bottom of the turned ring; snot16 (bottom) 72% and 10%, the upper row gone, the lower one left](brickify/unit6-sixteenth-bob-48.png)

**Under, too: tried and dropped.** The cube under a turned side, by its
highest two plates, turned too (`468b20c7`, `quick/q1`): the fourteen
52.6% and +8.7%, the teapot 49% to 57%, Bob 73%. But the figure hung its
head and shoulders, 181 g, on single studs past their load (a 1 x 2 plate
on a 1 x 2 plate by one stud at 19.5 times its load), over a turned chest
whose side now went a cube further down. On a core three studs deep
(`b36a4ebc`, `quick/q3`) `_upright_about` laid those cubes upright again:
no joint past its load, but 2.5 times `pre261`'s time (29 s relaying, 28 s
mending, 12 parts mended), and the figure turned 32%, less than
`pre261`'s 35%. Without the cube under (`quick/q4`, then the final) the
figure stands as on `pre261`, in 55 s. The band under a turned side, 2.7%,
is left. The step beside (`cd3865e9`, `quick/q2`) added 0.7 points on the
armadillo and 0.8 on Spot.

#### As a builder: the renders

Each touched model's build was drawn from the front on `pre261` and
after (`views/base-*_front.png`, `views/f1-*_front.png`, side by side in
`views/cmp-*.png`). On Bob the ring reads the same and the head's cheek is
smoother, and one thing is new and plain to see: **the beak's root is
yellow.** A fringe of the head's turned side reaches onto the beak, and
the shell's rows there take the head's colour over the beak's orange
(cubes 3 and 4 along x at plates 40 and 45, facing out along z). **The milk
truck's left mirror is dark green**, the cab's colour, where `pre261` laid
it dark grey and black, and **a white slab of turned parts crosses the
black grille** (a 2 x 4 brick on its side two studs down into it; the slope
beside it reads light grey). A turned part is a stud wide up the side, two
and a half plates, so a colour band thinner than that, or a detail on the
fringe's edge, goes to the colour of most of its row; the toy car shows it
smaller, a green square low on its side gone white. On the others
(armadillo, avocado, 3DBenchy, the bunny, the figure, the fox, both
Smithsonian pieces, Spot, the teapot) the change is in how the turned sides
are cut, not in what they show: the figure's ears turn and stand a plate
wider, 3DBenchy's deck
behind the cabin shows two stacks of turned plates' studs. Nothing stands
out past any model, and no hole or slot opens that `pre261` has not. A
shell row that stops where the model's colour changes, or a fringe asked
only where its face is its turned cube's colour, would keep them; neither
was tried.

![Bob at 48 studs from the front, rendered: pre261 (left) and snot16 (right), the ring the same, the head's cheek smoother, the root of the beak yellow on the right where it is orange on the left](brickify/unit6-sixteenth-bob-front.png)

![Bob's head and beak close: pre261 (left), the beak orange down to the head; snot16 (right), a yellow slab of the head's turned side reaching into the root of the beak](brickify/unit6-sixteenth-bob-beak.png)

![The milk truck at 48 studs from the front: pre261 (left), the left mirror dark grey and black, the grille black under a white bar; snot16 (right), the left mirror dark green, a white slab and a light grey slope in the grille](brickify/unit6-sixteenth-truck-front.png)

### The seventeenth round: turned parts in the model's own colours, held for parts (2026-11-27)

This round counts, model by model, how much of the show face a build lays
in another colour than the model's, and keeps a turned part off a face of
two colours. Unit `snot17`, from `pre261` at `1391d3a0` with the
sixteenth round's fringe (`snot16`, `468b20c7..d98d360e`) brought over.
Scripts, logs and pictures are in `bench/results/snot17-2026-11-27`.

**In short: NO-GO. The colour is right, but two bars are missed.** On
`pre261`, turned parts lay another colour on 3.60% of the show face they
cover, against 1.84% for upright parts; the milk truck is 5.5% against
0.7%. The lead's bar was that turned parts be no worse than upright ones
on any model, since a wrong colour shows at a glance and a stud facing up
does not. The final (`64d0d55c`) meets that bar on all fourteen at 48
studs: 0.24% under turned parts against 1.68% under upright ones. The milk
truck, the figure, the toy car and Smithsonian-2 have none under turned
parts. Turned falls from 49.8% to 44.8%. Every model is one piece, with
no joint past its load and at least 97.4% of it in a part. But the final
lays 1.155 times `pre261`'s parts on the milk truck and 1.096 times on the
avocado, past the bar of 1.06. `brickify_probe`'s forty-stud bunny lays
2,466 parts against its cap of 2,464. The probes and the renders of the
final were not run inside the round's bound.

#### The colour bar

`brickify_bench.gd` now measures colour (`_colour_off`). A cell of the
model's show face is one open to the air beside it, over it, or under it
off the ground. Of the parts whose box holds the cell's middle, the one
reaching nearest the face the cell opens on shows it. The cell is off
where that part's colour is not the model's there. The first version took
the nearest middle instead. A turned plate with a tile on its studs has
both boxes holding the cell, and the plate's middle was often the nearer
one along the row, so the bar counted the hidden plate's colour. That
fix (`260286e1`) moved `pre261`'s turned share off from 3.80% to 3.60%.
`table.py` sets the turned and upright shares beside `pre261`'s.

| At 48 studs | `pre261` off, turned | Off, upright | Turned | Final off, turned | Off, upright | Turned |
|---|---:|---:|---:|---:|---:|---:|
| The milk truck | 5.46% | 0.71% | 71% | 0.00% | 0.78% | 59% |
| Smithsonian-1 | 10.13% | 3.03% | 45% | 0.41% | 2.78% | 30% |
| The avocado | 9.32% | 3.60% | 63% | 0.58% | 2.55% | 51% |
| The figure | 7.44% | 5.73% | 35% | 0.00% | 5.47% | 30% |
| Bob | 4.88% | 3.95% | 66% | 1.80% | 3.85% | 64% |
| Smithsonian-2 | 4.38% | 0.78% | 38% | 0.00% | 1.60% | 34% |
| Spot | 4.15% | 3.69% | 68% | 0.33% | 2.70% | 62% |
| The toy car | 3.34% | 0.91% | 50% | 0.00% | 0.43% | 29% |
| The fox | 1.25% | 0.38% | 52% | 0.21% | 0.38% | 52% |
| The teapot | 0.00% | 1.87% | 49% | 0.00% | 1.88% | 51% |
| Objaverse | (none turned) | 1.07% | 4% | (none turned) | 1.07% | 4% |
| The armadillo, 3DBenchy, the bunny | 0.00% | 0.00% | 53, 39, 64% | 0.00% | 0.00% | 55, 40, 66% |
| Mean of the fourteen | 3.60% | 1.84% | 49.8% | 0.24% | 1.68% | 44.8% |

Over the whole show face the milk truck goes from 3.25% to 0.43%, the
avocado from 6.97% to 1.61%, and Smithsonian-1 from 5.01% to 2.27%.
Smithsonian-2 is the one model a cell worse, 26 to 27 (1.32% to 1.37%):
its lanes stood back up lay orange plates over its black and white, as
upright parts do there on `pre261`.

Nearly all of what `pre261` lays off lies in the turned cubes' own
shells, laid by the rounds before this one. A sliver past a turned cube
(the twelfth round) adds two to five cells, on Bob, Spot and
Smithsonian-1. Wings, faces and every other turned part add none.

#### Where a turned part's colour came from

There were three causes. The final fixes all three:

- **A row laid over a change of colour.** A row on its side is a stud
  along by two and a half plates, all one colour, so where the face has
  two colours in that span, a part covers one with the other. This was
  most of it. Each lane of a cube whose face shows a second colour in
  either of its rows, even one cell, now stays studs up: both rows, so no
  half plate is left between a turned row and stacked plates, and with no
  side-stud brick behind it (`Plan._lane_mixed`, found in `_anchored`
  before the side studs are placed). The cube's other lanes still turn.
- **The middle of its row.** A shell's plan (`lay_shell`) took each
  place's colour at the middle of its row: a point inside the model
  where its face is ragged, so it got the colour of whichever face is
  nearest that, often a top's for a side's. Each place now counts the
  cells open to the air in the stud it stands in, on the plates its row
  covers, and takes the colour most of them are (`Plan._open_colours`).
- **A part nobody makes in that colour.** Brickify lays the largest part
  a colour fills, then changes any part the LEGO Group makes in no such
  colour to the nearest colour it is made in (`made_colours`). On Spot a
  2 x 6 plate across a light nougat face came out tan. A turned side's own
  plan now lays each colour only in the plates and bricks made in it
  (`Plan.made_only`), as a layer in glass already did, with a 1 x 1
  always among them.

| The fourteen at 48 studs | Off, turned | Off, upright | Turned | Parts, most against `pre261` | Bunny's parts |
|---|---:|---:|---:|---:|---:|
| `pre261` | 3.60% | 1.84% | 49.8% | 1.000 | 2,411 |
| Split, one cell let go (`5a80a8e8`) | 2.64% | 1.75% | 50.6% | 1.019 | 2,464 |
| Split, none let go: the final (`64d0d55c`) | 0.24% | 1.68% | 44.8% | 1.155 (the milk truck) | 2,466 |
| Each two-colour cube refused whole (`ef9c97ce`), measured the first way | 0.10% | 1.75% | 42.6% | 1.049 | 2,470 |

Measured the first way, `pre261` reads 3.80% and 1.84%.

#### Tried and dropped

- **Each two-colour cube refused whole** (`ef9c97ce`, `quick/r1`). It
  meets the colour bar on all fourteen, with parts at most 1.049 times
  `pre261`'s. But turned falls to 42.6% (the milk truck 71% to 52%, the
  toy car 50% to 27%), and the bunny lays 2,470 parts. The split wins
  back 2.2 points of turned overall, and the milk truck's turned share
  goes from 52% to 59%.
- **The split, one cell let go** (`5a80a8e8`, `quick/s2b`). On the milk
  truck, turned parts were still off on 4.42% of their face against 0.73%
  upright. Across a side, most lanes with a cell of another colour have
  only that one cell.
- **The split, where a side stud holds** (`9fb316f8`, `quick/s1`). Every
  lane of a cube's shell has a side-stud brick behind its first row, so
  this split no lane, and the colour stayed where it was.
- **A fringe only by its colours** (`36e32589`, `quick/c1a`, `quick/c1b`)
  **and the fringe's rule with each place's colour** (`5f63d4de`,
  `quick/c4`): 2.60% to 2.37% of the whole show face. Only the fringes
  came right; the shells' rows took colours as before.
- **A row over two colours in the colour most of its lane is**
  (`8d2a8526`, `quick/c2`). Counted along the whole lane, out from its
  inmost stud, the tops and inner faces it passed outvoted the face the
  part stands on: Spot went to 4.24%.

#### What holds it

- **Parts.** A split lane is a column one stud wide, standing between
  turned lanes, and the core lays it in narrow plates: the milk truck
  lays 4,474 parts against `pre261`'s 3,875, and the avocado 4,709. Two
  split lanes side by side across a cube, and the core can lay them as
  one, as it does a refused cube.
- **The forty-stud bunny's cap,** 1.15 times m137's parts, set when
  m137's turned sides were the first. The bunny is white with a few cells
  of black and pink, and the final lays 2,466 parts, two over. The lead
  keeps the cap.

#### As a builder: Bob's beak

The final's renders were not drawn: the GPU's queue was longer than the
round's bound. `views/` holds `pre261` (`base1-*`) and the fringe rule
with each place's colour (`c4-*`), front and corner, for seven models. On
Bob, the yellow at the root of the beak, which the sixteenth round named,
is the model's: on the head's side of the root (x 5 and 6, plates 40 to
44) the model is yellow. `pre261` laid those cells orange, a turned row of
the beak reaching onto the head. Every arm of this round lays them yellow.

### The eighteenth round: turned parts in the model's own colours, at the parts they cost (2026-11-27)

This round tries to keep the seventeenth round's colour without its parts.
Unit `snot18`, from `pre261` at `5e8a9353`, with the seventeenth round's
lanes (`64d0d55c`) and its colour measure (`260286e1`) brought over.
Scripts, logs and pictures are in `bench/results/snot18-2026-11-28`.

**In short: NO-GO. The colour holds; turned, parts and time do not.** The
final (`0807ba7f`) keeps a cube whose studs each show two colours in a row
studs up as a whole, and lays it with the core. On all fourteen at 48 studs,
turned parts are off on 0.31% of the show face they cover, against 1.81%
for upright parts. But turned falls from 49.8% to 46.1%, short of the 47%
bar. The milk truck lays 1.076 times `pre261`'s parts and the avocado
1.062, past the bar of 1.06. Laid at the same moment as `pre261`, the milk
truck takes 1.54 times as long, past 1.5. On the figure, two parts hang on
two studs at 6.9 times what those studs hold (`hold.py`), where `pre261`
has none. Nearer than studs up falls with turned: the milk truck +30.3% to
+25.1%, the mean +8.0% to +7.3%. And the milk truck loses its right mirror.

`brickify_probe`'s forty-stud bunny cap is now 1.06 times the parts the
base build lays on it (2,411 on `pre261`, so at most 2,555), the bench's
guardrail, where it was 1.15 times m137's. A round that changes what the
base lays moves `BUNNY_BASE` with it (`28860fb6`). The final lays 2,459.

#### What the lanes cost

The seventeenth round left each two-colour lane of a turned cube upright and
turned the rest. On the milk truck those lanes were 86 alone and 18 in runs
of two or more. The core laid them, and the core around them, in 404 parts,
149 of them 1 x 1 plates. A cube left half turned was refused for cover
more often too: 136 against 39. Each step this round tried, on the milk
truck, the avocado, Smithsonian-1 and the toy car:

| Arm | Milk truck parts | Avocado | Smithsonian-1 | Toy car | Milk truck turned | Toy car turned | Colour |
|---|---:|---:|---:|---:|---:|---:|---|
| The seventeenth round's lanes (`64d0d55c`) | 1.155 | 1.096 | 1.034 | 1.015 | 59% | 29% | holds |
| A lane split only where one stud shows two colours (`e1`) | 1.150 | 1.095 | 1.030 | 1.012 | 59% | 44% | holds |
| A lone split lane widened to its whole cube (`e2`) | 1.127 | 1.085 | 1.025 | 1.003 | 57% | 28% | holds |
| Both (`e12`) | 1.124 | 1.073 | 1.022 | 1.011 | 57% | 43% | holds |
| The cube studs up whole, by stud: **the final** (`0807ba7f`) | 1.076 | 1.062 | 1.003 | 1.010 | 56% | 44% | holds |
| No colour rule (`d2n`, as `pre261` with each place's colour) | 1.010 | | | | 71% | | the milk truck 5.13% turned, 0.75% upright |
| One off cell a cube let go (`b1`) | 1.038 | 1.028 | | 0.998 | 65% | 47% | fails on the truck, avocado, fox and toy car |
| Two off cells a cube let go (`b2`) | 1.020 | 1.017 | | 1.000 | 71% | 51% | fails on all four tried |

Judging each stud alone, rather than the lane, is what the toy car wanted.
Its lanes run out from the face across studs of two colours, each stud one
colour, and every place of a shell already takes its own stud's colour, so
the change falls between two plates on their sides. The lane test split
those; the stud test turns them.

A cube studs up costs fewer parts than a lane a stud wide: the core lays
two studs across where it had one. It is still about two parts a cube
dearer than a cube turned, and the milk truck turns 100 fewer cubes than
`pre261`. The extra parts are 1 x 2 and 1 x 1 plates
studs up (161 and 141 more than `pre261`), against 98 fewer side-stud
bricks. Refusing every cube of two colours, the seventeenth round's `r1`,
costs less (1.049) because it refuses whole bands of cubes, which the core
lays in long plates, but turns only 42.6%.

#### Why turned stops near 46%

A row on its side is two and a half plates tall, and a cube is two rows.
Inside a cube, a change of colour from one plate to the next sits on a row's
bound only between its third plate and the one under it; anywhere else one
part covers both colours. Cuts a few plates up (`cube_phases`, all five
offsets) find a bound for a straight band of colour. A change that wanders
up and down the face from stud to stud, as on the avocado's skin and the
milk truck's painted panels, finds none. There the face stays studs up, or
turns in the wrong colour. Letting even one cell a cube go fails the colour
bar on four models: on the milk truck, one cell a cube puts 101 cells
under turned parts in another colour, 2.07% of them, against 0.75% under
upright parts.

#### As a builder

`views/` holds the final's milk truck and Bob, front and corner, to set
beside `pre261`'s from the seventeenth round (`base1-*`, the same builds
part for part). **The milk truck loses its right mirror.** The cube it hung
from is refused for its colours, and laid studs up nothing holds the
mirror's five parts, so the build leaves them out ("nothing could hold it
up"). A dark green part stands at the windscreen's right edge where
`pre261` has white. Small orange plates show over the tan lamps in the
grille, where `pre261`'s turned parts covered the model's orange. On Bob,
the root of the beak is yellow, as the model is there; the rest is as
`pre261`'s.

#### What is left

- **Parts at a colour change.** A two-colour cube costs two parts studs up.
  What the core lays there could be bonded into the wall behind it, or the
  cube's rows laid as one turned plate over the stud's main colour with an
  upright tile where the second colour shows. Neither was tried.
- **The milk truck's time.** Its check mends six joints over three passes,
  where `pre261` needs one pass: `check.mend` 32.4 s against 13.0 s, and
  the stitch 29.2 s against 20.5 s, laid at the same moment.
- **The figure's two parts on two studs,** 3623 on 3023b and 3023b on
  3023b, which the check does not mend.
- **A part hung from a turned cube.** Before a cube is refused for its
  colours, what it holds up (the milk truck's mirror) needs another hold,
  or the cube keeps turning.

### The nineteenth round: turned sides planned by the model's colours (2026-11-27)

This round plans each turned side by its colours before laying it, so that
no turned part straddles a change of colour, and keeps what hangs from a
turned cube. Unit `snot19`, from `pre261` at `b90d0236`, with the bench's
colour measure (`1fa79ca2`) and the bunny cap (`28860fb6`) brought over.
Scripts, logs and pictures are in `bench/results/snot19-2026-11-28`.

**In short: NO-GO. Colour and the milk truck's mirror hold; parts, turned
and the outline do not.** The final (`04288612`) plans the columns where
the first cut lays a cube in two colours: for each such column, of the
cubes of all five cuts that are one colour, the most that stack up it
without meeting. A cube still of two colours stays studs up, unless the
model past it hangs from it, as the eighteenth round left it. On all
fourteen at 48 studs, turned parts are off on 0.35% of the show face they
cover, against 1.82% for upright parts, and the milk truck keeps both
mirrors. But turned falls from 49.8% to 45.7%, the milk truck lays 1.101
times `pre261`'s parts (bar 1.06), and seven models leave a piece of their
outline bare that `pre261` covers. Nearer than studs up falls with turned,
+8.0% to +7.2%. On the figure, 3623 hangs on two studs of a 3023 at 7.1
times what they hold, as in the eighteenth round. The armadillo, the
benchy, the bunny, the teapot and the objaverse scene, where no first-cut
cube is of two colours, lay `pre261`'s parts exactly.

#### What the plan costs

Each arm on the nine models with colour runs, against `pre261` (turned is
the mean share of the nine, 54.2% on `pre261`):

| Arm | Milk truck parts | Avocado | Spot | Most parts | Turned | Colour | Truck's mirror | Outline bare |
|---|---:|---:|---:|---:|---:|---|---|---:|
| Plan on every column (`c1`, `128329bd`) | 1.091 | 1.074 | 1.050 | 1.091 | 48.6% | holds | kept | 9 of 9 |
| Plan only where colour is mixed: **the final** (`c2`, `04288612`) | 1.101 | 1.049 | 1.055 | 1.101 | 47.8% | holds | kept | 7 of 9 |
| No plan, refuse and hold only (`t_noplan`) | 1.070 | 1.063 | 1.022 | 1.070 | 46.0% | holds | lost | 6 of 9 |
| Off cells up to 10% of a cube let go (`t_tol10`) | 1.068 | 1.047 | 1.059 | 1.068 | 51.1% | fails on 5 | lost | 7 of 9 |
| Off cells up to 25% let go (`t_tol25`) | 1.028 | 1.017 | 1.025 | 1.028 | 53.0% | fails on 8 | kept | 3 of 9 |
| A cube over open air holds whatever its colours (`t_over`) | 1.098 | 1.057 | 1.048 | 1.098 | 49.6% | fails on 4 | kept | 7 of 9 |
| Colours counted only where open beside (`t_sides`) | the final's, part for part | | | | | | | |

Planned on every column, the one-colour armadillo laid 1.047 times
`pre261`'s parts, the benchy 1.039 and the bunny 1.035, for the same turned
share: the most cubes up a column, of every cut at once, stood each column's
shells on other plates than its neighbours'. The final plans only the
columns the first cut lays in two colours, and those models lay `pre261`'s
build part for part.

Where it plans, the plan turns more and costs more. On the milk truck it
turns 324 plate-columns that refusing alone leaves studs up, 134 more parts
on their sides; but each planned cube stands at its own height, out of step
with the cubes beside it, and is anchored alone: 55 more 11211 and 31 more
87087 than refusing alone, 52 more 1 x 4 plates, and 4,264 parts against
4,146. Turned recovers 1.8 points of the 8.2 that refusing two-colour cubes
costs, and parts rise.

Letting a few off cells go buys turned and parts back exactly as fast as it
gives colour away. At 10% a cube, the milk truck's turned parts are off on
2.44% of their face against 0.63% for upright parts; at 25% the parts bar
holds everywhere and the colour bar fails on eight of nine. The trade the
eighteenth round measured holds for the plan too.

#### The outline

The bench now lists each cell of the show face no part covers (`bare`, in
`smooth.json`), and `outline.py` finds the pieces of four cells or more
bare in an arm that `pre261` covers. The milk truck's right mirror, five
parts lost in the eighteenth round, is such a piece. Refusing alone
(`t_noplan`) loses it again, a piece of 52 cells and "5 parts at its top
right, toward the front (nothing could hold it up)", though a cube that
holds the model past it keeps turning; why that rule misses the mirror's
cube was not traced. The plan finds the mirror's column a cut where its
cube is one colour, and the mirror stays.

The test is strict: any new bare piece of four cells fails. The final fails
it on seven models. The largest are the avocado's 37 cells up its front
right, where 21 parts are left out because nothing holds them up, laid
studs up where `pre261` turned their cube; and the toy car's 20 cells low at
its back left. The milk truck loses two parts at its bottom, toward the
front, that ran into the part beside them, and eight short pieces, the
largest a row of eight cells across its front.

#### As a builder

`views/` holds the final's milk truck, Bob, the avocado and Smithsonian-1,
front and corner, to set beside `pre261`'s from the seventeenth round
(`base1-*`, the same builds part for part). **The milk truck keeps both
mirrors.** Its windscreen is dark green all over, where `pre261` set two
bright green parts in it and one in the side window. Along the windscreen's
top left a row of dark grey plates stands studs up where `pre261` has white
curved parts, and a white part reaches a plate lower into the windscreen's
top middle; neither was checked against the model's picture. The grille is
as `pre261`'s, with orange plates over the tan lamps, the model's orange,
as in the eighteenth round. **Bob's beak is as `pre261`'s**, orange to a
yellow root; the light blue patches on the front of the ring are laid in
smaller parts. **The avocado has a dark slot under its top**, across the
cut face, where `pre261` has pale flesh; more thin dark green lines, the
skin's colour, show between the flesh's parts. Smithsonian-1 opens two
see-through gaps `pre261` lacks, at the left of the neck and the right of
the chest, and closes two of `pre261`'s, at the right eye and the front of
the plinth.

#### What is left

- **A turned side in step with itself.** A column planned to its own
  height is anchored alone. A plan over the whole face, a few heights
  shared by neighbouring columns, would keep shells whole; or each
  column's cut could be chosen from the cuts its neighbours took.
- **Colour bought at its price.** The colour bar is against upright parts'
  own off-colour, which differs by model: 0.38% on the fox, about 3.1% on
  Smithsonian-1. A budget of mixed cubes, cheapest first, up to each
  model's own upright rate, might spend what the bar allows. Not tried.
- **The avocado's 21 parts.** What a refused cube held up in itself,
  studs up, needs a hold the core gives; `t_over`, keeping every cube over
  open air turned, keeps them but gives colour away.
- **The figure's two parts on two studs,** still unmended.

### The twentieth round: a turned side cut as one, colour spent to a budget (2026-11-28)

This round takes the two paths the nineteenth left: cut a turned side as
one run, so planned cubes bond into shells, and spend a colour budget, so a
model's turned parts may be as off-colour as its upright ones. Unit
`snot20`, from `pre261` at `b64866a5`, with the bench's colour measure, the
bunny cap, the `bare` list and the nineteenth round's plan brought over.
Scripts, logs and pictures are in `bench/results/snot20-2026-11-28`.

**In short: NO-GO. Neither change gives back the turned share that exact
colour costs.** Change 1 (`s1`) plans each side that the first cut lays in
two colours as one dynamic programme along the side: each column takes one
stack of one-colour cubes, one cut's or the most that stack up it, and
neighbouring columns pay half a cube for every seam where their cuts differ.
Change 2 (`c2b`, over the nineteenth round's column plan) lets the cheapest
two-colour cubes of the first cut turn, up to an estimate of the model's
upright off-colour, never a cube whose off cells are of a piece of their
colour under 400 cells (a mirror, a beak, an eye). Over fourteen at 48 studs, turned falls
from 49.8% to 44.4% (1), 46.4% (2) and 46.3% (1+2), against the
nineteenth's 45.7%. Change 1 lays fewer parts than the nineteenth (the milk
truck 1.038 times `pre261`'s, against 1.101) but turns less; change 2 turns
more but its estimate overspends, and the turned parts come out over the
upright figure on three or four models.

#### Per model

Each arm on the nine models with colour runs at 48 studs: parts against
`pre261`'s, turned share, then off-colour under turned parts / under upright
parts, in percent of the show face they cover; **bold** where turned is
over upright, the bar. The armadillo, the benchy, the bunny, the teapot and
the objaverse scene have no two-colour cube, and neither change touches
them.

| Model | `pre261` | 1: one cut a side | 2: a budget | 1+2 |
|---|---|---|---|---|
| Avocado | 63%, **9.32**/3.60 | 1.047, 51%, 0.31/3.27 | 1.033, 56%, 2.06/3.33 | 1.026, 52%, 2.25/3.34 |
| Bob | 66%, **4.88**/3.95 | 1.014, 63%, 2.22/3.55 | 1.012, 63%, 2.67/3.68 | 1.013, 63%, 2.62/3.47 |
| Character | 35%, **7.44**/5.73 | 0.984, 29%, 0.00/5.65 | 1.017, 30%, 1.45/5.41 | 1.008, 30%, 1.42/5.41 |
| Fox | 52%, **1.25**/0.38 | 1.001, 52%, 0.21/0.38 | 0.997, 52%, **0.62**/0.38 | 0.988, 53%, **0.61**/0.38 |
| Milk truck | 71%, **5.46**/0.71 | 1.038, 57%, **1.73**/0.57 | 1.011, 66%, **2.80**/0.79 | 1.010, 66%, **3.55**/0.83 |
| Smithsonian-1 | 45%, **10.13**/3.03 | 1.011, 32%, 1.26/2.80 | 1.020, 33%, 3.13/3.45 | 1.011, 33%, **3.36**/2.76 |
| Smithsonian-2 | 38%, **4.38**/0.78 | 0.966, 31%, 0.34/1.64 | 0.948, 32%, 0.38/1.62 | 0.966, 31%, 0.34/1.64 |
| Spot | 68%, **4.15**/3.69 | 1.014, 60%, 0.80/2.62 | 1.033, 62%, 1.76/3.19 | 1.008, 63%, 2.02/2.86 |
| Toy car | 50%, **3.34**/0.91 | 1.007, 36%, 0.00/0.45 | 1.007, 46%, **1.31**/0.91 | 1.005, 46%, **1.40**/0.88 |
| Turned, nine | 54.2% | 45.8% | 48.9% | 48.7% |
| Turned, fourteen | 49.8% | 44.4% | 46.4% | 46.3% |
| Outline bare | | 7 of 9 | 7 of 9 | 7 of 9 |

Every arm lays each model in one piece, at least 97.8% in a part. Change 1
leaves joints past their load where `pre261` has none: two on the figure,
two on the fox and one on Smithsonian-2; 1+2 the fox's and Smithsonian-2's;
change 2 none.

The seam's weight moves change 1 back toward the column plan: at 0.1 of a
cube (`s1l`) turned is 47.6% on the nine and the milk truck lays 1.056
times. A side that shares its cuts bonds its cubes but fits fewer
one-colour cubes than each column's own best cut, and turns less: what
exact colour costs is the cubes it refuses, not their anchoring.

Change 1 puts a white row across the top of the milk truck's windscreen,
48 cells over 16 studs, plates 55 to 57, where the model is dark green:
cubes the plan took as one colour. Change 2, over the column plan, has 12.
Not traced.

#### The budget

The upright figure is known only once the model is laid. The budget
estimates it before: the share of the show face at a change of colour, times
0.1. That share does not follow the figure: upright off-colour over it runs
from 0.021 (the fox) to 0.256 (Spot). At 0.1 the milk truck may spend 3.08%
against its 0.71%; at 0.01 (`s12k`) almost no model spends anything and the
arm is change 1's. Spent freely, it buys back 2.9 of change 1's 8.4 points
on the nine, and no more: it opens only the first cut's cubes.

On the milk truck, the toy car and Smithsonian-2, upright parts are off on
under 1% of their face. The nineteenth round's final and every arm of this
one whose turned parts there are under that figure turn 5 to 14 points less
on them than `pre261`. A turned row is 2.5 plates, and these models draw
colours a plate or two apart; there the two bars, colour to the upright
figure and turned share, do not both hold.

#### The truck's mirror

The nineteenth round left open why refusing two-colour cubes loses the
milk truck's right mirror. It is not a miss of `_cube_holds`. `pre261` lays
the mirror studs up, a black 1 x 4 plate at plate 42 over x 24 to 27 with
plates and tiles on it, reaching one stud into the cab's corner column. With
no plan (`trace`), the two cubes of the cab's corner under it (x 24 to 25,
z 34 to 37, plates 40 to 44, facing +x) are refused, dark grey at plate 40
under green; the core lays the corner again and the 1 x 4 has nothing to
reach into. The mirror rides on how the cab's corner is laid: 1+2 and the
nineteenth round's final keep it; 1 alone, 2 alone, `s1l` and `s12k` lose
it. A rule that keeps a cube turned when a piece of its own
colour in it meets the model only side by side (`_piece`, behind
`SNOT20_HANG=1`) is built but was not run.

#### As a builder

`views/` holds 1+2's milk truck, Bob and avocado beside `pre261`'s
(`base-*`); looked at were the truck's front and corner, Bob's front and the
avocado's corner. **The milk truck keeps both mirrors.** Its windscreen's
top three plates are white across, a colour the model lacks there; the
bright green part `pre261` set in the windscreen, and the one in its side
window, are dark green. The grille is `pre261`'s, but its lamps now show the
model's orange over the tan. **Bob's beak and eye are as `pre261`'s**; the
ring's blue and purple patches are laid in other parts. **The avocado's cut
face** is laid in more, shorter rows, and a green part shows on the stone's
top and another under it, where `pre261` shows brown and pale flesh; the
bench's colour measure does not count them. Not traced.

#### What is left

- **The upright figure, measured.** Lay upright first, count, then spend;
  an estimate before laying misses by ten times either way.
- **Colour inside a turned row.** Where a model's colours are a plate or
  two apart, no cut of 2.5-plate rows follows them; only a part that
  changes colour inside a row would.
- **The windscreen's white row,** the avocado's green parts on its stone,
  and the hang rule, each untried.

### The twenty-first round: judged by the picture (2026-11-28)

Rounds seventeen to twenty held a turned side to two proxies, off-colour
and turned share, and on the milk truck, the toy car and Smithsonian-2 the
two could not both hold. Both stand for what a person sees, so this round
asks that: a blind judge shown the model beside two builds. Unit `snot21`,
from the twentieth round's code and record (`a8b16668`). Scripts, logs and
pictures are in `bench/results/snot21-2026-11-28`.

**In short: NO-GO. The judge prefers the round's arm to `pre261`, 0.674
(0.545 to 0.799) against the judge's own noise of 0.473 (0.384 to 0.567),
and no model less beyond its interval; but the fox keeps two joints past
their load, eight models show cells of their face `pre261` covers, and the
milk truck still loses its right mirror.** Turned share falls from 49.8% to
42.9% over the fourteen.

#### The judge

`src/dev/judge_views.gd` draws a build front and corner, and, given the
model's own file and the build's frame, the model by the same camera in the
same frame. `tools/bench/brickify_judge.py` shows Claude
(Opus, on the subscription through Claude Code, the Read tool only) the
model's two pictures and two builds', asking which is the better LEGO
version of the model: its colours where they are, its shape, its
smoothness. Each verdict is its own sample: fresh random names in a fresh
folder, the builds' order drawn, four framings at 0.93 of the frame. Eight
draws a model a run, two runs (seeds 1 and 2): 16 verdicts a model, 224
over the fourteen. A label's score is the share of verdicts preferring it,
with a bootstrap 95% interval over models and verdicts.

`pre261` against itself (A/A, each side at its own framing) scores 0.473
(0.384 to 0.567). By model the same pictures run from 0.188 (the toy car)
to 0.688 (the milk truck and the objaverse scene): one model's share means
little inside that. Where a model's two builds are byte for byte the same,
the table says "one picture" and its share is the framing's noise.

#### The arm

On the twentieth round's change 1 (a side cut as one, `SNOT20_BUDGET` now
off unless set to 1) with the hang rule on (`SNOT20_HANG` on unless 0):

1. **A turned cube's slopes keep to one colour** (`one_colour_slopes`, off
   with `SNOT21_SLOPES=any`). The windscreen's white row was a 3 x 2 curved
   slope in a cube's shell laid white across dark green at plates 55 to
   57: the slope was picked by the stud most of it covers. The truck's
   dark green laid white goes from 19 cells (`pre261`, turned) and 48
   (change 1) to 0. As `a1` (`c31d5a24`) the judge gave 0.612 (0.460 to
   0.759) and the avocado 0 of 16: a green part on its stone in every
   verdict.
2. **A part across two colours takes the colour of its studs that show.**
   The stitch joins a piece by laying two side-by-side parts again as one,
   in the colour of most of its studs: on the avocado's stone a medium
   nougat 1 x 1 tile and three green plates hidden behind it became one
   green 1 x 4, its end on the stone. Refusing such a part where what shows
   is two colours (`a2`) left the milk truck 31 parts nothing joined; laid
   by the studs that show (`a3`, `265dfd8b`), the stone is brown and nougat
   again and the avocado scores 12 of 16; over the fourteen 0.683 (0.540
   to 0.808).
3. **No turned cube a plate or two from another up its column**
   (`_cube_seam`). With a cube refused for its colours, the next cut's cube
   up the column stood a plate above the one below, and nothing holds a
   plate between two turned cubes: left out, the green core showed through
   the avocado's pale flesh as thin dark slivers, 50 cells in two-stud
   pairs (x 6 to 7 at plate 39, x 10 to 11 at plates 79, 85 and 91), the
   judge's second reason against it. A later cut's cube is refused there
   and the side laid upright. `a4` (`a87f9c31`): those cells are covered,
   the figure's two joints past load and Smithsonian-2's go, and the
   judge's 0.674 is the round's score.

#### Per model

`a4` against `pre261` at 48 studs: parts, turned share, then off-colour
under turned / upright parts in percent of the show face they cover, then
the judge's share preferring `a4` (16 verdicts).

| Model | `pre261` | `a4` | Judge |
|---|---|---|---|
| Armadillo | 53%, 0.00/0.00 | 0.994, 53%, 0.00/0.00 | 0.688 |
| Avocado | 63%, 9.32/3.60 | 1.031, 46%, 0.23/3.30 | 0.875 |
| Benchy | 39%, 0.00/0.00 | 0.998, 39%, 0.00/0.00 | 0.312 |
| Bob | 66%, 4.88/3.95 | 1.015, 60%, 0.53/3.59 | 0.375 |
| Character | 35%, 7.44/5.73 | 0.980, 29%, 0.00/5.56 | 1.000 |
| Fox | 52%, 1.25/0.38 | 0.993, 51%, 0.21/0.37 | 0.750 |
| Milk truck | 71%, 5.46/0.71 | 1.042, 55%, 0.56/0.50 | 0.625 |
| Objaverse | 4%, 0.00/1.07 | 1.000, 4%, 0.00/1.07 | 0.500, one picture |
| Smithsonian-1 | 45%, 10.13/3.03 | 1.010, 30%, 1.06/2.66 | 1.000 |
| Smithsonian-2 | 38%, 4.38/0.78 | 0.956, 28%, 0.38/1.73 | 0.562 |
| Spot | 68%, 4.15/3.69 | 1.017, 59%, 0.29/2.68 | 0.750 |
| Stanford bunny | 64%, 0.00/0.00 | 0.997, 64%, 0.00/0.00 | 0.438 |
| Toy car | 50%, 3.34/0.91 | 1.010, 36%, 0.17/0.43 | 1.000 |
| Utah teapot | 49%, 0.00/1.87 | 1.002, 48%, 0.00/1.86 | 0.562 |
| Fourteen | 49.8% | 42.9% | 0.674 (0.545 to 0.799) |

Every model is laid in one piece, at least 98.2% in a part, at most 1.042
times `pre261`'s parts. Turned parts are off-colour on at most 1.06% of
what they cover (Smithsonian-1), from up to 10.13%. Where the judge
prefers `pre261` it says the two are "almost the same", "close to a guess":
the benchy's cabin arch, Bob's ring a little rougher. The rule against
seams reaches the one-colour models too: the armadillo, the bunny and the
teapot lay a few parts fewer.

#### What is still wrong

- **The fox's two joints past their load,** a 1 x 2 plate on a 1 x 4 and
  a 1 x 4 brick on the plate, 114 g hung on two studs, 3.1 times (`pre261`
  none). Beside them change 1 turns the column at x 2 to 3 from plate 28
  where `pre261` turns it from 30; the twentieth round's change 2, over the
  column plan (`c2b`), had none.
- **The milk truck's right mirror.** No cube is refused there, so the hang
  rule does not see it. The cab corner's cubes under the mirror (x 24 to
  25, z 34 to 37), which `pre261` turns from plate 40 and the twentieth
  round traced the mirror to, are turned from plates 44 and 46 by the
  side's plan; the corner is laid upright below, a white cheese slope
  takes x 24, z 39 at plate 41 where `pre261`'s black 1 x 4 reaches one
  stud in, and the mirror's 5 parts are left out. The judge weighs the
  missing mirror against the bright green `pre261` sets in the windscreen
  and comes out 10 to 6 for the arm.
- **Show face `pre261` covers,** on eight models (the outline bar), the
  largest the avocado's skin edge, 27 cells at x 1, plates 29 to 53. Not
  traced.

#### As a builder

`views/a4` beside `views/base`, front and corner of all fourteen, were
looked at. **The milk truck's windscreen** is dark green throughout, no
white row and no bright green patch; **its grille** keeps `pre261`'s white
bars, dark openings, orange indicators and tan lamps; **its right mirror is
gone**, the left one kept. **Bob's beak** is orange as `pre261`'s, its back
edge a stud of yellow; the eye is kept. **The avocado's cut face**: the
stone is brown and nougat with no green on it, the pale flesh whole, with
no dark slivers across it. Where the judge prefers the arm 16 times of 16,
it names in `pre261` dark patches on the figure's face, see-through holes
in Smithsonian-1's chest and red stripes on the toy car's bonnet where the
model has orange flames.

#### What is left

- **Joints a side's plan leaves.** A column turned at another cut than
  `pre261`'s moves the core round it; where that hangs a part on two
  studs, the column should keep `pre261`'s cut.
- **A part that holds the model past a cube,** kept in its place whether
  or not the cube is turned: the truck's mirror.
- **Turned share.** Exact colour costs 6.9 points over the fourteen. The
  judge prefers it anyway; turned share is now a fact to report, not a bar.

### The twenty-second round: what a turned side cuts off (2026-11-28)

The twenty-first round's arm was preferred by the judge but left three
faults: two joints past their load on the fox, cells of the face `pre261`
covers left showing on eight models, and the milk truck's right mirror.
Unit `snot22`, from that arm (`2187a6fd`) with `pre261` merged in. Scripts,
logs and pictures are in `bench/results/snot22-2026-11-28`.

**In short: NO-GO. The fox holds and the truck keeps both mirrors, but the
judge no longer prefers the arm beyond its own noise: 0.562 (0.348 to
0.768) against 0.473, with the armadillo, Bob, the bunny, the fox and
Smithsonian-2 less.** Turned share falls to 23.8% over the fourteen, from
the twenty-first round's 42.9%, and three of the six models timed at the
same moment as `pre261` take more than 1.5 times as long.

#### What was found

All three come back to one thing. No part crosses a turned shell's plates,
so a few parts of the core that meet the rest only through a shell are a
piece apart. The stitch tries to join each piece; where it cannot, the lay
takes it out (`Plan.cut_off`) and the face over it shows through.

- **The avocado's skin edge** (27 cells, x 1, plates 29 to 53) is a column of
  1 x 1 bricks a stud across between two cubes turned from either side of
  it. Its foot meets the core side by side, and no way of the stitch joins
  it.
- **The milk truck's mirror** stands on a green row of plates beside the cab
  corner's shell. The row is cut off, the stitch's last way joins the
  mirror's black row only by splitting off 14 plates, and the mirror goes
  with it.
- **The fox** is not cut off. Its head hangs by a 1 x 2 plate on two studs
  beside the neck's shells. The upright patch (`_upright_about`) does hold it,
  but it leaves 0.6% of the fox in no part and 20 more cells of its face
  showing, so it is refused.

A patch laid upright and refused also changed the model beside it: the
copy shared the model's placements, and the mend that checked the patch
moved them. The avocado came back with four parts run into each other.
The patch now works on copies (`Placement.copied_into`).

#### The arm (`a5`, `6ec28195`)

Where the lay leaves a piece of 16 parts or fewer beside a shell, the model
is laid again once, with every shell beside such a piece given back to the
core before the core is laid (`Plan.beside_cut_off`, `Plan.give_back`;
`Shapes.last["cubes"]["beside"]`). The second lay is kept where it leaves
no more pieces apart.

Tried before it, and dropped:

- **Pieces found by cells before the lay** (a piece of the core of 64 cells
  or fewer touching a shell, face to face). The avocado's column reaches
  the core through its foot, so by cells it is never apart; only the
  stitch's failure shows it.
- **The shell's plates laid upright after the stitch,** a course at a time,
  for the stitch to join again. The new plates ran into the surface's parts:
  450 parts mended on the avocado, and the fox fell to 86.7% in a part.
- **The cubes beside the piece alone,** not their whole shell. The turned
  share stayed (the avocado 975 turned parts, `a4` 994), but the next cut's
  cube took the same plates: the truck's mirror still went, and the fox
  still hung.
- **The upright patch kept where it shows no more of the face** (holes of 4
  cells or more) and leaves up to 1% unfilled. On the fox it still showed
  20 more cells.

#### The numbers, `a5` against `pre261`

| Bar | Result |
| --- | --- |
| Judge preferred beyond A/A, no model less | **FAIL**: 0.562 (0.348 to 0.768); the armadillo 0.000, Bob 0.000, the bunny 0.062, the fox 0.125, Smithsonian-2 0.188 |
| Parts 1.06x or fewer | pass: 0.824 to 1.000 |
| One piece, 97% or more in a part | pass: one piece each, 98.2% or more |
| No joint past load | pass: none on the fourteen (the fox's two are gone) |
| No hole `pre261` lacks (`outline.py`) | **FAIL** on 7. The largest is the truck's, a row of 20 cells at plate 31 (x 4 to 23, z 46), and the truck leaves out 2 parts `pre261` laid. The rest are 4 to 6 cells (the avocado, Bob, the figure, Smithsonian-1, Spot, the toy car). `a4` failed on 8, the largest 27 cells. |
| The truck's both mirrors | pass: both laid, and the windscreen all dark green |
| Time 1.5x or less, same-moment pair | **FAIL**: the avocado 1.87x, the truck 1.60x, the fox 1.59x; the bunny 1.43x, the toy car 1.31x, Smithsonian-2 1.25x |
| Probes, Python suite | not run: a NO-GO round's code is not merged |

The judge prefers the arm 16 times of 16 on the avocado, the figure, the
milk truck and Smithsonian-1. Where it prefers `pre261`, it names scattered
dark grey parts on the armadillo's shell and the bunny's head, and stray tan
parts on Bob's neck. Upright off-colour, as a share of the face, rises on
the armadillo from 0.00% to 1.63% and on the bunny from 0.00% to 1.48%;
the avocado's from 3.60% to 8.71%. Those models gave back the most shells
(the armadillo 264 cubes, the bunny 383). Not traced: most likely the
core, laid where a shell stood, lays its hidden colour where the face now
shows.

#### What is left

- **Give back the cubes, and lay again until none cuts a piece off.** Cube
  by cube keeps the turned share; the truck's mirror needs the next cut's
  cube refused too.
- **Off-colour where a shell was given back.** Trace the armadillo's dark
  grey parts to the step that lays them.
- **The fox's head** needs its neck laid upright without the patch's gaps:
  the cubes about the joint refused in the lay itself, as a cut-off piece's
  would be.
- **Time.** The second lay is most of the extra time (the avocado took 1.87
  times `pre261`'s). Lay again only the region about the piece.

### The twenty-third round: whole cubes decided before the lay (2026-11-28)

The twenty-second round gave turned shells back after the lay, and the core
showed where they had stood. Unit `snot23`, from that arm (`c0505f3d`) with
`pre261` merged in, keeping the twenty-first round's colour rules. Scripts,
logs and pictures are in `bench/results/snot23-2026-11-28`.

**In short: NO-GO. The colour is fixed and the judge prefers the arm 0.723
(0.558 to 0.871) against an A/A of 0.473, the round's best; but it prefers
`pre261` on Smithsonian-2 16 times of 16, one joint is past its load there,
three models take more than 1.5 times `pre261`'s time, and the sphere in
`brickify_probe` bridges fewer seams than its bar.** No dark grey or tan is
left on the armadillo, the bunny or Bob, and the truck keeps both mirrors
and a windscreen all dark green.

#### What was found

- **The dark grey and the tan were edge parts in colours never made.** The
  edge of a turned side is laid in edge parts (the 3 x 3 brick without a
  corner and its kin). The lay chose them by fit alone; one in a colour no
  element of it comes in was laid in the nearest colour that does after the
  lay (`Brickify.made_colours`). The 3 x 3 brick without a corner is made in
  neither light bluish grey nor yellow: it came out dark grey on the
  armadillo's and the bunny's sides and tan on Bob's neck. It was not the
  core: the shells given back only made more edges. Now an edge part is
  laid only in a colour it is made in, its mirror twin too (`_wedged`), and
  every surface cell keeps its surface colour on every model: no part is
  recoloured after the lay on the armadillo, Bob or the bunny, where the
  twenty-second round recoloured 10, 4 and 14.
- **A piece cut off is answered before the lay that is kept.** After the
  first lay, every piece of 2 to 16 parts apart from the rest, taller than a
  brick and beside a turned side's plate, is found (`Plan.apart_beside`).
  Its plates and every plate beside them are refused (`Shapes.lay`'s
  `refused`), and the model is laid again: a cube with a plate refused is
  not turned (`_cube_refused`), so the side there is laid upright with the
  core, whole, in the same lay. That is done until no such piece is left,
  at most twice (`RELAYS`); a lay again is kept unless it leaves more parts
  apart. Nothing is given back after a lay.
- **Only the region about what changed is laid anew.** Laid again, the core
  parts of the lay before that stand away from every changed plate (a
  shell's in one and not the other, taken in one and not the other, or a
  piece's) are kept as they were (`Plan.keep_from`), and the lay lays only
  the plates they leave.
- **The fox's joints past load are answered in the lay.** Where a joint is
  past its load beside a turned side, Brickify lays the model again with the
  plates 2 studs and 5 plates about the joint refused, from the lay before
  (`Brickify._refused_about`, `"refused"` and `"_prior"` in the shape),
  checks it, and keeps it where fewer joints are past load and no more than
  0.5% less is covered; twice at most. The upright patch after the lay
  (`_upright_about`) is gone. The fox's two joints go in one lay again.
  Smithsonian-2's four come to one, and the last, a 1 x 4 tile on a 1 x 2
  plate by one stud, is beside no turned side, so it is not laid again.

Tried before the arm, and dropped:

- **Refusing only the shells beside a piece** (`d1`). The next cut's cube
  took the same plates, the lay went again up to three times, and the
  armadillo took 92 s where `pre261` takes 50.
- **Refusing for a tile alone** (`d2`). Of the milk truck's 40 parts cut
  off, 31 were tiles alone in a plate a shell gave back, which the lay takes
  out after as `pre261`'s does. Refused for those, its flank came out studs
  up along 12 studs where `pre261` turns it, and a row of its face showed.
- **Refusing for a cap a brick tall or less** (`d3`, `d4`): a plate with a
  tile on it, then a slope on a plate, between the fox's neck shells. Each
  laid the fox again and turned 81, then 87, cubes where `pre261` turns 104.
- **A lay again's first mend** counted the parts it left out twice (the fox
  said the same 8 parts twice), which `outline.py` read as more left out.

#### The numbers, `a6` against `pre261`

The arm, `a6` (`0b3fc5a6`), is all of the above: pieces of 2 to 16 parts,
taller than a brick, laid again for at most twice; the joint lay again
twice at most; edge parts in colours they are made in.

| Bar | Result |
| --- | --- |
| Judge preferred beyond A/A, no model less | **FAIL**: 0.723 (0.558 to 0.871) on 224, above the A/A's 0.567; Smithsonian-2 0.000 (0.000 to 0.000). Bob, the figure, the truck, Smithsonian-1 and the toy car 1.000; the fox 0.375 and the bunny 0.438, within their intervals |
| Parts 1.06x or fewer | pass: 0.938 to 1.046 |
| One piece, 97% or more in a part | pass: one piece each, 98.2% or more |
| No joint past load | **FAIL**: Smithsonian-2's 1 x 4 tile on a 1 x 2 plate by one stud (1.0 times its load); none on the other thirteen, the fox's two gone |
| No hole `pre261` lacks (`outline.py`) | **FAIL** on 8, the largest 7 cells (the armadillo's foot, x 26 to 27, plates 1 to 3; Spot's back). The truck's 20-cell row and the avocado's 27-cell column are gone; bare cells fall on 12 of the 14 (the truck 230 to 103) |
| The truck's both mirrors | pass: both, and the windscreen all dark green |
| Time 1.5x or less, same-moment pair | **FAIL**: the fox 1.71x, the avocado 1.60x, Smithsonian-2 1.52x; the armadillo 1.42x, the truck 1.26x, the bunny 1.19x, the toy car 0.94x |
| Probes, from the locked snapshot | **FAIL** 1: `brickify_probe`'s sphere bridges 51.5% of its seams, the bar 51.9% (`pre261` 52.7%). `cutshapes_probe` fails one picture check the same on `pre261`. The other 15 pass |
| Python suite | pass once `api/_insights_names.js` was written again for `src/dev/judge_views.gd` (the twenty-first round's): the snapshot's 3 FAILED were its two name checks and `test_loop`'s answer within a second under load (1.4 to 2.6 s); both files 51 passed again, the rest 2,418 passed |

Off-colour where the face shows falls from `pre261`'s 2.53% to 1.13%
(mean over the fourteen, `colour.txt`). The arm turns 3,455 cubes over the
fourteen where `pre261` turns 4,124; the twenty-first round's `a4` turned
3,520 and the twenty-second's `a5` 3,523.

The judge's reasons on Smithsonian-2 all say the two are almost the same
(confidence 55 to 57) and name the fuselage's roundel: `pre261`'s has its
red stripe, the arm's is a white block. `pre261` lays 7 red parts there,
every arm since the twenty-first round 4, but the twenty-first round's
judge put Smithsonian-2 at 0.562; the twenty-second 0.188. Not traced:
most likely the joint lay again, which refuses every cube 2 studs and 5
plates about Smithsonian-2's four joints, lays the fuselage side about the
roundel upright.

#### What is left

- **Smithsonian-2.** Trace the roundel to the step that loses its red, and
  the first lay's four joints past load to the cubes that make them;
  `a4` had none.
- **Time.** Laid again, a model's shells and stitch are done over whole:
  the avocado's stitch took 55.7 s where `pre261`'s takes 22.3, over three
  lays. Keep the shells of cubes that did not change, and stitch only the
  pieces about what did. The fox's joint lay again is 12.8 s of its
  33.6: laid, stood, mended and propped whole.
- **The sphere's seams.** 1.2 points fewer bridged than `pre261`'s; not
  traced (edge parts kept to their colours change which cubes turn).
- **The outline's small holes** (4 to 7 cells on 8 models) are the
  twenty-first round's, as in `a4`.

### The twenty-fourth round: small colour features, and a lay again kept local (2026-11-28)

The twenty-third round's arm `a6` was the judge's best yet but lost
Smithsonian-2's roundel red and took up to 1.7 times `pre261`'s time. Unit
`snot24`, from `a6` (`b42ddeb3`) with `pre261` (`6ccdff8c`) merged in.
Scripts, logs and pictures are in `bench/results/snot24-2026-11-28`.

**In short: NO-GO. The roundel keeps its red, off-colour falls again (0.96%
of the show face, `a6` 1.13%, `pre261` 2.53%) and the judge prefers the arm
0.732 (0.571 to 0.875) against an A/A of 0.473; but it prefers `pre261` on
Smithsonian-2 16 times of 16 for five pillars under its wings, two joints
there are past load, the fox and the armadillo take 1.3 to 1.9 times
`pre261`'s time, seven models have a hole `pre261` lacks, and the sphere
still bridges fewer seams than its bar.**

#### What was found

- **The roundel's red was laid over by a slope.** The fuselage roundel's
  red is two cells. The surface lays slopes and curves along the model's
  outline (`_fit_near`), and one in the colour round it took both cells:
  `pre261` laid one white, `a6` two orange. Now a slope or curve is not
  laid over a shown cell of another colour whose colour piece is under 64
  cells (`Plan._hides_feature`, `SMALL_FEATURE`; glass is not counted): a
  stripe, an eye, a roundel's centre keeps its colour. On Smithsonian-2 no red cell is
  off (`a6` 2), and its off cells fall from 31 to 10.
- **A lay again re-lays only what it changed.** Laid again, the core parts
  far from every changed plate were already kept (`keep_from`); now so is
  the rest. A cube's trial shell, the same in every way that decides it
  (its rows, its plates, the side studs holding it, the glass, the plates
  already laid about it), is taken from the lay before instead of laid
  anew (`Plan.trials`, in `lay_shell`: the fox's joint lay again took 14
  of them). Stitch and the joins after the lay work only on pieces with a
  part in the changed plates or two steps from them (`Plan.focus`,
  `_in_focus`), or a part laid anew; pieces kept whole are left as they
  were. The avocado went
  from 1.60 to 0.97 times `pre261`'s time, Smithsonian-2 from 1.52 to
  0.94, the bunny from 1.19 to 0.89 (same-moment pairs, `b2`).
- **A turned side may not leave a hole a builder would see.** `a6`'s shells
  kept up to seven plates in a row open on the show face (a cube may leave
  a fifth of its plates). Now a cube is not turned where its shell leaves
  four or more plates of the model's face together uncovered and not given
  back to the core (`_holed_cubes`, `HOLE_PIECE`). As the bench sees it:
  a row of a shell is two and a half plates, so at a side's top or foot it
  can end half a plate into the model's last plate, which the shell
  counted covered and the eye does not; a plate counts covered for the
  hole rule only where a row holds its middle (`seen_at`, `SEEN_EDGE`).
  The toy car's flank row (six cells along its top) went, and its newly
  bare pieces of four or more fell from 6 to 3; the truck's bare cells
  from 103 to 64.
- **Where a joint lay again spends its time.** `_refused_about` now says
  it (`spent` in the bench's `refused_about`): the fox's, which takes its
  two joints past load to none, spends 5.0 s laying (14 shells reused),
  5.2 s mending and 1.9 s propping, against `pre261`'s 13.7 s for the
  whole fox. The mend and the props are over the whole model.

Tried and dropped: features judged on cells open sideways only (`side`,
traced on Smithsonian-2): the same two joints, the same red.

#### The numbers

The arm judged by the picture is `b2` (`e630d08b`: the feature rule, the
local lay again and the hole rule); `b3` (`25abc82d`) adds the hole rule
as the eye sees it and is measured on the fourteen.

| Bar | Result |
| --- | --- |
| Judge preferred beyond A/A, no model under 6/16 | **FAIL**: `b2` 0.732 (0.571 to 0.875) on 224, clear of the A/A's 0.473; Smithsonian-2 0.000 (every reason names "columns hanging below the wings"); the teapot 0.438, the bunny 0.500, the fox 0.562, the armadillo 0.562; Bob, the figure, the truck, Smithsonian-1, Spot and the toy car 1.000 |
| No joint past load | **FAIL**: Smithsonian-2's two at its wing roots, a 1 x 6 plate on a 1 x 3 by one stud (2.3 times its load) and a 2 x 3 plate on a 1 x 2 by one stud (1.7 times); none on the other thirteen |
| 98% or more in a part, one piece | pass: 98.2% or more, one piece each |
| The truck's both mirrors | pass |
| No hole `pre261` lacks (`outline.py`) | **FAIL** on 7: the armadillo's foot (7 cells), Bob, the figure's bottom row, the truck (4), Smithsonian-1 (4), Spot's top row, the toy car (6, along its other flank's top) |
| Time 1.15x or less, same-moment pair | **FAIL**: `b2` the fox 1.51x, the armadillo 1.30x; the truck 1.13x, the toy car 1.01x, the avocado 0.97x, Smithsonian-2 0.94x, the bunny 0.89x. `b3`, at a load of 74 to 107: the fox 1.91x, the armadillo 1.40x, the avocado 1.28x, the others 0.89x to 1.10x |
| `brickify_probe` | **FAIL** 1: the sphere bridges 51.5% of its seams, the bar 51.9% (`pre261` 52.7%), as in `a6` |
| Parts | 0.962x to 1.049x `pre261` |
| Python suite | not run (NO-GO) |

The arm turns 3,384 cubes over the fourteen where `pre261` turns 4,124 and
`a6` 3,455.

**Smithsonian-2's pillars.** `pre261` and `a6` stand two pillars of 1 x 1
bricks under its wings to the ground; `b2` and `b3` stand five. They are
the props for the two wing-root joints (`_propped`), and the joints stay
past load with them: a pillar that does not bring its joint under load is
kept all the same, and the judge sees it.

**The sphere's seams.** The build the bar reads is the sphere laid
upright (1,586 parts, against the turned build's 1,959), so the loss is
in a rule that changes the upright lay, not in the shells: of `a6`'s, the
twenty-first round's one-colour slopes, shown-stud colour across or seam
rule, or the twenty-third's edge parts kept to their colours.

#### What is left

- **Smithsonian-2's wing roots.** Trace the two joints (core plates at
  plates 8 and 9 held by one stud beside the fuselage's turned side) to the
  cubes that make them, and take back a pillar that leaves its joint past
  load.
- **Time.** The joint lay again mends and props the whole model (the fox's
  7.0 s of its 12.0); mend and prop only the region laid again. The armadillo's
  two lays again for pieces apart cost core 13.3 s against 7.6 and shells
  13.2 s against 8.2.
- **The outline's holes** on five models (the armadillo's foot, Bob, the
  figure's bottom row, Smithsonian-1, Spot's top row) are not at a shell's
  row edge: the hole rule left them as they were.
- **The sphere's seams**, in the upright lay, above.

### The twenty-fifth round: a joint past load tied inside the shape (2026-11-28)

The twenty-fourth round's arm stood Smithsonian-2 on five pillars of 1 x 1
bricks from under its wings to the ground, which the plane never touches,
and the judge named them in every verdict. Unit `snot25`, from the
twenty-fourth round's tip (`71bb3356`, `b3`) with `pre261` (`e39a94a0`)
merged in. Scripts, logs and pictures are in
`bench/results/snot25-2026-11-28`.

**In short: NO-GO. No part goes outside the model's outline any more
(`pre261` lays 4 parts under Smithsonian-2 and 2 beside the objaverse
scene),
and no joint is past load on any of the fourteen, with 98.2% or more of
each in a part and one piece. The judge prefers the arm 0.812 (0.679 to
0.929) against an A/A of 0.473, its best yet, and Smithsonian-2 16 times
of 16 (the twenty-fourth round's 0); but the fox 5 of 16, on pictures it
calls "almost the same". And the fox (1.18x and 1.30x in
two pairs), the armadillo (1.29x) and the truck (1.30x) take longer than
1.15 times `pre261`, seven models keep a hole at the outline `pre261`
lacks, and the sphere bridges 51.5% of its seams against a bar of 51.9%,
all three as the twenty-fourth round left them.**

**Shipped by the lead's call (2026-11-28).** The bars said NO-GO, but the
lead looked at the pictures beside `pre261`'s and merged the arm (`c4`,
`06070999`): the judge's 0.812 is clear of the A/A, Smithsonian-2 stands
with no pillars under its wings, the truck keeps one dark green windscreen
and both mirrors, and nothing is propped from outside the model. The fox's
5 of 16 is the per-model noise its renders show (the twenty-fourth round's
`b2` fox, 919 to 1,744 pixels apart, got 9). The time, the outline's seven
and the sphere seams are the twenty-sixth round's (`snot26`).

#### What was found

- **The bench never counted a part outside the model.** It does now
  (`under` in each `smooth.json`, `_under` in `src/dev/brickify_bench.gd`):
  a part with no cell in the measured model or a cell beside it, counted
  below the model's lowest plate, beside it, and where the measuring
  joined it. `pre261`
  over the fourteen: 6 (Smithsonian-2's 4 under its wings, the objaverse
  scene's 2 beside it); the arm: 0.
- **A prop is a part outside the shape.** Smithsonian-2's wing root is two
  plates thick with both seams in line; a prop went from under it to the
  ground. Now nothing added to hold or join goes where the model is not
  (`Laid.inside`): a pillar is in the model or beside it every plate of
  the way down, and a plate laid across a joint has a cell there. A prop
  can reach the ground only where the source itself does.
- **What holds a wing is a course laid across the seam, of the parts
  already there.** The ties (`Laid.bond`, `_course_across`) re-lay a plate
  of the piece and one of the rest beside it as a longer plate spanning
  the joint. Laid at once, four ties cut Smithsonian-2's wing root into
  three pieces, and every tie was taken back with them. Now each tie is
  kept only if the model is in no more pieces after it (`_lay_across`,
  `Laid.pieces`), and the ties come in weighed rounds
  (`PROP_ROUNDS` 4, `_propped`): a round is kept where fewer joints are
  past load, or as many nearer it (`_past`). Smithsonian-2 is held by
  seven parts laid across in three rounds, no pillar, 98.86% of it in a
  part (`pre261` 97.22%).
- **A tie is never laid again by a later round.** The fox's head, 146
  parts, hangs from its neck on one stud at 11.06 times its load. The
  first round ties it there, and the weak joint moves a plate up the
  column the head hangs from: two joints at 3.09. The second round laid
  the first's tie again for them, and the head hung on one stud again.
  What a round kept is now held fast (`Laid.fixed`, by `_key_of`): the fox
  is held in two rounds, two checks of 1.2 to 1.5 s each.
- **The ties come before the joint lay again,** which runs only for what
  they leave. Over the fourteen the ties leave nothing, so no model lays
  again about a joint: the fox's lay again (5.0 s laying, 5.2 s mending in
  the twenty-fourth round) is gone.
- **Inside is the outline with a cell either way,** as the bench counts
  it. Kept to the model's own cells, the objaverse scene's mend laid 147
  parts across its joints where `pre261` lays 205, and its share in a
  part fell from 98.17% to 97.82%; now 202, and 98.18%.

#### The numbers

The arm judged by the picture is `c4` (`06070999`).

| Bar | Result |
| --- | --- |
| Judge preferred beyond A/A, no model under 6/16 | **FAIL**: 0.812 (0.679 to 0.929) on 224, clear of the A/A's 0.473; the fox 0.312 (5 of 16), the benchy 0.375, the bunny 0.625, the objaverse scene and the teapot 0.688; Smithsonian-2, the figure, the truck, Smithsonian-1 and Spot 1.000 |
| No joint past load | pass: none on the fourteen |
| No part outside the source's outline | pass: 0 on the fourteen (`pre261` 6) |
| 98% or more in a part, one piece | pass: 98.18% (the objaverse scene) or more, one piece each |
| The truck's both mirrors | pass |
| No hole `pre261` lacks (`outline.py`) | **FAIL** on 7, as the twenty-fourth round: the armadillo's foot (7 cells), Bob (5), the figure's bottom row (5), the truck (4), Smithsonian-1 (4), Spot's top row (5), the toy car's flank top (6) |
| Time 1.15x or less, same-moment pair | **FAIL**: the fox 1.18x and 1.30x (two pairs), the armadillo 1.29x, the truck 1.30x; the toy car 1.06x, the avocado 0.99x, Smithsonian-2 0.93x, the bunny 0.90x (load 79 to 114) |
| `brickify_probe` | **FAIL** 1: the sphere bridges 51.5% of its seams, the bar 51.9% (`pre261` 52.7%) |
| Other probes | pass: the twelve of `probes.sh` beside it, 0 FAIL |
| Parts | 0.940x (Smithsonian-2) to 1.049x (the truck) `pre261` |
| Python suite | pass: 2,421 passed, 0 failed |

**The fox's 5 of 16.** Every verdict against it names two grey patches
on its white chest (the underside of its muzzle, in shade) and an orange
block sticking out under its chin; those for it, its orange muzzle where
`pre261`'s is a stack of white plates. Both are in the twenty-fourth
round's `b2` fox, which the judge gave 9 of 16: the two renders differ
in 919 and 1,744 of a million pixels. It is the muzzle's lay, not the
ties, and the judge near even on it.

**Where the time goes.** The fox: its two tie rounds are two whole-model
checks (about 2.8 s of its 12.9, `pre261` 9.9). The armadillo lays three
times (`relays` 2: the cubes beside a piece cut off refused and laid
again), its shells in 14.9 s against 10.7. The truck lays its shells in
17.2 s against 5.1.

#### What is left

- **The fox's column.** Each tie moves the head's weak joint a plate up,
  so each is a round and a check. Weigh the joints above a tie from the
  room's own studs, and tie the column in one round.
- **The fox's muzzle:** the orange plate under its chin and the shade
  under the white muzzle.
- **The armadillo's relays and the truck's shells,** as the twenty-fourth
  round left them.
- **The outline's holes** and **the sphere's seams,** as the twenty-fourth
  round left them.

### The twenty-sixth round: the edge lay's cost (2026-11-28)

The twenty-fifth round shipped by the lead's call with four bars failed:
the fox, the armadillo and the truck past 1.15 times `pre261`'s time, seven
holes at the outline, the sphere's seams and the fox's muzzle. Unit
`snot26`, from `pre261` at the twenty-fifth round (`ad5eafdf`). Scripts,
logs and traces are in `bench/results/snot26-2026-11-28`.

**In short: NO-GO. The edge lay costs less and lays the same parts:
every one of the fourteen is laid part for part as `pre261` lays it,
in 0.94 of round 25's time (the median over the fourteen of three same-moment pairs; 0.76 to 1.03). The fox's column is still tied in two rounds, two whole-model
checks, and the fox is 1.23 times the old `pre261`; the outline's seven
holes, the sphere's 51.5% of seams and the fox's muzzle are as the
twenty-fifth round left them.**

#### What was found

- **Most of an edge lay asked about spots no part could take.** The edge
  parts lay (`Plan._wedged`) tried every part at every edge stud,
  reading what the shape covers there sixteen times a stud, and then
  refused most of them for a stud they would not cover. Traced, it was
  11.4 s of the milk truck's first lay of about 60 s (its core 10.0 s).
  A part is now tried only where its first stud is one still to be laid
  (`one_stud` in `_wedged`), which every lay it took has: 7.5 s, the core
  7.2 s, the same parts.
- **The colour plan was made again for every lay of one model.** The
  cubes' colour plan (`_colour_planned`) reads only the cuts, which a lay
  again does not change: made once a model (`Plan.colour_plan`) and
  handed to the lay again with the trials, 0.8 s a lay again on the
  truck, the same parts.
- **Weighed from the room's own studs, the fox's column still waits a
  round.** The first tie leaves its head on parts of itself joined to the
  tied parts, so the joint a plate up reads as held elsewhere and the next
  round ties it; split between the parts the ties laid, as before; weighed
  as the whole column's load on each of its joints, the first round tied
  six times and left as many joints past load, and the second found a new
  one at 6.37. Neither is kept: the fox is tied as the twenty-fifth round
  ties it. One round wants the column's load read the way the check reads
  it, from the parts' own joints, not from a flood of the room.
- **What the shape covers, kept for the model, is not the same answer.**
  Asked once a model rather than once a layer (the brick-high layer and
  the plate a plate up ask the same middle), the toy car, which lays
  once, took two other plates. Not kept: why the same middle answered
  otherwise was not found, and an answer that lays other parts is not a
  cache.
- **The outline's holes** are two kinds, read by `scripts/gaps.sh`
  (`src/dev/snot_gaps.gd`): the toy car's flank top was laid and then
  taken out by the mend; Bob's are a shell's plates with no part of it
  there, the nearest further in. Neither is the shell's row edge the
  twenty-fourth round's rule fills.
- **The sphere's seams:** `pre261` laid 16 1 x 2 x 2 bricks (`30505`) in
  one grey where the arm lays 40 plates of another (`2450`), as `30505`
  is not made in it: 51.5% of the seams bridged against the bar's 51.9%.
- **The fox's muzzle:** the orange plate under its chin is a turned plate
  across the white and orange rows, coloured by most of its open cells
  (`lay_shell`'s `shown_at`); the grey is the white muzzle's underside in
  shade, as in `pre261`'s.

#### The numbers

The arm is `f` (`c6058f73`), laid at the same moment as the old `pre261`
(`6a27cc0e`) and the twenty-fifth round's (`ad5eafdf`) in one heavy job a
model (`scripts/pair3.sh`).

| Bar | Result |
| --- | --- |
| Judge preferred beyond A/A | not judged: the arm lays the same parts as `pre261` on all fourteen (`scripts/same.py`), so its pictures are `pre261`'s; against the old `pre261` it is the twenty-fifth round's 0.812 |
| No joint past load | pass: none on the fourteen |
| No part outside the source's outline | pass: 0 on the fourteen |
| 98% or more in a part, one piece | pass, as `pre261` |
| The truck's both mirrors | pass, as `pre261` |
| No hole `pre261` lacks (`outline.py`) | **FAIL** on 7, as the twenty-fifth round |
| Time 1.15x the old or less, 1.0x round 25 or less | **FAIL**: the fox 1.23 times the old `pre261` (the median of three pairs: 1.21 to 1.63), the armadillo 1.15; against round 25 Smithsonian-2 1.03, the rest 0.76 (Spot) to 1.00, the truck 0.83 |
| `brickify_probe` | **FAIL** 1: the sphere's seams 51.5%, the bar 51.9% |
| Other probes | pass: the twelve beside it, 0 FAIL, but `stability_probe`, whose Orthanc was checked in 5.4 times its building at a load of 60; at the same moment as round 25's, 2.17 times in both (`pair_probes/`) |
| Python suite | 2,428 passed, 1 failed: `test_loop`'s analytics answer at 1,053 ms against 1,000 at a load of 60; at the same moment as round 25's, 11 passed in both (`loop_f.log`, `loop_r25.log`) |

Each model's lay, check and measure against the old `pre261` and round 25's, in
three same-moment pairs (`a1`, `a3`, `f`; `scripts/pooled.py`, in
`judge/pooled_times.txt`), at loads of 52 to 101 on 24 cores:

| Model | `a1` old / r25 | `a3` old / r25 | `f` old / r25 | Median old | Median r25 |
| --- | --- | --- | --- | --- | --- |
| armadillo | 1.11 / 0.85 | 1.15 / 1.11 | 1.33 / 0.96 | 1.15 | 0.96 |
| avocado | 0.95 / 0.75 | 1.03 / 0.90 | 0.85 / 0.78 | 0.95 | 0.78 |
| benchy | 0.93 / 0.83 | 1.14 / 1.00 | 0.80 / 0.88 | 0.93 | 0.88 |
| Bob | 0.75 / 0.86 | 0.77 / 0.83 | 0.82 / 0.98 | 0.77 | 0.86 |
| figure | 0.70 / 1.01 | 0.74 / 0.94 | 0.90 / 1.00 | 0.74 | 1.00 |
| fox | 1.23 / 1.02 | 1.21 / 0.98 | 1.63 / 0.99 | **1.23** | 0.99 |
| milk truck | 0.90 / 1.00 | 0.98 / 0.81 | 0.92 / 0.83 | 0.92 | 0.83 |
| objaverse scene | 0.87 / 0.96 | 0.86 / 0.93 | 0.91 / 0.98 | 0.87 | 0.96 |
| Smithsonian-1 | 0.82 / 0.93 | 0.68 / 0.80 | 0.81 / 1.12 | 0.81 | 0.93 |
| Smithsonian-2 | 1.06 / 1.03 | 0.81 / 1.12 | 0.72 / 0.74 | 0.81 | **1.03** |
| Spot | 0.83 / 0.91 | 0.74 / 0.76 | 0.57 / 0.68 | 0.74 | 0.76 |
| bunny | 0.97 / 1.00 | 0.95 / 1.06 | 0.87 / 0.99 | 0.95 | 1.00 |
| toy car | 0.86 / 0.91 | 0.99 / 0.96 | 0.90 / 0.94 | 0.90 | 0.94 |
| teapot | 0.92 / 0.92 | 1.11 / 1.06 | 0.97 / 0.92 | 0.97 | 0.92 |

`a1` and `a3` held the column ties and (`a3`) the middles kept, laying the fox and
the toy car otherwise; the rest of their lays are `f`'s. The fox's time over the
old `pre261` is its two tie rounds' checks (its check 11.7 s against 5.4, its lay
6.7 s against 8.6, in `a1`'s pair).

#### What is left

- **The fox's column:** one round wants each joint above a tie weighed as
  the check weighs it, from the parts' own joints.
- **The outline's holes:** the mend's take-outs at the toy car's flank top
  and the plates behind Bob's shells.
- **The sphere's seams:** a part made in the colour where `30505` is not.
- **The fox's muzzle:** a turned plate across two colours' rows takes the
  row it shows, not most of its cells.

### The twenty-eighth round: round 27's causes as rules (2026-11-29)

The twenty-seventh round (`snot27`, NO-GO, not merged) found a cause and a
rule for the fox's two tie rounds, the sphere's seams and the toy car's
outline hole, and each rule opened a new 4-cell hole in the objaverse
scene. Unit `snot28`, from `pre261` (`2fe0f35b`). Scripts, logs and traces
are in `bench/results/snot28-2026-11-29`.

**In short: two of the three rules are kept. The fox is tied in one
round, the toy car's column stands where it is laid, and the objaverse
scene keeps more of itself (98.43% in a part against 98.18%). The
sphere's edge rule is not kept. The judge prefers the round to `pre261`
0.558 of 224 times (A/A 0.473). The outline still fails on seven models
and the sphere's seams on `brickify_probe`, as on `pre261`, and the time
is not shown at or under `pre261`'s on seven models it lays part for part
alike: the box's load moves two Godots at the same moment further apart
than anything the round changed.**

#### What was found

- **Why round 27's tie opened the hole.** It tied a brick laid again as
  its three plates at the plate its piece hangs from *or stands on*. In
  the mend's tie of pieces apart, a 1 x 2 brick of the objaverse scene
  (`3005`, x 30, plates 0-2, z 5) with a tile on it was offered ties only
  at its top plate, the one its tile stands on; none fitted there, so the
  piece was taken out with its tile, a hole down to the ground. Kept in
  the load rounds alone, the same half left the milk truck three joints
  past their load (`quick/hC`).
- **The fox needs the other half, without a way out.** Its head's brick
  hangs from its bottom plate. "Tie there, or where no tie fits there, as
  before" (`a1`) laid the fox as `pre261`: no tie ever fits at that plate,
  so the brick was still tied at its middle one. Refused every other
  plate, the round ties another brick and the fox is held in one round.
  In both the mend and the load rounds (`quick/hA`) the objaverse scene
  changed by a part; in the load rounds alone (`quick/hB`) it is laid as
  `pre261` lays it. Kept so (`Laid._at_hanging_plate`, `Laid.loads`): a
  piece apart hangs from nothing yet.
- **The toy car's column is a piece the stitch left apart one plate up.**
  The shape has nothing in plate 11 under x 23, z 8-13. The column over it
  (a `30414` at plates 12-14 with an `87079` on its side studs, four
  `3024`s and the `3009` at plates 15-17) meets the rest by no stud; after
  81 rounds the stitch still had 16 pieces apart, this among them; the
  check's exact seat moved it 8 LDU down onto plate 10's studs, and plate
  17 showed. Now, after the stitch, a piece one plate off the rest, its
  foot over the rest's studs or its studs under the rest's foot with
  nothing between, is held by plates laid in that plate, in the colour of
  the part each holds (`Plan.shim`). It holds the column where it stands,
  and pieces of the objaverse scene too: 10,789 parts against 10,745, 504
  faces bare against 579, 166 parts left out at its middle against 170.
- **The narrow edge rule raises the seams too little.** Studs beside an
  edge's plates went to plates only where the shape runs the same three
  plates straight up two studs about (`e1`): the sphere's seams 51.6% with
  1,709 parts, against `pre261`'s 51.5% with 1,586; `brickify_probe` asks
  51.9% and fewer than 1,606 parts. Not kept. The rim is three corner
  plates (`2450`) stacked, and the middle one shares no part over or under
  with the brick beside it however that brick is laid.
- **The outline count stays seven.** The column's hole is gone (6 faces at
  x 23, plate 17, z 8-13), but against the twenty-fourth round's lay the
  toy car has two more 4-face holes at its front corners (x 2-3 and 20-21,
  plate 4, z 0-1), which `pre261` has too.

#### The numbers

The arm is `f` (`ee64e696`), the two rules on `pre261`; each rule was also
laid alone (`t2`, `c1`), every lay beside `pre261` in one heavy job a model
(`scripts/pair2.sh`).

| Bar | Result |
| --- | --- |
| Judge preferred beyond A/A | pass: 0.558 (0.478 to 0.638) of 224, A/A 0.473; the fox 0.688, the objaverse scene 0.625, the toy car 0.625; the eleven laid part for part as `pre261` lays them drawn from `pre261`'s pictures, the figure's change inside and its pictures the same pixels |
| No model under 6 of 16 | pass: Spot 6 (its two pictures the same) |
| No joint past load | pass: none on the fourteen |
| No part outside the source's outline | pass: 0 on the fourteen |
| 98% or more in a part, one piece | pass: one piece each, the objaverse scene 98.43% (`pre261` 98.18%), the rest as `pre261` |
| The truck's both mirrors | pass: the truck laid part for part as `pre261` |
| No hole `pre261` lacks (`outline.py`) | pass: 0 against `pre261` laid at the same moment |
| Fewer than seven outline FAILs | **FAIL**: 7 against the twenty-fourth round's lay, as `pre261`; the toy car's other two holes |
| Time 1.0x `pre261` or less | **not shown on seven**: the median of one to six pairs a model is 0.87 to 0.99 on seven (the fox 0.95, the toy car 0.99, the objaverse scene 0.89) and 1.01 to 1.15 on seven laid part for part as `pre261` lays them, with the arm's Godot started second or first. There the gap is in steps whose code did not change: the teapot 1.15 in all, 1.47 in its unchanged steps (`lay.core`, `lay.shells`, `lay.stitch`, `measure`) and 1.4 to 4.2 s faster in the rest; `lay.core`, before any changed line, differs 0.39x to 2.29x between the two Godots of one pair; `pre261` beside itself 0.92 (armadillo) and 0.98 (milk truck) |
| `brickify_probe` | **FAIL** 1, as `pre261`: the sphere's seams 51.5%, the bar 51.9% |
| Other probes | pass: the twelve beside it, 0 FAIL |
| Python suite | pass: 2,432 passed, 0 failed |

#### What is left

- **The sphere's seams:** a part made in the grey where `30505` is not,
  so the rim's middle plate is crossed.
- **The toy car's front corners:** two 4-face holes at plate 4 that
  `pre261` also leaves.
- **The fox's muzzle**, as the twenty-sixth round left it.

### The twenty-ninth round: the time, the toy car's corners, the sphere's seams (2026-11-29)

The twenty-eighth round left three things: a time it could not show at or
under `pre261`'s, two 4-face holes at the toy car's front corners, and the
sphere's seams under `brickify_probe`'s bar. Unit `snot29`, from `pre261`
with round 28 merged (`05f85ca9`). Scripts, logs and traces are in
`bench/results/snot29-2026-11-29`.

**In short: round 28 cost no time; its shim is made cheaper anyway. Both
holes are closed, and the sphere's seams pass (52.3%, the bar 51.9%), each
by a general rule kept only after it passed alone. The judge prefers the
round to `pre261` 0.549 of 224 times (A/A 0.473). The outline fails on six
models (seven before), none new. Spot, laid part for part as `pre261`,
drew 5 and 3 of 16 on two identical pictures.**

#### What was found

- **Round 28's time was the box's load.** Beside `pre261`, both Godots
  under `/usr/bin/time` with each started first once (`quick/t1`, `t2`),
  round 28's CPU seconds are 0.97 to 1.01 of `pre261`'s on thirteen models
  and 0.89 on the objaverse scene, while the wall times of the same pairs
  run 0.86 to 1.26, the benchy at 1.26 laid part for part alike. Round
  28's own code (the shim and the hanging-plate filter, timed in place) is
  under 0.8% of any model's time. Nothing was removed. The shim walked
  every plate of every part to find the few dozen next to a piece apart;
  it now looks only at those (`Plan.shim`), and lays the same plates on all
  fourteen in half the time (the armadillo 285 to 129 ms, the objaverse
  scene 746 to 384).
- **The corners are plates given back that nothing can hold.** The corner
  cube's shell (phase 3, plates 3 to 7) left its plate-4 row uncovered.
  `_give_back` returned that row to the core, which laid it as a tile
  under the shell (`under_shell`) with air below it. Nothing joins such a
  tile, so `cut_off` took it out, and the face showed a hole the shell
  check never saw: given back, the plates were not counted open. Now a
  plate given back under a plate the shell keeps, with nothing of the core
  under it, counts as open when the shell's face is judged for holes
  (`Plan._unheld_back`, `_holed_cubes`), and the cube is laid the plain way.
  The toy car's bare faces go from 49 to 41, the figure's from 114 to 95,
  the benchy's from 84 to 82 and Smithsonian-1's from 209 to 203. The other
  ten are laid as before.
- **Counted anywhere else, the rule does harm.** Counted also in the fifth
  of its plates a cube may leave open (`CUBE_HOLES`, `quick/h1`), it changed
  twelve models and left Smithsonian-2 a joint past its load (a `3666` on
  one stud of a `3623`, 1.8 times its load). Calling the cube capped when a
  ledge a plate thick lies under it (`quick/c1`) missed the corners
  altogether: the plate is the shell's own row, not a ledge under it. It
  also cut the turned share 3 to 10% on most models and opened a 24-cell
  hole in Smithsonian-2.
- **The sphere's rim had no part to bridge it.** Its brick-high edges are
  light bluish grey, the one colour `30505` (the 3 x 3 brick without a
  corner) is not made in, so the edge lay stacked three `2450` corner
  plates, and nothing beside the middle one shares a part with it. The
  3 x 3 facet brick (`2462`) has the same cut and is made in that grey; the
  core fills the corner it leaves open. It is offered only where the part
  it stands for is not made (`Shapes.STAND_INS`), so a colour with `30505`
  lays exactly as before. The sphere: 52.3% of its seams bridged (51.5%),
  1,565 parts (1,586), 31.1% of them 1 x 1. Of the fourteen it changes
  only the objaverse scene, the bunny and the teapot, with the same bare
  faces and share in a part.
- **The teapot's Godot uses 11% more CPU** in all three pairs, but its
  Brickify is 0.84 and 0.93 of `pre261`'s (`total_ms`). The extra comes
  after the build is timed, in the bench's colour measure, which loads the
  facet brick's mesh for its twenty `2462`s.

#### The numbers

The arm is `z` (`6613569b`): the cheaper shim, the stand-in and the
corner rule. The stand-in (`e1`) and the corner rule (`k1`) were each laid
and judged alone first. Every lay is beside `pre261` in one heavy job a
model (`scripts/pair4.sh`), once with each Godot started first (`z1`,
`z2`).

| Bar | Result |
| --- | --- |
| Judge preferred beyond A/A | pass: 0.549 (0.429 to 0.665) of 224, A/A 0.473; alone, the stand-in 0.562 and the corner rule 0.567 |
| No model under 6 of 16, rerun once | pass but for Spot: Bob 3, then 10 on its rerun; Spot 5, then 3. Spot is laid part for part as `pre261` and its two pictures are the same pixels; across the round's five judgings of them it drew 10, 5, 5, 3 and 6. The corner rule alone: the toy car 5, then 9 |
| No joint past load | pass: none on the fourteen |
| No part outside the source's outline | pass: 0 on the fourteen |
| 98% or more in a part, one piece | pass: one piece each, the lowest the objaverse scene at 98.43% |
| The truck's both mirrors | pass: the truck laid part for part as `pre261` |
| No hole `pre261` lacks (`outline.py`) | pass: 0 against `pre261` laid at the same moment |
| Fewer than seven outline FAILs | pass: 6 against the twenty-fourth round's lay, none new; the toy car's corners no longer fail |
| Time 1.0x `pre261` or less | by CPU seconds, both orders: 0.89 to 1.02 on thirteen (the objaverse scene 0.89, the fox 0.96, the toy car 0.97); the teapot 1.11, its Brickify 0.84 and 0.93 (above). By the bench's wall time, 0.83 to 1.36 a pair, the widest gaps on models laid part for part as `pre261` (Smithsonian-2 1.36 and 1.27, CPU 1.02) |
| `brickify_probe` | pass: 0 FAIL; the sphere's seams 52.3%, the bar 51.9% |
| Other probes | pass on a rerun: `stability_probe` failed one cost ratio of a check under load each of its first two runs (a different one each time), and passed the third; `pre261` passed beside both |
| Python suite | pass: 2,432 passed, 0 failed (`minitest_z2.log`); the first run failed two wall-clock timers under load (`test_deploy_checks`' 5.5 s, `test_named_calls`' 0.3 s) |

#### What is left

- **The fox's muzzle**, as the twenty-sixth round left it.
- **Six outline FAILs** against the twenty-fourth round's lay: the
  armadillo, Bob, the figure, the milk truck, Smithsonian-1 and Spot.
- **The judge's draws on identical pictures** can fall to 3 of 16, so the
  6-of-16 bar on its own cannot tell a worse model from an unchanged one.

### The thirtieth round: an honest judge, the build's own time, and the six holes (2026-11-29)

The twenty-ninth round left a judge that could fail a model the round never
touched, a time bar that read the box's load, and six outline FAILs. Unit
`snot30`, from `pre261` with round 29 merged. Scripts, logs and traces are
in `bench/results/snot30-2026-11-29`.

**In short: the judge and the time bar are mended and proven. The six
FAILs have five causes, traced to the step that loses each cell. The
largest, a ledge a plate thick under a turned cube, has no rule that closes
it for free: refused over air, the cubes stand on joints past their load
and the build costs up to 13% more; refused on the ground alone, it costs
nothing and closes the figure's bottom row, but no FAIL clears. No app
change is kept.**

#### What was found

- **A model laid alike is not judged.** Given both lays (`--a-laid`,
  `--b-laid`: the bench's output folders), `brickify_judge.py` calls a
  model laid part for part alike "same" and does not ask about it; only
  the models laid otherwise are judged, and with `--aa` each of those is
  also asked against itself, shuffled in, for the share it has to reach.
  `score` with the lays sets aside old verdicts on models laid alike.
  Round 29's two judgings re-scored so: six of the fourteen are "same"
  (the armadillo, the avocado, Bob, the milk truck, Smithsonian-2 and
  Spot), the other eight keep their shares, 0.547 (0.422 to 0.672) of 128,
  and Bob and Spot leave the list under 6 of 16. Spot had drawn 10, 5, 5,
  3 and 6 of 16 on the same pixels.
- **The bench times the build's own CPU.** `brickify_bench.gd` writes
  `cpu_ms`, every thread's CPU from `/proc/self/stat` over the span
  `total_ms` times, so the bar no longer counts the bench's colour and
  outline measures after the build, nor the box's load. Round 29 beside
  round 28, each Godot started first once: the teapot's build 1.01 and
  0.99 while its whole Godot is 1.12 both times (the facet brick's mesh,
  loaded to measure colours), the toy car 0.98 and 0.99. On models laid
  alike in this round's pairs the build's CPU is 0.97 to 1.01 of
  `pre261`'s; the bench's wall time on the same pairs runs 0.89 to 1.16.
- **Each FAIL traced to the step that loses it** (`snot_gaps.gd`'s
  `GAPS_CELLS`, which tells each asked cell's story from the lay to the
  whole build):
  - *The armadillo's foot, the figure's bottom row, Smithsonian-1's belly*:
    a ledge one plate thick under a turned cube's own plates. The core
    lays it in tiles under the shell (`under_shell`), and a tile is held
    only by what is under it. On the ground, or over air, nothing is, so
    `cut_off` takes it out. `pre261`'s capped check skips the ground, and
    over air it calls the ledge held where the model runs on back under
    the core; but the tile under the shell is its own part, not the
    core's plate behind it.
  - *Spot's flank (x 7 to 8, plates 20 to 21, z 44)*: an open plate in a
    sliver the shell lays a stud further out was counted against the cube
    past it, which the shell does not hold, so `_holed_cubes` never saw
    the hole.
  - *Bob's 5 cells (x 37 to 39, plates 20 to 22)*: one hole split across two
    shells, two open plates in one and three in the other, each under
    the fifth of its plates a cube may leave open (`CUBE_HOLES`).
  - *Spot's back (x 11 to 15, plate 89)*: covered in the shell's trial,
    bare at the end; parts covering it go after the trial. Not traced
    further.
  - *The milk truck's mirror (plates 16 to 19, z 33)*: plates beside
    a black `3008` brick, taken out as a cap apart (`caps_apart`).
- **No ledge rule closes the holes for free.** Each arm laid beside
  `pre261` in one heavy job a model, each Godot first once:
  - Refused wherever one column of the cube has a ledge a plate thick
    (`l1`): every model laid anew, the armadillo's build 1.52 times
    `pre261`'s, Spot 1.12, and a 24-cell hole in Smithsonian-2's wing.
  - Refused where no column has more of the model under its ledge (`l2`):
    the figure clears, but the benchy's stern (8 cells) and Smithsonian-2's
    wing root (22) open. A later cut, a plate away or a stud across, turned
    the plates the refused cube kept upright and cut off the rest.
  - The same with the refused cube's plates kept from every later cut
    (`l3`): 5 FAILs against the twenty-fourth round's lay, none new; the
    figure, the benchy and Smithsonian-2 pass. But the armadillo gains a
    7-cell hole and a part left out that `pre261` lacks, Smithsonian-2 a
    joint past its load, and the build costs more in both orders: the
    teapot 1.13 and 1.13, the bunny 1.08 and 1.10, Spot 1.08 and 1.09. Standing
    upright over a ledge a plate thick, the core hangs on it: the teapot
    and the bunny were tied for joints past their load (11 to 22 s each,
    `check.props`), and Spot's one check ran 25 to 40% longer. The turned cubes
    fell by up to a fifth (the figure 128 to 103, the toy car 101 to 85).
  - Refused only over the model's bottom plate (`l5`): it lays only the
    figure, Smithsonian-1 and the bunny anew, at 0.98 to 1.01 of `pre261`'s
    CPU, with no hole `pre261` lacks, and closes the figure's 5-cell bottom
    row (its holes of 4 or more cells go from 5 to 3). All six FAILs stay.
- **Mending Spot's sliver alone opens the armadillo** (`s1`): with the
  open plate counted against the shell's own cube, the armadillo's first
  lay changed, its relay refused none of the column `pre261` refuses (271
  plates in two relays), and the column turned with 17 cells of its side
  bare at x 25. Spot's other hole kept it failing.
- **A thin wing cut off beside a turned side** (refusing the cubes about a
  cut-off piece beside a shell's side, however flat): Smithsonian-2 was
  laid again with no relay. Its wing root was never such a piece, but the
  cascade above.

#### The numbers

| Arm | Outline FAILs (round 24's lay) | Holes `pre261` lacks | Build CPU, worst of both orders | Joints past load |
| --- | --- | --- | --- | --- |
| `l2` `d8acebbe` | 7: the benchy and Smithsonian-2 new | 3 models | Spot 1.09 (one order) | 0 |
| `l3` `ee9e0632` | 5, none new | the armadillo | the teapot 1.13, the bunny 1.10, Spot 1.09 | Smithsonian-2, 1 |
| `l5` `a51871b5` | 6, none new | none | 1.01 | 0 |
| `s1` `377f6236` | 5, none new | the armadillo, 17 cells | the bunny 1.04 (one order) | 0 |

The tools (`2085e106`, `8b4da3bb`): the Python suite 2,452 passed, 0
failed; `tests/test_brickify_judge.py` holds the judge's "same" and A/A.

#### What is left

- **A part that holds a ledge a plate thick under a turned cube.** The
  tile laid there is held by nothing, and the cube cannot stand instead
  without a joint past its load. A plate under the ledge that runs on back
  under the core behind, or a bracket from it, would hold both.
- **Bob's hole across two shells**: the open share is judged a shell at a
  time, not over the face.
- **Spot's parts that go after the trial** and **the truck's mirror**
  (`caps_apart`), as found.
- **Spot's sliver**, once the armadillo's relay no longer hangs on the
  first lay's details.

### The thirty-first round: a ledge held by one part that runs back under the core (2026-11-30)

The thirtieth round found the largest of the six holes: a ledge one plate
thick under a turned cube, laid in tiles that nothing holds, then cut off.
A set designer lays one part there that runs on back under the core, so the
core's own parts above hold it. Unit `snot31`, from `pre261`. Scripts, logs
and pictures are in `bench/results/snot31-2026-11-30`.

**In short: the ledge is laid in 33909, a 2 x 2 plate with its two studs on
one edge: its smooth half under the turned parts, its studs under the core
behind, whose parts over them hold it. 5 outline FAILs against the
twenty-fourth round's lay, none new: the armadillo's foot clears. No model
gains a hole `pre261` lacks, no joint is past its load, and the build costs
no more. The picture judge cannot tell it from `pre261`.**

#### The rule

- **Where.** `Plan._plan_ledges` takes the core's plates under a turned
  side, side by side in runs a plate thick, and asks for a ledge only in a
  run with no plate of the core under any of it: on the ground, or over
  air. Where one plate of the run has the core under it, the tile laid
  across the run stands on it and is held.
- **What.** 33909's studs are read off its mesh for each of its four turns
  (`_ledge_turns`); a turn fits (`_ledge_at`) where its smooth half is under
  the turned side, its studded half under the core with a part of the core
  over at least one stud, all in one colour where it shows, and 33909 is
  made in that colour. The plates it takes leave the core's lay; it goes in
  the list after the rest.
- **Leaving no plate alone.** A ledge that takes two cells of a short plate
  of the core strands the rest. Each turn is tried first where every cell
  of the core beside it stays held (`_held_beside`: by the core under it, a
  part over it, or a run of more than six cells); where none does, the turn
  that fits.
- **Over the model's own plate** the plate under the turned side is a tile,
  as before (`brickify_probe`'s "a ledge under a turned side").

#### What was found

- **Laid wherever the plate under a turned side hangs** (`a1`): the
  armadillo clears, but a ledge on Spot took two cells of a 1 x 3 plate held
  by its side-stud brick and the third came away (a second piece), and
  Smithsonian-2 has three joints past their load (1.35 to 1.55), its build
  1.10 times `pre261`'s.
- **Never where it strands a plate** (`a2`): Spot is one piece again, but
  the rule refused the armadillo's foot outright (two ledges), and its hole
  came back. Counting a slope over the plate as holding it (`a3`) did not
  bring them back.
- **Smithsonian-2's joints were its keel's.** Laid at one plate at a time
  (`snot31d`, a debug tree): its wing's four ledges alone leave no joint
  past its load; the keel's two lay the core anew about them, the stitch
  and the props round it go another way, and three joints in the wing are
  past their load. Each keel ledge stood in a run whose other end has the
  core under it: the tile there was held all along. Asking by the run
  (`a4`) leaves the keel to its tile and the joints go.
- **Both** (`a5`): the turn that strands nothing first, else the one that
  fits.

#### The numbers

`a5` (`26aeea23`) beside `pre261` laid at the same moment:

| Model | 33909s | Bare cells | In a part |
| --- | --- | --- | --- |
| armadillo | 9 | 241 to 221 | 98.65% to 98.75% |
| benchy | 6 | 82 to 70 | 99.59% to 99.65% |
| Bob | 3 | 151 to 153 | 99.48% to 99.47% |
| figure | 7 | 95 to 81 | 99.16% to 99.28% |
| milk truck | 10 | 64 to 44 | 99.86% to 99.90% |
| Smithsonian-1 | 1 | 203 to 201 | 98.92% to 98.93% |
| Smithsonian-2 | 4 | 38 to 30 | 98.86% to 99.10% |
| Spot | 2 | 236 to 234 | 99.38% to 99.38% |
| bunny | 9 | 292 to 273 | 99.46% to 99.49% |
| toy car | 2 | 41 to 37 | 99.79% to 99.81% |
| teapot | 2 | 119 to 115 | 99.51% to 99.53% |

The avocado, the fox and Objaverse have no ledge and are laid part for part
as `pre261` lays them. Every 33909 has an upright part of the core over
both studs (`scripts/ledges.py`). Bob's two newly bare cells and Spot's two
are pieces under four cells.

| Arm | Outline FAILs (round 24's lay) | Holes `pre261` lacks | Joints past load | Build CPU, worst |
| --- | --- | --- | --- | --- |
| `a1` `d84a49fc` | 5 | none | Smithsonian-2, 3 | Smithsonian-2 1.10 |
| `a2` `2cff92a6` | 6 | none | Smithsonian-2, 3 | Smithsonian-2 1.12 |
| `a4` `935dedab` | 6 | none | 0 | 1.02 (one order) |
| `a5` `26aeea23` | 5, none new | none | 0 | 1.00 with its Godot first, 1.03 with `pre261`'s (the fox, laid alike) |

The judge, on the eleven models laid otherwise (16 verdicts each, the
three laid alike left unjudged), prefers `a5` 0.449 (0.358 to 0.540) of 176
times, each model's A/A beside it 0.489 (0.392 to 0.585): inside the A/A,
neither better nor worse. The ledges are under the model, and the pictures
from the corner and the front barely differ; Spot, 11 parts changed
underneath, drew 4 of 16 for `a5`.

#### What is left

- **Bob's hole across two shells**, **Spot's sliver**, **Spot's parts that
  go after the trial** and **the truck's mirror** (`caps_apart`), as the
  thirtieth round found them; the figure's and Smithsonian-1's FAILs.

### The thirty-second round: a stick beside a brick, joined by a plate into it (2026-11-30)

The five outline FAILs the thirty-first round left, each traced to its cause
first, the cheapest general rule of how a part meets the core fixed. Unit
`snot32`, from round 31's `99baa7a0`. Scripts, logs and pictures are in
`bench/results/snot32-2026-11-30`.

**In short: a piece that meets the rest only beside a brick is joined by a
plate reaching into that brick, laid again as three plates. The milk
truck's mirrors, the figure's arms and Smithsonian-1's belly stay on: 3
outline FAILs against the twenty-fourth round's lay, none new. No model
gains a hole round 31 lacks, no joint is past its load, every model is one
piece, and the build costs no more. The picture judge, over the eight
models laid otherwise, is inside its A/A; on the figure it prefers this
round 15 times of 16.**

#### The five, traced

`snot_gaps.gd` now maps the parts round a cell (`GAPS_MAP`: a 7 x 7 x 7
block, each part a letter, upper case where it covers the show face, with
the parts the plan cut off by number), so a hole's cause is read off the
lay.

- **Bob** (x 37 to 39, plates 20 to 22): a stepped face turned in two
  shells, two plates of it open in one and three in the next. Each shell's
  hole is under the four that refuse its cubes (`_holed_cubes`); together
  they are five.
- **The figure's arms** (x 7 and 40, plates 26 to 29): a column a stud
  across, of the arm's colour, meets the body only beside a black 1 x 8
  brick. The stitch joins two plates side by side (`_pair`, one height),
  lays plates again in one colour (`_replate`), and `join_cut_off` lays a
  brick again only in the piece's colour. Nothing joined it, and `cut_off`
  took it out.
- **The milk truck's mirrors** (x 3 and 24, plates 16 to 19): a white
  column a stud across beside a black 1 x 8 brick; the same cause, taken
  out by `caps_apart`. Round 24 had a 1 x 2 plate across into the body,
  where the core was plates.
- **Smithsonian-1**, two holes: a plate and a tile beside a 1 x 1 brick of
  another colour, the figure's cause again; and two tiles at the front of
  the core's top, under a turned shell's plates the shell left open, over
  air. Tiles hold nothing over them, so they were a piece of their own.
- **Spot**, four holes, each a turned shell's own plates left open where
  its rows, two and a half plates tall, end half a plate past the face's
  edge: the top plate over a turned face, the top two plates of a
  two-stud post, a diagonal step, and a post a stud across in front of the
  face.

#### The rule

- **Last of the rejoin's ways** (`Plan._unbrick_across`, after the plate
  across a colour's edge): a plain plate of the piece with, at its height,
  a plain brick of the rest beside it, found in the round's map of plain
  plates and bricks (`_replatable_cells`, the map `_replate` reads). That
  brick, and its mirror, is laid again as three plates of its colour, and
  a plate laid across the piece's plate and the brick's plate at that
  height (`_pair_across`, of one colour or, by the studs that show, of
  two), into those plates only. Kept, as every rejoin way is, only if the
  pieces drop.
- **Why a set designer does it so.** A stick a stud across set against a
  body is tied in by a plate that reaches into the body. A brick there has
  no plate to reach with; three plates do.

#### What was found

- **A hole across two shells** (`b1`): the open plates of the shells kept
  so far joined to the next shell's in `_holed_cubes`. Bob's lay did not
  change, part for part; Smithsonian-2 came out with a new hole of twenty
  cells and a joint past its load. Dropped.
- **The plate across into a brick** (`b2`): the truck, the figure and
  Smithsonian-1's first hole clear; 3 FAILs. Pairing with any part of the
  rest after the brick was laid as plates (`b2`) or only into those plates
  (`b3`) laid the same, but `b3` cost Spot's build 1.06 to 1.07 times
  round 31's: every piece tried mapped every brick of the rest. Read from
  the round's map instead (`b4`), the cost is gone; the benchy is laid
  part for part as round 31 lays it: the brick `b3` took apart there is not
  in that map.

#### The numbers

`b4` (`e09da317`) beside round 31 laid at the same moment:

| Model | Bricks of round 31's gone | Parts | Bare cells | In a part |
| --- | --- | --- | --- | --- |
| armadillo | 1 | 3,796 to 3,798 | 221 to 220 | 98.75% to 98.76% |
| avocado | 11 | 4,424 to 4,445 | 140 to 134 | 99.51% to 99.53% |
| figure | 3 | 2,757 to 2,767 | 81 to 73 | 99.28% to 99.35% |
| fox | 2 | 1,063 to 1,070 | 43 to 37 | 99.11% to 99.23% |
| milk truck | 2 | 4,069 to 4,083 | 44 to 36 | 99.90% to 99.92% |
| Smithsonian-1 | 3 | 6,504 to 6,511 | 201 to 195 | 98.93% to 98.96% |
| Spot | 1 | 5,394 to 5,397 | 234 to 230 | 99.38% to 99.39% |
| bunny | 1 | 6,572 to 6,576 | 273 to 271 | 99.49% to 99.49% |

The benchy, Bob, Objaverse, Smithsonian-2, the toy car and the teapot are
laid part for part as round 31 lays them. The avocado's and the figure's
one newly bare cell each are holes of one.

| Arm | Outline FAILs (round 24's lay) | Holes round 31 lacks | Joints past load | Build CPU, worst |
| --- | --- | --- | --- | --- |
| `b1` `dc69bb92` | 6 | Smithsonian-2, 20 cells | Smithsonian-2, 1 | 1.02 (one order) |
| `b2` `973400e0` | 3, none new | none | 0 | Spot 1.06 |
| `b3` `6f9f4068` | 3, none new | none | 0 | Spot 1.07 |
| `b4` `e09da317` | 3, none new | none | 0 | 1.01 with round 31's Godot first (the benchy, laid alike), 1.00 with its own |

The judge, on the eight models laid otherwise (16 verdicts each, the six
laid alike left unjudged; Objaverse has no pictures this round and is laid
alike), prefers `b4` 0.484 (0.344 to 0.648) of 128 times, each model's A/A
beside it 0.453 (0.336 to 0.570): inside the A/A. The figure, its arms
whole again, drew 15 of 16 for `b4` (A/A 8 of 16); Spot, one brick laid
again as plates, drew 5 of 16 (A/A 4 of 16), and the truck, its mirrors
small beside the cab, 6 of 16 (A/A 6 of 16).

#### What is left

- **Bob's hole across two shells**: the open plates of two shells counted
  together refuse nothing on Bob (`b1`); why is not yet read.
- **Smithsonian-1's tiles under an open shell plate**: the core's top
  under a shell is laid in tiles; where the shell leaves the plate over
  them open and nothing is under them, they hold nothing. A studded plate
  or a tile across into the core beside them would.
- **Spot's four**: a turned row two and a half plates tall leaves the
  last plate of a face three plates tall open; the core cannot take it
  back (the row's half plate is in it).

### The thirty-third round: a tile reaches back, a slope covers to its middle, a hole across two shells (2026-11-30)

The three outline FAILs the thirty-second round left, each traced to its
cause first, the cheapest general rule of how a set designer covers a face
built. Unit `snot33`, from round 32's `53b23c6a`. Scripts, logs and
pictures are in `bench/results/snot33-2026-11-30`.

**In short: a tile under a turned side that hangs over air reaches back to
a plate the core holds; a turned plate counts as covered only where a part
reaches past its middle; and a hole split across two turned shells facing
one way is counted whole. Smithsonian-1's front tiles, Spot's back and its
diagonal step, and Bob's hole close: 1 outline FAIL against the
twenty-fourth round's lay (Spot's last two), none new. No model gains a
hole round 32 lacks, no joint is past its load, every model is one piece,
and the build costs no more. The picture judge, over the ten models laid
otherwise, is inside its A/A.**

#### The three, traced

- **Smithsonian-1** (the core's top under a turned shell): the core lays
  the plates under a shell as tiles. Two at the front of the chest were
  under shell plates the shell left open, over air. A tile holds nothing
  over it and is held only by what is under it, so they were a piece of
  their own, and cut off.
- **Spot's back** (x 11 to 15, plate 89) **and its diagonal step**: a slope
  two plates deep stands on the turned plate and stops short of the outer
  stud's middle. The shell counted the plate covered (`seen_at`), so it
  was neither turned nor taken back; the bench reads it bare.
- **Bob** (x 37 to 39, plates 20 to 22): one hole of five, three plates
  open in one shell and two in the earlier shell facing the same way.
  `_holed_cubes` counts each shell's own, under the four that refuse a
  cube.
- **Spot's sliver** (x 7 and 8, plates 20 and 21) **and post** (x 8, plates
  109 to 112): not reached; see What is left.

#### The rule

- **A tile over air reaches back** (`Shapes.lay`, `_hung_tiles`): after
  the core's top under a shell is tiled, a tile with no cell over a plate
  the core holds is laid again as the shortest straight tile of its colour
  (1 x 2 to 1 x 4) reaching to one, its mirror's twin with it, and the
  rest tiled again round it.
- **A slope covers to its middle** (`lay_shell`): a turned plate is seen
  covered only where a part over it reaches out past the plate's middle,
  read in the shell's own frame.
- **A hole across shells** (`_cube_shells_at`, `_holed_cubes`): each kept
  shell's open plates (`_open_plates`) are kept by facing; the next shell
  facing the same way floods its own open plates through them. A piece
  that takes in another shell's plates counts only the plates with air
  beside them the way the shell faces, and refuses only its own shell's
  cubes.
- **Why a set designer does it so.** A tile is laid where something holds
  it; a face is covered where the part over it reaches; and a hole is one
  hole however many sub-assemblies its edge runs through.

#### What was found

- **Every hung tile laid first** (`c1`): Smithsonian-1 clears, but tiles
  the core already held were broken up; the figure's head lost the back
  row of a 2 x 4 tile, eight cells newly bare. Laying again only the tiles
  held by nothing (`c2`) clears Smithsonian-1 with no new hole.
- **The slope's middle** (`c3`): Spot's back and diagonal step clear; the
  teapot and Smithsonian-1 are laid a little otherwise.
- **All of a cross-shell piece counted** (`c4`): Bob clears. Smithsonian-2's
  wing refused a cube for six plates in two rows along the facing, an
  earlier shell's under a ledge and this one's over it, that no one looking
  at the face sees as one hole; the cube went, then its side and its
  mirror's, a hole of twenty cells, four parts left out and a joint past
  its load. Counting only the plates open on the face (`c5`) keeps the
  wing as round 32 lays it, and Bob's five all count.

#### The numbers

`c5` (`37adfd2f`) beside round 32 laid at the same moment:

| Model | Parts | Bare cells | In a part |
| --- | --- | --- | --- |
| armadillo | 3,798 to 3,797 | 220 to 211 | 98.76% to 98.81% |
| avocado | 4,445 to 4,448 | 134 to 132 | 99.53% to 99.54% |
| benchy | 3,349 to 3,352 | 70 to 68 | 99.65% to 99.66% |
| Bob | 4,293 to 4,293 | 153 to 146 | 99.47% to 99.49% |
| figure | 2,767 to 2,767 | 73 to 73 | 99.35% to 99.35% |
| milk truck | 4,083 to 4,086 | 36 to 38 | 99.92% to 99.92% |
| Smithsonian-1 | 6,511 to 6,523 | 195 to 193 | 98.96% to 98.97% |
| Spot | 5,397 to 5,400 | 230 to 216 | 99.39% to 99.43% |
| bunny | 6,576 to 6,573 | 271 to 265 | 99.49% to 99.50% |
| teapot | 3,622 to 3,610 | 115 to 116 | 99.53% to 99.52% |

The fox, Objaverse, Smithsonian-2 and the toy car are laid part for part
as round 32 lays them. No newly bare piece is more than three cells.

| Arm | Outline FAILs (round 24's lay) | Holes round 32 lacks | Joints past load | Build CPU, worst |
| --- | --- | --- | --- | --- |
| `c1` `0e8ac796` | 2 (Bob, Spot) | the figure, 8 cells | 0 | 1.03 |
| `c2` `56bb4eef` | 2 (Bob, Spot's four) | none | 0 | 1.00 |
| `c3` `4cf8e843` | 2 (Bob, Spot's two) | none | 0 | 1.03 (Smithsonian-2, laid alike) |
| `c4` `92f533a5` | 2 (Smithsonian-2, Spot's two) | Smithsonian-2, 20 cells | Smithsonian-2, 1 | 1.03 |
| `c5` `37adfd2f` | 1 (Spot's two) | none | 0 | 1.02 with round 32's Godot first (the teapot), 1.02 with its own (the figure) |

The judge, on the ten models laid otherwise (16 verdicts each, the four
laid alike left unjudged), prefers round 32 0.481 (0.369 to 0.600) of 160
times, each model's A/A beside it 0.469 (0.350 to 0.588): inside the A/A.
Bob drew 10 of 16 for `c5` (A/A 10 of 16), Spot 7 of 16 (A/A 10 of 16),
Smithsonian-1 8 of 16 (A/A 13 of 16). The milk truck drew 4 of 16 for `c5`
(A/A 8 of 16): see What is left.

#### What is left

- **The milk truck's grille** (`c4` and `c5`): the hole across shells
  refuses a cube at the front, and the grille's middle bar is laid in two
  with a stud between, two cells more bare (none in a piece of four). The
  judge leans to round 32 there. The trace (`diag/x6_milk-truck.log`)
  names three pieces across shells. The one that breaks the bar is at
  plate 28, the bar itself: a row of five one plate tall, two of this
  shell's open plates beside three an earlier shell left open. It refuses
  the cube at x 12 and 13, plates 27 to 31 (the parts round the bar, all
  of the lay's change). The earlier shell's three are not bare in round
  32's lay: something laid after the shell is kept covers them, and
  `_open_kept` does not know it. Skipping a piece whose earlier plates
  are a hole on their own (`c6`, `efe4f8db`, reverted) skips the other
  two pieces, rows of eight at plates 17 and 59 that are bare in every
  lay, and lays the truck part for part as `c5`. The fix is to keep in
  `_open_kept` only what stays open: read what covers those three plates
  (a trace, about 15 minutes), drop them when it is laid, then prove it on
  the fourteen in both orders with pictures and the judge (about 1.5
  hours with the queue free). The thirty-fourth round does so.
- **Spot's sliver** (x 7 and 8, plates 20 and 21): a turned row's last
  plate beside the leg. Round 30's rule for it opened the armadillo.
- **Spot's post** (x 8, plates 109 to 112): a post a stud across in front
  of the face, four plates of one stud, each shell's plate alone.

### The thirty-fourth round: an open plate a ledge will hold is not open (2026-11-30)

The milk truck's grille, which round 33's hole across shells broke, traced
to what covers the plates first. Unit `snot34`, from round 33's
`0726f250`. Scripts, logs and pictures are in
`bench/results/snot34-2026-11-30`.

**In short: a plate a turned shell gives back over air, under a plate it
keeps, is laid by the core in a ledge (round 30) where one fits, so it is
not open. The shells now ask, as the lay will, which of those a ledge
holds, plan each run of them whole, and keep those ledges for the lay.
The truck is laid as round 32 lays it, its grille bar whole, and round
33's gains stay: 1 outline FAIL against the twenty-fourth round's lay
(Spot's two), none new. No model gains a piece of four bare cells round
32 lacks, no joint is past its load, every model is one piece. The judge
over the twelve models laid otherwise is inside its A/A.**

#### What covers the three

A trace on round 33's code (`diag/t1_milk-truck.log`): the three plates
an earlier shell left open at plate 28 (x 9 to 11) are given back over
air under a plate that shell keeps (round 29's `_unheld_back`), so they
were counted open, and `_open_kept` kept them. The lay laid ledges
(`33909`) under them. The next shell facing the same way gave back x 12
and 13 the same way. Five in a row, counted open across the two shells,
refused the cube round the bar. The ledge planner lays a run two at a
time, so it lays four of the five; and x 11 can take a ledge only once
the next shell gives back x 12 beside it.

#### The rule

- **What a ledge will hold is not open** (`_ledged`): each trial asks,
  of its own given-back plates over air and the open plates kept from
  earlier shells facing the same way, which a ledge holds once this
  shell's plates are given back, each run of them planned whole as
  `_plan_ledges` plans it. Those are not open (`_open_plates`,
  `_holed_cubes`), and leave `_open_kept` when the shell is kept.
- **The ledges a kept shell counts on are kept for it**
  (`_keep_ledges`): their plates are taken till the lay, which lays them
  first (`_plan_ledges`) and frees their plates; one that no longer fits
  leaves them to the lay's own plan.
- **Why a set designer does it so.** A face is judged by what will be
  there when the model is built, not by what one sub-assembly leaves on
  its own; and a part one sub-assembly counts on is not given to the
  next.

#### What was found

- **Each plate asked alone** (`d1`, dropped before its runs finished): a
  run of five counted all five held where the lay lays four, and x 11,
  held only once x 12 is given back, was asked too early.
- **Each run planned whole** (`d2`, `d4f55f22`): the truck is laid as
  round 32 lays it, part for part. Smithsonian-1 gained a bare piece of
  four at its back (x 16 to 19, plate 26): a shell facing back was kept
  counting a run of six held, and the front's side studs, laid after it,
  took the core behind four of them. One ledge fitted.
- **The ledges kept** (`d3`, `6bda4180`): Smithsonian-1's back is laid
  whole, and no model gains a piece of four.

#### The numbers

`d3` beside round 32 laid at the same moment (pre261):

| Model | Parts | Bare cells | In a part |
| --- | --- | --- | --- |
| armadillo | 3,798 to 3,806 | 220 to 211 | 98.76% to 98.80% |
| avocado | 4,445 to 4,448 | 134 to 132 | 99.53% to 99.54% |
| benchy | 3,349 to 3,354 | 70 to 68 | 99.65% to 99.66% |
| Bob | 4,293 to 4,293 | 153 to 146 | 99.47% to 99.49% |
| figure | 2,767 to 2,767 | 73 to 73 | 99.35% to 99.35% |
| milk truck | 4,083 to 4,083 | 36 to 36 | 99.92% to 99.92% |
| Smithsonian-1 | 6,511 to 6,529 | 195 to 193 | 98.96% to 98.97% |
| Smithsonian-2 | 675 to 684 | 30 to 28 | 99.10% to 99.16% |
| Spot | 5,397 to 5,400 | 230 to 216 | 99.39% to 99.43% |
| bunny | 6,576 to 6,573 | 271 to 265 | 99.49% to 99.50% |
| toy car | 3,290 to 3,304 | 37 to 39 | 99.81% to 99.80% |
| teapot | 3,622 to 3,622 | 115 to 116 | 99.53% to 99.52% |

The fox and Objaverse are laid part for part as round 32 lays them. The
truck differs only in two mirrored pairs of turned plates laid in the
other order over the same cells. No newly bare piece is more than three
cells, in either order of the two Godots, and each lays alike in both.

| Arm | Outline FAILs (round 24's lay) | Holes round 32 lacks | Joints past load | Build CPU, worst |
| --- | --- | --- | --- | --- |
| `d2` `d4f55f22` | 1 (Spot's two) | Smithsonian-1, 4 cells | 0 | not timed |
| `d3` `6bda4180` | 1 (Spot's two) | none | 0 | 1.04 with round 32's Godot first (the truck, four turned plates in another order), 1.04 with its own (the figure, three parts otherwise); medians 1.02 and 1.00 |

The judge, on the twelve models laid otherwise (16 verdicts each),
prefers round 32 0.521 (0.427 to 0.620) of 192 times, each model's A/A
beside it 0.484 (0.391 to 0.594): inside the A/A. The milk truck drew 9
of 16 for `d3` (A/A 11 of 16); benchy leaned to round 32, 3 of 16 (A/A
7 of 16), as it did in round 33 (5 of 16), its hull laid a little
otherwise with no plate newly bare; the bunny 6 of 16 (A/A 11 of 16).

#### What is left

- **The truck's hood line** (plate 28, x 13 and 18): two plates the lay
  leaves bare in round 32 too, the last of runs a two-wide ledge cannot
  end on. Not reached.
- **Spot's sliver and post**, as round 33 left them.

### The thirty-fifth round: round 34's lay at round 32's cost (2026-11-30)

Rounds 33 and 34 were held on their cost: the milk truck's build took
1.05 to 1.06 times round 32's CPU and the bunny 1.02 to 1.05, past the
1.03 a round may add. Unit `snot35`, from round 34's `6c3c729b` merged
up to pre261. Scripts and logs are in `bench/results/snot35-2026-11-30`.

**In short: the lay is not to change, only what it costs. Four things
rounds 33 and 34 added were work that decides nothing, and they are
gone; each leaves every answer as it was, so every model's lay is to
be byte for byte round 34's.**

#### Where the time went

Round 34's own runs, read by phase: the truck is laid part for part as
round 32 lays it but for two mirrored pairs of plates, so its extra
time is the code's, not the lay's. Its core's lay took 0.5 to 1.5 s more
(the clocks are wall time at a load of 60 to 100, so no finer); the
stitch's rejoin tried two joints where round 32 tried none (0.2 to
0.3 s). The bunny's extra is mostly its lay's: the stitch's rejoin tried
15 joints where round 32 tried 4 (1.3 to 1.7 s), which only another lay
changes.

What each trial of a turned cube's shell does that round 32 did not:

- `_ledged` asks, every trial, the open plates kept from every shell
  kept before facing the same way. Only those given back can be asked
  (a kept shell's own plates stay shelled till the cubes are laid), yet
  each was listed and looked at, every trial.
- Each plate it asks is searched for a ledge (`_ledge_search`) twice
  over: every placement that leaves no plate alone, then every placement
  at all. A plate no ledge fits, as each one still open is, cost 24 tries
  every trial.
- `_holed_cubes` copied all the facing's kept open plates, every trial
  a ledge held one, to leave those out of its flood.
- The core's lay (`_plan_ledges`) started a run's search at the plate
  under every plate a shell keeps, most of them shelled themselves.

A profile counting the calls and the CPU of each of these, beside round
32's at the same moment (`scripts/prof_arm.patch`, `prof_base.patch`,
`prof.sh`; read with `profcmp.py`), was queued at 15:12Z and still waited
on the box, at a load of 60 to 100, when the unit's bound came: see
Proof. The four changes above are taken from reading the code against
round 34's clocks, not from it.

#### What changed

- **Each placement tried once** (`_ledge_search`): nothing a placement
  reads changes between the two asks, so one pass keeps the first that
  leaves no plate alone and, failing that, the first that fits at all,
  which is what the second pass returned. Whether a ledge leaves a plate
  alone is its own function (`_leaves_alone`). And none is tried where
  the plate asked, under the smooth half of every one, is no such plate.
- **Only the plates given back are asked** (`_open_back`): of the kept
  open plates, those not shelled when kept, in the same order, so the
  runs are planned in the same order as before.
- **The kept plates a ledge holds are read as not there**, not copied
  out (`_holed_cubes`); and the flood's 26 steps are one table (`AROUND`).
- **A run is searched for only from a plate under a turned side**
  (`_plan_ledges`); from any other, `_ledge_run` found none.

#### The numbers

Lays against round 34's (`6bda4180`, md5 of each model's `smooth.ldr`),
build CPU against pre261 at the same moment in both orders, the
Brickify probes and the Python suite: see Proof.

### The thirty-sixth round: the steep sides that still stand upright (2026-12-01)

Where, on round 35's fourteen at 48 studs, do steep faces still stand
upright, and why? Unit `snot36`, from pre261 (`aa8a52f7`, whose lays are
round 34's, md5 for md5). Scripts and logs are in
`bench/results/snot36-2026-12-01`.

#### Why each steep face stands where it does

Each steep face the bench's fourteen views see is given the reason its
part stands as it does, read from the lay's own record of each cube it
asked (`cubes_why`) and the mesh (`scripts/study36.py`, round 13's study
with the reasons rounds 15 to 35 added; `scripts/refusals36.py`). The
mean of the fourteen models:

| Why | Share of steep faces | Over 5% on |
| --- | --- | --- |
| Turned | 40.6% (42.2% pooled) | 13 |
| A band between phases: the cube there overlaps a shell (shelled) | 10.1% | 13 |
| Too thin for a shell: its faces cancel in every cube | 9.1% | 9 |
| Laid again whole, upright (the Objaverse scene only, 96%) | 6.9% | 1 |
| In a turned cube, nearest an upright part (a shell's end or seam) | 6.8% | 11 |
| Leans too far: no cube faces out (60 to 65 degrees, rims) | 4.5% | 4 |
| Two colours in a row of one stud (colour) | 4.3% | 4 |
| A hole in the shell's face, or too little covered (uncovered) | 4.1% | 5 |
| The model past the cube (beyond, moved) | 3.7% | 3 |
| Too little core behind (backed, cut) | 2.5% | 2 |
| Under or over a cap of the core (capped) | 2.1% | 2 |
| Too little surface in a cube, or too few plates | 2.1% | 0 |
| A plate or two from an earlier shell up the column (seam) | 1.6% | 1 |
| Beside a piece cut off, or about a joint past its load | 0.9% | 0 |
| No anchor for side studs | 0.4% | 0 |

The band, the largest, split by where the turned cube is in the face's
own column (`scripts/bandwhy36.py`, the thirteen without the Objaverse
scene): over a turned cube 3.5%, under one 3.5%, no turned cube within a
cube 2.7%, between two 1.2%. Over and under alike, the cube at the
turned cube's own phase that holds the face was mostly never asked,
being too level as a whole (1.6% over, 1.8% under): a side steep for
twelve plates fills two cubes of five and leaves two plates in the cube
with the top it turns into.

#### What was tried

- **Round 16's fringe** (`bd3701df`): the cube over a turned cube in
  the same cut faces out with it where its lowest two plates do, and the
  cube beside one along its side where its stud next to it does, each
  turned only on a core three studs deep. Held then for the colours a
  fringe laid across a change of colour; every cube with two colours in
  a row of one stud now stays studs up (round 17's rule), a fringe as
  well. Not the cube under: round 16's figure hung its head on single
  studs past their load. Beside pre261 laid at the same moment (pre261's
  Godot first), on the five laid before it was stopped:

  | Model | Turned share | In a part | Joints past load | Build CPU |
  | --- | --- | --- | --- | --- |
  | armadillo | 49.95% to 51.44% | 98.80% to 98.82% | 0 | 0.97 |
  | figure | 27.07% to 27.35% | 99.35% to 99.31% | 0 | 1.10 |
  | Smithsonian-1 | 29.43% to 26.98% | 98.97% to 98.73% | 0 | 1.07 |
  | Spot | 56.32% to 58.62% | 99.43% to 99.38% | 0 | 1.05 |
  | teapot | 48.21% to 49.37% | 99.52% to 99.47% | 0 | 1.02 |

  Four of the five lay fewer of their cells in a part than pre261, and
  Smithsonian-1 was laid again in part upright (one relay, none in
  pre261's), losing 2.5 points of its turned share. Not kept.
- **A fringe's shell leaves no hole** (`c0f7fdfc`): a turned cube may
  leave a fifth of its plates neither covered nor given back to the
  core (`CUBE_HOLES`); a fringe, the top of a side leaning in above its
  steep plates, now none. On the fourteen, beside pre261 in both orders
  (the same lays each way), it turns 0.73 points more on the mean (40.56%
  to 41.28%), and eleven of the fourteen turn more. But Smithsonian-1
  still loses 2.51 points and milk-truck 1.30, Smithsonian-2 has one
  joint past its load (pre261 none), and six of the fourteen lay fewer
  of their cells in a part. The blind judge, on the 104 renders that
  differ, takes it at 0.500 (0.365 to 0.644), under the models' own A/A
  of 0.587 (0.471 to 0.702). Build CPU: median 1.015, worst 1.196 (bob).
  The Brickify probes pass, but cutshapes fails once (one pixel past the
  box's outline). Not kept.

#### What is left

- **The band under a turned cube** (3.5%): the cube under, turned, hangs
  what stands on it on less core (round 16's figure). A rule for it
  would turn it only where the turned cube over it is itself carried.
- **Too thin** (9.1%, the benchy 29.5%, the figure 20.0%): walls a stud
  or two thick whose faces cancel in a cube of two studs.
- **The seam** (6.8%): the upright parts at a shell's ends.

### The thirty-seventh round: the thin walls, and why the lay's cubes cannot turn them (2026-12-01)

Round 36's second cause: a steep face whose two sides cancel in every
cube, 9.1% of the fourteen's steep faces at 48 studs (3DBenchy 29.5%,
the figure 20.0%). What are those walls, and can a cut at the lay's
cubes lay them on their side, faces out, held by brackets or a turned
core, as a builder lays one? Unit `snot37`, from pre261 (`1e835811`,
whose lays are round 34's, as round 36's base). Scripts and logs are in
`bench/results/snot37-2026-12-01` (`FINDINGS.txt`).

**In short: NO-GO, a record only, no code. A quarter of the thin faces
are on sheets thinner than the lay's cell, nearly a third on walls one
cell thick, where nothing behind the face can hold a turned part without
standing it past the model, and a fifth on walls three cells or more
that cancel across a corner. The quarter on walls two cells thick
(2.4 points) is what a cut can reach, and only one face of each: the
cut a stud across (round 13) turns one face on the other cell, whose
own face is then the seam's. So a rule at the cubes reaches 1.2 points
at most over the fourteen, 4.6 on 3DBenchy. None was laid. The seam
(6.8%) is split below for the next round.**

#### What the thin walls are

`scripts/walls37.py` follows each thin face of round 36's study
(`study/base`) into the model (a ray straight in), groups the faces into
walls (their stud x plate x stud cells, joined at faces, edges and
corners), and counts the lay's cells behind each face: from the cell
half a stud in, where the cubes bin it (`CUBE_IN`), on in along the
nearer of x and z, while the cell's middle is inside the model, as
`Brickify.voxelise` fills them. `scripts/wallsum37.py` sums them as
shares of each model's steep faces (`wallsum_base.txt`):

| A thin face, by the wall behind it | Mean of the fourteen | 3DBenchy | Figure | Fox | Milk truck | Toy car |
| --- | --- | --- | --- | --- | --- | --- |
| **Too thin** (all) | **9.1%** | 29.5% | 20.0% | 13.4% | 12.1% | 16.4% |
| Thinner than a cell: its own cell is empty (a sheet) | 2.1% | 1.3% | 5.0% | 2.7% | 1.6% | 11.8% |
| One cell thick | 2.8% | 13.4% | 6.4% | 5.2% | 3.0% | 3.6% |
| Two cells thick | 2.4% | 9.2% | 4.7% | 5.5% | 5.6% | 0.3% |
| Three or more (oblique walls, a cube across a corner) | 1.8% | 5.6% | 3.9% | 0.0% | 1.9% | 0.7% |
| Square to x or z (within 15 degrees) | 5.5% | 21.3% | 8.5% | 4.4% | 11.5% | 13.5% |
| In a wall 20 plates tall or more | 4.0% | 18.1% | 14.7% | 4.9% | 8.7% | 6.0% |

- **Both faces are steep**: the face the ray meets on the other side is
  steep for 85% to 95% of the thin faces on the five above, and faces
  back (within 25 degrees) for 79% to 87%, but the fox's 40%: its legs
  taper.
- **Thickness**, by the ray: 3DBenchy's median 1.60 studs (67% at 1.5 to
  2), the figure's 1.83, the fox's 1.34 (59% at 1 to 1.5), the milk
  truck's 2.04 (26% under half a stud), the toy car's 0.50 (45% under
  half a stud: its body's panels are 0.07 studs thick, sheets the lay
  fills only where they cross a cell's middle).
- **Where**: 3DBenchy's cabin walls (17% of its thin faces, 32 plates
  tall, 1.84 studs), the hull's sides round the aft deck (16%), the
  chimney (13%, 1.17 studs, round), and the bow's rim (12%, 38 degrees
  off the lattice). The figure's arms (20% each, 1.9 studs, 26 degrees off) and
  its body. The fox's four legs (89%, 1.3 to 1.4 studs, 18 to 30
  degrees off) and its ears. The milk truck's lower sides (53%, two
  studs thick, square).
- **How near the model they stand already**: on the faces square to
  the lattice, stacked parts are a flat face. 3DBenchy's square thin
  faces have a normal error of 20.4 degrees against 31.2 on its turned
  faces; the figure's 27.9 against 22.8, the milk truck's 25.7 against
  6.1. The oblique ones are 36 to 63 degrees on every model.

#### Why a cut at the lay's cubes cannot hold them

- **A sheet** has no cell to lay.
- **A wall one cell thick has nothing behind it.** A turned shell is
  held by side studs in the core behind it (`_anchored`: the cell a stud
  behind its face, a brick three plates tall every second row). In a
  wall one cell thick that cell is the wall's other face. Every holder
  that fits inside the wall's own cell stands the turned face past it,
  by the catalogue's own bounds (LDU; a stud is 20, a plate 8):
  - 87087, a brick with a stud on one side, is the cell with its stud 4
    past it: a tile on that stud stands a plate past the cell.
  - 47905, studded on two opposite sides, takes both faces at 36 LDU,
    1.8 studs, in a wall the lay has as one. Round 15 laid walls round
    it: a fox's leg stood 14.2 LDU out at the 95th percentile against
    9.6 for pre261's parts there, and kept only where as near as studs
    up, a slot a stud tall showed through the legs. Held on its look.
  - A bracket's upright stands outside its base: in 36840's LDraw file
    the base is the cell (z -10 to 10), the upright half a plate thick
    past its edge (to -14) and its stud 4 further. Its base in the
    wall's cell, a part on its side on that stud faces out 12 past the
    cell, and the base is a plate across the wall, upright on its other
    face, on every course a bracket holds.
- **A wall two cells thick turns one face, not both.** Its faces fall in
  cells side by side, so the first cut holds both in one cube (they
  cancel) and the cut a stud across parts them: one face turns, the
  other cell its core, an 87087's plain side the other face. That other
  face is in a cube the bench marks turned, with an upright part
  nearest it: the seam's "across" below. Turning both would need each
  cell as the other's core. The thin faces on two-cell walls are those
  whose cube across was refused, and the bench cannot say why: a
  shifted cut's refusals are only counted (`_why_here` keeps the first
  cut's). About half of them, 1.2 points, is the most a rule there can
  turn.
- **A wall three cells or more** cancels where a cube holds it across a
  corner or along a diagonal; its faces are mostly oblique (Smithsonian-1
  6.4 of its 8.0 points).

#### What they look like

pre261's 3DBenchy at 48 studs (`snot36`'s `views/base_f2`) shows its
cabin's walls, the chimney and the hull's rim stacked: flat where they
are square to the lattice, stepped a stud a course round the chimney
and the bow. The figure's arms and the fox's legs step at their slant.
Round 15 turned such walls round 47905 (its pictures above): 3DBenchy's
cabin met the stacked parts round it in half-plate steps, its chimney's
round bricks became plates on their sides 13 degrees further off, and
the fox's back legs came out narrower with a slot through them. Where a
thin wall is square to the lattice, stacked is already its flat face;
where it is round, the round bricks stacked there were nearer it than
plates on their sides.

#### The seam, split

`scripts/seamsplit37.py` reads round 36's study (its per-cube bits, no
mesh): a seam face is in a cube of the first cut that was asked and kept
("own cube"), or only in one the bench marks turned because a cube cut a
stud across lies in it ("across": the other face of a two-cell wall,
above). `seamsplit_base.txt`:

| The seam (a face in a turned cube, its nearest part upright) | Mean of the fourteen | 3DBenchy | Toy car | Milk truck | Smithsonian-1 | Bob |
| --- | --- | --- | --- | --- | --- | --- |
| In the cube's own cut (own cube) | 5.6% | 5.2% | 9.5% | 2.3% | 7.3% | 8.2% |
| The other face of a two-cell wall (across) | 1.2% | 6.1% | 3.2% | 3.7% | 0.9% | 0.0% |

The across part is the two-cell wall's, and stays: its cell is the
turned face's core. Round 14 split the own-cube part on its lays: past
the cube (a neighbour's part nearer, the shell's end along or over it)
3.4%, inside the cube (plates and tiles a stud wide in its lowest three
plates) 2.1%. Round 14's paired rows and round 16's fringe each took
some; round 36's fringe beside and over did not hold.

#### What is left

- **The two-cell walls' refusals** (2.4 points, 1.2 reachable; 3DBenchy
  9.2, the fox 5.5, the milk truck 5.6): record a shifted cut's
  refusals by place for the bench, then take the largest.
- **The one-cell walls and the sheets** (4.9 points): a builder's way
  needs a core off the stud lattice (a jumper under a brick studded both
  sides) or a course of brackets whose base shows on both faces. Neither
  is a cut of the lay's cubes; it would be its own sub-assembly, laid
  where a wall is one cell thick for most of its height and judged whole.
- **The seam in its own cube** (5.6%, over 5% on ten models).

### The fortieth and forty-first rounds: a shell set in lays nothing else otherwise (2026-12-02)

Round 39's set-in shells, weighed against the same shell standing out
(`_deep_or_standing`, round 40, `0e143a03`), kept the milk truck's
windscreen edge clean and took the flush share at shells' ends from 23.7%
to 26.1%, but failed three bars: the Bell X-1 lost the pod at its right
wing tip (coverage 0.9871 against 0.9916) and put one joint of its left
wing past its load (3666 on 3031, two studs, 1.04), and 3DBenchy's build
was 1.17 times pre261's both ways round. Units `snot40` and `snot41`;
scripts and logs in `bench/results/snot41-2026-12-02` (`FINDINGS.txt`).

**In short: CODE DONE (`bfa56a33`), its runs queued behind a release
train. The cause was not the trial but the core: a stud a set-in shell
takes re-laid whole layers of the core out to their ends.**

#### Why the pod went (a lay of our own, `diag/`)

`scripts/diag.gd` lays a model as the bench does and keeps the parts
before the check's mend and after it. Round 40 on the X-1 set its
fuselage's right side in on plates 5 to 9 (68 plates), and nothing else
differs from pre261's shells; yet before the mend the parts differ on
every plate from 2 to 11, out to both wing tips. At the right tip pre261
ties the pod (four 1 x 1 plates, black and dark grey, plates 8 to 11) to
the wing through light grey plates beside it; round 40's lay had none of
those, the pod stood alone, and the mend took it out ("nothing could hold
it up"). On 3DBenchy the shells set in at plates 11 to 15 and 73 to 75
left a 1 x 1 at the far side of the hull, plate 15, laid where pre261
laid a 1 x 3 across it: held by nothing, taken out, and the check run a
second time, +4.3 s of a 5.5 s check (`diag/r40/benchy.json`). The
trials cost 43 to 138 ms a build; the second check was the whole 1.17.

The core lays each layer's plates (`_tile`) those with the fewest free
beside them first, and among as many in the order Godot's sort leaves,
which is not stable: it turns on every plate of the layer. Take a stud
anywhere and every tie in the layer falls otherwise, and with it every
part. The bricks' courses are ranked by place as well (`_bonded`) and
move only about the stud. So the trial judged the shell's face on a model that was not the
one kept.

#### The rule (`_set_in_carved`, `src/ai/shapes.gd`)

The core is laid as though the plates the shells set in have taken were
still its own (the lay with those shells standing out), and then each
part on one of them, or on the plate right under one (a tile now, under
a shell), is taken out and the rest of its plates laid again as the core
lays them. The model is the one laid with the shell standing out but for
the parts about the plates it takes. A first try, `1642fcb0`, kept a
shell standing out where its layers ran on to a thin reach past it (a
wing): it guarded one shape of the symptom and missed 3DBenchy's, whose
loose plate lay behind the shell; it was taken back.

#### What is left

- **The bars**, queued (`all.sh`): the fourteen paired with pre261 both
  ways (`quick/a1`, `quick/a1r`), `setback39.py`, the bars and CPU, the
  renders diffed and the judge on those that differ, the eight Brickify
  probes, cutshapes on pre261 (`probes-base`), the Python suite.
- The plates' order itself: ranked by place as the bricks are, every
  layer would be laid alike whatever is taken anywhere. That re-lays all
  fourteen against pre261, a round of its own.

### The forty-second round: one order for a layer's plates (2026-12-03)

Rounds 40 and 41 blamed a set-in shell's far re-lay on the order the
core lays a layer's plates in: the fewest free beside first, and among
as many, in whatever order Godot's sort left them. Round 42 makes that
order total, by place, and does the same for every other sort in the lay
whose ties pick parts. Then it tests the claim directly: take one stud
out and count what else moves. Unit `snot42`, from pre261 (`f365d367`),
code `cf81bca5`. Scripts and logs are in
`bench/results/snot42-2026-12-03` (`FINDINGS.txt`).

**In short: NO-GO, a record only. The order was not the cause. Take a
stud out of a plate layer and the lay moves as many parts off that
stud's three plates as pre261 does: 60 against 62, on the eleven models
where both took the same stud. Take one out of a course of bricks and
it moves 58 against 79 over the fourteen. Most of the far re-lay is the
lay itself: a run along a row starts a stud later, and so does the next,
to the row's end; the courses round it change too. And a new order is a
new draw. It re-lays all fourteen, and on the X-1 it loses the pod at
the right wing tip, as round 40 did, with a joint past its load and no
shell set in. Objaverse has seven joints past load, and 3DBenchy's build
costs 1.21 times pre261's.**

#### The order (`src/ai/shapes.gd`)

Four sorts now break every tie:

- **`_tile`**, a layer's plates: the fewest free beside first, then by
  place, along x on even plates and along z on odd ones, as `_ordered`
  and `_bonded` walk them.
- **`_cube_shell`**: the outermost first, then by plate, x and z.
  `_runs_on` reads what the cubes kept before have taken, so the order
  of ties picked which cubes turned.
- **`round_runs`**: by the plate a run starts on, then its corner, its
  depth and its colour.
- **`pieces()`**: the largest first, then by its first part.

These were already total: `_bonded` (its rank is its free count times
the layer's size, plus its place), `_ordered`, the cells of `_fit` and
`_fit_near`, `_wedged`'s tries, `_across`'s reaches (an index breaks
ties), `_side_planned`'s phases, every plain `.sort()` on numbers,
strings and vectors, and the three in `patterns.gd`. `_fit_near`'s found
list and `_face_on_shell`'s tries break ties within one cell, not across
the layer. `_chassis`, `_solid` and `_points` lay designs, not models.
`_colour_budget` runs only with `SNOT20_BUDGET=1`. The sorts in
`brickify.gd` and `brickify_stock.gd` come after the lay.

#### A stud taken out (`scripts/diag42.gd`)

`diag42.gd` lays each model at 48 studs as the bench does, up to the
first mend, twice: once as it is, and once with one stud's cell left out,
as a piece left out is. The stud is the deepest in its plate across the
seven plates round it, so far from any thin reach. (Where a lay is its
own mirror the twin would go too; none was.) The deepest studs fell in
courses of bricks on 13 of the 14, where `_bonded`'s order was already
total. So a second set (`DIAG_PLATE=1`, `diagp/`) takes the deepest stud
that a plate holds, in a layer `_tile` lays. `diag42.py` counts the parts
that differ, before the mend:

| Parts that differ | Brick course, 14: mine | pre261 | Plate layer, same stud, 11: mine | pre261 |
| --- | --- | --- | --- | --- |
| **On none of the stud's own plate and the plates over and under it** | **58** | **79** | **60** | **62** |
| Anywhere but over the stud's own column | 333 | 398 | 293 | 317 |
| More than 2 studs off, or off those three plates | 210 | 275 | 188 | 211 |
| More than 8 studs off, or 4 plates or more | 34 | 96 | 36 | 56 |

The first row, by model, mine against pre261. In a brick course: the X-1
0 against 14, the fox 8 against 13, Bob 3 against 7, the toy car 1
against 5, Smithsonian-1 11 against 5. The figure is 24 both ways, and
the other eight are equal too. In a plate layer: the fox 4 against 5 and
Objaverse 0 against 1 (4 parts against 21 beside the stud, the farthest
0 studs against 16); the other nine are equal (3DBenchy 9, the truck 8,
Smithsonian-1 29). On the toy car, the figure and the teapot, the two
lays picked different studs, so those three are left out of the plate
columns.

What moves far:

- **Along a row.** A course lays each stud under the first part that
  covers it. A stud gone makes a run one stud shorter, so the next starts
  a stud later, and so on to the row's end. The fox's course at plate 33
  changes 17 studs out; the truck's at plate 15, 11 studs out.
- **Across courses.** The truck's course under that one (plates 12 to
  14) is laid otherwise too, 8 studs out. A plate stud on Smithsonian-1
  at plate 43 moves parts on plates 45 to 50. This round did not trace
  what carries the change from course to course.

On the X-1 the order does help. A stud out of a course moves 6 parts
against 55, none off its plates against 14, none past 5 studs against
19. That is round 40's model.

#### The bars

Every model is laid otherwise.

| Bar | Round 42 |
| --- | --- |
| No joint past its load | **fails**: the X-1 1 (a 1 x 6 hung from a 2 x 4 tile, one stud, 1.07), Objaverse 7 (one stud each, up to 3.07); pre261 has none |
| Coverage no lower than pre261's | **fails**: the X-1 0.9886 against 0.9916, its right wing tip's pod gone. 3DBenchy, the truck, Objaverse, the toy car and the teapot are lower by 0.0001 to 0.0003 |
| Turned share no lower, beyond noise (none: both orders lay part for part alike) | **fails**: 3DBenchy -0.56 points (343 cubes against 345), Bob -0.43, Smithsonian-1 -0.13, the figure -0.03. The teapot +0.50, Spot and the bunny +0.22. The mean over 14 is unchanged |
| Build CPU under 1.15 times pre261's | **fails**: 3DBenchy 1.21 and 1.22, the toy car 1.14 and 1.15; the median of 28 is 0.997. 3DBenchy's lay needs the mend for 2 parts where pre261's needs none, and the toy car 6 against 2 |
| The picture judge (round 21's, 8 draws; 12 models whose renders differ) | prefers pre261 0.542 (0.354 to 0.708) of 96, with an A/A of 0.521 (0.396 to 0.646): inside it. Two models fall outside it toward pre261: the X-1 8 of 8 (A/A 4, the pod) and the bunny 6 of 8 (A/A 2). Two lean to round 42: the toy car 0 of 8 for pre261 (A/A 3; its rear's cubes turned clean) and the fox 1 of 8 (A/A 4) |
| The seven Brickify probes | 269 checks, 0 FAIL. `cutshapes_probe` fails one check, the same as on pre261 |

#### Should round 40's set-in shells be tried again on this order?

No.

1. **The order does not keep a stud's change local.** That holds on most
   models. A set-in shell would still re-lay rows to their ends, and the
   courses round them. On the X-1 alone it would re-lay less.
2. **The X-1's pod is held only by a lucky draw.** pre261's draw happens
   to hold it. Round 40's lost it, and so does this order's, with no
   shell set in. Any re-lay is a new draw on fourteen models, and the
   bars let none of them lose.

Try the shells again once a lay ties a thin reach by rule, not by draw,
and a stud taken out moves almost nothing.

#### What is left

- **Tie by rule, not by draw.** Before the mend takes out a piece that
  nothing holds (the X-1's pod), or leaves a joint past its load, lay
  again the plates over and under it so that one reaches into the body.
  Or, among the parts `_tile` could lay over a hemmed-in stud, take one
  that crosses a joint of the layer under it. Then any re-lay keeps the
  pod, and the mend's extra passes (3DBenchy's time) go with it.
- **Then lay runs from fixed points by place.** Put a joint every so
  many studs, its phase set by the course, so a stud gone changes only
  its own run. Find what carries a change from course to course. Then
  try the shells again.

### The forty-third round: a thin reach tied by rule (2026-12-03)

Round 42 found the X-1's right wing-tip pod held by the draw of its
plates alone. Round 43 ties such a reach by rule. Unit `snot43`, from
pre261 (`74d27fd3`), code `bfe6a695`. Scripts and logs are in
`bench/results/snot43-2026-12-03` (`FINDINGS.txt`).

**In short: the rule keeps the X-1's pod in the lay, on pre261's draw
and on round 42's, and the X-1's mend checks once instead of twice. Its
first order, the tie before every cut, passed every bar but one: it kept
bits of core beside turned sides that the cut takes, and the avocado and
the figure lost 0.01 and 0.02 points of turned share. The order that
ships cuts those first, ties, then takes the caps. It passes every
bar: only Objaverse and the X-1 lay otherwise, and the judge leans to
both.**

#### Every thin reach on the fourteen (`scripts/diag43.gd`)

`diag43.gd` lays each model at 48 studs as the bench does, runs the
mend once, and writes what stood at the mend's first check.
`thin43.py` prints it. On pre261 the lay leaves seven pieces apart, on
five models:

| Model | Piece | pre261 holds it by |
| --- | --- | --- |
| The X-1 | the right wing tip's pod: four 1 x 1 plates of two colours | the mend's 1 x 2 added under it, a second check |
| The X-1 | the left wing tip, four parts | the same, the same check |
| The fox | both ears, four parts each | nothing: the mend takes them out, 8 parts |
| Objaverse | a sheet a stud deep, 122 parts, and a strip of 5 beside it | nothing: taken out, 127 parts |
| Objaverse | 9 parts and 4 parts | the mend ties them |
| Bob, the bunny | a lone 1 x 1 plate each | nothing: taken out |

Reaches held through one joint are the joints past load after the
mend: the X-1 11 (wing plates hung by one stud), Objaverse 10, the
figure 4, the truck 3, the fox 2, the toy car 1. pre261's props and
lay-again bring each to 0 later in the build.

Round 42's draw (`cf81bca5`) loses three that pre261's draw holds. The
X-1's pod comes apart, and the mend takes it out. Two of 3DBenchy's
1 x 1 plates come apart, and so does a column of 4 on the toy car.

Why the pod is apart in pre261's lay: its colours differ from the
tip's. `_replate` lays one colour at a time, so it never crosses there.
`_pair_across` tries two colours but only the first way, a 1 x 4 along
the tip. That joins the pod to the tip but cuts the tip's end from the
body, so the piece count is no better, and the way is dropped. A 1 x 3
joins all three.

#### The rule (`Shapes.Plan.tie_reaches`)

Of the brief's two, this is the first. It is a pass in the lay, before
the mend. For each piece still apart, smallest first, it takes every
pair of a plain part of the piece and a plain part of the body beside
it on the same plate. It goes in order of place, one colour before two.
For each pair it tries every way (up to 4) of laying the two again with
one part across. It keeps the first that leaves fewer pieces, as the
stitch keeps its ways. A mirrored model takes the mirrored way. It is
bounded at 96 tries a lay and 24 a piece.

Why not the second (a `_tile` that prefers a part across the joint
under it)? It re-lays every plate layer: a new draw, which round 42
showed costs the pod. And `_tile` lays one colour at a time, so it
cannot cross the pod's colour edge. Where nothing is apart, the pass
changes nothing: ten of the fourteen lay part for part as pre261.

Where it runs matters. The lay takes two kinds of bit out before the
check:

- **`cut_off`:** core beside a turned side, whose shell carries the
  surface.
- **`caps_apart`:** pieces at the core's top that the mend would take
  out anyway.

Tied before both (`156483e2`), the rule kept cut bits on the avocado (1
piece) and the figure (2). They stand nearer the side's steep faces than
the side does, and turned share fell. Tied after both (`5fabd2ea`), it
would lose round 42's wing tip, which is a cap. Cut, then tie, then
caps (`bfe6a695`) keeps the tip and leaves the cut alone.

#### The bars, `156483e2` (the tie before every cut)

Four models were laid otherwise: the avocado, the figure, Objaverse and
the X-1.

| Bar | `156483e2` |
| --- | --- |
| No joint past its load | passes: 0 on all fourteen |
| Coverage no lower than pre261's | passes: none lower; the X-1 0.9916 as pre261, the pod kept by a 1 x 3 across, not a 1 x 2 under |
| Turned share no lower, beyond noise (none) | **fails**: the avocado -0.01 points, the figure -0.02 |
| Build CPU under 1.15 times pre261's | passes: worst Objaverse 1.10 and 1.08 (63 bits tied); the X-1 0.90; median 1.006 of 28 |
| The picture judge (round 21's, 8 draws, the 4 that differ) | passes: prefers pre261 0.438 (0.219 to 0.688) of 32, A/A 0.500. Each model is inside its A/A or leans to the arm |
| The seven Brickify probes | 0 FAIL; `cutshapes_probe` fails one check, the same as on pre261 |
| A stud taken out (round 42's count) | 469 parts differ against 469, model for model alike |

The mend's extra passes go where the rule ties what reaches the check:
the X-1 checks once instead of twice, on both draws. The fox, Objaverse,
Bob, the bunny, Smithsonian-1 and the toy car keep theirs. Their pieces
are not tied, or the mend found colliding parts.

#### The bars, `bfe6a695` (cut, then tie, then caps)

The same set as `156483e2`'s, ended 12-03 07:48Z. Only Objaverse and
the X-1 lay otherwise, in both orders. The avocado and the figure take
the cut before the tie, so they lay byte for byte as on pre261.

| Bar | `bfe6a695` |
| --- | --- |
| No joint past its load | passes: 0 on all fourteen |
| Coverage no lower than pre261's | passes: Objaverse 0.98433 against 0.98430; the X-1 0.9916 as pre261, its pod kept |
| Turned share no lower, beyond noise (none) | passes: +0.00 on every model, mean 0.4056 as pre261 |
| Build CPU under 1.15 times pre261's | passes: worst Objaverse 1.09; the X-1 0.92 |
| The picture judge (round 21's, 8 draws, the 2 that differ) | passes: prefers pre261 0.312 (0 to 0.625) of 16, A/A 0.625. Objaverse 0.500 (A/A 0.750), the X-1 0.125 (A/A 0.500) |
| The seven Brickify probes | 0 FAIL; `cutshapes_probe` fails one check, the same as on pre261 |
| A stud taken out (round 42's count) | 469 parts differ against 469, model for model alike |
| The Python suite | 2540 passed, 0 failed |

#### What is left

- **Pairs of two heights.** The fox's ears and 3DBenchy's plates (on
  round 42's draw) have no plain part of their own height beside them.
  The ear's 1 x 1 brick has only a tile beside its foot plate. Lay the
  taller part again as plates, so that its foot plate can pair. That
  ties the ears pre261's mend takes out.
- **Why the bunny's and Bob's lone plates stay apart.** A 2 x 2 plate
  is beside the bunny's on its own plate, and no way joined. Run
  `diag43.sh` with `DIAG_BOXES=1` and read the boxes round it with
  `thin43w.py`. That run waited behind the release and was stopped.
- **A cheaper count.** Each try counts the pieces of the whole lay.
  Objaverse's big sheet takes all 24 of its tries and joins none. A
  local test first (does the part across stand on the body and the
  piece both?) would skip most of them.
- **Then try round 40's shells again.** That is round 42's condition,
  now half met.

### The forty-fourth round: tied whatever the height (2026-12-03)

Round 43 tied a piece only to a part of its own height beside it.
Round 44 ties across heights and onto tiles, as a builder would. Unit
`snot44`, from pre261 (`c450d2ad`), code `8f2134b9`. Scripts and logs
are in `bench/results/snot44-2026-12-03` (`FINDINGS.txt`).

**In short: the fox keeps both ears, which pre261's mend takes out,
and its mend checks once instead of twice. Only the fox and Objaverse
lay otherwise. The first arm failed two bars: it laid a turned brick
on 3DBenchy's bow as plates, and its change to the part across left a
tile on the X-1 held by one stud. The arm that ships never pairs a
turned side's brick and lays the part across as before. It passes
every bar, and the judge prefers it on both models it changes.**

#### What round 43 leaves untied (`scripts/diag44.gd`)

`diag44.gd` lays each model at 48 studs as the bench does. It records
each piece the tie left apart, and what is round it. `untied44.py` says
why. On pre261's draw, 42 pieces stay untied on nine models, and 8 are
apart at the mend's first check:

| Model | Untied | Why |
| --- | --- | --- |
| The armadillo | 8 | 4 of one height beside a 1 x 2 plate, no way joined; 3 only slopes or turned sides; 1 of two heights |
| Objaverse | 24 | 16 of two heights, 5 of one, 3 meet nothing (the sheet a stud deep) |
| The fox | 2 | the ears: a 1 x 1 brick whose only neighbour is a tile at its foot, in its own colour. The mend takes out 8 parts |
| 3DBenchy | 2 | stacks of two 1 x 2 plates beside a plate and a turned 1 x 1 brick; every way split the rest |
| The X-1 | 1 | one height, at a colour edge |
| Bob, avocado, Spot, the bunny | 5 | their own parts are slopes |

Bob and the bunny also have a lone 1 x 1 plate at the check. A later
pass leaves it apart after the tie. On round 42's draw, the toy car's
column of four is of two heights too.

Pieces of two heights (18) and pairs whose ways split the rest (14)
are most of it. Only the X-1's one stays apart for its colour edge.

#### The rule (`Shapes.Plan.tie_reaches`)

Each piece apart, smallest first, tries three kinds of way in turn:

- **Level:** round 43's pairs.
- **Stacked:** a part of the piece stands on a tile of the rest, or a
  tile of the piece is under a part of the rest. The tile is laid as a
  plate where the part stands and as tiles elsewhere. If that does not
  join, it is laid as plates all over.
- **Heights:** a plain part of the piece and one of the rest, side by
  side on a plate both stand in. Each brick of the two is laid as three
  plates of its colour. Then the plates side by side on that plate are
  laid again with one part across. A brick's foot plate reaches under
  the rest of it, its top plate over.

A turned side's brick is never paired. Its tile carries the surface.

At a colour edge, pairs of one colour go first. The part across takes
round 43's colour: that of most of its studs, then of the studs that
show, in a colour it is made in. A brick's plates keep its colour, and
a tile laid as a plate keeps its own. So a crossing changes the colour
of the one part across and nothing else.

Each way is first looked at where it stands. A way whose new parts do
not touch both the piece and the rest is refused before the whole lay's
pieces are counted.

On pre261's draw the test refused 9 of 117 ways laid (the armadillo 4,
3DBenchy 2, Objaverse 3), each a count of the whole lay saved. That is
few: most ways laid already touch both. Objaverse counts 96 ways and 64
tie a piece. The other 32 touch both and still fail. Most likely a part
of the body they lay again was a bridge, and the body splits there.

#### The first arm, `3e109c2d`

It failed two bars:

- **3DBenchy's bow lost 0.27 points of turned share.** The tie laid a
  turned 1 x 1 brick (87087) as three plates to hold two plates beside
  it. That arm let the tie pair a turned side's brick.
- **The X-1 had a joint past its load.** A 2 x 3 tile was held by one
  stud of a 1 x 4 plate. That arm also laid a top tile's leftover studs
  as tiles again. The part across is laid for other passes too, so the
  change reached them. Spot, the toy car and Smithsonian-2 laid
  otherwise for it.

`8f2134b9` drops both.

#### The bars, `8f2134b9`

The set ended 12-03 10:59Z. Only the fox and Objaverse lay otherwise,
in both orders.

| Bar | `8f2134b9` |
| --- | --- |
| No joint past its load | passes: 0 on all fourteen |
| Coverage no lower than pre261's | passes: the fox 0.9952 against 0.9923 (its ears), Objaverse 0.9845 against 0.9843, the rest as pre261 |
| Pieces untied fewer than round 43's | passes: 40 against 42 on pre261's draw. The fox's ears are tied, and the mend takes out 0 parts instead of 8 |
| Turned share no lower, beyond noise | passes within the measure's grain: the fox -0.006 points, 2 of its 32,362 steep points sampled; Objaverse -0.002, 1 of 48,348 (+0.004 on the first arm). Their nearest part is one both lays have: the ears move the build's samples, and no turned part is lost (`scripts/ears44.py`). The other twelve lay as pre261 |
| Build CPU under 1.15 times pre261's | passes: worst Objaverse 1.03; the fox 0.85, one check instead of two; median 1.004 of 28 |
| The picture judge (round 21's, 8 draws, the 2 that differ) | passes: prefers pre261 0.062 (0 to 0.250) of 16, A/A 0.688. The fox 0.000 (A/A 0.750), Objaverse 0.125 (A/A 0.625) |
| The seven Brickify probes | 0 FAIL; `cutshapes_probe` fails one check, the same as on pre261 |
| A stud taken out (round 42's count) | 469 parts differ against 469, model for model alike |
| The Python suite | 2543 passed, 0 failed |

#### What is left

- **Bob's and the bunny's lone plate.** Each is a 1 x 1 plate under a
  wing (3936). The check joins the two alone, and among the lay's parts
  within two studs. Among those within four it does not. Leaving out
  any one of three bricks a few studs off (two 1 x 4s, a 2 x 3) joins it
  again (`scripts/wing44c.gd`). So the check's exact shapes
  (`_exact_unheld`) are where to look, not the lay.
- **3DBenchy's two stacks.** Their neighbours are a 1 x 2 plate, whose
  ways do not touch the body, and a turned brick. Tie them through the
  turned brick's tile, or by a plate over.
- **Objaverse's bridges.** It still spends all 96 counts. A test of
  the body's own bridges before the count would refuse its ways.
- **The toy car's column on round 42's draw.** Its one way of two
  heights splits the rest.
- **The X-1's piece at a colour edge.**

### The forty-sixth round: two stacks tied round a corner (2026-12-03)

Round 44 left 3DBenchy's two stacks apart, and the mend took them out.
Round 46 ties them with a 2 x 2 corner plate (2420), as a builder
would. Unit `snot46`, from round 45's `snot45` (`f79af7e9`), code
`8397a952`. Scripts and logs are in `bench/results/snot46-2026-12-03`
(`FINDINGS.txt`).

**In short: 3DBenchy keeps both stacks. The same rule ties 3 of the
armadillo's 8 untied pieces and Smithsonian-2's one: 6 of round 44's
42. Only those three models lay otherwise. The first arm spent
Objaverse's counts on corners and left it two pieces it used to tie.
The arm that ships tries corners only with what is left once every
other way is tried. It passes every bar, and the judge prefers it on
the one model whose pictures differ.**

#### The two stacks (`scripts/diag46.gd`)

Each stack is two 1 x 1 plates on the sloped face of a 2 x 3 wedge
(6565). The wedge has studs only on its far row. Beside the stack, on
the same plate, are a 1 x 2 plate held only at its far end and a
turned 1 x 1 brick (87087) that shows the stack its plain back. Over
the stack is air.

None of round 44's ways fits:

- **Level:** each way lays a part across the stack's foot and the
  1 x 2's near stud, which has air under it. The 1 x 2's far stud is
  laid again as a 1 x 1, and that holds the rest. No new part touches
  both, so the local test refuses both ways.
- **Stacked:** no tile lies under either side.
- **Heights:** the turned brick is never paired (round 44), and the
  1 x 2 is the stack's own height.

The two levers round 44 named do not fit either. The turned brick's
back has no stud, and a plate over both would be in the air.

A 2420 at the stack's foot does fit. Its L covers the stack's cell and
both cells of the 1 x 2. It stands on the wedge's stud where the 1 x 2
stood. The stack's upper plate stands on it, and so does the plate
over the 1 x 2's far end.

The same shape on the fourteen is a plate of a piece beside a plate of
the rest that only its far end holds, or that bridges two parts. A
straight part across reaches nothing of the rest. 6 of the 42 untied
pieces are that shape: 3DBenchy's 2, 3 of the armadillo's 8 (a 1 x 1
plate and its tile beside a 1 x 2 held at the far end) and
Smithsonian-2's 1.

#### The rule (`Plan._tie_corner`)

`tie_reaches` goes over every piece as before: level, stacked, heights.
Then, with what is left of its counts, each piece still apart tries
corners. For each one-colour pair of plates of the piece and the rest
(round 43's pairs), a 2420 is laid across an L of three of their
studs, at least one from each. The rest of both is laid again as
before (`_corner_ways`). The local test and the counts are those of
every way; `reach_counts` counts corners on their own.

Only plates qualify: one colour, studded (no tile), not glass. The
corner's studs at each turn are read off its mesh, as the ledge's are
(`_corner_turns`). Where the mesh is not to hand, the tie lays what it
did before. `Brickify.parts_needed` names 2420, so a browser fetches
it before the lay. No other pass changes.

`brickify_probe` gains "a stack beside a plate held at its far end".
At each quarter turn the tie lays one 2420, and the check finds one
piece. So each turn's studs are where its cells say.

#### The first arm, `4f3ba8c3`

It tried the corner right after each pair's straight ways. Objaverse's
tie spends all 96 of its counts. Corners counted early left it 2
pieces it used to tie, and the mend took out 4 parts more (cut 259
against 255, tied 62 against 64). The set was stopped before it ran.
`8397a952` tries corners last, and Objaverse lays as before, way for
way.

At 48 studs (`diag/q2`):

| Model | Untied | Cut at the core's top | First check |
| --- | --- | --- | --- |
| 3DBenchy | 2 to 0 | 39 to 35 parts | 1 piece, 0 floating, 0 joints past load |
| The armadillo | 8 to 5 | 62 to 56 | 1 piece, 0 floating, 0 joints past load |
| Smithsonian-2 | 1 to 0 | 6 to 4 | 1 piece, 0 floating, 11 joints past load (11 on `snot45`) |
| Objaverse | as `snot45` | as `snot45` | as `snot45` |

#### The bars, `8397a952`

The set ended 12-03 16:04Z, `snot45` beside, both orders. Only
3DBenchy, the armadillo and Smithsonian-2 lay otherwise.

| Bar | `8397a952` |
| --- | --- |
| No joint past its load | passes: 0 on all fourteen, both orders |
| Coverage no lower than `snot45`'s | passes: 3DBenchy 0.9968 against 0.9966, the armadillo 0.9883 against 0.9880, Smithsonian-2 0.9922 against 0.9916, the rest the same |
| 3DBenchy keeps both stacks | passes: two 2420s and the stacks' two upper plates are in the bench's lay (3,356 parts against 3,354), one piece, 0 floating |
| Turned share no lower, beyond noise | passes: +0.00 points on all fourteen (mean 0.4056 on both) |
| Build CPU under 1.15 times `snot45`'s | passes: worst 1.033 (the character, laid as `snot45`), median 1.003 of 28 |
| The picture judge (round 21's, 8 draws, renders diffed first) | passes: only the armadillo's renders differ (3DBenchy's 178 pixels, Smithsonian-2's 398, under the diff's 500). Prefers `snot45` 0.250 (0 to 0.625) of 8, A/A 0.500 (0.125 to 0.875) |
| The seven Brickify probes | 0 FAIL (brickify 98 ok, with the four new turns); `cutshapes_probe` fails one check, as on `snot45` |
| The studio's stability probes | no new FAIL: stability, stabletruth, balance, clutch, joints, exact and pieces 0 FAIL on both; tested fails the same 8 on both |
| A stud taken out (round 42's count) | 469 parts differ against 469, model for model alike |
| Round 39's set-back count | the same on both, line for line |
| The Python suite | 2542 passed, 0 failed |

#### What is left

- **The armadillo's other 5.** Beside a side-stud brick with nothing
  over or under; a 1 x 2 and 1 x 1 whose corner leaves a cell apart;
  slopes.
- **Objaverse's 24.** Its tie still spends all 96 counts. A test of the
  body's own bridges before the count would refuse its ways, and leave
  counts for corners.
- **A corner across two heights.** The corner is tried only between
  plates of one height. A brick laid as plates (round 44's heights)
  could take one on its foot plate.

### The forty-seventh round: no count spent on a way that splits the rest (2026-12-03)

Round 46 left the armadillo 5 pieces apart and Objaverse "24". Round 47
traced them, counted the same shapes across the fourteen, and built the
largest of round 46's three levers. Unit `snot47`, from round 46's
`snot46` (`c032111c`) with `snot45b`'s grip fix (`344796fd`) merged, as
the base it is measured against. Code `5b463936`, probe `e8194847`.
Scripts and logs are in `bench/results/snot47-2026-12-03`
(`FINDINGS.txt`).

**In short: Objaverse's tie spent a third of its counts on ways that
could not join. A test of the body's own bridges now refuses them
before the count. With those counts back, Objaverse ties 96 pieces
instead of 64: 77 stay apart instead of 108, and 62 fewer parts are
taken out at the core's top. Only Objaverse lays otherwise. It passes
every bar.**

#### The trace (`scripts/diag47.gd`, `scripts/audit47.py`)

The tie's audit records every way it lays: what goes, what comes, what
stopped it, and how the pieces fell for each way counted.

- **"Objaverse's 24" was a cap.** The lay keeps at most 24 records of
  the pieces apart. Objaverse has 167 pieces apart before the tie and
  108 after it. Its tie counts all 96 ways it may and ties 64.
- **Its 32 failed counts** touch both sides, as the local test asks,
  and still leave as many pieces. 15 split the rest: a part of the body
  laid again was its bridge, so the piece joins one side and the other
  side falls away. 17 leave the piece apart: the part across touches
  the rest only through a leftover 1 x 1 beside it, or stands on
  nothing of it.
- **The armadillo's 5.** One is two 1 x 1 plates whose only neighbour
  is a side-stud brick (11211) facing away. One is a 1 x 2 and 1 x 1
  whose corner leaves a cell of the rest apart. One is a 1 x 1 brick
  beside a 1 x 2 held at its far end, which a corner across two heights
  would tie. Two are a curved slope and a plate beside tiles over a
  studless overhang.
- **Across the fourteen:** ways that split the rest or leave the piece
  apart account for 40 counted ways (Objaverse 32, Smithsonian-2 6, the
  armadillo 2), and none of them tied. A side-stud brick and a corner
  across heights account for one of the armadillo's pieces each. Six
  pieces are slopes with no stud under the foot (the armadillo,
  avocado, Bob twice, Spot, the bunny), and the tie never pairs slopes.

#### The rule (`Plan._splits`)

After the local test and before the whole lay is counted, each way is
read against the largest piece's own bridges. `Plan._bridges` walks
that piece once a round (Tarjan's articulation points, iteratively).
For each separating part it notes what hangs below it: its parts and
bulk. The way's new parts are then joined, by what they touch, with
three kinds of group:

- the groups of the rest left when its one gone part is taken out;
- the bits of the piece left after its gone parts;
- the new parts themselves.

More than two groups left means the way leaves more pieces, and it is
refused. Two groups means it is refused only if the largest is clearly
largest and no bulkier than the body was. A tie in size is counted, as
`_first_that_joins` would.

It answers only where it is exact. It always counts these ways:

- a mirrored plan, whose mirror is laid too;
- a way that takes out two parts of the rest;
- a way whose parts touch a third piece;
- a way whose part the walk did not reach.

In shadow on all fourteen it said "splits" for all 40 counted ways that
failed, and "joins" for all 75 that tied. `reach_counts` gains
`"split"` and `"split_<kind>"`. `brickify_probe` gains "a way that
splits the rest is refused before its count". In that case a stack sits
beside a 1 x 2 that bridges a plate under one end and a plate over the
other. The first way is refused, and the next ties all four with the
one count spent. Round 46 counted both.

At 48 studs (`diag/s1` in shadow against `diag/a1`, the same lays as
the set's):

| Model | Ways laid | Refused as splits | Counted | Tied | Apart after the tie | Cut at the core's top |
| --- | --- | --- | --- | --- | --- | --- |
| Objaverse | 99 to 145 | 45 | 96 to 96 | 64 to 96 | 108 to 77 | 255 to 193 parts |
| The armadillo | 10 | 2 | 5 to 3 | 3 | 5 | 56 |
| Smithsonian-2 | 10 | 6 | 10 to 4 | 4 | 0 | 4 |

#### The bars, `e8194847`

The set ended 12-03 17:13Z, with the base (`snot46` and `snot45b`)
beside, both orders. Only Objaverse lays otherwise.

| Bar | `e8194847` |
| --- | --- |
| No joint past its load | passes: 0 on all fourteen, both orders |
| Coverage no lower than the base's | passes: Objaverse 0.9848 against 0.9845, the rest the same |
| Untied pieces fewer on the armadillo or Objaverse | passes: Objaverse 77 against 108 after the tie. In the finished lay, 87 parts tie joints against 130, 3 parts are laid across against 6, and 158 parts are left out at its middle against 164. 10,760 parts against 10,782 |
| Turned share no lower, beyond noise | passes: +0.00 points on all fourteen (mean 0.4056 on both) |
| Build CPU under 1.15 times the base's | passes: worst Objaverse 1.078 (1.073 the other order), median 1.000 of 28 |
| The picture judge (round 21's, 8 draws, renders diffed first) | passes: only Objaverse's renders differ (1,128 and 2,629 pixels). Prefers the base 0.375 (0.125 to 0.750) of 8, A/A 0.750 (0.375 to 1.000). Every verdict says "almost the same" (confidence 52 to 55) |
| The seven Brickify probes | 0 FAIL (brickify 99 ok on `e8194847`); `cutshapes_probe` fails one check, as on the base |
| The studio's stability probes | no new FAIL: stability, stabletruth, balance, clutch, joints, exact (48 passed) and pieces 0 FAIL on both; tested fails the same 8 on both |
| A stud taken out (round 42's count) | 469 parts differ against 469, model for model alike |
| Round 39's set-back count | the same on both, line for line |
| The Python suite | 2542 passed, 0 failed |

On `95fc2725` the new probe case asked for a corner plate, but the lay
needs none, and it failed. `e8194847` asks for what the rule does, and
it passes. The code under test is the same.

#### What is left

- **Objaverse still spends all 96 counts,** now every one on a tie. 77
  pieces stay apart. A larger budget for a model with many pieces
  apart, at the cost of time, is the next lever on it.
- **A corner across two heights:** one of the armadillo's pieces, and
  some of Objaverse's two-height pieces.
- **A tie through a side-stud brick's studs:** one of the armadillo's.
- **Slopes whose foot misses a stud:** six pieces on five models.

### The forty-eighth round: a count that ties is not spent (2026-12-03)

Round 47 left Objaverse spending all 96 counts, every one on a tie, with
77 pieces still apart. Round 48 traced where the counts go and built a
budget that grows with what the tie achieves. It also takes exrev45c's
F1 first, as its own commit: 76409's channel was said to hold a plate
that a real one drops through. Unit `snot48`, from `snot47`
(`a4a4dd80`) with `exrev45c` (`b9b23f52`) merged (`279f23fb`), as the
base it is measured against: what wave 28 put in pre261. Step 0
`27e064bb` (branch `snot48f1`), code `21f35f64`. Scripts and logs are
in `bench/results/snot48-2026-12-03` (`FINDINGS.txt`).

**In short: a lay's 96 counts are now the counts that tie nothing.
Objaverse ties on past 96 and keeps its turned build, which it used to
throw away for the build laid again without turned sides. The picture
judge prefers it 16 of 16 (two runs of 8), against an A/A of 0.625. It
costs 0.41 points of Objaverse's coverage, within the half point the
relay has always given for turned sides. The other thirteen lay byte
for byte as before.**

#### Step 0: 76409's channel (`tools/holes_put_back.py`)

A hole is put back where a stud fits it with grip up to `REACH`. That
was 6.4 LDU. 76409's hole is a channel open along x, its faces at 6.05
and 6.38 LDU, 12.43 across: a stud has play and no clutch there, and a
real 1 x 1 plate falls. The highest grip the table keeps that real
LEGO holds is 53452's, 6.30 (a tube and three walls). `REACH` is now
6.34, the middle of that gap. 33215's slot (6.505) stays apart, as
before.

- `data/holes_put_back.txt`, regenerated: 139 rows to 137. Only
  76409 "14:9" and 76409c01 "12:7" go. Nothing else in the table
  moves.
- The knife edges (grips within 0.1 LDU of `REACH`) go from 12 to 26.
  The new ones are 64645, 30644, 47406, 56074 and 56074p01, grips 6.25
  to 6.295. All are held, each touching three or four sides.
- `exrev45c_probe` (its 76409 cases now hang the plate at the channel
  itself): 3,675 passed, 0 failed. Both shapes say "plate apart
  (unheld); real LEGO apart".
- The fourteen laid from step 0 beside the base at the same moment are
  the same bytes, 14 of 14.

#### The trace (`scripts/diag48.gd`)

Objaverse at 48 studs has 167 pieces apart when the tie begins.

- **As it is:** 96 rounds, 96 counts, 96 ties. Every count ties; the
  budget runs out with 77 apart, and 193 parts are taken out at the
  core's top.
- **With no lay budget** (the per-piece budgets as they are): 151
  rounds, 149 counts, 149 ties. Still every count ties. 29 pieces stay
  apart, each with every way of its own spent, and 58 parts are taken
  out. It lays 224 ways, under `REACH_LAID` (384). 11 ties grow the
  largest piece without one piece fewer.
- **So the 77 stay apart for the budget alone.** No count is wasted.
- **Time:** a round's setup is 194 ms (the pieces, labels, plain cells
  and joints map), a count 59 ms, a split test 45 ms. A tie counted the
  whole lay twice: once in the count that kept it, and again at the next
  round's setup.
- **Across the fourteen,** only Objaverse reaches the budget. The others
  spend 0 to 4 counts (Smithsonian-2 4, the armadillo 3, 3DBenchy and
  the fox 2, nine models none).

#### The rule (`Plan.tie_reaches`, `Plan._tie_spent_lay`)

A way kept gives back one count for each piece fewer it leaves
(`reach_counts` `"given"`). The lay stops when its counts less those
given reach `REACH_TRIES` (96), or when it has laid `REACH_LAID` (384)
ways.

- **Why:** a count that ties is the tie working. The budget is there to
  stop a lay that keeps counting ways that do not join.
- **Why it cannot run away:** each piece fewer is given once, so
  "given" never passes the pieces apart when the tie begins. The counts
  are at most 96 plus that. `REACH_LAID` still bounds every way laid,
  counted or not, and the per-piece budgets are as they were. A tie
  that only grows the largest piece gives nothing back.
- **Cheaper rounds:** the next round takes the pieces the kept way's
  count found, since nothing has changed since. A tie now counts the
  lay once, not twice. The end of the tie reads its untied records the
  same way.

Objaverse's turned build at 48 studs (`diag/a1`, the arm's own tree, two
runs alike, against `diag/d1`'s base):

| | Base | Round 48 |
| --- | --- | --- |
| Ways laid | 145 | 224 |
| Counted | 96 | 149 |
| Given back | | 138 |
| Tied | 96 | 149 |
| Apart after the tie (of 167) | 77 | 29 |
| Cut at the core's top | 193 parts | 58 parts |
| Parts in the lay | 9,840 | 9,992 |

It ties exactly what the lay with no budget tied, through the same 224
ways.

`brickify_probe` gains "each piece a count ties gives the count back".
A beam of 110 studs has a 1 x 1 beside each of its top plates, 110
pieces, each tied by one count. Round 48 ties all 110 (110 counted, 110
given, 151 ways laid) and the check finds 1 piece. Run alone on the
base (`scripts/given48.gd`, `given/`), the tie stops at 96 and the check
finds 15 pieces, 14 floating.

#### Objaverse keeps its turned build

Objaverse loses one region either way: the moon on its stick. So
Brickify lays it again without turned sides, and keeps the turned build
unless the other fills half a point more or wins a region back
(`Brickify.build`, the temple's rule). On the base, the turned build's
tie stopped with 77 apart, and the build without turned sides was kept.
On round 48 the turned build is kept:

| Objaverse at 48 studs | Base | Round 48 |
| --- | --- | --- |
| Build kept | laid again without turned sides | turned |
| Turned share | 3.86% | 12.68% |
| Parts on their sides | 230 | 636 |
| Coverage | 0.9848 | 0.9807 |
| Parts | 10,760 | 10,042 |
| Parts across joints, at the check | 87 | 1 |
| Build CPU | | 1.111 and 1.089 of the base's |

In the base's pictures a grey arm with a black tip sticks out of the
rock at the top right, where the model has nothing, and stray tan and
coral bricks sit round the gazebo. Round 48's have neither
(`views/base_a1`, `views/a1`).

#### The bars, `57e8dab4`

The set ended 12-03 23:51Z, with the base beside, both orders. Only
Objaverse lays otherwise.

| Bar | `57e8dab4` |
| --- | --- |
| Step 0 drops exactly two holes | passes: 76409 and 76409c01, nothing else |
| `exrev45c_probe` | passes: 3,675 passed, 0 failed |
| Step 0's lays the same bytes | passes: 14 of 14 |
| No joint past its load | passes: 0 on all fourteen, both orders |
| Coverage no lower than the base's | **does not pass on Objaverse**: 0.9807 against 0.9848, because its turned build is kept (above). The rest are the same bytes |
| Fewer pieces apart on Objaverse | passes: 29 against 77 after the tie, and 58 parts cut at the core's top against 193 (`diag/a1` against `diag/d1`) |
| Turned share no lower, beyond noise | passes: Objaverse +8.82 points, the rest the same (mean 0.4119 against 0.4056) |
| Build CPU under 1.15 times the base's | passes: worst Objaverse 1.111 (1.089 the other order), median 1.000 of 28 |
| The picture judge (round 21's, 8 draws, renders diffed first) | passes: only Objaverse's renders differ (31,555 and 283,081 pixels). Round 48 first: prefers it 1.000 of 8, A/A 0.625 (0.250 to 0.875). Base first: 8 of 8 for round 48 again, 4 and 4 in each order, confidence 60 to 70 |
| The seven Brickify probes | 0 FAIL (brickify 100 ok); `cutshapes_probe` fails one check, as on the base |
| The studio's stability probes | no new FAIL: stability, stabletruth, balance, clutch, joints, exact (48 passed), pieces and tested 0 FAIL on both |
| A stud taken out (round 42's count) | 469 parts differ against 469, model for model alike |
| Round 39's set-back count | the same on thirteen. Objaverse has 636 places on their side against 230 (its turned build); the ends are the same 14,279 |
| The Python suite | run on the commit that adds this record (`final.log`; its count is in FINDINGS.txt). On `21f35f64` alone it failed the three tests the base fails, fixed by the merge below |
| `check.sh --lists`, featuremap, `site_lang --check` | pass on `57e8dab4` |

The merge of pre261 (`9e017bc9`) adds exrev45c's probe `.uid`, the
insights names that probe adds, a RENDERING.md record and a savereview3
probe fix. Without the first two the Python suite fails three tests on
the base and the arm alike. No file the lay reads changes. `57e8dab4`
puts exrev45c's probe in a suite list, which `check.sh --lists` asks.

#### What is left

- **Objaverse's coverage:** 0.41 points under the build without turned
  sides. The turned build still loses the moon on its stick, and what
  its shells cut at the core's top is taken out.
- **The 11 ties that only grow the largest piece** are charged as
  before. On a model with many of them the budget still runs out.
- **A corner across two heights, a tie through a side-stud brick's
  studs, and slopes whose foot misses a stud** (round 47's) are as they
  were.

### The forty-ninth round: a join two plates thick (2026-12-04)

Round 48 kept Objaverse's turned build but left it 0.41 points under
the build without turned sides, because the turned build loses the moon.
Round 49 measured what is lost on the fourteen and why. Unit `snot49`,
from `152f41b12` (round 48's record; not yet in pre261, whose tip was
`9893f1bb9`). The bench change is `43b653b04` (the base, `snot49base`),
the fix `980507682` (the arm, `snot49a1`). Scripts, logs and pictures are
in `bench/results/snot49-2026-12-04` (`FINDINGS.txt`).

#### What is lost, and why

`brickify_bench` now says, for each region no part fills down to six
cells, where it is, how many of its cells the measuring added (thin:
thinner than a stud; join: a way to a piece apart), how many lie inside,
and which line of the build's `left_out` took its parts out, if any
(`"lost_detail"`; `scripts/lost49.py` reads it across the fourteen).

- **Objaverse:** the one region of a hundredth or more is the moon
  (`pictures/objaverse_front_mesh_base.png`: the mesh, left, beside the
  base's build). Round 48 called it "the moon on its stick", but the
  file has no stick. The moon is a disc of no thickness standing free,
  about six studs behind the mountains, at the back of the grid (z = 0).
  The measuring makes it a wall one stud thick of thin cells. `_join`
  joins it to the mountain by a way through the air at plate 62, z 1
  to 6, x 24 to 27. `_widened` makes that way two studs wide, but it
  stays one plate thick, because `_two_plates` runs before the join.
- **Laid,** that way is six plates side by side in one layer. Plates
  side by side hold nothing, so each is a piece apart (round 48's diag:
  one-part pieces at plate 62, z 1 to 6). The moon (122 to 127 parts)
  touches only them, no tie reaches it, and the check takes it out, in
  the turned build and in the build without turned sides alike. The
  "grey arm with a black tip" in the base's pictures is that way.
- **The other thirteen** lose between 0.2 and 1.2 per cent, in no region
  of a hundredth, scattered over their surfaces. None of them has a
  way across the air.

#### The rule (`Brickify._two_thick`)

Each cell of a join's way that is one plate thick is given the cell under
it, or the cell over it where that one is not free, as `_two_plates`
does for a thin part. A builder joins a part that hangs in the air with
bricks or plates that overlap. A way two plates thick laid by the
pattern has its seams crossed, so it holds what it carries, and the
balance check weighs it as any other joint. A pillar's cells already
stand one on another and are left as they were.

`brickify_probe` gains "a disc floating behind a block": a slab 20
studs tall and, about two and a half studs behind it, a flat disc of
seven studs. The join must be a way across the air with no cell one
plate thick. The build must cover nine tenths of the disc, lose no
region, and leave no joint past its load. The same case runs alone on
the base and the arm (`scripts/disc49.gd`, into `disc/`).

#### The bars

The set (the fourteen with the base beside at the same moment, both
orders, the Brickify and stability probes, renders, the picture judge
with its A/A, the Python suite and the static checks) was queued behind
rel-m374's release job. Its numbers go in `FINDINGS.txt` as each run
ends.

### The fiftieth round: a piece joined across the air is held under its weight (2026-12-04)

Round 49 built Objaverse's moon (coverage 0.9807 to 0.9959) but left
five joints past their load. Unit `snot50`, from `snot49` (`7a9b2fc81`)
with pre261 (`9f4d5eddb`) merged first. The fix is `00b1720da` (the arm,
`snot50a1`); the base is pre261 (`snot50base`). Scripts, logs and the
pictures are in `bench/results/snot50-2026-12-04` (`FINDINGS.txt`).

#### What carries the moon

`task1_moon.png` draws round 49's measuring grid (`grid/obj_a49`, dumped
by `scripts/grid50.gd`) from the front and from above. The moon is 456
cells, about 73 g, its centre of mass at x 33.2, plate 71.5. Round 49's
way to it is the shortest: a bridge of 39 cells at plates 61 and 62,
x 24 to 27, z 1 to 8, that meets the disc at its left edge. Where the
bridge meets the mountain is 11.8 studs from the moon's centre of mass,
and nothing of the model is under the moon down to the ground. Laid, the
bridge's plates hold the whole moon off their tips, and the balance check
finds them past their load:

| joint | what hangs on what | studs | load |
| --- | --- | --- | --- |
| 1 | 1x3 plate 3623 on 2x3 plate 3021 | 1 | 9.9x |
| 2 | 1x3 plate 3623 on 1x3 plate 3623 | 1 | 9.7x |
| 3 | 2x2 plate 3022 on 1x3 plate 3623 | 1 | 7.0x |
| 4 | 1x3 plate 3623 on 2x2 plate 3022 | 2 | 3.1x |
| 5 | 1x3 plate 3623 on 1x3 plate 3623 | 2 | 3.0x |

Each carries 70 to 74 g, levered from the plate's edge. The way's cost
counts only cells, so the join takes the shortest way whatever it has to
carry. The props after the check (`_propped`) cannot help: they stand
only inside the model as measured, and at most 24 plates.

#### The rule (`Brickify._past_a_stud`, `Brickify._post`)

A builder stands such a piece on a post under its weight. For each piece
joined by a way, the measuring now weighs it: its cells at a 2x4 brick's
weight per 24 cells, levered from where its way meets what holds it
(the rest, or a piece already joined) to its centre of mass. Past half
what one stud holds at its working load (`Balance.ALLOWABLE_N` over half
a stud, the weakest joint a way of plates may have), it is given a post
two studs square under its centre of mass, from its lowest cells straight
down to the first held cell or the ground. A post that stands on the
model in all four columns is the piece's join, and the way across the
air is not laid (`way` "pillar"). A post that reaches the ground keeps
the way: it ties the piece to the rest, and the post carries its weight.
A post is refused where the piece has no cell over its columns, or a
column would stand on what nothing holds yet. Light pieces on short ways
are joined as before; the status bar says "propped by a post under its
weight".

On Objaverse only the moon's join changes: a post of 212 cells (53 plates
by four columns) at x 32 to 33, z 0 to 1, to the ground; the other 23
joins are as they were (`grid/obj_a50`).

`brickify_probe` gains "a disc beside a block": a slab 20 studs tall and,
off to one side and in front of it, a flat disc nine studs across whose
lowest edge is ten studs up. Its centre of mass is five studs and more
past where the shortest way meets the slab. On round 49's code two of the way's plates held it
on one stud each at 2.3 times their load; the probe asks for a post
under the disc's centre of mass to the ground, nine tenths of the disc
covered, one piece, and no joint past its load.

#### The bars

The fourteen at 48 studs with pre261 laid beside at the same moment, in
both orders (`quick/a1`, `quick/a1r`):

- **Joints past load:** 0 on all fourteen (round 49 left 5 on
  Objaverse). Objaverse stands in one piece, margin 17.9 (pre261 17.4).
- **Coverage:** no lower on any model. Objaverse 0.9959 (pre261 0.9807);
  armadillo (0.9885) and the toy car (0.9981) a little higher; the other eleven laid
  byte for byte as pre261.
- **Turned share:** mean 0.4118 against 0.4119. Objaverse is 0.017 points
  lower: its moon, now built, is plain plates, because its cells are thin
  and a thin column is laid plain; pre261 has no moon. The post raised it a
  little over round 49 (0.12656 to 0.12660). Armadillo is 0.0024 points
  lower from round 49's two-plate way; round 50 lays it byte for byte as
  round 49.
- **Build CPU** over pre261: worst 1.048 (the fox), median 0.997.
- **The picture judge,** eight verdicts a model in each order with its
  A/A, on the two whose renders differ: Objaverse 8 of 8 for round 50 in
  both orders; armadillo 0.625 against an A/A of 0.500, and the other way
  0.250 against 0.625. The moon stands on a grey post on the ground behind
  the mountains, tied to them by its bridge (`views/a1/objaverse_corner.png`).
- **Probes** (brickify, snot, shapes, bond, brickify_worker, stability,
  stabletruth, balance): no FAIL. The Python suite: 2582 passed, 0 failed.

### The fifty-first round: where the builds look least like a builder's, and round corners (2026-12-04, NO-GO)

Unit `snot51`, from pre261 (`1e7d20e09`). The arm is `dd19f101d`
(branch `snot51`, snapshot `snot51a1`); the base is pre261
(`snot51base`). Scripts, logs and pictures are in
`bench/results/snot51-2026-12-04` (`FINDINGS.txt`). The bench has no
builders' MOCs of the fourteen, so the builds were set beside the meshes
only.

#### Where the builds look least like a builder's

`scripts/gaps51.py` takes every point of the model seen in the bench's
fourteen views. It gives each point the build's nearest triangle and that
triangle's part. A point "fits" where the build's face is within 20
degrees of the model's. Otherwise it is sorted by what a builder would see
there. These are the means over the fourteen at 48 studs, as shares of all
that is seen (`gaps51_cur.txt`, on round 50's lays):

| | share | what it is |
| --- | --- | --- |
| fits | 40.3% | |
| 1. level faces stepped in plan | 24.5% | a face within 30 degrees of upright, built square to x and z: 15.7% where the wall slants in plan, 8.8% where it only leans; 12.4% on upright parts' sides; 1 x 1 plates, tiles and bricks carry 6.5 points of it |
| 2. slopes off the model's lean | 15.8% | a slope, curve or wedge whose face is still 20 degrees and more off: 10.5% by 35 degrees and more; 6.9% on the slope's own face |
| 3. stepped undersides | 11.2% | a face leaning down built by part sides (7.9%) or bottoms (2.9%) |
| risers | 4.4% | |
| treads of studs | 1.4% | a face leaning up built by an upright part's studs |

The bunny is 26.2% plan-stepped, the teapot's slopes are 25.7% off, and
Smithsonian 1 is 16.3% stepped underneath (`task1_gaps.png`). Studs
showing where the model faces up are 1.8% of what is seen and elsewhere
3.4%. Exposed studs are not where these builds fall short.

#### What was tried: round 1 x 1 parts at the corners of a stepped outline (`Brickify._rounded`)

The largest gap is a stepped outline. A builder rounds such steps at their
corners. After the lay, each upright square 1 x 1 at a corner of its layer
was laid as the round part of the same footprint, stud and hollow: 3024 as
6141, 3005 as 3062b, and 3070b as 25269 with its square corner turned in.
This happened only where:

- both sides open at the corner are air,
- the model's surface cuts the corner off (the stud's middle is in the
  model and the corner's third is outside),
- the model goes on two studs and more behind it both ways,
- and the part is under air or under a corner rounded so.

An earlier form without the last two conditions turned the fox's legs into
dowels and laid round parts between square ones. Nothing moved and no
joint changed. Over the fourteen, 823 parts were laid round: 314 plates,
38 bricks and 471 tiles, from 4 on Smithsonian 2 to 219 on Smithsonian 1.

#### The bars

The fourteen at 48 studs with pre261 laid beside at the same moment, in
both orders (`quick/a1`, `quick/a1r`):

- **Joints past load:** 0 on all fourteen.
- **Coverage:** the same as pre261 on all fourteen, and the same part
  count.
- **Turned share:** no lower on any model (+0.0000 to +0.0013; mean
  0.4118 to 0.4121).
- **Build CPU** over pre261: worst 1.035 (Smithsonian 2), median 1.002.
- **The picture judge** was run on all fourteen, eight verdicts a model in
  each order with its A/A. With pre261 as A, pre261 was preferred 0.571
  (A/A 0.491). With the arm as A, the arm was preferred 0.473 (A/A 0.518).
  Taking both orders together, the arm was preferred 0.45. Smithsonian 1
  went 2 of 16 to the arm (7 of 8 to pre261 in each order), spot 5 of 16
  and the avocado 6 of 16. The judge's reasons name the round parts'
  corners: "small see-through gaps on the face and chest", "a dark hole on
  the chest". The cut corner opens a notch onto what is under or behind it.
  On Smithsonian 1 that is the build's dark inside, with no backdrop
  showing through (`holes_a1.txt`). On spot and the milk truck it is the
  backdrop: spot shows 575 pixels of backdrop through 201 gaps against
  pre261's 233, and the milk truck 660 against 129.
- **Probes:** brickify_probe failed its new case. The drum it lays rounded
  no corner, while the box beside it rightly rounded none. The other seven
  passed: snot, shapes, bond, brickify_worker, stability, stabletruth and
  balance. The Python suite: 2588 passed, 0 failed. Static checks
  (check-only, check.sh --lists, featuremap, site_lang): clean.

The arm is not merged. Round parts at a corner read as a builder's only
where what the cut corner shows is a part: the stud or tile of the part
under it, held all the way to the corner, with no part touching it
diagonally, and no hollow behind it. That is the next round's rule. Its
probe needs a shape whose corners Shapes leaves to 1 x 1 parts, which the
drum is not.

### The fifty-second round: wedges laid over a stepped outline find nothing to stand on (2026-12-04, NO-GO)

Unit `snot52`, from pre261 (`677117a6c`). The arm is `6db847687`
(branch `snot52`, dev snapshot `snot52d1`). Scripts, logs and the
lays are in `bench/results/snot52-2026-12-04` (`FINDINGS.txt`).

#### What was tried (`Brickify._wedged_over`)

Round 51 ended on a rule: what a builder lays at a stepped outline must
be held all the way under, with nothing cut and no hollow behind. So
this round laid wedge plates over the steps, after the lay and before
the check. The wedges were `Shapes.edge_parts`' plates: wings of each
size and hand, plates without a corner, and round-cornered plates. A
wedge went at a plate only where:

- every cell it covers is empty at that plate, so nothing is cut or moved,
- every stud of it, whole or in part, stands on a stud pointing up from
  an upright part,
- its angled side brings that plate's outline nearer the model's wall in
  plan by a quarter of a stud and more, where the wall is on a slant
  (the model's 4 x 4 samples a stud at the plate's middle: what the wedge
  fills, less what it puts outside),
- no stud's gap lies between it and a part of its plate, no part of that
  plate meets it only at a corner, and none of them is turned.

Its colour is that of most of the parts it stands on, where the wedge is
made in it.

#### What it found

It laid nothing. The fourteen at 48 studs from the dev snapshot: 0
wedges, and each lay is byte for byte pre261's. The bench counts where
the pass stopped (`wedged_why`). "Positions" are wedge placements that
stand wholly on free studs.

| | free studs | positions: wall square | positions: slanted, gain under a quarter stud |
| --- | --- | --- | --- |
| fox | 83 | 36 | 0 |
| bunny | 236 | 21 | 22 |
| teapot | 97 | 180 | 72 |
| armadillo | 206 | 0 | 5 |
| Smithsonian 1 | 541 | 1 | 1 |
| spot | 93 | 0 | 0 |
| avocado | 38 | 0 | 0 |
| benchy | 190 | 367 | 46 |
| character | 590 | 2738 | 438 |
| objaverse | 2198 | 9620 | 1287 |
| bob | 109 | 0 | 0 |
| toy car | 1008 | 11053 | 427 |
| Smithsonian 2 | 340 | 4633 | 119 |
| milk truck | 45 | 72 | 0 |
| all fourteen | 5774 | 28721 | 2417 |

A position is counted once for each wedge shape, so positions outnumber
free studs. The bytes were set against round 51's lays of pre261
(`1e7d20e09`).

A wedge over the steps of plate j needs cells that are empty at j and
have studs under them at j - 1. Below a cell beyond a stepped outline,
at j - 1, there is one of three things:

- Nothing, where the wall is upright: the outline at j - 1 is the same
  staircase. The level faces of round 51 are within 30 degrees of
  upright, so the wall moves less than a quarter of a stud each plate.
- A part whose top Shapes' smooth top has already covered with a tile or
  a slope at j. Then the cell at j is not empty.
- A bare stud. Bare studs are on tops where the model does not go on up.
  At the plate's middle the model is absent from the cells or its edge
  is square to the studs (28,721 of 31,138 positions), or it fills too
  little of a wedge to bring the outline a quarter of a stud nearer
  (2,417).

The pass costs 42 to 587 ms a lay and changes nothing. Nothing was laid
otherwise, so there was nothing to pair, render or judge, and the
proof runs were not made. The probe case (`_wedges_over`: two tiers
turned 45 degrees in plan) was parse-checked and never run. Its turned
tiers' ledge is tiled by the smooth top, so by the finding above it
would fail.

The arm is not merged. Laying over the steps cannot follow a slanted
wall. Only the outermost parts of the stepped plate can, laid as wedges
of that same plate, which `Shapes`' `Plan._wedged` already does in
places. So the next round measures where `_wedged` leaves the
slanted-in-plan steps (15.7% of what is seen) to square 1 x 1s and
1 x 2s: its gain against `MIN_GAIN`, the colours the wedges are sold in,
the stitching and the bond. Then it lifts whichever of these holds back
the most.

### Proof

The thirty-seventh round's runs (`snot37`, 2026-12-01), all in
`bench/results/snot37-2026-12-01` (`FINDINGS.txt`), on round 36's study
of pre261's lays (`snot36`'s `study/base` and `quick/base_f2`); no lay,
no code:

- **The walls**: `walls_base.log` (`scripts/walls37.py`, per-face arrays
  in `walls/base/`), summed in `wallsum_base.txt`
  (`scripts/wallsum37.py`).
- **The seam's split**: `seamsplit_base.txt` (`scripts/seamsplit37.py`).

The thirty-sixth round's runs (`snot36`, 2026-12-01), all in
`bench/results/snot36-2026-12-01` (`FINDINGS.txt`), from locked
snapshots `snot36base` (pre261), `snot36a1` (`bd3701df`) and
`snot36a2` (`c0f7fdfc`):

- **The study**: `study/base` (pre261's lays, round 35's `quick/f1`),
  `judge_base_refusals.txt`; the band's split in `diag/band-base`,
  `diag/band-base.sum.txt`.
- **`bd3701df`**: `quick/f1` (pre261's Godot first; five models laid,
  the rest stopped), read with `scripts/bars.py f1`.
- **`c0f7fdfc`**, queued: the fourteen beside pre261 in both orders with
  faces (`quick/f2`, `quick/f2r`, `scripts/arm.sh`), the eight Brickify
  probes (`probes-f2/`), then the renders of each model laid otherwise
  from one tree, diffed (`rdiff-f2.txt`), the judge with each model's
  A/A on those that differ (`judge/jf2/`), and the study of its lays
  (`judge_f2_refusals.txt`, `diag/band-f2.sum.txt`)
  (`scripts/after.sh`). Read with `scripts/bars.py f2 f2r`.

The thirty-fifth round's runs (`snot35`, 2026-11-30), all in
`bench/results/snot35-2026-11-30` (`FINDINGS.txt`), from locked
snapshots: `snot35base` (pre261), `snot35f1` (`f4377b90`), and for the
profile `snot35parm` (round 34 merged up to pre261, with
`scripts/prof_arm.patch`) beside `snot35pbase` (pre261 with
`scripts/prof_base.patch`); the patches are not for merging. Queued at
the unit's bound with the box at a load of 100 to 160, none started:

- **The profile**: `quick/p1`, `quick/p1r` (`scripts/prof.sh`); read
  with `scripts/profcmp.py p1 p1r`.
- **The fourteen at 48 studs beside pre261**, both orders: `quick/f1`,
  `quick/f1r`, and the truck, bunny and figure again in `quick/f2`,
  `quick/f2r` (`scripts/proofs.sh`). `scripts/md5.py f1 f1r` checks
  each lay against round 34's, `scripts/cpu.py f1 f1r f2 f2r` the
  build's CPU.
- **Probes**: `probes_f1/`, from `snot35f1`; the Python suite in
  `minitest.log`.

The thirty-third round's runs (`snot33`, 2026-11-30), all in
`bench/results/snot33-2026-11-30`, from locked snapshots: `snot33base`
(round 32, `53b23c6a`), `snot33c1` to `snot33c5` (the arms), `snot33x4`
and `snot33x6` (`c4` and `c5` with `scripts/xtrace.patch` and
`scripts/xtrace5.patch`, which print each hole across shells that
refuses a cube; not for merging) and `snot33p` (the probes' tree).

- **The traces**: `diag/` (`scripts/trace.sh`, `scripts/xtrace.sh`).
- **The fourteen at 48 studs beside round 32** (`scripts/pair.sh`):
  `quick/c1` to `quick/c5` with `quick/base_*`, the arm's Godot first in
  `quick/c3r` and `quick/c5r`. `scripts/cpu.py` gives the build's CPU,
  `scripts/pairs.py` the joints, shares and pieces, and
  `scripts/outline.py` the holes against `quick/base_c5` and the
  twenty-fifth round's `quick/base2`.
- **Pictures**: `views/c5`, beside round 32's (`snot32`'s `views/b4`) in
  `side/c5`; the judge in `judge/c5`.
- **Probes**: `probes_p/`, from `snot33p`, with `brickify_probe`'s "the
  front row's tiles reach back over the core".

The thirty-second round's runs (`snot32`, 2026-11-30), all in
`bench/results/snot32-2026-11-30`, from locked snapshots: `snot32base`
(round 31, `99baa7a0`), `snot32b1` to `snot32b4` (the arms), `snot32d`
(the traces: round 31 with `scripts/diag.patch`, the plan's cut parts
kept for the map; not for merging) and `snot32p` (the probes' tree).

- **The five traced**: `diag/gaps_t0_*.log` (`scripts/trace5.sh`).
- **The fourteen at 48 studs beside round 31** (`scripts/pair.sh`):
  `quick/b1` to `quick/b4` with `quick/base_*`, the arm's Godot first in
  `quick/b4r`. `scripts/cpu.py` gives the build's CPU, `scripts/pairs.py`
  the joints, shares and pieces, `scripts/outline.py` the holes against
  `quick/base_b4` and the twenty-fifth round's `quick/base2`, and
  `scripts/unbricked.py` the bricks each model's lay took apart.
- **Pictures**: `views/b4`, beside round 31's (`snot31`'s `views/a5`) in
  `side/`; the judge in `judge/`.
- **Probes**: `probes_p/`, from `snot32p`, with `brickify_probe`'s "a plate
  beside a brick of another colour".

The thirty-first round's runs (`snot31`, 2026-11-30), all in
`bench/results/snot31-2026-11-30`, from locked snapshots: `snot31base`
(`pre261`), `snot31a1` to `snot31a5` (the arms) and `snot31d` (the ledges
laid a plate at a time, `BW_LEDGE_J`; not for merging).

- **The fourteen at 48 studs beside `pre261`** (`scripts/pair.sh`):
  `quick/a1` to `quick/a5` with `quick/base_*`, the arm's Godot first in
  `quick/a5`, `pre261`'s in `quick/a5b`; `quick/d2`, `quick/d4` the
  debug tree. `scripts/cpu.py` gives the build's CPU, `scripts/pairs.py`
  the joints, shares and pieces, `scripts/outline.py` the holes against
  `quick/base_a5` and the twenty-fifth round's `quick/base2`, and
  `scripts/holes.py` which part covered each cell an arm leaves bare.
- **The ledges' parts**: `scripts/ledges.py`, over each 33909's studs and
  its smooth half.
- **Pictures**: `views/a5`, beside `pre261`'s (round 29's `views/z`) in
  `side/`; the judge in `judge/`.
- **Probes**: `probes_a5/`, from `snot31a5`.

The thirtieth round's runs (`snot30`, 2026-11-29), all in
`bench/results/snot30-2026-11-29`, from locked snapshots: `snot30base`
(`pre261` with the bench's `cpu_ms`, `8b4da3bb`), `snot30r28` (round 28
with the same bench), `snot30l1`, `snot30l2`, `snot30l3`, `snot30l5`,
`snot30s1` and `snot30f` (the arms), and `snot30tr` (the plan traced).

- **The fourteen at 48 studs beside `pre261`** (`scripts/pair.sh`, each
  Godot under `/usr/bin/time`): `quick/l1`, `l2`, `l3`, `l5`, `s1`, `f1`,
  with the arm's Godot first in `quick/*b`, each with `base_*`.
  `scripts/cpu.py` gives the times, `scripts/pairs.py` the joints, shares
  in a part and pieces, and `outline.py` (round 21's) the holes against
  `quick/base_*` and the twenty-fifth round's `quick/base2`.
- **The time bar's proof**: `quick/r29` and `quick/r29b` (round 29 beside
  round 28, `scripts/timeproof.sh`).
- **The judge**: `judge/rescore_r29_z.txt`, round 29's verdicts re-scored
  with its lays.
- **Traces** (`diag/`): each FAIL's cells through the lay and the build
  (`gaps_g0_*`, `gaps_tr_*`), and `scripts/holes.py`, which names the part
  `pre261` covers each newly bare cell with.
- **Pictures** of the rejected arms' changed models (`views/l3`,
  `views/l5`), beside `pre261`'s (round 29's `views/z`) in `side/`.
- **The Python suite** on the tools: `minitest_base.log`.

The twenty-ninth round's runs (`snot29`, 2026-11-29), all in
`bench/results/snot29-2026-11-29`, from locked snapshots: `snot29z`
(`6613569b`, the arm), `snot29e` (the stand-in alone), `snot29k` (the
corner rule alone), `snot29h`, `snot29g` and `snot29c` (the rejected
corner rules), `snot29s` and `snot29i` (the shims with their timers),
`snot29d` and `snot29f` (traces) and `snot29base` (`pre261`, `1a3a1c05`).

- **The fourteen at 48 studs beside `pre261`** (`scripts/pair4.sh`, CPU
  seconds in each model's `cpu.txt`): `quick/z1` and `quick/z2` (each
  Godot first once), `quick/e1`, `quick/k1`, `quick/h1`, `quick/c1`,
  `quick/t1`, `quick/t2`, `quick/s1`, each with `base_*`.
  `scripts/cpu.py` gives the times, `scripts/pairs.py` and `scripts/vs.py`
  the bars, and `scripts/same.py` shows that `z` lays as the pictured runs.
  `outline.py` was run against `quick/base_*` and the twenty-fifth round's
  `quick/base2` (`judge/*/outline_*.txt`).
- **Pictures** (`views/e1`, `views/k1`, `views/z`; the models laid as
  round 28 linked from its `views/f`), judged in `judge/z_both.txt`,
  `judge/e1_both.txt` and `judge/k1_both.txt`, with the reruns in
  `judge/rr_*_both.txt`. Each changed model is shown beside `pre261` in
  `side/`.
- **Traces** (`diag/`): the toy car's plan by plate (`gaps_toycar_*`) and
  the sphere's seams (`seams2_*`).
- **Probes** (`probes_z/`, `probes_e1/`, the reruns in `rerun_z`,
  `rerun2_z` and `rerun2_base`) and **the Python suite** (`minitest_z.log`,
  `minitest_z2.log`).

The twenty-eighth round's runs (`snot28`, 2026-11-29), all in
`bench/results/snot28-2026-11-29`, from locked snapshots: `snot28f`
(`ee64e696`, `f`, the two rules), `snot28t2` and `snot28c1` (each rule
alone on `pre261`, `tie2.patch` and `car1.patch`), `snot28a1` (the tie
with its way out), `snot28e1` (the edge rule), `snot28lab` (round 27's
`lab3.patch` with the plan trace and the tie's halves by switch) and
`snot28base` (`pre261`, `2fe0f35b`).

- **The fourteen at 48 studs beside `pre261`** (`scripts/pair2.sh`):
  `quick/f`, `quick/t2`, `quick/c1`, `quick/a1`, with `base_*` beside each,
  `quick/f2` to `quick/f7` for the times (`quick/r1` with the arm's Godot
  started first, `scripts/pair2r.sh`; `quick/aa1` `pre261` beside itself);
  `scripts/pairs.py` says part for part whether two lay the same, with the
  times, ties, joints past load, share in a part and pieces, and
  `scripts/pooled2.py` each model's times over its pairs; `scripts/measure.sh f base_f` into
  `judge/f/`, and `outline.py` against `quick/base_*` and the twenty-fifth
  round's `quick/base2`.
- **The tie's halves** (`quick/hA` to `quick/hC`, `snot28lab`).
- **Pictures** (`views/f`: the fox, the figure, the toy car and the
  objaverse scene drawn; the rest `pre261`'s, as laid part for part), the
  judge in `judge/g_both.txt` (`judge/f_both.txt` judged the objaverse
  scene before it was drawn), each beside `pre261`'s in `sides/`.
- **Traces** (`diag/`): the toy car's plan by plate (`t_toy2`) and the
  sphere's seams (`seams_*`).
- **Probes** (`probes_f/`) and **the Python suite** (`minitest_f.log`).

The twenty-sixth round's runs (`snot26`, 2026-11-28; NO-GO), all in
`bench/results/snot26-2026-11-28`, from locked snapshots: `snot26f`
(`c6058f73`, `f`, the arm), `snot26a1` (`f0c32aa5`, the column ties
weighed from the room's studs), `snot26a3` (`f709faff`, the middles kept
for the model), `snot26t2` to `snot26t4` (the column traces), `snot26w1`
to `snot26w7` (the edge lay traced), `snot26r25` (`pre261`, `ad5eafdf`) and
`snot26old` (the old `pre261`, `6a27cc0e`).

- **The fourteen at 48 studs, three at a time** (`scripts/pair3.sh`: the
  old `pre261`, round 25's and the arm in one heavy job a model), in
  `quick/f`, `quick/a1` and `quick/a3` with `old_*` and `r25_*` beside each;
  `scripts/same.py` says part for part whether two lay the same,
  `scripts/times.py` and `scripts/pooled.py` the times; `scripts/measure.sh`
  into `judge/f/`, and `outline.py` against the twenty-fifth round's
  `quick/base2`.
- **Pictures:** none drawn, as `f` lays what `pre261` lays; each model
  beside the older `pre261`'s is the twenty-fifth round's `side/`.
- **Traces** (`diag/`): the edge lay by step (`w*`, `scripts/prof.py`), the
  fox's tie rounds (`t2_fox` to `t4_fox`), the outline's gaps
  (`gaps_*.log`, `scripts/gaps.sh`) and the sphere's seams (`seams_*`).
- **Probes** (`probes_f/`, `pair_probes/`) and **the Python suite**
  (`minitest_f.log`, `loop_f.log`, `loop_r25.log`).

The twenty-fifth round's runs (`snot25`, 2026-11-28; NO-GO), all in
`bench/results/snot25-2026-11-28`, from locked snapshots: `snot25c4`
(`06070999`, `c4`, which drew and judged its own pictures), `snot25c3`
(`4855c9ce`, the ties inside without the fixed rounds), `snot25t4` (the
traces) and `snot25b` (`pre261`, `e39a94a0`, with the bench's `under`, for
`quick/base2` and the same-moment pairs).

- **The fourteen at 48 studs** (`scripts/quick.sh`), measured by
  `scripts/measure.sh` into `judge/c4/` (`table4.txt`, `outline.txt`,
  `colour.txt`); `scripts/under.py base2 c3 c4` puts the parts outside,
  the joints past load, coverage and pieces side by side.
- **The same-moment pairs** (`scripts/pair.sh`, `quick/pa_c4` and
  `quick/pb_c4`, the fox again in `quick/pa_f2` and `quick/pb_f2`).
- **The renders and the judge** (`views/c4`, `judge/c4_both.txt`, every
  verdict in `judge/c4/judge_c4.json` and `judge/c42/judge_c42.json`),
  against the twenty-first round's pictures of `pre261`; each model's
  two views beside `pre261`'s in `side/` (`scripts/side.py`), the fox's
  chest beside the twenty-fourth round's in `side24/`.
- **Traces** (`quick/t2` to `quick/t7`): the fox's tie rounds and the
  joints each one ties.
- **Probes** (`probes_c4/`) and **the Python suite** (`minitest_c4.log`).

The twenty-fourth round's runs (`snot24`, 2026-11-28; NO-GO), all in
`bench/results/snot24-2026-11-28`, from locked snapshots: `snot24c`
(`e630d08b`, `b2`, which drew and judged its own pictures), `snot24e`
(`25abc82d`, `b3`), `snot24a` (`a732b54c`, the feature rule and the local
lay again alone), `snot24d` (`d9552c7b`, the fox's joint lay again timed),
`snot24t` (`e630d08b` with the joint trace and the `side` try) and
`snot24b` (`pre261`, `6ccdff8c`, for the same-moment pairs). `quick/base`
and `quick/a6` are the twenty-third round's, linked.

- **The fourteen at 48 studs** (`scripts/quick.sh`), measured by
  `scripts/measure.sh` into `judge/b2/` and `judge/b3/` (`table4.txt`,
  `outline.txt`, `colour.txt`, `bar.txt`).
- **The same-moment pairs** (`scripts/pair.sh`, `quick/pa_b2` and
  `quick/pb_b2`, `quick/pa_b3` and `quick/pb_b3`).
- **The renders and the judge** (`views/b2`, `views/b3` for the toy car,
  the truck and Smithsonian-2, `judge/b2_both.txt`, every verdict in
  `judge/b2/judge_b2.json` and `judge/b22/judge_b22.json`), against the
  twenty-first round's pictures of `pre261`.
- **Traces** (`diag/`): Smithsonian-2's joints and colour, the `side` try,
  the fox's joint lay again.
- **`brickify_probe`** (`probe1/`). The other probes and the Python suite
  were not run once the bars had failed.

The twenty-third round's runs (`snot23`, 2026-11-28; NO-GO), all in
`bench/results/snot23-2026-11-28`, from locked snapshots: `snot23a6`
(`0b3fc5a6`, `a6`, which drew and judged its own pictures), `snot23d1`
to `snot23d4` (`ced4d46f`, `ba85e9a7`, `1ec584f3`, `3e14f262`, the tries
above) and `snot23b` (`pre261`, `7333f35b`, for the same-moment pairs and
the reds read against `pre261`). `quick/base` is the twentieth round's,
linked.

- **The fourteen at 48 studs** (`scripts/quick.sh`, `scripts/round.sh`),
  measured by `scripts/measure.sh` into `judge/a6/` (`hold.txt`,
  `outline.txt`, `colour.txt`); `scripts/peek.py base a4 a6` puts the
  arms side by side.
- **The same-moment pairs** (`scripts/pair.sh`, `quick/pa_a6` and
  `quick/pb_a6`).
- **The renders and the judge** (`views/a6`, `judge/a6_both.txt`, every
  verdict in `judge/a6/judge_a6.json` and `judge/a62/judge_a62.json`),
  against the twenty-first round's pictures of `pre261`.
- **Probes** (`probes_a6/`, `probes2_a6/`: the thirteen of
  `scripts/probes.sh` and the four one hop from `Shapes.lay`), and the two
  reds again beside `pre261`'s (`again_bp/`, `again_cut/`).
- **The Python suite** (`minitest_a6.log`).

The twenty-second round's runs (`snot22`, 2026-11-28; NO-GO), all in
`bench/results/snot22-2026-11-28`, from locked snapshots: `snot22s`
(`6ec28195`, `a5`) and `snot22b` (`pre261`, `7333f35b`, for the
same-moment pairs). `quick/base` is the twentieth round's, linked.

- **The fourteen at 48 studs** (`scripts/quick.sh`), measured by
  `scripts/measure.sh` into `judge/a5/` (`table4.txt`, `outline.txt`,
  `hold.txt`).
- **The same-moment pairs** (`scripts/pair.sh`, `quick/pa_a5` and
  `quick/pb_a5`): both Godots in one queued job.
- **The renders and the judge** (`scripts/views_all.sh`,
  `scripts/judge_two.sh`; `views/a5`, `judge/a5_both.txt`, every verdict in
  `judge/a5/judge_a5.json` and `judge/a52/judge_a52.json`).
- **The traces** (`diag/`): one model at a time from the working tree with a
  watched box, for each of the tries above.
- Probes and the Python suite were started and stopped once the outline
  and the time had failed.

The twenty-first round's runs (`snot21`, 2026-11-28; NO-GO), all in
`bench/results/snot21-2026-11-28`, from locked snapshots: `snot21v`
(`a9f72e13`, the judge, which drew and judged every picture), `snot21a`
(`c31d5a24`, `a1`), `snot21b` (`1cfd21f9`, `a2`), `snot21c` (`265dfd8b`,
`a3`) and `snot21d` (`a87f9c31`, `a4`); `pre261` is the twentieth round's
`quick/base` (`7333f35b`), linked:

- **The fourteen at 48 studs** for each arm, each its own queued job
  (`scripts/quick.sh`), measured by `scripts/measure.sh` into `judge/*/`
  (`table4.txt`, `outline.txt`, `hold.txt`). Not laid at the same moment:
  times are not judged.
- **The renders,** `scripts/views_all.sh` and `scripts/view.sh`, one GPU
  call each (`views/base` with the models' own pictures, `views/a1`,
  `views/a3`, `views/a4`).
- **The judge,** `scripts/judge_two.sh` (`judge/aa_both.txt`,
  `judge/a1_both.txt`, `judge/a3_both.txt`, `judge/a4_both.txt`, every
  verdict in `judge/*/judge_*.json`).
- **The traces,** `quick/trace*` and `quick/watch*` (`SNOT20_TRACE`, and a
  watch on one cell taken out before `a3`).
- No probes or Python suite: a NO-GO round's code is not merged.

The twentieth round's runs (`snot20`, 2026-11-28; NO-GO), all in
`bench/results/snot20-2026-11-28`, from locked snapshots: `snot20a`
(`28ccb86f`, the round's code), `snot20b` (`pre261` with the bench's colour
measure, the bunny cap and the `bare` list, `7333f35b`) and `snot20t`
(`edb2973f`, the mirror's trace). `0eda0312` is `snot20a` with the hang
rule behind its switch and `_piece` remembering every cell of a large piece;
by reading, it lays the same parts with no switch set:

- **The fourteen at 48 studs** from `snot20b` (`quick/base`), and **the arms**
  on the nine with colour runs, each its own queued job
  (`scripts/quick.sh`): `s1` (`SNOT20_BUDGET=0`), `c2b`
  (`SNOT20_PLAN=column`), `s12`, `s1l` (`SNOT20_LAMBDA=0.1`), `s12k`
  (`SNOT20_K=0.01`) and `s12kl`. Judged by `scripts/judge.sh` into
  `judge/*/`; `scripts/table4.py` makes the table (`judge/table4.txt`),
  `scripts/budget.py` sets the budget's estimate beside each figure. Not
  laid at the same moment: times are not judged.
- **The trace,** `quick/trace` (`SNOT20_PLAN=none`, `SNOT20_TRACE`), its
  grid in `run.log`.
- **The renders,** `scripts/view.sh`, one GPU call each (`views/`).
- No probes or Python suite: a NO-GO round's code is not merged.

The nineteenth round's runs (`snot19`, 2026-11-27; NO-GO), all in
`bench/results/snot19-2026-11-28`, from locked snapshots: `snot19c2` (the
final, `04288612`) and `snot19b` (`pre261` at `b90d0236` with the bench's
colour measure, the bunny cap and the bench's `bare` list, `6bacd575`):

- **The fourteen at 48 studs,** each its own queued job (`scripts/quick.sh`,
  `quick/base`, `quick/c2` and `quick/c2o` for the objaverse scene), judged
  by `scripts/judge.sh` (`snot14`'s bar, hold and means, `snot17`'s colour
  and table, `snot18`'s `cmp.py`, this round's `outline.py`) into
  `judge/c2/`. Not laid at the same moment: times are not judged.
- **The arms,** `quick/c1` (`snot19c1`), and `t_noplan`, `t_sides`,
  `t_tol10`, `t_tol25`, `t_over`: toggles over the final, in `patches/`.
  `scripts/lost.py` counts what each arm stops turning, by the reason its
  cube was refused.
- **The renders,** `scripts/view.sh`, one GPU call each (`views/`), beside
  the seventeenth round's `base1-*`, the same builds part for part.
- No probes or Python suite: a NO-GO round's code is not merged.

The eighteenth round's runs (`snot18`, 2026-11-27; NO-GO), all in
`bench/results/snot18-2026-11-28`, from locked snapshots: `snot18f` (the
final, `0807ba7f`) and `snot18mb` (`pre261` at `5e8a9353` with the bench's
colour measure, `1fa79ca2`). `pre261`'s Brickify lays the same parts as at
`1391d3a0`, so `snot14`'s base arms still give the faces:

- **The fourteen at 48 studs,** both snapshots laid at the same moment in
  one queued job each (`scripts/pair.sh`, `quick/fb` and `quick/ff`), judged
  by `scripts/judge.sh` (`snot14`'s bar, hold and means, and `snot17`'s
  colour and table) into `judge/final/`. `scripts/cmp.py` sets each arm
  beside `pre261`.
- **The arms,** `quick/e1`, `e2`, `e12`, `a1`, `a2`, `b1`, `b2`, `d2n`,
  `d2s`: toggles over `28860fb6`, in `patches/`.
- **The probes,** from `snot18f`: the thirteen the seventeenth round ran
  and `brickify_ui_probe`, all with 0 FAIL (`probes/`). `bunny40.gd` laid
  the probe's bunny alone (`bunny40/`).
- **The renders,** `scripts/view.sh`, one GPU call each (`views/`).
- **The static checks and the Python suite** on the final (`logs/`): 2,409
  passed, 0 failed.

The seventeenth round's runs (`snot17`, 2026-11-27; held), all in
`bench/results/snot17-2026-11-27`, from a locked snapshot of each step.
`pre261` is `1391d3a0` with the bench's colour measure: `snot17mb`
(`d0141816` with `260286e1`'s corrected measure) for the final's table, and
`snot17base` (`d0141816`, the first measure) for the arms before it.
`snot14`'s base arms give the faces, with the same Brickify code:

- **The colour bar:** `table.py` (turned and upright shares, and turned)
  and `colour.py` on `quick.sh`'s runs, in `judge/*/table.txt` and
  `judge/*/colour.txt`; `who.py` names the parts over a cell.
- **Each step:** `quick/mb` (`pre261`, the corrected measure), `s3` (the
  final, snapshot `snot17s3`, the same tree as `64d0d55c` but for
  comments), `s2b`, `s1`, `r1`, `c4`, `c2`, `c1a` and `c1b`, `alla` and
  `allb`, and `f16`. Each is judged by `judge.sh`: `snot14`'s bar, hold
  and means, and the colour bar (`judge/*/`).
- **The probes the sixteenth round ran,** from `snot17c4` (the fringe rule
  with each place's colour): twelve with 0 FAIL, and `brickify_probe`
  with 1, the bunny's cap (`probes1/`). They were not run on the final.
  `bunny40.gd` laid the probe's bunny alone in each snapshot (`bunny40/`).
- **The static checks and the Python suite** on the final (`statics3/`).

The sixteenth round's runs (`snot16`, 2026-11-27), all in
`bench/results/snot16-2026-11-27`, from the locked snapshot `snot16f`
(`d98d360e`) against `snot16base` (`pre261` at `dc345ed8`; `snot14`'s base
arms for the faces, the same Brickify code):

- **The count:** `seambands.sh` and `bandwhy.sh` on the thirteenth round's
  study of `pre261` (`diag/m1`, `diag/m2`, `diag/w1`, `diag/b1`);
  `maps.sh` drew the bands and seams red (`pics/base/`, `pics/f1/`).
- **Each step:** `quick.sh` laid the fourteen from a snapshot of each
  (`quick/q1` over and under, `q2` and beside, `q3` on a deep core, `q4`
  without under), `cmp.py` and `nets.py` set them beside `pre261`.
- **The fourteen:** `quick/f1` from `snot16f`; `judge.sh` ran snot8's bar,
  hold and means (`judge/f1/`), `causes.sh` and `fine.py` the reasons
  (`judge/f1/fine.txt`); `views.sh` and `fronts.sh` the renders
  (`views/`); `pairs.sh` the same-moment pairs (`pairs1/`, `pairs2/`).
- **The probes the fifteenth round ran,** from `snot16f`, 0 FAIL
  (`probes1/`); the static checks and the Python suite (`statics/`).

The fifteenth round's runs (`snot15`, 2026-11-27; held), all in
`bench/results/snot15-2026-11-27`, from the locked snapshot `snot15snap`
(`a3573753`, docs `5db45184`) against `pre261` at `c91875ee` (`snot14`'s
base arms for the faces, the same Brickify code):

- **Wall by wall:** `stand.py` and `stand2.py` on `snot14`'s build and each
  step after it (`diag/stand1.txt`, `quick/q*/stand.txt`); `quick.sh`
  laid each step (`quick/q1` to `q8`, `shas.txt`, `wip-commits.txt`,
  `tried-*.patch`), `fine_bar.py` set them side by side
  (`judge/steps.txt`).
- **The fourteen:** `quick/q8` and snot8's judge (`quick/q8/judge/`);
  `causes.sh` and `views2.sh` the pictures (`pics/`, `views/`; the legs
  close are `pics/fox-legs.png`, cut from `views/*-fox_front.png`);
  `pairs.sh` the same-moment pairs (`pairs1/`, `pairs2/`). `snot14`'s
  judged arms, the first commit alone and its final snapshot, are copied
  into `snot14/`.
- **The probes the fourteenth round ran,** from `snot15snap`, 0 FAIL
  (`probes1/`); the Python suite on `5db45184`, 2,401 passed
  (`statics/`).

The fourteenth round's runs (`snot13`, 2026-11-27), all in
`bench/results/snot13-2026-11-27`, from the locked snapshot `snot13snap3`
(`a2213a0d`) against `snot13base` (`pre261` at `3c264d6f`):

- **The count:** the thirteenth round's study of today's `pre261` (the
  same Brickify code, its `judge/after-fine.txt`); `seam2.py` split the
  seam (`diag/seam2-*.txt`, `diag/seam3-*.txt` after); `thick.py` measured
  the thin walls (`diag/thick-*.txt`); `build.gd` in a tree that logs the
  plates given back by row (`diag/d1-*` to `d5-*`) and each variant tried
  (`diag/d6-*` to `d10-*`, `b1-*` the teapot on `pre261`).
- **The ship's hull:** `hull.gd` laid `shapes_probe`'s hull alone and
  listed its collisions.
- **The fourteen:** `bench.sh` laid both arms of each set at once
  (`bench1/`, the first change alone); `bench2.sh` laid this round's arms
  against `bench1`'s `pre261` arms (`bench2/`, then `bench3/` from the
  final snapshot, the same parts on every model) and ran snot8's judge
  (`bench3/judge/`); `study.sh` and `fine.py` the reasons
  (`judge/base-fine.txt`, `judge/final-fine.txt`); `causemap.py` and
  `rowpic.py` drew the pictures (`pics/`); `pairs.sh` laid the
  same-moment pairs (`pairs3/`, `pairs4/`).
- **The probes the thirteenth round ran,** from `snot13snap3`, 0 FAIL:
  brickify 84, bond 16, side studs 25, snot 11, shapes 84, buy 25, worker
  12, techniques 116, face 30, balance 58, stabletruth 12, stability 9
  (its first run timed Orthanc's check at 4.3 times its build at a load of
  53 on 24 cores, the second 2.37), Brickify's dialog (`probes3/`).

The thirteenth round's runs (`snot12`, 2026-11-27), all in
`bench/results/snot12-2026-11-27`, from the locked snapshot `snot12snap`
(`ddd21f6b`) against `snot12base` (`pre261` at `0d060bc5`):

- **The count:** the twelfth round's study of today's `pre261` (the same
  Brickify code), `fine.py` per reason (`judge/count-fine.txt`); `thick.py`
  measured each steep face's wall (`diag/thick-*.txt`); `slicepic.py` drew
  the slice from `grid12.gd`'s grid.
- **Smithsonian-1:** its build logged each group's every lay
  (`diag/s1log.log` with three lays, `diag/r8s1.log` with eight).
- **The figure's arms:** `one.sh` laid it without `Plan._stands`
  (`one/charx`: 9 joints past load) and with it (`one/x2character`).
- **The fourteen:** `bench.sh` laid both arms of each set at once and ran
  snot8's judge (`bench1/judge/`); `study.sh` and `fine.py` the reasons
  after (`judge/after-fine.txt`); `lostturn.py`, `lostx.py` and `region.py`
  found the milk truck's wheels; `pairs.sh` laid the same-moment pairs
  (`time1/`, `time2/` the temple, `time3/` the milk truck and the fox).
- **The probes the twelfth round ran,** from `snot12snap`, 0 FAIL:
  brickify 84, bond 16, side studs 25, snot 11, shapes 84, buy 25, worker
  12, techniques 116, face 30, balance 58, stabletruth 12, Brickify's
  dialog 21, stability 9 (`probes1/`).

The twelfth round's runs (`snot11b`, 2026-11-27), all in
`bench/results/snot11-2026-11-27`, from the locked snapshot `snot11bsnap3`
(`117148b4`) against `snot11bbase` (`pre261` at `87461726`):

- **The count:** `study11.py` read both arms of the bench (`study/pre261`,
  `study/new3`), `refusals.py` and `coarse.py` made the tables
  (`judge/*-refusals.txt`, `judge/*-coarse-md.txt`), `moved.py` split
  "past the model" (`judge/moved.txt`) and `cubepic.py` drew the refused
  cubes (`pics/`).
- **The teapot's time and the Bell X-1's joint:** `left11.gd` named what
  the teapot's mend took out (`diag/left-new.log`); `build.gd` laid each
  variant of the table (`diag/var1-*`, `diag/var2-1`, `diag/bx1-*`).
- **The fourteen:** `bench.sh` laid both arms of each set at once and ran
  snot8's judge (`bench3/judge/`); `pairs.sh` laid the same-moment pairs
  (`time4/`, `time5/`). The first change's bench is `bench1/`, the second's
  `bench2/`.
- **The probes snot10 ran, and `brickify_ui_probe`,** from `snot11bsnap3`,
  0 FAIL: brickify 84, bond 16, side studs 25, snot 11, shapes 84, buy 25,
  worker 12, techniques 116, face 30, balance 58, stabletruth 12, Brickify's
  dialog 21, stability 9 (`probes3/`, `probes3b/`, `probes3c/`). Stability
  missed one timing check on 3 of its 6 runs here: checking 800 bricks took
  3.1, 3.7 and 4.1 times as long as building them, where it must stay under
  3 (1.69 to 2.24 on the other three). On `pre261`, run beside it, the same
  check passed all 5 runs (1.73 to 2.88). It times only `BrickWorld`, the
  `Builder` and `Stability`, none of which this round changes.

The eleventh round's runs (`snot10`, 2026-11-26), all in
`bench/results/snot10-2026-11-26`, from the locked snapshot `snot10snap`
(`1b686982`) against `snot10base` (`pre261` at `9d63bb90`):

- **The causes:** `diag10.gd` on the Bell X-1 and the temple (`diag/base-*`,
  `k1`, `st-*`), and `build.gd` on each variant of the table (`diag/v*`,
  `t1-*`; `sphere.gd` on the hollow sphere, `diag/sp-*`).
- **The fourteen:** `bench2.sh` laid both arms of each set at once and ran
  snot8's judge (`judge2/bar-*`, `hold-*`, `means-*`, `why.txt`);
  `pairs.sh` laid the same-moment time pairs (`judge2/times-*`).
- **The probes snot8 ran,** from `snot10snap`, 0 FAIL: brickify 84,
  bond 16, side studs 25, snot 11, shapes 84, buy 25, worker 12, techniques
  116, face 30, stability 9, balance 58, stabletruth 12 (`probes2/`).

The tenth round's runs (`snot9`, 2026-11-26), all in
`bench/results/snot9-2026-11-26`:

- **The count:** `study9.py` read the ninth round's runs from `snot8final`
  (`study/pre261`, one file per model). `refusals.py` and `coarse.py` made
  the tables, and `causemap.py` made the pictures.
- **The cause:** `relay.gd` built the temple and the Bell X-1 with the bond,
  near and turning each switched off in turn, and `build.gd` built them with
  and without each variant of the patch (`diag/`).
- **No probe was run.** Nothing in the app changed.

The ninth round's runs (`snot8`, 2026-11-26), every one from the locked
snapshot `snot8final` at `9d5fa9b4`:

- `brickify_probe` (headless): all 84 pass. The turned block at 24 studs
  99.2% in a part (`snot7` 96.5%, a FAIL); every other model in it as much
  as on `snot7` or more (the forty-stud bunny 99.1%, `snot7` 98.8%).
- `bond_probe` 16, `side_studs_probe` 25, `snot_probe` 11, `shapes_probe`
  84, `brickify_buy_probe` 25, `brickify_worker_probe` 12,
  `techniques_probe` 116, `face_probe` 30, `stability_probe` 9,
  `balance_probe` and `stabletruth_probe`: all pass. `brickify_ui_probe` on
  the GPU: all 21 pass.
- `tools/release/ci_gate.sh`: passes (python 2,359 passed, 75 skipped;
  `test_insights` once `api/_insights_names.js` knew `bond_probe`);
  `tools/site_lang.py --check`: 84 pages in 3 languages.
- The fourteen and the time pairs, above; `snot_gaps.gd -- block:24` on
  the turned block before and after the stud tops' fix in `diag/`.

The sixth round's runs (`snot85`, 2026-10-21, `f209a60a`, and again after the
armadillo's joint at `95d179ba`):

- With the patch (`snot86`, 2026-10-22): `brickify_probe` 84 of 84 and
  `brickify_buy_probe` 25, all pass. Bob, the Stanford bunny and 3DBenchy at
  24 and 48 studs lay the same parts, in the same share of the model, as at
  `95d179ba` (nothing past its load, nothing patched), and laid beside m137
  at once take 0.99 to 1.20 times its time (Bob at 48 0.99, the bunny at 48
  1.11, 3DBenchy at 48 0.85). The figure at 48 studs and the armadillo at
  24 and 48, above.
- At `95d179ba`: `brickify_probe` 84 of 84 (the blue bunny 97.8% in a part),
  `brickify_buy_probe` 25 and `--steps-only` at 48 studs 6 (58, 115 and 77
  steps, every partial build standing), `brickify_ui_probe` on the GPU 21,
  and the three browser flows on a local export 14, 14 and 17: all pass. Bob,
  the Stanford bunny and 3DBenchy at 24 and 48 studs lay the same parts as at
  `f209a60a` (no joint past its load, so nothing is laid again); the
  armadillo at 24 studs has none past its load (above). `snot_probe`,
  `shapes_probe`, `balance_probe` and `stability_probe` do not lay through
  `Brickify.build` and were not run again.

- `brickify_probe` (headless): all 84 pass. The blue bunny at 20 studs, one
  colour, 97.8% in a part (the fifth round 96.6%, m137 98.7%), 548 parts, 4
  mended; the bunny at 28 studs 98.3%; the forty-stud bunny 98.8%, 2,333
  parts, 475 on their sides (upright 53), 172 of 202 steep cubes turned, 1.09
  times m137's 2,143; the sphere 1,964 parts (1.01 times m137's 1,948), 516
  on their sides; every one of 2,173 slopes sold in its colour; every stitch
  ends in its rounds, the forty-stud bunny's in 17 (the fifth round 34).
- `brickify_buy_probe` (headless): all 25 pass; the bunny 41 steps from 42
  courses, 14 panels built on the side, none held by nothing. With
  `--steps-only` on Bob, the Stanford bunny and 3DBenchy at 48 studs: 58, 115
  and 77 steps, 81, 148 and 34 panels built on the side, every partial build
  standing (the fifth round 58, 110 and 68; 79, 136 and 18).
- `snot_probe` (11), `shapes_probe` (78), `balance_probe` (46) and
  `stability_probe` (9): all pass. One earlier `stability_probe` run in this
  round, at a load near 14, failed one timing ratio (Orthanc's check 3.0
  times its build, at most 2.7; 2.83 in the run that passed); the change does
  not touch what it times.
- `brickify_ui_probe` in a window on the GPU: all 21 pass; the bunny lands
  as 1,375 parts with 29 panels.
- In a browser, on a local export (`tools/export.sh web`,
  `tools/web/serve.py build/web 8972 --parts assets/generated/parts`):
  `brickify_flow.mjs` (the bunny: 1,385 parts, 29 side panels, its booklet 59
  pages for its 56 steps), the same with the fox at 24 studs (245 parts, "on
  a stand"), and `mesh_formats_flow.mjs`: 14, 14 and 17 checks, all pass. Not
  run against a preview.
- `featuremap affected --since 44fde7cd` names no feature; the recipe and
  `snot_gaps.gd` are in `.claude/skills/verify/features/brickify.md`.

The fifth round's runs (`snot84`, 2026-10-21, `7ca53c1e`), on the branch's last code:

- `brickify_probe` (headless): 83 of 84. The blue bunny at 20 studs, one
  colour, has 96.6% of it in a part, 4 parts mended out (m137 98.7%, none
  mended): FAIL. The sphere has 499 parts on their sides (upright 44), 166
  of 168 steep cubes turned, 1,986 parts (+25.0% on upright, 1.02 times
  m137's 1,948); the forty-stud bunny 445 (53), 156 of 173, 2,250 (+15.8%,
  1.05 times m137's 2,143); each 98.6% or more in a part; the bunny at 28
  studs 98.0%. The same probe on m137, the same night: 84 of 84.
- `brickify_buy_probe` (headless): all pass; the bunny 43 steps from 45
  courses, 11 panels built on the side. With `--steps-only` on Bob, the
  Stanford bunny and 3DBenchy at 48 studs: 58, 110 and 68 steps, 79, 136
  and 18 panels built on the side, every partial build standing (the fourth
  round 57, 111 and 77; 59, 131 and 16).
- `snot_probe` (11), `shapes_probe` (78), `balance_probe` (46) and
  `stability_probe` (9): all pass.
- Not run, the branch not being ready: `brickify_ui_probe` on the GPU and
  the `brickify`, `brickify_fox` and `mesh_formats` browser flows. The
  change is in the shells' plan only; the fourth round ran them on the
  code before it.
- `featuremap affected --since 401e5af2` names `lib:brickify`.

The fourth round's runs (`snot82`, 2026-10-21), on the branch's last code:

- `brickify_probe` (headless): all 84 pass. The sphere at 24 studs has 386
  parts on their sides (upright 44) in 15.3% more parts than upright (held
  to 25%), the forty-stud bunny 420 (53) in 13.5% more (held to 15%), each
  99.0% and 98.8% in a part; the turned block's sides still slopes facing
  out; unit 3's bond checks as before.
- `brickify_buy_probe` (headless): all pass; the bunny at 24 studs has every
  part a step and none held by nothing (0, where before the shell was pruned
  again it had 4), every partial build standing, and the fox's. With
  `--steps-only` on Bob, the Stanford bunny and 3DBenchy at 48 studs: 57,
  111 and 77 steps, 59, 131 and 16 panels built on the side, every partial
  build standing.
- `brickify_ui_probe` in a window on the GPU: all 21 pass; the bunny lands
  as 1,367 parts with 28 panels, 59 steps.
- `snot_probe`, `balance_probe` and `shapes_probe`: all pass.
  `stability_probe` passes; in two runs before it, at a higher load, one of
  its timing ratios failed each time, a different one (Orthanc's check 3.8
  times its build, then 800 bricks' 3.2 times), and m137 passed between
  them. The branch does not touch what they time (`stability.gd`,
  `assistant.gd` and `balance.gd` are m137's).
- In a browser, on a local export (`tools/export.sh web`,
  `tools/web/serve.py build/web 8971 --parts assets/generated/parts`):
  `brickify_flow.mjs` (the bunny: 1,242 parts, 23 side panels, its booklet
  51 pages for its 53 steps), the same with the fox at 24 studs (245 parts,
  "on a stand"), and `mesh_formats_flow.mjs`: all pass. Not run against a
  preview.
- `featuremap affected` names `lib:brickify` and the bench; `brickify_bench.py`
  compiles, and its new measures ran on every run above.

The second round's runs (`b63bcf8`): `brickify_probe` 84 of 84, the
forty-stud bunny 2,143 parts and 286 on their sides; `shapes_probe` 78;
`brickify_ui_probe` (GPU) 14, the bunny 1,266 parts; `quit_probe
--only=brickify` gone 0.5 s after the window closed.

- `brickify_probe` (headless): all 84 checks pass, in a new section
  "steep sides on their sides": the sphere at 24 studs with 416 parts on
  their sides (upright 44), 112 of its 168 steep cubes turned, in 22.6% more
  parts, held to 25% as the most a model turns; the forty-stud bunny 286 on
  their sides (53), 90 of 173 cubes, 10.4% more parts, 99.2% of it in a
  part; a block turned 30 degrees about its up, 357 on their sides (81),
  with slopes, curved slopes and cheese slopes facing out, 98.2% of it in a
  part (upright, 100%). Unit 3's bond checks are run on the sphere and the
  bunny laid upright, as they were made (the bunny's hidden core 242 bricks
  and 98 plates; with its sides turned, 256 and 171: behind a turned cube
  the core's courses of three plates meet the cubes' five); the 65 degree
  ledge is laid upright (turned, the plateau's sheer end is a cube on its
  side where the slopes stood); every one of 2,167 slopes laid is sold in
  its colour.
- `shapes_probe`: all 78 pass; a design's shapes keep their shells as they
  were.
- `brickify_ui_probe` in a window on the GPU: all 14 pass; the bunny lands
  as 1,266 parts (1,214 before) and the hollow sphere as 1,226.
- `quit_probe --only=brickify`: the app gone 1.8 s after the window closed
  while measuring (at most 8 s); the cubes and the rays across ask the stop
  every 4,096 triangles, the shells every 8, and the shells' lay between each.
- `featuremap affected --since d24d4d6` names `lib:brickify` and the bench
  (`brickify_bench.py faces`, run on both runs above; `pyright` no errors).
  `shapes.gd` is the assistant's too: `shapes_probe` above.
- `tools/web/brickify_flow.mjs` (`brickify`, `brickify_fox` in the preview
  checks) needs a preview, and was not run.

### What is left

After the seventeenth round (2026-11-27, held, so `pre261`'s figures stand):

- **Turned parts in another colour: 3.60% of the face they cover, against
  1.84% for upright parts** (the milk truck 5.5% against 0.7%). The held
  `snot17` (`64d0d55c`) brings turned parts to 0.24%, below upright parts
  on every model, by leaving each lane with a second colour at its face
  studs up. Turned goes from 49.8% to 44.8%. It misses on parts: a split
  lane is a column one stud wide, laid in narrow plates (the milk truck
  1.155 times `pre261`'s parts, the forty-stud bunny two over its cap).
  The next step is to lay the split lanes of a cube together with the
  core around them: two split lanes side by side as one, as a refused
  cube is laid, and a lone split lane bonded into the core behind it.
  Then judge the truck front and Bob's beak on renders.
- **The lead looked at `5f63d4de`'s truck front** (the round's first
  candidate, 2.37% off by the old measure): its left mirror is still the
  cab's dark green where `pre261` lays it grey and black. A colour share
  that falls is not enough; the renders of every touched model are judged
  before a GO.

After the sixteenth round (2026-11-27, held, so `pre261`'s figures stand):

- **The band over a turned side, 2.9% (Bob 9.4%),** turned by the held
  `snot16` (5.6% bands left over the fourteen) but in the turned side's
  colour where the band crosses a change of colour. It needs the colour
  kept: a fringe asked only where its outer face is its turned cube's
  colour, or a shell row that stops where the model's colour changes and
  leaves the rest stacked. Then judge it again on Bob's beak and the milk
  truck's mirror and grille first.
- **The band under a turned side, 2.7%.** The cube under, turned with the
  side, takes the core out from under what stands over it: the figure's
  head hung on single studs. Turned, it needs the plates over it held
  across the turned cube's top (a plate bridging both sides of the chest),
  or the side's lowest row hung from the core above rather than standing.
- **The seam, 7.5%:** inside the turned cube 2.1 points, the judge cutting
  a cube across 2.0, a turned side's edge past the cube beside it 1.8.
- **Too thin, 8.7%.** With the held change 1.4 points of it move to the
  fringe beside a turned cube, asked and refused, the walls still stacked.

After the fifteenth round (2026-11-27, held):

- **The seam, 7.5%, and the bands between phases, 7.2%,** in cubes
  already turned, are now the larger lever: thin walls Brickify can turn
  without standing out past the model came to 0.2 points.
- **Thin walls, 8.7%,** stay stacked. Turning one needs a foot that leaves
  no slot (a tile or a jumper under the shell where the plate under it
  keeps its studs) and a way to keep a round wall round.

After the fourteenth round (2026-11-27):

- **Too thin, 8.7%.** Walls under a stud and a half have no core behind a
  turned face. A builder turns them with bricks studded on both sides
  (47905) or builds the wall itself on its side; Brickify lays neither.
- **The rest of the seam, 7.5%.** 3.4 points are a part of the cube above,
  below or beside reaching nearer the face than the turned cube's own
  shell, 2.0 the judge counting a cube cut a stud across in both halves,
  and 2.1 still upright inside the turned cube (`diag/seam3-*.txt`).
- **A shell's first course of bricks.** A row between side studs that is a
  brick, three layers deep, is still laid alone and given back. Pairing
  those in bricks two rows tall turned no more cubes and cost the teapot
  0.8 points in a part with 12 parts mended (`diag/d6-*`).
- **Holes the holes rule lets through.** A cube kept with under a fifth of
  its plates neither covered nor given back leaves them out: the Bell X-1
  is 0.4 points less in a part (97.2%). Laying those plates in the shell,
  rather than refusing the cube, is not tried.

After the thirteenth round (2026-11-27):

- **Too thin, still 8.6%.** Walls under a stud thick (the toy car's fins,
  the Bell X-1's edges) have no core behind a turned face. They would need
  bricks with studs on both sides (47905) or a tile on a side-stud brick
  in the wall itself. Walls 1 to 1.5 studs thick (59% of the fox's thin
  faces) gain nothing here; why no cube cut across is kept there was not
  looked at.
- **A seam, 8.6%.** In a turned cube, the part nearest the face is
  upright: the shell's plates 0, 1 and 4 at its ends, and on the toy car
  tiles of the shells beside it at the corners (`diag/seam-*.txt`).
- **The milk truck's wheels.** A shell cut a stud across lies a stud
  inside a wheel's outer face, where `pre261` laid a tile on its side on
  the face itself. A shell cut across should keep the model's outermost
  stud, or not be laid where tiles already turn both faces.
- **What the judge counts in a turned cube.** A cube cut a stud across
  marks both cubes of the first cut, so a wall's inner face counts as "in
  a turned cube" (3DBenchy +5.8 points there).

After the twelfth round (2026-11-27):

- **The rest of "past the model", 3.4%.** About half is a slab of the
  model past the cube, which is right to refuse as it is laid today. A
  builder would turn the slab's own cube instead, or lay the two as one
  shell two cubes deep (`CUBE_DEEP`) even where the cube past has too
  little surface of its own to ask for it.
- **Where the newly asked cubes stop.** A band between phases (+1.0), a
  cap or cover (+0.7) and too little core behind (+0.5) now hold most of
  what "past the model" gave up.
- **Parts running into a sliver's.** Keeping the air round a sliver ended
  the teapot's mend. Spot's mend still takes out one part, and its check
  runs twice (1.23 times `pre261`'s time).
- **Smithsonian-1** turns 6 more cubes but the judge counts 5 points fewer
  faces turned, with 4 parts mended against 1.

After the eleventh round (2026-11-26):

- **The temple's turned build.** The cuts after the stitch take out about
  2.2 points that the mend would tie back (97.93% kept, 95.69% cut). Before
  its turned build can be kept, those cuts need to keep what the mend can
  hold, as bricks standing on the ground, without the time and the hollow
  sphere's 16 parts that keeping every cut costs.
- **The temple's moon on a stick** (about 470 cells) is left out by every
  build, turned or studs up.
- **The stitch's time.** Given every piece a shell cuts off, the stitch
  makes Smithsonian-1 and Spot take 1.4 times as long. Telling beforehand
  which of those pieces it cannot join might win that time back (not
  tried).
- **What the judge calls turned.** It counts the part nearest a steep face.
  A core piece kept beside a turned one can lower the count with no change
  in what is turned, as on seven models this round.

After the tenth round (2026-11-26), nothing changed. These are the steep
faces still stacked, by cause (mean of the fourteen at 48 studs), with what
would move each:

- **The whole laid again, 13.0%.** The cells a turned build leaves unfilled
  beside its cubes. On the Bell X-1 that is 83 cells (2.6%) within a stud and
  two plates of a turned cube, after its regions were patched. They would be
  filled in the cubes' own lay, the shells' trial lay, rather than by laying
  anything again. This is the same root as the turned block's last 27
  plates.
- **The cube rule's five tests, 23.4% together:**
  - past the model, 6.2%;
  - a band between phases, 5.8%;
  - a cap or cover, 4.6%;
  - leaning too far, 4.2%;
  - too little core behind, 2.7%.
- **Too thin, 9.3%.** 3DBenchy is 40% and the character 20%. The seventh
  round's lever for walls stands.
- **In a turned cube, nearest part upright, 6.8%.** These are shells' ends
  and seams.

After the ninth round (2026-11-26): the core a stud deep is the default,
44.8% of the fourteen's steep faces turned at 48 studs (39.6% on `pre261`)
and 6.7% nearer than studs up (5.6%), every guardrail held. Still far from
80% and 30%; the levers named after the seventh round stand (3DBenchy's
walls, a side's lean laid nearer). Besides:

- **Smithsonian-1's share in a part** went from 99.0% to 97.4%, the nearest
  of the fourteen to its 97%; `snot_gaps.gd` would say where.
- **The turned block's last 27 plates** (0.4%) are its shells' own plates
  that their trial lay left with no part (the two shells 95% and 96%
  covered in it), not taken up here.

After the eighth round (2026-11-26): Balance weighs side studs by the rule
for top studs (a headlight's was the one it misread), and the core a stud
deep still fails the fox's joint and the figure's hands, both read right.
What would let it hold, its own unit:

- **A bond across the thinner core**: where a shell's core is a stud deep, a
  brick or plate laid across the plane where it meets the body (the fox's
  piece of 181 parts has one stud across it), and the hand's front not
  turned where nothing would then run from the arm into it; or a prop for a
  joint past its load that takes side studs as well as those pointing up.

After the seventh round (2026-11-23), not met: 45.9% of the three's steep
faces turned at 48 studs against 80%, 7.1% nearer than studs up against 30%,
and no lever that turns more holds both its guardrails and the other eleven
models. What would move it, each its own unit:

- **3DBenchy's walls**: 57% of its steep faces, and the 80% needs them. A
  column of 47905 on a wall's middle line with plates on their sides on both
  faces, and the cubes cut again a stud across.
- **A Balance that sees side studs**: a core a stud deep turns more on all
  fourteen (44.9%) but leaves joints past their load as Balance weighs them
  now, with the side studs left out. (The eighth round: it did see them;
  the joints are real.)
- **A side's lean laid nearer**: every steep face turned as well as a top is
  23.1% nearer, short of 30%; slopes on their sides along a shell's rows and
  across its depths would take the error itself down.

After the sixth round:

- **The bar, by far**: 46% of the steep faces turned at 48 studs against 80%,
  7.2% nearer than studs up against 30%. From 60 degrees, 52% and 8.6%; what
  holds it back is the blue bunny at 20 studs (96.2% in a part) and Bob at 48
  studs (1.16 times m137's parts). The blue bunny's loss from 60 is where two
  shells meet at a corner: a column a stud wide between them, beside nothing
  of the core but a tile under one, which no plate across can join and which
  neither shell's frame holds. A shell that runs on round the corner, its
  lanes turning with the side, would take it.
- **Its margin is narrow**: the blue bunny at 20 studs is 97.8% in a part from
  65 degrees, 96.6% from 63. `snot_gaps.gd` says where any model's is lost.
- **Where the steep faces are left upright** at 48 studs, by the reasons of
  the cubes holding them (each smooth arm's `cubes_why`, every cut): on Bob
  77% and on the bunny 64% are in a cube of a later cut that a shell before
  has plates of (`shelled`): the bands. Their shells come out a staircase of
  rows two and a half plates tall; a part that ends on a plate (a jumper on
  its side, a headlight brick's half-plate offset) would let a band be laid
  flush. On 3DBenchy 67% are in a cube with no core three studs behind it
  (`backed`): its walls.
- **Nearer the model**: at 48 studs the turned steep faces stand 31° from the
  model (Bob 31.4°, the bunny 30.9°) and those left upright 45° to 47°, where
  the studs-up build is 40° to 43° over all. Every steep face turned at 31°
  would be a quarter nearer than studs up; the bar's 30% also wants the turned
  surface itself nearer, about 28°. Turning more moves the error little (the
  bands: 5 points more turned, no nearer). A third of the turned faces are nearest
  the side of a plate on its side, the shell's own steps (the fourth round's
  finding): slopes on their sides along both the lanes and the rows, and
  across the shells' depths, are what would take the error down.
- **The bands**, **3DBenchy's walls** and **studs down**, as the fifth round
  left them: a part a row tall that ends on a plate; 47905 on a wall's middle
  line; brackets two turns from the core.

After the fifth round, by what each would turn:

- **What a shell leaves out.** Turning from 60 degrees is ready but for it:
  51% at 48 studs and 6.8% nearer, held back by the probe's bunny at 28
  studs, 96.4% in a part. Where a shell's parts cover 60% to 99% of its
  plates, the rest is no one's; laid by the core where that cannot run into
  the shell's studs, or by the shell's own plan again, it would take this
  step and the bands with it (58%).
- **The bands** need a part a row tall that ends on a plate: a 1 x 2 jumper
  turned on its side, or a headlight brick's half-plate offset.
- **3DBenchy's walls** (19%): 59% of its steep faces lie in no cube facing
  out, two in five of those in a cube whose two faces cancel (a wall two
  studs thick or less), and where its cubes do face out, most are refused
  for having no core three studs behind them (`backed`). A wall laid on its
  side from SNOT bricks with studs both ways (47905) on its middle line is
  what would reach them.
- **Studs down**, as the fourth round left it.

After the fourth round:

- **The bar, by far.** 42% of the steep faces turned at 48 studs against 80%,
  and 5.6% nearer than studs up against 30%. Of the steep faces left
  upright in a cube facing out, on Bob 39% and on the bunny 22% lie where
  every phase's cube overlaps a shell already laid at another (a band of
  one to four plates between two shells whose courses do not line up);
  then model further out than the cube in some plate (`beyond`), 19% and
  11% more, and the core too shallow behind (`backed`), 10% on the bunny
  (each smooth arm's `cubes_why`). Refused only where a shell has the
  cube's model plates, not its air, a point more (43%). Shells that run
  across phases, a row's height at a time, are what would reach the bands.
  On 3DBenchy, walls a stud or two thick: a shell there needs no core
  behind it, held through the wall, which no rule here lays.
- **Turned, the error is the shell's own steps.** A third of the turned
  faces are nearest the side of a plate on its side, at 66°. Slopes on their
  side fall along the shell's lanes or rows only; a shell that runs across
  depths, and corner and wedge slopes on their sides, are still the next
  steps.
- **Studs down**, above: brackets two turns from the core.
- **Time and holding on the bunny and 3DBenchy at 48.** A plate and the
  tile on it, both on their side, run into each other by their real shapes
  and send the bunny's mend to a second check; a joint past its load is
  propped. Finding such pairs among the shells' parts before the check
  (`Exact.clashes` on the turned parts alone) would save the check.
  3DBenchy keeps one joint past its load.
- **The fourteen**, handed over (below).

Before it:

- **The bar.** To take the steep faces' error down 30% the turned share has
  to reach most of the side and do better there. Half the cubes facing out
  are not turned: a cap or ledge a plate or two thick over or under a cube
  (a leaning wall makes one at each step) needs laying with the shell, and a
  cube whose top row has no model at its face needs a side stud lower down
  (a headlight brick's or a bracket's, which sit half a plate off a
  brick's). Where turned, 29°: the slopes fall along x or z only, so a side
  facing 30 to 45 degrees between them is a staircase on its side too, and
  a shell ends at its cube's depth, so no slope runs further than two
  studs out. Corner and wedge slopes on their sides, and a shell that runs
  across depths, are the next steps.
- **The side views** are no nearer: the props under joints past their
  load (Balance cannot see side studs) and the figure's and the fox's thin
  parts. A stability check that models side studs would also say which
  shells hold.
- **The bond's figures** do not read plates on their sides. Counting each
  shell's side-stud bricks as its joints would.
- **The temple at 48 studs** was laid three times; after the second round,
  twice, as on `main`.


The models are not in the repository (two are Stanford's, for research use
only). `LICENCE.json` beside each records its source and licence; the table
in "The models" lists them.

```sh
S=<a scratch folder>; W=<this checkout>
uv venv -p /usr/bin/python3.12 $S/venv && VIRTUAL_ENV=$S/venv uv pip install numpy scipy trimesh embreex pillow
# each model in $S/models/<slug>/ with a LICENCE.json ("files": [the model first, then what it names])
$S/venv/bin/python -I $W/tools/bench/brickify_bench.py prepare --models $S/models --into $S/prepared
cd $W && XDG_DATA_HOME=$W/.scratch-data heavy godot --headless --path $W \
    --script src/dev/brickify_bench.gd -- $S/prepared/jobs.json $S/run
# legolization, its own venv and a scratch HOME (GPL-3.0; run, never imported):
uv venv -p /usr/bin/python3.12 $S/outside/venv && VIRTUAL_ENV=$S/outside/venv uv pip install legolization==0.5.0
#   unpack vendor/complete.zip into $S/outside/home/.cache/pyldraw3/complete, add ldraw/parts.lst and a
#   lowercase ldconfig.ldr, then `HOME=$S/outside/home ldraw generate --yes`
#   this run gave it 24 studs only ("sizes": [24] in a copy of jobs.json) and 30 minutes a model:
heavy $S/venv/bin/python -I tools/bench/brickify_bench.py outside $S/run --jobs $S/outside.json \
    --tool $S/outside/venv/bin/legolization --home $S/outside/home --timeout 1800
#   outside.json now names each outside.mpd; with "arms": [] on each model the Godot run checks only those:
XDG_DATA_HOME=$W/.scratch-data heavy godot --headless --path $W --script src/dev/brickify_bench.gd -- $S/outside.json $S/run
heavy $S/venv/bin/python -I tools/bench/brickify_bench.py measure $S/run
heavy $S/venv/bin/python -I tools/bench/brickify_bench.py pictures $S/run --into $S/pictures
python3 tools/bench/brickify_bench.py report $S/run
# a change measured (unit 2): main laid in its own checkout ($S/main) and the branch in another,
# each half of the models a process ("sizes" and "arms" per model in the jobs file), then
heavy $S/venv/bin/python -I tools/bench/brickify_bench.py pictures $S/after --into $S/pictures \
    --arms smooth --before $S/main
# where the time goes, main's beside the branch's in one heavy job (only the ratio means anything):
XDG_DATA_HOME=$W/.scratch-data heavy godot --headless --path $W --script src/dev/brickify_phases.gd -- 3
# one model laid smooth or plain, with its phases and what the mend took out (unit 2b):
XDG_DATA_HOME=$W/.scratch-data heavy godot --headless --path $W --script src/dev/brickify_phases.gd -- 0 \
    $S/prepared/fox/Fox.glb:24:+Y:plain
# unit 2b against unit 2's run, both arms:
heavy $S/venv/bin/python -I tools/bench/brickify_bench.py pictures $S/after --into $S/pictures \
    --arms smooth,plain --before $S/unit2
# unit 3: the bond figures alone, no ray casting (seams bridged, weak points, 1 x 1s), and each
# build cut in half across z, its parts shaded apart, to see the core's courses:
$S/venv/bin/python -I tools/bench/brickify_bench.py bond $S/after
heavy $S/venv/bin/python -I tools/bench/brickify_bench.py pictures $S/after --into $S/pictures \
    --arms smooth --before $S/main --cut
# unit 4: where the normal error and the distance are, the model's visible points sorted by which
# way their surface faces, each arm, into $S/after/faces.json (200 x 200 views):
heavy $S/venv/bin/python -I tools/bench/brickify_bench.py faces $S/after
# and each build drawn on the GPU by the app's own camera, corner and front:
gpu env MESA_VK_WSI_DEBUG=sw xvfb-run -a godot --path $W --resolution 1600x900 \
    --script src/dev/bench_views.gd -- --model=$S/after/spot/48/smooth.ldr --views_out=$S/spot \
    --views=corner,front
# unit 5: faces now also gives, each arm, the steep ("out") faces split by whether the part
# nearest each lies on its side ("out_on_side", "out_upright": share, normal, distance) and the
# Hausdorff95 seen from the four sides alone ("sides"); the arm with its sides upright is
# Brickify.Options.snot = false. Each half of the models a process, measured into its own file:
heavy $S/venv/bin/python -I tools/bench/brickify_bench.py measure $S/after --only spot,bob --file measures-a.json
# unit 5's fourth round: "arms": ["smooth", "upright"] in a jobs file lays the studs-up build beside
# smooth; faces then gives "turned" (out and down), "turned_out" and "turned_down": the share of those
# faces whose nearest part has its top toward them. Every side, and from under:
heavy $S/venv/bin/python -I tools/bench/brickify_bench.py faces $S/after
heavy $S/venv/bin/python -I tools/bench/brickify_bench.py pictures $S/after --into $S/pictures \
    --arms smooth --before $S/main --views corner,front,back,left,right,under
# unit 5's sixth round: which of a model no part fills with its sides turned, and why, against the
# build with them upright, laid step by step (GAPS_AT=x,j,z draws the cells round one, GAPS_WHY=1
# says why the cubes there stayed upright, GAPS_BUILD=1 lays it as Brickify.build does as well):
XDG_DATA_HOME=$W/.scratch-data heavy godot --headless --path $W --script src/dev/snot_gaps.gd -- \
    bunny:20:one bunny:28 $S/prepared/bob/bob_tri.obj:48:+Y
```

The run behind sections 3 and 4 used the app at `7a55e86` (main), on
2026-10-15, the box shared with other jobs at a load of 20 to 60 on 24
threads; section 6's, `2789cd0` and the branch on 2026-10-16, at a load of
10 to 60; section 7's, `69a0d1d` with unit 2 and the branch, the same day,
at a load of 15 to 45; section 8's, `a1d1998` and the branch on 2026-10-16
and 17, at a load of 25 to 45; section 9's, `d55251d` and the branch on
2026-10-17, at a load of 2 to 24; section 10's, `d24d4d6` and the branch on
2026-10-17, at a load of 10 to 35; section 11's, `d5ca5e9` and the branch on
2026-10-17, at a load of 35 to 65; section 10's fourth round, `85bd1c4a`
(m137) and the branch on 2026-10-21, at a load of 10 to 35; its fifth round,
m137 and `snot84` side by side on 2026-10-21, at a load of 3 to 10; its sixth
round, m137 and `snot85` side by side the same night, at a load of 2 to 19.

## 11. Unit 7, done: buy it, or build it from what you own (2026-10-17)

Unit 7 of the plan. On `main` today (`d5ca5e9`), a Brickify build goes down
with no steps of its own: the timeline and the booklet work its order out as
for any model (`Instructions.plan`), its parts lists are under File, Export
and the parts list's buttons, and the collection is asked only by the parts
list's What do I need?. The panel closes once the build is down. Branch
`worktree-agent-a12af423c8082f50b`, from `main` at `d5ca5e9`.

**In short.** Every Brickify build now goes down with steps of its own, as
the file's "0 STEP" lines: a course a step from the bottom, each side panel
a sub-assembly built on the side, and every step's partial build standing.
On all 14 bench models at 24 and 48 studs every partial build stands (28 of
28 runs, 1,387 steps), a course or a few a step; in 14 of the runs some
courses went in with the next, most of them the 48-stud milk truck's (57
courses in 20 steps) and the temple scene's (82 in 43). The whole build is
weighed as laid, and stands in 26 of 28 (the temple scene at 48 studs has 35
stud joints past their working load and the fox 2, as Brickify laid them).
The design check agrees, step by step, on the 55 partial builds of the bunny
and the fox it was asked about, in the booklet's order. Working the steps
out costs 14% of the build's time at 48 studs on average, 15 s at most (the
temple). The panel stays up once the build is down, with Booklet, BrickLink
and Rebrickable, a press each, of the build alone. Laid from a collection of
set 10698's 790 parts, the 24-stud Stanford bunny draws 191 of its 1,211
parts from it (15.8%) at a colour cost of 0.18 ΔE2000 where it shows,
against the build laid without it; taking any colour on hand where it shows,
327 of 1,217 (26.9%) at 5.7. The rest is said short, by part and colour. No
price: see "What a price needs" below.

**What changed** ([brickify_steps.gd](../src/assembly/brickify_steps.gd),
[brickify_stock.gd](../src/assembly/brickify_stock.gd),
[brickify_dialog.gd](../src/ui/brickify_dialog.gd); the booklet planner,
`Instructions.plan`, is untouched: the booklet follows the file's own steps
as it does for any model that has them, `Instructions._authored_plan`):

1. **Steps by courses** (`BrickifySteps.of`, on the worker after the build,
   `BrickifyDialog.finish`). A course is a plate's height: every part whose
   foot is at that level, bottom up, a course of fewer than eight parts
   going in with the next (up to three plates of them). The sideways parts
   held to one another and facing one way, four or more, are a panel
   (Shapes' cube shells, `lay_shell`), named after the build and the side it
   faces ("bunny left panel 2"), a sub-assembly inside the build: built in
   the hand a layer out from the core a step, and put on in the step its
   last core part goes in. The rest of the sideways parts (a tile on a side
   stud, two or three plates on their side) go in where they stand: built on
   the side, the 48-stud Stanford bunny's 108 panels of two and three parts
   were 108 pages of callouts. The top's few parts go in with the course
   under them.
2. **Held when it goes in.** A part goes in at the first step at which
   something already there holds it by a stud: a stud of either part pushed
   into the other's underside, whichever way it points. The step is the
   least, over every way down to the ground, of the latest step on that way
   (a bottleneck path, worked out a step at a time). So an inverted slope
   hung under a ledge goes in with the ledge, and a part resting on a tile
   waits for what clutches it from above: weighed by "rests on", the design
   check found a plate and 14 parts on it lying loose on a tile in the
   fixture bunny's step 7. And a stud only holds what it goes into: one
   pressed against a plate's edge holds nothing, so a panel standing on a
   course's studs is not put on with that course.
3. **Every partial build weighed** (Balance, with what rests on what read
   once, `Balance.measure(..., contacts)`, and the sideways studs given as
   links, which Balance cannot see itself): its centre of mass over what it
   stands on, no stud joint past its working load, nothing adrift. A step
   whose build would not stand goes in with the next, so it is never a place
   the builder stops; the build itself never changes. The last step is the
   whole build, which stands or not as it was laid, and is said.
4. **Down with them** (`BrickifyDialog._put_down`): each part with its step,
   each panel at `bunny#1/bunny left panel 2#1` with the step it goes on in
   (`world.unit_steps`), taken back with the parts by the one undo. A model
   that has steps of its own already gets the build after them.
5. **The panel stays up** in the bottom right corner once it is down, out of
   the model's way (`covers`): its parts, its steps, what the collection
   gave it, and Booklet, BrickLink, Rebrickable (and What do I need? when
   laid from the collection) and Done. Each list and the booklet are of the
   build alone, through the app's own exporters (`Exports.shop_list` with
   the other bricks skipped, `Main._export_booklet` with a skip and the
   build's name). Over MCP, the brickify tool's answer says how to get each
   (`export_model format=instructions`, `bricklink`, `rebrickable`), and
   that it takes in more than the build when more is built.
6. **Lay it from my collection** (`BrickifyStock.draw`, a box on the panel,
   `collection=true` over MCP). After laying, each part is drawn from what
   is on hand (the collection's `on_hand`, sets expanded), what shows first:
   as it is or in its other moulding; then the same part in the nearest
   colour on hand by CIEDE2000, where a part that shows takes one only
   within 16 (about white against light bluish grey: a white bunny patched
   yellow is not the model, and the part is better said short) and a part
   inside takes any; then two smaller parts of its kind that make its
   footprint, in its colour or the nearest (`Collection._splits`), kept only
   while the check passes in one piece: the splits near what came apart are
   taken back, three rounds, then all. What is still short is said by part
   and colour, and What do I need? opens the collection's own page for it.
   What shows is read off a grid of studs and plates filled with the parts'
   boxes and flooded with air from outside (`BrickifyStock.shows`).

### The numbers

The build's own steps, on the bench's models (`brickify_buy_probe
--steps-only`, all 14 at 24 and 48 studs; the bunny and the fox in full):

| Model | Studs | Parts | Courses | Steps | Put in with the next | Panels | Partial builds standing | Whole build | Parts later than their course | Steps, s | Build, s | Design check |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Stanford bunny | 24 | 1,183 | 50 | 50 | 0 | 14 | 49 of 49 | stands | 161 | 1.3 | 10.0 | 13 of 13 pass |
| Stanford bunny | 48 | 5,959 | 114 | 104 | 10 | 87 | 103 of 103 | stands | 876 | 13.1 | 46.2 | 13 of 13 pass |
| fox | 24 | 220 | 17 | 14 | 0 | 0 | 13 of 13 | stands | 81 | 0.1 | 1.1 | 14 of 14 pass |
| fox | 48 | 972 | 48 | 44 | 4 | 8 | 43 of 43 | 2 joints past their load | 377 | 0.7 | 7.3 | 15 of 15 pass |

All 14 at both sizes, steps only (`--steps-only`,
`bench/results/brickify7-2026-10-17/steps_all/buy.json`): every partial
build stands in every run. Parts, steps (from how many courses), courses put
in with the next, and panels:

| Model | 24 studs: parts, steps (courses), put in with the next, panels | 48 studs: parts, steps (courses), put in with the next, panels | Steps at 48, s |
|---|---|---|---|
| armadillo | 692, 41 (41), 0, 5 | 3,295, 103 (108), 3, 57 | 8.1 |
| avocado | 905, 45 (45), 0, 12 | 4,016, 110 (110), 0, 48 | 5.8 |
| Bell X-1 | 152, 11 (11), 0, 0 | 653, 23 (24), 1, 0 | 0.3 |
| Benchy | 608, 35 (35), 0, 0 | 2,904, 61 (79), 14, 8 | 4.4 |
| Bob | 880, 28 (28), 0, 3 | 3,737, 60 (60), 0, 33 | 4.8 |
| bust | 1,195, 55 (58), 3, 0 | 5,597, 112 (118), 6, 14 | 9.7 |
| figure | 543, 32 (34), 2, 0 | 2,573, 55 (74), 19, 7 | 3.3 |
| fox | 220, 14 (17), 0, 0 | 972, 44 (48), 4, 8; as laid, 2 joints past their load | 0.6 |
| milk truck | 999, 26 (29), 3, 16 | 3,678, 20 (57), 36, 40 | 2.8 |
| Spot | 998, 47 (49), 0, 13 | 4,804, 109 (111), 0, 65 | 7.1 |
| Stanford bunny | 1,183, 50 (50), 0, 14 | 5,959, 104 (114), 10, 87 | 13.1 |
| teapot | 630, 21 (23), 0, 5 | 3,295, 50 (52), 0, 20 | 3.9 |
| temple scene | 1,877, 36 (39), 3, 0 | 10,872, 43 (82), 39, 0; as laid, 35 joints past their load | 15.2 |
| toy car | 676, 17 (17), 0, 2 | 3,010, 35 (36), 1, 9 | 2.0 |

A course goes in with the next where its build would carry a stud joint past
its working load: mostly where a body spans its legs or wheels before the
courses above bond it (the fox at 48 studs, 10 to 12 joints in steps 27 to
30; the milk truck, 4 to 7 over its wheels; the figure, 3 to 11). Before the
whole build was weighed first, a joint past its load in the build as laid
was held against every step that had it: the temple scene went in 19 steps
of 570 parts, and the fox at 48 studs in 29.

**By the design check, in the booklet's order.** Independently of the steps'
own weighing, the probe puts the build down as the panel does, reads the
booklet's plan back (its steps are the build's own, a callout a panel), and
checks about twelve of its partial builds, evenly spread, with
`check_design`'s own check and Balance: all 55 pass: one piece (or, the
Stanford bunny at 24 studs in two steps, in pieces each on the ground, as
feet are before the body joins them), nothing floating, standing by its
Balance. Early on, weighed by "rests on" rather than by studs, it found a
plate and 14 parts on it lying loose on a tile in the fixture bunny's step
7, and with every course a step whatever held it, the first step in 8
pieces.

**From a collection** (set 10698, the Large Creative Brick Box: 790 pieces
in 225 lots, a test collection of the probe's own; the person's is never
read). Against the same model laid without it, part for part:

| Model | Laid from 10698 | Parts | Drawn from it | As they are | In another colour | As two smaller | Short | ΔE2000 where it shows (changed) |
|---|---|---|---|---|---|---|---|---|
| Stanford bunny, 24 studs (one colour, grey) | within 16 where it shows | 1,211 | 191 (15.8%) | 22 | 113 | 56 | 1,020 in 47 lots | 0.18 (12 of 961 that show, 14.7 each) |
| | any colour | 1,217 | 327 (26.9%) | 22 | 237 | 68 | 890 in 30 lots | 5.74 (210 of 979, 26.8 each) |
| bunny fixture, 24 studs (white, pink, black) | within 16 where it shows | 693 | 92 (13.3%) | 21 | 59 | 12 | 601 in 63 lots | 0.01 (2 of 589, 1.6 each) |
| | any colour | 713 | 226 (31.7%) | 21 | 153 | 52 | 487 in 47 lots | 9.33 (165 of 607, 34.3 each) |

A creative box has few of any one part in one colour: 790 pieces in 225
lots, 48 or so of each of its commonest colours (49 light bluish grey),
where the grey bunny is short 175 grey 1 x 2 plates alone. So most of what
is drawn stands in by colour inside, where it costs nothing, and by size (a
1 x 4 plate as two 1 x 2s; none of the splits came apart). Taking any colour
where it shows draws 70% more of the build from the box and turns 210 of the
grey bunny's visible parts other colours, 26.8 ΔE2000 each, so the cap of 16
is the default. The check passes in one piece every time, and the steps are
worked out after, on what was drawn.

### What a price needs

No price is shown. BrickLink's price guide (what a part in a colour has sold
for and is offered at, new or used) is read through BrickLink's API, which
wants a seller's OAuth keys (a consumer key and secret and an access token
and secret, issued to a BrickLink seller), and the owner has not given any.
A price would need:

- those keys kept on the server, never in the app (`api/`, beside the
  collection's), and a call there per lot, since the price guide is asked
  for one item and colour at a time: the 24-stud Stanford bunny's 1,183
  parts are 48 lots;
- a cache of each part and colour's price for a day or so (a Supabase table
  of its own, added, never changing what is there), so a second build costs
  no calls;
- and the shortfall's lots priced, not the build's, when it is laid from a
  collection.

BrickOwl's API is the other source the plan names: a key per account, with
the same call per lot and the same cache.

### Proof

On the branch at `679e174` and after, at a load of 35 to 65 (other agents'
browser runs), every Godot run with a data folder of its own
(`XDG_DATA_HOME`), so nothing of the owner's app data was read or written:

- `brickify_buy_probe` (headless, new): all pass on the fixtures (the bunny
  and the fox at 24 studs, then the bunny from set 10698) and on the bench's
  Stanford bunny and fox at 24 and 48 studs: every step's partial build
  stands, none held by nothing, every part down with its step and each panel
  a sub-assembly put on in a step of it, the booklet's plan the build's own
  steps (a callout a panel, a brick of somebody else's after them), each
  step's highest foot no lower than the last's, about twelve partial builds
  a model passing the design check in the booklet's order, the BrickLink and
  Rebrickable lists of the build alone with every piece wanted (1,183 of
  1,183 for the 24-stud Stanford bunny, 48 lots), and the collection's
  numbers above. `--steps-only` over all 14 bench models at both sizes:
  every partial build of all 28 runs stands.
- **Broken on purpose, it fails.** Each part put in at its own course
  whatever holds it: 352 parts held by nothing, and by the design check the
  first step's build in 8 pieces. No step put in with the next: the fox's
  steps 8 and 9 with 3 stud joints past their load, by the steps' weighing
  and by the design check's.
- `brickify_probe`: 84 of 84, as on `main` (the forty-stud bunny 2,143
  parts, buildable, in one piece).
- `brickify_ui_probe` in a window on the GPU: 21 of 21; the 32-stud bunny
  lands as 1,266 parts with 10 panels inside it, its 60 steps said, the
  panel in the corner (`brickify_landed.png`), BrickLink's list 1,266 pieces
  wanted, Rebrickable's 82 rows, the booklet written in 23 s with its 60
  steps, Done, one undo taking it and its panels' steps off.
- `app_tools_probe`: 99 of 99, the brickify tool's answer naming
  `export_model format=instructions`, `bricklink` and `rebrickable`, and
  `collection=true` refused, said, when the person keeps no collection;
  `mcp_sync_probe` with `tools/mcp_tools.json` written again.
- `example_name_probe` 26 of 26, `quit_probe --only=brickify` 3 of 3 (the
  app gone 1.2 s after the window closed mid-run), `balance_probe` 46 of 46
  (Balance's new `contacts` changes nothing when not given), `io_probe` 62
  of 62.
- **The booklets, printed** (`--model=<build>.ldr --booklet=…`, then
  `tools/web/booklet_print.mjs`; in
  `bench/results/brickify7-2026-10-17/booklets`): the 24-stud Stanford
  bunny, 50 steps on 52 pages; the fox at 24, 14 steps on 9; the fox at 48,
  44 on 40; the Stanford bunny at 48, 104 steps on 176 pages, 87 panels'
  callouts among them; every picture decodes. Looked at page by page: each
  step is the next course, the stand first where there is one; a panel is
  built in its callout a layer out at a time and put on where the course has
  reached its top; nothing floats.
- `tools/web/brickify_flow.mjs` against a local export (`tools/export.sh
  web`, `serve.py` on port 8537), Chromium on SwiftShader: all pass: the
  bunny at 30 studs lands as `bunny#1`, 1,224 parts with 11 side panels
  inside it, its line ending "51 steps by courses, bottom up, 11 panels
  built on the side; every step's build stands"; the panel stays up;
  BrickLink downloads `bunny_bricklink.xml` and Rebrickable
  `bunny_rebrickable.csv`, each 1,224 pieces for its 1,224; Booklet opens a
  tab and the booklet arrives in it, 44 pages of steps holding all 51
  (`flow/5_booklet_steps_1.png`, `_22.png`). It ran on the build before the
  whole was weighed first (`2464a40`'s flow, `679e174`'s app), which changes
  no step of the bunny.
- `featuremap affected --since d5ca5e9`: Balance, the brickify tool, the
  window's commands over MCP, export, and main's panels are covered by the
  runs above; `featuremap check` is current.

### What is left

- **A price**, as above: the keys first.
- **Big courses.** A course is the whole model's plates at one level: at 48
  studs a step of the Stanford bunny is up to 251 parts (the median 31). A
  booklet of a big sculpture splits a course by area, as the planner's
  regions do; the steps here never do.
- **Panels that are alike** are each a definition of their own, so two
  mirror-image flanks are built twice, not once "2x"; and every callout
  takes a page, so the 48-stud bunny's booklet is 176 pages for 104 steps.
  Matching panels part for part (Assemblies' own `best_match`) would make
  them copies.
- **The weighing's time.** Balance reads every part afresh for each step's
  build: 13.1 s of the 48-stud bunny's, beside its 46.2 s build, on a box at
  a load of 40 to 65. A Balance that reads the parts once and weighs growing
  sets of them would take most of that away.
- **Partial builds in pieces.** A model on feet with no stand stands in
  pieces on the table until its body joins them (the Stanford bunny at 24
  studs, two of the steps checked): each on the ground, nothing floating,
  but a builder holds them. Laying the feet on a plate first, or building
  them as one sub-assembly, would make them one piece.
- **The collection by region.** Stand-ins are chosen a part at a time, so a
  colour stands in for another in patches; a flank taken in one colour on
  hand would read better. And with a creative box most of a white model is
  short: laid with the collection's colours as the palette from the start
  (`Options.palette`), it would draw more of it, at a cost in likeness to be
  measured. Stand-ins by size are two parts of one kind; three (a 1 x 6 from
  three 1 x 2s) and three plates for a brick are not tried.
- **The browser flow** ran against a local export, not a preview: a preview
  is the release's. Its booklet took 740 s to arrive in SwiftShader at a
  load of 40 to 50, most of it drawing 51 steps' pictures in software.

## 12. Unit 9, done: every file people have (2026-10-20)

Unit 9 of the plan. On `main` today (`dfdced6`), Brickify reads OBJ, STL,
glTF and GLB, and nothing else: two of the bench's fourteen models, the
Stanford bunny and the Armadillo, came as PLY scans and were converted to
OBJ to be read, and Spot, an OBJ that came with its picture and no `.mtl`,
came in grey until the bench wrote it one. Branch `brickfmt`, from `main`
at `dfdced6`.

**In short.** Brickify now reads PLY, 3MF, MagicaVoxel's VOX and FBX, in
the desktop app and in the browser alike, and an OBJ chosen with one
picture and no `.mtl` takes the picture as its colours. All of it is read
from the file's bytes, as before, since a browser has no path. The bench's
two PLY originals and Spot, read as they came, are measured and laid
exactly as their converted copies are: the same cells in the same colours
at 24 and 48 studs, and the same parts. Ten real files from public sources
read and lay in one piece. Twenty-six malformed or hostile files
are refused, each saying why, in under a millisecond but one (a zip of 64
MB of nothing, in 0.23 s). Nothing on screen changed but what the file chooser
accepts and what a refusal says.

### What each reads (`MeshFile`)

- **PLY**, the scanners' format: text, and binary in either byte order,
  read by the header's own account of its elements and their properties in
  order, so anything not wanted is stepped over by its size (the
  Armadillo's face has a byte of "intensity" before its corners, and a
  file may carry edges or materials after its faces). A vertex's
  position, its normal if it has one, and its colour, a byte or a fraction
  a channel (`red`, `r` or `diffuse_red`); a face of any number of
  corners, fanned from its first, and its own colour if it has one. Y up,
  as the Stanford scans are; the panel's Up turns any other. Not read: a
  texture a PLY names (MeshLab's `TextureFile`), which is rare beside
  vertex colours.
- **3MF**, the printing sites' format: a zip of XML, unpacked from bytes
  by the zip reader Studio files already use (`StudioIo`): Godot's own
  `ZIPReader` reads only from a path. The root model is the one
  `_rels/.rels` names. Its build's items are laid, each placed by its
  transform; an object is a mesh or components placing other objects,
  placed in turn, and an object in another model file of the zip (3MF's
  production extension, `p:path`, as Bambu Studio writes) is read from
  there. A part placed in a mirror is turned the other way round, so it
  still faces out. Colours: a triangle's own (`pid` and `p1`, or `p1` to
  `p3` a corner at a time), or else its object's (`pid`, `pindex`), from
  base materials' display colours, colour groups, or a texture group's
  places on a picture in the zip. A support object is left out. Z up, as a
  printer has it. Not read: composite materials and multi-properties
  (left white), and the colours a slicer paints in its own attributes
  (Bambu's `paint_color`, PrusaSlicer's `mmu_segmentation`).
- **VOX**, MagicaVoxel's: each model's size and voxels, its palette (or
  MagicaVoxel's own when the file brings none, checked entry for entry
  against `ogt_vox.h`'s [ogt-vox]), and since MagicaVoxel 0.99 its scene:
  transforms, groups and shapes placing the models, each turned (the
  packed rotation byte) and moved about its own middle at its first frame,
  a hidden node or layer left out. A file from before scenes, whose models
  past the first were an animation's frames (MagicaVoxel's T-Rex), is its
  first model. What comes in is the outside of the voxels: each face no
  voxel covers, two triangles in its voxel's colour, a voxel a unit cube,
  Z up. So Brickify reads it as any mesh.
- **A voxel and a stud.** Brickify's size control decides, as for any
  model: the size is studs along the longest side, 24 to begin with. So a
  model N voxels along its longest side is laid at 24/N studs a voxel, and
  set to N studs it is a voxel a stud, each voxel a stud across and two and
  a half plates tall (a cube, as a stud's 8 mm is two and a half of a
  plate's 3.2 mm). At 12 studs the 12-voxel `scene.vox` is 12 x 4 studs and
  20 plates tall, its 82 voxels 225 plates' cells (205 at exactly two and a
  half each: a voxel's top falls mid-plate every other voxel). No control
  was added.
- **FBX**, the animation tools' format, through Godot's own reader
  (`FBXDocument`, ufbx 0.21.3), which the desktop and the browser builds
  of Godot 4.7.2 both have (its name is in the web template's
  `godot.wasm`, and the browser flow reads the fixture). Named by
  `ClassDB`, never outright, so a build without it would still load
  `MeshFile` and refuse an FBX in words ("this build cannot read"). Laid
  as glTF is: every mesh, placed by its nodes, Y up and a metre a unit (a
  centimetre in the file comes in as 0.01). Colours as Godot reads them: a
  material's colour is taken as linear, as Blender and Maya write it, and
  turned to sRGB; vertex colours are sRGB, as Blender writes them by
  default, and kept (a glTF's are linear and turned). Pictures packed in
  the FBX come with it; pictures it names outside itself, chosen with it,
  are written beside it for the reader as a .gltf's are, which no real FBX
  here has tried.
- **An OBJ and one picture.** When no material of the OBJ names a picture
  that was chosen, and exactly one picture was chosen with it, that
  picture is its texture wherever its faces have places on one (`vt`). On
  the desktop, which is given the OBJ alone, the one picture beside an
  OBJ that names no material library is read with it, as the files an OBJ
  names are; with two pictures there and nothing to say which, neither is
  guessed at.
- **USDZ** is refused, by the file chooser too, saying to save it as glTF,
  FBX or OBJ: Godot has no USD reader, and its USDC is a binary crate of
  its own.

### What each refuses, and how fast

Everything is checked against what is there before it is believed: a
count against the bytes left, a list's length before it is read, an index
against what it indexes, a zip member's stated size against what may be
unpacked (no more than `MAX_BYTES`, 96 MB, all of them together) and what
it unpacks to against what it stated (Godot's inflater is given exactly
that much room and its CRC checks it), triangles against `MOST_TRIANGLES`
(1.5 million) before any is made, and a VOX's voxels (4.2 million) and the
box they spread over (33.5 million cells) before a cell is laid. Each
refusal, measured in `mesh_formats_probe`:

| File | Says | ms |
|---|---|---|
| a binary PLY cut in half | "that PLY says it has 5148 vertices, and is cut short before them" | 0.1 |
| a PLY claiming a million vertices in 48 bytes | "…cut short before them" | 0.0 |
| a PLY claiming two billion vertices | "that PLY has 2000000000 vertices; at most 4500000 can be brought in" | 0.0 |
| a PLY claiming two million faces | "…at most 1500000 triangles can be brought in" | 0.1 |
| a face of 255 corners with one there | "that PLY is cut short in its faces" | 0.1 |
| a face naming vertex 7 of 3 | "a face of that PLY names vertex 7, and it has 3" | 0.1 |
| points with no faces | "that PLY is 3 points with no surfaces between them: a scan is made a surface first (MeshLab's Screened Poisson does it)" | 0.0 |
| an unknown format, not a PLY | "…neither text nor binary PLY", "…no header saying what is in it" | 0.0 |
| not a zip, or a zip cut short | "that 3MF is not the zip a 3MF is: it is damaged, or not a 3MF" | 0.1 |
| a model stating 4 GB unpacked | "that 3MF unpacks to more than 96.00 MiB, more than can be brought in" | 0.1 |
| a model unpacking to more than it states | "that 3MF is damaged: 3dmodel.model in it does not unpack" | 0.1 |
| 64 MB of nothing, zipped to 65 KB | "bomb.3mf has no surfaces in it" | 229 |
| objects placing each other in a loop | "that 3MF's objects place each other in a loop" | 0.2 |
| a cube placed ten times, ten times over, eight deep (1.2 billion triangles) | "that 3MF lays more than 1500000 triangles, more than can be brought in" | 0.5 |
| a triangle naming a missing corner, an item naming a missing object | "…a triangle naming a corner it does not have", "…lays object 4, which it does not have" | 0.1 |
| a VOX cut short, or not one | "that .vox is cut short", "that is not a MagicaVoxel .vox file" | 0.1 |
| voxels more than their chunk, a model no voxels across | "…cut short in its voxels", "…a model 0 × 2 × 2 voxels, which is not a size" | 0.0 |
| a scene holding itself | "that .vox is damaged in its scene: a node is missing, or they hold each other" | 0.2 |
| two voxels a million apart | "that .vox spreads over 1000001 × 1001 × 1001 voxels; at most 33554432 can be brought in" | 0.1 |
| not an FBX; a USDZ | "could not read not.fbx as FBX"; "model.usdz is USD, which nothing here can read: save it from your 3D program as glTF, FBX or OBJ" | 0.2 |

### The numbers

**Fixtures** (`MeshFormatSamples`, made in code, CC0, in
`tests/fixtures/brickify/formats/`), each read back as it was made, then
laid at 24 studs, buildable in one piece:

| File | Read | What came in | Laid at 24 studs |
|---|---|---|---|
| `bunny.ply`, text, Windows line ends | 26 ms | the bunny's 1,716 triangles, corners within 0.00001, colours within half a byte | 687 parts, White, Bright Pink, Black |
| `bunny_binary.ply`, little-endian | 34 ms | corners exactly, normals as given, colours as fractions | |
| `prism.ply`, big-endian, doubles | 0.4 ms | two six-cornered ends and six four-cornered sides fanned into 20 triangles, 8 red and 12 blue, flat and facing out | 1,022 parts |
| `shapes.3mf` | 1.1 ms | 46 triangles, the support left out, a mirrored cube facing out (2,000 mm³ for 2,000), a second file's cube blue, a triangle coloured a corner at a time, a square on its picture's two halves | 274 parts |
| `scene.vox` | 1.0 ms | the outside of two models, 300 triangles in their three colours, one moved and the other turned to run along y, the third hidden | 123 parts |
| `plain.vox` | 0.2 ms | MagicaVoxel's own colours 1, 36, 216, 255 and 37: ffffff, ff0000, ee0000, 111111, ccffff | |
| `bunny.fbx`, binary, zlib arrays | 5.0 ms | all 1,716 of the bunny's triangles where its moved node puts them, vertex colours within 0.003; the cube's 12 in its material's red exactly | 133 parts |
| `spotty.obj` and `spotty.png` | 0.2 ms | no colour alone; with the picture, 6 triangles red and 6 blue | 2,273 parts |

**The bench's own files, as they came** (`--bench=bench/data/brickify`):

| Model | Read | Measured at 24 and 48 studs | Laid at 24 studs |
|---|---|---|---|
| Stanford bunny, `bun_zipper.ply` (text) | 69,451 triangles in 450 ms | 6,943 and 55,137 cells, every one the same and in the same colour as the converted copy's | 1,183 parts, the same as the copy's, colour for colour |
| Armadillo, `Armadillo.ply` (big-endian, a byte before each face) | 345,944 triangles in 2.9 s (the converted OBJ: 3.2 s) | 2,409 and 18,991, every one the same | 692 parts, the same |
| Spot, `spot_triangulated.obj` and its picture, no `.mtl` | 5,856 triangles in 81 ms, coloured | 4,829 and 39,166, every one the same, colours too | 998 parts in 7 colours, the same |

A corner of the PLY and of its OBJ copy differ by a few parts in a
billion (Godot's text-to-number rounding in the OBJ), and no cell moved.
So the bench's numbers stand as measured, and PLY needs no conversion for
Brickify. Of the Armadillo's 2.9 s, about half is the reading and half the
normals worked out for a scan that gives none, as for the OBJ.

**Real files** (fetched into a folder of their own and only read; sources
and licences below), each laid at 24 studs, buildable in one piece; the
times are one run's, at a load of 10 to 30:

| File | Source | Read | Laid |
|---|---|---|---|
| `dodeca_chain_loop_color.3mf` | 3MF Consortium [3mf-samples], BSD-2-Clause | 7,680 triangles in 91 ms, coloured | 394 parts in 8 colours and its stand |
| `cube_gears_prod.3mf` (production extension, objects in other files) | the same | 25,692 triangles in 275 ms | 503 parts |
| `multipletextures.3mf` (two JPEG pictures) | the same | 96,692 triangles in 1.3 s, 2 pictures | 1,128 parts, nearly all black: its picture is the Hubble deep field |
| `pyramid_vertexcolor.3mf` (a colour a corner) | the same | 4 triangles in 19 ms | 3,063 parts in 37 colours |
| `chr_knight.vox` | MagicaVoxel's own models [voxel-model], MIT | 1,460 triangles in 18 ms | 676 parts in 14 colours |
| `T-Rex.vox` (8 frames, no scene) | the same | its first frame, 2,528 triangles in 15 ms | 571 parts |
| `dragon.vox` (a scan) | the same | 156,580 triangles in 457 ms | 981 parts |
| `monu1.vox` | the same | 66,444 triangles in 975 ms | 682 parts |
| `menger.vox` (no palette) | the same | 672,768 triangles in 1.8 s | 4,122 parts in 89 s |
| `axes.vox` (a MagicaVoxel 0.99 scene: four models placed ten times) | dot_vox's test files [dot-vox], MIT | 32,040 triangles in 119 ms, holding 12,452 voxels from (-20, -16, 0) to (240, 249, 199), as an independent reading of its scene in Python places them | 273 parts |

**In the browser** (`tools/web/mesh_formats_flow.mjs`): against a local
export of the branch (`--export-release Web`, `serve.py` on port 9081,
Chromium on SwiftShader), all 17 checks pass: each of the eight fixtures, chosen
through the page's own file chooser (the OBJ with its picture, the two
together), comes up in the Brickify panel in a second or two with the
triangles the desktop reads, in colour, its pictures and its up; the FBX
too, so the browser build has Godot's FBX reader and nothing is refused
there. Pictures of each panel are in the flow's `--out`.

### Proof

On the branch, every Godot run with a data folder of its own
(`XDG_DATA_HOME`), so nothing of the owner's app data was read or written,
each changed script through `godot --check-only` first:

- `mesh_formats_probe` (headless, new, `tools/probe.sh`): all 54 checks
  pass at a load of 10 to 30, in about 90 s: the fixtures as the samples
  write them, each read back as it was made, the 26 refusals and the
  picker refusing the same way, six fixtures laid in one piece, and a voxel
  a stud at 12 studs. With `--bench=…` and `--real=…` (the bench in about
  three minutes more): the tables above, all pass, 89 checks (run before
  the picker's check was added, which touches neither); every real VOX holds exactly as many voxels as its first
  model's chunk says (1,272 for the T-Rex, 398, 40,265, 160,000 and 156,942),
  so each comes in whole, closed and facing out. **Broken on purpose, it
  fails**: with a mirrored part's triangles left as they were, the 3MF's two
  cubes hold 0 mm³ for 2,000 (one of them faces in); with an FBX's vertex
  colours turned from linear as a glTF's are, the bunny's were 0.217 out.
- `brickify_probe`: 84 of 84, as on `main`: OBJ, STL, GLB and a .gltf with
  its .bin read through the shared `_scene`, the forty-stud bunny 1,943
  parts upright.
- `brickify_ui_probe` in a window on the GPU: 21 of 21.
- `app_tools_probe`: all pass, a path that is no 3D model refused as "not
  an OBJ, STL, glTF, GLB, PLY, 3MF, VOX or FBX file"; `mcp_sync_probe` all
  pass, `tools/mcp_tools.json` written again for the brickify tool's
  description and its `file=` and `url=`, the instructions' head still
  3,312 characters.
- `godot --headless --path . --quit`: every script parses; the trademark
  test, 25 passed.
- `featuremap affected --since dfdced6`: the 3D model files, the Brickify
  panel, the window's commands over MCP and the MCP's step are covered by
  the runs above. The change to `main.gd` is the page's state for the
  flow, built only in a browser (`_tell_page`), which the flow proves.

### What is left

- **The bench's prepare step** (`tools/bench/brickify_bench.py prepare`)
  still writes the PLYs as OBJ and gives Spot a `.mtl`. Brickify no longer
  needs either, and lays the originals the same, so the numbers stand; the
  outside tools' copy still needs trimesh's conversion, and trimesh is not
  on this machine, so the step was left as it is rather than changed
  unrun.
- **The menu and the panel's tooltip** name every kind it reads: they
  listed the four it read before, which would tell a person with a scan
  that it is not taken. Only their lists of kinds changed.
- **Colours a slicer paints** (Bambu Studio, PrusaSlicer) are its own
  attributes, not 3MF's materials, and come in white; a PLY's texture is
  not read. Each is a reader of its own once a file that needs it turns up.
- **A VOX's materials** (glass, metal, light) are read as their colour
  alone.
- **The Armadillo's reading** is 1.4 s of GDScript a value at a time; a
  block read whole for an element of fixed size would be faster, if a
  scan's wait matters (it is read on a worker, so the page keeps drawing).
- **The browser flow** ran against a local export, not a preview: a
  preview is the release's. It is wired into
  `tools/release/preview_checks.sh` as `mesh_formats`.

## Each model, every arm

As section 3 measures them. *Coverage* is Brickify's own figure, the share of the measured studs and plates inside a part; it has none for an outside build. *Lost95* and *Added95* are the 95th percentiles, in studs, of the model's surface from the build's and the build's from the model's. legolization ran at 24 studs only, and its time is its whole run.


| Model | Studs | Arm | Parts | Coverage | Shaped | IoU | Chamfer | Lost95 | Added95 | Normal (°) | ΔE2000 | Check | Pieces | Seams bridged | Seconds |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| armadillo | 24 | smooth | 493 | 88% | 29% | 0.758 | 0.47 | 4.04 | 0.55 | 49.5 | — | passes | 1 | 49% | 4.1 |
| armadillo | 24 | plain | 317 | 89% | 0% | 0.776 | 0.43 | 3.27 | 0.52 | 49.7 | — | passes | 1 | 53% | 2.8 |
| armadillo | 24 | greedy | 187 | 95% | 0% | 0.848 | 0.22 | 0.44 | 0.56 | 49.4 | — | 140 problems (floating 140) | 17 | 52% | 0.0 |
| armadillo | 48 | smooth | 2,686 | 99% | 29% | 0.912 | 0.24 | 0.50 | 0.53 | 44.2 | — | passes | 1 | 49% | 26.0 |
| armadillo | 48 | plain | 1,903 | 99% | 0% | 0.925 | 0.20 | 0.38 | 0.48 | 45.1 | — | passes | 1 | 60% | 12.3 |
| armadillo | 48 | greedy | 1,034 | 97% | 0% | 0.918 | 0.23 | 0.40 | 0.59 | 47.0 | — | 115 problems (floating 115) | 34 | 53% | 0.1 |
| avocado | 24 | smooth | 829 | 96% | 20% | 0.908 | 0.27 | 0.73 | 0.63 | 39.0 | 18.5 | passes | 1 | 32% | 6.6 |
| avocado | 24 | plain | 685 | 96% | 0% | 0.901 | 0.30 | 0.73 | 0.57 | 37.4 | 18.5 | passes | 1 | 34% | 4.1 |
| avocado | 24 | greedy | 330 | 98% | 0% | 0.911 | 0.28 | 0.47 | 0.56 | 38.9 | 17.4 | 24 problems (floating 24) | 4 | 55% | 0.0 |
| avocado | 24 | outside | 917 | — | 12% | 0.811 | 0.54 | 0.68 | 1.09 | 35.9 | 16.1 | passes | 1 | 42% | 1150.9 |
| avocado | 48 | smooth | 4,514 | 100% | 16% | 0.959 | 0.20 | 0.40 | 0.50 | 35.4 | 9.1 | passes | 1 | 34% | 26.2 |
| avocado | 48 | plain | 3,817 | 100% | 0% | 0.964 | 0.17 | 0.32 | 0.47 | 34.6 | 8.8 | passes | 1 | 35% | 17.4 |
| avocado | 48 | greedy | 1,867 | 99% | 0% | 0.959 | 0.19 | 0.36 | 0.57 | 35.5 | 9.0 | 22 problems (floating 22) | 7 | 49% | 0.2 |
| benchy | 24 | smooth | 467 | 93% | 32% | 0.864 | 0.27 | 1.13 | 0.54 | 37.2 | — | passes | 1 | 50% | 2.5 |
| benchy | 24 | plain | 369 | 97% | 0% | 0.902 | 0.21 | 0.63 | 0.49 | 38.3 | — | passes | 1 | 50% | 2.6 |
| benchy | 24 | greedy | 187 | 95% | 0% | 0.897 | 0.23 | 0.49 | 0.61 | 38.5 | — | 51 problems (floating 51) | 15 | 49% | 0.0 |
| benchy | 24 | outside | 1,304 | — | 19% | 0.809 | 0.48 | 0.75 | 1.11 | 37.7 | — | passes | 1 | 49% | 1030.0 |
| benchy | 48 | smooth | 2,782 | 100% | 33% | 0.961 | 0.21 | 0.43 | 0.56 | 35.0 | — | passes | 1 | 49% | 10.9 |
| benchy | 48 | plain | 1,799 | 100% | 0% | 0.962 | 0.20 | 0.39 | 0.49 | 35.1 | — | passes | 1 | 55% | 4.9 |
| benchy | 48 | greedy | 973 | 97% | 0% | 0.956 | 0.25 | 0.44 | 0.62 | 35.8 | — | 73 problems (floating 73) | 19 | 64% | 0.1 |
| bob | 24 | smooth | 910 | 97% | 25% | 0.913 | 0.21 | 0.42 | 0.53 | 42.9 | 13.2 | passes | 1 | 37% | 3.5 |
| bob | 24 | plain | 730 | 97% | 0% | 0.909 | 0.21 | 0.43 | 0.51 | 47.5 | 10.9 | passes | 1 | 40% | 1.4 |
| bob | 24 | greedy | 311 | 97% | 0% | 0.900 | 0.21 | 0.35 | 0.65 | 48.6 | 11.9 | 12 problems (floating 12) | 7 | 55% | 0.0 |
| bob | 24 | outside | 1,212 | — | 19% | 0.799 | 0.46 | 0.66 | 1.11 | 42.3 | 10.9 | passes | 1 | 44% | 460.1 |
| bob | 48 | smooth | 4,029 | 100% | 22% | 0.954 | 0.20 | 0.35 | 0.55 | 40.9 | 11.4 | passes | 1 | 43% | 27.5 |
| bob | 48 | plain | 3,487 | 100% | 0% | 0.958 | 0.18 | 0.31 | 0.49 | 46.0 | 7.2 | passes | 1 | 46% | 8.6 |
| bob | 48 | greedy | 1,506 | 98% | 0% | 0.946 | 0.23 | 0.37 | 0.66 | 47.4 | 8.3 | 19 problems (floating 19) | 6 | 62% | 0.1 |
| character | 24 | smooth | 0 | 0% | 0% | — | — | — | — | — | — | nothing laid | 0 | — | 1.9 |
| character | 24 | plain | 0 | 0% | 0% | — | — | — | — | — | — | nothing laid | 0 | — | 0.9 |
| character | 24 | greedy | 144 | 92% | 0% | 0.734 | 0.58 | 4.48 | 0.93 | 43.4 | 19.9 | 144 problems (floating 144) | 21 | 44% | 0.0 |
| character | 48 | smooth | 0 | 0% | 0% | — | — | — | — | — | — | nothing laid | 0 | — | 16.9 |
| character | 48 | plain | 0 | 0% | 0% | — | — | — | — | — | — | nothing laid | 0 | — | 9.4 |
| character | 48 | greedy | 801 | 93% | 0% | 0.791 | 0.99 | 9.01 | 1.90 | 39.9 | 18.8 | 801 problems (floating 801) | 43 | 46% | 0.1 |
| fox | 24 | smooth | 0 | 0% | 0% | — | — | — | — | — | — | nothing laid | 0 | — | 0.4 |
| fox | 24 | plain | 0 | 0% | 0% | — | — | — | — | — | — | nothing laid | 0 | — | 0.2 |
| fox | 24 | greedy | 45 | 94% | 0% | 0.760 | 0.35 | 1.94 | 0.62 | 47.1 | 9.7 | 45 problems (floating 45) | 5 | 39% | 0.0 |
| fox | 24 | outside | 478 | — | 25% | 0.624 | 0.56 | 0.87 | 1.30 | 46.0 | 8.5 | passes | 1 | 37% | 125.5 |
| fox | 48 | smooth | 2 | 0% | 0% | 0.006 | 8.87 | 31.63 | 0.48 | 62.1 | 38.7 | passes | 1 | 100% | 2.8 |
| fox | 48 | plain | 2 | 0% | 0% | 0.006 | 8.87 | 31.63 | 0.48 | 62.1 | 38.7 | passes | 1 | 100% | 1.1 |
| fox | 48 | greedy | 294 | 95% | 0% | 0.878 | 0.26 | 0.46 | 0.60 | 38.9 | 6.0 | 292 problems (floating 292) | 13 | 61% | 0.1 |
| milk-truck | 24 | smooth | 768 | 98% | 16% | 0.914 | 0.24 | 0.91 | 0.45 | 21.7 | 26.1 | passes | 1 | 40% | 4.7 |
| milk-truck | 24 | plain | 719 | 99% | 0% | 0.910 | 0.28 | 0.51 | 0.45 | 18.0 | 25.9 | passes | 1 | 37% | 3.8 |
| milk-truck | 24 | greedy | 279 | 92% | 0% | 0.901 | 0.35 | 0.60 | 0.73 | 17.8 | 36.8 | 5 problems (floating 5) | 8 | 46% | 0.0 |
| milk-truck | 48 | smooth | 4,261 | 100% | 18% | 0.963 | 0.25 | 0.56 | 0.66 | 17.7 | 12.3 | passes | 1 | 43% | 29.4 |
| milk-truck | 48 | plain | 3,486 | 100% | 0% | 0.966 | 0.23 | 0.41 | 0.45 | 15.1 | 11.6 | passes | 1 | 44% | 7.8 |
| milk-truck | 48 | greedy | 1,890 | 98% | 0% | 0.966 | 0.24 | 0.41 | 0.58 | 19.2 | 12.1 | 11 problems (floating 11) | 11 | 67% | 0.1 |
| objaverse | 24 | smooth | 970 | 84% | 22% | 0.726 | 0.90 | 6.48 | 1.00 | 39.6 | 18.9 | passes | 1 | 39% | 7.6 |
| objaverse | 24 | plain | 992 | 93% | 0% | 0.778 | 0.76 | 5.99 | 1.00 | 40.6 | 18.0 | passes | 1 | 40% | 3.7 |
| objaverse | 24 | greedy | 410 | 96% | 0% | 0.799 | 0.66 | 4.85 | 1.10 | 44.6 | 20.7 | 53 problems (floating 53) | 71 | 35% | 0.0 |
| objaverse | 48 | smooth | 4,962 | 67% | 18% | 0.717 | 2.00 | 13.92 | 1.78 | 38.5 | 17.8 | passes | 1 | 38% | 159.2 |
| objaverse | 48 | plain | 4,003 | 65% | 0% | 0.671 | 2.08 | 13.97 | 1.96 | 43.2 | 18.1 | passes | 1 | 41% | 127.2 |
| objaverse | 48 | greedy | 3,165 | 94% | 0% | 0.877 | 0.79 | 6.82 | 2.07 | 40.1 | 18.7 | 1105 problems (floating 1105) | 330 | 46% | 0.1 |
| smithsonian-1 | 24 | smooth | 407 | 37% | 13% | 0.522 | 1.74 | 11.29 | 1.38 | 51.5 | 18.7 | passes | 1 | 31% | 5.0 |
| smithsonian-1 | 24 | plain | 868 | 75% | 0% | 0.888 | 0.32 | 1.10 | 1.00 | 44.1 | 15.9 | passes | 1 | 29% | 2.0 |
| smithsonian-1 | 24 | greedy | 414 | 91% | 0% | 0.914 | 0.22 | 0.41 | 0.59 | 46.8 | 10.8 | 314 problems (floating 314) | 80 | 26% | 0.0 |
| smithsonian-1 | 48 | smooth | 7,713 | 99% | 11% | 0.961 | 0.21 | 0.40 | 0.51 | 42.1 | 7.4 | passes | 1 | 26% | 26.6 |
| smithsonian-1 | 48 | plain | 7,345 | 100% | 0% | 0.960 | 0.19 | 0.36 | 0.47 | 43.4 | 7.2 | passes | 1 | 26% | 70.8 |
| smithsonian-1 | 48 | greedy | 2,482 | 95% | 0% | 0.955 | 0.23 | 0.40 | 0.60 | 44.7 | 7.6 | 40 problems (floating 40) | 37 | 51% | 0.3 |
| smithsonian-2 | 24 | smooth | 0 | 0% | 0% | — | — | — | — | — | — | nothing laid | 0 | — | 1.9 |
| smithsonian-2 | 24 | plain | 0 | 0% | 0% | — | — | — | — | — | — | nothing laid | 0 | — | 1.8 |
| smithsonian-2 | 24 | greedy | 19 | 95% | 0% | 0.666 | 0.40 | 2.37 | 0.63 | 60.9 | 10.3 | 10 problems (floating 10) | 11 | 32% | 0.0 |
| smithsonian-2 | 24 | outside | 328 | — | 27% | 0.616 | 0.36 | 0.65 | 1.10 | 36.8 | 8.6 | passes | 46 | 41% | 279.2 |
| smithsonian-2 | 48 | smooth | 405 | 93% | 34% | 0.565 | 1.61 | 13.34 | 0.50 | 58.7 | 10.1 | passes | 1 | 44% | 3.8 |
| smithsonian-2 | 48 | plain | 315 | 93% | 0% | 0.565 | 1.61 | 13.50 | 0.44 | 60.9 | 9.5 | passes | 1 | 54% | 2.6 |
| smithsonian-2 | 48 | greedy | 125 | 87% | 0% | 0.561 | 1.65 | 13.50 | 0.63 | 62.3 | 9.8 | 20 problems (floating 20) | 3 | 56% | 0.0 |
| spot | 24 | smooth | 1,005 | 100% | 22% | 0.930 | 0.18 | 0.35 | 0.49 | 38.3 | 11.6 | passes | 1 | 41% | 4.0 |
| spot | 24 | plain | 755 | 100% | 0% | 0.925 | 0.19 | 0.35 | 0.46 | 39.8 | 10.0 | passes | 1 | 46% | 1.0 |
| spot | 24 | greedy | 330 | 97% | 0% | 0.909 | 0.22 | 0.38 | 0.60 | 41.2 | 11.1 | 11 problems (floating 11) | 8 | 69% | 0.0 |
| spot | 24 | outside | 1,171 | — | 10% | 0.814 | 0.49 | 0.75 | 1.17 | 39.6 | 9.1 | passes | 1 | 52% | 623.0 |
| spot | 48 | smooth | 4,787 | 100% | 22% | 0.954 | 0.22 | 0.39 | 0.54 | 39.8 | 10.2 | passes | 1 | 46% | 27.6 |
| spot | 48 | plain | 3,664 | 100% | 0% | 0.955 | 0.20 | 0.36 | 0.48 | 41.2 | 9.1 | passes | 1 | 53% | 20.2 |
| spot | 48 | greedy | 1,802 | 98% | 0% | 0.948 | 0.24 | 0.39 | 0.61 | 42.6 | 9.7 | 8 problems (floating 8) | 5 | 60% | 0.2 |
| stanford-bunny | 24 | smooth | 985 | 98% | 32% | 0.887 | 0.29 | 1.59 | 0.54 | 44.7 | — | passes | 1 | 46% | 4.7 |
| stanford-bunny | 24 | plain | 654 | 99% | 0% | 0.923 | 0.20 | 0.38 | 0.48 | 45.4 | — | passes | 1 | 59% | 1.2 |
| stanford-bunny | 24 | greedy | 341 | 97% | 0% | 0.913 | 0.24 | 0.41 | 0.62 | 47.2 | — | 19 problems (floating 19) | 19 | 61% | 0.0 |
| stanford-bunny | 24 | outside | 1,658 | — | 21% | 0.814 | 0.52 | 0.76 | 1.25 | 42.3 | — | passes | 1 | 35% | 947.9 |
| stanford-bunny | 48 | smooth | 4,887 | 100% | 28% | 0.959 | 0.22 | 0.39 | 0.58 | 41.6 | — | passes | 1 | 53% | 22.3 |
| stanford-bunny | 48 | plain | 3,451 | 100% | 0% | 0.964 | 0.20 | 0.35 | 0.51 | 43.1 | — | passes | 1 | 66% | 19.1 |
| stanford-bunny | 48 | greedy | 2,208 | 98% | 0% | 0.957 | 0.25 | 0.40 | 0.64 | 47.1 | — | 115 problems (floating 115) | 25 | 56% | 0.2 |
| toy-car | 24 | smooth | 444 | 73% | 27% | 0.705 | 0.97 | 4.95 | 2.62 | 45.5 | 24.4 | passes | 1 | 36% | 7.0 |
| toy-car | 24 | plain | 485 | 97% | 0% | 0.825 | 0.56 | 1.96 | 2.49 | 44.7 | 22.0 | passes | 1 | 32% | 5.8 |
| toy-car | 24 | greedy | 204 | 95% | 0% | 0.827 | 0.59 | 2.27 | 2.48 | 43.3 | 22.0 | passes | 5 | 48% | 0.0 |
| toy-car | 24 | outside | 724 | — | 23% | 0.801 | 0.39 | 0.62 | 1.14 | 34.9 | 17.1 | passes | 46 | 32% | 1535.8 |
| toy-car | 48 | smooth | 2,745 | 98% | 24% | 0.851 | 0.99 | 4.13 | 5.16 | 37.5 | 21.6 | passes | 1 | 37% | 54.0 |
| toy-car | 48 | plain | 2,155 | 98% | 0% | 0.844 | 0.99 | 4.02 | 4.95 | 38.5 | 20.7 | passes | 1 | 39% | 15.1 |
| toy-car | 48 | greedy | 1,025 | 97% | 0% | 0.846 | 1.00 | 3.85 | 4.94 | 40.8 | 20.3 | 27 problems (floating 27) | 23 | 54% | 0.0 |
| utah-teapot | 24 | smooth | 607 | 98% | 30% | 0.891 | 0.25 | 1.20 | 0.58 | 46.7 | — | passes | 1 | 46% | 1.7 |
| utah-teapot | 24 | plain | 383 | 98% | 0% | 0.890 | 0.24 | 0.96 | 0.55 | 49.0 | — | passes | 1 | 59% | 0.4 |
| utah-teapot | 24 | greedy | 201 | 98% | 0% | 0.894 | 0.22 | 0.39 | 0.64 | 48.2 | — | 41 problems (floating 41) | 17 | 37% | 0.0 |
| utah-teapot | 24 | outside | 769 | — | 27% | 0.790 | 0.47 | 0.69 | 1.13 | 41.1 | — | passes | 1 | 42% | 201.3 |
| utah-teapot | 48 | smooth | 3,310 | 99% | 33% | 0.923 | 0.30 | 0.70 | 0.59 | 43.9 | — | passes | 1 | 38% | 16.7 |
| utah-teapot | 48 | plain | 2,117 | 99% | 0% | 0.921 | 0.27 | 0.55 | 0.53 | 46.2 | — | passes | 1 | 56% | 6.3 |
| utah-teapot | 48 | greedy | 1,212 | 98% | 0% | 0.931 | 0.25 | 0.43 | 0.68 | 49.4 | — | 180 problems (floating 180) | 31 | 34% | 0.1 |

## Sources

All read on 2026-10-15.

**Tools**

[st-sculpture]: https://studiohelp.bricklink.com/hc/en-us/articles/6508264220183
[nieman]: https://niemansculpt.redwoodlug.org/
[nieman-guide]: https://niemansculpt.redwoodlug.org/using-niemansculpt/
[nieman-dl]: https://niemansculpt.redwoodlug.org/download
[bricker]: https://superhivemarket.com/products/bricker
[bricker-docs]: https://superhivemarket.com/products/bricker/docs
[bricker-ratings]: https://superhivemarket.com/products/bricker/ratings
[mecalizer]: https://www.mecabricks.com/en/shop/product/7
[lz]: https://github.com/hbmartin/legolization
[bricksolvr]: https://bricksolvr.com/
[drububu]: https://drububu.com/miscellaneous/legolizer/index.html
[lsculpt]: https://wiki.ldraw.org/wiki/LSculpt
[bmw]: https://apps.apple.com/us/app/brick-my-world/id6739494216
[fabrickation]: https://hpi.de/baudisch/projects/fabrickation.html
[hpi]: https://github.com/ad-si/Brickify
[lego-gen]: https://superhivemarket.com/products/lego-generator-
[tripo-node]: https://comfy.icu/node/TripoStylizeModel
[img2lego]: https://github.com/giorgioguttilla/img2lego
[brickalize]: https://github.com/CreativeMindstorms/brickalize
[brickr-qt]: https://github.com/Daekkyn/brickr
[cv2ldr]: https://github.com/pennyforge/ColouredVoxels2LDR
[mosaic40179]: https://www.lego.com/en-us/product/40179
[o2s]: https://github.com/LucasDower/ObjToSchematic
[o2s2]: https://objtoschematic.com/
[bricker-builds]: https://brickerbuilds.com/

**Research**

[gower]: https://miis.maths.ox.ac.uk/623/1/LegoModelAutomation.pdf
[testuz]: https://infoscience.epfl.ch/record/189856/files/lego.pdf
[luo]: https://history.siggraph.org/?p=210389
[luo-slides]: https://www.slideshare.net/slideshow/legolization-optimizing-lego-designs-siggraph-asia-2015/54893421
[kollsker]: https://orbit.dtu.dk/en/publications/c51c9ca2-06d0-4f73-9c3c-3641f1e12124
[zhou]: https://staff.ustc.edu.cn/~xjchen99/2019cgf-lego-zhou.pdf
[ljubic]: https://lgm.fri.uni-lj.si/wp-content/uploads/2025/09/244517379.pdf
[lambrecht]: https://lego.bldesign.org/LSculpt/lambrecht_legovoxels.pdf
[image2lego]: https://ar5iv.labs.arxiv.org/html/2108.08477
[stablelego]: https://arxiv.org/html/2402.10711
[bgpt]: https://arxiv.org/html/2505.05469
[legoace]: https://huggingface.co/VAST-AI/LegoACE
[stable]: https://arxiv.org/html/2605.06947
[banything]: https://arxiv.org/html/2605.26182
[resem]: https://arxiv.org/html/2608.09597v1
[legomaker]: https://api.crossref.org/works/10.1145%2F3763285
[bbh]: https://brickbuildershandbook.com/all-about-lego-sculptures/

**Techniques**

[lego-illegal]: https://www.lego.com/en-us/service/help-topics/article/using-illegal-building-techniques-in-lego-ideas-challenges
[berard]: http://bramlambrecht.com/tmp/jamieberard-brickstress-bf06.pdf
[bn-illegal]: https://bricknerd.com/home/illegal-snot-stressful-techniques-for-sideways-building-9-7-23
[bn-math]: https://bricknerd.com/home/hidden-math-the-numbers-that-make-lego-work-6-10-22
[ba-snot]: https://brickarchitect.com/parts/category-3
[ward]: https://www.brickpile.com/wp-content/uploads/2018/07/brick-geometry-bbtb2018.pdf
[stonewars-t]: https://stonewars.com/news/illegal-building-technique-lego-ford-model-t/

**Builders**

[arctic]: https://arctic-shift.photon-reddit.com/
[r-house]: https://www.reddit.com/r/lego/comments/1k4dorw/
[r-parts]: https://www.reddit.com/r/lego/comments/1ja5uj1/
[r-legofy]: https://www.reddit.com/r/lego/comments/1bzndq2/
[r-brickify]: https://www.reddit.com/r/DigitalLego/comments/1qkloni/
[r-brickformer]: https://www.reddit.com/r/lego/comments/1llpnhh/
[r-plates]: https://www.reddit.com/r/DigitalLego/comments/1soz4so/
[r-seams]: https://www.reddit.com/r/DigitalLego/comments/1w8doc3/
[r-illegal]: https://www.reddit.com/r/lego/comments/1rqjklv/
[r-illegal2]: https://www.reddit.com/r/lego/comments/1s0et9w/
[hn-legogpt]: https://news.ycombinator.com/item?id=43933891
[hn-legogpt-c]: https://news.ycombinator.com/item?id=43934427
[hn-image2lego]: https://news.ycombinator.com/item?id=28273015
[hn-brickit1]: https://news.ycombinator.com/item?id=27693560
[hn-brickit2]: https://news.ycombinator.com/item?id=32796324
[hn-conv]: https://news.ycombinator.com/item?id=19299861
[hn-onhand]: https://news.ycombinator.com/item?id=49938598
[vice-legoizer]: https://www.vice.com/en/article/make-any-image-into-lego-art-with-the-legoizer/

**Models**

[m-stanford]: http://graphics.stanford.edu/data/3Dscanrep/
[m-teapot]: https://github.com/alecjacobson/common-3d-test-models
[m-crane]: https://www.cs.cmu.edu/~kmcrane/Projects/ModelRepository/
[m-fox]: https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Fox
[m-truck]: https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CesiumMilkTruck
[m-toycar]: https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/ToyCar
[m-avocado]: https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Avocado
[m-kenney]: https://kenney.nl/assets/mini-characters
[m-hayes]: https://npg.si.edu/object/npg_NPG.76.27
[m-x1]: https://airandspace.si.edu/collection-objects/bell-x-1/nasm_A19510007000
[m-benchy]: https://www.3dbenchy.com/license/
[m-tholos]: https://sketchfab.com/3d-models/greek-tholos-b4fbe06384ba439e93643fc8818e5da4

**Files of other kinds** (section 12), fetched 2026-10-20

[3mf-samples]: https://github.com/3MFConsortium/3mf-samples (commit 665e20d, BSD-2-Clause: `examples/material/dodeca_chain_loop_color.3mf`, `multipletextures.3mf`, `pyramid_vertexcolor.3mf`, `examples/production/cube_gears_prod.3mf`)
[voxel-model]: https://github.com/ephtracy/voxel-model (commit 3bff8fe, MIT: `vox/character/chr_knight.vox`, `vox/anim/T-Rex.vox`, `vox/scan/dragon.vox`, `vox/monument/monu1.vox`, `vox/procedure/menger.vox`)
[dot-vox]: https://github.com/dust-engine/dot_vox (commit 27673ab, MIT: `src/resources/axes.vox`, a MagicaVoxel 0.99 scene of ten shapes)
[ogt-vox]: https://github.com/jpaver/opengametools/blob/master/src/ogt_vox.h (its `k_default_vox_palette`, against which MagicaVoxel's own palette here was checked)
