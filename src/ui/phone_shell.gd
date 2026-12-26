## The app on a phone: built for a finger, not the desktop shrunk.
##
## walk180 found a phone given the desktop at half size: toolbar buttons
## 14 points across, colour swatches 9, a parts drawer over half the model
## that stayed open, and words for a mouse ("right-click", "Shift-drag").
## LEGO Builder is made for a phone and Mecabricks works by touch.
##
## So where Phone.on() says this is a phone, this replaces the menus, the
## toolbar, the key strip and the status line (Main hides them), laid out
## in points through Phone.px:
##
##   along the top    the app's header (AppHeader), the site's 60 points and a
##                    line: the menu button (the app's menu, one picture at
##                    every touch size), the model's name, the assistant while
##                    it is on, Undo and Redo
##   along the foot   one row of what a phone builder reaches for: Parts,
##                    Colour, Move, Rotate, Delete, and More, a grid of the
##                    app's features that holds every command of every menu
##   over the dock    the status line: what was just said, or in touch words
##                    what a finger does now (nothing over the model; Fit on
##                    the top bar)
##   sheets           the parts bin (Main's own, larger), swiped up to half
##                    or the whole screen; the colours, big swatches; More;
##                    and a part's own actions, a finger held on it, which
##                    are the desktop's right-click menu
##
## Every button runs what the desktop's does (Shell's commands, EditVerbs,
## the bin's own pick and swatch), so building behaves the same: only the
## controls change. Every target is at least Phone.TARGET points and no
## text under Phone.LEAST_TEXT.
##
## On a tablet (Phone.wide) the same, laid out wide: the sheets are panels
## down the sides between the bars, as the desktop's columns are, the parts
## on the left and the colours, More and a part's actions on the right. The
## parts stay open while the model is built beside them, and the model is
## framed in the room they leave (model_room); where there is no room for
## both sides, one opening puts the other away until it goes. The row's
## buttons keep their size, in the middle.
class_name PhoneShell
extends Control

## The header every mode has, the site's (src/ui/app_header.gd).
const AppHeader := preload("res://src/ui/app_header.gd")
const StudioLook := preload("res://src/ui/studio/studio_look.gd")
const StepsListScript := preload("res://src/ui/studio/steps_list.gd")
const KeepPillScript := preload("res://src/ui/keep_pill.gd")

var app: Node
var shell: Shell
## Laid out again in other points to the unit (a phone turned, a browser's
## zoom, a check that sets a browser's scale): the bars are another height
## in units, and Main's column keeps clear of them by this (Main
## ._phone_bars_room).
signal laid_out
## The old parts bin: made by Main and kept here out of sight, for what still
## works through it (the Colour sheet's choice, a set built from, Like this's
## list). No finger reaches it (phoneparts).
var bin: PartsBin
## The parts browser the Parts sheet holds (Main.parts_dock, PartsDock under a
## finger), the desktop's own, drawn by the point.
var browser: Control
## Laid out wide, for a tablet (Phone.wide).
var wide: bool = false
## A phone held on its side, wider than tall: the row of tools is a rail
## down the right edge under the header, where the right thumb is, and a
## sheet is a panel beside the model, Parts on the left and the rest by the
## rail (phonesizes). Along the foot at 844 x 390 the row and the header
## left the model 257 points of 390, and every sheet came up over all of
## it: the model could not be seen while a part was looked for, a colour
## chosen or More read.
var side: bool = false
## The rail's width, in units, while the phone is on its side.
var _rail: float = 0.0
## Each rail button's size, how it lays its picture and word out (one of
## [constant RAIL_MODES], or "alone"), and whether the rail shows the
## buttons' words at all ([method _lay_rail]).
var _rail_cell: Vector2 = Vector2.ZERO
var _rail_mode: String = "over"
var _rail_words: bool = true

## Points to units, when the chrome was last laid out.
var _k: float = 1.0
var _top: PanelContainer
var _row: PanelContainer
## The status line (uxaudit3, item 1): a slim strip of [constant STRIP]
## points across the screen's foot, over the dock (or the tray in Simple), the
## desktop's status bar on a touch screen. It says what was just done for a
## while ([method say]), else what a finger does now ([method hint]), else
## the model's facts. It is the one place a touch screen says either: the
## model's name stays in the top bar, and nothing is laid over the model
## (docs/STUDIO_LAYOUT.md). Before, a phone put what was said in the name's
## place, and a tablet a pill over the model's foot.
var _strip: PanelContainer
var _strip_words: Label
## The words the strip was last given, the width they were fitted to, and
## what it showed of them ([method _lay_strip]).
var _strip_fit: Array = ["", 0.0, ""]
## Fit, on the top bar after Redo where there is room (_share_top); More's
## on a phone held upright in Full. It was a round button over the model's
## top corner on a tablet and a phone on its side.
var _fit: Button
## The top bar's room after the name: a tablet's always, and Simple's on a
## phone where the name has given way (_share_simple).
var _top_gap: Control
## Share at the top bar's right end (phone.png).
var _share: Button
## Signed out, Sign in on the top bar (show_sign_in, trystudio).
var _sign_in: Button
## Whether it is wanted, kept for the bar made again at a turn: made hidden,
## a signed-out phone turned on its side and back had no Sign in on its bar
## until the account changed (turnframe_probe's pictures, pre261's too).
var _sign_in_wanted: bool = false
var _mark: Button
## The model's unsaved dot beside its name (studio3).
var _dirty: TextureRect
var _assistant: Button
## The assistant turned on, its button on the top bar where there is room
## for it (_share_top): More, View, Assistant opens it where there is not.
var _assistant_wanted: bool = false
var _name: LineEdit
## ⌄ beside the name, with document tabs on: the sheet of the open models.
var _tabs_button: Button = null
## How many models the window has open (Main._show_tabs).
var _tabs_open: int = 1


## The window's open models counted (Main._show_tabs): ⌄ shows while there is
## more than one, and the bar is shared out again.
func show_tabs(count: int) -> void:
	if count == _tabs_open:
		return
	_tabs_open = count
	if _tabs_button != null:
		_tabs_button.visible = count > 1
		# In the same call, as the dot (_process): never laid out a frame
		# wider than the window.
		_share_top()
## Simple | Full (AppHeader.controls_switch), before Menu.
var _switch: PanelContainer
## Simple's controls are up (set_simple): only the header is this shell's.
var simple: bool = false
## The sheets open when Simple came, each with how it stood: opened again
## when Full is back.
var _simple_left_sheets: Dictionary = {}
var _colour_button: Button
var _tool_buttons: Dictionary = {}
var _sheets: Array[Sheet] = []
var _parts: Sheet
var _colours: Sheet
var _more: Sheet
var _context: Sheet
## Open recent's saves, newest first (More's tile, [method _show_recent]).
var _recent: Sheet
## Show everything, a chip over the model while parts are hidden
## ([method _lay_show_all]).
var _show_all: Button
var _said: String = ""
var _said_until: int = 0
## The sheet opened last, which the page is told of first.
var _newest: Sheet
var _look_again_at: int = 0

## The header's height (AppHeader): the site's 60 points and its line.
const TOP := AppHeader.TALL + AppHeader.LINE
## The dock along the foot: 64, as phone.png draws it (docs/STUDIO_LAYOUT.md).
const ROW := 64.0
## The status line over it ([member _strip]): the desktop's status bar's 28,
## its words 13.
const STRIP := 28.0
## A dock button's height: the size scale's 48 (BwTokens.HEIGHTS xl, a tool's
## picture over its word), 8 above and below it in the dock's 64.
const DOCK_TOOL := 48.0
## A tablet's panel, across: the parts bin's own width and its margins.
const SIDE := 400.0
## A phone's panel on its side, across, where the model keeps MODEL_LEAST:
## three columns of parts (PartsDock.TILE_FINGER and their gaps), as tall as
## the screen under the top bar, its chips folded into one button
## (PartsDock.fold_filters). At 440 it held four columns of one row, under
## 200 points of tabs, search, chips and count (uxaudit5 item 5); the model
## beside it has the room the fourth column took.
const SIDE_PHONE := 344.0
## The least a phone's panel on its side is, across: two columns of More's
## tiles or of parts. With the rail in two columns at 130% and 150%, the
## room the model's least left was a sliver: More 77 points wide on an 844 x
## 390 phone in German, its tiles 20 points across and "Speichern" broken
## inside the word (railsave, 12-22; 41 points at 667 x 375).
const SIDE_LEAST := 240.0
## A rail button on a phone on its side, across: its picture and its word.
const RAIL_TOOL := 60.0
## A rail button's height, at most: the foot row's own, its picture over
## its word.
const RAIL_TALL := DOCK_TOOL
## The least air beside a rail button's word, to the next column's.
const RAIL_AIR := 8.0
## The most columns the rail takes with its words beside their pictures,
## and one more with its pictures alone ([method _lay_rail]).
const RAIL_MOST := 3
## How a rail button lays its picture and word out, in the order the rail
## tries them: the picture over the word, then beside it ([method
## _lay_rail]).
const RAIL_MODES: Array[String] = ["over", "beside"]
## The least a sheet opened half way is, in points: its head and a row of
## what it holds. Half a phone held sideways, 195 of its 390, was the Parts
## sheet's Done, search and tabs and not one part, so none could be tapped
## (phone, 2026-10-30); a sheet there opens whole.
const HALF_LEAST := 300.0
## The least a tablet's panels leave the model across.
const MODEL_LEAST := 300.0
## A tablet's row button, across at the most, and its name field. Each
## takes its share of the bar up to this ([method _wide_share]), so the row
## spreads for the width with air between the buttons, their words always
## shown: at a fingertip's 44 each, six were packed edge to edge in the
## middle of a 1,180-point bar (uxaudit5, 1180side_02).
const WIDE_TOOL := 120.0
const WIDE_NAME := 320.0
## A phone's name field, across, and the least it gives way to: past that,
## Redo leaves the top bar for More's Edit, where it is too.
const NAME := 120.0
const NAME_LEAST := 80.0
const LIT := Color(0.36, 0.6, 1.0, 0.38)

## Open's row that is no command of Shell's: Open recent's saves, a sheet of
## them newest first ([method _show_recent]).
const RECENT := "recent"
## A tile of More (Commands.MORE_FEATURES), in points: the least across one
## takes in its grid, its height (a picture over two lines of words), and the
## gap between tiles, the grid's 8.
const TILE_ACROSS := 96.0
const TILE_TALL := 80.0
const TILE_GAP := 8.0

## A check that holds a browser's scale in a desktop's window (phonepanels,
## twist_probe): the scale is left as it set it, and the rest is laid out
## as ever. One that stopped the whole of [method _process] for it kept
## the line over the model as it was: "opened Car — 61 bricks" stood over
## Motions and Simulate for minutes (phonepanels, smalls2).
var holds_scale: bool = false

## The row along the foot: [what, word, icon], each the short word and the
## picture of the command it stands for (Commands.PHONE_BAR), run the
## phone's own way ([method _chose]).
static var TOOLS: Array = Commands.phone_bar()


func _ready() -> void:
	_pin(self, 0.0, 0.0, 1.0, 1.0, Rect2())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(BwTheme.FOLLOWS)
	_build()
	get_viewport().size_changed.connect(_rebuild, CONNECT_DEFERRED)
	set_process(true)
	# What was just said is a toast (BwToast) over the model's foot, clear
	# of the bars and the tray along the screen's foot.
	BwToast.keep_clear = _toast_foot
	var camera: CadCamera = app.get("_camera") as CadCamera if app != null else null
	if camera != null:
		camera.tapped_with.connect(_fingers_tapped)
		camera.double_tapped.connect(_double_tapped)


## Two fingers tapped on the model undo and three redo, as an iPhone app
## that edits does (Procreate; Brick Creator 3D's "two-finger tap to
## undo"): the top bar's own Undo and Redo, and Ctrl+Z's (Shell's undo is
## EditVerbs.own_undo, which in Together is the person's own), saying what
## it took back. Where there is nothing to, it says so, as a key does: a
## gesture has no greyed button to show it.
func _fingers_tapped(fingers: int) -> void:
	if shell == null or not str(app.get("_viewing")).is_empty():
		return
	shell.run_key("undo" if fingers == 2 else "redo")


## A finger tapped twice on a part with the Select tool turns it as R does
## (EditVerbs.turn_by, the turn step: 90° unless Settings says otherwise),
## one step to undo: Brick Creator 3D's "double-tap a brick to rotate it".
## The taps have selected it already (Main's click), and the turn is that
## selection's. A part of a sub-assembly goes in instead, to edit inside it,
## as a double-click does on the desktop (walk4). Where a tap already means
## something it keeps it, and a double tap
## is two of them: with a part in hand each puts one down, in Delete each
## takes one off, a tool's tap is the tool's (the Rotate tool's second tap
## turns it), and with Select's adding on each adds or takes out. In
## Motions and Simulate a tap picks the part to pose or drive, and a turn
## there would be an edit in the middle of a pose: none. Nothing under the
## finger, a locked part (the tap said so) or a shared model being looked
## at: nothing.
func _double_tapped(at: Vector2) -> void:
	# In Simple its layer's own turn has it (SimpleLayer).
	if shell == null or not str(app.get("_viewing")).is_empty() or simple:
		return
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	if builder == null or verbs == null or verbs.mode != "select" or verbs.adding \
			or verbs.shows_ghost() or builder.is_carrying() or builder.is_holding_figure():
		return
	for busy: String in ["_pose_made", "_simulate_made"]:
		var panel: CanvasItem = app.get(busy) as CanvasItem
		if panel != null and panel.is_visible_in_tree():
			return
	# Measure's and the hose tool's taps are their points.
	for tool: String in ["_measure", "_flex"]:
		var taking: Node = app.get(tool) as Node
		if taking != null and bool(taking.get("active")):
			return
	var playback: BuildPlayback = app.get("_playback") as BuildPlayback
	if playback != null and playback.is_playing():
		return
	var brick: int = verbs.brick_at(at)
	if brick == 0 or builder.is_locked(brick) or not builder.selection.has(brick):
		return
	# A sub-assembly, the first tap having selected it whole: in, to edit
	# its parts, as the desktop's double-click goes in (Studio's), not
	# turned. Going in took 8 taps through More at 390, the part's actions'
	# hold timed by frames a loaded page drew late (appwalk3 F6).
	if shell.can("enter_assembly"):
		shell.run("enter_assembly")
		return
	verbs.turn_by(verbs.turn_step)
	app.call("_refresh_preview")


func p(points: float) -> float:
	return points * _k


## Another language: the bars' words are as wide as it says them.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _row != null and is_inside_tree():
		# The rail's columns are as wide as its words are said (_lay_rail).
		var rail_was: float = _rail
		_lay_rail()
		_share_top()
		_share_row()
		(app.get("_bar") as ModelBar).tabs.show_name()
		if _more != null and _more.is_open():
			_fill_more()
		# The status line, said in the last language when it was laid out
		# ("Gespeichert. Tippe zum Anmelden …" under French, langsweep2).
		_lay_strip()
		if _rail != rail_was:
			laid_out.emit()


## Laid out again for a new size (a phone turned): the bin and the name
## field are Main's and the bar's, taken out first and put back.
func _rebuild() -> void:
	var k: float = Phone.per_point(get_viewport())
	# Turned, the row moves from the foot to the side or back, whatever the
	# points to the unit (a check that holds a browser's scale keeps them).
	if absf(k - _k) < 0.01 * _k and _sideways() == side:
		# The same points to the unit, as after Settings, Interface size,
		# which scales the window and its units alike: only the bars' share
		# of the window has changed, across and, for the rail, down. A rail
		# grown to two columns is told, so the model keeps clear of it.
		var rail_was: float = _rail
		_lay_rail()
		_share_top()
		_share_row()
		if _rail != rail_was:
			laid_out.emit()
		return
	var began: int = Time.get_ticks_usec()
	# The bars made again for the new size; the sheets kept, with all they
	# hold (the parts browser, the old bin, More's tiles, the steps), and
	# turned to their new edge (_turn_sheets). Made again with the bars, the
	# Parts sheet's browser and the bin left the tree and came back into it,
	# each of their controls told, in the turn's frame (turnframe). Light and
	# dark makes the sheets again too, in the new theme's colours (retheme).
	var keep: bool = not _sheets.is_empty() and not _sheets_stale
	_sheets_stale = false
	# The model tree, which the Model page has lent (_show_page), given back;
	# the browser and the bin, Main's, taken out of whatever goes, and put in
	# the new ones.
	_give_tree_back()
	if not keep:
		_steps_page = null
	for kept: Control in [browser, bin]:
		if kept != null and kept.get_parent() != null and not (keep and _sheet_holds(kept)):
			kept.get_parent().remove_child(kept)
	_name.modulate.a = 1.0
	if _name.get_parent() != null:
		_name.get_parent().remove_child(_name)
	# What was open opens again, laid out for the new size; a part's actions
	# do not.
	var was: Array = []
	for sheet: Sheet in _sheets:
		if sheet.is_open() and sheet != _context:
			was.append([sheet, sheet.state])
	if keep and _context.is_open():
		_context.close(false)
	for child: Node in get_children():
		if keep and (child is Sheet or child == bin):
			continue
		remove_child(child)
		child.queue_free()
	if not keep:
		_sheets.clear()
	_tool_buttons.clear()
	_build()
	# The ask, under the name of the bar made again.
	if _asked.size() == 4:
		ask(_asked[0], _asked[1], _asked[2], _asked[3])
	for one: Array in was:
		var sheet: Sheet = one[0] if keep else {"Parts": _parts, "Colour": _colours, "More": _more,
			"Open recent": _recent}.get((one[0] as Sheet).title)
		if sheet == null:
			continue
		if sheet == _colours:
			_fill_colours()
		elif sheet == _more:
			_fill_more()
		_make_room(sheet)
		sheet.open(str(one[1]))
	FrameLaps.add(&"phone.rebuild", began)


## Whether [param control] is where a sheet kept across a turn holds it (the
## browser in the Parts sheet, the old bin beside the sheets): not in what the
## turn frees, the warm-up's window (_warm_soon) or a bar.
func _sheet_holds(control: Control) -> bool:
	return control.get_parent() == self or (_parts != null and _parts.is_ancestor_of(control))


## Set as light and dark turns: the next laying out makes the sheets again.
var _sheets_stale: bool = false


## Light or dark changed (BwTheme.set_dark): the bars made again in the
## theme's colours (studio3: the phone stayed dark in light).
func retheme() -> void:
	_k = -1.0
	_sheets_stale = true
	# The tools' column, its sheet here, in the theme of the moment: a phone
	# has no studio frame to dress it with the zones (toolcolumn).
	var tools: Control = app.get("_tool_column")
	if tools != null:
		BwTheme.redress(tools)
	# After the frame has dressed the bar's pieces again (StudioFrame.retheme).
	_rebuild.call_deferred()


## The phone's ink and ground in the theme of the moment.
static func _tone(role: String, alpha: float = 1.0) -> Color:
	return Color(BwTokens.colour(role, BwTheme.dark), BwTokens.colour(role, BwTheme.dark).a * alpha)


## A phone held upright, phone.png's bar: the menu button, the name and its
## dot, Undo, Redo, Share; Fit in More.
func _phone_bar() -> bool:
	return not wide and not side


## A phone, not a tablet, wider than it is tall.
func _sideways() -> bool:
	var room: Vector2 = get_viewport().get_visible_rect().size
	return not Phone.wide() and room.x > room.y


func _build() -> void:
	_k = Phone.per_point(get_viewport())
	# The themes' pictures by the point too, as the words and targets are:
	# the search's clear was a dot (BwTheme.icons_by_the_point).
	BwTheme.icons_by_the_point(_k)
	wide = Phone.wide()
	side = _sideways()
	_name = (app.get("_bar") as ModelBar).get("_name")

	# Along the top: the app's header, the mark, the name, the assistant, Undo,
	# Redo, and in a browser Menu.
	_top = PanelContainer.new()
	_top.mouse_filter = Control.MOUSE_FILTER_STOP
	# Its height the header's, the row centred in it, whatever its tallest
	# control: a margin round a fingertip's row made it 64 points, the
	# buttons 48 with their faces, where every other mode's is 61.
	_top.add_theme_stylebox_override("panel", AppHeader.ground(p(1.0), AppHeader.GUTTER_NARROW))
	_pin(_top, 0.0, 0.0, 1.0, 0.0, Rect2(0, 0, 0, p(TOP)))
	add_child(_top)
	var top_row := HBoxContainer.new()
	top_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_theme_constant_override("separation", ceili(p(6)))
	_top.add_child(top_row)
	# The mark first, as the desktop's bar and the site's header have it. In a
	# browser it is the way home, as the site's is, and the app's own menu is
	# Menu at the right; on the desktop it opens that menu. The menu is the
	# desktop's (ModelBar.mark), which Shell fills and keeps.
	# On a phone held upright the menu button (phone.png, studio3): the app's
	# menu, in a browser and on the desktop alike, where the cube and a
	# "Menu" at the far end took the room Redo needed.
	# One menu button with one picture at every touch size (uxaudit5 item
	# 4): it was this button upright, the cube and the word "Menu" at the bar's
	# far end on a phone on its side and on a tablet. In a browser the menu has
	# Back to brickworks.diy, the way home the cube was.
	_mark = _icon_button(Toolbar.TOOLS + "menu.svg", p(Phone.TARGET))
	_mark.accessibility_name = "Menu"
	_mark.tooltip_text = "Menu"
	_mark.name = "phone_app_menu"
	_mark.pressed.connect(_open_app_menu)
	top_row.add_child(_mark)
	# The bell's list where a phone has no bell: Menu's row Notices (Shell's
	# "notices") opens it under Menu, and Menu has the bell's dot while a
	# notice is unread.
	(app.get("_bar") as ModelBar).notices_under = _mark
	var dot := Control.new()
	dot.name = "phone_menu_dot"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(dot, 0.0, 0.0, 1.0, 1.0, Rect2())
	dot.draw.connect(func() -> void:
		if Notices.unread() > 0:
			var at := Vector2(dot.size.x - p(9.0), p(8.0))
			dot.draw_circle(at, p(5.5), BwTokens.colour("panel", BwTheme.dark))
			dot.draw_circle(at, p(4.0), BwTokens.colour("accent", BwTheme.dark)))
	_mark.add_child(dot)
	Notices.board().changed.connect(dot.queue_redraw)
	if _name.get_parent() != null:
		_name.get_parent().remove_child(_name)
	_name.custom_minimum_size = Vector2(p(WIDE_NAME if wide else NAME), p(Phone.TARGET))
	_name.size_flags_horizontal = Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL
	_name.add_theme_font_size_override("font_size", ceili(p(16)))
	# Its width is the bar's to give (_share_top): ModelBar made it with no
	# least of its own.
	top_row.add_child(_name)
	# Drawn as the tab draws it, cut with "…" past its room, at a finger's
	# size (DocTabs.dress_name), in the theme of the moment: dressed in the
	# dark one it was drawn white on a light bar (studio3).
	_name.theme = StudioLook.theme()
	(app.get("_bar") as ModelBar).tabs.dress_name()
	# Its unsaved dot beside it, as the desktop's tab has (phone.png), shown
	# while the tab's is (_process).
	_dirty = TextureRect.new()
	_dirty.name = "phone_unsaved"
	_dirty.texture = StudioLook.theme().get_icon(&"dot", &"BwIcons")
	_dirty.self_modulate = BwTokens.colour("accent", BwTheme.dark)
	# Its slot is Save's fingertip square less the gaps either side, the dot
	# drawn 12 points in its middle: Save then reaches the name's end and the
	# chevron's start and lies over neither. In a 12-point slot it covered the
	# name's last 16 points, so a tap at the name's end saved, and the chevron
	# lay over its right side (devicewalk on an iPad side by side, padfix).
	var row_gap: int = top_row.get_theme_constant("separation")
	_dirty.custom_minimum_size = Vector2(maxf(p(12), p(Phone.TARGET) - 2.0 * row_gap), p(12))
	_dirty.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dirty.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dirty.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dirty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dirty.visible = false
	top_row.add_child(_dirty)
	# And it is Save, as the desktop tab's dot is (studio3), in Full and in
	# Simple: a fingertip square round it, taking no room of the bar's, the
	# dot drawn as it is. Simple's own Save floated over the model (uxaudit3,
	# item 9).
	var save := Button.new()
	save.name = "phone_save"
	save.flat = true
	save.focus_mode = Control.FOCUS_NONE
	save.tooltip_text = "Save"
	save.accessibility_name = "Save"
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		save.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var reach: float = p(Phone.TARGET)
	_pin(save, 0.5, 0.5, 0.5, 0.5, Rect2(-reach * 0.5, -reach * 0.5, reach * 0.5, reach * 0.5))
	save.pressed.connect(_run_bar.bind("save"))
	_dirty.add_child(save)
	_tool_buttons["save"] = save
	# Its tabs (documents step 5): no strip on a phone; ⌄ beside the name
	# (phone.png) opens the sheet of the open models (Main.open_tab_sheet).
	_tabs_button = null
	if DocumentManager.tabs_on():
		_tabs_button = Button.new()
		_tabs_button.name = "phone_tabs"
		StudioLook.dress(_tabs_button, &"IconButton")
		_tabs_button.icon = StudioLook.theme().get_icon(&"chevron_down", &"BwIcons")
		_tabs_button.tooltip_text = "Open models"
		_tabs_button.accessibility_name = "Open models"
		_tabs_button.custom_minimum_size = Vector2(p(Phone.TARGET), p(Phone.TARGET))
		_tabs_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_tabs_button.pressed.connect(func() -> void: app.call("open_tab_sheet"))
		# Only while there is another model to go to (show_tabs): with one, its
		# room is the name's and the assistant's (fit_check at 360 found the
		# assistant's button given way to it).
		_tabs_button.visible = _tabs_open > 1
		top_row.add_child(_tabs_button)
	# The room the name leaves, taken where it shows on a tablet, or where
	# Simple's bar has given the name way (_share_simple): Share keeps the
	# bar's right end either way.
	_top_gap = Control.new()
	_top_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_gap.visible = wide
	top_row.add_child(_top_gap)
	# The assistant, while it is on: its drawer's rail shows only while the
	# drawer is open, so without this a phone that turned it on had no way
	# to it but More, View, Assistant.
	_assistant = Button.new()
	_assistant.name = "phone_assistant"
	_assistant.accessibility_name = "Assistant"
	_assistant.custom_minimum_size = Vector2(p(Phone.TARGET + 4.0), p(Phone.TARGET + 4.0))
	_faces(_assistant, p(10))
	var spark := RowPicture.new()
	spark.kind = "assistant"
	spark.phone = self
	spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(spark, 0.0, 0.0, 1.0, 1.0, Rect2())
	_assistant.add_child(spark)
	_assistant.pressed.connect(func() -> void: shell.run("panel_assistant"))
	_assistant_wanted = shell != null and shell.assistant_shown
	_assistant.visible = _assistant_wanted
	top_row.add_child(_assistant)
	_tool_buttons["assistant"] = _assistant
	for one: Array in [["undo", "undo"], ["redo", "redo"]]:
		# A fingertip square, no more: the name has the rest (phonebar).
		var button: Button = _icon_button(Toolbar.TOOLS + str(one[1]) + ".svg", p(Phone.TARGET))
		button.name = "phone_" + str(one[0])
		var what: String = str(one[0])
		button.pressed.connect(_run_bar.bind(what))
		# Held, the History rises from the foot (HistoryTimeline's sheet).
		HoldOpens.attach(button, func() -> void: app.call("toggle_history", button))
		top_row.add_child(button)
		_tool_buttons[what] = button
	# Fit after them, where the bar has room for it (_share_top): the view's
	# one button on a touch screen, which has no view cube. It stood over the
	# model's corner (uxaudit3, items 1 and 9).
	_fit = _icon_button(Toolbar.TOOLS + "fit.svg", p(Phone.TARGET))
	_fit.name = "phone_fit"
	_fit.tooltip_text = "Fit"
	_fit.accessibility_name = "Fit"
	_fit.pressed.connect(_run_bar.bind("fit"))
	top_row.add_child(_fit)
	# Simple | Full, the controls over the model (Main.use_controls), before
	# Menu as the site's header has its mode switch before its menu.
	_switch = AppHeader.controls_switch(p(1.0), true, func(layer: StringName) -> void:
		app.call("use_controls", layer), app.call("controls_layer") if app.has_method("controls_layer") else &"full")
	# From the theme's roles, as the desk's bar draws it, each side a
	# fingertip tall: the site header's own dark stood on a light bar
	# (polish6, a tablet in light).
	AppHeader.theme_switch(_switch, p(Phone.TARGET), ceili(p(15)))
	top_row.add_child(_switch)
	_switch.item_rect_changed.connect(func() -> void: header_moved.emit())
	# Signed out, a quiet Sign in where a signed-in person's account is
	# reached (trystudio): the door, saying what an account gives (Account,
	# More's Account tile, the same). A tablet and a phone had no way to sign
	# in in sight. Its word gives way to its picture where the bar has no
	# room (_share_top); shown only while it applies (show_sign_in).
	_sign_in = Button.new()
	_sign_in.name = "phone_sign_in"
	StudioLook.dress_header(_sign_in, &"QuietButton")
	_sign_in.focus_mode = Control.FOCUS_NONE
	_sign_in.add_theme_font_size_override("font_size", ceili(p(15)))
	_sign_in.custom_minimum_size = Vector2(0, p(Phone.TARGET))
	_sign_in.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sign_in.accessibility_name = "Sign in"
	_sign_in.pressed.connect(func() -> void: shell.run("account"))
	_sign_in.visible = _sign_in_wanted
	_sign_in_worded(true)
	top_row.add_child(_sign_in)
	_share = Button.new()
	_share.name = "phone_share"
	StudioLook.dress_header(_share, &"PrimaryButton")
	_share.text = "Share"
	_share.icon =Icons.icon_for(Toolbar.TOOLS + "share.svg", p(18), Icons.density(self))
	_share.focus_mode = Control.FOCUS_NONE
	# Its word at the phone's size, as the bar's other words are (_name's 16).
	_share.add_theme_font_size_override("font_size", ceili(p(15)))
	_share.custom_minimum_size = Vector2(0, p(Phone.TARGET))
	_share.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_share.pressed.connect(_run_bar.bind("share"))
	_share.gui_input.connect(_share_waits)
	_tool_buttons["share"] = _share
	top_row.add_child(_share)
	# The bar shared again whenever one of its controls comes out wider or
	# narrower than it was measured: words measured only once drawn (the
	# switch: Full cut off at a 390 phone's edge), a face or a size come
	# later. Shared only when the window or a fold changed, Share stood
	# 3 points past a 390 phone's edge (uxfixY's Welcome back; reds21), as the
	# desk's bar's Claude chip grew in place with nothing folded (appbar).
	# The name's width is the bar's to give, never a reason to give it again.
	for child: Node in top_row.get_children():
		if child != _name and child != _top_gap and child is Control:
			(child as Control).minimum_size_changed.connect(_share_soon)
	_share_top()

	# Along the foot: one row. On a phone on its side, a rail down the right
	# edge under the header instead, its tools in the middle of its height
	# where a thumb holding the phone rests: one column where each has its
	# picture over its word, two where seven of them are taller than the
	# rail (at 844 x 390, 321 points for 434).
	_row = _bar_panel()
	add_child(_row)
	_rail = 0.0
	if side:
		var face: StyleBoxFlat = _row.get_theme_stylebox("panel") as StyleBoxFlat
		# One change: the bar is in the tree, and a line moved alone was
		# smoothed with its other sides not yet moved (BwTheme.at_once).
		var rail_room: float = p(4)
		BwTheme.at_once(face, func() -> void:
			face.border_width_top = 0
			face.border_width_bottom = 0
			face.border_width_left = 1
			face.content_margin_left = rail_room
			face.content_margin_right = rail_room)
		var grid := GridContainer.new()
		grid.add_theme_constant_override("h_separation", 0)
		grid.add_theme_constant_override("v_separation", 0)
		grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(grid)
		for tool: Array in TOOLS:
			var button: Button = _tool(str(tool[0]), str(tool[1]), str(tool[2]))
			button.size_flags_horizontal = Control.SIZE_FILL
			grid.add_child(button)
		_lay_rail()
	else:
		_pin(_row, 0.0, 1.0, 1.0, 1.0, Rect2(0, -p(ROW), 0, 0))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 0)
		if wide:
			line.alignment = BoxContainer.ALIGNMENT_CENTER
		_row.add_child(line)
		for tool: Array in TOOLS:
			var button: Button = _tool(str(tool[0]), str(tool[1]), str(tool[2]))
			if wide:
				button.size_flags_horizontal = Control.SIZE_FILL
				button.custom_minimum_size.x = _wide_share()
			line.add_child(button)
	_share_row()

	# The status line, a zone of its own over the dock, the desktop's status
	# bar's look: the bars' ground, a hairline on the model's side, its words
	# the status line's soft ink, one line ([method _lay_strip]).
	_strip = PanelContainer.new()
	_strip.name = "phone_status"
	var strip_face := StyleBoxFlat.new()
	strip_face.bg_color = _tone("panel")
	strip_face.border_color = _tone("line")
	strip_face.border_width_top = maxi(1, roundi(p(1.0)))
	strip_face.content_margin_left = p(AppHeader.GUTTER_NARROW)
	strip_face.content_margin_right = p(AppHeader.GUTTER_NARROW)
	_strip.add_theme_stylebox_override("panel", strip_face)
	# A tap on it is no tap on the model (covers).
	_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	# And, while the bell's offer stands on it, the offer's act (offer).
	_strip.gui_input.connect(_on_strip_input)
	_strip_words = Label.new()
	_strip_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_strip_words.clip_text = true
	_strip_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_strip_words.add_theme_font_size_override("font_size", ceili(p(13)))
	_strip_words.add_theme_color_override("font_color", _tone("ink_soft"))
	_strip_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Said in the window's language as it is fitted (_lay_strip): its words
	# cut to fit are not a sentence to look up again.
	_strip_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_strip_words.accessibility_live = AccessibilityServer.LIVE_POLITE
	_strip.add_child(_strip_words)
	_strip_fit = ["", 0.0, ""]
	add_child(_strip)
	# A guest's one ask (KeepAsk), a row of the top bar under the name while
	# it stands (ask): the pill and Not now, a finger's 44 each, the model's
	# room under it. On the status line, "Saved “My build”" covered it at the
	# moment it was due (uxaudit15 #1).
	_ask_bar = PanelContainer.new()
	_ask_bar.name = "phone_ask_bar"
	_ask_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	# The theme's ground of the bars along the top, its line under it.
	StudioLook.dress_header(_ask_bar, &"FrameBar")
	_ask_bar.visible = false
	_ask_pill = KeepPillScript.new(true, ceili(p(15)))
	_ask_pill.visible = true
	_ask_pill.alignment = BoxContainer.ALIGNMENT_BEGIN
	for button: Button in [_ask_pill.pill, _ask_pill.not_now]:
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(p(Phone.TARGET), p(Phone.TARGET))
	# The pill at the top bar's gutter, under the bar's first control.
	var gutter := Control.new()
	gutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gutter.custom_minimum_size.x = maxf(0.0, p(AppHeader.GUTTER_NARROW) - 10.0 - 8.0)
	_ask_pill.add_child(gutter)
	_ask_pill.move_child(gutter, 0)
	_ask_pill.pill.name = "phone_keep_ask"
	_ask_pill.not_now.name = "phone_keep_ask_not_now"
	# Not now at the row's end, the pill at its start.
	_ask_pill.pill.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
	_ask_bar.add_child(_ask_pill)
	add_child(_ask_bar)

	# Show everything, over the model's other top corner while parts are
	# hidden (phonechrome): hidden by Find a command or a part's actions,
	# they came back only by More, Edit, a drag down its rows and the row,
	# 5 taps at 390, and More stayed up over the model (docs/APP_UX12.md,
	# rough edge 11). One tap here, and a sheet over the model goes with it.
	_show_all = Button.new()
	_show_all.name = "phone_show_all"
	_show_all.focus_mode = Control.FOCUS_NONE
	_show_all.visible = false
	_show_all.add_theme_font_size_override("font_size", ceili(p(15)))
	_show_all.custom_minimum_size = Vector2(0, p(Phone.TARGET + 4.0))
	for state: String in ["normal", "hover", "pressed"]:
		var chip := StyleBoxFlat.new()
		chip.bg_color = Color(0.11, 0.12, 0.14, {"normal": 0.82, "hover": 0.9, "pressed": 0.95}[state])
		chip.border_color = Color(LIT, 0.9)
		chip.set_border_width_all(ceili(p(1)))
		chip.set_corner_radius_all(ceili(p(24)))
		chip.content_margin_left = p(16)
		chip.content_margin_right = p(16)
		_show_all.add_theme_stylebox_override(state, chip)
	_show_all.pressed.connect(func() -> void:
		for sheet: Sheet in _sheets:
			if sheet.is_open() and (sheet != _parts or not wide):
				sheet.close(false)
		shell.run("show_all"))
	add_child(_show_all)

	if _sheets.is_empty():
		_make_sheets()
	else:
		_turn_sheets()
	_show_simple()
	_lay_over()
	_lay_strip()
	_share_top.call_deferred()
	_warm_later()
	laid_out.emit()


## The phone's sheets made, each from its edge ([method _edge_for]).
func _make_sheets() -> void:
	# The Parts sheet holds the desktop's parts browser (PartsDock), laid out
	# for a finger (phoneparts, 12-07): the same search, places, kinds, tiles,
	# Techniques and the part in hand's colours as the studio's left panel,
	# where it held the old bin, which no other mode shows any more.
	_parts = _sheet("Parts", false)
	# Parts, Model and Steps along its top, as the studio's left panel has
	# them (phone.png): the browser, the model tree, the model's steps.
	_parts.add_tabs(PAGES, _show_page)
	_parts.light_tab("Parts")
	_page = "Parts"
	# Its half stop whole rows of tiles and the colours under them, the model
	# in sight above it (_parts_half).
	_parts.half_wants = _parts_half
	_parts.visibility_changed.connect(_parts_seen)
	# Made the first time it is wanted (_ensure_browser): once the catalogue
	# is here (_warm_soon), or a tap on Parts before then. Made with the bars,
	# its script was compiled in the phone's first screen.
	if browser != null:
		_mount_browser()
	# The old bin out of sight, for what still works through it.
	if bin != null:
		bin.visible = false
		add_child(bin)
	_colours = _sheet("Colour", true)
	_more = _sheet("More", true)
	_context = _sheet("This part", true)
	_recent = _sheet("Open recent", true)


## The sheets kept across a turn ([method _rebuild]), each from its new edge,
## under the bars made again as they were made before them, and the Parts
## sheet on its Parts page, as a sheet made afresh opens.
func _turn_sheets() -> void:
	for sheet: Sheet in _sheets:
		sheet.set_edge(_edge_for(sheet.title))
		# Its face by the new point, whether or not its size moves.
		sheet._fit_face()
	var at: int = 0
	for bar: Control in [_top, _row, _strip, _show_all]:
		move_child(bar, at)
		at += 1
	if browser != null:
		_mount_browser()
	if bin != null and bin.get_parent() == null:
		bin.visible = false
		add_child(bin)
	_show_page("Parts")


## The rail laid out for the room under the header now, by one rule for
## every short window: every picture whole, at 100%'s 24 points, and every
## word whole, the button laid out the first of these ways that fits:
##   "over"    its picture over its word, in one column or two, where the
##             seven fit down the window at their own height (as at 100%);
##   "beside"  its picture beside its word, a fingertip tall, in one to
##             three columns, where the window is too short for that;
##   "alone"   its picture alone, a fingertip square, said by its word and
##             its tooltip ([method _share_row]), only where neither fits
##             or the words would leave the model under [constant
##             MODEL_LEAST] across (an SE on its side at 150%).
## Each column as wide as the widest word in the window's language. Each
## button's height read from the button itself with its full picture and
## its word ([method _rail_cell_for]): estimated, it came out 10 points
## short and _share_row shrank every picture to fit (21 points at 100%).
##
## Never a smaller picture: shrunk to fit at 150% on an 844 x 390 phone,
## Parts, Turn, Tip, Select and Delete were specks and Colour's swatch lay
## over its word (livereds373's 569963d64, the lead's look). A word beside
## its picture is a toolbar's own short form, and keeps the words for the
## person who chose a bigger interface to read them.
## Laid out again whenever the window changes with the points to the unit
## kept ([method _rebuild]): Settings, Interface size takes the window's
## height in units down by its scale (app_a11y, from 1332fb2c0).
func _lay_rail() -> void:
	if not side or _row == null or _row.get_child_count() == 0:
		return
	var grid: GridContainer = _row.get_child(0) as GridContainer
	if grid == null:
		return
	var face: Vector2 = _row.get_theme_stylebox("panel").get_minimum_size()
	var room: Vector2 = get_viewport().get_visible_rect().size
	var down: float = room.y - top_height() - face.y
	var across: float = room.x - p(MODEL_LEAST) - face.x
	var columns: int = 0
	var cell := Vector2.ZERO
	for mode: String in RAIL_MODES:
		cell = _rail_cell_for(grid, mode)
		columns = _rail_columns(down, cell.y, 2 if mode == "over" else RAIL_MOST)
		if columns > 0 and cell.x * columns <= across:
			_rail_mode = mode
			break
		columns = 0
	if columns == 0:
		_rail_mode = "alone"
		cell = _rail_cell_for(grid, "alone")
		columns = _rail_columns(down, cell.y, RAIL_MOST + 1)
		if columns == 0:
			columns = RAIL_MOST + 1
	_rail_words = _rail_mode != "alone"
	var rows: int = ceili(TOOLS.size() / float(columns))
	# As tall as the foot row's buttons where there is room, as tall as each
	# needs where there is not, and never less: a height of the size scale
	# either way (lookrules2: 52 and 54 were not).
	var tall: float = _on_scale(cell.y, minf(p(RAIL_TALL), floorf(down / rows)))
	_rail_cell = Vector2(cell.x, tall)
	_rail = cell.x * columns + face.x
	_pin(_row, 1.0, 0.0, 1.0, 1.0, Rect2(-_rail, top_height(), 0, 0))
	grid.columns = columns
	for button: Node in grid.get_children():
		_rail_dress(button as Button, _rail_mode)
		(button as Control).custom_minimum_size = _rail_cell


## The tallest height of the size scale (BwTokens.HEIGHTS, in points) from
## [param least] to [param most] units; where none is, the least step over
## [param least].
func _on_scale(least: float, most: float) -> float:
	var steps: Array = BwTokens.HEIGHTS.values()
	steps.sort()
	var best: float = -1.0
	for step: Variant in steps:
		var tall: float = p(float(step))
		if tall >= least - 0.01 and tall <= most + 0.01:
			best = tall
	if best > 0.0:
		return best
	for step: Variant in steps:
		if p(float(step)) >= least - 0.01:
			return p(float(step))
	return least


## The fewest columns, up to [param most], in which the rail's rows each
## [param least] tall fit [param down]; 0 where none do.
func _rail_columns(down: float, least: float, most: int = RAIL_MOST) -> int:
	for columns: int in range(1, most + 1):
		if ceili(TOOLS.size() / float(columns)) * least <= down:
			return columns
	return 0


## A rail button's picture and word put as [param mode] lays them out
## ([method _lay_rail]): over, beside, or the picture alone.
func _rail_dress(button: Button, mode: String) -> void:
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT if mode == "beside" else HORIZONTAL_ALIGNMENT_CENTER
	(button as BwToolButton).lay = BwToolButton.Lay.BESIDE if mode == "beside" else BwToolButton.Lay.OVER


## The least cell a rail button needs laid out as [param mode] with its
## whole 24-point picture and its whole word: the height read from the
## button (its face, the picture, the gap Button puts between picture and
## word, the word's line), the width from the widest word in the window's
## language, and a fingertip each way at the least. Each button is left
## dressed for [param mode] with its full picture and word, as
## [method _share_row] dresses it next.
func _rail_cell_for(grid: GridContainer, mode: String) -> Vector2:
	var cell := Vector2(p(Phone.TARGET + 4.0), p(Phone.TARGET))
	for node: Node in grid.get_children():
		var button: BwToolButton = node as BwToolButton
		_rail_dress(button, mode)
		var word: String = str(button.get_meta("word", ""))
		button.word = "" if mode == "alone" else word
		button.picture = _row_picture(button, p(24))
		var least: Vector2 = button.needs()
		cell.y = maxf(cell.y, ceilf(least.y))
		if mode == "alone":
			continue
		var wide: float = _word_needs(button) + p(RAIL_AIR)
		if mode == "beside":
			wide += float(button.picture.get_width()) + button.gap
		cell.x = maxf(cell.x, maxf(p(RAIL_TOOL), wide))
	return cell


## How wide [param button]'s word is in the window's language, inside its
## face's margins: "Auswählen" is near twice "Select" (wide150b).
func _word_needs(button: Button) -> float:
	var font: Font = button.get_theme_font("font")
	return ceilf(font.get_string_size(button.atr(str(button.get_meta("word", ""))),
		HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
		+ button.get_theme_stylebox("normal").get_minimum_size().x)


## Simple's controls over the model or the studio's (Main.use_controls): in
## Simple the top bar is the same bar, the name, Undo, Redo, Fit where there
## is room, Simple | Full and Share, all run as Simple runs them (_run_bar),
## and the status line stands over Simple's tray; the sheets are closed and
## the dock put away for the tray (uxaudit3, item 9: Simple floated its own
## Save, Share, Undo, Redo and Fit over the model beside the bar's Share).
## Back in Full, all of it as it was.
func set_simple(yes: bool) -> void:
	if yes == simple:
		return
	simple = yes
	if yes:
		# Put away, each as it stood, and opened again on the way back as it
		# was (simplereview's phone case: the parts sheet open in Full was
		# shut on return). Not a part's menu: its part may be gone by then.
		_simple_left_sheets.clear()
		for sheet: Sheet in _sheets:
			if sheet.is_open():
				if sheet != _context:
					_simple_left_sheets[sheet] = sheet.state
				sheet.close(false)
	else:
		# Untyped: a sheet freed while Simple was up (a theme change makes some
		# again) is still a key here, and a typed loop variable given a freed
		# instance is a script error (scrollgutter_probe, Simple to Full after
		# Light).
		for left: Variant in _simple_left_sheets:
			if is_instance_valid(left) and not (left as Sheet).is_open():
				(left as Sheet).open(str(_simple_left_sheets[left]))
		_simple_left_sheets.clear()
	_show_simple()
	_share_top()
	laid_out.emit()


func _show_simple() -> void:
	if _top == null:
		return
	AppHeader.show_controls(_switch, &"simple" if simple else &"full")
	# In Simple the switch is the way back, on the bar always; in Full the bar
	# keeps it only where there is room (_share_top).
	if simple and _switch != null:
		_switch.visible = true
	# The dock is Full's; Simple's tray stands in its place.
	if _row != null:
		_row.visible = not simple
	for control: Control in [_name, _tool_buttons.get("undo")]:
		if control != null:
			control.visible = true
	if _show_all != null and simple:
		_show_all.visible = false
	if _assistant != null:
		_assistant.visible = _assistant_wanted and not simple
	# Redo, Fit and the name's width: the bar shared again (_share_top).


## The top bar's Share drawn as [param role]: SecondaryButton while another
## control is the screen's one primary (FirstActs' Send it back), else
## PrimaryButton (Main._share_steps_down).
func share_as(role: StringName) -> void:
	if _share != null:
		_share.theme_type_variation = role


## A top bar button's command: Simple's own while Simple is up, as the
## desktop's bar runs it there (Main's command_wanted, SimpleLayer
## .run_command: the moment let go of first, its Fit its world's), else
## Shell's.
## Share tapped while it is greyed, which a disabled button answers with
## nothing: why it waits, said as the desk's Share says it (ModelBar).
func _share_waits(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if _share.disabled and press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT \
			and shell != null and shell.bar != null:
		shell.bar.say(ModelBar.NOTHING_TO_SHARE)


func _run_bar(what: String) -> void:
	var layer: Node = app.get("_simple") if simple and app != null else null
	if layer != null and bool(layer.call("run_command", what)):
		return
	shell.run(what)


## Anchors left, top, right, bottom and the offsets from them, as
## Rect2(left, top, right, bottom): set together, so none is moved to keep
## the control where it was before it had a size.
static func _pin(control: Control, left: float, top: float, right: float, bottom: float,
		offsets: Rect2) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = offsets.position.x
	control.offset_top = offsets.position.y
	control.offset_right = offsets.size.x
	control.offset_bottom = offsets.size.y


func _part_picked(_part_id: String) -> void:
	# The line's first hint (Parts to pick one…) has done its work.
	ShellPrefs.used(IDLE_TIP_KEY)
	# A tablet's stays, beside the model, for the next.
	if wide:
		return
	if _parts != null and _parts.is_open() and not bool(browser.call(&"is_dragging_part")):
		_parts.close()


func _held_whole(_parts_held: Array, _name: String) -> void:
	_part_picked("")


## The parts browser in the Parts sheet, drawn by the point as everything a
## sheet holds is (Sheet.face): the browser is laid out in the units its
## Theme is drawn in, as a desktop's, and a phone's browser has more units
## than points (735 across 390). It brings no face of its own there: the
## sheet's is its face (PartsDock.in_sheet). Its own header (the title, the swatch, tiles or a
## list) is the sheet's head here, as the studio's left panel hides it
## (Main, under the frame); its colours a row at its foot where the room
## allows, and on a phone the Colour sheet, opened from that foot, with the
## part in hand's colours and its sets in words (_fill_colours).
func _ensure_browser() -> void:
	if _parts != null and (browser == null or not _parts.is_ancestor_of(browser)):
		_mount_browser()


func _mount_browser() -> void:
	if browser == null:
		browser = app.call("parts_dock")
	# The sheet's own holder, made once a sheet (a turn makes a new sheet).
	var holder: BrowserHolder = _parts.body.get_node_or_null(^"PartsBrowser") as BrowserHolder
	if holder == null:
		holder = BrowserHolder.new()
		holder.name = "PartsBrowser"
		_parts.body.add_child(holder)
	holder.browser = browser
	holder.visible = _page == "Parts"
	if browser.get_parent() != holder:
		if browser.get_parent() != null:
			browser.get_parent().remove_child(browser)
		holder.add_child(browser)
	holder.fit()
	# Its half stop is as tall as two rows of its tiles, which are as tall as
	# they are wide: placed again once they are laid out at the sheet's width.
	var grid: Control = browser.get("_grid") as Control
	if grid != null and not grid.resized.is_connected(_parts_rows_resized):
		grid.resized.connect(_parts_rows_resized, CONNECT_DEFERRED)
	var head: Control = browser.find_child("Head", true, false) as Control
	if head != null:
		head.visible = false
	# The few swatches at its foot only where a panel down a tablet's side has
	# the height: a phone's half sheet had its first row of tiles cut by them.
	var swatches: Control = browser.find_child("PaletteColours", true, false) as Control
	if swatches != null:
		swatches.visible = wide
	# On a phone's side the panel is 329 points tall: the foot left its tiles
	# no whole row. The Colour button on the rail opens the same colours, the
	# part in hand's first (_fill_colours).
	# Upright too (phone.png): the dock's Colour is the colour in hand, its
	# dot in it, and the sheet's half stop shows two rows of parts where the
	# foot, the count line and tall tiles left one (uxaudit6 item 2).
	var foot: Control = browser.find_child("Palette", true, false) as Control
	if foot != null:
		foot.visible = wide
	browser.set("compact", not wide)
	# And its chips folded into one button beside the search, the count line
	# with them: they took 100 of the 330 points, and four parts showed
	# (uxaudit5 item 5).
	browser.call("fold_filters", side)
	# A part picked is in hand: the sheet goes, and the model is all there.
	# So does a construction held whole (Techniques): held with the sheet up
	# over the model, there was nowhere in sight to put it down (bintech).
	if not browser.is_connected(&"part_chosen", _part_picked):
		browser.connect(&"part_chosen", _part_picked)
	if not browser.is_connected(&"construction_chosen", _held_whole):
		browser.connect(&"construction_chosen", _held_whole)
	# Its "All N colours": the Colour sheet, the part in hand's first.
	if not browser.is_connected(&"colours_wanted", _colours_for_part):
		browser.connect(&"colours_wanted", _colours_for_part)


func _colours_for_part(_from: Control = null) -> void:
	if not _colours.is_open():
		_chose("colour")


## The Colour sheet up: Paint the selection with its colour in hand already
## (Main._paint_picker), a colour taken there painting it.
func open_colours() -> void:
	_colours_for_part()


func _parts_rows_resized() -> void:
	if _parts != null and is_instance_valid(_parts) and _parts.state == "half":
		_parts._place()


## The Parts sheet's pages, its tabs (the studio's LeftPanel.PAGES).
const PAGES: Array[String] = ["Parts", "Model", "Steps"]
## Its half stop's whole rows of tiles, the colours under them (phone.png),
## at most: fewer, one at least, where two would not leave the model
## [constant HALF_MODEL_LEAST] of the screen above the sheet.
const HALF_ROWS := 2
## The least share of the screen's height the Parts sheet's half stop leaves
## the model above it, in sight and framed there ([method model_room]). Two
## rows of tiles, the colours and the head stood 585 of a 390 x 844 phone's
## 703 between the bars: the band left was 113 points of grey and the car
## behind the sheet (captions, 12-08). phone.png's sheet stops under the
## middle, the model in the 348 points above it; one row leaves it 234.
const HALF_MODEL_LEAST := 0.25
## The page the Parts sheet shows.
var _page: String = "Parts"
## The Steps page (StepsList, the studio's): a row for each of the model's
## steps, its picture and its parts.
var _steps_page: ScrollContainer
## Where the model tree lives while the Model page has it lent: [its parent,
## its place there, its place among a PanelStack's sections, its head shown].
var _tree_home: Array = []


## [param page] shown in the Parts sheet, its tab lit, the sheet as tall as
## it was: Parts the browser, Model the model tree (lent from the drawer it
## lives in, given back as the page or the sheet goes), Steps the model's
## steps, a row each, a tap showing the timeline at that step.
func _show_page(page: String) -> void:
	_page = page if PAGES.has(page) else "Parts"
	_parts.light_tab(_page)
	if _page == "Parts":
		_ensure_browser()
	var holder: Control = _parts.body.get_node_or_null(^"PartsBrowser") as Control
	if holder != null:
		holder.visible = _page == "Parts"
	if _page == "Model" and _parts.is_open():
		_lend_tree()
	else:
		_give_tree_back()
	if _page == "Steps":
		_fill_steps_page()
	if _steps_page != null:
		_steps_page.visible = _page == "Steps"
	_parts._place()


## The Parts sheet shown or put away: the model tree lent to its Model page
## only while it shows.
func _parts_seen() -> void:
	if _parts == null or not is_instance_valid(_parts):
		return
	if _parts.visible and _page != "Parts":
		_show_page(_page)
	elif not _parts.visible:
		_give_tree_back()


func _lend_tree() -> void:
	var tree: Outliner = shell.outliner if shell != null else null
	if tree == null or not _tree_home.is_empty():
		return
	var from: Node = tree.get_parent()
	var stack: PanelStack = from as PanelStack
	var at: int = stack.sections().find(tree) if stack != null else -1
	if at >= 0:
		stack.sections().remove_at(at)
	_tree_home = [from, tree.get_index(), at, tree.section_head.visible if tree.section_head != null else true]
	if from != null:
		from.remove_child(tree)
	# Sized for a finger in the window's units, as its drawer is
	# (TouchSizing.size_panel): drawn at those here, not by the point again.
	var page := Unscaled.new()
	page.name = "ModelPage"
	page.k = p(1.0)
	page.add_child(tree)
	_parts.body.add_child(page)
	if tree.section_head != null:
		tree.section_head.visible = false
	# On the sheet's own face, light or dark as the sheet is: its drawer's
	# backing is a fixed dark (PanelStack.section_style), which on a light
	# sheet held the tree's dark words on dark.
	tree.remove_theme_stylebox_override("panel")
	tree.set_open(true)
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if stack != null:
		stack.call("_rebuild_bars")
		stack.queue_sort()


func _give_tree_back() -> void:
	if _tree_home.is_empty():
		return
	var tree: Outliner = shell.outliner
	var from: Node = _tree_home[0]
	var page: Node = tree.get_parent()
	if page != null:
		page.remove_child(tree)
		if page.name == "ModelPage":
			page.queue_free()
	tree.scale = Vector2.ONE
	PanelStack.dress_section(tree)
	if is_instance_valid(from):
		from.add_child(tree)
		from.move_child(tree, mini(int(_tree_home[1]), from.get_child_count() - 1))
		var stack: PanelStack = from as PanelStack
		if stack != null and int(_tree_home[2]) >= 0:
			stack.sections().insert(mini(int(_tree_home[2]), stack.sections().size()), tree)
			stack.call("_rebuild_bars")
			stack.queue_sort()
	if tree.section_head != null:
		tree.section_head.visible = bool(_tree_home[3])
	_tree_home.clear()


## The Steps page, the studio's own list (StepsList) laid out for a finger: a
## row a step with its picture and its parts, made again only when the model
## has changed since.
func _fill_steps_page() -> void:
	if _steps_page == null:
		_steps_page = StepsListScript.new()
		_steps_page.name = "StepsPage"
		_steps_page.shell = shell
		_steps_page.finger = true
		_steps_page.thumbnails = app.get("_thumbnails")
		_steps_page.timeline = func() -> Node: return app.get("_steps")
		_steps_page.show_step = _to_step
		_parts.body.add_child(_steps_page)
	_steps_page.call("open")


## A step's row tapped: the sheet goes, and the timeline shows that step.
func _to_step(number: int, inside: int = 0) -> void:
	_parts.close()
	var timeline: Node = app.get("_steps")
	if timeline == null:
		return
	# Opened, or the timeline already on its way waited for (Main._open_steps).
	if not timeline.visible:
		await app.call("_open_steps")
	timeline.call("show_step", number, inside)


## The Parts sheet's half stop in the window's units: its head, the search,
## the chips and [constant HALF_ROWS] whole rows of tiles, then the colours
## at its foot (phone.png), at the width its tiles are laid out at. -1 where
## it is not a phone's sheet from the foot.
func _parts_half() -> float:
	if browser == null or _parts == null or wide or side:
		return -1.0
	var grid: Control = browser.get("_grid") as Control
	if grid == null:
		return -1.0
	var cell: Vector2 = grid.get("cell")
	# The face's own (its margins, the head) without what its body holds now,
	# which on the Model or Steps page is not the browser.
	var around: float = _parts.face.get_combined_minimum_size().y - _parts.body.get_combined_minimum_size().y
	var screen: float = get_viewport().get_visible_rect().size.y
	var between: float = screen - p(TOP) - foot_height()
	var tall: float = 0.0
	for n: int in range(HALF_ROWS, 0, -1):
		var rows: float = cell.y * n + PartsDock.GAP * (n - 1)
		tall = (around + browser.get_combined_minimum_size().y + rows + 1.0) * p(1.0)
		if between - tall >= screen * HALF_MODEL_LEAST:
			break
	return tall


## Whether the Parts sheet has been laid out once, under the screen's foot.
var _warmed: bool = false


## The browser laid out and its tiles bound once the catalogue is here, in
## the sheet put wholly under the screen's foot for two frames, so the first
## tap on Parts only draws it: laid out for the first time on that tap, the
## sheet's first frame was 131 ms of the main thread's (sheetspeed, 390 x 844),
## the search, the chips, a screenful of tiles and the palette all made at
## their sizes then. Nothing of it is on the screen meanwhile, and the sheet
## stays closed to everything that asks (Sheet.is_open, state, covers).
func _warm_later() -> void:
	if _warmed:
		return
	var library: PartLibrary = app.get("_library")
	if library == null:
		return
	if library.parts.is_empty():
		if not library.loaded.is_connected(_warm_soon):
			library.loaded.connect(_warm_soon, CONNECT_ONE_SHOT)
		return
	_warm_soon.call_deferred()


func _warm_soon(_count: int = 0) -> void:
	# A few frames on: the browser lists what the catalogue has first.
	for _n: int in 3:
		await get_tree().process_frame
	if _warmed or _parts == null or not is_instance_valid(_parts) or _parts.is_open() or not is_inside_tree():
		return
	_warmed = true
	_ensure_browser()
	var room: Vector2 = get_viewport().get_visible_rect().size
	var across: float = minf(room.x, p(560)) if not (wide or side) else p(SIDE)
	# Drawn once at the sheet's size in a window of no size (clip_contents):
	# laid out, its words shaped and its tiles drawn the first time, with
	# nothing of it on the screen, under the model or off it, for a finger or
	# the page's look. Laid out alone, the first open still took 104 to 119 ms
	# (sheetspeed): drawing it the first time was the cost.
	var mount: Control = browser.get_parent() as Control
	var unseen := Control.new()
	unseen.name = "PartsUnseen"
	unseen.clip_contents = true
	unseen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(unseen)
	unseen.size = Vector2.ZERO
	mount.remove_child(browser)
	unseen.add_child(browser)
	browser.scale = Vector2(_k, _k)
	browser.position = Vector2.ZERO
	browser.size = Vector2(across - p(20), room.y * 0.5 - p(Phone.TARGET + 20.0)) / maxf(_k, 0.01)
	# Back in its sheet two frames on, one drawn between them, or at once
	# where Parts is tapped first (_ensure_browser). A turn meanwhile frees the
	# window with the bars and mounts it in the new sheet (_rebuild, _build).
	for _n: int in 2:
		await get_tree().process_frame
	if not is_instance_valid(unseen):
		return
	if browser.get_parent() == unseen:
		unseen.remove_child(browser)
		if _parts != null and is_instance_valid(_parts):
			_mount_browser()
	unseen.queue_free()


## The parts browser filling this holder, in the sheet's face (drawn by the
## point there): a plain Control that sizes the browser itself, so the
## browser's least width is never the sheet's (its tiles fit what they are
## given), and that takes back the browser the warm-up drew scaled
## ([method PhoneShell._warm_soon]) at its own scale.
class BrowserHolder extends Control:
	var browser: Control

	func _init() -> void:
		clip_contents = true
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(fit)

	func _ready() -> void:
		if browser != null and not browser.minimum_size_changed.is_connected(update_minimum_size):
			browser.minimum_size_changed.connect(update_minimum_size)

	func _exit_tree() -> void:
		if browser != null and browser.minimum_size_changed.is_connected(update_minimum_size):
			browser.minimum_size_changed.disconnect(update_minimum_size)

	## Its height what the browser needs; its width the sheet's to give.
	func _get_minimum_size() -> Vector2:
		if browser == null or browser.get_parent() != self:
			return Vector2.ZERO
		return Vector2(0.0, browser.get_combined_minimum_size().y)

	func fit() -> void:
		if browser == null or browser.get_parent() != self:
			return
		browser.scale = Vector2.ONE
		browser.position = Vector2.ZERO
		browser.size = size


## What is laid out in the window's units, held in a sheet's face, which is
## drawn by the point: its one child drawn at 1 / [member k] of the face's
## scale and as big as the holder in the window's units, so it is the size it
## would be anywhere else (the model tree, lent to the Parts sheet's Model
## page from its drawer).
class Unscaled extends Control:
	## The window's units to a point (PhoneShell.p(1.0)).
	var k: float = 1.0

	func _init() -> void:
		clip_contents = true
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(_fit)

	func _fit() -> void:
		for child: Node in get_children():
			var held := child as Control
			if held != null:
				held.scale = Vector2.ONE / maxf(k, 0.01)
				held.position = Vector2.ZERO
				held.size = size * k


## A bar's backing, the desktop's own colour.
func _bar_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var face := StyleBoxFlat.new()
	face.bg_color = _tone("panel")
	face.border_color = _tone("line")
	face.border_width_bottom = 1
	face.border_width_top = 1
	face.content_margin_left = p(8)
	face.content_margin_right = p(8)
	face.content_margin_top = p(4)
	face.content_margin_bottom = p(4)
	panel.add_theme_stylebox_override("panel", face)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	return panel


## A bar's button: no face at rest, and pressed (the open sheet's button,
## or a finger on it) the chosen look every chip and row has, the accent's
## soft ground.
func _faces(button: Button, corner: float) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var face := StyleBoxFlat.new()
		face.bg_color = _tone("accent_soft") if state.contains("pressed") else Color(1, 1, 1, 0.0)
		face.set_corner_radius_all(int(corner))
		face.content_margin_left = p(2)
		face.content_margin_right = p(2)
		face.content_margin_top = p(2)
		face.content_margin_bottom = p(2)
		button.add_theme_stylebox_override(state, face)
	button.focus_mode = Control.FOCUS_NONE
	_ink(button, _tone("ink", 0.9))


## [param button]'s words and picture in [param ink], greyed where it can
## not be pressed.
func _ink(button: Button, ink: Color) -> void:
	# Every state's, hovered and pressed too: a finger's last tap leaves the
	# pointer on the open sheet's button, and its word was the engine's white
	# on the light theme's pressed ground.
	for item: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color",
			"font_focus_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color",
			"icon_hover_pressed_color", "icon_focus_color"]:
		button.add_theme_color_override(item, ink)
	# Its picture greyed as its word is: the theme's own grey drew a greyed
	# Rotate's arrow brighter than its word (lookrules3).
	for item: String in ["font_disabled_color", "icon_disabled_color"]:
		button.add_theme_color_override(item, _tone("ink", 0.35))


func _icon_button(icon: String, across: float) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(across, across)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_faces(button, p(10))
	button.icon = Icons.icon_for(icon, p(26), Icons.density(self))
	return button


## A tile's picture (BwLineIcons), drawn 24 points square for the screen's
## density, white: the tile inks it for its state. Made once a picture.
static var _tile_pictures: Dictionary = {}

static func tile_picture(picture: String) -> Texture2D:
	if not BwLineIcons.SHAPES.has(picture):
		return null
	if not _tile_pictures.has(picture):
		_tile_pictures[picture] = DPITexture.create_from_string(BwLineIcons.svg(picture, 24), 1.0, 1.0)
	return _tile_pictures[picture]


## A sheet's width beside the model, in the window's units: a tablet's
## [constant SIDE]; a phone on its side's three columns of parts
## ([constant SIDE_PHONE]), less where that would leave the model under
## [constant MODEL_LEAST] beside it and the rail, and never under
## [constant SIDE_LEAST]: the model gives way to the sheet asked for.
func side_across() -> float:
	if not side:
		return p(SIDE)
	var room: Vector2 = get_viewport().get_visible_rect().size
	var beside: float = room.x - rail_width()
	return minf(minf(p(SIDE_PHONE), beside), maxf(p(SIDE_LEAST), beside - p(MODEL_LEAST)))


## The app's own menu, dropped under the mark: the desktop's, so its rows,
## their state and what each runs are the desktop's (Shell.APP_MENU), and
## TouchSizing makes its rows a fingertip tall.
func _open_app_menu() -> void:
	var menu: PopupMenu = (app.get("_bar") as ModelBar).mark.get_popup()
	var scale: Vector2 = _mark.get_global_transform_with_canvas().get_scale()
	menu.reset_size()
	menu.position = Vector2i(_mark.get_screen_position() + Vector2(0.0, _mark.size.y * scale.y))
	menu.popup()


## One of the row's buttons: a picture over a word, laid out by itself
## (BwToolButton), on the size scale's 48 (lookrules2: the engine's own
## top-picture Button stood 56 tall and put Rotate's word 35 px under it).
func _tool(what: String, word: String, icon: String) -> Button:
	var button := BwToolButton.new()
	button.name = "phone_" + what
	button.word = word
	# Said by its word, shown or not (_share_row).
	button.accessibility_name = word
	button.set_meta("word", word)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# A fingertip wide, or its share of the row (_share_row).
	button.custom_minimum_size = Vector2(_row_share(), p(DOCK_TOOL))
	button.add_theme_font_size_override("font_size", ceili(p(12)))
	_faces(button, p(10))
	if not icon.is_empty():
		button.set_meta("icon_path", Toolbar.TOOLS + icon + ".svg")
		button.picture = Icons.icon_for(Toolbar.TOOLS + icon + ".svg", p(24), Icons.density(self))
	else:
		# Colour draws its own picture over the word: the colour in hand.
		var drawn := RowPicture.new()
		drawn.kind = what
		drawn.phone = self
		drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		PhoneShell._pin(drawn, 0.0, 0.0, 1.0, 1.0, Rect2())
		button.add_child(drawn)
		# Room above the word for the picture, in the window's units.
		button.picture = _row_picture(button, p(24))
		if what == "colour":
			_colour_button = button
	button.pressed.connect(_chose.bind(what))
	_tool_buttons[what] = button
	return button


## A fingertip each, or an equal share of the window's width where seven
## fingertips are wider than the phone: a big Settings, Interface size ran
## Delete and More off its right edge (app_a11y_flow).
func _row_share() -> float:
	# The row inside its bar's margins (_bar_panel), in whole units: a share
	# of the window's whole width put More 14 px past its edge.
	var inside: float = get_viewport().get_visible_rect().size.x - p(8) * 2.0
	return minf(p(Phone.TARGET), floorf(inside / TOOLS.size()))


## A tablet's row button, across: its share of the bar, no more than
## [constant WIDE_TOOL] and no less than a fingertip.
func _wide_share() -> float:
	var inside: float = get_viewport().get_visible_rect().size.x - p(8) * 2.0
	return clampf(floorf(inside / TOOLS.size()), p(Phone.TARGET), p(WIDE_TOOL))


## A share of the top bar owed ([method _share_soon]), and how many ran in
## this frame: a pass that does not settle costs a few a frame, never the
## frame (ModelBar._fit_soon's rule; gdscript-traps, a deferred refit that
## undoes itself never leaves the frame).
var _share_owed: bool = false
var _share_frame: int = -1
var _shares_in_frame: int = 0
const SHARES_A_FRAME := 4


## The top bar shared again once this frame's changes are in: a bar control
## grown or shrunk in place.
func _share_soon() -> void:
	if _share_owed:
		return
	_share_owed = true
	_share_owed_now.call_deferred()


func _share_owed_now() -> void:
	_share_owed = false
	var frame: int = Engine.get_process_frames()
	if frame != _share_frame:
		_share_frame = frame
		_shares_in_frame = 0
	_shares_in_frame += 1
	if _shares_in_frame > SHARES_A_FRAME:
		if is_inside_tree() and not get_tree().process_frame.is_connected(_share_soon):
			get_tree().process_frame.connect(_share_soon, CONNECT_ONE_SHOT)
		return
	_share_top()


## The top bar inside the window at every interface size: the name as
## wide as it is wanted where there is room, narrower where there is not,
## and Redo in More alone once the name would be under [constant
## NAME_LEAST]. At 150% a phone 390 points across is 260 of the app's, and
## the bar wanted 294: Redo stood half off the screen (app_a11y, uifix).
func _share_top() -> void:
	var redo: Button = _tool_buttons.get("redo")
	if _top == null or redo == null or _name == null or _name.get_parent() == null:
		return
	var row: HBoxContainer = _name.get_parent() as HBoxContainer
	var gap: float = row.get_theme_constant("separation")
	# Share with its word, unless that word is what the assistant's button
	# needs (below); Sign in with its word, unless that is the name's.
	_share_worded(true)
	_sign_in_worded(true)
	var inside: float = get_viewport().get_visible_rect().size.x - p(AppHeader.GUTTER_NARROW) * 2.0
	# Everything but the name, Redo and Fit shown, each with its gap before
	# it, and a unit each for the box rounding its children's places:
	# without, the bar came out 4 units wider than the window at 390
	# (appchrome_probe), Menu past the gutter.
	var rest: float = 0.0
	for child: Node in row.get_children():
		var control: Control = child as Control
		# The unsaved dot (Save) is counted shown or not, in Simple and in
		# Full: the bar is shared once for both, and Redo did not leave it at
		# the first edit; in Full the dot's coming took Redo, Fit or Simple |
		# Full off the bar and its going put them back, at every change and
		# save (uxaudit12 #3's flip, a phone's and a tablet's).
		var counted: bool = control == redo or control == _fit \
			or (control == _assistant and _assistant_wanted and not simple) or control == _switch \
			or control == _dirty
		# A phone's gap shows only where the name has given way: no room of
		# the name's (a tablet's always shows, and is counted).
		if control == _name or (control == _top_gap and not wide) or (not control.visible and not counted):
			continue
		# The switch whole, however it is shown now: the room is the same
		# reckoning in both its states, or folding it would undo itself.
		var wide_as: float = _switch_whole() if control == _switch else control.get_combined_minimum_size().x
		rest += wide_as + gap + 1.0
	var room: float = inside - rest
	if simple:
		_share_simple(room, redo, gap)
		return
	_switch_compact(false)
	_name.visible = true
	if _top_gap != null:
		_top_gap.visible = wide
	# Simple | Full on the bar only where it costs the name none of its width
	# and Redo its place: at 390 it took Redo into More and 152 units of the
	# name (simplereview2 A). Otherwise Simple is a tile of More (_fill_more).
	if _switch != null:
		var switch_wide: float = _switch.get_combined_minimum_size().x + gap + 1.0
		_switch.visible = room >= p(WIDE_NAME if wide else NAME)
		if not _switch.visible:
			room += switch_wide
	# Fit next, where it too leaves the name its width: on a phone held
	# upright it is More's tile (phone.png: the bar is the menu, the name,
	# Undo, Redo and Share).
	if _fit != null:
		_fit.visible = not _phone_bar() and room >= p(WIDE_NAME if wide else NAME)
		if not _fit.visible:
			room += _fit.get_combined_minimum_size().x + gap + 1.0
	# Then Sign in's word (a guest's, trystudio), its picture kept, before
	# Redo: at 390 the word took Redo off the bar and the name to "Guest H…".
	if room < p(NAME_LEAST) and _sign_in != null and _sign_in.visible:
		var said: float = _sign_in.get_combined_minimum_size().x
		_sign_in_worded(false)
		room += said - _sign_in.get_combined_minimum_size().x
	redo.visible = room >= p(NAME_LEAST)
	if not redo.visible:
		room += redo.get_combined_minimum_size().x + gap
	# Then Share's word, the assistant's button kept: turned on, it is the
	# assistant's one way in from the bar, and Share's picture is Share as
	# a phone's own share button is. With Share's word on the bar (phone.png)
	# a 390 phone with the assistant on had no button for it (fit_check,
	# rel-m389). And with it off where the name would be under its least: at
	# 150% a 390 phone is 260 points, and with "Partager" or "Compartir" the
	# bar ran 6 and 17 points off the screen and the name was "…" alone
	# (wide150, reds5).
	if room < p(NAME_LEAST) and _share != null and _share.get_parent() == row:
		var worded: float = _share.get_combined_minimum_size().x
		_share_worded(false)
		room += worded - _share.get_combined_minimum_size().x
	# Then the assistant's button, turned on, where Redo going was not room
	# enough: at 150% with it the bar was 115 px wider than a 390 phone
	# (app_a11y). More, View, Assistant still opens it.
	if _assistant != null:
		_assistant.visible = _assistant_wanted and room >= p(NAME_LEAST)
		if _assistant_wanted and not _assistant.visible:
			room += _assistant.get_combined_minimum_size().x + gap
	_name.custom_minimum_size.x = minf(p(WIDE_NAME if wide else NAME), maxf(room, 0.0))


## The top bar in Simple, which has no More to fold into: the switch is its
## way back and Undo its first act, and stay; Fit, then the switch's own
## "Simple" (the layer shown says that: "Full" alone is the way back), then
## Redo give way, so the model's name and Share's word keep their place; the
## name, then Share's word, only past that. A tablet and a phone on its side
## keep them all; a phone held upright the menu, the name, Undo, Full and
## Share with its word. Simple | Full whole took the name and Share's word at
## 390 (uxaudit4). [param room] is the bar's room left with every one of
## them shown but the name.
func _share_simple(room: float, redo: Button, gap: float) -> void:
	if _switch != null:
		_switch.visible = true
	var wants: float = p(WIDE_NAME if wide else NAME)
	if _fit != null:
		_fit.visible = room >= wants
		if not _fit.visible:
			room += _fit.get_combined_minimum_size().x + gap + 1.0
	var compact: bool = room < wants and _switch != null
	if compact:
		room += _switch_whole() - _switch_compact_width()
	_switch_compact(compact)
	# The room was reckoned with Redo shown (_share_top counts it).
	redo.visible = room >= p(NAME_LEAST)
	if not redo.visible:
		room += redo.get_combined_minimum_size().x + gap
	_name.visible = room >= p(NAME_LEAST)
	if not _name.visible and room < 0.0 and _share != null and _share.get_parent() != null:
		var worded: float = _share.get_combined_minimum_size().x
		_share_worded(false)
		room += worded - _share.get_combined_minimum_size().x
	if _top_gap != null:
		_top_gap.visible = wide or not _name.visible
	_name.custom_minimum_size.x = minf(wants, maxf(room, 0.0)) if _name.visible else 0.0


## Simple | Full whole, or [param compact] its way back alone ("Full") while
## Simple is shown: the layer under it says which one this is.
func _switch_compact(compact: bool) -> void:
	var own: Control = _switch_own()
	var shown: bool = not (compact and simple)
	if own != null and own.visible != shown:
		own.visible = shown


func _switch_own() -> Control:
	if _switch == null or _switch.get_child_count() == 0:
		return null
	return _switch.get_child(0).get_node_or_null("controls_simple") as Control


## The switch's width with both its halves, shown so or not.
func _switch_whole() -> float:
	var own: Control = _switch_own()
	var now: float = _switch.get_combined_minimum_size().x
	if own == null or own.visible:
		return now
	return now + own.get_combined_minimum_size().x + float((_switch.get_child(0) as Control)
		.get_theme_constant("separation"))


## Its width with "Full" alone.
func _switch_compact_width() -> float:
	var own: Control = _switch_own()
	if own == null:
		return _switch_whole()
	return _switch_whole() - own.get_combined_minimum_size().x - float((_switch.get_child(0) as Control)
		.get_theme_constant("separation"))


## Share on the top bar with its word, or its picture alone, a fingertip
## square, named in its tooltip and to a screen reader.
## Sign in shown or not (Main: a guest on a deployment with accounts), the
## bar shared again for it.
func show_sign_in(on: bool) -> void:
	_sign_in_wanted = on
	if _sign_in == null or _sign_in.visible == on:
		return
	_sign_in.visible = on
	_share_top()


## Sign in with its word, or its picture alone (the account's), said by its
## word all the same.
func _sign_in_worded(worded: bool) -> void:
	if _sign_in == null:
		return
	_sign_in.text = "Sign in" if worded else ""
	_sign_in.icon = null if worded else StudioLook.icon("user", p(20), self)
	_sign_in.tooltip_text = "" if worded else "Sign in"
	_sign_in.custom_minimum_size.x = 0.0 if worded else p(Phone.TARGET)


func _share_worded(worded: bool) -> void:
	if _share == null:
		return
	# In English, drawn in the language (Language): given as "Teilen", the
	# word stayed German after the language was changed (studio_words).
	_share.text = "Share" if worded else ""
	_share.tooltip_text = "" if worded else "Share"
	_share.accessibility_name = tr("Share")
	_share.custom_minimum_size.x = 0.0 if worded else p(Phone.TARGET)


## Each its share, and its word under its picture where the word fits the
## share; where one does not, the row is pictures alone, each still said by
## its word (accessibility_name) and named in its tooltip. "Colo" and
## "Selec", cut short at 150%, read as typos.
##
## The word is measured against the width each button is laid out at, not
## its least: on a phone each fills its seventh of the row (SIZE_EXPAND_FILL),
## 53 points at 390 and 59 at 430. Measured against
## the fingertip's 44 the row was pictures alone on every phone, and the line
## over it said "Parts to pick one" of a button with no word Parts (ux12, a
## first visit at 390).
func _share_row() -> void:
	# The rail's buttons on a phone on its side are its own width each, as
	# wide as its widest word wherever it shows words (_lay_rail).
	var share: float = _rail_cell.x if side else (_wide_share() if wide else _row_share())
	var inside: float = get_viewport().get_visible_rect().size.x - p(8) * 2.0
	var each: float = share if wide or side else maxf(share, floorf(inside / TOOLS.size()))
	var fits: bool = true
	var wants: Dictionary = {}
	var whole: float = 0.0
	for tool: Array in TOOLS:
		var button: Button = _tool_buttons.get(str(tool[0]))
		if button == null:
			continue
		button.custom_minimum_size.x = share
		# Measured as it is said: in German "Auswählen" is 75 where "Select"
		# is 41, and it was cut in a 54 share (wide150b).
		var font: Font = button.get_theme_font("font")
		var needs: float = ceilf(font.get_string_size(button.atr(str(tool[1])), HORIZONTAL_ALIGNMENT_LEFT, -1,
			button.get_theme_font_size("font_size")).x + p(2) * 2.0)
		fits = fits and needs <= each
		wants[button] = maxf(share, needs)
		whole += maxf(share, needs)
	# A tablet's row, centred with room either side, keeps its words: each
	# button as wide as its word while the row fits the window. In German
	# its 40-unit shares dropped them on a screen 1,152 wide.
	if wide and not fits and whole <= inside:
		fits = true
		for button: Button in wants:
			button.custom_minimum_size.x = float(wants[button])
	# The rail decided when it was laid out.
	if side:
		fits = _rail_words
	# Each picture inside its share, within its face's margins, and with its
	# word inside the bar's height (ROW): the row's words go first, then its
	# pictures shrink, and the bar never grows. At 150% on a 320 phone the
	# pictures held the row past the window; at 100% on a 390 phone a picture
	# and its word asked 1.5 units more and the bar's foot was under the
	# screen's (wide150b).
	var tall: float = p(ROW) - _row.get_theme_stylebox("panel").get_minimum_size().y
	# On the rail, its cell's height (_lay_rail), which holds the whole
	# picture over the whole word.
	if side:
		tall = _rail_cell.y
	for tool: Array in TOOLS:
		var button: BwToolButton = _tool_buttons.get(str(tool[0]))
		if button == null:
			continue
		button.word = str(tool[1]) if fits else ""
		button.tooltip_text = "" if fits else str(tool[1])
		var picture: Texture2D = _row_picture(button, p(24))
		button.picture = picture
		# Shrunk only by what it is over: floored whatever it was, every
		# picture lost up to a unit wherever 24 points is not whole (23.6
		# at 844 x 390), though it fitted.
		var over: float = button.needs().y - minf(tall, button.custom_minimum_size.y)
		var high: float = floorf(p(24) - over) if over > 0.0 else p(24)
		var inside_face: float = button.custom_minimum_size.x - button.get_theme_stylebox("normal").get_minimum_size().x
		if picture.get_width() > inside_face:
			high = minf(high, floorf(p(24) * inside_face / picture.get_width()))
		if high < p(24):
			button.picture = _row_picture(button, high)
		# Colour's swatch drawn where, and as big as, the picture it stands
		# for is now (RowPicture).
		for child: Node in button.get_children():
			if child is RowPicture:
				(child as RowPicture).queue_redraw()


## A row button's picture [param high] units tall: its own icon, or for
## Colour, which draws its own over the word (RowPicture), a blank square
## that keeps the room for it: the square every picture of the row is laid
## in (BwToolButton), so its word sits on the row's one line.
func _row_picture(button: Button, high: float) -> Texture2D:
	var path: String = str(button.get_meta("icon_path", ""))
	if not path.is_empty():
		return Icons.icon_for(path, high, Icons.density(self))
	# Colour's swatch is drawn (RowPicture): an empty square holds its place,
	# so a word beside it starts after it.
	var side: int = maxi(1, roundi(high))
	return ImageTexture.create_from_image(Image.create(side, side, false, Image.FORMAT_RGBA8))


## What a button of the row does: the desktop's own command or verb.
func _chose(what: String) -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	match what:
		"parts":
			_ensure_browser()
			_toggle(_parts, "half")
		"colour":
			# All of them at once, without scrolling: a colour is a quick
			# choice, and the sheet goes with it.
			_fill_colours()
			_toggle(_colours, "full")
		"more":
			# Opened at its grid of features, at its top, wherever a finger
			# last left it (a feature's sheet, scrolled).
			if not _more.is_open():
				_more_feature = ""
				_more.to_top()
			_fill_more()
			_toggle(_more, "full")
		"turn":
			verbs.press("rotate")
			app.call("_refresh_preview")
		"move":
			shell.run("mode_move" if verbs.mode != "move" else "mode_select")
		"tip":
			if not builder.selection.is_empty() and not builder.is_carrying():
				verbs.tip_selection(1)
			else:
				verbs.press("tip")
				app.call("_refresh_preview")
		"delete":
			# With something in hand, what a right click does: it is put
			# back, as the line over the model says (hint). The dock has no
			# Select (phone.png), whose press this was.
			if verbs.shows_ghost() or builder.is_carrying() or builder.is_holding_figure():
				app.call("_right_click")
			elif not builder.selection.is_empty():
				shell.run("delete")
			else:
				shell.run("mode_delete" if verbs.mode != "delete" else "mode_select")


## The parts sheet out, if it is not: Replace… lists there the parts like
## the selection, a tap on one swapping it (Shell._replace).
func open_parts() -> void:
	_ensure_browser()
	if not _parts.is_open():
		_toggle(_parts, "half")


func _toggle(sheet: Sheet, how: String) -> void:
	if sheet.is_open():
		sheet.close()
		return
	# The drawer down the left, where a tablet's parts go: folded for them.
	var dock: SideDock = app.get("_bin_dock")
	if wide and sheet == _parts and dock != null and dock.is_open():
		_parts_for_dock = false
		dock.set_open(false)
	_make_room(sheet)
	sheet.open(how)


## Whether the model tree's drawer or the tools' column put the parts panel
## away, for it to come back as the last of them goes.
var _parts_for_dock: bool = false


## The desktop's drawer down the left, with the model tree and the
## properties in it (Shell._toggle_section), and the tools' column (Main
## ._tool_column_shown): on a tablet the parts panel opened over them, all
## on one side of the model. Colour the hidden parts, opened from More with
## the parts out, had its Close under the panel's Done, which a finger
## meaning Close pressed (dialogs_1024, uifix). So either takes the panel's
## place while it is open, and gives it back as the last of them goes, as
## the desktop's column folds the parts for the tools' panels.
func dock_toggled(_open: bool = false) -> void:
	if not wide or _parts == null:
		return
	var dock: SideDock = app.get("_bin_dock")
	var tools: Control = app.get("_tool_column")
	var docked: bool = dock != null and dock.is_open()
	if not docked and not (tools != null and tools.visible):
		if _parts_for_dock:
			_parts_for_dock = false
			_make_room(_parts)
			_parts.open("side")
		return
	if _parts.is_open():
		_parts_for_dock = true
		_parts.close(false)
	if not docked:
		return
	# And a panel on the right, where the drawer and it would leave the
	# model too little between them, as two panels do (_make_room).
	for sheet: Sheet in _sheets:
		if sheet.is_open() and sheet.edge == "right" and dock != null \
				and get_viewport().get_visible_rect().size.x - sheet.size.x - dock.open_width() < p(MODEL_LEAST):
			sheet.close(false)


## The on-screen keyboard came, went or changed (TouchSizing.keyboard_moved):
## each open sheet laid out again, the one holding the field typed in above
## it (Sheet._room).
func keyboard_moved() -> void:
	for sheet: Sheet in _sheets:
		if sheet.is_open():
			sheet._place()


## The other sheets put away for one about to open: every one on a phone;
## on a tablet the one on its side, and the far side's too where the model
## would be left too little between them, kept to come back as this goes.
func _make_room(sheet: Sheet) -> void:
	for other: Sheet in _sheets:
		if other == sheet or not other.is_open():
			continue
		if not wide or other.edge == sheet.edge:
			if wide and sheet.set_aside == null:
				sheet.set_aside = other.set_aside
			other.close(false)
		elif get_viewport().get_visible_rect().size.x - other.size.x - p(SIDE) < p(MODEL_LEAST):
			other.close(false)
			sheet.set_aside = other


## A sheet from the foot of the screen, over the row.
func _sheet(title: String, scrolls: bool) -> Sheet:
	var sheet := Sheet.new()
	sheet.phone = self
	sheet.title = title
	sheet.scrolls = scrolls
	sheet.edge = _edge_for(title)
	add_child(sheet)
	_sheets.append(sheet)
	return sheet


## The edge the sheet [param title] comes from. On a phone on its side too:
## beside the model, not over all of it, and every one from the left, where
## Parts is (uxaudit5 item 5: Parts came from the left and More from the
## right). A tablet has room for one each side: the parts left, the rest by
## the right.
func _edge_for(title: String) -> String:
	if side:
		return "left"
	if wide:
		return "left" if title == "Parts" else "right"
	return "foot"


func _process(_delta: float) -> void:
	# Turned round, the browser can give its new width (Room) a moment
	# after the canvas has its new size, and a layout made between them is
	# in the wrong points: a tablet's came out three quarters size. Looked
	# at again twice a second, which does nothing while nothing changed.
	if not holds_scale and Time.get_ticks_msec() >= _look_again_at:
		_look_again_at = Time.get_ticks_msec() + 500
		app.call("_match_screen_density")
		_rebuild()
	_lay_over()
	_lay_strip()
	_show_tools()
	# The name's unsaved dot, as the desktop tab's (DocTabs.show_unsaved).
	if _dirty != null:
		var bar: ModelBar = app.get("_bar")
		var unsaved: bool = bar != null and bar.tabs != null and bar.tabs.controls_by_name().has("save")
		if _dirty.visible != unsaved:
			_dirty.visible = unsaved
			# Shared in the same call, never a frame on: laid out first with the
			# dot and the name's old width, the bar grew past the window and
			# kept that width once the name gave way, Share ending 3 points past
			# a 390 phone's edge on a fresh visit (reds21).
			_share_top()
	# A tooltip a finger raised: the desktop's words for a mouse, over what
	# the finger is on (walk180's "Right-click to keep it in Favourites").
	for sub: Window in get_window().get_embedded_subwindows():
		if Tooltips.is_tooltip(sub) and sub.visible:
			sub.hide()
			sub.queue_free()
	# At rest, asleep (Wake): the screen looked at again since the last
	# thing happened (a resize, the browser's own resize after it, wakes
	# it), and nothing said still on the line, whose end changes it.
	# In Simple, its words on the line (SimpleLayer.saying) are this line's.
	var layer: Node = app.get("_simple") if simple else null
	var simple_saying: bool = layer != null and layer.has_method("saying") and bool(layer.call("saying"))
	if (holds_scale or not Wake.owed(_look_again_at - 500)) and Time.get_ticks_msec() >= _said_until \
			and not simple_saying:
		Wake.rest(self)


## What is lit and what can be pressed, from the verbs' state.
func _show_tools() -> void:
	if shell == null:
		return
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	if builder == null or verbs == null or _tool_buttons.is_empty():
		return
	if _assistant != null and _assistant_wanted != shell.assistant_shown:
		_assistant_wanted = shell.assistant_shown
		_share_top()
	var holding: bool = verbs.shows_ghost() or builder.is_carrying()
	var selected: bool = not builder.selection.is_empty()
	# Adding ends with a tap on nothing (EditVerbs.click), and with anything
	# taken in hand.
	if verbs.adding and holding:
		verbs.adding = false
	var chat: SideDock = app.get("_chat_dock")
	_lit("assistant", chat != null and chat.is_open())
	# One control of the dock pressed: the open sheet's. The tool in use is
	# said quietly, its picture and word in the accent's ink, and not while a
	# sheet is open over the model (phonelook: Parts and Select each wore the
	# same lit face at once).
	var open: bool = _any_open()
	_lit("parts", _parts.is_open())
	_lit("colour", _colours.is_open())
	_lit("more", _more.is_open())
	_in_use("delete", not open and verbs.mode == "delete")
	_in_use("move", not open and verbs.mode == "move")
	(_tool_buttons["turn"] as Button).disabled = not (holding or selected)
	(_tool_buttons["undo"] as Button).disabled = not shell.can("undo")
	(_tool_buttons["redo"] as Button).disabled = not shell.can("redo")
	# Share greyed while there is nothing to share, in Simple and Full alike,
	# as the desk's bar's is (ModelBar.show_unsaved), and pressed so, it says
	# why ([method _share_waits]): lit on an empty model, a press did nothing
	# (uxaudit7 #2).
	var share_off: bool = not shell.can("share")
	if _share != null and _share.disabled != share_off:
		_share.disabled = share_off


func _lit(what: String, on: bool) -> void:
	var button: Button = _tool_buttons.get(what)
	if button == null:
		return
	if not button.toggle_mode:
		button.toggle_mode = true
	if button.button_pressed != on:
		button.set_pressed_no_signal(on)


## The tool [param what] in use, or not: its picture and word in the
## accent's ink, never a pressed face. Inked only when it changes: an
## override set every frame is the window drawn every frame (IdleDraw).
func _in_use(what: String, on: bool) -> void:
	var button: Button = _tool_buttons.get(what)
	if button == null or bool(button.get_meta(&"in_use", false)) == on:
		return
	button.set_meta(&"in_use", on)
	_ink(button, _tone("accent_edge") if on else _tone("ink", 0.9))


## What was just said (ModelBar.said), in a finger's words: the status line
## says it for [constant SAID_MS] ([method _lay_strip]), as the desktop's
## status bar does (StudioFrame). [member _said] keeps the words for as long
## as they show, for a check to read.
func say(words: String) -> void:
	if words.strip_edges().is_empty():
		return
	var said: String = Phone.touch_words(words)
	# How many are selected and nothing more: the line says it.
	if said.ends_with(" selected") and said.trim_suffix(" selected").is_valid_int():
		_said_until = 0
		return
	_said = said
	_said_until = Time.get_ticks_msec() + SAID_MS
	if not is_inside_tree():
		return
	_lay_strip()


## How long what was just said stands on the status line.
const SAID_MS := 4000


## The bell's one offer, where a phone has no bell (loop1, 12-11): a build
## kept, a guest's Sign in to keep it everywhere or an account's Share it,
## said on the status line for [constant OFFER_MS] and done by a tap on that
## line ([member phone_offer] in [method controls_by_name]). One line in the
## status line's place, never a sheet over the model; Main posts it once,
## as it posts the bell's line once (Main._phone_offer).
func offer(words: String, act: Callable) -> void:
	_offer_words = Phone.touch_words(words)
	_offer_act = act
	_offer_until = Time.get_ticks_msec() + OFFER_MS
	if is_inside_tree():
		_lay_strip()


## Whether the offer stands on the status line now.
func offering() -> bool:
	return _offer_act.is_valid() and Time.get_ticks_msec() < _offer_until


## How long the offer stands on the status line, in ms.
const OFFER_MS := 12000


## A guest's one ask (KeepAsk), the desk's pill after the tabs (ModelBar
## .show_ask) on a phone: a row of the top bar under the name, the pill's
## words [param said] (longest first, the longest the row has room for), a
## tap on it doing [param act], Not now at the row's end doing [param no].
## What the status line says never covers it, and nothing is over the model:
## its room starts under the row (top_height). [param tip] more of what an
## account gives, for a screen reader.
func ask(said: Array[String], tip: String, act: Callable, no: Callable) -> void:
	_asked = [said, tip, act, no]
	_ask_pill.show_ask(said, tip, func() -> void:
		_asked = []
		_ask_up(false)
		act.call(), func() -> void:
		_asked = []
		_ask_up(false)
		no.call())
	_ask_up(true)


## The ask taken away unanswered (another model open, an account signed in).
func drop_ask() -> void:
	_asked = []
	if _ask_pill != null and _ask_pill.asking():
		_ask_pill.drop()
		_ask_up(false)


## The ask standing, as [method ask] was told it: asked again on the bars
## made again for a turn or a theme ([method _rebuild]).
var _asked: Array = []


## Whether the ask stands on the top bar now.
func asking() -> bool:
	return _ask_pill != null and _ask_pill.asking() and _ask_bar.is_visible_in_tree()


## The ask's row shown or put away, the model's room and the bars laid
## again under it (Main._phone_bars_room, SimpleLayer).
func _ask_up(yes: bool) -> void:
	if _ask_bar == null or _ask_bar.visible == yes:
		return
	_ask_bar.visible = yes
	_lay_ask()
	_lay_rail()
	laid_out.emit()
	header_moved.emit()


## The ask's row under the top bar, as wide as the bar over the model (not
## over a phone on its side's rail), its words the longest it has room for.
func _lay_ask() -> void:
	if _ask_bar == null or not _ask_bar.visible:
		return
	var room: Vector2 = get_viewport().get_visible_rect().size
	var across: float = room.x - (rail_width() if side else 0.0)
	var rect := Rect2(0.0, p(TOP), across, ask_height())
	if _ask_bar.position != rect.position:
		_ask_bar.position = rect.position
	if _ask_bar.size != rect.size:
		_ask_bar.size = rect.size
	var inner: float = across - _ask_bar.get_theme_stylebox("panel").get_minimum_size().x
	var gift: int = _ask_pill.gift_form()
	_ask_pill.counted = gift if _ask_pill.wide_at(gift) <= inner else _ask_pill.least_form()
	_ask_pill.fit(inner - _ask_pill.least_wide())


## The ask's row's height while it stands, 0 while not: a finger's target
## with 4 above and below.
func ask_height() -> float:
	return p(Phone.TARGET + 8.0) if _ask_bar != null and _ask_bar.visible else 0.0


var _ask_bar: PanelContainer = null
var _ask_pill: KeepPillScript = null

var _offer_words: String = ""
var _offer_act: Callable = Callable()
var _offer_until: int = 0


## A tap on the status line while the offer stands: done, and gone.
func _on_strip_input(event: InputEvent) -> void:
	var tapped: bool = (event is InputEventMouseButton and not (event as InputEventMouseButton).pressed
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed)
	if not tapped or not offering():
		return
	var act: Callable = _offer_act
	_offer_act = Callable()
	_offer_until = 0
	_strip.accept_event()
	_lay_strip()
	act.call()


## The status line's place: over the dock along the foot, along the foot
## beside the rail on a phone on its side, and in Simple over its tray
## (SimpleLayer.strip_rect). A zone of its own: the model's room ends over it
## (foot_height), and sheets stand on it.
func strip_rect() -> Rect2:
	var room: Vector2 = get_viewport().get_visible_rect().size
	var layer: Node = app.get("_simple") if simple and app != null else null
	if layer != null and layer.has_method("strip_rect"):
		return layer.call("strip_rect", p(STRIP))
	if side:
		# Under the model alone: a sheet beside it runs to the screen's foot.
		var left: float = 0.0
		for sheet: Sheet in _sheets:
			if sheet.is_open() and sheet.edge == "left" and sheet.is_inside_tree():
				left = maxf(left, sheet.position.x + sheet.size.x)
		return Rect2(left, room.y - p(STRIP), maxf(0.0, room.x - rail_width() - left), p(STRIP))
	return Rect2(0.0, room.y - p(ROW) - p(STRIP), room.x, p(STRIP))


## The status line's height, in the window's units.
func strip_height() -> float:
	return p(STRIP)


## What the status line says: the bell's offer while it stands ([method
## offer]); in Simple, Simple's own (SimpleLayer.status_words); else what was just said, for a while; else what a finger
## does now; else the model's facts.
func status_words() -> String:
	# The bell's offer first, in Simple too: the line a tap acts on is the
	# line shown (offer).
	if offering():
		return _offer_words
	var layer: Node = app.get("_simple") if simple and app != null else null
	if layer != null and layer.has_method("status_words"):
		return str(layer.call("status_words"))
	if Time.get_ticks_msec() < _said_until and not _said.is_empty():
		return _said
	# Build your first model's card says what a finger does now (FirstBuild):
	# the line keeps to the facts, one instruction at a time.
	var guided: bool = shell != null and shell.first_build != null and shell.first_build.guiding()
	var words: String = "" if guided else hint()
	if words.is_empty() and app != null:
		var facts: String = str(app.get("_counts_base"))
		# An empty model's facts are what to do first: not under the card.
		if not (guided and facts.begins_with("Nothing built yet")):
			words = Phone.touch_words(facts)
	return words


## The status line laid in its place, saying [method status_words] in one
## line: where that is longer than the line, its last " · " parts go first
## (the fact before the tip), then its end at a word with "…". Each value set
## only when it is another: laid out every frame, a value set again is the
## whole window drawn again (IdleDraw).
func _lay_strip() -> void:
	if _strip == null:
		return
	var rect: Rect2 = strip_rect()
	if _strip.position != rect.position:
		_strip.position = rect.position
	if _strip.size != rect.size:
		_strip.size = rect.size
	# Said in the language here, by the translation itself: the label's own
	# atr() gives its words back untouched while it draws nothing in the
	# language (AUTO_TRANSLATE_MODE_DISABLED, above), so every line of a
	# phone's status was English, "Undid: placed Plate 1×2" under German
	# (reds5, since 4f1f2b692).
	var said: String = TranslationServer.translate(status_words())
	var inner: float = rect.size.x - _strip.get_theme_stylebox("panel").get_minimum_size().x
	# The ask's row under the top bar, laid with the bars (ask).
	_lay_ask()
	if said != str(_strip_fit[0]) or not is_equal_approx(float(_strip_fit[1]), inner):
		var font: Font = _strip_words.get_theme_font("font")
		var size: int = _strip_words.get_theme_font_size("font_size")
		var shown: String = said
		while shown.contains(" · ") and font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > inner:
			shown = shown.substr(0, shown.rfind(" · "))
		_strip_fit = [said, inner, shown]
	if _strip_words.text != str(_strip_fit[2]):
		_strip_words.text = str(_strip_fit[2])
	var shown_now: bool = rect.size.x > 0.0
	if _strip.visible != shown_now:
		_strip.visible = shown_now


## The toasts' foot on a phone: the model's room's, over the bars and, in
## Simple, its tray.
func _toast_foot() -> float:
	var room: Vector2 = get_viewport().get_visible_rect().size
	var foot: float = model_room(Rect2(Vector2.ZERO, room)).end.y
	var layer: Node = app.get("_simple") if app != null else null
	if simple and layer is CanvasItem and (layer as CanvasItem).is_visible_in_tree() and layer.has_method("toast_foot"):
		foot = minf(foot, float(layer.call("toast_foot")))
	return foot


## The first-use hint the line last showed, and whether it may show now
## ([method _line]).
var _tip_key: String = ""
var _tip_on: bool = false


## The line: [param fact], what is so ("3 selected"), and after it
## [param tip], what a finger does with it, while the tip is new: shown the
## first two times it comes on this device (ShellPrefs.first_use), then
## the fact alone. The line taught every gesture at every selection for
## good ("Selected · drag to move · Select adds more · hold for actions").
func _line(fact: String, tip: String = "") -> String:
	if tip != _tip_key:
		_tip_key = tip
		_tip_on = not tip.is_empty() and ShellPrefs.first_use("phone: " + tip)
	if tip.is_empty() or not _tip_on:
		return fact
	return tip if fact.is_empty() else fact + " · " + tip


## Whether the Wall or Roof tool's sheet says what a finger does, in sight.
func _house_tells() -> bool:
	var house: Variant = app.get("_house") if app != null else null
	return house is HouseTool and (house as HouseTool).telling()


## What is so now, and while they are new, what a finger does with it.
func hint() -> String:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	if builder == null or verbs == null:
		return ""
	if builder.selection.is_empty():
		_selected_was = false
	else:
		# A part tapped and selected: the first hint has done its work.
		ShellPrefs.used(IDLE_TIP_KEY)
	# The ruler out: what it measures, in a finger's words (Measure.words).
	if verbs.measure != null and verbs.measure.active and verbs.measure.has_method("words"):
		return str(verbs.measure.call("words"))
	var library: PartLibrary = app.get("_library")
	# Something carried whole (a construction, a paste, parts lifted) before
	# the part in hand, which is only the last one taken: holding "window in
	# a wall", the line said "Tap to put Brick 2 x 4 down" (bintech).
	# What ends each, said where the dock has no Select (phone.png): Delete
	# puts back what is in hand, the tool pressed again ends it, a tap on
	# nothing ends adding.
	if builder.is_carrying():
		# Undo, as everywhere: "Delete puts it back" read as the opposite of
		# what Delete does (uxaudit14 #8). The dock's Delete still does.
		return _line("Tap where it goes", "Undo puts it back")
	if verbs.shows_ghost():
		var info: PartLibrary.PartInfo = library.parts.get(builder.held_part)
		var name: String = PartWords.shown(info.name, info.id) if info != null else builder.held_part
		return _line("Tap to put %s down" % name, "Delete puts it back · drag turns the view")
	match verbs.mode:
		"delete":
			return _line("Tap a part to take it off", "Delete again when done")
		"paint":
			return _line("Tap a part to paint it")
		# Said once: by the tool's sheet while it is up and says it
		# (HouseTool.telling), else here.
		"wall":
			if _house_tells():
				return ""
			return _line("Drag on the plate for a wall", "round a corner for an L · tap a wall for a window")
		"roof":
			if _house_tells():
				return ""
			return _line("Tap a room's wall to lay its roof")
	if verbs.adding and verbs.mode == "select":
		var many: int = builder.selection.size()
		return _line("%d selected" % many, "tap parts to add or take out · tap nothing when done") \
			if many > 0 else _line("Tap parts to select them", "tap nothing when done")
	if not builder.selection.is_empty():
		var count: int = builder.selection.size()
		var whole: String = _whole_assembly()
		var of_all: int = _whole_of
		if not whole.is_empty() and of_all > count:
			return _line("%s selected, %d of its %d parts on at this step" % [shell.assemblies.said(whole), count, of_all],
				"hold, then Edit inside, to change one")
		if not whole.is_empty():
			return _line("%s selected, %d parts" % [shell.assemblies.said(whole), count], "hold, then Edit inside, to change one")
		# How a finger moves it: a note that fades, the first two times on
		# this device (ngint's _tell_selected), never a standing line.
		# Its fact first, the status line's one line keeping it where the tips
		# do not fit (_lay_strip); Select says itself on the row.
		_tell_selected("%d selected · drag to move · hold for actions" % count
			if count > 1 else "Selected · drag to move · hold for actions")
		return ""
	return _line("", IDLE_TIP)


## The line's first hint at rest, and its key among the first-use hints
## (ShellPrefs.first_use): gone for good once a part is picked or selected
## (ShellPrefs.used), on every touch size. A phone on its side kept it a row
## of its own under the parts sheet (uxaudit5 item 5).
const IDLE_TIP := "Parts to pick one · tap a part to select · drag turns the view · pinch zooms"
const IDLE_TIP_KEY := "phone: " + IDLE_TIP


## How many times a finger is told how to move what is selected: then never
## again, its help the ? overlay's (Shell's keys sheet).
const SELECTED_TOLD := 2
## Whether the selection now was told of already.
var _selected_was: bool = false


## How a finger moves what is selected, said as a note that fades (BwToast)
## the first [constant SELECTED_TOLD] times something is selected, kept on
## the device (ShellPrefs "phone_selected_told"). A standing line said it over
## the model at every selection, for as long as it lasted (the lead, 12-06).
func _tell_selected(words: String) -> void:
	if _selected_was:
		return
	_selected_was = true
	var told: int = int(ShellPrefs.value("phone_selected_told"))
	if told >= SELECTED_TOLD:
		return
	ShellPrefs.put("phone_selected_told", told + 1)
	# On the status line, as what was just said is: the line asking hint()
	# reads it next (status_words).
	_said = words
	_said_until = Time.get_ticks_msec() + SAID_MS


## [method _whole_assembly]'s: how many parts the sub-assembly has in all
## where the step showing has only some of them on (0 otherwise), and what
## it asked and was told at a step.
var _whole_of: int = 0
var _whole_asked: Array = []
var _whole_said: String = ""


## The sub-assembly the selection is all of, not yet gone into: "" for a
## part alone or a mix. From its first part, as the hint asks every frame.
func _whole_assembly() -> String:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var verbs: EditVerbs = app.get("_verbs")
	if builder == null or verbs == null or verbs.assemblies == null or builder.selection.size() < 2:
		return ""
	var unit: Variant = verbs.assemblies.unit_path_of(int(builder.selection.keys()[0]))
	_whole_of = 0
	if unit == null or str(unit).is_empty():
		return ""
	# Its parts counted from the kept index, without a walk in script: the
	# hint asks every frame, and Orthanc's sub-assemblies run to thousands.
	var all_of: int = verbs.assemblies.bricks_under(str(unit)).size()
	if all_of == builder.selection.size():
		return str(unit)
	# At a step of the timeline a tap takes the parts of it on show
	# (Builder.takes): asked once for each selection and step, not each frame.
	if not builder.at_a_step():
		return ""
	var asked: Array = [unit, builder.selection.size(), builder.lattice.revision]
	if asked != _whole_asked:
		_whole_asked = asked
		_whole_said = verbs.assemblies.selected_assembly()
	if _whole_said.is_empty():
		return ""
	_whole_of = all_of
	return _whole_said


## What still stands in the model's room, laid out each frame: a tablet's
## notices strip kept between its panels, and Show everything while parts
## are hidden. What a finger does and what was just said are the status
## line's ([method _lay_strip]); Fit is the top bar's.
func _lay_over() -> void:
	if _top == null or simple:
		return
	var room: Vector2 = get_viewport().get_visible_rect().size
	var free: Rect2 = model_room(Rect2(Vector2.ZERO, room))
	# A phone's drawers cover the model's room; a tablet's panels stand beside it.
	var drawer: bool = not wide and _drawer_open()
	if wide or side:
		_lay_beside(free)
	_lay_show_all(free, drawer)


## Show everything over the model's top left while parts are hidden, with
## how many: under the notices, beside a tablet's panel. Each set only when
## it is another (IdleDraw).
func _lay_show_all(free: Rect2, drawer: bool) -> void:
	if _show_all == null:
		return
	var builder: Builder = DocumentManager.active_doc(app).builder
	var hidden: int = builder.lattice.unseen.size() if builder != null and builder.lattice != null else 0
	var shown: bool = hidden > 0 and not simple and not drawer and shell != null and shell.can("show_all")
	if _show_all.visible != shown:
		_show_all.visible = shown
	if not shown:
		return
	var words: String = "Show everything · %d hidden" % hidden
	if _show_all.text != words:
		_show_all.text = words
	var size_now: Vector2 = _show_all.get_combined_minimum_size()
	if _show_all.size != size_now:
		_show_all.size = size_now
	var at := Vector2(free.position.x + p(12), _fit_top())
	if _show_all.position != at:
		_show_all.position = at


## Open recent, from More's tile: the models saved last, newest first, each
## a row that opens it as File › Open recent's row does (Shell._open_recent,
## which asks first over unsaved work). More, Open recent and the save are
## three taps; at 820 and 390 More had no Open recent at all (appwalk2 P2).
func _show_recent() -> void:
	_recent.clear()
	var saves: Array[ModelStore.Entry] = shell.store.recent_saved(Shell.RECENT_ROWS)
	if saves.is_empty():
		_recent.add_note("nothing saved yet")
	for n: int in saves.size():
		# The save this row names, whatever File › Open recent listed since
		# (Shell._recent is the desktop menu's too).
		var row: Button = _recent.add_row_to(saves[n].describe(), "recent_%d" % n,
			func() -> void:
				shell._recent = saves
				shell._open_recent(null, n))
		# A model's name is drawn as it was given.
		row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_make_room(_recent)
	_recent.open("fit")


## A tablet's notices strip and its busy line kept in the model's room: what
## they say in the middle of the room rather than under a panel. The busy
## line ran the whole column under the open parts panel, its words starting
## mid-sentence at the panel's edge ("…35 again from every side", phone390).
func _lay_beside(free: Rect2) -> void:
	_keep_in_room(app.get("_notices") as Control, free)
	var shell: Variant = app.get("_shell")
	if shell is Object:
		_keep_in_room((shell as Object).get("status") as Control, free)


## [param holder] (a panel over the model's whole column) given margins that
## keep what it holds inside [param free]. Kept from the room's edges where
## it runs past them: in from its own edges, not the window's. The tools'
## column beside the model was taken off the strip's left twice, once by
## where the strip starts and again by its margin, and the strip held the
## layout 28 units past a 1024-point tablet's edge, the browser's warning's
## Download my models and Got it and the busy line's Cancel with it
## (dialogs_1024, uifix).
func _keep_in_room(holder: Control, free: Rect2) -> void:
	if holder == null or not is_instance_valid(holder):
		return
	var across: Rect2 = holder.get_global_rect()
	var left: float = maxf(free.position.x - across.position.x, 0.0)
	var right: float = maxf(minf(across.end.x, get_viewport().get_visible_rect().size.x)
		- free.end.x, 0.0)
	# Its own copy of its role's box (FrameNotices, StatusBar), made again
	# when the theme's is another (a turn of light and dark): the role's box
	# is the theme's, shared, and a room set on it would be every theme's.
	var role: StyleBoxFlat = null
	if holder.theme != null:
		role = holder.theme.get_stylebox(&"panel", holder.theme_type_variation) as StyleBoxFlat
	if role == null:
		return
	var face: StyleBoxFlat = holder.get_meta(&"own_face") as StyleBoxFlat \
		if holder.has_meta(&"own_face") else null
	if face == null or not face.has_meta(&"of") or face.get_meta(&"of") != role:
		face = role.duplicate() as StyleBoxFlat
		face.set_meta(&"of", role)
		holder.set_meta(&"own_face", face)
		holder.add_theme_stylebox_override(&"panel", face)
	BwTheme.room(face, SIDE_LEFT, role.content_margin_left + left, SIDE_RIGHT,
		role.content_margin_right + right)


## Show everything's top: under the notices strip while it shows, on a
## phone as on a tablet. walk256 (T2): at 390 Fit sat over the strip's
## "Show the assistant".
func _fit_top() -> float:
	var top: float = top_height() + p(12)
	var notices: Control = app.get("_notices")
	if notices != null and notices.is_visible_in_tree():
		top = maxf(top, notices.get_global_rect().end.y + p(8))
	return top


## Whether one of Main's drawers is open over the model: the model tree's
## and the properties' down the left, or the assistant's down the right.
func _drawer_open() -> bool:
	for name: String in ["_bin_dock", "_chat_dock"]:
		var dock: SideDock = app.get(name)
		if dock != null and dock.is_visible_in_tree() and dock.is_open():
			return true
	return false


func _any_open() -> bool:
	for sheet: Sheet in _sheets:
		if sheet.is_open():
			return true
	return false


## The part of [param rect] a tablet's open panels leave the model. On an
## upright phone, the room above a sheet standing at its half stop: the view
## frames the model there, in sight over the sheet (phone.png), where it
## stayed in the middle of the whole screen, behind the Parts sheet
## (captions, 12-08). A sheet all the way up, or none, leaves all of it.
func model_room(rect: Rect2) -> Rect2:
	if not wide and not side:
		for sheet: Sheet in _sheets:
			if sheet.edge == "foot" and sheet.state == "half" and sheet.is_inside_tree():
				rect.size.y = clampf(sheet.get_global_rect().position.y - rect.position.y, 0.0, rect.size.y)
		return rect
	# Not under the rail of a phone on its side.
	if side:
		var rail_x: float = get_viewport().get_visible_rect().size.x - rail_width()
		rect.size.x = clampf(rail_x - rect.position.x, 0.0, rect.size.x)
	for sheet: Sheet in _sheets:
		if not sheet.is_open():
			continue
		var side: Rect2 = sheet.get_global_rect()
		if sheet.edge == "left":
			var cut: float = clampf(side.end.x - rect.position.x, 0.0, rect.size.x)
			rect.position.x += cut
			rect.size.x -= cut
		elif sheet.edge == "right":
			rect.size.x = clampf(side.position.x - rect.position.x, 0.0, rect.size.x)
	return rect


## Whether a point is on the phone's own controls, for Main to leave alone.
func covers(point: Vector2) -> bool:
	for control: Control in [_top, _ask_bar, _row, _strip, _show_all]:
		if control != null and control.is_visible_in_tree() and control.get_global_rect().has_point(point):
			return true
	for sheet: Sheet in _sheets:
		if sheet.is_open() and sheet.get_global_rect().has_point(point):
			return true
	return false


## How much of the window's top and foot the bars take, in units: the
## model's column keeps clear of them (Main).
func top_height() -> float:
	return p(TOP) + ask_height()


## The top bar's room nothing of its own takes in Simple, in the window's
## units: from Simple | Full's end to the bar's right
## gutter, the bar's height. Simple's Save, Share and Fit stand there on a
## short window (SimpleLayer._lay_out). Empty outside Simple or before the
## bar is laid; [member header_moved] says when it is laid again.
func header_room() -> Rect2:
	if _top == null or _switch == null or not simple or not _switch.is_visible_in_tree():
		return Rect2()
	var bar: Rect2 = _top.get_global_rect()
	var left: float = _switch.get_global_rect().end.x + p(8)
	var right: float = bar.end.x - p(AppHeader.GUTTER_NARROW)
	if right <= left or bar.size.y <= 0.0:
		return Rect2()
	return Rect2(left, bar.position.y, right - left, bar.size.y)


## Simple | Full or Menu moved or changed size: Simple's Save, Share and Fit
## in the bar are laid again (header_room).
signal header_moved


func foot_height() -> float:
	# On its side the row is a rail (rail_width), and the foot the status
	# line's alone; along the foot, the dock and the status line over it.
	return p(STRIP) if side else p(ROW) + p(STRIP)


## The rail's width down the right edge, on a phone on its side; else 0.
func rail_width() -> float:
	# Simple's controls are its layer's own, the rail put away with the row.
	return _rail if side and not simple else 0.0


## A finger held on the model: the desktop's menu on a part, as a sheet.
func open_context(words: String) -> void:
	_fill_context(words)
	if not _context.is_open():
		_make_room(_context)
	_context.open("fit")


func _fill_context(words: String) -> void:
	_context.set_title(words)
	_context.clear()
	var builder: Builder = DocumentManager.active_doc(app).builder
	var library: PartLibrary = app.get("_library")
	# A part of a sub-assembly takes all of it, and a phone has no
	# double-click to go in (its double tap turns): the way in comes first.
	# Opened as a set, a tap on the King's Castle took 308 parts and none
	# could be painted alone (ux15's walk 3).
	# Every row says its command's own words, as the desktop's menu does
	# (Commands.CONTEXT); the sheet's title names the part or sub-assembly.
	var whole: String = _whole_assembly()
	if not whole.is_empty():
		_context.add_row(shell.command("enter_assembly").words, "enter_assembly")
	# The most used first, so Delete and Paint are in sight without a scroll
	# (Commands.PART_BY_USE). Paint's row with the colour in hand named.
	for item: String in shell._shown(Commands.PART_BY_USE):
		# "-Select": the words over the rows after it; a bare line is the
		# sheet's own gap between rows.
		if item.begins_with("-"):
			if item.length() > 1:
				_context.add_heading(item.substr(1))
			continue
		var command: Commands.Command = shell.command(item)
		if command == null:
			continue
		_context.add_row(command.words, item)
		var row: Button = _context.rows().back() as Button
		# A finger's Shift: each tap after it adds a part or takes it out, a
		# tap on nothing ends it (EditVerbs.adding), as a hold on a phone's
		# photo begins choosing more. The dock's Select did it before
		# phone.png drew the dock without one (phonefix). After Copy, in
		# sight without a scroll: under the Select heading it stood below
		# the sheet's foot at 390.
		if item == "copy":
			_context.add_row_to("Select more", "select_more", func() -> void:
				var verbs: EditVerbs = app.get("_verbs")
				if verbs != null and verbs.mode == "select":
					verbs.adding = true)
		if item == "paint" and row != null:
			var colour: PartLibrary.BrickColor = library.color(builder.held_color)
			# At the row's end, as it is: a row's icon is tinted with its words.
			var swatch := TextureRect.new()
			swatch.name = "paint_colour"
			swatch.texture = shell._swatch(colour, 20)
			swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_pin(swatch, 1.0, 0.5, 1.0, 0.5, Rect2(-34, -10, -14, 10))
			row.add_child(swatch)
			row.accessibility_description = "With %s" % colour.name


## More: a grid of the app's features, a picture over a word each, as a
## phone's own apps lay theirs out (uxfixI, uxaudit5 item 4): Save, Open,
## Find, Steps, Booklet, Render, Parts list, My sets, Build together, Share &
## export, Edit, View, Tools, Change, Make, Check, the assistant while it is
## on, Simple, Settings, Help and Account, one table for every touch size
## (Commands.MORE_FEATURES). A tile of one command runs it; the others open
## their own sheet in More's place, the feature's name its title and a back
## chevron to the grid, its commands as rows (menu.png's rows, a submenu's
## under its name). It was the desktop's menu tree, File to Help as
## accordions: Build opened 69 rows, Render, Booklet and Build together were
## rows deep in it, and greyed rows each took two lines for their reasons.
## No Share: the top bar has it, and Share & export's sheet.
func _fill_more() -> void:
	_more.clear()
	var tile: Array = Commands.more_feature(_more_feature) if not _more_feature.is_empty() else []
	if not tile.is_empty() and not _offered(tile):
		tile = []
		_more_feature = ""
	_more.show_title(str(tile[1]) if not tile.is_empty() else "More")
	_more.show_back(not tile.is_empty(), _more_back)
	if tile.is_empty():
		_fill_tiles()
	else:
		_fill_feature(tile)


## The tile open in More's place, by its key (Commands.MORE_FEATURES): ""
## while More shows its grid.
var _more_feature: String = ""


## Back from a feature's sheet to More's grid, at its top.
func _more_back() -> void:
	_more_feature = ""
	_more.to_top()
	# Once the tap is done with the chevron, which this leaves in place.
	_fill_more.call_deferred()


## More's grid: each tile the window offers ([method _offered]), as many
## across as the sheet has room for, three at the least where every tile's
## words fit three across, two where they do not.
func _fill_tiles() -> void:
	var grid: GridContainer = _more.add_grid(_more_columns(), TILE_GAP)
	for tile: Array in Commands.MORE_FEATURES:
		if not _offered(tile):
			continue
		var key: String = str(tile[0])
		var one: String = Commands.more_runs(tile)
		var made: Button = _more.add_tile(grid, str(tile[1]), str(tile[2]), key, TILE_TALL)
		if one.is_empty():
			made.pressed.connect(_open_feature.bind(key))
			made.accessibility_description = "opens its commands"
			continue
		made.set_meta("command", one)
		made.disabled = not shell.can(one)
		var why: String = shell.why_not(one) if made.disabled else ""
		Sheet.say_why(made, why, self)
		made.pressed.connect(func() -> void:
			_more.close()
			shell.run(one))
		if key == "account":
			_account_face(made)
	# As many across as each tile's words fit, at their spaces.
	var widest: float = 0.0
	for made: Node in grid.get_children():
		var words: Label = made.find_child("Words", true, false) as Label
		if words == null:
			continue
		var font: Font = words.get_theme_font(&"font")
		var size: int = words.get_theme_font_size(&"font_size")
		for word: String in words.atr(words.text).split(" ", false):
			widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	grid.columns = _more_columns(widest)


## [param key]'s commands in More's place, its back chevron to the grid.
func _open_feature(key: String) -> void:
	_more_feature = key
	_more.to_top()
	_fill_more.call_deferred()


## How many tiles across More's grid has: as many of [constant TILE_ACROSS]
## as its width holds, three at the least (an upright phone), five at most;
## and two where three would cut a tile's word inside it, [param widest]
## being its tiles' widest word in the points the sheet's face is laid out
## in. A tile's words wrap
## at their spaces and a word wider than the tile was broken: "Speicher|n",
## "Bauanlei|tung", "Instruccio|nes" at 150% on a 390 phone, 260 points
## (wide150, reds5).
func _more_columns(widest: float = 0.0) -> int:
	var room: Vector2 = get_viewport().get_visible_rect().size
	var across: float = side_across() if wide or side else minf(room.x, p(560))
	# Inside the sheet's face and the column's margins, in points.
	var inside: float = across / p(1.0) - 32.0
	var columns: int = clampi(floori((inside + TILE_GAP) / (TILE_ACROSS + TILE_GAP)), 3, 5)
	# A tile's words in points, as the face lays them out (LaidOut.ACROSS) and
	# [param widest] is measured: the grid inside the margins and the list's
	# scroll bar, less the gaps, each tile less its words' inset (add_tile).
	# Reckoned in units, the room was 1.23 times what the words had at 150% on
	# a phone on its side, and three tiles across broke "Setting|s" and
	# "Accoun|t" by a point (railsave).
	var grid_wide: float = inside - _more.scroll_bar_wide()
	while columns > 2 and (grid_wide - TILE_GAP * (columns - 1)) / columns - 12.0 < widest:
		columns -= 1
	return columns


## Whether the window offers [param tile]: a command of it it shows (Shell
## ._shown: the assistant's only while on, the desktop's or the web's only
## there); Fit only where it is More's (an upright phone), Simple not while
## Simple is up, Open's recent saves not in a window that only looks.
func _offered(tile: Array) -> bool:
	match str(tile[0]):
		"fit":
			if not _phone_bar():
				return false
		"simple_mode":
			if simple:
				return false
	for item: String in Commands.named_in(tile[3] as Array):
		if shell.command(item) != null and not shell._shown([item]).is_empty():
			return true
	return false


## A feature's sheet: its commands as rows, a line between its groups, a
## submenu's rows under its name (SectionHeader), each row only its own name
## (uxaudit4 item 8: "Tool: Select tool"). Open's recent saves a row that
## opens their sheet.
func _fill_feature(tile: Array) -> void:
	var gap: bool = false
	var any: bool = false
	for item: String in shell._shown(tile[3] as Array):
		if item == "-":
			gap = any
			continue
		if item == ">" + RECENT:
			if shell.read_only:
				continue
			if gap:
				_more.add_line()
			gap = false
			var recent: Button = _more.add_menu_row(str(Commands.SUBMENU_WORDS.get(RECENT, "Open recent")),
				RECENT, "clock", true, _show_recent)
			recent.name = "row_" + RECENT
			any = true
			continue
		var rows: Array = _menu_rows([item], "")
		if rows.is_empty():
			continue
		if gap:
			_more.add_line()
		gap = false
		var heading: String = ""
		for row: Array in rows:
			var under: String = str(row[2])
			if under != heading and not under.is_empty():
				_more.add_heading(under)
			heading = under
			var made: Button = _more.add_menu_row(str(row[0]), str(row[1]),
				str(Commands.MENU_ICONS.get(str(row[1]), Commands.MENU_ICONS.get(item, "")))
				if heading.is_empty() else "")
			# Said whole where it is read out: "Export: LDraw model …".
			if not under.is_empty():
				made.accessibility_name = "%s: %s" % [tr(under), tr(shell.command(str(row[1])).label())]
		# A submenu's rows end with a line before what follows them.
		gap = not heading.is_empty()
		any = true


## More's Account wears the face the desktop's Account does (ModelBar
## dress_face, BwFace), in its picture's place and size; the person while
## nobody is signed in.
func _account_face(tile: Button) -> void:
	var bar: ModelBar = app.get("_bar") as ModelBar
	var picture: TextureRect = tile.find_child("Picture", true, false) as TextureRect
	if bar == null or picture == null:
		return
	var face := BwFace.made(picture.custom_minimum_size.y)
	if not bar.dress_face(face):
		face.free()
		return
	face.name = "account_face"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.get_parent().add_child(face)
	picture.get_parent().move_child(face, picture.get_index())
	picture.visible = false


## More's rows for a menu's items, [words, command, the submenu's name or ""]
## each: what a feature's sheet lists, a submenu's under its name.
func _menu_rows(items: Array, under: String) -> Array:
	var rows: Array = []
	var seen: Dictionary = {}
	for item: String in shell._shown(items):
		if item == "-" or seen.has(item):
			continue
		seen[item] = true
		if item.begins_with(">"):
			var kind: String = item.substr(1)
			if Commands.SUBMENUS.has(kind):
				rows.append_array(_menu_rows(Commands.SUBMENUS[kind] as Array,
					str(Commands.SUBMENU_WORDS.get(kind, kind))))
			continue
		var command: Commands.Command = shell.command(item)
		if command == null:
			continue
		var label: String = command.words
		# Under Tool's heading a tool is its name: Select, not Select tool.
		if item.begins_with("mode_"):
			label = label.trim_suffix(" tool")
		rows.append([label, item, under])
	return rows


## Whether More holds [param command], as a tile or a row of a feature's
## sheet: where Redo is once the top bar has no room for it (Edit's).
func more_holds(command: String) -> bool:
	if shell == null or shell.command(command) == null or shell._shown([command]).is_empty():
		return false
	var key: String = Commands.more_tile_of(command)
	return not key.is_empty() and _offered(Commands.more_feature(key))


## The tile and the row [param command] is at in More: [tile key, its
## words], or [] where More has none. The first build's Save names them.
func more_way(command: String) -> Array:
	if not more_holds(command):
		return []
	var tile: Array = Commands.more_feature(Commands.more_tile_of(command))
	return [str(tile[0]), str(tile[1])]


## The Colour sheet: what a press does, then the one colour picker
## (ColourPicker), big, the sheet scrolling it: named swatches by kind, its
## search, Recent, and with nothing selected the part in hand's own colours
## first, each with in how many sets. It was unnamed squares of its own
## (uxaudit4 item 1). A swatch pressed is the bin's press (PartsBin
## .choose_colour), so it paints the selection as the desk's palette does.
func _fill_colours() -> void:
	_colours.clear()
	var library: PartLibrary = app.get("_library")
	var app_paints: bool = bool(app.call("_swatch_paints"))
	_colours.add_note("Paints the selection" if app_paints else "For the part you put down next")
	var picker := ColourPicker.new()
	picker.name = "ColourPicker"
	picker.library = library
	picker.by_finger = true
	picker.own_scroll = false
	# The colours a builder reaches for in sight as it opens, at a tablet's
	# both ways round and a phone's: Blue lay ten rows under the tablet
	# panel's foot (tabpaint).
	picker.common = true
	picker.chosen =int(app.call("_colour_in_use")) if app.has_method("_colour_in_use") else bin.selected_color()
	if not app_paints:
		var builder: Builder = DocumentManager.active_doc(app).builder
		picker.part = builder.held_part if builder != null else ""
	picker.picked.connect(func(code: int) -> void:
		bin.choose_colour(code)
		_colours.close())
	_colours.add_control(picker)


## Where a browser check finds the phone's controls, by name.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for what: String in _tool_buttons:
		out["phone_" + what] = _tool_buttons[what]
	out["phone_fit"] = _fit
	if _sign_in != null and _sign_in.is_visible_in_tree():
		out["phone_sign_in"] = _sign_in
	if _show_all != null and _show_all.is_visible_in_tree():
		out["phone_show_all"] = _show_all
	out["phone_name"] = _name
	if _tabs_button != null and _tabs_button.is_visible_in_tree():
		out["phone_tabs"] = _tabs_button
	# The status line: what was just said, what a finger does, the facts.
	if _strip != null and _strip.is_visible_in_tree():
		# The bell's offer standing on it, told by a name of its own, first,
		# so a tap on it is counted as the offer's (web/tally.js takes the
		# first of two controls of one size under a press).
		if offering():
			out["phone_offer"] = _strip
		out["phone_status"] = _strip
	# A guest's one ask (KeepAsk): the pill under the name, and its Not now.
	if asking():
		out["phone_keep_ask"] = _ask_pill.pill
		out["phone_keep_ask_not_now"] = _ask_pill.not_now
	# The desktop's mark is hidden here: the menu button is the app's menu,
	# one picture at every touch size.
	out["app_menu"] = _mark
	out["app_header"] = _top
	# Written out, as ModelBar.controls_by_name says why.
	if _switch != null and _switch.is_visible_in_tree():
		var row: Node = _switch.get_child(0)
		out["controls_simple"] = row.get_node("controls_simple")
		out["controls_full"] = row.get_node("controls_full")
	for sheet: Sheet in _sheets:
		if not sheet.is_open():
			continue
		var key: String = "phone_sheet_" + sheet.title.to_lower().replace(" ", "_")
		out[key] = sheet.handle
		out[key + "_done"] = sheet.done
		out[key.replace("phone_sheet_", "phone_panel_")] = sheet
		for row: Control in sheet.rows():
			# "phone_row_" is a feature's row; a check counts them to see
			# More at its grid.
			out["phone_row_" + str(row.get_meta("command", row.name))] = row
		if sheet.back != null and sheet.back.is_visible_in_tree():
			out[key + "_back"] = sheet.back
		# The Parts sheet's tabs (Parts, Model, Steps).
		for page: String in sheet.tabs:
			out[key + "_tab_" + page.to_lower()] = sheet.tabs[page]
		for row: Control in sheet.sections():
			out["phone_section_" + str(row.get_meta("section")).to_lower()] = row
		# More's tiles: "phone_tile_" and its key; one of one command by the
		# name it had as a row ("phone_quick_save"), Settings and Account
		# by theirs beside Done once ("phone_sheet_more_settings").
		for tile: Control in sheet.tiles():
			var tile_key: String = str(tile.get_meta("tile"))
			out["phone_tile_" + tile_key] = tile
			if tile.has_meta("command"):
				out["phone_quick_" + str(tile.get_meta("command"))] = tile
			if tile_key in ["settings", "account"]:
				out[key + "_" + tile_key] = tile
		# A colour listed twice (Recent or Common, and its kind) by the one
		# a person sees first, at the top: the kind's, last, named Blue ten
		# rows under a tablet panel's foot (tabpaint).
		for swatch: Control in sheet.swatches():
			var called: String = "phone_swatch_%d" % int(swatch.get_meta("code"))
			if not out.has(called):
				out[called] = swatch
		# The part in hand's own colours at the Colour sheet's top.
		for grid: String in ["PartColours", "PartColoursAlso"]:
			var own: Node = sheet.find_child(grid, true, false)
			if own != null:
				for cell: Node in own.get_children():
					out["phone_part_colour_%d" % int(cell.get_meta(&"part_code"))] = cell
		var picker: ColourPicker = sheet.find_child("ColourPicker", true, false) as ColourPicker
		if picker != null and picker.search_field() != null:
			out["phone_colour_find"] = picker.search_field()
	return out


## What the page is told about the phone: which sheet is open and how
## tall, for the browser check (tools/web/phone_flow.mjs).
func state() -> Dictionary:
	var open: String = ""
	var how: String = ""
	var titles: Array = []
	for sheet: Sheet in _sheets:
		if sheet.is_open():
			open = sheet.title
			how = sheet.state
			titles.append(sheet.title)
	# Two at once, on a tablet: the one opened last.
	if _newest != null and _newest.is_open():
		open = _newest.title
		how = _newest.state
	var verbs: EditVerbs = app.get("_verbs")
	var redo: Button = _tool_buttons.get("redo")
	# Redo on the top bar, or where it goes when the bar has no room
	# (_share_top): tools/web/fit_check.mjs takes it missing from the bar
	# only when More says it holds it.
	return {"sheet": open, "sheet_state": how, "sheets": titles, "wide": wide, "side": side, "hint": hint(),
		# The feature More shows in its place ("" its grid), and the tile each
		# check's row is under (more_way).
		"more": _more_feature if _more != null and _more.is_open() else "",
		# While More shows its grid, the tile each command is under, for a
		# browser check to tap its way to a row as a person does.
		"more_map": Commands.more_map() if _more != null and _more.is_open() and _more_feature.is_empty() else {},
		"said": _said if Time.get_ticks_msec() < _said_until else "",
		"status": _strip_words.text if _strip_words != null else "",
		"adding": verbs != null and verbs.adding,
		"redo_on_top": redo != null and redo.is_visible_in_tree(), "more_redo": more_holds("redo")}


## A picture drawn over a row button's word, where there is no icon: the
## colour in hand, More's three dots, or the assistant's spark.
class RowPicture extends Control:
	var kind: String = ""
	var phone: PhoneShell
	## The colour drawn last. Drawn again only when the colour in hand is
	## another (a resize draws it anyway): it was drawn every frame, and a
	## frame drawn for nothing is the whole window drawn (IdleDraw). On a
	## tablet in a browser drawing in software that was 2 to 5 s a frame for
	## as long as the app was open, frozen from the moment it showed
	## (m174's tablet check, page.screenshot waiting 30 s for a frame).
	var _drawn: Variant = null

	func _process(_delta: float) -> void:
		if kind == "colour" and _colour() != _drawn:
			queue_redraw()

	func _colour() -> Color:
		var library: PartLibrary = phone.app.get("_library")
		var builder: Builder = DocumentManager.active_doc(phone.app).builder
		return Color(library.color(builder.held_color).shown, 1.0)

	func _draw() -> void:
		# Where its button draws a picture, and as big: the blank picture it
		# holds the room with (PhoneShell._row_picture), inside the face's
		# margins as the button aligns it: at the top over its word, at the
		# left beside it, in the middle alone (PhoneShell._rail_dress).
		# Drawn at a fixed place and size, the swatch stayed whole while the
		# row's pictures were made smaller, and lay over the word "Colour"
		# (the rail at 150%, livereds373).
		var button: BwToolButton = get_parent() as BwToolButton
		var high: float = phone.p(24)
		var middle := Vector2(size.x * 0.5, phone.p(2) + high * 0.5)
		if button != null and button.picture != null and kind != "assistant":
			# Where the button lays the blank picture out (BwToolButton).
			var room: Rect2 = button.picture_rect()
			high = room.size.y
			middle = room.get_center()
		var unit: float = high / 24.0
		if kind == "colour":
			var colour: Color = _colour()
			_drawn = colour
			# As big as the row's pictures are drawn inside their 24 (the bin
			# from 3 to 21, the bin's lid 4 to 20): a disc 19 across.
			draw_circle(middle, 9.5 * unit, Color(1, 1, 1, 0.85))
			draw_circle(middle, 8.0 * unit, colour)
		elif kind == "assistant":
			# The spark its rail has (SideDock), in the middle of the button.
			var ink: Color = PhoneShell._tone("ink", 0.9)
			var centre: Vector2 = size * 0.5
			for one: Array in [[centre + Vector2(-phone.p(1.5), phone.p(1.5)), phone.p(10.0)],
					[centre + Vector2(phone.p(7.0), -phone.p(7.0)), phone.p(4.3)]]:
				var c: Vector2 = one[0]
				var r: float = one[1]
				var w: float = r * 0.28
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(w, -w),
					c + Vector2(r, 0), c + Vector2(w, w), c + Vector2(0, r), c + Vector2(-w, w),
					c + Vector2(-r, 0), c + Vector2(-w, -w)]), ink)


## A sheet that comes up from the foot of the screen: half of it, all of
## it, or as tall as what it holds. Its handle is dragged up and down, and
## let go it settles at the nearest, or goes if it was pulled most of the
## way down. On a tablet, a panel down one side between the bars instead.
##
## It wears the app's one sheet look, a question's (BwSheet), from the touch
## theme's roles alone: the Sheet face (its round top corners, its edge and
## its shadow), the SheetHandle grip, the DialogTitle on the TitleRow with
## Done a SecondaryButton at its end, and the roles of what it lists
## (ListRow, CardButton, SectionHeader). A tablet's panel down a side wears
## the studio's side panel (FrameLeft, FrameRight). Light or dark as the app
## is (PhoneShell.retheme makes the sheets again). It drew a face of its own
## before (phonelook, 12-07): corners of 14 where a question's are 20, a
## fixed dark in light, a grip drawn by hand and Done the engine's square
## grey box over its round corner, beside the questions' sheets.
##
## What it holds is laid out by the point in [member face] and drawn that
## many window units to the point (PhoneShell.p), as a question on a phone's
## browser is drawn (BwTheme.surface_scale): the theme's sizes are points.
## The sheet itself is placed in the window's units, as before.
class Sheet extends Control:
	var phone: PhoneShell
	var title: String = ""
	var scrolls: bool = true
	## closed, half, full or fit; side for a tablet's panel.
	var state: String = "closed"
	## foot, or a tablet's left or right.
	var edge: String = "foot"
	## The panel this one put away for its room, back when this goes.
	var set_aside: Sheet
	## What it wears and holds, by the point.
	var face: PanelContainer
	var body: VBoxContainer
	## The grip and the title's line, dragged to size the sheet.
	var handle: Control
	## The title's line: the title (or its tabs, add_tabs), and the ×.
	var title_row: HBoxContainer
	## The × that closes it (named Done).
	var done: Button
	## The chevron back to More's grid, shown on a feature's sheet.
	var back: Button
	var _back_to: Callable
	## Its tabs by page, where it has them ([method add_tabs]).
	var tabs: Dictionary = {}
	## The height of its half stop, in the window's units, where what it holds
	## says (the Parts sheet's two whole rows of tiles and the colours under
	## them, PhoneShell._parts_half); else half the room.
	var half_wants: Callable
	var _list: VBoxContainer
	var _title: Label
	var _drag_from: float = -1.0
	var _drag_height: float = 0.0
	var _height: float = 0.0
	## A press on a button in the head, and whether its finger has gone
	## far enough to drag the sheet (_button_input).
	var _button_press: InputEventMouseButton
	var _button_drags: bool = false

	func _ready() -> void:
		visible = false
		mouse_filter = Control.MOUSE_FILTER_STOP
		# The touch theme a question's sheet takes (BwSheet._theme), light or
		# dark as the app is now. Opaque: raised over the keyboard on an SE,
		# "Show the assistant" read through behind Done at 0.985 (devicewalk2).
		face = PanelContainer.new()
		face.name = "Face"
		face.theme = BwTheme.theme(BwTheme.dark, true)
		face.minimum_size_changed.connect(update_minimum_size)
		add_child(face)
		resized.connect(_fit_face)
		var column := VBoxContainer.new()
		column.theme_type_variation = &"DialogColumn"
		# Its room round what it holds: a side panel's (_dress_edge).
		_pad = MarginContainer.new()
		face.add_child(_pad)
		_pad.add_child(column)
		# The handle: the grip and the title's line, dragged to size the sheet.
		var head := VBoxContainer.new()
		head.name = "Head"
		# The grip's room over the title as a question's sheet has it.
		head.theme_type_variation = &"DialogColumn"
		head.mouse_filter = Control.MOUSE_FILTER_STOP
		head.gui_input.connect(_head_input)
		column.add_child(head)
		handle = head
		title_row = HBoxContainer.new()
		title_row.theme_type_variation = &"TitleRow"
		# A swipe begun anywhere on the head moves a sheet from the foot, as a
		# phone's sheet moves: on its buttons too (_button_input), not only on
		# the strip they leave free (rel-m379's phone check, sheetswipe).
		title_row.child_entered_tree.connect(_hand_drags)
		# The grip at its top middle, as a question's sheet has it, shown on a
		# sheet from the foot (_dress_edge). A tablet's panel is not dragged.
		_grip = CenterContainer.new()
		_grip.custom_minimum_size.y = 12.0
		_grip.mouse_default_cursor_shape = Control.CURSOR_VSIZE
		head.add_child(_grip)
		var line := Panel.new()
		line.custom_minimum_size = Vector2(36, 4)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.theme_type_variation = &"SheetHandle"
		_grip.add_child(line)
		_dress_edge()
		head.add_child(title_row)
		# Back to More's grid from one of its features' sheets ([method
		# show_back]), before the title, as a phone's pushed page has it.
		back = Button.new()
		back.name = "Back"
		back.theme_type_variation = &"IconButton"
		back.icon = face.get_theme_icon(&"chevron_left", &"BwIcons")
		back.tooltip_text = "More"
		back.accessibility_name = "Back to More"
		back.custom_minimum_size = Vector2.ONE * BwTokens.CONTROL_TOUCH
		back.focus_mode = Control.FOCUS_NONE
		back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		back.visible = false
		title_row.add_child(back)
		_title = Label.new()
		_title.text = title
		_title.theme_type_variation = &"DialogTitle"
		_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_title.clip_text = true
		_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_row.add_child(_title)
		# The one close a sheet has, a question's (BwSheet's Close): the theme's
		# ×, a fingertip square, named Done for a screen reader and a check. A
		# boxed Done here beside a question's × was two ways of closing one
		# kind of thing (phonelook2).
		done = Button.new()
		done.name = "Close"
		done.theme_type_variation = &"IconButton"
		done.icon = face.get_theme_icon(&"close", &"BwIcons")
		done.tooltip_text = "Done"
		done.accessibility_name = "Done"
		done.custom_minimum_size = Vector2.ONE * BwTokens.CONTROL_TOUCH
		done.focus_mode = Control.FOCUS_NONE
		done.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		done.pressed.connect(close)
		title_row.add_child(done)
		body = VBoxContainer.new()
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(body)
		if scrolls:
			var scroll := BwScroll.new()
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
			body.add_child(scroll)
			# Its rows edge to edge, as a list's rows touch (ListRow's ring is
			# inside them).
			_list = VBoxContainer.new()
			_list.theme_type_variation = &"FrameColumn"
			_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(_list)
		_fit_face()
		get_viewport().size_changed.connect(_place, CONNECT_DEFERRED)
		# A panel is as tall as the room between the bars, which what it
		# holds is laid out to only once it is shown: hidden, the bin's
		# rows of parts wanted 1,800 units, and the panel kept that. A
		# sheet likewise: its first frame open, the bin's status line, not
		# yet as wide as its row, wanted 1,800 points and the Parts sheet
		# kept them, its foot under the screen (rel-m226).
		minimum_size_changed.connect(_place, CONNECT_DEFERRED)

	var _pad: MarginContainer
	var _grip: CenterContainer
	## How it stood from the foot as a turn took it to a side: so it opens
	## there again as the phone turns back ([method open]).
	var _foot_how: String = "half"

	## Turned to come from [param to] (foot, left or right) as the phone
	## turns, all it holds kept: made again for each turn, the Parts sheet's
	## parts browser left the tree and came back into it, each of its
	## controls told (PhoneShell._rebuild, turnframe).
	func set_edge(to: String) -> void:
		if to == edge:
			return
		if edge == "foot" and is_open():
			_foot_how = state
		edge = to
		_dress_edge()

	## Its face and room as its edge has them: from the foot, the Sheet's face
	## with its own room and the grip; down a side, the side panel's face and a
	## side panel's room either side as the studio's panels' heads have it
	## (PanelHeadPad), none over and under: a phone on its side has 329 points
	## of height for it.
	func _dress_edge() -> void:
		var foot: bool = edge == "foot"
		face.theme_type_variation = &"Sheet" if foot else (&"FrameLeft" if edge == "left" else &"FrameRight")
		_pad.theme_type_variation = &"" if foot else &"PanelHeadPad"
		_pad.begin_bulk_theme_override()
		for margin: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
			if foot:
				_pad.add_theme_constant_override(margin, 0)
			elif _pad.has_theme_constant_override(margin):
				_pad.remove_theme_constant_override(margin)
		_pad.end_bulk_theme_override()
		_grip.visible = foot
		if foot:
			handle.set_meta(FlingScroll.DRAGS, _head_input)
		elif handle.has_meta(FlingScroll.DRAGS):
			handle.remove_meta(FlingScroll.DRAGS)

	func set_title(words: String) -> void:
		title = words
		_title.text = words
		# Drawn or not by the new words (fit_head), not the last ones'.
		fit_head()

	## [param words] drawn as its title, the sheet keeping its own name
	## ([member title]) for the page and a check: More's, on a feature's sheet.
	func show_title(words: String) -> void:
		if _title.text != words:
			_title.text = words
			fit_head()

	## The back chevron before the title shown, [param go] what it does, or
	## put away: More's features each say where back goes.
	func show_back(on: bool, go: Callable = Callable()) -> void:
		_back_to = go
		if not back.pressed.is_connected(_go_back):
			back.pressed.connect(_go_back)
		if back.visible != on:
			back.visible = on
			fit_head()

	func _go_back() -> void:
		if _back_to.is_valid():
			_back_to.call()

	## Tabs on the title's line in place of the title, as the studio's left
	## panel has Parts, Model and Steps along its top (phone.png): each a
	## PanelTab, lit while its page shows, [param choose] called with its page
	## as it is pressed; a line under them, as under the panel's. The title's
	## words stay for a screen reader.
	func add_tabs(pages: Array, choose: Callable) -> void:
		_title.visible = false
		var row := HBoxContainer.new()
		row.name = "Tabs"
		row.theme_type_variation = &"PanelTabRow"
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_row.add_child(row)
		title_row.move_child(row, 0)
		for page: String in pages:
			var tab := Button.new()
			tab.name = "sheet_tab_" + page.to_lower()
			tab.theme_type_variation = &"PanelTab"
			tab.text = page
			tab.toggle_mode = true
			tab.focus_mode = Control.FOCUS_NONE
			# A fingertip across too: "Parts" was 33 points (phone_flow).
			tab.custom_minimum_size.x = BwTokens.CONTROL_TOUCH
			tab.pressed.connect(choose.bind(page))
			row.add_child(tab)
			tabs[page] = tab
		var line := HSeparator.new()
		line.theme_type_variation = &"FrameLine"
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		handle.add_child(line)

	## Which tab is lit ([method add_tabs]).
	func light_tab(page: String) -> void:
		for name_of: String in tabs:
			(tabs[name_of] as Button).set_pressed_no_signal(name_of == page)

	## The face, by the point, drawn over the whole sheet.
	func _fit_face() -> void:
		var k: float = phone.p(1.0)
		face.scale = Vector2(k, k)
		face.position = Vector2.ZERO
		face.size = size / k

	## As tall and wide as its face is, drawn.
	func _get_minimum_size() -> Vector2:
		return face.get_combined_minimum_size() * phone.p(1.0) if face != null else Vector2.ZERO

	## The title's line inside the sheet's width: a button that gives way
	## ("gives_way") is put away while the line with it is wider than the
	## sheet, the title cut first. A head wider than its sheet made the
	## sheet as wide, its foot's edge off the screen. [param across] in the
	## window's units; measured by the point, as the face is laid out.
	func fit_head(across: float = -1.0) -> void:
		if title_row == null:
			return
		var inside: float = (float(face.get_meta(LaidOut.ACROSS, face.size.x)) if across < 0.0
			else across / phone.p(1.0)) - face.get_theme_stylebox("panel").get_minimum_size().x
		var pad := face.get_child(0) as MarginContainer
		if pad != null:
			inside -= float(pad.get_theme_constant("margin_left") + pad.get_theme_constant("margin_right"))
		var gap: float = float(title_row.get_theme_constant("separation"))
		# Measured, not tried: a button shown and hidden again to see is a
		# change of the head's least size, which places the sheet again,
		# which tries again, a frame drawn every frame (IdleDraw).
		var used: float = -gap
		var giving: Array[Control] = []
		for child: Node in title_row.get_children():
			var control: Control = child as Control
			if control == null:
				continue
			if bool(child.get_meta("gives_way", false)):
				if bool(child.get_meta("wanted", true)):
					giving.append(control)
				elif control.visible:
					control.visible = false
				continue
			if control.visible:
				used += control.get_combined_minimum_size().x + gap
		for control: Control in giving:
			var wants: float = control.get_combined_minimum_size().x + gap
			var fits: bool = used + wants <= inside
			if fits:
				used += wants
			if control.visible != fits:
				control.visible = fits
		# No word of the title cut: where not even its first word fits (with
		# "…" after it when more follow), the title is not drawn; cut, it
		# read "Meh" for German's More at 390 x 844 at 150% and "Mor" on a
		# phone on its side. Its place and its words for a screen reader
		# are kept, and the sheet was opened from its own lit button. A
		# longer title still loses its last words to "…". Drawn or not
		# changes no size. Measured in the words it draws (the Label keeps
		# English and translates as it draws).
		var font: Font = _title.get_theme_font("font")
		var words: PackedStringArray = _title.atr(_title.text).strip_edges().split(" ", false)
		var first: String = (words[0] if not words.is_empty() else "") + ("…" if words.size() > 1 else "")
		var needs: float = font.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1,
			_title.get_theme_font_size("font_size")).x
		var room: float = inside - used + _title.get_combined_minimum_size().x
		_title.self_modulate.a = 1.0 if needs <= room + 0.5 else 0.0

	func is_open() -> bool:
		return state != "closed"

	func open(how: String = "half") -> void:
		# Opened again from the foot after a panel beside the model (a phone
		# turned upright, PhoneShell._rebuild): as it stood from the foot
		# before the turn, half where it never did, as a tap opens Parts.
		# Made again at each turn, More opened whole came back half
		# (turnframe_probe's pictures, pre261's too).
		if edge == "foot" and how == "side":
			how = _foot_how
		if how == "half" and not _halves():
			how = "full"
		state = how if edge == "foot" else "side"
		visible = true
		_height = _height_for(how)
		phone._newest = self
		_place()

	## Put away, and what it put away for its room given back unless
	## [param give_back] is false (another taking its place).
	func close(give_back: bool = true) -> void:
		state = "closed"
		visible = false
		var back: Sheet = set_aside
		set_aside = null
		if give_back and back != null and not back.is_open():
			back.open("side")

	## The screen this sheet has: above the on-screen keyboard while the
	## field typed in is in it. The keyboard was never asked for here, so on
	## an iPhone SE the Parts sheet's search sat under it as it was typed in,
	## and on every phone the parts it found did (devicewalk, 2026-12-01).
	func _room() -> Vector2:
		var room: Vector2 = get_viewport().get_visible_rect().size
		var under: float = _keyboard()
		if under > 0.0:
			room.y = maxf(room.y - under, room.y * 0.3)
		return room

	## The keyboard's height over this sheet, in the window's units: 0 while
	## it is down or the field typed in is elsewhere.
	func _keyboard() -> float:
		var sizing := get_tree().get_first_node_in_group(TouchSizing.SELF) as TouchSizing
		return sizing.keyboard_over(self) if sizing != null else 0.0

	## Whether half the screen holds more than the sheet's head
	## (PhoneShell.HALF_LEAST): not on a phone on its side.
	func _halves() -> bool:
		return _height_for("half") >= phone.p(PhoneShell.HALF_LEAST)

	## The dock's height under a sheet from the foot, which stands on it
	## (phone.png): the dock's tools stay in reach with a sheet up, the one
	## open lit among them. None while the keyboard is up over the dock.
	func _under() -> float:
		if edge != "foot" or _keyboard() > 0.0 or phone.simple:
			return 0.0
		return phone.foot_height()

	func _height_for(how: String) -> float:
		var room: Vector2 = _room()
		var floor_at: float = _under()
		var full: float = room.y - floor_at - phone.p(PhoneShell.TOP) - phone.p(8)
		match how:
			"full":
				return full
			"fit":
				# Its face with every row it lists, drawn.
				var wants: float = face.get_combined_minimum_size().y
				if _list != null:
					wants += _list.get_combined_minimum_size().y
				return clampf(wants * phone.p(1.0), room.y * 0.3, full)
		if half_wants.is_valid():
			var wants: float = float(half_wants.call())
			if wants > 0.0:
				return minf(wants, full)
		return (room.y - floor_at) * 0.5

	func _place() -> void:
		# A sheet taken off the screen has no room to be placed in: turned,
		# PhoneShell._rebuild takes the old sheets out and frees them, and the
		# place their least size asked as the bin left them came after, a
		# script error on every turn with a sheet open (binsearch150's measure,
		# pre261's too).
		if state == "closed" or not is_inside_tree():
			return
		var room: Vector2 = _room()
		# Typed in with the keyboard up: the whole room above the keyboard,
		# its field at the top and what it finds under it, in sight.
		var typed: bool = _keyboard() > 0.0
		PhoneShell._pin(self, 0.0, 0.0, 0.0, 0.0, Rect2())
		if state == "side":
			var top: float = phone.p(PhoneShell.TOP)
			# A phone on its side: down to the screen's foot, the status line
			# under the model beside it (strip_rect); its 28 points were a
			# row of parts' third (uxaudit5 item 5).
			var tall: float = room.y - top - (0.0 if typed or phone.side else phone.foot_height())
			# A phone on its side: as wide as leaves the model its least
			# beside it and the rail, and the rail kept clear on the right.
			var rail: float = phone.rail_width()
			var across: float = phone.side_across()
			# The width what it holds is fitted to (LaidOut.ACROSS), by the
			# point as it is laid out: the parts bin's tiles and chips, read
			# from the window, held it 452 of a 768 tablet's width (greenreds2).
			face.set_meta(LaidOut.ACROSS, across / phone.p(1.0))
			fit_head(across)
			custom_minimum_size = Vector2(across, tall)
			size = Vector2(get_combined_minimum_size().x, tall)
			position = Vector2(0.0 if edge == "left" else room.x - rail - size.x, top)
			return
		var wide: float = minf(room.x, phone.p(560))
		face.set_meta(LaidOut.ACROSS, wide / phone.p(1.0))
		fit_head(wide)
		# Its foot on the screen's: taller than asked where what it holds
		# needs more, up to the whole screen.
		custom_minimum_size = Vector2(wide, 0.0)
		# The half stop measured again for the width it has now (the Parts
		# sheet's rows are as tall as its tiles are wide).
		if state == "half" and _drag_from < 0.0 and half_wants.is_valid():
			_height = _height_for("half")
		var tall: float = clampf(maxf(_height, get_combined_minimum_size().y), 0.0,
			_height_for("full"))
		if typed:
			tall = _height_for("full")
		position = Vector2((room.x - wide) * 0.5, room.y - _under() - tall)
		size = Vector2(wide, tall)
		custom_minimum_size = Vector2(wide, tall)

	func _head_input(event: InputEvent) -> void:
		if edge != "foot":
			return
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button != null and button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_drag_from = button.global_position.y
				_drag_height = _height
			elif _drag_from >= 0.0:
				_drag_from = -1.0
				_settle()
			return
		var moved: InputEventMouseMotion = event as InputEventMouseMotion
		if moved != null and _drag_from >= 0.0 and (moved.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			# The event's units are the window's; the sheet's are the same.
			var by: float = (moved.global_position.y - _drag_from)
			_height = clampf(_drag_height - by, phone.p(60), _height_for("full"))
			_place()

	## Each button that comes into the head, or into what comes into it (the
	## search's photo button), hands a finger's drag to the head. Once for
	## this sheet: the bin's search goes to a new sheet's head on a turn.
	func _hand_drags(node: Node) -> void:
		var button := node as BaseButton
		if button != null and button.get_meta(&"head_drags", 0) != get_instance_id():
			button.set_meta(&"head_drags", get_instance_id())
			button.gui_input.connect(_button_input.bind(button))
		for child: Node in node.get_children():
			_hand_drags(child)

	## A press on a button in the head is the button's while the finger
	## stays within a tap's wobble; past it, the press is let go, as a list
	## lets go of a row's (NOTIFICATION_SCROLL_BEGIN), so the lift is no tap,
	## and the head has the drag from where the finger came down.
	func _button_input(event: InputEvent, button: BaseButton) -> void:
		if edge != "foot" or not handle.is_ancestor_of(button):
			return
		var press := event as InputEventMouseButton
		if press != null and press.button_index == MOUSE_BUTTON_LEFT:
			if press.pressed:
				_button_press = press.duplicate()
				_button_drags = false
			else:
				_button_press = null
				if _button_drags:
					_button_drags = false
					button.accept_event()
					_head_input(press)
			return
		var moved := event as InputEventMouseMotion
		if moved == null or _button_press == null or (moved.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			return
		if not _button_drags:
			if moved.global_position.distance_to(_button_press.global_position) <= phone.p(FlingScroll.SLOP):
				return
			_button_drags = true
			button.propagate_notification(NOTIFICATION_SCROLL_BEGIN)
			_head_input(_button_press)
		button.accept_event()
		_head_input(moved)

	## Let go: the nearest of half and the whole screen, or away.
	func _settle() -> void:
		var room: Vector2 = _room()
		var half: float = _height_for("half")
		var full: float = _height_for("full")
		if absf(_height - _drag_height) < phone.p(8):
			_height = _drag_height
			_place()
			return
		if _height < room.y * 0.28:
			close()
		elif _height < (half + full) * 0.5 and _halves():
			state = "half"
			_height = half
			_place()
		else:
			state = "full"
			_height = full
			_place()

	func clear() -> void:
		if _list == null:
			return
		for child: Node in _list.get_children():
			_list.remove_child(child)
			child.queue_free()

	## Back to its first rows: a sheet opened again starts where a menu
	## does, at its top, not where a finger last left it.
	func to_top() -> void:
		var scroll := _list.get_parent() as ScrollContainer if _list != null else null
		if scroll != null:
			scroll.scroll_vertical = 0

	func add_control(control: Control) -> void:
		_list.add_child(control)

	## Words over the rows after them: a section's header (SectionHeader),
	## with a row's air above it.
	func add_heading(words: String) -> void:
		var label := Label.new()
		label.text = words
		label.theme_type_variation = &"SectionHeader"
		label.custom_minimum_size = Vector2(0, 28)
		label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_list.add_child(label)

	## A menu's name, a row of its own as a menu's row is (menu.png): its
	## picture, its words, and a chevron at its end that points down while
	## it is open. Tapped, its commands open under it, and fold again.
	func add_section(words: String, open: bool, picture: String, toggled: Callable) -> void:
		var row := Button.new()
		row.text = words
		row.theme_type_variation = &"ListRow"
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.focus_mode = Control.FOCUS_NONE
		row.set_meta("section", words)
		row.name = "section_" + words.to_lower()
		row.accessibility_description = "open" if open else "folded"
		# A finger dragged over it scrolls the list, as over the rows.
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.pressed.connect(toggled)
		_list.add_child(row)
		_picture(row, picture, &"chevron_down" if open else &"chevron_right")

	## A row as a menu's is (menu.png): [param picture] (BwLineIcons) before
	## its words, every row's words starting at one line whether it has one or
	## not, and [param chevron] (BwIcons) at its end where the row opens a
	## list. In the row's own ink, light or dark.
	func _picture(row: Button, picture: String, chevron: StringName = &"") -> void:
		var drawn: Texture2D = face.get_theme_icon(StringName(picture), &"BwLineIcons") \
			if not picture.is_empty() and face.has_theme_icon(StringName(picture), &"BwLineIcons") else null
		row.icon = drawn if drawn != null else _blank(face.get_theme_icon(&"save", &"BwLineIcons").get_size())
		if chevron.is_empty():
			return
		var mark := TextureRect.new()
		mark.name = "Chevron"
		mark.texture = face.get_theme_icon(chevron, &"BwIcons")
		mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.self_modulate = row.get_theme_color(&"icon_disabled_color" if row.disabled else &"icon_normal_color")
		var across: Vector2 = mark.texture.get_size()
		var inset: float = row.get_theme_stylebox(&"normal").get_margin(SIDE_RIGHT)
		PhoneShell._pin(mark, 1.0, 0.5, 1.0, 0.5,
			Rect2(-inset - across.x, -across.y * 0.5, -inset, across.y * 0.5))
		row.add_child(mark)

	## An empty picture of [param across]: a row without one keeps its words
	## in line with those that have one.
	static var _blanks: Dictionary = {}

	static func _blank(across: Vector2) -> Texture2D:
		var key: Vector2i = Vector2i(maxi(1, roundi(across.x)), maxi(1, roundi(across.y)))
		if not _blanks.has(key):
			_blanks[key] = ImageTexture.create_from_image(Image.create(key.x, key.y, false, Image.FORMAT_RGBA8))
		return _blanks[key]

	## The room the list's scroll bar and its gutter take across, in units
	## (0 for a sheet that does not scroll).
	func scroll_bar_wide() -> float:
		var scroll: ScrollContainer = _list.get_parent() as ScrollContainer if _list != null else null
		return BwScroll.beside(scroll) if scroll != null else 0.0

	## A grid of [param columns] equal columns in the list, [param gap]
	## points between its tiles: More's features ([method add_tile]).
	func add_grid(columns: int, gap: float) -> GridContainer:
		var grid := GridContainer.new()
		grid.name = "Tiles"
		grid.columns = columns
		grid.add_theme_constant_override("h_separation", roundi(gap))
		grid.add_theme_constant_override("v_separation", roundi(gap))
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list.add_child(grid)
		return grid

	## A tile of More's grid: [param picture] (BwLineIcons, drawn 24 points
	## square) over [param words] in at most two lines, centred, on the card
	## button's face (CardButton), [param tall] points tall, as wide as its
	## column. Named "tile_" + [param key], its key its meta "tile".
	func add_tile(grid: GridContainer, words: String, picture: String, key: String, tall: float) -> Button:
		var tile := Button.new()
		tile.name = "tile_" + key
		tile.theme_type_variation = &"CardButton"
		tile.focus_mode = Control.FOCUS_NONE
		tile.set_meta("tile", key)
		tile.tooltip_text = words
		tile.accessibility_name = words
		tile.custom_minimum_size = Vector2(0.0, tall)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# A finger dragged over the grid scrolls it, as over the rows.
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(tile)
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation", BwTokens.SPACE["s1"])
		PhoneShell._pin(column, 0.0, 0.0, 1.0, 1.0, Rect2(6.0, 6.0, -6.0, -6.0))
		tile.add_child(column)
		var art := TextureRect.new()
		art.name = "Picture"
		art.texture = PhoneShell.tile_picture(picture)
		art.custom_minimum_size = Vector2(24.0, 24.0)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(art)
		var label := Label.new()
		label.name = "Words"
		label.text = words
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible = 2
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(label)
		# In the card's own ink, greyed with it (_tile_ink).
		tile.draw.connect(_tile_ink.bind(tile, art, label))
		return tile

	## A tile's picture and words in its face's ink for its state, greyed
	## where it cannot run.
	func _tile_ink(tile: Button, art: TextureRect, label: Label) -> void:
		var ink: Color = tile.get_theme_color(&"font_disabled_color" if tile.disabled else &"font_color")
		if art.self_modulate != ink:
			art.self_modulate = ink
		if label.get_theme_color(&"font_color") != ink:
			label.add_theme_color_override("font_color", ink)

	## A greyed control's reason ([param why]): its tooltip and the end of its
	## name for a screen reader, and said on the status line when a finger
	## taps it, as a pointer resting on it reads the tooltip. One line on the
	## control: a reason under each greyed row was two lines a row, and a
	## sheet of them read as a form (uxaudit5 item 4).
	static func say_why(control: Control, why: String, phone: PhoneShell) -> void:
		if why.is_empty():
			return
		# Its words and why on lines of their own, each said as it is drawn:
		# joined by ": " and said once, in the language of the moment, they
		# stayed in it after another was chosen, and drew English in every
		# language where " › " cut the joined line wrong (langsweep).
		control.tooltip_text = "%s\n%s" % [control.tooltip_text, why] \
			if not control.tooltip_text.is_empty() else why
		control.accessibility_description = why
		control.set_meta("why", why)
		control.gui_input.connect(func(event: InputEvent) -> void:
			var press := event as InputEventMouseButton
			if press != null and not press.pressed and press.button_index == MOUSE_BUTTON_LEFT \
					and (control as BaseButton).disabled:
				phone.say(control.tr(why)))

	## A line between a menu's groups.
	func add_line() -> void:
		var line := HSeparator.new()
		line.theme_type_variation = &"FrameLine"
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_list.add_child(line)

	func add_note(words: String) -> void:
		var label := Label.new()
		label.text = words
		label.theme_type_variation = &"DialogBody"
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_list.add_child(label)

	## A row that runs one of Shell's commands: greyed where it would do
	## nothing, lit where it is on.
	func add_row(words: String, command: String) -> void:
		_list.add_child(_row(words, command))

	## A row as a menu has it ([method _picture]): the command's own row
	## ([method _row]), or one that does [param action] in place of a command
	## (Open recent's, [method _row_to]), with [param picture] before its
	## words and a chevron where it opens a list ([param opens]).
	func add_menu_row(words: String, command: String, picture: String, opens: bool = false,
			action: Callable = Callable()) -> Button:
		var row: Button = _row_to(words, command, action) if action.is_valid() else _row(words, command)
		_list.add_child(row)
		_picture(row, picture, &"chevron_right" if opens else &"")
		return row

	## A row of a list (ListRow), a finger's height in the touch theme, lit
	## (the role's chosen look) where its command is on.
	func _row(words: String, command: String) -> Button:
		var row := Button.new()
		row.text = words
		row.theme_type_variation = &"ListRow"
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.focus_mode = Control.FOCUS_NONE
		# A second line where the sheet is narrower than its words: cut at a
		# word, "Import: 3D model to brickify (…" said nothing of what it
		# reads, and a phone on its side, its sheet beside the model, cut
		# five of File's rows so (sizes_probe).
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.set_meta("command", command)
		row.name = "row_" + command
		# A finger dragged over the rows scrolls the list (TouchSizing).
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		if phone.shell.ticked(command) == 1:
			row.toggle_mode = true
			row.set_pressed_no_signal(true)
		row.disabled = not phone.shell.can(command)
		# A greyed row says why when a finger taps it, on the status line,
		# and in its tooltip and to a screen reader (say_why): on a phone
		# signed out, Share sat greyed with no word of what it waited for
		# (ux13's walk, left 5); its reason under its name after that took
		# two lines a row ("Move to previous step / Select a part first",
		# uxaudit5 item 4).
		var why: String = phone.shell.why_not(command) if row.disabled else ""
		row.tooltip_text = words
		Sheet.say_why(row, why, phone)
		row.pressed.connect(func() -> void:
			close()
			phone.shell.run(command))
		return row

	## A row as [method _row] makes one that does [param action] in place of
	## a Shell command: Open recent's tile, a save of Open recent's sheet.
	## Named "row_" + [param name], the sheet put away as it is pressed.
	func _row_to(words: String, name: String, action: Callable) -> Button:
		var row := Button.new()
		row.text = words
		row.theme_type_variation = &"ListRow"
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.focus_mode = Control.FOCUS_NONE
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.set_meta("command", name)
		row.name = "row_" + name
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.pressed.connect(func() -> void:
			close()
			action.call())
		return row

	## A row of [method _row_to]'s.
	func add_row_to(words: String, name: String, action: Callable) -> Button:
		var row: Button = _row_to(words, name, action)
		_list.add_child(row)
		return row

	## The colour picker's swatches (ColourPicker; Recent's and Common's
	## first, then each kind's), not the part's own colours.
	func swatches() -> Array[Control]:
		var out: Array[Control] = []
		if _list != null:
			for swatch: Node in _list.find_children("swatch_*", "", true, false):
				if swatch.has_meta("code") and not swatch.has_meta(&"part_code"):
					out.append(swatch)
		return out

	func rows() -> Array[Control]:
		var out: Array[Control] = []
		if _list != null:
			for child: Node in _list.get_children():
				if child is Button and child.has_meta("command"):
					out.append(child)
		return out

	## More's tiles in its grid ([method add_tile]), each its key as meta
	## "tile".
	func tiles() -> Array[Control]:
		var out: Array[Control] = []
		var grid: Node = _list.get_node_or_null("Tiles") if _list != null else null
		if grid != null:
			for child: Node in grid.get_children():
				if child is Button and child.has_meta("tile") and not child.is_queued_for_deletion():
					out.append(child as Control)
		return out

	## More's menu names, each a row that opens its commands.
	func sections() -> Array[Control]:
		var out: Array[Control] = []
		if _list != null:
			for child: Node in _list.get_children():
				if child is Button and child.has_meta("section"):
					out.append(child)
		return out

