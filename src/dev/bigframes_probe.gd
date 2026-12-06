## Select all on a big model, traced piece by piece (bigframes, APP_UX13
## unit 9): the frame Ctrl-A takes, and what each part of it costs.
##
##   godot --headless --path . --script src/dev/bigframes_probe.gd -- [PATH ...]
##
## Headless, so nothing is drawn and what is timed is the app's own code.
## Each PATH (Orthanc and 75969-1 when none is given) is opened as File,
## Open opens a file, then selected whole by Ctrl-A, as a person presses
## it, ROUNDS times: the frame that selected (the press's worst), and every
## handler of the selection's signal timed on its own. Then each piece the
## selection's change runs is timed by itself, the whole model selected:
## finding the parts, the outline's two halves (which batches, and the
## mask's instances), the bin's note, the properties, the outliner, the
## step row, the sub-assembly question. Says each as a median of ROUNDS.
##
## Checks: Ctrl-A selects every part on show; the outline goes round them
## (its mask holds something); and nothing it does takes a part off,
## moves one or leaves one hidden that was not.
extends SceneTree

const ROUNDS := 5
const DEFAULT_PATHS := ["res://models/orthanc.ldr", "res://vendor/omr/files/75969-1.mpd"]

var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _verbs: EditVerbs
var _shell: Shell
var _failures: int = 0
var _spent: Dictionary = {}


func _initialize() -> void:
	_run()


func _run() -> void:
	var paths: PackedStringArray = PackedStringArray()
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--"):
			paths.append(argument)
	if paths.is_empty():
		paths = PackedStringArray(DEFAULT_PATHS)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_verbs = _main.get("_verbs")
	_shell = _main.get("_shell")
	_wrap(_builder, "selection_changed")
	for path: String in paths:
		await _one(path)
	print("bigframes: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _one(path: String) -> void:
	_main.call("clear_model")
	await _frames(10)
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		_check(false, "%s: read" % path.get_file())
		return
	var result: Dictionary = _store.open_text(text, path.get_file().get_basename())
	(_main.get("_bar") as ModelBar).opened.emit(int(result["placed"]))
	await _quiet()
	var every: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and not brick.hidden:
			every[brick.id] = true
	var name: String = path.get_file()
	print("bigframes: %s, %d parts (load %s)" % [name, every.size(), _load()])
	var before: String = _world_state()

	# Ctrl-A as a person presses it: the frames from the press until it has
	# selected, the worst of them, and each handler of the selection's signal.
	var worst: Array = []
	var handlers: Dictionary = {}
	for round: int in ROUNDS:
		_builder.clear_selection()
		await _quiet()
		_spent.clear()
		var frames: Array = []
		var last: int = Time.get_ticks_usec()
		_key(KEY_A, true)
		var after: int = 0
		while frames.size() < 600 and after < 3:
			await process_frame
			var now: int = Time.get_ticks_usec()
			frames.append((now - last) / 1000.0)
			last = now
			if _builder.selection.size() >= every.size():
				after += 1
		worst.append(frames.max())
		for key: String in _spent:
			if not handlers.has(key):
				handlers[key] = []
			(handlers[key] as Array).append(_spent[key] / 1000.0)
	_check(_builder.selection.size() == every.size(), "%s: Ctrl-A selected %d of the %d parts on show"
		% [name, _builder.selection.size(), every.size()])
	print("    the press's worst frame: %s" % _said(worst))
	var keys: Array = handlers.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return _median(handlers[a]) > _median(handlers[b]))
	for key: String in keys:
		print("      %8.1f ms  %s" % [_median(handlers[key]), key])

	# Each piece alone, with the whole model selected.
	var all: Dictionary = _builder.selection.duplicate()
	var outline: SelectionOutline = _main.get("_outline")
	var pieces: Array = [
		["SelectBy.inverse (the parts found)", func() -> void:
			Later.script(&"SelectBy").inverse(_world, {}, _store.scenery)],
		["select_found's loop (no signal)", func() -> void:
			var picked: Dictionary = {}
			for brick_id: int in _builder.shown_only(PackedInt64Array(all.keys())):
				if not _builder.lattice.unseen.has(brick_id) and not _builder.is_locked(brick_id):
					picked[brick_id] = true],
		["world.drawn_as (the outline's batches)", func() -> void: _world.drawn_as(all)],
		["outline, from nothing to all", func() -> void:
			outline.show_selection({})
			outline.show_selection(all)],
		["outline, all again", func() -> void: outline.show_selection(all)],
		["Main._tell_bin_selection", func() -> void: _main.call("_tell_bin_selection")],
		["Assemblies.selected_assembly", func() -> void: _verbs.assemblies.selected_assembly()],
		["Main._say_selected", func() -> void: _main.call("_say_selected", all.size(), "")],
		["Inspector._refresh (state forgotten)", func() -> void:
			if _shell.inspector != null:
				_shell.inspector.set("_shown", "")
				_shell.inspector.call("_refresh", true)],
		["Outliner._mark_selected", func() -> void:
			if _shell.outliner != null:
				_shell.outliner.call("_mark_selected")],
		["StepsBar._mark", func() -> void:
			var steps: StepsBar = _main.get("_steps")
			if steps != null:
				steps.call("_mark")],
	]
	for piece: Array in pieces:
		var times: Array = []
		for _round: int in ROUNDS:
			var t0: int = Time.get_ticks_usec()
			(piece[1] as Callable).call()
			times.append((Time.get_ticks_usec() - t0) / 1000.0)
			await process_frame
		print("    %-42s %s" % [piece[0], _said(times)])
	# The facts every panel reads (SelectionFacts), each part of them from
	# fresh: the walk, then the corner, the measure and the shared path.
	var split: Dictionary = {"walk": [], "corner": [], "size": [], "shared": []}
	var facts: SelectionFacts = null
	for _round: int in ROUNDS:
		_builder.selection_revision += 1
		var t0: int = Time.get_ticks_usec()
		facts = SelectionFacts.of(_builder, _world, _store.library)
		var t1: int = Time.get_ticks_usec()
		facts.corner_box()
		var t2: int = Time.get_ticks_usec()
		facts.size()
		var t3: int = Time.get_ticks_usec()
		facts.shared_path()
		var t4: int = Time.get_ticks_usec()
		(split["walk"] as Array).append((t1 - t0) / 1000.0)
		(split["corner"] as Array).append((t2 - t1) / 1000.0)
		(split["size"] as Array).append((t3 - t2) / 1000.0)
		(split["shared"] as Array).append((t4 - t3) / 1000.0)
		await process_frame
	for key: String in split:
		print("    %-42s %s" % ["SelectionFacts: " + key, _said(split[key])])
	print("    the corner's box %s, the measure's %s" % [facts.corner_box(), facts.size().box])
	_check(outline.visible, "%s: the outline goes round the selection" % name)
	_builder.clear_selection()
	await _quiet()
	_check(_world_state() == before, "%s: selecting changed no part" % name)


## Every part's number, place, colour and whether hidden: what selecting
## must leave as it was.
func _world_state() -> String:
	var lines := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		lines.append("%d %s %d %s %s" % [brick.id, brick.part_id, brick.color_code, brick.transform,
			brick.hidden])
	lines.sort()
	return "\n".join(lines).md5_text()


func _wrap(target: Object, signal_name: String) -> void:
	var index: int = 0
	for connection: Dictionary in target.get_signal_connection_list(signal_name):
		var callable: Callable = connection["callable"]
		var flags: int = connection["flags"]
		var label: String = "%s #%d" % [_callable_name(callable), index]
		index += 1
		var wrapped: Callable = func(a: Variant) -> void:
			var t0: int = Time.get_ticks_usec()
			if callable.get_argument_count() == 0:
				callable.call()
			else:
				callable.call(a)
			_spent[label] = int(_spent.get(label, 0)) + Time.get_ticks_usec() - t0
		target.disconnect(signal_name, callable)
		target.connect(signal_name, wrapped, flags)


static func _callable_name(callable: Callable) -> String:
	var target: Object = callable.get_object()
	var where: String = ""
	if target != null:
		var script: Script = target.get_script()
		where = script.resource_path.get_file() if script != null else target.get_class()
	return "%s.%s" % [where, callable.get_method()]


func _check(passed: bool, line: String) -> void:
	print("  %s  %s" % ["ok  " if passed else "FAIL", line])
	if not passed:
		_failures += 1


static func _median(values: Array) -> float:
	var sorted: Array = values.duplicate()
	sorted.sort()
	return float(sorted[sorted.size() / 2]) if not sorted.is_empty() else 0.0


static func _said(values: Array) -> String:
	var sorted: Array = values.duplicate()
	sorted.sort()
	return "median %7.1f ms, %7.1f to %7.1f" % [_median(values), float(sorted.front()),
		float(sorted.back())]


static func _load() -> String:
	var file: FileAccess = FileAccess.open("/proc/loadavg", FileAccess.READ)
	var text: String = file.get_line() if file != null else ""
	return text.get_slice(" ", 0) if not text.is_empty() else "unknown"


func _quiet() -> void:
	for _n: int in 600:
		await process_frame
		if not Working.is_busy() and not _world.is_being_laid():
			break
	await _frames(20)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _key(code: Key, command: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		event.meta_pressed = command and OS.get_name() == "macOS"
		Input.parse_input_event(event)
