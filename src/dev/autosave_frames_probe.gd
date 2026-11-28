## The autosave's frames: what the autosave's own work takes of each frame
## while it makes and writes the model, a few seconds after an edit, as a
## person builds.
##
##   godot --path . --resolution 1400x900 --script src/dev/autosave_frames_probe.gd \
##       [-- --sets=orthanc,10176-1,10194-1]
##
## 2.5 s after any change the autosave writes the working model, a big one
## over frames (ModelStore._autosave_paced). Up to savecopy its copies were
## made in one go on the main thread: a Brick per part of a model opened
## from someone else's file (10176-1: 17.6 ms, then 2.1 to let go of), and
## the whole model copied home while a section is broken out (Orthanc: 64 to
## 79 ms, freed in 29 to 32).
##
## The autosave runs where nothing else of the app's does: in what waits on
## the frame (its slices, its wait for the worker, its write, each resumed by
## process_frame), and in Main._process, which begins it (ModelStore.tick).
## Each frame both are timed: process_frame from its first handler
## (connected before anything waits on it) to a handler connected at the
## last frame's end (after everything that waits on it), and Main._process
## between a node just before Main and Main's first child. Their sum is the
## autosave's own time in a frame it is being made, begun or written in
## (at either end, or due at the start and neither at the end); the whole
## frame's scripts and the worst frame outside it are said beside it. On a
## busy box a whole frame is long whatever the autosave does (other
## windows', other probes' turns), which its own time leaves out. The same
## probe runs on a checkout from before savecopy.
##
## For each set: opened and left to settle; a part painted, and the autosave
## waited for; another painted; a section broken out (its top 40 parts); a
## part painted while it is out. Checked: the autosave's own worst frame in
## each against BAR_MS. Said beside it: its frames over 8 ms.
extends SceneTree

const SETS := {
	"orthanc": "res://models/orthanc.ldr",
	"10176-1": "res://vendor/omr/files/10176-1.mpd",
	"10194-1": "res://vendor/omr/files/10194-1.mpd",
}
const BAR_MS := 16.0
const LIST_MS := 8.0
const LAST := 2000000000

## Where each frame's stamps are kept ([member _marks]).
enum { BEGAN, RESUMED, MAIN_IN, MAIN_OUT, ENDED, FRAME, FLAGS_IN, FLAGS_OUT }


## Calls [member probe]'s [member stamp] at its turn of the frame.
class Mark extends Node:
	var probe: Object
	var stamp: StringName

	func _process(_delta: float) -> void:
		probe.call(stamp)


var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _marks: Array = [0, 0, 0, 0, 0, -1, 0, 0]
var _phase: String = ""
## Phase -> {frames, save_frames, own_worst, own_at, own_over, own_over8,
## listed, whole_worst, other_worst, other_at}.
var _seen: Dictionary = {}


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


## 1 while the autosave is being made, 2 while one is due.
func _flags() -> int:
	if _store == null:
		return 0
	return (1 if bool(_store.get("_autosaving")) else 0) | (2 if bool(_store.get("_pending")) else 0)


func _mark(stamp: StringName, priority: int) -> Mark:
	var mark := Mark.new()
	mark.probe = self
	mark.stamp = stamp
	mark.process_priority = priority
	return mark


func _run() -> void:
	process_frame.connect(_on_frame)
	await process_frame
	var names: Array = SETS.keys()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sets="):
			names = Array(arg.trim_prefix("--sets=").split(",", false))
	print("  %s, %s" % [RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name()])
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	# A probe keeps no working model unless it turns that on (Main).
	_store.keeps = true
	DirAccess.remove_absolute(ModelStore.autosave())
	# Main._process between these two: one just before Main, at its priority,
	# and Main's first child, processed straight after it.
	var before: Mark = _mark(&"_stamp_main_in", _main.process_priority)
	root.add_child(before)
	root.move_child(before, _main.get_index())
	_main.add_child(_mark(&"_stamp_main_out", _main.process_priority), false,
		Node.INTERNAL_MODE_FRONT)
	root.add_child(_mark(&"_stamp_end", LAST))
	for name: String in names:
		if not SETS.has(name):
			_check("%s is a set this probe knows" % name, false)
			continue
		await _one_set(name, SETS[name])
	_finish()


func _stamp_main_in() -> void:
	_marks[MAIN_IN] = Time.get_ticks_usec()


func _stamp_main_out() -> void:
	_marks[MAIN_OUT] = Time.get_ticks_usec()


## The frame's scripts ended, the flags then, and the next frame's
## process_frame to be stamped once all that waits on it has run.
func _stamp_end() -> void:
	_marks[ENDED] = Time.get_ticks_usec()
	_marks[FRAME] = Engine.get_process_frames()
	_marks[FLAGS_OUT] = _flags()
	process_frame.connect(_stamp_resumed, CONNECT_ONE_SHOT)


func _stamp_resumed() -> void:
	_marks[RESUMED] = Time.get_ticks_usec()


## The frame that has just ended, judged; this one's start stamped.
func _on_frame() -> void:
	var now: int = Time.get_ticks_usec()
	if not _phase.is_empty() and int(_marks[FRAME]) == Engine.get_process_frames() - 1 \
			and int(_marks[BEGAN]) > 0:
		var began: int = int(_marks[BEGAN])
		var resumed: int = maxi(int(_marks[RESUMED]) - began, 0)
		var in_main: int = maxi(int(_marks[MAIN_OUT]) - int(_marks[MAIN_IN]), 0) \
			if int(_marks[MAIN_IN]) >= began else 0
		var own: float = float(resumed + in_main) / 1000.0
		var whole: float = float(int(_marks[ENDED]) - began) / 1000.0
		var at_start: int = int(_marks[FLAGS_IN])
		var at_end: int = int(_marks[FLAGS_OUT])
		# Being made at either end, or begun in it (due at its start, neither
		# due nor making at its end: a write in one go).
		var saving: bool = (at_start & 1) != 0 or (at_end & 1) != 0 \
			or ((at_start & 2) != 0 and (at_end & 3) == 0)
		var seen: Dictionary = _seen[_phase]
		seen["frames"] = int(seen["frames"]) + 1
		if saving:
			seen["save_frames"] = int(seen["save_frames"]) + 1
			seen["whole_worst"] = maxf(float(seen["whole_worst"]), whole)
			if own > float(seen["own_worst"]):
				seen["own_worst"] = own
				seen["own_at"] = int(seen["frames"])
			if own > BAR_MS:
				seen["own_over"] = int(seen["own_over"]) + 1
			if own > LIST_MS:
				seen["own_over8"] = int(seen["own_over8"]) + 1
				if (seen["listed"] as Array).size() < 16:
					(seen["listed"] as Array).append("%.1f/%.1f@%d" % [own, whole, int(seen["frames"])])
		elif whole > float(seen["other_worst"]):
			seen["other_worst"] = whole
			seen["other_at"] = int(seen["frames"])
	_marks[BEGAN] = now
	_marks[RESUMED] = 0
	_marks[MAIN_IN] = 0
	_marks[MAIN_OUT] = 0
	_marks[FLAGS_IN] = _flags()


func _begin(phase: String) -> void:
	_phase = phase
	_seen[phase] = {"frames": 0, "save_frames": 0, "own_worst": 0.0, "own_at": 0, "own_over": 0,
		"own_over8": 0, "listed": [], "whole_worst": 0.0, "other_worst": 0.0, "other_at": 0}


## Frames until the model is laid, nothing is on its way, and the working
## model is written as it stands; then a few more.
func _settled(within_ms: int = 240000) -> bool:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		if not _world.is_being_laid() and _store.awaited.is_empty() and _store.written() \
				and not bool(_store.get("_pending")):
			await _frames(30)
			return true
	return false


func _one_set(name: String, path: String) -> void:
	print("")
	print("%s:" % name)
	_phase = ""
	var placed: int = int(_main.call("_open", ProjectSettings.globalize_path(path)))
	_check("%s opens (%d parts)" % [name, placed], placed > 0)
	if placed <= 0:
		return
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	var calm: bool = await _settled()
	_check("%s: opened and written within 240 s" % name, calm)
	await _frames(60)
	var bricks: Array = _world.bricks()
	var standing: Array = bricks.filter(func(brick: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(brick.id))
	standing.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool: return a.id < b.id)
	await _edit(name, "paint", func() -> void: _paint(standing[standing.size() / 2]))
	await _edit(name, "paint again", func() -> void: _paint(standing[standing.size() / 3]))
	var tops: Array = standing.duplicate()
	tops.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool:
		return a.transform.origin.y > b.transform.origin.y \
			or a.transform.origin.y == b.transform.origin.y and a.id < b.id)
	var ids := PackedInt64Array()
	for brick: BrickWorld.Brick in tops.slice(0, 40):
		ids.append(brick.id)
	var sections: Sections = (_main.get("_shell") as Node).get("sections").get("sections")
	var said: Array = [""]
	await _edit(name, "broken out", func() -> void:
		said[0] = str(sections.break_out_parts(ids).get("words", ""))
		_main.call("_on_model_edited"))
	print("    broken out: %s" % said[0])
	await _edit(name, "paint while out", func() -> void: _paint(standing[standing.size() / 4]))


func _paint(brick: BrickWorld.Brick) -> void:
	_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
	_main.call("_on_model_edited")


## [param act] done as a person's edit, then frames until the autosave has
## written it; what each took, said and judged.
func _edit(name: String, what: String, act: Callable) -> void:
	_begin("%s %s" % [name, what])
	var began: int = Time.get_ticks_msec()
	act.call()
	var calm: bool = await _settled(120000)
	var took: int = Time.get_ticks_msec() - began
	_phase = ""
	var seen: Dictionary = _seen["%s %s" % [name, what]]
	print(("    %s: written %d ms after (%s); %d frames, the autosave's %d: its own worst %.1f ms"
		+ " (frame %d), %d over %.0f ms, %d over %.0f ms (own/whole) %s; its frames' worst whole"
		+ " %.1f ms; the worst other frame %.1f ms (frame %d)")
		% [what, took, "settled" if calm else "NOT within 120 s", seen["frames"], seen["save_frames"],
		seen["own_worst"], seen["own_at"], seen["own_over"], BAR_MS, seen["own_over8"], LIST_MS,
		str(seen["listed"]), seen["whole_worst"], seen["other_worst"], seen["other_at"]])
	print("AUTOSAVE %s|%s own %.1f over16 %d over8 %d frames %d whole %.1f other %.1f" % [name, what,
		seen["own_worst"], seen["own_over"], seen["own_over8"], seen["save_frames"],
		seen["whole_worst"], seen["other_worst"]])
	# savecopy2: the copies' one piece in one go, their catch-up walk; their
	# slices are 4 ms (FramePace.light). None before savecopy2.
	var caught: Variant = _store.get("caught_up_ms")
	if caught != null:
		print("    the copies' longest catch-up so far %.1f ms" % float(caught))
	_check("%s, %s: the autosave written once the edit settles" % [name, what], calm)
	_check("%s, %s: no frame of the autosave's own over %.0f ms (the worst %.1f)"
		% [name, what, BAR_MS, seen["own_worst"]], int(seen["own_over"]) == 0)
	await _frames(30)


func _finish() -> void:
	_phase = ""
	print("")
	print("autosave frames probe: %s" % ("%d FAILED" % _failures if _failures > 0
		else "no frame of the autosave's own over %.0f ms" % BAR_MS))
	quit(1 if _failures > 0 else 0)


