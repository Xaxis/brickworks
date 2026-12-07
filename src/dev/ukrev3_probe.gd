## ukrev3: the last review of undokeep3 (who laid a model is kept on each
## part, Brick.maker; made_with is the strongest of the file's MADE line, the
## makers standing and the makers a step still in the history took off).
## Runs the same on pre261 to compare (no Brick.maker there: made_with only).
##
##   godot --headless --path . --script src/dev/ukrev3_probe.gd -- --u3=lay,hand,old,f,twin,wait,restore,select
##
##   lay      each session tool that lays parts (edit_model, pattern_parts,
##            mirror_parts, replace_parts): every part it laid Claude's, the
##            model made with the assistant; the chat's undo, made and bytes back
##   hand     the person's own lays over Claude's parts (Duplicate, their
##            replace, their delete): theirs; Ctrl+Z back to the bytes
##   old      a model whose file says MADE (none, hand, brickify, assistant,
##            a word this build does not know): a hand brick, Save; a chat's
##            brick and its undo, Save: the line never drops what the file said
##   f        ukrev2's F1 (a chat's brickify undone), F2 (Ctrl+Y of a Brickify
##            under a call's step), F3 (the person's replace while their own
##            panel run is at work)
##   twin     a save's snapshot of the model (ModelStore._snapshot_store, what
##            a worker writes a 300-part model's text from) asked who made it
##            after the model changed: what it was when taken
##   wait     a session's call whose act waits a frame and then lays a part
##            (FlexTool._put, PaletteTool._placed): whose the part is, the
##            model's made, its MADE line and the chat's undo (undokeep4:
##            through the call, as a bare by_wait act keeps no step)
##   restore  a session's design, the autosave's text, the app quit and the
##            autosave restored: made, and after the person's delete
##   select   the person's selection after a chat's brickify; their C
##
## Every act of the person's is the app's own handler; a chat's calls go
## through the app's CommandSocket.
extends SceneTree

const CHAT := "probe-ukrev3-chat"

var _failures: int = 0
var _main: Node
var _socket: CommandSocket
var _next: int = 0
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _branch: bool = false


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
		for wanted: int in range(13660, 13670):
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
	Account.where = "user://probe_ukrev3_session.json"
	Account._clear()
	CollectionStore.where = "user://probe_ukrev3_collection.json"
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
	_branch = _world.has_method("made_count")
	print("tree: %s" % ("undokeep3" if _branch else "pre261"))
	Assistant.brickbench = false
	var parts := PackedStringArray(["lay", "hand", "old", "f", "twin", "wait", "restore", "select"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--u3="):
			parts = arg.trim_prefix("--u3=").split(",")
	if "twin" in parts:
		await _twin()
	if "wait" in parts:
		await _wait()
	if "lay" in parts:
		await _lays()
	if "hand" in parts:
		await _hands()
	if "old" in parts:
		await _olds()
	if "f" in parts:
		await _fs()
	if "restore" in parts:
		await _restores()
	if "select" in parts:
		await _selects()
	_quit()


# ---- a save's snapshot asked who made it after the model changed ---------------------------


func _twin() -> void:
	print("\nW1 a person's model of 320 parts, no history; a save's snapshot of it (the store a worker"
		+ " writes its text from); then a chat lays a part and the person deletes it; the snapshot asked again")
	await _bare()
	for n: int in 320:
		_world.add_brick("3005", 4, Transform3D(Basis(), Vector3((n % 20) * 40.0, (n / 20) * 24.0, 400.0)))
	_builder.forget_history()
	await _frames(4)
	var copies: Array = await _world.snapshot_paced(FramePace.light(), func() -> bool: return true)
	if copies.is_empty():
		_check("W1 a snapshot was taken", false)
		return
	var twin: ModelStore = _store._snapshot_store(copies[0], copies[1])
	var then: String = twin.made_with
	var chat_id: int = int(Builder.by(Builder.begin(CHAT), func() -> int:
		var id: int = _world.add_brick("3001", 1, Transform3D(Basis(), Vector3(-400, 0, -400)))
		_builder.record([{"undo": "remove", "brick": id}], "the chat's brick")
		return id))
	await _frames(2)
	_builder.remove_brick_id(chat_id)
	await _frames(2)
	var now: String = twin.made_with
	print("    MEASURE W1 the snapshot: made %s when taken, %s now; the live model %s, history %d" % [then, now,
		_store.made_with, _builder.history_depth()])
	_check("W1 the snapshot's made is what it was when taken (%s, now %s): it reads no live history" % [then,
		now], now == then)
	WorkerTasks.let_go(copies)


# ---- a session's act that waits and then lays ----------------------------------------------


func _wait() -> void:
	# undokeep4: a bare act under Builder.by_wait is in no call and keeps no step:
	# its code after a wait is nobody's by design (by_wait names only its first
	# stretch, so the person's edits while it waits stay theirs). Measured, not
	# checked. A1 and A2 run the act as a session's call is run (CommandSocket:
	# its mark, the act under by_wait, _one_step), the part after the wait laid
	# bare and kept in the call's own step, as FlexTool._put and
	# PaletteTool._placed laid theirs before undokeep4.
	print("\nA0 (measured) a bare act, in no call and keeping no step, lays a part after a frame")
	await _bare()
	var bare: Array = await Builder.by_wait(Builder.begin(CHAT), func() -> Variant:
		await process_frame
		return [_world.add_brick("3001", 2, Transform3D(Basis(), Vector3(400, 0, 400)))])
	print("    MEASURE A0 the part: %s" % _maker(int(bare[0])))
	print("\nA1 a session's call lays a part, waits a frame (as FlexTool._put waits on _fetch, PaletteTool._placed"
		+ " on _shapes_here), then lays another with no maker said and keeps it as its step")
	await _bare()
	var made: String = _store.made_with
	var ids: Array = await _waiting_call(true)
	print("    MEASURE A1 before the wait: %s; after it: %s; made %s" % [_maker(int(ids[0])),
		_maker(int(ids[1])), _store.made_with])
	if _branch:
		_check("A1 the part laid before the wait is Claude's (%s)" % _maker(int(ids[0])),
			_maker(int(ids[0])) == "assistant")
		_check("A1 the part laid after the wait is Claude's too (%s)" % _maker(int(ids[1])),
			_maker(int(ids[1])) == "assistant")
	print("\nA2 the same call laying only after its wait: who the model is made with; the chat's undo")
	await _bare()
	var text: String = _store.saved_text()
	var only: Array = await _waiting_call(false)
	print("    MEASURE A2 the part: %s; made %s (was %s); MADE lines %s" % [_maker(int(only[0])),
		_store.made_with, made, _made_lines(_store.saved_text())])
	_check("A2 a model with only Claude's part (laid after a wait) is made with the assistant (%s)"
		% _store.made_with, _store.made_with == "assistant")
	_check("A2 Save says it (%s)" % _made_lines(_store.saved_text()),
		_made_lines(_store.saved_text()).ends_with("MADE assistant"))
	if _branch:
		await _undo(true)
		_check("A2 the chat's undo: made %s (was %s), the bytes before (%s)" % [_store.made_with, made,
			_diff(text, _store.saved_text())], _store.made_with == made and _store.saved_text() == text)


## A session's call run as CommandSocket runs one (_before_change, _working,
## its act under Builder.by_wait, _one_step), whose act lays a part first when
## [param first], waits a frame, then lays one with no maker said and keeps it
## as the call's step (Builder.by on the record only). Returns the ids laid.
func _waiting_call(first: bool) -> Array:
	var before: Dictionary = _socket._before_change("edit_model", CHAT)
	_socket._working(before, true)
	var ids: Array = await Builder.by_wait(Builder.begin(CHAT), func() -> Variant:
		var by: Builder.Intent = Builder.carry()
		var out: Array = []
		if first:
			out.append(_world.add_brick("3001", 1, Transform3D(Basis(), Vector3(-400, 0, -400))))
		await process_frame
		var after: int = _world.add_brick("3001", 2, Transform3D(Basis(), Vector3(400, 0, 400)))
		Builder.by(by, _builder.record.bind([{"undo": "remove", "brick": after}], "laid after a wait"))
		out.append(after)
		return out)
	_socket._working(before, false)
	_socket._one_step("edit_model", before, Builder.begin(CHAT))
	await _frames(4)
	return ids


# ---- every session tool that lays parts ----------------------------------------------------


func _lays() -> void:
	await _session_lay("L1 edit_model add", "edit_model", func() -> Dictionary:
		return {"add": [{"part": "3001", "color": 1, "x": 10, "y": 0, "z": 10}], "picture": false})
	await _session_lay("L2 pattern_parts of the person's 3005", "pattern_parts", func() -> Dictionary:
		return {"bricks": [_own(0)], "columns": 3, "picture": false})
	await _session_lay("L3 mirror_parts copy of the person's 3005", "mirror_parts", func() -> Dictionary:
		return {"bricks": [_own(0)], "axis": "x", "copy": true, "across": -6, "picture": false})
	await _session_lay("L4 replace_parts 3005 for 3062b", "replace_parts", func() -> Dictionary:
		return {"find": {"part": "3005"}, "replace": {"part": "3062b"}})


var _owned: Array = []


func _own(n: int) -> int:
	return int(_owned[n]) if n < _owned.size() else 0


## A bare baseplate with the person's three parts (two 3005, a 3004), as one
## step of theirs; then [param tool] called by a chat with [param args].
func _session_lay(name: String, tool: String, args: Callable) -> void:
	print("\n" + name)
	await _bare()
	_owned = _lay_own(true)
	await _frames(2)
	var text: String = _store.saved_text()
	var made: String = _store.made_with
	var before: Dictionary = _ids()
	var said: String = await _say(tool, args.call())
	await _frames(8)
	var fresh: Array = _new_ids(before)
	var makers: Dictionary = {}
	for id: int in fresh:
		makers[_maker(id)] = int(makers.get(_maker(id), 0)) + 1
	print("    MEASURE %s: \"%s\"; %d new, makers %s, made %s -> %s" % [name.get_slice(" ", 0),
		said.left(400).replace("\n", " "), fresh.size(), makers, made, _store.made_with])
	_check("%s laid parts (%d)" % [name.get_slice(" ", 0), fresh.size()], fresh.size() > 0)
	if _branch:
		_check("%s every part the chat laid is Claude's (%s)" % [name.get_slice(" ", 0), makers],
			fresh.size() > 0 and makers.keys() == ["assistant"])
	_check("%s made with the assistant (%s)" % [name.get_slice(" ", 0), _store.made_with],
		_store.made_with == "assistant")
	await _undo(true)
	_check("%s the chat's undo: made %s (was %s), the bytes before (%s)" % [name.get_slice(" ", 0),
		_store.made_with, made, _diff(text, _store.saved_text())],
		_store.made_with == made and _store.saved_text() == text)


## [param standing]: each on the floor as a person's part stands, its
## underside on the ground (its origin is its top) and in the builder's
## lattice. Laid at y 0 by BrickWorld.add_brick alone they stood sunk in the
## baseplate and in no lattice, so L2's copies and L4's swaps were refused
## for no room, here and on pre261 alike (undokeep5). The other cases keep
## the parts they were measured on.
func _lay_own(standing: bool = false) -> Array:
	var ids: Array = []
	for one: Array in [["3005", 4, Vector3(0, 0, 0)], ["3005", 4, Vector3(200, 0, 0)],
			["3004", 14, Vector3(0, 0, 200)]]:
		var at := Transform3D(Basis(), one[2])
		if standing:
			at.origin.y = -_builder.library.mesh_for(str(one[0])).bounds.position.y
		ids.append(_world.add_brick(str(one[0]), int(one[1]), at))
		if standing:
			_builder.register(ids[-1], str(one[0]), at)
	var steps: Array = []
	for id: int in ids:
		steps.append({"undo": "remove", "brick": id})
	_builder.record(steps, "the person's three")
	return ids


# ---- the person's own lays over Claude's parts ---------------------------------------------


func _hands() -> void:
	print("\nH1 a chat lays two 3005; the person duplicates one (Ctrl+D), replaces the other with 3062b,"
		+ " deletes the chat's first; made, whose; Save; Ctrl+Z to the start")
	await _bare()
	_owned = _lay_own()
	await _frames(2)
	var text: String = _store.saved_text()
	var made: String = _store.made_with
	var before: Dictionary = _ids()
	await _say("edit_model", {"add": [{"part": "3005", "color": 1, "x": -10, "y": 0, "z": -10},
		{"part": "3005", "color": 1, "x": -14, "y": 0, "z": -10}], "picture": false})
	await _frames(4)
	var claude: Array = _new_ids(before)
	var depth: int = _builder.history_depth()
	if claude.size() != 2:
		_check("H1 the chat laid its two (%d)" % claude.size(), false)
		return
	var verbs: EditVerbs = _main.get("_verbs")
	_select_ids([claude[0]])
	before = _ids()
	verbs.duplicate_beside()
	await _frames(6)
	var copied: Array = _new_ids(before)
	_select_ids([claude[1]])
	before = _ids()
	_builder.replace_selection("3062b")
	await _frames(6)
	var swapped: Array = _new_ids(before)
	_select_ids([claude[0]])
	_builder.remove_selection()
	await _frames(4)
	var whose := PackedStringArray()
	for id: int in copied + swapped:
		whose.append("%d:%s" % [id, _maker(id)])
	print("    MEASURE H1 copied %s, swapped %s, whose %s; made %s; history %d -> %d" % [copied, swapped,
		whose, _store.made_with, depth, _builder.history_depth()])
	if _branch:
		var theirs: bool = not (copied + swapped).is_empty()
		for id: int in copied + swapped:
			theirs = theirs and _maker(id) == ""
		_check("H1 the parts the person laid are theirs (%s)" % whose, theirs)
	_check("H1 a step Undo can reach still holds Claude's parts: made with the assistant (%s)"
		% _store.made_with, _store.made_with == "assistant")
	for _n: int in 8:
		if _builder.history_depth() <= 1:
			break
		await _undo(false)
	print("    MEASURE H1 after the person's Ctrl+Z: history %d, made %s" % [_builder.history_depth(),
		_store.made_with])
	_check("H1 Ctrl+Z to their three: made %s (was %s), the bytes (%s)" % [_store.made_with, made,
		_diff(text, _store.saved_text())], _store.made_with == made and _store.saved_text() == text)


# ---- old files, with each MADE value -------------------------------------------------------


func _olds() -> void:
	await _open_text(_res("res://models/castle.ldr"), "castle")
	var plain: String = _store.saved_text()
	for way: String in ["", "hand", "brickify", "assistant", "robot"]:
		var text: String = plain
		if way in ModelStore.MADE_WAYS:
			text = ModelStore.with_share(plain, "", "", 0, {}, way)
		elif not way.is_empty():
			var lines: PackedStringArray = plain.split("\n")
			lines.insert(1, ModelStore.MADE_META + way)
			text = "\n".join(lines)
		var said: String = _made_lines(text)
		var tag: String = "O[%s]" % (way if not way.is_empty() else "none")
		print("\n%s castle whose file says \"%s\": a hand brick and Save; a chat's brick, its undo, Save" % [tag,
			said])
		await _open_text(text, "castle")
		var opened: String = _store.made_with
		var unedited: String = _store.saved_text()
		_check("%s opened and unedited: its MADE lines as the file (%s)" % [tag, _made_lines(unedited)],
			_made_lines(unedited) == said)
		_hand_brick(Vector3(600, 0, 600))
		await _frames(4)
		var edited: String = _store.saved_text()
		print("    MEASURE %s opened as %s; after a hand brick made %s, writes \"%s\"" % [tag, opened,
			_store.made_with, _made_lines(edited)])
		_check("%s a hand brick: the MADE lines as the file said (%s)" % [tag, _made_lines(edited)],
			_made_lines(edited) == said)
		await _say("edit_model", {"add": [{"part": "3001", "color": 1, "x": -30, "y": 0, "z": -30}],
			"picture": false})
		await _frames(4)
		var chat_said: String = _made_lines(_store.saved_text())
		_check("%s a chat's brick: made with the assistant (%s, \"%s\")" % [tag, _store.made_with, chat_said],
			_store.made_with == "assistant")
		await _undo(true)
		_check("%s the chat's undo: made %s (opened as %s), the bytes with the hand brick (%s)" % [tag,
			_store.made_with, opened, _diff(edited, _store.saved_text())],
			_store.made_with == opened and _store.saved_text() == edited)
	print("\nO2 castle whose file says MADE brickify: the person selects every part and deletes it; Save")
	await _open_text(ModelStore.with_share(plain, "", "", 0, {}, "brickify"), "castle")
	_select_ids(_part_ids())
	_builder.remove_selection()
	await _frames(4)
	_hand_brick(Vector3(0, 0, 0))
	await _frames(4)
	_check("O2 every part deleted, one laid by hand: still made with Brickify (%s, \"%s\")" % [
		_store.made_with, _made_lines(_store.saved_text())], _store.made_with == "brickify"
		and _made_lines(_store.saved_text()) == ModelStore.MADE_META + "brickify")


# ---- ukrev2's F1, F2, F3 -------------------------------------------------------------------


func _fs() -> void:
	print("\nF1 (ukrev2) the castle, made as opened; a chat's brickify of the bunny; the chat's undo")
	await _open_text(_res("res://models/castle.ldr"), "castle")
	_main.set("_sample_untouched", false)
	var text: String = _store.saved_text()
	var made: String = _store.made_with
	print("    " + await _brickify(_bunny(), 8, true))
	await _settle()
	print("    MEASURE F1 brickified: made %s, newest \"%s\"" % [_store.made_with,
		str(_builder.last_step().get("words", "?")).left(60)])
	_check("F1 a chat's brickify: made with the assistant (%s)" % _store.made_with,
		_store.made_with == "assistant")
	await _undo(true)
	_check("F1 the chat's undo: made %s (opened as \"%s\"), Save's bytes as opened (%s)" % [_store.made_with,
		made, _diff(text, _store.saved_text())], _store.made_with == made and _store.saved_text() == text
		and not _store.saved_text().contains("MADE brickify"))

	print("\nF2 (ukrev2) a chat's call keeps its step; the person's Brickify and Ctrl+Z; the call ends; Ctrl+Y")
	await _bare()
	var text0: String = _store.saved_text()
	var before: Dictionary = _socket._before_change("edit_model", CHAT)
	Builder.by(Builder.begin(CHAT), func() -> void:
		var id: int = _world.add_brick("3001", 1, Transform3D(Basis(), Vector3(-400, 0, -400)))
		_builder.record([{"undo": "remove", "brick": id}], "the chat's brick"))
	print("    " + await _brickify(_fox(), 8, false))
	await _frames(8)
	await _undo(false)
	_socket._one_step("edit_model", before, Builder.begin(CHAT))
	await _frames(4)
	_check("F2 the call ended: made with the assistant (%s)" % _store.made_with, _store.made_with == "assistant")
	if not (_builder.get("_redo") as Array).is_empty():
		await _redo(false)
		_check("F2 Ctrl+Y of the Brickify, the chat's brick standing: made %s, Save says \"%s\"" % [
			_store.made_with, _made_lines(_store.saved_text())], _store.made_with == "assistant"
			and _made_lines(_store.saved_text()) == ModelStore.MADE_META + "assistant")
		await _undo(false)
	else:
		print("    (no Redo left: the call's end cleared it)")
	await _undo(false)
	_check("F2 back to the start: made %s, Save's bytes (%s)" % [_store.made_with, _diff(text0,
		_store.saved_text())], _store.made_with == "hand" and _store.saved_text() == text0)

	print("\nF3 (ukrev2) the person's panel run at work (its first request held), nothing laid; the person"
		+ " replaces their own 3005 with 3062b; Save; the run ends")
	await _bare()
	_owned = _lay_own()
	await _frames(2)
	var assistant: Assistant = _main.get("_assistant")
	var chat: ChatPanel = _main.get("_chat")
	assistant.forget_built()
	assistant.forget_conversation()
	var api := _Api.new()
	root.add_child(api)
	assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % api.port
	assistant.stream_replies = false
	OwnKey._this_visit = "sk-ant-probe-ukrev3-0000000000000000000000000000000000"
	var ended: Array = []
	var done: Callable = func(ok: bool, _summary: String) -> void: ended.append(ok)
	assistant.finished.connect(done)
	api.hold_from = 0
	api.held = true
	chat._input.text = "a short red wall"
	chat._sketch_first.button_pressed = false
	chat._on_send()
	var until: int = Time.get_ticks_msec() + 120000
	while api.waiting == 0 and ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	_select_ids([_own(0)])
	_builder.replace_selection("3062b")
	await _frames(6)
	print("    MEASURE F3 the run %s, held %d; made %s; Save writes \"%s\"" % ["ended" if not ended.is_empty()
		else "at work", api.waiting, _store.made_with, _made_lines(_store.saved_text())])
	_check("F3 the person's own replace while their panel run is at work: made hand (%s)" % _store.made_with,
		_store.made_with == "hand" and _made_lines(_store.saved_text()) == ModelStore.MADE_META + "hand")
	api.held = false
	until = Time.get_ticks_msec() + 120000
	while ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)
	assistant.finished.disconnect(done)
	_check("F3 the run ended with nothing laid: made hand (%s)" % _store.made_with, _store.made_with == "hand")
	api.queue_free()


# ---- quit and restore ----------------------------------------------------------------------


func _restores() -> void:
	print("\nR1 a chat's design on the person's three; the autosave's text; the app quits; the autosave"
		+ " restored; the person deletes the chat's parts; Save")
	await _bare()
	_owned = _lay_own()
	await _say("edit_model", {"add": [{"part": "3001", "color": 1, "x": -10, "y": 0, "z": -10}],
		"picture": false})
	await _frames(4)
	var text: String = _store.saved_text()
	var said: String = _made_lines(text)
	_main.call("clear_model")
	await _frames(4)
	_builder.forget_history()
	var out: FileAccess = FileAccess.open(ModelStore.autosave(), FileAccess.WRITE)
	out.store_string(text)
	out.close()
	var back: int = _store.restore()
	await _frames(30)
	print("    MEASURE R1 restored %d parts; made %s; the text said \"%s\"" % [back, _store.made_with, said])
	_check("R1 restored: made with the assistant, as its text said (%s)" % _store.made_with,
		_store.made_with == "assistant")
	var claude: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and brick.part_id == "3001":
			claude.append(brick.id)
	_select_ids(claude)
	_builder.remove_selection()
	await _frames(4)
	_builder.forget_history()
	_check("R1 the chat's parts deleted and the history gone: still made with the assistant (%s, \"%s\")"
		% [_store.made_with, _made_lines(_store.saved_text())], _store.made_with == "assistant")


# ---- the selection after a chat's brickify -------------------------------------------------


func _selects() -> void:
	print("\nS1 the person selects two of their three; a chat's brickify of the bunny; their C")
	await _bare()
	_owned = _lay_own()
	await _frames(2)
	_select_ids([_own(0), _own(2)])
	var colours: Dictionary = {}
	for id: int in _owned:
		colours[id] = _world.get_brick(id).color_code
	print("    " + await _brickify(_bunny(), 8, true))
	await _settle()
	print("    MEASURE S1 selected %s after the chat's brickify" % [_builder.selection.keys()])
	_check("S1 the person's selection is theirs", _same_ids(_builder.selection.keys(), [_own(0), _own(2)]))
	_builder.held_color = 2
	_key(KEY_C)
	await _frames(6)
	var painted: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and brick.color_code == 2:
			painted.append(brick.id)
	print("    MEASURE S1 their C painted %d: %s" % [painted.size(), painted.slice(0, 6)])
	_check("S1 their C painted their two and nothing of the build", _same_ids(painted, [_own(0), _own(2)]))


# ---- helpers -------------------------------------------------------------------------------


func _maker(id: int) -> String:
	var brick: BrickWorld.Brick = _world.get_brick(id)
	if brick == null:
		return "(gone)"
	return str(brick.get("maker")) if _branch else "?"


func _ids() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		out[brick.id] = true
	return out


func _new_ids(before: Dictionary) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not before.has(brick.id) and not _store.scenery.has(brick.id):
			out.append(brick.id)
	return out


func _part_ids() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append(brick.id)
	return out


func _hand_brick(at: Vector3) -> void:
	_builder.held_part = "3001"
	_builder.held_color = 1
	_builder.update_preview(at, Vector3.DOWN)
	_builder.place()


func _made_lines(text: String) -> String:
	var out := PackedStringArray()
	for line: String in text.split("\n"):
		if line.contains("!BRICKWORKS MADE"):
			out.append(line.strip_edges())
	return " | ".join(out)


func _bare() -> void:
	await _say("clear_model", {})
	await _frames(4)
	_builder.forget_history()
	_main.set("_sample_untouched", false)
	_store.made_with = "hand"


func _fox() -> String:
	return ProjectSettings.globalize_path("res://tests/fixtures/brickify/fox.obj")


func _bunny() -> String:
	return ProjectSettings.globalize_path("res://tests/fixtures/brickify/bunny.obj")


func _res(path: String) -> String:
	return FileAccess.get_file_as_string(path)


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


func _settle() -> void:
	var depth: int = -1
	for _n: int in 600:
		await process_frame
		if _builder.history_depth() == depth:
			break
		depth = _builder.history_depth()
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
	print("ukrev3_probe: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	if _main != null:
		_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
