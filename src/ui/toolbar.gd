## The row of tools under the menus, made from the command registry.
##
## Labelled groups, as Commands.TOOLBAR lists them: the file, the history,
## then the tools by what a click does with them (Select, Place, Transform,
## Colour), the model, the view and the steps. Each button is a command's
## (Commands): its picture, a tooltip of its words, its key and its help,
## and it runs the same command its menu row and its key run (Shell.run).
## The tool in use is the one that stays lit.
##
## On a screen too narrow for all of it, the groups' captions go first, then
## the groups that are also in the menus, least used first, so the row never
## runs off the side: the tools and the file stay.
##
## Its look is the theme's: the buttons are ToolButton, the captions
## SectionHeader and the choosers Field (themecore's type variations). Until
## the project's theme has those, each is dressed as it was ([method _face]).
class_name Toolbar
extends PanelContainer

const TOOLS := "res://assets/ui/tools/"
const BUTTON := 30.0
const ICON := 20.0

## A button's face in each state, where no theme gives one: nothing until
## pointed at, and the tool in use lit.
const FACES := {
	"normal": Color(1, 1, 1, 0.0),
	"hover": Color(1, 1, 1, 0.12),
	"pressed": Color(0.36, 0.6, 1.0, 0.38),
	"disabled": Color(1, 1, 1, 0.0),
	"focus": Color(1, 1, 1, 0.0),
}

## The toolbar's items that are no command, by the name a browser test
## presses them by ("tool_history"): Commands.TOOLBAR's ">" and "@" items.
const KEYS: Dictionary = {">history": "history", ">select_by": "select", "@snap": "snap",
	"@turn": "turn"}

## 1 LDU and 22.5° and 1° as LDCad's fine grid, Studio's Fine and LeoCAD's
## 22.5° have them (lduinspector, APP_UX15 F4): the finest step was ½ plate.
const SNAP_CHOICES: Array = [["stud", "Stud"], ["half", "½ stud"],
	["half_plate", "½ plate"], ["free", "Free"], ["ldu", "1 LDU"]]
const TURN_CHOICES: Array = [90.0, 45.0, 22.5, 15.0, 5.0, 1.0]


## A turn step as the pickers write it: "90°", "22.5°". Rounded to a whole
## degree, 22.5° read "23°".
static func turn_said(degrees: float) -> String:
	return degrees_said(degrees) + "°"


## Its number alone, "22.5", for a sentence's "%s°" (the languages' "%d°"
## takes whole numbers only).
static func degrees_said(degrees: float) -> String:
	return ("%.1f" % degrees).trim_suffix(".0")

var shell: Shell

var _row: HBoxContainer
var _buttons: Dictionary = {}   ## command or chooser -> Control
## [priority, Array[Control] including its line and caption, its caption]
var _groups: Array = []
var _snap: OptionButton
var _turn: OptionButton
var _tools := ButtonGroup.new()
var _drawn_at: float = 0.0
var _looked_at: int = 0


## Whether the project's theme dresses [param variation] of [param base]:
## [param control] given the variation either way, so a theme that comes
## later applies to it unchanged.
static func themed(control: Control, variation: StringName, base: StringName) -> bool:
	control.theme_type_variation = variation
	var theme: Theme = ThemeDB.get_project_theme()
	return theme != null and theme.is_type_variation(variation, base)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not themed(self, &"Toolbar", &"PanelContainer"):
		var backing := StyleBoxFlat.new()
		backing.bg_color = Color(0.135, 0.145, 0.17, 0.97)
		backing.border_color = Color(1, 1, 1, 0.08)
		backing.border_width_bottom = 1
		backing.border_width_top = 1
		backing.content_margin_left = 8
		backing.content_margin_right = 8
		backing.content_margin_top = 3
		backing.content_margin_bottom = 3
		add_theme_stylebox_override("panel", backing)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 2)
	add_child(_row)
	for group: Array in Commands.TOOLBAR:
		var members: Array[Control] = []
		if _row.get_child_count() > 0:
			var line := VSeparator.new()
			line.add_theme_constant_override("separation", 10)
			line.modulate = Color(1, 1, 1, 0.45)
			_row.add_child(line)
			members.append(line)
		var caption := Label.new()
		caption.text = str(group[0])
		caption.name = "group_" + str(group[0]).to_lower()
		if not themed(caption, &"SectionHeader", &"Label"):
			caption.add_theme_font_size_override("font_size", 11)
			caption.modulate = Color(1, 1, 1, 0.55)
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_row.add_child(caption)
		members.append(caption)
		for item: Array in group[2]:
			var made: Control = _item(str(item[0]), str(item[1]))
			made.set_meta("group", str(group[0]))
			_row.add_child(made)
			members.append(made)
		_groups.append([int(group[1]), members, caption])
	shell.verbs.mode_changed.connect(func(_mode: String) -> void: _show_state())
	get_viewport().size_changed.connect(_draw_icons)
	get_viewport().size_changed.connect(_fit, CONNECT_DEFERRED)
	resized.connect(_fit, CONNECT_DEFERRED)
	_draw_icons.call_deferred()
	_fit.call_deferred()
	_show_state.call_deferred()


func _item(item: String, icon: String) -> Control:
	var name: String = str(KEYS.get(item, item))
	if name == "snap":
		_snap = _chooser(icon)
		for choice: Array in SNAP_CHOICES:
			_snap.add_item(str(choice[1]))
		_snap.item_selected.connect(func(index: int) -> void:
			shell.set_snap(str(SNAP_CHOICES[index][0])))
		var says: String = str(Commands.BAR_ITEMS[item][1])
		_snap.tooltip_text = "Snap\n" + says
		# Said as "Snap: Stud", the choice after its name.
		_snap.accessibility_name = "Snap"
		_snap.accessibility_description = says
		_buttons["snap"] = _snap
		return _snap
	if name == "turn":
		_turn = _chooser(icon)
		for degrees: float in TURN_CHOICES:
			_turn.add_item(turn_said(degrees))
		_turn.item_selected.connect(func(index: int) -> void:
			shell.set_turn_step(TURN_CHOICES[index]))
		_turn.accessibility_description = Keymap.filled(str(Commands.BAR_ITEMS[item][1]), true)
		_buttons["turn"] = _turn
		_tell("turn")
		return _turn
	var button: Button
	if name == "history":
		var menu := MenuButton.new()
		var steps: PopupMenu = menu.get_popup()
		steps.about_to_popup.connect(func() -> void:
			shell._fill_history(steps)
			_open_below(menu, steps))
		steps.id_pressed.connect(func(id: int) -> void:
			shell.attend("history", shell.verbs.go_back.bind(id + 1)))
		button = menu
	elif name == "select":
		var menu := MenuButton.new()
		# Its rows' keys are the keymap's, as the menus' are (Shell._menu):
		# answered here too, Alt-C with nothing selected ran Same colour
		# from this menu, greyed and silent, and never reached the keys.
		menu.set_disable_shortcuts(true)
		var choices: PopupMenu = menu.get_popup()
		shell._fill(choices, Commands.SUBMENUS["select_by"] + ["-", "select_all", "select_none"])
		choices.id_pressed.connect(shell._on_id)
		choices.about_to_popup.connect(func() -> void:
			shell._refresh(choices)
			_open_below(menu, choices))
		button = menu
	else:
		button = Button.new()
		button.pressed.connect(func() -> void: shell.run(name))
	if name.begins_with("mode_"):
		button.toggle_mode = true
		button.button_group = _tools
	# A setting that is on is drawn pressed: by the theme's ToolButton as a
	# toggle, else by the face swapped in [method _show_state].
	var command: Commands.Command = shell.command(name)
	if _face(button) and command != null and command.ticked.is_valid():
		button.toggle_mode = true
	button.set_meta("icon", icon)
	_buttons[name] = button
	_tell(name)
	return button


## A button's tooltip and what a screen reader says on it: its command's
## words and key ("Select tool, V"), then its help. Told again when the keys
## change (Keymap): a key set in the keys sheet is the one shown.
func _tell(name: String) -> void:
	var button: Control = _buttons[name]
	if name == "turn":
		var turn: String = shell.key_words("rotate_held")
		button.tooltip_text = "Turn step%s\n%s" % [("   " + turn) if not turn.is_empty() else "",
			Keymap.filled(str(Commands.BAR_ITEMS["@turn"][1]), true)]
		button.accessibility_name = "Turn step" + ((", " + turn) if not turn.is_empty() else "")
		return
	if name == "snap":
		return
	var command: Commands.Command = shell.command(name)
	var words: String
	var says: String
	if command != null:
		words = command.label()
		says = command.tip
	else:
		var item: Array = Commands.BAR_ITEMS[KEYS.find_key(name)]
		words = str(item[0])
		says = Keymap.filled(str(item[1]), true)
	var key: String = shell.key_words(name)
	button.tooltip_text = "%s%s%s" % [words, ("   " + key) if not key.is_empty() else "",
		("\n" + says) if not says.is_empty() else ""]
	button.accessibility_name = words + ((", " + key) if not key.is_empty() else "")
	button.accessibility_description = says


func tell_keys() -> void:
	for name: String in _buttons:
		_tell(name)
		_buttons[name].remove_meta("for_part")


## A tool button's size and ways; its face the theme's ToolButton (true) or,
## with no such theme yet, its own (false).
func _face(button: Button) -> bool:
	# Tab and the arrows reach it; a click leaves the keys with the model,
	# or the next press of the space bar would run whatever was clicked.
	FocusGuard.by_keyboard(button)
	button.custom_minimum_size = Vector2(BUTTON, BUTTON)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = false
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if themed(button, &"ToolButton", &"Button"):
		return true
	for state: String in FACES:
		var face := StyleBoxFlat.new()
		face.bg_color = FACES[state]
		face.set_corner_radius_all(5)
		face.set_content_margin_all(4)
		if state == "pressed":
			face.border_color = Color(0.56, 0.74, 1.0, 0.9)
			face.set_border_width_all(1)
		button.add_theme_stylebox_override(state, face)
	button.add_theme_stylebox_override("focus", FocusGuard.ring())
	# A lit tool stays lit under the pointer.
	button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
	return false


func _chooser(icon: String) -> OptionButton:
	var chooser := OptionButton.new()
	FocusGuard.by_keyboard(chooser)
	chooser.fit_to_longest_item = true
	chooser.custom_minimum_size = Vector2(0, BUTTON)
	chooser.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chooser.set_meta("icon", icon)
	if themed(chooser, &"Field", &"OptionButton"):
		return chooser
	chooser.add_theme_font_size_override("font_size", 13)
	chooser.add_theme_stylebox_override("focus", FocusGuard.ring())
	for state: String in ["normal", "hover", "pressed"]:
		var face := StyleBoxFlat.new()
		face.bg_color = Color(1, 1, 1, 0.06 if state == "normal" else 0.12)
		# Its edge 3:1 on the bar (Look.OUTLINE); at 12% white it was 2.8:1.
		face.border_color = Look.OUTLINE
		face.set_border_width_all(1)
		face.set_corner_radius_all(5)
		face.content_margin_left = 6
		face.content_margin_right = 6
		face.content_margin_top = 2
		face.content_margin_bottom = 2
		chooser.add_theme_stylebox_override(state, face)
	return chooser


## A menu dropped under its button and kept inside the window.
func _open_below(button: Control, menu: PopupMenu) -> void:
	var scale: Vector2 = button.get_global_transform_with_canvas().get_scale()
	menu.reset_size()
	var at: Vector2 = button.get_screen_position() + Vector2(0.0, button.size.y * scale.y + 4.0)
	var room: float = get_viewport().get_visible_rect().size.x * scale.x
	at.x = minf(at.x, maxf(room - menu.size.x - 8.0, 0.0))
	menu.position = Vector2i(at)


## The icons at the screen's own density: sharp at 1x and at 2x alike.
func _draw_icons() -> void:
	var density: float = Icons.density(self)
	if is_equal_approx(density, _drawn_at):
		return
	_drawn_at = density
	for name: String in _buttons:
		var button: Button = _buttons[name]
		var texture: ImageTexture = Icons.icon_for(
			TOOLS + str(button.get_meta("icon")) + ".svg", ICON, density)
		if button is OptionButton:
			# A chooser shows the picture of the item chosen, so every item
			# carries it.
			var chooser: OptionButton = button
			for index: int in chooser.item_count:
				chooser.set_item_icon(index, texture)
			chooser.select(chooser.selected)
		else:
			button.icon = texture
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## The fewest captions the row shows: under this many, a caption or two over
## a few groups read as stray words (a lone "Colour" at 1280), so none.
const CAPTIONS_LEAST := 4


## Fold the captions of the groups least needed first, all of them once
## fewer than [constant CAPTIONS_LEAST] would stay, then the groups least
## needed first, until the row fits the window.
func _fit() -> void:
	var room: float = get_viewport().get_visible_rect().size.x - 16.0
	# Least needed first; of two alike, the later in the row.
	var order: Array = range(_groups.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var by: int = int(_groups[a][0]) - int(_groups[b][0])
		return by < 0 if by != 0 else a > b)
	for group: Array in _groups:
		for control: Control in group[1]:
			control.visible = true
	var wide: float = _row.get_combined_minimum_size().x
	var captions: int = _groups.size()
	for at: int in order:
		if wide <= room and captions >= CAPTIONS_LEAST:
			break
		var caption: Control = _groups[at][2]
		wide -= caption.get_combined_minimum_size().x + 2.0
		caption.visible = false
		captions -= 1
	for at: int in order:
		var group: Array = _groups[at]
		if wide <= room:
			break
		for control: Control in group[1]:
			if control.visible:
				wide -= control.get_combined_minimum_size().x + 2.0
				control.visible = false


## Lit, ticked and greyed as things stand. Read a few times a second, which
## is often enough for a button and cheap.
func _process(_delta: float) -> void:
	# Hidden, as on a phone, whose own row shows the tools: lit and unlit
	# for nobody, five times a second, which on a phone turning a model at
	# a quarter speed was every frame (idleframes). Shown again, the first
	# frame looks at once, the last look being long past.
	if not is_visible_in_tree():
		# Shown again, it is drawn, and a drawn frame wakes it (Wake).
		Wake.rest(self)
		return
	var now: int = Time.get_ticks_msec()
	if now - _looked_at < 200:
		return
	_looked_at = now
	_show_state()
	# Asleep once it has looked since the last thing that happened settled.
	if not Wake.owed(_looked_at):
		Wake.rest(self)


func _show_state() -> void:
	if shell == null:
		return
	for name: String in _buttons:
		var button: Button = _buttons[name]
		if button is OptionButton:
			continue
		var usable: bool = name in ["history", "select"] or shell.can(name)
		if button.disabled == usable:
			button.disabled = not usable
			button.modulate = Color(1, 1, 1, 1.0 if usable else 0.38)
		if button.toggle_mode or name.begins_with("mode_"):
			button.set_pressed_no_signal(shell.ticked(name) == 1)
		elif shell.ticked(name) >= 0:
			# A setting that is on is drawn as pressed, without being a toggle.
			var lit: bool = shell.ticked(name) == 1
			if bool(button.get_meta("lit", false)) != lit:
				button.set_meta("lit", lit)
				button.add_theme_stylebox_override("normal",
					button.get_theme_stylebox("pressed") if lit else _plain())
	# The Place button names the part it puts back in hand, under its words.
	var place: Button = _buttons.get("mode_place")
	var held: String = shell.builder.held_part
	if place != null and str(place.get_meta("for_part", "")) != held:
		place.set_meta("for_part", held)
		var info: PartLibrary.PartInfo = shell.library.parts.get(held)
		var command: Commands.Command = shell.command("mode_place")
		var key: String = shell.key_words("mode_place")
		place.tooltip_text = "%s%s\n%s: %s" % [command.label(), ("   " + key) if not key.is_empty() else "",
			PartWords.shown(info.name, info.id) if info != null else held, command.tip]
		place.accessibility_name = command.label() + ((", " + key) if not key.is_empty() else "")
	var snap_at: int = SNAP_CHOICES.map(func(c: Array) -> String: return str(c[0])).find(
		shell.verbs.snap)
	if _snap != null and snap_at >= 0 and _snap.selected != snap_at:
		_snap.select(snap_at)
	var turn_at: int = TURN_CHOICES.find(shell.verbs.turn_step)
	if _turn != null and turn_at >= 0 and _turn.selected != turn_at:
		_turn.select(turn_at)


func _plain() -> StyleBoxFlat:
	var face := StyleBoxFlat.new()
	face.bg_color = FACES["normal"]
	face.set_corner_radius_all(5)
	face.set_content_margin_all(4)
	return face


## Where each control is, for a browser test to press it the way a person
## does: "new", "save", "open", and "tool_" and the command for the rest.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for name: String in _buttons:
		var key: String = name if name in ["new", "open", "save"] else "tool_" + name
		out[key] = _buttons[name]
	# The booklet's own flow presses "instructions" (tools/web).
	if _buttons.has("instructions"):
		out["instructions"] = _buttons["instructions"]
	return out


## Each group by its caption and the commands in it, as shown now: what a
## check or the docs read the toolbar by.
func groups_shown() -> Array:
	var out: Array = []
	for group: Array in _groups:
		var caption: Label = group[2]
		var items: Array = []
		for control: Control in group[1]:
			if control != caption and not control is VSeparator:
				items.append([_buttons.find_key(control), control.visible])
		out.append([caption.text, caption.visible, items])
	return out
