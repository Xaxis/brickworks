## The app starts at 2x and 3x as it does at 1x: built, its first frame
## drawn, at the density asked for, with no script error on the way, and a
## density changed while it runs (a browser zoomed, a window taken to another
## screen) settles with none either (startfix, 12-07).
##
## rel-m403's preview never started at 1400 x 900 @2x or 390 x 844 @3x, up at
## 1x in 11 s: lookrules2's BwTheme.centre_words moved a button face's room
## above and then its room below with the face's signals live, so the first
## move re-entered the theme follower (BwTheme.Smoother._settle) with the face
## half moved, which took that as the face as made and moved it again, round
## until the page's stack ran out ("RangeError: Maximum call stack size
## exceeded" after the catalogue, the boot page at "Sorting the bin…" for
## good). At 1x the move is nothing, and no check drew the app at 2x: every
## headless run has no follower, and every window was 1x. Here a debug run
## says "Stack overflow" where the web died.
##
## The window is the browser's canvas in device pixels, and the room in points
## is that over the ratio (Room.device_ratio), laid out as the web lays a
## browser out (Main.scaled_as_web): 4200 x 2700 at 3 is 1400 x 900 @3x, and
## 2800 x 1800 at 2 is 1400 x 900 @2x, fit_check's. A start is once a run
## (Main's statics), so 3x is started here and 2x in a run of its own after
## it, in a window two thirds the size, the same data folder and GPU lease;
## --ratio=N starts N alone in this window.
##
##   tools/probe.sh start_scale_probe                 3x, then 2x
##   PROBE_SIZE=2800x1800 tools/probe.sh start_scale_probe --ratio=2       2x alone
##   godot --path . --resolution 4200x2700 --script src/dev/start_scale_probe.gd -- --pictures=DIR
##
## No network (BRICKWORKS_API to a closed port). One PASS or FAIL line per
## check; it exits 1 on any FAIL.
extends SceneTree

## The most a start may take to its first frame, in seconds: a debug start
## from source here is 15-40 s under load, the web's 11 s.
const START_MOST := 180.0

var _ratio: float = 3.0
## Whether this run starts its ratio alone (--ratio given), or 3x and then 2x.
var _alone: bool = false
var _pictures: String = ""
var _failures: int = 0
var _errors := _Errors.new()
var _main: Node


## Every error and script error said while it runs, kept for the checks.
class _Errors extends Logger:
	var lines: PackedStringArray = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String,
			rationale: String, _editor_notify: bool, error_type: int,
			script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		# Where the script was, its innermost few calls: a loop names itself.
		var calls: PackedStringArray = []
		for trace: ScriptBacktrace in script_backtraces:
			for n: int in mini(trace.get_frame_count(), 6):
				calls.append("%s:%d" % [trace.get_frame_function(n), trace.get_frame_line(n)])
		_lock.lock()
		lines.append("%s %s (%s:%d, %s)%s" % [code, rationale, file, line, function,
			"" if calls.is_empty() else " in " + " < ".join(calls)])
		_lock.unlock()

	func since(from: int) -> PackedStringArray:
		_lock.lock()
		var said: PackedStringArray = lines.slice(from)
		_lock.unlock()
		return said

	func count() -> int:
		_lock.lock()
		var n: int = lines.size()
		_lock.unlock()
		return n


func _initialize() -> void:
	OS.add_logger(_errors)
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--ratio="):
			_ratio = clampf(given.substr("--ratio=".length()).to_float(), 1.0, 4.0)
			_alone = true
		elif given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("start_scale_probe: SKIPPED, it needs a window (the theme's follower draws nothing headless)")
		quit(3)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	# A browser at this ratio, from the start: the room in points, laid out as
	# the web lays it (Main.sized_factor's browser branch).
	Room.device_ratio = _ratio
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	print("start_scale_probe: a %dx%d window as %dx%d @%sx" % [window.x, window.y,
		roundi(Room.across()), roundi(Room.down()), str(_ratio)])
	var began: int = Time.get_ticks_msec()
	var errors_before: int = _errors.count()
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	while not bool(_main.get("_built")) and Time.get_ticks_msec() - began < START_MOST * 1000.0:
		await process_frame
	var built: bool = bool(_main.get("_built"))
	if built:
		await RenderingServer.frame_post_draw
	var first_frame: float = (Time.get_ticks_msec() - began) / 1000.0
	_check(built and first_frame <= START_MOST,
		"it starts at @%sx: built and its first frame drawn in %.1f s (at most %d)" % [str(_ratio), first_frame,
			int(START_MOST)])
	var dense: float = _window_dense()
	var smoother: Node = root.get_node_or_null("BwSmoother")
	var smoothed: float = float(smoother.get("dense")) if smoother != null else 0.0
	_check(dense >= _ratio - 0.01 and is_equal_approx(smoothed, dense),
		"at the density a %sx browser has: %.2f pixels a unit, the theme smoothed at %.2f" % [str(_ratio), dense,
			smoothed])
	await _a_while(30)
	await _picture("start_%sx.png" % str(_ratio))
	_said_none(errors_before, "no error while it started at @%sx" % str(_ratio))
	await _two_rooms(smoother)
	if _failures > 0:
		# Said already; a loop's errors run to a gigabyte of log a pass
		# (lookrules2's: 44,020 overflows starting, as many turning).
		print("start_scale_probe: not turned or started again, its start failed")
		_finish()
		return
	# The density changed while it runs, to 1x and back: every control's
	# faces smoothed again at each (BwTheme.Smoother._check).
	var errors_turned: int = _errors.count()
	Room.device_ratio = 1.0
	root.size_changed.emit()
	await _a_while(30)
	var at_one: float = _window_dense()
	Room.device_ratio = _ratio
	root.size_changed.emit()
	await _a_while(30)
	var back: float = _window_dense()
	smoothed = float(smoother.get("dense")) if smoother != null else 0.0
	_check(at_one < dense - 0.5 and is_equal_approx(back, dense) and is_equal_approx(smoothed, back),
		"the density changed while it runs, %.2f to %.2f and back to %.2f, the theme following (%.2f)"
		% [dense, at_one, back, smoothed])
	_said_none(errors_turned, "no error as the density changed")
	if not _alone:
		await _two_alone()
	_finish()


## 2x started in a run of its own, the same room in points in a window two
## thirds this one's (2800 x 1800 for 4200 x 2700), after this one's app is
## let go: its lines said here, its exit a check.
func _two_alone() -> void:
	_main.queue_free()
	await _a_while(10)
	var window: Vector2i = DisplayServer.window_get_size() * 2 / 3
	var args: PackedStringArray = ["--path", ProjectSettings.globalize_path("res://"), "--resolution",
		"%dx%d" % [window.x, window.y], "--script", "res://src/dev/start_scale_probe.gd", "--", "--ratio=2"]
	if not _pictures.is_empty():
		args.append("--pictures=" + _pictures)
	print("")
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), args, output, true)
	for line: String in "\n".join(output).split("\n"):
		if line.begins_with("start_scale_probe") or line.begins_with("PASS") or line.begins_with("FAIL") \
				or line.begins_with("    ") or line.contains("Stack overflow"):
			print(line)
	_check(code == 0, "it starts at @2x too, in a run of its own (exit %d)" % code)


## A face's room above and then its room below moved one at a time with its
## signals live, as lookrules2's centre_words moved them, on a button drawn at
## this density: the theme's follower settles it once, after the change and
## never inside it, with both rooms, and is at rest after (guards, 12-07).
## Before, each move woke the follower at once: the face was settled with its
## top moved and its bottom not, and settled again inside that settle.
func _two_rooms(smoother: Node) -> void:
	var at: String = "@%sx" % str(_ratio)
	if smoother == null:
		_check(false, "the theme's follower (BwSmoother) is there to drive at %s" % at)
		return
	var button := Button.new()
	button.text = "Two rooms"
	var face := StyleBoxFlat.new()
	face.bg_color = Color(0.2, 0.22, 0.26)
	face.border_color = Color(1, 1, 1, 0.1)
	face.set_border_width_all(1)
	face.set_corner_radius_all(8)
	face.content_margin_top = 4.0
	face.content_margin_bottom = 4.0
	button.add_theme_stylebox_override("normal", face)
	_main.add_child(button)
	await _a_while(3)
	var base: Array = face.get_meta(&"bw_smooth_base", [])
	_check(base.size() == 12 and is_equal_approx(float(base[7]), 4.0),
		"a rounded face given to a button at %s is smoothed by the follower (its base %s)" % [at, str(base.slice(6, 10))])
	var counted: bool = smoother.get("counting") != null
	if counted:
		smoother.set("counting", true)
		(smoother.get("counts") as Dictionary).clear()
	var id: int = button.get_instance_id()
	face.content_margin_top = 9.0
	var between_base: Array = face.get_meta(&"bw_smooth_base", [])
	var between: int = int((smoother.get("counts") as Dictionary).get(id, 0)) if counted else -1
	face.content_margin_bottom = 9.0
	var inside: int = int((smoother.get("counts") as Dictionary).get(id, 0)) if counted else -1
	_check(counted and between == 0 and inside == 0 and between_base == base,
		"its top room then its bottom room moved with its signals live at %s: the follower settled nothing inside the change (%s settles of it between the two, %s by the end of the second, its base %s)"
		% [at, str(between) if counted else "no count of", str(inside) if counted else "no count of",
			"unmoved" if between_base == base else "moved to the half-made " + str(between_base.slice(6, 10))])
	await process_frame
	var once: int = int((smoother.get("counts") as Dictionary).get(id, 0)) if counted else -1
	var after: Array = face.get_meta(&"bw_smooth_base", [])
	var whole: bool = after.size() == 12 and is_equal_approx(float(after[7]), 9.0) \
		and is_equal_approx(float(after[9]), 9.0) and face.get_meta(&"bw_smooth_out", []) == BwTheme._edges(face) \
		and is_equal_approx(face.content_margin_top, 9.0) and is_equal_approx(face.content_margin_bottom, 9.0)
	_check(once == 1 and whole,
		"settled in one pass the frame after at %s: %s settle of it, its base both rooms %s, the face as smoothed %s"
		% [at, str(once) if counted else "no count of a", str(after.slice(6, 10)), str(whole)])
	await _a_while(6)
	var rest: int = int((smoother.get("counts") as Dictionary).get(id, 0)) if counted else -1
	var nested: int = int(smoother.get("nested")) if counted else -1
	_check(rest == 1 and nested == 0,
		"and at rest after at %s: %s settle of it 6 frames on, %s settles begun inside another" % [at,
			str(rest) if counted else "no count of a", str(nested) if counted else "no count of"])
	if counted:
		smoother.set("counting", false)
		(smoother.get("counts") as Dictionary).clear()
	button.queue_free()
	await process_frame


func _window_dense() -> float:
	return absf(root.get_final_transform().get_scale().y)


## A check that nothing was said since [param from]: the first few said.
func _said_none(from: int, what: String) -> void:
	var said: PackedStringArray = _errors.since(from)
	_check(said.is_empty(), "%s (%d said)" % [what, said.size()])
	for line: String in said.slice(0, 6):
		print("    " + line)


func _a_while(frames: int) -> void:
	for _n: int in frames:
		await process_frame


func _picture(name: String) -> void:
	if _pictures.is_empty():
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_pictures)
	root.get_texture().get_image().save_png(_pictures.path_join(name))
	print("  picture: %s" % _pictures.path_join(name))


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "the app starts at @%sx%s: every check passed"
		% [str(_ratio), "" if _alone else " and @2x"])
	quit(1 if _failures else 0)
