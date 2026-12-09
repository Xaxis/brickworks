## The steps timeline as one calm strip (stepsbar, 12-07; the owner: the UI
## was "disorganized chaos" beside the other CAD programs). In dark and in
## light: the strip in its zone under the model in the theme of the moment
## (it was dark in light), its scrubber and one row of controls, no face drawn
## by hand; Edit steps a mode, its four edits on the strip's right and the rest
## in its "…" in the menu look, Done ending it; the booklet's page tools in the
## Booklet's own panel beside the model, opened by the tool bar's Booklet, and
## none of them on the timeline; every one of the old bar's 30 commands still
## there by its name and in the registry. The fold pattern's two fixes: each
## rail's unfold chevron where its head's fold was, the folded timeline's
## where its open one was; and Tab: in a dialog and in the parts search it
## moves the keys and folds nothing, and folds the panels only while the
## model has the keys.
##
##   godot --path . --resolution 1440x900 --script src/dev/stepsbar_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh stepsbar_probe --pictures=DIR
##   PROBE_SIZE=1280x720 tools/probe.sh stepsbar_probe --pictures=DIR
##
## --pictures=DIR (not --out, the app's export): WxH_THEME_rest, _edit_menu,
## _booklet, and WxH_dark_left_folded and _timeline_folded.
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell
var _steps: StepsBar
var _out: String = "user://stepsbar"
var _tag: String = ""

## The old bar's controls, each by the name a check presses it by: every one
## kept (on the strip, in its "…", or in the Booklet's panel).
const KEPT: Array[String] = ["steps_start", "steps_back", "steps_reverse", "steps_play", "steps_next",
	"steps_end", "steps_new", "steps_speed", "steps_order", "steps_find", "steps_edit", "steps_booklet",
	"steps_done", "steps_earlier", "steps_later", "steps_merge", "steps_delete", "steps_to", "steps_plan",
	"steps_name", "booklet_turn_left", "booklet_turn_right", "booklet_tilt_up", "booklet_tilt_down",
	"booklet_this_view", "booklet_usual_view", "booklet_zoom_in", "booklet_zoom_out", "booklet_bigger",
	"booklet_smaller", "booklet_new_page", "booklet_alone", "booklet_parts", "booklet_callout",
	"booklet_highlight", "booklet_lay_out", "booklet_per_page"]
## And each command of theirs in the registry.
const COMMANDS: Array[String] = ["timeline", "booklet_tools", "instructions", "step_new", "step_close",
	"step_earlier", "step_later", "step_merge", "step_delete", "step_to", "step_name", "booklet_turn_left",
	"booklet_turn_right", "booklet_tilt_up", "booklet_tilt_down", "booklet_this_view", "booklet_usual_view",
	"booklet_zoom_in", "booklet_zoom_out", "booklet_bigger", "booklet_smaller", "booklet_new_page",
	"booklet_alone", "booklet_parts", "booklet_callout", "booklet_highlight", "booklet_lay_out",
	"booklet_per_page", "booklet_page_setup"]
## The theme's roles a control of the strip may wear.
const ROLES: Array[StringName] = [&"IconButton", &"SecondaryButton", &"QuietButton", &"FramePicker",
	&"FrameTool", &"Field", &"ListRow"]


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	_shell = _main.get("_shell")
	_steps = _main.get("_steps")
	var size: Vector2i = DisplayServer.window_get_size()
	_tag = "%dx%d" % [size.x, size.y]
	print("stepsbar: a %s window, %d parts" % [_tag, world.brick_count()])

	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		await _strip(dark)
	BwTheme.set_dark(self, true)
	await _settle()
	await _folds()
	await _tabs()
	_finish()


## The timeline up, at rest, editing and with the Booklet, in [param dark].
func _strip(dark: bool) -> void:
	var theme_name: String = "dark" if dark else "light"
	if not _steps.is_playing_back():
		_shell.run("timeline")
	for _n: int in 600:
		if _steps.is_playing_back() and not _steps.is_starting():
			break
		await process_frame
	await _settle()
	_check("%s: the timeline is up" % theme_name, _steps.is_playing_back())
	if not _steps.is_playing_back():
		return
	_steps.show_step(3)
	await _settle()
	var named: Dictionary = _steps.controls_by_name()
	# Its zone in the theme of the moment: the panels' ground.
	var face := _steps.get_theme_stylebox(&"panel") as StyleBoxFlat
	var ground: Color = BwTokens.colour("panel", dark)
	_check("%s: the strip's ground is the theme's panel %s (%s)" % [theme_name, ground.to_html(false),
		face.bg_color.to_html(false) if face != null else "none"],
		face != null and face.bg_color.is_equal_approx(ground))
	# The scrubber and one row of controls, nothing else at rest.
	var line: Control = _steps.find_child("ScrubLine", true, false) as Control
	var row: Control = _steps.find_child("Controls", true, false) as Control
	_check("%s: a scrubber line and one row of controls" % theme_name, line != null and row != null
		and line.is_visible_in_tree() and row.is_visible_in_tree())
	var rows: int = 0
	var column: Node = line.get_parent() if line != null else null
	if column != null:
		for child: Node in column.get_children():
			if child is Control and (child as Control).is_visible_in_tree() and (child as Control).size.y > 1.0:
				rows += 1
	_check("%s: two lines tall, no more (%d)" % [theme_name, rows], rows == 2)
	var tall: float = _steps.size.y
	_check("%s: the strip is %.0f high, under 90" % [theme_name, tall], tall < 90.0)
	var shown: Array[Button] = _buttons_shown()
	var hand: Array[String] = []
	var off_roles: Array[String] = []
	for button: Button in shown:
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			if button.has_theme_stylebox_override(state):
				hand.append(button.accessibility_name if not button.accessibility_name.is_empty() else button.text)
				break
		if not button.theme_type_variation in ROLES:
			off_roles.append("%s (%s)" % [button.text if not button.text.is_empty() else button.accessibility_name,
				button.theme_type_variation])
	_check("%s: %d buttons at rest, at most 10 (it was about 30)" % [theme_name, shown.size()], shown.size() <= 10)
	_check("%s: the row inside the strip at rest (%s)" % [theme_name, _fits()], _fits().begins_with("fits"))
	_check("%s: none with a face drawn by hand (%s)" % [theme_name, ", ".join(hand)], hand.is_empty())
	_check("%s: each in a theme role (%s)" % [theme_name, ", ".join(off_roles)], off_roles.is_empty())
	var booklet_on_strip: Array[String] = []
	for key: String in named:
		var control: Control = named[key] as Control
		if key.begins_with("booklet_") and control != null and _steps.is_ancestor_of(control):
			booklet_on_strip.append(key)
	_check("%s: none of the booklet's page tools on the timeline (%s)" % [theme_name,
		", ".join(booklet_on_strip)], booklet_on_strip.is_empty())
	await _shot("%s_rest" % theme_name)

	# Edit steps: its edits on the right, the rest in its "…", Done ends it.
	_press(named.get("steps_edit"), "Edit steps")
	await _settle()
	named = _steps.controls_by_name()
	_check("%s: Edit steps is a mode" % theme_name, _steps.is_editing_steps())
	var edits_up: bool = true
	for key: String in ["steps_merge", "steps_to", "steps_delete", "steps_edit_more", "steps_edit_done"]:
		edits_up = edits_up and named.get(key) != null and (named[key] as Control).is_visible_in_tree()
	_check("%s: ...Merge with next, Move to step…, Delete step, … and Done on the strip" % theme_name, edits_up)
	_check("%s: ...the timeline's Done and Edit steps put away while it is on" % theme_name,
		not (named["steps_done"] as Control).is_visible_in_tree()
		and not (named["steps_edit"] as Control).is_visible_in_tree())
	_check("%s: ...still one row (%.0f high)" % [theme_name, _steps.size.y], absf(_steps.size.y - tall) <= 2.0)
	_check("%s: ...the row inside the strip (%s)" % [theme_name, _fits()], _fits().begins_with("fits"))
	_press(named.get("steps_edit_more"), "the …")
	await _settle()
	var menu: PopupMenu = _steps.find_child("edit_menu", true, false) as PopupMenu
	var rows_said: Array[String] = []
	if menu != null:
		for n: int in menu.item_count:
			rows_said.append(menu.get_item_text(n))
	_check("%s: its … holds %s" % [theme_name, ", ".join(rows_said)], menu != null and menu.visible
		and rows_said.has("Step earlier") and rows_said.has("Step later") and rows_said.has("Name the step…")
		and rows_said.has("Plan steps") and rows_said.has("Build order"))
	await _shot("%s_edit_menu" % theme_name)
	if menu != null:
		menu.hide()
	_press(named.get("steps_edit_done"), "Done (editing)")
	await _settle()
	_check("%s: Done ends it, the strip at rest" % theme_name, not _steps.is_editing_steps()
		and (named["steps_done"] as Control).is_visible_in_tree())

	# The Booklet's panel, from the tool bar's Booklet.
	_shell.run("booklet_tools")
	await _settle()
	var panel: Control = _steps.booklet_panel
	var tools: Control = _main.get("_tool_column")
	_check("%s: Booklet opens its panel beside the model, in the tool column" % theme_name,
		panel != null and panel.is_visible_in_tree() and tools.is_ancestor_of(panel))
	named = _steps.controls_by_name()
	var in_panel: int = 0
	for key: String in named:
		if (key.begins_with("booklet_") or key == "steps_name") and named[key] is Control \
				and panel.is_ancestor_of(named[key]):
			in_panel += 1
	_check("%s: ...its page tools in it (%d)" % [theme_name, in_panel], in_panel >= 18)
	_check("%s: ...the strip's row inside it beside the panel (%s), the window no wider (%.0f)" % [theme_name,
		_fits(), _main.get_viewport().get_visible_rect().size.x], _fits().begins_with("fits")
		and (_main.get("_frame").get("tool_bar") as Control).get_global_rect().end.x
		<= _main.get_viewport().get_visible_rect().size.x + 0.5)
	var said_before: String = str(_steps.page_state().get("look", ""))
	_press(named.get("booklet_turn_right"), "Turn right")
	await _settle()
	var said: String = str(_steps.page_state().get("look", ""))
	_check("%s: ...Turn right turns the step's picture: \"%s\" (was \"%s\")" % [theme_name, said, said_before],
		said.contains("turned"))
	_shell.run("undo")
	await _settle()
	await _shot("%s_booklet" % theme_name)
	_shell.run("booklet_tools")
	await _settle()
	_check("%s: ...and Booklet again puts it away" % theme_name, not panel.is_visible_in_tree())

	# Nothing lost: every control by its name, every command in the registry.
	named = _steps.controls_by_name()
	var missing: Array[String] = []
	for key: String in KEPT:
		if named.get(key) == null:
			missing.append(key)
	for command: String in COMMANDS:
		if _shell.command(command) == null:
			missing.append(command)
	_check("%s: all %d controls and %d commands kept (%s)" % [theme_name, KEPT.size(), COMMANDS.size(),
		", ".join(missing)], missing.is_empty())
	_shell.run("timeline")
	await _settle()


## Whether the strip's row fits what the strip shows: "fits (row of room)".
func _fits() -> String:
	var held: Control = _steps.get("_held")
	var row: Control = _steps.get("_buttons_row")
	if held == null or row == null:
		return "no strip"
	return "%s (%.0f of %.0f)" % ["fits" if row.size.x <= held.size.x + 0.5 else "cut", row.size.x, held.size.x]


## The strip's buttons a person sees now.
func _buttons_shown() -> Array[Button]:
	var out: Array[Button] = []
	var stack: Array[Node] = [_steps]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Button and (node as Button).is_visible_in_tree():
			out.append(node)
		stack.append_array(node.get_children())
	return out


## Each rail's unfold chevron where its head's fold was; the folded
## timeline's where its open one was.
func _folds() -> void:
	var frame: Node = _main.get("_frame")
	var left: Control = frame.get("left")
	var inspector: Control = frame.get("inspector")
	var left_rail: Control = _main.get("_left_rail")
	var right_rail: Control = _main.get("_right_rail")
	var head_fold: Button = (left.call("controls_by_name") as Dictionary).get("fold_left")
	var at: Vector2 = head_fold.get_global_rect().get_center()
	_press(head_fold, "the left panel's fold")
	await _settle()
	var unfold: Button = (left_rail.call("controls_by_name") as Dictionary).get("rail_left_unfold")
	var there: Vector2 = unfold.get_global_rect().get_center() if unfold != null else Vector2(-99, -99)
	_check("the left rail's unfold is where the head's fold was (%s, was %s)" % [there, at],
		there.distance_to(at) <= 1.0)
	await _shot("dark_left_folded")
	_press(unfold, "the left rail's unfold")
	await _settle()
	if inspector.is_visible_in_tree():
		var right_fold: Button = (inspector.call("controls_by_name") as Dictionary).get("fold_right")
		var right_at: Vector2 = right_fold.get_global_rect().get_center()
		_press(right_fold, "the inspector's fold")
		await _settle()
		var right_unfold: Button = (right_rail.call("controls_by_name") as Dictionary).get("rail_right_unfold")
		var right_there: Vector2 = right_unfold.get_global_rect().get_center() if right_unfold != null \
			else Vector2(-99, -99)
		_check("the right rail's unfold is where the inspector's fold was (%s, was %s)" % [right_there, right_at],
			right_there.distance_to(right_at) <= 1.0)
		_press(right_unfold, "the right rail's unfold")
		await _settle()
	_shell.run("timeline")
	for _n: int in 600:
		if _steps.is_playing_back() and not _steps.is_starting():
			break
		await process_frame
	await _settle()
	var fold: Button = _steps.find_child("Fold", true, false) as Button
	var open_at: Rect2 = fold.get_global_rect()
	var zone_top: float = _steps.get_global_rect().position.y
	var right_end: float = _steps.get_global_rect().end.x
	_press(fold, "the timeline's fold")
	await _settle()
	var folded_at: Rect2 = fold.get_global_rect()
	var folded_top: float = _steps.get_global_rect().position.y
	_check("the folded timeline's chevron where its open one was: %.0f from the right and %.0f from the "
		% [right_end - folded_at.end.x, folded_at.position.y - folded_top]
		+ "top (open %.0f and %.0f)" % [right_end - open_at.end.x, open_at.position.y - zone_top],
		_steps.is_folded() and absf(folded_at.end.x - open_at.end.x) <= 1.0
		and absf((folded_at.position.y - folded_top) - (open_at.position.y - zone_top)) <= 8.0)
	await _shot("dark_timeline_folded")
	_press(fold, "the folded timeline's chevron")
	await _settle()
	_shell.run("timeline")
	await _settle()


## Tab: in a dialog and in the parts search it moves the keys and folds
## nothing; with the model having the keys it folds every panel.
func _tabs() -> void:
	var frame: Node = _main.get("_frame")
	var left: Control = frame.get("left")
	# A dialog: it opens with the keys on its first control (BwDialog), and
	# Tab goes round its own controls, never to the panels behind it.
	root.gui_release_focus()
	# Page setup as the dialog a phone has: under the studio's frame it is the
	# Booklet panel's section now (bookletws), no dialog.
	var setup: PageSetupDialog = _shell.call("_page_setup") as PageSetupDialog
	var section: Control = setup.section
	setup.section = null
	_shell.run("booklet_page_setup")
	await _settle()
	setup.section = section
	var before: Control = root.gui_get_focus_owner()
	_check("a dialog opens with the keys on one of its controls (%s)" % (before.name if before != null
		else "nothing"), before != null)
	await _tab()
	var after: Control = root.gui_get_focus_owner()
	_check("Tab in the dialog moves the keys on (%s to %s)" % [before.name if before != null else "nothing",
		after.name if after != null else "nothing"], after != null and after != before)
	await _tab()
	_check("...and folds no panel", left.is_visible_in_tree())
	await _escape()
	await _settle()
	# The parts search.
	var search: LineEdit = _find_search(left)
	_check("the parts search is there", search != null)
	if search != null:
		search.grab_focus()
		await _frames(5)
		await _tab()
		_check("Tab in the parts search moves the keys out of it (%s)" % [root.gui_get_focus_owner()],
			root.gui_get_focus_owner() != search)
		_check("...and folds no panel", left.is_visible_in_tree())
	root.gui_release_focus()
	await _frames(5)
	# Tab from the model moves the keys into the frame and folds nothing
	# (uxaudit6 #4: it folded both panels); Ctrl+\ is Focus the model.
	await _tab()
	_check("Tab with the model having the keys moves them into the frame (%s)" % root.gui_get_focus_owner(),
		root.gui_get_focus_owner() != null and left.is_visible_in_tree())
	await _tab()
	_check("...and again folds no panel", left.is_visible_in_tree())
	root.gui_release_focus()


func _find_search(under: Node) -> LineEdit:
	var stack: Array[Node] = [under]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is LineEdit and (node as LineEdit).is_visible_in_tree() \
				and (node as LineEdit).placeholder_text.begins_with("Search"):
			return node
		stack.append_array(node.get_children())
	return null


func _tab() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_TAB
		key.physical_keycode = KEY_TAB
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame
	await _settle()


func _escape() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame


## A press as a click makes it: a toggle toggled (its toggled said), any
## other pressed.
func _press(button: Variant, what: String) -> void:
	if not (button is Button and (button as Button).is_visible_in_tree()):
		_check("%s is there to press" % what, false)
		return
	var it: Button = button
	if it.toggle_mode:
		it.button_pressed = not it.button_pressed
	it.pressed.emit()


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join("%s_%s.png" % [_tag, name]))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("stepsbar probe: one calm strip, Edit steps a mode, the Booklet's own panel, the folds and Tab")
	else:
		print("stepsbar probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
