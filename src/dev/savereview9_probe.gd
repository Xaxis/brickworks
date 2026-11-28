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
		elif arg.begins_with("--sr9-k="):
			_ks = Array(arg.trim_prefix("--sr9-k=").split(",", false)).map(
				func(word: String) -> int: return int(word))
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
	_new = _store.has_method("_snapshot_text")  # callcheck: dynamic, which tree it runs on
	print("savecopy3 in this tree: %s" % str(_new))
	for name: String in _sets:
		if not SETS.has(name):
			_check("%s is a set this probe knows" % name, false)
			continue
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

func _switch(name: String) -> void:
	Engine.max_fps = 60
	await _settled()
	_writes.clear()
	_paint(_part(0.31))
	var into: int = await _into_making()
	if into < 0:
		_check("%s: an autosave is begun after a paint" % name, false)
		return
	# Into the worker's part on savecopy3 (the library read there); on pre261
	# the same number of frames into its paced making.
	var waited: int = 0
	while waited < 600 and not _library.being_read() and bool(_store.get("_autosaving")):
		await _frames(1)
		waited += 1
	if not _new:
		await _frames(20)
	_paint(_part(0.57))
	var began: int = Time.get_ticks_msec()
	while bool(_store.get("_autosaving")) and Time.get_ticks_msec() - began < 60000:
		await _frames(1)
	var held: Dictionary = _store.get("_held") if _new else {}
	print("    %s: second paint %d frames into the making; held after it: %s" % [name, waited,
		str(not held.is_empty())])
	var a_title: String = _store.title
	await _frames(45)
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
		if str(entry[3]) == a_title and int(entry[0]) >= opened_at:
			a_after.append(entry)
	_check("%s settles after %s is opened" % [_to, name], settled)
	_check("%s: no file of %s written after %s was opened (%d)" % [name, a_title, b_title, a_after.size()],
		a_after.is_empty())
	var last: Array = _writes.back() if not _writes.is_empty() else []
	_check("%s: the autosave once settled is %s" % [name, b_title],
		not last.is_empty() and str(last[3]) == b_title)
	Engine.max_fps = 0
