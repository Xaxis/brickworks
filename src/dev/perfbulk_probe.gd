## Select all, and taking off, copying and undoing a big group, answer in a
## frame (perfbulk, NEXTGEN point 1: every frame under 16 ms): the main
## thread's own time in each frame of these acts on real sets, and what a
## save writes after them.
##
##   godot --headless --path . --script src/dev/perfbulk_probe.gd -- [--rounds=N] [--catch] [--handlers] [--perfbulk-out=FILE.json] [PATH ...]
##   godot --headless --path . --script src/dev/perfbulk_probe.gd -- --bytes-out=FILE [PATH]
##
## Headless, so nothing is drawn and what is timed is the app's own code:
## each frame's main-thread time less its waits for a CPU (_clock, as
## bigmodel_probe reads it). Each PATH (10218-1, 10297-1 and Orthanc when
## none is given) is opened as File, Open opens one. First the change alone,
## per part: Builder.remove_selection and undo of the largest group called
## and timed by themselves, ROUNDS times (--handlers: once more, each
## handler of the builder's and the world's signals timed); then, ROUNDS times
## (3) each: Ctrl-A; a click on a part of the largest sub-assembly (or
## figure, or part alone: what one click takes), Delete, then Ctrl-Z; and
## that group copied, pasted and put down clear of the model (Ctrl-C,
## Ctrl-V, the click's put-down), then Ctrl-Z.
## Each act's worst frame, from the key until a frame after its change
## shows, and its frames. --catch holds the first four frames of each act
## 1.1 s apiece, so a run with -d --profiling (the local debugger's profile,
## one frame a second) prints each of them whole.
##
## Checks: Ctrl-A selects every part on show; Delete takes off the group and
## nothing else; each Undo gives the model back as it was, every part's
## number, shape, colour, place, sub-model, step and maker, in the same
## order, and the cells it holds in the lattice; the paste puts down as many
## parts as the group.
##
## With --bytes-out, the first PATH (10218-1) is given 20 bulk edits, the
## largest group one click takes taken off and the largest then copied and
## pasted clear of the model, by turns (on 10218-1 a thousand parts each),
## the last all of it taken off; then all 20 undone, redone and undone again. The sha256 of what Save writes
## after each is written to FILE, a line each, so two builds are compared
## with cmp; checked here, the save after the last undo is the one before
## the first edit, byte for byte.
extends SceneTree

const DEFAULT_PATHS := ["res://vendor/omr/files/10218-1.mpd", "res://vendor/omr/files/10297-1.mpd",
	"res://models/orthanc.ldr"]
## The frame budget the acts are held to (NEXTGEN: every frame under 16 ms).
const BUDGET_MS := 16.0

var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _failures: int = 0
var _rounds: int = 3
var _catch: bool = false
var _own_clock: bool = false
var _phase: String = ""
## Of an act's press, the time that is the probe's own (aiming a paste).
var _untimed_us: int = 0
## --handlers: the change alone once more, each handler of the builder's and
## the world's signals timed (_wrap), µs by handler.
var _handlers: bool = false
var _spent: Dictionary = {}


func _initialize() -> void:
	_run()


func _run() -> void:
	var paths := PackedStringArray()
	var out_path: String = ""
	var bytes_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--rounds="):
			_rounds = maxi(1, argument.trim_prefix("--rounds=").to_int())
		elif argument == "--catch":
			_catch = true
		elif argument == "--handlers":
			_handlers = true
		elif argument.begins_with("--perfbulk-out="):
			out_path = argument.trim_prefix("--perfbulk-out=")
		elif argument.begins_with("--bytes-out="):
			bytes_path = argument.trim_prefix("--bytes-out=")
		elif not argument.begins_with("--"):
			paths.append(argument)
	if paths.is_empty():
		paths = PackedStringArray(DEFAULT_PATHS)
	_own_clock = FileAccess.file_exists("/proc/thread-self/schedstat")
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
	_bar = _main.get("_bar")
	if _handlers:
		for pair: Array in [[_builder, "selection_changed"], [_builder, "removed"],
				[_builder, "placed"], [_world, "rebuilt"]]:
			_wrap(pair[0], pair[1])
	print("perfbulk: load %s, %s" % [_load(), "the main thread's own time (less its CPU waits)"
		if _own_clock else "the clock's (no /proc here)"])
	if not bytes_path.is_empty():
		DirAccess.remove_absolute(bytes_path)
		await _bytes(paths[0], bytes_path)
		# A script error ends _bytes where it is, and _run goes on.
		_check(FileAccess.file_exists(bytes_path), "every save's sha256 written (%s)" % bytes_path)
	else:
		var rows: Array = []
		for path: String in paths:
			var row: Dictionary = await _one(path)
			# A script error ends _one where it is, and _run goes on.
			_check(row.has("undo_paste"), "%s: every act timed" % path.get_file())
			rows.append(row)
		if not out_path.is_empty():
			var file: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
			if file != null:
				file.store_string(JSON.stringify(rows, " "))
	print("perfbulk: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _open(path: String) -> bool:
	_main.call("clear_model")
	await _frames(10)
	var placed: int = await _bar.open_with_progress(path)
	_bar.opened.emit(placed)
	await _quiet()
	return placed > 0


func _one(path: String) -> Dictionary:
	var name: String = path.get_file().get_basename()
	var row: Dictionary = {"file": path.get_file()}
	if not await _open(path):
		_check(false, "%s: opened" % name)
		return row
	var shown: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and not brick.hidden:
			shown[brick.id] = true
	row["parts"] = shown.size()
	print("%s, %d parts (load %s)" % [name, shown.size(), _load()])

	# The change itself, its handlers but not the frame's end: Builder's
	# remove_selection and undo of the largest group, called and timed alone,
	# per part.
	var group_now: PackedInt64Array = _largest_group()
	var core: Dictionary = {"remove": [], "undo": []}
	for _round: int in _rounds:
		_builder.select_brick(group_now[0], false)
		await _quiet()
		var t0: int = _clock()
		var gone: int = _builder.remove_selection()
		var t1: int = _clock()
		await _quiet()
		var t2: int = _clock()
		_builder.undo()
		var t3: int = _clock()
		await _quiet()
		core["remove"].append((t1 - t0) / float(maxi(gone, 1)))
		core["undo"].append((t3 - t2) / float(maxi(gone, 1)))
	row["core_us_a_part"] = {"remove": _median(core["remove"]), "undo": _median(core["undo"])}
	print("    the change alone, a part: remove %.1f µs, undo %.1f µs (%d parts)" % [
		_median(core["remove"]), _median(core["undo"]), group_now.size()])
	if _handlers:
		# Once more, each handler of the builder's signals timed: what of the
		# change's own time is theirs.
		_spent.clear()
		_builder.select_brick(group_now[0], false)
		await _quiet()
		_spent.clear()
		var h0: int = _clock()
		_builder.remove_selection()
		var h1: int = _clock()
		var keys: Array = _spent.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return int(_spent[a]) > int(_spent[b]))
		print("      remove %.1f ms, of it in handlers:" % ((h1 - h0) / 1000.0))
		for key: String in keys.slice(0, 8):
			print("        %7.2f ms  %s" % [int(_spent[key]) / 1000.0, key])
		await _quiet()
		_spent.clear()
		var h2: int = _clock()
		_builder.undo()
		var h3: int = _clock()
		keys = _spent.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return int(_spent[a]) > int(_spent[b]))
		print("      undo %.1f ms, of it in handlers:" % ((h3 - h2) / 1000.0))
		for key: String in keys.slice(0, 8):
			print("        %7.2f ms  %s" % [int(_spent[key]) / 1000.0, key])
		await _quiet()
	_builder.clear_selection()
	await _quiet()

	var acts: Dictionary = {"select_all": [], "delete": [], "undo_delete": [], "paste": [],
		"undo_paste": []}
	for round: int in _rounds:
		_builder.clear_selection()
		await _quiet()
		_phase = "%s select_all" % name
		acts["select_all"].append(await _act(func() -> void: _key(KEY_A, true),
			func() -> bool: return _builder.selection.size() >= shown.size()))
		if round == 0:
			_check(_builder.selection.size() == shown.size(), "%s: Ctrl-A selected %d of the %d parts on show"
				% [name, _builder.selection.size(), shown.size()])
		_builder.clear_selection()
		await _quiet()

		var group: PackedInt64Array = _largest_group()
		if round == 0:
			row["group"] = group.size()
			print("    the largest group one click takes: %d parts" % group.size())
		var before: Dictionary = _state()
		var standing: int = _world.brick_count()
		_builder.select_brick(group[0], false)
		await _quiet()
		var took: int = _builder.selection.size()
		_phase = "%s delete" % name
		acts["delete"].append(await _act(func() -> void: _key(KEY_DELETE),
			func() -> bool: return _world.brick_count() <= standing - took))
		if round == 0:
			_check(took == group.size() and _world.brick_count() == standing - group.size()
				and _gone_only(before, group), "%s: Delete took off the %d parts of the group and nothing else"
				% [name, group.size()])
		await _quiet()
		_phase = "%s undo_delete" % name
		acts["undo_delete"].append(await _act(func() -> void: _key(KEY_Z, true),
			func() -> bool: return _world.brick_count() == standing))
		await _quiet()
		_same(before, "%s: Undo put the group back as it was" % name, round == 0)

		# The group copied (Ctrl-C), pasted (Ctrl-V) and put down clear of the
		# model, as a click there puts it: Ctrl-D found no room beside it on
		# 10218-1, and held the copy instead.
		_builder.select_brick(group[0], false)
		await _quiet()
		_key(KEY_C, true)
		await _quiet()
		_builder.clear_selection()
		_key(KEY_V, true)
		await _quiet()
		# Aimed clear of the model in the frame it is put down (a frame's
		# own aim at the pointer would move it on): the aiming's time is the
		# probe's, left out of the frame's (_untimed_us).
		var aimed: Array = [false]
		_phase = "%s paste" % name
		acts["paste"].append(await _act(func() -> void:
			var t0: int = _clock()
			aimed[0] = _builder.is_carrying() and _clear_of_model()
			_untimed_us = _clock() - t0
			if aimed[0]:
				_builder.place(),
			func() -> bool: return _world.brick_count() > standing or not aimed[0]))
		if round == 0:
			_check(aimed[0], "%s: the copy pasted is held clear of the model, room for it" % name)
		if round == 0:
			_check(_world.brick_count() == standing + group.size(), "%s: the paste put down %d parts (%d)"
				% [name, group.size(), _world.brick_count() - standing])
		await _quiet()
		_builder.cancel_carry()
		_phase = "%s undo_paste" % name
		acts["undo_paste"].append(await _act(func() -> void: _key(KEY_Z, true),
			func() -> bool: return _world.brick_count() == standing))
		await _quiet()
		_same(before, "%s: Undo took the copy off again" % name, round == 0)
		_builder.clear_selection()
		await _quiet()

	for act: String in acts:
		var runs: Array = acts[act]
		var worst: Array = []
		var total: Array = []
		for run: Dictionary in runs:
			worst.append(run["worst_ms"])
			total.append(run["total_ms"])
		row[act] = {"worst_ms": _median(worst), "total_ms": _median(total), "runs": runs}
		print("    %-15s worst frame %s; to the end %s" % [act, _said(worst), _said(total)])
	return row


## The copy in hand stood clear of the model, along +X past its far side,
## then let down until it stands on something or the floor, as
## Builder.put_copy_beside stands one: whether it can be put down there.
func _clear_of_model() -> bool:
	var carry: Carry = _builder.carrying
	var lattice: BrickLattice = _builder.lattice
	carry.stand_where_lifted(lattice, _builder)
	var box: AABB = _world.model_bounds()
	var step: float = BrickLattice.STUD
	for k: int in 40:
		for lift: int in 60:
			var side := Vector3(ceilf(box.size.x / step) * step + step * (2 + k),
				BrickLattice.PLATE * lift, 0.0)
			if not carry.fits_moved(side, lattice, _builder):
				continue
			var down: Vector3 = side
			for _n: int in 2000:
				if not carry.fits_moved(down + Vector3(0, -BrickLattice.PLATE, 0), lattice, _builder):
					break
				down += Vector3(0, -BrickLattice.PLATE, 0)
			carry.stand_moved(down, lattice, _builder)
			return carry.can_place()
	return false


## The ids of what one click takes that is the most parts: a sub-assembly,
## a figure or a part alone (Builder.takes), first by size and then by the
## lowest id, so two builds find the same group in the same model.
func _largest_group() -> PackedInt64Array:
	var seen: Dictionary = {}
	var best := PackedInt64Array()
	for brick: BrickWorld.Brick in _world.bricks():
		if seen.has(brick.id) or _store.scenery.has(brick.id) or brick.hidden:
			continue
		var taken: PackedInt64Array = _builder.takes(brick.id)
		for member: int in taken:
			seen[member] = true
		if taken.size() > best.size():
			best = taken
	return best


## Press, then frames until [param done] holds and one more is drawn: each
## frame's own time, the worst, and the whole.
func _act(press: Callable, done: Callable, most: int = 1200) -> Dictionary:
	await process_frame
	_untimed_us = 0
	var began: int = _clock()
	press.call()
	# What the press did that is the probe's own, not the app's.
	began += _untimed_us
	var last: int = began
	var frames: Array = []
	var finished: bool = false
	var after: int = 0
	while frames.size() < most and after < 2:
		if _catch and frames.size() < 4:
			print("PERFBULK PHASE %s catch_%d" % [_phase.replace(" ", ":"), frames.size()])
			OS.delay_msec(1100)
		var t0: int = _clock()
		await process_frame
		var now: int = _clock()
		# A caught frame's hold left out: what it held is the profile's.
		frames.append((now - (t0 if _catch and frames.size() < 4 else last)) / 1000.0)
		last = now
		if finished:
			after += 1
		elif done.call():
			finished = true
	if not finished:
		_check(false, "%s: done within %d frames" % [_phase, most])
	var total: float = 0.0
	for ms: float in frames:
		total += ms
	return {"worst_ms": frames.max(), "total_ms": total, "frames": frames.size(), "each": frames}


## Every part's number, shape, colour, place, sub-model, step, maker and
## lattice cover, in the world's order.
func _state() -> Dictionary:
	var order := PackedStringArray()
	var by_id: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		var line: String = "%d %s %d %s %s %s %d %s %s %s" % [brick.id, brick.part_id, brick.color_code,
			brick.transform, brick.group, brick.unit, brick.step, brick.maker, brick.hidden,
			var_to_str(_builder.lattice.cover_of(brick.id))]
		order.append(line)
		by_id[brick.id] = line
	return {"order": order, "by_id": by_id, "scenery": _store.scenery.duplicate()}


## Whether the world now is [param before] less exactly [param group].
func _gone_only(before: Dictionary, group: PackedInt64Array) -> bool:
	var going: Dictionary = {}
	for brick_id: int in group:
		going[brick_id] = true
	var now: Dictionary = _state()
	var left := PackedStringArray()
	for line: String in before["order"]:
		if not going.has(line.get_slice(" ", 0).to_int()):
			left.append(line)
	return left == now["order"]


func _same(before: Dictionary, line: String, say: bool) -> void:
	var now: Dictionary = _state()
	var same: bool = now["order"] == before["order"] and now["scenery"] == before["scenery"]
	if not same:
		var differ: int = 0
		for brick_id: Variant in before["by_id"]:
			if now["by_id"].get(brick_id) != before["by_id"][brick_id]:
				differ += 1
		line += " (%d parts differ, %d before, %d now)" % [differ, before["order"].size(),
			now["order"].size()]
	if say or not same:
		_check(same, line)


# -- what a save writes ------------------------------------------------------


## The 20 bulk edits and their undos (the header's), each save's sha256 a
## line of [param out_path].
func _bytes(path: String, out_path: String) -> void:
	var name: String = path.get_file().get_basename()
	if not await _open(path):
		_check(false, "%s: opened" % name)
		return
	var lines := PackedStringArray()
	var first: String = _saved_sha()
	lines.append("opened %s" % first)
	for n: int in 20:
		var words: String = ""
		_builder.clear_selection()
		await _quiet()
		if n == 19:
			_key(KEY_A, true)
			await _quiet()
			words = "all %d taken off" % _builder.selection.size()
			_key(KEY_DELETE)
		else:
			var group: PackedInt64Array = _largest_group()
			if group.is_empty():
				lines.append("edit %d (nothing left to take) %s" % [n + 1, _saved_sha()])
				continue
			_builder.select_brick(group[0], false)
			await _quiet()
			if n % 2 == 0:
				words = "%d taken off" % _builder.selection.size()
				_key(KEY_DELETE)
			else:
				words = "%d copied clear of it" % _builder.selection.size()
				_key(KEY_C, true)
				await _quiet()
				_builder.clear_selection()
				_key(KEY_V, true)
				await _quiet()
				if not (_builder.is_carrying() and _clear_of_model() and _builder.place() != 0):
					words += ", NOT PUT DOWN"
				_builder.cancel_carry()
		await _quiet()
		_builder.clear_selection()
		await _quiet()
		lines.append("edit %d (%s) %s" % [n + 1, words, _saved_sha()])
		print("    edit %d: %s, %d parts now" % [n + 1, words, _world.brick_count()])
	for pass_name: String in ["undo", "redo", "undo again"]:
		for n: int in 20:
			_key(KEY_Z, true, pass_name == "redo")
			await _quiet()
			lines.append("%s %d %s" % [pass_name, n + 1, _saved_sha()])
	var last: String = lines[lines.size() - 1].get_slice(" ", 3)
	_check(last == first, "%s: after 20 bulk edits undone, redone and undone, the save is the one before, byte for byte"
		% name)
	var file: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
	print("    %d saves' sha256 written to %s" % [lines.size(), out_path])


var _saves: int = 0


func _saved_sha() -> String:
	_saves += 1
	var path: String = "user://perfbulk_%d.ldr" % _saves
	_store.save_file(path, "perfbulk")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()


# -- the clock and the keys --------------------------------------------------


## The main thread's own time, µs: the clock less the time it stood ready to
## run with no CPU free (/proc/thread-self/schedstat's run delay), as
## bigmodel_probe reads it.
func _clock() -> int:
	var now: int = Time.get_ticks_usec()
	if not _own_clock:
		return now
	var file: FileAccess = FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if file == null:
		return now
	return now - int(file.get_line().get_slice(" ", 1)) / 1000


## Each handler of [param signal_name] on [param target] timed into
## [member _spent] by its script and method, as bigframes_probe wraps them.
func _wrap(target: Object, signal_name: String) -> void:
	for connection: Dictionary in target.get_signal_connection_list(signal_name):
		var callable: Callable = connection["callable"]
		var flags: int = connection["flags"]
		var owner: Object = callable.get_object()
		var script: Script = owner.get_script() if owner != null else null
		var label: String = "%s %s.%s" % [signal_name, script.resource_path.get_file() if script != null
			else (owner.get_class() if owner != null else "?"), callable.get_method()]
		var wrapped: Callable = func(a: Variant = null, b: Variant = null, c: Variant = null) -> void:
			var t0: int = Time.get_ticks_usec()
			match callable.get_argument_count():
				0:
					callable.call()
				1:
					callable.call(a)
				2:
					callable.call(a, b)
				_:
					callable.call(a, b, c)
			_spent[label] = int(_spent.get(label, 0)) + Time.get_ticks_usec() - t0
		target.disconnect(signal_name, callable)
		target.connect(signal_name, wrapped, flags)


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
	return "median %7.1f ms (%.1f to %.1f)" % [_median(values), float(sorted.front()), float(sorted.back())]


static func _load() -> String:
	var file: FileAccess = FileAccess.open("/proc/loadavg", FileAccess.READ)
	var text: String = file.get_line() if file != null else ""
	return text.get_slice(" ", 0) if not text.is_empty() else "unknown"


## Frames until nothing is working and five in a row take under 50 ms, the
## autosave made on a worker waited out first.
func _quiet() -> void:
	var began: int = Time.get_ticks_msec()
	while _store._autosaving and Time.get_ticks_msec() - began < 60000:
		await process_frame
	var calm: int = 0
	for _n: int in 600:
		var t0: int = Time.get_ticks_usec()
		await process_frame
		if Working.is_busy() or _world.is_being_laid() or Time.get_ticks_usec() - t0 > 50000:
			calm = 0
		else:
			calm += 1
		if calm >= 5:
			return


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _key(code: Key, command: bool = false, shift: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		event.shift_pressed = shift
		event.meta_pressed = command and OS.get_name() == "macOS"
		Input.parse_input_event(event)
