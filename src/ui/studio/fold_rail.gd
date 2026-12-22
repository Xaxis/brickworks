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
## the rail's top, in the very spot the head's fold was, opens the panel as
## it was (stepsbar: it was at the rail's foot, so folding and unfolding were
## a window's height apart).
extends PanelContainer

const LEFT := 0
const RIGHT := 1
## A panel's head is this tall (the layout's 40), its fold centred in it.
const HEAD_TALL := 40.0
## The fold's square, in the head and on the rail.
const FOLD_SIZE := 28.0
## The rail's width at the interface's own size (FrameLeft's rail_width).
const RAIL := 40.0

## A picture pressed: [param tab] its name, or "" for the chevron at the
## top (the panel as it was).
signal chosen(tab: String)

var edge: int = LEFT
## What the top's chevron says it does, its keys filled (Keymap.tell).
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
	# In the frame's theme, light or dark as the panel it stands for
	# (StudioFrame.retheme redresses it): with none of its own it took the
	# engine's default, the dark one, a dark strip beside a light model
	# (toolcolumn, 12-07).
	if theme == null:
		theme = BwTheme.theme()
	theme_type_variation = &"FrameLeft" if edge == LEFT else &"FrameRight"
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size.x = width()
	var column := VBoxContainer.new()
	column.name = "Column"
	column.theme_type_variation = &"ToolGroupRow"
	add_child(column)
	# The unfold chevron at the rail's top, exactly where the head's fold was
	# (stepsbar, 12-07): fold and unfold in the same spot, its middle
	# HEAD_TALL / 2 down and EDGE + 14 in from the window's edge, as the
	# head's. It was at the rail's foot, a window's height from the press
	# that folded it.
	_top = Control.new()
	_top.custom_minimum_size.y = (HEAD_TALL - FOLD_SIZE) / 2.0
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_top)
	var at := HBoxContainer.new()
	at.name = "FoldAt"
	at.theme_type_variation = &"FrameRow"
	at.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(at)
	_lead = Control.new()
	_lead.custom_minimum_size.x = (RAIL - FOLD_SIZE) / 2.0
	_lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	at.add_child(_lead)
	_foot = fold_button("right" if edge == LEFT else "left", foot_tip, func() -> void: chosen.emit(""))
	_foot.name = "Unfold"
	at.add_child(_foot)
	visibility_changed.connect(func() -> void:
		if visible:
			_align_soon())
	# The panel's pictures under it.
	_tabs = VBoxContainer.new()
	_tabs.name = "Tabs"
	_tabs.theme_type_variation = &"ToolGroupRow"
	column.add_child(_tabs)
	var room := Control.new()
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(room)
	_lay()


## The head's fold this rail's chevron stands where (Main sets it): the
## panel's own, its last place kept while the panel is folded.
var align_to: Control
var _top: Control
var _lead: Control


var _align_due: bool = false


## [method _align] once, two frames on, the rail laid out by then: called on
## each change of its showing, it moved the chevron again for each before
## the layout caught up (7 units too far).
func _align_soon() -> void:
	if _align_due or not is_inside_tree():
		return
	_align_due = true
	await get_tree().process_frame
	await get_tree().process_frame
	_align_due = false
	if visible:
		_align()


## The chevron moved onto the spot the head's fold was in, to the pixel: the
## heads differ by a few units in height (the left panel's tabs, the
## inspector's title), so a fixed room above it missed each by some (the
## stepsbar probe: 5 units down on the left). Measured once the rail is laid
## out, from where its chevron is now; a head never laid out leaves the room
## as it is.
func _align() -> void:
	if align_to == null or not is_instance_valid(align_to) or align_to.size == Vector2.ZERO \
			or _foot == null or not is_inside_tree():
		return
	# Where the fold is in its panel, from the panel's outer edge and its top:
	# the panel's place on the window as it was laid out, whatever the window
	# has done since.
	var panel: Control = align_to.get_parent_control()
	while panel != null and not (panel.theme_type_variation in [&"FrameLeft", &"FrameRight"]):
		panel = panel.get_parent_control()
	if panel == null:
		return
	var fold: Vector2 = align_to.get_global_rect().get_center()
	var from: Rect2 = panel.get_global_rect()
	var mine: Rect2 = get_global_rect()
	var want := Vector2(mine.position.x + (fold.x - from.position.x) if edge == LEFT
		else mine.end.x - (from.end.x - fold.x), mine.position.y + (fold.y - from.position.y))
	var now: Vector2 = _foot.get_global_rect().get_center()
	_top.custom_minimum_size.y = maxf(_top.custom_minimum_size.y + roundf(want.y - now.y), 0.0)
	# Never so far in that the rail grows: a unit to spare for its line.
	_lead.custom_minimum_size.x = clampf(_lead.custom_minimum_size.x + roundf(want.x - now.x), 0.0,
		maxf(width() - FOLD_SIZE - 2.0, 0.0))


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
		# Its words in English, said as the tooltip shows them.
		button.tooltip_text = str(one[2])
		button.accessibility_name = tr(str(one[2]))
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
## rail at its top, in the same spot): a chevron toward [param toward]
## ("left", "right", "down", "up"), an icon button FOLD_SIZE square, its
## tooltip [param tip] with its keys as the menus write them, kept so when
## the keys change (Keymap.tell).
static func fold_button(toward: String, tip: String, pressed: Callable) -> Button:
	var button := RailIcon.new()
	button.name = "Fold"
	button.picture = StringName("fold_" + toward)
	button.custom_minimum_size = Vector2(FOLD_SIZE, FOLD_SIZE)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not tip.is_empty():
		Keymap.tell(button, tip)
		Keymap.tell(button, tip, &"accessibility_name")
	button.pressed.connect(pressed)
	return button


## [param fold] at a head's outer edge as the rail has its chevron: the
## room between it and the window's edge the rail's ((RAIL - FOLD_SIZE) / 2),
## so the fold and the unfold are in the same spot. [param outer_first]:
## the room before it (a panel on the left), else after it (on the right).
## Returns the row of the two, to stand in the head.
static func at_edge(fold: Button, outer_first: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "FoldEdge"
	row.theme_type_variation = &"FrameRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var room := Control.new()
	room.custom_minimum_size.x = (RAIL - FOLD_SIZE) / 2.0
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if outer_first:
		row.add_child(room)
		row.add_child(fold)
	else:
		row.add_child(fold)
		row.add_child(room)
	return row


## A picture alone on the theme's icon button, from the app's line pictures,
## taken again as the theme changes (light, dark).
class RailIcon extends Button:
	var picture: StringName = &""

	func _init() -> void:
		theme_type_variation = &"IconButton"
		custom_minimum_size = Vector2(32, 32)
		# Tab and the arrows reach it (a fold, a rail's picture), not a
		# screen reader's alone (toolcolumn); a click leaves the keys with
		# the model.
		FocusGuard.by_keyboard(self)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		expand_icon = false

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_ENTER_TREE:
			if not picture.is_empty() and has_theme_icon(picture, &"BwLineIcons"):
				icon = get_theme_icon(picture, &"BwLineIcons")
