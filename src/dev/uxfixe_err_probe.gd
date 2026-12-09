## One error pattern (uxfixE, 12-09; uxaudit4 item 4), 1440 x 900:
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixe_err_probe.gd -- --model=res://models/not_a_model_zz.ldr
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixe_err_probe --model=res://models/not_a_model_zz.ldr --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixe_err_probe --model=res://models/not_a_model_zz.ldr --pictures=DIR --light
##
## The app started on a model link that leads nowhere (--model=, as the page's
## ?model= gives it): never a blank Untitled with no word. The bell's list
## opens under the bell saying "There is no model at this link." with See the
## gallery (which opens the site's gallery), the status line says the same
## sentence, and no tab is made or named for it: the window holds one tab,
## the plain new model Untitled with nothing built (polish5; it was a tab
## named "No model at this link" over an empty plate).
## Then a file that is not a model, opened as From a file… opens one: the
## sentence names it ("“junk_model.ldr” is not a model Brickworks can open."),
## kept in the bell with Choose another file, on the status line, and at the
## head of Open, shown again where the file was chosen, with the same button.
## Then Brickworks out of reach (its stand-in server here stopped, and a
## request of it failing): the Offline mark before the bell, the bell's line
## saying what still works with Retry; the server back and Retry pressed, the
## mark and the line gone. A stand-in for Brickworks on port 15217 answers
## every request (BRICKWORKS_API), so nothing here asks the live site.
## --pictures=DIR (not --out, the app's export) takes a picture at each.
extends SceneTree

const PORT := 15217

var _main: Node
var _bar: ModelBar
var _failures: int = 0
var _out: String = ""
var _theme: String = "dark"
var _server: TCPServer = null
var _peers: Array[StreamPeerTCP] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("errors_%s_%s.png" % [_theme, name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


## The stand-in for Brickworks: every request answered 404 with nothing, an
## answer all the same (Online hears the server).
func _listen() -> void:
	_server = TCPServer.new()
	_check("the stand-in listens on %d" % PORT, _server.listen(PORT, "127.0.0.1") == OK)


func _serve() -> void:
	if _server != null and _server.is_listening():
		while _server.is_connection_available():
			_peers.append(_server.take_connection())
	for peer: StreamPeerTCP in _peers.duplicate():
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_peers.erase(peer)
			continue
		if peer.get_available_bytes() > 0:
			peer.get_data(peer.get_available_bytes())
			peer.put_data("HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
				.to_utf8_buffer())
			peer.disconnect_from_host()
			_peers.erase(peer)


func _notice(id: String) -> Dictionary:
	for item: Dictionary in Notices.items():
		if str(item["id"]) == id:
			return item
	return {}


func _run() -> void:
	var wanted: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		if arg.begins_with("--model="):
			wanted = arg.trim_prefix("--model=")
	if OS.get_cmdline_user_args().has("--light"):
		_theme = "light"
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	if not _check("run with --model= naming no model (%s)" % wanted, not wanted.is_empty()
			and not FileAccess.file_exists(wanted)):
		quit(1)
		return
	ShellPrefs.kept_by_a_check = true
	# This check is about being offline: the app hears the answers (Online).
	Online.heard_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % PORT)
	_listen()
	process_frame.connect(_serve)
	Account.where = "user://uxfixe_err_session.json"
	Account._clear()
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	_bar = _main.get("_bar")
	if _theme == "light":
		ThemeChoice.choose("light")
	await create_timer(1.6).timeout
	await _settle()
	await _link()
	await _junk()
	await _offline()
	print("\nuxfixe_err: %d failures" % _failures)
	print("uxfixe_err: %s" % ("passed" if _failures == 0 else "FAILED"))
	quit(0 if _failures == 0 else 1)


## The link that leads nowhere: said, kept, the bell's list open on it.
func _link() -> void:
	print("\n  A model link that leads nowhere")
	var said: Dictionary = _notice("link")
	_check("the bell keeps \"%s\" with %s" % [said.get("words", ""), said.get("act_words", "")],
		str(said.get("words", "")) == "There is no model at this link."
		and str(said.get("act_words", "")) == "See the gallery")
	_check("the status line says it: \"%s\"" % _bar.status_text(),
		_bar.status_text() == "There is no model at this link.")
	# No tab made or named for a model that is not there (polish5): a first
	# visit's plain new model, Untitled and empty, never the example car.
	var docs: Object = _main.get("_docs")
	var view: DocView = docs.call("active") if docs != null else null
	var title: String = str(_main.call("_title_of", view)) if view != null else ""
	var tabs: int = (docs.get("views") as Array).size() if docs != null else -1
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var built: int = world.brick_count() - store.scenery.size()
	_check("no tab for it: %d tab, \"%s\", %d parts built (the plain new model, not the car)"
		% [tabs, title, built], tabs == 1 and title == ModelStore.UNTITLED and built == 0)
	var drawn: Label = _bar.tabs.find_child("shown_name", true, false) as Label if _bar.tabs != null else null
	_check("...the shown tab says \"%s\"" % (drawn.text if drawn != null else "no tab"),
		drawn != null and drawn.is_visible_in_tree() and drawn.text == ModelStore.UNTITLED)
	var acts: Dictionary = Notices.controls_by_name()
	_check("the bell's list opened under the bell by itself, its See the gallery in sight",
		acts.has("notice_act_link") and (acts["notice_act_link"] as Control).is_visible_in_tree())
	await _shot("link")
	Outside.opened.clear()
	if acts.has("notice_act_link"):
		(acts["notice_act_link"] as Button).pressed.emit()
	await _frames(4)
	_check("See the gallery opens the site's gallery (%s)" % ", ".join(Outside.opened),
		Outside.opened.size() == 1 and Outside.opened[0].ends_with("/gallery"))
	BwPopover.close_any()
	await _frames(4)


## A file that is not a model, chosen in Open's From a file….
func _junk() -> void:
	print("\n  A file that is not a model")
	_bar.call("_import")
	var picker: ModelFilePicker = _bar.get("_picker")
	var chooser: Variant = picker.get("_dialog") if picker != null else null
	if chooser is Window:
		(chooser as Window).hide()
	picker.take("this is not a model\n\u0001\u0002 garbage {{{\n".to_utf8_buffer(), "junk_model.ldr")
	for _n: int in 120:
		await process_frame
		if not _notice("open_file").is_empty():
			break
	await _settle()
	var said: Dictionary = _notice("open_file")
	var sentence: String = "“junk_model.ldr” is not a model Brickworks can open."
	_check("the bell keeps \"%s\" with %s" % [said.get("words", ""), said.get("act_words", "")],
		str(said.get("words", "")) == sentence and str(said.get("act_words", "")) == "Choose another file")
	_check("the status line says it as a sentence: \"%s\"" % _bar.status_text(),
		_bar.status_text() == sentence)
	var open: Control = get_first_node_in_group(&"open_dialog") as Control
	var head: String = str(open.call("trouble_words")) if open != null else ""
	var named: Dictionary = open.call("controls_by_name") if open != null else {}
	_check("Open shown again where the file was chosen, the sentence at its head: \"%s\"" % head,
		open != null and open.is_visible_in_tree() and head == sentence)
	var again: Button = named.get("open_trouble_act")
	_check("...with Choose another file beside it", again != null and again.is_visible_in_tree()
		and again.text == "Choose another file")
	await _shot("junk_file")
	if open != null:
		open.visible = false
	await _settle()


## Brickworks out of reach, then back.
func _offline() -> void:
	print("\n  Offline")
	_check("online while the stand-in answers", not Online.is_offline()
		and not _bar.offline_mark.visible)
	_server.stop()
	await Online.check(_main)
	await _frames(4)
	var mark: Button = _bar.offline_mark
	_check("a request that cannot connect marks it offline", Online.is_offline())
	_check("the Offline mark shows in the app bar, before the bell (%s, bell %s)" % [
		mark.get_global_rect(), _bar.bell.get_global_rect()], mark.is_visible_in_tree()
		and mark.get_global_rect().end.x <= _bar.bell.get_global_rect().position.x + 0.5
		and _bar.get_global_rect().encloses(mark.get_global_rect()))
	var said: Dictionary = _notice("offline")
	_check("the bell keeps \"%s\" with %s" % [said.get("words", ""), said.get("act_words", "")],
		str(said.get("words", "")).begins_with("You are offline") and str(said.get("act_words", "")) == "Retry")
	mark.pressed.emit()
	await _settle()
	_check("the mark opens the bell's list, Retry in it",
		Notices.controls_by_name().has("notice_act_offline"))
	await _shot("offline")
	BwPopover.close_any()
	_listen()
	Notices.act("offline")
	for _n: int in 200:
		await process_frame
		if not Online.is_offline():
			break
	await _frames(4)
	_check("Retry with Brickworks back: online, the mark gone and the line with it",
		not Online.is_offline() and not mark.is_visible_in_tree() and _notice("offline").is_empty())
	await _shot("online")
