## docedit bytes: documents step 3 (docmodel.md, section 4) changes who opens
## the door to the model, never what goes through it. The same edits, made the
## ways a person, a session and a design make them, saved after each family,
## give the same bytes on this tree as on the tree before it: each save's
## SHA-256 is printed ("SHA <family> <hex>"), and the two runs' lines are
## compared (bench/results/docedit-2026-12-06/). It uses nothing step 3 added,
## so it runs on the tree before it as it is.
##
##   godot --headless --path . --script src/dev/docedit_bytes_probe.gd
##
##   place    30 parts put down, one at a time, in rows and colours
##   move     typed moves: a selection moved by cells and by LDU, one turned
##   paint    the selection painted, one part painted alone
##   delete   one part taken off, then a selection
##   undo     two undos and a redo
##   paste    Edit › Duplicate of a selection, put down beside it
##   mcp      a session's edit_model: a recolour and a removal
##   design   a design's edit (Assistant._edit, _check, _apply_edit): a
##            recolour and an addition
## Every family also checks the model holds what it should (a count), so two
## trees agreeing on a save that did nothing cannot pass.
extends SceneTree

const NAME := "Docedit bytes"

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _verbs: EditVerbs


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
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_verbs = _main.get("_verbs")
	Engine.max_fps = 60
	_main.call("clear_model")
	await _frames(10)
	var parts: int = _model_parts()
	_check("a fresh model holds no parts but its floor (%d)" % parts, parts == 0)

	# place
	var colours: Array[int] = [4, 1, 14, 2, 15, 0]
	var laid: Array[int] = []
	# Standing on the floor's plate (a brick's origin is its top), and two
	# studs clear of each other every way: room for a move, a turn and a
	# copy beside.
	var top: float = _top_of_floor() + 24.0
	for n: int in 30:
		var at := Transform3D(Basis.IDENTITY, Vector3((n % 6) * 160.0, top, (n / 6) * 120.0))
		var brick_id: int = _builder.put_part("3001", colours[n % colours.size()], at)
		if brick_id != 0:
			laid.append(brick_id)
	_check("30 parts put down (%d)" % laid.size(), laid.size() == 30)
	await _save("place")

	# move
	_builder.select_bricks([laid[0], laid[1], laid[2]])
	var moved: int = _builder.move_selection(Vector3i(10, 0, 0))
	_check("a selection of 3 moved a stud (10 cells) along x (%d)" % moved, moved == 3)
	_builder.select_bricks([laid[6]])
	moved = _builder.move_selection_by(Vector3(0.0, 0.0, -20.0))
	_check("one part moved 20 LDU (%d)" % moved, moved == 1)
	_builder.select_bricks([laid[12]])
	var turned: int = _builder.turn_selection(1)
	_check("one part turned a quarter (%d)" % turned, turned == 1)
	await _save("move")

	# paint
	_builder.select_bricks([laid[3], laid[4], laid[5]])
	var painted: int = _builder.paint_selection(25)
	_check("a selection of 3 painted orange (%d)" % painted, painted == 3)
	_check("one part painted green alone", _builder.paint_brick(laid[7], 2))
	await _save("paint")

	# delete
	_check("one part taken off", _builder.remove_brick_id(laid[29]))
	_builder.select_bricks([laid[27], laid[28]])
	var removed: int = _builder.remove_selection()
	_check("a selection of 2 taken off (%d)" % removed, removed == 2)
	_check("27 parts stand (%d)" % _model_parts(), _model_parts() == 27)
	await _save("delete")

	# undo
	_check("undo takes the selection's removal back", _builder.undo())
	_check("undo takes the one removal back", _builder.undo())
	_check("redo takes the one off again", _builder.redo())
	_check("29 parts stand (%d)" % _model_parts(), _model_parts() == 29)
	await _save("undo")

	# paste
	_builder.select_bricks([laid[18], laid[19]])
	var put: int = _verbs.duplicate_beside()
	_check("Duplicate put 2 parts down beside them (%d)" % put, put == 2)
	_builder.clear_selection()
	_check("31 parts stand (%d)" % _model_parts(), _model_parts() == 31)
	await _save("paste")

	# mcp: edit_model is no AppTools tool; the connector hands it to the
	# window's assistant (CommandSocket: assistant.use_tool), as a session's.
	var assistant: Assistant = _main.get("_assistant")
	var said: String = str(await Builder.by_wait(Builder.begin("docedit-chat"), func() -> Variant:
		return await assistant.use_tool("edit_model", {"recolor": [{"bricks": [laid[8], laid[9]],
			"color": 1}], "remove": [laid[10]]})))
	print("  edit_model said: %s" % said.get_slice("\n", 0).left(160))
	var eight: BrickWorld.Brick = _world.get_brick(laid[8])
	_check("edit_model painted part 8 blue and took part 10 off",
		eight != null and eight.color_code == 1 and _world.get_brick(laid[10]) == null)
	await _save("mcp")

	# design: a design's edit of the model, as a run lands it.
	var edited: Assistant.Model = assistant._edit({"recolor": [{"bricks": [laid[11]], "color": 14}],
		"remove": [laid[13]]})
	var verdict: Dictionary = assistant._check(edited, true) if edited != null else {"ok": false}
	print("  design edit: %s" % str(verdict.get("summary", "no edit")).left(160))
	if bool(verdict["ok"]):
		assistant._apply_edit(edited)
	var eleven: BrickWorld.Brick = _world.get_brick(laid[11])
	_check("the design's edit painted part 11 yellow and took part 13 off (%d stand)" % _model_parts(),
		bool(verdict["ok"]) and eleven != null and eleven.color_code == 14 and _world.get_brick(laid[13]) == null)
	await _save("design")

	print("")
	print("docedit_bytes: %d of the checks failed" % _failures if _failures > 0
		else "docedit_bytes: all checks pass")
	quit(1 if _failures > 0 else 0)


## The top of the floor's plate, its studs left out (simulate_probe's).
func _top_of_floor() -> float:
	var library: PartLibrary = _main.get("_library")
	var top: float = -INF
	for id: Variant in _store.scenery:
		var brick: BrickWorld.Brick = _world.get_brick(int(id))
		if brick == null:
			continue
		var box: AABB = (brick.transform * library.mesh_for(brick.part_id).bounds).abs()
		var studs: float = 4.0 if library.parts[brick.part_id].stud_count > 0 else 0.0
		top = maxf(top, box.end.y - studs)
	return top if top > -INF else 0.0


## The model's own parts: none of the floor's.
func _model_parts() -> int:
	var count: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			count += 1
	return count


## Saved under [constant NAME], and its bytes' SHA-256 said.
func _save(family: String) -> void:
	await _frames(3)
	var ok: bool = _store.save_as(NAME, true)
	var path: String = _store.saved_path(NAME)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	_check("%s: saved (%d bytes)" % [family, bytes.size()], ok and not bytes.is_empty())
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	print("SHA %s %s" % [family, hashing.finish().hex_encode()])
