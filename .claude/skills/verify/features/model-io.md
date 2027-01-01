# Model I/O

Whether what you built is still there tomorrow, and still means the same thing.

<!-- covers: lib:save and reopen, lib:ldr read and write, cli:export a model, ui:seat an old model, ui:picture of the model, ui:parts lists for shops, ui:save dialog on the desktop, cli:save dialog probe, ui:a desktop file opened is the file saved, cli:desk files probe, ui:a second open goes to the window up, cli:handoff probe, ui:open a studio model, ui:save as a studio model, ui:open an ldd model, ui:3d model export, lib:a session per tab, ui:reload a model saved elsewhere, cli:tabs browser flow, cli:two windows check, ui:new tab or window, cli:new window probe, cli:new tab browser flow, ui:library, cli:library probe, ui:put a model into this one, cli:into model probe, cli:into model review probes, ui:library search, cli:library search probe, cli:library browser flow, lib:model versions, ui:versions of a model, ui:compare with a save, lib:model diff, lib:browser keeps the models, ui:models may be cleared warning, cli:versions probe, cli:empty save probe, cli:autosave paths probe, cli:keep browser flow, lib:models kept with the account, lib:a plan's limit on models kept with the account, lib:versions of a model kept with the account never start again, api:/api/models, cli:cloud library browser flow, ui:rename or delete saved models, ui:account full offer, cli:desktop cloud probe, ui:name asked at the first save, ui:working model that could not open, cli:unrestored probe, cli:cad task test, cli:round trip probe, cli:fidelity probe, cli:flex skin probe, cli:flexible parts in a browser, cli:carried fetch probe, cli:carried parts at once, cli:worker first run, cli:table race, cli:carried parts in a browser, cli:LDraw files in storage, cli:own copies read as their parts, cli:a line placing a part at no size, cli:empty open probe, ui:open over unsaved work, cli:unsaved open probe, cli:library tab browser flow, cli:open time probe, cli:open list time probe, cli:picklist probe, cli:direct colour probe, cli:print3mf probe, cli:3mf strict reader, ui:each sub-model as its own file, cli:subexport probe, cli:wirekeep probe, cli:open faults probe, cli:askfirst probe, ui:missing and moved parts on open, cli:movedparts probe, cli:movedparts phone probe, cli:mvreview probe, cli:exactsave probe, cli:pasteexact probe, cli:mirrorsave probe, ui:kept by name at a pause, cli:keep by name probe, ui:a guest asked once to keep a build with an account, cli:keep ask probe -->

## Sub-features

- `save and reopen`: the app writes what is on the baseplate to `user://` and
  restores it on start-up — bricks, colours, orientations, sections and the
  camera. Written 2.5 s after a change settles, and as the app closes, so an
  edit made just before is kept (view's `quitting cleanly`, `quit_probe`).
  A model of 300 parts or more is written from a snapshot (savecopy3,
  2026-11-28): the main thread copies it a 4 ms slice a frame
  (`BrickWorld.snapshot_paced`, then only the parts journaled as changed
  while it copied), copies the store's own tables at that moment
  (`ModelStore._snapshot_store`), and a worker makes the whole text from
  that copy alone (`ModelStore._made_on_worker`) and, for the autosave,
  writes it beside the file; the main thread moves it over the file
  between frames (`ModelStore._land`), never met half written. An edit
  after the moment is the next autosave's: overtaken by one act, the file
  is held, not written (`_held`), and the autosave made once the act
  settles has it; the person going on building, it lands at their next
  edit half a second on (`KEPT_ON_MS`), and with edits never pausing one
  is begun once the oldest change not in the file is 8 s old
  (`AUTOSAVE_BEGIN_BY_MS`), so the newest stays under ~16 s old. None lands
  while a Save is made (`Written.saving`), the Save holding every change
  and the autosave after it saying its name; one begun before a write of
  the file or a Save As never lands after it (its `Written.ticket` taken as
  it begins, `autosave_bytes_probe`'s edit then Save). A file made, or held,
  lands only as the model and saved file it was made as
  (`ModelStore._still_made_as`): an open, New, Clear or a design begun moves
  the ticket and drops a held file at once (`_model_left`), a rename drops
  it, and autosave_file.json names the held file's own title. At start, once
  the autosave is read, what a killed making left beside it
  (`autosave.ldr.held`, `autosave.ldr.<usec>.part`) is removed, by those
  names only (`_sweep_leftovers`). **Check:** `tools/probe.sh
  savehold_probe` and `savereview9_probe -- --sr9-sets=grid45
  --sr9-mode=kill,switch`. Save, Save as, Export, a share,
  the challenge's text and the text an open over it keeps take the same
  path (`ModelStore._text_paced`, `says_writing`), each byte for byte what
  it writes in one go; a session's `save_model` is still one go.
  **Check:** `tools/probe.sh savecopy3_probe -- --sc3-sets=orthanc,10194-1,grid --sc3-judge`
  (each path's file, and no frame over 50 ms of the main thread's CPU;
  `--sc3-keep=DIR` keeps the files to compare with a checkout from before,
  bench/results/savecopy3-2026-11-28/hpair.sh), `autosave_bytes_probe`,
  `savereview7_probe` and `savereview8_probe` (the autosave as edits keep
  coming: `--sr8-mode=steady --sr8-long=50` names each frame over 50 ms with
  its CPU time). The Open list counts a model as the app does once it is open
  (`ModelStore.count_in`): each copy of a sub-model as its parts, a made part as
  one. It counted a sub-model's reference as a brick, "My House — 14 bricks" of
  a house the app called 13; `store_probe` checks both against what opens.
  Each saved model's row says when it was saved by this computer's clock, as
  File › Versions… does ("today at 07:48:46", "21 Oct at 07:48:46";
  `ModelVersions.when_saved`), in File › Open and Open recent alike: it said
  the time in UTC, 15:48:46 for a save at 07:48 in Alaska (walk180 D4).
  `open_list_time_probe` (in the suite) reads both menus' rows. A design that fails must leave the model it was asked to change alone.
  What the model stands on goes with it (`ModelFloor`, see [building](building.md)
  `floor`): `0 !BRICKWORKS FLOOR BASEPLATE 32 32 288`, `GRID` or `NONE` in the
  head of the model, in the autosave, saves, LDraw and Studio exports and the
  text a shared link carries, and is read back on open; a file without it gets
  the floor new models start on. `floor_probe` round-trips each.
  A model whose lowest part is below the ground opens stood up on it
  (`ModelStore.lift_for`) and a save takes the lift off again. Each
  sub-model is written in a frame that does not move with that lift
  (`Assemblies._first_frame`): one the file had, in the frame the file gave
  it, as its parts read from the file say (`Assemblies._read_frames`, from
  `LdrModel._read_locals`), and exactly the frame its placing line gives
  where its parts say that one (`Assemblies._read_said`: worked back from a
  turned part, the robot's right arm went `1 0 0.00000001 0 1.0000001` at
  each save, keepfix, stepkeep's robot); one the app made, at the file's origin. At the
  window's origin, a cable laid on a battery box set into the ground went
  `1 16 0 0 0` at its first save and `1 16 0 70 0` at every save after
  (wirekeep), and the castle's eleven sub-models, which its file places at
  `0 -8 0`, were written anew for one part put down: 4,431 lines (flatq).
  **Check:** `tools/probe.sh wirekeep_probe` (headless): a sub-model made
  there saved, opened, saved and again, byte for byte; one made while lifted;
  42042's LDCad cable in a model of the app's own. `-- --files=DIR` keeps
  every file it writes. And `wholekeep_probe`: every sub-model's lines as the
  file had them after each edit; the castle with a part put down changes its
  line and the floor's.
- `kept by name at a pause` (`src/ui/keep_by_name.gd`, made with the studio
  by Main; loop1, 2026-12-11): a person's own unnamed model with 8 parts or
  more, left still 12 s or the window left (focus out), is saved as Save saves it under "My build" ("My
  build 2"…, never over a saved model) with no question and no chime
  (`ModelBar.keep_by_name`), the status line saying "Kept as “My build” on
  this device" (`Main.say_kept`); each pause after a change keeps it again
  (`ModelBar.keep_again`) while it is that model under that name. Its first
  save brings the first save's one offer once a device (`Main._offer_share`, prefs `keep_offered` and `kept_share_offered`; the browser never asked to keep storage for it, pref `kept_only`): a guest's
  keep offer, an account's Share it). A phone has no bell: the same offer
  stands 12 s on its status line as one line ("Saved here. Tap to sign in
  and keep it everywhere", "Saved. Tap to share it with a link"), the
  control `phone_offer` while it stands, a tap its act and the bell's line
  gone with it (`PhoneShell.offer`, `Main._phone_offer`). Never for a command line's or a
  probe's run (`ModelStore.keeps` false) unless the probe sets
  `Main.keep_for_probe`, nor a check that asked for the quiet start
  (`?check=quiet`, `Main.quiet_check`), an example,
  a viewer, Build your first model, a live Build together, a sign-in screen,
  a question up or parts in hand (`Main.keep_wanted`). The page is told
  `brickworks:kept` (`ModelStore.KEPT_JS`, never `SAVED_JS`), counted
  `studio.kept_by_name` (web/tally.js, api/_loop.js changed). Words in
  de/fr/es. **Check:** `PROBE_SIZE=1280x800 tools/probe.sh keep_by_name_probe`
  and `PROBE_SIZE=390x844` (windowed): a stranger's eight parts kept as "My
  build" (bar, file, status, keep offer in the bell, nothing unsaved; at
  390 the status line's offer, whole in en/de/fr/es, tapped to the sign-in
  door and gone); two
  more kept again (file holds ten); signed in, a new model kept as "My build
  2" with Share it offered; keep_for_probe off keeps nothing; builds 2 and 3 kept as their own models (first file untouched), all three pictured in File › Open and Welcome back, the offer one bell line never over the model and gone for good once put away, the browser never asked to keep storage by five keeps while a person's own Save still asks (28 checks). In a browser,
  bench/results/loop1-2026-12-11/walk.mjs (ana/ben/cy) on a local export with
  the relay; keepacct.mjs there: a signed-in person's two kept builds reach the account as two models; persist_check.mjs: navigator.storage.persist() (Firefox's prompt) never called by a keep or the next start, called by a person's Ctrl+S.
- `a guest asked once to keep a build with an account` (`src/ui/keep_ask.gd`,
  made by Main with KeepByName; guestask, 2026-12-18): a guest's build the
  studio kept by a name, once it is real work (`KeepAsk.PARTS` 15 parts of
  their own or `KeepAsk.MINUTES` 10 minutes of the studio open), is asked
  once at a pause KeepByName keeps it, or keeps it again (`KeepByName.look`
  calls `KeepAsk.look`; never under a drag, a placement or a question:
  `Main.keep_wanted`). KeepByName keeps a model with no file of its own and
  8 parts whatever its name (a tool's result or a dropped model by its own
  name, `free_name` on a clash, but never a file's name: one called by its
  file's name that a saved model has is not kept, `ModelStore.named_by_file`;
  never one with somebody's credit), and the
  guided house in the file the guide's own Save wrote (pref `first_house`,
  `KeepByName.is_guide_file`), kept again at each pause from then on
  (keepA, uxaudit15 #2 and #3). Written elsewhere than its file under a name
  that is not its title line, a model's file says the name on a TITLE line, so
  it opens again so called (`tools/probe.sh keep_reopen_probe`, headless: a
  dropped corner_shop.ldr headed "0 Corner Shop", a tool's "fox" and a rename
  to "Robin's tower" each reopened fresh and saved once: one file, one name). The ask is a filled pill beside the model's
  name (`src/ui/keep_pill.gd`, the theme's AskPill: the chosen chip's face at
  a button's height): after the tabs on the app bar at a desk
  (`ModelBar.show_ask`; "Only in this browser · Keep it on every device:
  free", the gift alone, then "Keep it: free", the longest the row has room
  for with the tabs whole, counted at its least by the fold table; × for Not
  now; controls `keep_ask`, `keep_ask_not_now`), a row of the top bar under
  the name on a phone (`PhoneShell.ask`, the model's room under it:
  `top_height`; `phone_keep_ask`, `phone_keep_ask_not_now`). Its reason in
  its words, the account's gifts in the tooltip; the status line's own
  "Saved" never covers it (it was a link in the status line's last 15 px,
  uxaudit15 #1). Its sign-in returned true, the status line says "“X” is
  kept with your account: open it on any device at brickworks.diy/app"
  (`KeepAsk.KEPT`, uxaudit15 #6). A check's quiet start can put it up with
  nothing counted (`window.brickworksAskKeep`, `KeepAsk.show_for_check`: fit_check's
  pill rule). Never a dialog, nothing over the model; the bell's first-keep line stays. Not now
  ends it for that model; each model asked once on a device (pref
  `keep_asked`, by name); another model open or a sign-in takes it away.
  Its press is `Account.ask_for("keep")`, the sign-in by an emailed code,
  and the account's own sync then takes the device's models up. The page's
  counter is told `studio.keep_ask_shown`, `_pressed`, `_not_now` and
  `_signed_up` (a sign-up after the press: `Account.signed_up`), web/tally.js
  STUDIO_ACTS, read by bench/results/funnel-2026-12-18/q14_keep_ask.sql.
  Words in de/fr/es. **Check:** `PROBE_SIZE=1440x900 tools/probe.sh
  keep_ask_probe` and `PROBE_SIZE=390x844` (windowed): eight parts kept with
  nothing asked; seven more one by one, nothing while placing, the ask at
  the pause, a filled pill in the top bar at least 28 px tall, its reason in
  its words, whole, in en/de/fr/es, nothing over the model, the bell
  unchanged, a "Saved" on the status line not covering it 3 s on; Not now
  and two more parts kept again ask nothing; a second build its own ask,
  pressed to the keep door; a third build's ask gone at a sign-in; a
  fourth's pressed and signed in through: the line names the model kept with
  the account, a sign-up after it told; signed in nothing; the guide's house
  saved by its Save, 15 parts more kept again and asked with every part in
  its file; a tool's result "fox" kept by its name and asked at its first
  pause. `PROBE_SIZE=1920x1080 tools/probe.sh keep_pill_probe`: the pill on
  the app bar at 1920, 1440, 1280 and 1024, one tab and two, en/de/fr/es,
  dark and light, with appbar_probe's checks (one line, whole, none over
  another). `tools/web/fit_check.mjs` puts it up at every size (filled, 28 px
  or more, in the top bar, over none of the model), and open_file_flow
  `--result` finds `keep_ask` within 60 s of Brickify's fox on a site with
  accounts. As a person: `node tools/web/keep_ask_flow.mjs --url=<relay or
  preview>/app --out=DIR --sizes=1440,390` (preview_checks `[keep_ask]`; a
  read-only relay is enough, no account is made): a guest's blank start, 16
  parts with pauses, the ask a pill of 28 px or more in the top bar above the
  model, still offered 3 s and 6 s on, pressed to the keep door, put away by
  the door's Not now for good.
  In a browser: bench/results/guestask-2026-12-18/ask_flow.mjs on a local
  export with a --live-db relay (a throwaway resend.dev account signed up
  from the press, the build reopened from the account part for part).
- `working model that could not open` (`ModelStore.restore`,
  `src/ui/restore_notice.gd`): at start-up a working model none of whose parts
  can be had (not in this build's catalogue, or not LDraw) is kept as it was,
  among the saved models as "<its name> - could not open", or nowhere new when
  it is saved as it is already; the window says so above the model, with where
  it is, until "Got it". The sample car then opens. Before 2026-10-14 the car's
  autosave went over it a few seconds later and nothing was said. A model
  whose parts are on their way (on the web, not fetched yet) counts as
  restored, so the car is not opened over it. `unrestored_probe` plays the
  start-up as Main does and fails on 480b81a (8 failures).
- `ldr read and write`: real LDraw `.ldr`. Written files open in other LDraw
  tools, and files from them open here. A file's own build steps (`0 STEP`,
  `0 ROTSTEP`, a sub-model's steps of its own and the step each copy of it is
  put on in) are kept through open, edit and save, `.io` and `.lxf` alike,
  since all open through `open_text`: see "the author's steps" in
  [view](view.md). They were read and dropped, and saving wrote Brickworks's
  own order over them.
- `sub-file names` (`LdrModel._key`, `file_name_of`, `reference_of`,
  `section_key`; openfaults, 2026-11-11): a file's sub-files are read as
  LDView reads them (LDLModel::readComment, LDLModelLine). A FILE section's
  name is its line's text after "0 FILE", a reference's its text after the
  fourteenth field, each with C's space trimmed (space, tab, line ends,
  vertical tab, form feed) and nothing else, two spaces in a row kept; the two
  are one name in any case with "\" as "/". A reference with a FILE of its
  name is that sub-model, whatever library part its number is, but for a
  block that says it is a library file (its `!LDRAW_ORG` a part, shortcut or
  primitive: `declares_library_file`) under a number the library has, which
  is that part (`LdrModel.sub_model_of`, `api/_parts.js subModelOf`; ofcheck
  F1: 10251-1's shortcut 60797c02, the door, was a sub-model of its two
  pieces and left the parts list, the shop lists and the price, 2,391 of
  2,392). A shortcut under a name the library has not ("10265 -
  42716c01.dat", 171 blocks in 73 OMR files) stays a sub-model, as LDView
  reads it. A reference with no FILE of its name is a part, by its number
  (`LdrModel.stem`: no folder, no extension). Of two blocks of one name the
  first is the one, as LDView's "already loaded" says; a later one is read
  as nothing (`twin_key`) and kept as the file has it, as a block nothing
  places (someone else's file; the app's own is written from the model).
  The model's own block is in no table (`LdrModel.MAIN_KEY`, `main_key`), so
  a later block of the main file's name is the one its references mean
  (ofcheck F4: the app drew 1 part of 3 and share refused the model as
  placing itself). Lines are split on any of LDraw's space, tabs too (F3:
  `models.js partsIn` counted 2 of a tabbed file's 4). Every reader takes
  this rule: the open, the Open list's count (`ModelStore.count_in`),
  SourceFile's sections and patch, the booklet's, Studio's and LDCad's
  readers, a made part's, SubmodelFile, the server's (`api/_subfiles.js` for
  `api/_parts.js`, `_versions.js`, `share.js`, `models.js`) and the Python
  tools' (`tools/ldraw/subfiles.py` for `tools/omr.py`, which never
  followed a "s\..." sub-file: 7 of 1,576 OMR files counted otherwise than
  LDView, 42125-1 6,169 of 6,721). `count_in` and `partsIn` read the text
  alone, with no library, so they count a library's shortcut block as its
  pieces (10251-1: 2,393). Reduced to a bare stem, as it was until then,
  "Castle.ldr" placed by "castle.mpd" was the model itself, "Gate .ldr" was
  "Gate.ldr", "parts\twin.ldr" "twin.ldr", a FILE named in control
  characters none (se3check), and two blocks of a name read the last
  (sf2check). Written whole, sections go in the order the model writes
  their first reference (`LdrModel._in_written_order`), never the last
  open's lowest brick id (ofcheck F2: a step edit's save wrote zeta, alpha
  and the next save alpha, zeta). Each section keeps the name it was read with
  (`BrickWorld.section_files`, `LdrModel._file_names`), the model's own too;
  a new one is named after its title, an extension never doubled
  (`new_file_name`), never a name a read one, a kept block or a library part
  has ("_" before the extension, `_another`): "0 FILE hssub.ldr" titled
  "hssub.ldr", as MLCad writes one, went out as "hssub.ldr.ldr", and the next
  open drew its copies as a part nobody has (hscheck). A copy written as a
  definition of its own ("wing 2") is written after the one it came from,
  saying it is copy 1, so a save of it opened again is the same file
  (copyfaults2 cfc_wing2); a renamed copy is never written into a deleted
  one's kept block (`SourceFile._copies_are_the_files`, co_del_rename_tail).
  Written whole, a copy placed in another colour is a copy
  (`Assemblies.file_frames`, `_copy_fit`): each copy's reference says its
  colour ("1 4", "1 1") and the definition's parts of the first copy's colour
  go out in 16 (`LdrModel.write_tree`, each instance's "colour"); before,
  the blue tower went out as "Tower 2" after every whole write. A copy is its
  copies inside too, each where the other's is, written as the same
  definition and in the colour its reference then gives it: a car whose wing
  was taken out by a change no copy followed is a sub-model of its own, and
  the other car's wing, light and view are kept (lp2check N2). A copy that
  lies on one written as a definition of its own is a copy of that one. A
  mirrored copy of a sub-model with a hand (41770, a number the library moved
  to 41770a) opens in its other hand (`Assemblies.unmirror` resolves first)
  and is written by a mirror again; a copy made only of parts the catalogue
  lacks keeps its step (`AuthorSteps.numbers_for_file`, hscheck E5_own).
  Each definition goes out from the copy its others were laid on (its entry
  "master"), whose colours say which parts are 16; copies are laid on each
  other by the steps the save writes, so a copy built in its parent's steps
  is never placed in a colour of its own; a part the catalogue lacks in the
  first's placing colour must show the other's there, or the copy is a
  sub-model of its own; and a copy is placed by a mirror only where each
  part comes back within 0.02 LDU (`MIRROR_NEAR`; cf3check O2, H1, H3,
  8143-1, 10256-1).
  **Check:** `copyfaults_probe` colour_copies, apart_inside, mirror_copy,
  held_copy_step, paint_copy, fixed_colours (and rename, duplicate, swap:
  the sub-models opened again are the ones saved).
  Written whole, a part keeps the colour word its file gave it: the open
  reads a part of 16 in the colour it shows, so the writer is told which
  lines said 16 and what each line placing a sub-model said
  (kept_lines' "codes", read by `LdrModel.parse`). A copy whose copies
  are all placed in one colour is placed by its file's word again, and a
  part of 16 that still shows the colour 16 gives it there, in every copy
  of its sub-model, is written in 16 (`write_tree`'s "reads" and
  "handed", `LdrModel.colour_written`); one painted, or new, in the
  colour it shows. A copy inside another copy of its section reads its
  16 through its twin's line there, the only one written (file_frames'
  "copies"): worked out from its own line, a red wing dragged into the
  blue one of two cars came back blue (colour16review F1); with no twin
  found, its definition's parts go out in their own colours. A copy the
  file has no line for is placed in the colour its twin's parts of 16
  show (write_tree's "shown"), not the colour the twin's own line gives
  where it now stands (a black wing's copy went out blue: review2 LOW 1);
  a write whose passes never settled puts no part in 16 by the file's word. Before (colour16, 12-25), expert_order.mpd's a wheels
  "1 16 ... 4600.dat" came back "1 0" at any whole write and the cab's
  "1 4 ... z chassis.ldr" as "1 16"; a top-level 16 as 0, a sub-model
  placed in the file's own !COLOUR 501 as 16 with its parts in 501. A
  part the app cannot show in the model's own section is carried in 16
  so too (`SourceFile._carried`). 24 and direct colours were never
  resolved, so never changed.
  **Check:** `tools/probe.sh colour16_probe` (headless, ~3 min): unique,
  whole, nest_unique, paint, duplicate, drag, dupinto, drag16, and kept: the autosave on (a
  probe's store keeps nothing, so the case turns it on, in the run's own
  data folder), each file opened from disk and written whole, then the
  autosave, every model file the data folder was given, Export, the
  autosave reopened by `ModelStore.restore` and exported, and Save held to
  the file, 16 and 24 in sub-models included; `COLOUR16_FILES=` more files
  written whole, `COLOUR16_OUT=DIR` keeps each text for `tripdiff.py`.
  Every copy keeps its number through a save and an open, nested ones too: a
  section is written once, from one copy, so its COPY lines number that
  copy's copies; each other copy's own COPY line says the numbers of the
  copies inside it, by their paths as the section numbers them
  (`0 !BRICKWORKS COPY 2 Wing#2=3`, `LdrModel.copies_said`/`copies_saying`,
  `Assemblies._copy_fit`'s "copies", `LdrModel._asked`), and the site reads
  them the same way (`api/_parts.js` flattenUnits). Before, the second car's
  `Car#2/Wing#3` opened as `Wing#2` and the first car's as `Wing#5`, and
  every save numbered them anew (cf3check O1). Live and older builds read the
  copy's own number alone. Each number on a COPY line, its own and those it
  says, is read by one rule in the app and on the site: 1 to 9 digits and
  nothing else, else none (`LdrModel.copy_number`, `api/_parts.js`
  copyNumber; "+3", twenty nines and "Wing#2=3" in the own number's place
  were read apart, coreview F2). A model of the app's own nobody gave steps
  saves the same file every time: a part pressed up under another with a
  second under it is asked largest first, then by place, not in file order
  (`Instructions._pressed_up`): a 1 x 1 in a 2 x 4's room under one 2 x 2
  swapped steps with it at every save (cf3check S2). Smallest first hid parts
  in 2 stabletext2brick models (coreview F1); largest first hides no more than
  the file's order in any of the 60, and of 54 other models 2 more in the
  corner shop and 3 fewer in Orthanc (copyfix). Saved first from a file this
  build did not write, a model is worked out again once from the order the
  save wrote (house, castle; pre261's too), and the same from then on.
  **Check:** `tools/probe.sh copyorder_probe` (headless, ~6 min): s2, its
  lines flipped, both red and one tower; o1; three deep and a truck the app
  duplicated; mirrored; CRLF and tabs; a file of an older build; the COPY
  line's numbers said every way (numbers); undo and redo; the house, the
  castle, 7128-1 and 21008-1, each saved three times in a row to the byte,
  every copy by its name in the app and on the site
  (`tools/web/copy_names_check.mjs`).
  An unedited save writes the file as it was read or last written, by one
  fast path in front of the save (kbkeep3, `ModelStore._kept_now`): the open
  and every save keep the text and stamp the moment (the world's generation,
  its revision less what the open's own floor and landings moved, the count
  of changes made past the history `BrickWorld.outside`, the history's
  newest step by identity, and `ModelStore._said_now`: what the file says
  past its parts and steps, copied and compared by value, as a view turned,
  the cut, hidden colours or link cleared are no step and move no revision;
  mlattack's dups and features cases; and the model's parts with those on
  their way, `ModelStore._parts_with_awaited`, which a landing leaves as it
  was: one more or fewer on its way wrote the kept text without it, and
  Versions then asked a question nobody answered, so `empty_open_probe`
  hung in rel-m318's train, eohang). A save at the same moment, under the
  same name, to its own file in the same folder writes that text; anything
  else is the save as it was. `outside` moves wherever the model is marked changed
  (`ModelStore.touch`), a Together peer's `_put`, a session's call that may
  change the model (CommandSocket, Assistant), a floor put, adopted or
  released, and a restore. Save as another name always works the model out.
  **Check:** kbkeep3's kbk3u/kbx3/kbe3 probes
  (bench/results/kbkeep3-2026-11-20/tools): 185 files (the 173 and 12 that
  rel-m314/m315 saved; 2 empty New files have nothing to save) saved twice
  unedited, byte for byte, every save by the fast path; 21 acts on 6 bases,
  each save pre261's bytes or the file as opened (placing pre261's parts
  within 0.02); 42 planner models edited three ways, pre261's bytes; and
  `tools/probe.sh mlattack_probe` green (a view turned, the cut, hidden
  colours or link cleared, each saved and read back).
  **Check:** `tools/probe.sh openfaults_probe` (headless, ~4 min): 24 cases,
  each as someone else's file and as the app's own: LDView's rule, read in the
  probe apart from LdrModel (with the app's one rule for a library's shortcut
  block), draws the parts the app has (number, colour, place; a mirrored part
  by its place), the Open list's count is what LDView draws from the text
  alone, the file saved unedited is itself, every way it is written (Save,
  the autosave, export, share, the copy kept for Undo, Save As, MCP
  save_model) reads so again, keeps the names and lines each case names,
  opens again to the same parts, colours, places, copies and steps, and saves
  again to the byte. `OPENFAULTS_OUT=DIR` keeps the texts; sf2check's
  `readers.py DIR CASE...` reads them as LDView does. Fails on pre261
  39d6311ca in 13 of its first 17 cases (121 checks), and on ead8b1d06 in
  7 of 24 (33 checks: shortcut, order, mainname, and names2's Open list
  count, 31 of 32). The
  server's and the Python tools' readers: `python3 tools/minitest.py
  tests/test_subfile_readers.py` (4 tests, 2 s; all 4 fail on ead8b1d06).
- `someone else's file kept` (`src/parts/source_file.gd`, `SourceFile`;
  `ModelStore._source_text`, 2026-10-16): a file whose `0 Author:` is not
  Brickworks (the LDraw model repository, Studio, LDCad, LeoCAD, an `.io`)
  is kept when it opens, and every save of it (Save, the autosave, Export,
  `.io`, a share link, `save_model` over MCP: all `ModelStore._text_into`) is
  that file again with only what changed. Each part on the baseplate is paired
  with the line it was read from by what it is (number, colour, place in the
  file's coordinates, sub-model copy), never by id, so undo, a move by picking
  up and an edit over MCP pair alike. A part as it was keeps its line byte for
  byte; moved, turned, recoloured or swapped, its line is rewritten in place,
  in its sub-model's frame, under the number the file used when it is the same
  part (`30028` stays `30028`, placed where its stub puts `30028b`); taken
  away, its line goes; added, a line at the end of its step in its sub-model.
  Lines the app does not read (author, `!LICENSE`, `!HISTORY`, `BFC`, LDCad's
  `!LDCAD` blocks, comments, the parts a file carries) are never touched. The
  lift that stands a model on the ground is the view's: taken off again on
  every save, so the file keeps its coordinates (whole-model saves too).
  What cannot be one line is written whole (`write` returns null): a copy of
  a sub-model changed apart from its other copies, an assembly made or
  renamed, steps given to a model that had none, a copy put in another step.
  Then the author's header lines are kept in place of `0 Author: Brickworks`
  (`SourceFile.header`, and `0 !BRICKWORKS WORKED_STEPS` when the steps are
  the app's), and what the app could not show is carried in
  (`SourceFile.carried_into`). Saved under another name, the name goes in a
  `0 !BRICKWORKS TITLE` line, the author's first line untouched. The app's own
  lines (floor, share, set) are the only lines added. A file Brickworks wrote
  (`0 Author: Brickworks`) is written whole, as before.
  Since keeptext5 (2026-11-08) a save is exactly one of two things, never
  refused: (A) a patch of the file (`SourceFile.patch`), the file as opened
  with four line operations, each bound to an edited part, every other line
  byte for byte in its order: a part's own line rewritten (colour, place,
  part, its own number kept, and what it names after its 15th field as the
  file wrote it, a sub-model named with two spaces in a row or a tab in it
  too, `LdrModel.reference_of`; a flexible part's colour on the line
  placing its path's sub-model, as LDCad paints a path), a part's line taken
  out with the lines bound to it (`_binds_next`) and a pair it leaves empty
  (only the pairs other programs write, `SourceFile.PAIRS`: LSynth, LPub,
  TEXMAP, MLCad's SKIP and BUFEXCHG, LeoCAD; a comment "0 Engine START" is a
  comment), a new part's line at the end of its step outside every pair, and a
  part's line moved to the end of another step where the pairs round it are
  the same at both places; or (B) what live writes (`SourceFile.write`, else
  the model whole). Each part knows its line (`LdrModel.Placement.origin`,
  `BrickWorld.Brick.origin`, `BrickWorld.unit_chains`). The patch goes over
  the file only when its gate passes it (`SourceFile.gate`): the text
  written, the app's own lines aside, diffed line by line against the file
  as opened (`_as_written`, `_aligned`), each line kept byte for byte in
  order, each changed, moved, added or left out one of the four for a part
  actually edited, every part line in the pairs it was in, and the text read
  back as an open reads it to the model, part by part by its line and each
  in the copy of its path. A line rewritten or added is held to the file as
  written, not as an open reads it (`_rewritten_as_written`,
  `_new_as_written`): its colour code the file's or the painted colour's own
  (a top-level 16 reads as 0), its name the file's byte for byte or a swapped
  part's "part.dat", its place's and turn's numbers the file's unless they say
  another place or turn, its line end the file's. A delete that would leave
  no part at all (`_left_unplaced`), or that takes off a copy of a sub-model
  with a later copy left, which an open numbers one less (`_renumbered`:
  Wing#2 opens as Wing#1, and a motion's JOINT ASSEMBLY or a copy's step
  names it by its path), is (B). A sub-model no line places any more keeps
  its block, placed by nothing, as the author made it and as Studio and
  LDCad keep one, however the save is written: the patch takes out only the
  lines placing it, live's write the same (`SourceFile._unplace_emptied`),
  and the model written whole carries each section of the file nothing in
  the model is read through, as the file had it, after its own
  (`SourceFile.unplaced_into`, by the parts' origins: a sub-model the file
  never placed too, and each section a kept block places, the model's own
  ones too, since the whole write names and frames those anew). An
  LDCad path the model still places counts as read through, by the section
  each copy was read from (`SourceFile.flexible`, `BrickWorld.section_files`,
  in `ModelStore`'s whole write): a hose a grab bent has every piece laid
  anew, none with an origin, and its section was carried again, old path
  and all, the live one renamed `pneumatic_hose_lq_12.ldr` beside it
  (grab_probe 42080-1's "4 caps", smalls1). A sub-model emptied by hand and
  filled again still has its block kept beside it (fidelity_probe). It went to
  live's write, which took the block out, and the last copy taken off lost
  the sub-model (kt5check F5). A block placed by nothing titled as one the
  model places renames none of its copies at the next open: only placed
  sub-models share a title (`LdrModel._assembly_names`; 5540's flexhose,
  carried for the sub04b taken off, opened its copies under other names).
  A model so emptied, its parts all in blocks nothing places, opens as an
  empty model, still theirs (`ModelStore._why_not_a_model` counts the
  model's own section's lines): it was refused as "there are no parts in
  that file". The model is the file's first FILE section, empty or not, as
  parse reads it (`ModelStore.count_in`, and `_has_parts` by
  `LdrModel.main_span`), so the autosave of a model so emptied restores left
  empty, its file kept for the next save (`ModelStore._restored`), not
  "could not be opened: ." with the sample opened over it, and an empty
  model with a kept block is refused over a saved model with parts as any
  empty one is (sfreview F2). A model of no sub-model written whole is bare
  text: what carries sections after it puts it in a FILE of its own first
  (`SourceFile._as_sections`), or the kept block was the first FILE and
  opened as the model (F1). The names of the sections a whole write carries
  as the file has them are reserved before the model is written
  (`SourceFile.kept_keys`, `LdrModel._main_file`): a placed sub-model titled
  as one placed by nothing took its file name, and that one was skipped as
  written already, its parts lost (F5). The tables a
  patch reads are filled as the source is made (`SourceFile.make`), so the
  autosave's worker and a save on the main thread never fill them at once
  (read on first use, that corrupted the heap). Any
  failure writes (B), says why once on the console ("written as live writes
  it, not a patch: ..."; `ModelStore.last_whole`). (B) keeps each line it
  writes from a line of the file (a part's origin, a copy's placing line,
  an unshown part carried) as the file spells it, where that line read back
  as the open reads it is the part or copy as now: tabs, `1.00000`, `1e-3`,
  a retired number, a direct colour, a name's capitals (`SourceFile.kept_said`,
  passed to `LdrModel.write_tree`/`write_ldr` as `keep`). It is asked as
  each line is written, so nothing is paired by place or step afterwards;
  a line that reads back otherwise is written as before and said in
  `last_whole` and `SourceFile.kept_why` (wholetext2; wholetext's pairing
  failed two reviews). `ModelStore.keep_file_lines` off writes (B) as
  pre261 did, for a probe to hold the two side by side
  (`wholetext2_probe`). Where (B) leaves out
  lines of the file the bar says so once, as the edit is made
  (`ModelStore.lines_left_out`, `left_out_words`: how many of which kind).
  In a patch the app's own lines end as the file's lines do and go above a
  line saying what the next part is (`SourceFile.app_lines_placed`); one
  the file already has keeps its text, even with its JSON fields in another
  order (a hand-written VIEW), and stays where the file has it within the
  step (the stretch between two STEP, ROTSTEP, FILE or NOFILE lines) its
  writer puts it in (`SourceFile._in_file_places`): since pre261 a VIEW is
  written under the main model's title, under its 0 FILE before, and a
  step's look at the step's end, so an older build's file or a look put at
  a step's top by hand moved on a save with nothing changed (`app_lines`).
  A light line read stays where it is, changed in place, a new one after the
  light before it (`SceneLights.written_with`), in a patch as in (B), and a
  sub-model's light lines are kept with its section's lines. The share,
  set bin and trace lines `ModelStore._write` adds pass through the same.
  Every `0 !BRICKWORKS` line is found and written by one layer since
  metalines (2026-11-11; `src/parts/meta_index.gd`, `MetaIndex`): the
  text read once (each such line by section and word, any case of FILE,
  any spaces and tabs, the file's line end, each section's title and head),
  each feature reading only its own lines of the model's own section
  (`*.read_from`) and marking those it took; every writer gives its lines
  as a family (`ModelStore._meta_families`) and `MetaIndex.write` keeps the
  file's line, byte for byte, where one says the same (its words one space
  apart, its JSON as what it says), changes one in place, puts a new one
  after the one before it, and writes back where it was each line no
  reader could read (`MetaIndex.lines_for`: a later build's VIEW, a refused
  MOTION_KEY between its neighbours), every line ended as the file's are.
  One head rule for every writer (`LdrModel.title_end`, `into_main` and
  `MetaIndex` alike): a new line goes after the model's first line, whatever
  it is, so a title-less main saves twice the same; a file's byte-order mark
  is kept from the open (`LdrModel.text_of`, the engine's reading drops it),
  read past (`ModelStore._open_into`) and written back (`_write`). A name
  the file says on its title line is its own, so a reopened whole write
  gains no `TITLE` line (`SourceFile.said_title`). The index keeps the lines
  as columns and makes a `MetaIndex.Line` only for a word a reader or writer
  asks for: lights' 200,000 unreadable lines save within 1.5 times the same
  file of comments (`lights_probe --review`). A step's look lines stay where the file has them in their step
  (`BookletLooks._place_lines`); a file's own empty step with a look of its
  own is kept through a step edit (`AuthorSteps._tidy`; one an earlier edit
  emptied lost its look and is numbered out); a page picture given the model's default
  name while a sub-model's page has one of it takes a free name
  (`BookletSheet.free_name`). `metalines_probe` (headless, 14 cases, each
  but castle and bom red on its base 7bce03d88; `METALINES_CASES=a,b`, `METALINES_OUT=DIR`
  keeps every save) opens each fixture of `src/dev/fixtures/metalines/`
  over MCP, edits it by the feature owning the line, saves by the bar, over
  MCP and by Save As, opens and saves again: a later build's view kept and
  said, 30 CRLF saves with no line ending LF alone, a sub-model's picture
  and lines its own, an empty step kept, a step named once, an open undone
  with its unread light, no TITLE or FLOOR GRID added to an unedited save,
  tabs read, a byte-order mark kept through 4 edits, the castle's whole
  write timed (`METALINES_CASTLE_MS_PER_MB`).
  Each app line the open saw is in one of three states, marked by the
  reader that read it on its `MetaIndex.Line` by place, never told again
  from text (mlfix, 2026-11-12): taken (what the feature holds; the
  feature's lines now go in their places), beaten (a reader could read it,
  and an earlier line of the same view, pin, floor or picture won: kept
  only while the feature says what the open read, so an unedited save is
  the file and an edit drops it rather than let the next open read it), and
  unread (no reader could: a later build's word, a ZOOM that is no number,
  a refused motion key; kept always, where it was, through every edit and
  in their step for a step's look lines, `BookletLooks` "unread"). Lights
  are read from the index as every family is (`SceneLights.read_from`),
  so the open and the save cannot place a line apart; a family that is
  not JSON (FLOOR, TITLE, FROM_SET, SHARE, BIN, ...) is compared by its
  reader's value, so `0 !brickworks floor` stays as the file has it.
  `mi_fuzz` (headless, `--n=4000 --seed=S`, twins, tabs, any case, CRLF,
  both writers, motions' own unread list against an exact oracle) and
  `mlattack_probe` (headless; cases dupsame, dups, unread, features,
  badlooks, files over `src/dev/fixtures/mlattack/`, 66 files of other
  programs and by hand, each saved unedited byte for byte) are mlcheck's
  attack kept.
  A part of a mirrored copy agrees with its line only as it was opened (an
  edit to one is (B)), but for its colour: one painted in every copy alike,
  the mirrored ones too, is its line's colour token and nothing else of it
  (`SourceFile._only_colour`, rareswap 2026-11-17; `rareswap_probe` kept and
  mirror_part); a step edit lays its section out again
  (`SourceFile._relaid`, stepops 2026-11-15): the most lines kept where they
  are, a step put in or split one "0 STEP" put in, a step taken out or two
  merged one STEP line taken out (the earliest of a gap's, so a ROTSTEP stays
  beside the step it starts), a part moved its own line (the one the person
  moved, not its step-mates: a part left with most of its step costs three
  times as much to move), every other line byte for byte. A STEP line the
  looks rewrite (a ROTSTEP carried to the step it now starts, a head ROTSTEP
  written back above a section's first part) is matched to the line it was
  (`_as_written`, RESTEP), and LPub's MULTI_STEP groups may take a moved
  part. A page of notes alone that a step edit closes up (`AuthorSteps._tidy`)
  loses its first STEP line, its note left at the end of the step before
  (`kt3r` emptystep, emptystep2). Up to stepops a step put in moved every
  later line, and one taken out was (B). A part the app cannot show, or one on its way, moves
  with its step (`SourceFile.held_steps`). `keep_text`'s stepops pass
  (`KEEP_TEXT_ONLY=stepops`) checks 30 files x insert, remove, split, merge
  and move (diff against the file before, the rest byte for byte, undo and
  redo exact, reopened alike) and the attacks: a sub-model placed mirrored,
  a step edit heard in a Build together room, a step emptied first;
  `KEEP_TEXT_SAVED=DIR` keeps each save, `KEEP_TEXT_OPEN=DIR` opens another
  build's back.
  A part put down outside the author's steps (step -1) is shown on a page of
  its own after its section's last step, where the file writes it, so it
  keeps its page through a reopen (`Instructions._loose_entries`; in a
  sub-model built on the side, its callout's last step,
  `_authored_callout`). Whether a sub-model is built on the side is judged
  with such parts in it (`_found_among`), as it is once they are read back
  in its last step: one put above 5540-1's sub05 holds it together no more,
  and it is built where it stands. Up to smalls6 (2026-11-18) every such page came
  after the model's last: one put on a sub-model's end moved a page on
  reopening, and on a sub-model placed twice it was one page shown and two
  reopened (mergekeep's finding). `subend_probe` (headless; `SUBEND_ONLY=`
  a case, `SUBEND_ALL=1` 8063-1 too) puts one on each sub-model's end,
  above it and on its part, once and twice placed, after PAGE NEW and PAGE
  ALONE, in an LPub3D group, built on the side, 358-1 and 5540-1, and on the
  main model, patched and whole: the pages the same reopened, the save
  saving to itself, undone to the byte. It is written in a step of its own
  after its section's last, in a patch as in
  the whole write (`ModelStore._loose_steps`, AuthorSteps.numbers_for_file),
  and where a turn held to the end, unturned: "0 ROTSTEP END" ends the step
  before it, as the booklet shows it (`_looks_with_loose`). Up to smalls5
  (2026-11-18) a patch wrote it at the end of the last step: after a last
  step with no STEP line it joined that step (358-1 opened as 29 pages, not
  30) and after a turned one it opened turned (streview addturn). Where the
  author already ends the turn after the last step with parts (5540-1: an
  empty step, then "0 ROTSTEP END" before the back cover's LPub pages), the
  part goes in the step that line starts, just after it, with a plain
  "0 STEP" after the part when that step has lines of its own, and no line of
  the author's is written again (`ModelStore._past_turn_ends`,
  `SourceFile._head_after_turn_end`; s5fix). Up to s5fix the "0 STEP" before
  it was written "0 ROTSTEP END" (s5review F2). Written whole, the loose
  part's step is the one the whole write gave it (`_text_into`'s step_of,
  passed to `_loose_steps`), the worked-out steps' numbers counted: numbered
  without them, a sub-model turned to its end and placed twice had its turn
  end looked for at a step it was never written in, and wrote "0 STEP"
  (s5review F6, mergekeep; bench s5sub_probe `S5SUB_ONLY=subtwice`). `s5steps_probe` (headless;
  `S5_ALL=1` the big files, `S5_EVERY=1` every step of a grouped file) edits
  each model's end on real files and checks the rest of the file byte for
  byte when a part is put on top. A row base fails too (its `KNOWN`) is
  said `known` with why, never FAIL: a release fails a probe on any FAIL
  line whatever its exit, and held rel-m312 on them (m312fix). A
  MULTI_STEP BEGIN or END a step taken out or merged leaves inside the
  step made of two moves to just after that step's end
  (`SourceFile._regroup`; `_grouped_at_steps` for a section written whole),
  so the step is in the group or out of it whole, as LPub3D draws a group: an
  END takes it in, a BEGIN starts after it. Only between that step's parts:
  a page of notes alone taken in by the step after it (5540-1's cover) leaves
  the BEGIN at that step's start (`_parts_before`; keep_text stepops). A `BUFEXCHG STORE` stays where
  it was, inside the step: LPub3D stores the parts above it, so moved to the
  step's end it would store the next step's too. A `BUFEXCHG RETRIEVE` is
  not: two steps it starts the later of are never made one, by a merge or a
  step taken out (`Shell._held_apart` → `ModelStore.retrieve_between` →
  `SourceFile.retrieve_between`, the file's lines between the two steps'
  parts): refused with why, nothing to undo, as LPub3D would show the stored
  model where it stands and the earlier step's parts never (mergekeep).
  Nor by parts moved: Previous, Next and To step (Shift-[, Shift-], a drop
  on the timeline, edit_steps prev/next/to) that put every part of the step
  a RETRIEVE starts and of the step before it into one step
  (`ModelStore.retrieve_joined` → `SourceFile.retrieve_joined`, after the
  edit and before it is kept) are refused in the merge's or the step taken
  out's words. Parts moved across while either step keeps one, one part or
  most of a step, are done: the RETRIEVE stays with the parts of its step
  that stay (`SourceFile._retrieve_steps`, read alike by the check, the
  whole write `_restep` and the patch `_relaid`; up to smfix the step most
  of its parts went to took it, and 2 of 3 moved back were refused as the
  whole step, stmreview), a part moved into its step written below it, one
  moved out above it in the step before (a patch that would drop the STEP
  line above it keeps that one instead, `_retrieve_kept_heading`, or goes
  to live's write) (mkreview M1). `endsteps_probe` (headless;
  `ENDSTEPS_CASES=loose,groups,moves`) checks all, the RETRIEVE at its step's head
  in every save, 2 of 3 and 1 of 2 moved across, the refusals by keys, drop
  and MCP, patched and written whole;
  `streview_probe` (bench/results/streview-2026-11-15, `SR_CASES=addturn,metas`)
  the reviewer's cases.
  Written whole, a copy is placed on its definition's first copy by the fit
  that lays each part turned as it is (`Assemblies.exact_match`, its
  "bases"), mirrored where only a mirror does: a mirrored copy of parts that
  look the same turned a half (a plate and a tile) also lies on the first
  turned a half, filling the same cells, and was written so, by a matrix
  that turns, and opened again with each part turned a half (kt5check F2).
  Copies follow an edit by the same fit (`best_match`), so a wedge put in the
  first copy goes into the mirrored one in its other hand. A copy's
  `0 !BRICKWORKS COPY n` line is bound to the reference after it
  (`_binds_next`) and goes, or moves, with it (F3). A file that ended with no
  line break ends so again, in a patch and in (B)
  (`SourceFile._ended_as_begun`): its last line rewritten was given the
  file's line end, a CRLF file ending in a bare CR (F4). `fidelity_probe`
  checks the three.
  keeptext4 wrote every edit into the file and refused what its gate did not
  pass, which trapped the work and lost it on the next open
  (bench/results/kt4review-2026-11-07). Probes: `paint_string` (a person
  paints 42079-1's rope, saves, opens another file, comes back to it
  yellow), `truewarn` (the bar's "won't be kept", ModelStore.lines_left_out,
  said only of a write titled as the model is, as Save's and the autosave's
  are: the tab's dot writes the model titled Untitled as a part goes down,
  before its copy follows, and said "1 comment" of a Save that kept all 62
  lines, uxplan15 F3. Run with the autosave on (`store.keeps`, which a
  script's run turns off): it speaks first, 2.5 s after an edit, with no
  steps worked out. Its count (SourceFile.left_out_of) is the file's lines,
  parts aside, STEP lines among them where the steps are the author's
  (SourceFile.authored), each looked for in its own sub-model and then, for
  a sub-model written under another name, among the lines left over: a
  file whose steps Brickworks worked out was said to lose "2 STEP lines",
  and a renamed sub-model's count was one short (looseask review F1, F4).
  `shots/truewarn/*.mpd` beside their fixtures through
  bench/results/uxplan15-2026-12-25/tripdiff.py),
  `keep_text`, `keep_text_castle` (keep_text's two castles with no steps,
  run apart so each fits the nightly's 1,200 s) and `kt3r` (each save a
  patch keeping every line the edit did not touch, or live's write), `mirrorsave` (a sub-model's
  own lines stay the file's whatever copy comes first: each copy's frame is
  read from where each part's line puts it (ModelStore._as_placed's
  read_as), not where its reflection stands, a section written from a
  copy writes each part as its line had it in either hand while the line
  holds (Assemblies.as_lined, Assemblies.line_of: a part swapped by Find and
  Replace says nothing of its copy's frame), and the Mirror tool carries the
  record, so a copy mirrored in place changes only the line placing it;
  `mirrorreview` runs mirrors on y and z, mirrored-and-turned copies, parts
  on the plane, a mirror in a mirror, Find and Replace, paste, undo/redo and
  Claude's mirror_parts, both forms), `exactsave` (a model reopens
  exactly: a whole write keeps each copy's frame as the file read it, not
  one fitted to its parts, its parts' votes a hair apart counted as one
  (`Assemblies._read_said`: 10179-1's subModel-153, placed by a matrix the
  file rounded, split 9, 8 and 1 of 18 and went to the model's origin up to
  wholewrite), and mirrors only where the file does; a paste of
  copies of the file's own sub-models is a patch, one line placing each
  copy, laid on the file's own copy as it reads: 10030-1 pasted whole saves
  byte for byte plus 3 lines, and twelve sets with rounded matrices take one
  part's move as that line alone), `pasteexact` (a paste saved and reopened
  three times is where it was put down, the file's lines byte for byte and
  each later save the first: a mirrored copy, or one holding a mirrored
  copy, is a patch too, its parts laid in their other hand; up to pasteexact
  it was written whole, and the sections round it were written again),
  `wholekeep` (a save written
  whole keeps each line the file carried that the app does not read beside
  the line it was beside, `LdrModel.kept_lines`: comments, other programs'
  lines, TEXMAP blocks round their parts, moved as their parts move, and the
  pictures they name; and
  each sub-model its file had a section, one built in the model's steps
  placed by its line after `0 !BRICKWORKS BUILT`, which says the step each
  of its section's steps is built in, where all its parts go on in one of
  them; one built across two or more is written after IN lines, as every
  other reader builds a sub-model whole at its line's step: `steps_kept`,
  but one the file itself placed after a BUILT line stays its section, and
  the app's COPY and BUILT lines go back where the file had them among its
  comments; unedited, every line in its section in order, and the file
  opened and saved byte for byte: wholekeep's `built, none`, keepfix;
  a copy written as a definition of its own ("Wing 2", `file_frames`, or
  beside a held copy, `_hold_unit`; or, of a section the file BUILT, one
  not step for step its first copy, a part of it a step later:
  `built_sections`, splitname3; each named "<its definition> <its copy's
  number>", or where a name the model has takes that, the next number of
  its definition free across the whole model, never a "+": a person's own
  "Wing 2" stays and the painted second wing is "Wing 3", held_one's
  second held lamp "Lamp 2", `LdrModel.own_name`, `sectmove3_probe`'s
  names cases) is written as the sub-model it is a
  copy of is: a section beside a section, BUILT in however many of the
  model's steps where the file BUILT that one, so a painted wing of a BUILT
  file is still a section, "Wing 2" (the "wing 2" rule above; `snrev`'s
  built_one.wing2_painted, splitname2; `snrev3`'s built_two.paint and
  built_one.step, splitname3), and after IN lines where every
  copy of that one is, as a piece of a sub-model sections out split:
  a section is read back under its title, and the castle's one-step piece
  of "courtyard", written after IN lines, came back "courtyard 1++"; after
  IN lines it keeps its own: `unit_steps`' sections case; `splitname`, in
  out.txt, holds what is left: a split piece of its own steps still comes
  back as a definition of its own, and sections out's piece numbers read
  anew),
  `wkreview` (wholekeep's review repros, wkfix: a part taken off takes its
  TEXMAP NEXT, INVERTNEXT and GROUP_NXT with it; LPub's MULTI_STEP stays
  round its steps; a head line said twice is written twice; a FALLBACK
  part swapped or painted has its `0 !:` line say the part it is; a part
  taken out of a nested copy votes no frame for its new one; geom and
  patch_move_tile are NOTEs pre261 shares), `copyfaults` (a copy renamed,
  duplicated, swapped over MCP or given a step edit leaves its twin as it
  was, or both alike, and one moved or painted moves or paints only the
  twin's part it pairs with (copyfaults2, with `cfcheck`), saved and opened as shown;
  a part put down in the placing colour of copies placed in two colours is
  one line in 16, not two lines and a whole write (`SourceFile._fresh_lines`,
  `cf2check` post16, `copyfaults` placing_put); the app's own lines under
  the model's title, `LdrModel.into_main`, in ten files with sub-models;
  a clear undone gives back the file's lines), `patch_rules` (kt5review's six:
  names kept, the gate as written, comment pairs, deletes that go to (B), the
  patch on two threads at once), and kt4review's
  `kt4r_probe.gd`/`kt4r_gate.gd` with its specs and analyzers.
- `parts the app cannot show` (`ModelStore.unshown`, `SourceFile.unshown`):
  a part of the file the library has not got, a part the file carries that
  cannot be built (on the web, one drawn from an official part or subpart,
  which a build does not ship: 42082-1's 13971, 8202-1's 57719), or a
  flexible part whose skin cannot be built, is never dropped: it stays in the
  file and is saved back, and File, Open says how many and which, a flexible
  part once by its sub-model ("… (ropeLQ-1 (flexible))"). `fidelity_probe`
  checks it, and the cad task test counts a part lost on open only when it
  is neither shown nor kept. It keeps its step and that step's looks
  through step edits (heldsteps, 2026-11-11; view.md, the author's steps):
  a save writes its line in the step it is in now, the patch only when that
  is the step the file had it in (else live's write, which re-steps it,
  `SourceFile.held_steps`). `heldsteps_probe` checks it.
- `flexible parts drawn` (`CustomParts.begin_skins`, `PartForge.build_skin`):
  LDCad writes a hose's, a rope's or a band's skin after `0 !LDCAD
  GENERATED` in its sub-model (primitives bent a segment at a time, a donor
  section, polygons), with the parts at its ends. Each such sub-model's skin
  is a part of its own (`<sub-model>-flex`, category Flexible, not in the
  bin, not kept), built from its own lines without its parts, each on a
  worker thread at high priority, begun before the file's carried parts are
  built and joined after (`CustomParts.begin_skins`, `end_skins`: the model
  opens with it; the pool's low side is the app's checks, busy for seconds;
  a `Thread` started for each hung a browser page, whose new workers start
  only when the page is free), and
  put in the sub-model as one piece paired with the GENERATED line: one
  piece a copy, in the copy's colour, in its step, selectable and hideable
  (a cover of 4-LDU blocks along its surface), its end parts parts still.
  Saved untouched the file is itself; the piece moved, recoloured, taken
  away or added writes the model whole (`SourceFile.write` returns null),
  the skin carried as `0 FILE <sub-model>-flex.dat` with its donors, which
  opens again as a skin (`0 !CATEGORY Flexible`). Written whole for any
  other edit, a path the model holds as the file read it (every piece and
  skin on its line, in its copy, its part, colour and place) is written as
  LDCad wrote it: its section byte for byte, each copy placed by the file's
  line, no `-flex.dat` (`SourceFile.paths_as_read`, `paths_into`; write_tree
  takes each copy's line as "lined", since LdrModel.parse keeps none of a
  generated section's lines). A copy round it made unique or renamed is no
  edit of the path: each part is paired by its origin with the copy the
  file read it in, whatever its path now (8063-1's trailer made unique: the
  chains placed by the file's lines in `trailer_2.ldr`), and so is a move of
  the copy whole, or of anything round it: one move shared by all its parts
  (each against the copy's first part), the copy placed by its line at that
  move (`SourceFile._move_of`, round to a stud). Its own sub-model renamed,
  its section is LDCad's under the new name (`_renamed_head`). Each section
  is put in by the very file name the write gave its definition
  (write_tree's `names_out`) and the title it headed it with, never another
  sub-model's: renamed "Part A" beside a part_a.ldr of the file's own, the
  chain's lines once went in place of part_a.ldr's (round 3 A). A copy made
  unique leaves the path's section the file's definition's, the other
  written from its parts (round 3 B). A path only painted, or a piece put in another step, is
  placed by its lines still and written from its parts, its pieces of 16 in
  16 (colour16's "handed"); one bent, cut or added to is written from its
  parts as before. A skin's part file is left out only where its path's
  section went in (`paths_into` says which): a copy built in its parent's
  steps has no section, and its skin's reference went out to nothing
  (writereview #4).
  Up to wholewrite (#456) every whole write re-framed each path round its
  first copy at the model's origin, its pieces in their reference's colour
  and the reference in 16, LDCad's lines gone: 8063-1's chain links 16 -> 72,
  10179-1's hoses one `-flex.dat` line each. `wholewrite_probe` (flex:
  8063-1, 10179-1, 10283-1; flexedit: a link painted; flexunique: the trailer made unique; flexmoved, flexstep, flexrename, renameclash, uniquecopy, flexinparent; every write's references resolving and its line ends the file's). A generated copy of only
  parts (a pneumatic hose of 166 segments, a chain) has no skin: its parts
  were drawn already, and `Flex.items_in` reads it as one hose. Every build
  ships LDraw's primitives (`PartForge.SHIPPED`, copied by tools/export.sh),
  so skins and most carried parts build on the web and in a desktop
  download: 42082-1 in a browser went from 167 not shown to 3.
  `flex_skin_probe` proves the fixture and, given files, that every
  flexible part of each is drawn and the file saves as itself;
  `tools/web/flex_skin_flow.mjs` the same in a browser.
- `carried parts at once` and `worker first run` (`CustomParts._built_at_once`,
  `begin_skins`, `PartForge.warm`, `WorkerTasks.first_here`): the parts a
  file carries, and those kept in `user://custom_parts` at start-up, are
  built on every worker at once, and a file's skins each on a worker of
  its own. Godot 4.7.2 crashes when two threads run a GDScript operator on a
  value of no fixed type for its first time at once: it writes what the
  operator takes into the bytecode as it runs, the operand types before the
  function (`modules/gdscript/gdscript_vm.cpp:805-809`), and a thread in
  between calls address 0. The app went the moment it started with parts
  kept from files (a worker's GDScript backtrace at `PartForge._walk`'s
  `if source == null:`, and the crash handler, on the worker, saying `/root`
  cannot be told from it). So work about to run on several threads asks
  `WorkerTasks.first_here(kind, work)` first, which runs it once on the
  asking thread the first time in a run: the forge's part and skin
  (`PartForge.warm`, 60 ms once) before the carried parts and the skins, the
  first turned cover before the rest (`Builder.prepare_covers`,
  `Grab`'s grabbed parts). `carried_at_once_probe` builds files' carried
  parts at once round after round, each the same to the byte as built alone;
  `worker_first_run_probe` runs fresh scripts' cold operators on every worker
  at the same instant through first_here (and, with `-- cold`, without: the
  engine's crash, which it shows within ~4,000 rounds), and checks the warm-up
  goes all the way and that the carried parts ask for it.
- `own copies read as their parts` (`CustomParts.copy_of`, `read_as_copy`,
  `PartInfo.copy_of`, `PartLibrary.shaped_as`): Studio writes the parts it
  has versions of into the file as "<set> - <part>.dat", their subparts and
  primitives renamed the same way, so built from that text a copy has no
  joint and no exact shape. One named for a part the library has, and drawn
  as that part is to within 1 LDU (every corner of either's triangles to the
  other's surface, and its box), takes that part's connectors, cover and
  exact shape; its triangles and text stay its own. On the web the parts'
  geometry is fetched before the file opens (`_fetch_copied`). Every lookup
  of the gear table by part (gears, turntables, driving rings, racks,
  actuators, and Flex's sprockets) reads a copy as its part
  (`Mechanism.reads_as`, `entry_of`, `Racks.spec_of`), so a copied gear
  meshes. `own_copies_probe` opens 42125-1, then drives a copied gear in
  42121-1, 42083-1 and 42115-1 (Simulate's rate and Grab's turn at the
  teeth's ratio) and 42054-1's copied turntable top in Simulate; `-- --gears`
  lists every OMR copy of a part the gear table keys and whether it is read
  so (60 in 44 files, 55, ~1 min).
- `a line placing a part at no size` (`LdrModel.has_size`, `parse`;
  `Together._as_state`): Studio and LDCad write a matrix with a row or a
  column of zeros where a flexible part's path doubles back (42125-1's
  flexible axles and hoses, 42108-1's rope: 653 lines in 7 OMR sets). Such a
  line places nothing and is read as no part, as a line of no colour is; the
  kept file writes it back as it was (`SourceFile`), and a Build together
  state at no size is refused. Read as parts they had no inverse, and
  `Mechanism._rest_on_studs` logged 15 to 20 `det == 0` engine errors in
  `grab_probe`'s groups case (APP_UX6 #23). `no_size_probe` counts the lines
  from the sets' text, checks none is read, opens 42125-1 (every part's place
  invertible, its gears read) and saves it with the 4 lines byte for byte;
  then a grab_probe log has no `det == 0` (~1 min).
- `table race` (`Mechanism.table`, `Flex.kind_of_piece`, `Exact._sphere`,
  `Exact.shape_for`, `Style.norms`, `Collection._sizes`): a static table
  read at first use, and reached by a worker, is either made as its class
  loads or read and filled under a lock. Put on one thread while another
  copies it, the copy holds nothing: a session's look_at_model while a
  750-part model opened (Grab reading its joints on a worker) stopped the
  app at `mechanism.gd:78`, `Dictionary::is_empty` reading address 0x34
  (racefix, 2026-10-20). Warming a table on the main thread before a
  worker starts (`Assistant._checked`, `Sections`) covers only that
  caller's worker. `table_race_probe` lets a worker and the main thread go
  at once on each table, a run of the engine per try, and every run must
  stay up; on main before the fix 35 of 80 died on the gear table. Its
  sibling, a flag shared with a worker: an Array's element written on one
  thread while another reads it passes through Nil, 13 reads in 1.3 million
  writes of an int over an int (a Dictionary's value, a member and a static
  none), and `int(null)` is a script error. So such a flag is read and
  written under a lock (`Sections`' phase and stop) or not shared at all:
  `worker_first_run_probe` lets its workers go at an instant on the clock,
  where its flag in an Array failed 6 runs of 30 two at a time,
  "Trying to assign value of type 'Nil'" (race244).
- `carried parts fetched` (`CustomParts.fetch_sources`, `unreached_by`,
  `PartForge.keep_fetched`): a part a file carries, or a skin, may be drawn
  from LDraw's own subparts and parts, which a checkout reads from
  `vendor/ldraw` and no build ships. On the web and in a desktop download
  (`PartForge.library_here` false: a package has the primitives and every
  part's mesh, not the parts' LDraw text; `CustomParts.fetches`) every open of a file
  (`ModelStore.open_text_fetched`, `open_fetched`, `restore_fetched`,
  `open_version`; the file picker, a saved model, an example, the start-up
  restore, a shared model, MCP's open) first asks `PartForge.unreached` what
  its carried parts and skins name that this build cannot read, and fetches
  those from `<PARTS_URL>ldraw/parts/<name>` six at a time, and what each
  names as it arrives (`_fetch_each`: every answer heard by a callable of
  its own, in any order; no time limit, as a mesh fetch has none, since a
  request is polled once a frame), the status bar's Working line saying
  "Fetching N LDraw files…". Kept for the session, and by a desktop
  download for good in `user://ldraw/parts/` (`PartForge.kept_dir`, written
  whole then renamed), so a file opened once opens offline after; a file not there
  (Supabase answers 400, a server 404) or a web page is not taken, and the
  part is said not shown with why (`CustomParts._with_why`; the flow prints
  the console's "could not fetch" lines). A carried print gets the file's
  subparts too (`PartPrints.build`'s others). A carried part the web kept
  (`CustomParts.dir`) that needs such files is built at start-up once they
  come (`load_all` defers it to `_load_later`). With nowhere to fetch from
  (offline: the deployment's question over, `Deployment.over`, with no parts
  URL) nothing is waited for, and the part is said "could not be drawn" by
  name with why, "the parts store could not be reached"
  (`ModelStore.unbuilt_words`, the open's `unbuilt`, in
  `ModelBar.left_out_words`). A checkout, and a file that
  carries nothing, wait for no frame. `tools/storage_ldraw.py` put the library's parts/
  (34,122 files, 495 MB) in the bucket, additive only; run it after
  `tools/fetch_data.sh` brings a newer library. `carried_fetch_probe`
  proves it with the library withheld (`PartForge.withheld`) and served by
  python's http.server on 8841: each file's carried parts as the desktop
  builds them, answers heard in any order, two files in one session,
  the start-up restore, a kept part at start-up, nothing fetched twice, 404
  and HTML refused, and a desktop download (`library_here` off, a kept
  folder of its own): bay_2025.io's own part fetched from `remote_parts`
  and kept, opened again offline from what was kept, and offline in a home
  that never fetched it 5 of 6 at once with the words;
  `-- --timing FILE` says what looking costs a file that needs nothing; `-- --census
  OUT.json` counts what every file in vendor/omr needs.
  `tools/web/carried_flow.mjs` opens files in a browser from a local export
  served by `tools/web/serve.py DIR PORT --parts-url "$PARTS_URL"` (the real
  bucket) and fails on a carried part said not shown, a console line saying
  one did not build, or a script error; `--reload` reloads after the last
  file and checks it, put back at start-up, builds again.
- `assemblies in the file`: a brick's `group` — the assembly a design named,
  tagged as the run ends (`Assistant._tag_assemblies`), or the sub-model it was
  read from — goes out as an `.mpd` with one sub-model per group, titled as the
  design wrote it ("north-east tower" in `north_east_tower.ldr`), and comes back
  in with every brick in its group. The booklet builds by those groups and names
  them. `store_probe` asserts the round trip and the named parts.
- `a session per tab`: every tab of the site in a browser (and every window
  of the desktop app) works on a model of its own (`src/parts/tab_session.gd`,
  `TabSession`, 2026-10-13). Its working model and its Claude connector live
  under `user://sessions/<id>/` (`ModelStore.autosave()`, `ClaudeConnector`'s
  file); the person's saved models and settings stay shared on purpose. The id
  is five letters and digits that cannot be misread (`TabSession.LETTERS`). On
  the web the page chooses it before the engine starts
  (`src/boot/shell.html`, `claimTab`): kept in sessionStorage (a reload keeps
  it, no other tab has it) and held with a Web Lock for the life of the page,
  one tab choosing at a time (`brickworks-claim`). A tab with none takes the
  most recently written session no open tab holds, so closing the browser and
  coming back tomorrow opens what was there; a duplicated tab, whose id its
  original holds, gets another; a shared model opened to look at
  (`?view=`) takes none. The one `user://autosave.ldr` and
  `claude_connector.json` from before go to the first tab to open, once
  (`brickworks.legacy` in localStorage). On the desktop a window holds a
  session by a folder with its process id in it, renamed into place (`_hold`:
  a rename onto a folder that holds something fails, so two windows cannot
  both win, and none ever sees a hold without its id — made empty and filled
  after, two windows started together both took one), refreshed every
  minute (`TabSession.still_here`), good for three minutes, gone at once
  where `/proc` says the process has, and let go on exit. Not
  `OS.is_process_running`, which knows only processes this one started and
  called every other window's hold gone. A run driven from the command line
  holds none (`TabSession.driven`). **Why the page had to change as well
  as the app:** the engine keeps user:// as a copy in memory and after each
  write makes IndexedDB match its copy wholesale (Emscripten's
  `IDBFS.reconcile`: every file it holds put back, every file it lacks
  deleted). So with two tabs open a model saved in one was deleted by the
  other's next autosave, a setting changed in one was put back, and both tabs
  reopened the one autosave under the last writer's name. The shell now stands
  between the engine and IndexedDB: a tab stores only files it changed itself
  (`seen`, the stored version its copy is), deletes only files it knew and
  nobody has changed since, never a folder with anything left in it, and says
  what it stored over a BroadcastChannel; the other tabs copy those files into
  their own user:// (`engine.copyToFS`), never over a write of their own still
  on its way (`brickworksWrote`, `brickworksWriting`). So Open lists a model
  another tab saved, and the parts bin's shelf another tab changed is read
  again before this one writes it (`PartShelf._read_at`, `reread`). A copy
  of another tab's file is never put back as this tab's (`pulled`, compared
  byte for byte).
- `reload a model saved elsewhere`: when another tab or window saves the model
  this one has open, this one is told and asked (`ReloadOffer`, a strip over the
  model like the seat offer: **Reload it** or **Keep mine**), never saved over
  in silence. `ModelStore.saved_elsewhere` compares the saved model this one is
  (`binding`, a `FileBinding`: the file it was opened from or saved to, never
  one it only shares a name with) with what this tab last read or wrote of it,
  by its bytes (`known_sha`, SHA-256; `FileBinding.changed_cheap` skips the
  read only for a file over 128 KB whose size and time are as known and were
  last seen a second after its write); Main asks once a second
  (`_watch_other_tabs`). Saving over a file changed elsewhere since is refused
  with the reason in the bar (`refused`, `saved_by_another`), and the offer
  comes up; Keep mine takes the other's save as seen, and saving then replaces
  it, as the person chose.
- `one gate where a model file is written` (docbind, 2026-12-06, docmodel.md
  step 2): every write of a person's model file goes through `WriteGate.write`
  (`src/parts/write_gate.gd`), which hashes the file and compares it with what
  the writer expects in the frame its bytes are stored, then writes in place:
  Save, Save as and the paced Save, `save_model` (`ModelStore.save_file`), the
  unedited fast path (`_kept_now`), `rename_saved`, `put_back`,
  `keep_unopened_copy`, the account's fetched models (`CloudModels._write`) and
  the model's file on the computer (`ModelBar.disk`, `_export_text`). Every
  file a model writes is known by its own `FileBinding` (`expect()`,
  `write()`), never by a table keyed by the document's id, and a file it knows
  nothing of is written only where none is (`WriteGate.NONE`), never as
  `ANY` (docbind2, bindrev F1): the model's own (`binding`), the files a
  session wrote apart from it (`ModelStore._apart`, `knows_file`; the socket
  asks the store, no table of its own), and the file on the computer
  (`ModelBar.disk`, read when the person chose it in the save dialog, then as
  last written). All three are kept in the model's identity by value
  (`FileBinding.said`/`of_said`) and put back with it by an undo of a Clear,
  a refused design's room or an undone open; another model opened finds none
  of them (gaterev G1). The person's Save writes the binding's file
  (`ModelStore.save_target`, the one function by which a name becomes a file:
  Save, Versions, `open_version`, "saved" on the web, the reload look and the
  socket's model file all ask it), so a model opened from stall.ldr and called
  "Market Stall" saves into stall.ldr; a name typed in the field since is a
  Save as. The bound name (`FileBinding.name`) is said only by an open, a Save,
  a Save as or a rename (`know_renamed(path, name)`): Keep mine, a restore
  (the journal's and record's `bound_as`) and a session's save of the own
  file carry it (bindrev F2). The reload offer carries the document's id, its
  file and the bytes it was raised over (`ReloadOffer._doc`, `_path`, `_seen`;
  `keep_mine(path, seen)`), names the file's model (`own_name`), and is not
  raised while the name typed addresses another file. A file a session wrote
  apart that still holds what it wrote is the model's, not another's, to the
  person's Save of that name (bindrev2 N1); the copy of work a start could not
  open is written apart, never bound (`_keep_unopened`, bindrev2 N2).
- `the journal beside the autosave, never in a model` (docbind3, bindrev2 F1:
  docbind2 wrote `0 !BRICKWORKS JOURNAL {...}` first in the autosave, and Undo
  of an open then Save wrote it as line 1 of the person's file): the journal
  `{title, doc, file, bound_as, known_sha | unread}` lives in
  `sessions/<tab>/autosave_journal.json` (`ModelStore.JOURNAL_FILE`), one
  entry per autosave named by its bytes' SHA-256 (`autosave_sha`), the newest
  4 kept, written in the frame the autosave lands and before it
  (`_journal_ahead`, from `_moved_over` and `_write_made`), so a kill between
  the two leaves the older autosave beside a journal that still names it. Each
  entry and the record written after it name the landing (`landed`,
  `ModelStore._landed`): an undo back to the model before a Save writes its
  autosave again byte for byte, and the record of the first landing (the
  Save's note) is then of an earlier landing. A restore whose record names
  another autosave, or an earlier landing of the same bytes, binds by the
  journal (`_bind_restored`, `_bind_journal`; rfrev `undo_after_note`). Every read of the autosave or of a copy
  set aside for Undo of an open is `ModelStore.read_kept` (`_autosaved`,
  `_autosave_sum_now`, `_set_aside`'s `_copy_kept`, `reopen`), and every file
  opened is read through the same `kept_of` (`_file_text`), which takes off
  the line an older build wrote first (`LEGACY_JOURNAL`) and reads it as that
  autosave's journal. `tests/test_journal_out_of_models.py` fails the build if
  any app script holds the line's text but that constant, uses the constant
  outside `kept_of`, or reads the autosave raw. `src/dev/docbind_probe.gd`
  journal (sidecar, apart, foreign, legacy with an undone open);
  `src/dev/bindrev2_probe.gd` journalopen (both rounds), typedmcp, unopened.
  docbind_probe's other cases (docbind2: apartundo, moment, rename, versions,
  replace); the reviews' gaterev, saverev, twinrev, reoprev and bindrev probes.
- `every change to the model through its document's edit` (docedit, documents
  step 3): the window's world knows its document (`BrickWorld.document`, set
  by `ModelDocument._init`), and its parts change only inside
  `ModelDocument.edit(actor, label, work)` (`BrickWorld.editing`;
  `ModelDocument.edit_world(world, ...)` for code holding only a world, which
  just runs the work on a world that is no document's: a stage, a copy). The
  Builder's verbs each run in one (`Builder.edit`; nested ones cost one check,
  `_in_edit`), and so does every direct writer: the open and parts that arrive
  after it, New, Clear, the turn, the lift, the floor, poses, hidden colours,
  sections, grabs, hinges, mosaics, Brickify, the designer's sketch and edits,
  Build together. Step edits too: `Shell.change_steps` and `change_look` are
  one edit each (the keys, the timeline, the menu, MCP edit_steps), and a
  step changed through `AuthorSteps._put` with no edit open trips the wire;
  `BrickWorld.steps_revision` moves the document's revision with the parts'.
  Every edit is made by the intent acting (docedit3, `Builder.intent`, a
  `Builder.Intent` {actor, ticket}): a person's press, a session's call
  (begun in `CommandSocket._by` as it takes the app), a design run (`_run`),
  Brickify, a swap, a fetch. Its `ModelDocument.Ticket` (id, world
  generation, the model's name, where it began) is taken as it begins
  (`Builder.carry`, before its first wait), and `edit` reads it there: an
  intent whose model another has since opened over, New-ed, Cleared or
  restored is refused, while an edit of its own moves its ticket on
  (`Ticket.follow`), so its own open, clear or room (Brickify over the
  untouched car, `Main._make_room`) never stales it. Code that waits carries
  the intent and enters it again after the wait (`Builder.by` with its actor
  and naming, `Builder.on` for its model alone, `by_wait`/`on_wait`), and an
  intent entered again whose model has gone refuses at once: its act never
  runs, null is returned, nothing lands in either model, and the person is
  told once an intent over the model (`ModelDocument.refused` ->
  `ModelBar.say_over`: "The design was for “Castle”, which is no longer
  open; nothing was changed."). Only an intent enters (docedit4, editrev3
  F1): `by`, `by_wait`, `on` and `on_wait` take a typed `Builder.Intent`, and
  a name begins one only where work begins (`Builder.begin`: a session's
  call in `CommandSocket._run`, which hands it to `Assistant.use_tool`,
  `AppTools.run` and `_run_own`; the panel's run in `Assistant._start` as
  Send is pressed, `_run`). The Assistant's tool layer carries it whole
  (`_run_tool`, `_tool_answer`, edit_model, place_technique, add_rooms,
  restyle_model, edit_selection, settle_feature, settle_surface, the review's
  feature and surface passes, `FigureTool.add`, `FacesFinish.run`), so a
  session's edit_model that waited on its check is refused in a model opened
  meanwhile ("Not applied: The change was for “A”, which is no longer open;
  nothing was changed.") and the call keeps no step there
  (`CommandSocket._one_step`). A refused session's call answers with the
  refusal (`CommandSocket._by`). Refusals are counted (`refused_stale`),
  never a trip. `tests/test_after_await.py` fails on a model write after a
  wait outside an intent's entry (its REVIEWED list says why each left at
  the root is safe), and on an entry that takes anything but an Intent. The
  tripwire: a mutator (add,
  remove, move, paint, turn, clear, a move out of hand, a step) with no edit
  open says `EDIT TRIPWIRE: ...` with its call site, the code that handed its
  work to `Builder.by`, `by_wait` or `laid_as` (push_error in a debug build;
  `tools/probe.sh` fails the run) and is counted (`ModelDocument.tripped`); a
  release build warns of the first five and counts the rest, the change made
  all the same. A probe's own change to the model is excused (`probe_writes`,
  a frame of `res://src/dev/` its caller). The counts are read in the counts
  line with `--stats` (`ModelDocument.counts_said`) and told to a session
  over MCP after the call they moved in (`said_since`, CommandSocket). The
  open lays a slice of parts per edit (`ModelStore._lay_some`).
  `src/dev/docedit_probe.gd` (door; outside: 6 planted mutators; stale: a
  refused intent, told once, counted, and its own clear leaving it holding;
  await: refused through a real open;
  passing: Builder.by/by_wait/laid_as name the probe; steps),
  `src/dev/docedit_bytes_probe.gd` (place, move, paint, delete, undo, paste, a
  session's edit_model, a design's edit: each save's SHA-256, compared with the
  tree before it), `src/dev/editrev_probe.gd` EDITREV_CASES=await (a writer
  started on A, B opened while it waits: B exactly as opened),
  `src/dev/editrev2_probe.gd` EDITREV2_CASES=steps,undo,move,submit (MCP
  edit_steps, undo, move_part and submit_design with B opened as each waits),
  `src/dev/editrev3_probe.gd` EDITREV3_CASES=tools2,tools3,restore,panel (MCP
  edit_model, place_technique and the panel's own run with B opened, the
  model cleared, New or restored once the call is at work on A: B as opened,
  both files untouched),
  `simplestart3` (MCP brickify over the untouched car lays its parts).
- `document tabs: a second live document` (docedit6, documents step 4; always
  on since tabfix, `DocumentManager.tabs_on`; `DocumentManager.off` for a
  probe of the one-model window, editrev5 `--er5-flag=off`. Not a setting: the
  pref `doc_tabs` it was, never in Settings, was kept as false in every
  browser that used rel-m396/m397, as ShellPrefs.put wrote every default, and
  there + and × were New in place; put now writes only what differs from
  `ShellPrefs.DEFAULTS`). Off, a window holds one model replaced in place. On, Open (every
  `ModelBar.ask_to_replace`, the opener's intent `by` moved with it) and New
  (`ask_for_new`) over a model that is somebody's work go to a document of
  their own (`Main.open_document`, `_make_document`: its own BrickWorld and
  Builder under Main/Documents, numbered apart by `BrickWorld.number_from`,
  and its own ModelStore writing its work to
  `sessions/<tab>/docs/<id>.ldr`, `ModelStore.journal`, never the tab's
  autosave or its records); an untouched Untitled one, or the first visit's
  untouched car, is replaced in place (`DocumentManager.untouched`); a save
  put back from Versions… goes in its place, asked first
  (`ask_to_replace(..., beside=false)`). The strip's tabs switch
  (`DocTabs.show_tabs`, `tab_picked`; the tab's × only on a lone tab;
  `DocumentManager.show_view` -> `leaving` -> `Main._leave_document`: Simple
  left so its set-aside selection goes back into its own model, typed words
  kept, a part in hand put back, the camera kept in its `DocView`; then
  `active_changed` -> `Main._show_document`, Simple back over the one shown):
  the one left hidden as it stands, and every field, Callable and signal
  connection the window's panels hold of it moved to the one shown
  (`DocRebind.move`, a walk of the window's objects; a document's own parts
  and an actor working in one, `holds_document()`: a design run, a live Build
  together session, keep theirs, and rejoin the window's model when they let
  go, `Main._follow_released`). Every document's store ticks; an edit landing
  in a document other than its intent's, or the person's hand on one not
  shown, is refused, tripped (`ModelDocument.wrong_document`, the site past
  the builder's verb) and said once an intent ("The change was for “A”, open
  in another tab; nothing was changed."); a refused verb of the builder's
  answers in its own type (`Builder.edit` -> `_nothing_of`: 0, false, []).
  `src/dev/docs_probe.gd` (open: A and B in tabs of their own over the car,
  `DocRebind.holders` empty for each hidden one; families: browser, paint,
  move, delete, Simple's tray, tabs switched in Simple, MCP edit_model, a
  design run landing in B while the person paints A, Together's partner in A
  while B shows, the other exactly as it was by hash; save: each saved by its
  own Save, reopened, the
  same by hash, A's unshown part kept, each journal its own; wire: a missed
  holder's write and a call landing through the other tab's builder, each
  refused, told and counted; speed: switch times and two Orthancs' memory;
  no wrong-document write but the planted). Flag on for any
  probe: `tools/probe.sh NAME --doc-tabs`.
- `a model asked for at the start is the first shown` (openfirst, 01-01, the
  owner: "when I open the studio it loads one of the last things I had open
  (at first) before it loads the correct thing I actually clicked to open").
  A start asked for a model beside the work left here (`Main._asks_a_model`:
  a file given or handed, `?handed=`; a tool's file; the desktop's Open in
  Brickworks, `--copy` by a brickworks: link; a saved model the account is
  still bringing, `?model=` not in this browser, `_saved_coming`; a set,
  `?library=`; a saved model here that a link asks for, /profile's In your
  studio card sent to the desktop app as
  `brickworks://brickworks.diy/app?model=user://models/NAME.ldr`
  (`AppLink.saved_model_of`: one file of `ModelStore.SAVE_DIR`, nothing else;
  not one of `AppLink.KEYS`, never `--model`), or `/app?village`'s house
  (`MadeHere.house_to_put`), both `_saved_asked`, opened into its tab before
  the first frame (`_open_saved_asked`; `village_back` then finds it open); and
  the web's `?copy=` over work of the person's, which
  `_open_asked` leaves in place) brings the work back into the first tab, the
  window's other tabs behind it with the one it was left on not shown
  (`restore_tabs(false)`), then makes the asked model's own tab and shows it,
  empty on its floor (`Main._asked_first`, `_document_for_open(true)`),
  before the start is marked shown; a tab already holding the file or the
  saved model is shown instead (`_view_bound_to`, `_view_holding`). The tab
  says the asked model's name from its first frame while it comes
  (`DocView.coming`, `Main._say_coming`, read by `_named` only while the tab
  is nobody's work, cleared by `_forget_coming` when the open fails): the
  file's, the saved model's, a copy's from the page's early answer on the web
  (`SharedModels.early_name`) or its fetch's answer on the desktop. Each of
  those opens goes into that tab
  (it is nobody's work), and one that ends with nothing gives it back
  (`_give_back_tab`, `_give_back_asked_tab`). With nothing left here, or a
  model the address names that is here (`--model`, `?model=` in the browser),
  it opens in the first tab in place, as before. On the web the page's screen
  waits for "shown" on `?handed=`, `?model=user://models/…` and `?village` too
  (shell.html `forOwn`, beside `forSet` and `forShared`). A window already up
  handed the card's link (DeskHandoff, `Main._take_handed`) opens the saved
  model as Welcome back's Continue does (`_open_saved`: its tab, or a tab of
  its own). Before it, the card opened the desktop app with nothing asked, the
  village's house came after the work left, and Open in Brickworks
  drew the tab the window was left on for every frame of its fetch, and the
  web's Open in the studio and In your studio cards drew the last model until
  the account answered. What each frame of a start shows is recorded for a
  check that asks (`Main._shown_frame_drawn`: `BRICKWORKS_SHOWN_FRAMES=FILE` on
  the desktop, `window.brickworksAskFrames` before the engine starts on the
  web, pushed to `window.brickworksShownFrames`). `tools/probe.sh
  open_first_probe` (windowed; starts the app itself as a person's start, no
  --script, on a session left with Tower and Boat, Boat shown): `file` (a
  file given), `copy` (brickworks://brickworks.diy/app?copy=, the shared
  model answered on the probe's own port), `link` (the card's
  brickworks://…/app?model= of a saved "Kart link") and `village` (`--village`
  with ShellPrefs `first_house` a saved "Cottage") each show the asked model
  from the first frame with a model, no frame of Tower or Boat, both in tabs
  beside it, and (but copy) the asked tab saying the name in every frame of it
  (the recorder's `said`, `Main._named`); `handed` starts plain, then a second
  start with the card's link hands it to the window, which ends on Kart link
  beside Tower and Boat; `plain` brings Boat back shown, as before. On the code
  before it copy failed 3 (Boat for frames 1-4). `node tools/web/open_first_flow.mjs
  --url=http://127.0.0.1:PORT` (a local export with its site, the stand-in's
  API): `copy` (`/app?copy=DesignAbc1`), `saved` (`/app?model=` of a model the
  account keeps that the browser has not got) and `here` (one it has), each
  after a plain start left Red kart as the tab's work: no frame seen after the
  page's screen lifts shows Red kart, the first with parts is the asked model,
  and (copy, saved) its tab says its name in every frame. The stand-in answers
  `/api/share?id=` (and `&v=`) with the real handler's body (api/share.js, the
  store's file: `design_stand_in.mjs serveSite`), so a `?copy=` lands there.
- `document tabs: the strip, the close question and restore` (docedit7,
  documents step 5; always on). The strip (`src/ui/studio/doc_tabs.gd`, one
  `src/ui/studio/doc_tab.gd` a tab, drawn in the theme's DocTab role): each
  model a tab (title, dot while it has changes not saved, ×), the tab shown
  holding the bar's name field and its dot that is Save; + New tab
  (`ModelBar.new_tab`, `Main._document_for_open(true)`: an empty Untitled
  tab beside the one shown, shown, whatever that one holds, nothing asked; an
  untouched model is not replaced as by Open or New; the phone sheet's New
  model the same; File › Tabs › New tab, Ctrl+T, Alt+Shift+N in a browser;
  the + says its key in its tooltip, `DocTabs.tell_new_tip`); Untitled tabs
  numbered as an editor numbers new files (`Main._title_of`, `DocView.untitled`:
  Untitled, Untitled 2, the lowest number no open Untitled tab has, kept while
  the tab stays Untitled; the tab's words and the shown name's drawing only,
  `DocTabs._number`, never the model's name); every tab's words drawn on its
  own line box (`DocTab.line_box`, `words_baseline`), the shown name's field
  centred on the same box, so a tab that has just given up the name field
  draws on the same line (it drew 3 px low on the row's stale room); the
  middle button lifted on the shown name closes the tab even when its press
  gave the field the keys (`DocTabs._middle_typing`); the tabs past
  the bar's room in ⌄ ("⌄ 5", `doc_more`, every model listed), the shown tab
  always on the strip, the strip given only what the row leaves
  (`DocTabs.fit` from `ModelBar._fit_mark`, `least_without_name` in the
  header's points), so the bar stays one line; a drag moves a tab
  (`dropped_on`, `tab_moved` -> `Main.move_tab`; a drag begun on the name
  field past 6 units moves its tab, a click names it); middle button and ×
  close (`tab_close_wanted`, `close_wanted` -> `ModelBar.close_tab` ->
  `Main.close_view`). Closing shows the tab, then asks once if its model has
  changes not saved (`ModelBar.ask_to_close`: Save, Don't save, Cancel;
  `close_save`/`close_discard`/`close_cancel`), refuses while a design run or
  Build together works in it (`_working_in`), keeps its work a week for
  Reopen closed tab (`_remember_closed`, `_closed`), and shows its neighbour;
  the window's first document (Main's own, the tab's autosave) is emptied in
  place and kept off the strip for the next New (`DocumentManager.remove`
  keep, `parked`, `unpark`). Keys (File › Tabs, `Commands.SUBMENUS.tabs`):
  Close tab Ctrl+W, Next tab Ctrl+Tab, Previous tab Ctrl+Shift+Tab, Reopen
  closed tab Ctrl+Shift+T; in a browser Alt+Shift+W, Alt+PageDown, Alt+PageUp,
  Alt+Shift+T (`Main._input` takes Ctrl+Tab ahead of the focus). Hot exit:
  `sessions/<tab>/tabs.json` (`Main._keep_tabs`, on every change and every
  2 s once the start has restored, `_tabs_ready`): order, tab shown, each
  camera and dot, each other document's journal and binding
  (`ModelStore.journal_said`), the closed ones; the start restores it after
  its own model (`Main.restore_tabs`, not for --model/--stress/?copy= or
  --script; a start asked for a model brings them back behind it, below),
  each other tab read from its journal the first time it
  is shown (`DocView.pending`, `ModelDocument.restoring`, `_load_journal` ->
  `ModelStore.restore_journal`: bound as the journal said, known when its
  file still holds those bytes). Journals of tabs neither open nor closed in a
  week are swept. A phone: ⌄ beside the name (`phone_tabs`, shown while two
  or more models are open: `PhoneShell.show_tabs`) opens
  `src/ui/studio/tab_sheet.gd` (`tab_sheet_N`, `tab_sheet_close_N`,
  `tab_sheet_new`; a row dragged moves its tab). The page is told
  `brickworksState.tabs` (titles, dirty, shown, cameras, asking, closed; files
  by SHA-256 with `window.brickworksTabFiles`). `src/dev/doctabs_probe.gd`
  (strip 1/3/12, move, close three ways by bytes, keys, restore by a second
  run on the same session), `src/dev/tabfit_probe.gd` (windowed: the bar's
  row fitted a few times a frame and then still at every width 1200 to 1920
  with three and six tabs, renamed, closed, dragged; `ModelBar._fit_soon`
  coalesces the fits, FITS_A_FRAME, and the search gives the tabs its room
  as the row stands not giving, the History's chevron counted: the docs'
  window ran the message queue out of memory, apphunt2; the fold table's
  `ModelBar.row_needs` adds the same room back (`_given`) and counts ⌄ at the
  strip's least, every other tab in it (`DocTabs.least_without_name`), one
  number giving or not, and six tabs 1400 down to 760 and back, at each fold
  point, settle with the app bar's folds monotonic and the same either way,
  ahmerge, each laid out a unit a point: `Main._match_screen_density` sets
  the window's scale on any change, not 1% or more, or a window moved a few
  units kept the units it came from, foldsfix),
  `src/dev/appbar_probe.gd` (windowed, 1920x1080: the bar on one line at
  1280, 1366, 1400, 1440, 1536, 1600, 1920 and 1024 x 768, 1180 x 820, with
  1, 3 and 6 tabs, signed in and out, the Claude chip off and on, dark and
  light, en and de; every control whole, inside the window, none over
  another, Share and the account shown, each tab at its fair least
  (`DocTabs.WORDS_LEAST`) or whole, a tab in ⌄ only once the search is its
  picture; the menus' words in one Menu before fewer than two tabs stand
  whole, counted as the strip lays them (`ModelBar._tabs_take_menus`,
  `DocTabs.whole_in`, one `DocTabs._plan` with `_lay`), and only once
  the search is its picture; the tabs left standing beside ⌄ share its room
  up to whole ("Lighthouse", not "Lighth…"; `src/dev/dotfold_probe.gd`
  judges the guide's house the same: en 1180, fr/es 1366, polish2);
  the chip's words go first and its dot stays at
  every width (`ModelBar.chip_folded`); `--diag`
  prints each control's width at 1536 with three tabs, `--quick` dark and
  English alone; appbar, 12-11),
  `tools/web/doctabs_flow.mjs` (1280, 1024, 390;
  since tabfix every press is the pointer over the drawn control, then a
  click: first the strip's + twice and × three ways, a phone's sheet New and
  × once three models are open).
  docedit8 (editrev5's eight): quit, a hidden page, a lost WebGL context and
  the update paths write every tab (`DocumentManager.write_all`, then
  tabs.json); each document keeps its Undo copies of what an open took off in
  its own folder (`ModelStore.aside_folder`, `opened_over/<journal>/`); a
  session's call that may change the model while another model is shown than
  the one its last call ran in is refused and said (`CommandSocket
  .read_elsewhere`; a look is never refused); a tab pressed while the model
  shown is being opened waits for it to land (`Main.show_tab`,
  `ModelBar.opening`/`is_opening`/`until_landed`; close, reopen and an open
  beside wait too); the bar's Save, open, new and bring-in take their store
  before any wait; Start a new model? carries the model it was asked about
  (`_answer_new`); a lifted part goes back and its hand lets go when its tab
  is left (`_lifted_across`); each tab keeps its own computer file for Save
  (`DocView.disk`); DocRebind's reading warmed a little a frame from the start
  (`DocRebind.warm_begin`/`warm_step`, `Main.warm_rebind`), and a walk never
  reads a property through its accessor, which would make a lazy panel
  (`DocRebind.READ_THROUGH`, `tests/test_doc_rebind_accessors.py`). While the
  tabs need the search's room at 1200+ (`ModelBar._finder_gives`), History's
  chevron after Redo hides too, so a second tab stands beside the one shown at
  1280 x 800.
  `src/dev/editrev5_probe.gd` (tabs on; `--er5-flag=off` its controls).
- `Save writes only into its own file` (viewfix, 2026-11-24, viewreview F1):
  Save writes unasked only into the saved model the working model is: the one
  it was opened from or last saved to (`ModelStore._known_path`,
  `is_own_file`), kept across a reload beside the tab's autosave
  (`sessions/<tab>/autosave_file.json`, `ModelStore.OWN_FILE`: the name it
  was written under and the file; an autosave from before it is taken as its
  name's file, as before). Over any other saved model, Save asks ("“X” is a
  saved model already, and this is not it…", `ModelBar.ask_name_taken`, the
  field offering a free name, control `save_name_replace` for **Replace
  it**, the red third answer, one press away whatever the field holds); Cancel
  saves nothing and says so. Since unit questions (12-06) every name asked
  here is the one NameQuestion (src/ui/name_question.gd; recipe in
  design-system.md): a taken name, by NameKey (one Unicode form, one letter
  case), said under the field as it is typed and Save off until the name is
  free, never after the press; `tools/probe.sh questions_probe` drives Save,
  Save as and Rename through it and writes the same bytes as ngint's for 20
  saves. Before, the working model was its
  name's file: a link's copy saved as "Train (copy)" behind the sign-in
  screen came back from a reload as "Train" and Ctrl+S wrote its 30 parts
  over the person's own 12. Every path that names a working model takes
  this: a link's copy, a set's version and Make your own version, an
  example, an import, a file from the computer, New and Clear (no saved
  model), a name typed in the field, the assistant (`AppTools._save_first`,
  `command_socket` save_model), a rename elsewhere (`Main._called_now` only
  for its own file), undo of Clear and of an open (`identity`, `reopen`),
  and a version opened (`open_version`, its model's file). A save that
  changes the name marks the autosave due at once (`_autosave_follows`).
  The desktop's Save as to a file whose name a saved model here has asks
  too, and with another name given the file chosen is still written, as it
  is named (`ModelBar.save_to_file`; subexport's se4check 5). Probes that
  save one name from many files answer the ask (mlattack, metalines,
  into_kept with `save_as(name, true)`).
  `src/dev/own_file_probe.gd`; the reviewer's `collide2`, `collide2_all`
  (bench/results/viewfix-2026-11-24/f1).
- `a kill just after a Save brings back the save` (restorefix, 2026-12-01,
  gaterev G2, live too): autosave_file.json also says, by MD5, the bytes the
  file held at the autosave's moment (`known`), and a Save since the autosave
  says itself (`saved_file`, `saved`, `ModelStore._saved_beside`). A tab or
  window killed within the autosave's delay after a Save (a phone's browser
  dropping a hidden tab) brings the saved file back when it still holds those
  bytes (`_saved_since`, `restore`/`restore_fetched`), the autosave rewritten
  from it; else the autosave's work is bound to its file only when the file is
  still `known`'s bytes (`_know_if_same`), and otherwise bound unread
  (`_know_unread`), so its first Save asks, never writes older work over a
  newer save. A version opened keeps what this window knew of the file
  (`open_version`).
  restorefix2 (rfrev R1-R4): the record names the autosave it was written
  beside by its MD5 (`autosave`, hashed on the worker for a paced one), and
  says anything (`known`, the Save's note) only beside that autosave: on the
  web the engine's IndexedDB copy stores files apart, so a record could be
  stored with a Save while its autosave was not; beside another autosave the
  work is bound unread (`_bind_restored`, `_saved_since`). A record from before
  it (no `autosave`), or none, is judged by time: known when the file was last
  written before the autosave or its placing lines are the work's, else unread
  (`_know_by_time`). Bound unread, the offer and Save's refusal say the file
  "changed since this tab/window last saw it" and name no other tab
  (`ModelStore.known_unread`, ReloadOffer). An open, a restore and a version
  know the file by the bytes they read, its time taken before the read
  (`_know_read`), not as found after the open's waits.
  restorefix3 (rfrev2 N1, N2, L1): each record also carries what this window's
  Saves wrote to the file until the next Save (`wrote`: the MD5s each Save wrote
  over and wrote; `last_saved`, `last_after`: the last Save's bytes and the
  autosave it came after; `ModelStore._saves_said`, `_saved_beside(replaced)`,
  the note's `saved_over`). Beside its own autosave, a file holding one of
  `wrote` is older than the work (its Save never stored, the autosave after it
  was): bound known, no ask (`_bind_restored`, `_know_if_same(path, sums)`).
  Beside the very autosave the last Save came after, a record of a later
  autosave brings that Save's file back (`_saved_since`); beside any other
  autosave it asks. Keep mine writes the record at once when the autosave on
  disk is the model, else marks it pending (`ModelStore.keep_mine`), so the
  next start does not ask again. `_safe_name` is idempotent (every run of
  spaces one, none at either end after the cut to 60): titles with three
  spaces in a row or a space at the 60th character get a new file name.
  restorefix4 (rfrev3 F1, F2, L1a, L1b, L2): a sum in `wrote` vouches for the
  file, and `last_after` brings the file back, only when the times are what
  this window's own writes left: the file not written after the record's last
  Save (`last_at`, the note's `saved_at`), and the autosave not written after
  it (`_saved_since`, `_know_if_same(path, sums, ours, ours_by)`); anything
  else asks. IDBFS keeps each file's mtime with its bytes and sets it again at
  load, so the web judges the same times the desktop's file system gives; a
  record without them asks. A model whose file the old name rule made
  (`_safe_name_was`: one pass of two spaces, a cut that can end in a space)
  keeps saving to that file: `saved_path` names it while it exists, so Save,
  Versions, the restore and the watch name one file and nothing forks. Titles
  are compared by `saved_path`. The reload offer keeps the file it was raised
  for (`ReloadOffer._path`), is dismissed at any Save (Main, `saved`), and Keep
  mine does nothing unless the model is still that file.
  restorefix5 (gaterev beside_same): a file whose bytes are the record's
  `known` is the file the window last saw, bound known with no ask whatever
  the times say and whatever form the record is in; the time rule decides
  only what bytes cannot (a `wrote` sum, F1; bringing the file back, F2). A
  record that names no autosave is read by `_know_by_time(path, text, time,
  known)`: `known` first when it has one ({title, file, known}, test builds
  only), else, like live's {title, file}, the file older than the autosave or
  its placing lines the work's; else asks. A record naming another autosave
  still asks (F2).
  **Check:** `tools/probe.sh restorefix_probe` (crashsave, crashbig on
  Orthanc, saveas, elsewhere, legacy, version, settled; it runs unchanged on
  a tree from before, where G2's cases fail), `tools/probe.sh rfrev_probe`
  (each case two processes, A ends in SIGKILL; record_newer,
  record_older_note and record_behind put the record and the autosave apart;
  save_not_stored, note_file_not_stored, legacy_after_save, keep_then_restart
  (rfrev2), long_name; revert_elsewhere, undo_before_save, spaced_title
  (rfrev3); revert_then_edit, undo_after_note, old_long_name,
  keep_after_saveas (restorefix4); known_no_times, known_rf3_form
  (restorefix5); legacy_unsaved, legacy_none; every ask names no other
  tab; its driver checks `_safe_name` made again the same), gaterev's
  `GATEREV_CASES=restore,crashsave,plain` (branch gaterev), `own_file_probe`.
  `tools/web/rfrev_flow.mjs --url=<local export>/app --slow=4000` (local
  only): the autosave lands inside the engine's IndexedDB copy of a Save, the
  tab crashes, the site again in a new tab; asked or the save back.
  On the web a page put out of view writes its autosave at once
  (`Main._keep_on_leaving`), so the case there is a tab whose renderer dies
  with no such event: `tools/web/restorefix_flow.mjs --url=<local export>/app
  [--model=res://models/orthanc.ldr]` (local only: CDP Page.crash just after a
  Save, the site opened again in a new tab, which takes the dead tab's session).
- `open over unsaved work` (2026-10-23, walk180 D6 and A11): every way a
  person opens a model in place of one with changes not saved asks first, as
  New does (`ModelBar.ask_to_replace`): "Save changes to “X”?" with **Save**
  (saved first, then opened), **Don't save** and **Cancel** (nothing opened,
  the model and its undo as they were). File › Open and its examples, Open
  recent, a file from the computer (asked once it is picked: a browser opens
  its picker only in the click), Collection › Open and Versions. The reload
  offer asks nothing (Reload is the answer to a question), the library and a
  shared link open in a new tab, and Claude's `open_model` is refused over
  the person's changes unless `discard_changes=true`. A set's `?library=`
  typed into a tab with work not saved (its reload brings the work back)
  asks too, and it was left there with only a line in the status bar (walk180
  A8; `library tab browser flow`). Whichever, every open
  keeps what it takes off (`ModelStore.opened_over`, copies in the tab's own
  folder, the last 10): an open is the oldest step of the history, so Edit ›
  Undo past every change since, History's last row, or a session's `undo`
  brings the model back as it stood, and Redo the other again. New and Clear
  end that. On 0.6.0 each open replaced the model with no question, Undo
  greyed. `unsaved_open_probe`.
- `tabs browser flow`: `tools/web/tabs_flow.mjs`, three pages of one browser
  context (one IndexedDB, one account), each /app?assistant=on (the site's address for
  Claude: no first screen) in a person's browser, its model opened from File › Open by
  its card (personflows; proven by polish1: the card pressed once two tellings agree, and
  each open waited until its tab is shown with every part, two readings a second apart):
  the house, the kart and the tree, each renamed by typing and with a part clicked and deleted; three ids, and each
  autosave in the browser's storage under its own session; each tab reloaded
  to its own name and part count, in the same session; a model saved in one
  still stored after the other two changed and autosaved theirs; and the tree's
  tab opening that saved model, the house's tab saving it again, and the tree's
  offered a reload that brings it in part for part; then Claude through the
  relay (see [web](web.md), "Several tabs, one account"): each tab's connector
  on by itself, `tabs` listing the three by the pages' ids and names, a look
  targeted at each answered by that page with its own part count, an edit
  targeted at the kart in the kart's page alone, and the tree's tab closed
  reported on the next call. On a local export (2026-10-13) all of it passes.
  Against the live build of before, it failed from the first step: no tab
  had an id or a session, and the house's tab, reloaded, showed the tree's
  model ("Tabs Tree"), then said its sign-in had ended.
- `two windows check`: `tools/windows_check.py`, the desktop's half, with real
  processes in a data folder of their own: a working model from before
  sessions in the folder; two headless apps started together hold a session
  each (each with its own process id) and only one takes the old model; each
  given a different model over its port autosaves into its own session; both
  stopped and started again one after the other, the first reopens the model
  written last and the second the other one, not the same one twice.
- `new tab or window`: File, New browser tab in a browser (New window on the
  desktop, Ctrl+Shift+N there; the browser keeps Ctrl+T, Ctrl+N and
  Ctrl+Shift+N; "New tab" is the app's own tab since tabfix, `new_tab`)
  starts another model in a browser tab of its own, this one left as
  it is (`TabSession.open_another`, 2026-10-19). The owner asked how a person
  even starts a new model in another tab: there was no way from the app, and
  a tab opened by hand came up on the newest model no tab held. On the web it
  opens `?new=1` on the deployment's own path, in the click itself
  (`Shell.IN_THE_PRESS`: a browser opens a tab only in answer to one),
  `noopener` so the two pages do not share one thread; `claimTab` takes a new
  id at once for `?new`, never one another tab left, and takes `new` out of
  the address once chosen, so a reload keeps the tab's session as any tab's.
  On the desktop the app starts again (`OS.create_instance` with
  `TabSession.window_arguments`: `--path` when run from source, the renderer
  this window uses, `-- --new-session`; not this run's own switches, so not
  `--mcp` or `--model`), and `_claim_here(false)` takes a new session. Either
  begins on an empty baseplate, Untitled, its working model written at once
  (Main, `TabSession.opened_new`), and a working model with no parts comes
  back empty under its name (`ModelStore.left_empty`): it came back as the
  example car, so a reload after New, or of a new tab, showed the car. The
  window's own in `AppTools.WINDOW_ONLY` (no tool: a session works in the tab
  it is connected to); `command_probe` skips it, since it starts a window.
- `new window probe`: `tools/probe.sh new_window_probe` (headless). A session
  nobody holds with a tower of four, written moments before; the probe's
  window has the car. File's second row is New window, with its tooltip and
  Ctrl+Shift+N (Ctrl+N still New); pressing it starts a second process that
  holds a session of its own (its `/proc` command line has `--new-session`),
  not the tower's, its working model written at once with no parts and
  Untitled; the tower's session is still nobody's and unchanged, and the
  probe's window has its car. Then the same command line without the flag
  takes the tower's session, the newest no window holds. It stops both copies
  (every child of its process) by id. Not in the suite: two more copies of the
  app take ~20 s each to come up.
- `new tab browser flow`: `tools/web/newtab_flow.mjs` (tabfix, 12-07), against
  a local export (`python3 tools/web/serve.py build/web PORT --parts
  assets/generated/parts --delay 0`, `.env` sourced, signed in as the test
  account) or a preview. The tab strip's + and × pressed by the pointer where
  the app says they are drawn (hovered first, then clicked; never a menu or a
  key), at 1280 x 800 and 1440 x 900 in new profiles, then 1280 x 800 as a
  returning visitor whose stored settings file says `doc_tabs=false` (written
  into the page's IndexedDB `/userfs`, as rel-m396/m397 left it): + twice from
  the first visit's model, each a new empty tab beside the one shown and
  shown, Untitled then Untitled 2, the first model untouched when its tab is
  pressed; the strip's pixels read right after each + and after the tab is
  pressed, every tab's words' foot within a pixel of the shown tab's; × on the tab
  shown, × on another tab, × on the last (one empty Untitled left). The tab
  count and the tab shown (`brickworksState.tabs`) and the parts after each;
  a picture of the strip after each press. On live main c41b70660 + emptied
  the untouched tab in place and made no tab, and with the stored file + and
  × were New in place (bench/results/tabfix-2026-12-07/before/).
- `library`: File, Library… (after Open…), or File, Open…, "From the library:
  real sets and the community's models…" beside the file picker, opens
  `src/ui/library_dialog.gd` over the model: two shelves, LDraw sets (every
  model of LDraw's Official Model Repository, `src/net/model_library.gd`,
  read from the parts store's `library/`: `index.json`, `covers/<id>.webp`,
  `omr/<file>.mpd`) and Community (`/api/share?op=list`). Search, theme,
  decade, size and sort for sets (filtered in the app, 24 a page); words,
  kind, size and sort for the gallery (the API's paging). Open puts the model
  in a new tab (`TabSession.open_another({"library": id})`, `?new=1&library=`
  in a browser, `--library=` with `--new-session` on the desktop), so the tab
  it was chosen in keeps its model; `Main._maybe_open_library` fetches it
  there, names it "106-1 UNICEF Van" (the files call it "main") and credits
  it (`ModelStore.credit`, the `0 !BRICKWORKS CREDIT {json}` line, shown in
  Properties with nothing selected with its LDraw page). A community model
  opens `?new=1&copy=<id>`, the gallery's own Open in Brickworks
  (`Main._maybe_copy`), credited to its designer. The desktop keeps the index,
  covers and models it fetched under `user://library/`; a dev checkout falls
  back to `vendor/omr/files`. Over MCP: `gallery library=true` searches the
  sets, `open_model library=<id>` opens one in the session's tab.
  A set's card, the model opened (the toast, the counts line,
  `open_model library=`'s answer) and its box say one part count: the parts a
  builder takes out of the box (`Inventory.pieces_in`, `count_of_text` for the
  card), and the card and the answer add the box's where it differs by more
  than a fiftieth ("76 parts · its box 67", `ModelLibrary.parts_words`,
  `AppTools._parts_against_box`); the answer says too how many pieces are
  drawn where a cable or a motor's case is drawn in segments. The same count
  is the model tree's folded header (counted once a change, with the counts
  line: `Inventory.pieces_of_model`), the viewer's and `look_at_model`'s
  "parts", a copy opened by link, the steps bar's "Laying out" and the
  status bar once a browser's awaited parts arrive. The share page's count
  (`api/share.js` `checkModel`) still counts every placed reference.
  The set's file is fetched with the index, not after it
  (`ModelLibrary.fetch_model`: an id's file is known from the id). On the
  web the page itself fetches both as it opens for `?library=omr-*`
  (`src/boot/shell.html`, `window.brickworksEarly`: the file, the index and
  the index's entry for the id), and the app takes them from it
  (`ModelLibrary._early_file`, `_early_entry`); with the entry and the file
  there when the studio comes up (`ModelLibrary.early_here`), Main opens the
  set in the studio's first frame, so that frame draws it and compiles the
  bricks' shaders with the studio's own. The geometry of its parts this
  build does not carry is asked for as soon as the catalogue is read, before
  the studio is made and its parts bin asks for its own (again once it is
  made if the page's fetch had not come), from where the page heard parts
  live (`Main._ask_early_model`, `ModelStore.ask_geometry_in`,
  `ModelLibrary.early_text`/`early_parts_url`; asked as the studio was made,
  the bin's read-ahead held the connection and 0 of 346-2's 27 came in the
  2 s at a load of 130, its green baseplate, fence and tree drawn 5 s after
  the studio, the grid floor grey where the baseplate goes: viewopen), and
  read before anything read ahead, in a queue of its own, and kept first
  (`PartLibrary.want`, `_waited_on_parts`, `_to_read_first`). The open waits
  for it, 2 s at most, with nothing drawn, under the page's loading screen,
  which stays up for a model the address opens and says how many of its
  parts have come (`Main._await_early_model`,
  `window.brickworksBootParts`), each read on the page's idle thread as its
  bytes come (`PartLibrary.read_first_here`: left to the workers, none of
  346-2's 12 came in the 2 s), and comes down once the studio is drawn
  with the model whole on it (`Main._show_whole`: every batch written at
  once, `BrickWorld.flush_now`, not a slice a frame, and the view framed
  before that frame; boot mark `shown`, shell.html's `whenUp`): every part
  down in that frame, and the studio never seen still. Waited for with the
  studio showing, it was a frozen studio; not waited for, the last parts came
  3 to 4 s later. The boot mark `model geometry: N of M, R read here` says how it went.
  Not for a first visit's example car (webstart14 tried it, 3 same-moment
  pairs against live): its parts asked for that early were read in the
  open's `known` phase (0.9 s against live's 0.04) and the 3.5 s from the
  first part to the car whole did not shrink, so its parts are not what
  that time waits on.
  A shared model's link takes the same path (viewopen): Open in the
  studio (`/app?copy=`), Build it and the viewer (`/app?view=`, `&build`,
  `&v=`), the page's own fetch of the link's answer
  (`window.brickworksSharePrefetch`) read once as the app is made
  (`SharedModels.early_model`, kept for the open's `fetch`), its parts asked
  for then and waited for under the screen ("Fetching the model's parts: N
  of M", "Opening the model…"), the viewer's open (`Main._view_shared`) or
  the copy's (`_open_asked`, after the tab's own autosave is back) drawn
  whole before the screen lifts. The page takes that answer in on its own
  thread, which the engine's start holds for seconds in one go, so one that
  came meanwhile is not seen when the studio is made: the app lets cheap
  frames go under the screen ("Fetching the model…", the tree paused and
  nothing drawn, `Main._await_early_link`, `SharedModels.early_coming`,
  `window.brickworksBootFetching`, 3 s at most, boot mark `link`) until it
  is in; without that wait `?view=` showed the empty studio in every round
  (diag_v2). Without the link's answer by then (a slow or failed fetch, a
  link with no model) it goes as before: the screen lifts on the studio's
  first frame and the viewer says what it is waiting for. A link and parts
  still not in `Main.SHOWN_WHOLE_BY_MS` (2 s) after the `ui` mark (a copy's
  link not come at all in its wait too), or an open that ends past it, lift
  the screen on the studio first (`Main._lift_if_late`, boot mark `lifted
  late`) and the model is drawn as it opens, its parts still coming: the screen's
  6 s bound (`SET_SHOWN_MOST`) cannot lift it while the open holds the
  page's thread, and a copy stayed under it 14.3 s after `ui` (viewreview
  F3). The screen lifts
  in the frame that drew the model (`Main._mark_shown` calls
  `window.brickworksBootShown`), not at whenUp's next look, which waited out
  the app's next frame too: 1.0 s at a load of 74. Laid whole before the
  store listens, the copy is written to the tab's autosave all the same
  (`Main._asked_opened_now`, a `touch` after `listen`): nothing it heard
  changed it, the autosave was never written, `ModelStore.written` and
  `stored` held for a file never written, the address let go of `?copy=`,
  and a reload then opened the example car (viewopen's `copyreloadkept`
  case: reload the moment the address lets go). A model of more than
  `Main.SHOWN_WHOLE_MOST` (1,000) parts is not written in one frame: it
  goes on a slice a frame as before, the screen lifting on the first. The
  early ask names parts by their own numbers until the index of parts LDraw
  makes now is made by the bin's search on a worker
  (`PartLibrary.current_here`, `Main._ask_early_current`), then asks again
  by the names the open lays: made on the page's thread it held the start
  1.4 s.
  Then the screen says "Opening the set…" and is drawn so, a frame before
  the open and the studio's first frame, which hold the page's thread in one
  go (`window.brickworksBootOpening`): the count said there was "0 of 12"
  for 5.4 s with all 12 read (openreview F3). The loading screen's tips stop
  turning once the app's `ui` mark is set, the tip shown kept (bootTips in
  shell.html; a fade begun then left the card empty for 5.5 s, F2). The
  address keeps `?library=` (and `?copy=`) until the working model, written
  at the next frame after the open (over frames when big), is in the
  browser's storage (`Main._address_once_kept`, `ModelStore.write_soon`,
  `written`, `stored`):
  a reload before that opens the set again, never an empty "Untitled"
  (openreview F1: the address went at the fetch, the autosave 2.5 s after
  the open). A failed open, or one the person said no to, lets the address
  go at once. A file under 32 KB is read and
  opened in the frame it came in, its bar not waited on to be drawn
  (`ModelBar.OPENED_AT_ONCE_MOST`), and an open waits on the library's
  readers only when its file carries parts or LDCad skins
  (`CustomParts.carries_any`; setopen, 2026-11-23). A big
  set opens as any big model does (`ModelStore._open_into` with a job), on
  the screen once its parts are (walk180 A8: the hotel, 10297-1's 3,164
  parts, took 60-90 s in a browser drawing in software): the geometry the
  build has not got is asked for as the file is read, sixteen at once and the
  parts the file's own copies are of first (`ModelStore.ask_geometry`,
  `PartLibrary.want`), and waited for while nothing of it is drawn and the
  frames are quick (`_await_geometry`, 20 s at most, 4 s with nothing
  coming); its parts are laid with the drawing held, then drawn and the view
  framed on it (`ModelStore.shown`) before the lattice is told of them, in
  slices of a quarter second, still being laid (`BrickWorld.is_being_laid`:
  the weight, Grab and the pointer's part wait). Before, its parts were asked
  for once it was drawn, two a second, a frame of the whole model each.
- `library tab browser flow`: `tools/web/library_tab_flow.mjs`, wired into
  `preview_checks.sh` as `library_tab`. Needs the deployment's store (a local
  export served with `serve.py --parts-url "$PARTS_URL"`). 1: the car with a
  part taken off, then `?library=omr-106-1` typed into the same tab: it asks
  ("Save changes to “Car”?"), Cancel keeps the car ("kept “Car” — nothing
  opened", read once the question is gone, up to 60 s: a fixed 3 s failed on
  previews and live alike at load 31-77, where software drawing put the
  page's hearing of it 0.3-4.1 s after the click; webfaults, 2026-11-14),
  typed again Don't save opens the set (65 parts), Undo brings the
  car back; `asked.png`, `set.png`. 2: `?new=1&library=omr-10297-1`, the
  hotel, pictured every second: first picture (90% of the pixels the model
  changes as they end) and fully open (all down, none on its way, the bar
  idle, the picture still), from the page's start and the open's; its phases,
  the status bar's lines and when the parts' geometry came; `first.png`,
  `open.png`, `timeline.json`, `parts.txt` (the autosave's part lines, for
  cmp between builds). `--no-unsaved`, `--no-big`; `--first-s`, `--open-s`
  hold times. Timed against another build with `tools/release/timing_ab.sh`
  (AB_SERVE="--parts-url $PARTS_URL"). On a local export at load 21-31
  (open222, 2026-10-24): first picture 10.3-13.5 s from the open's start and
  fully open 13.5-14.4 s, where m163 took 9.3-31.2 s to a first picture with
  170-316 parts still to come and 58-63 s to open; the same 3,611 part lines.
- `open time probe`: `tools/probe.sh open_time_probe` (a window, on the GPU),
  a measure in `out.txt`: the hotel opened as the library opens it, every
  frame's primitives read; first picture, the open's end, weighed, fully
  open, from the open's start. Copied into another checkout it times that
  build. 1.8 s to the first picture and 3.4 s to fully open, m163 and
  open222 alike (2026-10-24): the desktop reads its parts from disk.
- `library probe`: `tools/probe.sh library_probe` (a window, 1400 x 900). Starts
  `tools/web/serve.py tests/fixtures/library 8901 --library
  tests/fixtures/library` (eight sets, three gallery models, one all rights
  reserved) and points `BRICKWORKS_API` at it. The Open list's row and the
  File menu's; all eight sets with covers, newest first; "dragon" and "106-1";
  Town, Town in the 1980s, small, large by most parts, fewest first. Open on
  106-1 starts a process with `--library=omr-106-1 --new-session` whose
  working model is the set (65 parts) with its credit line; Community shows
  three with pictures, Vehicles, "bench", and Open copies the bench in a
  process with `--copy=LibStubBch` (43 parts, REMIX and CREDIT lines, saved
  as "Stub Park Bench, my version", Main._my_version since d380f50ef). The probe's own model is unchanged. Then 6516-1
  opened in place shows "LDraw model by Chris Böhnke, CC BY 4.0" and "Its
  LDraw page" in Properties, kept in the autosave; an unknown id and no
  connection are each said, as is a store with no library in it. Pictures `shots/library_*.png`. Not in the
  suite (two more copies of the app). `-- --sample=DIR` serves a store's own
  `library/` (libdata's sample) and only takes `library_sample*.png`.
  Passed 47 checks, 0 failures (2026-10-22, 3ffad545). `-- --live` uses no
  stand-in: the real deployment and its store, all 1,575 models with covers,
  and 8466-1 (36 MB, the biggest) found and opened in the probe's window,
  timed: 13.9 s from the press, 1,234 parts, credited (dcf6e538).
- `put a model into this one` (`IntoModel`, `ModelStore.held_from`,
  `Builder._put_carried`, `SourceFile.grafted`): File › Import › Into this
  model… lists the saved models and the examples, a file from this computer
  and the library; the library's cards have Put in this model (licences that
  allow it, `LibraryDialog.MAY_BUILD_ON`); a session's `open_model into=true`
  (name=, library= or link=; x= z= its low corner on the ground, turn=). The
  model comes into the hand whole, as one sub-assembly; a click puts it down.
  Its sub-models, part files and pictures named as the host has a name are
  named anew (`Names.free_name`, against `Assemblies.names_in`, which takes
  every section, carried part file and held part's file of the host, a
  sub-model file's name without its extension too); a section titled as the
  brought model itself is named anew as well (a tower whose top is called
  Tower: "Tower 2", its file name kept), since the model becomes a path's
  first name and would hold itself (`Assemblies.held_twice`), refused as "no
  room there" from 3e431f654 to nightred1230 (`tools/probe.sh ic3_probe
  selfclash`); its author's steps come
  with it, its root in the step it was put down in where the host has steps;
  into a host nobody gave steps, the host first keeps the steps it was shown,
  the baseplate (scenery) planned as no part of them, and the floor's step
  never makes the host one with steps (`Builder._bring_steps`,
  `_brought_stepped`; sk2review2 F1, `SK2R_ONLY=plate tools/probe.sh
  sk2review_probe`); its parts the app cannot show are kept in their sub-model and step
  (`ModelStore._held_put`, kinds `unseen`/`absent`/`awaited`) and move, copy
  and undo with it; its maker is written in its sub-model's header (the
  file's `0 Author:`/`0 !LICENSE`, else the library's or gallery's credit);
  one Undo takes all of it out. Into someone else's file it is grafted: the
  file's own lines kept as the patch leaves them, the brought sections
  appended, one line placing it (`SourceFile.grafted`); where that cannot be
  (a held part of it taken out of it, a step the file has not got) the save
  says the file is written afresh. Up to 2026-11-12 a model brought in lost
  the parts the app could not show, took the host's names, and someone
  else's host lost 181 of 900 lines (imreview, im2review).
- `into model probe`: `tools/probe.sh intomodel_probe` (a window, 1400 x 900)
  and `PROBE_SIZE=1280x720 tools/probe.sh intomodel_probe`. Each way in, as a
  person: the File menu's Import submenu, its list, a click on a clear spot
  of the view, the Undo and Redo keys. Saved and reopened, compared part by
  part with the host and the brought model each opened alone: every host
  part in place, colour, sub-assembly and step, exactly the brought parts at
  one placement in theirs, unshown parts among both; names, makers, no two
  sections under one name; saved and reopened again the same.
- `into model review probes`: `tools/probe.sh imreview_probe`,
  `im2review_probe`, `into_kept_probe` (headless). Two independent reviews and
  the kept-parts cases. imreview's `paste_nested` is paste's, not this
  feature's (a copied nested window put down as a third House).
- `library search`: the Library's search, first under the shelves' buttons,
  edged in `Look.OUTLINE` with a magnifier (`assets/ui/tools/search.svg`) that
  gives way to the field's × once something is typed. Matches a set's name,
  number, theme and designer (`ModelLibrary.search`) or a community model's
  name, designer and tags (the gallery's `q`), within the shelf and filters
  showing; the words go with the person to the other shelf. Asked 0.35 s after
  the last key, at once when emptied. Ctrl+F (Cmd+F) gives it the keys while
  the library shows (`LibraryDialog._input`), Escape clears it and keeps the
  keys (`FocusGuard.CLEAR_ON_ESCAPE`; the dialog leaves that Escape to the
  search, `FocusGuard.clears_on_escape` in `BwDialog._input`: from 12-06 to
  reds20 the Library went with the words still typed), and empty, Escape
  puts the Library away as in any dialog's field, Enter opens the
  first found as its Open does (on the phone layout Enter only asks). Words
  that find nothing are said where the covers were (`_none`), with Clear the
  search, "Any theme, year and size" when a filter is chosen, and the other
  shelf. Named for a screen reader per shelf; the count line and the
  nothing-found line are polite live regions. The library is in
  `FocusGuard.OVER`, so F6 lands on the search and Tab goes on from it.
- `library search probe`: `tools/probe.sh library_search_probe` (a window,
  1400 x 900; serves `tests/fixtures/library` on 8934 or the next free port,
  so it runs beside `library_probe`'s 8901 and beside another run of itself;
  the server dies with the run, `setpriv --pdeathsig`, and probe_watch ends
  what any probe left: reds19's 17 FAILs on pre261 were a dead run's server
  still on 8934). Opened empty, the shelf is exactly what
  `ModelLibrary.search` answers no words; the field above the note, edged as
  the theme filter beside it, magnifier, named. Ctrl+F, "6056" typed key by
  key asked once after the pause, Escape clears and the shelf is as before
  (list, count, page, cards), Escape again puts the Library away and File,
  Library… opens it as it was;
  "house" finds a set and, on Community, Stub Lighthouse; "launch command"
  (theme) and "heidemann" (designer); "town" in Castle says none and "Any
  theme, year and size" brings three back; "zzqx" on both shelves, Clear the
  search; the field's × clicked; "106-1" + Enter before the pause opens a
  window with `--library=omr-106-1` (killed at once); Enter on nothing opens
  nothing; 50 synthetic sets put in the index read page with the words kept.
  `-- --phone` (with `PROBE_SIZE=390x844` for a phone's pictures) runs the
  same in the layout for a finger, where Enter only asks. The desktop run is
  in the suite (`windowed.txt`, a probe once only); the phone run by hand. Pictures `shots/library_search_*.png`. Passed 38 checks
  on the desktop and 37 at 390 x 844 on the phone layout, 0 failures
  (2026-10-29, search334).
- `library on a phone`: in a phone's sheet (`BwPanel.on_phone`) the search
  stands under the shelves' chips and everything under it scrolls as one
  (`LibraryDialog._lay_for_sheet`): the filters, the note, the count, the
  covers at their own height, the pages and the trademark line; what words
  typed find comes to the top of that scroll (`_to_results`), above the
  keyboard. A desk and a tablet keep the filters over the covers' own list.
  `tools/probe.sh library_phone_probe -- --pictures=DIR` (390 x 844 as a
  phone's browser, `tests/fixtures/library` served on 15491), dark then light:
  every control drawn inside the sheet; the first Open scrolled to, whole;
  the keyboard up (338 points), every word above it and "106" finds the van
  with its cover whole under the search; the keyboard away, its Open in sight.
  In the suite (`windowed.txt`, `library_phone`). On pre261 6c5407dd1 the
  trademark line stood under the keys and nothing found showed while typing
  (phone390, 2026-12-09, bench/results/phone390-2026-12-09/before/).
- `library browser flow`: `tools/web/library_flow.mjs`, wired into
  `preview_checks.sh` as `library`. The library and the gallery are played by
  Playwright's route from `tests/fixtures/library`, so a local export and a
  deployment run the same. Tab A's File > Library… (by its keys), eight sets
  with covers, "dragon", Town typed into the theme list, Small; Open on 106-1
  opens tab B at `?new=1&library=omr-106-1` with 65 parts, its credit and the
  Properties link; Community's three with pictures, Open on the bench opens
  tab C at `?new=1&copy=LibStubBch`, copied and credited: saved under the
  name the app gives it (`brickworksShare.copied.made`, "Stub Park Bench, my
  version") with `0 !BRICKWORKS REMIX LibStubBch`, and its card in File ›
  Open (`5b_your_models.png`; m518lib: the check read the link's own name
  and failed every run after d380f50ef renamed copies); A unchanged.
  Pictures at 1400 x 900 and 390 x 844, dark and light (the app has one
  look; only the page around it follows the scheme). Passed 26 checks on a
  local export through `relay_server.mjs --static` (2026-10-22, 3ffad545);
  not yet run against a deployment. `--live` routes nothing: the store's
  whole library (1,575), and 8466-1 opened in a new tab, its download
  counted in MB on the status bar, read on a worker, its 29 hoses built on
  workers (`CustomParts.warm_skins`), and the tab's longest stall measured by
  an interval timer: 3.3 and 4.2 s in two runs, the layout's own frame (said
  first, "Opening 8466-1…"), where it was 11.6 s
  before the hoses were built ahead; then the real gallery's shelf, 7 models
  with their pictures (local export, real store, e62d9c76). Now `--live` also
  holds the open to `--open-ms` (500) of the app's own work, its longest
  frame less its WebGL from tab B's controls until the model is whole and
  drawn, and lists the six longest with what the bar said: base 3,806 and
  3,677 ms (the one frame laying it, then 2.1-2.4 s autosaves after), open110
  333 and 562 ms (A/B by `tools/release/timing_ab.sh`, each build served with
  `serve.py --parts-url "$PARTS_URL"`, 2026-10-22). The interval's gaps still
  read 1-3.4 s after the bar on SwiftShader: the page waiting on its drawing
  of the whole model, not the app's work. The real gallery's check fails on a
  local export (no /api/share there).
- `a model's name, and a new one`: `ModelStore.title` is the model's name — set
  by Save, read from an opened file's first line (a placeholder such as
  "Working model" falls back to the file name, the autosave's to Untitled), and
  written into the autosave, so the app reopens a saved model under its name.
  It wrote "Working model", and the bar took no name from what it opened: the
  owner reloaded a saved, named model and was shown Untitled. The name shows in
  the browser tab and the window title (`Main._show_name`). A click on it takes
  the whole name, so what is typed replaces it (`select_all_on_focus`): it
  put the caret at the end, and "Untitled" typed over came out "UntitledMy
  House" (2026-10-12); `typing_probe` checks the name is what was typed, and
  `simple_switch_probe` that "Harbour" typed replaces the whole name.
  New (Ctrl+N on the
  desktop) begins an empty baseplate, Untitled, with a fresh chat; it asks first
  when the model is not saved as it stands (`has_unsaved_work`: Untitled with
  bricks, or bricks or the app's own lines unlike the saved file's). The app's
  own lines are compared too (`ModelStore._app_lines`, smalls6 item 4): a
  motion kept, a step's look, name or turn, the floor or the page setup,
  each written in no part's line, was nothing to lose, and New started over
  without a word; a step's own lines are compared with the step they are in.
  Undone back to the saved model, or named back by a second edit, it is
  saved again, as a part's edit is. Quit asks nothing for any edit, parts
  too: the working model is kept as it goes. `appedits_probe`, on five.ldr,
  another author's file, hubprogram's arm and 1484-1's doors, by the
  window's commands and over MCP, and Orthanc's question timed. An example as it shipped — the
  first visit's car — is nobody's work: untouched (nothing to undo since it
  opened), New asks nothing; it asked whether to save the car. There was no way to begin another
  model. `project_probe` (headless; puts this machine's autosave back) and
  `tools/web/project_flow.mjs` (types a name, saves, waits until the save and
  the named autosave are in the browser's storage, reloads, reads the tab,
  presses New). On the web the engine titles the page itself as it starts, after
  the restored model was named, so `_tell_page` puts the title back when it has
  drifted. New work begins a new model (`ModelStore.begin`) named for itself:
  the example car taken off for a design (named for its brief, then its own
  title) or a brickified model (its file's name), a design or Brickify on a
  bare Untitled baseplate, and `clear_model` from a session (Untitled). A name
  a saved model has gets a number ("Tower 2"), so new work never saves over it.
  The example kept its name through all of these, and Save saved a tower as the
  example. Clear keeps a person's own name, but not an example's
  (`ModelStore.example`, set by opening one from `res://models/`). New goes
  through `begin` too. `example_name_probe` takes the car off every way there is
  and checks the bar, the store, the window title and the file Save writes.
  A save on the web is in IndexedDB only once the engine's sync has run: 25 to
  52 s at a load of thirty to eighty drawing in software. So the page
  watches for it: the store reports each write with its bytes' SHA-256
  (`_tell_page_wrote`), the shell polls IndexedDB until that path holds those
  very bytes, hashed there (`brickworksWrote`, `brickworksStored`,
  `brickworksUnstored`; by length and time an older copy of the same length
  was taken for the write, pfrev2), or until this tab no longer holds the
  file or holds the store's own bytes (`brickworksFileHeld`, the engine's file
  system asked; phonefeel4), the bar says
  "saving … in this browser" until then and "saved" after, and closing the tab
  with a write on its way asks first (`beforeunload`). The flow checks the page
  sees the save land and that closing mid-save asks.
- `made parts in the file`: a model that uses a part made in the element
  maker carries it as an LDraw `0 FILE bw-….dat` section, and opening one
  builds the part first — see [elements](elements.md). `element_probe` saves
  three, reopens them into a fresh library, and has the Python reader check
  the file.
- `one way to open a model`: the first visit's sample, `--model`, a restore,
  the Open menu and an imported file all open through `ModelStore.open_text`.
  A model below the ground comes up by `lift_for`, worked out before anything
  is placed from the catalogue's bounds of every part, so it is the same lift
  whatever geometry has arrived; parts not yet fetched wait in `store.awaited`
  and are put down as they arrive (`place_awaited`, from `Main._on_part_fetched`),
  never into a world cleared since. Except a part turned off the grid, whose
  box hangs below it where it does not fill it (`Lbm.PartMesh.lowest_at`, read
  off its cover): a car whose wheels are drawn spun on their axles stood on its
  tyres' boxes 8 to 12 LDU up, and every part of 8281's sidecar floated. Where
  such a part's geometry has not arrived (the web, outside the pack) the box
  stands in, and once the last awaited part lands the model comes down to the
  height a desktop opens it at (`ModelStore._settle`), before it is whole and
  saved. And a file another tool wrote (its `Author` not Brickworks) comes down
  by whole cells when it is drawn up in the air, since its origin is that
  tool's: 30285's dinosaur is drawn 21 LDU up, and every part of it floated; one
  this app saved keeps its height. `joints_probe` ("stood on the ground by its
  shape") opens a wheel spun 16 degrees on its axle both ways and with its tyre
  fetched late, and two bricks drawn 76 LDU up, by another tool and by this one.
  A part still on its way, or one the app's own file has that the catalogue
  lacks, is in its copy wherever every change since took it
  (`BrickWorld.held_paths`, carried by `Builder._carry`; `BrickWorld.held_path`,
  which every reader of one goes through, as a step edit changes the placement
  itself):
  `joints_probe` ("a part on its way, or one the catalogue lacks, in its
  sub-model") renames its Sub Engine, and makes a Box round it, before the
  part lands: saved before and after it lands it is in that sub-model, it
  lands beside the rest, and Undo and Redo take it with them; a part the
  catalogue lacks is written in Engine, and in Sub undone. Deleting a copy's
  last parts takes its held ones with it in the same step
  (`ModelStore._held_go_with`, `Assemblies.copies_emptied`, a `held` undo
  through `Builder.held_hook`), so no file keeps the copy for a part on its
  way alone (pccheck HA_5); someone else's file's (`SourceFile.not_shown`,
  and its line's place, `unshown_origins`) go too. Taking a copy apart takes its held ones into the
  one round it, numbered in its steps with the rest and their step's look
  with them (`AuthorSteps.inlined`; hscheck R_own_ungroup). The writer
  tells copies apart by their held parts as well as their bricks
  (`Assemblies.file_frames(figures, held)`, `Assemblies.held_by_path`:
  which parts and colours, not where, since held parts do not follow a
  copy's move), so a copy holding any its master does not is a sub-model of
  its own and none is lost (pc2check A2, H); one holding fewer is the
  master's (`Assemblies._holds_within`), as live writes it, since a held part
  leaves a copy only with the copy (pc3check KP: split, a Pattern's copies
  lost the sub-model's lights). Copy and Paste, Duplicate, and Edit,
  Pattern (the window, the copies a put-down copy repeats, the AI's
  `pattern_parts`: `Pattern.put`, a move per copy) bring a copy's held parts
  into each new copy
  (`Carry.clipboard_held`, `Builder.held_carry`/`held_put`,
  `ModelStore._held_carried`/`_held_put`, keyed by
  `LdrModel.Placement.held_key`), in the paste's undo step (one that landed
  since is taken off and put back as its brick, Builder's `"held"` step's
  `bricks`, and one put back on its way after its part came lands at once,
  `ModelStore._land_arrived`: pc2attack H_r1, H_r2); Duplicate
  brings a lit copy's lines and frame too (live's Q). `lights_probe --
  --review` checks both (`_r_held_pasted`, `_r_duplicated`). Someone else's
  file keeps such a part's line in the copy's section, and the copy with it
  (`SourceFile.patch`).
  A part a
  file carries is built from its carried subparts and primitives as well (see
  [elements](elements.md), `made parts in the library and in files`). There were two ways: the app's own opened
  the sample without lifting it, so on the web a first visit saved the car
  buried to its axles, a reload lifted it a brick, and New said it had changed;
  the store's lifted it and dropped parts still arriving. `project_probe` opens
  every shipped model as a first visit does and checks its lowest occupied cell
  is on the ground; `open_probe` (network) opens them all over the wire.
- `parts asked for before the lay` (`ModelStore.ask_geometry`, `_open_into`):
  Every open asks for the geometry it has not got before anything is laid
  (`ModelStore.ask_geometry` as the file is read, in `open_text_fetched` with
  a job or none, and `PartLibrary.want` of the exact names after the known
  pass in `_open_into`): until askfirst (2026-11-12) only an open with the
  bar's job did, and the viewer of a shared link, start-up's restore,
  open_model link= and Together asked as each part was laid, after a file's
  carried parts' LDraw files and their copies had come
  (`CustomParts.fetch_sources`). A big model opened with a job reads its text
  on a worker while that geometry comes (`_off_frame`'s meanwhile), then lays
  in the file's order. A part whose fetch fails while the model opens is not
  asked again by its lay (`PartLibrary.held_back`, which `mesh_for` respects),
  is held in `awaited` and saved, and is named with the open
  (`ModelStore.lost`, `ModelBar.left_out_words`: "— 2 could not be loaded,
  kept in the file (3008 ×2)"); one that fails after the lay is said by
  `not_coming` as before. `askfirst_probe` drives all four.
- `missing and moved parts on open` (movedparts, 2026-11-15, mvfix the same
  day; `MovedParts`, `ModelStore.moved`, `MovedOffer`, `MovedPartsDialog`):
  `_open_into` lists each number the file says (`MovedParts.said_of`, before
  `_as_placed` resolves it) that the library has as a `~Moved to` stub (its
  chain followed to the end, as `PartLibrary.resolve` does; not listed when
  that end is itself a redirect the library lacks), as a `Part Alias` (the
  part of its shape LDraw counts current, else the one in most sets), or not
  at all, with its count by sub-model. A reference naming one of the file's
  own blocks (sub-models, embedded parts and sources: `MovedParts.own_lines`)
  is never listed nor renamed; a shortcut block the library has no number of
  is a sub-model, so its lines are listed and replaced like any other. The
  app's own files write moved parts by their new numbers, so only aliases and
  missing ones are listed for them. A person's open (`ModelBar.offer_moved`)
  of moved and alias parts shows only the strip over the model (`MovedOffer`
  in `Shell.notices`: "N parts have new numbers in the LDraw library", Update
  all, Review… and Keep as is); a missing part opens the list
  (`MovedPartsDialog`) by itself. A session's, Together's and an undo's open
  show neither. Replace (`ModelStore.replace_moved`) lays nothing again: it
  rewrites the listed source lines (`MovedParts.line_with`: the name's field,
  the folder, extension and case as written, a turned stub's twelve numbers
  composed in float64, a colour stub's colour from the catalogue's
  `moved_colour`; every other byte, tabs and CRLF kept) and swaps alias
  bricks' ids, as one builder entry (a `put` step and remove/add pairs), so
  one Undo is the file byte for byte, Redo the replaced one, and edits made
  before stay undoable below it. Over MCP `open_model` appends the list
  (12 rows, then "and K more"; "N used in M sub-models") and
  `replace_moved=true` replaces in the same call (alone: in the model open
  now). `movedparts_probe` checks 13 OMR files (6056-1, 8198-1, 6990-1 with
  missing parts) against the file read apart, places within 0.01 LDU, the
  attack file (own blocks named as moved numbers, a colour stub), the strip
  and the list, an edit before the replace, MCP and de/fr/es;
  `movedparts_phone_probe` the phone's sheet at 390x844; `mvreview_probe`
  the review's cases (`MVREVIEW_CASES=listing,omr2,editfirst,mcp2,xform`).
- `export a model`: `--model=<in> --out=<out>` opens, re-exports and quits, which
  is also the shortest round-trip proof there is. A session's export, the
  booklet and the parts list are written to Downloads under the model's name
  (a person's press asks where: `save dialog on the desktop`), which a design
  sets, so only the name's last part is used (`Download.give`, `ModelBar`): a
  title with "../" in it wrote outside the folder. `store_probe` names a download
  to climb out and checks it lands inside.

- `seat an old model` (`src/ui/seat_offer.gd`, `src/assembly/seating.gd`): a
  model saved before 2026-10-10 can carry parts drawn inside their footprint a
  tenth of a stud off their studs. Opening one (or the one restored at start)
  says how many, over the top of the model, with one choice: *Seat them on
  their studs*, which moves each as one undoable step, or *Leave them*. A part
  is moved only where undoing exactly the old corner's error puts its studs on
  stud middles. `src/dev/reseat.gd` does the same to files, by the same rule.
  A part whose sockets are the receivers it draws is judged by those, not its
  studs on top (`Seating.off_the_studs`): a moulded horse stands on its hooves,
  and its back's studs are 6 LDU off their grid.
- `open a studio model` (`src/parts/studio_io.gd`, `src/ui/model_file_picker.gd`):
  File, Import → BrickLink Studio model (or Open → From a file) reads Studio's
  `.io`, on the desktop and in a browser (read as bytes). Two files Studio saved
  were opened to learn the format (2.2.1, 2021, locked; 2.25.2, 2025, not
  locked; neither kept, neither ours): a zip holding `model.ldr` (plain LDraw,
  LDraw's colour and part numbers, `0 FILE` sub-models, `0 STEP`, a byte-order
  mark and CRLF), `model2.ldr` (the same model in **BrickLink's** numbers —
  white 1, black 11, tile 3068 — carrying every part's geometry),
  `modelv1.ldr`/`modelv2.ldr` (Studio's own `10`/`11` lines), `.info`
  (`{"version":"2.25.2_1","total_parts":1500,…}`), `thumbnail.png`,
  `errorPartList.err` (`[]`) and `CustomParts/`. Only `model.ldr` is read,
  through the LDraw reader, so no colour needs mapping. It read `model2.ldr`
  first and opened a real set in BrickLink's colour numbers read as LDraw's;
  its fixture had been made by hand with LDraw's numbers in `model2.ldr`. A
  locked zip is opened by hand (Studio's published password, PKWARE's cipher,
  its check byte refusing any other password; then raw deflate wrapped as
  gzip), and so is one locked with WinZip's AES-128 or 256 (`StudioIo._aes`:
  PBKDF2-HMAC-SHA1, AES-CTR on a little-endian counter, its HMAC checked; AE-2
  states no CRC, so it inflates through `StreamPeerGZIP`, whose buffer has to
  hold the whole output or it takes nothing in), which some early Studio
  builds wrote by another reader's account. `io_probe` opens libarchive's own
  AES-256 test file (`libarchive_aes256.zip`, BSD-2, docs/ATTRIBUTION.md) with
  libarchive's password to its stated 6,818 bytes, then `bay_aes.io`. Studio's
  "Untitled Model" first line is no name: the file's name is used. Studio
  names a part it drew itself `bl_<BrickLink number>`; where the library has
  that number it is that part (`ModelStore.studio_part`: bl_5095 is 5095);
  otherwise it comes from the file itself, with its picture (2026-10-14:
  `StudioDecor.carried`, from `model2.ldr`'s flattened copy or `CustomParts/`;
  see [prints](prints.md)), and what still cannot be had is left out and named
  in the status bar — every opened file's missing parts are named so (`open_text`'s
  `missing_ids`). The 2025 set placed 1,498 of 1,501 with three BrickLink-only
  prints named; it now places all 1,501 with the three prints drawn
  (`decor_probe -- --real=`). The 2021 one all 103. Since 2026-10-19 any other
  part the library has not got as one of its own comes from the file too (the
  picker hands `StudioIo.read` the library; `StudioDecor.carried`): a part newer
  than the library, which `model.ldr` names by LDraw's number and `model2.ldr`
  carries by that number or by BrickLink's, found then by the line of
  `model2.ldr` that puts a part where `model.ldr`'s line does
  (`StudioDecor.bricklink_names`; lines that do not match map nothing). Its
  colours are BrickLink's there and come out LDraw's (`_colour`, through
  `colors.json`'s `bricklink`). `whole_2025.io` (a `bl_` print, a Part Designer
  decal, `3070bpr9104` carried as BrickLink's `3070bpb9104`, and `65999`) placed
  4 of 6 before and 6 of 6 since, each print drawn, BrickLink's black (11) as
  LDraw's 0 and not light turquoise; saved as `.mpd` it carries all four, and
  opens whole into a library that has never seen them (`io_probe`, and
  `io_flow.mjs`'s last step in a browser, `4_whole.png`). `bay_2025.io`'s Part
  Designer part (a `1 16 … 3001.dat` in `CustomParts/parts/`) is built where the
  checkout has the LDraw library, and on the web and in a desktop download
  from `3001.dat` fetched (`carried parts fetched`; `io_flow.mjs` in a browser,
  the package smoke's `carried_offline`); named as left out with why where it
  cannot be had: `io_probe` expects whichever this checkout can do (and
  `carried_fetch_probe` the fetch).
  `tests/fixtures/studio/make_fixtures.py` makes `bay_2025.io` and
  `bay_2021.io` (locked by the system's `zip -P`) in those two shapes, and
  `bay_aes.io`, with `model2.ldr` in BrickLink's numbers so reading the wrong
  member fails, and `whole_2025.io` (`make_fixtures.py whole`). A damaged member makes Godot print `ERROR: Condition "err !=
  1"` from its inflater: expected in `io_probe`'s refusals, not a failure.
- `save as a studio model` (`src/ui/exports.gd` `studio_io`, `StudioIo.pack`):
  File, Export → BrickLink Studio model (.io) writes `<name>.io`, named as Save as
  names it, case and spaces kept ("Kingfisher Lock, my version.io", never
  "kingfisher_lock,_my_version.io": uxaudit14 #10, cadfixb_probe; io_flow's
  export named as its tab names it, "bay_2025.io" for bay_2025.io since a
  file goes by its file's name (c360f340f), and the Studio file opened as
  "Bay Window, my version.io" exported as that .io and that .mpd; cadfixb_probe also opens the orrery's .io again at 1024 in a tab of its
  own and fails on any error the engine logs, and `io_again_flow.mjs` (local) does
  it in a browser, where uxaudit14 saw one "String formatting error"), as is File, Export → LDraw model (`ModelBar.export_now`) (downloaded in
  a browser, where the person chooses on the desktop: `SaveTo`): `model.ldr` (the model's LDraw with
  its build order, CRLF), `.info` (`total_parts`, and the version of the older
  Studio read, 2.2.1), `errorPartList.err` and an 800 x 600 thumbnail drawn by
  `Picture` (none in a headless run), deflated, not locked, as Studio 2.25
  writes its own. The zip is built in memory (Godot's ZIPPacker writes only to
  a path); deflate and CRC come from Godot's gzip. **Not seen opening in
  Studio** — there is no Studio on this machine — so nothing of Studio's own
  (`model2.ldr`, `modelv2.ldr`) is guessed at; `model.ldr` is standard LDraw,
  which Studio's own LDraw import reads. `io_probe` checks Godot's zip reader
  and the system's `unzip -t` open it, and the round trip: the castle out to
  .io and back is the same parts, colours, places and sub-models, the .io
  carrying its LDraw and 510 steps exactly. That claim was the zip's: what
  went in came out. The steps were lost on either side of it — dropped on
  open, worked out afresh on save — so a Studio model's steps never reached
  the file. `io_probe` now opens `gatehouse_2025.io` (made by
  `make_fixtures.py` from `tests/fixtures/steps/gatehouse.mpd`) and the
  `.mpd`, saves, packs as .io, reads and opens again, and compares every
  sub-model's steps with the author's.
- `3d model export` (`src/parts/mesh_export.gd`, `Exports.model_3d` and
  `ask_model_3d` in `src/ui/exports.gd`; File, Export → 3D model (.glb, .gltf,
  .obj, .stl, .3mf)…, and `export_model` format `glb`/`gltf`/`obj`/`stl`/`3mf`
  over MCP; the 3MF is `src/parts/mesh_3mf.gd`, below):
  a dialog with GLB chosen (or the format chosen last) and a line on what each
  is for and, for OBJ and STL, the cap and this model's triangles; Export
  writes it with the Working bar and Cancel. Real size: glTF and OBJ in
  metres with +Y up, STL in millimetres with +Z up for a slicer. **glTF is
  written by hand, not by `GLTFDocument.append_from_scene`**: measured on
  4.7.2 it writes a mesh for every `MeshInstance3D` (a thousand instances of
  one box came out as a thousand meshes), a `MultiMesh` comes out in one
  colour, and an `ImporterMeshInstance3D` not at all, all in one call no
  frame can be given back from. Here each shape is written once, a mesh is a
  shape in a colour sharing its data (glTF's own instancing, read the same by
  Blender, three.js and Godot), every part is a node (its matrix; extras
  `ldraw_part`, `ldraw_colour`) under a node per sub-model
  (`Assemblies.path_of`), and colours are `MeshExport.material_for`'s
  `StandardMaterial3D` (colors.json's colour turned linear, a see-through
  colour's alpha with `BLEND`, roughness and metallic from the finish as the
  plastic shader has them, `doubleSided` for a two-sided surface). OBJ writes
  every part as an object with its own vertices and an MTL (Kd, d, Pr, Pm,
  Ns); STL is binary (a fifth of text's size), one mesh of every part's
  triangles. In a browser it is a download, an OBJ and its MTL as one zip
  deflated a slice at a time (`MeshExport.zip`, `StudioIo.zip` taking a
  member already deflated); on the desktop it goes where the person chooses
  (`SaveTo`), an OBJ's MTL beside it under its name. A part with
  no shape here (on the web, one still arriving) is left out and named. Caps
  (`MeshExport.most_triangles`), as OBJ and STL cannot share a shape: OBJ
  1,000,000 triangles (about 106 bytes a triangle, held twice over while a
  browser zips it, in a tab whose heap stops at 2 GB), STL 3,000,000.
  Measured 2026-10-13 headless on this box at load 16, every slice timed
  (`mesh_export_probe -- --orthanc`): Orthanc (9,429 parts, 2,575,061
  triangles, 101 shapes) as GLB 0.4 s, 4.7 MB, 221 meshes, no frame held
  past 63 ms; as .gltf 0.5 s, 5.5 MB, 114 ms; as STL 2.5 s, 123 MB, 187 ms,
  which is the one 123 MB buffer being had at all; as OBJ, past its cap by
  the probe, 22.9 s and 273 MB with the process at 987 MB. The castle's 1.59
  million triangles as OBJ: 8.9 s, 162 MB. What held frames before they
  were sliced: `JSON.stringify` of Orthanc's whole document (300 ms; each
  node is now its JSON as it is made), a loop turning a baseplate's 100,000
  triangles round (`indices.reverse()` does it natively), and a big shape's
  OBJ lines or STL corners written in one go. In three.js (r182, Chromium on
  SwiftShader) the car's GLB, .gltf, OBJ and STL, the castle's GLB and STL
  and Orthanc's GLB all load with no error and look like the model: the
  same triangles, colours, see-through glass, standing up. STL closed
  volumes: 54 of the car's 61 parts are closed, and the other 7 have gaps in
  LDraw's own geometry (4600 is open underneath by 0.8 mm, 3829c01 by
  1.6 mm), written as LDraw draws them, for a slicer to mend; the probe
  checks the file adds no gap the part does not have.
- `print3mf probe` and `3mf strict reader` (APP_UX6 #18; `src/parts/mesh_3mf.gd`
  `Mesh3mf`, through `MeshExport.write`'s "3mf"; `tools/print3mf/check_3mf.py`
  with the core's own XSD `tools/print3mf/3mf_core.xsd`): the model as a 3MF
  for a printer that prints in several colours. One object (a mesh, type
  model) for each colour a part is placed in, named for it, its `pid`/`pindex`
  a base material whose `displaycolor` is `PartLibrary.color`'s RGB (a
  see-through colour's alpha after it); each object a build item whose
  transform moves the model's box to the bed's corner (the positive octant,
  lowest point on the bed); millimetres, Z up (`MeshExport.Z_UP`). A part's
  surface in its own colour goes to its placed colour's object; a moulded-
  colour surface that closes on itself (`Mesh3mf.solid`: a tenth of its edges
  open at most, its vector area under 5% of its area; 3829c01's wheel) to its
  own colour's; any other (a print) stays on the body, each triangle naming
  its colour (`pid`, `p1`). Places welded within a part at 1/64 LDU, repeated
  corners dropped; a part placed mirrored turned back; two-sided (non-BFC)
  triangles turned out (`Mesh3mf._face_out`: across shared edges from the
  certified ones, then each unreached shell by its volume about the part's
  middle). Capped at 1,000,000 triangles like OBJ. Each piece is then closed
  (APP_UX7 #12 print3mf2; `src/parts/closed_mesh.gd`, preloaded by
  `Mesh3mf._piece`, `Mesh3mf.close_up` to turn it off): T-junctions split
  exactly (open edges grouped by line, whole 1/64 LDU), near ones within
  0.1 LDU; a triangle lying on another sharing its edge dropped; round an
  edge of more than two triangles each solid wedge's two sides paired; a
  planar loop whose cap would lie on the part's own face (a stud's foot, a
  tube's top) cut into that face, kept only when the remade faces cover the
  old less the loops exactly; any other loop capped (loops in a plane
  together, a ring for a tube; else the least-area span, else a fan); a
  vertex where solids touch at a point given a copy per fan. So lib3mf's
  `IsManifoldAndOriented` holds for every object and every edge has two
  triangles going opposite ways (the core's 4.1): the car's 7 objects and
  the print, mirror and no-front case's 3, where as drawn none are; 297 of
  300 random library parts close whole in the Python prototype the
  GDScript follows (`bench/results/print3mf2-2026-11-08/`). **Check:**
  `tools/probe.sh print3mf_probe` (headless, a few minutes, of which the
  reader is most; needs `uvx` and, once, the network for lib3mf 2.5.0,
  xmlschema 4.3.2 and numpy 2.5.4, kept in uv's cache). The reader alone:
  `uvx --with lib3mf==2.5.0 --with xmlschema==4.3.2 --with numpy==2.5.4
  python3 -I tools/print3mf/check_3mf.py FILE.3mf` prints a JSON report and
  exits 1 on any error; each object's `manifold_and_oriented` (lib3mf's) and
  `edges_not_two`/`edges_one_way` (by vertex index) say whether it is closed.
  Its winding test (three tilted rays from 1 µm in
  front of each triangle and three from behind, the positive fill rule
  against the triangle's own shell): facing in when empty behind and filled
  or below nought in front; internal when filled both sides (LDraw's shapes
  overlapping, solid whichever way they face). On 150 random BFC-certified
  library parts 0.15% of triangles read as facing in (open or overlapping
  shapes the rays cannot judge) and 92.5% once turned inside out, so a
  model's count is 0 only when it is right; the car's is 0, with 12
  internal. See `bench/results/print3mf-2026-11-07/`.
- `open an ldd model` (`src/parts/ldd_lxf.gd`, `src/ui/model_file_picker.gd`):
  File, Import → LEGO Digital Designer model, or Open → From a file, reads
  LDD's `.lxf` (a zip around LXFML; the zip is read by `StudioIo`'s reader) or
  a bare `.lxfml`, on the desktop and in a browser. Each part's design number,
  material and bone are turned into an LDraw line by `assets/ldraw/ldd.json`,
  which `tools/ldd_map.py` derives from the community's `ldraw.xml`
  (`tools/fetch_data.sh` fetches it; docs/ATTRIBUTION.md): M = R r⁻¹, LDraw's
  matrix A M A and position 25 A (T − M t), A = diag(1, −1, −1) — the sum
  lxf2ldr and LeoCAD do. A part the table cannot place is left out, named in
  a comment in the LDraw text and in what the status bar says ("2 LDD parts
  with no LDraw match left out (999999 ×2)"); a colour it has no match for
  is light bluish grey, and said. `src/dev/lxf_probe.gd` opens
  `src/dev/fixtures/49311_test.lxf`, saved by LDD 4.3 (sttng/LDD, MIT), and
  checks every part where LDD put it — plate on the ground, courses a brick
  apart, every brick on the plate's studs, four positions worked by hand —
  then writes the house and the castle as LDD would and reads them back to
  the same placements, all 2,438 of the castle's that LDD has numbers for.
- `picture of the model` (`src/ui/picture.gd`, File, Export → Picture): the model
  alone — no baseplate unless it is part of the model, no ghost, outline or grid
  — from the view's direction, framed to
  fill a 2400 x 1600 PNG on a clear background, drawn by a SubViewport looking at
  the same world with a copy of the scene's environment that clears instead of
  drawing the sky. Downloaded in a browser, written where the person chooses
  on the desktop (`SaveTo`).
  Framed on what is drawn (`Picture._frame`): every part's box corners, seen
  from an eye as far back as a ball round the model needs, and the lens
  shifted and narrowed so they sit in the middle and fill 90% of the narrower
  way. The share card and the Studio thumbnail are the same picture at other
  sizes. `centring_probe` measures all three, with either column folded. In a
  browser, `share_flow.mjs` on a local export (2026-10-13) got a card
  (`og_image.png`) with the car's middle 0.0% off the picture's, filling 88%.
  The link's picture (the og:image, 1200 x 630; uxfixZ, uxaudit10 de1024_34)
  is that picture on the studio's warm ground with a soft shadow round the
  model's foot (`Picture.card_of`: its lowest pixels softened and dropped);
  a model's Hero is cut round the model's own pixels to fill it the same way,
  5% room round it (`Picture.cut_to_model`: it was the house small in a
  white field), and
  Share's own picture at its top is that very picture. The link's turning clip
  turns on the same warm ground (`web/turntable-clip.js` BACKDROP).
  `src/dev/share_card_probe.gd`: a house, the car, the tower and a flat mosaic,
  each card and Hero card filling 80%+ the way its shape lets it.
- `each sub-model as its own file` (`src/parts/submodel_file.gd`, `Exports.submodel`
  and `each_submodel` in `src/ui/exports.gd`, the model tree's row menu in
  `src/ui/outliner.gd`; APP_UX7 #19): a right click on a sub-model's row in the
  model tree, Export “NAME” as its own file…, writes that sub-model with its own
  sub-models and steps (a plain .ldr, an .mpd when it has sub-models); on the
  model's row, Export each sub-model (.zip)…, and File, Export, Each sub-model as
  its own file (.zip), write one file a sub-model, each definition once, in
  NAME_submodels.zip. Over MCP `export_model format=ldraw submodels=true`, or
  `submodel=NAME` (the row's name, "Wing (copy 2)", or a path). Each file is
  cut from the text File, Export, LDraw model writes, never written again: its
  section and every section it places, line for line, with the model's own
  AUTHORED_STEPS or WORKED_STEPS line put in after its author, so an author's
  steps stay the author's when it is opened alone. A copy built in its parent's
  steps (the castle's towers, `AuthorSteps.IN_PARENT`) has no section: its file
  is its lines out of the parent's, a step for each of the parent's steps it is
  in, in the parent's coordinates. Each file's name is made safe by one rule
  (`SubmodelFile._safe_name`; a FILE line's name by `file_name`, what follows
  its last / or \, a folder there): no control characters, marks that turn
  the text (`SubmodelFile.TURNS`: "x", U+202E, "exe.ldr" showed as
  "xrdl.exe") or `<>:"|?*`, a / or \ in a title a "_" (a title's, never a
  folder's), no dots or spaces at its ends, nor a character that draws
  nothing first (`UNSEEN`) or a joiner last (`LOOSE_ENDS`), a title of
  nothing to see named "model" (a sub-model "submodel"), Windows' device
  names given a "_" looked for in the whole name with its tail (CON is
  con_.mpd, con_instructions.html no device's; CONIN$ and CONOUT$ too), at
  most 200 UTF-8 bytes cut between two characters as a reader sees them
  (TextServer's grapheme breaks: が as か and its mark, é as e and its
  accent, a family of faces kept whole); two names one to a disk or an
  unzip (case aside, once each letter is its canonical decomposition:
  "Café" as one letter and as e and its accent, `SubmodelFile._one_key`
  with `src/parts/canonical_forms.gd`, written by
  `tools/canonical_forms.py`) are a name and its "_2", as libarchive's
  unzips and a macOS disk take them as one; Cafe and Café, Ma, Má and Mạ,
  かっこう and がっこう stay apart (se4check); the zip flags its
  names UTF-8 (`StudioIo.UTF8_NAMES`, every zip the app writes). The same rule
  names every file the app writes after a title (`SubmodelFile.titled`: the
  zip itself, File, Export's made from the model, a picture, a render, the
  instructions and their PDF, a parts list), and as the title is written, case
  and spaces kept, where a person names it (`SubmodelFile.named`: Save as's
  suggestion, the model's own .io and LDraw exports, the sticker sheet; "AC/DC" is AC_DC.mpd, which was DC.mpd): "My:
  Castle?" was my:_castle?_submodels.zip, and a title 300 letters long a name
  of 314 bytes no file system takes (se3check). The share page's downloads
  keep their own rule (`fileName` in `api/share.js`): its words joined by
  hyphens, letters and numbers in any script (がっこう, which was "model"),
  sent in `filename*` with an ASCII `filename` beside it (`attachment`), a
  Windows device's "_" looked for in the whole name (con_.mpd, con-v2.mpd;
  `tests/test_download_names.py`). A reference's
  section is the one of its name, as the app and LDView read it (`sub-file
  names` above: "dup.ldr" and "sub\dup.ldr" are two, of two blocks of one
  name the first), `LdrModel.files`, `SubModel.span`,
  `SubmodelFile._sections_of`, in the whole file's order, so each file reads
  as the whole does. The row menu is File, Export's: greyed
  where `Shell.can` refuses (shared to look at, still being laid); a finger
  held still on a row (`FlingScroll.HOLD_MS`) opens it beside the finger
  (`TouchSizing.popup_beside`): on a phone or a tablet at the size it has once
  sized for a finger, above the finger or below it, never over it; its lift
  chooses nothing, slid onto an item or not, and a tap chooses
  (`TouchSizing.chosen`).
  **Check:** `tools/probe.sh subexport_probe -- --shots=DIR` (signs in a
  throwaway account: needs .env; saves a model, so through probe.sh): first a
  line for each of sereview's findings (F1-F7: odd names, copies titled
  `..\..\evil`, the UTF-8 flag in both headers and in All my models' zip, FILE
  twins by folder and 345-1's House opened alone and read by LDraw's own rule, the menu's gates, a finger's
  hold, both flags refused; `--cases-only` runs those alone); then 7140-1, the
  castle and the castle with its steps its own; each file's sections against
  the whole file's, line for line; each opened alone to the same parts within
  0.001 LDU, colours, tree (by shape: a file alone numbers its copies from 1,
  or as its COPY lines say, where the whole model numbers them across it) and
  an author's steps; a copy titled `..\..\evil` keeps that title line, its
  names (zip entry, Name line) are evil.ldr; the whole model's file the
  same to the byte before and after; the tree's menu pictured at 1400 x 900 and
  1280 x 720; se3check's lines (2-5: Café two ways, the marks that turn text,
  CONIN$ and CONOUT$, "My: Castle?" and a 300-letter title through every export
  over MCP); se4check's lines (1-8: Save as and the sticker sheet keep a title
  whole, the keyboard chooses from a menu a hold left open, the zip's twins only
  where a disk sees one name, a Ctrl-click on a row on a Mac, titles of nothing
  to see, the cut between characters, CON's tail, the tree filled as its panel
  opens). F5 on a phone and a tablet: `tools/probe.sh subexport_phone_probe`
  (390 x 844) and `subexport_tablet_probe` (1180 x 820), F5 alone there and a
  right click's menu beside the pointer.
- `parts lists for shops` (`src/assembly/shop_lists.gd`, File, Export → BrickLink
  wanted list / Rebrickable parts list / LEGO® Pick a Brick list, and the same
  three buttons on the parts list): BrickLink's wanted-list XML (item, its
  colour number, quantity, and the parts list's choices beside its BrickLink
  button: CONDITION N or U, WANTEDLISTID, NOTIFY Y, each left out when it asks
  nothing, kept in ShellPrefs `bricklink_*` for File, Export too), Rebrickable's
  `Part,Color,Quantity` CSV, and LEGO's Pick a Brick `elementId,quantity` CSV
  (`ShopLists.pick_a_brick`, CRLF as LEGO's template, 400 lines a file:
  NAME_pickabrick_1.csv, _2.csv beside the one chosen, one .zip on the web;
  999 of an element at most; the lots with no element number named on the
  status line and in the parts list's note). `export_model format=pickabrick`
  and `format=bricklink condition= wanted_list= notify=` over MCP.
  **Check:** `tools/probe.sh picklist_probe` (the car's list against its
  Inventory, 450 lots as 400 + 50, the XML's every tag against BrickLink's
  help, helpID=207, kept in `bench/results/picklist-2026-11-05/`), plus
  `inventory_probe` for the lists' numbers. Nothing is uploaded. The
  BrickLink colour numbers are colors.json's `bricklink`, 197 colours from
  `tools/bricklink_colours.py` (see [parts](parts.md)); a lot in any other
  colour, or a made part, is left off and the status bar says how many and names
  the colours ("BrickLink has no number for Pearl Red"). Parts go out under each
  shop's own number where LDraw's `!KEYWORDS` record one
  (`PartLibrary.shop_part`, `Inventory.Lot.bricklink_id` / `rebrickable_id`:
  3069b is BrickLink's 3069, 3711 Rebrickable's 3711a), else LDraw's, less a
  formed shape's `-f1`.
- `direct colours in every writer` (2026-11-07, directcolour): LDraw's direct
  colour, `0x2RRGGBB` (`LdrModel.is_direct_colour`), is its own RGB everywhere
  a colour code becomes a colour, through one helper, `LdrModel.direct_rgb`:
  `PartLibrary.color` gives it as `PartLibrary.direct_color` (opaque plain
  plastic named by its hex, "#FF0000", no shop or palette number), so the 3D view,
  its pictures, the booklet, the parts list, the viewer's scene
  (`ModelScene`) and Export's GLB, glTF and OBJ (MTL name `rgb_FF0000`: a "#"
  may open a comment there) have it; `ModelThumbnail` takes `direct_rgb`
  itself, as it names no `PartLibrary`; the site's `api/_parts.js` names and
  colours it by `api/_colours.js` `directOf`. Only 0x2 is read: LDraw 0.27's
  0x3 to 0x7 forms are refused as unreadable (`LdrModel._colour`), so no
  direct colour is ever see-through. No shop sells one, so a shop list orders
  the part in the nearest colour still made
  (`PartLibrary.catalogue_nearest`: CIEDE2000 over `stand_in_codes`, LDConfig's
  solid section, opaque, own plain colour, a BrickLink number, `current`;
  `Inventory.Lot.stand_in*`) and says so: BrickLink's XML item carries a
  `REMARKS`, every list's result a `stand_ins` the status line reads out
  (`ShopLists.stand_in_words`), a Pick a Brick lot whose stand-in has no
  element named as before. The site's lists choose by the same rule
  (`api/_parts.js standIn`, the table's `stand_ins`). The lot's own element
  and numbers stay empty. **Check:** `tools/probe.sh direct_colour_probe`
  (headless, about a minute; red on pre261 at 57cdee7c, green after: see
  `bench/results/directcolour-2026-11-07/`).
- `a second open goes to the window up` (`src/parts/desk_handoff.gd`; deskfiles,
  2026-12-15, desktopwalk fault 5: with the app open each double-click or
  brickworks: link cold-started another copy, 25-30 s on its splash). A
  desktop start given a file or a link (not --new-session, --session=, a
  driven run, --model, headless or --script) hands it, in Main._ready right
  after --about and before it holds a session or marks itself running, to a
  studio window up: a session held by a live process whose `inbox/listener`
  holds that process's id, the one whose `front` was touched last (focus in).
  The request is renamed into `sessions/ID/inbox/` whole; the start waits up to
  5 s for the window to rename it away, then quits; untaken, it renames it back
  and opens it itself. The window's own thread (`DeskHandoff._take_loop`,
  started by `listen`, stopped in Main._exit_tree) takes each request within
  100 ms whatever a frame is doing, says `taken from another start…` in the
  log, and the main loop opens it at its next frame (Main._watch_other_tabs,
  `_take_handed`); taken between frames, a request waited out the frame, and
  with no GPU a model's first frame held the main loop 24 s while Mesa's
  software Vulkan compiled its pipelines, so Ubuntu's runner started a second
  window (deblaunch, real systems 0.20.1). A window whose main loop has not
  asked (`taken`) for 60 s (`ALIVE_MS`) is hung and takes nothing. It opens
  a file as a drop (a tab, bound to the file), a library link
  through `_maybe_open_library`, /m/ID and /app?copy=ID through
  `_open_shared_in_tab` (a tab, credited as a copy), a page in the browser.
  The viewer's Open in Brickworks hands its copy over too. On Linux the
  packages' launcher (the .deb's /usr/bin/brickworks and the AppImage's
  AppRun, `tools/release.py` `launcher`/`HAND_OFF_SH`) hands the one argument
  over in sh before the engine starts its window, which took 31 s of a
  windowed start's 37 on the box (the app's own hand-off comes after it); the
  window reads `{"arg"}` as its command line (`DeskHandoff.of_argument`) and
  says `opened from another start (its launcher): PATH` in its log (a start's
  own hand-off: no "(its launcher)").
  The desktop viewer a link opens closes on Ctrl+Q (`Shell.LOOKING` has
  quit) and makes no `sessions/probe` folder (`TabSession.viewing`;
  deskreopen, desktopwalk2 L3). It takes no hand-off (deskpolish, L3's rest:
  a double-click with only a viewer up started a whole studio stacked over
  it, and both stayed): a viewer cannot open a file, so one it took it held
  while a studio started, and two independent reviews of that design found
  files lost in the holding. So the start given the file opens it as with
  nothing up (the session the person left, the file beside its work), and
  once it listens (Main._ready, after `DeskHandoff.listen`) asks each viewer
  up to give way (`DeskHandoff.viewers_leave`: a `leave` file in
  `viewers/<pid>/`); the viewer sees it within a second
  (`Main._watch_other_tabs`, `gave_way`) and goes, as its Open in Brickworks
  leaves for the studio. A studio started from the menu asks nothing. A
  viewer says it is up in `viewers/<pid>/held/pid` (`mark_viewer`, said again
  every minute by `still_here`), never a session, so no plain start takes it
  for the person's; a closing viewer takes its folder away (`stop`), and a
  killed one's is skipped and cleared by its name's process.
  **Check:** `tools/probe.sh viewer_handoff_probe` (headless: mark, nothing,
  leave, clear); `tools/probe.sh handoff_probe` (headless, about two minutes:
  file, launcher, held (a request taken while the main loop is held 3 s),
  none, hung (main loop stopped, `DeskHandoff.alive_for`), page, shared);
  `tests/test_launcher_handoff.py` (the sh against a played window); the
  .deb's smoke `double_click_linux`, drawn with no GPU as the runner draws
  (`windowed(software=True)`: Mesa's lavapipe, outside the GPU lease; on the
  GPU it passed while the runner failed): one window; the second handed over within `HANDED_IN_S` (5 s, the
  start's own wait) and its parts on screen within `LOADED_IN_S` (90 s, drawn with no GPU: 27-35 s here under load)
  after, each bound on its own (`handed_bounds`; one bound of 8 s for both
  failed Ubuntu's runner at 9.5 s, most of it the load, deskreds); through
  the entry's `Exec=brickworks %u`, which on the PATH is the package's
  /usr/bin/brickworks launcher, the window's log saying "(its launcher)".
- `a desktop file opened is the file saved` (`src/ui/model_bar.gd` `bind_file`,
  `_on_save`, `_save_where`, `_save_beside`; deskfiles, 2026-12-15, desktopwalk
  faults 1, 4 and 7: Ctrl+S on a double-clicked Red car.ldr wrote a "Car.ldr"
  into ~/.local/share/godot/app_userdata/Brickworks/models and never the file).
  On the desktop a model opened from a path (given at the start,
  `Main._open_given`; a drop, `open_dropped`; From a file, the picker's
  `last_path`) is called as its file is (`ModelBar.file_title`, through
  `ModelStore.open_text_fetched`'s `called`; the file's first line stays its
  own, no TITLE meta written) and bound to it (`disk`); Save writes it through
  the binding's gate and the status line says `wrote <path>`, the home folder
  as `~` on Linux and macOS (`SaveTo.said`; `SaveTo.names` still offers Show
  in folder for it; desktopwalk2 L5), and each package's README.txt says
  models are saved where you choose, Documents/Brickworks at first
  (`release.readme`, tests/test_release.py). A saved model of
  the app's with that name is another's: left alone, no name question
  (`ModelStore.saved_to_file`). A Studio .io or LDD .lxf is never written over:
  Save opens the Save dialog beside it on NAME.ldr/.mpd and binds that. A
  model in no file (`disk` null) asks where on its first Save
  (`ModelBar.asks_where`: not under --script unless `where_asked`), the dialog
  in `SaveTo.models_folder()` (the last model's folder, `model_folder`, else
  Documents/Brickworks, made). Each tab's binding is kept in tabs.json
  (`disk`), and a start brings a bound tab back under the name the tab had,
  never its first line's or its journal's id; one opened and never changed
  (no work kept) is read from its file (`Main.restore_tabs`, `_load_journal`;
  deskreopen, desktopwalk2 L2). A model bound to a file is never kept by a
  name of the studio's (`Main.keep_wanted`: "My first house.ldr" became "My
  first house 2"). **Check:** `tools/probe.sh desk_files_probe` (headless,
  about two minutes, eight cases; `cancelled`: an .io's Save as LDraw
  cancelled leaves the tab as it was, and its journal brings it back called
  Harbour bay) and `tools/release/reopen_check.py` (release.md). A tab brought
  back whose work is its file byte for byte (or the text an open of it reads)
  is that file as opened again, with no unsaved dot
  (`ModelStore.opened_again_from`); unsaved changes keep the dot:
  `tools/probe.sh restore_dot_probe` (headless, a minute: unchanged, changed;
  on 955a764 the unchanged case fails). The name the open made of the file's
  name ("Red car") is said by no write while the model is bound to that file
  (`ModelStore._metas_asked`: its Save and its tab's autosave and journal, so
  an unedited one is the file byte for byte), and is said on a TITLE line in
  the app's own copy (`save_as` into `user://models/`, `kept_apart`) and by a
  model bound to no file (keepA), never in a file given back. On the web
  too every file picked, dropped or handed that is kept as it is (a
  SourceFile: not one headed "Author: Brickworks", written whole) is called
  as its file is (`_open_file_text`'s `called`, `SourceFile.file_name`;
  filename, APP_UX15 F1: two OMR files headed "0 main" were "main" and "main
  2"), and every Export (File › Export, each sub-model, a Studio .io) writes
  a model that still goes by its file's name with what the file says itself,
  read at its open (`SourceFile.file_says`, `ModelStore.title_given`): no
  line the file had goes and none of the app's comes. 10283-1.mpd comes back
  10283-1.mpd, byte for byte, after a reload or a restart too (`journal_said`'s
  `file_name` and `file_says`, read back in `_restored`), and so does its
  kept copy opened again, from File › Open, Welcome back, a cloud copy or a
  start through the saved model: the app's own copy says which file it is on
  a line written there alone (`FROM_FILE_META`, `kept_apart`, renamed since or
  not) and taken out of every file given back. Only an open given no file
  name of the person's reads it (`SourceFile.kept_copy`): that copy opened as
  a file (an All my models zip) goes by its own name and keeps both lines;
  kept, its own FROM_FILE line goes in the app's as "had" and back in its
  place in every file given back from that copy (`SourceFile.own_from_file`,
  the journal's `file_had`; filename_probe's wagonkept: up to wholewrite
  (#457) wagon.ldr kept and exported from its copy lost that line). A file's name is kept by that name or not at all
  (`KeepByName.keepable`: no "10283-1 2", no "My build" for Untitled.ldr).
  Two tabs of one name are told apart in the tab's label alone
  (`Main._title_of`). **Check:** `tools/probe.sh filename_probe` (headless,
  about fifteen minutes under load; `--filename-files=` the round's seven
  files, `--filename-out=` the exports for tripdiff.py; on da08366c6 20
  checks fail: "main", "main 2", the TITLE line; on c360f340f the review's:
  a kept copy reopened, a TITLE line taken out, Untitled.ldr, the sub-model
  and .io exports, a restart; on e96532b3c the recheck's: the kept copy
  opened from a zip as 10179-1.ldr and falcon.ldr, a kept model renamed,
  Saved, reopened and named back). A bound tab brought back takes its tab's name
  as that name (`ModelStore.called_as_bound`). A file of the person's is kept
  as its file (SourceFile) whoever wrote it: given or picked on the desktop
  (`_open_into`'s `called`), and its tab's work a start brings back bound
  (`restore_fetched(file)` from `Main._home_file_left`, `restore_journal(...,
  file)`); only the app's own models (its models folder, the examples, the
  guide's house) are written whole. Up to deskfloor a file headed "Author:
  Brickworks" (Lighthouse.ldr) was taken for the app's own and written whole
  into its tab's work, its floor said, and came back with the dot. A tab 0.20.5
  kept so is the file as opened when it is the same model line for line but for
  the parts' order between two other lines and, only in such a reordered whole
  write, the floor line the open lays unsaid (by LdrModel's author)
  (`ModelStore.same_model`), and is read from the file: a floor said in a patch
  is the person's, even the floor new models start on (floorrev F1, F2).
  **Check:** `tools/probe.sh desk_reopen_probe` (headless, about three minutes:
  home, beside, floor, update, saves, lhsaves, page, bundled, floorpref,
  authorsplit; `--bytes=DIR` keeps each Save's bytes and the floor case's kept
  work; on 0d8736275 home and beside fail, deskname; on 1cfc4e189 floor and
  lhsaves fail, and update; on 81e38d7be floorpref and authorsplit fail), and
  reopen_check.py's case 8.
- `save dialog on the desktop` (`src/ui/save_to.gd` `SaveTo.ask`; 2026-10-23,
  walk180 found .io and Instructions written straight into ~/Downloads with no
  dialog): on the desktop every File, Export (LDraw, Studio .io, 3D, picture,
  both shop lists, All my models), Instructions (the toolbar's, Build's, a
  section's, Brickify's), the parts list's CSV, the collection's wanted lists,
  a section's lists and File, Save as open the platform's Save dialog
  (`FileDialog.use_native_dialog`: the desktop portal's on Linux, NSSavePanel
  on macOS, IFileSaveDialog on Windows; Godot's own where there is no portal)
  in the folder the last file went to (`ShellPrefs` `save_folder`) or
  Documents, with the model's name; each asks before writing over a file.
  Then the status bar says `wrote <path>` with Show in folder beside it, held
  20 s (`StatusBar.show_folder`, `SaveTo.wrote`). Cancel writes and says
  nothing. Instructions asks for a PDF first (`NAME_instructions.pdf`, filters
  PDF then Web page; ux14, ux13's walk found it asking for a web page): a
  `.pdf` answer writes the PDF there, the page kept in `user://booklets`, and
  opens it in the PDF reader, "the instructions are saved as a PDF and open in
  your PDF reader, N steps: <path>" (`Main._booklet_pdf_said`;
  `save_dialog_probe`). An `.html` answer, as before: it
  browser (`SaveTo.open`), writes a PDF of it beside it (NAME.pdf, read
  back from the page: `Main._pdf_file`, `BookletPdf`; walk256 D9, the web's
  booklet saved one and the desktop only the page) and says so, "the
  booklet is open in your browser, N steps, and saved beside it as a PDF:
  <path>", or "no browser could open the booklet: it is saved in <path>, N
  steps, and as a PDF in <path>"; Show in folder then shows the PDF. A
  session's or the command line's booklet is the page alone. Save as names the model after the file,
  saves it here as Save does and writes the file; Save then writes it again
  while the name is the file's (`ModelBar.on_disk`). A session's
  `export_model` and every probe that sets `Download.folder` or
  `Exports.folder` write there without a dialog, as before; the web keeps
  its downloads. `save_dialog_probe` (windowed, in tools/suite/windowed.txt)
  presses each from the menus as a person does, answers Godot's own dialog
  (`SaveTo.native` off: the portal's would open on the desktop beside Xvfb),
  checks the file where it was put, the overwrite question (No keeps the
  file), Cancel, the folder remembered, Save as then Save, and Instructions
  with and without a browser (`SaveTo.open_with` handed in), its PDF beside
  it page for page (its page tree's count against the page's sections) and
  shown by Show in folder; `-- --shots=DIR`
  pictures the dialogs and the status line. The platform's own on Linux was
  driven once by hand (2026-10-23): an Xvfb and a D-Bus session of their own
  running xdg-desktop-portal with its GTK backend, keys sent by XTest. The
  app reported the native dialog, the portal's opened with `car.io` and the
  .io filter in the folder asked for, the path typed was written, and over
  that file the write waited on the portal's question until Replace. The
  macOS and Windows dialogs are Godot's (NSSavePanel, IFileSaveDialog) and
  have not been run here.
- `flexible parts counted as sold` (`Inventory.of`): a sub-model whose bricks
  are all one swept kind's segments (`Flex.items_in` — as the flex tool lays
  one and as Studio and LDCad write one) is one lot of the kind's straight part
  nearest its length (`Flex.real_part`): a 9L ribbed hose of 29 pieces is one
  71917 (BrickLink and Rebrickable 78c09), a 9L pneumatic tube one 21826-f1
  (BrickLink 21826, Rebrickable 5102c09.375), the flexible axle one 72892
  (BrickLink x334c01), the 41L string one 71149 (x127c40pb01, 14226c41). A
  chain or a tread stays its links. A segment loose in the model is itself.
  The counts line (`Inventory.pieces_in`, `Main._on_rebuilt`, counted once a
  change: 15 ms over Orthanc's 9,429 parts, and the build animation redraws
  every frame), the booklet's
  piece count and its parts boxes (`Inventory.key_of`: the item's first piece
  stands for it) and the shared link's count (`api/share.js`, `FLEX_PIECES`)
  say the same number. `inventory_probe` ("flexible parts, counted as they are
  sold") lays each kind and a chain, checks the list, both shop lists, a file
  round trip, and runs the server's own `checkModel` on the written file.
- `model versions` and `versions of a model` (2026-10-14,
  `src/parts/model_versions.gd`, `src/ui/versions_dialog.gd`): every save
  (Save, Save as, a copy, `save_model` over MCP) is also kept under
  `user://versions/<model>/<ms>-<parts>-<bytes>.ldr.gz`, gzipped, the last 20
  of each model, all of them under 16 MB together (oldest first, never a
  model's newest). A save that changes nothing keeps no second copy. File,
  Versions… lists the model on the baseplate's, newest first, and Open on one
  puts it there under the model's name (`ModelBar.open_version`), so Save
  makes it the newest; with changes not saved it says so, with Save beside it.
  `open_model` over MCP lists them (`versions=true`) and opens one
  (`version=N`). File, Export, All my models (`Exports.all_models`,
  `export_model all_models`) downloads every saved model in one .zip.
- `compare with a save` and `model diff` (2026-10-30, compare, B10;
  `src/ui/compare_view.gd`, `src/parts/model_diff.gd`): File, Compare, Compare with…
  (the versions list with Compare alone) or Compare on a row of Versions…
  draws the model on the baseplate against that save: added green, removed
  a Trans-Red ghost where it stood, moved or turned amber with an x-ray
  ghost where it was, recoloured violet, the rest faded. The tint is
  BrickWorld's stress layer (View, Stress is turned off meanwhile and back
  on at Close, and pressing Stress while comparing closes the comparison);
  the ghosts are a BrickWorld of their own under the model's
  (`CompareView.ghosts()`), which no save, pick or count sees. Matching
  (`ModelDiff.between`) is by part, colour and place, fewest changes first:
  same part and colour under 0.5 LDU and turned alike is unchanged; same
  part in place in another colour is recoloured; same part and colour
  anywhere else is moved, nearest pairs first; the rest added or removed.
  Both sides in the file's coordinates (`store.lift()` taken off the world),
  the save read as the app opens a file. Inside a sub-assembly being edited
  only that is compared, and the panel says so. An edit while it is open is
  compared again 300 ms later; another model opened, New or Clear closes it.
  Close or Esc (the panel's `_input`, before main's Esc ladder) restores the
  camera's aim. `open_model versions=true version=N` says the same to a
  session, opening and drawing nothing.
- `the empty-save guard` (`ModelStore._write`, `ModelStore.emptied`): no
  write of a model with no parts goes over a file with parts unless the
  person emptied the baseplate (Clear, New, their own edit taking the last
  part off). The autosave wrote whatever the baseplate held a few seconds
  after any change, an empty one too.
- `the autosave of a model short of a part` (`ModelStore.tick`,
  `ModelStore._text_into`): a model with parts not yet fetched, that never
  come (`ModelStore.awaited`), or that the catalogue has not got
  (`ModelStore._absent` for the app's own file; `SourceFile` keeps someone
  else's) is autosaved like any other, those parts written where the file had
  them, in their sub-model even when nothing else of it is on the baseplate
  (`ModelStore._hold_unit`: until 2026-10-30 such a sub-model's parts went out
  loose in the model), and reopens with every part, the missing ones awaited
  and put down when they come. An open of a saved model says what it could not
  show as Open from a file does (`ModelBar.unshown_words`: "— 1 not shown, kept
  in the file (Rubber Belt Round 33 2 (flexible))"), a band or coil named once;
  the app's own band and coil pieces (`bw-belt-*`, `bw-coil-*`) whose FILE
  section a file lost are made again from their names (`Bands.piece_part`, in
  `ModelStore._open_into`); `springs_probe` proves all three. Until 2026-10-20 the store wrote nothing of such a model (the flag
  `whole`, now gone), so one part that never came lost everything done to it
  for the session; and the app's own file dropped a part the catalogue lacks
  once edited. What still guards a file: nothing written loses a part it had,
  an empty model is not written over parts (`emptied`), and a model changed
  while the paced autosave makes its text is written again, not half.
  `fetch_retry_probe`'s last part (a host on 9191 or `-- --port=N`, 4519 always
  404) checks both kinds of file and a whole autosave reopened while its parts
  are on their way; `keeping_probe`, `empty_save_probe` and `unrestored_probe`
  check what a short model writes; `fetch_retry_flow` reloads a browser tab on
  a model whose part 404s. On 5625ed7b fetch_retry fails 7 of its 26 checks,
  keeping_probe 1, and the flow's reload brings back the model before (the
  crane, 29 parts) instead.
- `browser keeps the models` and `models may be cleared warning`
  (`src/net/storage_keep.gd`, `src/ui/storage_offer.gd`, and "Keeping the
  models" in `src/boot/shell.html`): on the web the app asks
  `navigator.storage.persist()` at the first save, or as somebody with saved
  models arrives, once a page, and the page keeps the answer in localStorage
  (`brickworks.storage`). Account says which it is ("Your models are kept on
  this device…" or "…may be cleared by the browser"), then what the account
  has of them, true in each way they stand with it (`CloudModels.standing`):
  signed out, it keeps no copy of a model saved while signed out (sign in and
  it does); kept, all of them; full, how many are kept only here; refused,
  how many it would not take; offline, a save goes to it when back online;
  not reached yet; a deployment that keeps none, no copy. The warning says
  the same. `versions_probe` reads every line in each, the browser refusing,
  agreeing, and on the desktop, and none says "keeps no copy" of an account
  that has some (a full one did, tidy232). Refused, unsupported, or Safari (seven days without a visit),
  a strip above the model warns once a device (`ShellPrefs` `storage_warned`),
  with Download my models (the .zip) and This one for Studio (.io).
  `brickworksState.storage` carries all of it for a browser check.
- `models kept with the account`, `/api/models` and `name asked at the first
  save` (`src/account/cloud_models.gd`, `api/models.js`,
  `supabase/account_models.sql`, 2026-10-23, walk180's A4): signed in on the
  web, each save is sent to the account too (gzipped, with the version it was
  made from), and every browser the person signs in to fetches the account's
  models into `user://models/`, so File › Open lists them; what each browser
  last had of the account's is one record a model,
  `user://cloud/<account>/models/<name>.json` `{v, sum}`, and a delete
  waiting to go a file of its own, `deleted/<name>.json` (cloudclient,
  2026-12-17; before it one `user://cloud/<account>.json` that every tab
  wrote whole from its own lagging copy: the "X 2" copies, tabs_flow's
  "70 of 69", deletes undone). A save writes its record's `pending {sum,
  base, from}` in the frame its file is written (`CloudModels._saved_here`
  on `kept_save`), so another tab gets the file and the version it was made
  from in one copy, and an answer lost on the way is sent again from the
  same base (the server's `same vN`), or from the row it was made on. A
  model here is deleted only on the list's `ended` at or past its version,
  file unchanged; `ended: null` deletes nothing, and a list without `ended`
  (a deployment before the lineage) infers it from absence as before. A
  put back (Undo of a delete) is a change made here: a pending from the
  version deleted, never removed on `ended`, so it is sent and kept even
  when another tab sent the delete first (clientreview F1); a put back of
  the very bytes deleted reads as the version it had, so a newer row is
  fetched over it (R2), unless the list says the name ended at or past its
  version: then it is sent and kept beside, never fetched over (X10). A list
  older than the record never writes a lower version over it (X11). Beside a
  tab of v0.20.5, a revert made offline may be replaced by the newer save;
  it stays in File › Versions (X12, accepted). The one rule (round 3): a tab's own files say only
  what it did and means to do; what another tab or device did is read only
  from the list, by bytes. So a waiting delete takes the version whose row
  has its pending save's sum, whichever tab sent it (R3); with no row it
  waits for a lost answer only when this tab sent the save (in memory,
  `_sent_here`), else it goes at once, and a model made again under the
  name is sent as soon as the list has no row (F3). The old file is moved
  once per account, read back and compared first, each copy moved marked
  by its sum in `migrated/<sum>.json` (L1), and after that never read or
  written. A tab of v0.20.5 still open after an update may bring back once
  a model deleted elsewhere, or have its own delete come back here once:
  nothing lost, until it reloads (accepted). `brickworksState.cloud`
  `migrated {models, deleted, mismatched}` and `save_ms`.
  **Check:** `tools/probe.sh cloud_records_probe` (A0a-A9, T2, E0, S1-S7
  (a late record beside a waiting delete, a put back, another account's
  model, a name made again before the lineage, a revert to the deleted
  bytes, a model deleted while its first save is on its way, a put back
  while its delete is on its way), O1
  (Orthanc's record in its save's frame), M1-M8
  beside v0.20.5's client from `src/dev/fixtures/cloud_models_v0205.gd.txt`,
  MIG: 0 FAIL and no surprise copy); `CLOUD_RECORDS_CLIENT=old
  tools/probe.sh cloud_records_probe` is the table before (v0.20.5 as both
  tabs: A0a, A0b, A1b, A4 and E0 fail, three surprise copies). Each tab with
  a user:// of its own and the page's copy-in batches (the review's cases,
  W1-W21, clientreview2's X1-X9, X2c and the ...old runs): `tools/probe.sh cloud_tabs_probe`, 0 FAIL;
  `CLOUD_TABS_CLIENT=old` is its table before (every tab v0.20.5's). The
  open tabs of a model deleted or renamed elsewhere (deskcloud, deskwalk026
  F1/F2): a delete (`CloudModels.deleted_elsewhere`) goes through
  `Main._deleted_now` for every tab bound to it, shown or not: the dot,
  KeepByName forgetting it, a line in the bell ("…was deleted or renamed
  elsewhere. Its tab here still has it, not saved: Save makes it again"),
  and that Save says "Made “X” again: it was deleted or renamed elsewhere"
  (`ModelStore.made_again`). A rename (`CloudModels.renamed_elsewhere`, with
  the bytes the file held) walks every tab with `follow_rename`, the one
  shown too, so its Save asks nothing; a tab on an older version has the
  dot, a bell line, and a Save that asks. A rename from a version this
  computer never had reads as a delete. **Check:** `tools/probe.sh
  cloud_follow_probe` (Main's own CloudModels answered by cloud_tabs_probe's
  stand-in), 0 FAIL; red on 61d84787f, the tabs left as they were. A tab
  brought back at a start and not shown yet is marked then and told when
  its work is read (`DocView.pending` "lost" / "renamed"), matched by the
  file the words before left it (`Main._waiting_file`), each later word
  chained on (A to B to A, A to B to C, A to B then deleted); it follows
  whole only when nothing was saved over the bytes renamed (`_rename_waiting`'s
  "at"/"changed"), else unread, its Save asking. A tab lost elsewhere says
  "lost" in tabs.json, so a restart keeps the dot and the "Made … again".
  KeepByName keeps nothing whose own file is gone (`KeepByName.file_gone`).
  Reviewed by cloudrev (bench/results/cloudrev-2026-12-19/: its probe's
  cases abba abc abdel guide restart restartrn, red on 7f728e1de). A saved model
  opened by the start (`Main._open_theirs`) or File › Open's card is called
  by its file's name, the account's, not its first line ("Harbour boat"
  headed "0 Boat"; `ModelStore.named_as_saved`, which keeps a title that
  `names_file` the file): cloud_follow_probe's "named" case. A big
  model's save on the web export: `bench/results/cloudclient-2026-12-17/
  save_frame.mjs` (a relay --live-db, Orthanc saved twice). A save made
  from an older version than the account's is kept beside it as "Name 2",
  the model on the baseplate taking that name; nothing is fetched over a
  model changed here and not sent. 500 models and 64 MB as stored per
  account, held by `save_account_model` under one lock per account. While
  the account has them all, Account says "Your models are kept with your
  account…" and the clear-warning is not shown (`CloudModels.standing`
  "kept"). The
  shared test account every flow signs in as is answered `{models: [], off}`,
  so those flows keep their models in the browser alone; `brickworksState.cloud`
  says how the last look went. A look that ends with none of the account's
  models (off, 503, or out of reach) still tells `looked`, as one that brought
  them does: the studio's first screen waits on it (`Main._maybe_start`), and
  an off answer landing after the account's last change left Welcome back
  never up (checkwaits, 2026-12-12: rel-m460 and rel-m466's phone check).
  **Check:** `bench/results/checkwaits-2026-12-12/start_race.mjs
  --url=<build>/app --delay=4000` (the list held 4 s: Welcome back still up;
  rel-m467's preview never showed it). Save on a model nobody has named (Untitled) asks what
  to call it first, in a dialog like Save as's, and refuses a name a saved
  model has (`ModelBar.ask_name`; controls `save_name`, `save_name_ok`).
- `a plan's limit on models kept with the account`
  (`supabase/account_models_plan.sql`, savecap360, 2026-10-29): Free keeps 25
  new models with the account; an update, or the same model again, at the
  limit is kept, a delete makes room at once, and the owner, Pro and a comp
  of Pro keep any number. A plan Admission does not know refuses nobody, and
  with plans off Admission is never asked. Prove it with
  `python3 tools/minitest.py tests/test_saved_models_plan.py`, then the SQL
  rolled back: `PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node
  tools/apply_sql.mjs supabase/account_models_plan.sql --dry
  --try=tools/account_models_plan_try.sql --table=account_models` (.env
  sourced; the lead applies it without --dry).
- `any number is any number` (`supabase/account_models_any.sql`, golive,
  2026-11-03, applied): the owner, Pro and a comp of Pro save through
  `save_account_model_any`, past the 500 models and 64 MB everyone else
  keeps in all, and their list (`GET /api/models` `kept`) names no
  `most_models` or `most_bytes`, which the app reads as never full
  (`CloudModels.short_words`). Each model stays at 4 MB as saved, and past
  1,000 models or 256 MB saved in an hour a save is answered 429 `{full:
  "too fast"}`, which the app sends again later. The same test file, then
  `node tools/apply_sql.mjs supabase/account_models_any.sql --dry
  --try=tools/account_models_any_try.sql --table=account_models`: 522
  models kept for the shared test account, page keys unable to call it,
  and the run ending with "models: too fast", rolled back.
- `versions of a model kept with the account never start again`
  (`supabase/account_model_lineage.sql`, cloudserver, 2026-12-17; the design
  is bench/results/clouddesign-2026-12-17/DESIGN.md section 2): a name
  deleted and saved again goes on from its last version
  (`account_model_ends`), so a device that slept through "deleted, and a new
  model saved under the name" has its edit from base 1 kept beside, and its
  old delete of version 1 is answered `{kept}`: the new model is never
  replaced or deleted (A6, A7), for the installed desktop apps too. A save
  sent again after its answer was lost (`account_model_saves`, the newest 50
  of each model, without the file) is answered `{version: N, same}` and
  nothing is written (A3); only since the name's last end, so a model saved
  again after its delete is never taken for the deleted one (F2). A save
  that inserts answers `inserted`, which `save_account_model_within` counts
  for Free's 25. `GET /api/models` adds `ended: [{name, version, at}]` and
  each row's `base` (`account_model_lineage`), `ended: null` with
  `ended_why` when that read fails, and is as before until the file is
  applied (a 404). A name deleted before the file was applied has no end
  and can start at 1 once more. What it keeps (names and last versions of
  deleted models, 50 saves' version, base and checksum, no file) is on
  web/privacy.html and goes with the account. Prove it with `python3
  tools/minitest.py tests/test_account_model_lineage.py`, then `node
  tools/apply_sql.mjs supabase/account_model_lineage.sql --dry
  --try=tools/account_model_lineage_try.sql --table=account_model_ends`
  (.env sourced; the lead applies it without --dry; keep a try short, the
  tables' references hold a lock on auth.users until it rolls back), then
  the review's harness, case A6: copy
  bench/results/cloudserver-2026-12-17/cloudserver_standin_probe.gd into
  src/dev and run `tools/probe.sh cloudserver_standin_probe
  --server=lineage` (A6, A6b and A7 nothing lost, 0 FAIL; without the
  switch, today's SQL, those three fail), then remove the copy. Roll back
  only with bench/results/lineagereview-2026-12-17/rollback_lineage.sql.
- `a returning person opens on their latest model` (`Main._open_theirs`,
  `CloudModels.looked` and `newest`, 2026-10-24, walk239's A16 and walk180's
  D2): a start with no working model on this device opens the model saved
  here last, not the example car (not for a probe); and where it opened the
  car, the account's first look (its list, newest saved first) opens the one
  the account saved last in the car's place, once, while the car is
  untouched and nothing else (a copy, a library link) is being opened. An
  account with no models keeps the car: a first visit sees it dimmed behind
  the sign-in screen, and every browser flow starts from it (the shared test
  account's models are off). Probes: `returning_probe` (two models of theirs:
  the newer replaces the car, saved and unchanged; none keeps the car; a
  touched car stays; red on the base); `cloud_library_flow` step 2 (browser B
  opens on the model by itself).
- `open dialog of model cards` (`src/ui/open_dialog.gd`, Main._open_models,
  ModelBar.open_dialog; uxfixB, uxaudit3 #5, 2026-12-08): File › Open… and
  Ctrl+O open a BwPanel dialog (a sheet on a phone) of CardButton cards, the
  saved models newest first then the examples, each its picture (an
  example's shipped at `assets/ui/models/<name>.png`, made once by
  `heavy python3 tools/model_pictures.py`, `--check` in the suite through
  tests/test_model_pictures.py; a saved model's its file drawn by
  StudioStart.picture_into, the start screen's drawer and cache, never its
  link's picture guessed (picguess),
  its place breathing (BwSkeleton) until it comes; a saved model with no
  parts the theme's empty look at once, `BwStateRow.empty_picture`: an
  outline of a model and "Empty", never a blank card, counted as `empty` in
  page_state; check `empty_card_probe`, polish1), name,
  bricks and when saved; From a file… (`open_from_file`), From the library…
  (`open_from_library`) and Rename or delete… (`open_manage`) at its head;
  cards told as `open_saved_N`, `open_example_N` and `open_card:<name>`.
  One Escape or its × (`open_done`) closes it; a card or a head button goes
  through ModelBar._on_pick by the old menu's ids. Check:
  `open_menu_reach_probe` (forty saves, the dialog in one place wherever the
  pointer is, every command and the last card in the window, Rename or
  delete, a card opens its model under the card's name and bound to its file,
  each save written as the app writes one, its name in its first line;
  one Escape) and `uxfixb_probe`; the web
  flows press `open_from_file` (browser.mjs openFromFile).
- `rename or delete saved models`, `account full offer` and `desktop cloud
  probe` (`src/ui/saved_models_dialog.gd`, `src/ui/account_full_offer.gd`,
  `ModelStore.delete_saved`/`rename_saved`/`put_back`,
  `supabase/account_models_delete.sql`, 2026-10-24, lib219): File › Open has
  "Rename or delete saved models…" with its other commands, above the saved
  ones (under them, forty saves put it past the window's foot, where a
  finger never reached it: fling272b; `open_menu_reach_probe`, in the suite
  at 390 as a phone, and PROBE_SIZE=1280x800 or 768x1024 --tablet: every
  command in the window as the menu opens, the arrows reach every row,
  Enter opens the dialog, Escape shuts it), a dialog listing
  each with Rename… (asks the name, as Save does) and Delete… (asks first).
  A deleted model is kept in the tab's own folder (`deleted/`) and its row
  says "Deleted" with Undo. A rename writes the new name into the file
  (`ModelStore.retitled`), so it opens and saves under it; "Name 2" kept
  beside the account's is retitled the same way. Signed in, a delete goes
  to the account with the version deleted (`DELETE /api/models`,
  `delete_account_model` under the save's lock): a newer save from
  elsewhere is kept and comes back; offline or signed out it waits in each
  account's manifest (`deleted`) and nothing fetches it back. Another
  browser deletes a model it has unchanged, and keeps (sends as new) one it
  changed since; a rename is a delete and a save, and a browser with the
  old name open takes the new one (matched by `retitled` text). The desktop
  app does all of it too (CloudModels is no longer web only). After a save
  with the account at 90% of 500 models or 64 MB, or past it, a strip above
  the model says so plainly with "Delete old models…" (the dialog, oldest
  first). Controls `saved_rename_N`, `saved_delete_N`, `saved_undo_N`,
  `saved_rename_name`, `saved_delete_ok`, `room_delete_old`;
  `brickworksState.saved_models` and `.room_offer`.
  Names people give builds (keepA, uxaudit15 #8): `ModelStore._safe_name`
  keeps `NAME_MARKS` (' ’ & , ! ( )) beside letters, numbers, spaces, - and _,
  each one a file name holds on Windows, macOS and Linux and the account's
  row takes (no "."); Rename refused "Robin's tower". A model saved by
  rel-m503's rule ("Robin's tower" in `Robins tower.ldr`) keeps opening,
  listing and saving there (`saved_path`'s fallback to `_safe_name_unmarked`
  while its title says the name; `listed_file` for Rename and Delete). A
  rename made from the tab shown is followed by every other tab bound to that
  file (`Main._renamed_now`, `ModelStore.follow_rename`: title, binding, no
  dot); a delete puts the dot on every tab bound to it
  (`Main._deleted_now`, `ModelStore.lost_file`) and stops KeepByName keeping
  it again. "Renamed “X” to “Y”". Checks: `name_marks_probe` (headless),
  `tests/test_name_marks.py` (the marks against api/models.js, the table's
  check and CloudModels.fits), doctabs_flow step 6 (a rename and a delete in
  the browser, at a desk).

- `cad task test` (`tools/bench/cadtask.py`, 2026-10-16; the write-up is
  `docs/CADTASK.md`): is building here as faithful and as fast as in Studio.
  `roundtrip` takes 48 real sets' files (vendor/omr, eight from each of six
  sizes in hash order, one a set) and every `.io` and `.lxf` the repository
  carries through `round trip probe`, then compares every part's number,
  colour, place to the LDU and turn, its sub-model (by membership, not name)
  and its step path (each copy's step, then its own; empty steps and
  renumbering do not count). Strict, up to the lift `open_text` gives a model
  drawn off the ground, and up to renumbering, where a retired number's stub
  (`0 ~Moved to`) is read from `vendor/ldraw` and composed with the part's
  place. `frames` and `build` are in [view](view.md) and [building](building.md).
  `report` writes `REPORT.md` into `bench/results/cadtask-<date>/` of the main
  checkout. The sampler and the comparison are pinned by
  `tests/test_cadtask.py`. Baseline 2026-10-16: 5 of 54 exact, 44 the same
  shapes; every save writes `0 Author: Brickworks` and drops `!LICENSE`.
  It also judges the saved file itself (`exact_file`: the file read as the
  original was, numbers as written, the file's coordinates, steps,
  sub-models, every meta line and the author, and the app's model the same
  opened again), counts a part lost on open only when it is neither shown nor
  kept (`open_lost`, `unshown_kept`), and pairs each part with the nearest
  that fits (the first that fits called a rope read twice moved). The same
  day, after `someone else's file kept`: 54 of 54 exact (0 before), 0 parts
  lost on open (4,715 before, now kept), 42043-1 saved in 0.35 s (695 s).
- `round trip probe` (`src/dev/roundtrip_probe.gd`): each path read by
  `ModelFilePicker.take`, opened by `open_text`, written by `to_text(title,
  true)` and by `StudioIo.pack` around it, and each written file opened again;
  one JSON line a file with every part as "id colour x y z a..i|steps|unit|group"
  at each stage, the file's meta lines counted, and the open and save times;
  whether the store kept the file (`kept`), what it could not show
  (`unshown`), and how many lines the saved LDraw has that the file had not
  and the other way (`lines_differ`). Judges nothing. Appends, so a run that
  dies keeps what it measured.

## How to reach it

```sh
godot --path .     # Cmd-S saves, Cmd-Shift-S saves as, Cmd-O opens, File, Open recent,
                   # File, Export writes a .ldr
godot --headless --path . -- --model=models/car.ldr --out=/tmp/car.ldr
```

## How to check it

Static: nothing static reads `.ldr`.

Runtime:

```sh
# opening an old model offers to seat its parts, saying how many; one click on
# Seat them does, every part on stud middles, one undo takes it back; a model
# on its studs is asked nothing (handbuild_probe's until 12-11; reds19)
tools/probe.sh seat_offer_probe
godot --headless --path . --script src/dev/store_probe.gd    # survives save and reopen
godot --headless --path . --script src/dev/own_file_probe.gd # Save goes only into its own file, or asks
#   also: the build order is written as 0 STEP (a 1 x 1 plate in a step before
#   the 3 x 3 that hides it), and the autosave skips it
godot --headless --path . --script src/dev/keeping_probe.gd  # keeps what it was given
godot --headless --path . --script src/dev/example_name_probe.gd  # new work, its own name
godot --headless --path . --script src/dev/restore_probe.gd  # a failed design changes nothing
godot --headless --path . --script src/dev/moved_probe.gd    # the numbers still mean something
godot --headless --path . --script src/dev/import_probe.gd   # reads the format it writes
godot --headless --path . --script src/dev/lxf_probe.gd      # opens LDD's .lxf where LDD put it
godot --headless --path . --script src/dev/io_probe.gd       # Studio's .io: read, parts only the file has, write, round trip, refusals
godot --headless --path . --script src/dev/wholekeep_probe.gd   # a save written whole keeps the file's sub-models, comments, other programs' lines, TEXMAPs and pictures (WK_CASES=ldcad,own,built,castle; ~5 min)
tools/probe.sh wholetext2_probe   # a save written whole keeps each untouched line as the file spells it, against pre261's whole write; a Save, Export, share or paced save with another model opened meanwhile writes nothing; one-frame save and autosave times kept vs plain (-- --cases=keep_move,save_during,time)
tools/probe.sh pubbind_probe   # Publish, Enter, Ask in Talk, Take down, Clear and a design run stay the model's they were pressed on: another opened during the steps, the name's ask or the server's answer gets nothing, the panel then shows it, and the status names the pressed model in en/de/fr/es (-- --cases=steps,server,author,normal,follows,ask,ask_fail,ask_moved,enter_server,enter_enter,unpublish,clear,assistant)
godot --headless --path . --script src/dev/fidelity_probe.gd -- vendor/omr/files/3315-1.mpd vendor/omr/files/42082-1.mpd   # someone else's file comes back as it went in, edits as such
godot --headless --path . --script src/dev/flex_skin_probe.gd -- vendor/omr/files/42082-1.mpd vendor/omr/files/8202-1.mpd vendor/omr/files/42058-1.mpd vendor/omr/files/42053-1.mpd   # LDCad's flexible parts drawn, one piece each, the file still itself
tools/probe.sh wholewrite_probe   # written whole, 8063-1's, 10179-1's and 10283-1's LDCad paths as LDCad wrote them (sections, placing lines, no -flex.dat), a painted link's chain placed by its lines, the trailer made unique and its chains still the file's lines; a copy never moved into another copy of itself (c16r2 round 106, 16 LDU lower); moved, stepped and renamed paths, a band built in its parent's steps keeping its skin's file, every reference resolving and the line ends the file's; a paste or duplicate into a copy of itself put nothing down; a rename beside a sub-model of the same file name and a copy of a path made unique (round 3); WHOLEWRITE_CASES=flex,flexedit,flexunique,flexmoved,flexstep,flexrename,renameclash,uniquecopy,flexinparent,cycle,twin,cyclepaste,heldpaste, WHOLEWRITE_OUT=DIR (~6 min)
# ...and in a browser, on a local export (tools/export.sh web), served with tools/web/serve.py
node --env-file=.env tools/web/flex_skin_flow.mjs --url=http://127.0.0.1:8871/ --out=shots/flex_skin vendor/omr/files/42082-1.mpd
godot --headless --path . --script src/dev/carried_fetch_probe.gd -- vendor/omr/files/21321-1.mpd   # carried parts built from LDraw files fetched over HTTP, the library withheld
godot --headless --path . --script src/dev/carried_fetch_probe.gd -- --census bench/results/census.json   # which of vendor/omr's files need the library's files, and which
godot --headless --path . --script src/dev/own_copies_probe.gd   # 42125-1's own copies of LEGO parts read as those parts: joints, exact shapes, tie rods held, written back as they came; copied gears turning theirs (~3 min)
godot --headless --path . --script src/dev/own_copies_probe.gd -- --gears   # ...every OMR copy of a gear, turntable, ring, rack or actuator, read as its part or its own
godot --headless --path . --script src/dev/own_copies_probe.gd -- --survey --shard=0/2   # ...and how many of the OMR's copies are read so (run 1/2 too, ~4 min each)
godot --headless --path . --script src/dev/no_size_probe.gd   # a line placing a part at no size (Studio's and LDCad's where a flexible part doubles back) places nothing and is saved back as it was; grab_probe's log then has no 'det == 0' (mechdet)
godot --headless --path . --script src/dev/carried_at_once_probe.gd -- rounds=12   # files' carried parts built on every worker at once, each as built alone
godot --headless --path . --script src/dev/carried_at_once_probe.gd -- dir=$PWD/.scratch-data/godot/app_userdata/Brickworks/custom_parts   # ...the parts kept from files, as start-up builds them
godot --headless --path . --script src/dev/worker_first_run_probe.gd   # cold operators on every worker at once, through first_here: none wrong, no crash (~70 s)
godot --headless --path . --script src/dev/worker_first_run_probe.gd -- cold rounds=8000   # the engine as it is: ends on SIGSEGV, rip 0x0 (expected; under gdb to see it)
godot --headless --path . --script src/dev/table_race_probe.gd -- --tries=80   # each table read first on a worker and here at once, a run per try: every run stays up (~25 min; -- --only=mechanism for the crash alone)
python3 tools/web/serve.py build/web 8840 --parts-url "$PARTS_URL" &   # a local export reading the real parts bucket
node tools/web/carried_flow.mjs --url=http://127.0.0.1:8840/ --out=shots/carried vendor/omr/files/42082-1.mpd vendor/omr/files/21321-1.mpd
godot --headless --path . --script src/dev/mesh_export_probe.gd   # 3D model: the car as GLB, glTF, OBJ, STL, read back
godot --headless --path . --script src/dev/mesh_export_probe.gd -- --orthanc   # ...and the castle and Orthanc, every format, timed (~6 min)
node tools/web/model3d_flow.mjs --url=http://127.0.0.1:8147/index.html   # a browser: the car's GLB from the menu, downloaded and read
python3 tests/fixtures/studio/make_fixtures.py   # after changing what the .io fixtures hold
node tools/web/io_flow.mjs --url=http://127.0.0.1:8147/index.html   # a browser: open an .io, export one, open it again, then whole_2025.io
python3 tools/ldd_map.py vendor/ldraw.xml   # after a newer ldraw.xml: assets/ldraw/ldd.json again
tools/check.sh --network   # adds open_probe: opening the way the browser has to
# several tabs, one browser: a local export served with the relay, .env sourced
node tools/web/relay_server.mjs 8790 --static=build/web &
node tools/web/tabs_flow.mjs --url=http://127.0.0.1:8790/app --out=shots/tabs
tools/windows_check.py      # two windows of the desktop app, a model each
# versions, the browser asked to keep the models, the one warning, over MCP too
godot --headless --path . --script src/dev/versions_probe.gd
# compare with a save: counts, colours (tints, ghosts and pixels), Next through all 8,
# Esc and Close restore the look, view and history; ten alike; inside a sub-assembly;
# 5,000 parts timed; open_model versions=true version=1 (both sizes)
tools/probe.sh compare_probe && PROBE_SIZE=1280x720 tools/probe.sh compare_probe
godot --headless --path . --script src/dev/empty_save_probe.gd   # no empty save over parts
godot --headless --path . --script src/dev/empty_open_probe.gd   # every way to open: what the file holds, in a tab of its own or in place, or the model kept under its name, its tab shown and no tab more
godot --headless --path . --script src/dev/unsaved_open_probe.gd   # a person's open over changes not saved goes in a tab of its own; one in place asks, and Undo brings back what it replaced
godot --headless --path . --script src/dev/appedits_probe.gd   # an edit of the app's own lines alone is work not saved, and undone it is saved again
godot --headless --path . --script src/dev/autosave_paths_probe.gd   # a figure stood up by any path survives a reload
godot --headless --path . --script src/dev/unrestored_probe.gd   # a working model that cannot open is kept, and said
# real sets' files round-tripped, judged, REPORT.md (run bare: it uses heavy itself; ~20 min)
python3 tools/bench/cadtask.py roundtrip && python3 tools/minitest.py tests/test_cadtask.py
# the page's half in real Chromium, persist() played refused and granted; at a desk the
# warning is the bell's line (the frame draws no strip), opened and pressed as a person does
BW_BYPASS=$VERCEL_BYPASS node tools/web/keep_flow.mjs --url=<deployment>/app --bypass=$VERCEL_BYPASS --out=shots/keep
# or a local export, behind the relay (signed in needs .env): no deploy
node tools/web/relay_server.mjs 17220 --static=build/web &
node tools/web/keep_flow.mjs --url=http://127.0.0.1:17220/app --out=shots/keep
# models kept with the account: a fresh browser's Open, two saves of one version, offline,
# renamed and deleted in one browser and so in the other, a change kept past a delete, Undo,
# the limit said, signed out, the name asked, the account deleted (throwaway accounts;
# account_models.sql and account_models_delete.sql applied)
BW_BYPASS=$VERCEL_BYPASS node tools/web/cloud_library_flow.mjs --url=<deployment>/app --bypass=$VERCEL_BYPASS --out=shots/cloud
# the desktop's half, against the functions on this machine (a throwaway account)
set -a; . ./.env; set +a; node tools/web/relay_server.mjs 8891 &
BRICKWORKS_API=http://127.0.0.1:8891 tools/probe.sh desktop_cloud_probe
# a plan that keeps no more (Free's 25, plans on): its words, Delete old models and See Pro
tools/probe.sh plan_full_probe
```

`compare_probe` proves compare when it ends "compare: 3 added, 2 removed, 2
moved and 1 recoloured, each in its colour, …5,000 parts in under a second"
(2026-10-30: 5,000 parts compared in 171-279 ms, drawn by 240-456 ms).
`versions_probe` proves it when it ends "a model's last 20 saves are kept and
open again, and the browser is asked to keep them" (Account follows the
browser's answer while it is open: it was read once as the panel opened, up to
400 ms old, and keep_flow's granted half read the unanswered words); `empty_save_probe` when it
ends "no save of no parts goes over a model with parts unless the person
emptied it" (on main both its empty checks fail: the autosave and Save wrote
the empty model); `empty_open_probe` when it ends "every open puts down what the
file holds, or leaves the model there under its name and says why" (on c239c362,
0.6.0, 68 checks fail: a model saved empty is "Opened … 0 parts" and the last
model stays, saved under its name, and a failed File › Open says nothing; on
pre261 72043cdfc a person's open of a file that did not open left an empty
Untitled tab shown over the model, until Main._give_back_tab, redprobes3);
`unsaved_open_probe` when it ends "no open loses the changes not saved: a
person's goes in a tab of its own beside them, one in place asks, Cancel keeps
them, Save saves them, and Undo brings back what Don't save replaced" (on
25312917, rel-m155, 57 checks fail: no way asks, and Undo has nothing to
undo); `appedits_probe` when it ends "an edit of the app's own
lines alone is work not saved: New asks, open_model refuses, Save keeps it,
and undone it is saved again, as a part's edit" (on pre261 8d871ed3e a step
named, a step's look, the page setup and the floor were nothing to lose); `autosave_paths_probe` when it ends "whatever path changed
the model, a reload brings it back" (on f78934bc the in-app assistant's
minifigure did not come back, 1 of 11 parts, nor a sub-model named past the
store); `unrestored_probe` when it ends "a working model that cannot
be opened is kept, and said to be"; `keep_flow` when it ends "the browser is asked to keep the
models, a refusal is warned of once, and every save is kept to open again".
On production before 2026-10-14 the flow fails at the first save (never asked).
`cloud_library_flow` proves the account's half when it ends "a signed-in
person's models kept with their account: in Open in a fresh browser, both of
two saves kept, renamed and deleted everywhere with a change kept, Undo, the
limit said, saved offline and signed out, and gone with the account"; on a
build from before 2026-10-23 the second browser finds nothing to open, and the
unnamed model's Save asks nothing; on one from before 2026-10-24 Open has no
Rename or delete. `desktop_cloud_probe` proves the desktop's when it ends
"desktop_cloud probe: all good" (on 9ae8ebe0, before it, 21 checks fail:
CloudModels is off off the web). `plan_full_probe` proves the plan's side when
it ends "plan_full probe: PASS": 26 saved models looked at against a stand-in
account that keeps 25, the 26th refused, the offer above the model saying
"Free keeps 25 models in your account. Delete one, or get Pro for unlimited."
with Delete old models…, See Pro and Not now at every save, and a delete here
making room at the next look (a build from before 2026-10-29 has no
CloudModels.PLAN, and the probe does not load). The deployment's half, which decides the
25: `tests/test_saved_models_plan.py` and supabase/account_models_plan.sql's
dry run (web.md, Plans from Admission).

And the round trip, which is the one to run after touching the writer:

```sh
godot --headless --path . -- --model=models/car.ldr --out=/tmp/car.ldr
grep -c '^1 ' /tmp/car.ldr
```

Proves it when: it prints `wrote /tmp/car.ldr (61 parts)`, exits 0, and the grep
says `61`. Every one of the nine files in `models/` is a fair target; `car.ldr`
is 61 parts, and the count printed and the count in the file must agree.

## Gotchas

- **Typing into the menus in a browser test presses more than it means.**
  `model3d_flow.mjs` first typed "3D model" into File, Export: "3" is View,
  From the left, and the space pressed whichever line was lit, so the LDraw
  file came down and "model" went to the app as keys (M opened the
  minifigure maker). It now goes down to the line with the arrow keys and
  fails unless what downloads is a `.glb`. Words typed to find a line must
  find it before their first space.

- **A PopupMenu reports a negative id as the item's index.** The Open menu's
  "From a file on this computer…" had id -2, so pressing it said 0 and opened
  the first model listed under it — the first saved one, or the Bench example —
  on the desktop and in a browser alike. Its id is now `1 << 30`;
  `studio_ui_probe` opens its saved model through that line and fails if no file
  dialog comes up.

- **The build order is written to the file, but not by the autosave.** Working it
  out compares every brick with every other: measured at 96 ms for 400 bricks,
  552 ms for a thousand and **2.2 s for two thousand**, and the autosave fires a
  second after every change. So `to_text(title, with_steps)` defaults to off, and
  `save_as` and `export_to` pass true. An author's steps are the exception: they
  are the model's, cost nothing to write, and the autosave writes them too (with
  `0 !BRICKWORKS AUTHORED_STEPS`), or a restart would lose them. A worked-out
  order Brickworks wrote is not read back as anyone's steps (`0 Author:
  Brickworks` and no such line). A sub-model's reference now goes in the step
  it is put on in, not first in its section. Without the `0 STEP` lines an exported
  model opens in Stud.io or LDCad as one flat pile, and for a mechanism the order
  is not recoverable by eye — a pin has to follow the part it goes into.

- **Sections are flattened on save.** An angled sub-assembly is written as loose
  bricks at their world transforms, not as an LDraw sub-model, so the grouping
  the designer worked in is lost on reopening. The geometry is exact; the
  structure is not. Nothing depends on it yet, and `LdrModel` can already *read*
  sub-models, so writing them is the missing half.

- **`--out` used to be written once, after the design returned.** A ninety-minute
  Voyager run reached 371 bricks, lost its connection twice to a TLS fault, and
  was still retrying when its clock ran out — so no file was written and the whole
  run was wasted. The model stands on the baseplate the entire time, so a driven
  run (`--ask`, `--ask-claude-code`) now exports on every `built` signal:
  `_keep_as_it_builds` in `src/main.gd`. Last write wins, each one the whole model
  as it then stood. Proved by polling the path during a real design — "kept 7
  parts" appeared at 80 s while the run was still going. **`--autobuild` does not
  test this**: it builds procedurally without the assistant, so `built` never
  fires and only the final write happens. That run looked like a pass and was not.

- **The file is written even when a design failed.** `--out` writes the last
  version that held together and signals failure through the exit code, because
  throwing the model away would be the worse answer. Read `$?`, not just the file.
- **`--model` means two different things.** On its own it is the model file to
  open; with `--ask` it is also passed to `Brain.use_model`, which falls back to
  the default when the name is not a model it knows. Do not pass both.
- **Three decimals straightened every angle.** A writer rounding direction cosines
  loses a section's rotation silently. 8 decimals for the nine matrix elements.
- The scenery (baseplate) is excluded from the exported count:
  `_world.brick_count() - _store.scenery.size()`.
