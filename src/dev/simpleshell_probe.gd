## Simple inside the studio's frame, as a person meets it (simpleshell,
## 12-06): pictures of Simple with a few bricks put down, with one of them
## chosen, and in the light theme, and the checks that Simple and Full are
## one product at two depths.
##
##   godot --path . --resolution 1280x800 --script src/dev/simpleshell_probe.gd -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh simpleshell_probe --pictures=DIR --phone
##
## The first visit's car put away for Simple's own plate; three bricks put
## down from the tray in red and one in blue on them (the layer's own calls,
## as a drop from the tray makes them: headless-simple-probe-input), the blue
## one tapped. Then Simple to Full and back: the model, what is chosen and the
## view kept each way, and each switch a frame's work with the other layer's
## controls gone in the same frame. --pictures=DIR (not --out, the app's own
## export) takes the pictures; --tag=NAME names them.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = "user://simpleshell"
var _phone: bool = false
var _tag: String = ""
var _layer: Control
var _world: BrickWorld
var _builder: Builder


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
		elif arg.begins_with("--tag="):
			_tag = arg.trim_prefix("--tag=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	_phone = OS.get_cmdline_user_args().has("--phone")
	if _phone:
		Phone._on = 1
		Phone._wide = false
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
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
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	for _n: int in 600:
		if _world.brick_count() > 0:
			break
		await process_frame
	var size: Vector2i = DisplayServer.window_get_size()
	var tag: String = _tag if not _tag.is_empty() else "%dx%d" % [size.x, size.y]
	print("simpleshell: a %d x %d window%s" % [size.x, size.y, ", laid out for a finger" if _phone else ""])
	_check("Simple is chosen", bool(_main.call("use_controls", &"simple")))
	await _settle()
	_layer = _main.get("_simple")
	_check("Simple's controls are up", _layer != null and _layer.is_visible_in_tree()
		and _main.call("controls_layer") == &"simple")
	var frame: Node = _main.get("_frame")
	var bar: ModelBar = _main.get("_bar")
	var new_frame: bool = _layer.has_method("run_command")
	if frame != null and new_frame:
		_check("the top bar is the studio's own: the model's tab, Undo, Redo and Share in sight",
			bar.tabs.is_visible_in_tree() and bar.undo_button.is_visible_in_tree()
			and bar.redo_button.is_visible_in_tree() and bar.share_button.is_visible_in_tree())
		# Simple's app bar is Full's, every piece (studio3): the menus and the
		# search too, and no Save button of Simple's own (Save is the tab's
		# unsaved dot and Ctrl+S in both).
		_check("...and the menus and the command search are there as in Full",
			bar.menus.is_visible_in_tree() and bar.finder.is_visible_in_tree())
		var save: Button = bar.get("save_button")
		_check("no Save button in Simple alone", save == null or not save.is_visible_in_tree())
		for what: String in ["undo", "redo", "share"]:
			var own: Button = _layer.call("button", what)
			_check("Simple's own %s is the top bar's (%s)" % [what, own.get_path() if own != null else "none"],
				own != null and own.is_visible_in_tree() and bar.is_ancestor_of(own))
	if new_frame:
		var tray: Control = _layer.get("_foot")
		_check("Simple draws by the theme's roles (its tray a %s)" % tray.theme_type_variation,
			tray.theme != null and tray.theme == _layer.get("_look")
			and String(tray.theme_type_variation).begins_with("SimpleTray"))

	# A few bricks down from the tray: three red bricks in a row and a blue
	# one on the middle one.
	var floor: FloorLayer = _main.get("_floor")
	var camera: CadCamera = _main.get("_camera")
	var middle: Vector3 = floor.area.get_center() + Vector3(0.0, 24.0, 0.0)
	_layer.call("_on_swatch", 4)
	for dx: float in [-80.0, 0.0, 80.0]:
		_layer.call("_take", "3001")
		var at: Vector2 = camera.unproject_position(middle + Vector3(dx, 0.0, 0.0))
		_layer.call("_drop_from_tray", at, at)
		await _settle()
	_layer.call("reset", false)
	var before: int = _parts()
	_layer.call("_on_swatch", 1)
	_layer.call("_take", "3003")
	var top: Vector2 = camera.unproject_position(middle + Vector3(0.0, 24.0, 0.0))
	_layer.call("_drop_from_tray", top, top)
	await _settle()
	_layer.call("reset", false)
	_check("four bricks put down from the tray (%d parts)" % _parts(), _parts() >= 4 and _parts() > before)
	await _settle()
	await _shot(tag + "_1_built")

	# The blue one tapped: chosen, and what can be done to it beside it.
	var blue: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == "3003":
			blue = brick.id
	var on_screen: Vector2 = camera.unproject_position(_world.get_brick(blue).transform.origin + Vector3(0, -12, 0)) \
		if blue != 0 else top
	_layer.call("_press", on_screen, 0)
	_layer.call("_release", on_screen)
	await _settle()
	var chosen: Array = _layer.call("acts_on")
	_check("a tap on the blue brick chooses it (%s)" % str(chosen), chosen == [blue])
	# Under the frame Simple's acts are its tool bar's (studio2, docs/
	# STUDIO_LAYOUT.md): no bar floats beside the brick. A phone keeps Turn,
	# Copy and Delete by the thumb.
	var bar_beside: Control = frame.get("tool_bar") if new_frame and frame != null else null
	if new_frame and frame == null:
		_check("a phone's Turn, Copy and Delete by the thumb, no bar beside", bar_beside == null
			and (_layer.call("button", "turn") as Button).is_visible_in_tree())
	if new_frame and frame != null:
		_check("the tool bar holds Simple's acts", bar_beside != null and bar_beside.is_visible_in_tree())
		if bar_beside != null and bar_beside.is_visible_in_tree():
			var names: Array = (bar_beside.call("controls_by_name") as Dictionary).keys()
			names.sort()
			_check("...each a command of the registry's Simple flag: %s" % str(names),
				names == ["simple_tool_delete", "simple_tool_duplicate", "simple_tool_fit", "simple_tool_rotate_held"])
			for name: String in names:
				var command: Variant = (_main.get("_shell") as Shell).command(name.trim_prefix("simple_tool_"))
				_check("   %s is Simple's and Full's" % name, command != null and str(command.modes) == "both")
			_check("...and none of it over the model",
				not bar_beside.get_global_rect().intersects((_main.get("_over_model") as Control).get_global_rect()))
			# Turn from the tool bar is Simple's own Turn: one quarter, one Undo.
			var turned_from: Transform3D = _world.get_brick(blue).transform
			var depth: int = _builder.history_depth()
			var turn: Button = (bar_beside.call("controls_by_name") as Dictionary)["simple_tool_rotate_held"]
			turn.pressed.emit()
			await _settle()
			_check("Turn on the bar turns the brick a quarter, one step to undo",
				not _world.get_brick(blue).transform.is_equal_approx(turned_from)
				and _builder.history_depth() == depth + 1)
			(_main.get("_shell") as Shell).run("undo")
			await _settle()
			_check("...and Undo puts it back", _world.get_brick(blue).transform.is_equal_approx(turned_from))
			_layer.call("_press", on_screen, 0)
			_layer.call("_release", on_screen)
			await _settle()
	await _shot(tag + "_2_chosen")

	# Simple to Full and back: nothing lost, and no frame between.
	var model: String = _model_now()
	var pose_simple: Array = SimpleLayer._pose(camera)
	var chosen_simple: Array = _layer.call("acts_on")
	var began: int = Time.get_ticks_usec()
	_main.call("use_controls", &"full")
	var took_full: float = (Time.get_ticks_usec() - began) / 1000.0
	await _drawn()
	_check("to Full in one frame: Simple's controls gone and the studio's up in the next frame drawn (%.1f ms)"
		% took_full, not _layer.is_visible_in_tree() and _main.call("controls_layer") == &"full"
		and took_full < 100.0)
	await _settle()
	_check("Full has the same model", _model_now() == model)
	_check("Full has the brick chosen in Simple selected (%s)" % str(_builder.selection.keys()),
		_builder.selection.keys() == chosen_simple)
	await _shot(tag + "_3_full")
	began = Time.get_ticks_usec()
	_main.call("use_controls", &"simple")
	var took_simple: float = (Time.get_ticks_usec() - began) / 1000.0
	await _drawn()
	_check("back to Simple in one frame (%.1f ms)" % took_simple,
		_layer.is_visible_in_tree() and took_simple < 100.0)
	await _settle()
	_check("Simple has the same model", _model_now() == model)
	_check("...the same brick chosen (%s)" % str(_layer.call("acts_on")), _layer.call("acts_on") == chosen_simple)
	var pose_back: Array = SimpleLayer._pose(camera)
	_check("...and the same view (%s, was %s)" % [str(pose_back), str(pose_simple)], _same_pose(pose_back, pose_simple))
	print("  measure switch_to_full_ms %.2f  switch_to_simple_ms %.2f" % [took_full, took_simple])

	# The light theme: Simple's controls take it with nothing of their own.
	if new_frame:
		BwTheme.dark = false
		_layer.call("_rebuild")
		await _settle()
		var look: Script = load("res://src/ui/simple_look.gd")
		_check("Simple drawn by the light theme", (_layer.get("_foot") as Control).theme == look.call("theme",
			false, _layer.get("_k"), Icons.density(_layer)))
		await _shot(tag + "_4_light_chosen")
		_layer.call("reset", false)
		await _settle()
		await _shot(tag + "_5_light_built")
		# The sheet of every part of the kind shown (More at the row's end),
		# light and dark, and of every colour (simpletray).
		await _more_shot(0, tag + "_6_light_more")
		BwTheme.dark = true
		_layer.call("_rebuild")
		await _settle()
		await _more_shot(0, tag + "_7_more")
		await _more_shot(SimpleMore.COLOUR_SHEET, tag + "_8_colours")
	await _finish()


## The sheet of more for [param what] open over the tray, its picture
## [param name] taken, and shut.
func _more_shot(what: int, name: String) -> void:
	_layer.call("open_more", what)
	await _settle()
	var more: SimpleMore = _layer.call("more")
	_check("More (%s) opens over the tray" % SimpleMore.title_of(what), more != null and more.is_open()
		and more.kind == what)
	await _shot(name)
	more.close()
	await _settle()


func _parts() -> int:
	var store: ModelStore = _main.get("_store")
	return _world.brick_count() - store.scenery.size()


## The model as its file would say it: every part, its colour and place.
func _model_now() -> String:
	var lines: PackedStringArray = []
	for brick: BrickWorld.Brick in _world.bricks():
		lines.append("%s %d %s" % [brick.part_id, brick.color_code, str(brick.transform)])
	lines.sort()
	return "\n".join(lines)


func _same_pose(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for n: int in a.size():
		if typeof(a[n]) == TYPE_FLOAT and not is_equal_approx(float(a[n]), float(b[n])):
			return false
		if typeof(a[n]) == TYPE_VECTOR3 and not (a[n] as Vector3).is_equal_approx(b[n]):
			return false
	return true


## The next frame, drawn where there is a window to draw it.
func _drawn() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw


func _settle() -> void:
	await _frames(20)
	await create_timer(0.5).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	# No frame is drawn without a window, and frame_post_draw never comes.
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("simpleshell probe: Simple in the studio's frame, one product at two depths")
	else:
		print("simpleshell probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
