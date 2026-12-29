## A finished model is detailed one assembly at a time.
##
##   godot --headless --path . --script src/dev/detail_probe.gd
##
## The one detailing pass a design got was the whole-model look, and that
## pass moved a castle from 20 shapes to 30 — but it framed a gatehouse,
## four towers and four walls in one picture and asked one question about
## all of them. Now each assembly the design names comes back to it close
## up, measured, with the parts real sets of its kind use that it lacks.
##
## Driven through the loop's own _on_response with replies written here,
## so the whole sequence runs without the network: a submission naming
## two assemblies, the whole look, each assembly in turn, and the end.
extends SceneTree


## The loop with the request taken out. Everything else is the real one.
class Offline extends Assistant:
	var sent: int = 0

	func _send() -> void:
		sent += 1


var _failures: int = 0
var _notes: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var library := PartLibrary.new()
	if not library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	var world := BrickWorld.new()
	world.library = library
	root.add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = library
	root.add_child(builder)
	var assistant := Offline.new()
	assistant.library = library
	assistant.world = world
	assistant.builder = builder
	root.add_child(assistant)
	assistant.progress.connect(func(note: String) -> void: _notes.append(note))
	var ended: Array = []
	assistant.finished.connect(func(ok: bool, summary: String) -> void:
		ended.append([ok, summary]))
	await process_frame

	# What _start does, without the request it ends in.
	assistant._busy = true
	assistant._run = Builder.carry()
	assistant._brief = "a medieval castle with a gatehouse and a tower"
	assistant._messages = [{"role": "user", "content": "a castle"}]

	print("\na castle is submitted, naming its gatehouse and its tower")
	await _reply(assistant, [_tool("submit_design", {
		"name": "castle", "description": "a gatehouse and a tower",
		"bricks": _stack(0, 4) + _stack(20, 6),
		"assemblies": [
			{"name": "gatehouse", "x_from": 0, "x_to": 8, "z_from": 0, "z_to": 4},
			{"name": "tower", "x_from": 18, "x_to": 26, "z_from": 0, "z_to": 4},
		],
	})])
	var look: String = _text_of(assistant._messages.back())
	_ok(assistant._looked_back, "it holds, so it is looked at whole first")
	_ok(look.contains("each of the 2 assemblies you named — gatehouse, tower"),
		"...and told both assemblies will come back to it on their own")
	_ok(assistant._to_detail.size() == 2, "two assemblies are waiting")

	print("\nit approves the whole, and the gatehouse comes back to it")
	# Forty of its forty-five turns gone, as a big design's are by now.
	assistant._turns = 40
	await _reply(assistant, [{"type": "text", "text": "The whole is right."}])
	var gatehouse: String = _text_of(assistant._messages.back())
	_ok(ended.is_empty(), "the run is not over")
	# Each count in its own form since 62efc30df (12-25): "1 shape".
	_ok(gatehouse.contains("The gatehouse: 4 parts, 1 shape,"),
		"the gatehouse is measured on its own, not the whole model")
	_ok(not gatehouse.contains("The tower"), "...and only the gatehouse")
	# The model's kind, the brief's first: its tower is a feature, and the
	# gatehouse is not one (designfric: a starfighter's "engines" brought
	# fire engines' tyres to its hull).
	_ok(gatehouse.contains("Real castle sets reach for these")
			and not gatehouse.contains("tower sets"),
		"it is told the parts of the model's kind it lacks, not a feature's")
	# And the ordinary parts most castle sets use, which a model of one
	# brick and nothing else lacks — the 1 x 2 plate is in 80% of them.
	_ok(gatehouse.contains("one or two, in") and gatehouse.contains("2343"),
		"told the accents real castle sets use one or two of, a goblet among them")
	# Its size as the part's name says it since PartWords (9cead6c29): "1×2".
	_ok(gatehouse.contains("3023b Plate 1×2 — in"),
		"told the ordinary parts most real sets of its kind use and it lacks")
	_ok(not gatehouse.contains("used only once or twice"),
		"a model too small for a real set's measure is not given one")
	_ok(gatehouse.contains("does it read as a gatehouse"),
		"and asked whether it reads as a gatehouse")
	_ok(_said("detailing the gatehouse (1 of 2): 4 parts"),
		"the progress line says where it is and what it is made of")
	_ok(assistant._turn_cap >= 40 + 2 * Assistant.TURNS_PER_ASSEMBLY,
		"a design forty turns in still has the turns both need (%d)"
			% assistant._turn_cap)

	print("\nit adds an arch to the gatehouse")
	var before: int = world.brick_count()
	await _reply(assistant, [_tool("edit_model", {"add": [
		{"part": "3659", "color": 71, "x": 0, "y": 12, "z": 0}]})])
	_ok(world.brick_count() == before + 1, "the edit is built")
	await _reply(assistant, [{"type": "text", "text": "Added an arch."}])
	_ok(_said("the gatehouse, detailed: 5 parts, 2 shapes"),
		"what the gatehouse came to is said when it is done")
	var tower: String = _text_of(assistant._messages.back())
	_ok(tower.contains("The tower: 6 parts"), "and the tower comes next")
	# Four towers were given "the same crown, so they match", and the
	# model's count of shapes barely moved for four passes.
	_ok(tower.contains("the gatehouse: 3659"),
		"told what the gatehouse brought, so it need not bring it again")
	_ok(tower.contains("nowhere in the model yet"),
		"...and which of the kind's parts the whole model still lacks")
	_ok(tower.contains("Real tower and castle sets reach for these"),
		"the tower is measured as a tower first, then as the castle it is of")
	_ok(_said("detailing the tower (2 of 2)"), "...as the second of two")

	print("\na pass that keeps calling tools is moved on")
	for n: int in Assistant.TURNS_PER_ASSEMBLY:
		if assistant._detailing.is_empty():
			break
		await _reply(assistant, [_tool("search_parts", {"query": "arch"})])
	_ok(_said("out of turns for the tower"), "the tower runs out of turns")
	_ok(not ended.is_empty() and bool(ended[0][0]),
		"and with nothing left to detail the run ends well")
	_ok(_said("detailed 2 assemblies: from 10 parts"),
		"saying what the passes came to, from first to last")
	var grouped: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		grouped[brick.group] = int(grouped.get(brick.group, 0)) + 1
	_ok(int(grouped.get("gatehouse", 0)) == 5 and int(grouped.get("tower", 0)) == 6,
		"every brick ends the run marked with its assembly (%s)" % str(grouped))

	print("\na thin assembly that says it is done is sent back once")
	ended.clear()
	assistant.design("a keep and a wall")
	await _reply(assistant, [_tool("submit_design", {
		"name": "keep", "description": "a keep and a wall",
		"bricks": _stack(0, 61) + _stack(20, 2),
		"assemblies": [
			{"name": "keep", "x_from": 0, "x_to": 8, "z_from": 0, "z_to": 4},
			{"name": "wall", "x_from": 18, "x_to": 26, "z_from": 0, "z_to": 4},
		],
	})])
	_ok(_text_of(assistant._messages.back()).contains("100% of its pieces "
			+ "as big as a 2 x 4 brick or bigger, most of them 3001"),
		"the look says the model is built of big pieces, against real sets")
	await _reply(assistant, [{"type": "text", "text": "The whole is right."}])
	_ok(_said("detailing the keep (1 of 2): 61 parts, 1 shape,"),
		"the keep comes up, 61 parts of one shape")
	_ok(_text_of(assistant._messages.back()).contains(
			"0 shapes are used only once or twice; a real set of 63 parts has about"),
		"told how few shapes the model uses once or twice, against a real set")
	await _reply(assistant, [{"type": "text", "text": "The keep is done."}])
	var back: String = _text_of(assistant._messages.back())
	_ok(back.contains("The keep is 1 different shapes in 61 parts"),
		"it is sent back with its own numbers")
	_ok(back.contains("thinner than all but one set in twenty"),
		"...and why: it is on the tail of real sets its size")
	_ok(back.contains("pieces it uses once or twice: the whole model has 0"),
		"...and where the gap is: the pieces a real set uses once or twice")
	_ok(back.contains("the whole model is 100% Light Bluish Grey"),
		"...and that it is all one colour, against real sets its size")
	_ok(back.contains("(100% of the keep's, most of them 3001"),
		"...and that it is all big pieces, the keep's own share named")
	_ok(_said("sent the keep back: 1 shape in 61 parts, 0 used once or "
			+ "twice in the whole model, 100% its main colour, 100% big pieces"),
		"...and the progress line says both")
	_ok(not _said("detailing the wall"), "the wall waits")
	await _reply(assistant, [{"type": "text", "text": "Still done."}])
	_ok(_said("detailing the wall (2 of 2)"),
		"only once: the second time it says done, the wall comes next")
	_ok(not _text_of(assistant._messages.back()).contains("One more round"),
		"...and the wall is not sent back before it has had its look")
	await _reply(assistant, [{"type": "text", "text": "Done."}])
	# The wall is too small to be thin by its own shapes, but the whole
	# model has no one-off pieces at all, which is the tail of real sets.
	_ok(_said("sent the wall back") and _text_of(assistant._messages.back())
			.contains("thinner than all but one set in twenty. A detail copied"),
		"a rich enough assembly is still sent back when the whole model "
			+ "has too few one-off pieces")
	await _reply(assistant, [{"type": "text", "text": "Done."}])
	# The surface pass has a turn of its own after the assemblies
	# (surface_probe): the keep's and the wall's tops are open studs.
	_ok(ended.is_empty() and _text_of(assistant._messages.back()).begins_with(
		"The surface pass"), "with the wall done, the surface pass comes next")
	await _reply(assistant, [_tool("settle_surface", {"finding": "all", "verdict": "keep",
		"reason": "the keep's top is a floor"})])
	# A fresh design, so its creative pass (creative_probe) comes last.
	_ok(ended.is_empty() and _text_of(assistant._messages.back()).contains(
		"The creative pass: the last"), "...and the creative pass last")
	await _reply(assistant, [{"type": "text", "text": "Nothing to add."}])
	_ok(not ended.is_empty() and bool(ended[0][0]), "and the run ends well")

	print("\na design that will not hold is kept where it can be read back")
	ended.clear()
	assistant.failed_design = "user://failed_design_probe.json"
	DirAccess.remove_absolute(assistant.failed_design)
	assistant.design("a brick in mid-air")
	var adrift: Dictionary = {"name": "adrift", "description": "floats",
		"bricks": [{"part": "3001", "color": 4, "x": 0, "y": 30, "z": 0}],
		"assemblies": [{"name": "it", "x_from": 0, "x_to": 4, "z_from": 0, "z_to": 2}]}
	for attempt: int in Assistant.MAX_REPAIRS + 1:
		await _reply(assistant, [_tool("submit_design", adrift)])
	_ok(not ended.is_empty() and not bool(ended[0][0]),
		"it runs out of repairs and fails")
	var kept: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(assistant.failed_design))
	_ok(typeof(kept) == TYPE_DICTIONARY
			and str(kept.get("brief", "")) == "a brick in mid-air"
			and (kept.get("design", {}) as Dictionary).get("bricks", []).size() == 1,
		"...and what it sent is written down, with the brief, to reproduce")
	_ok(_said("kept the design that would not hold"), "...and the log says where")

	print("\na design that holds but for a few bricks keeps what holds")
	ended.clear()
	assistant.design("a short tower")
	var nearly: Dictionary = {"name": "nearly", "description": "one loose",
		"bricks": _stack(0, 4) + [{"part": "3001", "color": 4,
			"x": 10, "y": 30, "z": 0}],
		"assemblies": [{"name": "it", "x_from": 0, "x_to": 14, "z_from": 0, "z_to": 2}]}
	for attempt: int in Assistant.MAX_REPAIRS + 1:
		await _reply(assistant, [_tool("submit_design", nearly)])
	_ok(ended.is_empty() and assistant._looked_back,
		"it is not thrown away: the run goes on to its look")
	_ok(world.brick_count() == 4, "with the four that hold standing (%d)"
		% world.brick_count())
	_ok(_text_of(assistant._messages.back()).contains("left out"),
		"...and the look says what was left out, to put back")
	await _reply(assistant, [{"type": "text", "text": "Done."}])

	print("\nwhat counts as a big piece")
	_ok(assistant._coarse(PackedStringArray(["3004", "3004", "3001"]))
			== [33, "3001"],
		"a 2 x 4 brick is one and a 1 x 2 is not")
	_ok(assistant._coarse(PackedStringArray(["3008", "3009", "3031", "3795"]))
			== [50, "3008"],
		"...a 1 x 8 and a 4 x 4 plate are, a 1 x 6 and a 2 x 6 plate not")
	_ok(assistant._coarse(PackedStringArray(["3811", "3004"])) == [0, ""],
		"...and a base plate is not counted at all")

	print("\na model that is one thing gets one look")
	_ok(Assistant._queue_assemblies([{"name": "lighthouse", "where": {}}]).is_empty(),
		"a single assembly is not looked at twice")
	var many: Array[Dictionary] = []
	for n: int in 20:
		many.append({"name": "bay %d" % n, "where": {}})
	_ok(Assistant._queue_assemblies(many).size() == Assistant.MOST_ASSEMBLIES,
		"and twenty are cut to %d" % Assistant.MOST_ASSEMBLIES)

	print("")
	if _failures == 0:
		print("a model is detailed one assembly at a time")
	else:
		print("%d check%s failed" % [_failures, "" if _failures == 1 else "s"])
	quit(1 if _failures > 0 else 0)


## A reply from the model, put through the loop as one would arrive.
func _reply(assistant: Assistant, content: Array) -> void:
	var body: String = JSON.stringify({"content": content,
		"stop_reason": "end_turn"})
	await assistant._on_response([HTTPRequest.RESULT_SUCCESS, 200,
		PackedStringArray(), body.to_utf8_buffer()])


func _tool(name: String, input: Dictionary) -> Dictionary:
	return {"type": "tool_use", "id": "t%d" % randi(), "name": name,
		"input": input}


## A column of 2x4 bricks standing on the ground at x.
func _stack(x: int, high: int) -> Array:
	var out: Array = []
	for level: int in high:
		out.append({"part": "3001", "color": 71, "x": x, "y": level * 3,
			"z": 0})
	return out


## All the words in a message, wherever they sit in it.
func _text_of(message: Variant) -> String:
	var said := PackedStringArray()
	var content: Variant = (message as Dictionary).get("content")
	if typeof(content) == TYPE_STRING:
		return content
	for block: Variant in content:
		var one: Dictionary = block
		if one.get("type", "") == "text":
			said.append(str(one.get("text", "")))
		elif one.get("type", "") == "tool_result":
			var inner: Variant = one.get("content")
			if typeof(inner) == TYPE_STRING:
				said.append(inner)
	return "\n".join(said)


func _said(start: String) -> bool:
	for note: String in _notes:
		if note.begins_with(start):
			return true
	return false


func _ok(passed: bool, said: String) -> void:
	print("  %s  %s" % ["ok  " if passed else "FAIL", said])
	if not passed:
		_failures += 1
