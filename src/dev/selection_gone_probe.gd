## An edit_selection whose selection goes while it is being checked is refused
## in words, never a script error (reds14, 2026-12-10).
##
##   godot --headless --path . --script src/dev/selection_gone_probe.gd
##
## The 12-10 nightly's unit_steps: the castle's edit_selection outlasted the
## socket's 20 s wait at a load of 85, the probe opened its next model, and
## opening lets the assistant's focus go (Assistant.unfocus). When the check
## came back, _tool_answer read focus.before on null: "Invalid access to
## property or key 'before' on a base object of type 'Nil'", from
## _left_hanging's wait. Here the same, by the clock of the check itself: an
## edit_selection on one part of the castle, and the moment its check of what
## it leaves hanging is under way (Assistant._ground_only), the selection let
## go (unfocus, as Clear, New, an open or the chat's chip do) or the model
## cleared. Each answer must be a refusal that says so, the part unchanged,
## and no script error (probe.sh fails a run that prints one).
extends SceneTree

const CASTLE := "res://models/castle.ldr"

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _socket: CommandSocket
var _assistant: Assistant
var _rpc_id: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_main.set("_start_decided", true)
	(_main.get("_store") as ModelStore).keeps = false
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	_assistant = _main.get("_assistant")
	await _case("the selection let go", func() -> void: _assistant.unfocus(),
		"the selection it was about was let go of")
	await _case("the model cleared", func() -> void: _main.call("clear_model"), "Not applied", true)
	print("selection_gone probe: all checks passed" if _failures == 0
		else "selection_gone probe: %d checks failed" % _failures)
	quit(1 if _failures > 0 else 0)


## One edit_selection on a part of the castle, and [param let_go] the moment
## its check of what the change leaves hanging is under way.
func _case(what: String, let_go: Callable, refusal: String, cleared: bool = false) -> void:
	print("\n%s" % what)
	await _open()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	var brick: BrickWorld.Brick = null
	for one: BrickWorld.Brick in _world.bricks():
		if one.color_code != 4 and one.step >= 0:
			brick = one
			break
	_check("a part of the castle to change (%s)" % ("#%d" % brick.id if brick != null else "none"),
		brick != null)
	if brick == null:
		return
	var colour: int = brick.color_code
	_builder.clear_selection()
	_builder.selection[brick.id] = true
	_builder.selection_changed.emit(1)
	await _frames(2)
	var answer: Array = []
	var ask := func() -> void:
		answer.append(await _say("edit_selection", {"recolor": [{"bricks": [brick.id], "color": 4}],
			"picture": false}))
	ask.call()
	# Under way: the change checked whole and now what it leaves hanging,
	# the wait the nightly's open fell into.
	var frames: int = 0
	while not bool(_assistant.get("_ground_only")) and answer.is_empty() and frames < 3000:
		await process_frame
		frames += 1
	_check("%s: caught inside the check of what it leaves hanging (%d frames in)" % [what, frames],
		bool(_assistant.get("_ground_only")))
	let_go.call()
	while answer.is_empty() and frames < 6000:
		await process_frame
		frames += 1
	var said: String = str(answer[0]) if not answer.is_empty() else "(no answer)"
	_check("%s: refused, and says so: %s" % [what, said.get_slice("\n", 0)], said.contains(refusal))
	var world_now: BrickWorld = _main.get("_world")
	if cleared:
		# Cleared, its numbers start again (the new floor is #1): nothing red
		# landed on the empty model.
		var red: int = world_now.bricks().filter(func(one: BrickWorld.Brick) -> bool:
			return one.color_code == 4).size()
		_check("%s: nothing of it landed on the emptied model (%d parts, %d red)"
			% [what, world_now.brick_count(), red], red == 0)
		return
	var now: BrickWorld.Brick = world_now.get_brick(brick.id)
	_check("%s: the part not recoloured (colour %d, was %d)" % [what, now.color_code if now != null else -1,
		colour], now != null and now.color_code == colour)


func _open() -> void:
	_main.call("clear_model")
	await _frames(4)
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress(FileAccess.get_file_as_string(CASTLE), "castle")
	bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(10)


## The call's answer, followed past a job to its end as a session polls job.
func _say(tool: String, arguments: Dictionary) -> String:
	var said: String = await _said_once(tool, arguments)
	var job := RegEx.create_from_string("^Started job (\\d+)")
	var found: RegExMatch = job.search(said)
	var polls: int = 0
	while found != null and polls < 240:
		said = await _said_once("job", {"id": int(found.get_string(1))})
		polls += 1
		if not said.contains("is still going"):
			break
	return said


func _said_once(tool: String, arguments: Dictionary) -> String:
	_rpc_id += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _rpc_id,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text: String = ""
	for block: Dictionary in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		text += str(block.get("text", ""))
	return text


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> void:
	print("  %s    %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_failures += 1
