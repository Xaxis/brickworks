## designfric's look at what the design tools say today, printed whole (not a
## pass/fail probe: what designfric_probe asserts was read off this).
##
##   godot --headless --path . --script src/dev/designfric_diag_probe.gd
extends SceneTree

const CHAT := "probe-designfric-diag"
const WATCHDOG := 2400.0
const FIXTURES := "res://tests/fixtures/designfric/"
var _main: Node
var _socket: CommandSocket
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _library: PartLibrary
var _next: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("designfric_diag_probe: not finished in %d s" % int(WATCHDOG))
		quit(1))
	SaveTo.native = false
	Account.where = "user://probe_designfric_diag_session.json"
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
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	var account: Account = _main.get("_account")
	while account.state == Account.State.CHECKING:
		await account.changed
	await process_frame

	var boat: Dictionary = _fixture("boat")
	var bricks: Array = boat["bricks"]
	await _show("clear", "clear_model", {})
	await _show("1a boat whole", "check_design", {"bricks": bricks})
	var two: Array = []
	for b: Dictionary in bricks:
		if str(b["part"]) in ["3857", "71958c01"]:
			two.append(b)
	await _show("1b baseplate+hull", "check_design", {"bricks": two})
	var hull_alone: Array = []
	for b: Dictionary in bricks:
		if str(b["part"]) == "71958c01":
			hull_alone.append(b)
	await _show("1c hull alone", "check_design", {"bricks": hull_alone})
	await _show("1d submit boat", "submit_design", {"name": "designfric boat", "floor": "none",
		"bricks": bricks, "description": str(boat.get("description", ""))})
	await _tested("1e tested boat")
	await _show("5a check {}", "check_design", {})
	await _show("5b check by model", "check_design", {"model": "designfric boat"})
	await _show("5c check by name", "check_design", {"name": "designfric boat"})

	# Nested parts: the pane in its frame, the door in its frame, each at the
	# frame's own x, y, z, at rot 0 and rot 1.
	for rot: int in [0, 1]:
		await _show("clear", "clear_model", {})
		await _show("2 pane rot %d" % rot, "submit_design", {"name": "designfric pane", "floor": "none",
			"bricks": [{"part": "3958", "color": 15, "x": 0, "y": 0, "z": 0},
				{"part": "60593", "color": 15, "x": 1, "y": 1, "z": 1, "rot": rot},
				{"part": "60602", "color": 47, "x": 1, "y": 1, "z": 1, "rot": rot}]})
		await _show("clear", "clear_model", {})
		await _show("2 door rot %d" % rot, "submit_design", {"name": "designfric door", "floor": "none",
			"bricks": [{"part": "3958", "color": 15, "x": 0, "y": 0, "z": 0},
				{"part": "60596", "color": 15, "x": 1, "y": 1, "z": 2, "rot": rot},
				{"part": "60623", "color": 4, "x": 1, "y": 1, "z": 2, "rot": rot}]})
	await _show("2 attach frame", "attachment_points", {"part": "60593", "x": 0, "y": 1, "z": 0})

	# The starfighter: 11477's seat, the figure's arm in the mirror note.
	await _show("clear", "clear_model", {})
	var fighter: Dictionary = _fixture("starfighter")
	await _show("7 starfighter", "check_design", {"bricks": fighter["bricks"]})
	# Colours: the builders' gaps, each in the colour they wanted.
	await _show("clear", "clear_model", {})
	var asked: Array = [["3023", 4], ["4073", 14], ["6064", 2], ["3741", 2], ["3742", 4],
		["60603", 47], ["3044b", 320], ["64448", 25], ["87079", 47], ["73037", 72], ["11213", 4],
		["3941", 191]]
	var row: Array = []
	var x: int = 0
	for one: Array in asked:
		row.append({"part": one[0], "color": one[1], "x": x, "y": 0, "z": 0})
		x += 4
	await _show("3 colours", "check_design", {"bricks": row})
	for one: Array in asked:
		await _show("3 search %s" % one[0], "search_parts", {"query": one[0], "limit": 2})
	print("designfric_diag_probe: DONE")
	_socket.stop()
	_main.queue_free()
	await process_frame
	quit(0)


func _fixture(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + name + ".json"))


func _show(what: String, tool: String, args: Dictionary) -> void:
	var began: int = Time.get_ticks_msec()
	var said: String = await _say(tool, args)
	print("=== %s (%s, %d ms)\n%s" % [what, tool, Time.get_ticks_msec() - began, said])


func _tested(what: String) -> void:
	var steps: Array[Instructions.Step] = Instructions.plan(_world, _library, _store.scenery.duplicate(),
		{}, true)
	var found: Dictionary = await Tested.check(_world, _builder.lattice, _library, steps, _store.scenery,
		Working.Job.new())
	var shown: Dictionary = found.duplicate(true)
	print("=== %s\n%s\n%s" % [what, Tested.words(found), JSON.stringify(shown).left(3000)])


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
