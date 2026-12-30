# Keys for the commands a builder uses often (2026-11-05, and keys2 2026-11-06)

An expert CAD is driven from the keyboard. Before this, 114 of the menus' 201 commands had
no key under the app's own keys, among them the reference picture, Simulate and Motions.
This lists every command with no key, before and after, says how
often a builder reaches for it and whether BrickLink Studio, LeoCAD or LDCad key it, and
why each one left without a key is left so.

Counted off the app itself (Shell's commands, Keymap's key for each, under each preset,
nothing set by hand), on the desktop. The web has one more under every preset: New window,
which is the browser's own New tab there and has no key, as a browser keeps Ctrl-Shift-N;
the tabs' keys there are Alt and Shift with a letter. `src/dev/keys4_probe.gd` counts them again and
fails when a command has no key and no row below; `src/dev/keys2_probe.gd` checks the
eight keys2 gave.

| Preset | Commands | Without a key before keys | After keys | Before keys2 | After |
|---|---|---|---|---|---|
| Brickworks | 256 | 115 | 110 | 112 | 127 |
| Studio | 256 | 118 | 113 | 115 | 131 |
| Mecabricks | 256 | 116 | 111 | 113 | 128 |
| LDCad | 256 | 118 | 114 | 116 | 131 |

The menus had 201 commands when keys counted. Cut away by a box, a sphere or a cylinder
(APP_UX4 8) added five, each with no key. The Pick a Brick list added one
more with none, and What's This? one with Shift-F1 under every preset: 208 when keys was
done, six more without a key after it. Page setup… (pagesetup) and Stud directions
(seeing2) added one more each with none: 210, and 112 without a key under the app's keys,
before keys2. keys2 gave eight a key under every preset, each one no command had: 104
without a key then, so 106 of the 210 had one (the walk's `counts`, APP_UX5). Saved views
(savedviews, APP_UX5 #8) added eleven: Save this view… and the nine saved views, each with
a key under every preset, and Render each saved view with none: 221, 105 without a key
under the app's keys. Compare two sets or models… (comparesets, APP_UX6 #7) added one more
with none: 222, 106 without a key under the app's keys. View › Edges and studs
(edges, APP_UX6 #19) added two, Edges and Studs, each with none: 224, 108 without a key
under the app's keys. File › Export › Each sub-model as its own file (subexport, APP_UX7
#19) added one more with none: 225, 109 without a key. Report a bug… (bugreport, 2026-11-09)
added one with a key under every preset: 226, 109 without a key under the app's keys,
117 with one. Six came after: Name the step… (stepnames, Shift-F2), Point it out to the others
(pointat, Alt-W) and Find and replace… (swapfind, Ctrl-Shift-H; LDCad's Ctrl-Shift-F since
smalls4), each with a key under every preset, and File › Import › Into this model…
(intomodel3), View › Panels › Colour and Reset panel layout (panelfold), each with none: 232
then, 112 without a key under the app's keys, 120 with one. View › Connection points
(jointmarks) came with none and no row, which keys4 found; File › Compare › Compare with the
set… (setcheck, APP_UX10 #4) added one more with none: 234, 114 without a key under the
app's keys. Edit › Finish the surfaces… (finishpass, APP_UX10 #9) and Simple mode in the
header's … (simple2) came with none and no row, which keys2 and keys4 found (greenreds2):
236, 116 without a key under the app's keys. The menus started over (menus2, 12-06) and the
studio grew around them: 254 commands now. Nine came with none and no row, which keys4
found again (keys4fix, 12-09): Help › Search the parts (the radial menu's Search, which /
does), View › Overlays › Weak joints, View › Panels › Timeline panel, View › Theme's System,
Light and Dark, Build › Booklet page › Booklet tools, and Tools › Sound and Sound and touch…:
125 without a key under the app's keys. File › Tabs › New tab came with Ctrl-T, which under
Studio's keys is Add a step: one more there.

APP_UX3 counted 110 with the app's keys on 2026-10-30. Eight came since with none (the
booklet's Pull out, Colour guide, 1:1 guide and Sub-model preview; Render queue; Check for
updates, Reinstall and Restart), and steps3 keyed four (Step earlier, later, merge and
delete): 114 before this.

The field's keys are from their own lists: Studio's shortcut page
(<https://studiohelp.bricklink.com/hc/en-us/articles/5706320095255>), LeoCAD's command
table (`common/lc_commands.cpp`, <https://github.com/leozide/leocad>) and LDCad's keys page
(<https://web.archive.org/web/20260703065313/https://www.melkert.net/LDCad/docs/keys>), all read 2026-11-05. "—" is none.

## Given a key

Where a field tool keys the same command, its preset takes that tool's key; the app's own
preset takes the field's common key, or Alt and a letter of the menu row, as Alt-C, Alt-P,
Alt-J and Alt-I select already. Every key is on its menu row, in the keys sheet (F1), and
can be set there to another. None is fired while a field is typed in.

| Command | Menu | Studio | LeoCAD | LDCad | How often | Brickworks | Studio's keys | Mecabricks' | LDCad's |
|---|---|---|---|---|---|---|---|---|---|
| `pose` | Build › Motions | — | — | A, animation mode | a few times a model, many on a model that moves | alt-O | alt-O | alt-O | alt-O |
| `instructions` | File › Print instructions | — (Instruction Maker is a tab) | — | — | a few times a model, each time the booklet is made again | Ctrl-P | Ctrl-P | Ctrl-P | Ctrl-P |
| `select_none` | Edit › Select nothing | — | — (Select None has none) | Ctrl-Shift-A, Select none | every few minutes | Ctrl-shift-A | Ctrl-shift-A | Ctrl-shift-A | Ctrl-shift-A |
| `select_alike` | Edit › Select by › Same part and colour | Shift-V cycles to it | — | — | every few minutes | alt-A | alt-A | alt-A | alt-A |
| `select_find` | Edit › Select by › Part number or name | — (its Ctrl-F searches the palette) | Ctrl-F, Find | — (F3 filters the part bin) | a few times a session | Ctrl-F | Ctrl-shift-F | Ctrl-F | Ctrl-F |
| `replace` | Build › Replace | — | — | — (a double click in the bin) | every few minutes | alt-R | alt-R | alt-R | alt-R |
| `grid` | View › Floor › Stud grid | — | — | G, the selection's editing grid | a few times a session | alt-G | alt-G | alt-G | alt-G |
| `reference` | Build › Make › Reference picture | — | — | — | once a build, again to move or scale it | alt-N | alt-N | alt-N | alt-N |
| `stability` | Tools › Check stability | — | — | — | a few times a model, after each section | alt-K | alt-K | alt-K | alt-K |
| `simulate` | Tools › Simulate mechanism | — | — | — | a few times a model, many while a mechanism is tuned | alt-U | alt-U | alt-U | alt-U |

LDCad's G and A are the editing grid and animation mode, as Alt-G and Alt-O are here, but
under LDCad's keys G stays the pick and A the move left: each is used every minute, and A
is one of W, A, S and D. So the stud grid and Motions keep the app's own keys there.

Print instructions… was Alt-B here, B for the booklet beside the timeline's B. When the
menus started over (menus2, 12-06) it took Ctrl-P, the print key of every app and of the
menus as drawn (studio2/menu.png); Alt-B is free again for anyone who sets it in the keys
sheet. Ctrl-P runs the row itself, as the tabs' keys and History's Ctrl-Alt-Z do: through
P's own handler it opened the Parts list instead (keys4fix).

## Given a key in round five (keys2, 2026-11-06)

The rest of what a builder reaches for once a model or more, which APP_UX5's walk found
with no key (its 9). Each has the same key under all four presets: none of the presets
gives these keys to anything, and none was a command's before. Into this model… was
planned here too, but it is not in this release (intomodel was taken out); it gets its key
when it returns. Its place went to Page setup…, new in the same round.

The app's own rule, Alt and the first free letter of the menu row, is kept where a letter
is free (Alt-X, Alt-Y, Alt-L); Render takes the wider 3D field's key, F9 (3ds Max's Render
Last, LightWave's and Modo's Render), as no LEGO® CAD keys it and Blender's F12 opens a
browser's developer tools. The sphere's own letters all have keys, so it sits beside the
box. Page setup's key on a Mac, Cmd-Shift-P, is Firefox's private window, which a page
never hears: it goes beside Alt-B, the booklet itself. The Library opens a model as Open
does, and so sits beside Ctrl-O, as a browser's own Library is Ctrl-Shift-O.

| Command | Menu | Studio | LeoCAD | LDCad | How often | Brickworks | Studio's keys | Mecabricks' | LDCad's | Why this key |
|---|---|---|---|---|---|---|---|---|---|---|
| `render` | Tools › Render | — | — (its POV-Ray and Blender Render have none) | — | once a model, again for each picture | F9 | F9 | F9 | F9 | the render key of 3ds Max, LightWave and Modo; Blender's F12 is a browser's |
| `render_queue` | Tools › Render queue | — | — | — | after Render, to see what waits | shift-F9 | shift-F9 | shift-F9 | shift-F9 | beside Render's F9 |
| `cut_box` | View › Cut away by › A box | — | — | — | a few times a model | alt-X | alt-X | alt-X | alt-X | Alt and the first free letter, boX; K then cuts away by it again |
| `cut_sphere` | View › Cut away by › A sphere | — | — | — | a few times a model | alt-Z | alt-Z | alt-Z | alt-Z | every letter of "sphere" has a key; Z beside the box's X |
| `cut_cylinder` | View › Cut away by › A cylinder | — | — | — | a few times a model | alt-Y | alt-Y | alt-Y | alt-Y | Alt and the first free letter, cYlinder |
| `booklet_page_setup` | Build › Booklet page › Page setup | — | — (Print and Print Preview have none) | — | once a booklet | Ctrl-shift-B | Ctrl-shift-B | Ctrl-shift-B | Ctrl-shift-B | B for the booklet, beside Alt-B, Instructions' key when this was chosen (Ctrl-P since menus2); the Mac's Cmd-Shift-P is Firefox's |
| `export_pickabrick` | File › Export › LEGO® Pick a Brick list (.csv) | — | — | — | once a model, again as it changes | alt-L | alt-L | alt-L | alt-L | Alt and the first free letter, LEGO®'s L; BrickLink's and Rebrickable's lists are on the parts list (P) |
| `library` | File › Import › Library | — | — | — | once a session | Ctrl-shift-O | Ctrl-shift-O | Ctrl-shift-O | Ctrl-shift-O | beside Open's Ctrl-O, as a browser's Library is Ctrl-Shift-O |

## Given a key with saved views (savedviews, 2026-11-06)

The views a person keeps with the model (View › Viewpoint) are looked from again many
times a session, as the views every model has are by the digits alone. Each of the
nine is Alt-Shift and its digit, beside the digits: Shift and
Ctrl-Shift with a digit are the colour keys, Ctrl and a digit is every browser's tab, and
Firefox on Linux keeps Alt and a digit. No preset gives Alt-Shift and a digit, nor Alt-V,
to anything. Save this view… is Alt and the first free letter of its row, V.

| Command | Menu | Studio | LeoCAD | LDCad | How often | Brickworks | Studio's keys | Mecabricks' | LDCad's | Why this key |
|---|---|---|---|---|---|---|---|---|---|---|
| `save_view` | View › Viewpoint › Save this view | — | — | — | a few times a model | alt-V | alt-V | alt-V | alt-V | Alt and the first free letter, View |
| `saved_view_1` | View › Viewpoint › Saved view 1 | — | — | — | many times a session | alt-shift-1 | alt-shift-1 | alt-shift-1 | alt-shift-1 | beside the digit, the views every model has |
| `saved_view_2` | View › Viewpoint › Saved view 2 | — | — | — | many times a session | alt-shift-2 | alt-shift-2 | alt-shift-2 | alt-shift-2 | as the first |
| `saved_view_3` | View › Viewpoint › Saved view 3 | — | — | — | many times a session | alt-shift-3 | alt-shift-3 | alt-shift-3 | alt-shift-3 | as the first |
| `saved_view_4` | View › Viewpoint › Saved view 4 | — | — | — | many times a session | alt-shift-4 | alt-shift-4 | alt-shift-4 | alt-shift-4 | as the first |
| `saved_view_5` | View › Viewpoint › Saved view 5 | — | — | — | many times a session | alt-shift-5 | alt-shift-5 | alt-shift-5 | alt-shift-5 | as the first |
| `saved_view_6` | View › Viewpoint › Saved view 6 | — | — | — | many times a session | alt-shift-6 | alt-shift-6 | alt-shift-6 | alt-shift-6 | as the first |
| `saved_view_7` | View › Viewpoint › Saved view 7 | — | — | — | many times a session | alt-shift-7 | alt-shift-7 | alt-shift-7 | alt-shift-7 | as the first |
| `saved_view_8` | View › Viewpoint › Saved view 8 | — | — | — | many times a session | alt-shift-8 | alt-shift-8 | alt-shift-8 | alt-shift-8 | as the first |
| `saved_view_9` | View › Viewpoint › Saved view 9 | — | — | — | many times a session | alt-shift-9 | alt-shift-9 | alt-shift-9 | alt-shift-9 | as the first |

## Given a key with Report a bug (bugreport, 2026-11-09)

While the beta is open a report is one press from anywhere: the top bar's Report a bug,
Help › Report a bug…, and this key, as Linear's and Figma's betas keep theirs in sight.
The field's own is a browser's (Chrome's Report an issue, Alt-Shift-I), which a page never
hears. Alt-Shift-R is R for Report beside Alt-R, Replace; no preset gives it to anything,
no browser keeps it, and R alone (turn the part in hand) and Shift-R (turn it back) are
told apart from it by Alt. It is kept with the beta shut: Help's row stays, and so does
its key.

| Command | Menu | Studio | LeoCAD | LDCad | How often | Brickworks | Studio's keys | Mecabricks' | LDCad's | Why this key |
|---|---|---|---|---|---|---|---|---|---|---|
| `report_bug` | Help › Report a bug | — | — | — | when something goes wrong | alt-shift-R | alt-shift-R | alt-shift-R | alt-shift-R | R for Report, beside Alt-R, Replace; Chrome's Alt-Shift-I is the browser's |

## Given a key with Find and replace (swapfind and smalls4, 2026-11-15)

Find and replace finds a part or a colour across the whole model, every sub-model too, as an
editor's Replace in files does across a project: VS Code's Ctrl-Shift-H. It sits beside
Hide's Ctrl-H; Shift-H alone stays Show only the selection. Until smalls4 the editing verbs
took any Shift-H, Ctrl or not, so the key showed only the selection and never opened the
bar. LDCad's keys give Ctrl-Shift-H to Show everything and Ctrl-H to bringing back the last
hidden, so neither H is free there. LDCad has no find and replace of its own. Its people
write LDraw in Notepad++ and VS Code, whose Ctrl-Shift-F finds across every file with
Replace beside it, and under LDCad's keys Ctrl-F already finds a part in the model: so
Ctrl-Shift-F.

| Command | Menu | Studio | LeoCAD | LDCad | How often | Brickworks | Studio's keys | Mecabricks' | LDCad's | Why this key |
|---|---|---|---|---|---|---|---|---|---|---|
| `find_replace` | Edit › Find and replace… | — | — | — (Ctrl-Shift-H shows all, Ctrl-H brings back the last hidden) | a few times a model | Ctrl-shift-H | Ctrl-shift-H | Ctrl-shift-H | Ctrl-shift-F | VS Code's Replace in files, beside Hide's Ctrl-H; LDCad's Hs are its own, so the Find in files of Notepad++ and VS Code there |

## Left without a key, on purpose

"Keyless under" names the presets a command has no key in; "all" is all four.

| Command | Menu | Studio | LeoCAD | LDCad | How often | Keyless under | Why |
|---|---|---|---|---|---|---|---|
| `import_ldraw` | File › Import › LDraw model (.ldr, .mpd) | — | — | — | once a model | all | a file chosen once, from File › Import |
| `import_io` | File › Import › BrickLink Studio model (.io) | — | — | — | once a model | all | a file chosen once, from File › Import |
| `import_lxf` | File › Import › LEGO® Digital Designer model (.lxf) | — | — | — | once a model | all | a file chosen once, from File › Import |
| `import_mesh` | File › Import › 3D model to brickify (.obj, .stl, .ply, .3mf, .vox, .fbx, .gltf, .glb) | — | — | — | once a model | all | a file chosen once, from File › Import |
| `versions` | File › Versions | — | — | — | rarely | all | an older save, looked for now and then |
| `compare` | File › Compare › Compare with | — | — | — | rarely | all | two versions side by side, now and then |
| `compare_sets` | File › Compare › Compare two sets or models | — | — | — | rarely | all | two sets or models side by side, now and then |
| `compare_set` | File › Compare › Compare with the set | — | — | — | rarely | all | a build checked against its set once it is built or changed |
| `import_into` | File › Import › Into this model… | — | — | — | once a model | all | a model chosen once, from File › Import, beside the other imports |
| `export_ldraw` | File › Export › LDraw model (.ldr, or .mpd with its sub-models) | — | — | — | once a model | all | made once a model is done |
| `export_io` | File › Export › BrickLink Studio model (.io) | — | — | — | once a model | all | made once a model is done |
| `export_3d` | File › Export › 3D model (.glb, .gltf, .obj, .stl) | — | — | — | once a model | all | made once a model is done |
| `export_picture` | File › Export › Picture of the model (.png) | — | — | — | once a model | all | made once a model is done |
| `export_bricklink` | File › Export › BrickLink wanted list (.xml) | — | — | — | once a model | all | made once a model is done |
| `export_all` | File › Export › All my models (.zip) | — | — | — | once a model | all | made once a model is done |
| `export_rebrickable` | File › Export › Rebrickable parts list (.csv) | — | — | — | once a model | all | made once a model is done |
| `export_submodels` | File › Export › Each sub-model as its own file (.zip) | — | — | — | once a model | all | made once a model is done; one sub-model alone is the model tree's right-click |
| `share` | File › Share | — | — | — | once a model | all | a link once a model is done |
| `together` | File › Build together | — | — | — | rarely | all | a session started once |
| `comments` | File › Comments | — | — | — | rarely | all | read when someone comments |
| `challenge` | Tools › This month's challenge… | — | — | — | rarely | all | once a month, from the bell or Find a command (polish6) |
| `challenge_enter` | Tools › Enter the challenge… | — | — | — | rarely | all | entering is a publish, once a model; Share's Enter does it (polish6) |
| `new_tab` | File › Tabs › New tab | — | — | — | a few times a session | Studio | under Studio's keys only: Ctrl-T is Studio's Add a step; the strip's + opens one |
| `clear` | File › Clear the baseplate | — | — | — | rarely | all | takes the whole model away; a key would be too easy to hit |
| `account` | Brickworks › Account | — | — | — | rarely | all | help and the app itself, not building |
| `select_submodel` | Edit › Select by › Same sub-model | — | — | — | a few times a model | all | only on a model with sub-assemblies |
| `lock` | Edit › Lock the selection | — | — | — | a few times a model | Studio | under Studio's keys only: L is Studio's Hide tool, and Studio has no lock |
| `paint` | Edit › Paint the selection | — (Studio leaves Paint with none) | — | — | every few minutes | Studio, LDCad | under Studio's keys, as Studio has none; under LDCad's, C centres the view |
| `finish_surfaces` | Edit › Finish the surfaces… | — | — | — | once a model | all | a pass over the whole model done once at the end, as a set designer finishes it; its bar lays it in one undo |
| `printed_versions` | Make › Printed versions | — | — | — | rarely | all | a maker of its own, opened once for what it makes |
| `brace` | (no menu row) | — | — | — | rarely | all | asks Claude to brace a weak part; on the part's own menu while Stress shows it weak |
| `step_new` | Build › Build steps › New step from selection | Ctrl-T, Add a step | — | — (its Ctrl-Insert appends a step: Next step here) | every few minutes | LDCad | under LDCad's keys only: Shift-N leaves nesting, and Ctrl-Insert ends a step |
| `booklet_turn_left` | Build › Booklet page › Step's view › Turn the view left | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_turn_right` | Build › Booklet page › Step's view › Turn the view right | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_tilt_up` | Build › Booklet page › Step's view › Look from higher | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_tilt_down` | Build › Booklet page › Step's view › Look from lower | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_this_view` | Build › Booklet page › Step's view › Use this view for the step | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_usual_view` | Build › Booklet page › Step's view › Usual view | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_zoom_in` | Build › Booklet page › Step's view › Zoom in | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_zoom_out` | Build › Booklet page › Step's view › Zoom out | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_bigger` | Build › Booklet page › Bigger on the page | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_smaller` | Build › Booklet page › Smaller on the page | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_new_page` | Build › Booklet page › Start a new page | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_alone` | Build › Booklet page › A page alone | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_parts` | Build › Booklet page › Parts list | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_callout` | Build › Booklet page › Callout | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_per_page` | Build › Booklet page › Steps a page | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_lay_out` | Build › Booklet page › Lay out the page | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_highlight` | Build › Booklet page › Outline new parts | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_pull` | Build › Booklet page › Pull out the selected parts | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_colours` | Build › Booklet page › Colour guide | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_actual_size` | Build › Booklet page › 1:1 guide | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_preview` | Build › Booklet page › Sub-model preview | — (its Instruction Maker keys only A and D, a step's page) | — | — | while a booklet is laid out | all | a step's look in the booklet, set while one is laid out; most are buttons on the timeline's Booklet row too |
| `booklet_tools` | Build › Booklet page › Booklet tools | — (Instruction Maker is a tab) | — | — | while a booklet is laid out | all | the tool bar's Booklet opens it, one click in sight; the booklet's key is Print instructions' Ctrl-P |
| `flex` | Make › Hose, tube or chain | — | — | — | a few times a model | all | a hose or chain once in a while; no field tool keys it |
| `reshape_flex` | Make › Reshape the hose or chain | — | — | — (Ctrl-F5 makes its path parts again) | a few times a model | Brickworks, Studio, LDCad | only with a hose or chain; Mecabricks' F under its keys |
| `fit_selection` | View › Fit the selection | — | — | C, centre on the selection | every few minutes | Brickworks, Studio, Mecabricks | F, Fit, fits the selection when there is one; LDCad's C under its keys |
| `fit` | View › Fit | — | — | — (its Z fits the model) | every few minutes | Mecabricks | under Mecabricks' keys only: F reshapes a hose, as Mecabricks' does |
| `floor_16` | View › Floor › Baseplate 16 × 16 | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_32` | View › Floor › Baseplate 32 × 32 | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_48` | View › Floor › Baseplate 48 × 48 | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_custom` | View › Floor › Baseplate, other size | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_grid` | View › Floor › Grid floor | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_none` | View › Floor › No floor | Ctrl-B, hide the ground (a switch) | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_2` | View › Floor › Baseplate colour › Green | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_10` | View › Floor › Baseplate colour › Bright Green | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_288` | View › Floor › Baseplate colour › Dark Green | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_19` | View › Floor › Baseplate colour › Tan | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_28` | View › Floor › Baseplate colour › Dark Tan | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_71` | View › Floor › Baseplate colour › Light Bluish Grey | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_72` | View › Floor › Baseplate colour › Dark Bluish Grey | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_378` | View › Floor › Baseplate colour › Sand Green | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_1` | View › Floor › Baseplate colour › Blue | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_15` | View › Floor › Baseplate colour › White | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_0` | View › Floor › Baseplate colour › Black | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_colour_7` | View › Floor › Baseplate colour › Light Grey | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_part` | View › Floor › The baseplate is part of the model | — | — | — | once a model | all | set once; the floor stays as it is |
| `floor_default` | View › Floor › Start new models on this floor | — | — | — | once a model | all | set once; the floor stays as it is |
| `cut_x` | View › Cut away by › A plane along X | — | — | — | a few times a model | all | K cuts away and Shift-K flips it; the axis is picked once a cut |
| `cut_y` | View › Cut away by › A plane along Y | — | — | — | a few times a model | all | K cuts away and Shift-K flips it; the axis is picked once a cut |
| `cut_z` | View › Cut away by › A plane along Z | — | — | — | a few times a model | all | K cuts away and Shift-K flips it; the axis is picked once a cut |
| `cut_ghosts` | View › Cut away by › Leave a ghost of what is cut away | — | — | — | a few times a model | all | K cuts away and Shift-K flips it; the axis is picked once a cut |
| `cut_grow` | View › Cut away by › Grow it a plate | — | — | — | a few times a cut | all | the wheel over a knob, or a knob dragged, sizes the shape a face at a time; Grow is the strip's button |
| `cut_shrink` | View › Cut away by › Shrink it a plate | — | — | — | a few times a cut | all | the wheel over a knob, or a knob dragged, sizes the shape a face at a time; Shrink is the strip's button |
| `stress` | View › Stress | — | — | — | a few times a model | all | Alt-K checks stability; Stress is the colour of it, looked at after |
| `weak_joints` | View › Overlays › Weak joints | — | — | — | once, kept | all | on as you build out of the box in Full, tinting a weak joint after each change; a look set once, as the floor is |
| `joint_marks` | View › Connection points | — | — | — | a few times a model | all | the marks shown with a part in hand, turned on to seat a hard joint and left on; it is a look set once, as the floor |
| `stud_map` | View › Stud directions | — | — | — | once a design | all | a check of which way studs face, looked at once and put away; it shares Stress's layer, and Stress has none either |
| `edges` | View › Edges and studs › Edges | — | — | — | once, kept | all | a look set once and kept on this machine, as the floor is; every picture and booklet is drawn whole whatever it says |
| `studs` | View › Edges and studs › Studs | — | — | — | once, kept | all | a look set once and kept on this machine, as the floor is; every picture and booklet is drawn whole whatever it says |
| `theme_system` | View › Theme › System | — | — | — | once, kept | all | light or dark chosen once and kept on this machine, as Settings, Look has it |
| `theme_light` | View › Theme › Light | — | — | — | once, kept | all | light or dark chosen once and kept on this machine, as Settings, Look has it |
| `theme_dark` | View › Theme › Dark | — | — | — | once, kept | all | light or dark chosen once and kept on this machine, as Settings, Look has it |
| `panel_parts` | View › Panels › Parts bin | — | — | — | once a session | all | a panel set once a session, and it stays |
| `panel_assistant` | View › Panels › Assistant | — | — | — | once a session | all | a panel set once a session, and it stays |
| `panel_properties` | View › Panels › Properties | — (Instruction Maker's inspector, Ctrl-Alt-2) | — | I, the information panel | once a session | all | a panel set once a session; I is X-ray here, used far more |
| `show_properties` | (no menu row) | — | — | — | rarely | all | on a part's own menu, in no menu of the bar |
| `panel_keys` | View › Panels › Key strip | — | — | — | once a session | all | a panel set once a session, and it stays |
| `panel_timeline` | View › Panels › Timeline panel | — | — | — | once a session | all | B shows the timeline and puts it away; folded to its bar once a session, or with every panel by Ctrl-\ |
| `collection` | File › My collection | — | — | — | rarely | all | the person's own bricks, looked at between builds |
| `collection_need` | Build › What do I need? | — | — | — | rarely | all | the person's own bricks, looked at between builds |
| `collection_build` | File › What can I build? | — | — | — | rarely | all | the person's own bricks, looked at between builds |
| `leave_assembly` | Build › Done editing the sub-assembly | — | — | Shift-N, leave nesting | a few times a model | Brickworks, Studio, Mecabricks | Esc leaves it once nothing else is up, and Esc is nobody's to set; LDCad's Shift-N under its keys |
| `make_unique` | Build › Make this copy unique | — | — | — | rarely | all | a big model's sections, now and then; Y and Shift-Y are the ones used often |
| `suggest_sections` | Build › Suggest sections | — | — | — | rarely | all | a big model's sections, now and then; Y and Shift-Y are the ones used often |
| `evaluate_section` | Build › Evaluate the section | — | — | — | rarely | all | a big model's sections, now and then; Y and Shift-Y are the ones used often |
| `put_back` | Build › Put every section back | — | — | — | rarely | all | a big model's sections, now and then; Y and Shift-Y are the ones used often |
| `panel_outliner` | View › Panels › Model tree | — | — | — | once a session | all | a panel set once a session, and it stays |
| `panel_colour` | View › Panels › Colour | — | — | — | once a session | all | a panel set once a session, and it stays |
| `reset_panels` | View › Panels › Reset panel layout | — | — | — | rarely | all | every panel back as it was at first, after a layout has gone wrong |
| `simple_mode` | the header's … (More on a phone), where the Simple and Full switch has no room | — | — | — | once a session | all | the header's Simple and Full switch is the way in, one tap; this row stands for it only where the switch is folded away |
| `minifig` | Make › Minifigure builder | — | — | — | a few times a model | Mecabricks, LDCad | under Mecabricks' and LDCad's keys M is their Move |
| `mosaic` | Make › Mosaic from a picture | — | — | — | rarely | all | a maker of its own, opened once for what it makes |
| `part_maker` | Make › Part maker | — | — | — | rarely | all | a maker of its own, opened once for what it makes |
| `print_part` | Make › Print on a part | — | — | — | rarely | all | a maker of its own, opened once for what it makes |
| `sticker` | Make › Put a sticker on | — | — | — | rarely | all | a maker of its own, opened once for what it makes |
| `sticker_sheet` | Make › Sticker sheet | — | — | — | rarely | all | opened to print the sheet, once a model has its stickers |
| `mode_select` | Tools › Select tool | V, Default select mode | — | — | every few minutes | LDCad | under LDCad's keys only: V is LDCad's projection |
| `mode_pan` | View › Pan tool | — | — | — | a few times a session | Studio, LDCad | under Studio's keys H is Hinge; under LDCad's H hides |
| `mode_zoom` | View › Zoom tool | — | — | — | a few times a session | LDCad | under LDCad's keys only: Z fits, as LDCad's does |
| `render_views` | View › Viewpoint › Render each saved view | — | — | — | once a model, again as it changes | all | a batch put in the render queue once a model; each saved view's picture is Render's Camera, under F9 |
| `hidden_colours` | Tools › Colour the hidden parts | — | — | — | once a model | all | a big model's hidden parts, coloured once |
| `reseat` | Tools › Seat parts on their studs | — | — | — | rarely | all | a repair after an import |
| `connector` | Tools › Connect your AI | — | — | — | rarely | all | set up once |
| `sound` | Tools › Sound | — | — | — | once, kept | all | every sound on or off at once, kept; the status line's speaker is the same switch, one click in sight |
| `sound_settings` | Tools › Sound and touch… | — | — | — | rarely | all | a page of Settings, each sound and a phone's buzz set once |
| `search_parts` | Help › Search the parts | — | — | — | every few minutes | all | / does it, a key of the keymap's own (the keys sheet's "search the parts"); this row is the radial menu's Search and Help's |
| `tour` | Help › Take the tour | — | — | — | rarely | all | help and the app itself, not building |
| `check_updates` | Help › Check for updates | — | — | — | rarely | all | help and the app itself, not building |
| `reinstall` | Help › Reinstall Brickworks | — | — | — | rarely | all | help and the app itself, not building |
| `restart` | Help › Restart Brickworks | — | — | — | rarely | all | help and the app itself, not building |
| `docs` | Brickworks › Documentation | — | — | — | rarely | all | help and the app itself, not building |
| `website` | Brickworks › Brickworks website | — | — | — | rarely | all | help and the app itself, not building |
| `beta_hub` | Brickworks › Beta hub | — | — | — | rarely | all | help and the app itself, not building |
| `feedback` | Brickworks › Send feedback | — | — | — | rarely | all | help and the app itself, not building |
| `about` | Brickworks › About Brickworks | — | — | — | rarely | all | help and the app itself, not building |
| `back_to_site` | Brickworks › Back to brickworks.diy | — | — | — | rarely | all | help and the app itself, not building |
