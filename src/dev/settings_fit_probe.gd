## Is every page of Settings as narrow as a phone's sheet at Interface size
## 150%, in English and in German? (stickerai, 12-22: stale4's field_drag
## pictured Settings › AI on a 390 x 844 phone at 150% laid wider than the
## window, its title, rows and Show cut on both sides, and a tap on its key
## field typed nothing in.)
##
##   tools/probe.sh settings_fit_probe -- --pictures=DIR
##   PROBE_SIZE=844x390 tools/probe.sh settings_fit_probe -- --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/settings_fit_probe.gd -- --pictures=DIR
##
## Laid out as a phone's browser lays the studio out (sheet_fit_probe's
## way). Settings opened by its command; Interface size and Language chosen
## on its Appearance and General pages as a person chooses them (the list's
## item_selected); then, in each language, Settings' list, each of its
## sections, and the AI page (Assistant › AI) with Claude and with "Another
## AI, on your own API key" chosen: on each, once settled, every control drawn
## in the sheet stands inside the sheet's face, edge to edge, and the face
## inside the window. Pictures: DIR/<lang>_<page>.png.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
const SIZE := 1.5

var _main: Node
var _shell: Shell
var _pictures: String = "user://settings_fit"
var _failures: int = 0
var _passes: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if ok:
		_passes += 1
	else:
		_failures += 1


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("settings_fit_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var size: Vector2i = DisplayServer.window_get_size()
	# As a phone's browser lays it out (sheet_fit_probe, sizes_probe).
	Phone._on = 1
	Phone._wide = float(mini(size.x, size.y)) >= Phone.NARROW
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	ShellPrefs.put("first_build", "skipped")
	# The assistant shown, so Settings has its Assistant page's AI row.
	ShellPrefs.choose_assistant("on")
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
		ShellPrefs.interface_size(), true)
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
	_shell = _main.get("_shell")
	print("settings_fit: a %d x %d window laid out as a %s" % [size.x, size.y,
		"tablet" if Phone.wide() else "phone"])

	_shell.run("settings")
	await _frames(60)
	var dialog: Node = _main.get("_controls")
	_check("Settings opens in a sheet", _sheet() != null and dialog != null)
	if dialog == null:
		quit(1)
		return
	# Interface size 150%, chosen on Appearance as a person chooses it.
	dialog.call("_show_section", "look")
	await _frames(20)
	var sizes: OptionButton = dialog.get("interface_choice")
	var at: int = ShellPrefs.INTERFACE_SIZES.find(SIZE)
	sizes.select(at)
	sizes.item_selected.emit(at)
	await _frames(60)
	_check("Interface size is %d%% (the window %s units)" % [roundi(ShellPrefs.interface_size() * 100.0),
		str(root.get_visible_rect().size)], is_equal_approx(ShellPrefs.interface_size(), SIZE))

	for lang: String in ["en", "de"]:
		print("\n  -- %s at %d%%" % [lang, roundi(SIZE * 100.0)])
		dialog.call("_show_section", "general")
		await _frames(20)
		var languages: OptionButton = dialog.get("language_choice")
		var index: int = Language.codes().find(lang)
		if languages.selected != index:
			languages.select(index)
			languages.item_selected.emit(index)
			await _frames(60)
		# Settings again, as the language's change may have drawn it anew.
		if _sheet() == null:
			_shell.run("settings")
			await _frames(60)
		_check("%s: the language is %s" % [lang, Language.current()], Language.current() == lang)
		# The list, on a phone held upright the list alone.
		dialog.call("_show_section", "")
		await _frames(40)
		await _inside("%s: Settings' list" % lang, "%s_list" % lang)
		for section: Array in dialog.get("SECTIONS"):
			dialog.call("_show_section", str(section[0]))
			await _frames(40)
			await _inside("%s: Settings › %s" % [lang, section[1]], "%s_%s" % [lang, section[0]])
		# Assistant › AI, Claude chosen, then another AI on a key of one's own,
		# as its row is tapped.
		dialog.call("_show_section", "assistant")
		await _frames(20)
		dialog.call("_show_ai", true)
		await _frames(40)
		var ai: AiSettings = dialog.get("ai")
		ai.who_claude.button_pressed = true
		await _frames(40)
		await _inside("%s: Settings › AI, Claude" % lang, "%s_ai_claude" % lang)
		ai.who_key.button_pressed = true
		await _frames(60)
		await _inside("%s: Settings › AI, another AI on your own key" % lang, "%s_ai_own_key" % lang)
		ai.who_claude.button_pressed = true
		await _frames(10)
		dialog.call("_show_ai", false)
		await _frames(20)

	print("settings_fit: %d ok, %d FAIL: %s" % [_passes, _failures,
		"all passed" if _failures == 0 else "%d FAILED" % _failures])
	quit(1 if _failures > 0 else 0)


## The phone's sheet that is up, or null.
func _sheet() -> BwSheet:
	for dialog: BwDialog in BwDialog.open_now():
		if dialog is BwSheet and dialog.is_shown():
			return dialog as BwSheet
	return null


## Every control drawn in the sheet up now inside its face, and the face
## inside the window, pictured (sheet_fit_probe's measure).
func _inside(what: String, picture: String) -> void:
	var sheet: BwSheet = _sheet()
	if sheet == null:
		_check("%s is in a sheet" % what, false)
		return
	var face: Control = sheet.get_node(^"%Panel")
	# How wide what it holds asks to be, beside the room the sheet has for
	# it, in the sheet's own units: the cause when it stands past the window.
	print("    %s: what the sheet holds asks %.0f across, the sheet has %.0f" % [what,
		sheet.body().get_combined_minimum_size().x, sheet.body_across()])
	var window: Rect2 = root.get_visible_rect().grow(0.5)
	var bounds: Rect2 = face.get_global_rect().grow(0.5)
	var out: Array[String] = []
	var walk: Array[Node] = [sheet.body()]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		var scroll := node as ScrollContainer
		if scroll != null and scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			continue
		for child: Node in node.get_children():
			if not child is Viewport:
				walk.append(child)
		var control := node as Control
		if control == null or not control.is_visible_in_tree() or control.size.x < 1.0:
			continue
		var rect: Rect2 = control.get_global_rect()
		var up: Node = control.get_parent()
		while rect.has_area() and up != null and up != sheet:
			if up is Control and (up as Control).clip_contents:
				rect = rect.intersection((up as Control).get_global_rect())
			up = up.get_parent()
		if not rect.has_area():
			continue
		if rect.position.x < bounds.position.x or rect.end.x > bounds.end.x:
			out.append("%s%s %.0f to %.0f (least %.0f)" % [control.get_class(),
				" “%s”" % (control as Button).text.left(18) if control is Button
				else " “%s”" % (control as Label).text.left(18) if control is Label else "",
				rect.position.x, rect.end.x, control.get_combined_minimum_size().x])
	# The face as the window has it: the sheet's layer is drawn by the point.
	var drawn: Rect2 = face.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, face.size)
	_check("%s: the sheet inside the window (%.0f to %.0f of %.0f)" % [what, drawn.position.x,
		drawn.end.x, window.size.x - 1.0], window.encloses(drawn))
	_check("%s: everything inside its sheet, %.0f to %.0f%s" % [what, bounds.position.x + 0.5,
		bounds.end.x - 0.5, "" if out.is_empty() else "; %d past it: %s" % [out.size(),
		"; ".join(out.slice(0, 8))]], out.is_empty())
	await _picture(picture)


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_pictures).path_join("%s.png" % name)
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame
