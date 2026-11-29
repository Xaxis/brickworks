# Sections

A builder builds one section at a time. A set's parts come in numbered
bags, and each bag builds a part of the model: the base, a wall, the roof,
a wing built in the hand and put on. The owner asked for the CAD to do the
same (2026-10-16): to "intelligently break out sections" a builder can
"separate out and evaluate individually".

Brickworks does four things with sections. Each works with the assistant
switched off; each is also a tool a Claude session has.

| In the window | Over MCP | What it does |
|---|---|---|
| Build, Suggest sections | `suggest_sections` | proposes how to split the model |
| the model tree's Accept, Merge, Split, rename | `make_sections` | makes them sub-assemblies, one undo |
| `Y`, Build, Break out the section | `break_out_section` | pulls one away to work on, puts it back |
| `Shift+Y`, View, Exploded view | — | draws every section apart |
| Build, Evaluate the section… | `evaluate_section` | weighs one alone |

## How a suggestion is made

Nothing here reads the model a third way. Two readings already exist and
are reused (`src/assembly/sections.gd`):

- **The booklet planner** (`Instructions`): what rests on what, which
  sub-builds a booklet builds on the side (a sub-model that holds together,
  a minifigure, a hose), and so the order sections come in.
- **The build check's joint graph**, as Balance builds it: stud joints as
  the lattice holds them (`Stability.contacts`, 36 shared cells to a stud,
  measured on a 2 x 4 on a 2 x 4) and pins, axles, balls, clips, hinges and
  glue (`Joints`), a pin worth two studs.

Then:

1. Parts that never part are one unit: a sub-assembly the file already has,
   when it fits in a section and is one piece, and each of the planner's
   sub-builds.
2. The booklet's own order is cut, not the model in space. A bag is a run
   of the build, so what a section needs is in it or an earlier one. Cut
   in space first, where the joint graph holds least, Sungnyemun came out
   as two halves side by side, each built onto the other.
3. A cut falls near every bag's worth, about one for every 90 parts (at
   least 2, at most 40), between half and 1.6 bags from the last, where
   least holds the units before it to the units after.
4. Each run is then its pieces by the joint graph, so each section is one
   piece. A piece under 0.3 of a bag goes in with one it is held to: its
   own run's first, then the run before, then the run after. One the
   graph holds to nothing goes with what the planner says it rests on.
   Parts held by nothing at all are Loose parts; minifigures are a
   section of their own, as a set bags them.
5. Sections are numbered so each comes after every one it needs, by the
   planner's needs less its guesses; where two need each other, the one
   begun first comes first.
6. Each is named by where it is: Base, Top, Left side, Front, Back, Upper
   part, or the name of the sub-model it is (not a file's "subModel-48").
   The way it comes off is up when it stands on the rest's studs and
   nothing stands on it, and otherwise out the side of the model it is on.

## Breaking out and putting back

`Y` moves the chosen sub-assembly away from the model the way it comes off:
up two bricks clear of the top, or two studs clear of the side. It moves by
whole studs across and whole bricks up, so it stays on the lattice and a
part put on it snaps as anywhere. It is one undo step.

Where each part stood is kept with the model (`BrickWorld.broken_out`) and
carried by the history, so undo and redo keep it right. `Y` again puts
each part back exactly where it was: the stored transform, not the moved
one minus the offset. A part added or moved on its own while the section
was out goes back by the offset. The whole section slid on while it is out
(every part of it by one move, nothing else of the model with it) still
goes back where it came from: its offset takes the slide, in the same undo
(`Assemblies.out_follow`; up to sectfix, 2026-11-28, its home moved
with it, and 21016-1's Base slid up a brick was written into Middle). A
turn of the whole, or a move of the model round it too, is a change of the
model, and its home goes with it. Putting back is one more undo step.

While a section is out its place is kept for it, as a part's is: nothing
else is put down, moved or turned there. With the section entered, what
goes back with it (its own parts, and what the person puts into it: a click
from the bin, a paste, Strengthen, a pattern) must have room where it goes
back to instead: above the ground, clear of the model and of other sections'
places. Everything else is kept from the section's place as when it is not
entered. Which is which is the part's own membership, never how it was put
down: a sticker, a print, Fit, the AI's add and a figure from the bin go in
no section, and moving a part of the model into the section's place with it
entered (Select all and the arrows, a hinge, `edit_model`, a session's
`move_bricks`) was let through until sectgap4 (2026-11-29, sgrev's F1 and
F2): Put back was then refused, and the file held the part where the
section goes. Select all and Select by keep to the sub-assembly entered,
as a click and a box always did. The whole section entered slid (Select
all and the arrows) is let through, as its offset takes the slide; turned
whole (R, T, a typed turn) it goes back turned, so it must have room there,
and is refused naming what is in the way. A Put back refused says what is
in the way: a part of the section that would go back below the ground, a
part of another section out, or the part built there, by name and number.
Put every section back puts back what it can and says the first refusal's
words, and how many more stay out; it said "nothing is broken out".

Since sectgap5 (2026-11-29, sgrev2's F1-F3) that is one gate, read by
membership alone. `BrickLattice.kept_met` asks of any boxes: are they where
a section out goes back to (every member's home, entered or not), and, for
a part that goes back with a section, is where it would go back to free
(above the ground, clear of other homes and of the parts standing)? Every
writer of a part's place asks it through `room_for`, `collides_boxes` or
`kept_met` itself: a click from the bin, a drag, the arrows, a turn, a
hinge, a paste, a swap, Fit, a figure, Simple's lift and drop, Strengthen,
a pattern, the AI's `edit_model` (its check keys the reserve into its own
lattice, so the worker reads the parts standing too), a session's
`move_bricks`, Build together's own place, and a flexible part laid (Lay
flex, a session's `lay_flex`: it lies over the model, so only this stops
it, "Not laid: it would cross where a section that is out goes back to").
A part of a section out
moved alone, entered or not, takes its own home with it, as moving a part
of a sub-assembly edits the sub-assembly: it is let through where it has
room going back, and refused naming what is in the way where not. A part
put into a section out in the model tree (or taken out of one) keeps its
place in the model: it is shown moved out with the section, so the file
still has it where it was built; with no room out there nothing moves and
the status line says what is in the way ("Not moved: ... put that section
back first, then move it in"). Up to sectgap5 it stayed where it stood and
was saved 96 LDU lower, below the ground.

A session's writers go through the same table since sectgap6 (2026-11-29,
sgrev3's F1-F3). The assemblies a session names are tagged at its save,
pose_model and animate_model, and at the end of a design: a tag that would
put a part into a section out, or take one out of it, is left undone and
said to the session ("Left out of the assemblies while a section is broken
out: ..."), and made at the next save or pose once the section is back.
Every tag is a step of the history, so Undo takes it back. Before, Beside
was tagged into Tower while Tower was out: Save wrote it 96 LDU under the
floor, Put back was refused, and no Undo reached the tag. A part an edit
swaps in takes the old part's sub-assembly, and one `edit_selection` puts
down takes the selection's, so the edit's check asks each where it would go
back with that section, as a part a person puts into one is asked. Find and
Replace (and `replace_parts`) asks the table too, as it asked only what
stands where the new part goes. An arrow nudge refused by a
place kept says what is in the way and how to make room ("no room that way:
the Brick 2 x 4 (#3) of Tower would go back into the Brick 2 x 4 (#2) when
Tower is put back: move that part, or put Tower back first"), and lights
it. It stays refused rather than moving the part's home with it: a drag of
one member is refused where its home has no room, and the nudge keeps to
the same rule.

Two sections out go back in either order. What a section meets where it
stands is allowed to meet it again on the way back (a stud in its tube),
and so is what it meets of a section already out, where that one goes:
21016-1's Middle, out after Base, was refused "something was built where
Middle goes" once Base was back, when only Base was (sectfix). Each break
out and put back carries its sub-models' light and view frames in its own
step, so two made before the window's follow runs (Put back all, its MCP
call) write each where it goes: before, Car#1 then Car#2 out of cf3_cars
wrote wing.ldr's light 180 LDU off.

A file saved, autosaved or exported while a section is out is written with
the section in place. Other programs never see a model pulled apart.
Everything else that reads the model as built does too
(`BrickWorld.home_of`): the build order a Save, an Export, .io, Share and the
challenge test write (planned from `copy_paced`, which twins each part at
home), the one-frame plan a step edit, the booklet and a session's steps
take (`Instructions.plan` plans a copy at home), the booklet's pictures, the
build video, a 3D file, the model's size and weight, and Copy: the
clipboard, the LDraw put on the system clipboard, another tab's paste and a
sub-assembly kept on a shelf carry the section where it goes, its lights'
frames brought home with it (sectout, 2026-11-28). Lifting a selection
and Duplicate take the parts where they are shown, as they go down beside
what the person sees. Which parts are out is worked out once and kept
until a path is written or a section goes out, back or on, so reading the
model as built costs an edit nothing more: the size and weight read each
out part's offset beside the part, with no copy of the model (on Orthanc
sectout's twins cost 214 ms of each edit, 23 ms with none out).

## Not holding the window

A model of 600 parts or more is read on a worker, as the build check is:
from copies of the model and its lattice, every part's geometry loaded and
the tables filled first, the library holding new arrivals aside. The
Working bar says "Suggesting sections… 3 of 8" with Cancel; what is left
on the window's thread is paced. On 10179-1 (5,266 parts, 15 to 16 s on
the desktop) the window's own work in any frame was at most 35 ms (the
two copies), and a new suggestion redraws only its own rows of the model
tree (29 ms; the whole tree of 392 sub-assemblies was 62). 500 to 640
frames were drawn meanwhile. On this box, loaded to 40, the longest of
them was 94 to 142 ms, as long as idle frames of the same model were (69
to 173 ms). Over MCP the call becomes a job past 20 s, as every tool does.

In a browser (a local export drawn in software, on this loaded box),
`tools/web/sections_flow.mjs --timing` on 10179-1, counting from the press
of Suggest sections, with the same page idle first, model tree open:

| | Took | Longest frame of the app's own work | Frames over 100 ms |
|---|---|---|---|
| before (2026-10-17, 02:59) | 122 s, counted from before the button was found | 7,299 ms | 49 |
| the rows walked once (f303a3b) | 30 s | 146 ms | 4, against 0 idle with the tree folded |
| the rows kept until the tree changes | 44 s | 271 ms | 5, against 1 in 15 s idle |

The 7.3 s frame came the moment the tree, with 10179-1's 392 sub-assembly
rows, was open and in view, not at the end of the worker's run: the page
was told where each row is by asking the tree for it a row at a time, each
a search of the whole tree, twice a second. The CPU profile cannot name a
GDScript function (the page's thread is WebAssembly and WebGL calls); the
moment, the laps of the window's own work (none over 51 ms) and its going
away with the rows walked once say what it was. What is left over 100 ms
is the press itself (271 ms: the Working bar shown and the parts found)
and the frame the model and its lattice are copied in for the worker.

## The exploded view

`Shift+Y` draws every section apart, each lifted by its place in the
stack, lowest least, and spread out from the middle, over 0.6 s, and
back. Only the picture moves (`BrickWorld.set_drawn`, as Simulate uses):
the model, the history and the file do not change. A change to the model
puts it back together at once.

The view frames everything as it is drawn apart, and goes back to where
it was after. A click picks what is drawn under the pointer: the lattice
is asked once for each way the sections moved, the ray moved back by it,
and the nearest part moved that way wins. So a section is chosen where it
is seen, at the level the sections are in, and Evaluate the section… and
`Y` work on it. The selection's outline is drawn round the parts where
they are drawn.

## Evaluating a section

Evaluate the section… shows the chosen one on its own:

- its parts as the parts list counts them, its lots and its weight;
- whether it holds together: one piece by the joint graph, and by the build
  check run on it alone (`check_design`'s check);
- whether it stands built on its own base (Balance);
- what joins it to the rest, in studs and pins, and what that carries: a
  stud is trusted with 80 g (Stability's working load);
- how many steps it takes alone, as the booklet would build it.

Its parts list, its BrickLink wanted list and its own booklet are a click
away, written by the same code as the whole model's.

## Measured

`src/dev/sections_probe.gd` on four sets from `vendor/omr/files`, chosen
once: one built as one model, one with its author's sub-models, one
Technic, one big. Desktop, 2026-10-17, on a loaded machine.

| Set | Parts | Sections | Sizes | Suggest | Need a later one |
|---|---|---|---|---|---|
| 21016-1 Sungnyemun, one model | 325 | 3 | 82 to 127 | 0.1 to 0.2 s | none |
| 31025-1 Mountain Hut, 10 sub-models | 549 | 5, a minifigure, 25 loose | 33 to 275 | 0.2 to 0.3 s | none |
| 42093-1 Corvette, Technic | 576 | 5, inside its one sub-model | 56 to 164 | 2 to 4 s | 3 of 5 |
| 10179-1, 5,266 parts | 5,266 | 42 and 254 loose parts | 46 to 299 | 9 to 15 s | 21 of 43 |

On all four:

- every part is in exactly one suggestion;
- the parts as the parts list counts them, and the grams, add up to the
  whole model's: 325, 549, 576 and 5,266; 255.8 g, 630.9 g, 660.7 g and
  7,424.6 g;
- each section is one piece to the build check run on it alone: all of
  them on the three smaller sets, 40 of 42 on 10179-1 (one holds 4 parts
  its file has off their studs);
- each has its own steps, as the booklet would build it alone;
- accepted, they are sub-assemblies in one undo step, undone and redone
  whole;
- two sections each, one up and one to the side, broken out by whole
  studs and bricks in one undo step, a file written meanwhile the same as
  before, put back with every part where it was to the bit, each way
  undone and redone;
- the exploded view draws every part apart and changes nothing of the
  model, its history or its file;
- `suggest_sections`, `evaluate_section`, `make_sections` and
  `break_out_section` over MCP, the first two changing nothing
  (`read_only_probe` too).

Sungnyemun's Base, its own booklet: 36 steps, written by the booklet's own
code with the rest of the model left out.

Pictures, drawn by the GPU: `bench/results/sections-2026-10-16/shots/`.

In a browser, `tools/web/sections_flow.mjs` on a local export of the web
build, by clicks and keys on 21016-1: Suggest sections in the model tree
(3, covering all 325 parts), a click on a suggestion selecting its 127
parts, a double-click renaming one, Split (3 to 4) and Merge (back to 3),
Accept all (3 sub-assemblies), Evaluate… on one (144 parts, 105 g, one
piece, 38 steps), `Y` out and `Y` back with every part where it was, each
way undone and redone, `Shift+Y` apart and together, and three undos back
to the model as it opened. Pictures in `bench/results/sections-2026-10-16/web/`.

## What is left

- Interlocked models. A Technic frame or a UCS hull is sub-models that
  need each other both ways; 3 of the Corvette's 5 sections and 21 of
  10179-1's 43 need a later one. No cut along the build order fixes that.
- Loose parts. The joint graph reads studs, pins, axles, clips and
  hinges, not a tile held from the side or a tyre on its rim. On 10179-1,
  254 parts it holds to nothing are a section of loose parts.

## For other code

`Sections.graph_of(bricks, library, lattice)` is the joint graph with
nothing of the window: studs (rigid, but a single round stud turns),
`turns` (hinges, turntables, clips on bars, balls), `pins` (plugs in
sockets; a pin turns, an axle in a cross hole does not, and it does not
tell them apart) and `fixed` (glue, a hose's pieces, magnets).
`Sections.break_out(path)` and `break_out_parts(ids)` pull a section or
any parts off the way they come off; `put_back(key)` puts them back.

