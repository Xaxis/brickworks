## A first visit's welcome and Build your first model in the studio's own
## places (firstbuild4), done as a person does it: every act a click or a tap
## sent to the window on the control the line names, every check what the
## app did. Signed in, nothing saved here or in the account:
##
##   (a) one welcome over an empty baseplate, never the example car (studio
##       start's rule for a new device): a dialog, a sheet under 600 units
##       across; three doors, Build your first model first, each whole in the
##       window and a fingertip tall on touch; no AI on it;
##   (b) Simple chosen at its foot (--simple) switches at once, the welcome up;
##   (c) Build your first model pressed: the car off, the house's plate, the
##       status line saying the one next thing to do, its Skip;
##   (d) each step: the control it names ringed where it lives, in a zone of
##       the frame; nothing of the guide over the model (the ring and the line
##       clear of the model's room); a picture of the window;
##   (e) the house finished by pressing what the line names and the glowing
##       ghost alone, in 40 presses or fewer: every part standing, saved as the
##       person's own by their press of Save, Done on the line, and it is kept
##       as done;
##   (f) --skip: Skip ends it in one press, kept as skipped, and Help, Take
##       the tour brings it back.
##   (g) --car: Help, Take the tour over the example car untouched: the car
##       off, the house begun, and its tab names it.
##
##   PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh first_build_probe -- --pictures=DIR      a phone
##   PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --simple --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh first_build_probe -- --light --pictures=DIR
##   PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --skip
##   godot --path . --resolution 1280x800 --script src/dev/first_build_probe.gd -- --pictures=DIR
##
## No network: studio_start_probe's FakeShared answers. Its data folder must
## hold no saved model (tools/probe.sh gives each run its own). One PASS or
## FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/studio_start_probe.gd"

const MOST_PRESSES := 40
## Words a welcome for somebody new never says (NEXTGEN 6: no AI offered).
const NO_AI: Array[String] = ["assistant", "Claude", " AI", "Describe"]

var _size: String = ""
var _touch: bool = false
var _tag: String = ""


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var simple: bool = false
	var light: bool = false
	var skip: bool = false
	var car: bool = false
	for given: String in OS.get_cmdline_user_args():
		if given == "--car":
			car = true
		if given.begins_with("--pictures="):
			_pictures = given.substr("--pictures=".length())
		elif given == "--simple":
			simple = true
		elif given == "--light":
			light = true
		elif given == "--skip":
			skip = true
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var window: Vector2i = DisplayServer.window_get_size()
	_touch = mini(window.x, window.y) < int(Phone.NARROW)
	Phone._on = 1 if _touch else 0
	_size = "%dx%d" % [window.x, window.y]
	_tag = "%d_%s%s" % [window.x, "light" if light else "dark", "_simple" if simple else ""]
	print("first_build_probe: a %s window, %s, %s" % [_size, "a phone" if _touch else "a desktop",
		"Simple" if simple else "Full"])
	if light:
		BwTheme.set_dark(self, false)
	if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR) and not DirAccess.get_files_at(ModelStore.SAVE_DIR).is_empty():
		_check(false, "a data folder with no saved model: run it through tools/probe.sh")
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
	account.email = "delivered+firstbuild-app@resend.dev"
	account.user_id = "00000000-0000-4000-8000-0000005ad1f8"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	var welcome: RefCounted = null
	for _n: int in 900:
		await process_frame
		welcome = _main.get("_welcome_shown")
		if welcome != null and bool(welcome.call("is_open")):
			break
	await _a_while(30)
	await _settle()
	var up: bool = welcome != null and bool(welcome.call("is_open"))
	var world: BrickWorld = _main.get("_world")
	var plate: int = (_main.get("_store") as ModelStore).scenery.size()
	_check(up and not bool(_main.call("car_untouched")) and world.brick_count() <= plate,
		"(a) %s: the welcome is up over an empty baseplate, never the example car (%d parts)"
		% [_size, world.brick_count() - plate])
	if not up:
		_finish()
		return
	await _the_welcome(welcome)
	await _picture("%s_01_welcome.png" % _tag)
	var named: Dictionary = welcome.call("controls_by_name")
	if simple:
		await _press_now(named["start_simple"])
		await _a_while(40)
		_check(StringName(_main.call("controls_layer")) == &"simple" and bool(welcome.call("is_open")),
			"(b) Simple chosen on it: switched, the welcome still up (%s)" % _main.call("controls_layer"))
		await _settle()
		await _picture("%s_02_simple_chosen.png" % _tag)
		named = welcome.call("controls_by_name")
	var shell: Shell = _main.get("_shell")
	var guide: FirstBuild = shell.first_build
	if car:
		# Help, Take the tour over the example car untouched (a check's
		# browser, a device that skipped the welcome): the car comes off for
		# the house, and the tab names the house too.
		welcome.call("put_away")
		await _a_while(20)
		print("     the tab's colour, welcome put away: %s" % _name_colour(shell))
		_main.call("_open", "res://models/car.ldr")
		_main.set("_sample_untouched", true)
		await _a_while(60)
		print("     the tab's colour, the car open: %s" % _name_colour(shell))
		_check(bool(_main.call("car_untouched")), "(g) the example car open, untouched")
		_main.call("clear_model")
		print("     the tab's colour, just after clear_model: %s" % _name_colour(shell))
		await _a_while(10)
		print("     the tab's colour, cleared: %s" % _name_colour(shell))
		_main.call("_open", "res://models/car.ldr")
		_main.set("_sample_untouched", true)
		await _a_while(60)
		print("     the tab's colour, the car again: %s" % _name_colour(shell))
		shell.run("tour")
		for _n: int in 240:
			await process_frame
			if guide.is_running():
				break
		await _a_while(30)
		_check(guide.is_running(), "...Help, Take the tour over it begins the house (%s)" % guide.step_name())
		await _the_name_shown(shell)
		var field: LineEdit = shell.bar.get("_name")
		field.remove_theme_color_override("font_color")
		print("     the field's own colour, its override taken off: %s; the header theme's LineEdit: %s"
			% [field.get_theme_color("font_color"),
			field.theme.get_color("font_color", "LineEdit") if field.theme != null else "none"])
		shell.bar.tabs.call("dress_name")
		await _a_while(5)
		print("     the tab's colour, dressed again: %s" % _name_colour(shell))
		await _picture("%s_02_tour_over_car.png" % _tag)
		_finish()
		return
	await _press_now(named["welcome_guide"])
	for _n: int in 240:
		await process_frame
		if guide.is_running() and not guide.said().get("lit", "").is_empty():
			break
	await _a_while(20)
	_check(guide.is_running() and not bool(welcome.call("is_open")) and not bool(_main.call("car_untouched")),
		"(c) Build your first model pressed: the welcome away, the house begun")
	var line: Control = shell.status.guide
	_check(line != null and line.is_visible_in_tree() and shell.status.get_global_rect().encloses(line.get_global_rect()),
		"...its line in the status line (%s in %s)" % [_rect(line), _rect(shell.status)])
	await _the_name_shown(shell)
	if skip:
		await _skip_and_back(guide, shell)
		_finish()
		return
	await _the_house(guide, shell)
	_finish()


## (a) The welcome: a dialog or a sheet by the window, three doors in order,
## each whole and a fingertip tall on touch, no AI.
func _the_welcome(welcome: RefCounted) -> void:
	var dialog: BwDialog = welcome.get("dialog")
	var narrow: bool = BwTheme.narrow(root.get_visible_rect().size.x / BwTheme.surface_scale_now())
	_check((dialog is BwSheet) == narrow, "...a %s, as the window is %s" % [
		"sheet" if dialog is BwSheet else "dialog", "a phone's" if narrow else "a desktop's"])
	var named: Dictionary = welcome.call("controls_by_name")
	var room: Rect2 = root.get_visible_rect()
	var order: Array = []
	var whole: bool = true
	var tall: bool = true
	for key: String in ["welcome_guide", "welcome_blank", "welcome_open"]:
		var door: Control = named.get(key)
		if door == null or not door.is_visible_in_tree():
			whole = false
			continue
		order.append([door.get_global_rect().position.y, key])
		whole = whole and room.grow(0.5).encloses(door.get_global_rect())
		tall = tall and (not _touch or door.size.y >= 44.0)
	order.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	_check(order.size() == 3 and str(order[0][1]) == "welcome_guide",
		"...three doors, Build your first model first (%s)" % ", ".join(order.map(func(o: Array) -> String: return str(o[1]))))
	_check(whole and tall, "...each whole in the window%s" % (" and a fingertip tall" if _touch else ""))
	var words: PackedStringArray = []
	for label: Node in dialog.find_children("*", "Label", true, false):
		words.append((label as Label).text)
	var said: String = " ".join(words)
	var ai: Array = NO_AI.filter(func(word: String) -> bool: return said.contains(word))
	_check(ai.is_empty(), "...no AI on it (%s)" % (", ".join(ai) if not ai.is_empty() else "none"))


## The house's name on its tab (a phone's top bar) from the first step, not
## only once it is saved: the tab stood empty, a dot and a × (the lead,
## 12-07).
func _the_name_shown(shell: Shell) -> void:
	await _settle()
	var field: LineEdit = shell.bar.get("_name")
	var shown: Label = field.get_node_or_null(^"shown_name") as Label if field != null else null
	var said: String = ""
	var drawn: bool = false
	if shown != null and shown.is_visible_in_tree():
		said = shown.text
		drawn = shown.get_theme_color("font_color").a > 0.5 and shown.modulate.a > 0.5
	elif field != null and field.is_visible_in_tree():
		said = field.text
		drawn = field.get_theme_color("font_color").a > 0.5
	_check(said.begins_with(FirstBuild.MODEL_NAME.left(6)) and drawn,
		"...the tab names the house from the first step (\"%s\", drawn %s; the field \"%s\", focused %s, %s wide)"
		% [said, drawn, field.text if field != null else "", field.has_focus() if field != null else false,
		field.size.x if field != null else 0.0])
	if shown != null and not drawn:
		print("     the tab's words: colour %s, modulate %s, self %s, field modulate %s, rect %s, field colour %s"
			% [shown.get_theme_color("font_color"), shown.modulate, shown.self_modulate, field.modulate,
			shown.get_global_rect(), field.get_theme_color("font_color")])


func _name_colour(shell: Shell) -> String:
	var field: LineEdit = shell.bar.get("_name")
	var shown: Label = field.get_node_or_null(^"shown_name") as Label if field != null else null
	if shown == null:
		return "no label"
	return "\"%s\" %s (visible %s)" % [shown.text, shown.get_theme_color("font_color"), shown.visible]


## (f) Skip in one press, kept as skipped; Help, Take the tour again.
func _skip_and_back(guide: FirstBuild, shell: Shell) -> void:
	await _press_now(guide.controls_by_name()["first_build_skip"])
	await _a_while(10)
	_check(not guide.is_running() and str(ShellPrefs.value("first_build")) == "skipped"
		and not shell.status.guide.visible,
		"(f) Skip ends it in one press, kept as skipped (%s)" % ShellPrefs.value("first_build"))
	shell.run("tour")
	await _a_while(60)
	_check(guide.is_running(), "...and Help, Take the tour brings it back (%s)" % guide.step_name())


## (d), (e) The house, one press at a time on what the line names.
func _the_house(guide: FirstBuild, shell: Shell) -> void:
	var camera: Camera3D = _main.get("_camera")
	var presses: int = 0
	var seen: Dictionary = {}
	var over: PackedStringArray = []
	var unnamed: PackedStringArray = []
	while presses < MOST_PRESSES:
		await _a_while(16)
		var said: Dictionary = guide.said()
		var lesson: String = str(said.get("lesson"))
		if lesson == "end" or not guide.is_running():
			break
		var model: Rect2 = _main.call("_model_rect")
		var ring: Control = guide.get("_ring")
		# A phone's sheets rise over the model by design (phone.png): a
		# control ringed inside an open one is in its place, not over it.
		var in_sheet: bool = false
		var lit_now: Control = guide.get("lit")
		var phone: Node = _main.get("_phone")
		if phone != null and lit_now != null:
			var phone_named: Dictionary = phone.call("controls_by_name")
			for key: String in phone_named:
				if key.begins_with("phone_panel_") and (phone_named[key] as Node).is_ancestor_of(lit_now):
					in_sheet = true
		if ring.visible and not in_sheet and model.grow(-4.0).intersects(Rect2(
				ring.get_global_rect().position + ring.get("rect").position, ring.get("rect").size)):
			over.append("%s ring %s" % [lesson, ring.get("rect")])
		var line: Control = shell.status.guide
		if line.is_visible_in_tree() and model.grow(-1.0).intersects(line.get_global_rect()):
			over.append("%s line" % lesson)
		var key: String = "%s_%d" % [lesson, guide.step_index()]
		if not seen.has(key):
			seen[key] = true
			await _settle()
			await _picture("%s_%02d_%s.png" % [_tag, seen.size() + 2, key])
			print("     step %s: \"%s\" ringed %s" % [key, said.get("words"), said.get("lit")])
		if lesson in ["put", "again", "across", "same", "roof", "round", "back"]:
			var box: AABB = guide.target(guide.step_index()).get("box", AABB())
			var at: Vector2 = camera.unproject_position(box.get_center() + Vector3(0, box.size.y * 0.3, 0))
			await _click_at(at)
		else:
			var lit: Control = guide.get("lit")
			if lit == null or not lit.is_visible_in_tree():
				unnamed.append(lesson)
				await _a_while(30)
				if unnamed.size() > 4:
					break
				continue
			await _press_now(lit)
		presses += 1
		await _a_while(12)
	_check(over.is_empty(), "(d) nothing of the guide over the model (%s)" % (", ".join(over) if not over.is_empty() else "none"))
	_check(unnamed.is_empty(), "...every step's control ringed where it lives (%s)" % (
		", ".join(unnamed) if not unnamed.is_empty() else "all"))
	var store: ModelStore = _main.get("_store")
	_check(guide.step_name() == "end" and guide.standing() == FirstBuild.HOUSE.size(),
		"(e) the house finished in %d presses (at most %d): %d of %d standing, at \"%s\"" % [presses, MOST_PRESSES,
		guide.standing(), FirstBuild.HOUSE.size(), guide.step_name()])
	_check(not store.has_unsaved_work() and store.title.begins_with(FirstBuild.MODEL_NAME)
		and FileAccess.file_exists(ModelStore.saved_path(store.title)),
		"...saved as the person's own by their Save (\"%s\")" % store.title)
	_check(str(ShellPrefs.value("first_build")) == "done", "...kept as done (%s)" % ShellPrefs.value("first_build"))
	await _settle()
	await _picture("%s_%02d_end.png" % [_tag, seen.size() + 3])
	var done: Control = guide.controls_by_name().get("first_build_done")
	if done != null:
		await _press_now(done)
		await _a_while(10)
	_check(not guide.is_running() and not shell.status.guide.visible, "...Done puts the line away")


## A click at [param at] in the window, the pointer moved there first so the
## part in hand is drawn onto the ghost.
func _click_at(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	Input.parse_input_event(move)
	for _n: int in 4:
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


static func _rect(control: Control) -> String:
	if control == null:
		return "none"
	var r: Rect2 = control.get_global_rect()
	return "%d,%d %dx%d" % [r.position.x, r.position.y, r.size.x, r.size.y]


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "first_build: every check passed")
	quit(1 if _failures else 0)
