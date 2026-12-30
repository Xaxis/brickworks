# The app's design system

The studio draws every panel, dialog, button and field one way, from one Godot
Theme and one set of component scenes. It did not (measured 2026-12-06, owner:
the panels and modals are "inconsistent and ugly"): there was no Theme resource
at all, 1,736 colours, sizes and boxes were set on one control at a time
(`add_theme_*_override`), 179 boxes were drawn by hand (`StyleBoxFlat.new`), 97
places used the engine's own grey AcceptDialog and ConfirmationDialog, and the
whole interface was built in GDScript with one scene. Each unit styled its own
controls. The UI inventory (bench/results/rethink-2026-12-06/uiinventory/) shows
what that made: of 74 dialogs and panels opened, titles from 14 to 20 units,
Escape closing some and not others, a primary button that is sometimes the
first, sometimes the last and sometimes a tab, and Share taking 5 s to draw.

This is the foundation (unit themecore): the tokens, the two themes, the
components and their gallery, and a check that stops the hand-styling growing.
**It changes nothing the app shows yet**: the project's `gui/theme/custom` is
unset, and the screens move onto it one by one ("Migration", below).

    ui/theme/bw_tokens.gd          BwTokens: every colour, size, corner, shadow and motion
    ui/theme/bw_theme_builder.gd   BwThemeBuilder: the roles, made from the tokens
    ui/theme/make_themes.gd        writes the two themes (and --check: are they the tokens'?)
    ui/theme/brickworks_light.tres, brickworks_dark.tres   generated; never edit by hand
    ui/theme/brickworks_light_touch.tres, brickworks_dark_touch.tres   the same, a finger's targets
    ui/theme/bw_theme.gd           BwTheme: which theme, the motion, warm()
    ui/theme/fonts/                Inter, three faces (SIL OFL 1.1)
    ui/components/                 BwDialog, BwSheet, BwPopover, BwToast, BwDock,
                                   BwToolbar, BwToolGroup, BwField, BwSegmented, BwSurface,
                                   BwFace (a person, as the site draws one), BwSplit (a
                                   panel's stacked regions)
    src/dev/ui_gallery.tscn        every role and component in every state

## The rules

- **A control takes a role, never a look of its own.** Set its
  `theme_type_variation` to a role below. No `add_theme_*_override`, no
  `StyleBoxFlat.new()`, no `theme_override_*` in a scene. A look the system
  lacks is a token in `bw_tokens.gd` and a role in `bw_theme_builder.gd`, then
  `make_themes.gd`, in the same commit.
- **A question is a BwDialog** (a BwSheet on a phone, which `BwDialog.create`
  chooses). Never `AcceptDialog` or `ConfirmationDialog`.
- **One surface at a time.** A dialog opening puts any popover away; a popover
  opening puts another away. Never a dialog on a dialog: a second question is
  the first one's next step, in its body.
- **Motion from the tokens only** (`BwTheme.tween`, `BwTheme.eased`,
  `BwTheme.duration`): nothing moves under reduced motion (`BwTheme.reduce_motion`):
  Settings' Reduce motion, which wins, or an OS that asks for less, through
  the engine (1) or a browser's prefers-reduced-motion. The engine's -1 (it
  cannot say: the web, Linux) is no preference, so motion plays there; a
  headless run keeps still (motionfix, 12-26: read as a bool, -1 had kept
  every motion still on the web and on Linux).
- **Every control has a name** a screen reader says (its words, or
  `accessibility_name` for a picture alone), and the keyboard reaches it.
- **A bar is one line, and gives way by priority** (appbar, 12-11). Never a
  second row, never a control under another. The app bar keeps the logo,
  Share and the account whole at every width; short of room it gives way in
  this order: the Claude chip's words (shown only where the row has them to
  spare with every tab whole; its dot, the words in its tooltip, stays at
  every width: whoever has the assistant acting on their model always sees
  it); the search to 200 saying "Search" (the History's chevron with
  it) while the tabs would not all stand whole, then to its picture alone
  while they would not all stand at a fair seven letters
  (`DocTabs.WORDS_LEAST`); then the menus' words into one Menu, and Simple |
  Full into one toggle, before fewer than two tabs would stand whole, counted
  as the strip lays them (`DocTabs.whole_in`); only then a tab into ⌄, and
  the tabs left standing share the room the others leave, up to whole. Narrower still, the fold
  table's rows (src/ui/studio/folds.gd). Each step is worked out from the row
  as the folds alone have it (`ModelBar._needs_with`, `_fit_mark`), never
  from what it gave last, and asked at every fit of the row, not only when
  the window changes: new words on the chip once wrapped the account under
  the logo. `src/dev/appbar_probe.gd` holds it at 1280 to 1920 and a tablet's
  sideways widths, 1, 3 and 6 tabs, signed in and out, chip on and off, both
  themes, English and German.

### Closing: one law for every surface

The UI inventory (bench/results/rethink-2026-12-06/uiinventory.md, its
contact sheet uiinventory/contact_sheet_desktop_full.png) opened the 39
surfaces of the desktop studio: 17 variants in 8 families, 14 corner radii,
8 title sizes, 5 ways to close, and Escape doing nothing on Library, My
collection and Settings (whose own file closes Keys on Escape), Cable/hose,
the tour, the split view, the side panels and the phone's sheets. Every
surface moved onto the system closes BwDialog's way, and nothing else does:

- **Escape always closes** the newest surface (a popover before the dialog
  under it), answering DISMISSED. No panel keeps a list of its own, and none
  lets Escape through to the app.
- **One close control**, the × at the right of the title row (IconButton,
  named "Close"): never a second Close or OK at the foot beside it.
- **The answers at the foot**: together at the right, the secondary then the
  primary, in that order on every platform (the engine swaps them on
  Windows; ours do not); a third answer ("Don't save") alone at the far
  left. A panel's own foot is `BwDialog.foot` and stays under its scrolling
  body (uxfixE: Feedback had Cancel at the far left, Render four primaries
  in a row).
  On a phone they stack, the primary first. An answer is a verb ("Delete",
  "Publish"), never OK; a surface that only shows something has no answers,
  only its ×. A mode left for the whole model (the timeline, Build it, a
  sub-assembly) keeps Look.DONE ("Done") in its bar, which is not a surface.
- **A click beside it** closes a dialog that asks nothing typed and nothing
  that cannot be taken back, and every popover; a dialog with fields, or
  with a danger answer, keeps it off (`close_on_outside`).
- **Unasked: no surface the app raises on its own takes the press a person
  is making** (modals1, 12-11). sharefix found Simple's "can't change this
  model" up 1-2 s after an open: its dim took the next press, on Share,
  which only closed it, and Share opened nothing. So, for anything raised at
  no press (an open's offer, another tab's save, a newer build, the start's
  screens, a network reply, a timer):
  - a question **nobody needs to answer** is a BwToast (with its one act)
    or a line in the bell's list, never a dialog: the update's Reload,
    Simple's Open in Full;
  - one that **needs an answer** is a BwDialog marked `unasked = true`: for
    its first second (`BwDialog.UNASKED_GRACE_MS`) its ground takes no
    press, so a press beside it goes on to what is under it (Share opens, a
    part is selected) and the question stays up to be answered; a press
    still down holds that moment on; a field being typed in as it comes
    keeps the keys. Past that second it holds the window as any dialog
    does. A door the app waits behind (a first visit's welcome, a Build
    together invitation, the sign-in gate) may instead keep
    `close_on_outside = false`: a press beside it does nothing and never
    closes it;
  - a screen or list of its own does the same (Welcome back and the bell's
    list opened by the start put themselves away at a press beside them in
    their first second, and the press goes on: `BwPopover.came_unasked`).

  `tests/test_unasked_dialogs.py` fails a dialog raised on such a path
  without one of these, a dim of its own not listed, or the bell's list
  opened by the app without saying so; `src/dev/unasked_probe.gd` presses
  Share 0.3-0.8 s after each comes up. The inventory is
  bench/results/modals1-2026-12-11/TABLE.txt.
- **The primary** is PrimaryButton, one per surface; what cannot be taken
  back is DangerButton (Delete and Remove were blue, Clear it red), and the
  keys start on its secondary.
- **The keys** go to the first field, else the primary, and come back where
  they were; Tab stays inside; Return in a field answers as the primary.
- **One title**: DialogTitle (17, strong, left) in the title row. **One
  corner**: Dialog's r3, a sheet's r4 top.

`tools/check.sh --lists` (run by every merge) counts the three hand-styled
kinds in the app's code (src/, its probes aside) and fails when any is above
its ceiling. It began (themecore) at 1,736 overrides, 179 hand-drawn boxes
and 97 uses of the stock dialogs; after steps 2 and 6 (unit questions,
12-06) the ceilings are 1,614 overrides, 164 boxes and 16 uses of the stock
dialogs, all 16 in the plumbing the file choosers still need (look.gd,
touch_sizing.gd, modal_dialogs.gd, main.gd reading any window's words). After
the six panels over the model moved, the window took the system's theme and
the tool column and the panels beside the model took roles (unit uxaudit,
12-07) they are 1,420 overrides and 131 boxes. A unit that moves a screen
onto the system lowers the ceilings in the same commit; the numbers only
fall.

## Tokens

`BwTokens` holds the site's tokens (`web/site.css :root`) under the site's
names, so the app and brickworks.diy are one family: the same near-black and
warm white, the same yellow for the way in, the same blue focus, the same red.

| Token | Dark | Light | For |
|---|---|---|---|
| `bg`, `bg_soft` | `#0b0c0e`, `#101215` | `#fbfbfa`, `#f3f3f1` | the window's ground; a status line, a track |
| `panel`, `panel_hi` | `#15171b`, `#1c1f24` | `#ffffff`, `#f7f7f5` | a dock, a dialog; a card, a hover |
| `raised` | `#22262c` | `#ffffff` | a menu, a popover, a tooltip (app only: above a panel) |
| `line`, `line_strong` | white 10%, 16% | ink 12%, 20% | `line` is the one line role: every outline (a field, a secondary button, a chip, a picker, a card, a dialog, a menu, a separator); `line_strong` only a pressed fill |
| `ink`, `ink_soft`, `ink_faint` | `#f3f4f6`, `#b4b9c2`, `#8b929d` | `#111317`, `#454a54`, `#5b616b` | words, secondary words, quiet words |
| `accent`, `accent_hi`, `accent_down` | `#f2cd37`, `#ffdc55`, `#d9b52a` | same, `#e0bb26` pressed | the primary button |
| `on_accent` | `#17130a` | same | words on the accent |
| `accent_edge`, `accent_ink`, `accent_soft` | the yellow; yellow 12% | `#a67c00`, `#7a5b00`; yellow 22% | a chosen edge; the accent as words; a chosen ground |
| `focus` | `#7cb8ff` | `#1f5fbf` | the focus ring, a link |
| `bad`, `bad_soft` | `#ef7a72`; 12% | `#b42318`; 6% | danger and errors |
| `field`, `field_edge` | `bg_soft`, `#6b717b` | `bg_soft`, `#80868f` | every field's fill and edge (3:1) |
| `scrim` | black 60% | ink 45% | the dim behind a dialog |
| `toast`, `on_toast` | the ink, the ground | the ink, the ground | a toast, inverted as the site's |

The rest:

- **Type** (`TYPE`, in units the window's content scale makes points):
  micro 11, tiny 12 (a label, a section's header), small 13 (every control,
  the default), body 14 (a dialog's words), h3 15, title 17 (a dialog's
  title), h2 20, display 28. The site's scale is for pages read at arm's
  length; the app is a tool used for hours at a desk, so its steps are smaller.
  **Weights** (`WEIGHT`): text 400, medium 500 (buttons, labels), strong 620
  (titles; the site's are 640-700).
- **Space** (`SPACE`): a 4-unit grid, s1 4 to s8 64, the site's steps. The
  room between things is a container's role (DialogColumn s4, ButtonRow s2,
  FieldColumn s1, ...), never a separation set on one.
- **Corners** (`RADIUS`): the site's r1 6, r2 10, r3 14, r4 20 and a pill. A
  control (32 tall) takes r1, a card, a popover and a menu r2, a dock and a
  dialog r3, a sheet's top r4.
- **Controls** (`CONTROL`): 32 at a desk, 28 compact, 44 for a finger (the
  site's `--control-h`; a sheet's buttons).
- **Lines, heights, corners** (lookrules, 12-07; the owner's three asks):
  - Every outline is the `line` role, a hairline at low contrast on the
    surface it sits on; the accent's colours (`accent`, `accent_edge`,
    `focus`) only for the focus ring and the chosen. A filled primary has no
    edge, a secondary a hairline, a quiet button none until hover; a field a
    hairline and the focus ring. A control's own see-through grey edge is
    drawn as the line role too (`BwTheme.lined`).
  - Every button's and field's height is one of `HEIGHTS` (24 chip, 28 row,
    tab, segment; 32 button, field, picker; 40 panel tab, card; 44 a finger;
    48 a tool), its room above and below its words the same, worked out from
    the font's line (`BwThemeBuilder._pad`). Rooms between controls are on
    the 4-unit grid, set by a container role, never a number of a control's
    own.
  - Every rounded box is drawn smooth at the window's density
    (`BwTheme.follow`, wired in main): as many sides as keep each within a
    tenth of a pixel of the round, softened over a pixel, no line thinner
    than a pixel, a see-through line laid on a solid fill; again whenever
    the density changes. A box a control makes for itself is smoothed as it
    is given it.
  - `lookrules_probe` measures all of it on every surface (0 is the bar);
    `corners_probe` pictures the corners at 1x, 2x and 3x.
- **Elevation** (`ELEVATION`): e1 resting (a button, a card), e2 raised (a
  menu, a popover, a tooltip), e3 floating (a dialog, a sheet, a toast).
- **Focus**: a 2-unit ring in `focus`, 2 units outside the control, its corners
  following the control's; inside a list's rows. Shown when the keyboard moved
  it there, not on a click (`gui/common/show_focus_state_on_pointer_event`).
- **Motion** (`MOTION`, `EASE`): quick 100 ms, a control 150 ms, opening
  180 ms, closing 120 ms (out of the way sooner), a toast 4 s; one easing,
  the site's `cubic-bezier(0.2, 0.7, 0.2, 1)`, solved exactly
  (`BwTheme.site_ease`, a tween's custom interpolator). Opening rises 8 units
  and fades in, as the site's dialogs do.
- **Phone width** (`PHONE_WIDTH`): under 600 units a dialog is a sheet and a
  row of buttons stacks, the site's 600 px.

### Contrast, measured

`app_theme_probe` reads every role's words in rest, hover, pressed and focus
over its own box on every surface it stands on, and fails under 4.5:1 (WCAG
AA for 13-unit words); and every control's edge and the focus ring under 3:1
(1.4.11). The least on 2026-12-06: words 5.39:1 in light (DangerButton
hovered on `bg_soft`) and 4.63:1 in dark (DangerButton hovered on `raised`),
once a menu row's key took `ink_soft` (it was `ink_faint`, 3.64:1 on the lit
row); edges 3.30 in light, 3.36 in dark. tests/test_app_theme.py checks the buttons and the dialog's words
from the files alone in the Python suite. A disabled control is exempt
(WCAG 1.4.3) and drawn in `ink_faint`.

## Type

**Inter** (rsms/inter, SIL Open Font License 1.1, ui/theme/fonts/OFL.txt),
not the site's system stack: a program cannot ship San Francisco or Segoe UI,
and the engine's own Open Sans is one weight. Inter is made for interfaces at
small sizes (tall x-height, open shapes, tabular figures), covers Latin,
Greek and Cyrillic for every language the app speaks, and is the type of the
tools the app is judged beside (Figma, Linear, GitHub).

It is drawn as a **multichannel signed distance field** (MSDF): one set of
glyphs, drawn sharp at every size and every scale the window shows (the
app's content scale runs from 0.8 on a laptop to 3 on a phone), rather than a
set rasterised per size; and a dialog's text scaling as it opens costs
nothing. Three faces, one per weight, each made from Inter's variable font at
its text optical size with its **overlapping contours merged** (fontTools'
instancer and removeOverlaps): MSDF drawn from a variable font's overlapping
contours shows notches where strokes cross (R, M, k, y), which the gallery's
first pictures did. Those whole faces (Latin, Latin Extended, Greek,
Cyrillic, Vietnamese and the symbols, 2,470 glyphs, 0.27 MB a face) are the
source, in `tools/fonts/inter/`, which nothing ships. The app's faces are cut
from them by `tools/web/inter_subset.py` (speed4, 2026-12-12) to every
character a shipped string uses (the words of every language, the scripts'
strings, every part, colour, set and figure name) and what a person types in a
title or a name (Latin-1, Latin Extended-A, Greek, Cyrillic, punctuation,
currency): 913 glyphs, 0.11 MB a face, each kept glyph's outline, advance and
kerning the whole face's. A word with a letter outside them fails
`tests/test_inter_subset.py` until the faces are cut again. Each face's
`.import` is committed (it says MSDF; `*.import` is
ignored otherwise, and a fresh checkout would import a plain font). On the web
the themes and faces go in the pack the engine waits for, as the studio's
frame draws the first screen with them; a component's scene waits in the data
pack unless the first screen preloads it, and its script goes as every script
does, by whether the first screen compiles it (tools/web/pck_split.py,
start_closure.py `first_reads`; tests/test_pck_split.py holds every preload
of the first screen to the engine's pack).

A glyph of a distance-field font is made the first time it is drawn, 3 to
10 ms each. The studio's window made a hundred-odd as its labels were first
sized, a quarter of the web start's window build (startnext, 2026-12-30), and
the first dialog ever opened made a dozen in the frame it opened in (70 ms; a
later one 2 ms). So each face's import renders the everyday glyphs
(`BwTheme.Warmer.GLYPHS`: ASCII and × · — – ’ “ ” …) into the font's own
cache (`preload` in the `.import`), the same pictures the engine would make,
and keeps the font's data uncompressed for the pack's brotli to shrink (0.16
MB more a face over the wire). `glyph_preload_probe` holds both. Any other
letter (a language's accents, a name's) is still made when first drawn, and
`BwTheme.warm(node)` still draws the everyday glyphs of each weight off the
screen and loads the floating surfaces' scenes, one step a frame, once the
app is up. A change to the faces or their distance-field settings reimports
them with their glyphs.

## Roles

A role is a type variation of an engine control: a PrimaryButton is a
Button with `theme_type_variation = &"PrimaryButton"`. Every pressable role
has rest, hover, pressed (and on, for a toggle), disabled and focus.

| Role | Control | When |
|---|---|---|
| PrimaryButton | Button | the one way on in a screen or dialog: Save, Publish. One per screen |
| SecondaryButton | Button | every other act beside it: Cancel, Not now; the engine's plain Button |
| QuietButton | Button | an act that should not draw the eye: Skip, a row's Edit |
| DangerButton | Button | what cannot be taken back: Delete, Forget it all (the bad colour as words and edge, the site's `.cta.danger`) |
| IconButton | Button | a picture alone: close, more, a dock's chevron. Its `accessibility_name` and tooltip say what it does |
| ToolButton | Button | a tool in a toolbar; a toggle that is on is tinted in the accent with its edge |
| Chip | Button | a filter or tag, a pill; on when chosen |
| AskPill | Button | the one ask beside the model's name (KeepAsk: the app bar after the tabs, the phone's top bar under the name): the chosen chip's face at a button's height, its reason in its words, never a tooltip |
| Segmented | Button | one of a few side by side (inside BwSegmented its thumb draws the chosen one) |
| ListRow | Button | a row of a list, the whole row pressable; chosen in the accent's tint; ring inside |
| SettingSwitch | CheckButton | a setting's on or off in a Settings page: its words where the rows' labels start and its switch where their fields end (no room across, no ground under the pointer), 28 high |
| CardButton | Button | a card pressed as a whole (a model, a set); lifts under the pointer |
| Field | LineEdit | a text box (FieldHover under the pointer, FieldInvalid with an error: BwField sets them) |
| FieldOption | OptionButton | a choice from a list, drawn as a field with its chevron |
| FieldSpin | SpinBox | a number (its text box FieldSpinText) |
| Dock | PanelContainer | a side panel's face (BwDock) |
| DockHeader | PanelContainer | a dock's title row, a hairline under it |
| Card | PanelContainer | a group of things on a panel |
| Well | PanelContainer | a picture's ground inside a dialog (Render's preview): the soft ground and the one line, no margin, the same in light and dark |
| Dialog | PanelContainer | a dialog's face (BwDialog); Sheet for BwSheet |
| DialogTitle, DialogBody | Label | a dialog's title (17, strong) and words (14) |
| SectionHeader | Label | a section's name in a panel or a list |
| Popover | PanelContainer | a popover's face (BwPopover) |
| Menu | PopupMenu | a menu: rows lit in the accent's tint, keys readable on the lit row |
| Toast | PanelContainer | a toast's face (BwToast); ToastText, ToastAction |
| Tooltip | PanelContainer | a tooltip made by hand (TooltipText); the engine's tooltip has the same look |
| StatusBar | PanelContainer | the line along the window's foot (StatusText) |
| ToolPanel | PanelContainer | a panel of the tool column beside the model (Motions, Simulate, Stress, the hose tool, Colour the hidden parts): no face, a side panel's room, a hairline under it; the column itself is FrameLeft |
| TopBar | PanelContainer | the studio's slim bar along its top, 44 units with a 32-unit control in it (also a separation for the row in it) |
| DocTab | Button | a document's tab: words at rest, the panel's ground and the accent's line at its foot when shown (pressed); its `dirty` dot (in `dirty_color`) and `close` pictures; ring inside |
| Toolbar | PanelContainer | the command registry's toolbar (also a separation for its row) |
| ToolRail | PanelContainer | the floating rail of tools on the view, raised (e2) |
| RailButton | Button | a rail's tool: a picture over its word (the rail sets the alignment), chosen as a tool is |
| RailButtonCompact | Button | the same where the window is under 720 units high: the picture alone, square, its word its name and tooltip |
| FloatingBar | PanelContainer | the compact bar beside the selection, raised (e2) |
| RadialMenu | Control | the radial menu, drawn by its own code from the role's colours (slice, slice_hover, ink, ink_hover, ink_faint, edge, hole_edge, shadow, focus), sizes (ring 88, ring_touch 120, hole_least 36, icon 20) and type |
| ChatSend | Button | the assistant's send, a pill filled in the ink with its words in the panel's colour (never a second yellow beside Share); Stop in its place while a run works |
| ChatFold | Button | one quiet line a run's steps fold into, a chevron before its faint words; also the composer's picture buttons |
| ChatOption | OptionButton | a quiet choice in words with its chevron (the assistant's model and effort under its box) |
| ChatJump | Button | Latest: round and raised over a conversation's foot while the reader is scrolled up |

The assistant's panel (assistantui, 12-25; drawn first in
bench/results/assistantui-2026-12-25/layout.png) has its own helpers: ChatYou
(the person's words, a soft bubble with no edge), ChatText and ChatSoft (the
assistant's words and its quieter lines), ChatTitle (h3, strong), ChatAlert (a
run that did not finish: the bad colour's soft ground, the one line), ChatChip
and ChatChipText (what a request is about), Composer and ComposerFocus (one
rounded field round the brief, ringed in the focus colour while typed in),
ComposerText (the brief's TextEdit, no face of its own), ChatTurn (a run, no
face), and the rooms ChatLog, ChatColumn, ChatRun and ChatRow.

Helpers, the parts of components, are roles too: Scrim, SheetHandle,
SegmentedTrack, SegmentedThumb, SegmentedInTrack, FieldLabel, FieldHelp,
FieldError, DockTitle, ToolGroupLabel, and the containers' room (DialogColumn,
TitleRow, ButtonRow, ButtonFlow (an HFlowContainer: buttons that go onto a
second line where the room is short), ButtonStack, FieldColumn, ToolRow,
ToolGroupColumn, DockColumn, DockContent, ToastRow, PopoverColumn,
SegmentRow, SegmentFlow (segments that go onto even lines where their track
is short)). The pictures
(close, more, the chevrons, a number box's arrows) are the type `BwIcons`,
DPITextures drawn again at whatever scale they are shown; the marks of a
tick box, a radio and a switch are in each theme's own colours.

The engine's own controls are styled too, so a control not yet moved onto a
role looks of a piece once the theme is the app's: Button, LineEdit,
TextEdit, OptionButton and its menu, MenuButton, PopupMenu, PopupPanel, the
tooltip, scroll bars, separators, ProgressBar, CheckBox, CheckButton, the
frame of a stock Window; Tree (the model tree: rows chosen in the accent's
tint, its arrows in the theme's ink), ItemList (the parts list), TabBar and
TabContainer (the shown tab on the panel's ground with the accent's line),
RichTextLabel (bold in the strong weight, emphasis the words' face slanted),
HSlider and VSlider (a thin track, the accent up to the knob), and
FileDialog as far as the engine lets a theme reach it (its folder and file
pictures' colours; its fields, lists and buttons are the controls above).

### Touch

`brickworks_light_touch.tres` and `brickworks_dark_touch.tres`, made by the
same builder: every target padded to a finger's 44 units (a unit spare,
measured by app_theme_probe on each role), menu, tree and list rows as tall,
thinner scroll bars (4 units against a desk's 6: under a finger a bar only
says there is more, the list dragged itself; see Scroll bars below), a
larger slider knob. A phone's or a tablet's layout
takes `BwTheme.theme(dark, true)` (or sets `BwTheme.touch`); the colours,
corners and type are the desk's, so the two read as one product.

### Scroll bars

One rule for every bar a person sees (scrollgutter, 12-25; the owner: the
bar in a modal "appears to be in the wrong place and rubs up right against
the content"). The tokens are `BwTokens.SCROLL_*`:

| Token | Units | What |
|---|---|---|
| `SCROLL_BAR` | 6 | a bar's thickness at a desk: a pill filling its track |
| `SCROLL_BAR_TOUCH` | 4 | under a finger (the touch themes): it only says there is more; the finger drags the list |
| `SCROLL_GUTTER` | 8 | the least room between what a bar scrolls and the bar, always; a focus ring (2 out) stays 6 clear |
| `SCROLL_INSET` | 4 | the bar's room from the edge of the face it is drawn on, and from its scroller's top and foot |

- **The theme draws it for every scroller.** A bar is as thick as its
  `scroll` track (the engine sizes a ScrollBar by its track and arrows, never
  its grabber: an empty track drew every bar 0 wide until lostfeat, 12-08);
  the track's ends are `SCROLL_INSET` in, so the pill never meets a corner.
  `ScrollContainer`'s `scrollbar_h_separation` and `scrollbar_v_separation`
  are `SCROLL_GUTTER` (the engine's were 0: every list ran to the track), and
  a Tree's the same, its bar `SCROLL_INSET` in from its edge.
- **BwScroll** (ui/components/bw_scroll.gd) is the one scroller: every list,
  panel and card that scrolls down is one (`BwScroll.new()`,
  `BwScroll.make(content)`), a ScrollContainer in all else. It **keeps the
  bar's room** whether the bar shows or not (`SCROLL_MODE_RESERVE`), so
  nothing in it moves sideways as a list grows past its room or is found down
  to three rows. And **a scroller that is its face's body lends the bar the
  face's margin**: where nothing but margins stands between its right edge
  and the edge of the face it is drawn on (a dialog's, a sheet's, Welcome
  back's card, a popover), it reaches out into that margin, its bar
  `SCROLL_INSET` from the face's edge, and widens its gutter so that what it
  scrolls keeps the face's own margin on the right as on the left (a
  dialog's 20: the bar at 4, a gutter of 10). A face that does not scroll
  looks as it did. A list with something beside it keeps its bar inside its
  own room, the gutter between. At a rounded face's edge with less margin
  than the inset, the bar is drawn the inset in, off the corner; a square
  side panel (the frame's columns) keeps its bar at its edge, as a window's
  own. What sits in such a column gives its own right room to the bar's
  strip: the ToolPanel role and `PanelPadScrolled` have none on the right,
  so a column is as wide as it was before the bar's room was kept.
- **Laying out to a scroller's room** asks `BwScroll.room_inside(scroll)`
  (its width less the bar and gutter), `BwScroll.beside(scroll)` (what the
  bar and gutter take from it) or `BwScroll.taken(scroll)` (what they take
  from the room its holder gave it, less the margin it reaches into: a
  table's head over its rows gives up this), never the bar's width alone.
- **Shown while there is more, on every device.** Not hidden at rest on a
  phone: a list whose foot is out of sight says so (a bar that never showed
  hid Render's Lighting under the fold, lostfeat).
- `scrollgutter_probe` opens every scrolling dialog, panel, popover, sheet
  and Welcome back in Full and Simple, at 1280 x 800 and 390 x 844, gives
  each enough to scroll, and measures the gap, the inset and the room kept.

## Components

Each is a scene under ui/components/ with a small script. Their looks are
roles only; their motion is the tokens'; each says its role and name to a
screen reader (BwSurface sets the role the engine would not: dialog, region).

**BwDialog**: a question or a short task. Title row with close, words or
fields, then the secondary answer left and the primary right.

    var dialog: BwDialog = BwDialog.create(self, "Delete this model?", "It goes for good.", "Delete", "Cancel")
    dialog.danger = true                 # the primary as DangerButton, the keys on Cancel
    dialog.body().add_child(BwField.text("Name"))   # fields, if it asks for any
    match await dialog.ask():
        BwDialog.Result.PRIMARY: ...
        BwDialog.Result.SECONDARY, BwDialog.Result.DISMISSED: ...

It holds the window (nothing behind takes a click, a key or the wheel; Tab
goes round inside it). Escape and close answer DISMISSED; a click on the dim
beside it does too unless `close_on_outside` is off (a dialog with fields
typed in, or a danger question). The first field, else the primary (the
secondary for danger), has the keys; they go back where they were after. It
is in the next frame drawn after `ask()` and settled in 180 ms, gone in 120.
Escape is not heard in its first two frames: the Escape that put a menu away
must not close the question the menu opened (the stock dialogs waited the
same, m164).

A third answer, apart from the other two: `extra_text` (and `extra_danger`
when it cannot be taken back) at the row's far left, Cancel and the primary
together at the right, as the desktops place "Don't save"; it answers
`Result.EXTRA`. A dialog with no `primary_text` has no answers, only its ×
(About, a licence). Two short forms:

    if await BwDialog.confirm(self, "Delete “Tower”?", "It goes for good.", "Delete", "Cancel", true): ...
    BwDialog.show_words(self, "Section: Roof", report)   # words and the × only

`BwDialog.newest()` is the dialog Escape would close, and
`primary_button()`, `secondary_button()`, `extra_button()` its answers, for a
probe or a flow.

**NameQuestion** (src/ui/name_question.gd): the one way the app asks for a
name: Save, Save as, Rename a saved model, a step's name, a sub-assembly's,
a palette's and its entries', a render preset's, a saved view's. A BwDialog
with one BwField, the name chosen whole. Whether the name will do is said
under the field as it is typed, never after the press, and the primary is
off until it will: a name something else has already, found by its NameKey
(src/parts/name_key.gd: one Unicode form, one letter case, as Windows and
macOS compare file names), shows "“Tower” is a saved model already." with
the next free name on a button (Use “Tower 2”). Where the holder may be
replaced (Save over another saved model), Replace it is the third answer in
the danger role. `NameQuestion.for_saved_models(own_file, replace)` is the
model's own: taken is any saved file of the same key, and Replace is offered
only over the very file Save would write. It only asks: what is written and
where stays ModelStore's.

**DialogContent** (src/ui/dialog_content.gd): a panel asked in a BwDialog
each time it opens and kept between openings, so its fields, lists and
control names survive: Versions, Comments, Build together, Pattern and Send
feedback extend it. Page setup, Saved views, the moved parts list, Check for
updates and Saved models open a BwDialog of their own.

**BwSheet**: the same dialog on a phone, from the window's foot, its buttons
stacked a finger tall, the primary first, a third answer under it, Cancel
last (as the site's ask on a phone). A drag down its handle past a third
puts it away. While a field in it is typed in it stands above the on-screen
keyboard (the app's TouchSizing, found by its group, says how much the
keyboard covers). Never made by name: `BwDialog.create` chooses it under 600
points.

Where the window has more units than points (a phone's browser: 735 units
across 390 points), the app's TouchSizing sets `BwTheme.surface_scale` to its
units to the point, and every dialog, sheet and toast is drawn that much
larger and laid out in points, so a sheet's buttons are a finger tall there
too; 1 at a desk.

**BwPopover**: a small panel by the control that opened it (a picker, a few
options, a detail). `BwPopover.open_at(control, content, "Colour")`, then
`await popover.closed`. Under its control, above where there is no room,
inside the window; a click beside it, Escape or the control again put it away
and the keys go back to the control. One at a time.

**BwToast**: what just happened, at the foot, read out as it comes:
`BwToast.say(self, "3 parts removed", "Undo", _undo)`. Three at most, the
newest at the foot; 4 s each, longer while the pointer or the keys are on it;
above an open sheet. Never a question (that is a BwDialog), never something
that must stay (that is a line in the panel it belongs to). `reword()`
changes a toast's words in place (what a drag says as it goes is one toast,
not one a frame); `BwToast.keep_clear` is set by a layout with something at
its foot (the status line, Simple's tray, the phone's bars) so toasts stand
above it.

**BwDock**: a side panel: title row with a chevron that folds it to its
title, content, and a grip on its inner edge that makes it wider or narrower
by the pointer or the arrow keys. It remembers its width and fold under its
`dock_id` (user://bw_docks.cfg). `content()` for what it holds, `actions()`
for buttons on the whole dock.

**BwToolbar + BwToolGroup**: tools in named groups with a line between; what
has no room goes into a More menu at the end, a group at a time from the last,
under its name, and comes back as the window widens. A tool in More is the
tool: choosing it presses the button. `group.add_tool("Paint", icon, "B",
toggle)`. The command registry (task 243) feeds these.

**BwToolButton** (ui/components/bw_tool_button.gd): a tool, its picture over
its word, laid out by itself, never by the engine's top-picture Button (which
put the tool bar's words 2 px over the foot and 11 under the picture). The
picture's ink and the word's capitals are one block centred in the face, a
grid step (4) between them, as much room above the picture as below the word,
snapped to the window's pixels at any density. `tool.picture = icon`,
`tool.word = "Move"` ("" for the picture alone, in the middle), `tool.lay =
BwToolButton.Lay.BESIDE` for a rail on its side. Its `text` and `icon` stay
empty: a check reads `BwToolButton.words_of(button)`. The phone dock and its
rail, and Simple's More use it on the size scale's 48.

**The studio's tool bar** (src/ui/studio/tool_bar.gd; toolbar, 12-19, the owner's
#426: the bar of 56 "seems too big and takes up a lot of vertical screen space"):
one fixed row 40 high under the app bar, never a rail and never over the model.
Every tool and edit a BwToolButton 32 square with its picture (20) alone, as a CAD
program's tool bar has them; what is made (Steps, Stability, Booklet, Render) and
Simple's few keep their word BESIDE the picture on the row's one line while the
window is 1200 or wider. Groups split by a thin line 20 high in the row's middle:
the hand's tools | what is done to parts | Snap and Turn | what is made. Every
tooltip's first line is the tool's name and its key as the menus write them
("Move   Shift+X"), what it does under it, told again as the pointer comes on so a key
set since is the one said. The tool on is raised with the accent's 2-high line
under the middle half of it. Narrower, the folds' table (src/ui/studio/folds.gd)
takes the words, the pickers' names, then Wall and Roof (720), then the groups
into More, the bar's one overflow menu at its right end, before anything is cut.
Where a finger points (the touch theme, or a browser whose main pointer is
coarse outside the phone's layout) the row is 52 and every target 44: a phone
and a tablet have the dock (PhoneShell), never this bar. The model's room is 16
taller at every desktop window. toolbar_probe holds all of it.

**BwSplit** (ui/components/bw_split.gd; splitpanel, 12-09): a panel's two
stacked regions and the one handle between them. See "Splits" below.

    var split := BwSplit.make("parts_colours", parts, colours, 96.0, tr("Colours"))
    split.least_first = 180.0   # the parts keep their search and a row of tiles
    split.least_second = 60.0   # the colours keep one row
    split.fold_tall = 34.0      # folded: the colours' header alone
    header.add_child(split.fold_button())
    split.laid.connect(show_for_height)   # what a region shows follows its height

### Splits

The owner, 12-09: the colours under the Parts panel could not be made taller,
while All colours opened a second picker apart from them: "bad, inconsistent
ui/ux". Figma, Blender, Fusion 360, Studio and VS Code all size a panel's
stacked regions by a line that drags. The rule (bench/results/splitpanel-2026-12-09/SURVEY.md):

- **Two regions stacked in one panel, each holding what can be longer than its
  room (a list, a grid, a picker, facts under a selection), are one BwSplit.**
  A panel's head, a foot of actions, a field to type in and a fixed picture are
  not regions: they keep their own height.
- **The handle is a hairline in the line role** (SplitHandle: `line` at rest,
  `line_strong` under the pointer and while dragged, the focus colour while
  the keys are on it, never the accent), the one line between the two (the
  region under it draws no top line of its own), with the cursor for sizing a
  row, taken hold of 4 units either side of it (10 under a finger). **Its grip**
  is the one look of every split: a short bar in the line's middle, 24 x 3 (32 x 4
  under a finger), rounded, always there in `line_strong`, `ink_faint` under the
  pointer (SplitHandle's `grip` and `grip_hover`). A plain hairline read as any
  line, and nobody found the split (the lead, 12-09). A side panel's outer
  edge (SideDock's grip) lights the same way.
- **Drag** sizes the lower region; the upper takes the rest. **Each region has
  a least** (the upper keeps what makes it usable: the parts' search, chips and
  a row of tiles; the lower its header and one row). Pulled below its least the
  lower region **folds to its header**, and pulled up again it opens; its
  header has the chevron that folds it (Collapse/Expand, as BwDock's).
  **Double-click** puts the line back at its height out of the box, opened.
- **The keys:** Tab reaches the handle; Up and Down move it 16, Page Up and
  Down 64, Home and End to its tallest and its least, Return folds and opens.
  A screen reader hears a splitter, "Resize <region>", the lower region's
  height its value.
- **Remembered** per split in ShellPrefs `splits` (id -> [height, folded]).
- **A region shows what fits its height, never more**: it scrolls, or shows
  less (the colours show fewer rows). What a region shows is decided from the
  height the split gave it, never from what it shows, so it cannot move the
  line again (gdscript-traps, "a refit that undoes itself").
- **One region put away** (the inspector's selection with nothing selected):
  the other has the whole panel and the handle goes.
- **A region that grows into a bigger tool grows in place.** The Parts panel's
  colours: one row (the colour in use, then the last used), two out of the box
  (the most built with), more rows as they are pulled up, and from 240 units
  the whole ColourPicker (its search, Recent, the part's colours, every kind)
  in their place. All colours and the colours' command grow them to the
  panel's height there, and All colours again puts them back. **A colour's
  name is never cut**: in any picker the swatches share the row's width whole
  and a name wraps to as many lines as it needs ("Light Bluish Grey" was
  "Light Bluish ..." in a 288 panel). The popover
  picker is only where there is no dock: the inspector's colour row, Simple,
  a phone's Colour sheet, a panel too short for it.

In the studio now: the Parts panel (parts over colours), the inspector (the
selection over the model's facts). Not split, and why, in SURVEY.md: the
Model and Steps pages are one list each; the tool column's panels each fold
by their own head and scroll together; Booklet, Simulate and Colour the hidden
parts are one column at their natural height; Render stands beside its
picture at a desk.

**BwField**: a form's question: label, control, help, error.
`BwField.text("Model name", "My castle", "Shown on its page")`,
`BwField.number("How many", 1, 99)`, `BwField.choice("Colour", [...])`;
`field.error = "A name is needed"` shows the error in the help's place, turns
the edge the bad colour and tells a screen reader.

**BwSegmented**: one of a few: `BwSegmented.make(["Build", "Paint"], 0,
"Mode")`, `changed(index)`. The chosen look slides to the new one. A radio
group to a screen reader; Tab stops on the chosen one, the arrows choose.
A choice whose owner keeps its buttons (Render's rows, the flex tool's kinds)
is `BwSegmented.row_of(into, names, chosen, most)`: the same track and the
Segmented role's buttons, on one line where they fit whole, else on even
lines (at most `most` to a line), so no segment is squeezed narrower than
its words.

## Loading

The owner, 12-07: Welcome back and everywhere else that loads should load
one way. Each surface had its own (loadingux's inventory,
bench/results/loadingux-2026-12-07/): "Looking…" in a list's place, an empty
dark frame where a picture would be, a gallery strip that grew when its
answer came, "Sending…" in place of a button's words, a failure said in a
status line far from the place, a band of light crossing the parts' tiles
alone. Now there are five pieces, the same in the app and on the site
(web/site.css `.skeleton`, `.bone`, `.state`, `.spinner`):

- **Skeleton** (BwSkeleton): while content comes, its place shows blocks in
  the content's own shape and size, a tile's picture square and its two
  lines, a row's face and its lines, a card, in the quiet fill (`bone`),
  breathing once every 1.2 s (MOTION `pulse`), still under Reduce motion.
  Built by the surface's own builders, so it is the content's size by
  construction: `BwSkeleton.cover(frame)` breathes a picture's frame,
  `BwSkeleton.on_line(label, 0.7)` makes a label of the words' own size a
  line still to come, `on_lines` a paragraph's, `block` and `disc` a
  button's and a face's. The content comes in its place and fades in over
  120 ms (`reveal`); `hold` keeps the place the skeleton's height when
  fewer came than it guessed, so nothing under it moves. A list guesses as
  many as it showed last time (Welcome back keeps them, ShellPrefs
  `start_seen`). Never a blank box, never "Loading…" words in its place.
  A part's tile waiting for its picture breathes with the same material.
- **Spinner** (BwSpinner): only inside the button whose act is running,
  before its words, which stay; the button busy and not pressable twice,
  its look kept. `BwSpinner.busy(button, true)`, then false. Never floating.
- **Progress** (BwProgress): work over a second that knows how far along it
  is: its words, "Rendering · 12 of 40 frames", and a thin bar, at the foot
  of the surface doing it (a dialog's foot), never over the model. The
  studio's own long work (opening a big model) says the same in the status
  line (Working).
- **Error** (BwStateRow.error): one row in the content's place, what failed
  in words and Retry, which puts the skeletons back while it asks again.
  Never only a status line, never a toast, never a skeleton left breathing.
- **Empty** (BwStateRow.empty): one row, what is empty and the one thing to
  do about it ("Nothing in the gallery matches. Try fewer words." with
  Clear the search).

`loading_probe` holds every loader and checks each place: skeletons up and
no word of loading, the content landing at the skeletons' size with nothing
under it moved, Retry and the empty row.

## Faces

A person is drawn one way everywhere: **BwFace** (ui/components/bw_face.gd),
the site's avatar (web/card.js avatarHtml) in the app. Their own picture
(api/people.js `?op=avatar&id=`, a photo they cropped or a minifigure they
made on Edit profile) over the whole disc; else the minifigure made from
their handle (`?op=avatar&handle=`), head and shoulders closer under 64
across as the site's `.minifig`; Brickworks' own account its mark. Under the
picture, while it comes and where none comes, the first letter of their
name on their colour (`BwFace.tone_of`, the site's avatarTone and the
minifigure's own ground), white. Never an address from anywhere else. A face
nobody has said yet breathes (a round bone) until it is said, and is never
left breathing: with nothing to be had, the letter.

    var face := BwFace.made(40.0)
    face.show_person({"handle": "ada", "name": "Ada", "picture": ""})

The account button (ModelBar: round, the button's size inside the AppAvatar
ring, under the frame and in the plain header), More's Account on a phone
and Welcome back's rows are each one, so none can differ from another. Who
is signed in comes with the feed's count (AccountPanel.person, feedCount's
`me`) and is kept for the next start (ShellPrefs `account_face`, and in a
browser the site's own `brickworks.me`). `avatar_probe` checks it.

## The gallery and the checks

`src/dev/ui_gallery.tscn` (run it: `godot --path . src/dev/ui_gallery.tscn`)
shows every role in every state, the live components and a studio's frame
with a dialog, a popover and a toast over it, Light | Dark at its top.
`ui_gallery_probe` (windowed) takes its pictures at 1280 x 800, 1920 x 1080
and 390 x 844 in both themes, makes sheet.png and index.html, and times a
dialog opening. `app_theme_probe` (headless) checks the themes are the
tokens', every role and state, the contrast, the type, and drives each
component. tests/test_app_theme.py and tests/test_pck_split.py are the
Python suite's.

## Migration

Every step is one unit with a walk of the screens it moved in both themes at
1280 and 390, its probes, and the ratchet's ceilings lowered. The families
(A-H) are the UI inventory's (uiinventory.md section 3); each step ends one
or more of them, so the 17 variants it measured fall to the components'
few. Each surface it moves closes by the law above.

1. **Make the theme the app's.** Set `gui/theme/custom` to the dark theme (and
   light by the person's choice, as the site's), call `BwTheme.warm` at the
   first idle frame, and retire look.gd's changes to the engine's default
   theme (its tick boxes, menus and dialog faces are the theme's now). The
   themes already ship with the engine on the web (tools/web/pck_split.py).
   Every engine control then takes the system's look at once; walk every
   screen for what an override was holding up. Ends family A's grey title
   bar and the 6 alphas of the panel's dark typed by hand.
   **Done in the engine's default theme (unit uxaudit, 12-07).** Not the
   project setting, which cannot follow light and dark, nor the root
   window's theme, which a control under a CanvasLayer (the whole HUD)
   never reaches: `BwTheme.dress_window` merges the system's dark theme into
   the engine's default theme once Main has made its first pictures
   (`Look.apply`), so every control with no theme of its own above it (the
   HUD's panels and bars, the timeline, the tool column, the engine's own
   windows) takes Inter at the type scale, the system's controls and marks,
   and resolves every role, where they took the engine's Open Sans at 16 and
   grey buttons edged by hand. The dark one in light too: the HUD's
   surfaces not yet the system's draw dark faces by hand, and the light
   theme's ink on them read dark on dark; what follows light and dark
   brings its own theme. look.gd's changes stay for what the system's theme
   has no type of (a stock dialog's default button); `Look.link` takes the
   theme's link colour, not a blue of its own.
2. **Questions** (BwDialog; family A): the 29 stock dialogs made with
   `.new()` (Clear the baseplate, Start new, Save changes, Save and Save as,
   About, Delete and Rename a saved model, Plan steps, Move to and Name a
   step, the photo questions, the sub-assembly and palette names), then the
   10 classes that extend AcceptDialog or ConfirmationDialog. Ends the two
   close controls (× and a Close or OK), About's OK, update_dialog's Cancel
   called OK, and Delete and Remove in blue. The biggest gain for the least
   risk: every question in the app the same.
   **Done (unit questions, 12-06).** Every one is a BwDialog (a BwSheet on a
   phone), the steps bar's three sheets with them; every name is asked by
   NameQuestion, the taken name said as it is typed; Clear it, Delete,
   Remove, Start over and "Don't save" in the danger role; Versions,
   Comments, Build together, Pattern and Send feedback are DialogContent.
   The stock dialogs' uses fell from 97 to 16, all in plumbing for the file
   choosers. Reference picture stays beside the model, not modal (its corners
   are dragged while it is open): a card of the system's roles with its ×,
   not a BwDialog. Proof: questions_probe (the name question at every site,
   and 20 saves byte for byte as before) and questions_look_probe (each
   question at 1280 and 390 in both themes, beside the old).
3. **The panels over the model** (BwDialog with content; family C):
   Library, My collection, Render, Share, Account, Make a minifigure,
   Mosaic, Brickify, Make a part, Print on a part, Printed versions, Keys
   and Settings. Ends Escape doing nothing on Library, My collection and
   Settings, Close at the top in some and at the foot in others, and
   Render's own button; main.gd's own list of what Escape closes
   (`main.gd:15312`) goes with it. Share's 5.2 s first open is its own
   unit's to cut (it builds its whole form at once).
   **Done for twelve (units panels, 12-06, and uxaudit, 12-07).** Share,
   Settings, Keys, Account, the Library and My collection, then Render,
   the minifigure builder, Mosaic, Make a part and the parts list are each
   a BwPanel: the dialog's title and ×, its dim (Render's own veil gone),
   Escape, a sheet on a phone, light and dark. Their answers are the
   roles (Render's "this one" the PrimaryButton, not a blue of its own;
   Build it and Add to parts the primary beside Cancel). An editor a panel
   opens over itself (the mould and print editors, a part from a 3D file)
   is laid over its dialog by `BwDialog.cover`, its next step and never a
   second dialog, and goes with it into a sheet. Brickify keeps its place in
   the HUD, as once laid it sits in a corner beside the model while it is
   turned; it wears the Dialog role, its title and × as a dialog's. Left:
   Print on a part, Printed versions and the sticker sheet (step 8's).
4. **Docks** (BwDock; family D): the parts bin, the model tree, Properties,
   the assistant (radius 0 today), and the tool column's panels (Motions,
   Simulate, Stress, Colour the hidden parts, Comments on parts, Compare,
   Cable/hose with its Done and no Escape), with the studio's new layout
   (task 241).
   **Their looks done (unit uxaudit, 12-07).** The tool column is a side
   panel of the frame's (FrameLeft) and its panels are flat on it
   (ToolPanel), as the inspector's sections are; the surfaces that stand
   beside the model (Find and replace, Finish the surfaces, the render
   queue, the compare panels, Comments on parts) wear the Popover face.
   Each drew the same dark box with corners 6 by hand. Every one closes
   with the × (`BwDialog.close_control`), its own tooltip kept, where each
   had a Close in words. Their Escape and their moving into a BwDock are
   still to do.
5. **Toolbars** (BwToolbar; Toolbar, TopBar, ToolRail, FloatingBar): the
   toolbar, the timeline, the find and finish bars, Build it's bars, the
   split view's bar (no Escape), the print and mould tools, fed by the
   command registry (task 243).
6. **Notices** (BwToast; family E): what just happened (the status bar's
   words, the phone's and Simple's pill). Offers that wait for an answer
   (Reload, an update, seat old parts) are not toasts: they become a line in
   the panel they belong to, or a BwDialog; their own blue and their own
   button helper go.
   **Done (unit questions, 12-06).** What ModelBar.say() says is a BwToast
   now (BwToast.say, reworded in place while a drag goes on), and the status
   line keeps facts; a fact that is no news ("3 selected") is
   `ModelBar.say_fact`, no toast. `ModelBar.without_keys` takes the key
   tails off what is shown ("— Ctrl-Z takes it back" became the toast's Undo);
   `status_text()` still returns the words in full for a check to read.
   Simple's selection line is "N selected", the phone's the count. The
   phone's and Simple's gesture hints show at most twice a device
   (`ShellPrefs.first_use`). Reload and seat old parts are BwDialogs that
   wait until no other question is up, marked unasked (modals1: a press
   beside them in their first second goes on); ReloadOffer still carries
   the file it is about. The web's update needs no answer: a toast with
   Reload and a line in the bell (modals1). Left: the desktop's UpdateNotice (it shows
   a download's progress) stays a line in the strip, its buttons the
   system's roles.
7. **Forms and choices** (BwField, BwSegmented): sign in, the AI forms,
   Settings, Share's form; the 20 rows of toggle buttons and tab bars.
8. **Popovers** (BwPopover; family H): the command finder (radius 8 today,
   and the engine's face on the web), a comment's card, What's This?, the
   typed number, the colour picker.
9. **The phone and the cards** (BwSheet; families F and G): phone_shell's
   Sheet (Done, no Escape) and Simple's More sheet, the steps bar's sheets,
   the sign-in gate's and the studio start's cards (radius 8 and 14), with
   touch_sizing.gd's moving of panels retired.

## Inventory: every dialog and panel today, by the component that replaces it

Read from the code on 2026-12-06 (src/, its probes aside). "HUD" is Main's
`$HUD` layer (`main.gd _add_to_hud`); "the strip" is the notices line above
the model (`main.gd _build_ui`); "the tool column" is the column beside the
model (`main.gd _seat_tool_panel`).

### BwDialog

| File | What it is (a few words, as the person meets it) | Today built as |
|---|---|---|
| src/ui/feedback_dialog.gd | Send feedback… / Report a bug… | **BwDialog (questions)**: DialogContent; was `extends AcceptDialog` |
| src/ui/moved_parts_dialog.gd | Missing and moved parts, as a model opens | **BwDialog (questions)**; was `extends ConfirmationDialog` |
| src/ui/page_setup_dialog.gd | Booklet Page setup…: paper, margins, page style | **BwDialog (questions)**, its tabs still a TabContainer (step 7); was `extends AcceptDialog` |
| src/ui/page_setup_dialog.gd | "Remove a page style?" | **asked inside Page setup**, Remove in the danger role (never a dialog on a dialog); was `ConfirmationDialog.new()` |
| src/ui/pattern_dialog.gd | Edit, Pattern…: copies in a row, grid or ring | **BwDialog (questions)**: DialogContent beside the model, no dim; was `extends AcceptDialog` |
| src/ui/pins_dialog.gd | File, Comments…: comments pinned to parts | **BwDialog (questions)**: DialogContent; was `extends AcceptDialog` |
| src/ui/saved_models_dialog.gd | Rename or delete saved models… | **BwDialog (questions)**; was `extends AcceptDialog` |
| src/ui/saved_models_dialog.gd | "Delete “name”?" | **BwDialog.confirm, danger (questions)**; was `ConfirmationDialog.new()` |
| src/ui/saved_models_dialog.gd | Rename a saved model | **NameQuestion (questions)**; was `ConfirmationDialog.new()` with a field |
| src/ui/saved_views.gd | Saved views kept with the model | **BwDialog (questions)**, Save this view a NameQuestion; was `extends ConfirmationDialog` |
| src/ui/together_dialog.gd | File, Build together…: start or join | **BwDialog (questions)**: DialogContent; was `extends AcceptDialog` |
| src/ui/update_dialog.gd | Check for updates… / Reinstall Brickworks… | **BwDialog (questions)**, no OK on a report; was `extends ConfirmationDialog` |
| src/ui/versions_dialog.gd | File, Versions…: last saves to open | **BwDialog (questions)**: DialogContent; was `extends AcceptDialog` |
| src/ui/model_bar.gd | "Clear the baseplate?" | **BwDialog, danger (questions)**; was `ConfirmationDialog.new()` |
| src/ui/model_bar.gd | "Start a new model?" | **BwDialog (questions)**: Save, then start new; Start new without saving the danger third answer; was `ConfirmationDialog.new()` |
| src/ui/model_bar.gd | "Save changes to “name”?" Save / Don't save / Cancel | **BwDialog (questions)**, Don't save the danger third answer; was `ConfirmationDialog.new()` + custom button |
| src/ui/model_bar.gd | Save: name the model | **NameQuestion (questions)**; was `ConfirmationDialog.new()` with a field |
| src/ui/shell.gd | Save as: name the copy | **NameQuestion (questions)**, Replace it over the same file; was `ConfirmationDialog.new()` with a field |
| src/ui/shell.gd | Help, About Brickworks | **BwDialog, its × only (questions)**; was `AcceptDialog.new()` |
| src/ui/shell.gd | A licence's text, from About | **BwDialog, its × only (questions)**; was `AcceptDialog.new()` with a TextEdit |
| src/ui/shell.gd | View, Floor, Baseplate size | **BwDialog with two BwField numbers (questions)**; was `ConfirmationDialog.new()` with two SpinBoxes |
| src/ui/shell.gd | "Plan steps" before steps are replanned | **BwDialog (questions)**; was `ConfirmationDialog.new()` |
| src/ui/steps_bar.gd | "Move to step" | **BwDialog (questions)**; was `ConfirmationDialog.new()` |
| src/ui/steps_bar.gd | "Name the step" | **NameQuestion (questions)**, empty takes the name off; was `ConfirmationDialog.new()` with a field |
| src/ui/edit_verbs.gd | Make / Rename a sub-assembly: its name | **NameQuestion (questions)**; was `ConfirmationDialog.new()` with a field |
| src/ui/parts_bin.gd | "Find a part from a photo": what is sent | **BwDialog (questions)**; was `ConfirmationDialog.new()` |
| src/ui/parts_bin.gd | Keep as a sub-assembly / Rename it in the palette | **NameQuestion (questions)**; was `ConfirmationDialog.new()` with a field |
| src/ui/parts_bin.gd | "Take the sub-assembly out?" / "Delete this palette?" | **BwDialog, danger (questions)**; was `ConfirmationDialog.new()` |
| src/ui/collection_dialog.gd | My collection, "Start over" (forget it all) | **BwDialog, danger (questions)**; was `ConfirmationDialog.new()` |
| src/ui/collection_dialog.gd | "Find a part from a photo": what is sent | **BwDialog (questions)**; was `ConfirmationDialog.new()` |
| src/ui/collection_dialog.gd | "Find a set from a photo": what is sent | **BwDialog (questions)**; was `ConfirmationDialog.new()` |
| src/ui/collection_dialog.gd | "Take them off their places" | **BwDialog, danger (questions)**; was `ConfirmationDialog.new()` |
| src/ui/collection_dialog.gd | "Move parts kept elsewhere" (two ways to go on) | **BwDialog with a third answer (questions)**; was `ConfirmationDialog.new()` + custom button |
| src/ui/build_mode.gd | "Where does this go?": what the photo sends | **BwDialog (questions)**; was `ConfirmationDialog.new()` |
| src/ui/inventory_panel.gd | BrickLink wanted list: its options | **BwDialog with BwFields (questions)**; was `ConfirmationDialog.new()` |
| src/ui/exports.gd | "Export a 3D model": its options | **BwDialog with BwFields (questions)**; was `ConfirmationDialog.new()` |
| src/ui/render_dialog.gd | "Save the preset": its name | **NameQuestion (questions)**, Replace it for a preset of that name; was `ConfirmationDialog.new()` with a field |
| src/ui/reference_image.gd | Make, Reference picture…: its settings | **a card of the system's roles beside the model, not modal (questions)**; was `AcceptDialog.new()`, shown with `popup()` |
| src/ui/sections_ui.gd | "Section: name": a section's report | **BwDialog, its × and its acts (questions)**; was `AcceptDialog.new()` |
| src/ui/inventory_panel.gd | The parts list, over the model | PanelContainer in the HUD (main.gd:9045 `_make_inventory`) |
| src/ui/collection_dialog.gd | My collection: three pages | PanelContainer over the model (shell.gd:54, placed by `place_dialogs`) |
| src/ui/library_dialog.gd | File, Open, From the library…: two shelves | PanelContainer over the model (shell.gd:73) |
| src/ui/controls_dialog.gd | Keys and controls (F1): the keys sheet | PanelContainer in the HUD (main.gd:9081 `_make_controls`) |
| src/ui/controls_dialog.gd | Settings ("," / Tools, Settings…) | The same PanelContainer, its other face |
| src/ui/render_dialog.gd | File, Render…: picture, turntable, animation | PanelContainer in the HUD on its own ColorRect scrim (render_dialog.gd:215) (main.gd:9266 `_make_render`) |
| src/ui/share_panel.gd | Share this model (File › Share…, toolbar Share) | PanelContainer in the HUD, under the toolbar (main.gd:9508 `_make_share_panel`) |
| src/ui/account_panel.gd | Account: who is signed in, Claude, the beta | PanelContainer in the HUD, centred (main.gd:8652) |
| src/ui/minifig_dialog.gd | Make a minifigure, slot by slot | PanelContainer in the HUD (main.gd:9067 `_make_figures`) |
| src/ui/mosaic_dialog.gd | How a picture is to be built (mosaic) | PanelContainer in the HUD (main.gd:9124 `_make_mosaic`) |
| src/ui/brickify_dialog.gd | Bring in a 3D model and lay it in LEGO | PanelContainer in the HUD (main.gd:9161 `_make_brickify`) |
| src/ui/element_dialog.gd | Make a part: family, size, name | PanelContainer in the HUD (main.gd:9199 `_make_elements`) |
| src/ui/mesh_part_dialog.gd | A part from a 3D file | PanelContainer laid over the dialog that opened it, inset 24 (`HudFront.add_beside`) |
| src/minifig/mould_editor.gd | Make a mould (hair, helmet) | PanelContainer over the minifigure dialog, inset 24 |
| src/prints/print_editor.gd | Draw a print or a sticker | PanelContainer covering the view, inset 24 (print_studio.gd `_cover`; main.gd:9232 `_make_studio`) |
| src/prints/sticker_sheet_dialog.gd | The model's sticker sheet | PanelContainer covering the view, inset 120 |
| src/prints/printed_versions.gd | Make, Printed versions… | PanelContainer covering the view, inset 80 |
| src/ui/page_editor.gd | Booklet page laid out by hand | Control in the HUD (main.gd:9547 `_make_page_editor`) |
| src/ui/studio_start.gd | The studio's first screen: where you left off | Card on its own scrim over the model (main.gd:13298 `_studio_start_now`) |
| src/ui/sign_in_gate.gd | The way in: sign in before anything | Control over the whole window with a centred card, no close (main.gd:8675) |
| src/main.gd:5503 | `_ask_make_sign_in`: sign in to post your build, over the step player or viewer | A second SignInGate |
| src/ui/share_view.gd:1166 | Build together (party) card in the viewer | PanelContainer in the viewer |

### BwSheet

| File | What it is (a few words, as the person meets it) | Today built as |
|---|---|---|
| src/ui/phone_shell.gd:2014 | The phone's sheet from the foot (half, full, fit; a side panel on a tablet) | `class Sheet extends PanelContainer`, dragged by its handle |
| src/ui/phone_shell.gd:561 | Parts sheet | `Sheet` |
| src/ui/phone_shell.gd:580 | Colour sheet | `Sheet` |
| src/ui/phone_shell.gd:581 | More sheet (the app's menus) | `Sheet` |
| src/ui/phone_shell.gd:583 | "This part" sheet (what a long press offers) | `Sheet` |
| src/ui/phone_shell.gd:584 | Open recent sheet | `Sheet` |
| src/ui/simple_more.gd | Simple's "more": every part of a row's kind, or every colour | PanelContainer over the model, from a tray tile (simple_layer.gd:520) |
| src/ui/steps_bar.gd | Steps, More: the rest of the timeline bar | **BwDialog, a BwSheet on a phone (questions)**; was `AcceptDialog.new()` shown as a sheet |
| src/ui/steps_bar.gd | "Go to a step" | **BwDialog, a BwSheet on a phone (questions)**; was `AcceptDialog.new()` shown as a sheet |
| src/ui/steps_bar.gd | "Find a step" on a phone or tablet | **BwSheet above the keyboard (questions)**; was `AcceptDialog.new()` above the keyboard |
| src/main.gd:14322 | `_size_tool_sheet`: the tools' sheet under the model on a phone (Motions, Simulate…) | The tool column re-laid under the model |
| src/ui/touch_sizing.gd | Every Godot dialog and HUD panel along the foot on a phone | `place_panel` / `_window_shown` resize and move each one |

### BwPopover

| File | What it is (a few words, as the person meets it) | Today built as |
|---|---|---|
| src/ui/command_palette.gd | Find a command by typing (Ctrl+/) | `extends PopupPanel`, over the model (shell.gd:135) |
| src/ui/controls_dialog.gd:732 | Settings: choose a favourite colour | `PopupPanel.new()` under the swatch |
| src/ui/pins_view.gd:49 | A pinned comment's card: who, what, Resolve | `PopupPanel.new()` beside the mark |
| src/ui/part_pins.gd:628 | "Comment on this part" beside a finger or pointer | PanelContainer on a full-window click-catching scrim (main.gd:4685 `_pin_offer`) |
| src/ui/step_comments.gd:131 | A step's comments, opened from its count | PanelContainer |
| src/ui/whats_this.gd:81 | What's This? bubble beside a control | PanelContainer bubble on a CanvasLayer |
| src/ui/typed_entry.gd | A number typed while moving or turning | PanelContainer placed near the pointer (`_place_near`) |
| src/ui/render_queue.gd | File, Render queue…: pictures waiting | PanelContainer hand-placed at the model's lower right |
| src/ui/stud_map.gd:68 | View, Stud directions: its legend | PanelContainer over the model's top left (shell.gd:4614) |
| src/ui/build_mode.gd:1043 | "Where does this go?" answer card (part_step.gd) | PanelContainer under Build it's top bar |
| src/ui/make_card.gd | Show your build: count, photo, Post | PanelContainer placed under the top bar (build_mode.gd:1082, share_view.gd:221) |
| src/ui/share_view.gd:514 | The viewer's play pill: what moves, Reset | PanelContainer under the bar at the left |

### BwToast

| File | What it is (a few words, as the person meets it) | Today built as |
|---|---|---|
| src/main.gd:7901 | `_build_ui`: the notices strip above the model | PanelContainer, shown while a notice in it is |
| src/main.gd:10429 | `_make_chips`: notices as chips; one chip "N notices" opens them | VBoxContainer of chips in the strip |
| src/main.gd:10343 | `_offer_assistant`: "Show the assistant", once | HBoxContainer in the strip |
| src/main.gd:3853 | `_on_script_error`: an app error, with Report this | RestoreNotice in the strip |
| src/main.gd:5966 | `_ask_prompt`: a challenge's brief, "Got it" | RestoreNotice in the strip |
| src/main.gd:8524 | `_build_ui`: graphics started in the simpler mode | RestoreNotice in the strip |
| src/ui/restore_notice.gd | The working model could not be opened | PanelContainer in the strip (main.gd:8506) |
| src/ui/seat_offer.gd | Seat an old model's parts on their studs | **BwDialog (questions)**: Seat them on their studs / Leave them; was a PanelContainer in the strip |
| src/ui/reload_offer.gd | Another tab saved this model: Reload | **BwDialog (questions)**: Reload it / Keep mine, the file it is about kept; was a PanelContainer in the strip |
| src/ui/moved_offer.gd | Update parts LDraw has renumbered | PanelContainer in the strip (shell.gd:577) |
| src/ui/update_offer.gd | "Brickworks has been updated": Reload (web) | **BwDialog (questions)**; was a PanelContainer in the strip |
| src/ui/update_notice.gd | "Brickworks 0.17.0 is ready" (desktop) | PanelContainer in the strip (main.gd:8545), its buttons the system's roles (questions); still to move: it shows the download's progress |
| src/ui/storage_offer.gd | This browser may clear your models | PanelContainer in the strip (main.gd:8571) |
| src/ui/account_full_offer.gd | The account is full, after a save | PanelContainer in the strip (main.gd:8599) |
| src/ui/first_acts.gd | Three first things to do with a copy, once | PanelContainer in the strip (main.gd:8476) |
| src/ui/part_pins.gd:695 | "Comments" on this model's parts | RestoreNotice in the strip |
| src/ui/part_pins.gd:273 | "Answer" to a comment | RestoreNotice in the strip |
| src/ui/share_view.gd:432 | "This model changed from step 3" with that step offered | PanelContainer under the viewer's bar |
| src/ui/simple_layer.gd:976 | Simple: a notice as one line, "Show" opens it | Button over the model |
| src/ui/simple_layer.gd:5096 | Simple's empty-plate offers: Start from a picture, Describe it | Buttons, gone once a part goes down |
| src/ui/simple_layer.gd | Simple: what was just said, for a few seconds | **BwToast (questions)**, no key tails; its selection line "N selected", hints twice; was a Label in the pill |
| src/ui/phone_shell.gd | Phone: what was just said, 4 seconds over the model's foot | **BwToast (questions)**; its standing line the count, hints twice; was a Label in the pill |
| src/ui/status_bar.gd | What just happened, on the left of the foot line | **BwToast (questions)** from `ModelBar.say`; the line keeps facts; was a Label written by `ModelBar.say` |
| src/ui/working.gd | What the app is busy with: words, a bar, Cancel | HBoxContainer in the status bar |
| src/ui/done_note.gd | A long job is done while you looked away | Taskbar flash or browser notification and a "Done · " title; no panel |

### BwDock

| File | What it is (a few words, as the person meets it) | Today built as |
|---|---|---|
| src/ui/side_dock.gd | A side panel that folds to its edge; a drawer on a phone | HBoxContainer (main.gd:7859, 8080, 8090) |
| src/ui/panel_stack.gd | A column of panels, one under another | Container (main.gd:7808, 8079) |
| src/ui/parts_bin.gd | The parts bin and its colours, down the left | PanelContainer in the left SideDock (main.gd:7758) |
| src/ui/outliner.gd | The model tree | PanelContainer in the right column |
| src/ui/inspector.gd | Properties of the selection; a compact one under the bin | PanelContainer in the right column (main.gd:8397 for the compact one) |
| src/ui/chat_panel.gd | The assistant's conversation | PanelContainer in the assistant SideDock (main.gd:8853 `_make_chat`) |
| src/main.gd:7872 | `_build_ui`: the tool column beside the model | ScrollContainer, shown while a panel in it is open |
| src/ui/pose_panel.gd | Build, Motions… | PanelContainer in the tool column (main.gd:9394 `_make_pose`) |
| src/ui/simulate_panel.gd | Tools, Simulate mechanism… | PanelContainer in the tool column (main.gd:9484 `_make_simulate`) |
| src/ui/hidden_colours_panel.gd | Tools, Colour the hidden parts… | PanelContainer in the tool column (main.gd:9467 `_make_hidden_colours`) |
| src/ui/stress_panel.gd | View, Stress: legend and weakest joints | PanelContainer in the tool column (main.gd:8629) |
| src/ui/flex_tool.gd:1453 | Make, Cable, hose or chain… | PanelContainer in the tool column (main.gd:8456) |
| src/ui/part_pins_panel.gd | Comments on parts, for the builder | PanelContainer in the tool column's look |
| src/ui/compare_view.gd | Compare with a save / two sets / the set | PanelContainer at the model's right edge (shell.gd:4781); centred for a set compare |

### BwToolbar + BwToolGroup

| File | What it is (a few words, as the person meets it) | Today built as |
|---|---|---|
| src/ui/model_bar.gd | The header: menus, the model's name, Account | PanelContainer (main.gd:7692) |
| src/ui/app_header.gd | The header every mode shares | RefCounted builder of the header's pieces |
| src/ui/toolbar.gd | The row of tools under the menus | PanelContainer; tools in a ButtonGroup (line 93), MenuButtons |
| src/ui/touch_tools.gd | The verbs a finger cannot reach otherwise | VBoxContainer (main.gd:8032) |
| src/ui/status_bar.gd | The line along the foot: counts, size, snap | PanelContainer (from shell.gd) |
| src/ui/steps_bar.gd | The timeline: steps to scrub or play | PanelContainer (main.gd:7975) |
| src/ui/find_replace_bar.gd | Edit › Find and replace… bar | PanelContainer in the HUD (main.gd:11236 `_find_replace`) |
| src/ui/finish_bar.gd | Edit › Finish the surfaces… bar | PanelContainer in the tool column or the HUD (main.gd:11287 `_finish_surfaces`) |
| src/ui/see_inside.gd:1047 | The cut-away strip over the model | PanelContainer |
| src/ui/phone_shell.gd:352 | Phone top bar: mark, name, Undo, Redo, Menu | PanelContainer |
| src/ui/phone_shell.gd:615 | Phone tool rail down the side | GridContainer of buttons (`_lay_rail`) |
| src/ui/phone_shell.gd:781 | Phone bars (`_bar_panel`) and the share row (line 1003) | PanelContainer |
| src/ui/simple_layer.gd:731 | Simple's tray: parts, colours, Undo, Redo | PanelContainer along the foot |
| src/ui/build_mode.gd:236 | Build it top bar: step number, progress | PanelContainer |
| src/ui/build_mode.gd:336 | Build it bottom bar: parts to pick up, Back, Next | PanelContainer with a callout card (line 348) |
| src/ui/share_view.gd:229 | The viewer's bar: name, version, Build it | PanelContainer |
| src/prints/print_editor.gd:345 | Print tools: Brush, Eraser, Line, Box, Oval, Fill | ButtonGroup row |
| src/minifig/mould_editor.gd:529 | Mould sculpting tools | ButtonGroup row |
| src/ui/mesh_part_dialog.gd:355 | Mesh part tools (Put on it, Name…) | ButtonGroup row |

### BwField / BwSegmented

| File | What it is (a few words, as the person meets it) | Today built as |
|---|---|---|
| src/ui/sign_in_form.gd | Sign in: email, then the code | VBoxContainer (sign_in_gate.gd:219) |
| src/ui/code_boxes.gd | The emailed code, a digit a box | Container of LineEdits |
| src/ui/key_form.gd | Your own Anthropic key | VBoxContainer in the assistant (chat_panel.gd:281) |
| src/ui/connector_form.gd | Connect your AI | VBoxContainer in the assistant (chat_panel.gd:1413) |
| src/ui/ai_settings.gd | Settings, AI: provider, model, key | VBoxContainer in Settings (controls_dialog.gd:228) |
| src/ui/controls_dialog.gd:867 | Settings form: interface, graphics, floor, updates, done note | Toggles, OptionButtons and SpinBoxes built in place |
| src/ui/floor_picker.gd | What the model stands on: baseplate, grid, nothing | VBoxContainer in Properties |
| src/ui/share_panel.gd:965 | Share's form: name, gallery, licence, tags, behind More options | Fields built in place |
| src/ui/simple_layer.gd:4976 | Simple's Describe it field, Build it, close | PanelContainer across the top |
| src/ui/app_header.gd:158 | Simple \| Full switch (header and phone) | ButtonGroup in a PanelContainer |
| src/ui/simple_layer.gd:819 | Simple tray's tabs (part groups) | ButtonGroup of buttons |
| src/ui/collection_dialog.gd:310 | My collection's three page buttons | Toggle buttons kept in `_tabs` |
| src/ui/library_dialog.gd:260 | The library's two shelf buttons | Toggle buttons kept in `_tabs` |
| src/ui/page_setup_dialog.gd:96 | Page setup's tabs | TabContainer |
| src/ui/compare_view.gd:827 | In both / Only in A / Only in B | TabBar |
| src/prints/print_editor.gd:290 | The part's areas to draw on | TabBar |
| src/ui/render_dialog.gd:840 | Render's Quick/Good/Best, look, plastic, size, background, frames | `_segments`: ButtonGroup rows |
| src/ui/build_mode.gd:382 | One part / Whole step | ButtonGroup |
| src/ui/split_view.gd:170 | View › Split: which side it looks from | ButtonGroup in its header |
| src/ui/see_inside.gd:1093 | Cut-away axis: X, Y, Z | ButtonGroup |
| src/ui/element_dialog.gd:268 | Make a part: family | ButtonGroup |
| src/ui/element_dialog.gd:347 | Make a part: studs on its top | ButtonGroup |
| src/ui/mosaic_dialog.gd:240 | Brick Art / Classic | ButtonGroup |
| src/ui/pattern_dialog.gd:77 | Pattern kind: row, grid, ring, along a hose | ButtonGroup |
| src/ui/feedback_dialog.gd:165 | Feedback kind: bug, idea, question | ButtonGroup of CheckBoxes |
| src/ui/ai_settings.gd:105 | Who designs | ButtonGroup |
| src/ui/controls_dialog.gd:1024 | Assistant: on, or build by hand only | ButtonGroup |
| src/ui/flex_tool.gd:1480 | Hose tool: what to lay | ButtonGroup |
| src/ui/sign_in_gate.gd:277 | "When were you born?" | ButtonGroup |

### Counts

- BwDialog: 61 (10 stock dialog subclasses, 29 stock dialogs made with `.new()`, 22 hand-built panels)
- BwSheet: 12
- BwPopover: 12
- BwToast: 25
- BwDock: 14
- BwToolbar + BwToolGroup: 19
- BwField / BwSegmented: 29 (9 forms, 20 tab or segmented choices)
- Total rows: 172
- Stock `AcceptDialog.new()` / `ConfirmationDialog.new()` outside src/dev: **32** (7 AcceptDialog, 25 ConfirmationDialog), in 14 files. Of them 29 are BwDialog rows and 3 (steps_bar.gd:1431, 1466, 3112) BwSheet rows. **0 after unit questions (12-06)**, and no class extends a stock dialog.
- Classes that extend a stock dialog: 10 (`extends AcceptDialog` 6, `extends ConfirmationDialog` 4), plus `extends PopupPanel` 1 (command_palette.gd) and `extends Window` 1 (placed_window.gd, screen-reader plumbing).

### Not classified

- Menus: shell.gd menus and right-click menu (1936), model_bar.gd `_saves` (369) and Into this model (1462), outliner.gd row menu (854), MenuButtons in toolbar.gd, parts_bin.gd (6470, 6481), page_setup_dialog.gd (228): 14 `PopupMenu.new()` / `MenuButton.new()`. No menu component in the set.
- File choosers: 6 `FileDialog.new()` (net/pick_image.gd, prints/picture_file.gd, ui/mesh_file_picker.gd, ui/model_file_picker.gd, ui/text_file_picker.gd, ui/save_to.gd), native where the platform has one.
- Lines that stay while a state lasts, not transient: assembly_banner.gd (editing a sub-assembly), first_build.gd (the seven-step tour), challenge_line.gd, net/together.gd:3103 (following someone in Build together).
- Whole screens or modes: build_mode.gd, share_view.gd, phone_shell.gd, simple_layer.gd (their pieces are listed above).
- controls_hint.gd: the faint key strip along the bottom.
- Content cards inside panels: chat_panel.gd room, run and sketch cards; library_dialog.gd model cards.
- Plumbing the components would absorb: hud_front.gd, modal_dialogs.gd, look.gd (styles engine dialogs), touch_sizing.gd, focus_guard.gd, placed_window.gd, main.gd:8978 `_add_to_hud`, main.gd:13968 `_inset`.
