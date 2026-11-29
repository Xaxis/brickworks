# Pipeline

The Python side: LDraw in, mesh cache and catalogue out.

<!-- covers: cli:build the meshes, cli:update the parts, cli:a month's new parts probe, cli:check the gear table, cli:check the track table, cli:refresh the catalogue, cli:pack the web parts, cli:upload parts to storage, cli:build the exact shapes, cli:export for linux, cli:export for windows, cli:export for macos -->

## Sub-features

- `build the meshes`: every LDraw part flattened, wound consistently, split into one
  surface per colour role, voxelised onto the 2 LDU lattice, and written as `.lbm`
  with its connectors, boxes and sockets. ~27,000 files, ~45 minutes, 1.1 GB.
  A corner's normal is its smoothing group's faces weighted by their angle there
  (`geometry._corner_weights`; slivers under 1/64 LDU across count with the square
  of their width), so a 16-sided ring's normals point straight out whichever way
  LDraw cut its quads (by area they leaned 3.75 degrees, meshnormals 2026-11-28).
  The app's builder of made parts (`PartForge._normals`) does the same arithmetic;
  a change to either is a change to both, then `tools/element_pipeline.sh` (numpy)
  and `element_files_probe`, which holds the two byte for byte.
  `--joints-from DIR` redraws every part and keeps DIR's joints byte for byte
  (`meshfile.with_joints`) and its exact shapes under the new hashes: 15 minutes on
  8 workers, for a change to how parts are drawn and nothing else.
- `refresh the catalogue`: `assets/generated/catalogue.json` (14 MB) — the index the
  app searches, with each part's title, category and size — and `colors.json`
  (86 KB), through `write_colors`, the one writer of it: `build_meshes.py` calls
  the same function, and the two copies there were before had drifted to the
  point where neither filled the cross-references. It prints a `colour join:`
  line (210 LDraw colours with a Rebrickable colour, 77 current, 185 with a LEGO®
  number, 197 a BrickLink number). `--colours` writes `colors.json` alone,
  without reading or rewriting the catalogue. See [parts](parts.md) for what each
  colour carries. After the catalogue it makes the knowledge from the same
  tables again (`knowledge`, `KNOWLEDGE`: `tools/minifig_sets.py` and
  `tools/set_sizes.py`, each into a `.new` beside its file, replaced only when
  the tool succeeded with something in its list), and fails, exit 1 and
  `refresh_catalogue FAILED: tools/X.py exited N: why, so X.json is the one
  from before this refresh`, when either cannot be made; the other is still
  made. `--dry-run` does all of it in a scratch folder (`TMPDIR`) and says
  what each file would change, writing nothing: on 2026-10-24, 3938 parts and
  1771 models, every file unchanged. `tests/test_refresh_catalogue.py` holds
  the knowledge step over stand-in tools (each made from the catalogue it was
  given; one failing, or writing an empty list, raised by name with its old
  file kept). It writes the checkout it is run in (`tree_of`: the nearest
  folder up from the working directory with `project.godot`), whichever copy
  of the script runs, and says which on its first line. Its `assets/generated`
  may be a link (a staging tree's private catalogue); a file in it that links
  out of that folder is refused before anything is written (`checkout.Outside`,
  exit 1, `refresh_catalogue FAILED, nothing written: ... not written through`), as is
  `write_colors` or the elements index given one by `build_meshes.py` or
  `update_parts.py`. A refresh in a staging tree once wrote the shared
  catalogue's `elements.json` through such a link (animals, 2026-11-07);
  `tests/test_refresh_catalogue.py` holds it.
- `update the parts`: `tools/update_parts.py` brings the library and the
  catalogue up to a month of LDraw without the full build. It fetches the
  official updates newer than the library's release notes (`models/NoteYYRRCA.txt`)
  and the Parts Tracker's unofficial zip, reads them as data (members that
  would land outside `parts/`, `p/` or `models/` are left out), compares each
  with the library's file by hash, works out every part that reaches a new or
  changed file through its references (as `ldraw/library.py` resolves them,
  so an unofficial file an official one shadows changes nothing), and builds
  those with `build_meshes._convert`. Meshes are added beside the others,
  entries merged, exact shapes carried, and `refresh_catalogue.refresh` run
  over the whole. Then the knowledge made from the catalogue again, as a
  refresh makes it (`refresh_catalogue.knowledge`: `minifig_sets.json` and
  `set_sizes.json`, into `--knowledge DIR`, `assets/knowledge` unless told):
  when either cannot be made the run still reports, then ends on
  `update_parts FAILED: tools/X.py exited N: why, so X.json is the one from
  before this refresh` and exits 1. It prints "N new parts: ..." for
  `CHANGELOG.md` and what to upload. `--dry-run` says all of it and writes
  nothing. Proves it when `tests/test_update_parts.py` passes (with the build
  and refresh stood in, a run remakes both knowledge files from the
  catalogue it wrote, and one tool failing fails the run, its old file
  kept), a second run says "0 new or changed",
  and `tools/probe.sh new_parts_probe N N N` places three of the new parts.
- `a month's new parts probe`: `tools/probe.sh ldrawnew_probe` takes a
  release's list (`tests/fixtures/ldraw/2026_10_11.txt`: `new RELEASE ID`
  and `moved RELEASE OLD NEW` lines, from LDraw's release notes) and holds
  each new part found by its number the three ways a person asks (the bin's
  search among its first six, Find a command's `part:` row, search_parts
  over MCP), with its mesh on disk; each moved number a redirect resolving
  to its new one; and the ten gallery models and ten sets (five of them
  naming moved numbers) opening. `-- --counts=FILE` writes each model's
  placed, bricks, unknown and moved counts: run it in this tree and in one
  on the library before, and the counts must be the same but for unknown
  falling and moved rising (a placed part holds the number it is drawn as;
  the number written, a "~Moved to" stub, is counted from the file). Each
  model saved unedited keeps its part lines as written. An alias LDraw
  keeps for old files (4723) counts as found when its part (3046) is. A new
  month adds its own list file and points `LIST` at it. LDraw 2026-10/11
  (ldrawnew, 2026-11-29): after the update 379 of 379 found each way (nine
  of them aliases) and 31 of 31 moves; before it 307 (LDraw's unofficial
  files) and 0 of 31; every model's placed and unknown counts the same, the
  five sets naming a moved number counting it as moved.
- `measure real sets' figures and sizes`: `tools/minifig_sets.py` writes
  `assets/knowledge/minifig_sets.json` from Rebrickable's inventories: each
  minifigure part's sets and how many of those are not a licence or a named cast
  (`CHARACTER_THEMES`, matched on every name of a theme's path), and the arms
  official figures put with a plain torso of each colour, read off the torso
  assemblies' names (3 minutes). `tools/set_sizes.py` writes
  `assets/knowledge/set_sizes.json`: every sub-model of each OMR set with a
  minifigure, measured in studs and plates (style.py's reader, 2 minutes).
  `tools/refresh_catalogue.py` runs both after each refresh (`--generated DIR`
  and `--out FILE` say which catalogue and where); `tools/export.sh` copies both beside the web
  build, which fetches them (`SetKnowledge.ensure`). Proves it when
  `part_choice_probe` reads them ("3938 parts", "1771").
- `check the track table`: `assets/ldraw/track_ends.json`, each train track's
  ends (place, direction, the joint's kind, a sleeper under a rails end) that
  `src/assembly/track_snap.gd` joins tracks by, measured from the parts' own
  geometry: a clip end (9V, 6 wide, 4 wide) by the face its tab reaches 6 to 12
  LDU past, a rails end (12V, 4.5V) by two rails ending a gauge apart, a
  roller coaster end by its flush face. `tools/track_ends.py check` measures
  again and fails when the table differs, a straight's ends are not 320 apart,
  or sixteen curves (four of the roller coaster's 90) do not close a circle;
  `tools/track_ends.py show ID` says one part's ends and how each was found.
  The parts no family takes are in its `left_out`, each with why.
- `check the gear table`: `assets/ldraw/gears.json`, the tooth counts, kinds and
  holes `src/assembly/mechanism.gd` reads (the catalogue says how many teeth a
  gear has only in its name). `tools/gears.py check` proves four things: every
  Technic part named with a tooth count is in the table or in its `not_gears`
  with a reason, and its count is the name's; every gear the table says has a
  hole has it on its axis in its own connectors (`connectivity.py`, read fresh
  from `vendor/ldraw`); a spur gear is 2.5 (N + 2) LDU across; and in real sets
  (needs `vendor/omr`) parallel gears near meshing stand 1.25 LDU a tooth apart.
  It ends on "gear table: 57 gears, 26 set aside, 0 problems" (the knob wheel the 57th). `tests/test_gears.py`
  runs the same checks, each also against a table broken on purpose, and the
  spacing on 42055, 42082 and 8020 (89 of 92 pairs within 0.3 LDU; at 1.3 LDU a
  tooth none are).
- `pack the web parts`: chooses which parts the WebAssembly build carries, smallest
  mesh first, with per-family caps so no family is absent entirely. Everything else
  is a fetch away at run time. Its catalogue marks `"exact": false` on each part
  whose exact shape is in no folder the build reads or fetches from (13,249 of
  29,668 on 2026-11-02), so the app never asks storage for one (`mark_exact`,
  `tests/test_web_pack_exact.py`); it says how many ("N without an exact shape").
- `upload parts to storage`: puts the rest in the Supabase bucket under
  content-hash names, cached for a year, so a name's bytes can never change.
  The exact shapes (`exact/<hash>.bwx`) go up beside the meshes: the web build
  fetches one for each part a check reads, and without them checks there by
  the lattice alone.
- `build the exact shapes`: `tools/build_exact.py --bricknet DIR --colliders DIR`
  writes `assets/generated/exact/<mesh hash>.bwx` for every part BrickNet has
  (15,417 shapes, 984 MB, about 20 minutes on 8 jobs; each collider group is the
  vertices its faces use, as BrickBench reads them, since BrickNet's files share
  vertices between groups — built from each group's own `v` lines it was 884 MB
  and most pieces lost corners): its convex colliders with
  their hulls' normals and edges, and its connector labels, in the app's frame.
  DIR is the `bricknet` package's `_data/v1` (MIT) and the folder of
  `<stem>.cvx.obj` its `python -m bricknet fetch-meshes` downloads; both are
  read as data, never run, and never committed. Needs numpy and scipy (a venv).
  The shared catalogue is not written: `--out` a copy of `assets/generated`
  (symlinks to the shared files and an `exact/` of its own) and merge that
  folder in. Proves it when `tests/test_build_exact.py` passes (a box's three
  axes and no face diagonal, a flat piece's axes, the app's frame, an alias's
  matrix, a piece taking the vertices its faces share with another's) and
  `src/dev/exact_probe.gd` passes on the result.

- `export for linux` / `windows` / `macos`: the raw exports.
  `tools/export.sh desktop` makes all three. Each carries the whole part
  library — a 70-104 MB binary beside a 995 MB `.pck` — so the app works with
  no network at all, which the web build cannot. What people download is made
  by `tools/release.py build` instead ([release](release.md)): from the
  commit, with only the meshes the catalogue names, packaged and read back.
  The macOS app from `tools/export.sh mac` carries Godot's own signature,
  which is malformed (release.md, Gotchas); give a Mac the release build.

## How to reach it

```sh
tools/fetch_data.sh                   # vendor/ldraw and vendor/rebrickable, first of all
tools/build_meshes.py                 # ~90 min on 20 cores; needs numpy and scipy
tools/build_meshes.py --only 3001 ... --out DIR   # just those parts
tools/merge_subbuild.py DIR ids.txt   # merge such a build back, with a safety check
tools/update_parts.py --dry-run       # what LDraw's newer update and unofficial zips would add
tools/update_parts.py                 # apply them: the new and changed parts only, minutes
tools/update_parts.py --zip Z... --ldraw DIR --out DIR   # given zips, on a copy
tools/gears.py check                  # the gear table against names, holes and sizes, ~3s
tools/gears.py measure                # spacing in every OMR Technic set (heavy: a minute or two)
tools/refresh_catalogue.py            # also joins colour availability, ~10s of it; then minifig_sets and set_sizes, ~5 min
tools/refresh_catalogue.py --dry-run  # all of it in a scratch folder: what would change, nothing written
tools/refresh_catalogue.py --colours  # colors.json alone (after tools/bricklink_colours.py)
tools/web_pack.py --list              # say what would be included, write nothing
tools/web_pack.py --budget 40         # stop at 40 MB
tools/storage_parts.py --check        # say what would be uploaded
tools/storage_parts.py --all          # re-upload everything
tools/export.sh desktop               # mac, linux and windows, ~10 min
tools/export.sh linux                 # one of them
```

## Gotchas

- **The Python tests silently skip the half that matters without numpy.** `python
  -m pytest -q` reports "45 passed, 25 skipped" on a bare interpreter, and the
  skipped ones are `test_collision_is_exact_on_the_lattice`,
  `test_lattice_divides_every_lego_dimension` and the rest of the occupancy
  cover — exactly what a change to `tools/ldraw/occupancy.py` needs. There is no
  `pip` or `ensurepip` here, so use `uv venv` and run pytest from it: all 70
  pass. A green suite with 25 skips is not a green suite.

- **A full mesh build is ~90 minutes and writes nothing until the end.** An
  interrupted run therefore costs the whole thing, but leaves the old catalogue
  consistent. `tools/merge_subbuild.py` exists for that: build the affected
  parts with `--only`, include a few hundred parts that did *not* change, and it
  refuses to merge unless every one of those comes out identical. It merges
  into the checkout it is run in (`tools/checkout.py`'s `tree_of`, as the
  refresh does) and says which; a catalogue file or folder it would write
  that links out of the folder it is named in (the catalogue, `parts/`,
  `exact/`, a mesh or an exact shape under a new mesh) refuses the whole
  merge before anything is written (`merge_subbuild FAILED, nothing written:
  ... not written through`, exit 1). It merged into its script's own
  checkout before, a worktree's link to the shared catalogue (2026-11-07);
  `tests/test_merge_subbuild.py` holds both, the link cases one each.

- **An LDraw update is minutes, not the full build (2026-10-22).** On a copy
  of the library and catalogue, the unofficial zip of 2026-10-22 (169 new and
  143 changed files against the 2026-10-05 one) built 205 parts, 81 of them
  new and 27 rebuilt only for a subpart or primitive they draw (3220 for
  `s/3220s02.dat`, two files down), in 194 s on 8 jobs at a load of 20. The
  official 2026-09 update on the library with its 162 new files taken out
  built 462 parts in 723 s at a load of 22-26: 341 reach a primitive or
  subpart that came with it. Every one of the 667 is byte for byte what
  `build_meshes.py --only` makes on the same library, entry and all after a
  refresh; the library it writes is `diff -r` equal to `fetch_data.sh`'s
  unzip of the same zips. Against the shipped catalogue 367 of the 462 match
  exactly, and the other 95 differ only in boxes and sockets: that catalogue's
  meshes predate the occupancy commits of 2026-10-17 and 18 (9 of 10 of them
  rebuild exactly with the code before those). A second run builds nothing.
- **A refresh rewrote every set kind until 2026-10-22.** `rebrickable.kinds`
  listed each kind's commonest parts in `most_common()` order, and ties came
  in the order a set of part numbers iterates, which changes with Python's
  hash seed. Ties now go by number, and a refresh of an unchanged catalogue
  changes nothing.
- **`build_meshes.py` rewrites `catalogue.json` from scratch**, which drops the
  colour availability and element fields. Always follow it with
  `tools/refresh_catalogue.py`.

- **Every LDraw file a tool reads goes through `ldraw.parser.read_text`**:
  UTF-8 as the spec says, Latin-1 for a file that is not. Read as Latin-1,
  54 names and 299 keywords said "ThÃ©oden" and "90Â°" (2026-10-20).
  `refresh_catalogue.py` re-reads names and keywords both, so a header fix
  needs no mesh build; `search_probe` fails on any name still misread.

- **The shipped catalogue predates shafts and bores (2026-10-10).** The round
  joints the checker forgives (`geometry.md`, `round joints`) are records in
  each part's `.lbm`, kinds `shaft` and `bore`, whose gender byte is a radius in
  quarter LDU and whose axis runs the round's length (`meshfile.py`). 17,539 of
  29,591 parts gain at least one, so until the meshes are rebuilt the checker
  forgives none of them and `joints_probe` fails its first five lines. The way
  in that was measured: the 2,379 of them the harvest, the shipped models and the
  techniques use, plus every bar, clip, hinge, turntable, antenna, flag,
  handle and holder by name, with 261 unchanged controls, built with `--only`
  in **343 s on 8 jobs**, then `merge_subbuild.py`: all 261 controls agreed.
  That leaves 15,160 parts without their rounds, so a full build is still owed
  (then `refresh_catalogue.py`, then `storage_parts.py` for the web, which has
  every changed mesh under a new name to upload).

- **A change to which holes a cover opens moves only parts with holes.**
  The covers fixed on 2026-10-11 (`geometry.md`: holes past the box limit,
  holes drawn without a peghole) were rebuilt without a full build. The
  candidates were read off the built `.lbm` files: every part whose cover
  was one box and has a `pin_hole`, `axle_hole` or a sideways bore of radius
  6, and every part with such a bore — 3,619 — plus 300 random controls.
  Built with `--only` in 396 s on 8 jobs, 2,571 changed (only `mesh` and
  `box_count`), and the other 1,348 came out identical before
  `merge_subbuild.py` took them. 2,376 new meshes, 196 MB, are for
  `storage_parts.py` to upload; `refresh_catalogue.py` afterwards changed no
  part.

- **A part whose bounding box is mostly air keeps its exact cover (2026-10-13).**
  Past the box limit a cover was the part's bounding box, holes carved. For a
  quarter ring of 140 (24121, 472 boxes exact) that was solid inside its
  teeth, so the pinion that turns a ring from inside overlapped it, and so did
  the quarter beside it: `check_design` refused the ring LEGO® set 42055 builds.
  `to_boxes` now keeps a part's own cells, up to `CARVED_LIMIT` boxes, when its
  box is more than `MOSTLY_AIR` (3) times them
  (`test_a_quarter_ring_keeps_its_inside_open`). Rebuilt so far with `--only`:
  24121, 24121d01, 24121d02, 24121d03 and 78442, with 200 random controls (140
  s on 6 jobs; every control agreed about its connectors; 33 differ in geometry
  because the library has moved since the shipped build, as `merge_subbuild.py`
  says). The orrery's worktree merged them into a catalogue of its own; the
  shared catalogue still needs the same `merge_subbuild.py` run and the five
  new meshes uploaded (`storage_parts.py`). The other parts the rule changes
  (round plates, dishes, curved track, anything whose cover was a carved box)
  are found by the next full build, or a scan of the built covers whose box is
  a bounding box.

- **A pale face on a black right-hand wedge is the sun, not the mirror.** A
  design stopped using 41769a (Wing 2 x 4 Right) for a "near-white cut face".
  Its body is 41770a's subpart under `-1 0 0 / 0 1 0 / 0 0 1`, so the
  reflection was suspected, and measured (2026-10-12): every one of its 521
  triangles has a twin in 41770a's mesh mirrored, facing the mirrored way,
  normals within 3°; the same for 41769b, 43722a and 3935. Across the
  catalogue, the 10,375 parts that reach a part or subpart through a mirror
  have normals against their winding no more often than the 18,051 that do
  not (8.9% of parts and 0.018% of triangles against 8.3% and 0.037%; those
  are slivers, not mirrors), and none is inside out: the 58 with a negative
  signed volume are formed stickers and open panels, whose volume means
  nothing, as are the plain 57. In black, turned all four ways, the two hands
  are drawn within 0.006 L of each other in all seven of the assistant's
  views on both renderers, with no pixel past L 0.80. What does go pale is a
  flat black top at the mirror angle to the main view's sun: 30% of a part
  past L 0.6 (to 0.81) from yaw 245, 35 up. Swapping the two rows of parts
  moved that 30% from the right hand to the left: it follows where a part
  stands, and a symmetric model stands its wings on opposite sides. Nothing
  was rebuilt. `test_a_mirrored_twin_is_drawn_as_its_twins_reflection` is
  the only test that fails if `geometry.flatten` stops counting a mirror.

- **A change to the room round bars moves only parts with a sideways bar.**
  The cover rule of 2026-10-12 (`geometry.md`: a bar in a loop) was rebuilt
  without a full build. The candidates were the 4,318 parts whose built
  `.lbm` has a shaft of radius 3 to 5 across the stud axis, each covered both
  ways from the library (the old way is the new code with `bars` returning
  nothing): 511 covers changed, 187 for a filled loop and 324 for a bar in a
  bounding box. Those 511 and 308 controls (150 with such a shaft that did not
  change, 150 random, and 2432, 3839b, 2921, 3062b, 4085c, 60897, 3941 and
  30374) built with `--only` in 110 s on 8 jobs; only `mesh` and `box_count`
  moved, every new cover lies inside the old one, and all 308 controls came
  out identical before `merge_subbuild.py` took them. 478 new meshes, 34.7
  MB, are for `storage_parts.py` to upload; `refresh_catalogue.py` afterwards
  changed no part. The boxes of the 511 went from 6,152 to 26,483, the most
  360 (80566, a curved roller coaster track, whose rails are bars at an angle
  carved as staircases); `element_pipeline.sh` writes the same
  `pipeline.json`.

- **`merge_subbuild.py` dropped a field it did not know refresh added.** It
  carries over a fixed list of refresh-only fields, and `in_sets` was missing,
  so the merge above first took it off 1,239 parts, which search and the bin
  rank by. It is in the list now; check a merge with a diff of the field names.

## How to check it

Static:

```sh
pyright                                            # 0 errors, 3 warnings (numpy/scipy absent)
python3 -m pytest tests/ -q                        # or:
python3 tools/minitest.py tests/test_ldraw.py      # 65 passed, 38 skipped (103 passed with numpy)
```

`tests/test_ldraw.py` is the real check on this area: it measures the shipped
geometry rather than quoting a wiki. Stud pitch 8 mm, brick 9.6 mm, plate a third
of a brick, −Y up, studs pointing up, tubes pointing down and sitting between
studs, no degenerate triangles, the official colours, a redirect still rendering
its target, one that turns or shifts it saying where (`LDrawFile.moved_by`, the
catalogue's `moved_by` for 68 stubs: 3139 a quarter turn, 2714 82 LDU), and a right-hand wing built from its left twin's body reflected
(41769a, 41769b, 43722a, 3935) coming out of `meshfile` as that twin's exact
reflection: the same signed volume, its x moment negated, every normal on the
side its triangle faces.

`tests/test_normals.py` holds the normals by angle without the library: a 16-sided
ring cut either way leans under 0.1 degree, a quad's cut changes no normal, a
30-degree sliver 0.0003 LDU wide leaves a flat face's normal, and a brick's corner
and a drawn crease stay sharp. `test_a_redraw_keeping_joints_writes_the_full_build_s_bytes`
(numpy) holds `--joints-from`: 3001, 4073 and 32523 redrawn byte for byte as a
full build writes them, with the connectivity made to fail on the way. On the
meshes the app loads: `tools/probe.sh normals_probe` (headless) prints each round
corner's lean on the round brick, the 2 x 4, the car's wheel and every car part;
proves it when every part's mean lean is under 0.1 degree (by area +3.79) and Best
still rounds the round brick from its own normals (384 triangles to 1952).

Runtime, without spending 45 minutes:

```sh
tools/web_pack.py --list | tail -5        # what the web build would carry
tools/storage_parts.py --check | tail -5  # what is missing from the bucket
godot --headless --path . --script src/dev/dimensions_probe.gd   # what the app sees
```

For a desktop build, run the thing you just made:

```sh
build/linux/brickworks.x86_64 --headless -- --model=models/car.ldr --out=/tmp/x.ldr
file build/windows/Brickworks.exe     # PE32+ executable (GUI) x86-64
```

Proves those when: the Linux binary prints "wrote /tmp/x.ldr (61 parts)", and
the Windows one is a PE32+ x86-64 executable. A Windows build cannot be run from
here; that it links and carries its pck is what can be checked.

Proves it when: `--list` ends with a part number and a count of what follows;
`--check` prints `storage: 27,364 meshes`, `already up:` and `to upload : 0`, and
names the largest of anything missing; `dimensions` ends on "every measured part is
the nominal size, exactly". After a real
`tools/build_meshes.py`, that probe plus the pytest suite is the proof — the
numbers it prints come from the files that were just written.

## Gotchas

- **numpy and scipy are not installed here.** `tools/build_meshes.py` cannot run,
  and 25 of the 70 pipeline test cases skip. `apt install python3-numpy
  python3-scipy`.
- **There is no pip and no ensurepip either**, so `tools/check.sh` falls back to
  `tools/minitest.py` for the test file. It implements `approx`, `fixture`,
  `mark.parametrize` and `mark.skipif` and raises by name on anything else — add
  to it rather than working around it. Given several files it runs them side by
  side, a process each, as many at once as the heavy slot's cores
  (`MINITEST_JOBS=1` for one process, one after another); each file's output is
  printed whole under its name, in the order given, and the verdict for the lot is
  last. The whole suite took 113.7 s that way, and 475.4 s one after another
  beside it, both in a heavy slot at load 28-30 (2026-11-07). A test must stand alone in its file's process and keep
  its files in its own temp folder: another file runs beside it.
- **−Y is up in LDraw.** Every axis conversion is `(x, -y, -z)`, and a mesh and its
  connectors have to get the same treatment or the studs end up on the bottom.
- **A box is six numbers.** `build_meshes.py` unpacks them explicitly so a box that
  is not six fails there instead of being written out short.
- `assets/generated/` and `vendor/` are gitignored and reproducible. Nothing here
  belongs in a commit.
