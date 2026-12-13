## A remix's thanks line in the share panel (hostdesk, 2026-12-13;
## COMMUNITY.txt item 7): one line its maker writes to the original's maker,
## shown on both pages and told to them (api/_remix.js, api/share.js).
##
##   (a) a remix (ModelStore.remixed_from) shared signed in: Share makes its
##       link in the press, as ever (no new step in the way), its body naming
##       the model it came from and no thanks, typed or not;
##   (b) with its link: the Thanks line and Send thanks (share_thanks,
##       share_thanks_send), Send thanks held while the line is empty;
##   (c) a line typed and Enter pressed twice in the field, as a person
##       does: one op=thanks for the link, with the line as typed, and the
##       panel says it was sent; no publish (no new version) for it;
##   (d) published again with the line in the box: the body carries it;
##   (e) signed out, the remix: no Thanks line (a link made with no account
##       credits nobody and keeps no line); signed in again, it is back;
##   (f) a model copied from no link: no Thanks line, no Send thanks.
##
##   tools/probe.sh thanks_probe -- --pictures=DIR
##   godot --path . --resolution 1280x800 --script src/dev/thanks_probe.gd -- --pictures=DIR
##
## No network: FakeShared answers. One PASS or FAIL line per check; it exits
## 1 on any FAIL. --pictures=DIR (not --out, the app's export).
extends SceneTree

const LINK := "Pr0beThnks1"
const ORIGINAL := "Or1ginal01"
const TOKEN := "probe.thanks.token"
const SAID := "Thanks to @robin-castell for the arches"

var _failures: int = 0
var _main: Node
var _pictures: String = ""


class FakeShared extends SharedModels:
	var published: Array[Dictionary] = []
	var thanked: Array[Dictionary] = []
	var version: int = 0

	func fetch(_id: String, _version: int = 0) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 404, "body": {"error": "not here"}}

	func comments(_id: String, _version: int = 0, _token: String = "") -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"model": LINK, "ready": true, "version": version, "newest": version, "open": true,
			"replies": true, "pins": true, "count": 0, "comments": [],
			"you": {"signed_in": true, "may_write": true, "why_not": "", "owner": true}}}

	func mine(_token: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"shared": [{"id": LINK, "published": version > 0, "listed": false, "barred": false,
			"wip": false, "name": "Probe Remix"}] if version > 0 else [], "credit": {"name": "Probe Builder", "handle": "probe-builder"}}}

	func publish(_token: String, body: Dictionary) -> Dictionary:
		published.append(body.duplicate(true))
		await (Engine.get_main_loop() as SceneTree).process_frame
		version += 1
		return {"code": 200, "body": {"id": LINK, "url": "http://127.0.0.1:9/m/" + LINK, "parts": 4, "listed": false,
			"version": version, "updated": version > 1, "author": body.get("author"), "wip": false, "finished": false,
			"said": "", "remixed_from": body.get("remixed_from")}}

	func thanks(token: String, id: String, words: String) -> Dictionary:
		thanked.append({"token": token, "id": id, "words": words})
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"id": id, "thanks": words, "kept": true}}

	func prompt_of(_template: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {}


func _initialize() -> void:
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	ShellPrefs.kept_by_a_check = true
	var fake := FakeShared.new()
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	var store: ModelStore = _main.get("_store")
	var bar: ModelBar = _main.get("_bar")
	await account.deployment.wait()
	account.email = "delivered+thanks-app@resend.dev"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.over_13 = true
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	_main.call("use_controls", &"full")
	await _settle()

	# (a) A remix, shared: its link in the press.
	print("\n(a) a remix shared signed in")
	var opened: Dictionary = store.open_text(_model_text("Probe Remix"), "probe_remix")
	bar.opened.emit(int(opened["placed"]))
	await _loaded(store)
	store.remixed_from = ORIGINAL
	store.share_id = ""
	_main.call("share_it")
	var panel: SharePanel = _main.get("_share_panel_made")
	await _until(func() -> bool: return fake.published.size() >= 1 and panel != null and panel.state == "published", 60.0)
	_check(fake.published.size() == 1 and str(fake.published[0].get("remixed_from", "")) == ORIGINAL
		and not fake.published[0].has("thanks"),
		"Share made its link in the press, from %s, with no thanks line: %s" % [ORIGINAL,
			fake.published[0].keys().filter(func(key: String) -> bool: return key in ["remixed_from", "thanks"])
			if not fake.published.is_empty() else "nothing published"])
	await _settle()

	# (b) The line and Send thanks, with its link.
	print("\n(b) the thanks line beside its link")
	var named: Dictionary = panel.controls_by_name()
	var field: LineEdit = named.get("share_thanks")
	var send: Button = named.get("share_thanks_send")
	_check(field != null and field.is_visible_in_tree() and send != null and send.is_visible_in_tree(),
		"the Thanks line and Send thanks are there (%s, %s)" % [field != null, send != null])
	if field == null or send == null:
		_finish()
		return
	_check(send.disabled, "Send thanks is held while the line is empty")
	_check(field.max_length == 140 and field.placeholder_text.contains("Thanks to"),
		"the line takes 140 characters, its hint \"%s\"" % field.placeholder_text)

	# (c) Typed and sent: one op=thanks, no publish.
	print("\n(c) a line typed and sent")
	field.grab_focus()
	field.text = SAID
	field.text_changed.emit(SAID)
	await _settle()
	_check(not send.disabled, "Send thanks is pressable once a line is typed")
	await _picture("thanks_typed")
	# Enter, and Enter again a frame later while the first is on its way.
	for _n: int in 2:
		for down: bool in [true, false]:
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			key.physical_keycode = KEY_ENTER
			key.pressed = down
			Input.parse_input_event(key)
			await process_frame
	await _until(func() -> bool: return fake.thanked.size() >= 1, 20.0)
	await _settle()
	var status: Label = panel.get("_status")
	_check(fake.thanked.size() == 1 and str(fake.thanked[0]["id"]) == LINK and str(fake.thanked[0]["words"]) == SAID
		and str(fake.thanked[0]["token"]) == TOKEN,
		"Enter twice: one op=thanks for its link with the line as typed: %s" % [fake.thanked])
	_check(fake.published.size() == 1, "no publish for it, so no new version (%d published)" % fake.published.size())
	_check(status != null and status.text.begins_with("Thanks sent"), "the panel says so: \"%s\"" % (status.text if status else ""))
	await _picture("thanks_sent")

	# (d) Published again with the line in the box: the body carries it.
	print("\n(d) published again")
	panel.call("publish")
	await _until(func() -> bool: return fake.published.size() >= 2 and panel.state == "published", 60.0)
	_check(fake.published.size() == 2 and str(fake.published[1].get("thanks", "")) == SAID,
		"the next publish carries the line: \"%s\"" % (fake.published[1].get("thanks", "") if fake.published.size() > 1 else "-"))

	# (e) Signed out, the remix: no line; signed in again, it is back.
	print("\n(e) signed out")
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	await _settle()
	named = panel.controls_by_name()
	_check(not named.has("share_thanks") and not named.has("share_thanks_send"),
		"signed out: no Thanks line and no Send thanks (%s)" % ", ".join(PackedStringArray(named.keys())))
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	await _settle()
	_check(panel.controls_by_name().has("share_thanks"), "signed in again: the Thanks line is back")

	# (f) A model copied from no link: none of it.
	print("\n(f) a model of one's own")
	panel.call("open")
	await _settle()
	opened = store.open_text(_model_text("Probe Own"), "probe_own")
	bar.opened.emit(int(opened["placed"]))
	await _loaded(store)
	store.remixed_from = ""
	store.share_id = ""
	panel.call("open")
	await _settle()
	named = panel.controls_by_name()
	_check(panel.visible and not named.has("share_thanks") and not named.has("share_thanks_send"),
		"no Thanks line and no Send thanks (open %s): %s" % [panel.visible, ", ".join(PackedStringArray(named.keys()))])
	_finish()


func _model_text(title: String) -> String:
	return "\n".join(PackedStringArray(["0 " + title, "0 Name: probe.ldr", "0 Author: Brickworks",
		"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat"])) + "\n"


func _loaded(store: ModelStore) -> void:
	for _n: int in 600:
		await process_frame
		if store.awaited.is_empty():
			break
	await _settle()


func _until(test: Callable, seconds: float) -> bool:
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < int(seconds * 1000.0):
		if bool(test.call()):
			return true
		await process_frame
	return bool(test.call())


func _settle() -> void:
	for _n: int in 20:
		await process_frame
	await RenderingServer.frame_post_draw


func _picture(name: String) -> void:
	if _pictures.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_pictures)
	var image: Image = root.get_texture().get_image()
	if image != null and not image.is_empty():
		image.save_png(_pictures.path_join("%s.png" % name))


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "thanks: every check passed")
	quit(1 if _failures else 0)
