## tfq3: whatever the person does while a session's submit_design is at work,
## a refusal never puts the room made for it back over what they did, and the
## session is told what is on the baseplate. Each case starts a design that
## will be refused (it floats) over the untouched example car, or over an
## untitled bare model with a history, and the person acts the moment the room
## is made and the call is still checking: Open, Open recent (File, Open's
## list), a file handed to the app (dropped in), New, an edit, Undo, Redo, a
## Save, a Build together session started, another window's save. And
## BestOfTwo's second design, put down in place of the first minutes after it
## ended, only over the first as it ended: not over a model opened meanwhile,
## nor over the first undone. The person's file's bytes are held to their
## hash before and after. Run the same file on the release tip: there the
## Save, the Build together session and the second design's cases fail.
##
##   godot --headless --path . --script src/dev/tfq3_probe.gd
##   tools/probe.sh tfq3_probe
extends SceneTree

const CAR := "res://models/car.ldr"
## nest.mpd as the repo keeps it (kt4review's fixture): 17 parts, "Nested Test".
const NEST := "res://src/dev/fixtures/mlattack/kt4review-_nest.mpd"
var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _connector: ClaudeConnector
var _assistant: Assistant
var _verbs: EditVerbs
var _bar: ModelBar
var _next: int = 0
var _bg: Dictionary = {}
var _car_parts: int = 0
## What hears the person's parts for the BestOfTwo of the moment.
var _two_heard: Callable = Callable()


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
	_assistant = _main.get("_assistant")
	_verbs = _main.get("_verbs")
	_bar = _main.get("_bar")
	print("tfq3 at %s" % ProjectSettings.globalize_path("res://"))
	await _car()
	_car_parts = _parts()
	_check("the example car opens untouched (%d parts)" % _car_parts, _car_parts > 0
		and bool(_main.call("car_untouched")))
	await _room_cases()
	await _best_of_two_cases()
	print("")
	print("tfq3: %d of %d FAILED" % [_failures, _checks] if _failures > 0
		else "tfq3: all %d held" % _checks)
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
	return _world.brick_count() - _store.scenery.size()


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


func _said() -> String:
	var steps: Array = _builder.steps_now()
	return "\"%s\" %d parts, car %s, undo %d redo %d, gen %d, known \"%s\"" % [_store.title, _parts(),
		str(_main.call("car_untouched")), (steps[0] as Array).size(), (steps[1] as Array).size(),
		_world.generation(), str(_store.get("_known_path"))]


func _bare() -> void:
	_main.call("clear_model")
	await _frames(3)
	_store.begin(ModelStore.UNTITLED)
	_builder.forget_history()
	_main.set("_sample_untouched", false)
	if _assistant.has_method("fresh_eyes"):
		_assistant.fresh_eyes().begin()
	await _frames(6)


func _car() -> void:
	await _bare()
	_main.set("_sample_untouched", int(_main.call("_open", CAR)) > 0)
	_main.call("_lay_baseplate")
	await _frames(20)


## A design that does not hold together, big enough that its check gives
## frames back while it works.
func _floating(name: String) -> Dictionary:
	var bricks: Array = []
	for n: int in 12:
		bricks.append({"part": "3001", "color": 4, "x": (n % 4) * 5, "y": 30 + 3 * (n / 4),
			"z": 0, "rot": 0})
	return {"name": name, "description": "a slender tower", "floor": "none", "bricks": bricks,
		"assemblies": [{"name": "block", "x_from": 0, "x_to": 20, "z_from": 0, "z_to": 2}],
		"features": []}


## nest.mpd copied into the person's models: its path.
func _own_nest() -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ModelStore.SAVE_DIR))
	var to: String = ModelStore.SAVE_DIR + "nest.mpd"
	var out: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	out.store_buffer(FileAccess.get_file_as_bytes(NEST))
	out.close()
	await _frames(2)
	return to


static func _hash(path: String) -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "(none)"


## A part put down by the person, as a click puts one: the step it keeps.
func _place_by_hand(x: float) -> int:
	_builder.held_part = "3001"
	_builder.held_color = 1
	_builder.held_rotation = 0
	_builder.update_preview(Vector3(x, 2000.0, -200.0), Vector3.DOWN)
	return _builder.place()


## A refused design started by chat [param chat] over what stands, and
## [param act] done the moment its room is made while it is checked. Waits
## for the call and [param settled] (an open over frames) to end: {mid,
## frames, said}.
func _act_mid_call(chat: String, design: Dictionary, act: Callable,
		settled: Callable = Callable()) -> Dictionary:
	_bg = {}
	var title_before: String = _store.title
	_spawned(chat, "submit_design", design)
	var done: Dictionary = {"mid": false, "frames": 0}
	for n: int in 1200:
		if _bg.has("done"):
			break
		if CommandSocket.at_work() and _store.title != title_before:
			act.call()
			done["mid"] = true
			done["frames"] = n
			break
		await process_frame
	for _n: int in 3000:
		if _bg.has("done") and (not settled.is_valid() or bool(settled.call())):
			break
		await process_frame
	await _frames(10)
	done["said"] = str(_bg.get("said", ""))
	return done


## What the session was told is what stands: the model as it was (the car
## back, its parts) or changed, with the parts on the baseplate now.
func _told_truly(what: String, said: String, given_back: bool) -> void:
	var parts: String = "empty" if _parts() == 0 else "%d part%s" % [_parts(),
		"" if _parts() == 1 else "s"]
	var how: String = "as it was before this call" if given_back else "changed while it was checked"
	# Changed, the model standing named: the person's, not the design's room.
	var named: String = "" if given_back else "\"%s\", " % _store.title
	_check("%s: the session is told the model %s, %s%s" % [what, how, named, parts],
		said.contains(how) and said.contains(named + parts))


# -- the room: a refused design over the car, the person acting meanwhile -------


func _room_cases() -> void:
	print("\n── a refused design over the example car; the person acts while it is checked ──")
	var nest: String = await _own_nest()
	var nest_bytes: String = _hash(nest)
	await _bare()
	_main.call("_open", nest)
	await _frames(20)
	var nest_parts: Array = _inventory()
	var nest_title: String = _store.title
	_check("nest.mpd opens alone (\"%s\", %d parts)" % [nest_title, nest_parts.size()],
		nest_parts.size() > 0)

	# Nothing done: the car comes back, and the session is told so.
	await _car()
	var car: Array = _inventory()
	var mid: Dictionary = await _act_mid_call("t0", _floating("Floating Z"), func() -> void: pass)
	_seen("none: %s" % _said())
	_check("none: nothing done meanwhile, the example car is back untouched",
		_inventory() == car and bool(_main.call("car_untouched")))
	_told_truly("none", mid["said"], true)

	# Open (File, Open of a file: at once).
	await _car()
	var placed: Array = [0]
	mid = await _act_mid_call("t1", _floating("Floating A"), func() -> void:
		placed[0] = int(_main.call("_open", nest)))
	_seen("open (%d placed, mid %s): %s" % [placed[0], mid["mid"], _said()])
	_check("open: nest.mpd stands, not the car", bool(mid["mid"]) and int(placed[0]) > 0
		and _inventory() == nest_parts and _store.title == nest_title
		and not bool(_main.call("car_untouched")))
	_told_truly("open", mid["said"], false)
	_check("open: nest.mpd on disk untouched (sha256)", _hash(nest) == nest_bytes)

	# Open recent, or a save picked in File, Open's list: opened over frames.
	await _car()
	mid = await _act_mid_call("t2", _floating("Floating B"), func() -> void:
		_bar.open_with_progress(nest),
		func() -> bool: return _store.title == nest_title and not _store.laying)
	_seen("recent (mid %s): %s" % [mid["mid"], _said()])
	_check("open recent: nest.mpd stands, not the car", bool(mid["mid"])
		and _inventory() == nest_parts and _store.title == nest_title
		and not bool(_main.call("car_untouched")))
	_check("open recent: nest.mpd on disk untouched (sha256)", _hash(nest) == nest_bytes)

	# A file handed to the app: dropped on the window, or opened from the system.
	# Beside the model at work, in a tab of its own, as a window that is up
	# takes one (deskreopen): read there, then the window back to its first tab.
	await _car()
	var docs: DocumentManager = _main.get("_docs")
	var home: DocView = docs.active()
	mid = await _act_mid_call("t3", _floating("Floating C"), func() -> void:
		_main.call("_open_given", ProjectSettings.globalize_path(nest)),
		func() -> bool: return docs.active().doc.store.title == nest_title and not docs.active().doc.store.laying)
	var beside: ModelDocument = docs.active().doc
	_world = beside.world
	_store = beside.store
	_builder = beside.builder
	_seen("dropped (mid %s): %s" % [mid["mid"], _said()])
	_check("a file dropped in: nest.mpd stands in a tab of its own, the car's tab left", bool(mid["mid"])
		and docs.active() != home and _inventory() == nest_parts)
	_check("a file dropped in: nest.mpd on disk untouched (sha256)", _hash(nest) == nest_bytes)
	docs.show_view(home)
	for view: DocView in docs.views.duplicate():
		if view != home:
			docs.remove(view)
	_main.call("_show_tabs")
	_world = home.doc.world
	_store = home.doc.store
	_builder = home.doc.builder
	await _frames(4)

	# New.
	await _car()
	mid = await _act_mid_call("t4", _floating("Floating D"), func() -> void:
		_bar._start_new())
	_seen("new (mid %s): %s" % [mid["mid"], _said()])
	_check("new: the new model stays, empty and untitled", bool(mid["mid"]) and _parts() == 0
		and _store.title == ModelStore.UNTITLED and not bool(_main.call("car_untouched")))
	_told_truly("new", mid["said"], false)

	# An edit: a part put down by hand.
	await _car()
	var down: Array = [0]
	mid = await _act_mid_call("t5", _floating("Floating E"), func() -> void:
		down[0] = _place_by_hand(0.0))
	_seen("edit (%d, mid %s): %s" % [down[0], mid["mid"], _said()])
	_check("an edit: the person's part stands, not the car", bool(mid["mid"]) and int(down[0]) != 0
		and _parts() == 1 and not bool(_main.call("car_untouched")))
	_told_truly("edit", mid["said"], false)

	# Undo and Redo over an untitled bare model with a history.
	await _bare()
	var a: int = _place_by_hand(0.0)
	await _frames(3)
	_builder.clear_selection()
	_builder.selection[a] = true
	await _verbs.press("delete")
	await _frames(3)
	mid = await _act_mid_call("t6", _floating("Floating F"), func() -> void:
		_verbs.press("undo"))
	_seen("undo (mid %s): %s" % [mid["mid"], _said()])
	_check("undo: the part the person's Undo put back stands", bool(mid["mid"]) and _parts() == 1)
	_told_truly("undo", mid["said"], false)
	await _bare()
	a = _place_by_hand(0.0)
	await _frames(3)
	await _verbs.press("undo")
	await _frames(3)
	mid = await _act_mid_call("t7", _floating("Floating G"), func() -> void:
		_verbs.press("redo"))
	_seen("redo (mid %s): %s" % [mid["mid"], _said()])
	_check("redo: the part the person's Redo put back stands", bool(mid["mid"]) and _parts() == 1)
	_told_truly("redo", mid["said"], false)

	# Save: the room saved by the person under the design's name.
	await _car()
	var saved: Array = ["", false]
	mid = await _act_mid_call("t8", _floating("Floating H"), func() -> void:
		saved[0] = ModelStore.saved_path(_store.title)
		saved[1] = _store.save_file(str(saved[0]), _store.title))
	var saved_bytes: String = _hash(str(saved[0]))
	_seen("save (%s, %s, mid %s): %s" % [saved[0], saved[1], mid["mid"], _said()])
	_check("save: the model the person saved stays, bound to its file, not the car",
		bool(mid["mid"]) and bool(saved[1]) and str(_store.get("_known_path")) == str(saved[0])
		and not bool(_main.call("car_untouched")))
	_told_truly("save", mid["said"], false)
	await _frames(5)
	_check("save: the saved file's bytes as Save wrote them (sha256)",
		_hash(str(saved[0])) == saved_bytes and saved_bytes != "(none)")
	if FileAccess.file_exists(str(saved[0])):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(str(saved[0])))

	# A Build together session started on the room.
	await _car()
	var together: Node = _main.get("_together")
	if together == null:
		_check("together: Build together can be made here", false)
	else:
		var gen: Array = [-1]
		mid = await _act_mid_call("t9", _floating("Floating I"), func() -> void:
			# What start() leaves once the server answers: the session live on
			# the model as it stands (Together._begin_own).
			together.set("_generation", _world.generation())
			together.set("link", "https://brickworks.diy/app?together=tfq3probe")
			together.set("live", true)
			gen[0] = _world.generation())
		_seen("together (mid %s): %s" % [mid["mid"], _said()])
		_check("together: the session's model is not replaced under it (gen %d -> %d)"
			% [gen[0], _world.generation()], bool(mid["mid"]) and _world.generation() == int(gen[0])
			and not bool(_main.call("car_untouched")))
		together.set("live", false)
		together.set("link", "")

	# Another window saves the person's file while this one's call works: the
	# file is that window's, and nothing here changed, so the car is back.
	await _car()
	var other: String = ModelStore.SAVE_DIR + "other window.ldr"
	var other_bytes: Array = [""]
	mid = await _act_mid_call("t10", _floating("Floating J"), func() -> void:
		var out: FileAccess = FileAccess.open(other, FileAccess.WRITE)
		out.store_string("0 Other Window\n0 Name: other window.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n")
		out.close()
		other_bytes[0] = _hash(other))
	_seen("another window (mid %s): %s" % [mid["mid"], _said()])
	_check("another window's save: its file as it wrote it (sha256), the car back here",
		bool(mid["mid"]) and _hash(other) == str(other_bytes[0]) and _inventory() == car)
	if FileAccess.file_exists(other):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(other))


# -- BestOfTwo: the second in place of the first, only over the first ---------


## A BestOfTwo as the panel makes one, its first design [param first_parts]
## laid by the assistant as one step and ended.
func _two_after_first(first_parts: int) -> Node:
	await _bare()
	var two: Node = Later.make(&"BestOfTwo")
	two.set("world", _world)
	two.set("builder", _builder)
	two.set("library", _main.get("_library"))
	two.set("store", _store)
	root.add_child(two)
	# As BestOfTwo.start hears them where it listens: the person's parts, while
	# it lives ([method _done_with] lets go of it). tfq5's hears nothing.
	_two_heard = func(id: int, _part: String) -> void:
		if two.get("_theirs") is Dictionary:
			(two.get("_theirs") as Dictionary)[id] = true
	_builder.placed.connect(_two_heard)
	# Laid as the first design lays its parts: one step, the session's
	# (Builder.by, as ClaudeStep keeps a call's).
	Builder.by(Builder.begin("first"), func() -> void:
		var steps: Array = []
		for n: int in first_parts:
			var at := Transform3D(Basis.IDENTITY, Vector3(n * 80.0, 0.0, 0.0))
			var id: int = _world.add_brick("3001", 4, at)
			steps.append({"undo": "remove", "brick": id})
		_builder.record(steps, "the first design"))
	await _frames(3)
	two.call("_first_ended", true, "first")
	return two


## Why [param two] held its second, as it says (BestOfTwo.held), and what it
## decides on: whether the person holds anything, the sub-assembly entered,
## and the steps kept since it began with whose each is.
func _why(two: Node) -> String:
	var began: Variant = two.get("_began")
	var since: Variant = _builder.call("steps_since", int((began as Dictionary).get("depth", 0))) \
		if began is Dictionary and _builder.has_method("steps_since") else null
	var whose := PackedStringArray()
	for step: Variant in (since as Array if since is Array else []):
		whose.append("%s:%s" % [str((step as Dictionary).get("words", "")).left(24),
			str((step as Dictionary).get(Builder.BY, ""))])
	return "held \"%s\", hand %s, inside \"%s\", steps since [%s]" % [str(two.get("held")),
		str(_builder.call("holds_anything")) if _builder.has_method("holds_anything") else "?",
		_builder.place_group, ", ".join(whose)]


## [param two] gone, and what heard the person's parts for it with it.
func _done_with(two: Node) -> void:
	if _builder.placed.is_connected(_two_heard):
		_builder.placed.disconnect(_two_heard)
	two.queue_free()


const SECOND := "0 Second\n0 Name: second.ldr\n1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n" \
	+ "1 14 40 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n"


func _best_of_two_cases() -> void:
	print("\n── BestOfTwo: the second design put down only over the first as it ended ──")
	var nest: String = ModelStore.SAVE_DIR + "nest.mpd"
	# Nothing done: the second goes down in the first's place.
	var two: Node = await _two_after_first(3)
	var put: bool = bool(two.call("_put_down", SECOND))
	_seen("two, nothing done: put %s, %s; %s" % [put, _said(), _why(two)])
	_check("two: nothing done, the second stands in the first's place (2 parts)", put and _parts() == 2)
	_done_with(two)

	# The person opened their file while the two were compared.
	two = await _two_after_first(3)
	_main.call("_open", nest)
	await _frames(20)
	var opened: Array = _inventory()
	put = bool(two.call("_put_down", SECOND))
	_seen("two, opened meanwhile: put %s, %s; %s" % [put, _said(), _why(two)])
	_check("two: a model opened meanwhile stays whole, nothing swapped (%d parts)" % _parts(),
		not put and _inventory() == opened and opened.size() > 0)
	_done_with(two)

	# The person undid the first design while the two were compared.
	two = await _two_after_first(3)
	await _verbs.press("undo")
	await _frames(3)
	var undone: int = _parts()
	put = bool(two.call("_put_down", SECOND))
	_seen("two, first undone: put %s, %s; %s" % [put, _said(), _why(two)])
	_check("two: the first undone, the second is not put down over the empty model (%d -> %d)"
		% [undone, _parts()], not put and _parts() == undone)
	_done_with(two)

	# A part the person put down meanwhile stays, and the first with it: any step
	# of the person's keeps the first (tfq5, BestOfTwo._first_only; tfq3 had
	# the second go down beside it).
	two = await _two_after_first(3)
	var theirs: int = _place_by_hand(-400.0)
	await _frames(3)
	put = bool(two.call("_put_down", SECOND))
	_seen("two, a part of theirs meanwhile: put %s, %s; %s" % [put, _said(), _why(two)])
	_check("two: a part the person put down stays, the first beside it, the second not put over"
		+ " their work (%d parts)" % _parts(),
		not put and theirs != 0 and _world.get_brick(theirs) != null and _parts() == 4)
	_done_with(two)
