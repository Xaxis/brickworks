## editrev: an independent review of docedit (documents step 3, every model
## write through ModelDocument.edit). Runs as it is on the tree before it
## (nextgen) and on docedit, so the two runs' lines compare.
##
##   godot --headless --path . --script src/dev/editrev_probe.gd
##
## EDITREV_CASES=bytes,await (both by default).
##
## bytes: two someone-else's files (fixtures swapfind_car.mpd and
## rareswap_kept.mpd: sub-models placed twice, a mirror, comments, author
## lines) opened from the models folder and edited family by family, each
## family saved with the model bar's Save to the file it was opened from and
## its SHA-256 printed ("SHA <family> <hex> parts=N sig=..."), the world's
## own signature beside it (every part, colour, place, path and step), so two
## trees agreeing on a save that did nothing still show it.
##
## await: a writer that changes the model after a wait is started on model A,
## and model B is opened (File > Open, ModelStore.open) while it waits; then
## B must be exactly B as freshly opened, and A's and B's files untouched:
## "AWAIT <writer> B_intact=.. A_file=.. B_file=.. trips=.. said=...".
## The tripwire's counts (ModelDocument.tripped..., -1 on a tree without it)
## are printed after each.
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
var _verbs: EditVerbs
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
		print("editrev probe: FAILED, not finished in %d s" % int(WATCHDOG))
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
	_verbs = _main.get("_verbs")
	_assistant = _main.get("_assistant")
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	print("TREE %s" % ["docedit" if "document" in _world else "nextgen"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	_put_fixture("swapfind_car.mpd", "editrev_car.ldr")
	_put_fixture("rareswap_kept.mpd", "editrev_rare.ldr")
	var cases: Array = Array(OS.get_environment("EDITREV_CASES").split(",", false))
	if cases.is_empty():
		cases = ["bytes", "await"]
	for name: String in cases:
		print("\n== %s" % name)
		await call("_case_" + name)
	print("\nTRIPS end %s" % str(_trips()))
	print("editrev probe: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- helpers --------------------------------------------------------------------------


func _put_fixture(from: String, to: String) -> void:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(FIX + from)
	var file: FileAccess = FileAccess.open(MODELS + to, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


## The tripwire's counts: [tripped, outside, stale, probe_writes], -1 each
## on a tree with none.
func _trips() -> Array:
	var script: Script = load("res://src/parts/model_document.gd")
	var out: Array = []
	for name: String in ["tripped", "tripped_outside", "tripped_stale", "probe_writes"]:
		var value: Variant = script.get(name)
		out.append(int(value) if value != null else -1)
	return out


static func _sha(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish().hex_encode()


func _file_sha(name: String) -> String:
	return _sha(FileAccess.get_file_as_bytes(MODELS + name)).left(16)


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
			text += str(block.get("text", ""))
	var lines: PackedStringArray = text.split("\n")
	while lines.size() > 1 and (lines[0].begins_with("Tab ") or lines[0].begins_with("Careful")):
		lines.remove_at(0)
	return "\n".join(lines)


func _dismiss() -> void:
	var offer: Variant = _main.get("_reload_offer")
	if offer != null:
		offer.call("dismiss")


## The models folder's [param name] opened as open_model opens it.
func _open(name: String) -> String:
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	var said: String = await _say("open_model", {"name": name, "discard_changes": true})
	await _settled()
	print("  opened %s: %s (%d parts)" % [name, said.get_slice("\n", 0).left(100), _ids().size()])
	return said


func _save() -> Array:
	var answer: Array = []
	_saved_into(answer)
	for _n: int in 3000:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	var said: String = (_bar.get("_status") as Label).text
	return [not answer.is_empty() and bool(answer[0]), said]


func _saved_into(answer: Array) -> void:
	answer.append(await _bar._on_save())


## [param act] run (awaited), the model saved, and the saved file's SHA-256
## said beside the world's signature.
func _family(name: String, act: Callable) -> void:
	var said: Variant = await act.call()
	await _settled()
	var saved: Array = await _save()
	var path: String = str(_store.get("_known_path"))
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	print("SHA %s %s parts=%d sig=%s saved=%s file=%s said=%s" % [name, _sha(bytes), _ids().size(), _sig(),
		str(saved[0]), path.get_file(), str(said).get_slice("\n", 0).left(120)])
	print("    status: %s" % str(saved[1]).left(140))


## The top of the floor's plate, its studs left out; 0 with no floor.
func _top() -> float:
	var library: PartLibrary = _main.get("_library")
	var top: float = -INF
	for id: Variant in _store.scenery:
		var brick: BrickWorld.Brick = _world.get_brick(int(id))
		if brick == null:
			continue
		var box: AABB = (brick.transform * library.mesh_for(brick.part_id).bounds).abs()
		top = maxf(top, box.end.y - 4.0)
	return top if top > -INF else 0.0


# -- bytes ----------------------------------------------------------------------------


func _case_bytes() -> void:
	await _open("editrev_car")
	var ids: Array = _ids()
	_check("the car opened with parts (%d)" % ids.size(), ids.size() > 10)
	await _family("open", func() -> String: return "")
	await _family("bin", func() -> String:
		var top: float = _top() + 24.0
		var laid: int = 0
		for n: int in 4:
			if _builder.put_part("3001", [4, 1, 14, 2][n], Transform3D(Basis.IDENTITY,
					Vector3(1600.0 + n * 120.0, top, 800.0))) != 0:
				laid += 1
		return "laid %d" % laid)
	ids = _ids()
	await _family("paint", func() -> String:
		_builder.select_bricks([ids[0], ids[1], ids[2]])
		var painted: int = _builder.paint_selection(25)
		var one: bool = _builder.paint_brick(ids[3], 2)
		_builder.clear_selection()
		return "painted %d, one %s" % [painted, one])
	await _family("move", func() -> String:
		_builder.select_bricks([ids[ids.size() - 1]])
		var moved: int = _builder.move_selection(Vector3i(10, 0, 0))
		_builder.select_bricks([ids[ids.size() - 2]])
		var turned: int = _builder.turn_selection(1)
		_builder.clear_selection()
		return "moved %d turned %d" % [moved, turned])
	await _family("delete", func() -> String:
		_builder.select_bricks([ids[4], ids[5]])
		var removed: int = _builder.remove_selection()
		var one: bool = _builder.remove_brick_id(ids[6])
		return "removed %d, one %s" % [removed, one])
	await _family("undo", func() -> String:
		return "undo %s undo %s redo %s" % [_builder.undo(), _builder.undo(), _builder.redo()])
	ids = _ids()
	await _family("paste", func() -> String:
		_builder.select_bricks([ids[ids.size() - 1], ids[ids.size() - 3]])
		var put: int = _verbs.duplicate_beside()
		_builder.clear_selection()
		return "duplicated %d" % put)
	ids = _ids()
	await _family("edit_model", func() -> String:
		return await _say("edit_model", {"recolor": [{"bricks": [ids[7], ids[8]], "color": 1}],
			"remove": [ids[9]]}))
	ids = _ids()
	var part_one: String = _world.get_brick(ids[0]).part_id
	await _family("replace", func() -> String:
		return await _say("replace_parts", {"find": {"part": part_one}, "replace": {"color": 14}}))
	await _family("steps", func() -> String:
		var a: String = await _say("edit_steps", {"op": "later", "step": 1})
		var b: String = await _say("edit_steps", {"op": "new", "bricks": [_ids()[2]]})
		return a.get_slice("\n", 0) + " / " + b.get_slice("\n", 0))
	ids = _ids()
	await _family("mirror", func() -> String:
		return await _say("mirror_parts", {"bricks": [ids[ids.size() - 1]], "axis": "x", "copy": true}))
	await _family("floor", func() -> String:
		return await _say("set_floor", {"kind": "baseplate", "across": 48, "colour": 2}))
	ids = _ids()
	await _family("design", func() -> String:
		FramePace.slice_us_for_probe = 1
		var edited: Assistant.Model = _assistant._edit({"recolor": [{"bricks": [ids[10], ids[11]],
			"color": 4}], "remove": [ids[12]]})
		var verdict: Dictionary = _assistant._check(edited, true) if edited != null else {"ok": false}
		if bool(verdict.get("ok", false)):
			await _assistant._apply(edited, true, true)
		FramePace.slice_us_for_probe = 0
		return "design ok=%s %s" % [verdict.get("ok", false), str(verdict.get("summary", "")).left(80)])
	await _family("mcp_undo", func() -> String:
		return await _say("undo", {"steps": 3}))
	await _family("mcp_redo", func() -> String:
		return await _say("undo", {"steps": 1, "redo": true}))
	await _family("clear_undo", func() -> String:
		var a: String = await _say("clear_model", {})
		var b: String = await _say("undo", {})
		return a.get_slice("\n", 0) + " / " + b.get_slice("\n", 0))

	await _open("editrev_rare")
	await _family("rare_open", func() -> String: return "")
	await _family("rare", func() -> String:
		return await _say("replace_parts", {"rare": true}))
	ids = _ids()
	await _family("unique", func() -> String:
		var in_copy: int = 0
		for brick_id: int in ids:
			if not Assemblies.path_of(_world.get_brick(brick_id)).is_empty():
				in_copy = brick_id
				break
		return await _say("make_unique", {"brick": in_copy}))
	await _family("rare_undo", func() -> String:
		return await _say("undo", {"steps": 2}))


# -- await ----------------------------------------------------------------------------


## [param writer] started on model A (named [param a]), B ([param b]) opened
## by File > Open while it waits ([param wait] frames in), then B checked
## against B freshly opened, and both files against their bytes before.
func _attack(writer: String, a: String, b: String, start: Callable, wait: int = 1) -> void:
	print("\n-- %s" % writer)
	# B as File > Open lays it, the way it is opened below.
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	_store.open(ProjectSettings.globalize_path(MODELS + b + ".ldr"))
	await _settled()
	await _frames(30)
	var b_sig: String = _sig()
	var b_ids: int = _ids().size()
	await _open(a)
	var a_file: String = _file_sha(a + ".ldr")
	var b_file: String = _file_sha(b + ".ldr")
	var trips_before: Array = _trips()
	var done: Array = []
	var go: Callable = func() -> void:
		var said: Variant = await start.call()
		done.append(said)
	var parts_was: int = _ids().size()
	go.call()
	if wait >= 0:
		await _frames(wait)
	else:
		for _n: int in 3000:
			if _ids().size() != parts_was or not done.is_empty():
				break
			await process_frame
		print("  A changed (%d -> %d parts): B opened now" % [parts_was, _ids().size()])
	var landed_before_open: bool = not done.is_empty()
	var opened: int = _store.open(ProjectSettings.globalize_path(MODELS + b + ".ldr"))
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
	print("AWAIT %s B_intact=%s B_parts=%d/%d A_file=%s B_file=%s opened=%d finished_first=%s trips=%s said=%s"
		% [writer, intact, _ids().size(), b_ids, a_file == _file_sha(a + ".ldr"),
			b_file == _file_sha(b + ".ldr"), opened, landed_before_open, trips,
			str(done[0] if not done.is_empty() else "(never ended)").get_slice("\n", 0).left(140)])
	_check("%s: B as freshly opened, after A's writer landed past the open" % writer, intact)


func _case_await() -> void:
	# A design landing over frames (Assistant._apply, gradually: as a
	# submit_design or a chosen sketch lands it), B opened as it lands.
	var recolour: Callable = func() -> String:
		FramePace.slice_us_for_probe = 1
		var edited: Assistant.Model = _assistant._edit({"recolor": [{"bricks": _ids().slice(0, 30), "color": 1}]})
		if edited == null:
			FramePace.slice_us_for_probe = 0
			return "no edit"
		await _assistant._apply(edited, true, true)
		FramePace.slice_us_for_probe = 0
		return "applied"
	await _attack("design_gradual", "editrev_car", "editrev_rare", recolour, 3)
	# The same, a design taking parts off over frames.
	var removal: Callable = func() -> String:
		FramePace.slice_us_for_probe = 1
		var edited: Assistant.Model = _assistant._edit({"remove": _ids().slice(0, 20)})
		if edited == null:
			FramePace.slice_us_for_probe = 0
			return "no edit"
		await _assistant._apply(edited, true, true)
		FramePace.slice_us_for_probe = 0
		return "applied"
	await _attack("design_remove", "editrev_car", "editrev_rare", removal, 3)
	# A replace of a big selection planned on a worker
	# (Builder.replace_selection_paced), B opened while it is planned.
	var paced: Callable = func() -> String:
		var top: float = _top() + 24.0
		var laid: Array = []
		for n: int in 640:
			var brick_id: int = _builder.put_part("3005", 4, Transform3D(Basis.IDENTITY,
				Vector3(2000.0 + (n % 32) * 40.0, top, 2000.0 + (n / 32) * 40.0)))
			if brick_id != 0:
				laid.append(brick_id)
		_builder.select_bricks(laid)
		var got: Vector2i = await _builder.replace_selection_paced("3062b")
		return "laid %d, replaced %s" % [laid.size(), got]
	await _attack("replace_paced", "editrev_car", "editrev_rare", paced, 1)
	# A session's calls over MCP, B opened a frame or two in.
	var rare: Callable = func() -> String:
		return await _say("replace_parts", {"rare": true})
	await _attack("mcp_rare", "editrev_rare", "editrev_car", rare, 1)
	var edit_model: Callable = func() -> String:
		return await _say("edit_model", {"recolor": [{"bricks": _ids().slice(0, 6), "color": 2}]})
	await _attack("mcp_edit_model", "editrev_car", "editrev_rare", edit_model, 1)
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
	# B opened as soon as the first of the wall's parts is down in A.
	await _attack("mcp_submit_design", "editrev_car", "editrev_rare", submit, -1)
	await _attack("mcp_submit_design_early", "editrev_car", "editrev_rare", submit, 2)
