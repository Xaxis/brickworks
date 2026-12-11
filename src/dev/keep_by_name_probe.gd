## A person's unnamed build kept by a name at a pause (KeepByName, loop1,
## 2026-12-11). In 28 days 32 studio visits put a part down, none saved and
## none pressed Share: the offers to keep a guest's model on every device and
## to share an account's came only at a first Save, which nobody pressed, and
## a guest's build sat in the tab's autosave as Untitled with nothing said.
##
## A stranger, signed out: the welcome's ×, eight parts down, then a pause.
## The model is saved as Save saves it, as "My build" (the bar and the file
## say so, the status line says where it is kept), with no question; the
## first save's offer is in the bell (a guest's: Sign in to keep it on every
## device), and the page is told it was the studio's keeping, never a Save.
## Two parts more and a pause: kept again, the file holding all ten. A
## second and third build are kept as "My build 2" and "My build 3", never
## over the first; File › Open and Welcome back show all three by their
## pictures. The offer is one line in the bell, never a dialog or over the
## model; put away, it stays gone at every later keep; the browser is never
## asked to keep storage for the studio's keeping. Signed in, a fourth is
## kept, handed to the account's sync and offered Share it once; a fifth
## brings nothing to the bell. A command line's run (a probe without
## keep_for_probe) keeps nothing (the lead's checks, 12-11).
##
##   PROBE_SIZE=1280x800 tools/probe.sh keep_by_name_probe
##   PROBE_SIZE=390x844 tools/probe.sh keep_by_name_probe
##   godot --path . --resolution 1280x800 --script src/dev/keep_by_name_probe.gd -- --pictures=DIR
##
## No network. One PASS or FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/firstpart_probe.gd"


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
	print("keep_by_name_probe: a %s window, laid out for a %s" % [size, "phone" if phone else "desktop"])
	if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR) and DirAccess.get_files_at(ModelStore.SAVE_DIR).size() > 0:
		_check(false, "a data folder with no saved model: run it through tools/probe.sh")
		_finish()
		return
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", _fake())
	# The door made as it is for a person (trystudio_probe's way), so a guest
	# is one (Main._guest).
	_main.set("gate_for_probe", true)
	_main.set("start_for_probe", true)
	_main.set("keep_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	# Signed out on a deployment with accounts: somewhere to sign in, a
	# guest (trystudio_probe's way).
	account._url = "http://127.0.0.1:9"
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	_check(_main.get("_gate") != null and bool(_main.call("_guest")),
		"a guest: signed out on a deployment with accounts, the door made")
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var bar: Node = _main.get("_bar")
	var keeper: Node = _main.get("_keep_by_name")
	_check(keeper != null, "the studio keeps a person's build by a name (KeepByName made with it)")
	if keeper == null:
		_finish()
		return

	# (1) A stranger: the welcome's ×, a brick in hand, eight parts down.
	var welcome: RefCounted = await _welcome_up()
	if welcome == null:
		_check(false, "the first visit's welcome came up")
		_finish()
		return
	await _press_now((welcome.call("controls_by_name") as Dictionary)["welcome_close"] as Control)
	var part: Node = await _card_up()
	var aim: Vector2 = _plate_middle(part)
	await _build(KeepByName.PARTS, aim, phone)
	var own: int = world.brick_count() - store.scenery.size()
	_check(own >= KeepByName.PARTS and store.title == ModelStore.UNTITLED and not store.has_own_file(),
		"a stranger built %d parts: still Untitled with no file of its own while they build" % own)
	await _picture("keep_%s_0_built.png" % size)
	# A pause.
	var kept: bool = await _until(func() -> bool: return int(keeper.get("kept_count")) >= 1, KeepByName.STILL_S + 10.0)
	var file: String = ModelStore.saved_path(KeepByName.NAME)
	_check(kept and store.title == KeepByName.NAME and bar.call("model_name") == KeepByName.NAME
		and FileAccess.file_exists(file) and store.has_own_file(),
		"...after a pause of %d s it is kept as \"%s\" (the bar says \"%s\", %s)" % [int(KeepByName.STILL_S),
			store.title, bar.call("model_name"), "its file there" if FileAccess.file_exists(file) else "NO FILE"])
	_check(_parts_in(file) == own, "...the file holds the %d parts on the plate (%d)" % [own, _parts_in(file)])
	var status: String = str(bar.call("status_text"))
	_check(status.contains("Kept as “%s”" % KeepByName.NAME), "...the status line says where: \"%s\"" % status)
	_check(_notice("keep_offer") and not _notice("share_offer") and Notices.unread() == 1,
		"...and the first save's offer is in the bell, a guest's, one line: Sign in to keep it on every device (%s)"
		% _notice_ids())
	_check(not store.has_unsaved_work(), "...nothing left unsaved (the tab's dot gone)")
	# Never a modal, never over the model or a panel: no dialog, no sign-in
	# screen, the bell's list shut; the bell's dot is the one sign.
	_check(_nothing_over(), "...nothing put over the model or a panel: no dialog, no sign-in screen, the bell's list shut")
	_check(not StorageKeep._asked and bool(ShellPrefs.value("kept_only")),
		"...and the browser is not asked to keep storage for the studio's keeping (Firefox would ask the person)")
	var shell: Control = _main.get("_phone")
	if phone:
		await _phone_line(shell, KEEP_LINE)
	await _picture("keep_%s_1_kept.png" % size)
	if phone:
		# A phone has no bell: a tap on the line is the offer's act, the
		# sign-in door for keeping it everywhere, and the line is done.
		await _press_now((shell.call("controls_by_name") as Dictionary)["phone_offer"])
		await _settle()
		var gate: Control = _main.get("_gate")
		_check(gate != null and gate.visible and account.asked_for == tr(str(Account.DOORS["keep"][0]))
			and not bool(shell.call("offering"))
			and not _notice("keep_offer"),
			"...tapped: the sign-in door for keeping it (%s), the line done and the bell's line with it (%s)"
			% [account.asked_for, _notice_ids()])
		await _picture("keep_%s_1b_tapped.png" % size)
		await _press_now(gate.controls_by_name()["signin_not_now"])
		await _settle()
		_check(not gate.visible and not str(shell.call("status_words")).contains("Tap to"),
			"...Not now: the door goes, and the line does not come back (\"%s\")" % shell.call("status_words"))
	else:
		# The person opens the bell: the line is in its list under the bell.
		var bell_bar: ModelBar = bar as ModelBar
		var list: BwPopover = Notices.open_list(bell_bar.bell)
		await _settle()
		await _picture("keep_%s_1b_bell.png" % size)
		_check(list != null and Notices.unread() == 0, "...the bell opened: the offer in its list, read (%d unread)" % Notices.unread())
		if list != null:
			list.call("close")
		await _settle()
		# Put away as acting on it would take it away.
		Notices.drop("keep_offer")

	# (2) Two parts more and a pause: kept again, the file holding them, and
	# nothing in the bell again.
	await _build(2, aim + Vector2(0, -24), phone)
	var more: int = world.brick_count() - store.scenery.size()
	var again: bool = await _until(func() -> bool: return int(keeper.get("kept_again_count")) >= 1, KeepByName.STILL_S + 10.0)
	_check(again and _parts_in(file) == more and store.title == KeepByName.NAME and not store.has_unsaved_work(),
		"two parts more and a pause: kept again under the same name, the file holding all %d (%d)" % [more, _parts_in(file)])
	_check(Notices.items().is_empty() and Notices.unread() == 0, "...and the bell stays empty (%s)" % _notice_ids())
	if phone:
		_check(not bool(shell.call("offering")), "...and the phone's status line offers nothing again (\"%s\")"
			% shell.call("status_words"))

	# (3) A second and a third build: each its own model, never over the
	# first, and the offer, put away, stays gone.
	for n: int in [2, 3]:
		await bar.call("ask_for_new", false)
		await _settle()
		_main.call("_on_part_chosen", "3001")
		await _settle()
		await _build(KeepByName.PARTS, aim, phone)
		var name: String = "%s %d" % [KeepByName.NAME, n]
		var got: bool = await _until(func() -> bool: return int(keeper.get("kept_count")) >= n, KeepByName.STILL_S + 10.0)
		_check(got and store.title == name and FileAccess.file_exists(ModelStore.saved_path(name))
			and _parts_in(ModelStore.saved_path(name)) == KeepByName.PARTS and _parts_in(file) == more,
			"build %d kept as its own model \"%s\" (%d parts), the first's file untouched (%d parts)"
			% [n, store.title, _parts_in(ModelStore.saved_path(name)), _parts_in(file)])
		_check(Notices.items().is_empty() and _nothing_over(),
			"...the offer put away stays gone, and nothing comes over the model (%s)" % _notice_ids())
	await _picture("keep_%s_2_third.png" % size)

	# (4) All three found by their pictures: File › Open's cards and Welcome
	# back's Continue.
	bar.call("_on_open")
	var opened: Control = null
	for _n: int in 120:
		await process_frame
		opened = _main.get("_open_dialog")
		if opened != null and opened.is_visible_in_tree():
			break
	var named: Dictionary = opened.call("controls_by_name") if opened != null else {}
	var three: Array[String] = [KeepByName.NAME, KeepByName.NAME + " 2", KeepByName.NAME + " 3"]
	var cards: Array = three.filter(func(one: String) -> bool: return named.has("open_card:" + one))
	# Each kept model's own card pictured (the examples' pictures are not it).
	var pictured: bool = await _until(func() -> bool:
		return three.all(func(one: String) -> bool: return _card_pictured(named.get("open_card:" + one))), 45.0)
	_check(cards.size() == 3 and pictured,
		"File › Open: a card for each of the three, each with its own picture (%s; pictured %s)"
		% [cards, three.filter(func(one: String) -> bool: return _card_pictured(named.get("open_card:" + one)))])
	await _picture("keep_%s_3_open.png" % size)
	if opened != null:
		opened.visible = false
	await _settle()
	_main.call("_welcome_back", store.list_saved(), false)
	var start: Control = _main.get("_studio_start")
	await _until(func() -> bool: return start != null and int((start.call("page_state") as Dictionary).get("continue", 0)) >= 3, 20.0)
	await _a_while(30)
	var continued: Dictionary = start.call("controls_by_name") if start != null else {}
	_check(start != null and int((start.call("page_state") as Dictionary).get("continue", 0)) >= 3
		and continued.has("start_continue_2"),
		"Welcome back: Continue holds the three, each a card with its picture (%s)"
		% [continued.keys().filter(func(key: String) -> bool: return key.begins_with("start_continue"))])
	await _picture("keep_%s_4_welcome_back.png" % size)
	if start != null:
		start.call("close")
	await _settle()

	# (5) Signed in, a new model: kept as "My build 4", sent to the account as
	# any save of the person's is (ModelStore.kept_save, CloudModels), Share
	# it offered once; put away, the next build kept brings nothing.
	var sent: Array[String] = []
	store.kept_save.connect(func(path: String) -> void: sent.append(path.get_file().get_basename()))
	# Signed in as trystudio_probe signs in: a session that holds while
	# nothing can reach the deployment.
	account.email = "delivered+keepbyname@resend.dev"
	account.user_id = "00000000-0000-4000-8000-00000000cee9"
	account._access = "probe-token"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	await _a_while(10)
	_check(account.signed_in() and not bool(_main.call("_guest")), "signed in: no guest now (%s)" % account.state)
	await bar.call("ask_for_new", false)
	await _settle()
	_check(store.title == ModelStore.UNTITLED and world.brick_count() - store.scenery.size() == 0,
		"signed in, File › New: a new untitled model (%s)" % store.title)
	_main.call("_on_part_chosen", "3001")
	await _settle()
	await _build(KeepByName.PARTS, aim, phone)
	var fourth: bool = await _until(func() -> bool: return int(keeper.get("kept_count")) >= 4, KeepByName.STILL_S + 10.0)
	var four: String = KeepByName.NAME + " 4"
	_check(fourth and store.title == four and FileAccess.file_exists(ModelStore.saved_path(four))
		and _parts_in(file) == more,
		"...built and left still: kept as \"%s\", the first build's file untouched (%d parts)" % [store.title, _parts_in(file)])
	_check(sent.has(four), "...and handed to the account's sync as any save is (kept_save: %s)" % [sent])
	_check(_notice("share_offer") and Notices.unread() == 1 and _nothing_over(),
		"...and Share it offered once, in the bell, nothing over the model (%s)" % _notice_ids())
	var share_posted: int = 0
	if phone:
		await _phone_line(shell, SHARE_LINE)
		share_posted = int(shell.get("_offer_until"))
	await _picture("keep_%s_5_signed_in.png" % size)
	Notices.drop("share_offer")
	await bar.call("ask_for_new", false)
	await _settle()
	_main.call("_on_part_chosen", "3001")
	await _settle()
	await _build(KeepByName.PARTS, aim, phone)
	var fifth: bool = await _until(func() -> bool: return int(keeper.get("kept_count")) >= 5, KeepByName.STILL_S + 10.0)
	_check(not StorageKeep._asked,
		"five builds kept, guest and signed in: the browser never asked to keep storage (StorageKeep.ask, Firefox's prompt)")
	_check(fifth and store.title == KeepByName.NAME + " 5" and sent.has(KeepByName.NAME + " 5")
		and Notices.items().is_empty(),
		"a fifth build kept as \"%s\" and sent too; Share it, put away, stays gone (%s)" % [store.title, _notice_ids()])
	if phone:
		_check(int(shell.get("_offer_until")) == share_posted and not bool(shell.call("offering")),
			"...and the phone's line was not posted again: it stood its while and went (\"%s\")" % shell.call("status_words"))

	# (6) A command line's run keeps nothing.
	_main.set("keep_for_probe", false)
	await bar.call("ask_for_new", false)
	await _settle()
	_main.call("_on_part_chosen", "3001")
	await _settle()
	await _build(KeepByName.PARTS, aim, phone)
	await _until(func() -> bool: return false, KeepByName.STILL_S + 6.0)
	_check(store.title == ModelStore.UNTITLED and int(keeper.get("kept_count")) == 5,
		"a run of the command line (the store keeps nothing): left Untitled (%s, kept %d)"
		% [store.title, int(keeper.get("kept_count"))])
	# And a person's own Save still asks the browser, as before: the check
	# above is not one that nothing could fail.
	var asked_before: bool = StorageKeep._asked
	store.save_as("Saved by hand")
	_check(not asked_before and StorageKeep._asked, "a person's own Save asks the browser to keep storage, as before")
	_finish()


const KEEP_LINE := "Saved here. Tap to sign in and keep it everywhere"
const SHARE_LINE := "Saved. Tap to share it with a link"


## A phone's offer where there is no bell: [param words] on its status line,
## a control of its own to tap, whole on the line in every language, and
## nothing over the model.
func _phone_line(shell: Control, words: String) -> void:
	await _settle()
	var named: Dictionary = shell.call("controls_by_name")
	var line: Label = shell.get("_strip_words")
	_check(bool(shell.call("offering")) and named.has("phone_offer") and line != null and line.text == words,
		"...a phone has no bell: the offer stands on its status line, over the dock: \"%s\"" % (line.text if line else ""))
	var strip: Control = named.get("phone_status")
	var dock: Rect2 = shell.call("strip_rect")
	_check(strip != null and strip.get_global_rect().is_equal_approx(dock) and _nothing_over(),
		"...in the status line's own place (%s), no sheet or dialog over the model" % dock)
	# Whole on the line in each language, never cut to "…".
	var inner: float = dock.size.x - strip.get_theme_stylebox("panel").get_minimum_size().x
	var font: Font = line.get_theme_font("font")
	var font_size: int = line.get_theme_font_size("font_size")
	var widths: Array = []
	var fits: bool = true
	for lang: String in ["en", "de", "fr", "es"]:
		var said: String = words
		# Each language's own file, as Language.apply loads it.
		var book: Translation = load("res://locale/%s.po" % lang) as Translation if lang != "en" else null
		if book != null:
			said = str(book.get_message(words))
		var wide: float = font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		widths.append("%s %d" % [lang, roundi(wide)])
		fits = fits and wide <= inner and (lang == "en" or said != words)
	_check(fits, "...one line, whole in en/de/fr/es: %s of %d" % [", ".join(widths), roundi(inner)])


## [param count] parts put down by clicks (taps) round [param at].
func _build(count: int, at: Vector2, phone: bool) -> void:
	var world: BrickWorld = _main.get("_world")
	var step: float = 18.0 if phone else 26.0
	for n: int in count:
		var before: int = world.brick_count()
		var spot: Vector2 = at + Vector2(float(n % 3 - 1) * step, -float(n / 3) * step * 0.5)
		await _put_at(spot)
		for _m: int in 60:
			await process_frame
			if world.brick_count() > before:
				break
		await _a_while(4)


## Waits up to [param seconds] of real time for [param test].
func _until(test: Callable, seconds: float) -> bool:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if bool(test.call()):
			return true
		await _a_while(10)
	return bool(test.call())


## The parts a saved model's file holds: its type-1 lines.
func _parts_in(path: String) -> int:
	if not FileAccess.file_exists(path):
		return -1
	var n: int = 0
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.strip_edges().begins_with("1 "):
			n += 1
	return n


## Whether an Open card shows its model's picture (OpenDialog.page_state's
## test, for one card).
static func _card_pictured(card: Variant) -> bool:
	if not card is Control or not is_instance_valid(card):
		return false
	var shown: TextureRect = (card as Control).find_child("Shown", true, false) as TextureRect
	return shown != null and shown.texture != null


## Nothing over the model or a panel: no dialog up, no sign-in screen, no
## question asked, the bell's list shut.
func _nothing_over() -> bool:
	var gate: Control = _main.get("_gate")
	return BwDialog.newest() == null and (gate == null or not gate.visible) and Working.asking == 0 \
		and Notices.board().get("_open") == null


func _notice(id: String) -> bool:
	return Notices.items().any(func(item: Dictionary) -> bool: return str(item["id"]) == id)


func _notice_ids() -> String:
	return ", ".join(Notices.items().map(func(item: Dictionary) -> String: return str(item["id"])))
