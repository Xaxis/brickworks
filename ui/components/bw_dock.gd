## A panel at the side of the studio: its title row with a chevron that
## folds it away to the title alone, then what it holds. Its edge is a grip
## that makes it wider or narrower, by the pointer or by the arrow keys with
## the grip focused; and it remembers how wide it was and whether it was
## folded, under its [member dock_id], from one run of the app to the next.
##
## Content goes in [method content] (or as children of %Content in a scene
## that instances it); buttons that act on the whole dock go in
## [method actions], right of the title.
##
## A screen reader hears a region named by its title; the chevron says
## "Collapse <title>" or "Expand <title>", and the grip is a splitter that
## says its width.
class_name BwDock
extends Container

## Folded or opened.
signal folded(is_folded: bool)
## Made wider or narrower, once the drag or the key is let go.
signal resized_by_person(width: float)

const STORE := "user://bw_docks.cfg"
## How far the arrow keys move the grip.
const STEP := 16.0

enum Edge { LEFT, RIGHT }

## Where it is remembered; nothing is kept when empty.
@export var dock_id: String = ""
@export var title: String = "":
	set(value):
		title = value
		if is_node_ready():
			_name_it()
## Which side of the window it stands at: its grip is on the other edge.
@export var side: Edge = Edge.LEFT
@export var width: float = 280.0
@export var min_width: float = 200.0
@export var max_width: float = 520.0
@export var is_folded: bool = false

var _grip: DockGrip
var _tween: Tween

@onready var _panel: BwSurface = %Panel
@onready var _collapse: Button = %Collapse
@onready var _title: Label = %Title
@onready var _actions: HBoxContainer = %Actions
@onready var _content: MarginContainer = %Content


func _ready() -> void:
	_remembered()
	_grip = DockGrip.new()
	_grip.dock = self
	add_child(_grip, false, Node.INTERNAL_MODE_BACK)
	_collapse.pressed.connect(_toggle)
	_name_it()
	_apply_fold(false)
	_set_width(width, false)


## Where its contents go.
func content() -> MarginContainer:
	return _content


## Where buttons that act on the whole dock go, right of its title.
func actions() -> HBoxContainer:
	return _actions


## Fold it away to its title, or open it again; [param animate] eases it.
func fold(fold_it: bool, animate: bool = true) -> void:
	if fold_it == is_folded:
		return
	is_folded = fold_it
	_apply_fold(animate)
	_remember()
	folded.emit(is_folded)


func _toggle() -> void:
	fold(not is_folded)


func _apply_fold(animate: bool) -> void:
	_collapse.icon = get_theme_icon(&"chevron_right" if is_folded else &"chevron_down", &"BwIcons")
	_collapse.accessibility_name = ("Expand %s" if is_folded else "Collapse %s") % title
	_collapse.tooltip_text = "Expand" if is_folded else "Collapse"
	_grip.visible = not is_folded
	if _tween != null:
		_tween.kill()
	var seconds: float = BwTheme.duration("control") if animate else 0.0
	if is_folded:
		_tween = BwTheme.tween(self)
		BwTheme.eased(_tween, _content, ^"modulate:a", 0.0, seconds)
		_tween.chain().tween_callback(_content.hide)
		_tween.custom_step(1.0 if seconds <= 0.0 else 0.0)
	else:
		_content.show()
		_content.modulate.a = 0.0 if seconds > 0.0 else 1.0
		_tween = BwTheme.tween(self)
		BwTheme.eased(_tween, _content, ^"modulate:a", 1.0, seconds)
		_tween.custom_step(1.0 if seconds <= 0.0 else 0.0)


func _name_it() -> void:
	_title.text = title
	_panel.accessibility_name = title
	_grip.accessibility_name = "Resize %s" % title if _grip != null else ""
	if _collapse != null:
		_collapse.accessibility_name = ("Expand %s" if is_folded else "Collapse %s") % title


func _set_width(to: float, by_person: bool) -> void:
	width = clampf(to, min_width, max_width)
	custom_minimum_size.x = width
	if _grip != null:
		_grip.queue_accessibility_update()  # callcheck: dynamic, Node's own (4.5), not read off the inner class
	if by_person:
		_remember()
		resized_by_person.emit(width)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN and _panel != null:
		fit_child_in_rect(_panel, Rect2(Vector2.ZERO, size))
		if _grip != null:
			var x: float = size.x - DockGrip.REACH * 0.5 if side == Edge.LEFT else -DockGrip.REACH * 0.5
			fit_child_in_rect(_grip, Rect2(x, 0.0, DockGrip.REACH, size.y))


func _get_minimum_size() -> Vector2:
	return _panel.get_combined_minimum_size() if _panel != null else Vector2.ZERO


func _remembered() -> void:
	if dock_id.is_empty():
		return
	var kept := ConfigFile.new()
	if kept.load(STORE) != OK:
		return
	width = float(kept.get_value(dock_id, "width", width))
	is_folded = bool(kept.get_value(dock_id, "folded", is_folded))


func _remember() -> void:
	if dock_id.is_empty():
		return
	var kept := ConfigFile.new()
	kept.load(STORE)
	kept.set_value(dock_id, "width", width)
	kept.set_value(dock_id, "folded", is_folded)
	kept.save(STORE)


## The dock's edge: dragged, or moved by the arrow keys once focused. A
## splitter to a screen reader, with the dock's width as its value.
class DockGrip:
	extends Control

	const REACH := 8.0

	var dock: BwDock
	var _from: float = -1.0
	var _width_from: float = 0.0

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_HSIZE
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		var motion := event as InputEventMouseMotion
		var sign_: float = 1.0 if dock.side == BwDock.Edge.LEFT else -1.0
		if press != null and press.button_index == MOUSE_BUTTON_LEFT:
			if press.pressed:
				_from = press.global_position.x
				_width_from = dock.width
			elif _from >= 0.0:
				_from = -1.0
				dock._set_width(dock.width, true)
			accept_event()
		elif motion != null and _from >= 0.0:
			dock._set_width(_width_from + (motion.global_position.x - _from) * sign_, false)
			accept_event()
		elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"ui_left", true):
			var wider: bool = event.is_action_pressed(&"ui_right", true) == (dock.side == BwDock.Edge.LEFT)
			dock._set_width(dock.width + (BwDock.STEP if wider else -BwDock.STEP), true)
			accept_event()

	func _draw() -> void:
		if has_focus():
			var ring: StyleBox = get_theme_stylebox(&"focus", &"IconButton")
			ring.draw(get_canvas_item(), Rect2(Vector2(size.x * 0.5 - 1.0, 4.0), Vector2(2.0, size.y - 8.0)))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
			queue_redraw()
		elif what == NOTIFICATION_ACCESSIBILITY_UPDATE and dock != null:
			var element: RID = get_accessibility_element()
			if not element.is_valid():
				return
			DisplayServer.accessibility_update_set_role(element, DisplayServer.ROLE_SPLITTER)
			DisplayServer.accessibility_update_set_num_value(element, dock.width)
			DisplayServer.accessibility_update_set_num_range(element, dock.min_width, dock.max_width)
			DisplayServer.accessibility_update_set_num_step(element, BwDock.STEP)
