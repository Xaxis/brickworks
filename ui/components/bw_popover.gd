## A small panel beside the control that opened it: a picker, a few
## options, a detail. It does not hold the window the way a dialog does,
## and it never stacks: opening one closes any other.
##
##   var popover: BwPopover = BwPopover.open_at(button, content, "Colour")
##   await popover.closed
##
## Under its control where there is room, else above it, else on the side
## with more room, always wholly inside the window, 8 units from its edges;
## a click anywhere beside it, Escape, or the control again put it away, and
## the keys go back where they were before it opened (_give_keys_back). It drops 4 units and fades in over
## BwTokens.MOTION.open. A screen reader hears a dialog named [param title]
## (BwSurface), the control's own name if none. [param headed]: the title
## over what it holds, with a × that puts it away, for one a person reads and
## picks from at length (every colour).
class_name BwPopover
extends CanvasLayer

signal closed

const SCENE_PATH := "res://ui/components/bw_popover.tscn"
## The room between it and its control, and the window's edge.
const GAP := 6.0
const EDGE := 8.0

static var _current: BwPopover

var anchor: Control
var _content: Control
var _title: String = ""
var _headed: bool = false
var _dismissing: bool = false
var _closing: bool = false
var _tween: Tween
var _above: bool = false
## Who had the keys as it opened and keeps them after: a control a person
## moved to with Tab or the arrows (its ring showing), or a field typed in;
## null for the model.
var _keys_were: Control = null

@onready var _root: Control = %Root
@onready var _panel: BwSurface = %Panel
@onready var _column: VBoxContainer = %Column


## [param content] in a popover by [param control], shown at once.
static func open_at(control: Control, content: Control, title: String = "",
		headed: bool = false) -> BwPopover:
	if is_instance_valid(_current):
		_current.close()
	var made: BwPopover = BwDialog.scene(SCENE_PATH).instantiate() as BwPopover
	made.anchor = control
	made._content = content
	made._title = title if not title.is_empty() else control.get_accessibility_name()
	made._headed = headed
	made.layer = BwTheme.OVERLAY_LAYER + 4
	var had: Control = control.get_viewport().gui_get_focus_owner()
	if had != null and (had.has_focus(true) or had is LineEdit or had is TextEdit):
		made._keys_were = had
	control.get_viewport().add_child(made)
	_current = made
	return made


## The one that is open, or null.
static func current() -> BwPopover:
	return _current if is_instance_valid(_current) else null


## Its panel's place in the window: what a check measures.
func panel_rect() -> Rect2:
	return _panel.get_global_rect()


## Sized and placed again to what it holds now: content whose height is
## known only once it has its width (a notice's line, NoticeRows) was
## measured before it had it, and the panel kept that first, taller size.
## Its own each time what it holds asks for another size (_ready): Account's
## menu, its Claude lines made new while it was shut, was measured a word a
## line, as tall as the window, pushed up over the face that opened it and
## blank to the foot, so the face pressed again pressed the menu (oauthfix).
func refit() -> void:
	if not _closing:
		_place()


## Its × (a headed one's), what a check presses as a person would; else null.
func close_button() -> Button:
	return _column.get_node_or_null(^"TitleRow/Close") as Button


## Put away the popover that is open, if one is (a dialog opening does).
static func close_any() -> void:
	if is_instance_valid(_current):
		_current.close()


func _ready() -> void:
	_root.theme = BwTheme.theme()
	_panel.accessibility_name = _title
	if _headed:
		_column.add_child(_title_row())
	if _content != null:
		_column.add_child(_content)
	_root.gui_input.connect(_on_outside)
	_place()
	# Fitted again once what it holds is laid out at its width, and whenever
	# it changes while open (a line longer or gone): once a frame at most.
	_panel.minimum_size_changed.connect(refit, CONNECT_DEFERRED)
	_first_focus.call_deferred()
	_animate(true)


func close() -> void:
	if _closing:
		return
	_closing = true
	if _current == self:
		_current = null
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_give_keys_back()
	closed.emit()
	_animate(false)


## The keys back with whoever had them as it opened: the control a person
## reached by Tab or the arrows, or the field typed in, else the model. Given
## always to its control, with the ring hidden, the colours opened by Shift+C
## from the model left the keys on the parts' "All colours": the arrows walked
## the panel's buttons, Tab moved among them, and the view turned by neither
## (controls_probe, 12-08).
func _give_keys_back() -> void:
	if is_instance_valid(_keys_were) and _keys_were.is_visible_in_tree():
		_keys_were.grab_focus()
		return
	var holder: Control = get_viewport().gui_get_focus_owner()
	if holder != null and (_root.is_ancestor_of(holder) or holder == anchor):
		holder.release_focus()


## Its title and a × that puts it away (a headed one's).
func _title_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "TitleRow"
	row.theme_type_variation = &"TitleRow"
	var words := Label.new()
	words.name = "Title"
	words.theme_type_variation = &"PanelTitle"
	words.text = _title
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(words)
	var shut := Button.new()
	shut.name = "Close"
	shut.theme_type_variation = &"IconButton"
	shut.tooltip_text = tr("Close")
	shut.accessibility_name = shut.tooltip_text
	# Reached by the keys after what it holds: its first stop is the content's.
	shut.focus_mode = Control.FOCUS_ACCESSIBILITY
	shut.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	shut.icon = _root.theme.get_icon(&"close", &"BwIcons") if _root.theme != null else null
	shut.pressed.connect(close)
	row.add_child(shut)
	return row


## Under its control, or above it where there is no room below, or where
## neither has room for it whole, on the side with more room pushed inside
## the window: wholly inside it always. Under the frame "All 90 colours" was
## anchored to the whole parts panel (its old swatch hidden), neither side
## had room, and it was put under the panel's foot, below the window's
## (allcolours, 12-07: "user can't access that when they click on it").
func _place() -> void:
	if not is_instance_valid(anchor):
		return
	var window: Vector2 = get_viewport().get_visible_rect().size
	var at: Rect2 = anchor.get_global_rect()
	# From a tool: under the toolbar, its group's name left to be read.
	var holder: Node = anchor.get_parent()
	while holder != null and not holder is BwToolbar:
		holder = holder.get_parent()
	if holder is BwToolbar:
		var bar: Rect2 = (holder as Control).get_global_rect()
		at = Rect2(at.position.x, bar.position.y, at.size.x, bar.size.y)
	var want: Vector2 = _panel.get_combined_minimum_size()
	_panel.size = want
	var x: float = clampf(at.position.x, EDGE, maxf(window.x - want.x - EDGE, EDGE))
	var below: float = at.end.y + GAP
	var room_below: float = window.y - EDGE - below
	var room_above: float = at.position.y - GAP - EDGE
	_above = want.y > room_below and (want.y <= room_above or room_above > room_below)
	var y: float = at.position.y - GAP - want.y if _above else below
	_rest_y = clampf(y, EDGE, maxf(window.y - want.y - EDGE, EDGE))
	_panel.position = Vector2(x, _rest_y + _drop)


## Where it rests ([method _place]), and how far from there the opening's and
## closing's drop has it now: placed again mid-drop, it lands where it was
## placed, not where it was first.
var _rest_y: float = 0.0
var _drop: float = 0.0:
	set(by):
		_drop = by
		if _panel != null:
			_panel.position.y = _rest_y + by


func _first_focus() -> void:
	var stop: Control = _panel.find_next_valid_focus()
	if stop != null and _panel.is_ancestor_of(stop):
		stop.grab_focus(true)


## A press beside it puts it away as the button comes up, the press and its
## release both its own. Put away at the press, it let go of the pointer and
## the release went on to what was under it: with a part in hand, the click
## that put the colours away put the part down on the model too (allcolours,
## 12-07).
func _on_outside(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null:
		return
	if press.pressed and not _panel.get_global_rect().has_point(press.global_position):
		_dismissing = true
		get_viewport().set_input_as_handled()
	elif not press.pressed and _dismissing:
		get_viewport().set_input_as_handled()
		close()


func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and not _closing and Time.get_ticks_msec() < _unasked_until:
		var place: Transform2D = _panel.get_global_transform_with_canvas()
		if not Rect2(place.origin, _panel.size * place.get_scale()).has_point(press.position):
			# Not taken: its ground takes no press now, so it goes on.
			close()
		return
	if not _closing and event.is_action_pressed(&"ui_cancel", false, true):
		get_viewport().set_input_as_handled()
		close()


## Opened by the app, not by a press of its control (the bell's list as the
## start says a link led nowhere): for BwDialog.UNASKED_GRACE_MS a press
## beside it puts it away and goes on to what is under it, the pointer's
## hover kept there meanwhile; never a press spent putting it away
## (BwDialog.unasked, docs/APP_DESIGN_SYSTEM.md, Unasked).
func came_unasked() -> void:
	if _closing:
		return
	_unasked_until = Time.get_ticks_msec() + BwDialog.UNASKED_GRACE_MS
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().create_timer(BwDialog.UNASKED_GRACE_MS / 1000.0, true, false, true).timeout.connect(_end_grace)


## Until when (Time.get_ticks_msec) a press beside it goes on ([method came_unasked]).
var _unasked_until: int = 0


func _end_grace() -> void:
	while is_inside_tree() and not _closing and Input.get_mouse_button_mask() != 0:
		await get_tree().process_frame
	if is_inside_tree() and not _closing:
		_root.mouse_filter = Control.MOUSE_FILTER_STOP


func _animate(opening: bool) -> void:
	if _tween != null:
		_tween.kill()
	var seconds: float = BwTheme.duration("open" if opening else "close")
	# From its control: down from under it, up from above it.
	var drop: float = 4.0 * (1.0 if _above else -1.0)
	if opening:
		_panel.modulate.a = 0.0
		_drop = drop
	_tween = BwTheme.tween(self)
	BwTheme.eased(_tween, _panel, ^"modulate:a", 1.0 if opening else 0.0, seconds)
	BwTheme.eased(_tween, self, ^"_drop", 0.0 if opening else drop, seconds)
	if not opening:
		_tween.chain().tween_callback(queue_free)
	_tween.custom_step(1.0 / 60.0 if seconds > 0.0 else 1.0)
