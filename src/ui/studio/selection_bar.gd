## What can be done to the selection, floating beside it in the model
## (studioshell, 12-06): turn, colour, copy, hinge, delete and more, as
## Figma's, Spline's and Apple Freeform's bars stand by what is selected,
## where the hand already is, rather than across the window in a menu.
##
## It follows the selection: placed over it, below it where there is no room
## above, beside it where neither has room, and never on it. Placed again only
## when something moved: the selection, the view or the model, never by
## looking every frame. Its buttons are a finger's size on a touch screen.
extends PanelContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

## [command, picture, words]: the colour's picture is the selection's own.
const ITEMS: Array = [
	["rotate_held", "rotate", "Turn"],
	["find_colour", "", "Colour"],
	["duplicate", "duplicate", "Copy"],
	["swing", "swing", "Hinge"],
	["delete", "delete", "Delete"],
	["inspect", "properties", "Properties"],
	["more", "", "More"],
]
## Units between the bar and the selection's box on the screen.
const GAP := 12.0
## The least room kept round the bar inside the model's room.
const MARGIN := 8.0

var commands: RefCounted
var builder: Builder
var camera: CadCamera
var world: BrickWorld
var library: PartLibrary
## The selection's box in the model (Main._selection_bounds).
var bounds_of: Callable
## The model's room on the screen, in the canvas (Main._model_rect).
var room_of: Callable
## Whether it may show now: Full's studio with nothing in hand and no drag.
var allowed: Callable = func() -> bool: return true
## The menu on a part, at a point (Shell.open_context).
var open_more: Callable
## The commands it offers, when not every one of [constant ITEMS]: Simple's
## (Commands.SIMPLE), whose bar has no More, as Simple has no menu on a part.
var only: Array = []
## What is selected, opened in a sheet: a phone's bar has it (Main
## ._inspect_on_phone); a desktop's shows it down the right instead.
var inspect: Callable

var _buttons: Dictionary = {}
var _box: AABB = AABB()
var _box_for: int = -1
var _colour_shown: int = -2


func _ready() -> void:
	name = "SelectionBar"
	StudioLook.dress(self, &"FloatingBar")
	mouse_filter = Control.MOUSE_FILTER_STOP
	accessibility_name = tr("The selection")
	visible = false
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ToolRow"
	add_child(row)
	var finger: float = Phone.px(get_viewport(), Phone.TARGET) if Phone.on() else 38.0
	for item: Array in ITEMS:
		if not only.is_empty() and not only.has(str(item[0])):
			continue
		# What is selected, in a sheet: a phone's, whose columns are drawers.
		if str(item[0]) == "inspect" and not inspect.is_valid():
			continue
		if str(item[0]) == "more":
			var line := VSeparator.new()
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(line)
		var button := Button.new()
		var command: String = str(item[0])
		button.name = "selection_" + command
		button.theme_type_variation = &"IconButton"
		button.custom_minimum_size = Vector2(finger, finger)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		FocusGuard.by_keyboard(button)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if not str(item[1]).is_empty():
			button.icon = StudioLook.icon(str(item[1]), 20.0, self)
		elif command == "more" and Phone.on():
			# Under a finger three dots drawn at the finger's scale: as words in
			# the desk's type they were 7 points on a phone (phone_flow, under the
			# 12 every word keeps).
			button.icon = _dots(roundi(finger * 0.42))
		elif command == "more":
			button.text = "•••"
		var words: String = tr(str(item[2]))
		button.tooltip_text = commands.tip(command, words) if command != "more" and command != "inspect" else words
		button.accessibility_name = button.tooltip_text
		button.pressed.connect(_pressed.bind(command, button))
		row.add_child(button)
		_buttons[command] = button
	builder.selection_changed.connect(func(_count: int) -> void: follow(true))
	camera.lens_moved.connect(follow.bind(false))
	world.rebuilt.connect(func(_b: int, _batches: int, _t: int) -> void: follow(true))
	resized.connect(follow.bind(false))


func _pressed(command: String, button: Button) -> void:
	if command == "inspect":
		inspect.call()
		return
	if command == "more":
		if open_more.is_valid():
			var rect: Rect2 = button.get_global_rect()
			open_more.call(Vector2(rect.position.x, rect.end.y + 4.0))
		return
	commands.run(command)
	follow(true)


## Placed again beside the selection: [param measure] when what is selected,
## or where it stands, may have changed; else only the view moved.
func follow(measure: bool = false) -> void:
	if builder == null or not is_inside_tree():
		return
	var count: int = builder.selection.size()
	var wanted: bool = count > 0 and bool(allowed.call())
	if not wanted:
		if visible:
			visible = false
		return
	if measure or _box_for != builder.selection_revision:
		_box = bounds_of.call() if bounds_of.is_valid() else AABB()
		_box_for = builder.selection_revision
		_show_colour()
		for command: String in _buttons:
			if command != "more":
				(_buttons[command] as Button).disabled = not commands.can(command)
	var seen: Variant = _on_screen(_box)
	if seen == null:
		visible = false
		return
	var room: Rect2 = room_of.call() if room_of.is_valid() else get_viewport().get_visible_rect()
	var at: Vector2 = place(seen, get_combined_minimum_size(), room.grow(-MARGIN))
	if not visible:
		visible = true
	# In the parent's coordinates: the parent is the model's room.
	var parent: Control = get_parent() as Control
	position = (at - parent.get_global_rect().position).round() if parent != null else at.round()
	size = get_combined_minimum_size()


## The selection's box as a rectangle on the screen, or null where none of it
## is in front of the camera.
func _on_screen(box: AABB) -> Variant:
	if box.size == Vector3.ZERO and box.position == Vector3.ZERO:
		return null
	var first: bool = true
	var out := Rect2()
	for n: int in 8:
		var corner: Vector3 = box.get_endpoint(n)
		if camera.is_position_behind(corner):
			continue
		var at: Vector2 = camera.unproject_position(corner)
		if first:
			out = Rect2(at, Vector2.ZERO)
			first = false
		else:
			out = out.expand(at)
	return null if first else out


## Where a bar of [param bar] size stands by a selection seen as [param box]
## inside [param room]: centred over it; below it where the room has no
## space above; to its right, or left, where neither has; and otherwise at
## the room's top edge. Never over the box while any of those keeps it off.
## Three dots [param across] pixels wide, in the bar's light ink: More's
## picture under a finger.
static func _dots(across: int) -> Texture2D:
	var tall: int = maxi(4, across / 4)
	var image := Image.create(across, tall, false, Image.FORMAT_RGBA8)
	var r: float = tall / 2.0
	for n: int in 3:
		var middle := Vector2(r + n * (across - 2.0 * r) / 2.0, r)
		for y: int in tall:
			for x: int in across:
				var off: float = Vector2(x + 0.5, y + 0.5).distance_to(middle)
				if off <= r:
					image.set_pixel(x, y, Color(0.95, 0.96, 0.97, clampf(r - off, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


static func place(box: Rect2, bar: Vector2, room: Rect2) -> Vector2:
	var x: float = clampf(box.get_center().x - bar.x / 2.0, room.position.x, room.end.x - bar.x)
	var above: float = box.position.y - GAP - bar.y
	if above >= room.position.y:
		return Vector2(x, above)
	var below: float = box.end.y + GAP
	if below + bar.y <= room.end.y:
		return Vector2(x, below)
	var y: float = clampf(box.get_center().y - bar.y / 2.0, room.position.y, room.end.y - bar.y)
	if box.end.x + GAP + bar.x <= room.end.x:
		return Vector2(box.end.x + GAP, y)
	if box.position.x - GAP - bar.x >= room.position.x:
		return Vector2(box.position.x - GAP - bar.x, y)
	return Vector2(x, room.position.y)


## The colour button shows the selection's colour, or the first part's.
func _show_colour() -> void:
	var button: Button = _buttons.get("find_colour")
	if button == null or builder.selection.is_empty():
		return
	var first: BrickWorld.Brick = world.get_brick(int(builder.selection.keys()[0]))
	var code: int = first.color_code if first != null else -1
	if code == _colour_shown:
		return
	_colour_shown = code
	var colour: Color = library.color(code).rgb if library != null and code >= 0 else Color.GRAY
	var tall: int = maxi(8, roundi(18.0 * Icons.density(self)))
	var swatch := Image.create(tall, tall, false, Image.FORMAT_RGBA8)
	swatch.fill(colour)
	# A thin light edge, so black reads on the dark bar.
	for n: int in tall:
		for edge: Vector2i in [Vector2i(n, 0), Vector2i(n, tall - 1), Vector2i(0, n), Vector2i(tall - 1, n)]:
			swatch.set_pixelv(edge, colour.lerp(Color.WHITE, 0.35))
	var picture := ImageTexture.create_from_image(swatch)
	picture.set_size_override(Vector2i(roundi(18.0), roundi(18.0)))
	button.icon = picture
	var words: String = "%s: %s" % [tr("Colour"), library.color(code).name if library != null else ""]
	button.tooltip_text = commands.tip("find_colour", words)
	button.accessibility_name = button.tooltip_text


## Each button by the name a browser check presses it by.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	if is_visible_in_tree():
		for command: String in _buttons:
			out["selection_" + command] = _buttons[command]
	return out
