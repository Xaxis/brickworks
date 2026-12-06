## The tools, down the left of the model where the hand is (studioshell,
## 12-06): one floating rail of labelled buttons in groups, as Figma, Spline
## and Blender keep theirs beside the canvas, in place of a bar of thirty
## small unlabelled pictures over it. Each button names its tool under its
## picture and its key in its tooltip; the tool in use is lit.
##
## Lit and greyed when something changes (a tool chosen, the selection, the
## history), never by looking every frame.
extends PanelContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

## The groups, each [command, picture, caption]: choosing and placing; moving
## a part; what a click does to a part; measuring.
const GROUPS: Array = [
	[["mode_select", "pointer", "Select"], ["mode_place", "build", "Place"]],
	[["mode_move", "move", "Move"], ["mode_rotate", "rotate", "Turn"], ["mode_hinge", "swing", "Hinge"],
		["mode_connect", "connect", "Connect"]],
	[["mode_paint", "paint", "Paint"], ["mode_clone", "clone", "Clone"], ["mode_hide", "hide", "Hide"],
		["mode_delete", "delete", "Delete"]],
	[["measure", "measure", "Measure"]],
]
const ICON := 20.0
const WIDE := 58.0

## The commands (commands_adapter.gd).
var commands: RefCounted
var _buttons: Dictionary = {}
var _group := ButtonGroup.new()


func _ready() -> void:
	name = "ToolRail"
	StudioLook.dress(self, &"ToolRail")
	mouse_filter = Control.MOUSE_FILTER_STOP
	accessibility_name = tr("Tools")
	var column := VBoxContainer.new()
	column.theme_type_variation = &"RailColumn"
	add_child(column)
	for group: Array in GROUPS:
		if column.get_child_count() > 0:
			var line := HSeparator.new()
			line.theme_type_variation = &"RailLine"
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.add_child(line)
		for item: Array in group:
			column.add_child(_tool(str(item[0]), str(item[1]), str(item[2])))
	show_state()


func _tool(command: String, picture: String, caption: String) -> Button:
	var button := Button.new()
	button.name = "tool_" + command
	button.theme_type_variation = &"RailButton"
	button.text = tr(caption)
	button.set_meta("caption", tr(caption))
	button.icon = StudioLook.icon(picture, ICON, self)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.expand_icon = false
	button.custom_minimum_size = Vector2(WIDE - 12.0, 44.0)
	FocusGuard.by_keyboard(button)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if command.begins_with("mode_"):
		button.toggle_mode = true
		button.button_group = _group
	button.tooltip_text = commands.tip(command, tr(caption)) if commands != null else tr(caption)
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
		var on: bool = commands.ticked(command) == 1
		if button.toggle_mode:
			if button.button_pressed != on:
				button.set_pressed_no_signal(on)
		elif on != button.has_meta("lit"):
			# Measure, a tool that is not one of the modes, lit while it is on.
			if on:
				button.set_meta("lit", true)
			else:
				button.remove_meta("lit")
			button.theme_type_variation = &"RailButtonOn" if on else &"RailButton"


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


var _compact: bool = false


## Each button by the name a browser check presses it by: "tool_" and its
## command, as the old toolbar's were.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for command: String in _buttons:
		out["tool_" + command] = _buttons[command]
	return out
