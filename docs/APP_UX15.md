# The app as an LDraw expert meets it, round fifteen: the first 15 minutes

Written 2026-12-25 by uxplan15 against `pre261` at `da08366c6`, which is
what ships next. [APP_UX14.md](APP_UX14.md) judged every feature against the
best product; [APP_UX.md](APP_UX.md) to [APP_UX13.md](APP_UX13.md) are the
rounds before it. The next round, [APP_UX16.md](APP_UX16.md), walks a
newcomer's first build and what brings them back.

On Tuesday 5 and Wednesday 6 January 2027 the owner posts a feedback request
on the LDraw forums and on Eurobricks' Digital LEGO® forum. The drafts are in
[LAUNCH_DAY.md](LAUNCH_DAY.md) § "What: the posts, ready to paste", not in
ANNOUNCE.md, which is about the site's own announcements. The first people to
arrive will know the LDraw file format cold. They use LDCad, MLCad, LeoCAD,
Studio and LPub3D. This round walks their first 15 minutes for real, from the
post's link onwards. It ranks what would embarrass us in front of them, so the
fixes can land before 5 January.

## The answer, short

- **Their files come back whole. That is the strongest thing we can show
  them.**
  - **The test files.** Seven real files went through the studio in a
    browser:
    - LDraw's own sample car;
    - four from the Official Model Repository (10179, 10283, 5540's plane,
      8063);
    - two files made for this round. One carries meta lines from five
      editors: LDCad, LPub3D, MLCad, LeoCAD and BFC. It also has colours 16,
      24, 0x2FF8000 and a local `!COLOUR`, an unofficial part carried in the
      file and a missing part. The other has CRLF endings, tabs, trailing
      spaces, names in the wrong case, nesting and a sub-model nothing
      places.
  - **Unedited.** Of 59,847 lines, every one came back. Six files were
    byte for byte the same.
  - **Edited.** Six files were exported again after an edit: a move and an
    add; an add inside a sub-model used twice; two deletes; a 45° turn; a
    repaint of 24 parts; a step move. Only the lines each edit touched
    differed. No line was rewritten just for its number formatting. The
    order of the `0 FILE` sections never changed.
  - **The one exception.** Opening a second model whose title is also
    "main" added a line of our own, `0 !BRICKWORKS TITLE main 2`, to an
    unedited file.
- **What would embarrass us, worst first:**
  1. **The file's name is lost.** 10179-1.mpd comes back as `main.mpd`. Two
     OMR files open as tabs called "main" and "main 2" (577 of the 1,576
     OMR files have "main" as their title line). The second gets the
     stray title line above. If shared, it would be called "main 2".
  2. **A dialog offers to move the author's parts.** Opening the official
     10179 file brings up "Loose parts: One part in this model sits a
     fraction of a stud off its studs, as models saved before 10 October
     2026 can". The yellow default, "Seat them on their studs", moves that
     part. The dates are our own history, and this person has none with us.
  3. **A warning about lost lines that is false.** We added a part inside a
     sub-model used twice. The status bar then said "saving 'Tow Truck'
     writes it afresh: 1 of its file's lines won't be kept · 1 comment". The
     export kept every line.
  4. **The numbers aren't LDraw's.** The inspector shows a part written at
     `40 0 -60` as X 2, Y 3, Z 3, in "studs · plates", with Y up and Z the
     other way round. There is no LDU and no colour code ("Unknown 500",
     "Light Grey"). There is no 1 LDU step and no 22.5° turn. And
     "3001.dat" finds nothing.
- **Where they arrive.** The post links `/app`. Its Welcome offers "Build
  your first model: a small house" first, and opening a file takes three
  presses. `/open-ldraw` is the page made for these people, and it says
  plainly what comes over and what doesn't. Nothing links to it from the
  post.
- **Level or ahead of their tools, as they will find it:**
  - opening 10179 (5,266 parts) in about 13 s, even on this loaded box;
  - a missing part named in a dialog and kept in the file;
  - steps read from `0 STEP`;
  - every step operation LDCad has, with keys;
  - editing a sub-model in place, with its copies following;
  - finding a part by number (3024, 32523, 3626c);
  - keys like LDCad's at one choice;
  - 1,575 OMR sets in a Library, each one credited.
- **The plan: eight units, ranked at the end.** filename, looseask and
  truewarn first, then lduinspector, ldrawdoor, modeltree, filecredit and
  savetofile.

## How it was walked

- **The studio.** This was the web build that ships next: rel-m534's own
  local export, from its locked snapshot at `e0a257087`. That differs from
  `da08366c6` only in `tools/web/seo_check.mjs`. It was copied into this
  worktree's `build/web` and served by the local relay (`relay_server.mjs
  --static`), which is read-only. Nothing ran against brickworks.diy.
- **The browser.** One Chromium on SwiftShader at 1920×1080, the size of a
  CAD user's desk monitor, in a fresh profile and signed out, as the post's
  reader arrives. It was held open under `heavy` by
  `bench/results/uxplan15-2026-12-25/drive.mjs`. Every act was a mouse
  press or key at a drawn place, one at a time, looked at before the next.
  The page was read only to find where controls are drawn and what the
  status bar said.
- **The files.** All are in `bench/results/uxplan15-2026-12-25/files/`.
  - From `vendor/omr`: 10179-1.mpd (UCS Millennium Falcon, 9,810 lines),
    10283-1.mpd (NASA Space Shuttle Discovery, 36,038 lines), 5540-1_Plane.mpd
    (959 lines, 127 `!LPUB` lines) and 8063-1.mpd (12,790 lines, 825
    comments).
  - From `vendor/ldraw/models`: car.ldr.
  - Made for this round: `expert_meta.mpd` and `expert_order.mpd` (CRLF).
  - Each was opened through Open… › From a file and exported through
    File › Export › LDraw model, unedited and then edited. The download was
    diffed against the original by `tripdiff.py`, which counts lines kept,
    changed, rewritten only in number formatting, lost and added, by kind of
    line.
- **The other tools** were judged only from their public manuals, help
  pages and release notes (Sources, below). None was installed.
- **The box** ran at a load of 55 to 127 on 24 cores. Seconds are this box's
  under SwiftShader, not a person's; counts and bytes are exact.

## The 15 minutes, as walked

| min | what the expert did | what they saw | against their tools |
|---|---|---|---|
| 0 | Clicked the post's link (`/app`) | The studio came up in 19.4 s. The Welcome offered "Build your first model", "Start from a blank plate" and "Open a file: Studio, LDraw or Brickworks". The parts bin shows LDraw numbers under every name (`01_arrive.png`) | LDCad first asks where the library is, then shows "getting started" [ldcad-start]. Studio offers its snail tutorial [studio-welcome]. Ours needs no library and no install; the word LDraw is in the third row |
| 1 | Open a file | Not the file picker but an Open dialog of examples, with "From a file…" at its head (`02_open_dialog.png`). Three presses to a picker | A desktop editor's Open is the picker itself |
| 2 | Opened `expert_meta.mpd` | "Missing and moved parts: 1 number with no file in the library, kept in the file and not shown. 99999", with Search beside it (`03_meta_opened.png`). The carried part drew. The direct colour drew orange. The local colour 500 drew magenta | **level** with LeoCAD's placeholders [leocad-history 0.76], and it says more |
| 3 | Model tab, Steps tab | The tree is a tally by part ("Brick 2×4 ×3"), with the sub-model shown by its description. Five steps, as the file's `0 STEP` lines set them (`04_meta_model_tab.png`, `05_meta_steps_tab.png`) | LDCad lists the file's models [ldcad-adv]; MLCad's parts list is the file's lines [mlcad-2] |
| 4 | File › Export | "LDraw model (.ldr, or .mpd with its sub-models)" first, then Studio, 3D, picture, four parts lists, each sub-model as its own file (`07_export_menu.png`) | **ahead** (COMPETITIVE.md's files row) |
| 5 | Exported unedited, then diffed | Byte for byte the same | **ahead**: no other editor's docs promise a byte-for-byte save; LeoCAD's notes keep comments since 0.82 [leocad-history] |
| 6 | Picked a brick | Inspector: "Brick 2×4, 3001 · 4 × 2 studs", colour "Red", Position X 2, Y 3, Z 0 in "studs · plates" (`09_select_red.png`, `10_units_click.png`) | Studio types the position in LDU, "A positive Y means the location is below the ground" [studio-move]. LDCad's Ctrl+M and Ctrl+R take numbers and a matrix [ldcad-basic, ldcad-adv] |
| 7 | Arrow key, then typed Z 3 | "No room that way" (the arrow hit a brick); then "Moved to 2, 3, 3" (`11_arrow_right.png`) | Studio nudges 4/8/20 LDU [studio-move] |
| 8 | Searched 3024 | One card, "Plate 1×1 3024 · +20 prints and versions inside" (`13_search_3024.png`) | **ahead**: Studio searches BrickLink numbers only [studio-ids]; LDCad's number search is off by default [ldcad-faq] |
| 9 | Placed it; exported again | 1 changed line, 1 added, all else kept (`15_placed_3024.png`) | **ahead** |
| 10 | Opened `expert_order.mpd` (CRLF, odd names) | It opened in a tab of its own, and its unedited export was identical, CRLF included. The tree is alphabetical and shows "a wheels (copy 2)". The unplaced "spare parts.ldr" is nowhere (`17_order_opened.png`, `18_order_model_tab.png`) | LDCad: "displays all the models contained in the current file" [ldcad-adv] |
| 11 | Double-clicked "Z Chassis" and added a plate | Breadcrumb "Tow Truck › Z Chassis", "its copy follows", Done; both copies got the plate. The status bar: "writes it afresh: 1 of its file's lines won't be kept · 1 comment" (`19_dblclick_submodel.png`, `21_sub_placed.png`) | **level** with LeoCAD 19.07's in-place editing [leocad-history]; the warning is false (F3) |
| 12 | Ctrl+S | "Saved 'Tow Truck'", in the browser. No file came back. "Only in this browser · Keep it on every device: free" (`22_ctrl_s.png`) | Every desktop editor's Save writes the file it opened |
| 13 | Opened 10179-1.mpd | 13 s to "Opened 5266 parts". Then "Loose parts … as models saved before 10 October 2026 can", with "Seat them on their studs" in yellow (`23_falcon_opened.png`). The tab is called "main" | No editor's documented open moves a part |
| 14 | Turned the view, looked at snap and turn | Right-drag orbits (`25_falcon_rightdrag.png`). Snap: Stud, ½ stud, ½ plate, Free. Turn: 90°, 45°, 15°, 5° (`26_snap_menu.png`, `27_turn_menu.png`) | Studio's Fine grid is 1 LDU [studio-grid]; LDCad's default grid is 10;8;10 and fine 1;1;1, with a 15° step [ldcad-adv, ldcad-basic]; LeoCAD snaps 22.5° [leocad-history 18.01] |
| 15 | F1, then Keys like | Every key, searchable, and "Keys like: Brickworks, BrickLink Studio, Mecabricks, LDCad" (`28_f1_keys.png`, `29_keys_like.png`) | **ahead**; no LeoCAD or MLCad preset |

Past the 15 minutes we also opened 10283 (77 s, its carried parts fetched),
5540's plane (2.5 s), 8063 (12 s) and the car (1.9 s). We ran the booklet,
Share, the parts list, the Library and About, and edited four more files.
Those are the findings below.

## The round trip

**Every line, unedited** (lines by kind in each original; "kept" is all of
them unless the last column says otherwise):

| file | lines | header | type 1 part | type 1 sub-model | 2-5 | STEP | ROTSTEP | BFC | `!LPUB` | `!LDCAD` | `!LEOCAD` | MLCad | `!TEXMAP` | `!COLOUR` | comment | `0 FILE` | blank | came back |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| expert_meta.mpd (made, LF) | 92 | 19 | 15 | 1 | 12 | 8 | 2 | 3 | 10 | 4 | 5 | 4 | 0 | 1 | 1 | 5 | 2 | identical |
| expert_order.mpd (made, CRLF) | 62 | 23 | 11 | 5 | 0 | 10 | 0 | 0 | 3 | 0 | 0 | 0 | 0 | 0 | 1 | 4 | 5 | identical |
| 10179-1.mpd (OMR) | 9,810 | 1,286 | 4,214 | 331 | 2,171 | 903 | 0 | 18 | 0 | 28 | 0 | 0 | 0 | 0 | 155 | 212 | 492 | identical |
| 10283-1.mpd (OMR) | 36,038 | 1,222 | 2,801 | 231 | 29,183 | 746 | 0 | 122 | 0 | 158 | 0 | 0 | 3 | 0 | 163 | 234 | 1,175 | **+1 line**: `0 !BRICKWORKS TITLE main 2` |
| 5540-1_Plane.mpd (OMR) | 959 | 122 | 339 | 20 | 103 | 48 | 3 | 13 | 127 | 0 | 0 | 7 | 0 | 0 | 45 | 18 | 114 | identical |
| 8063-1.mpd (OMR) | 12,790 | 119 | 1,164 | 25 | 10,048 | 168 | 0 | 11 | 0 | 107 | 0 | 2 | 0 | 0 | 825 | 21 | 300 | identical |
| car.ldr (LDraw's sample) | 96 | 3 | 61 | 0 | 0 | 8 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 7 | 0 | 17 | identical |
| **all seven** | **59,847** | 2,794 | 8,605 | 613 | 41,517 | 1,891 | 5 | 167 | 140 | 297 | 5 | 13 | 3 | 1 | 1,197 | 494 | 2,105 | 59,847 kept, 1 added |

"MLCad" counts `GHOST`, `MLCAD`, `BUFEXCHG` and `GROUP` lines. "header" counts
each section's first line, `Name:`, `Author:`, `!LDRAW_ORG`, `!LICENSE`,
`!HISTORY`, `!CATEGORY`, `!KEYWORDS`, `!THEME` and `!CMDLINE`. Line endings
came back as they went: 62 CRLF in `expert_order.mpd`, none in
`expert_meta.mpd`, 9,810 in 10179. Tabs and trailing spaces were kept too.

**After an edit** (everything not named here kept byte for byte, in its
place):

| file | the edit | changed | lost | added |
|---|---|---|---|---|
| expert_meta.mpd | a 3001 moved by typing Z 3 in the inspector; a 3024 placed | 1 type 1 part (only its z: `40 0 0` → `40 0 -60`) | 0 | 1 type 1 part, in the step it was put down in |
| expert_order.mpd | a 3024 placed inside "Z Chassis", which is placed twice; then Save | 0 | 0 | 1 type 1 part, in Z Chassis' own section |
| 10179-1.mpd | the Chewbacca sub-model's reference deleted | 0 | 1 type 1 sub-model | 0 |
| 10283-1.mpd | a nested sub-assembly turned 45° (R); another deleted | 1 type 1 sub-model (new place and matrix) | 1 type 1 sub-model | 1 other: `0 !BRICKWORKS TITLE main 2` |
| 5540-1_Plane.mpd | a sub-assembly painted Blue ("Painted 24 parts") | 18 type 1 parts (only the colour field) | 0 | 0 |
| car.ldr | the windscreen moved to the next step (Shift+]) | 0 | 1 type 1 part | 1 type 1 part: the same bytes, one `0 STEP` later |

- **Meta lines:** 140 `!LPUB`, 297 `!LDCAD`, 13 MLCad, 5 `!LEOCAD`, 167
  `BFC`, 3 `!TEXMAP` and 1,197 comments. None changed, moved or was lost in
  any of the 13 exports. That holds for LPub's `MULTI_STEP` and `BUILD_MOD`
  blocks, `ROTSTEP … ABS` and `END`, both halves of the `BUFEXCHG` pair,
  and `GHOST` and `MLCAD HIDE`.
- **Colours:** 16 and 24 were kept as written. `0x2FF8000` was kept and
  drawn orange. The local `!COLOUR … CODE 500` was kept but drawn magenta
  and named "Unknown 500" (F10).
- **Order of the sub-models:** the order of the `0 FILE` sections was the
  same in all 13 exports. Unplaced sections ("spare parts.ldr", 10179's
  hose) were kept.
- **Precision:** 0 lines were rewritten only for their numbers. The one
  line a turn rewrote carries six significant figures, with float rounding
  showing: `0.707107 0.19799 -0.678822 -0.19799 0.977037 0.0787297
  0.678823 0.0787297 0.73007`. The same magnitude is written as
  `-0.678822` and `0.678823`, and positions get four decimals
  (`-64.3714`). An expert will see the rounding, but only on the line they
  changed.
- **The numbers come from** `bench/results/uxplan15-2026-12-25/trips.json`
  (`tripdiff.py --json` over each pair). `trips_summary.txt` has a line per
  export, and `trips_kinds.md` the table above.

## The findings

Each finding gives what the expert did and what they saw (with a screenshot
under `bench/results/uxplan15-2026-12-25/out/walk/shots/`, each one looked
at). Then it gives what the best tool does, the one change, and a bar that
can pass.

### F1. The file's name is lost, and a line of ours gets in (rank 1)

- **Did:** opened 10179-1.mpd, then 10283-1.mpd, and exported each without
  touching it.
- **Saw:**
  - The tabs read "main" and "main 2" (`32_shuttle_opened.png`). Both
    files' title lines say "0 main", as 577 of the 1,576 OMR files'
    do.
  - The exports were offered as `main.mpd` and `main 2.mpd`.
    `expert_meta.mpd` came back as `Round trip test meta lines from five
    editors.mpd`.
  - The second file gained `0 !BRICKWORKS TITLE main 2` as its third line.
    It came from the tab's name made unique (`model_store.gd`
    `TITLE_META`), so this unedited file is the one of seven that wasn't
    byte for byte.
  - Share pre-fills the name as "main 2" (`52_share_shuttle.png`).
  - The Library knows the same file as "10283-1 NASA Space Shuttle
    Discovery" (`63_library_10283.png`).
- **The best tools:** a desktop editor's Save writes the file it opened,
  under its own name, and its window says which file it is.
- **One change:** a model opened from a file goes by that file's name, in
  its tab, its Export name and its Share name. The title line stays as the
  file wrote it. A clash between two titles is settled in the tab label
  only, never in the file.
- **Bars:**
  - 10179-1.mpd and 10283-1.mpd opened in one tab strip read "10179-1" and
    "10283-1";
  - Export › LDraw model offers `10179-1.mpd`, `10283-1.mpd` and
    `expert_meta.mpd`;
  - all seven files of this round come back byte for byte unedited: 59,847
    of 59,847 lines, 0 added, by `tripdiff.py`.

### F2. "Loose parts" offers to move an official model's part (rank 2)

- **Did:** opened 10179-1.mpd from disk.
- **Saw:** a dialog over the model (`23_falcon_opened.png`):
  - "Loose parts: One part in this model sits a fraction of a stud off its
    studs, as models saved before 10 October 2026 can".
  - "Leave them", and "Seat them on their studs" in yellow.
  - It comes from `src/ui/seat_offer.gd`, made for Brickworks' own saves
    from before 2026-10-10. It is asked of every model that opens, so the
    LDraw community's reviewed files get it too.
- **The best tools:** no editor's documented open moves a part. LeoCAD's
  instinct runs the other way: "Insert placeholder pieces when loading files
  with pieces not in the library so they are not deleted when saving"
  [leocad-history 0.76].
- **One change:** ask only of a model Brickworks itself wrote before
  2026-10-10. A file from anywhere else opens with its parts where its
  author put them, and nothing is asked.
- **Bars:**
  - 10179-1.mpd opens with no dialog and its export is identical;
  - `seat_offer_probe`'s old Brickworks model is still asked, and still
    seats.

### F3. A warning of lost lines that the export does not lose (rank 3)

- **Did:** in `expert_order.mpd`, double-clicked "Z Chassis" (placed twice)
  and put a 3024 on it.
- **Saw:**
  - The status bar said: "After this change, saving 'Tow Truck' writes it
    afresh: 1 of its file's lines won't be kept · 1 comment"
    (`21_sub_placed.png`).
  - The console said why: "written as live writes it, not a patch: a new
    part in one copy of a sub-model and not another". That was the moment
    before the copy followed.
  - The export, before and after Save, lost nothing: 1 line added, 62 of 62
    kept.
- **The best tools:** LeoCAD keeps comments quietly [leocad-history 0.82].
  LDCad warns only about blocks it generated itself, which it "might
  replace / remove when saving" [ldcad-meta].
- **One change:** say lines will go only when the text that will be written
  loses them. Judge it once the edit is complete, not while a copy is
  catching up.
- **Bars:**
  - this walk's edit says nothing about lost lines;
  - in a case that does write afresh, the number said equals the lines the
    export loses, by `tripdiff.py`.

### F4. The numbers an expert reads aren't LDraw's (rank 4)

- **Did:** picked the brick written `1 4 40 0 0 …`, typed Z 3, then
  searched for "3001.dat" and looked at the colour names.
- **Saw:**
  - Position X 2, Y 3, Z 0, in "studs · plates" (`10_units_click.png`). Y
    is "Up from the baseplate, in plates" and Z 3 wrote z = -60. Nothing
    switches it to LDU.
  - Colours by name only: "Red", "Light Grey", "Trans Very Light Blue",
    "Unknown 500" (`58_magenta_colour.png`, `59_colour24_part.png`,
    `47_car_select.png`).
  - Snap: Stud, ½ stud, ½ plate, Free. Turn: 90°, 45°, 15°, 5°
    (`26_snap_menu.png`, `27_turn_menu.png`).
  - "3001.dat" gave "No part answers '3001.dat': try fewer words", where
    32523 and 3626c each found their part first (`55_search_sheet.png`).
- **The best tools:**
  - Studio lets you "directly edit the coordinates … (in LDU)", and "A
    positive Y means the location is below the ground" [studio-move]. Its
    Fine grid is "one LDU" [studio-grid].
  - LDCad's dialogs take numbers and a "rotation matrix" [ldcad-adv]. Its
    grid is 10;8;10 by default and 1;1;1 fine [ldcad-adv].
  - LeoCAD "Changed position units to match LDraw" (0.76) and snaps 22.5°
    (18.01) [leocad-history].
  - MLCad searches by part number [mlcad-3].
- **One change:** an LDU switch on the inspector's Position. Shown, the
  line's own x, y and z appear as written, Y down, and can be typed. The
  colour gets its LDraw code beside its name ("4 Red"). Snap gains 1 LDU
  and Turn gains 22.5° and 1°. Search reads `3001.dat`, `parts\3001.dat`
  and `3001.DAT` as 3001.
- **Bars:**
  - the brick written `1 4 40 0 -60 …` shows X 40, Y 0, Z -60 in LDU;
  - typing Z -80 exports `1 4 40 0 -80 1 0 0 0 1 0 0 0 1 3001.dat` and
    changes no other line;
  - the colour reads "4 Red", and the local one reads "500";
  - the three spellings each put Brick 2×4 first;
  - Turn 22.5° on a 3001 writes a matrix of 0.92388 and ±0.382683 about Y
    (`0.92388 0 0.382683 0 1 0 -0.382683 0 0.92388` or its mirror), to 6
    figures.

### F5. The door: the post links `/app`, not the page made for LDraw people (rank 5)

- **Did:** clicked the LDraw forum post's link, `https://brickworks.diy/app`.
- **Saw:**
  - A Welcome whose first door is "Build your first model: A small house,
    one part at a time" (`01_arrive.png`). LDraw is named once, in the third
    row.
  - Opening a file takes three presses (`02_open_dialog.png`).
  - About credits the LDraw Parts Library but names no library update
    (`61_about.png`).
  - Meanwhile `/open-ldraw` (read with curl on 2026-12-25) says "Open an
    LDraw .ldr or .mpd file in your browser". It says what comes over
    ("Files from LDCad, LeoCAD, MLCad, Bricksmith or Studio's LDraw
    export"), what doesn't, and has a drop zone. But it does not give the
    byte-for-byte promise or the library's date. It also says "A browser
    cannot write over the file you dropped", which Chromium's file handles
    allow (F8).
- **The best tools:** LDCad starts by asking for the library and shows
  "getting started" [ldcad-start]. Studio prompts its tutorial
  [studio-welcome]. Neither has a page for bringing your file. Ours exists
  and isn't linked.
- **One change:** the LDraw forum post links `/open-ldraw`. That page's
  first screen states the round trip as this round measured it, and the
  library update. About names the update too.
- **Bars:**
  - `LAUNCH_DAY.md`'s LDraw post links `https://brickworks.diy/open-ldraw`;
  - at 1280×800, `/open-ldraw` shows "byte for byte" and the official
    library's update (2026-11) above the fold;
  - Help › About names it.

### F6. The Model tab is a tally, not the file's sub-models (rank 6)

- **Did:** opened the Model tab on `expert_order.mpd`, 10179 and 5540.
- **Saw:**
  - Sub-models sorted by name (a, m, Z) instead of the file's order (Z, m,
    a). They are shown by description, and a second use is listed as
    "a wheels (copy 2)", which reads like a second sub-model in the file
    (`18_order_model_tab.png`). 10179 shows "subModel-12 (copy 4)"
    (`71_falcon_back.png`).
  - "spare parts.ldr", which nothing places, is nowhere. It is kept in the
    file, but no one can open it.
  - Part rows give no number.
  - On 5540, the tree says "Model 358" while the inspector says "252 parts"
    (`69_plane_tree.png`, `68_plane.png`). 110 of the 358 are the segments
    of two flexible hoses. Nothing says which count is which.
- **The best tools:** LDCad's models group "displays all the models
  contained in the current file", each opened by its wrench [ldcad-adv].
  MLCad picks from an "Active Model" list and orders it by "Model
  Sequence" [mlcad-a3]. LeoCAD reorders its Model List by dragging
  [leocad-history 26.09].
- **One change:** list the file's sub-models once each, by file name, in
  file order, with a use count. Unplaced ones are listed as "not placed"
  and open alone. Part rows show their number, and the counts say parts
  or lines.
- **Bars:**
  - `expert_order.mpd` reads "Z Chassis.ldr ×2, m cab.ldr, a wheels.ldr ×2,
    spare parts.ldr (not placed)" in that order, with no "(copy 2)";
  - pressing "spare parts.ldr" opens it with its one 3001;
  - 5540 says 252 parts and 358 LDraw lines in one place.

### F7. Share credits the person sharing, not the file's author (rank 7)

- **Did:** opened 10283-1.mpd from disk and pressed Share, then More options.
- **Saw:**
  - The name "main 2"; Licence "CC BY 4.0: Anyone may share it, change it
    and build on it, crediting you" (`52_share_shuttle.png`,
    `53_share_shuttle_more.png`).
  - "Enter Winter village" one press away, which "lists it in the gallery
    with your name on it" (`54_share_shuttle_more2.png`).
  - Meanwhile the file says `0 Author: Orion Pobursky [OrionP]` and `0
    !LICENSE Redistributable under CCAL version 2.0`. The app's own Library
    card for the same model says "by Orion Pobursky · CCAL 2.0"
    (`63_library_10283.png`).
  - Only a model opened from the Library carries a credit line
    (`api/_omr_credit.js`: "never what the file says of itself, which
    anyone can type").
- **The best tools:** LDraw's own OMR credits each model's author. The
  CCAL 2.0 licence asks for attribution.
- **One change:** a file opened from disk that matches a Library model is
  credited as the Library open is, with the same name, author and licence.
  The server already holds the match rules (`_omr_credit.js`), so the app
  only has to send what it opened.
- **Bars:**
  - Share on 10283-1.mpd from disk shows the name "NASA Space Shuttle
    Discovery", "by Orion Pobursky" and CCAL 2.0;
  - on a relay with `--live-db` and a throwaway account, the published page
    credits him;
  - `tests/test_modelled_by.py`'s forged credit still gets nothing.

### F8. Ctrl+S never gives the file back (rank 8)

- **Did:** after editing `expert_order.mpd`, pressed Ctrl+S.
- **Saw:** "Saved 'Tow Truck'", kept in this browser, and the pill "Only in
  this browser · Keep it on every device: free" (`22_ctrl_s.png`). The
  `.mpd` on disk never changes. The way back is File › Export › LDraw
  model, as `/open-ldraw` says.
- **The best tools:** every desktop editor's Save writes the file. In a
  browser, Chromium's File System Access API gives the page a handle to a
  file the person picked, which it may write back with their permission.
- **One change:** in Chromium browsers, From a file… opens through
  `showOpenFilePicker` and keeps the handle. Save then writes the `.mpd`
  back, asking once, in the same bytes Export gives. Elsewhere Save stays
  as it is, and `/open-ldraw`'s sentence changes to match.
- **Bars:**
  - in Chromium, open `expert_order.mpd`, add a part and press Ctrl+S: the
    file on disk equals Export's download byte for byte, and no download
    is asked for;
  - in Firefox, Save keeps it in the browser as today.

### F9. The booklet doesn't read LPub3D's own lines (not ranked)

- **Did:** opened the Booklet on 5540's plane, whose file has 127 `!LPUB`
  lines, and on `expert_meta.mpd`.
- **Saw:**
  - Paper "Booklet, 269 × 199 mm, Landscape" where the file says `0 !LPUB
    PAGE SIZE GLOBAL 8.2677 11.6929 A4` (`39_plane_booklet.png`,
    `40_plane_page_setup.png`).
  - Step 2's parts list has 7 entries, including the 3005 the file puts
    inside `0 !LPUB PLI BEGIN IGN` (`43_meta_booklet_step2b.png`).
  - The lines themselves are kept: the round trip above.
- **The best tools:** LPub3D's own commands set the page and leave parts
  out of a step's list [lpub-meta].
- **One change:** read `PAGE SIZE`, the orientation, and `PLI BEGIN
  IGN`/`END` (and `PART BEGIN IGN`) into the booklet's setup.
- **Bar:** 5540's booklet opens on A4 portrait; `expert_meta.mpd`'s step 2
  lists 6 parts.

### F10. Smaller things an expert will notice (not ranked)

- **A local `0 !COLOUR` is drawn as "Unknown 500" in magenta**
  (`58_magenta_colour.png`). The spec's colour extension says colour
  definitions "will be passed to subfiles" [ldraw-colour]. Four of the
  1,576 OMR files carry one.
- **`0 !LEOCAD PIECE HIDDEN` is drawn**, and both halves of an LPub
  `BUILD_MOD` (before and after) are drawn, overlapping. The Tow Truck shows
  16 parts where LPub3D would show 15 at a time.
- **The Steps tab showed the last model's steps** ("Updating the steps…"
  over the meta test's five) for a few seconds after a switch to the Falcon
  (`30_falcon_steps_tab.png`).
- **The cube's fit takes in the floor**, so a big model sits small in the
  view (`24_falcon_fit.png`).
- **Collision refuses an expert's turn.** R on a sub-assembly that would
  touch something says "No room to turn it there … it is in hand, turned:
  click where it goes". A typed 22.5° on the car's windscreen said "No room
  to turn it there". LDCad and LeoCAD have no collision; Studio's is
  optional [COMPETITIVE.md].
- **Drag and drop wasn't walked:** a synthetic drop can't stand in for the
  browser's own.

### What they will find level or ahead (no change needed)

- **Missing and unofficial parts.** They are named at open, kept in the
  file, with Search beside them. Carried parts are built from the file.
  10283's texture part is named as not drawn, "its picture 6342851a.png is
  missing" (`03_meta_opened.png`, `32_shuttle_opened.png`).
- **Steps** are read from `0 STEP`. Build › Build steps has every move,
  each with a key: to the previous or next step, to step…, new step,
  earlier or later, merge, delete and name (`46_build_steps_menu.png`).
  This is level with LDCad's step menu [ldcad-basic] and Studio's Ctrl+A
  and Ctrl+D [studio-steps].
- **Sub-models** are edited in place, with copies following. A delete,
  turn or paint inside one rewrites only its own lines.
- **Parts by number:** 3024, 32523, 3626c, each first. Parts LDraw
  renumbered show as the new number (3023 as 3023b in the parts list,
  `65_parts_list.png`).
- **The Library**: 1,575 OMR sets, each "by" its modeller with its licence
  (`62_library.png`).
- **Keys like LDCad**, right-drag orbit, F1's searchable keys
  (`29_keys_like.png`).

## The units

Eight units, each small enough for one bounded unit. They are ranked by what
would embarrass us in front of an LDraw expert first. **Units 1, 2, 4, 6, 7
and 8 change what is written into the model file or what is shared, so each
gets one independent review of its save path before it merges.** Each bar is measured beside
`pre261` at the same moment, and the round trip by
`bench/results/uxplan15-2026-12-25/tripdiff.py` over this round's seven
files (copy the folder's `files/`).

**1. filename (rank 1).**
- **Why:** F1. An OMR file comes back as `main.mpd`. Two open as "main" and
  "main 2". The second gains `0 !BRICKWORKS TITLE main 2`. These people diff
  files.
- **Task:**
  - A model opened from a file (Open, the start's open, a drop, the
    `/open-ldraw` hand-over) keeps the file's name. It shows as the tab's
    label, Export's suggested name, Save as's and Share's name.
  - The title line is kept as the file has it.
  - Two titles that clash are told apart in the tab label only (append the
    file name, never a number written into the model). No
    `!BRICKWORKS TITLE` is written into a file Brickworks didn't make
    unless the person renamed the model.
- **Bars:**
  - the tabs read "10179-1" and "10283-1";
  - Export offers `10179-1.mpd`, `10283-1.mpd` and `expert_meta.mpd`;
  - all seven files unedited: 59,847 lines kept, 0 added;
  - `metalines_probe` and `s5steps_probe` still pass.

**2. looseask (rank 2).**
- **Why:** F2. The official 10179 file gets a dialog about "models saved
  before 10 October 2026", whose default moves the author's part.
- **Task:**
  - `SeatOffer.check()` asks only of a model Brickworks wrote: its own
    save, or a file carrying its marks (`!BRICKWORKS` lines), from before
    the seating fix.
  - Every other file opens as written.
  - Say nothing in its place.
- **Bars:**
  - 10179-1.mpd, 10283-1.mpd and 8063-1.mpd open with no dialog;
  - their unedited exports are identical;
  - `seat_offer_probe` still asks of its old model and seats it.

**3. truewarn (rank 3).**
- **Why:** F3. The status bar tells an expert their file will lose a
  comment, and the export loses nothing.
- **Task:**
  - `ModelStore._say_left_out` speaks from the text that will actually be
    written, after an edit's copies have followed.
  - A transient whole write (a part in one copy and not another) says
    nothing.
- **Bars:**
  - the Z Chassis edit on `expert_order.mpd` says no "won't be kept";
  - a case that truly writes afresh says the count `tripdiff.py` finds
    lost, exactly.

**4. lduinspector (rank 4).**
- **Why:** F4. The first numbers an LDCad user reads are in studs and
  plates, with Y up. No colour has its code, the finest step is ½ plate,
  and "3001.dat" finds nothing.
- **Task:**
  - An LDU switch on the Position head, kept per device. It shows the
    line's own x, y and z as written (Y down), and they can be typed.
  - The LDraw colour code beside the colour's name, in the inspector and
    the parts list.
  - Snap gains "1 LDU". Turn gains 22.5° and 1°.
  - The bin's search strips `.dat` and `parts\`, `parts/`, `s\` and `s/`,
    in any case.
- **Bars:**
  - `1 4 40 0 -60 …` shows X 40, Y 0, Z -60;
  - typing Z -80 exports `1 4 40 0 -80 1 0 0 0 1 0 0 0 1 3001.dat` and
    nothing else changed;
  - "4 Red" and "500" are shown;
  - `3001.dat`, `parts\3001.dat` and `3001.DAT` each give Brick 2×4 first;
  - 22.5° writes 0.92388 and ±0.382683 about Y, to 6 figures.

**5. ldrawdoor (rank 5).**
- **Why:** F5. The LDraw post's reader lands on a Welcome built for
  newcomers. The page built for them, `/open-ldraw`, isn't linked, and it
  doesn't say the one thing they would test first.
- **Task:**
  - `LAUNCH_DAY.md`'s LDraw forum post links `https://brickworks.diy/open-ldraw`;
    Eurobricks' keeps `/app`.
  - `/open-ldraw` adds two lines above the fold. One: "Opened and exported
    unchanged, a file comes back byte for byte; change a part and only its
    line changes", with this round's count. Two: the official library
    update and the unofficial date.
  - The "cannot write over" sentence follows unit 8's outcome.
  - Help › About names the library update.
- **Bars:**
  - the post links `/open-ldraw`;
  - at 1280×800 and 390, both lines are visible without scrolling, in en,
    de, fr and es;
  - About shows "LDraw parts to 2026-11";
  - `test_docs_site` and the site's language checks pass.

**6. modeltree (rank 6).**
- **Why:** F6. The tree sorts by name, shows "(copy 2)" for a second use,
  hides unplaced sub-models and gives no part numbers.
- **Task:**
  - The Model tab's sub-model rows: one per `0 FILE`, by file name, in file
    order, with "×N" uses.
  - Unplaced sections are listed as "not placed" and open alone for
    editing.
  - Part rows show the part number.
  - Its count says parts and LDraw lines when they differ.
- **Bars:**
  - the order above for `expert_order.mpd`, with no "(copy";
  - "spare parts.ldr" opens with its 3001 and its edit exports into its
    own section;
  - 5540 reads "252 parts · 358 LDraw lines".

**7. filecredit (rank 7).**
- **Why:** F7. Sharing an OMR file opened from disk publishes it as "main 2",
  CC BY 4.0, "crediting you". The file and our own Library name Orion
  Pobursky and CCAL 2.0.
- **Task:**
  - When a file opened from disk matches a Library model by the rules in
    `api/_omr_credit.js` (same name inside, half the parts), the app writes
    the same `!BRICKWORKS CREDIT` as a Library open would. The server's
    check stays the judge.
  - Share pre-fills that name, author and licence.
  - "Enter … village" says it is someone else's model.
- **Bars:**
  - Share on 10283-1.mpd from disk shows "NASA Space Shuttle Discovery",
    "by Orion Pobursky" and CCAL 2.0;
  - published on a `--live-db` relay with a throwaway account, the page
    credits him;
  - `tests/test_modelled_by.py` passes, with a forged credit getting
    nothing.

**8. savetofile (rank 8).**
- **Why:** F8. Ctrl+S on a file someone brought keeps it in the browser.
  Their `.mpd` comes back only through Export.
- **Task:**
  - In Chromium browsers (`showOpenFilePicker` present), From a file… keeps
    the file's handle.
  - The first Save asks to write it, and from then on Save writes the bytes
    Export would give, with the save-path rules the desktop already has (a
    file changed by another program is left alone, `docs-site/saving-and-files.md`).
  - Firefox and Safari keep today's Save.
- **Bars:**
  - in Chromium, open `expert_order.mpd`, add a part and press Ctrl+S: the
    file on disk is byte for byte Export's download;
  - a second Ctrl+S writes again with no question;
  - a file changed on disk in between is not written over;
  - in Firefox, Save keeps it in the browser.

**Next, not ranked:** the booklet reading LPub3D's page and parts-list
lines (F9). Local `!COLOUR` definitions drawn in their colour. `!LEOCAD
PIECE HIDDEN` and LPub `BUILD_MOD` shown one state at a time (F10). And the
change APP_UX14 named for F1 as the one that would make files amazing: a live
LDraw line view beside the 3D, its selection shared with the model.

## Not walked

- **Dropping a file on the studio.** A drop Playwright makes up is not the
  browser's own, and it opened nothing. The docs say a drop opens it.
- **Opening 10283 from the Library.** "Opening 10283-1 NASA Space Shuttle
  Discovery in a new tab" waited four minutes while the local relay's store
  answered 403 (`64_library_open_wait.png`). That is this relay's mirror,
  not the app's. So the Library's credit on a shared model was read from
  `api/_omr_credit.js`, not seen.
- **Publishing a share.** The relay was started read-only ("this relay only
  reads"), so Share it wrote nothing, as intended.
- **The desktop app and phones.** The forum's experts come to the web
  link. The desktop writes its file on Save (`docs-site/saving-and-files.md`); not
  re-walked here.
- **MLCad's own manual.** No official copy is online. Its two claims come
  from a third-party tutorial [mlcad-2, mlcad-3, mlcad-a3], read through a
  fetch tool, so they carry less weight.

## Sources

Read on 2026-12-25. Each claim above cites one of these:

- [ldcad-basic] https://web.archive.org/web/20260705203206/https://www.melkert.net/LDCad/docs/basicEdit: "notice LDraw
  uses a negative up", "15 DEG" default rotation step, "ctrl+ins, append a
  new step".
- [ldcad-adv] https://web.archive.org/web/20260704113748/https://www.melkert.net/LDCad/docs/advEdit: the rotate
  dialog's "rotation matrix", grid "10;8;10 again (or simply press '3'",
  fine 1;1;1, the models group "displays all the models contained in the
  current file".
- [ldcad-faq] https://web.archive.org/web/20260703230207/https://www.melkert.net/LDCad/faq: "To also search on part
  number you need to change the part bin filter configuration."
- [ldcad-start] https://arquivo.pt/wayback/20251001001316/http://www.melkert.net/LDCad/docs/start and
  https://web.archive.org/web/20260705203206/https://www.melkert.net/LDCad/docs/gui: the licence, the library path,
  then "getting started".
- [ldcad-meta] https://web.archive.org/web/20260706122538/https://www.melkert.net/LDCad/tech/meta: a generated
  "whole section of LDraw code might be replaced / removed when saving".
- [leocad-history] https://www.leocad.org/docs/history.html: 0.76 "Changed
  position units to match LDraw" and "Insert placeholder pieces…", 0.82
  "Preserve original file comments when saving", 18.01 "Replaced 10 degrees
  angle snap with 22.5 degrees", 19.07 "Add inplace submodel editing",
  26.09 "Added drag-and-drop reordering to the Model List".
- [mlcad-2], [mlcad-3], [mlcad-a3] https://www.holly-wood.it/mlcad/
  (basic2-en.html, basic3-en.html, advanced3-en.html), a third-party
  tutorial: the parts list "keeps track in a textual way of all the
  parts", "Search in part number", "Active Model" and "Model Sequence".
- [studio-move] https://studiohelp.bricklink.com/hc/en-us/articles/5411126626199-Move-tool:
  coordinates "in LDU", "A positive Y means the location is below the
  ground", nudges of 4, 8 and 20 LDU.
- [studio-grid] https://studiohelp.bricklink.com/hc/en-us/articles/5411879028375-Grid:
  "Fine: horizontal and vertical steps are one LDU".
- [studio-ids] https://studiohelp.bricklink.com/hc/en-us/articles/43767995846935-Part-IDs-and-Alternate-Numbers:
  "Studio only uses the BrickLink Item Number."
- [studio-steps] https://studiohelp.bricklink.com/hc/en-us/articles/7123810151063-Moving-parts-between-steps-in-Step-Editor:
  Ctrl A and Ctrl D move parts between steps.
- [studio-welcome] https://studiohelp.bricklink.com/hc/en-us/articles/5406122578711-The-Studio-Welcome-Screen:
  the snail tutorial at first sign-in.
- [lpub-meta] https://trevorsandy.github.io/lpub3d/assets/docs/lpub3d/metacommands.html:
  `PAGE SIZE`, `PLI BEGIN IGN`, and the editors' lines it relies on
  (`ROTSTEP`, `BUFEXCHG`, `MLCAD BTG`, `!LDCAD GROUP_NXT`, `!LEOCAD
  GROUP`).
- [ldraw-colour] https://library.ldraw.org/documentation/ldraw-file-format/colour-definition-colour-language-extension:
  "Color definitions will be passed to subfiles."
- `https://brickworks.diy/open-ldraw`, read with curl.
- Everything measured is in `bench/results/uxplan15-2026-12-25/`:
  - `files/`, the seven files;
  - `out/walk/downloads/`, the 16 exports;
  - `out/walk/shots/`, the screenshots;
  - `out/walk/console.log`;
  - `trips.json`, `trips_summary.txt` and `trips_kinds.md`;
  - `drive.mjs`, `tripdiff.py` and the shell steps (`relay.sh`,
    `run_drive.sh`, `open_file.sh`, `export_ldraw.sh`).
