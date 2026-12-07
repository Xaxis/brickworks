## tfqrev: an independent review's attacks on tfq3 (a refused submit_design
## gives the example car back only when nothing was done meanwhile, and
## BestOfTwo's second design goes down only over the first as it ended).
## Each case is run the same on tfq3's tip and on the release tip before it,
## and every file of the person's is held to its sha256.
##
## The room (a refused design over the untouched example car):
##   R0 nothing done meanwhile: the car comes back (the feature's point).
##   R1 the app's own autosave lands mid-check: nothing the person did, so
##      the car still comes back.
##   R2 a floor chosen on the room mid-check (View, Floor): the person's
##      choice stays, the car does not come back over it.
##   R3 no room made (a design refused over the person's own model) and the
##      person opens another of their models mid-check: the session is not
##      told the model is "as it was before this call".
## BestOfTwo (the second put down after the first ended):
##   B0 nothing done: the second goes down in the first's place.
##   B1 the first undone and redone: the model is the first as it ended, and
##      the second still goes down.
##   B2 the person pastes three parts while the two are compared: all three
##      stay (builder.placed hears only a paste's first part).
##   B3 the person paints a part of the first: the second is not put down
##      over the person's edit.
##
##   godot --headless --path . --script src/dev/tfqrev_probe.gd
##   tools/probe.sh tfqrev_probe
extends SceneTree

const CAR := "res://models/car.ldr"
## nest.mpd as the repo keeps it (kt4review's fixture): 17 parts.
const NEST := "res://src/dev/fixtures/mlattack/kt4review-_nest.mpd"
const OTHER_TEXT := "0 Garden Shed\n0 Name: garden shed.ldr\n0 Author: the person\n" \
	+ "1 2 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 2 40 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n" \
	+ "1 14 20 -48 0 1 0 0 0 1 0 0 0 1 3003.dat\n"
const SECOND := "0 Second\n0 Name: second.ldr\n1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n" \
	+ "1 14 40 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n"
var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _connector: ClaudeConnector
var _verbs: EditVerbs
var _next: int = 0
var _bg: Dictionary = {}
var _two_heard: Callable = Callable()


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	Assistant.design_parts = 1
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
	_connector = _main.get("_connector")
	_verbs = _main.get("_verbs")
	print("tfqrev at %s" % ProjectSettings.globalize_path("res://"))
	await _room_cases()
	await _two_cases()
	print("")
	print("tfqrev: %d of %d FAILED" % [_failures, _checks] if _failures > 0
		else "tfqrev: all %d held" % _checks)
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


# -- helpers ------------------------------------------------------------------


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _check(what: String, ok: bool) -> void:
	_checks += 1
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1


func _seen(what: String) -> void:
	print("  seen  " + what)


func _call_as(chat: String, tool: String, arguments: Dictionary) -> String:
	_next += 1
	var request: Dictionary = {"jsonrpc": "2.0", "id": _next, "method": "tools/call",
		"params": {"name": tool, "arguments": arguments,
			"_meta": {"brickworks/chat": {"chat": chat, "since": "2026-10-27T06:00:00Z"}}}}
	var sitting: Dictionary = _connector._sitting(request)
	_connector._begin(sitting, tool, arguments)
	var answer: Variant = _connector._taught(sitting, tool,
		await _connector.rpc.answer_rpc(request))
	return _text(((answer as Dictionary).get("result", {}) as Dictionary).get("content", []))


func _spawned(chat: String, tool: String, arguments: Dictionary) -> void:
	_bg = {}
	_bg["said"] = await _call_as(chat, tool, arguments)
	_bg["done"] = true


func _text(content: Variant) -> String:
	var words := PackedStringArray()
	if content is Array:
		for block: Variant in content:
			if block is Dictionary and str((block as Dictionary).get("type", "")) == "text":
				words.append(str((block as Dictionary).get("text", "")))
	return "\n".join(words)


func _parts() -> int:
	return _world.brick_count() - _store.scenery.size()


func _inventory() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var o: Vector3 = brick.transform.origin
		out.append("%s:%d:%d,%d,%d" % [brick.part_id, brick.color_code, roundi(o.x), roundi(o.y),
			roundi(o.z)])
	out.sort()
	return out


func _ids() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append(brick.id)
	return out


func _said() -> String:
	var steps: Array = _builder.steps_now()
	return "\"%s\" %d parts, car %s, undo %d redo %d, gen %d" % [_store.title, _parts(),
		str(_main.call("car_untouched")), (steps[0] as Array).size(), (steps[1] as Array).size(),
		_world.generation()]


static func _hash(path: String) -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "(none)"


func _write(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_buffer(bytes)
	out.close()


func _bare() -> void:
	_main.call("clear_model")
	await _frames(3)
	_store.begin(ModelStore.UNTITLED)
	_builder.forget_history()
	_main.set("_sample_untouched", false)
	await _frames(6)


func _car() -> void:
	await _bare()
	_main.set("_sample_untouched", int(_main.call("_open", CAR)) > 0)
	_main.call("_lay_baseplate")
	await _frames(20)


## A design that does not hold together, big enough that its check gives
## frames back while it works.
func _floating(name: String) -> Dictionary:
	var bricks: Array = []
	for n: int in 12:
		bricks.append({"part": "3001", "color": 4, "x": (n % 4) * 5, "y": 30 + 3 * (n / 4),
			"z": 0, "rot": 0})
	return {"name": name, "description": "a slender tower", "floor": "none", "bricks": bricks,
		"assemblies": [{"name": "block", "x_from": 0, "x_to": 20, "z_from": 0, "z_to": 2}],
		"features": []}


## A refused design started by [param chat], and [param act] done the first
## frame the call is at work and [param ready] says so; waits for the call.
func _act_mid_call(chat: String, design: Dictionary, act: Callable, ready: Callable) -> Dictionary:
	_bg = {}
	_spawned(chat, "submit_design", design)
	var done: Dictionary = {"mid": false, "frames": 0}
	for n: int in 1200:
		if _bg.has("done"):
			break
		if CommandSocket.at_work() and bool(ready.call()):
			act.call()
			done["mid"] = true
			done["frames"] = n
			break
		await process_frame
	for _n: int in 3000:
		if _bg.has("done"):
			break
		await process_frame
	await _frames(10)
	done["said"] = str(_bg.get("said", ""))
	return done


func _last_line(said: String) -> String:
	var lines: PackedStringArray = said.strip_edges().split("\n")
	return lines[lines.size() - 1] if not lines.is_empty() else ""


# -- the room -------------------------------------------------------------------


func _room_cases() -> void:
	print("\n── R: a refused design over the example car ──")
	var nest: String = ModelStore.SAVE_DIR + "nest.mpd"
	_write(nest, FileAccess.get_file_as_bytes(NEST))
	var other: String = ModelStore.SAVE_DIR + "garden shed.ldr"
	_write(other, OTHER_TEXT.to_utf8_buffer())
	await _frames(2)
	var nest_bytes: String = _hash(nest)
	var other_bytes: String = _hash(other)
	_seen("nest.mpd %s, garden shed.ldr %s" % [nest_bytes.substr(0, 12), other_bytes.substr(0, 12)])

	# R0: nothing done.
	await _car()
	var car: Array = _inventory()
	var named: Callable = func() -> bool: return not bool(_main.call("car_untouched"))
	var mid: Dictionary = await _act_mid_call("r0", _floating("Floating Zero"),
		func() -> void: pass, named)
	_seen("R0 (mid %s at %d): %s; said: %s" % [mid["mid"], mid["frames"], _said(),
		_last_line(mid["said"])])
	_check("R0: refused over the untouched car with nothing done, the car is back untouched",
		bool(mid["mid"]) and _inventory() == car and bool(_main.call("car_untouched")))
	_check("R0: the session is told the model is as it was", str(mid["said"]).contains(
		"as it was before this call"))

	# R1: the app's own autosave lands mid-check.
	await _car()
	# A probe's store keeps no autosave: turned on for this case, in the
	# probe's own data folder, and the autosave made due as 60 s had passed.
	var wrote: Array = [false, false, ""]
	var kept_before: bool = _store.keeps
	if FileAccess.file_exists(_store.autosave()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_store.autosave()))
	mid = await _act_mid_call("r1", _floating("Floating One"), func() -> void:
		_store.keeps = true
		wrote[0] = bool(_store.get("_pending"))
		_store.set("_dirty_at", Time.get_ticks_msec() - 60000)
		_store.set("_unwritten_at", Time.get_ticks_msec() - 60000)
		_store.tick()
		wrote[1] = FileAccess.file_exists(_store.autosave())
		wrote[2] = _hash(_store.autosave()).substr(0, 12), named)
	_store.keeps = kept_before
	_seen("R1 (mid %s, pending %s, autosave written %s %s): %s" % [mid["mid"], wrote[0], wrote[1],
		wrote[2], _said()])
	_check("R1: an autosave landing mid-check is nothing the person did: the car is back",
		bool(mid["mid"]) and _inventory() == car and bool(_main.call("car_untouched")))

	# R2: a floor chosen on the room mid-check.
	await _car()
	var colour: Array = [-1]
	mid = await _act_mid_call("r2", _floating("Floating Two"), func() -> void:
		var chosen: ModelFloor = (_store.model_floor as ModelFloor).copy()
		chosen.kind = ModelFloor.BASEPLATE
		chosen.colour = 1 if chosen.colour != 1 else 4
		colour[0] = chosen.colour
		_main.call("choose_floor", chosen), named)
	_seen("R2 (mid %s, floor colour %d now %d): %s" % [mid["mid"], colour[0],
		(_store.model_floor as ModelFloor).colour, _said()])
	_check("R2: the floor the person chose mid-check stays, the car not back over it",
		bool(mid["mid"]) and not bool(_main.call("car_untouched"))
		and (_store.model_floor as ModelFloor).colour == int(colour[0]))

	# R3: no room (the person's own model), another of theirs opened mid-check.
	await _bare()
	_main.call("_open", nest)
	await _frames(20)
	var nest_title: String = _store.title
	var nest_parts: Array = _inventory()
	var opened: Array = [0]
	mid = await _act_mid_call("r3", _floating("Floating Three"), func() -> void:
		opened[0] = int(_main.call("_open", other)), func() -> bool: return true)
	var now_title: String = _store.title
	_seen("R3 (\"%s\" %d parts; mid %s, opened %d): %s; said: %s" % [nest_title,
		nest_parts.size(), mid["mid"], opened[0], _said(), _last_line(mid["said"])])
	_check("R3: the model the person opened mid-check stands (\"%s\")" % now_title,
		bool(mid["mid"]) and int(opened[0]) > 0 and now_title != nest_title)
	_check("R3: the session is not told \"%s\" is the model as it was before its call"
		% now_title, not str(mid["said"]).contains("as it was before this call"))
	_check("R3: the session is told the model on the baseplate by name (\"%s\")" % now_title,
		str(mid["said"]).contains("\"%s\"" % now_title))
	_check("R0-R3: nest.mpd and garden shed.ldr on disk untouched (sha256)",
		_hash(nest) == nest_bytes and _hash(other) == other_bytes)


# -- BestOfTwo --------------------------------------------------------------------


## A BestOfTwo as the panel makes one (start's own hearing of the person's
## parts), its first design [param first_parts] laid as one step and ended.
func _two_after_first(first_parts: int) -> Node:
	await _bare()
	var two: Node = Later.make(&"BestOfTwo")
	two.set("world", _world)
	two.set("builder", _builder)
	two.set("library", _main.get("_library"))
	two.set("store", _store)
	root.add_child(two)
	_two_heard = func(id: int, _part: String) -> void:
		if two.get("_theirs") is Dictionary:
			(two.get("_theirs") as Dictionary)[id] = true
	_builder.placed.connect(_two_heard)
	# The session's step (Builder.by), as ClaudeStep keeps a call's: tfq5
	# decides by whose each step is.
	Builder.by(Builder.begin("first"), func() -> void:
		var steps: Array = []
		for n: int in first_parts:
			var at := Transform3D(Basis.IDENTITY, Vector3(n * 80.0, 0.0, 0.0))
			var id: int = _world.add_brick("3001", 4, at)
			steps.append({"undo": "remove", "brick": id})
		_builder.record(steps, "the first design"))
	await _frames(3)
	two.call("_first_ended", true, "first")
	return two


func _done_with(two: Node) -> void:
	if _builder.placed.is_connected(_two_heard):
		_builder.placed.disconnect(_two_heard)
	two.queue_free()
	await _frames(2)


func _select(ids: Array) -> void:
	_builder.clear_selection()
	for id: Variant in ids:
		_builder.selection[int(id)] = true
	_builder.selection_changed.emit(_builder.selection.size())


## What a paste held puts down at the first of [param spots] that takes it.
func _put(spots: Array) -> Array:
	var had: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		had[brick.id] = true
	for spot: Vector3 in spots:
		for _n: int in 6:
			_builder.update_preview(spot + Vector3(0, 4000, 0), Vector3.DOWN)
			await process_frame
		if _builder.place() != 0:
			await _frames(3)
			var ids: Array = []
			for brick: BrickWorld.Brick in _world.bricks():
				if not had.has(brick.id):
					ids.append(brick.id)
			return ids
	_builder.cancel_carry()
	return []


func _two_cases() -> void:
	print("\n── B: BestOfTwo's second, put down after the first ended ──")
	# B0: nothing done.
	var two: Node = await _two_after_first(3)
	var put: bool = bool(two.call("_put_down", SECOND))
	_seen("B0: put %s, %s" % [put, _said()])
	_check("B0: nothing done, the second stands in the first's place (2 parts)",
		put and _parts() == 2)
	await _done_with(two)

	# B1: the first undone and redone.
	two = await _two_after_first(3)
	var first: Array = _inventory()
	await _verbs.press("undo")
	await _frames(3)
	await _verbs.press("redo")
	await _frames(3)
	var back: Array = _inventory()
	put = bool(two.call("_put_down", SECOND))
	_seen("B1: redone %s, put %s, %s" % [back == first, put, _said()])
	_check("B1: undone and redone, the first as it ended: the second goes down",
		back == first and put and _parts() == 2)
	await _done_with(two)

	# B2: the person pastes three parts while the two are compared.
	two = await _two_after_first(3)
	_select(_ids())
	_verbs.copy()
	_builder.clear_selection()
	var held: int = _verbs.paste()
	var pasted: Array = await _put([Vector3(-1200, 0, 0), Vector3(-1600, 0, 400),
		Vector3(1600, 0, 800)])
	await _frames(3)
	var theirs: Dictionary = two.get("_theirs") if two.get("_theirs") is Dictionary else {}
	put = bool(two.call("_put_down", SECOND))
	var kept: int = 0
	for id: Variant in pasted:
		if _world.get_brick(int(id)) != null:
			kept += 1
	_seen("B2: held %d, pasted %d (heard as theirs %d), put %s, kept %d, %s" % [held,
		pasted.size(), pasted.filter(func(id: Variant) -> bool: return theirs.has(id)).size(),
		put, kept, _said()])
	_check("B2: every part the person pasted meanwhile stays (%d of %d)" % [kept, pasted.size()],
		pasted.size() == 3 and kept == pasted.size())
	await _done_with(two)

	# B3: the person paints a part of the first.
	two = await _two_after_first(3)
	var one: int = int(_ids()[0])
	var painted: bool = _builder.paint_brick(one, 1)
	await _frames(3)
	put = bool(two.call("_put_down", SECOND))
	var still: BrickWorld.Brick = _world.get_brick(one)
	_seen("B3: painted %s, put %s, %s" % [painted, put, _said()])
	_check("B3: the part the person painted stays as they painted it, the second not put over it",
		painted and not put and still != null and still.color_code == 1)
	await _done_with(two)
