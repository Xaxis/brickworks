## The studio's frame in Full, as a person meets it (studioshell, 12-06):
## pictures of it with nothing selected and with a part selected, and the
## checks that the new frame keeps its promises.
##
##   godot --path . --resolution 1280x800 --script src/dev/studioshell_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1920x1080 tools/probe.sh studioshell_probe --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh studioshell_probe --pictures=DIR --phone
##
## The first visit's car on its baseplate, the first screen put away, Full
## chosen; then one of the car's parts selected. --pictures=DIR (not --out,
## the app's own export) takes a picture of each. --phone lays it out for a
## finger.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = "user://studioshell"
var _phone: bool = false
var _tag: String = ""
var _big: String = ""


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
		elif arg.begins_with("--big="):
			_big = arg.trim_prefix("--big=")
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
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	var tag: String = _tag if not _tag.is_empty() else "%dx%d" % [size.x, size.y]
	print("studioshell: a %d x %d window%s" % [size.x, size.y, ", laid out for a finger" if _phone else ""])
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	_check("the model is on the screen (%d parts)" % world.brick_count(), world.brick_count() > 0)
	var frame: Node = _main.get("_frame")
	var shell: Shell = _main.get("_shell")
	if not _phone:
		_check("the studio's frame is mounted", frame != null)
	if frame != null:
		var rail: Control = frame.get("rail")
		_check("the tool rail is in sight", rail != null and rail.is_visible_in_tree())
		_check("the old bar of pictures is not", shell.toolbar == null or not shell.toolbar.is_visible_in_tree())
		var bin: Node = _main.get("_bin")
		var side: Node = _main.get("_side")
		var colours: Control = bin.get("colours")
		_check("the colours are down the right, not under the parts",
			colours != null and side != null and side.is_ancestor_of(colours))
		_check("no compact properties under the parts", _main.get("_bin_props") == null)
		var bar: ModelBar = _main.get("_bar")
		_check("the model is a tab in the top bar", bar.tabs != null and bar.tabs.is_visible_in_tree())
		_check("the top bar is slim: %d units tall" % roundi(bar.size.y), bar.size.y <= 64.0)
	await _shot(tag + "_1_nothing_selected")
	var bricks: Array = world.bricks()
	if not bricks.is_empty():
		# The highest part, in sight from the view a model opens with (the
		# car's roof), not one inside it.
		var chosen: Variant = bricks[0]
		for brick: Variant in bricks:
			if brick.transform.origin.y > chosen.transform.origin.y:
				chosen = brick
		var began: int = Time.get_ticks_usec()
		builder.select_brick(chosen.id, false)
		await process_frame
		var took: float = (Time.get_ticks_usec() - began) / 1000.0
		print("  measure select_to_frame_ms %.2f" % took)
		await _settle()
		_check("one part selected", builder.selection.size() == 1)
		if frame != null:
			var bar: Control = frame.get("selection_bar")
			_check("the selection's bar is in sight beside it", bar != null and bar.is_visible_in_tree())
			if bar != null and bar.is_visible_in_tree():
				var seen: Variant = bar.call("_on_screen", _main.call("_selection_bounds"))
				var covers: bool = seen != null and bar.get_global_rect().intersects(seen as Rect2)
				_check("...and not over the selection (%s, bar %s)" % [str(seen), str(bar.get_global_rect())],
					seen != null and not covers)
			var props: SideDock = _main.get("_props_dock")
			_check("what is selected is in sight down the right", props != null and props.is_open())
		await _shot(tag + "_2_part_selected")
	if not _big.is_empty() and frame != null:
		await _timing(frame)
	await _finish()


## The frame's cost on a big set (--big=PATH, the 2,000-part Pet Shop
## 10218-1): opened as File, Open opens it, a part selected, then an orbit
## of 120 frames with the frame's controls in sight and again with them put
## away, the main thread's own time of each frame (Performance's process
## time) compared at the same moment in the same window; the properties'
## column opened and the selection changed, the frame each takes.
func _timing(frame: Node) -> void:
	var bar: ModelBar = _main.get("_bar")
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var camera: CadCamera = _main.get("_camera")
	var placed: int = await bar.open_with_progress(_big)
	if placed >= 0:
		bar.opened.emit(placed)
	for _n: int in 3000:
		if not Working.is_busy():
			break
		await process_frame
	await _settle()
	await _frames(60)
	print("  the big set: %d parts" % world.brick_count())
	_check("the big set is open (%d parts)" % world.brick_count(), world.brick_count() > 1000)
	var bricks: Array = world.bricks()
	builder.select_brick(bricks[bricks.size() / 2].id, false)
	await _settle()
	var shown: Array = await _orbit(camera, 120)
	var controls: Array[Control] = [frame.get("rail"), frame.get("selection_bar"), frame.get("view_tools"),
		frame.get("make_tools")]
	for control: Control in controls:
		control.visible = false
	var hidden: Array = await _orbit(camera, 120)
	for control: Control in controls:
		control.visible = true
	await _frames(10)
	print("  measure orbit_ui_max_ms %.2f  (frame's controls in sight: max %.2f, p95 %.2f; put away: max %.2f, p95 %.2f)"
		% [maxf(0.0, shown[0] - hidden[0]), shown[0], shown[1], hidden[0], hidden[1]])
	_check("an orbit's frames cost the frame's controls under 16 ms more (p95 %.2f with, %.2f without)"
		% [shown[1], hidden[1]], shown[1] - hidden[1] < 16.0)
	# The properties' column opened: from the press to its first frame, and
	# the dearest frame of its slide.
	var props: SideDock = _main.get("_props_dock")
	props.set_open(false, false)
	await _frames(20)
	var began: int = Time.get_ticks_usec()
	props.set_open(true)
	await process_frame
	var first: float = (Time.get_ticks_usec() - began) / 1000.0
	var slide: float = 0.0
	for _n: int in 20:
		await process_frame
		slide = maxf(slide, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	print("  measure dock_open_first_frame_ms %.2f  dock_slide_max_ms %.2f" % [first, slide])
	_check("the properties' column opens within 50 ms (%.2f ms to its first frame)" % first, first < 50.0)
	# Another part selected: the inspector and the bar follow.
	began = Time.get_ticks_usec()
	builder.select_brick(bricks[bricks.size() / 3].id, false)
	await process_frame
	var reselect: float = (Time.get_ticks_usec() - began) / 1000.0
	print("  measure reselect_first_frame_ms %.2f" % reselect)
	_check("another part selected, its inspector within 50 ms (%.2f ms)" % reselect, reselect < 50.0)


## [max, p95] of the main thread's own time per frame, ms, over [param frames]
## frames of an orbit a few degrees a frame.
func _orbit(camera: CadCamera, frames: int) -> Array:
	var times: Array[float] = []
	for n: int in frames:
		camera.turn_by_drag(Vector2(6.0, 0.0))
		await process_frame
		times.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	times.sort()
	return [times[-1], times[int(times.size() * 0.95)]]


func _settle() -> void:
	await _frames(20)
	await create_timer(SideDock.SLIDE_SECONDS + 0.2).timeout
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
		print("studioshell probe: the studio's frame as laid out")
	else:
		print("studioshell probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
