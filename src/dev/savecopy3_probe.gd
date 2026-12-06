## savecopy3: every way a big model is written, its bytes and its frames, the
## same on savecopy3 and on a checkout from before it (it names nothing only
## one of them has), to run at the same moment.
##
##   godot --headless --path . --script src/dev/savecopy3_probe.gd -- \
##     --sc3-keep=DIR [--sc3-sets=orthanc,10194-1,grid] [--sc3-judge]
##
## For each set, opened from a file on the computer ("grid": 2,025 bricks
## laid by the probe, no steps and no file, so a Save works its order out
## over frames) and a part moved, in turn, each metered frame by frame (the
## main thread's time on a CPU, /proc/self/schedstat, and the clock):
##   saveas   its first Save as onto its file (ModelBar.save_to_file), the
##            press siorev5 F5 timed at 1.5 s in one frame on Orthanc
##   save     a part painted, then Save (ModelBar._on_save)
##   export   a part painted, then File, Export (ModelStore.export_paced)
##   share    the text a share sends (ModelStore.text_for_file)
##   rules    the challenge's text (ModelStore.text_for_rules)
##   aside    the text an open over it keeps for Undo (ModelStore._model_text)
##   autosave a part painted and its autosave left to land
##   session  a session's save_model of it (Main.save_model)
##   recover  the model brought back from its autosave (ModelStore.restore),
##            then Save
## Every file kept in DIR (--sc3-keep=), named by set and path, to compare
## byte for byte with the same run on the other tree. Checked on either: each
## Save's file what Save writes then in one go (ModelStore.saved_text), the
## autosave the model as the autosave writes it in one go then, the rules'
## and set-aside texts theirs. Said on either, judged with --sc3-judge: no
## frame of a path over 50 ms of the main thread's CPU; of a set whose order
## a Save works out (the grid), only the paths that work none out.
extends SceneTree

const SETS := {
	"10176-1": "res://vendor/omr/files/10176-1.mpd",
	"10194-1": "res://vendor/omr/files/10194-1.mpd",
	"orthanc": "res://models/orthanc.ldr",
}
const FRAME_BAR_MS := 50.0

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _keep: String = ""
var _judge: bool = false
var _pieces: bool = false
## The set's order is worked out at each Save, Export and share
## (Instructions.plan_paced, pre261's own paced plan): no steps of its own
## and no file of someone else's to write back into.
var _planned: bool = false
var _sets: Array = ["orthanc", "10194-1", "grid"]
var _standing: Array = []
var _share: float = 0.0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sc3-keep="):
			_keep = arg.trim_prefix("--sc3-keep=")
		elif arg.begins_with("--sc3-sets="):
			_sets = Array(arg.trim_prefix("--sc3-sets=").split(",", false))
		elif arg == "--sc3-judge":
			_judge = true
		elif arg == "--sc3-pieces":
			_pieces = true
	if not _keep.is_empty():
		DirAccess.make_dir_recursive_absolute(_keep)
	print("tree: %s" % ("savecopy3's (a snapshot store)" if ModelStore.new().get("last_snapshot") != null
		else "one before savecopy3"))
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_bar = _main.get("_bar")
	_store.keeps = true
	_Meter.store = _store
	for name: String in _sets:
		await _one_set(name)
	print("\nsavecopy3 probe: %s" % ("0 FAIL" if _failures == 0 else "%d FAILED" % _failures))
	# A static holding the app's store outlives the tree: the engine's
	# shutdown dumped core after "0 FAIL" (pc3, exit 250).
	_Meter.store = null
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _one_set(name: String) -> void:
	print("\n== %s" % name)
	var dir: String = ProjectSettings.globalize_path("user://savecopy3_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	var title: String = "Sc3" + name.capitalize().replace(" ", "")
	var path: String = dir.path_join(title + ".ldr")
	if not await _open(name, path):
		_check("%s opened" % name, false)
		return
	_planned = not AuthorSteps.any(_world, _store.scenery) and _store.call("_live_source") == null
	print("  %d parts%s" % [_standing.size(), ", its order worked out at each Save (plan_paced): the frames of the paths with steps said, not judged" if _planned else ""])
	_nudge(0)
	await _frames(4)
	await _idle(name)
	if _pieces:
		await _time_pieces(name, path)
		return
	var model: int = _store.model_now()

	# saveas: its first Save as onto its file.
	var meter := _Meter.new()
	var done: Array = [false, false]
	var go: Callable = func() -> void:
		done[1] = await _bar.save_to_file(path, model)
		done[0] = true
	var began: int = Time.get_ticks_msec()
	go.call()
	meter.tick()
	while not bool(done[0]) and Time.get_ticks_msec() < began + 600000:
		_answer(name)
		await process_frame
		meter.tick()
	await _frames(2)
	_said(name, "saveas", "its first Save as onto its file (%s, %d ms on the clock)"
		% [done[1], Time.get_ticks_msec() - began], meter, bool(done[1]))
	var kept_path: String = ModelStore.saved_path(_store.title)
	_check("%s: Save as wrote what Save writes in one go now" % name,
		_bytes(kept_path) == _store.saved_text().to_utf8_buffer())
	_check("%s: the file it was saved onto written" % name, not _bytes(path).is_empty())
	_kept(name, "saveas", _bytes(kept_path))
	_kept(name, "saveas_disk", _bytes(path))

	# save: a part painted, then Save.
	_paint()
	await _frames(30)
	meter = _Meter.new()
	var saved: Array = [false, false]
	var save_it: Callable = func() -> void:
		saved[1] = await _bar._on_save()
		saved[0] = true
	began = Time.get_ticks_msec()
	save_it.call()
	meter.tick()
	while not bool(saved[0]) and Time.get_ticks_msec() < began + 600000:
		_answer(name)
		await process_frame
		meter.tick()
	await _frames(2)
	_said(name, "save", "a part painted, then Save (%s, %d ms on the clock)"
		% [saved[1], Time.get_ticks_msec() - began], meter, bool(saved[1]))
	kept_path = ModelStore.saved_path(_store.title)
	_check("%s: Save wrote what Save writes in one go now" % name,
		_bytes(kept_path) == _store.saved_text().to_utf8_buffer())
	_kept(name, "save", _bytes(kept_path))

	# export: a part painted, then File, Export.
	_paint()
	await _frames(30)
	var out_path: String = dir.path_join(title + "-export.ldr")
	meter = _Meter.new()
	var exported: Array = [false, false]
	var export_it: Callable = func() -> void:
		exported[1] = await _store.export_paced(out_path, _store.title, _store.model_now())
		exported[0] = true
	began = Time.get_ticks_msec()
	export_it.call()
	meter.tick()
	while not bool(exported[0]) and Time.get_ticks_msec() < began + 600000:
		await process_frame
		meter.tick()
	_said(name, "export", "a part painted, then Export (%s, %d ms on the clock)"
		% [exported[1], Time.get_ticks_msec() - began], meter, bool(exported[1]))
	_kept(name, "export", _bytes(out_path))

	# share: the text a share sends.
	var texts: Array = await _metered(name, "share", "the text a share sends",
		func() -> String: return await _store.text_for_file(_store.title, "Writing it for its link…",
			_store.model_now()))
	_kept(name, "share", (texts[0] as String).to_utf8_buffer())

	# rules: the challenge's text.
	texts = await _metered(name, "rules", "the challenge's text",
		func() -> String: return await _store.text_for_rules())
	_check("%s: the challenge's text is the model's, in one go now" % name,
		texts[0] == _store.to_text(_store.title))
	_kept(name, "rules", (texts[0] as String).to_utf8_buffer())

	# aside: the text an open over it keeps for Undo.
	texts = await _metered(name, "aside", "the text an open over it keeps",
		func() -> String: return await _store._model_text(true))
	_check("%s: the set-aside text is the model's, in one go now" % name,
		texts[0] == _store._with_identity(_store.to_text(_store.title)))
	_kept(name, "aside", (texts[0] as String).to_utf8_buffer())

	# autosave: a part painted and its autosave left to land.
	_paint()
	await _frames(30)
	meter = _Meter.new()
	began = Time.get_ticks_msec()
	while Time.get_ticks_msec() < began + 300000:
		await process_frame
		meter.tick()
		if not _world.is_being_laid() and _store.written():
			break
	await _frames(4)
	_said(name, "autosave", "a part painted, its autosave left to land (%d ms on the clock)"
		% (Time.get_ticks_msec() - began), meter, _store.written())
	_check("%s: the autosave is the model as the autosave writes it in one go now" % name,
		_bytes(ModelStore.autosave()) == (_store._with_bom(_store._saving(_store.title, false, "")) as String).to_utf8_buffer())
	_kept(name, "autosave", _bytes(ModelStore.autosave()))

	# session: a session's save_model.
	_paint()
	await _frames(30)
	meter = _Meter.new()
	var session: Array = [false, false]
	var session_it: Callable = func() -> void:
		session[1] = await _main.call("save_model", ModelStore.saved_path(_store.title))
		session[0] = true
	began = Time.get_ticks_msec()
	session_it.call()
	meter.tick()
	while not bool(session[0]) and Time.get_ticks_msec() < began + 600000:
		await process_frame
		meter.tick()
	_said(name, "session", "a part painted, then a session's save_model (%s, %d ms on the clock)"
		% [session[1], Time.get_ticks_msec() - began], meter, bool(session[1]), false)
	kept_path = ModelStore.saved_path(_store.title)
	_check("%s: a session's save is what Save writes in one go now" % name,
		_bytes(kept_path) == _store.saved_text().to_utf8_buffer())
	_kept(name, "session", _bytes(kept_path))

	# recover: brought back from its autosave, then Save.
	await _settled()
	var placed: int = _store.restore()
	await _settled()
	_standing = _world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(brick.id))
	_check("%s: brought back from its autosave (%d parts)" % [name, placed], placed > 0)
	_kept(name, "recovered", _store.saved_text().to_utf8_buffer())
	_paint()
	await _frames(30)
	meter = _Meter.new()
	# Cleared in place: save_it holds this array, and a new one put here
	# was never told the Save ended (recover waited out 600 s on both trees).
	saved[0] = false
	saved[1] = false
	# The frame its file was written in, to tell a long frame of the write
	# from one before or after it.
	var wrote_at: Array = []
	var on_kept: Callable = func(_path: String) -> void: wrote_at.append(meter.frames)
	_store.kept_save.connect(on_kept)
	began = Time.get_ticks_msec()
	save_it.call()
	meter.tick()
	while not bool(saved[0]) and Time.get_ticks_msec() < began + 600000:
		_answer(name)
		await process_frame
		meter.tick()
	_store.kept_save.disconnect(on_kept)
	await _frames(2)
	kept_path = ModelStore.saved_path(_store.title)
	_said(name, "recover", ("brought back, a part painted, then Save (%s, %d ms on the clock); "
		+ "written in frame %s, its count the worker's: %s, a BOM: %s")
		% [saved[1], Time.get_ticks_msec() - began, str(wrote_at),
			str((_store.get("_counted") as Dictionary).has(kept_path)), str(_store.get("_bom_opened"))],
		meter, bool(saved[1]))
	_check("%s: Save after the recovery wrote what Save writes in one go now" % name,
		_bytes(kept_path) == _store.saved_text().to_utf8_buffer())
	_kept(name, "recover", _bytes(kept_path))
	await _settled()


## --sc3-pieces: what a Save does on the main thread once its text is made,
## each piece timed by itself three times (the main thread's CPU ms), and
## the frames after a paint with nothing saved.
func _time_pieces(name: String, path: String) -> void:
	var text: String = _store.saved_text()
	var bytes: PackedByteArray = text.to_utf8_buffer()
	var pieces: Dictionary = {
		"to_utf8_buffer": func() -> void: text.to_utf8_buffer(),
		"_has_parts": func() -> void: _store.call("_has_parts", text),
		"count_in": func() -> void: ModelStore.count_in(text),
		"file write": func() -> void:
			var file: FileAccess = FileAccess.open(path + ".piece", FileAccess.WRITE)
			file.store_buffer(bytes)
			file.close(),
		"ModelVersions.keep": func() -> void:
			ModelVersions.keep("sc3piece", text + "0 %d\n" % Time.get_ticks_usec(), PackedByteArray()),
		"ModelVersions.keep same": func() -> void: ModelVersions.keep("sc3piece", text, bytes),
		"gzip": func() -> void: bytes.compress(FileAccess.COMPRESSION_GZIP),
		"_brick_lines": func() -> void: ModelStore._brick_lines(text),
		"know (its file read back)": func() -> void: _store.know(path),
		"_moment": func() -> void: _store.call("_moment"),
		"saved.emit": func() -> void: _store.saved.emit(_store.title),
		"kept_save.emit": func() -> void: _store.kept_save.emit(ModelStore.saved_path(_store.title)),
		"_keep_own_file": func() -> void: _store.call("_keep_own_file", _store.title, "", ""),
		"_model_now": func() -> void: _store.model_now(),
	}
	for piece: String in pieces:
		var each: Array = []
		for _n: int in 3:
			var before: Array = _Meter.now()
			(pieces[piece] as Callable).call()
			var after: Array = _Meter.now()
			each.append("%.1f/%.1f" % [after[1] - before[1], after[0] - before[0]])
			await _frames(2)
		print("  %s piece %s: %s (CPU/clock ms)" % [name, piece, ", ".join(each)])
	# A paint and the frames after it, nothing saved (keeps off).
	_store.keeps = false
	for n: int in 3:
		var meter := _Meter.new()
		_paint()
		for _f: int in 30:
			await process_frame
			meter.tick()
		print("  %s, a paint and 30 frames, no autosave: %s" % [name, meter.said()])
	_store.keeps = true
	# The order a Save of a model with no steps works out, by itself
	# (Instructions.plan_paced, as ModelStore._text_paced asks it).
	var plan_meter := _Meter.new()
	var planned: Array = [false, 0]
	var job: Working.Job = Working.begin("probe: the order", 0, true)
	var plan_it: Callable = func() -> void:
		var steps: Array = await Instructions.plan_paced(_world, _world.library, _store.scenery, {}, job)
		planned[1] = steps.size()
		planned[0] = true
	plan_it.call()
	plan_meter.tick()
	while not bool(planned[0]):
		await process_frame
		plan_meter.tick()
	job.end()
	print("  %s, Instructions.plan_paced by itself (%d steps): %s" % [name, int(planned[1]), plan_meter.said()])


## The name dialog answered as a person would: the model's file replaced
## where it asks, else the set's own name given, or a free one beside it
## where that is a saved model already (the dialog refuses a taken name and
## stays up: the recovery's Save, its model brought back with no name of
## its own, waited 600 s on both trees answered so).
func _answer(name: String) -> void:
	var asking: NameQuestion = _bar._ask_name
	if asking == null or asking.dialog == null:
		return
	var box: LineEdit = asking.field.text_box()
	if not asking.replace_words.is_empty():
		# The taken name's question: that model replaced, its name typed
		# back and Replace it (the danger answer) pressed.
		box.text = _store.taken
		box.text_changed.emit(box.text)
		asking.dialog.extra_button().pressed.emit()
	else:
		box.text = _store.unused_name("Sc3" + name.capitalize().replace(" ", ""))
		box.text_changed.emit(box.text)
		asking.dialog.primary_button().pressed.emit()


## The main thread with nothing asked of it, just before: what a frame holds
## at this load without any write.
func _idle(name: String) -> void:
	var idle := _Meter.new()
	for _n: int in 60:
		await process_frame
		idle.tick()
	print("  %s, nothing going: %s" % [name, idle.said()])


## [param make]'s text, metered frame by frame: [text].
func _metered(name: String, tag: String, what: String, make: Callable) -> Array:
	var meter := _Meter.new()
	var out: Array = [false, ""]
	var run_it: Callable = func() -> void:
		out[1] = await make.call()
		out[0] = true
	var began: int = Time.get_ticks_msec()
	run_it.call()
	meter.tick()
	while not bool(out[0]) and Time.get_ticks_msec() < began + 600000:
		await process_frame
		meter.tick()
	_said(name, tag, "%s (%d bytes, %d ms on the clock)" % [what, (out[1] as String).length(),
		Time.get_ticks_msec() - began], meter, not (out[1] as String).is_empty())
	return [out[1]]


## A path's frames said, and judged with --sc3-judge where [param judged].
func _said(name: String, tag: String, what: String, meter: _Meter, ok: bool, judged: bool = true) -> void:
	# Its order planned in pre261's paced plan, not this unit's snapshot: a
	# frame of 200 ms in its plan on both trees (savecopy3 FINDINGS).
	if _planned and tag in ["saveas", "save", "export", "share", "recover"]:
		judged = false
	var snap: Variant = _store.get("last_snapshot")
	print("  %s %s: %s; %s%s" % [name, tag, what, meter.said(),
		"; last snapshot %s" % str(snap) if snap != null and not (snap as Dictionary).is_empty() else ""])
	_check("%s %s: done" % [name, tag], ok)
	if _judge and judged:
		_check("%s %s: no frame over %d ms of the main thread's CPU (at most %.1f ms)"
			% [name, tag, int(FRAME_BAR_MS), meter.ran_max], meter.ran_max <= FRAME_BAR_MS)


func _kept(name: String, tag: String, bytes: PackedByteArray) -> void:
	if _keep.is_empty():
		return
	var file: FileAccess = FileAccess.open(_keep.path_join("%s_%s.ldr" % [name, tag]), FileAccess.WRITE)
	if file != null:
		file.store_buffer(bytes)
		file.close()


func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


func _open(name: String, path: String) -> bool:
	_main.call("clear_model")
	await _frames(4)
	if name == "grid":
		var bricks: int = 0
		for x: int in 45:
			for z: int in 45:
				var at := Transform3D(Basis.IDENTITY, Vector3(x * 80, 24, z * 80))
				var brick_id: int = _world.add_brick("3001", [4, 14, 1, 2][(x + z) % 4], at)
				if brick_id != 0:
					_builder.register(brick_id, "3001", at)
					bricks += 1
		_main.call("_on_model_edited")
		if bricks == 0:
			return false
	else:
		if not SETS.has(name):
			return false
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(FileAccess.get_file_as_string(SETS[name]))
		file.close()
		var placed: int = await _bar.open_with_progress(path)
		_bar.opened.emit(placed)
		var playback: BuildPlayback = _main.get("_playback")
		if playback != null:
			playback.stop()
		if placed <= 0:
			return false
	var settled: bool = await _settled()
	_standing = _world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(brick.id))
	_standing.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool: return a.id < b.id)
	return settled and not _standing.is_empty()


func _settled(within_ms: int = 300000) -> bool:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		if not _world.is_being_laid() and _store.awaited.is_empty() and _store.written():
			await _frames(10)
			return true
	return false


func _nudge(round: int) -> void:
	_builder.clear_selection()
	for brick: BrickWorld.Brick in _world.bricks():
		_builder.selection[brick.id] = true
		break
	_builder.move_selection(Vector3i(1 if round % 2 == 0 else -1, 0, 0))
	_builder.clear_selection()


## The next standing part, painted another colour, as a person does.
func _paint() -> void:
	_share += 0.137
	var n: int = int(_standing.size() * fposmod(_share, 1.0))
	for step: int in _standing.size():
		var brick: BrickWorld.Brick = _standing[(n + step) % _standing.size()]
		if _world.get_brick(brick.id) == brick:
			_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
			_main.call("_on_model_edited")
			return


## Each frame: the main thread's time on a CPU (/proc/self/schedstat), and
## the clock (siorev5_frames_probe's), and how many frames were over the bar
## on each.
class _Meter:
	extends RefCounted
	const BAR := 50.0
	var frames: int = 0
	var ran_max: float = 0.0
	var wall_max: float = 0.0
	var ran_over: int = 0
	var wall_over: int = 0
	## Each frame over the bar on the main thread's CPU: [frame, ms, what
	## the app was at before it and after it (phase)].
	var over_at: Array = []
	var _last: Array = []
	## What the app is at, asked each frame (_Meter.phase_now): the newest
	## job's words, whether the autosave is being made, the store's last
	## snapshot's parts and slices.
	var _was: String = ""

	func _init() -> void:
		_last = _Meter.now()

	static var store: ModelStore = null

	static func phase_now() -> String:
		var jobs: Array = Working._jobs
		var words: String = str((jobs.back() as Working.Job).words) if not jobs.is_empty() else "-"
		var snap: Variant = store.get("last_snapshot") if store != null else null
		return "%s|%s|%s" % [words, "autosaving" if store != null and bool(store.get("_autosaving")) else "",
			"%s/%s" % [(snap as Dictionary).get("parts", ""), (snap as Dictionary).get("slices", "")]
				if snap is Dictionary else ""]

	static func now() -> Array:
		var stat: FileAccess = FileAccess.open("/proc/self/schedstat", FileAccess.READ)
		var fields: PackedStringArray = stat.get_line().split(" ", false) if stat != null else PackedStringArray()
		return [Time.get_ticks_usec() / 1000.0, fields[0].to_float() / 1e6 if fields.size() > 0 else 0.0]

	func tick() -> void:
		var at: Array = _Meter.now()
		frames += 1
		var ran: float = at[1] - _last[1]
		var wall: float = at[0] - _last[0]
		ran_max = maxf(ran_max, ran)
		wall_max = maxf(wall_max, wall)
		var phase: String = _Meter.phase_now()
		if ran > BAR:
			ran_over += 1
			over_at.append([frames, roundi(ran), "%s -> %s" % [_was, phase]])
		_was = phase
		if wall > BAR:
			wall_over += 1
		_last = at

	func said() -> String:
		return "%d frames, the main thread on a CPU at most %.1f ms a frame (%d over %d), the clock at most %.1f ms (%d over), load %.0f" % [
			frames, ran_max, ran_over, int(BAR), wall_max, wall_over, ProbeTime.box_load()] \
			+ (", over at [frame, ms] %s" % str(over_at) if not over_at.is_empty() else "")
