## Every dialog and panel over the model, on a phone or a tablet, sized and
## placed for a finger.
##
## The phone's layout and a tablet's (PhoneShell) were built in points, but
## what More opens was still the desktop's: Save as with its words at 7
## points and its buttons 17 points tall, Share's licence 14, Build
## together's Join 21 by 17, every one a box in the middle of the screen
## drawn for a mouse (dialogs255). So a person on a phone could build a
## model and not save it under a name, share it or change a setting.
##
## One rule for all of them, as Access is one rule for the keys: a dialog
## shown in the layout for a finger takes the layout's sizing. Its text
## grows from the desktop's units to points, the desktop's smallest (11)
## becoming Phone.LEAST_TEXT and nothing under it; every target a finger
## has is at least Phone.TARGET points each way, a list's rows and a menu's
## items too; its title bar and its close button likewise. Its own look and
## words stay as they are. It is placed for a finger: on a phone along the
## foot of the screen as wide as it is, as a sheet, or the whole screen for
## a panel that wants the room; on a tablet in the middle, as on a desktop.
## Either way above the on-screen keyboard while it is up, with the field
## being typed in scrolled into sight.
##
## Godot's own dialogs (a FileDialog and its questions) are found as they are
## made and sized each time they show; Main's panels over the model are
## placed by Main._inset, which hands them here. Nothing is made on a
## desktop, which keeps its dialogs to the pixel (desktop_same.mjs).
class_name TouchSizing
extends Node

## The desktop's smallest text, in its units: shown in points here it is
## Phone.LEAST_TEXT, and the rest grow with it.
const DESKTOP_LEAST := 11.0

## How far a tablet's dialog stands back from the screen's edges, in points.
const GUTTER := 16.0

## Main's panels over the model, placed here (place_panel).
const GROUP := &"touch_sized"

## The desktop's panels shown in the layout for a finger that are not
## dialogs (size_panel): sized, and left where they are.
const SIZED := &"touch_sized_only"

## A desktop panel a dialog holds for a finger (fingers): what comes into it
## later is sized as it comes.
const FINGERED := &"touch_fingered"
## Meta on a desktop panel a phone's sheet holds (fit_sheet): the sheet, whose
## width it is fitted to as it opens and as rows come into it; and that a fit
## is due once the frame's changes are in.
const SHEET := &"touch_sheet"
const SHEET_DUE := &"touch_sheet_due"
## Meta on a row of such a panel whose laying out is heard (_fit_sheet).
const SHEET_HEARD := &"touch_sheet_heard"

## What a control was on the desktop, and what it was given here.
const WAS := &"touch_was"

## This, for a dialog that lays itself out round the keyboard (MinifigDialog).
const SELF := &"touch_sizing"

## The point a menu was opened at, and whether by a finger (popup_beside).
const BESIDE := &"touch_beside"

## A menu held open by the finger whose hold opened it, that finger still
## down (chosen): what the menu's hide_on_item_selection was.
const HELD := &"touch_held"

## A dialog that gave up its title bar while typed in above the keyboard
## (_bare), had back once the keyboard goes.
const BARED := &"touch_bared"
## The words a bare dialog put away as well, still short of room (_bare):
## the Labels, shown again once the keyboard goes.
const HUSHED := &"touch_hushed"
## The field that took a hushed dialog's one question as its hint, given
## back its empty hint with the question.
const HINTED := &"touch_hinted"

## Every font size a control may have, by its theme's name for it.
const FONTS: Array[StringName] = [&"font_size", &"normal_font_size", &"bold_font_size",
	&"italics_font_size", &"bold_italics_font_size", &"mono_font_size",
	&"title_button_font_size", &"font_separator_size"]

## Laid out wide, for a tablet (Phone.wide).
var wide: bool = false

## The on-screen keyboard came up, went or changed its height ([member
## keyboard]): what holds the field typed in lays itself out above it again.
signal keyboard_moved

## The on-screen keyboard's height, in points (Phone.per_point: the
## browser's CSS pixels over Settings, Interface size): 0 while it is down.
var keyboard: float = 0.0

## The dialogs open now: Windows and Main's panels.
var _open: Array = []
var _look_at: int = 0

## The dialogs laid out again while a finger was down, placed once it lifts
## (_place).
var _after_lift: Array = []


func _ready() -> void:
	add_to_group(SELF)
	wide = Phone.wide()
	get_tree().node_added.connect(_on_added)
	get_viewport().size_changed.connect(_place_all, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_sized_again, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_scale_surfaces, CONNECT_DEFERRED)
	_scale_surfaces()
	_watch_all.call_deferred(get_tree().root)
	if OS.has_feature("web"):
		# The keyboard is told as the part of the window it covers: what the
		# visual viewport has lost from the bottom of the layout's.
		JavaScriptBridge.eval("""(function () {
			const vv = window.visualViewport; if (!vv) return;
			const tell = () => { window.brickworksKeyboardNow =
				Math.max(0, Math.round(window.innerHeight - vv.height - vv.offsetTop)); };
			vv.addEventListener('resize', tell); vv.addEventListener('scroll', tell); tell();
		})()""", true)
	set_process(true)


## The app's questions, sheets and toasts (BwDialog, BwToast) drawn by the
## point, as this sizes the app's own panels: a phone's browser has more
## units than points (735 across 390), and a dialog drawn in units there
## had 17-point buttons and 7-point words (questions, dialogs_flow at 390).
## Those up now are laid out again at the new scale.
## The scale is read where it is used (BwTheme.surface_scale_of): a browser
## tells the page's width only after the app's first frames.
func _scale_surfaces() -> void:
	BwTheme.surface_scale_of = _units_per_point
	BwTheme.surface_touch = true
	var was: float = BwTheme.surface_scale
	if absf(BwTheme.surface_scale_now() - was) < 0.001:
		return
	for dialog: BwDialog in BwDialog.open_now():
		dialog.refit()


func _units_per_point() -> float:
	return Phone.per_point(get_viewport()) if is_inside_tree() else 1.0


func _exit_tree() -> void:
	BwTheme.surface_scale_of = Callable()
	BwTheme.surface_scale = 1.0
	BwTheme.surface_touch = false


func _watch_all(node: Node) -> void:
	for child: Node in node.get_children(true):
		_on_added(child)
		_watch_all(child)


func _on_added(node: Node) -> void:
	var window := node as Window
	if window != null:
		if window != get_window() and not window.visibility_changed.is_connected(_window_shown):
			window.visibility_changed.connect(_window_shown.bind(window))
		return
	var control := node as Control
	if control == null:
		return
	# A row put into a dialog that is open (a list filled afresh): sized as
	# its dialog was, once whoever made it has set it up.
	var holder: Node = _dialog_of(control)
	if holder != null and (holder in _open or holder.is_in_group(SIZED)):
		_size_later.call_deferred(control)
	elif _in_fingered(control):
		# Put into a panel a dialog holds for a finger ([method fingers]):
		# the builder's swatches for the slot chosen, and its shelf's note,
		# came after the dialog was sized and stayed 17 points and 11
		# (rel-m405's dialogs_1024).
		_finger_later.call_deferred(control)
		# And in a phone's sheet, fitted across it again ([method fit_sheet]).
		var sheet_panel: Control = _sheet_panel_of(control)
		if sheet_panel != null:
			_fit_sheet_later(sheet_panel)


## Untyped until checked, as every argument handed on to a later frame or
## bound to a signal here: a row freed before its call came (a list filled
## afresh twice in a frame, its first rows freed at once) was put in a
## Control, and the engine said so in an error for every row
## (fingertools, APP_UX8 #10).
func _size_later(held: Variant) -> void:
	if not is_instance_valid(held):
		return
	var control: Control = held
	if control.is_inside_tree():
		size_tree(control)
		var holder: Node = _dialog_of(control)
		if holder in _open:
			_place_later(holder)


## The dialog [param control] is in: the Window it is drawn in, the panel
## of Main's it is under, or the BwDialog it is asked in; null for anything
## else.
func _dialog_of(control: Node) -> Node:
	var up: Node = control
	while up != null:
		if up is Window:
			return up if up != get_window() else null
		if up.is_in_group(GROUP) or up.is_in_group(SIZED):
			return up
		# The app's own question, a layer over the window (room, typing_in).
		if up is BwDialog:
			return up
		up = up.get_parent()
	return null


func _window_shown(held: Variant) -> void:
	if not is_instance_valid(held):
		return
	var window: Window = held
	if Tooltips.is_tooltip(window):
		return
	if not window.visible:
		_open.erase(window)
		window.remove_meta(&"touch_placed")
		window.remove_meta(BESIDE)
		return
	if window not in _open:
		_open.append(window)
	# What it holds growing while it is open: made to fit again (_grew).
	for child: Node in window.get_children(true):
		if child is Control and not child.has_meta(&"touch_grows"):
			child.set_meta(&"touch_grows", true)
			(child as Control).minimum_size_changed.connect(_grew.bind(window))
	window.set_meta(&"touch_relaid", 0)
	_size_window(window)
	size_tree(window)
	_place_later(window)


## One of Main's panels over the model (Main._inset): sized when it shows,
## and placed for a finger rather than in the middle at the desktop's size.
func place_panel(panel: Control, wants: Vector2) -> void:
	panel.set_meta(&"touch_wants", wants)
	if not panel.is_in_group(GROUP):
		panel.add_to_group(GROUP)
		panel.visibility_changed.connect(_panel_shown.bind(panel))
		panel.minimum_size_changed.connect(_grew.bind(panel))
		if panel.visible:
			_panel_shown(panel)
	_lay_panel(panel)


func _panel_shown(held: Variant) -> void:
	if not is_instance_valid(held):
		return
	var panel: Control = held
	if not panel.visible:
		_open.erase(panel)
		panel.remove_meta(&"touch_placed")
		return
	if panel not in _open:
		_open.append(panel)
	size_tree(panel)
	_place_later(panel)


## A panel of the desktop's that is not a dialog, shown in the layout for a
## finger (the model tree and the properties in their drawer): sized as a
## dialog is, placed where it is.
func size_panel(panel: Control) -> void:
	panel.add_to_group(SIZED)
	size_tree(panel)


## The points to the unit [method size_panel]'s panels were sized at.
var _sized_at: float = 0.0


## Those panels sized again where the window has other points to the unit
## (a browser's zoom, a phone turned, a check setting a browser's scale):
## sized once, at the scale the layout began in, the timeline's Lay out the
## page… was 26 points tall at a phone's (smalls2), and the drawer's rows
## with it. Each is sized from what it was on the desktop (WAS), so a
## second sizing is the first at the new scale.
func _sized_again() -> void:
	var k: float = Phone.per_point(get_viewport())
	if _sized_at <= 0.0 or absf(k - _sized_at) < 0.01 * k:
		return
	var began: int = Time.get_ticks_usec()
	_sized_at = k
	for panel: Node in get_tree().get_nodes_in_group(SIZED):
		if panel is Control and is_instance_valid(panel):
			_size_when_shown(panel as Control)
	# And the dialogs open across it, each sized as it was when it showed,
	# then placed again at its new size: a phone turned upright with Share
	# open kept its words and buttons in the units of its side, two thirds
	# of their points (phonesizes2, turn_probe).
	for held: Variant in _open.duplicate():
		if not is_instance_valid(held):
			_open.erase(held)
			continue
		if held is Window:
			_size_window(held as Window)
		size_tree(held as Node)
		_place_later(held as Node)
	FrameLaps.add(&"touch.sized_again", began)


## [param panel] sized at the points to the unit of the moment: now where it
## is shown, else as it is next shown. A phone's turn sized every panel it
## has, nearly all of them put away (the tools' panels, the timeline, the
## drawers), 737 controls and their words' sizes in the turn's frame, each
## new size told to its control (turnframe).
func _size_when_shown(panel: Control) -> void:
	if panel.is_visible_in_tree():
		panel.remove_meta(SIZE_OWED)
		size_tree(panel)
		return
	panel.set_meta(SIZE_OWED, true)
	if not panel.has_meta(SIZE_HEARD):
		panel.set_meta(SIZE_HEARD, true)
		panel.visibility_changed.connect(_shown_owed.bind(panel))


## Set on a panel put away when the points to the unit changed: sized as it
## is next shown ([method _size_when_shown]).
const SIZE_OWED := &"touch_size_owed"
## Set once its showing is listened to for that.
const SIZE_HEARD := &"touch_size_heard"


func _shown_owed(held: Variant) -> void:
	if not is_instance_valid(held):
		return
	var panel: Control = held
	if panel.has_meta(SIZE_OWED) and panel.is_visible_in_tree():
		panel.remove_meta(SIZE_OWED)
		size_tree(panel)


## One of those made to fit across the room it has, as a dialog is, or
## across [param across] where its rows would have it wider: the tools'
## column has the room the screen leaves it, whatever they want
## (Main._fit_tool_panel).
func fit_panel(panel: Control, across: float = -1.0, squeezed: bool = false, bars_counted: float = 0.0) -> void:
	if is_instance_valid(panel) and panel.is_visible_in_tree():
		var width: float = panel.size.x if across < 0.0 else across
		_wrap_words(panel, width)
		_flow_rows(panel, width, squeezed)
		_fit_pictures(panel, width)
		_fit_least(panel, width, bars_counted)


## [param panel] held inside [param across] units at a desk too: its long
## lines wrapped and no least width in it past [param across]. A tool's panel
## in the right column (uxfixK) was laid out for a column of 360 and more:
## its words' least of 320 held the 300-wide column wider. Its rows are not
## let flow here: moving a row's buttons into a flow as the column is lent
## entered them into the tree three times in a frame (probe_watch's layout
## loop); a row too wide for the column is made a flow where it is built.
static func fit_within(panel: Control, across: float) -> void:
	if not is_instance_valid(panel) or across <= 0.0:
		return
	_wrap_words(panel, across)
	_fit_least(panel, across)


## Nothing in [param root] held wider than [param across] by a least width
## it was given for more room: the room shrinks under a panel already sized
## when Settings, Interface size makes the window's units fewer. The
## assistant's drawer, 230 units across on a phone at 150%, was held 360
## wide by its panel's own 340 and its link to the Console's 332, its key
## field and Connect run off the screen (app_a11y, uifix). What scrolls
## sideways keeps its width, which is why it scrolls.
## [param bars_counted]: the room for lists' bars [param across] has already
## lost (a sheet's fit takes off its widest list's).
static func _fit_least(root: Control, across: float, bars_counted: float = 0.0) -> void:
	var all: Array[Node] = root.find_children("*", "Control", true, false)
	all.append(root)
	for found: Node in all:
		var control: Control = found
		if _scrolls_across(control, root):
			continue
		# Inside a list that scrolls down, less its bar's kept room and
		# gutter (BwScroll.taken): fitted to the whole width, a list's rows
		# and its bar's room held the panel that much wider (Motions lent to
		# the right column ran 14 past 1280, scrollgutter_probe).
		var room: float = across - maxf(_bar_room_above(control, root) - bars_counted, 0.0)
		if control.custom_minimum_size.x > room:
			control.custom_minimum_size.x = maxf(room, 0.0)
		_trim_words(control, room)


## What the lists that scroll down between [param control] and [param root]
## keep beside their rows for their bars (BwScroll.taken), units.
static func _bar_room_above(control: Control, root: Control) -> float:
	var room: float = 0.0
	var up: Node = control.get_parent()
	while up != null and up != root and up is Control:
		var scroll := up as ScrollContainer
		if scroll != null and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED \
				and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_SHOW_NEVER:
			room += BwScroll.taken(scroll)
		up = up.get_parent()
	return room


## Whether [param control] is in something under [param root] that scrolls
## sideways.
static func _scrolls_across(control: Control, root: Control) -> bool:
	var up: Node = control.get_parent()
	while up != null and up != root:
		var scroll := up as ScrollContainer
		if scroll != null and scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return true
		up = up.get_parent()
	return false


## The words beside a link made a fingertip tall, on the link's line. A link
## draws its words at the top of its box and a label in the middle of its
## row, so on a phone Share's "Publishing means you agree to the" sat a line
## under its "guidelines" (localbricks' pictures, 11-10). A label beside one
## draws from the top too, as the link does: the same line on a desktop,
## where the row is the words' own height.
static func _level_beside(link: LinkButton) -> void:
	var row := link.get_parent() as Container
	if row == null or row is VBoxContainer:
		return
	for child: Node in row.get_children():
		var label := child as Label
		if label != null:
			label.size_flags_vertical = Control.SIZE_FILL
			label.vertical_alignment = VERTICAL_ALIGNMENT_TOP


## A button's or a link's words too long for [param across] end in an
## ellipsis there: a parts list's rows ran 175 points off a phone, and a
## link has no second line to wrap onto.
static func _trim_words(control: Control, across: float) -> void:
	var button := control as Button
	if button != null and not button.clip_text and button.get_minimum_size().x > across:
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var link := control as LinkButton
	if link != null and link.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING \
			and link.get_minimum_size().x > across:
		link.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		link.size_flags_horizontal = Control.SIZE_FILL


## Every picture in [param root] wider than [param across] made as wide as
## it, its shape kept: Colour the hidden parts' two, 300 units each, held
## its panel wider than a tablet's room beside the model.
static func _fit_pictures(root: Node, across: float) -> void:
	for found: Node in root.find_children("*", "TextureRect", true, false):
		var picture: TextureRect = found
		if picture.custom_minimum_size.x > across:
			picture.custom_minimum_size *= across / picture.custom_minimum_size.x


## An open dialog whose lines changed while it was open, now wider than it
## was laid out: made to fit again, its lines wrapped and its rows let
## flow, as when it was placed (_narrower). Only placing did that, so a
## line that grew afterwards ran the dialog off the screen: Render's, told
## the picture's file once it was downloaded ("downloaded
## touch_430x_932_10532_again_render.png — 9 s.", 472 points with nowhere
## to break), took its choices and Close off a 430-point phone (fig257).
func _grew(held: Variant) -> void:
	if is_instance_valid(held) and held in _open and _wider_than_laid(held):
		_place_later(held)


## Whether [param dialog] wants more room across than it was laid out in.
static func _wider_than_laid(dialog: Node) -> bool:
	var window := dialog as Window
	if window != null:
		return window.get_contents_minimum_size().x > window.size.x + 0.5
	var panel := dialog as Control
	return panel.get_combined_minimum_size().x > panel.offset_right - panel.offset_left + 0.5


## [param dialog] laid out again for the room it has, once it has been laid
## out: what it holds wants another height (TogetherDialog's session).
func place_again(dialog: Node) -> void:
	if dialog in _open:
		_place_later(dialog)


## Placed once what was sized has been laid out: a container sorts its
## children at the end of the frame.
func _place_later(dialog: Node) -> void:
	if dialog == null:
		return
	if not dialog.has_meta(&"touch_placing"):
		dialog.set_meta(&"touch_placing", true)
		_place_after_layout.call_deferred(dialog)


func _place_after_layout(held: Variant) -> void:
	if not is_instance_valid(held):
		return
	await get_tree().process_frame
	if not is_instance_valid(held):
		return
	var dialog: Node = held
	dialog.remove_meta(&"touch_placing")
	_place(dialog)


func _place_all() -> void:
	# Untyped until checked: a window or a panel freed while it shows never
	# says it hid, so it stays listed, and putting it in a Node raised a
	# script error that left the rest unplaced (timelinefit's tablet).
	for held: Variant in _open.duplicate():
		if is_instance_valid(held):
			_place(held)
		else:
			_open.erase(held)


func _place(dialog: Node) -> void:
	# Never moved under a finger: one already placed waits for it to lift.
	# Pressing a dialog's button takes the keys from its field, so the
	# keyboard counts as gone from the press on, and Save as or Rename was
	# laid out again for the room without it while the finger was still
	# down: the finger lifted off a button that had moved away, the press
	# was let go, and nothing was saved or renamed (dialogs_1024 on m175;
	# Save as at 390, m174).
	if finger_down() and dialog.has_meta(&"touch_placed"):
		if dialog not in _after_lift:
			_after_lift.append(dialog)
		return
	if dialog is Window:
		_lay_window(dialog as Window)
	elif dialog is Control:
		_lay_panel(dialog as Control)
	dialog.set_meta(&"touch_placed", true)
	_show_focus(dialog)


## Whether a finger (or a mouse button) is down: what it pressed stays
## where it is until it lifts.
static func finger_down() -> bool:
	return Input.get_mouse_button_mask() != 0


func _process(_delta: float) -> void:
	# What waited for the finger is placed once it has lifted: the lift has
	# reached the button it pressed by now, as input comes before a frame.
	if not _after_lift.is_empty() and not finger_down():
		var waited: Array = _after_lift
		_after_lift = []
		for held: Variant in waited:
			if is_instance_valid(held) and held in _open:
				_place(held)
	# Asleep with nothing waiting for a finger and no field typed in (Wake):
	# a touch, a focus and the page's resize as the keyboard comes wake it.
	if _after_lift.is_empty() and keyboard == 0.0 and (not OS.has_feature("web") or typed_field() == null):
		Wake.rest(self)
	if not OS.has_feature("web") or Time.get_ticks_msec() < _look_at:
		return
	_look_at = Time.get_ticks_msec() + 250
	# Only while a field is being typed in: the keyboard is down otherwise,
	# whatever the visual viewport is doing (a pinch zooms it too).
	var now: float = 0.0
	if typed_field() != null:
		var told: Variant = JavaScriptBridge.eval("window.brickworksKeyboardNow || 0", true)
		# Told in CSS pixels and kept in the interface's points, which grow
		# with Settings, Interface size. Kept as told, a 336 px keyboard at
		# 130% took 437 px of a 390 x 844 screen, and Save on its side had
		# 117 px left of the 181 above the keyboard (phonewalk2).
		now = float(told) / ShellPrefs.interface_size() if told != null else 0.0
	if absf(now - keyboard) >= 1.0:
		keyboard_is(now)


## The keyboard [param points] tall now (0: down): the dialog typed in placed
## above it, and the sheets told (keyboard_moved).
func keyboard_is(points: float) -> void:
	keyboard = points
	_place_all()
	keyboard_moved.emit()


## The field being typed in anywhere in the layout for a finger: in an open
## dialog ([method typing]), else the one the window's focus is on, in a
## sheet, a panel or the bar. A field in the Parts sheet or the assistant's
## box was never asked for: the keyboard was read only for a dialog's, and
## on an iPhone SE the parts search sat under it as it was typed in
## (devicewalk, 2026-12-01).
func typed_field() -> Control:
	var field: Control = typing()
	if field != null:
		return field
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus != null and (focus is LineEdit or focus is TextEdit) and focus.is_visible_in_tree():
		return focus
	return null


## The keyboard's height over [param holder], in the window's units, while
## the field being typed in is inside it; 0 while the keyboard is down or
## the field is elsewhere. What lays itself out round the keyboard (a phone's
## sheet, PhoneShell.Sheet) asks this as it is placed.
func keyboard_over(holder: Node) -> float:
	if keyboard <= 0.0 or holder == null:
		return 0.0
	var field: Control = typed_field()
	if field == null or not holder.is_ancestor_of(field):
		return 0.0
	return keyboard * Phone.per_point(get_viewport())


## The field being typed in, in an open dialog, if there is one.
func typing() -> Control:
	# Untyped until checked, as in _place_all.
	for held: Variant in _open:
		if not is_instance_valid(held):
			continue
		var dialog: Node = held
		var view: Viewport = dialog as Window if dialog is Window else get_viewport()
		var focus: Control = view.gui_get_focus_owner()
		if focus == null or not (focus is LineEdit or focus is TextEdit):
			continue
		if dialog is Window or (dialog as Control).is_ancestor_of(focus):
			return focus
	# The app's own questions (BwDialog, a BwSheet on a phone) are a layer
	# over the window, never one of _open's: Save's name typed into one is
	# typed in a dialog all the same (phonewalk2).
	var typed: Control = get_viewport().gui_get_focus_owner()
	if typed != null and (typed is LineEdit or typed is TextEdit):
		for asked: BwDialog in BwDialog.open_now():
			if asked.is_ancestor_of(typed):
				return typed
	return null


## The room a dialog has, in the window's units: the screen above the
## keyboard, for the one being typed in ([param dialog], or any); the
## whole screen for one behind it, which waits for that one to go.
func room(dialog: Node = null) -> Rect2:
	var screen: Rect2 = get_viewport().get_visible_rect()
	if dialog != null and not typing_in(dialog):
		return screen
	var k: float = Phone.per_point(get_viewport())
	screen.size.y = maxf(screen.size.y - keyboard * k, screen.size.y * 0.3)
	return screen


## Whether the field being typed in is in [param dialog].
func typing_in(dialog: Node) -> bool:
	var field: Control = typing()
	return field != null and _dialog_of(field) == dialog


## The dialog the field being typed in is in, for the audit.
func typing_dialog() -> Node:
	var field: Control = typing()
	return _dialog_of(field) if field != null else null


## Everything in [param root] sized for a finger: its text at least
## Phone.LEAST_TEXT points, grown from the desktop's with it, and every
## target at least Phone.TARGET points each way. What each was is kept, so
## sizing it again (a turn, a list filled afresh) starts from the desktop's.
func size_tree(root: Node) -> void:
	var k: float = Phone.per_point(get_viewport())
	# What was sized, a panel or a dialog, at these points (_sized_again).
	if _sized_at <= 0.0:
		_sized_at = k
	var widest: float = room().size.x - 2.0 * k * GUTTER
	var walk: Array[Node] = [root]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		# A dialog's own dialog is sized when it shows.
		if node != root and node is Window:
			continue
		if node is Control:
			_size_one(node as Control, k, widest)
		walk.append_array(node.get_children(true))


func _size_one(control: Control, k: float, widest: float) -> void:
	# The notices strip is drawn for a finger already (Main._for_a_finger).
	if control.has_meta(&"for_a_finger"):
		return
	var was: Dictionary = control.get_meta(WAS, {})
	for item: StringName in FONTS:
		if not control.has_theme_font_size(item):
			continue
		var now: int = control.get_theme_font_size(item)
		var desktop: int = _desktop(was, item, now, control.has_theme_font_size_override(item))
		was[item] = [desktop, _text_size(desktop, k)]
		if int(was[item][1]) != now:
			control.add_theme_font_size_override(item, int(was[item][1]))
	var least: float = k * Phone.TARGET
	var own: Vector2 = control.custom_minimum_size
	var first: Vector2 = own
	if was.has(&"min") and own == (was[&"min"][1] as Vector2):
		first = was[&"min"][0]
	var wants: Vector2 = first
	if takes(control):
		wants = Vector2(maxf(first.x, least), maxf(first.y, least))
	_for_drags(control)
	# Nothing wider than the screen leaves it: a desktop field 480 across.
	wants.x = minf(wants.x, maxf(widest, least))
	was[&"min"] = [first, wants]
	if wants != own:
		control.custom_minimum_size = wants
	if control is LinkButton and wants.y > control.get_minimum_size().y:
		_level_beside(control as LinkButton)
	# A list's rows and a tree's, each a fingertip tall.
	if control is Tree or control is ItemList:
		var font: Font = control.get_theme_font("font")
		var row: float = font.get_height(control.get_theme_font_size("font_size")) if font != null else 0.0
		var spacing: int = control.get_theme_constant("v_separation")
		var sep_was: int = int(was[&"sep"][0]) if was.has(&"sep") and spacing == int(was[&"sep"][1]) else spacing
		var sep: int = maxi(sep_was, ceili(least - row) + 1)
		was[&"sep"] = [sep_was, sep]
		if sep != spacing:
			control.add_theme_constant_override("v_separation", sep)
	# A button's words, or a link's, too long for the screen end in an
	# ellipsis there.
	_trim_words(control, widest)
	# A line too long for the screen wraps there.
	var label := control as Label
	if label != null and label.autowrap_mode == TextServer.AUTOWRAP_OFF and not label.clip_text \
			and label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING \
			and label.get_minimum_size().x > widest:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = minf(widest, maxf(label.custom_minimum_size.x, widest * 0.6))
	control.set_meta(WAS, was)


## Whether a finger's press on [param control] may go on to the list round
## it: a target (takes), whose press is let go as the list moves, or what
## only shows something (a card's panel, a swatch, a picture, words, a line).
## Not what reads a press or a drag for itself, by its script or another's.
static func _lets_drags_by(control: Control) -> bool:
	if takes(control):
		return true
	if control.has_method(&"_gui_input") or control.has_method(&"_get_drag_data") \
			or not control.gui_input.get_connections().is_empty():
		return false
	return control is Panel or control is ColorRect or control is TextureRect \
		or control is NinePatchRect or control is Label or control is Separator \
		or control is ProgressBar or control.get_class() == "Control" \
		or control is Container and not (control is ScrollContainer or control is SplitContainer
			or control is TabContainer)


## A finger dragged over a list scrolls the list, wherever it came down: a
## row, a card, a swatch, a line between rows that stopped the drag left a
## list longer than the screen with no way down it from there. A row's
## press is let go as the list moves (BaseButton). What reads a press or a
## drag for itself keeps it (_lets_drags_by).
static func _for_drags(control: Control) -> void:
	if control.mouse_filter == Control.MOUSE_FILTER_STOP and _lets_drags_by(control) \
			and _scrolls_round(control):
		control.mouse_filter = Control.MOUSE_FILTER_PASS
	# A list's choice opens as the finger lifts, as a phone's does: opened as
	# it came down, a drag begun on one (Settings' Navigate like, the
	# assistant's model) opened it, and the list stayed where it was (uifix).
	if (control is OptionButton or control is MenuButton) and _scrolls_round(control):
		(control as BaseButton).action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE


## What a finger needs that a theme cannot give, for everything in [param
## root]: the app's own surfaces (BwDialog, BwSheet), drawn for a finger by
## their touch theme and so never sized here, ask for it as they open.
## Drags let through to what scrolls ([method _for_drags]): Share's form on
## a phone's sheet stopped at the first checkbox under the finger, the
## question box below it out of reach (sharesimple at webkit_390). And each
## link a fingertip tall, its words level with those beside it: a link
## draws no box for the theme to size, and About's, Share's and Account's
## were words 15 units tall (dialogs at 430 and 1024). In the surface's own
## units, which are points.
func for_a_finger(root: Node) -> void:
	var walk: Array[Node] = [root]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		walk.append_array(node.get_children())
		var control := node as Control
		if control == null:
			continue
		_for_drags(control)
		var link := control as LinkButton
		if link != null and link.custom_minimum_size.y < BwTokens.CONTROL_TOUCH:
			link.custom_minimum_size.y = BwTokens.CONTROL_TOUCH
			_level_beside(link)


## A desktop panel held in a dialog for a finger (BwPanel: Render, the parts
## list, the minifigure builder, Make a part, Settings, the Library…; a
## phone's sheet, or a tablet's dialog): everything a finger presses is a
## fingertip each way, and no words under Phone.LEAST_TEXT, as size_tree
## made the HUD's panels before they were dialogs. The dialog draws in
## points already, so type is only raised to the least, never scaled.
## Render's choices and the parts list's rows were 30 points tall in their
## sheets (uxaudit); on a tablet held sideways the builder's swatches were
## 17 points and its notes 11 (uxaudit2, dialogs_flow at 1024). What is put
## in it later is sized so as it comes ([method _on_added]).
func fingers(root: Node) -> void:
	root.add_to_group(FINGERED)
	_finger_tree(root)


## A desktop panel held in a phone's sheet (BwPanel) made to fit across it,
## as [method _lay_panel] made the HUD's panels fit the phone before they were
## dialogs: its long lines wrapped, its rows too wide let flow, nothing held
## wider by a least width (fit_panel). Only fingers was carried into the
## sheet, so every panel's rows stood at their desk width: My collection's
## What I own ran 300 points past a 390 phone, its file buttons, Rebrickable
## fields and loose parts' row off the sheet's edge (designreds, uxfixJ). And
## again as rows come into it while it is up (a set added, the part chosen),
## each made at its desk width ([method _on_added]).
func fit_sheet(panel: Control, sheet: BwSheet) -> void:
	panel.set_meta(SHEET, sheet)
	_fit_sheet_later(panel)


## Fitted once the frame's changes are in, however many rows came in it.
func _fit_sheet_later(panel: Control) -> void:
	if not panel.has_meta(SHEET_DUE):
		panel.set_meta(SHEET_DUE, true)
		_fit_sheet.call_deferred(panel)


## Untyped until checked, as [method _size_later] says why.
func _fit_sheet(held: Variant) -> void:
	if not is_instance_valid(held):
		return
	var panel: Control = held
	panel.remove_meta(SHEET_DUE)
	var sheet: Variant = panel.get_meta(SHEET, null)
	if not is_instance_valid(sheet) or not (sheet as BwSheet).is_shown() \
			or not (sheet as BwSheet).is_ancestor_of(panel):
		return
	var bars: float = _bar_room(panel)
	fit_panel(panel, (sheet as BwSheet).body_across() - bars, true, bars)
	# And again when a row is laid out anew: a button in it shown, words in it
	# changed (What I own's Build from my bricks once the collection is read),
	# which adds nothing for [method _on_added] to hear.
	for found: Node in panel.find_children("*", "HBoxContainer", true, false):
		var row: HBoxContainer = found
		if not row.has_meta(SHEET_HEARD):
			row.set_meta(SHEET_HEARD, true)
			row.sort_children.connect(_fit_sheet_later.bind(panel))


## What a list in [param panel] keeps beside its rows for its scroll bar: a
## list that scrolls down asks its rows' width and its bar's, so rows fitted
## to the whole sheet stood a bar past it. Settings › Sound and touch and
## Settings › AI in German at 150% on a 390 phone asked 232 units of a sheet's
## 228, and the sheet stood 4 past each side of the window (stickerai). Every
## such list's bar, shown or not, so the room never turns on its own height.
static func _bar_room(panel: Control) -> float:
	var most: float = 0.0
	for found: Node in panel.find_children("*", "ScrollContainer", true, false):
		var scroll: ScrollContainer = found
		if scroll.is_visible_in_tree() and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED \
				and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_SHOW_NEVER:
			# Its bar and gutter, whether shown or not (BwScroll keeps the
			# room), less the face's margin it reaches out into.
			var bar: float = scroll.get_v_scroll_bar().get_combined_minimum_size().x \
				+ float(scroll.get_theme_constant(&"scrollbar_h_separation"))
			most = maxf(most, maxf(bar - ((scroll as BwScroll).reach if scroll is BwScroll else 0.0), 0.0))
	return most


## The panel a sheet holds that [param control] is in ([method fit_sheet]),
## or null.
static func _sheet_panel_of(control: Node) -> Control:
	var up: Node = control.get_parent()
	while up != null and not up is Window:
		if up.has_meta(SHEET):
			return up as Control
		up = up.get_parent()
	return null


## Whether [param control] is in a panel [method fingers] sized.
static func _in_fingered(control: Node) -> bool:
	var up: Node = control.get_parent()
	while up != null and not up is Window:
		if up.is_in_group(FINGERED):
			return true
		up = up.get_parent()
	return false


## Untyped until checked, as [method _size_later] says why.
func _finger_later(held: Variant) -> void:
	if not is_instance_valid(held):
		return
	var control: Control = held
	if control.is_inside_tree():
		_finger_tree(control)


func _finger_tree(root: Node) -> void:
	var least: float = BwTokens.CONTROL_TOUCH
	var words: int = ceili(Phone.LEAST_TEXT)
	var walk: Array[Node] = [root]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		walk.append_array(node.get_children())
		var control := node as Control
		if control == null:
			continue
		if control.has_theme_font_size_override(&"font_size") \
				and control.get_theme_font_size(&"font_size") < words:
			control.add_theme_font_size_override(&"font_size", words)
		if not takes(control):
			continue
		var own: Vector2 = control.custom_minimum_size
		if own.x < least or own.y < least:
			control.custom_minimum_size = Vector2(maxf(own.x, least), maxf(own.y, least))


## Whether something round [param control] scrolls up and down, or slides
## sideways only (a row of chips).
static func _scrolls_round(control: Control) -> bool:
	var up: Node = control.get_parent()
	while up != null and not up is Window:
		var scroll := up as ScrollContainer
		if scroll != null and (scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
				or scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED):
			return true
		up = up.get_parent()
	return false


## What a font size was on the desktop: the one it has now, unless that is
## the one it was given here.
static func _desktop(was: Dictionary, item: StringName, now: int, overridden: bool) -> int:
	if was.has(item) and overridden and now == int(was[item][1]):
		return int(was[item][0])
	return now


## A desktop text size in units, for a finger: the desktop's smallest at
## Phone.LEAST_TEXT points, the rest in proportion, and none under it.
static func _text_size(desktop: int, k: float) -> int:
	return ceili(maxf(desktop * k * Phone.LEAST_TEXT / DESKTOP_LEAST, k * Phone.LEAST_TEXT))


## Meta on a menu: each item [method _trim] cut, by its index, [its own
## words, the words cut].
const TRIMMED := &"touch_trimmed"


## Each item of [param menu] still wider than [param across] at its least
## size cut with "…" to fit: a saved model's long name held File's Open 405
## wide on a phone 390 across, past its edge (uxaudit2). A row "name — what"
## (ModelStore.Entry.describe) keeps its "— what" and the name is cut, as a
## file list cuts a name; the whole words are its tooltip.
static func _trim(menu: PopupMenu, font: Font, size: int, across: float) -> void:
	var before: Dictionary = menu.get_meta(TRIMMED, {})
	var cut: Dictionary = {}
	for n: int in menu.item_count:
		var words: String = menu.get_item_text(n)
		# Cut again from its own words, never from a cut.
		if before.has(n) and words == str(before[n][1]):
			words = str(before[n][0])
		var icon: Texture2D = menu.get_item_icon(n)
		var room: float = across - (float(icon.get_width()) + 6.0 if icon != null else 0.0)
		if words.is_empty() or _wide(font, size, words) <= room:
			if words != menu.get_item_text(n):
				menu.set_item_text(n, words)
			continue
		var head: String = words
		var tail: String = ""
		var at: int = words.find(" — ")
		if at > 0 and _wide(font, size, "…" + words.substr(at)) <= room:
			head = words.substr(0, at)
			tail = words.substr(at)
		var low: int = 0
		var high: int = head.length()
		while low < high:
			var mid: int = (low + high + 1) / 2
			if _wide(font, size, head.left(mid).strip_edges(false, true) + "…" + tail) <= room:
				low = mid
			else:
				high = mid - 1
		var shown: String = head.left(low).strip_edges(false, true) + "…" + tail
		menu.set_item_text(n, shown)
		if menu.get_item_tooltip(n).is_empty():
			menu.set_item_tooltip(n, words)
		cut[n] = [words, shown]
	menu.set_meta(TRIMMED, cut)


## The items [method _trim] cut given their own words again, so a menu sized
## once more (a phone turned) is measured whole; an item its owner has set
## anew since is its owner's.
static func _untrim(menu: PopupMenu) -> void:
	var cut: Dictionary = menu.get_meta(TRIMMED, {})
	for n: int in cut:
		if n < menu.item_count and menu.get_item_text(n) == str(cut[n][1]):
			menu.set_item_text(n, str(cut[n][0]))
	menu.remove_meta(TRIMMED)


static func _wide(font: Font, size: int, words: String) -> float:
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## What a finger can press, as the audit counts it (Main._phone_audit).
static func takes(control: Control) -> bool:
	return control.mouse_filter != Control.MOUSE_FILTER_IGNORE and (
		control is BaseButton or control is LineEdit or control is TextEdit
		or control is Range and not control is ScrollBar and not control is ProgressBar)


## A Window's own: its title bar and close button a fingertip tall, its
## title in points; a menu's items a fingertip tall.
func _size_window(window: Window) -> void:
	var k: float = Phone.per_point(get_viewport())
	var least: int = ceili(k * Phone.TARGET)
	var was: Dictionary = window.get_meta(WAS, {})
	for item: StringName in [&"title_font_size", &"font_size", &"font_separator_size"]:
		if not window.has_theme_font_size(item):
			continue
		var now: int = window.get_theme_font_size(item)
		if now <= 0:
			now = window.get_theme_default_font_size()
		var desktop: int = _desktop(was, item, now, window.has_theme_font_size_override(item))
		was[item] = [desktop, _text_size(desktop, k)]
		window.add_theme_font_size_override(item, int(was[item][1]))
	var menu := window as PopupMenu
	if menu != null:
		# Its sides as the desktop's, in points: a phone has no room to spare
		# across for a menu of long items.
		menu.add_theme_constant_override("item_start_padding", ceili(k * 6.0))
		menu.add_theme_constant_override("item_end_padding", ceili(k * 6.0))
		# As big as the rest, or as big as lets its longest item across the
		# screen, and never under Phone.LEAST_TEXT: "From a file on this
		# computer (LDraw, Studio .io, LDD .lxf)…" ran 150 points off a phone.
		# The theme's own words and line, not the ones given here last time:
		# a line kept from the dark theme, a faint white, was drawn on the
		# light theme's white menu and not seen.
		menu.remove_theme_font_override("font")
		menu.remove_theme_stylebox_override(&"separator")
		var font: Font = menu.get_theme_font("font")
		var size: int = menu.get_theme_font_size("font_size")
		if font != null:
			_untrim(menu)
			var longest: float = 0.0
			for n: int in menu.item_count:
				longest = maxf(longest, font.get_string_size(menu.get_item_text(n),
					HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
			var across: float = room().size.x - k * 40.0
			if longest > across:
				size = maxi(ceili(k * Phone.LEAST_TEXT), floori(size * across / longest))
				menu.add_theme_font_size_override("font_size", size)
			_trim(menu, font, size, across)
		# Each row a fingertip tall, and the line between two groups as thin
		# as the desktop's: the engine puts v_separation round every item, a
		# separator's too, so a fingertip's worth of it made each line a
		# whole empty row on a phone (Open's, the app menu's under Save and
		# over Account…; the lead, loose410). The desktop's room round each
		# item, in points, and the rest of a fingertip as room above and
		# below a row's words, which a line has none of.
		var row: float = floorf(font.get_height(size)) if font != null else 0.0
		var gap: int = ceili(k * float(BwTheme.theme(BwTheme.dark, false).get_constant(&"v_separation",
			&"PopupMenu")))
		var pad: int = maxi(0, ceili((least - row - gap) / 2.0))
		menu.add_theme_constant_override("v_separation", gap)
		if font != null:
			menu.add_theme_font_override("font", _spaced(font, pad))
		# The line itself a point thick and the desktop's points in from the
		# edges: a unit thick, drawn at a phone's 0.53 pixels a unit, every
		# other line between groups fell between two pixels and was not drawn.
		var line := menu.get_theme_stylebox(&"separator") as StyleBoxLine
		if line != null:
			var thin := line.duplicate() as StyleBoxLine
			thin.thickness = maxi(line.thickness, roundi(line.thickness * k))
			thin.grow_begin = line.grow_begin * k
			thin.grow_end = line.grow_end * k
			menu.add_theme_stylebox_override(&"separator", thin)
	elif not window.borderless:
		# The desktop's close icons, kept the first time: sized again for a
		# turned phone's points from them, not from the square made of them
		# for the last (_sized_again).
		if not was.has(&"title"):
			was[&"title"] = {&"close": window.get_theme_icon(&"close"),
				&"close_pressed": window.get_theme_icon(&"close_pressed")}
		var desktop_icons: Dictionary = was[&"title"]
		window.add_theme_constant_override("title_height", least)
		# The close button's square, the × in its middle as big as the
		# title's words.
		for icon: StringName in [&"close", &"close_pressed"]:
			window.add_theme_icon_override(icon, _square(desktop_icons[icon], least,
				ceili(k * 16.0)))
		window.add_theme_constant_override("close_h_offset", least)
		window.add_theme_constant_override("close_v_offset", least)
		for item: StringName in [&"embedded_border", &"embedded_unfocused_border"]:
			var border: StyleBox = window.get_theme_stylebox(item)
			if border == null:
				continue
			var face: StyleBox = border.duplicate()
			if face is StyleBoxFlat:
				(face as StyleBoxFlat).expand_margin_top = least
			window.add_theme_stylebox_override(item, face)
	var dialog := window as AcceptDialog
	if dialog != null:
		# Its words wrap at the screen's width rather than run off it.
		dialog.dialog_autowrap = true
		# Its own buttons are sized by its theme, again at every layout of it
		# (the engine's _update_child_rects): a size given them is undone.
		for item: StringName in [&"buttons_min_width", &"buttons_min_height"]:
			dialog.add_theme_constant_override(item, maxi(least, dialog.get_theme_constant(item)))
	window.set_meta(WAS, was)


## A menu's words in [param words] with [param pad] units of room above and
## below their line: a row a fingertip tall where a line between groups,
## which has no words, takes none of it (_size_window).
static func _spaced(words: Font, pad: int) -> Font:
	if pad <= 0:
		return words
	var spaced := FontVariation.new()
	spaced.base_font = words
	spaced.spacing_top = pad
	spaced.spacing_bottom = pad
	return spaced


## [param icon] drawn [param inner] across in the middle of a clear square
## [param across] wide: what a finger presses is the square.
static func _square(icon: Texture2D, across: int, inner: int) -> Texture2D:
	if icon == null:
		return null
	var picture: Image = icon.get_image()
	if picture == null:
		return icon
	picture = picture.duplicate()
	if picture.is_compressed():
		picture.decompress()
	picture.convert(Image.FORMAT_RGBA8)
	picture.resize(inner, inner, Image.INTERPOLATE_LANCZOS)
	var square := Image.create(across, across, false, Image.FORMAT_RGBA8)
	square.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()),
		Vector2i((across - inner) / 2, (across - inner) / 2))
	return ImageTexture.create_from_image(square)


## Where a Window's frame reaches past its content: its title bar above,
## its border round the rest (left, top, right, bottom).
static func frame_of(window: Window) -> Array[float]:
	if window.borderless or window is Popup and not window is AcceptDialog:
		return [0.0, 0.0, 0.0, 0.0]
	var border := window.get_theme_stylebox("embedded_border") as StyleBoxFlat
	var title: float = float(window.get_theme_constant("title_height"))
	if border == null:
		return [0.0, title, 0.0, 0.0]
	return [border.expand_margin_left, maxf(border.expand_margin_top, title),
		border.expand_margin_right, border.expand_margin_bottom]


## A dialog wider than the screen made narrower, and laid out again: its
## long lines wrapped, and its rows of buttons let flow onto a second line
## ("Deleted “…” Undo"; the parts list's What do I need?, Save as CSV,
## BrickLink, Rebrickable and Done ran 300 points off a phone).
func _narrower(dialog: Node, across: float) -> void:
	var wrapped: bool = _wrap_words(dialog, across)
	if _flow_rows(dialog, across) or wrapped:
		_place_later(dialog)


## Every row in [param root] wider than [param across] let flow: its
## children moved into a flow inside it, which wraps them. The row stays,
## for whoever made it and keeps it.
static func _flow_rows(root: Node, across: float, squeezed: bool = false) -> bool:
	var flowed: bool = false
	var rows: Array[Node] = root.find_children("*", "HBoxContainer", true, false)
	rows.reverse()
	for found: Node in rows:
		var row: HBoxContainer = found
		if row.get_child_count() < 2 or row.get_child(0) is HFlowContainer or not row.get_parent() is Container:
			continue
		# A sheet's rows out of sight stay as they are: they are fitted as
		# they come into sight, when they sort ([method _fit_sheet]). Settings'
		# hidden key list, built at another width, was flowed row by row in
		# the frame its sheet opened, and a key moved in and out of the tree
		# three times in it (the settle guard's LAYOUT LOOP; 844 x 390 at 150%
		# in German, railsave).
		if squeezed and not row.is_visible_in_tree():
			continue
		if row.get_combined_minimum_size().x <= across and not (squeezed and _squeezes_words(row, across)):
			continue
		# Not a row with a grid in it: a grid that takes its columns from the
		# width it is given widened its flow's line, which gave it more, and
		# the Minifigure builder's grew without end.
		if not row.find_children("*", "GridContainer", true, false).is_empty():
			continue
		var flow := HFlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.alignment = row.alignment as FlowContainer.AlignmentMode
		flow.add_theme_constant_override("h_separation", row.get_theme_constant("separation"))
		flow.add_theme_constant_override("v_separation", row.get_theme_constant("separation"))
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var children: Array[Node] = row.get_children()
		row.add_child(flow)
		for child: Node in children:
			child.reparent(flow, false)
			# What stretched along the row has a share of a line instead: a
			# field stretched in a flow grew without end. A spacer that pushed
			# the row's last button to its end (My collection's Start over…)
			# has no end to push to in a flow: it takes no room there, where a
			# share of a line was an empty gap before its button.
			var control := child as Control
			if control != null and control.size_flags_horizontal & Control.SIZE_EXPAND \
					and control.get_class() == "Control" and control.get_script() == null \
					and control.get_child_count() == 0:
				control.size_flags_horizontal = Control.SIZE_FILL
				control.custom_minimum_size.x = 0.0
			elif control is Label and (control as Label).autowrap_mode != TextServer.AUTOWRAP_OFF \
					and control.size_flags_horizontal & Control.SIZE_EXPAND:
				# Words that wrap take most of a line and the rest of it: their
				# width sets only their height, so they never feed back.
				control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				control.custom_minimum_size.x = maxf(control.custom_minimum_size.x, across * 0.6)
			elif control != null and control.size_flags_horizontal & Control.SIZE_EXPAND:
				control.size_flags_horizontal = Control.SIZE_FILL
				control.custom_minimum_size.x = maxf(control.custom_minimum_size.x, across * 0.6)
		flowed = true
	return flowed


## Whether [param row] fits across [param across] only by squeezing a line of
## words that wraps into a column beside its buttons: My collection's "1 set
## and 23 loose pieces, 72 in all, kept with your account" ran down a 390
## sheet a word a line beside Build from my bricks and Where it's kept…. Such a
## row flows, the words taking a line and the buttons the next.
static func _squeezes_words(row: HBoxContainer, across: float) -> bool:
	var others: float = 0.0
	var words: Label = null
	for child: Node in row.get_children():
		var control := child as Control
		if control == null or not control.visible:
			continue
		var label := control as Label
		if label != null and label.autowrap_mode != TextServer.AUTOWRAP_OFF and words == null:
			words = label
		else:
			others += control.get_combined_minimum_size().x
	if words == null or others <= 0.0:
		return false
	var font: Font = words.get_theme_font(&"font")
	var natural: float = font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		words.get_theme_font_size(&"font_size")).x if font != null else 0.0
	var room: float = across - others
	return room < across * 0.6 and natural > room


## Every line in [param root] too wide for [param across] wrapped: one
## wider than it, or one whose row of buttons is, which then takes the room
## its row leaves it. One that wraps already is held to [param across]
## too: Colour the hidden parts' words, wrapped at two pictures' width,
## held its panel 650 points wide on a 1024-point tablet.
static func _wrap_words(root: Node, across: float) -> bool:
	var wrapped: bool = false
	for found: Node in root.find_children("*", "Label", true, false):
		var label: Label = found
		if label.clip_text or not label.is_visible_in_tree():
			continue
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
			if label.custom_minimum_size.x > across:
				label.custom_minimum_size.x = across
				wrapped = true
			continue
		var row := label.get_parent() as HBoxContainer
		var in_row: bool = row != null and row.get_combined_minimum_size().x > across \
			and label.get_minimum_size().x > across * 0.3
		if label.get_minimum_size().x <= across and not in_row:
			continue
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# A row, or a row that flows, lays a label at its least width, and a
		# wrapped label's is one letter: My collection's hint under Loose
		# parts ran down a 768 x 1024 tablet a letter a line. There it keeps
		# a share of the width and takes what its row leaves it.
		var shares: bool = in_row or label.get_parent() is FlowContainer
		if shares:
			label.size_flags_horizontal |= Control.SIZE_EXPAND
		label.custom_minimum_size.x = across * 0.3 if shares else minf(label.custom_minimum_size.x, across)
		wrapped = true
	return wrapped


## [param menu] opened beside [param at], a point in the window it shows in
## (a right click's, a finger's hold), never over it: a pointer's at the
## menu's corner, the menu down and to the right of it, or up or to the left
## where the window has no room there; a finger's above it, the hand being
## under the finger, half a fingertip away where there is room and no nearer
## than [constant NEAREST], else below it. On a phone or a tablet the menu
## is sized for a finger as it shows (_size_window), and placed by the same
## rule at the size it then has (_lay_window): placed once from the
## desktop's size, the model tree's menu grew down over the finger that held
## its row (se3check: on a phone placed 52 units tall above the finger, it
## was 174 tall once sized, and the finger under it). A menu a finger's hold
## opens is chosen from by a tap: the hold's own lift chooses nothing
## (chosen).
static func popup_beside(menu: Popup, at: Vector2, by_finger: bool) -> void:
	menu.set_meta(BESIDE, [at, by_finger])
	menu.reset_size()
	var view: Viewport = menu.get_parent().get_viewport()
	# Only placed here: how tall a long menu may be is the menu's own.
	menu.position = Vector2i(beside(Vector2(menu.size), at, by_finger, view.get_visible_rect(),
		Phone.per_point(view)).position.round())
	menu.popup()
	var items := menu as PopupMenu
	if by_finger and items != null and finger_down():
		_held_open(items)


## How near a menu comes to the finger that held it open, in points, where
## it has no room to stand further off above it.
const NEAREST := 8.0


## Where a menu of [param size] goes beside [param at] in [param space], and
## how big it is there (popup_beside), [param per_point] units to a point.
## Never over the point while either side has room for it; one taller than
## both sides of a finger takes the bigger side, at its height, and scrolls.
static func beside(size: Vector2, at: Vector2, by_finger: bool, space: Rect2, per_point: float) -> Rect2:
	size = size.min(space.size)
	var place: Vector2 = at
	if by_finger:
		var gap: float = Phone.TARGET * 0.5 * per_point
		var near: float = NEAREST * per_point
		var above: float = at.y - near - space.position.y
		var below: float = space.end.y - at.y - near
		if size.y <= above:
			place.y = maxf(at.y - gap - size.y, space.position.y)
		elif size.y <= below:
			place.y = minf(at.y + gap, space.end.y - size.y)
		elif above >= below:
			size.y = maxf(above, 0.0)
			place.y = space.position.y
		else:
			size.y = maxf(below, 0.0)
			place.y = at.y + near
	else:
		# Turned back where it has no room on and has room back; slid in by
		# the clamp where it has room on neither.
		if at.x + size.x > space.end.x and at.x - size.x >= space.position.x:
			place.x = at.x - size.x
		if at.y + size.y > space.end.y and at.y - size.y >= space.position.y:
			place.y = at.y - size.y
	place.x = clampf(place.x, space.position.x, maxf(space.position.x, space.end.x - size.x))
	place.y = clampf(place.y, space.position.y, maxf(space.position.y, space.end.y - size.y))
	return Rect2(place, size)


## Whether the item of [param menu] pressed just now was chosen, and not the
## finger that held it open lifting off it: what a menu opened by a hold
## (popup_beside) asks first, doing nothing when it was not. Godot's menu
## chooses the item a button still down from its opening is let go over,
## 400 ms on, as a mouse's right button is pressed, dragged and let go; a
## finger held on a row near the top of a phone has its menu below it, and
## the finger that held the row and slid down onto the menu chose its first
## item as it lifted and exported a file (se3touch, subexport4). Chosen from
## by a tap, as a phone's menu is, or by the keyboard.
static func chosen(menu: PopupMenu) -> bool:
	return not menu.has_meta(HELD)


## [param menu] held open by the finger still down: what it lets go over
## chooses nothing, and leaves the menu open, until a press comes to the
## menu (a tap on it, a key, a pad's button) or it is put away. Let go by a
## tap alone, a menu held and lifted and then chosen from by the keyboard
## (Down, Enter) did nothing (se4check).
static func _held_open(menu: PopupMenu) -> void:
	if not menu.has_meta(HELD):
		menu.set_meta(HELD, menu.hide_on_item_selection)
	menu.hide_on_item_selection = false
	if menu.has_meta(&"touch_held_watched"):
		return
	menu.set_meta(&"touch_held_watched", true)
	menu.window_input.connect(func(event: InputEvent) -> void:
		if event.is_pressed() and not event.is_echo():
			_let_go(menu))
	menu.popup_hide.connect(func() -> void: _let_go(menu))


static func _let_go(menu: PopupMenu) -> void:
	if menu.has_meta(HELD):
		menu.hide_on_item_selection = bool(menu.get_meta(HELD))
		menu.remove_meta(HELD)


## Typed in above the keyboard on a phone with too little room there for all
## of it, a dialog with a Cancel of its own gives up its title bar, as a
## phone's alert over the keyboard keeps to its field and its buttons; it
## has it back as the keyboard goes. On its side (181 points over a 209
## point keyboard) Save's title and its close stood above the screen's top
## (phonewalk2, 2 of 2).
func _bare(window: Window, space: Rect2, k: float) -> void:
	var bared: bool = window.has_meta(BARED)
	if window.borderless and not bared:
		return
	var dialog := window as ConfirmationDialog
	var cancel: Button = dialog.get_cancel_button() if dialog != null else null
	var wants: bool = not wide and keyboard > 0.0 and cancel != null and cancel.visible \
		and typing_in(window)
	# Bare already: kept so while it is typed in, or it is laid out again
	# with its title, and has no room, and goes bare again, every frame.
	if wants and not bared:
		var frame: Array[float] = frame_of(window)
		wants = window.get_contents_minimum_size().y + frame[1] + frame[3] > space.size.y - k * 8.0
	if wants != bared:
		if wants:
			window.set_meta(BARED, true)
		else:
			window.remove_meta(BARED)
		window.borderless = wants
	# Bare and still taller than the room, its words go too, as an alert's
	# message scrolls away above its field: they were read before its field
	# was tapped. Kept away while it is typed in, as the title is. At 130%
	# on its side Save's question stood 27 points above the screen's top
	# with its title gone (phonewalk2_probe).
	var hushed: bool = window.has_meta(HUSHED)
	var hush: bool = wants and (hushed or window.get_contents_minimum_size().y > space.size.y - k * 8.0)
	if hush == hushed:
		return
	if hush:
		var words: Array[Label] = []
		for label: Label in _words_of(window):
			if label.visible:
				label.visible = false
				words.append(label)
		window.set_meta(HUSHED, words)
		# One question put away, an empty field with no hint of its own says
		# it as its hint, as an alert's field does: Save's empty field stood
		# with nothing to say what it was for (phonewalk2's walk, 130% on
		# its side).
		var field := typing() as LineEdit
		if field != null and words.size() == 1 and field.placeholder_text.is_empty():
			field.placeholder_text = words[0].text
			window.set_meta(HINTED, field)
	else:
		for label: Variant in window.get_meta(HUSHED):
			if is_instance_valid(label):
				(label as Label).visible = true
		window.remove_meta(HUSHED)
		if window.has_meta(HINTED):
			var hinted: Variant = window.get_meta(HINTED)
			if is_instance_valid(hinted):
				(hinted as LineEdit).placeholder_text = ""
			window.remove_meta(HINTED)


## The words [param window] says: its own text and every Label in what it
## holds, never its buttons' row.
static func _words_of(window: Window) -> Array[Label]:
	var found: Array[Label] = []
	var dialog := window as AcceptDialog
	if dialog != null and not dialog.dialog_text.is_empty():
		found.append(dialog.get_label())
	# Not internal children: the buttons' row is one.
	var under: Array[Node] = window.get_children()
	while not under.is_empty():
		var node: Node = under.pop_back()
		if node is Label:
			found.append(node as Label)
		under.append_array(node.get_children())
	return found


## A Window placed for a finger: on a phone along the foot, as wide as the
## screen; on a tablet in the middle. Above the keyboard either way, and
## never taller than the room there.
func _lay_window(window: Window) -> void:
	if not window.visible:
		return
	var space: Rect2 = room(window)
	var k: float = Phone.per_point(get_viewport())
	_bare(window, space, k)
	var frame: Array[float] = frame_of(window)
	var menu: bool = window is Popup and not window is AcceptDialog
	var size: Vector2 = Vector2(window.size)
	var least: Vector2 = Vector2(window.get_contents_minimum_size())
	# A menu is placed by its face, the panel it draws, never by its window,
	# which reaches past the face by the room for its shadow (BwMenu.shade_of):
	# placed and kept on the screen by the window, a menu stood 28 units right
	# of and 14 below what opened it, and a shadow's width in from the
	# screen's edge (polish5, loose410). Its shadow may fall off the screen.
	var shade: Array[float] = BwMenu.shade_of(window)
	var lip := Vector2(shade[0], shade[1])
	var round_face := Vector2(shade[0] + shade[2], shade[1] + shade[3])
	# A menu's widest row still wider than the room, its paddings, gutters
	# and frame now known: cut by as much again (_trim). Its words alone
	# were measured as it showed, and File's Open with a long saved name
	# stood 757 across in a 720 window (phonefix_probe).
	var items := window as PopupMenu
	var over: float = least.x - round_face.x - (space.size.x - k * 16.0)
	if items != null and over > 0.0:
		var font: Font = items.get_theme_font("font")
		var font_size: int = items.get_theme_font_size("font_size")
		if font != null:
			var widest: float = 0.0
			for n: int in items.item_count:
				widest = maxf(widest, _wide(font, font_size, items.get_item_text(n)))
			_trim(items, font, font_size, widest - over)
			least = Vector2(window.get_contents_minimum_size())
	if menu:
		var face: Vector2 = size.max(least) - round_face
		# One opened at a point stays beside it at the size it has now.
		# has_meta first: get_meta's null default is no default, and every
		# menu opened by no point said so in an error (sizes_probe).
		var beside_at: Variant = window.get_meta(BESIDE) if window.has_meta(BESIDE) else null
		if beside_at is Array:
			var placed: Rect2 = beside(face, beside_at[0], beside_at[1], space, k)
			window.size = Vector2i((placed.size + round_face).round())
			window.position = Vector2i((placed.position - lip).round())
			return
		# A menu drops from what opened it: only kept on the screen.
		face = face.min(space.size)
		var at: Vector2 = Vector2(window.position) + lip
		at.x = clampf(at.x, space.position.x, maxf(space.position.x, space.end.x - face.x))
		at.y = clampf(at.y, space.position.y, maxf(space.position.y, space.end.y - face.y))
		window.size = Vector2i((face + round_face).round())
		window.position = Vector2i((at - lip).round())
		return
	var gap: float = k * (GUTTER if wide else 0.0)
	var most: Vector2 = Vector2(space.size.x - frame[0] - frame[2] - gap * 2.0,
		space.size.y - frame[1] - frame[3] - gap * 2.0 - (0.0 if wide else k * 8.0))
	# A row wider than the screen ("Deleted “…” Undo"): its words wrap, and
	# it is laid out again.
	if not wide:
		# Its rows inside its own margins.
		_narrower(window, most.x - k * 24.0)
	if not wide:
		size.x = most.x
	size = Vector2(clampf(maxf(size.x, least.x), 0.0, most.x), clampf(least.y, 0.0, most.y))
	var was: Vector2i = window.size
	window.size = Vector2i(size.round())
	size = Vector2(window.size)
	# Its words wrapped at the new width are as tall as that width makes
	# them only once laid out at it: placed again then, or a Delete's
	# question two lines tall left its buttons below the window.
	var again: int = int(window.get_meta(&"touch_relaid", 0))
	if window.size != was and again < 3:
		window.set_meta(&"touch_relaid", again + 1)
		_place_later(window)
	var place: Vector2
	if wide:
		place = space.position + Vector2(frame[0], frame[1]) + (Vector2(most.x, most.y) - size) * 0.5 \
			+ Vector2(gap, gap)
	else:
		place = Vector2(space.position.x + frame[0], space.end.y - frame[3] - size.y)
	window.position = Vector2i(place.round())


## One of Main's panels placed for a finger: on a phone the whole screen
## above the keyboard; on a tablet in the middle at the size it asks for,
## or as much as there is room for.
func _lay_panel(panel: Control) -> void:
	var space: Rect2 = room(panel)
	var k: float = Phone.per_point(get_viewport())
	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.anchor_right = 0.0
	panel.anchor_bottom = 0.0
	var wants: Vector2 = panel.get_meta(&"touch_wants", Vector2(520, 720))
	var gap: float = k * GUTTER
	if not wide:
		if panel.visible:
			_narrower(panel, space.size.x - k * 2.0 * GUTTER)
		panel.offset_left = space.position.x
		panel.offset_top = space.position.y
		panel.offset_right = space.end.x
		panel.offset_bottom = space.end.y
		return
	if panel.visible:
		_narrower(panel, space.size.x - gap * 4.0)
	var least: Vector2 = panel.get_combined_minimum_size()
	var size := Vector2(minf(maxf(wants.x, least.x), space.size.x - gap * 2.0),
		minf(wants.y, space.size.y - gap * 2.0))
	var at: Vector2 = space.position + (space.size - size) * 0.5
	panel.offset_left = at.x
	panel.offset_top = at.y
	panel.offset_right = at.x + size.x
	panel.offset_bottom = at.y + size.y


## The field being typed in kept in sight above the keyboard: scrolled to in
## whatever scrolls round it, once that is laid out in the room it was just
## given. At once, the scroll was measured as tall as it was before the
## keyboard came up, and a field low in it was left under the keyboard.
func _show_focus(dialog: Node) -> void:
	var field: Control = typing()
	if field == null or _dialog_of(field) != dialog:
		return
	var up: Node = field.get_parent()
	while up != null and up != dialog:
		if up is ScrollContainer:
			LaidOut.into_view(up as ScrollContainer, field)
		up = up.get_parent()
