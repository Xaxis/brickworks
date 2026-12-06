## docedit: documents step 3 (docmodel.md, section 4). Every change to the
## window's model goes through its document's edit (ModelDocument.edit), and a
## wire trips when one does not: a change made with no edit open, or made by an
## edit planned in another model before a wait.
##
##   godot --headless --path . --script src/dev/docedit_probe.gd -- [--dc-cases=door,outside,stale,await,passing,steps]
##
## In a window (by hand, under xvfb-run as tools/probe.sh runs one), with
## --pictures=DIR: the stale case's note over the model saved as
## DIR/refused_WxH.png.
##
##   door     the builder's verbs, a session's tool and the edits the window's
##            writers open trip nothing; each that changes a part moves the
##            document's revision, one that changes none does not; a world
##            that is no document's (a stage) is changed with no edit and trips
##            nothing; a probe's own change is excused and counted.
##   outside  planted: an add, a move, a paint, a removal, a turn and a clear
##            made with no edit open, the probe's excuse taken away: each trips
##            the wire once, as an outside change, and names this file's line.
##   stale    a ticket taken on "Castle", the model cleared for a new one, then
##            an edit handed the ticket: refused, its work never runs, nothing
##            lands, no revision moves, counted as refused (never a trip), and
##            the person told once in plain words naming Castle; the counts
##            said for the counts line and for a session over MCP.
##   await    the same across real waits, through the builder's own edit
##            (Builder.edit), another model opened between: refused, the part
##            keeps its colour; a ticket of the model still open lands.
##   passing  a probe's adds handed through Builder.by, by_wait and laid_as are
##            the probe's (excused), never a trip named on builder.gd.
##   steps    a step edit through Shell.change_steps moves the revision and
##            trips nothing; AuthorSteps.move outside any edit trips once.
## The wire is kept quiet for the planted ones (say_trips), so probe.sh's
## EDIT TRIPWIRE check stays for real ones, and counted instead.
extends SceneTree

const CAR := "res://models/car.ldr"

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _doc: ModelDocument
var _cases: PackedStringArray = PackedStringArray(["door", "outside", "stale", "await", "passing", "steps"])
## --pictures=DIR: in a window, the refusal's note over the model saved there.
var _pictures: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--dc-cases="):
			_cases = arg.trim_prefix("--dc-cases=").split(",", false)
		elif arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_doc = DocumentManager.active_doc(_main)
	Engine.max_fps = 60
	_check("the window's world is its document's (BrickWorld.document)", _world.document == _doc)
	_check("and no edit is open between frames", _world.editing == 0)
	for case: String in _cases:
		print("")
		print("%s:" % case)
		match case:
			"door":
				await _door()
			"outside":
				await _outside()
			"stale":
				await _stale()
			"await":
				await _await()
			"passing":
				await _passing()
			"steps":
				await _steps()
			_:
				_check("a case called %s" % case, false)
	print("")
	print("tripped %d (outside %d), refused %d, probe's own changes excused %d"
		% [ModelDocument.tripped, ModelDocument.tripped_outside, ModelDocument.refused_stale,
			ModelDocument.probe_writes])
	print("docedit: %d of the checks failed" % _failures if _failures > 0 else "docedit: all checks pass")
	quit(1 if _failures > 0 else 0)


func _fresh() -> void:
	_main.call("clear_model")
	await _frames(5)


## A planted trip's words as this probe prints them: without the marker
## probe.sh fails a run on, which is for real ones.
static func _quoted(said: String) -> String:
	return "\"" + said.trim_prefix("EDIT TRIPWIRE: ") + "\""


## Where a brick stands on the floor's plate at [param x], [param z]: its
## origin is its top, the plate's top its studs left out (simulate_probe's).
func _on_floor(x: float, z: float) -> Transform3D:
	var library: PartLibrary = _main.get("_library")
	var top: float = -INF
	for id: Variant in _store.scenery:
		var brick: BrickWorld.Brick = _world.get_brick(int(id))
		if brick == null:
			continue
		var box: AABB = (brick.transform * library.mesh_for(brick.part_id).bounds).abs()
		var studs: float = 4.0 if library.parts[brick.part_id].stud_count > 0 else 0.0
		top = maxf(top, box.end.y - studs)
	return Transform3D(Basis.IDENTITY, Vector3(x, (top if top > -INF else 0.0) + 24.0, z))


func _door() -> void:
	await _fresh()
	var tripped: int = ModelDocument.tripped
	var revision: int = _doc.revision
	var put: int = _builder.put_part("3001", 4, _on_floor(0, 0))
	_check("a part put down by the builder (%d)" % put, put != 0)
	_check("the document's revision moved by one (%d -> %d)" % [revision, _doc.revision],
		_doc.revision == revision + 1)
	_builder.select_bricks([put])
	_check("moved by a stud (10 cells)", _builder.move_selection(Vector3i(10, 0, 0)) == 1)
	_check("painted", _builder.paint_selection(1) == 1)
	_check("undone", _builder.undo())
	_check("redone", _builder.redo())
	revision = _doc.revision
	_builder.select_bricks([put])
	_check("a paint to its own colour changes nothing", _builder.paint_selection(1) == 0)
	_check("and moves no revision (%d)" % _doc.revision, _doc.revision == revision)
	# edit_model as the connector hands it to the window (CommandSocket:
	# assistant.use_tool), as a session's.
	var assistant: Assistant = _main.get("_assistant")
	var said: String = str(await Builder.by_wait("docedit-chat", func() -> Variant:
		return await assistant.use_tool("edit_model", {"recolor": [{"bricks": [put], "color": 14}]})))
	_check("a session's edit_model painted it: %s" % said.get_slice("\n", 0).left(80),
		_world.get_brick(put) != null and _world.get_brick(put).color_code == 14)
	var nested: int = ModelDocument.edit_world(_world, "outer", func() -> int:
		return _builder.put_part("3003", 2, _on_floor(160, 0)))
	_check("an edit around a verb's own edit (%d)" % nested, nested != 0 and _world.editing == 0)
	_check("the wire tripped by none of it (%d)" % (ModelDocument.tripped - tripped),
		ModelDocument.tripped == tripped)
	var stage := BrickWorld.new()
	stage.library = _main.get("_library")
	root.add_child(stage)
	var staged: int = stage.add_brick("3001", 4, Transform3D.IDENTITY)
	stage.move_brick(staged, Transform3D(Basis.IDENTITY, Vector3(20, 0, 0)))
	stage.clear()
	stage.queue_free()
	_check("a stage, no document's, changed with no edit trips nothing",
		staged != 0 and ModelDocument.tripped == tripped)
	var excused: int = ModelDocument.probe_writes
	var own: int = _world.add_brick("3001", 15, Transform3D(Basis.IDENTITY, Vector3(320, 0, 0)))
	_check("a probe's own change to the model is excused and counted (%d)"
		% (ModelDocument.probe_writes - excused),
		own != 0 and ModelDocument.probe_writes == excused + 1 and ModelDocument.tripped == tripped)


func _outside() -> void:
	await _fresh()
	var put: int = _builder.put_part("3001", 4, Transform3D.IDENTITY)
	var tripped: int = ModelDocument.tripped_outside
	ModelDocument.say_trips = false
	ModelDocument.excuse_probes = false
	var plants: Array = [
		["an add", func() -> void: _world.add_brick("3001", 2, Transform3D(Basis.IDENTITY, Vector3(80, 0, 0)))],
		["a move", func() -> void: _world.move_brick(put, Transform3D(Basis.IDENTITY, Vector3(0, 24, 0)))],
		["a paint", func() -> void: _world.recolor_brick(put, 1)],
		["a turn of the model", func() -> void: _world.rotate_model(1, _store.scenery)],
		["a removal", func() -> void: _world.remove_brick(put)],
		["a clear", func() -> void: _world.clear(true)],
	]
	for plant: Array in plants:
		var before: int = ModelDocument.tripped_outside
		(plant[1] as Callable).call()
		var said: String = ModelDocument.last_trip
		_check("%s with no edit open trips the wire once: %s" % [plant[0], _quoted(said).left(150)],
			ModelDocument.tripped_outside == before + 1 and said.begins_with("EDIT TRIPWIRE: " + str(plant[0]))
			and said.contains("res://src/dev/docedit_probe.gd:"))
	ModelDocument.excuse_probes = true
	ModelDocument.say_trips = true
	_check("6 planted, 6 counted (%d)" % (ModelDocument.tripped_outside - tripped),
		ModelDocument.tripped_outside == tripped + 6)
	_builder.forget_history()


func _stale() -> void:
	await _fresh()
	_store.title = "Castle"
	var planned: ModelDocument.Ticket = _doc.ticket()
	_check("a ticket names the model now: its id, generation and name",
		planned.id == _doc.id and planned.generation == _world.generation() and planned.holds(_doc)
		and planned.title == "Castle")
	_main.call("clear_model")
	await _frames(3)
	_check("cleared for a new model, it no longer holds (%s -> %s)" % [planned.id.left(8), _doc.id.left(8)],
		not planned.holds(_doc))
	var tripped: int = ModelDocument.tripped
	var refused: int = ModelDocument.refused_stale
	var parts: int = _world.brick_count()
	var revision: int = _doc.revision
	var bar: ModelBar = _main.get("_bar")
	var ran: Array = [false]
	var landed: Variant = _doc.edit("", "design", func() -> int:
		ran[0] = true
		return _world.add_brick("3001", 4, Transform3D.IDENTITY), planned)
	_check("an edit planned in the model before is refused: its work never runs (%s), nothing lands (%d -> %d)"
		% [ran[0], parts, _world.brick_count()], not ran[0] and landed == null and _world.brick_count() == parts)
	_check("and moves no revision (%d -> %d)" % [revision, _doc.revision], _doc.revision == revision)
	_check("counted as refused (%d), never a trip (%d)" % [ModelDocument.refused_stale - refused,
		ModelDocument.tripped - tripped], ModelDocument.refused_stale == refused + 1 and ModelDocument.tripped == tripped)
	var told: String = bar.status_text()
	_check("the person is told, in plain words naming the model: \"%s\"" % told,
		told == "The design was for “Castle”, which is no longer open; nothing was changed.")
	# In a window, with --pictures=DIR: the note over the model, as it is seen.
	if not _pictures.is_empty() and DisplayServer.get_name() != "headless":
		await _frames(20)
		var size: Vector2i = root.size
		var shot: String = _pictures.path_join("refused_%dx%d.png" % [size.x, size.y])
		DirAccess.make_dir_recursive_absolute(_pictures)
		root.get_texture().get_image().save_png(shot)
		print("  picture: %s" % shot)
	_doc.edit("", "design", func() -> int: return _world.add_brick("3001", 4, Transform3D.IDENTITY), planned)
	bar.say("something else")
	_check("told once a plan, however many of its pieces are refused (%d refusals)"
		% (ModelDocument.refused_stale - refused), planned.told and ModelDocument.refused_stale == refused + 2)
	_check("lands() says no for it, yes for none",
		not ModelDocument.lands(planned, "design") and ModelDocument.lands(null, "design"))
	var fresh: ModelDocument.Ticket = _doc.ticket()
	var made: Variant = _doc.edit("", "fresh", func() -> int:
		return _world.add_brick("3003", 1, Transform3D(Basis.IDENTITY, Vector3(80, 0, 0))), fresh)
	_check("an edit with a ticket of the model open lands (%s)" % str(made), made is int and int(made) != 0)
	_check("the counts are said for the counts line: \"%s\"" % ModelDocument.counts_said(),
		ModelDocument.counts_said().contains("refused"))
	var before: Array = [ModelDocument.tripped, ModelDocument.refused_stale - 1]
	_check("and for a session over MCP: \"%s\"" % ModelDocument.said_since(before).left(120),
		ModelDocument.said_since(before).begins_with("Refused: The design was for “Castle”"))
	_builder.forget_history()


func _await() -> void:
	await _fresh()
	var put: int = _builder.put_part("3001", 4, _on_floor(0, 0))
	var planned: ModelDocument.Ticket = _builder.ticket()
	await _frames(5)
	var refused: int = ModelDocument.refused_stale
	var moved: int = _builder.edit("move", _builder.move_bricks.bind({put: _on_floor(0, 80)}), planned)
	_check("planned before a wait in the model still open: lands, refuses nothing (%d)" % moved,
		moved == 1 and ModelDocument.refused_stale == refused)
	planned = _builder.ticket()
	_main.call("_open", CAR)
	for _n: int in 600:
		await process_frame
		if _world.brick_count() > 20 and not _world.is_being_laid():
			break
	await _frames(10)
	_check("another model opened between (%d parts)" % _world.brick_count(), not planned.holds(_doc))
	var one: int = _world.bricks()[0].id if _world.brick_count() > 0 else 0
	var colour: int = _world.get_brick(one).color_code
	var painted: Variant = _builder.edit("paint", _builder.paint_brick.bind(one, 4 if colour != 4 else 1),
		planned)
	_check("a paint planned in the model before the wait is refused (%s): the part keeps its colour (%d)"
		% [str(painted), _world.get_brick(one).color_code],
		painted == null and _world.get_brick(one).color_code == colour
		and ModelDocument.refused_stale == refused + 1)
	_builder.forget_history()


## The builder's frames that only pass a change on (Builder.by, by_wait):
## a probe's add handed through them is the probe's, excused, never a trip
## named on Builder.by (editrev F3: designfric2, savereview6_attack).
func _passing() -> void:
	await _fresh()
	var tripped: int = ModelDocument.tripped
	var excused: int = ModelDocument.probe_writes
	var by: int = int(Builder.by("docedit-chat", _world.add_brick.bind("3001", 2,
		Transform3D(Basis.IDENTITY, Vector3(400, 0, 0)))))
	var waited: Variant = await Builder.by_wait("docedit-chat", _world.add_brick.bind("3001", 3,
		Transform3D(Basis.IDENTITY, Vector3(480, 0, 0))))
	var laid: Variant = Builder.laid_as("assistant", _world.add_brick.bind("3001", 5,
		Transform3D(Basis.IDENTITY, Vector3(560, 0, 0))))
	_check("adds through Builder.by, by_wait and laid_as land (%d, %s, %s)" % [by, str(waited), str(laid)],
		by != 0 and int(waited) != 0 and int(laid) != 0)
	_check("each named on the probe and excused (%d), none a trip (%d)" % [ModelDocument.probe_writes - excused,
		ModelDocument.tripped - tripped], ModelDocument.probe_writes == excused + 3
		and ModelDocument.tripped == tripped)
	ModelDocument.say_trips = false
	ModelDocument.excuse_probes = false
	Builder.by("docedit-chat", _world.add_brick.bind("3001", 2, Transform3D(Basis.IDENTITY, Vector3(640, 0, 0))))
	ModelDocument.excuse_probes = true
	ModelDocument.say_trips = true
	_check("with the excuse off, the trip names this file, not builder.gd: %s" % _quoted(ModelDocument.last_trip).left(160),
		ModelDocument.last_trip.contains("res://src/dev/docedit_probe.gd:")
		and not ModelDocument.last_trip.contains("builder.gd"))
	_builder.forget_history()


## A step edit is an edit of the model: through the steps' door
## (Shell.change_steps) it moves the revision and trips nothing; a step
## changed outside any edit trips the wire (AuthorSteps' _put).
func _steps() -> void:
	await _fresh()
	var ids: Array = []
	for n: int in 3:
		ids.append(_builder.put_part("3001", 4, _on_floor(n * 120.0, 400)))
	var shell: Shell = _main.get("_shell")
	var tripped: int = ModelDocument.tripped
	var revision: int = _doc.revision
	var said: String = shell.change_steps("new", [ids[2]], null)
	_check("a new step from a part through the steps' door: %s" % said.left(80), not said.is_empty())
	_check("moves the document's revision (%d -> %d)" % [revision, _doc.revision], _doc.revision > revision)
	_check("and trips nothing (%d)" % (ModelDocument.tripped - tripped), ModelDocument.tripped == tripped)
	ModelDocument.say_trips = false
	ModelDocument.excuse_probes = false
	var before: int = ModelDocument.tripped_outside
	AuthorSteps.move(_world, [ids[0]], 1, "", _store.scenery)
	ModelDocument.excuse_probes = true
	ModelDocument.say_trips = true
	_check("a step moved outside any edit trips the wire once: %s" % _quoted(ModelDocument.last_trip).left(160),
		ModelDocument.tripped_outside >= before + 1 and ModelDocument.last_trip.contains("a step change")
		and ModelDocument.last_trip.contains("res://src/dev/docedit_probe.gd:"))
	_builder.forget_history()
