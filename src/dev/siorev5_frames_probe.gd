## siorev5: the first saves' frames, the same on siofix5 and on pre261 (it
## names nothing only one of them has), run at the same moment.
##
##   godot --headless --path . --script src/dev/siorev5_frames_probe.gd
##
## In one run, in turn: a model of the app's own carrying a 20 MB picture,
## then Orthanc, each opened from a file on the computer, a part moved, and
## its first Save as onto its file (ModelBar.save_to_file) metered frame by
## frame: the main thread's time on a CPU (/proc/self/schedstat) and the
## clock; then a session's save_model of it after another move. The bar: no
## frame over 50 ms of the main thread's CPU. Said, not judged: the tree it
## ran on (a ModelWriter or not).
extends SceneTree

const ORTHANC := "res://models/orthanc.ldr"
const STUDIO_WRITE := "res://src/parts/studio_write.gd"

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar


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
	print("tree: %s" % ("siofix5's (ModelWriter)" if ResourceLoader.exists("res://src/parts/model_writer.gd")
		else "pre261's (no ModelWriter)"))
	var root_dir: String = ProjectSettings.globalize_path("user://siorev5_frames")
	DirAccess.make_dir_recursive_absolute(root_dir)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_bar = _main.get("_bar")
	# "orthanc" alone: pre261's first Save of the 20 MB picture never ended
	# (its carried_text quadratic: over 17 minutes in one frame).
	var models: Array = [["Orthanc", FileAccess.get_file_as_string(ORTHANC)]]
	if not OS.get_cmdline_user_args().has("orthanc"):
		models.push_front(["Sr5FramesHuge", _model("Sr5FramesHuge", _picture(15 * 1024 * 1024, 9))])
	for which: Array in models:
		var title: String = which[0]
		var path: String = root_dir.path_join(title + ".ldr")
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(which[1])
		file.close()
		_main.call("clear_model")
		await _frames(4)
		var placed: int = await _bar.open_with_progress(path)
		_bar.opened.emit(placed)
		await _frames(10)
		_nudge(0)
		await _frames(4)
		# The same main thread with nothing asked of it, just before: what a
		# frame holds at this load without any save (siorev4's held case saw
		# 721 ms so, nothing going, at load 80).
		var idle := _Meter.new()
		for _n: int in 60:
			await process_frame
			idle.tick()
		print("  %s, nothing going: %s" % [title, idle.said()])
		var meter := _Meter.new()
		var done: Array = [false, false]
		var go: Callable = func() -> void:
			done[1] = await _bar.save_to_file(path, _store.model_now())
			done[0] = true
		var began: int = Time.get_ticks_msec()
		go.call()
		meter.tick()
		while not bool(done[0]) and Time.get_ticks_msec() < began + 600000:
			var asking: NameQuestion = _bar._ask_name
			if asking != null and asking.dialog != null and not asking.replace_words.is_empty():
				asking.field.text_box().text = _bar.store.taken
				asking.field.text_box().text_changed.emit(_bar.store.taken)
				asking.dialog.extra_button().pressed.emit()
			await process_frame
			meter.tick()
		_check("%s (%d parts), its first Save as onto its file (%s, %d ms on the clock): %s"
			% [title, placed, done[1], Time.get_ticks_msec() - began, meter.said()],
			bool(done[1]) and meter.ran_max <= 50.0)
		_nudge(1)
		await _frames(4)
		var session := _Meter.new()
		var mcp: Array = [false, false]
		var call_it: Callable = func() -> void:
			mcp[1] = await _main.call("save_model", ModelStore.saved_path(_store.title))
			mcp[0] = true
		began = Time.get_ticks_msec()
		call_it.call()
		session.tick()
		while not bool(mcp[0]) and Time.get_ticks_msec() < began + 600000:
			await process_frame
			session.tick()
		_check("...then a session's save_model (%s, %d ms on the clock): %s" % [mcp[1],
			Time.get_ticks_msec() - began, session.said()], bool(mcp[1]) and session.ran_max <= 50.0)
		await _frames(4)
		# Export to Studio's file as File, Export packs it: siofix5 a slice a
		# frame (StudioWrite.io_paced), pre261 in one go (StudioIo.pack).
		var text: String = await _store.text_for_file(title, "Writing the Studio file…", _store.model_now())
		var custom: Dictionary = Exports.studio_parts(_world, _main.get("_library"))
		var io_meter := _Meter.new()
		var io: Array = [false, PackedByteArray()]
		var pack_it: Callable = func() -> void:
			if ResourceLoader.exists(STUDIO_WRITE):
				var job: Working.Job = Working.begin("Writing the Studio file…", 100, true)
				io[1] = await (load(STUDIO_WRITE) as GDScript).io_paced(text, PackedByteArray(), custom,  # callcheck: dynamic, siofix5's tree only
					_main.get("_library"), title, job)
				job.end()
			else:
				io[1] = StudioIo.pack(text, PackedByteArray(), ModelStore.count_in(text), custom)
			io[0] = true
		began = Time.get_ticks_msec()
		pack_it.call()
		io_meter.tick()
		while not bool(io[0]) and Time.get_ticks_msec() < began + 600000:
			await process_frame
			io_meter.tick()
		_check("...then out as a Studio file (%d bytes, %s, %d ms on the clock): %s" % [(io[1] as PackedByteArray).size(),
			"paced" if ResourceLoader.exists(STUDIO_WRITE) else "in one go", Time.get_ticks_msec() - began,
			io_meter.said()], not (io[1] as PackedByteArray).is_empty() and io_meter.ran_max <= 50.0)
	print("\nsiorev5 frames: %s" % ("nothing found" if _failures == 0 else "%d FAILED" % _failures))
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _nudge(round: int) -> void:
	_builder.clear_selection()
	for brick: BrickWorld.Brick in _world.bricks():
		_builder.selection[brick.id] = true
		break
	_builder.move_selection(Vector3i(1 if round % 2 == 0 else -1, 0, 0))
	_builder.clear_selection()


static func _model(title: String, picture: PackedByteArray) -> String:
	var encoded: String = Marshalls.raw_to_base64(picture)
	var pieces := PackedStringArray(["0 FILE %s.ldr\n0 %s\n0 Name: %s.ldr\n0 Author: Brickworks\n" % [title, title, title],
		"1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 14 40 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n",
		"1 7 0 -48 0 1 0 0 0 1 0 0 0 1 tower.ldr\n0 NOFILE\n0 !DATA sr5_frames.png\n"])
	for at: int in range(0, encoded.length(), 76):
		pieces.append("0 !: ")
		pieces.append(encoded.substr(at, 76))
		pieces.append("\n")
	pieces.append("0 FILE tower.ldr\n0 tower\n0 Name: tower.ldr\n0 Author: Brickworks\n")
	pieces.append("1 2 0 -24 0 1 0 0 0 1 0 0 0 1 3004.dat\n1 1 0 -48 0 1 0 0 0 1 0 0 0 1 3004.dat\n0 NOFILE\n")
	return "".join(pieces)


static func _picture(size: int, seed: int) -> PackedByteArray:
	var chunk := PackedByteArray()
	chunk.resize(4096)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for n: int in chunk.size():
		chunk[n] = rng.randi() % 256
	var out := PackedByteArray()
	while out.size() < size:
		out.append_array(chunk)
		out[out.size() - 1] = (out.size() / 4096) % 256
	return out.slice(0, size)


## Each frame: the main thread's time on a CPU (/proc/self/schedstat), and
## the clock.
class _Meter:
	extends RefCounted
	var frames: int = 0
	var ran_max: float = 0.0
	var wall_max: float = 0.0
	var _last: Array = []

	func _init() -> void:
		_last = _Meter.now()

	static func now() -> Array:
		var stat: FileAccess = FileAccess.open("/proc/self/schedstat", FileAccess.READ)
		var fields: PackedStringArray = stat.get_line().split(" ", false) if stat != null else PackedStringArray()
		return [Time.get_ticks_usec() / 1000.0, fields[0].to_float() / 1e6 if fields.size() > 0 else 0.0]

	func tick() -> void:
		var at: Array = _Meter.now()
		frames += 1
		ran_max = maxf(ran_max, at[1] - _last[1])
		wall_max = maxf(wall_max, at[0] - _last[0])
		_last = at

	func said() -> String:
		return "%d frames, the main thread on a CPU at most %.1f ms a frame, the clock at most %.1f ms, load %.0f" % [
			frames, ran_max, wall_max, ProbeTime.box_load()]
