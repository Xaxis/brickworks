## A first visit to the studio, signed in, with no model here or in the
## account (appwalk's first-timer, 2026-11-24). At every size the first
## visit's welcome (FirstWelcome, firstbuild4) comes up over a bare
## baseplate, never the example car (studiostart's rule for a new device);
## one press of Start from a blank plate starts an empty baseplate, nothing
## asked. Up again, a model opened behind it (File, Open, a file dropped, a
## session's open_model) puts it away. A phone's first visit had had the car
## and nothing else, New three taps away in More, File.
##
##   PROBE_SIZE=390x844 tools/probe.sh firststart_probe       a phone
##   PROBE_SIZE=1280x800 tools/probe.sh firststart_probe      a desktop's
##   godot --path . --resolution 390x844 --script src/dev/firststart_probe.gd -- --pictures=DIR
##
## No network: studio_start_probe's FakeShared answers. Its data folder must
## hold no saved model (tools/probe.sh gives each run its own).
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/studio_start_probe.gd"

## A small model opened while the first screen is up.
const OPENED := "res://src/dev/fixtures/orrery_two_planets.ldr"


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
	print("firststart_probe: a %s window, laid out for a %s" % [size, "phone" if phone else "desktop"])
	var saved_before: int = DirAccess.get_files_at(ModelStore.SAVE_DIR).size() \
		if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR) else 0
	if saved_before > 0:
		_check(false, "a data folder with no saved model (%d there): run it through tools/probe.sh" % saved_before)
		_finish()
		return
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", _fake())
	_main.set("start_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	# Signed in now, as by the code, as a person who has saved nothing.
	account.email = "delivered+firststart-app@resend.dev"
	account.user_id = "00000000-0000-4000-8000-0000005ad1f5"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	for _n: int in 600:
		await process_frame
		if bool(_main.get("_start_decided")):
			break
	await _a_while(60)
	await _settle()
	var state: Dictionary = _main.call("_start_state")
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var shell: Shell = _main.get("_shell")
	var welcome: RefCounted = null
	for _n: int in 300:
		await process_frame
		welcome = _main.get("_welcome_shown")
		if welcome != null and bool(welcome.call("is_open")):
			break
	await _settle()
	var shown: bool = welcome != null and bool(welcome.call("is_open"))
	await _picture("firststart_%s_first.png" % size)
	_check(bool(state.get("decided")) and not bool(state.get("car")) and world.brick_count() <= store.scenery.size(),
		"the account has nothing: a bare baseplate, never the example car (%d parts, decided %s, car %s)"
		% [world.brick_count() - store.scenery.size(), state.get("decided"), state.get("car")])
	# At every size now, a phone's and a desktop's (firstbuild4): one welcome.
	_check(shown, "...and the first visit's welcome is over it (%s)" % ("up" if shown else "none"))
	var named: Dictionary = welcome.call("controls_by_name") if shown else {}
	var blank: Button = named.get("welcome_blank") as Button
	_check(blank != null, "...Start from a blank plate on it")
	# Open a file says where the model comes from in the device's own word
	# (uxaudit14 #9: a phone's said "A model from this computer").
	var opener: Button = named.get("welcome_open") as Button
	var open_said: String = opener.tooltip_text if opener != null else ""
	var tablet_said: String = str(welcome.call("open_line", "tablet")) if shown else ""
	_check(opener != null and (("this phone" in open_said and not "computer" in open_said) if phone
		else "this computer" in open_said) and "this device" in tablet_said and not "computer" in tablet_said,
		"...Open a file says a model from this %s (\"%s\"; a tablet's \"%s\")"
		% ["phone" if phone else "computer", open_said, tablet_said])
	if blank == null:
		_finish()
		return
	await _press_now(blank)
	for _n: int in 120:
		await process_frame
		if not bool(welcome.call("is_open")) and world.brick_count() <= store.scenery.size():
			break
	await _settle()
	var asked: bool = BwDialog.newest() != null
	await _picture("firststart_%s_new.png" % size)
	_check(not bool(welcome.call("is_open")) and world.brick_count() <= store.scenery.size() and not asked
		and store.title == ModelStore.UNTITLED,
		"...one press of Start from a blank plate: the welcome gone, an empty baseplate (%d parts), nothing asked (%s)"
		% [world.brick_count() - store.scenery.size(), asked])
	# Up again, and a model opened behind it as File, Open, a file dropped or
	# a session's open_model opens one (the open, then the bar's opened): what
	# the person came to, so it goes (m338reds).
	var bar: ModelBar = _main.get("_bar")
	var again: RefCounted = Later.make(&"FirstWelcome")
	again.call("open", _main, {"blank": func() -> void: pass, "opened": bar.opened})
	await _settle()
	var placed: int = await bar.open_with_progress(ProjectSettings.globalize_path(OPENED))
	if placed >= 0:
		bar.opened.emit(placed)
	for _n: int in 60:
		await process_frame
		if not bool(again.call("is_open")):
			break
	await _settle()
	await _picture("firststart_%s_opened.png" % size)
	_check(placed > 0 and not bool(again.call("is_open")),
		"...up again, a model opened behind it (%d parts): the welcome goes (%s)"
		% [placed, "gone" if not bool(again.call("is_open")) else "still up"])
	_finish()
