## A side panel folded to its edge (panelfold, 12-07; docs/STUDIO_LAYOUT.md).
##
## The owner asked that every side panel fold away to its side with one
## pattern, as the professional CAD programs' panels do. Open, a panel's
## head has a chevron at its outer corner ([method fold_button]) pointing to
## the edge it folds to. Folded, the panel is this rail on that edge: a zone
## of the frame as the panel was, never over the model, on the panel's own
## ground (FrameLeft, FrameRight) and the theme's rail_width wide. Its tabs'
## pictures stand down it, each opening the panel on its tab; a tool panel
## folded while it is open adds its own picture under a line; the chevron at
## the rail's foot opens the panel as it was.
extends PanelContainer

const LEFT := 0
const RIGHT := 1

## A picture pressed: [param tab] its name, or "" for the chevron at the
## foot (the panel as it was).
signal chosen(tab: String)

var edge: int = LEFT
## What the foot's chevron says it does, its keys filled (Keymap.tell).
var foot_tip: String = ""
var _tabs: VBoxContainer
var _foot: Button
var _buttons: Dictionary = {}
## [[name, picture, tooltip], ...] or "-" for a line, as last laid.
var _items: Array = []


func _init(on_edge: int = LEFT) -> void:
	edge = on_edge
	name = "LeftRail" if on_edge == LEFT else "RightRail"


func _ready() -> void:
	theme_type_variation = &"FrameLeft" if edge == LEFT else &"FrameRight"
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size.x = width()
	var column := VBoxContainer.new()
	column.name = "Column"
	column.theme_type_variation = &"ToolGroupRow"
	add_child(column)
	# The first picture level with the panels' heads (40 high) beside it.
	var top := Control.new()
	top.custom_minimum_size.y = 4.0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	_tabs = VBoxContainer.new()
	_tabs.name = "Tabs"
	_tabs.theme_type_variation = &"ToolGroupRow"
	column.add_child(_tabs)
	var room := Control.new()
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(room)
	_foot = fold_button("right" if edge == LEFT else "left", foot_tip, func() -> void: chosen.emit(""))
	_foot.name = "Unfold"
	_foot.custom_minimum_size = Vector2(32, 32)
	_foot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_foot)
	var bottom := Control.new()
	bottom.custom_minimum_size.y = 4.0
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bottom)
	_lay()


## The theme's rail width (FrameLeft's rail_width): 40 at the interface's
## own size.
func width() -> float:
	return float(get_theme_constant(&"rail_width", theme_type_variation)) if is_inside_tree() else 40.0


## The pictures down the rail: [[name, picture (BwLineIcons), tooltip], ...],
## "-" for a line between the panel's tabs and the tools folded to it. Laid
## again only when they change.
func set_items(items: Array) -> void:
	if items == _items:
		return
	_items = items.duplicate(true)
	_lay()


func items() -> Array:
	return _items


func _lay() -> void:
	if _tabs == null:
		return
	for child: Node in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	_buttons.clear()
	for item: Variant in _items:
		if item is String:
			var line := HSeparator.new()
			line.theme_type_variation = &"FrameLine"
			_tabs.add_child(line)
			continue
		var one: Array = item
		var tab: String = str(one[0])
		var button := RailIcon.new()
		button.name = "rail_" + tab
		button.picture = StringName(one[1])
		button.tooltip_text = str(one[2])
		button.accessibility_name = str(one[2])
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(func() -> void: chosen.emit(tab))
		_tabs.add_child(button)
		_buttons[tab] = button


## Every control of the rail by the name a check presses it by:
## "rail_left_parts", "rail_right_unfold".
func controls_by_name() -> Dictionary:
	var side: String = "left" if edge == LEFT else "right"
	var out: Dictionary = {}
	for tab: String in _buttons:
		out["rail_%s_%s" % [side, tab]] = _buttons[tab]
	if _foot != null:
		out["rail_%s_unfold" % side] = _foot
	return out


## The one fold control every panel's head has at its outer corner (and the
## rail at its foot): a chevron toward [param toward] ("left", "right",
## "down", "up"), an icon button 28 square, its tooltip [param tip] with its
## keys as the menus write them, kept so when the keys change (Keymap.tell).
static func fold_button(toward: String, tip: String, pressed: Callable) -> Button:
	var button := RailIcon.new()
	button.name = "Fold"
	button.picture = StringName("fold_" + toward)
	button.custom_minimum_size = Vector2(28, 28)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not tip.is_empty():
		Keymap.tell(button, tip)
		Keymap.tell(button, tip, &"accessibility_name")
	button.pressed.connect(pressed)
	return button


## A picture alone on the theme's icon button, from the app's line pictures,
## taken again as the theme changes (light, dark).
class RailIcon extends Button:
	var picture: StringName = &""

	func _init() -> void:
		theme_type_variation = &"IconButton"
		custom_minimum_size = Vector2(32, 32)
		focus_mode = Control.FOCUS_ACCESSIBILITY
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		expand_icon = false

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_ENTER_TREE:
			if not picture.is_empty() and has_theme_icon(picture, &"BwLineIcons"):
				icon = get_theme_icon(picture, &"BwLineIcons")
