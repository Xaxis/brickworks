## A guest's one ask to keep their build with an account (KeepAsk, guestask,
## 2026-12-18). In the week to 12-18 eight studio visits built for 11 to 40
## minutes, their builds kept in the browser by a name, and one made an
## account: the only offer was a line in the bell, which one of the eight
## ever opened.
##
## A stranger, signed out, builds: kept as "My build" at the first pause with
## no ask (8 parts is not yet real work). At 15 parts, at the next pause the
## studio keeps it again, the ask is said once where the builder reads the
## model's name (uxaudit15 #1): a filled pill after the tabs on the app bar at
## a desk, a row of the top bar under the name on a phone, at least 28 tall,
## its reason in its words (only in this browser; on every device, free),
## whole in en/de/fr/es; never a dialog, nothing over the model, the bell
## keeps its one line as before, and the status line's own "Saved" never
## covers it. Not now ends it for that model: more parts and a pause bring
## nothing. A second build gets its own; its press is the sign-in door for
## keeping it (Account.ask_for "keep"), and the ask is gone. A third build's
## ask is taken away when the person signs in by another door. A fourth's,
## pressed and signed in through it: the status line names the model and the
## account (uxaudit15 #6). Signed in, nothing is asked. Signed out again:
## the guided house saved by the guide's Save (its file, as FirstBuild._save_it
## writes it) and 15 parts more is kept again at a pause and asked, its file
## holding every part (uxaudit15 #2); a tool's result named "fox", with no
## file, is kept as "fox" at its first pause and asked there (uxaudit15 #3).
## Each step is told to the page's counter (KeepAsk.told).
##
##   PROBE_SIZE=1440x900 tools/probe.sh keep_ask_probe
##   PROBE_SIZE=390x844 tools/probe.sh keep_ask_probe
##   godot --path . --resolution 1440x900 --script src/dev/keep_ask_probe.gd -- --pictures=DIR
##
## No network. One PASS or FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/keep_by_name_probe.gd"

const KeepAskScript := preload("res://src/ui/keep_ask.gd")
const KeepPillScript := preload("res://src/ui/keep_pill.gd")


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	var phone: bool = mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if phone else 0
	Phone._wide = false
	var size: String = "%dx%d" % [window.x, window.y]
	print("keep_ask_probe: a %s window, laid out for a %s" % [size, "phone" if phone else "desktop"])
	if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR) and DirAccess.get_files_at(ModelStore.SAVE_DIR).size() > 0:
		_check(false, "a data folder with no saved model: run it through tools/probe.sh")
		_finish()
		return
	# The bar of real work, both ways: parts, or the studio's minutes open.
	_check(KeepAskScript.worked(15, 0) and not KeepAskScript.worked(14, 0) and KeepAskScript.worked(8, 600000)
		and not KeepAskScript.worked(8, 590000),
		"the bar: %d parts of their own, or %d minutes of the studio open" % [KeepAskScript.PARTS, int(KeepAskScript.MINUTES)])
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", _fake())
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
	_check(bool(_main.call("_guest")), "a guest: signed out on a deployment with accounts, the door made")
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var keeper: Node = _main.get("_keep_by_name")
	var ask: Node = _main.get("_keep_ask")
	var shell: Shell = _main.get("_shell")
	var line: Control = _main.get("_phone")
	_check(keeper != null and ask != null, "the studio keeps a build by a name and asks once (KeepByName, KeepAsk)")
	if keeper == null or ask == null:
		_finish()
		return

	# (1) Eight parts and a pause: kept as "My build", nothing asked yet.
	var welcome: RefCounted = await _welcome_up()
	if welcome == null:
		_check(false, "the first visit's welcome came up")
		_finish()
		return
	await _press_now((welcome.call("controls_by_name") as Dictionary)["welcome_close"] as Control)
	var part: Node = await _card_up()
	var aim: Vector2 = _plate_middle(part)
	await _build(KeepByName.PARTS, aim, phone)
	var kept: bool = await _until(func() -> bool: return int(keeper.get("kept_count")) >= 1, KeepByName.STILL_S + 10.0)
	_check(kept and store.title == KeepByName.NAME and not _asking(shell, line, phone) and int(ask.get("shown_count")) == 0,
		"eight parts and a pause: kept as \"%s\", and nothing asked (8 parts is not yet real work)" % store.title)
	Notices.drop("keep_offer")
	await _picture("keep_ask_%s_0_before.png" % size)

	# (2) Seven parts more: never while placing; at the pause the studio keeps
	# it again, the ask, once, on the pill beside the model's name.
	var steps: int = KeepAskScript.PARTS - KeepByName.PARTS
	for n: int in steps:
		await _build(1, aim + Vector2(float(n % 3 - 1) * 22.0, -30.0 - float(n / 3) * 12.0), phone)
		if _asking(shell, line, phone):
			break
	_check(not _asking(shell, line, phone), "...seven parts more, one by one: nothing asked while placing")
	var own: int = world.brick_count() - store.scenery.size()
	var asked: bool = await _until(func() -> bool: return _asking(shell, line, phone), KeepByName.STILL_S + 10.0)
	_check(asked and own >= KeepAskScript.PARTS and int(ask.get("shown_count")) == 1 and int(ask.get("shown_model")) == store.model_now(),
		"%d parts and a pause: kept again, and the ask is said (%d time)" % [own, int(ask.get("shown_count"))])
	await _pill_is(line, phone)
	_check(_nothing_over() and Notices.items().is_empty(),
		"...no dialog, nothing over the model, and the bell keeps only its own (%s)" % _notice_ids())
	_check((ask.get("told") as Array) == [KeepAskScript.SHOWN], "...the page's counter told it was shown (%s)" % [ask.get("told")])
	_check((ShellPrefs.value(KeepAskScript.ASKED) as Array).has(KeepByName.NAME),
		"...and this device keeps that \"%s\" was asked (%s)" % [KeepByName.NAME, ShellPrefs.value(KeepAskScript.ASKED)])
	await _picture("keep_ask_%s_1_asked.png" % size)
	# The keep's own "Saved" on the status line never covers it: on a phone
	# the line said "Saved “My build”" over it at the moment it was due.
	(_main.get("_bar") as ModelBar).say("Saved “%s”" % store.title)
	await _a_while(60)
	var still: Control = _named(shell, line, phone, "press")
	_check(_asking(shell, line, phone) and still != null and still.is_visible_in_tree()
		and _line_words(shell, line, phone).contains("Saved"),
		"...the status line says \"%s\" and, 3 s on, the pill still stands" % _line_words(shell, line, phone))

	# (3) Not now: gone for this model; more parts and a pause bring nothing.
	await _press_now(_named(shell, line, phone, "not_now"))
	await _settle()
	_check(not _asking(shell, line, phone) and (ask.get("told") as Array).has(KeepAskScript.NOT_NOW),
		"Not now: the ask is gone (told %s)" % [ask.get("told")])
	var again_before: int = int(keeper.get("kept_again_count"))
	await _build(2, aim + Vector2(0, -60), phone)
	await _until(func() -> bool: return int(keeper.get("kept_again_count")) > again_before, KeepByName.STILL_S + 10.0)
	await _a_while(20)
	_check(int(keeper.get("kept_again_count")) > again_before and not _asking(shell, line, phone)
		and int(ask.get("shown_count")) == 1,
		"...two parts more, kept again at the pause: nothing asked again for \"%s\"" % store.title)
	await _picture("keep_ask_%s_2_not_now.png" % size)

	# (4) A second build gets its own; its press is the sign-in door for
	# keeping it.
	var second: String = KeepByName.NAME + " 2"
	await _build_and_keep(keeper, 2, aim, phone)
	var asked2: bool = await _until(func() -> bool: return _asking(shell, line, phone), KeepByName.STILL_S + 10.0)
	_check(asked2 and store.title == second and int(ask.get("shown_count")) == 2,
		"a second build, \"%s\", %d parts and a pause after its keep: its own ask" % [store.title, world.brick_count() - store.scenery.size()])
	await _press_now(_named(shell, line, phone, "press"))
	await _settle()
	var gate: Control = _main.get("_gate")
	_check(gate != null and gate.visible and account.asked_for == tr(str(Account.DOORS["keep"][0]))
		and not _asking(shell, line, phone) and bool(ask.get("pressed")) and (ask.get("told") as Array).has(KeepAskScript.PRESSED),
		"...pressed: the sign-in door for keeping it (\"%s\"), the ask gone, told %s" % [account.asked_for, ask.get("told")])
	await _picture("keep_ask_%s_3_door.png" % size)
	await _press_now(gate.controls_by_name()["signin_not_now"])
	await _settle()
	_check(not gate.visible and not _asking(shell, line, phone) and ask.get("kept_said") == "",
		"...the door put away: the ask does not come back, and nothing says it is kept")

	# (5) A third build's ask, taken away when the person signs in by another
	# door.
	await _build_and_keep(keeper, 3, aim, phone)
	var asked3: bool = await _until(func() -> bool: return _asking(shell, line, phone), KeepByName.STILL_S + 10.0)
	_check(asked3 and store.title == KeepByName.NAME + " 3", "a third build: its own ask (%s)" % store.title)
	_sign_in(account)
	var gone: bool = await _until(func() -> bool: return not _asking(shell, line, phone), 5.0)
	_check(gone and not bool(_main.call("_guest")), "...signed in by another door: the ask is taken away")

	# (6) Signed out again, a fourth build's ask pressed, and the sign-in done
	# through its door: said once that the model is kept with the account and
	# where to open it (uxaudit15 #6).
	await _sign_out(account)
	var fourth: String = KeepByName.NAME + " 4"
	await _build_and_keep(keeper, 4, aim, phone)
	var asked4: bool = await _until(func() -> bool: return _asking(shell, line, phone), KeepByName.STILL_S + 10.0)
	_check(asked4 and store.title == fourth, "signed out again, a fourth build: its own ask (%s)" % store.title)
	await _press_now(_named(shell, line, phone, "press"))
	await _settle()
	_check(gate.visible and account.asked_for == tr(str(Account.DOORS["keep"][0])), "...pressed: the keep door")
	_sign_in(account)
	account.answer(true)
	await _settle()
	var said: String = _line_words(shell, line, phone)
	_check(str(ask.get("kept_said")) == fourth and said == tr(KeepAskScript.KEPT) % fourth,
		"...signed in through it: the status line says \"%s\"" % said)
	account.signed_up.emit()
	_check((ask.get("told") as Array).back() == KeepAskScript.SIGNED_UP,
		"...and a sign-up after the press is told as the ask's (%s)" % [ask.get("told")])
	await _picture("keep_ask_%s_4_kept.png" % size)
	await _build_and_keep(keeper, 5, aim, phone)
	await _a_while(30)
	_check(not _asking(shell, line, phone) and int(ask.get("shown_count")) == 4,
		"signed in, a fifth build kept: nothing asked (shown %d times in all)" % int(ask.get("shown_count")))

	# (7) Signed out, the guided house as the guide's Save leaves it: saved
	# under its own name, its file the one the guide wrote (FirstBuild
	# ._save_it). 15 parts more and a pause: kept again and asked; its file
	# has every part (uxaudit15 #2: the account got the 8-part house).
	await _sign_out(account)
	var bar: ModelBar = _main.get("_bar")
	await bar.call("ask_for_new", false)
	await _settle()
	_main.call("_on_part_chosen", "3001")
	await _settle()
	await _build(3, aim, phone)
	var house: String = ModelStore.free_name(FirstBuild.MODEL_NAME)
	var saved: bool = await bar.call("save_named", house)
	ShellPrefs.put("first_house", store.known_path())
	_check(saved and store.has_own_file() and KeepByName.is_guide_file(store.own_file()) and KeepByName.keepable(store),
		"the guide's house saved as the guide's Save saves it (\"%s\", %s): the studio's to keep again" % [house, store.own_file()])
	var before_house: int = int(keeper.get("kept_again_count"))
	await _build(KeepAskScript.PARTS, aim + Vector2(0, -40), phone)
	var asked_house: bool = await _until(func() -> bool: return _asking(shell, line, phone), KeepByName.STILL_S + 12.0)
	var on_plate: int = world.brick_count() - store.scenery.size()
	var in_file: int = _parts_in(store.own_file())
	_check(asked_house and int(keeper.get("kept_again_count")) > before_house and store.title == house
		and in_file == on_plate and str(ask.get("shown_name")) == house,
		"...%d parts more and a pause: kept again as \"%s\" (%d parts in its file, %d on the plate) and asked"
		% [KeepAskScript.PARTS, store.title, in_file, on_plate])
	await _picture("keep_ask_%s_5_house.png" % size)
	await _press_now(_named(shell, line, phone, "not_now"))
	await _settle()

	# (8) A tool's result, named after its file, with no file of its own
	# (Brickify's fox): kept as "fox" at its first pause and asked there
	# (uxaudit15 #3: never kept, never asked).
	await bar.call("ask_for_new", false)
	await _settle()
	_main.call("_on_part_chosen", "3001")
	await _settle()
	# Begun under its file's name, as a tool's result is (Main._brickify_lands).
	store.begin("fox")
	await _settle()
	await _build(KeepAskScript.PARTS + 1, aim, phone)
	var asked_fox: bool = await _until(func() -> bool: return _asking(shell, line, phone), KeepByName.STILL_S + 12.0)
	_check(asked_fox and store.title == "fox" and store.has_own_file() and str(ask.get("shown_name")) == "fox"
		and _parts_in(store.own_file()) == world.brick_count() - store.scenery.size(),
		"a tool's result \"fox\" of %d parts: kept by its own name at its first pause (%s) and asked"
		% [world.brick_count() - store.scenery.size(), store.own_file()])
	await _picture("keep_ask_%s_6_fox.png" % size)
	_finish()


func _sign_in(account: Account) -> void:
	account.email = "delivered+keepask@resend.dev"
	account.user_id = "00000000-0000-4000-8000-00000000cea5"
	account._access = "probe-token"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()


func _sign_out(account: Account) -> void:
	account.email = ""
	account.user_id = ""
	account._access = ""
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	await _settle()


## A new model, [constant KeepAskScript.PARTS] parts and the pause it is kept
## at as the [param n]th, then one part more: the next pause keeps it again.
func _build_and_keep(keeper: Node, n: int, aim: Vector2, phone: bool) -> void:
	var bar: Node = _main.get("_bar")
	await bar.call("ask_for_new", false)
	await _settle()
	_main.call("_on_part_chosen", "3001")
	await _settle()
	await _build(KeepAskScript.PARTS, aim, phone)
	await _until(func() -> bool: return int(keeper.get("kept_count")) >= n, KeepByName.STILL_S + 10.0)
	await _build(1, aim + Vector2(0, -70), phone)
	# Kept again at the pause after it (its ask may stand from its first keep,
	# real work already): nothing unsaved, so the next New asks nothing.
	var store: ModelStore = _main.get("_store")
	await _until(func() -> bool: return not store.has_unsaved_work(), KeepByName.STILL_S + 10.0)


## Whether the ask's pill stands on the top bar this size reads.
func _asking(_shell: Shell, line: Control, phone: bool) -> bool:
	if phone:
		return line != null and bool(line.call("asking"))
	return bool((_main.get("_bar") as ModelBar).asking())


## The ask's press or its Not now, as a person finds it (and the page).
func _named(_shell: Shell, line: Control, phone: bool, which: String) -> Control:
	if phone:
		var named: Dictionary = line.call("controls_by_name")
		return named.get("phone_keep_ask" if which == "press" else "phone_keep_ask_not_now")
	var all: Dictionary = (_main.get("_bar") as ModelBar).controls_by_name()
	return all.get("keep_ask" if which == "press" else "keep_ask_not_now")


## What the status line says now, at a desk or on a phone.
func _line_words(_shell: Shell, line: Control, phone: bool) -> String:
	if phone:
		return TranslationServer.translate(str(line.call("status_words")))
	var said: Label = (_main.get("_bar") as ModelBar).get("_status")
	return said.text if said != null else ""


## The ask's pill where the model's name is read: in the top bar (the app bar
## at a desk, the phone's top bar under the name, the model's room below it),
## filled, at least 28 px tall, its reason in its words, whole, Not now beside
## it; its words in de/fr/es, and on a phone whole in each beside Not now.
func _pill_is(line: Control, phone: bool) -> void:
	await _settle()
	var books: Dictionary = {}
	for lang: String in ["de", "fr", "es"]:
		books[lang] = load("res://locale/%s.po" % lang) as Translation
	var keys: Array[String] = [KeepAskScript.LEAD, KeepAskScript.LEAD_DESKTOP, KeepAskScript.GIFT, KeepAskScript.LEAST,
		KeepAskScript.TIP, KeepAskScript.KEPT, "Not now", KeepPillScript.NOT_NOW_TIP]
	var missing: Array[String] = []
	for lang: String in books:
		for key: String in keys:
			var said: String = str((books[lang] as Translation).get_message(key))
			if said.is_empty() or said == key:
				missing.append("%s: %s" % [lang, key.left(24)])
	_check(missing.is_empty(), "...its words in de/fr/es (%s)" % ", ".join(missing))
	var tip: String = KeepAskScript.TIP
	_check(tip.contains("every device") and tip.contains("link") and tip.contains("cleared"),
		"...more of what an account gives under the pointer: every device, a link, never lost when the browser is cleared")
	var bar: ModelBar = _main.get("_bar")
	var host: Node = line.get("_ask_pill") if phone else bar.ask_pill
	var pill: Button = host.get("pill")
	var no: Button = host.get("not_now")
	var at: Rect2 = pill.get_global_rect()
	var px: float = root.get_final_transform().get_scale().y
	var window: Vector2 = root.get_visible_rect().size
	var top: Rect2 = Rect2(0.0, 0.0, window.x, float(line.call("top_height"))) if phone else bar.get_global_rect()
	var face: StyleBoxFlat = pill.get_theme_stylebox("normal") as StyleBoxFlat
	var forms: Array = host.get("forms")
	var form: int = int(host.get("form"))
	var gift: String = tr(KeepAskScript.GIFT)
	_check(pill.is_visible_in_tree() and top.encloses(at.grow(-0.5)) and at.size.y * px >= 28.0
		and face != null and face.bg_color.a > 0.05 and pill.theme_type_variation == &"AskPill"
		and pill.text == str(forms[form]) and pill.text.contains(gift)
		and pill.get_combined_minimum_size().x <= at.size.x + 0.5 and Rect2(Vector2.ZERO, window).encloses(at),
		"...a filled pill in the top bar (%s): \"%s\", %d px tall, filled %s, its reason in its words, whole"
		% [top, pill.text, roundi(at.size.y * px), face.bg_color.to_html() if face != null else "none"])
	_check(no.is_visible_in_tree() and top.encloses(no.get_global_rect().grow(-0.5))
		and no.get_global_rect().size.y * px >= (44.0 if phone else 28.0) and no.get_global_rect().position.x >= at.end.x,
		"...Not now beside it, %dx%d px" % [roundi(no.size.x * px), roundi(no.size.y * px)])
	if not phone:
		_check(at.position.x >= bar.tabs.get_global_rect().end.x - 0.5,
			"...after the tabs, beside the model's name (the tabs end at %d, the pill at %d)"
			% [roundi(bar.tabs.get_global_rect().end.x), roundi(at.position.x)])
		return
	# A phone: the model's room starts under the row (Main keeps the bar's
	# height), the name above it, and the row's gift whole in each language.
	var name_box: Rect2 = (line.get("_name") as Control).get_global_rect()
	_check(is_equal_approx(bar.custom_minimum_size.y, float(line.call("top_height"))) and name_box.end.y <= at.position.y + 0.5,
		"...under the name (%d), the model's room under it (the top %d)" % [roundi(name_box.end.y), roundi(float(line.call("top_height")))])
	var band: Control = line.get("_ask_bar")
	var inner: float = band.size.x - band.get_theme_stylebox("panel").get_minimum_size().x
	var font: Font = pill.get_theme_font("font")
	var font_size: int = pill.get_theme_font_size("font_size")
	var widths: Array = []
	var fits: bool = true
	for lang: String in ["en", "de", "fr", "es"]:
		var said: String = KeepAskScript.GIFT if lang == "en" else str((books[lang] as Translation).get_message(KeepAskScript.GIFT))
		var gap: float = float((host as Control).get_theme_constant("separation"))
		var wide: float = maxf(font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			+ face.get_minimum_size().x, pill.custom_minimum_size.x) + gap + no.get_combined_minimum_size().x
		for child: Node in (host as Control).get_children():
			if child is Control and child != pill and child != no:
				wide += (child as Control).get_combined_minimum_size().x + gap
		widths.append("%s %d" % [lang, roundi(wide)])
		fits = fits and wide <= inner
	_check(fits, "...\"%s\" and Not now whole on the row in en/de/fr/es: %s of %d" % [gift, ", ".join(widths), roundi(inner)])
