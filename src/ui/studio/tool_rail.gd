## The tools, down the left of the model where the hand is (studioshell,
## 12-06): one floating rail of labelled buttons in groups, as Blender and
## Photoshop keep theirs beside the canvas, in place of a bar of thirty
## small unlabelled pictures over it. Each button names its tool under its
## picture and its key in its tooltip; the tool in use is lit.
##
## Made from the command registry's toolbar groups (Commands.TOOLBAR: Select,
## Place, Transform, Colour, Model), their commands and pictures, so the rail,
## the menus and Find a command name each tool the same. A group's menus and
## choosers (Select by, Snap) are the menus' and the status line's.
##
## Lit and greyed when something changes (a tool chosen, the selection, the
## history), never by looking every frame.
extends PanelContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

## The registry's toolbar groups the rail holds, in its order.
const RAIL_GROUPS: Array[String] = ["Select", "Place", "Transform", "Colour", "Model"]
const ICON := 20.0
const WIDE := 58.0

## The commands (commands_adapter.gd).
var commands: RefCounted
var _buttons: Dictionary = {}
var _group := ButtonGroup.new()
var _compact: bool = false


## The rail's groups as [[command, picture], ...] from the registry, its
## menus (">") and choosers ("@") left to the menus and the status line.
static func groups() -> Array:
	var out: Array = []
	for group: Array in Commands.TOOLBAR:
		if not RAIL_GROUPS.has(str(group[0])):
			continue
		var items: Array = []
		for item: Array in group[2]:
			var command: String = str(item[0])
			if not command.begins_with(">") and not command.begins_with("@"):
				items.append([command, str(item[1])])
		if not items.is_empty():
			out.append(items)
	return out


func _ready() -> void:
	name = "ToolRail"
	StudioLook.dress(self, &"ToolRail")
	mouse_filter = Control.MOUSE_FILTER_STOP
	accessibility_name = tr("Tools")
	var column := VBoxContainer.new()
	column.theme_type_variation = &"ToolGroupColumn"
	add_child(column)
	for group: Array in groups():
		if column.get_child_count() > 0:
			var line := HSeparator.new()
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.add_child(line)
		for item: Array in group:
			column.add_child(_tool(str(item[0]), str(item[1])))
	show_state()
	labelled_tall = get_combined_minimum_size().y


## How tall the rail is with its words, measured as it is made: a container's
## least size read again in the frame its buttons changed is the old one.
var labelled_tall: float = 0.0


func _tool(command: String, picture: String) -> Button:
	var caption: String = commands.label(command) if commands != null else command
	var button := Button.new()
	button.name = "tool_" + command
	button.theme_type_variation = &"RailButton"
	button.text = caption
	button.set_meta("caption", caption)
	button.icon = StudioLook.icon(picture, ICON, self)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.expand_icon = false
	button.custom_minimum_size = Vector2(WIDE - 12.0, 44.0)
	FocusGuard.by_keyboard(button)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# Lit while it is on: a tool by its group, a command that is on or off
	# (Measure) by itself; the others are pressed and let go.
	if command.begins_with("mode_"):
		button.toggle_mode = true
		button.button_group = _group
	elif commands != null and commands.ticked(command) >= 0:
		button.toggle_mode = true
	button.tooltip_text = commands.tip(command) if commands != null else caption
	button.accessibility_name = button.tooltip_text
	button.pressed.connect(func() -> void:
		commands.run(command)
		show_state())
	_buttons[command] = button
	return button


## Lit as the tool in use is, greyed where it cannot be used now.
func show_state() -> void:
	if commands == null:
		return
	for command: String in _buttons:
		var button: Button = _buttons[command]
		var usable: bool = commands.can(command)
		if button.disabled == usable:
			button.disabled = not usable
		if button.toggle_mode:
			var on: bool = commands.ticked(command) == 1
			if button.button_pressed != on:
				button.set_pressed_no_signal(on)


## Its pictures alone, a smaller button each, where the model's room is too
## short for the words under them (a laptop's 720 with the making tools at
## the foot): the words stay in each tooltip and what a screen reader says.
func set_compact(compact: bool) -> void:
	if compact == _compact:
		return
	_compact = compact
	for command: String in _buttons:
		var button: Button = _buttons[command]
		button.text = "" if compact else str(button.get_meta("caption", ""))
		button.custom_minimum_size.y = 36.0 if compact else 44.0
	reset_size()


## Each button by the name a browser check presses it by: "tool_" and its
## command, as the old toolbar's were.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for command: String in _buttons:
		out["tool_" + command] = _buttons[command]
	return out
