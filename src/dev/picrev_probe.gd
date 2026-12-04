## picrev: a fresh review of picdrop (ModelStore.name_for_work). What a person
## put on a model (a picture to build over, hidden colours, the bin's sets)
## is never carried onto another model, naming keeps it, each Undo and Redo
## across a naming gives back exactly what its step took, and the bytes a
## Save or the autosave writes say the same. Runs the same on pre261 and on
## picdrop's tip: the store's way of naming is printed first.
##
##   godot --headless --path . --script src/dev/picrev_probe.gd -- --headless-ok
##
## --pr=nw,op,... runs those cases alone.
##
##   nw   a picture, hidden colours and bin sets on a bare Untitled plate; the
##        panel's design names it and works on; New while it works; its next
##        design comes in: nothing of the first model on the new one (view,
##        store, the file it would save, the autosave)
##   op   as nw, but the person opens a saved model of theirs while the run
##        works: nothing of the first on it, its file not written (sha256)
##   sc   as nw, but a session's clear_model (starting over) while the run
##        works: nothing of the first on the new one; Ctrl+Z brings the first back
##   ce   the example car, a picture laid on it, Clear: the picture stays where it
##        lay; a design names it; Save (sha256) and reopened, the picture where it
##        lay; New: no picture on the new model
##   rn   a picture; the design names it; the person renames it while the run
##        works; the run's next design: the person's name stands; Ctrl+Z of the
##        run leaves the person's name and the picture
##   ub   a picture laid (its own step); the design names it; Save (sha256);
##        Ctrl+Z, Ctrl+Z, Ctrl+Y, Ctrl+Y: each step gives back what it took, and
##        Save writes the same bytes again
##   mv   a picture laid; the design names it; the person moves the picture while
##        the run works; Ctrl+Z x3, Ctrl+Y x3: the picture where each step had it
##   lf   mv on a model opened from a file named Untitled that its file lifted
##        (its parts taken off by hand): the lift the naming drops
##   lf0  the same lifted model, the picture laid while the run works (after the
##        naming): Ctrl+Z x2, Ctrl+Y x2
##   as   picture, hidden colours and bin sets; the design kept; the autosave
##        (sha256) restored as a reload restores it: all three back
##   as0  the same on a plate the design named and laid nothing on (Stop)
##   cl   (picdrop2) a lifted file of someone's, a picture laid on it, the bar's
##        Clear: the file it would save, and a Save reopened, put the picture
##        where it lay (the lift went with the parts)
##   st   (picdrop2) the web's settle (ModelStore._settle: the model comes up to
##        stand by its parts' shapes once they arrive) on a lifted model with a
##        picture: the picture goes with it, the file's place unmoved, and a
##        fade after it moves nothing in the file
##
## The person's acts are the app's own calls (ReferenceImage.take, the bar's
## Clear, New and Save, the name field's text_changed, a real Ctrl+Z through
## Input); the design runs through a stand-in Messages API on picrev's ports
## (14090-14099).
extends SceneTree

const CHAT := "probe-picrev-chat"
const KEY := "sk-ant-probe-picrev-000000000000000000000000000000000000000"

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
var _api: _Api = null
var _ended: Array = []
var _colour: int = 0


## The Messages API, stood in for: each request answered with the next of
## [member replies]; from the [member hold_from]th on, none answered while
## [member held].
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
		for wanted: int in range(14090, 14100):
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
	var cases := PackedStringArray(["nw", "op", "sc", "ce", "rn", "ub", "mv", "lf", "lf0", "as", "as0",
		"cl", "st"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pr="):
			cases = arg.trim_prefix("--pr=").split(",")
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Phone._on = 0
	SaveTo.native = false
	Account.where = "user://probe_picrev_session.json"
	Account._clear()
	CollectionStore.where = "user://probe_picrev_collection.json"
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
	# A probe's store keeps nothing (Main: --script), so every autosave read
	# here was of no file at all (r1: 0 bytes in every case). The person's
	# app keeps its working model: so does this run, in its own data dir.
	_store.keeps = true
	_bar = _main.get("_bar")
	_shell = _main.get("_shell")
	_assistant = _main.get("_assistant")
	_assistant.finished.connect(func(ok: bool, summary: String) -> void: _ended.append([ok, summary]))
	Assistant.brickbench = false
	OwnKey._this_visit = KEY
	ShellPrefs.put("assistant", "on")
	print("picrev_probe: store %s" % ("names for work (ModelStore.name_for_work)"
		if _store.has_method("name_for_work") else "begins a model to name it (pre261)"))
	for one: String in cases:
		match one:
			"nw": await _switched("NW")
			"op": await _switched("OP")
			"sc": await _switched("SC")
			"ce": await _example_cleared()
			"rn": await _renamed_midrun()
			"ub": await _undo_bytes()
			"mv": await _moved_midrun(false)
			"lf": await _moved_midrun(true)
			"lf0": await _laid_midrun_lifted()
			"as": await _autosaved(false)
			"as0": await _autosaved(true)
			"cl": await _lifted_cleared()
			"st": await _lifted_settled()
	_quit()


# ---- a lift that changes under the picture (picdrop2) ------------------------------------------


## A file of someone's whose part its file has lifted (lift 24), opened, with
## a picture laid on it: {centre, file "at"}, or {} when it did not open so.
func _lifted_with_picture(name: String) -> Dictionary:
	await _say("clear_model", {})
	await _frames(4)
	var path: String = "user://picdrop2_lifted_%s.ldr" % name.to_lower()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("0 Lifted Wall %s\r\n0 Name: picdrop2_lifted_%s.ldr\r\n0 Author: Someone Else\r\n"
		% [name, name.to_lower()] + "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n")
	file.close()
	_main.call("_open", ProjectSettings.globalize_path(path))
	await _until_laid()
	_main.set("_sample_untouched", false)
	_builder.forget_history()
	_lay_picture("picdrop2 %s.png" % name.to_lower())
	await _frames(6)
	var centre: Vector3 = _reference().centre
	print("    MEASURE %s opened: title %s, %d parts, lift %s, example %s; picture at %s, the file says %s"
		% [name, _store.title, _parts(), _store.lift(), _store.example, centre,
		str(_store.reference.get("at", "none"))])
	if not _check("%s a file of someone's, lifted, a picture on it (lift %s)" % [name, _store.lift()],
			_parts() == 1 and not _store.example and _store.lift() != Vector3.ZERO
			and _reference().has_picture()):
		return {}
	return {"centre": centre, "at": _store.reference["at"]}


## The bar's Clear on a lifted model of someone's with a picture: the lift
## goes with the parts, and the picture stays where it lies, in the file too.
func _lifted_cleared() -> void:
	print("\nCL a lifted file of someone's, a picture laid on it, the bar's Clear; Save; reopened")
	var laid: Dictionary = await _lifted_with_picture("CL")
	if laid.is_empty():
		return
	var centre: Vector3 = laid["centre"]
	var data: String = str(_store.reference.get("picture", ""))
	await _bar._on_clear()
	await _frames(10)
	var kept: Dictionary = ReferenceImage.read(_store.saved_text())
	var at: Array = kept.get("at", [0, 0, 0])
	print("    MEASURE CL cleared: title %s, %d parts, lift %s, picture at %s; the file says %s" % [_store.title,
		_parts(), _store.lift(), _reference().centre, str(at)])
	_check("CL cleared: the picture stays where it lay (moved %.3f)" % _reference().centre.distance_to(centre),
		_reference().has_picture() and _reference().centre.distance_to(centre) < 0.01)
	_check("CL cleared: the file it would save puts it where it lies (%s, lies at %s less lift %s)" % [str(at),
		centre, _store.lift()], str(kept.get("picture", "")) == data
		and Vector3(at[0], at[1], at[2]).distance_to(centre - _store.lift()) < 0.01)
	# Built on again (Save refuses a model of no parts): a brick standing on
	# the floor beside the picture.
	_builder.put_part("3001", 4, Transform3D(Basis.IDENTITY, Vector3(80.0, 24.0, 0.0)))
	await _frames(6)
	_rename("picdrop2 CL")
	await _frames(4)
	var path: String = ModelStore.saved_path(_store.title)
	var text: String = await _saved(path)
	var sum: String = FileAccess.get_sha256(path)
	print("    MEASURE CL saved %s: %d bytes, sha256 %s, %s" % [path.get_file(), text.length(), sum,
		_line_of(text, "REFERENCE {").left(120)])
	_check("CL Save writes the picture", _holds(text, data))
	await _say("clear_model", {})
	await _frames(6)
	_main.call("_open", path)
	await _until_laid()
	print("    MEASURE CL reopened: title %s, lift %s, picture at %s (lay at %s)" % [_store.title, _store.lift(),
		_reference().centre, centre])
	_check("CL reopened: the picture where it lay (off by %.3f)" % _reference().centre.distance_to(centre),
		_reference().has_picture() and _reference().centre.distance_to(centre) < 0.01)
	_check("CL reopened: its file unwritten by the open (sha256)", FileAccess.get_sha256(path) == sum)


## The web's settle on a lifted model with a picture, as a turned part
## outside the pack leaves it (ModelStore._settle): opened standing on a
## box 8 LDU too low, it comes up by 8 once the part's shape arrives. Put
## here as the open would have left it (lift 16, every part and the picture
## 8 under), then settled.
func _lifted_settled() -> void:
	print("\nST the web's settle on a lifted model with a picture; then a fade")
	var laid: Dictionary = await _lifted_with_picture("ST")
	if laid.is_empty():
		return
	var centre: Vector3 = laid["centre"]
	var file_at: Array = laid["at"]
	var down := Vector3(0.0, -8.0, 0.0)
	_store.set("_lifted_by", _store.lift().y + down.y)
	_store.set("_lift_unsure", true)
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var to: Transform3D = brick.transform.translated(down)
		_builder.lattice.release(brick.id)
		_world.move_brick(brick.id, to)
		_builder.register(brick.id, brick.part_id, to)
	_reference().call("_set_to", _store.reference)
	print("    MEASURE ST as opened on the box: lift %s, picture at %s, the file says %s" % [_store.lift(),
		_reference().centre, str(_store.reference.get("at"))])
	_store.call("_settle")
	await _frames(6)
	print("    MEASURE ST settled: lift %s, picture at %s (laid at %s), the file says %s" % [_store.lift(),
		_reference().centre, centre, str(_store.reference.get("at"))])
	_check("ST settled: the model is back up (lift %s)" % _store.lift(), absf(_store.lift().y - (centre.y
		- float(file_at[1]))) < 0.01)
	_check("ST settled: the picture went with the model (off by %.3f from where it lay over it)"
		% _reference().centre.distance_to(centre), _reference().centre.distance_to(centre) < 0.01)
	_reference().opacity = 0.3
	_reference().call("_changed", "faded the reference picture", "opacity")
	await _frames(4)
	var kept: Dictionary = ReferenceImage.read(_store.saved_text())
	var at: Array = kept.get("at", [0, 0, 0])
	print("    MEASURE ST faded: opacity %s, the file says %s (was %s)" % [str(kept.get("opacity")), str(at),
		str(file_at)])
	_check("ST a fade after it moves nothing in the file (%s, was %s)" % [str(at), str(file_at)],
		Vector3(at[0], at[1], at[2]).distance_to(Vector3(file_at[0], file_at[1], file_at[2])) < 0.01)


# ---- carried onto another model ----------------------------------------------------------------


## A picture, hidden colours and bin sets on a bare Untitled plate (model A);
## the panel's design names it and works on; then, while it works, New (NW),
## an Open of a saved model of the person's (OP) or a session's clear_model
## (SC); the run's next design comes in. Nothing of A on the model after.
func _switched(name: String) -> void:
	var acts: Dictionary = {"NW": "New", "OP": "an Open of a saved model", "SC": "a session's clear_model"}
	print("\n%s a picture, hidden colours and bin sets on a bare plate; the design names it; %s while it works" % [
		name, acts[name]])
	var other: String = ""
	var other_sum: String = ""
	if name == "OP":
		other = await _saved_other()
		other_sum = FileAccess.get_sha256(other)
		print("    MEASURE OP the other model saved: %s sha256 %s" % [other.get_file(), other_sum])
	await _bare()
	_lay_picture("picrev %s.png" % name.to_lower())
	await _frames(6)
	var data: String = str(_store.reference.get("picture", ""))
	_store.hidden_scheme = HiddenColours.typed({"mode": "sections", "groups": [{"label": "picrev inside",
		"colour": 71, "also": [], "sections": ["picrev inside"]}]})
	_store.bin_sets = PackedStringArray(["10497-1"])
	_builder.forget_history()
	if not await _design_down(name.to_lower(), "Wall " + name, "",
			[_design_reply(name.to_lower() + "2", "Red Wall " + name, "", 3, Vector3i(0, 0, 8))]):
		await _done_api()
		return
	print("    MEASURE %s named %s; picture %s, hidden %s, bins %s" % [name, _store.title,
		not _store.reference.is_empty(), not _store.hidden_scheme.is_empty(), _store.bin_sets])
	match name:
		"NW":
			await _bar._start_new()
			await _frames(10)
		"OP":
			_main.call("_open", other)
			await _until_laid()
		"SC":
			await _say("clear_model", {})
			await _frames(10)
	print("    MEASURE %s switched: title %s, %d parts, picture shown %s, kept %s, hidden %s, bins %s" % [name,
		_store.title, _parts(), _reference().has_picture(), not _store.reference.is_empty(),
		str(_store.hidden_scheme).left(40), _store.bin_sets])
	_nothing_of(name + " switched", data)
	_api.hold_from = 2
	_api.held = false
	var until: int = Time.get_ticks_msec() + 120000
	while _ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(30)
	print("    MEASURE %s the run ended %s: title %s, %d parts, picture shown %s, history %d" % [name,
		str(_ended).left(120), _store.title, _parts(), _reference().has_picture(), _builder.history_depth()])
	_nothing_of(name + " after the run", data)
	if name == "OP":
		_check("OP the other model's file is not written while the run works (sha256 %s)"
			% FileAccess.get_sha256(other), FileAccess.get_sha256(other) == other_sum)
	# What the autosave writes of the model now.
	var wrote: String = _store.write_now()
	var auto: String = FileAccess.get_file_as_string(ModelStore.autosave())
	print("    MEASURE %s autosave %s: %d bytes, sha256 %s" % [name, str(wrote).left(60), auto.length(),
		FileAccess.get_sha256(ModelStore.autosave())])
	_check("%s the autosave of the model after holds nothing of the first (picture %s, hidden %s, bin %s)" % [
		name, _holds(auto, data), not _line_of(auto, "HIDDEN_COLOURS").is_empty(),
		not _line_of(auto, " BIN ").is_empty()], not _holds(auto, data)
		and _line_of(auto, "HIDDEN_COLOURS").is_empty() and _line_of(auto, " BIN ").is_empty())
	# Every Ctrl+Z on the model after: the first's picture only with the first.
	for n: int in 3:
		if _builder.history_depth() == 0:
			break
		await _undo()
		var shown: bool = _reference().has_picture() and str(_store.reference.get("picture", "")) == data
		print("    MEASURE %s Ctrl+Z %d: title %s, %d parts, the first's picture %s, history %d" % [name, n + 1,
			_store.title, _parts(), shown, _builder.history_depth()])
		if shown:
			_check("%s Ctrl+Z %d brings the first's picture back only with the first model (title %s)" % [
				name, n + 1, _store.title], name == "SC" and _store.title.contains("Wall"))
	await _done_api()


## Nothing of the first model's on the one on the baseplate: its picture
## (by its bytes), hidden colours, bin sets, in the view, the store and the
## file it would save.
func _nothing_of(what: String, data: String) -> void:
	var text: String = _store.saved_text()
	var picture: bool = _reference().has_picture() and str(_store.reference.get("picture", "")) == data
	_check("%s: the first model's picture is not on this one (shown %s, in its file %s)" % [what, picture,
		_holds(text, data)], not picture and not _holds(text, data))
	_check("%s: nor its hidden colours, nor its bin's sets (%s, %s)" % [what,
		str(_store.hidden_scheme).left(40), _store.bin_sets], _store.hidden_scheme.is_empty()
		and _store.bin_sets.is_empty() and _line_of(text, "HIDDEN_COLOURS").is_empty()
		and _line_of(text, " BIN ").is_empty())


## A model of the person's saved under its own name, a brick on it: its path.
func _saved_other() -> String:
	await _bare()
	_builder.held_part = "3001"
	_builder.held_color = 1
	_builder.update_preview(Vector3(-200.0, 400.0, -200.0), Vector3.DOWN)
	_builder.place()
	await _frames(4)
	_rename("Picrev Other")
	var path: String = ModelStore.saved_path(_store.title)
	await _saved(path)
	return path


## The example car, a picture laid on it, Clear; a design names it; Save;
## reopened; New.
func _example_cleared() -> void:
	print("\nCE the example car, a picture laid on it, Clear; a design; Save; reopened; New")
	await _say("clear_model", {})
	await _frames(4)
	_main.call("_open", "res://models/car.ldr")
	await _until_laid()
	_builder.forget_history()
	_lay_picture("picrev ce.png")
	await _frames(6)
	var data: String = str(_store.reference.get("picture", ""))
	var centre: Vector3 = _reference().centre
	print("    MEASURE CE laid on the car (example %s, lift %s): centre %s" % [_store.example, _store.lift(),
		centre])
	await _bar._on_clear()
	await _frames(10)
	var kept: Dictionary = ReferenceImage.read(_store.saved_text())
	print("    MEASURE CE cleared: title %s, picture shown %s at %s, the file says %s" % [_store.title,
		_reference().has_picture(), _reference().centre, str(kept.get("at", "none"))])
	_check("CE cleared: the picture stays where it lay (moved %.3f)" % _reference().centre.distance_to(centre),
		_reference().has_picture() and _reference().centre.distance_to(centre) < 0.01)
	var at: Array = kept.get("at", [0, 0, 0])
	_check("CE cleared: the file it would save puts it there (%s)" % str(at),
		str(kept.get("picture", "")) == data
		and Vector3(at[0], at[1], at[2]).distance_to(centre - _store.lift()) < 0.01)
	_builder.forget_history()
	if not await _design_down("ce", "Wall CE", ""):
		await _done_api()
		return
	await _release()
	_check("CE the design named it (%s): the picture where it lay (moved %.3f)" % [_store.title,
		_reference().centre.distance_to(centre)], _store.title.begins_with("Wall CE")
		and _reference().has_picture() and _reference().centre.distance_to(centre) < 0.01)
	var path: String = ModelStore.saved_path(_store.title)
	var text: String = await _saved(path)
	var sum: String = FileAccess.get_sha256(path)
	print("    MEASURE CE saved %s: %d bytes, sha256 %s" % [path.get_file(), text.length(), sum])
	_check("CE Save writes the picture", _holds(text, data))
	await _done_api()
	await _say("clear_model", {})
	await _frames(6)
	_main.call("_open", path)
	await _until_laid()
	print("    MEASURE CE reopened: title %s, picture at %s (laid at %s), lift %s" % [_store.title,
		_reference().centre, centre, _store.lift()])
	_check("CE reopened: the picture where it lay (moved %.3f)" % _reference().centre.distance_to(centre),
		_reference().has_picture() and _reference().centre.distance_to(centre) < 0.01)
	_check("CE reopened: its file unwritten by the open (sha256)", FileAccess.get_sha256(path) == sum)
	await _bar._start_new()
	await _frames(10)
	var auto_wrote: String = _store.write_now()
	var auto: String = FileAccess.get_file_as_string(ModelStore.autosave())
	print("    MEASURE CE New: picture shown %s, autosave %s" % [_reference().has_picture(), auto_wrote.left(40)])
	_check("CE New: no picture on the new model, nor in its autosave", not _reference().has_picture()
		and _store.reference.is_empty() and not _holds(_store.saved_text(), data) and not _holds(auto, data))


# ---- naming keeps it ----------------------------------------------------------------------------


## A picture; the design names it Wall RN; the person names it while the run
## works; the run's next design; the run kept; Ctrl+Z; Ctrl+Y.
func _renamed_midrun() -> void:
	print("\nRN a picture; the design names it; the person renames it while the run works; the next design")
	await _bare()
	_lay_picture("picrev rn.png")
	await _frames(6)
	var laid: Dictionary = _store.reference.duplicate(true)
	_builder.forget_history()
	if not await _design_down("rn", "Wall RN", "", [_design_reply("rn2", "Red Wall RN", "", 3,
			Vector3i(0, 0, 8))]):
		await _done_api()
		return
	_rename("Picrev Mine")
	await _frames(4)
	_api.hold_from = 2
	_api.held = false
	var until: int = Time.get_ticks_msec() + 120000
	while _ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(20)
	print("    MEASURE RN after the run (%s): title %s, %d parts, picture %s, history %d" % [str(_ended).left(80),
		_store.title, _parts(), _reference().has_picture(), _builder.history_depth()])
	_check("RN the person's name stands over the run's next design (%s)" % _store.title,
		_store.title == "Picrev Mine")
	_check("RN the picture stands, as laid", _reference().has_picture()
		and ReferenceImage.same(_store.reference, laid))
	var top: String = _store.saved_text()
	await _undo()
	print("    MEASURE RN Ctrl+Z: title %s, %d parts, picture %s" % [_store.title, _parts(),
		_reference().has_picture()])
	_check("RN Ctrl+Z of the run leaves the person's name (%s) and the picture" % _store.title,
		_store.title == "Picrev Mine" and _reference().has_picture()
		and ReferenceImage.same(_store.reference, laid))
	await _redo()
	_check("RN Ctrl+Y: the file as before by its bytes (%s)" % _diff(top, _store.saved_text()),
		_store.saved_text().sha256_text() == top.sha256_text())
	await _done_api()


# ---- undo and redo ------------------------------------------------------------------------------


## A picture laid as its own step; the design names it; Save; Ctrl+Z twice,
## Ctrl+Y twice; Save.
func _undo_bytes() -> void:
	print("\nUB a picture laid (its own step); the design names it; Save; Ctrl+Z x2; Ctrl+Y x2; Save")
	await _bare()
	_lay_picture("picrev ub.png")
	await _frames(6)
	var laid: Dictionary = _store.reference.duplicate(true)
	if not await _design_down("ub", "Wall UB", ""):
		await _done_api()
		return
	await _release()
	var title: String = _store.title
	var path: String = ModelStore.saved_path(title)
	var text: String = await _saved(path)
	var sum: String = FileAccess.get_sha256(path)
	var top: String = _store.saved_text()
	print("    MEASURE UB saved %s: %d bytes, sha256 %s, picture in it %s" % [path.get_file(), text.length(),
		sum, ReferenceImage.same(ReferenceImage.read(text), laid)])
	_check("UB Save writes the picture as laid", ReferenceImage.same(ReferenceImage.read(text), laid))
	await _undo()
	print("    MEASURE UB Ctrl+Z: title %s, %d parts, picture %s" % [_store.title, _parts(),
		_reference().has_picture()])
	_check("UB Ctrl+Z of the run takes its parts and name (%s, %d parts) and never the picture" % [
		_store.title, _parts()], _parts() == 0 and _store.title == ModelStore.UNTITLED
		and _reference().has_picture() and ReferenceImage.same(_store.reference, laid))
	await _undo()
	_check("UB Ctrl+Z again takes the picture (its step)", not _reference().has_picture()
		and _store.reference.is_empty())
	await _redo()
	_check("UB Ctrl+Y lays it again as laid", _reference().has_picture()
		and ReferenceImage.same(_store.reference, laid))
	await _redo()
	var again: String = _store.saved_text()
	_check("UB Ctrl+Y again: the model as saved, by its bytes (%s)" % _diff(top, again),
		again.sha256_text() == top.sha256_text())
	var said: String = await _save()
	print("    MEASURE UB saved again (%s): %s sha256 %s" % [said, path.get_file(), FileAccess.get_sha256(path)])
	_check("UB Save writes the same bytes to the same file", said == "saved"
		and FileAccess.get_sha256(path) == sum)
	await _done_api()


## A picture laid; the design names it; the person moves it while the run
## works; the run kept; Ctrl+Z three times, Ctrl+Y three times. With
## [param lifted], on a model opened from a file called Untitled that its
## file lifted, its parts taken off by hand first.
func _moved_midrun(lifted: bool) -> void:
	var name: String = "LF" if lifted else "MV"
	print("\n%s a picture laid; the design names it; the person moves it while the run works%s" % [name,
		"; a lifted Untitled file" if lifted else ""])
	if lifted:
		if not await _lifted_bare(name):
			return
	else:
		await _bare()
	_lay_picture("picrev %s.png" % name.to_lower())
	await _frames(6)
	var laid_at: Vector3 = _reference().centre
	var laid: Dictionary = _store.reference.duplicate(true)
	var lift_before: Vector3 = _store.lift()
	if not await _design_down(name.to_lower(), "Wall " + name, ""):
		await _done_api()
		return
	print("    MEASURE %s named %s: lift %s -> %s, picture at %s (laid at %s)" % [name, _store.title,
		lift_before, _store.lift(), _reference().centre, laid_at])
	_check("%s named: the picture where it lay (moved %.3f)" % [name, _reference().centre.distance_to(laid_at)],
		_reference().has_picture() and _reference().centre.distance_to(laid_at) < 0.01)
	_move_picture(Vector3(40.0, 0.0, 20.0))
	await _frames(4)
	var moved_at: Vector3 = _reference().centre
	await _release()
	var top: String = _store.saved_text()
	await _undo()
	print("    MEASURE %s Ctrl+Z (the run): title %s, lift %s, picture at %s (moved to %s)" % [name, _store.title,
		_store.lift(), _reference().centre, moved_at])
	_check("%s Ctrl+Z of the run leaves the picture where the person moved it (off by %.3f)" % [name,
		_reference().centre.distance_to(moved_at)], _reference().has_picture()
		and _reference().centre.distance_to(moved_at) < 0.01)
	await _undo()
	print("    MEASURE %s Ctrl+Z (the move): picture at %s (laid at %s)" % [name, _reference().centre, laid_at])
	_check("%s Ctrl+Z of the move puts the picture back where it was laid (off by %.3f)" % [name,
		_reference().centre.distance_to(laid_at)], _reference().has_picture()
		and _reference().centre.distance_to(laid_at) < 0.01)
	_check("%s ...and the file would keep it as laid (%s, laid %s)" % [name,
		str(_store.reference.get("at", "none")), str(laid.get("at"))],
		ReferenceImage.same(_store.reference, laid))
	await _undo()
	_check("%s Ctrl+Z of the lay takes the picture" % name, not _reference().has_picture())
	await _redo()
	_check("%s Ctrl+Y lays it where it was laid (off by %.3f)" % [name, _reference().centre.distance_to(laid_at)],
		_reference().has_picture() and _reference().centre.distance_to(laid_at) < 0.01)
	await _redo()
	_check("%s Ctrl+Y moves it where it was moved (off by %.3f)" % [name,
		_reference().centre.distance_to(moved_at)], _reference().centre.distance_to(moved_at) < 0.01)
	await _redo()
	var again: String = _store.saved_text()
	print("    MEASURE %s Ctrl+Y x3: title %s, picture at %s; file %s" % [name, _store.title, _reference().centre,
		_diff(top, again)])
	_check("%s Ctrl+Y x3: the picture where it was moved (off by %.3f), the file as before (%s)" % [name,
		_reference().centre.distance_to(moved_at), _diff(top, again)],
		_reference().centre.distance_to(moved_at) < 0.01 and again.sha256_text() == top.sha256_text())
	await _done_api()


## The lifted model; the design names it; the picture laid while the run
## works; the run kept; Ctrl+Z twice, Ctrl+Y twice.
func _laid_midrun_lifted() -> void:
	print("\nLF0 a lifted Untitled file emptied by hand; the design names it; a picture laid while the run works")
	if not await _lifted_bare("LF0"):
		return
	if not await _design_down("lf0", "Wall LF0", ""):
		await _done_api()
		return
	_lay_picture("picrev lf0.png")
	await _frames(6)
	var laid_at: Vector3 = _reference().centre
	await _release()
	var top: String = _store.saved_text()
	await _undo()
	print("    MEASURE LF0 Ctrl+Z (the run): title %s, lift %s, picture %s at %s (laid at %s)" % [_store.title,
		_store.lift(), _reference().has_picture(), _reference().centre, laid_at])
	_check("LF0 Ctrl+Z of the run leaves the picture where it lies (off by %.3f)"
		% _reference().centre.distance_to(laid_at), _reference().has_picture()
		and _reference().centre.distance_to(laid_at) < 0.01)
	await _undo()
	_check("LF0 Ctrl+Z of the lay takes the picture", not _reference().has_picture())
	await _redo()
	print("    MEASURE LF0 Ctrl+Y (the lay): picture at %s (laid at %s), lift %s" % [_reference().centre, laid_at,
		_store.lift()])
	_check("LF0 Ctrl+Y lays it where it was laid (off by %.3f)" % _reference().centre.distance_to(laid_at),
		_reference().has_picture() and _reference().centre.distance_to(laid_at) < 0.01)
	await _redo()
	var again: String = _store.saved_text()
	_check("LF0 Ctrl+Y x2: the picture where it was laid (off by %.3f), the file as before (%s)" % [
		_reference().centre.distance_to(laid_at), _diff(top, again)],
		_reference().centre.distance_to(laid_at) < 0.01 and again.sha256_text() == top.sha256_text())
	await _done_api()


## A file called Untitled from another program (its brick's origin on the
## ground, so it is lifted 24 LDU to stand on it), opened; its part taken off
## by the person (Select all, Delete). False when it could not be made.
func _lifted_bare(name: String) -> bool:
	await _say("clear_model", {})
	await _frames(4)
	var path: String = "user://picrev_lifted_%s.ldr" % name.to_lower()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("0 Untitled\r\n0 Name: picrev_lifted.ldr\r\n0 Author: Someone Else\r\n"
		+ "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n")
	file.close()
	_main.call("_open", ProjectSettings.globalize_path(path))
	await _until_laid()
	_main.set("_sample_untouched", false)
	_shell.run("select_all")
	await _frames(4)
	_shell.run("delete")
	await _frames(10)
	print("    MEASURE %s opened and emptied: title %s, %d parts, lift %s, history %d" % [name, _store.title,
		_parts(), _store.lift(), _builder.history_depth()])
	return _check("%s an Untitled file, lifted, its parts off (title %s, %d parts, lift %s)" % [name,
		_store.title, _parts(), _store.lift()], _store.title == ModelStore.UNTITLED and _parts() == 0
		and _store.lift() != Vector3.ZERO)


## The picture moved by [param by] as the person's drag lets it go
## (ReferenceImage's release: _kept after the drag).
func _move_picture(by: Vector3) -> void:
	var picture: ReferenceImage = _reference()
	picture.centre += by
	picture.call("_changed", "moved the reference picture")


# ---- the bytes ----------------------------------------------------------------------------------


## Picture, hidden colours and bin sets; the design kept ([param bare]: named
## and Stopped before a part); the autosave written; restored as a reload
## restores it.
func _autosaved(bare: bool) -> void:
	var name: String = "AS0" if bare else "AS"
	print("\n%s picture, hidden colours and bins; the design %s; the autosave restored" % [name,
		"named it and was stopped before a part" if bare else "kept"])
	await _bare()
	_lay_picture("picrev %s.png" % name.to_lower())
	await _frames(6)
	var laid: Dictionary = _store.reference.duplicate(true)
	_store.hidden_scheme = HiddenColours.typed({"mode": "sections", "groups": [{"label": "picrev inside",
		"colour": 71, "also": [], "sections": ["picrev inside"]}]})
	_store.bin_sets = PackedStringArray(["10497-1"])
	var scheme: String = JSON.stringify(_store.hidden_scheme)
	_builder.forget_history()
	if bare:
		if not await _design_held(name.to_lower(), "Wall " + name):
			await _done_api()
			return
		_assistant.cancel()
		await _frames(20)
		_api.held = false
		await _frames(10)
	else:
		if not await _design_down(name.to_lower(), "Wall " + name, ""):
			await _done_api()
			return
		await _release()
	var title: String = _store.title
	print("    MEASURE %s named %s, %d parts: picture %s, hidden %s, bins %s" % [name, title, _parts(),
		ReferenceImage.same(_store.reference, laid), JSON.stringify(_store.hidden_scheme) == scheme,
		_store.bin_sets])
	_check("%s named %s: picture, hidden colours and bins kept" % [name, title],
		ReferenceImage.same(_store.reference, laid) and JSON.stringify(_store.hidden_scheme) == scheme
		and _store.bin_sets == PackedStringArray(["10497-1"]))
	_store.write_now()
	await _frames(4)
	var auto: String = FileAccess.get_file_as_string(ModelStore.autosave())
	print("    MEASURE %s autosave: %d bytes, sha256 %s; picture %s, hidden line %s, bin line %s" % [name,
		auto.length(), FileAccess.get_sha256(ModelStore.autosave()),
		ReferenceImage.same(ReferenceImage.read(auto), laid), not _line_of(auto, "HIDDEN_COLOURS").is_empty(),
		not _line_of(auto, " BIN ").is_empty()])
	_check("%s the autosave holds the picture, the hidden colours and the bins" % name,
		ReferenceImage.same(ReferenceImage.read(auto), laid) and not _line_of(auto, "HIDDEN_COLOURS").is_empty()
		and not _line_of(auto, " BIN ").is_empty())
	await _done_api()
	# A reload: the model in memory gone, the autosave's bytes as written,
	# then the start's restore. Nothing written while it is put away.
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(ModelStore.autosave())
	_store.keeps = false
	await _say("clear_model", {})
	await _frames(4)
	print("    MEASURE %s put away: title %s, %d parts, picture %s, hidden %s, bins %s" % [name, _store.title,
		_parts(), _reference().has_picture(), str(_store.hidden_scheme).left(20), _store.bin_sets])
	var back_file: FileAccess = FileAccess.open(ModelStore.autosave(), FileAccess.WRITE)
	back_file.store_buffer(bytes)
	back_file.close()
	_store.keeps = true
	var back: int = _store.restore()
	await _until_laid()
	await _frames(4)
	print("    MEASURE %s restored (%d): title %s, %d parts, picture %s (shown %s), hidden %s, bins %s" % [name,
		back, _store.title, _parts(), ReferenceImage.same(_store.reference, laid), _reference().has_picture(),
		str(_store.hidden_scheme).left(40), _store.bin_sets])
	_check("%s restored: named %s, the picture back as laid" % [name, _store.title], _store.title == title
		and ReferenceImage.same(_store.reference, laid))
	_check("%s restored: hidden colours and bins back (%s, %s)" % [name, str(_store.hidden_scheme).left(40),
		_store.bin_sets], JSON.stringify(_store.hidden_scheme) == scheme
		and _store.bin_sets == PackedStringArray(["10497-1"]))


# ---- the model and the run ----------------------------------------------------------------------


## A bare Untitled baseplate, no history.
func _bare() -> void:
	await _say("clear_model", {})
	await _frames(4)
	_main.set("_sample_untouched", false)
	_shell.run("floor_32")
	await _frames(6)
	_builder.forget_history()
	print("    bare: title %s, %d parts, floor %s, picture %s" % [_store.title, _parts(),
		_store.model_floor.whole_words(), _reference().has_picture()])


func _design_reply(id: String, name: String, floor: String, wide: int,
		at: Vector3i = Vector3i.ZERO) -> Dictionary:
	var wall: Array = []
	for x: int in wide:
		wall.append({"part": "3001", "color": 4, "x": at.x + x * 4, "y": at.y, "z": at.z})
	var input: Dictionary = {"name": name, "description": "a short red wall", "bricks": wall}
	if not floor.is_empty():
		input["floor"] = floor
	return {"content": [{"type": "tool_use", "id": "toolu_probe_picrev_" + id, "name": "submit_design",
		"input": input}], "stop_reason": "tool_use"}


func _start_api(replies: Array, hold_from: int) -> void:
	_assistant.forget_built()
	_assistant.forget_conversation()
	_api = _Api.new()
	root.add_child(_api)
	_assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % _api.port
	_assistant.stream_replies = false
	_ended = []
	_api.replies = replies
	_api.hold_from = hold_from
	_api.held = true
	var chat: ChatPanel = _main.get("_chat")
	chat._input.text = "a short red wall"
	chat._sketch_first.button_pressed = false
	chat._on_send()


## The panel's design called [param title] down, its run waiting on the API
## after it ([param more] answered once let through). False when it never stood.
func _design_down(id: String, title: String, floor: String, more: Array = []) -> bool:
	var count: int = _world.brick_count()
	_start_api([_design_reply(id, title, floor, 4)] + more, 1)
	var until: int = Time.get_ticks_msec() + 240000
	while _ended.is_empty() and _api.waiting == 0 and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)
	var laid: int = _world.brick_count() - count
	print("    MEASURE design down: %d laid, title %s, run %s, held requests %d, history %d" % [laid,
		_store.title, "ended" if not _ended.is_empty() else "at work", _api.waiting, _builder.history_depth()])
	return _check("the design stands, its run at work (laid %d, ended %s)" % [laid, str(_ended)],
		_ended.is_empty() and laid > 0)


## The panel's design asked for, its first request held: the model named for
## the brief, nothing laid.
func _design_held(id: String, title: String) -> bool:
	_start_api([_design_reply(id, title, "", 4)], 0)
	var until: int = Time.get_ticks_msec() + 240000
	while _ended.is_empty() and _api.waiting == 0 and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)
	print("    MEASURE design asked: title %s, %d parts, held requests %d" % [_store.title, _parts(), _api.waiting])
	return _check("the design is asked for, its run waiting (title %s)" % _store.title,
		_ended.is_empty() and _api.waiting > 0 and _store.title != ModelStore.UNTITLED)


func _release() -> void:
	_api.held = false
	var until: int = Time.get_ticks_msec() + 240000
	while _ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(20)
	_check("the run ended well (%s)" % str(_ended).left(120), not _ended.is_empty() and bool(_ended[0][0]))


func _done_api() -> void:
	if _api != null:
		_api.held = false
		await _frames(4)
		_api.queue_free()
		_api = null
		await _frames(4)


# ---- helpers ------------------------------------------------------------------------------------


func _reference() -> ReferenceImage:
	return _main.get("_reference")


## A picture to build over taken as the chooser hands it on, its own colour
## each time, so its bytes say which it is.
func _lay_picture(called: String) -> void:
	_colour += 1
	var image := Image.create(64, 48, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.1 + 0.07 * (_colour % 10), 0.5, 0.9 - 0.06 * (_colour % 10)))
	image.fill_rect(Rect2i(4 + _colour, 8, 24, 16), Color(0.9, 0.3, 0.1))
	_reference().take(image, called)
	var dialog: Variant = _reference().get("_dialog")
	if dialog is Window:
		(dialog as Window).hide()


## The person names the model in the bar's field, as typing does.
func _rename(name: String) -> void:
	var field: LineEdit = _bar.get("_name")
	field.text = name
	field.text_changed.emit(name)


func _holds(text: String, data: String) -> bool:
	return not data.is_empty() and text.contains(data.left(160))


func _parts() -> int:
	return _world.brick_count() - _store.scenery.size()


func _line_of(text: String, word: String) -> String:
	for line: String in text.split("\n"):
		if line.begins_with("0 !BRICKWORKS") and line.contains(word):
			return line.strip_edges()
	return ""


func _until_laid() -> void:
	var until: int = Time.get_ticks_msec() + 60000
	await _frames(4)
	while (_store.laying or not _store.awaited.is_empty()) and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)


## The bar's Save, then the file's text.
func _saved(path: String) -> String:
	print("    save: " + await _save())
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## The person's Save (ModelBar._on_save); a question it asks is cancelled
## with its own Cancel button after 300 frames.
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
		(_bar.get("_ask_name") as ConfirmationDialog).get_cancel_button().pressed.emit()
		for _n: int in 60:
			if not done.is_empty():
				break
			await process_frame
		await _frames(4)
		return "asked a name, cancelled (%s)" % [done]
	await _frames(4)
	return "saved" if bool(done[0]) else "not saved: " + str(_bar.call("status_text")).left(80)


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


func _undo() -> void:
	var depth: int = _builder.history_depth()
	_key(KEY_Z)
	for _n: int in 600:
		await process_frame
		if _builder.history_depth() < depth:
			break
	await _frames(8)


func _redo() -> void:
	var depth: int = _builder.history_depth()
	_key(KEY_Y)
	for _n: int in 600:
		await process_frame
		if _builder.history_depth() > depth:
			break
	await _frames(8)


## Ctrl and a key, as the person presses them. A window up over the app
## takes every key instead: said as a FAIL of its own.
func _key(code: Key) -> void:
	root.gui_release_focus()
	for sub: Window in root.get_embedded_subwindows():
		if sub.visible and not Tooltips.is_tooltip(sub):
			_check("the person's key reaches the app (\"%s\" is up over it)" % sub.title, false)
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.ctrl_pressed = true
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
	if _api != null:
		_api.queue_free()
	OwnKey._this_visit = ""
	DirAccess.remove_absolute(CollectionStore.where)
	print("picrev_probe: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	if _main != null:
		_main.queue_free()
		await process_frame
	quit(0 if _failures == 0 else 1)
