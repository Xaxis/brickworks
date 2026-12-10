## The keys follow the panel drawn on top (reds8's follow-up, uxfixN, 12-10):
## a Build together invite link opened on a first visit puts the door up while
## the first visit's Welcome is open. On pre261 the door's keys had been given
## once at the start, while nothing showed, so Tab and F6 walked the Welcome
## under the door, and Escape put the Welcome away unseen.
##
##   PROBE_SIZE=1440x900 tools/probe.sh doorfocus_probe -- --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh doorfocus_probe -- --light --pictures=DIR
##   godot --path . --resolution 1440x900 --script src/dev/doorfocus_probe.gd -- --pictures=DIR
##
## No network: the deployment is a port nobody answers, the account signed
## out on a deployment with accounts as the door needs.
## (a) A first visit: the Welcome (FirstWelcome) up, the keys in it.
## (b) An invite link's door (Main._together_door, as /app?together=<s> asks
##     it): drawn over the Welcome (its layer over the dialog's), the keys in
##     the door, not the Welcome.
## (c) Tab and F6 (and Shift+Tab) stay in the door.
## (d) Escape leaves the Welcome under the door where it is.
## (e) Not now: the door goes, and the Welcome under it has the keys again.
##
## Pictures in --pictures=DIR. One PASS or FAIL line per check; it exits 1 on
## any FAIL.
extends "res://src/dev/studio_start_probe.gd"

const SECRET := "Pr0beInv1te"

var _tag: String = ""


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
	Phone._on = 0
	_tag = "%d_%s" % [window.x, "light" if light else "dark"]
	print("doorfocus_probe: a %dx%d window, %s" % [window.x, window.y, "light" if light else "dark"])
	if DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR) and not DirAccess.get_files_at(ModelStore.SAVE_DIR).is_empty():
		_check(false, "a data folder with no saved model: run it through tools/probe.sh")
		_finish()
		return
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", _fake())
	_main.set("gate_for_probe", true)
	_main.set("start_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	if light:
		(_main.get("_shell") as Shell).run("theme_light")
	var account: Account = _main.get("_account")
	var gate: SignInGate = _main.get("_gate")
	await account.deployment.wait()
	account._url = "http://127.0.0.1:9"
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	_check(gate != null, "the app made its door (SignInGate)")
	if gate == null:
		_finish()
		return

	print("\n(a) a first visit's Welcome")
	var welcome: RefCounted = null
	for _n: int in 900:
		await process_frame
		welcome = _main.get("_welcome_shown")
		if welcome != null and bool(welcome.call("is_open")):
			break
	await _a_while(30)
	await _settle()
	var dialog: BwDialog = welcome.get("dialog") if welcome != null else null
	_check(dialog != null and dialog.is_shown() and not gate.visible, "the Welcome is up, no door")
	if dialog == null:
		_finish()
		return

	print("\n(b) an invite link's door over it")
	_main.set("_together_wanted", SECRET)
	_main.call("_together_door")
	for _n: int in 600:
		await process_frame
		if gate.visible:
			break
	await _a_while(20)
	await _settle()
	_check(gate.visible and dialog.is_shown(), "the door is up, the Welcome under it (%s)" % gate.said())
	var door_layer: int = _layer_of(gate)
	_check(door_layer > dialog.layer, "...drawn over it: the door's layer %d, the Welcome's %d" % [door_layer, dialog.layer])
	var focused: Control = root.gui_get_focus_owner()
	_check(focused == null or gate.is_ancestor_of(focused),
		"the keys are the door's, not the Welcome's: %s" % _name_of(focused))
	await _picture("%s_1_door_over_welcome.png" % _tag)

	print("\n(c) Tab, Shift+Tab and F6 stay in the door")
	for step: Array in [[KEY_TAB, false], [KEY_TAB, false], [KEY_TAB, true], [KEY_F6, false], [KEY_TAB, false]]:
		await _key(step[0], step[1])
		focused = root.gui_get_focus_owner()
		_check(focused == null or gate.is_ancestor_of(focused),
			"%s%s: %s" % ["Shift+" if step[1] else "", OS.get_keycode_string(step[0]), _name_of(focused)])
	await _picture("%s_2_tab_in_door.png" % _tag)

	print("\n(d) Escape")
	await _key(KEY_ESCAPE, false)
	await _a_while(20)
	_check(is_instance_valid(dialog) and dialog.is_shown(), "the Welcome under the door is still there")
	if not is_instance_valid(dialog):
		_finish()
		return

	print("\n(e) Not now")
	var door: Dictionary = gate.controls_by_name()
	if door.has("signin_not_now"):
		await _press_now(door["signin_not_now"])
	await _a_while(20)
	await _settle()
	_check(not gate.visible and dialog.is_shown(), "the door goes, the Welcome is there")
	await _key(KEY_TAB, false)
	focused = root.gui_get_focus_owner()
	_check(focused != null and dialog.is_ancestor_of(focused),
		"...and Tab goes into the Welcome now: %s" % _name_of(focused))
	await _picture("%s_3_welcome_after.png" % _tag)
	_finish()


func _layer_of(control: Control) -> int:
	var layer: CanvasLayer = control.get_canvas_layer_node()
	return layer.layer if layer != null else 0


func _name_of(control: Control) -> String:
	if control == null:
		return "nothing"
	var words: String = (control as Button).text if control is Button else ""
	if control is LineEdit:
		words = (control as LineEdit).placeholder_text
	return "%s \"%s\"" % [control.get_class(), words]


func _key(code: Key, shift: bool) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = shift
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _a_while(3)


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "the keys follow the panel on top: every check passed")
	quit(1 if _failures else 0)
