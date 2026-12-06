## The tools, down the left of the model where the hand is (studioshell,
## 12-06): one floating rail of labelled buttons in groups, as Blender and
## Photoshop keep theirs beside the canvas, in place of a bar of thirty
## small unlabelled pictures over it. Each button names its tool under its
## picture and its key in its tooltip; the tool in use is lit.
##
## Made from the command registry's toolbar groups (Commands.TOOLBAR: Select,
## Place, Transform, Colour, Copy, Remove, Model), their commands, order and
## pictures, so the rail,
## the menus and Find a command name each tool the same. A group's menus and
## choosers (Select by, Snap) are the menus' and the status line's.
##
## Lit and greyed when something changes (a tool chosen, the selection, the
## history), never by looking every frame.
extends PanelContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

## The registry's toolbar groups the rail holds, a line between sections and
## each tool in the registry's own order: the hand's acts (Select, Place,
## Move, Turn, Hinge, Connect, Paint, Clone), then Hide and Delete, then More
## (the lead, 12-06).
const RAIL_SECTIONS: Array = [["Select", "Place", "Transform", "Colour", "Copy"], ["Remove"], ["Model"]]
## The tools used least, folded into one More button at the rail's foot
## whose flyout lists them, each still its command with its key: the words
## kept by grouping, not dropped (the lead, 12-06; the target labels ten).
const FOLDED: Array[String] = ["mirror", "make_submodel", "measure"]
## A word under a picture where the toolbar's is a phrase ("Place the part
## in hand" made the rail 135 wide); the phrase stays its tooltip.
const RAIL_WORDS: Dictionary = {"mode_place": "Place"}
## The pictures' size: at 20 the labelled rail was 736 tall and lost its
## words in an 800-tall browser (734 for the model); at 16, as the target's,
## eleven labelled fit there.
const ICON := 16.0
const WIDE := 58.0

## The commands (commands_adapter.gd).
var commands: RefCounted
var _buttons: Dictionary = {}
var _group := ButtonGroup.new()
var _compact: bool = false
## The More button, and the folded tools' buttons while its flyout is open.
var _more: Button
var _flyout: Dictionary = {}


## The rail's sections as [[command, picture], ...] from the registry's
## groups, in its order; its menus (">") and choosers ("@") left to the
## menus and the status line.
static func groups() -> Array:
	var out: Array = []
	for section: Array in RAIL_SECTIONS:
		var items: Array = []
		for group: Array in Commands.TOOLBAR:
			if not section.has(str(group[0])):
				continue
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
	var folded: Array = []
	for group: Array in groups():
		var shown: Array = []
		for item: Array in group:
			(folded if FOLDED.has(str(item[0])) else shown).append(item)
		if shown.is_empty():
			continue
		if column.get_child_count() > 0:
			column.add_child(_line())
		for item: Array in shown:
			column.add_child(_tool(str(item[0]), str(item[1])))
	if not folded.is_empty():
		column.add_child(_line())
		_more = _rail_button("tool_more", tr("More"), "grid")
		_more.toggle_mode = true
		_more.set_meta("folded", folded)
		_more.tooltip_text = tr("More tools: %s") % ", ".join(folded.map(
			func(item: Array) -> String: return commands.label(str(item[0])) if commands != null else str(item[0])))
		_more.accessibility_name = _more.tooltip_text
		_more.pressed.connect(_open_more)
		column.add_child(_more)
	show_state()
	labelled_tall = get_combined_minimum_size().y
	# Measured again whenever its words are on and its size changes (another
	# language's words).
	minimum_size_changed.connect(func() -> void:
		if not _compact:
			labelled_tall = get_combined_minimum_size().y)


## How tall the rail is with its words: a container's least size read again
## in the frame its buttons changed is the old one, so it is kept from when
## they were last on.
var labelled_tall: float = 0.0


func _line() -> HSeparator:
	var line := HSeparator.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## A button of the rail: its picture, its word under it.
func _rail_button(called: String, caption: String, picture: String) -> Button:
	var button := Button.new()
	button.name = called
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
	return button


func _tool(command: String, picture: String) -> Button:
	var caption: String = tr(RAIL_WORDS[command]) if RAIL_WORDS.has(command) \
		else commands.label(command) if commands != null else command
	var button: Button = _rail_button("tool_" + command, caption, picture)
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


## The folded tools in a flyout by More: each its picture, its word and its
## key, pressed as the rail's own are; the one on lit.
func _open_more() -> void:
	var list := VBoxContainer.new()
	list.theme_type_variation = &"ToolGroupColumn"
	_flyout.clear()
	for item: Array in _more.get_meta("folded", []):
		var command: String = str(item[0])
		var button := Button.new()
		button.name = "tool_" + command
		button.theme_type_variation = &"QuietButton"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var key: String = commands.key(command) if commands != null else ""
		button.text = commands.label(command) + (("    " + key) if not key.is_empty() else "")
		button.icon = StudioLook.icon(str(item[1]), ICON, self)
		button.tooltip_text = commands.tip(command)
		button.disabled = not commands.can(command)
		if commands.ticked(command) >= 0:
			button.toggle_mode = true
			button.set_pressed_no_signal(commands.ticked(command) == 1)
		FocusGuard.by_keyboard(button)
		button.pressed.connect(func() -> void:
			commands.run(command)
			BwPopover.close_any()
			show_state())
		list.add_child(button)
		_flyout[command] = button
	var popover: BwPopover = BwPopover.open_at(_more, list, tr("More tools"))
	popover.closed.connect(func() -> void:
		_flyout.clear()
		show_state())
	show_state()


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
	# More lit while its flyout is open or one of its tools is on.
	if _more != null:
		var lit: bool = not _flyout.is_empty()
		for item: Array in _more.get_meta("folded", []):
			lit = lit or commands.ticked(str(item[0])) == 1
		if _more.button_pressed != lit:
			_more.set_pressed_no_signal(lit)


## Its pictures alone, a smaller button each, where the model's room is too
## short for the words under them (a laptop's 720 with the making tools at
## the foot): the words stay in each tooltip and what a screen reader says.
func set_compact(compact: bool) -> void:
	if compact == _compact:
		return
	_compact = compact
	for button: Button in _buttons.values() + ([_more] if _more != null else []):
		button.text = "" if compact else str(button.get_meta("caption", ""))
		button.custom_minimum_size.y = 36.0 if compact else 44.0
	reset_size()


## Each button by the name a browser check presses it by: "tool_" and its
## command, as the old toolbar's were; More's, and its folded tools' while
## its flyout is open.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for command: String in _buttons:
		out["tool_" + command] = _buttons[command]
	if _more != null:
		out["tool_more"] = _more
	for command: String in _flyout:
		if is_instance_valid(_flyout[command]):
			out["tool_" + command] = _flyout[command]
	return out
