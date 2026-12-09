## Menus placed by the panel they draw, not by their window (loose410, after
## polish5).
##
##   godot --path . --resolution 1280x800 --script src/dev/menuface_probe.gd -- --pictures=DIR
##   tools/probe.sh menuface_probe --pictures=@out
##   tools/probe.sh menuface_phone_probe --pictures=@out     (390 x 844, a phone's layout)
##
## The engine shows a menu whose panel casts a shadow (the Menu role's e3: 28
## round, 14 down) in a window grown by the shadow and moved up and left by
## it, its face where it was asked to be. What placed or kept a menu inside
## by that window put the face 28 right of and 14 below what opened it, and
## a shadow's width in from the window's edge: the app's menu under the mark
## at a desk, and on a phone every menu TouchSizing lays out.
##
## Dark, then light, each menu opened as the app opens it, its face read off
## the panel it draws (the window's rect less the panel's place in it):
##   app menu    under the mark (at a desk the mark's MenuButton, on a phone
##               PhoneShell's opener): its face's top-left at the opener's
##               bottom-left (its right edge at the opener's right where the
##               opener is at the bar's right), whole in the window.
##   File        (a desk) under its title on the bar, the same.
##   Snap        (a desk) the tool bar's Snap picker's choices, 4 under it, the same.
##   at a point  each where TouchSizing.beside puts a menu of its face's
##               size: its corner at the point where there is room, turned
##               back where there is none, slid in to the window's edge where
##               neither side has room, never over the point, whole in the
##               window. At a desk a right click on empty space in the
##               middle, by the right edge, the foot and the left edge; on a
##               phone (where a hold on the model opens a sheet) File's Open
##               by a pointer at the same four, and held open by a finger by
##               the screen's left edge and by its foot: half a fingertip
##               above the finger.
##   rows        (the lead's second look) on a phone the app's menu and Open
##               show no keys, each row a fingertip tall and each line between
##               groups only the desktop's room round it (a line had a
##               fingertip's empty row); at a desk Tools' Settings… shows
##               Ctrl+, (it showed a lone ","), and Ctrl+, opens Settings.
## --pictures=DIR keeps each, <what>_<theme>.png (not --out, the app's export).
extends SceneTree

## Laid out for a finger, at a browser's scale (menuface_phone_probe).
var phone: bool = false

var _failures: int = 0
var _main: Node
var _shell: Shell
var _phone: PhoneShell
var _pictures: String = ""
var _theme: String = "dark"

## How near a face's edge is to where it belongs, in units.
const NEAR := 1.5


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no window — this probe needs one")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg == "--phone":
			phone = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	ShellPrefs.kept_by_a_check = true
	if phone:
		var window: Vector2i = DisplayServer.window_get_size()
		Phone._on = 1
		Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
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
	(_main.get("_store") as ModelStore).keeps = false
	await SignInHelper.put_away_first_screen(_main)
	_shell = _main.get("_shell")
	_phone = _main.get("_phone") as PhoneShell
	if phone:
		if not _check("a phone's layout (PhoneShell)", _phone != null):
			_finish()
			return
		_phone.holds_scale = true
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, 1.0, true)
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	print("menuface: a %d x %d window, %s" % [size.x, size.y, "a phone's layout" if phone else "a desk's"])
	for dark: bool in [true, false]:
		_theme = "dark" if dark else "light"
		BwTheme.set_dark(self, dark)
		await _settle()
		print("\n%s" % _theme)
		await _app_menu()
		if not phone:
			await _bar_menu("File")
			await _bar_menu("Tools")
			await _tool_menu()
		await _right_clicks()
		if phone:
			await _finger()
	BwTheme.set_dark(self, true)
	if not phone:
		await _settings_key()
	_finish()


## Ctrl+, opens Settings, the key its row shows.
func _settings_key() -> void:
	var controls: Control = _main.get("_controls")
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_COMMA
		event.physical_keycode = KEY_COMMA
		event.ctrl_pressed = true
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _settle()
	controls = _main.get("_controls")
	_check("Ctrl+, opens Settings (%s)" % (controls.name if controls != null else "none"),
		controls != null and controls.is_visible_in_tree())


# -- the cases -------------------------------------------------------------------------------------


func _app_menu() -> void:
	var menu: PopupMenu
	var opener: Control
	var by_right: bool = false
	if phone:
		var bar: ModelBar = _main.get("_bar")
		menu = bar.mark.get_popup()
		var own_menu: Control = _phone.get("_menu")
		opener = own_menu if own_menu != null else _phone.get("_mark")
		by_right = opener == own_menu
		_phone.call("_open_app_menu")
	else:
		var mark: MenuButton = (_main.get("_bar") as ModelBar).mark
		menu = mark.get_popup()
		opener = mark
		mark.show_popup()
	await _dropped("app menu", menu, opener, by_right, 0.0)


func _bar_menu(title: String) -> void:
	var button: MenuButton = _shell.menu(title)
	if not _check("%s on the bar" % title, button != null and button.is_visible_in_tree()):
		return
	button.show_popup()
	await _dropped(title, button.get_popup(), button, false, 0.0)


## A desk's tool bar, a panel of the studio frame: Snap's choices dropped 4
## under its picker (ToolBar.open_picker).
func _tool_menu() -> void:
	var frame: Node = _main.get("_frame")
	var bar: Node = frame.get("tool_bar") if frame != null else null
	var picker: Control = bar.get("snap_picker") if bar != null else null
	if not _check("the tool bar's Snap picker", picker != null and picker.is_visible_in_tree()):
		return
	bar.call("open_picker", "snap")
	await _dropped("Snap picker", bar.get("_menu") as PopupMenu, picker, false, 4.0)


## A menu opened at a point, as the app opens one (TouchSizing.popup_beside:
## a right click on the model, File's Open, the model tree's row by a
## finger): its face where TouchSizing.beside puts a menu of the face's size
## beside the point, its corner there where there is room, turned back where
## there is none, slid in to the window's edge where neither side has room,
## half a fingertip above a finger; never over the point, whole in the
## window. By its window it stood 28 right of and 14 below that place, and
## a shadow's height short of the screen's foot.
func _beside_case(what: String, at: Vector2, by_finger: bool, open: Callable) -> void:
	var menu: PopupMenu = open.call()
	if not _check("%s: a menu opened" % what, menu != null):
		return
	await _settled(menu)
	var face: Rect2 = _face(menu)
	var room: Rect2 = root.get_visible_rect()
	var k: float = Phone.per_point(root)
	var want: Rect2 = TouchSizing.beside(face.size, at, by_finger, room, k)
	var off: Vector2 = face.position - want.position
	_check("%s at %s: its face %s, where a menu its size goes beside the point %s (%+.0f, %+.0f), not over it %s, whole in the window %s (its window %s)" % [
		what, _point(at), _words(face), _words(want), off.x, off.y, not face.grow(-1.0).has_point(at),
		_inside(face), _words(_window(menu))], menu.visible and absf(off.x) <= NEAR and absf(off.y) <= NEAR
		and not face.grow(-1.0).has_point(at) and _inside(face))
	if phone and what.ends_with("middle"):
		_rows_look(what, menu)
	await _picture(what.replace(" ", "_").replace("'", ""))
	menu.hide()
	await _frames(6)


func _right_clicks() -> void:
	var room: Rect2 = root.get_visible_rect()
	var spots: Dictionary = {
		"middle": room.position + room.size * Vector2(0.45, 0.45),
		"right edge": Vector2(room.end.x - 24.0, room.position.y + room.size.y * 0.4),
		"foot": Vector2(room.position.x + room.size.x * 0.3, room.end.y - 12.0),
		"left edge": Vector2(room.position.x + 12.0, room.position.y + room.size.y * 0.3),
	}
	if not phone:
		# The menu on empty space round the model, as a right click there opens it.
		for spot: String in spots:
			var at: Vector2 = spots[spot]
			await _beside_case("right click at the " + spot, at, false, func() -> PopupMenu:
				_shell.open_context(at, "empty")
				return _context())
		return
	# On a phone a hold on the model opens a sheet: the menus placed beside a
	# point are File's Open (by the pointer) and the model tree's row (by a
	# finger), three rows here, as phonefix_probe fills Open.
	var saves: PopupMenu = (_main.get("_bar") as ModelBar).get("_saves") as PopupMenu
	if not _check("File's Open menu", saves != null):
		return
	saves.clear()
	saves.add_item("From a file…", 9001)
	saves.add_separator()
	saves.add_item("Car — 61 bricks, yesterday", 1)
	saves.add_item("Lighthouse — 212 bricks, today", 2)
	for spot: String in spots:
		var at: Vector2 = spots[spot]
		await _beside_case("Open by a pointer at the " + spot, at, false, func() -> PopupMenu:
			TouchSizing.popup_beside(saves, at, false)
			return saves)


func _finger() -> void:
	var saves: PopupMenu = (_main.get("_bar") as ModelBar).get("_saves") as PopupMenu
	if saves == null:
		return
	var room: Rect2 = root.get_visible_rect()
	for spot: String in ["left edge", "foot"]:
		var at: Vector2 = Vector2(room.position.x + 12.0, room.position.y + room.size.y * 0.6) \
			if spot == "left edge" else Vector2(room.position.x + room.size.x * 0.5, room.end.y - 30.0)
		await _beside_case("a finger's hold by the " + spot, at, true, func() -> PopupMenu:
			TouchSizing.popup_beside(saves, at, true)
			return saves)


func _context() -> PopupMenu:
	var made: Dictionary = _shell.get("_contexts")
	return made.get("empty") as PopupMenu


## [param menu] dropped from [param opener]: its face's top-left at the
## opener's bottom-left (its right edge at the opener's right [param
## by_right]), [param gap] under it, whole in the window.
func _dropped(what: String, menu: PopupMenu, opener: Control, by_right: bool, gap: float) -> void:
	await _settled(menu)
	var face: Rect2 = _face(menu)
	var at: Rect2 = opener.get_global_rect()
	var dx: float = (face.end.x - at.end.x) if by_right else (face.position.x - at.position.x)
	var dy: float = face.position.y - (at.end.y + gap)
	_check("%s: its face %s under its opener %s: %s edges %+.0f apart, %+.0f under its foot, whole in the window %s (its window %s)" % [
		what, _words(face), _words(at), "right" if by_right else "left", dx, dy, _inside(face),
		_words(_window(menu))], menu.visible and absf(dx) <= NEAR and absf(dy) <= NEAR and _inside(face))
	_rows_look(what, menu)
	await _picture(what.replace(" ", "_"))
	menu.hide()
	await _frames(6)


## [param menu]'s rows as the lead looked at them (loose410's second round):
## on a phone no keys shown (there is no keyboard to press them on), each
## row a fingertip tall and a line between groups a thin line with the
## desktop's room round it, not a fingertip's empty row; at a desk Settings…
## shows Ctrl+, (Cmd+, on a Mac), never a lone comma.
func _rows_look(what: String, menu: PopupMenu) -> void:
	var keyed: Array[String] = []
	var settings: int = -1
	var lines: int = 0
	for n: int in menu.item_count:
		if menu.is_item_separator(n):
			lines += 1
			continue
		var text: String = menu.get_item_text(n)
		if text.begins_with("Settings"):
			settings = n
		if menu.get_item_accelerator(n) != 0 or text.contains(Shell.KEY_AFTER):
			keyed.append(text.strip_edges())
	if phone:
		_check("%s: no keys shown on a phone (%s)" % [what, ", ".join(keyed)], keyed.is_empty())
		var k: float = Phone.per_point(root)
		var gap: int = menu.get_theme_constant("v_separation")
		var font: Font = menu.get_theme_font("font")
		var row: float = floorf(font.get_height(menu.get_theme_font_size("font_size"))) + gap \
			if font != null else 0.0
		var desk: float = float(BwTheme.theme(BwTheme.dark, false).get_constant(&"v_separation", &"PopupMenu"))
		_check("%s: each row %.0f units tall (a fingertip is %.0f), each of its %d lines between groups %d (the desktop's %.0f round it, in points %.0f)" % [
			what, row, Phone.TARGET * k, lines, gap, desk, ceilf(desk * k)],
			row >= Phone.TARGET * k - 0.5 and gap <= ceili(desk * k))
		# The line in the theme of the moment: one kept from the dark theme,
		# a faint white, was not seen on the light theme's white menu.
		var drawn := menu.get_theme_stylebox(&"separator") as StyleBoxLine
		var own := BwTheme.theme(BwTheme.dark, false).get_stylebox(&"separator", &"PopupMenu") as StyleBoxLine
		_check("%s: its lines %s, the %s theme's %s, %d units thick (a pixel is %.1f)" % [what,
			drawn.color.to_html() if drawn != null else "none", _theme, own.color.to_html() if own != null else "none",
			drawn.thickness if drawn != null else 0, k], drawn != null and own != null
			and drawn.color.is_equal_approx(own.color) and drawn.thickness >= k - 0.5)
	elif settings != -1:
		var accel: int = menu.get_item_accelerator(settings)
		_check("%s: Settings… shows %s, its key with Ctrl (%d)" % [what, Shell.key_text(accel & ~KEY_CODE_MASK | KEY_COMMA), accel],
			accel & KEY_MASK_CMD_OR_CTRL != 0 and accel & KEY_CODE_MASK != 0)


# -- reading a menu --------------------------------------------------------------------------------


## [param menu]'s face, what a person sees of it, in the app's window: the
## panel it draws its rows on, read off the panel itself (as subexport_probe
## reads it), so the old code is read the same way as the new.
static func _face(menu: Popup) -> Rect2:
	var window: Rect2 = _window(menu)
	if menu == null:
		return window
	for child: Node in menu.get_children(true):
		var panel := child as Control
		if panel != null and panel.visible and (panel is PanelContainer or panel is Panel):
			var drawn: Rect2 = panel.get_rect()
			var k: float = menu.content_scale_factor
			return Rect2(window.position + drawn.position * k, drawn.size * k)
	return window


static func _window(menu: Window) -> Rect2:
	return Rect2(Vector2(menu.position), Vector2(menu.size)) if menu != null else Rect2()


func _inside(face: Rect2) -> bool:
	return face.has_area() and root.get_visible_rect().grow(0.5).encloses(face)


## Once [param menu] has stayed put for 8 frames: a layout for a finger
## sizes and places it again after it shows.
func _settled(menu: Window) -> void:
	if menu == null:
		return
	var last: Rect2 = _window(menu)
	var held: int = 0
	for _n: int in 120:
		await process_frame
		var now: Rect2 = _window(menu)
		held = held + 1 if now == last else 0
		last = now
		if held >= 8:
			return


static func _words(rect: Rect2) -> String:
	return "%d,%d %dx%d" % [roundi(rect.position.x), roundi(rect.position.y), roundi(rect.size.x),
		roundi(rect.size.y)]


static func _point(at: Vector2) -> String:
	return "%d,%d" % [roundi(at.x), roundi(at.y)]


# -- the run ---------------------------------------------------------------------------------------


func _picture(what: String) -> void:
	if _pictures.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null:
		return
	var path: String = _pictures.path_join("%s_%s_%s.png" % ["phone" if phone else "desk", what, _theme])
	if image.save_png(path) == OK:
		print("    picture: %s" % path)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _finish() -> void:
	print("\n%s" % ("menuface: every menu placed by its face" if _failures == 0
		else "menuface: %d FAILED" % _failures))
	if _main != null:
		_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
