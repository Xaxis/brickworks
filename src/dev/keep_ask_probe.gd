## A guest's one ask to keep their build with an account (KeepAsk, guestask,
## 2026-12-18). In the week to 12-18 eight studio visits built for 11 to 40
## minutes, their builds kept in the browser by a name, and one made an
## account: the only offer was a line in the bell, which one of the eight
## ever opened.
##
## A stranger, signed out, builds: kept as "My build" at the first pause with
## no ask (8 parts is not yet real work). At 15 parts, at the next pause the
## studio keeps it again, the ask is said once where the builder looks: the
## status line at a desk, the phone's status line on a phone, the model's
## name in it, honest words (in this browser only; a free account keeps it
## on every device, shares it with a link, never loses it), whole in
## en/de/fr/es; never a dialog, nothing over the model, and the bell keeps
## its one line as before. Not now ends it for that model: more parts and a
## pause bring nothing. A second build gets its own; its press is the sign-in
## door for keeping it (Account.ask_for "keep"), and the ask is gone. A third
## build's ask is taken away when the person signs in by another door. Each
## step is told to the page's counter (KeepAsk.told). Signed in, nothing is
## asked.
##
##   PROBE_SIZE=1440x900 tools/probe.sh keep_ask_probe
##   PROBE_SIZE=390x844 tools/probe.sh keep_ask_probe
##   godot --path . --resolution 1440x900 --script src/dev/keep_ask_probe.gd -- --pictures=DIR
##
## No network. One PASS or FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/keep_by_name_probe.gd"

const KeepAskScript := preload("res://src/ui/keep_ask.gd")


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
	var bar: Node = _main.get("_bar")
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

	# (2) Seven parts more: never while placing; at the pause the studio keeps
	# it again, the ask, once, on the line the builder reads.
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
	await _words_are(shell, line, phone, KeepByName.NAME)
	_check(_nothing_over() and Notices.items().is_empty(),
		"...no dialog, nothing over the model, and the bell keeps only its own (%s)" % _notice_ids())
	_check((ask.get("told") as Array) == [KeepAskScript.SHOWN], "...the page's counter told it was shown (%s)" % [ask.get("told")])
	_check((ShellPrefs.value(KeepAskScript.ASKED) as Array).has(KeepByName.NAME),
		"...and this device keeps that \"%s\" was asked (%s)" % [KeepByName.NAME, ShellPrefs.value(KeepAskScript.ASKED)])
	await _picture("keep_ask_%s_1_asked.png" % size)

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
	await _words_are(shell, line, phone, second)
	await _press_now(_named(shell, line, phone, "press"))
	await _settle()
	var gate: Control = _main.get("_gate")
	_check(gate != null and gate.visible and account.asked_for == tr(str(Account.DOORS["keep"][0]))
		and not _asking(shell, line, phone) and bool(ask.get("pressed")) and (ask.get("told") as Array).has(KeepAskScript.PRESSED),
		"...pressed: the sign-in door for keeping it (\"%s\"), the ask gone, told %s" % [account.asked_for, ask.get("told")])
	await _picture("keep_ask_%s_3_door.png" % size)
	# A sign-up finished after it is its own (the door's code and age
	# question are the sign-in's, proven by the web flow).
	account.signed_up.emit()
	_check((ask.get("told") as Array).back() == KeepAskScript.SIGNED_UP,
		"...and a sign-up after the press is told as the ask's (%s)" % [ask.get("told")])
	await _press_now(gate.controls_by_name()["signin_not_now"])
	await _settle()
	_check(not gate.visible and not _asking(shell, line, phone), "...the door put away: the ask does not come back")

	# (5) A third build's ask, taken away when the person signs in by another
	# door; signed in, nothing is asked.
	await _build_and_keep(keeper, 3, aim, phone)
	var asked3: bool = await _until(func() -> bool: return _asking(shell, line, phone), KeepByName.STILL_S + 10.0)
	_check(asked3 and store.title == KeepByName.NAME + " 3", "a third build: its own ask (%s)" % store.title)
	account.email = "delivered+keepask@resend.dev"
	account.user_id = "00000000-0000-4000-8000-00000000cea5"
	account._access = "probe-token"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	var gone: bool = await _until(func() -> bool: return not _asking(shell, line, phone), 5.0)
	_check(gone and not bool(_main.call("_guest")), "...signed in by another door: the ask is taken away")
	await _build_and_keep(keeper, 4, aim, phone)
	await _a_while(30)
	_check(not _asking(shell, line, phone) and int(ask.get("shown_count")) == 3,
		"signed in, a fourth build kept: nothing asked (shown %d times in all)" % int(ask.get("shown_count")))
	_finish()


## A new model, [constant KeepByName.PARTS] parts and the pause it is kept at
## as the [param n]th, then one part more: the next pause keeps it again.
func _build_and_keep(keeper: Node, n: int, aim: Vector2, phone: bool) -> void:
	var bar: Node = _main.get("_bar")
	await bar.call("ask_for_new", false)
	await _settle()
	_main.call("_on_part_chosen", "3001")
	await _settle()
	await _build(KeepAskScript.PARTS, aim, phone)
	await _until(func() -> bool: return int(keeper.get("kept_count")) >= n, KeepByName.STILL_S + 10.0)
	await _build(1, aim + Vector2(0, -70), phone)


## Whether the ask stands on the line this size reads.
func _asking(shell: Shell, line: Control, phone: bool) -> bool:
	if phone:
		return line != null and bool(line.call("asking"))
	return shell.status.asking() and shell.status.ask_row.is_visible_in_tree()


## The ask's press or its Not now, as a person finds it.
func _named(shell: Shell, line: Control, phone: bool, which: String) -> Control:
	if phone:
		var named: Dictionary = line.call("controls_by_name")
		return named.get("phone_keep_ask" if which == "press" else "phone_keep_ask_not_now")
	var all: Dictionary = shell.controls_by_name()
	return all.get("keep_ask" if which == "press" else "keep_ask_not_now")


## The ask's words: the model's name, in this browser only, the account's
## gifts under the pointer; on its line, whole, in en/de/fr/es.
func _words_are(shell: Shell, line: Control, phone: bool, name: String) -> void:
	await _settle()
	var books: Dictionary = {}
	for lang: String in ["de", "fr", "es"]:
		books[lang] = load("res://locale/%s.po" % lang) as Translation
	var keys: Array[String] = [KeepAskScript.WORDS, KeepAskScript.ACT, KeepAskScript.TIP, KeepAskScript.PHONE_LEAD,
		KeepAskScript.PHONE_ACT, "Not now"]
	var missing: Array[String] = []
	for lang: String in books:
		for key: String in keys:
			var said: String = str((books[lang] as Translation).get_message(key))
			if said.is_empty() or said == key:
				missing.append("%s: %s" % [lang, key.left(24)])
	_check(missing.is_empty(), "...its words in de/fr/es (%s)" % ", ".join(missing))
	var tip: String = KeepAskScript.TIP
	_check(tip.contains("every device") and tip.contains("link") and tip.contains("cleared"),
		"...what an account gives: every device, a link, never lost when the browser is cleared")
	if phone:
		var named: Dictionary = line.call("controls_by_name")
		var words: Label = line.get("_strip_words")
		var strip: Control = named.get("phone_status")
		var dock: Rect2 = line.call("strip_rect")
		var not_now: Control = named.get("phone_keep_ask_not_now")
		_check(named.has("phone_keep_ask") and not_now != null and words != null and words.text.contains(tr(KeepAskScript.PHONE_ACT).left(10))
			and strip.get_global_rect().is_equal_approx(dock),
			"...on the phone's status line, over the dock: \"%s\", Not now at its end" % (words.text if words else ""))
		# Not now a finger's 44 x 44 at the least, centred on the line at its
		# end, on the screen; the line's words clear of it, the rest of the
		# line the ask's own tap.
		var box: Rect2 = not_now.get_global_rect() if not_now != null else Rect2()
		var finger: float = float(line.call("p", Phone.TARGET))
		var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		var words_end: float = words.get_global_rect().position.x + words.get_theme_font("font").get_string_size(words.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x if words != null else 0.0
		_check(box.size.x >= finger - 0.5 and box.size.y >= finger - 0.5 and absf(box.get_center().y - dock.get_center().y) < 1.0
			and is_equal_approx(box.end.x, dock.end.x) and screen.encloses(box) and words_end <= box.position.x,
			"...Not now a finger's %d x %d at the least: %d x %d, centred on the line at its end, the words before it (to %d of %d)"
			% [roundi(finger), roundi(finger), roundi(box.size.x), roundi(box.size.y), roundi(words_end), roundi(box.position.x)])
		# Whole in each language: the words, or with the lead, beside Not now.
		var inner: float = dock.size.x - strip.get_theme_stylebox("panel").get_minimum_size().x - not_now.size.x
		var font: Font = words.get_theme_font("font")
		var font_size: int = words.get_theme_font_size("font_size")
		var widths: Array = []
		var fits: bool = true
		for lang: String in ["en", "de", "fr", "es"]:
			var said: String = KeepAskScript.PHONE_ACT if lang == "en" else str((books[lang] as Translation).get_message(KeepAskScript.PHONE_ACT))
			var wide: float = font.get_string_size(Phone.touch_words(said), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			widths.append("%s %d" % [lang, roundi(wide)])
			fits = fits and wide <= inner
		_check(fits, "...its press's words whole on the line in en/de/fr/es: %s of %d" % [", ".join(widths), roundi(inner)])
		return
	var status: StatusBar = shell.status
	var row: Rect2 = status.ask_row.get_global_rect()
	var foot: Rect2 = status.get_global_rect()
	_check(status.ask_words.text == tr(KeepAskScript.WORDS) % name and status.ask_button.text == tr(KeepAskScript.ACT)
		and status.ask_button.tooltip_text.contains("every device"),
		"...on the status line: \"%s\" · %s · %s" % [status.ask_words.text, status.ask_button.text, status.ask_not_now.text])
	_check(foot.encloses(row.grow(-0.5)) and row.end.x <= root.get_visible_rect().size.x
		and status.ask_words.get_minimum_size().x <= status.ask_words.size.x + 1.0,
		"...whole, inside the status line along the foot (%s in %s)" % [row, foot])
	# The line keeps its height, so the model's room does not move as the ask
	# comes and goes (a 32 button grew it by 4).
	_check(status.size.y <= status.custom_minimum_size.y + 0.5 and row.size.y <= status.custom_minimum_size.y,
		"...the line keeps its %d: %d high with the ask (its row %d)" % [roundi(status.custom_minimum_size.y),
			roundi(status.size.y), roundi(row.size.y)])
