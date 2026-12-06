## The app finishes a design's plain faces itself at its last save
## (FacesFinish), as one step, its shape and joints kept.
##
##   godot --headless --path . --script src/dev/faces_finish_probe.gd
##
## Rounds 52 and 53 told the designer at the save what showed plain, in words,
## and the outside got plainer; the showcase gate placed every design last of
## six, "boxy". So the app lays the surface pass's finish itself. Here, over
## the connector's own path (CommandSocket.answer_rpc): a plain stepped box
## designed from outside, saved before its chain is done, is not finished;
## saved as the bench's end save does ("finish"), it is: tiles and slopes
## laid, what shows plain down, the outline within a plate but where a slope
## fills a step, no joint over its load and nothing loose, the file written
## again with them, the save saying so in one line; and one Undo puts back
## every part as it was. A model the person made is never touched, nor the
## person's parts beside a design. The outline's rule itself, on a tile and
## a brick laid on a top.
extends SceneTree

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _assistant: Assistant
var _socket: CommandSocket
var _sent: int = 0
## The plain crate's file, saved before its chain was done.
var _early: String = ""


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
	_assistant = _main.get("_assistant")
	_store = _main.get("_store")
	_store.keeps = false
	_socket = (_main.get("_connector") as ClaudeConnector).rpc

	await _outline_rule()
	await _not_mid_chain()
	await _finished_at_the_end()
	await _never_the_persons()
	await _beside_the_persons()
	await _own_texture()

	print("\n%s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	await _quit(1 if _failures > 0 else 0)


## The one way out: no job of a call still going, then the app freed. A save
## that became a job (ToolJobs.after_s: 20 s, passed on a loaded box) went on
## laying while the probe freed the app and quit, and the engine's exit read
## what the job's coroutine still held: "corrupted size vs. prev_size in
## fastbins", signal 6 (design55's run; --jobs-after=1 gives it every time).
func _quit(code: int) -> void:
	while _socket != null and _socket.jobs.running() != null:
		await process_frame
	_main.queue_free()
	await process_frame
	quit(code)


## The outline's rule, on a box: a tile on its top moves it a plate, a brick
## three; a slope in a step's corner fills the step only.
func _outline_rule() -> void:
	print("\nthe outline: a plate, but where a slope fills a step")
	await _design("Grey crate", _stepped(), "a plain stepped crate")
	var model: Assistant.Model = _assistant._model_from_world()
	var outline := FacesFinish.Outline.new(_assistant, model)
	var tile := SurfacePass.Finding.new()
	tile.add = [_at("3068b", 0, 4, UPPER)]
	_check(outline.moved(tile, model).is_empty(),
		"a tile on the top moves it a plate: kept (%s)" % outline.moved(tile, model))
	var brick := SurfacePass.Finding.new()
	brick.add = [_at("3003", 0, 4, UPPER)]
	_check(outline.moved(brick, model).begins_with("it moves the outline out"),
		"a brick on the top moves it three: %s" % outline.moved(brick, model))
	# The step: the lower block's top at the front, the upper block's face
	# rising behind it at z TREAD.
	var slope := SurfacePass.Finding.new()
	slope.add = [_at("3039", 2, TREAD - 2, LOWER)]
	_check(outline.moved(slope, model).is_empty(),
		"a slope in the step's corner fills the step: kept (%s)" % outline.moved(slope, model))
	var out_front := SurfacePass.Finding.new()
	out_front.add = [_at("3003", 2, -4, LOWER)]
	_check(not outline.moved(out_front, model).is_empty(),
		"a brick out in front of the step, on nothing: not kept (%s)" % outline.moved(out_front, model))


## Saved as a session saves before its chain is done: not finished.
func _not_mid_chain() -> void:
	print("\nsaved before the design chain is done: not finished")
	await _design("Grey crate", _stepped(), "a plain stepped crate")
	var was: Dictionary = _standing()
	_check(not _assistant.design_done(), "the chain is not done after the build")
	var said: String = await _call("save_model", {"name": "faces-finish-probe-early"})
	_check(not said.contains("finished its faces") and _standing() == was,
		"its first save lays nothing: %s" % said.left(80).replace("\n", " "))
	_early = _written_to(said)


## Saved as the bench's own end save does, the design standing: finished, one
## step, every part joined.
func _finished_at_the_end() -> void:
	print("\nsaved at the end: finished, one step, shape and joints kept")
	await _design("Grey crate", _stepped(), "a plain stepped crate")
	var was: Dictionary = _standing()
	var model: Assistant.Model = _assistant._model_from_world()
	var plain_was: float = float(Style.faces(_assistant._faces_parts(model)).get("all", -1.0))
	var outline_was := FacesFinish.Outline.new(_assistant, model)
	var first: Dictionary = await _assistant._checked(model, true, true)
	_check(int(first.get("pieces", 0)) == 1, "the crate stands as one piece before it is finished (%d)"
		% int(first.get("pieces", 0)))
	var depth: int = _builder.history_depth()
	var said: String = await _call("save_model", {"name": "faces-finish-probe", "finish": true})
	var line: String = _line_with(said, "finished its faces")
	print("    " + line)
	_check(not line.is_empty(), "the save says it finished the faces, in one line")
	var last: Dictionary = _assistant.faces_finish().last
	var left: PackedStringArray = last.get("left", PackedStringArray())
	print("    %d found and left, e.g. %s" % [left.size(), "; ".join(left.slice(0, 4))])
	var skins: int = 0
	for why: String in left:
		if why.ends_with(FacesFinish.SKIN_WHY):
			skins += 1
	_check(not (last.get("kinds", {}) as Dictionary).has("flank"),
		"no skin is laid, a slab on a flush face (%d found and left)" % skins)
	_check(int(last.get("laid", 0)) > 0 and _standing().size() > was.size(),
		"it laid %d findings, %d parts: %s" % [int(last.get("laid", 0)), int(last.get("parts", 0)),
			str(last.get("kinds", {}))])
	var after: Assistant.Model = _assistant._model_from_world()
	var plain_now: float = float(Style.faces(_assistant._faces_parts(after)).get("all", -1.0))
	_check(plain_was >= 0.0 and plain_now < plain_was,
		"what shows plain is down: %.3f to %.3f" % [plain_was, plain_now])
	var report: Dictionary = await _assistant._checked(after, true, true)
	var over: int = 0
	var balance: Variant = report.get("balance")
	if balance is Balance.Report:
		for one: Balance.JointLoad in (balance as Balance.Report).joints:
			if one.ratio > 1.0 or one.holds_nothing():
				over += 1
	_check(over == 0 and (report.get("unheld", []) as Array).is_empty()
		and (report.get("colliding", []) as Array).is_empty() and int(report.get("pieces", 0)) == 1,
		"no joint over its load, nothing loose or colliding, one piece (%d over, %d pieces)"
			% [over, int(report.get("pieces", 0))])
	var moved: String = _moved_past(outline_was, FacesFinish.Outline.new(_assistant, after))
	_check(moved.is_empty(), "the outline moved no more than a plate but in the step: %s" % moved)
	var path: String = _written_to(said)
	var in_file: int = _lines(FileAccess.get_file_as_string(path))
	var standing: int = _lines(_store.saved_text())
	_check(in_file > 0 and in_file == standing,
		"the file holds the finished model: %d parts written, %d standing (%s)"
			% [in_file, standing, path.get_file()])
	_check(_builder.history_depth() == depth + 1, "it is one step: %d to %d"
		% [depth, _builder.history_depth()])
	_builder.undo()
	_check(_standing() == was, "one Undo puts back every part as it was")
	_builder.redo()
	var again: String = await _call("save_model", {"name": "faces-finish-probe", "finish": true})
	_check(not again.contains("finished its faces"),
		"saved again, there is nothing more to finish: %s" % again.left(80).replace("\n", " "))


## The same plain crate opened from its file is the person's model: saved
## with "finish" (the last design's flags still standing), nothing is laid.
func _never_the_persons() -> void:
	print("\nthe person's own model is never finished")
	_fresh()
	var opened: int = int(_main.call("_open", _early)) if not _early.is_empty() else 0
	# As the model bar's open does (Main: _bar.opened).
	_assistant.forget_built()
	await process_frame
	var was: Dictionary = _standing()
	var said: String = await _call("save_model", {"name": "faces-finish-probe-theirs", "finish": true})
	_check(opened > 0 and was.size() >= 100 and not said.contains("finished its faces")
		and _standing() == was, "opened (%d parts) and saved with \"finish\", nothing is laid: %s"
			% [was.size(), said.left(80).replace("\n", " ")])


## A design with the person's own brick set on its front top: the brick
## stays as it was, and nothing is laid on it.
func _beside_the_persons() -> void:
	print("\nthe person's brick on a design stays as it was")
	await _design("Grey crate", _stepped(), "a plain stepped crate")
	_builder.held_part = "3001"
	_builder.held_color = 14
	_builder.update_preview(Vector3(70.0, 400.0, 30.0), Vector3.DOWN)
	var theirs: int = _builder.place()
	var at: Transform3D = _world.get_brick(theirs).transform if theirs != 0 else Transform3D()
	# The world's y grows up: its foot on the lower block's top.
	_check(theirs != 0 and absf(_box(theirs).position.y - float(LOWER) * 8.0) <= 1.0,
		"the person's brick stands on the front top (%d, foot at %.0f)" % [theirs,
			_box(theirs).position.y if theirs != 0 else 0.0])
	var said: String = await _call("save_model", {"name": "faces-finish-probe-beside", "finish": true})
	print("    " + _line_with(said, "finished its faces"))
	var still: BrickWorld.Brick = _world.get_brick(theirs)
	_check(still != null and still.transform.is_equal_approx(at), "the person's brick stands as it was")
	# Its top and a plate over it (y grows up), inside its footprint.
	var box: AABB = _box(theirs).grow(-1.0)
	box.position.y = box.end.y
	box.size.y = 9.0
	var on: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.id != theirs and _box(brick.id).intersects(box):
			on += 1
	_check(on == 0, "nothing is laid on it (%d parts on its top)" % on)
	_check(int(_assistant.faces_finish().last.get("laid", 0)) > 0,
		"...while the design round it is finished")


## A design that already speaks masonry (two embossed bricks on its top) has
## its plain faces laid again in it where they stand: each plain two-wide
## brick on show as an embossed brick of its length, the face out, and a
## plain row behind; the box the brick's, so the outline does not move; no
## joint over its load, one piece, one step. The crate without them is a
## body with no texture of its own: its faces are left plain.
func _own_texture() -> void:
	print("\nits own texture on its plain faces")
	var plain_faces: Dictionary = _assistant.faces_finish().last.get("kinds", {})
	_check(not plain_faces.has("texture"),
		"the plain crate, which has no texture of its own, keeps its faces: %s" % str(plain_faces))
	var bricks: Array = _stepped()
	for x: int in [0, 2]:
		bricks.append({"part": "98283", "color": 71, "x": x, "y": UPPER, "z": 7, "rot": 0})
	await _design("Grey crate", bricks, "a plain stepped crate")
	var was: Dictionary = _standing()
	var model: Assistant.Model = _assistant._model_from_world()
	var plain_was: float = float(Style.faces(_assistant._faces_parts(model)).get("all", -1.0))
	var outline_was := FacesFinish.Outline.new(_assistant, model)
	var depth: int = _builder.history_depth()
	var said: String = await _call("save_model", {"name": "faces-finish-probe-masonry",
		"finish": true})
	var line: String = _line_with(said, "finished its faces")
	print("    " + line)
	var last: Dictionary = _assistant.faces_finish().last
	var kinds: Dictionary = last.get("kinds", {})
	_check(str(last.get("family", "")) == "masonry" and int(kinds.get("texture", 0)) >= 8
		and line.contains("laid again as masonry"),
		"its plain bricks on show laid again as masonry: %s" % str(kinds))
	var after: Assistant.Model = _assistant._model_from_world()
	var embossed: int = 0
	var facing_in: int = 0
	for placement: Assistant.Placement in after.placements:
		if not placement.part in ["98283", "15533"] or was.has(placement.id):
			continue
		embossed += 1
		# Its embossed face looks +z at rot 0 (Assistant.TEXTURE_FACES): just
		# out from that face is open air.
		var out: Vector3 = Assistant.FACES[["+z", "+x", "-z", "-x"][placement.rot % 4]]
		var long: float = 4.0 if placement.part == "15533" else 2.0
		var along_x: bool = placement.rot % 2 == 0
		var middle := Vector3((placement.x + (long / 2.0 if along_x else 0.5)) * 20.0,
			(placement.y + 1.5) * 8.0, (placement.z + (0.5 if along_x else long / 2.0)) * 20.0)
		if _builder.lattice.brick_at(BrickLattice.to_cell(middle + out * 14.0)) != 0:
			facing_in += 1
		if placement.color != 71:
			facing_in += 1
	_check(embossed >= 8 and facing_in == 0,
		"%d embossed bricks laid, in the brick's colour, every one's face out (%d not)"
			% [embossed, facing_in])
	var plain_now: float = float(Style.faces(_assistant._faces_parts(after)).get("all", -1.0))
	_check(plain_now < plain_was - 0.05, "what shows plain is down: %.3f to %.3f"
		% [plain_was, plain_now])
	var moved: String = _moved_past(outline_was, FacesFinish.Outline.new(_assistant, after))
	_check(moved.is_empty(), "the outline did not move past a plate: %s" % moved)
	var report: Dictionary = await _assistant._checked(after, true, true)
	var over: int = 0
	var balance: Variant = report.get("balance")
	if balance is Balance.Report:
		for one: Balance.JointLoad in (balance as Balance.Report).joints:
			if one.ratio > 1.0 or one.holds_nothing():
				over += 1
	_check(over == 0 and (report.get("unheld", []) as Array).is_empty()
		and (report.get("colliding", []) as Array).is_empty() and int(report.get("pieces", 0)) == 1,
		"no joint over its load, nothing loose or colliding, one piece (%d over, %d pieces)"
			% [over, int(report.get("pieces", 0))])
	_check(_builder.history_depth() == depth + 1, "one step: %d to %d"
		% [depth, _builder.history_depth()])
	_builder.undo()
	_check(_standing() == was, "one Undo puts back every plain brick as it was")


# -- fixtures ----------------------------------------------------------------


## The crate's two tops, in plates up: the lower block's (its front tread)
## and the upper block's (behind it).
const LOWER := 21
const UPPER := 33
## How deep the lower block's tread is, in studs, before the upper block's
## face rises: within a step's corner (FacesFinish.STEP_ACROSS, three studs),
## so its hard front edge may be rounded and the tread raised flush in the
## step. Four deep, the front stud of that edge stood two plates over an
## outline with nothing beside it, and the finish rightly left the edge ("it
## moves the outline out by more than a plate"): with every skin left too
## (FacesFinish.SKIN_WHY), the crate had nothing the finish may lay, and the
## save's one line, its step and its Undo were never seen (design55: 8 found
## and left, "it laid 0 findings, 0 parts").
const TREAD := 3


## A plain grey crate of 150 bricks in running bond, one piece: 12 x 8 studs
## and seven bricks high, with a block 12 x 5 four bricks higher behind a
## tread TREAD studs deep. A step, open studs on both tops and plain sides:
## what Style.faces measures (100 parts or more) and the surface pass finds.
## Every other course is set a stud along and a stud in, so no seam runs
## through two courses: laid all on one grid (2 x 4s every course, turned or
## not, their seams on x 4 and 8 and z 4 each time) it stood as six stacks,
## and "one piece" failed before anything was laid.
func _stepped() -> Array:
	var bricks: Array = []
	for y: int in 11:
		var front: int = TREAD if y >= LOWER / 3 else 0
		# Rows across its depth: two studs deep, one where a row is left over;
		# every other course starts a stud in, and is a stud along.
		var rows: Array = []
		var z: int = front
		if y % 2 == 1:
			rows.append([z, 1])
			z += 1
		while z + 2 <= 8:
			rows.append([z, 2])
			z += 2
		if z < 8:
			rows.append([z, 1])
		var runs: Array = [[0, 4], [4, 4], [8, 4]] if y % 2 == 0 \
			else [[0, 2], [2, 4], [6, 4], [10, 2]]
		for row: Array in rows:
			for run: Array in runs:
				var part: String = {"1|2": "3004", "1|4": "3010", "2|2": "3003",
					"2|4": "3001"}["%d|%d" % [int(row[1]), int(run[1])]]
				bricks.append({"part": part, "color": 71, "x": run[0], "y": y * 3, "z": row[0],
					"rot": 0})
	return bricks


func _design(name: String, bricks: Array, description: String) -> void:
	_fresh()
	var said: String = await _call("submit_design", {"name": name, "description": description,
		"bricks": bricks})
	if not said.begins_with("Built"):
		print("    could not build the %s: %s" % [name, said.left(300)])


func _fresh() -> void:
	_world.clear()
	_builder.lattice.clear()
	_builder.forget_history()
	_store.scenery.clear()
	_assistant.forget_built()


## [param tool]'s answer, followed to its end where the call became a job: a
## save whose finish lays a whole design's faces took past ToolJobs.after_s on
## a loaded box, and read as the answer, "Started job 1 …" said nothing of the
## finish while it was still laying (design55: "its plain bricks on show laid
## again as masonry: {}", "one step: 1 to 1", 69 embossed bricks counted part
## way through).
func _call(tool: String, input: Dictionary) -> String:
	var said: String = await _rpc(tool, input)
	var job: RegExMatch = RegEx.create_from_string("^(Tab [^.]*\\. )?Started job (\\d+)").search(said)
	while job != null:
		said = await _rpc("job", {"id": int(job.get_string(2))})
		if not said.contains("is still going"):
			break
	return said


func _rpc(tool: String, input: Dictionary) -> String:
	_sent += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _sent,
		"method": "tools/call", "params": {"name": tool, "arguments": input}})
	var out := PackedStringArray()
	for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		out.append(str((block as Dictionary).get("text", "")))
	return " ".join(out)


## A placement as edit_model takes one: its corner at stud [param x] and
## [param z], its foot [param y] plates up.
func _at(part: String, x: int, z: int, y: int) -> Dictionary:
	return {"part": part, "color": 71, "x": x, "y": y, "z": z, "rot": 0}


## The file a save says it wrote, "" when it says none.
func _written_to(said: String) -> String:
	var found: RegExMatch = RegEx.create_from_string("with the app's models \\((.+?)\\)\\.").search(said)
	return found.get_string(1) if found != null else ""


## The parts lines of a model file's text.
func _lines(text: String) -> int:
	var count: int = 0
	for line: String in text.split("\n"):
		if line.strip_edges().begins_with("1 "):
			count += 1
	return count


func _box(id: int) -> AABB:
	var brick: BrickWorld.Brick = _world.get_brick(id)
	var mesh: Lbm.PartMesh = _assistant.library.mesh_for(brick.part_id)
	return (brick.transform * mesh.bounds).abs() if mesh != null else AABB()


## Every part standing but the floor: id -> [part, colour, where].
func _standing() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if not _assistant.scenery.has(brick.id):
			out[brick.id] = [brick.part_id, brick.color_code, brick.transform]
	return out


func _floor() -> int:
	var count: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if _assistant.scenery.has(brick.id):
			count += 1
	return count


## Where the outline moved past a plate, in words, but in a step's corner (a
## cell with the outline under it and beside it, as FacesFinish allows); ""
## where it did not.
func _moved_past(was: FacesFinish.Outline, now: FacesFinish.Outline) -> String:
	var said := PackedStringArray()
	for v: int in FacesFinish.VIEWS.size():
		var side: bool = bool((FacesFinish.VIEWS[v] as Array)[2])
		for pair: Array in [[now.views[v], was.views[v]], [was.views[v], now.views[v]]]:
			var these: Dictionary = pair[0]
			var other: Dictionary = pair[1]
			for raw: Variant in these:
				var cell: Vector2i = raw
				if other.has(cell) or _near(cell, other, side):
					continue
				said.append("view %d cell %s" % [v, cell])
	return ", ".join(said.slice(0, 6))


func _near(cell: Vector2i, cells: Dictionary, side: bool) -> bool:
	var up: int = FacesFinish.NEAR_UP if side else FacesFinish.NEAR_ACROSS
	for du: int in range(-FacesFinish.NEAR_ACROSS, FacesFinish.NEAR_ACROSS + 1):
		for dw: int in range(-up, up + 1):
			if cells.has(cell + Vector2i(du, dw)):
				return true
	if not side:
		return false
	# Under is down: the world's y grows up.
	var under: bool = false
	for dw: int in range(1, FacesFinish.STEP_DOWN + 1):
		if cells.has(cell - Vector2i(0, dw)):
			under = true
	if not under:
		return false
	for du: int in range(1, FacesFinish.STEP_ACROSS + 1):
		if cells.has(cell + Vector2i(du, 0)) or cells.has(cell - Vector2i(du, 0)):
			return true
	return false


func _line_with(text: String, words: String) -> String:
	for line: String in text.split("\n"):
		if line.contains(words):
			return line.strip_edges()
	return ""


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok    %s" % what)
	else:
		_failures += 1
		print("  FAIL  %s" % what)
