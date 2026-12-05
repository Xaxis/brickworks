## What phonewalk left, checked where a phone meets it (phonewalk2, 2026-12-04).
##
##   godot --path . --resolution 940x940 --script src/dev/phonewalk2_probe.gd -- --pictures=DIR
##   PROBE_TIMEOUT=1500 tools/probe.sh phonewalk2_probe --pictures=DIR
##
## Laid out as a browser of each size lays the studio out with a finger
## (phonewalk_probe's way), at 390 x 844 at 100% and 130%, 430 x 932, and
## 844 x 390 at 100% and 130%:
##
##   save     Save on an unnamed model asks its name; its field tapped, the
##            keyboard comes up as a browser tells it (336 points upright, 209
##            on its side, in the browser's CSS pixels: the interface's points
##            are those over Settings, Interface size). The field, Save and
##            Cancel all on the screen and above the keyboard, and the dialog's
##            title on the screen or given up while the keyboard is up (its
##            question too where even that leaves no room: 130% on its side);
##            the field still typed in; all back once it goes. On its side
##            Save's title and its close stood above the screen's top, and at
##            130% the field too: the keyboard was counted 1.3 times its height.
##   notice   In Simple, a notice folded to its line under the bar; More's
##            sheet opened over it: the line put away while the sheet is up
##            (its ends stood out past the sheet's sides, beside its search),
##            and back once it is shut.
##
## A picture of each in --pictures (not --shots or --out: the app's own
## arguments).
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")

## The keyboard a browser tells, in CSS pixels: an iPhone's upright, and on
## its side (devicewalk_flow.mjs's).
const KEYS_UPRIGHT := 336.0
const KEYS_SIDE := 209.0
const NOTICE := "The model you were working on could not be opened, so it was kept as it was: " \
	+ "it is in Files, Recovered, under its own name."

var _main: Node
var _phone: PhoneShell
var _shell: Shell
var _touch: TouchSizing
var _pictures: String = "user://phonewalk2"
var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("phonewalk2_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var first := Vector2i(390, 844)
	root.size = first
	await _frames(4)
	Phone._on = 1
	Phone._wide = false
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	root.content_scale_factor = _factor(first, 1.0)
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
	_phone = _main.get("_phone") as PhoneShell
	_touch = _main.get("_touch") as TouchSizing
	if _phone == null or _touch == null:
		_ok(false, "the phone's layout is made, with its touch sizing")
		_finish()
		return
	_phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	_shell = _main.get("_shell")
	(_main.get("_store") as ModelStore).keeps = false
	_shell.run("new")
	await _frames(30)
	for one: Array in [[Vector2i(390, 844), 1.0], [Vector2i(390, 844), 1.3], [Vector2i(430, 932), 1.0],
			[Vector2i(844, 390), 1.0], [Vector2i(844, 390), 1.3]]:
		var size: Vector2i = one[0]
		var scale: float = one[1]
		var label: String = "%dx%d_%d" % [size.x, size.y, roundi(scale * 100.0)]
		await _lay(size, scale)
		await _save(label, KEYS_SIDE if size.x > size.y else KEYS_UPRIGHT, scale)
		if is_equal_approx(scale, 1.0):
			await _notice(label)
	_finish()


## Save's name asked, typed in with the keyboard up: all of it a finger uses
## above the keyboard and on the screen.
func _save(label: String, keys_css: float, scale: float) -> void:
	_main.call("use_controls", &"full")
	await _frames(20)
	var bar: ModelBar = _main.get("_bar") as ModelBar
	var dialog: ConfirmationDialog = bar.get("_ask_name") as ConfirmationDialog
	var field: LineEdit = bar.get("_ask_name_field") as LineEdit
	bar.call("ask_name")
	await _frames(20)
	if not _ok(dialog.visible and field.has_focus() and _touch.typing() == field,
			"%s: Save on an unnamed model asks its name, its field typed in" % label):
		dialog.hide()
		await _frames(10)
		return
	var titled: Rect2 = _whole(dialog)
	# The keyboard up, as the browser tells it: CSS pixels over the interface's size.
	_touch.keyboard_is(keys_css / scale)
	await _frames(20)
	var screen: Rect2 = root.get_visible_rect()
	var room: Rect2 = _touch.room(dialog)
	var per_css: float = screen.size.x / Room.across()
	var top: float = screen.size.y - keys_css * per_css
	_ok(absf(room.end.y - top) <= 1.0,
		"%s: the room above a %d px keyboard ends where it starts (%.0f; the keyboard's top %.0f)"
		% [label, roundi(keys_css), room.end.y, top])
	var parts: Array = [["the field", _in_window(field, dialog)],
		["Save", _in_window(dialog.get_ok_button(), dialog)],
		["Cancel", _in_window(dialog.get_cancel_button(), dialog)]]
	var whole: Rect2 = _whole(dialog)
	parts.append(["its title" if not dialog.borderless else "its body (its title given up)", whole])
	var wrong: Array[String] = []
	for part: Array in parts:
		var rect: Rect2 = part[1]
		if rect.position.y < screen.position.y - 0.5 or rect.end.y > top + 1.0 \
				or rect.position.x < -0.5 or rect.end.x > screen.end.x + 0.5:
			wrong.append("%s %s" % [part[0], _said(rect)])
	_ok(wrong.is_empty(), "%s: the field, Save, Cancel and the dialog's top on the screen and above the keyboard (its top %.0f, the keyboard's %.0f%s)"
		% [label, whole.position.y, top, "; " + ", ".join(wrong) if not wrong.is_empty() else ""])
	var words: Label = bar.get("_ask_name_words") as Label
	print("MEASURE|%s|save_top|%.1f|bare|%s|words|%s" % [label, whole.position.y, str(dialog.borderless),
		"shown" if words.visible else "put away"])
	# The question put away, the empty field says it as its hint.
	if not words.visible:
		_ok(field.placeholder_text == words.text,
			"%s: the question put away, the empty field's hint says it (\"%s\")" % [label, field.placeholder_text])
		await _picture("save_hint_" + label)
	# Its title given up or not, the field keeps the keyboard and takes a
	# letter: on the web a field that lost focus took the keyboard down with it.
	var key := InputEventKey.new()
	key.keycode = KEY_W
	key.unicode = "W".unicode_at(0)
	key.pressed = true
	Input.parse_input_event(key)
	var up := key.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(10)
	_ok(field.has_focus() and _touch.typing() == field and field.text == "W" and _touch.keyboard > 0.0,
		"%s: the field still typed in with the keyboard up, a letter taken (%s, \"%s\")"
		% [label, "focused" if field.has_focus() else "not focused", field.text])
	await _picture("save_keyboard_" + label)
	field.text = ""
	# The keyboard gone: its title back, the dialog on the screen's foot.
	_touch.keyboard_is(0.0)
	await _frames(20)
	var back: Rect2 = _whole(dialog)
	_ok(not dialog.borderless and words.visible and field.placeholder_text.is_empty() \
			and back.position.y >= -0.5 and absf(back.end.y - titled.end.y) <= 1.0,
		"%s: the keyboard gone, Save's title and its question back, the field's hint empty again, and the dialog where it was (%s, was %s)"
		% [label, _said(back), _said(titled)])
	field.release_focus()
	dialog.hide()
	await _frames(15)


## Simple's notice line under More's sheet.
func _notice(label: String) -> void:
	_main.call("use_controls", &"simple")
	await _frames(40)
	var simple: Control = _main.get("_simple")
	var notice: Node = _main.get("_restore_notice")
	notice.call("tell", NOTICE)
	await _frames(40)
	var line: Button = simple.get("_notice_line") as Button
	var more: Control = simple.get("_more") as Control
	if not _ok(line != null and line.is_visible_in_tree(), "%s: a notice in Simple folds to its line" % label):
		notice.call("dismiss")
		await _frames(20)
		return
	simple.call("open_more", int(simple.get("_group")))
	await _frames(30)
	var open: bool = more != null and bool(more.call("is_open"))
	_ok(open and not line.is_visible_in_tree(),
		"%s: More's sheet up over it, the notice's line put away (sheet %s, line %s)"
		% [label, "up" if open else "not up", "shown" if line.is_visible_in_tree() else "away"])
	await _picture("simple_more_notice_" + label)
	more.call("close")
	await _frames(30)
	_ok(line.is_visible_in_tree(), "%s: More shut, the notice's line back" % label)
	notice.call("dismiss")
	await _frames(20)


## [param control]'s rect in the window, [param dialog] placed in it.
func _in_window(control: Control, dialog: Window) -> Rect2:
	var rect: Rect2 = control.get_global_rect()
	rect.position += Vector2(dialog.position)
	return rect


## All of [param dialog] in the window, its title bar too while it has one.
func _whole(dialog: Window) -> Rect2:
	var frame: Array[float] = TouchSizing.frame_of(dialog)
	return Rect2(Vector2(dialog.position) - Vector2(frame[0], frame[1]),
		Vector2(dialog.size) + Vector2(frame[0] + frame[2], frame[1] + frame[3]))


## The window at [param size], at Interface size [param scale], laid out as
## a browser of that size lays it out.
func _lay(size: Vector2i, scale: float) -> void:
	ShellPrefs.put("interface_size", scale)
	root.size = size
	await _frames(2)
	root.content_scale_factor = _factor(size, scale)
	await _frames(40)


func _factor(size: Vector2i, scale: float) -> float:
	var main_script: GDScript = load("res://src/main.gd")
	return main_script.sized_factor(float(size.x), float(size.y), true, scale, true)


func _said(rect: Rect2) -> String:
	return "(%.0f, %.0f) %.0f x %.0f" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null:
		image.save_png(ProjectSettings.globalize_path(_pictures.path_join(name + ".png")))


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _ok(passed: bool, what: String) -> bool:
	_checks += 1
	if passed:
		print("  ok    " + what)
	else:
		_failures += 1
		print("  FAIL  " + what)
	return passed


func _finish() -> void:
	print("phonewalk2_probe: %d checks, %d failed" % [_checks, _failures])
	print("pictures in " + ProjectSettings.globalize_path(_pictures))
	quit(1 if _failures > 0 else 0)
