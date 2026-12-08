## What the app's first seconds cost, in a window: the compile, the build, the
## first frame, the studio usable, every frame of the first ten seconds after
## it, and how many times one control hears its theme change in one frame
## (startcost, 12-08).
##
## layoutloop (12-08) counted one control hearing theme_changed 2,074 times in
## the start's frame: BwTheme's follower smoothed the dark theme's boxes one by
## one, and each box's own "changed" reached the engine's default theme, which
## holds the same boxes (BwTheme.dress_window merged them in), and every control
## with no theme above it was told the theme changed, once a box. No loop, just
## work for nothing at the moment the app is meant to appear.
##
## The window is a browser's canvas in device pixels, laid out as the web lays
## it (Room.device_ratio, Main.scaled_as_web), as start_scale_probe does. A
## start is once a run (Main's statics): with no --ratio it starts 1400 x 900
## @2x here, then @1x in a run of its own in a window half the size.
##
##   tools/probe.sh start_frames_probe --heard          @2x, then @1x, counted
##   PROBE_SIZE=1400x900 tools/probe.sh start_frames_probe --ratio=1     @1x alone, timed
##   godot --path . --resolution 2800x1800 --script src/dev/start_frames_probe.gd -- [--ratio=N] [--heard] [--json=FILE]
##
## --heard counts what each control hears (a call on each theme change, so a
## timing run leaves it off: the storm's count is the bar, its seconds are
## the timing run's). --json=FILE writes the measures. No network
## (BRICKWORKS_API to a closed port).
##
## Its checks: it starts (built, first frame, the parts' search and first part
## shown) within START_MOST; with --heard, no control hears its theme change
## more than THEME_MOST times in a frame of the start (440 before startcost:
## the start's items set in the default theme one by one), nor, above 1x, in a
## frame of the density going to 1x and back. It exits 1 on any FAIL.
extends SceneTree

## The most a start may take to the studio usable, in seconds (a debug start
## from source here is 10-40 s under load).
const START_MOST := 180.0
## The seconds after the first frame whose frames are watched.
const WATCH_S := 10.0
## A frame this long or longer is a stall a person sees.
const SLOW_MS := 50.0
## The most theme changes one control may hear in one frame of the start:
## given its theme, its parent's, the density's smoothing once, a light or
## dark retheme. Before startcost: 440 at the start, 2,074 in layoutloop's sweep.
const THEME_MOST := 8

var _ratio: float = 2.0
## Whether this run starts its ratio alone (--ratio given), or 2x and then 1x.
var _alone: bool = false
var _heard_on: bool = false
var _json: String = ""
var _failures: int = 0
var _main: Node

## Per frame: instance id -> theme changes heard this frame.
var _heard: Dictionary = {}
var _heard_most: int = 0
var _heard_most_id: int = 0
var _heard_most_path: String = ""
var _heard_most_frame: int = -1
var _heard_frame_total: int = 0
var _heard_total_most: int = 0
var _heard_total_most_frame: int = -1
var _frame: int = 0
var _hooked: Dictionary = {}


func _initialize() -> void:
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--ratio="):
			_ratio = clampf(given.substr("--ratio=".length()).to_float(), 1.0, 4.0)
			_alone = true
		elif given == "--heard":
			_heard_on = true
		elif given.begins_with("--json="):
			_json = given.substr("--json=".length())
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("start_frames_probe: SKIPPED, it needs a window (the theme's follower runs only in one)")
		quit(3)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Room.device_ratio = _ratio
	var engine_ms: int = Time.get_ticks_msec()
	if _heard_on:
		node_added.connect(_added)
		process_frame.connect(_next_frame)
	var t0: int = Time.get_ticks_usec()
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	var compiled: float = _since(t0)
	var scene: PackedScene = load("res://src/main.tscn")
	_main = scene.instantiate()
	var made: float = _since(t0)
	root.add_child(_main)
	var readied: float = _since(t0)
	await RenderingServer.frame_post_draw
	var first: float = _since(t0)
	var window: Vector2i = DisplayServer.window_get_size()
	print("start_frames_probe: a %dx%d window as %dx%d @%sx, engine up in %d ms, load %s" % [window.x, window.y,
		roundi(Room.across()), roundi(Room.down()), str(_ratio), engine_ms,
		FileAccess.get_file_as_string("/proc/loadavg").get_slice(" ", 0)])
	# Every frame from the first drawn one: when each began, by the probe's
	# own resumption at process_frame.
	var stamps: PackedInt64Array = PackedInt64Array([Time.get_ticks_usec()])
	var usable: float = -1.0
	var built: float = -1.0
	while _since(t0) < first + WATCH_S * 1000.0 or (usable < 0.0 and _since(t0) < START_MOST * 1000.0):
		await process_frame
		stamps.append(Time.get_ticks_usec())
		if built < 0.0 and bool(_main.get("_built")):
			built = _since(t0)
		if usable < 0.0 and _usable():
			usable = _since(t0)
	# Frames as the gaps between starts, the first watched one first.
	var frames: Array = []
	var slow: int = 0
	var longest: float = 0.0
	var longest_at: float = 0.0
	var watched: int = 0
	for n: int in range(1, stamps.size()):
		var at: float = (stamps[n - 1] - t0) / 1000.0
		if at > first + WATCH_S * 1000.0:
			break
		var ms: float = (stamps[n] - stamps[n - 1]) / 1000.0
		watched += 1
		frames.append([snappedf(at, 1.0), snappedf(ms, 0.1)])
		if ms >= SLOW_MS:
			slow += 1
		if ms > longest:
			longest = ms
			longest_at = at
	frames.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	print("start_frames_probe: @%sx compiled %.0f ms, made %.0f, ready %.0f, first frame %.0f, built %.0f, usable %.0f (ms from the compile's start)"
		% [str(_ratio), compiled, made, readied, first, built, usable])
	print("start_frames_probe: @%sx %d frames in the %d s after the first, %d of %d ms or more, the longest %.0f ms at %.0f ms; the five longest [at, ms] %s"
		% [str(_ratio), watched, int(WATCH_S), slow, int(SLOW_MS), longest, longest_at, str(frames.slice(0, 5))])
	_check(usable >= 0.0, "it starts at @%sx: the parts' search and first part shown %.1f s after the compile began (at most %d)"
		% [str(_ratio), usable / 1000.0, int(START_MOST)])
	var result: Dictionary = {"ratio": _ratio, "heard_counted": _heard_on, "engine_ms": engine_ms,
		"compiled_ms": compiled, "made_ms": made, "ready_ms": readied, "first_frame_ms": first, "built_ms": built,
		"usable_ms": usable, "watched_frames": watched, "slow_frames": slow, "longest_ms": longest,
		"longest_at_ms": longest_at, "longest_five": frames.slice(0, 5)}
	if _heard_on:
		_next_frame()
		print("start_frames_probe: @%sx the most one control heard its theme change in one frame: %d (%s, frame %d); the most heard by all in one frame: %d (frame %d)"
			% [str(_ratio), _heard_most, _heard_most_path, _heard_most_frame, _heard_total_most, _heard_total_most_frame])
		_check(_heard_most <= THEME_MOST,
			"no control hears its theme change more than %d times in a frame of the start at @%sx (the most: %d, %s)"
			% [THEME_MOST, str(_ratio), _heard_most, _heard_most_path])
		result.merge({"theme_heard_most": _heard_most, "theme_heard_most_path": _heard_most_path,
			"theme_heard_most_frame": _heard_most_frame, "theme_heard_all_most": _heard_total_most})
		if _ratio > 1.0:
			await _turned(result)
		process_frame.disconnect(_next_frame)
	if not _json.is_empty():
		var out := FileAccess.open(_json, FileAccess.WRITE)
		if out != null:
			out.store_string(JSON.stringify(result, "  "))
	if not _alone:
		await _one_alone()
	print("")
	print("%d FAILED" % _failures if _failures else "start_frames_probe: every check passed")
	quit(1 if _failures else 0)


## The density changed while it runs, to 1x and back (a browser zoomed, a
## window taken to another screen, Settings' Interface size), counted as the
## start was: the follower smooths every theme again at each, with the whole
## studio up. One control heard 2,074 there (layoutloop's sweep).
func _turned(result: Dictionary) -> void:
	_heard_most = 0
	_heard_most_path = ""
	_heard_total_most = 0
	Room.device_ratio = 1.0
	root.size_changed.emit()
	for _n: int in 20:
		await process_frame
	Room.device_ratio = _ratio
	root.size_changed.emit()
	for _n: int in 20:
		await process_frame
	print("start_frames_probe: @%sx to 1x and back, the most one control heard its theme change in one frame: %d (%s); by all in one frame: %d"
		% [str(_ratio), _heard_most, _heard_most_path, _heard_total_most])
	_check(_heard_most <= THEME_MOST,
		"no control hears its theme change more than %d times in a frame as the density goes to 1x and back to @%sx (the most: %d, %s)"
		% [THEME_MOST, str(_ratio), _heard_most, _heard_most_path])
	result.merge({"turn_heard_most": _heard_most, "turn_heard_most_path": _heard_most_path,
		"turn_heard_all_most": _heard_total_most})


## 1x started in a run of its own, the same room in points in a window half
## this one's (1400 x 900 for 2800 x 1800), after this one's app is let go:
## its lines said here, its exit a check.
func _one_alone() -> void:
	_main.queue_free()
	for _n: int in 10:
		await process_frame
	var window: Vector2i = DisplayServer.window_get_size() / 2
	var args: PackedStringArray = ["--path", ProjectSettings.globalize_path("res://"), "--resolution",
		"%dx%d" % [window.x, window.y], "--script", "res://src/dev/start_frames_probe.gd", "--", "--ratio=1"]
	if _heard_on:
		args.append("--heard")
	if not _json.is_empty():
		args.append("--json=" + _json.get_basename() + "_1x.json")
	print("")
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), args, output, true)
	for line: String in "\n".join(output).split("\n"):
		if line.begins_with("start_frames_probe") or line.begins_with("PASS") or line.begins_with("FAIL"):
			print(line)
	_check(code == 0, "it starts at @1x too, in a run of its own (exit %d)" % code)


## The studio usable as a person and a flow find it: the parts' search and
## its first part shown (the web's load_check "interactive").
func _usable() -> bool:
	if not _main.has_method("_page_controls"):
		return false
	var named: Dictionary = _main.call("_page_controls")
	var search: Control = named.get("part search") as Control
	var part: Control = named.get("first part") as Control
	return search != null and part != null and search.is_visible_in_tree() and part.is_visible_in_tree()


func _since(t0: int) -> float:
	return (Time.get_ticks_usec() - t0) / 1000.0


func _added(node: Node) -> void:
	var control := node as Control
	if control == null or _hooked.has(control.get_instance_id()):
		return
	_hooked[control.get_instance_id()] = true
	control.theme_changed.connect(_heard_theme.bind(control.get_instance_id()))


func _heard_theme(id: int) -> void:
	var n: int = int(_heard.get(id, 0)) + 1
	_heard[id] = n
	_heard_frame_total += 1
	if n > _heard_most:
		_heard_most = n
		_heard_most_id = id
		_heard_most_frame = _frame
		var held: Object = instance_from_id(id)
		_heard_most_path = str((held as Node).get_path()) if held is Node and (held as Node).is_inside_tree() else str(id)


func _next_frame() -> void:
	if _heard_frame_total > _heard_total_most:
		_heard_total_most = _heard_frame_total
		_heard_total_most_frame = _frame
	_heard_frame_total = 0
	_heard.clear()
	_frame += 1


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
