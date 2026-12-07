## editrev2: an independent review of docedit2 (documents step 3 after
## editrev's FIX FIRST: tickets taken before the first wait, a stale one
## refused). Runs as it is on the tree before it (nextgen) and on docedit2,
## so the two runs' lines compare.
##
##   godot --headless --path . --script src/dev/editrev2_probe.gd
##
## EDITREV2_CASES=steps,undo,submit (all by default).
##
## Each case starts a writer that changes the model after a wait on model A,
## and changes the window's model while it waits (File > Open of B, New,
## Clear, or Undo of an open); then the model there must be exactly what that
## change made, A's and B's files untouched, and the person told:
## "AWAIT <writer>/<change> intact=.. A_file=.. B_file=.. title=.. trips=..
## told=.. said=...". The tripwire's counts ([tripped, outside,
## refused_stale, probe_writes], -1 on a tree without them) are printed with
## each.
##
## steps: edit_steps over MCP on a model of 320 parts (its plan is worked out
## a slice a frame, past STEPS_PACED_FROM), B opened while it plans.
## undo: undo over MCP of the session's own recolour of 320 parts (a change
## Undo says first, a few frames before it undoes), B opened meanwhile.
## submit: submit_design over MCP, the model changed by New, Clear and Undo
## of an open as its check and parts are waited for.
extends SceneTree

const MODELS := "user://models/"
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
		print("editrev2 probe: FAILED, not finished in %d s" % int(WATCHDOG))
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
	print("TREE %s" % ["docedit2" if "document" in _world else "nextgen"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	# A: 320 bricks in 4 steps of 80. B: 40 bricks in 4 steps of 10, blue.
	# X: 12 bricks in 2 steps, yellow (the model an Undo of an open brings back).
	_write_grid("editrev2_big", 320, 4, 4, 0)
	_write_grid("editrev2_b", 40, 4, 1, 2000)
	_write_grid("editrev2_x", 12, 2, 14, 4000)
	var cases: Array = Array(OS.get_environment("EDITREV2_CASES").split(",", false))
	if cases.is_empty():
		cases = ["steps", "undo", "submit"]
	for name: String in cases:
		print("\n== %s" % name)
		await call("_case_" + name)
	print("\nTRIPS end %s" % str(_trips()))
	print("editrev2 probe: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- helpers --------------------------------------------------------------------------


## [param count] 1 x 1 bricks of colour [param colour] on a grid, in [param
## steps] steps, as someone else's .ldr in the models folder.
func _write_grid(name: String, count: int, steps: int, colour: int, x0: int) -> void:
	var lines := PackedStringArray(["0 %s" % name, "0 Name: %s.ldr" % name, "0 Author: editrev2"])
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


## The tripwire's counts: [tripped, outside, refused_stale, probe_writes], -1
## each on a tree with none.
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


## The model's own parts (no floor's), by id.
func _ids() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append(brick.id)
	out.sort()
	return out


## Every part of the world as it stands, the floor's too: part, colour,
## place, sub-model path and step, sorted, hashed.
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


## The steps each part is in, by colour: "c4:s0=80,s1=80,..." so a step edit
## shows whichever model it landed in.
func _steps_said() -> String:
	var by: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var key: String = "c%d:s%d" % [brick.color_code, brick.step]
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


## The models folder's [param name] opened as File > Open opens it.
func _open(name: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	_store.open(_path(name))
	await _settled()
	await _frames(10)
	print("  opened %s (%d parts, steps %s)" % [name, _ids().size(), _steps_said()])


## What each change of the window's model leaves, made fresh: [sig, parts, title].
func _expected(change: String, b: String) -> Array:
	match change:
		"open":
			_main.call("clear_model")
			await _frames(4)
			_dismiss()
			_store.open(_path(b))
			await _settled()
			await _frames(30)
		"new", "clear":
			_main.call("clear_model")
			await _frames(4)
			_dismiss()
			_store.open(_path("editrev2_x"))
			await _settled()
			await _frames(4)
			if change == "new":
				await _bar._start_new()
			else:
				_main.call("clear_model")
			await _frames(30)
		"reopen":
			_main.call("clear_model")
			await _frames(4)
			_store.open(_path("editrev2_x"))
			await _settled()
			await _frames(30)
	return [_sig(), _ids().size(), str(_store.title)]


## The change made to the window's model while a writer waits.
func _change(change: String, b: String) -> Variant:
	match change:
		"open":
			# EDITREV2_SAVE=1: as File > Open opens a saved model once asked
			# (ModelBar._on_pick), so the next Save writes its file.
			if OS.get_environment("EDITREV2_SAVE") == "1":
				return await _bar.open_with_progress(_path(b))
			return _store.open(_path(b))
		"new":
			await _bar._start_new()
			return 0
		"clear":
			_main.call("clear_model")
			return 0
		"reopen":
			return await _bar.reopen()
	return -1


## [param writer] started on A ([param a]), the window's model changed by
## [param change] ([param wait] frames in, or as A's parts first change for
## -1), then what is there checked against what that change makes fresh, and
## A's, B's and X's files against their bytes before.
func _attack(writer: String, change: String, a: String, b: String, start: Callable, wait: int = 1,
		setup: Callable = Callable()) -> void:
	print("\n-- %s/%s (wait %d)" % [writer, change, wait])
	var keeps_was: bool = _store.keeps
	var want: Array = await _expected(change, b)
	if change == "reopen":
		# X open, then A opened over it (kept, so Undo of the open has X).
		_store.keeps = true
		_dismiss()
		_store.open(_path(a))
		await _settled()
		await _frames(10)
		print("  opened %s over X (%d parts), Undo would: %s" % [a, _ids().size(), _store.reopen_words()])
	else:
		await _open(a)
	if setup.is_valid():
		print("  setup: %s" % str(await setup.call()).left(160))
		await _frames(10)
	var a_file: String = _file_sha(a)
	var b_file: String = _file_sha(b)
	var x_file: String = _file_sha("editrev2_x")
	var trips_before: Array = _trips()
	var status_before: String = (_bar.get("_status") as Label).text
	var done: Array = []
	var go: Callable = func() -> void:
		var said: Variant = await start.call()
		done.append(said)
	var parts_was: int = _ids().size()
	var changed: Variant = null
	if wait <= -10:
		# The change asked for first (File > Open's own frames before it
		# clears: ModelBar.open_with_progress), the writer -wait-10 frames
		# after it was asked: what a person's open and a session's call
		# arriving together look like.
		var changing: Array = []
		var change_go: Callable = func() -> void:
			changing.append(await _bar.open_with_progress(_path(b)))
		change_go.call()
		await _frames(-wait - 10)
		go.call()
		for _n: int in 3000:
			if not changing.is_empty():
				break
			await process_frame
		changed = changing[0] if not changing.is_empty() else "(never ended)"
	else:
		go.call()
		if wait >= 0:
			await _frames(wait)
		else:
			for _n: int in 3000:
				if _ids().size() != parts_was or not done.is_empty():
					break
				await process_frame
	var finished_first: bool = not done.is_empty()
	if wait > -10:
		changed = await _change(change, b)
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
	var status: String = (_bar.get("_status") as Label).text
	var intact: bool = _sig() == str(want[0])
	print(("AWAIT %s/%s intact=%s parts=%d/%d title=%s/%s A_file=%s B_file=%s X_file=%s change=%s "
		+ "finished_first=%s trips=%s steps=%s") % [writer, change, intact, _ids().size(), int(want[1]),
			_store.title, want[2], a_file == _file_sha(a), b_file == _file_sha(b),
			x_file == _file_sha("editrev2_x"), str(changed), finished_first, trips, _steps_said()])
	print("  said: %s" % str(done[0] if not done.is_empty() else "(never ended)").left(300))
	print("  status: %s%s" % [status.left(200), " (unchanged)" if status == status_before else ""])
	print("  last refusal: %s" % _last_refusal().left(200))
	_check("%s/%s: the model is what the %s made, nothing of A's writer in it" % [writer, change, change],
		intact and str(_store.title) == str(want[2]))
	if OS.get_environment("EDITREV2_SAVE") == "1" and change == "open":
		# The person's next Save: which file it writes, and whether its bytes
		# are what the file held.
		var answer: Array = []
		_saved_into(answer)
		for _n: int in 3000:
			if not answer.is_empty():
				break
			await process_frame
		await _frames(4)
		print("SAVED %s/%s saved=%s into=%s A_same=%s B_same=%s X_same=%s steps=%s status=%s" % [writer,
			change, str(answer), str(_store.get("_known_path")).get_file(), a_file == _file_sha(a),
			b_file == _file_sha(b), x_file == _file_sha("editrev2_x"), _steps_said(),
			(_bar.get("_status") as Label).text.left(120)])
		var dialog: Variant = _bar.get("_taken_dialog")
		if dialog is Window and (dialog as Window).visible:
			(dialog as Window).hide()
	_store.keeps = keeps_was


func _saved_into(answer: Array) -> void:
	answer.append(await _bar._on_save())


# -- steps ----------------------------------------------------------------------------


func _case_steps() -> void:
	# edit_steps planned a slice a frame (320 parts), B opened as it plans.
	var later: Callable = func() -> String:
		FramePace.slice_us_for_probe = 1
		var said: String = await _say("edit_steps", {"op": "later", "step": 1})
		FramePace.slice_us_for_probe = 0
		return said
	for wait: int in [1, 4]:
		await _attack("mcp_edit_steps_later", "open", "editrev2_big", "editrev2_b", later, wait)
	# File > Open asked first, the session's call arriving 0 or 2 frames after.
	for wait: int in [-10, -12]:
		await _attack("mcp_edit_steps_later_openfirst", "open", "editrev2_big", "editrev2_b", later, wait)
	var to: Callable = func() -> String:
		FramePace.slice_us_for_probe = 1
		var said: String = await _say("edit_steps", {"op": "to", "bricks": _ids().slice(0, 4), "step": 3})
		FramePace.slice_us_for_probe = 0
		return said
	await _attack("mcp_edit_steps_to", "open", "editrev2_big", "editrev2_b", to, 1)
	# The control: the same call with nothing opened lands in A.
	await _open("editrev2_big")
	FramePace.slice_us_for_probe = 1
	var alone: String = await _say("edit_steps", {"op": "later", "step": 1})
	FramePace.slice_us_for_probe = 0
	await _frames(10)
	print("CONTROL edit_steps later alone: steps %s said=%s" % [_steps_said(), alone.left(160)])


# -- undo -----------------------------------------------------------------------------


func _case_undo() -> void:
	# The session's own recolour of all 320 parts, then its undo; B opened
	# in the frames Undo says itself first (EditVerbs._say_first).
	var undo: Callable = func() -> String:
		return await _say("undo", {})
	var recolour: Callable = func() -> String:
		var made: String = await _say("edit_model", {"recolor": [{"bricks": _ids(), "color": 2}]})
		return "recoloured: %s (steps %s, history %d, next change %d parts)" % [made.left(100),
			_steps_said(), _builder.history_depth(), _builder.next_change_size()]
	for wait: int in [1, 2]:
		await _attack("mcp_undo_big", "open", "editrev2_big", "editrev2_b", undo, wait, recolour)
	# Undo of an open the person made: keeps on, so B's open can be undone.
	var keeps_was: bool = _store.keeps
	_store.keeps = true
	for wait: int in [0, 1, 2]:
		await _attack("mcp_undo_big_kept", "open", "editrev2_big", "editrev2_b", undo, wait, recolour)
	# File > Open asked first (its own frames before it clears), the session's
	# undo arriving 0, 1 or 2 frames after.
	for wait: int in [-10, -11, -12]:
		await _attack("mcp_undo_big_kept_openfirst", "open", "editrev2_big", "editrev2_b", undo, wait, recolour)
	_store.keeps = keeps_was


# -- move -----------------------------------------------------------------------------


## kinefuncs' gear train (a 24 and an 8 on axles) built beside n4's bridge.
const TRAIN := {"add": [
	{"part": "3035", "color": 72, "x": 14, "y": 0, "z": 0},
	{"part": "3008", "color": 71, "x": 14, "y": 1, "z": 0},
	{"part": "3008", "color": 71, "x": 14, "y": 1, "z": 3},
	{"part": "3702", "color": 0, "x": 14, "y": 4, "z": 0},
	{"part": "3702", "color": 0, "x": 14, "y": 4, "z": 3},
	{"part": "3705", "color": 0, "axis": "z", "x": 16, "y": 5.75, "z": 2},
	{"part": "3705", "color": 0, "axis": "z", "x": 18, "y": 5.75, "z": 2},
	{"part": "3648", "color": 72, "axis": "z", "x": 16, "y": 5.75, "z": 2},
	{"part": "3647", "color": 72, "axis": "z", "x": 18, "y": 5.75, "z": 2}],
	"assemblies": [{"name": "gear train", "x_from": 13, "x_to": 23, "z_from": -1, "z_to": 5}]}


func _part(stem: String) -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id.to_lower().trim_suffix(".dat").get_file().begins_with(stem):
			return brick.id
	return -1


func _case_move() -> void:
	# A: the bridge and the gear train, saved; B: the same file under another
	# name (so B's part numbers name the same parts as A's).
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://src/dev/fixtures/n4_bridge.ldr"),
		_path("editrev2_gear"))
	await _open("editrev2_gear")
	var built: String = await _say("edit_model", TRAIN)
	await _frames(10)
	# The model's text as the store writes it, as both files.
	var text: String = str(_store.call("to_text", "editrev2_gear", true))
	var saved: bool = not text.is_empty()
	for name: String in ["editrev2_gear", "editrev2_gear2"]:
		var file: FileAccess = FileAccess.open(MODELS + name + ".ldr", FileAccess.WRITE)
		file.store_string(text)
		file.close()
	print("  gear train: %s; saved %s; the 24 is #%d" % [built.get_slice("\n", 0).left(80), saved, _part("3648")])
	# The control: move_part with nothing opened turns A's 24.
	await _open("editrev2_gear")
	var sig_was: String = _sig()
	var alone: String = await _say("move_part", {"part": "#%d" % _part("3648"), "degrees": 30})
	await _frames(10)
	print("CONTROL move_part alone: moved=%s said=%s" % [_sig() != sig_was, alone.get_slice("\n", 0).left(140)])
	var turn: Callable = func() -> String:
		return await _say("move_part", {"part": "#%d" % _part("3648"), "degrees": 30})
	for wait: int in [1, 3, -10, -12]:
		await _attack("mcp_move_part", "open", "editrev2_gear", "editrev2_gear2", turn, wait)


# -- submit ---------------------------------------------------------------------------


func _case_submit() -> void:
	var submit: Callable = func() -> String:
		FramePace.slice_us_for_probe = 1
		var wall: Array = []
		for course: int in 4:
			for n: int in 6:
				wall.append({"part": "3010", "color": 0,
					"x": 4 * n + (2 if course % 2 else 0) + 60, "y": 3 * course, "z": 60, "rot": 0})
		var said: String = await _say("submit_design", {"name": "A wall", "description": "a black wall",
			"bricks": wall})
		FramePace.slice_us_for_probe = 0
		return said
	for change: String in ["open", "new", "clear", "reopen"]:
		await _attack("mcp_submit_design_early", change, "editrev2_b", "editrev2_x", submit, 2)
		await _attack("mcp_submit_design_landing", change, "editrev2_b", "editrev2_x", submit, -1)
