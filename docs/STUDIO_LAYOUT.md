# The studio's layout (12-07, the owner: "inconsistent", "disorganized chaos" beside the other CAD programs; "start over")

The target pictures are in docs/layout/: desk.png (1440 x 900, a part selected, Rotate on), menu.png (File open) and
phone.png (390 x 844, Parts sheet up). The lead's studio.html (bench/results/lead-2026-11-05/studio2/) draws them, so every size and colour below can be read off it.
The app must look like these pictures, zone by zone. Pros' tools (Fusion 360, Onshape, Studio, Blender) all keep fixed
zones and never float controls over the model; neither do we.

## Zones (desktop, any window 1024 wide or more)
| zone | size | holds |
|---|---|---|
| App bar | 44 high | logo; menus File Edit View Build Tools Help; document tabs (name, unsaved dot, close, +); command search (300 wide, "Search commands and parts", Ctrl K); Undo, Redo; Simple / Full; Share (the one yellow button); notices bell; account |
| Tool bar | 40 high (toolbar, 12-19; it was 56) | one row, never a rail: Select Place Wall Roof Move Rotate Hinge Connect, then Paint Clone Hide Delete, then Snap and Turn pickers; at its right end Steps, Stability, Booklet, Render. A thin line (20 high) between the groups. Each tool a 32 square, its picture (20) alone; its tooltip its name and key ("Select   V") over what it does. Steps, Stability, Booklet and Render their word beside the picture, on one line, from 1200 across. The tool on: raised fill with the lines' hairline, and a yellow underline. Where a finger points (a coarse pointer outside the phone's layout): 52 high, every target 44 |
| Left panel | 288 wide (240-420 by dragging its edge) | tabs Parts, Model (the tree), Steps (the step list). Parts: search; kind chips that wrap, never cut; a heading with the count; a 3-across grid of tiles (picture, name, number); the colour palette docked at its foot |
| Viewport | the rest | the model, the view cube at its top right, the gizmos in the scene. NOTHING else: no rail, no floating tool groups, no banners, no toasts, no bars at the selection. One label belongs to the scene as a gizmo's does: Build your first model's card beside the part's glowing place (the step, its one line, Skip), its tail on the glow, inside the viewport's room, the same card at every size (uxaudit5 item 3); while it shows, the status bar says no hint of its own |
| Inspector | 300 wide (260-420) | nothing selected: the model's facts. One part: its card (picture, name, number, colour, step), Colour, Position, Rotation, Connection, then Clone Hide Delete. Several: their count, shared colour, the same actions |
| Status bar | 28 high | left: what the tool on does, or the last action said for 4 s ("Placed Brick 2 x 4"); right: bricks and weight, snap and turn, saved state |

- The left panel and the inspector are hidden and shown from View (and a key each); the viewport takes their room.
  They never overlap the viewport or each other.
- Inside a panel, two stacked regions are split by one handle (BwSplit, docs/APP_DESIGN_SYSTEM.md "Splits";
  splitpanel, 12-09): a hairline in the line role, dragged, double-clicked back, folded to the lower one's header,
  moved by the keys, each region kept at its least, remembered. Parts: the parts over the colours, which go from
  one row (the colour in use and the last used) to two (out of the box) to more rows to the whole colour picker in
  place as they are pulled up; All colours grows them there. Inspector: the selection over the model's facts.
- The sizes are a window's points at any size: a short window (1280 x 720, 1100 x 700) keeps the bars at 44, 40
  and 28 and its words at 12 and 13, the model gives up the height and a long panel scrolls; a big one (1920 x 1080)
  draws them no larger, and the model takes the room. Settings, Interface size makes the whole studio larger.
- Narrower windows fold by one table (below), so nothing ever leaves the window or overlaps, down to 760 x 560.
- Below 1350 wide the left panel and the inspector take turns beside the model, so the model keeps 60% of the window:
  the left panel shows; the inspector (View) or the assistant opens in its place, and the left panel comes back when
  it closes. A phone's top bar with the assistant on shows Share as its picture alone.

## Narrow windows (narrowfit, 12-07)
A desktop window is a unit a point at every width, in a browser as in the desktop app (a browser window under 1024
was given the phone's 720-unit scale, and at 933 x 600 the bars ran off its right edge). What gives way is one table,
src/ui/studio/folds.gd; each zone folds in its own order, each fold under its width in units:

| zone | fold | under |
|---|---|---|
| tool bar | Steps', Stability's, Booklet's and Render's words (pictures alone, words in tooltips) | 1200 |
| tool bar | Snap's and Turn's names (their choice stays; the status line says both) | 920 |
| tool bar | Wall and Roof into More (⋯) at the bar's right end, its menu under it (the Tools menu and their keys keep them too) | 720 |
| tool bar | Steps, Stability, Booklet and Render into More too | 700 |
| tool bar | Paint, Clone, Hide and Delete into More too | 580 |
| tool bar | Snap and Turn into More, each a submenu of its choices; the six tools stay | 440 |
| app bar | the search 200 wide saying "Search"; the History's chevron (the arrows' hold opens it) | 1200 |
| app bar | the search its picture alone | 1040 |
| app bar | Simple \| Full one control: the mode on now and a chevron, both modes in its menu | 1000 |
| app bar | Share its picture alone | 960 |
| app bar | the menus in one Menu | 900 |
| sides | the side panels 260 | 1200 |
| sides | the right column on its rail (the panels take turns) | 1350 |
| sides | the left panel on its rail too (back as the window widens, if the fold put it there) | 800 |

The app bar is one line at every width, never two rows (appbar, 12-11). Before any fold of the table, it gives way by
priority: the Claude chip's words (its dot stays at every width); the search to 200 saying "Search" while the tabs
would not all stand whole, then to its picture while they would not all stand at a fair seven letters; then the menus
in one Menu and Simple | Full one toggle before fewer than two tabs would stand whole; only then a tab into ⌄. The
logo, Share and the account stay whole. appbar_probe holds it at 1024-1920 with 1, 3 and 6 tabs, in English and German.

A bar still wider than the window (another language, a larger Interface size, a long name) takes its zone's next
folds in this order until it fits. The bars keep 44, 40 and 28 at every width. narrowfit_probe measures 760-1100
across at 600, 700 and 800 down and 760 x 560, at 1x and 2x; fit_check asks 1024 x 640, 933 x 600 @2x and 800 x 600.
- Every notice that today is a banner or a toast over the model (a challenge, the tour offer, a restored autosave, an
  update, "Opened Car") goes to the bell's list; the bell gets a yellow dot when there is something new. Errors that
  need an answer are a dialog.
- The radial menu stays (it appears only on demand, at the pointer). The floating bar at the selection goes: its
  actions are in the inspector and the right-click menu.

## Menus (menu.png)
- One look for every menu (top menus, the right-click menu, submenus, pickers): 300 wide at least, rows 30 high,
  a 16 px icon column (an icon only on the first, main command of a group; the column stays aligned), the label, the
  shortcut right-aligned in the muted colour, a chevron for a submenu, separators between groups. Rounded 10, one
  shadow.
- "…" only on a command that opens a dialog asking for more before it acts.
- Each command has one name, the registry's, the same in the menus, the tool bar, the command search and the docs.
- File: New model, Open…, Open recent ›, | Save, Save as…, Versions…, | Import ›, Export ›, Print instructions…, |
  Share…, | Close tab. Edit, View, Build, Tools and Help follow the same rules; every registry command is in one of
  them.

## Look
Dark: frame #0e0f12, bars and panels #16181c, fields and cards #1d2025, raised #262a31, lines #2b2f37 and #353a43;
text #eceef2, #a8aeb9, #737a86; the one accent #f2c230 (Share, the tool on, the chosen chip, the chosen colour);
green #3fb97a for "held". Radius 7-8 (menus 10). Text 13, small text 12, never under 12. One icon set (stroke icons,
1.75 wide). Light mode is the same layout with the light values of the same roles.

Lines, heights and corners (the owner, 12-07: "what color borders should be and minute spacing between tops and
bottoms of buttons", "all the curved borders ... aren't antialiased"): every outline one subtle hairline (white 10% on
dark, ink 12% on light), the accent only for focus and the chosen, no edge on a filled primary; every button and field
24, 28, 32, 40, 44 or 48 high with its words centred (as much room above as below); rooms on the 4-unit grid; every
rounded box anti-aliased at the window's density. All of it is the theme's (docs/APP_DESIGN_SYSTEM.md "Lines, heights,
corners"), never a control's own, and lookrules_probe measures it.

## Phone (phone.png, windows under 600 wide)
App bar 52: menu, the model's name (its tabs in a dropdown) with its unsaved dot (a tap saves, as the desk tab's dot
does), Undo, Redo, Share; a tablet's and a phone on its side's add Fit after Redo (an upright phone's Fit is More's).
The viewport. The status line, 28, over the dock (along the foot beside the rail on a phone on its side): what was
just done for 4 s, else what a finger does now, else the facts, the desk's status bar on a touch screen; the model's
name never gives way to it. A dock of 64 at the foot: Parts, Colour, Move, Rotate, Delete, More. Parts, Model, Steps
and the inspector are sheets that rise over the viewport with a grab handle, standing on the status line. Targets 44
or more. Nothing over the model: no pill, no Fit in its corner, no words at its top (uxaudit3, 12-08); Build your
first model's card by the glow is the scene's, as at a desk, under a sheet risen over it, and the status line keeps to
the facts while it shows (one instruction at a time).
The menu button is one picture (menu.svg) at the top bar's left at every touch size, upright, on its side and on a
tablet; it opens the app's menu (in a browser Back to brickworks.diy is in it). No cube, no word "Menu" (uxfixI).
More is a grid of the app's features, never the desktop's menu tree: tiles a picture over a word, three or more
across, each a fingertip both ways (Commands.MORE_FEATURES: Save, Open, Find, Steps, Booklet, Render, Parts list,
My sets, Build together, Share & export, Edit, View, Tools, Change, Make, Check, the assistant while on, Simple,
Settings, Help, Account; Fit where it is More's). A tile of one command runs it; the others open their own sheet in
More's place, the feature's name its title and a back chevron to the grid, its commands as rows; a greyed row is one
line, its reason the tooltip and said on the status line when tapped.
A phone on its side: every sheet opens from the left, beside the model, down to the screen's foot, 344 across (three
columns of parts); the status line runs under the model alone. The Parts sheet's chips fold into one filter button
beside the search that names what is shown, and the count line goes but for an empty list's reason. The status
line's first hint at rest goes for good once a part is picked or selected, at every touch size.

## Simple
The same frame. Its tool bar holds Simple's few tools; the left panel is Parts with its colours; no Model or Steps
tabs; no inspector. Switching keeps the model and the camera. On a touch screen the same app bar (Simple | Full,
Undo, the one Share, then as it has room Redo, the name and Fit; the dot is Save), its tray at the foot in the dock's
place and the status line over the tray; its own Save, Share, Undo, Redo, Fit and line no longer float over the
model (a chosen brick's Turn, Copy and Delete still come up at the model's foot, the next to move).
