## ukrev: an independent review of undokeep (Brickify's undo step holds its
## floor, who laid it and the name it gave; a chat's replace leaves the
## person's selection theirs). Runs the same on pre261 to compare.
##
##   godot --headless --path . --script src/dev/ukrev_probe.gd -- --ur=bytes,save,chat,made,select,sibs,open
##
##   bytes   the person's Brickify of the fox on the castle; a chat's of the
##           Smithsonian's Hayes on the car; a chat's of the bunny on a bare
##           baseplate; the person's of the fox on 10013 (a sub-model used
##           three times) while they edit inside one: one Undo, Save's bytes
##           as before; Redo, the build's; Undo again, as before
##   save    Save between the steps: the castle opened, Brickify, Save,
##           Undo, Save (the file as it was), Redo, Save (as Brickify left it);
##           a bare baseplate: Brickify, Save, Undo, Save, Redo, Save
##   chat    a chat's edit between: the person's Brickify then the chat's
##           edit_model, the chat's undo then the person's; a chat's brickify
##           then the person's brick, the person's Undo then the chat's; the
##           person's Brickify then a chat's on top, two Undos
##   made    a model whose file says made with Brickify: a hand brick undone,
##           a chat's add undone; Undo past an open of it; a step that puts a
##           part back with no maker (as every step before undokeep3)
##   select  the person's selection after a chat's replace_parts (holding 2
##           of the swapped, none, all), where=selection, a sub-model's copies,
##           a part held unseen, a chat's design; then C, Delete, Move, Copy
##   sibs    CommandSocket._laid on a Brickify model, BestOfTwo._put_down, the
##           panel's own design (a stand-in for the Messages API): Undo puts
##           who laid it back
##   open    ten models opened and saved unedited: the file byte for byte
##
## Every act of the person's is the app's own handler (a real key through
## Input, the bar's Save); a chat's calls go through the app's CommandSocket.
extends SceneTree

const CHAT := "probe-ukrev-chat"
const SPACE := 40.0
const SMITHSONIAN := "/mnt/Projects/brickworks/bench/data/brickify/models/smithsonian-1/rutherford-b-150k-4096.glb"
const SUB := "res://vendor/omr/files/10013-1.mpd"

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
	var asked: int = 0
	var port: int = 0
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
		for held: Array in _peers.duplicate():
			var peer: StreamPeerTCP = held[0]
			peer.poll()
			if peer.get_available_bytes() > 0:
				held[1] = (held[1] as PackedByteArray) \
					+ (peer.get_data(peer.get_available_bytes())[1] as PackedByteArray)
			var got: PackedByteArray = held[1]
			var text: String = got.get_string_from_utf8()
			var cut: int = text.find("\r\n\r\n")
			if cut < 0:
				continue
			var length: RegExMatch = RegEx.create_from_string("(?i)content-length: *(\\d+)") \
				.search(text.left(cut))
			if length != null and got.size() < cut + 4 + int(length.get_string(1)):
				continue
			asked += 1
			var reply: Dictionary = replies.pop_front() if not replies.is_empty() \
				else {"content": [{"type": "text", "text": "Done."}], "stop_reason": "end_turn"}
			var bytes: PackedByteArray = JSON.stringify(reply).to_utf8_buffer()
			peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n"
				+ "Content-Length: %d\r\nConnection: close\r\n\r\n" % bytes.size()).to_utf8_buffer())
			peer.put_data(bytes)
			peer.disconnect_from_host()
			_peers.erase(held)

	func _exit_tree() -> void:
		_server.stop()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveTo.native = false
	Account.where = "user://probe_ukrev_session.json"
	Account._clear()
	CollectionStore.where = "user://probe_ukrev_collection.json"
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
	# undokeep and undokeep2 said it by ModelStore.laid_in; undokeep3 by who
	# laid each part.
	_branch = _world.has_method("made_count")
	print("tree: %s" % ("undokeep3" if _branch else "pre261"))
	Assistant.brickbench = false
	var parts: PackedStringArray = PackedStringArray(["bytes", "save", "chat", "made", "select", "sibs", "open"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--ur="):
			parts = arg.trim_prefix("--ur=").split(",")
	if "bytes" in parts:
		await _bytes()
	if "save" in parts:
		await _saves()
	if "chat" in parts:
		await _chats()
	if "made" in parts:
		await _mades()
	if "select" in parts:
		await _selects()
	if "sibs" in parts:
		await _siblings()
	if "open" in parts:
		await _opens()
	_quit()


# ---- bytes ---------------------------------------------------------------------------------


func _bytes() -> void:
	await _open_text(_res("res://models/castle.ldr"), "castle")
	await _round_trip("R1 the castle, the person's Brickify of the fox", _fox(), 12, false)
	await _open_text(_res("res://models/car.ldr"), "car")
	if FileAccess.file_exists(SMITHSONIAN):
		await _round_trip("R2 the car, a chat's brickify of the Smithsonian's Hayes", SMITHSONIAN, 14, true)
	else:
		_check("R2 the Smithsonian's mesh is at %s" % SMITHSONIAN, false)
	await _say("clear_model", {})
	await _frames(4)
	_builder.forget_history()
	await _round_trip("R3 a bare baseplate, a chat's brickify of the bunny (named for it)", _bunny(), 10, true)
	await _open_path(SUB)
	var shell: Object = _main.get("_shell")
	var assemblies: Assemblies = shell.get("assemblies") if shell != null else null
	var inside: String = ""
	for brick: BrickWorld.Brick in _world.bricks():
		var path: String = Assemblies.path_of(brick)
		if path.contains("log"):
			inside = path
			break
	if assemblies != null and not inside.is_empty():
		assemblies.enter(inside)
		print("    editing inside %s" % inside)
	await _round_trip("R4 10013 (a log used three times), the person's Brickify of the fox while inside a log",
		_fox(), 10, false)
	if assemblies != null:
		assemblies.leave_to("")


## Brickify [param mesh], one Undo, Redo, Undo: the bytes, who made it, the
## floor and the name each time.
func _round_trip(what: String, mesh: String, studs: int, chat: bool) -> void:
	var tag: String = what.get_slice(" ", 0)
	print("\n" + what)
	var floor: FloorLayer = _main.get("_floor")
	var text: String = _store.saved_text()
	var made: String = _store.made_with
	var title: String = _store.title
	var ground: Array = floor.held()
	var depth: int = _builder.history_depth()
	var count: int = _world.brick_count()
	print("    " + await _brickify(mesh, studs, chat))
	await _frames(8)
	var built: String = _store.saved_text()
	var built_made: String = _store.made_with
	var built_title: String = _store.title
	print("    MEASURE %s laid %d; made %s -> %s; title \"%s\" -> \"%s\"; history %d -> %d" % [tag,
		_world.brick_count() - count, made, _store.made_with, title, _store.title, depth,
		_builder.history_depth()])
	_check("%s it laid parts as one step" % tag, _world.brick_count() > count
		and _builder.history_depth() == depth + 1)
	await _undo(chat)
	_check("%s undone: Save's bytes as before (%s)" % [tag, _diff(text, _store.saved_text())],
		_store.saved_text() == text)
	_check("%s undone: made %s, title \"%s\", floor %s" % [tag, _store.made_with, _store.title,
		"the same" if floor.held() == ground else "changed"], _store.made_with == made
		and _store.title == title and floor.held() == ground)
	await _redo(chat)
	_check("%s redone: the build's bytes (%s)" % [tag, _diff(built, _store.saved_text())],
		_store.saved_text() == built)
	_check("%s redone: made %s, title \"%s\"" % [tag, _store.made_with, _store.title],
		_store.made_with == built_made and _store.title == built_title)
	await _undo(chat)
	_check("%s undone again: the bytes before (%s)" % [tag, _diff(text, _store.saved_text())],
		_store.saved_text() == text)


# ---- save between --------------------------------------------------------------------------


func _saves() -> void:
	print("\nV1 the castle saved, Brickify, Save, Undo, Save, Redo, Save")
	await _open_text(_res("res://models/castle.ldr"), "castle")
	_bar.set("on_disk", "")
	_name_as("ukrev castle")
	var path: String = ModelStore.saved_path("ukrev castle")
	var said: String = await _save()
	var first: String = _file(path)
	print("    saved %s: %s, %d bytes" % [path, said, first.length()])
	print("    " + await _brickify(_fox(), 12, false))
	await _frames(8)
	said = await _save()
	var built: String = _file(path)
	_check("V1 Save after Brickify wrote the build (%s; %d -> %d bytes)" % [said, first.length(),
		built.length()], built.length() > first.length())
	await _undo(false)
	said = await _save()
	_check("V1 Undo, Save: the file as it was (%s; %s)" % [said, _diff(first, _file(path))],
		_file(path) == first)
	await _redo(false)
	said = await _save()
	_check("V1 Redo, Save: the file as Brickify left it (%s; %s)" % [said, _diff(built, _file(path))],
		_file(path) == built)

	print("\nV2 a bare baseplate: Brickify (named for it), Save, Undo, Save, Redo, Save")
	await _say("clear_model", {})
	await _frames(4)
	_builder.forget_history()
	print("    " + await _brickify(_bunny(), 9, false))
	await _frames(8)
	var title: String = _store.title
	var name: String = _bar.model_name()
	said = await _save()
	var at: String = ModelStore.saved_path(name)
	var saved: String = _file(at)
	print("    named \"%s\" (bar \"%s\"), saved %s: %s, %d bytes" % [title, name, at, said, saved.length()])
	await _undo(false)
	print("    MEASURE V2 undone: title \"%s\", bar \"%s\", %d parts, on_disk \"%s\"" % [_store.title,
		_bar.model_name(), _world.brick_count() - _store.scenery.size(), str(_bar.get("on_disk"))])
	said = await _save()
	_check("V2 Undo, Save (%s): %s's file is not written over (%s)" % [said, name,
		_diff(saved, _file(at))], _file(at) == saved)
	await _redo(false)
	_check("V2 Redo: named \"%s\" again (bar \"%s\")" % [_store.title, _bar.model_name()],
		_store.title == title)
	said = await _save()
	_check("V2 Redo, Save (%s): the file as first saved (%s)" % [said, _diff(saved, _file(at))],
		_file(at) == saved)


## The bar's name field set as the person types it.
func _name_as(name: String) -> void:
	var field: LineEdit = _bar.get("_name")
	field.text = name
	field.text_changed.emit(name)


## The person's Save (ModelBar._on_save), bounded: a question it asks (a name
## for an Untitled model, a name a saved model has) is cancelled after 300
## frames, as Cancel answers it. What happened, in words.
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
		# answers "" and puts the question away. Answering alone left it up
		# over the app, and from V2 on every key the probe pressed went to it
		# (undokeep5: "0 red", "[] gone", Ctrl+Z doing nothing, here and on
		# pre261 alike).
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


# ---- a chat's edit between -----------------------------------------------------------------


func _chats() -> void:
	print("\nC1 castle: the person's Brickify, a chat's edit_model add; the chat's undo, then the person's")
	await _open_text(_res("res://models/castle.ldr"), "castle")
	var text: String = _store.saved_text()
	var made: String = _store.made_with
	print("    " + await _brickify(_fox(), 10, false))
	await _frames(8)
	var built: String = _store.saved_text()
	var built_made: String = _store.made_with
	print("    SAID: " + (await _say("edit_model", {"add": [{"part": "3001", "color": 1, "x": 400,
		"y": 0, "z": 400}]})).left(120).replace("\n", " "))
	await _frames(8)
	print("    MEASURE C1 made %s -> %s -> %s" % [made, built_made, _store.made_with])
	print("    the chat's undo: " + (await _say("undo", {})).left(100).replace("\n", " "))
	await _frames(8)
	_check("C1 the chat's undo: the bytes as Brickify left them (%s), made %s" % [_diff(built,
		_store.saved_text()), _store.made_with], _store.saved_text() == built and _store.made_with == built_made)
	await _undo(false)
	_check("C1 the person's Ctrl+Z: the bytes before (%s), made %s" % [_diff(text, _store.saved_text()),
		_store.made_with], _store.saved_text() == text and _store.made_with == made)

	print("\nC2 castle: a chat's brickify, the person's brick; the person's Ctrl+Z, then the chat's undo")
	await _open_text(_res("res://models/castle.ldr"), "castle")
	text = _store.saved_text()
	made = _store.made_with
	print("    " + await _brickify(_bunny(), 9, true))
	await _frames(8)
	built = _store.saved_text()
	built_made = _store.made_with
	_place_by_hand(Vector3(-400.0, 400.0, -400.0))
	await _frames(4)
	print("    MEASURE C2 made %s -> %s -> %s; newest by \"%s\"" % [made, built_made, _store.made_with,
		Builder.whose(_builder.last_step())])
	var said: String = await _say("undo", {})
	await _frames(5)
	_check("C2 the chat's undo refuses the person's brick (%s)" % said.left(70).replace("\n", " "),
		not said.begins_with("Undid"))
	_key(KEY_Z, true)
	await _frames(8)
	_check("C2 the person's Ctrl+Z: the bytes as the chat's brickify left them (%s)" % _diff(built,
		_store.saved_text()), _store.saved_text() == built)
	print("    the chat's undo: " + (await _say("undo", {})).left(100).replace("\n", " "))
	await _settle()
	_check("C2 the chat's undo: the bytes before (%s), made %s" % [_diff(text, _store.saved_text()),
		_store.made_with], _store.saved_text() == text and _store.made_with == made)

	print("\nC3 castle: the person's Brickify, a chat's brickify on top; two Ctrl+Z")
	await _open_text(_res("res://models/castle.ldr"), "castle")
	text = _store.saved_text()
	made = _store.made_with
	print("    " + await _brickify(_fox(), 8, false))
	await _frames(8)
	var after_one: String = _store.saved_text()
	var made_one: String = _store.made_with
	print("    " + await _brickify(_bunny(), 8, true))
	await _frames(8)
	print("    MEASURE C3 made %s -> %s -> %s" % [made, made_one, _store.made_with])
	await _undo(false)
	_check("C3 the first Ctrl+Z: the person's Brickify alone (%s), made %s" % [_diff(after_one,
		_store.saved_text()), _store.made_with], _store.saved_text() == after_one and _store.made_with == made_one)
	await _undo(false)
	_check("C3 the second: the bytes before (%s), made %s" % [_diff(text, _store.saved_text()),
		_store.made_with], _store.saved_text() == text and _store.made_with == made)


# ---- the made kind -------------------------------------------------------------------------


func _mades() -> void:
	print("\nM0 a model whose file says made with Brickify")
	await _open_text(_res("res://models/castle.ldr"), "castle")
	var plain: String = _store.saved_text()
	await _brickify(_fox(), 8, false)
	await _frames(8)
	var brickified: String = _store.saved_text()
	_check("M0 the castle with the fox says MADE brickify", brickified.contains("MADE brickify"))
	await _open_text(brickified, "castle")
	var text: String = _store.saved_text()
	print("    opened: made %s, %d bytes" % [_store.made_with, text.length()])

	print("\nM1 a hand brick (a step with no made entry), Ctrl+Z")
	_place_by_hand(Vector3(-400.0, 400.0, -400.0))
	await _frames(4)
	_check("M1 placed: made %s" % _store.made_with, _store.made_with == "brickify")
	_key(KEY_Z, true)
	await _frames(8)
	_check("M1 undone: made %s and the bytes as opened (%s)" % [_store.made_with, _diff(text,
		_store.saved_text())], _store.made_with == "brickify" and _store.saved_text() == text)

	print("\nM2 a chat's edit_model add, the person's Ctrl+Z")
	print("    SAID: " + (await _say("edit_model", {"add": [{"part": "3001", "color": 1, "x": 400,
		"y": 0, "z": 400}]})).left(100).replace("\n", " "))
	await _frames(8)
	print("    MEASURE M2 made %s" % _store.made_with)
	_key(KEY_Z, true)
	await _frames(8)
	_check("M2 undone: made %s and the bytes as opened (%s)" % [_store.made_with, _diff(text,
		_store.saved_text())], _store.made_with == "brickify" and _store.saved_text() == text)

	print("\nM3 Undo past an open: the plain castle open, the brickified one opened over it, a chat's add, Ctrl+Z x2")
	# A person's window keeps the model an open replaces, so Undo can put it
	# back (ModelStore._set_aside). A probe's has keeps off (Main, since
	# 5d8998216), so nothing was set aside and the second Ctrl+Z had nothing
	# to undo: on here, as a person's session has it.
	var kept_before: bool = _store.keeps
	_store.keeps = true
	await _open_path_text(plain, "ukrev_m3_plain.ldr")
	var first: String = _store.saved_text()
	var first_made: String = _store.made_with
	await _open_path_text(text, "ukrev_m3_made.ldr", false)
	var second: String = _store.saved_text()
	print("    opened over it: made %s; reopen says \"%s\"" % [_store.made_with, _store.reopen_words()])
	await _say("edit_model", {"add": [{"part": "3001", "color": 1, "x": 400, "y": 0, "z": 400}]})
	await _frames(8)
	_key(KEY_Z, true)
	await _frames(8)
	_check("M3 the first Ctrl+Z: the opened bytes (%s), made %s" % [_diff(second, _store.saved_text()),
		_store.made_with], _store.saved_text() == second and _store.made_with == "brickify")
	_key(KEY_Z, true)
	for _n: int in 600:
		await process_frame
		if _store.title != "" and _store.saved_text() == first:
			break
	await _frames(20)
	_check("M3 the second: the plain castle back (%s), made %s (was %s)" % [_diff(first,
		_store.saved_text()), _store.made_with, first_made], _store.saved_text() == first
		and _store.made_with == first_made)
	_key(KEY_Y, true)
	for _n: int in 600:
		await process_frame
		if _store.made_with == "brickify":
			break
	await _frames(20)
	_check("M3 Ctrl+Y: the brickified castle again (%s), made %s" % [_diff(second, _store.saved_text()),
		_store.made_with], _store.saved_text() == second and _store.made_with == "brickify")
	_store.keeps = kept_before

	# undokeep3: no "made" step any more; who laid a part is on the part
	# (BrickWorld.Brick.maker) and in the "add" entry that puts it back. A
	# step kept with no maker (as every step before undokeep3) puts its part
	# back as nobody's, and the model says what it was opened as.
	print("\nM4 a step that puts a part back with no maker (as before undokeep3)")
	await _open_text(_res("res://models/castle.ldr"), "castle")
	text = _store.saved_text()
	var opened_as: String = _store.made_with
	var at := Transform3D(Basis(), Vector3(400, 0, -400))
	var id: int = (_world.call("add_brick", "3001", 2, at, 0, "assistant") if _branch
		else _world.add_brick("3001", 2, at))
	if _branch:
		_check("M4 a part Claude laid, outside every step: made assistant (%s, opened as \"%s\")"
			% [_store.made_with, opened_as], _store.made_with == "assistant")
	var gone: BrickWorld.Brick = _world.get_brick(id)
	var old: Dictionary = {"undo": "add", "part": gone.part_id, "color": gone.color_code,
		"transform": gone.transform, "group": gone.group, "unit": gone.unit, "step": gone.step, "was": id}
	_world.remove_brick(id)
	_builder.record([old], "an old step")
	if _branch:
		_check("M4 taken off by a step that names no maker: made as opened (%s, \"%s\")" % [
			_store.made_with, opened_as], _store.made_with == opened_as)
	_key(KEY_Z, true)
	await _frames(8)
	var back: BrickWorld.Brick = _world.get_brick(id)
	print("    MEASURE M4 the old step undone: part back %s, made %s" % [back != null, _store.made_with])
	if _branch:
		_check("M4 undone: the part back as nobody's, made as opened (%s)" % _store.made_with,
			back != null and str(back.get("maker")) == "" and _store.made_with == opened_as)


# ---- the person's selection ----------------------------------------------------------------


func _selects() -> void:
	# A 10 x 10 grid: 3005 at even x, 3004 at odd x... 3005 at every third.
	await _replace_case("S1 the person's 5 hold 2 of the parts swapped", [0, 1, 2, 3, 4], "C")
	await _replace_case("S2 the person's 5 hold none of the parts swapped", [1, 2, 4, 5, 7], "Delete")
	await _replace_case("S3 the person's selection is every part swapped", [], "Move")
	await _replace_case("S4 the person's 5 hold 2, then Copy and Paste", [0, 1, 2, 3, 4], "Copy")
	await _replace_case("S5 where=selection: the chat swaps the person's own 5", [0, 1, 2, 3, 4], "C", "selection")
	await _held_unseen()
	await _grid_keeps_held()
	await _copies()
	await _design_keeps()


## A row of 12 bricks: every third (0, 3, 6, 9) a 3005, the rest 3004. The
## person selects [param picks] (all the 3005s when empty); a chat swaps
## every 3005 for a 3062b; then the person's [param verb].
func _replace_case(what: String, picks: Array, verb: String, where: String = "all") -> void:
	var tag: String = what.get_slice(" ", 0)
	print("\n" + what + ", then " + verb)
	await _say("clear_model", {})
	await _frames(2)
	_builder.forget_history()
	_builder.clear_selection()
	var ids: Array = []
	for n: int in 12:
		ids.append(_standing("3005" if n % 3 == 0 else "3004", 1, n * SPACE * 2.0, 0))
	var steps: Array = []
	for brick_id: int in ids:
		steps.append({"undo": "remove", "brick": brick_id})
	_builder.record(steps, "laid 12")
	await _frames(2)
	var chosen: Array = []
	if picks.is_empty():
		for n: int in [0, 3, 6, 9]:
			chosen.append(ids[n])
	else:
		for n: int in picks:
			chosen.append(ids[n])
	var places: Array = []
	for brick_id: int in chosen:
		places.append(_world.get_brick(brick_id).transform.origin)
	_select_ids(chosen)
	var was: PackedStringArray = _snap()
	var said: String = await _say("replace_parts", {"find": {"part": "3005"}, "replace": {"part": "3062b"},
		"where": where})
	await _frames(5)
	print("    SAID: " + said.left(140).replace("\n", " "))
	var standing: Array = []
	for at: Variant in places:
		var near: BrickWorld.Brick = _nearest(at as Vector3)
		if near != null:
			standing.append(near.id)
	var swapped: int = 0
	for brick_id: Variant in standing:
		if not chosen.has(brick_id):
			swapped += 1
	print("    MEASURE %s of the person's %d, %d swapped; selected %s; standing there %s" % [tag, chosen.size(),
		swapped, _builder.selection.keys(), standing])
	_check("%s the selection is the person's, each the part now in its place" % tag,
		standing.size() == chosen.size() and _same_ids(_builder.selection.keys(), standing))
	var before: Array = _records()
	match verb:
		"C":
			_key(KEY_C)
		"Delete":
			_key(KEY_DELETE)
		"Move":
			_main.call("_nudge_by", Vector3i(0, 0, 1))
		"Copy":
			Carry.clipboard = []
			_key(KEY_C, true)
	await _frames(12)
	var after: Array = _records()
	var changed: Array = _changed_ids(before, after)
	var expect: Array = standing.duplicate()
	match verb:
		"C":
			var red: Array = []
			for brick: BrickWorld.Brick in _world.bricks():
				if brick.color_code == 4:
					red.append(brick.id)
			_check("%s their C paints exactly their %d (%d red)" % [tag, standing.size(), red.size()],
				_same_ids(red, standing))
		"Delete":
			_check("%s their Delete takes exactly their %d (%s gone)" % [tag, standing.size(), changed],
				_same_ids(changed, expect))
		"Move":
			_check("%s their move moves exactly their %d (%s moved)" % [tag, standing.size(), changed],
				_same_ids(changed, expect))
		"Copy":
			var took: Dictionary = {}
			for one: Variant in Carry.clipboard:
				var at: Vector3 = Vector3.INF
				if one is Dictionary and (one as Dictionary).has("at"):
					at = ((one as Dictionary)["at"] as Transform3D).origin
				took[str(at.snapped(Vector3.ONE))] = true
			var theirs: Dictionary = {}
			for brick_id: Variant in standing:
				theirs[str(_world.get_brick(int(brick_id)).transform.origin.snapped(Vector3.ONE))] = true
			print("    MEASURE %s Copy took %d (%s), the person holds %d (%s)" % [tag, Carry.clipboard.size(),
				took.keys(), standing.size(), theirs.keys()])
			_check("%s their Copy takes exactly their %d (%d)" % [tag, standing.size(),
				Carry.clipboard.size()], Carry.clipboard.size() == standing.size())
	_key(KEY_Z, true)
	await _frames(8)
	var refused: String = await _say("undo", {})
	await _frames(8)
	print("    undo: " + refused.left(80).replace("\n", " "))
	_check("%s the person's Ctrl+Z and the chat's undo put the model back" % tag, _snap() == was)


## The person's selection holds a part on show and one of a later step held
## with it (Builder._let_go); a chat swaps both. Both still the person's.
func _held_unseen() -> void:
	print("\nS6 a part held unseen with the selection (a later step), a chat swaps it and a selected one")
	await _say("clear_model", {})
	await _frames(2)
	_builder.forget_history()
	var shown: int = _standing("3005", 1, 0, 0)
	var later: int = _standing("3005", 1, 200, 0)
	var other: int = _standing("3004", 1, 400, 0)
	var shown_at: Vector3 = _world.get_brick(shown).transform.origin
	var later_at: Vector3 = _world.get_brick(later).transform.origin
	_builder.record([{"undo": "remove", "brick": shown}, {"undo": "remove", "brick": later},
		{"undo": "remove", "brick": other}], "laid 3")
	await _frames(2)
	_select_ids([shown, other])
	_builder._let_go[later] = true
	await _say("replace_parts", {"find": {"part": "3005"}, "replace": {"part": "3062b"}})
	await _frames(5)
	var new_shown: BrickWorld.Brick = _nearest(shown_at)
	var new_later: BrickWorld.Brick = _nearest(later_at)
	# Followed only if swapped: a swap refused for no room left the same
	# part, and the checks below passed on nothing done (undokeep5).
	_check("S6 the chat swapped both 3005s", new_shown != null and new_shown.id != shown
		and new_later != null and new_later.id != later)
	print("    MEASURE S6 selected %s, held %s; the swapped %s and %s" % [_builder.selection.keys(),
		_builder._let_go.keys(), new_shown.id if new_shown != null else -1,
		new_later.id if new_later != null else -1])
	_check("S6 the selection follows the swapped part on show", new_shown != null
		and _same_ids(_builder.selection.keys(), [new_shown.id, other]))
	_check("S6 the part held unseen is followed too (Builder._select_swapped's own claim)", new_later != null
		and _builder._let_go.has(new_later.id))


## ukrev B's kin (undokeep2): a chat's pattern_parts grid keeps the person's
## selection (PatternTool), and so the part they hold for a later step too.
func _grid_keeps_held() -> void:
	print("\nS9 a part held unseen with the selection, a chat's pattern_parts grid of another part")
	await _say("clear_model", {})
	await _frames(2)
	_builder.forget_history()
	var shown: int = _standing("3005", 1, 0, 0)
	var later: int = _standing("3005", 1, 200, 0)
	var other: int = _standing("3004", 4, -200, -200)
	_builder.record([{"undo": "remove", "brick": shown}, {"undo": "remove", "brick": later},
		{"undo": "remove", "brick": other}], "laid 3")
	await _frames(2)
	_select_ids([shown])
	_builder._let_go[later] = true
	var said: String = await _say("pattern_parts", {"bricks": [other], "columns": 3, "picture": false})
	await _frames(5)
	print("    MEASURE S9 %s; selected %s, held %s" % [said.left(400).replace("\n", " "),
		_builder.selection.keys(), _builder._let_go.keys()])
	_check("S9 the grid laid its copies", _world.brick_count() - _store.scenery.size() >= 5)
	_check("S9 the person's selection is theirs", _same_ids(_builder.selection.keys(), [shown]))
	_check("S9 and the part they held for a later step is still held", _builder._let_go.has(later))


## 10013: the person selects one log's ten parts (a sub-model placed three
## times); a chat swaps every 3941 in the model; the copies follow.
func _copies() -> void:
	print("\nS7 10013: the person selects one copy of the log; a chat replaces 3941 everywhere")
	await _open_path(SUB)
	var by_path: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id.to_lower().begins_with("3941"):
			var path: String = Assemblies.path_of(brick)
			if not by_path.has(path):
				by_path[path] = []
			(by_path[path] as Array).append(brick.id)
	print("    3941 by copy: %s" % [by_path.keys()])
	if by_path.size() < 2:
		_check("S7 10013 has the log three times", false)
		return
	var keys: Array = by_path.keys()
	keys.sort()
	var chosen: Array = (by_path[keys[1]] as Array).slice(0, 4)
	var places: Array = []
	for brick_id: int in chosen:
		places.append(_world.get_brick(brick_id).transform.origin)
	_select_ids(chosen)
	var said: String = await _say("replace_parts", {"find": {"part": "3941"}, "replace": {"color": 4}})
	await _frames(8)
	print("    SAID: " + said.left(160).replace("\n", " "))
	said = await _say("replace_parts", {"find": {"part": "3941"}, "replace": {"part": "6143"}})
	await _frames(8)
	print("    SAID: " + said.left(160).replace("\n", " "))
	var standing: Array = []
	for at: Variant in places:
		var near: BrickWorld.Brick = _nearest(at as Vector3, 4.0)
		if near != null:
			standing.append(near.id)
	print("    MEASURE S7 selected %s; standing where the person's were %s" % [_builder.selection.keys(), standing])
	_check("S7 the person's 4 in the second copy still selected, followed", standing.size() == 4
		and _same_ids(_builder.selection.keys(), standing))
	_builder.held_color = 14
	_key(KEY_C)
	await _frames(10)
	var yellow: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.color_code == 14:
			yellow.append(brick.id)
	print("    MEASURE S7 yellow after C: %d parts" % yellow.size())


## The person selects 3 parts of the car; a chat's submit_design goes down
## beside it. Their selection, and their C.
func _design_keeps() -> void:
	print("\nS8 a chat's design while the person has 3 parts of the car selected")
	await _open_text(_res("res://models/car.ldr"), "car")
	var ids: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and brick.color_code != 4 and ids.size() < 3:
			ids.append(brick.id)
	_select_ids(ids)
	var said: String = await _say("submit_design", {"name": "uk wall", "description": "a short red wall",
		"floor": "none", "bricks": [{"part": "3001", "color": 1, "x": -20, "y": 0, "z": -20},
			{"part": "3001", "color": 1, "x": -16, "y": 0, "z": -20}]})
	await _frames(8)
	print("    SAID: " + said.left(140).replace("\n", " "))
	print("    MEASURE S8 selected after the design: %s (the person's %s)" % [_builder.selection.keys(), ids])
	_check("S8 the person's 3 still selected after a chat's design", _same_ids(_builder.selection.keys(), ids))


# ---- siblings ------------------------------------------------------------------------------


func _siblings() -> void:
	print("\nD1 CommandSocket._laid: a chat's edit_model add on the castle the person brickified; the person's Ctrl+Z")
	await _open_text(_res("res://models/castle.ldr"), "castle")
	await _brickify(_fox(), 8, false)
	await _frames(8)
	var text: String = _store.saved_text()
	var made: String = _store.made_with
	await _say("edit_model", {"add": [{"part": "3001", "color": 1, "x": 400, "y": 0, "z": 400}]})
	await _frames(8)
	print("    MEASURE D1 made %s -> %s" % [made, _store.made_with])
	_key(KEY_Z, true)
	await _frames(8)
	_check("D1 undone: made %s and the bytes (%s)" % [_store.made_with, _diff(text, _store.saved_text())],
		_store.made_with == made and _store.saved_text() == text)

	print("\nD2 BestOfTwo._put_down: the second design in place of the first, the person's Ctrl+Z")
	await _say("clear_model", {})
	await _frames(4)
	_builder.forget_history()
	_store.made_with = "hand"
	# Begun as the window begins it (its _ready, before the first's first
	# step), the first design a session's, ended as _first_ended marks it.
	# Since 18d256323 a second goes down only over a model the first's session
	# alone changed: over the first "by hand here", a step of the person's,
	# _put_down refused ("put down false") and D2 tested nothing.
	var two: Node = Later.make(&"BestOfTwo")
	two.set("world", _world)
	two.set("builder", _builder)
	two.set("library", _main.get("_library"))
	two.set("store", _store)
	root.add_child(two)
	var first: Array = []
	Builder.by(Builder.begin("probe-ukrev-first"), func() -> void:
		for n: int in 3:
			first.append(_world.add_brick("3001", 2, Transform3D(Basis(), Vector3(n * 80, 0, 0))))
		var steps: Array = []
		for brick_id: int in first:
			steps.append({"undo": "remove", "brick": brick_id})
		_builder.record(steps, "the first design, a session's"))
	await _frames(2)
	two.set("_first_on", {"identity": _store.identity(), "depth": _builder.history_depth()})
	text = _store.saved_text()
	made = _store.made_with
	var second: String = "0 second\n0 Name: second.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n" \
		+ "1 4 0 0 40 1 0 0 0 1 0 0 0 1 3001.dat\n"
	var put: bool = two.call("_put_down", second)
	await _frames(4)
	print("    MEASURE D2 put down %s; made %s -> %s" % [put, made, _store.made_with])
	_key(KEY_Z, true)
	await _frames(8)
	_check("D2 put down (%s), undone: the first back, made %s and the bytes (%s)" % [put if put
		else str(two.get("held")), _store.made_with, _diff(text, _store.saved_text())],
		put and _store.made_with == made and _store.saved_text() == text)
	two.free()

	print("\nD3 the person's own panel design (a stand-in for the Messages API), then their Ctrl+Z")
	await _panel_design()
	# A scene's design: its baseplate is made part of the build as the run
	# ends, in the run's one step (livereview MED 2: one Ctrl+Z took only that).
	print("\nD3b the person's panel design of a scene, on its own baseplate, then one Ctrl+Z")
	await _panel_design("baseplate", "D3b")
	await _two_actors()


## ukrev C and its mirror (undokeep2): a chat's call and the person's panel
## run at work at once, each keeping its own step, undone each by its own.
func _two_actors() -> void:
	print("\nD4 a chat's call begins; the panel's design lands and keeps its step; the chat's call lays a"
		+ " part and keeps its step, the newest; the chat's undo, then the person's Ctrl+Z")
	await _bare()
	var text: String = _store.saved_text()
	var before: Dictionary = _socket._before_change("edit_model", CHAT)
	await _panel_lays(0)
	var panel_depth: int = _builder.history_depth()
	Builder.by(Builder.begin(CHAT), func() -> int:
		return _world.add_brick("3001", 1, Transform3D(Basis(), Vector3(0, 0, 600))))
	_socket._one_step("edit_model", before, Builder.begin(CHAT))
	await _frames(4)
	print("    MEASURE D4 history %d -> %d, newest the chat's: %s; made %s" % [panel_depth,
		_builder.history_depth(), Builder.whose(_builder.last_step()) == CHAT, _store.made_with])
	_check("D4 both laid: made with the assistant, the chat's step the newest", _store.made_with == "assistant"
		and Builder.whose(_builder.last_step()) == CHAT)
	await _undo(true)
	_check("D4 the chat's undo: the panel's design still stands, made with the assistant (%s)"
		% _store.made_with, _store.made_with == "assistant" and _builder.history_depth() == panel_depth)
	await _undo(false)
	_check("D4 the person's Ctrl+Z: made %s and the bytes before (%s)" % [_store.made_with,
		_diff(text, _store.saved_text())], _store.made_with == "hand" and _store.saved_text() == text)

	print("\nD5 a chat's call keeps a step of its own first; the panel's design keeps its step on top; the"
		+ " chat's call ends under it; the person's Ctrl+Z, then the chat's undo")
	await _bare()
	text = _store.saved_text()
	before = _socket._before_change("edit_model", CHAT)
	Builder.by(Builder.begin(CHAT), func() -> void:
		var id: int = _world.add_brick("3001", 1, Transform3D(Basis(), Vector3(0, 0, 600)))
		_builder.record([{"undo": "remove", "brick": id}], "the chat's brick"))
	var made_mid: String = _store.made_with
	await _panel_lays(0)
	_socket._one_step("edit_model", before, Builder.begin(CHAT))
	await _frames(4)
	print("    MEASURE D5 made mid-call %s, after %s; newest the chat's: %s" % [made_mid, _store.made_with,
		Builder.whose(_builder.last_step()) == CHAT])
	_check("D5 both laid: made with the assistant, the panel's step the newest", _store.made_with == "assistant"
		and Builder.whose(_builder.last_step()) != CHAT)
	await _undo(false)
	_check("D5 the person's Ctrl+Z of the panel's design: the chat's part stands, made with the assistant (%s)"
		% _store.made_with, _store.made_with == "assistant")
	await _undo(true)
	_check("D5 the chat's undo: made %s and the bytes before (%s)" % [_store.made_with,
		_diff(text, _store.saved_text())], _store.made_with == "hand" and _store.saved_text() == text)


## A bare baseplate, no history, made by hand.
func _bare() -> void:
	await _say("clear_model", {})
	await _frames(4)
	_builder.forget_history()
	_main.set("_sample_untouched", false)
	_store.made_with = "hand"


## The person's panel designs a short wall at [param z] (a stand-in for the
## Messages API), to its run's end: one step of its own.
func _panel_lays(z: int) -> void:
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
	var done: Callable = func(ok: bool, _summary: String) -> void: ended.append(ok)
	assistant.finished.connect(done)
	var wall: Array = []
	for x: int in 4:
		wall.append({"part": "3001", "color": 4, "x": x * 4, "y": 0, "z": z})
	api.replies = [{"content": [{"type": "tool_use", "id": "toolu_probe_ukrev2", "name": "submit_design",
		"input": {"name": "Wall", "description": "a short red wall", "floor": "none", "bricks": wall}}],
		"stop_reason": "tool_use"}]
	chat._input.text = "a short red wall"
	chat._sketch_first.button_pressed = false
	chat._on_send()
	var until: int = Time.get_ticks_msec() + 240000
	while ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(20)
	assistant.finished.disconnect(done)
	print("    the panel's run ended: %s; parts %d; made %s; newest \"%s\"" % [
		str(ended.back()) if not ended.is_empty() else "never", _world.brick_count() - _store.scenery.size(),
		_store.made_with, str(_builder.last_step().get("words", "?")).left(60)])
	api.queue_free()


## The person's panel design of a short red wall on [param floor_said] ("none";
## "baseplate", a scene's, made part of the build as the run ends), then
## their Ctrl+Z: the bytes before. With a baseplate, after one Ctrl+Z.
func _panel_design(floor_said: String = "none", tag: String = "D3") -> void:
	await _say("clear_model", {})
	await _frames(4)
	_builder.forget_history()
	var assistant: Assistant = _main.get("_assistant")
	var chat: ChatPanel = _main.get("_chat")
	assistant.forget_built()
	assistant.forget_conversation()
	_main.set("_sample_untouched", false)
	_store.made_with = "hand"
	var api := _Api.new()
	root.add_child(api)
	assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % api.port
	assistant.stream_replies = false
	OwnKey._this_visit = "sk-ant-probe-ukrev-00000000000000000000000000000000000"
	var ended: Array = []
	assistant.finished.connect(func(ok: bool, summary: String) -> void: ended.append([ok, summary]))
	var text: String = _store.saved_text()
	var made: String = _store.made_with
	var depth: int = _builder.history_depth()
	var wall: Array = []
	for x: int in 4:
		wall.append({"part": "3001", "color": 4, "x": x * 4, "y": 0, "z": 0})
	api.replies = [{"content": [{"type": "tool_use", "id": "toolu_probe_ukrev", "name": "submit_design",
		"input": {"name": "Wall", "description": "a short red wall", "floor": floor_said, "bricks": wall}}],
		"stop_reason": "tool_use"}]
	chat._input.text = "a short red wall"
	chat._sketch_first.button_pressed = false
	chat._on_send()
	var until: int = Time.get_ticks_msec() + 240000
	while ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(20)
	print("    the panel's run ended: %s; parts %d; history %d -> %d; made %s -> %s; newest \"%s\"" % [
		str(ended.back()) if not ended.is_empty() else "never", _world.brick_count() - _store.scenery.size(),
		depth, _builder.history_depth(), made, _store.made_with,
		str(_builder.last_step().get("words", "?")).left(60)])
	_check("%s the panel's design laid parts, made with the assistant (floor %s)" % [tag,
		_store.model_floor.whole_words()], _store.made_with == "assistant"
		and _world.brick_count() - _store.scenery.size() > 0)
	var presses: int = 0
	var after_one: String = ""
	for _n: int in 4:
		if _builder.history_depth() <= depth:
			break
		_key(KEY_Z, true)
		await _frames(8)
		presses += 1
		if presses == 1:
			after_one = _store.saved_text()
	print("    MEASURE %s after the person's Undo (%d presses): %d parts, made %s, floor %s" % [tag, presses,
		_world.brick_count() - _store.scenery.size(), _store.made_with, _store.model_floor.whole_words()])
	_check("%s undone: made %s (was %s) and the bytes before (%s)" % [tag, _store.made_with, made, _diff(text,
		_store.saved_text())], _store.made_with == made and _store.saved_text() == text)
	if floor_said == "baseplate":
		_check("%s one Ctrl+Z takes the scene and its baseplate: the bytes before after one press (%d presses; %s)"
			% [tag, presses, _diff(text, after_one)], presses == 1 and after_one == text)
	api.queue_free()


# ---- open and save unedited ----------------------------------------------------------------


func _opens() -> void:
	var files: Array = ["res://models/castle.ldr", "res://models/car.ldr", "res://models/orrery.ldr",
		"res://models/lighthouse.ldr", "res://models/station.ldr", SUB,
		"res://vendor/omr/files/10002-1.mpd", "res://vendor/omr/files/6644-1.mpd",
		"res://vendor/omr/files/7245-1.mpd", "res://vendor/omr/files/10030-1.mpd"]
	for path: String in files:
		if not FileAccess.file_exists(path):
			print("    (no %s)" % path)
			continue
		var name: String = path.get_file()
		var copy: String = ProjectSettings.globalize_path("user://ukrev_open_" + name)
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var out: FileAccess = FileAccess.open(copy, FileAccess.WRITE)
		out.store_buffer(bytes)
		out.close()
		await _open_path(copy)
		var called: String = _bar.model_name()
		var into: String = ModelStore.saved_path(called)
		DirAccess.remove_absolute(into)
		var said: String = await _save()
		var kept: PackedByteArray = FileAccess.get_file_as_bytes(into) if FileAccess.file_exists(into) \
			else PackedByteArray()
		var text: String = kept.get_string_from_utf8()
		if not _apps_own(bytes.get_string_from_utf8()):
			_check("O %s opened and saved unedited as \"%s\": byte for byte (%s; %d -> %d bytes; %s)" % [
				name, called, said, bytes.size(), kept.size(), _diff(bytes.get_string_from_utf8(), text)],
				kept == bytes)
			continue
		# The app's own ("Author: Brickworks", ModelStore._open_into's foreign
		# false) is written whole, as it always was: its floor said, its copies
		# marked, a stepless model's plan, its Name the file's. Byte for byte
		# it never was (four reds since ukrev was written). What holds: every
		# line it had is still there but its Name, its part lines the same, only
		# the app's own lines added, and a second save the same bytes.
		var added: PackedStringArray = _added_lines(bytes.get_string_from_utf8(), text)
		var foreign: PackedStringArray = PackedStringArray()
		for line: String in added:
			var bare: String = line.strip_edges()
			if not (bare.begins_with("0 !BRICKWORKS ") or bare == "0 STEP" or bare.begins_with("0 Name: ")):
				foreign.append(bare)
		var lost := PackedStringArray()
		for line: String in _added_lines(text, bytes.get_string_from_utf8()):
			if not line.begins_with("0 Name: "):
				lost.append(line)
		var again: String = await _save()
		var second: PackedByteArray = FileAccess.get_file_as_bytes(into) if FileAccess.file_exists(into) \
			else PackedByteArray()
		_check("O %s, the app's own, opened and saved unedited as \"%s\" (%s): every line kept but its Name (%s), "
			% [name, called, said, " | ".join(lost).left(120) if not lost.is_empty() else "none lost"]
			+ "only the app's own added (%d; %s), saved again (%s) the same bytes (%s)" % [added.size(),
			" | ".join(foreign).left(120) if not foreign.is_empty() else "no others", again,
			"yes" if second == kept else _diff(text, second.get_string_from_utf8())],
			not kept.is_empty() and lost.is_empty() and foreign.is_empty() and second == kept)


# ---- helpers -------------------------------------------------------------------------------


## Whether [param text]'s main model is the app's own: its head's Author
## line says Brickworks (as ModelStore._open_into reads LdrModel.author).
static func _apps_own(text: String) -> bool:
	for line: String in text.split("\n"):
		var bare: String = line.strip_edges()
		if bare.begins_with("1 "):
			break
		if bare.begins_with("0 Author:"):
			return bare.trim_prefix("0 Author:").strip_edges() == "Brickworks"
	return false


## The lines of [param after] that [param before] has not, counted.
static func _added_lines(before: String, after: String) -> PackedStringArray:
	var had: Dictionary = {}
	for line: String in before.split("\n"):
		had[line.strip_edges()] = int(had.get(line.strip_edges(), 0)) + 1
	var out := PackedStringArray()
	for line: String in after.split("\n"):
		var bare: String = line.strip_edges()
		if int(had.get(bare, 0)) > 0:
			had[bare] = int(had[bare]) - 1
		elif not bare.is_empty():
			out.append(bare)
	return out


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


## [param text] written to user:// as [param file] and opened by the app's
## own Open; [param clear] first or not (not: the model before is set aside,
## for Undo past the open).
func _open_path_text(text: String, file: String, clear: bool = true) -> void:
	var at: String = ProjectSettings.globalize_path("user://" + file)
	var out: FileAccess = FileAccess.open(at, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	await _open_path(at, clear)


func _open_path(path: String, clear: bool = true) -> void:
	_builder.clear_selection()
	if clear:
		_main.call("clear_model")
		await _frames(3)
	_main.call("_open", ProjectSettings.globalize_path(path))
	if not clear:
		await _frames(30)
	var stable: int = 0
	var last: int = -1
	for _n: int in 6000:
		await process_frame
		var count: int = _world.brick_count()
		if _store.awaited.is_empty() and not _store.laying and count > 0:
			stable = stable + 1 if count == last else 0
			if stable >= 10:
				break
		last = count
	await _frames(10)
	_bar.opened.emit(_world.brick_count())
	await _frames(5)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback and (playback as BuildPlayback).is_playing():
		(playback as BuildPlayback).stop()
		await _frames(3)
	if clear:
		_builder.forget_history()
	_builder.clear_selection()


func _place_by_hand(at: Vector3) -> void:
	_builder.held_part = "3001"
	_builder.held_color = 1
	_builder.update_preview(at, Vector3.DOWN)
	_builder.place()


## A part laid standing on the floor, as a person's stands: its underside on
## the ground (a part's origin is its top; Builder.GROUND_CELL), and in the
## builder's lattice, as every lay of the app's is. Laid at y 0 with
## BrickWorld.add_brick alone it stood sunk in the baseplate and in no
## lattice, so every swap or copy beside it on the baseplate was refused for
## no room: S1-S5 swapped 2 of 4, S6 none, S9 laid no copies (undokeep5).
func _standing(part: String, colour: int, x: float, z: float) -> int:
	var mesh: Lbm.PartMesh = _builder.library.mesh_for(part)
	var at := Transform3D(Basis(), Vector3(x, -mesh.bounds.position.y, z))
	var id: int = _world.add_brick(part, colour, at)
	_builder.register(id, part, at)
	return id


func _select_ids(ids: Array) -> void:
	_builder.clear_selection()
	for brick_id: Variant in ids:
		_builder.selection[int(brick_id)] = true
	_builder.selection_changed.emit(_builder.selection.size())
	_builder.held_color = 4


func _nearest(at: Vector3, within: float = SPACE * 0.5) -> BrickWorld.Brick:
	var best: BrickWorld.Brick = null
	var best_d: float = within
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


## Every part, not of the floor: [id, part, colour, place].
func _records() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append([brick.id, brick.part_id, brick.color_code, brick.transform.origin])
	return out


## The ids of [param before] gone or changed in [param after].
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
	print("ukrev_probe: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	if _main != null:
		_main.queue_free()
		await process_frame
	quit(0 if _failures == 0 else 1)
