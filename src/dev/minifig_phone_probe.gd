## The minifigure maker on a phone held upright (polish1, 12-08; dlgold's
## dialogs at 390: the torso slot cut off by its list, the wheel unable to
## bring it into sight, so a torso's search was never reached).
##
##   PROBE_SIZE=390x844 tools/probe.sh minifig_phone_probe -- --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/minifig_phone_probe.gd -- --pictures=DIR
##
## Laid out as a phone's browser lays the studio out (sizes_probe's way), the
## builder is opened as its command opens it, and on its sheet:
## - every slot (Minifig.SLOTS) is a fingertip tall and in reach: inside the
##   window, and inside the list that holds it once that list is scrolled to
##   it, the list itself on the screen and taller than a slot;
## - the figure, Keep and Place in model are inside the window;
## - each slot pressed (torso and legs among them, by a real press at its
##   middle) shows its choices with the search over them, the search inside
##   the window and a fingertip tall, and Back the slots again.
## Pictures: DIR/390x844_minifig_slots.png, _torso.png, _back.png.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
const LEAST := Phone.TARGET - 0.5

var _main: Node
var _shell: Shell
var _figures: MinifigDialog
var _pictures: String = "user://minifig_phone"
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
		print("minifig_phone_probe: needs a window")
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
	print("minifig_phone: a %d x %d window laid out as a %s, %.3f units to the point" % [_size.x, _size.y,
		"tablet" if Phone.wide() else "phone", Phone.per_point(root)])
	_shell.run("minifig")
	await _frames(60)
	_figures = _main.get("_figures_made") as MinifigDialog
	_check("the minifigure builder is open", _figures != null and _figures.is_visible_in_tree())
	if _figures == null or not _figures.is_visible_in_tree():
		_end()
		return
	await _slots_in_reach()
	await _picture("slots")
	for slot: String in Minifig.SLOTS:
		await _slot_opens(slot)
	# And in light, for the look.
	_shell.run("theme_light")
	await _frames(30)
	await _picture("slots_light")
	_shell.run("theme_dark")
	_end()


## Every slot a fingertip tall and reachable in its list, the list on the
## screen; the figure and its answers in the window.
func _slots_in_reach() -> void:
	var window := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var per: float = Phone.per_point(root)
	var scroll: ScrollContainer = _figures._slots_scroll
	var list_rect: Rect2 = _on_screen(scroll)
	var button_tall: float = _on_screen(_figures._slot_buttons[Minifig.SLOTS[0]] as Button).size.y
	print("    the window %s; the slots' list at %s; the sheet's content %s" % [str(window.size),
		str(list_rect), str(_on_screen(_figures))])
	_check("the slots' list is on the screen and taller than a slot (%.0f, a slot %.0f)" % [
		list_rect.size.y, button_tall],
		window.encloses(list_rect.grow(-1.0)) and list_rect.size.y >= button_tall - 0.5)
	var out_of_reach: PackedStringArray = []
	var small: PackedStringArray = []
	for slot: String in Minifig.SLOTS:
		var button: Button = _figures._slot_buttons[slot]
		scroll.ensure_control_visible(button)
		await _frames(2)
		var at: Rect2 = _on_screen(button)
		var seen: Rect2 = _on_screen(scroll)
		if not (window.encloses(at.grow(-1.0)) and seen.encloses(at.grow(-1.0))):
			out_of_reach.append("%s at %s" % [slot, str(at)])
		if at.size.y / per < LEAST:
			small.append("%s %.0f pt" % [slot, at.size.y / per])
	scroll.scroll_vertical = 0
	await _frames(2)
	_check("every slot in reach in its list (%d slots; out of reach: %s)" % [Minifig.SLOTS.size(),
		", ".join(out_of_reach)], out_of_reach.is_empty())
	_check("every slot a fingertip tall (under: %s)" % ", ".join(small), small.is_empty())
	for part: Control in [_figures._frame, _figures._actions]:
		_check("%s inside the window (%s)" % [part.name, str(_on_screen(part))],
			part.is_visible_in_tree() and window.encloses(_on_screen(part).grow(-1.0)))


## [param slot] pressed as a finger presses it: its choices with their
## search in the window, then Back to the slots.
func _slot_opens(slot: String) -> void:
	var window := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var button: Button = _figures._slot_buttons[slot]
	_figures._slots_scroll.ensure_control_visible(button)
	await _frames(3)
	await _tap(_on_screen(button).get_center())
	await _frames(20)
	var search: LineEdit = _figures._search
	var at: Rect2 = _on_screen(search)
	_check("%s pressed: its search in the window and a fingertip tall (%s)" % [slot, str(at)],
		search.is_visible_in_tree() and window.encloses(at.grow(-1.0))
		and at.size.y / Phone.per_point(root) >= LEAST)
	# And its choices to pick from: two rows of them in sight at the least,
	# the first whole on the screen.
	var grid: ScrollContainer = _figures._grid_scroll
	var shown: Rect2 = _on_screen(grid)
	var first: Control = _figures._grid.get_child(0) as Control if _figures._grid.get_child_count() > 0 else null
	var cell: float = _on_screen(first).size.y if first != null else 0.0
	_check("%s pressed: its choices on the screen, two rows in sight (%.0f tall, a choice %.0f)" % [slot,
		shown.size.y, cell], grid.is_visible_in_tree() and first != null and window.encloses(shown.grow(-1.0))
		and shown.size.y >= cell * 2.0 - 1.0 and shown.encloses(_on_screen(first).grow(-1.0)))
	# The line under its colours in plain words: no part's number in it (it
	# read "the 54 colours 76382 (what 973 is printed on) comes in").
	var line: String = _figures._colour_note.text
	var counted: String = RegEx.create_from_string("the \\d+ colours? ").sub(line, "the N colours ", true)
	_check("%s: its colours' line in plain words, no part's number (\"%s\")" % [slot, line],
		not line.is_empty() and RegEx.create_from_string("\\d").search(counted) == null
		and not line.contains("(what"))
	if slot == "torso":
		await _picture("torso")
	var back: Button = _figures._back
	if back == null or not back.is_visible_in_tree():
		_check("%s: Back to the slots" % slot, false)
		return
	await _tap(_on_screen(back).get_center())
	await _frames(20)
	_check("%s: Back shows the slots again" % slot, _figures._slots_scroll.is_visible_in_tree()
		and not _figures._picker.is_visible_in_tree())
	if slot == "torso":
		await _picture("back")


## [param control]'s rect in the window's units: through the layer it is
## drawn on (a dialog's, at the surfaces' scale), as a finger finds it.
func _on_screen(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)


## A finger's press and lift at [param at] (the mouse made a touch), in the
## window's own pixels as the window delivers it.
func _tap(at: Vector2) -> void:
	var pixel: Vector2 = at * (Vector2(root.size) / root.get_visible_rect().size)
	Input.warp_mouse(pixel)
	var move := InputEventMouseMotion.new()
	move.position = pixel
	move.global_position = pixel
	Input.parse_input_event(move)
	await _frames(3)
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = pixel
		press.global_position = pixel
		Input.parse_input_event(press)
		await _frames(3)


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_pictures).path_join(
		"%dx%d_minifig_%s.png" % [_size.x, _size.y, name])
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _end() -> void:
	print("minifig_phone: %s" % ("all passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame
