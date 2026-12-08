## phonelook: every phone and tablet sheet wears the app's one sheet look
## (phonelook, 2026-12-07).
##
##   godot --path . --resolution 390x844 --script src/dev/phonelook_probe.gd -- --pictures=DIR
##   tools/probe.sh phonelook_probe -- --pictures=@out
##   PROBE_SIZE=1024x1366 tools/probe.sh phonelook_probe   (360x780, 430x932, 844x390 too)
##
## The phone's sheets (PhoneShell.Sheet: Parts, Colour, More, This part) drew
## a face of their own beside the questions' sheets (BwSheet): corners of 14
## where a question's are 20, a fixed dark in light, a hand-drawn grip, Done
## the engine's square box over the round corner; the parts browser's own
## bordered panel inside the Parts sheet; its chips cut at the strip's edge;
## Parts and Select lit at once. Here, in a phone's (or a tablet's) layout at
## a browser's scale, by touches, dark and then light:
##   face     each sheet's face is the touch theme's Sheet (a side panel's
##            FrameLeft or FrameRight), its top corners the theme's r4, drawn
##            at the phone's units to the point; its grip the SheetHandle; its
##            title DialogTitle with no size of its own; its close the × a
##            question's sheet has (IconButton, named Done; phonelook2) on the
##            title's line, inside the sheet;
##   body     the browser in the Parts sheet has no face (DockInSheet, its box
##            empty); every chip shown on its strip is whole inside the strip;
##   dock     with a sheet open only that sheet's button is pressed, and the
##            tool in use is not inked; with none open nothing is pressed and
##            no tool is inked (no Select on the dock, phonefix); the dock says Rotate;
##   sheets   Colour, More (Settings and Account rows of its list since
##            phonelook2) and This part wear the same face, and a question (Delete's, a
##            BwSheet on a phone) is pictured beside them.
## --pictures=DIR keeps each, <theme>_<what>_<w>x<h>.png.
extends SceneTree

var _failures: int = 0
var _main: Node
var _phone: PhoneShell
var _touch: TouchSizing
var _pictures: String = ""
var _k: float = 1.0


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
	# Drawn at a browser's scale, as phoneparts_probe holds it.
	_phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
		ShellPrefs.interface_size(), true)
	await _frames(30)
	_touch = _main.get("_touch")
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(30)
		await _walk("dark" if dark else "light")
	BwTheme.set_dark(self, true)
	_finish()


func _walk(theme: String) -> void:
	_k = Phone.per_point(root)
	var screen: Vector2 = root.get_visible_rect().size
	print("\n  %s, %s units, %.2f units a point, %s" % [theme, screen, _k,
		"a tablet" if _phone.wide else ("on its side" if _phone.side else "upright")])
	var named: Dictionary = _phone.controls_by_name()
	var turn: Button = named.get("phone_turn") as Button
	var turn_says: String = BwToolButton.words_of(turn) if turn != null else "none"
	_check("%s: the dock says Rotate for its turn (\"%s\")" % [theme, turn_says],
		turn != null and (turn_says == "Rotate" or turn.tooltip_text == "Rotate"))
	await _dock(theme, "")
	await _picture(theme, "studio")
	# Parts (a tablet may have it open beside the model already).
	var parts: Control = _phone.get("_parts")
	if not bool(parts.call("is_open")):
		await _tap(named.get("phone_parts"))
		await _frames(20)
	await _face(theme, parts)
	var browser: Control = _phone.browser
	var box: StyleBox = browser.get_theme_stylebox("panel") if browser != null else null
	_check("%s: the parts browser brings no face into its sheet (%s, %s)" % [theme,
		browser.theme_type_variation if browser != null else "none", box.get_class() if box != null else "none"],
		browser != null and browser.theme_type_variation == &"DockInSheet" and box is StyleBoxEmpty)
	_chips(theme, browser)
	await _dock(theme, "parts")
	await _picture(theme, "parts_side" if _phone.wide or _phone.side else "parts_half")
	if not (_phone.wide or _phone.side):
		parts.call("open", "full")
		await _frames(12)
		await _picture(theme, "parts_full")
	# A search typed with the keyboard up: the dock under the sheet.
	var search: LineEdit = browser.get("_search") as LineEdit
	await _tap(search)
	_touch.keyboard_is(roundf(screen.y / _k * 0.4))
	await _frames(10)
	browser.call("search_for", "2x4")
	await _wait(1500)
	_chips(theme, browser)
	await _dock(theme, "parts")
	await _picture(theme, "search_typed")
	search.release_focus()
	_touch.keyboard_is(0.0)
	await _frames(10)
	parts.call("close")
	await _frames(10)
	(_main.get("_shell") as Shell).run("mode_select")
	await _frames(6)
	await _dock(theme, "")
	# Colour.
	await _tap(_phone.controls_by_name().get("phone_colour"))
	await _frames(20)
	await _face(theme, _phone.get("_colours"))
	await _dock(theme, "colour")
	await _picture(theme, "colour")
	(_phone.get("_colours") as Control).call("close")
	await _frames(6)
	# More: Settings and Account its rows, as the rest are (phonelook2), none
	# beside the × on its head.
	await _tap(_phone.controls_by_name().get("phone_more"))
	await _frames(20)
	var more: Control = _phone.get("_more")
	await _face(theme, more)
	var named_more: Dictionary = _phone.controls_by_name()
	var settings_row: Button = named_more.get("phone_sheet_more_settings") as Button
	var title_row: HBoxContainer = more.get("title_row") as HBoxContainer
	var beside: Array = title_row.get_children().filter(func(node: Node) -> bool: return node.has_meta("head"))
	_check("%s: More's Settings a ListRow of its list, nothing beside the × (%s)" % [theme,
		settings_row.theme_type_variation if settings_row != null else "none"],
		settings_row != null and settings_row.theme_type_variation == &"ListRow" and beside.is_empty()
		and not title_row.is_ancestor_of(settings_row))
	await _dock(theme, "more")
	await _picture(theme, "more")
	more.call("close")
	await _frames(6)
	# This part: a finger's hold on a part opens it (PhoneShell.open_context).
	_phone.open_context("Brick 2 x 4")
	await _frames(20)
	await _face(theme, _phone.get("_context"))
	await _picture(theme, "this_part")
	(_phone.get("_context") as Control).call("close")
	await _frames(6)
	# A question beside them, as Delete asks it of a saved model: a BwSheet
	# on a phone, a BwDialog on a tablet.
	var asked: BwDialog = BwDialog.create(_main, "Delete “Car”?",
		"“Car” is deleted on this device. Undo, here, puts it back.", "Delete", "Cancel")
	asked.danger = true
	asked.ask()
	await _frames(30)
	_check("%s: a question asks in the app's own (%s)" % [theme, "a sheet" if asked is BwSheet else "a dialog"],
		BwDialog.newest() == asked and asked.is_shown())
	await _picture(theme, "question")
	if asked != null:
		asked.close(BwDialog.Result.DISMISSED)
	await _frames(20)


## [param sheet] wears the one sheet look.
func _face(theme: String, sheet: Control) -> void:
	if not _check("%s: %s open" % [theme, sheet.get("title") if sheet != null else "a sheet"],
			sheet != null and bool(sheet.call("is_open"))):
		return
	var title: String = str(sheet.get("title"))
	var face: PanelContainer = sheet.get("face") as PanelContainer
	var edge: String = str(sheet.get("edge"))
	var role: StringName = &"Sheet" if edge == "foot" else (&"FrameLeft" if edge == "left" else &"FrameRight")
	var box := face.get_theme_stylebox("panel") as StyleBoxFlat if face != null else null
	var scale: float = face.get_global_transform().get_scale().x if face != null else 0.0
	_check("%s: %s's face is the theme's %s (corners %d, drawn %.2f units a point of %.2f)" % [theme, title, role,
		box.corner_radius_top_left if box != null else -1, scale, _k],
		face != null and face.theme_type_variation == role and box != null and absf(scale - _k) < 0.02
		and (edge != "foot" or box.corner_radius_top_left == BwTokens.radius("r4"))
		and face.theme == BwTheme.theme(BwTheme.dark, true))
	var handle: Control = sheet.get("handle")
	var grip: Array = handle.find_children("*", "Panel", true, false).filter(func(node: Node) -> bool:
		return (node as Control).theme_type_variation == &"SheetHandle")
	_check("%s: %s's grip the SheetHandle" % [theme, title], edge != "foot" or grip.size() == 1)
	var words: Label = sheet.get("_title") as Label
	_check("%s: %s's title DialogTitle at the theme's size (%d)" % [theme, title,
		words.get_theme_font_size("font_size")], words.theme_type_variation == &"DialogTitle"
		and not words.has_theme_font_size_override("font_size"))
	# Its close the × a question's sheet has (phonelook2), named Done.
	var done: Button = sheet.get("done") as Button
	var row: Control = sheet.get("title_row") as Control
	_check("%s: %s's × (%s, named \"%s\") on the title's line, inside the sheet" % [theme, title,
		done.theme_type_variation, done.accessibility_name],
		done.theme_type_variation == &"IconButton" and done.accessibility_name == "Done" and done.get_parent() == row
		and not done.has_theme_stylebox_override("normal")
		and sheet.get_global_rect().grow(0.5).encloses(done.get_global_rect()))


## Every chip the browser's strip shows is whole inside the strip.
func _chips(theme: String, browser: Control) -> void:
	var strip: Control = browser.get("_kinds_scroll") as Control
	var row: Control = browser.get("_kinds_row") as Control
	var shown: Array = row.get_children().filter(func(node: Node) -> bool: return (node as Control).visible)
	var cut: Array = shown.filter(func(chip: Control) -> bool:
		return not strip.get_global_rect().grow(0.5).encloses(chip.get_global_rect()))
	_check("%s: the strip's %d chips each whole in it%s" % [theme, shown.size(),
		"" if cut.is_empty() else ", cut: " + ", ".join(cut.map(func(c: Control) -> String: return c.name))],
		shown.size() >= 2 and cut.is_empty())


## Only the open sheets' buttons pressed on the dock ([param open], said for
## the reader: a tablet keeps Parts open beside another), never a tool's; the
## dock without Select (phone.png), no tool inked at rest.
func _dock(theme: String, open: String) -> void:
	await _frames(4)
	var named: Dictionary = _phone.controls_by_name()
	var pressed: Array[String] = []
	for what: String in ["parts", "colour", "move", "turn", "delete", "more"]:
		var button: Button = named.get("phone_" + what) as Button
		if button != null and button.button_pressed:
			pressed.append(what)
	var wanted: Array[String] = []
	for one: Array in [["parts", "_parts"], ["colour", "_colours"], ["more", "_more"]]:
		if bool((_phone.get(str(one[1])) as Control).call("is_open")):
			wanted.append(str(one[0]))
	# No Select on the dock (phone.png, phonefix): at rest no tool is inked.
	var inked: Array[String] = []
	for what: String in ["move", "delete"]:
		var tool: Button = named.get("phone_" + what) as Button
		if tool != null and bool(tool.get_meta(&"in_use", false)):
			inked.append(what)
	_check("%s: %s: the dock pressed %s, the open sheets' %s; no Select, tools inked %s" % [theme,
		open if not open.is_empty() else "no sheet", pressed, wanted, inked],
		pressed == wanted and (open.is_empty() or wanted.has(open)) and not named.has("phone_select")
		and inked.is_empty())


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
	print("\n%s" % ("phonelook: every sheet wears the one sheet look" if _failures == 0
		else "phonelook: %d FAILED" % _failures))
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
