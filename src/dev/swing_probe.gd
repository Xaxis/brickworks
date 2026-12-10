## A gate swings on its one stud, and each hinge turns as far as its parts do.
##
##   godot --headless --path . --script src/dev/swing_probe.gd [-- --pictures=DIR]
##
## The Ideas apiary's garden gate (bench/results/ideas2-2026-12-09, designs/
## bee FINAL.txt) was a section on a 1 x 1 round plate: at yaw 90 or -90 its
## plate left its stud and ran into the post beside it, because a section's
## yaw turned about its corner. Said swivel: true, it turns about its first
## stud's middle, as the plastic does: the plate stays on its stud, the fence
## swings, both ways. Said without it, the refusal says how.
##
## And the designer's roof stopped at 95 degrees. That is the tilting hinge
## brick's own travel (its top's fingers meet its base at 95.4 degrees by
## the exact shapes, docs/MECHANISMS.md §35; sold, it opens to a right
## angle), not a table's guess. Each of three kinds is turned here through
## its travel on an empty base: the tilting hinge to 95 and not past, the
## click hinge to 90 and only on its clicks, the clip on its bar as far as
## its parts let it, which must be past where the tilting hinge stops (the
## joint to hang a lid on that opens further), and where it stops it must be
## its own two parts that stop it.
extends SceneTree

var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _assistant: Assistant
var _failed: int = 0
var _passed: int = 0
var _store: ModelStore
## --pictures=DIR: the swung gate and the clip at its furthest, as DIR/*.ldr.
var _pictures: String = ""

const GROUND := {"part": "3958", "color": 2, "x": 0, "y": 0, "z": 0}


func _keep(name: String) -> void:
	if _pictures.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	_store.save_file(_pictures.path_join(name + ".ldr"), name)


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("FAIL: no catalogue")
		quit(1)
		return
	_world = BrickWorld.new()
	_world.library = _library
	get_root().add_child(_world)
	_builder = Builder.new()
	_builder.world = _world
	_builder.library = _library
	get_root().add_child(_builder)
	_assistant = Assistant.new()
	_assistant.library = _library
	_assistant.world = _world
	_assistant.builder = _builder
	get_root().add_child(_assistant)
	_store = ModelStore.new()
	_store.world = _world
	_store.library = _library
	_store.builder = _builder
	_store.keeps = false
	await process_frame
	await _gate()
	await _hinge_travel()
	print("swing probe: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _clear() -> void:
	_assistant.clear_built()
	_world.clear()
	_builder.lattice.clear()


func _say_tool(tool: String, input: Dictionary) -> String:
	var answer: Variant = await _assistant.use_tool(tool, input)
	var text: String = ""
	if answer is Array:
		for block: Variant in answer:
			if block is Dictionary and (block as Dictionary).get("type", "") == "text":
				text += str((block as Dictionary)["text"])
	else:
		text = str(answer)
	return text.replace("\n", " / ")


func _where(part: String) -> Vector3:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == part:
			return brick.transform.origin
	return Vector3.INF


## The bee's gate: a 1 x 1 round plate on the ground plate's stud at 2, 2,
## a 1 x 4 fence on it, a post of two bricks west of it and a plate north of
## it, each a stud from the gate's stud, where a turn about the corner puts
## the round plate.
func _gate() -> void:
	for swivel: bool in [true, false]:
		_clear()
		var section: Dictionary = {"name": "gate", "x": 2, "y": 1, "z": 2, "yaw": 0}
		if swivel:
			section["swivel"] = true
		var said: String = await _say_tool("submit_design", {"name": "gate",
			"description": "a gate on one stud", "sections": [section],
			"bricks": [GROUND,
				{"part": "3005", "color": 72, "x": 1, "y": 1, "z": 2},
				{"part": "3005", "color": 72, "x": 1, "y": 4, "z": 2},
				{"part": "3024", "color": 72, "x": 2, "y": 1, "z": 1},
				{"part": "6141", "color": 70, "x": 0, "y": 0, "z": 0, "section": "gate"},
				{"part": "3633", "color": 70, "x": 0, "y": 1, "z": 0, "section": "gate"}]})
		if not said.begins_with("Built"):
			_say(false, "", "the gate (swivel %s) is not built shut: %s" % [swivel, said.left(400)])
			continue
		var plate: Vector3 = _where("6141")
		var fence: Vector3 = _where("3633")
		# Not 45: a 1 x 4 fence's near corner swings 14 LDU out from the stud
		# there, into the post beside it, as the plastic's would.
		for yaw: float in [90.0, -90.0]:
			var turned: String = await _say_tool("edit_model",
				{"sections": [{"name": "gate", "yaw": yaw}]})
			if swivel:
				var still: Vector3 = _where("6141")
				var swung: Vector3 = _where("3633")
				_say(turned.begins_with("Done") and Vector2(still.x, still.z).distance_to(
						Vector2(plate.x, plate.z)) < 0.5 and swung.distance_to(fence) > 10.0,
					"the gate said swivel swings to yaw %s on its stud: the plate stays, the fence moves %.0f LDU"
						% [yaw, swung.distance_to(fence)],
					"the gate said swivel at yaw %s: %s (plate %s -> %s, fence %s -> %s)" % [yaw,
						turned.left(400), plate, still, fence, swung])
				if yaw == 90.0 and turned.begins_with("Done"):
					_keep("gate_swung")
			elif yaw == 90.0:
				_say(turned.begins_with("Not applied") and turned.contains("swivel: true"),
					"the gate said without swivel is refused at yaw 90, and told to say swivel",
					"the gate without swivel at yaw 90: %s" % turned.left(400))
			# Back shut for the next.
			await _say_tool("edit_model", {"sections": [{"name": "gate", "yaw": 0}]})


## A panel on each kind of hinge, turned through its travel.
func _hinge_travel() -> void:
	var cases: Array = [
		["tilting", [[60.0, true, ""], [95.0, true, ""], [100.0, false, "at most 95"],
			[120.0, false, "hinge \"clip\""]]],
		["click", [[90.0, true, ""], [45.0, true, ""], [50.0, false, "every 22.5"],
			[112.5, false, "at most 90"]]],
	]
	for case: Array in cases:
		var kind: String = case[0]
		if not Hinges.available(kind, _library):
			_say(false, "", "%s: this build cannot lay that hinge" % kind)
			continue
		await _panel(kind)
		for row: Array in case[1]:
			var said: String = await _say_tool("edit_model",
				{"sections": [{"name": "lid", "pitch": row[0]}]})
			var took: bool = said.begins_with("Done")
			_say(took == bool(row[1]) and (took or said.contains(str(row[2]))),
				"%s hinge at %s: %s" % [kind, row[0], "stands" if took else "refused, \"%s\"" % row[2]],
				"%s hinge at %s: %s" % [kind, row[0], said.left(400)])
			if took:
				await _say_tool("edit_model", {"sections": [{"name": "lid", "pitch": 0}]})
	# The clip on its bar: as far as its two parts let it.
	if not Hinges.available("clip", _library):
		_say(false, "", "clip: this build cannot lay that hinge")
		return
	await _panel("clip")
	var furthest: float = 0.0
	var stopped: String = ""
	var angle: float = 15.0
	while angle <= 180.0:
		var said: String = await _say_tool("edit_model",
			{"sections": [{"name": "lid", "pitch": angle}]})
		if not said.begins_with("Done"):
			stopped = said
			break
		furthest = angle
		if angle == 120.0:
			_keep("clip_120")
		angle += 15.0
	print("    clip and bar: turns to %s, stopped past it: %s" % [furthest, stopped.left(300)])
	_say(furthest > 95.0,
		"clip on its bar turns to %s degrees, past the tilting hinge's 95" % furthest,
		"clip on its bar stops at %s: %s" % [furthest, stopped.left(300)])
	_say(stopped.is_empty() or stopped.contains("63868") or stopped.contains("60478"),
		"clip on its bar: what stops it is its own two parts",
		"clip on its bar: stopped by something else: %s" % stopped.left(300))


## A 1 x 2 plate on a hinge of [param kind] on a 2 x 2 brick on the ground.
func _panel(kind: String) -> void:
	_clear()
	var said: String = await _say_tool("submit_design", {"name": "panel " + kind,
		"description": "a lid on a %s hinge" % kind,
		"sections": [{"name": "lid", "x": 2, "y": 4, "z": 2, "hinge": kind, "pitch": 0}],
		"bricks": [GROUND, {"part": "3003", "color": 72, "x": 2, "y": 1, "z": 2},
			{"part": "3023", "color": 4, "x": 0, "y": 0, "z": 0, "section": "lid"}]})
	if not said.begins_with("Built"):
		_say(false, "", "a lid on a %s hinge is not built: %s" % [kind, said.left(400)])


func _say(ok: bool, good: String, bad: String) -> void:
	if ok:
		_passed += 1
		print("PASS: " + good)
	else:
		_failed += 1
		print("FAIL: " + bad)
