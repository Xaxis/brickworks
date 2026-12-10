## The strip above the model and the busy line at its foot, on a tablet and
## a phone, held inside the window (phone390, 12-09: after a Save at 1024 x 768
## the storage warning's line, its Got it, and the busy line's Cancel stood
## past the window's right edge, 20 FAIL in dialogs_flow at 1024).
##
##   PROBE_SIZE=1024x768 tools/probe.sh notice_fit_probe -- --pictures=DIR
##   godot --path . --resolution 1024x768 --script src/dev/notice_fit_probe.gd -- --pictures=DIR
##
## Laid out as a browser lays the studio out at this size (sheet_fit_probe's
## way), the parts panel open beside the model as a tablet opens it. The
## storage warning shown as a Save shows it, then the busy line as a long job
## shows it, then both with Colour the hidden parts' panel open. Each time:
## the column the model is in no wider than the room beside the panels, every
## line of the strip as wide as the strip, and every control of the strip and
## of the busy line inside the window. Dark then light. The column's widest
## child is said, for a failure to name its cause.
## Pictures: DIR/<size>_<step>_<theme>.png.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
## The storage warning's words as a browser says them (StorageKeep.warning).
const WARNING := ("Your models are kept in this browser, and it would not agree to keep them, so it "
	+ "may clear them when it runs short of space. Your account keeps no copy of a model saved while "
	+ "you are signed out. Download your models to keep a copy of your own, or sign in and they are "
	+ "kept with your account too.")

var _main: Node
var _shell: Shell
var _pictures: String = "user://notice_fit"
var _failures: int = 0
var _size: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("notice_fit_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var size: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [size.x, size.y]
	Phone._on = 1
	Phone._wide = float(mini(size.x, size.y)) >= Phone.NARROW
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	ShellPrefs.put("first_build", "skipped")
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	var factor: float = main_script.sized_factor(Room.across(), Room.down(), true,
		ShellPrefs.interface_size(), true)
	root.content_scale_factor = factor
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_start_decided", true)
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	var phone: Variant = _main.get("_phone")
	if phone is Node:
		(phone as Node).set("holds_scale", true)
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	root.content_scale_factor = factor
	await _frames(30)
	_shell = _main.get("_shell")
	print("notice_fit: a %s window laid out as a %s" % [_size, "tablet" if Phone.wide() else "phone"])
	for theme: String in ["dark", "light"]:
		print("\n  in %s" % theme)
		_shell.run("theme_" + theme)
		await _frames(20)
		await _walk(theme)
	_shell.run("theme_dark")
	print("notice_fit: %s" % ("all passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _walk(theme: String) -> void:
	# The warning comes with nothing beside the model, as a Save brings it;
	# the parts panel opens after, as dialogs_flow's next step opens a
	# panel. In that order the lines kept the width the whole strip gave
	# them, and the panel's margin pushed them past the edge.
	var phone: Node = _main.get("_phone") as Node
	var parts: Variant = phone.get("_parts") if phone != null else null
	if parts is Object and bool((parts as Object).call("is_open")):
		phone.call("_chose", "parts")
		await _frames(30)
	var offer: Control = _main.get("_storage_offer")
	(offer.get("_words") as Label).text = WARNING
	offer.visible = true
	await _frames(30)
	await _judge("the storage warning", "warning", theme)
	if Phone.wide() and phone != null:
		phone.call("_chose", "parts")
		await _frames(40)
		await _judge("the parts panel opened after it", "parts", theme)
	var job: Working.Job = Working.begin("Looking at Touch 1024×768 93935 again from every side…", 0, true)
	await job.shown()
	await _frames(30)
	await _judge("the warning and the busy line", "busy", theme)
	if _shell.command("hidden_colours") != null:
		_shell.run("hidden_colours")
		await _frames(40)
		await _judge("with Colour the hidden parts open", "hidden", theme)
		var panel: Variant = _main.get("_hidden_colours")
		if panel is Control:
			(panel as Control).visible = false
		await _frames(20)
	job.end()
	offer.visible = false
	await _frames(20)


func _judge(what: String, step: String, theme: String) -> void:
	var window: Rect2 = root.get_visible_rect()
	var strip: Control = _main.get("_notices")
	var column: Control = strip.get_parent_control()
	var room: float = window.end.x - column.get_global_rect().position.x
	var widest: String = ""
	var most: float = 0.0
	for child: Node in column.get_children():
		var control := child as Control
		if control != null and control.visible and control.get_combined_minimum_size().x > most:
			most = control.get_combined_minimum_size().x
			widest = "%s %s" % [control.get_class(), control.name]
	_check("%s: the model's column %.0f wide in %.0f of room (its widest least: %s, %.0f)" % [what,
		column.size.x, room, widest, most], column.size.x <= room + 0.5)
	var out: Array[String] = []
	var lines: Array[String] = []
	var notes: Control = strip.get_child(0) as Control
	var inner: float = strip.size.x - strip.get_theme_stylebox(&"panel").get_minimum_size().x
	var wide: float = minf(inner, NoticeLines.WIDE)
	for line: Node in notes.get_children():
		var control := line as Control
		if control == null or not control.visible:
			continue
		if absf(control.size.x - wide) > 1.0:
			lines.append("%s %.0f" % [control.name, control.size.x])
	_check("%s: every line of the strip as wide as it (%.0f)%s" % [what, wide,
		"" if lines.is_empty() else ", not " + ", ".join(lines)], lines.is_empty())
	var busy: Control = Working.shown_in
	for holder: Control in [strip, busy]:
		if holder == null or not holder.is_visible_in_tree():
			continue
		for node: Node in holder.find_children("*", "Control", true, false):
			var control: Control = node
			if not control.is_visible_in_tree() or not (control is Button or control is Label):
				continue
			var at: Rect2 = control.get_global_rect()
			if at.size.x > 0.5 and not window.grow(0.5).encloses(at):
				out.append("%s “%s” %.0f to %.0f" % [control.get_class(), (control as Button).text.left(16)
					if control is Button else (control as Label).text.left(16), at.position.x, at.end.x])
	_check("%s: every word and button of the strip and the busy line inside the window (0 to %.0f)%s"
		% [what, window.end.x, "" if out.is_empty() else "; %d past it: %s" % [out.size(),
			"; ".join(out.slice(0, 4))]], out.is_empty())
	# On a tablet, in the model's room beside its panels, not under one: the
	# busy line's words began under the open parts panel, mid-sentence.
	var phone: Node = _main.get("_phone") as Node
	if Phone.wide() and phone != null:
		var free: Rect2 = phone.call("model_room", window)
		var under: Array[String] = []
		for holder: Control in [strip, busy]:
			if holder == null or not holder.is_visible_in_tree():
				continue
			for node: Node in holder.find_children("*", "Control", true, false):
				var control: Control = node
				if not control.is_visible_in_tree() or not (control is Button or control is Label):
					continue
				var at: Rect2 = control.get_global_rect()
				if at.size.x > 0.5 and (at.position.x < free.position.x - 0.5 or at.end.x > free.end.x + 0.5):
					under.append("%s “%s” %.0f to %.0f" % [control.get_class(), (control as Button).text.left(16)
						if control is Button else (control as Label).text.left(16), at.position.x, at.end.x])
		_check("%s: the strip and the busy line in the model's room, %.0f to %.0f%s" % [what,
			free.position.x, free.end.x, "" if under.is_empty() else "; %d not: %s" % [under.size(),
				"; ".join(under.slice(0, 4))]], under.is_empty())
	await _picture("%s_%s_%s" % [_size, step, theme])


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_pictures).path_join("%s.png" % name)
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame
