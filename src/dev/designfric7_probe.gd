## designfric7: the design tools' faults that cost the 12-05 builders a round
## (showcase4 to showcase7), a case each, asked over MCP as a session asks
## them (CommandSocket) or of the check as the design run asks it. Each failed
## on pre261 (bb3cfb2ee); every answer is printed, so a run on pre261 shows
## what it said instead. Its save case went out with designfric7's save
## refusal (designfric8): save_model is pre261's, and dfsaverev's probe guards
## that line.
##
##   godot --headless --path . --script src/dev/designfric7_probe.gd \
##     [-- --only=seams,slits,figure,doors,resave] [--resave=LIST]
extends SceneTree

const CHAT := "probe-designfric7"
const WATCHDOG := 2400.0
var _main: Node
var _socket: CommandSocket
var _world: BrickWorld
var _store: ModelStore
var _assistant: Assistant
var _next: int = 0
var _fails: int = 0
var _passes: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("designfric7_probe: not finished in %d s" % int(WATCHDOG))
		quit(1))
	SaveTo.native = false
	Account.where = "user://probe_designfric7_session.json"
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
	_store = _main.get("_store")
	_store.keeps = false
	_assistant = _main.get("_assistant")
	_socket = CommandSocket.new()
	_socket.assistant = _assistant
	_socket.app = _main
	_main.add_child(_socket)
	var account: Account = _main.get("_account")
	while account.state == Account.State.CHECKING:
		await account.changed
	await process_frame

	# --only=seams,slits,figure,doors,resave runs those alone: pre261 is run
	# for the doors' words and the resave's bytes beside the tip's.
	var only := PackedStringArray()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",", false)
	if only.is_empty() or only.has("seams"):
		await _every_seam()
	if only.is_empty() or only.has("slits"):
		await _slits()
	if only.is_empty() or only.has("figure"):
		await _figure_on_tiles()
	if only.is_empty() or only.has("doors"):
		await _doors()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--resave=") and (only.is_empty() or only.has("resave")):
			await _resave(arg.trim_prefix("--resave="))

	print("\ndesignfric7_probe: %d passed, %d FAIL" % [_passes, _fails])
	_socket.stop()
	_main.queue_free()
	await process_frame
	quit(1 if _fails > 0 else 0)


## 2. Every line nothing bridges is named in one check, not the worst alone:
## showcase4's gatehouse took four checks to clear its four.
func _every_seam() -> void:
	print("\n2. every unbridged line at once")
	var bricks: Array = []
	for course: int in 8:
		for x: int in [0, 2, 20, 22]:
			bricks.append({"part": "3004", "color": 71, "x": x, "y": course * 3, "z": 0})
	var verdict: Dictionary = _assistant._check(_assistant._read_model({"bricks": bricks}))
	var advice: String = "\n".join(verdict.get("advice", []))
	var line: String = advice.get_slice("Nothing bridges", 1).left(240)
	_ok(advice.contains("Nothing bridges") and line.contains("x=2 ") and line.contains("x=22 "),
		"two walls with their joints in a column: both lines named, x=2 and x=22",
		"Nothing bridges" + line)


## 3. Sky between two towers standing apart, open above, is not a crack; a
## slit in one wall, closed above by a lintel, still is, and the answer names
## the parts either side of it. showcase4's gatehouse towers and showcase7's
## silo beside the barn were called cracks no part behind could close.
func _slits() -> void:
	print("\n3. sky through slits")
	var towers: Array = []
	for course: int in 12:
		for x: int in [0, 1, 2, 4, 5, 6]:
			for z: int in 3:
				towers.append({"part": "3005", "color": 72, "x": x, "y": course * 3, "z": z})
	var apart: Dictionary = _assistant._check(_assistant._read_model({"bricks": towers}))
	var open: String = "\n".join(apart.get("advice", []))
	_ok(not open.contains("Sky shows through"),
		"two towers a stud apart, open to the sky above, are not called a crack",
		open.get_slice("Sky shows through", 1).left(300))
	var lintel: Array = towers.duplicate(true)
	lintel.append({"part": "3009", "color": 72, "x": 0, "y": 36, "z": 1})
	var closed: Dictionary = _assistant._check(_assistant._read_model({"bricks": lintel}))
	var slit: String = "\n".join(closed.get("advice", []))
	_ok(slit.contains("Sky shows through") and slit.get_slice("Sky shows through", 1).contains(
			"between brick"),
		"a slit with a lintel over it is called, and the parts either side named",
		slit.get_slice("Sky shows through", 1).left(300))


## 4. A figure stood on tiles is told it stands loose on a smooth face, with
## the nearest spot a stud would hold it; one on studs is told it is on studs.
## showcase4's guards were told "feet on the studs" on a tiled wall-walk.
func _figure_on_tiles() -> void:
	print("\n4. a figure on tiles")
	await _say("clear_model", {})
	var floor: Array = []
	for x: int in [0, 2, 4, 6]:
		for z: int in [0, 2, 4, 6]:
			floor.append({"part": "3022", "color": 72, "x": x, "y": 0, "z": z})
	for x: int in [0, 2, 4]:
		for z: int in [0, 2, 4, 6]:
			floor.append({"part": "3068b", "color": 15, "x": x, "y": 1, "z": z})
	await _say("submit_design", {"name": "designfric7 floor", "floor": "none", "bricks": floor})
	var tiled: String = await _say("add_minifig", {"name": "loose guard", "x": 2, "z": 2,
		"facing": "+z"})
	_ok(tiled.begins_with("Placed") and not tiled.contains("feet on the studs")
			and tiled.contains("smooth") and tiled.contains("stands loose")
			and tiled.contains("nearest"),
		"a figure on tiles is told it stands loose and where a stud would hold it", tiled)
	var studded: String = await _say("add_minifig", {"name": "held guard", "x": 6, "z": 2,
		"facing": "+z"})
	_ok(studded.begins_with("Placed") and studded.contains("feet on the studs")
			and not studded.contains("stands loose"),
		"a figure on the plates' studs is told it is on studs", studded)


## 5. Doors given their frame's own x, y, z and rot are seated where real
## sets hang them, and held by the frame: 5032 in 60596 (showcase4's castle),
## 7930 in 3579 (showcase6's diner), the other doors NESTS gained with them,
## and 60623, which pre261 seated already. Built means the design stood: in
## designfric7 5032 and 7930 were forgiven the overlap and then refused as
## floating or as a piece of their own (their shapes have no hinge label).
const DOORS: Array = [["5032", "60596", 2], ["7930", "3579", 1], ["7930c01", "3579", 1],
	["60621", "60596", 2], ["60797c02", "60596", 2], ["60616a", "30179", 2],
	["60623", "60596", 2]]


func _doors() -> void:
	print("\n5. doors in their frames")
	for pair: Array in DOORS:
		for rot: int in [0, 2]:
			await _say("clear_model", {})
			var said: String = await _say("submit_design", {"name": "designfric7 door",
				"floor": "none", "bricks": [
					{"part": "3958", "color": 15, "x": 0, "y": 0, "z": 0},
					{"part": pair[1], "color": 15, "x": 1, "y": 1, "z": pair[2], "rot": rot},
					{"part": pair[0], "color": 4, "x": 1, "y": 1, "z": pair[2], "rot": rot}]})
			var parts: int = _world.brick_count() - _store.scenery.size()
			_ok(parts >= 3 and not said.begins_with("Not applied")
					and not said.to_lower().contains("overlap"),
				"door %s at its frame %s's x, y, z, rot %d is built, held, no overlap" % [pair[0],
					pair[1], rot], said)


## 6. Saved designs opened and saved again, unedited, byte for byte: each a
## copy of a file in [param listed] (one path a line), opened as a person
## opens a file (--resave=FILE, run by hand). Two ways, each file's sha256
## before and after on a FILE line, so two trees' runs compare by bytes:
##   save    the copy in the person's models (ModelStore.SAVE_DIR), saved over
##           itself as their Save writes it (ModelStore.save_file): counted.
##   export  the copy outside them, which main.save_model exports
##           (ModelStore.export_to). An export writes no identity lines, so a
##           design's "0 !BRICKWORKS MADE assistant" is not in it: designfric7's
##           "3 of 20" was this, the same on pre261. Seen, not counted.
func _resave(listed: String) -> void:
	print("\n6. saved designs opened and saved again")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://df7_resave"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ModelStore.SAVE_DIR))
	var sources: Array[String] = []
	for line: String in FileAccess.get_file_as_string(listed).split("\n", false):
		if FileAccess.file_exists(line.strip_edges()):
			sources.append(line.strip_edges())
	for way: String in ["save", "export"]:
		var same: int = 0
		for n: int in sources.size():
			var source: String = sources[n]
			var label: String = "%02d_%s" % [n + 1, source.get_base_dir().get_file()]
			var copy: String = (ModelStore.SAVE_DIR + "df8_resave_%s.ldr" % label if way == "save"
				else ProjectSettings.globalize_path("user://df7_resave/%s.ldr" % label))
			var before: PackedByteArray = FileAccess.get_file_as_bytes(source)
			var out := FileAccess.open(copy, FileAccess.WRITE)
			out.store_buffer(before)
			out.close()
			_main.call("clear_model")
			await _frames(3)
			_main.call("_open", copy)
			for _n: int in 600:
				await process_frame
				if _store.awaited.is_empty() and _world.brick_count() > 0:
					break
			await _frames(10)
			var playback: Variant = _main.get("_playback")
			if playback is BuildPlayback and (playback as BuildPlayback).is_playing():
				(playback as BuildPlayback).stop()
			var wrote: bool = _main.call("save_model", copy)
			await _frames(5)
			var after: PackedByteArray = FileAccess.get_file_as_bytes(copy)
			print("  FILE %s %s %s %s %d %d%s" % [way, label, _sha(before), _sha(after), before.size(),
				after.size(), "" if wrote else " (not written)"])
			if after == before:
				same += 1
		if way == "save":
			_ok(not sources.is_empty() and same == sources.size(),
				"%d of %d saved designs opened and saved byte for byte" % [same, sources.size()], "")
		else:
			print("  seen  %d of %d exported unchanged (an export writes no MADE line)" % [same,
				sources.size()])


static func _sha(bytes: PackedByteArray) -> String:
	if bytes.is_empty():
		return "empty"
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish().hex_encode().left(16)


func _ok(cond: bool, what: String, said: String) -> void:
	if cond:
		_passes += 1
		print("  ok    %s" % what)
	else:
		_fails += 1
		print("  FAIL  %s\n        said: %s" % [what, said.left(1600).replace("\n", "\n        ")])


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
