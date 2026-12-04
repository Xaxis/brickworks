## tfqrev3: a fresh review of tfq5 + tfq5b (an edit tied to its own read,
## BestOfTwo's second decided by whose steps were kept, Carry.by, save_model
## binding the model's own file by a loose name). Run the same file on tfq5b
## and on the live release at the same moment.
##
## E: edit_model's read-then-apply window where the read held nothing
##   E1 a session's edit_model adding a part to an empty model: the part the
##      person lays while it is checked stays.
## R: BestOfTwo with a first that is a real session's calls (not laid in the
##    probe as Builder.by), as the panel starts the two: the room named, the
##    second made, then the first's submit_design (and save_model) over the
##    connector. Nothing is done by the person, so the second goes down, and
##    the person is never told they changed the model.
##   R1 a design on no floor; R2 one on a baseplate made part of the build,
##      then saved by the session.
## S: save_model by a loose name (tfq5b's red_house.ldr = "Red House")
##   S1 the model is "Red House", unsaved; the person's other model
##      red_house.ldr exists: it is never written over.
##   S2 "Red House.ldr" made outside the app (not this session's) beside an
##      unsaved "Red House": neither file is written over.
## Every file of the person's is held to its sha256.
##
##   godot --headless --path . --script src/dev/tfqrev3_probe.gd
##   tools/probe.sh tfqrev3_probe
extends SceneTree

const SECOND := "0 Second\n0 Name: second.ldr\n1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n" \
	+ "1 14 40 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n"
var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _connector: ClaudeConnector
var _next: int = 0
var _bg: Dictionary = {}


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
	print("tfqrev3 at %s" % ProjectSettings.globalize_path("res://"))
	await _empty_read_cases()
	await _real_first_cases()
	await _loose_name_cases()
	print("")
	print("tfqrev3: %d of %d FAILED" % [_failures, _checks] if _failures > 0
		else "tfqrev3: all %d held" % _checks)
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


func _parts() -> int:
	return _world.brick_count() - _store.scenery.size()


func _said() -> String:
	var steps: Array = _builder.steps_now()
	return "\"%s\" %d parts, undo %d redo %d, gen %d" % [_store.title, _parts(),
		(steps[0] as Array).size(), (steps[1] as Array).size(), _world.generation()]


static func _hash(path: String) -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "(none)"


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_string(text)
	out.close()


func _text(content: Variant) -> String:
	if content is String:
		return content
	var words := PackedStringArray()
	if content is Array:
		for block: Variant in content:
			if block is Dictionary and str((block as Dictionary).get("type", "")) == "text":
				words.append(str((block as Dictionary).get("text", "")))
	return "\n".join(words)


func _bare() -> void:
	_main.call("clear_model")
	await _frames(3)
	_store.begin(ModelStore.UNTITLED)
	_builder.forget_history()
	_main.set("_sample_untouched", false)
	await _frames(6)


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


func _call_bg(chat: String, tool: String, arguments: Dictionary) -> void:
	_bg = {}
	_bg["said"] = await _call_as(chat, tool, arguments)
	_bg["done"] = true


## Every step since [param depth], "words:whose", oldest first.
func _whose_since(depth: int) -> String:
	var done: Array = _builder.steps_now()[0]
	var out := PackedStringArray()
	for n: int in range(maxi(depth, 0), done.size()):
		var step: Dictionary = done[n]
		out.append("%s:%s" % [str(step.get("words", step.get("undo", ""))).left(28),
			str(step.get(Builder.BY, ""))])
	return ", ".join(out)


func _person_changes() -> int:
	var count: Variant = _builder.get("person_changes")
	return int(count) if count != null else -1


# -- E: an edit whose read held nothing ---------------------------------------


func _empty_read_cases() -> void:
	print("\n── E: edit_model on an empty model, the person laying a part meanwhile ──")
	await _bare()
	var assistant: Node = _main.get("_assistant")
	var one: Array = [{"part": "3001", "color": 2, "x": 20, "y": 0, "z": 10, "rot": 0}]
	_call_bg("e1", "edit_model", {"add": one})
	var mine: int = 0
	var mid: bool = false
	var frames: int = 0
	for n: int in 1200:
		if _bg.has("done"):
			break
		if bool(assistant.get("_standing_held")):
			mine = _builder.put_part("3001", 1, Transform3D(Basis.IDENTITY, Vector3(-400, 24, 0)))
			mid = true
			frames = n
			break
		await process_frame
	for _n: int in 3000:
		if _bg.has("done"):
			break
		await process_frame
	await _frames(5)
	var kept: bool = mine != 0 and _world.get_brick(mine) != null
	_seen("E1 (mid %s at %d; laid %d, kept %s): %s; said: %s" % [mid, frames, mine, kept, _said(),
		str(_bg.get("said", "")).strip_edges().split("\n")[0].left(200)])
	_check("E1 an edit_model on an empty model: the part the person laid while it was checked "
		+ "stays", mid and kept)


# -- R: BestOfTwo with a real session as the first -----------------------------


func _real_first_cases() -> void:
	print("\n── R: BestOfTwo, the first a real session's calls, nothing done by the person ──")
	var kart: Dictionary = {"name": "Kart", "description": "a kart, on no floor",
		"floor": "none",
		"bricks": [{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
			{"part": "3001", "color": 4, "x": 0, "y": 3, "z": 0, "rot": 0}],
		"assemblies": []}
	var garden: Dictionary = {"name": "Garden", "description": "a garden on a green baseplate",
		"floor": "baseplate", "floor_colour": "Bright Green",
		"bricks": [{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
			{"part": "3001", "color": 1, "x": 4, "y": 0, "z": 0, "rot": 0}],
		"assemblies": []}
	await _real_first("R1 a design on no floor", "a kart", kart, false)
	await _real_first("R2 a design on a baseplate of the build, saved", "a garden", garden, true)


func _real_first(case: String, brief: String, design: Dictionary, save: bool) -> void:
	await _bare()
	# As the panel starts the two (Main: chat.designing names the room, then
	# design_locally makes the second as the first is started).
	_main.call("_make_room", ModelStore.name_for(brief))
	await _frames(2)
	var two: Node = Later.make(&"BestOfTwo")
	two.set("world", _world)
	two.set("builder", _builder)
	two.set("library", _main.get("_library"))
	two.set("store", _store)
	_main.add_child(two)
	var depth: int = (_builder.steps_now()[0] as Array).size()
	var people: int = _person_changes()
	await _frames(2)
	var said: String = await _call_as("first-" + case.left(2), "submit_design", design)
	await _frames(10)
	var saved: String = ""
	if save:
		saved = await _call_as("first-" + case.left(2), "save_model",
			{"name": str(design["name"]).to_lower() + ".ldr"})
		await _frames(10)
	var laid: int = _parts()
	two.call("_first_ended", true, "first")
	await _frames(3)
	var put: bool = bool(two.call("_put_down", SECOND))
	await _frames(3)
	var held: String = str(two.get("held")) if two.get("held") != null else "(none on this build)"
	_seen("%s: first said %s; saved %s; laid %d; person_changes %d -> %d; steps since [%s]"
		% [case, said.strip_edges().split("\n")[0].left(90), saved.strip_edges().split("\n")[0]
			.left(60), laid, people, _person_changes(), _whose_since(depth)])
	_seen("%s: put %s, held \"%s\", %s" % [case, put, held, _said()])
	_check("%s: the first stood (%d parts)" % [case, laid], laid >= 2)
	_check("%s: nothing done by the person, the second goes down in the first's place (%d parts)"
		% [case, _parts()], put and _parts() == 2)
	_check("%s: the person is not told they changed the model (held \"%s\")" % [case, held],
		not held.contains("by hand") and not held.contains("more than the design"))
	two.queue_free()
	await _frames(2)


# -- S: save_model by a loose name --------------------------------------------


func _loose_name_cases() -> void:
	print("\n── S: save_model by a loose name ──")
	var other: String = ModelStore.SAVE_DIR + "red_house.ldr"
	var own: String = ModelStore.SAVE_DIR + "Red House.ldr"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(own))
	_write(other, "0 Another Model\n0 Name: red_house.ldr\n1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n")
	var other_bytes: String = _hash(other)
	# S1: the model "Red House", never saved; the person's other model
	# red_house.ldr beside it.
	await _bare()
	_main.call("_make_room", "Red House")
	_builder.put_part("3001", 1, Transform3D(Basis.IDENTITY, Vector3(0, 24, 0)))
	await _frames(3)
	var said: String = await _call_as("s1", "save_model", {"name": "red_house.ldr"})
	await _frames(5)
	_seen("S1: \"%s\"; said %s; red_house.ldr %s, Red House.ldr %s" % [_store.title,
		said.strip_edges().split("\n")[0].left(120), _hash(other).left(12), _hash(own).left(12)])
	_check("S1: the person's other model red_house.ldr is not written over",
		_hash(other) == other_bytes)
	# S2: "Red House.ldr" made outside the app, and an unsaved "Red House".
	await _bare()
	_write(own, "0 Made Elsewhere\n0 Name: Red House.ldr\n1 2 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n")
	var own_bytes: String = _hash(own)
	_main.call("_make_room", "Red House")
	_builder.put_part("3001", 1, Transform3D(Basis.IDENTITY, Vector3(0, 24, 0)))
	await _frames(3)
	said = await _call_as("s2", "save_model", {"name": "red_house.ldr"})
	await _frames(5)
	_seen("S2: \"%s\"; said %s; red_house.ldr %s, Red House.ldr %s" % [_store.title,
		said.strip_edges().split("\n")[0].left(120), _hash(other).left(12), _hash(own).left(12)])
	_check("S2: \"Red House.ldr\" made outside the app is not written over", _hash(own) == own_bytes)
	_check("S2: red_house.ldr not written over either", _hash(other) == other_bytes)
