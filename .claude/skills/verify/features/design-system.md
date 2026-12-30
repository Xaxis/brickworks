# Design system

The app's look as one system: the tokens, the light and dark Themes made from
them, and the components every panel and dialog is to be built from
(docs/APP_DESIGN_SYSTEM.md). The gallery shows them all. Every question the
app asks is a BwDialog (a BwSheet on a phone) since unit questions (12-06,
migration steps 2 and 6): no AcceptDialog or ConfirmationDialog is made in
src/, every name is asked by NameQuestion, and what just happened is a
BwToast.

<!-- covers: lib:the app's themes and tokens, cli:lookrules probe, cli:padding probe, cli:corners probe, scene:src/dev/ui_gallery, scene:ui/components/bw_dialog, scene:ui/components/bw_sheet, scene:ui/components/bw_popover, scene:ui/components/bw_toast, scene:ui/components/bw_dock, scene:ui/components/bw_toolbar, scene:ui/components/bw_tool_group, scene:ui/components/bw_field, scene:ui/components/bw_segmented, lib:the one name question, lib:a panel asked in a dialog, cli:unasked probe, cli:questions probe, cli:questions look probe, cli:toolcolumn probe, cli:toolslot probe -->

## Sub-features

- `the app's themes and tokens` (ui/theme/): BwTokens (the site's colours,
  type, space, corners, elevation, motion), BwThemeBuilder (every role a type
  variation in every state), `make_themes.gd` writing brickworks_light.tres and
  brickworks_dark.tres, Inter in three MSDF faces, cut to the characters
  the app shows by `tools/web/inter_subset.py` from the whole faces in
  `tools/fonts/inter/` (speed4: `--check` and tests/test_inter_subset.py fail
  a word with a letter outside them; rerun the tool with fontTools to cut
  again). Each face's import renders BwTheme's everyday glyphs
  (`Warmer.GLYPHS`) into its own cache (`preload` in
  `ui/theme/fonts/InterText-N.ttf.import`, `compress=false` so the pack's
  brotli shrinks the pictures): the web start reads them with the font
  instead of making each distance field as a label is first sized, a quarter
  of the window's build (startnext 12-30). A change to the faces or their
  distance-field settings reimports them; `glyph_preload_probe` fails a face
  without them or with pictures the engine would not make. Change a token, run
  `make_themes.gd`, commit the three files together. The one line role,
  the size scale (`HEIGHTS`) and every rounded box drawn smooth at the
  window's density (`BwTheme.follow`, `smooth`, `lined`) since lookrules
  (12-07).
- `ui_gallery` (src/dev/ui_gallery.tscn): every role in every state, the live
  components, and a studio's frame with a dialog, popover and toast over it,
  Light | Dark at its top.
- `bw_scroll` (ui/components/bw_scroll.gd, scrollgutter 12-25): every list and
  panel that scrolls down; keeps its bar's room, and as a face's body lends
  the bar the face's margin (docs/APP_DESIGN_SYSTEM.md "Scroll bars").
- The components (ui/components/): `bw_dialog` and `bw_sheet` (await
  `dialog.ask()`; a sheet below 600 units), `bw_popover`, `bw_toast`, `bw_dock`,
  `bw_toolbar` with `bw_tool_group` (overflow into More), `bw_field`,
  `bw_segmented`. BwDialog's third answer (`extra_text`, `extra_danger`,
  `Result.EXTRA`: "Don't save" at the row's far left), `confirm()`,
  `show_words()` (the × only), `newest()` and its buttons for a probe;
  Escape is not heard in its first two frames; a sheet stands above the
  phone's keyboard while a field in it is typed in. Its answers stand
  together at the right, the secondary then the primary (uxfixE, 12-09);
  `BwDialog.foot(acts, lead)` is a panel's own foot, which BwPanel holds
  under the scrolling body when the panel has `dialog_foot()` (Render's
  choice of what to make and its one Render, Make a part's Cancel and Add to
  parts); `anchor` (BwPanel `anchor_to`) stands a menu off the app bar under
  its control, no dim, closed by a click beside it (Your account). Proof:
  `PROBE_SIZE=1440x900 tools/probe.sh uxfixe_dialogs_probe --pictures=DIR`
  (`-- --light`; `PROBE_SIZE=390x844 ... --phone`): the eight surfaces' one
  title role, answers at the right, Render's foot, Make a part's first row
  in sight, Your account under its button.
- `unasked` (modals1, 12-11; docs/APP_DESIGN_SYSTEM.md, Unasked): no
  surface the app raises at no press takes the press a person is making. A
  BwDialog marked `unasked = true` (the newer save, loose parts, an open's
  missing parts) lets a press beside it go on to what is under it for its
  first second (`UNASKED_GRACE_MS`) and stays to be answered, and leaves the
  keys with a field being typed in; the update is a toast with Reload (and
  the bell's line); Welcome back and the bell's list opened by the start
  (`open_notices(true)`, `BwPopover.came_unasked`) go at a press beside them
  in their first second and the press goes on. `tests/test_unasked_dialogs.py`
  fails a dialog raised on such a path without its mark. Proof:
  `PROBE_SIZE=1280x720 tools/probe.sh unasked_probe --pictures=DIR`: the
  pointer on Share, each surface raised by its own path, the press 0.3-0.8 s
  after it shows opens Share; a part pressed under a question is selected; a
  question past its first second holds the window. The table of all 12:
  bench/results/modals1-2026-12-11/TABLE.txt.
- `the one name question` (src/ui/name_question.gd, NameQuestion): Save's
  name, Save as, Rename a saved model, a step's, a sub-assembly's, a
  palette's and its entries', a render preset's and a saved view's name. A
  taken name (src/parts/name_key.gd, NameKey: one Unicode form, one letter
  case) is said under the field as it is typed and the primary waits; Use
  “X 2” takes the next free one; Replace it (red) only where the holder may
  be replaced. `NameQuestion.for_saved_models(own_file, replace)` for a
  model's name: it only asks, ModelStore writes as before.
- `a panel asked in a dialog` (src/ui/dialog_content.gd, DialogContent):
  Versions, Comments, Build together, Pattern and Send feedback, asked in a
  BwDialog each time and kept between openings, their control names the
  same for the flows.
- `bw_panel` (ui/components/bw_panel.gd, panels 12-06): a panel over the model
  held by a kept BwDialog (`BwDialog.panel`, a sheet on a phone): showing the
  panel opens it, its × and Escape hide the panel: Share, Settings and the
  keys, Account, the Library and My collection. On a phone its sheet fits
  the panel across itself (`TouchSizing.fit_sheet`, `BwSheet.body_across`;
  designreds, 12-09): long lines wrapped, rows wider than the sheet let
  flow, least widths held to it, again as rows come into it while it is up.
  A flowed row's children are moved into an HFlowContainer inside it, so a
  panel holds each row's label and controls itself, never `row.get_child(n)`
  (reds6: Settings threw a script error at 150%; Render's saved views, the
  share view's seats, Build it's chips and the parts list's swaps read the
  same way; `tools/probe.sh rowflow` flows each and reads it).

## Recipes

| What | Command | Proves |
|---|---|---|
| the themes are the tokens' | `godot --headless --path . --script res://ui/theme/make_themes.gd -- --check` | exit 0: both .tres are what the tokens make now; a theme edited by hand or a token changed without a run says what differs |
| roles, contrast, components | `tools/probe.sh app_theme_probe` | every role in both themes with every state and a focus ring; every words colour 4.5:1, every control's edge the line role and the focus ring 3:1, measured off the themes; the type MSDF in three weights; each component driven (answers, Escape, a click beside, focus in and back, a sheet on a phone, a toast's act, a dock's fold and width kept, a toolbar's More, a field's error, a segmented choice by the arrows) |
| pictures and timing | `tools/probe.sh ui_gallery_probe -- --pictures=DIR` | DIR/sheet.png and index.html: every picture at 1280 x 800, 1920 x 1080 and 390 x 844 in light and dark; a dialog shows in the next frame drawn after `ask()`, settles in its 180 ms and closes in 120 with no frame over 33 ms (after `BwTheme.warm`; `--cold` without) |
| the type's glyphs come made | `tools/probe.sh glyph_preload_probe` | each of the three faces holds every `BwTheme.Warmer.GLYPHS` glyph in its imported cache at the distance field's size, each the same box, offset, advance and pixels as the engine makes on the spot from the .ttf with the face's settings |
| the Python side | `python3 tools/minitest.py tests/test_app_theme.py tests/test_pck_split.py` | the roles, states and contrast read from the .tres files; ui/ sent with the web's data pack |
| the panels on BwPanel | `PROBE_SIZE=1280x800 tools/probe.sh panels_probe --pictures=DIR` (and `--light`; `PROBE_SIZE=390x844 ... --phone`) | each panel opened by its command 6 s after the model is up, drawn within 300 ms (Share, Settings), one close control, at most one primary, Escape closes it; DIR has a picture of each (Share's More options too) |
| panels no wider than a phone's sheet | `tools/probe.sh sheet_fit_probe -- --pictures=DIR` (390 x 844) | My collection (What I own, What do I need?, a set and loose parts in it), the Library, Render, the parts list, Settings, the figure builder, the part maker, Account and Share, each in its sheet with every control drawn inside the sheet's face; What I own's file buttons and Rebrickable fields a fingertip tall; DIR has a picture of each |
| every scroll bar clear of what it scrolls | `tools/probe.sh scrollgutter_probe -- --both` (in a 1280 x 800 window, then itself again in a 390 x 844 window laid out for a phone; headless, `-- --size=1280x800`, the desk alone: a phone's layout needs a window); pictures: `PROBE_SIZE=1280x800 tools/probe.sh scrollgutter_probe -- --shots=DIR --themes=dark,light` (and `PROBE_SIZE=390x844`) | Welcome back, the Welcome and every scrolling dialog, panel, popover and sheet (and the parts browser's own grid bar), in Full and Simple, each given enough to scroll: the content `BwTokens.SCROLL_GUTTER` (8) or more from the track, a focus ring's reach counted; a scroller that is its face's body (BwScroll lending the face's margin) has its bar `SCROLL_INSET` (4) from the face's edge, clear of its rounded corners; every one keeps its bar's room (RESERVE) so nothing moves sideways. 0 FAIL is the bar |
| no hand-set looks added | `tools/check.sh --lists` | the app's code has no more `add_theme_*_override`, `StyleBoxFlat.new` or stock dialogs than its ceilings (1,352, 114 and 7 after lookrules3 and toolcolumn; the stock dialogs 7 after lookrules2, each the file chooser's, said in check.sh) |
| every name asked one way | `tools/probe.sh questions_probe -- --case=asks`; `-- --case=bytes --bytes-out=DIR` | the name question at each site (Save, Save as, Rename a saved model, a step, a sub-assembly, a palette, a preset): a taken name, in another letter case too, said under the field before any press, the primary off, Use “… 2” taking the free one, Replace it only over the same file, Esc saving nothing; and 20 saves through the questions whose files' sha256 are the same as ngint's for the same answers (run it in a checkout from before too and compare its manifest) |
| each question by eye | `tools/probe.sh questions_look_probe -- --pictures=DIR` (and `PROBE_SIZE=390x844`; `--light` for the light theme) | each moved question pictured at 1280 and 390 in both themes, beside the same run in a checkout from before: one ×, the primary right (first on a phone), danger answers red, no grey title bar |
| lines, heights, rooms, corners | `PROBE_SIZE=1440x900 tools/probe.sh lookrules_probe -- --pictures=DIR` (and `PROBE_SIZE=390x844 ... --phone`) | on every surface uxaudit walks, dark and light: every edge the line role or the accent's (focus, the chosen); every button and field on `BwTokens.HEIGHTS`; a button's words (a capital's ink off the pixels, a greyed one's see-through ink laid on its ground, read off the window it is drawn in: the file chooser's own) as far from its top as its foot within a pixel; a tool (BwToolButton) its picture's square and its word one block in the middle, and a row of tools' words on one pixel row; rooms on the 4-unit grid; every rounded box (theme's or a control's own) anti-aliased over a pixel or more with `BwTheme.corner_sides` for its radius. The last line counts each fault once; DIR/lookrules.json names them |
| words centred in every button | `PROBE_SIZE=1600x1000 tools/probe.sh padding_probe -- --pictures=DIR` (`--engine-tools` for the before) | every Button role of the theme, desk and touch, at each height of `BwTokens.HEIGHTS`, at 1x, 2x and 3x, dark and light: a capital's ink as far from the top as the foot within a pixel (the type lowered by `BwTokens.WORDS_DOWN` of a line, every size 11 to 18); a tool (BwToolButton: the tool bar's, the phone dock's) its picture's square and its word one block in the middle, and eight tools' words in a row on one pixel row at 1x, 2x and 3x; every tool's picture (the tool bar's, Simple's, the phone dock's) filling the same share of its square within 15%, its ink centred within 6%; close-ups of the tool bar's first six, the phone dock's row, the inspector's stepper, a dialog's foot and a chip at 1x, 2x and 3x in DIR. 0 off centre or off the line |
| the strip's lines and the busy line in light and dark | `tools/probe.sh themefaces_probe -- --pictures=DIR` (a tablet's 1180 x 820; `PROBE_SIZE=390x844 ... --phone`) | the strip above the model (a tablet's and a phone's: at a desk its lines are the bell's) in the theme's FrameNotices role and each line in Notice (a model kept, the browser's storage, the account full, moved parts, the desktop's update, a sub-assembly), its ground light in light and dark in dark, its words 4.5:1 on it, the same after a turn back; the busy line's words StatusText and Cancel a Chip; the header on the bars' ground of the moment (AppHeader.ground). Their layout one way (NoticeRows): every line the strip's width (600 at most, NoticeLines, which never holds the strip wider than its room), its buttons one row at the right or stacked whole, never one alone; the update one link (What's new), no empty block. With `--desk` (PROBE_SIZE=1440x900): Build together's faces beside Share each ringed in its person's session colour (BwFace.ring). DIR/dark.png, light.png, together_*.png |
| the strip and the busy line inside the window | `tools/probe.sh notice_fit_probe -- --pictures=DIR` (1024 x 768; `PROBE_SIZE=768x1024`, `390x844`, `1180x820`) | laid out as a browser at the size, the parts panel open on a tablet; the browser's storage warning shown, then a long job's busy line, then Colour the hidden parts open; dark then light: the model's column no wider than its room (its widest least named), every line of the strip the strip's width (600 at most), every word and button of the strip and the busy line inside the window, and on a tablet inside the model's room beside its panels (PhoneShell._keep_in_room gives both the room's margins; the busy line's start was under the parts panel before d5fe15c67). On aab29e5a1 at 768 x 1024 the lines held 600 wide beside the parts panel's margin and ran off the screen (phone390, 12-09). DIR/<size>_<step>_<theme>.png |
| no new colour by hand | `python3 tools/minitest.py tests/test_theme_faces.py` | a colour literal (Color(0.1, …), Color("#…"), Color8, Color.html, a named Color) in src/ui's code: none in a new file, no more than CEILING in an old one; only the 3D view's own and parts' colours EXEMPT (themefaces, 12-09) |
| the tool column in light and dark | `PROBE_SIZE=1440x900 tools/probe.sh toolcolumn_probe --parts=look --pictures=DIR` | Stress, Simulate, Motions, the hose tool, Colour the hidden parts and the Booklet each open beside the left panel in dark and light (DIR/THEME_NAME.png): the column's ground the left panel's, so on the screen; every word 4.5:1 on what it stands on; no ground of the other theme's darkness; the fold rails on the same ground. The column and the rails take the frame's theme (StudioFrame.retheme redresses them), quieter words `BwTheme.words_role`, warnings FieldError, rows ListRow, sliders the theme's track |
| one slot for every tool | `PROBE_SIZE=1440x900 tools/probe.sh toolslot_probe --pictures=DIR` (and `PROBE_SIZE=390x844 ... --phone`) | at a desk Simulate (orrery, kart), Motions with a new motion, Stress (tower) and Comments each open as the right column's tab named for the tool, its × beside the name (`InspectorPanel.lend_tools`/`show_tool`, `Main._seat_tools`), dark and light: the parts still open, the model at least 780 of 1440, the column one width for every tool, the panel's own title, × and fold stood down; the Inspector's tab shows the selection while the tool goes on and the tool's tab brings it back; its × closes it. Their words plain first: Simulate's verdict a sentence with no LDU or "#" number (Details folds the rest), Motions' joints by name, the camera under Details, Stress "Holds well" with the joints under Details. Comments: a click on the model with it open selects the part, Post puts the comment on it, no dialog. On a phone each is the Sheet under the model with its grip (uxfixK, uxaudit6 items 1, 6, 7) |
| corners close up | `PROBE_COMPAT=1 PROBE_SIZE=1200x720 tools/probe.sh corners_probe -- --pictures=DIR` | a button, a chip, a card, a round button, a colour's circle and a sheet's top corners at 1x, 2x and 3x, dark and light, each corner magnified pixel for pixel: no facets, dots or steps |
| the name key's table | `python3 tools/minitest.py tests/test_name_canonical.py` | data/name_canonical.txt is Unicode's (tools/name_canonical.py), every code point decomposes as NFD, marks in canonical order, one key for one name in two forms or cases |
| by eye | `godot --path . src/dev/ui_gallery.tscn` | the page at the window's size; Light | Dark at its top |
| everything that loads, one way | `tools/probe.sh loading_probe -- --pictures=DIR` (and `PROBE_SIZE=390x844`) | with Welcome back's answers, its pictures and the Library's gallery shelf held: skeletons (group `bw_skeleton`) in the quick build's, the came-back rows' and the gallery tiles' places and a picture's frame, no "Loading/Looking/Fetching" shown; let go, each card, row and tile its skeleton's size and the search and tick under them not moved; the server away, one `StateError` row with Retry per place and Retry bringing them; a search finding nothing, one `StateEmpty` row with Clear the search; the Library's cards the same; a part's tile breathing with the bones' material. Runs on an older tree too (by group and name), whose failures and pictures are the "before" |
| a button busy in place | `tools/probe.sh code_boxes_probe` | Sign in keeps its words with BwSpinner's ring inside while the code is checked, not pressable |
| one look on every surface (uxfixY) | `PROBE_SIZE=1024x768 tools/probe.sh uxfixy_probe -- --pictures=DIR --only=simulate,chips`; `... --lang=de --only=segments` (fr, es; and `PROBE_SIZE=390x844 ... --phone --lang=de --only=segments,phone`) | Simulate played on the orrery: every control inside the right column and the window, the count to one decimal. Light theme: My collection's, Find and replace's colour drop-downs (ColourOption) and the right-click menu's Paint draw their colour untinted, read off the pixels (`ColourFace.MARK`; lookrules' `chip` fault does it on every surface it walks). Every `BwSegmented.row_of` row in de/fr/es on one line or the same count on each line (`BwSegmented.per_line_of`), Render's Queue under its kinds in a sheet. Phone: My collection and Welcome back as sheets, every target 44 points, a field never beside another; `fit_check.mjs`'s Simulate at 1024 and `phone_flow.mjs` steps 13-14 in a browser |

Each component, by eye in the gallery and by `app_theme_probe -- --only=NAME`:

| Component | In the gallery | The probe's part |
|---|---|---|
| `bw_dialog` | the "dialog" pictures (the studio's frame with it over), and the dialog sample under Surfaces | `dialog`: answers, Escape, a click beside (kept with a field or a danger answer), Tab round, Return in a field, the keys back |
| `bw_sheet` | `dialog_390x844_*.png` | `sheet`: chosen on a phone's window, its width at the foot, buttons stacked a finger tall, a tap above |
| `bw_popover` | the "popover" pictures (from the Colour tool) | `popover`: under its control, the keys in, one at a time, Escape; the keys back to whoever had them as it opened (its control reached by Tab, a field, else the model: `controls_probe`'s arrows and Tab after Shift+C, polish1) |
| `bw_toast` | every overlay picture, and above a sheet at 390 | `toast`: at the foot, read out, its act, three at most, gone by itself |
| `bw_dock` | Parts and Steps (folded) under Live, Parts and Properties in the frame | `dock`: named, folds, the grip's arrow keys, its most, kept |
| `bw_split` | not in the gallery: the Parts panel (parts over colours) and the inspector (selection over the model's facts), "Splits" in docs/APP_DESIGN_SYSTEM.md | `splitpanel_probe` (PROBE_SIZE 1440x900, 1180x820): the SplitHandle role's line, cursor and reach, drag, fold under the least, double-click back, Up/Down/Return, each region's least, a sweep with no relayout, ShellPrefs `splits` read back |
| `bw_toolbar`, `bw_tool_group` | the toolbar under Live, and in 250 units with More | `toolbar`: all shown with room, the last groups in More, More's rows press the tool |
| `bw_field` | the Fields row | `field`: named and told, an error in the help's place |
| `bw_segmented` | under Live and in the popover | `segmented`: one Tab stop, the arrows choose, the look slides |
| `bw_face` | not in the gallery: the account button and Welcome back's rows | `avatar_probe -- --checks`: the site's colours, own picture else the handle's minifigure (closer when small), the letter until it comes, one ask, the house's mark; the account's face through sign-in, a new picture, light/dark, refits, Simple, sign-out |
| `bw_skeleton`, `bw_spinner`, `bw_progress`, `bw_state_row` | not in the gallery: driven where they are used | `loading_probe` (skeletons, error and empty rows), `code_boxes_probe` (the spinner), Render's foot (BwProgress, `render_probe`) |
