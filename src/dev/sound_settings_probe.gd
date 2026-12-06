## Settings, Sound and touch, as a person meets it (buildsound): the link
## on Settings, the page it opens, its switches and volume driven as a
## person drives them, and the status line's speaker, at 1280 x 800 on a
## desktop and, with --phone, at 390 x 844 laid out as a phone's browser.
##
##   godot --path . --resolution 1280x800 --script src/dev/sound_settings_probe.gd -- --pictures=DIR
##   tools/probe.sh sound_settings_probe --pictures=DIR
##   tools/probe.sh sound_settings_probe --pictures=DIR --phone
##
## Each time: Settings opened by its command shows "Sound and touch: on…";
## pressed, the page shows Sound on, its volume at 30%, the six kinds on and
## (on a phone alone) Buzz as you build; Lifting a part pressed off and on
## again holds FeelAudio's setting; Sound pressed off greys the kinds; Back
## returns to Settings, its link saying off; the status line's speaker
## pressed turns sound back on. Every control of the page inside the window.
## Pictures in --pictures=DIR (settings_W, sound_W, speaker_W), else
## user://sound_settings.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _pictures: String = "user://sound_settings"
var _phone: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("sound_settings_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg == "--phone":
			_phone = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var size := Vector2i(390, 844) if _phone else Vector2i(1280, 800)
	root.size = size
	await _frames(4)
	if _phone:
		# As a browser of this size lays it out with a finger (binsearch_phone_probe).
		Phone._on = 1
		Phone._wide = false
		AppHeader.web_layout = true
		Input.emulate_touch_from_mouse = true
		var main_script: GDScript = load("res://src/main.gd")
		main_script.set("scaled_as_web", true)
		root.content_scale_factor = main_script.sized_factor(float(size.x), float(size.y), true, 1.0, true)
		await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await _frames(10)
	var tag: String = str(size.x)
	var shell: Shell = _main.get("_shell")
	shell.run("settings")
	await _frames(20)
	var dialog: ControlsDialog = _main.get("_controls")
	var named: Dictionary = dialog.controls_by_name()
	# Its row in Settings' list of sections (panels, 12-06), saying in its
	# tooltip whether sound is on.
	var link: Button = named.get("sound_settings")
	_ok(link != null and link.is_visible_in_tree() and link.text == "Sound and touch"
		and link.tooltip_text == "Sound and touch: on…",
		"Settings lists it: %s (%s)" % [link.text if link != null else "none", link.tooltip_text if link != null else ""])
	await _picture("settings_" + tag)
	await _press(link)
	await _frames(12)
	named = dialog.controls_by_name()
	var sound: CheckButton = named.get("sound_on")
	var volume: HSlider = named.get("sound_volume")
	_ok(sound != null and sound.is_visible_in_tree() and sound.button_pressed,
		"the page: Sound on")
	_ok(volume != null and is_equal_approx(volume.value, 0.3), "...its volume at 30%% (%.2f)" % (
		volume.value if volume != null else -1.0))
	var kinds_on: int = 0
	for kind: String in FeelAudio.KINDS:
		var made: CheckButton = named.get("sound_" + kind)
		if made != null and made.is_visible_in_tree() and made.button_pressed:
			kinds_on += 1
	_ok(kinds_on == FeelAudio.KINDS.size(), "...the six kinds on (%d)" % kinds_on)
	var touch: CheckButton = named.get("sound_touch")
	_ok(touch != null and touch.is_visible_in_tree() == _phone and (not _phone or touch.button_pressed),
		"...Buzz as you build %s" % ("shown and on, on a phone" if _phone else "not shown on a desktop"))
	var room := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var outside: Array[String] = []
	for key: String in named:
		var control: Control = named[key]
		if control.is_visible_in_tree() and not room.grow(1.0).encloses(control.get_global_rect()):
			outside.append(key)
	_ok(outside.is_empty(), "...every control of it inside the window%s" % (
		"" if outside.is_empty() else ": " + ", ".join(outside)))
	await _picture("sound_" + tag)
	await _press(named["sound_lift"])
	var lift_off: bool = not FeelAudio.wants("lift")
	await _press(named["sound_lift"])
	_ok(lift_off and FeelAudio.wants("lift"), "Lifting a part pressed: off, and again: on")
	await _press(sound)
	var greyed: bool = (named["sound_snap"] as CheckButton).disabled and not volume.editable
	_ok(not FeelAudio.on() and greyed, "Sound pressed off: off, the kinds and the volume greyed")
	await _picture("sound_off_" + tag)
	# On a phone's sheet, Back to the list; at a desk the list is beside it.
	if named.has("sound_back"):
		await _press(named["sound_back"])
		await _frames(8)
	_ok(link.is_visible_in_tree() and link.tooltip_text == "Sound and touch: off…",
		"%s: Settings' list again, its row saying %s" % ["Back" if named.has("sound_back") else "beside it",
			link.tooltip_text])
	await _press(named["settings_done"])
	await _frames(8)
	var speaker: Button = shell.status.mute if shell.status != null else null
	if speaker != null and speaker.is_visible_in_tree():
		await _picture("speaker_off_" + tag)
		await _press(speaker)
		_ok(FeelAudio.on(), "the status line's speaker pressed: sound on again")
		await _picture("speaker_" + tag)
	else:
		_ok(_phone, "the status line's speaker shows on a desktop")
		FeelAudio.set_on(true)
	_finish()


## [param control] clicked at its middle, as a mouse does.
func _press(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	var canvas: Transform2D = root.get_final_transform()
	var screen: Vector2 = canvas * at
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = screen
		click.global_position = screen
		Input.parse_input_event(click)
		await _frames(3)
	await _frames(4)


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null:
		image.save_png(ProjectSettings.globalize_path(_pictures).path_join(name + ".png"))


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _ok(passed: bool, line: String) -> bool:
	_checks += 1
	if not passed:
		_failures += 1
	print("  %s  %s" % ["ok  " if passed else "FAIL", line])
	return passed


func _finish() -> void:
	print("\nsound_settings_probe: %d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
