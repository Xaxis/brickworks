## The studio's frame in Full on a desktop's width (studioshell, 12-06): the
## model first, and the tools where the hand is.
##
## - One slim bar along the top: the mark, the menus, the model as a tab,
##   finding a command, undo and redo, Simple | Full, Share and Account
##   (ModelBar, laid out so).
## - The tools in one labelled rail floating down the left of the model
##   (ToolRail), in place of the bar of small pictures over it.
## - What can be done to the selection in a bar floating beside it
##   (SelectionBar).
## - The view's tools at the model's foot on the right, the ? for the keys
##   among them; making steps, instructions, a render and the parts list at
##   its foot on the left.
## - What the app says after an act in a note over the model's foot (Toast),
##   gone after a few seconds; the line along the window's foot only facts:
##   the count, whether it stands, the snap.
## - The parts down the left, only the parts; what is selected down the
##   right, its colour with it.
##
## It moves the app's own controls and adds its own; the work stays where
## it was (Shell's commands, the builder, the bin, the inspector). Mounted by
## Main once Shell has built the frame, never on a phone, whose frame is its
## own (PhoneShell) and the same system scaled.
extends Node

const StudioLook := preload("res://src/ui/studio/studio_look.gd")
const CommandsAdapter := preload("res://src/ui/studio/commands_adapter.gd")
const ToolRailScript := preload("res://src/ui/studio/tool_rail.gd")
const SelectionBarScript := preload("res://src/ui/studio/selection_bar.gd")

## A window shorter than this has the rail's pictures without their words.
const COMPACT_BELOW := 720

var app: Node
var shell: Shell
var commands: RefCounted
var rail: PanelContainer
var selection_bar: PanelContainer
var view_tools: PanelContainer
var make_tools: PanelContainer
## The newest note over the model's foot (a BwToast's face), for the room
## the model keeps (Main.model_cover); null while none shows.
var toast: Control:
	get:
		var shown: Array[BwToast] = BwToast.shown()
		return null if shown.is_empty() else shown.back().get_node_or_null(^"%Panel") as Control
var _over_model: Control
var _view_buttons: Dictionary = {}
var _make_buttons: Dictionary = {}
var _settings_menu: PopupMenu = null
## A shared model's viewer (Main._enter_view): none of the builder's tools, as
## the old toolbar was hidden there, the viewer having its own bar. The frame
## is mounted before the page says it is a viewer, and its rail, view tools
## and making tools stood over somebody else's model (share_flow, rel-m385).
var viewing: bool = false:
	set(value):
		viewing = value
		for piece: Control in [rail, selection_bar, view_tools, make_tools]:
			if piece != null:
				piece.visible = not value


## Lays the frame out over what Shell built in [param over_model], the
## model's room.
func mount(over_model: Control) -> void:
	name = "StudioFrame"
	add_to_group(BwTheme.FOLLOWS)
	commands = CommandsAdapter.new()
	commands.shell = shell
	# The old bar of pictures stays made, for what still reads it (its snap
	# and turn choosers' state), but is not shown: the rail and the bars here
	# are its every button.
	if shell.toolbar != null:
		shell.toolbar.visible = false

	rail = ToolRailScript.new()
	rail.commands = commands
	# At the model's top left, as Blender's and Photoshop's tools are: clear
	# of the making tools at its foot on a laptop's 720.
	over_model.add_child(rail)
	rail.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	shell.verbs.mode_changed.connect(func(_mode: String) -> void: rail.show_state())
	shell.builder.selection_changed.connect(func(_count: int) -> void: rail.show_state())

	selection_bar = SelectionBarScript.new()
	selection_bar.commands = commands
	selection_bar.builder = shell.builder
	selection_bar.camera = shell.camera
	selection_bar.world = shell.world
	selection_bar.library = shell.library
	selection_bar.bounds_of = func() -> AABB: return app.call("_selection_bounds")
	selection_bar.room_of = func() -> Rect2: return over_model.get_global_rect()
	# Not while the selection is lifted into hand to be put down elsewhere.
	selection_bar.allowed = func() -> bool:
		return not viewing and app.call("controls_layer") == &"full" and not shell.builder.holds_lift() \
			and not bool(app.call("radial_up"))
	selection_bar.open_more = shell.open_context
	over_model.add_child(selection_bar)

	# The registry's View group at the model's foot, and the key strip's ?.
	view_tools = _cluster("ViewTools", _toolbar_group("View") + [["panel_keys", ""]], _view_buttons, true)
	over_model.add_child(view_tools)
	view_tools.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	view_tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
	view_tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)

	# The registry's Steps group (the timeline, instructions, the parts list,
	# a render): what is made from the model, at its foot on the left.
	make_tools = _cluster("MakeTools", _toolbar_group("Steps"), _make_buttons, false)
	over_model.add_child(make_tools)
	make_tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
	make_tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	# Their words where the model's room has them beside the view's tools;
	# their pictures alone, the words in their tooltips, where it has not.
	over_model.resized.connect(_fit_foot.bind(over_model))
	_fit_foot.call_deferred(over_model)

	# What the app says after an act: the design system's toast (BwToast),
	# over the model's foot, clear of the line of facts under it and, in
	# Simple, of its tray.
	_over_model = over_model
	BwToast.keep_clear = _toast_foot
	shell.bar.said.connect(note)

	# The line along the foot: facts only. The snap and the turn, which were
	# the old bar's two choosers, are chosen from their fact there.
	shell.status.facts_only = true
	var settings: Label = shell.status.get("_settings")
	if settings != null:
		settings.mouse_filter = Control.MOUSE_FILTER_STOP
		settings.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		settings.tooltip_text = tr("What a part snaps to, and how far a turn goes: click to choose")
		settings.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				open_settings(settings.get_global_rect()))
	_show_view_state()
	shell.verbs.mode_changed.connect(func(_mode: String) -> void: _show_view_state())
	# The timeline comes up seconds after its press, its steps worked out
	# with no input to wake a look: lit the moment it shows or goes.
	var steps: Control = app.get("_steps")
	if steps != null:
		steps.visibility_changed.connect(_show_view_state)


## Lit and greyed as things stand, looked at five times a second while
## anything is happening, as the old bar of pictures looked at its own
## (Toolbar._process). The frame took that bar's place but looked only at
## its own presses: a slow command runs frames after its press (Shell.attend
## says it first), so Timeline clicked open read the timeline still shut and
## stayed unlit while it was up; and a key, a menu or the timeline's own
## Done turns these on and off with no press here at all.
func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _looked_at < 200:
		return
	_looked_at = now
	_show_view_state()
	if rail != null:
		rail.call("show_state")
	if not Wake.owed(_looked_at):
		Wake.rest(self)


## When the frame last looked at its buttons (ticks, ms).
var _looked_at: int = 0


## Light or dark changed (BwTheme.set_dark): the frame's every control, the
## top bar's, the rail's, the bars' and the line along the foot, dressed in
## the theme of the moment.
func retheme() -> void:
	if app != null:
		BwTheme.redress(app, [shell.bar])


## A group of the registry's toolbar (Commands.TOOLBAR) as [command, picture]
## pairs, its menus and choosers left out.
static func _toolbar_group(called: String) -> Array:
	for group: Array in Commands.TOOLBAR:
		if str(group[0]) == called:
			return (group[2] as Array).filter(func(item: Array) -> bool:
				return not str(item[0]).begins_with(">") and not str(item[0]).begins_with("@"))
	return []


## A row of buttons floating over the model, each [command, picture] from the
## registry. [param icons_only] draws the picture alone, its words in the
## tooltip; "" for a picture draws "?". A command that is on or off (Cut
## away, the timeline) is lit while it is on.
func _cluster(called: String, items: Array, into: Dictionary, icons_only: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = called
	StudioLook.dress(panel, &"FloatingBar")
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ToolRow"
	panel.add_child(row)
	for item: Array in items:
		var command: String = str(item[0])
		var button := Button.new()
		button.name = "studio_" + command
		button.theme_type_variation = &"IconButton"
		FocusGuard.by_keyboard(button)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.custom_minimum_size = Vector2(34, 34)
		var words: String = commands.label(command)
		if str(item[1]).is_empty():
			button.text = "?"
		else:
			button.icon = StudioLook.icon(str(item[1]), 18.0, panel)
		if not icons_only:
			button.text = words
			button.set_meta("words", words)
		button.toggle_mode = commands.ticked(command) >= 0
		button.tooltip_text = commands.tip(command)
		button.accessibility_name = button.tooltip_text
		button.pressed.connect(func() -> void:
			commands.run(command)
			_show_view_state())
		row.add_child(button)
		into[command] = button
	return panel


## The making tools' words shown while both rows fit across the model's foot
## with room between them, their pictures alone otherwise.
func _fit_foot(over_model: Control) -> void:
	if make_tools == null or view_tools == null:
		return
	var worded: bool = true
	var wide: float = make_tools.get_combined_minimum_size().x
	for command: String in _make_buttons:
		var button: Button = _make_buttons[command]
		if button.text.is_empty():
			worded = false
			button.text = tr(str(button.get_meta("words", "")))
	if not worded:
		wide = make_tools.get_combined_minimum_size().x
	var room: float = over_model.size.x - view_tools.get_combined_minimum_size().x - 12.0 * 2.0 - 24.0 \
		- (rail.get_combined_minimum_size().x + 12.0 if rail != null else 0.0)
	var keep: bool = wide <= room
	for command: String in _make_buttons:
		var button: Button = _make_buttons[command]
		button.text = tr(str(button.get_meta("words", ""))) if keep else ""
	make_tools.reset_size()
	make_tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	# The rail's words under its pictures (the lead, 12-06: kept by folding the
	# least used under More, not dropped), its pictures alone only in a
	# window under 720 tall, or a model's room too short for them; the making
	# tools at the foot beside it, never under it.
	if rail != null:
		var tall: float = float(rail.get("labelled_tall"))
		var short: bool = get_window().size.y < COMPACT_BELOW
		rail.call("set_compact", short or (over_model.size.y > 0.0 and tall + 12.0 * 2.0 > over_model.size.y))
		rail.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 12)
		var beside: float = rail.get_combined_minimum_size().x + 12.0
		make_tools.offset_left += beside
		make_tools.offset_right += beside


## The view's tools and the making tools lit as their commands are on (a
## view tool in use, the cut-away, the timeline, the key strip's ?), and
## greyed where they cannot be used now, as the rail's are: Timeline on an
## empty baseplate was a button that did nothing when clicked.
func _show_view_state() -> void:
	for buttons: Dictionary in [_view_buttons, _make_buttons]:
		for command: String in buttons:
			var button: Button = buttons[command]
			var usable: bool = commands.can(command)
			if button.disabled == usable:
				button.disabled = not usable
			if button.toggle_mode:
				var on: bool = commands.ticked(command) == 1
				if button.button_pressed != on:
					button.set_pressed_no_signal(on)


## What a part snaps to and how far a turn goes, chosen above their fact in
## the line along the foot (the old bar's two choosers): [param over], the
## fact's rectangle.
func open_settings(over: Rect2) -> void:
	if _settings_menu == null:
		_settings_menu = PopupMenu.new()
		_settings_menu.name = "snap_and_turn"
		add_child(_settings_menu)
		_settings_menu.id_pressed.connect(func(id: int) -> void:
			if id < 100:
				shell.set_snap(str(Toolbar.SNAP_CHOICES[id][0]))
			else:
				shell.set_turn_step(Toolbar.TURN_CHOICES[id - 100]))
	var menu: PopupMenu = _settings_menu
	menu.clear()
	menu.add_separator(tr("Snap"))
	for n: int in Toolbar.SNAP_CHOICES.size():
		menu.add_radio_check_item(tr(str(Toolbar.SNAP_CHOICES[n][1])), n)
		menu.set_item_checked(menu.item_count - 1, shell.verbs.snap == str(Toolbar.SNAP_CHOICES[n][0]))
	menu.add_separator(tr("Turn"))
	for n: int in Toolbar.TURN_CHOICES.size():
		menu.add_radio_check_item("%d°" % roundi(Toolbar.TURN_CHOICES[n]), 100 + n)
		menu.set_item_checked(menu.item_count - 1, is_equal_approx(shell.verbs.turn_step, Toolbar.TURN_CHOICES[n]))
	menu.reset_size()
	menu.popup(Rect2i(Vector2i(roundi(over.position.x), roundi(over.position.y - menu.size.y - 4.0)), Vector2i.ZERO))


## What the app says after an act ([signal ModelBar.said]): a toast over the
## model's foot (BwToast), gone after a few seconds, longer under the
## pointer; read out as it comes. Nothing said, nothing shown.
func note(text: String) -> void:
	if text.strip_edges().is_empty() or app == null or not app.is_inside_tree():
		return
	# Words that taught the Undo key ("— Ctrl-Z takes it back") offer it.
	var act: String = tr("Undo") if shell.bar.said_undo else ""
	var undo: Callable = (func() -> void: shell.run("undo")) if shell.bar.said_undo else Callable()
	# Said again within a second (a drag's line as it goes, a count as it
	# climbs): the same toast says it, never one a frame.
	var now: int = Time.get_ticks_msec()
	if _last_toast != null and is_instance_valid(_last_toast) and _last_toast.staying() \
			and now - _last_note_ms < NOTE_JOINS_MS:
		_last_toast.reword(text, act, undo)
	else:
		_last_toast = BwToast.say(app, text, act, undo)
	_last_note_ms = now


## Words said closer together than this, ms, are one toast's, reworded.
const NOTE_JOINS_MS := 1000
var _last_toast: BwToast
var _last_note_ms: int = 0


## The toasts' foot: the model's, over the line of facts along the window's
## foot, or Simple's tray where Simple is up.
func _toast_foot() -> float:
	var foot: float = _over_model.get_global_rect().end.y if is_instance_valid(_over_model) \
		else get_viewport().get_visible_rect().size.y
	var simple: Node = app.get("_simple") if app != null else null
	if simple is CanvasItem and (simple as CanvasItem).is_visible_in_tree() and simple.has_method("toast_foot"):
		foot = minf(foot, float(simple.call("toast_foot")))
	return foot


## Every control of the frame by the name a browser check presses it by.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	if rail != null and rail.is_visible_in_tree():
		out.merge(rail.controls_by_name(), true)
	if selection_bar != null:
		out.merge(selection_bar.controls_by_name(), true)
	# Each also by the old toolbar's name ("tool_" and its command, and
	# "instructions"), so a check that pressed the toolbar presses the
	# button that does it now.
	for buttons: Dictionary in [_view_buttons, _make_buttons]:
		for command: String in buttons:
			out["studio_" + command] = buttons[command]
			out["tool_" + command] = buttons[command]
	if _make_buttons.has("instructions"):
		out["instructions"] = _make_buttons["instructions"]
	var bar: ModelBar = shell.bar
	if bar.tabs != null and bar.tabs.is_visible_in_tree():
		out["tool_share"] = bar.share_button
		out["tool_undo"] = bar.undo_button
		out["tool_redo"] = bar.redo_button
		out["new"] = bar.tabs.controls_by_name()["doc_new"]
	return out
