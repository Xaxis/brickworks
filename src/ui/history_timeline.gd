## The History: every change to the model in front on one line, to scrub
## through like a video of the build (docs/NEXTGEN.md, point 3).
##
## It hangs from the app bar's Undo and Redo like a menu (a BwPopover; on a
## phone a BwSheet that leaves the model in view): opened by holding either
## arrow or clicking it with the right button (HoldOpens), by the chevron
## beside them, by Edit › History and its key, and in Simple by holding its
## Undo. At its top a scrubber, one tick a step; under it the steps, oldest
## first, each in the words Undo says it in ("placed Brick 2 x 4"), who made
## it (you, or an assistant's session: Builder.BY) and when. The point the
## model stands at is marked; the steps after it are dimmed, as what Redo
## brings back, and a new change replaces them as it always has.
##
## Dragging the scrubber moves the model through its history under the hand,
## a step at a time; a click on a row or a tick jumps there; the arrow keys
## step, Home and End go to either end. Escape, a click beside it, or another
## model brought to the front put it away, the model left where it was
## scrubbed to. It moves the model only by the Builder's own undo(), redo()
## and undo_steps(), so every point is exactly what pressing Undo and Redo
## that many times gives, and a jump of many steps is drawn once (the
## world's rebuilds held through it).
##
## It reads the history of the document in front (DocumentManager
## .active_doc), never one kept from before.
class_name HistoryTimeline
extends VBoxContainer

## Wide on a desk, as a menu is at least 300.
const WIDE := 360.0
## Rows shown before the list scrolls: on a desk, and under a phone's thumb
## with the model above in view.
const ROWS_SHOWN := 10
const ROWS_SHOWN_PHONE := 4
## The pictures by what a step did (BwLineIcons).
const ICONS: Dictionary = {"place": "boxes", "remove": "trash", "paint": "paint", "move": "move",
	"turn": "rotate", "change": "sliders"}

## The one open, if one is.
static var _shown: HistoryTimeline = null

## Main.
var app: Node
## The model it was opened on: another brought to the front closes it.
var doc: ModelDocument
## A finger's rows (a phone, or the touch layout).
var touch: bool = false
## What it is shown in: a BwPopover, or the BwDialog (BwSheet) on a phone.
var surface: Node = null

## The steps, oldest first (Builder.timeline), and how many of them are done.
var entries: Array[Dictionary] = []
var depth: int = 0
## What the history was when [member entries] were read: [done, to redo].
var _known: Array = [-1, -1]
## The point when it opened, to say how far it moved as it closes.
var _opened_at: int = 0
## Whether the model was changed by it and the app not yet told
## (Main._on_model_edited): told when a drag ends, once a frame otherwise.
var _owed: bool = false
var dragging: bool = false
## What the last jump cost, microseconds, and how many steps it went: the
## probe's.
var last_jump_us: int = 0
var last_jump_steps: int = 0

var _count: Label
var _scrubber: Scrubber
var _rows: Rows
var _scroll: ScrollContainer


## The History by [param anchor] (a popover; a sheet on a phone), for the
## model in front of [param app]; put away instead when it is open already.
## Null when it is not opened: put away, or Build together keeping each
## person's own undo (said on the status line).
static func toggle(app: Node, anchor: Control) -> HistoryTimeline:
	if is_instance_valid(_shown):
		_shown.close()
		return null
	return open(app, anchor)


static func open(app: Node, anchor: Control) -> HistoryTimeline:
	if is_instance_valid(_shown):
		return _shown
	var verbs: EditVerbs = app.get("_verbs")
	if verbs != null and verbs._together_here():
		verbs.say.call("in Build together, Undo takes back your own steps: the History is for a model of your own")
		return null
	var made := HistoryTimeline.new()
	made.app = app
	made.doc = DocumentManager.active_doc(app)
	var window: float = anchor.get_viewport().get_visible_rect().size.x / BwTheme.surface_scale_now()
	var phone: bool = BwTheme.narrow(window)
	made.touch = phone or BwTheme.touch or BwTheme.surface_touch
	made._build(phone)
	_shown = made
	# Its title in English, as every control is given its words: drawn in the
	# language chosen by the label itself (Language).
	if phone:
		var sheet: BwDialog = BwDialog.create(app, "History", "", "", "")
		sheet.dim = false
		sheet.body().add_child(made)
		sheet.answered.connect(func(_result: BwDialog.Result) -> void: made._closed())
		made.surface = sheet
		sheet.ask()
	else:
		var popover: BwPopover = BwPopover.open_at(anchor, made, "History")
		popover.closed.connect(made._closed)
		made.surface = popover
	return made


## The one open, or null.
static func shown() -> HistoryTimeline:
	return _shown if is_instance_valid(_shown) else null


func builder() -> Builder:
	return doc.builder if doc != null else null


func _build(phone: bool) -> void:
	name = "history_timeline"
	theme_type_variation = &"PopoverColumn"
	custom_minimum_size.x = 0.0 if phone else WIDE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Its title and where the model stands, "12 of 30". On a phone the sheet
	# has the title in its own row.
	var head := HBoxContainer.new()
	head.name = "history_head"
	add_child(head)
	if not phone:
		var title := Label.new()
		title.text = "History"
		title.theme_type_variation = &"PanelTitle"
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
	_count = Label.new()
	_count.name = "history_count"
	_count.theme_type_variation = &"FieldHelp"
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL if phone else Control.SIZE_SHRINK_END
	head.add_child(_count)
	_scrubber = Scrubber.new()
	_scrubber.name = "history_scrubber"
	_scrubber.timeline = self
	_scrubber.custom_minimum_size.y = 44.0 if touch else 34.0
	add_child(_scrubber)
	_scroll = ScrollContainer.new()
	_scroll.name = "history_scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)
	_rows = Rows.new()
	_rows.name = "history_rows"
	_rows.timeline = self
	_rows.row = BwTokens.CONTROL_TOUCH if touch else 30.0
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _rows.queue_redraw())
	_read()
	_opened_at = depth
	_scroll.custom_minimum_size.y = _rows.row * mini(entries.size() + 1,
		ROWS_SHOWN_PHONE if phone else ROWS_SHOWN) + (Rows.CAPTION if not entries.is_empty() else 0.0)
	_follow.call_deferred()


func _ready() -> void:
	var docs: DocumentManager = app.get("_docs")
	if docs != null:
		docs.active_changed.connect(_front_changed)


## Another model brought to the front: this one's History put away.
func _front_changed(_view: DocView, _was: DocView) -> void:
	close()


## The steps read again from the model in front, as they stand now.
func _read() -> void:
	var b: Builder = builder()
	if b == null:
		return
	entries = b.timeline()
	depth = b.history_depth()
	_known = [depth, b._redo.size()]
	_said()
	if _rows != null:
		_rows.fit()


## Anything that moved the history but this (Ctrl+Z, a new change, a
## session's step) read again; another model in front puts it away.
func _process(_delta: float) -> void:
	# The popover is the window's, not the app's: with the app gone (a
	# check's window taken down under it) it has nothing to read.
	if not is_instance_valid(app) or not app.is_inside_tree() \
			or DocumentManager.active_doc(app) != doc:
		close()
		return
	var b: Builder = builder()
	if b == null:
		return
	if [b.history_depth(), b._redo.size()] != _known:
		_read()
		_scrubber.queue_redraw()
		_follow.call_deferred()
	if _owed and not dragging:
		_tell()


## Go to [param point]: that many steps done, the rest to redo. Undo and
## Redo by the Builder's own hands, the world drawn once at the end.
func go_to(point: int) -> void:
	var b: Builder = builder()
	if b == null:
		return
	point = clampi(point, 0, entries.size())
	var now: int = b.history_depth()
	if point == now:
		return
	var started: int = Time.get_ticks_usec()
	# What is in hand is put back first, as Escape does: the person's Undo
	# would otherwise take that back before any step (Builder.lift_newest).
	if b.holds_anything():
		var verbs: EditVerbs = app.get("_verbs")
		if b.is_carrying() and verbs != null:
			verbs.put_away_unsaid()
		if b.holds_anything():
			b.drop_figure()
			b.put_hand_back()
	var world: BrickWorld = doc.world
	world.hold_drawing()
	if point < now:
		b.undo_steps(now - point)
	else:
		for _n: int in point - now:
			if not b.redo():
				break
	world.release_drawing()
	last_jump_steps = absi(b.history_depth() - now)
	depth = b.history_depth()
	_known = [depth, b._redo.size()]
	_owed = true
	if not dragging:
		_tell()
	last_jump_us = Time.get_ticks_usec() - started
	_said()
	_rows.fit()
	_scrubber.queue_redraw()
	_follow.call_deferred()


## The app told the model changed (Main._on_model_edited): the panels, the
## saved state, the steps.
func _tell() -> void:
	_owed = false
	var verbs: EditVerbs = app.get("_verbs") if is_instance_valid(app) else null
	if verbs != null:
		verbs.edited.call()
		verbs.aim_again.call()


## Its count and what a screen reader hears of where it stands.
func _said() -> void:
	if _count == null:
		return
	var total: int = entries.size()
	_count.text = "No changes yet" if total == 0 else "%d of %d" % [depth, total]
	_scrubber.accessibility_name = "History"
	_scrubber.accessibility_description = _count.text + (": " + str(entries[depth - 1]["words"])
		if depth > 0 and depth <= total else "")


## The point's row scrolled into view.
func _follow() -> void:
	if _scroll == null or not is_inside_tree():
		return
	# In the middle of the list, the steps before it and after it in sight
	# either side, as a video's scrubber keeps its frame: at the top, a
	# step back meant nothing above it to see.
	# On a row's top edge, so no row shows cut in half above the rest.
	var top: float = _rows.row_top(depth)
	var view: float = _scroll.size.y if _scroll.size.y > 0.0 else _scroll.custom_minimum_size.y
	var want: float = top + (_rows.row + Rows.CAPTION) * 0.5 - view * 0.5
	var first: int = clampi(ceili(want / _rows.row), 0, depth)
	_scroll.scroll_vertical = int(_rows.row_top(first)) if want > 0.0 else 0


## Put away: the model stays where it was scrubbed to.
func close() -> void:
	if surface is BwPopover:
		(surface as BwPopover).close()
	elif surface is BwDialog:
		(surface as BwDialog).close(BwDialog.Result.DISMISSED)
	else:
		_closed()


func _closed() -> void:
	if _shown == self:
		_shown = null
	dragging = false
	if _owed:
		_tell()
	set_process(false)
	var moved: int = depth - _opened_at
	var verbs: EditVerbs = app.get("_verbs") if is_instance_valid(app) else null
	# The status line says how far it went, and Redo's key; a phone's has no
	# status line, and its words would float over the model as a toast.
	if surface is BwDialog:
		return
	if verbs != null and moved < 0:
		verbs.say.call(Keymap.filled(Language.count(-moved, "went back %d step — {redo|goes forward again}",
			"went back %d steps — {redo|goes forward again}")) % -moved)
	elif verbs != null and moved > 0:
		verbs.say.call(Language.count(moved, "went forward %d step", "went forward %d steps") % moved)


## The words of what [param who] is: you, or an assistant's session.
static func who_words(who: String) -> String:
	if who.is_empty():
		return "You"
	if who == "together":
		return "Build together"
	return "Assistant"


## When, in the bell's few words ("Just now", "4 min ago"), "" unknown.
static func when_words(kept_ms: int) -> String:
	return Notices._ago(kept_ms) if kept_ms >= 0 else ""


## A step's row by its number (0 the start, before any change), for a check
## to click: its top and height in the list's own units.
func row_rect(point: int) -> Rect2:
	return Rect2(0.0, _rows.row_top(point), _rows.size.x, _rows.row)


func rows() -> Control:
	return _rows


func scrubber() -> Control:
	return _scrubber


## The bar along the top: one tick a step, the done part in the accent, a
## knob at the point. Dragged, the model goes with it a step at a time; a
## click jumps; the arrow keys step and Home and End go to the ends.
class Scrubber extends Control:
	var timeline: HistoryTimeline
	const PAD := 10.0

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	## The point under [param x], 0 to the number of steps.
	func point_at(x: float) -> int:
		var total: int = timeline.entries.size()
		if total == 0:
			return 0
		var across: float = maxf(size.x - PAD * 2.0, 1.0)
		return clampi(roundi((x - PAD) / across * total), 0, total)

	func x_of(point: int) -> float:
		var total: int = maxi(timeline.entries.size(), 1)
		return PAD + (size.x - PAD * 2.0) * float(point) / float(total)

	func _gui_input(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		var drag := event as InputEventMouseMotion
		var key := event as InputEventKey
		if press != null and press.button_index == MOUSE_BUTTON_LEFT:
			if press.pressed:
				timeline.dragging = true
				timeline.go_to(point_at(press.position.x))
			else:
				timeline.dragging = false
				timeline.go_to(point_at(press.position.x))
				if timeline._owed:
					timeline._tell()
			accept_event()
		elif drag != null and timeline.dragging and (drag.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			timeline.go_to(point_at(drag.position.x))
			accept_event()
		elif key != null and key.pressed and not key.ctrl_pressed and not key.meta_pressed \
				and not key.alt_pressed:
			var to: Variant = {KEY_LEFT: timeline.depth - 1, KEY_UP: timeline.depth - 1,
				KEY_RIGHT: timeline.depth + 1, KEY_DOWN: timeline.depth + 1, KEY_HOME: 0,
				KEY_END: timeline.entries.size()}.get(key.keycode)
			if to != null:
				timeline.go_to(int(to))
				accept_event()

	func _draw() -> void:
		var dark: bool = BwTheme.dark
		var total: int = timeline.entries.size()
		var mid: float = size.y * 0.5
		var line: Color = BwTokens.colour("line_strong", dark)
		var accent: Color = BwTokens.colour("accent", dark)
		var tick: Color = BwTokens.colour("ink_faint", dark)
		var left: float = PAD
		var right: float = size.x - PAD
		draw_line(Vector2(left, mid), Vector2(right, mid), line, 4.0, true)
		var at: float = x_of(timeline.depth)
		if total > 0:
			draw_line(Vector2(left, mid), Vector2(at, mid), accent, 4.0, true)
		# A tick a step where there is room for one; a step too many for it,
		# the track alone.
		var gap: float = (right - left) / float(maxi(total, 1))
		if total > 0 and gap >= 3.0:
			for n: int in range(1, total + 1):
				var x: float = x_of(n)
				var colour: Color = accent.darkened(0.35) if n <= timeline.depth else tick
				draw_line(Vector2(x, mid - 6.0), Vector2(x, mid + 6.0), colour, 1.0)
		draw_circle(Vector2(at, mid), 8.0, BwTokens.colour("raised", dark))
		draw_circle(Vector2(at, mid), 6.5, accent)
		if has_focus(true):
			draw_arc(Vector2(at, mid), 10.5, 0.0, TAU, 32, BwTokens.colour("focus", dark), 2.0, true)


## The steps as rows, oldest first, the start above them: drawn here a row in
## sight at a time, so a history of thousands opens as fast as one of ten.
## The point's row lit; under it the words that the rest is what Redo brings
## back and a new change replaces; those rows dimmed.
class Rows extends Control:
	var timeline: HistoryTimeline
	var row: float = 30.0
	const CAPTION := 22.0
	var _hover: int = -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	## As tall as every row and the words under the point: the list's scroll.
	func fit() -> void:
		var tall: float = row * (timeline.entries.size() + 1) \
			+ (CAPTION if timeline.depth < timeline.entries.size() else 0.0)
		if not is_equal_approx(custom_minimum_size.y, tall):
			custom_minimum_size.y = tall
		queue_redraw()

	## The top of point [param n]'s row (0 the start).
	func row_top(n: int) -> float:
		return row * n + (CAPTION if n > timeline.depth else 0.0)

	## The point whose row is under [param y], -1 for the caption.
	func point_at(y: float) -> int:
		var done_end: float = row * (timeline.depth + 1)
		if y < done_end:
			return clampi(int(y / row), 0, timeline.entries.size())
		if timeline.depth < timeline.entries.size() and y < done_end + CAPTION:
			return -1
		return clampi(int((y - CAPTION) / row), 0, timeline.entries.size())

	## Where a press began: a row is chosen as it is let go there, so a
	## finger's drag scrolls the list and moves nothing.
	var _pressed_at: Vector2 = Vector2(-1.0, -1.0)

	func _gui_input(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		var move := event as InputEventMouseMotion
		if press != null and press.button_index == MOUSE_BUTTON_LEFT:
			if press.pressed:
				_pressed_at = press.position
			elif _pressed_at.x >= 0.0 and press.position.distance_to(_pressed_at) < 8.0:
				var n: int = point_at(press.position.y)
				if n >= 0:
					timeline.go_to(n)
				_pressed_at = Vector2(-1.0, -1.0)
				accept_event()
		elif move != null:
			var n: int = point_at(move.position.y)
			if n != _hover:
				_hover = n
				queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT and _hover != -1:
			_hover = -1
			queue_redraw()

	func _draw() -> void:
		var dark: bool = BwTheme.dark
		var font: Font = get_theme_font(&"font", &"PopupMenu")
		var font_size: int = get_theme_font_size(&"font_size", &"PopupMenu")
		var small: int = BwTokens.size("tiny")
		var ink: Color = BwTokens.colour("ink", dark)
		var soft: Color = BwTokens.colour("ink_soft", dark)
		var faint: Color = BwTokens.colour("ink_faint", dark)
		var lit: StyleBox = get_theme_stylebox(&"hover", &"PopupMenu")
		var total: int = timeline.entries.size()
		# Only the rows in sight.
		var scroll: ScrollContainer = get_parent() as ScrollContainer
		var top: float = float(scroll.scroll_vertical) if scroll != null else 0.0
		var bottom: float = top + (scroll.size.y if scroll != null else size.y)
		var first: int = maxi(point_at(top), 0)
		for n: int in range(maxi(first - 1, 0), total + 1):
			var y: float = row_top(n)
			if y > bottom:
				break
			if y + row < top:
				continue
			var box := Rect2(0.0, y, size.x, row)
			var ahead: bool = n > timeline.depth
			if n == timeline.depth:
				draw_rect(box, BwTokens.colour("accent_soft", dark))
				draw_rect(Rect2(0.0, y + 4.0, 3.0, row - 8.0), BwTokens.colour("accent", dark))
			elif n == _hover and lit != null:
				draw_style_box(lit, box)
			var words: String
			var aside: String = ""
			var icon: String = "clock"
			if n == 0:
				words = tr("Before the first change")
			else:
				var entry: Dictionary = timeline.entries[n - 1]
				words = tr(str(entry["words"]))
				icon = str(ICONS.get(str(entry["kind"]), "sliders"))
				var who: String = tr(HistoryTimeline.who_words(str(entry["by"])))
				var when: String = HistoryTimeline.when_words(int(entry["kept_ms"]))
				aside = who if when.is_empty() else "%s · %s" % [who, tr(when)]
			var picture: Texture2D = get_theme_icon(StringName(icon), &"BwLineIcons")
			var colour: Color = faint if ahead else ink
			if picture != null:
				var side: float = 16.0
				draw_texture_rect(picture, Rect2(10.0, y + (row - side) * 0.5, side, side), false,
					faint if ahead else soft)
			var aside_line := TextLine.new()
			aside_line.add_string(aside, font, small)
			var aside_wide: float = aside_line.get_size().x
			aside_line.draw(get_canvas_item(), Vector2(size.x - 10.0 - aside_wide,
				y + (row - aside_line.get_size().y) * 0.5), faint if ahead else soft)
			var line := TextLine.new()
			line.add_string(words, font, font_size)
			line.width = maxf(size.x - 36.0 - 10.0 - aside_wide - 12.0, 20.0)
			line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			line.draw(get_canvas_item(), Vector2(36.0, y + (row - line.get_size().y) * 0.5), colour)
			# Under the point, what the dimmed rows are.
			if n == timeline.depth and timeline.depth < total:
				var said := TextLine.new()
				said.add_string(tr("Redo brings these back; a new change replaces them"), font, small)
				said.width = size.x - 20.0
				said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				var under: float = y + row
				draw_line(Vector2(10.0, under + 0.5), Vector2(size.x - 10.0, under + 0.5),
					BwTokens.colour("line_strong", dark), 1.0)
				said.draw(get_canvas_item(), Vector2(10.0, under + (CAPTION - said.get_size().y) * 0.5 + 1.0),
					faint)
