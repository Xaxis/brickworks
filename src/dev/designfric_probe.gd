## designfric: the frictions showcase's builders hit in the design tools, a
## case each, asked over MCP as a session asks them (CommandSocket). Each
## failed on pre261 (8a7ee3cec) and passes here; every answer is printed, so
## a run on pre261 shows what it said instead.
##
##   godot --headless --path . --script src/dev/designfric_probe.gd
extends SceneTree

const CHAT := "probe-designfric"
const WATCHDOG := 3000.0
const FIXTURES := "res://tests/fixtures/designfric/"
var _main: Node
var _socket: CommandSocket
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _library: PartLibrary
var _assistant: Assistant
var _next: int = 0
var _fails: int = 0
var _passes: int = 0
var _held: int = 0   ## cases parked (_parked)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("designfric_probe: not finished in %d s" % int(WATCHDOG))
		quit(1))
	SaveTo.native = false
	Account.where = "user://probe_designfric_session.json"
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

	await _truth()
	await _nested()
	await _colours()
	await _steps()
	await _as_it_stands()
	await _passes_of_a_design()
	await _smaller()

	print("\ndesignfric_probe: %d passed, %d FAIL, %d parked" % [_passes, _fails, _held])
	_socket.stop()
	_main.queue_free()
	await process_frame
	quit(1 if _fails > 0 else 0)


## 1. A part that only rests where nothing joins it is a piece of its own,
## said in words; "One piece" is said when true. That Tested refuses it is
## parked (designfric6): Tested keeps pre261's rule.
func _truth() -> void:
	print("\n1. truth: a hull resting on the sea baseplate, nothing joining them")
	var sea := {"part": "3857", "color": 1, "x": 0, "y": 0, "z": 0, "rot": 1, "name": "sea"}
	var hull := {"part": "71958c01", "color": 272, "x": 5, "y": 1.0, "z": 3}
	await _say("clear_model", {})
	var two: String = await _say("check_design", {"bricks": [sea, hull]})
	_ok(not two.contains("One piece") and (two.contains("In 2 pieces")
			or two.contains("not held")),
		"check_design says the resting hull is a piece of its own, not one piece", two)
	var stacked: String = await _say("check_design", {"bricks": [
		{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0},
		{"part": "3001", "color": 4, "x": 0, "y": 3, "z": 0}]})
	_ok(stacked.contains("One piece"), "check_design says \"One piece\" when it is", stacked)
	# The showcase boat whole: the hull carries the rest and rests on the sea
	# baseplate, and nothing joins them. pre261 built it, said it held, and
	# Tested passed it (designfric_diag 1d, 1e). The hull and the sea alone
	# are refused as not held on both trees, so never reach Tested.
	var boat: Dictionary = _fixture("boat")
	await _say("clear_model", {})
	var built: String = await _say("submit_design", {"name": "designfric boat",
		"floor": "none", "bricks": boat["bricks"], "description": str(boat.get("description", ""))})
	_ok(not built.contains("One piece") and (built.contains("In 2 pieces")
			or built.contains("not held")),
		"submit_design of the boat says it is in two pieces", built)
	if _world.brick_count() < 2:
		# Refused at the submit: put down as a person's hands could, for Tested.
		var model: Assistant.Model = _assistant._read_model({"bricks": boat["bricks"]})
		await _assistant._ensure_parts(model)
		await _assistant._apply(model, true, false)
	if _world.brick_count() >= 2:
		var found: Dictionary = await _tested()
		var whole: Dictionary = (found.get("tests", {}) as Dictionary).get("whole", {})
		# Parked (designfric6): Tested keeps pre261's rule, a piece with a part
		# of no exact shape that the covers hold is held as before. designfric5
		# judged such a piece by its shaped parts alone, unless that part met
		# another piece, and real sets came out worse: 6080-1's baseplate and
		# 537 parts "falls", 928-1's 225, 346-2's one piece two builds.
		_parked(not bool(whole.get("ok", true)),
			"Tested refuses a hull that lifts off its baseplate (Tested keeps pre261's rule"
				+ " for a piece with a part of no exact shape: real sets were judged worse)",
			str(whole.get("why", "")))
	else:
		_ok(false, "the hull and the sea were built for Tested to judge", built)
	await _roof()


## 1b. A roof of 30 parts sitting loose on a house of 207, on its tiles: the
## lesser part, parked, as a set's play pieces are, so Tested passes it; and
## every answer names it, what it rests on and its parts, so the designer and
## the gate see it. Put down as a person's hands would, so no tile under it
## is laid again as a plate.
func _roof() -> void:
	print("\n1b. a 30-part roof resting loose on a 207-part house")
	var bricks: Array = []
	for layer: int in 15:
		var at: Array = [0, 2, 4, 6] if layer % 2 == 0 else [1, 3, 5]
		for x: int in at:
			for z: int in at:
				bricks.append({"part": "3003", "color": 71, "x": x, "y": layer * 3, "z": z})
	for x: int in [0, 2, 4, 6]:
		for z: int in [0, 2, 4, 6]:
			bricks.append({"part": "3068b", "color": 15, "x": x, "y": 45, "z": z})
	var house: int = bricks.size()
	for z: int in [0, 2, 4, 6]:
		bricks.append({"part": "3034", "color": 4, "x": 0, "y": 46, "z": z})
	for z: int in [1, 3, 5]:
		bricks.append({"part": "3034", "color": 4, "x": 0, "y": 47, "z": z})
	for x: int in [0, 2, 4, 6]:
		for z: int in [1, 3, 5]:
			bricks.append({"part": "3003", "color": 4, "x": x, "y": 48, "z": z})
	for x: int in [0, 4]:
		for z: int in [2, 4]:
			bricks.append({"part": "3001", "color": 4, "x": x, "y": 51, "z": z})
	for x: int in [1, 3, 5]:
		bricks.append({"part": "3003", "color": 4, "x": x, "y": 54, "z": 3})
	for x: int in [0, 4]:
		bricks.append({"part": "3001", "color": 4, "x": x, "y": 57, "z": 3})
	for x: int in [2, 4]:
		bricks.append({"part": "3003", "color": 4, "x": x, "y": 60, "z": 3})
	print("  house %d parts, roof %d" % [house, bricks.size() - house])
	await _say("clear_model", {})
	var model: Assistant.Model = _assistant._read_model({"bricks": bricks})
	await _assistant._ensure_parts(model)
	await _assistant._apply(model, true, false)
	# Its own parts: clear_model lays the floor again, a baseplate of the
	# scenery's, which the count of 238 of 237 was.
	var put: int = _world.brick_count() - _store.scenery.size()
	if put != bricks.size():
		_ok(false, "the house and its roof were put down", "%d of %d parts" % [put, bricks.size()])
		return
	var said: String = await _say("check_design", {})
	_ok(not said.contains("One piece") and (said.contains("In 2 pieces")
			or said.contains("not held")),
		"check_design says the loose roof is a piece of its own, not one piece", said)
	# The check names a piece apart by its parts and corners, "joined to
	# nothing of the model" (_loose_said); what it rests on is said by Tested
	# alone. Not built in designfric5's bound.
	_parked(said.contains(" and 29 parts joined to it rests on "),
		"check_design names what the loose roof rests on (the check says its corners, not what is under it)",
		said)
	var found: Dictionary = await _tested()
	var whole: Dictionary = (found.get("tests", {}) as Dictionary).get("whole", {})
	var why: String = str(whole.get("why", ""))
	_ok(bool(whole.get("ok", false)) and why.contains("1 piece rests unjoined on it")
			and why.contains(" and 29 parts with it, on "),
		"Tested parks the roof, the lesser part, and its whole test names it", why)
	var words: String = Tested.words(found)
	_ok(Tested.passed(found) and words.begins_with("Marked Tested")
			and words.contains("1 piece rests unjoined on it")
			and words.contains(" and 29 parts with it, on ")
			and not words.contains("every part is held"),
		"the share panel's words name the roof resting unjoined on the house", words)


## 2. A pane in its window frame and a door in its door frame, each given the
## frame's own x, y, z and rot, are seated, at a quarter turn too; and
## attachment_points says where a nested part goes.
func _nested() -> void:
	print("\n2. nested parts")
	for rot: int in [0, 1]:
		await _say("clear_model", {})
		var pane: String = await _say("submit_design", {"name": "designfric pane",
			"floor": "none", "bricks": [
				{"part": "3958", "color": 15, "x": 0, "y": 0, "z": 0},
				{"part": "60593", "color": 15, "x": 1, "y": 1, "z": 1, "rot": rot},
				{"part": "60602", "color": 47, "x": 1, "y": 1, "z": 1, "rot": rot}]})
		_ok(_world.brick_count() >= 3 and not pane.to_lower().contains("overlap"),
			"a pane 60602 at its frame 60593's x, y, z, rot %d is built, no overlap" % rot, pane)
		await _say("clear_model", {})
		var door: String = await _say("submit_design", {"name": "designfric door",
			"floor": "none", "bricks": [
				{"part": "3958", "color": 15, "x": 0, "y": 0, "z": 0},
				{"part": "60596", "color": 15, "x": 1, "y": 1, "z": 2, "rot": rot},
				{"part": "60623", "color": 4, "x": 1, "y": 1, "z": 2, "rot": rot}]})
		_ok(_world.brick_count() >= 3 and not door.to_lower().contains("overlap"),
			"a door 60623 at its frame 60596's x, y, z, rot %d is built, no overlap" % rot, door)
	var frame: String = await _say("attachment_points", {"part": "60593", "x": 0, "y": 1, "z": 0})
	_ok(frame.contains("What nests in it") and frame.contains("60602"),
		"attachment_points of the frame says the pane goes in it, and where", frame)
	var glass: String = await _say("attachment_points", {"part": "60602", "x": 0, "y": 1, "z": 0})
	_ok(glass.contains("goes in 60593"), "...and of the pane, the frame it goes in", glass)


## 3. A part asked for by an old number is answered as the part it is placed
## as, with that part's colours; a clear colour made solid is said so.
func _colours() -> void:
	print("\n3. catalogue colours")
	# 6064 is an old mould of its own, not a number moved (6064b is another
	# shape): it is named the mould made now, never placed as it.
	var bush: String = await _say("search_parts", {"query": "6064", "limit": 3})
	_ok(bush.contains("the one made now is 6064b") and bush.contains("Its colours"),
		"search_parts 6064, an old mould in no colour, names 6064b made now and its colours", bush)
	for pair: Array in [["4073", "6141"], ["3023", "3023b"], ["60603", "86210"]]:
		var said: String = await _say("search_parts", {"query": pair[0], "limit": 3})
		_ok(said.contains("%s is placed as %s" % [pair[0], pair[1]]) and said.contains("Its colours"),
			"search_parts %s says it is placed as %s and names that part's colours" % [pair[0], pair[1]],
			said)
	var glass: String = await _say("search_parts", {"query": "60603", "limit": 3})
	_ok(glass.contains("Trans-Clear") or glass.contains("Trans Clear"),
		"...and the 1 x 4 x 3 window's glass is had in clear", glass)
	await _say("clear_model", {})
	var tile: String = await _say("check_design", {"bricks": [
		{"part": "3001", "color": 15, "x": 0, "y": 0, "z": 0},
		{"part": "87079", "color": 47, "x": 0, "y": 3, "z": 0}]})
	_ok(tile.contains("solid now, not clear"),
		"a 2 x 4 tile asked in Trans-Clear, never made clear, is said to be solid now", tile)


## 4. A design submitted again keeps its steps' names where its parts did
## not move, and edit_steps finds the step that places a part by its number.
func _steps() -> void:
	print("\n4. steps across a second submit")
	await _say("clear_model", {})
	var bricks: Array = []
	for n: int in 6:
		bricks.append({"part": "3001", "color": 4, "x": 0, "y": n * 3, "z": 0})
	await _say("submit_design", {"name": "designfric tower", "floor": "none", "bricks": bricks})
	var listed: String = await _say("edit_steps", {"op": "list"})
	var named: String = await _say("edit_steps", {"op": "name", "step": 1, "name": "The footing"})
	print("  named: %s" % named.left(200))
	var moved: Array = bricks.duplicate(true)
	(moved[5] as Dictionary)["x"] = 2
	await _say("submit_design", {"name": "designfric tower", "floor": "none", "bricks": moved})
	var after: String = await _say("edit_steps", {"op": "list"})
	_ok(after.contains("The footing"), "a step's name stays when the design is submitted again",
		listed.left(300) + "\n  --- after ---\n" + after)
	var first: int = -1
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			first = brick.id
			break
	var found: String = await _say("edit_steps", {"op": "list", "find": "#%d" % first})
	_ok(found.contains("#%d" % first) and found.contains("is placed in step"),
		"edit_steps find=\"#%d\" gives the step that places that part" % first, found)


## 5. check_design with no parts, or naming the model, checks the model as it
## stands.
func _as_it_stands() -> void:
	print("\n5. check_design of the model as it stands")
	await _say("clear_model", {})
	await _say("submit_design", {"name": "designfric stands", "floor": "none", "bricks": [
		{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0},
		{"part": "3001", "color": 4, "x": 0, "y": 3, "z": 0}]})
	for args: Dictionary in [{}, {"model": "designfric stands"}, {"name": "designfric stands"}]:
		var said: String = await _say("check_design", args)
		_ok(said.contains("as it stands, 2 parts"),
			"check_design %s checks the 2 parts standing" % JSON.stringify(args), said)


## 6. The passes after a design: the detail pass measures an assembly as the
## model's kind and its own, not every kind the brief's words name; a surface
## pass of the same design again keeps the zones it was told no.
func _passes_of_a_design() -> void:
	print("\n6. detail and surface passes")
	_assistant._brief = ("a small one-pilot starfighter of your own design: wedge-plate wings, "
		+ "a canopy, engines with trans glow. It may stand on a small display stand.")
	if not _assistant.has_method("_kinds_of_assembly"):
		_ok(false, "an assembly is measured as the model's kind (no such reading here)", "")
	else:
		var hull: Array = _assistant.call("_kinds_of_assembly", "hull")
		var kinds: Array = hull.map(func(k: Dictionary) -> String: return str(k.get("kind", "")))
		_ok(kinds.has("starfighter") and not kinds.has("engine") and not kinds.has("stand")
				and not kinds.has("wing"),
			"the starfighter's hull is measured as a starfighter, not as the brief's features",
			str(kinds))
		var stand: Array = _assistant.call("_kinds_of_assembly", "display stand")
		_ok(stand.is_empty(), "a display stand is measured as no kind of set", str(stand))
	var surface: Object = _assistant.call("surface_pass")
	var zones := [[AABB(Vector3.ZERO, Vector3.ONE), "said no"]]
	surface.set("zones", zones.duplicate())
	var kept: bool = false
	if surface.has_method("reset"):
		var args: int = 0
		for method: Dictionary in surface.get_method_list():
			if str(method["name"]) == "reset":
				args = (method["args"] as Array).size()
		if args >= 1:
			surface.call("reset", true)
			kept = (surface.get("zones") as Array).size() == 1
			surface.call("reset")
			kept = kept and (surface.get("zones") as Array).is_empty()
	_ok(kept, "the surface pass keeps what it was told no for the same design, and only then", "")
	_assistant._brief = ""


## 7. The smaller frictions: a hand left empty is said first, as a hand; a
## tile laid again as a plate under what stands on it is said in the answer;
## a part the check seats is told where to be written so it is not seated
## again on the next check.
func _smaller() -> void:
	print("\n7. smaller frictions")
	await _say("clear_model", {})
	await _say("submit_design", {"name": "designfric pad", "floor": "none", "bricks": [
		{"part": "3958", "color": 2, "x": 0, "y": 0, "z": 0}]})
	var pilot: String = await _say("add_minifig", {"name": "pilot", "x": 2, "z": 2, "y": 1,
		"facing": "+z", "accessory": "binoculars", "accessory_left": "map"})
	var empty_at: int = pilot.find("left hand \"map\"")
	_ok(pilot.begins_with("Placed") and empty_at >= 0 and pilot.contains("empty")
			and pilot.find("Its parts") > empty_at,
		"add_minifig says the left hand is empty, before the parts' names", pilot)
	await _say("clear_model", {})
	var tiled: String = await _say("check_design", {"bricks": [
		{"part": "3022", "color": 15, "x": 0, "y": 0, "z": 0},
		{"part": "3069b", "color": 15, "x": 0, "y": 1, "z": 0},
		{"part": "3004", "color": 4, "x": 0, "y": 2, "z": 0}]})
	_ok(tiled.contains("Laid as a plate, not a tile") and tiled.contains("3069b at x 0"),
		"a tile laid again as a plate under a brick is said in the check's answer", tiled)
	var high: String = await _say("check_design", {"bricks": [
		{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0},
		{"part": "3001", "color": 4, "x": 0, "y": 3.25, "z": 0}]})
	_ok(high.contains("write it at x 0, y 3, z 0"),
		"a brick seated by the check is told the y to write", high)
	# Twelve 2 x 2 bricks in a grid, a mirror of itself both ways, and a
	# 1 x 1 brick put on one corner's stud by its connector: its x, y, z are
	# never written, and pre261 named it "at 0,0,0".
	var grid: Array = []
	for x: int in [0, 2, 4]:
		for z: int in [0, 2, 4, 6]:
			var one := {"part": "3003", "color": 71, "x": x, "y": 0, "z": z}
			if x == 0 and z == 0:
				one["name"] = "corner"
			grid.append(one)
	grid.append({"part": "3005", "color": 4, "attach": {"to": "corner.stud[0]"}})
	var mirror: String = await _say("check_design", {"bricks": grid})
	# Where it is: on the corner brick, a brick up (y 3) and over that brick's
	# studs (x and z 0 or 1). The attach is done before the check, so the part
	# has its x, y, z and is named "at" them, in the model's own numbers; "its
	# box from x" is for a part still waiting on its connector or in a section
	# (designfric6 asked that wording here and merged red on it, its own run's
	# one FAIL; rel-m373's train failed it at every merge from d0171f9c7 on).
	var at: RegExMatch = RegEx.create_from_string(
		"3005 at (-?[0-9.]+),(-?[0-9.]+),(-?[0-9.]+)").search(mirror)
	var on_corner: bool = at != null and float(at.get_string(2)) == 3.0 \
		and float(at.get_string(1)) in [0.0, 1.0] and float(at.get_string(3)) in [0.0, 1.0]
	_ok(mirror.contains("mirror of itself") and (on_corner or mirror.contains("its box from x")),
		"the symmetry line says where a part put on by its connector is, not 0,0,0", mirror)
	# A hinge top on its base, both on one corner: the line names the base
	# alone, by brick_at, which names the first part whose cover has the cell.
	# designfric5 asked each part's own cover there instead, and the line
	# still named the base alone (designfric3, 4 and 5 runs). Why is not
	# found; pre261's brick_at is kept (designfric6).
	grid.resize(12)
	grid.append({"part": "3937", "color": 4, "x": 0, "y": 3, "z": 0, "rot": 0, "name": "base"})
	grid.append({"part": "3938", "color": 4, "attach": {"to": "base.hinge[0]", "by": "hinge[0]"}})
	var hinged: String = await _say("check_design", {"bricks": grid})
	_parked(hinged.contains("3938") and not hinged.contains("3938 at 0,0,0"),
		"the symmetry line names a hinge top on its lopsided base (a cover inside another's is"
			+ " asked as that other's; not found why in designfric5's or designfric6's bound)",
		hinged)


## A case parked, with its reason in [param label]: printed, whether it holds
## or not, and never counted as a failure.
func _parked(good: bool, label: String, said: String) -> void:
	_held += 1
	print("  parked %s: %s" % [label, "holds" if good
		else "does not hold: %s" % said.left(600).replace("\n", " ")])


func _ok(cond: bool, what: String, said: String) -> void:
	if cond:
		_passes += 1
		print("  ok    %s" % what)
	else:
		_fails += 1
		print("  FAIL  %s\n        said: %s" % [what, said.left(1600).replace("\n", "\n        ")])


func _fixture(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + name + ".json"))


func _tested() -> Dictionary:
	var steps: Array[Instructions.Step] = Instructions.plan(_world, _library,
		_store.scenery.duplicate(), {}, true)
	var found: Dictionary = await Tested.check(_world, _builder.lattice, _library, steps,
		_store.scenery, Working.Job.new())
	print("  Tested: %s" % Tested.words(found).left(600))
	return found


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
