## The tool column in light and dark, the frame by keyboard, and a step edit
## undone across a switch of tabs (toolcolumn, 12-07; the owner: "a masterful
## consistent clean elegant intuitive ui/ux").
##
##   PROBE_SIZE=1440x900 tools/probe.sh toolcolumn_probe --pictures=DIR
##   godot --path . --resolution 1440x900 --script src/dev/toolcolumn_probe.gd -- --pictures=DIR
##
## --parts=look,keys,tabs (all three unless named); --pictures=DIR (not --out,
## the app's export), user://toolcolumn unless named.
##
##   look: each panel of the tool column (Stress, Simulate, Motions, the hose
##     tool, Colour the hidden parts, the Booklet) open beside the left panel,
##     in dark and in light, pictured (THEME_NAME.png): its ground the left
##     panel's, drawn so on the screen; every word in it at least 4.5:1 on
##     what it stands on (WCAG AA, as the theme's own roles are; a greyed
##     button's are exempt); no ground in it dark in light or light in dark.
##     They drew the dark theme's faces in both: the column took the engine's
##     default theme, which is the dark one (BwTheme.dress_window).
##   tabs: follower_probe's "one undo (0, was 0)" since document tabs, asked of
##     the app: a set opened by Build it goes into a tab of its own beside the
##     model; it is followed to step 5, the tabs switched away and back, its
##     steps edited (Merge with next, Edit steps), the tabs switched again,
##     and Ctrl+Z: the edit is one undo of the set's own builder and the undo
##     takes it back, the other tab's model, builder and bytes untouched all
##     along; nothing of the window holds the tab not shown
##     (DocRebind.holders); the window's builder is the tab's. And the
##     builder a check read before Build it is the first tab's, whose undo
##     never moved: what follower_probe counted.
extends SceneTree

const LEAST_CONTRAST := 4.5
const SET_ID := "omr-346-2"
const PORT := 14741

var _server: int = 0

var _failures: int = 0
var _main: Node
var _shell: Shell
var _frame: Node
var _out: String = "user://toolcolumn"
var _parts: PackedStringArray = PackedStringArray(["look", "keys", "tabs"])


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--parts="):
			_parts = arg.trim_prefix("--parts=").split(",", false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	if _parts.has("tabs"):
		_start_server()
		await create_timer(1.5).timeout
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
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	_shell = _main.get("_shell")
	_frame = _main.get("_frame")
	if not _check("the studio's frame is mounted", _frame != null):
		_finish()
		return
	if _parts.has("look"):
		await _look()
	if _parts.has("tabs"):
		await _tabs()
	_finish()


# -- look --------------------------------------------------------------------

## The tool column's panels by name: how each opens and closes.
func _panels() -> Array:
	return [
		["stress", func() -> void: _shell.run("stress"), func() -> void: _shell.run("stress")],
		["simulate", func() -> void: await _main.call("open_simulate"), _close_made.bind("_simulate_made")],
		["motions", func() -> void: _main.call("open_pose"), _close_made.bind("_pose_made")],
		["hose", func() -> void: _main.call("open_flex"), func() -> void: (_main.get("_flex") as Node).call("leave")],
		["hidden_colours", func() -> void: await _main.call("open_hidden_colours"),
			_close_made.bind("_hidden_colours_made")],
		["booklet", func() -> void: _shell.run("booklet_tools"),
			func() -> void: (_main.get("_steps") as Node).call("show_booklet", false)],
	]


func _close_made(field: String) -> void:
	var made: Node = _main.get(field)
	if made != null:
		made.call("close")


func _look() -> void:
	print("\nlook: each panel of the tool column beside the left panel, dark and light")
	var column: Control = _main.get("_tool_column")
	var panels: Control = _main.get("_tool_panels")
	var left: Control = _frame.get("left")
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		var theme_name: String = "dark" if dark else "light"
		var left_ground: Color = _face_colour(left, "panel")
		# The rails a panel folds to, on the same ground (a dark strip at the
		# right edge beside the light model, before).
		for rail_name: String in ["_left_rail", "_right_rail"]:
			var rail: Control = _main.get(rail_name)
			if rail != null:
				_check("%s %s: on the left panel's ground (%s)" % [theme_name, rail_name.trim_prefix("_"),
					_hex(_ground_of(rail))], _near(_ground_of(rail), left_ground))
		for entry: Array in _panels():
			var name: String = entry[0]
			await (entry[1] as Callable).call()
			await _settle()
			var panel: Control = null
			for child: Node in panels.get_children():
				if child is Control and (child as Control).visible:
					panel = child
			if not _check("%s %s: open in the tool column beside the left panel" % [theme_name, name],
					panel != null and column.is_visible_in_tree() and left.is_visible_in_tree()):
				await (entry[2] as Callable).call()
				await _settle()
				continue
			await _shot("%s_%s" % [theme_name, name])
			var ground: Color = _ground_of(panel)
			_check("%s %s: its ground the left panel's (%s, the left panel's %s)" % [theme_name, name,
				_hex(ground), _hex(left_ground)], _near(ground, left_ground))
			var drawn: Color = await _pixel(panel, Vector2(4.0, -6.0))
			_check("%s %s: so on the screen (%s)" % [theme_name, name, _hex(drawn)], _near(drawn, left_ground, 3.0))
			var faint: Array[String] = _faint_words(panel)
			_check("%s %s: every word at least %.1f:1 on what it stands on (%d under: %s)" % [theme_name, name,
				LEAST_CONTRAST, faint.size(), "; ".join(faint.slice(0, 6))], faint.is_empty())
			var wrong: Array[String] = _wrong_grounds(panel, dark)
			_check("%s %s: no ground in it %s (%d: %s)" % [theme_name, name, "light" if dark else "dark",
				wrong.size(), "; ".join(wrong.slice(0, 6))], wrong.is_empty())
			await (entry[2] as Callable).call()
			await _settle()
	BwTheme.set_dark(self, true)
	await _settle()


## [param control]'s own face [param item] (a panel's "panel"), its ground.
func _face_colour(control: Control, item: String) -> Color:
	var box: StyleBoxFlat = control.get_theme_stylebox(item) as StyleBoxFlat
	return box.bg_color if box != null else Color.TRANSPARENT


## What [param control] stands on: every face from the window down to it,
## laid one over the other (a see-through face over the one under it).
func _ground_of(control: Control) -> Color:
	var chain: Array[Control] = []
	var at: Node = control
	while at != null:
		if at is Control:
			chain.push_front(at as Control)
		at = at.get_parent()
	var ground := Color(0, 0, 0, 1)
	for part: Control in chain:
		var face: StyleBoxFlat = _face_of(part)
		if face != null and face.draw_center and face.bg_color.a > 0.0:
			ground = ground.blend(face.bg_color)
	return ground


## The face [param control] draws under what it holds, as it is now.
func _face_of(control: Control) -> StyleBoxFlat:
	if control is Button:
		var button: Button = control
		var state: String = "disabled" if button.disabled else ("pressed" if button.button_pressed else "normal")
		return button.get_theme_stylebox(state) as StyleBoxFlat
	if control is PanelContainer or control is Panel:
		return control.get_theme_stylebox("panel") as StyleBoxFlat
	if control is ScrollContainer:
		return control.get_theme_stylebox("panel") as StyleBoxFlat
	if control is ColorRect:
		var box := StyleBoxFlat.new()
		box.bg_color = (control as ColorRect).color
		return box
	return null


## Every word under [param panel] (a Label's, a Button's) under the least
## contrast on what it stands on: "words (ratio)".
func _faint_words(panel: Control) -> Array[String]:
	var out: Array[String] = []
	for node: Node in _all_under(panel):
		var control: Control = node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var words: String = ""
		var ink: Color
		if control is Label:
			words = (control as Label).text
			ink = control.get_theme_color("font_color")
		elif control is Button and not (control as Button).disabled:
			words = (control as Button).text
			var button: Button = control
			ink = control.get_theme_color("font_pressed_color" if button.button_pressed else "font_color")
		else:
			continue
		if words.strip_edges().is_empty():
			continue
		var fade: Color = Color(1, 1, 1, 1)
		var at: Node = control
		while at != null and at is CanvasItem:
			fade *= (at as CanvasItem).modulate
			at = at.get_parent()
		fade *= control.self_modulate
		var ground: Color = _ground_of(control)
		var seen: Color = ground.blend(ink * fade)
		var ratio: float = _contrast(seen, ground)
		if ratio < LEAST_CONTRAST:
			out.append("\"%s\" %s on %s (%.1f)" % [words.left(24), _hex(seen), _hex(ground), ratio])
	return out


## Grounds under [param panel] of the other theme's darkness: a face darker
## than mid-grey in light, or lighter than it in dark, over most of it.
func _wrong_grounds(panel: Control, dark: bool) -> Array[String]:
	var out: Array[String] = []
	for node: Node in _all_under(panel):
		var control: Control = node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if not (control is PanelContainer or control is Panel or control is ScrollContainer):
			continue
		var face: StyleBoxFlat = _face_of(control)
		if face == null or not face.draw_center or face.bg_color.a < 0.5:
			continue
		var lum: float = _luminance(_ground_of(control))
		if (dark and lum > 0.4) or (not dark and lum < 0.4):
			out.append("%s %s" % [control.name, _hex(_ground_of(control))])
	return out


func _all_under(node: Node) -> Array[Node]:
	var out: Array[Node] = []
	var queue: Array[Node] = [node]
	while not queue.is_empty():
		var at: Node = queue.pop_back()
		out.append(at)
		queue.append_array(at.get_children())
	return out


func _luminance(colour: Color) -> float:
	var lin := func(c: float) -> float:
		return c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)
	return 0.2126 * lin.call(colour.r) + 0.7152 * lin.call(colour.g) + 0.0722 * lin.call(colour.b)


func _contrast(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _near(a: Color, b: Color, steps: float = 1.0) -> bool:
	var most: float = steps / 255.0 + 0.001
	return absf(a.r - b.r) <= most and absf(a.g - b.g) <= most and absf(a.b - b.b) <= most


func _hex(colour: Color) -> String:
	return "#" + colour.to_html(false)


## The colour drawn on the screen at [param inset] from [param control]'s
## top left (a negative y from its foot).
func _pixel(control: Control, inset: Vector2) -> Color:
	if DisplayServer.get_name() == "headless":
		return _ground_of(control)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var rect: Rect2 = control.get_global_rect()
	var local := Vector2(inset.x, inset.y if inset.y >= 0.0 else rect.size.y + inset.y)
	var at: Vector2 = control.get_screen_transform() * local
	var x: int = clampi(int(at.x), 0, image.get_width() - 1)
	var y: int = clampi(int(at.y), 0, image.get_height() - 1)
	return image.get_pixel(x, y)


# -- tabs --------------------------------------------------------------------

func _tabs() -> void:
	print("\ntabs: a step edit and its undo with a switch of tabs between a follow and the undo")
	var docs: DocumentManager = _main.get("_docs")
	var steps: StepsBar = _main.get("_steps")
	if not _check("document tabs are on", docs != null and DocumentManager.tabs_on()):
		return
	# What a check read at the start, as follower_probe does.
	var read_before: Builder = _main.get("_builder")
	# The set's own version first (Make your own version), in place of the
	# untouched example, as follower_probe's A opens it: someone's work, so
	# Build it goes beside it.
	_main.set("_from_library", SET_ID)
	_main.set("_from_library_build", false)
	await _main.call("_maybe_open_library")
	await _frames(30)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _settle()
	var tab_a: DocView = docs.active()
	var a: ModelDocument = tab_a.doc
	var a_bricks: int = a.world.brick_count()
	var a_depth: int = a.builder.history_depth()
	var a_text: String = a.store.saved_text()
	_check("the first tab holds the set's own version (%d bricks), the builder read at the start its"
		% a_bricks, a_bricks > 100 and read_before == a.builder)
	# Build it: the set opened as its page's address opens it.
	_main.set("_from_library", SET_ID)
	_main.set("_from_library_build", true)
	await _main.call("_maybe_open_library")
	await _until(func() -> bool: return steps.is_playing_back() and not steps.is_starting(), 900)
	await _frames(20)
	var tab_b: DocView = docs.active()
	var b: ModelDocument = tab_b.doc
	if not _check("Build it opened the set in a tab of its own beside it (%d tabs; %d bricks)"
			% [docs.views.size(), b.world.brick_count()], tab_b != tab_a and b.world.brick_count() > 100):
		return
	_check("following: the follower's bar", str(steps.bar_state().get("bar", "")) == "follower")
	# Followed to step 5.
	steps.to_start()
	for _n: int in 4:
		steps.step_forward()
		await _frames(2)
	await _frames(10)
	var at: int = steps.current_step().number if steps.current_step() != null else -1
	_check("followed to step 5 (%d)" % at, at == 5)
	# Away and back between the follow and its edit.
	await _switch(tab_a, "to the first tab")
	_holders(b, docs, "the set's tab hidden")
	await _switch(tab_b, "back to the set's")
	_holders(a, docs, "the first tab hidden")
	steps.show_step(5)
	await _frames(10)
	var b_depth: int = b.builder.history_depth()
	var count: int = _steps_count(steps)
	_press(steps, "steps_edit")
	await _frames(10)
	_press(steps, "steps_merge")
	await _until(func() -> bool: return b.builder.history_depth() != b_depth, 240)
	await _frames(20)
	_check("Merge with next at step 5: %d steps (was %d), one undo of the set's builder (%d, was %d)"
		% [_steps_count(steps), count, b.builder.history_depth(), b_depth],
		_steps_count(steps) == count - 1 and b.builder.history_depth() == b_depth + 1)
	_check("...the first tab's builder no undo more (%d, was %d), its %d bricks and bytes as they were"
		% [a.builder.history_depth(), a_depth, a.world.brick_count()],
		a.builder.history_depth() == a_depth and a.world.brick_count() == a_bricks and a.store.saved_text() == a_text)
	_check("...the builder read before Build it is the first tab's, whose undo did not move (%d): "
		% read_before.history_depth() + "follower_probe's 0", read_before == a.builder
		and read_before.history_depth() == a_depth)
	_press(steps, "steps_edit_done")
	await _frames(10)
	# Away and back between the edit and its undo.
	await _switch(tab_a, "to the first tab")
	_check("the first tab shown: its builder the window's, its model as it was",
		_main.get("_builder") == a.builder and a.world.brick_count() == a_bricks)
	await _switch(tab_b, "back to the set's")
	await _key(KEY_Z, false, true)
	await _until(func() -> bool: return b.builder.history_depth() == b_depth, 240)
	await _frames(20)
	_check("Ctrl+Z on the set's tab takes the merge back: %d steps (was %d), its undo %d (was %d)"
		% [_steps_count(steps), count, b.builder.history_depth(), b_depth],
		_steps_count(steps) == count and b.builder.history_depth() == b_depth)
	_check("...and nothing of the first tab's: %d bricks, its undo %d, its bytes as they were"
		% [a.world.brick_count(), a.builder.history_depth()],
		a.world.brick_count() == a_bricks and a.builder.history_depth() == a_depth and a.store.saved_text() == a_text)
	# Ctrl+Z with the first tab shown is the first tab's alone.
	await _switch(tab_a, "to the first tab")
	var b_steps_now: int = b.builder.history_depth()
	await _key(KEY_Z, false, true)
	await _frames(20)
	_check("Ctrl+Z on the first tab leaves the set's alone (its undo %d, was %d)"
		% [b.builder.history_depth(), b_steps_now], b.builder.history_depth() == b_steps_now)
	await _switch(tab_b, "back to the set's")
	steps.stop()
	await _frames(6)
	_stop_server()


func _switch(view: DocView, words: String) -> void:
	var docs: DocumentManager = _main.get("_docs")
	_main.call("show_tab", view)
	await _until(func() -> bool: return docs.active() == view, 240)
	await _settle()
	_check("tabs switched %s: the window's world, builder and store are its (%s)" % [words,
		"yes" if _main.get("_builder") == view.doc.builder else "NO"],
		docs.active() == view and _main.get("_builder") == view.doc.builder
		and _main.get("_world") == view.doc.world and _main.get("_store") == view.doc.store)


func _holders(hidden: ModelDocument, docs: DocumentManager, words: String) -> void:
	var held: PackedStringArray = DocRebind.holders(root, hidden, docs.docs)
	_check("%s: nothing of the window holds it (%d: %s)" % [words, held.size(), ", ".join(held.slice(0, 6))],
		held.is_empty())


func _press(steps: StepsBar, name: String) -> void:
	var control: Button = steps.controls_by_name().get(name) as Button
	if control == null or not control.is_visible_in_tree():
		_check("%s is on the screen to press" % name, false)
		return
	control.pressed.emit()


func _steps_count(steps: StepsBar) -> int:
	var list: Array = steps.get("_steps")
	return (list[-1] as Instructions.Step).number if not list.is_empty() else 0


func _until(done: Callable, most: int = 600) -> bool:
	for _n: int in most:
		if bool(done.call()):
			return true
		await process_frame
	return bool(done.call())


## serve.py answering the library's index (an omr-346-2 entry of its own, in
## the run's data folder) and library/omr/ from vendor/omr/files, as
## follower_probe's.
func _start_server() -> void:
	var folder: String = ProjectSettings.globalize_path("user://toolcolumn_library")
	DirAccess.make_dir_recursive_absolute(folder)
	var index: Dictionary = {"version": 1, "models": [{
		"id": SET_ID, "kind": "set", "set": "346-2", "name": "House with Car",
		"theme": "Town > Classic Town", "year": 1981, "parts": 165,
		"file": "library/omr/346-2.mpd", "cover": "library/covers/%s.webp" % SET_ID,
		"author": "the OMR's author", "licence": "CCAL 2.0",
		"page": "https://library.ldraw.org/omr/sets/346-2", "alternate_of": null}]}
	var file := FileAccess.open(folder + "/index.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(index))
	file.close()
	_server = OS.create_process("python3", [ProjectSettings.globalize_path("res://tools/web/serve.py"),
		folder, str(PORT), "--library", folder, "--omr", ProjectSettings.globalize_path("res://vendor/omr/files")])
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % PORT)


func _stop_server() -> void:
	if _server > 0:
		OS.kill(_server)
		_server = 0


# -- shared ------------------------------------------------------------------

func _key(code: Key, shift: bool = false, ctrl: bool = false) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.shift_pressed = shift
		key.ctrl_pressed = ctrl
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame
	await _frames(4)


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
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join("%s.png" % name))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("toolcolumn probe: all passed")
	else:
		print("toolcolumn probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
