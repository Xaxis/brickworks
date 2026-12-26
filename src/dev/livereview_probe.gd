## livereview: the independent review of livereds' save, open, New and undo
## changes (bench/results/livereview-2026-12-26/REVIEW.md), kept as a probe.
## bp, hf, hs and op failed on livereds dc9ea457e and pass on its review fixes.
##
##   godot --headless --path . --script src/dev/livereview_probe.gd -- --lr=bp,hf,hs,op,bench,watch,sn,keys
##
##   bp     MED 2: the panel's design of a scene (floor "baseplate", which a
##          design always makes part of the build) on a bare model on no floor:
##          one Ctrl+Z takes it all, Save's bytes and the floor as before
##   hf     MED 1: the panel's design chose "none"; while its run works the
##          person chooses Grid floor by hand; the run ends; every Ctrl+Z down
##          to where it began: the floor the model began on, its bytes
##   hs     MED 1: as hf, then Stop: the person's own Grid floor stays, and every
##          Ctrl+Z down to where it began gives the floor and bytes it began on
##   op     LOW 1: an open in place into the house's tab that does not open
##          (a file that is not LDraw), File › Open of the house meanwhile:
##          one tab holds the house's file
##   sn     5fe22facd: an export begun right after an edit nobody told the store
##          of is not stopped by the store hearing it a frame late; an edit
##          while it goes, or a touch, stops it
##   bench  8e65d79e9: a bench tab; the person moves the AI's gear; a session
##          clears and builds again, its new gear not held: the bench's save
##          takes the new gear off?
##   watch  5fe22facd: someone else's file opened; an edit nobody tells the
##          store of (a part put down past the builder, as put_figure does):
##          Save writes it, and it opens again with it
##   keys   e570d1080: Brickify's panel down and standing aside; the person
##          types in the bar's name field: Delete and Backspace leave the model
##
## The person's acts are the app's own handlers (a real key through Input, the
## bar's Save and Open list, the shell's floor commands); the design runs
## through a stand-in Messages API on livereview's ports (14210-14219).
extends SceneTree

const CHAT := "probe-livereview-chat"
const KEY := "sk-ant-probe-livereview-00000000000000000000000000000000000000"
const HOUSE := "LR Probe House"
const GARBLED := "LR Probe Garbled"
const FRAME: Array = [
	{"part": "32525", "color": 0, "x": 0, "y": 2.5, "z": 0, "face": "+x", "rot": 0, "name": "left rail"},
	{"part": "32525", "color": 0, "x": 6, "y": 2.5, "z": 0, "face": "+x", "rot": 0, "name": "right rail"},
	{"part": "3737", "color": 0, "axis": "x", "x": 3.5, "y": 3.75, "z": 1.4},
	{"part": "3737", "color": 0, "axis": "x", "x": 3.5, "y": 3.75, "z": 9.4},
	{"part": "3482", "color": 71, "axis": "x", "x": -1, "y": 3.75, "z": 1.4},
	{"part": "3482", "color": 71, "axis": "x", "x": 8, "y": 3.75, "z": 1.4},
	{"part": "3482", "color": 71, "axis": "x", "x": -1, "y": 3.75, "z": 9.4},
	{"part": "3482", "color": 71, "axis": "x", "x": 8, "y": 3.75, "z": 9.4},
	{"part": "3483", "color": 0, "axis": "x", "x": -1, "y": 3.75, "z": 1.4},
	{"part": "3483", "color": 0, "axis": "x", "x": 8, "y": 3.75, "z": 1.4},
	{"part": "3483", "color": 0, "axis": "x", "x": -1, "y": 3.75, "z": 9.4},
	{"part": "3483", "color": 0, "axis": "x", "x": 8, "y": 3.75, "z": 9.4},
]

var _failures: int = 0
var _main: Node
var _socket: CommandSocket
var _next: int = 0
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _shell: Shell
var _assistant: Assistant
var _docs: DocumentManager
var _api: _Api = null
var _ended: Array = []
var _pid: int = 0


## The Messages API, stood in for: each request answered with the next of
## [member replies]; from the [member hold_from]th on, none answered while
## [member held] (picrev's).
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
		for wanted: int in range(14210, 14220):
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
			if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				_peers.erase(one)
				continue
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
	var cases := PackedStringArray(["bp", "hf", "hs", "op", "bench", "watch", "sn", "keys"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--lr="):
			cases = arg.trim_prefix("--lr=").split(",")
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	SaveTo.native = false
	Account.where = "user://probe_livereview_session.json"
	Account._clear()
	CollectionStore.where = "user://probe_livereview_collection.json"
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
	_shell = _main.get("_shell")
	_assistant = _main.get("_assistant")
	_docs = _main.get("_docs")
	_pid = OS.get_process_id()
	Assistant.brickbench = false
	_assistant.finished.connect(func(ok: bool, summary: String) -> void: _ended.append([ok, summary]))
	print("tree: %s" % ("livereds" if _builder.has_method("touched_by_person") else "pre261"))
	for name: String in cases:
		match name:
			"bp":
				await _scene_design()
			"hf":
				await _floor_mid_run(false)
			"hs":
				await _floor_mid_run(true)
			"op":
				await _open_failed_meanwhile()
			"bench":
				await _bench_after_clear()
			"watch":
				await _heard_edit()
			"keys":
				await _keys_beside_brickify()
			"sn":
				await _still_as_now()
	_quit()


# ---- bp: a scene's design, one Undo ---------------------------------------------------------


func _scene_design() -> void:
	print("\nBP the panel's design of a scene (floor baseplate) on a bare model on no floor; one Ctrl+Z")
	await _bare("floor_none")
	var text: String = _store.saved_text()
	var floor: String = _store.model_floor.whole_words()
	var depth: int = _builder.history_depth()
	_start_api([_design_reply("bp", "Garden Wall", "baseplate", 4)], -1)
	await _until_ended()
	await _done_api()
	print("    MEASURE BP run ended %s; %d parts; floor %s -> %s; own plate %s; history %d -> %d: %s" % [
		str(_ended).left(80), _parts(), floor, _store.model_floor.whole_words(),
		(_main.get("_floor") as FloorLayer).has_own_plate(), depth, _builder.history_depth(), _newest(3)])
	_check("BP the design stands on its baseplate (%d parts)" % _parts(), _parts() > 0
		and _store.model_floor.is_plate())
	await _undo()
	print("    MEASURE BP after one Ctrl+Z: %d parts; floor %s; own plate %s; history %d" % [_parts(),
		_store.model_floor.whole_words(), (_main.get("_floor") as FloorLayer).has_own_plate(),
		_builder.history_depth()])
	_check("BP one Ctrl+Z takes the design off: %d parts left, floor %s (was %s), bytes %s" % [_parts(),
		_store.model_floor.whole_words(), floor, _diff(text, _store.saved_text())],
		_parts() == 0 and _store.model_floor.whole_words() == floor and _store.saved_text() == text)
	var presses: int = 1
	while _builder.history_depth() > depth and presses < 6:
		await _undo()
		presses += 1
	print("    MEASURE BP Ctrl+Z presses to the bare model: %d; bytes %s" % [presses,
		_diff(text, _store.saved_text())])


# ---- hf, hs: the person's floor while the run works -------------------------------------------


func _floor_mid_run(stop: bool) -> void:
	var tag: String = "HS" if stop else "HF"
	print("\n%s the panel's design chose no floor; the person chooses Grid floor while it works; %s" % [tag,
		"then Stop" if stop else "the run ends; Ctrl+Z down to the start"])
	await _bare("floor_32")
	var text: String = _store.saved_text()
	var floor: String = _store.model_floor.whole_words()
	var depth: int = _builder.history_depth()
	_start_api([_design_reply(tag.to_lower(), "Red Wall", "none", 4)], 1)
	var until: int = Time.get_ticks_msec() + 240000
	while _ended.is_empty() and _api.waiting == 0 and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)
	var design_floor: String = _store.model_floor.whole_words()
	print("    MEASURE %s run at work (%s): %d parts; floor %s -> %s; history %d" % [tag,
		"waiting" if _api.waiting > 0 else str(_ended), _parts(), floor, design_floor, _builder.history_depth()])
	_check("%s the run works, its design down on no floor" % tag, _ended.is_empty() and _parts() > 0
		and _store.model_floor.kind == ModelFloor.NONE)
	_shell.run("floor_grid")
	await _frames(6)
	var person_floor: String = _store.model_floor.whole_words()
	print("    MEASURE %s the person's choice: floor %s; history %d: %s" % [tag, person_floor,
		_builder.history_depth(), _newest(2)])
	if stop:
		_assistant.cancel()
		await _frames(20)
		await _done_api()
		print("    MEASURE HS stopped: %d parts; floor %s; history %d: %s" % [_parts(),
			_store.model_floor.whole_words(), _builder.history_depth(), _newest(3)])
		# Stop after the design has landed keeps it, in the run's step
		# (Assistant.cancel's _record_run), on pre261 as on livereds: the
		# review's first premise, "Stop takes the parts off", was its own.
		_check("HS the person's own Grid floor stands after Stop (%s)" % _store.model_floor.whole_words(),
			_store.model_floor.kind == ModelFloor.GRID)
	else:
		_api.held = false
		await _until_ended()
		await _done_api()
		print("    MEASURE HF run ended %s: %d parts; floor %s; history %d: %s" % [str(_ended).left(60),
			_parts(), _store.model_floor.whole_words(), _builder.history_depth(), _newest(3)])
	var seen: PackedStringArray = []
	var presses: int = 0
	while _builder.history_depth() > depth and presses < 6:
		await _undo()
		presses += 1
		seen.append("%d parts on %s" % [_parts(), _store.model_floor.kind])
	print("    MEASURE %s each Ctrl+Z: %s" % [tag, " | ".join(seen)])
	_check("%s every step undone: the floor it began on (%s, now %s), bytes %s" % [tag, floor,
		_store.model_floor.whole_words(), _diff(text, _store.saved_text())],
		_store.model_floor.whole_words() == floor and _store.saved_text() == text)


# ---- op: an open in place that fails, File › Open of the house meanwhile ----------------------


func _open_failed_meanwhile() -> void:
	print("\nOP the house's tab; an open in place of a file that is not LDraw; File › Open of the house meanwhile")
	var home: ModelDocument = _docs.active().doc
	for other: DocView in _docs.views.duplicate():
		if other.doc != home:
			_docs.remove(other)
	_main.call("_show_tabs")
	await _frames(3)
	var house: String = ModelStore.saved_path(HOUSE)
	var file: FileAccess = FileAccess.open(house, FileAccess.WRITE)
	file.store_string("0 %s\n0 Name: %s.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
		% [HOUSE, HOUSE])
	file.close()
	var garbled: String = ModelStore.saved_path(GARBLED)
	file = FileAccess.open(garbled, FileAccess.WRITE)
	file.store_string("<!DOCTYPE html><html><body><h1>502 Bad Gateway</h1></body></html>\n")
	file.close()
	_store.open(house)
	_bar.opened.emit(_parts())
	await _frames(10)
	print("    the house's tab: %s, known %s" % [_store.title, _store.known_path().get_file()])
	var answer: Array = []
	_open_into(garbled, answer)
	await _by_open_menu(HOUSE)
	for _n: int in 600:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(20)
	var holding: int = 0
	var names: PackedStringArray = []
	for view: DocView in _docs.views:
		var store: ModelStore = view.doc.store
		names.append("%s [%s]%s" % [store.title, store.known_path().get_file(),
			" (shown)" if view == _docs.active() else ""])
		if store.known_path().simplify_path() == house.simplify_path():
			holding += 1
	print("    MEASURE OP the open in place answered %s; %d tabs: %s; %d hold %s" % [str(answer),
		_docs.views.size(), ", ".join(names), holding, house.get_file()])
	_check("OP one tab holds the house's file (%d of %d tabs)" % [holding, _docs.views.size()], holding == 1)
	if holding < 2:
		return
	# Both tabs on the house's file: a part put down in each, each saved, the
	# shown one first; then the file and what each tab says.
	var shown: DocView = _docs.active()
	var other: DocView = null
	for view: DocView in _docs.views:
		if view != shown:
			other = view
	var home_world: BrickWorld = _world
	var home_store: ModelStore = _store
	_world = _main.get("_world")
	_store = _main.get("_store")
	print("    the shown tab's world is the home's: %s" % (_world == home_world))
	ModelDocument.edit_world(_world, "probe", func() -> void:
		_world.add_brick("3001", 2, Transform3D(Basis(), Vector3(80, 0, 0))))
	await _frames(12)
	var said: String = await _save()
	var text: String = FileAccess.get_file_as_string(house)
	print("    MEASURE OP2 the shown tab's green part saved (%s): file %d parts, green %s; status \"%s\"" % [said,
		ModelStore.count_in(text), _has_colour(text, 2), _bar.status_text().left(100)])
	_main.call("show_tab", other)
	await _frames(20)
	_world = _main.get("_world")
	_store = _main.get("_store")
	ModelDocument.edit_world(_world, "probe", func() -> void:
		_world.add_brick("3001", 14, Transform3D(Basis(), Vector3(-80, 0, 0))))
	await _frames(12)
	said = await _save()
	text = FileAccess.get_file_as_string(house)
	print("    MEASURE OP2 then the first tab's yellow part saved (%s): file %d parts, green %s, yellow %s; status \"%s\"" % [
		said, ModelStore.count_in(text), _has_colour(text, 2), _has_colour(text, 14), _bar.status_text().left(120)])
	_check("OP2 the first tab's save keeps the second's green part, or asks first (green %s)"
		% _has_colour(text, 2), _has_colour(text, 2) or said != "saved true")
	_world = home_world
	_store = home_store


static func _has_colour(text: String, colour: int) -> bool:
	for line: String in text.split("\n"):
		if line.strip_edges().begins_with("1 %d " % colour):
			return true
	return false


func _open_into(path: String, answer: Array) -> void:
	answer.append(await _bar.open_with_progress(path))


func _by_open_menu(name: String) -> void:
	_bar.set("_entries", _store.list_saved())
	var entries: Array = _bar.get("_entries")
	for n: int in entries.size():
		if (entries[n] as ModelStore.Entry).path == ModelStore.saved_path(name):
			await _bar._on_pick(n)
			return
	print("    (%s not listed)" % name)


# ---- bench: the person's move, then a session's clear and new build --------------------------


func _bench_after_clear() -> void:
	print("\nBENCH a bench tab: the person moves the AI's gear; a session clears and builds again; its new gear not held")
	Assistant.brickbench = true
	await _frame_built()
	var gear: int = await _unheld_gear(-1.0)
	var was: Transform3D = _world.get_brick(gear).transform if gear > 0 else Transform3D()
	var moved: int = gear
	await _as_person(func() -> void:
		_builder.put_at(moved, Transform3D(was.basis, was.origin + Vector3(-60, 0, 0)))
		_builder.record([{"undo": "move", "brick": moved, "transform": was}], "Move 24 tooth gear"))
	print("    the first gear #%d, moved by the person; history %d: %s" % [gear, _builder.history_depth(),
		_newest(2)])
	await _frame_built()
	var fresh: int = await _unheld_gear(-1.0)
	var theirs: String = str(_builder.call("touched_by_person", {fresh: true})) \
		if _builder.has_method("touched_by_person") else "(no such call)"
	print("    MEASURE BENCH the new gear #%d (the first was #%d): %s; history %d: %s; touched_by_person %s" % [
		fresh, gear, await _fault_of(fresh), _builder.history_depth(), _newest(4), theirs])
	var file: String = "lr-bench-%d.ldr" % _pid
	var said: String = await _say("save_model", {"name": file}, CHAT)
	var text: String = FileAccess.get_file_as_string(ModelStore.SAVE_DIR + file).to_lower()
	print("    SAID: " + said.left(300).replace("\n", " "))
	print("    MEASURE BENCH after the bench's save: the new gear on the model %s; the file has a 3648b %s" % [
		_world.get_brick(fresh) != null, text.contains("3648b.dat")])
	_check("BENCH the session's new gear, which nobody moved, is taken off before the bench's write",
		fresh > 0 and _world.get_brick(fresh) == null and not text.contains("3648b.dat"))
	DirAccess.remove_absolute(ModelStore.SAVE_DIR + file)
	Assistant.brickbench = false


func _frame_built() -> void:
	await _say("clear_model", {}, CHAT)
	var built: String = await _say("submit_design", {"name": "Frame", "description": "a frame",
		"floor": "none", "bricks": FRAME}, CHAT)
	if not built.begins_with("Built."):
		print("    frame not built: " + built.left(200))


func _unheld_gear(side: float) -> int:
	var base: float = 0.0 if side < 0 else 120.0
	var spots: Array = []
	for out: float in [6.0, 5.0, 4.5, 4.0, 3.5]:
		spots.append([Basis(Vector3.UP, PI / 2.0), Vector3(base + side * out, 60, 100)])
	for height: int in [48, 47, 46, 45, 44, 43, 42, 41, 40]:
		spots.append([Basis(Vector3.RIGHT, PI / 2.0), Vector3(base + 10 * -side, height, 100)])
	for spot: Array in spots:
		var tried: int = _world.add_brick("3648b", 71, Transform3D(spot[0], spot[1]))
		if tried <= 0:
			continue
		_assistant._placed_ids.append(tried)
		if await _fault_of(tried) == "not held":
			return tried
		_assistant._placed_ids.remove_at(_assistant._placed_ids.find(tried))
		_world.remove_brick(tried)
	return 0


func _fault_of(id: int) -> String:
	_assistant._strict_mine = true
	var model: Assistant.Model = _assistant._model_from_world()
	var report: Dictionary = await _assistant._checked(model, true)
	_assistant._strict_mine = false
	for index: int in model.placements.size():
		if (model.placements[index] as Assistant.Placement).id != id:
			continue
		if (report.get("unheld", []) as Array).has(index):
			return "not held"
		if (report.get("colliding", []) as Array).has(index):
			return "colliding (the later of its pair)"
		return "no fault the check names"
	return "not in the model"


class Hand extends Node:
	var act: Callable = Callable()

	func _input(event: InputEvent) -> void:
		var it: InputEventAction = event as InputEventAction
		if it != null and it.action == &"probe_person" and act.is_valid():
			var doing: Callable = act
			act = Callable()
			doing.call()
			get_viewport().set_input_as_handled()


var _hand: Hand = null


func _as_person(act: Callable) -> void:
	if _hand == null:
		_hand = Hand.new()
		root.add_child(_hand)
	_hand.act = act
	var event := InputEventAction.new()
	event.action = &"probe_person"
	event.pressed = true
	Input.parse_input_event(event)
	for _n: int in 120:
		await process_frame
		if not _hand.act.is_valid():
			return
	print("    the person's input was never heard")


# ---- watch: an edit nobody told the store of -------------------------------------------------


func _heard_edit() -> void:
	print("\nWATCH someone else's file opened; a part put down past the builder (as put_figure does); Save")
	var name: String = "LR Probe Other"
	var original: String = ("0 %s\n0 Name: %s.ldr\n0 Author: Someone Else\n"
		+ "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
		+ "1 14 0 -48 0 1 0 0 0 1 0 0 0 1 3001.dat\n") % [name, name]
	# Opened from outside the models (ukrev's way), saved under the name the
	# bar gives it, the file Save writes then the one compared.
	var outside: String = ProjectSettings.globalize_path("user://lr_watch_other.ldr")
	var file: FileAccess = FileAccess.open(outside, FileAccess.WRITE)
	file.store_string(original)
	file.close()
	_main.call("clear_model")
	await _frames(3)
	_main.call("_open", outside)
	await _frames(30)
	_bar.opened.emit(_parts())
	await _frames(30)
	var path: String = ModelStore.saved_path(_bar.model_name())
	DirAccess.remove_absolute(path)
	var said: String = await _save()
	print("    the bar calls it %s; the store's file %s" % [_bar.model_name(), _store.known_path()])
	var kept: String = FileAccess.get_file_as_string(path)
	print("    MEASURE WATCH unedited Save (%s): %s" % [said, _diff(original, kept)])
	_check("WATCH an unedited Save leaves someone else's file byte for byte (%s)" % _diff(original, kept),
		kept == original)
	var before: int = _parts()
	# As a caller of Builder.put_figure does: the part down past the builder's
	# signals, its own step kept for its undo, the store told nothing.
	var history: bool = OS.get_cmdline_user_args().has("--with-step")
	ModelDocument.edit_world(_world, "probe", func() -> void:
		var id: int = _world.add_brick("3001", 2, Transform3D(Basis(), Vector3(0, -72, 0)))
		_builder.register(id, "3001", Transform3D(Basis(), Vector3(0, -72, 0)))
		if history:
			_builder.record([{"undo": "remove", "brick": id}], "Place figure"))
	await _frames(12)
	print("    (its own step kept: %s; history %d)" % [history, _builder.history_depth()])
	print("    MEASURE WATCH the part down past the builder: %d -> %d parts; unsaved %s" % [before, _parts(),
		_store.has_unsaved_work()])
	_check("WATCH the store hears it: unsaved work", _store.has_unsaved_work())
	said = await _save()
	print("    the store's file now: %s (title %s); models: %s" % [_store.known_path(), _store.title,
		", ".join(DirAccess.get_files_at(ModelStore.SAVE_DIR))])
	if not _store.known_path().is_empty() and _store.known_path() != path:
		path = _store.known_path()
	kept = FileAccess.get_file_as_string(path)
	var lines: int = ModelStore.count_in(kept)
	print("    MEASURE WATCH Save (%s): %d parts in the file; %s" % [said, lines, _diff(original, kept)])
	_check("WATCH Save writes the part (%d parts in the file, a green one %s)" % [lines, _has_colour(kept, 2)],
		lines == 4 and _has_colour(kept, 2))
	_main.call("clear_model")
	await _frames(3)
	_main.call("_open", ProjectSettings.globalize_path(path))
	await _frames(40)
	_check("WATCH opened again, 4 parts (%d)" % _parts(), _parts() == 4)
	DirAccess.remove_absolute(path)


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
		var asking: NameQuestion = _bar.get("_ask_name")
		if asking != null and asking.dialog != null:
			asking.dialog.secondary_button().pressed.emit()
		for _n: int in 60:
			if not done.is_empty():
				break
			await process_frame
		return "asked a name"
	await _frames(4)
	return "saved %s" % str(done[0])



# ---- keys: Brickify's panel standing aside, a name typed ---------------------------------------


func _keys_beside_brickify() -> void:
	print("\nKEYS Brickify's panel down and standing aside; the person types in the bar's name field")
	await _bare("floor_32")
	var dialog: BrickifyDialog = _main.get("_brickify")
	var fox: String = ProjectSettings.globalize_path("res://tests/fixtures/brickify/fox.obj")
	var read: Dictionary = MeshFilePicker.read_path(fox)
	var why: String = await dialog.take(read["bytes"], fox.get_file(), read["extras"])
	if why.is_empty():
		why = dialog.choose({"studs": 8})
	if why.is_empty():
		await dialog.brickify()
	await _frames(20)
	var held: BwPanel = BwPanel.of(dialog)
	var anchored: bool = held != null and held.is_open() and held.dialog.anchored()
	var parts: int = _parts()
	print("    MEASURE KEYS refused \"%s\"; landed %s; standing aside %s; %d parts; %d selected" % [why,
		dialog.landed(), anchored, parts, _builder.selection.size()])
	if _builder.selection.is_empty():
		for brick: BrickWorld.Brick in _world.bricks():
			if not _store.scenery.has(brick.id):
				_builder.selection[brick.id] = true
		_builder.selection_changed.emit(_builder.selection.size())
	var field: LineEdit = _bar.get("_name")
	field.grab_focus()
	field.text = "Fox"
	field.caret_column = field.text.length()
	await _frames(2)
	for code: Key in [KEY_DELETE, KEY_BACKSPACE, KEY_DELETE]:
		for pressed: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = code
			event.physical_keycode = code
			event.pressed = pressed
			Input.parse_input_event(event)
		await _frames(4)
	await _frames(10)
	print("    MEASURE KEYS after Delete, Backspace, Delete in the name field: %d parts (was %d); the field \"%s\"; focus %s" % [
		_parts(), parts, field.text, root.gui_get_focus_owner()])
	_check("KEYS the keys typing a name leave the model (%d of %d parts)" % [_parts(), parts], _parts() == parts
		and parts > 0)
	root.gui_release_focus()
	if held != null and held.is_open():
		dialog.close()
	await _frames(6)


# ---- sn: what a booklet, render or export asks as it goes (still_as_now) ----------------------


func _still_as_now() -> void:
	print("\nSN an export begun right after an edit nobody told the store of; then an edit while it goes")
	await _bare("floor_32")
	var put: Callable = func(colour: int, x: float) -> void:
		ModelDocument.edit_world(_world, "probe", func() -> void:
			var at := Transform3D(Basis(), Vector3(x, 0, 0))
			var id: int = _world.add_brick("3001", colour, at)
			_builder.register(id, "3001", at)
			_builder.record([{"undo": "remove", "brick": id}], "Place brick"))
	put.call(4, 0.0)
	var bound: Callable = _store.still_as_now()
	await _frames(10)
	var first: bool = bound.call()
	print("    MEASURE SN begun in the edit's frame, 10 frames on: still as it was %s" % first)
	_check("SN an export begun after an edit is not stopped by the store hearing that edit a frame late", first)
	put.call(1, 80.0)
	await _frames(10)
	var second: bool = bound.call()
	var touched: Callable = _store.still_as_now()
	_store.touch()
	var third: bool = touched.call()
	print("    MEASURE SN after a second edit: still %s; after a touch (a change past the history): still %s" % [
		second, third])
	_check("SN an edit made while it goes stops it", not second)
	_check("SN a change past the history (touch) stops it", not third)



# ---- the run and the model --------------------------------------------------------------------


## A bare Untitled model, no history, made by hand, on the floor [param floor] chooses.
func _bare(floor: String) -> void:
	await _say("clear_model", {}, CHAT)
	await _frames(4)
	_main.set("_sample_untouched", false)
	_shell.run(floor)
	await _frames(6)
	_builder.forget_history()
	_store.made_with = "hand"
	print("    bare: title %s, %d parts, floor %s" % [_store.title, _parts(), _store.model_floor.whole_words()])


func _design_reply(id: String, name: String, floor: String, wide: int) -> Dictionary:
	var wall: Array = []
	for x: int in wide:
		wall.append({"part": "3001", "color": 4, "x": x * 4, "y": 0, "z": 0})
	var input: Dictionary = {"name": name, "description": "a short red wall", "bricks": wall}
	if not floor.is_empty():
		input["floor"] = floor
	if floor == "baseplate":
		input["floor_colour"] = "Green"
	return {"content": [{"type": "tool_use", "id": "toolu_probe_livereview_" + id, "name": "submit_design",
		"input": input}], "stop_reason": "tool_use"}


func _start_api(replies: Array, hold_from: int) -> void:
	_assistant.forget_built()
	_assistant.forget_conversation()
	_api = _Api.new()
	root.add_child(_api)
	_assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % _api.port
	_assistant.stream_replies = false
	OwnKey._this_visit = KEY
	_ended = []
	_api.replies = replies
	_api.hold_from = hold_from
	_api.held = hold_from >= 0
	var chat: ChatPanel = _main.get("_chat")
	chat._input.text = "a short red wall"
	chat._sketch_first.button_pressed = false
	chat._on_send()


func _until_ended() -> void:
	var until: int = Time.get_ticks_msec() + 240000
	while _ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(20)


func _done_api() -> void:
	if _api != null:
		_api.held = false
		await _frames(4)
		_api.queue_free()
		_api = null
		await _frames(4)


func _parts() -> int:
	return _world.brick_count() - _store.scenery.size()


func _newest(count: int) -> String:
	var words: Array = _builder.history_words(count, false) if _builder.history_depth() > 0 else []
	return "; ".join(words.map(func(w: Variant) -> String: return str(w).left(50)))


func _undo() -> void:
	var depth: int = _builder.history_depth()
	root.gui_release_focus()
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_Z
		event.physical_keycode = KEY_Z
		event.ctrl_pressed = true
		event.pressed = pressed
		Input.parse_input_event(event)
	for _n: int in 600:
		await process_frame
		if _builder.history_depth() < depth:
			break
	await _frames(8)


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
	return "%d -> %d bytes; was \"%s\", now \"%s\"" % [a.length(), b.length(), gone.left(60), new.left(60)]


func _say(tool: String, arguments: Dictionary, chat: String) -> String:
	var said: String = await _one(tool, arguments, chat)
	var job := RegEx.create_from_string("^(Tab [^.]*\\. )?Started job (\\d+)")
	var found: RegExMatch = job.search(said)
	var polls: int = 0
	while found != null and polls < 240:
		said = await _one("job", {"id": int(found.get_string(2))}, chat)
		polls += 1
		if not said.contains("is still going"):
			break
		await _frames(30)
	return said


func _one(tool: String, arguments: Dictionary, chat: String) -> String:
	_next += 1
	var params: Dictionary = {"name": tool, "arguments": arguments}
	if not chat.is_empty():
		params["_meta"] = {CommandSocket.CHAT_KEY: {"chat": chat}}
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
	print("livereview_probe: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	quit(1 if _failures > 0 else 0)
