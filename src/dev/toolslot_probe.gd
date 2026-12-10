## toolslot: every tool's panel in one slot, the right column, its words plain
## first, and Comments beside the model (uxfixK, uxaudit6 items 1, 6 and 7).
##
##   PROBE_SIZE=1440x900 tools/probe.sh toolslot_probe --pictures=DIR
##   godot --path . --resolution 1440x900 --script src/dev/toolslot_probe.gd -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh toolslot_probe --phone --pictures=DIR   (a phone: each tool a sheet)
##
## uxaudit6 found Simulate, Motions and Stress opening a third column between
## the parts (left open) and the inspector, 360 to 435 wide each, the model
## left about 490 of 1440, each laid out its own way with a back chevron and
## an × in every head; the kart's Simulate in red paragraphs with LDU and part
## numbers, Motions' joints as "#423 (Technic Gear 28 Tooth...", Stress
## listing eight rows "under 1%" with nothing wrong; and Comments a dialog
## that dimmed the model and held the window while it asked for a part to be
## selected, posting by "Pin".
##
## Here, dark and light: Simulate on the orrery and the kart, Motions with a
## new motion on the orrery, Stress on the tower and Comments each open in
## the right column's tab named for the tool, the parts still open at the
## left; the model keeps all but the two side columns (at least 780 of 1440);
## the column is the same width for every tool, the Inspector's; the tool's
## own title, × and fold stand down (its tab says its name and has the ×);
## the Inspector's tab shows the selection while the tool goes on, the tool's
## tab brings it back, its × closes it and the Inspector is back. The words:
## Simulate's first line is a sentence with no LDU and no "#" number;
## Motions' joints by their parts' names alone; the camera's keys folded under
## Details; Stress on a sound tower says it holds well and lists nothing.
## Comments: open with nothing selected it says to click a part and its field
## waits; a click on a part in the model (the panel open) selects it, the
## field is ready and names the part; Post puts a comment on it.
extends SceneTree

const LEAST_MODEL := 780.0

var _failures: int = 0
var _main: Node
var _shell: Shell
var _frame: Node
var _inspector: Control
var _out: String = ""
var _step: int = 0
var _widths: Dictionary = {}


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--phone"):
		Phone._on = 1
		Phone._wide = false
	for arg: String in args:
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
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
	for _n: int in 3:
		if BwDialog.open_now().is_empty():
			break
		await _key(KEY_ESCAPE)
		await _frames(30)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _settle()
	_shell = _main.get("_shell")
	_frame = _main.get("_frame")
	if Phone.on():
		await _phone()
		_finish()
		return
	if not _check("the studio's frame is mounted", _frame != null and _frame.get("inspector") != null):
		_finish()
		return
	_inspector = _frame.get("inspector")
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		await _tools(dark)
	BwTheme.set_dark(self, true)
	await _settle()
	await _framing()
	await _comments()
	_finish()


## [param model] opened as a person opens it: File › Open… and its card
## (Main._open_chose, ModelBar._on_pick), so the view frames it as every
## person's open does. ModelBar.open_with_progress alone emits no opened and
## frames nothing: the go-kart opened after the orrery stood tiny in its
## corner (openframe_probe).
func _open(model: String) -> void:
	var bar: Node = _main.get("_bar")
	bar.call("_on_open")
	await _settle()
	var entries: Array = bar.get("_entries")
	for n: int in entries.size():
		if str((entries[n] as Object).get("path")).ends_with("/%s.ldr" % model):
			_main.call("_open_chose", n)
			break
	var store: ModelStore = _main.get("_store")
	for _n: int in 600:
		await process_frame
		if store.title.to_lower().contains(model.substr(0, 4)):
			break
	await _settle()
	await _settle()


## Each tool in the right column, as the person opens it.
func _tools(dark: bool) -> void:
	var theme_name: String = "dark" if dark else "light"
	print("\n%s: each tool in the right column" % theme_name)
	await _open("orrery")
	await _main.call("open_simulate")
	await _settle()
	await _in_slot(theme_name, "simulate (orrery)", "Simulate", _main.get("_simulate_made"))
	await _shot("%s_simulate_orrery" % theme_name)
	if dark:
		await _tabs_round()
	await _close_by_tab("Simulate", _main.get("_simulate_made"))
	_main.call("open_pose")
	await _settle()
	var pose: Control = _main.get("_pose_made")
	if pose != null and pose.has_method("new_motion"):
		pose.call("new_motion")
		await _settle()
	await _in_slot(theme_name, "motions (orrery, a new motion)", "Motions", pose)
	await _shot("%s_motions_new" % theme_name)
	if dark and pose != null:
		var said: Array[String] = _words_in(pose)
		var numbered: Array[String] = said.filter(func(one: String) -> bool: return _HASH.search(one) != null)
		_check("motions: no joint named by its number (%d: %s)" % [numbered.size(), "; ".join(numbered.slice(0, 3))],
			numbered.is_empty())
		var camera_keys: Control = _named(pose, "Key the camera")
		_check("motions: Key the camera is under Details, out of sight until it is opened",
			camera_keys != null and not camera_keys.is_visible_in_tree())
	await _close_by_tab("Motions", pose)
	await _open("kart")
	await _main.call("open_simulate")
	await _settle()
	var simulate: Control = _main.get("_simulate_made")
	await _in_slot(theme_name, "simulate (kart)", "Simulate", simulate)
	await _shot("%s_simulate_kart" % theme_name)
	if dark and simulate != null:
		var first: String = str(simulate.call("verdict_words")) if simulate.has_method("verdict_words") else ""
		_check("simulate (kart): its first line a sentence a builder says (%s)" % first, not first.is_empty()
			and not first.contains("LDU") and _HASH.search(first) == null and first.length() < 90)
		var shown: Array[String] = _words_in(simulate, true)
		var ldu: Array[String] = shown.filter(func(one: String) -> bool: return one.contains("LDU"))
		_check("simulate (kart): no LDU in sight (%d: %s)" % [ldu.size(), "; ".join(ldu.slice(0, 2))], ldu.is_empty())
	await _close_by_tab("Simulate", simulate)
	await _open("tower")
	_shell.run("stress")
	await _settle()
	await _settle()
	var stress: Control = (_shell.get("stress") as Object).get("panel")
	await _in_slot(theme_name, "stress (tower)", "Stress", stress)
	await _shot("%s_stress_tower" % theme_name)
	if dark:
		var said: Array[String] = _words_in(stress, true)
		var holds: bool = said.any(func(one: String) -> bool: return one.begins_with("Holds well"))
		var unders: int = said.filter(func(one: String) -> bool: return one == "under 1%").size()
		_check("stress (tower): says it holds well (%s)" % (said[0] if not said.is_empty() else ""), holds)
		_check("stress (tower): no list of joints all under 1%% (%d rows)" % unders, unders == 0)
	_shell.run("stress")
	await _settle()
	var widths: Array = _widths.values()
	widths.sort()
	_check("%s: the column one width for every tool (%s)" % [theme_name, str(widths)],
		not widths.is_empty() and float(widths[-1]) - float(widths[0]) <= 1.0)
	_widths.clear()


## [param panel] open in the right column's tab [param tab], the parts still
## open, the model all the rest.
func _in_slot(theme_name: String, what: String, tab: String, panel: Control) -> void:
	var column: Control = _main.get("_tool_column")
	var left: Control = _frame.get("left")
	var named: Dictionary = _inspector.call("controls_by_name")
	var tab_button: Button = named.get("panel_tab_tool")
	_check("%s %s: open in the right column" % [theme_name, what], panel != null and panel.is_visible_in_tree()
		and _inspector.is_ancestor_of(column))
	_check("%s %s: its tab says %s and is chosen" % [theme_name, what, tab], tab_button != null
		and tab_button.text == tab and tab_button.button_pressed)
	_check("%s %s: the parts still open at the left" % [theme_name, what], left.is_visible_in_tree())
	var room: Rect2 = _main.call("_model_rect")
	_check("%s %s: the model %d of %d across (at least %d)" % [theme_name, what, room.size.x,
		root.get_visible_rect().size.x, LEAST_MODEL], room.size.x >= LEAST_MODEL)
	_widths[what] = _inspector.size.x
	# What holds the column wider than its own width, to say where to look.
	if panel != null and _inspector.size.x > 300.5:
		var page: float = panel.size.x
		for wide: String in _too_wide(panel, page - 1.0).slice(0, 6):
			print("    held wide by %s" % wide)
	if panel != null:
		var own: Array[String] = []
		for control: Control in _visible_controls(panel):
			if control is Button and (control as Button).accessibility_name == "Close":
				own.append("its ×")
			elif control.has_meta(&"tool_fold"):
				own.append("its fold")
		_check("%s %s: its own × and fold stand down (%s)" % [theme_name, what, ", ".join(own)], own.is_empty())


## The Inspector's tab, then the tool's again: the tool going on meanwhile.
func _tabs_round() -> void:
	var named: Dictionary = _inspector.call("controls_by_name")
	var simulate: Control = _main.get("_simulate_made")
	await _click(_centre(named["panel_tab_inspector"]))
	await _settle()
	var split: Control = _inspector.call("model_split")
	_check("the Inspector's tab: the inspector shown, Simulate still open", split.is_visible_in_tree()
		and simulate.visible and not simulate.is_visible_in_tree())
	await _shot("dark_simulate_inspector_tab")
	await _click(_centre(named["panel_tab_tool"]))
	await _settle()
	_check("the tool's tab: Simulate back", simulate.is_visible_in_tree())


## The tool's tab's ×: the tool closed, its tab gone, the Inspector back.
func _close_by_tab(tab: String, panel: Control) -> void:
	var named: Dictionary = _inspector.call("controls_by_name")
	var close: Button = named.get("panel_tab_tool_close")
	if not _check("%s's tab has its ×" % tab, close != null):
		return
	await _click(_centre(close))
	await _settle()
	var split: Control = _inspector.call("model_split")
	_check("its × closes %s: the tab gone, the Inspector back" % tab, (panel == null or not panel.visible)
		and str(_inspector.call("tool_shown")).is_empty() and split.is_visible_in_tree())


## The model where it was as a tool opens: with the right column open, Simulate
## takes its tab and the model does not move or shrink on the screen; with the
## column folded, it comes out with the tool, the model kept whole in the room
## left, and folds again as the tool closes.
func _framing() -> void:
	print("\nframing: the model as a tool takes the right column")
	await _open("kart")
	var before: Rect2 = _model_box()
	await _shot("dark_kart_before_simulate")
	await _main.call("open_simulate")
	await _settle()
	var after: Rect2 = _model_box()
	await _shot("dark_kart_after_simulate")
	_check("opening Simulate in the open right column leaves the model where it was (%s, was %s)" % [
		_box_words(after), _box_words(before)], after.get_center().distance_to(before.get_center()) <= 2.0
		and absf(after.size.x - before.size.x) <= 2.0 and absf(after.size.y - before.size.y) <= 2.0)
	(_main.get("_simulate_made") as Node).call("close")
	await _settle()
	_main.call("fold_side", "right")
	await _settle()
	await _main.call("open_simulate")
	await _settle()
	var room: Rect2 = _main.call("_model_rect")
	var kept: Rect2 = _model_box()
	await _shot("dark_kart_simulate_from_folded")
	_check("with the column folded, Simulate brings it out and the model stays whole in the room (%s in %s)" % [
		_box_words(kept), _box_words(room)], bool(_main.call("side_open", "right")) and room.grow(2.0).encloses(kept))
	(_main.get("_simulate_made") as Node).call("close")
	await _settle()
	_check("...and closing Simulate folds the column it brought out", not bool(_main.call("side_open", "right")))
	_main.call("unfold_side", "right")
	await _settle()


## Round every part of the model on the screen (not the floor under it).
func _model_box() -> Rect2:
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var camera: Camera3D = _main.get("_camera") as Camera3D
	var box := Rect2()
	var first: bool = true
	for brick: BrickWorld.Brick in world.bricks():
		if store.scenery.has(brick.id):
			continue
		var mesh: Variant = world.library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		var bounds: AABB = (brick.transform * (mesh as Object).get("bounds")).abs()
		for n: int in 8:
			var at: Vector2 = camera.unproject_position(bounds.get_endpoint(n))
			box = Rect2(at, Vector2.ZERO) if first else box.expand(at)
			first = false
	return box


func _box_words(box: Rect2) -> String:
	return "%d,%d %dx%d" % [box.position.x, box.position.y, box.size.x, box.size.y]


## Comments beside the model: a part selected by a click with it open, Post.
func _comments() -> void:
	print("\ncomments: a panel beside the model")
	await _open("house")
	var builder: Builder = _main.get("_builder")
	builder.clear_selection()
	await _frames(5)
	_check("Tools > Comments… runs", _shell.run("comments"))
	await _settle()
	var panel: Control = _main.get("_pins_panel")
	await _in_slot("dark", "comments", "Comments", panel)
	_check("no dialog over the model", BwDialog.open_now().is_empty())
	var named: Dictionary = panel.call("controls_by_name") if panel != null else {}
	var field: LineEdit = named.get("pins_field")
	var post: Button = named.get("pins_post")
	_check("nothing selected: it says to click a part, the field waits, Post greyed",
		field != null and not field.editable and post != null and post.disabled and post.text == "Post"
		and _words_in(panel, true).has("Click a part to comment on it."))
	await _shot("dark_comments_nothing_selected")
	var found: Array = _main.call("_parts_to_click", 1)
	if not _check("a part in sight to click", not found.is_empty()):
		return
	var brick: int = int((found[0] as Dictionary)["brick"])
	await _click((found[0] as Dictionary)["at"])
	await _settle()
	_check("a click on the model with Comments open selects the part (#%d)" % brick,
		builder.selection.has(brick))
	_check("...the field ready and the part named", field.editable and not post.disabled
		and _words_in(panel, true).any(func(one: String) -> bool: return one.begins_with("On the ")))
	field.grab_focus()
	await _frames(3)
	await _type("Roof starts here")
	await _click(_centre(post))
	await _settle()
	var store: ModelStore = _main.get("_store")
	var pin: PinnedComments.Pin = store.pins.list[0] if not store.pins.list.is_empty() else null
	_check("Post: a comment on the part (%s)" % (pin.text if pin != null else "none"),
		pin != null and pin.text == "Roof starts here" and pin.brick == brick)
	await _shot("dark_comments_posted")
	await _close_by_tab("Comments", panel)


## On a phone (--phone, 390 x 844): each tool the app's one sheet under the
## model, as Parts, More and Comments are: the Sheet face and its grip.
func _phone() -> void:
	# A phone draws at a browser's scale, held there by its layout
	# (open_menu_reach_probe's way).
	if not OS.has_feature("web"):
		(_main.get("_phone") as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
	await _settle()
	var column: Control = _main.get("_tool_column")
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		var theme_name: String = "dark" if dark else "light"
		await _open("orrery")
		await _main.call("open_simulate")
		await _settle()
		_sheet_is(theme_name, "simulate", column)
		await _shot("%s_phone_simulate" % theme_name)
		(_main.get("_simulate_made") as Node).call("close")
		await _settle()
		if dark:
			_main.call("open_pose")
			await _settle()
			_sheet_is(theme_name, "motions", column)
			await _shot("dark_phone_motions")
			(_main.get("_pose_made") as Node).call("close")
			await _settle()
			_shell.run("comments")
			await _settle()
			_sheet_is(theme_name, "comments", column)
			_check("no dialog over the model", BwDialog.open_now().is_empty())
			await _shot("dark_phone_comments")
			(_main.get("_pins_panel") as Node).call("close")
			await _settle()
	BwTheme.set_dark(self, true)


func _sheet_is(theme_name: String, what: String, column: Control) -> void:
	var grip: Control = (_main.get("_tool_panels") as Node).get_node_or_null(^"SheetGrip")
	_check("%s phone %s: a sheet under the model, its face the Sheet's and its grip shown" % [theme_name, what],
		bool(_main.get("_tool_sheet")) and column.is_visible_in_tree()
		and column.theme_type_variation == &"Sheet" and grip != null and grip.is_visible_in_tree())


## The deepest controls under [param at] whose least width is past
## [param limit] less their parents' margins: what holds a column wide.
func _too_wide(at: Control, limit: float) -> Array[String]:
	var out: Array[String] = []
	for child: Node in at.get_children():
		if not (child is Control and (child as Control).visible):
			continue
		var control: Control = child as Control
		var least: float = control.get_combined_minimum_size().x
		if least < limit - 40.0:
			continue
		var inner: Array[String] = _too_wide(control, limit)
		if inner.is_empty():
			out.append("%s %s (%.0f, own %.0f) %s" % [control.get_class(), control.name, least,
				control.custom_minimum_size.x, (control as Variant).get("text") if "text" in control else ""])
		else:
			out.append_array(inner)
	return out


static var _HASH := RegEx.create_from_string("#\\d")


## The words of every Label and Button under [param at], drawn ones only when
## [param shown].
func _words_in(at: Node, shown: bool = false) -> Array[String]:
	var out: Array[String] = []
	for child: Node in at.get_children():
		if child is Control and shown and not (child as Control).is_visible_in_tree():
			continue
		if child is Label and not (child as Label).text.is_empty():
			out.append((child as Label).text)
		elif child is Button and not (child as Button).text.is_empty():
			out.append((child as Button).text)
		out.append_array(_words_in(child, shown))
	return out


func _named(at: Node, words: String) -> Control:
	for child: Node in at.get_children():
		if child is Button and (child as Button).text == words:
			return child as Control
		var inner: Control = _named(child, words)
		if inner != null:
			return inner
	return null


func _visible_controls(at: Node) -> Array[Control]:
	var out: Array[Control] = []
	for child: Node in at.get_children():
		if child is Control and (child as Control).is_visible_in_tree():
			out.append(child as Control)
			out.append_array(_visible_controls(child))
	return out


func _centre(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	move.relative = Vector2(1, 0)
	Input.parse_input_event(move)
	await _frames(3)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(3)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _frames(3)


func _type(text: String) -> void:
	for n: int in text.length():
		var c: String = text[n]
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = OS.find_keycode_from_string(c.to_upper()) if c != " " else KEY_SPACE
			event.physical_keycode = event.keycode
			event.unicode = c.unicode_at(0)
			event.pressed = down
			Input.parse_input_event(event)
			await process_frame
	await _frames(3)


func _shot(name: String) -> void:
	if _out.is_empty():
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	_step += 1
	var path: String = _out.path_join("%02d_%s.png" % [_step, name])
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("toolslot probe: all passed")
	else:
		print("toolslot probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
