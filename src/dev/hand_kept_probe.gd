## What the person holds is theirs while a session works (tfq5b, tfqrev2
## R4's siblings): a session's call never lets go of it.
##
##   godot --headless --path . --script src/dev/hand_kept_probe.gd
##   tools/probe.sh hand_kept_probe
##
## A paste in the person's hand as a session calls open_model into=true: the
## call is refused, saying so, and the paste is still in hand, all of it, to
## put down. Taken up by Builder.cancel_carry to hold the model put in, it was
## gone with nothing to undo. With nothing in hand the same call puts the
## model in, and leaves nothing of its own in the person's hand. A session's
## call that ends while the paste is held keeps it in hand (Carry.by: only
## what the call took up itself is put away as it ends).
extends SceneTree

var _failures: int = 0
var _next: int = 0
var _socket: CommandSocket
var _main: Node
var _builder: Builder
var _verbs: EditVerbs
var _world: BrickWorld


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: Node = _main.get("_playback")
	if playback != null:
		playback.call("stop")
	_builder = _main.get("_builder")
	_verbs = _main.get("_verbs")
	_world = _main.get("_world")
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	_main.call("clear_model")
	for _n: int in 10:
		await process_frame
	var said: String = await _say("edit_model", {"add": [
		{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0},
		{"part": "3001", "color": 1, "x": 40, "y": 0, "z": 0},
		{"part": "3001", "color": 14, "x": 80, "y": 0, "z": 0}], "picture": false})
	await _frames(5)
	var three: Array = _parts()
	print("three bricks laid by a session (%d): %s" % [three.size(), said.left(80)])
	_builder.clear_selection()
	for id: int in three:
		_builder.selection[id] = true
	_builder.selection_changed.emit(_builder.selection.size())
	_verbs.copy()
	_builder.clear_selection()
	var held: int = _verbs.paste()
	await _frames(3)
	_check("the person holds the paste, theirs (%d held, by \"%s\")" % [held, _builder.carrying.by],
		held == 3 and _builder.is_carrying() and _builder.carrying.by.is_empty())

	print("\nopen_model into=true while the person holds it")
	var before: int = _parts().size()
	said = await _say("open_model", {"name": "kart", "into": true})
	await _frames(5)
	print("    %s" % said.replace("\n", " ").left(200))
	_check("refused, saying the person holds parts (%s)" % said.left(60),
		said.contains("the person is holding 3 parts"))
	_check("the paste is still in hand, all of it (%d items, carrying %s)" % [
		_builder.carrying.items.size(), _builder.is_carrying()],
		_builder.is_carrying() and _builder.carrying.items.size() == 3)
	_check("the model is as it was (%d parts, %d before)" % [_parts().size(), before],
		_parts().size() == before)

	print("\na session's call that ends while the paste is held")
	said = await _say("edit_model", {"add": [{"part": "3003", "color": 2, "x": 400, "y": 0,
		"z": 400}], "picture": false})
	await _frames(5)
	_check("the paste is still in hand after it (%d items)" % _builder.carrying.items.size(),
		_builder.is_carrying() and _builder.carrying.items.size() == 3)
	var had: Dictionary = {}
	for id: int in _parts():
		had[id] = true
	var put: int = 0
	for spot: Vector3 in [Vector3(-1200, 0, 0), Vector3(-1600, 0, 400), Vector3(1600, 0, 800)]:
		for _n: int in 6:
			_builder.update_preview(spot + Vector3(0, 4000, 0), Vector3.DOWN)
			await process_frame
		if _builder.place() != 0:
			break
	for id: int in _parts():
		if not had.has(id):
			put += 1
	_check("put down, all three of it went down (%d)" % put, put == 3)

	print("\nopen_model into=true with nothing in hand")
	_verbs.put_away()
	await _frames(3)
	before = _parts().size()
	said = await _say("open_model", {"name": "kart", "into": true})
	await _frames(5)
	print("    %s" % said.replace("\n", " ").left(160))
	_check("put in (%d parts, %d before)" % [_parts().size(), before], _parts().size() > before
		and said.begins_with("Put "))
	_check("and nothing of the call's is left in hand (carrying %s)" % _builder.is_carrying(),
		not _builder.is_carrying())

	print("\n%s" % ("ALL OK" if _failures == 0 else "%d FAILED" % _failures))
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


func _parts() -> Array:
	var store: ModelStore = _main.get("_store")
	var ids: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not store.scenery.has(brick.id):
			ids.append(brick.id)
	return ids


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _rpc(method: String, params: Dictionary) -> Dictionary:
	_next += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _next,
		"method": method, "params": params})
	return (answer as Dictionary).get("result", {}) as Dictionary


func _say(tool: String, arguments: Dictionary) -> String:
	var said: String = ""
	for block: Dictionary in (await _rpc("tools/call", {"name": tool, "arguments": arguments})) \
			.get("content", []):
		said += str(block.get("text", ""))
	return said
