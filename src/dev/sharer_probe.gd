## The sharer's moment, as uxaudit11 walked it (TEN.md #3, #4, #7, #8; unit
## loopfixB, 12-12): a stranger, signed out, builds the guided house to its
## Save card, saves it there, shares it from the end card, and is handed the
## link.
##
##   (a) the house is named in the person's language: "Mein erstes Haus" in
##       German (--lang=de), "My first house" in English (#7), and that name
##       is what its link is published under;
##   (b) on the Save card a pause keeps nothing and the card stays the Save
##       card; the window left keeps the house by its name, and the card is
##       still the Save card, turned by no save but the person's (#8);
##   (c) the card's Save, pressed: the end card. A press on its answers in
##       their first 600 ms (Keep building, where Save stood) does nothing;
##       after it, they answer (#8, the modals1 rule); none shows a tooltip
##       as the card comes, and every answer is inside the card's margins,
##       Keep building at its left under them, none under the pointer that
##       pressed Save at a desk, and on a phone the one there taking no press
##       from that pointer still there (uxaudit12 #10, village2);
##   (d) Share it from the end card: the link; the house stays saved, no dot
##       on its tab, its saved file holding the link (#4);
##   (e) the panel's one primary is Copy link at a desk (Send where a phone's
##       share sheet is: the web flows), Done beside it, no Update the link
##       while nothing changed; a part added: Update the link the primary;
##       pressed, the link updated and Copy link the primary again; Done puts
##       the panel away (#3);
##   (f) in German, French or Spanish, the panel's every line and tooltip
##       once the link is made and once it is updated keeps no words of the
##       interface in English (uxaudit12 #5: "Shared unter diesem Link").
##
##   PROBE_SIZE=1280x800 tools/probe.sh sharer_probe -- --lang=de --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh sharer_probe -- --pictures=DIR
##   godot --path . --resolution 1280x800 --script src/dev/sharer_probe.gd -- --lang=de --pictures=DIR
##
## No network: the link is FakeShared's answer. One PASS or FAIL line per
## check; it exits 1 on any FAIL. --pictures=DIR (not --out, the app's export).
extends "res://src/dev/keep_by_name_probe.gd"

const LINK_ID := "Pr0beShar1"


## Share with no account, answered as api/share.js ?op=unlisted answers, each
## body kept.
class LinkShared extends FakeShared:
	var bodies: Array = []

	func publish_unlisted(body: Dictionary) -> Dictionary:
		bodies.append(body.duplicate(true))
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 201 if bodies.size() == 1 else 200, "body": {"id": LINK_ID,
			"url": "https://brickworks.diy/m/" + LINK_ID, "parts": 8 + bodies.size() - 1,
			"version": bodies.size(), "updated": bodies.size() > 1, "listed": false}}


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var lang: String = "en"
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given.begins_with("--lang="):
			lang = given.substr("--lang=".length())
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	var phone: bool = mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if phone else 0
	Phone._wide = false
	var tag: String = "%dx%d_%s" % [window.x, window.y, lang]
	print("sharer_probe: a %s window, %s, in %s" % [tag, "a phone" if phone else "a desk", lang])
	ShellPrefs.kept_by_a_check = true
	var fake := LinkShared.new()
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	_main.set("gate_for_probe", true)
	_main.set("start_for_probe", true)
	_main.set("keep_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	account._url = "http://127.0.0.1:9"
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	# The person's language, as Settings or ?lang= chooses it.
	Language.apply(lang)
	await _a_while(10)
	var store: ModelStore = _main.get("_store")
	var bar: ModelBar = _main.get("_bar")
	var keeper: Node = _main.get("_keep_by_name")
	var shell: Shell = _main.get("_shell")
	var guide: FirstBuild = shell.first_build if shell != null else null
	if guide == null or keeper == null:
		_check(false, "the guide and the studio's keeping are made")
		_finish()
		return

	# (a) Build your first model from the welcome: the house's name.
	var welcome: RefCounted = await _welcome_up()
	if welcome == null:
		_check(false, "the first visit's welcome came up")
		_finish()
		return
	await _press_now((welcome.call("controls_by_name") as Dictionary)["welcome_guide"] as Control)
	await _until(func() -> bool: return guide.is_running() and not (guide.get("_targets") as Array).is_empty(), 30.0)
	var house: String = "Mein erstes Haus" if lang == "de" else "Ma première maison" if lang == "fr" \
		else "Mi primera casa" if lang == "es" else FirstBuild.MODEL_NAME
	_check(store.title == house and str(bar.call("model_name")) == house,
		"(a) the guide's house is named in %s: \"%s\" (the bar \"%s\")" % [lang, store.title, bar.call("model_name")])

	# (b) Every part where it goes (put in one edit: the presses are
	# first_build_probe's), Undo's lesson counted done: the Save card.
	guide.set("_undo", 3)
	var world: BrickWorld = _main.get("_world")
	# The roof's colour chosen and the part of the person's own on its glow
	# too (yourhouse): the two steps before Save. The door, on the baseplate's
	# studs against the wall, as most choose it: held by the baseplate, so the
	# link updated is marked Tested and its note is in the person's language
	# (housepolish; yourhouse had to take the chimney, the one Tested passed).
	guide.roof = FirstBuild.RED
	ModelDocument.edit_world(world, "the probe's house", func() -> void:
		for t: Array in guide.get("_targets"):
			world.add_brick(str(t[0]), int(t[1]), t[2])
		for own: Array in guide.get("_offers"):
			if str(own[5]) == "door":
				world.add_brick(str(own[0]), int(own[1]), own[2]))
	var save_up: Callable = func() -> bool: return guide.lesson == "save" and guide.controls_by_name().has("first_build_save")
	var at_save: bool = await _until(save_up, 20.0)
	_check(at_save, "(b) all eight parts down: the Save card, its Save on it (lesson %s)" % guide.lesson)
	await _picture("sharer_%s_1_save_card.png" % tag)
	# A pause: past KeepByName.STILL_S with nothing changed.
	keeper.set("_revision", world.revision)
	keeper.set("_still_since_ms", Time.get_ticks_msec() - int(KeepByName.STILL_S * 1000.0) - 1000)
	await keeper.call("look")
	await _a_while(30)
	_check(int(keeper.get("kept_count")) == 0 and not store.has_own_file() and guide.lesson == "save"
		and guide.controls_by_name().has("first_build_save") and not guide.controls_by_name().has("first_build_keep"),
		"(b) a pause on the Save card keeps nothing, and the card is still the Save card (kept %d, lesson %s, %s)"
		% [keeper.get("kept_count"), guide.lesson, guide.controls_by_name().keys()])
	# The window left: the house kept by its name, the card still Save.
	await keeper.call("look", true)
	await _a_while(30)
	_check(int(keeper.get("kept_count")) == 1 and store.has_own_file() and FileAccess.file_exists(ModelStore.saved_path(house)),
		"(b) the window left: the house kept as \"%s\" (kept %d)" % [store.title, keeper.get("kept_count")])
	_check(guide.lesson == "save" and guide.controls_by_name().has("first_build_save")
		and not guide.controls_by_name().has("first_build_share"),
		"(b) ...and the card is still the Save card: no save but the person's turns it (lesson %s, %s)"
		% [guide.lesson, guide.controls_by_name().keys()])

	# (c) The card's Save pressed: the end card; its answers take no press in
	# their first 600 ms, then answer.
	# Pressed once the Save card's answers have stood 700 ms (FirstBuild._answers_at):
	# a press in their first 600 ms is refused by design. At 390 the press came
	# 513 ms after the Save card itself came, and Save did nothing (village2).
	# The window-left keep above never lays the card out again: printed at
	# every change of the card's foot at 390, _answers_at was the Save card's
	# coming before and after the keep, and nothing armed it again (polish1).
	for _n: int in 600:
		if Time.get_ticks_msec() - int(guide.get("_answers_at")) >= 700:
			break
		await process_frame
	var save: Control = guide.controls_by_name().get("first_build_save")
	var pressed_at: Vector2 = save.get_global_rect().get_center() if save != null else Vector2.INF
	if save != null:
		await _press_now(save)
	var ended: bool = await _until(func() -> bool: return guide.lesson == "end", 15.0)
	var keep: Button = guide.controls_by_name().get("first_build_keep")
	# As it came: no tooltip on any answer (the pointer that pressed Save rests
	# on the card), and Keep building not where Save stood (uxaudit12 #10).
	var hushed: bool = keep != null and keep.tooltip_text.is_empty()
	for one: String in ["first_build_share", "first_build_friend"]:
		var answer: Button = guide.controls_by_name().get(one)
		hushed = hushed and answer != null and answer.tooltip_text.is_empty()
	# In the frame the end card came: what a second press on its way lands on.
	if keep != null:
		keep.pressed.emit()
	_check(ended and keep != null and guide.is_running() and guide.lesson == "end",
		"(c) Save pressed: the end card; Keep building, pressed as it came, does nothing (running %s, lesson %s)"
		% [guide.is_running(), guide.lesson])
	_check(hushed, "(c) ...its answers show no tooltip as the card comes (Keep building's \"%s\")"
		% (keep.tooltip_text if keep != null else "-"))
	# 700 ms from when the card's answers came (FirstBuild._answers_at), not
	# from when the probe saw the lesson turn: on a loaded box the card's next
	# follow, which shows them, came a frame (a second) later, and a fixed
	# 0.7 s wait read them unsettled (personfixB, 2 of 6 runs at load 130).
	await get_tree_timer(0.7)
	for _n: int in 600:
		if Time.get_ticks_msec() - int(guide.get("_answers_at")) >= 700:
			break
		await process_frame
	_check(guide.has_method("_answers_settled") and bool(guide.call("_answers_settled"))
		and guide.controls_by_name().has("first_build_share"),
		"(c) ...600 ms on, its answers take a press: %s" % [guide.controls_by_name().keys()])
	_check(keep != null and not keep.tooltip_text.is_empty(),
		"(c) ...and their tooltips are back (Keep building's \"%s\")" % (keep.tooltip_text if keep != null else "-"))
	await _end_card_whole(guide, pressed_at)
	_check(not store.has_unsaved_work() and not bar.tabs.is_unsaved_shown(),
		"(c) ...the house saved, no dot on its tab")
	await _picture("sharer_%s_2_end_card.png" % tag)

	# (d) Share it: the link, and the house still saved, its file holding it.
	# Pressed once the view's one turn round the house at Save is done, as a
	# person reads the card first: the card keeps beside the house as it
	# turns, and with the door before the front wall it moves over the turn,
	# so a press read at one frame landed on Build it with a friend beside
	# Share it at the next (housepolish).
	var camera: CadCamera = shell.camera
	var still: Callable = func() -> bool: return camera == null or camera.round_share() < 0.0
	var turned: bool = await _until(still, 10.0)
	await _a_while(6)
	if not turned:
		print("     (the view still turning after 10 s)")
	var share_it: Control = guide.controls_by_name().get("first_build_share")
	if share_it != null:
		await _press_now(share_it)
	else:
		# The end card gone (a press took it): Share it as the top bar's Share is.
		print("     (no Share it on the card: shared as the app bar's Share shares)")
		_main.call("share_it")
	var panel: SharePanel = _main.get("_share_panel")
	await _until(func() -> bool: return panel != null and panel.state == "published", 30.0)
	await _a_while(20)
	var file: String = store.own_file()
	var text: String = FileAccess.get_file_as_string(file) if not file.is_empty() else ""
	_check(panel != null and panel.state == "published" and store.share_id == LINK_ID,
		"(d) Share it: the link %s" % (store.share_id if store != null else ""))
	_check(not fake.bodies.is_empty() and str((fake.bodies[0] as Dictionary).get("name", "")) == house,
		"(a) ...published under the house's name in %s: \"%s\"" % [lang,
			(fake.bodies[0] as Dictionary).get("name", "") if not fake.bodies.is_empty() else "-"])
	_check(not store.has_unsaved_work() and not bar.tabs.is_unsaved_shown(),
		"(d) shared, the house is still saved: no dot on its tab (unsaved %s, dot %s)"
		% [store.has_unsaved_work(), bar.tabs.is_unsaved_shown()])
	_check(text.contains(ModelStore.SHARE_META + LINK_ID),
		"(d) ...its saved file holds the link (%s)" % file.get_file())
	_panel_in_language(panel, lang, house, "the link made")

	# (e) The foot after the link.
	var said: Dictionary = panel.page_state()
	var named: Dictionary = panel.controls_by_name()
	_check(str(said.get("primary", "")) == "Copy link" and named.has("share_send") and named.has("share_finish")
		and not named.has("share_unlisted") and named.get("share_copy_link") == named.get("share_send")
		and str(said.get("link_now", "")) == "current",
		"(e) the link made, nothing changed: Copy link the one primary, Done beside it, no Update the link (primary \"%s\", %s)"
		% [said.get("primary", ""), named.keys()])
	await _picture("sharer_%s_3_shared.png" % tag)
	var copy: Control = named.get("share_copy_link")
	if copy != null:
		await _press_now(copy)
		await _a_while(6)
	_check(str(panel.page_state().get("status", "")) == "The link is on the clipboard.",
		"(e) Copy link pressed: \"%s\"" % panel.page_state().get("status", ""))
	# A part added: the link no longer holds the model.
	var spare: Array = (guide.get("_targets") as Array)[0] if not (guide.get("_targets") as Array).is_empty() else []
	ModelDocument.edit_world(world, "the probe's part", func() -> void:
		world.add_brick("3001", 1, Transform3D(Basis(), (spare[2] as Transform3D).origin + Vector3(160, 0, 0))))
	var changed: bool = await _until(func() -> bool: return str(panel.page_state().get("primary", "")) == "Update the link", 10.0)
	named = panel.controls_by_name()
	_check(changed and named.has("share_unlisted") and not named.has("share_send") and named.has("share_finish"),
		"(e) a part added: Update the link the primary, Done beside it (primary \"%s\", link %s, %s)"
		% [panel.page_state().get("primary", ""), panel.page_state().get("link_now", ""), named.keys()])
	await _picture("sharer_%s_4_changed.png" % tag)
	if named.has("share_unlisted"):
		await _press_now(named["share_unlisted"] as Control)
	await _until(func() -> bool: return fake.bodies.size() >= 2 and panel.state == "published", 30.0)
	await _a_while(10)
	_check(fake.bodies.size() == 2 and str(panel.page_state().get("primary", "")) == "Copy link"
		and str(panel.page_state().get("link_now", "")) == "current",
		"(e) Update the link pressed: updated (%d sent), Copy link the primary again (\"%s\")"
		% [fake.bodies.size(), panel.page_state().get("primary", "")])
	# Tested as it is updated: the door on the baseplate's studs is held.
	var tested_said: String = str(panel.get("tested_said"))
	_check(tested_said.begins_with("Marked Tested") and fake.bodies.size() == 2
		and (fake.bodies[1] as Dictionary).has("tested"),
		"(e) ...the house with its door, updated, is marked Tested: \"%s\"" % tested_said)
	_panel_in_language(panel, lang, house, "the link updated")
	named = panel.controls_by_name()
	if named.has("share_finish"):
		await _press_now(named["share_finish"] as Control)
		await _a_while(10)
	_check(not panel.visible, "(e) Done puts the panel away")
	_finish()


func get_tree_timer(seconds: float) -> void:
	await create_timer(seconds).timeout


## (c) The end card's answers each whole inside the card's margins, Keep
## building at its left under them, none where the pointer that pressed Save
## rests (uxaudit12 #10: Keep building stood in the card's corner where Save
## had been, its tooltip over the card's edge; village2: Put it in the
## village did, the card taller than the Save card and centred where it
## was). At a desk the card stands clear of it (FirstBuild.Callout.clear_of).
## On a phone, whose room may hold the card nowhere clear, the answer there
## takes no press from the pointer still where Save stood: a second tap
## there leaves the end card as it was (FirstBuild._lingering).
func _end_card_whole(guide: FirstBuild, pressed_at: Vector2) -> void:
	var callout: Control = guide.get("_callout")
	var card: PanelContainer = callout.find_child("first_build_card", true, false) as PanelContainer
	var named: Dictionary = guide.controls_by_name()
	if card == null:
		_check(false, "(c) the end card is drawn")
		return
	var face: StyleBox = card.get_theme_stylebox(&"panel")
	var scale: Vector2 = card.get_global_transform().get_scale()
	var whole: Rect2 = card.get_global_rect()
	var inner := Rect2(whole.position + Vector2(face.get_margin(SIDE_LEFT), face.get_margin(SIDE_TOP)) * scale,
		whole.size - face.get_minimum_size() * scale)
	var wrong: PackedStringArray = []
	var under: String = ""
	for one: String in ["first_build_keep", "first_build_friend", "first_build_share", "first_build_village"]:
		var answer: Button = named.get(one)
		if answer == null or not answer.is_visible_in_tree():
			wrong.append("%s not shown" % one)
			continue
		var at: Rect2 = answer.get_global_rect()
		if not inner.grow(0.5).encloses(at):
			wrong.append("%s outside the card's margins (%s in %s)" % [one, at, inner])
		if at.has_point(pressed_at):
			under = one
	var phone: bool = guide.call("_phone") != null
	if not under.is_empty() and not phone:
		wrong.append("%s under the pointer that pressed Save" % under)
	elif not under.is_empty():
		# The pointer still where Save stood, pressed again there: any answer
		# taking it ends the guide (Keep building, Share it, Build it with a
		# friend) or starts the village's (village_state).
		for down: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
			event.position = _as_event(pressed_at)
			event.global_position = event.position
			Input.parse_input_event(event)
			await process_frame
		await _a_while(6)
		var still: bool = guide.is_running() and guide.lesson == "end" and guide.village_state.is_empty()
		_check(still, "(c) ...on a phone, %s where Save stood takes no press from the pointer still there (running %s, lesson %s, village \"%s\")"
			% [under, guide.is_running(), guide.lesson, guide.village_state])
	var keep: Button = named.get("first_build_keep")
	if keep != null and absf(keep.get_global_rect().position.x - inner.position.x) > 1.0:
		wrong.append("Keep building not at the card's left (%d, the card's words at %d)"
			% [roundi(keep.get_global_rect().position.x), roundi(inner.position.x)])
	_check(wrong.is_empty(), "(c) ...every answer inside the card, Keep building at its left under them%s"
		% ("" if wrong.is_empty() else ": " + "; ".join(wrong)))


## (f) Every line the panel shows, and its tooltips, read in [param lang]:
## none keeps words of the interface in English (Language.left_in_english),
## only the house's name, the link and the site's address (uxaudit12 #5:
## "Shared unter diesem Link, 8 Teile" the moment the link was made).
func _panel_in_language(panel: Control, lang: String, house: String, when: String) -> void:
	if lang == "en" or panel == null:
		return
	var left: PackedStringArray = []
	var read: int = 0
	var shown: Array[Control] = []
	_shown_under(panel, shown)
	for control: Control in shown:
		var lines: PackedStringArray = [control.tooltip_text]
		if control is Label:
			lines.append((control as Label).text)
		elif control is Button:
			lines.append((control as Button).text)
		elif control is RichTextLabel:
			lines.append((control as RichTextLabel).get_parsed_text())
		for words: String in lines:
			if words.strip_edges().is_empty():
				continue
			read += 1
			var kept: Array = Language.left_in_english(words) if control.can_auto_translate() \
				else ([words] if not Language.says(words).is_empty() else [])
			for one: Variant in kept:
				if not _not_english(str(one), house):
					left.append("\"%s\" in \"%s\"" % [one, words.left(70)])
	_check(read >= 6 and left.is_empty(), "(f) %s: the panel's every line in %s (%d read)%s" % [when, lang, read,
		"" if left.is_empty() else ", English left: " + "; ".join(left.slice(0, 6))])


## The controls in sight under [param under], itself included.
func _shown_under(under: Control, out: Array[Control]) -> void:
	if not under.is_visible_in_tree():
		return
	out.append(under)
	for child: Node in under.get_children():
		if child is Control:
			_shown_under(child as Control, out)


## Whether [param kept] is what no language translates: the house's name, the
## link or the site's address, a number.
func _not_english(kept: String, house: String) -> bool:
	var plain: String = kept.strip_edges().trim_suffix(".")
	return plain.is_empty() or plain == house or plain.contains(LINK_ID) or plain.contains("brickworks.diy") \
		or plain.contains("://") or RegEx.create_from_string(r"\p{L}").search(plain) == null
