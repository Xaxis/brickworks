## editrev4: the fourth independent review of documents step 3 (docedit4: the
## call's Builder.Intent carried through the Assistant's tools, never its
## name). Runs as it is on the tree before it (pre261) and on docedit4, so the
## two runs' lines compare.
##
##   godot --headless --path . --script src/dev/editrev4_probe.gd
##
## EDITREV4_CASES=dialogs,switch,person,opentext,opentext2 (all by default).
##
## dialogs: a question the person was asked about model A (Move to step…,
## Baseplate, other size…, Save this view…, Name the step…), model B opened
## by a session's open_model while it is up, then the person's answer. B must
## be B as opened, its file untouched by the next Save; each also run with no
## B, to show the answer changes A. "DIALOG <which> ..." lines.
##
## switch: a session's edit_model and submit_design with the person switching
## to Simple and back while each waits: the same model, so each must land.
##
## person: after a refused call, the person's own build (put a part, paint,
## move, turn, delete, Duplicate, Undo, Redo, through the builder and the
## edit bar's presses) refuses nothing.
##
## opentext: a person's open of a big model's text (ModelBar
## .open_text_with_progress, read on a worker) with B opened by a session and
## changed while it is read: where it lands, and what of B's change is left.
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 2400.0

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _shell: Shell
var _steps: StepsBar
var _verbs: EditVerbs
var _socket: Variant
var _rpc_id: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("editrev4 probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_bar = _main.get("_bar")
	_shell = _main.get("_shell")
	_steps = _main.get("_steps")
	_verbs = _main.get("_verbs")
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	print("TREE %s" % ["docedit4" if _has_intent() else "pre261"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	_write_grid("editrev4_a", 40, 4, 4, 0)
	_write_grid("editrev4_b", 40, 4, 1, 2000)
	_write_grid("editrev4_c", 900, 6, 14, -4000)
	var cases: Array = Array(OS.get_environment("EDITREV4_CASES").split(",", false))
	if cases.is_empty():
		cases = ["dialogs", "switch", "person", "opentext", "opentext2"]
	for name: String in cases:
		print("\n== %s" % name)
		await call("_case_" + name)
	print("\nTRIPS end %s" % str(_trips()))
	print("editrev4 probe: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _has_intent() -> bool:
	var script: Script = load("res://src/assembly/builder.gd")
	for constant: String in script.get_script_constant_map():
		if constant == "Intent":
			return true
	return false


# -- helpers --------------------------------------------------------------------------


func _write_grid(name: String, count: int, steps: int, colour: int, x0: int) -> void:
	var lines := PackedStringArray(["0 %s" % name, "0 Name: %s.ldr" % name, "0 Author: editrev4"])
	var per: int = ceili(float(count) / steps)
	for n: int in count:
		lines.append("1 %d %d 0 %d 1 0 0 0 1 0 0 0 1 3005.dat" % [colour, x0 + (n % 20) * 40, (n / 20) * 40])
		if (n + 1) % per == 0 and n + 1 < count:
			lines.append("0 STEP")
	lines.append("")
	var file: FileAccess = FileAccess.open(MODELS + name + ".ldr", FileAccess.WRITE)
	file.store_string("\r\n".join(lines))
	file.close()


func _path(name: String) -> String:
	return ProjectSettings.globalize_path(MODELS + name + ".ldr")


## [tripped, tripped_outside, refused_stale, probe_writes]; -1 where a tree has none.
func _trips() -> Array:
	var script: Script = load("res://src/parts/model_document.gd")
	var out: Array = []
	for name: String in ["tripped", "tripped_outside", "refused_stale", "probe_writes"]:
		var value: Variant = script.get(name) if script != null else null
		out.append(int(value) if value != null else -1)
	return out


func _since(before: Array) -> Array:
	var now: Array = _trips()
	var out: Array = []
	for n: int in now.size():
		out.append(now[n] - before[n] if now[n] >= 0 else -1)
	return out


func _last_refusal() -> String:
	var script: Script = load("res://src/parts/model_document.gd")
	var value: Variant = script.get("last_refusal") if script != null else null
	return str(value) if value != null else ""


static func _sha(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish().hex_encode()


func _file_sha(name: String) -> String:
	return _sha(FileAccess.get_file_as_bytes(MODELS + name + ".ldr")).left(16)


func _ids() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append(brick.id)
	out.sort()
	return out


## Every part of the world, the floor's too: part, colour, place, path, step;
## the floor's size and the views kept; hashed.
func _sig() -> String:
	var lines := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		var o: Vector3 = brick.transform.origin.snapped(Vector3.ONE * 0.01)
		var b: Basis = brick.transform.basis
		lines.append("%s|%d|%s|%s|%s|%s|%s|%s" % [brick.part_id, brick.color_code, o,
			b.x.snapped(Vector3.ONE * 0.001), b.y.snapped(Vector3.ONE * 0.001), b.z.snapped(Vector3.ONE * 0.001),
			Assemblies.path_of(brick), str(brick.step)])
	lines.sort()
	lines.append("floor %s" % _floor_words())
	lines.append("views %d" % _world.saved_views.size())
	lines.append("looks %s" % str(_world.step_looks))
	return _sha("\n".join(lines).to_utf8_buffer()).left(16)


func _floor_words() -> String:
	var floor: ModelFloor = _store.model_floor
	return "%s %dx%d" % [floor.kind, floor.across, floor.deep] if floor != null else "none"


func _steps_of() -> String:
	var by: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var key: String = "s%d" % brick.step
		by[key] = int(by.get(key, 0)) + 1
	var keys: Array = by.keys()
	keys.sort()
	var out := PackedStringArray()
	for key: String in keys:
		out.append("%s=%d" % [key, by[key]])
	return ",".join(out)


func _colours() -> String:
	var by: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var key: String = "c%d" % brick.color_code
		by[key] = int(by.get(key, 0)) + 1
	var keys: Array = by.keys()
	keys.sort()
	var out := PackedStringArray()
	for key: String in keys:
		out.append("%s=%d" % [key, by[key]])
	return ",".join(out)


func _settled() -> void:
	for _n: int in 1800:
		if not _store.laying and _store.awaited.is_empty():
			break
		await process_frame
	await _frames(6)


func _say(tool: String, arguments: Dictionary) -> String:
	_rpc_id += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _rpc_id,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text: String = ""
	if answer is Dictionary:
		if (answer as Dictionary).has("error"):
			text = "ERROR " + JSON.stringify(answer["error"])
		for block: Dictionary in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
			text += str(block.get("text", "")) + " | "
	var lines: PackedStringArray = text.split("\n")
	while lines.size() > 1 and (lines[0].begins_with("Tab ") or lines[0].begins_with("Careful")):
		lines.remove_at(0)
	return " ".join(lines)


## A session's call started now; its answer appended to [param into] once it ends.
func _say_later(tool: String, arguments: Dictionary, into: Array) -> void:
	into.append(await _say(tool, arguments))


func _dismiss() -> void:
	var offer: Variant = _main.get("_reload_offer")
	if offer != null:
		offer.call("dismiss")


func _open(name: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	_store.open(MODELS + name + ".ldr")
	await _settled()
	await _frames(10)


func _status() -> String:
	var label: Variant = _bar.get("_status")
	return (label as Label).text.left(160) if label is Label else ""


func _save() -> Array:
	var answer: Array = []
	_saved_into(answer)
	for _n: int in 3000:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	var dialog: Variant = _bar.get("_taken_dialog")
	if dialog is Window and (dialog as Window).visible:
		(dialog as Window).hide()
	return [not answer.is_empty() and bool(answer[0]), _status()]


func _saved_into(answer: Array) -> void:
	answer.append(await _bar._on_save())


# -- dialogs --------------------------------------------------------------------------


## The question [param which] put up over A's parts 1-3 (the person's own
## press); its fields filled in; then, when [param open_b], B opened by a
## session's open_model while it is up; then answered as its primary button
## is pressed. What is open after it, against B as opened (or A as it was).
func _dialog(which: String, open_b: bool) -> void:
	print("\n-- %s (%s)" % [which, "B opened by a session while it is up" if open_b else "control: no B"])
	await _open("editrev4_b")
	var b_sig: String = _sig()
	var b_steps: String = _steps_of()
	var b_floor: String = _floor_words()
	await _open("editrev4_a")
	var a_sig: String = _sig()
	var a_file: String = _file_sha("editrev4_a")
	var b_file: String = _file_sha("editrev4_b")
	var ids: Array = _ids()
	_builder.select_bricks([ids[0], ids[1], ids[2]])
	await _frames(4)
	var before: Array = _trips()
	var dialog: BwDialog = null
	match which:
		"move_to_step":
			_steps.ask_step_to()
			await _frames(4)
			dialog = _steps.get("_ask")
			var number: SpinBox = _steps.get("_ask_number")
			if number != null:
				number.value = number.max_value
		"floor_size":
			_shell.call("_ask_floor_size")
			await _frames(4)
			dialog = _shell.get("_floor_size")
			var wide: SpinBox = _shell.get("_floor_wide")
			var deep: SpinBox = _shell.get("_floor_deep")
			if wide != null:
				wide.value = 48
				deep.value = 48
		"save_view":
			var views: SavedViews = _shell.saved_views()
			views.ask()
			await _frames(4)
			var asking: NameQuestion = views.get("_asking")
			if asking != null:
				dialog = asking.dialog
				asking.field.text_box().text = "editrev4 view"
		"step_name":
			# The timeline on the author's step 2, as Name… is pressed there.
			if not _steps.visible:
				_shell.run("timeline")
			for _n: int in 900:
				await process_frame
				if _steps.visible and not _steps.is_starting():
					break
			if _steps.mode() != StepsBar.AUTHORS:
				_steps.set_mode(StepsBar.AUTHORS)
				await _frames(10)
			_steps.to_start()
			_steps.step_forward()
			_steps.step_forward()
			await _frames(10)
			_steps.ask_step_name()
			await _frames(4)
			dialog = _steps.get("_naming")
			var box: LineEdit = _steps.get("_naming_field")
			if box != null:
				box.text = "editrev4 step"
	var up: bool = dialog != null and dialog.is_shown()
	print("  the question is up over A: %s%s" % [up, (" (%s)" % _status()) if not up else ""])
	if not up:
		_check("%s: the question came up" % which, false)
		_builder.clear_selection()
		return
	var opened: String = "(none)"
	if open_b:
		var said: Array = []
		_say_later("open_model", {"name": "editrev4_b", "discard_changes": true}, said)
		for _n: int in 900:
			if not said.is_empty():
				break
			await process_frame
		await _settled()
		opened = str(said[0]).left(140) if not said.is_empty() else "(the session's open never ended)"
		print("  the session's open_model while it was up: %s" % opened)
		print("  open now: %s (%d parts, %s), the question still up: %s" % [_store.title, _ids().size(),
			_colours(), dialog.is_shown()])
		if said.is_empty():
			_check("%s: a session's open_model ran while the question was up" % which, false)
			dialog.close(BwDialog.Result.SECONDARY)
			await _frames(10)
			return
	dialog.close(BwDialog.Result.PRIMARY)
	await _frames(20)
	await _settled()
	var trips: Array = _since(before)
	var now_sig: String = _sig()
	var told: String = _status()
	if open_b:
		var intact: bool = now_sig == b_sig
		var saved: Array = await _save()
		var b_same: bool = _file_sha("editrev4_b") == b_file
		print(("DIALOG %s open_b intact=%s title=%s steps=%s/%s floor=%s/%s views=%d trips=%s B_file_same_after_save=%s "
			+ "A_file_same=%s saved=%s") % [which, intact, _store.title, _steps_of(), b_steps, _floor_words(), b_floor,
				_world.saved_views.size(), trips, b_same, _file_sha("editrev4_a") == a_file, saved[0]])
		print("  told: %s" % told)
		print("  after save: %s" % str(saved[1]))
		print("  last refusal: %s" % _last_refusal().left(160))
		_check("%s: answered after B was opened, B is B as opened" % which, intact)
		_check("%s: B's file is B's after the next Save" % which, b_same)
	else:
		print("DIALOG %s control changed_A=%s steps=%s floor=%s views=%d trips=%s told=%s" % [which, now_sig != a_sig,
			_steps_of(), _floor_words(), _world.saved_views.size(), trips, told])
		_check("%s: the answer changes A (the question works here)" % which, now_sig != a_sig)
	_builder.clear_selection()


func _case_dialogs() -> void:
	var only: Array = Array(OS.get_environment("EDITREV4_DIALOGS").split(",", false))
	for which: String in ["move_to_step", "floor_size", "save_view", "step_name"]:
		if not only.is_empty() and not only.has(which):
			continue
		await _dialog(which, false)
		await _dialog(which, true)
	if _steps.visible:
		_shell.run("timeline")
		await _frames(10)


# -- switch ---------------------------------------------------------------------------


func _case_switch() -> void:
	var add_far: Callable = func() -> String:
		return await _say("edit_model", {"add": [
			{"part": "3001", "color": 14, "x": -40, "y": 0, "z": -40},
			{"part": "3001", "color": 14, "x": -40, "y": 3, "z": -40},
			{"part": "3001", "color": 14, "x": -36, "y": 0, "z": -40}]})
	var submit: Callable = func() -> String:
		FramePace.slice_us_for_probe = 1
		var wall: Array = []
		for course: int in 3:
			for n: int in 4:
				wall.append({"part": "3010", "color": 0, "x": 4 * n + (2 if course % 2 else 0) - 60,
					"y": 3 * course, "z": -60, "rot": 0})
		var said: String = await _say("submit_design", {"name": "A wall", "description": "a black wall",
			"bricks": wall})
		FramePace.slice_us_for_probe = 0
		return said
	for one: Array in [["edit_model", add_far], ["submit_design", submit]]:
		for wait: int in [0, 2]:
			await _open("editrev4_a")
			var was_sig: String = _sig()
			var before: Array = _trips()
			var done: Array = []
			var go: Callable = func() -> void:
				done.append(await (one[1] as Callable).call())
			go.call()
			for n: int in 600:
				if int(_socket.get("_at_work")) > 0 or not done.is_empty():
					break
				await process_frame
			await _frames(wait)
			var first: bool = not done.is_empty()
			var into: bool = bool(_main.call("use_controls", &"simple"))
			await _frames(3)
			_main.call("use_controls", &"full")
			for _n: int in 3000:
				if not done.is_empty():
					break
				await process_frame
			await _settled()
			var trips: Array = _since(before)
			var parts: int = _ids().size()
			print("SWITCH %s/%d into_simple=%s finished_first=%s parts=%d colours=%s trips=%s said=%s" % [one[0], wait,
				into, first, parts, _colours(), trips, str(done[0] if not done.is_empty() else "").left(160)])
			if first:
				continue
			_check("%s/%d: lands across Simple and back" % [one[0], wait],
				parts == 43 if one[0] == "edit_model" else _sig() != was_sig and _colours().contains("c0="))
			_check("%s/%d: nothing refused" % [one[0], wait], trips[2] <= 0)


# -- person ---------------------------------------------------------------------------


## A session's call refused (B opened while it waits), then the person's
## own build on B: every edit lands, none refused.
func _case_person() -> void:
	await _open("editrev4_a")
	var done: Array = []
	var go: Callable = func() -> void:
		done.append(await _say("edit_model", {"add": [{"part": "3001", "color": 14, "x": -40, "y": 0, "z": -40}]}))
	go.call()
	for n: int in 600:
		if int(_socket.get("_at_work")) > 0 or not done.is_empty():
			break
		await process_frame
	_store.open(MODELS + "editrev4_b.ldr")
	for _n: int in 3000:
		if not done.is_empty():
			break
		await process_frame
	await _settled()
	print("  the call: %s" % str(done[0] if not done.is_empty() else "").left(200))
	print("  open: %s (%d parts, %s)" % [_store.title, _ids().size(), _colours()])
	var before: Array = _trips()
	var ids: Array = _ids()
	var steps: Array = []
	var count: Callable = func() -> int: return _ids().size()
	var put: bool = _builder.put_part("3001", 4, Transform3D(Basis.IDENTITY, Vector3(-400, 0, -400))) > 0 \
		if _builder.has_method("put_part") else false
	steps.append("put %s parts %d" % [put, count.call()])
	_builder.select_bricks([ids[0], ids[1]])
	steps.append("paint %d" % _builder.paint_selection(25))
	steps.append("move %d" % _builder.move_selection(Vector3i(10, 0, 0)))
	steps.append("turn %d" % _builder.turn_selection(1))
	_builder.select_bricks([ids[2]])
	_verbs.press("paint")
	await _frames(4)
	steps.append("press paint")
	_builder.select_bricks([ids[3], ids[4]])
	await _verbs.press("delete")
	await _frames(4)
	steps.append("press delete parts %d" % count.call())
	_builder.select_bricks([ids[5]])
	var dup: int = _verbs.duplicate_beside()
	_builder.clear_selection()
	steps.append("duplicate %d parts %d" % [dup, count.call()])
	await _verbs.press("undo", true)
	await _frames(4)
	steps.append("press undo parts %d" % count.call())
	await _verbs.press("redo", true)
	await _frames(4)
	steps.append("press redo parts %d" % count.call())
	steps.append("undo %s redo %s" % [_builder.undo(), _builder.redo()])
	await _settled()
	var trips: Array = _since(before)
	print("PERSON %s trips=%s colours=%s" % ["; ".join(steps), trips, _colours()])
	_check("the person's build after a refused call: nothing refused", trips[2] <= 0)
	_check("the person's build after a refused call: nothing outside an edit", trips[0] <= 0)
	_check("the person's put landed", put)


# -- opentext -------------------------------------------------------------------------


## As opentext, C made big enough (4,000 parts) that B is opened and changed
## by a session before C's read ends: what is left of B's change once C
## lands, and whether an Undo brings B back.
func _case_opentext2() -> void:
	_write_grid("editrev4_c2", 4000, 8, 14, -4000)
	var text: String = FileAccess.get_file_as_string(MODELS + "editrev4_c2.ldr")
	print("  C2's text: %d characters" % text.length())
	await _open("editrev4_a")
	var b_file: String = _file_sha("editrev4_b")
	var before: Array = _trips()
	var result: Array = []
	var go: Callable = func() -> void:
		result.append(await _bar.open_text_with_progress(text, "editrev4_c2"))
	go.call()
	await _frames(1)
	var said: Array = []
	_say_later("open_model", {"name": "editrev4_b", "discard_changes": true}, said)
	for _n: int in 900:
		if not said.is_empty():
			break
		await process_frame
	var said2: Array = []
	_say_later("edit_model", {"add": [{"part": "3001", "color": 2, "x": -40, "y": 0, "z": -40},
		{"part": "3001", "color": 2, "x": -40, "y": 3, "z": -40},
		{"part": "3001", "color": 2, "x": -36, "y": 0, "z": -40}]}, said2)
	for _n: int in 900:
		if not said2.is_empty():
			break
		await process_frame
	var b_title: String = _store.title
	var b_parts: int = _ids().size()
	var b_colours: String = _colours()
	# Landed, not refused: a refused open answers at once with its refusal (docedit5).
	var c_first: bool = not result.is_empty() and str((result[0] as Dictionary).get("error", "")).is_empty()
	var unsaved: bool = _store.has_unsaved_work()
	print("  the session's open: %s" % str(said[0] if not said.is_empty() else "(never)").left(100))
	print("  the session's edit: %s" % str(said2[0] if not said2.is_empty() else "(never)").left(100))
	print("  then: %s %d parts %s unsaved=%s, C2 landed already: %s" % [b_title, b_parts, b_colours, unsaved,
		c_first])
	for _n: int in 6000:
		if not result.is_empty():
			break
		await process_frame
	await _settled()
	var after: String = "%s %d %s" % [_store.title, _ids().size(), _colours()]
	print("OPENTEXT2 after C2 title=%s parts=%d colours=%s trips=%s told=%s" % [_store.title, _ids().size(),
		_colours(), _since(before), _status()])
	var undo_said: Array = []
	for n: int in 2:
		await _verbs.press("undo", true)
		await _frames(40)
		await _settled()
		undo_said.append("%s %d %s" % [_store.title, _ids().size(), _colours()])
	print("OPENTEXT2 undo x2: %s; B's file same: %s" % [" / ".join(undo_said), _file_sha("editrev4_b") == b_file])
	if c_first or b_title != "editrev4_b" or not b_colours.contains("c2="):
		print("  (B was not open with the session's change before C2 landed: nothing to judge)")
		return
	# Kept in view as C2's open ends (refused), or brought back by Undo (landed): the
	# Undo presses after a refusal take back the session's own step, as they should.
	var kept: bool = after.begins_with("editrev4_b ") and after.contains("c2=") \
		or " / ".join(undo_said).contains("c2=")
	_check("the session's change to B, made while C2 was read, is not lost when C2 lands (in view, or by Undo)",
		kept)
	var refused: bool = not result.is_empty() and not str((result[0] as Dictionary).get("error", "")).is_empty()
	print("  C2's open answered: %s" % str(result[0] if not result.is_empty() else "(never)").left(160))
	_check("the person's open of C2, asked over A, is refused once B is open", refused)


## The person's open of C's text (900 parts, read on a worker), B opened by a
## session and three bricks added to it while C is read.
func _case_opentext() -> void:
	var text: String = FileAccess.get_file_as_string(MODELS + "editrev4_c.ldr")
	print("  C's text: %d characters (a worker reads it from %d)" % [text.length(),
		int(ModelBar.OPENED_AT_ONCE_MOST)])
	for control: bool in [true, false]:
		await _open("editrev4_a")
		var before: Array = _trips()
		var result: Array = []
		var go: Callable = func() -> void:
			result.append(await _bar.open_text_with_progress(text, "editrev4_c"))
		go.call()
		var opened: String = ""
		var added: String = ""
		var b_parts: int = -1
		if not control:
			await _frames(1)
			var said: Array = []
			_say_later("open_model", {"name": "editrev4_b", "discard_changes": true}, said)
			for _n: int in 900:
				if not said.is_empty():
					break
				await process_frame
			opened = str(said[0] if not said.is_empty() else "(never)").left(120)
			var said2: Array = []
			if result.is_empty():
				_say_later("edit_model", {"add": [{"part": "3001", "color": 2, "x": -40, "y": 0, "z": -40},
					{"part": "3001", "color": 2, "x": -40, "y": 3, "z": -40},
					{"part": "3001", "color": 2, "x": -36, "y": 0, "z": -40}]}, said2)
				for _n: int in 900:
					if not said2.is_empty():
						break
					await process_frame
				added = str(said2[0] if not said2.is_empty() else "(never)").left(120)
				b_parts = _ids().size()
		for _n: int in 3000:
			if not result.is_empty():
				break
			await process_frame
		await _settled()
		var landed: Dictionary = result[0] if not result.is_empty() and result[0] is Dictionary else {}
		print("OPENTEXT %s c_landed_first=%s title=%s parts=%d colours=%s result=%s trips=%s" % [
			"control" if control else "B_opened", b_parts < 0 and not control, _store.title, _ids().size(),
			_colours(), str(landed).left(160), _since(before)])
		if control:
			continue
		print("  the session's open: %s" % opened)
		print("  the session's edit of B: %s (B then %d parts)" % [added, b_parts])
		print("  told: %s / last refusal: %s" % [_status(), _last_refusal().left(160)])
		if b_parts < 0:
			print("  (C landed before B's change: no wait to attack)")
			continue
		# Undo: whether B with its three bricks comes back.
		await _verbs.press("undo", true)
		await _frames(30)
		await _settled()
		print("OPENTEXT undo title=%s parts=%d colours=%s" % [_store.title, _ids().size(), _colours()])
		# What landed where: the session's three green bricks were asked of B,
		# so none may be in C. (C's open itself, asked as A was open, landing
		# over B is said by the line above, judged by hand: open_with_progress
		# refuses it, this one does not.)
		_check("the session's change asked of B is in no other model (C holds no green brick)",
			not _colours().contains("c2="))
