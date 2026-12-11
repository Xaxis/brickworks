## The tool bar under the app bar (studio2, 12-07; docs/STUDIO_LAYOUT.md): one
## fixed row 56 high across the window, never over the model. The tools in
## the hand's order (Select, Place, Move, Rotate, Hinge, Connect), then what
## is done to parts (Paint, Clone, Hide, Delete), then what a part snaps to
## and how far a turn goes; at its right end what is made from the model
## (Steps, Stability, Booklet, Render). Each is a command of the registry
## (Commands.TOOLBAR gives its picture), its picture over its word; the tool
## on is raised with the accent's line under it. Narrower, the words go and the
## pictures stay, the words in their tooltips, then Snap's and Turn's names, as
## the frame's one table of folds says (Folds, narrowfit).
##
## It replaced the rail floating down the model's left and the two groups
## floating at its foot (studioshell), which the owner called disorganized
## beside every other CAD program (12-07).
extends PanelContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")
## What folds as the window narrows (narrowfit): the frame's one table.
const Folds := preload("res://src/ui/studio/folds.gd")

## The rows, in the layout's order: each a group of commands, the pickers
## between the second and the last.
const TOOLS: Array[String] = ["mode_select", "mode_place", "mode_wall", "mode_roof", "mode_move",
	"mode_rotate", "mode_hinge", "mode_connect"]
const EDITS: Array[String] = ["mode_paint", "mode_clone", "mode_hide", "mode_delete"]
## Booklet opens the Booklet's page tools beside the model (stepsbar), Print
## instructions… among them; it printed at once.
const MAKING: Array[String] = ["timeline", "stability", "booklet_tools", "render"]
## Simple's few, in the same bar (set_simple): what is done to the brick
## chosen, and framing the model. Run as Simple runs them (run_simple).
const SIMPLE_TOOLS: Array[String] = ["rotate_held", "duplicate", "delete", "fit"]
## Pictures the registry's toolbar does not name (Commands.TOOLBAR).
const PICTURES: Dictionary = {"stability": "stability", "booklet_tools": "booklet", "rotate_held": "rotate",
	"duplicate": "clone",
	"delete": "delete", "fit": "fit"}
const TALL := 56.0
## A tool, its picture over its word: the size scale's 48 (lookrules; it was
## 46, off the 4-unit grid), 4 above and below it in the bar's 56.
const TOOL := Vector2(58, 48)
const TOOL_NARROW := Vector2(40, 48)
## The narrowest windows' (Folds tools_tight): the picture alone, 36 across.
const TOOL_TIGHT := Vector2(36, 48)
var _tight: bool = false

var commands: RefCounted
var shell: Shell
## Every tool and making button by its command.
var buttons: Dictionary = {}
var snap_picker: Button
var turn_picker: Button
var _menu: PopupMenu
var _worded: int = -1
## Simple's way to run a command and to say whether it can run now
## (SimpleLayer.run_command; its acts_on), set by Main.
var run_simple: Callable
var simple_can: Callable
## Full's groups, lines and pickers, and Simple's group: one shown at a time.
var _full_pieces: Array[Control] = []
## The groups a window under the frame's least width folds into More, and
## the lines before them (Folds making_more, edits_more, pickers_more).
var _edits_group: Control
var _line_edits: Control
var _pickers_group: Control
var _line_pickers: Control
var _making_group: Control
## More at the bar's right end: what folded into it, in a menu under it
## (Folds making_more, edits_more, pickers_more). Under 760 across the bar
## stood 702 wide in a 390 window, and the whole window's column with it, the
## app bar, the room and the status bar run off the right edge (reds11's
## room_steady, walkfix).
var _more: Button
var _more_holder: Control
var _more_menu: PopupMenu
## The More menu's rows: id -> command.
var _more_ids: Array[String] = []
var _simple_group: Control
var _simple_buttons: Dictionary = {}
var simple: bool = false


func _ready() -> void:
	name = "ToolBar"
	StudioLook.dress(self, &"FrameBar")
	custom_minimum_size = Vector2(0, TALL)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.name = "ToolRow"
	row.theme_type_variation = &"FrameRow"
	add_child(row)
	_full_pieces.append(_group(row, TOOLS, buttons))
	_line_edits = _line(row)
	_full_pieces.append(_line_edits)
	_edits_group = _group(row, EDITS, buttons)
	_full_pieces.append(_edits_group)
	_line_pickers = _line(row)
	_full_pieces.append(_line_pickers)
	var pickers := HBoxContainer.new()
	pickers.name = "Pickers"
	pickers.theme_type_variation = &"PickerRow"
	pickers.alignment = BoxContainer.ALIGNMENT_CENTER
	_pickers_group = _padded(pickers)
	_full_pieces.append(_pickers_group)
	row.add_child(_pickers_group)
	snap_picker = _picker(pickers, "snap", "Snap", "snap")
	turn_picker = _picker(pickers, "turn", "Turn", "angle")
	_simple_group = _group(row, SIMPLE_TOOLS, _simple_buttons)
	_simple_group.visible = false
	var push := Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(push)
	_making_group = _group(row, MAKING, buttons)
	_full_pieces.append(_making_group)
	_more_holder = _padded(_make_more())
	_more_holder.visible = false
	row.add_child(_more_holder)
	get_viewport().size_changed.connect(_fit)
	minimum_size_changed.connect(_refit_if_changed)
	_fit()
	show_state()
	_tint()


## Simple's bar or Full's, in the same place (docs/STUDIO_LAYOUT.md, Simple).
func set_simple(yes: bool) -> void:
	simple = yes
	for piece: Control in _full_pieces:
		piece.visible = not yes
	if _simple_group != null:
		_simple_group.visible = yes
	show_state()
	_fit()


## A group of tools, each its picture over its word, into [param into] by
## command; its holder, added to [param row].
func _group(row: HBoxContainer, names: Array[String], into: Dictionary) -> Control:
	var group := HBoxContainer.new()
	group.theme_type_variation = &"ToolGroupRow"
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	for command: String in names:
		var button := ToolButton.new()
		button.name = "tool_" + command
		StudioLook.dress(button, &"FrameTool")
		# Tab and the arrows reach it, the theme's focus ring round it, and
		# Return or the space bar press it; a click leaves the keys with the
		# model (toolcolumn: no tool could be reached by keys).
		FocusGuard.by_keyboard(button)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size = TOOL
		button.picture = StudioLook.icon(_picture(command), 18.0, self)
		button.toggle_mode = commands.ticked(command) >= 0
		button.set_meta("words", commands.label(command))
		button.tooltip_text = commands.tip(command)
		# Its words and its key to a screen reader, "Select tool, V", as the
		# registry's old bar said them: the words it shows, so the Steps
		# button is said "Steps", never "Timeline" (uxaudit6 #3).
		var keys: String = commands.key(command)
		button.accessibility_name = commands.label(command) if keys.is_empty() \
			else "%s, %s" % [commands.label(command), keys]
		var simple_one: bool = into == _simple_buttons
		if command == "mode_rotate":
			var turn_key: String = commands.key("rotate_held")
			button.tooltip_text += "\n" + (tr("With a part in hand, it turns that part a quarter, as %s does.")
				% turn_key if not turn_key.is_empty() else tr("With a part in hand, it turns that part a quarter."))
		button.pressed.connect(_press_command.bind(command, simple_one))
		group.add_child(button)
		into[command] = button
	var holder: MarginContainer = _padded(group)
	row.add_child(holder)
	return holder


## [param command] pressed, on the bar or in its More: Simple's own way for
## Simple's ([param simple_one]).
func _press_command(command: String, simple_one: bool = false) -> void:
	if simple_one and run_simple.is_valid():
		run_simple.call(command)
	elif command == "mode_rotate" and _hand_full():
		# A part in hand from Parts: Rotate turns it, as R does, and
		# the hand keeps it. Choosing the Rotate tool put it away,
		# and the press turned nothing (firstbuild4: Build your first
		# model's turn, by clicks alone).
		shell.run_key("rotate_held")
	else:
		commands.run(command)
	show_state()


## More, a tool's size with its picture alone: a press drops what folded
## into it under it.
func _make_more() -> Button:
	var button := ToolButton.new()
	button.name = "tool_more"
	StudioLook.dress(button, &"FrameTool")
	FocusGuard.by_keyboard(button)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = TOOL_TIGHT
	button.picture = StudioLook.icon("more", 18.0, self)
	button.tooltip_text = "More tools"
	button.accessibility_name = "More tools"
	button.pressed.connect(_open_more)
	_more = button
	return button


## What folded into More, in the bar's order, under it: Paint, Clone, Hide
## and Delete; Snap and Turn, each its choices; Steps, Stability, Booklet and
## Render. Each as the bar has it: greyed where it cannot run, ticked where
## it is on.
func _open_more() -> void:
	if _more_menu == null:
		_more_menu = PopupMenu.new()
		_more_menu.name = "tool_more_menu"
		BwMenu.dress(_more_menu)
		add_child(_more_menu)
		_more_menu.id_pressed.connect(func(id: int) -> void:
			if id >= 0 and id < _more_ids.size():
				_press_command(_more_ids[id]))
	_more_menu.clear()
	for child: Node in _more_menu.get_children():
		_more_menu.remove_child(child)
		child.queue_free()
	_more_ids.clear()
	var groups: Array = []
	if Folds.on(&"edits_more"):
		groups.append(EDITS)
	if Folds.on(&"pickers_more"):
		groups.append(["@snap", "@turn"])
	if Folds.on(&"making_more"):
		groups.append(MAKING)
	for group: Array in groups:
		if _more_menu.item_count > 0:
			_more_menu.add_separator()
		for command: String in group:
			if command.begins_with("@"):
				_add_picker_menu(command.substr(1))
				continue
			if not buttons.has(command):
				continue
			var at: int = _more_menu.item_count
			_more_menu.add_item(tr(commands.label(command)), _more_ids.size())
			_more_ids.append(command)
			_more_menu.set_item_icon(at, StudioLook.icon(_picture(command), 16.0, self))
			_more_menu.set_item_tooltip(at, commands.tip(command))
			_more_menu.set_item_disabled(at, not commands.can(command))
			if (buttons[command] as Button).toggle_mode:
				_more_menu.set_item_as_checkable(at, true)
				_more_menu.set_item_checked(at, commands.ticked(command) == 1)
	BwMenu.tint(_more_menu)
	_more_menu.reset_size()
	var at_rect: Rect2 = _more.get_global_rect()
	var room: float = get_viewport().get_visible_rect().size.x
	var x: float = clampf(at_rect.end.x - float(_more_menu.size.x), 0.0, maxf(room - float(_more_menu.size.x), 0.0))
	_more_menu.popup(Rect2i(Vector2i(roundi(x), roundi(at_rect.end.y + 4.0)), Vector2i.ZERO))


## Snap's or Turn's choices as a submenu of More, the one now ticked.
func _add_picker_menu(kind: String) -> void:
	var sub := PopupMenu.new()
	sub.name = "tool_more_" + kind
	BwMenu.dress(sub)
	if kind == "snap":
		for n: int in Toolbar.SNAP_CHOICES.size():
			sub.add_radio_check_item(tr(str(Toolbar.SNAP_CHOICES[n][1])), n)
			sub.set_item_checked(n, shell.verbs.snap == str(Toolbar.SNAP_CHOICES[n][0]))
	else:
		for n: int in Toolbar.TURN_CHOICES.size():
			sub.add_radio_check_item("%d°" % roundi(Toolbar.TURN_CHOICES[n]), n)
			sub.set_item_checked(n, is_equal_approx(shell.verbs.turn_step, Toolbar.TURN_CHOICES[n]))
	sub.id_pressed.connect(func(id: int) -> void:
		if kind == "snap":
			shell.set_snap(str(Toolbar.SNAP_CHOICES[id][0]))
		else:
			shell.set_turn_step(Toolbar.TURN_CHOICES[id])
		show_state())
	var picker: Button = snap_picker if kind == "snap" else turn_picker
	var value: Label = picker.find_child("Value", true, false) as Label if picker != null else null
	_more_menu.add_submenu_node_item("%s: %s" % [tr("Snap" if kind == "snap" else "Turn"),
		value.text if value != null else ""], sub)
	_more_menu.set_item_icon(_more_menu.item_count - 1, StudioLook.icon("snap" if kind == "snap" else "angle",
		16.0, self))


## Whether a part is in hand to put down: taken from Parts, or a copy carried.
func _hand_full() -> bool:
	if shell == null or shell.verbs == null:
		return false
	return (shell.verbs.mode == "place" and not shell.builder.held_part.is_empty()) \
		or shell.builder.is_carrying()


## A line between groups, the bars' own.
func _line(row: HBoxContainer) -> Control:
	var line := VSeparator.new()
	line.theme_type_variation = &"FrameLineV"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	return line


## [param inner] with the room the layout gives a group either side.
func _padded(inner: Control) -> MarginContainer:
	var pad := MarginContainer.new()
	pad.theme_type_variation = &"ToolGroupPad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(inner)
	return pad


## The registry's picture for [param command] (Commands.TOOLBAR).
static func _picture(command: String) -> String:
	if PICTURES.has(command):
		return str(PICTURES[command])
	for group: Array in Commands.TOOLBAR:
		for item: Array in group[2]:
			if str(item[0]) == command:
				return str(item[1])
	return "tip"


## Snap or Turn: its picture, its name muted, what it is now, a chevron; a
## press drops its choices under it.
func _picker(into: HBoxContainer, kind: String, words: String, picture: String) -> Button:
	var button := Button.new()
	button.name = "picker_" + kind
	StudioLook.dress(button, &"FramePicker")
	FocusGuard.by_keyboard(button)
	button.accessibility_name = words
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Its keys filled ({rotate_held} is R), and again when they change: the
	# raw "{rotate_held}" showed here (uxaudit3 item 6).
	Keymap.tell(button, tr(str(Commands.BAR_ITEMS["@" + kind][1])) if Commands.BAR_ITEMS.has("@" + kind)
		else tr(words))
	var row := HBoxContainer.new()
	row.theme_type_variation = &"PickerRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	button.add_child(row)
	var pad_left := Control.new()
	pad_left.custom_minimum_size = Vector2(3, 0)
	pad_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pad_left)
	row.add_child(_picture_rect(picture, 16.0, &"ink"))
	var name_label := Label.new()
	name_label.name = "Name"
	name_label.text = words
	name_label.theme_type_variation = &"PanelNote"
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	var value := Label.new()
	value.name = "Value"
	value.theme_type_variation = &"PanelTitle"
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value)
	row.add_child(_picture_rect("chevron_down", 14.0, &"ink_faint"))
	var pad_right := Control.new()
	pad_right.custom_minimum_size = Vector2(3, 0)
	pad_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pad_right)
	row.minimum_size_changed.connect(func() -> void:
		button.custom_minimum_size = Vector2(row.get_combined_minimum_size().x, BwTokens.CONTROL))
	button.custom_minimum_size = Vector2(row.get_combined_minimum_size().x, BwTokens.CONTROL)
	button.pressed.connect(func() -> void: open_picker(kind))
	into.add_child(button)
	return button


func _picture_rect(picture: String, tall: float, _ink: StringName) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = StudioLook.icon(picture, tall, self)
	rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Tinted as the picker's words are, light or dark.
	rect.set_meta("ink", _ink)
	_tinted.append(rect)
	return rect


## The pickers' pictures, tinted with the theme's ink as it changes.
var _tinted: Array[TextureRect] = []


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_tint()
	# Other words are other widths: folded again to them (Settings, Language).
	elif what == NOTIFICATION_TRANSLATION_CHANGED and snap_picker != null:
		_fit.call_deferred()


func _tint() -> void:
	for rect: TextureRect in _tinted:
		var faint: bool = StringName(rect.get_meta("ink", &"ink")) == &"ink_faint"
		rect.self_modulate = get_theme_color(&"font_disabled_color" if faint else &"font_color", &"FramePicker")


## Snap's or Turn's choices dropped under its picker, the one now ticked.
func open_picker(kind: String) -> void:
	if _menu == null:
		_menu = PopupMenu.new()
		_menu.name = "picker_menu"
		add_child(_menu)
		_menu.id_pressed.connect(func(id: int) -> void:
			if id < 100:
				shell.set_snap(str(Toolbar.SNAP_CHOICES[id][0]))
			else:
				shell.set_turn_step(Toolbar.TURN_CHOICES[id - 100])
			show_state())
	_menu.clear()
	var under: Button = snap_picker if kind == "snap" else turn_picker
	if kind == "snap":
		for n: int in Toolbar.SNAP_CHOICES.size():
			_menu.add_radio_check_item(tr(str(Toolbar.SNAP_CHOICES[n][1])), n)
			_menu.set_item_checked(_menu.item_count - 1, shell.verbs.snap == str(Toolbar.SNAP_CHOICES[n][0]))
	else:
		for n: int in Toolbar.TURN_CHOICES.size():
			_menu.add_radio_check_item("%d°" % roundi(Toolbar.TURN_CHOICES[n]), 100 + n)
			_menu.set_item_checked(_menu.item_count - 1,
				is_equal_approx(shell.verbs.turn_step, Toolbar.TURN_CHOICES[n]))
	_menu.reset_size()
	var at: Rect2 = under.get_global_rect()
	_menu.popup(Rect2i(Vector2i(roundi(at.position.x), roundi(at.end.y + 4.0)), Vector2i.ZERO))


## Folded as the frame's table says for the window's width (Folds): the
## tools' words, then Snap's and Turn's names; and the next fold while the bar
## is still wider than the window, so no tool ever leaves it (narrowfit).
func _fit() -> void:
	_refit_asked = false
	if not is_inside_tree():
		return
	var room: float = get_viewport().get_visible_rect().size.x
	Folds.fit(&"tools", room, _apply_folds, func() -> bool: return get_combined_minimum_size().x <= room)
	_fitted_wide = get_combined_minimum_size().x


## The bar's width as it was last fitted, and whether a refit is on its way.
var _fitted_wide: float = -1.0
var _refit_asked: bool = false


## Folded again when the bar's own width moved since it was fitted, by words
## that came in after the fit: a language chosen refits at once (above), but
## Snap's and Turn's pickers take their new words' width at their row's own
## (deferred) signal, after that refit, so German left the bar 1325 wide at
## 1280 and the app bar and the right rail ran 21 past the window (reds10,
## languages_probe). The fit's own folds end at the width it recorded, so this
## asks again only for a change from outside it, once.
func _refit_if_changed() -> void:
	if _refit_asked or not is_inside_tree() or absf(get_combined_minimum_size().x - _fitted_wide) <= 0.5:
		return
	_refit_asked = true
	_fit.call_deferred()


## The words and the pickers' names as the folds hold now.
func _apply_folds() -> void:
	var worded: int = 0 if Folds.on(&"tool_words") else 1
	var tight: bool = worded == 0 and Folds.on(&"tools_tight")
	if worded != _worded or tight != _tight:
		_worded = worded
		_tight = tight
		for each: Dictionary in [buttons, _simple_buttons]:
			for command: String in each:
				var button: BwToolButton = each[command]
				button.word = tr(str(button.get_meta("words", ""))) if worded == 1 else ""
				button.custom_minimum_size = TOOL if worded == 1 else (TOOL_TIGHT if tight else TOOL_NARROW)
	# Wall and Roof, in the Tools menu's Tool and by their keys, where the bar
	# has no room for them (Folds house_tools).
	var house: bool = not Folds.on(&"house_tools")
	for command: String in ["mode_wall", "mode_roof"]:
		if buttons.has(command) and (buttons[command] as Control).visible != house:
			(buttons[command] as Control).visible = house
	# Under the frame's least width the groups after the tools fold into More,
	# the making first, then the edits, then Snap and Turn; the six tools stay.
	var edits_in: bool = Folds.on(&"edits_more")
	var pickers_in: bool = Folds.on(&"pickers_more")
	var making_in: bool = Folds.on(&"making_more")
	if not simple:
		_shown(_edits_group, not edits_in)
		_shown(_line_edits, not edits_in)
		_shown(_pickers_group, not pickers_in)
		_shown(_line_pickers, not pickers_in)
		_shown(_making_group, not making_in)
	_shown(_more_holder, not simple and (edits_in or pickers_in or making_in))
	# Snap's and Turn's words, their name and their choice: the picture and
	# the chevron stay, the choice in the tooltip and on the status line.
	var named: bool = not Folds.on(&"picker_words")
	for picker: Button in [snap_picker, turn_picker]:
		if picker == null:
			continue
		var changed: bool = false
		for called: String in ["Name", "Value"]:
			var label: Label = picker.find_child(called, true, false) as Label
			if label != null and label.visible != named:
				label.visible = named
				changed = true
		if changed:
			# At once, not on the row's (deferred) signal: the bar is measured
			# straight after (Folds.fit).
			var row: Control = picker.get_child(0) as Control
			picker.custom_minimum_size = Vector2(row.get_combined_minimum_size().x, BwTokens.CONTROL)
			var value: Label = picker.find_child("Value", true, false) as Label
			_say(picker, value.text if value != null else "")


func _shown(piece: Control, yes: bool) -> void:
	if piece != null and piece.visible != yes:
		piece.visible = yes


## Lit and greyed as things stand: the tool on, the timeline up; a command
## that cannot run now greyed. Snap's and Turn's choice now in their pickers.
func show_state() -> void:
	if commands == null:
		return
	if simple:
		for command: String in _simple_buttons:
			var usable: bool = bool(simple_can.call(command)) if simple_can.is_valid() else true
			var button: Button = _simple_buttons[command]
			if button.disabled == usable:
				button.disabled = not usable
		return
	for command: String in buttons:
		var button: Button = buttons[command]
		var usable: bool = commands.can(command)
		if button.disabled == usable:
			button.disabled = not usable
		if button.toggle_mode:
			var on: bool = commands.ticked(command) == 1
			if button.button_pressed != on:
				button.set_pressed_no_signal(on)
				button.queue_redraw()
	if shell == null or shell.verbs == null:
		return
	var snap_words: String = ""
	for choice: Array in Toolbar.SNAP_CHOICES:
		if str(choice[0]) == shell.verbs.snap:
			snap_words = str(choice[1])
	_say(snap_picker, snap_words)
	_say(turn_picker, "%d°" % roundi(shell.verbs.turn_step))


func _say(picker: Button, words: String) -> void:
	if picker == null:
		return
	var value: Label = picker.find_child("Value", true, false) as Label
	if value != null and value.text != words:
		value.text = words
	# Its choice in its tooltip while its words are folded (picker_words).
	if not picker.has_meta("tip"):
		picker.set_meta("tip", picker.tooltip_text)
	var tip: String = str(picker.get_meta("tip"))
	picker.tooltip_text = tip + "\n" + words if value != null and not value.visible and not words.is_empty() else tip


## Every control of the bar by the name a check presses it by.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	if simple:
		for command: String in _simple_buttons:
			out["simple_tool_" + command] = _simple_buttons[command]
		return out
	for command: String in buttons:
		out["tool_" + command] = buttons[command]
		out["studio_" + command] = buttons[command]
	# The Booklet, by the name the booklet's flows knew it by; its Print is
	# the panel's (StepsBar, booklet_print).
	if buttons.has("booklet_tools"):
		out["booklet"] = buttons["booklet_tools"]
	out["picker_snap"] = snap_picker
	out["picker_turn"] = turn_picker
	if _more_holder != null and _more_holder.visible:
		out["tool_more"] = _more
	return out


## A tool: the theme's FrameTool, its picture over its word (BwToolButton),
## with the accent's line under it while on.
class ToolButton extends BwToolButton:
	func _draw() -> void:
		super()
		if toggle_mode and button_pressed:
			var line: Color = get_theme_color(&"underline", &"FrameTool")
			draw_rect(Rect2(14.0, size.y - 4.0, maxf(size.x - 28.0, 4.0), 2.0), line)
