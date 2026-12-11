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
## Two parts more and a pause: kept again, the file holding all ten. Then,
## signed in, a new model built and left still is kept as "My build 2" and
## offered Share it once. A command line's run (a probe without
## keep_for_probe) keeps nothing.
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
	_check(_notice("keep_offer") and not _notice("share_offer"),
		"...and the first save's offer is in the bell, a guest's: Sign in to keep it on every device (%s)"
		% _notice_ids())
	_check(not store.has_unsaved_work(), "...nothing left unsaved (the tab's dot gone)")
	await _picture("keep_%s_1_kept.png" % size)

	# (2) Two parts more and a pause: kept again, the file holding them.
	await _build(2, aim + Vector2(0, -24), phone)
	var more: int = world.brick_count() - store.scenery.size()
	var again: bool = await _until(func() -> bool: return int(keeper.get("kept_again_count")) >= 1, KeepByName.STILL_S + 10.0)
	_check(again and _parts_in(file) == more and store.title == KeepByName.NAME and not store.has_unsaved_work(),
		"two parts more and a pause: kept again under the same name, the file holding all %d (%d)" % [more, _parts_in(file)])

	# (3) Signed in, a new model: kept as "My build 2", Share it offered once.
	Notices.drop("keep_offer")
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
	var second: bool = await _until(func() -> bool: return int(keeper.get("kept_count")) >= 2, KeepByName.STILL_S + 10.0)
	_check(second and store.title == KeepByName.NAME + " 2" and FileAccess.file_exists(ModelStore.saved_path(KeepByName.NAME + " 2"))
		and _parts_in(file) == more,
		"...built and left still: kept as \"%s\", the first build's file untouched (%d parts)" % [store.title, _parts_in(file)])
	_check(_notice("share_offer"), "...and Share it offered once, in the bell (%s)" % _notice_ids())
	await _picture("keep_%s_2_signed_in.png" % size)

	# (4) A command line's run keeps nothing.
	_main.set("keep_for_probe", false)
	await bar.call("ask_for_new", false)
	await _settle()
	_main.call("_on_part_chosen", "3001")
	await _settle()
	await _build(KeepByName.PARTS, aim, phone)
	await _until(func() -> bool: return false, KeepByName.STILL_S + 6.0)
	_check(store.title == ModelStore.UNTITLED and int(keeper.get("kept_count")) == 2,
		"a run of the command line (the store keeps nothing): left Untitled (%s, kept %d)"
		% [store.title, int(keeper.get("kept_count"))])
	_finish()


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


func _notice(id: String) -> bool:
	return Notices.items().any(func(item: Dictionary) -> bool: return str(item["id"]) == id)


func _notice_ids() -> String:
	return ", ".join(Notices.items().map(func(item: Dictionary) -> String: return str(item["id"])))
