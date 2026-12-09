## phonemore: More on a touch screen is a grid of the app's features, and one
## menu button wears one picture at every touch size (uxfixI, uxaudit5 item 4).
##
##   godot --path . --resolution 390x844 --script src/dev/phonemore_probe.gd -- --pictures=DIR
##   tools/probe.sh phonemore_probe -- --pictures=@out
##   PROBE_SIZE=844x390 tools/probe.sh phonemore_probe   (a phone on its side; 1180x820 a tablet)
##
## In a phone's (or a tablet's) layout at a browser's scale, by touches, dark
## and then light:
##   menu     the top bar's menu button is the menu picture (menu.svg), named
##            app_menu, with no home mark and no word "Menu" beside it;
##   grid     More is a grid of tiles, three across or more, each a picture
##            over its word, a fingertip both ways and inside the sheet: Save,
##            Open, Find, Steps, Booklet, Render, Parts list, My sets, Build
##            together, Share & export, Edit, View, Tools, Change, Make,
##            Check, Simple, Settings, Help and Account among them (Fit only
##            upright); no desktop menu (File, Build...) as a row of it;
##   feature  Booklet's tile opens its own sheet in More's place: its title
##            Booklet, a back chevron, its commands as rows (Print
##            instructions, the booklet's own), each greyed row one line; the
##            chevron goes back to the grid; Render's lists Render, the queue
##            and each saved view; Save's tile saves at once;
##   reach    every command a touch screen's menus list is a row of a tile's
##            sheet or a tile (Commands.more_faults empty, more_holds for
##            Redo).
## --pictures=DIR keeps each, <theme>_<what>_<w>x<h>.png.
extends SceneTree

var _failures: int = 0
var _main: Node
var _phone: PhoneShell
var _pictures: String = ""
var _k: float = 1.0
var _size_was: float = 1.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no window — this probe needs one")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	var window: Vector2i = DisplayServer.window_get_size()
	Phone._on = 1
	Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
	Input.emulate_touch_from_mouse = true
	_size_was = ShellPrefs.interface_size()
	ShellPrefs.put("interface_size", 1.0)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = false
	_phone = _main.get("_phone") as PhoneShell
	if not _check("a phone's or a tablet's layout (PhoneShell)", _phone != null):
		_finish()
		return
	_phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, 1.0, true)
	if Phone.wide():
		root.content_scale_factor = Phone.tablet_factor(Room.across(), Room.down())
	await _frames(40)
	var faults: PackedStringArray = Commands.more_faults()
	_check("every item of a touch screen's menus is in one of More's tiles%s" % (
		"" if faults.is_empty() else ": %s" % [faults]), faults.is_empty())
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(30)
		await _walk("dark" if dark else "light")
	BwTheme.set_dark(self, true)
	_finish()


func _upright() -> bool:
	return not _phone.wide and not _phone.side


func _walk(theme: String) -> void:
	_k = Phone.per_point(root)
	var screen: Vector2 = root.get_visible_rect().size
	print("\n  %s, %s units, %.2f units a point, %s" % [theme, screen, _k,
		"a tablet" if _phone.wide else ("on its side" if _phone.side else "upright")])
	var named: Dictionary = _phone.controls_by_name()
	# One menu button, one picture.
	var menu: Button = named.get("app_menu") as Button
	_check("%s: the menu button is the menu picture, %s" % [theme, menu.name if menu != null else "none"],
		menu != null and menu.name == "phone_app_menu" and menu.text.is_empty() and menu.icon != null
		and not named.has("app_home") and menu.is_visible_in_tree())
	# More's grid.
	await _tap(named.get("phone_more"))
	await _frames(30)
	var more: Control = _phone.get("_more")
	_check("%s: More open (%s)" % [theme, more.get("state")], bool(more.call("is_open")))
	named = _phone.controls_by_name()
	var tiles: Array = (more.call("tiles") as Array)
	var keys: Array = tiles.map(func(tile: Control) -> String: return str(tile.get_meta("tile")))
	var wanted: Array = ["save", "open", "palette", "steps", "booklet", "render", "parts_list", "collection",
		"together", "export", "edit", "view", "tools", "change", "make", "check", "simple_mode", "settings",
		"help", "account"]
	var missing: Array = wanted.filter(func(key: String) -> bool: return not keys.has(key))
	_check("%s: More is a grid of %d features%s" % [theme, keys.size(),
		"" if missing.is_empty() else ", missing %s" % [missing]], missing.is_empty())
	_check("%s: Fit a tile only upright (%s)" % [theme, keys.has("fit")], keys.has("fit") == _upright())
	var grid: GridContainer = more.find_child("Tiles", true, false) as GridContainer
	_check("%s: %d across" % [theme, grid.columns if grid != null else 0], grid != null and grid.columns >= 3)
	var sheet_rect: Rect2 = more.get_global_rect()
	var small: Array = []
	var outside: Array = []
	for tile: Control in tiles:
		var rect: Rect2 = tile.get_global_rect()
		if rect.size.x / _k < 43.5 or rect.size.y / _k < 43.5:
			small.append(tile.name)
		if rect.position.x < sheet_rect.position.x - 0.5 or rect.end.x > sheet_rect.end.x + 0.5:
			outside.append(tile.name)
		var words: Label = tile.find_child("Words", true, false) as Label
		if words == null or words.get_line_count() > 2 or tile.find_child("Picture", true, false) == null:
			small.append(str(tile.name) + " (words)")
	_check("%s: each tile a fingertip both ways, a picture over its words%s" % [theme,
		"" if small.is_empty() else ": not %s" % [small]], small.is_empty())
	_check("%s: each tile inside the sheet's width%s" % [theme, "" if outside.is_empty() else ": not %s" % [outside]],
		outside.is_empty())
	_check("%s: no desktop menu in More (%s)" % [theme, named.keys().filter(
		func(k: String) -> bool: return k.begins_with("phone_section_") or k.begins_with("phone_row_"))],
		not named.keys().any(func(k: String) -> bool:
			return k.begins_with("phone_section_") or k.begins_with("phone_row_")))
	await _picture(theme, "more")
	# Booklet: its own sheet.
	await _tap(named.get("phone_tile_booklet"))
	await _frames(30)
	named = _phone.controls_by_name()
	var title: Label = (more.get("_title") as Label)
	var rows: Array = (more.call("rows") as Array)
	_check("%s: Booklet's sheet in More's place: %s, %d rows, back %s" % [theme, title.text, rows.size(),
		"shown" if named.has("phone_sheet_more_back") else "missing"],
		title.text == "Booklet" and rows.size() >= 5 and named.has("phone_row_instructions")
		and named.has("phone_sheet_more_back") and (_phone.state().get("more", "") == "booklet"))
	var tall: Array = []
	for row: Control in rows:
		if (row as Button).disabled and row.get_global_rect().size.y / _k > 52.0:
			tall.append(row.name)
		if (row as Button).text.contains("\n"):
			tall.append(str(row.name) + " (two lines)")
	_check("%s: each greyed row one line, its reason in its tooltip%s" % [theme,
		"" if tall.is_empty() else ": not %s" % [tall]], tall.is_empty())
	await _picture(theme, "more_booklet")
	await _tap(named.get("phone_sheet_more_back"))
	await _frames(30)
	named = _phone.controls_by_name()
	_check("%s: back to the grid" % theme, named.has("phone_tile_render") and not named.has("phone_sheet_more_back")
		and title.text == "More")
	await _tap(named.get("phone_tile_render"))
	await _frames(30)
	named = _phone.controls_by_name()
	_check("%s: Render's sheet: Render, the queue, each saved view" % theme, named.has("phone_row_render")
		and named.has("phone_row_render_queue") and named.has("phone_row_render_views"))
	await _picture(theme, "more_render")
	await _tap(named.get("phone_sheet_more_back"))
	await _frames(20)
	_check("%s: More holds Redo (Edit's)" % theme, _phone.more_holds("redo"))
	# Save's tile saves at once, More put away.
	named = _phone.controls_by_name()
	var store: ModelStore = _main.get("_store")
	var counted: Array[int] = [0]
	var on_save := func(_name: String) -> void: counted[0] += 1
	store.saved.connect(on_save)
	await _tap(named.get("phone_quick_save"))
	await _wait(1500)
	store.saved.disconnect(on_save)
	_check("%s: Save's tile runs Save, More put away (%d saved)" % [theme, counted[0]],
		not bool(more.call("is_open")))
	if bool(more.call("is_open")):
		more.call("close")
	# Any question Save asked (a name) put away.
	for dialog: Node in root.find_children("*", "BwDialog", true, false):
		if dialog.has_method("hide"):
			dialog.call("hide")
	await _frames(20)


func _tap(control: Control) -> void:
	if control == null:
		_check("a control to tap", false)
		return
	var at: Vector2 = root.get_final_transform() * (control.get_screen_transform() * (control.size * 0.5))
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = at
		touch.pressed = pressed
		Input.parse_input_event(touch)
		await _frames(4)


func _picture(theme: String, what: String) -> void:
	if _pictures.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null:
		return
	var path: String = _pictures.path_join("%s_%s_%dx%d.png" % [theme, what, image.get_width(), image.get_height()])
	if image.save_png(path) == OK:
		print("    picture: %s" % path)


func _wait(ms: int) -> void:
	var until: int = Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await process_frame


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	ShellPrefs.put("interface_size", _size_was)
	print("\n%s" % ("phonemore: More is a grid of features, one menu button" if _failures == 0
		else "phonemore: %d FAILED" % _failures))
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
