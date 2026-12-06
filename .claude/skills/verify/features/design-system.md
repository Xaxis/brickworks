# Design system

The app's look as one system: the tokens, the light and dark Themes made from
them, and the components every panel and dialog is to be built from
(docs/APP_DESIGN_SYSTEM.md). Nothing the app shows uses them yet
(`gui/theme/custom` unset); the gallery shows them all.

<!-- covers: lib:the app's themes and tokens, scene:src/dev/ui_gallery, scene:ui/components/bw_dialog, scene:ui/components/bw_sheet, scene:ui/components/bw_popover, scene:ui/components/bw_toast, scene:ui/components/bw_dock, scene:ui/components/bw_toolbar, scene:ui/components/bw_tool_group, scene:ui/components/bw_field, scene:ui/components/bw_segmented -->

## Sub-features

- `the app's themes and tokens` (ui/theme/): BwTokens (the site's colours,
  type, space, corners, elevation, motion), BwThemeBuilder (every role a type
  variation in every state), `make_themes.gd` writing brickworks_light.tres and
  brickworks_dark.tres, Inter in three MSDF faces. Change a token, run
  `make_themes.gd`, commit the three files together.
- `ui_gallery` (src/dev/ui_gallery.tscn): every role in every state, the live
  components, and a studio's frame with a dialog, popover and toast over it,
  Light | Dark at its top.
- The components (ui/components/): `bw_dialog` and `bw_sheet` (await
  `dialog.ask()`; a sheet below 600 units), `bw_popover`, `bw_toast`, `bw_dock`,
  `bw_toolbar` with `bw_tool_group` (overflow into More), `bw_field`,
  `bw_segmented`.
- `bw_panel` (ui/components/bw_panel.gd, panels 12-06): a panel over the model
  held by a kept BwDialog (`BwDialog.panel`, a sheet on a phone): showing the
  panel opens it, its × and Escape hide the panel. Share is one (Settings,
  the keys, Account, the Library and My collection follow).

## Recipes

| What | Command | Proves |
|---|---|---|
| the themes are the tokens' | `godot --headless --path . --script res://ui/theme/make_themes.gd -- --check` | exit 0: both .tres are what the tokens make now; a theme edited by hand or a token changed without a run says what differs |
| roles, contrast, components | `tools/probe.sh app_theme_probe` | every role in both themes with every state and a focus ring; every words colour 4.5:1 and every edge 3:1 measured off the themes; the type MSDF in three weights; each component driven (answers, Escape, a click beside, focus in and back, a sheet on a phone, a toast's act, a dock's fold and width kept, a toolbar's More, a field's error, a segmented choice by the arrows) |
| pictures and timing | `tools/probe.sh ui_gallery_probe -- --pictures=DIR` | DIR/sheet.png and index.html: every picture at 1280 x 800, 1920 x 1080 and 390 x 844 in light and dark; a dialog shows in the next frame drawn after `ask()`, settles in its 180 ms and closes in 120 with no frame over 33 ms (after `BwTheme.warm`; `--cold` without) |
| the Python side | `python3 tools/minitest.py tests/test_app_theme.py tests/test_pck_split.py` | the roles, states and contrast read from the .tres files; ui/ sent with the web's data pack |
| the panels on BwPanel | `PROBE_SIZE=1280x800 tools/probe.sh panels_probe --pictures=DIR` (and `--light`; `PROBE_SIZE=390x844 ... --phone`) | each panel opened by its command 6 s after the model is up, drawn within 300 ms (Share, Settings), one close control, at most one primary, Escape closes it; DIR has a picture of each (Share's More options too) |
| no hand-set looks added | `tools/check.sh --lists` | the app's code has no more `add_theme_*_override`, `StyleBoxFlat.new` or stock dialogs than its ceilings |
| by eye | `godot --path . src/dev/ui_gallery.tscn` | the page at the window's size; Light | Dark at its top |

Each component, by eye in the gallery and by `app_theme_probe -- --only=NAME`:

| Component | In the gallery | The probe's part |
|---|---|---|
| `bw_dialog` | the "dialog" pictures (the studio's frame with it over), and the dialog sample under Surfaces | `dialog`: answers, Escape, a click beside (kept with a field or a danger answer), Tab round, Return in a field, the keys back |
| `bw_sheet` | `dialog_390x844_*.png` | `sheet`: chosen on a phone's window, its width at the foot, buttons stacked a finger tall, a tap above |
| `bw_popover` | the "popover" pictures (from the Colour tool) | `popover`: under its control, the keys in, one at a time, Escape |
| `bw_toast` | every overlay picture, and above a sheet at 390 | `toast`: at the foot, read out, its act, three at most, gone by itself |
| `bw_dock` | Parts and Steps (folded) under Live, Parts and Properties in the frame | `dock`: named, folds, the grip's arrow keys, its most, kept |
| `bw_toolbar`, `bw_tool_group` | the toolbar under Live, and in 250 units with More | `toolbar`: all shown with room, the last groups in More, More's rows press the tool |
| `bw_field` | the Fields row | `field`: named and told, an error in the help's place |
| `bw_segmented` | under Live and in the popover | `segmented`: one Tab stop, the arrows choose, the look slides |
