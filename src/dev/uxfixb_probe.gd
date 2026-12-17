## Booklet, Share and Open as finished surfaces (uxfixB, uxaudit3 #3, #4, #5).
##
##   godot --path . --resolution 1280x720 --script src/dev/uxfixb_probe.gd -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh uxfixb_probe --phone --pictures=DIR
##
## Booklet: its panel opened, the page the timeline's step is on is shown in
## the view's zone (the model's room, beside the panel), its steps' pictures
## drawn on it; it follows the timeline to another step's page; a click on it
## lays it out by hand over the whole window, and Escape there comes back to
## it; the panel shut, the model is back.
##
## Share: Full's few are the picture, the name, List it in the gallery and
## Publish; the challenge and Ask the builders are behind More options; the
## heading is not in capitals; the guidelines are one line of words, whole
## in the dialog's foot, over Publish.
##
## Open: Ctrl+O's command opens a dialog of cards, one Escape shuts it.
##
## And the printed booklet's head (Booklet.head) written to DIR/booklet_head.html
## for a browser's picture of its bar.
extends SceneTree

var _failures: int = 0
var _main: Node
var _pictures: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--phone") or args.has("--tablet"):
		Phone._on = 1
		Phone._wide = args.has("--tablet")
	for arg: String in args:
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
			DirAccess.make_dir_recursive_absolute(_pictures)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(150)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	var size: Vector2 = root.get_visible_rect().size
	var tag: String = "%dx%d" % [roundi(size.x), roundi(size.y)]
	print("\n  the window: %s" % tag)
	var bar: ModelBar = _main.get("_bar")
	var placed: int = await bar.open_with_progress("res://models/car.ldr")
	_check("the car is open (%d parts)" % placed, placed > 0)
	await _frames(30)
	_write_booklet_head()
	await _booklet(tag)
	await _share(tag)
	await _open(tag)
	print("")
	if _failures == 0:
		print("Booklet shows its page, Share does one job, Open is a dialog of cards")
	else:
		print("%d FAILURE(S)" % _failures)
	quit(1 if _failures else 0)


func _booklet(tag: String) -> void:
	print("\n  Booklet")
	if Phone.on() and not Phone.wide():
		# A phone keeps the Booklet's tools in its timeline's More, with no
		# panel beside the model (Main.toggle_booklet).
		print("  --    a phone's Booklet is its timeline's More: no page beside a panel")
		return
	await _main.call("toggle_booklet")
	await _frames(20)
	var steps: StepsBar = _main.get("_steps")
	_check("its panel is open", steps.booklet_open())
	var page: Control = _main.get("_booklet_page")
	if not _check("the page is shown", page != null and page.is_visible_in_tree()):
		return
	var zone: Control = _main.get("_over_model")
	var room: Rect2 = zone.get_global_rect()
	_check("in the view's zone, the model's room (%s, the zone %s)" % [_say(page.get_global_rect()), _say(room)],
		page.get_global_rect().is_equal_approx(room))
	for _n: int in 900:
		await process_frame
		var state: Dictionary = page.call("page_state")
		if not bool(state.get("laying", true)) and (state.get("drawn", []) as Array).size() > 0:
			break
	var shown: Dictionary = page.call("page_state")
	var at: Instructions.Step = steps.booklet_step()
	_check("on the timeline's step's page: step %d, page %s with steps %s, %s drawn" % [
		at.number if at != null else -1, shown.get("page"), shown.get("steps"), shown.get("drawn")],
		at != null and (shown.get("steps", []) as Array).has(at.number)
		and (shown.get("drawn", []) as Array).size() > 0)
	var parts_shown: bool = false
	for key: String in (shown.get("items", {}) as Dictionary):
		parts_shown = parts_shown or key.begins_with("page_parts_")
	_check("its parts list is on it", parts_shown)
	var panel: Control = steps.booklet_panel
	_check("its tools at the side: the panel ends where the page starts (%s | %s)" % [
		_say(panel.get_global_rect()), _say(page.get_global_rect())],
		panel.get_global_rect().end.x <= page.get_global_rect().position.x + 1.0)
	await _shot("booklet_%s" % tag)
	# The timeline to its last step: that step's page.
	steps.to_end()
	await _frames(60)
	var now: Instructions.Step = steps.booklet_step()
	for _n: int in 300:
		await process_frame
		var state: Dictionary = page.call("page_state")
		if now != null and (state.get("steps", []) as Array).has(now.number) and not bool(state.get("laying", true)):
			break
	shown = page.call("page_state")
	if now != null and at != null and now.number != at.number:
		_check("it follows the timeline to step %d's page (page %s, steps %s)" % [now.number, shown.get("page"),
			shown.get("steps")], (shown.get("steps", []) as Array).has(now.number))
	# A click on the page lays it out by hand; Escape there, the page again.
	var named: Dictionary = page.call("controls_by_name")
	var catcher: Control = named.get("booklet_page")
	if _check("the page is one target (booklet_page)", catcher != null and catcher.is_visible_in_tree()):
		await _click(catcher.get_global_rect().get_center())
		await _frames(20)
		var editor: Control = _main.get("_page_editor_made")
		_check("a click on it lays it out by hand", editor != null and editor.visible)
		await _key(KEY_ESCAPE)
		await _frames(10)
		_check("...and Escape there comes back to the page in the view",
			editor != null and not editor.visible and page.is_visible_in_tree())
	await _main.call("toggle_booklet")
	await _frames(10)
	_check("the panel shut, the page goes and the model is back", not page.is_visible_in_tree())


## The guidelines' line one line of words just over [param primary], where
## Publish publishes.
func _guidelines_over(agree: RichTextLabel, primary: Control) -> void:
	_check("the guidelines one line of words over %s (%s, %s; content %d tall)" % [primary.name,
		_say(agree.get_global_rect()), _say(primary.get_global_rect()), agree.get_content_height()],
		agree.is_visible_in_tree() and agree.get_line_count() == 1
		and agree.get_global_rect().end.y <= primary.get_global_rect().position.y + 1.0)


func _share(tag: String) -> void:
	print("\n  Share")
	var panel: Control = _main.get("_share_panel")
	panel.call("open")
	await _frames(40)
	var shown: PackedStringArray = panel.call("controls_shown")
	var signed_in: bool = (_main.get("_account") as Account).signed_in()
	# Signed out, Share it (a link with no account, uxfixW) and no List it in
	# the gallery, which needs the account; signed in, List it and Publish.
	_check("its few: %s" % ", ".join(shown), shown.has("share_name") and shown.has("share_list") == signed_in
		and (shown.has("share_publish") or shown.has("share_unlisted")) and not shown.has("share_enter")
		and not shown.has("share_question") and not shown.has("share_ask"))
	# One sentence and one primary: signed out, Share it and no Publish;
	# signed in, Publish (the lead, 12-08; uxfixW).
	var status: Label = panel.get("_status")
	var acts: Array = []
	for name: String in ["share_publish", "share_sign_in", "share_unlisted", "share_progress"]:
		if shown.has(name):
			acts.append(name)
	var one: Button = (panel.get("_publish") if signed_in else panel.get("_share_guest")) as Button
	var want: Array = ["share_publish"] if signed_in else ["share_unlisted"]
	_check("signed %s: one act, %s, the one primary, and no second sentence (%s; status \"%s\")" % [
		"in" if signed_in else "out", one.text, ", ".join(acts), status.text],
		acts == want and one.theme_type_variation == &"PrimaryButton"
		and (signed_in or one.text == "Share it") and not status.is_visible_in_tree())
	var agree: RichTextLabel = panel.get("_guidelines")
	var publish: Control = panel.get("_publish")
	var sign_in: Control = panel.get("_share_guest")
	var primary: Control = publish if publish.is_visible_in_tree() else sign_in
	# Signed out, Share it makes a link listed nowhere, and the guidelines'
	# line is under More options (uxaudit14 #7, growthA); signed in, before a
	# link, it is one line over Publish (below).
	if signed_in:
		_guidelines_over(agree, primary)
	else:
		_check("signed out, the guidelines' line under More options for a link listed nowhere",
			not agree.is_visible_in_tree())
	var held: BwPanel = BwPanel.of(panel)
	var face: Control = held.dialog.get("_panel")
	_check("the foot is whole in the window (%s in %s)" % [_say(primary.get_global_rect()),
		_say(root.get_visible_rect())], root.get_visible_rect().grow(1.0).encloses(primary.get_global_rect())
		and face.get_global_rect().grow(1.0).encloses(primary.get_global_rect()))
	await _shot("share_%s" % tag)
	if not signed_in:
		# Signed in (a token of the probe's own, as sharesimple's): Publish
		# the one primary, Sign in gone.
		var account: Account = _main.get("_account")
		await account.deployment.wait()
		account.email = "delivered+uxfixb-app@resend.dev"
		account._access = "uxfixb-probe-token"
		account._expires_at = Time.get_unix_time_from_system() + 3600.0
		account.over_13 = true
		account.state = Account.State.SIGNED_IN
		account.changed.emit()
		await _frames(20)
		var now: PackedStringArray = panel.call("controls_shown")
		var publish_now: Button = panel.get("_publish")
		_check("signed in: Publish the one primary, Sign in gone (%s)" % ", ".join(now),
			now.has("share_publish") and not now.has("share_sign_in") and publish_now.is_visible_in_tree()
			and publish_now.theme_type_variation == &"PrimaryButton")
		_guidelines_over(agree, publish_now)
		await _shot("share_signed_in_%s" % tag)
	panel.call("show_more", true)
	await _frames(20)
	var more: Dictionary = panel.call("controls_by_name")
	_check("More options has Ask the builders", more.has("share_question") and more.has("share_ask"))
	var heading: Label = null
	for node: Node in panel.find_children("*", "Label", true, false):
		if (node as Label).text == "Ask the builders":
			heading = node
	_check("its heading in the heading role, not in capitals", heading != null and not heading.uppercase
		and heading.theme_type_variation == &"SectionHeader")
	await _shot("share_more_%s" % tag)
	panel.visible = false
	await _frames(10)


func _open(tag: String) -> void:
	print("\n  Open")
	(_main.get("_shell") as Shell).run("open")
	await _frames(40)
	var dialog: Control = _main.get("_open_dialog")
	_check("Open is a dialog of cards", dialog != null and dialog.is_visible_in_tree()
		and int((dialog.call("page_state") as Dictionary).get("cards", 0)) > 0)
	# The examples' pictures ship with the app: every card has its picture
	# as it opens, none blank (the lead, 12-08: five blank cards at 1280).
	await _frames(4)
	var state: Dictionary = dialog.call("page_state")
	_check("every card has its picture as it opens (%d of %d)" % [int(state["pictured"]), int(state["cards"])],
		int(state["cards"]) > 0 and int(state["pictured"]) == int(state["cards"]))
	await _shot("open_%s" % tag)
	await _key(KEY_ESCAPE)
	await _frames(6)
	_check("one Escape shuts it", not dialog.is_visible_in_tree())


## The printed booklet's head, its bar, and a page's worth of nothing, for a
## browser to draw.
func _write_booklet_head() -> void:
	if _pictures.is_empty():
		return
	var document := Booklet.Document.new()
	document.title = "Car"
	var html: String = Booklet.head(document) + "<section class=\"page steps\" id=\"page-1\"></section>" + Booklet.TAIL
	var file := FileAccess.open(_pictures.path_join("booklet_head.html"), FileAccess.WRITE)
	file.store_string(html)
	file.close()


func _shot(name: String) -> void:
	if _pictures.is_empty():
		return
	await _frames(6)
	root.get_texture().get_image().save_png(_pictures.path_join(name + ".png"))


func _click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		Input.parse_input_event(event)
		await process_frame
	await _frames(2)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await _frames(2)


func _say(rect: Rect2) -> String:
	return "%d,%d %dx%d" % [roundi(rect.position.x), roundi(rect.position.y),
		roundi(rect.size.x), roundi(rect.size.y)]


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
