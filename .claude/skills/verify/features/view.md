# View

Looking at the model: the camera, what the keys do, the booklet, mosaics, and the
picture the assistant is shown.

<!-- covers: ui:navigation presets, ui:left-button navigation, ui:view cube, ui:light and dark theme, ui:split view, ui:camera controls, cli:the wheel and trackpad in a browser, ui:controls panel and hint, ui:keys of one's own, ui:colour keys, ui:what's this, ui:the panel asked for last in front, ui:pointer cursors, lib:renders for the critique, lib:studs written on the render, ui:build steps, cli:score the steps against real sets' authors, cli:build a model from its booklet's pages, cli:the same plans from two checkouts, ui:the author's steps, cli:the author's steps in a browser, cli:steps and the booklet pressed while a model's parts arrive, ui:the booklet, ui:the booklet as a PDF and as PNG pages, ui:the booklet by hand, ui:the booklet page by hand, cli:the booklet by hand in a browser, ui:mosaic, lib:LEGO Art layout, lib:LEGO Art plans, ui:LEGO Art designed by Claude, cli:LEGO Art in a browser, lib:finishes, lib:true colour, ui:build animation, ui:cut-away, ui:x-ray, ui:stress view, cli:technic stress probe, ui:strengthen a weak joint, cli:strengthen probe, ui:fix it: stability proposes the fix, cli:fixit probe, cli:fixit look probe, ui:lift by a part, cli:loadtest probe, ui:swing by a part, cli:swoosh probe, cli:see inside in a browser, cli:drawn in a browser, ui:drawing only what changed, ui:photo-real render, lib:studio renderer, lib:product look, lib:staged product photographs, lib:no two parts alike, cli:product look in a browser, cli:photographed light in a browser, ui:motions panel, lib:posing joints, lib:keyframed animation, cli:animation probe, cli:animation walk, lib:motions, lib:playing motions, cli:motions probe, cli:motions panel probe, cli:motions render probe, ui:building video, cli:buildvideo probe, cli:render open check, cli:typing probe, cli:cad task frames, cli:cad task frames in a browser, cli:big models stay fast, lib:quitting cleanly, cli:quit probe, ui:a lighter look where frames are slow, ui:reference picture, ui:any step in one go, cli:steps3 probe, cli:steps_to probe, cli:steps_kept probe, cli:heldsteps probe, ui:find a step by what it places, cli:stepsearch probe, ui:a follower's bar, cli:follower probe, ui:the booklet's Studio extras, cli:booklet3 probe, cli:booklet safe probe, cli:a file's booklet runs nothing in a browser, ui:the booklet's page setup, cli:pagesetup probe, ui:what is set in the booklet kept over an open, cli:pullkept probe, lib:path tracer, ui:render queue, cli:pathtrace probe, cli:sticker best probe, cli:sticker seat probe, cli:print best probe, cli:photoreal probe, cli:photoreal judge, cli:photoreal cycles, ui:stud directions, ui:connection points, cli:jointmarks probe, ui:saved views, cli:savedviews probe, ui:two fingers' twist, cli:twist probe, ui:finger taps to undo and redo and turn, cli:phonefingers probe, ui:the booklet's own cover and colours, cli:booklook probe, ui:lights in the model, cli:lights probe, cli:lostfeat probe, ui:edges and studs, cli:edges probe, ui:moving renders kept as a GIF, cli:video2 probe, ui:a long job says when it is done, cli:donenote probe, lib:line art and comic looks, cli:lineart probe, ui:a step's name, cli:stepnames probe, cli:stepnames2 probe, lib:driving along a path, cli:drive probe, ui:page editor motions and simulate by finger, cli:phonepanels probe, ui:the view kept over the floor and on the model, cli:viewfloor probe, lib:camera keys in a motion, cli:camerakeys probe, cli:smalls12 probe, lib:where hands leave their marks, lib:the stage matched to the photographs, lib:moulded edges, lib:high-key exposure on white, ui:the steps bar on a phone, lib:a large source on a table, ui:plastic new or played with, lib:path tracer in a browser, ui:hero picture, ui:your own hdr light -->

## Sub-features

- `light and dark theme` (`ThemeChoice`, src/ui/theme_choice.gd; uxfixC 12-08,
  uxaudit3 item 8: light was built and nothing reached it): View › Theme ›
  System, Light, Dark, the same three in Settings › Look › Theme (a
  BwSegmented, `theme_system` … in its controls), found by "theme", "light"
  or "dark" in the command search. In a browser the choice is the site's own
  (localStorage `brickworks.theme`, web/theme.js), so the site and the app
  follow each other, an open tab of either at once (the storage event); at a
  desk it is ShellPrefs `theme`. System follows the computer as it turns
  (matchMedia's change in a browser, `DisplayServer.set_system_theme_change_callback`
  at a desk). A check's run keeps dark under System (BRICKWORKS_OPEN_NOTHING,
  or a browser check's quiet start, `--check=quiet`, `ThemeChoice.QUIET`): set
  the choice to see light, as a person does. Any other browser check follows
  its context's `colorScheme` (Playwright's default is light), as a person's.
  Prove it: `PROBE_SIZE=1440x900 tools/probe.sh uxfixc_probe -- --pictures=DIR`
  (each way in, kept, System following `ThemeChoice.system_said`); every
  surface in light: `PROBE_SIZE=1440x900 tools/probe.sh uxaudit_probe --
  --pictures=DIR --themes=light` (and 390x844 with --phone; `--parts=sheets` the
  phone's sheets alone, the dock's tapped open, a blank one a FAIL).
- `navigation presets` (`ViewPrefs.preset`, Settings, "Navigate like"): the
  view is driven as BrickLink Studio drives it by default — right-drag turns
  about the point under the pointer, middle-drag and shift with a right drag
  slide, the wheel zooms to the pointer, F frames the selection or everything,
  1–7 and the keypad give the views, ` squares on and back. Blender's turns
  with the middle button; Mecabricks' slides with the right and zooms with the
  middle. In all three a left drag that does not start on a part with Select
  turns the view (Shift slides) and never places — with a part in hand too
  (`ViewPrefs.drag_verb`, read by the camera, the controls list and the strip
  alike); see `left-button navigation`. Researched from each program's own help
  pages, 2026-10-11 (Studio's help centre, Mecabricks' manual, LDCad's key
  list, Onshape's, Fusion's and Blender's manuals). `feel_probe`,
  `camera_probe` and `cursor_probe` drive each preset.
- `left-button navigation`: the owner, 2026-10-11: "there should be a way to use
  the mouse to move and navigate the view and pan and not placing bricks." A
  trackpad has no middle button. A left press waits (`Main._pending_left`): if
  it comes up within 5 px it is a click (place, select, the tool's click);
  past that it is a drag, which turns the view (Shift: slides), puts nothing
  down, and leaves whatever is in hand in hand. `Ctrl`-drag (`Cmd` on a Mac)
  draws the selection box; a drag starting on a part with Select still moves
  it. Held keys lend the left button to the view in any mode, mid-placement
  too: Space slides, Alt turns, Alt-Shift slides, Ctrl/Cmd-Alt zooms; an
  Alt-click still takes the part into hand. The View group on the toolbar:
  Orbit (`O`), Pan (`H`), Zoom (`Z`) and Fit (`F`) — with one on, the left
  button only does that, the pointer says so, and `Esc` or `V` is Select
  again. Hiding moved to `Ctrl-H`. Two fingers on a trackpad turn (Shift
  slides) and a pinch zooms to the pointer (`WheelKind`); on a Mac, Ctrl-click
  is a right click (`EditVerbs.mac_right_click`, the model tree's rows too;
  `EditVerbs._mac` says a check is on a Mac, as `Phone._on` a phone). The status bar's left line says what the mouse will do
  now (`EditVerbs.hint`: tool, keys held, part under the pointer). Mecabricks
  publishes no trackpad convention we could find, so two-finger turning
  follows SketchUp for Web's. `tools/web/nav_flow.mjs` does all of it with the
  left button, the wheel, a pinch and keys and checks that no brick was put
  down; it fails on brickworks.diy as of 2026-10-11. With each view tool on it
  also clicks Paint on the toolbar and a part in the bin, which must be
  pressed: on brickworks.diy at 91ae209 neither was, with Orbit or Pan on.
  It reads the page only once the app has said it again since the input
  (`fresh()`): with frames sixty a second a read straight after a drag was
  from before it.
- `view cube`: the cube at the model's top right (`ViewCube`, replacing the
  axis dots), the one thing over the model: the model tree and the properties
  are docked in the right-hand column ([building](building.md)'s `docked
  panels`), and `Main.model_cover()` leaves out the points under the cube and
  nothing else. It turns with the view; a click on a face looks from that side, on
  an edge or corner from between two or three (`CadCamera.look_from`); a drag
  on it turns the view. Its four arrows turn a step a click (held, they keep
  turning; dragged, they follow), and under it a pad slides (click an arrow
  of it, or drag), − and + zoom, and the last fits: four of the system's
  small icon buttons (the IconButton role's faces, 24 at a desk and 40 for a
  finger, 4 apart) on one FloatingBar panel, the cube centred over the row
  (`ViewCube.row_wide`, `cube_left`; uxfixC: they were four overlapping
  discs). `uxfixc_probe` measures the row: four, none over another, inside
  the cube's room. A click is quick by what
  the frames saw (`NavButton._hold`, `src/ui/press_hold.gd`: from the first
  frame after the one that handled the press): one across a slow frame is a
  click, and so is one whose own frame does 600 ms of work before the cube
  sees it or after, drawing: the same step (`src/dev/slow_frames_probe.gd`). Each is published to the
  page (`cube_turn_left` …, `cube_pan`, `cube_zoom_in`, `cube_fit`, and
  `cube_<face>` for the faces in view). `gizmo_probe` clicks each.
- `split view` (`SplitView`, `src/ui/split_view.gd`; APP_UX B9): View ›
  Split (F8 in every preset; LDCad's Space is one of Keymap's FIXED keys, so
  no preset takes it) puts a second, orthographic view beside the model, from
  the front, top, side or back (the buttons at its top; Fit frames the model
  in it; `×` closes). Its SubViewport shares the window's World3D and draws
  only while shown. Until it is zoomed or slid its camera follows the main
  view's focus and zoom, so a part in hand is drawn in both at one scale;
  after that its zoom and its offset from the main view's focus are its own,
  kept per device (ShellPrefs `split_zoom`, `split_pan`) and re-anchored
  when the main view frames (`CadCamera.framed`). It is a column of `layout`
  after the model's own, so its width comes out of the model's: the bin and
  the right column keep theirs, the main view's `seen` rect is the rest, and
  `model_cover()` covers both views, less its header. Everything made from
  the screen goes through the view the point is over: `CadCamera.second`,
  `view_at(at)` (MAIN or SECOND), `ray_origin`/`ray_normal(at, view)`,
  `screen_of`/`behind`/`eye_of(point, view)`. A drag keeps the view it began
  in (the handles' `drag["view"]`, GrabDrag `_view`, Main `_box_view`). The
  wheel, a pinch and two fingers over it zoom or slide it; a drag that would
  turn or slide the main view slides it; a right drag over it does nothing
  (it is square on and cannot turn). The handles and Connect's points are
  drawn in both views (`ViewOverlays`, a CanvasLayer with one clipped canvas
  per view); the pivot mark is on `SplitView.MAIN_ONLY` (render layer 19) and
  the view cube stays in the main view. Short of room with the right-hand
  column open (the assistant or Properties) and the bin folded, Split folds
  that column to its tab while the split is on (`SplitView.fits()` counts
  what folding gives, `has_room()` is the room as it is, `set_on` makes it
  and gives it back) and opens it again when Split goes off, unless a side
  column was opened or folded meanwhile; the menu's tooltip says so (APP_UX4
  quiet: 1280 x 720 with the assistant and Stress open had no second view).
  Off out of the box, kept per device
  (ShellPrefs `split`, `split_side`); greyed with "The window is too small
  for two views" where the model's column cannot give each view 320 points
  (`Room`, not units: a phone at 3x lays 900 units across 390 points), on a
  phone (short side under `Phone.NARROW`) and on a touch tablet held
  upright. fit_check with F8 pressed showed the split on both its phones
  until it was counted in points. Published to the page as
  `brickworksState.split`, `brickworksLayout.split`, and the controls
  `split_front` … `split_fit`, `split_close`. `split_probe` (1280x720 and
  1400x900) puts an 87087 on a side stud of a 2 x 2 from the main view and
  from the second one, counting the actions (the second takes no more),
  checks the columns' widths, the narrow window's grey, the sides, then in
  the second view: a wheel (the main camera's `aim()` unchanged), left and
  middle drags (slide), a right drag (nothing), the kept zoom read by a fresh
  SplitView, Fit, a Ctrl box, Connect picking a 3L pin's point drawn only
  there, and the Rotate tool's y ring dragged a quarter round there; then the
  overlays and that an idle split draws nothing. `-- unrouted` takes
  `CadCamera.second` away and must fail; so must the probe run on efcc83b1,
  before the second view was its own.
- `reference picture` (`ReferenceImage`, `src/ui/reference_image.gd`;
  APP_UX2 refimage): Make › Reference picture… asks for a picture
  (`PictureFile`) and lays it on the floor under the model, as wide as it
  (16 studs at least), at 50%, picked out with its corners showing and its
  settings open (non-exclusive: the model stays to hand). The settings:
  which plane (the floor, standing behind the model square to From the
  front or From the right), width in studs (a step of 0.05 is 1 LDU),
  opacity, Locked, Choose another…, Remove. It is a transparent unshaded
  quad in the window's world; unlocked, its own `_unhandled_input` takes a
  Select-tool press that meets it before any part (scenery aside): a click
  picks it out, a drag slides it, a corner (drawn by `ViewOverlays`)
  sizes it from the corner across. Locked, it takes nothing, and the click
  is the model's. Kept in `ModelStore.reference` and written into saves
  and the autosave after the first line as `0 !BRICKWORKS REFERENCE {…}`
  and `0 !BRICKWORKS REFERENCE_PICTURE <WebP base64>` (encoded once when
  chosen, longer side 2048 px at most), stripped by `_without_app_lines`,
  never in `to_text` (exports, publishing, the assistant). Render and the
  booklet draw worlds of their own; Export's picture leaves it aside
  (`Picture.aside`). `refimage_probe` (windowed, 1280x720, PROBE_SIZE=1400x900
  too) adds it through the menu in 4 actions, types 32.35 studs (647 LDU),
  measures 40% opacity off the window's pixels against it hidden and at
  100% with the tone curve straight, clicks through it unlocked (picks the
  picture) and locked (picks the brick behind, seen from the back), saves,
  begins a new model (gone), opens the save (the same, drawn the same),
  and finds none of its magenta in a Render, the booklet's pictures or
  Export's picture while the window shows it. Every change is one step of
  the person's history (`{"undo": "reference"}`, `Builder.reference_hook` =
  `ReferenceImage.put`); a change to the same setting within
  `ONE_STEP_MS`, or while the opacity slider is held, joins the step before.
  The probe checks Undo, Redo and Undo for laid, slider dragged (a pause in
  it), width typed, slid, sized, stood up, locked, Choose another… and
  Remove. `has_unsaved_work` compares the picture with the saved file's
  (`ReferenceImage.same`) and counts an empty baseplate with a picture; the
  autosave of one brings the picture back (`_autosaved`). The probe checks
  New asks after an opacity change alone, Undo back to saved asks nothing,
  and `write_now` + `restore()` of a picture on an empty baseplate. Its
  undo and unsaved checks fail with `builder.record` out of `_kept`, or the
  picture out of `has_unsaved_work` and `_autosaved`. Browser:
  `window.brickworksState.reference` (`page_state`: the said() settings, the
  picture's length, shown, settings open). Naming a model for work (the
  panel's or Simple's design on a bare Untitled plate, a run's next design,
  Brickify) is `ModelStore.name_for_work`, not `begin`: the picture, hidden
  colours, the bin's sets, share, credit and pins stay, the picture where it
  lies (`_reference_lifted`); the work's step gives back only what the name
  changed (`{"naming": true}` in `put_identity`). The example car's Clear
  keeps a picture laid on it (`begin(UNTITLED, said())`). `picdrop_probe`
  (`src/dev/picdrop_probe.gd`, headless `tools/probe.sh picdrop_probe --
  --headless-ok`; `--pd=` picks cases; windowed `PROBE_SIZE=1280x800
  tools/probe.sh picdrop_probe -- --pd=sp,sd --pictures=DIR` draws Simple's
  plate before and after naming): rp0/rp (ukrev5's), rk (Save's sha256,
  reopened), rr (renamed mid-run), ru (Ctrl+Z of the run leaves the
  picture; bytes back after Ctrl+Y), hb (hidden colours and bin lines kept),
  ce (example Clear), sp (Start from a picture's plates, then a design,
  saved, reopened), sd (Describe it over a picture). On pre261 rp0, rk, rr,
  ru, hb, ce and sd fail: `begin` emptied the picture and the rest.
  The picture's undo steps keep its place in the world (`_in_world`, as the
  parts' steps do), so a step means the same place whatever the lift does
  after it; `ModelStore.reference` stays in the file's coordinates under the
  lift of the moment. Every move of the model's frame goes through
  `ModelStore._frame_moved(world_by, lift_was)`: the web's settle (`_settle`),
  a naming (`name_for_work`), its undo (`_put_naming`) and a world emptied in
  place (the bar's Clear, a mosaic or LEGO Art: `_emptied_in_place`). A move
  in the world takes the parts, views, lights, sub-model frames and every
  place the history keeps, undo and redo alike (`Builder.move_history`: move
  and add transforms, add covers by whole cells, scene lights, sub-model
  frames, the picture's steps, store steps' identities with their lift); what
  is kept in the file's coordinates (`ModelStore.reference`, `cut_kept`) is
  said again by `world_by` less how far the lift followed; `framed(by)` puts
  the picture and the cut shown (SeeInside) from the store. A lift change
  alone never touches the history. `picrev2_probe` (`--prv2=` picks cases):
  su (picture and part steps across the settle, picrev2 F1/P1), sn (a settle
  after a naming, P5), fc (a cut and a delete across the settle, the file by
  sha256), cn (a cut across a naming and a settle), lv, lp, cu, ae/ae1. `picrev_probe`
  (`src/dev/picrev_probe.gd`, headless `tools/probe.sh picrev_probe --
  --headless-ok`, `--pr=` picks cases): nw/op/sc (nothing carried onto another
  model), ce, rn, ub, mv, lf (a lifted Untitled file named: the picture's undo
  where it was laid, picrev F1), lf0, as/as0 (the autosave restored), cl (a
  lifted file cleared, saved and reopened by sha256), st (settle, then a
  fade). picdrop's tip failed lf 3 times (picrev r2_tip.log).
- `camera controls`: orbit, pan, zoom, and framing what is built. `_built_bounds()`
  is what everything frames against, baseplate excluded. View > Viewpoint > Default view
  (0, `Main.default_view`) turns to the usual angle and frames what is built,
  the baseplate when nothing is, as Fit does: it turned the camera alone, so
  a view lost in empty space stayed lost (walk180 A2; `default_view_probe`,
  headless). The view is kept over the floor and on the model, by the mouse,
  fingers, the trackpad and the keys alike (smalls10): while the model is
  upright no turn, slide, pinch, wheel or Fit takes the eye from over the
  floor's plane (y 0, `CadCamera.floor_at`) to under it — it stops 8 LDU over
  (`FLOOR_CLEAR`), and a turn that would go under turns as far as it can; a
  view chosen from below (the cube's Bottom, a saved view, Together) stays,
  and a drag from there comes up but goes no further down; turned over
  (Build's steps from below, `look_from`) the floor is put aside. And the
  middle of the view stays within a quarter of the view across of the
  model's box (`_keep_near_model`, `CadCamera.bounds` = `Main._built_bounds`),
  so a slide, a zoom away from the pointer or a turn begun off the model
  never leaves nothing of it on the screen; a turn begun over empty floor
  far off turns about the middle of the view (`_pivot_near`). Before:
  100 random two-finger gestures left the eye under the floor 46-56 times
  and lost the model 72-94; a right drag 800 px down put the eye 832 LDU
  under the car; Fit kept the tilt and stayed under. `viewfloor probe`; in a
  browser `tools/web/phonewalk_flow.mjs --only=view_floor,view_floor_orthanc
  --sizes=390x844` and `--engine=webkit --device="iPhone 13"`
  (Layout's `eye`, `turned` and `parts_seen`, `Main.parts_seen`). Nothing that begins
  over the interface is the camera's: a wheel notch, a trackpad swipe or pinch,
  or a right or middle press over any panel, dialog, popup or the toolbar is
  dropped (`CadCamera._begins_over_interface`, asking `Main._over_interface`:
  the control Godot found under the pointer, or `_over_panel_at`). Godot passes
  a scroll through any control that does not use it (a list at its end, a dialog
  with nothing to scroll) and never stops a gesture, so the owner's "scrolling
  within a modal ... continues to move the model" was every panel, not one.
  `cursor_probe` scrolls every way over the bin (scrolling, at its top, at its
  end), the colours, the assistant, the toolbar, an open menu, the controls
  panel, the minifigure builder, Make a part, the mosaic, the parts list and the
  timeline and checks the camera did not move; the browser check does the same
  over the bin, the assistant and the controls panel by the view's pixels,
  leaving out the cells a tooltip covers in either picture: the app tells
  the page where one is drawn (`tooltip` in `window.brickworksControls`). A
  bin tile's reached 125 px over the view, and with another tile scrolled
  under the pointer read as the view moving on the grid's light floor (rel-m255).
  Over the model's room a wheel, swipe or pinch asks `Main._wheel_kept`
  (`CadCamera.wheel_kept`) instead: only a control that scrolls, a dialog, a
  drawer or an overlay keeps it; the view cube, the notices and Simple's round
  buttons let it through (the cube kept every one until zoomfix, 12-09). In a
  browser `WheelKind` reads the device: a whole number of 4.000244140625 px is
  a Mac's mouse notch (Chrome and Safari; read as two fingers until zoomfix,
  so the wheel tipped the model), ctrl a pinch, fractions, sideways or under
  4 px a trackpad; and how far (`WheelKind.size`, `zoom_factor`): a notch a
  step, a fine wheel's 8 px a twelfth, a pinch 2^(0.02 px), where each pinch
  event had zoomed a whole step (x4.9 for a x1.6 pinch). Safari's trackpad
  pinch, gesture events only, is handed to the canvas as that wheel
  (src/boot/shell.html). The print canvas, the mould editor and Make a part
  zoom by the same factor. `tools/web/wheel_flow.mjs --url=<export>/index.html`
  (each device's events through CDP at the middle, edges, cube and a panel,
  Full and Simple, 1440 and 900; `--table` prints device x place);
  `tests/test_wheel_kind.py` runs WheelKind's page script in node.
- `two fingers' twist` (`CadCamera._twist`, `_two_fingers`; APP_UX6 twist):
  on a phone, a tablet or a touchscreen, two fingers turned about each other
  turn the view round the up (the turntable's, Build it's turned one too) by
  as much as the line between them turned, about what was between them as
  they began to turn, which stays between them; the model goes round the way
  the fingers did on the screen, seen from above or below (`_twist_way`). It
  waits until the line has turned 10° and each finger has gone `TAP_SLOP`
  round (`TWIST_START`), then takes the whole turn, so a pinch or a slide that
  turns real fingers a few degrees turns nothing and a quarter turn is a
  quarter. Read once a frame from where both fingers are, as is a phone's turn
  by the point between two fingers (`TWO_FINGER_TURN`, 0.016 of the way):
  applied a finger's event at a time, half of that turn was stopped at
  straight down and the other half was not, so a twist seen from above tipped
  the view. While two fingers are down the pointer the engine raises from the
  first (`InputEvent.DEVICE_ID_EMULATION`) is not the camera's: it turned the
  view as far as that finger went, so on pre261 a quarter twist swung a
  phone's view 74° round and tipped it to look straight down, and a pinch
  turned it as far as the first finger spread (59° for the probe's). The pair's slide keeps
  its speed: 0.016 is the fingers' own 0.006 and the 0.01 that pointer added.
  One finger is as it was, both shares. The pinch stays with the events (a
  ratio, whichever finger comes first). Not over the second view, which is
  square on. A trackpad's twist has no event in Godot 4.7
  (`InputEventRotateGesture` does not exist), so it is fingers on glass only.
- `finger taps to undo and redo and turn` (`CadCamera._gesture_ended`,
  `PhoneShell._fingers_tapped`, `_double_tapped`; APP_UX10 phonefingers): on
  a phone or a tablet laid out for a finger, two fingers tapped on the view
  undo and three redo, through `Shell.run_key` (the bar's Undo and Redo, so
  the person's own undo in Together), each saying what it took back, or
  "nothing to undo yet". A tap is every finger down and up within `TAP_MS`
  (400 ms, short of iOS's 0.5 s hold and the app's 480 ms `HOLD_MS`), none
  gone over `TAP_POINTS` (10 points, UIKit's allowable movement) from where it
  came down, and the app not given the first finger (a part carried); a turn
  or a pinch goes further in its first frames. A double tap is two one-finger
  taps within `DOUBLE_TAP_MS` (300) and `DOUBLE_TAP_POINTS` (30): on a part the
  first tap selected, in Select, it turns it as Turn (R) does, one step; on a
  sub-assembly the first tap selected whole it goes in instead (Shell's
  `enter_assembly`, as the desktop's double-click; walk4, appwalk3 F6). A
  finger's hold on a phone is also read at its lift from the page's own
  touch times, that finger's own (`Main.touch_held_ms(index)`: from when
  the page heard the touch begin to its touchend's time, never longer than
  the finger was down, kept per touch identifier), so a loaded page that
  handles the press and the lift in one frame still brings the radial menu
  up for a tap, its More the part's actions (the ring has the hold since
  5a756ff53: `BwRadialMenu.finger_held`, set from `touch_held_ms`, read as
  its watch hears the lift; `_on_phone_hold` where no ring takes the
  press) and Simple's sheet of more like it
  (`SimpleLayer._release`, `open_like`). walk5 (w4rev F1, F5: walk4 read it
  in `_unhandled_input`, after `_input` had let go of the finger, and one
  value for the page): `tools/probe.sh walk5_probe -- --headless-ok
  --case=hold` (`Main.touch_times` stands in for the page) and
  tests/test_touch_times.py (the page's script under node). A part
  in hand puts one down a tap, adding toggles, Delete takes off, Measure and
  the hose tool take points, Motions and Simulate pick a part, as before;
  nothing under the finger, a locked part or a viewer's page: nothing. The
  keys sheet (Help › Keys and controls) and the touch hint name the three on
  a phone. `brickworksState.fingers` counts the taps said and `history` the
  steps to undo and redo, for a browser's count of false fires.
- `phonefingers probe` (`src/dev/phonefingers_probe.gd`, `tools/probe.sh
  phonefingers_probe`, windowed at 390 x 844 laid out for a phone;
  `PROBE_SIZE=1024x768 tools/probe.sh phonefingers_probe --tablet` a
  tablet's): undo and redo by tap byte for byte as the bar's buttons (the
  model's text, its steps and what was said); a second finger tapped during
  a part's drag or a view turn, and two on the top bar, undo nothing; a tap
  with a part in hand takes back the last put down and keeps the hand; parts
  lifted and carried: Undo, the tap's and the bar's, takes the lift back and
  lets go, so a tap after puts no second copy down; a double tap turns 90° round the up in
  one step, undone byte for byte, and on nothing, a locked part, a part in
  hand or with adding on is two taps as before; 100 two-finger turns, pinches
  and twists on the car fire nothing (the least travel printed). In a
  browser: `tools/web/phonewalk_flow.mjs --only=fingers_still,undo_tap,redo_tap,double_turn`
  at 390 x 844 and 1024 x 768, and `--engine=webkit --device="iPhone 13"`.
- `viewfloor probe` (`src/dev/viewfloor_probe.gd`, `tools/probe.sh
  viewfloor_probe`, windowed at 390 x 844 laid out for a phone; `-- --measure`
  prints each count and fails nothing; pictures in shots/viewfloor/): on the
  car and on Orthanc, 100 two-finger turns, pinches, twists and long sweeps
  from the default view, Fit, 100 more: none leaves the eye under the floor
  or none of the model's parts on the screen (inside a part and looking up
  counted, not failed); Fit leaves neither. The mouse on the car: a right
  drag 800 px down stops over the floor and 400 px up looks down again, a
  middle drag of 3000 px keeps the car on the screen, and two fingers spread
  from there to zoom in 4 times keep it (an iPhone walk lost the car so, 1 of
  200, before the pinch was held too; picture `zoomed_in_at_the_edge`); a
  right turn begun at the room's corner keeps it; 40 wheel notches in
  printed. "On the screen" is `Main.parts_seen`: a part whose box's corners
  in front of the eye cover some of the model's room. Bottom still looks
  from under the model, and a drag from there goes no further down and comes
  up.
- `twist probe` (`src/dev/twist_probe.gd`, `tools/probe.sh twist_probe`,
  windowed on the GPU at 390 x 844 laid out for a phone; `PROBE_SIZE=1024x768
  tools/probe.sh twist_probe --tablet` a tablet's, `PROBE_SIZE=1280x720` or
  `1400x900` the desktop's with a touchscreen): an empty model with two
  crossed 2 x 4s, fingers as the window hands them over, a frame at a time,
  each starting and stopping at rest. Two fingers turned a quarter turn round
  the model turn the view 90° ±5° round the up, the tilt within 0.5°, what
  was between them within 2% of the room of where it was, and back again;
  from above and from below a point beside the pivot goes 90° ±5° round on
  the screen the way the fingers went, the view still straight down or up; a
  pinch to three times as wide, two fingers slid 150 units and one finger
  dragged 150 within 1% of what pre261 did (`SAME` in the probe, from its
  `measure` lines there), a pinch and one turned 6° turning nothing; a
  quarter turn with a spread to twice as wide does both; the model as it was
  after each. With the first finger on a part (touchfix): a twist turns the
  view 90° ±5° and a pinch zooms, neither moving a part nor changing the
  selection (compared by part and place, as a part put back comes back as
  another id); the first finger 12 units on before the second comes down,
  the part back and the selection as it was; a pinch whose first finger
  stays still on the ground keeps the selection; one finger dragged on a part
  still carries it. On a phone's and a tablet's layout, a dialog freed while
  open, then a dialog with a field: laid out for a finger (`touch_placed`)
  and `TouchSizing.typing` its field. Pictures in
  `shots/twist/`: the model before and after the quarter turn, and from above
  after it.
- `centred on the model's column` (`CadCamera.seen`, `Main._model_rect`): the
  3D draws across the whole window, behind the columns, and the view is
  centred on the model's part of it (`model_cover`'s "view": between the
  columns, under the bars; on a phone, between the rails, since a drawer is
  put away to build) rather than on the window, where with one column open
  the model sat 168 units to its side. From the top of the column, the
  notices strip's place included, so a notice coming or going never moves
  the model: centred under the strip, the sub-assembly banner a double-click
  shows slid it 22 px from under the pointer, and the next double-click
  missed the part inside (2026-10-19). Fit still keeps the model clear of
  the strip (`CadCamera.covered`, `Main._model_covered`): centred on the
  whole room, it frames to the room less the strip's height at the top and
  as much at the foot, so drawn's stack opened under First steps and the
  month's challenge no longer has its top under them (nightreds,
  2026-11-24; `centring_probe` "a notice shown ... after Fit all of the
  model is below it"). `assembly_probe` double-clicks twice
  at a still pointer across a 600 ms frame and checks the part has not moved
  going in or coming out (21.9 px before). Done by shifting the lens, not the
  camera: perspective is `PROJECTION_FRUSTUM` with the same 45° across the
  window's height and a `frustum_offset`; straight-on, `h_offset`/`v_offset`,
  which for parallel lines is the same picture. Fit (F, Home, the cube's fit
  and every framing) fits the ball round the model to the narrower side of
  that part, not of the window. A column folding or opening glides the model
  to the new middle (the camera's own easing, following the column's slide)
  and holds still while any button or finger is down, so a drag never loses
  what it grabbed; the ghost is re-aimed as it glides (`lens_moved`, told
  once each step is on the camera: told before, the ghost rested a step
  behind, a stud from where a click at 390 x 844 put the part, and
  `wingplace_probe`'s sweeps put a part down on red; wingfin, 2026-11-24).
  Sliding the camera instead (`h_offset` in perspective, tried 2026-10-12)
  looked at the model 10° from the side. Godot's `project_ray_normal` and
  `project_position` assume a centred frustum and are 0.09 rad out at 168
  units, so the first lens shift missed every click in `assembly_probe`: every
  ray from the screen is `CadCamera.ray_origin`/`ray_normal`, which invert
  the projection the view is drawn with (`unproject_position` is exact as it
  is), and `tests/test_lens.py` fails on the engine's two anywhere in `src/`
  but the mould editor's own camera and `camera_probe`, which calls them to
  show they miss. `camera_probe` checks the shifted view
  against a camera of its own the size of the seen rect (same picture to
  0.000 px, same framing), every ray back through what is drawn, that
  Godot's would miss, the hold mid-drag and the glide. `centring_probe`
  (Xvfb, `--resolution 1280x720`, and `--resolution 2560x1440 -- --ratio=2`
  for two pixels to the unit) folds each column in turn, presses F and
  checks the model's middle is within 2% of the middle of its part, all of
  it inside, then picks five parts from the world (a straight line from the
  eye reaches each first), checks hiding each changes the pixel at its point
  and a click there selects exactly it; on the code before this, the middle
  is 168 units out. It also takes an exported picture (`Picture.take`, the
  share card's and the Studio thumbnail's path) with the lens shifted each
  way and requires the model in the same place in both: the window's lens
  never reaches a camera of its own. Where it sits there is the picture's
  own framing, which centres the box round the model, not what is drawn
  (1.8% left and 9% low on the probe's flat scene, either way). A
  check that aims at the model must find it again after a column opens or
  folds, Q among them (it brings the bin out, and in a window with room for
  one column the model moves 338 units): `cursor_check.mjs` does, and
  `nav_flow.mjs` frames the model before the view tools, since its pinch
  at the middle of the view now ends under the baseplate. `tools/web/centre_check.mjs --url=…` does the centring
  is 168 units out. Then, at 1x only (a picture is drawn at its own size
  whatever the window's pixels), the pictures (`_pictures`): with each
  column folded, Export › Picture at 2400 x 1600 of the example car and an
  L of bricks (a long low arm, a short tall one), the car's share card
  (1200 x 630) and Studio thumbnail (800 x 600), and once Orthanc; and the
  critique's corner shot of all three drawn on clear (`ModelShot`). What is
  drawn (`Image.get_used_rect`) has its middle within 2% of the picture's,
  fills 80 to 97% of its narrower way and touches no edge (in
  `shots/centring/`). Framed on the box round the model (before 2026-10-13)
  the car's picture was 3% right and 5% low, filling 64%, and the L's 8%
  left and 9% low, filling 44%; framed on every part's corners, all within
  0.3%, filling 88 to 91%. The pictures take about 70 s of the run (358 s
  at load 30 to 40), and say how long each model took.
  `tools/web/centre_check.mjs --url=…` does the centring
  and the five clicks in Chromium at 1x and 2x (`brickworksLayout.centre`
  and `.targets`, `brickworksState.selection`).
- `the view from the keyboard`: + and - (= without shift, the keypad, Page Up
  and Down; `Main._zoom_key`) zoom a wheel notch a tap; arrows turn the view
  and shift-arrows slide it, unless a selection (nudged) or the booklet (stepped)
  has them; W A S D slide it as in Studio, and nudge a selection; Page Up and
  Down raise and lower a selection instead of zooming when there is one; held
  past `HOLD_AFTER` (0.22 s) the view keeps moving at a rate per
  second (`Main._steer_from_keys`, `CadCamera.key_hold`); nothing fires while a
  text field has the caret. Asked for by the owner. `controls_probe` presses each
  (zoom in, out, keypad, Page Down, turn, tilt, slide, held +, typed -), and the
  deploy's browser check (`tools/web/check.mjs`) moves the real web build with
  -, a held arrow and shift-arrows.
- `escape and quitting`: Escape steps out of whatever is up, innermost first (the
  mosaic dialog, a selection, the parts list, the timeline) and with nothing up
  does nothing. It used to quit the desktop app, which closed it from the mosaic
  dialog once and ended a design run 46 minutes in. Ctrl+Q (Cmd+Q) quits on the
  desktop. `controls_probe` presses Escape with nothing open and fails, from
  `_finalize`, if the app quit under it.
- `quitting cleanly` (`src/render/worker_tasks.gd`, `WorkerTasks`; `Main._exit_tree`):
  the window's close button, File, Quit, Ctrl+Q and any `quit()` end the app
  with exit 0 and the working model written. The engine keeps a worker task,
  and the GDScript it runs, until somebody waits for it; one waited for over
  frames was not when the app quit in between (a model of 600 parts or more is
  weighed on a worker after every change, `Main._weigh`), and the engine freed
  it after GDScript had gone: SIGSEGV in the task's destructor, then SIGABRT,
  every time a big file was closed straight after opening (2026-10-16; it was
  read as "files that carry parts" because the sets tried were big). Every
  task the app waits for goes through `WorkerTasks.add` and `collect`, and
  those still out when the tree goes are collected then; Brickify's dialog
  tells its run to stop (`Brickify.Progress.stop`, asked between its steps,
  inside the laying too, `Shapes.lay`'s "stop") and collects it before
  freeing the checker it reads: a 64-stud bunny held the quit 24.6 s, and
  goes in 0.6 s. And the autosave
  waits 2.5 s for a change to settle, so an edit made just before closing
  was lost: `Main._exit_tree` writes the working model now
  (`ModelStore.write_now`). `quit_probe` (headless) runs the app twice, a
  1,000-part model each time, deletes a part (its sub-model copy with it)
  while the weigh is out and quits by the close request and by File, Quit:
  each exits 0 with a task out, and its autosave is the model as it stood at
  the quit; and a third run closes the window 3 s into Brickify's run on the
  bunny at 64 studs: gone within 8 s (`--only=brickify` runs that one).
  Pass: exit 0 and `quit: quits cleanly and keeps the last edit`.
  `noted-close` and `noted-menu` quit the same two ways with the restore
  notice said first, so the bell's list holds the app's lambdas as the tree
  goes (each run checks `NOTICES` > 0): with the list a static's (pre261
  eeed8e286, live f957fb671) all four aborted, exit 134, in a window; it is
  kept on the tree now (`TreeKept`), and `tests/test_static_lambdas.py`
  refuses a static that may keep a lambda (`bench/results/quitcrash-2026-12-07/`).
  On main both runs exit 134 and their autosave still has the 50 parts. The
  windowed close button is pressed for real with WM_DELETE_WINDOW from
  outside, which on a bare Xvfb needs the atom made first (Godot asks for it
  only if it exists, as a window manager makes it): results for 2026-10-16
  in `bench/results/quitcrash-2026-10-16/` of the main checkout.
  And with File, Render… at work (`RenderDialog._exit_tree`,
  `RenderOutput.close_now`): the window closed during the draft of its first
  open (`render`) and of its second (`render-again`) exits 0; a 4K picture
  being encoded as it closes is written whole (`render-keep`; it used to be
  lost without a word), a Good picture half drawn writes nothing and the
  log says `render, as the app closed: the picture was not finished`
  (`render-cut`), and a turntable keeps its frames drawn and says how many
  (`render-turn`). The draft needs a display: `-- --windowed` under
  `gpu env MESA_VK_WSI_DEBUG=sw xvfb-run -a godot --headless … quit_probe.gd`
  runs the app windowed; headless, `render` and `render-again` open and
  close the panel with no draft, and the rest are left out. `--runs=N`
  runs each way N times, closing the draft 0 to 7 frames in. Every render
  way also lists what of the app's scripts is still on the signals of
  RenderingServer and every other engine singleton as the tree goes
  (`LEFT-ON-ENGINE`), which must be none: they outlive GDScript, and a
  lambda left on `RenderingServer.frame_pre_draw` (no `self` in it, or a
  static function's) aborts the exit, exit 134, every time. That was the
  abort quitting during a second open's draft once (2026-10-17): a probe's
  own timing lambda, not the app; a node's method or a lambda using `self`
  goes with the node (planted, the check names the first and the run exits
  134; it passes the second). Results in
  `bench/results/renderquit-2026-10-17/`.
  And with work of the app's own still going as it quits (2026-11-06,
  `bench/results/quitabort-2026-11-06/`): `booklet-asking` (File,
  Export, Instructions…, its Save dialog up 2 s, File, Quit), `save-asking` (Save as…,
  the same), `booklet-drawing` (the window closed while the booklet is drawn),
  `booklet` (windowed only: the booklet written whole, its job over, then the
  window closed), `reading` (a 40,000-part model read on a worker) and
  `updating` (the updater hashing a 16 GB sparse file on its thread). Each must
  exit 0 with none of the C library's or the engine's abort lines in its
  output. On pre261 the asking ways and `booklet-drawing` aborted every run,
  headless and windowed ("corrupted size vs. prev_size in fastbins" or "double
  free or corruption (!prev)", exit 134): `Shell.run` handed `Working.attend` a
  lambda of its own script, and the coroutine a command runs in, waiting on
  objects the scene tree does not free, kept it into GDScript's teardown. A
  command is handed on as `Shell._run_now` bound to its name now. Quit within
  a frame or two of the dialog showing and pre261 went cleanly (Working was
  still waiting on a frame), hence the 2 s; `booklet`, its job over, was clean
  on pre261 too. `reading` and `updating` dumped core, their task or thread
  left to the engine: every task, group and thread the app sets going goes
  through `WorkerTasks` (`add`, `add_group`, `start`) and is collected as the
  tree goes.
  And with a dialog of the app's up (2026-11-07, `src/ui/modal_dialogs.gd`,
  `ModalDialogs`; `bench/results/dialogclose-2026-11-07/`): the engine drops a
  close request sent to a window with an exclusive child (`Window`'s
  `_event_callback`), and every AcceptDialog, ConfirmationDialog and
  FileDialog of the main window was one, so with Godot's own file dialog up
  (no xdg portal; File, Open's and Import's always) or any question, the
  title bar's X, Alt+F4 and the session ending did nothing until it was
  answered (desktop018, 0.18.0 and 0.19.0). Now nothing is the main window's
  exclusive child: a dialog that would be is made not transient to it the
  frame it is up (a window is its parent's exclusive child only while
  transient), keeping its exclusive flag, so a screen reader still hears it
  as modal (a11ymodal, 2026-11-08: dialogclose first made them not
  exclusive, which the engine reports as not modal; `a11y_modal_probe`).
  `ModalDialogs`, the root's last node, takes the events the main
  window would have refused while one is, and gives the dialog the keys back
  on a press beside it. A dialog's own questions stay exclusive to it, and
  Reference picture stays not modal. The app still asks nothing as it
  closes: the model is kept as the working model. `dialog_close_probe`
  (windowed, 1280x720, in the suite) sends WM_DELETE_WINDOW from outside
  (`tools/x11_close.py`, after making the atoms a window manager makes) with
  nothing up, Import's file chooser, Save as…, New's question and About: each
  heard, its scene tree gone within 2 s and the process within 5 s (0.7 to
  1.8 s seen, the longer under twice the box's load), exit 0, no abort; the
  part taken off kept;
  a click on File beside the chooser opens no menu, and Ctrl+N starts
  nothing. On pre261 every dialog way was still up 5 s after, exit 3.
  `quit_probe`'s close only emits the root's signal, which never met this.
- `text fields give the keys back` (`src/ui/focus_guard.gd`): Enter, Tab,
  Escape or a press anywhere outside a text field ends the typing, in every
  field — the model's name, the part search, the brief, the properties'
  numbers, a minifigure's name — and every key acts on the model at once.
  Escape also puts the model's name back. Owner: "When the user names a build
  (renames it), the text input never loses focus and can't control the CAD
  controls." `typing_probe` ends a field by Enter and by Escape,
  `a11y_keys_probe` and `toolcolumn_probe` by Tab, and `uxfixm_keys_probe` turns
  the view by an arrow once the keys are the model's; `typing_probe` also
  ends the model's name by Enter, a click on the status line, Escape and Tab
  and presses a view key the frame after, 1 looking from the front and Left
  turning at once (handbuild_probe's until 12-11, re-homed in reds20).
  `tools/web/focus_check.mjs --url=…` ends a field each way in a browser and reads the
  picture, so it fails on a build from before (9 failures on 2026-10-11's
  live site) and passes after. What Enter kept is what a later Escape puts
  back: a busy tab hands every key since its last frame over in one, so a name
  typed, Enter and Escape half a second later came together, and the Escape put
  the old name back (tabs_flow's rename at a load of 40 to 60, 2026-10-14).
  `typing_probe` (`xvfb-run -a godot --path . --resolution 1400x900 --script
  src/dev/typing_probe.gd`) sends the keys before one frame, and
  `focus_check`'s last case sends them in one task of the page; both fail on
  480b81a (the live site reverted the name 3 times in 3, and kept it without
  the Escape). Nothing in the parts bin but its search takes the keys
  (2026-10-16): a part's tile, a category, Make a part, Print and Stickers
  were buttons that kept the focus once clicked, and Right on the timeline
  then walked the focus round the bin instead of stepping (the CAD task
  test's browser run). `controls_probe` presses Right and Left on the
  timeline; `partsdock_probe --place` takes parts by a click on their tile in
  the parts browser, checks the tile kept no keys, then opens the timeline by
  B and steps it by Right and Left (handbuild_probe's until 12-11, re-homed
  in reds20; `a11y_keys_probe` checks Return on a tile); `focus_check` does
  both in a browser, reading the timeline's place.
- `status line`: bricks, whether it stands and what it weighs, of the model and
  not the baseplate under it (`Main._on_rebuilt` takes `ModelStore.scenery` off
  the count and the weight): it said 62 bricks and 149 g over the 61-brick
  example car whose parts list says 48 g. An empty baseplate says "Nothing
  built yet: pick a part, then click the baseplate". It is the status bar's
  (`src/ui/status_bar.gd`), along the foot of the window — see
  [building](building.md). Batches, triangles, the catalogue count and the
  frame rate come back with `--stats` (and count everything); they were the
  first line every visitor read.
- `build animation`: what the assistant just put down goes up on the baseplate
  in build order instead of appearing at once (`BuildPlayback`, played from
  `Main`'s `built` handler; never in a run driven from the command line). Only
  the app's own designs go up: what a session's call puts down (the web
  connector, the MCP port; `CommandSocket.at_work`) is drawn whole as the call
  answers, because the answer tells Claude it is built. Since a check from
  outside stopped putting the design down (a8e1aa5), every design submitted to
  a tab in view went up for 2.5 s after that answer, and `arrival check` failed
  every shown case (2026-10-13); `claude_undo_probe` holds both halves. Only
  what is new: `Assistant.fresh_ids` is what the last build or edit put down or
  moved, and everything else stays on show (`BuildPlayback.play_new`), so a
  recolour plays nothing and `add_rooms` plays the rooms; a design the app's own
  run showed as a draft (or drew as it streamed in) and then submitted unchanged
  is already standing and plays nothing either. Up to
  `PLANNED_UP_TO` (200) new bricks the order is the booklet's
  (`Instructions.plan`); past it, course by course, one sort of packed keys. A
  step costs a count per batch: `BrickWorld.begin_reveal` writes each batch
  once with its bricks in build order, so the ones on show are always the first
  so many, and `reveal_through` raises `visible_instance_count`. Any change to
  the bricks being revealed ends it with everything shown (`reveal_ended`);
  a change elsewhere — the ground laid wider under a design that outgrew it,
  the moment it is built — leaves it playing. A batch written in order is not
  also rebuilt first. Outside a reveal the world on screen rebuilds a big
  change a slice a frame (`BrickWorld.rebuilds_in_slices`, set by `Main`;
  ModelShot's copy rebuilds whole, because its picture must be). The whole
  assembly takes at most `LONGEST_MS` (2.5 s), several steps to a frame on a
  big model, by the clock on the wall: the engine's frame time is smoothed
  towards the display's rate, and timed by it the Falcon's 2.5 s took 16 s in
  a browser drawing in software. A click or a key ends it, with the model whole. Nothing plays
  where nobody can see it (`Main._watch_view`): a browser tab out of view
  (`document.hidden`) or a minimised window. A tab that goes out of view
  while it plays ends it. Out of view, `Main` also turns off the window's 3D
  drawing (`disable_3d`). A design that arrives out of view, checked or
  submitted, has the camera framed on it (`_ground_for_the_model`'s
  `and_frame`), so whoever looks finds it in view, not wherever the camera
  was left. ModelShot's pictures have their own viewport, so
  they still draw. `FramePace` slices are then 200 ms rather than half a
  frame, so a design goes down at full speed while Claude waits.
  `tools/web/arrival_check.mjs` times the model's arrival in a browser,
  shown and hidden. `playback_probe` checks the order and the prefix on a small model, that
  only new bricks are hidden, and on the owner's Falcon Heavy
  (`src/dev/fixtures/falcon_heavy.json`, 4,242 parts) that starting takes
  milliseconds and no frame of it more than 30.
- `toolbar`: the bar across the top holds the menus (File, Edit, View, Build,
  Tools, Help), the model's name and Account; the toolbar under it the file,
  undo, the tools, the clipboard, snap and turn step and the view. Both are
  [building](building.md)'s `menus and toolbar`. The bar wraps onto a second
  line where it does not fit (an `HFlowContainer`) and the toolbar folds its
  least-needed groups away (`Toolbar._fit`): as one row the old bar set the
  width of the whole window, and on a phone the assistant's rail was off the
  page. `tools/web/fit_check.mjs` asks for New, Save and both rails on both
  phones, and samples the model's part of the window at every size: nothing
  but the view cube over it, and in a laptop's window 60% of the width.
- `drawing only what changed`: `IdleDraw` (`src/render/idle_draw.gd`). The
  app drew every frame with nothing moving: 3.9 ms of the RX 6700 XT a
  frame at 1400x900 (5.5 ms in the owner's bigger window), 58 a second, 23%
  of the card and 35% of a core, for a model standing still; in Chromium on
  SwiftShader the page's main thread was 106% busy and Chromium 597% of a
  core. Now Godot's low-processor mode draws a frame only when something was
  written to the RenderingServer: the camera moving or easing, an edit, a
  step of the build animation, the ghost, a button the pointer lights, a
  part's picture, the loading shimmer (a shader reading TIME is redrawn while
  it is on screen). Standing still: one frame drawn in 5 s, 0.7 ms of the
  card a second, 6% of a core; in Chromium 0 of about 900 frames drawn and
  no WebGL call at all, the main thread 4% busy. Everything still runs each frame (the connector's clock,
  the command socket, FramePace): on the desktop at 60 a second standing
  still and 144 for half a second after anything is drawn or a FramePace
  slice runs; in a browser at the page's own rate (sleep 0, the page's one
  thread cannot sleep). So nothing may write to the RenderingServer every
  frame for nothing: a value set again unchanged is a frame drawn. Nor a
  label on a timer: the Claude panel's "Claude is building — N calls, m:ss"
  ticked every second from Claude's first call until the tab was switched
  off, so in Chromium on SwiftShader, after any call of Claude's, the page
  drew a frame of 12 to 15 CPU-seconds back to back for good (89 to 185
  CPU-seconds of the GPU process in 20 s standing still, 0.2 before the
  first call, on 6 parts and on the 535-part station alike) and every
  picture Claude asked for waited behind the frames queued (2026-10-16; it
  and the run card's clock now move with Claude's calls). The
  camera set its pose every frame (`CadCamera._apply` now stops a hundredth
  of a pixel from its target and sets nothing at rest), the axis gizmo
  (the view cube since) redrew itself (now when the camera turned) and the pivot mark rebuilt its
  lines (now when they moved). A frame that draws nothing never reaches
  `frame_pre_draw`, so `OwnFrames` ends one after every node's `_process`
  for `Main._watch_own_frames`. Probes run with every frame drawn, as
  before, unless they turn low-processor mode on first (`IdleDraw.for_the_app`):
  most count on a drawn frame for every frame they wait. `--bench` draws
  every frame. `idle_probe` counts the frames drawn standing still (fails
  past one a second; the old code drew every frame, and with the mode on
  still 7 a second in software for the camera and gizmo), names the node
  whose processing draws them, and checks each change is drawn and then
  nothing: a turn easing to rest, a right drag, a brick put down, every step
  of the build animation, the ghost, a lit button, a part's picture. It opens
  a model of its own choosing, the house, or the castle with
  `-- --model=res://models/castle.ldr`, and the suite runs both: it used to
  open on whatever other probes had left on the baseplate, and passed or
  failed with that. On the castle a few frames of work redrawing the window
  for nothing is seconds of software drawing: the first part taken in hand
  drew a dozen pictures for the bin's tiles out of sight, the whole window
  each, 23 s of the castle with the pointer still (2026-10-13; the house hid
  it in under a second). Those tiles are drawn only in frames drawn anyway
  now (`PartThumbnails`).
  `tools/web/idle_check.mjs` counts the same in Chromium. Frames that draw
  nothing still run every script, so what a script does every frame must be
  in proportion to change as well. The status line and the pointer each
  asked for the part under the pointer every frame. A look that hits nothing
  marches the whole lattice: 18 to 25 ms on the desktop with the Falcon built,
  twice a frame. `EditVerbs.brick_at` now looks again only when the ray or
  `BrickLattice.revision` changed, and not out of view. `idle_probe` counts
  the looks (`EditVerbs.looked`): at most one in 2 s standing still, one when
  the pointer moves, none out of view while the model changes.
- `a lighter look where frames are slow` (`src/render/frame_budget.gd`,
  `FrameBudget`, made by `Main._watch_frame_cost`; docs/SLOW_DEVICES.md).
  It times each drawn frame that follows a drawn frame: the time from one
  drawing's end to the next, less the frame's own work. Two seconds in, it
  draws frames on purpose until ten are timed. Where the second fastest of
  the last six is over 50 ms, it cuts the next rung (dense, msaa, scale,
  shadow, glow; ssao first on Forward+), several at once when frames are
  4x or 16x over, and looks again while a rung is left (a look after the
  last drew 12 frames standing still in `outline_check`, m93). On the web each frame of a look has a fence
  after it (`GpuFence`) and is timed by when the card passed it, from when
  the card had done the frame before: the page hands frames over at 17 ms
  while SwiftShader draws each in 0.3 to 2 s. The look draws its next frame
  only while fewer than two of its frames are still to be drawn
  (`IN_FLIGHT`), skips no warm frames, and three in a row each over 200 ms
  (`SOON`, `FAR_MS`) are judged at once: a slow device is cut after three
  frames, not twelve, and no frame at full cost is left queued ahead of
  the cut. Holds (the parts bin's read-backs) cannot fool a frame timed
  by its own fence. So the empty editor is cut on its own while it loads,
  not at the first turn of the view. It never raises the look again. On
  Apple's software renderer (a Mac whose GPU has no OpenGL of its own, the
  Intel VM's paravirtual one) the whole ladder is cut before the first frame
  and no look is taken (`known_slow`, `cut_all`): its frames are tens of
  seconds. A probe leaves it off unless it calls `watch()`. The page
  reads `brickworksState.look`, and a check pins cuts with
  `window.brickworksLookAsk = {cuts: [...] | null, look: N}`.
  `tools/probe.sh look_probe` checks the judgment on a budget of its own,
  on the GPU that nothing is cut, and a look timed by fences of a card of
  its own (`FrameBudget.fence_by`): a quick one, the drawing stopped
  inside the look, cuts nothing; a slow one (400 ms) is judged after three
  frames, never more than two ahead of it. `-- --shots=DIR` writes three views
  to `cmp` against a checkout before: identical to rel-m87 on Forward+, and
  on Compatibility through zink (the env is in the probe's header; under
  Xvfb without it, Compatibility draws on llvmpipe, in software).
- `every look drawn before it is needed` (`src/render/look_warm.gd`,
  `LookWarm`, made by `Main._warm_first_pick`, web only, not in a probe).
  WebGL keeps no program binaries, so each look linked its programs in the
  frame it was first drawn, every visit: the first turn 5 (the pivot's
  cross), the first selection or hover 8 (the outline's mask and passes).
  Once the bin is usable the ghost and the joint marks are drawn at once,
  then each look in `LookWarm.LOOKS` (outline, pivot, a grab's ghost, every
  plastic a batch can have, the cut and see-through ones) at no size where
  the camera looks, one a frame, only after 600 ms untouched and once the
  card has done the last (`GpuFence.finished`), and all again whenever
  FrameBudget's cuts change (a cut shadow or glow is a new program for every
  look). The page reads `brickworksState.looks_warm` (`warmed`, `of`,
  `took_ms`, `again`). Where the browser offers KHR_parallel_shader_compile
  the shell turns it on for the engine's context and answers Godot's
  compile-status question at once, so both shaders and the link go to the
  browser's compile threads together (`window.brickworksParallelCompile`).
  `tests/test_look_warm.py` holds `LOOKS` and `NOT_WARMED` to every shader
  and every script under src/ that makes a material: a new one in neither
  fails the suite. Checked in a browser by
  `bench/results/perfshader-2026-12-06/shader_pair.mjs`: every program the
  page links logged by act, two builds at the same moment; after the
  warm-up the first orbit, hover, click, place, grab and Select all link 0.
- `toolbar`: the file (Save, Open, Export), what to make of it (Parts list,
  Mosaic), Help — and Clear at the far end, which asks first, because it takes
  the undo history with it. It wraps onto a second line where it does not fit
  (an `HFlowContainer`) and its status words end in "…" rather than widen it:
  as one row it set the width of the whole window, and on a phone Clear and
  the assistant's rail were off the page. `tools/web/fit_check.mjs` requires
  both on both phones.
- `cut-away` (`src/ui/see_inside.gd` drives it, `BrickWorld.set_cut` draws it):
  `K`, View → Cut away, or the toolbar's cut button puts a plane across the
  model along Y (the axis last used), through its middle, taking away the side
  the eye is on; a strip at the foot of the model (above the key strip and the
  timeline) has X, Y and Z, a slider that drags it
  through the model (the wheel moves it too), where it is in bricks up or studs
  in, Flip (`Shift-K`), Ghost (what is cut away left faint) and ×. The strip
  lies in the model's room (`SeeInside._place`, by `Main._model_rect`, as the
  render queue does), in its middle: one line where the room has it, and
  where it has not (Stress's panel, the bin and the assistant beside the
  model) as wide as the room, its three groups (what it is by; the slider or
  Shrink, Grow and the size; Flip, Ghost and ×) wrapping to a line or two
  more. Laid out for a finger its buttons are a fingertip each way
  (`TouchSizing.size_panel`). Made one width for the window it ran past the
  room, its Ghost and × under the columns (APP_UX5 striproom). Each part
  is sorted by its box against the plane (`BrickWorld._write_cut`): wholly on
  the near side, drawn by its batch as ever, with the plain shader and its
  early depth test; wholly past the plane, not drawn; across it, by the
  batch's own second MultiMesh (`Batch.through`) with a `_cut` variant of its
  shader (`plastic_cut.gdshader` and three others: one-sided and two-sided
  opaque plastic share one, told apart by its `cut_cap` uniform, perfshader)
  that is handed the plane.
  The shader that cuts must discard, which loses the early depth test: when
  every part was drawn with it, a close view of Orthanc cut through the middle
  took minutes a frame in a software browser. Each batch is written nearest
  first, so a drag changes counts and writes only the parts it crosses.
  Measured in software (llvmpipe) on Orthanc: a frame cut at 60% costs less
  than a whole one (0.4 s against 1.3 s), turning the cut on is 65 ms of the
  app's own work and dragging it 11 ms a plate. On the GPU (2026-10-16) the
  cut on is 162 ms of that work and a plate 2.0 ms; `see_inside_probe` holds a
  move under a tenth of the work of turning the cut on (a whole frame was the
  yardstick, and on the GPU a frame is 18 ms of the GPU's own), with the model
  tree folded and open beside it. From 84d72cf8 (2026-10-26) to 2026-10-31 a
  move cost a third of that work (32 to 57 ms), none of it the cut's: the
  model tree heard the world's every redraw and counted every part again at
  each, and twice a second besides. It counts once a change now
  (`Inventory.pieces_of_model`, `Outliner._refresh`). The variants discard what is past the plane and draw the back
  faces as the cut face (`cut_cap` in `plastic_body.gdshaderinc`: flat,
  square to the plane, hatched in the part's colour) — LDraw's surfaces are
  closed, so a back face seen past the plane is exactly where the plane is
  inside plastic. The pointer goes where the eye does: `BrickLattice.cut`
  skips cells past the plane, so a click reaches the floor of a room whose roof
  is cut away. The baseplate is cut too. A model replaced (opened, cleared,
  designed afresh) ends it. The booklet and the assistant's pictures are drawn
  from worlds of their own and never see it; Export's picture is the world on
  screen and does.
<!-- covers: ui:cut away by a shape -->
- `cut away by a shape` (`src/render/cut_shape.gd`,
  `BrickWorld.set_cut_shape`, APP_UX4 8): View → Cut away by → A box, A sphere
  or A cylinder, or the strip's first list. A shape goes round the selection,
  or with none takes the middle of the model off from half way up; its faces
  sit on odd LDU, whole plates apart, round where it is round. A knob on each
  face (`SeeInside._draw_knobs`, the move handles' colours) is dragged to push
  or pull that face a plate at a time, the wheel over it moves it one, Shift
  drags the whole shape, Esc or a right click puts it back; the strip's Grow
  and Shrink move every face. Parts are sorted by their box against the shape
  (`CutShape.side_of`: outside drawn whole, across drawn by `Batch.through`,
  inside not at all), and the cut faces are the plane's caps with the normal
  of the shape's face where the eye's line leaves it
  (`cut_shape.gdshaderinc`). Under a shape every part across or inside still
  casts its whole shadow (`Batch.shade`, shadows only), so nothing outside
  the hole changes. The cut, plane or shape, is kept with the model
  (`CutShape.META`, `BrickWorld.cut_kept`, one line per file, in the file's
  coordinates) and comes back when it opens; a shared model's viewer opens
  it whole. `set_cut_marks` paints the cut's faces magenta and any other
  inside face green, for `cutshapes_probe` to count.
- `x-ray` (`src/ui/see_inside.gd`, `BrickWorld.set_xray`): `I`, View → X-ray, or
  the toolbar: everything but the selection — or, editing inside a
  sub-assembly, everything but it — is drawn see-through
  (`see_through.gdshader`: a few percent of fill and an edge, unlit, no shadow,
  no depth), from a MultiMesh of each batch's own beside the batch's, written
  once (60 to 100 ms of work for Orthanc's 8,785 parts, spread over frames). The
  pointer passes through the ghosts (`BrickLattice.see_through`, apart from
  `unseen`, which is hiding by hand) to what is solid. With nothing selected
  and nothing entered it says what to do and stays off; leaving the
  sub-assembly it was showing ends it. The baseplate stays solid, as somewhere
  to put a part. The timeline hides what is to come from both the solid and the
  see-through; the build animation draws the model whole and splits it again
  when it ends.
- `stress view` (`src/ui/stress_view.gd`, `BrickWorld.set_stress`): View →
  Stress (under X-ray) tints each part by the one stud joint that alone holds
  it, as Balance weighs it as the model stands (`Stability.check` with
  `with_margins`, on the status bar's own worker weighing, `Main._weigh`):
  red under a margin of 1 (past the studs' working load, 1 N a stud), amber
  under 2, every other part its own colour faded; the baseplate faded too. A
  joint that shares its load with others (a bonded wall) is never weighed and
  never tinted, and a contact on a part with no studs (an axle through a
  cross block) is not a stud joint. A touch shares no joint's load (Balance):
  what stands on a touch alone past where it touches is red ("stands on a
  touch alone, its weight past where it touches"), and what stands on one
  over it says so. The weighing is `Main.weigh_joints`, which the status
  bar's verdict asks too (with its margins wherever there are threads), and
  a session's `weakest_joints` reads the same numbers, so the three agree. Pointing at a part (Select in hand) puts on
  the status bar's left what it carries: "Plate 2×10: carries 11 g on 1
  stud, 141% of what it can" (`StressView.used_words`: its load over its
  working load; "under 1%" for one nothing levers; "margin" was an
  engineer's word, polish5), or how it is held when no one joint holds it. A red or
  amber part's right-click menu has Ask Claude to brace this under Ask Claude
  about this… (only then, and never with the assistant off): it selects the
  part and what holds it and writes the request with the joint's numbers into
  the assistant. Its panel (`src/ui/stress_panel.gd`, `StressPanel`), down
  the column beside the model while Stress is on (`Main._tool_column`; under
  the view cube it covered the parts at the model's right edge), is laid out
  as Simulate's (polish5): a head with the verdict in a sentence
  (`StressPanel.verdict`: "Holds: the weakest joint carries 4% of what it
  can.", "Too weak: 5 joints carry more than they can, the weakest 141%.",
  "Falls: the Plate 2×10 stands past where it touches.", "Tips over: …";
  `fields()["tally"]` keeps the count "6 past working load · 0 near it" that
  `StressView.ranked`/`count_words` and `weakest_joints` say), a table
  "Weakest joints" / "Strength used" whose rows (`StressPanel.Row`, drawn on
  ListRow) read the part's one name (`PartWords.shown`) and its figure
  ("Plate 2×10 · 141%", "Falls", "No hold"; lifted: "Lets go", "Falls off",
  or the share of what lets it go), worst first (a piece on a touch past it
  first, then by margin; every red and amber one, and the weakest of the
  rest to make 8), "‹ 2 of 8 ›" (or "8 listed") at its foot, and the
  legend folded under What the colours mean: a row or an arrow selects its part
  and frames it with what holds it (`Main._show_weak`), and says why in the
  words pointing at it says and what would fix it (`StressView.fix_words`:
  "It needs 1.4 times the hold it has: brace it, give it more studs, or move
  weight back over the Brick 1 x 1"). Close turns Stress off. Drawn only: no
  paint, no history step, no revision. Off, it
  costs nothing; on, each change's weighing takes longer (1 s after turning it
  on for 75969-1's 925 parts, 3 s for Orthanc's 9,541, on the GPU box).
  A joint pins or axles alone make is weighed too (Balance's pins: "on a
  friction pin", "on an axle keyed in its hole"), and its words and the
  brace request say so. On the Cat D11 (6,793 parts drawn) Stress took 47 s
  and listed 14 joints, every one on studs (walk256's D12); it takes 7-9 s
  at load 35-50 (`technic_stress_probe`, under 10) and weighs 146, 125 of
  them pins or axles; `weakest_joints` answered in 11.6 s in the app at load
  49.
  Known gaps: a part standing on the floor or a baseplate is held by the
  floor, so a tower's foot is not weighed; a clip, hinge, ball or turntable
  is not weighed. `tools/probe.sh stress_probe` (hand-worked cantilevers, a bonded
  wall, the shipped models none red, and a joint of each kind past its load
  said by its kind: a free pin "turns with nothing holding it", red, by no
  ratio and no load it lets go at, "studs'" and more studs only for studs,
  drvrecheck F2), `touch_probe` (walk180's tug bow amber
  at 0.86 with its ladder and without, a plate on a touch past it red and a
  weak joint, columns pressed down standing on studs and on a tile, and in
  the app the verdict, the view and `weakest_joints` agreeing) and
  `technic_stress_probe` (the D11 weighed as Stress weighs it, timed, its
  pins and axles among the joints and in the words), `stress_view_probe` (the menu, the
  tint, the hover, the brace offer, two OMR sets and Orthanc pictured in
  shots/stress/), `stress_list_probe` (the panel on hand-worked cantilevers
  and a plate on a touch: the count as `weakest_joints` says it, the worst
  first, every row clicked and stepped selecting and framing its part; then
  10297-1's 3,164 parts reading "0 past working load · 0 near it"; pictures
  in shots/stress_list/; `-- time FILE RUNS` times Stress coming on, for a
  base checkout too); `src/dev/stress_sets.gd -- FILE.mpd ...` counts red and
  amber on any sets.
- `strengthen a weak joint` (`src/assembly/strengthen.gd`, `Strengthen`;
  APP_UX8 #8 strengthen): with a red or amber row of Stress's panel chosen,
  the fewest parts that make the joint hold, offered under the row's words
  ("Strengthen adds a Plate 1 x 2 across the seam, onto the Brick 1 x 4
  beside it. Then it holds about 2.6 times its working load.") and drawn as a
  ghost where they would go (`Pattern.GHOST_SHADER`). Of three kinds, a
  builder's: a plate (or a brick) across the seam onto a part of the side
  that holds, on a filler where the tops differ, or under the seam (a tie); up
  to three bricks and plates under it from the ground, the baseplate or a
  part below (a prop); a friction pin through the next two holes in line (a
  pin). Each candidate is checked for room as a part put down by hand
  (`Builder.room_for`), weighed as one with the joint by Balance's rule, worst
  of every way it could come off (`Strengthen.held_as_one`), and the best four
  then weighed with the model as Stress weighs it (`Balance.measure` with the
  parts in, on a worker for a big model): offered only when the joint is
  then above its working load and nothing that held before is past its own.
  Strengthen puts them down as one step to undo ("Strengthen: ..."), in the
  sub-assembly and step a part put down by hand goes, selected. From my
  bricks (shown only when the person has a collection, off) makes it of
  parts they own in colours they have one left of after the model's own
  (`CollectionStore.on_hand`), and says when one is not theirs.
  `weakest_joints` answers each red or amber joint it lists with the same fix
  and the `edit_model` call that puts it down ("Call edit_model
  {"add":[...],"picture":false}"), `mine=true` of the person's parts; the same
  fix as an earlier joint's said as such. Read-only: nothing is changed
  until the call is made. `tools/probe.sh strengthen` (and
  `PROBE_SIZE=1280x720`; windowed, through the sign-in screen): ten weak
  models, each's fix offered, put down, weighed, undone to the byte and made
  over MCP to the same bytes; From my bricks; a picture of each ghost.
  A model that tips over whole (Stability's "tips", which no joint holds)
  is offered a foot (`Strengthen.find_tip`, smalls4, APP_UX9 #4) when no red
  or amber row is chosen, or the row chosen holds: a column of up to three
  parts from the floor (the ground or the baseplate, never a part of the
  model) up into the open sockets of a part out past the edge it tips over,
  "Strengthen adds a Brick 2 x 2 under its right side, down to the ground.
  Then it stands, its weight 1 studs inside its back edge.", kept only when
  the weight is then 0.5 studs inside what it stands on (measured as
  Stability measures a tip) and no joint is past its working load that was
  not; or why there is none ("No foot of up to three parts reaches the floor
  under its right side far enough out to stand it: widen its base that way,
  or move weight back over it, by hand."). `weakest_joints` gives the same
  ("The whole model tips over: ... Call edit_model {...}"). The status bar
  names a tip as a tip ("tips over, 0.7 studs past the right edge"), a lean
  ("leans past what holds it") or "top-heavy" first, then the weak joints
  Stress lists red ("; 1 weak joint (levered)"): the walk's tower of 2 x 4s
  on one corner stud read "2 weak joints (tips)" beside Stress's "0 past
  working load". Check stability says a lean as itself and selects only
  joints' parts. `strengthen_probe` drives the walk's tower (offered with no
  row chosen and with its first row pressed, put down, "stands up", one undo,
  the same over MCP) and a pole whose overhang no foot reaches.
  Known gaps: a fix is looked for within two studs of the parts past the
  joint and among the 120 parts nearest it; a tie is a plate or a brick of
  the common rectangles, a prop of 1 x 1 to 2 x 4 columns, a pin a friction
  pin; a joint that only a part across several seams would hold is said to
  have no fix. A foot is a column of 1 x 1 to 2 x 2 under the 120 parts
  farthest out; a base widened, or a counterweight, is said, not put down.
  Since fixit (12-10) Stress's button is **Fix it** and its words lead with
  the fix's reason ("Ties the Plate 1 x 6 to the Brick 2 x 2: then it holds
  4x the load. Fix it adds ..."), and every part comes in a colour the
  catalogue has it made in (`PartLibrary.made_nearest`).
- `fix it: stability proposes the fix` (`src/ui/fix_offer.gd`, `FixOffer`,
  Later; `Strengthen.offer`; beatall AHEAD #8 fixit): the one fix for the
  model as weighed, the weakest place past its working load first (a piece
  off a touch, then the joints, up to three places), else a foot for a
  model that tips whole, offered in one line, never a dialog: its reason,
  **Fix it** and × (not now, kept for that place until the model changes),
  the fix a ghost where it goes. Full: **Tools › Check stability** offers it
  after its verdict (`Main.offer_fix`). Simple: after every weighing of the
  model (`Main._weigh`, margins weighed there too, a slice a frame without
  threads) whenever something is past its working load, by itself. At a desk
  it is a bar at the head of the model's column (as a copy's first acts);
  on a phone or a tablet a line of the strip, folded to "Fix it" in Simple
  on a phone. Fix it puts the parts down as one step ("Fixed: ... — Ctrl+Z
  takes it back"); a change hides it. Without threads the look is paced
  (`Strengthen.paced`: the tree from the weighing's own `Report.tree`, the
  fixes weighed on a copy of the model copied a slice a frame,
  `Balance.measure_paced`). `tools/probe.sh fixit` (headless): twenty
  models each with one seeded weakness, 16 or more standing after the first
  offer, every offer with room, in colours made, with its reason, one step,
  one undo to the byte; the shop's offer in 300 ms or less; the shop's and
  Orthanc's worst frame while it looks a slice a frame. `tools/probe.sh
  fixit_look -- --pictures=@out` (1280 x 800, and `PROBE_SIZE=390x844 --
  --touch`): Check stability's line and ghost, pressed it stands, one undo;
  Simple's line by itself; dark and light pictures, before and after.
  Known gaps: a part in the air (floats) is said, not fixed; a lean or a
  load stood too high on a narrow column (top-heavy) is no joint and has no
  fix offered.
- `lift by a part` (`src/assembly/lift_test.gd`, `LiftTest`, Later;
  `Balance.ring_of`; APP_UX8 #13 loadtest): Stress's panel has **Lift**;
  pressed, a part clicked (selected: a click, a tap, a tree row) is the one
  the model hangs from, off the floor (the baseplate stays the floor and is
  refused). Balance weighs it with that part as the one support
  (`Balance.support_of`): each joint that alone holds what is past it
  carries it, levered about the edge it would turn on, pulled where it
  hangs. The joint furthest past what lets it go (moment / ultimate > 1,
  1.92 N a stud, 3.07 N into a part a stud wide) lets go first, all past
  it comes away, and the rest is weighed again, to 12 rounds; a part held by
  nothing ("left behind") and a piece standing on touches past them
  ("falls off") come away too; a pin that turns under it swings and stays.
  The lifted part's own stud joints are weighed together when two or more
  share the load (`ring_of`). Tinted only: the part lifted blue, what comes
  away red, a joint past its working load or a swinging one amber; the panel
  heads "Lifted by Brick 1 x 4: 14 parts come away, 23 g of 27" and lists
  each thing that comes away first ("lets go · Brick 1 x 4 and 13 more",
  its why as the tooltip and under the list), then the joints nearest
  letting go; a row pressed selects and frames its parts and keeps the lift.
  A change while lifted lifts again by the same part; the part gone, it asks
  for another; a new model drops it. On a worker on copies for a model past
  `Stability.ON_A_WORKER_FROM`. `weakest_joints lift_by=N` (the same
  `StressView.lift_paced`) answers with each part that comes away by number
  and the joints left; it changes nothing in the window. `tools/probe.sh
  loadtest` (and `PROBE_SIZE=1280x720`; windowed, through the sign-in
  screen): an 8-brick wall holds at the hand's 0.35, a 16-brick wall's
  one-stud joint lets go at the hand's 2.02 with the 14 named, the same over
  MCP; edit and undo lift again; the car by its roof holds, by a headlight's
  round plate it comes away whole. Known gaps: drawn in place, not hanging
  (the tints say what moves); a part held two ways shares its load and is
  never the one that lets go; a stud's clutch is the same for every part
  of its width; nothing lets go by tearing a touch.
- `swing by a part` (`src/assembly/swing_test.gd`, `SwingTest`, Later;
  `Balance.Moving`, `Balance.weigh_moving`; APP_UX10 #7 swoosh): Stress's
  panel has **Swing** beside Lift; pressed, a part clicked is the one the
  model is swung by, like a toy: 1 m of arc in 0.5 s, a quarter turn, down
  through the bottom of a circle 0.64 m round the shoulder, upright at the
  bottom, along its longer level way, from still to still on the minimum-jerk
  path (fastest 3.75 m/s at the bottom, pulling 3.25 times its weight). At 43
  moments (every 1/40 and the two of the hardest push) each part feels
  m (g − a) and its own turning couple; each joint carries all past it, as
  Lift weighs it, and its worst moment is kept. The first joint past what lets
  it go goes with all past it, and the swing goes on without it. Tinted as
  Lift is; the panel heads "Swung by Brick 2 x 4: Plate 2 x 10 on the right
  comes away first, 0.19 s in: 5 parts, 8.3 g, at its 2 studs", each row
  with when, and a row that lets go offers Strengthen: the fixer's ties and
  props for what comes away (at a joint, or a piece nothing joins; none up
  from the floor, which a swing has not), each judged by
  swinging the model again with it in, offered only when the part comes away
  later or not at all; put down, the model is swung again by the same part.
  Lift and Swing give way to each other keeping the part. Always on a worker
  on copies where there are threads. `weakest_joints swing=N` (`arc=` metres,
  seconds, turn) says the same and the fix as an edit_model call; nothing is
  written. `tools/probe.sh swoosh` (headless): hand sums on 3 cases within 1%
  (`bench/results/swoosh-2026-11-20/hand_sums.md`), ten gallery seeds before
  and after Strengthen, the panel and MCP, Orthanc and 10179 timed. Known
  gaps: drawn in place, not swinging; one arc (a child's), not every way a
  toy is waved; Strengthen finds no fix of up to three parts for some (2 of
  the 10 gallery seeds); a frame while the worker swings 10179 can pass
  100 ms, as Lift's does (KNOWN rows in the probe).
- `stud directions` (`src/ui/stud_map.gd`, `StudMap`, `BrickWorld.set_painted`;
  APP_UX5 seeing2): View → Stud directions (under Stress) draws every part in
  the colour of where its studs point, from its male stud connectors turned
  with it: green up, red down, blue to the front (+z, the side the front
  view sees), yellow back, orange left, cyan right; up and one other way is
  the other way's colour (a 4070's side stud reads "front"), two ways or more
  besides up black, no studs grey. A legend over the model lists the
  facings the model has, with counts, and its × turns it off. Drawn only:
  no paint, no history step; a part put down while it is on is painted
  too; Stress turns it off (and it turns Stress off). A session gets the
  same with `view_board {"studs": true}`: six views and the legend under
  them in one picture, and the parts whose studs are not up named in the
  words. `tools/probe.sh seeing2` (the car's 61 parts worked out from their
  connectors and read off the picture view by view; the window's colours
  and legend; pictures in SEEING2_SHOTS or user://seeing2_probe).
- `connection points` (`src/ui/joint_marks.gd`, `JointMarks`, a Later class
  made by `Shell._process` the first time a part is in hand;
  `Builder.joint_end`; APP_UX9 jointmarks, quiet since studmarks 12-07):
  View › Connection points, on out of the box (ShellPrefs `joint_marks`),
  marks where the part in hand can connect on the parts within four studs
  of it (`REACH`, nearest first, `MOST` 2,000 at most, a part of more than
  `BIG` marks only those near where it is pointed at); nothing with nothing
  in hand. In the window each mark is quiet: its shape's outline alone at
  `QUIET_SIZE` (a stud's a 3 LDU ring on its top), a line `LINE_PX` wide,
  translucent (`QUIET_ALPHA`), no fill and no edge, in the theme's focus
  blue, deep on a light part and pale on a dark one or in a hole
  (`BuildFeel.deep_on`, by WCAG contrast); whole within `SOFT` of the part
  in hand's box, fading to none at `REACH`; gone where it is under a few
  pixels; grey ones (what the hand cannot take) not drawn; those inside the
  ghost's box left to BuildFeel's lit rings (where it lands: a 3.6 LDU ring
  on each stud's top, 2.25 px, the same blue by the ghost's colour). The
  owner's ask: the solid blue discs in dark rims on every open stud
  swamped the model. `tools/probe.sh studmarks_probe -- --pictures=DIR
  [--light] [--phone]` pictures the car, close, the hotel and close on its
  roof with the marks on and off and checks they cover under 3% of the
  model's pixels; `--time` times the hotel's frame with them on and off.
  Read from the part as the hand seats it
  (`JointSnap.ends_for`, the stud connectors, `PartMesh.sockets`): filled for
  what goes in (stud, pin, axle as a cross, bar, ball, hinge pin), hollow
  for what takes one (anti-stud, pin hole, axle hole as a cross, clip,
  a hollow's mouth, socket), whose inside is the size of what goes in; a
  hole's mouth underneath is its anti-stud too, one mark. A pin or an axle
  is marked by its ends only: its record's anti-studs along its round's side
  (`JointMarks.on_round`) and its hollow middle drew rings in the air round
  an upright pin (the MCP walk's session, 11-17). A bore is a clip's bar
  line only on a part named for a clip; elsewhere a ring at each open mouth
  where no stud, pin or axle ends. Blue what the part in hand can
  take, faint grey what it cannot (`JointSnap.mates`; studs and anti-studs
  by the hand's own), amber the hand's own end on the joint it is aimed at,
  over everything. Drawn as one MultiMesh of quads, the shapes worked out in
  the shader (a session's picture in full, a dark edge 1.25 px round each);
  flat on its face and gone from
  behind, balls and sockets to the eye, bars and clips along their length.
  The card fades and cuts the batch to `REACH` of the hand each frame (the
  shader's `near_from`/`near_lo`/`near_hi`, the part in hand's frame and
  box, set by `_show_near`; a session's picture draws with the shared
  material, full and uncut), so the batch holds the parts within `REACH`
  and a margin (none at first, half `SLACK` then `SLACK` while the parts
  found stay under a quarter of `MOST`, a step back when they reach it, so
  Orthanc is found within `REACH` alone) and
  is worked out again only when the hand has gone the margin (`STEP` at the
  least) from where they were found, the pointer is on a part not in it, or
  the part in hand or the model changed; written to the card only when the
  parts found are not those in it, and never read back from it (`_fill`
  keeps what it wrote: `MultiMesh.buffer` waits on the card, 0.8 ms a time).
  The cost check says how many workings out and writes the car took in its
  frames with the marks on (jmfix).
  A child of the builder, so Export picture's `aside` hides it; ModelShot,
  StudioRender and the booklet draw worlds of their own. `tools/probe.sh
  jointmarks` (pictures in user://jointmarks_probe or --shots=DIR).
- `controls panel and hint`: the keys sheet, opened with `F1` or Help, Keys and
  controls, and every key on it actually doing that; Settings (`,`, Tools,
  Settings…) is the same panel's other face (`ControlsDialog.open()` and
  `open_keys()`), never shown with it (APP_UX A1: the keys were a scroller one
  row tall over the settings). The sheet is `SHEET_WIDE` (Main insets it again
  on `face_changed`, at `wide()`), two columns of whole sections as tall as the
  window; under 600 units across (a phone's sheet, `ControlsDialog.STACKED`)
  one column of rows each two lines, its keys and pointer over what it does
  at full width, its keys the theme's KeyChip (check: `keys_phone_probe`,
  `PROBE_SIZE=390x844`, polish1); its box (focused as it opens, not on a touchscreen) keeps the rows
  whose keys, words or section say every word typed, and the letters typed run
  no tool; Escape in it closes the sheet. Besides the list it adds each key a
  menu shows that the list does not name (Open, Save as, the steps, the
  cut-away, F2, Y), in the menu's words, from `Shell.key_text`. Its box reads
  the words of the submenus a row's command is in as the row's own
  (`ControlsDialog._says`, `_within`): "cut away" keeps A box, A sphere and
  A cylinder, in View, Cut away by; and a row whose words finish its
  submenu's ("A box" in "Cut away by") is said whole, "cut away by a box"
  (`_said_whole`; words6, APP_UX6 14; `words6_probe`).
  `keysheet_probe` (1280 x 720; PROBE_SIZE=1400x900 too) counts the rows wholly
  in sight (36 of 85 at 1280 x 720, 51 at 1400 x 900; 20 needed), types "hinge" and "undo" with real
  keys, and checks `,` and Tools, Settings show the settings and no key. Settings'
  last line says which build this is (`BuildInfo.describe()`): "Brickworks 0.1.0,
  released 2026-10-10 (3f2a9c1)" in a release, ", development build" from
  source, and on the web the version before the deploy's commit and time. The
  desktop window title carries the version too. `--about` prints the same line
  ([release](release.md)). One table,
  `ControlsHint.for_keyboard()`, in sections (Building, Selecting, The view, The
  timeline, Panels), holds every control the handlers answer to, redo, Ctrl-A,
  Delete, Escape, the numbered views, shift-middle-drag, shift-scroll and the
  double-clicks included. Keys are drawn as caps; the mouse, trackpad and fingers
  as pictures (`assets/ui/controls/*.svg`: a mouse with the button lit, a drag
  with four arrows, the wheel, two fingers, a pinch, the arrow keys), chosen by
  `ControlsHint.pieces()`. The panel adds, beside each row, the cursor that
  control shows (`Binding.cursor`), and the words as tooltips. The middle-drag and
  shift-middle-drag rows change verb and cursor with the "middle button slides"
  box, and so does the strip. Asked for by the owner ("shouldnt their be a list of
  controls with corresponding icons"). `cursor_probe` checks the panel draws
  pictures and caps and that its middle row follows the setting, and saves
  `shots/cursors/help_dialog.png` and `strip.png` to look at. The strip of
  keys over the model's foot is off at first (since 12-06) and shown by View ›
  Panels › Key strip; `keys_probe` (reds19) chooses it from the keys under the
  studio's frame and checks it shows, inside the window over the status line,
  and that choosing it again hides it.
- `keys of one's own` (`src/ui/keymap.gd`, `src/account/keymap_sync.gd`,
  APP_UX A11, 2026-10-30): every tool has a key (Shift-X Move, Shift-O Rotate,
  Shift-I Hinge, Shift-V Clone, Shift-P Paint, Shift-G Hide, Shift-Delete
  Delete), C paints the selection alone (with nothing selected it says how to
  paint), and the sheet's "Keys like" (and Settings') puts on BrickLink
  Studio's, Mecabricks' or LDCad's keys. Clicking a key's chip on the sheet and
  pressing another sets it; Esc keeps it, Backspace leaves none; a key that is
  another's is refused saying whose, the keys kept for themselves (Esc, Enter,
  Tab, F1, F6, Space, Home, End, Backspace) and, on the web, the browser's own
  (Ctrl-N, T, W, Tab, R) are refused too. "Back to these keys" drops one's own.
  `Keymap.read()` turns each key into the key the handlers already answer
  (`EditVerbs`, `Shell`, `Main._key_pressed`) or into a command run by name;
  layers are own, preset, Brickworks' tool keys, then the handlers' own, and a
  key a higher layer takes unbinds the lower. Kept in `ShellPrefs` (`key_preset`,
  `keys`, `keys_at`) and, signed in, on the account: `GET/POST
  /api/account?op=keys` (`profiles.keys`, `supabase/keymap.sql`, additive), the
  newer of device and account winning. `keys_probe` (windowed, 1280 x 720;
  `PROBE_SIZE=1400x900` too; `--shots=DIR`) presses each tool's key, Studio's
  twenty keys under its preset (V H C L, Ctrl-L, Ctrl-Shift-L, Ctrl-Shift-V,
  WASD, the arrows and Shift-arrows, Ctrl-G, Ctrl-U, Ctrl-T, Ctrl-0, Ctrl-= and
  -, Ctrl-F), Mecabricks' and LDCad's, sets Shift-B in the sheet with a clash
  and Tab refused, and starts the app again on its data folder to find Shift-B
  still the Paint tool's. `controls_probe` presses every advertised key, then
  runs itself again under each preset (one alone: `-- --preset=studio`). On the web,
  `tools/web/keys_flow.mjs` sets Shift-B and reloads the page (local build or
  a preview, `preview_checks.sh … keys`), signed in to a throwaway account of
  its own that a second browser must find the key on, deleted after: on the
  shared test account two runs at once (rel-m249's live and preview
  batteries) put each other's keys back and both failed (2026-11-02). Not
  proven by a check: the account's half before keymap.sql is applied (the API
  answers `ready: false` and the keys stay on the device).
  Every key a message, tooltip or name read out names is the keymap's now
  (`Keymap.filled`: "{show_all|shows everything}" is "alt-H shows everything",
  Ctrl-shift-L under Studio's; a command with no key is named by its menu row,
  or the palette's key and its words). Tooltips set once are told with
  `Keymap.tell` and told again on a keys change (`Keymap.retell`, Main);
  `Command.tip` fills its own. `tests/test_keys_named.py` (in `minitest.py`)
  fails on a string in `src/` that spells out a key a person can set, Esc, Enter,
  Tab and the other kept keys aside; its EXCUSED list says why each left is
  left, and fails when one is gone. `keys_probe` checks the hide message says
  Ctrl-Shift-L under Studio's and Ctrl-Shift-H under LDCad's; `mould_ui_probe`
  and `print_ui_probe` press the keymap's Undo and Redo in their editors.
- `colour keys` (`src/ui/colour_keys.gd`, APP_UX2 keys3, 2026-10-30): Shift-1
  to Shift-0 paint the selection one of ten favourite colours, Ctrl-Shift-1 to 0
  the model's ten most used (1 the most; scenery and the inherit codes 16 and 24
  are not counted), as a swatch clicked does (`PartsBin.choose_colour`): one
  change, one undo; with a part in hand the key is its colour. Ctrl-1 to 8 and
  Alt-1 to 9 are browsers' tab keys, so neither is used. The favourites start as
  the ten colours LEGO® sets use most; the keys sheet's Colours rows show each
  as a swatch, and a click on one opens the colours to choose from. Kept in
  `ShellPrefs` `favourite_colours` and, with the keys, on the account
  (`api/account.js` `colours`: ten integers, else 422). Studio's preset leaves
  all twenty unbound, as Studio leaves its FavoriteColor keys. The selection
  keys: Alt-C same colour, Alt-P same part, Alt-J all joined, Alt-I the
  opposite (the app's keys); under Studio's, Shift-V cycles same colour, same
  part, both, all joined, then the part it began from (`Shell.cycle_select`).
  The toolbar's Select by button no longer answers its rows' keys itself
  (`set_disable_shortcuts`): its popup ran a greyed command silently. Menus
  split so each is at most 25 rows and 63% of a 1280 x 720 window (60% until 25 rows measured 62%, swapfind): Make (the
  minifigure, mosaic, brickify, hoses, the part maker and prints), View ›
  Viewpoint (the views and the model's turns), Comments in File; Build ›
  Booklet page, 27 rows once Page setup… joined it, folds the step's turns,
  tilts, this view, usual view and zoom into Build › Booklet page › Step's view
  (19 rows and 9), and View, 482 of 470 units with Stud map, its five panels
  into View › Panels (menurows, 2026-11-07); Edit, 486 of 470 units once Find
  and replace joined it, folds Hide, Show only the selection and Show
  everything into Edit › Show and hide, as Blender's Show/Hide, each with its
  key (smalls4, APP_UX9 #3). Since menus2 (12-06) rows are 30 units at every
  window size: Make is Build › Make, the compares Tools › Compare, and the
  app's own menu shows only Help's rows again. `keys3_probe`
  (windowed, 1280 x 720; `PROBE_SIZE=1400x900`) measures every menu as the
  palette measures Edit, presses the colour keys as a desktop and a browser
  send them, the four selection keys against their menu rows, Studio's Shift-V,
  sets favourite 1 in the sheet and starts the app again on its data folder to
  find it kept; pictures of Build › Booklet page and its Step's view opened,
  and View › Panels (shots/keys3/menu_build_booklet*_WxH.png,
  menu_view_panels_WxH.png). On the web, `tools/web/colour_keys_flow.mjs` (local build:
  `--url=http://127.0.0.1:PORT/`) selects all, presses Shift-2 and Ctrl+Z.
  Not proven: Cmd-Shift-3, 4 and 5 on a Mac are the system's screenshot keys,
  so those three most-used keys need setting there.
- `keys for often-used commands` (`src/ui/keymap.gd` `PRESET_KEYS`, the keys
  unit, 2026-11-05): ten commands a builder reaches for often got keys, under
  every preset: Select nothing Ctrl-Shift-A (LDCad's), Find a part by number or
  name Ctrl-F (LeoCAD's; Ctrl-Shift-F under Studio's, whose Ctrl-F searches the
  bin), Same part and colour Alt-A, Replace Alt-R, Stud grid Alt-G, Check
  stability Alt-K, Simulate Alt-U, Motions Alt-O, Reference picture Alt-N,
  Print instructions Ctrl-P (Alt-B until menus2). Ctrl-P, New tab's Ctrl-T,
  History's Ctrl-Alt-Z and the tabs' keys run their rows (`src/main.gd`
  `ROW_KEYS`): through the letters' own handlers Ctrl-P opened the Parts list,
  Ctrl-T opened no tab and Ctrl-Alt-Z undid (keys4fix, 12-09); keys4_probe
  presses each, and undotimeline's hold case presses Ctrl-Alt-Z. `docs/app_ux3/keys.md` is the table: each command with
  none under each preset and why, with Studio's, LeoCAD's and LDCad's keys
  cited. `keys4_probe` (windowed, 1280 x 720) reads that table and fails when a
  command has no key and no row there, or a preset's count differs; checks no
  two actions share a key, each key is on its menu row, and each does what its
  row does under each preset (pictures: the menus, the sheet filtered `alt-`);
  each runs from the parts' search too (typingkeys); Replace set to Alt-Q in the
  sheet runs from Alt-Q. `docs_menus.gd` now writes each row's key as the app's
  own keys have it, so the docs' menus and shortcuts pages list Alt-C and the
  rest.
- `keys for render, the cut shapes and the lists` (`src/ui/keymap.gd`
  `PRESET_KEYS`, its keys2 block, APP_UX5 9, 2026-11-06): eight more commands
  got a key, the same under every preset: Render F9 (3ds Max's, LightWave's and
  Modo's render key; Blender's F12 is a browser's), Render queue Shift-F9, Cut
  away by a box Alt-X, a sphere Alt-Z, a cylinder Alt-Y, Build › Booklet page ›
  Page setup Ctrl-Shift-B (beside Alt-B; the Mac's Cmd-Shift-P is Firefox's
  private window), File › Export › LEGO® Pick a Brick list Alt-L, File ›
  Library Ctrl-Shift-O (beside Open's Ctrl-O). `docs/app_ux3/keys.md`, "Given a
  key in round five", is their table, and its counts' After column the keyless
  now (104 of 210 under the app's keys). `keys2_probe` (windowed, 1280 x 720;
  `PROBE_SIZE=1400x900`) reads that table: each has its key under each preset
  and on the web, no layer of a preset's keys nor the app's own gives it to
  another action; the walk's count of commands with a key (APP_UX5 `counts`,
  98 before) is 106 or more; each key is on its row and does what the row does
  under each preset (Render's panel, the queue, the three shapes cut away, Page
  setup, the Pick a Brick Save dialog cancelled, the Library); Render in one
  key press; each runs from the parts' search too (typingkeys); the sheet lists
  them, its rows keeping a name's capitals ("LEGO® Pick a Brick list",
  "BrickLink wanted list", never "lEGO®"; `ControlsDialog.bindings`)
  (pictures: File, File › Export, View › Cut away by, Build › Booklet page
  opened, the sheet filtered "F9", "cut away", "list"). `keys4_probe` still
  checks the counts and the keyless rows.
- `keys while a field has the focus` (`src/main.gd` `_unhandled_key_input`,
  APP_UX7 #4, the typingkeys unit, 2026-11-08): a field with the keys (a
  LineEdit or TextEdit: the bin's search, Find's field, the assistant's brief,
  a name) keeps only the keys it types with: what prints, with no Ctrl, Alt or
  Cmd (AltGr, sent as Ctrl and Alt, still prints), and the keys that move,
  select and delete in its text, with any modifier, Escape and Tab among
  them. F1, F9, Ctrl+S, Alt+X and every other function or modified key reach
  their commands; what the field does itself (Ctrl+A, C, V, X, Z) it takes
  before Main hears it. Before, Main gave up every key while a field had
  them, and the walk's F1 after a bin search did nothing.
  `tools/probe.sh typingkeys_probe` (1400 x 900; `PROBE_SIZE=1280x720` too;
  needs .env for its throwaway account) goes through the sign-in screen, then
  under each of the four presets, from each of the three fields clicked as a
  person clicks them: "87087" typed, F1 the keys sheet, F9 Render,
  Ctrl+Shift+B Page setup, Alt+X the box, Ctrl+S saved, 1 press each; a
  sentence of letters, digits, Space, Shift's capitals, brackets and - = typed
  runs nothing (the model's bytes, its undo list, the view, the selection, the
  tool, nothing open) and lands whole in the field; Ctrl+A, C, X, V, Z act on
  the text (selected, copied, cut, pasted, undone) and leave the model as it
  was; the walk's "cut away" typed into the sheet after F1 from the search
  keeps 11 rows at 1400 x 900. Pictures in user://typingkeys (or --shots=DIR):
  the sheet, Render, Page setup and the box from each field, each field typed
  in, the sheet's "cut away".
- `the panel asked for last in front` (`src/ui/hud_front.gd`, `src/main.gd`
  `_add_to_hud`, the hudfront unit, 2026-11-09): every panel of the HUD (the
  keys sheet, Render, Find's list, the minifigure builder and its print and
  mould editors, the mosaic, Brickify, the part maker, Share, Account, My
  collection, the Library, Print on a part, the sticker sheet, Printed
  versions, the page laid out by hand, the viewer's Build it) comes to the
  front of the HUD as it is shown, by a key, a menu, a button or MCP, and as
  it is asked for again while it shows behind another (each panel's own open
  shows it with `HudFront.show_panel`; Account and Share, which their buttons
  open and close, close); as a press lands on it where it is in sight (before
  the press goes on to what it is on); and as the keys go into it (Tab, F6).
  Always under the sign-in screen; Render's veil comes with Render, so what is
  behind Render stays veiled. Before, they stacked in the order they were
  made, and the walk's F1 and F9 opened under Find's list.
  `tools/probe.sh hudfront_probe` (1400 x 900; `PROBE_SIZE=1280x720` too; needs
  .env for its throwaway account) goes through the sign-in screen, makes each
  of 14 panels once with Find's list last, then the walk's Ctrl+F, "87087",
  F1 and F9 (the keys sheet, then Render, takes a click at the middle of what
  it shares with Find's list), then every pair each way round: the one opened
  last takes the click at the middle of the area they share by hit-test and
  by the window's hover, a click on the first where it is in sight brings it
  forward, and the second asked for again comes forward again (Account and
  Share close); then every panel open and
  the account signed out: the sign-in screen takes a click at the middle of
  each, and the keys sheet asked for and clicked then stays under it.
  Pictures in user://hudfront (or --shots=DIR).
- `what's this` (`src/ui/whats_this.gd`, Help, What's This?, Shift+F1, the
  whatsthis unit, APP_UX4 10): the next click on any control says what it does
  in a bubble beside it, and does nothing else, as LeoCAD's, Qt's and Windows'
  own. A sheet over the window takes the click; the control under it is found
  as the window finds it (`control_at`: by canvas layer, then the tree, through
  clips, past what lets the pointer through), outlined while the pointer is
  over it, and its words are its tooltip where the pointer is, what a screen
  reader is told, or the nearest control round it with any; then whether it is
  on, and why a greyed one is greyed (`Shell.why_not`). The bin's chips say
  what a click shows; over the model, what the tool in use does there. Esc, a
  right click or Shift+F1 again leave; the status bar asks while it waits.
  Shift+F1 is the command's own key in every preset, kept for itself as F1 is
  (`Keymap.FIXED`). `whatsthis_probe` (windowed, 1280 x 720; `PROBE_SIZE=1400x900`)
  asks about every toolbar button, bin chip, Properties field and panel button
  with each panel open in turn, as a person does, and fails on an empty answer,
  two alike, or a click that a control heard or that changed anything; one
  click on the Move tool with no question shows the check sees a click act.
- `pointer cursors`: `src/ui/cursors.gd`. The pointer says what the mouse will
  do now, by the tool, the keys held and what is under it, as Studio, Mecabricks
  and Blender do. The owner, on the live site (2026-10-11): "we're not seeing the
  cursor change based on the mode and context". The browser drew what the app
  chose; the app chose too little: Hide, Clone, Rotate, Hinge and Move showed
  Select's pointing hand, the background the arrow though a drag there turns the
  view, and the Orbit, Pan and Zoom tools, Space and Alt nothing.

  | Situation | State | Shown as |
  |---|---|---|
  | Select, over a part | `select` | system pointing hand |
  | Select, over nothing (a drag turns the view) | `orbit` | picture |
  | Select, Shift held (a drag slides) | `hand` | picture, open hand |
  | Select, Ctrl/Cmd: over a part (copies) / over nothing (box) | `copy` / `box` | pictures |
  | a part dragged, or the view held by any button | `grabbing` | picture, closed hand |
  | a part in hand: it fits / refused / still fetching | `place` / `blocked` / `busy` | crosshair with a plus / system forbidden / system progress |
  | a part in hand, over nothing to put it on | `orbit` | picture |
  | Paint, Delete, Hide, Clone, Rotate, Hinge, Move | `paint` `delete` `hide` `copy` `rotate` `hinge` `move` | bucket, eraser, arrow with a slashed eye / plus / turn / hinge badge, system move |
  | the Orbit, Pan, Zoom tools (Shift: the other verb, Zoom out) | `orbit` `hand` `zoom_in` | pictures |
  | Space held / Alt held (Alt-Shift slides, Ctrl-Alt zooms) | `hand` / `orbit` | pictures |
  | a wheel notch, swipe, pinch or key, for 350 ms | `zoom_in` `zoom_out` `hand` `orbit` | pictures |
  | buttons, sliders, the view cube / text fields / a splitter | (the control's) | pointing hand / I-beam / Godot's split arrows |
  | anywhere on the interface: the app bar and its menus open, the tool bar, the panels, the inspector, the status line, the timeline, dialogs and their dim, popovers | `interface` | the platform's own (arrow, or the control's hand / I-beam / resize), never a picture |

  The tools' pointers show over parts and over nothing alike, as the three
  programs do; a drag over nothing still turns the view and says so by
  grabbing. `Main._cursor_state()` fills a `Cursors.Situation` from live state
  every frame and `Cursors.choose()` picks — polled, so a drag ended outside
  the window, a dialog closed by a key and Escape cannot leave a stale cursor.
  It is shown as Godot's default cursor shape, over the model only
  (`Cursors.show_for`, `Cursors.over_model`): Godot shows the default not only
  where no control is but over every control whose own shape is the arrow (a
  panel, a menu's rows, a label, a dialog's face), so a tool's picture on the
  default was drawn over all of them, Paint's bucket over File's menu (the
  owner, 12-07: "the cursor feature doesn't appropriately change based on the
  area it's over"). Over the interface the state is `interface` and the default
  the arrow: the control under the pointer, an open menu or a dialog holding the
  window (`Window.popup_window`, `exclusive`, an embedded window under the
  pointer; tooltips passed through), or one of the app's panels by
  `Main._over_panel_at`, where a click is the interface's. A drag begun on the
  model keeps its pointer across the interface until it is let go (the sheet
  below); then the zone's own. `cursorzones_probe` (tools/suite/windowed.txt)
  puts on every tool, reads the pointer over a part and over each zone three
  ways (the shape given, the picture hung on it, and the pixels the X server
  draws, `tools/x_cursor.py` over XFixes) and pictures Paint over each zone with
  the real pointer drawn in; `cursor_check.mjs` does Paint over File, File's
  menu open, the tool bar, the parts panel, the inspector and the status line
  in a browser (`interface`, a CSS keyword, no `url()`). Every `BaseButton` and `Slider` gets a
  pointing hand (`Cursors._point_at`, on `node_added`), the view cube sets its
  own. There are thirteen pictures and Godot only hangs a picture on one of its
  seventeen system shapes, most of which the interface, the print studio's
  picker, a dialog's resize edges or a row dragged in the outliner show, so
  three shapes nothing else asks for (`Cursors.SLOTS`: help, wait, drag) take
  turns: a picture is hung when wanted (`Cursors._hang`), never on the slot on
  screen. The old table hung the zoom glass on the resize arrows and "place" on
  the drop sign. During a drag a full-window `MOUSE_FILTER_PASS` sheet
  (`_shield`) carries the grabbing hand so a turn across a panel stays one.
  Only while a button holds the drag (`Cursors.Situation.dragging()`), never
  for what a state is called. It went up for the pointer's name: on
  brickworks.diy with Orbit or Pan on, and here with Ctrl held, it covered every
  panel, and a click on a button turned the view instead (2026-10-12).
  `cursor_probe` now presses Paint and a part in the bin with each view tool on
  and with Ctrl, Space and Alt held.
  Pictures are `assets/ui/cursors/*.svg`, drawn by `Icons` at 1x, 1.5x or 2x by
  screen DPI on Windows and X11, 1x on a Mac (NSCursor takes pixels as points),
  and in a browser as CSS `image-set()` of a 32 and a 64 px PNG data URL, put
  on the canvas over Godot's own 1x `url(blob:)` style
  (`Cursors._crisp_on_the_web`), so a 2x screen is sharp. The page is told the
  state (`window.brickworksCursor`). `tools/web/cursor_check.mjs` reaches every
  row with the mouse and keys at 1x and 2x, identifies the picture the CSS
  carries by its pixels against the SVGs, and fails on brickworks.diy as of
  2026-10-11. Escape also throws away a box being drawn (its release is not a
  click) and closes the controls panel.
- `renders for the critique` (views: corner, far corner, front, back, left,
  right, top, and "face", straight down the right way up for a LEGO Art
  picture): the image handed to the assistant so it can see what
  it built, drawn by a SubViewport. Two opposite corners, so every side has been
  seen; a close look at one part of a model too big to judge whole; and, after an
  edit, the bricks that edit added or moved restaged in magenta, so the design can
  find its own change by looking rather than by re-reading coordinates. Framed
  on every staged part's corners and the ruler's ends, the camera slid to their
  middle (`ModelShot._staged_corners`; `centring_probe` checks the car, Orthanc
  and an L within 2%: an L framed on its box sat 3% high). Lit by a key and a
  fill, the fill without a glint (`highlight_probe`, windowed: no view more than
  2% pale; with the engine's glint the front left one drew dark stud tops white,
  2.3%). The stage
  is a copy of the world — the model keeps the colours it was given. It is
  staged again only when the world's `revision`, what is left out or what is
  picked out changed (`ModelShot._restage`, a slice a frame by `FramePace`
  and drawn when whole), keeps no history, and is drawn
  once a try (`UPDATE_ONCE`), not every frame of six: reading a picture back
  waits for everything queued to be drawn, and on the owner's 4,242-part Falcon
  Heavy in a browser drawing in software that read was 45 s. The PNG and its
  base64 are made on a worker. `ModelShot.gpu_wait_us` sums the read-back wait,
  which `Main._watch_own_frames` reports apart from the app's own work. On
  the web the read waits for a WebGL fence first (`GpuFence`, put in a frame
  after the picture is drawn), asked once a frame without waiting, with the
  drawing held meanwhile (`RenderingServer.render_loop_enabled`): every frame
  drawn while it waited was the whole model again ahead of the read. On the
  Falcon in Chromium on SwiftShader (`freeze_check`, 2026-10-11) each read
  waited 16 to 33 s on the page's thread; now 8 to 25 ms, the longest task
  went from 17-33 s to 2-3.6 s and the slowest input from 17-33 s to 3.6 s,
  with the page running at 60 frames a second while the card drew it.
  Held for anything but a person: a key, a click or the pointer moving is
  drawn while it waits (`GpuFence.answer`, the root window's `window_input`),
  the frame it changed and whatever else changes in the 500 ms after it; so
  is what another person in a Build together room does, heard over the
  network (`Together._heard_people`, `_add_look`: their pointer, selection,
  a part they point out, or Claude's point), which waited behind the bin's
  pictures 817 ms to 2.8 s (pointat_flow's first round, pointfix 2026-11-15). The
  parts bin reads its pictures back the same way, eight at a time, and over
  Orthanc in software its first eight held the drawing 30 s and more after
  the model opened: a click on the white wizard selected him at once and the
  window went on showing the frame from before it, "nothing selected" and no
  outline (2026-10-14, `outline_check`, whose idle looks showed the
  selection never left).
- `seams between bricks`: `src/render/plastic_body.gdshaderinc`. A real brick
  is 0.2 mm short of its pitch, so two that meet show a seam; the meshes carry no
  edge lines, and without one a wall of forty bricks and a wall of four drew as
  the same grey slab. Each batch's material copy carries its part's box
  (`BrickWorld._create_batch`), and a fragment near two of the box's faces is on
  an edge and is darkened, half an LDU or one pixel wide, whichever is wider. A
  zero box draws none, so parts-bin previews have none. Check it by eye: the
  gallery's castle and house show their courses, under Forward+ and under
  `--rendering-method gl_compatibility` (what the web build uses, under Xvfb).
- `finishes`: `src/render/plastic_body.gdshaderinc` (FINISHES). Every LEGO
  finish is drawn as itself: chrome (a mirror of a drawn studio), metallic paint
  (the same, blurred, with flake), pearl (sheen), speckle and glitter (flecks in
  LDConfig's own fleck colour and fraction; glitter's flash with the view), opal
  (milky trans with an edge shimmer), glow-in-the-dark (waxy, faint light,
  drawn opaque), fluorescent trans-neon (lit from inside), rubber and fabric
  (matte; fabric woven), milky white (light spreads). `PartLibrary.finish_for()`
  reads LDConfig's finish, MATERIAL and name; `BrickColor.instance_custom` packs
  the finish number, fleck fraction and fleck colour, and `BrickWorld` carries it
  per brick in the MultiMesh's custom data, so a finish costs no batch, no
  material and no draw call: 14 colours of 3001 in every finish are 2 batches.
  The parts-bin previews take it as `finish_override`.
- `true colour`: what a palette value looks like on screen. `PartLibrary.shown_for()`
  draws the black family neutral (LDraw's black is #1B2A34, a blue-black that lit
  read as navy); the lights in `main.tscn` and `ModelShot` are neutral and set so
  a lit face shows about its own colour; `BrickWorld.light_energy()` weakens them
  under Compatibility, which lights in sRGB space. The parts-bin previews keep
  their brighter light: a preview is judged by whether its average reads as the
  colour, and at true exposure a lit blue averaged nearer black.
  Highlights: the sun's specular is 0.25 and the rim's 0.3 (were 1.0 and 1.5),
  `ModelShot`'s key 0.25, and opaque plastic's `base_roughness` 0.28 (was 0.22;
  transparent keeps about 0.09). A flat glossy face at the mirror angle to one
  small light reflects it from every point, so the whole face went white: the
  eleventh Orthanc's dark bluish grey rock was drawn ringed in white bands, and
  there is no white in it (11.6% of the rock lighter than light bluish grey,
  now 3.7%). A larger sun (`light_angular_distance`) spreads the flash over
  more of the face, not less. Specular alone is a knife edge against
  `finish_probe`, which needs plastic to glint so rubber can be without one: at
  0.15 trans rubber stopped differing, at 0.25 slopes went pale; the roughness
  is what lets both hold. On the web (Compatibility) the energy is cut to
  calibrate the diffuse and the glint went with it, so specular has its own
  factor there (`BrickWorld.light_specular`, x2): the web never went pale, and
  without it trans rubber stopped differing from trans plastic. `highlight_probe` turns 48 dark bluish grey slopes of
  three kinds 16 ways, looks from eight directions at two heights and from each
  of the assistant's views, ignores edge pixels (half background), and fails
  past 2% of the model lighter than L 0.80 (the old lights: 8.1%).
- `studs written on the render`: `src/ai/shot_ruler.gd`. Two ticked, numbered
  lines along the model's near corner, drawn by projecting world positions through
  the same camera that took the picture. A render says what was built and not
  where it is, so a number read off the image is the number to write in a
  placement.
- `a step framed` (`Main._frame_step`, `Main.step_box`; uxfixO 12-10, uxaudit7
  #7): the studio's timeline opened on a step, or stepped to one (Next, Back, a
  step's cell, a step found), frames the view on what the step adds and what it
  stands on: the parts up within a fifth of the whole model across of the new
  ones, the plate under them too, from the way the view looks (the viewer turns
  as the booklet does, `_light_step`). Play and a drag leave the view be; shut,
  the whole model is framed again (`_frame_whole_after_steps`). Before, step 1
  of the corner shop was a 1×1 a speck on its 32×32 plate. The Steps tab's row
  pictures land from the top: the first alone, in a browser one at a time
  (`StepPictures._process`). Check: `tools/probe.sh uxfixo_probe
  --pictures=DIR` (the new part 4% of the view or more; `PROBE_SIZE=390x844`).
- `the Booklet's close` (`StepsBar.close_booklet`, uxfixO, uxaudit7 #3): the ×
  or the tool bar's Booklet again puts back what the Booklet found: the
  timeline at the step it stood at, and shut with the whole model up when the
  Booklet opened it (it left the corner shop cut at step 16 of 104). The
  timeline's own Done shuts both, as before. Check: uxfixo_probe.
- `the timeline`: `StepsBar` (`src/ui/steps_bar.gd`), opened by B (Left and Right
  step it, listed in the controls since 2026-10-16), the toolbar's
  Timeline or a design's Build steps. Opening it works the steps out a slice
  at a time (`StepsBar.start` is a coroutine, `Instructions.plan_paced`) with
  the status bar saying which part of it and how far, and Cancel; Timeline
  pressed again, or an edit meanwhile, stops it. Orthanc's took one frame of
  6.3 s in a browser before (2026-10-12). A slider over every brick, from an empty
  baseplate to the finished model: drag it, Start/End (Home/End), Back/Next a
  step (arrows), Play and Reverse (space plays), at 0.5x-4x, the whole build
  taking 6-40 s at 1x. Three orders: Build order (`Instructions.plan`, the
  booklet's, numbered as the booklet numbers them — `Step.caption()`, "Step 12
  of 40 · Window (2x), 1 of 3": a callout's steps go up where the assembly
  will stand and carry the number of the step it goes on in; `booklet_probe`
  checks the timeline and the pages print the same numbers; what the step
  adds is a line of its own under the slider, and the buttons have faces),
  As made (brick numbers, the order what
  stands was placed — by hand, or the order Claude thought of it) and History
  (every add and removal since the baseplate was last cleared, from
  `BrickWorld.history`, which notes add/remove/move/paint/clear with a key of
  generation and number because clear() reuses numbers). In History, bricks no
  longer standing are drawn as ghosts (`BrickWorld.add_ghost`) and taken away
  when the timeline closes or changes order. A ghost is drawn and is not in the
  model: `bricks()`, `brick_count()`, `get_brick()` and the bounds leave it out,
  so a save, the autosave or Claude over the connector never sees one. They were
  plain bricks at first, and a save with History open wrote them into the file. Asked for by the owner ("how
  about both"); it was a forward-only step player. `controls_probe` plays it
  forward and back, pauses, jumps to both ends, checks As made is placement
  order, and that History shows a removed brick before its removal, not after,
  that a save made with History open writes the model as it stands, and that it
  leaves nothing behind. Every row of the bar wraps where the model's room is
  narrower than the row, as its booklet row always did (`StepsBar._build`,
  HFlowContainers): the buttons, with Instructions and Done together at the
  right-hand end of whichever line they fall on; the step's words under the
  slider (`SLIDER_LEAST`); the author's step edits. In one line each, the bar's
  least width was its whole row of buttons, and with the bin, Stress and the
  assistant beside the model it held the layout wider than a 1280 x 720 window,
  Done, Instructions, Account and the status bar's right half past its edge
  (APP_UX6 timelinefit). With room for one line it is one line, as it was.
  The find among the buttons (`StepsBar.FindSlot`) is 120 to 240 units wide
  as the line leaves it room, its words cut to "Find a step" where the whole
  would not show: at a fixed 200 it wrapped Instructions and Done onto a
  second line at 1280 x 720 with the bin open, as a first visit opens
  (smalls6; the row's least 859 units of its 817, now 779).
  Probe: `timelinefit_probe` and `timelinefit_tablet_probe`. Where B opens it: a
  model just opened, on its first step (a set's Build it too); opened again, the
  step it was left at (`_kept_place`); after a change by hand with it put away
  (`StepsBar.edited`, from Main's `_on_model_edited`), on its last step, the
  model as the builder left it, where it showed "Step 1 of 117" after twenty
  minutes of edits (uxaudit14 #6). Probe: `cadfixb_probe`.
- `the steps bar on a phone` (ux15): on a phone held upright (`Phone.on()` and
  not `Phone.wide()`, `StepsBar._compact`) the bar is one row a thumb works,
  Back, the step's number, Next, Parts and More, each a fingertip
  (`_lay_compact`, `_fit_compact`); the rows of buttons, the slider, the step
  edits and the Booklet row go in More's sheet (`open_more`), which a step
  chosen there puts away. At 390 points the studio's bar was 36 buttons in four
  rows, 32% of the screen, Turn right and New page past its edge, and the
  shared model's viewer 11 buttons 28 by 12 points on two rows. The number
  opens Go to a step (`open_go_to`: a chip a step, the one showing lit;
  `controls_by_name` names them `steps_go_<n>` while it is open). A thumb drawn
  along the bar, 40 points across and mostly sideways, is Next (left) or Back
  (right): read in `_input` before the buttons, so a swipe that began on one
  presses nothing (`_let_go_of_presses`). Parts shows the step's parts as
  pictures with their counts (`_lay_strip`, `step_lots_of`, the studio's
  `Thumbnails`), laid again only for another step, each picture on a booklet
  callout's pale card (`StepsBar._picture_ground`, `BwTheme.CALLOUT_GROUND`, as
  Build it's), so a black part reads on the dark bar and a white one on the light. The steps of the same
  model opened again come back to the step left (`_kept_at`, `_kept_key`;
  `Main._toggle_steps(resume)`; a set's Build it from step one does not). The
  viewer on a phone gets `TouchSizing` for its sheets, its bar's buttons on a
  line of their own under the name, each its words' share (Edit a copy for
  Open in Brickworks), and no view cube (two fingers turn and pinch). A tablet
  and the desktop keep their layout. Probe: `ux15_phone_probe` (p15 the
  follower, p18 the studio's timeline; `--phone` at 390 x 844, 430 x 932 and
  360 x 780; 1280 x 800 for the desktop unchanged). Its sheets (More, Go to
  a step, Find a step) draw by the point (`BwTheme.surface_scale`), so what
  the bar puts in them is sized in the sheet's units (`_sheet_room`), never
  `Phone.per_point`'s; `LaidOut.offered` reads the window in the layer's units;
  More's buttons wrap at a word where the sheet is narrower than their words
  (`LaidOut.hold_a_word`). In the window's units More stood about 680 points wide on
  a 390 phone (stepsheet). Page setup, a section's report, Missing and moved
  parts and About ask `BwDialog.sheet_for` / `room_of`, the choice and the room
  as `BwDialog.create` makes them, never `BwTheme.narrow` of the window's units.
  The bar's five read the room their column's row offers (`StepsBar._bar_across`,
  the rail's room taken), not the column's grown width: at 844 x 390, 150%,
  German they ran under the phone's rail (sheetsibs). A sheet shorter than 500
  points lays its answers side by side (`BwSheet.SHORT`); Page setup and the
  report scroll whole there (`scrolls_whole` meta). Probe: `stepsheet_probe`
  (390 x 844, 375 x 667 and 844 x 390, 100% and 150%, en and de; the five clear
  of the rail; More, Go to a step, Find a step, Page setup, the House's report
  and QB Truck's Missing and moved parts: every control inside the window and
  a fingertip, every word whole).
- `build steps`: the model split into steps a person could follow in order,
  nothing placed before what holds it. On the timeline (B) a step, forwards or
  back, is a count raised or lowered in each batch (`StepsBar.reveal_upto`,
  `BrickWorld.reveal_upto`): the batches are written once in the order, and a
  step packs nothing again; under a cut or x-ray it falls back to
  `show_only`. In a browser a count raised hands the batch's kept slots over
  into fresh ones (`BrickWorld.draw_first`): raised in place, the engine wrote
  the new slots into the buffer already drawn from, and a browser sometimes
  never drew it (Vulkan and desktop OpenGL did, 20 runs each, so off the web
  it is raised in place, as before). The timeline at step 4 of a nine-step model, Next pressed as it came
  up, said "4 of 9 bricks" over a view with none (5 of 10 runs; timeline4,
  2026-10-31). The build animation, the cut moved, the booklet's stages and
  its lanes (`Twin.show_first`) raise counts the same way. Only the picture
  showed it, so `in_view_flow` counts the bricks' colours in the view, and
  `timeline_drawn_probe` reads both the scene and the window. An edit to a batch of the order ends it (`reveal_ended`) and the
  bar shows its step again. A step of 42082-1 was 50 to 58 ms headless, now
  the frame's own ~7 ms (`bigmodel` probe). A model wider than 24 studs, of 400
  parts or more (`TILED_FROM`; a smaller one was "Part 1", one step on a page
  of its own), is built a
  region at a time (`Instructions.REGION`): one tile of its plan finished before
  the next, borrowing only the bricks a region is directly waiting on, and the
  booklet starts each on a new page under a banner ("Part 2", or its name).
  On a 1,895-part castle the jump between consecutive steps went from a median
  of 12.5 studs (90th 38) to 6.2 (90th 12). `--booklet=PATH` with `--model=`
  writes the booklet and quits — about three minutes for that castle on the GPU.
  What rests on what is read off the studs (`Instructions._supports_of`): a
  stud reaching up into a part is under it, one reaching down is on a part
  turned over on top of it. The rule is the build check's (`Joints.studs_in`,
  which `Assistant._studs_reaching_in` calls too): the check asks its lattice
  what is past a stud's tip, the booklet asks the parts' own covers
  (`Instructions.Covers`, a point against each candidate's boxes in its own
  frame), and `instructions_probe` holds the two to the same stud pairs on the
  station. A stud from the side holds a part without its resting
  (`Node2.held_by`), and a part no stud seats rests on what its box sits on,
  as before. A
  plate pressed up under parts by its own studs with nothing beneath it goes in
  in the step of the last of them (`_pressed_up`, `Node2.under`), even past the
  step's size. On the held-out steps-score sample (2026-10-16, against main at
  2789cd0): things put in under one already there 19.6% to 11.3%, steps with a
  floating thing 18.1% to 14.9%, steps with a hidden new thing 19.2% to 13.8%,
  tau 0.27 to 0.31; planning the 100 files 16.0 s to 19.2 s, the 1,454-part
  Rebel Snowspeeder 0.58 s. Then pins by reach and a model on its stand in
  its own frame (2026-10-16, against 33da719, side by side): put in under
  11.3% to 6.4%, steps with a floating thing 13.0% to 11.0% (a piece begun on
  the table; 14.9% to 12.7% by the old rule), the 7 Technic files 31.5% to
  24.0%, hidden steps 13.8% to 14.3% and tau 0.31 within noise, planning 1.09
  times, the Snowspeeder 0.33 s.
  Then steps a builder can follow (2026-10-17): a step is drawn as it is
  filled, front and back, by the parts' boxes (`Instructions.Pictures`), and
  a part that would hide one the step holds waits for the next step; a step
  takes what is near any of its parts, and one more of a part it holds at
  that height from twelve studs (`_near_step`, `LIKE_REACH`); a step that puts
  a sub-assembly on takes the parts beside it (`ATTACH_TAKES_PARTS`, and the
  step player lists them on that page, `BuildSteps.lots`); what rests on what
  is read off the covers too (`_contacts_of`: a part no stud seats rests on
  what its cover rests on, a hanging part hangs from what its cover touches);
  a part hanging under one resting on it goes in that one's step on the model
  (`_hung_under`); and a ready part that joins no standing piece of the build
  so far goes after one that does (`_touching`, `UNJOINED_LATER`,
  `_steadier`). A step of wheels is wheels. `instructions_probe` checks a 3 x 3
  plate on a 1 x 1 goes in the step after it, three tiles five studs apart in
  one step, and that a page putting a sub-assembly on lists exactly its loose
  parts. On the held-out steps-score sample (2026-10-17, against d24d4d6):
  steps with a hidden new thing 14.5% to 11.7%, steps with a floating thing
  11.2% to 8.5%, things put in under 6.3% to 5.5%, parts the build check
  calls floating 17.3% to 4.0%, steps of one thing 23.3% to 19.6%, and tau
  0.30 to 0.26, a loss (docs/INSTRUCTIONS.md). A wheel whose name LDraw
  marks as an alias ("=Wheel Rim") is a wheel. Then (2026-10-17, later):
  wheels go on last again (`WHEELS_WITH_HOLDER` off, as the authors build);
  a part hangs only from what holds it from the side or by touch
  (`_hung_under`), not from the part on its studs; the table is under the
  model as it stands; what hides a step's part is drawn near it only
  (`Pictures.open_of`, `in_front`); the covers are read only where a part no
  stud seats is one of the two; and a section of one step goes under its
  neighbour's banner (`_fold_lone_sections`, checked by `instructions_probe`).
  On the held-out sample, judged once against d24d4d6 with the measure as it
  now is: steps with a hidden new thing 14.5% to 12.1%, steps with a floating
  thing 10.3% to 7.5%, things put in under 6.3% to 5.7%, the build check's
  floating 12.2% to 8.0%, steps of one thing 23.3% to 19.5%, tau 0.30 to
  0.28; planning about twice main's. Then (2026-10-17, planner2): what hides
  a step's part is looked for in the cells of space near it
  (`Pictures._built`, `_cover`), a part on studs is asked about covers only
  against parts no stud seats, and `_steadier` reads what a region waits on
  only when another region has a part ready, all three changing no step; a
  loop gives up a pin's, a side stud's or a pressed-up plate's need across a
  sub-assembly before the sub-assembly (`_ease`, level 3); and a sub-model
  off the table joined to the rest is a sub-assembly though it waits on
  nothing outside (`_holds_together`). `instructions_probe` holds 71200's
  subModel-4 and 8032's steering knuckles to callouts. On the held-out
  sample, judged once against 82e027d: the authors' sub-assemblies built on
  the side 51.1% to 54.2%, steps with a hidden new thing 12.1% to 11.4%,
  things put in under 5.7% to 5.3%, steps with a floating thing 7.5% to
  7.7% (within noise), tau 0.284 to 0.285; planning still about twice
  main's. The steps score's build check stands the table where the parts
  reach (`Lbm.PartMesh.lowest_at`), not at the lowest box, which a turned
  wheel's hangs below: the authors' own row 6.3% to 0.9%.
  Sub-assemblies are built on the side, as a real booklet's callouts are: a
  minifigure (by its parts, `Minifig.is_figure`), and any sub-model the file
  places that is small (at most `ASSEMBLY_MOST`, 60 parts, and under 30% of
  the model) and one piece — a top-level one, or one nested a level inside a
  big one (`LdrModel.Placement.unit` keeps "House#1/Window#3", and the brick
  carries it as `Brick.unit`) — or one put on at an angle (most of its parts
  off the square, `_turned`) of any size up to half the model, or short of the
  whole when the model places it itself (a model on its stand, 76161's
  Batwing), built square in the hand with steps of a page's size and kept in
  the order the build would have reached it as a section (its region). What
  rests on what in a turned one, and so its order in the hand, is read in the
  frame most of its parts stand square in, upright as most of them stand
  (`_frame_turned`, `_frame_of`, `Assembly.framed`); `instructions_probe`'s
  wing on its edge is built brick on brick in its own frame. A flexible thing
  inside one goes in as one there too (`Assembly.bundles`). A loop that would cost one its
  callout gives up the needs guessed from touching boxes first, then those
  read off a box, then any but a stud's across a sub-assembly on it (a pin's,
  a side stud's, a pressed-up plate's), and only then the smallest assembly
  on it (`_contract`, `_ease`). A flexible thing drawn in pieces outside a callout goes in as one
  part (`_find_bundles`, `Assembly.whole`). Each stands in the main build as one node; its
  own steps (`Step.in_callout()`, up to `CALLOUT_PER_STEP`, a figure in one)
  come just before the step that puts it on (`Step.attaches()`, no bricks of
  its own, `copies` holding each copy). Copies of one kind (same name, parts
  and colours) ready together are built once, "2x" (`Step.times`; the picture
  shows `shown_ids`, the first copy). A callout's steps carry the number of
  the step it goes on in (`Step.number`; `Step.caption()` is what the timeline
  prints). A part with nothing under it (a tap on a side stud, a wheel) waits
  for what it touches (`_find_hangers`), outward from what is held a wave at a
  time, and one that touches nothing waits for the nearest part below it; a
  link that would make a loop (`_cycles`, the parts on a loop, not those
  downstream of one) is undone and relinked to a part that does not wait for
  it. On Orthanc, parts placed touching nothing already placed went from 193 to
  6 of 8,603, with no step forced. A pin that joins two parts goes into one
  and the others go on it (`_find_joints`): waiting for both put it in last,
  buried between two beams. It goes into the one nearest the table through
  what holds it (`_reach`: studs, side studs, pins and axles either way, what
  a box sits on, from the lowest part that is neither a wheel nor a pin), then
  the lowest, and the lowest where the nearest would close a loop; a joint
  read both ways round is one, held by the nearer. A part held only by a
  guess (off the table, needing only what its box touches) goes in after what
  is held for certain (`Node2.guessed`), and a forced step takes the lowest
  part that is not a wheel. Wheels go on what holds them and tyres on
  their wheels (`_wheels`, by name: "Wheel …", "Tyre …"), whether or not the
  joint is known; a wheel holds nothing up, and goes in last within its
  region: the example car's booklet began with four wheels on the table. Steps take
  4 bricks under 150 parts, 6 under 500, else 8 (`_per_step`). Supports are
  found through a two-stud grid and the order through a set of ready bricks:
  the 8,603-part Orthanc planned in 87 s and now in 5. A model's steps are
  the same however it was reached: `instructions_probe` opens 8159-1, 7410-1
  and 6531-1 as File > Open does (their own parts, skins and figures) and
  8159-1 again, and holds its two plans (worked out, and the author's as the
  booklet draws them) to the same every field (`_same_however_reached`).
  Then the worked-out steps pass the Tested mark's steps test by themselves
  (steps223, 2026-10-24, `HeldSteps`, the last stage of `Instructions.plan`
  and `plan_paced`, so the timeline, booklet, saves and shares agree): the
  steps are built as the mark builds them (`Tested.Steps`, by its joints,
  `Tested.holds_into`), a part that would be in the air waits for the first
  step where something standing holds it, a sub-assembly put on before what
  holds it waits too, each piece of a sub-assembly built in the hand begins
  in its box's first step, and a part a step would hide goes in with what
  holds it, then the first of it. What already builds is left as planned.
  Of seed211's twelve house designs as saved, steps passed 4 before and 10
  after (the fox's two parts its body hides even beside their holders and
  the rover's figure's arm and hand still named); sculpt170's six bench
  designs 2 to 5. The castle's plan 1.1 to 1.5 s. `held_steps_probe` holds
  the fox, the pagoda and the robot (fixtures/house) to it, red without the
  mend, and sculpt170-043 to its plan unchanged. Authored steps are the
  author's and are not touched. A part of the main build that hangs from a
  sub-assembly built on the side alone, and that the mended steps still hide
  (`Instructions._hung_from_side`, `HeldSteps.hidden_ids`), has the plan
  worked out again with that sub-assembly built where it stands
  (`Instructions.in_place`), kept where fewer parts are left in the air or
  hidden, in `worked_out` and `_planned_paced` both (designtested, 12-07:
  roofdesign's keeper hid eight roof plates under its roof at step 57).
  `hungsteps_probe` saves the keeper (fixtures/house/keeper_roofdesign.ldr)
  as Save does, red with `Instructions.reopens` off, green with it.
- `build a model from its booklet's pages` (`tools/bench/booklet_follow.py`,
  `tools/bench/booklet_mcp.py`, `src/dev/booklet_truth.gd`; the write-up is
  Building from the booklet in `docs/INSTRUCTIONS.md`). Can a person build from
  a booklet?
  - `make` writes the booklet and what each page adds (`booklet_truth.gd`,
    windowed, under `gpu xvfb-run` with `MESA_VK_WSI_DEBUG=sw`). It then
    photographs the pages at twice print size (`booklet_print.mjs
    --shots-only --scale=2`, under heavy).
  - `build` runs a Claude Code session with no API key and
    `--strict-mcp-config --tools "" --restricted`. Its one server hands it
    pages and the app's hands and eyes, never the model. It builds in a
    headless app on its own port; `--from` seeds a long book's stretch. It is
    told how a Brickworks page reads; a booklet drawn another way (a printed
    LEGO® one, photographed into DIR/pages, its steps mapped onto truth.json)
    says how its pages read in `DIR/reading.json` or `--reading FILE`.
  - `score` compares the build part for part and page by page: right, near,
    colour, place (carried), part, missing, extra. Each wrong part is put to
    what the builder said of its step.
  - Check: `python3 tools/minitest.py tests/test_booklet_follow.py` (17
    tests). They pin each kind on a known build, a callout counted on its
    attach page, hose segments never judged, carried layers, a server that
    refuses open_model, and a reading.json that changes what the builder is
    told while ours stays word for word.
  - Real runs take 15-30 minutes for 6-12 pages, at most two at once on ports
    9890-9899, from a locked snapshot.
- `score the steps against real sets' authors` (`tools/steps_score.py`,
  `src/dev/steps_score.gd`; the write-up is `docs/INSTRUCTIONS.md`): files of
  LDraw's model repository (vendor/omr) with their authors' `0 STEP` lines,
  chosen the same every run (`sample`: by a hash of the set number, a quarter
  from each of four sizes, themes taken in turn; `tune` and a disjoint `proof`
  of 100 each). Each is opened as File, Open opens it and built six ways: the
  author's steps (every sub-model built apart, as LDraw means them), the
  author's as the booklet draws them, `Instructions.plan` on the model with its
  steps taken away and its parts shuffled (with its sub-models, and without),
  file order and bottom up by height. Each part's step goes to a JSON line;
  `report` says Kendall's tau-b against the author, same-step pairs kept
  together, step counts and sizes, the author's sub-assemblies built on the
  side, and new things hidden from front and back, put in under a part already
  there, or floating at their step (held to nothing on the table: the model's
  first parts, and the first parts of each piece of the finished model a step
  begins, as the authors build a second vehicle in the hand; and again with
  only the model's first parts), each with a 95% interval from resampling
  the files; `compare BEFORE AFTER` pairs two runs file by file. "Held" is the
  probe's own graph (`Stability.contacts` and the joints the build check
  reads), not the planner's. Every run first checks the measures on models
  with known answers (a stack built from the top floats twice; a plate in a
  deep well is hidden; a second tower begun from its top floats once when a
  piece begins on the table, twice by the model's first parts alone) and
  scores nothing if one is wrong; `--explain` prints, for ours, each
  floating, hidden and put-in-under thing with what the planner had it need
  and what the measure's graph holds it to, and a `CLASS` line saying whether
  a floating one floated on its own (a root) or went on one, and why the
  planner thought it held; each hidden thing found says whether earlier steps
  hid it or only its own step's parts, and each floating one how many steps
  it waited to be held. Since 2026-10-17 a stud from the side holds in the
  probe's graph (`Joints.studs_in` on the check's lattice), each piece of the
  finished model rests at each step on a table at its own lowest point, and
  the build check is asked with the ground at the lowest point of the model
  as it stands (`Assistant._ground_at`, `ExactCheck.ground`); the readings
  before are rows of their own, and the self-test holds a plate on a side
  stud and a car body before its wheels; the maths is pinned
  by `tests/test_steps_score.py` (scipy's own tau-b example, every pair
  against the definition).
- `the same plans from two checkouts` (`src/dev/plan_dump.gd`,
  `tools/plan_diff.py`, 2026-10-17, planspeed): a change meant only to make
  planning faster must not move a step, and the steps score's measures can
  stay put while steps move. `plan_dump.gd -- --dump --out=F --list=FILES`
  (a `res://` path a line; under an `XDG_DATA_HOME` of its own) writes four
  plans a file: as opened, the author's as the booklet draws them, and ours
  with the parts shuffled with and without their sub-models as the steps
  score plans them, each step's every field and the step player's view of
  each page (`BuildSteps.view`). Copy the script into an older checkout to
  dump that one; `tools/plan_diff.py A B` prints each file that differs and
  where, and the steps and callouts compared. `--time` times
  `Instructions.plan` alone on each file as opened. Over the 100 proof and
  100 tune files, 607928d against the planspeed change: 0 of 200 differ,
  87,856 steps (`bench/results/planspeed-2026-10-17/`). A plan moves with
  its parts too: a dump's first line is the md5 of the catalogue it read and
  each file's row has `geometry`, a digest of its parts' mesh files (of the
  text of a part the file carries); `plan_diff.py` says when the two read
  different catalogues and which differing files' parts differ (samebooklet,
  2026-10-17: for 13 minutes that day the shared catalogue gave 421 wheels
  and tyres other covers, and two dumps of one checkout either side of it
  differed in 7 files). In one process, shuffled or in reverse, or each in
  a process of its own, m73 plans each of the 200 the same
  (`bench/results/samebooklet-2026-10-17/`).
- `cad task frames` and `cad task frames in a browser`
  (`src/dev/cadtask_frames.gd`, `tools/web/cad_frames.mjs`; run by
  `tools/bench/cadtask.py frames`, written up in `docs/CADTASK.md`): the frames
  a builder feels at 100, 1,000 and 5,000 parts (the first real set's file in
  hash order within 10% of each: 4883-1, 75969-1, 42082-1). Desktop, windowed
  under xvfb-run with vsync off: the file opened as File, Open does, then a
  right-drag orbit, a 2 x 4 swept over the model in hand, 100 parts selected,
  Delete and Ctrl-Z, Ctrl-A, and B with Right five times; each frame timed
  between one frame and the next. Browser, on SwiftShader: the same by the
  page's own events (Ctrl-A for the selection), every engine frame timed by a
  wrapped requestAnimationFrame with its WebGL time apart. Budgets 16.7 ms and
  33 ms. Judges nothing: the numbers are this box's under load, and a suite
  check would compare ratios, never these. The browser rows also carry the
  app's scripts apart from the engine (`scripts_max_ms`: the worst frame the
  page's `window.brickworksState.busy` and `.slow` list, frames whose own
  work, process to drawing, was over 8 and 50 ms; Main._watch_own_frames;
  each of them in `scripts_each`), and each drawn frame's own work less its
  WebGL (`drawn_own_median_ms`, `drawn_own_p95_ms`, `drawn_own_each`): with a
  part swept in hand a drawn frame is a move, so this is what a move costs
  the app. The process-to-drawing window misses the pointer's own handling
  (input is flushed before the frame's process) and catches WebGL work done
  in it, so for a move the drawn frame less its WebGL is the measure.
  `--arrive=SECONDS` waits, up to that long, for the parts a model fetches as
  it opens (`brickworksState.awaited`) before the acts, so they are measured
  on the whole model and not on one changing at every arrival.
  `--gate` (2026-10-17) judges, and exits 1 on a miss: the app's own work,
  the frame less its WebGL, in each press of the timeline's Next's worst
  frame and an orbit's drawn frames at their 95th percentile under 200 ms,
  and select all's worst frame under 400 (a good build's read 114 to 190 ms
  here; `--step-ms`, `--orbit-ms`, `--select-ms`);
  `--bypass=` for a protected preview. It is the release's `frames` preview
  check on 75969-1 (`tools/release/preview_checks.sh`, alone): no check held
  a frame's cost, and the grab's drag handles, found twice a second in every
  browser, took a step there from 75 ms to 6.7 s while `steps_flow` passed.
  On a build with them it fails on every press of Next, and passes with
  grab's `420422d` (docs/CADTASK.md, section 6).
- `big models stay fast` (`src/dev/bigmodel_probe.gd`, in `tools/check.sh`):
  headless, so what is timed is the app's own work. Bare, it makes two models
  of 1,000 and 5,000 parts (towers of four bricks in eight colours, one size
  of the four a Technic brick with holes, fifty to a sub-model, author's steps
  of ten), opens each as File, Open does, and makes a part in hand swept
  across the model a step a frame (a 2 x 4 brick, a Technic pin, a copy of
  eight parts by Copy and Paste, a figure, a sticker; 40 moves each), a
  right-drag orbit, Ctrl-A, D, Ctrl-Z, Ctrl-Shift-Z, Delete and Ctrl-Z, B and
  Next, each by its key or click; the select, the move, its undo and redo and
  the Delete twice, the quicker kept. It holds ratios, never times: an orbit
  frame, a move with each of the five in hand (its frame, and the aiming
  alone, `Main._refresh_preview` at each place the pointer was, the median,
  floored at 1 ms) and a step of the timeline (and ten steps alone) no more
  than 3x from 1,000 to 5,000 parts, select all, the move, undo, redo, Delete
  and its undo no more than 9x (linear is 5, quadratic 25), the model asked
  what is under the pointer at most 3 times in a 30-frame turn (the press),
  every part's lattice cover its part's own after the moves, undo and redo,
  and what the web build tells the page of the sub-assemblies kept while
  nothing changes (`Main._page_assemblies`). Every time is the main thread's
  own (`_clock`: the clock less its run delay, `/proc/thread-self/schedstat`'s
  second number), so the box's other work holding it back is left out; and
  a ratio over its bar the first time is said (`over`, not FAIL) and timed
  again (`_again`): both models made, or both real sets opened, once more,
  one after the other, judged on that pair (`..., timed again`). A load
  spike on the big model's sweep alone read as aiming a figure growing 3.4x
  on rel-m271's train (1.19 ms -> 4.11 ms; m270 0.7x, m268 1.1x), and a CPU
  sharing its core and memory with other work slows even the thread's own
  time. Proved 2026-11-07 (`bench/results/aimflake-2026-11-07/` of the main
  checkout): 32 busy processes from the big model's open to its end failed
  pre261 3 of 3 (aiming a figure 3.4x, 0.76 -> 3.42 ms; the move 13.3x), and
  this 5 of 5 (64 of them 2 of 2, 24 streaming memory 5 of 5); a loop over
  every part's box planted in `Main._refresh_preview` failed it 10 of 10,
  quiet and under load all the run (aiming a figure 3.3x-5.7x timed again).
  And that what the aiming asks,
  the parts near the line kept by where they are (`BrickGrid`), finds what
  asking every one did: the builder's connectors are `JointSnap.sites_in`'s
  in its order, the end a pin is aimed at with and without the grid the
  same at every move, every part a sticker's line meets in `Stickers._along`
  in the world's order, and the part it goes on the one every part's faces
  asked in order strike first (windowed only: headless there are no
  triangles). Main at aad2371 fails two: aiming a pin 3.8x and a sticker
  5.3x (every connector and every part asked at every move). Main at 63cab62 fails six: the move
  13.1x, its redo 11.8x and Delete's undo 14.2x (sub-model copies matched
  again at every edit), ten steps 11.8x, 29 asks a turn, and the page's
  answer worked out at every asking. Then, where the checkout has
  `vendor/omr`, two real sets' files opened as File, Open does, each once
  and first, so the parts the file carries are built (kept nowhere:
  `CustomParts.keeps` off): 42082-1 opened whole (4,139 parts), and opening
  it takes no more than LINEAR's share of its 4.5 times 75969-1's parts
  (at most 8.0x; 4.7x here, main 5.3x). Without `vendor/omr` it says so and
  judges nothing there. Then it quits as a window closes after a big model:
  at once, the model up and its weigh on a worker (`quitting with the model's
  weigh on a worker`), so a crash on the way out fails it. Until 2026-10-16
  the engine dumped core there (see `quitting cleanly`), and this cleared
  the model and opened the real sets in a process of its own to step round
  it. Pass:
  exit 0 and `bigmodel: every act grows no faster than the model`. With
  `-- --open [--times=N] [--dump=DIR] [--profile] PATH...` it only opens
  each file N times (3): the open to its second frame and until it settles,
  its phases (`ModelStore.open_phases`: parse, carried, flatten, known,
  source, clear, lift, covers, draw, covered, place, meta), with `--profile`
  the bar's opened handlers one by one and their pieces alone, and with
  `--dump` the world of the first open written part by part (number,
  colour, transform, sub-model path, step, lattice cover; the store's and
  the history's state), so two builds' opens are compared with `cmp`. With
  `-- --profile PATH...` it opens real sets' files instead, judges nothing,
  and prints where each act's time went: every handler of the builder's,
  world's, timeline's and store's signals timed one by one, every node's
  `_process` in the orbit, and the pieces of an edit and an undo
  (`assemblies.copies_follow`, the lattice's let go, collide and put in, the
  world's flush) timed alone. With `-- --sweep [--profile] [--shots=DIR]
  [PATH...]` it opens each model and only sweeps, judged as above when it
  made the models: with `--profile` the aiming's pieces at each move
  (lattice raycast, `_onto_a_joint`, `_onto_side_studs`, `_settle`,
  `room_for`, `Stickers.face_at`), a 32 x 20 grid of places over the model
  each aimed at alone with the worst five in pieces (one line across misses
  where aiming is dear), and what a change to the model costs the kept
  connectors; windowed, `--shots` keeps a picture of each sweep halfway.
  Each sweep's ghosts (place to 0.01 LDU, turn, whether it could go down)
  are written with `--bigmodel-out`, so two builds' sweeps are compared
  move for move. Not `--out=`: Main reads that as "export the model and
  quit" (cadtask_frames hit the same). Results for 2026-10-16 are in
  `bench/results/bigmodels-2026-10-16/` and `bench/results/sweep-2026-10-16/`
  of the main checkout and `docs/CADTASK.md`.
- `the author's steps` (`src/assembly/author_steps.gd`, `AuthorSteps`): the
  steps a model's designer gave it in Studio, LDCad, LeoCAD or Bricksmith,
  kept and changed here. A file's `0 STEP` (and `0 ROTSTEP`) lines were read
  into `LdrModel.Placement.step` and dropped, and saving wrote the worked-out
  order over them, so a model opened and saved lost its booklet. Now each part
  keeps its step within its own sub-model (`BrickWorld.Brick.step`, -1 for
  none) and each sub-model copy the step it goes on in within the one that
  places it (`BrickWorld.unit_steps`, from `LdrModel.unit_steps`; a reference
  was always written first, so a window put on in step 9 came back in step 1).
  Sub-models one step places are built whole, one after another, in the order
  the file lists them (`AuthorSteps.key_of` with `first_under`): sorted by the
  step alone, 10230's five buildings went up a course of each in turn.
  `ModelStore.to_text` writes them, the autosave too, and the
  `0 !BRICKWORKS AUTHORED_STEPS` line under the model's header. A file
  Brickworks wrote with its own worked-out steps (`0 Author: Brickworks` and no
  such line: every shipped model, every save before this) is not the author's
  (`LdrModel.steps_are_authored`). Up to stepkeep2 (2026-11-22) it was worked
  out again at every open, and the castle saved and opened again had 2,363 of
  its 2,496 parts in another step (fpjudge). Now its `0 STEP` lines are its
  steps on opening it, read as an author's are and still no one's
  (`LdrModel.steps_are_saved`, `steps_are_kept`; `BrickWorld.steps_own`): the
  timeline opens in them, a share's pages show them (`SharedPages.pages_for`),
  and a save writes them with no `AUTHORED_STEPS` line, so nothing is added to
  the file. Worked out only for a file with no `0 STEP` line (an older build's
  autosave) or when asked: **Plan steps** in the timeline's row and
  edit_steps `plan` take every step off (`AuthorSteps.cleared`, one undo; not
  on someone else's file). A step with a look of its own (name, notes, page,
  zoom: `BookletLooks.own_count`) keeps it: the plan's numbers are given to
  the model (`AuthorSteps.adopt_plan`, `steps_own` as it was, so a named
  model stays the person's) and each look goes to
  the step most of its parts went to (`BookletLooks.carried`); where two come
  to share a step the press asks first, with the count (`Shell._ask_plan`),
  and edit_steps says it after (sk2fix; sk2review F5). Every step edit and
  step look waits while parts are in hand (`Shell._steps_wait`; sk2review
  F2). After an edit of such a model
  (`ModelStore.looks_follow_edit` -> `_steps_follow_saved`,
  `AuthorSteps.follow_saved`, in the edit's undo): a part put down goes in
  the step of what it rests on (its boxes one cell lower in the builder's
  lattice; a copy built on the side by the step that puts it on), the latest
  of several, or a new last step of its section, or past a full step of
  parts put down since the open (`AuthorSteps._step_on`, the plan's
  `_per_step`; sk2review F4); a part moved, by any means (a drag's put-down
  is marked `"moved"` by `Builder._put_carried`; sk2review F1), keeps its
  step unless all it rests on comes later; several followed from the bottom
  up by what holds what (`AuthorSteps._bottom_up`; F3); a part taken off
  leaves its step, an emptied step gone. **Check:** `PROBE_SIZE=1280x720
  tools/probe.sh designfric3_probe` (in a window, for the step view: a
  framed window, a Technic brick and its pin, a seated figure dragged out of
  and in the step view keep their steps; a pane and a pin dragged into a
  holder of a later step go no earlier; a bridging brick keeps a person's
  step; Undo and Redo; "parked" lines, never counted, for a figure dragged
  into a later seat (as pre261, dfrev3 L3), the carry-up and a design's
  step-follow (dfrev F3, parked by designfric4)). `tools/probe.sh
  sk2review_probe` (headless; `SK2R_ONLY=drag,pair,stack,hand,looks`, the
  review's repros: each FAIL is a finding back; drag, pair and redo move
  the yard's bricks, `YARD`, and say how many were tried, since the
  station's search found none, keepfix). A person's step edit makes them theirs
  (`AuthorSteps.ensure`, undo `stepsown`): saved with `AUTHORED_STEPS`, as a
  worked-out model's first step edit always has; so does a model put in with
  its author's steps (`Builder._bring_steps`; ic3 clash, menu), and a
  session's clear keeps the flag for its undo (`Main._clear_undone`;
  copyfaults clear_lit). **Check:** `tools/probe.sh
  stepkeep_probe` (headless; `SK_ONLY=castle`, `station`, `robot`, `10179`,
  `edits`, `callouts`, `nosteps`, `time` or `shipped`: every model in
  models/ and tools/web/gallery_seeds/ that opens in its saved steps puts no
  part in the air but those only a flattening could hold, `SHIPPED_ALOFT`,
  and saves unedited byte for byte). `tools/probe.sh restep_probe`
  (headless, ~10 min; `RESTEP_OUT=DIR`, `RESTEP_FILES=res://a.ldr,...`)
  moves a shipped model's part lines among its own section's STEP lines,
  and a sub-model's placing line, until no move holds more: every other
  line kept, the same FILE sections; what is left is held in its own file
  only by parts in the air with it, and they by another sub-model's (the
  sports car's 23). A part hidden behind what its section built before it
  goes earlier, to the latest step where it is in sight and held (`_unhide`,
  by halves; the castle's two floor plates, so it is Tested, keepfix); one held
  by what went down after the walls round it goes earlier with what it rests
  on, at most 16 lines (`_unhide_with_holders`: the planner's needs and, by
  the boxes, what is right under its foot, so a head goes with its torso and
  never floats into step 1, which the steps test excuses; the corner shop's
  shopkeeper and two stacked 1×1 plates: its 37 hidden to 0, and the owl's 3,
  reds14). The shop's two crowded steps then split by hand, floor, figure, the
  rest, and the shop's interior by level: 132 steps, at most 12 parts a step,
  Tested (`step_support_probe -- --only=corner_shop --tested`). `RESTEP_STANDS=1`
  first lets a section that hangs past where its joint lets go wait for the
  step that ties it (`_stand_up`: its parts put on from the first step it
  gives to the last go to the step after, with its tie), then asks the
  share's Tested: the barn owl's two side sections hung from a 2×2 by one
  1×1's stud at its steps 43 to 52 until plates at 52 and 53 tied them; 30
  lines moved, 129 steps, Tested (reds15). An author's steps (`AUTHORED_STEPS`) open as the
  author's, not as `steps_own`. `Instructions.plan(...,
  authored=true)` groups by those steps (`_authored_plan`; on Timeline and a
  share, `plan_paced`, what holds what is read a slice at a time, as for a
  worked-out plan: in one go the Wizard's Tower's own steps held a frame for
  1.7 s, orthsteps212): a sub-model's own
  steps before the step that puts it on, a small one still a callout ("2x",
  found by unit as the worked-out plan finds one) whose put-on step also takes
  the parts of the author's step it is in; regions and the parts-a-step limit
  are ignored; parts with no step (added since, by hand or by a design) come
  after, worked out. The timeline's fourth order, **Author's steps**, is the
  default for such a model, and the booklet follows it. Edit, Build steps (and
  the timeline's row under its buttons): **Move to previous/next step**
  (`Shift-[`, `Shift-]`: the selection; from the last step makes a new one),
  **New step** (`Shift-N`: the selection, after the step the timeline is on,
  everything later one on — how a step is split or put in; with nothing
  selected it is off and says "Select the parts for the new step first", never
  ending the step and jumping to the end, uxaudit6 #3; the key says it too,
  where it said nothing: `Shell.handle_key`, uxaudit14 #6), **Step
  earlier/later** (reorder), **Merge with next**, **Delete step**
  (its parts join the step before; none is taken off). The same words on
  Edit steps' buttons, the step's right-click menu and the left panel's Steps
  list: a row there right-clicked (or held under a finger) opens the
  timeline's own menu on that step (Commands.CONTEXT "step", Move to step…
  among them), double-clicked or F2 names the step in place
  (StepsBar.name_step, one undo), its picture on the theme's tile, not the
  booklet's paper (src/ui/studio/steps_list.gd, step_pictures.gd;
  src/dev/uxfixm_steps_probe.gd). **Next step** (`E`,
  Edit, Build steps and the Build menu, 2026-10-16): the parts put down since
  the last step make a step after it, and the next part starts another, as
  Studio's step button does (`AuthorSteps.close_step`): a builder following a
  booklet, or writing one, ends each step as they build it, where before
  every step was its parts shift-clicked and Shift-N after. In a model with
  no steps the parts so far are step 1; with nothing put down since, it says
  so and makes no empty step ("step 2 is done: the next part starts step
  3"). `controls_probe` presses E and undoes it, `steps_to_probe` reads the
  number Next step says, and `uxfixm_steps_probe` the "is done" line;
  `partsdock_probe --place` makes two steps by E from parts put down by
  their tiles, Ctrl+Z and Ctrl+Shift+Z the second, E with nothing since
  making none, and B opening the timeline on the two (handbuild_probe's
  until 12-11, re-homed in reds20). Each edit is one undo
  (`restep`/`unitstep` in `Builder._apply`, `AuthorSteps.squash`: an undo
  group is applied in the order kept, so a part renumbered after a move came
  back to its middle step). The first edit of a model with no steps copies the
  worked-out order in, in the same undo (`AuthorSteps.ensure`). An edit reads
  only what it changes: every sub-model's steps in one pass
  (`AuthorSteps.items_in`; the steps' looks only when a step has one), and the
  timeline's plan after it from what the last plan read of the model's shape
  (`Instructions._shaped`: what rests on and is joined to what, and the
  sub-assemblies, kept while no part moves, is recoloured or changes sub-model),
  and the timeline's new order drawn by re-ranking its batches in place
  (`BrickWorld._reranked`; a batch is written again only where its own parts
  changed order). A one-part edit on the Wizard's Tower held the window
  2.2-4.7 s and now 0.14-0.2 s at load 24, the saved file the same to the
  byte (race244); `step_edit_cost_probe` holds it under 300 ms of its own
  work, and checks the timeline draws what writing every batch draws. A part put
  down, pasted or a figure placed while the timeline shows a step goes in it
  (`Builder.place_step`); moved, a part keeps its step; replaced or mirrored,
  the new part has the old one's. A design's own build keeps the worked-out
  order. Inside a sub-assembly (Enter) the edits are of its steps; Earlier,
  Later, Merge and Delete change every copy of it. `[`/`]` alone still change
  the colour in hand; the shell takes them only with Shift and a selection,
  `{`/`}` too, which is what a browser calls them. The menus cannot write `[`
  as a key and have no look-alike for it in their font, so those two lines
  say "Shift+[" in their words (`Shell.UNDRAWN`). While the timeline is up,
  the pointer passes through the parts it has not put on yet
  (`BrickLattice.ahead`, set on every reveal): a click on the step showing
  took the invisible part above it, and Shift-] moved that one. `steps3_probe`
  clicks gatehouse.mpd's yellow brick under the white one to come and moves
  it by Shift-] (handbuild_probe's until 12-11, re-homed in reds20).
- `any step in one go` (steps3, APP_UX3 gap 2): the selection into any step
  at once, as Studio's step list and Move To do, where Shift-[ and ] took 14
  presses from step 3 to 17. Under the timeline's slider a row of the steps
  themselves (`StepsBar.StepRow`, one cell a step, its number where there is
  room, a callout's steps shorter): the step showing lit, the steps the
  selection is in marked in the selection's yellow. Dragged from that mark
  onto any other cell, the selection goes there in one drag
  (`Shell.change_steps("to", …)`, `AuthorSteps.move_to`: one undo, a step it
  empties taken out, the looks following as for any step edit); a click on a
  cell shows that step, and a drag that starts off the mark scrubs. Shown in
  the author's steps, or the build order of a model with none yet; in a
  shared model's viewer and on a follower's bar only to jump along, with no
  drag (`editable`, `_follow_shown`). One cell a step number: a callout's
  steps share their step's cell, drawn whole; a click on it starts the step,
  and once the build is in it its callout's steps show as short bars along
  its foot, each a click and a drop of its own (`_lay_cells`,
  `_entered_cell`, `follower`: 346-2 drew 16 cells for its 11 steps, then
  step 11 as six slivers). **Move to step…** (`Alt-T`; Build,
  Build steps, the menu on a part, and the timeline's edit row) asks for the
  number, starting at the step the first selected part is in, chosen, so
  `17` and Return move them. A step of one sub-model takes none of another's
  parts (`AuthorSteps.outside`: refused, nothing changed). Over MCP
  `edit_steps {"op": "to", "bricks": [...], "step": 17}` does it in one call.
  The step showing has keys of its own (the app's preset, so every preset
  has them): Step earlier `Alt-[`, later `Alt-]`, Merge with the next
  `Alt-E`, Delete the step `Alt-Delete`. A preset's own step mode
  (`Keymap.TIMELINE_PRESET_KEYS`, read only while the timeline is up):
  LDCad's Page Up and Page Down the step after and before, with Ctrl its
  end and start; Studio's Ctrl-D and Ctrl-A the selection a step later and
  earlier, as its step editor has them. Off the timeline those keys are what
  they were (Page Up raises, Ctrl-A selects all), and the keys sheet's
  timeline section names them under the preset. `steps3_probe` (1280 x 720,
  and 1400 x 900 for the pictures in `shots/steps3/`) opens a 20-step model
  from its file and moves step 3's second part to step 17 by the drag, by
  Alt-T and `17`, from the menu on the part, and by `edit_steps`, each read
  back off `Instructions.plan(..., true)`; each key against its menu row on
  step 10; and both presets' keys on and off the timeline.
  Sub-models (stepsto, 2026-11-03): a part of a sub-model stands for its
  whole copy only when the selection holds all of that copy, as a click at
  the model's level selects it (`AuthorSteps._selected`); named alone, as a
  session names `#24`, it is itself, in its own sub-model's steps, so
  `next`, `prev`, `new` and `to` move it there and nothing else. A
  sub-model moved whole is put on in the step it is moved to and built in
  its own steps before it, as LDraw, LPub and Studio read the file. Every
  step edit says where its parts are now and the timeline shows that step,
  both read back off the plan after it (`Shell.numbers_of`), as is Next
  step (E): worked out from the edit, the lighthouse's rocks were said to
  be "in step 1" when the booklet had them in 1 to 52. An edit that leaves
  every number as it was, a part alone in its step made a step of its own,
  says the steps are as they were and leaves nothing to undo
  (`AuthorSteps.squash` given the world; suitesteps, 2026-11-04): it said
  it had made a new step, and its undo did nothing. A step of another
  sub-model is refused naming whose steps it is and where the parts given
  are built (`Shell._not_in_step`), and `edit_steps`'s list names a
  sub-model built where it stands as it names a callout ("in the island,
  1 of 6"). `steps_to_probe` (headless) opens an island of 80 in six steps,
  a tower of 63 in seven and a keeper in a callout from its file, and moves
  parts of each and of the model's own to step 1, a middle step and the
  last over MCP and by the panel's drop, each read back off the plan and the
  list and undone.
  Worked-out steps kept (stepsnum, 2026-11-03): a model of sub-models
  nobody gave steps is shown its worked-out order as the steps it can keep
  (`Instructions._kept`): the numbers the first step edit gives it
  (`AuthorSteps.numbers_from_plan`, `adopted`) read as the model's own are,
  so that edit changes only what it moves. The order worked out
  (`Instructions.worked_out`) can build a sub-model where it stands round a
  step of another, or put two sub-models' parts in one step, and a model's
  steps hold neither: the lighthouse's keeper went on between the island's
  last two steps, and given the step of its last part the island was built
  after the keeper once the edit made the steps the lighthouse's own, every
  step of it one on from where it was read. A copy built where it stands
  now goes on in the step its first part does, one built on the side in
  the step that puts it on, each section numbered 0, 1, 2… and every copy
  stepped as its first; a save writes the same numbers. The booklet's
  section marks and the steps that had to go in out of order are carried
  over (`_carry`); a model of no sub-models is shown its order as worked
  out. And so is one whose steps that can be kept build worse than the
  order worked out, by the steps test's rules (`_builds_as_well`, on what
  the mend read, `HeldSteps.faults_of`; suitesteps, 2026-11-04): a
  sub-model in a model's steps is built whole, and the castle's north-east
  tower, built whole where its first plate went in, put a column of its
  bricks down before the front curtain wall's bricks under it, 31 parts in
  the air; the fox and the robot of `held_steps_probe` put two each. Such a
  model's first edit still gives it the numbers that can be kept.
  `steps_kept_probe` (headless; `STEPS_KEPT_ONLY=7140` for one) lists
  the lighthouse (`tests/fixtures/steps/lighthouse.ldr`, as the session had
  it) and 7140-1 with its steps taken out over MCP, sets a step's look by
  `edit_booklet` and the Booklet row, moves one part by `edit_steps` next,
  Shift-] and `to`, recolours one by `edit_model`, each undone to the
  worked-out steps, and saves after one edit and opens it again: every part
  not moved in the step and callout step it was listed in, by the plan and
  by the list.
  The section marks (the booklet's banners, a sub-model's or a stage's
  start) are kept once the steps are the model's own (sectionmarks): the
  first edit marks each on the step it starts on, a step look "section"
  (`BookletLooks.mark_sections`, from `AuthorSteps.adopt_plan`), the
  author's plan reads them back (`Instructions._sections_kept`,
  `BookletLooks.sections_by`: in force to the next mark, in every copy of a
  sub-model), a step edit keeps each start with the step that begins it
  (`_starts_follow`), and the file says `0 !BRICKWORKS SECTION island` in
  that step. The same probe checks every mark (step and name) through each
  edit, each undo (no mark left) and the save opened again, a line in the
  file for each mark, and none marked, in the plan or the file, on 7140-1
  as its author stepped it or on a wall of no sub-models after an edit.
  Where sub-models built whole build worse (the castle, the fox and the
  robot of `held_steps_probe`), the steps kept are the order worked out
  itself (stepskeep, 2026-11-04): every copy not built on the side is built
  in the steps of the one that places it (`AuthorSteps.IN_PARENT` as its
  unit step; `AuthorSteps.home` is the section its parts are numbered in),
  chosen once for the plan and the first edit (`Instructions.kept_numbers`,
  `_kept_of`; `AuthorSteps.adopted` with in_place). Shown the order worked
  out, the castle's first edit gave it sub-models built whole, every step
  from 45 numbered anew and 31 bricks in the air. Such a copy's parts are
  written in its parent's steps after `0 !BRICKWORKS IN <path>`
  (`LdrModel.IN_META`, read back by `_built_within`), so another LDraw
  reader builds the order shown; a file written back over (SourceFile)
  writes whole instead, and the paced save reads the plan so
  (`AuthorSteps.in_place_plan`). `steps_kept_probe`'s castle
  (`STEPS_KEPT_ONLY=castle`) lists it, moves one part on by `edit_steps`
  and Shift-], each undone, with every other part in its listed step; then
  the steps test passes the model's own steps after the edit
  (`SharedPages.attach_tested`), another reader (the file without the
  app's lines) builds every part in the same step, and the save opened
  again has every part in its step and every sub-model part for part.
  A part the app holds but does not show (heldsteps, 2026-11-11: one the
  catalogue lacks, `ModelStore._absent`, one on its way, `awaited`, or one
  of someone else's file, `SourceFile.not_shown`) is in its step like any
  other (`BrickWorld.held_parts`, `AuthorSteps.items_in` as an "unseen"
  item): every step edit numbers it with the rest (`_tidy`, undone by
  `Builder` "heldstep", which an awaited part that lands carries over by
  `Placement.landed`) and its step keeps its looks (`BookletLooks.item_name`
  "h<id>"). A step holding only such parts is not one an edit counts:
  merge, move a step on or back and delete join the steps you see
  (`AuthorSteps.steps_in`, `neighbour`), and the held part's step stays its
  own. pkreview3's missing part, after a step merge, move or delete, was
  saved in another part's step and its ZOOM was gone. Someone else's file
  writes each held line in its step (`SourceFile.held_steps`; the patch
  says "a part the app cannot show is in another step now" and live's
  write re-steps by it). `heldsteps_probe` (headless) opens a five-step
  model, own and someone else's, with its 3062b taken out of the library
  and with it on its way from a local server, merges, moves and deletes
  steps, takes a part off, saves and opens it again: the held part on its
  own step, its STEP_NAME and ZOOM byte for byte, and every other step as
  the same edit gives the model without it; with the part back the model
  is as it was, and an edit made while it came is undone on it. hsfix
  (2026-11-11, hscheck's findings): every reader of a step's items names a
  held one alike (`AuthorSteps.name_of`, "h<id>"), so a sub-model dragged
  in the tree into a copy holding one is renumbered with it, not stopped on
  a script error (`rehomed`); a part moved on from the last step you see
  opens a new step right after it, so a step of only held parts after it
  keeps its place and a part alone in the last step stays put ("the steps
  are as they were", `move`); a part moved, moved to a step or made a new
  step in one copy of a sub-model placed twice is moved in every copy, part
  for part (`AuthorSteps._moved`), as Merge, Delete, Earlier and Later
  already were, so the copies, their held parts and the looks stay alike and
  the save keeps an edit made in the second copy; and someone else's file
  written whole writes each held part (missing or on its way) in its own
  step and sub-model (`SourceFile.in_own_steps`), not at the end of the
  model's last step, a wholly unshown sub-model still carried as the file
  has it. `heldsteps_probe` section 6 drives each, own and someone else's.
  Section 7 turns the autosave on, as a person's app has it (a probe's is
  off): after a step edit past the held part's step, the autosave holds it
  alone in its step with its looks, and its bytes open and save so. Every
  save it makes is checked as written (heldsave, 12-26): from docbind
  (629e94284, 12-06) a session's save_model over a file the model on the
  baseplate does not know is refused, and the probe had read the last
  case's file in its place for 20 days, red on a part "lost" that every
  writer kept.
- `a follower's bar` (follower, APP_UX12 unit 3): a person following someone
  else's steps (a set's Build it, a set or a gallery model opened as a
  credited copy, `ModelStore.credit`; a shared model's viewer, `editable`
  false) gets a follower's bar at 1280 and 820: Back, "Step 5 of 11", Next,
  the step's parts as pictures (`_lay_strip`, the phone's strip), **Edit
  steps** (**More** in the viewer) and Done, under the row of steps, one
  cell a step, that a click jumps along (`_lay_follow`, `_lay_rows`,
  `_move_shared`: Back, Next and Done are the author's own buttons moved, so
  keys and checks press the one on screen). Edit steps shows the author's
  whole bar (slider, Start, Play, End, the order, Find, the step edits and
  the Booklet row) and is kept, for followed models and for one's own apart,
  until pressed again (`_editing_kept`); a model of one's own opens on the
  whole bar. A follower's bar keeps a stepped order (`_bar_for`). Every step
  edit and key works as before, and Undo across the switch takes an edit
  back. A phone keeps its five (`_compact`), Next the only blue one (Parts
  on is a held grey). The step's parts are said once: where their pictures
  show, the words ("8 × Brick 1 x 2, ...") are the pictures' tip and
  accessible name, and the line under the row says only what pictures
  cannot (the step's name, "Car, 3 of 6", "then put it on", "(hold this one
  in place)"), hidden when that is nothing (`_pieces_said`,
  `_pieces_aside`, `_say_pieces`). Each cell of the row is drawn whole, a
  callout's step as one cell like the rest; only the cell the build is in
  shows its callout's steps, a short bar each along its foot, each its own
  click (`_entered_cell`; 346-2's step 11 drew as six slivers, shorter than
  10, "11" across their seams). `bar_state()` says which bar is up, the
  line as it reads (`line`) and the pictures' name (`pictures_named`);
  `row_state()` gives `cells` (one a number), `steps` and `drawn` (the parts
  each cell was last drawn in). appwalk2 P4
  met 19 step controls at 1280 under a follower; at 820 the booklet rows took
  a third of the screen. Also: Full after Simple frames a model opened in
  Simple whole, where Simple put back the view Full had of the model before
  (`Main._frame_after_simple`; rough edge 13: 346-2's step 5 one wall at 390).
  A set's version in Simple (someone else's model with its author's steps,
  `Main._follows_steps`) keeps this bar up there: the phone's five or the
  follower's line, moved into `SimpleLayer.steps_slot` under Simple's row of
  Fit, Save and Share (sharetap: its coming moves no control), at
  step 1 or the step it was left at (stepstart; at the whole model it said
  "Step 11 of 11" and Next did nothing), Simple's model room starting under it; a part put down
  goes in the step it shows (`Main._steps_in_simple`, `_place_step`); Full
  takes the bar back up (`_steps_out_of_simple`); another model or a new one
  puts it away (walk4, appwalk3 F7: a set fan saw no steps in Simple). Any
  model in place of another (opened, a recent, a link, a start-up copy, New,
  a design: `BrickWorld.cleared`) puts the old one's bar away in Full and in
  Simple (`Main._steps_gone`), so no part goes into its step numbers; Simple
  puts the new one's up once its credit is known (as its file is read,
  `ModelBar.opened`, a start-up copy's `_credit_copy`); a part put while its
  steps are worked out has them worked out again (`_steps_put_off`) (walk5,
  w4rev F3, F4, F6: `tools/probe.sh walk5_probe -- --headless-ok
  --case=over,early,startcopy`).
  Probe: `PROBE_SIZE=1280x800 tools/probe.sh follower_probe`, and 820x1180,
  390x844 (a stand-in library on --serve-port, 13321 unless named).
- `steps open at step 1, and where they were left` (stepstart, APP_UX13 #1):
  a model's steps open at step 1 (`StepsBar.start`), a set's own version in
  Simple too (`Main._steps_in_simple`, no `to_end`); opened again by the
  person, at the step it was left at, kept in the app's settings
  (`ShellPrefs` "steps_at", `StepsBar._kept_key` -> place, the latest 60;
  a middle step only: the first is where it opens anyway, a build left at
  its end is done, and a shared model to look at keeps nothing), never in
  the model's file: opening, stepping and closing change no byte of it nor
  of Save's and make no undo. At the last step Next and End are off
  (`_show_ends`), Back and Start at the empty plate; Done is the one lit blue
  at a desk or a tablet, and a phone's Next is grey there, its step's number
  saying "Done · step 11 of 11". New step (`steps_new`) stands on the
  author's row beside Back and Next (a phone's More): the selection in a step
  of its own after the one showing ("new"), one undo; nothing selected, the
  steps as the timeline shows them made the model's own and the next part put
  down starts a step after the last ("end": `Shell._close_step` with
  `as_shown`, `StepsBar._open_end`, `place_where`), and Next step's E does
  the same while the timeline is up (`StepsBar.end_step`; before, on a
  model with no steps of its own E made every worked-out step one). There are no sub-model
  ends to offer: the timeline runs the whole model, callouts included.
  Probe: `PROBE_SIZE=1280x800 tools/probe.sh stepstart_probe`, and
  `stepstart_phone_probe` at 390x844 (six sets on a stand-in library,
  --serve-port 14191 unless named).
- `find a step by what it places` (stepsearch, APP_UX9 #13): the timeline's
  find (`StepsBar._find`, beside its buttons, as wide as the row leaves it
  between 120 and 240 units, `FindSlot`; on a phone or a tablet Find…
  opens it in a sheet `TouchSizing` keeps above the keyboard). A part's
  number, name or colour typed lists, at every key, every step that places
  one, each a button with how many ("12 · Wing 2/3 ×4"), and marks them
  along the top of the row of steps; a click, Enter or Shift+Enter goes there
  as Next does (`stepped`: on a shared link, its new parts outlined); Escape
  clears, and Done takes the find with it. The words are read as Select by
  and the parts list's find read them (`SelectBy.wanted`: a number, 3023
  for 3023b; a name in the catalogue's or a builder's words; a colour the
  model has; both), over each step's parts by part and colour
  (`StepsBar.step_lots`, made once a timeline, `find_in`). A part in a
  sub-model is found in the sub-model's own step that puts it on, every
  copy counted, never in the step that puts the finished sub-model on.
  Nothing found says so, and where the part is in the model in another
  colour, which (`none_words`). Over MCP `edit_steps {"find": "red 3001"}`
  lists the same steps, numbered as its list is, with how many and their
  part numbers; refused with another op; it changes nothing.
  `stepsearch_probe` (1280 x 720; `stepsearch_phone_probe` at 390 x 844) types
  the car's finds key by key against the bricks themselves and the row, and
  times each key's list on screen (ProbeTime, bar 100 ms); clicks, Enter,
  Shift+Enter and Escape; the same over MCP and the model's saved text
  unchanged; 7140-1's engines found in their own steps; Orthanc's keys.
- `the booklet as a PDF and as PNG pages`: **Save as PDF** and **Save pages as PNG** sit beside Print in the
  booklet's bar (pdf249, 2026-10-24), shown where they work: on the desktop
  while the app serves the booklet (`Booklet.SAVE_SCRIPT` asks the app with
  `POST /save?pdf|png`; `BookletOut.save_wanted`, `Main.save_booklet_as`
  opens the Save dialog and answers with where it went), on the web in the
  app's tab (`BookletOut.finish` wires them; a download); from the file
  alone, Print only. On the desktop Instructions also writes the PDF beside
  the page it was asked to save, unasked (`Main._pdf_file`; walk256 D9:
  `save_dialog_probe`). The booklet is read back from itself a page at a time
  (`BookletRead`: the file on the desktop, the tab's sections on the web)
  into a PDF written by hand (`BookletPdf`: the step pictures the booklet's
  own JPEGs as DCTDecode, a part's picture once, boxes and arrows as paths,
  words as text in Liberation Sans, Helvetica's widths: `BookletPdf.TYPE`;
  `assets/fonts/`, SIL OFL, credited in `Credits.LIST` "liberation"; 269 x
  199 mm pages) or a
  zip of a PNG a page at 300 dpi (`BookletPng.DPI`, a pHYs chunk saying so,
  `dpi_chunk`; the words in the same type; drawn with `force_draw`, as the
  web's app tab is out of view and gets no frames). `booklet_pdf_probe`
  presses Instructions and then both Saves as the browser does, and
  `tools/booklet_pdf_check.py` reads the result with poppler and pypdf:
  page count, page size, every font embedded (`pdffonts`), every step
  picture byte for byte, the title and the element numbers as words, the
  zip's first and last pages 300 dpi in pixels and pHYs and against the
  PDF drawn by poppler (`--shots` against the browser's own pictures, from
  `booklet_print.mjs --shots-only`). `booklet_flow.mjs` presses both in a
  browser and runs the same check on the downloads.
- `the PDF's words in any script` (pdfcid, APP_UX7 #13, 2026-11-08): each
  face goes in as a Type0 font, Identity-H, cut down to the glyphs the
  pages use, with a ToUnicode map (`PdfType`, `src/render/pdf_type.gd`:
  TrueType keeps every glyph's number and empties the rest, composites
  keeping their parts; CFF is written with only the glyphs used, their
  subroutines in place, each CID its old glyph number). A letter Liberation
  lacks goes in the system's face Godot draws the page's PNG in
  (`BookletPdf._face`: the TextServer's fallback, its file from
  `OS.get_system_font_path`); none on the web. Only letters no face has
  are "?" and named by the export (`missed_said`).
  `booklet_pdf_probe -- --words-only --into=DIR` signs in a throwaway account,
  gives booklook's dialog_a a Cyrillic title and Greek footer (page_setup)
  and a Japanese note (edit_booklet), presses Instructions and Save as PDF,
  and reads them back with pdftotext (0 "?"), pdffonts (embedded, subset,
  ToUnicode) and, with the note set in Noto Sans CJK by hand, a CFF face
  drawn by poppler and Ghostscript. `-- --against=DIR` (the commit before's
  --into) writes its castle booklet's PDF again from its own file: every
  page the same at 300 dpi to the pixel (pdftoppm, sha1 a page), the file
  no more than 10% bigger. Look at DIR/words-pdf-*.png.
- `the PDF's words right to left, and emoji` (pdfbidi, 2026-11-09): each
  line is shaped by the TextServer as the page's is, left to right as the
  page sets every line (`BookletPdf.shaped`, `DIRECTION_LTR`: the bidi
  algorithm turns a Hebrew or Arabic run about, Arabic's letters joined).
  A line that shapes to one glyph a letter left to right (`plain`) is
  written a letter at a time as before (`_letters`); any other glyph by
  glyph where the shaping puts it (`_glyphs`: TJ moves, Ts for a raised
  mark), each glyph reading back as its letters (`_reads`, `PdfType
  .use_text`). Shaped at 64 px in copies of the faces not hinted and placed
  to a 64th of a pixel (`_shaper`). Emoji go in Noto Emoji, carried in
  outline (`BookletPdf.EMOJI`, `assets/fonts/NotoEmoji-Regular.ttf`, 863 KB,
  OFL, `Credits.LIST` "notoemoji"); one the engine took from a colour face
  is shaped again in it (`_in_emoji`). `BookletPng` draws a spaced line
  (a title, a step number) that is not plain glyph by glyph too, and every
  line `DIRECTION_LTR`. `booklet_pdf_probe -- --words-only` also gives a
  second dialog_a an Arabic title, Hebrew, mixed and emoji step words, and
  compares each line's ink runs, the PDF drawn by poppler against
  `BookletPng.page_image`, both at 12.5 px a mm (within 2 px a side); look
  at DIR/bidi-*-page.png against DIR/bidi-*-pdf.png. pdftotext reads a
  line mixing directions as poppler reads any PDF of what the page shows
  (Chromium's own print too): "Step 3: 2 בנה...x4", the 2 set left of the
  Hebrew by the bidi algorithm.
- `Print opens its tab at once` (uxfixO 12-10, uxaudit7 #5): in a browser the
  Booklet's Print opens the booklet's tab in the press (`BookletTab.open`), its
  pages put in as each is drawn (BookletOut), and asks that tab to print once
  it is whole (`BookletTab.print_tab`); a browser that blocks the tab has it
  drawn into the window's frame as before (`print_frame`). The whole booklet
  is drawn in the studio's idle time: while the person acts (`Wake.acting`, a
  key, click, drag or wheel in the last 1.5 s) or a render is drawn
  (`StudioRender.drawing`) no picture starts and none is
  put in, and within 8 s of an act, over 100 ms frames, one picture at a time
  (`BookletMaker._idle_turn`, `_lanes_now`); Ctrl+K took 80 s to open during
  the corner shop's print before. While its pages still come, the tab's bar
  greys Print ("Print waits for the last page") and says how far: "Drawing the
  parts…", "Drawing step 23 of 114…", "Drawing the parts list…"
  (`Booklet.DRAWING_JS`, read from the pages come so far: the bar's
  `data-steps`, each step page's, the parts' `<style id="part-pictures">`), run
  by the app on the tab's document after each piece on the web
  (`BookletOut._tell_tab`) and by the page itself while Brickworks serves it on
  the desktop (`SAVE_JS`); a ready Print stood over the cover alone for minutes
  (uxaudit14 #5). Check: booklet_flow (the tab at once, its pages, Print
  greyed with the count while they come and ready once whole, its print).
- `the booklet`: build instructions laid out as a LEGO booklet, one HTML
  file that prints on A4 and Letter (landscape; `Booklet.PAGE` is 269 x 199 mm,
  inside both) and reads on screen (`--mm` scales the same millimetres to the
  window). From the toolbar's **Instructions** (added after Timeline by
  `BookletMaker.add_button`, by its words, because `model_bar.gd` is someone
  else's at the moment), the timeline's Instructions, or `--booklet=OUT.html
  --model=M`. It goes out as it is drawn (`BookletMaker.wrote`, a piece at a
  time: the cover first, then the parts' pictures as a stylesheet of their
  own, then each page as soon as its pictures are), and is read while the rest
  is drawn (`BookletOut`, `src/net/booklet_out.gd`, 2026-10-23): on the
  desktop into the file chosen (as NAME.part until it is whole) and, to be
  read, over HTTP from 127.0.0.1 on a port of its own, the browser opened on
  it with the first piece (a page opened from a file is read only as far as
  it then goes); the pieces are kept, so the page opens again while the app
  runs. On the web it is written into a tab opened as the button was pressed
  (`BookletTab.open`, `src/net/booklet_tab.gd`, then `document.write` a piece
  at a time; a page may only open a tab in answer to a click), or downloaded
  whole if the browser blocked the tab. The press opens the tab and begins
  the bar, and nothing else: the maker, `BookletOut` and the planner's
  `HeldSteps` are compiled on a worker once the bar is drawn, the frames
  going on (`Later.script_in_background`). Compiling the maker in the press
  held the bar back 158 to 295 ms, over `progress_check.mjs
  --only=booklet`'s 150, and `HeldSteps` in a frame of the plan held it 250
  to 449 ms, over its 300 (bookletbar, 2026-11-02). `booklet_stream_probe`
  presses Instructions on the castle and reads the HTTP stream as a browser
  does: the cover within 5 s, the first page of steps long before the last,
  what it read the file written, the page opened again whole, no frame of
  the app's over 500 ms.
  The browser flows wait for the tab's document to close (`bookletWhole` in
  `booklet_flow.mjs`, `booklet_edit_flow.mjs`, `brickify_flow.mjs`), and
  `booklet_flow` says when the first page and the first page of steps came.
  While it works the status bar says which part of it and how far (`Working`,
  `BookletMaker.job`: planning, the parts, the views, the steps, counted, with
  Cancel, which closes the tab), and so does that tab, which is the one in
  front (`BookletTab.tell`). The plan is `Instructions.plan_paced`
  (in a browser with the booklet's tab in front, with the drawing held,
  `GpuFence.hold`: each frame given back drew the model again, a second each
  in software), and each picture is read back once the card has drawn it
  (`GpuFence`, in `BookletStudio._drawn`), as `ModelShot` reads: read sooner,
  in a browser drawing in software the car's booklet held the page about
  three seconds a picture (2026-10-12, `progress_check.mjs`). Pictures are
  drawn several at a frame (2026-10-23): each in a lane of its own
  (`BookletStudio.PictureLane`, `PICTURE_LANES`, a copy of its stage's
  MultiMeshes, `BrickWorld.drawing`), the maker setting that many going at
  once (`BookletMaker._soon`) and putting what comes of them in place in
  step order; each picture's cutting down, model and new-part rectangles and
  JPEG are done on a worker thread (`BookletStudio._develop`); the views are
  measured eight at a frame (`measure_all`, `Lane`), the codes and the new
  parts alone drawn as masks the engine counts (`_count_marked`, the codes'
  `mask`). The castle's booklet (2,497 parts, 400 steps) went from 79-95 s
  to about 15 s on the desktop's card, every page byte for byte the same.
  `BookletMaker` (`src/render/booklet_maker.gd`) plans, decides each step's
  view, lays out (`Booklet.lay_out`, `src/assembly/booklet.gd`) and draws;
  `BookletStudio` (`src/render/booklet_studio.gd`) draws off screen, never
  touching the person's view: the model alone, orthographic, from one fixed
  angle (`FRONT`), every part outlined in ink. The ink comes from a second
  pass where each brick is a flat colour that is its number
  (`booklet_codes.gdshader`) and a third that draws a line wherever the number
  changes (`booklet_ink.gdshader`), so the seam between two bricks of one
  colour is drawn, which is how a reader counts a wall. Bricks go on the
  stage in the order the plan builds them, so a step's picture is a prefix
  (`BrickWorld.show_first`). What a page has: a cover with the model, steps
  with a big number and a parts box above it (a picture of each part at one
  scale, `Booklet.PART_SCALE`, and its "2x"; a part whose slanted and curved
  faces show twice as much turned over is drawn so, from 15 degrees under
  its side, `BookletMaker.telling_view`: a dish's dome, an inverted slope's
  slope, never a slope, plate, tile, jumper or seat; booklet_probe's
  `_telling`), one to four steps a page — the
  fullest page whose shared scale is still readable (`FOUR_UP` 6 mm a stud,
  `TWO_UP` 5), never more than `MOST_SCALE` (10 mm a stud) — and every step
  on a page at the same scale; a step whose new parts are hidden from the
  front (less than 40% of them in view, measured by drawing the new parts
  again alone) drawn from the back with the turn sign, and turned
  back when the front shows 70%; a step turned as its author's ROTSTEP
  says, its roll too (the model itself turned before it is looked at,
  `View.turn`, the lights with it; x 180 read as y 180 with z 180,
  `BookletLooks.upright`); in a file with no turn of its author's, a step
  whose parts' stud joints go on from below and none from above drawn
  turned over (`BookletMaker._turn_over`, booklet_probe's `_rotsteps` and
  `_from_below`); a callout (cream box, sub-steps 1 2 3, "2x")
  with an arrow to each copy, projected through the step's own camera and
  drawn as print draws it, out of the box at a right angle and round one corner
  (`Booklet.elbow`), with a white edge so it shows on a black model, or, past
  three steps, pages of its own in a frame; a figure looked at in the face
  (`Minifig.frame_of`); the finished model front and back; then the parts by
  colour with counts and element numbers. A model too big to read whole (not
  fitting a page at 4 mm a stud) is framed on the part being built, the rest
  fading out at the picture's edges (`BookletStudio.shoot`'s fade). A section that
  touches nothing built before it (a second vehicle, by the parts' boxes) is
  drawn on a stage of its own for its steps, as a callout is, and framed on
  itself (`BookletMaker._find_apart`, `_where`), for 7636's harvester, which
  began as an axle plate drawn in the air over the hay bales. Read page by
  page on the desktop (2026-10-16, `--model=… --booklet=…` on Xvfb, then
  `tools/web/booklet_print.mjs`): 7636's first 40 pages each buildable, the
  harvester's first steps on a stage of their own, its axle plate still in
  the air beside the base until step 18 joins them; docs/INSTRUCTIONS.md has
  the pages. New parts are not
  highlighted: modern booklets keep colours true and rely on the parts box and
  the ink line (the ink shader can ring them, `mark_new`, off). Pictures are
  5 px a millimetre, 4.2 past 300 steps and 3.6 past 1,000 (Orthanc's 1,405
  steps were 256 MB at 5); a step whose
  new parts are small and in one place (under 14 mm) gets a red arrow down
  onto them, as a booklet points at a flag on a tower. Inside a part a fainter
  line marks where the shading turns a corner (`crease`: stud rims, a top's
  edge), found from the lightness, within one brick. Black and the darkest
  greys are lifted towards charcoal, as print draws black so its faces can be
  told apart; coloured plastic is left alone (lifted too, a red's shaded side
  came out neon), and black stays well clear of dark bluish grey. Measured
  2026-10-11 on the GPU: house 71 pieces, 14 pages, 7 s and 1.6 MB; castle
  2,438 pieces, 364 pages, 2 min and 72 MB; Orthanc 8,603 pieces, 1,298 pages,
  6 min, 137 MB and a 105 MB PDF (LEGO's own PDFs run about 0.5 MB a page). In
  Chromium on SwiftShader the web build makes the example car's in 89 s.
- `the booklet by hand` and `the booklet by hand in a browser` (`src/assembly/booklet_looks.gd`, `BookletLooks`, and
  `Shell.change_look`): how each step is printed, set by its designer as
  Studio's Instruction Maker sets it. On the timeline (B), in the build order
  or the author's steps, a **Booklet** row for the step showing: Turn left /
  Turn right (45 degrees), Higher / Lower (15), This view (the angle the window
  looks from), Usual view, Zoom in / out (0.5x to 3x, framed on what the step
  adds), Bigger / Smaller (0.6x to 2x on the page), New page, Alone, Parts
  list, Callout (the sub-assembly the step puts on, in a box or on pages of
  its own), Per page (as fit, 1, 2, 4); the row's line says how the step is
  set ("turned 45°, zoom 1.25x, new page"). The same are Build, Booklet page
  (the turns, tilts, views and zoom in its Step's view).
  Each is one undo (`steplooks` in `Builder._apply`: the table as it was);
  the first on a model with no steps of its own gives it the worked-out
  ones in the same undo. Kept in `BrickWorld.step_looks` by sub-model and
  step, and moved with their parts by a step edit (`BookletLooks.follow`;
  a turn by what its parts were seen from, `_turns_follow`). In the file a
  turn is LDraw's `0 ROTSTEP x y z REL|ABS|ADD` ending the step before (it
  turns the step after it, as MLCad reads it and LDraw's model repository
  writes it, and holds until another or `0 ROTSTEP END`; a sub-model's
  first step's goes before its first part; one that ends the last step, a
  turn of the step after it, is written after the last part, where a whole
  write dropped it: `BookletLooks._close_section`, and `as_written` keeps
  it past an emptied step, im3check; `whole_write_probe`); the rest are the app's own
  lines inside the step (`0 !BRICKWORKS PAGE NEW|ALONE`, `ZOOM`, `SIZE`,
  `PARTS OFF`, `CALLOUT OFF` in a sub-model, `PER_PAGE` in the model),
  written by `BookletLooks.written_into` on every save and read on open.
  Someone else's file whose steps were merged, split or reordered is
  written again a sub-model at a time (`SourceFile._restep`): a merge is its
  STEP line out, a split one in, a reorder whole steps moved with their
  ROTSTEP, every other line byte for byte; a step of only a ROTSTEP in a
  sub-model that is edited is taken out, its turn given to the step it
  turned, but one the model still numbers (no part in it, a part in a later
  step: the ROTSTEP above the first part that the open counts as an empty
  step before it, through Earlier or Later, which number nothing again) is
  written as the file has it, so the steps written are the looks' numbers
  (mkreview M2: each step's settings went on the step after it, the first
  step's turn gone; `booklet_edit_probe --only=stay`'s "first, written
  whole" and "the first step turned, opened again" checks, the whole write
  the patch's file byte for byte). Earlier refuses a step whose parts stand on the one before
  (`AuthorSteps.blocked_swap`, read off the parts' boxes), and Earlier,
  Later and Merge go to the nearest step with parts. `BookletMaker` draws a
  turned step from its turn (`entry.fixed`), a zoomed one framed on its new
  parts (`_zoomed`), lays pages out with the breaks, per-page most and sizes
  (`Booklet.lay_out`), leaves a parts box off, and gives a callout turned off
  pages of its own (`Callout.own_pages`); `lay_out_only` lays the pages out
  drawing nothing, which is what `booklet_layout` reads. Over MCP:
  `booklet_layout` (read-only: pages, steps and each step's look) and
  `edit_booklet` (step=, turn=, tilt=, zoom=, size=, page=, parts=, callout=,
  per_page=; one undo). `booklet_edit_probe` (`gpu env MESA_VK_WSI_DEBUG=sw xvfb-run -a godot
  --path . --resolution 1280x800 --script src/dev/booklet_edit_probe.gd --
  --into=DIR`: windowed on Xvfb, or the pictures are never drawn; never
  `--out=`, which Main takes as an export; `--no-booklet` headless) first does steps_flow.mjs's own moves on gatehouse.mpd (Shift-] on the yellow
  brick, Ctrl-Z, Shift-] again; the export four steps of the model's own, the
  blue brick's ending in its ROTSTEP, read as LDraw reads it: a ROTSTEP ends a
  step as STEP does, which steps_flow's reader missed in m65; `--only=gatehouse`
  alone), then what is set on a step stays on it (`_settings_stay`,
  `--only=stay`, headless with `--no-booklet` in about 3 minutes):
  `tests/fixtures/steps/row.mpd` (seven steps of two bricks of a colour,
  none on another, and the pair, a callout of three steps of its own on
  the green bricks, its callout turned off here). The yellow
  step gets every kind of setting a step has (turn, zoom, size, page alone,
  parts off, sign off, picture, parts and number placed, words, a picture,
  an arrow) by the Booklet row and `edit_booklet`; the black and the pair's
  second step get a few; the booklet gets two a page and no outline. Then
  the yellow step is moved every way on the timeline and by `edit_steps`
  (earlier, later, merge with next, the one before merged into it, split
  twice, a part moved out and one in, Delete step before it), the black
  and the pair's step are moved, each undone and redone. After each, the
  step holding the yellow brick has exactly its settings and its turn, the
  others theirs, no other step any, and the undo gives the file back. Then
  mcpwalk t2: a step's parts taken off by `edit_model`, saved and opened
  again, another's taken off, a part put on, `edit_steps later` (the step
  asked moves, not the next) and a merge, saved and opened again (the same
  settings, and saved again the same text). Then every step edit beside the
  merge (`_siblings`, mergekeep): split, take out, earlier, later, merge of
  the yellow, the blue and the last two, add at the end, each also with the
  two steps before the yellow's parts taken off first, so the step with the
  booklet's per-page and page lines is renumbered: each saved, opened and
  saved again, the settings on their step, the second save byte for byte the
  first (`NAME_siblingNN_saved.mpd`, `_again.mpd` in --into). And someone
  else's file's "PAGE NEW" and "PAGE ALONE" stay on their lines through an
  edit, and a share's strip keeps them (`_page_in_place`): up to mergekeep a
  save took every "0 !BRICKWORKS PAGE …" line out as a shared link's
  (SharedPages) and the looks put it back by its neighbours, after the
  merged step's parts, so the reopen gave its settings to the step before. It does this on the file
  written back over and on a copy written whole (Author: Brickworks): 181
  checks, of which 19 fail on the code before stepsettings. The file half
  (`--no-booklet`) is listed headless (tools/suite/headless.txt
  `booklet_edit:--no-booklet`, the header's second command), so the release
  train runs it: `PROBE_LISTED=1 tools/probe.sh booklet_edit` runs it so. Windowed, it
  also puts a step earlier with Lay out page… up on its page and checks no
  step there shows a picture drawn of another (`_pictures_follow`), and
  writes `row_before_move.html` and `row_after_earlier.html` to print
  (the whole probe windowed on the GPU: 524 checks, 2026-10-18). Then it opens
  30050-1 (ROTSTEPs, ABS), 106-1 and 10016-1 (no steps) as
  File, Open does; checks a file
  opened and saved unchanged is the file; merges, splits, reorders (and is
  refused where a step stands on the one before), moves a part, each one
  undo, parts' lines only moved, every part seen from the side it was, and
  the undo giving the file back byte for byte; each look alone adds exactly
  its line (a turn: the STEP before it a ROTSTEP) and undoes exactly; every
  look at once survives a save and reopen and saves to the same text; and
  the booklet made from them has the new page's step heading its page, the
  step alone alone, at most the steps a page asked, the parts box off, the
  callout on its own pages, the turned step drawn from its turn and the
  zoomed one larger, and its pages laid out without pictures are the same.
  It writes each set's booklet before and after with their pages as JSON;
  `node tools/web/booklet_print.mjs SET_after.html DIR` prints the PDF and
  checks it has the booklet's pages. `booklet_edit_flow.mjs` does it in a
  browser by the row's buttons and the keys (Right, Ctrl-Z, Ctrl-Shift-Z) on
  106-1, makes the booklet from the timeline's Instructions, reads its pages
  (`section.page[data-steps]`), prints it to PDF and exports the file.
- `the booklet page in the view` (Main._show_booklet_page, a PageEditor with
  `in_view`; uxfixB, uxaudit3 #3, 2026-12-08): while the Booklet's panel is
  open, the page the timeline's step is on is drawn in `_over_model` (the
  view's zone) in place of the model, read-only, without rulers, guides or
  the editor's row; it follows the timeline's step and every change (its
  _process), and a click on it (`booklet_page`) lays it out by hand
  (Shell.edit_look "lay_out"). Its state is `booklet_page` in the app's
  state. The printed booklet's bar (Booklet._head) wears the site's tokens
  in both themes, Print the yellow primary: dark unless light is chosen
  (`data-theme` on its <html>, put there on the web by BookletOut._theme_tab
  from the site's `brickworks.theme`) or, nothing chosen, the computer is
  light (`prefers-color-scheme`). Check: `uxfixb_probe` (1280 x 720, and
  PROBE_SIZE=390x844 --phone): the page in the zone with its pictures and
  parts list, the panel beside it, it follows to the last step, a click lays
  it out and Escape comes back, the panel shut brings the model back. Each
  step's box shows its quick picture (the Steps list's StepPictures: the
  booklet's camera, the model so far) until the booklet's own lands, asked
  for once the steps are worked out (`BookletMaker.planned`), the
  timeline's step and the three after it first; the drawing pass takes the
  lay-out's plan (`given_plan`) instead of working it out again
  (walkfix, 12-10: the corner shop's first page stood as placeholders 4 s on
  a desktop and 30 s in a software-drawn browser). `pictured` in its state
  lists the page's steps with a picture of either kind. Check: `walkfix
  probe` (1280 x 800, --only=booklet) times each from Booklet's press and
  fails a box of the first page not pictured within 600 ms of its lay-out or
  not before the booklet's own (after walkfix, 1.6 s from the press on a
  desktop, where the page's own lay-out pass takes about 1 s). Since reds12
  the lay-out (`lay_out_only`, `dry`) no longer waits out the press's own 1.5 s
  of Wake.ACTING_MS; it says each page as it is laid (`BookletMaker.laid`)
  and the page editor shows the one wanted at once, the rest laid out a 12 ms
  slice a frame behind it (`pace_ms`, `LAY_OUT_SLICE_MS`; a model changed
  between slices stops it, `bound`); the parts' telling views are set going
  on the worker threads at Booklet's press (`BookletMaker.views_ahead`, from
  `Main.toggle_booklet`; none without threads) and the lay-out waits only for
  what is not done; and the page's own drawing waits for its quick pictures, a
  second at most (`PageEditor._quick_in`). StepPictures makes its studio,
  stages and begins a picture in the frame it is asked for, and the press
  starts the page editor's script compiling on a worker. The maker's laps say
  planned, parts sized, entries, first page.
- `the booklet page by hand` (the Booklet row's Lay out page…, or Build,
  Booklet page, Lay out the page…; `src/ui/page_editor.gd`): the step's page
  to scale, from `BookletMaker.lay_out_only`, then its steps' pictures and
  parts drawn by `BookletMaker.draw_steps` (those steps alone; not
  headless). Each step's picture, parts list, callout and number is a
  control named `page_picture_N`, `page_parts_N`, `page_callout_N`,
  `page_number_N` (words and pictures added `page_text_N_I`,
  `page_image_N_I`; the selected one's corner `page_resize`) to drag, and
  the corner sizes it; `Booklet.snapped_to` snaps it within 2.5 mm to the
  margins, the page's middle and the other boxes. A drop is one undo
  (`Shell.change_look` "place", "note"; "text" and "image" add; "highlight"
  the outline). Saved by `BookletLooks` as `0 !BRICKWORKS PLACE PICTURE x y
  w h`, `PLACE PARTS x y w`, `PLACE CALLOUT x y w h`, `PLACE NUMBER x y`,
  `TEXT x y w h size words`, `IMAGE x y w h name` with the picture as `0
  !DATA name`, and `HIGHLIGHT OFF`, in page mm; `Booklet._by_hand` lays
  them out and `Booklet._notes` prints the words and pictures. The new
  parts' band is `booklet_ink`'s `mark_new` (`halo`). A step alone may be
  drawn up to `ALONE_MOST` times ten mm a stud; `BuildSteps.view` follows
  `BookletLooks.turn_at`; `AuthorSteps._copies_alike` steps a sub-model's
  copies as its first when the worked-out steps are taken. Over MCP
  `edit_booklet` `place=` / `text=` / `highlight=`, read by
  `booklet_layout`. What is placed is kept with the step's room on its page
  (`0 !BRICKWORKS PANEL x y w h`, Shell.change_look's `room=`, from
  `Entry.panel`): `Booklet._by_hand` moves and scales it into the step's
  room now (`BookletLooks.rebased`), and a merge (`BookletLooks.follow`)
  keeps both steps' words, pictures and arrows. `Booklet._settle` keeps
  nothing on a page of steps on anything else (`things_on`: a picture is
  its model's ink, `ink_of`; placed things first, then laid out, then words
  and pictures; the one that lands on another goes to the nearest free room,
  `Page.overlaps`), and a page laid out by hand has its step pictures drawn
  clear behind the model (`Entry.clear`, WebP). The page editor outlines
  what moved in red and says it; `booklet_layout` says "overlapping: ...".
  Arrows: Draw an arrow (`page_add_arrow`), a drag on the canvas, the
  selected arrow's `page_arrow_start` / `_end` / `page_arrow_bend_N`
  handles and `page_arrow_add_N` (the middle of each stretch: drag it to add
  a bend; double-click a bend to take it out), `page_arrow_colour`,
  `page_arrow_width`, Delete; `0 !BRICKWORKS ARROW RED|BLACK width x1 y1 x2
  y2 [bx by ...]` (up to `BookletLooks.MOST_BENDS` bends; `Shell._arrow_of`
  drops a bend within 1 mm of a straight stretch) on the step whose room it
  points into (Shell.change_look "arrow", "arrow_edit"), printed by
  `Booklet.drawn_arrow` (`path.drawn-arrow`; a quadratic through one bend, a
  Catmull-Rom curve through more, `BookletLooks.arrow_line`); `edit_booklet
  arrow=`, whose answer says whether the
  tip is on the step's new parts (`AppTools._aimed`, `Entry.adds` from
  `BookletMaker._adds`), and `booklet_layout` gives each step's "its new
  parts at x-x x y-y mm"; `booklet_probe` holds every drawn step's new parts
  (`measured` "new parts of step N") inside where the layout says they are. The turn sign
  (`Booklet._turn_sign`, `g.turn-sign`, under the number, `sign_rect`) is due
  past `BookletMaker.TURN_ROUND` (60°) round or `TURN_OVER` (45°) up or down
  (`_round_from`); `page_sign_N` on the page editor, Delete / Put back
  (change_look "sign", `0 !BRICKWORKS TURN_SIGN OFF`), `edit_booklet
  sign=`. Words and pictures turn by the knob over the selected one
  (`page_turn_knob`, settling on 15° within 3°, `PageEditor.knob_turn`) or
  `page_turn`, and fade by `page_opacity` (change_look "note" `turn=`,
  `opacity=`; `0 !BRICKWORKS NOTE TURN 30 OPACITY 50` after the note's
  line), printed as CSS `transform:rotate()` / `opacity` on the note
  (`Booklet.note_style`), read by `BookletRead._turned` into the op's
  turn, pivot and alpha: the PDF draws it under a `cm` about its middle and
  an ExtGState `/ca` (`BookletPdf._how`), the PNG under a canvas transform
  and modulate. Guides: drag out of `page_ruler_top` / `page_ruler_left`
  (`PageEditor.guide`, change_look "guide", `0 !BRICKWORKS GUIDE X|Y mm` in
  the booklet's look, `BookletLooks.guides`), drag one back into its ruler
  to take it away; `Booklet.snapped_to` snaps to a guide within 2.5 mm
  before anything else; never printed. `page_state` gives "notes" (each
  one's turn and opacity) and "ruler_guides". `booklet_edit_probe
  --only=objects` turns a picture 30° and fades words to 50% (three actions
  or fewer each), bends an arrow through two points, drops words by two
  guides, and finds each in the HTML, the PDF's content stream and the 300
  dpi PNG's ink, then undoes them all and reopens the file. Over MCP (pages3):
  `edit_booklet place={item: "note", index, turn, opacity}` (opacity a
  percent, 5 to 100; below 5 refused), `arrow={index, bends: [[x, y], ...]}`
  (ends kept when only bends are given; `bx`, `by` still one bend) and
  `guide={axis, at, was, remove}` (`AppTools._lay_guide`), one undo each;
  `booklet_layout` reads the guides ("Guides on every page, never printed:
  ..."), each note's turn and opacity and each arrow's bends. `_settle`
  judges a turned note by its turned outline (`Booklet.overlaps`,
  `outline`, `outline_box`; `_free_spot` keeps it on the page by that
  outline). A callout's step is posed apart (`BookletMaker._callout`: the
  sub-model step's `BookletLooks.turn_at`, `direction(turn, callout.from)`,
  its subject from there; `Callout.cell_view` and `extent()` for the inline
  cells): the timeline's view buttons on a callout step pose that step
  (`Shell.edit_look` uses `current_step()` for turn/tilt/views,
  `StepsBar.refresh(number, inside)` stays on it, the Booklet row says
  "<callout> step N turned 45°"), and `edit_booklet callout_step=` with
  turn=/tilt= (other fields refused as the callout's own; place=/text=/arrow=
  only on a callout with pages of its own). `booklet_layout` says "(its step
  2 turned 45°, ...)". 30050-1's sub-models' own ABS ROTSTEPs now pose its
  callouts' steps. `pages3_probe` (windowed, 1280x720, 10183-1's tank car)
  proves all three, with the PDF holding the posed picture and the page's
  PNG measuring no overlap (a turned corner may reach `Booklet.OVERLAP`,
  0.6 mm, into its neighbour, as an unturned edge may). A callout's own pages (`kind` "callout" in `page_state`, framed)
  are among the editor's pages; their steps carry the sub-model's looks
  (`BookletMaker._hand_look`, plan index as the entry's "step" meta), are
  settled inside the frame (`Booklet._room_of`), and are drawn with the
  step that puts the callout on (`_attach_of`; pictures keyed by page and
  step, `_shot_key`). `booklet_edit_probe` drags by the mouse (windowed),
  checks each edit's line, undo and reopen, the dry layout (the placed
  boxes, the step alone filling its page), a placed step moved by a merge
  (or a page alone) taking its picture and words into its new room and no
  page with one thing on another (`_follows`), a picture dropped on
  another's said while held and moved when let go (`_overlap_said`), an arrow drawn, bent,
  recoloured and widened by the mouse and one over MCP (`_arrows`), the
  sign at 30° and 60° lower, off and back (`_signs`), a callout turned off
  and its own page laid out by hand, Previous / Next page to it, its first
  step's picture dragged and an arrow drawn (`_callout_by_hand`), the step player's
  turns, and the booklet's HTML (the page as placed, the arrow printed and
  none before, a sign per turned step, nothing printed on anything else, the
  outline's orange pixels on and off); `booklet_edit_flow.mjs` drags the
  picture onto the margin and the parts list's corner by the mouse in a
  browser, adds words and a picture through the file chooser, draws an
  arrow, Ctrl-Z / Ctrl-Shift-Z, then moves that step: Later or Earlier on
  the timeline, and where both are refused (106-1's step 4, 2026-10-18)
  Merge with next on step 1, which brings it to step 3. It reads the row of
  the moved step (still a new page) and of the alone step (still alone), the
  printed page of the moved step's new number (the picture as dragged, the
  words, the picture and `path.drawn-arrow`, none on any other page) and the
  exported file (ARROW, PANEL). It ends "...a page laid out by hand and its
  step moved with its arrow..." (47 checks, 2026-10-18, on a local export).
  **Apply to later pages** (`page_apply_later`; `PageEditor.later_layout`,
  recorded as one undo by `Shell.place_pages`; over MCP `edit_booklet
  follow=true`): every later page of the same kind with as many steps
  takes the page's layout, each step's placed picture, parts list, number
  and callout moved into its own room (`BookletLooks.rebased`), a parts
  list or callout only where the later step has one, the list as wide as
  its own parts need and kept to its side, nothing else placed, and a
  placed picture's box cut to what the step's list leaves of it
  (`PageEditor.clear_of`) and shrunk round its centre so the later model is
  no larger than the booklet draws a step (`Booklet._most` x `_grown`), a
  page's steps alike; pages of another number of steps are said as left.
  `booklet_later_probe` lays 42004-1's booklet out at one step a page by
  the mouse in 9 acts (bar 10) and checks every later page against the
  first, the cap, nothing on anything or off the page, the callouts where
  the booklet lays them, Ctrl-Z byte for byte, `follow=true` the same file,
  and a reopen laid out the same.
- `pagetools probe` (APP_UX11 pagetools, 2026-11-22; StudWorx's page tools in
  the page editor): **the element inspector**, Alt held over the selected
  item, or **Measure** on for a finger (`page_measure`; labels never over
  one another, `page_state().labels_apart`) (`PageEditor.inspected`,
  `_draw_inspector`): its distance to the
  page's edges, its margins and its nearest neighbour on each side, and its
  size, in page mm, drawn on the editor alone, never printed;
  `page_state().inspected`. **Lock page** (`page_lock`; `PageEditor.lock_page`,
  `Shell.change_look "page_lock"`, BookletLooks `"lock"`: the steps the page
  holds by count, `0 !BRICKWORKS PAGE LOCK 2` on its first step, above its
  `PAGE` line where older builds keep it): locking places each item where it
  is (`Booklet.held_places`), so Page setup moves nothing on it; **one gate**,
  `Shell._held_refusal` / `BookletLooks.held_by` in `change_look` and
  `place_pages`, refuses every edit of a step a lock holds (`HELD_OPS`,
  `HELD_FIELDS`: place, words, pictures, arrows, the Turn and Opacity boxes,
  view, zoom, size, page breaks, parts list, turn sign, a lock or freeze
  inside it) from the editor, the steps bar, MCP and a Together peer alike,
  "the page step N starts is locked: unlock it first", while a name, Steps a
  page and the outline go through; `later_layout` passes it by (said
  "locked page N passed by"); `Booklet.Layout` (`_held_page`) keeps exactly
  its steps on it whatever Steps a page, page breaks, sections or sizes say. **Freeze page** (`page_freeze`; BookletLooks
  `"freeze"` {"sheet": its `FROZEN` fields}, `page_sheet`; `PAGE FREEZE
  <PAGE_SETUP words>` and `PAGE FREEZE_TEXT HEADER words`): the page keeps
  its margins, colour, numbers, parts box and header/footer when Page
  setup changes, in the editor (`shown_sheet`), the booklet's section
  (`Booklet._frozen_style` --page/--box/--box-line, `frozen_sheet`) and the
  PDF's reading (`BookletRead._page`); paper, pictures and the outline stay
  the booklet's. Over MCP `edit_booklet lock=` / `freeze=` on the page's
  first step (`AppTools._hold_page`; another step is told the first's
  number), `booklet_layout` saying "(locked)" / "(frozen)", `follow=`
  saying the locked pages it passed by; Page setup says how many frozen
  pages kept their own. `pagetools_probe` (windowed, gatehouse): the words read
  and a paper word kept unread, a peer's typed in range; the inspector's
  numbers against the items' own boxes, shot; lock and freeze one undo
  each, refusals, Steps a page 1, Apply to later passing it by, the frozen
  page white-proof in editor, HTML and PDF reading; saved, reopened byte
  for byte, autosave, an unlock after reopen changing that one line; the
  same lock and freeze over MCP, one undo each; a frozen page snapping to
  its own margins. `ptreview_probe` (headless, gatehouse; ptreview + ptfix):
  every writer on a locked page refused with nothing written (MCP place=,
  text=, arrow=, back=, page=; each change_look op the editor and the steps
  bar use; place_pages), what is not the page's let through, page setup
  moving nothing on it, a locked page of 4 kept, an older build's line
  order saved byte for byte. Minitests `ptreview_order_check` (both builds
  write one order) and `ptreview_layout_check` (a locked page's places
  through margins and number size, a lock of 4 and of 3 kept).
- `outline width probe` (pagetools): **Outline width** in Page setup's Steps
  tab and `page_setup outline_width=` (`BookletSheet.outline_width`, 1 to
  72 px at the booklet's 5 px a mm, `OUTLINE_WIDTH 12` on PAGE_SETUP): the
  band drawn exactly by `booklet_band.gdshader` and booklet_ink's column
  pass when not the booklet's own 3, scaled by `px_per_mm` so screen, web
  and PDF match; `outline_width_probe` (windowed) measures it round a lone
  plate on 360 rays at 1, 3, 12 and 72, one undo, kept byte for byte.
- `booklet safe probe` and `a file's booklet runs nothing in a browser`
  (booksafe, 2026-11-06): a booklet is HTML, on the web written into a tab
  of the site's own, and its words and pictures come from a model file that
  anyone may have made. **The edge:** a page's picture is kept only when
  `BookletLooks.picture_kind` finds a PNG or a JPEG in strict base64
  (`BookletLooks.read` through `kept_pictures`, `Shell.change_look` "image",
  `Shell.page_setup`'s picture behind the pages, Together's `~looks`);
  anything else is left out with a warning and the rest of the file read as
  before. **The sinks** (`Booklet`): words and
  attributes through `_escape`, every picture's address through `_url`
  (base64 image data or left out, `src=""` and the stylesheet's `url()`
  alike, the parts' pictures and `BookletSheet.picture_uri` behind the
  pages), colours through `_colour` (hex or grey). **The policy:**
  `Booklet.policy()` is the first meta after the charset: no script but
  `SAVE_JS` by its hash (Print's click, and Save on the desktop), images as
  data, no base or form; `BookletOut.take` writes the web's tab with no
  script and `script-src 'none'`. `tools/probe.sh booklet_safe` (headless)
  sends strings made to break out of each place through the reader and the
  HTML builder. In a browser, on a local export served with `--parts`:
  ```sh
  node tools/web/booklet_safe_flow.mjs --url=http://127.0.0.1:PORT/index.html --out=DIR
  ```
  writes a two-step model whose page carries a good PNG and a picture whose
  data ends its attribute to set a flag, and a picture behind the pages
  whose data ends its `url()` and the stylesheet, opens it, presses the
  tool bar's Booklet and its panel's Print instructions… (under the frame
  Instructions is a menu row, no control: rel-m523 waited for one) and
  reads the tab: no flag, nothing behind the pages, the
  good picture shown and every picture decoded,
  the policy first, script put into the tab afterwards refused (the policy
  honoured in a document.write tab), Print prints. Red on 04e44b6d (the flag
  set, no policy), green on booksafe.
- `the booklet's Studio extras` and `booklet3 probe` (APP_UX3 booklet3;
  `BookletMaker`, `Booklet`, `BookletLooks`): Studio's buffer exchange, 1:1
  guide, colour guide and sub-model preview. **Pulled out**
  (`0 !BRICKWORKS PULL studs [part ids]`, `edit_booklet pull=2`, Build,
  Booklet page, Pull out the selected parts): `BookletMaker._pull_out` draws
  the step's parts (those named, else all) moved `studs` x 20 LDU the way
  they go in (`_way_in`: the axis of most of their `Exact.connections` to
  the parts already there, away from those parts; else away from the parts
  they touch; else up) on a stage of their own, and `_pulled_arrows` adds a
  red pointer back in and `measured` "pulled" {by, way, arrow, out, home}.
  **1:1 guide**: the first step to use each straight Technic axle or beam
  (`BookletMaker.actual_studs` reads the length off the name;
  `_straight` wants its longest side within 4.5 LDU of studs x 20 and
  nothing thicker than a beam) gets a white box under its number with the
  part laid along it at studs x 8 mm and its studs in a ring
  (`Entry.actual`, `Booklet.actual_rects`); the picture is drawn at
  `ACTUAL_PX` 16 px a mm and fitted so a ruler reads its outline's ends at
  the length (`_ink_across`, `fit`). `0 !BRICKWORKS ACTUAL_SIZE OFF|ON|ids`
  and `edit_booklet actual_size=false|true|"auto"|[ids]`, 1:1 guide on the
  menu. A guide too wide for the panel puts fewer steps on the page
  (`Booklet._page_scale`). **Colour guide** (`0 !BRICKWORKS COLOURS ON`, a
  whole booklet's `COLOURS ALL`, `colours=` / `colours_all=`): the step's
  colours, a chip and a name each, under its number (`Entry.colours`,
  `.q.cg`). **Sub-model preview**: a sub-assembly built on pages of its own
  shows itself finished in a white box at the top right of its first page
  (`Page.preview`, `Callout.preview_*`), on unless `0 !BRICKWORKS PREVIEW
  OFF` / `preview=false`. `booklet_layout` says each. The PDF and PNG get
  them through `BookletRead` (`.one` box). `booklet3_probe` builds a beam
  7, an axle 4 through it, three colours and a five-step pod: edit_booklet
  pull=2 and colours=true each one undo and in the file, the menu's Colour
  guide on and off, the axle drawn 40 LDU out along its own line away from
  the beam with its arrow in, the axle's guide 32.0 mm and the beam's 56.0
  mm within 0.2 on the 300 dpi PNG page and on the PDF drawn by `pdftoppm
  -r 300`, the colour guide's names in the HTML and `pdftotext`, the pod's
  preview with nothing on it, actual_size off/auto/[ids], and a save and
  reopen. Pages are kept in its `--into=` folder to look at.
- `the booklet's page setup` and `pagesetup probe` (APP_UX5 #4 pagesetup;
  `BookletSheet`, `PageSetupDialog`, `Shell.page_setup`, MCP `page_setup`):
  Build, Booklet page, Page setup… sets the paper (`BookletSheet.PAPERS`:
  the booklet's own 269 x 199, A4, US Letter, A5), which way up, margins
  5-30 mm, a page colour or a picture behind every page (cover-fitted, kept
  as `brickworks-page-behind.jpg|png` among the model's pictures), the step
  numbers' height (`Entry.number_scale`) and the parts boxes' scale. Each
  control applies as it is chosen, one undo each; the file says
  `0 !BRICKWORKS PAGE_SETUP A4 PORTRAIT MARGIN 12 COLOUR #FFFFFF NUMBER 10
  PICTURE ...`, nothing for the booklet's own page, whose HTML is byte for
  byte what it was. `Booklet` lays every page out on `document.sheet`
  (`content(sheet)`, `_best_page`, `_page`, `_cover`, `parts_pages`), its
  CSS gives the page's size, `@page` and the colour or picture;
  `BookletRead` reads the size and picture back for `BookletPdf` (MediaBox
  per page; step pictures drawn clear over a picture, with an SMask) and
  `BookletPng`. A picture is kept for every paper it can be put on, since
  the paper can change after (`BookletSheet.picture_of`): its shorter side
  A4's 297 mm at the booklet's print resolution, `BookletSheet.PX_PER_MM`
  (5 px a mm, `BookletMaker.px_per_mm` reads it), and a long side past
  what the widest page (A5, 210 x 148) shows of it cut to that from its
  middle (a panorama's far ends, on no page) rather than the whole made
  smaller; a JPEG when nothing shows through, a
  see-through PNG kept to 1 MB or 900 px long; its kind and KB in the file
  are said (`picture_words`; the dialog's Picture behind line, page_setup).
  A file whose PAGE_SETUP names a picture it does not carry (an older build
  saved it: rel-m267 and desktop 0.17.0/0.18.0 drop PAGE_SETUP and the
  page picture's `!DATA` on a save) is said missing (`BookletSheet.missing`;
  the dialog's "Missing from the file", page_setup, booklet_layout, the
  booklet's written note), printed in its colour, the name kept until Take
  off. The app's own model with app-worked steps keeps its page and guides
  over a reopen (`BookletLooks.booklet_wide`); someone else's file marked
  worked keeps its step notes and their pictures byte for byte
  (`ModelStore._looks_into`, `BookletLooks.with_booklet_wide`), and a
  shared model says its page (`SharedPages.strip` takes only the carried
  steps' `PAGES`/`PAGE` lines; `_without_app_lines` likewise). Keep as a
  style writes one small JSON file a style in `user://page_styles/` (by
  its name's sha256),
  its picture once in `user://page_styles/pictures/` by what it is, so
  styles sharing a picture keep it once; Remove… beside Style (asked first)
  or page_setup `remove_style=` (the whole call checked first) takes one
  away and any picture no style shows, as does replacing one; files are
  written whole under a `.part` name, and a picture is written on every
  keep and moved aside (`.aside`, still read) while the styles are read
  again before it is taken, so two windows never lose one; a failed read
  never overwrites; the old one-file `user://page_styles.cfg` is read where
  it is until the next keep or remove moves it (looking writes nothing),
  and left as it is when it cannot be read. Style gives one to another
  model whole.
  `pagesetup_probe` (windowed, `gpu`): the
  booklet's own page first (with `--against=` a run on the commit before:
  its HTML the same but its pictures, every PNG page the same to the
  pixel), then `page_setup size=A4 orientation=portrait` in one call (every
  pdfinfo page 210 x 297 within 0.5, every plan step on a page, pictures and
  parts boxes inside the margins, the axle's 1:1 guide 32.0 within 0.2 on
  the PNG and the PDF, `tools/booklet_pdf_check.py` passing), US Letter on
  its side and a colour in the dialog (279.4 x 215.9; the colour off both
  page drawings), a picture behind (on every page, and through a step's
  picture), a save and reopen and one undo, then a style kept and given to
  the gatehouse in 2 actions; then (pagesetup2) the app's own model with
  app-worked steps saved and reopened with its page and picture, a file
  naming a picture it lacks said missing everywhere and printed in its
  colour, a 4000 x 3000 photo kept as a 1980 x 1485 JPEG (still 5 px a mm
  when chosen on A5 and the paper made A4 upright; 3000 x 4000 kept
  1485 x 1980), a 16000 x 1000 panorama kept to 1419 x 1000, a see-through
  one a PNG within 1 MB or 900 px, someone else's worked file's step note
  kept byte for byte, a shared model saying its page, two styles of one picture keeping it once, a refused
  `remove_style=` call taking nothing, a style replaced 5 times keeping one
  picture, one removed in the dialog and one over MCP, neither read by a
  new start (the probe run again headless with `--list-styles`), the old
  styles file listed and given where it is with nothing written until the
  next keep moves it, or left byte for byte when unreadable, and two
  windows on one user folder (the probe again headless, `--race-remove`)
  losing no style's picture. `--dialog-only` with `PROBE_SIZE=1400x900`
  checks the dialog alone at that size.
- `what is set in the booklet kept over an open` and `pullkept probe`
  (APP_UX6 #1 pullkept; `BookletLooks.read`, `_pulls_follow_parts`,
  `unmatched_words`, `ModelBar.looks_words`, `Assistant._tag_assemblies`):
  every step line of the booklet (pull, colours, turn, zoom, notes, place,
  page) is read back to the step it was written on, a sub-model's own steps
  too. A save makes the session's named assemblies sub-models; where the
  model's steps are its own those copies stay built in their parent's
  steps (`AuthorSteps.IN_PARENT`, the file's `0 !BRICKWORKS IN` lines), as
  Make a sub-assembly keeps them, so the booklet seen before the save is
  the one after. A file (as Pods.ldr was saved by rel-m268) whose pull
  names parts its step no longer puts in, with them in copies that step
  puts in, has each of those parts read onto the first step of those copies
  that adds it, as built (`_adding`), so no part is pulled twice; a step with
  a pull of its own keeps it, and what no step takes stays on the file's
  step. When
  the whole pull goes to one step and the file's step adds no part of its
  own, the rest of that page goes too (zoom, page, size, parts list, turn
  sign, 1:1 guide, panel, places, words, arrows) if the step has no look
  yet; its turn, section mark and a sub-model preview set off stay. The
  next save writes them there. `booklet_layout` says a step pulls out only
  the parts it adds (`_pull_said`). A pull none of whose parts is in its
  step, on a step the booklet shows, is kept in the file and named on open:
  "the pull on step 1 of the model matches no step now, kept in the file",
  in the MCP `open_model` reply and the status bar (de/fr/es in `locale/`);
  a look on a step the booklet shows no page of is kept and not named
  (`unmatched_words`). A whole write numbers the looks by one list of
  steps, each section's, worked out from the placements it writes, parts
  still on their way and those the catalogue lacks among them
  (`LdrModel.steps_written`, used by `write_tree`/`write_ldr` and
  `BookletLooks.as_written`); a step the file had empty that the booklet is
  set up on is in the list and written as a 0 STEP of its own
  (`with_kept_steps`). An edit that takes a step's last part off (by hand,
  over MCP, the assistant's change to a selection) drops that step's look
  in the same undo (`ModelStore.looks_follow_edit`, `BookletLooks.emptied`;
  its turn and chapter go on to the next step); undo brings both back, the
  part in its step (`BrickWorld.Ledger` keeps the step). Lines with
  tabs between their fields read and write as
  with spaces (`_of_type`), and a model of one step marked
  AUTHORED_STEPS keeps its steps and looks (`LdrModel.steps_are_authored`).
  `pullkept_probe` (headless;
  `PULLKEPT_ONLY=pods,session,named,review,lines,files,emptied,loop` for
  some):
  `src/dev/fixtures/mcp_walk_pods.ldr` opened by `open_model`, step 1's
  look pulling 41769a and 41770a 2 studs and `booklet_layout` saying
  "41770a, 41769a pulled out 2 studs", the PULL line in side_pod.ldr's step
  after a save, the same after a reopen and the second save byte for byte;
  the walk's session replayed over MCP and saved, step 1 pulling both after
  a reopen and with step 1's parts made a sub-assembly by hand; a file
  without the wing plates and one with a zoom on a step shown nowhere kept
  over a save and not named on open (MCP and `ModelBar.unshown_words`), and
  steps4 with a pull of 3003 on step 2 named and kept; the
  review's files (`src/dev/fixtures/pullkept/`, from
  bench/results/pkreview-2026-11-07) opened over MCP, saved, opened and
  saved again with their looks, open words and booklet lines checked: tie
  and three split, nested carried with its zoom, haspull kept and not
  named (no page shows the step that puts `a` on), twice,
  spread and pods_pull3003 one pull on the first step adding 3003,
  absent_only's zoom on its step of a part the catalogue lacks, steps4,
  empty_own and theirs_empty kept as an empty step with the booklet at 3
  steps and nothing named, pods_alllines' 11 lines carried to the side
  pod's first step, Pods
  with CRLF and with tabs, theirs_tabs edited with its tab lines kept, a
  one-step model as a file and made over MCP; on every step
  `booklet_layout` pulls out only parts the step adds; the
  gatehouse given every kind of booklet line over MCP and `page_setup`, its
  looks and parts the same after a save and an open, its lines byte for
  byte on the second save; every file of LDraw's model repository with a
  booklet line (117, the 44 turned among them), the gatehouse, 346-2 and
  Pods opened, saved, opened and saved: every booklet line in its file step
  byte for byte and every part in its step. A shared model's carried pages
  (`SharedPages`' PAGES and PAGE {...}) are the share's, not the booklet's:
  a save takes them off and a share works them out again. steps4's step 2,
  its one part taken off over MCP (`edit_model`) and by hand: the look gone
  with it, `undo` bringing both back with the part in step 2, redo taking
  both, saved with 2 STEP lines and opened naming nothing. Every file in
  `src/dev/fixtures/pullkept/` and the walk's Pods (as given, CRLF, tabs)
  opened, saved, opened, saved, opened and saved: the same STEP count each
  save, each look with the same parts at each open, the second and third
  saves byte for byte. A session saves only over files it wrote
  (`save_model`), so each model opened over MCP is saved under a name of
  its own first.
- `a step's name` and `stepnames probe` (APP_UX6 #9 stepnames;
  `Instructions.Step.name`, `Instructions.names_kept`, `BookletLooks`
  "name" and `name_of`, `Shell.change_look("name")`, `StepsBar.ask_step_name`,
  `BuildMode._step_name`, `Booklet.name_rect`/`name_lines`): a step named as
  Studio names one. Ways in: the timeline's Booklet row Name… (in the build
  order and the author's steps), Build › Steps › Name the step…, Shift-F2
  (beside F2, rename), and `edit_steps {"op": "name", "step": N, "name":
  "..."}` over MCP (`""` takes it off). One undo each; a worked-out model
  adopts the plan first in the same undo, as every look does. Said on the
  timeline as "Step 3 of 24 · Build the cockpit · 3 of 24 bricks" (cut
  between words at 40 characters with an ellipsis, `StepsBar.NAME_SHOWN`),
  in Build it on a line of its own at 18 pt under "Step 3 of 24"
  (`BuildSteps.caption` joins them with a line break; `page_state` "name"),
  and on the booklet page beside the number, semibold 3.6 mm, 2 mm after
  it, centred on its line, wrapped at 64 mm or the panel's room (the step's
  header grows for it; the turn sign and guides go under both). A callout
  box's own steps print no name; a sub-assembly on pages of its own does.
  Names are one line, at most 80 letters as a reader sees them
  (`BookletLooks.NAME_MOST`, TextServer's grapheme breaks: an emoji of
  several or a letter and its accents is one), each letter at most 4 marks
  and 16 code points (`MARKS_MOST`, `LETTER_MOST`: a letter of a hundred
  accents keeps four, where it was cut to nothing, sncheck N3), every
  Unicode space and line break made a space; a word of only what draws
  nothing (`SubmodelFile._shows`: zero-width spaces and joiners, direction
  marks, the byte-order mark, accents alone) is dropped, and a name of only
  those is refused, saying why (`BookletLooks.name_refused`: Name the
  step… stays up with the words under the field; over MCP the reply), no
  undo step (sncheck N2); nothing or spaces alone take the name off. A step
  of the model's that only puts on copies built where they stand has no
  step in the plan: its name is said on the first step built in it,
  before that step's own (`Step.within`, `Step.called`,
  `Instructions._names_within`: "Step 2 of 6 · Both wings on · Wing plate"
  on the timeline and its tip, in Build it, the booklet's heading and
  `edit_steps`' list "(in the wing, 1 of 2; starts the step \"Both wings
  on\")"; sncheck F8). A name edit that changes nothing, or a step edit
  refused, is no undo step. The name is a look field, so it follows the step's
  parts over step edits: on a merge the first step's wins; where a step
  that kept none of its parts joins one that kept its own, the one that
  kept them is the step, by its own name and zoom (the other's words,
  pictures and arrows kept on its page); it goes when the step loses its
  last part. A sub-model placed more than once has one set of steps, so a
  name is every copy's, and the words say so ("in each of the 2 copies of
  the wing", `BookletLooks.copies_of`). `edit_steps` names a callout's step
  with `callout_step=`, as `edit_booklet` takes one. Shared links carry it
  in the model's own lines (`SharedPages.read` names the carried steps). In
  the file: `0 !BRICKWORKS STEP_NAME words` in its step, before PAGE and
  ZOOM. Another author's lines are kept as written where they were (spaces,
  tabs, a second line in a step, read as the first: `name_more`; one after
  NOFILE; an empty last step's). An older
  build (pre261, live m276) opens a named file whole; it keeps the line in
  another author's file (written back as it was) and drops it from
  Brickworks' own on a save, as every app line it does not know. Also: a
  hand Delete that empties a step with a look undoes as "removed 1 part"
  (`Builder.extend_last` words the step before grouping it).
  `stepnames_probe` (a window; `PROBE_SIZE=1280x720`, `390x844` and
  `1024x768` for Build it alone on a phone and a tablet): signed in through
  the sign-in screen, steps4's step 3 named by Name… and typing, Return;
  the timeline's words and one undo; Shift-F2 asks again with the name;
  step 2 by `edit_steps`; saved with exactly two STEP_NAME lines more,
  opened, saved again byte for byte; step 3's booklet page read back
  (`BookletRead`) with the name beside the number and its ink in the 300
  dpi PNG; `src/dev/fixtures/stepnames/named.ldr` and `named_theirs.ldr`
  opened whole and saved with their lines; the hand Delete's undo words;
  an 80-character name cut on the timeline and wrapped on the page; Build
  it on a shared link, steps worked out and carried, the name under the
  number; then snreview's repros on `src/dev/fixtures/stepnames/` (five,
  row, theirs_odd LF and CRLF, sub; 7140-1.mpd's callout): which step keeps
  its name and zoom over moves, deletes and merges, each saved, opened and
  undone; every name line as written; `name_of`'s spaces and cut; quoted
  words; the picture's alt escaped once; the copies' words; `callout_step=`.
  Pictures in `shots/stepnames/<size>/`. `stepnames2_probe` (headless,
  `SN2_ONLY=letters,refuse,undo,sub,held`): `name_of` letter by letter
  (Zalgo, Thai tone marks, 80 letters with an emoji or accents, Devanagari,
  a Persian ZWNJ, zero-width and direction characters alone); such a name
  refused over MCP and in Name the step…, which stays up saying why; 14
  name edits (set, renamed, taken off; MCP and by hand; five, row,
  theirs_odd's two lines, a stepless file of the app's and another
  author's, sub.ldr's copies) each one undo, undone to the steps and the
  file as the plain save, redone to the edit's file; the same name again no
  undo step; sub.ldr's "Both wings on" on step 2 alone in the plan, the
  caption, Build it, the list and the booklet's headings, saved and
  opened; the first step edit of a stepless file numbering its held part
  with the 3020 before it (`AuthorSteps._held_as_filed`), undone to the
  stepless file.
- `the booklet as a web page` (pagetools): **Save as web page** in the
  booklet's bar, One long page or A page per step, Light or Dark
  (`BookletHtml`, reading the booklet's own file as `BookletRead` does;
  `Main._save_booklet_html`, `NAME_web.html` / `NAME_web.zip` with
  index.html and step-NNN.html linked Previous / Contents / Next): pictures
  on the booklet's page colour in both themes (a frozen page's own colour
  carried to its steps' cards), no script, words escaped, only data:
  pictures; written a step at a time as the booklet is read (`write`,
  `_write_zip` counting the steps first), never the whole page in memory. `booklet_html_probe` (headless `--by-hand`, and on
  the gatehouse's real booklet); `booklet_flow.mjs` downloads it on the web.
- `the booklet's own cover and colours` and `booklook probe`
  (APP_UX6 #5 booklook; `BookletSheet`'s title, subtitle, cover_line,
  cover_picture, header, footer, box_frame, box_fill, box_corners,
  number_colour, outline_colour; `PageSetupDialog`'s Page, Cover and Steps
  tabs; `Shell.page_setup`, MCP `page_setup`): Page setup… in three tabs
  so every row fits at 1280 x 720. A cover is the designer's own once any
  of its title, line under it, picture or line of words is set: the title
  fitted across the band (`Booklet._fit_line`, an ellipsis past the room),
  the BRICKWORKS badge gone and the credit line kept, their picture shown
  whole in `Booklet.cover_area` (kept as `brickworks-page-cover.jpg|png`,
  its longest side at most 1485 px, by `BookletSheet.cover_of`), and the
  title also the HTML's and the PDF's title. The header goes at the head
  of every page but the cover, the footer at the foot of every page, the
  cover's right-aligned beside the credit; parts-list pages keep room for
  it. The parts box's frame, fill and corners are the CSS's `--box-line`,
  `--box` and a `.box{border-radius:…}` rule `BookletRead` reads back for
  `BookletPdf` and `BookletPng`; the frame also rings the white boxes and
  a finished page. The step number's colour is an inline style on each
  number (callouts' too); the new parts' outline is `BookletStudio`'s ink
  `new_colour`. The file keeps them as `COVER_PICTURE`, `BOX_FRAME`,
  `BOX_FILL`, `BOX_CORNERS`, `NUMBER_COLOUR` and `OUTLINE_COLOUR` words on
  `0 !BRICKWORKS PAGE_SETUP` and one `0 !BRICKWORKS PAGE_TEXT TITLE|SUBTITLE|
  COVER_LINE|HEADER|FOOTER words` line each, the main model's alone (a
  sub-model's are read past and written back where they are). The live
  build before booklook and desktop 0.19.0 drop both lines on any save.
  A later build's words are kept and written back as they were
  (`BookletSheet.unread`: an unknown PAGE_SETUP word and the one after
  it; `unread_text`: a PAGE_TEXT of an unknown kind), and a picture they
  name is among the page's (`BookletSheet.pictures_named`), so Page
  setup keeps it. A `0 !DATA brickworks-page-*` block that a kept line
  names and the looks do not hold (a sub-model's own PICTURE) is written
  back as the file had it. Words are one line
  of at most 120 characters, cut said in the answer and the status, C0
  and C1 controls and U+2028/U+2029 made spaces. Every line these write
  goes in by `BookletLooks._put_lines`, which ends the line before with
  the file's break where the file had none at its end. Nothing set writes
  nothing new: the booklet's own HTML is byte for byte what it was. A
  style is the look: it carries every field and the cover's picture
  (`cover_file` beside `picture_file`) but the model's own
  (`BookletSheet.OWN`: title, subtitle and a later build's words), which
  it never keeps and giving it (or usual=true) never changes. Page setup…
  is the model's it opened on (`BrickWorld.generation`): it sends only the
  fields the person changed from what it showed (`_filled`), closes
  sending nothing when another model is opened or the model cleared, and
  refills every untouched field when an undo, a redo, MCP or a peer
  changes the page. `Helvetica.text_width` gives East Asian wide letters
  and emoji a whole em; `BookletPdf.missed` names the letters its type
  cannot print, said by Save as PDF; `BookletRead.title_line` escapes the
  web tab's title.
  `booklook_probe` (windowed, `gpu`): the gatehouse's booklet first as its
  own (with `--against=` a run on the commit before: its HTML the same but
  its pictures, every PNG page and every page of its PDF as `pdftoppm -r
  300` draws it the same to the pixel); the dialog's three tabs each inside
  the window; the cover by hand (title, subtitle, a four-colour picture,
  a line), number colour and outline by hand, header, footer, frame, fill
  and corners over MCP in 1 call; then off the PNG and PDF: the cover's
  words by `pdftotext` and inked where they are, its picture's JPEG
  byte-equal by `pdfimages` and its four colours where it is fitted, no
  badge; the footer on every page and the header on every page but the
  cover; every parts box's edge in the frame colour, its fill, a rounder
  corner, 0 px of the old frame or fill; every number in its colour and
  the new parts outlined in theirs with 0 px of the old orange;
  `booklet_pdf_check.py` passing; a save and reopen and one undo; a style
  kept with no title or subtitle, then given to booklet3's model (its own
  title and subtitle set first) in 2 actions: every other field and the
  picture's bytes the same, its title and subtitle unchanged and on its
  cover, not the gatehouse's. Then blreview's findings on its own files
  (`tests/fixtures/booklook`): Page setup… left open while MCP sets the
  title (refilled, a typed header kept), while the person undoes, and
  while another model is opened or the model cleared (it closes, nothing
  sent); `sub_meta.mpd`'s sub-model lines kept in it and not the
  booklet's; two CRLF files with no break at their end saved with every
  line CRLF but FLOOR's; `later_build.ldr`'s SPINE_COLOUR and BACK_COVER
  kept through a footer and usual=true; a 121-letter footer cut and said;
  U+0085/U+2028/U+2029/U+009F made spaces; usual=true keeping the title
  and subtitle; a 30-letter CJK title within its page at an em a letter and drawn
  across the cover's PNG band; Save as PDF naming the letters it cannot print; a title of "Gate
  <section> Hill" read back from the web's tab with every page; and the
  pictures kept lines name (`later_pic_steps.ldr`, `later_pic_nosteps.ldr`,
  `sub_pic.mpd`) with their lines, the same bytes, through a plain save, a
  footer and an open, the sub-model's when the main model's page is given
  another picture, and a later build's in the app's own model through Page
  setup. Its pictures are kept in `--into=`.
  `--dialog-only` with `PROBE_SIZE=1400x900` checks the tabs alone;
  `--saves-only` runs blreview's files alone.
- `mosaic` (Mosaic in the toolbar, then a picture; `src/ui/mosaic_dialog.gd`):
  a picture built two ways. **Brick Art**, the default, as a modern LEGO Art set
  builds one (`MosaicArt`, below); **Classic**, plates, flat, matched in Oklab
  with damped Floyd–Steinberg (`Mosaic`; `lay_out` with `PALETTE` lays the
  probe's gradient exactly as it always has). The dialog has the mode, panels
  across and down (down follows the crop's proportions until moved), Depth
  0–6 plates (0 is flat), the element styles (Round texture, Contour
  quarters, Smooth tiles, Accent stars, Blend colours) and, live, the result
  drawn element by element (`MosaicArt.picture_of`, `Mosaic.picture_of`) and
  what it comes to by element. Build it replaces the model, each panel its own
  sub-assembly ("Panel 1"…, the plates under them "Frame"), so the booklet
  builds a panel at a time and P lists the parts (a classic one: its plates,
  with a Pick a Brick file of them). Over the picture (APP_UX6 #10, mosaic2):
  **Crop** shows the whole picture to drag a rectangle on (a drag inside it
  moves it; Done shows the result again; Whole picture undoes it), and only
  what is inside is built, in either mode; **Colours**: All colours (Classic:
  every solid, pearl or metallic colour a 1 × 1 plate is sold in; Art: its
  own), A set's colours (type a number: its Rebrickable inventory's colours,
  through `SetInventories`), What I own (the colours the person owns this
  mode's own parts in, from My collection, with "you have N of the M" under
  it; not offered with nothing owned), every stud of the result one of them
  (Art: base and risers may fall back where no plate is made in one; with no
  round or square tile made in any it says so and keeps its own); Classic's
  **Mixed plate sizes** (on) lays each run of one colour in the largest plate
  it fills, up to 8 × 8, only plates LEGO sells in that colour
  (`Mosaic.merge`), the same picture stud for stud. Design with Claude's
  brief carries the crop and the colours. While a crop is dragged only its
  frame moves; what it comes to is said once the drag ends (said at each move,
  the lines under the picture changed in number and the picture moved under
  the pointer). Colours no 1 × 1 plate is made in lay the Classic in all of
  them and say so; a larger plate the web could not fetch goes down as
  1 × 1s. Every word the dialog shows has its German, French and Spanish
  entry; the Art's counts are joined by " · " so each is found ("%s round
  tiles"). `mosaic_probe`'s mosaic2 part proves each: a red-framed picture
  cropped by a drag on the dialog (every stud from inside, 0 red), each choice
  of colours in each mode on the car photo (set 31197, a made-up collection),
  the car's plate count cut by 30% or more with the same stud for stud, Build
  it's plates against the Pick a Brick file, colours no plate is made in, and
  every word it showed in de, fr and es. `mosaic_window_probe` (windowed, at
  1280x720 and by PROBE_SIZE=1400x900) does it as a person in the app: the
  sign-in screen first and a throwaway account signed in (needs .env), the car
  picked, Crop and a drag, A set's colours by the keys and 31197 typed,
  Classic, Build it, P and its Pick a Brick button, the dialog inside the
  window at each; pictures in --shots=DIR (not --out, which the app reads
  as an export).
- `LEGO Art layout` (`src/assembly/mosaic_art.gd`): `analyse` reads a picture
  into a `Plan` — per stud a style, a relief and an accent flag — and `lay`
  turns any plan into parts, which is the entry point for the assistant
  composing one itself. Flat areas: in courses like brickwork, 2 × 4 tiles all
  running across, two rows a course, joints two studs along course to course,
  1 × 4 down to 1 × 1 by row where a course breaks (`_courses`; a greedy mix of
  sizes read as noise across a sky); texture:
  98138 round tiles; diagonal contours: 25269 quarter circles turned so the
  curve faces across the edge (only where what the cut corner shows is the far
  side's colour); stars: round tiles in trans-clear, glow or metallic a plate
  proud (round plates, stud proud, when flat), each alone on a calm sky: the
  glow round it is taken back to the sky's colour (`_calm`) rather than
  dithered into a cross of grey rounds; what stands out from the
  border's colour raised on merged plates with 54200 cheese slopes on the way
  down. Each element's colour only from colours that part is made in
  (`never_made_in`), matched with hue weighed 1.5 times lightness
  (`MosaicArt.gap`) after the picture's shadows are taken to LEGO Black
  (`black_point`): without them a night sky came out half Dark Brown and a
  star's halo Reddish Brown. 16 × 16 plates (91405) joined underneath by 2 × 4s across
  every seam and one under each outside edge, so the checker calls it one
  buildable piece. `mosaic_probe` proves it on a synthetic galaxy (stars as
  accent round tiles a plate proud with no halo, the sky's tiles all one way,
  the core raised to the depth, quarter
  circles on the arms' edges, one piece, nine pieces without the frame, the
  parts list part for part, the booklet nine panels) and a flat red picture
  (2 × 4 tiles in staggered courses, under a third the classic count), the switches (depth 0 flat,
  styles off unused), the turn tables against the meshes, and that the classic
  mosaic lays the probe's gradient exactly as it did. Renders of the galaxy:
  `shots/art/`.
- `LEGO Art plans` (`src/assembly/art_plan.gd`): what a LEGO Art designer
  decides, as a small JSON plan the engine keeps to (`MosaicArt.Guide`):
  panels and crop; regions over the picture (`everything`, a polygon, an
  ellipse whose radii are fractions of the width so a circle is round, or a
  rect), each changing only what it says — texture (round, smooth, or as the
  picture reads), relief in plates, whether contours run there, whether its
  points of light are stars and in what finish, or one colour for all of it;
  single stars put by hand (`points`, 1 x 1 round tiles, or with `size` 2 a
  14769 2 x 2 round tile on four studs for the brightest, the three it covers
  `Style.COVERED`); a palette; the panels' colour; and an
  SVG drawn by Claude when there is no picture (`Image.load_svg_from_string`,
  eight pixels a stud, over the panels' colour so a drawing with no
  background is no holes). Coordinates are fractions of the picture after
  the crop, 0 to 1 from the top left, so a plan survives the panel count
  changing. Wherever it says nothing the engine reads the picture as before,
  and `MosaicArt.make` is unchanged as the default. `ArtPlan.parse` is the
  edge: every field checked, every fault named at once ("regions[0].relief is
  9; it must be from 0 to 6", "\"height\" is not something a region says"),
  unknown keys refused rather than ignored. `ArtPlan.schemas()` is the tool
  definition, beside the reader, and the probe holds the two to the same
  fields.
- `LEGO Art designed by Claude`: two tools in the assistant's list, so the
  in-app loop, Claude Code on the person's plan (My Claude) and a session
  over MCP or the connector all have them: `make_art` (a plan in, laid in
  place of the model as the dialog's Build does, answered with the picture
  face on and its parts by element, so the designer can look and plan again)
  — then a look-and-revise pass, as the 3D designer's critique: the answer is
  the picture face on (rendered where there is a renderer, from the
  `ModelShot` view "face": straight down, the picture's top edge at the top
  — "top" shows a picture laid flat turned half round, and the first rerun
  was shown it upside down — else `MosaicArt.picture_of`),
  `ArtPlan.measured` (how much of the frame the raised subject spans — not
  "what is not plain", which a dithered sky made 100% every time — and how
  much is plain background, the colours on the face,
  the largest one-colour patch outside the background, the stars by size and
  finish, the relief and whether the edge is flat), `ArtPlan.CRITIQUE` (fills
  the frame? soft gradients over three or four related colours? stars of varied
  size and brightness? a harmonious palette? subject raised, background
  flat?), `ArtPlan.REFERENCE` (what makes 31212 work: the galaxy edge to
  edge, arms as soft tonal gradients of blues and whites, a warm raised core,
  a sky dense with small stars of varied size; also in the rules), and
  `ArtPlan.next_step`: revise once, twice at most, then stop. Laid again under
  the same name is a revision; another name is a first look —
  and `look_at_picture` (the person's picture — the one chosen for the mosaic,
  or the first reference — for a session that is given a sentence, not the
  picture). The rules say a picture to hang up is make_art, not
  submit_design. In the mosaic dialog, under the Art switches, a brief field
  and **Design with Claude**: the dialog closes, the assistant column opens and
  the chat panel sends `MosaicDialog.art_brief` ("Make the picture I chose
  into Brick Art with make_art: look_at_picture first…" and what was
  typed) as if typed (`ChatPanel.ask`), so it runs on the person's key or
  their own Claude exactly as a design does, and with neither says what is
  needed. However it is laid, `main._art_laid` frames it, checks it on a
  worker and says "one piece" in the status line, and publishes
  `brickworksState.art` (parts, panels, pieces, ok).
- `a render seen as it is drawn` (uxfixO 12-10, uxaudit7 #4): Render pressed
  while the draft is still being drawn lets the draft finish and show (its set
  up model is the render's: cancelled, the corner shop's was set up twice, the
  panel black throughout), then each frame of a picture in one piece is shown
  as it lands (`StudioRender.frame_landed`: the 8-bit picture of the frames so
  far, on the card as an AtlasTexture of `_out`, never read back;
  `RenderDialog.frames_shown`). "As in the window" (`view` "current") with
  the whole model in the window (`StudioRender.sight_of`, `wholly_seen`) keeps
  the window's direction and refits the model to the picture's shape
  (`_fit`): a phone's tall view drew the shop a third of a 16:9 picture's
  width. A close-up, or a saved view, is drawn as framed. Check: uxfixo_probe
  (frames shown 2 or more, the shop 60% of the picture or more; at 390x844).
- `photo-real render` (File, Render…, and the toolbar's camera;
  `src/ui/render_dialog.gd`): a picture or a turntable of the model worth
  keeping, Studio's Eyesight and Mecabricks' Workshop being the bar. The panel's
  picture is a Quick draft drawn again a moment after any choice changes, so
  the framing, backdrop, light and lens are seen before Render is pressed.
  Until the first draft lands (the renderer setting the model up on its own
  stage: seconds on the corner shop or Orthanc) it shows the studio's own view
  of the model from where the draft will look (`RenderDialog._show_studio_view`,
  a viewport on the window's world drawn once from `StudioRender.aim`; nothing
  read back), never an empty card, and says "Setting up the model" while the
  stage is not the model (`StudioRender.staged_for`); the page's
  `brickworksRender.preview` says "view", "drawn" or "" (reds17). Check:
  hero_probe's corner shop section, render_flow's first step (the preview
  never empty after the first second, its pixels not one colour).
  Choices: Quick, Good or Best; the look, As in the window or Product (see
  `product look`); 720p, 1080p, 4K, a square or a custom size;
  a white, gradient, grey, dark or coloured sweep, or none (transparent, the
  contact shadow kept as a shadow on nothing; `RenderSettings.BACKDROPS`, the
  same names render_model takes); the window's three lights or one of
  three Poly Haven HDRIs (`assets/hdri/`, CC0, docs/ATTRIBUTION.md), turned
  round by "Light from"; the contact shadow; the view looked at or six
  presets; a full-frame focal length; f-stop and focus (Best); Best's frames;
  a turntable's 24-72 frames; Animation, one of the model's motions or
  All, in order (`Motions.in_order`), its camera As I see it (as the
  picture is) or Framed on what moves (`RenderSettings.on_what_moves`: the
  camera fitted to the corners of every moving part in every frame,
  `MotionRender.swept`, `StudioRender._fit_points`, the set still laid
  under the model and the sweep). Animation is `MotionRender`, the one path
  the Motions panel's Render animation (`PosePanel.render_poses`) and
  render_motion take: the frames played through Grab (`frames_of`; a
  sequence kept motion by motion and taken back with
  `Builder.take_back_to`, redo kept) and the files named after the model
  and the motion, numbered when taken (`RenderOutput.begin_animation`,
  "main Open the doors 2.webp"). Done, a picture downloads (browser) or is
  written to Downloads (desktop, "Show in folder"); a turntable is an
  animated WebP (`src/render/animated_webp.gd`, stills from
  `save_webp_to_buffer` put in the animated container by hand), and on the
  desktop also its frames as PNGs and, where `ffmpeg` is found
  (`RenderOutput.ffmpeg`, PATH and the Homebrew and usual places), an MP4.
  Cancel or Escape stops it. The page publishes `window.brickworksRender`
  (state, progress, what was downloaded, and the render's longest frame and
  what it was doing then, `StudioRender.worst_step`) for a browser check.
  While it is open a veil covers the window and the window's own model is
  not drawn (`disable_3d`, put back as Main would have it on Close). Before
  it is first opened, the first time nobody has touched the window for 3 s
  and nothing on it has been drawn for as long, and never while nobody can
  see it, the panel has its renderer made ready (`_warm_when_idle`,
  `StudioRender.warm_up`), each step waiting while anyone is using the window
  or anything else wants a frame of it (FrameBudget's look, a picture of the
  bin): its set, eight pixels square, is then drawn alone, off screen, in a
  draw forced with the window's viewport left out (`StudioRender._draw_alone`),
  not in frames of the window. Each step was one, the whole model again, 1 to
  5 s a frame over Orthanc in software (2026-10-19): `render_probe.gd --
  --first-open` counts the window's frames while it is made ready (at most
  one, for the set's nodes laid out; 7 before). Not in a probe that does not
  ask (`RenderDialog.warms_when_idle`), as IdleDraw leaves a probe be:
  idle_probe counted them as 9 frames drawn in 5 s standing still.
- `building video` (Render's Building and Render building, render_model
  `kind=build seconds=`; `src/render/build_render.gd`, APP_UX3 gap 5): the
  model built up as Studio's building animation, over 10, 20, 30 or 60 s. The
  order is the timeline's (`Instructions.plan_paced`, the author's steps
  where the model has them), each step an equal share of four fifths of the
  length, its parts coming down into place one after another from a quarter
  of the model's height above (at least 48 LDU), all down before the next
  step; the last fifth the finished model. The camera turns 4.5° a second
  and ends on the view chosen, and follows the build (video2, APP_UX6 gap
  12): each frame is fitted close to every part of the steps begun so far,
  where they stand, as the model is turned then (`BuildRender.framed_at`,
  `StudioRender._follow`), eased over about the time a part takes to come
  down (twice a running mean, `BuildRender._eased`), so a first step of one
  plate fills the picture; until the first part is down it is framed from
  where that part begins too, so the first frame (all a GIF shows where it
  does not play) is a part coming down, not its shadow; once the model is
  finished the camera settles,
  over about a second, into the view chosen as a picture frames it (a view
  not fitted, As I see it or a saved view, is the person's own framing), so
  the last frame is the picture's. The lights' shadows reach as far as each
  frame's camera needs. Drawn through
  `StudioRender.animate` (a part not yet arrived drawn at no size,
  `BuildRender.AWAY`; only the parts that change a frame are moved), with
  the contact shadow off (it is the finished model's), kept as a turntable
  is (`RenderOutput.begin_turntable(..., "_building")`: WebP, PNG frames, MP4).
  Return in Render renders the kind whose choices were touched last, its
  button drawn strong (`RenderDialog._make_default`): Render, a length,
  Return is three actions. The panel plays back at most 48 of its frames at
  12 a second. Proof: `tools/probe.sh buildvideo [OUT]` (`cli:buildvideo
  probe`) watches the render's own stage each frame (`staged_transform`):
  every frame the first so many of the order Timeline itself shows, the
  first frame one part, the last all 61 of the car at home and the same as a
  picture with the same choices (0.00 levels apart); 480 frames, WebP, PNGs
  and a 20 s MP4; render_model build in one call and its job, 90 s refused
  at once; and every file in the run's own data, not the system's Downloads.
  A held run (`Outside.held`: a script, `BRICKWORKS_OPEN_NOTHING`, or
  `CLAUDECODE`, an app started from a Claude Code session as appux3's MCP
  walk did) writes every file into `user://downloads` (`Download.downloads`).
- `product look` (`RenderSettings.look` "product"; Render's Look, render_model's
  `look=product`, with `backdrop` and `depth_of_field`; docs/RENDERING.md):
  the render's copy of the model drawn in the `plastic_product*` shaders
  (`BrickWorld.product`, `PRODUCT_SHADERS`; `PLASTIC_PRODUCT` in
  `plastic_body.gdshaderinc`: a clear coat over the plastic, edges of the
  part's body box and studs' top rims rounded by a bent normal (`bevelled`,
  `stud_rim`), at Best where nothing traces rays the LEGO logo raised on
  every stud's top as the tracer draws it (`stud_logo` under the uniform
  `stud_logos`, set by `StudioRender._raster_logos`; photoreal27,
  docs/RENDERING.md 5ab; Quick and Good draw plain studs; render_probe's
  "Best's raster raises the stud logos, Good's does not"), chrome and metal
  reflecting the studio's sky; clear parts in
  two passes, `plastic_product_glass` multiplying what is behind by what
  each surface lets through, every surface, so a clear part's own walls and
  tubes and the clear parts behind it show, then the reflections added on
  top; on nothing, the None backdrop, blended as the window's glass,
  `over_nothing`), a key, fill and rim (`StudioRender.PRODUCT_RIG`) over the
  softbox HDRI on the desktop with its room flagged down to
  `PRODUCT_ROOM` (`studio_sky.gdshader`: black stays black, the softboxes
  still give every highlight), Filmic graded by `PRODUCT_WHITE`,
  `_SATURATION`, `_CONTRAST` and `_EXPOSURE`, a key shadow biased past its
  soft filter (no hatching at Good), the meter blind to the look's glass,
  and the sweep's fall of light (`studio_backdrop.gdshader` `fall`, `pool`)
  for the gradient and dark backdrops. Check: `tools/probe.sh
  product_render_probe` (GPU, Forward+; it SKIPs, which fails, on another
  renderer) prints 18 ok lines: every batch of the render's copy in a
  product shader and none of the window's, Filmic, a picture that differs
  from the window's look, white corners above 0.85, the gradient at least
  0.1 darker in its corners than under the model, dark corners below 0.12,
  depth of field at f/2 losing detail (at Best's own samples, measured on
  4 x 4 blocks so a traced picture's grain is not read as detail), the
  window's own GPU time per frame
  (median of 120) within 10% + 0.3 ms of before, its environment as it was;
  then sixteen colour swatches at Good, each lit face's CIEDE2000 from
  LDConfig printed: black's bricks' mean lightness under 0.19 (0.218 before
  render342), dark bluish grey within 6, red, yellow, blue, green, white
  and tan within 5 on average, the clear colours within 4.5 (4.11 at
  render342, 2.76 at render353), and a light grey face's grain under 0.012
  (0.038 hatched); then a wall of trans-clear 1 x 4s in front of a
  trans-red one: the clear wall's face red by at least 0.25 (r - (g+b)/2;
  0.00 before render353, the red wall not there behind it, 0.34 after),
  and the same drawn on nothing glass, alpha over 0.3 and lightness over
  0.35 (black before, 1.00 and 0.16); pictures in `shots/render/product_*`,
  `product_swatches.png` the swatches, `product_glass*.png` the walls.
  Best path traced on a backdrop (photoreal2, docs/RENDERING.md 5f) is
  staged as a product photograph: on a light backdrop in the studio a light
  tent (white walls at `TENT_FILL`, a panel overhead, a soft key the
  light's turn moves, `TENT_KEY`), the backdrop drawn at its own colour
  with the model's shadow on it (the shadow catcher), a white card where the
  model stands metered `PHOTO_EV` over the paper's own light, and a
  camera's response: saturation in linear light (`PHOTO_LINEAR_SATURATION`,
  cut per pixel where its dimmest channel would pass 0, `camera_saturated`,
  so a colour at the gamut's edge keeps its hue: photoreal67, 5bp)
  and `camera_curve`'s wide shoulder, which bends a colour's level and keeps
  its hue (photoreal66, docs/RENDERING.md 5bo: a lit yellow stays LDraw's
  yellow, not lemon; a grey or white is drawn exactly as before; each
  colour's lit faces against colors.json in
  `bench/results/photoreal66-2026-12-03/hue66.txt`). Clear parts absorb by
  depth as two bands (`glass_kept`, photoreal67: trans yellow keeps its hue
  through a solid plate, not amber), and light that bounces off a colour
  and meets the same colour again takes it as two bands half way
  (`met_again`: a yellow bed's inside stays yellow, not orange; a grey, and
  any colour's brightest and dimmest channels, are drawn as before; faces in
  `bench/results/photoreal67-2026-12-04/hue67.txt`).
  The plastic is gloss as ABS is (photoreal3, docs/RENDERING.md 5g): one
  sharp coat at index 1.55 (`ABS_F0`) over the colour, stud tops satin, a
  slope's grain small round bumps that glint, each stud a hair off true;
  the tent has two soft boxes behind the model (`TENT_BOX`, `tent_box`) for
  it to mirror, and a panel 60 degrees across (`TENT_TOP`); red, green, blue
  and black take albedos fitted to the photographs (`PathTracer.
  PRODUCT_ALBEDO`); the denoise is guided by the first hit's normal and
  albedo (`guide`, binding 10 and 2); a stud's logo reads across the part
  (along its z); in a photographed place what the model mirrors past the
  backdrop's floor is the place, not the sweep's rise. Check: `tools/probe.sh
  photoreal_probe`, then `python3 tools/bench/photoreal.py colour TAG` and
  `gloss TAG` from the same tree: tent faces within ΔE2000 5, the stud rims
  and logo flanks lighter than the face in the pictures.
  In a browser: `cli:product look in a browser`.
  A model: `tools/probe.sh render_probe -- --model=models/sports_car.ldr
  --look=product --gradient=1 --backdrop=#f5f6f8 --quality=best
  --size=1280x720 --picture=OUT.png`. Over MCP: render_model with
  look=product (mcp_sync_probe keeps tools/mcp_tools.json in step).
- `staged product photographs` (`RenderSettings.stage`, Render's choice under
  Background, `StudioRender.STAGES`; photoreal7, docs/RENDERING.md 5k): at
  Best in the Product look, the model stands on white, paper, a desk, a
  wooden table, a leather desk pad or terrazzo, lit as a photograph is: a
  key near the model (`STAGE_KEY_RISE`, `_FAR`, `_SIZE`, `_SHARE`;
  path_tracer.glsl `near`, `near_light`, falling off with the square of
  the distance and across the box's face); on a table under the studio's
  light (photoreal44, docs/RENDERING.md 5at, `_keyed_table`) the lights
  turned so the key stands `STAGE_KEY_TURN` (-120 degrees) round from the
  camera, behind the model on its left, and 10 degrees across
  (`STAGE_KEY_SIZE`), so the one shadow falls into the picture sharp at
  the model, a quarter as bright as elsewhere (`KEYED_TABLE_KEY_SHARE`
  0.5 against `STAGE_KEY_SHARE` 2; photoreal58, docs/RENDERING.md 5bh;
  a sixth was judged no better, photoreal71, 5bt) so
  the room fills the white faces the camera sees, as a photographer's
  reflector does (photoreal58's `white58_w1.txt`: white's middle band
  Oklab L against the photograph's); elsewhere the rig's turn and
  `SOFT_KEY_SIZE`. Check:
  `tools/probe.sh source_probe` (the key's turn on each table) and
  photoreal44's stage pools; the surface lit rather than a
  shadow catcher (white keeps the catcher), its grain a Poly Haven tile
  (`assets/surfaces/*.webp`, binding 11 `surface_map`, at its real size in
  LDU, its displacement in alpha tilting the floor's normal by
  `stage_relief`, STAGES' depth), a table's floor running on behind the
  model (traced only), and past its far edge the room (the lighting's HDRI
  or the window's).
  The white card where the model stands is metered for exposure as before
  and its colour read (`_floor_colour`) for a white balance
  (`balance`, `PRODUCT_BALANCE` 1); on a table keyed from behind
  (photoreal45, docs/RENDERING.md 5au) the balance is instead the colour of
  the model drawn as a grey card in the second metering round
  (path_tracer.glsl `look.w` -2, every part grey at its own lightness;
  `_model_colour`, each pixel's colour over its luminance averaged; a
  camera's auto exposure and white balance over the whole first look was
  judged worse and moved reds past their photographs, photoreal72, 5bu; no
  meter, shoulder or S brings the whites to their photographs without pushing
  reds and darks past theirs, the gap being where the light falls,
  photoreal73, 5bv). Check:
  photoreal45's `measure45.py` (white's lit faces Oklab C on the studio's
  tables 0.038-0.047, round 44's 0.051-0.061) and `bytes_g3.txt` (paper,
  daylight and the bench byte for byte round 44's); `tone` (`PRODUCT_TONE` 0.5) bends the
  encoded picture by a camera's S in the resolve (`camera_tone`), both on
  every photographic product picture, staged or not. With no stage and tone
  and balance 0 every buffer field is zero or one and no random number is
  drawn, so a render is pixel-identical to before (photoreal_probe
  --without=tone,balance against photoreal6's). The tile is an Image import read on
  a worker (`_read_surfaces`), never in a frame. Choosing a stage puts its
  colour on the backdrop; Seamless backdrop again gives back the background
  had before (`_before_stage`). Over MCP, render_model and render_queue take
  `stage` (`RenderSettings.use_stage`: none or a STAGES key; its colour
  unless `backdrop` is given; refused with backdrop none). The web export
  leaves `assets/surfaces/` out; Compatibility and the web draw the stage's
  colour alone. Check: `tools/probe.sh photoreal_probe -- --tag=T
  --shots=FILE` with shots naming `stage` (and `key_rise`, `key_far`,
  `key_share`, `tone`, `balance`): each path traced; `--stage=none`
  draws a shot unstaged, and its picture must equal photoreal6's of the
  same shot byte for byte; `--keys=R:F:S,..` with `--turns` draws the
  key's sweep that `tools/photoreal/fit_light.py DRAWN --shots FILE` scores
  against each photograph. Every run but `--car` first prints five ok lines
  for a stage asked by name (`_stage_asked`: wood's colour, a backdrop asked
  beside it kept, none, refused with backdrop none and with a name it lacks).
- `no two parts alike` (`RenderSettings.batch`, `handling`, `studs`, `play`;
  `StudioRender.PRODUCT_BATCH`, `_HANDLING`, `_STUDS`, `_PLAY`; photoreal8,
  docs/RENDERING.md 5l): at Best in the Product look, path traced, each part
  of a model is drawn its own, as a real model's are, and only in the
  picture: the model and its file are never changed, and each part's
  variation is seeded by its place (`PathTracer._part_key`), so a model
  renders the same every time. **batch** (path_tracer.glsl `batch_of`): its
  colour turned in Oklab, hue, chroma and light, each by a bell of its own,
  as far as photographs of modern sets measure (12-12 photoreal9,
  docs/RENDERING.md 5bx): light only on dark greys (up to 2.7%), hue up to
  1.3 degrees, chroma up to 2.7%, a grey's tint 0.0007. Plastic played with
  (`RenderSettings.plastic` "played", the scene's `variety.w`) keeps
  photoreal8's old-set bell, byte for byte: `photoreal_probe` draws the
  bench's three played sets as pre261 did and its new-plastic shots with
  the measured bell. Check: Lambing
  Time's v37 Hero (`render_probe --hero=light --size=3840x2160`) keeps the
  crown's column spread near the batch-off render's (ideas17's patchy.py:
  3.37 levels against 3.10 off, 6.12 with photoreal8's bell), and its
  columns read one grey, not warm and cool.
  **studs**: each stud's logo its own depth and softness, some with grime
  where the letters meet the top, and each stud's top its own sheen (the
  instance's fourth word, `info.w`, carries the amount to the closest hit's
  `stud_logo`). **play** (`PathTracer._seated`): photoreal4's seating as
  a real brick's play lets it sit, its turn about the vertical
  `PLAY_TURN` of the seating's and its slide across `PLAY_SHIFT` times.
  **handling** (`handled_of`, `print_of`): a part's polish its own, dulled
  and scuffed the more it was handled, a fingertip's print on the most
  handled; 0 unless asked. With all four 0 every new buffer field is zero and
  no new random number is drawn. Compatibility and the web draw none of
  them. Check: `tools/probe.sh photoreal_probe -- --tag=T
  --without=batch,handling,studs,play` draws photoreal7's pictures byte for
  byte (10 of 10 against `--tag` drawn at d52d92f0a); `--shots=FILE` with
  `batch`, `handling`, `studs` or `play` per shot draws one lever alone;
  `python3 tools/bench/photoreal.py colour T` keeps the tent's faces within
  ΔE2000 5; between two parts of one colour on the sets the render's
  CIEDE2000 stays no more than the photographs' (6657's reds 2.4 against
  4.2).
- `where hands leave their marks` (`RenderSettings.rubbed`,
  `StudioRender.PRODUCT_RUBBED`; photoreal9, docs/RENDERING.md 5m): at Best
  in the Product look, path traced, a part's handled wear gathered where
  hands and stacking touch it (path_tracer.glsl `gathered_wear`): patchy
  matt scuffs within half a millimetre of the body's edges, most near its
  top, hairline scratches across them, each stud's top rim rubbed and its
  wall streaked, dust at each stud's foot; each part its own, seeded by its
  place, the model never changed. 0 unless asked: judged within the noise
  in four pools. It is drawn by the shader's "marks" version
  (`#[versions]` in path_tracer.glsl; `PathTracer.marked`, `_make_marked`
  builds that pipeline the first time a picture asks), so a picture without
  it is drawn by the "plain" version, photoreal8's code. Compatibility and
  the web draw none of it. Check: `tools/probe.sh photoreal_probe --
  --tag=T --without=rubbed` draws photoreal8's pictures byte for byte (20
  of 20, both seeds, beside its kept draws), and `--shots=FILE` with
  `rubbed` 1 per shot draws the wear; `python3 tools/bench/photoreal.py
  colour T` keeps the tent's faces within ΔE2000 5 with it on. The bench's
  6660 (tools/photoreal/models/set_6660.mpd) seats its driver in the car
  base's 2 x 2 open centre, his cap under the roof's glass.
- `the stage matched to the photographs` (`RenderSettings.table`, `table_light`,
  `fill`; `StudioRender.PRODUCT_TABLE`, `_TABLE_LIGHT`, `_FILL`; photoreal10,
  docs/RENDERING.md 5n): at Best in the Product look, path traced on a
  backdrop, the stage each photograph shows, matched by measure: the
  table's own relief and colour (`surface` 1 a desk's laminate and blotches,
  2 a leather pad's domed cells and creases, 3 a stone counter's grains and
  mottle; path_tracer.glsl `table_height`, `table_normal`, `table_paper`;
  the relief is in the denoiser's guide, so it is kept), the light falling
  off across it from a lamp that stands near (`table_light` model radii
  toward the staged key; `table_falloff`), and the shade tinted towards
  daylight's fill by as much of the light as the model keeps from it
  (`fill`; `shadow_marked`), so the open floor stays the backdrop's colour.
  Each 0 unless asked; drawn by the shader's "marks" version, so a picture
  without them is drawn by "plain", photoreal9's code. The bench's shots
  (tools/photoreal/shots.json) keep the tables on black_2x4, grey_1x3 and
  green_plate_macro (judged: the close-ups 0.38 to 0.49). Check:
  `tools/probe.sh photoreal_probe -- --tag=T --shots=FILE` with photoreal9's
  shots file (`git show fea8a984b:tools/photoreal/shots.json`) draws
  photoreal9's pictures byte for byte (10 of 10), the bench's own shots
  draw the three tables, and `fill` per shot tints the shade; the
  photographs' measures (`python3 tools/photoreal/stage_measure.py
  shots/photoreal/T --frame-fix`) put each table's spread and the desk's
  fall within 20% of the photograph's, and the white sets' shade within
  1 b*.
- `moulded edges` (`RenderSettings.edge`, `StudioRender.PRODUCT_EDGE`;
  photoreal13, docs/RENDERING.md 5q): at Best in the Product look, path
  traced, each edge's rounding (path_tracer.glsl `edge_round`, read by
  `bevelled`) strays along it, each part its own way by its place
  (`part_key`), with a nick here and there where the line of light breaks,
  and a slope's face is rounded into the part's ends. On unless asked off
  (1): the solo judge called the renders photographs 16 times of 80 against
  11 with it off, in one pool at one moment. The amount goes to the card in
  each part's `info.w`, the byte above studs' (`PathTracer.edge`, in
  hundredths). Check: `tools/probe.sh photoreal_probe -- --tag=T
  --without=edge` draws photoreal10's pictures (within the pass split's 4
  levels), and without `--without` red_slope_2x4's slope ends catch a line
  of light; the car at Best stays within 25% of its time without it.
- `high-key exposure on white` (`RenderSettings.high_key`,
  `StudioRender.PRODUCT_HIGH_KEY` 0.5, `_meter_card`; photoreal30,
  docs/RENDERING.md 5ae): at Best in the Product look on a paper backdrop
  (`PAPER_WHITE` or lighter: white, the paper), the white card where the
  model stands is metered half a stop brighter than `PHOTO_EV`, as a
  product photograph on white is exposed high-key, so a white part's lit
  side is nearly the paper's white (6660's door 227 of 255 for 215). On a
  coloured backdrop (a table, a desk) the card is kept as metered: there it
  greyed the black 2x4 on leather. A number asked for wins on either. The
  same file's `RenderSettings.clearance` (`PathTracer.clearance`,
  `_narrower`, `PRODUCT_CLEARANCE` 0) draws each part that many LDU under
  its grid across, only when asked. Check: `tools/probe.sh photoreal_probe
  -- --tag=T` draws set_6660's white parts lighter than `--without=high_key`
  does and black_2x4 byte for byte the same either way.
- `plastic new or played with` (`RenderSettings.plastic`, `PLASTICS`;
  `StudioRender.PLAYED_AGE`, `_HANDLING`, `_DUST`, `_SEATING`, `_plastic`;
  photoreal26, docs/RENDERING.md 5aa): Render's Plastic row under Look, New
  unless a person picks Played with, kept in a preset. Played with draws
  photoreal25's wear and age in place of the new plastic's (at Best in the
  Product look): whites and greys yellowed, each part its own amount, dust
  on the tops, handling and seating. An age, dust, handling or seating asked
  for by number still wins. Its words are de/fr/es with msgctxt "plastic"
  (New is "Neuf" as plastic, "Nouveau" as a file). Where Best is not path
  traced (a browser, the simpler graphics mode, a card that traces no rays,
  a picture on nothing) Best's raster frames draw it (photoreal27,
  docs/RENDERING.md 5ab): `StudioRender._raster_wear` gives the same
  numbers to `plastic_body.gdshaderinc`'s `wear_age`, `wear_dust`,
  `wear_handling` (yellowing, a dust film, handled gloss, finger marks,
  scratches, scuffed edges) and seats each part by `PathTracer.seat`; New's
  bytes are as before. The note says nothing of path tracing. Check:
  `render_probe` (dialog: Plastic is New unless picked; Played with draws
  the plastic played with, and says so; the note says nothing of path
  tracing; de/fr/es: the Played with note in its words; New again; played:
  New's raster draws none of the wear, Played with's the tracer's numbers,
  the pale grey yellows, each part seated its own way, New again draws as
  it did); `tools/probe.sh photoreal_probe -- --shots=FILE` with
  `"plastic": "played"` on every shot draws photoreal25's wear (age 1,
  handling 1, dust 0.4, seating 2.5: cream whites, see bench/results/
  photoreal26-2026-11-26/sheets/worn_new_vs_played.jpg); with none, the ten
  shots and the car byte for byte as photoreal25's src0. Played with also
  carries a shelf's dust (photoreal33, docs/RENDERING.md 5ah; path_tracer.glsl
  `mote_at`, `mote_amount`): sharp pale and dark specks on every level face
  and a clear part's skin, fewer on the sides, each part its own, as many as
  the dust times the age squared (none on New). Check: set_6660 at Best
  (`photoreal_probe -- --shots=tools/photoreal/shots.json --only=set_6660`)
  shows specks on its red hood and windscreen at 2x; set_6512 (age 0) draws
  byte for byte as before. The dark grit lies where a part is not wiped
  (photoreal57, docs/RENDERING.md 5bg; `crevice_of`, `GRIT_OPEN`,
  `GRIT_GATHER`, `CREVICE`): in the joint along a side's foot and the ring
  round each stud's foot it is twice as thick and all dark; an open face
  keeps a fifth of its grit and the rest is wiped off, its pale fluff round
  56's, one speck in two (photoreal58, judged in photoreal59,
  docs/RENDERING.md 5bh: turning the lost grit to fluff made paper 6532's
  black tyres read as fireflies).
  Check: wood 6660 at Best on the table at 1024 wide shows about a fifth of
  round 56's dark points on the cab's open white door, and dark specks
  round the studs' feet (`dirtmeasure57.py` in
  bench/results/photoreal57-2026-12-01/scripts); paper 6532's tyres no more
  pale specks than round 56's (`speck59.py` in
  bench/results/photoreal59-2026-12-03/scripts: about 5 a 10,000 dark
  pixels over 8 draws, where round 57's fluff drew 8). Between the specks
  lies a fine dust (photoreal62, docs/RENDERING.md 5bk; `fine_dust_at`,
  `FINE_SHARE`, `FINE_SIDES`, `FINE_COVER`): many dim pale flecks in their
  own grid, on the sides nearly as on the tops, drawn only where no speck
  is. Check: the bench's 6660 black tyres at Best over draws 41-48 show
  about 50-60 flecks a 10,000 tyre pixels at 17-19 levels over the black at
  the median, round 59's 13-14 (`meas62.py` in
  bench/results/photoreal62-2026-12-03/scripts); New plastic, the window
  look and the desk byte for byte as round 59's (`bytes62.sh`).
- `hero picture` (`RenderDialog.hero`, `_pick_hero`, `hero_picture`,
  `hero_drawn`; `RenderSettings.use_hero`, `hero_backdrop`, `HERO_*`,
  `framing`; `StudioRender._fit_points`'s fill; `Main.hero_of_model`,
  `draw_hero`; `SharePanel._use_hero`, `_show_hero`, `_covered`; heroshot,
  beatall AHEAD #7): Render's Hero, first among Picture's choices (none for
  a turntable, an animation or a building), its backdrops Light (white
  paper: judged blind it beat today's Best, where the gradient sweep lost),
  Dark (the dark sweep's pool) and Clear (transparent, its
  contact shadow kept) beside it. One press sets Best, Product, New plastic,
  the three-quarter view, 70 mm, framing 0.70, studio light, no stage, no
  depth of field, 4K (1080p in a browser), shows them in the choices below,
  and draws; the picture is held for Save. A Hero drawn (here or by Share)
  is the model's until its next edit (`BrickWorld.model_revision`) or
  another model: Share's link and card use it (an opaque PNG cut to the
  card's 1200x630, its thumb from it, no CardPhoto after); with none, Share
  offers Use a Hero picture, which draws one at 1920x1008 there. Where its
  frames are lit from the sky (a browser's Best), they are metered once on the
  first four (`StudioRender.METER_AFTER`, `_lift_for`, the resolve shader's
  `lift`) and every frame shown after is at that lift, the draft up till then,
  so the picture never gets worse as it draws (uxaudit9 #4; render_flow reads
  the preview's backdrop 20 s in against its draft's). Check:
  `tools/probe.sh hero_probe -- --pictures=DIR` (41 checks: the section, the
  press and every choice, 3840x2160 drawn, Save the primary, the model's
  span under 70% and roomier than FILL's, Share with and without a Hero,
  the publish's pictures); timing and pictures:
  `tools/probe.sh render_probe -- --model=models/corner_shop.ldr
  --hero=light --size=1920x1080 --picture=FILE` (the shop 20 s on the RX
  6700 XT, 4K 60 s); blind judging: `render_probe -- --model=tools/photoreal/
  models/set_6532.mpd --arms=best,hero --seeds=1,2 --bench_shot=set_6532
  --size=1024x1024 --pictures=DIR`, then `tools/bench/photoreal.py solo
  best=DIR/best_d1 ... hero=DIR/hero_d1 ... --only set_6512,set_6532,
  set_6657,set_6660 --base best` (bench/results/heroshot-2026-12-10/judge).
- `your own hdr light` (`HdrFile`, src/ui/hdr_file.gd;
  `StudioPanorama.radiance_size`, `_scanlines_broken`, `own`, `from_image`,
  `OWN_MOST`, `OWN_WIDEST`, `OWN_KEPT`; `StudioRender.OWN`, `own_light`,
  `is_place`; `RenderDialog._ask_own_light`, `own_light`, `OWN_PICK`;
  heroshot): Render's Lighting, Your own .hdr… (the desktop's file dialog
  opening in Downloads, a browser's own picker, which refuses a file over
  32 MB by its size before reading it), or an .hdr dropped on the window
  while Render is open (read by its length first). Checked before Godot's
  reader sees a byte: 32 MB at most, #?RADIANCE or #?RGBE, FORMAT
  32-bit_rle_rgbe if named, -Y H +X W, at most 4096 across and twice as
  wide as tall, and every scanline's runs walked (Godot's reader loops for
  ever on a run of 0 or one cut short, and writes past the picture on one
  too long: a cut-short file hung it). Read through a file of the app's own,
  removed at once; kept at 2048x1024 at most; held for the run only, never
  sent, saved or kept with the model; listed as "NAME (yours)". Check:
  `hero_probe` (each refusal said, a real one read and learnt, nothing left
  in user://, Lighting own and the draft lit by it, a dropped one read, one
  over the cap refused by its length); headless, its edge checks alone:
  `godot --headless --path . --script src/dev/hero_probe.gd`.
- `a large source on a table` (`RenderSettings.source` and `source_*`,
  `StudioRender.SOURCE_LEVEL` 128 and `SOURCE_KEY` 0.05, `_source_rows`;
  photoreal14, on by default from photoreal16 to photoreal44, now only where
  a render asks for it, docs/RENDERING.md 5r, 5t and 5at): at Best in the
  Product look on a table under the studio's light, asked for, a bright
  window behind the model (90
  by 50 degrees, sharp-edged) that glossy tops mirror, rising with the
  camera so a flat top mirrors its middle, and the table's own key cut to a
  twentieth; none in the tent. A way towards it passes the sweep
  (path_tracer.glsl `lit_mask`), as a softbox stands in front of the paper.
  A table is lit by it but does not mirror it (`SOURCE_SPILL` 0,
  `source_spill`; path_tracer.glsl `on_table`): mirrored, its glare drew
  wood and terrazzo nearly white. photoreal14's judge had it ahead by only
  0.012 and 0.022 a draw; the fixed judge (photoreal16, a fresh blind name a
  verdict) found it lifting every table close-up in every draw, 12 pictures
  of 12, +0.35 over those shots (95%: +0.04 to +0.69), so it was on. On a
  person's stages it drew, with a key a model's radius across, the soft pool
  the judge called "idealized ambient occlusion"; photoreal44 lights a table
  by one small key from behind instead (`StudioRender._keyed_table`,
  `STAGE_KEY_TURN` -120, `STAGE_KEY_SIZE` 0.35; the tent, white and a
  photographed place's light keep the rig's turn and `SOFT_KEY_SIZE` 1).
  Check: `tools/probe.sh source_probe` opens the car, File, Render…, Best,
  Product, each table and the seamless, Picture at the dialog's size: on
  each table the key stands `STAGE_KEY_TURN` round from the camera within a
  degree and no source by default, the picture changed by the source asked
  for at `SOURCE_LEVEL`, the seamless the same with the source asked off,
  the car on each table at Best within 2.9 s (until photoreal44 it also
  checked the default source kept the table's colour; no person's render
  has the source now); under
  Compatibility it says Best has no path tracer and so no source.
  `tools/probe.sh photoreal_probe -- --tag=T --without=source` draws the
  parent commit's pictures byte for byte; `tools/photoreal/reflect_measure.py
  LABEL=DIR` measures each close-up's top against its side and its edges'
  lines of light, photograph against render (shots.json `reflect`).
- `the moulded skin's breakup` (`RenderSettings.peel`, `sink`, `polish`,
  `scuff`; `StudioRender.PRODUCT_PEEL`, `_SINK`, `_POLISH`, `_SCUFF` all 0,
  `_breakup`; path_tracer.glsl `peeled`, `sunk`, `polish_split`,
  `sparse_scuffs`, marks version only; photoreal15, docs/RENDERING.md 5s):
  off in the app, four bench levers. Asked for, an orange-peel waviness of
  a part's skin (its normal, seeded by the part), sink by each stud's foot
  and over each tube, polished tops against satin sides, and a few
  hairline scuffs and pits. Judged alone and together beside the
  photographs, none gained (peel and scuff alone lost to the off arm), so
  each stays at 0 and the plain version draws every default picture. Check:
  `tools/probe.sh photoreal_probe -- --tag=T` draws byte for byte as the
  parent commit; `-- --tag=T --shots=FILE` with `"peel": 0.5` (or sink,
  polish, scuff) on a shot draws it; `tools/photoreal/breakup_measure.py
  LABEL=DIR` measures each close-up's face mottle, highlight-line wobble,
  mirrored outlines and the dip by a stud's foot, photograph against
  render (shots.json `breakup`).
- `a set photographed: its floor` (`RenderSettings.floor`,
  `StudioRender.PRODUCT_FLOOR` 1, `_floor_of`; path_tracer.glsl's photo
  version, `floor_kept`, `floor_over`, `FLOOR_OVER` 1.6, `FLOOR_F0`,
  `FLOOR_GLOSS`; photoreal19, docs/RENDERING.md 5u): at Best in the Product
  look on the bare seamless (the shadow catcher, no lit stage, no table's
  relief, no surface; so not the gallery card's desk), the floor a product
  photograph's set stands on: exposed past white on a white
  sweep, the shade near the model cooled and coloured by the light the
  parts send down, and glossy, the model faintly mirrored in it. Traced by
  the shader's photo version (the marks version with the floor), so the
  plain and marks versions compile as before. On: the solo judge called the
  sweep's shots photographs more often with it, sets +0.012 (95%: +0.003 to
  +0.021), close-ups +0.025 (+0.001 to +0.059). Check: `tools/probe.sh
  photoreal_probe -- --tag=T --without=floor` draws the parent commit's
  pictures byte for byte; without it set_6532's shade under the model is
  cooler and its whites whiter, and the table shots (grey_1x3, black_2x4,
  green_plate_macro) are the same bytes either way. `card_probe --only=1,5,20`
  draws the cut-outs byte for byte and the cards without the floor.
- `product look in a browser` (`tools/web/product_render_flow.mjs`): the
  web build's Product look under Compatibility, where the desktop's probe
  cannot vouch for it and where the first Product glass read the wrong
  picture (a pale patch on the sports car's windscreen). Opens a black
  2 x 4 wall behind a taller, longer wall of trans-clear ones and a white
  wall behind trans red ones, presses Render, Product, Quick and 720p, and
  draws each of white, gradient, grey and dark, each downloaded. Check:
  `tools/web/serve.py build/web PORT --parts assets/generated/parts` after
  `tools/export.sh web`, then with .env sourced `node
  tools/web/product_render_flow.mjs --url=http://127.0.0.1:PORT/index.html
  --out=OUT` (or `--url=<preview>/app --bypass=$VERCEL_BYPASS`;
  preview_checks.sh's `product_render`, run alone): `the glass walls opened
  (16 parts of 16)`, the dialog opens, and on each backdrop a 1280x720 PNG
  whose lightness spreads over 0.01 and at least 0.5% of it red (redder by
  0.15 than green or blue; 0.05% on dark, where the glass has little light
  behind it); on white the model at least 2% of the picture and
  at least 0.5% near black (the black wall, seen only through the clear
  glass), no script errors. `--also=models/sports_car.ldr,…` draws those
  models too at Good on white, for pictures.
- `photographed light in a browser` (`tools/web/light_render_flow.mjs`):
  the web build does not carry Studio's panoramas in the pack its start
  waits for (`index.hdri.bin`, `cli:web build and deploy`): the first
  picture lit by one fetches them, the dialog saying "fetching the
  photographed light" meanwhile (`StudioRender._prepare`). Opens the
  example car, presses Render, Quick and 720p, chooses Softbox studio from
  the light's list with the keys, and renders. Check, with .env sourced,
  against a local export served by `tools/web/serve.py build/web PORT
  --parts assets/generated/parts --compressed --cached`: `node
  tools/web/light_render_flow.mjs --url=http://127.0.0.1:PORT/index.html
  --out=OUT --against=BEFORE/light.png`, where BEFORE is the same flow's
  run on a build whose pack still held the light: a 1280x720 PNG; the
  light not fetched before the render, then fetched and written
  (`window.brickworksPacks.hdri`); the dialog said so; the picture the
  same as BEFORE's (no channel more than 24 of 255 apart, mean within 1);
  no script errors; "light render: all passed".
- `studio renderer` (`src/render/studio_render.gd`): off screen, in its own
  viewports with a copy of the model staged a slice a frame (`FramePace`): the
  model alone on the sweep, its floor's baseplate left out unless it is part of
  the model (`ModelFloor`), as Studio's and LEGO's own renders have it.
  The set: a sweep (`studio_backdrop.gdshader`, a floor curving into a wall,
  turned to face the camera), the contact shadow (`studio_contact.gdshader`:
  three silhouettes of the model seen from under the floor, within 6, 30 and
  110 LDU of it, blurred in proportion and stacked), and the window's own
  Sun, Fill and Rim turned with the camera, so a render from the starting
  view is lit exactly as the window is. Quick is one frame of that. Good on
  Forward+ adds SDFGI (energy 0.15, the key x1.4, 64 frames to settle), SSAO
  and a PCSS key, six frames averaged with the key moved a little, at the
  engine's finest occlusion and soft-shadow filters for the render (one frame
  of a soft shadow is noise, and at 4K it was a grid of dots on every face);
  in a browser it is 8 frames averaged under a key moved across its area. Best is path traced where the card traces rays (`path
  tracer`, below); elsewhere it averages 64 frames on the desktop and 32 in a
  browser: each jittered under the pixel (R2 sequence, a Gaussian 0.42 px
  wide), the key moved across a 7 degree area, the lens across its aperture
  (a real f-number on a real-sized model: an LDU is 0.4 mm) with the focus
  plane held, and in a browser 60% of the ambient moved into a shadowed light
  from another point of the sky each frame, which is what puts occlusion
  under a ledge where there is no SSAO (`_light_sample`). The frames are
  summed in two float buffers taking turns (`studio_sum.gdshader`) as
  differences from the first (`studio_copy`), then dithered back to 8 bits
  (`studio_resolve`); the viewports are nested so the engine draws them in
  order. Exposure is metered (`_meter`): the model's mean lightness in a
  120-pixel picture of the bricks alone, against the same shot in the window's
  light, so every light and grade comes out as light as the window draws the
  model; and the sweep is metered to its colour (`_meter_floor`, `level`).
  A picture bigger than one draw (1920 x 1088 in a browser, 4096 a side on
  the desktop) is drawn in pieces with a frustum offset each, and wider than
  it needs where SSAO looks past the edge. HDRIs: `studio_panorama.gd`
  finds the brightest light (the key), its share, the average colour and a
  table for picking directions by their light (Best's sky samples).
  Kept between pictures: the staged copy (until the model changes), the
  contact shadow (drawn once per model, in no light), one environment per
  way of lighting, the sweep's mesh and the shadow atlas's size. A
  turntable's frames are encoded on workers while the next is drawn
  (`RenderOutput.add_frame`, at most three waiting). `StudioRender.animate`
  draws an animation the same way: before each frame it moves the staged
  copies of what moves (`_staged_ids`, world id -> stage id) and turns the
  pivot, frames the box they all sweep (`_reach`), and leaves the stage to be
  copied again next time — the model itself is never touched. `warm_up`
  makes the set ahead of the first render, on both renderers: the viewports,
  and the sweep and the contact shadow drawn once, each alone (`_warm`); a
  render asked for meanwhile waits the few frames left (`_prepare`).
- `path tracer` (`src/render/path_tracer.gd`, `path_tracer.glsl` and
  `path_tracer_resolve.glsl`; APP_UX3 pathtrace): Best where the renderer
  has a RenderingDevice with Vulkan's ray tracing pipeline and buffer device
  addresses (`PathTracer.available()`: never on the web, headless or
  Compatibility; the RX 6700 XT on RADV has the pipeline but not ray
  queries, so it is raygen, miss and closest-hit, not a compute shader).
  `StudioRender` stages the model as for every grade, then hands the
  stage's MultiMesh batches (20 floats an instance: three rows, the colour,
  the finish) and the sweep to `PathTracer.stage`: a bottom-level structure
  per mesh (kept by Mesh, shared by every tracer, built a few a frame), a
  top-level one of every instance, and storage
  buffers of positions, normals and indices the closest-hit reads. The
  light is the photographed place (`StudioPanorama`, importance-sampled from
  a 256 x 128 table, with MIS) or the window's own sky gradient, plus the
  rig's lights as cones of their spread (the key 7°), a shadow ray from
  those that cast one in the window (the key); plastic is a diffuse base under a GGX coat, the seam darkened as the
  window's shader does; clear parts are thin glass (the sky's reflection
  added by a ray of its own, the path carried on through, tinted). The
  sweep lights the model as its own colour; the eye alone sees it scaled
  to the backdrop's lightness (`level`), so its shadows keep their depth.
  Six bounces, roulette after two, a sample clamped at 40. Exposure and
  the sweep are metered on a 120-pixel picture at 48 samples, 12 a frame,
  as the raster's are; then the picture is traced in passes of about
  28 ms on the card (`PathTracer.PASS_MS`; the queue's 8): a band of rows
  at a time while one sample of the whole is more than that, up to 32
  samples a pass, sized by the card's own timestamps of the last pass
  (`PathTracer.sample_ms`, a few frames late; a quarter of the rows until
  then). Shown every second in two halves (`piece_done`), and tone-mapped
  exactly as the
  window's environment (ACES or Filmic, its white, the product look's
  contrast and saturation). `StudioRender.finish_now()` keeps it as it is;
  `cancel()` drops it. A transparent picture stays frames averaged: its
  contact shadow on nothing is the raster's. `RenderSettings.samples`, from
  Render's "Best's frames", sets the samples, 256 by default
  (`TRACED_SAMPLES`); `RenderSettings.traced = false` and `seed` are for
  probes. A card that refuses the pipeline is said once in the log and
  Best is frames averaged from then on (`PathTracer._refused`).
- `path tracer in a browser` (`src/render/page_tracer.gd`, `page_tracer.js`,
  `tools/web/tracer_port.py`; photoreal28, docs/RENDERING.md 5ac): Best in a
  browser is path traced by the desktop's own shaders, ported to GLSL ES 3.00
  at the export (`tracer_port.py --js $dir/tracer.js`: the raygen's main a
  fragment shader drawing a band of rows into two RGBA32F targets, the
  closest hit a function, the storage buffers data textures, traceRayEXT a
  walk of page_tracer.js's own trees: one per shape, binned SAH, and one over
  the instances). `PathTracer.available()` on the web is
  `PageTracer.usable()`: WebGL2 with EXT_color_buffer_float and
  KHR_parallel_shader_compile on a graphics card (without the last, the page
  could only wait out the half-minute compile frozen; a software renderer,
  SwiftShader or llvmpipe, keeps Best frames averaged too, and is the reason
  given when both hold, as on SwiftShader; both unless the address says
  `?tracer=on`; `?tracer=off` keeps it so anywhere).
  tracer.js is fetched only when a path-traced Best starts (`PageTracer.ready`,
  `import()` from `Origin.build()`), its shaders compiled beside the page; a
  pass is given only once the last one's fence has signalled, sized by the
  card's timer query to 12 ms (where the browser does not time the card,
  Firefox and Safari, the page's own frame is timed over 3 frames given no
  pass, and the band grows while frames come within 6 ms or 35% of it and
  shrinks past 18 ms or 100% more: a fixed 22/34 ms starved it where the
  studio's own frames are slow, 25 s a sample on SwiftShader), so the tab
  keeps drawing. While a first Best waits on the tracer's script, its
  compile and the metering, the dialog says so ("fetching the path tracer",
  "readying the path tracer for this graphics card", "metering the light",
  `StudioRender._waited_on`), not "setting up the model"; page_tracer_flow
  fails if it still says that once samples come in. A shader has no calls: the
  walk and the closest hit are copied in wherever they are called, and they
  made the first compile take about a minute. So a shadow ray's walk through
  clear parts asks for the bare hit (`RT_BARE`, the port's own), and
  `through_masked` walks the solid parts and then the clear parts' faces in
  one loop over one `walk()` (20 walks in the shader, not 37). Its pictures
  are the same to the bit (llvmpipe, a glass set and a clear round). Where it fails (no script, a
  shader the card will not compile, a lost context) `PageTracer.fail` and
  `_picture` draws Best's frames instead; the result line says why
  (`PathTracer.why_not()`). Render's Finish now (`render_finish`) keeps the
  picture as clean as it is, once the block of samples under way reaches
  the last row (`PageTracer.between`). The page is told `traced`, `samples`
  and `finish` in window.brickworksRender, and Custom's `render_width` and
  `render_height` are named. Check: `python3 tools/minitest.py
  tests/test_page_tracer.py` (the port writes every shader with nothing of
  Vulkan's left; rays walked through `pack()`'s textures find the triangle
  testing every one finds); `node tools/web/page_tracer_flow.mjs
  --url=http://127.0.0.1:PORT/index.html --out=DIR` on a local export served
  by `relay_server.mjs PORT --static=build/web` with `.env` loaded, under
  `heavy` (Product, Best at 192x108 with `?tracer=on`, its samples climbing,
  Finish now, the PNG, a second Best cancelled once it traces; then
  without it, frames averaged and the result
  saying why; the page's thread never held over 2 s while it traces; no
  script error, as `PageTracer._tracer()` asks for the interface only once
  window.brickworksTracer is set; `--only=traced` or `--only=plain` runs one
  page, and the traced one takes an hour on a loaded box); `node
  tools/web/tracer_bench.mjs page CAPTURE OUT.png --js=tracer.js --width=256
  --samples=8` under `heavy` (CAPTURE from `photoreal_probe --pt-capture=DIR`:
  the page's tracer in Chromium on SwiftShader, frame gaps and samples
  timed); bench/results/photoreal28-2026-11-26/scripts/gpu28.py runs the same
  shaders and textures on the card through EGL under `gpu`, a band of rows
  a pass (a whole picture's pass of a set ran past the kernel's 10 s).
  Denoised and never worse (photoreal29, docs/RENDERING.md 5ad): each
  picture is filtered before the resolve by `src/render/page_denoise.frag`
  (SVGF's spatial a-trous, five passes in bands, guided by the first hit's
  normal, depth, albedo and kind that the ported tracer sums into two more
  targets, u_more and u_even; the even samples apart give each pixel two
  halves, and their difference its noise). Best in a browser draws Best's
  frames averaged first (`StudioRender._picture(..., raster)`, 10% of the
  bar) and keeps them on screen while the trace refines behind ("Path
  tracing behind this picture: N of M samples"); it shows the trace only
  once `PageTracer.gauge` measures what the denoise leaves under
  `StudioRender.TRACED_NOISE` ("Path traced, still refining"). Finish now
  and the end keep whichever is better; `kept_frames` and `noise` go to
  window.brickworksRender and the result says "Kept the frames averaged"
  when it kept them. page_tracer_flow fails if the dialog never says the
  trace is behind, or the result says frames averaged without having kept
  them. bench/results/photoreal29-2026-11-27/scripts/laptop29.sh draws each
  judge shot as a mid laptop's 5, 15 and 30 s leave it, raw and denoised,
  one `gpu --brief` job a shot, passes held to 90 ms.
- `render queue` (File, Render queue…; `src/ui/render_queue.gd`,
  `RenderQueue.of(app)`, loaded by name so main and the shell do not
  compile it at start): a panel in the bottom right of the model's room.
  Add this view queues `RenderSettings` copied from Render's, the window's
  view kept in it (`keep_eye`: `StudioRender.aim` uses it in place of the
  camera's), and the model as it stood (`copy_for_reading`, hidden parts
  and scenery left hidden). Drawn in turn by a `StudioRender` of the
  queue's own, each written where Render writes as `<model>_render_<n>.png`
  (the next free n), its progress in the status bar (`Working`, whose
  Cancel stops it and pauses the rest). Pause, Go on, Finish now (traced
  only), Stop or Remove on a row, Clear finished. Over MCP,
  `render_queue` (action add with render_model's options and samples, list,
  list number=N with the picture, pause, go_on, finish_now, cancel, clear).
  Renders going at once share the window's vsync and frame-rate state
  (`StudioRender._quick_count`), put back when the last one ends. A traced
  render no longer raises the window's shadow atlas and SSAO, which would
  slow the window it shares. It gives way (APP_UX4 quiet): the first child
  of the model's room (`Main._over_model`, group `render_queue`), so Cut
  away's strip, Compare and every panel and dialog of the window are drawn
  over it whenever they open; it sits above a strip along the room's foot
  (`_foot`), so the strip and its own buttons are both in sight; it is
  no wider than the room (`LEAST_WIDE` at least), its words wrapping and
  its buttons going two rows, so it never lies over a tool's panel beside
  the model; Escape puts it away as a rung of Main's ladder after the parts list, before the
  tool and the selection (`Main._render_queue_up`).
- `a long job says when it is done` (APP_UX7 #11 donenote; Settings, Say when
  a long job is done, on Reduce motion's line; `src/ui/done_note.gd`, a Later
  class `Main._done_note()` makes with the first job): a design, a change or
  sketches asked in the assistant's panel (`ChatPanel.run_ended`, the person's
  own runs only, not a session's, not one stopped), Render's picture at Best,
  turntable, animation and build video (the dialog has no end signal and is
  video2's: `DoneNote.follow_render` asks `is_rendering()` each frame, its
  kind from `_working`, made or not from `_last`), and the render queue
  drawn empty (`RenderQueue.began` / `emptied`, told to
  `Main.follow_render_queue` by `RenderQueue.of`), ending while the window
  is not looked at: on the desktop `DisplayServer.window_request_attention()`
  and the title "Done · …" until the window has the focus again (asked every
  500 ms while waiting); on the web one `Notification` (title the model's
  name, body "Best render done" and so on, a click focusing the tab) and the
  tab's title the same way (`Main._tell_page` through `DoneNote.titled`).
  Focused, or turned off (ShellPrefs `done_note`), nothing. The browser's
  permission is asked at the first long job's start, the press still fresh,
  never on load, and not for a session's call (`CommandSocket.at_work`).
  Check: `tools/probe.sh donenote_probe` (windowed, 1400 x 900, and
  `PROBE_SIZE=1280x720`; signed in through the gate with a throwaway account
  from .env; `DoneNote.stand_in` stands in for the focus, the attention and
  the browser): each of the four unfocused 1 attention request and 1
  notification, focused 0, off 0, the web asking nothing on load and once
  at the first job; pictures of Settings with the row in `user://donenote`
  (`-- --shots=DIR`). By hand on the web: a Best render started, another tab
  looked at, a notification named after the model when it is done.
- `saved views` (APP_UX5 #8; View › Viewpoint › Save this view… Alt-V, Saved
  view 1 to 9 Alt-Shift-1 to 9, Render each saved view; `src/ui/saved_views.gd`,
  `SavedViews`): where the window looks from, kept by a name with the model as
  `0 !BRICKWORKS VIEW {json}` lines after the first line (yaw, pitch,
  distance, focus in the file's coordinates, square on and its size, the
  turn Build it gives a step as a quaternion), read back through
  `ModelStore` (lifted as the parts are, `BrickWorld.saved_views`) and looked
  from through the camera's own `aim_at`/`square_on`. Someone else's file
  keeps every line of its own (`_source_written`); an older Brickworks and
  other readers pass over the lines. A view saved or removed is
  unsaved work. Each row of View › Viewpoint is its view's name. Render's
  Camera lists them under "Saved with the model" (`RenderSettings.keep_view`,
  the eye `SavedViews.eye_of` works out as `CadCamera._apply` does, so the
  picture is the window's from there without the window turning); the
  queue's Add each saved view and Render each saved view queue one of each.
  Render's Preset row keeps its choices (quality, look, size, backdrop,
  light, camera, lens, samples, frames) by a name in this computer's
  `user://render_presets.cfg`, for any model: chosen again in two actions,
  the list opened and the preset picked; a choice changed by hand chooses
  none. Over MCP, `view_model {"view": NAME}` answers with the window's
  picture from a saved view (`RenderDialog.picture_of_view`), and
  `render_model`/`render_queue` take `view` as a saved view's name; a name the
  model does not keep is answered with those it does.
- `savedviews probe` (`src/dev/savedviews_probe.gd`, `tools/probe.sh
  savedviews`, windowed on the GPU at 1280 x 720, `PROBE_SIZE=1400x900`):
  the car looked at from three views (one square on, one with the model on
  its side), each saved by Alt-V and a name; saved, closed and opened, each
  back by its Alt-Shift key within 0.1° and 0.1 LDU of the camera's own
  transform (and its square-on size); View › Viewpoint's rows name them; a
  key each under every preset, none another command's; the queue's Add each
  saved view then the window turned to each and added: each pair the same
  picture (RMSE at most 0.005), the three apart; `view_model` and
  `render_model` by a view's name in one call each, the same pictures as the
  window's from there; a Render preset saved, changed and chosen again in 2
  actions. `-- --keep=DIR` leaves the file; the probe copied into an older
  checkout with `-- --older=DIR` opens it whole. Pictures in
  `shots/savedviews/`: look at each view's window and the queue's pictures.
- `lights in the model` (APP_UX5 #7; File, Render…, Lights in the model;
  `src/assembly/scene_lights.gd`, `SceneLights`): bulbs, spots, suns and
  panels of light kept with the model as `0 !BRICKWORKS LIGHT {json}` lines
  after the first line (kind, at and aim in the file's coordinates, colour,
  strength, a spot's cone, a bulb's radius or a panel's side, shadows), read
  back through `ModelStore` (lifted as the parts are,
  `BrickWorld.scene_lights`), carried by Build together as `~lights` (the
  relay's `api/together.js` allows it); at most 8, 4 of them suns (the
  studio's 3, the sky and 4 are the 8 a renderer draws), refused with why
  on every way in (a file, light_model, Together, Render's Add buttons).
  Only the main model's lines are read (to an MPD's second section: a
  sub-model keeps its own lights and views, `LdrModel.section_lines`, held by
  its definition in `BrickWorld.section_lines`, those its head had after its
  `0 Name:` written after its Name and Author again (`LdrModel.NAMED_HERE`,
  an empty marker line among them; up to mergekeep an unedited save moved a
  sub-model's PROGRAM, VIEW or LIGHT after its Author above its Name:
  `hpreview_probe only=extra`, `only=files` sub and lower_sub), so a rename, a Make round it
  or the sub-model it is in taken apart keeps them in its section, undo and
  redo too, `Assemblies.lines_renamed`; the step that leaves a sub-model no
  copy takes them, `Assemblies.lines_follow` after a Delete, Cut, MCP
  remove or a regroup, so no name a gone sub-model had keeps any (a copy in
  hand stands, `Assemblies._in_hand`); Copy and Cut put them on the clipboard
  with the parts (`Carry.clipboard_lines`, `Assemblies.lines_held`) and a
  paste's step puts them back where the model it lands in has none of its
  own, into this model or another (`Assemblies.lines_pasted`): one it has
  keeps its own, and the status line says so. Each definition's lines are
  in one frame, and where it stands for each copy is kept by the copy's
  path (`BrickWorld.section_frames`, path -> Transform3D, a mirrored copy's
  reflecting): set once at the open from every copy's reference
  (`Assemblies.frames_read`) and from then carried by the transform each
  edit applies, never found again from parts: a move, turn or tip
  (`Assemblies.lines_follow` -> `moves_in`, `frames_moved`: only a copy all
  of whose parts moved alike), a lift put down (`Builder._put_carried`),
  Mirror (`Builder.mirror_bricks`, the reflection), a drive kept
  (`MotionPlayer._keep_driven`), a rename, Make or split with the paths
  (`Builder._carry`), a paste (`Assemblies.lines_pasted`, the copied copy's
  frame moved as the parts, `Carry.moved`, only where the lines here are the
  copied ones), Undo and Redo through the step's `sectionlines`; a save
  writes them re-based into the frame it writes the definition in from the
  first written copy that has one (`Assemblies.lines_written`, `rebased`, a
  view's through `SavedViews.through_line`, a light's `SceneLights.through`,
  both taking a reflection), a copy taken apart sends its lights from its
  frame into its parent's (pccheck FW, FW3, FX, FY: a frame re-found from
  parts saw no mirror and no turn of a symmetric copy); a copy
  taken apart, `Assemblies._lines_apart`, puts its lights through its frame
  into the one it was in, the model's own lights (`BrickWorld.scene_lights`,
  a `scenelights` step) when that is the model, its last copy's views gone
  and said; one `sectionlines` undo a step, `Assemblies.set_lines`; a line
  the model and a sub-model both have is the model's in its own lines
  alone); numbers are rounded to a
  thousandth before they are checked; a line not read stays in the file
  word for word and the open says how many and why. Strength 1 lights a face
  100 LDU from a lamp, or any face turned to a sun, as the window's key does.
  Render draws them over its studio in every quality (`StudioRender._place_lamps`:
  Godot's OmniLight3D, SpotLight3D, DirectionalLight3D; a panel a wide spot)
  and path traced (`path_tracer.glsl`'s `from_lamps`, the same fall and cone),
  on the first surface the eye reaches and bounced by neither, the exposure
  metered without them: nothing outside a spot's cone changes. The spot's
  edge is the rim to the power `SceneLights.EDGE` (3) both ways: Godot takes
  `spot_angle_attenuation` as the reciprocal, so the raster's is 1/3. Light's Dark
  puts the studio out (ambient 0.025), and the plastics that glow (Glow In
  Dark, the neons) give off light (`plastic_body.gdshaderinc`'s `glow`, a
  light at each lump of them rasterised, emission traced). Add sets a light
  over the selection, or the model; From where I look and Over the selection
  move it; nothing changes on a model shared to look at. Over MCP,
  `light_model` lists, adds (over= parts, or at=/aim=), changes and removes,
  and `render_model`/`render_queue` take `light` studio, softbox, window,
  daylight or dark. No undo step, as saved views.
- `lights probe` (`src/dev/lights_probe.gd`, `tools/probe.sh lights`,
  windowed on the GPU at 1400 x 900, `PROBE_SIZE=1280x720 ... -- --no-trace`):
  Render's Spot over the car, its strength dragged, Dark chosen; kept over
  save (into the file it came from and whole), Save as, the autosave and a
  step edit, back after an open where it was over the car, Build together's
  words word for word, a look-only tool writing nothing; light_model's ops
  and refusals; nothing changeable on a model shared to look at. The bar: the
  spot drawn without and with, Quick and Best path traced: 0 px changed
  outside its cone (each pixel judged along its ray between the floor and
  the top of the car; the renderer's own changes, the same drawn twice,
  said beside it), on a grey sweep the floor it lights beside the car (out
  of the car's shadow, on the camera's side) lighter by 15% and 10 levels,
  the two drawings' rises within 35%; a Trans Neon Green 1 x 1 on a white plate
  in the Dark light lights the plate round it 3 times as much as a Trans
  Green one, and green, both ways. `-- --keep=DIR` leaves the files; the
  probe copied into an older checkout with `-- --older=DIR` opens each
  whole, its light line left alone. And lreview's findings (2026-11-07):
  someone else's file and Brickworks' own of 11 light lines keep 11 (8 read,
  3 carried word for word, the open's note; someone else's keeps the 8 in
  their author's words too); an MPD's sub-model keeps its
  light and view; a strength or panel 0.0004 refused, 2 lights back as 2; a
  fifth sun refused over MCP, in Render (its Sun button off, why in the
  tooltip) and from a file; eight light_model calls of the wrong JSON type
  each answered "nothing changed"; Render's Which never changing a light it
  no longer shows; op list let through the designer's gate, add not; a file
  of 200,000 light lines that are no lights opening within 20% of one of
  200,000 lines of another meta command (`0 !BRICKWORKS FOO x`), its time
  against comments said beside it (every `0 !BRICKWORKS` line costs the
  open's other readers more than a comment does), and saved within 1.5x of
  200,000 comments as long as its lines (medians of 12, after a warm-up;
  against short comments, which measure the bytes written, about 2x, and
  other metas said beside it). lreview's second review: a model
  with a line it cannot read, cleared by Clear, then a part put down and
  saved: no light line in the new file (the read and unread lines are the
  model's, kept against the world's generation); a CRLF file whose last line
  is a light, changed and saved, no lone CR; the app's own MPD saved, opened
  and saved again with its sub-model's light in its sub-model, where it was
  against its part, and the unread line once; an MPD whose `0 FILE` lines have a tab keeping its
  sub-model's light (sections are `LdrModel.parse`'s, never a regex of
  lights' own); a light added to a model with a comment before its `0 FILE`
  inside its section. Its third (lreview3 F1-F3, lightpaths): a lit
  sub-model with a view of its own renamed (the app's own MPD and someone
  else's), everything made a sub-assembly round it, the sub-model it is in
  taken apart, each saved, undone and saved, redone and saved: its light and
  view once each, in its section, the model's lamp alone in the model; a
  model whose sub-model holds its lamp's very line written whole, the lamp
  still the model's, two lines in all, the sub-model's where it was against
  its part, one light opened again. And
  lightpaths2's (lpcheck s6, s12): Alpha and Beta taken apart, sections of
  their names made over MCP and all undone, each its own light and view
  again; B's lit Sub deleted and A's Sub pasted, none of B's lines in it; a
  lit sub-model's one copy deleted by hand and over MCP, undone, redone; two
  copies taken apart one by one, each light where it was among the model's
  own, the last one's view gone and said, undone and redone twice; a lit Sub
  cut and pasted in one model, copied and pasted beside itself (nothing
  said), copied, deleted and pasted, cut from A and pasted into B, and into
  C with a lit Sub of its own (C's kept, and said), each undone and redone;
  one copy taken apart while the other is in hand (X), its light and view
  kept for the one put down; each state saved, opened and saved again. And
  pathcarry's (lp2check, `_r_frames`): the app's own file with its lit Sub
  placed 100 LDU along (lpcheck s7_a) and turned a quarter, saved; its only
  copy picked up and put down beside (P_moved), then taken apart (M), then
  undone; copied from A and pasted into B (P); entered, all its parts taken
  out (R: `Assemblies.take_out`, its light the model's and said); each
  file's light and view checked where an LDraw reader composes them,
  against the sub-model's part. And HB2: A's lit Sub pasted into B, whose
  Sub's only part the catalogue lacks, is a copy of its own (`next_copy`
  counts `BrickWorld.held_paths`), not written into the held one; B's Sub
  is still written as sub.ldr (`ModelStore._hold_unit` names the pasted
  copy "Sub 2"), its light and view in it once, where they were against its
  part, and none in the pasted copy's (`Assemblies._lies_in`).
  `-- --review`
  runs only these review checks, nothing drawn (a minute, not the whole
  probe's renders). Then the car under 0 to 4 suns (each adding light)
  and the neon and white grids under 8 bulbs in the Dark light (the white
  grid's floor rising; the neon grid's mean and far floor within 10% of no
  bulbs), on either renderer; `PROBE_COMPAT=1` runs it on Compatibility
  through zink, and `-- --means=FILE` (Forward+ first) holds
  Compatibility's Dark under 1 and 4 suns within 15% of Forward+'s and the
  neon grid's (0 and 8 bulbs) within 10%. Pictures in `shots/lights/`: look at
  Render's, the spot's pictures and maps (red would be a pixel changed
  outside: on Compatibility a level apart is the bar, none lighter on the
  whole, as it draws a shadowed light in passes of its own and that
  rounds), the
  glowing brick's, `suns_*` and `grid_*`.
- `lostfeat probe` (`src/dev/lostfeat_probe.gd`, `tools/probe.sh
  lostfeat_probe --pictures=DIR`, windowed on the GPU at 1280 x 800): what the
  docs promise of Render and of Simple on a desk, as a person reaches it.
  Render's choices are longer than the dialog (592 of 1599 points), so their
  scroll bar shows, 6 wide, inside the dialog (the theme's bars were 0 wide
  until lostfeat, 12-08: a ScrollBar is as thick as its `scroll` track, never
  its grabber); Lighting's Dark, Lights in the model's Add › Bulb (Strength,
  Size, Shadows shown, Remove takes it out) and On a wooden table are each
  wheeled into sight and pressed by the pointer. Simple in the frame shows
  its twelve colours, Black among them, and More on two rows inside the left
  panel, each 30 points or more. Look at `render_open.png` (the bar beside the
  choices), `render_lights.png` (the car lit by the bulb alone) and
  `simple_colours.png`.
- `edges and studs` (APP_UX6 #19 edges; View, Edges and studs, Edges and
  Studs; `src/render/studs_off.gd`, `StudsOff`; `BrickWorld.set_edges_shown`
  and `set_studs_shown`; `ViewPrefs.edges` and `.studs`, kept in this
  machine's `controls.cfg` under `[view]`). Edges off sets the plastic
  shaders' `seam_shown` false (`plastic_body.gdshaderinc`'s `seam_at` gives
  0): not a pixel of the seam on any face, and on, the shader's output
  unchanged. Studs off draws each part from `StudsOff.surfaces`: its
  triangles wholly inside a male `stud` connector's round (radius 6.1, 4.8
  tall, from its foot along its axis, so side studs, round plates' rings,
  hollow and open studs, jumpers and heads alike) taken out, and where that
  leaves the foot open (a round plate's top) a disc laid over it; a stud of
  which nothing was taken (DUPLO and Quatro, bigger than a System stud)
  stays drawn. Each part stays where it was: the meshes keep the part's
  bounds, and the bricks, connectors, picking and history are not touched.
  Worked out once a part (cached on its `Lbm.PartMesh`), swapped into a
  batch while its slot count is 0 (so the engine reads nothing back), and
  only in the window's world: renders, booklets, `view_model`, corner
  pictures and thumbnails draw every seam and stud; the part in hand keeps
  its studs to place by. On MCP both are WINDOW_ONLY.
- `edges probe` (`src/dev/edges_probe.gd`, `tools/probe.sh edges`, windowed
  on the GPU at 1400 x 900, `PROBE_SIZE=1280x720` too): through the sign-in
  screen with a throwaway account (.env). The car's default view, its 3D
  alone, kept as `default_view_WxH.png` (lay an older build's beside it,
  byte for byte: the default view unchanged to the pixel), and the same to
  the pixel after Edges and Studs each go off and on. A red and a black wall
  of 1 x 2s in running bond square on: pixels inside each face off its
  median colour by 10 levels (the seam), many drawn and 0 with Edges off
  (chosen from View with the keys). Fifteen parts of every kind of stud
  (3001, 3024, 6141, 3062b, 85861, 3794b, 3039, 87087, 4733, 30414, 3700,
  3626c, 3065, 3068b, 3795; three turned so a side stud faces sideways)
  laid square on in an orthographic view fitted to them, each stud seen
  from its side: in its projected round (inset 2 px), pixels unlike the
  same picture with nothing drawn, most of them drawn and 0 with Studs off;
  every part's transform and the model's box unchanged. Outside the rounds
  grown 3 px, pictures drawn flat (no MSAA, FXAA, TAA, glow, SSAO, SSIL or
  SSR, so an edge's blend is not counted) are compared for coverage: 0 px
  covered by a part with the studs and not without, or the other way (the
  studs' own shadows, lit differently, are reported, not failed). Studs
  facing the eye are left out of the rounds and masked. Both off, then a
  headless run of its own on the same data folder (`--after-restart`)
  finds them off and unticked and turns them on. Pictures in `user://edges`
  or `-- --shots=DIR`: look at `walls_*`, `studs_*` (`studs_rounds_*`
  outlines each round measured, yellow), the menus and `car_*`.
- `moving renders kept as a GIF` (`src/render/animated_gif.gd`, video2,
  APP_UX6 gap 12; Render's Kept as, WebP or GIF; render_model `format=gif`):
  a turntable, an animation or a building kept as an animated GIF instead of
  the WebP (the PNG frames and the MP4 as before on the desktop), for the
  chats, forums and mail that take a GIF and not a WebP. Made from the
  WebP's frames once drawn (`RenderOutput._gif`, `AnimatedGif.from_webp`):
  one palette of 256 colours for the whole video (median cut on a 5-5-5
  histogram of 12 frames spread through it; a frame's own palette shimmers),
  each pixel its nearest colour after an 8 x 8 ordered dither (the same
  pattern every frame, so what stands still stays still), LZW as GIF89a,
  NETSCAPE2.0 looping for ever, delays in hundredths that add up to the
  length. Made to share: at most 640 px on its long side, and to fit 8 MB by
  what three of its frames come to, fewer frames a second first (down to
  12), then a smaller picture (down to 320), then fewer frames; over all
  the same, every other frame shown twice as long. Planned on one worker
  (the frame code's first run, WorkerTasks), its frames on workers a few at
  a time; a frame a frame where there are no threads. The status says
  "Making the GIF: frame N of M…". Closed under it, the WebP is kept
  instead (`RenderOutput.close_now`). `node tools/web/gif_plays.mjs FILE.gif
  [--frame0=PNG]` says what Chromium's own decoder makes of a GIF.
- `video2 probe` (`src/dev/video2_probe.gd`, `tools/probe.sh video2 [OUT]`,
  windowed on the GPU at 1280 x 720, `PROBE_SIZE=1400x900` too; signed in
  as a throwaway account, .env): Pods (the MCP walk's model) built by
  Render, Quick, 720p, no background, Building 10 s and Return, and over MCP
  as the walk drew it (view hero, turning, no backdrop, format gif): in the
  frame where the first step's parts are all down they fill 40% or more of
  the frame's height, read off its alpha; the first frame the first part
  coming down, all of it in the picture; the last frame the whole model,
  as a picture with the same choices draws it. The car's 36-frame
  turntable kept as a GIF by hand (Kept as GIF, Return) and over MCP:
  GIF89a, a global table of 256 colours, looping for ever, 36 frames, 8 MB
  or less; Chromium decodes 36 frames of 640 x 360 that change, 1.5 s, and
  an <img> of it; its first frame within 4 levels of the frame it was made
  of. A format it does not keep refused; Kept as in sight in the window.
  Pictures and the first-step and last frames in OUT.
- `quiet probe` (`src/dev/quiet_probe.gd`, `tools/probe.sh quiet_probe`,
  windowed at 1280 x 720, `PROBE_SIZE=1400x900`): APP_UX4 unit 9's bar.
  The first build's offer on a first visit, gone at the third part put down
  by hand (not the first two), gone on File, Open of a saved model and of
  the car (from Help, as the walk met it), kept on File, New's empty
  baseplate, and offered by itself on a first visit in a new window (a run
  of its own, windowed, on a data folder of its own). Split at the size with
  the assistant open, with Stress's panel and without: offered, two views of
  320 points or more, the assistant folded to its tab while on and open
  again after, the tooltip saying so. The render queue, made after Settings
  was seen (as the walk had it): Escape closes it,
  first even with a part selected; Settings, Cut away's strip and every
  dialog of its `DIALOGS` list opened after it are drawn over it, read off
  the window's picture with the queue up and hidden (at most 2% of the
  pixels over its corner changed, a channel 0.15 apart); the queue's
  buttons in sight beside the strip; each dialog it moved or narrowed for
  (`2_gave_way_<name>`). Pictures in `shots/quiet/<W>x<H>/`.
- `pathtrace probe` (`src/dev/pathtrace_probe.gd`, `tools/probe.sh
  pathtrace`, windowed on the GPU at 1400 x 900): the car at 1280 x 720 and
  256 samples within 60 s; its RMSE against 4,096 other samples at most
  0.02 (and 16 samples' at least 2.5 times that); a column of white 2x2
  bricks' shadow on the floor seen from above, its edge's width (80% to
  20% of its depth) at 25, 50 and 80% of the way to its tip, widening; a
  white 6x6 plate on a column over an orange floor, seen from below, more
  orange underneath at three points than Best frames averaged by 0.03
  (red less blue over the sum); then the queue: File, Render queue…, the
  window turned 3 s with nothing drawn (its frames for comparison), Add
  this view, a green brick put on the roof and the view turned, Add again,
  render_queue add, all three drawn at 960 x 540 and 128 samples, one
  after another, while the window turns every frame (median at most 34 ms,
  95th percentile at most 60), each its own view, the green brick only in
  the second and third. `-- --only=car,queue,light` runs parts. Pictures in
  `shots/pathtrace/`, the window's as `queue_window_<W>x<H>.png`.
- `sticker best probe` (`src/dev/sticker_best_probe.gd`, `tools/probe.sh
  sticker_best -- --pictures=DIR`, windowed on the GPU; stickerbest): a
  sticker is a film 0.25 LDU thick laid flush on its part's face, and the
  product look's seating moves each part up to about half an LDU its own
  way, so a film seated apart from its part went under its face and
  vanished. `PathTracer.riders` seats a film (a batch BrickWorld marks
  `film`, `PartLibrary.sticks`) with what it lies on (`Stickers.lies_on`),
  and parts one film lies across as one (`seat_with`); the tracer's stage
  and the raster's played-with stage (`StudioRender._stage_model`) both.
  The probe sticks a green film on each of 10 red torsos, 10 red 2x4 bricks
  and across 4 pairs of 1x4 tiles, as a person does (`Stickers.face_at`,
  `Stickers.stick`), and draws Best in the product look from the front and
  the three-quarter view at seating 0, 1 and 2.5: every pixel 3 or more
  inside a film at 0 is the film's green seated, at most 1% missed (pre261
  missed 14% at 1 and 40% at 2.5; a glint on a tile's film at a glance is
  the rest); from behind no more film seated than at 0; Best frames
  averaged at 2.5 the same. The films are plain green: `print best probe`
  asks about their pictures.
- `print best probe` (`src/dev/print_best_probe.gd`, `tools/probe.sh
  print_best -- --pictures=DIR`, windowed on the GPU; stickerbest): Best
  draws a print's picture as the window does. The tracer once read a
  part's points, normals and corners only, so every print (PartPrints'
  TEXMAP, a person's sticker) came out blank in Best and on the desktop
  share card. Now `PathTracer.shape_of` keeps a printed surface's texture
  coordinates (`rounded` cuts them with its edges), `_atlas_for` lays every
  print's picture side by side (read from its file's bytes, the texture's
  `png` meta `PartPrints.build` gives it, never off the card), and the
  closest hit hands the raygen where in the atlas it hit (`Hit.print_at`,
  kept inside its own picture), which `surface_of` lays over the plastic as
  the window's ink. The browser's Best the same: `tracer_port.py` reads the
  shapes' numbers from `u_info` and the places from `u_normals`, as
  `page_tracer.js` packs them, so its fragment shader still uses 16
  textures (the least a card gives). The probe: two stickers made and
  stuck as a person does, a torso printed front and a tile printed on top
  (`PartPrints.make`), blue and yellow ink on white; the window and Best,
  front and top: Best keeps 90% of the window's blue and yellow (pre-prints
  0 of 19,163 blue; now all). `--pt-capture=DIR` writes the tracer's set for
  `node tools/web/tracer_bench.mjs page DIR/front OUT.png --js=...`.
- `sticker seat probe` (`src/dev/sticker_seat_probe.gd`, headless): the
  same in numbers, no card: `PathTracer.riders` with no sticker returns
  nothing; a film laid on a torso (`Stickers.laid_on`) at 60 places turned
  every way rides on it, and seated 1 and 2.5 its top stays 0.25 LDU in
  front of the face (seated its own way, as pre261 did, 0.16 and 0.76
  behind it); a film across two 1x4 tiles carries the second with the
  first and stays over both; a part placed at no size carries nothing;
  5,000 parts and 14 films sorted under 100 ms (12 here).
- `photoreal probe` (`src/dev/photoreal_probe.gd`, `tools/probe.sh
  photoreal`, windowed on the GPU; photoreal1, docs/RENDERING.md 5e): each
  shot in `tools/photoreal/shots.json` (six real bricks: a black 2x4, a red
  2x4 slope, a grey 1x3, a clear round 1x1, three 2x2s from above, a green
  plate's corner in macro; four real sets from 1985 to 1992, outside the
  realset holdout's years) opened alone and drawn at Best, Product, with
  the photograph's backdrop, focal length, angle, size, depth of field and
  roll, 256 samples, seed 1; each must be path traced (a card without
  Vulkan ray tracing fails it), at its size, and drawn. Pictures in
  `shots/photoreal/<tag>/`. Run bare, it then times the car at Best,
  Product, 1280 x 720, three runs (own time), the median at most 8.4 s
  (twice the 4.2 s of pathtrace's last measure); `-- --car` times only the
  car. `-- --tag=NAME --only=a,b --samples=N --yaws=0,90`; `--turns=0,90`
  and `--lighting=window,daylight` draw each shot with its light turned and
  lit each way, named `<name>_t<turn>_<lighting>`, to find where a
  photograph's light stood; `--raw` also writes each picture's light before
  exposure and curve, `<name>.exr`, and what it was drawn at, `<name>.json`
  (photoreal2, docs/RENDERING.md 5f). A shot may name what its
  photograph's part stands on (`surface`: 0 paper, 1 a matte desk; photoreal5, docs/RENDERING.md 5i), drawn as its backdrop's
  grain; `--without=KEY` draws a shot with one of its camera, wear or
  surface settings at none, to measure what each brings. An edited `.glsl`
  is drawn only after `godot --headless --path . --import`. `--draw=N`
  draws with the tracer's seed N (another draw of the same tree: its noise
  and lens samples only; photoreal6). `--cycles` also writes each shot's
  scene as drawn, read back from the render: `<name>.cycles.ldr` (the
  parts where they stood, seated, in LDraw's space) and
  `<name>.cycles.json` (camera, lens, tent or place, key, sweep, exposure,
  the camera's marks), for `photoreal cycles`. A shot may also name its
  photograph's camera processing (photoreal6, docs/RENDERING.md 5j):
  `sharpen`, an unsharp mask after the curve in the resolve (the share of
  an edge's step added back), and `jpeg`, the finished picture through a
  JPEG at that quality and back (StudioRender._through_jpeg); the close-ups
  carry 0.6 and JPEG 90, the sets none (the judge marked them down). The
  Product look's own are none (PRODUCT_SHARPEN, PRODUCT_JPEG 0), so a
  render outside the bench is unchanged; check a shot's picture differs
  from `--without=sharpen,jpeg`'s at its edges and in 8x8 blocks.
- `photoreal cycles` (`tools/photoreal/cycles/render.py` and its folder, photoreal6,
  docs/RENDERING.md 5j): the realism ceiling, a bench tool on this box and
  never part of the app or its build. Blender 5.2.4 LTS in
  `~/.local/opt/blender-5.2.4-linux-x64` and ldr_tools_blender 0.5.3 (MIT)
  in `~/.local/opt/ldr_tools_blender-0.5.3`; Cycles on the CPU (the card's
  HIP needs `/dev/kfd`, which this user cannot open). `heavy
  tools/photoreal/cycles/tree.sh SCENES PNG_DIR EXR_DIR DRAW [--samples
  1024 --sss 0 --studs Normal --resolution Normal --gap 0]` draws every
  shot whose scene `photoreal probe -- --cycles` wrote into SCENES:
  `render.py` imports the parts through ldr_tools_blender with its own
  materials (subsurface, smudged gloss, bevel, logo studs, 48-sided round
  parts, a gap between parts), lights them by the tracer's own tent formula
  or its HDRI turned as the tracer turns it plus the tent's key as a sun,
  the sweep as a shadow catcher, and writes the light as a multilayer EXR;
  `finish.py` (Blender's own Python: numpy and OpenImageIO) composites the
  backdrop as the tracer's catcher draws it and gives it the tracer's
  finish (softness, the white card's exposure, vignette, linear
  saturation, camera_curve, sRGB, grain) into `PNG_DIR/<name>.png`, ready
  for `photoreal.py solo`. `render.py -- SCENE OUT --check` builds a scene
  and draws nothing. `camera_pipeline.py FROM TO` puts a tree's pictures
  through a camera's sharpening and the photographs' own JPEG (90 for the
  close-ups, 75 for the sets; `--only sharpen|jpeg` one half).
  `photo_trees.py OUT` writes each photograph as the judge sees it as a
  tree of its own, as it is (a control) and through a 5-pixel median (the
  photograph side). `decide.py SOLO_JSON` tables a solo run's
  trees over their draws (labels `TREE_dN`): per round, close-ups and
  sets, called a photograph, each shot, the tells.
- `photoreal judge` (`tools/bench/photoreal.py`): the bench the probe's
  pictures are judged on. `pairs TAG` writes each render beside its
  photograph (cropped to the render's aspect, both the same size);
  `compare BEFORE AFTER --out DIR` writes photograph | before | after rows;
  `gloss TAG --out DIR` writes each close-up's highlight share and peak in
  its `gloss` boxes (shots.json) and its main faces' L* spread, photograph
  against render, to `DIR/gloss_TAG.json` and a table (photoreal3);
  `env -u ANTHROPIC_API_KEY python3 tools/bench/photoreal.py judge TAG
  --out DIR [--jobs 4]` shows a blind judge (Claude Code on the
  subscription, `judge.call`) the photograph and the render under opaque
  names, both as JPEG at 92, in both orders, and asks which is the
  photograph of real bricks and what gives the render away; each ask's
  copies are written under fresh random names in a fresh folder in the
  system's temporary folder (never a checkout, whose branch and commits
  Claude Code would show the judge) and taken away after its verdict
  (photoreal16: a blind name is a seed, byte-identical twins under two
  kept names scored 0.65 and 0.29 over ten verdicts each), and it writes
  `judge_TAG.json` (each verdict, its confidence, reason and tells; the
  pick rate and mean confidence for close-ups, sets and all). A render as
  real as the photograph is picked half the time; the bar is a lower pick
  rate after than before, judged the same day against a before drawn from
  a locked tree.
  `solo LABEL=DIR ... --name N --base LABEL --trials T --rounds R --out DIR`
  asks every picture alone, each verdict under its own fresh name and
  folder (the pictures it showed are kept in `DIR/masters/` by their
  bytes' hash); a LABEL given once a draw is one arm. It ends with
  `score`'s table, also `photoreal.py score SOLO_JSON... [--base L]
  [--merge-draws]` (several pools' verdicts together): each label's mean
  over its shots with a bootstrap 95% interval (shots, then verdicts,
  drawn again), each label against the base shot by shot (a picture the
  same in both arms counts as one), and every two labels sharing
  byte-identical pictures as twins, whose interval's half-width is the
  smallest difference the pool tells apart. Keep a lever only if its
  interval against the base is above 0.
  `colour TAG [--out DIR]` measures each close-up's faces
  (shots.json's `faces`, the photograph's box and the render's) as the
  trimmed mean of their CIELAB and prints and writes (`colour_TAG.json`)
  each face's CIEDE2000 from its photograph's; the bar is 5 on every main
  face.
- `motions panel` (Build, Motions…, once Pose and animate…; `src/ui/pose_panel.gd`,
  class `PosePanel`, in the column beside the model (`Main._tool_column`) so
  what moves is seen and no part to be dragged is under it; the
  owner's ask, 2026-10-20, docs/MOTIONS.md "What unit 2 built"). The list:
  the model's motions, a row each (chosen for Render animation by its radio,
  Play, Play backwards, Edit); Play all (`Motions.in_order`, each after the
  one it follows) and Loop; "Suggested from what moves" (`MotionPlayer.suggest`)
  with Keep; New motion. Play is `MotionPlayer.play` kept (one step), its
  frames drawn over the model (`BrickWorld.set_drawn`, 12 a second) and its
  words (`MotionPlayer.said`) in the status line. The editor: Name (rename is
  one step, AFTER follows it), Remove, Record (every Grab drag in the view
  sampled 30 a second, thinned to keys within 2° or 0.1 stud, from where the
  joint stood to where the drag kept it; at Stop the drags are undone and
  the motion is one step), Play, Play backwards, At (the time; the model
  drawn as the motion has it then, played to look), a slider for each of
  Grab's joints that moves (`MotionPlayer.movable`: Playable's first, a
  joint with no room for 10° either way left out; five besides its own until
  Show all), each moved through Grab live (`MotionPlayer.hold`, `step_to`) and
  let go a key at that time, and its keys on a strip (`PosePanel.KeyStrip`:
  pressed chosen, dragged moved in time, between them the time set), the key
  chosen Eased, Linear or Held, or removed. Every change is a "motions" step,
  and the panel reads the history each frame it is open (an int and a
  reference), so an undo or a session's define_motion shows at once. Closed,
  it does not process. Render animation draws the chosen (or edited) motion
  through `render_poses`, as render_motion does: Quick, 480 × 300 or 720p,
  12 or 24 a second; a browser downloads `<model>_<motion>.webp`; the desktop
  writes the frames, the WebP and, with ffmpeg, an MP4. pose_model's joints
  (`Poser`, `set_angle`, `joints_now`) and animate_model's keys
  (`animation`) stay on the class for MCP. `window.brickworksMotions` says
  the view, the motions, the suggestions, each joint slider's ends on the
  page, the time slider's, recording, playing, and the render's progress and
  file; `controls_by_name` names `motions_*` and `motion_*_N`. A sequence
  (unit 5) is a row like any motion; New sequence keeps one of every motion
  in Play all's order (`PosePanel.new_sequence`, one step, named "Show it
  all") and opens its editor (`_view` "sequence": Name, Remove, Play, Play
  backwards, its motions in order each with Up, Down and Take out, and Add
  from the model's motions; each change one step), named `sequence_*` and
  `sequence_up_N`/`_down_N`/`_out_N`. A sequence and Play all are played by
  `MotionPlayer.play_in_order`, each frame with every part
  (`MotionRender.whole_frames`). A rename renames it in every sequence.
  The status line is shown whole, the panel grown to it (`_fit`; trimmed
  with its words in the tooltip only when the window has no room).
  (`RenderOutput.add_frame`, at most three waiting). Under Compatibility
  every 3D draw of the set first draws, alone and one a frame, each thing in
  it that view has not drawn in that set-up (`_warm`: a batch per shader and
  mesh format, the sweep, the contact shadow; on a layer of its own that the
  lights are put on too), the card left to finish each (`GpuFence`) before
  the next; and every picture is read back only once the card has finished
  it (`_read`), so a read-back no longer holds the page while it rasterises.
- `page editor motions and simulate by finger` (`src/ui/page_editor.gd`,
  `src/ui/pose_panel.gd`, `src/ui/simulate_panel.gd`, `src/main.gd`, APP_UX8
  #14 phonepanels, against docs/app_ux8/phonewalk.md's counts): on a phone or
  a tablet (`Phone.on`) only; the desktop's layout and sizes are as before.
  The page editor (`PageEditor._lay_for_a_finger`, on its first open): its
  buttons and fields sized by `TouchSizing` (44 points or more, words at a
  phone's least), the corner that sizes an item a fingertip square on the
  corner (half outside the item, a 12-point mark drawn), the knob, its stem
  30 points, an arrow's handles and the rulers 44 points each; its words in
  taps (`Phone.touch_words`); the words field's select-all kept by the tap
  that brings a phone's keyboard up (`_keep_words_selected`); its words wrap
  at the screen's width, and every control and the page stay on the screen.
  On every screen, words typed are set as the selection leaves them
  (`PageEditor._select`: a tap on another item or Draw an arrow dropped
  them), and a change made while the page lays out is laid out again (the
  history is read before the lay-out, `_seen_history`). Motions: New motion
  and New sequence stand in the panel's header by finger, in the list view
  only (`PosePanel._build`: at the list's head they pushed Keep and Play below
  the fold, at its foot they were swipes down), and in the editor
  (`PosePanel._for_a_finger`) All motions, the name, Record and Remove are in one
  row at the editor's top (New motion does not focus the name there: a
  phone's keyboard would cover the sheet; a tap selects it to type over), the
  joints next, then keys, play and timing; a joint's key strip a fingertip
  tall, a key taken within half a fingertip; each view (list, edit,
  sequence) opened at its top. By finger Motions' foot (the hold, Render
  animation, its progress and last frame, the status) scrolls with the list
  under its last row, only the header standing still; the panel's room is
  what the tools' column shows, not the box in it, and its list's least is
  three rows (`PosePanel._least_list`); under the model on a phone held
  upright the sheet is no shorter than that (`PosePanel.least_tall`,
  `Main._size_tool_sheet`), the model giving up the difference, at most
  `SHEET_MOST` of their room (smalls7: on a 390 x 664 iPhone the list was
  under a row with the moved parts' strip and the assistant's bar shown).
  After each fit the panel's box lays it out again (`PosePanel._fit`), so it
  is as wide as the sheet: shrunk to its least it stayed a third narrower.
  Simulate (`SimulatePanel._for_a_finger`): Play,
  the cycle's slider and its angle under the title, the driver line after. A
  part tapped while Simulate still drives the last tap (turning, weighing,
  finding where it stops) is kept and made the driver once that is done
  (`SimulatePanel._wanted`, smalls4, APP_UX9 #7): on a phone's slow frames
  the stop search outlasted the tap, which was dropped. phonewalk's 3 taps
  for a new driver are its own: its first two land on the orrery's frame
  (Grab's handles list it; Simulate rightly refuses it), and a tap on a part
  that turns drives at once.
  A part dragged by a finger (a Grab on its joint, or a part dragged) stops
  the phone's hold timer (`Main._on_phone_hold`): a door swung while Motions
  records no longer opens 152 parts' actions over the panel. Measure's words
  to a finger are its own ("Measuring: tap a point, then another",
  `EditVerbs.ruler`). Probe: `phonepanels_probe`.
- `phonepanels probe` (`src/dev/phonepanels_probe.gd`): windowed, 390 x 844
  laid out for a phone at a browser's scale, through the sign-in screen with
  a throwaway account (.env), about four minutes; each act's presses counted
  as phonewalk_flow.mjs counts them and printed against the desktop's.
  1: the car's page from the timeline's Lay out the page… (tapped where its
  Booklet row shows, else run as More runs it): every control and the page on
  the screen; an item dragged, one sized by its corner from outside it, words
  added and typed over (6 presses at most), an arrow drawn by Draw an arrow
  and a drag (4 at most), Done, and opened again the words kept; every
  control, the corner, the knob and an arrow's handles measured. 2: 1484-1's
  doors: New motion and a suggestion's Keep in sight with no swipe, the
  suggestion kept and its Play in sight, then New motion (its name and Record in sight, the
  name not focused), Record, a door swung by a finger, Stop (8 at most): no
  sheet, the selection as it was, the keys kept; the editor opened again, a
  joint's slider in sight in a drag at most and dragged. 3: simulate_probe's
  gear train (an 8 driving a 24, put down by the probe: the orrery fixture
  reads locked since kinefuncs): Play in sight and tapped, the cycle
  scrubbed, the other gear made the driver by a tap; then phonewalk's orrery
  (orrery_two_planets.ldr) opened in Simulate and, while its first driver
  is still being turned and its stops sought, another gear tapped: it is
  the driver when that is done, in the one tap (smalls4). 4: Measure's
  words.
  Every target in each panel 44 points or more, those under printed.
  `--only=page,motions,simulate,measure` runs those sections. Pictures in
  `--shots=DIR`.
- `motions` and `playing motions` (`src/assembly/motions.gd`,
  `src/assembly/motion_player.gd`; docs/MOTIONS.md): a model's own named
  movements, "Open the doors", kept in its file as `0 !BRICKWORKS MOTION`,
  `MOTION_TRACK`, `MOTION_KEY` and `MOTION_DRIVER` lines in the head of the
  main model after the floor's, written the same every time (the save, the
  autosave, an export, an .io, a shared link's text) and read as the file
  opens (`BrickWorld.motions`; define and remove are a "motions" history
  step). A track's joint is found by its sub-assembly or its part's number,
  colour and place, and measured from where the model was built (AT, so a
  door saved open opens no further). Played through Grab (`GrabDrag.held_of`,
  a frame at a time, loops 3° at a time), it stops where it meets the model
  and says so by name and degree; kept, one undo step. Suggested from what
  moves (Playable). Over MCP: list_motions, define_motion, play_motion,
  render_motion (Render animation's path, `PosePanel.render_poses`);
  animate_model keeps its keys as the motion "Animation" and plays it once
  to render. In the window: `motions panel`. A sequence (unit 5): `0
  !BRICKWORKS MOTION "Show it all" SEQUENCE "A" "B"`, the motions it plays by
  name (`Motions.played_by`, `flat`, `seconds_of`), each from where the one
  before left the model, backwards in reverse order; a name the model lacks
  is kept and said, "passed over". AFTER lines are read and written as
  before and Play all follows them, but a sequence is never in a chain and
  nothing makes AFTER any more. play_motion's picture is from the view that
  sees most of what moves (`MotionRender.seen_from`, `best_view`: the
  lattice marched from each moving part toward each of StudioRender.VIEWS).
- `driving along a path` (unit drive, APP_UX6 #12; `MotionPlayer.Drive`,
  `drive_path`, `path_from`, `Motions.Path`): a motion's path, `0 !BRICKWORKS
  MOTION_PATH "Drive and turn left" SECONDS 7 EASE STRAIGHT 32 LEFT 90 RADIUS 24`
  with a `MOTION_WHEEL` line for each axle that rolls and a `MOTION_STEER`
  line for the steering, written after the motion's other lines. The whole
  model is driven along the ground, each leg straight so many studs (less
  than 0 backwards) or left or right so many degrees on a radius measured at
  the back axle's middle; each wheel's body is turned through Grab by the
  distance its own middle travels over its tyre's radius, and the steering
  is turned into each corner as far as its rack lets it, eased in and out.
  Played as any motion: drawn only in the panel and on a link, kept by
  play_motion as one step (Grab.commit of every part), backwards back to
  where it began. Suggested as "Drive and turn left" when the model has a
  wheel on a level axle on the ground. In the panel's editor, Where it
  drives: Drive along a path, a row a leg, Add a leg, Over, Eased, No path.
  Over MCP: define_motion path={legs:[{straight:32},{left:90}]}.
- `render open check` (`tools/web/render_open_check.mjs`): the Render
  dialog's first open in a fresh browser, from the toolbar, every frame from
  the press to the first draft timed in the page (the engine's frame
  callback, WebGL included, with the programs it linked counted apart), then
  a second open, closed and pressed again once the page is quiet. Fails past
  `--budget` ms (250) for a frame of either open, on no draft, or on a
  script error; `--port=N` serves the export there. It presses Render after
  the page has gone quiet and the app says the panel's renderer is made
  ready (`brickworksState.render_ready`, `RenderDialog.renderer_ready`,
  `StudioRender.warmed_up`), waited for up to `--ready-s` (180) and failed
  without it. The warm-up begins only after 3 s with nothing drawn and 3
  more once the panel is made, a thing a frame: on a loaded box the press
  that came 5 s after quiet came before it, and the open drew the sweep and
  the contact shadow itself, six programs and five in a frame, 285-431 ms
  (mcpreach and rel-m29x previews; a local export at load 23-31, 314 ms
  with 18 programs in the open, where at the same moment the build that
  says ready waited to 14 s and opened at 193 ms with 6, one a frame;
  webfaults, 2026-11-14). A build that does not say is pressed 5 s after
  quiet, as before.
  The desktop's half is `render_probe.gd -- --first-open`: the same two
  opens on the sample car, every frame timed, fails past `--budget` ms
  (100); left alone first as a person leaves it, or pressed `--at-once`
  before that, or `--during` the making ready while it waits for someone
  using the window (it must wait, and the press must not).
- `line art and comic looks` (APP_UX7 #22 lineart; File, Render…, Look,
  Line art and Comic, on a row of their own under As in the window and
  Product; `render_model` and `render_queue`'s `look lineart`/`comic`;
  `src/render/line_art.gd`, `LineArt`, `line_art.gdshader`,
  `line_normals.gdshader`; `RenderSettings.LOOKS`). StudioRender draws a
  line look's shot in one frame whatever the grade (`LineArt.underneath`:
  Quick, sharp, on nothing), the render's stage with its seam off
  (`set_edges_shown(false)`): lit as the window lights it (for the floor's
  shadow, its alpha), then flat (an even white ambient, no lamp, `room` 0:
  the plastic's own colour, prints and all). A copy of the stage
  (`LineArt.stage`, layer 1 << 18, shown only while it is drawn) is drawn
  in `booklet_codes` numbers, in `line_normals` (view-space faces) and in
  white clay (a matt StandardMaterial3D) in the set's light and the stage's
  shadows, into three viewports of its own sharing the set's world and
  camera. `line_art.gdshader` makes the picture: an outline 1.5 x a part's
  line where the model meets the page, a line where the number changes
  (one part meets the next), a third of it where one part's faces turn more
  than 30° and, in Line art, round a print (the flat colour 0.2 apart
  inside one part, not glass); the shade is the clay's linear light over
  full light (`LineArt.full_light`: what 90% of the model's clay pixels are
  darker than, the whole picture's clay drawn 256 across first), as
  halftone dots on a 45° screen (cell 1/150 of the short side, line 1/450,
  at least 2 px) from 0.9 of it down to 0.5, up to 0.6 of a cell, so a
  black part and a white one in one light get the same dots (the window
  lights black a third as much for its colour) and a model seen square on
  has its faces to the eye clean; Line art white paper inside, Comic the flat colour, 0.82 of
  it turned away, its dots 0.42 of it, black plastic lifted as the
  booklet's; round the model the backdrop's colour or nothing, the contact
  shadow (its alpha on nothing) in dots from 0.18 of it, its faint reaches
  left as paper. Every piece of a big picture
  drawn with a margin and on one screen (`origin`). An animation's moves
  are made on the copy too (`LineArt.move`), and it is made again after
  one. The window look and Product never reach any of it.
- `lineart probe` (`src/dev/lineart_probe.gd`, `tools/probe.sh lineart`,
  windowed on the GPU at 1400 x 900, `PROBE_SIZE=1280x720` too): through
  the sign-in screen with a throwaway account (.env). First Render's
  default (Good, window, 1080p) of the example car, the run's first
  picture, kept as `default_render.png`, and a small scene's Quick window
  (twice the same) and Product kept as `scene_window.png`,
  `scene_product.png`; `-- --reference=DIR` (the same probe run on an
  older build, its `--shots`) lays each beside the older's, byte for byte;
  the Good default to the pixel or within what one build's own two runs
  differ by (pre261 against itself: 19,682 to 29,551 of 2,073,600 pixels a
  level or two apart, the mean within 0.003 of a level, seeded or not; its
  light gathers over frames), so at most 2 levels, 5% of the pixels and a
  mean of 0.02. A Good render keeps some of the light it gathered for the
  next (a third render of the car a level darker all over), so only a
  run's first is laid beside another's. The Look row clicked as a person clicks: each look in the
  window with its words whole, the inked two on a row of their own, the
  note and the draft following; Render picture in Comic writes a coloured
  640 x 360 with black lines. The small scene (three red 1 x 2s in a wall, a
  white 2 x 4 under a tile, a yellow slope, a black 2 x 2) at 1280 x 720:
  Line art's paper white to the pixel more than 6 px from the model, only
  greys, the outline dark round 95% of the edge, the wall's two seams inked
  in 90% of their rows (front view), the white brick's face the window's
  light leaves darker more than 6% dots in 3 or more spots and its top
  under 3%; Comic red and yellow, outlined, seams inked, dots on the shaded
  face; on nothing every pixel clear away from the model, the model solid,
  its outline drawn over nothing, the contact shadow in 10+ dots; an
  animation frame with the white brick sent away leaves no ink where it
  stood; `render_model` lists both looks and draws `lineart`; a look there
  is not is answered with all four. Then 10036-1 Pizza To Go in both looks
  at 1080p (`lineart_set.png`, `comic_set.png`, `lineart_set_front.png`):
  look at them, lines a person would draw. Pictures in `user://lineart` or
  `--shots=DIR`, with `made_of_*.png`, the five pictures the scene's Line
  art was made of (lit, flat, codes, normals, clay), to look at.

## How to reach it

```sh
godot --path .             # right-drag turns, scroll zooms, F frames, O squares on,
                           # middle-drag slides or turns (a preference), , lists every key
godot --path . -- --shot=/tmp/model.png --model=models/car.ldr   # one render, then quit
godot --path . -- --booklet=/tmp/b.html --model=models/station.ldr  # the booklet, then quit
#   on the GPU: ~/.claude/claude-core/bin/gpu xvfb-run -a godot --path . -- --booklet=…
node tools/web/booklet_print.mjs /tmp/b.html /tmp/b   # print it: a4.pdf, letter.pdf, page-N.png
tools/shot.sh              # the screenshots used in the README and the site
```

## How to check it

Static: the project parse check only.

Runtime:

```sh
godot --headless --path . --script src/dev/camera_probe.gd        # the view controls do something
godot --headless --path . --script src/dev/controls_probe.gd      # every advertised key works
godot --path . --resolution 1400x900 --script src/dev/cursor_probe.gd  # the pointer in every state, and back
godot --headless --path . --script src/dev/glyph_probe.gd         # the font can draw every character shown
godot --headless --path . --script src/dev/instructions_probe.gd  # a booklet could be followed
#   covers the Technic ordering case via models/kart.ldr, a shed whose two
#   windows are one sub-model placed twice (a "2x" callout) and a figure, and
#   31009 Skaters House from vendor/omr when it is there
godot --headless --path . --script src/dev/held_steps_probe.gd    # worked-out steps pass the Tested mark's steps test
#   the fox, pagoda and robot as the designer saved them, red without the mend
godot --headless --path . --script src/dev/step_support_probe.gd  # every bundled model's own steps build from the ground up
#   each of models/*.ldr with 0 STEP lines: no step puts a part down with nothing under it
#   shown yet, the floor the finished model's lowest point (the steps test takes the first
#   step as standing wherever it is: the corner shop's step 1 was a brick 32 LDU in the air).
#   -- --only=NAME --tested --how=mend|planned|alone --write=DIR re-steps one that fails
godot --headless --path . --script src/dev/steps_score.gd -- --selftest  # the steps score's measures give known answers
python3 tools/minitest.py tests/test_steps_score.py                # ...and its maths (tau-b, intervals, samples)
python3 tools/steps_score.py run --which proof --out build/steps_score/proof   # ~10 min under heavy, then
python3 tools/steps_score.py report --out build/steps_score/proof  # the table docs/INSTRUCTIONS.md quotes
# the frames a builder feels at 100, 1,000 and 5,000 parts, desktop and browser
# (run bare: heavy, xvfb-run, serve.py and .env are its own business; the
# browser half needs build/web exported from this checkout)
python3 tools/bench/cadtask.py frames && python3 tools/bench/cadtask.py report
godot --headless --path . --script src/dev/playback_probe.gd      # the build animation: right bricks, in order, cheap
# nothing drawn standing still, every change drawn (on Xvfb: it moves the pointer)
MESA_VK_WSI_DEBUG=sw xvfb-run -a --server-args="-screen 0 1400x900x24" \
  godot --path . --resolution 1280x860 --script src/dev/idle_probe.gd
#   ...on the house; and on a big model, where a few frames for nothing are seconds
MESA_VK_WSI_DEBUG=sw xvfb-run -a --server-args="-screen 0 1400x900x24" \
  godot --path . --resolution 1280x860 --script src/dev/idle_probe.gd -- --model=res://models/castle.ldr
#   at the browser checks' size: at 1400x900 the bin's clipped-off shimmer was
#   off the window and drew nothing, at 1280x860 it drew every frame
#   on the GPU, for the card's time a frame: ~/.claude/claude-core/bin/gpu before it;
#   `-- --every-frame` runs it drawing every frame, as the app did
godot --headless --path . --script src/dev/mosaic_probe.gd        # the picture still looks like the picture, classic and Art
#   and as the person chose it (APP_UX6 #10): crop, colours, mixed plates, words
tools/probe.sh mosaic_window_probe -- --shots=DIR                   # the same in the app's window, signed in (.env); PROBE_SIZE=1400x900 too
#   -- --ldr=shots/art/galaxy.ldr writes the galaxy, to render corner, front and close
godot --headless --path . --script src/dev/art_counts_probe.gd    # every count Brick Art says reads right for one and for many
#   (smallwords): each element kind one and two as the dialog and a session
#   count them, the dialog's plates, colours, panels, relief and palette on
#   pictures that come to one and two, each in German, French and Spanish
#   found whole with its one said apart from its many
godot --headless --path . --script src/dev/art_plan_probe.gd      # an Art plan is laid as it says; a bad one is refused
#   no network: a canned plan over a tilted galaxy (sky smooth and flat, disc
#   round and one up, core three up, three stars by hand in glow, trans-clear
#   and pearl gold) checked stud by stud against what was laid, the palette,
#   made-in colours, one piece, the parts list; a plan that draws its own
#   SVG; two 2 x 2 round stars, each the top of its four studs and one piece;
#   17 malformed plans each refused with its fault named; make_art and
#   look_at_picture called as a design calls them (a bad plan leaves the
#   baseplate alone, a good one replaces it, panels as sub-assemblies, the
#   answer the picture plus what was measured and the checklist, laid again
#   under the same name revision 1 then revision 2 and told to stop); and
#   the dialog's Design with Claude. Ends "an Art plan is laid as it says".
# In a browser, on a local web export (tools/export.sh web, then
# python3 tools/web/serve.py build/web PORT --parts assets/generated/parts
# --delay 0, so the exact shapes are fetched as on a deployment; served
# without --parts the check has none and passes on the lattice alone, where
# rel-m274's preview, checked before its shapes had come, said 25 pieces;
# Assistant._checked waits for them in a browser): Make > Mosaic from a picture
# (typed, then Enter), a galaxy PNG it makes into the chooser, Build it, and
# brickworksState.art read for its parts, every one on the baseplate, one
# piece, Panel N#1 and Frame#1 in the tree; then a brief typed into the
# dialog, which must take it (the tool still Select, not Orbit from its O),
# and Design with Claude, which must close the dialog, open the assistant
# and, with no key, say so.
node tools/web/art_flow.mjs --url=http://127.0.0.1:PORT/index.html --out=shots/art_web
godot --path . --resolution 1200x800 --script src/dev/shot_probe.gd   # the render is of the model
godot --path . --resolution 1200x800 --script src/dev/booklet_probe.gd  # the booklet reads like one
godot --path . --resolution 1280x800 --script src/dev/booklet_stream_probe.gd  # the castle's booklet read as it is drawn
godot --path . --resolution 1280x720 --script src/dev/tworev3_book_probe.gd -- --tworev3-book=plainedit,plainswitch,midswitch,midedit,whole  # Instructions are of the model pressed on: the fox opened or a part deleted as the booklet begins or mid-draw stops it, nothing written, "Instructions stopped: the model changed"; pressed again, the whole booklet of the model now; whole the control (instrbind)
godot --path . --resolution 1280x800 --script src/dev/booklet_pdf_probe.gd -- --into=DIR  # the castle's booklet saved as a PDF and as PNG pages from its own Save buttons; --model=res://models/orthanc.ldr for the tower
tools/probe.sh pagesetup -- --into=DIR --against=BEFORE_DIR   # the booklet's page set up: A4 upright over MCP, US Letter by the dialog, a colour, a picture behind, a style to the gatehouse; a picture the file lacks said missing, a big picture kept for every paper (a panorama to what a page shows), someone else's worked file's notes kept, styles removed (a refused call taking none, a replaced one's picture gone) and gone in a new start, the old styles file untouched by looking, two windows losing no picture; BEFORE_DIR a run on the commit before; PROBE_SIZE=1400x900 tools/probe.sh pagesetup -- --dialog-only
tools/probe.sh booklook -- --into=DIR --against=BEFORE_DIR   # the booklet the designer's way: the gatehouse's own cover, header, footer, parts box frame, fill and corners, number and outline colours, read off the PNG and PDF; a style to booklet3's model in 2 actions; BEFORE_DIR a run on the commit before (the booklet's own the same to the pixel); PROBE_SIZE=1400x900 tools/probe.sh booklook -- --dialog-only
#   every step pictured and framed on the model, new parts in frame, a parts box
#   with a picture of every part, the shed's 2x callout with two arrows and its
#   figure, the turn sign behind a wall (plates against its back), plates a hand's
#   width away drawn on a stage of their own from the front (_find_apart),
#   the timeline's numbers = the booklet's,
#   and the app's own toolbar: Instructions after Timeline, pressed, writes
#   the booklet to Downloads (BookletMaker.open_when_written off, no browser);
#   the gatehouse (tests/fixtures/steps/gatehouse.mpd) in its author's steps:
#   pages numbered 1-6, each parts box what the author put in, the window a
#   3-step 2x callout;
#   leaves shots/booklet/{shed,house,turned,gatehouse}.html — print and look at them
# The author's steps: gatehouse.mpd and gatehouse_2025.io opened, saved (and
# the autosave), out to .io and opened again, every sub-model's steps as the
# author made them and the timeline the same; a part moved a step, saved,
# reopened, and undone. Ends "...an author's steps survive open, edit and save".
godot --headless --path . --script src/dev/io_probe.gd
# A one-part step edit on the Wizard's Tower (next, previous, a new step):
# under 300 ms of its own work each, the least of three tries (its time less
# what the main thread waited for a CPU; 900 ms at a load past the cores,
# where the work itself slows: 277-353 ms at load 30-48, 125-264 at 26-27,
# base 2.6-4.5 s), the plan after it the plan read afresh, the timeline
# drawn as writing every batch again draws it, the undo the file to the byte;
# the gatehouse's alongside (~2 ms). -- --into=DIR writes
# each edit's file, to cmp against another checkout's. Ends "every check passed".
godot --headless --path . --script src/dev/step_edit_cost_probe.gd
# ...and changed by hand: B, Next, Shift-] / Shift-[ / Ctrl-Z, Edit > Build
# steps > New step from selection, the timeline's Back, Merge with next,
# Earlier, Delete step, a copy pasted into the step showing, and ] alone still
# a colour. Every check passed is the pass.
tools/probe.sh steps3_probe   # (and handbuild_probe's author_steps, retired 12-11)
# The timeline draws exactly the parts of its step, however soon after it
# opens Next is pressed: nine 2 x 4 bricks a step each, with and without a
# reference picture, Next a frame apart or after a wait, TIMELINE_RUNS (5)
# each way; at step 4 each batch's drawn slots are the four bricks and the
# baseplate, and the window holds step 1's red and step 3's yellow. Pictures
# in TIMELINE_SHOTS. Ends "timeline_drawn: every check passed".
tools/probe.sh timeline_drawn_probe
# In a browser, on a local web export or a preview, the other places a drawn
# count goes up (BrickWorld.draw_first), counted off the picture of nine bricks
# stacked red and yellow: the assistant's design (answered in the page, no
# model called) as the build animation, after its stream drops, --runs times,
# and streamed; the toolbar's cut clicked up the stack --moves times, the
# bricks below the plane and the one it cuts drawn each time; the booklet's
# step N picture holding N bricks. 2026-11-01, SwiftShader: green at 1280x720
# and 1400x900, about 2 min a size with --runs=1. Each design, and a row of
# twelve (wide), is also held whole in the view as it ends: its red and yellow
# touch no edge of the view, nor the notices strip over its top (framewhole:
# red on 02f9fc66, the stack out of the top and the row off both sides; all of
# it 5 to 8 min a size with --runs=1).
node tools/web/drawn_flow.mjs --dir=build/web --out=shots/drawn [--size=1400x900] [--only=build,streamed,wide,cut,booklet]
# In a browser, on a local web export (tools/export.sh web, then
# python3 tools/web/serve.py build/web PORT, .env sourced): the gatehouse
# through Open > From a file, Timeline in Author's steps "Step 1 of 6", Next
# twice, a click on the yellow brick (brickworksLayout.targets now name the
# part), Shift-] -> "Step 3 of 5", Ctrl-Z -> "of 6", again, and File > Export
# > LDraw model read by Python: four steps, the yellow with the blue.
node tools/web/steps_flow.mjs --url=http://127.0.0.1:PORT/index.html --out=shots/steps_web
# Steps and the Booklet pressed while a model's parts still arrive (stepsload):
# on a local web export behind python3 tools/web/serve.py build/web PORT
# --parts assets/generated/parts --delay 2500 --compressed, each round a new
# signed-out visitor opens the Ice Cream Cart from a file and, its first 22
# parts standing and 14 on their way, presses Steps or the Booklet (a desk's
# tool bar Timeline or Booklet; a phone's More › Steps › Timeline or More ›
# Booklet › Booklet tools). The timeline waits for them (Main._steps_wait_for_parts,
# "Waiting for 14 parts…" on the working bar, Cancel or the same press again
# ends it) and comes up counting all 36; the Booklet's panel beside it at a
# desk, More's Booklet rows on a phone. Before, it was "1 of 22 parts".
node tools/web/stepsload_flow.mjs --url=http://127.0.0.1:PORT/index.html --out=DIR [--sizes=1440,390] [--rounds=5] [--what=steps,booklet]
# In a browser, on a local web export (tools/export.sh web, then
# python3 tools/web/serve.py build/web PORT): presses Instructions, follows
# the tab it opens, checks the booklet in it and prints it to booklet.pdf.
# Serve with --parts assets/generated/parts --delay 0 so parts come from this
# checkout. 2026-10-16, SwiftShader at load ~50: the car's booklet in 259 s.
# --model waits until the app says no part is still on its way
# (brickworksState.awaited): 7636's 372 took 146 s, and the old test (the count
# holding between two looks) photographed it at 324. Each frame of it drawn in
# SwiftShader at load 60-90 takes 5-14 s (a key turning the view), so app.png
# waits up to 180 s and is not a check. Its booklet did not arrive in 1,500 s
# here at load 40-90 (--wait=1500): a big model's booklet is for the preview.
node tools/web/booklet_flow.mjs --url=http://127.0.0.1:PORT/index.html --out=shots/booklet_web
BW_BYPASS=$VERCEL_BYPASS node tools/web/booklet_flow.mjs --url=<preview>/app --out=shots/booklet_web   # the app's security policy: only a deployment sends it
godot --path . --resolution 1200x800 --script src/dev/gizmo_probe.gd  # the corner says which way you face
godot --path . --resolution 1400x900 --script src/dev/colour_probe.gd # picking a colour recolours something
xvfb-run -a godot --path . --resolution 1400x900 --script src/dev/see_inside_probe.gd
#   the cut-away and x-ray: a closed room with a red brick inside, K and the
#   strip's slider dragged, X, Flip, Ghost; I with the brick selected and
#   inside a sub-assembly; clicks reaching it through both; the timeline with
#   both on; the booklet made with both on = made with both off; Orthanc timed.
#   Leaves shots/see_inside/*.png — look at the cut faces and the ghosts
# Cut away by a box, a sphere or a cylinder (APP_UX4 8): the car's cab cut by
# a box round its roof and windscreens, its lower knob dragged down two
# plates, the wheel, Esc, Grow and Shrink; the pixels that change against the
# car whole all inside the box's outline (or within the ambient occlusion's
# reach of it), the seat seen and clicked through it; drawn with its faces
# marked, caps and no inside face; the same for a sphere and a cylinder;
# Render and the booklet with the box on = with it off. Pictures in
# shots/cutshapes/<size>/: look at the cut faces, and changed_*.png (yellow
# inside, blue near, red outside: none). Then kept: saved and opened, its own
# file and someone else's step-free .mpd (headless), and --keep=DIR then
# --older=DIR on an older checkout, which opens each whole.
tools/probe.sh cutshapes && PROBE_SIZE=1280x720 tools/probe.sh cutshapes
# Cut away's strip in the model's room (APP_UX5 striproom): the car cut by a
# plane, a box, a sphere and a cylinder with Stress, the assistant and the bin
# opened as a person opens them (two orders), the bin and the assistant alone,
# and nothing beside the model: every control the strip shows inside
# Main._model_rect and the window, over no column or rail, clear of the key
# strip; each clicked where it is drawn does its job (the list opens, X/Y/Z,
# the slider, Flip, Shrink, Grow, Ghost on and off, × last); one line with
# nothing beside the model. The phone's and the tablet's own: the model alone,
# Stress, the parts beside it (tablet), by taps, every button a fingertip.
# Pictures in shots/striproom/<size>[_phone|_tablet]/: look at the strip.
tools/probe.sh striproom && PROBE_SIZE=1400x900 tools/probe.sh striproom
tools/probe.sh striproom_phone && tools/probe.sh striproom_tablet
# The timeline, the top bar and the status bar inside the window (APP_UX6
# timelinefit): the car, a wheel rim picked out, the timeline, Stress, the
# assistant and the bin opened in two orders at 1280 x 720 then 1400 x 900 (one
# window, made each size): after each, every control of the timeline, the
# menus, the toolbar and the status bar, and every column and rail, inside the
# window, 0 px past its right edge; Instructions clicked opens its Save dialog,
# Done clicked puts the timeline away; the model's room in the window 400 px or
# more; the same in the author's steps. The timeline alone, and as first met
# (the columns a first visit gets, then Build › Timeline), at 1280 x 720,
# 1024 x 768 and 1400 x 900: its row on one line with the find counted in it,
# Instructions and Done at its right-hand end, the find's field 110 units or
# wider and typed in where it is drawn. The
# tablet's: the parts sheet, the tree and properties' drawer, Stress and the
# assistant, by taps. Pictures in shots/timelinefit/<size>[_tablet]/: look at
# the foot of the window and its right edge.
tools/probe.sh timelinefit && tools/probe.sh timelinefit_tablet
tools/probe.sh cutshapes_kept -- --keep=/tmp/cut_kept   # then, the probe copied into an older checkout: tools/probe.sh cutshapes_kept -- --older=/tmp/cut_kept
# Saved views and Render presets (APP_UX5 #8): three views saved by Alt-V,
# the model saved, closed and opened, each back by its Alt-Shift key within
# 0.1° and 0.1 LDU; a key each under every preset; the queue's pictures of
# each the window's from there; view_model and render_model view= in one
# call; a preset chosen again in 2 actions. Look at shots/savedviews/.
tools/probe.sh savedviews -- --keep=/tmp/views_kept && PROBE_SIZE=1400x900 tools/probe.sh savedviews   # then, the probe copied into an older checkout: tools/probe.sh savedviews -- --older=/tmp/views_kept
# Lights in the model (APP_UX5 #7): Render's Spot over the car, kept over
# every save and back after an open; 0 px changed outside its cone, Quick and
# path traced, the floor beside the car lighter by 15%; a neon 1 x 1 lighting the plate round
# it in the Dark light; light_model over MCP. Look at shots/lights/.
tools/probe.sh lights -- --keep=/tmp/lights_kept && PROBE_SIZE=1280x720 tools/probe.sh lights -- --no-trace   # then, the probe copied into an older checkout: tools/probe.sh lights -- --older=/tmp/lights_kept
# Two fingers turned about each other (APP_UX6 twist): a quarter turn 90° ±5°
# round the up about what is between them, the model going round as the
# fingers went from above and below; a pinch, a slide and a drag as pre261's
# within 1%. Phone by its header, then a tablet's and the desktop's layouts.
# Look at shots/twist/.
tools/probe.sh twist_probe && PROBE_SIZE=1024x768 tools/probe.sh twist_probe --tablet && PROBE_SIZE=1280x720 tools/probe.sh twist_probe && PROBE_SIZE=1400x900 tools/probe.sh twist_probe
# View, Stress: a loaded 2x10 cantilever's root red on 1x1s, plain on 2x2s; a
# bare one and a bonded wall not red; nothing painted; the shipped models none
# red. Then in the window: the menu, the tint, what pointing says, Ask Claude
# to brace this only on a weak part, 75969-1 and 21318-1 (one part red at most)
# and Orthanc pictured in shots/stress/ — look at what reads red.
# The panel: the count as weakest_joints says it, the weakest first, each row
# and Next selecting and framing its part, the hotel 0 past working load.
tools/probe.sh stress_probe && tools/probe.sh stress_view_probe && tools/probe.sh stress_list_probe
# In a browser, on a preview (with .env sourced): an .lxf through Open > From
# a file, Orthanc cut from the toolbar and its slider clicked to just over
# Saruman's head, a double-click on him through the cut, I, K off, and a click
# on him through the ghosts. Pictures in shots/see_inside_web/.
node tools/web/see_inside_flow.mjs --url=<preview>/app --bypass=$VERCEL_BYPASS
godot --path . --resolution 1400x900 --script src/dev/finish_probe.gd # every finish drawn as itself
godot --path . --resolution 1400x900 --script src/dev/true_colour_probe.gd # black is black, greys are grey
godot --path . --resolution 1200x800 --script src/dev/highlight_probe.gd   # a glossy slope does not go white
# the same three on Forward+ and the GPU (the plain godot is Compatibility, in software):
~/.claude/claude-core/bin/gpu godot --path . --resolution 1400x900 --script src/dev/finish_probe.gd
# File, Render…: every grade the size asked, the model in it, the sweep white,
# a soft key shadow (measured by drawing it again without), the model as light
# and coloured as Quick (path traced, its gloss showing the white sweep, as
# coloured as a photographed place's light asks: x0.75), each HDRI as light as
# the three lights, transparent
# keeps the contact shadow, a 6-frame turntable as an animated WebP, Cancel,
# and the dialog through the menu writing a PNG, 24 frames, a WebP and an MP4.
# Both renderers: Good and Best are made differently on each.
godot --path . --resolution 1280x800 --script src/dev/render_probe.gd
MESA_VK_WSI_DEBUG=sw ~/.claude/claude-core/bin/gpu xvfb-run -a godot --path . --resolution 1280x800 --script src/dev/render_probe.gd
# one model at one setting, for looking at:
~/.claude/claude-core/bin/gpu xvfb-run -a godot --path . --resolution 1280x800 \
    --script src/dev/render_probe.gd -- --model=models/castle.ldr --quality=best \
    --size=1920x1080 --view=hero --lighting=studio --picture=shots/render/castle_best.png
# In a browser (SwiftShader), on a preview deploy, with .env sourced: the
# toolbar's Render, a draft, Quick 1080p and Good 720p downloaded, a 24-frame
# turntable downloaded and decoded, Best cancelled, and the page never waiting
# more than --stall seconds
node tools/web/render_flow.mjs --url=<preview>/app --bypass=$VERCEL_BYPASS --out=shots/render_web
# (also: a crane opened from a file with a motion in its head, rendered from
# Animation framed on what moves: "<model> Turn the turret.webp", 25 frames,
# decoded at 1280x720; tools/release/preview_checks.sh runs it as `render`)
# Any engine or script error fails it and is said where it lands, between the
# steps, with the lines Godot prints after it. To have its GDScript caller
# too, export with debug/settings/gdscript/always_track_call_stacks=true in
# project.godot (not committed): that is how reds13 found the draft's piece
# blitted into the last picture ("format != p_src->format" at Good and Best).
# File, Render's Animation pressed as a person presses it
# (src/dev/motions_render_probe.gd): 1484-1's doors as I see it and framed
# on what moves (every frame, frames that differ where the doors move, the
# sweep filling more of the frame framed on it, the second file numbered),
# All, in order (both motions, the gate closing last, redo kept), Cancel part
# way (nothing kept); 4096-1's boom framed on what moves filling the frame
# against the whole model's box; the same camera, the same places and the
# same pixels within the renderer's own as the panel's Render animation and
# render_motion. Pictures of the dialog at each window size.
tools/probe.sh motions_render_probe bench/results/motions4-2026-10-20
PROBE_SIZE=1280x720 tools/probe.sh motions_render_probe bench/results/motions4-2026-10-20 pictures
# Build, Motions…, a new motion on a crane: the turret's and the arm's
# sliders (Grab's joints), a click on the track a key, stopped short where
# the arm meets the turret and said; keys at 0, 1 and 2 s whose frames, read
# off the renderer's own copy, turn each joint through them; Render
# animation's frames, WebP and MP4
tools/probe.sh pose_probe
# Build, Motions… driven as a person drives it (src/dev/motions_panel_probe.gd):
# 1484-1's doors kept from the suggestion, played and played backwards; a
# gate recorded from a drag in the view, the model put back, one step, and
# played to where the drag left it; a key made linear and one put by a slider,
# undone; Play all and its undo; saved and opened again with the lines back;
# a motion a session defines shown in the open panel. 8808-1's steering kept
# and played both ways through its rack; the steering wheel recorded turns
# the arms when played; only joints that move offered; Render animation.
# The observatory: its copied "Show it all" removed, New sequence (undo, redo),
# Down, Up, Take out and Add each one step and undone, Play (99 frames, every
# part in each) and Play backwards to as built, saved and opened byte for byte.
# Pictures of each state; and again in a 1280 x 720 window.
tools/probe.sh motions_panel_probe -- bench/results/motions5-2026-10-20
PROBE_SIZE=1280x720 tools/probe.sh motions_panel_probe -- bench/results/motions5-2026-10-20
# The racer driven along a path (src/dev/drive_probe.gd): 8808-1's
# suggested Drive and turn left kept from the Motions panel, Play driving it
# in the window to where the path ends and Play backwards back, one step
# each; its two legs in the editor and a corner made right written as RIGHT,
# undone; define_motion path= a 32-stud
# straight and a quarter turn left; read from its frames alone, the back
# axle's middle goes 32 studs straight and round the file's radius within 0.1
# stud, ending turned 90 ± 0.5°, and each axle turns once for each round of
# its tyre (radius from the mesh) its middle travels, within 2%, rolling the
# right way; the file's lines byte for byte and the same drive played from
# it; play_motion kept on its floor, backwards back to the degree, two undos;
# render_motion's frames draw it across the frame; a ?motion=drive-and-turn-left link drives it in the viewer, its
# tyres turning. Section 10 (DRIVE_ONLY=arrive alone, DRIVE_PORT=N its parts
# host's port): the rims held back on their way, the drive kept, each rim
# put down in its tyre where the drive left the model, saved before and
# after and opened again with every joint found; Compare with the save made
# while they came finds nothing changed; kept, landed, undone and kept,
# undone, landed, redone, each rim in its tyre (0.00 LDU) and 4 of 4 joints,
# and so saved and opened again; the app's own file with a part the
# catalogue lacks, driven and kept, writes it with the part it stood with
# (drvrecheck F1, F3); and the drive played twice as one step a slice a
# frame (MotionPlayer.pace, as a link's press plays a sequence), the rims
# arriving between its two keeps: undone, redone, undone again and saved,
# each rim 0.00 LDU in its tyre with 4 of 4 joints (drvcheck3 L1; 3 fail on
# pre261 ee8773128). Pictures in OUT_DIR, named by the window's size.
tools/probe.sh drive_probe -- bench/results/drive-2026-11-07
PROBE_SIZE=1280x720 tools/probe.sh drive_probe -- bench/results/drive-2026-11-07
# A motion's name as the person typed it (src/dev/smalls12_probe.gd, smalls12
# camreview F2): written and read back with its inner runs of spaces kept, its
# quotes made single, in any script, and a sequence naming it plays it; a name
# that is only spaces round its words is trimmed at both ends, as it always
# was. The line's other words still split on any run of spaces or tabs: every
# motion line in the repo's models reads as the old reading read it.
# And an unedited save's kept file (ModelStore._kept_bytes, kbk3review L1):
# the file's bytes as read, its size the file's, never text (4 bytes a
# character); a Latin-1 file, a BOM and CRLF one and one with no last line
# end each saved back byte for byte by the fast path twice; neither a save
# nor an autosave holds a second copy; an edit saved is kept as its new
# file, and Undo saves the file as it was.
tools/probe.sh smalls12_probe
# The camera keyed in a motion (src/dev/camerakeys_probe.gd, docs/MOTIONS.md
# camerakeys): 1484-1, a new motion keyed by Key the camera at 0, 2 and 4 s
# from three views, three steps, each key the view's numbers; Play puts the
# window's camera within 1 LDU and 1° of each key at its frame (the probe's
# own sum from the line's AT, TURN, TILT, AWAY), upright all the way, the
# model drawn as it stands and no step kept; a wheel turn and a hand zoom
# part way put back with the status saying so; the view and lens given back
# at the end and at a Stop part way. render_motion and File, Render's
# Animation draw each key's frame from where it puts the camera
# (StudioRender.frame_shot); Turntable makes two LINEAR keys 360° apart at
# the camera's height and distance, filmed its first and last frames from
# one place and alike, the middle from the far side, the model in the middle
# of each; Undo brings the three keys back byte for byte. Saved, reopened and
# written byte for byte twice; another motion kept, the camera lines kept; a
# key's own spacing kept at an unedited save. On the doors' motion with
# define_motion camera= keys: a camera key pressed leaves its strip where it
# was; two camera keys and a door's Ctrl+clicked,
# Delete takes all three out in one step, Undo back byte for byte; a picked
# pair dragged half a second together, one step; Delete in the name field or
# after a press in the view takes none. render_motion camera={"turntable":
# true} on a new name: made and filmed in one call, each frame looking at the
# model's middle. On Orthanc, an 8 s turntable's 97 cameras worked out at Play
# in at most 16 ms and each frame's camera put and held in at most 1 ms (95th
# percentile); the window's own frame times against the view turned by hand
# printed, not held to. Pictures in OUT_DIR.
tools/probe.sh camerakeys_probe -- bench/results/camerakeys-2026-11-20
# What the animation audit found broken, on real sets (docs/ANIMATION.md;
# src/dev/animation_probe.gd):
# 31070-1's back window posed out and back stands where it was built, Play
# of a motion on it out and back moves nothing, animate_model on 8808-1's
# steering with the window zoomed far out spans over half its frame and its
# answer carries its frames, the panel then plays and renders the session's
# keys as the motion "Animation",
# Cancel stops a render, a part that meets the model at once is said, and an
# MP4 of 6 frames after one of 12 of the same name is 6 at 12 a second; and
# pose_model marks 8808-1's steering arms as having no room to turn. 15 of
# its 23 checks fail on 32bccfcc.
tools/probe.sh animation_probe
# A model's own motions on real sets (src/dev/motions_probe.gd): 1484-1's
# doors suggested and kept, 8808-1's steering both ways through its rack,
# 4096-1's boom lifted, 8841-1's chassis driven from its steering wheel,
# 31070-1's windscreen stopped and said; each defined over MCP, saved as .mpd
# and opened again with its lines byte for byte, played, reversed, rendered
# (a WebP and an MP4 whose frames move); a door saved open opens no further;
# a part taken off is said; an .ldr, an .io and the autosave carry them.
# The walk's observatory (tests/fixtures/mcpwalk3/small-observatory.ldr) given
# a real "Show it all" sequence: its line byte for byte, played in order and
# backwards to as built, rendered whole, a gone motion passed over and said,
# the AFTER chain still played, the back wall's panels seen best from the back.
# Headless it checks all but the renders.
tools/probe.sh motions_probe
# Every way of recording what moves, walked on five real sets, every answer
# printed and every file kept (src/dev/anim_walk_probe.gd: checks nothing;
# the audit's evidence)
~/.claude/claude-core/bin/gpu env MESA_VK_WSI_DEBUG=sw xvfb-run -a godot --path . --resolution 1400x900 --script src/dev/anim_walk_probe.gd -- --into=shots/anim_walk
# The first open of Render in a fresh browser, every frame timed (the engine's
# frame callback, WebGL calls in it, the programs it linked): fails past
# --budget ms (250) for any frame from the press to the draft, of the first
# open and of a second. --programs lists each program linked, by its
# #defines, and the frame it was linked in. A local export, served by it
# (on --port=N if given):
node tools/web/render_open_check.mjs --dir=build/web --out=shots/render_open
# The same on the desktop, on the card (Forward+): every frame from the press
# to the draft under --budget ms (100), both opens, the drafts left as
# shots/render/{first,second}_draft_<renderer>.png. A fresh XDG_DATA_HOME is a machine
# that has never rendered (no shader cache); --at-once presses before the
# panel has made its renderer ready, --during while it is waiting for a touch.
MESA_VK_WSI_DEBUG=sw ~/.claude/claude-core/bin/gpu xvfb-run -a godot --path . --resolution 1400x900 \
    --script src/dev/render_probe.gd -- --first-open
```

Proves it when: each exits 0 with no `FAIL`. `shot`, `gizmo` and `colour` also
leave an image — look at it; that is the point of them. So does `cursor`:
`shots/cursors/cursor_sheet.png` (every cursor at 1x and 2x on dark and light,
hotspot in red), `help_dialog.png` and `strip.png`. In a browser,
`node tools/web/cursor_check.mjs --url=<preview>/app` (`.env` sourced; a
`*.vercel.app` URL takes `VERCEL_BYPASS`; `--scales=1,2` by default,
`--no-wheel` skips the slow wheel-over-panels half) reaches every row of the
`pointer cursors` table with the mouse and keys, reads the canvas's computed
CSS cursor, names the picture by its pixels against the SVGs, checks its 1x and
2x decode to 32 and 64 px, and leaves `shots/cursors/web_<context>_<n>x.png`
with the computed cursor drawn where the pointer is (Playwright's screenshots
do not draw the pointer), `web_pictures_<n>x.png` (the pictures as the browser
decoded them from the CSS) and `cursors_<n>x.json`. (The wheel half
measures the view where the model is as each wheel turns: on a laptop,
opening the bin moves the model over, a region taken from before took in the
bin, and its list scrolling failed the check at 1x and 2x, 2026-10-12. And
with a part in hand a digit is a typed move, never a view: the check lets the
part go, presses 1 and takes it back with Q before walking into the sky, and
walks only inside the model's part of the window. Pressing 1 in hand typed
"1", the view stayed above the model, and the walk ended on the first build's
offer, whose button's pointer rightly won: m228.) A wheel step that fails,
or each with `--wheel-trace`, prints the app's view (distance, yaw, focus)
before and after the wheels, how many wheels reached the canvas, what the
page and the app have under the pointer, and leaves
`web_wheel_<step>_<n>x.png`. A canvas that lost its WebGL context (the
browser's GPU process ended: SwiftShader crashed under the check in rel-m340's
run and nightreds', 2026-11-24, and every print after read 0.00) is said so,
"not measured", and not judged by its pixels: run it again. So do `finish`
(`shots/finishes_<renderer>.png`, a row of one real colour per finish, and
`finishes_shot_<renderer>.png`, the same in the critique render) and
`true colour` (`shots/true_colour_<renderer>.png`, with the sampled boxes drawn). `shot` also times a
picture: under two seconds with vsync on, against the six seconds it used to
take, which is what made a design run give up on looking at itself.

## Gotchas

- **The first real LEGO Art run (2026-10-12), judged against 31212.** "a LEGO
  Art picture of the Milky Way galaxy", from the sentence alone, by Claude Code
  on the owner's plan (`--ask-claude-code`, Opus 5.5, 45 s, nothing billed):
  look_at_picture (none), then a plan with its own 64 x 32 SVG — a tilted
  spiral, two arms, a bulge and a core — regions for space (relief 0), arms
  (round, 1 up, trans-clear stars), bulge (round, 2) and core (smooth, 3), 14
  stars by hand. The validator refused it once, rightly by its rules:
  `palette[2] 85` (Medium Lilac, for the violet between the arms) was not an
  Art colour. Claude fixed it in one call by taking Magenta, and 2,070 parts
  on 4 x 2 panels landed in one piece. It reads at once as a spiral galaxy:
  a raised glowing core with cheese slopes up to it, round-tile arms, a calm
  black sky in courses, stars few and bright. Against 31212 it falls short:
  half the size (51 x 26 cm against about 80 x 40), two thick arms with hard
  edges where the set has many wispy ones, a near-empty sky, and Magenta
  dust lanes that read as a toy, not as a galaxy. Medium Lilac is now an Art
  colour (`MosaicArt.SOLID`); the same plan replayed offline with it lays the
  violet Claude drew (`shots/runs/artai_replay_after_1.png` against
  `artai_replay_before_2.png`). Claude looked at the face-on answer once and
  did not plan again; a second look is where the wispy arms would come from.
  The plans are in the session's transcript under `~/.claude/projects/` for
  the worktree, which is how to see what a run asked for.
- **With the look-and-revise pass, the same prompt again (2026-10-12).** Two
  reruns, 96 s and 113 s, each looked once and revised once, as told. The
  second, on the final code (upright face view): 6 x 3 panels (77 x 38 cm,
  31212's size), the drawing in SVG gradients, arms dark blue to white with
  soft dithered edges, a warm orange-to-white core three plates up, no
  Magenta, 43 stars of which 3 are 2 x 2 round tiles; 5,018 parts against
  2,070, buildable in one piece (checked again offline from the transcript's
  plan). Its measure said the raised subject spans 90% by 92% and the plain
  sky is 18%. Still short of 31212: two regular arms in an even ellipse where
  the set's are many and ragged, and the sky's 43 stars are fewer than the
  set's. Between its two plans it asked for Dark Azure (321) and was refused,
  as Medium Lilac was before; the modern colours the classic palette predates
  are now Art colours (`MosaicArt.SOLID`). Renders:
  `shots/runs/artai_milkyway_face.png` (before) and `artai_milkyway3_face.png`.
- **A viewport is cleared every time it is drawn, whatever its clear mode.**
  Best's frames were to be added into one viewport set to `CLEAR_MODE_NEVER`;
  after 64 frames it held the last frame's 1/64th, on both renderers. So two
  buffers take turns, each adding the frame to what the other holds, nested so
  the engine draws the scene, the copy and the sums in that order (a viewport
  inside another is drawn first).
- **Forward+'s float 2D buffers are half floats.** 64 sixty-fourths of a
  grey added up came out 0.502 where 0.51 was right, two steps of an 8-bit
  picture. The sums hold each frame's difference from the first, which is
  mostly nothing and adds up exactly; Compatibility's are 32-bit.
- **The sweep showed its back.** Drawn counter-clockwise from above, the
  floor was a back face; with culling off the engine turned its normal down
  and no light fell on it, so no shadow did either, and the probe's shadow
  check passed on the model's own shadows. Godot's front is clockwise.
- **Under Compatibility a light whose shadow-casters are all out of the
  picture is not drawn.** The sweep metered on its own came out without the
  key, a grey the metering "corrected" to a clipped white, and the key's
  shadow vanished from every render. The model is drawn and masked out.
- **Compatibility lights a sky in sRGB.** An HDRI's ambient tint came out
  several times too strong (a grey plate orange under the window's warm room)
  and its reflection laid a grey veil over every face once the exposure was
  metered up. In a browser an HDRI gives the light its direction, colour and
  shadows; the window's own sky stays what the plastic reflects.
- **In a browser drawing in software, every picture read back waited for the
  window's own frame.** SwiftShader in Chromium finishes everything queued
  before it hands a picture back, the window's model included, and a frame of
  that is seconds there (turning the view alone held the page 2.7-4.6 s). The
  render's slowest frames were each draft's first read-back, 8-13 s, until the
  window stopped drawing its model behind the panel. What was made new for
  every picture cost the same way and is kept now (above). Measured with
  `render_flow.mjs`, which prints each render's longest frame and what it
  was doing. On the preview of a3fc635 (2026-10-12, SwiftShader): the app
  turning its view 3.2 s; every draft and render after the first open at
  most 1.7 s; the first open 9.0 s; a 1080p Quick 3 s, a 720p Good 5 s, a
  24-frame 720p turntable 29 s.
- **The first open built eighteen shader programs in four frames.** Under
  Compatibility a shader is built for each way it is drawn, in the frame
  that first draws it so, and the set draws the bricks' shaders in ways the
  window never does (the key's orthogonal shadow pass, no light at all for
  the contact shadow's silhouettes) and has two shaders of its own (sweep,
  contact shadow). In SwiftShader each program is 10-100 ms of the page
  waiting, and every read-back in those frames waited for the card to
  compile and draw too: one frame held 11 programs and a read-back, about
  1 s (`render_open_check.mjs` on a local export; 9 s on a preview). Now
  `StudioRender._warm` draws each new thing alone, a frame each, before
  the draw that needs it, and `_read` waits on a fence before reading back:
  the longest frame of the first open 950-1,120 ms before, 115-237 ms after
  (2026-10-12, at loads of 14 to 60 on this box), the same 18 programs, at
  most 6 in a frame (the sweep: a new shader is built for all four of its
  draws at once, plus the ways it is drawn), and a second open's longest
  frame 220-300 ms before, 40-60 ms after. The first draft comes about 1.5 s
  later (5.5 s against 3.8 s), the dialog answering throughout. Two
  surprises on the way: a camera sees only the lights on layers it draws,
  so a thing drawn alone on a layer of its own was built for a set with no
  lights until the lights were put on that layer too; and a light's shadow
  takes in everything on its own cull mask whatever the camera sees, so the
  lights light and shadow the one thing while it is warmed.
- **A shader the engine has never drawn is built four ways at once.** Under
  Compatibility the first draw of a new shader, whatever it is drawn for,
  links its four variants (colour and depth, instanced and not) at the
  default specialisation, none of which a render then uses, and then the
  way it is being drawn; no warming within the open can split that. The
  sweep's first draw was six programs in one frame (four, its depth pass and
  its lit colour pass), the open's slowest, 136-140 ms at loads of 4-8 here
  (2026-10-17); the contact shadow's five in another. So the panel makes its
  renderer ready before it is first opened, while nobody is using the window
  (`RenderDialog._warm_when_idle`, `StudioRender.warm_up`): after it, the
  first open links 6 programs instead of 18, one a frame at most, its
  longest frame 88-91 ms, the draft 3.3 s instead of 3.8-4.3 s, and the
  draft pixel for pixel the same; the 14 programs moved to before the press.
  On the desktop the same warm-up takes the set's first-use shader compiles
  (90-133 ms in the open's first frame on a machine that had never rendered,
  41-66 ms once it had) out of the open: 19 ms, the warm-up's own frame 88 ms
  while nobody was using the window (`render_probe.gd -- --first-open`).
  Pressed before the warm-up (`--at-once`), an open is as it was.
  A second open's longest frame was a read-back, 170-800 ms, two of them
  (`readPixels`, 130-550 ms after the press): its fence had passed, and the
  read waited for the window's frames drawn after it, which GpuFence lets
  draw for half a second after a press to answer it (`GpuFence.ANSWER_MS`).
  `GpuFence.finished` now follows a fence that passes with frames drawn
  after it by another, until one passes with none: the second open's
  longest frame 243-266 ms before (one over 250), 34-42 ms after (three
  runs each, `render_open_check.mjs`, 2026-10-17), the first open's 85-94
  ms either way, both drafts pixel for pixel the same, the second draft
  1.9-2.0 s instead of 1.5 s (its reads wait out the half second). The
  desktop has no fences (`GpuFence.put` is 0) and reads at once: its second
  open 9 frames, the longest 16 ms (`render_probe.gd -- --first-open`).
- **A render's steps must make the engine draw.** The app may draw only
  what changed (IdleDraw's low-processor mode), and each step waits for the
  frame count to move; setting a viewport to `UPDATE_ONCE` is a change, a
  step that changes nothing would wait for ever. `StudioRender._quicken`
  turns low-processor mode off for the render and puts back what was there.
  On the web an assistant picture's read-back (`GpuFence`) stops drawing
  outright for up to 120 s, and a render overlapping one pauses until then.
- **Global illumination off a white sweep lights the model like a second
  sun.** At full strength the model came out half as light again as the
  window draws it, its reds pink; the key's floor shadow filled in. Hence the
  metering and `GI_ENERGY`/`GI_KEY`, and the probe's lightness and colour
  checks against Quick.

- **Under Compatibility a dark value written by a shader does not come back.**
  What the booklet's code pass writes is stored in eight bits of linear light
  and read back as sRGB: 4 came back as 0 or 6, 12 as 16, 20 as 25, and every
  value from about 60 up exactly. So the codes go out as levels from 64 up
  (`booklet_codes.gdshader`), and the tokens that prove a picture is fresh are
  light colours. The same pass under Forward+ is converted on the way out, so
  the shader writes the linear value there.
- **A booklet's pictures are JPEGs on the page colour.** WebP keeps alpha
  losslessly, and the castle's booklet was 96 MB with it; flattened, WebP
  made it 60 MB, but Chromium printing to PDF re-encodes anything but a JPEG
  without loss, and that PDF was 360 MB. As JPEGs the PDF is about the size
  of the page. Parts keep their alpha, in WebP: they sit on the parts box.
- **The corner of every picture carries the tokens** that prove it was drawn
  for the state asked for (`BookletStudio._drawn`). The ink shader once ringed
  them as if they were a brick, a dot at the corner of every part in every
  parts box; the corner is blanked now.
- **Reading a picture's pixels in GDScript is the slow part.** A walk over
  every pixel of a page-sized code image was 1.5 s a step and most of the
  castle's ten minutes; it is read at a sixth of its size now.
- **The build animation froze the page on a big model.** The owner asked the web
  app for a Falcon Heavy (4,242 parts) and it "damn near froze my computer".
  Measured on that model on the desktop GPU: every submit and every edit replayed
  the whole model; planning the booklet's order took 15.5 s in one frame; each
  step called `show_only`, which walked every brick and flushed at once, and
  every flush emitted `rebuilt`, where `Main` asked whether the model stands —
  4.4 s a time, about once a step. 848 steps of that is most of an hour, and in
  a browser the tab stopped answering the connector ("The Brickworks tab did not
  answer in time"). Now only new bricks play, a step is a count, the stability
  line is worked out only when `BrickWorld.revision` moved, and
  `Stability._check_levels` is one pass up and one down (3.3 s to 0.1 s on that
  model). `tools/web/freeze_check.mjs` times the same design in a browser.
- **The model came up long after Claude said it was done.** The owner designs
  from claude.ai with the Brickworks tab out of view. The connector keeps the
  app running there, and it went on drawing every frame for nobody, then
  played the whole build animation for nobody. Measured on the build before
  2026-10-11 (`arrival_check.mjs`, SwiftShader):
  - 300 parts: drawn 26 s after being looked at, 20 to 23 frames in;
  - 2,000 parts: not drawn after 10 minutes, at 7 to 10 s of the app's own
    work a frame;
  - 4,242 parts: not drawn after 10 minutes, at up to 60 s a frame, and the
    submit itself went unanswered.

  Now every one of them is drawn in the first frame in view, in view or
  out, on under 30 ms of the app's own work.

- **The two renderers do not light in the same colour space.** Forward+ lights
  linear values and converts on output; Compatibility (the web build's) lights
  the sRGB values themselves and writes them out as they are. Measured: a
  shader writing linear 0.214 shows #7F7F7F under Forward+ and #363636 under
  Compatibility. So the shader linearises only under Forward+
  (`BrickWorld._linearise_colors`), and twice the light doubles an sRGB value on
  the web where it moves it a fifth of the way to white on the desktop. The
  same lights washed every grey to white on the web; `BrickWorld.light_energy`
  is the one place that compensates. I believed the opposite for an hour and
  removed the switch; the measurement put it back.
- **Under Compatibility a light that casts shadows is far stronger than its
  energy says.** It is drawn as a pass of its own: with the sun's shadow turned
  off the lit greys dropped from L 0.74 to 0.57 at the same energy, and a sun at
  a ninth of its energy added what all of it adds under Forward+. So the sun
  gets 0.11 there and the other lights 0.6 (`light_energy(…, casts_shadows)`).
  Measured on the desktop's Compatibility renderer and then seen in Chromium on
  a local web export: the greys, black, red and blue read the same.
- **The finishes' own light is linear, and Compatibility writes sRGB.** A
  mirror's floor of 0.09 is a mid-dark grey under Forward+ and black under
  Compatibility, its sky white in both: chrome on the web was white faces and
  black holes. Every finish's emission is worked out in linear light and
  encoded for Compatibility at the end of the shader.
- **Black read as navy, and the colour data was not the main reason.** Every
  lit face got about three times its own colour (dark bluish grey #646464 came
  out #BDBFC2), the sky it reflects and the ambient were blue-grey, and the
  fill was cool. Black's small blue tint, multiplied by three, was slate blue
  (#3F5D77 on top). Fixed in the light (a third of it, neutral) and in
  `PartLibrary.shown_for` (dark, nearly grey values lose most of their tint);
  the palette data is untouched, and the saturation/contrast adjustment went:
  red's lit front reads #CC0014 against LEGO's #C91A09 without it.
- **The seam's highlight on dark plastic never reached black.** The cut was
  linear luminance 0.02 and black is 0.0214, so black got the dark seam it
  could not show. It is 0.025 now, judged in linear on both renderers.
- **A flat face reflects one direction.** Chrome against a studio fixed in the
  world came out the same grey from most angles. The studio in
  `plastic_body.gdshaderinc` is held to the eye: tops of bricks mirror the
  bright overhead, faces turned to you mirror a dark floor, studs carry bands.
  Chrome needs that contrast; the engine's own sky reflection is kept small on
  metals because it washes the dark faces out.
- **Flecks finer than a pixel crawl.** Speckle, glitter, opal and metallic flake
  fade to their average when a fleck is under about two pixels, and glitter's
  flash fades with it. Derivatives are taken outside the per-finish branches.
- **The palette's swatches are filled rectangles only.** Drawn with polygons,
  circles and lines, 84 swatches cost 149 draw calls a frame (2-4 ms on a
  200,000-brick model, more than the finishes cost in 3D); as rectangles the
  whole frame is 431 draws against 463 for the old 44-swatch row.
- **A probe that waits in the `heavy` queue runs whatever code is on disk when
  it starts.** On a loaded machine that is minutes later. Do not edit while
  measuring, or the numbers belong to neither version.

- **The cursor is read back from the display server, which a headless run
  does not have.** `DisplayServerHeadless` answers "arrow" to every shape, so
  `cursor_probe` runs in a window like the ones below. It asserts both the app's
  state (`Cursors.shown()`) and `DisplayServer.cursor_get_shape()`, because the
  default shape only shows where no control is under the pointer, and a state the
  window never showed is the bug. Run headless it stops at once with one
  failure that says so: before that it ran on and failed 107 checks, which an
  integrator read as a broken merge (2026-10-12). The suite's way is Xvfb at
  1400 x 900 (`tools/check.sh`), 231 checks.
- **A slide moves the model under a still pointer by however far the warped
  system pointer and the probe's events add up to**, which varies with the
  machine's load. After Space-drag the probe once expected "select" at the
  middle and found the middle on a part's edge, two failures in three runs on a
  loaded box. It now goes back over a part (`_part_point`) before letting go
  of Space.
- **Godot picks the cursor shape when the pointer moves.** Anything that changes
  what is under a still pointer — a dialog closing on Escape or Done, Tab folding
  a panel — left the old shape (the Done button's hand) until the mouse was
  nudged. `Cursors._input` marks a recheck on every key and button release and
  `Viewport.update_mouse_cursor_state()` replays a motion where the pointer is.
  **That replay never reaches GDScript**: Godot marks a motion it makes up
  `DEVICE_ID_INTERNAL` and `Node._call_unhandled_input` drops it, so it fixes the
  interface's shape and not the model's ghost. `Cursors.looked_again` has
  `Main._hover_again` re-aim the ghost itself; without it, after a box the pointer
  said "arrow" where a click would place. It aims at `get_mouse_position()`,
  which for the root window is the system pointer, not the last event — so
  `cursor_probe` moves the system pointer too (`Input.warp_mouse`), only under
  Xvfb, and `check.sh` always runs it there. The same replay is asked for on
  every change of state, because in Chromium `Input.set_default_cursor_shape`'s
  own replay did not land: after the wheel's moment the page said "place" and
  the canvas showed the zoom glass until the mouse moved. And whenever the
  control under the pointer changes, because a panel keeps from the model the
  motion that crossed into it: the ghost stayed drawn at the panel's edge, and a
  browser check read its going away as the view moving.
- **Six of these need a display** (`shot`, `gizmo`, `colour`, `feel`, `cursor`, and
  `marquee` in [building](building.md)). A headless run has no rendering device
  for the SubViewport, so they are last in `tools/check.sh` and flash a window
  open. **They no longer need a desktop session**: `check.sh` tries `xdpyinfo`
  first and falls back to `xvfb-run -a` when there is no display, which there is
  not from a detached shell, after the screen locks, or on a machine nobody is
  sitting at. Without it the six fail with "X11 Display is not available",
  which reads like a broken probe and is not. Rendering works the same there and
  is faster — a frame costs 124 ms on Xvfb against 989 ms on the compositor.
  A design run can have one the same way:
  `MESA_VK_WSI_DEBUG=sw xvfb-run -a --server-args="-screen 0 1500x950x24" godot --path . -- --ask=…`
  **With that env var**, or the real GPU is not used at all: Xvfb cannot hand the
  driver a buffer to present, so Godot falls back to lavapipe and draws on the CPU
  — a ten-frame scene cost 8.6 s of CPU against 0.33 s with it. `check.sh` sets it
  for the on-screen checks already; a design run has to be given it by hand. Every
  Voyager benchmark on 2026-10-03 was measured without it, so those picture
  timings are pessimistic.
- **Only what writes to the RenderingServer is drawn.** In low-processor
  mode (`IdleDraw`) a change made any other way is not on screen until
  something else draws: there is none in the app today, but a value written
  every frame "to be safe" is a frame drawn every frame, and
  `RenderingServer.frame_post_draw` awaited with nothing changing waits until
  something does. Set what changed, when it changed. `idle_probe` names the
  node whose processing draws frames for nothing. Nor may a shader reading
  `TIME` sit anywhere on the window: Godot culls a canvas item only once it
  is off the window, not when a scrolled parent clips it, and the bin's
  waiting tiles below its fold drew every frame at 1280 x 860
  (`ThumbTile.in_sight`, 2026-10-11).
- **A window nobody is looking at runs at one frame a second.** Measured on this
  machine: 989 ms a frame with vsync as shipped, 20 ms with it off. Everything in
  these probes is counted in frames, so the 150-frame wait for the catalogue was
  two and a half minutes of nothing, and a picture — six frames — took six
  seconds at *every* model size from one brick to four hundred. The model was
  never the cost. So: `ModelShot.take` turns vsync off for the duration and puts
  it back; a run driven from the command line turns it off for the whole run
  (`_unthrottle_if_nobody_is_watching` in `src/main.gd`, because the command
  socket polls in `_process` and every tool call waited up to a second each way);
  and the windowed probes turn it off at start-up. An interactive window is left
  alone — a CAD program spinning at four hundred frames a second is a laptop fan.
- **A picture is capped in seconds, not frames.** Ninety frames is half a second
  on an idle machine and ten minutes on one running four other copies of the
  engine, which is an ordinary afternoon here. The relay gives up at three
  minutes, so a slow picture is not a slow picture — it is a design left blind,
  and a real run said so: "every request timed out, so I haven't checked those
  proportions by eye." `give_up_after` is twenty seconds, and then the caller
  draws the letters, which show the plan and an elevation and hide nothing. A
  worse picture beats no picture.
- **`shot_probe` puts vsync back on for its speed check, deliberately.** A check
  that measured its own fast setting would pass however slow a picture really is.
  It asserts under two seconds with vsync on, which is the condition that broke a
  real design run.
- **`glyph_probe` exists because a missing glyph is invisible.** It also reads
  every string literal in `src/ui/*.gd` and `main.gd`, because text that only
  appears at runtime (the run card's ticks) was never in the tree it walked. A character the
  font cannot draw shows as nothing at all, and nothing is what an empty label
  also looks like.
- **Framing uses `_built_bounds()`**, not the world's bounds; the baseplate is
  scenery and would frame the scenery.
<!-- covers: cli:openframe probe -->
- **Every open frames its model as Fit does** (`Main._frame_opened` on the
  bar's `opened`, which every caller of `ModelBar.open_with_progress` emits:
  File › Open's cards, Recent, the library, a session's open_model).
  `open_with_progress` alone frames nothing: a probe that opens with it and
  no `opened` sees the model before's zoom (the go-kart tiny after the
  orrery). Proof: `PROBE_SIZE=1440x900 tools/probe.sh openframe_probe
  --pictures=DIR` opens the house, the go-kart and the orrery in turn by
  File › Open's cards, dark and light, each whole in the room and within 6%
  of Shift+F's framing.
- `_ground_for_the_model` must not be called inside the `built` signal — it
  rebuilds the ground from inside the signal that says the ground changed, and the
  run hangs with no output. `call_deferred` it.

## The seller's booklet and pack (sellerbook, 12-10)

<!-- covers: ui:the seller's booklet and pack -->

- Turn and flip signs: `BookletMaker._sign` marks a step whose view turns 60°
  or more round (`TURN_ROUND`, `>=` since sellerbook), more than 45° up or
  down, or whose picture's up turns 60° or more; one turned upside down
  (`_flipped_between`: the picture's up more than 90° from the step before's,
  OVER or an author's ROTSTEP roll) gets `Booklet._flip_sign` (`<g
  class="flip-sign">`: a level axis and one upright ring) instead of the turn
  sign. The page editor draws it plainly; its Put back takes either off
  (BookletLooks "sign").
- The parts list at the back (`Booklet.parts_pages`, `_parts_page`): every
  lot by colour then size; under each `Booklet.lot_label`: the LEGO element
  number, else "BL " and BrickLink's number where LDraw records one
  (`PartLibrary.shop_part`, the shop's name in any case since sellerbook:
  8,704 parts say "Bricklink"), else the part number. Its first page says
  "N lots, M pieces". tools/rebrickable.py joins a print by LDraw's own
  "Rebrickable N" keyword (tests/test_rebrickable_elements.py); the shared
  elements.json takes it only at the next tools/refresh_catalogue.py.
- Seller's pack: Booklet's More › Seller's pack for Rebrickable… (`booklet_to
  "seller"`; desktop `Main.seller_pack` asks for NAME_rebrickable.zip, draws
  the booklet into user://booklets with no browser, then
  `_save_seller_pack`; web: the frame, then a download). One read of the
  booklet into the PDF and the first page as the cover (`BookletPng.one_page`
  at 150 dpi), ShopLists.rebrickable_csv and `ShopLists.rebrickable_check`
  (NAME_check.txt: lots left off, stand-in colours, prints by LDraw's number).
- New booklets (Page setup, under the styles): `BookletSheet.choose_for_new`
  (ShellPrefs `booklet_style`); `BookletSheet.of` gives a model with no page
  of its own that style (`for_new`, cached under a lock); `Shell.page_setup`
  gives it the style first on its first change, one undo.
- Proof: `tools/probe.sh sellerbook_probe --pictures=DIR` (1280 x 800): the
  corner shop's marks at every turn, its 180 lots and 797 pieces each under a
  number, one press for the zip, its CSV checked against
  vendor/rebrickable/parts.csv.gz, New booklets on the car; pictures of the
  pages, the zip and the menus, dark and light.
