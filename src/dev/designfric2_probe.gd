## designfric2: dfrev's findings on designfric, asked as a session asks them
## (CommandSocket) and through the assistant's own reading, each a pass or a
## FAIL, so one run on the branch and one on e272f4e6b can be put side by side.
## Built on dfrev's probe (branch dfrev d99482d7a, dfrev_design_probe.gd).
##
##   godot --headless --path . --script src/dev/designfric2_probe.gd -- --designfric2_out=DIR --designfric2_tree=NAME
##
## F2  For every insert and frame NESTS seats, the rots attachment_points says
##     (of the frame and of the insert) are exactly the rots at which the insert,
##     given the frame's own x, y, z, is seated in it: at each of the frame's
##     four rots, standing up, on its front and on its left. Glass seated either
##     way round is never said to hang on a side. Of 60594's inserts nothing is
##     said (dfrev3 W1: the words were refused 40 of 40).
## F1  A pane given its window's x, y, z and rot in a section at an offset and
##     in one turned, put in by the same submit and added later by edit_model,
##     is seated in the window (dfrev's "nest in sections").
## L2  A pane of the person's own, moved by edit_model onto a window's place, is
##     seated as one added there is.
## F3  An undo and a redo of a design submitted again put the model back each
##     way. Parked after dfrev3, printed and not counted: a part moved onto one
##     built in the last step is built no earlier than it, and Tested's steps
##     test passes.
## L1  A copy of a sub-model a design puts down whole is given a step, and the
##     design's Undo takes that step back with the copy.
extends SceneTree

const CHAT := "probe-designfric2"
const WATCHDOG := 3000.0
const ACTOR := "probe-designfric2-copy"
var _main: Node
var _socket: CommandSocket
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _library: PartLibrary
var _assistant: Assistant
var _next: int = 0
var _out: String = ""
var _tree: String = ""
var _report: Dictionary = {}
var _passed: int = 0
var _failed: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String) -> String:
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--%s=" % name):
			return given.substr(name.length() + 3)
	return ""


func _ok(good: bool, label: String, detail: Variant = "") -> void:
	if good:
		_passed += 1
		print("  ok   %s" % label)
	else:
		_failed.append(label)
		print("  FAIL %s: %s" % [label, str(detail).left(600).replace("\n", " ")])


## A case of dfrev F3 (a resubmit's carried step follows what the part rests
## on now), parked after dfrev3: printed, never counted, so the gap still shows.
func _parked(good: bool, label: String, detail: Variant = "") -> void:
	(_report.get_or_add("parked", []) as Array).append({"label": label, "holds": good})
	print("  parked %s: %s" % [label, "holds" if good
		else "does not hold: %s" % str(detail).left(600).replace("\n", " ")])


func _run() -> void:
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("designfric2_probe: not finished in %d s" % int(WATCHDOG))
		_write()
		quit(1))
	_out = _arg("designfric2_out")
	_tree = _arg("designfric2_tree")
	if _out.is_empty():
		_out = "user://designfric2_probe"
	DirAccess.make_dir_recursive_absolute(_out)
	SaveTo.native = false
	Account.where = "user://probe_designfric2_session.json"
	Account._clear()
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")) and _main.get("_shell") != null and _main.get("_bar") != null:
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_library = _main.get("_library")
	_assistant = _main.get("_assistant")
	_socket = CommandSocket.new()
	_socket.assistant = _assistant
	_socket.app = _main
	_main.add_child(_socket)
	var account: Account = _main.get("_account")
	while account.state == Account.State.CHECKING:
		await account.changed
	await process_frame

	await _words_and_seats()
	await _nest_in_sections()
	await _moved_onto_frame()
	await _steps()
	await _copy_step_undone()
	_report["passed"] = _passed
	_report["failed"] = _failed
	_write()
	print("\ndesignfric2_probe (%s): %d ok, %d FAIL" % [_tree, _passed, _failed.size()])
	for label: String in _failed:
		print("  FAILED: %s" % label)
	_socket.stop()
	_main.queue_free()
	await process_frame
	quit(1 if not _failed.is_empty() else 0)


func _write() -> void:
	var file := FileAccess.open(_out.path_join("designfric2_%s.json" % _tree), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_report, " "))
	file.close()


# --- F2: the words against what is seated ------------------------------------


## The rots a sentence of attachment_points's "What nests in it" gives the
## insert, past the frame's: "its rot", "its rot + 3" (designfric2), or "and
## rot" and "rot + 2" (designfric's words).
static func _rots_said(sentence: String) -> Array:
	var found: Dictionary = {}
	if sentence.contains("its rot"):
		for hit: RegExMatch in RegEx.create_from_string("its rot(?: \\+ (\\d))?").search_all(sentence):
			found[int(hit.get_string(1)) if not hit.get_string(1).is_empty() else 0] = true
	else:
		if RegEx.create_from_string("and rot(?! \\+)").search(sentence) != null:
			found[0] = true
		for hit: RegExMatch in RegEx.create_from_string("rot \\+ (\\d)").search_all(sentence):
			found[int(hit.get_string(1))] = true
	var out: Array = found.keys()
	out.sort()
	return out


## The sentence of [param text]'s "What nests in it" that begins with [param
## key], to its full stop.
static func _sentence(text: String, key: String) -> String:
	var at: int = text.find("What nests in it")
	if at < 0:
		return ""
	var from: int = text.find(key, at)
	if from < 0:
		return ""
	var seat: int = text.find("seat it", from)
	var end: int = text.find(".", seat if seat >= 0 else from)
	return text.substr(from, (end if end >= 0 else text.length()) - from + 1)


## The world places of the frame (first) and the insert (second) _read_model
## gives [param bricks], and whether the insert is seated in the frame.
func _seated_read(bricks: Array) -> bool:
	var model: Assistant.Model = _assistant._read_model({"bricks": bricks})
	if model.placements.size() < 2:
		return false
	var at: Array = []
	for n: int in 2:
		var placement: Assistant.Placement = model.placements[n]
		var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
		if mesh == null:
			return false
		at.append(_assistant._transform(placement, mesh, model.section_for(placement)))
	return Assistant._seated_in(_library.resolve(str(bricks[1]["part"])), at[1],
		_library.resolve(str(bricks[0]["part"])), at[0])


## Frames whose inserts attachment_points says nothing of (Assistant.NEST_UNSAID):
## following the words for 60594's five was refused 40 of 40 (dfrev3 W1).
const UNSAID: Dictionary = {"60594": true}


func _words_and_seats() -> void:
	print("\nF2. what attachment_points says against what is seated")
	var pairs: Array = []
	var seen: Dictionary = {}
	for insert: String in Assistant.NESTS:
		for seat: Array in Assistant.NESTS[insert]:
			var key: String = "%s|%s" % [insert, seat[0]]
			if not seen.has(key):
				seen[key] = true
				pairs.append([insert, str(seat[0])])
	var rows: Array = []
	for pair: Array in pairs:
		var insert: String = pair[0]
		var frame: String = pair[1]
		var model: Assistant.Model = _assistant._read_model({"bricks": [
			{"part": frame, "x": 1, "y": 1, "z": 1}, {"part": insert, "x": 1, "y": 1, "z": 1}]})
		await _assistant._ensure_parts(model)
		var of_frame: String = await _say("attachment_points", {"part": frame, "x": 0, "y": 1, "z": 0})
		var of_insert: String = await _say("attachment_points", {"part": insert, "x": 0, "y": 1, "z": 0})
		var said_frame: String = _sentence(of_frame, insert + " (")
		var said_insert: String = _sentence(of_insert, "%s goes in %s" % [insert, frame])
		var rots: Array = _rots_said(said_frame)
		var wrong: Array = []
		for face: String in ["up", "front", "left"]:
			for rot: int in 4:
				var seats: Array = []
				for turn: int in 4:
					if _seated_read([
							{"part": frame, "color": 15, "x": 1, "y": 1, "z": 1, "rot": rot, "face": face},
							{"part": insert, "color": 47, "x": 1, "y": 1, "z": 1,
								"rot": (rot + turn) % 4, "face": face}]):
						seats.append(turn)
				if seats != rots:
					wrong.append("%s rot %d seats at +%s" % [face, rot, str(seats)])
		var label: String = "%s in %s" % [insert, frame]
		rows.append({"pair": label, "said": rots, "said_of_insert": _rots_said(said_insert),
			"words": said_frame, "wrong": wrong})
		if UNSAID.has(frame):
			_ok(said_frame.is_empty() and said_insert.is_empty(),
				"F2 %s: nothing is said of it (dfrev3 W1)" % label,
				"frame's: %s; insert's: %s" % [said_frame, said_insert])
			continue
		_ok(not said_frame.is_empty() and wrong.is_empty(),
			"F2 %s: the rots said (+%s) are the rots seated at every face and rot" % [label, str(rots)],
			"said: %s; %s" % [said_frame, "; ".join(PackedStringArray(wrong.slice(0, 4)))])
		_ok(_rots_said(said_insert) == rots, "F2 %s: the insert's words give the same rots" % label,
			"frame's +%s, insert's +%s: %s" % [str(rots), str(_rots_said(said_insert)), said_insert])
		var centred: bool = true
		for seat: Array in Assistant.NESTS[insert]:
			if str(seat[0]) == frame and int(seat[1]) != 0:
				centred = false
		if centred:
			_ok(not (said_frame.contains("left") or said_frame.contains("right")
					or said_frame.contains("hung")),
				"F2 %s: glass in the middle is not said to hang on a side" % label, said_frame)
	_report["words_and_seats"] = rows


# --- F1: a pane in a window of a section -------------------------------------


## dfrev's "nest in sections": a window in a section not at the model's
## origin, its pane given the window's own x, y, z and rot there, in one submit
## and added later by edit_model; beside them the same in the main model.
func _nest_in_sections() -> void:
	print("\nF1. a pane in a window of a section")
	var plate := {"part": "3958", "color": 15, "x": 0, "y": 0, "z": 0}
	var cases: Array = [
		["main model, one submit", [], "", 2.0, 1.0, 2.0, false],
		["main model, pane added after", [], "", 2.0, 1.0, 2.0, true],
		["section at 2,1,2, one submit", [{"name": "wall", "x": 2, "y": 1, "z": 2}], "wall", 0.0, 0.0, 0.0, false],
		["section at 2,1,2, pane added after", [{"name": "wall", "x": 2, "y": 1, "z": 2}], "wall", 0.0, 0.0, 0.0, true],
		["section at 2,1,2 yaw 90, one submit", [{"name": "wall", "x": 2, "y": 1, "z": 2, "yaw": 90}], "wall", 0.0, 0.0, 0.0, false],
		["section at 2,1,2 yaw 90, pane added after", [{"name": "wall", "x": 2, "y": 1, "z": 2, "yaw": 90}], "wall", 0.0, 0.0, 0.0, true],
		["section at 3,1,1 yaw 30, one submit", [{"name": "wall", "x": 3, "y": 1, "z": 1, "yaw": 30}], "wall", 0.0, 0.0, 0.0, false],
		["section at 3,1,1 yaw 30, pane added after", [{"name": "wall", "x": 3, "y": 1, "z": 1, "yaw": 30}], "wall", 0.0, 0.0, 0.0, true],
	]
	var rows: Array = []
	for one: Array in cases:
		await _say("clear_model", {})
		var frame := {"part": "60593", "color": 15, "x": one[3], "y": one[4], "z": one[5], "rot": 0}
		var pane := {"part": "60602", "color": 47, "x": one[3], "y": one[4], "z": one[5], "rot": 0}
		if not str(one[2]).is_empty():
			frame["section"] = one[2]
			pane["section"] = one[2]
		var bricks: Array = [plate, frame]
		if not bool(one[6]):
			bricks.append(pane)
		var said: String = await _say("submit_design", {"name": "designfric2 nest section",
			"floor": "none", "sections": one[1], "bricks": bricks})
		if bool(one[6]):
			said += "\n--- edit_model: " + await _say("edit_model", {"add": [pane]})
		var frame_id: int = _id_of("60593", 15)
		var pane_id: int = _id_of("60602", 47)
		var seated: bool = false
		var row: Dictionary = {"label": one[0], "parts": _world.brick_count(), "said": said.left(1500)}
		if frame_id != 0 and pane_id != 0:
			var f: BrickWorld.Brick = _world.get_brick(frame_id)
			var p: BrickWorld.Brick = _world.get_brick(pane_id)
			seated = Assistant._seated_in("60602", p.transform, "60593", f.transform)
			var fl: PackedFloat64Array = LdrModel.from_transform(f.transform)
			var pl: PackedFloat64Array = LdrModel.from_transform(p.transform)
			row["pane_minus_frame_ldu"] = [snappedf(pl[0] - fl[0], 0.01), snappedf(pl[1] - fl[1], 0.01),
				snappedf(pl[2] - fl[2], 0.01)]
		row["seated"] = seated
		rows.append(row)
		# A section turned 30° is beyond dfrev's cases: its window may not stand
		# on the plate's studs at all, which is no question of nesting. It is
		# asked only when the window was laid.
		if str(one[0]).contains("yaw 30") and frame_id == 0:
			print("  info %s: the window was not laid (%s)" % [one[0], said.left(200).replace("\n", " ")])
			continue
		_ok(seated, "F1 %s: the pane is seated in its window" % one[0],
			"frame %d pane %d, pane-frame %s; %s" % [frame_id, pane_id,
				str(row.get("pane_minus_frame_ldu", "")), said.left(400)])
	_report["nest_sections"] = rows


# --- L2: an insert of the person's own moved onto its frame ------------------


func _moved_onto_frame() -> void:
	print("\nL2. a pane of the person's own moved onto a window's place")
	await _say("clear_model", {})
	await _say("submit_design", {"name": "designfric2 moved pane", "floor": "none", "bricks": [
		{"part": "3958", "color": 15, "x": 0, "y": 0, "z": 0},
		{"part": "60593", "color": 15, "x": 1, "y": 1, "z": 1, "rot": 0}]})
	var mesh: Lbm.PartMesh = _library.mesh_for("60602")
	var at: Transform3D = _assistant._square_transform(Assistant.Placement.from_dict(
		{"part": "60602", "x": 5, "y": 1, "z": 1}), mesh)
	var pane_id: int = _world.add_brick("60602", 47, at)
	_builder.register(pane_id, "60602", at)
	var said: String = await _say("edit_model", {"move": [{"bricks": [pane_id], "dx": -4}]})
	var frame: BrickWorld.Brick = _world.get_brick(_id_of("60593", 15))
	var pane: BrickWorld.Brick = _world.get_brick(_id_of("60602", 47))
	var seated: bool = frame != null and pane != null and Assistant._seated_in("60602",
		pane.transform, "60593", frame.transform)
	_report["moved_onto_frame"] = {"said": said, "seated": seated}
	_ok(seated, "L2 a pane moved by edit_model onto its window's x, y, z is seated there", said)


# --- F3: steps across a second submit ------------------------------------------


func _snapshot() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var o: Vector3 = brick.transform.origin
		out.append({"part": brick.part_id, "color": brick.color_code,
			"at": "%d,%d,%d" % [roundi(o.x), roundi(o.y), roundi(o.z)], "step": brick.step,
			"group": brick.group, "unit": brick.unit})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return "%s %s %d" % [a["at"], a["part"], a["color"]] < "%s %s %d" % [b["at"], b["part"], b["color"]])
	return out


## The one brick of [param part] in [param colour], 0 for none.
func _id_of(part: String, colour: int) -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and _library.resolve(brick.part_id) == part \
				and brick.color_code == colour:
			return brick.id
	return 0


func _tested_steps() -> Dictionary:
	var steps: Array[Instructions.Step] = Instructions.plan(_world, _library,
		_store.scenery.duplicate(), {}, true)
	var found: Dictionary = await Tested.check(_world, _builder.lattice, _library, steps,
		_store.scenery, Working.Job.new())
	var tests: Dictionary = found.get("tests", {})
	return {"steps_ok": bool((tests.get("steps", {}) as Dictionary).get("ok", false)),
		"steps_why": str((tests.get("steps", {}) as Dictionary).get("why", ""))}


const D0: Array = [
	{"part": "3958", "color": 2, "x": 0, "y": 0, "z": 0},
	{"part": "3003", "color": 4, "x": 0, "y": 1, "z": 0, "name": "A"},
	{"part": "3003", "color": 1, "x": 2, "y": 1, "z": 0, "name": "B"},
	{"part": "3003", "color": 14, "x": 4, "y": 1, "z": 0, "name": "C"},
	{"part": "3003", "color": 15, "x": 0, "y": 1, "z": 4, "name": "E"},
	{"part": "3003", "color": 15, "x": 2, "y": 1, "z": 4, "name": "F"},
	{"part": "3003", "color": 15, "x": 4, "y": 1, "z": 4, "name": "G"},
	{"part": "3003", "color": 71, "x": 0, "y": 4, "z": 4, "name": "H"},
	{"part": "3003", "color": 71, "x": 4, "y": 4, "z": 4, "name": "I"},
]


func _design(changes: Dictionary, add: Array = []) -> Array:
	var out: Array = []
	for one: Dictionary in D0:
		var brick: Dictionary = one.duplicate()
		var named: String = str(brick.get("name", ""))
		brick.erase("name")
		if changes.has(named):
			var change: Variant = changes[named]
			if change == null:
				continue
			brick.merge(change as Dictionary, true)
		out.append(brick)
	out.append_array(add)
	return out


func _steps() -> void:
	print("\nF3. steps across a second submit")
	var record: Dictionary = {}
	_report["steps"] = record
	await _say("clear_model", {})
	record["submit1"] = await _say("submit_design", {"name": "designfric2 steps", "floor": "none",
		"bricks": _design({})})
	await _say("edit_steps", {"op": "list"})
	# B on a step of its own, the last: the part A is moved onto.
	record["to"] = await _say("edit_steps", {"op": "to", "bricks": [_id_of("3003", 1)], "step": 99})
	var count: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		count = maxi(count, brick.step + 1)
	for n: int in range(1, count + 1):
		await _say("edit_steps", {"op": "name", "step": n, "name": "Named %d" % n})
	record["list1"] = await _say("edit_steps", {"op": "list"})
	record["before"] = _snapshot()
	# Again: A moved up onto B, C recoloured, E a stud aside, F deleted, one new on C.
	record["submit2"] = await _say("submit_design", {"name": "designfric2 steps", "floor": "none",
		"bricks": _design({"A": {"x": 2, "y": 4, "z": 0}, "C": {"color": 2},
			"E": {"x": 1}, "F": null},
			[{"part": "3003", "color": 0, "x": 4, "y": 4, "z": 0}])})
	record["after"] = _snapshot()
	record["list2"] = await _say("edit_steps", {"op": "list"})
	var a: BrickWorld.Brick = _world.get_brick(_id_of("3003", 4))
	var b: BrickWorld.Brick = _world.get_brick(_id_of("3003", 1))
	var a_step: int = a.step if a != null else -9
	var b_step: int = b.step if b != null else -9
	record["a_on_b"] = {"a_step": a_step, "b_step": b_step}
	_parked(a != null and b != null and a_step >= b_step,
		"F3 A, moved onto B (B the last step), is built no earlier than B",
		"A step %d, B step %d; %s" % [a_step, b_step, str(record["list2"]).left(500)])
	# Every part built no earlier than each part under it.
	var early: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id) or brick.step < 0:
			continue
		var below: PackedInt32Array = BrickLattice.moved_by(_builder.lattice.boxes_of(brick.id),
			Vector3i(0, -1, 0))
		for other_id: int in _builder.lattice.blockers_boxes(below, brick.id, _store.scenery):
			var other: BrickWorld.Brick = _world.get_brick(other_id)
			if other != null and other.step > brick.step:
				early.append("%s %d (step %d) on %s %d (step %d)" % [brick.part_id, brick.color_code,
					brick.step, other.part_id, other.color_code, other.step])
	_parked(early.is_empty(), "F3 no part is built before a part it rests on", early)
	var tested: Dictionary = await _tested_steps()
	record["tested_after"] = tested
	_parked(bool(tested["steps_ok"]), "F3 Tested's steps test passes after the second submit",
		tested["steps_why"])
	record["undo"] = await _say("undo", {})
	var undone: Array = _snapshot()
	_ok(JSON.stringify(undone) == JSON.stringify(record["before"]),
		"F3 an undo of the second submit puts every part and step back",
		"before %s; after undo %s" % [JSON.stringify(record["before"]).left(300),
			JSON.stringify(undone).left(300)])
	record["redo"] = await _say("undo", {"redo": true})
	var redone: Array = _snapshot()
	_ok(JSON.stringify(redone) == JSON.stringify(record["after"]),
		"F3 a redo puts the second submit back, steps and all",
		"after %s; after redo %s" % [JSON.stringify(record["after"]).left(300),
			JSON.stringify(redone).left(300)])


# --- L1: a copy's step undone with the design --------------------------------


## The step _steps_carried gives a copy of a sub-model put down whole is in the
## design's step: an Undo of it takes the copy off and its step with it. A
## design's parts come down in no copy today, so the copy is made here as one
## would come (a part of "post#1" put down by the design's maker in its run).
func _copy_step_undone() -> void:
	print("\nL1. a copy's step undone with the design")
	var mark: Dictionary = ClaudeStep.mark(_builder, _world, _store.scenery, "designfric2 copy", ACTOR)
	var mesh: Lbm.PartMesh = _library.mesh_for("3003")
	var at: Transform3D = _assistant._square_transform(Assistant.Placement.from_dict(
		{"part": "3003", "x": 8, "y": 1, "z": 8}), mesh)
	var brick_id: int = int(Builder.by(Builder.begin(ACTOR), _world.add_brick.bind("3003", 25, at)))
	_builder.register(brick_id, "3003", at)
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	brick.group = "post"
	brick.unit = "post#1"
	var arity: int = -1
	for method: Dictionary in _assistant.get_method_list():
		if str(method["name"]) == "_steps_carried":
			arity = (method["args"] as Array).size()
	var args: Array = [PackedInt64Array([brick_id]), []]
	if arity >= 3:
		args.append(Builder.begin(ACTOR))
	_assistant.callv("_steps_carried", args)
	var given: bool = _world.unit_steps.has("post#1")
	_ok(given, "L1 the copy put down whole is given a step", _world.unit_steps)
	Builder.by(Builder.begin(ACTOR), func() -> bool:
		return ClaudeStep.record(_builder, _world, _store.scenery, mark, -1, false))
	_builder.undo(false)
	var gone: bool = _world.get_brick(brick_id) == null
	_ok(gone and not _world.unit_steps.has("post#1"),
		"L1 the design's Undo takes the copy off and its step with it",
		"brick gone %s, unit_steps %s" % [gone, str(_world.unit_steps)])
	_builder.redo()
	_ok(_world.unit_steps.has("post#1"), "L1 a redo gives the copy its step again", _world.unit_steps)
	_report["copy_step"] = {"arity": arity, "given": given}


# --- MCP -----------------------------------------------------------------------


func _say(tool: String, arguments: Dictionary) -> String:
	var said: String = await _one(tool, arguments)
	var job := RegEx.create_from_string("^Started job (\\d+)")
	var found: RegExMatch = job.search(said)
	var polls: int = 0
	while found != null and polls < 240:
		said = await _one("job", {"id": int(found.get_string(1))})
		polls += 1
		if not said.contains("is still going"):
			break
	return said


func _one(tool: String, arguments: Dictionary) -> String:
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
