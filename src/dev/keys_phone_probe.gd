## The keys sheet on a phone held upright (polish1, 12-08; the lead's look at
## 390: each meaning squeezed into a 140-point column beside a wide, mostly
## empty column of keys, "select; with a part in hand, put it down" over
## seven or eight lines, the mouse pictures floating mid-block).
##
##   PROBE_SIZE=390x844 tools/probe.sh keys_phone_probe -- --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/keys_phone_probe.gd -- --pictures=DIR
##
## Laid out as a phone's browser lays the studio out (sizes_probe's way), the
## keys sheet opened as its command opens it:
## - every row is two lines: its keys and pointer on one line from the left,
##   what it does under them across the row's whole width (none left as a
##   keys column beside its words);
## - no row's words run past three lines;
## - rows are spaced on the grid's row gap.
## Pictures: DIR/390x844_keys_dark.png and _light.png.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
## The most lines a row's words may take across a phone's width.
const MOST_LINES := 3

var _main: Node
var _shell: Shell
var _pictures: String = "user://keys_phone"
var _failures: int = 0
var _size: Vector2i


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("keys_phone_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_size = DisplayServer.window_get_size()
	# As a phone's browser lays it out (sizes_probe).
	Phone._on = 1
	Phone._wide = float(mini(_size.x, _size.y)) >= Phone.NARROW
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
	print("keys_phone: a %d x %d window laid out as a %s" % [_size.x, _size.y,
		"tablet" if Phone.wide() else "phone"])
	for theme: String in ["dark", "light"]:
		_shell.run("theme_" + theme)
		await _frames(20)
		_shell.run("keys")
		await _frames(40)
		await _read(theme)
		await _picture("keys_" + theme)
		var sheet: Control = _main.get("_controls") as Control
		if sheet != null:
			sheet.visible = false
		await _frames(20)
	_shell.run("theme_dark")
	print("keys_phone: %s" % ("all passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## The sheet's rows read: stacked, their words across the width, few lines.
func _read(theme: String) -> void:
	var sheet: Control = _main.get("_controls") as Control
	_check("%s: the keys sheet is open" % theme, sheet != null and sheet.is_visible_in_tree())
	if sheet == null or not sheet.is_visible_in_tree():
		return
	var list: Control = sheet.get("_rows") as Control
	var side_by_side: int = 0
	var stacked: Array[Control] = []
	for row: Node in list.find_children("*", "BoxContainer", true, false):
		if row is HBoxContainer and row.get_child_count() == 3 and row.get_child(2) is Label \
				and row.get_child(1) is CenterContainer:
			side_by_side += 1
		elif row is VBoxContainer and row.get_child_count() == 2 and row.get_child(1) is Label \
				and row.get_child(0) is HBoxContainer and row.get_child(0).get_child_count() == 2 \
				and row.get_child(0).get_child(1) is CenterContainer:
			stacked.append(row as Control)
	_check("%s: every row two lines, its keys over its words (%d stacked, %d side by side)" % [theme,
		stacked.size(), side_by_side], side_by_side == 0 and stacked.size() >= 20)
	var narrow: PackedStringArray = []
	var long: PackedStringArray = []
	var off_left: PackedStringArray = []
	for row: Control in stacked:
		var words: Label = row.get_child(1) as Label
		var keys: Control = row.get_child(0).get_child(0) as Control
		if words.size.x < row.size.x - 1.0 or row.size.x < list.size.x * 0.9:
			narrow.append("\"%s\" %.0f of %.0f" % [words.text.left(30), words.size.x, row.size.x])
		if words.get_line_count() > MOST_LINES:
			long.append("\"%s\" %d lines" % [words.text.left(30), words.get_line_count()])
		if keys.position.x > 1.0:
			off_left.append(words.text.left(30))
	_check("%s: each row's words across its whole width (narrower: %s)" % [theme, ", ".join(narrow)],
		narrow.is_empty())
	_check("%s: no row's words over %d lines (longer: %s)" % [theme, MOST_LINES, ", ".join(long)],
		long.is_empty())
	_check("%s: each row's keys from its left (not: %s)" % [theme, ", ".join(off_left)], off_left.is_empty())
	var gap: int = (stacked[0].get_parent() as BoxContainer).get_theme_constant(&"separation") \
		if not stacked.is_empty() else -1
	_check("%s: rows %d apart, on the grid" % [theme, gap], gap > 0 and gap % 4 == 0)


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_pictures).path_join(
		"%dx%d_%s.png" % [_size.x, _size.y, name])
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame
