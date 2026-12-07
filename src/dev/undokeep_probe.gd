## undokeep: one Undo after Brickify gives back the model as it was, byte for
## byte, and a person's verb after a chat's replace acts on their own
## selection. Run the same on pre261 to compare.
##
##   godot --headless --path . --script src/dev/undokeep_probe.gd -- --uk=bytes,select,made
##
##   bytes   Brickify then Undo, Save's bytes as before, on three models: the
##           person's Brickify of the bunny on the car, a chat's of the fox on
##           the castle (the chat's undo), the person's of the Smithsonian's
##           Rutherford B. Hayes on a bare baseplate (named for it, the name
##           goes back too); Redo gives the build back byte for byte
##   select  a chat's replace_parts while the person has 5 selected (5 it
##           swaps, then 5 it leaves): the selection is still their 5, each
##           followed to the part now in its place, and their C paints exactly
##           those; Builder.replace_bricks by the person still selects what it
##           changed; a chat's brickify leaves the person's selection theirs
##   made    who laid it goes back with the step that took it: a chat's
##           edit_model add, a chat's design laid whole, a panel request's step
##           (undokeep3: each part says who laid it, BrickWorld.Brick.maker)
##
## Every act of the person's is a real key through Input, heard by the app's
## own handlers; the chat's calls go through the app's own CommandSocket.
extends SceneTree

const CHAT := "probe-undokeep-chat"
const SPACE := 40.0
const SMITHSONIAN := "/mnt/Projects/brickworks/bench/data/brickify/models/smithsonian-1/rutherford-b-150k-4096.glb"

var _failures: int = 0
var _main: Node
var _socket: CommandSocket
var _next: int = 0
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveTo.native = false
	Account.where = "user://probe_undokeep_session.json"
	Account._clear()
	CollectionStore.where = "user://probe_undokeep_collection.json"
	DirAccess.remove_absolute(CollectionStore.where)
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
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	var account: Account = _main.get("_account")
	while account.state == Account.State.CHECKING:
		await account.changed
	await process_frame
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	Assistant.brickbench = false
	var parts: PackedStringArray = PackedStringArray(["bytes", "select", "made"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--uk="):
			parts = arg.trim_prefix("--uk=").split(",")
	if "bytes" in parts:
		await _bytes()
	if "select" in parts:
		await _selects()
	if "made" in parts:
		await _mades()
	_quit()


# ---- bytes: Brickify then Undo -------------------------------------------------------------


func _bytes() -> void:
	var bunny: String = ProjectSettings.globalize_path("res://tests/fixtures/brickify/bunny.obj")
	var fox: String = ProjectSettings.globalize_path("res://tests/fixtures/brickify/fox.obj")
	await _open(FileAccess.get_file_as_string("res://models/car.ldr"))
	await _brickify_undone("B1 the car, the person's Brickify of the bunny", bunny, 10, false)
	await _open(FileAccess.get_file_as_string("res://models/castle.ldr"))
	await _brickify_undone("B2 the castle, a chat's brickify of the fox", fox, 12, true)
	if not FileAccess.file_exists(SMITHSONIAN):
		_check("B3 the Smithsonian's mesh is at %s" % SMITHSONIAN, false)
		return
	_main.call("clear_model")
	await _frames(6)
	await _brickify_undone("B3 a bare baseplate, the person's Brickify of the Smithsonian's Hayes",
		SMITHSONIAN, 16, false)


## Brickify [param mesh] at [param studs] (a chat's, or the person's from the
## panel), then one Undo (the chat's, or the person's Ctrl+Z): Save's bytes,
## who made it and the floor as before; Redo the build's bytes again.
func _brickify_undone(what: String, mesh: String, studs: int, chat: bool) -> void:
	var tag: String = what.get_slice(" ", 0)
	print("\n" + what)
	_builder.clear_selection()
	var floor: FloorLayer = _main.get("_floor")
	var text: String = _store.saved_text()
	var made: String = _store.made_with
	var title: String = _store.title
	var ground: Array = floor.held()
	var depth: int = _builder.history_depth()
	var count: int = _world.brick_count()
	if chat:
		print("    SAID: " + (await _say("brickify", {"file": mesh, "studs": studs})).left(160)
			.replace("\n", " "))
	else:
		print("    " + await _person_brickify(mesh, studs))
	await _frames(8)
	var built: String = _store.saved_text()
	var laid: int = _world.brick_count() - count
	print("    laid %d parts; made %s -> %s; title \"%s\" -> \"%s\"" % [laid, made, _store.made_with,
		title, _store.title])
	_check("%s it laid parts, one step of the history (%d parts, %d -> %d steps)" % [tag, laid, depth,
		_builder.history_depth()], laid > 0 and _builder.history_depth() == depth + 1)
	await _undo(chat)
	var back: String = _store.saved_text()
	_check("%s one undo gives Save's bytes back as they were (%s)" % [tag, _diff(text, back)],
		back == text)
	_check("%s ...made with as it was (%s -> %s)" % [tag, made, _store.made_with],
		_store.made_with == made)
	_check("%s ...the floor laid as it was (%s)" % [tag, "the same" if floor.held() == ground
		else "%d plates, was %d" % [(floor.held()[1] as Array).size(), (ground[1] as Array).size()]],
		floor.held() == ground)
	_check("%s ...the model's name as it was (\"%s\")" % [tag, _store.title], _store.title == title)
	_check("%s ...and the history as deep as it was (%d)" % [tag, _builder.history_depth()],
		_builder.history_depth() == depth)
	await _redo(chat)
	var again: String = _store.saved_text()
	_check("%s redo gives the build back byte for byte (%s)" % [tag, _diff(built, again)],
		again == built)
	await _undo(chat)
	_check("%s and undone again, the bytes before (%s)" % [tag, _diff(text, _store.saved_text())],
		_store.saved_text() == text)


func _person_brickify(mesh: String, studs: int) -> String:
	var dialog: BrickifyDialog = _main.get("_brickify")
	var read: Dictionary = MeshFilePicker.read_path(mesh)
	var why: String = await dialog.take(read["bytes"], mesh.get_file(), read["extras"])
	if not why.is_empty():
		return "refused: " + why
	var refused: String = dialog.choose({"studs": studs})
	if not refused.is_empty():
		return "refused: " + refused
	await dialog.brickify()
	return "the person's Brickify: " + dialog.outcome().left(140).replace("\n", " ")


# ---- select: the person's selection after a chat's change -------------------------------------


func _selects() -> void:
	await _replace_keeps("S1 a chat's replace_parts swaps the person's 5", 13)
	await _replace_keeps("S2 a chat's replace_parts leaves the person's 5", 0)
	await _own_replace()
	await _brickify_keeps()


## The person selects 5 bricks of a 26 x 26 grid, in column [param column]; a
## chat swaps every 3005 for a 3004; the person presses C with red held.
func _replace_keeps(what: String, column: int) -> void:
	var tag: String = what.get_slice(" ", 0)
	print("\n" + what)
	await _grid(26)
	var ids: Array = []
	var places: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		var at: Vector3 = brick.transform.origin
		if not _store.scenery.has(brick.id) and is_equal_approx(at.x, column * SPACE) \
				and at.z >= 5 * SPACE - 1.0 and ids.size() < 5:
			ids.append(brick.id)
			places.append(at)
	_select_ids(ids)
	var was: PackedStringArray = _snap()
	var said: String = await _say("replace_parts", {"find": {"part": "3005"},
		"replace": {"part": "3004"}})
	await _frames(5)
	print("    SAID: " + said.left(160).replace("\n", " "))
	var standing: Array = []
	var swapped: int = 0
	for at: Variant in places:
		var nearest: BrickWorld.Brick = _nearest(at as Vector3)
		if nearest != null:
			standing.append(nearest.id)
			if not ids.has(nearest.id):
				swapped += 1
	print("    of the 5, %d swapped by the chat; the selection %s, standing there %s" % [swapped,
		_builder.selection.keys(), standing])
	_check("%s the selection is the person's 5, each the part now in its place (%d selected)" % [
		tag, _builder.selection.size()], standing.size() == 5 and _same_ids(_builder.selection.keys(),
		standing))
	var prefix: Array = _builder.steps_now()[0].duplicate()
	_key(KEY_C)
	await _frames(10)
	var steps: Array = _since(prefix)
	var painted: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.color_code == 4:
			painted.append(brick.id)
	_check("%s their C is one step of theirs, painting exactly those 5 (%d steps, %d red)" % [tag,
		steps.size(), painted.size()], steps.size() == 1 and str((steps[0] as Dictionary).get(
		Builder.BY, "")).is_empty() and _same_ids(painted, standing))
	var refused: String = await _say("undo", {})
	await _frames(5)
	_check("%s the chat's undo leaves the person's red (%s)" % [tag, refused.left(90).replace("\n", " ")],
		_count_colour(standing, 4) == 5)
	if not refused.begins_with("Undid"):
		_key(KEY_Z, true)
		await _frames(8)
		await _say("undo", {})
		await _frames(5)
	else:
		_key(KEY_Z, true)
		await _frames(8)
	var back: PackedStringArray = _snap()
	_check("%s the person's Ctrl+Z and the chat's undo put the model back as it was" % tag, back == was)


## Builder.replace_bricks by the person selects what it changed, as Find and
## Replace always has; by a session, the person's selection stays theirs.
func _own_replace() -> void:
	print("\nS3 Builder.replace_bricks, the person's and a session's")
	await _grid(4, true)
	var bricks: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			bricks.append(brick)
	var first: BrickWorld.Brick = bricks[5]
	var second: BrickWorld.Brick = bricks[6]
	_select_ids([bricks[0].id, first.id])
	var done: Vector2i = _builder.replace_bricks([{"brick": first.id, "part": "3005", "color": 2,
		"at": first.transform}, {"brick": second.id, "part": "3005", "color": 2, "at": second.transform}],
		"probe: painted 2")
	_check("S3 the person's replace selects the 2 it changed (%s)" % [_builder.selection.keys()],
		done.x == 2 and _same_ids(_builder.selection.keys(), [first.id, second.id]))
	_select_ids([bricks[0].id, first.id])
	var third: BrickWorld.Brick = bricks[7]
	# A round 1 x 1 sits as the 1 x 1 did. A 1 x 2 at a 1 x 1's place sits
	# half a stud off and is refused, so nothing was swapped to follow
	# (undokeep's runs1: "FAIL S3 ... [3031, 3036]", undokeep2).
	var first_id: int = first.id
	var swapped: Vector2i = Builder.by(Builder.begin(CHAT), func() -> Vector2i:
		return _builder.replace_bricks([{"brick": first.id, "part": "3062b", "color": 2,
			"at": first.transform}, {"brick": third.id, "part": "3062b", "color": 2, "at": third.transform}],
			"probe: swapped 2"))
	var now: BrickWorld.Brick = _nearest(first.transform.origin)
	print("    MEASURE S3 the session's replace: %d swapped, %d refused; at the first's place %s" % [
		swapped.x, swapped.y, now.part_id if now != null else "nothing"])
	_check("S3 a session's replace leaves the person's 2 selected, the swapped one followed (%s)" % [
		_builder.selection.keys()], swapped.x == 2 and now != null and now.id != first_id and _same_ids(
		_builder.selection.keys(), [bricks[0].id, now.id]))


## The person selects 3 parts of the car; a chat brickifies the bunny beside
## it. The selection is still their 3, and C paints only those.
func _brickify_keeps() -> void:
	print("\nS4 a chat's brickify while the person has 3 parts of the car selected")
	await _open(FileAccess.get_file_as_string("res://models/car.ldr"))
	var ids: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and brick.color_code != 4 and ids.size() < 3:
			ids.append(brick.id)
	_select_ids(ids)
	var reds: int = _count_all(4)
	var bunny: String = ProjectSettings.globalize_path("res://tests/fixtures/brickify/bunny.obj")
	print("    SAID: " + (await _say("brickify", {"file": bunny, "studs": 8})).left(120).replace("\n", " "))
	await _frames(8)
	_check("S4 the selection is still the person's 3 (%s)" % [_builder.selection.keys()],
		_same_ids(_builder.selection.keys(), ids))
	var built_reds: int = _count_all(4)
	_key(KEY_C)
	await _frames(10)
	_check("S4 their C paints those 3 and nothing of the build (%d red more)" % (_count_all(4) - built_reds),
		_count_colour(ids, 4) == 3 and _count_all(4) - built_reds <= 3)
	print("    (red before %d, after the build %d)" % [reds, built_reds])


# ---- made: who laid it, with the step that said so ----------------------------------------


func _mades() -> void:
	await _open(FileAccess.get_file_as_string("res://models/car.ldr"))
	await _made_undone("D1 a chat's edit_model add on the car", "edit_model", {"add": [{"part": "3001",
		"color": 1, "x": 200, "y": 0, "z": 200}]})
	await _open(FileAccess.get_file_as_string("res://models/car.ldr"))
	await _made_undone("D2 a chat's design laid whole beside the car", "submit_design", {
		"name": "uk wall", "description": "a short red wall", "floor": "none", "bricks": [
			{"part": "3001", "color": 4, "x": -20, "y": 0, "z": -20},
			{"part": "3001", "color": 4, "x": -16, "y": 0, "z": -20}]})
	# The panel's designer runs as the person (Builder.acting ""): its parts
	# say Claude laid them by their own maker (Assistant.MAKER, undokeep3),
	# kept as one step of its own as its run ends (ClaudeStep.record).
	print("\nD3 a panel request's step that lays parts, then the person's Ctrl+Z")
	_main.call("clear_model")
	await _frames(4)
	var made: String = _store.made_with
	var text: String = _store.saved_text()
	var at := Transform3D(Basis(), Vector3(-200, 0, -200))
	var id: int = _world.call("add_brick", "3001", 4, at, 0, "assistant")
	_builder.register(id, "3001", at)
	_builder.record([{"undo": "remove", "brick": id}], "Claude's design (1 put down)")
	_check("D3 laid: made with the assistant (%s)" % _store.made_with, _store.made_with == "assistant")
	_key(KEY_Z, true)
	await _frames(8)
	_check("D3 undone: made with as it was (%s -> %s) and the bytes before (%s)" % [made,
		_store.made_with, _diff(text, _store.saved_text())],
		_store.made_with == made and _store.saved_text() == text)


func _made_undone(what: String, tool: String, input: Dictionary) -> void:
	var tag: String = what.get_slice(" ", 0)
	print("\n" + what)
	var text: String = _store.saved_text()
	var made: String = _store.made_with
	var depth: int = _builder.history_depth()
	print("    SAID: " + (await _say(tool, input)).left(140).replace("\n", " "))
	await _frames(8)
	_check("%s laid: made with the assistant (%s -> %s)" % [tag, made, _store.made_with],
		_store.made_with == "assistant")
	for _n: int in 4:
		if _builder.history_depth() <= depth:
			break
		print("    undo: " + (await _say("undo", {})).left(100).replace("\n", " "))
		await _frames(5)
	_check("%s the chat's undo: made with as it was (%s) and the bytes before (%s)" % [tag,
		_store.made_with, _diff(text, _store.saved_text())],
		_store.made_with == made and _store.saved_text() == text)


# ---- helpers ------------------------------------------------------------------------------


func _open(text: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress(text, "model")
	bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(10)
	_builder.forget_history()
	_builder.clear_selection()


## [param standing]: each part on the floor as a person's stands, its
## underside on the ground (its origin is its top) and in the builder's
## lattice. Laid at y 0 by BrickWorld.add_brick alone, a part stood sunk in
## the baseplate and in no lattice, and S3's swap was refused for no room at
## every place (undokeep5). S1 and S2 keep the grid they were measured on.
func _grid(side: int, standing: bool = false) -> void:
	await _say("clear_model", {})
	await _frames(2)
	_builder.forget_history()
	_builder.clear_selection()
	var ids: Array = []
	var y: float = -_builder.library.mesh_for("3005").bounds.position.y if standing else 0.0
	for x: int in side:
		for z: int in side:
			var at := Transform3D(Basis(), Vector3(x * SPACE, y, z * SPACE))
			ids.append(_world.add_brick("3005", 1, at))
			if standing:
				_builder.register(ids[-1], "3005", at)
	var steps: Array = []
	for brick_id: int in ids:
		steps.append({"undo": "remove", "brick": brick_id})
	_builder.record(steps, "laid %d bricks" % ids.size())
	await _frames(2)


func _select_ids(ids: Array) -> void:
	_builder.clear_selection()
	for brick_id: Variant in ids:
		_builder.selection[int(brick_id)] = true
	_builder.selection_changed.emit(_builder.selection.size())
	_builder.held_color = 4


## The part, not of the floor, whose origin is nearest [param at], within
## half a grid's spacing.
func _nearest(at: Vector3) -> BrickWorld.Brick:
	var best: BrickWorld.Brick = null
	var best_d: float = SPACE * 0.5
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var d: float = brick.transform.origin.distance_to(at)
		if d < best_d:
			best = brick
			best_d = d
	return best


func _same_ids(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for one: Variant in a:
		if not b.has(int(one)):
			return false
	return true


func _count_colour(ids: Array, colour: int) -> int:
	var count: int = 0
	for brick_id: Variant in ids:
		var brick: BrickWorld.Brick = _world.get_brick(int(brick_id))
		if brick != null and brick.color_code == colour:
			count += 1
	return count


func _count_all(colour: int) -> int:
	var count: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.color_code == colour and not _store.scenery.has(brick.id):
			count += 1
	return count


func _since(prefix: Array) -> Array:
	var now: Array = _builder.steps_now()[0]
	var same: int = 0
	while same < mini(prefix.size(), now.size()) and is_same(prefix[same], now[same]):
		same += 1
	return now.slice(same)


## The model, part for part: part, colour and place of each, sorted.
func _snap() -> PackedStringArray:
	var out := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		var o: Vector3 = brick.transform.origin
		out.append("%s|%d|%.1f,%.1f,%.1f|%s" % [brick.part_id, brick.color_code, o.x, o.y, o.z,
			"scenery" if _store.scenery.has(brick.id) else "part"])
	out.sort()
	return out


## Where two texts part, said short: "the same", or the first line each has
## that the other does not.
func _diff(a: String, b: String) -> String:
	if a == b:
		return "the same"
	var left: PackedStringArray = a.split("\n")
	var right: PackedStringArray = b.split("\n")
	var gone: String = ""
	var new: String = ""
	for line: String in left:
		if not right.has(line):
			gone = line
			break
	for line: String in right:
		if not left.has(line):
			new = line
			break
	return "%d -> %d bytes; was \"%s\", now \"%s\"" % [a.length(), b.length(), gone.left(70),
		new.left(70)]


## The person's Ctrl+Z, or the chat's undo; then the frames a big step's
## undo takes, until the history stops changing.
func _undo(chat: bool) -> void:
	var depth: int = _builder.history_depth()
	if chat:
		print("    the chat's undo: " + (await _say("undo", {})).left(100).replace("\n", " "))
	else:
		_key(KEY_Z, true)
	for _n: int in 600:
		await process_frame
		if _builder.history_depth() < depth:
			break
	await _frames(8)


func _redo(chat: bool) -> void:
	var depth: int = _builder.history_depth()
	if chat:
		print("    the chat's redo: " + (await _say("undo", {"redo": true})).left(100).replace("\n", " "))
	else:
		_key(KEY_Y, true)
	for _n: int in 600:
		await process_frame
		if _builder.history_depth() > depth:
			break
	await _frames(8)


## A key the person presses. A window up over the app (a question left
## unanswered) takes every key instead, and the check after would read
## "nothing happened" as the app's answer: said as a FAIL of its own.
func _key(code: Key, ctrl: bool = false) -> void:
	root.gui_release_focus()
	for sub: Window in root.get_embedded_subwindows():
		if sub.visible and not Tooltips.is_tooltip(sub):
			_check("the person's key reaches the app (\"%s\" is up over it)" % sub.title, false)
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.ctrl_pressed = ctrl
		event.pressed = pressed
		Input.parse_input_event(event)


func _say(tool: String, arguments: Dictionary) -> String:
	var said: String = await _one(tool, arguments)
	var job := RegEx.create_from_string("^(Tab [^.]*\\. )?Started job (\\d+)")
	var found: RegExMatch = job.search(said)
	var polls: int = 0
	while found != null and polls < 240:
		said = await _one("job", {"id": int(found.get_string(2))})
		polls += 1
		if not said.contains("is still going"):
			break
		await _frames(30)
	return said


func _one(tool: String, arguments: Dictionary) -> String:
	_next += 1
	var params: Dictionary = {"name": tool, "arguments": arguments,
		"_meta": {CommandSocket.CHAT_KEY: {"chat": CHAT}}}
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _next,
		"method": "tools/call", "params": params})
	var text := PackedStringArray()
	for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		if str((block as Dictionary).get("type", "")) == "text":
			text.append(str((block as Dictionary).get("text", "")))
	return "\n".join(text)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _quit() -> void:
	if _socket != null:
		_socket.stop()
	DirAccess.remove_absolute(CollectionStore.where)
	print("undokeep_probe: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	if _main != null:
		_main.queue_free()
		await process_frame
	quit(0 if _failures == 0 else 1)
