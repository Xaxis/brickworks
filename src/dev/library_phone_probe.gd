## The Library on a phone, held in its sheet, as a person uses it with a
## finger and the screen's keyboard (phone390, 12-09: dialogs_flow at 390 had
## the trademark line under the keyboard and the first set's Open under the
## covers' list's foot, a list 117 points tall on an 844 phone).
##
##   tools/probe.sh library_phone_probe -- --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/library_phone_probe.gd -- --pictures=DIR
##
## Laid out as a phone's browser lays the studio out (sheet_fit_probe's way),
## with the stand-in store of eight sets (tools/web/serve.py --library
## tests/fixtures/library, as library_search_probe has it, on port 15491).
## In dark and then in light:
##
##   1. Opened, in a sheet: the search under the shelves' chips, and every
##      control drawn in the sheet inside its face and on the screen.
##   2. The first set's Open brought into sight by the scroll it is in, and
##      then wholly in the sheet and on the screen.
##   3. The search typed in with the keyboard up (a third of the screen and
##      more, as the flow's): every word and control drawn in the sheet above
##      the keyboard, the field among them, and "106" finds the UNICEF Van,
##      whose cover stands whole under the search, above the keys.
##   4. The keyboard put away: the van's Open in sight without a scroll.
##
## Pictures: DIR/library_<theme>_open.png, _typing.png, _found.png.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
const PORT := 15491
## The keyboard, in points: four tenths of an 844 phone, as dialogs_flow's.
const KEYBOARD := 338.0

var _main: Node
var _shell: Shell
var _dialog: LibraryDialog
var _server: int = 0
var _pictures: String = "user://library_phone"
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("library_phone_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	var fixture: String = ProjectSettings.globalize_path("res://tests/fixtures/library")
	_server = OS.create_process("python3", [ProjectSettings.globalize_path("res://tools/web/serve.py"),
		fixture, str(PORT), "--library", fixture, "--omr",
		ProjectSettings.globalize_path("res://vendor/omr/files")])
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % PORT)
	await create_timer(1.5).timeout
	var size: Vector2i = DisplayServer.window_get_size()
	# As a phone's browser lays it out (sheet_fit_probe).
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
	_dialog = _shell.library_dialog
	print("library_phone: a %d x %d window laid out as a %s" % [size.x, size.y,
		"tablet" if Phone.wide() else "phone"])
	# A theme as long as the real library's longest, before the themes are
	# read: the eight sets' short ones put Any theme and Any year on one row,
	# where the 1,575 give Any theme a row of its own, and the sheet above
	# the keyboard was the web's only with it (morefix's dialogs_390).
	var books: ModelLibrary = _main.get("_model_library")
	var every: Array = await books.models()
	every.append(ModelLibrary._entry({"id": "omr-99990-1", "set": "99990-1", "name": "Probe Long Theme",
		"theme": "Building Set with People > Probe", "year": 2007, "parts": 300,
		"file": "library/omr/99990-1.mpd", "cover": "", "author": "Probe", "licence": "CCAL 2.0"}))
	for theme: String in ["dark", "light"]:
		print("\n  in %s" % theme)
		_shell.run("theme_" + theme)
		await _frames(20)
		await _walk(theme)
	_shell.run("theme_dark")
	if _server > 0:
		OS.kill(_server)
	print("library_phone: %s" % ("all passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _walk(theme: String) -> void:
	var field: LineEdit = _dialog.get("_search")
	field.text = ""
	_dialog.open("sets")
	await _until(func() -> bool: return int(_dialog.last.get("total", 0)) >= 8, 30.0)
	await _until(func() -> bool: return _covers() >= 1, 20.0)
	await _frames(30)
	var sheet: BwSheet = _sheet()
	if not _check("the Library opens in a sheet", sheet != null):
		return
	var chips: Control = _dialog.controls_by_name().get("library_tab_sets")
	_check("the search under the shelves' chips: its top %.0f, their foot %.0f" % [
		field.get_global_rect().position.y, chips.get_global_rect().end.y],
		field.get_global_rect().position.y >= chips.get_global_rect().end.y - 0.5)
	var any_theme: Control = _dialog.controls_by_name().get("library_theme")
	# Opened again, it is where it was left, scrolled to what was found: back
	# to its top, as a finger draws it down, for the same pictures each time.
	var top: ScrollContainer = _scroll_of(any_theme) if any_theme != null else null
	if theme != "dark" and top != null:
		top.scroll_vertical = 0
		await _frames(10)
	_drawn_inside("opened", sheet, _screen())
	var theme_seen: Rect2 = _seen(any_theme) if any_theme != null else Rect2()
	_check("opened, the filters in sight, not scrolled away: Any theme %s" % _r(theme_seen),
		any_theme != null and theme_seen.size.is_equal_approx(any_theme.get_global_rect().size))
	await _picture("library_%s_open" % theme)

	# The first set's Open, scrolled to as a finger scrolls to it.
	var open: Button = _dialog.controls_by_name().get("library_open_first")
	if _check("the first set has an Open", open != null):
		var scroll: ScrollContainer = _scroll_of(open)
		if scroll != null:
			scroll.ensure_control_visible(open)
		await _frames(10)
		var seen: Rect2 = _seen(open)
		_check("its Open brought into sight, whole: %s of %s" % [_r(seen), _r(open.get_global_rect())],
			seen.size.is_equal_approx(open.get_global_rect().size)
			and _screen().grow(0.5).encloses(seen))

	# Typed in with the keyboard up.
	var sizing: TouchSizing = root.get_tree().get_first_node_in_group(TouchSizing.SELF) as TouchSizing
	field.grab_focus()
	await _frames(2)
	sizing.keyboard_is(KEYBOARD)
	await _frames(10)
	var asked: int = int(_dialog.get("_asked"))
	field.text = "106"
	field.text_changed.emit("106")
	await _until(func() -> bool: return (int(_dialog.last.get("asked", 0)) > asked
		and _dialog.get("_answered") == _dialog.get("_asked")
		and _dialog.last.get("shown") == ["omr-106-1"]), 15.0)
	await _until(func() -> bool: return _covers() >= 1, 10.0)
	await _frames(30)
	var keys: float = KEYBOARD * Phone.per_point(root) / maxf(BwTheme.surface_scale_now(), 0.01)
	var above := Rect2(_screen().position, Vector2(_screen().size.x, _screen().size.y - keys))
	_check("\"106\" found the van: %s" % str(_dialog.last.get("shown")),
		_dialog.last.get("shown") == ["omr-106-1"])
	_check("the field typed in above the keyboard: its foot %.0f, the keys' top %.0f" % [
		field.get_global_rect().end.y, above.end.y], field.get_global_rect().end.y <= above.end.y + 0.5)
	_drawn_inside("typing, the keyboard up", sheet, above)
	var cover: Control = _first_cover()
	var shown: Rect2 = _seen(cover) if cover != null else Rect2()
	_check("the van's cover whole under the search, above the keys: %s of %s" % [_r(shown),
		_r(cover.get_global_rect()) if cover != null else "none"],
		cover != null and shown.size.is_equal_approx(cover.get_global_rect().size)
		and above.grow(0.5).encloses(shown) and shown.position.y >= field.get_global_rect().end.y)
	await _picture("library_%s_typing" % theme)

	# The keyboard put away: Open where a finger reaches it.
	field.release_focus()
	sizing.keyboard_is(0.0)
	await _frames(30)
	open = _dialog.controls_by_name().get("library_open_first")
	var at: Rect2 = _seen(open) if open != null else Rect2()
	_check("the keyboard away, the van's Open in sight, whole: %s of %s" % [_r(at),
		_r(open.get_global_rect()) if open != null else "none"],
		open != null and at.size.is_equal_approx(open.get_global_rect().size)
		and _screen().grow(0.5).encloses(at))
	_drawn_inside("found", sheet, _screen())
	await _picture("library_%s_found" % theme)
	_dialog.close()
	await _frames(20)


## Every control drawn in the sheet, as its scrolls show it, inside the
## sheet's face and inside [param room] (the screen, or above the keys).
func _drawn_inside(what: String, sheet: BwSheet, room: Rect2) -> void:
	var face: Rect2 = (sheet.get_node(^"%Panel") as Control).get_global_rect().intersection(room).grow(0.5)
	var out: Array[String] = []
	var counted: int = 0
	var walk: Array[Node] = [sheet.body()]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		for child: Node in node.get_children():
			if not child is Viewport:
				walk.append(child)
		var control := node as Control
		if control == null or not control.is_visible_in_tree() or control.size.x < 1.0:
			continue
		if not (control is Label or control is BaseButton or control is LineEdit):
			continue
		var at: Rect2 = _seen(control)
		if not at.has_area():
			continue
		counted += 1
		if not face.encloses(at):
			out.append("%s “%s” %s" % [control.get_class(), (control as Label).text.left(18)
				if control is Label else (control as Button).text.left(18) if control is Button
				else (control as LineEdit).placeholder_text.left(18) if control is LineEdit else "", _r(at)])
	_check("%s: %d drawn, every one inside %s%s" % [what, counted, _r(face.grow(-0.5)),
		"" if out.is_empty() else "; %d not: %s" % [out.size(), "; ".join(out.slice(0, 4))]],
		out.is_empty() and counted > 0)


## What of [param control] shows: its rect cut by everything clipping it.
func _seen(control: Control) -> Rect2:
	var at: Rect2 = control.get_global_rect()
	var up: Node = control.get_parent()
	while at.has_area() and up != null:
		if up is Control and ((up as Control).clip_contents or up is ScrollContainer):
			at = at.intersection((up as Control).get_global_rect())
		up = up.get_parent()
	return at


func _scroll_of(control: Control) -> ScrollContainer:
	var up: Node = control.get_parent()
	var found: ScrollContainer = null
	while up != null:
		var scroll := up as ScrollContainer
		if scroll != null and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			found = scroll
			break
		up = up.get_parent()
	return found


func _first_cover() -> Control:
	var grid: GridContainer = _dialog.get("_grid")
	if grid == null or grid.get_child_count() == 0:
		return null
	return grid.get_child(0).find_child("cover", true, false) as Control


func _covers() -> int:
	var count: int = 0
	for card: Node in (_dialog.get("_grid") as GridContainer).get_children():
		var rect: TextureRect = card.find_child("cover", true, false) as TextureRect
		if rect != null and rect.texture != null:
			count += 1
	return count


## The screen in the units the sheet is laid out in (BwDialog.room_size):
## its layer is drawn at the surfaces' scale, and its controls' rects are in
## that layer.
func _screen() -> Rect2:
	var sheet: BwSheet = _sheet()
	return Rect2(Vector2.ZERO, sheet.room_size() if sheet != null
		else root.get_visible_rect().size / maxf(BwTheme.surface_scale_now(), 0.01))


func _sheet() -> BwSheet:
	for dialog: BwDialog in BwDialog.open_now():
		if dialog is BwSheet and dialog.is_shown():
			return dialog as BwSheet
	return null


static func _r(rect: Rect2) -> String:
	return "%.0f,%.0f %.0fx%.0f" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


func _until(test: Callable, seconds: float) -> bool:
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < seconds * 1000.0:
		if test.call():
			return true
		await process_frame
	return test.call()


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_pictures).path_join("%s.png" % name)
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame
