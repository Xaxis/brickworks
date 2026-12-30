# MCP

Letting a session that is already open build in Brickworks, instead of Brickworks
asking for an API key.

<!-- covers: lib:command socket, cli:mcp server, cli:drive the app over mcp, cli:drive the app from a shell, ui:design on your own subscription, ui:design on your own Copilot plan, lib:the window's commands over mcp, lib:what a session sees over mcp, lib:a session keeps a view over mcp, lib:a session keeps and uses palettes over mcp, lib:pattern's grid over mcp, cli:keep the mcp in step, lib:the gallery over mcp, cli:gallery tool probe, cli:mcp walk probe, cli:mcp walk 3 probe, cli:mcp lean probe, cli:mcp agree probe, cli:mcp detail probe, cli:mcpreach probe, cli:mcpreach2 probe, cli:mcpreach3 probe, cli:mcpreach4 probe, cli:m3review probe, cli:replay calls, cli:first design undo probe, cli:undo ids probe, lib:the model in Claude, cli:model view check, ui:the model in Claude in 3D, lib:the viewer's own tools, lib:the model packed for the viewer, cli:viewer tools probe, cli:build the viewer, cli:viewer readers check, cli:viewer first paint, cli:app host check, lib:words for a failed request -->

## Sub-features

- `command socket`: a line-delimited JSON port the app opens on 127.0.0.1 when
  `--mcp` asks for it. One object in, one out. `__tools__` answers with the tool
  list, `__ping__` with the app's name and port, and anything else is run through
  `Assistant.use_tool` — the same implementations the app's own assistant calls.
  What a call leaves of the person's own (2026-10-24, walk239's M13 and M4):
  `CommandSocket._run` and the own tools' run ask `Main.hand_and_view` as a
  call begins and `Main.after_session_call` as it ends. Nothing the call
  put in the person's hand stays (print_part's print had been left in hand,
  "click puts one down", as a person's own new print is): the part, its
  colour, the tool, a carried part and a figure are put back as they were.
  A call that changed the model frames it (`_built_bounds`) unless the
  person turned the view meanwhile (the camera's aim compared): a taco truck
  a session built was left framed as the empty baseplate it began on.
  Probe: `session_hand_probe` (edit_model forty studs long framed whole;
  print_part with Select, and with a 1 x 2 in hand, leaves the hand as it
  was; look_at_model leaves the view where the person turned it; red on the
  base). Only what a call took up itself is put away as it ends
  (`Carry.by`): a paste the person held while a design was checked went
  with the call's end (tfqrev2 R4). open_model into=true while the person
  holds a copy is refused and the copy kept. Probe: `hand_kept_probe`
  (tfq5b; paste kept through the refusal and a call, all 3 put down; into
  with nothing held puts the model in and leaves nothing in hand).
- `mcp server`: `tools/brickworks_mcp.py`, which speaks MCP on stdio and relays to
  that port. Stdlib only, no dependencies. It carries no tool definitions of its
  own: it fetches them from the app, so the two cannot drift, and keeps a copy in
  `tools/mcp_tools.json` only to answer `tools/list` while the app is closed. The
  MCP `instructions` are fetched the same way (`__about__`) — all 56k characters
  of the app's own design guidance, the same words the in-app loop is given, so a
  session is not left working out from refusals that wedge plates exist. But
  **Claude Code reads only about the first 3,800 characters** of a server's
  instructions and marks the rest "… [truncated]": asked what it was given, a
  session quoted LEGO ART, COORDINATES, SIDEWAYS and half of the pins section,
  and could not see HOW TO WORK (character 12,868), the rules, the shapes or
  what a subject needs. So the guidance is headed by `Assistant.GUIDE_HEAD`
  (about 1,900 characters: the process — silhouette as shapes with a face,
  features, review, each feature, each assembly, touches — the three rules, and
  the sections there are), and `read_guide(section)` serves any section in full
  ("work", "rules", "shapes", "subject", "angle", "pins", ...: the heading's
  text to the next heading, `Assistant.read_guide`). `mcp_probe` checks the
  head is inside the first 3,500 characters and that read_guide("shapes")
  serves SAY THE SHAPE with the face in it. To see what a session reads:
  start the app with `--mcp=PORT` and ask `claude -p` (no tools,
  `--strict-mcp-config`, on the subscription) to quote the first words under
  HOW TO WORK and the last sentence it can see.
- `drive the app over mcp`: `tools/mcp_check.py` starts a headless app, drives the
  relay as a client would, and stops the app it started.
- `design on your own subscription`: **My Claude** in the design panel. The app
  starts the Claude Code on this machine and points it back at itself over MCP, so
  the thinking is paid for by the person's Claude subscription — no API key, no
  account, nothing billed by us. Desktop only; a browser cannot start a program.
  `ClaudeCode.found()` looks on PATH, then where the installers put it
  (~/.local/bin, ~/.claude/local, Homebrew's, /usr/local/bin): an app started
  from a desktop icon has no shell PATH. `claude_code_probe`'s desktop-icon case.
- `design on your own Copilot plan`: **My Copilot**, beside My Claude where
  this machine has the GitHub Copilot CLI (`src/ai/copilot_cli.gd`, CopilotCli,
  a ClaudeCode). The same, on the person's Copilot plan (every plan, Free
  included); one box or the other is ticked, never both. Copilot has no
  `--strict-mcp-config` or `--tools ""`: `--available-tools` (only the app's,
  as `brickworks-NAME`), `--disable-mcp-server` for each of the person's own
  servers (read off `copilot mcp list --json` on the reader's thread) and
  `--disable-builtin-mcps` take away. GH_TOKEN and GITHUB_TOKEN are taken off
  the child with env(1). `CopilotCli.found()` takes only a program whose
  `--version` says "GitHub Copilot CLI" (AWS Copilot's is `copilot` too).
  Not signed in, it says to run `copilot login`. Terms: docs/ANY_ASSISTANT.md G.
- `the window's commands over mcp`: `src/net/app_tools.gd` (AppTools), what
  the person does from the menus besides designing, as tools a session has
  and the design loop does not: `set_floor` (View, Floor), `edit_steps`
  (Edit, Build steps; the timeline), `lay_flex` (Make, Hose, tube or
  chain; Reshape), `pose_model` (Build, Pose; the hinge tool),
  `animate_model` (its keys kept as the motion "Animation", played once to
  render), `list_motions`, `define_motion` (tracks=, driver=, or
  sequence= the model's motions by name: a motion made of motions, unit 5),
  `play_motion` (its picture from the view that sees most of what moves, or
  view=, said) and `render_motion`
  (the model's own motions, docs/MOTIONS.md; see [view](view.md)'s
  `motions`; `src/dev/motions_probe.gd` calls each over `tools/call`),
  `simulate_mechanism` (Tools, Simulate mechanism; `SimulatePanel.for_session`,
  see [geometry](geometry.md); `program=` sets the model's program for its
  motors and runs it in one call, `hubprogram_probe` section 6), `undo` (Edit,
  Undo and Redo), `open_model` (File, Open), `parts_list` (Build, Parts
  list; My collection, What do I need, What can I build), `render_model`
  (File, Render), `export_model` (File, Export, and Instructions),
  `brickify` (Make, Brickify a 3D model…; File, Import, 3D model),
  `print_part` (Make, Print on a part… and Put a sticker on…),
  `suggest_sections`, `make_sections`, `break_out_section` and
  `evaluate_section` (Build, Suggest sections, the model tree's Accept,
  Break out, Put back and Evaluate the section…; see [building](building.md)'s
  `sections`; `src/dev/sections_probe.gd` calls each over `tools/call`),
  `weakest_joints` (View, Stress: `Main.weigh_joints`, the status bar's own
  weighing, said by `StressView.said`; the panel's count, "N past working
  load · M near it", then what stands on a touch alone past it and every
  joint that alone holds what is past it, weakest first, with its margin,
  in the panel's order (`StressView.ranked`); `part=` says what pointing at that part says; read-only, and
  `touch_probe` calls it in the app on walk180's tug),
  `make_unique` (Edit, Make this copy unique) and `colour_hidden_parts`
  (Tools, Colour the hidden parts…; `HiddenColoursPanel.for_session`, which
  previews unless `apply` and `agreed`, see [geometry](geometry.md)).
  **The window's hand tools** (`src/net/hand_tools.gd`, `HandTools`, APP_UX3
  mcphand, 2026-10-31): `mirror_parts` (Shift+M: `Builder.mirror_bricks` on
  bricks=, in place or `copy=true` beside them or `across=` a plane in studs,
  handed parts swapped), `split_parts` and `merge_parts` (Alt+S and Alt+M:
  `SplitMerge.split_bricks`/`merge_bricks`), each one undo step with the
  person's selection left as it was; `measure` (Measure: the distance and the
  angle between two connectors addressed as attach addresses them, in
  `Measure.said_between`/`angle_words`, and two halves of one joint read back
  as attach's yaw) and `in_view` (the timeline's step, the part in hand, the
  selection's size and the reference picture, with the picture and the
  model drawn on it), both read-only. `src/dev/mcphand_probe.gd` checks each
  against the window's own command on the same parts. `in_view`'s hand says
  its colour, its face and rot, and the span its ghost takes under the
  pointer, or that no ghost shows (`HandTools._held_where`, APP_UX3 mcpcad).
  **What a session sees** (`src/net/see_tools.gd`, `SeeTools`, APP_UX4
  seeing, 2026-11-05): `view_board` draws up to six of `view_model`'s views
  in one labelled picture (`ModelShot.board`), each the same camera and
  lights as `view_model`'s, and takes `highlight=` (the parts edged in magenta
  in their own colours, every other part see-through, as X-ray draws it),
  `xray=` (parts see-through) and `step=N` (the model as built to step N, its
  new parts edged). The edges come from a second picture of which part each
  pixel shows (`booklet_codes`, `ModelShot._edges_on`, `shot_edges`).
  `booklet_page` draws one page of the booklet as Instructions and its PDF
  do (`BookletPng.page_image`): a steps page from `BookletMaker.draw_steps`
  alone, the cover and the pages after the steps from the whole booklet,
  kept while the model and its looks stay. `mirror_parts`, `split_parts` and
  `merge_parts` answer with the change pictured (`SeeTools.pictured`: unset a
  480 px close-up, `picture=true` the whole model, false words), and
  `render_model` Best says how it was drawn (`AppTools._best_said`, read off
  `StudioRender.traced_last`). `src/dev/seeing_probe.gd` measures each picture
  against the app's own drawing of the same, windowed.
  APP_UX5 seeing2 (2026-11-06): `view_board studs=true` colours each part by
  where its studs point, as View, Stud directions does (`StudMap`), with the
  legend under the six views; `highlight=`/`xray=` take part numbers
  ("3024"), colours ("red") and steps ("step:3") as well as brick numbers
  (`SeeTools._parts`); `check_design` with `edit=` answers with the parts
  its findings name edged (`SeeTools.findings_pictured`, from
  `CommandSocket._run`); `render_model` turntable/build and `render_motion`
  answer with six frames in one picture (`AppTools._with_frames`,
  `PosePanel.sheet_of`), a build's last the whole model; `edit_booklet`'s
  pull takes the step's brick numbers and refuses a part not in the step,
  naming the step's parts (`AppTools._pulled_parts`).
  `src/dev/seeing2_probe.gd` checks each, windowed.
  APP_UX9 jointmarks (2026-11-17): `view_model {"marks": true}` draws every
  connection point of the model's parts into its picture, as View ›
  Connection points marks them in the window, and says what the marks are
  first (`Assistant._with_marks`, `JointMarks.for_picture` set on
  `ModelShot.drawn_with` for that picture alone; `where=` marks only the
  parts in its box). A drawer elsewhere (`LeasedShots`) draws none and says
  so. `tools/probe.sh jointmarks -- --only=session` checks it over tools/call.
  APP_UX6 mcpsee3 (2026-11-07): a part number, colour, step or view's name
  sent in quotes (`"\"4070\""`, `"'4070'"`, `“Plan”`) is taken without them
  (`Quotes.off`, in `_selected`, `_pulled_parts` and
  `SavedViews.index_of`); the descriptions and refusals show 3024 bare, and a
  refusal echoes what was sent as it was sent. `save_view` is View ›
  Viewpoint › Save this view… for a session (`AppTools._save_view` over
  `SavedViews.save_now`; `remove=true` its Remove), answered with the model
  from the view (`RenderDialog.picture_of_view`); `in_view` lists the views
  with their keys (`SavedViews.listed`). `src/dev/mcpsee3_probe.gd` checks
  each on the MCP walk's Pods (`src/dev/fixtures/mcp_walk_pods.ldr`),
  windowed: three spellings of 4070 pick out exactly #6 and #11, the saved
  view back by its key and by `render_model view=` within 0.1° and 0.1 LDU.
  **Palettes** (`src/net/palette_tool.gd`, `PaletteTool`, APP_UX7 mcppalettes,
  2026-11-08): the bin's palettes for a session, through `PartShelf` and its
  file, so a palette a session makes is the one the bin shows. `palettes`
  reads (readOnlyHint, allowed in a tab looking at a shared model);
  `edit_palette` action make/add keeps `bricks=` (each in its colour),
  `parts=` by number and colour, `from=` the model or the selection, and a
  sub-assembly whole (`assembly=`, `assembly_bricks=`, kept as the bin keeps
  one: `Carry.as_ldraw(Carry.gather(...))`) in one call; take_out, rename and
  delete as More does, a sub-assembly out and a delete only with
  `agreed=true` (the window asks first); place puts a sub-assembly down
  whole as its tile does (`Carry.from_ldraw`, moved by whole studs and
  plates so its low corner lands on `at=`, `rot=` quarter turns, every part
  checked with `Builder.room_for`, all or nothing, one undo, named as the bin
  names one, `_unused_assembly`), answered pictured. `mcppalettes_probe`
  checks each, windowed: the made palette's file entries are the bin's own
  Add rows' byte for byte but each entry's id and naming time.
  **Pattern's grid** (`src/net/pattern_tool.gd`, `PatternTool`, APP_UX4 grid,
  2026-11-05): `pattern_parts` is Edit, Pattern…, In a grid on bricks= in one
  call: `columns`, `rows`, `levels` (each counting the parts given; a row is
  one row and one level), `column_studs`/`row_studs` in studs and
  `level_plates` in plates, each the parts' own size when not given
  (`Pattern.own_spacing`: a 2 x 2 brick is 2, 2 and 3, its studs not
  counted). The window's own `Pattern.grid` over `Pattern.grid_places`, put
  down by the dialog's `Pattern` node (`Pattern.put`: every copy checked by
  `Builder.room_for`, all or nothing, one undo step), the person's selection
  kept; a refusal is `Pattern.refusal` with the grid's places, the column, row
  and level of the first copy with no room and the part in its way with its
  number. Answered with the copies pictured (`SeeTools.pictured`).
  `grid_probe`'s last section calls it as the connector does
  (`CommandSocket.answer_rpc`): the 4 x 3 x 2 in 1 call, 24 to the LDU, the
  session's undo once, the collision refused with where, and the copies
  touching when no spacing is given.
  **CAD answers** (mcpcad, 2026-10-31): a `submit_design` from outside is a
  design (`Assistant.is_design`: features named, or `design_parts`, 20, parts
  or more) told the designer's method (`FROM_OUTSIDE_NEXT`), its save handed
  the passes and the fresh look; anything smaller is parts placed for a
  person, answered as CAD (`Assistant._placed_said`: each part's span and what
  holds it, by number) with no method, no passes and no fresh look. Probes of
  the passes whose fixtures are a few parts set `Assistant.design_parts = 1`.
  A refusal for floating parts, and a `check_design` from outside, says where
  each would stand (`_where_it_would_stand`: the nearest held top at its height, its span, the
  span a quarter turn gives it, the place it would rest). `attachment_points`
  takes `parts=[...]`, up to 8 answered in one call, with how rot turns what a
  part points to. `src/dev/mcpcad_probe.gd` checks all of it. Each
  is a thin wrapper over the code the command runs — `Shell.change_steps`,
  `FlexTool.lay`, `PosePanel.joints_now`/`set_angle`/`render_animation`,
  `RenderDialog.render_for`,
  `ModelBar.export_now`, `Exports`, main's `choose_floor` and
  `_export_booklet`, `BrickifyDialog.take`/`choose`/`brickify`,
  `PrintStudio.print_on`/`sticker_on` (the print designer's own
  `draw_and_save`), `EditVerbs.make_unique` — one undo step where it changes the model
  (`Builder.fold_since` folds a call that took two of the window's steps),
  and a refusal that says what to fix. They take their turn in the queue as
  the assistant's tools do. Guidance: `AppTools.GUIDE`, the "THE REST OF THE
  APP" section, which `read_guide("app")` serves and `guidance()` ends with.
  **Long work is a job** (`src/net/tool_jobs.gd`, `ToolJobs`, 2026-10-13). A
  session waits about three minutes for an answer (the connector's relay four),
  and a turntable or a booklet of Orthanc takes longer, so the session was told
  it timed out while the app was still drawing. A call known to be long
  (`ToolJobs.long_call`: `render_model`, `animate_model`'s rendering,
  `simulate_mechanism`'s `record=true`, `export_model`'s studio, picture and
  instructions, `make_art`) answers at
  once with "Started job N: …" and the work starts on the next frame; any
  other call still going after `after_s` (20 s) becomes a job where it stands
  (timed on Orthanc in software: the first `view_model` over 75 s,
  `check_design` of the Falcon over it 43 s). The `job` tool waits up to
  `wait_s` (45 s; 10 s until 2026-10-23, when a picture held in the GPU's
  queue cost a design eleven calls) for it to end, answering the moment it
  does, else says how far it has got ("12 of 36"),
  gives the answer (picture and all) once done, or that it was cancelled or
  failed; `cancel=true` stops it where it can be stopped. A call that became a
  job part way says what its work says it is doing now, asked each time
  (`Entry.heard`), and "drawing its picture" while one is drawn
  (`ModelShot.drawing`): the Charger's edit, its picture waiting two
  minutes, had said "Changed it: 1118 bricks" to every asking (bigedit,
  2026-11-06). Its window keeps drawing meanwhile: a design's shapes are
  laid on a worker before its read (`Assistant._shapes_ready`, as sculpts
  are), which held the window 7.0-8.6 s on every check of the Charger's 947
  shape parts (68-405 ms after, on a loaded box), and the web page's
  7.9-12.6 s in view, 10.3-16.0 s out of view (102-244 ms after). A
  worker reads a part not loaded as empty, and Shapes keeps what it read
  off a part: laid so, the
  Charger's windscreens were none for every read after, 1,124 parts for the
  read's 1,127 (built, 1,019 bricks for 1,013). So the parts it is known to
  read are loaded first (Brickify's, `Shapes.SCREENS`, the design's own
  bricks), and one it still misses is loaded, the tables read empty read
  again (`Brickify.warm`) and the shapes laid again
  (`PartLibrary.unread_by_readers`, `Assistant._laid_whole`). `shapes_probe`
  holds a worker's parts to a read's from cleared tables. And
  `edit_steps` on 300 parts or more works its steps out a slice a frame
  (`Instructions.plan_paced`; 1,029 ms in one go on the Charger). The job **is** the
  `Working` job the person sees along the foot of the window — its words, its
  count, its Cancel — handed down as `work` to `RenderDialog.render_for`,
  `PosePanel.render_animation`, `SimulatePanel.record_of` and main's
  `_export_booklet`, so the window's
  Cancel stops the session's render and the session's cancel takes the bar
  away. A job keeps the app's turn until it ends; every other call meanwhile is
  answered at once with "The app is busy with job N". A call that would be
  refused at once (nothing built, nothing to draw with, a plan that will not
  parse) is not a job, so its refusal is the answer. The guidance is in the
  answers themselves and one line of `GUIDE_HEAD`.
  **A job's answer is the call's own** (2026-10-16): once done, one call of
  `job` gives a line saying which job, then the call's answer block for
  block, words and picture (a string answer is a block of its own too, so
  the words match the inline answer exactly), and, to a client that shows
  pages (the relay asks for it on `job` calls too, `asksViews`), the same
  `_meta["brickworks/view"]` the inline answer would have carried, drawn
  once for that job (`Entry.shown`), with `_meta["brickworks/job"]` = {id,
  tool, done, input: its from and name}. The answer that started a job
  carries that `brickworks/job` (not done) and no model. Before, the job's
  answer had no `_meta`: release m33's `model_view` check at load 75 had
  `view_model` become a job three times and the card nothing to draw.
  `--jobs-after=S` (`/app?jobs-after=S`) sets `after_s`; at 0 every call is
  a job, even one that never waited, so a check walks the path on any
  model: `viewer_tools_probe` (`_as_jobs`), `model_view_check.mjs` section
  4, and `mcp_check.py --window` against an app started `--jobs-after=0`.
  **Why a picture took over 20 s in the browser** (measured 2026-10-16, a
  local export in Chromium on SwiftShader under `heavy`, load 30 to 45,
  nothing touching the page): the app's own work for a `view_model` is under
  0.1 s; the rest is waiting for SwiftShader to rasterise (`GpuFence` holds:
  5.7 to 13.8 s on 6 parts, 32 to 36 s on the 535-part station), with the
  page's main thread at 60 frames a second. Behind it was needless drawing:
  the connector panel's "Claude is building — N calls, m:ss" ticked every
  second from Claude's first call on, and the run card's clock every frame,
  so after any call of Claude's the page drew a whole frame back to back,
  12 to 15 CPU-seconds of the GPU process each (89 to 185 CPU-seconds in 20 s
  standing still, against 0.2 before the first call), and every picture
  waited behind the frames queued. Both now move with Claude's calls
  (`ChatPanel`, `ConnectorForm._tick`; `chat_probe` checks nothing runs on a
  timer between calls). After: nothing drawn standing still after Claude's
  calls (0 frames in 20 s, 12 to 14 before); on 6 parts (the `model_view`
  check's tower) `look_at_model` 1.5 to 2.1 s (9 to 10 before) and
  `view_model` 4.6 to 5.8 s, 25 to 32 CPU-seconds of SwiftShader each, after
  a first of 13.3 s (7.7 to 23.9 s before); on the station `look_at_model`
  2.3 to 2.6 s (21 and 32 before), `view_model` 9 to 16 s once the first
  picture of the session has built its viewport (37.7 s, still a job), 22 to
  53 s before. What is left is SwiftShader under load: on the RX 6700 XT the
  same picture is under a second ("Job 3 (view_model) is done, after 0 s").
- **Every tool says what it does to the person's work** (2026-10-14): MCP's
  `annotations` — `title`, `readOnlyHint`, `destructiveHint` (can take work
  away: clear, submit, edit, open, undo, Brick Art, restyle), `idempotentHint`
  and `openWorldHint` (fetches from outside: references, the gallery, a
  brickify or print link) — from one table, `CommandSocket.HINTS`, a row per
  tool with its title and kind (look, file, add, remove). They are in
  `served_tools` (the desktop's port, the connector's tab), `__tools__`, so
  `tools/mcp_tools.json` and `tools/brickworks_mcp.py`, and the relay passes
  them on, adding its own for `tabs` and `select_tab` (`api/mcp.js`). Claude
  reads them in deciding what to ask about; the per-tool switches in Claude's
  connector settings stay Claude's. `mcp_sync_probe` fails on a tool with no
  row or a row with no tool, `read_only_probe` calls every read-only one,
  `connector_probe` checks the relay's tools/list carries them as the table
  says, and `mcp_check.py` that `tools/brickworks_mcp.py` passes them on.
- `keep the mcp in step`: `src/dev/mcp_sync_probe.gd`. Fails when
  `tools/mcp_tools.json` is not what the app serves (`-- --write` writes it
  again from the app; it was four tools behind when this was written), when
  `GUIDE_HEAD` reaches 3,500 characters, or the connector's note
  (`ClaudeConnector.CONNECTED_NOTE`) and the head together do (they were
  3,537 when this check was added, 2026-10-13: the note was cut to what a
  session cannot learn from the answers), when what the connector's tab
  serves as instructions (`CONNECTED_NOTE` and `Assistant.SERVED`, the head
  and the rules' opening with the LEGO® notice) passes 4,096 characters, all
  Claude Code reads (2.1.316, 2026-11-03: the whole guide had been 90,009
  characters, 31,405 tokens; `read_guide` serves the rest), when a tool is named in neither the
  head nor a section `read_guide` serves (`make_part` and `clear_model` were
  in neither), and when one of the window's commands (Shell) is in neither
  `AppTools.COMMANDS` (the tool that does it) nor `AppTools.WINDOW_ONLY`
  (why it is the window's alone). A command added to the menus fails it
  until it is placed in one. And when `Assistant.METHOD`, the working method a
  connector chat hears once, drops a tool HOW TO WORK names.
- Over the connector (`api/mcp.js`, not the desktop's port) a session also
  has the relay's own `tabs` and `select_tab`, and a `target` argument on
  every tool, to choose between the account's open tabs; every answer from a
  tab begins by naming it and its model. See [web](web.md), "Several tabs,
  one account". They are not the app's tools, so `tools/mcp_tools.json` does
  not list them.
- `a connector chat hears how to work` (conn283, 2026-10-26): a client need
  not show a server's instructions, and whether claude.ai does was never
  measured. So a tab says the method itself: a chat's first answer in it
  carries `Assistant.METHOD` (HOW TO WORK in a few lines, and where read_guide
  has the rest) after the relay's line naming the tab, once a sitting
  (`ClaudeConnector._taught`; a chat quiet for 30 minutes begins another, a
  call naming no chat is the tab's own sitting). The chat panel's copy of the
  answer is the tool's alone. A chat's first design call
  (`how_real_sets_build_this`, `plan_scale`, `find_reference`,
  `submit_design`) begins its subject as the bench's brief does
  (`Assistant.heard(subject, true)`): an earlier chat's subject, part count and
  joints told are not this one's. The desktop's own port is unchanged.
  `src/dev/connector_method_probe.gd` (headless, in the suite);
  `a connector chat changing a model hears how to change it` (cadmethod,
  2026-10-31): a chat whose first call reads or changes the parts standing
  (`ClaudeConnector.CHANGING_CALLS`: look_at_model, measure, edit_model,
  mirror_parts...) on a model to change (`ClaudeConnector.has_work`, Main's:
  parts beyond the scenery and not the untouched example car) hears the
  guide's CHANGING SOMETHING THAT IS ALREADY BUILT in place of the method,
  once, and the method at its first design call. Any other first call, and
  any first call on the example car or an empty baseplate, hears the method on
  that call as before (the bench's relay sessions all open so).
  `src/dev/cad_sitting_probe.gd` (headless, in the suite);
  `tools/bench/realset.py --via relay` proves it through the relay and Claude
  Code (assistant.md, "Real sets"). `tools/web/model_view_check.mjs`
  section 2 holds it on a deployment by what is said, not its words: a
  second chat opening on look_at_model at a model the first built hears one
  block once, after the tab's line, naming the tools to work with, and
  nothing of it again (it pinned the method's first words, and failed from
  rel-m237 until mcpview, 2026-11-02).
- `the model in Claude` (MCP Apps, 2026-10-14): claude.ai and the Claude
  apps show the model inline beside `submit_design`, `look_at_model`,
  `view_model` and `edit_model`. The relay serves one `ui://brickworks/model.html`
  resource (`api/_viewer.js`, `text/html;profile=mcp-app`, self-contained:
  site colours, system fonts, no WebGL), answers `resources/list` and
  `resources/read` without the tab, says `resources` and the
  `io.modelcontextprotocol/ui` extension at `initialize`, and names the page
  on those four tools in `_meta.ui.resourceUri` (and the older flat
  `"ui/resourceUri"`). Only a client that says at `initialize` (or in a
  request's `_meta`, protocol 2026-07-28) that it shows such pages is given
  more: its session id starts `app`, and its calls to those tools carry
  `_meta["brickworks/views"]` to the tab, which adds `_meta["brickworks/view"]`
  to the answer (`src/net/model_views.gd`): the parts count and, for
  `submit_design` and `look_at_model`, a turntable of four corners, 480 px
  WebP, under 100,000 characters, drawn once per change of the model. Never
  `structuredContent`: Claude Code gives the model that in place of the
  words. Every other client's answers are byte for byte what they were. A
  call that became a job carries only which job it is
  (`_meta["brickworks/job"]`); the `job` tool's answer once it is done
  carries the call's whole share, and the card beside the call follows the
  job through the host (`job {id, target}`, each call waiting up to 10 s;
  where the host will not let it, `viewer_scene` until the tab is no longer
  working) and shows that answer as the call's (`brickworksCard.job`,
  `.followed`).
  `tools/web/model_view_check.mjs` proves it on a deployment: the relay's
  half, a real tab, a session that shows pages and one that does not, and
  the page in a sandboxed frame under the policy it declares, sent the
  real answers as a host sends them, in a browser with no WebGL (the
  turntable fallback, asked for through the host).
- `the model in Claude in 3D` (2026-10-15): the page is the real model in
  3D. Source `tools/viewer/` (`card.html`, `card.js`, `scene.js`, and
  `view.js`, the scene drawn, shared with a model page's 3D view,
  `inline.js`) and `web/lbm.js` (the geometry reader a model page's Parts list shares);
  `tools/viewer/build.mjs` bundles it with three.js 0.186.1 into one
  self-contained page, `api/_viewer_page.js`, and the page's into
  `web/viewer3d.js` (both committed: the deploy builds nothing; `--check`
  holds the source to both builds). The tab packs the model
  (`src/net/model_scene.gd`: per brick its number, part, colour, place and
  turn, in deflated columns, a few bytes a brick) and the page fetches each
  part's own `.lbm` from where the app does (`PARTS_URL`, the one origin in
  `_meta.ui.csp.connectDomains`), drawn instanced in the app's own colours
  (`BrickColor.shown`). It orbits (drag, wheel or pinch, arrow keys, 0 back),
  picks a part (an outline, `ui/update-model-context` saying "brick #N, a
  3022 … in Red, at the front left, near the top", and `viewer_pick`
  selecting it in the tab so `selection` reads it), asks for full screen
  (`ui/request-display-mode`), and calls the tab back through the host:
  Check (`viewer_check`: Tools, Check stability's weak joints and the stud
  joints at half their working load or more, tinted as the app tints them,
  amber to red, the rest clay; "Ask Claude to fix them" is `ui/message`),
  Instructions (`viewer_steps`: the booklet's own `Instructions.plan`, a
  step at a time, the step's parts outlined and listed), Parts
  (`viewer_parts`: `Inventory` and the BrickLink wanted list, downloaded by
  `ui/download-file` where the host offers it, else copied or shown), and
  Open in Brickworks (`ui/open-link` to `/app?tab=<id>`). It does not wait
  on `_meta`: with none (a host that strips it, or a session that never said
  it shows pages, which is most of claude.ai's), it asks `viewer_scene`
  itself, and from a host that will not call a tool its model was not
  listed, reads `brickworks://viewer/scene` (and `/check`, `/steps`,
  `/parts`), which the relay turns into the same call. A frame without WebGL
  asks `viewer_scene {views: true}` for the four-corner turntable. The
  renderer is let go 20 s after the card leaves the screen (a conversation
  has a card per build, a browser only so many WebGL contexts) and comes back
  when it returns. Answers that carry the model now carry the front corner
  only, not four, and the scene; the turntable is drawn only when asked.
- `the viewer's own tools` (`src/net/viewer_tools.gd`): `viewer_scene`,
  `viewer_check`, `viewer_steps`, `viewer_parts`, `viewer_pick`, answered in
  `CommandSocket.answer_rpc` before any of the app's, without taking the
  app's turn (a card asks while Claude works). Listed by the relay with
  `_meta.ui.visibility ["app"]`, and only to a session that shows pages: a
  client that does not is listed the same 49 tools as before. Not in the
  app's catalogue, so `tools/mcp_tools.json` and `mcp_sync_probe` do not
  change, and the tab's panel does not say Claude is at work for them
  (`ClaudeConnector._answer`). None changes the model; `viewer_pick` selects,
  and only while the card's model is the tab's (`of`).
- `viewer tools probe`, `viewer readers check`, `app host check`: below.
- `drive the app from a shell`: `tools/brick.py` calls one tool and prints the
  answer, writing any picture to `--png=PATH`. The same socket without the MCP
  wrapping, for a script, a person reading along, or an agent that would rather
  open the picture as a file.

Nine tools reach a session: the assistant's seven (`search_parts`, `check_design`,
`attachment_points`, `edit_model`, `look_at_model`, `view_model`, `submit_design`)
plus two the design loop never needs — `clear_model`, because a loop clears the
board itself when a design begins and a session has no such moment, and
`save_model`, because the person normally saves from the window.
`clear_model` (`Main.clear_model`) begins a new model, Untitled, as well as
emptying the board: it kept the name of what it took off, so Save would write
the session's lighthouse over the person's saved house. The design's
`submit_design` name then names it (`Assistant.titled`). `example_name_probe`.
(The list has grown since; among the later ones is `make_part`, with which a
session makes a part LEGO has not made and builds with it — see
[elements](elements.md) — and `make_art` and `look_at_picture`, with which
it lays a picture as a LEGO Art set to a plan of its own — see
[view](view.md); and `selection`, `where_to_attach` and `edit_selection`,
with which a session is told what the person has selected in the window,
where it can take a part, and changes that alone, as **Ask Claude about
this…** does — see assistant.md, "ask claude about the selection"; and
the window's commands, ten more — see "the window's commands over mcp"
above; and `choose_sketch`, with `submit_design`'s `sketch: true`, for
Sketch first — see assistant.md, "sketch first". 38 in all on 2026-10-13;
`mcp_sync_probe` keeps the count honest.)
`settle_feature`, with which a session accepts, adjusts or rejects the real
piece the app laid for each feature, and without which `save_model` refuses
— see assistant.md, the design loop's features.)
above. 41 in all on 2026-10-13, with `job`, `brickify`, `print_part` and `make_unique`; 42 with `gallery`
(below); `mcp_sync_probe` keeps the count honest.)
- `the gallery over mcp` (`src/net/gallery_tool.gd`, `GalleryTool`, the
  `gallery` tool of `AppTools`, 2026-10-13): read-only. With no `open`, a page
  of brickworks.diy/gallery (`/api/share?op=list` of the app's own deployment,
  `Deployment.api_base`; never a URL a session names) for `q`, `kind` (the
  gallery's own kinds, `ModelKinds`), `size`, `technic`, `instructions`, `sort`
  and `page`: one line a model with its link id, part count, credit, kind,
  licence, counts, how many built it, own steps, Technic, what moves in it
  ("moves: steering, boom") and its Tested mark, then how to read one and to
  credit its builder. The sorts are the gallery's (2026-10-19): newest,
  views, likes, remixes, `builds` (Most built), `top` (Top builds, said how
  it weighs) and `owned` (Parts I own: asked with the person's own session
  and `mine=1`, each line saying how many of its pieces they own; refused in
  words, asking nothing, when nobody is signed in). `shelves=true`: the
  gallery's front (`?op=shelves`): this week's pick and why, the small
  builds, and with a sign-in what they can build now. `open=<id>`: the viewer's own request (`/api/share?id=`), read
  compactly — the link, the credit, what its owner wrote, its kind and tags,
  its licence said as what a session may do with it (CC BY, CC BY-SA, all
  rights reserved, or none chosen: learn, do not copy), what it was remixed
  from, then from its file (`LdrModel.parse`, `flatten` against the
  catalogue) its sub-assemblies and steps, its size in studs and bricks, its
  parts by catalogue kind and the ten most used by part and colour — and its
  small picture (or the big one when it has none) as an image block, each
  asked only where the viewer's JSON says it is there (`has_thumb`,
  `has_image`; picguess: it asked the .webp first, a 404 for a model shared
  from the site; check `picguess_probe` (f));
  `picture=false` leaves it out. Nothing on the baseplate changes, and it is
  answered in a tab showing a shared model too (`_while_looking`). In
  `AppTools.GUIDE`. The viewer's JSON carries `description`, `tags` and
  `kind` for it since then. A model's own motions (docs/MOTIONS.md, unit 3,
  2026-10-20): a list's line says them, `motions: "Open the gates", "Open
  the mailbox"` (the card's `motions`, once supabase/motions.sql is
  applied); `open=` reads them from the file itself (`Motions.read`,
  `GalleryTool.motions_words`): `Its motions (2): "Open the gates" (2 s, 2
  joints), "Open the mailbox" (1 s, 1 joint).` and how to play one
  (`open_model link=`, then `play_motion name=`). `open_model` names the
  motions of whatever it opened (a saved model, a version, an example, a
  link's copy) the same way (`AppTools._opened_motions`).
- **The second walk-through** (2026-10-19, rel-m86; transcripts in
  `bench/results/mcpwalk2-2026-10-19/`, git-ignored). Real Claude Code
  sessions on the subscription (`claude -p` with `--strict-mcp-config
  --mcp-config <file> --tools "" --restricted`, under `env -u
  ANTHROPIC_API_KEY`) against a windowed app on its own data, the gallery
  from rel-m86's API on this machine (`relay_server.mjs` over the real
  project, read-only use), a collection of two sets on the device. Asked
  what a person asks, they met six gaps, each now answered in the MCP layer:
  - "find the most built small model and open it": the list said nothing of
    builds at nought, so "most built" read as a count the list left out; and
    a session could only read a gallery model and send the person to its
    page. Each line now says "not built yet" at nought (`GalleryTool._built`);
    `open` says how many built it and its Tested mark; and **`open_model
    link=<id>`** (or its `/m/` address) opens a copy saved in the person's
    models under a name of its own, remixed from its link, as Open in
    Brickworks does (`AppTools._open_link`, after main's `_maybe_copy`),
    refused over changes not saved as any open is.
  - "what in this model moves? steer it left and back": move_part needed
    part=, so a session tried five parts one at a time to find the kart's
    steering, and pose_model said "Nothing here turns". **move_part with no
    part=** now changes nothing and lists what moves: what its link's card
    says (`Playable.read`, the words "Moves: steering, boom" and the part a
    person takes hold of for each), then every body on a joint a drag
    moves, biggest first, by a part that moves it, with its joint and where
    (`AppTools._what_moves`, 16 at most). pose_model's refusal (`NO_JOINTS`)
    and the guide point to it.
  - "what can I build from my collection?": parts_list which="buildable"
    measured only the saved models, so a person with two sets was told
    nothing could be built. It now ranks what My collection's What can I
    build? ranks (`CollectionDialog._fill_build`): saved models, the
    examples and the official LDraw models of real sets, most of it owned
    first, 25 at most unless limit= is given.
  - "who made the orrery, has anybody built it or commented, follow them":
    a session could say none of it. `open` now reads its comments (`?op=comments`:
    the count, closed or not, the three newest quoted as people wrote them,
    hidden ones left out) and the photos of real builds (`?op=photos`); a
    list names a model's designer as "by Name (@handle)"; **`designer=<handle>`**
    reads their page (`api/people.js ?op=profile`): who they are, what their
    models earned, their models by Top builds. Liking, commenting and
    following stay the person's own on the site, and the answers say where
    (`GalleryTool.FOLLOWING`); nothing here writes to the account.
  - "steer the wheels left and back": `Playable` called the Technic
    Go-Kart's steering nothing and its frame's shear a "boom" (its knuckles
    are connector blocks on frictionless pins, no part named a steering
    arm). Whatever carries a wheel and turns on an upright line (within the
    cosine 0.9 `Poser.Joint.kind` reads a turntable by) is now steering,
    taken by its biggest part, a toy's front axle on a turntable too; a boom
    lifts, so a body on an upright line is not one. The kart's card says
    "Moves: steering", by #7 and #14, its knuckles.
  - "turned 20, then 15: where is it?": move_part said "now 15°", that
    call's turn. It now says "turned 15° (asked 15°)" and then "Its joint
    now stands 35° from where it was built", read as the moving part's turn
    against the part across the joint (`Grab.from_built`, against where each
    part stood before a grab first moved it, `Grab._built_at`, kept as
    `_moved_since_built` is); with part= alone, "Its joint stands …".
    `grab_probe` reads a call's turn from "turned N°".
  - "show me it turning": animate_model took pose_model's joints alone
    (sub-assemblies on a hinge, a turntable or a clip), so the car the
    session steered with move_part "had nothing that turns". animate_model's
    keys now take a part on its joint as move_part names it ("#7"), in
    degrees from where it was built: each frame is the grab's own turn
    (`GrabDrag.turning_for_session`: its stops, its loop, the gears it
    drives), drawn by `PosePanel.render_animation` over pose's joints and
    never put on the baseplate. The panel takes it afresh by its name each
    time (`PosePanel.turning_for`, `GrabDrag.Turning`), so render=false sets
    keys the person's Play turns, and keys a render left there play and
    render again; the answer says where a part stopped short ("#143 stops at
    0° of the 30° asked: …"). A session's render is framed on the model and
    what it sweeps ("hero", as simulate_mechanism's recording is), not drawn
    through the window's camera, and the answer carries its frames at its
    keys as one picture (`PosePanel.sheet`), with "drawn in N s" for how
    long drawing took. pose_model's list marks a joint with no room to turn
    10° or 90° either way and points to move_part (`Poser.has_room_to`)
    (animaudit, 2026-10-20; docs/ANIMATION.md).
  Checked by `src/dev/mcp_walk_probe.gd` (headless: the kart's listing,
  its card saying steering and not boom, the part it names turning both
  front wheels and not the back ones, 20° then 15° said as 35° from where
  it was built and back to where it was built, an animation frame of the
  steering by its part turning both front wheels with nothing on the
  baseplate moved, render=false refused, a part not there; the pose pointer; a played
  gallery answer opened by its address, saved, remixed from it, refused
  over unsaved changes and for a bad link; a collection of the Bench's
  pieces ranking the Bench first, with the official models) and
  `gallery_tool_probe -- --played` (nought builds, builds and Tested on
  open, comments newest first without the hidden one, photos, the designer's
  handle and page, a handle nobody has, one that is not a handle). Both
  pass; against rel-m86's app_tools.gd and gallery_tool.gd, 17 of
  mcp_walk_probe's checks and 14 of the gallery's fail, and against the
  merge with rel-m87 before the three fixes above, 6 of its checks fail and
  the animation's call does not exist.
  Walked again on the fixed app (the same five asks, the same way, the
  gallery from a local relay over the real project, a collection of sets
  31070-1 and 6061-1; `*_after` beside the first transcripts): all five
  done. t1 found the only small model, said nobody had built it and
  opened a copy (2 calls). t2 read "Moves: steering" by its knuckles, turned
  #7 25° and back, told "now stands where it was built" (6 calls, 31 s,
  against 13 calls of guessing). t3 built a car whose front axle pivots on
  one stud, read "Moves: steering", turned it 30° each way and rendered a
  6.2 s animation of it by "#7" (75 frames, WebP and MP4; the front axle
  turns in them), 47 calls in 243 s against 110 in 756 s with no
  animation. t4 ranked 343 models, the two sets' own official models first.
  t5 said who made the orrery, that nobody has built or commented on it,
  what else they made, and that following is the person's own.
  Still in the way, not in this unit: a set the person owns measures 96%
  and 84% against its own official model (the LDraw model's parts are not
  all the set inventory's numbers), so t4 heard "nothing can be built
  completely"; the project's seed account has no handle, so designer= has
  no page to read and t5 searched by name; move_part's first line names
  the loop's biggest part ("The Technic Beam 13, 34 parts") when a knuckle
  was taken; the kart's frame is beams on single friction pins, so a turn
  of knuckle #7 can shear it as the loop solves (friction is not weighed);
  a 2x2 turntable under a wheel plate gripped by its studs did not turn
  (t3 built a single-stud pivot instead); an animation of a small car was
  drawn small, through the window's camera (framed since, docs/ANIMATION.md).
- **The third walk-through** (mcpwalk3, 2026-10-20; docs/MCP_WALK3.md): a
  session built the owner's observatory (a hinged dome panel, a telescope
  slid out by a rack and a wheel, two back panels) and gave it motions.
  What it met is answered: define_motion checks a motion after the ones it
  follows; a turn says the rack it slid, how far and which way
  (`MotionPlayer.slid_words`, in play_motion, define_motion, render_motion
  and move_part); a track stopped on a part another track of its motion
  moves is told tracks are tested apart, use a sequence; a loop or a door a
  move left held says what holds it (`GrabDrag.held_loop_words`,
  `Bodies.held_words` naming the part's own joins to the biggest body);
  play_motion's picture of a sequence has every moved part where it stood
  then (`AppTools._whole_frames`); render_motion takes view= and says when
  what moves is low behind the model; a model saved under another name is
  not unsaved work (`ModelStore._saved_as`); move_part gives a joint's
  height in plates; check_design says a gear in or beside a rack's teeth
  (`Assistant._racks_said`). Checked by `src/dev/mcp_walk3_probe.gd`
  (headless, on `tests/fixtures/mcpwalk3/observatory.ldr`); the walk and
  its reruns are in `bench/results/mcpwalk3-2026-10-20/`.
- **Answers carry what the next decision needs** (mcpcost215, 2026-10-23;
  walk180's M8 and M9, `bench/results/walk180-2026-10-23/mcp/`). A session
  re-reads every answer on every later turn, so an answer's size is paid
  again each turn. From outside (not the in-app loop, `_busy`): an
  `edit_model` answer is "Done. N bricks now.", what it changed ("Moved 36
  by dy 1; put down 12; recoloured 12 Dark Blue (272)."), what that broke
  (weighed with the check: tipping, each stud joint past its working load,
  or "It stands, and no stud joint is past its working load."), and a
  480 px close look framed on what changed, added or moved parts magenta as
  before (`Assistant._lean_edit_answer`); `picture=true` is the whole model,
  `picture=false` none. The massing table is said once each time it changes
  to the nearest stud (`_sizes_once`), in edits, `view_model` and the rest.
  `look_at_model` with `where`/`part`/`color` tallies only what was asked
  about, and not at all when every row is listed. `check_design` from
  outside draws nothing (its picture was of the baseplate, not the trial:
  four checks of walk180's bow came back with the same picture of the whole
  tug) and says why; **`check_design edit={…}`** checks a copy of the model
  as it stands with an `edit_model` change, names standing parts `#N`, gives
  no design advice, and changes nothing (`{}` checks it as it is). Checked by
  `src/dev/mcp_lean_probe.gd` (headless, the house). An edit's answer names
  the parts it put down, "Put down 2 (#39, #40)." (`_added_ids`,
  `_numbered_said`): walk256's edit asked look_at_model for the post it had
  just laid. review_model checks the whole model as all of it, as
  check_design edit={} does (`_checked(..., true)`, the save gate too): it
  read the person's parts beside themselves and said "64 problems (overlap
  64)" of walk256's example car, which check_design called buildable. A
  design given the brief's count (submit_design `parts`, or read off a brief
  the app was given, `count_in_brief`: "about 250 parts" a tenth past at
  most, "at most 400 pieces" the count) is told where it stands against it
  as it is built ("24 parts, past the about 20 asked"), every edit past it
  says so on its first line, the surface pass lays only inside it
  (`parts_room`, `SurfacePass.held_back`) and the creative pass is told the
  room left: walk256's lighthouse, asked about 250, was submitted at 306 and
  finished at 400 of its own. All checked by `src/dev/mcp_agree_probe.gd`
  (headless, the house and the floor). A real subscription session on
  mcpq259 (2026-10-25, a windowed app on its own data, the example car
  cleared first): "a windmill on a grassy hill, minifig scale, about 250
  parts" in 597 s, 59 turns, $3.31 notional, 236 parts (walk256's
  lighthouse: 483 s, 52 turns, $3.04, 464 with the example car's 64); the
  session gave submit_design `parts: 250` unasked and was told "137 parts,
  inside the about 250 asked: 138 left for the detail"; its door hung in
  its frame, hat and hands saved with nothing said of pieces (the exact
  check held one save for the miller's sack, 1.2 LDU into his hand). The
  edit, resumed ("a small hand cart with two sacks beside the door"): 266
  s, 30 turns, $2.41. Both resumed edits since walk239 began by writing the
  whole conversation to the cache again (walk256 100,336 tokens, $0.80 of
  its $1.51; this one 110,518, $0.88; walk239 read it back), though the
  messages Claude Code sent hash the same as before in its own session file
  (its api-request blobs): not the answers' doing, so not cut here; a short
  session given one 274 KB picture and resumed read it back. The rest is
  turns: a cart built from wheels up took 29 calls. Measured by
  `src/dev/replay_calls.gd --open=LDR` (a session's calls on its own model
  through `answer_rpc`, in a window under `gpu` for pictures; `--ids` maps
  its brick numbers): walk180's edit answer 1,771 tokens to 413, the turn
  5,659 to 2,582 (view_model's asked-for picture is most of it); the "what
  breaks first" turn's ten answers 16,098 tokens in 2.8 s of calls, against
  `weakest_joints` and one `check_design edit=` of the swap, 1,193 tokens in
  0.7 s, the same joint and figures (0.86x standing; the swap 0.30x, 3.9
  N·cm against 13). A real subscription session on the branch: the edit in
  62 s, 9 turns, $0.95 for the whole fresh session (walk180's $12.57 was the
  resumed session's running total; its edit turn alone was about $0.62 on a
  428k-token context); "what breaks first" in 37 s, 5 turns, $0.15 (walk180:
  441 s, 11 turns, $2.21). Not yet: weighing a model held by a part
  (lifted by its mast), which the session still estimates.

- `mcpreach3 probe` (APP_UX10's mcpreach3; `src/net/command_socket.gd` `_run_own`
  save_model, `_finished_not`; `src/net/app_tools.gd` `_save_first`,
  `_collection_sets`, `_drag_joints`, `_pose_drag`, `motor_mount_said`,
  `_steps_why`; `src/ui/collection_dialog.gd` `add_sets`; the relay's
  `firstHere` in api/mcp.js): where the person's Claude stalled or guessed in
  APP_UX10's MCP walk. save_model is never refused for a person: it writes the
  file as the model stood, then says "Not finished yet", naming the unsettled
  features and laying nothing (review_model lays the next). A bench run is
  still refused before anything is written: BrickBench, or a realset tab
  started with --held-out= (`CommandSocket.bench_run`). open_model over
  unsaved changes names save_first= (a file name): the model is saved in the
  person's models first, a file of another model never written over, then
  opened (g1: 2 calls, the car kept). edit_collection sets=["31058-1"] adds by
  number through the dialog's own add (`add_sets`), built= with it marks them
  kept built, and the answer gives each set's copies before and after, the
  loose parts in no set and the pieces on hand (r5: 1 call). pose_model lists,
  after the Poser's joints, up to 8 parts on a click hinge, hinge or turntable
  as a drag reads them (`bodies.parent_link`), with no assembly named, and
  swings one by `GrabDrag.for_session`, one undo (r2). attachment_points on a
  motor says how real sets mount one; check_design, edit_model and
  submit_design name a motor whose case swivels on one stud or one line of
  pins ("Before Simulate, its mount: ...", y6, r1). edit_steps says why
  nothing changed (all of the last step, already in that step), and step= past
  the last makes one new last step, never empty steps between (t9: 3 calls).
  The tab's line on other chats comes on a chat's first call and again only
  after another chat called (`firstHere`; tests/test_relay_chats.py), in a
  tab called by target= too: the tab says when it first answered that chat
  (`_meta` brickworks/heard, `ClaudeConnector.heard_before`).

- `mcpreach4 probe` (APP_UX11's mcpreach4; `src/ai/assistant.gd` `_every_way`,
  `_joined_as_real_sets`, `_hinge_mount_said`, `_numbers_said`, the what-if's words in
  `_run_tool`'s check_design; `src/net/app_tools.gd` `_hinge_reading`, `_hinge_sense`,
  `_hinge_locked`, `_hinges_held`, `_program_at`): the five stalls of mcpreach3's walk of
  19 November, each in its tool's own answer. attachment_points part= on a part with no
  studs (r1's and y6's SPIKE motor, a Technic beam) ends with every face it can stand on
  from the same corner, a line a face: its size, a motor's output (which way, which side,
  where), its joints counted by the way they run; then how real sets join it (a motor's
  case: AppTools.MOTOR_MOUNT_WORDS). A hinge half's answer says how real sets build on a
  hinge so it turns. move_part on a hinge's half says which half moves, which stays, and
  which way degrees= above and below 0 swings it (each read on a Grab of its own, nothing
  moved); both halves gripped by one part, the refusal names that part and what to move,
  and move_part with no part= lists such hinges as held still. submit_design's design
  answer names its parts' numbers against the check's brick N ("bricks 0-8 are
  #4-#12"; f3 moved "brick 14" and was told no brick has that number). simulate_mechanism
  at= reads the model's program to that moment and pictures it, each motor's angle and the
  line running, nothing set and no step to undo; with program=, set, run and pictured at
  at= in one call. check_design edit= says what the copy showed first, then that the model
  itself is as it was, with no part numbers for what it would put down.

- `m3review probe` (m3review's attacks on mcpreach3, made checks by m3fix;
  `CommandSocket.bench_run`, `_unsettled_said`; `AppTools._built_asked`,
  `_built_after_add`, `_pose`'s named joint; `CollectionDialog.add_sets`
  returning the store's answer): a held-out tab's save over 2 unsettled
  features refused with no file, a person's written with 10 parts before and
  after; pose_model joint=1 on 42109-1 begins no reading of the drag joints
  (`GrabDrag.read_began`), the list still does; edit_collection sets= with
  built= checks every argument before the add (copies counted with those
  being added, a set not owned, built=true, built=false as absent, an en dash
  read as a hyphen), and a reply lost after the add or after the Built marks
  says it may have been made, never "Nothing was changed". Against
  `python3 -I tools/collection_standin.py 10910` (one row in memory,
  drop_adds/drop_builts make an op and then answer 502 on every resend):
  d423057a7 failed 20 of 23 (held-out) and 21 of 27 (a person); m3fix 0.

- `mcpreach2 probe` (APP_UX9 #10; `src/ai/assistant.gd` `_where_to_attach`,
  `_whole_for_points`, `_spread_points`, `_output_said`; `src/net/app_tools.gd`
  `TURNTABLE_SAID`, `held_to_pool`, `_pool_said`, `_what_moves`;
  `src/ui/simulate_panel.gd` `_session_driver`; the relay's other-chats words
  are in web.md's two chats): where the person's Claude stalled or guessed in
  APP_UX9's MCP walk, each in the answer that would have spared it.
  where_to_attach with nothing selected reads the whole model (up to 2,000
  parts, else the 2,000 put down last or those nearest near=), parts= the
  parts named; forty numbered points spread over every kind, facing and part,
  the rest counted by kind and drawn as up to 400 dots: f5 was asked to select
  everything first. A point facing the ground at the ground is not free
  (`OpenPoints.GROUND`; nothing goes under the ground), only counted: the f5
  car's numbers were half hollows under its own bricks. Its picture is from
  the corner facing more of the points (`_corner_view`), and the caption
  counts those facing away: a truck half up, half under was drawn from
  straight above, and the session made a second picture to see it. A turntable's answer says the camera goes once round a
  model that stands still, its lights and backdrop with it (it is drawn by
  turning the model before a still camera, which makes the same frames): f4
  said "I can't tell". attachment_points on a motor with an output (SPIKE,
  Powered Up, Simulation.split_output) names the output's axle hole and pin
  holes as the output's, which turn, apart from the case's;
  simulate_mechanism driver=<a motor's number> drives its output (it said the
  motor "is the base"); move_part's list names the motors and that their
  outputs turn when driven, not by a drag. y6's session had pinned its arm in
  the hub's ring, which Simulate reads as the output's: what it missed was
  being told so. submit_design pool= holds a design to one set's parts, or
  several sets' pooled, as mine=true does to the collection (OwnCounts.over
  against OwnCounts.set_needs): a set by its number ("31058" is 31058-1), never
  its name; a set under test is not given.
- `mcpreach probe` (APP_UX8 #11; `src/net/app_tools.gd` `PERSONS_OWN`,
  `_booklet_pdf`; `src/net/download.gd` `unused`, `free_stem`, `kept_note`;
  `src/ui/exports.gd` `closed_words`; `ClosedMesh.open_edges`): what the
  window does that a session does not, told to the session. Build together,
  Share, Import and Comments are WINDOW_ONLY, each the person's own; their
  names and menu rows are in export_model's description (every session reads
  tool descriptions; MCP instructions are cut at ~3,800 characters) and in
  read_guide("app")'s first lines: n7 of the MCP walk said there was no such
  feature. `export_model format=pdf` draws the booklet into user data, writes
  only the PDF where Export writes (booklet_pdf.gd, its fonts carried) and
  says any letter its type cannot print, with its cover pictured as the PDF
  prints it (the walk's x2 session looked again in a fourth call without it);
  on the web it refuses and points to
  the booklet tab's own Save as PDF. Every write nobody was asked about takes
  the next free name with "_2" (pods_render_2.png; a turntable's .webp, .gif,
  .mp4 and frames' folder one stem) and the answer says the first is kept; the
  person's save dialog is as it was (Godot's own "replace?" first). A 3MF's
  answer says each object is a closed solid, checked after closing, not
  assumed; an STL's says it is not, per part (LDraw as drawn), and that a 3MF
  closes every part. Red on cdc640d3e: 25 checks, before the cover check. Probes that keep their
  files between runs read the name a write took, never the name asked
  (render, lineart, animation).
- **What a builder hears is true and said where it is read** (designfric,
  2026-11-30, from showcase's builders' notes). Every check and every
  design's submit says in how many pieces the model comes up
  (`Assistant._pieces_count_said`): a hull resting on the sea baseplate is
  "In 2 pieces", never "One piece", and Tested parks a resting piece only
  when its own sub-model says it is one (`Tested._own_build`). A pane or
  door given its frame's x, y, z and rot is seated where sets seat it
  (`_nest_inserts`), and attachment_points says "What nests in it". An old
  part number in search_parts is answered as the part placed for it, with
  its colours by name (`_colours_made`); a clear colour made solid is said
  with clear parts of its kind (`_clear_lost`). A design submitted again
  keeps its steps and their names (`_steps_carried`); edit_steps finds a
  step by "#N". check_design `{}` or by name checks the model standing.
  The fresh-look gate lets say-only tools through; the surface pass keeps
  its "no" zones for the same design; the detail pass measures an assembly
  as the model's kind (`_kinds_of_assembly`). add_minifig says an empty
  hand first, as a hand; a tile laid again as a plate under a part is said
  in the check's answer; a part the check seats is told where to be written;
  the symmetry line names a part in a section by where its box starts;
  tools/brick.py prints a picture's whole path. Probe: `designfric_probe`
  (cases 1-7; pre261 fails them) and `tests/test_brick_cli.py`.
  designfric2 (dfrev's review): the frame's place and the insert's are read
  in the section's own coordinates (`_own_at`), so a pane added later to a
  window of an offset or turned section is seated, and an insert moved onto
  its frame's place is seated as one added there; attachment_points's rot
  for each insert is generated from what `_nest_inserts` seats
  (`_nest_turns`: a shutter "its rot + 3 on the left or its rot + 1 on the
  right", glass "either way round"), and nothing of 60594's five inserts
  (`NEST_UNSAID`: following those words was refused 40 of 40, dfrev3 W1);
  what follow_saved changes beyond the parts goes into the design's step
  (`BrickWorld.note_undo`). A carried step is kept whatever the part rests
  on now (dfrev F3, parked by designfric4 after dfrev3: author_steps.gd is
  pre261's but for the `any_steps` a resubmit passes). Probe:
  `designfric2_probe` (F1, F2, L1, L2, F3's undo and redo; F3's step-follow
  printed "parked", not counted; e272f4e6b fails them).
- **The faults the 12-05 builders worked round** (designfric7, from
  showcase4-7's FINDINGS; landed by designfric8 without its save refusal, so
  save_model is pre261's and dfsaverev's probe guards it). check_design names every line nothing bridges
  for six plates or more, ten at most, each with its heights
  (`_unbonded_seam`). Sky between two things is a crack only when they are
  beside each other in plan and something of the model closes the slit
  above (`_slit_in_one`): towers standing apart, a silo or a chimney beside
  a roof are not; the answer names the parts either side. add_minifig on a
  smooth face says it stands loose and names the nearest spot a stud holds
  (`FigureTool._smooth_said`). Doors 5032, 60621, 60797c02 in 60596, 60616a
  in 30179 and 7930 in 3579 are seated (NESTS, measured over the OMR by
  bench/results/designfric7-2026-12-06/door_seats.py), and an insert seated
  in its frame is held by it (`Assistant._nest_joins` joins the two): 5032,
  7930 and 3579 have no hinge label of BrickNet's, so a door forgiven its
  overlap was refused as floating or a piece of its own. Probe:
  `designfric7_probe` (pre261 bb3cfb2ee fails them; `--resave=LIST` opens and
  saves designs by the person's Save and by export, sha256 on FILE lines).

## How to reach it

```sh
godot --path .                     # then tick "My Claude" in the design panel
godot --path . -- --ask-claude-code="a small post box"   # the same, from a script
godot --path . -- --ask-copilot="a small post box"       # on a GitHub Copilot plan
godot --path . -- --mcp            # the app, with the port open on 8787
godot --path . -- --mcp=8790       # a second one, beside the first
claude mcp add brickworks -- /mnt/Projects/brickworks/tools/brickworks_mcp.py
```

By hand, without MCP at all:

```sh
tools/brick.py __about__ --port=8787      # how to design well here
tools/brick.py __tools__ --port=8787
tools/brick.py search_parts '{"query": "wedge 4x2", "limit": 5}' --port=8787
tools/brick.py check_design "$(cat design.json)" --png=/tmp/look.png --port=8787
tools/brick.py clear_model --port=8787
```

Or with nothing but a shell:

```sh
printf '{"id":1,"tool":"__ping__"}\n' | timeout 5 nc 127.0.0.1 8787
```

## How to check it

Static: `pyright` covers both Python files.

Runtime:

```sh
godot --headless --path . --script src/dev/mcp_probe.gd   # the app's half, queue included
godot --headless --path . --script src/dev/mcp_sync_probe.gd       # the list, the guide, the menus in step
tools/probe.sh designfric_probe                                     # builders' frictions: pieces said, nested parts seated, old numbers' colours, steps kept, check as it stands, passes, smaller answers
tools/probe.sh designfric2_probe                                    # every NESTS pair seated at the rots its words say, panes in sections seated, a carried step never before what it rests on, a copy's step undone
godot --headless --path . --script src/dev/read_only_probe.gd      # a tool that looks changes nothing
godot --headless --path . --script src/dev/claude_undo_probe.gd    # what a session changes is one undo step
tools/probe.sh savereview3_attack_probe                             # whose a step is: the person's Delete, paint, Ctrl+Z, Ctrl+Y by real keys while a chat's call works stay theirs (D1-D4, E1, E2)
tools/probe.sh savereview3b_attack_probe                            # K1-K6: a Delete or paint said first and landed a frame later is its maker's; a chat's fold never lifts its paint over the person's; T: a 6,000-part step kept in about 0.01 ms, as on pre261 (K4/K5 skip their timing: save_model ends in the frame it begins)
tools/probe.sh savereview2_attack_probe                             # U1-U5: a chat's undo takes only its own steps, never the person's laid between, nor one redone
tools/probe.sh actorstamp_probe                                     # S1-S2: edit_steps/edit_booklet keep their step frames later as the chat's; the person's paint meanwhile stays theirs
godot --headless --path . --script src/dev/clearundo_probe.gd    # each step that lays the floor again undone whole: count, plates, parts, Save's bytes
tools/probe.sh first_design_undo_probe                              # a first design's floor and parts one step, undone and redone whole
tools/probe.sh first_session_probe                                  # the first design on the example is a model of its own
tools/probe.sh undo_ids_probe                                       # a part back from Undo or Redo keeps its number
godot --headless --path . --script src/dev/app_tools_probe.gd      # the window's commands as tools
godot --headless --path . --script src/dev/mcphand_probe.gd        # Mirror, Split, Merge, Measure and what the person sees, as the window does them
PROBE_SIZE=1400x900 tools/probe.sh seeing                           # what a session sees: six views in one picture, highlight/xray/step, a booklet page against its PDF, hand tools pictured, how Best was drawn (also PROBE_SIZE=1280x720)
PROBE_SIZE=1400x900 tools/probe.sh seeing2                          # how parts join and what it made: the stud map read part by part, View, Stud directions, highlight "3024"/"step:3"/"red", check_design's findings pictured, a pull by brick number, six frames of a build and a motion (also PROBE_SIZE=1280x720)
tools/probe.sh mcpsee3 && PROBE_SIZE=1280x720 tools/probe.sh mcpsee3   # a session picks out 4070 however quoted (#6 and #11 of the walk's Pods), save_view in 1 call back by its key and by render_model view= within 0.1° and 0.1 LDU, in_view lists it; pictures in MCPSEE3_SHOTS or user://mcpsee3_probe
tools/probe.sh mcppalettes && PROBE_SIZE=1400x900 tools/probe.sh mcppalettes   # palettes read-only; edit_palette makes 12 parts + Gatepost in 1 call, the bin's own byte for byte; Gatepost placed whole in another model in 1 call to 0.01 LDU, one undo; take_out/rename/delete, agreed=true; pictures in shots/mcppalettes/
tools/probe.sh mcpreach2_probe                                      # where_to_attach of the whole model a picture in 1 call, a turntable says the camera circles a still model, a SPIKE motor's output holes named and driven, submit_design pool=31058-1 over by part
tools/probe.sh mcpreach3_probe; tools/relay_probe.sh mcpreach3      # r5 only with the relay: a save never refused, open save_first= in 2 calls, a set added and kept built in 1, a click hinge posed with no assembly, a motor's mount said before Simulate, edit_steps says why
tools/probe.sh mcpreach4_probe                                      # every face of a part with no studs in 1 call, a click hinge's brick moves its other half and says which way, submit_design's numbers, simulate_mechanism at= with nothing written, a what-if says what the copy showed first
python3 -I tools/collection_standin.py 10910 & BRICKWORKS_API=http://127.0.0.1:10910 tools/probe.sh m3review_probe -- --held-out=31058-1 --assistant=on   # and with --assistant=on alone: a held-out save refused, a person's written with nothing laid, a named joint posed with no reading, every edit_collection argument checked before the add, a lost reply said may have been made
tools/probe.sh mcpreach_probe && PROBE_SIZE=1280x720 tools/probe.sh mcpreach_probe   # Together/Share/Import/Comments named with where, export_model pdf read back as typed in 3 calls, free names keep the first file byte for byte, 3MF/STL closed solids as lib3mf reads them
godot --headless --path . --script src/dev/mcpcad_probe.gd         # CAD answers without the method, designs with it, the refusal's place, attachment_points parts=, in_view at step 4 of 9 with a part in hand
node tools/web/in_view_flow.mjs --dir=build/web --out=shots/in_view [--size=1400x900]   # in_view in the browser: step 4 of 9, 3004 in hand turned once over the floor, a picture laid by the mouse and keys; nothing changed; step 4's bricks drawn in the picture, and again in --again=4 more openings with Next at once (a local export, .env loaded)
BRICKWORKS_API=http://127.0.0.1:8790 godot --headless --path . --script src/dev/gallery_tool_probe.gd   # the gallery, with relay_server.mjs 8790 running
godot --headless --path . --script src/dev/gallery_tool_probe.gd -- --played   # its played answers alone: licences, sorts, moves, the front, builds, comments, designers; no server
godot --headless --path . --script src/dev/mcp_walk_probe.gd       # what the 2026-10-19 walk-through's sessions met: what moves, the steering's angle, animating it, a gallery copy, What can I build?
tools/probe.sh mcp_walk3_probe                                      # what the 2026-10-20 walk-through met on its observatory: motions after others, a rack's slide said, held joints said, a sequence's frames, saved and opened, racks in check_design
tools/mcp_check.py                                        # the relay's half
tools/mcp_check.py --port=8787                            # against an app you opened
BW_BYPASS=$VERCEL_BYPASS node tools/web/model_view_check.mjs --url=<a preview>/app --out=shots/model_view   # the model shown in Claude (MCP Apps)
node tools/web/model_view_check.mjs --url=http://127.0.0.1:8797/app --relay-only   # ...its relay half, with relay_server.mjs 8797
godot --headless --path . --script src/dev/viewer_tools_probe.gd            # the viewer's own tools, on the real scene, and a job's answer
MESA_VK_WSI_DEBUG=sw xvfb-run -a godot --path . --resolution 1400x900 --script src/dev/viewer_tools_probe.gd   # ...in a window (on the GPU lease): the picture through the job
godot --path . -- --mcp=8847 --jobs-after=0 & tools/mcp_check.py --port=8847 --window   # every call a job, in a window: the bridge's answers followed, view_model's picture
node tools/viewer/scene_check.mjs --scene=.scratch-data/godot/app_userdata/Brickworks/viewer_tools_probe/scene.json   # the card reads what the tab packed
node tools/viewer/build.mjs --deps=DIR --check                               # the committed page is the build of tools/viewer/ (ci_gate.sh runs it, deps in ~/.cache/brickworks/viewerdeps)
BW_BYPASS=$VERCEL_BYPASS node tools/web/app_host_check.mjs --url=<a preview>/app --host=DIR/basic-host --out=shots/app_host   # in the MCP Apps reference host
node tools/viewer/first_paint.mjs --scene=.scratch-data/godot/app_userdata/Brickworks/viewer_tools_probe/scene_400.json --scene=.../scene_4000.json   # sizes and first paint, after viewer_tools_probe -- --sizes
```

The reference host is ext-apps' `examples/basic-host`, used as it is, in a
directory of its own (downloaded code): `git clone --depth 1
https://github.com/modelcontextprotocol/ext-apps`, copy `examples/basic-host`
out, `npm install --ignore-scripts` there, then build its two pages with its own
vite (`INPUT=<dir>/index.html` and `INPUT=<dir>/sandbox.html`, `vite build <dir>
--config <dir>/vite.config.ts`). The check runs its `serve.ts` with node, points
the browser from its fixed sandbox address (`localhost:8081`) to `--port`+1, and
stands three MCP connections between it and the relay, each signed in with
OAuth: one that strips `_meta` from every result, one that never says it shows
pages and refuses the page any tool its model was not listed, and one that
passes everything on.

Proves it when: "the page asks the tab for the model itself (tools/call
viewer_scene)" and "draws the model in 3D: WebGL …% of it the model" with every
part drawn, for the host that strips `_meta`, first; then a drag turns it, a
click is in basic-host's Model Context and in the tab's `selection`, Check
tints (warm pixels up, the rest clay), the instructions step forward and back,
Parts gives the BrickLink list, full screen is given, Open in Brickworks opens
`/app?tab=<the tab>`; the strict host's page reads `brickworks://viewer/scene`
and draws the same; the host that passes `_meta` draws from it without asking,
and keeps the viewer's tools from its own list. Against main it fails at "the
page asks the tab for the model itself".

```sh
tools/mcp_check.py --port=8846 --jobs                     # ...in a window: Orthanc's turntable as a job
```

A job's answer (2026-10-16): `viewer_tools_probe` ends with "a call that
became a job answers, once done, as it would have at once" — view_model and
look_at_model asked inline, then with `after_s` 0: each "Started job N" with
`brickworks/job` in its `_meta`, then one `job` call giving the call's own
blocks (in a window `text,text,image`), the same `brickworks/view` parts,
scene and views, and a client that does not show pages the same words and
picture with no `_meta`. `model_view_check.mjs` section 4 does the same
through the relay in a second tab opened `/app?jobs-after=0` (called with
`target`), and shows the card the "Started job" answer: it calls `job`
through the host and draws the picture. Against m33 section 4 fails at "job,
once done, gives its answer with the _meta it would have carried at once".

For the subscription path:

```sh
godot --headless --path . --script src/dev/claude_code_probe.gd
```

Proves it when: it ends on "a design run can reach the bricks and nothing else" —
the command carries `--strict-mcp-config`, `--tools ""` and `--restricted`, and
never anything with "dangerously" or "bypass" in it. That is what makes the
feature safe, and it is not the allowlist: `--allowedTools` only grants
permission, it never takes any away. And "the session sees no key and no token:
key=none token=none" — a real child started the way a design starts, with
`ANTHROPIC_API_KEY` and `ANTHROPIC_AUTH_TOKEN` set in the app, must not see
either, or Claude Code bills the key instead of the subscription (it did, from
any shell that had sourced `.env`); the app keeps both afterwards. A plain
`OS.execute_with_pipe` fails it. A real run spends somebody's subscription and
is done by hand with `--ask-claude-code=`; it prints "on your subscription, 9
tools, all of them this app's" when it connects.

For the Copilot plan path (the CLI installed anywhere, no sign-in needed):

```sh
npm install --prefix "$SCRATCH/cli" @github/copilot
tools/probe.sh copilot_cli_probe --copilot="$SCRATCH/cli/node_modules/.bin/copilot"
```

Proves it when: it ends on "a design on the person's Copilot plan reaches the
bricks and nothing else". Read without running: `--available-tools` names
exactly the app's tools, `--allow-tool brickworks`, `--deny-tool shell` and
`write`, `--disable-mcp-server` for each of theirs, never `--allow-all-tools`
or `--yolo`; the child sees no GH_TOKEN or GITHUB_TOKEN and keeps
COPILOT_GITHUB_TOKEN; AWS's `copilot` is not found, GitHub's is, with no shell
PATH; My Claude and My Copilot untick each other. With `--copilot`, the real
CLI runs on Copilot's own BYOK against `tools/provider_stub.py --tool-prefix
brickworks-`, in a COPILOT_HOME of its own whose "mail" server marks its
start: unfenced it offers bash, web_fetch and mail-send_email and starts the
mail server; the port answers an id of 1 with 1, not 1.0 (Copilot's rmcp
client gave up on 1.0 with 0 tools); sent through the panel with My Copilot
ticked, the six-brick tower
stands, every request offers the app's tools and nothing else and carries HOW
TO WORK, and the mail server never starts. Without `--copilot` the live part
prints "----" and is not run. A real design on a plan is by hand:
`copilot login`, then `--ask-copilot=`.

And `mcp_probe` ends on "a session outside the app can use the app's own
tools" — a client connects over real TCP, gets every tool (41 on 2026-10-13) carrying a schema,
searches the real catalogue, submits a design that puts 3 bricks in the world, and
has a floating brick refused, and three clients asking at once each get their
own answer while the app does them one at a time. Over HTTP, a body with an
accent in it is answered, and so is a second request sent in the same write.
`mcp_check.py` ends on "a session can drive
Brickworks over MCP" — initialize, ping, `tools/list` with MCP's `inputSchema`
spelling, a search, a cleared baseplate, a design that lands, a save read back off
disk, and the no-app case answering "not running" with the command to start it.

`gallery_tool_probe` ends on "a session can search the gallery and read a model
in it, and only read" (30 checks against the local functions and the live
database, 2026-10-13): `gallery` in `tools/list` with the gallery's own 11
kinds; a page newest first, each line a model with its link id, credit,
licence and counts, and how to read one crediting its builder; a search, a
kind most viewed first, nothing found said so; a kind, a size, a sort and an
open that are not one refused in words, and a link never shared; one opened
with its link, licence, sub-assemblies, size, parts by kind, the most used and
"Read-only", its picture an image block, `picture=false` leaving it out;
every model on the first page opened in turn, each printed with what its owner
wrote, its kind and tags and its licence, which must be the one its line in
the list gave (one check a model: the seven seed models, 2026-10-13); the
baseplate's part count unchanged, and still answered while the tab shows a
shared model; then, from answers played by `FakeGallery`, each licence's
words, the owner's description, kind and tags, a size and kinds read from the
file, and the most used part named. And, played too, the newer questions: the
seven sorts offered and `shelves`; Top builds and Most built said; a line's
builds, moves and Tested mark; Parts I own refused to nobody signed in with
nothing asked, then asked as the person (`mine=1`, their session) with "you
own 80 of its 93 pieces"; the front's pick and why ("built 3 times this week,
remixed once this week") with its moves, the small builds, and what they can
build now only when signed in. And a model's own motions (1484-1 with
`tests/fixtures/motions/1484-1.motions`): its list line `motions: "Open the
gates", "Open the mailbox"`, `open=` saying `Its motions (2): "Open the
gates" (2 s, 2 joints), "Open the mailbox" (1 s, 1 joint).` and how to play
one, `open_model link=` (the link answered by a `FakeShared`) naming them,
and `play_motion` playing "Open the gates" by that name, both gates 90°.
`-- --played` runs only the played part, with no server (37 checks, all ok,
2026-10-20). `mcp_check.py`, with the app's
`BRICKWORKS_API` at a deployment that has the directory (or the local
functions), also searches the gallery over MCP and opens a model with its
licence, size and picture as an MCP image block: the newest the list itself
(`/api/share?op=list` of `BRICKWORKS_API` or brickworks.diy, up to three
pages) says has a picture (`image`), named in the line ("the gallery lists a
model with a picture: <name> (<id>)", then "<id> opened as a reference").
Until 2026-10-17 it opened the newest, which was a probe's model with no
picture while share_probe ran on the live site, and all five desktop release
jobs failed on it (run 39017125610). A real session, on
the subscription (`env -u ANTHROPIC_API_KEY claude -p ... --strict-mcp-config
--tools "" --restricted --allowedTools mcp__brickworks__gallery`, against an
app started with `--mcp=PORT`), asked for a castle as a reference, answered
from the tool alone with its maker, its size and main parts and that, with no
licence chosen, it may be learned from but not copied (2026-10-13).

`mcp_sync_probe` ends on "the MCP is in step with the app". `app_tools_probe`
ends on "a session can do what the person does from the menus": every one of
the ten called through `answer_rpc` (the connector's and the HTTP port's
path) and read back off the model — the floor it stands on, the step a part
is in, the tube's pieces, the turret's transform, the file on disk — one undo
each, and each refusal naming what to give. Headless, `render_model` and the
picture and booklet exports are refused with "without a window"; in a window
(it runs again on screen in the suite) a quick 720p render comes back with
its picture and is written where Render writes, the crane's animation is
written as a WebP, and the picture and the
booklet are written where Export writes. The probe points `Exports.folder`
and `RenderDialog.folder` and `PosePanel.folder` at its own folder, so nothing lands in Downloads.
Its brickify part serves `tests/fixtures/brickify/bunny.obj` from a web
server of its own on 127.0.0.1 (`AppTools.fetch_near`, which only a probe
sets) and reads the bunny back off the model as one sub-assembly, one undo
step; a link to this computer, a link naming no 3D model and a file over the
cap are each refused, and a link that is not http(s) is told to use `file=`.
`file=` (and a path given as `url=`) lays the same bunny from its path on
disk, one sub-assembly; `file:///etc/passwd` is not read (not a 3D model's
kind) and a path that is not there is said so. Its prints part prints an svg on a 2 x 2 tile and reads
the printed part back where the tile stood, in its colour, one undo step, and
sticks a sticker on a brick's -z face facing -z. Its make_unique part cuts
Wheel (copy 2) loose, by name and by a part in it, and reads the paths back.
Its "long work, as jobs" part: a Studio file answers at once with a job that
is the window's bar, a call meanwhile is told the app is busy, `job` gives the
.io once done and refuses a number that is not one, and `open_model` with
`after_s` at 0 becomes a job part way; in a window, a turntable is counted in
frames by `job` and stopped by its cancel with no WebP written.

The turntable of Orthanc over the real relay needs an app in a window with its
port open, its own data folder and its own Downloads (an `XDG_CONFIG_HOME`
whose `user-dirs.dirs` points `XDG_DOWNLOAD_DIR` at a scratch folder), then
`tools/mcp_check.py --port=PORT --jobs`: the first answer in under 2 s, the
frames counting up as it is polled, the WebP read off disk with its 36 frames,
and a second turntable cancelled part way with no WebP written.
`mcp_check.py` also sets a floor, undoes it, lists the steps and the parts
over the real relay, and checks `tools/mcp_tools.json` names every tool.

All of these are in `tools/check.sh`.

## Gotchas

- **The port is for programs on this machine, not web pages.** It answered
  every origin (`Access-Control-Allow-Origin: *`), so any page open while the
  app listened could clear the baseplate or save over any file. A request with
  an `Origin` header (every request a page makes) or a `Host` that is not
  127.0.0.1, localhost or [::1] (DNS rebinding) gets a 403 and runs nothing;
  Claude Code, curl and Python send neither. `save_model` takes a file name, not
  a path, and writes it with the app's own models (`ModelStore.SAVE_DIR`, where
  Open lists them), never over one the session did not write itself: a design
  run had left `orthanc.ldr` in the directory the app was started from. While
  the design has assemblies without a close review, the answer carries the
  next one's (`Assistant.next_review`; see assistant.md, "reviewed from
  outside"). `mcp_probe` listens on the first free port from 8791, since
  another session's relay can hold it.
  `mcp_probe` sends a page's request and a rebound one (the baseplate keeps its
  bricks), a path that climbs to /tmp, and a save over the person's model.
- **Content-Length counts bytes.** The socket read the body in characters, so
  one accented letter left it a byte short for ever: the app never saw the call,
  and the session waited out the ten-minute tool timeout. Orthanc run 10 lost both
  its submits to "the palantír" in a note. A call that "times out" while the app
  stays responsive to every other tool is this kind of bug, not a slow check.

- **The two halves fail differently.** The socket can be perfect while the relay
  answers `tools/list` with an empty array, and a session then sees a server with
  no tools and no error to explain it. That is why there are two checks and why
  `mcp_check.py` reads `inputSchema` rather than `input_schema`.
- **`properties: {}` is a correct schema.** `clear_model` takes no arguments. A
  check that asks for a *non-empty* properties object fails it, which is a bug in
  the check.
- **The app restores its last model on start-up.** A design submitted at the origin
  lands inside whatever was already standing and comes back as an overlap. Call
  `clear_model` first — a session arriving at an app somebody is using faces
  exactly this.
- **`submit_design` alone does not build anything.** Inside the loop it sets a
  design aside and the loop then checks it and stands it up. `Assistant.use_tool`
  does that second step, which is the only reason it exists rather than the socket
  calling `_run_tool` directly.
- **127.0.0.1 only, and off unless asked for.** An open port that drives the app is
  not something to run by default, and binding the wildcard address would offer it
  to the network. There is no authentication beyond that.
- **One port per app.** Parallel sessions must pass `--mcp=PORT`; the second app on
  8787 says the port is taken and carries on without a socket.
- **One call at a time, across every client.** A session may open several
  connections and send a call down each in the same breath — Claude Code does,
  three `look_at_model` in one turn. There is one baseplate, one lattice and one
  thing that takes pictures, and two picture takers sharing a viewport interleave
  their waits until one of them never gets the frame it is waiting for. The call
  then sits there until the relay's three minutes run out. A real Voyager design
  run said so out loud — "the renderer keeps timing out" — and spent its last ten
  minutes unable to look at what it had built. `_take_a_turn` / `_hand_back` queue
  them; the per-client `busy` flag was never enough, because the second call
  arrives on a different client. The queue waits on **frames**, not on a
  hand-back signal: waiting on the signal alone reads as a deadline and is not
  one — if whoever holds the app never finishes, the signal never comes, the line
  that checks the clock is never reached, and the hang is back one layer down.
  `queued_for` is a variable rather than a constant so the probe can shorten it;
  nobody runs a check that waits a hundred seconds.
- **No assembly animation when nobody is watching.** Every submit and every edit
  emits `built`, and the window then plans build steps for the whole model and
  shows it assembling a step at a time, each step walking every brick
  (`BuildPlayback`). On run 15's 3,000-part Orthanc driven off-screen a frame
  took 13 s while it played, so a look took 130-220 s, `add_rooms` 159 s and a
  restyle 249 s; the session waited on an animation in a window nobody could
  see. An app driven from the command line (`main._driven`, the same flags that
  turn vsync off) skips it: the same calls took 3.6 s, 11.6 s and 11.8 s, and a
  look 0.3 s. Time a driven session's calls with `tools/brick.py` before
  blaming the model's size. Since 2026-10-11 the animation is cheap in a window
  too (only what is new, a step a count per batch; see view.md's build
  animation), so this is now about not drawing for nobody rather than about
  surviving it.
- **A check from outside changes nothing.** `check_design` put its trial on the
  baseplate as the app's own run shows a draft, unless the session had built
  the model standing there itself: the owner's test gear and axle landed on an
  opened model as bricks #223 and #224 (2026-10-13). Only the app's own run
  (`_busy`) shows a draft now. `read_only_probe` opens a model and calls every
  tool that only looks — check_design, the searches, the guides, the looks,
  the selection, where_to_attach, edit_selection check_only, review_model of
  the whole and the creative pass, search_gear_ratio, look_at_picture,
  find_reference, and through the socket on the app's scene parts_list, gallery
  and job — and the parts, colours and transforms are the same to the byte
  after each; and it fails if a tool `CommandSocket.HINTS` calls read-only (so
  Claude is told it is) is not among them. (review_model with a feature lays a
  real set's piece by design: a change, one step to undo, so it is not
  read-only.)
- **What a session changes is one undo step, its own.** An edit_model from
  outside went into no history at all, so the person's Undo after it took back
  their own last part and left Claude's edit standing. Every call through
  `CommandSocket._run` (the MCP port, the web connector, a subscription
  session) that changes the model (its row of `CommandSocket.HINTS` is not
  look or file) and is not in `NOT_A_STEP` has its change made one
  step, "Claude's edit model (1 put down)": a call that keeps its own history
  (the window's commands, edit_selection) folded into one, any other as the
  changes its own code made, noted part by part (`ClaudeStep.steps_of`, never
  the model's difference over the call's time: savereview5), which the other copies of each
  sub-model it changed then follow in the same step
  (`CommandSocket._copies_follow`, `Assemblies.after_edit`; before copyfaults2
  a session's edit was recorded after after_edit had run, so no twin
  followed it). The answer is counted again once they have followed
  (`Assistant.recounted`): "Done. 3 bricks now; 1 other copy of its
  sub-assembly followed it." where it said "4 bricks now" of the 3 a removal
  from one of two copies left (cffix2; `copyfaults_probe` twin_every checks
  every session edit's count). And judged again: whether it stands, what
  broke and its sizes are of the model the follow left, not the one copy
  edited (`Assistant.followed_answer`, `_judged_again`; smalls1), where
  "it tips over" was said of a model balanced again once the other arm
  followed: `tools/probe.sh follow_reply_probe` (edit_model on one of two
  arms; 3 parts, nothing tips, the sizes `_measured` gives, and
  check_design after it agrees). The socket's own tools too:
  review_model with a feature lays a piece, save_model can hand the next
  feature back laid, and clear_model begins a new model as New does, its one
  step putting the old one back. That step is the clear's own
  (`Main.clear_model(true, …)`, not the difference): every part under its own
  number (`BrickWorld.clear(keep_numbers)`), the floor, the step looks, the
  copies' steps and chains, each sub-model's own lights and views
  (`BrickWorld.section_lines`) with the frame each copy holds them in
  (`section_frames`), so a copy moved after the undo takes its lights with it
  (pcfix), where each part not on the baseplate is in the tree
  (`held_paths`), motions, sections broken out and the model's
  name, file and lift (`ModelStore.identity`, Builder's "store" step), the
  parts it holds but does not show and those still being fetched, which land
  in the undo's own step (`identity`'s "awaited", `ModelStore._land_arrived`,
  their numbers in its "landed"), so its redo takes them off again and back
  on their way (`copyfaults_probe` clear_redo), and the
  file Save as wrote (`Main._put_identity`, `ModelBar.on_disk`); as the
  difference, the undo lost the steps and looks, put the parts back as an
  Untitled model with no file, and its redo left a part behind
  (`copyfaults_probe` clear_undo, clear_held, clear_file, clear_lit).
  `clearundo_probe` (smalls6 item 3) undoes, redoes and undoes again each
  step that lays the floor again: a kept Clear, a session's clear_model,
  set_floor to the grid, to 48 x 48, to none then 16 x 16, the baseplate made
  part of the model then cleared, another model opened over it. Each time
  the whole count with the floor in it, the floor's plates where they lay,
  the model's parts and the file Save writes, byte for byte. hpreview's
  "15 parts of 14" was its own open: `Main._open` is the start-up's, whose
  caller lays the floor after it, so the arm stood on no plate though its
  file says a 32 x 32, and the undo laid one. Opened as File › Open opens
  it (`ModelBar.opened`), the count is whole; hpreview counts it so again.
  `claude_undo_probe`: the person places a brick, a session edits, Undo takes
  the edit and keeps the brick, a second Undo takes the brick; then
  submit_design, review_model of a feature, edit_model (recolour, move,
  remove), restyle_model, add_minifig and clear_model, each one step that
  Undo puts back exactly, and each told to the autosave: a call that moved
  the world's revision raises `CommandSocket.model_changed`, which Main
  wires to `_on_model_changed` for the connector's socket and the port's.
  A figure goes down past the builder's signals (`Builder.put_figure`), so
  before 2026-10-19 a minifigure Claude stood up was lost on reload, and a
  clear_model went unsaved (the probe calls through the app's own connector
  socket, and fails both without it). Its counts leave out the baseplate:
  the probe clears the floor, Main lays it again at the end of the frame
  after the person's first part, and since a check runs on a worker
  (21040677) that frame comes inside the session's edit. Counted with the
  floor, it failed 3 checks from then until 2026-10-22.
  `undo_ids_probe`: a part Undo takes off and Redo puts back keeps its
  number (`BrickWorld.add_brick`'s `as_id`, from the step's `was`). It came
  back as a new one, and everything holding the old went stale: a
  session's next edit_model by the number it was told ("No brick has
  number 1"), the assistant's `_placed_ids` until Claude's next call, and
  the surface pass's `Finding.ids`, so settle_surface reject said the
  pieces were off while all 12 stood. Fails 4 checks on 1baf3516.
  `first_session_probe` (2026-10-25, walk256's M15): a session's first
  submit_design over MCP was built into the example Car a new account opens
  on, Claude called the car's parts "placed by hand", and saved them with the
  lighthouse; the panel took the car off only for a brief that began a
  conversation. Now every submit_design says it is going down
  (`Assistant.make_room`) and `Main._make_room` takes the untouched example
  off first, the design named for itself; `look_at_model` calls a baseplate
  part of the model "(the baseplate, part of the model)", never placed by
  hand (`Assistant._floor_plate`). Untouched means no step in the history
  either: a session's edit_model lays no part the builder hears as placed,
  so without it a session that added a tile to the car and then designed a
  garage took the car off. The MCP port makes room before the call's
  one step begins (`CommandSocket._run`), so Undo takes the first design back
  to the empty model it began. Proves it when (17 checks, "the first
  design on the example is a model of its own"): none of the car left, the
  design's 8 parts on its blue plate, called by its name; nothing placed by
  hand; the panel says the car came off; the next design replaces only the
  first and Undo takes each back, the first to an empty model; the assistant's own design
  after a question clears it too; a session's tile on the car's roof and then
  a design leave all of the car (the history guard: red with it taken out);
  a person's own part stays, placed by hand. A tile laid on the floor beside
  the car is refused as a piece apart from the model with no name
  (`Assistant._standing_apart`), and the world's y is up.
  The room a design makes belongs to its own call (`Main._room_for`, held
  by `CommandSocket._run`): a refused design gives it back
  (`Main._give_room_back`) only on the model it was made on, at the moment
  it was made (world generation, history depth, newest step and redo), with
  an empty baseplate; a design that stands keeps it and nothing is left for
  a later refusal. `tfrev_probe --case=room` (tfrev F1, fixed by
  toolfric2): a design stood and undone, from the car and from a saved
  untitled start, then a refused submit leaves the model, its name, its
  file and its Redo; so does one after an edit undone or kept and saved on
  the person's file, over an untitled model with parts, and in a sub-model
  (Save writes the same bytes). The moment also holds the model as the
  store keeps it (`ModelStore.identity`: name, file, share) and the Build
  together link it is shared on, so a Save, rename, Publish or a session
  started on the room while it is checked keeps it; a session whose room
  was not given back, or whose design made none (over a model that was
  already somebody's), is told the model on the baseplate by name and parts
  (`Assistant.model_named`); "as it was before this call" only when the room
  was given back (`Assistant.give_room_back`, tfqrev F3). `tfq3_probe`
  (tfq3): a refused design over the
  car with the person's Open, Open recent, a dropped file, New, an edit,
  Undo, Redo, a Save, a Build together start and another window's save
  mid-check, each leaving what the person did and its file's bytes; and
  BestOfTwo's second design put down only over the first as it ended
  (`BestOfTwo._first_stands`: not over a model opened meanwhile, nor the
  first undone). `tfqrev_probe` (tfqrev, fixed by tfq4): a refusal with no
  room after the person opened another model names that model; the second
  takes away only the first's own parts as it ended (`BestOfTwo._swapped`:
  all three parts the person pasted meanwhile stay) and goes down only while
  each of them looks as it did (`BestOfTwo._look`: not over a part the
  person painted). `read_tie_probe` (tfq5b): edit_model is tied to the
  model as it read it (`Assistant._changed_since_read`), reading what
  changed since from the world's record (`Assistant._since_read`:
  `BrickWorld.history` past `Model.read_mark`, the hand, and a full pass
  after a whole-model turn, `BrickWorld.unrecorded`); on Orthanc under 5 ms
  with nothing changed and 16 ms with one part laid, and a part painted or
  moved meanwhile, or the model turned, still refuses. `--case=joint`: a hinge base on a smooth
  6 x 6 tile is said loose, a banana in its tile's clip is not. `--case=hinge`:
  a nested hinge's studs are said in its section's frame. A joint holds a
  part only through what grips (`Assistant._joint_holds` over clutch and
  joints, never resting), so a click or clip-and-bar hinge lying flat on
  smooth tiles is said loose (tfrev2 J1, fixed by toolfric3):
  `tfrev2_probe --case=joints`, with hinges on studs, nested and clips.
  "Said loose" is a part named first in an item under a loose heading
  ("not held", "floating", "loose", "Resting on a smooth face"): the check
  says each heading on its own line, so a probe that reads one line at a
  time never sees one (toolfric4). A part that takes studs put on a 2 x 2
  tile in a design stands on the plate of its size, which the check lays
  in the tile's place (`Assistant._studs_where_stood_on`, "laid 1 tile again
  as plates"): held, and the joints case says so; a smooth face the check
  keeps is a 6 x 6 tile (10202) or a tile in a section.
  `first_design_undo_probe`: a call that keeps steps of its own and changes
  the model past them too is both, one step. A session's first submit_design
  lays its parts with no step, then the floor it chose is kept
  (`FloorLayer.choose`, and `adopt` for a baseplate part of the build); only
  the floor's was folded until 2026-10-22, so Undo left the parts. Now
  `_one_step` keeps what the call's own steps do not name
  (`ClaudeStep.record`, named by those steps alone, not the redo they
  cleared) below them, as it came first: kept newest, it was redone before
  the floor, which was laid round nothing, and a baseplate part of the build
  came back as scenery. Twice from the bare baseplate the person places a
  part and a session works: a first design on a tan baseplate part of the
  build, review_model, settle_feature (reject), edit_model, place_technique
  and set_floor on that baseplate; then a design on no floor and one on the
  baseplate. Each is one step that the person's Undo takes back exactly and
  Redo puts back (part, colour and place of every part, the floor's words,
  whether the model has its own plate); the session's undo of its steps
  leaves the person's part, and Undo pressed until nothing is left leaves
  the bare baseplate, Redo every part. set_floor's Undo puts the plates
  back where they lay (`FloorLayer.put` keeps them with the step): laid round
  the model as it stood, the model's own baseplate came back as the floor.
  And the second design stands in the first's place after the first was
  undone and redone: `Assistant.follow_renumbering` reads its ids through
  `Builder._live`. Fails 8 checks on 4c747508.
- **A tool waits for geometry; it never says "not arrived".** On the web a
  part's geometry comes from the parts bucket the first time it is asked for.
  attachment_points answered "has not arrived yet" for 32523 and 87559, both
  in the bucket (`tools/storage_parts.py --check`: 0 to upload; the live pack
  names the same hashes): it never waited. It waits now
  (`Assistant._geometry_of`), and `_ensure_parts` waits until each part has
  come or is not coming, on the Working bar, not a fixed 20 s, which a browser
  drawing in software at a frame every few seconds ran out of before a gear
  arrived.
- **A picture needs something to draw with.** Over the socket from a headless app
  the look falls back to a text elevation; from a windowed one it is a PNG.
- **`--allowedTools` grants, it does not restrict.** The first run of the
  subscription feature inherited everything the person's own Claude Code has: a
  shell, a file writer, and whatever MCP servers they use — on the machine this
  was built on, their email and their documents. It called `Bash` twice before
  anybody asked it to. Three flags take away: `--strict-mcp-config`, `--tools ""`,
  `--restricted`. The probe checks all three.
- **Not a credential proxy.** Services exist that borrow subscription tokens and
  serve them as an API endpoint. They break the terms the subscription is granted
  under and would put the person's account at risk, so this runs the program they
  installed, as them, on their machine, instead.
- Nothing about this sends the person's API key anywhere. That is the point: the
  key stays in whatever session is already holding it.
