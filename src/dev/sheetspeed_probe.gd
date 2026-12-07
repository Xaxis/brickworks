## sheetspeed: the Parts sheet a finger opens from the phone's bar is there at
## once (sheetspeed, 2026-12-04).
##
##   godot --path . --resolution 390x844 --script src/dev/sheetspeed_probe.gd
##   tools/probe.sh sheetspeed_probe
##   PROBE_SIZE=430x932 tools/probe.sh sheetspeed_probe   (844x390, 820x1180 too)
##
## phonewalk (2026-12-04) found the sheet slow to open on 6 of 6 phone
## contexts in a browser: 113 to 215 ms of script before it drew. Here, at a
## browser's scale as bin_list_top_probe holds it (a tablet laid out wide),
## the studio opened and left to settle, Parts is tapped as a finger taps it
## OPENS times, Done between, and each open is timed from the frame that
## handles the lift:
##   frames   to the first frame drawn with the sheet where it stays and every
##            tile in its sight where it stays: 2 at most the first time, 1
##            after;
##   worst    the main thread's own time on a CPU (ProbeTime.ran_ms: not its
##            wait for one, on a shared box) of each frame from the lift's to
##            FILL frames on: none over 33 ms;
##   still    from that first frame on, every tile in sight shows the same
##            part at the same place: nothing jumps or changes order as the
##            rest of the list fills in;
##   head     from the sheet's first frame at its place on, the search and
##            the chips stay where they are as the tiles come in under them;
##   kept     a later open shows the tiles the first one made, not new ones.
## --sections=1 says where each open's main-thread time went, by the timed
## sections a tree instrumented for it records (res://src/dev/sheet_trace.gd,
## SheetTrace); a tree without them says only the frames.
## --pictures=DIR keeps the first frame that shows the sheet, each open, and
## the first with its tiles when that is a later one.
## Exits non-zero when a check fails.
extends SceneTree

const OPENS := 5
## Frames after the lift's that make the opening: the list's rest comes in a
## frame on, its pictures asked for in sight.
const FILL := 45
## The most a frame of the opening may take of the main thread's own time.
const WORST_MS := 33.0

var _failures: int = 0
var _main: Node
var _phone: PhoneShell
## The parts browser the sheet holds (phoneparts, 12-07; the old bin before),
## its grid of tiles the window they are seen through and their holder both.
var _bin: Control
var _scroll: Control
var _grid: Control
var _parts: Control
var _at := Vector2.ZERO
var _sections: bool = false
var _pictures: String = ""
## Each frame drawn while an open is watched: [process frame, usec, ran ms,
## sheet rect, [[part, rect], ...] of the tiles in sight, ran ms as the
## frame's process began, ran ms as its drawing began].
var _log: Array = []
var _watching: bool = false
var _shot_wanted: bool = false
## Whether this open's first frame with the sheet has been kept as a picture.
var _sheet_shot: bool = false
var _trace: Variant = null
var _open: int = 0
## The main thread's time this probe spent keeping pictures: left out of
## every frame's.
var _kept_ms: float = 0.0
var _ran_process: float = 0.0
var _ran_pre_draw: float = 0.0
var _warm: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no window — this probe needs one")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sections="):
			_sections = arg.get_slice("=", 1) == "1"
		elif arg.begins_with("--pictures="):
			_pictures = arg.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(_pictures)
		elif arg.begins_with("--warm="):
			_warm = arg.get_slice("=", 1)
	if ResourceLoader.exists("res://src/dev/sheet_trace.gd"):
		_trace = load("res://src/dev/sheet_trace.gd")
	var window: Vector2i = DisplayServer.window_get_size()
	var wide: bool = mini(window.x, window.y) >= Phone.NARROW
	Phone._on = 1
	Phone._wide = wide
	Input.emulate_touch_from_mouse = true
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = false
	_phone = _main.get("_phone")
	if not wide:
		# A phone draws at a browser's scale, as field_drag_probe holds it.
		_phone.set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
	# A measure of what the first drawing of the tiles' loading shimmer
	# costs: drawn once ahead, on a square in a corner, with --warm=shimmer.
	if _warm == "shimmer":
		var square := ColorRect.new()
		square.material = ThumbTile._shimmer_material()
		square.size = Vector2(8, 8)
		root.add_child(square)
		await _frames(30)
		square.queue_free()
	# Settled, as a person taps Parts a moment after the studio is there.
	await _wait(3000)
	# Made by then (PhoneShell._warm_soon, once the catalogue is here).
	_phone.call("_ensure_browser")
	_bin = _phone.get("browser")
	_grid = _bin.call("grid")
	_scroll = _grid
	_parts = _phone.get("_parts")
	var parts_button: Control = _phone.get("_tool_buttons").get("parts")
	print("  the window %s, %s units, laid out for a %s; load %.0f on %d cores; the sheet holds %d nodes, %d tiles"
		% [window, root.get_visible_rect().size, "tablet" if wide else "phone", ProbeTime.box_load(),
			ProbeTime.cores(), _count(_parts), _grid.get_child_count()])
	if _trace != null and _sections:
		_time_sorts(_parts)
	RenderingServer.frame_post_draw.connect(_drawn)
	process_frame.connect(func() -> void: _ran_process = _ran())
	RenderingServer.frame_pre_draw.connect(func() -> void: _ran_pre_draw = _ran())

	var first_tiles: Dictionary = {}
	for n: int in OPENS:
		_open = n + 1
		if _parts.visible:
			await _tap(_parts.get("done"))
			await _wait(600)
		if not _check("open %d: the sheet closed before Parts is tapped" % (n + 1), not _parts.visible):
			break
		await _wait(800)
		var lift: int = await _tap_lift(parts_button)
		await _frames(FILL)
		_watching = false
		var said: Dictionary = _judge(n, lift)
		if _trace != null and _sections:
			_say_sections(_trace.call("take"))
		var tiles: Dictionary = {}
		for child: Node in _grid.get_children():
			tiles[child.get_instance_id()] = true
		if n == 0:
			first_tiles = tiles
		else:
			var again: int = 0
			for id: int in tiles:
				if first_tiles.has(id):
					again += 1
			_check("open %d: its %d tiles the first open's (%d of them)" % [n + 1, tiles.size(), again],
				again == tiles.size())
		if said.is_empty():
			break
	_finish()


## A tap on [param control], timed from its lift: the process frame the
## lift was given in, which the next frame handles.
func _tap_lift(control: Control) -> int:
	_touch_at(root.get_final_transform() * (control.get_screen_transform() * (control.size * 0.5)), true)
	await _frames(3)
	_log.clear()
	_watching = true
	_shot_wanted = not _pictures.is_empty()
	_sheet_shot = false
	if _trace != null:
		_trace.call("start", _sections)
	var lift: int = Engine.get_process_frames()
	var now: float = _ran()
	_log.append([lift, Time.get_ticks_usec(), now, Rect2(), [], now, now, _compiled(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), []])
	_touch_at(_at, false)
	return lift


## The pipelines the renderer has compiled so far: for 2D, meshes, surfaces,
## at draw time and specialised.
func _compiled() -> PackedInt32Array:
	var counts := PackedInt32Array()
	for info: RenderingServer.RenderingInfo in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		counts.append(RenderingServer.get_rendering_info(info))
	return counts


## The pipelines compiled between two counts (_compiled), by kind.
func _compiled_since(now: PackedInt32Array, was: PackedInt32Array) -> String:
	var said := PackedStringArray()
	for i: int in now.size():
		if now[i] != was[i]:
			said.append("%d %s" % [now[i] - was[i], ["2D", "mesh", "surface", "at draw", "specialised"][i]])
	return "no pipelines compiled" if said.is_empty() else "pipelines compiled: " + ", ".join(said)


## The main thread's own time, less what keeping pictures took.
func _ran() -> float:
	return ProbeTime.ran_ms() - _kept_ms


## One frame drawn while an open is watched.
func _drawn() -> void:
	if not _watching:
		return
	if _trace != null:
		_trace.call("mark")
	var sight: Array = []
	if _parts.visible:
		var view: Rect2 = _scroll.get_global_rect()
		for child: Node in _grid.get_children():
			var tile: Control = child as Control
			if tile == null or not tile.is_visible_in_tree():
				continue
			var at: Rect2 = tile.get_global_rect()
			# A tile of the browser's pool says its part by what it is bound to.
			var cell := tile as PartsDock.Cell
			var part: String = (cell.info.id if cell.info != null else "") if cell != null else ""
			if cell != null and at.size.x > 1.0 and view.intersects(at):
				sight.append([part, at])
	var sheet: Rect2 = _parts.get_global_rect() if _parts.visible else Rect2()
	# The head a person reads first: the search and the chips under it.
	var head: Array = []
	if _parts.visible:
		head = [(_bin.get("_search") as Control).get_global_rect(),
			(_bin.find_child("KindsLine", true, false) as Control).get_global_rect()]
	_log.append([Engine.get_process_frames(), Time.get_ticks_usec(), _ran(), sheet, sight,
		_ran_process, _ran_pre_draw, _compiled(), RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), head])
	# The sheet's first frame, and the first with its tiles when that is a later one.
	if _shot_wanted and _parts.visible and (not _sheet_shot or not sight.is_empty()):
		_shot_wanted = sight.is_empty()
		_sheet_shot = true
		var began: float = ProbeTime.ran_ms()
		var window: Vector2i = DisplayServer.window_get_size()
		root.get_texture().get_image().save_png("%s/open%d_frame%d_%dx%d.png" % [_pictures, _open,
			int(_log.back()[0]) - int(_log[0][0]), window.x, window.y])
		_kept_ms += ProbeTime.ran_ms() - began


## Each open's frames to the sheet, its worst frame and whether anything in
## sight moved, said and checked.
func _judge(n: int, lift: int) -> Dictionary:
	if _log.size() < 3:
		_check("open %d: frames drawn after the lift (%d)" % [n + 1, _log.size() - 1], false)
		return {}
	var last: Array = _log.back()
	var final_sheet: Rect2 = last[3]
	var final_sight: Array = last[4]
	var shown: int = -1
	for i: int in range(1, _log.size()):
		var row: Array = _log[i]
		if (row[3] as Rect2).is_equal_approx(final_sheet) and not (row[4] as Array).is_empty() \
				and _same(row[4], final_sight):
			shown = i
			break
	var frames: int = int(_log[shown][0]) - lift if shown > 0 else -1
	var worst: float = 0.0
	var worst_at: int = 0
	var spent: PackedStringArray = []
	for i: int in range(1, _log.size()):
		var took: float = float(_log[i][2]) - float(_log[i - 1][2])
		if i <= 8:
			spent.append("%.1f" % took)
		if took > worst:
			worst = took
			worst_at = int(_log[i][0]) - lift
	var to_shown: float = float(_log[shown][2]) - float(_log[0][2]) if shown > 0 else -1.0
	var wall: float = (int(_log[shown][1]) - int(_log[0][1])) / 1000.0 if shown > 0 else -1.0
	var moved: int = 0
	if shown > 0:
		for i: int in range(shown + 1, _log.size()):
			if not _same(_log[i][4], _log[shown][4]):
				moved += 1
	# The search and chips from the sheet's first frame at its place on: the
	# tiles coming in under them a frame later move neither.
	var head_moved: int = 0
	var placed: int = -1
	for i: int in range(1, _log.size()):
		if placed < 0 and (_log[i][3] as Rect2).is_equal_approx(final_sheet):
			placed = i
		if placed > 0 and i > placed:
			var was: Array = _log[i - 1][9]
			var now_head: Array = _log[i][9]
			if was.size() != now_head.size() or (not was.is_empty() and (not (was[0] as Rect2).is_equal_approx(now_head[0])
					or not (was[1] as Rect2).is_equal_approx(now_head[1]))):
				head_moved += 1
	var most: int = 2 if n == 0 else 1
	print("  open %d: shown in frame %d (%.1f ms of the main thread's, %.1f ms by the clock), %d tiles in sight; frames from the lift: %s ms; worst %.1f ms in frame %d; load %.0f"
		% [n + 1, frames, to_shown, wall, (_log[shown][4] as Array).size() if shown > 0 else 0,
			", ".join(spent), worst, worst_at, ProbeTime.box_load()])
	# Each of the first frames by its parts: the input it handled (the tap),
	# its process and what that deferred (layouts, sorts, draws), and the
	# drawing.
	for i: int in range(1, mini(4, _log.size())):
		var row: Array = _log[i]
		print("      frame %d: input %.1f, process %.1f, drawing %.1f ms; %s, textures %+d KB"
			% [int(row[0]) - lift, float(row[5]) - float(_log[i - 1][2]), float(row[6]) - float(row[5]),
				float(row[2]) - float(row[6]), _compiled_since(row[7], _log[i - 1][7]),
				(int(row[8]) - int(_log[i - 1][8])) / 1024])
	_check("open %d: the sheet and what is in its sight drawn within %d frame%s of the lift (%d)"
		% [n + 1, most, "" if most == 1 else "s", frames], shown > 0 and frames <= most)
	_check("open %d: no frame of the opening over %.0f ms of the main thread's own (worst %.1f, frame %d)"
		% [n + 1, WORST_MS, worst, worst_at], worst <= WORST_MS)
	_check("open %d: nothing in sight moved or changed as the list filled (%d frames of %d after)"
		% [n + 1, moved, _log.size() - 1 - shown], shown > 0 and moved == 0)
	_check("open %d: the search and chips held still from the sheet's first frame at its place, frame %d (moved in %d frames)"
		% [n + 1, int(_log[placed][0]) - lift if placed > 0 else -1, head_moved], placed > 0 and head_moved == 0)
	return {"frames": frames, "worst": worst}


## Every container's layout under [param node] timed as a section, from
## its pre_sort_children to its sort_children, by its class.
func _time_sorts(node: Node) -> void:
	for child: Node in node.get_children():
		_time_sorts(child)
	var box := node as Container
	if box == null:
		return
	var name: String = "sort %s" % box.get_class()
	box.pre_sort_children.connect(func() -> void: box.set_meta("sheetspeed_sort", Time.get_ticks_usec()))
	box.sort_children.connect(func() -> void:
		_trace.call("add", name, int(box.get_meta("sheetspeed_sort", Time.get_ticks_usec()))))


func _count(node: Node) -> int:
	var count: int = 1
	for child: Node in node.get_children():
		count += _count(child)
	return count


## Whether two frames' tiles in sight show the same parts at the same places.
func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i: int in a.size():
		if a[i][0] != b[i][0] or not (a[i][1] as Rect2).is_equal_approx(b[i][1]):
			return false
	return true


## The timed sections of the first frames one by one (frame 0 the lift's,
## 1 the one that handles it), and of the rest of the opening together:
## each section's own time, less the sections timed inside it, and whole.
func _say_sections(taken: Dictionary) -> void:
	var frames: Array = taken.get("frames", [])
	var rest: Array = []
	for i: int in frames.size():
		if i < 3:
			print("      frame %d's sections (own, whole):" % i)
			_say_spent(_trace.call("spent", frames[i]), 0.1)
		else:
			rest.append_array(frames[i])
	print("      frames 3 on, together:")
	_say_spent(_trace.call("spent", rest), 0.1)


func _say_spent(spent: Dictionary, least_ms: float) -> void:
	var names: Array = spent.keys()
	names.sort_custom(func(x: String, y: String) -> bool: return spent[x][0] > spent[y][0])
	for name: String in names:
		if spent[name][1] / 1000.0 >= least_ms:
			print("        %-40s %7.2f %7.2f ms  %5d calls" % [name, spent[name][0] / 1000.0,
				spent[name][1] / 1000.0, spent[name][2]])


func _finish() -> void:
	print("\n%s" % ("sheetspeed: the Parts sheet opens at once" if _failures == 0
		else "sheetspeed: %d FAILED" % _failures))
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


## A finger's tap on [param control] where it is drawn.
func _tap(control: Control) -> void:
	_touch_at(root.get_final_transform() * (control.get_screen_transform() * (control.size * 0.5)), true)
	await _frames(3)
	_touch_at(_at, false)
	await _frames(2)


func _touch_at(at: Vector2, pressed: bool) -> void:
	_at = at
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = at
	touch.pressed = pressed
	Input.parse_input_event(touch)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


## Frames for [param ms] by the clock, ten at least.
func _wait(ms: float) -> void:
	var began: int = Time.get_ticks_msec()
	await _frames(10)
	while Time.get_ticks_msec() - began < ms:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok
