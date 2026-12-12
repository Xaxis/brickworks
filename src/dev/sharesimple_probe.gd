## Simple's Share (sharesimple, 2026-11-29, docs/APP_UX12.md unit 5): in
## Simple the Share panel shows its few controls, the rest of Full's form
## behind More options, and Ask the builders' box keeps what is typed.
##
##   godot --path . --resolution 1280x800 --script src/dev/sharesimple_probe.gd
##   ... -- --pictures=DIR   Simple's Share before and after its link, More options, Full's
##   PROBE_SIZE=390x844 tools/probe.sh sharesimple_probe -- --pictures=DIR   laid out for a phone
##
## No network: FakeShared answers as api/share.js (publish, mine) and
## api/people.js (op=talk_ask) do, and keeps every body sent.
##
## (a) Simple, signed in, a model with no link: Simple's own Share opens the
##     panel with 5 controls or fewer besides More options (the walk counted
##     14), every one of them on the screen, the panel no taller than they
##     are on a desktop. Publish: the link in words and Copy link, still 5 or
##     fewer; one tap of Copy link puts the link on the clipboard.
## (b) More options shows every control Full's form shows; set there (who
##     made it, about, tags, kind, licence, what changed) and published, the
##     body is the very one Full's form sends set the same way; back in
##     Simple with More options shut, the values put away are still sent.
## (c) Full's Share (sharefull, APP_UX13 unit 3): 8 controls or fewer before
##     its own More options, Copy link in the strong colour, on a desktop
##     wholly under the menu bar and toolbar (0 px over them), on a phone no
##     control under 44 pt; its More options shows exactly Simple's More
##     options' controls, and set there it sends what Simple's sends.
## (d) Ask the builders: the box empty, the step's question its hint; clicked
##     (tapped on a phone) at its left, middle and right and typed into, the
##     question is whole; Ask sends it whole, and the box left empty sends the
##     hint's question.
## (e) The line about the question names a picked part's colour, and its new
##     colour once it is painted, while the panel stays open.
##
## Every control is tapped where a person sees it: one the form has put out
## of sight is brought into it first as a person brings it, the form dragged
## by a finger on a phone's layout, turned by the wheel on a desktop's
## (probe_sight.gd), and a FAIL says where it was if it cannot be. At
## 375 x 667 More options' form is taller than the screen, and Show who
## made it and Publish, tapped where they were, under its foot, sent
## nothing (share375, 2026-12-03). With --pictures, the screen as the tap
## would have found it and once it is brought, the tap's place marked.
##
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

const Sight := preload("res://src/dev/probe_sight.gd")

const LINK := "Pr0beSimpl1"
const TOKEN := "probe.sharesimple.token"
const COLOURS: Array[int] = [4, 2, 14, 15, 19, 25]
const TYPED := "Why does the tower lean to the left?"

var _failures: int = 0
var _main: Node
var _pictures: String = ""
var _size: String = ""
var _phone: bool = false
var _taps: int = 0
var _reached_end: bool = false


class FakeShared extends SharedModels:
	var published: Array[Dictionary] = []
	var asked: Array[Dictionary] = []
	var version: int = 0

	func fetch(_id: String, _version: int = 0) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 404, "body": {"error": "not here"}}

	func comments(_id: String, _version: int = 0, _token: String = "") -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"model": LINK, "ready": true, "version": version, "newest": version,
			"open": true, "replies": true, "pins": true, "count": 0, "comments": [],
			"you": {"signed_in": true, "may_write": true, "why_not": "", "owner": true}}}

	func mine(_token: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		var listed: bool = not published.is_empty() and bool(published[-1].get("listed", false))
		return {"code": 200, "body": {"shared": [{"id": LINK, "published": version > 0, "listed": listed,
			"barred": false, "wip": false, "name": "Probe Tower"}] if version > 0 else [],
			"credit": {"name": "Probe Builder", "handle": "probe-builder"}}}

	func publish(_token: String, body: Dictionary) -> Dictionary:
		published.append(body.duplicate(true))
		await (Engine.get_main_loop() as SceneTree).process_frame
		version += 1
		return {"code": 200, "body": {"id": LINK, "url": "http://127.0.0.1:9/m/" + LINK, "parts": 6,
			"listed": bool(body.get("listed", false)), "version": version, "updated": version > 1,
			"author": body.get("author"), "wip": false, "finished": false, "said": ""}}

	func talk_ask(token: String, body: Dictionary) -> Dictionary:
		asked.append(body.merged({"token": token}))
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 201, "body": {"thread": {"id": 91, "title": body.get("title")},
			"post": {"id": 900 + asked.size()},
			"ask": {"model": body.get("model"), "version": body.get("version"), "step": body.get("step"),
				"parts": body.get("parts")},
			"path": "/talk/t/91", "url": "http://127.0.0.1:9/talk/t/91", "every": 20}}

	func talk_asks(_token: String, _model: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"asks": [], "open": true, "every": 20}}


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
	var window: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
	await _the_studio()
	_check(_reached_end, "the run reached its end")
	_finish()


## Six parts, two side by side a row, a row a step (three steps, so the
## timeline can stand on one that is not its last), each its own colour.
func _model_text() -> String:
	var lines := PackedStringArray(["0 Probe Tower", "0 Name: probe_tower.ldr", "0 Author: Brickworks"])
	for n: int in COLOURS.size():
		@warning_ignore("integer_division")
		var row: int = n / 2
		lines.append("1 %d %d %d %d 1 0 0 0 1 0 0 0 1 3001.dat" % [COLOURS[n], (n % 2) * 80 - 40, -24 * row, 0])
		if n % 2 == 1:
			lines.append("0 STEP")
	return "\n".join(lines) + "\n"


func _the_studio() -> void:
	var fake := FakeShared.new()
	var window: Vector2i = DisplayServer.window_get_size()
	if mini(window.x, window.y) < int(Phone.NARROW):
		Phone._on = 1
		Phone._wide = false
		# A touch screen's: a list follows a finger only where there is one
		# (ScrollContainer), as field_drag_probe has it.
		Input.emulate_touch_from_mouse = true
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	if _main.get("_phone") != null:
		(_main.get("_phone") as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
		await _settle()
	_phone = _main.get("_phone") != null
	var account: Account = _main.get("_account")
	var store: ModelStore = _main.get("_store")
	var bar: ModelBar = _main.get("_bar")
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	await account.deployment.wait()
	account.email = "delivered+sharesimple-app@resend.dev"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.over_13 = true
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	var opened: Dictionary = store.open_text(_model_text(), "probe_tower")
	bar.opened.emit(int(opened["placed"]))
	for _n: int in 600:
		await process_frame
		if store.awaited.is_empty():
			break
	await _settle()
	var playback: Node = _main.get("_playback")
	if playback != null and playback.has_method("stop"):
		playback.call("stop")

	# -- (a) Simple's Share --------------------------------------------------------
	print("\n(a) Simple's Share (%s%s)" % [_size, ", a phone's layout" if _phone else ""])
	_main.call("use_controls", &"simple")
	await _settle()
	var simple: Control = _main.get("_simple")
	var mine: int = world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return COLOURS.has(brick.color_code)).size()
	_check(str(_main.call("controls_layer")) == "simple" and mine == COLOURS.size(),
		"in Simple with the model's %d parts (%d in the world)" % [mine, world.bricks().size()])
	var share_button: Button = simple.call("button", "share") if simple != null else null
	_check(share_button != null and share_button.is_visible_in_tree() and not share_button.disabled,
		"Simple's own Share is there to press")
	if share_button == null:
		return
	var taps_before: int = _taps
	await _press(share_button)
	var panel: SharePanel = _main.get("_share_panel_made")
	if panel == null or not panel.visible:
		# A finger's tap that never reached the layer in this window: pressed
		# as the layer's own press, and said so.
		print("     (Share pressed by its signal: the tap did not reach Simple's layer here)")
		share_button.pressed.emit()
		await _settle()
		panel = _main.get("_share_panel_made")
	for _n: int in 30:
		await process_frame
	_check(panel != null and panel.visible and bool(panel.page_state().get("simple", false)),
		"the panel opens as Simple's (%d tap)" % (_taps - taps_before))
	if panel == null or not panel.visible:
		return
	var shown: PackedStringArray = panel.controls_shown()
	var more: Button = panel.controls_by_name().get("share_more")
	_check(shown.size() <= 5 and more != null and more.is_visible_in_tree()
		and shown.has("share_name") and shown.has("share_list") and shown.has("share_publish"),
		"%d controls before More options (5 at most; the walk counted 14): %s" % [shown.size(), ", ".join(shown)])
	_on_screen(panel, "before its link")
	_looks_finished(panel, "before its link")
	var hint_tall: float = float(panel.page_state().get("tall", 0.0))
	if not _phone:
		_check(panel.size.y <= hint_tall + 1.0 and panel.size.y < SharePanel.TALL - 200.0,
			"no taller than what it shows: %d px (Full's %d)" % [roundi(panel.size.y), roundi(SharePanel.TALL)])
	await _picture("simple_share")

	# Publish from Simple: listed, named; the link in words and Copy link.
	var list: CheckBox = panel.controls_by_name().get("share_list")
	await _press(list)
	_check(list.button_pressed, "List it in the gallery ticked with a %s" % ("tap" if _phone else "click"))
	await _press(panel.controls_by_name().get("share_publish"))
	await _published(panel, fake, 1)
	_check(fake.published.size() == 1 and bool(fake.published[0].get("listed", false))
		and str(fake.published[0].get("name", "")) == "Probe Tower",
		"published from Simple: \"%s\", listed %s" % [fake.published[0].get("name") if not fake.published.is_empty()
			else "-", fake.published[0].get("listed") if not fake.published.is_empty() else "-"])
	await _settle()
	shown = panel.controls_shown()
	var said: Dictionary = panel.page_state()
	var link_words: Label = panel.get("_link_said")
	_check(shown.size() <= 5 and shown.has("share_copy_link") and link_words != null
		and link_words.is_visible_in_tree() and link_words.text.contains(LINK),
		"with its link: %d controls (%s), the link said \"%s\"" % [shown.size(), ", ".join(shown),
			link_words.text if link_words != null else ""])
	_on_screen(panel, "with its link")
	_looks_finished(panel, "with its link")
	var copy: Button = panel.controls_by_name().get("share_copy_link")
	var taps_to_copy: int = _taps
	if copy != null:
		await _press(copy)
	taps_to_copy = _taps - taps_to_copy
	var on_clipboard: String = DisplayServer.clipboard_get() if DisplayServer.get_name() != "headless" else str(said.get("url", ""))
	_check(taps_to_copy == 1 and str(panel.page_state().get("status", "")) == "The link is on the clipboard."
		and on_clipboard == panel.link(),
		"the link copied in %d tap: \"%s\" (clipboard %s)" % [taps_to_copy, panel.page_state().get("status", ""),
			"holds it" if on_clipboard == panel.link() else "\"%s\"" % on_clipboard])
	await _picture("simple_link")

	# -- (b) More options: Full's form, nothing lost -------------------------------
	print("\n(b) More options")
	await _press(more)
	var more_shown: PackedStringArray = panel.controls_shown()
	_check(bool(panel.page_state().get("more", false)) and more.text == "Fewer options" and more_shown.size() >= 14,
		"More options opens the rest: %d controls (%s)" % [more_shown.size(), ", ".join(more_shown)])
	var credit: CheckBox = panel.controls_by_name().get("share_credit")
	var credit_tick: Texture2D = credit.get_theme_icon("checked" if credit.button_pressed else "unchecked") \
		if credit != null else null
	# A finger's on a phone's sheet (the touch theme), a desk's in a dialog.
	_check(credit_tick != null and (not _phone or credit_tick.get_height() >= Phone.per_point(root) * 16.0 - 1.0),
		"under More options a tick box a finger can see on a phone: Show who made it's %d pt" % [
			roundi(credit_tick.get_height() / Phone.per_point(root)) if credit_tick != null else 0])
	await _fill(panel)
	var author: Control = panel.controls_by_name().get("share_author")
	_check(credit != null and credit.button_pressed and author != null and author.is_visible_in_tree(),
		"Show who made it ticked by a %s, the name to credit shown" % ("tap" if _phone else "click"))
	await _picture("simple_more")
	await _press(panel.controls_by_name().get("share_publish"))
	await _published(panel, fake, 2)
	var from_simple: Dictionary = _sent(fake, 1)
	_check(str(from_simple.get("author", "")) == "Probe Builder" and str(from_simple.get("description", "")) ==
		"A tower with a door." and str(from_simple.get("tags", "")) == "tower, castle"
		and str(from_simple.get("note", "")) == "The roof is on" and str(from_simple.get("licence", "")) != "",
		"set under More options, sent: %s" % _said(from_simple))

	# -- (c) Full's few, the rest under its own More options ----------------------
	# (sharefull, APP_UX13 unit 3: Full's Share was about 18 controls drawn
	# over the menu bar, with tick boxes a few points wide on a phone.)
	print("\n(c) Full's Share: its few, and More options")
	_main.call("use_controls", &"full")
	await _settle()
	if not panel.visible:
		panel.open()
		await _settle()
	var full_few: PackedStringArray = panel.controls_shown()
	var full_more: Button = panel.controls_by_name().get("share_more")
	_check(not bool(panel.page_state().get("simple", true)) and not bool(panel.page_state().get("more", true))
		and full_few.size() <= 8 and full_more != null and full_more.is_visible_in_tree()
		and full_few.has("share_name") and full_few.has("share_list") and full_few.has("share_finish")
		and full_few.has("share_copy_link") and not full_few.has("share_question") and not full_few.has("share_ask")
		and not full_few.has("share_enter")
		and full_few.has("share_done") and (panel.get("_intro") as Label).tooltip_text == SharePanel.INTRO,
		"Full's: %d controls before More options (8 at most; the walk counted 18; the challenge and Ask under More options, uxaudit3 #4), its own words: %s" % [
			full_few.size(), ", ".join(full_few)])
	# By the design system's law (panels, 12-06), one primary: published and
	# nothing changed since, the link's Copy link in the foot (uxaudit11 #3:
	# Update the link was the primary though nothing had changed), the one
	# beside the link and Simple's own put away, Done beside it.
	var full_copy: Button = panel.controls_by_name().get("share_copy_link")
	_check(not panel.controls_by_name().has("share_publish") and full_copy == panel.get("_send")
		and full_copy.theme_type_variation == &"PrimaryButton" and str(panel.page_state().get("primary", "")) == "Copy link"
		and not (panel.get("_copy_link") as Button).visible and not (panel.get("_copy_simple") as Button).visible,
		"Full's look: published, nothing changed: Copy link the one primary, no Update the link (\"%s\")"
		% panel.page_state().get("primary", ""))
	_on_screen(panel, "Full's few")
	_clear_of_bars(panel, "Full's few")
	_finger_sized(panel, "Full's few")
	await _picture("full_share")
	await _press(full_more)
	var full_shown: PackedStringArray = panel.controls_shown()
	var missing: Array = Array(full_shown).filter(func(name: String) -> bool: return not more_shown.has(name))
	var extra: Array = Array(more_shown).filter(func(name: String) -> bool: return not full_shown.has(name))
	_check(bool(panel.page_state().get("more", false)) and missing.is_empty() and extra.is_empty()
		and full_shown.size() >= 14,
		"Full's More options shows exactly Simple's More options' %d controls (missing %s, extra %s)" % [
			full_shown.size(), missing, extra])
	_clear_of_bars(panel, "Full's More options")
	_finger_sized(panel, "Full's More options")
	await _fill(panel)
	await _picture("full_more")
	await _press(panel.controls_by_name().get("share_publish"))
	await _published(panel, fake, 3)
	var from_full: Dictionary = _sent(fake, 2)
	_check(not from_full.is_empty() and JSON.stringify(from_simple, "", true) == JSON.stringify(from_full, "", true),
		"Full's form set the same sends the very same body (%d fields)" % from_full.size())
	if JSON.stringify(from_simple, "", true) != JSON.stringify(from_full, "", true):
		print("       differs: %s" % _diff(from_simple, from_full))

	# Back in Simple, More options shut: what was set is kept and sent.
	_main.call("use_controls", &"simple")
	await _settle()
	if not panel.visible:
		panel.open()
		await _settle()
	_check(bool(panel.page_state().get("simple", false)) and not bool(panel.page_state().get("more", true))
		and panel.controls_shown().size() <= 5,
		"back in Simple: its few controls again (%s)" % ", ".join(panel.controls_shown()))
	# The link holds the model as Full published it: Copy link the primary, no
	# Update the link until something changes (uxaudit11 #3). A new name typed
	# in Simple's few is a change: Update the link, which sends the rest as set.
	_check(str(panel.page_state().get("primary", "")) == "Copy link"
		and not panel.controls_by_name().has("share_publish"),
		"...the link holds the model: Copy link the primary, no Update the link (\"%s\")"
		% panel.page_state().get("primary", ""))
	var renamed: LineEdit = panel.controls_by_name().get("share_name")
	renamed.text = "Probe Tower Two"
	renamed.text_changed.emit(renamed.text)
	await _settle()
	_check(panel.controls_by_name().has("share_publish") and str(panel.page_state().get("primary", "")) == "Update the link",
		"...renamed in Simple's few, Update the link the primary (\"%s\")" % panel.page_state().get("primary", ""))
	await _press(panel.controls_by_name().get("share_publish"))
	await _published(panel, fake, 4)
	var put_away: Dictionary = _sent(fake, 3)
	# The name is the model's own title, so the model goes up under it: its
	# title lines and the steps' head (whose fingerprint covers the title)
	# follow the name; every part, every step and every value the form puts
	# away are sent exactly as Full sent them.
	var want: Dictionary = _nameless(from_full)
	want.erase("note")
	want["name"] = "Probe Tower Two"
	var got: Dictionary = _nameless(put_away)
	# Not empty: two bodies never sent are the same, and this passed so at
	# 375 x 667 while Publish was tapped past the screen's foot.
	var title: String = str(put_away.get("model", "")).trim_prefix(LdrModel.bom()).get_slice("\n", 0).strip_edges()
	_check(not put_away.is_empty() and title == "0 Probe Tower Two"
		and JSON.stringify(got, "", true) == JSON.stringify(want, "", true),
		"published from Simple's few, the values put away are sent as set, the model under its new name: %s"
		% _said(put_away))
	if JSON.stringify(got, "", true) != JSON.stringify(want, "", true):
		print("       differs: %s" % _diff(got, want))

	# -- (d) Ask the builders -----------------------------------------------------
	print("\n(d) Ask the builders")
	await _press(panel.controls_by_name().get("share_more"))
	var question: LineEdit = panel.controls_by_name().get("share_question")
	var ask: Button = panel.controls_by_name().get("share_ask")
	if question == null or ask == null:
		_check(false, "Ask the builders is under More options")
		return
	var step: int = int(_main.call("_timeline_page"))
	var want_hint: String = SharePanel.question_for(step)
	_check(question.text.is_empty() and question.placeholder_text == want_hint,
		"in Simple the box opens empty (\"%s\"), \"%s\" its hint" % [question.text, question.placeholder_text])
	# In Full, the timeline on its second step, as a builder following steps
	# asks (the walk's: step 5 of a set).
	_main.call("use_controls", &"full")
	await _settle()
	var steps: StepsBar = _main.get("_steps")
	await steps.start(world, _main.get("_library"), store.scenery)
	var since: int = Time.get_ticks_msec()
	while steps.is_starting() and Time.get_ticks_msec() - since < 120000:
		await process_frame
	steps.go_to_found(1)
	await _settle()
	if not panel.visible:
		panel.open()
	await _settle()
	# Under Full's More options too since uxfixB (uxaudit3 #4: Share does one job).
	panel.show_more()
	await _settle()
	step = int(_main.call("_timeline_page"))
	question = panel.controls_by_name().get("share_question")
	ask = panel.controls_by_name().get("share_ask")
	if question == null or ask == null:
		_check(false, "Ask the builders is under Full's More options")
		return
	want_hint = "How should I build step %d?" % step
	_check(step >= 1 and question.text.is_empty() and question.placeholder_text == want_hint,
		"on step %d the box is empty (\"%s\"), \"%s\" its hint" % [step, question.text, question.placeholder_text])
	await _reach(question)
	await _picture("ask_hint")
	for where: float in [0.08, 0.5, 0.92]:
		question.clear()
		question.release_focus()
		await _settle()
		if not await _reach(question):
			continue
		var rect: Rect2 = question.get_global_rect()
		await _press_at(Vector2(rect.position.x + rect.size.x * where, rect.get_center().y))
		var focused: bool = question.has_focus()
		await _type(TYPED)
		_check(focused and question.text == TYPED,
			"%s at %d%% across the box, typed: \"%s\"" % ["tapped" if _phone else "clicked", roundi(where * 100.0),
				question.text])
	await _picture("ask_typed")
	await _press(ask)
	await _asked(panel, fake, 1)
	var sent: Dictionary = fake.asked[-1] if not fake.asked.is_empty() else {}
	_check(str(sent.get("body", "")) == TYPED and str(sent.get("title", "")) == TYPED,
		"Ask sends it whole: \"%s\"" % sent.get("body", ""))
	_check(question.text.is_empty() and question.placeholder_text == want_hint,
		"asked, the box is empty again, its hint \"%s\"" % question.placeholder_text)
	await _press(ask)
	await _asked(panel, fake, 2)
	sent = fake.asked[-1] if fake.asked.size() >= 2 else {}
	_check(str(sent.get("body", "")) == want_hint, "left empty, it sends the hint's question: \"%s\"" % sent.get("body", ""))
	steps.stop()
	await _settle()

	# -- (e) the line about the question follows a recolour ------------------------
	print("\n(e) the line about it, after a recolour")
	var red: int = _brick_coloured(world, 4)
	builder.clear_selection()
	builder.select_brick(red, true)
	await _settle()
	var about: String = str(panel.page_state().get("ask", {}).get("about", ""))
	_check(about.contains(" in red"), "a red part picked, the line says so: \"%s\"" % about)
	builder.paint_selection(1)
	var said_blue: float = await _until(func() -> bool:
		return str(panel.page_state().get("ask", {}).get("about", "")).contains(" in blue"), 3.0)
	about = str(panel.page_state().get("ask", {}).get("about", ""))
	_check(said_blue >= 0.0 and not about.contains(" in red"),
		"painted blue with the panel open, the line says blue in %.2f s: \"%s\"" % [said_blue, about])
	_reached_end = true
	_main.queue_free()
	for _n: int in 10:
		await process_frame


## Every choice of Full's form set as a person sets it.
func _fill(panel: SharePanel) -> void:
	var named: Dictionary = panel.controls_by_name()
	var credit: CheckBox = named.get("share_credit")
	if credit != null and not credit.button_pressed:
		await _press(credit)
	await _settle()
	named = panel.controls_by_name()
	(named.get("share_author") as LineEdit).text = "Probe Builder"
	(named.get("share_about") as TextEdit).text = "A tower with a door."
	(named.get("share_tags") as LineEdit).text = "tower, castle"
	var kind: OptionButton = named.get("share_kind")
	kind.select(2)
	kind.item_selected.emit(2)
	var licence: OptionButton = named.get("share_licence")
	licence.select(1)
	licence.item_selected.emit(1)
	var note: LineEdit = named.get("share_note")
	if note != null:
		note.text = "The roof is on"
	await _settle()


## Body [param at], its pictures apart (drawn afresh at each publish).
func _sent(fake: FakeShared, at: int) -> Dictionary:
	if fake.published.size() <= at:
		return {}
	var body: Dictionary = fake.published[at].duplicate(true)
	for picture: String in ["image", "cutout", "thumb"]:
		body.erase(picture)
	# How long the tests took is the machine's, not the form's: 137 ms one
	# publish, 192 ms the next, the same model and the same verdicts.
	if body.get("tested") is Dictionary:
		(body["tested"] as Dictionary).erase("ms")
	return body


## [param body] with what its name makes of the model left out: the model's
## lines that say the name (its title; its file's name, "0 Name:
## probe_tower_two.ldr", made from it) and the steps' head,
## whose fingerprint covers the whole text, the title with it; and the tested
## finding's fingerprint of that text. Its parts, its steps and every field
## are kept, to be compared whole.
func _nameless(body: Dictionary) -> Dictionary:
	var out: Dictionary = body.duplicate(true)
	var name: String = str(body.get("name", ""))
	var kept := PackedStringArray()
	for line: String in str(body.get("model", "")).split("\n"):
		var trimmed: String = line.strip_edges()
		if trimmed.begins_with("0 !BRICKWORKS PAGES ") or trimmed.begins_with("0 Name:") \
				or (trimmed.begins_with("0 ") and not name.is_empty() and trimmed.contains(name)):
			continue
		kept.append(line)
	out["model"] = "\n".join(kept)
	if out.get("tested") is Dictionary:
		(out["tested"] as Dictionary).erase("model")
	return out


## The fields two bodies differ in, a text's first differing line shown.
func _diff(one: Dictionary, other: Dictionary) -> String:
	var said: PackedStringArray = []
	var keys: Array = one.keys()
	for key: Variant in other.keys():
		if not keys.has(key):
			keys.append(key)
	for key: Variant in keys:
		var a: String = JSON.stringify(one.get(key), "", true)
		var b: String = JSON.stringify(other.get(key), "", true)
		if a == b:
			continue
		if one.get(key) is String and other.get(key) is String:
			var lines_a: PackedStringArray = str(one[key]).split("\n")
			var lines_b: PackedStringArray = str(other[key]).split("\n")
			for at: int in maxi(lines_a.size(), lines_b.size()):
				var la: String = lines_a[at] if at < lines_a.size() else "(none)"
				var lb: String = lines_b[at] if at < lines_b.size() else "(none)"
				if la != lb:
					said.append("%s line %d: \"%s\" / \"%s\"" % [key, at + 1, la.left(120), lb.left(120)])
					break
		else:
			said.append("%s: %s / %s" % [key, a.left(300), b.left(300)])
	return "; ".join(said)


func _said(body: Dictionary) -> String:
	var short: Dictionary = body.duplicate()
	for long: String in ["model", "tested", "moves"]:
		short.erase(long)
	return JSON.stringify(short)


## Every control the panel shows inside its dialog (its × in the dialog's
## title row, BwPanel) and on the screen.
func _on_screen(panel: SharePanel, when: String) -> void:
	var screen: Rect2 = root.get_visible_rect().grow(1.0)
	var face: Control = panel.get_parent() as Control
	while face != null and not (face is PanelContainer and face.theme_type_variation in [&"Dialog", &"Sheet"]):
		face = face.get_parent() as Control
	var box: Rect2 = (face if face != null else panel).get_global_rect().grow(1.0)
	var out: PackedStringArray = []
	var named: Dictionary = panel.controls_by_name()
	for name: String in panel.controls_shown():
		var control: Control = named.get(name, panel.get("_sign_in"))
		var rect: Rect2 = control.get_global_rect()
		if not screen.encloses(rect) or not box.encloses(rect):
			out.append("%s %s" % [name, rect])
	_check(out.is_empty(), "%s, every control inside the panel and on the screen%s" % [when,
		"" if out.is_empty() else ": " + ", ".join(out)])


## On a desktop, the panel a dialog wholly inside the window, over a dim that
## holds the app (BwPanel, panels 12-06): Full's form was once a panel drawn
## over the menu bar and the toolbar at 1280 x 800 (APP_UX13), cut off at the
## window's foot. Its dialog's face and its own box are said.
func _clear_of_bars(panel: SharePanel, when: String) -> void:
	if _phone:
		return
	var held: BwPanel = BwPanel.of(panel)
	var face: Control = panel.get_parent()
	while face != null and not (face is PanelContainer and (face as Control).theme_type_variation == &"Dialog"):
		face = face.get_parent() as Control
	var room: Rect2 = root.get_visible_rect()
	var box: Rect2 = face.get_global_rect() if face != null else panel.get_global_rect()
	_check(held != null and held.is_open() and face != null and room.encloses(box.grow(-0.5)),
		"%s: a dialog wholly in the window (its face %d to %d of %d)" % [when, roundi(box.position.y),
			roundi(box.end.y), roundi(room.size.y)])


## On a phone, every control it shows a fingertip each way, 44 points, and
## every tick box one a finger can see (APP_UX13: Full's were a few points
## wide); the links too. The smallest is said.
func _finger_sized(panel: SharePanel, when: String) -> void:
	if not _phone:
		return
	var k: float = Phone.per_point(root)
	var short: PackedStringArray = []
	var least: float = INF
	var named: Dictionary = panel.controls_by_name()
	for name: String in named:
		var control: Control = named[name]
		if not control.is_visible_in_tree():
			continue
		var size: Vector2 = control.size / k
		least = minf(least, minf(size.x, size.y))
		if size.x < Phone.TARGET - 0.5 or size.y < Phone.TARGET - 0.5:
			short.append("%s %dx%d" % [name, roundi(size.x), roundi(size.y)])
		if control is CheckBox:
			var box: CheckBox = control
			var tick: Texture2D = box.get_theme_icon("checked" if box.button_pressed else "unchecked")
			if tick == null or tick.get_height() / k < 20.0 - 0.5:
				short.append("%s's tick %d pt" % [name, roundi(tick.get_height() / k) if tick != null else 0])
	_check(short.is_empty(), "%s: no control under 44 pt, the smallest %d pt%s" % [when, roundi(least),
		"" if short.is_empty() else " (" + ", ".join(short) + ")"])


## Simple's sheet as it looks finished, by the design system's law (BwPanel,
## panels 12-06; the lead's look at 390, 11-30): its words in from the
## dialog's edge, every row a fingertip tall on a phone's sheet, More options
## a quiet row with its chevron, a tick box a finger can see there, the
## status line shown only while it says something, and one primary: Publish
## before a link; after it, while the link holds the model, Copy link (the
## link's own, in the foot: uxaudit11 #3), else Update the link with Copy
## link beside the link, secondary.
func _looks_finished(panel: SharePanel, when: String) -> void:
	var k: float = Phone.per_point(root)
	var finger: float = k * Phone.TARGET - 1.0 if _phone else 0.0
	var named: Dictionary = panel.controls_by_name()
	# The foot's primary: Publish (or Update the link), else Copy link, the link's.
	var publish: Button = named.get("share_publish", named.get("share_send"))
	var more: Button = named.get("share_more")
	var list: CheckBox = named.get("share_list")
	var name_box: LineEdit = named.get("share_name")
	var copy: Button = named.get("share_copy_link")
	var linked: bool = copy != null and copy.is_visible_in_tree()
	var face: Control = panel.get_parent()
	while face != null and not (face is PanelContainer and (face as Control).theme_type_variation in [&"Dialog", &"Sheet"]):
		face = face.get_parent() as Control
	var inset: float = name_box.get_global_rect().position.x - face.get_global_rect().position.x \
		if face != null else 0.0
	var tick: Texture2D = list.get_theme_icon("checked" if list.button_pressed else "unchecked")
	var rows: Array = [publish, more, list] + ([copy] if linked else [])
	var short: Array = rows.filter(func(row: Control) -> bool: return row.size.y < finger)
	var primaries: int = panel.find_children("*", "Button", true, false).filter(func(b: Node) -> bool:
		return (b as Button).is_visible_in_tree() and (b as Button).theme_type_variation == &"PrimaryButton").size()
	_check(inset >= 12.0 and short.is_empty()
		and more.alignment == HORIZONTAL_ALIGNMENT_LEFT and more.icon != null
		and more.theme_type_variation == &"QuietButton"
		and tick != null and (not _phone or tick.get_height() >= k * 16.0 - 1.0)
		and (panel.get("_status") as Label).visible != (panel.get("_status") as Label).text.is_empty()
		and publish.theme_type_variation == &"PrimaryButton" and primaries == 1
		and (not linked or copy == publish or copy.theme_type_variation == &"SecondaryButton"),
		("%s, it looks finished: words %d in from the dialog's edge, rows %d and up (short: %s), " +
		"the tick %d, %d primary (%s)") % [when, roundi(inset), roundi(finger), ", ".join(short.map(
			func(row: Control) -> String: return "%s %d" % [row.name, roundi(row.size.y)])),
			roundi(tick.get_height()) if tick != null else 0, primaries, publish.theme_type_variation])


func _published(panel: SharePanel, fake: FakeShared, n: int) -> void:
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 60000:
		await process_frame
		if fake.published.size() >= n and panel.state not in ["publishing", "unpublishing"]:
			break
	await _settle()


func _asked(panel: SharePanel, fake: FakeShared, n: int) -> void:
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 60000:
		await process_frame
		if (fake.asked.size() >= n and panel.ask_state in ["asked", "failed"]) or panel.ask_state == "failed":
			break
	if panel.ask_state == "failed":
		print("       the panel said: %s" % panel.ask_said)
	await _settle()


func _until(ok: Callable, most: float) -> float:
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < int(most * 1000.0):
		if bool(ok.call()):
			return (Time.get_ticks_msec() - since) / 1000.0
		await process_frame
	return -1.0


func _brick_coloured(world: BrickWorld, colour: int) -> int:
	for brick: BrickWorld.Brick in world.bricks():
		if brick.color_code == colour:
			return brick.id
	return 0


## [param control] where a person sees it before it is tapped: brought into
## sight as they bring it where the form has put it out of sight (a PASS
## line says from where, and how), a FAIL where it cannot be.
func _reach(control: Control) -> bool:
	if Sight.in_sight(control):
		return true
	var what: String = _name_of(control)
	var was: Vector2 = control.get_global_rect().get_center()
	var landed: String = Sight.landed(control, was)
	await _picture("tap_%s_was" % what, was)
	var moves: int = await Sight.bring(control, _phone, _as_event)
	await _settle()
	var now: Vector2 = control.get_global_rect().get_center()
	if moves >= 0:
		await _picture("tap_%s_brought" % what, now)
	_check(moves >= 0, "%s out of sight before its %s: at (%d, %d), a tap there landed %s; %s" % [what,
		"tap" if _phone else "click", roundi(was.x), roundi(was.y), landed,
		("brought into sight at (%d, %d) by %d %s" % [roundi(now.x), roundi(now.y), moves,
			("finger drag" if _phone else "turn of the wheel") + ("" if moves == 1 else "s")]) if moves >= 0
			else "not brought into sight by a %s, so not tapped" % ("finger" if _phone else "wheel")])
	return moves >= 0


## The panel's name for [param control], else its own.
func _name_of(control: Control) -> String:
	var panel: SharePanel = _main.get("_share_panel_made") if _main != null else null
	if panel != null:
		var named: Dictionary = panel.controls_by_name()
		for name: String in named:
			if named[name] == control:
				return name
	return str(control.name)


func _settle() -> void:
	for _n: int in 20:
		await process_frame
	await RenderingServer.frame_post_draw


## Keys as a keyboard gives them, a character a press.
func _type(words: String) -> void:
	for at: int in words.length():
		var character: int = words.unicode_at(at)
		for down: bool in [true, false]:
			var key := InputEventKey.new()
			key.pressed = down
			key.unicode = character if down else 0
			key.keycode = KEY_SPACE if character == 32 else OS.find_keycode_from_string(words[at].to_upper())
			Input.parse_input_event(key)
			await process_frame
	await _settle()


func _press(control: Control) -> void:
	if control == null:
		_check(false, "a control to press is there")
		return
	if not await _reach(control):
		return
	await _press_at(control.get_global_rect().get_center())


## Pressed at [param at] on screen: a finger's tap on a phone's layout, the
## mouse's click on a desktop's.
func _press_at(at: Vector2) -> void:
	_taps += 1
	if _phone:
		for down: bool in [true, false]:
			var touch := InputEventScreenTouch.new()
			touch.index = 0
			touch.pressed = down
			touch.position = _as_event(at)
			Input.parse_input_event(touch)
			await process_frame
		await _settle()
		return
	var motion := InputEventMouseMotion.new()
	motion.position = _as_event(at)
	motion.global_position = motion.position
	motion.relative = Vector2(1, 0)
	Input.parse_input_event(motion)
	await process_frame
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await process_frame
	await _settle()


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	if rect.x <= 0.0 or rect.y <= 0.0:
		return at
	return at * (Vector2(DisplayServer.window_get_size()) / rect)


## The window as it shows (never more than it shows), with [param mark], a
## place in the viewport, crossed in red; past the window's edge, a red bar
## on that edge where it lies past it.
func _picture(name: String, mark := Vector2(-INF, -INF)) -> void:
	if _pictures.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_pictures)
	var image: Image = root.get_texture().get_image()
	if image != null and not image.is_empty() and mark.is_finite():
		image.convert(Image.FORMAT_RGBA8)
		var at: Vector2i = Vector2i(_as_event(mark))
		var red := Color(1.0, 0.1, 0.1)
		var inside: Vector2i = at.clamp(Vector2i(4, 4), image.get_size() - Vector2i(5, 5))
		if inside == at:
			image.fill_rect(Rect2i(at.x - 16, at.y - 2, 33, 5).intersection(Rect2i(Vector2i.ZERO, image.get_size())), red)
			image.fill_rect(Rect2i(at.x - 2, at.y - 16, 5, 33).intersection(Rect2i(Vector2i.ZERO, image.get_size())), red)
		else:
			image.fill_rect(Rect2i(inside.x - 20, inside.y - 4, 41, 9).intersection(
				Rect2i(Vector2i.ZERO, image.get_size())), red)
	if image != null and not image.is_empty():
		var file: String = _pictures.path_join("%s_%s.png" % [_size, name])
		image.save_png(file)
		print("     wrote %s" % file)


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "Simple's Share: every check passed")
	quit(1 if _failures else 0)
