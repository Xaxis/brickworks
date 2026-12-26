## tfrev2: a second independent review of toolfric (toolfric2 e0a5034d4 on pre261
## f365d367a). Attacks tfrev_probe does not make: a refused design after Redo, after
## Open then New, while the person opens or starts a model mid-check, with another
## chat's design standing, from the in-app callers; every clip mate offered on a
## plinth, taken as offered; a check of a real set as it stands; hinges and clips on
## tiles, studs and nested. Run the same file in toolfric2's tree and in pre261's:
## each case prints "seen" lines and checks "ok"/"FAIL".
##
##   godot --headless --path . --script src/dev/tfrev2_probe.gd -- --case=room,mates,sets,joints
##   tools/probe.sh tfrev2_probe -- --case=room
extends SceneTree

const CAR := "res://models/car.ldr"
var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _connector: ClaudeConnector
var _assistant: Assistant
var _verbs: EditVerbs
var _next: int = 0
var _bg: Dictionary = {}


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
	_store = _main.get("_store")
	_connector = _main.get("_connector")
	_assistant = _main.get("_assistant")
	_verbs = _main.get("_verbs")
	var cases: PackedStringArray = _arg("case", "room,mates,sets,joints").split(",")
	print("tfrev2 at %s" % ProjectSettings.globalize_path("res://"))
	if cases.has("room"):
		await _case_room()
	if cases.has("mates"):
		await _case_mates()
	if cases.has("sets"):
		await _case_sets()
	if cases.has("joints"):
		await _case_joints()
	print("")
	print("tfrev2: %d FAILED" % _failures if _failures > 0 else "tfrev2: all held")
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


## A call straight to the port's answer: [param connection] names it, "" for
## none; [param caller] an in-app caller (pre261 has no such argument, so it is
## passed only when given).
func _call_raw(tool: String, arguments: Dictionary, connection: String = "",
		caller: String = "") -> String:
	_next += 1
	var request: Dictionary = {"jsonrpc": "2.0", "id": _next, "method": "tools/call",
		"params": {"name": tool, "arguments": arguments}}
	var answer: Variant
	if caller.is_empty():
		answer = await _connector.rpc.answer_rpc(request, connection)
	else:
		answer = await _connector.rpc.callv("answer_rpc", [request, connection, caller])
	return _text(((answer as Dictionary).get("result", {}) as Dictionary).get("content", []))


## A chat's call started and left running: [member _bg] says when it ends.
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
	var count: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			count += 1
	return count


## What is on the baseplate, as part:colour:place, sorted.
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
		"gen": _world.generation()}


func _said(state: Dictionary) -> String:
	return "\"%s\" %d parts, unsaved %s, car %s, undo %d redo %d, known \"%s\", gen %d" % [
		state["title"], state["parts"], str(state["unsaved"]), str(state["car"]), state["undo"],
		state["redo"], state["known"], state["gen"]]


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
	if _assistant.has_method("fresh_eyes"):
		_assistant.fresh_eyes().begin()
	await _frames(6)


## The example car as a first visit opens it.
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
		"features": []}


## A design that does not hold together, with enough parts that its check
## gives frames back while it works.
func _floating(name: String) -> Dictionary:
	var design: Dictionary = _tower(name)
	var bricks: Array = []
	for n: int in 12:
		bricks.append({"part": "3001", "color": 4, "x": (n % 4) * 5, "y": 30 + 3 * (n / 4),
			"z": 0, "rot": 0})
	design["bricks"] = bricks
	design["assemblies"] = [{"name": "block", "x_from": 0, "x_to": 20, "z_from": 0, "z_to": 2}]
	return design


func _undo() -> void:
	await _verbs.press("undo")
	await _frames(6)


func _redo() -> void:
	await _verbs.press("redo")
	await _frames(6)


## Where the review fixtures (kt4review's) and the OMR's files are kept, by
## the name each is asked for. The fixtures as the repo keeps them, under
## src/dev: read from kt4review's results folder, which only the main
## checkout has, every release and unit snapshot found none, opened nothing
## and judged the example car it left (rel-m373 held on Q3 for it, tfq3).
const FIXTURES := ["src/dev/fixtures/mlattack/kt4review-_", "vendor/omr/files/"]


## [param name] from the review fixtures or the OMR, copied into the person's
## models: the path, or "" and a FAIL when this tree has no such file, so a
## case is never judged on a model it could not open.
func _own_copy(name: String) -> String:
	var root: String = ProjectSettings.globalize_path("res://")
	var from: String = ""
	for dir: String in FIXTURES:
		if FileAccess.file_exists(root.path_join(dir + name)):
			from = root.path_join(dir + name)
	if from.is_empty():
		_check("%s is in this tree to open" % name, false)
		return ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ModelStore.SAVE_DIR))
	var to: String = ModelStore.SAVE_DIR + name
	var out: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	out.store_buffer(FileAccess.get_file_as_bytes(from))
	out.close()
	await _frames(2)
	return to


# -- room: a refused design and the model it found ----------------------------


func _case_room() -> void:
	print("\n── room: a refused submit_design leaves the model as it was ──")
	var keys: Array = ["title", "parts", "unsaved", "car", "known", "save_to", "undo", "redo"]

	# Q1: a design stood over the car, undone and redone, then a refused one.
	await _car()
	var said: String = await _call_as("q1", "submit_design", _tower("Tower Q"))
	var built: Array = _inventory()
	await _undo()
	await _redo()
	var q0: Dictionary = _state()
	_seen("Q1 Tower Q stood over the car, undone, redone: %s" % _said(q0))
	said = await _call_as("q1", "submit_design", _floating("Floating Q"))
	var q1: Dictionary = _state()
	_seen("Q1 ...refused: %s; said %s" % [_said(q1), said.right(160).replace("\n", " | ")])
	_check("Q1 refused after Redo: the model as it was (%s)" % _same(q0, q1, keys),
		_same(q0, q1, keys).is_empty() and _inventory() == built)
	await _undo()
	var q2: Dictionary = _state()
	await _redo()
	_check("Q1 ...Undo then Redo still give Tower Q back (%d parts after undo, %d after redo)"
		% [q2["parts"], _parts()], int(q2["parts"]) == 0 and _inventory() == built)

	# Q2: the person's file opened, then New, then a refused design.
	await _bare()
	var path: String = await _own_copy("nest.mpd")
	var on_disk: PackedByteArray = FileAccess.get_file_as_bytes(path)
	_check("Q2 ...nest.mpd opened (%s)" % path, not path.is_empty()
		and int(_main.call("_open", path)) > 0)
	await _frames(20)
	var bar: ModelBar = _main.get("_bar")
	await bar._start_new()
	await _frames(6)
	var n0: Dictionary = _state()
	said = await _call_as("q2", "submit_design", _floating("Floating N"))
	var n1: Dictionary = _state()
	_seen("Q2 nest.mpd opened, New, refused: %s -> %s" % [_said(n0), _said(n1)])
	_check("Q2 refused after Open then New: the new model as it was (%s)" % _same(n0, n1, keys),
		_same(n0, n1, keys).is_empty())
	_check("Q2 ...nest.mpd on disk untouched", FileAccess.get_file_as_bytes(path) == on_disk)

	# Q3: the person opens their file while a refused design over the car is
	# being checked. Whatever the refusal does, the opened file stays.
	await _car()
	var nest: String = await _own_copy("nest.mpd")
	var nest_parts: Array = []
	_check("Q3 nest.mpd opens alone (%s)" % nest, not nest.is_empty()
		and int(_main.call("_open", nest)) > 0)
	await _frames(20)
	nest_parts = _inventory()
	var nest_title: String = _store.title
	await _car()
	var opened: Array = [0]
	var mid: Dictionary = await _act_mid_call("q3", _floating("Floating O"), func() -> void:
		opened[0] = int(_main.call("_open", nest)))
	var o1: Dictionary = _state()
	var told: String = str(_bg.get("said", ""))
	_seen("Q3 the person opened nest.mpd mid-check (%s, %d placed): %s; said %s" % [
		JSON.stringify(mid), opened[0], _said(o1), told.right(160).replace("\n", " | ")])
	if bool(mid.get("mid", false)):
		_check("Q3 ...the opened nest.mpd stands after the refusal, not the car (%s, %d parts)"
			% [o1["title"], o1["parts"]], int(opened[0]) > 0 and _inventory() == nest_parts
			and o1["title"] == nest_title and not bool(o1["car"]))
		_check("Q3 ...the session is told the model changed and its %d parts" % o1["parts"],
			told.contains("changed while it was checked") and told.contains("%d parts" % o1["parts"]))
	else:
		_seen("Q3 the call ended before the act: nothing to judge")

	# Q4: the person starts a New model mid-check over the car.
	await _car()
	mid = await _act_mid_call("q4", _floating("Floating P"), func() -> void:
		bar._start_new())
	var p1: Dictionary = _state()
	_seen("Q4 the person's New mid-check (%s): %s" % [JSON.stringify(mid), _said(p1)])
	if bool(mid.get("mid", false)):
		_check("Q4 ...the new model stays, not the car (%s, %d parts)" % [p1["title"], p1["parts"]],
			int(p1["parts"]) == 0 and not bool(p1["car"]))

	# Q5: chat A's design stands over the car; chat B's refused design.
	await _car()
	said = await _call_as("q5a", "submit_design", _tower("Tower A5"))
	var a0: Dictionary = _state()
	var inv_a: Array = _inventory()
	said = await _call_as("q5b", "submit_design", _floating("Floating B5"))
	var a1: Dictionary = _state()
	_seen("Q5 A's tower, then B refused: %s -> %s; B told %s" % [_said(a0), _said(a1),
		said.right(160).replace("\n", " | ")])
	_check("Q5 another chat's refusal leaves A's design and history as they were (%s)"
		% _same(a0, a1, keys), _same(a0, a1, keys).is_empty() and _inventory() == inv_a)
	await _undo()
	var a2: Dictionary = _state()
	await _redo()
	_check("Q5 ...the person's Undo/Redo still take A's tower off and back (%d, %d)" % [a2["parts"],
		_parts()], int(a2["parts"]) == 0 and _inventory() == inv_a)

	# Q6: refused over the car from each kind of caller.
	var callers: Array = [["designer", "", "designer"], ["together", "", "together"],
		["a line connection", "line-q6", ""], ["a chat-less call", "", ""]]
	var has_caller: bool = false
	for method: Dictionary in _connector.rpc.get_method_list():
		if str(method["name"]) == "answer_rpc":
			has_caller = (method["args"] as Array).size() >= 3
	_seen("Q6 answer_rpc takes an in-app caller: %s" % str(has_caller))
	for one: Array in callers:
		await _car()
		var c0: Dictionary = _state()
		var inv_c: Array = _inventory()
		said = await _call_raw("submit_design", _floating("Floating C"), str(one[1]),
			str(one[2]) if has_caller else "")
		var c1: Dictionary = _state()
		_seen("Q6 %s refused over the car: %s -> %s" % [one[0], _said(c0), _said(c1)])
		_check("Q6 %s: refused over the car, the car as it was (%s)" % [one[0],
			_same(c0, c1, keys)], _same(c0, c1, keys).is_empty() and _inventory() == inv_c)

	# Q7: a sketch held (the room stays made), then a refused design.
	await _car()
	var sketch: Dictionary = _tower("Sketch S")
	sketch["sketch"] = true
	said = await _call_as("q7", "submit_design", sketch)
	var s0: Dictionary = _state()
	_seen("Q7 a sketch held over the car: %s; said %s" % [_said(s0), said.left(120).replace("\n", " ")])
	said = await _call_as("q7", "submit_design", _floating("Floating S"))
	var s1: Dictionary = _state()
	_seen("Q7 ...then refused: %s" % _said(s1))
	_check("Q7 a refusal after a held sketch leaves the model as the sketch left it (%s)"
		% _same(s0, s1, keys), _same(s0, s1, keys).is_empty())


## A refused design of chat [param chat] started over what stands, and
## [param act] done by the person while its check runs: {mid: whether the act
## came while the call was at work, frames}.
func _act_mid_call(chat: String, design: Dictionary, act: Callable) -> Dictionary:
	_bg = {}
	var title_before: String = _store.title
	_spawned(chat, "submit_design", design)
	var done: Dictionary = {"mid": false, "frames": 0}
	for n: int in 1200:
		if _bg.has("done"):
			break
		# The room made (the model named for the design) and the call still at
		# work: the person acts now.
		if CommandSocket.at_work() and _store.title != title_before:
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
	done["ended"] = _bg.has("done")
	return done


# -- mates: every clip mate offered on a plinth, taken as offered -------------


const TARGETS := ["3062b", "4085c", "63868", "15712", "61252", "48729b", "2540", "60478", "6019",
	"4081b", "11090"]
const ASKED := ["33172c01", "87994", "30374", "48729b", "4085c", "61252", "11090"]


func _case_mates() -> void:
	print("\n── mates: what a refused attach offers, taken exactly as offered ──")
	var offered: int = 0
	var builds: int = 0
	var pairs_offering: int = 0
	var bad := PackedStringArray()
	var fallen := PackedStringArray()
	var tipped: int = 0
	for target: String in TARGETS:
		# The plinth: the base alone, standing where it is laid. It was the
		# base typed at 1,3,0 on a 2 x 4 brick, which 9 of the 11 bases cannot
		# stand at (the check says so: a stud in a clip plate's solid, or a
		# clip's ring under the plate seated down into the brick), so every
		# mate offered on them failed for the plinth, never for the mate: 12
		# of 47 from the case's first real run (69b9ebc9f, 12-03) on.
		var model: Array = [{"part": target, "color": 14, "x": 0, "y": 0, "z": 0, "name": "base"}]
		await _call_as("m", "clear_model", {})
		var alone: String = await _call_as("m", "check_design", {"bricks": model})
		if not alone.strip_edges().split("\n")[0].contains("buildable"):
			fallen.append("%s: %s" % [target, alone.left(160).replace("\n", " | ")])
			continue
		for part: String in ASKED:
			await _call_as("m", "clear_model", {})
			# A connector type the target has none of: "track", which no part
			# here has. The refusal "has no track" lists what does mate. "none"
			# is no type at all, refused as an address before any mate is
			# looked for (Attach.parse_address, since f64620be2), so this
			# offered 0 of 0 on pre261 and on every tree since.
			var asked: Array = model + [{"part": part, "color": 4, "name": "it",
				"attach": {"to": "base.track[0]"}}]
			var refused: String = await _call_as("m", "check_design", {"bricks": asked})
			var offers: Array = _offers(refused)
			_seen("%s on %s: %d offered%s" % [part, target, offers.size(),
				"" if not offers.is_empty() else " (" + _where_said(refused) + ")"])
			if offers.is_empty():
				continue
			pairs_offering += 1
			for offer: Dictionary in offers:
				offered += 1
				await _call_as("m", "clear_model", {})
				var built: String = await _call_as("m", "submit_design", {"name": "Mate %s %s"
					% [part, target], "floor": "none",
					"bricks": model + [{"part": part, "color": 4, "name": "it", "attach": offer}]})
				var first: String = built.strip_edges().split("\n")[0]
				if first.begins_with("Built."):
					builds += 1
				elif _only_tips(built):
					# Taken as offered and standing joined, refused only as a
					# piece that tips on a bare floor: a lone base's footing,
					# said by the balance check, not a mate attach refused.
					builds += 1
					tipped += 1
				else:
					bad.append("%s on %s %s -> %s" % [part, target, JSON.stringify(offer),
						first.left(200)])
					_seen("  offered %s does not build: %s" % [JSON.stringify(offer),
						built.left(400).replace("\n", " | ")])
	_seen("mates: %d pairs offered %d mates, %d build as offered (%d of them said only to tip on a bare floor)"
		% [pairs_offering, offered, builds, tipped])
	for line: String in bad:
		_seen("  " + line)
	_check("mates: every base stands alone, so what fails is the mate (%d of %d%s)" % [
		TARGETS.size() - fallen.size(), TARGETS.size(),
		"" if fallen.is_empty() else ": " + " ; ".join(fallen)], fallen.is_empty())
	_check("mates: every mate offered builds when taken as offered (%d of %d)" % [builds, offered],
		builds == offered and offered > 30)


## Whether a design's refusal names nothing but its balance: every heading
## the check lists ("collision (1):", "overlap (2):", "attach (1):") is
## "tips over".
static func _only_tips(said: String) -> bool:
	var heads := RegEx.create_from_string("(?m)^([a-z][a-z ]*) \\(\\d+\\):")
	var found: Array[RegExMatch] = heads.search_all(said)
	if found.is_empty():
		return false
	for one: RegExMatch in found:
		if one.get_string(1) != "tips over":
			return false
	return true


## The mates a refusal offers ("what does mate: …"), each as attach takes it.
func _offers(said: String) -> Array:
	var at: int = said.find("what does mate: ")
	if at < 0:
		return []
	var rest: String = said.substr(at + "what does mate: ".length())
	var end: int = rest.find("\n")
	if end >= 0:
		rest = rest.left(end)
	rest = rest.strip_edges().trim_suffix(".")
	var out: Array = []
	for one: String in rest.split("; "):
		var words: String = one.strip_edges().replace(" (the same spot)", "").replace(" (nearest)", "")
		var parsed: Variant = JSON.parse_string("{" + words + "}")
		if parsed is Dictionary:
			out.append(parsed)
	return out


func _where_said(said: String) -> String:
	var at: int = said.find("attaches to")
	if at < 0:
		at = said.find("goes on")
	return (said.substr(at, 220) if at >= 0 else said.left(160)).replace("\n", " ")


# -- sets: a real set as it stands, checked -----------------------------------


func _case_sets() -> void:
	print("\n── sets: five real sets opened and checked as they stand ──")
	for name: String in ["6054-1.mpd", "5540-1.mpd", "358-1.mpd", "8257-1.mpd", "346-2.mpd"]:
		await _bare()
		var path: String = await _own_copy(name)
		if path.is_empty():
			continue
		var opened: int = int(_main.call("_open", path))
		await _frames(30)
		var inv: Array = _inventory()
		# A brick far off, alone: what the check says of the set beside it.
		var far: String = await _call_as("s", "check_design", {"edit": {"add": [{"part": "3005",
			"color": 4, "x": 90, "y": 0, "z": 90}]}})
		var far_overlaps: int = far.count("overlap")
		# A copy of a standing part on top of itself: an overlap, whatever else.
		var model: Assistant.Model = _assistant._model_from_world()
		var twin: Dictionary = {}
		for p: Assistant.Placement in model.placements:
			if p.section.is_empty() and p.attached_to == null:
				twin = {"part": p.part, "color": 4, "x": p.x, "y": p.y, "z": p.z, "face": p.face,
					"rot": p.rot}
				break
		var twin_said: String = ""
		if not twin.is_empty():
			twin_said = await _call_as("s", "check_design", {"edit": {"add": [twin]}})
		_seen("%s: %d parts opened; far brick: %d overlaps, %s" % [name, opened, far_overlaps,
			far.left(240).replace("\n", " | ")])
		_seen("%s: a twin of %s: %s" % [name, JSON.stringify(twin), twin_said.left(240)
			.replace("\n", " | ")])
		_check("%s: a check of the set beside a far brick names no overlap of the set with itself"
			% name, not far.contains("already on the baseplate"))
		_check("%s: a part laid on a standing one is an overlap" % name,
			twin.is_empty() or twin_said.contains("overlap"))
		_check("%s: the checks changed nothing" % name, _inventory() == inv)


# -- joints: hinges and clips, said against what is true ----------------------


## The headings a check says a part loose under: the exact check's pieces
## nothing joins ("not held"), parts held up only by those ("floating"), the
## pieces apart ("loose"), and the advice for a part on a smooth face.
const LOOSE_HEADINGS: Array[String] = ["not held", "floating", "loose", "Resting on a smooth face"]


## The heading under which [param said] names one of [param parts] loose, or
## "". A check says each heading on a line of its own ("not held (1):") and
## its items indented under it, so a line holds the part and never the word:
## read line by line, the heading and its item were never on one line, and
## every case read "not said" whatever the check said (toolfric4). An item
## names its subject first, "brick 0 (3937 ...) and 2 parts joined to it
## rests on brick 3 (3068b ...)": the part counts only there, before the
## first ")", not as what something else rests on.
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


## Four 6 x 6 smooth tiles meeting at the origin: 12 x 12 studs of smooth face.
func _smooth_floor() -> Array:
	var floor_tiles: Array = []
	for at: Vector2i in [Vector2i(0, 0), Vector2i(-6, 0), Vector2i(0, -6), Vector2i(-6, -6)]:
		floor_tiles.append({"part": "10202", "color": 15, "x": at.x, "y": 0, "z": at.y})
	return floor_tiles


func _case_joints() -> void:
	print("\n── joints: hinges and clips on tiles, on studs, nested ──")
	var hinge: Dictionary = {"name": "S", "x": 0, "y": 1, "z": 0, "hinge": "tilting", "axis": "x"}
	# Where a design puts a part that takes studs on a 2 x 2 tile, the check lays
	# the tile again as the plate of its size (Assistant._studs_where_stood_on),
	# so the part is clutched in what is built: on a 3068b the hinge base and the
	# clip are held, and said so (toolfric4). A smooth face the check keeps is a
	# 6 x 6 tile (10202, which has no plate of its size) or a tile in a section.
	var cases: Array = [
		# [what, bricks, sections, parts said loose (any of), whether they should
		# be, whether the check lays a tile again as a plate first]
		["a hinge base on a smooth 6 x 6 tile", _smooth_floor() + [
			{"part": "3023", "color": 4, "x": 0, "y": 0, "z": 0, "section": "S"}], [hinge],
			["3937", "3938"], true, false],
		["a hinge base on a 2 x 2 tile, laid again as a plate under it",
			[{"part": "3068b", "color": 15, "x": 0, "y": 0, "z": 0},
			{"part": "3023", "color": 4, "x": 0, "y": 0, "z": 0, "section": "S"}], [hinge],
			["3937", "3938"], false, true],
		["a hinge base on a plate's studs", [{"part": "3022", "color": 15, "x": 0, "y": 0, "z": 0},
			{"part": "3023", "color": 4, "x": 0, "y": 0, "z": 0, "section": "S"}], [hinge], "3937",
			false],
		["a hinge base on a tile in a section of its own",
			[{"part": "3001", "color": 1, "x": 0, "y": 0, "z": 0, "section": "P"},
			{"part": "3068b", "color": 15, "x": 0, "y": 3, "z": 0, "section": "P"},
			{"part": "3023", "color": 4, "x": 0, "y": 0, "z": 0, "section": "S2"}],
			[{"name": "P", "x": 4, "y": 0, "z": 4},
			{"name": "S2", "x": 0, "y": 4, "z": 0, "hinge": "tilting", "axis": "x", "within": "P"}],
			"3937", true],
		["a hinge base on a tile, its top half's plate on a wall",
			[{"part": "3068b", "color": 15, "x": 0, "y": 0, "z": 0},
			{"part": "3001", "color": 1, "x": 0, "y": 0, "z": 3},
			{"part": "3001", "color": 1, "x": 0, "y": 3, "z": 3},
			{"part": "3034", "color": 4, "x": 0, "y": 0, "z": 0, "section": "S"}], [hinge], "3937",
			false],
		["a banana in a 15712's clip on a plate", [{"part": "3020", "color": 72, "x": 0, "y": 0,
			"z": 0}, {"part": "15712", "color": 72, "x": 0, "y": 1, "z": 0, "name": "clip"},
			{"part": "33085", "color": 14, "name": "banana",
				"attach": {"to": "clip.clip[0]", "by": "bar[0]"}}], [], "33085", false],
		["a 15712 clip resting on a smooth 6 x 6 tile, its banana nowhere else",
			_smooth_floor() + [{"part": "15712", "color": 72, "x": 0, "y": 1, "z": 0,
			"name": "clip"}, {"part": "33085", "color": 14, "name": "banana",
				"attach": {"to": "clip.clip[0]", "by": "bar[0]"}}], [], ["15712", "33085"], true,
			false],
		["a 15712 clip on a 2 x 2 tile, laid again as a plate under it", [{"part": "3068b",
			"color": 72, "x": 0, "y": 0, "z": 0}, {"part": "15712", "color": 72, "x": 0, "y": 1,
			"z": 0, "name": "clip"}, {"part": "33085", "color": 14, "name": "banana",
				"attach": {"to": "clip.clip[0]", "by": "bar[0]"}}], [], ["15712", "33085"], false,
			true],
		# Both halves of a hinge lying flat on one smooth tile: the joint holds
		# each half to the other, and neither to anything; the pair slides off
		# whole. Each half's mate rests on the tile, which stands on the ground.
		# A floor of four 6 x 6 tiles round the hinge, so both halves lie on
		# smooth tile whichever way the base runs.
		["a click hinge lying flat on smooth tiles", _smooth_floor() + [{"part": "3024",
			"color": 4, "x": 0, "y": 0, "z": 0, "section": "S"}],
			[{"name": "S", "x": 0, "y": 1, "z": 0, "hinge": "click", "axis": "x"}],
			"44302", true],
		["a clip-and-bar hinge lying flat on smooth tiles", _smooth_floor() + [{"part": "3024",
			"color": 4, "x": 0, "y": 0, "z": 0, "section": "S"}], [{"name": "S", "x": 0, "y": 1,
			"z": 0, "hinge": "clip", "axis": "z"}], "60478", true],
	]
	# What the check says as it works: "laid 1 tile again as plates, ...".
	var notes: Array[String] = []
	_assistant.progress.connect(func(note: String) -> void: notes.append(note))
	for one: Array in cases:
		await _bare()
		var args: Dictionary = {"bricks": one[1]}
		if not (one[2] as Array).is_empty():
			args["sections"] = one[2]
		notes.clear()
		var said: String = await _call_as("j", "check_design", args)
		var parts: Array = one[3] if one[3] is Array else [one[3]]
		var under: String = _said_loose(said, parts)
		var relaid: bool = notes.any(func(note: String) -> bool:
			return note.begins_with("laid ") and note.contains("again as plates"))
		_seen("%s: %s" % [one[0], said.right(700).replace("\n", " | ")])
		_check("%s: %s said loose or floating %s%s, and it %s" % [one[0], "/".join(parts),
			str(not under.is_empty()), " (%s)" % under if not under.is_empty() else "",
			"is" if bool(one[4]) else "is not"], under.is_empty() != bool(one[4]))
		if one.size() > 5:
			_check("%s: the tile under it laid again as a plate %s, and it %s" % [one[0],
				str(relaid), "is" if bool(one[5]) else "is not"], relaid == bool(one[5]))
