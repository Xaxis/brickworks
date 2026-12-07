## tfrev: an independent review of toolfric (e4632a90d..bfc1f83df), the designer's
## tool frictions. Run the same file in toolfric's tree and in e4632a90d's (and
## pre261's): each case prints what it saw as "seen:" lines, and a check that the
## branch claims as "ok"/"FAIL". Headless, the model driven as the connector
## drives it (CommandSocket.answer_rpc, a chat on every call).
##
##   godot --headless --path . --script src/dev/tfrev_probe.gd -- --case=room,gate,hinge,figure,colour,joint,bytes
##   tools/probe.sh tfrev_probe -- --case=room
##
## Cases:
##   room    a refused submit_design (#1): over the untouched car; after a design
##           stood and was undone (car and untitled starts, saved); over an untitled
##           empty model; over the person's own file opened, edited and undone; in a
##           sub-model entered. What is on the baseplate, has_unsaved_work, the
##           name, the file Save writes, Undo/Redo after.
##   gate    the fresh-look gate (#5): held for the asked chat only, let go of after
##           two refusals or ten minutes, whichever comes first (tfrev2 G2);
##           another chat, a call with no chat, the answer from another chat; the
##           asked chat's call that only says (designfric's SAYS_ONLY) goes ahead
##           uncounted.
##   hinge   a hinged section turned about the upright (#6): the base's said studs
##           and rot against where the base stands, every yaw, both lines, three kinds,
##           and nested in a section.
##   figure  add_minifig (#2): on a slope refused with a spot that then stands; on studs,
##           on a tile, at y.
##   colour  one-colour parts (#3): twelve in the wrong colour, said ten and the rest; a
##           what-if.
##   joint   a hinge's base resting on a smooth tile (#4): advised as loose or not.
##   bytes   ten files opened, a design refused over each, saved: byte for byte.
##
## Every Save of the person's own file is the person's (ModelBar._on_save), its
## bytes set beside the same Save of the same file with no design refused
## (_save_unrefused). A session's save_model over the person's file is refused on
## pre261 (that save line is parked), so a check read off it saw the file as
## copied and passed whatever the refusal did.
extends SceneTree

const CAR := "res://models/car.ldr"
## The call the gate cases hold: a read of the person's palettes, changing
## nothing when it goes ahead. Not search_parts: a call that only says
## (FreshEyes.SAYS_ONLY, designfric) goes ahead while a look waits.
const HELD := "palettes"
var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
## With LIFTSAME=1, every lift's ask also asked of pre261's (src/dev/lift_same.gd).
var _liftsame: RefCounted = null
var _store: ModelStore
var _connector: ClaudeConnector
var _assistant: Assistant
var _verbs: EditVerbs
var _next: int = 0
var _save_result: Variant = null


func _initialize() -> void:
	_run()


func _arg(name: String, fallback: String) -> String:
	for raw: String in OS.get_cmdline_user_args():
		if raw.begins_with("--%s=" % name):
			return raw.substr(name.length() + 3)
	return fallback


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
	_liftsame = load("res://src/dev/lift_same.gd").from_env(_main, "tfrev")
	_store = _main.get("_store")
	_connector = _main.get("_connector")
	_assistant = _main.get("_assistant")
	_verbs = _main.get("_verbs")
	var cases: PackedStringArray = _arg("case", "room,gate,hinge,figure,colour,joint,bytes").split(",")
	print("tfrev at %s" % ProjectSettings.globalize_path("res://"))
	if cases.has("room"):
		await _case_room()
	if cases.has("gate"):
		await _case_gate()
	if cases.has("hinge"):
		await _case_hinge()
	if cases.has("figure"):
		await _case_figure()
	if cases.has("colour"):
		await _case_colour()
	if cases.has("joint"):
		await _case_joint()
	if cases.has("bytes"):
		await _case_bytes()
	print("")
	if _liftsame != null:
		_failures += int(_liftsame.call("report"))
	print("tfrev: %d FAILED" % _failures if _failures > 0 else "tfrev: all held")
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


# -- helpers ------------------------------------------------------------------


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _check(what: String, ok: bool) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1


func _seen(what: String) -> void:
	print("  seen  " + what)


## A call from the relay's chat [param chat], as the tab's connector hands it.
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


## A call straight to the port's answer, as a line connection or an in-app
## caller makes it: [param connection] names it, "" for none; [param caller]
## the in-app caller (CommandSocket.DESIGNER, TOGETHER), "" for none.
func _call_raw(tool: String, arguments: Dictionary, connection: String = "",
		caller: String = "") -> String:
	_next += 1
	var answer: Variant = await _connector.rpc.answer_rpc({"jsonrpc": "2.0", "id": _next,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}}, connection,
		caller)
	return _text(((answer as Dictionary).get("result", {}) as Dictionary).get("content", []))


func _text(content: Variant) -> String:
	var words := PackedStringArray()
	if content is Array:
		for block: Variant in content:
			if block is Dictionary and str((block as Dictionary).get("type", "")) == "text":
				words.append(str((block as Dictionary).get("text", "")))
	return "\n".join(words)


func _parts() -> int:
	var count: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			count += 1
	return count


## What is on the baseplate, as part:colour:place, sorted: no part lost or doubled.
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


func _state() -> Dictionary:
	var steps: Array = _builder.steps_now()
	return {"title": _store.title, "parts": _parts(), "unsaved": _store.has_unsaved_work(),
		"car": bool(_main.call("car_untouched")), "undo": (steps[0] as Array).size(),
		"redo": (steps[1] as Array).size(), "known": str(_store.get("_known_path")),
		"save_to": ModelStore.saved_path(_store.title),
		"own": _store.is_own_file(ModelStore.saved_path(_store.title))}


func _said(state: Dictionary) -> String:
	return "\"%s\" %d parts, unsaved %s, car %s, undo %d redo %d, known \"%s\", Save -> %s (own %s)" % [
		state["title"], state["parts"], str(state["unsaved"]), str(state["car"]), state["undo"],
		state["redo"], state["known"], state["save_to"], str(state["own"])]


func _same(a: Dictionary, b: Dictionary, keys: Array) -> String:
	var off := PackedStringArray()
	for key: String in keys:
		if a[key] != b[key]:
			off.append("%s %s -> %s" % [key, str(a[key]), str(b[key])])
	return ", ".join(off)


## A bare, untitled model with no history.
func _bare() -> void:
	_main.call("clear_model")
	await _frames(3)
	_store.begin(ModelStore.UNTITLED)
	_builder.forget_history()
	_main.set("_sample_untouched", false)
	# A room is its call's alone (CommandSocket._run), so none is left in Main
	# to clear here.
	_assistant.fresh_eyes().begin()
	await _frames(6)


## The example car as a first visit opens it (Main._maybe_start's two lines).
func _car() -> void:
	await _bare()
	_main.set("_sample_untouched", int(_main.call("_open", CAR)) > 0)
	_main.call("_lay_baseplate")
	await _frames(20)


func _tower(name: String, x: int = 10) -> Dictionary:
	var bricks: Array = []
	for course: int in 6:
		bricks.append({"part": "3003", "color": 4 if course != 3 else 15, "x": x,
			"y": 3 * course, "z": 10, "rot": 0})
	return {"name": name, "description": "a slender tower", "floor": "none", "bricks": bricks,
		"assemblies": [{"name": "tower", "x_from": x, "x_to": x + 2, "z_from": 10, "z_to": 12}],
		"features": [], "subject": {"kind": "building", "is": "a tower", "known_by": [
			"a tall square tower", "a white band", "red walls"]}}


## A design that does not hold together: a brick high in the air.
func _floating(name: String) -> Dictionary:
	var design: Dictionary = _tower(name)
	design["bricks"] = [{"part": "3001", "color": 4, "x": 0, "y": 30, "z": 0, "rot": 0}]
	design["assemblies"] = [{"name": "block", "x_from": 0, "x_to": 4, "z_from": 0, "z_to": 2}]
	return design


func _undo() -> void:
	await _verbs.press("undo")
	await _frames(6)


func _redo() -> void:
	await _verbs.press("redo")
	await _frames(6)


# -- #1: a refused design and the model's identity ----------------------------


func _case_room() -> void:
	print("\n── #1 a refused submit_design leaves the model as it was ──")
	var keys: Array = ["title", "parts", "unsaved", "car", "known", "save_to", "own"]

	# R1: over the untouched car.
	await _car()
	var s0: Dictionary = _state()
	var inv0: Array = _inventory()
	_seen("R1 the car: %s" % _said(s0))
	var said: String = await _call_as("r1", "submit_design", _floating("Floating block"))
	var s1: Dictionary = _state()
	_seen("R1 refused: %s; said: %s" % [_said(s1), said.right(220).replace("\n", " | ")])
	_check("R1 refused over the car: the model as it was (%s)" % _same(s0, s1, keys),
		_same(s0, s1, keys).is_empty() and _inventory() == inv0)
	await _undo()
	var s2: Dictionary = _state()
	_check("R1 ...then Undo: nothing lost or doubled (%s, %d parts)" % [_same(s1, s2, ["title", "parts"]),
		s2["parts"]], _inventory() == inv0 and s2["title"] == s1["title"])
	await _redo()
	_check("R1 ...then Redo: nothing lost or doubled (%d parts)" % _parts(), _inventory() == inv0)
	said = await _call_as("r1", "submit_design", _tower("Tower after car"))
	var s3: Dictionary = _state()
	_seen("R1 a design after it: %s" % _said(s3))
	_check("R1 ...a design after it takes the car off and stands alone (6 parts, \"Tower after car\")",
		s3["parts"] == 6 and str(s3["title"]).begins_with("Tower after car"))

	# R2: a design stood over the car, the person undid it, then a refused one.
	await _car()
	said = await _call_as("r2", "submit_design", _tower("Tower A"))
	var a1: Dictionary = _state()
	var inv_a: Array = _inventory()
	_seen("R2 Tower A stood over the car: %s" % _said(a1))
	await _undo()
	var a2: Dictionary = _state()
	var inv_a2: Array = _inventory()
	_seen("R2 ...the person's Undo: %s" % _said(a2))
	said = await _call_as("r2", "submit_design", _floating("Floating B"))
	var a3: Dictionary = _state()
	_seen("R2 ...a refused design: %s; said: %s" % [_said(a3), said.right(200).replace("\n", " | ")])
	_check("R2 refused after a design was undone: the model as it was (%s)" % _same(a2, a3,
		keys + ["redo"]), _same(a2, a3, keys + ["redo"]).is_empty() and _inventory() == inv_a2)
	await _redo()
	var a4: Dictionary = _state()
	_seen("R2 ...then Redo: %s" % _said(a4))
	_check("R2 ...Redo gives Tower A back alone (%d parts, want %d; \"%s\")" % [a4["parts"],
		inv_a.size(), a4["title"]], _inventory() == inv_a)

	# R3: the same from an untitled start, saved before the undo.
	await _bare()
	said = await _call_as("r3", "submit_design", _tower("Tower D"))
	said = await _call_as("r3", "save_model", {"name": "tower d.ldr"})
	var d1: Dictionary = _state()
	_seen("R3 Tower D stood and saved: %s; said %s" % [_said(d1), said.left(90)])
	var d_bytes: PackedByteArray = FileAccess.get_file_as_bytes(str(d1["known"])) \
		if not str(d1["known"]).is_empty() else PackedByteArray()
	await _undo()
	var d2: Dictionary = _state()
	_seen("R3 ...the person's Undo: %s" % _said(d2))
	said = await _call_as("r3", "submit_design", _floating("Floating E"))
	var d3: Dictionary = _state()
	_seen("R3 ...a refused design: %s" % _said(d3))
	_check("R3 refused after a saved design was undone: name and file as they were (%s)"
		% _same(d2, d3, keys + ["redo"]), _same(d2, d3, keys + ["redo"]).is_empty())
	await _redo()
	var d4: Dictionary = _state()
	_seen("R3 ...then Redo: %s" % _said(d4))
	_check("R3 ...Redo: Save writes over tower d.ldr, its own (own %s, Save -> %s)" % [
		str(d4["own"]), d4["save_to"]], bool(d4["own"]) and str(d4["known"]) == str(d1["known"]))
	if not str(d1["known"]).is_empty():
		var file: String = str(d1["known"]).get_file()
		said = await _call_as("r3", "save_model", {"name": file})
		var again: PackedByteArray = FileAccess.get_file_as_bytes(str(d1["known"]))
		_seen("R3 ...saved again as %s: %s" % [file, said.left(120)])
		_check("R3 ...and the save writes the same bytes into its own file (%d vs %d)" % [
			again.size(), d_bytes.size()], again == d_bytes)

	# R4: an untitled empty model, with unsaved work and without.
	await _bare()
	var u0: Dictionary = _state()
	said = await _call_as("r4", "submit_design", _floating("Floating F"))
	var u1: Dictionary = _state()
	_seen("R4 untitled empty, refused: %s -> %s" % [_said(u0), _said(u1)])
	_check("R4 refused over an untitled empty model: as it was (%s)" % _same(u0, u1, keys),
		_same(u0, u1, keys).is_empty())
	# A part laid and taken off by the person (two steps): unsaved work?
	said = await _call_as("r4", "edit_model", {"add": [{"part": "3001", "color": 1, "x": 0, "y": 0,
		"z": 0}]})
	await _undo()
	var u2: Dictionary = _state()
	said = await _call_as("r4", "submit_design", _floating("Floating G"))
	var u3: Dictionary = _state()
	_seen("R4 with history, refused: %s -> %s" % [_said(u2), _said(u3)])
	_check("R4 ...with history and redo: as it was (%s)" % _same(u2, u3, keys + ["undo", "redo"]),
		_same(u2, u3, keys + ["undo", "redo"]).is_empty())

	# R5: the person's own file, opened, edited and undone, then a refused design.
	var edit_undone := func() -> void:
		await _call_as("r5", "edit_model", {"add": [{"part": "3001", "color": 1, "x": -30, "y": 0,
			"z": -30}]})
		await _undo()
	for name: String in ["nest.mpd", "6054-1.mpd"]:
		var want: PackedByteArray = await _save_unrefused(name, edit_undone)
		var path: String = await _own_copy(name)
		if path.is_empty():
			continue
		var opened: int = int(_main.call("_open", path))
		await _frames(20)
		var o0: Dictionary = _state()
		var inv: Array = _inventory()
		await edit_undone.call()
		var o1: Dictionary = _state()
		said = await _call_as("r5", "submit_design", _floating("Floating H"))
		var o2: Dictionary = _state()
		_seen("R5 %s opened (%d), edited and undone, refused: %s -> %s" % [name, opened, _said(o1),
			_said(o2)])
		_check("R5 %s: refused leaves it as it was (%s)" % [name, _same(o1, o2, keys + ["undo", "redo"])],
			_same(o1, o2, keys + ["undo", "redo"]).is_empty() and _inventory() == inv)
		var got: PackedByteArray = await _person_save()
		_check("R5 %s: Save after writes what it writes with no design refused (%s)" % [name,
			_bytes_said(got, want)], got == want and not got.is_empty())
		_seen("R5 %s: before the edit %s" % [name, _said(o0)])
		_drop_saved()

	# R6: in a sub-model entered.
	var enter_last := func() -> void:
		var paths: PackedStringArray = _verbs.assemblies.paths()
		if not paths.is_empty():
			_verbs.assemblies.enter(paths[paths.size() - 1])
		await _frames(2)
	var want_e: PackedByteArray = await _save_unrefused("nest.mpd", enter_last)
	await _bare()
	var nest: String = await _own_copy("nest.mpd")
	if not nest.is_empty():
		_main.call("_open", nest)
		await _frames(20)
		await enter_last.call()
		var entered: String = _verbs.assemblies.entered
		var e0: Dictionary = _state()
		var inv_e: Array = _inventory()
		said = await _call_as("r6", "submit_design", _floating("Floating I"))
		var e1: Dictionary = _state()
		_seen("R6 nest.mpd inside \"%s\", refused: %s -> %s, inside \"%s\"" % [entered, _said(e0),
			_said(e1), _verbs.assemblies.entered])
		_check("R6 refused in a sub-model: as it was, still inside it (%s)" % _same(e0, e1, keys),
			_same(e0, e1, keys).is_empty() and _inventory() == inv_e
			and _verbs.assemblies.entered == entered)
		var got_e: PackedByteArray = await _person_save()
		_check("R6 ...Save writes nest.mpd as with no design refused (%s)" % _bytes_said(got_e, want_e),
			got_e == want_e and not got_e.is_empty())
		_drop_saved()

	# R7 (toolfric2): the person's own file opened and edited, the edit kept and
	# saved, then a refused design: the name, file, history and the bytes Save
	# writes are the edited model's, as before the refusal.
	var shop: String = await _own_copy("6054-1.mpd")
	if not shop.is_empty():
		await _bare()
		_main.call("_open", shop)
		await _frames(20)
		said = await _call_as("r7", "edit_model", {"add": [{"part": "3001", "color": 1, "x": -30,
			"y": 0, "z": -30}]})
		var edited: PackedByteArray = await _person_save()
		var k0: Dictionary = _state()
		var inv_k: Array = _inventory()
		said = await _call_as("r7", "submit_design", _floating("Floating J"))
		var k1: Dictionary = _state()
		_seen("R7 6054-1.mpd edited, saved, refused: %s -> %s" % [_said(k0), _said(k1)])
		_check("R7 refused after an edit kept: as it was (%s)" % _same(k0, k1, keys + ["undo", "redo"]),
			_same(k0, k1, keys + ["undo", "redo"]).is_empty() and _inventory() == inv_k)
		var again: PackedByteArray = await _person_save()
		_check("R7 ...Save writes the edited model's bytes again (%s)" % _bytes_said(again, edited),
			again == edited and not edited.is_empty())
		_drop_saved()

	# R8 (toolfric2): an untitled model with a part of the person's, kept: no
	# room is made over it, so a refusal changes nothing, history included.
	await _bare()
	said = await _call_as("r8", "edit_model", {"add": [{"part": "3001", "color": 1, "x": 0, "y": 0,
		"z": 0}]})
	said = await _call_as("r8", "edit_model", {"add": [{"part": "3001", "color": 4, "x": 4, "y": 0,
		"z": 0}]})
	await _undo()
	var p0: Dictionary = _state()
	var inv_p: Array = _inventory()
	said = await _call_as("r8", "submit_design", _floating("Floating K"))
	var p1: Dictionary = _state()
	_seen("R8 untitled with a part and a redo, refused: %s -> %s" % [_said(p0), _said(p1)])
	_check("R8 refused over an untitled model with parts: as it was (%s)" % _same(p0, p1,
		keys + ["undo", "redo"]), _same(p0, p1, keys + ["undo", "redo"]).is_empty()
		and _inventory() == inv_p)
	await _redo()
	_check("R8 ...Redo still gives back the person's undone part (%d parts)" % _parts(), _parts() == 2)


## Where the review fixtures (kt4review's) and the OMR's files are kept, by
## the name each is asked for. The fixtures as the repo keeps them, under
## src/dev: read from kt4review's results folder, which only the main
## checkout has, every release and unit snapshot skipped R5 and R6 unsaid and
## counted six of the ten files of the byte case as failed (tfq3).
const FIXTURES := ["src/dev/fixtures/mlattack/kt4review-_", "vendor/omr/files/"]
## The fixtures this tree has not got, each said failed once.
var _missing: Dictionary = {}


## [param name] from the review fixtures or the OMR, copied into the person's
## models (this run's own data folder): the path, or "" and a FAIL when this
## tree has no such file, so no case is skipped or judged without it.
func _own_copy(name: String) -> String:
	var root: String = ProjectSettings.globalize_path("res://")
	var from: String = ""
	for dir: String in FIXTURES:
		if FileAccess.file_exists(root.path_join(dir + name)):
			from = root.path_join(dir + name)
	if from.is_empty():
		if not _missing.has(name):
			_missing[name] = true
			_check("%s is in this tree to open" % name, false)
		return ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ModelStore.SAVE_DIR))
	var to: String = ModelStore.SAVE_DIR + name
	var out: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	out.store_buffer(FileAccess.get_file_as_bytes(from))
	out.close()
	await _frames(2)
	return to


## The person's Save (ModelBar._on_save, as Ctrl+S makes it) of the model on
## the baseplate: the bytes it wrote to that model's saved file, or none when
## it saved nothing. A name it asks is cancelled, so nothing is saved then.
func _person_save() -> PackedByteArray:
	var bar: ModelBar = _main.get("_bar")
	_press_save(bar)
	for _n: int in 900:
		if _save_result != null or bar._ask_name != null:
			break
		await process_frame
	if bar._ask_name != null and bar._ask_name.dialog != null:
		bar._ask_name.dialog.secondary_button().pressed.emit()
		for _n: int in 120:
			if _save_result != null:
				break
			await process_frame
	if _save_result != true:
		_seen("the person's Save saved nothing (%s): %s" % [str(_save_result), bar.status_text()])
		return PackedByteArray()
	# The file it wrote: the model's own (docbind: the one it was opened from,
	# whatever its title names), on a tree before it the title's.
	var own: String = str(_store.get("_known_path"))
	return FileAccess.get_file_as_bytes(own if not own.is_empty() else ModelStore.saved_path(_store.title))


func _press_save(bar: ModelBar) -> void:
	_save_result = null
	_save_result = await bar._on_save()


## The saved file the last case's Save wrote, taken away, so that the next
## open of the same fixture saves as a first save (one there already that the
## model is not is asked about, never written over).
func _drop_saved() -> void:
	var path: String = ModelStore.saved_path(_store.title)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The bytes the person's Save writes for fixture [param name] opened afresh
## and [param before] done, with no design refused: what the same Save after a
## refusal must write too.
func _save_unrefused(name: String, before: Callable) -> PackedByteArray:
	await _bare()
	var path: String = await _own_copy(name)
	if path.is_empty():
		return PackedByteArray()
	_main.call("_open", path)
	await _frames(20)
	await before.call()
	var bytes: PackedByteArray = await _person_save()
	_drop_saved()
	return bytes


## Two saves' bytes said: sizes and the first byte where they part.
func _bytes_said(now: PackedByteArray, was: PackedByteArray) -> String:
	var first: int = -1
	for i: int in mini(now.size(), was.size()):
		if now[i] != was[i]:
			first = i
			break
	if first < 0 and now.size() != was.size():
		first = mini(now.size(), was.size())
	return "%d bytes vs %d, first differs at %d" % [now.size(), was.size(), first]


## [param name]'s fixture as it is kept in the repo.
func _source_bytes(name: String) -> PackedByteArray:
	var root: String = ProjectSettings.globalize_path("res://")
	for dir: String in FIXTURES:
		if FileAccess.file_exists(root.path_join(dir + name)):
			return FileAccess.get_file_as_bytes(root.path_join(dir + name))
	return PackedByteArray()


# -- #5: the fresh-look gate ----------------------------------------------------


func _case_gate() -> void:
	print("\n── #5 the check gate holds the asked chat's calls, twice, until answered ──")
	await _bare()
	# Each chat's sitting begun first, as a chat already at work has one.
	for chat: String in ["gA", "gB"]:
		await _call_as(chat, "search_parts", {"query": "brick 2 x 4", "limit": 1})
	var eyes: FreshEyes = _assistant.fresh_eyes()
	eyes.check = {"refused": 0, "by": "gA"}
	var refused_a: int = 0
	for n: int in 5:
		var said: String = await _call_as("gA", HELD, {})
		if said.begins_with("Not yet"):
			refused_a += 1
	_seen("gate: gA's 5 calls, %d refused" % refused_a)
	# tfrev2 G2: MOST_REFUSED, then it builds on, as pre261 does.
	_check("gate: the asked chat's first %d calls are refused, then the check is let go of "
		% FreshEyes.MOST_REFUSED + "(%d of 5, waiting %s)" % [refused_a, str(eyes.check_waiting())],
		refused_a == FreshEyes.MOST_REFUSED and not eyes.check_waiting())
	# designfric beside toolfric: the asked chat's call that only says goes
	# ahead and is not counted, so its held calls are still refused after it.
	_check("gate: %s is not a call that only says (else the cases below test nothing)" % HELD,
		not FreshEyes.SAYS_ONLY.has(HELD) and FreshEyes.SAYS_ONLY.has("search_parts"))
	eyes.check = {"refused": 0, "by": "gA"}
	var says := PackedStringArray()
	var says_went: int = 0
	for n: int in FreshEyes.MOST_REFUSED + 1:
		var said_s: String = await _call_as("gA", "search_parts", {"query": "plate", "limit": 1})
		says.append(said_s.left(30).replace("\n", " "))
		says_went += 0 if said_s.begins_with("Not yet") else 1
	var held_after: String = await _call_as("gA", HELD, {})
	_seen("gate: gA's %d search_parts while its check waits: %s; then %s: %s; refused %s" % [
		says.size(), " | ".join(says), HELD, held_after.left(40).replace("\n", " "),
		str(eyes.check.get("refused"))])
	_check("gate: the asked chat's search_parts (says only) goes ahead %d of %d times, "
		% [says_went, says.size()] + "uncounted, and its %s after is still refused" % HELD,
		says_went == says.size() and held_after.begins_with("Not yet")
		and int(eyes.check.get("refused", -1)) == 1 and eyes.check_waiting())
	# Asked again, so the calls below are asked of a check that holds.
	eyes.check = {"refused": 0, "by": "gA"}
	var said_b: String = await _call_as("gB", HELD, {})
	_check("gate: another chat's call goes ahead (%s)" % said_b.left(60).replace("\n", " "),
		not said_b.begins_with("Not yet"))
	var said_n: String = await _call_raw(HELD, {})
	_check("gate: a call with no chat (the designer on the person's key) goes ahead (%s)"
		% said_n.left(60).replace("\n", " "), not said_n.begins_with("Not yet"))
	var said_l: String = await _call_raw(HELD, {}, "line-x")
	_check("gate: a line connection's call goes ahead (%s)" % said_l.left(60).replace("\n", " "),
		not said_l.begins_with("Not yet"))
	var saved: String = await _call_as("gA", "save_model", {"name": "gate.ldr"})
	_check("gate: the asked chat's save goes ahead (%s)" % saved.left(60), not saved.begins_with("Not yet"))
	_seen("gate: still waiting after all that: %s" % str(eyes.check_waiting()))
	# The person's own edits meanwhile: an undo and a part laid by hand.
	await _undo()
	_seen("gate: the person's Undo meanwhile ran (gate waiting %s)" % str(eyes.check_waiting()))
	# Another chat answers the asked chat's check.
	var answered: String = await _call_as("gB", FreshEyes.CHECK_TOOL, {"reads_as": "a tower",
		"features": [{"feature": "a tall square tower", "reads": true, "seen": "it is"}],
		"fixes": []})
	_seen("gate: gB answered gA's check: %s; waiting %s" % [answered.left(80).replace("\n", " "),
		str(eyes.check_waiting())])
	var after: String = await _call_as("gA", HELD, {})
	_seen("gate: gA after gB's answer: %s" % after.left(60).replace("\n", " "))
	# A gate whose chat never comes back, and a new chat's sitting.
	eyes.check = {"refused": 0, "by": "gA"}
	await _call_as("gC", HELD, {})
	_seen("gate: a new chat gC began its sitting: gA's gate waiting %s" % str(eyes.check_waiting()))
	eyes.check = {"refused": 0, "by": "gA"}
	for n: int in 3:
		await _call_as("gA", HELD, {})
	_seen("gate: after 3 more of gA's calls, refused count %s, waiting %s" % [
		str(eyes.check.get("refused")), str(eyes.check_waiting())])
	eyes.begin()
	await _gate_sessions(eyes)
	await _gate_bound(eyes)


## F4a (toolfric2): the in-app callers that send neither a chat nor a
## connection are each a session of their own to the gate. A check asked of
## the designer on the person's key holds its calls and no one else's: not
## Build together's checks, not a chat-less connector call, not a line.
func _gate_sessions(eyes: FreshEyes) -> void:
	var designer: String = CommandSocket.asked_of("", "", CommandSocket.DESIGNER)
	var together: String = CommandSocket.asked_of("", "", CommandSocket.TOGETHER)
	var bare: String = CommandSocket.asked_of("", "", "")
	_check("gate: the designer, Build together's checks and a chat-less call are three sessions "
		+ "(%s, %s, %s)" % [designer, together, bare],
		designer != together and designer != bare and together != bare)
	_check("gate: a chat's or a connection's session is its own whatever calls it (%s, %s)"
		% [CommandSocket.asked_of("gA", "", CommandSocket.DESIGNER),
			CommandSocket.asked_of("", "line-x", CommandSocket.TOGETHER)],
		CommandSocket.asked_of("gA", "", CommandSocket.DESIGNER) == "gA"
		and CommandSocket.asked_of("", "line-x", CommandSocket.TOGETHER) == "line-x")
	eyes.check = {"refused": 0, "by": designer, "at": Time.get_ticks_msec()}
	var own: String = await _call_raw(HELD, {}, "",
		CommandSocket.DESIGNER)
	_check("gate: asked of the designer, its own call is held (%s)" % own.left(60).replace("\n", " "),
		own.begins_with("Not yet"))
	var mate: String = await _call_raw(HELD, {}, "",
		CommandSocket.TOGETHER)
	_check("gate: ...Build together's check goes ahead (%s)" % mate.left(60).replace("\n", " "),
		not mate.begins_with("Not yet"))
	var plain: String = await _call_raw(HELD, {})
	_check("gate: ...a chat-less connector call goes ahead (%s)" % plain.left(60).replace("\n", " "),
		not plain.begins_with("Not yet"))
	# The fresh look and the final look are held the same way.
	eyes.check = {}
	eyes.last = {"refused": 0, "by": together, "at": Time.get_ticks_msec()}
	var held_t: String = await _call_raw(HELD, {}, "",
		CommandSocket.TOGETHER)
	var free_d: String = await _call_raw(HELD, {}, "",
		CommandSocket.DESIGNER)
	_check("gate: a fresh look asked of Build together's checks holds theirs, not the designer's",
		held_t.begins_with("Not yet") and not free_d.begins_with("Not yet"))
	eyes.last = {}
	eyes.final = {"refused": 0, "by": bare, "at": Time.get_ticks_msec()}
	var held_b: String = await _call_raw(HELD, {})
	var free_t: String = await _call_raw(HELD, {}, "",
		CommandSocket.TOGETHER)
	_check("gate: a final look asked of a chat-less call holds its, not Build together's",
		held_b.begins_with("Not yet") and not free_t.begins_with("Not yet"))
	eyes.begin()


## F4b (toolfric2) and tfrev2 G2: a look has two bounds, whichever comes
## first. Unanswered past FreshEyes.WAITS_MS from its ask, or once refused
## MOST_REFUSED times, it is let go of and the asked session's calls go
## ahead, each of the three looks alike; inside both, the call is held. A new
## chat's first call still lets every chat's look go (pre261's, seen in the
## gate case above, left as it is).
func _gate_bound(eyes: FreshEyes) -> void:
	var old: int = Time.get_ticks_msec() - FreshEyes.WAITS_MS - 1000
	var young: int = Time.get_ticks_msec() - FreshEyes.WAITS_MS + 60_000
	var last_one: int = FreshEyes.MOST_REFUSED - 1
	for look: String in ["check", "last", "final"]:
		eyes.begin()
		eyes.set(look, {"refused": last_one, "by": "gA", "at": young})
		var held: String = await _call_as("gA", HELD, {})
		eyes.set(look, {"refused": 0, "by": "gA", "at": old})
		var went: String = await _call_as("gA", HELD, {})
		var gate: Dictionary = eyes.get(look)
		eyes.set(look, {"refused": FreshEyes.MOST_REFUSED, "by": "gA",
			"at": Time.get_ticks_msec()})
		var spent: String = await _call_as("gA", HELD, {})
		var spent_gate: Dictionary = eyes.get(look)
		_seen("gate bound: %s a minute inside, refused %d: %s; past the time: %s, %s; refused %d "
			% [look, last_one, held.left(40).replace("\n", " "), went.left(40).replace("\n", " "),
				JSON.stringify(gate), FreshEyes.MOST_REFUSED]
			+ "at once: %s, %s" % [spent.left(40).replace("\n", " "), JSON.stringify(spent_gate)])
		_check("gate bound: the %s look a minute inside its time, refused %d times, still holds "
			% [look, last_one] + "the asked chat", held.begins_with("Not yet"))
		_check("gate bound: the %s look past its time is let go: the call goes ahead, marked "
			% look + "unanswered", not went.begins_with("Not yet") and bool(gate.get("unanswered", false)))
		_check("gate bound: the %s look refused %d times is let go at once: the call goes ahead, "
			% [look, FreshEyes.MOST_REFUSED] + "marked unanswered",
			not spent.begins_with("Not yet") and bool(spent_gate.get("unanswered", false)))
	eyes.begin()


# -- #6: a turned hinged section's base, said ----------------------------------


func _case_hinge() -> void:
	print("\n── #6 a hinged section turned about the upright: its base said where it stands ──")
	var kinds: Array = ["tilting", "clip", "click"]
	var spans_ok: int = 0
	var spans_off: int = 0
	var rots_ok: int = 0
	var rots_off: int = 0
	var unsaid: int = 0
	for kind: String in kinds:
		for axis: String in ["x", "z"]:
			for yaw: float in [30.0, 45.0, 90.0, 135.0, 180.0, 270.0, -90.0, -30.0]:
				for pitch: float in ([0.0, 25.0] if yaw == 180.0 or yaw == 90.0 else [0.0]):
					var got: Dictionary = await _hinged(kind, axis, yaw, pitch, "")
					if got.is_empty():
						continue
					if not bool(got["said"]):
						unsaid += 1
						continue
					if bool(got["span_ok"]):
						spans_ok += 1
					else:
						spans_off += 1
						_seen("hinge %s line %s yaw %s pitch %s: said %s, stands %s" % [kind, axis,
							yaw, pitch, got["said_span"], got["real_span"]])
					if got.has("rot_ok"):
						if bool(got["rot_ok"]):
							rots_ok += 1
						else:
							rots_off += 1
							_seen("hinge %s line %s yaw %s: said rot %s, base stands at rot %s" % [
								kind, axis, yaw, got["said_rot"], got["real_rot"]])
	_check("hinge: each said base span is where the base stands (%d right, %d off, %d unsaid)"
		% [spans_ok, spans_off, unsaid], spans_off == 0 and spans_ok > 0)
	_check("hinge: each said rot is the base's own turn (%d right, %d off)" % [rots_ok, rots_off],
		rots_off == 0)
	# Nested in a section of its own away from the corner.
	var nested: Dictionary = await _hinged("tilting", "x", 90.0, 0.0, "P")
	if not nested.is_empty() and bool(nested["said"]):
		_seen("hinge nested in P (at x 6, z 4): said %s, stands %s in the world, %s in P" % [
			nested["said_span"], nested["real_span"], nested["in_parent"]])
		_check("hinge: nested, the span said \"of section 'P'\" is P's own studs (said %s, P's %s)"
			% [nested["said_span"], nested["in_parent"]], nested["said_span"] == nested["in_parent"])


## One design: a 1 x 1 brick at 0,0 for where the design's 0,0 landed, and a
## hinged section S at 4,0,4 (or within P at 1,0,1, P at 6,0,4) turned [param
## yaw]. What its answer said of the base against the base laid.
func _hinged(kind: String, axis: String, yaw: float, pitch: float, within: String) -> Dictionary:
	await _bare()
	var sections: Array = []
	var bricks: Array = [{"part": "3005", "color": 15, "x": 0, "y": 0, "z": 0}]
	var at := Vector2i(4, 4)
	if not within.is_empty():
		sections.append({"name": within, "x": 6, "y": 0, "z": 4})
		bricks.append({"part": "3001", "color": 1, "x": 0, "y": 0, "z": 0, "section": within})
		at = Vector2i(1, 1)
	var section: Dictionary = {"name": "S", "x": at.x, "y": 0 if within.is_empty() else 3, "z": at.y,
		"hinge": kind, "axis": axis, "yaw": yaw}
	if pitch != 0.0:
		section["pitch" if axis == "x" else "roll"] = pitch
	if not within.is_empty():
		section["within"] = within
	sections.append(section)
	bricks.append({"part": "3023", "color": 4, "x": 0, "y": 0, "z": 0, "section": "S"})
	var design: Dictionary = {"name": "Hinge %s %s %s" % [kind, axis, yaw], "description": "a hinge",
		"floor": "none", "bricks": bricks, "sections": sections, "assemblies": [], "features": [],
		"subject": {"kind": "object", "is": "a hinge", "known_by": ["a hinge", "a plate", "a block"]}}
	var said: String = await _call_as("h", "submit_design", design)
	if _parts() == 0:
		_seen("hinge %s line %s yaw %s pitch %s within '%s': not built: %s" % [kind, axis, yaw, pitch,
			within, said.left(160).replace("\n", " | ")])
		return {}
	var base_part: String = str(Hinges.KINDS[kind][0])
	var ref: AABB = AABB()
	var base_box: AABB = AABB()
	var base_rot: int = -1
	var parent_box: AABB = AABB()
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var mesh: Lbm.PartMesh = _assistant.library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		var box: AABB = (brick.transform * mesh.bounds).abs()
		if brick.part_id == "3005":
			ref = box
		elif brick.part_id == "3001":
			parent_box = box
		elif brick.part_id == base_part:
			base_box = box
			base_rot = BrickLattice.turns_about(brick.transform.basis.orthonormalized(), "up")
	var line: String = ""
	for one: String in said.split("\n"):
		if one.contains("Section 'S' is turned"):
			line = one
	if line.is_empty():
		return {"said": false}
	var re := RegEx.new()
	re.compile("stands on studs x (-?[0-9.]+) to (-?[0-9.]+), z (-?[0-9.]+) to (-?[0-9.]+)")
	var m: RegExMatch = re.search(line)
	var said_span: String = "x %s..%s z %s..%s" % [m.get_string(1), m.get_string(2), m.get_string(3),
		m.get_string(4)] if m != null else "(none in: %s)" % line.left(160)
	var real_span: String = _span(base_box, ref.position)
	var out: Dictionary = {"said": true, "said_span": said_span, "real_span": real_span,
		"span_ok": said_span == real_span}
	if not within.is_empty():
		out["in_parent"] = _span(base_box, parent_box.position)
	var rr := RegEx.new()
	rr.compile("takes rot (-?[0-9]+)")
	var r: RegExMatch = rr.search(line)
	if r != null:
		out["said_rot"] = int(r.get_string(1))
		out["real_rot"] = base_rot
		out["rot_ok"] = int(r.get_string(1)) == base_rot
	return out


func _span(box: AABB, origin: Vector3) -> String:
	var lo: Vector3 = box.position - origin
	var hi: Vector3 = box.end - origin
	return "x %d..%d z %d..%d" % [floori(lo.x / 20.0 + 0.01), ceili(hi.x / 20.0 - 0.01) - 1,
		floori(lo.z / 20.0 + 0.01), ceili(hi.z / 20.0 - 0.01) - 1]


# -- #2: add_minifig on a slope, and the spot it names -------------------------


func _case_figure() -> void:
	print("\n── #2 add_minifig: refused on a slope's slant, the spot named stands ──")
	await _bare()
	var bricks: Array = [{"part": "3020", "color": 7, "x": 0, "y": 0, "z": 0},
		{"part": "3039", "color": 4, "x": 8, "y": 0, "z": 0},
		{"part": "3068b", "color": 15, "x": 14, "y": 0, "z": 0},
		{"part": "3001", "color": 1, "x": 20, "y": 0, "z": 0},
		{"part": "3001", "color": 1, "x": 20, "y": 3, "z": 0}]
	var design: Dictionary = {"name": "Figure ground", "description": "places to stand", "floor": "none",
		"bricks": bricks, "assemblies": [], "features": [], "subject": {"kind": "scene",
			"is": "a yard", "known_by": ["a plate", "a slope", "a tile"]}}
	var said: String = await _call_as("f", "submit_design", design)
	_seen("figure ground: %s" % said.left(80).replace("\n", " | "))
	var where: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var mesh: Lbm.PartMesh = _assistant.library.mesh_for(brick.part_id)
		if mesh != null and not where.has(brick.part_id):
			var box: AABB = (brick.transform * mesh.bounds).abs()
			where[brick.part_id] = Vector2i(floori(box.position.x / 20.0 + 0.01),
				floori(box.position.z / 20.0 + 0.01))
	_seen("figure ground in baseplate studs: %s" % str(where))
	var slope: Vector2i = where.get("3039", Vector2i.ZERO)
	# A 2 x 2 slope's corner row is not its slant: one of its two rows holds its
	# two studs, where a figure does stand, and the other is the slant. Which is
	# which is the part's turn, so both rows are asked, each on the ground as
	# built. Asked only at the corner, the figure stood on the studs every time
	# and "on the slant" failed on every branch (toolfric4).
	var refused: String = ""
	var stood: int = 0
	var last_refused: bool = false
	for row: int in [slope.y, slope.y + 1]:
		await _bare()
		await _call_as("f", "submit_design", design)
		var before_row: int = _parts()
		var answer: String = await _call_as("f", "add_minifig", {"name": "Deckhand",
			"x": slope.x, "z": row})
		_seen("figure on the slope's row z %d: %s" % [row, answer.left(300).replace("\n", " | ")])
		last_refused = answer.begins_with("Not placed") and _parts() == before_row
		if last_refused and answer.contains("slant"):
			refused = answer
		elif _parts() > before_row and answer.contains("feet on the studs"):
			stood += 1
	_check("figure: on a slope's slant it is refused, on its studs it stands (refused %s, stood %d)"
		% [str(not refused.is_empty()), stood], not refused.is_empty() and stood == 1)
	if not last_refused:
		await _bare()
		await _call_as("f", "submit_design", design)
	said = refused
	var before: int = _parts()
	var re := RegEx.new()
	re.compile("nearest clear spot is x (-?[0-9.]+), z (-?[0-9.]+), y (-?[0-9.]+)")
	var m: RegExMatch = re.search(said)
	if m != null:
		said = await _call_as("f", "add_minifig", {"name": "Deckhand", "x": float(m.get_string(1)),
			"z": float(m.get_string(2)), "y": float(m.get_string(3))})
		_seen("figure at the named spot: %s" % said.left(200).replace("\n", " | "))
		_check("figure: at the spot named it stands (%d parts added)" % (_parts() - before),
			_parts() > before and not said.contains("Not placed"))
	else:
		_check("figure: the refusal names a spot", false)
	var plate: Vector2i = where.get("3020", Vector2i.ZERO)
	before = _parts()
	said = await _call_as("f", "add_minifig", {"name": "On studs", "x": plate.x + 1, "z": plate.y})
	_check("figure: on a plate's studs it stands (%s)" % said.left(80).replace("\n", " "),
		_parts() > before)
	var tile: Vector2i = where.get("3068b", Vector2i.ZERO)
	before = _parts()
	said = await _call_as("f", "add_minifig", {"name": "On a tile", "x": tile.x, "z": tile.y})
	_seen("figure on a tile: %s" % said.left(200).replace("\n", " | "))
	var top: Vector2i = where.get("3001", Vector2i.ZERO)
	before = _parts()
	said = await _call_as("f", "add_minifig", {"name": "On top", "x": top.x + 1, "z": top.y})
	_seen("figure on a 2 x 4 brick two high: %s" % said.left(200).replace("\n", " | "))
	_check("figure: on a brick's studs two high it stands", _parts() > before)


# -- #3: one-colour parts said -----------------------------------------------


func _case_colour() -> void:
	print("\n── #3 parts drawn in one colour only, placed in it, are said ──")
	await _bare()
	var library: PartLibrary = _assistant.library
	var picked: Array = []
	var ids: Array = library.parts.keys()
	ids.sort()
	for id: Variant in ids:
		var part: String = str(id)
		var colour: int = library.current_colour(part)
		if colour < 0 or library.resolve(part) != part:
			continue
		# Of the family of the part it is placed as: a part LDraw draws in one
		# colour files itself under Obsolete (or Figure), never Brick or Plate,
		# so asked of itself none was found (toolfric4). 241901 is placed as 2419.
		var info: PartLibrary.PartInfo = library.parts.get(library.current(part))
		if info == null or not ["Brick", "Tile", "Slope", "Plate"].has(info.family_category()):
			continue
		picked.append([part, colour])
		if picked.size() == 12:
			break
	_seen("one-colour parts: %s" % str(picked))
	if picked.size() < 12:
		_check("colour: twelve one-colour bricks found (%d)" % picked.size(), false)
		return
	var bricks: Array = []
	for n: int in picked.size():
		var asked: int = 4 if int(picked[n][1]) != 4 else 1
		bricks.append({"part": picked[n][0], "color": asked, "x": (n % 4) * 8, "y": 0,
			"z": (n / 4) * 8})
	var design: Dictionary = {"name": "Colours", "description": "printed bricks", "floor": "none",
		"bricks": bricks, "assemblies": [], "features": [], "subject": {"kind": "object",
			"is": "a row of printed bricks", "known_by": ["prints", "rows", "bricks"]}}
	var said: String = await _call_as("c", "submit_design", design)
	var lines: int = said.count("the one colour it is drawn in")
	_seen("colour: %d named; \"And N more\": %s; head %s" % [lines, str(said.contains("And 2 more")),
		said.left(120).replace("\n", " | ")])
	_check("colour: ten named and the rest counted (%d named)" % lines,
		lines == 10 and said.contains("And 2 more parts placed in the one colour each is drawn in"))
	await _bare()
	said = await _call_as("c", "check_design", {"edit": {"add": [{"part": picked[0][0],
		"color": 4 if int(picked[0][1]) != 4 else 1, "x": 0, "y": 0, "z": 0}]}})
	_seen("colour what-if: %s" % said.right(300).replace("\n", " | "))
	# Once: the check's words carry it, and said again after them a renamed
	# part's colour was told twice in two wordings (reds376).
	_check("colour: a what-if says the colour it was placed in, once (%d)"
		% said.count("the one colour it is drawn in"), said.count("the one colour it is drawn in") == 1)


# -- #4: a jointed part resting on a smooth face ------------------------------


## The headings a check says a part loose under: the exact check's pieces
## nothing joins ("not held"), parts held up only by those ("floating"), the
## pieces apart ("loose"), and the advice for a part on a smooth face.
const LOOSE_HEADINGS: Array[String] = ["not held", "floating", "loose", "Resting on a smooth face"]


## The heading under which [param said] names one of [param parts] loose, or
## "". A check says each heading on a line of its own and its items indented
## under it; an item names its subject first, before the first ")", and the
## part counts only there, not as what something else rests on (tfrev2_probe
## has the same reading).
static func _said_loose(said: String, parts: Array) -> String:
	var heading: String = ""
	for line: String in said.split("\n"):
		if line.strip_edges().is_empty():
			heading = ""
			continue
		if not line.begins_with(" "):
			heading = line.strip_edges() if line.strip_edges().ends_with(":") else ""
			continue
		var loose: bool = false
		for word: String in LOOSE_HEADINGS:
			if heading.begins_with(word):
				loose = true
		if not loose:
			continue
		var subject: String = line.get_slice(")", 0)
		for part: Variant in parts:
			if subject.contains("(" + str(part)) or subject.contains(", " + str(part)):
				return heading
	return ""


func _case_joint() -> void:
	print("\n── #4 a jointed part: held, or resting loose on a tile ──")
	await _bare()
	# On a 6 x 6 tile: a 2 x 2 tile under a part that takes studs is laid again
	# as the plate of its size (Assistant._studs_where_stood_on), and the base
	# is then clutched by it; 10202 has no plate of its size and stays smooth.
	var design: Dictionary = {"name": "Hinge on a tile", "description": "a hinge laid on a tile",
		"floor": "none", "bricks": [{"part": "10202", "color": 15, "x": -2, "y": 0, "z": -2},
			{"part": "3023", "color": 4, "x": 0, "y": 0, "z": 0, "section": "S"}],
		"sections": [{"name": "S", "x": 0, "y": 1, "z": 0, "hinge": "tilting", "axis": "x"}],
		"assemblies": [], "features": [], "subject": {"kind": "object", "is": "a hinge",
			"known_by": ["a tile", "a hinge", "a plate"]}}
	var said: String = await _call_as("j", "check_design", {"bricks": design["bricks"],
		"sections": design["sections"]})
	var under: String = _said_loose(said, ["3937"])
	_seen("joint: a 3937 hinge base laid on a smooth tile, check_design: loose said under \"%s\": %s"
		% [under, said.right(600).replace("\n", " | ")])
	_check("joint: a hinge base resting on a smooth tile, gripping nothing below, is said loose",
		not under.is_empty())
	# And the part #4 was for (toolfric2): a banana in the clip of the tile it
	# is on is held by that clip, held by the plate, never "held by nothing".
	var fruit: Array = [{"part": "3020", "color": 72, "x": 0, "y": 0, "z": 0},
		{"part": "15712", "color": 72, "x": 0, "y": 1, "z": 0, "name": "clip"},
		{"part": "33085", "color": 14, "name": "banana",
			"attach": {"to": "clip.clip[0]", "by": "bar[0]"}}]
	said = await _call_as("j", "check_design", {"bricks": fruit})
	var banana_loose: bool = not _said_loose(said, ["33085", "15712"]).is_empty()
	_seen("joint: a banana in a 15712's clip on a 2 x 4 plate, check_design: %s" % said.left(400)
		.replace("\n", " | "))
	_check("joint: a banana held by its tile's clip is not said loose", not banana_loose)


# -- unedited open and save, byte for byte -----------------------------------


func _case_bytes() -> void:
	print("\n── ten files opened, a design refused over each, saved: byte for byte ──")
	var names: Array = ["leocad.ldr", "lpub.ldr", "mlcad.ldr", "studio.ldr", "nest.mpd", "hands.mpd",
		"6054-1.mpd", "5540-1.mpd", "358-1.mpd", "8257-1.mpd"]
	var same: int = 0
	var as_read: int = 0
	var nothing := func() -> void:
		await _frames(1)
	for name: String in names:
		var want: PackedByteArray = await _save_unrefused(name, nothing)
		await _bare()
		var path: String = await _own_copy(name)
		if path.is_empty():
			continue
		var opened: int = int(_main.call("_open", path))
		await _frames(20)
		var s0: Dictionary = _state()
		var said: String = await _call_as("b", "submit_design", _floating("Floating %s" % name))
		var s1: Dictionary = _state()
		var got: PackedByteArray = await _person_save()
		_drop_saved()
		if not want.is_empty() and want == _source_bytes(name):
			as_read += 1
		_seen("%s: %d parts; after the refusal %s; unrefused vs the file %s; refused -> %s" % [name,
			opened, _bytes_said(got, want), _bytes_said(want, _source_bytes(name)),
			_same(s0, s1, ["title", "parts", "unsaved", "known"])])
		if got == want and not got.is_empty() \
				and _same(s0, s1, ["title", "parts", "unsaved", "known"]).is_empty():
			same += 1
	_check("bytes: each of %d files saved as with no design refused, the refusal changing nothing (%d)"
		% [names.size(), same], same == names.size())
	_seen("bytes: %d of %d saved unedited as their file was read (exactsave's, not this unit's)"
		% [as_read, names.size()])
