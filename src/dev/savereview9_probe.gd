## savereview9's repros for savecopy3 (the autosave's text made on a worker
## from a snapshot), run on savecopy3 and on pre261 at the same moment.
##
##   godot --headless --path . --script src/dev/savereview9_probe.gd -- \
##     --sr9-sets=orthanc,10194-1 --sr9-mode=made,switch
##
## made: a part painted, and k frames into its autosave's making a made part
##   is added to the library (CustomParts.add, the door a print, a sticker, a
##   band's piece, a mould, a kept sub-assembly's made part and a paste of one
##   all go through). Timed on the main thread: the frame it is added in is
##   held for as long as the call takes. Said with whether a worker was
##   reading the library then (PartLibrary.being_read) and whether the
##   autosave was being made. Then the same act with no autosave under way.
## switch: a part painted; while its autosave is made, another painted, so
##   savecopy3 holds the file it makes (ModelStore._held); then, with no edit
##   for 0.7 s, another model opened (--sr9-to=). Every write of the autosave
##   after the open is read: its model's title, and the title the tab's
##   autosave_file.json names with it (what a restore binds the model by).
## kill (savecopy3 only): for each stage, a child of this probe on the same
##   data folder opens the set, lets its autosave land (the last good one),
##   paints a part and kills itself (SIGKILL) at the stage: "worker" once its
##   snapshot is whole and the text is made on the worker, "part" as soon as
##   the worker's autosave.ldr.<usec>.part is on disk, "held" once the file
##   it made is held (a second paint while it was made). Then: the autosave
##   left must be the last good one, byte for byte; what else is left beside
##   it is said, and said again once this probe's own app has started on
##   that folder and run 6 s.
## Sets: a file each, or "gridN", N 3001s a side laid by the probe ("grid":
## --sr9-grid=, 90): a model of the app's own, which pre261 made no text of on
## a worker.
extends SceneTree

const SETS := {
	"10176-1": "res://vendor/omr/files/10176-1.mpd",
	"10194-1": "res://vendor/omr/files/10194-1.mpd",
	"orthanc": "res://models/orthanc.ldr",
}
const MADE_PART := """0 Zzsr9 Probe Plate 1 x 1 %d
0 Name: %s.dat
0 !LDRAW_ORG Unofficial_Part
0 !CATEGORY Plate
4 16 10 0 10 -10 0 10 -10 0 -10 10 0 -10
4 16 10 8 10 10 8 -10 -10 8 -10 -10 8 10
"""

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _library: PartLibrary
var _standing: Array = []
var _modes: PackedStringArray = PackedStringArray(["made", "switch"])
var _sets: Array = ["orthanc"]
var _to: String = "10194-1"
var _ks: Array = [1, 4, 8, 16, 24, 32, 48, 64, 96]
var _made_n: int = 0
var _grid_side: int = 90
var _stage: String = "part"
var _stages: Array = ["worker", "part", "held", "switched"]
var _killed_last: String = ""
var _new: bool = false
var _frame: int = 0
var _seen: String = ""
## Each write of the autosave seen: [frame, ms, md5, title, own file's title].
var _writes: Array = []


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _watch() -> void:
	_frame += 1
	if not FileAccess.file_exists(ModelStore.autosave()):
		return
	var now: String = FileAccess.get_md5(ModelStore.autosave())
	if now != _seen:
		_seen = now
		_writes.append([_frame, Time.get_ticks_msec(), now, _title_in(ModelStore.autosave()),
			_own_file_title()])


static func _title_in(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var first: String = file.get_line().strip_edges().trim_prefix("﻿")
	file.close()
	return first.trim_prefix("0 FILE ").trim_prefix("0 ").strip_edges()


static func _own_file_title() -> String:
	var path: String = TabSession.path("autosave_file.json")
	if not FileAccess.file_exists(path):
		return "(none)"
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return str((data as Dictionary).get("title", "?")) + " / " + str((data as Dictionary).get("file", "?")) \
		if data is Dictionary else "?"


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
		_watch()


func _run() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sr9-sets="):
			_sets = Array(arg.trim_prefix("--sr9-sets=").split(",", false))
		elif arg.begins_with("--sr9-mode="):
			_modes = arg.trim_prefix("--sr9-mode=").split(",", false)
		elif arg.begins_with("--sr9-to="):
			_to = arg.trim_prefix("--sr9-to=")
		elif arg.begins_with("--sr9-grid="):
			_grid_side = int(arg.trim_prefix("--sr9-grid="))
		elif arg.begins_with("--sr9-k="):
			_ks = Array(arg.trim_prefix("--sr9-k=").split(",", false)).map(
				func(word: String) -> int: return int(word))
		elif arg.begins_with("--sr9-stage="):
			_stage = arg.trim_prefix("--sr9-stage=")
		elif arg.begins_with("--sr9-stages="):
			_stages = Array(arg.trim_prefix("--sr9-stages=").split(",", false))
	if _modes.has("kill"):
		_kill_runs()
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_library = _world.library
	_store.keeps = true
	# Which tree it runs on: savecopy3's has the snapshot's text.
	_new = _store.has_method("_snapshot_text")
	print("savecopy3 in this tree: %s" % str(_new))
	if _modes.has("kill"):
		await _after_kills()
	for name: String in _sets:
		if not SETS.has(name) and not name.begins_with("grid"):
			_check("%s is a set this probe knows" % name, false)
			continue
		if _modes.has("killchild"):
			await _kill_child(name)
			return
		print("")
		print("%s:" % name)
		if _modes.has("made"):
			_check("%s opens and is written" % name, await _open(name))
			await _made(name)
		if _modes.has("switch"):
			_check("%s opens and is written" % name, await _open(name))
			await _switch(name)
	print("")
	print("savereview9 probe: %s" % ("%d FAILED" % _failures if _failures > 0 else "0 FAIL"))
	quit(1 if _failures > 0 else 0)


func _settled(within_ms: int = 300000) -> bool:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		_watch()
		if not _world.is_being_laid() and _store.awaited.is_empty() and _store.written():
			await _frames(10)
			return true
	return false


func _into_making(within_ms: int = 60000) -> int:
	var began: int = Time.get_ticks_msec()
	var frames: int = 0
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		_watch()
		frames += 1
		if bool(_store.get("_autosaving")):
			return frames
	return -1


func _open(name: String) -> bool:
	if name.begins_with("grid"):
		# A model of the app's own, of no file: "gridN" N bricks a side, "grid"
		# --sr9-grid=.
		var side: int = int(name.trim_prefix("grid")) if name.length() > 4 else _grid_side
		_main.call("clear_model")
		await _frames(4)
		var laid: int = 0
		for x: int in side:
			for z: int in side:
				var at := Transform3D(Basis.IDENTITY, Vector3(x * 80, 24, z * 80))
				var brick_id: int = _world.add_brick("3001", [4, 14, 1, 2][(x + z) % 4], at)
				if brick_id != 0:
					_builder.register(brick_id, "3001", at)
					laid += 1
		_main.call("_on_model_edited")
		if laid == 0:
			return false
	else:
		var placed: int = int(_main.call("_open", ProjectSettings.globalize_path(SETS[name])))
		var playback: BuildPlayback = _main.get("_playback")
		if playback != null:
			playback.stop()
		if placed <= 0:
			return false
	var settled: bool = await _settled()
	_standing = _world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(brick.id))
	_standing.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool: return a.id < b.id)
	print("    %s: %d parts, someone else's file: %s" % [name, _standing.size(),
		str(_store.call("_live_source") != null)])
	return settled


func _part(share: float) -> BrickWorld.Brick:
	var n: int = int(_standing.size() * fposmod(share, 1.0))
	for step: int in _standing.size():
		var brick: BrickWorld.Brick = _standing[(n + step) % _standing.size()]
		if _world.get_brick(brick.id) == brick and not _world.in_hand(brick.id):
			return brick
	return _standing[n]


func _paint(brick: BrickWorld.Brick) -> void:
	_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
	_main.call("_on_model_edited")


## One made part added now, timed: [ms on the clock, a worker reading the
## library then, the autosave being made then, its problem].
func _add_made() -> Array:
	_made_n += 1
	var id: String = "zzsr9made%d" % _made_n
	var reading: bool = _library.being_read()
	var making: bool = bool(_store.get("_autosaving"))
	var began: int = Time.get_ticks_usec()
	var added: Dictionary = CustomParts.add(_library, MADE_PART % [_made_n, id], id, false)
	var ms: float = (Time.get_ticks_usec() - began) / 1000.0
	return [ms, reading, making, str(added.get("problem", ""))]


# --- made ------------------------------------------------------------------

func _made(name: String) -> void:
	Engine.max_fps = 60
	var calm: Array = []
	for n: int in 3:
		await _settled()
		await _frames(30)
		calm.append(await _add_made())
	var calm_ms: Array = calm.map(func(row: Array) -> float: return snappedf(float(row[0]), 0.1))
	print("    %s: a made part added with no autosave under way: %s ms" % [name, str(calm_ms)])
	var worst: float = 0.0
	var worst_reading: float = 0.0
	for k: int in _ks:
		await _settled()
		_paint(_part(0.13 + 0.05 * k))
		var into: int = await _into_making()
		if into < 0:
			print("    k=%d: no autosave begun within 60 s" % k)
			continue
		await _frames(k)
		var row: Array = await _add_made()
		worst = maxf(worst, float(row[0]))
		if bool(row[1]):
			worst_reading = maxf(worst_reading, float(row[0]))
		var said: Dictionary = _store.get("last_snapshot") if _new else {}
		print("    k=%d frames into the making: added in %.1f ms, library read on a worker then: %s, making: %s%s"
			% [k, float(row[0]), str(row[1]), str(row[2]),
			"" if str(row[3]).is_empty() else ", problem: " + str(row[3])])
		if not said.is_empty():
			print("      (snapshot then: %s)" % str(said))
	var calm_most: float = 0.0
	for row: Array in calm:
		calm_most = maxf(calm_most, float(row[0]))
	print("    %s: longest add during a making %.1f ms (while read on a worker %.1f ms), with none under way %.1f ms"
		% [name, worst, worst_reading, calm_most])
	_check("%s: a made part added while the autosave is made holds its frame no longer than 100 ms (%.1f)"
		% [name, worst], worst <= 100.0)
	Engine.max_fps = 0


# --- switch ----------------------------------------------------------------

## Frames until the making's snapshot is whole and its text is made on the
## worker (BrickWorld.snapshot_said is a new one at the last slice), -1 when
## the making ended first. pre261 has no snapshot: 20 frames into its making.
func _into_worker(before: Variant, within_ms: int = 60000) -> int:
	if not _new:
		await _frames(20)
		return 20
	var began: int = Time.get_ticks_msec()
	var frames: int = 0
	while Time.get_ticks_msec() - began < within_ms:
		if not bool(_store.get("_autosaving")):
			return -1
		if not is_same(_world.get("snapshot_said"), before):
			return frames
		await _frames(1)
		frames += 1
	return -1


func _switch(name: String) -> void:
	Engine.max_fps = 60
	var held: Dictionary = {}
	var waited: int = -1
	# A second paint while the text is made on the worker, so savecopy3 holds
	# the file it makes; again if it landed first.
	for attempt: int in 4:
		await _settled()
		_writes.clear()
		_paint(_part(0.31 + 0.1 * attempt))
		var into: int = await _into_making()
		if into < 0:
			_check("%s: an autosave is begun after a paint" % name, false)
			return
		waited = await _into_worker(_world.get("snapshot_said"))
		if waited < 0:
			continue
		_paint(_part(0.57 + 0.1 * attempt))
		var began: int = Time.get_ticks_msec()
		while bool(_store.get("_autosaving")) and Time.get_ticks_msec() - began < 60000:
			await _frames(1)
		held = _store.get("_held") if _new else {}
		if not _new or not held.is_empty():
			break
	print("    %s: second paint %d frames into the worker's making; held after it: %s" % [name,
		waited, str(not held.is_empty())])
	var a_title: String = _store.title
	await _frames(45)
	# The model's name as its autosave's first line has it.
	var a_file: String = _title_in(ModelStore.autosave())
	print("    %s's autosave says \"%s\" (held: %s)" % [a_title, a_file, str(_store.get("_held") if _new else {})])
	var before_open: int = _writes.size()
	var opened_at: int = _frame
	var placed: int = int(_main.call("_open", ProjectSettings.globalize_path(SETS[_to])))
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	print("    %s opened over %s (%d parts placed at frame %d)" % [_to, name, placed, opened_at])
	var b_title: String = _store.title
	var a_after: Array = []
	var settled: bool = await _settled()
	for n: int in range(before_open, _writes.size()):
		var entry: Array = _writes[n]
		print("      write at frame %d: model \"%s\", autosave_file.json says %s" % [int(entry[0]),
			str(entry[3]), str(entry[4])])
		if str(entry[3]) == a_file and int(entry[0]) >= opened_at:
			a_after.append(entry)
	_check("%s settles after %s is opened" % [_to, name], settled)
	_check("%s: \"%s\" is the name its autosave was written with" % [name, a_file], not a_file.is_empty())
	_check("%s: no file of %s written after %s was opened (%d)" % [name, a_file, b_title, a_after.size()],
		a_after.is_empty())
	var last: Array = _writes.back() if not _writes.is_empty() else []
	_check("%s: the autosave once settled is %s's, not %s's (\"%s\")" % [name, b_title, a_title,
		str(last[3]) if not last.is_empty() else ""],
		not last.is_empty() and int(last[0]) >= opened_at and str(last[3]) != a_file)
	_check("%s: autosave_file.json once settled names %s (%s)" % [name, b_title,
		_own_file_title()], _own_file_title().begins_with(b_title + " /"))
	Engine.max_fps = 0


# --- kill ------------------------------------------------------------------

const GOOD := "user://sr9_good.ldr"
const STAGE := "user://sr9_stage.txt"


## What a write leaves beside the autosave: its .part and .held files.
static func _leftovers() -> PackedStringArray:
	var dir: String = ModelStore.autosave().get_base_dir()
	var stem: String = ModelStore.autosave().get_file()
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.begins_with(stem + ".") and (file_name.ends_with(".part") or file_name.ends_with(".held")):
			out.append(file_name)
	return out


static func _sizes(names: PackedStringArray) -> String:
	var dir: String = ModelStore.autosave().get_base_dir()
	var said := PackedStringArray()
	for file_name: String in names:
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(dir.path_join(file_name))
		said.append("%s (%d bytes, %s)" % [file_name, bytes.size(),
			FileAccess.get_md5(dir.path_join(file_name)).left(8)])
	return "none" if said.is_empty() else ", ".join(said)


func _kill_runs() -> void:
	var store_script: Script = load("res://src/parts/model_store.gd")
	var new_tree: bool = store_script.get_script_method_list().any(
		func(method: Dictionary) -> bool: return str(method["name"]) == "_snapshot_text")
	var stages: Array = _stages if new_tree else _stages.filter(
		func(stage: String) -> bool: return stage == "switched")
	if not new_tree:
		print("kill: pre261 writes its autosave in one go on the main thread: only \"switched\" applies")
	for name: String in _sets:
		for stage: String in stages:
			print("")
			print("kill %s at %s:" % [name, stage])
			DirAccess.remove_absolute(ProjectSettings.globalize_path(STAGE))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(GOOD))
			var out: Array = []
			var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path",
				ProjectSettings.globalize_path("res://"), "--script", "res://src/dev/savereview9_probe.gd",
				"--", "--sr9-mode=killchild", "--sr9-stage=" + stage, "--sr9-sets=" + name], out, true)
			for line: String in (str(out[0]) if not out.is_empty() else "").split("\n"):
				if line.contains("sr9 child"):
					print("    " + line.strip_edges())
			var stage_said: String = FileAccess.get_file_as_string(STAGE).strip_edges() \
				if FileAccess.file_exists(STAGE) else ""
			print("    child exit %d; stopped at: %s" % [code, stage_said if not stage_said.is_empty() else "(nothing)"])
			_check("kill %s at %s: the child was killed at the stage" % [name, stage],
				stage_said.begins_with(stage))
			_killed_last = stage
			if stage == "switched":
				print("    beside it: %s" % _sizes(_leftovers()))
				continue
			var good: String = FileAccess.get_md5(GOOD) if FileAccess.file_exists(GOOD) else ""
			var left: String = FileAccess.get_md5(ModelStore.autosave()) \
				if FileAccess.file_exists(ModelStore.autosave()) else ""
			print("    the last good autosave %s, the autosave left %s (%d bytes, \"%s\")" % [good.left(8),
				left.left(8), FileAccess.get_file_as_bytes(ModelStore.autosave()).size(),
				_title_in(ModelStore.autosave())])
			_check("kill %s at %s: the autosave left is the last good one, whole" % [name, stage],
				not good.is_empty() and left == good)
			print("    beside it: %s" % _sizes(_leftovers()))


func _after_kills() -> void:
	print("")
	print("kill: this probe's own app started on the same folder:")
	print("    beside the autosave at its start: %s" % _sizes(_leftovers()))
	await _frames(360)
	print("    and 6 s later: %s" % _sizes(_leftovers()))
	print("    the model it has: \"%s\", %d parts" % [_store.title, _world.brick_count() - _store.scenery.size()])
	if _killed_last != "switched":
		return
	# The model the autosave brings back after a kill just after another was
	# opened over a saved one (ModelStore.restore, as the crash dialog does).
	var said: String = _own_file_title()
	var placed: int = _store.restore()
	await _frames(30)
	var known: String = str(_store.get("_known_path"))
	print("    restored from the autosave (autosave_file.json said %s): \"%s\", %d placed, its file %s"
		% [said, _store.title, placed, known if not known.is_empty() else "(none)"])
	if _store.title == "sr9a":
		_check("switched: sr9a brought back knows its own file (%s)" % known, known.get_file() == "sr9a.ldr")
	else:
		print("    (the model brought back is not the one saved as sr9a)")


func _kill_child(name: String) -> void:
	Engine.max_fps = 60
	if not await _open(name):
		print("sr9 child: %s did not open and settle" % name)
		quit(3)
		return
	var seen: String = ""
	if _stage == "switched":
		seen = await _kill_switched()
	# Tried again while the stage was missed (the worker's file is on disk
	# for a frame or so), each time from the autosave that landed last.
	for attempt: int in (0 if _stage == "switched" else 8):
		# An edit of its own landed first, so the last good autosave is this model's.
		_paint(_part(0.11 + 0.07 * attempt))
		await _frames(2)
		await _settled()
		var good: PackedByteArray = FileAccess.get_file_as_bytes(ModelStore.autosave())
		var file := FileAccess.open(GOOD, FileAccess.WRITE)
		file.store_buffer(good)
		file.close()
		print("sr9 child: try %d, the last good autosave %d bytes, \"%s\", %s" % [attempt, good.size(),
			_title_in(ModelStore.autosave()), FileAccess.get_md5(GOOD).left(8)])
		_paint(_part(0.31 + 0.07 * attempt))
		if await _into_making() < 0:
			continue
		var before: Variant = _world.get("snapshot_said")
		var painted_again: bool = false
		var began: int = Time.get_ticks_msec()
		while seen.is_empty() and Time.get_ticks_msec() - began < 60000:
			var sliced: bool = not is_same(_world.get("snapshot_said"), before)
			var parts := PackedStringArray()
			for file_name: String in _leftovers():
				if file_name.ends_with(".part"):
					parts.append(file_name)
			var making: bool = bool(_store.get("_autosaving"))
			if _stage == "worker" and sliced and making:
				seen = "worker: its text being made, beside the autosave: " + _sizes(_leftovers())
			elif _stage == "part" and not parts.is_empty():
				seen = "part: " + _sizes(parts)
			elif _stage == "held" and not (_store.get("_held") as Dictionary).is_empty():
				seen = "held: " + _sizes(_leftovers())
			elif _stage == "held" and sliced and making and not painted_again:
				_paint(_part(0.57 + 0.07 * attempt))
				painted_again = true
			elif not making:
				break
			if seen.is_empty():
				await process_frame
		if not seen.is_empty():
			break
	var said := FileAccess.open(STAGE, FileAccess.WRITE)
	said.store_string(seen if not seen.is_empty() else "never")
	said.close()
	print("sr9 child: killed at %s" % (seen if not seen.is_empty() else "nothing within 120 s"))
	OS.kill(OS.get_process_id())


## The model saved as "sr9a", painted, painted again while its text is made
## on the worker (savecopy3 holds that file), and --sr9-to= opened over it 45
## frames later; killed at the first write of the autosave after the open,
## or on a tree that holds none 30 frames after it (its autosave as it was).
func _kill_switched() -> String:
	_store.save_as("sr9a")
	await _frames(2)
	await _settled()
	var held: bool = false
	for attempt: int in 4:
		_paint(_part(0.31 + 0.1 * attempt))
		if await _into_making() < 0:
			continue
		if await _into_worker(_world.get("snapshot_said")) < 0:
			await _settled()
			continue
		_paint(_part(0.57 + 0.1 * attempt))
		var began: int = Time.get_ticks_msec()
		while bool(_store.get("_autosaving")) and Time.get_ticks_msec() - began < 60000:
			await process_frame
		held = _new and not (_store.get("_held") as Dictionary).is_empty()
		if not _new or held:
			break
		await _settled()
	await _frames(45)
	var before: String = FileAccess.get_md5(ModelStore.autosave())
	var a_said: String = "\"%s\" with %s" % [_title_in(ModelStore.autosave()), _own_file_title()]
	_main.call("_open", ProjectSettings.globalize_path(SETS[_to]))
	var frames: int = 0
	while frames < 600:
		await process_frame
		frames += 1
		if FileAccess.get_md5(ModelStore.autosave()) != before or (not _new and frames >= 30):
			break
	return "switched: held %s; before the open the autosave was %s; %d frames after it, %s with %s" % [
		str(held), a_said, frames, "\"%s\"" % _title_in(ModelStore.autosave()), _own_file_title()]
