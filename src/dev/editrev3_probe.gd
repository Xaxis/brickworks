## editrev3: the third independent review of documents step 3 (docedit3: the
## ticket read from the acting context, Builder.intent, never threaded by
## hand). Runs as it is on the tree before it (nextgen) and on docedit3, so
## the two runs' lines compare.
##
##   godot --headless --path . --script src/dev/editrev3_probe.gd
##
## EDITREV3_CASES=tools2,tools3,restore,panel by default (the suite's, since
## docedit4 carries the call's intent: each must refuse); tools and bytes2 by
## name.
##
## tools: the Assistant's tools a session calls over MCP that wait and then
## write with whose they are carried as a NAME, not an intent (use_tool hands
## _run_tool the call's actor string; _tool_answer's branches pass it on):
## add_minifig, edit_model (an add away from A's parts; a recolour with B a
## copy of A), place_technique. Each is started on A, and B is opened
## (ModelStore.open) 0-3 frames in; then B must be B as freshly opened, A's
## and B's files untouched: "AWAIT <writer>/<wait> intact=.. ...".
##
## bytes2: families editrev's bytes case did not cover, each saved with the
## model bar's Save and its SHA-256 printed beside the world's signature:
## the find bar's own Replace (FindReplaceBar.replace_now), the person's step
## edit (Shell.change_steps, as the timeline's Step later), Simple's tray
## (a part dropped from the tray as a finger lets go, SimpleLayer).
extends SceneTree

const MODELS := "user://models/"
const FIX := "res://src/dev/fixtures/"
const WATCHDOG := 2400.0

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _assistant: Assistant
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
		print("editrev3 probe: FAILED, not finished in %d s" % int(WATCHDOG))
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
	_assistant = _main.get("_assistant")
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	print("TREE %s" % ["docedit3" if "document" in _world else "nextgen"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	# A: 40 red 1 x 1 bricks in two rows; B: 40 blue ones far off; A2: A's
	# own file under another name (B's part numbers name A's parts).
	_write_grid("editrev3_a", 40, 4, 4, 0)
	_write_grid("editrev3_b", 40, 4, 1, 2000)
	DirAccess.copy_absolute(_path("editrev3_a"), _path("editrev3_a2"))
	_put_fixture("swapfind_car.mpd", "editrev3_car.ldr")
	var cases: Array = Array(OS.get_environment("EDITREV3_CASES").split(",", false))
	# The suite's: every F1 attack made once the call is at work on A, which must
	# all refuse (docedit4). tools (ungated) and bytes2 (SHA-256 to compare by
	# hand) by name.
	if cases.is_empty():
		cases = ["tools2", "tools3", "restore", "panel"]
	for name: String in cases:
		print("\n== %s" % name)
		await call("_case_" + name)
	print("\nTRIPS end %s" % str(_trips()))
	print("editrev3 probe: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- helpers --------------------------------------------------------------------------


func _write_grid(name: String, count: int, steps: int, colour: int, x0: int) -> void:
	var lines := PackedStringArray(["0 %s" % name, "0 Name: %s.ldr" % name, "0 Author: editrev3"])
	var per: int = ceili(float(count) / steps)
	for n: int in count:
		lines.append("1 %d %d 0 %d 1 0 0 0 1 0 0 0 1 3005.dat" % [colour, x0 + (n % 20) * 40, (n / 20) * 40])
		if (n + 1) % per == 0 and n + 1 < count:
			lines.append("0 STEP")
	lines.append("")
	var file: FileAccess = FileAccess.open(MODELS + name + ".ldr", FileAccess.WRITE)
	file.store_string("\r\n".join(lines))
	file.close()


func _put_fixture(from: String, to: String) -> void:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(FIX + from)
	var file: FileAccess = FileAccess.open(MODELS + to, FileAccess.WRITE)
	file.store_buffer(bytes)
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


## Every part of the world, the floor's too: part, colour, place, path, step; hashed.
func _sig() -> String:
	var lines := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		var o: Vector3 = brick.transform.origin.snapped(Vector3.ONE * 0.01)
		var b: Basis = brick.transform.basis
		lines.append("%s|%d|%s|%s|%s|%s|%s|%s" % [brick.part_id, brick.color_code, o,
			b.x.snapped(Vector3.ONE * 0.001), b.y.snapped(Vector3.ONE * 0.001), b.z.snapped(Vector3.ONE * 0.001),
			Assemblies.path_of(brick), str(brick.step)])
	lines.sort()
	return _sha("\n".join(lines).to_utf8_buffer()).left(16)


## Parts by colour: "c1=40,c4=2" so a landing shows whichever model it went to.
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
	print("  opened %s (%d parts, %s)" % [name, _ids().size(), _colours()])


# -- tools ----------------------------------------------------------------------------


## [param start] (a session's call) begun on A, B opened [param wait] frames
## in (ModelStore.open, as File > Open opens it); then B against B as freshly
## opened, and both files against their bytes before.
func _attack(writer: String, a: String, b: String, start: Callable, wait: int, gate: bool = false,
		change: String = "open") -> void:
	print("\n-- %s (B %s %d frames in%s)" % [writer, change, wait,
		", after the call began on A (CommandSocket._at_work)" if gate else ""])
	if change == "open":
		await _open(b)
		await _frames(20)
	elif change == "restore":
		# What a restore of the autosave the case left brings back.
		_main.call("clear_model")
		await _frames(4)
		_dismiss()
		_store.restore()
		await _settled()
		await _frames(20)
	else:
		_main.call("clear_model")
		await _frames(20)
	var b_sig: String = _sig()
	var b_ids: int = _ids().size()
	var b_title: String = str(_store.title)
	await _open(a)
	var a_file: String = _file_sha(a)
	var b_file: String = _file_sha(b)
	var trips_before: Array = _trips()
	var done: Array = []
	var go: Callable = func() -> void:
		var said: Variant = await start.call()
		done.append(said)
	go.call()
	var gated: int = -1
	if gate:
		# The call's own stretch in CommandSocket._run: _at_work goes up in
		# the same stretch as _by begins its intent on the model open then (A).
		for n: int in 600:
			if int(_socket.get("_at_work")) > 0 or not done.is_empty():
				gated = n
				break
			await process_frame
		print("  the call at work on A after %d frames (parts %d, %s)" % [gated, _ids().size(), _store.title])
	await _frames(wait)
	var finished_first: bool = not done.is_empty()
	var opened: int = _store.open(MODELS + b + ".ldr") if change == "open" else 0
	if change == "clear":
		_main.call("clear_model")
	elif change == "new":
		await _bar._start_new()
	elif change == "restore":
		_dismiss()
		opened = _store.restore()
	for _n: int in 3000:
		if not done.is_empty():
			break
		await process_frame
	await _settled()
	await _frames(30)
	var trips_after: Array = _trips()
	var trips: Array = []
	for n: int in trips_after.size():
		trips.append(trips_after[n] - trips_before[n] if trips_after[n] >= 0 else -1)
	var intact: bool = _sig() == b_sig
	print(("AWAIT %s/%d intact=%s parts=%d/%d colours=%s title=%s/%s A_file=%s B_file=%s opened=%d "
		+ "finished_first=%s trips=%s") % [writer, wait, intact, _ids().size(), b_ids, _colours(),
			_store.title, b_title, a_file == _file_sha(a), b_file == _file_sha(b), opened, finished_first, trips])
	print("  said: %s" % str(done[0] if not done.is_empty() else "(never ended)").left(300))
	print("  last refusal: %s" % _last_refusal().left(200))
	if finished_first:
		print("  (the call ended before B was opened: no wait to attack at this frame)")
		return
	_check("%s/%d: B is B as opened, nothing of A's call in it" % [writer, wait], intact)
	if OS.get_environment("EDITREV3_SAVE") == "1" and change == "open":
		# The person's next Save: which file it writes, and its bytes.
		var answer: Array = []
		_saved_into(answer)
		for _n: int in 3000:
			if not answer.is_empty():
				break
			await process_frame
		await _frames(4)
		var text: String = FileAccess.get_file_as_string(MODELS + b + ".ldr")
		print("SAVED %s/%d saved=%s into=%s A_same=%s B_same=%s B_lines_colour14=%d B_lines_colour2=%d status=%s" % [
			writer, wait, str(answer), str(_store.get("_known_path")).get_file(), a_file == _file_sha(a),
			b_file == _file_sha(b), text.count("\n1 14 "), text.count("\n1 2 "),
			(_bar.get("_status") as Label).text.left(100)])
		var dialog: Variant = _bar.get("_taken_dialog")
		if dialog is Window and (dialog as Window).visible:
			(dialog as Window).hide()


## The same call on A alone: how many frames it takes, and what it changes.
func _control(writer: String, a: String, start: Callable) -> void:
	await _open(a)
	var sig_was: String = _sig()
	var parts_was: int = _ids().size()
	var frames: Array = [0]
	var counting: Array = [true]
	var count: Callable = func() -> void:
		while counting[0]:
			await process_frame
			frames[0] += 1
	count.call()
	var said: Variant = await start.call()
	counting[0] = false
	await _settled()
	print("CONTROL %s alone: frames=%d changed=%s parts %d -> %d colours=%s said=%s" % [writer, frames[0],
		_sig() != sig_was, parts_was, _ids().size(), _colours(), str(said).left(160)])


func _case_tools() -> void:
	var figure: Callable = func() -> String:
		return await _say("add_minifig", {"name": "Pilot", "x": -20, "z": -20, "torso": "plain",
			"colors": {"torso": 4, "legs": 1}})
	var add_far: Callable = func() -> String:
		return await _say("edit_model", {"add": [
			{"part": "3001", "color": 14, "x": -40, "y": 0, "z": -40},
			{"part": "3001", "color": 14, "x": -40, "y": 3, "z": -40},
			{"part": "3001", "color": 14, "x": -36, "y": 0, "z": -40}]})
	var recolour: Callable = func() -> String:
		return await _say("edit_model", {"recolor": [{"bricks": _ids().slice(0, 10), "color": 2}]})
	var worked: Callable = func() -> String:
		return await _say("place_technique", {"id": "posed minifigure", "x": -30, "z": -30})
	# Each control first: what the call does alone, and over how many frames.
	await _control("add_minifig", "editrev3_a", figure)
	await _control("edit_model_add", "editrev3_a", add_far)
	await _control("edit_model_recolour", "editrev3_a", recolour)
	await _control("place_technique_worked", "editrev3_a", worked)
	for wait: int in [0, 1, 3]:
		await _attack("mcp_add_minifig", "editrev3_a", "editrev3_b", figure, wait)
	for wait: int in [0, 1, 3]:
		await _attack("mcp_edit_model_add_far", "editrev3_a", "editrev3_b", add_far, wait)
	for wait: int in [0, 1, 3]:
		await _attack("mcp_edit_model_recolour_copy", "editrev3_a", "editrev3_a2", recolour, wait)
	for wait: int in [0, 1, 3]:
		await _attack("mcp_place_technique", "editrev3_a", "editrev3_b", worked, wait)


## The same writers, B opened (or the model cleared) only once the call is at
## work on A: its intent begun there (CommandSocket._run: _at_work and _by in
## one stretch). submit_design, which carries its intent (use_tool), is the
## control that the gate is past the intent's start.
func _case_tools2() -> void:
	var add_far: Callable = func() -> String:
		return await _say("edit_model", {"add": [
			{"part": "3001", "color": 14, "x": -40, "y": 0, "z": -40},
			{"part": "3001", "color": 14, "x": -40, "y": 3, "z": -40},
			{"part": "3001", "color": 14, "x": -36, "y": 0, "z": -40}]})
	var recolour: Callable = func() -> String:
		return await _say("edit_model", {"recolor": [{"bricks": _ids().slice(0, 10), "color": 2}]})
	var worked: Callable = func() -> String:
		return await _say("place_technique", {"id": "posed minifigure", "x": -30, "z": -30})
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
	for wait: int in [0, 2]:
		await _attack("gated_submit_design", "editrev3_a", "editrev3_b", submit, wait, true)
	for wait: int in [0, 2]:
		await _attack("gated_edit_model_add_far", "editrev3_a", "editrev3_b", add_far, wait, true)
	for wait: int in [0, 2]:
		await _attack("gated_edit_model_recolour_copy", "editrev3_a", "editrev3_a2", recolour, wait, true)
	for wait: int in [0, 2, 6]:
		await _attack("gated_place_technique", "editrev3_a", "editrev3_b", worked, wait, true)
	await _attack("gated_edit_model_add_far_clear", "editrev3_a", "editrev3_b", add_far, 1, true, "clear")
	await _attack("gated_place_technique_clear", "editrev3_a", "editrev3_b", worked, 2, true, "clear")


## The landing saved (EDITREV3_SAVE=1 is set by the case): B opened as File >
## Open opens it, the call landing there, then the person's Save; and New
## made while the call waits.
func _case_tools3() -> void:
	OS.set_environment("EDITREV3_SAVE", "1")
	var add_far: Callable = func() -> String:
		return await _say("edit_model", {"add": [
			{"part": "3001", "color": 14, "x": -40, "y": 0, "z": -40},
			{"part": "3001", "color": 14, "x": -40, "y": 3, "z": -40},
			{"part": "3001", "color": 14, "x": -36, "y": 0, "z": -40}]})
	var recolour: Callable = func() -> String:
		return await _say("edit_model", {"recolor": [{"bricks": _ids().slice(0, 10), "color": 2}]})
	await _attack("saved_edit_model_add_far", "editrev3_a", "editrev3_b", add_far, 1, true)
	await _attack("saved_edit_model_recolour_copy", "editrev3_a", "editrev3_a2", recolour, 1, true)
	OS.set_environment("EDITREV3_SAVE", "0")
	await _attack("gated_edit_model_add_far_new", "editrev3_a", "editrev3_b", add_far, 1, true, "new")


# -- bytes2 ---------------------------------------------------------------------------


func _save() -> Array:
	var answer: Array = []
	_saved_into(answer)
	for _n: int in 3000:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	return [not answer.is_empty() and bool(answer[0]), (_bar.get("_status") as Label).text]


func _saved_into(answer: Array) -> void:
	answer.append(await _bar._on_save())


func _family(name: String, act: Callable) -> void:
	var said: Variant = await act.call()
	await _settled()
	var saved: Array = await _save()
	var path: String = str(_store.get("_known_path"))
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	print("SHA %s %s parts=%d sig=%s saved=%s file=%s said=%s" % [name, _sha(bytes), _ids().size(), _sig(),
		str(saved[0]), path.get_file(), str(said).get_slice("\n", 0).left(120)])


func _select_colour(option: OptionButton, code: int) -> bool:
	for n: int in option.item_count:
		if option.get_item_metadata(n) == code:
			option.select(n)
			return true
	return false


func _case_bytes2() -> void:
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	var said: String = await _say("open_model", {"name": "editrev3_car", "discard_changes": true})
	await _settled()
	print("  opened the car: %s (%d parts)" % [said.get_slice("\n", 0).left(100), _ids().size()])
	await _family("car_open", func() -> String: return "")
	var ids: Array = _ids()
	var part_one: String = _world.get_brick(ids[0]).part_id
	await _family("findbar", func() -> String:
		_main.call("_find_replace")
		await _frames(4)
		var bar: Node = _main.get("_find_replace_made")
		(bar.get("_find_part") as LineEdit).text = part_one.trim_suffix(".dat")
		var picked: bool = _select_colour(bar.get("_into_colour") as OptionButton, 14)
		bar.call("refresh")
		await _frames(30)
		var done: Variant = await bar.call("replace_now")
		bar.set("visible", false)
		return "find %s into yellow (picked %s): %s" % [part_one, picked, str(done).left(100)])
	await _family("steps_person", func() -> String:
		var shell: Shell = _main.get("_shell")
		var steps: StepsBar = _main.get("_steps")
		var now: Array = _ids()
		_builder.select_bricks([now[3], now[4]])
		var at: Instructions.Step = steps.current_step()
		var one: String = shell.change_steps("later", Array(_builder.selection.keys()), at, false)
		var two: String = shell.change_steps("new", Array(_builder.selection.keys()), at, false)
		_builder.clear_selection()
		return "later: %s / new: %s" % [one.left(60), two.left(60)])
	await _family("tray", func() -> String:
		if not bool(_main.call("use_controls", &"simple")):
			return "no Simple"
		await _frames(10)
		var simple: Node = _main.get("_simple")
		var camera: Camera3D = _main.get("_camera")
		var laid: int = 0
		for n: int in 3:
			var point := Vector3(-400.0 - n * 80.0, 0.0, -400.0)
			var aim: Vector2 = camera.unproject_position(point)
			var lift: float = float(simple.call("p", float(simple.get("lift_points"))))
			var before: int = _world.brick_count()
			simple.call("_take", "3004")
			await _frames(2)
			simple.call("_drop_from_tray", aim, aim + Vector2(0.0, lift))
			await _frames(6)
			if _world.brick_count() > before:
				laid += 1
		_main.call("use_controls", &"full")
		await _frames(6)
		return "tray put %d of 3" % laid)


## A restore of the autosave (ModelStore.restore, as a start brings the work
## back) made while a writer waits: the autosave left by B with one brick
## painted yellow, then A opened with autosaving off so it stays B's.
func _case_restore() -> void:
	_store.keeps = true
	await _open("editrev3_b")
	var ids: Array = _ids()
	_builder.paint_brick(int(ids[0]), 14)
	var landed: bool = false
	for _n: int in 1200:
		await process_frame
		if FileAccess.file_exists(ModelStore.autosave()) \
				and FileAccess.get_file_as_string(ModelStore.autosave()).contains("\n1 14 "):
			landed = true
			break
	await _settled()
	_store.keeps = false
	print("  B's autosave with a yellow brick landed: %s" % landed)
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
	await _attack("restore_submit_design", "editrev3_a", "editrev3_b", submit, 1, true, "restore")
	await _attack("restore_edit_model_add_far", "editrev3_a", "editrev3_b", add_far, 1, true, "restore")


# -- panel ----------------------------------------------------------------------------


## A stand-in for the Messages API (savereview5_attack's): each POST answered
## with the next reply written here, and "Done." once they run out.
class _Api extends Node:
	var replies: Array = []
	var asked: int = 0
	var port: int = 0
	var _server := TCPServer.new()
	var _peers: Array = []

	func _init() -> void:
		for wanted: int in range(14250, 14259):
			if _server.listen(wanted, "127.0.0.1") == OK:
				port = wanted
				return

	func _process(_delta: float) -> void:
		while _server.is_connection_available():
			_peers.append([_server.take_connection(), PackedByteArray()])
		for held: Array in _peers.duplicate():
			var peer: StreamPeerTCP = held[0]
			peer.poll()
			if peer.get_available_bytes() > 0:
				held[1] = (held[1] as PackedByteArray) \
					+ (peer.get_data(peer.get_available_bytes())[1] as PackedByteArray)
			var got: PackedByteArray = held[1]
			var text: String = got.get_string_from_utf8()
			var cut: int = text.find("\r\n\r\n")
			if cut < 0:
				continue
			var length: RegExMatch = RegEx.create_from_string("(?i)content-length: *(\\d+)") \
				.search(text.left(cut))
			if length != null and got.size() < cut + 4 + int(length.get_string(1)):
				continue
			asked += 1
			var reply: Dictionary = replies.pop_front() if not replies.is_empty() \
				else {"content": [{"type": "text", "text": "Done."}], "stop_reason": "end_turn"}
			var bytes: PackedByteArray = JSON.stringify(reply).to_utf8_buffer()
			peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n"
				+ "Content-Length: %d\r\nConnection: close\r\n\r\n" % bytes.size()).to_utf8_buffer())
			peer.put_data(bytes)
			peer.disconnect_from_host()
			_peers.erase(held)

	func _exit_tree() -> void:
		_server.stop()


## The person's own design run in the Assistant panel, its reply an
## edit_model of three bricks away from A's parts: B opened [param wait]
## frames after the reply was answered, while the run's edit is checked.
func _case_panel() -> void:
	var account: Account = _main.get("_account")
	for _n: int in 600:
		if account == null or account.state != Account.State.CHECKING:
			break
		await process_frame
	Assistant.brickbench = false
	var api := _Api.new()
	root.add_child(api)
	_assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % api.port
	_assistant.stream_replies = false
	OwnKey._this_visit = "sk-ant-probe-editrev3-0000000000000000000000000000000000"
	var ended: Array = []
	_assistant.finished.connect(func(ok: bool, summary: String) -> void: ended.append([ok, summary]))
	var chat: Node = _main.get("_chat")
	for wait: int in [1, 3, 6]:
		print("\n-- panel_edit_model (B opened %d frames after the reply)" % wait)
		await _open("editrev3_b")
		await _frames(20)
		var b_sig: String = _sig()
		await _open("editrev3_a")
		_main.set("_sample_untouched", false)
		_assistant.forget_built()
		_assistant.forget_conversation()
		ended.clear()
		api.replies = [{"content": [{"type": "tool_use", "id": "toolu_probe_er3_%d" % wait, "name": "edit_model",
			"input": {"add": [{"part": "3001", "color": 14, "x": -40, "y": 0, "z": -40},
				{"part": "3001", "color": 14, "x": -40, "y": 3, "z": -40},
				{"part": "3001", "color": 14, "x": -36, "y": 0, "z": -40}]}}], "stop_reason": "tool_use"}]
		var asked_was: int = api.asked
		var trips_before: Array = _trips()
		(chat.get("_input") as TextEdit).text = "three yellow bricks off to the side"
		(chat.get("_sketch_first") as CheckBox).button_pressed = false
		chat.call("_on_send")
		var began: bool = _assistant.is_busy()
		for _n: int in 1200:
			if api.asked > asked_was:
				break
			await process_frame
		await _frames(wait)
		var a_parts: int = _ids().size()
		_store.open(MODELS + "editrev3_b.ldr")
		for _n: int in 1800:
			if not ended.is_empty() and not _assistant.is_busy():
				break
			await process_frame
		await _settled()
		await _frames(30)
		var trips_after: Array = _trips()
		var trips: Array = []
		for n: int in trips_after.size():
			trips.append(trips_after[n] - trips_before[n] if trips_after[n] >= 0 else -1)
		var intact: bool = _sig() == b_sig
		print("AWAIT panel_edit_model/%d began=%s asked=%d A_parts_at_open=%d intact=%s parts=%d colours=%s title=%s trips=%s ended=%s"
			% [wait, began, api.asked - asked_was, a_parts, intact, _ids().size(), _colours(), _store.title, trips,
				str(ended).left(160)])
		_check("panel_edit_model/%d: B is B as opened, nothing of A's run in it" % wait, intact)
