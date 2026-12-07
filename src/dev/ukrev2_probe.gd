## ukrev2: a second independent review of the undo-keep line (undokeep2:
## who made a model said in the step that keeps its parts, steps kept under
## newer ones re-stamped, made_with read from the open ledger mid-run, held
## parts kept after a chat's swap). Runs the same on pre261 to compare.
##
##   godot --headless --path . --script src/dev/ukrev2_probe.gd -- --u2=twice,under,redo,midrun,select
##
##   twice   a chat's brickify on a hand-made model (Brickify's stamp, then the
##           call's): the chat's undo, the chat's redo, the person's Ctrl+Z;
##           made and Save's bytes as before each time
##   under   a chat's call keeps its step, the person's Brickify lands on top,
##           the call ends (its step re-stamped under the Brickify): Ctrl+Z
##           then the chat's undo, Ctrl+Y twice, Ctrl+Z twice
##   redo    a chat's call keeps its step, the person Brickifies and undoes
##           it, the call ends, the person's Ctrl+Y: made with the chat's part
##           and the Brickify both standing
##   midrun  the panel's design standing while its run waits on the API: made,
##           a Save's file and the autosave's text; the run ends, Undo, Save
##           gives the file as first saved; Redo
##   select  the person holds 3 of the castle's parts; a chat brickifies beside
##           them; their C paints exactly those 3, their Delete takes exactly them
##
## Every act of the person's is the app's own handler (a real key through
## Input, the bar's Save, the Brickify panel); a chat's calls go through the
## app's CommandSocket.
extends SceneTree

const CHAT := "probe-ukrev2-chat"

var _failures: int = 0
var _main: Node
var _socket: CommandSocket
var _next: int = 0
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _branch: bool = false


## The Messages API, stood in for on a port of this unit's (13530-13539):
## each request answered with the next of [member replies]; from the
## [member hold_from]th on, none answered while [member held].
class _Api extends Node:
	var replies: Array = []
	var answered: int = 0
	var waiting: int = 0
	var port: int = 0
	var hold_from: int = -1
	var held: bool = false
	var _server := TCPServer.new()
	var _peers: Array = []

	func _init() -> void:
		for wanted: int in range(13510, 13520):
			if _server.listen(wanted, "127.0.0.1") == OK:
				port = wanted
				return

	func _process(_delta: float) -> void:
		while _server.is_connection_available():
			_peers.append([_server.take_connection(), PackedByteArray()])
		var pending: int = 0
		for one: Array in _peers.duplicate():
			var peer: StreamPeerTCP = one[0]
			peer.poll()
			if peer.get_available_bytes() > 0:
				one[1] = (one[1] as PackedByteArray) \
					+ (peer.get_data(peer.get_available_bytes())[1] as PackedByteArray)
			var got: PackedByteArray = one[1]
			var text: String = got.get_string_from_utf8()
			var cut: int = text.find("\r\n\r\n")
			if cut < 0:
				continue
			var length: RegExMatch = RegEx.create_from_string("(?i)content-length: *(\\d+)") \
				.search(text.left(cut))
			if length != null and got.size() < cut + 4 + int(length.get_string(1)):
				continue
			if held and hold_from >= 0 and answered >= hold_from:
				pending += 1
				continue
			answered += 1
			var reply: Dictionary = replies.pop_front() if not replies.is_empty() \
				else {"content": [{"type": "text", "text": "Done."}], "stop_reason": "end_turn"}
			var bytes: PackedByteArray = JSON.stringify(reply).to_utf8_buffer()
			peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n"
				+ "Content-Length: %d\r\nConnection: close\r\n\r\n" % bytes.size()).to_utf8_buffer())
			peer.put_data(bytes)
			peer.disconnect_from_host()
			_peers.erase(one)
		waiting = pending

	func _exit_tree() -> void:
		_server.stop()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveTo.native = false
	Account.where = "user://probe_ukrev2_session.json"
	Account._clear()
	CollectionStore.where = "user://probe_ukrev2_collection.json"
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
	_bar = _main.get("_bar")
	# undokeep2 said it by ModelStore.laid_in; undokeep3 by who laid each part.
	_branch = _world.has_method("made_count")
	print("tree: %s" % ("undokeep3" if _branch else "pre261"))
	Assistant.brickbench = false
	var parts := PackedStringArray(["twice", "under", "redo", "midrun", "select"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--u2="):
			parts = arg.trim_prefix("--u2=").split(",")
	if "twice" in parts:
		await _twice()
	if "under" in parts:
		await _under()
	if "redo" in parts:
		await _redo_kept()
	if "midrun" in parts:
		await _midrun()
	if "select" in parts:
		await _select_after_brickify()
	_quit()


# ---- a chat's brickify: Brickify's stamp and the call's in one step ---------------------------


func _twice() -> void:
	print("\nT1 the castle (made by hand): a chat's brickify of the bunny; the chat's undo, its redo, the person's Ctrl+Z")
	await _open_text(_res("res://models/castle.ldr"), "castle")
	var text: String = _store.saved_text()
	var made: String = _store.made_with
	print("    " + await _brickify(_bunny(), 9, true))
	await _frames(8)
	var built: String = _store.saved_text()
	var built_made: String = _store.made_with
	print("    MEASURE T1 made %s -> %s; newest by \"%s\"; history %d" % [made, built_made,
		Builder.whose(_builder.last_step()), _builder.history_depth()])
	_check("T1 laid: made with the assistant (a chat's parts are Claude's)", built_made == "assistant")
	await _undo(true)
	_check("T1 the chat's undo: made %s (was %s)" % [_store.made_with, made], _store.made_with == made)
	_check("T1 the chat's undo: Save's bytes as before (%s)" % _diff(text, _store.saved_text()),
		_store.saved_text() == text)
	await _redo(true)
	_check("T1 the chat's redo: made %s, the build's bytes (%s)" % [_store.made_with,
		_diff(built, _store.saved_text())], _store.made_with == built_made and _store.saved_text() == built)
	await _undo(false)
	_check("T1 the person's Ctrl+Z: made %s, bytes as before (%s)" % [_store.made_with,
		_diff(text, _store.saved_text())], _store.made_with == made and _store.saved_text() == text)

	print("\nT2 the castle saved to a file: a chat's brickify, the chat's undo, Save: the file as first saved")
	await _open_text(_res("res://models/castle.ldr"), "castle")
	_bar.set("on_disk", "")
	_name_as("ukrev2 castle t2")
	var path: String = ModelStore.saved_path("ukrev2 castle t2")
	var said: String = await _save()
	var first: String = _file(path)
	print("    saved %s: %s, %d bytes" % [path, said, first.length()])
	print("    " + await _brickify(_bunny(), 9, true))
	await _frames(8)
	await _undo(true)
	said = await _save()
	var after: String = _file(path)
	_check("T2 the chat's undo, Save (%s): the file byte for byte as first saved (%s)" % [said,
		_diff(first, after)], after == first)
	print("    MEASURE T2 the file's MADE line now: \"%s\"" % _made_line(after))


# ---- a step kept under a newer one -----------------------------------------------------------


## A bare baseplate made by hand; a chat's call begins and keeps a step of
## one brick; the person's Brickify lands on top; the call ends.
func _call_under_brickify() -> Array:
	await _bare()
	var text0: String = _store.saved_text()
	var before: Dictionary = _socket._before_change("edit_model", CHAT)
	Builder.by(Builder.begin(CHAT), func() -> void:
		var id: int = _world.add_brick("3001", 1, Transform3D(Basis(), Vector3(-400, 0, -400)))
		_builder.record([{"undo": "remove", "brick": id}], "the chat's brick"))
	var snap_s: PackedStringArray = _snap()
	print("    " + await _brickify(_fox(), 8, false))
	await _frames(8)
	return [text0, before, snap_s]


func _under() -> void:
	print("\nU1 a chat's call keeps its step, the person's Brickify lands on top, the call ends;"
		+ " Ctrl+Z, then the chat's undo; Ctrl+Y twice")
	var got: Array = await _call_under_brickify()
	var text0: String = got[0]
	var snap_s: PackedStringArray = got[2]
	var made_mid: String = _store.made_with
	_socket._one_step("edit_model", got[1], Builder.begin(CHAT))
	await _frames(4)
	var both: String = _store.saved_text()
	var snap_both: PackedStringArray = _snap()
	print("    MEASURE U1 made before the call ended %s, after %s; history %d; newest by \"%s\"" % [made_mid,
		_store.made_with, _builder.history_depth(), Builder.whose(_builder.last_step())])
	_check("U1 both stand: made with the assistant", _store.made_with == "assistant")
	await _undo(false)
	_check("U1 Ctrl+Z (the Brickify): the chat's brick alone (%s), made %s" % [
		"the same" if _snap() == snap_s else "parts differ", _store.made_with],
		_snap() == snap_s and _store.made_with == "assistant")
	await _undo(true)
	_check("U1 the chat's undo: made %s, Save's bytes as before (%s)" % [_store.made_with,
		_diff(text0, _store.saved_text())], _store.made_with == "hand" and _store.saved_text() == text0)
	await _redo(false)
	_check("U1 Ctrl+Y (the chat's step): made %s" % _store.made_with, _store.made_with == "assistant")
	await _redo(false)
	_check("U1 Ctrl+Y (the Brickify): made %s, the bytes with both (%s)" % [_store.made_with,
		_diff(both, _store.saved_text())], _store.made_with == "assistant" and _store.saved_text() == both
		and _snap() == snap_both)

	print("\nU2 the same, then Ctrl+Z twice (the person takes both back)")
	got = await _call_under_brickify()
	text0 = got[0]
	_socket._one_step("edit_model", got[1], Builder.begin(CHAT))
	await _frames(4)
	await _undo(false)
	print("    MEASURE U2 after one Ctrl+Z: made %s" % _store.made_with)
	await _undo(false)
	_check("U2 Ctrl+Z twice: made %s, Save's bytes as before (%s)" % [_store.made_with,
		_diff(text0, _store.saved_text())], _store.made_with == "hand" and _store.saved_text() == text0)


# ---- the redo the person holds when a call's step is re-stamped ------------------------------


func _redo_kept() -> void:
	print("\nR1 a chat's call keeps its step; the person's Brickify, their Ctrl+Z; the call ends; their Ctrl+Y")
	await _bare()
	var text0: String = _store.saved_text()
	var before: Dictionary = _socket._before_change("edit_model", CHAT)
	Builder.by(Builder.begin(CHAT), func() -> void:
		var id: int = _world.add_brick("3001", 1, Transform3D(Basis(), Vector3(-400, 0, -400)))
		_builder.record([{"undo": "remove", "brick": id}], "the chat's brick"))
	print("    " + await _brickify(_fox(), 8, false))
	await _frames(8)
	await _undo(false)
	print("    MEASURE R1 Brickify undone, the call not ended: made %s, history %d, redo %d" % [
		_store.made_with, _builder.history_depth(), (_builder.get("_redo") as Array).size()])
	_socket._one_step("edit_model", before, Builder.begin(CHAT))
	await _frames(4)
	print("    MEASURE R1 the call ended: made %s, redo %d" % [_store.made_with,
		(_builder.get("_redo") as Array).size()])
	_check("R1 the call ended: made with the assistant (its brick stands)", _store.made_with == "assistant")
	if (_builder.get("_redo") as Array).is_empty():
		print("    (no Redo left: the call's end cleared it)")
		return
	await _redo(false)
	var standing: int = _world.brick_count() - _store.scenery.size()
	_check("R1 Ctrl+Y (the Brickify again, %d parts with the chat's): made %s" % [standing,
		_store.made_with], _store.made_with == "assistant")
	var said: String = _store.saved_text()
	print("    MEASURE R1 Save would write \"%s\"" % _made_line(said))
	await _undo(false)
	await _undo(false)
	_check("R1 Ctrl+Z twice: made %s, Save's bytes as before (%s)" % [_store.made_with,
		_diff(text0, _store.saved_text())], _store.made_with == "hand" and _store.saved_text() == text0)


# ---- the panel's design standing while its run waits ------------------------------------------


func _midrun() -> void:
	# undokeep3: on the castle the wall stood 40 studs out, off any floor, so
	# the panel's check refused it and its run asked again before laying
	# anything: "laid 0" on pre261 and undokeep2 alike (ukrev2's B and P
	# logs). The person's own model on a bare baseplate instead, the wall
	# where ukrev's D3 lays it, so the design is down while the run waits.
	print("\nM1 the person's model saved; the panel's design down, its run waiting on the API: made, Save,"
		+ " autosave; the run ends; Undo, Save; Redo")
	await _bare()
	_own_part()
	_bar.set("on_disk", "")
	_name_as("ukrev2 castle m1")
	var path: String = ModelStore.saved_path("ukrev2 castle m1")
	var said: String = await _save()
	var first: String = _file(path)
	var made: String = _store.made_with
	var depth: int = _builder.history_depth()
	var count: int = _world.brick_count()
	print("    saved %s: %s, %d bytes, made %s" % [path, said, first.length(), made])
	var assistant: Assistant = _main.get("_assistant")
	var chat: ChatPanel = _main.get("_chat")
	assistant.forget_built()
	assistant.forget_conversation()
	var api := _Api.new()
	root.add_child(api)
	assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % api.port
	assistant.stream_replies = false
	OwnKey._this_visit = "sk-ant-probe-ukrev-00000000000000000000000000000000000"
	var ended: Array = []
	var done: Callable = func(ok: bool, summary: String) -> void: ended.append([ok, summary])
	assistant.finished.connect(done)
	var wall: Array = []
	for x: int in 4:
		wall.append({"part": "3001", "color": 4, "x": x * 4, "y": 0, "z": 0})
	api.replies = [{"content": [{"type": "tool_use", "id": "toolu_probe_ukrev2_m1", "name": "submit_design",
		"input": {"name": "Wall", "description": "a short red wall", "floor": "none", "bricks": wall}}],
		"stop_reason": "tool_use"}]
	api.hold_from = 1
	api.held = true
	chat._input.text = "a short red wall"
	chat._sketch_first.button_pressed = false
	chat._on_send()
	var until: int = Time.get_ticks_msec() + 240000
	while ended.is_empty() and api.waiting == 0 and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)
	var laid: int = _world.brick_count() - count
	print("    MEASURE M1 mid-run: %d laid, history %d -> %d, made %s, run %s, held requests %d" % [laid,
		depth, _builder.history_depth(), _store.made_with, "ended" if not ended.is_empty() else "at work",
		api.waiting])
	if ended.is_empty() and laid > 0:
		_check("M1 mid-run, the design standing: made with the assistant", _store.made_with == "assistant")
		said = await _save()
		var mid: String = _file(path)
		_check("M1 a Save mid-run (%s): the file says made with the assistant (\"%s\")" % [said,
			_made_line(mid)], mid.contains("MADE assistant"))
		_check("M1 what the autosave writes mid-run says it too (\"%s\")" % _made_line(_store.saved_text()),
			_store.saved_text().contains("MADE assistant"))
	else:
		_check("M1 the run was still at work with its design down (laid %d, ended %s)" % [laid,
			str(ended)], false)
	api.held = false
	until = Time.get_ticks_msec() + 240000
	while ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(20)
	assistant.finished.disconnect(done)
	print("    MEASURE M1 the run ended %s; history %d; made %s; newest \"%s\"" % [str(ended), _builder.history_depth(),
		_store.made_with, str(_builder.last_step().get("words", "?")).left(60)])
	_check("M1 the run kept one step, made with the assistant", _store.made_with == "assistant"
		and _builder.history_depth() == depth + 1)
	var built: String = _store.saved_text()
	await _undo(false)
	said = await _save()
	_check("M1 Undo, Save (%s): made %s and the file as first saved (%s)" % [said, _store.made_with,
		_diff(first, _file(path))], _store.made_with == made and _file(path) == first)
	await _redo(false)
	_check("M1 Redo: made %s, the bytes with the design (%s)" % [_store.made_with,
		_diff(built, _store.saved_text())], _store.made_with == "assistant" and _store.saved_text() == built)
	api.queue_free()

	print("\nM2 the same mid-run, then the person presses Stop: made and the bytes")
	await _bare()
	_own_part()
	var text: String = _store.saved_text()
	count = _world.brick_count()
	assistant.forget_built()
	assistant.forget_conversation()
	api = _Api.new()
	root.add_child(api)
	assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % api.port
	ended = []
	assistant.finished.connect(done)
	api.replies = [{"content": [{"type": "tool_use", "id": "toolu_probe_ukrev2_m2", "name": "submit_design",
		"input": {"name": "Wall", "description": "a short red wall", "floor": "none", "bricks": wall}}],
		"stop_reason": "tool_use"}]
	api.hold_from = 1
	api.held = true
	chat._input.text = "a short red wall"
	chat._on_send()
	until = Time.get_ticks_msec() + 240000
	while ended.is_empty() and api.waiting == 0 and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)
	print("    MEASURE M2 mid-run: %d laid, made %s" % [_world.brick_count() - count, _store.made_with])
	assistant.cancel()
	await _frames(20)
	assistant.finished.disconnect(done)
	var standing: int = _world.brick_count() - count
	print("    MEASURE M2 stopped: %d of its parts stand, made %s, history %d" % [standing, _store.made_with,
		_builder.history_depth()])
	_check("M2 stopped: made says what stands (%d of Claude's parts, made %s)" % [standing, _store.made_with],
		(standing > 0) == (_store.made_with == "assistant"))
	if standing > 0:
		await _undo(false)
	_check("M2 the model as before (%s), made %s" % [_diff(text, _store.saved_text()), _store.made_with],
		_store.saved_text() == text and _store.made_with == "hand")
	api.held = false
	await _frames(10)
	api.queue_free()


# ---- the person's selection after a chat's brickify -------------------------------------------


func _select_after_brickify() -> void:
	for verb: String in ["C", "Delete"]:
		print("\nS1 the person holds 3 of the castle's parts; a chat brickifies the bunny beside them; their " + verb)
		await _open_text(_res("res://models/castle.ldr"), "castle")
		var ids: Array = []
		for brick: BrickWorld.Brick in _world.bricks():
			if not _store.scenery.has(brick.id) and brick.color_code != 22 and ids.size() < 3:
				ids.append(brick.id)
		_select_ids(ids)
		print("    " + await _brickify(_bunny(), 8, true))
		await _frames(8)
		print("    MEASURE S1 selected %d after the chat's brickify (the person's %s)" % [_builder.selection.size(),
			ids])
		_check("S1 the person's 3 still selected", _same_ids(_builder.selection.keys(), ids))
		var before: Array = _records()
		_builder.held_color = 22
		_key(KEY_C if verb == "C" else KEY_DELETE)
		await _frames(12)
		var changed: Array = _changed_ids(before, _records())
		_check("S1 their %s changed exactly their 3 (%d changed)" % [verb, changed.size()],
			_same_ids(changed, ids))


# ---- helpers ------------------------------------------------------------------------------------


func _bare() -> void:
	await _say("clear_model", {})
	await _frames(4)
	_builder.forget_history()
	_main.set("_sample_untouched", false)
	_store.made_with = "hand"


## One part the person lays by hand, away from where M1's wall goes.
func _own_part() -> void:
	_builder.held_part = "3001"
	_builder.held_color = 4
	_builder.update_preview(Vector3(-200.0, 400.0, -200.0), Vector3.DOWN)
	_builder.place()


func _made_line(text: String) -> String:
	for line: String in text.split("\n"):
		if line.contains("!BRICKWORKS MADE"):
			return line.strip_edges()
	return "(none)"


func _fox() -> String:
	return ProjectSettings.globalize_path("res://tests/fixtures/brickify/fox.obj")


func _bunny() -> String:
	return ProjectSettings.globalize_path("res://tests/fixtures/brickify/bunny.obj")


func _res(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _file(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func _brickify(mesh: String, studs: int, chat: bool) -> String:
	if chat:
		return "SAID: " + (await _say("brickify", {"file": mesh, "studs": studs})).left(140).replace("\n", " ")
	var dialog: BrickifyDialog = _main.get("_brickify")
	var read: Dictionary = MeshFilePicker.read_path(mesh)
	var why: String = await dialog.take(read["bytes"], mesh.get_file(), read["extras"])
	if not why.is_empty():
		return "refused: " + why
	var refused: String = dialog.choose({"studs": studs})
	if not refused.is_empty():
		return "refused: " + refused
	await dialog.brickify()
	return "the person's Brickify: " + dialog.outcome().left(120).replace("\n", " ")


func _open_text(text: String, name: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	var opened: Dictionary = await _bar.open_text_with_progress(text, name)
	_bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(10)
	_builder.forget_history()
	_builder.clear_selection()


## The bar's name field set as the person types it.
func _name_as(name: String) -> void:
	var field: LineEdit = _bar.get("_name")
	field.text = name
	field.text_changed.emit(name)


## The person's Save (ModelBar._on_save), a question it asks cancelled after
## 300 frames.
func _save() -> String:
	var done: Array = []
	var go: Callable = func() -> void:
		var ok: bool = await _bar._on_save()
		done.append(ok)
	go.call()
	for _n: int in 300:
		if not done.is_empty():
			break
		await process_frame
	if done.is_empty():
		# The question's own Cancel button, as the person presses it: it
		# answers "" and puts the question away (answering alone left it up
		# over the app, taking every key pressed after; undokeep5).
		var asking: NameQuestion = _bar.get("_ask_name")
		if asking != null and asking.dialog != null:
			asking.dialog.secondary_button().pressed.emit()
		for _n: int in 60:
			if not done.is_empty():
				break
			await process_frame
		await _frames(4)
		return "asked a name, cancelled (%s)" % [done]
	await _frames(4)
	return "saved" if bool(done[0]) else "not saved: " + str(_bar.call("status_text")).left(80)


func _select_ids(ids: Array) -> void:
	_builder.clear_selection()
	for brick_id: Variant in ids:
		_builder.selection[int(brick_id)] = true
	_builder.selection_changed.emit(_builder.selection.size())


func _same_ids(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for one: Variant in a:
		if not b.has(int(one)):
			return false
	return true


func _records() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append([brick.id, brick.part_id, brick.color_code, brick.transform.origin])
	return out


func _changed_ids(before: Array, after: Array) -> Array:
	var now: Dictionary = {}
	for one: Array in after:
		now[int(one[0])] = one
	var out: Array = []
	for one: Array in before:
		var id: int = int(one[0])
		if not now.has(id) or (now[id] as Array)[1] != one[1] or int((now[id] as Array)[2]) != int(one[2]) \
				or ((now[id] as Array)[3] as Vector3).distance_to(one[3] as Vector3) > 0.01:
			out.append(id)
	return out


func _snap() -> PackedStringArray:
	var out := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		var o: Vector3 = brick.transform.origin
		out.append("%s|%d|%.1f,%.1f,%.1f|%s" % [brick.part_id, brick.color_code, o.x, o.y, o.z,
			"scenery" if _store.scenery.has(brick.id) else "part"])
	out.sort()
	return out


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
	return "%d -> %d bytes; was \"%s\", now \"%s\"" % [a.length(), b.length(), gone.left(70), new.left(70)]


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
	print("ukrev2_probe: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	if _main != null:
		_main.queue_free()
		await process_frame
	quit(0 if _failures == 0 else 1)
