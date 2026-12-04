## picdrop: what the person put on a bare model stays on it when a design
## names it. A picture to build over laid on a bare Untitled baseplate went
## the moment the panel's design named the model (ModelStore.begin, reference
## = {}): ukrev5's RP0, measured then, checked here. Runs the same on pre261.
##
##   godot --path . --resolution 1280x800 --script src/dev/picdrop_probe.gd -- --pd=sp,sd --pictures=DIR
##   godot --headless --path . --script src/dev/picdrop_probe.gd -- --headless-ok
##   PROBE_SIZE=390x844 tools/probe.sh picdrop_probe -- --pd=sp,sd --phone --pictures=DIR   a phone
##
##   rp0  (ukrev5's) a picture laid on a bare Untitled baseplate, then the panel's
##        design names it "Wall"; Stop: the picture shown and kept, as laid, and in
##        the file the model would save
##   rp   (ukrev5's) a bare Untitled baseplate, the design down, the person lays a
##        picture while the run works; Stop: the picture stands
##   rk   rp0's start, the run kept: the picture stands; Save writes it (the file's
##        sha256 said), and reopened the picture is back as laid; Undo of the run
##        gives the name back and leaves the picture, Redo names it again
##   rr   a picture laid while the run works, after its first design named the
##        model "Wall"; the run's next design names it "Red Wall": the picture stands
##   ru   a picture laid while the run works; the run kept; Ctrl+Z takes the run's
##        step and leaves the picture (its own step is beneath); Ctrl+Z again takes
##        the picture; Ctrl+Y twice: both back, the file as before by its bytes
##   hb   hidden colours and the bin's sets on an untitled model of the person's, a
##        part on it; the design names it: both kept, and their lines in the file
##   ce   the example car with a picture laid on it, Clear: the picture stays where
##        it lay (Clear leaves it on a model of the person's own), the name goes
##   sp   Simple's Start from a picture: the picture laid in plates; Describe it is
##        refused on a plate with parts; in Full the panel's design goes beside and
##        names it: every plate stands, Save writes them (sha256 said), reopened
##   sd   a picture to build over laid in Full on a bare plate, then Simple's
##        Describe it: its design names the model; the picture stands, in the file
##
## Every act of the person's is the app's own: ReferenceImage.take as the
## picture chooser calls it, the panel's send (ChatPanel._on_send), Simple's
## SimpleStart.take_picture and describe as its buttons call them (headless,
## Simple's buttons are its calls: memory headless-simple-probe-input), the
## bar's Save and Clear, a real Ctrl+Z through Input. Two are set as the app's
## own line sets them: hidden colours as HiddenColoursPanel.apply_plan keeps
## its plan's scheme, and the bin's sets as a restore reads them from a file
## before the bin is opened (store.bin_sets). The design's run goes through a
## stand-in Messages API on picdrop's ports (14060-14069).
extends SceneTree

const CHAT := "probe-picdrop-chat"
const KEY := "sk-ant-probe-picdrop-00000000000000000000000000000000000000"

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
var _pictures: String = ""
var _size: String = "headless"


## The Messages API, stood in for (ukrev5's): each request answered with the
## next of [member replies]; from the [member hold_from]th on, none answered
## while [member held].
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
		for wanted: int in range(14060, 14070):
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
	var phone: bool = false
	var parts := PackedStringArray(["rp0", "rp", "rk", "rr", "ru", "hb", "ce", "sp", "sd"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pd="):
			parts = arg.trim_prefix("--pd=").split(",")
		elif arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg == "--phone":
			phone = true
	if DisplayServer.get_name() != "headless":
		var window: Vector2i = DisplayServer.window_get_size()
		_size = "%dx%d" % [window.x, window.y]
	else:
		_pictures = ""
	if not _pictures.is_empty():
		DirAccess.make_dir_recursive_absolute(_pictures)
	# No site: nothing here reaches the network but the stand-in.
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Phone._on = 1 if phone else 0
	SaveTo.native = false
	Account.where = "user://probe_picdrop_session.json"
	Account._clear()
	CollectionStore.where = "user://probe_picdrop_collection.json"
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
	_assistant.finished.connect(func(ok: bool, summary: String) -> void: _ended.append([ok, summary]))
	Assistant.brickbench = false
	OwnKey._this_visit = KEY
	ShellPrefs.put("assistant", "on")
	print("picdrop_probe: %s, %s; store %s" % [_size, "phone" if phone else "desktop",
		"names for work (ModelStore.name_for_work)" if _store.has_method("name_for_work")
		else "begins a model to name it (pre261)"])
	if "rp0" in parts:
		await _picture_before(false)
	if "rp" in parts:
		await _picture_midrun()
	if "rk" in parts:
		await _picture_before(true)
	if "rr" in parts:
		await _picture_then_renamed()
	if "ru" in parts:
		await _picture_undo()
	if "hb" in parts:
		await _hidden_and_bin()
	if "ce" in parts:
		await _example_cleared()
	if "sp" in parts:
		await _simple_picture()
	if "sd" in parts:
		await _simple_describe()
	_quit()


# ---- the cases ----------------------------------------------------------------------------------


## A picture laid on a bare Untitled baseplate, then the panel's design: Stop
## (rp0, ukrev5's) or the run kept, Save, reopen, Undo and Redo (rk).
func _picture_before(kept: bool) -> void:
	var name: String = "RK" if kept else "RP0"
	print("\n%s a picture laid on a bare Untitled baseplate, then the panel's design names it; %s" % [name,
		"the run kept, Save, reopened, Undo, Redo" if kept else "Stop"])
	await _bare()
	_lay_picture("picdrop %s.png" % name.to_lower())
	await _frames(6)
	_builder.forget_history()
	var laid: Dictionary = _store.reference.duplicate(true)
	_check("%s the picture is laid on the bare baseplate (shown %s, kept %s)" % [name,
		_reference().has_picture(), not laid.is_empty()], _reference().has_picture() and not laid.is_empty())
	if not await _design_down(name.to_lower(), "none"):
		return
	_check("%s the design names the model Wall (title %s)" % [name, _store.title],
		_store.title.begins_with("Wall"))
	_check("%s named: the person's picture is still shown and kept, as laid (shown %s, kept %s)" % [name,
		_reference().has_picture(), ReferenceImage.same(_store.reference, laid)],
		_reference().has_picture() and ReferenceImage.same(_store.reference, laid))
	if not kept:
		_assistant.cancel()
		await _frames(20)
		_api.held = false
		await _frames(10)
		print("    MEASURE RP0 stopped (title %s): shown %s, kept %s" % [_store.title,
			_reference().has_picture(), not _store.reference.is_empty()])
		_check("RP0 stopped: the picture stands, shown and kept as laid",
			_reference().has_picture() and ReferenceImage.same(_store.reference, laid))
		_check("RP0 stopped: the file the model would save keeps the picture as laid",
			ReferenceImage.same(ReferenceImage.read(_store.saved_text()), laid))
		await _done_api()
		return
	await _release()
	_check("RK the run kept: the picture stands, shown and kept as laid (shown %s)" % _reference().has_picture(),
		_reference().has_picture() and ReferenceImage.same(_store.reference, laid))
	var parts: int = _parts()
	var path: String = ModelStore.saved_path(_store.title)
	var text: String = await _saved(path)
	print("    MEASURE RK saved %s: %d bytes, %d parts, sha256 %s" % [path.get_file(), text.length(), parts,
		FileAccess.get_sha256(path)])
	_check("RK Save writes the picture as laid", ReferenceImage.same(ReferenceImage.read(text), laid))
	_check("RK ...and every part of the design (%d)" % parts, _brick_lines(text) == parts and parts > 0)
	await _done_api()
	# Reopened, as the person opens it again.
	await _say("clear_model", {})
	await _frames(6)
	print("    MEASURE RK a session's clear_model (starting over): picture shown %s" % _reference().has_picture())
	_main.call("_open", path)
	await _until_laid()
	print("    MEASURE RK reopened: title %s, %d parts, picture shown %s" % [_store.title, _parts(),
		_reference().has_picture()])
	_check("RK reopened: the picture is back as laid, shown", _reference().has_picture()
		and ReferenceImage.same(_store.reference, laid))
	_check("RK reopened: every part (%d of %d)" % [_parts(), parts], _parts() == parts)


## ukrev5's RP: a bare Untitled baseplate; the design down; the person lays a
## picture to build over while the run works; Stop.
func _picture_midrun() -> void:
	print("\nRP a bare Untitled baseplate; the design down; the person lays a picture to build over while the run works; Stop")
	await _bare()
	if not await _design_down("rp", "none"):
		return
	var depth: int = _builder.history_depth()
	_lay_picture("picdrop rp.png")
	await _frames(6)
	print("    MEASURE RP picture laid mid-run: shown %s, kept %s, history %d -> %d, newest \"%s\"" % [
		_reference().has_picture(), not _store.reference.is_empty(), depth, _builder.history_depth(),
		str(_builder.last_step().get("words", "?")).left(60)])
	_check("RP the person's picture is laid mid-run", _reference().has_picture() and not _store.reference.is_empty())
	_assistant.cancel()
	await _frames(20)
	_api.held = false
	await _frames(10)
	var text: String = _store.saved_text()
	print("    MEASURE RP stopped: title %s, shown %s, kept %s, file has REFERENCE %s, history %d" % [_store.title,
		_reference().has_picture(), not _store.reference.is_empty(), text.contains("REFERENCE"),
		_builder.history_depth()])
	_check("RP stopped: the person's picture stands, shown and kept (shown %s, kept %s)" % [
		_reference().has_picture(), not _store.reference.is_empty()],
		_reference().has_picture() and not _store.reference.is_empty())
	_check("RP stopped: the file the model would save keeps the picture", text.contains("REFERENCE"))
	await _done_api()


## The run's first design names it Wall; the person lays a picture while the
## run works; its next design names it Red Wall; the run kept.
func _picture_then_renamed() -> void:
	print("\nRR the design names it Wall; the person lays a picture while the run works; the next design names it Red Wall")
	await _bare()
	if not await _design_down("rr", "none", [_design_reply("rr2", "Red Wall", "none", 5)]):
		return
	_lay_picture("picdrop rr.png")
	await _frames(6)
	var laid: Dictionary = _store.reference.duplicate(true)
	_check("RR the picture is laid mid-run under the name %s" % _store.title, not laid.is_empty())
	_api.hold_from = 2
	var until: int = Time.get_ticks_msec() + 120000
	while _store.title != "Red Wall" and _ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)
	if not _check("RR the run's next design named it Red Wall (title %s)" % _store.title,
			_store.title == "Red Wall"):
		await _done_api()
		return
	_check("RR renamed: the picture stands, shown and kept as laid (shown %s, kept %s)" % [
		_reference().has_picture(), not _store.reference.is_empty()],
		_reference().has_picture() and ReferenceImage.same(_store.reference, laid))
	await _release()
	_check("RR the run kept: the picture stands", _reference().has_picture()
		and ReferenceImage.same(_store.reference, laid))
	_check("RR the file the model would save keeps the picture as laid",
		ReferenceImage.same(ReferenceImage.read(_store.saved_text()), laid))
	await _done_api()


## A picture laid while the run works; the run kept; Ctrl+Z, Ctrl+Z, Ctrl+Y,
## Ctrl+Y.
func _picture_undo() -> void:
	print("\nRU a picture laid while the run works; the run kept; Ctrl+Z twice, Ctrl+Y twice")
	await _bare()
	var floor: int = _builder.history_depth()
	if not await _design_down("ru", "none"):
		return
	_lay_picture("picdrop ru.png")
	await _frames(6)
	var laid: Dictionary = _store.reference.duplicate(true)
	await _release()
	var title: String = _store.title
	var top: String = _store.saved_text()
	var depth: int = _builder.history_depth()
	print("    MEASURE RU kept: title %s, history %d (floor %d), %d parts, picture %s" % [title, depth, floor,
		_parts(), not _store.reference.is_empty()])
	_check("RU the run kept, named %s, the picture standing" % title, _reference().has_picture()
		and ReferenceImage.same(_store.reference, laid))
	await _undo()
	print("    MEASURE RU Ctrl+Z: title %s, history %d, %d parts, picture shown %s" % [_store.title,
		_builder.history_depth(), _parts(), _reference().has_picture()])
	_check("RU Ctrl+Z takes the run's step: its parts off, the name back (%s, %d parts)" % [_store.title,
		_parts()], _store.title == ModelStore.UNTITLED and _parts() == 0)
	_check("RU ...and leaves the picture, whose own step is beneath (shown %s, kept %s)" % [
		_reference().has_picture(), not _store.reference.is_empty()],
		_reference().has_picture() and ReferenceImage.same(_store.reference, laid))
	await _undo()
	_check("RU Ctrl+Z again takes the picture (its own step): shown %s" % _reference().has_picture(),
		not _reference().has_picture() and _store.reference.is_empty())
	await _redo()
	_check("RU Ctrl+Y lays it again", _reference().has_picture() and ReferenceImage.same(_store.reference, laid))
	await _redo()
	var again: String = _store.saved_text()
	print("    MEASURE RU Ctrl+Y twice: title %s, history %d, %d parts; file %s" % [_store.title,
		_builder.history_depth(), _parts(), _diff(top, again)])
	_check("RU Ctrl+Y again: the run's parts, its name and the picture, the file as before by its bytes (%s)"
		% _diff(top, again), _store.title == title and again.sha256_text() == top.sha256_text()
		and _reference().has_picture())


## Hidden colours and the bin's sets on an untitled model of the person's
## with a part on it; the panel's design names it.
func _hidden_and_bin() -> void:
	print("\nHB hidden colours and the bin's sets on an untitled model with a part; the design names it")
	await _bare()
	_builder.held_part = "3001"
	_builder.held_color = 4
	_builder.update_preview(Vector3(-200.0, 400.0, -200.0), Vector3.DOWN)
	_check("HB the person puts a brick down", _builder.place() != 0)
	await _frames(4)
	_store.hidden_scheme = HiddenColours.typed({"mode": "sections", "groups": [{"label": "picdrop inside",
		"colour": 71, "also": [], "sections": ["picdrop inside"]}]})
	_store.bin_sets = PackedStringArray(["10497-1"])
	_builder.forget_history()
	var scheme: Dictionary = _store.hidden_scheme.duplicate(true)
	var before: String = _store.saved_text()
	var hidden_line: String = _line_of(before, "HIDDEN_COLOURS")
	var bin_line: String = _line_of(before, " BIN ")
	print("    MEASURE HB before: title %s, %d parts, lines \"%s\" \"%s\"" % [_store.title, _parts(),
		hidden_line.left(60), bin_line.left(60)])
	_check("HB the model holds hidden colours and the bin's sets, both in its file",
		not hidden_line.is_empty() and not bin_line.is_empty())
	if not await _design_down("hb", "none"):
		return
	await _release()
	var after: String = _store.saved_text()
	print("    MEASURE HB named %s: hidden %s, bin %s" % [_store.title, str(_store.hidden_scheme).left(60),
		_store.bin_sets])
	_check("HB the design named it (title %s)" % _store.title, _store.title.begins_with("Wall"))
	_check("HB named: its hidden colours kept (%s)" % str(_store.hidden_scheme).left(50),
		JSON.stringify(_store.hidden_scheme) == JSON.stringify(scheme))
	_check("HB named: its bin's sets kept (%s)" % _store.bin_sets, _store.bin_sets == PackedStringArray(["10497-1"]))
	_check("HB the file the model would save keeps both lines as they were",
		_line_of(after, "HIDDEN_COLOURS") == hidden_line and _line_of(after, " BIN ") == bin_line)
	await _done_api()


## The example car, a picture laid on it, Clear.
func _example_cleared() -> void:
	print("\nCE the example car, a picture laid on it, the bar's Clear")
	await _say("clear_model", {})
	await _frames(4)
	_main.call("_open", "res://models/car.ldr")
	await _until_laid()
	_builder.forget_history()
	_check("CE the example car is open (example %s, %d parts)" % [_store.example, _parts()],
		_store.example and _parts() > 0)
	_lay_picture("picdrop ce.png")
	await _frames(6)
	var centre: Vector3 = _reference().centre
	var picture: String = str(_store.reference.get("picture", ""))
	print("    MEASURE CE laid: centre %s, lift %s" % [centre, _store.lift()])
	await _bar._on_clear()
	await _frames(10)
	var after: String = _store.saved_text()
	print("    MEASURE CE cleared: title %s, example %s, %d parts, picture shown %s at %s" % [_store.title,
		_store.example, _parts(), _reference().has_picture(), _reference().centre])
	_check("CE cleared: the parts gone, the name not the example's (%s, %d parts)" % [_store.title, _parts()],
		_parts() == 0 and not _store.example and _store.title == ModelStore.UNTITLED)
	_check("CE cleared: the person's picture stays, shown, where it lay (moved %.3f)"
		% _reference().centre.distance_to(centre),
		_reference().has_picture() and _reference().centre.distance_to(centre) < 0.01)
	_check("CE the file the model would save keeps the picture",
		str(ReferenceImage.read(after).get("picture", "")) == picture and not picture.is_empty())


## Simple's Start from a picture; Describe it on the plate it laid; the
## panel's design in Full; Save; reopened.
func _simple_picture() -> void:
	print("\nSP Simple's Start from a picture, then a design in Full names the model; Save; reopened")
	await _bare()
	_main.call("use_controls", &"simple")
	var layer: SimpleLayer = _main.get("_simple")
	var start: SimpleStart = layer.start()
	await _frames(10)
	if not start.plate_empty():
		_shell.run("new")
		await _frames(10)
	await _shot("sp_0_empty")
	start.take_picture(_test_picture(), "png")
	var until: int = Time.get_ticks_msec() + 60000
	await process_frame
	while start.busy() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)
	var plates: int = int(start.last_laid.get("plates", 0))
	var laid: PackedStringArray = _part_words()
	print("    MEASURE SP laid: %d plates, studs %s, title %s, floor %s" % [plates,
		str(start.last_laid.get("studs")), _store.title, _store.model_floor.whole_words()])
	_check("SP Start from a picture lays it in plates, the model untitled (%d plates, %s)" % [plates,
		_store.title], plates > 0 and _parts() == plates and _store.title == ModelStore.UNTITLED)
	await _shot("sp_1_laid")
	var why: String = start.describe("a frame round it")
	print("    MEASURE SP Describe it on the plate it laid: \"%s\"" % why)
	_check("SP Describe it is refused on a plate with parts, with words (\"%s\")" % why,
		not why.is_empty() and not start.busy())
	_main.call("use_controls", &"full")
	await _frames(10)
	if not await _design_down("sp", "", [], Vector3i(0, 1, 0)):
		return
	await _release()
	var named: PackedStringArray = _part_words()
	var kept: int = 0
	for one: String in laid:
		if named.has(one):
			kept += 1
	print("    MEASURE SP named %s: %d parts (%d plates of %d where they were), floor %s" % [_store.title,
		_parts(), kept, laid.size(), _store.model_floor.whole_words()])
	_check("SP the design named it (title %s)" % _store.title, _store.title.begins_with("Wall"))
	_check("SP named: every plate of the picture stands where it was laid (%d of %d)" % [kept, laid.size()],
		kept == laid.size() and laid.size() == plates)
	_main.call("use_controls", &"simple")
	await _frames(10)
	await _shot("sp_2_named")
	_main.call("use_controls", &"full")
	await _frames(4)
	var parts: int = _parts()
	var path: String = ModelStore.saved_path(_store.title)
	var text: String = await _saved(path)
	print("    MEASURE SP saved %s: %d bytes, %d part lines, sha256 %s" % [path.get_file(), text.length(),
		_brick_lines(text), FileAccess.get_sha256(path)])
	_check("SP Save writes every plate and the design's parts (%d lines of %d)" % [_brick_lines(text), parts],
		_brick_lines(text) == parts)
	await _done_api()
	await _say("clear_model", {})
	await _frames(6)
	_main.call("_open", path)
	await _until_laid()
	var back: PackedStringArray = _part_words()
	back.sort()
	named.sort()
	print("    MEASURE SP reopened: title %s, %d parts" % [_store.title, _parts()])
	_check("SP reopened: every part as saved (%d of %d)" % [_parts(), parts], _parts() == parts
		and _same_kinds(back, named))


## A picture to build over laid in Full on a bare plate, then Simple's
## Describe it.
func _simple_describe() -> void:
	print("\nSD a picture to build over on a bare plate, then Simple's Describe it")
	_main.call("use_controls", &"full")
	await _frames(4)
	await _bare()
	_lay_picture("picdrop sd.png")
	await _frames(6)
	_builder.forget_history()
	var laid: Dictionary = _store.reference.duplicate(true)
	_main.call("use_controls", &"simple")
	var layer: SimpleLayer = _main.get("_simple")
	var start: SimpleStart = layer.start()
	await _frames(10)
	await _shot("sd_0_picture")
	_api = _Api.new()
	root.add_child(_api)
	_assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % _api.port
	_assistant.stream_replies = false
	_ended = []
	_api.replies = [_design_reply("sd", "Wall", "", 4, Vector3i(0, 0, 0))]
	var why: String = start.describe("a short red wall")
	_check("SD Describe it sends the words (\"%s\")" % why, why.is_empty())
	var until: int = Time.get_ticks_msec() + 120000
	await process_frame
	while start.busy() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(20)
	print("    MEASURE SD %s: title %s, %d parts, picture shown %s" % [start.last_design, _store.title, _parts(),
		_reference().has_picture()])
	_check("SD the design lands and names the model (%s, title %s)" % [start.last_design, _store.title],
		start.last_design == "built" and _store.title.begins_with("Wall"))
	_check("SD named: the picture stands, shown and kept as laid (shown %s)" % _reference().has_picture(),
		_reference().has_picture() and ReferenceImage.same(_store.reference, laid))
	_check("SD the file the model would save keeps the picture",
		ReferenceImage.same(ReferenceImage.read(_store.saved_text()), laid))
	await _shot("sd_1_named")
	await _done_api()
	_main.call("use_controls", &"full")
	await _frames(4)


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
	return {"content": [{"type": "tool_use", "id": "toolu_probe_picdrop_" + id, "name": "submit_design",
		"input": input}], "stop_reason": "tool_use"}


## The panel's design of a short wall on [param floor] ("" says none), down,
## its run waiting on the API ([param more] answered after the first once let
## through). False when it never stood.
func _design_down(id: String, floor: String, more: Array = [], at: Vector3i = Vector3i.ZERO) -> bool:
	_assistant.forget_built()
	_assistant.forget_conversation()
	_api = _Api.new()
	root.add_child(_api)
	_assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % _api.port
	_assistant.stream_replies = false
	_ended = []
	_api.replies = [_design_reply(id, "Wall", floor, 4, at)] + more
	_api.hold_from = 1
	_api.held = true
	var chat: ChatPanel = _main.get("_chat")
	var count: int = _world.brick_count()
	var floor_was: String = _store.model_floor.kind
	chat._input.text = "a short red wall"
	chat._sketch_first.button_pressed = false
	chat._on_send()
	var until: int = Time.get_ticks_msec() + 240000
	while _ended.is_empty() and _api.waiting == 0 and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)
	var laid: int = _world.brick_count() - count
	print("    MEASURE design down: %d laid, title %s, floor %s, run %s, held requests %d, history %d" % [laid,
		_store.title, _store.model_floor.whole_words(), "ended" if not _ended.is_empty() else "at work",
		_api.waiting, _builder.history_depth()])
	return _check("the design stands, its run at work (laid %d, floor %s, ended %s)" % [laid,
		_store.model_floor.kind, str(_ended)], _ended.is_empty() and laid > 0
		and _store.model_floor.kind == (floor if not floor.is_empty() else floor_was))


func _release() -> void:
	_api.held = false
	var until: int = Time.get_ticks_msec() + 240000
	while _ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(20)
	_check("the run ended well (%s)" % str(_ended), not _ended.is_empty() and bool(_ended[0][0]))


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


## A picture to build over taken as the chooser hands it on
## (ReferenceImage.take); its settings window put away again.
func _lay_picture(called: String) -> void:
	var image := Image.create(64, 48, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.2, 0.5, 0.8))
	image.fill_rect(Rect2i(8, 8, 24, 16), Color(0.9, 0.3, 0.1))
	_reference().take(image, called)
	var dialog: Variant = _reference().get("_dialog")
	if dialog is Window:
		(dialog as Window).hide()


## simplestart5's picture: sky, grass, a red house with a door, a sun.
func _test_picture() -> PackedByteArray:
	var image := Image.create_empty(640, 480, false, Image.FORMAT_RGB8)
	image.fill(Color(0.35, 0.6, 0.95))
	image.fill_rect(Rect2i(0, 330, 640, 150), Color(0.2, 0.6, 0.2))
	image.fill_rect(Rect2i(220, 200, 200, 140), Color(0.8, 0.15, 0.1))
	image.fill_rect(Rect2i(290, 260, 60, 80), Color(0.4, 0.25, 0.1))
	for y: int in range(40, 140):
		for x: int in range(480, 580):
			if Vector2(x - 530, y - 90).length() < 48.0:
				image.set_pixel(x, y, Color(1.0, 0.85, 0.1))
	return image.save_png_to_buffer()


func _parts() -> int:
	return _world.brick_count() - _store.scenery.size()


## Each part of the model as words: its part, colour and where it stands.
func _part_words() -> PackedStringArray:
	var out := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append("%s %d %s" % [brick.part_id, brick.color_code, brick.transform.origin.snapped(
				Vector3.ONE * 0.01)])
	return out


## The same parts in the same colours, wherever they stand (a reopened model
## stands where its file and its lift put it).
func _same_kinds(one: PackedStringArray, other: PackedStringArray) -> bool:
	var a := PackedStringArray()
	var b := PackedStringArray()
	for words: String in one:
		a.append(" ".join(words.split(" ").slice(0, 2)))
	for words: String in other:
		b.append(" ".join(words.split(" ").slice(0, 2)))
	a.sort()
	b.sort()
	return a == b


## The model's part lines in [param text] (type 1).
func _brick_lines(text: String) -> int:
	var count: int = 0
	for line: String in text.split("\n"):
		if line.strip_edges().begins_with("1 "):
			count += 1
	return count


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


## The window as it is now, into --pictures (windowed runs only).
func _shot(called: String) -> void:
	if _pictures.is_empty():
		return
	await _frames(20)
	await RenderingServer.frame_post_draw
	var path: String = _pictures.path_join("%s_%s.png" % [called, _size])
	root.get_texture().get_image().save_png(path)
	print("    picture %s" % path)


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
	print("picdrop_probe: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	if _main != null:
		_main.queue_free()
		await process_frame
	quit(0 if _failures == 0 else 1)
