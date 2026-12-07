## Simple's empty plate offers (simplestart5, docs/SIMPLE_MORE.md rungs 9 and
## 10): Start from a picture and, with the person's own assistant connected,
## Describe it; each driven for real, Undo after each, and the offers' coming
## and going.
##
##   godot --path . --resolution 1280x800 --script src/dev/simplestart5_probe.gd -- --desktop --pictures=DIR
##   godot --headless --path . --script src/dev/simplestart5_probe.gd -- --headless-ok
##   PROBE_SIZE=390x844 tools/probe.sh simplestart5_probe -- --pictures=DIR   a phone, touch
##   PROBE_SIZE=844x390 tools/probe.sh simplestart5_probe -- --pictures=DIR   a phone on its side
##   PROBE_SIZE=820x1180 tools/probe.sh simplestart5_probe -- --tablet --pictures=DIR   an iPad
## (tools/probe.sh simplestart5_probe -- --headless-ok runs it headless, a
## phone's layout; --desktop a computer's.)
##
## Headless, Simple's buttons are pressed by their own signals and its tray by
## its own calls (memory headless-simple-probe-input). No network and no key
## spent: Describe it is answered by a stand-in for the Messages API on this
## machine, with a key for this run only, written nowhere.
##
## (a) An empty plate (Simple entered on the first visit's untouched car, or
##     after New) offers Start from a picture; Describe it only with the
##     assistant shown and something of the person's own to design with: a
##     key of their own, another AI ready on its key, their own Claude Code
##     or Copilot ticked; never with none, the assistant off, or another AI
##     chosen without its key (simplestart6). Each on the screen, a fingertip
##     tall, clear of Undo, Redo, the tray and the line.
## (b) A part chosen in the tray (its tile tapped): the offers step aside;
##     tapped again, they come back; a part in hand the tray did not choose:
##     aside too. A part put down: they go; Undo, the plate empty: back.
## (c) Start from a picture: the picture read and laid in plates on a plate
##     grown to it, one step of the history; every plate one Simple acts on,
##     each on the plate; a colour paints one, the tray puts a part on it;
##     Undo takes each back, then the picture and the plate's size, the
##     offers back; Redo lays it again exactly.
## (d) Describe it: one field at the top, clear of where a phone's keyboard
##     comes; words over 500 letters refused with words; sent, the line says
##     it is building and Stop shows; the design lands as one step, Undo
##     takes it all back. Stop in a second run puts the plate back as it was.
## (e) Ctrl+I and Ctrl+K are kept in Simple and are the two offers.
##
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

var _failures: int = 0
var _pictures: String = ""
var _size: String = ""
var _main: Node
var _layer: SimpleLayer
var _start: SimpleStart
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _api: _Api


## A stand-in for the Messages API (design_undo_probe's): each POST answered
## with the next reply written here, "Done." once they run out; none answered
## past [member open_to].
class _Api extends Node:
	var replies: Array = []
	var asked: int = 0
	var open_to: int = 1 << 30
	var port: int = 0
	var _server := TCPServer.new()
	var _peers: Array = []

	func _init() -> void:
		for wanted: int in range(13870, 13880):
			if _server.listen(wanted, "127.0.0.1") == OK:
				port = wanted
				return

	func _process(_delta: float) -> void:
		while _server.is_connection_available():
			_peers.append([_server.take_connection(), PackedByteArray(), 0])
		for held: Array in _peers.duplicate():
			var peer: StreamPeerTCP = held[0]
			peer.poll()
			# A request let go of by its asker (Stop, a held one): gone, and
			# asked nothing more.
			if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				_peers.erase(held)
				continue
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
			if int(held[2]) == 0:
				asked += 1
				held[2] = asked
			if int(held[2]) > open_to:
				continue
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
	_run()


func _run() -> void:
	var desktop: bool = false
	var tablet: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		if given == "--desktop":
			desktop = true
		if given == "--tablet":
			tablet = true
	await process_frame
	var window: Vector2i = DisplayServer.window_get_size()
	var headless: bool = DisplayServer.get_name() == "headless"
	_size = "headless" if headless else "%dx%d" % [window.x, window.y]
	# A phone's layout and touch unless --desktop; a tablet's with --tablet.
	# No site: nothing here reaches the network but the stand-in below.
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Phone._on = 0 if desktop else 1
	Phone._wide = tablet
	print("simplestart5_probe: %s, %s" % [_size, "desktop" if desktop else ("tablet" if tablet else "phone")])
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	for _n: int in 30:
		await process_frame
	(_main.get("_store") as ModelStore).keeps = false
	if _main.get("_phone") != null and not headless:
		(_main.get("_phone") as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
	var playback: Node = _main.get("_playback")
	if playback != null and playback.has_method("stop"):
		playback.call("stop")
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	await _settle()
	print("\n(a) the empty plate (%s)" % _size)
	var car: bool = bool(_main.call("car_untouched"))
	_main.call("use_controls", &"simple")
	_layer = _main.get("_simple")
	_start = _layer.start()
	await _settle()
	if car:
		_check(_start.plate_empty(), "Simple entered on the untouched car: the car put away, the plate empty")
	if not _start.plate_empty():
		(_main.get("_shell") as Shell).run("new")
		await _settle()
	_check(_start.plate_empty(), "the plate is empty (%d parts, %d scenery)"
		% [_world.brick_count(), _store.scenery.size()])
	var picture: Button = _layer.button("from_picture")
	var describe: Button = _layer.button("describe")
	_check(picture != null and picture.is_visible_in_tree(), "Start from a picture is offered")
	_check(describe.is_visible_in_tree() == _start.describe_ready(),
		"Describe it shows only with the person's own assistant (shown %s, ready %s)"
		% [describe.is_visible_in_tree(), _start.describe_ready()])
	await _who_is_offered(picture, describe)
	_check(describe.is_visible_in_tree(), "with a key of their own, Describe it is offered beside it")
	_placed_well([picture, describe])
	# The builder's own part, its shape arriving with nothing in hand (late,
	# as in the iPad's window): the line said "Brick 2 × 4 ready to put down"
	# beside the offers, which stand only while the hand is empty.
	var kept: String = _builder.held_part
	if kept.is_empty():
		print("--  the builder holds no part: its arrival not tried")
	else:
		(_main.get("_library") as PartLibrary).fetched.emit(kept)
		await _settle()
		_check(not _layer.hint().contains("ready to put down") and picture.is_visible_in_tree(),
			"the builder's part arriving with nothing in hand says nothing of putting it down (the line: %s)"
			% _layer.hint())
	await _picture("offer")

	print("\n(b) coming and going")
	var depth: int = _builder.history_depth()
	# A tap on a tile in the tray, as the tile hears it (headless, a
	# finger's events never reach the layer: memory headless-simple-probe-input).
	var tile: Control = _layer._tiles[0] if not _layer._tiles.is_empty() else null
	var tapped: String = str(tile.get_meta("part")) if tile != null else ""
	await _tap_tile(tile)
	_check(not tapped.is_empty() and _layer._held() == tapped and not picture.is_visible_in_tree()
		and not describe.is_visible_in_tree(), "a part chosen in the tray (%s tapped): the offers step aside" % tapped)
	await _tap_tile(tile)
	_check(_layer._held().is_empty() and picture.is_visible_in_tree() and describe.is_visible_in_tree(),
		"...tapped again, let go of: they come back")
	# In hand but not the tray's choice: kept from Full, or picked by a key.
	_layer._take("3001")
	await _settle()
	_check(not picture.is_visible_in_tree(), "a part in hand the tray did not choose: they step aside too")
	var at: Vector2 = _plate_point()
	_layer._drop_from_tray(at, at)
	await _settle()
	_check(_parts() == 1, "a part put down from the tray (%d)" % _parts())
	_layer.reset(false)
	await _settle()
	_check(not picture.is_visible_in_tree() and not describe.is_visible_in_tree(),
		"a part on the plate: the offers are gone")
	(_main.get("_shell") as Shell).run("undo")
	await _settle()
	_check(_parts() == 0 and _builder.history_depth() == depth, "Undo: the plate empty again")
	_check(picture.is_visible_in_tree() and describe.is_visible_in_tree(), "...and the offers come back")

	print("\n(c) Start from a picture")
	var floor_was: String = _store.model_floor.whole_words()
	depth = _builder.history_depth()
	_start.take_picture(_test_picture(), "png")
	await process_frame
	_check(_start.busy() and not picture.is_visible_in_tree(), "reading the picture: the offers step aside")
	_check(_layer.hint() == _start.said and not _start.said.is_empty(), "the line says so: %s" % _layer.hint())
	await _picture("picture_reading")
	await _until(func() -> bool: return not _start.busy(), 60.0)
	await _settle()
	var laid: Dictionary = _start.last_laid
	var plates: int = int(laid.get("plates", 0))
	_check(plates > 50, "the picture is laid in plates (%d, %s studs)" % [plates, str(laid.get("studs"))])
	_check(_parts() == plates, "...all of them on the model (%d)" % _parts())
	_check(_builder.history_depth() == depth + 1, "...as one step of the history (%d over %d)"
		% [_builder.history_depth(), depth])
	_check(_store.model_floor.across == 32 and _store.model_floor.deep == 24,
		"the plate grown to the picture: %d x %d" % [_store.model_floor.across, _store.model_floor.deep])
	var alone: int = 0
	var outside: int = 0
	var floor: FloorLayer = _main.get("_floor")
	var area: AABB = floor.area
	for id: int in laid.get("ids", PackedInt64Array()):
		if not _layer.left_alone(id).is_empty():
			alone += 1
		var brick: BrickWorld.Brick = _world.get_brick(id)
		var box: AABB = brick.transform * (_main.get("_library") as PartLibrary).mesh_for(brick.part_id).bounds
		if box.position.x < area.position.x - 1.0 or box.end.x > area.end.x + 1.0 \
				or box.position.z < area.position.z - 1.0 or box.end.z > area.end.z + 1.0 \
				or minf(absf(box.position.y - area.position.y), absf(box.end.y - area.position.y)) > 1.0:
			outside += 1
	_check(alone == 0, "every plate is one Simple acts on (%d left alone)" % alone)
	_check(outside == 0, "every plate lies on the plate, on its top (%d off it)" % outside)
	_check(_layer.hint() != _start.said or _start.said.is_empty(), "the line says what it came to: %s"
		% _layer.hint())
	_check(not picture.is_visible_in_tree(), "the plate has the picture on it: no offers")
	# Who laid it is read from its parts (pre261's 6c1daf227): each plate Brickify's.
	var by_brickify: int = 0
	for id: int in laid.get("ids", PackedInt64Array()):
		if _world.get_brick(id).maker == "brickify":
			by_brickify += 1
	_check(by_brickify == plates and _store.made_with == "brickify",
		"each plate laid by Brickify (%d of %d), the model made with %s"
		% [by_brickify, plates, _store.made_with])
	await _picture("picture_landed")
	# Simple's own acts on it: a colour, and a part from the tray on it.
	var one: int = int((laid["ids"] as PackedInt64Array)[plates / 2])
	_layer._pick([one])
	_layer._on_swatch(1)
	await _settle()
	_check(_world.get_brick(one).color_code == 1, "a colour paints a plate of the picture")
	_layer._take("3003")
	at = _plate_point()
	_layer._drop_from_tray(at, at)
	await _settle()
	_check(_parts() == plates + 1, "the tray puts a part on the picture (%d)" % _parts())
	_layer.reset(false)
	var shell: Shell = _main.get("_shell")
	shell.run("undo")
	shell.run("undo")
	await _settle()
	_check(_parts() == plates and _builder.history_depth() == depth + 1,
		"Undo, Undo: the part and the colour back, the picture as laid")
	var words_laid: String = _model_words()
	shell.run("undo")
	await _settle()
	_check(_parts() == 0 and _builder.history_depth() == depth, "one Undo takes the whole picture back")
	_check(_store.model_floor.whole_words() == floor_was, "...and the plate's size: %s" % _store.model_floor.whole_words())
	_check(picture.is_visible_in_tree(), "...and the offers are back")
	await _picture("picture_undone")
	shell.run("redo")
	await _settle()
	_check(_parts() == plates and _model_words() == words_laid, "Redo lays it again exactly")
	shell.run("undo")
	await _settle()
	_check(_parts() == 0, "and Undo again: the plate empty")

	print("\n(d) Describe it")
	_api = _Api.new()
	root.add_child(_api)
	var assistant: Assistant = _main.get("_assistant")
	assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % _api.port
	assistant.stream_replies = false
	_layer.button("describe").pressed.emit()
	await _settle()
	var field: LineEdit = _layer.describe_field()
	var room: Vector2 = root.get_visible_rect().size
	_check(field != null and field.is_visible_in_tree(), "Describe it opens its field")
	# A browser check finds it by these names; a name two siblings shared
	# came to the page as an @-name (simplestart6).
	var named: Dictionary = _layer.controls_by_name()
	var unnamed: Array = named.keys().filter(func(n: Variant) -> bool: return str(n).begins_with("@"))
	_check(named.has("simple_describe_words") and named.has("simple_describe_go") and unnamed.is_empty(),
		"...the page knows it by name (unnamed: %s)" % [unnamed])
	_check(field.get_global_rect().end.y < room.y * 0.45 and field.get_global_rect().position.y >= 0.0,
		"...at the top, where a phone's keyboard never reaches (its foot at %d of %d)"
		% [field.get_global_rect().end.y, room.y])
	# Under Save and Share on a phone on its side it covered Undo's top
	# (simplestart6's picture at 844 x 390).
	var panel: Control = _layer.get("_ask")
	var under: Array = []
	for name: String in ["undo", "redo", "save", "share", "fit"]:
		var button: Button = _layer.button(name)
		if button != null and button.is_visible_in_tree() \
				and button.get_global_rect().grow(-1.0).intersects(panel.get_global_rect()):
			under.append(name)
	_check(under.is_empty(), "...over none of Simple's buttons (over: %s)" % [under])
	_check(not picture.is_visible_in_tree(), "...the offers aside while it is open")
	_check(field.get_global_rect().size.y >= Phone.TARGET * _layer.p(1.0) - 1.0, "...a fingertip tall")
	await _picture("describe_field")
	field.text = "a".repeat(SimpleStart.MOST_LETTERS + 1)
	_layer.button("describe_go").pressed.emit()
	await _settle()
	_check(not _start.busy() and field.is_visible_in_tree() and _layer.hint().contains("500"),
		"words over 500 letters refused with words: %s" % _layer.hint())
	var wall: Array = []
	for course: int in 3:
		for n: int in 3:
			wall.append({"part": "3010", "color": 0,
				"x": 4 * n + (2 if course % 2 else 0), "y": 3 * course, "z": 0, "rot": 0})
	_api.replies = [{"content": [{"type": "tool_use", "id": "toolu_probe_1", "name": "submit_design",
		"input": {"name": "A wall", "description": "a black wall", "bricks": wall}}], "stop_reason": "tool_use"}]
	_api.open_to = _api.asked
	depth = _builder.history_depth()
	field.text = "a small black  wall​"
	_layer.button("describe_go").pressed.emit()
	await _settle()
	_check(_start.state == "designing", "Build it sends the words: designing (%s)" % _start.state)
	_check(not field.is_visible_in_tree(), "...the field shut")
	_check(_layer.button("stop_run").is_visible_in_tree(), "...Stop shows")
	_check(_layer.hint().begins_with(_layer.atr("Building it")), "...and the line says so: %s" % _layer.hint())
	await _picture("describe_running")
	_api.open_to = 1 << 30
	await _until(func() -> bool: return not _start.busy(), 120.0)
	await _settle()
	_check(_start.last_design == "built", "the design lands (%s)" % _start.last_design)
	var built: int = _parts()
	_check(built >= wall.size(), "...its parts on the plate (%d)" % built)
	_check(_builder.history_depth() == depth + 1, "...as one step of the history (%d over %d)"
		% [_builder.history_depth(), depth])
	await _picture("describe_landed")
	shell.run("undo")
	await _settle()
	_check(_parts() == 0, "one Undo takes the whole design back (%d left)" % _parts())
	await _until(func() -> bool: return describe.is_visible_in_tree(), 3.0)
	_check(describe.is_visible_in_tree(), "...and the offers are back")
	await _picture("describe_undone")
	# Stop: a second run held at its first request, stopped there.
	_api.open_to = _api.asked
	depth = _builder.history_depth()
	_layer.button("describe").pressed.emit()
	await _settle()
	field.text = "a tall red tower"
	_layer.button("describe_go").pressed.emit()
	await _settle()
	_check(_start.state == "designing", "a second design under way")
	_layer.button("stop_run").pressed.emit()
	await _until(func() -> bool: return not _start.busy(), 30.0)
	await _settle()
	_check(_start.last_design == "stopped" and _parts() == 0 and _builder.history_depth() == depth,
		"Stop: the run ends, the plate as it was (%s, %d parts, %d steps over %d)"
		% [_start.last_design, _parts(), _builder.history_depth(), depth])
	_api.open_to = 1 << 30

	print("\n(e) the keys")
	var keeps: Array = (_main.get_script() as GDScript).get_script_constant_map().get("SIMPLE_KEEPS", [])
	_check(keeps.has("brickify") and keeps.has("ask_claude"), "Ctrl+I and Ctrl+Shift+K are kept in Simple")
	_check(_layer.run_key("ask_claude") and _layer.describe_field().is_visible_in_tree(),
		"Ctrl+K on the empty plate opens Describe it")
	_layer.reset(false)
	_layer._take("3001")
	at = _plate_point()
	_layer._drop_from_tray(at, at)
	_layer.reset(false)
	await _settle()
	_check(_layer.run_key("brickify") and not _start.busy()
		and _layer.hint() == _layer.atr("Start from a picture is offered on an empty plate"),
		"Ctrl+I with a part on the plate opens nothing and says why: %s" % _layer.hint())
	shell.run("undo")
	OwnKey._this_visit = ""
	print("")
	print("%d FAILED" % _failures if _failures else "Simple's empty plate: every check passed")
	quit(1 if _failures else 0)


## Who Describe it is offered to (SimpleStart.describe_ready, the assistant
## panel's own rule, ChatPanel._why_not), with the assistant shown in
## Settings: a key of their own, another AI ready on its own key, or their
## own Claude Code or Copilot ticked (My Claude, My Copilot); never with
## none of these, nor with the assistant turned off, nor with another AI
## chosen whose key is not given. A probe keeps nothing (ShellPrefs.keeps),
## so the assistant is shown here as a person's choice in Settings shows it.
## Ends with a key of their own, for (d). Start from a picture is offered
## to everyone throughout.
func _who_is_offered(picture: Button, describe: Button) -> void:
	var providers_were: String = ProviderSettings.where
	ProviderSettings.where = "user://simplestart5_probe_providers.cfg"
	_forget_providers()
	OwnKey._this_visit = ""
	ShellPrefs.put("assistant", "on")
	await _offered_now()
	_check(not describe.is_visible_in_tree() and picture.is_visible_in_tree(),
		"with the assistant shown and nothing to design with, Describe it is not offered (Start from a picture is)")
	OwnKey._this_visit = KEY
	await _offered_now()
	_check(describe.is_visible_in_tree(), "a key of their own: Describe it is offered")
	ShellPrefs.put("assistant", "off")
	await _offered_now()
	_check(not describe.is_visible_in_tree() and picture.is_visible_in_tree(),
		"...but not with the assistant turned off in Settings, the key kept")
	ShellPrefs.put("assistant", "on")
	# Another AI on the person's own key (Settings, AI): Mistral, its key for
	# this run only. A variable in the environment would stand for a key.
	OwnKey._this_visit = ""
	ProviderSettings.set_who(ProviderSettings.WHO_KEY)
	ProviderSettings.choose("mistral", "mistral-large-4-0")
	var env_key: bool = not OS.get_environment("MISTRAL_API_KEY").is_empty()
	await _offered_now()
	_check(not describe.is_visible_in_tree() or env_key, "another AI chosen, its key not given: not offered%s"
		% (" (MISTRAL_API_KEY is set here)" if env_key else ""))
	ProviderSettings.remember("mistral", "probe0simplestart5mistral0000000", false)
	await _offered_now()
	_check(describe.is_visible_in_tree(), "another AI on their own key, ready: Describe it is offered")
	OwnKey._this_visit = KEY
	ProviderSettings.forget("mistral")
	await _offered_now()
	_check(not describe.is_visible_in_tree() or env_key,
		"...not while that AI is chosen and its key gone, a Claude key or not (it would not send)")
	_forget_providers()
	OwnKey._this_visit = ""
	# Their own Claude Code or Copilot, ticked in the assistant's column (My
	# Claude, My Copilot). The panel makes each box only where the program is
	# found on the machine; where it is not, a box of the panel's own kind
	# stands where the panel keeps it, as the panel would make it there.
	var chat: ChatPanel = _main.get("_chat")
	for way: Array in [["_use_claude_code", "their own Claude Code"], ["_use_copilot", "their own Copilot"]]:
		var box: CheckBox = chat.get(way[0])
		var stand_in: bool = box == null
		if stand_in:
			box = CheckBox.new()
			chat.set(way[0], box)
		box.button_pressed = true
		await _offered_now()
		_check(describe.is_visible_in_tree(), "%s ticked, no key: Describe it is offered%s"
			% [way[1], " (the box stood in: not found on this machine)" if stand_in else ""])
		box.button_pressed = false
		await _offered_now()
		_check(not describe.is_visible_in_tree(), "...unticked: not offered")
		if stand_in:
			chat.set(way[0], null)
			box.free()
	ProviderSettings.where = providers_were
	OwnKey._this_visit = KEY
	await _offered_now()


## A key for this run only, sent nowhere but the stand-in.
const KEY := "sk-ant-probe-simplestart5-0000000000000000000000000000000"


func _forget_providers() -> void:
	ProviderSettings.forget("mistral")
	if FileAccess.file_exists(ProviderSettings.where):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ProviderSettings.where))


## Whether Describe it is offered read again now, not from its one second
## of memory, and the offers laid.
func _offered_now() -> void:
	_start._ready_at = 0
	await _settle()


## Each offer on the screen, a fingertip tall, clear of Undo, Redo, the tray
## and the line.
func _placed_well(offers: Array) -> void:
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var others: Array = [_layer.button("undo"), _layer.button("redo"), _layer.button("save"),
		_layer.button("share"), _layer.button("fit"), _layer.controls_by_name().get("simple_foot")]
	var line: Control = _layer.get_node_or_null("simple_line")
	if line != null and line.visible:
		others.append(line)
	for offer: Button in offers:
		var rect: Rect2 = offer.get_global_rect()
		_check(screen.encloses(rect), "%s on the screen (%s)" % [offer.text, rect])
		_check(rect.size.y >= Phone.TARGET * _layer.p(1.0) - 1.0, "%s a fingertip tall (%d)"
			% [offer.text, rect.size.y])
		for other: Variant in others:
			if other is Control and (other as Control).is_visible_in_tree():
				_check(not rect.intersects((other as Control).get_global_rect()),
					"%s clear of %s" % [offer.text, (other as Control).name])


## [param tile] tapped as its own input handler hears a tap: pressed, then
## let go where it was pressed (SimpleLayer._tile_input).
func _tap_tile(tile: Control) -> void:
	if tile == null:
		return
	var part: String = str(tile.get_meta("part"))
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = tile.get_global_rect().get_center()
		event.global_position = event.position
		_layer._tile_input(event, tile, part)
	await _settle()


## A point on the plate's middle, on the screen.
func _plate_point() -> Vector2:
	var floor: FloorLayer = _main.get("_floor")
	var camera: Camera3D = _main.get("_camera")
	var middle: Vector3 = floor.area.get_center() + Vector3(0.0, 24.0, 0.0)
	return camera.unproject_position(middle)


## A picture to start from: a sky, a sun, a house and grass, 640 x 480.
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


## The model's parts as words, sorted: what Redo must give back exactly.
func _model_words() -> String:
	var out: PackedStringArray = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append("%s %d %s" % [brick.part_id, brick.color_code, brick.transform])
	out.sort()
	return "\n".join(out) + "\n" + _store.model_floor.whole_words()


func _until(ok: Callable, most: float) -> void:
	var until: int = Time.get_ticks_msec() + int(most * 1000.0)
	while not bool(ok.call()) and Time.get_ticks_msec() < until:
		await process_frame


func _settle() -> void:
	for _n: int in 20:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw


## The window as it is, as DIR/<size>_<name>.png. Asked for headless, where
## there is nothing drawn, it fails rather than pass with none: tools/probe.sh
## runs a header's first command, and with the headless one first every
## picture run went headless and passed with no pictures (simplestart6).
func _picture(name: String) -> void:
	if _pictures.is_empty():
		return
	if DisplayServer.get_name() == "headless":
		_check(false, "a picture of %s: this run is headless, nothing is drawn" % name)
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_pictures)
	var image: Image = root.get_texture().get_image()
	if image != null and not image.is_empty():
		var file: String = _pictures.path_join("%s_%s.png" % [_size, name])
		image.save_png(file)
		print("     wrote %s" % file)


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
