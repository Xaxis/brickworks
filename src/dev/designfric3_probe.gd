## designfric3 (2026-11-30): a part and what holds it keep their steps when a
## person drags them. A person's drags in a model of the app's own saved steps, as the
## mouse makes them (Builder.lift_selection, Carry.show_moved, Builder.place),
## out of the step view and in it (the timeline open at the last step), and a
## design submitted again over MCP. Run on the tip and on pre261 from locked
## snapshots; each check prints "ok" or "FAIL", and RESULT lines carry the
## steps so the two runs can be read side by side.
##
##   godot --path . --resolution 1280x720 --script src/dev/designfric3_probe.gd
##   PROBE_SIZE=1280x720 tools/probe.sh designfric3_probe [--designfric3_tree=NAME]
##
## window   a window with its cap and its pane, and a second window of a later
##          step: the window, cap and pane dragged a stud (out of and in the
##          step view), every part keeping its step; the pane dragged into the
##          later window, built no earlier than it
## technic  a Technic brick with its pin and a brick on it, and a second Technic
##          brick of a later step: the three dragged a stud, every part keeping
##          its step; the pin dragged into the later brick, no earlier than it
## seat     a seated figure (hips, legs, torso, head) in a seat, and a second
##          seat of a later step: seat and figure dragged a stud, every part
##          keeping its step; the figure dragged into the later seat, no part of
##          it built before the seat (parked: as on pre261, dfrev3 L3)
## carry    a plate under a plate, dragged onto a later step's brick: it goes
##          to that step (the plate resting only on it going with it is parked
##          with dfrev F3)
## bridge   a brick dragged across a step-1 brick and a step-3 one keeps its
##          step (a person's own step, kept while anything holds it)
## design   a design whose bridging brick is recoloured and submitted again:
##          Undo puts every step back (its step-follow, dfrev F3, is parked)
## Each drag: Undo puts every step back, Redo as after; the share's steps test
## counts no more parts in the air after than before. A "parked" line is
## printed and never counted (designfric4, after dfrev3: author_steps.gd is
## pre261's again).
extends SceneTree

const CHAT := "probe-designfric3"
const WATCHDOG := 1500.0

var _main: Node
var _socket: CommandSocket
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _steps: StepsBar
var _shell: Shell
var _bar: ModelBar
var _next: int = 0
var _tree: String = ""
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String) -> String:
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--%s=" % name):
			return given.substr(name.length() + 3)
	return ""


func _check(what: String, good: bool, detail: Variant = null) -> bool:
	if good:
		print("  ok    %s" % what)
	else:
		_failures += 1
		print("  FAIL  %s%s" % [what, "" if detail == null else "  [%s]" % str(detail).left(400)])
	return good


## A case of what is parked ([param why]): printed, never counted, so the
## probe still shows the gap. designfric4 took author_steps.gd back to
## pre261's after dfrev3: a resubmit's step-follow (dfrev F3) and the carry-up
## that came with it are parked, and a figure dragged into a later seat is
## built before it as on pre261 (dfrev3 L3).
func _parked(what: String, good: bool, why: String, detail: Variant = null) -> void:
	print("  parked (%s) %s: %s%s" % [why, what, "holds" if good else "does not hold",
		"" if good or detail == null else "  [%s]" % str(detail).left(400)])


func _run() -> void:
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("designfric3_probe: not finished in %d s" % int(WATCHDOG))
		quit(2))
	if DisplayServer.get_name() == "headless":
		print("designfric3_probe: needs a window (the step view)")
		quit(1)
		return
	_tree = _arg("designfric3_tree")
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://probe_designfric3_session.json"
	Account._clear()
	Phone._on = 0
	Phone._wide = false
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")) and _main.get("_bar") != null:
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = true
	_steps = _main.get("_steps")
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	var account: Account = _main.get("_account")
	while account.state == Account.State.CHECKING:
		await account.changed
	await process_frame
	print("designfric3_probe on %s" % _tree)

	await _insert_case("window", WINDOW, ["60593|15", "3031|1", "60602|47"], Vector3(0, 0, 20),
		["60602|47"], Vector3(60, 0, 0), "60593|14")
	await _insert_case("technic", TECHNIC, ["3700|4", "3673|0", "3004|2"], Vector3(0, 0, 20),
		["3673|0"], Vector3(60, 0, 0), "3700|1")
	await _insert_case("seat", SEAT, ["4079|71", "973|4", "3815|72", "3816|5", "3817|6", "3626b|14"],
		Vector3(0, 0, 20), ["973|4", "3815|72", "3816|5", "3817|6", "3626b|14"], Vector3(60, 0, 0),
		"4079|0")
	await _carry()
	await _bridge()
	await _design()

	print("\ndesignfric3_probe (%s): %s" % [_tree, "%d FAILURE(S)" % _failures if _failures
		else "every case holds"])
	_socket.stop()
	quit(1 if _failures else 0)


# --- the models --------------------------------------------------------------------


## The 6 x 6 plate (step 1); window A on it (2), the plate capping it (3), A's
## pane (4); window B, of a later step (5).
const WINDOW := """0 Windows
0 Name: designfric3_window.ldr
0 Author: Brickworks

1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
0 STEP
1 15 -20 -72 10 1 0 0 0 1 0 0 0 1 60593.dat
0 STEP
1 1 -20 -80 0 1 0 0 0 1 0 0 0 1 3031.dat
0 STEP
1 47 -20 -72 10 1 0 0 0 1 0 0 0 1 60602.dat
0 STEP
1 14 40 -72 10 1 0 0 0 1 0 0 0 1 60593.dat
0 STEP
"""

## The plate (1); a Technic brick (2), the pin in its hole (3), a brick on it
## (4); a second Technic brick (5).
const TECHNIC := """0 Technic
0 Name: designfric3_technic.ldr
0 Author: Brickworks

1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
0 STEP
1 4 -20 -24 10 1 0 0 0 1 0 0 0 1 3700.dat
0 STEP
1 0 -20 -14 20 0 0 -1 0 1 0 1 0 0 3673.dat
0 STEP
1 2 -20 -48 10 1 0 0 0 1 0 0 0 1 3004.dat
0 STEP
1 1 40 -24 10 1 0 0 0 1 0 0 0 1 3700.dat
0 STEP
"""

## The plate (1); a seat (2), a figure seated in it as 928-1's pilot sits (3);
## a second seat (4).
const SEAT := """0 Seats
0 Name: designfric3_seat.ldr
0 Author: Brickworks

1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
0 STEP
1 71 -20 -8 0 1 0 0 0 1 0 0 0 1 4079.dat
0 STEP
1 4 -20 -62 0 1 0 0 0 1 0 0 0 1 973.dat
1 72 -20 -30 0 1 0 0 0 1 0 0 0 1 3815.dat
1 5 -20 -18 0 1 0 0 0 0 1 0 -1 0 3816.dat
1 6 -20 -18 0 1 0 0 0 0 1 0 -1 0 3817.dat
1 14 -20 -86 0 1 0 0 0 1 0 0 0 1 3626b.dat
0 STEP
1 0 40 -8 0 1 0 0 0 1 0 0 0 1 4079.dat
0 STEP
"""

## The plate (1); a brick (2) with a 2 x 2 plate on it (2); a 2 x 4 plate (3)
## resting only on that plate, reaching over a brick of a later step (4) a plate
## under it.
const CARRY := """0 Carry
0 Name: designfric3_carry.ldr
0 Author: Brickworks

1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
0 STEP
1 4 40 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
1 14 40 -32 0 1 0 0 0 1 0 0 0 1 3022.dat
0 STEP
1 1 20 -40 0 1 0 0 0 1 0 0 0 1 3020.dat
0 STEP
1 2 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
0 STEP
"""

## The plate and a brick L (1); a 2 x 4 brick on the plate (2); a brick R (3)
## beside L.
const BRIDGE := """0 Bridge
0 Name: designfric3_bridge.ldr
0 Author: Brickworks

1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
1 4 -40 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
0 STEP
1 14 20 -24 40 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
0 STEP
"""


# --- the cases ---------------------------------------------------------------------


## A holder with what sits in it and on it ([param whole]), dragged a stud
## out of the step view and in it; then [param inserts] dragged by [param into]
## into [param later], a holder of a later step.
func _insert_case(name: String, text: String, whole: Array, by: Vector3, inserts: Array,
		into: Vector3, later: String) -> void:
	print("\n%s" % name.to_upper())
	for in_view: bool in [false, true]:
		var label: String = "%s %s, dragged a stud %s" % [name, " + ".join(PackedStringArray(whole)),
			"in the step view" if in_view else "out of the step view"]
		if not await _opened(name, text):
			return
		var viewing: bool = await _view(in_view)
		if in_view:
			_check("%s: the timeline is open at the last step" % label, viewing)
		var before: Dictionary = _keyed()
		var air_before: int = await _air()
		var put: String = await _dragged(_ids_of(whole), by)
		var after: Dictionary = _keyed()
		var air_after: int = await _air()
		await _view(false)
		var undone: Dictionary = await _undo_redo()
		print("  RESULT %s: %s; before %s, after %s, air %d -> %d" % [label, put, before, after,
			air_before, air_after])
		_check("%s: put down (%s)" % [label, put], put == "put")
		_check("%s: every part keeps its step" % label, before == after, [before, after])
		_check("%s: no more parts in the air (%d, %d)" % [label, air_before, air_after],
			air_after <= air_before)
		_check("%s: Undo puts every step back, Redo as after" % label,
			undone["undone"] == before and undone["redone"] == after, undone)
	var label: String = "%s %s dragged into %s of a later step" % [name,
		" + ".join(PackedStringArray(inserts)), later]
	if not await _opened(name, text):
		return
	var before: Dictionary = _keyed()
	var air_before: int = await _air()
	var put: String = await _dragged(_ids_of(inserts), into)
	var after: Dictionary = _keyed()
	var air_after: int = await _air()
	var undone: Dictionary = await _undo_redo()
	print("  RESULT %s: %s; before %s, after %s, air %d -> %d" % [label, put, before, after,
		air_before, air_after])
	_check("%s: put down (%s)" % [label, put], put == "put")
	var early: Array = inserts.filter(func(key: String) -> bool:
		return int(after.get(key, -9)) < int(after.get(later, 99)))
	var what: String = "%s: no part of it built before %s (step %d)" % [label, later,
		int(after.get(later, -9)) + 1]
	if name == "seat":
		_parked(what, early.is_empty(), "live too, dfrev3 L3", after)
	else:
		_check(what, early.is_empty(), after)
	var others: Array = before.keys().filter(func(key: String) -> bool:
		return not inserts.has(key) and before[key] != after.get(key))
	_check("%s: no other part's step changes" % label, others.is_empty(), others)
	_check("%s: no more parts in the air (%d, %d)" % [label, air_before, air_after],
		air_after <= air_before)
	_check("%s: Undo puts every step back, Redo as after" % label,
		undone["undone"] == before and undone["redone"] == after, undone)


func _carry() -> void:
	print("\nCARRY")
	var label: String = "the 2 x 2 plate dragged onto the later brick, the plate on it"
	if not await _opened("carry", CARRY):
		return
	var before: Dictionary = _keyed()
	var air_before: int = await _air()
	var put: String = await _dragged(_ids_of(["3022|14"]), Vector3(-40, 0, 0))
	var after: Dictionary = _keyed()
	var air_after: int = await _air()
	var undone: Dictionary = await _undo_redo()
	print("  RESULT carry: %s; before %s, after %s, air %d -> %d" % [put, before, after, air_before,
		air_after])
	_check("%s: put down (%s)" % [label, put], put == "put")
	_check("%s: the dragged plate in the later brick's step (%d, %d)" % [label,
		int(after.get("3022|14", -9)) + 1, int(after.get("3003|2", -9)) + 1],
		int(after.get("3022|14", -9)) >= int(after.get("3003|2", 99)))
	_parked("%s: the plate resting only on it carried up, no earlier (%d, %d)" % [label,
		int(after.get("3020|1", -9)) + 1, int(after.get("3022|14", -9)) + 1],
		int(after.get("3020|1", -9)) >= int(after.get("3022|14", 99)), "with dfrev F3")
	var others: Array = before.keys().filter(func(key: String) -> bool:
		return not ["3022|14", "3020|1"].has(key) and before[key] != after.get(key))
	_check("%s: no other part's step changes" % label, others.is_empty(), others)
	_parked("%s: no more parts in the air (%d, %d)" % [label, air_before, air_after],
		air_after <= air_before, "with dfrev F3")
	_check("%s: Undo puts every step back, Redo as after" % label,
		undone["undone"] == before and undone["redone"] == after, undone)


func _bridge() -> void:
	print("\nBRIDGE")
	var label: String = "a 2 x 4 brick dragged across a step-1 brick and a step-3 one"
	if not await _opened("bridge", BRIDGE):
		return
	var before: Dictionary = _keyed()
	# In the world's axes, LDraw's y and z turned over (LdrModel.from_transform):
	# up a brick and back two studs. Given LDraw's (-40, -24, -40) it went down
	# into the plate, "not shown there", and the case asked nothing.
	var put: String = await _dragged(_ids_of(["3001|14"]), Vector3(-40, 24, 40))
	var after: Dictionary = _keyed()
	var undone: Dictionary = await _undo_redo()
	print("  RESULT bridge: %s; before %s, after %s" % [put, before, after])
	_check("%s: put down (%s)" % [label, put], put == "put")
	_check("%s: keeps its step, held by the step-1 brick" % label, before == after, [before, after])
	_check("%s: Undo puts every step back, Redo as after" % label,
		undone["undone"] == before and undone["redone"] == after, undone)


## A design: a plate, two bricks L and R side by side, a 2 x 4 brick B across
## them, a 2 x 2 plate T on B. R is put in a last step of its own; then the same
## design is submitted with B recoloured.
func _design() -> void:
	print("\nDESIGN")
	await _say("clear_model", {})
	var first: String = await _say("submit_design", {"name": "designfric3 bridge", "floor": "none",
		"bricks": _bridge_design(15)})
	if _ids_of(["3001|15"]).size() != 1:
		_check("design: laid", false, first.left(300))
		return
	await _say("edit_steps", {"op": "to", "bricks": _ids_of(["3003|1"]), "step": 99})
	var top: int = 0
	for step: Variant in _keyed().values():
		top = maxi(top, int(step) + 1)
	for n: int in range(1, top + 1):
		await _say("edit_steps", {"op": "name", "step": n, "name": "Named %d" % n})
	var before: Dictionary = _keyed()
	var list_before: String = await _say("edit_steps", {"op": "list"})
	var again: String = await _say("submit_design", {"name": "designfric3 bridge", "floor": "none",
		"bricks": _bridge_design(14)})
	var after: Dictionary = _keyed()
	var list_after: String = await _say("edit_steps", {"op": "list"})
	var undo: String = await _say("undo", {})
	var undone: Dictionary = _keyed()
	print("  RESULT design: before %s, after %s, undone %s" % [before, after, undone])
	print("    list before: %s" % list_before.left(300).replace("\n", " | "))
	print("    list after:  %s" % list_after.left(300).replace("\n", " | "))
	var b: int = int(after.get("3001|14", -9))
	var t: int = int(after.get("3022|2", -9))
	var r: int = int(after.get("3003|1", 99))
	_parked("design: the recoloured brick across L and R in no step before R (%d, %d)" % [b + 1, r + 1],
		b >= r, "dfrev F3", again.left(300))
	_parked("design: the plate on it carried up, no earlier than it (%d, %d)" % [t + 1, b + 1], t >= b,
		"dfrev F3")
	_check("design: Undo puts every step back (%s)" % undo.left(120), undone == before,
		[before, undone])


func _bridge_design(colour: int) -> Array:
	return [{"part": "3958", "color": 7, "x": 0, "y": 0, "z": 0},
		{"part": "3003", "color": 4, "x": 0, "y": 1, "z": 0},
		{"part": "3003", "color": 1, "x": 2, "y": 1, "z": 0},
		{"part": "3001", "color": colour, "x": 0, "y": 4, "z": 0},
		{"part": "3022", "color": 2, "x": 0, "y": 7, "z": 0}]


# --- reading and acting ------------------------------------------------------------


## Each part's step by "part|colour" (each unique in these models).
func _keyed() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out["%s|%d" % [brick.part_id.get_basename(), brick.color_code]] = brick.step
	return out


func _ids_of(keys: Array) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) \
				and keys.has("%s|%d" % [brick.part_id.get_basename(), brick.color_code]):
			out.append(brick.id)
	return out


func _opened(name: String, text: String) -> bool:
	var called: String = "DESIGNFRIC3 %s" % name
	_forget(called)
	var path: String = ModelStore.saved_path(called)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	if _steps.is_playing_back():
		_steps.stop()
	_main.call("clear_model")
	await _frames(4)
	var placed: int = await _bar.open_with_progress(path)
	_bar.opened.emit(placed)
	await _frames(10)
	return _check("%s: opens in its saved steps (%s), %d parts" % [name, _world.get("steps_own"),
		_keyed().size()], _world.get("steps_own") == true)


## The timeline opened at the last step ([param on]) or put away: whether it
## is as asked.
func _view(on: bool) -> bool:
	if not on:
		if _steps.is_playing_back():
			_steps.stop()
		await _frames(4)
		return not _steps.is_playing_back()
	if not _steps.is_playing_back():
		_shell.run("timeline")
	for _n: int in 600:
		if _steps.is_playing_back() and not _steps.is_starting():
			break
		await process_frame
	await _frames(6)
	_steps.to_end()
	await _frames(6)
	_builder.clear_selection()
	return _steps.is_playing_back()


func _undo_redo() -> Dictionary:
	_builder.undo()
	await _frames(3)
	var undone: Dictionary = _keyed()
	_builder.redo()
	await _frames(3)
	return {"undone": undone, "redone": _keyed()}


## The share's steps test on the model as it is: how many parts it says are
## put down in the air.
func _air() -> int:
	var text: String = _store.to_text(_store.title, true)
	var tested: Dictionary = (await SharedPages.attach_tested(text, _world.library, _store))["tested"]
	var tests: Dictionary = tested.get("tests", {})
	if not tests.has("steps") or bool((tests["steps"] as Dictionary).get("ok", false)):
		return 0
	var said: Array = Tested.said_all.get("steps", [])
	return said.filter(func(line: Variant) -> bool: return str(line).ends_with("in the air")).size()


## [param ids] picked up and put down [param by] further, as the mouse drags
## parts: "put", or the stage that refused it.
func _dragged(ids: Array, by: Vector3) -> String:
	if ids.is_empty():
		return "nothing to drag"
	_builder.clear_selection()
	for id: int in ids:
		_builder.selection[id] = true
	if _builder.lift_selection() == 0:
		return "not lifted"
	var carry: Carry = _builder.carrying
	carry.stand_where_lifted(_builder.lattice, _builder)
	carry.pin()
	if not carry.show_moved(Transform3D(Basis.IDENTITY, by), _builder.lattice, _builder):
		_builder.cancel_carry()
		await _frames(1)
		return "not shown there"
	if _builder.place() == 0:
		_builder.cancel_carry()
		await _frames(1)
		return "not put down"
	_main.call("_on_model_edited")
	await _frames(3)
	return "put"


func _forget(name: String) -> void:
	DirAccess.remove_absolute(ModelStore.saved_path(name))
	var folder: String = ModelVersions.folder(ModelStore._safe_name(name))
	if DirAccess.dir_exists_absolute(folder):
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)


func _say(tool: String, arguments: Dictionary) -> String:
	var said: String = await _call(tool, arguments)
	var job := RegEx.create_from_string("^Started job (\\d+)")
	var found: RegExMatch = job.search(said)
	var polls: int = 0
	while found != null and polls < 240:
		said = await _call("job", {"id": int(found.get_string(1))})
		polls += 1
		if not said.contains("is still going"):
			break
	return said


func _call(tool: String, arguments: Dictionary) -> String:
	_next += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _next,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments,
			"_meta": {CommandSocket.CHAT_KEY: {"chat": CHAT}}}})
	var text := PackedStringArray()
	for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		if str((block as Dictionary).get("type", "")) == "text":
			text.append(str((block as Dictionary).get("text", "")))
	return "\n".join(text)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
