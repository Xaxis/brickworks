## Does a subject's first design say what it is, and is its build checked as a person sees it?
##
##   godot --path . --resolution 1400x900 --script src/dev/check_reads_probe.gd
##
## FreshEyes (src/ai/fresh_eyes.gd), design45: submit_design's first property
## is "subject", what the model is and the 3-5 things a person knows it by,
## required. Once a chat's first design of a subject stands on a bare
## baseplate, the build's answer hands back the corner and front views with
## what was said, and every call but check_reads and a save is refused until
## it answers, the same each time; an answer that leaves out the features, or
## names one that does not read with no fix, is told to answer in full. Once
## a subject: not at a resubmit; never for a design that said nothing, nor
## beside a model already standing. The first save's fresh look lists the
## same features to check. In a window, for the pictures.
extends SceneTree

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _connector: ClaudeConnector
var _assistant: Assistant
var _next: int = 0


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
	_connector = _main.get("_connector")
	_assistant = _main.get("_assistant")
	(_main.get("_store") as ModelStore).keeps = false

	_served()
	await _asked_and_answered()
	await _answers_in_full()
	await _unanswered()
	await _nothing_said()
	await _beside_a_model()

	print("")
	print("check reads: a subject's first design says what it is, and its corner and front "
		+ "are checked feature by feature before anything else, once" if _failures == 0
		else "check reads: %d FAILED" % _failures)
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


func _served() -> void:
	print("── what a session is served ──")
	var check: Dictionary = _listed("check_reads")
	_check("check_reads is served, read-only: %s"
		% JSON.stringify(check.get("inputSchema", {}).get("required", [])),
		not check.is_empty() and bool(check["annotations"].get("readOnlyHint", false))
		and check["inputSchema"]["required"] == ["reads_as", "features", "fixes"])
	var submit: Dictionary = _listed("submit_design")
	var schema: Dictionary = submit.get("inputSchema", {})
	var keys: Array = (schema.get("properties", {}) as Dictionary).keys()
	_check("submit_design's first property is subject, and it is required: %s"
		% JSON.stringify(keys.slice(0, 3)), not keys.is_empty() and keys[0] == "subject"
		and (schema.get("required", []) as Array).has("subject"))
	var words: String = str(schema["properties"]["subject"].get("description", ""))
	_check("...it says a name that is a word names a thing, never letters to spell",
		words.contains("never the letters of the name") and words.contains("lettering"))
	var method: String = ConnectorGuide.METHOD
	_check("the method said as a chat begins asks for it, and check_reads",
		method.contains("saying first what it is") and method.contains("check_reads")
		and method.contains("never letters to spell"))


## A new chat's first design, said whole: the build, then the two views and
## the question; everything else waits; the answer is kept; once a subject.
func _asked_and_answered() -> void:
	print("\n── a new design that says what it is ──")
	await _call_as("r1", "clear_model", {})
	var said: Array = await _call_as("r1", "submit_design", _tower(true))
	var text: String = _text(said)
	_check("the build stands, then the check: %s" % _line_with(text, "Before any detail"),
		text.begins_with("Built.") and text.contains("Before any detail, check that it reads."))
	_check("...what was said, each feature numbered",
		text.contains("You said it is a lighthouse (a building), known by:")
		and text.contains("  1. a tall round tower") and text.contains("  3. a striped band"))
	var words := PackedStringArray()
	for block: Dictionary in said:
		if block["type"] == "image":
			_check("  a picture of the model, %d bytes of PNG" % Marshalls.base64_to_raw(
				block["data"]).size(), Marshalls.base64_to_raw(block["data"]).size() > 1000)
		else:
			words.append(str(block["text"]))
	_check("...the two views a person sees first, corner and front: %s"
		% " | ".join(words.slice(1, 3)), _images(said) == 2 and words.has("The corner view:")
		and words.has("The front view:") and not text.contains("close view"))
	_check("...and the ask, check_reads before any other call",
		text.contains("Answer before any other call: check_reads"))
	_check("it waits for the answer", bool(_eyes().call("check_waiting")))
	said = await _call_as("r1", "edit_model", {"add": [{"part": "3003", "color": 15,
		"x": 10, "y": 18, "z": 10, "rot": 0}]})
	_check("an edit is refused while it waits: %s" % _text(said).left(40),
		_text(said).begins_with("Not yet: first answer the check") and _parts() == 6)
	said = await _call_as("r1", "save_model", {"name": "light1.ldr"})
	_check("...a save goes ahead: %s" % _text(said).left(30),
		_text(said).begins_with("Written to light1.ldr"))
	_check("...and its fresh look lists the features to check in the corner and front",
		_text(said).contains("A person knows the subject by:\n  1. a tall round tower")
		and _text(said).contains("the two a person sees first"))
	said = await _call_as("r1", "fresh_eyes", {"reads_as": "a red column",
		"generic": "one straight stack", "changes": ["ONE", "TWO", "THREE"]})
	said = await _call_as("r1", "check_reads", _answer_one_off())
	_check("the answer with a fix is kept, and the fix asked for: %s" % _text(said).left(30),
		_text(said).begins_with("Now make them") and not bool(_eyes().call("check_waiting")))
	var kept: Dictionary = _eyes().get("check")
	_check("...kept: %s" % JSON.stringify(kept.get("fixes", [])),
		(kept.get("features", []) as Array).size() == 3 and kept["fixes"] == ["widen it"])
	said = await _call_as("r1", "submit_design", _tower(true))
	_check("a resubmit is not asked again: %s" % _text(said).left(20),
		_text(said).begins_with("Built.") and _images(said) == 0
		and not bool(_eyes().call("check_waiting")))
	said = await _call_as("r1", "check_reads", _answer_one_off())
	_check("...and an answer then is told there is nothing to answer",
		_text(said).begins_with("Nothing to answer"))


func _answers_in_full() -> void:
	print("\n── answers that leave something out ──")
	await _call_as("r2", "clear_model", {})
	await _call_as("r2", "submit_design", _tower(true))
	var said: Array = await _call_as("r2", "check_reads", {"reads_as": "a tower",
		"features": [], "fixes": []})
	_check("no features: told to answer in full: %s" % _text(said).left(40),
		_text(said).begins_with("Answer in full") and bool(_eyes().call("check_waiting")))
	var one_off: Dictionary = _answer_one_off()
	one_off["fixes"] = []
	said = await _call_as("r2", "check_reads", one_off)
	_check("a feature that does not read, with no fix: told so: %s" % _text(said).left(60),
		_text(said).begins_with("Answer in full: 1 feature does not read")
		and bool(_eyes().call("check_waiting")))
	var all_read: Dictionary = _answer_one_off()
	(all_read["features"] as Array)[1]["reads"] = true
	all_read["fixes"] = []
	said = await _call_as("r2", "check_reads", all_read)
	_check("all of it reads, no fix: go on: %s" % _text(said).left(40),
		_text(said).begins_with("Then it reads") and not bool(_eyes().call("check_waiting")))


## Not answered yet: every call but a save is refused, the same each time,
## until it answers (toolfric: two were refused and the third let through).
func _unanswered() -> void:
	print("\n── a chat that does not answer ──")
	await _call_as("r3", "clear_model", {})
	await _call_as("r3", "submit_design", _tower(true))
	var refused: int = 0
	var wordings: Dictionary = {}
	var said: Array = []
	for tool: String in ["view_model", "view_model", "render_model", "view_model", "edit_model"]:
		said = await _call_as("r3", tool, {})
		refused += 1 if _text(said).begins_with("Not yet") else 0
		wordings[_text(said)] = true
	_check("every call refused alike, however many: %d of 5, %d wording(s)"
		% [refused, wordings.size()], refused == 5 and wordings.size() == 1
		and bool(_eyes().call("check_waiting")))
	var all_read: Dictionary = _answer_one_off()
	(all_read["features"] as Array)[1]["reads"] = true
	all_read["fixes"] = []
	said = await _call_as("r3", "check_reads", all_read)
	_check("...until it answers: %s" % _text(said).left(30),
		_text(said).begins_with("Then it reads") and not bool(_eyes().call("check_waiting")))
	said = await _call_as("r3", "view_model", {})
	_check("...and then a call goes ahead: %d pictures" % _images(said),
		not _text(said).begins_with("Not yet") and _images(said) > 0)


func _nothing_said() -> void:
	print("\n── a design that says nothing of what it is ──")
	await _call_as("r4", "clear_model", {})
	var said: Array = await _call_as("r4", "submit_design", _tower(false))
	_check("built, and no check: %s" % _text(said).left(20), _text(said).begins_with("Built.")
		and _images(said) == 0 and not _text(said).contains("check that it reads"))
	said = await _call_as("r4", "view_model", {})
	_check("...nothing waits", not _text(said).begins_with("Not yet"))
	said = await _call_as("r4", "save_model", {"name": "plain.ldr"})
	_check("...and its fresh look lists nothing it was not told",
		_text(said).contains("fresh pair") and not _text(said).contains("knows the subject by"))


func _beside_a_model() -> void:
	print("\n── a design beside the person's own model ──")
	await _call_as("r5", "clear_model", {})
	var theirs: int = _main.call("_open",
		_main.get_script().get_script_constant_map()["SAMPLE_MODEL"])
	_main.set("_sample_untouched", false)
	var design: Dictionary = _tower(true)
	(design["bricks"] as Array).assign((design["bricks"] as Array).map(
		func(b: Dictionary) -> Dictionary:
			var moved: Dictionary = b.duplicate()
			moved["x"] = 30
			return moved))
	var said: Array = await _call_as("r5", "submit_design", design)
	_check("it goes down beside their %d parts, and is not checked" % theirs,
		_text(said).contains("Built") and _images(said) == 0
		and not bool(_eyes().call("check_waiting")))


static func _answer_one_off() -> Dictionary:
	return {"reads_as": "a red column", "features": [
		{"feature": "a tall round tower", "reads": true, "seen": "a tall stack"},
		{"feature": "a lamp room on top", "reads": false, "seen": "nothing on top"},
		{"feature": "a striped band", "reads": true, "seen": "a white course"}],
		"fixes": ["widen it"]}


func _tower(said_is: bool) -> Dictionary:
	var bricks: Array = []
	for course: int in 6:
		bricks.append({"part": "3003", "color": 4 if course != 3 else 15, "x": 10,
			"y": 3 * course, "z": 10, "rot": 0})
	var design: Dictionary = {"name": "A lighthouse", "description": "a slender lighthouse",
		"floor": "none", "bricks": bricks, "assemblies": [{"name": "tower", "x_from": 10,
			"x_to": 12, "z_from": 10, "z_to": 12}], "features": []}
	if said_is:
		design["subject"] = {"kind": "building", "is": "a lighthouse", "known_by": [
			"a tall round tower, four times as tall as wide", "a lamp room on top",
			"a striped band"]}
	return design


## A call from the relay's chat [param chat], handed over as the tab's
## connector hands it (ClaudeConnector._answer), as fresh_eyes_probe makes it.
func _call_as(chat: String, tool: String, arguments: Dictionary) -> Array:
	_next += 1
	var request: Dictionary = {"jsonrpc": "2.0", "id": _next, "method": "tools/call",
		"params": {"name": tool, "arguments": arguments,
			"_meta": {"brickworks/chat": {"chat": chat, "since": "2026-10-27T06:00:00Z"}}}}
	var sitting: Dictionary = _connector._sitting(request)
	_connector._begin(sitting, tool, arguments)
	var answer: Variant = _connector._taught(sitting, tool,
		await _connector.rpc.answer_rpc(request))
	return ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []) as Array


func _parts() -> int:
	var count: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if not _assistant.scenery.has(brick.id):
			count += 1
	return count


func _eyes() -> Object:
	return _assistant.call("fresh_eyes")


func _listed(name: String) -> Dictionary:
	for tool: Dictionary in _connector.rpc.served_tools():
		if tool["name"] == name:
			return tool
	return {}


static func _text(blocks: Array) -> String:
	var out := PackedStringArray()
	for block: Dictionary in blocks:
		if str(block.get("type", "")) == "text":
			out.append(str(block.get("text", "")))
	return "\n".join(out)


static func _images(blocks: Array) -> int:
	return blocks.filter(func(block: Dictionary) -> bool:
		return str(block.get("type", "")) == "image").size()


static func _line_with(text: String, word: String) -> String:
	for line: String in text.split("\n"):
		if line.contains(word):
			return line.left(90)
	return ""


func _check(what: String, ok: bool) -> void:
	if not ok:
		_failures += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
