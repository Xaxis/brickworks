## A small panel beside the control that opened it: a picker, a few
## options, a detail. It does not hold the window the way a dialog does,
## and it never stacks: opening one closes any other.
##
##   var popover: BwPopover = BwPopover.open_at(button, content, "Colour")
##   await popover.closed
##
## Under its control where there is room, else above it, kept 8 units
## inside the window; a click anywhere beside it, Escape, or the control
## again put it away, and the keys go back to the control. It drops 4 units
## and fades in over BwTokens.MOTION.open. A screen reader hears a dialog
## named [param title] (BwSurface), the control's own name if none.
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
var _closing: bool = false
var _tween: Tween
var _above: bool = false

@onready var _root: Control = %Root
@onready var _panel: BwSurface = %Panel
@onready var _column: VBoxContainer = %Column


## [param content] in a popover by [param control], shown at once.
static func open_at(control: Control, content: Control, title: String = "") -> BwPopover:
	if is_instance_valid(_current):
		_current.close()
	var made: BwPopover = BwDialog.scene(SCENE_PATH).instantiate() as BwPopover
	made.anchor = control
	made._content = content
	made._title = title if not title.is_empty() else control.get_accessibility_name()
	made.layer = BwTheme.OVERLAY_LAYER + 4
	control.get_viewport().add_child(made)
	_current = made
	return made


## Put away the popover that is open, if one is (a dialog opening does).
static func close_any() -> void:
	if is_instance_valid(_current):
		_current.close()


func _ready() -> void:
	_root.theme = BwTheme.theme()
	_panel.accessibility_name = _title
	if _content != null:
		_column.add_child(_content)
	_root.gui_input.connect(_on_outside)
	_place()
	_first_focus.call_deferred()
	_animate(true)


func close() -> void:
	if _closing:
		return
	_closing = true
	if _current == self:
		_current = null
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()
	if is_instance_valid(anchor) and anchor.is_visible_in_tree():
		anchor.grab_focus(true)
	_animate(false)


## Under its control, or above it where there is no room below; inside the
## window either way.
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
	_above = below + want.y > window.y - EDGE and at.position.y - GAP - want.y >= EDGE
	var y: float = at.position.y - GAP - want.y if _above else below
	_panel.position = Vector2(x, y)


func _first_focus() -> void:
	var stop: Control = _panel.find_next_valid_focus()
	if stop != null and _panel.is_ancestor_of(stop):
		stop.grab_focus(true)


func _on_outside(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and not _panel.get_global_rect().has_point(press.global_position):
		get_viewport().set_input_as_handled()
		close()


func _input(event: InputEvent) -> void:
	if not _closing and event.is_action_pressed(&"ui_cancel", false, true):
		get_viewport().set_input_as_handled()
		close()


func _animate(opening: bool) -> void:
	if _tween != null:
		_tween.kill()
	var seconds: float = BwTheme.duration("open" if opening else "close")
	# From its control: down from under it, up from above it.
	var drop: float = 4.0 * (1.0 if _above else -1.0)
	var resting: float = _panel.position.y
	if opening:
		_panel.modulate.a = 0.0
		_panel.position.y = resting + drop
	_tween = BwTheme.tween(self)
	BwTheme.eased(_tween, _panel, ^"modulate:a", 1.0 if opening else 0.0, seconds)
	BwTheme.eased(_tween, _panel, ^"position:y", resting if opening else resting + drop, seconds)
	if not opening:
		_tween.chain().tween_callback(queue_free)
	_tween.custom_step(1.0 / 60.0 if seconds > 0.0 else 1.0)
