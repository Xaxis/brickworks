## Build your first model is its own tab's (uxaudit7 #2, uxfixN, 12-10). On
## pre261 a7ba84b5e a new tab opened while it ran took its card ("Part 1 of 8"
## over an empty plate) and its say on where a part may go, copied to the new
## tab's builder, so every part put down there was refused without a word;
## Save then asked a name and kept an empty model in silence, and Share stood
## greyed with no reason (on a phone, lit, and doing nothing when pressed).
##
##   PROBE_SIZE=1440x900 tools/probe.sh firstbuild_tabs_probe -- --pictures=DIR
##   PROBE_SIZE=1024x768 tools/probe.sh firstbuild_tabs_probe -- --light --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh firstbuild_tabs_probe -- --pictures=DIR
##   godot --path . --resolution 1440x900 --script src/dev/firstbuild_tabs_probe.gd -- --pictures=DIR
##
## No network: the deployment is a port nobody answers.
## (a) The first build begun on the first visit's plate: its card up, the
##     tab's hand drawn to the glow (Builder.may_put).
## (b) A new tab (the strip's +): the card, its ring and the glow gone, the
##     new tab's hand nobody's guide's, the status line its own again.
## (c) On that empty tab Share is greyed and says why, in its tooltip at a
##     desk and when pressed anyway (a phone's top bar alike); Save says there
##     is nothing to save and asks no name.
## (d) A part put down there goes down, refused by nothing.
## (e) Back on the house's tab, the guide carries on where it was: the card
##     up on the same step, the hand drawn to the glow again.
##
## Pictures in --pictures=DIR. One PASS or FAIL line per check; it exits 1 on
## any FAIL.
extends "res://src/dev/studio_start_probe.gd"

const NOTHING_TO_SAVE := "Nothing to save yet: put a part on the baseplate first"
const NOTHING_TO_SHARE := "Nothing to share yet: put a part on the baseplate first"

var _tag: String = ""
## Everything the bar said, in order.
var _said: PackedStringArray = PackedStringArray()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var light: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given == "--light":
			light = true
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	var touch: bool = mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if touch else 0
	_tag = "%d_%s" % [window.x, "light" if light else "dark"]
	print("firstbuild_tabs_probe: a %dx%d window, %s, %s" % [window.x, window.y,
		"a phone" if touch else "a desktop", "light" if light else "dark"])
	ShellPrefs.put("first_build", "")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	if light:
		(_main.get("_shell") as Shell).run("theme_light")
		await _settle()
	var shell: Shell = _main.get("_shell")
	var bar: ModelBar = _main.get("_bar")
	var docs: DocumentManager = _main.get("_docs")
	var guide: FirstBuild = shell.first_build if shell != null else null
	_check(guide != null and bar != null and docs != null, "the app made its guide, bar and tabs")
	if guide == null or bar == null or docs == null:
		_finish()
		return
	bar.said.connect(func(text: String) -> void: _said.append(text))

	print("\n(a) the first build on the first visit's plate")
	guide.begin()
	await _a_while(30)
	await _settle()
	var house_doc: ModelDocument = docs.active().doc
	var house_view: DocView = docs.active()
	var card: Dictionary = guide.said()
	_check(guide.is_running() and (card["card"] as Rect2).size.x > 0.0,
		"it runs, its card up: %s · %s" % [card["step"], card["words"]])
	_check(house_doc.builder.may_put.is_valid(), "...the house's tab's hand kept to the glow (Builder.may_put)")
	var step_was: int = guide.step_index()
	await _picture("%s_1_first_build.png" % _tag)

	print("\n(b) a new tab")
	await bar.new_tab()
	await _a_while(20)
	await _settle()
	var tab_doc: ModelDocument = docs.active().doc
	_check(tab_doc != house_doc, "a new tab is shown (%d tabs)" % docs.views.size())
	card = guide.said()
	_check((card["card"] as Rect2).size.x <= 0.0 and not _ring_shown(guide) and not _glow_shown(guide),
		"its card, ring and glow are not on it: card %s" % card["card"])
	_check(not tab_doc.builder.may_put.is_valid() and not tab_doc.builder.magnet.is_valid(),
		"...and its hand is nobody's guide's (may_put %s)" % tab_doc.builder.may_put.is_valid())
	_check(guide.has_method(&"guiding") and not bool(guide.call(&"guiding")) and guide.is_running(),
		"...the guide waiting on its own tab, not guiding here")
	await _picture("%s_2_new_tab.png" % _tag)

	print("\n(c) Share and Save on the empty tab")
	var share: Button = _share_button(bar)
	_check(share != null and share.disabled, "Share is greyed on an empty model (%s)" % (share.name if share != null else "none"))
	if not touch and share != null:
		_check(share.tooltip_text.contains(NOTHING_TO_SHARE),
			"...its tooltip says why: \"%s\"" % share.tooltip_text.replace("\n", " / "))
	_said.clear()
	if share != null:
		await _tap(share)
	await _settle()
	_check(_said.has(NOTHING_TO_SHARE) or bar.status_text() == NOTHING_TO_SHARE,
		"...and pressed, says why: %s" % ", ".join(_said))
	await _picture("%s_3_share_waits.png" % _tag)
	var dialogs: int = BwDialog.open_now().size()
	_said.clear()
	var saved: Array = [null]
	(func() -> void: saved[0] = await bar._on_save()).call()
	await _a_while(20)
	await _settle()
	var asked: bool = BwDialog.open_now().size() > dialogs
	_check(not asked, "Save asks no name for an empty model (%d dialogs up)" % BwDialog.open_now().size())
	_check(saved[0] == false and (_said.has(NOTHING_TO_SAVE) or bar.status_text() == NOTHING_TO_SAVE),
		"...and says there is nothing to save: %s" % ", ".join(_said))
	await _picture("%s_4_save_empty.png" % _tag)
	# Put away whatever it asked, as Cancel would, for the rest of the walk.
	for dialog: BwDialog in BwDialog.open_now():
		dialog.close(BwDialog.Result.DISMISSED)
	await _a_while(20)

	print("\n(d) a part put down on the new tab")
	var refused: int = guide.refusals
	var hand: Builder = tab_doc.builder
	var plate: int = tab_doc.store.scenery.size()
	(_main.get("_verbs") as EditVerbs).set_mode("place")
	hand.held_part = "3001"
	await _a_while(6)
	var room: Rect2 = _main.call("_model_rect")
	_main.call("_refresh_preview", room.get_center())
	await _a_while(6)
	hand.place()
	await _a_while(10)
	await _settle()
	var placed: int = tab_doc.world.brick_count() - plate
	_check(placed >= 1 and guide.refusals == refused,
		"it goes down, refused by nothing: %d part(s), %d refusal(s)" % [placed, guide.refusals - refused])
	share = _share_button(bar)
	_check(share != null and not share.disabled, "...and Share is lit now there is something to share")
	await _picture("%s_5_new_tab_part.png" % _tag)

	print("\n(e) back on the house's tab")
	docs.show_view(house_view)
	await _a_while(20)
	await _settle()
	card = guide.said()
	_check(docs.active().doc == house_doc and guide.is_running() and (card["card"] as Rect2).size.x > 0.0,
		"the card is back: %s · %s" % [card["step"], card["words"]])
	_check(guide.step_index() == step_was, "...on the step it was at (%d, was %d)" % [guide.step_index(), step_was])
	_check(house_doc.builder.may_put.is_valid() and not tab_doc.builder.may_put.is_valid(),
		"...the house's hand kept to the glow again, the other tab's free")
	await _picture("%s_6_back_on_its_tab.png" % _tag)
	_finish()


## Share as the window shows it: the desk's bar's, a phone's top bar's.
func _share_button(bar: ModelBar) -> Button:
	var phone: Control = _main.get("_phone")
	if phone != null:
		return phone.call("controls_by_name").get("phone_share") as Button
	return bar.share_button


func _ring_shown(guide: FirstBuild) -> bool:
	var ring: Control = guide.get("_ring")
	return ring != null and ring.is_visible_in_tree()


func _glow_shown(guide: FirstBuild) -> bool:
	var ghost: Node3D = guide.get("_ghost")
	return ghost != null and ghost.is_visible_in_tree()


## [param control] pressed where it is drawn.
func _tap(control: Control) -> void:
	var at: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await process_frame
	await _a_while(3)


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "the first build is its own tab's: every check passed")
	quit(1 if _failures else 0)
