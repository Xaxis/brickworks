## savereview7's repros for savecopy (an independent review of the paced
## autosave): what it writes when the model changes at each frame of its
## making, and how old the autosave gets while a person keeps building.
##
##   godot --headless --path . --script src/dev/savereview7_probe.gd -- \
##     --sr7-sets=10194-1,orthanc --sr7-fps=60,15 --sr7-every=3,4.5,7 --sr7-for=40
##
## Run the same on a checkout before savecopy to compare. For each set,
## opened from its file (Orthanc with its top 40 parts broken out, as
## autosave_bytes_probe does, so its copy home is made):
##
## sweep: a part painted, and k frames into the making of its autosave
##   another part painted (or the paint undone), for k from the first frame of
##   the making to past its end, the frames held to 60 a second. Checked: the
##   autosave once the model settles is, byte for byte, the model written in
##   one go then; no other file was written to it after the second act (one
##   would be the model from before that act, written after it).
##
## age: frames held to each --sr7-fps (Engine.max_fps), how many frames and
##   ms one autosave takes to make; then a part painted every T seconds
##   (--sr7-every) for D seconds (--sr7-for), as a person who keeps building:
##   how many autosaves were written, the longest stretch with none, and how
##   many paints the autosave was behind at the end (each one lost if the tab
##   closes or the app is killed then). Said, not judged: compare the runs.
##   Said too (savecopy2): how old the oldest paint not in the autosave got
##   at its worst. With --sr7-judge each autosave written where nothing was
##   done the frame before is checked against the model written in one go
##   then, byte for byte.
extends SceneTree

const SETS := {
	"10176-1": "res://vendor/omr/files/10176-1.mpd",
	"10194-1": "res://vendor/omr/files/10194-1.mpd",
	"orthanc": "res://models/orthanc.ldr",
}

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _frame: int = 0
## The autosave's md5 as last seen, and each write seen: [frame, ms, md5].
var _seen: String = ""
var _writes: Array = []
var _standing: Array = []
var _paints: int = 0
var _modes: PackedStringArray = PackedStringArray(["sweep", "age"])
var _fps: Array = [60, 15]
var _every: Array = [3.0, 4.5, 7.0]
var _for_s: float = 40.0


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
		_writes.append([_frame, Time.get_ticks_msec(), now])
		# savecopy2: each autosave written is the model as it is when written,
		# byte for byte what Save's own write without steps makes then. Judged
		# where nothing was done to the model since the frame before.
		if _judging and _acted_at < _frame - 1:
			_judged += 1
			if now != _one_go():
				_not_model += 1


## savecopy2's judging of each write ([method _watch]), asked with
## --sr7-judge (each judged write makes the model's text in one go, on
## Orthanc a frame of over a second, so the ages of a judged run are not the
## person's): on, how many judged, how many were not the model then, and the
## frame of the last act.
var _judge: bool = false
var _judging: bool = false
var _judged: int = 0
var _not_model: int = 0
var _acted_at: int = -10


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
		_watch()


func _run() -> void:
	await process_frame
	var names: Array = ["10194-1", "orthanc"]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sr7-sets="):
			names = Array(arg.trim_prefix("--sr7-sets=").split(",", false))
		elif arg.begins_with("--sr7-mode="):
			_modes = arg.trim_prefix("--sr7-mode=").split(",", false)
		elif arg.begins_with("--sr7-fps="):
			_fps = Array(arg.trim_prefix("--sr7-fps=").split(",", false)).map(
				func(word: String) -> int: return int(word))
		elif arg.begins_with("--sr7-every="):
			_every = Array(arg.trim_prefix("--sr7-every=").split(",", false)).map(
				func(word: String) -> float: return float(word))
		elif arg.begins_with("--sr7-for="):
			_for_s = float(arg.trim_prefix("--sr7-for="))
		elif arg == "--sr7-judge":
			_judge = true
	_main =load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = true
	print("savecopy in this tree: %s" % str(_store.has_method("_paced_moment")))  # callcheck: dynamic, which tree it runs on
	for name: String in names:
		if not SETS.has(name):
			_check("%s is a set this probe knows" % name, false)
			continue
		await _one_set(name, SETS[name])
	print("")
	print("savereview7 probe: %s" % ("%d FAILED" % _failures if _failures > 0 else "0 FAIL"))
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


## Frames until the autosave is being made; how many, or -1.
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


func _one_set(name: String, path: String) -> void:
	print("")
	print("%s:" % name)
	var placed: int = int(_main.call("_open", ProjectSettings.globalize_path(path)))
	_check("%s opens (%d parts)" % [name, placed], placed > 0)
	if placed <= 0:
		return
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_check("%s: opened and written" % name, await _settled())
	_standing = _world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(brick.id))
	_standing.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool: return a.id < b.id)
	var prefix: String = ""
	if name == "orthanc":
		var tops: Array = _standing.duplicate()
		tops.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool:
			return a.transform.origin.y > b.transform.origin.y \
				or a.transform.origin.y == b.transform.origin.y and a.id < b.id)
		var ids := PackedInt64Array()
		for brick: BrickWorld.Brick in tops.slice(0, 40):
			ids.append(brick.id)
		var sections: Sections = (_main.get("_shell") as Node).get("sections").get("sections")
		var said: Dictionary = sections.break_out_parts(ids)
		_main.call("_on_model_edited")
		print("    broken out: %s" % str(said.get("words", "")))
		_check("%s: a section broken out" % name, not _world.broken_out.is_empty())
		_check("%s: written with it out" % name, await _settled())
		prefix = "out, "
	if _modes.has("paths"):
		await _paths(name, prefix)
	if _modes.has("lambdas"):
		await _lambdas(name)
	if _modes.has("sweep"):
		await _sweep(name, prefix)
	if _modes.has("age"):
		await _age(name, prefix)
	Engine.max_fps = 0


## How often the paths' count (BrickWorld.paths_written, by which every
## Assemblies index, its paths and the builder's copies are kept) moves while
## one autosave is made: each frame it moves, all of those are out of date and
## walked again when next asked (BrickWorld._same_paths is how a copy keeps
## it still).
func _paths(name: String, prefix: String) -> void:
	Engine.max_fps = 60
	await _settled()
	var last: int = BrickWorld.paths_written
	_paint(_part(0.77))
	var frames: int = 0
	var moved: int = 0
	var total: int = 0
	var began: bool = false
	var guard: int = 0
	while guard < 100000:
		guard += 1
		await process_frame
		_watch()
		var making: bool = bool(_store.get("_autosaving"))
		if making:
			began = true
		if BrickWorld.paths_written != last:
			if began:
				moved += 1
				total += BrickWorld.paths_written - last
			last = BrickWorld.paths_written
		if began:
			frames += 1
			if not making:
				break
	print("    %swhile one autosave was made (%d frames at 60 a second), %d frames moved the paths' count, by %d in all"
		% [prefix, frames, moved, total])
	await _settled()
	Engine.max_fps = 0


## Copies home let go of on workers (WorkerTasks.let_go) for 20 s, while this
## thread makes and frees copies' heads of the same script: every head holds
## a lambda of brick_world.gd (BrickWorld._copy_head's held), so a copy let go
## of on a worker frees a lambda there while this thread makes others. A
## crash ends the run without its last line.
func _lambdas(name: String) -> void:
	var began: int = Time.get_ticks_msec()
	var copies: int = 0
	var heads: int = 0
	while Time.get_ticks_msec() - began < 20000:
		var copy: BrickWorld = _world.copy_at_home()
		WorkerTasks.let_go([copy])
		copies += 1
		for _n: int in 40:
			var head: BrickWorld = _world.call("_copy_head")
			head.held_parts()
			head.free()
			heads += 1
		if copies % 4 == 0:
			await process_frame
			_watch()
	await _frames(30)
	print("    %d copies home let go of on workers while %d heads were made and freed here" % [copies, heads])
	_check("%s: still running after %d copies let go of on workers" % [name, copies], copies > 0)


## A part by its share of the parts, never the section broken out's.
func _part(share: float) -> BrickWorld.Brick:
	var n: int = int(_standing.size() * fposmod(share, 1.0))
	for step: int in _standing.size():
		var brick: BrickWorld.Brick = _standing[(n + step) % _standing.size()]
		if not _world.broken_out.has(brick.id) and _world.get_brick(brick.id) == brick:
			return brick
	return _standing[n]


func _paint(brick: BrickWorld.Brick) -> void:
	_paints += 1
	_acted_at = _frame
	_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
	_main.call("_on_model_edited")


func _undo() -> void:
	_acted_at = _frame
	_builder.undo()
	_main.call("_on_model_edited")


## Frames and ms the autosave of one paint takes, from the frame it begins
## to the frame it is written: [frames, ms].
func _make_length(share: float) -> Array:
	await _settled()
	_paint(_part(share))
	if await _into_making() < 0:
		return [-1, -1]
	var began: int = Time.get_ticks_msec()
	var frames: int = 0
	while bool(_store.get("_autosaving")) and frames < 100000:
		await process_frame
		_watch()
		frames += 1
	var ms: int = Time.get_ticks_msec() - began
	await _settled()
	return [frames, ms]


## What is written in one go now: Save's own write without its steps, as the
## autosave writes it (autosave_bytes_probe._one_go).
func _one_go() -> String:
	var text: String = _store.call("_with_bom", _store.call("_saving", _store.title, false, ""))
	# Its journal line first, where the build writes one (docbind).
	if _store.has_method("journal_line"):
		text = str(_store.call("journal_line", _store.title)) + text
	return _md5_of(text)


func _md5_of(text: String) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_MD5)
	hashing.update(text.to_utf8_buffer())
	return hashing.finish().hex_encode()


func _sweep(name: String, prefix: String) -> void:
	Engine.max_fps = 60
	var length: Array = await _make_length(0.13)
	var n: int = int(length[0])
	print("    %smaking one autosave at 60 a second: %d frames, %d ms" % [prefix, n, int(length[1])])
	_check("%s, %sits autosave was made" % [name, prefix], n > 0)
	if n <= 0:
		return
	var ks: Dictionary = {}
	for k: int in [0, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233]:
		if k < n:
			ks[k] = true
	for k: int in range(maxi(n - 4, 0), n + 3):
		ks[k] = true
	var keys: Array = ks.keys()
	keys.sort()
	var share: float = 0.2
	for k: int in keys:
		share += 0.037
		await _scene_at(name, prefix, k, "paint", share)
		if k == 0 or k == n / 2 or k >= n - 2 and k <= n:
			share += 0.037
			await _scene_at(name, prefix, k, "undo", share)
		if k == 1 or k == n / 2 or k == n - 1:
			share += 0.037
			await _scene_at(name, prefix, k, "save as", share)


func _scene_at(name: String, prefix: String, k: int, act: String, share: float) -> void:
	await _settled()
	_paint(_part(share))
	var into: int = await _into_making()
	if into < 0:
		_check("%s, %spaint then %s %d frames in: the autosave began" % [name, prefix, act, k], false)
		return
	await _frames(k)
	var making: bool = bool(_store.get("_autosaving"))
	var act_frame: int = _frame
	var autosaves: int = int(_store.get("_autosaves"))
	if act == "undo":
		_undo()
	elif act == "save as":
		# Saved under a new name while the autosave is made (Save As): the
		# autosave follows the name (ModelStore._autosave_follows).
		var named: String = "sr7 %s %d" % [name, k]
		_check("%s, %ssave as %d frames in: saved" % [name, prefix, k], _store.save_as(named, true))
	else:
		_paint(_part(share + 0.5))
	var calm: bool = await _settled()
	var final: String = FileAccess.get_md5(ModelStore.autosave())
	var model: String = _one_go()
	var after: Array = []
	for write: Array in _writes:
		if int(write[0]) > act_frame and str(write[2]) != final:
			after.append(str(write[2]).left(8))
	var what: String = "%s, %spaint, then %s %d frames into its making (%s)" % [name, prefix, act, k,
		"still making" if making else "made"]
	_check("%s: settles" % what, calm)
	_check("%s: the autosave is the model as it is (%s)" % [what, final.left(8)], final == model)
	_check("%s: no other file written after the %s %s" % [what, act, str(after)], after.is_empty())
	print("    %s: %d writes after it, %d autosaves begun after it" % [what,
		_writes.filter(func(write: Array) -> bool: return int(write[0]) > act_frame).size(),
		int(_store.get("_autosaves")) - autosaves])


func _age(name: String, prefix: String) -> void:
	for fps: int in _fps:
		Engine.max_fps = fps
		var one: Array = await _make_length(0.41)
		var two: Array = await _make_length(0.59)
		print("    %sat %d a second: one autosave made in %d and %d frames, %d and %d ms (after 2.5 s calm)"
			% [prefix, fps, int(one[0]), int(two[0]), int(one[1]), int(two[1])])
		for every: float in _every:
			await _settled()
			_writes.clear()
			var began: int = Time.get_ticks_msec()
			var edits: Array = []
			var next_at: int = began
			var share: float = 0.07
			# savecopy2: how old the oldest paint not in the autosave got, at
			# its worst (what a tab closed then would lose), and each write
			# judged as the model then.
			var seen_writes: int = 0
			var unsaved_from: int = 0
			var worst_age: int = 0
			_judging = _judge
			_judged = 0
			_not_model = 0
			while Time.get_ticks_msec() - began < int(_for_s * 1000.0):
				if Time.get_ticks_msec() >= next_at:
					share += 0.0137
					_paint(_part(share))
					edits.append(Time.get_ticks_msec())
					if unsaved_from == 0:
						unsaved_from = Time.get_ticks_msec()
					next_at += int(every * 1000.0)
				await process_frame
				_watch()
				# A write holds every paint before the frame it was seen after;
				# one painted in that frame it may not hold.
				if _writes.size() > seen_writes:
					seen_writes = _writes.size()
					unsaved_from = 0 if _acted_at < _frame - 1 else int(edits.back())
				if unsaved_from > 0:
					worst_age = maxi(worst_age, Time.get_ticks_msec() - unsaved_from)
			_judging = false
			_judged_all += _judged
			_not_model_all += _not_model
			var ended: int = Time.get_ticks_msec()
			var times: Array = [began]
			for write: Array in _writes:
				times.append(int(write[1]))
			times.append(ended)
			var longest: int = 0
			for n: int in times.size() - 1:
				longest = maxi(longest, int(times[n + 1]) - int(times[n]))
			var last: int = int(times[times.size() - 2])
			var behind: int = 0
			var oldest: int = 0
			for at: int in edits:
				if at > last - 1:
					behind += 1
					if oldest == 0:
						oldest = ended - at
			print("    %sat %d a second, a paint every %.1f s for %.0f s: %d paints, %d autosaves written, longest with none %.1f s, %d paints not in it at the end (the oldest %.1f s old)"
				% [prefix, fps, every, _for_s, edits.size(), _writes.size(), longest / 1000.0, behind,
					oldest / 1000.0])
			print("      the oldest paint not in the autosave at its oldest %.1f s; %d writes judged, %d not the model as it was then"
				% [worst_age / 1000.0, _judged, _not_model])
		Engine.max_fps = 0
	await _settled()
	_check("%s, %sthe autosave is the model once it settles" % [name, prefix],
		FileAccess.get_md5(ModelStore.autosave()) == _one_go())
	_check("%s, %severy autosave judged (%d) was the model as it was when written" % [name, prefix,
		_judged_all], _not_model_all == 0)


var _judged_all: int = 0
var _not_model_all: int = 0
