## One look on every surface (uxfixY, 12-11; uxaudit10 items 7-10), measured
## where a person meets each, in a window:
##
##   simulate  the orrery opened as File, Open does, Tools › Simulate
##             mechanism, Play: every control of the panel inside the window
##             and inside its column (none past either's right edge), and the
##             crank's count to one decimal (07)
##   chips     the light theme: My collection with a part found, its colour
##             drop-down's chip; Find and replace's two colour lists; the
##             right-click menu's Paint row: each colour's picture untinted
##             (its button's icon colour or its row's white) and, read off
##             the window's pixels, the colour itself (08)
##   segments  in German, French and Spanish: every segmented choice
##             (BwSegmented.row_of) of the Wall and Roof panel, Render and the
##             hose tool, at its panel's width: on one line, or the same
##             number on each line, never a short last line; Render's Queue
##             under its kinds in a sheet, never beside them (09)
##   phone     (--phone, 390 x 844) My collection and Welcome back as the
##             design system's sheet: a head with the title and a 44-point x,
##             one control to a line, every target 44 points each way (10)
##
## Pictures of each go to --pictures=DIR. The last line counts the faults.
##
##   PROBE_SIZE=1024x768 tools/probe.sh uxfixy_probe -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh uxfixy_probe -- --pictures=DIR --phone
##   godot --path . --resolution 1024x768 --script src/dev/uxfixy_probe.gd -- --pictures=DIR
##
## --only=simulate,chips,segments,phone runs those alone (each desk part at a
## desk, phone and segments with --phone).
extends SceneTree

var _main: Node
var _shell: Shell
var _out: String = ""
var _phone: bool = false
var _only: PackedStringArray = PackedStringArray()
var _lang: String = ""
var _failures: int = 0
var _checks: int = 0
var _size: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	_checks += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  uxfixy: needs a window (its pictures and pixels are the point)")
		quit(3)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--phone":
			_phone = true
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
		elif arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
	# The language before the app is made, as a visitor's browser gives it:
	# a panel made in English keeps its words when the language changes.
	if not _lang.is_empty():
		Language.choose(_lang)
	if _out.is_empty():
		_out = OS.get_user_data_dir().path_join("uxfixy")
	DirAccess.make_dir_recursive_absolute(_out)
	SaveTo.native = false
	ShellPrefs.put("photo_told", false)
	if _phone:
		Phone._on = 1
		Input.emulate_touch_from_mouse = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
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
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _frames(10)
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
		await _frames(6)
	_shell = _main.get("_shell")
	var window: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
	print("uxfixy: a %s window%s, pictures in %s" % [_size, ", a phone" if _phone else "", _out])
	if _wanted("simulate") and not _phone:
		await _simulate()
	if _wanted("chips") and not _phone:
		await _chips()
	if _wanted("segments"):
		await _segments()
	if _wanted("phone") and _phone:
		await _phone_sheets()
	print("")
	print("uxfixy: %d checks, %d FAIL" % [_checks, _failures])
	quit(1 if _failures > 0 or _checks == 0 else 0)


func _wanted(part: String) -> bool:
	return _only.is_empty() or _only.has(part)


# -- 07: Simulate in its column ------------------------------------------------


func _simulate() -> void:
	print("\n07 Simulate on the orrery at %s" % _size)
	BwTheme.set_dark(self, false)
	await _open_model("res://models/orrery.ldr")
	_shell.run("simulate")
	var panel: Control = null
	for _n: int in 900:
		await process_frame
		panel = _main.get("_simulate_made")
		if panel != null and panel.is_visible_in_tree() and str(panel.get("_driver_said")) != "":
			break
	_check("Simulate is open on the orrery", panel != null and panel.is_visible_in_tree())
	if panel == null:
		return
	panel.call("play")
	await _wait(2.5)
	await _settle()
	await _picture("07_simulate_playing")
	var room: float = float(panel.get_viewport().get_visible_rect().size.x)
	var column: Control = _column_of(panel)
	var column_right: float = column.get_global_rect().end.x if column != null else room
	var past: Array[String] = []
	for control: Control in _visible_controls(panel):
		var right: float = control.get_global_rect().end.x
		if right > minf(room, column_right) + 0.5:
			past.append("%s %s (%.0f > %.0f)" % [control.get_class(), _said(control), right,
				minf(room, column_right)])
	_check("every control of Simulate inside its column (right %.0f) and the window (%.0f)%s" % [column_right,
		room, "" if past.is_empty() else ": " + ", ".join(past.slice(0, 8))], past.is_empty())
	if not past.is_empty():
		_why_wide(panel, column_right - panel.get_global_rect().position.x)
	var at: Label = panel.get("_at")
	var count: String = at.text if at != null else ""
	var decimals: RegEx = RegEx.create_from_string("\\d+\\.(\\d+)")
	var most: int = 0
	for found: RegExMatch in decimals.search_all(count):
		most = maxi(most, found.get_string(1).length())
	_check("the count says its turns to one decimal at most: \"%s\"" % count, most <= 1 and not count.is_empty())
	var font: Font = at.get_theme_font(&"font") if at != null else null
	var words: float = font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1,
		at.get_theme_font_size(&"font_size")).x if font != null else 0.0
	_check("the count is shown whole (its words %.0f in its %.0f)" % [words, at.size.x if at != null else 0.0],
		at != null and words <= at.size.x + 0.5)
	panel.call("close")
	await _settle()


## The right column [param panel] stands in: its nearest ancestor narrower
## than the window.
func _column_of(panel: Control) -> Control:
	var room: float = float(panel.get_viewport().get_visible_rect().size.x)
	var at: Node = panel.get_parent()
	while at != null:
		var control := at as Control
		if control != null and control.size.x < room - 1.0 and control.size.x > 0.0 \
				and control.get_global_rect().position.x > room * 0.4:
			return control
		at = at.get_parent()
	return null


## What under [param panel] asks for more than [param across].
func _why_wide(panel: Control, across: float) -> void:
	for control: Control in _visible_controls(panel):
		var least: float = control.get_combined_minimum_size().x
		if least > across * 0.6:
			print("      asks %4.0f  %s %s (%s)" % [least, control.get_class(), _said(control),
				str(panel.get_path_to(control)).right(70)])


# -- 08: colour chips in the light theme ---------------------------------------


func _chips() -> void:
	print("\n08 colours' pictures in the light theme at %s" % _size)
	BwTheme.set_dark(self, false)
	await _settle()
	await _open_model("res://models/car.ldr")
	# My collection, a part found, its colour drop-down.
	_shell.run("collection")
	await _settle()
	var collection: Control = _shell.get("_collection")
	_check("My collection is open", collection != null and collection.is_visible_in_tree())
	if collection != null:
		collection.call("search_loose", "3001")
		var colour: OptionButton = (collection.call("controls_by_name") as Dictionary).get("collection_loose_colour")
		for _n: int in 600:
			await process_frame
			if colour != null and not colour.disabled and colour.item_count > 0:
				break
		await _settle()
		await _picture("08_collection_light")
		if colour != null:
			_chip_drawn("My collection's colour", colour)
		_close(collection)
		await _settle()
	# Find and replace's colour lists.
	_main.call("_find_replace")
	await _settle()
	var bar: Control = _main.get("_find_replace_made")
	if bar != null:
		var find_colour: OptionButton = bar.get("_find_colour")
		var into_colour: OptionButton = bar.get("_into_colour")
		for options: OptionButton in [find_colour, into_colour]:
			if options == null:
				continue
			for index: int in options.item_count:
				if options.get_item_icon(index) != null:
					options.select(index)
					break
		await _settle()
		await _picture("08_find_replace_light")
		if find_colour != null:
			_chip_drawn("Find and replace's colour to find", find_colour)
		if into_colour != null:
			_chip_drawn("Find and replace's colour to give", into_colour)
		if bar.has_method("close"):
			bar.call("close")
		else:
			bar.hide()
		await _settle()
	# The right-click menu's Paint row.
	var room: Vector2 = root.get_visible_rect().size
	_shell.open_context(room * 0.5, "part")
	await _settle()
	var menu: PopupMenu = _shell.call("_context_of", "part")
	var paint: int = _shell.item_index(menu, "paint") if menu != null else -1
	if menu != null and paint != -1 and menu.get_item_icon(paint) != null:
		var tint: Color = menu.get_item_icon_modulate(paint)
		_check("the right-click menu's Paint row draws its colour untinted (%s)" % tint.to_html(false),
			minf(tint.r, minf(tint.g, tint.b)) >= 0.99)
		await _picture("08_context_paint_light")
	else:
		print("  --    the right-click menu had no Paint row with a picture here")
	if menu != null:
		menu.hide()
	await _settle()


## [param options]'s chosen colour drawn as it is: its icon colour white, and
## its chip's middle pixel within a few steps of the picture's own.
func _chip_drawn(what: String, options: OptionButton) -> void:
	var icon: Texture2D = options.icon
	if icon == null:
		_check("%s has a colour chosen" % what, false)
		return
	var item: StringName = &"icon_disabled_color" if options.disabled else &"icon_normal_color"
	var tint: Color = options.get_theme_color(item)
	_check("%s's chip untinted (%s, role %s)" % [what, tint.to_html(false), options.theme_type_variation],
		minf(tint.r, minf(tint.g, tint.b)) >= 0.99)
	var image: Image = root.get_texture().get_image()
	var own: Image = icon.get_image()
	if image == null or own == null:
		return
	var to_pixels: Transform2D = options.get_viewport().get_final_transform() \
		* options.get_global_transform_with_canvas()
	var box: StyleBox = options.get_theme_stylebox(&"normal")
	var left: float = box.get_margin(SIDE_LEFT) if box != null else 8.0
	var drawn_size: Vector2 = icon.get_size()
	var widest: int = options.get_theme_constant(&"icon_max_width")
	if widest > 0 and drawn_size.x > widest:
		drawn_size *= widest / drawn_size.x
	var middle: Vector2 = to_pixels * Vector2(left + drawn_size.x * 0.5, options.size.y * 0.5)
	var at := Vector2i(clampi(roundi(middle.x), 0, image.get_width() - 1), clampi(roundi(middle.y), 0,
		image.get_height() - 1))
	var drawn: Color = image.get_pixel(at.x, at.y)
	var meant: Color = own.get_pixel(own.get_width() / 2, own.get_height() / 2)
	var apart: float = maxf(absf(drawn.r - meant.r), maxf(absf(drawn.g - meant.g), absf(drawn.b - meant.b)))
	_check("%s's chip drawn as its colour: %s on the window, %s in the picture (%d steps apart)" % [what,
		drawn.to_html(false), meant.to_html(false), roundi(apart * 255.0)], apart <= 12.0 / 255.0)


# -- 09: segmented choices never 2 + 1 -----------------------------------------


func _segments() -> void:
	var lang: String = _lang if not _lang.is_empty() else "en"
	print("\n09 segmented choices in %s at %s" % [lang, _size])
	BwTheme.set_dark(self, lang != "fr")
	await _settle()
	# The Wall and the Roof panel, on the plate as a German visitor's first
	# room is drawn.
	_shell.run("mode_wall")
	await _settle()
	await _picture("09_%s_wall" % lang)
	_lines_even("Wall (%s)" % lang)
	_shell.run("mode_roof")
	await _settle()
	_lines_even("Roof (%s)" % lang)
	_shell.run("mode_select")
	await _settle()
	# Render: its kinds, and Queue under them where they take two lines.
	_shell.run("render")
	for _n: int in 60:
		await process_frame
	await _settle()
	var render: Control = _main.get("_render_made")
	await _picture("09_%s_render" % lang)
	_lines_even("Render (%s)" % lang)
	if render != null:
		var kinds: Control = render.get("_kinds")
		var queue: Control = render.get("_queue_button")
		var flow: Control = kinds.get_child(0).get_child(0) as Control if kinds != null \
			and kinds.get_child_count() > 0 and kinds.get_child(0).get_child_count() > 0 else null
		if flow != null and queue != null:
			var below: bool = queue.get_global_rect().position.y >= kinds.get_global_rect().end.y - 0.5
			var one_line: bool = _one_line(flow)
			_check("Render's Queue %s its kinds (%s)" % ["under" if below else "beside",
				"its kinds on one line" if one_line else "its kinds on several lines"], below or one_line)
		_close(render)
		await _settle()


## Every row_of flow in sight laid out under the one rule.
func _lines_even(where: String) -> void:
	var flows: Array[Node] = root.find_children("*", "HFlowContainer", true, false)
	var read: int = 0
	for found: Node in flows:
		var flow: HFlowContainer = found
		if flow.theme_type_variation != &"SegmentFlow" or not flow.is_visible_in_tree():
			continue
		read += 1
		var lines: Dictionary = {}
		for child: Node in flow.get_children():
			var control := child as Control
			if control == null or not control.visible:
				continue
			var y: int = roundi(control.position.y)
			lines[y] = int(lines.get(y, 0)) + 1
		var counts: Array = lines.values()
		var even: bool = true
		for n: int in counts:
			even = even and n == counts[0]
		var words: Array = []
		for child: Node in flow.get_children():
			if child is Button:
				words.append((child as Button).text)
		_check("%s: \"%s\" in %d line(s) of %s, the same on each" % [where, " | ".join(words), counts.size(),
			"/".join(counts.map(func(n: int) -> String: return str(n)))], even)
		# Nothing cut: each segment at least its words' width.
		for child: Node in flow.get_children():
			var button := child as Button
			if button != null and button.size.x + 0.5 < button.get_minimum_size().x:
				_check("%s: \"%s\" cut (%.0f of %.0f)" % [where, button.text, button.size.x,
					button.get_minimum_size().x], false)
	if read == 0:
		print("  --    %s: no segmented choice in sight" % where)


func _one_line(flow: Control) -> bool:
	var ys: Dictionary = {}
	for child: Node in flow.get_children():
		if child is Control and (child as Control).visible:
			ys[roundi((child as Control).position.y)] = true
	return ys.size() <= 1


# -- 10: phone sheets ----------------------------------------------------------


func _phone_sheets() -> void:
	print("\n10 My collection and Welcome back on a phone at %s" % _size)
	BwTheme.set_dark(self, false)
	await _settle()
	await _open_model("res://models/car.ldr")
	_shell.run("collection")
	await _settle()
	var collection: Control = _shell.get("_collection")
	if collection != null:
		collection.call("search_loose", "3001")
		for _n: int in 300:
			await process_frame
		await _settle()
		await _picture("10_collection_phone")
		_sheet_rules("My collection", _dialog_of(collection), collection)
		_close(collection)
		await _settle()
	# Welcome back, as a returning visitor's start shows it.
	var start: Control = _main.call("_studio_start_now")
	start.call("open", [])
	for _n: int in 120:
		await process_frame
	await _settle()
	await _picture("10_welcome_back_phone")
	var card: Control = start.get("_card")
	_sheet_rules("Welcome back", card, card)
	var title: Control = start.get("_title")
	var close: Control = start.get("_close")
	if title != null and close != null:
		var same_row: bool = absf(title.get_global_rect().get_center().y - close.get_global_rect().get_center().y) \
			< close.get_global_rect().size.y
		_check("Welcome back: the title beside its x, at the head", same_row
			and close.get_global_rect().position.y <= title.get_global_rect().end.y)
	start.call("close")
	await _settle()


## [param face]'s targets on a phone (a BwDialog is a CanvasLayer, so a
## Node): each 44 points each way, one to a line.
func _sheet_rules(what: String, face: Node, body: Node) -> void:
	if face == null or body == null:
		_check("%s is open" % what, false)
		return
	var per_point: float = Phone.per_point(face.get_viewport())
	var small: Array[String] = []
	var side_by_side: Array[String] = []
	var targets: Array[Control] = []
	for control: Control in _visible_controls(face):
		if (control is BaseButton or control is LineEdit or control is SpinBox) \
				and not (control.get_parent() is SpinBox) and _in_view(control):
			targets.append(control)
	for control: Control in targets:
		var points: Vector2 = control.get_global_rect().size / per_point
		if points.x < 43.5 or points.y < 43.5:
			small.append("%s \"%s\" %.0f x %.0f" % [control.get_class(), _said(control), points.x, points.y])
	# One to a line: a field or a choice never beside another, nor beside
	# more than its one button (a search box's Search goes with it).
	for control: Control in targets:
		if control is LineEdit or control is SpinBox or control is OptionButton:
			var inputs: Array[String] = []
			var buttons: Array[String] = []
			for other: Control in targets:
				if other == control or other.get_parent() is SpinBox:
					continue
				var a: Rect2 = control.get_global_rect()
				var b: Rect2 = other.get_global_rect()
				if absf(a.get_center().y - b.get_center().y) >= minf(a.size.y, b.size.y) * 0.5:
					continue
				if other is LineEdit or other is OptionButton or other is SpinBox:
					inputs.append("%s \"%s\"" % [other.get_class(), _said(other)])
				elif other is Button and not (other as Button).flat and other.theme_type_variation != &"Chip" \
						and other.theme_type_variation != &"IconButton":
					buttons.append("%s \"%s\"" % [other.get_class(), _said(other)])
			if not inputs.is_empty() or buttons.size() > 1:
				side_by_side.append("%s \"%s\" beside %s" % [control.get_class(), _said(control),
					", ".join(inputs + buttons)])
	_check("%s: every target 44 points each way (%d read)%s" % [what, targets.size(),
		"" if small.is_empty() else ": " + ", ".join(small.slice(0, 8))], small.is_empty() and targets.size() > 0)
	_check("%s: its fields and choices one to a line%s" % [what, "" if side_by_side.is_empty()
		else ": " + ", ".join(side_by_side.slice(0, 6))], side_by_side.is_empty())


func _in_view(control: Control) -> bool:
	var room := Rect2(Vector2.ZERO, control.get_viewport().get_visible_rect().size)
	return room.intersects(control.get_global_rect())


# -- shared --------------------------------------------------------------------


func _open_model(path: String) -> void:
	var world: BrickWorld = _main.get("_world")
	var placed: int = _main.call("_open", ProjectSettings.globalize_path(path))
	var bar: ModelBar = _main.get("_bar")
	if bar != null and placed >= 0:
		bar.opened.emit(placed)
	for _n: int in 600:
		await process_frame
		if world.brick_count() > 0:
			break
	await _settle()


func _visible_controls(top: Node) -> Array[Control]:
	var out: Array[Control] = []
	var walk: Array[Node] = [top]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		if node is Control and not (node as Control).is_visible_in_tree():
			continue
		if node is Window and node != top:
			continue
		if node is Control and (node as Control).size.x >= 1.0:
			out.append(node as Control)
		for child: Node in node.get_children():
			walk.append(child)
	return out


func _said(control: Control) -> String:
	if control is Button:
		return (control as Button).text.left(40)
	if control is Label:
		return (control as Label).text.left(40)
	if control is LineEdit:
		return ((control as LineEdit).text if not (control as LineEdit).text.is_empty()
			else (control as LineEdit).placeholder_text).left(40)
	return str(control.name)


func _dialog_of(node: Node) -> Node:
	# A panel held in a dialog or a phone's sheet (BwPanel.hold): its holder's.
	var held: BwPanel = BwPanel.of(node as Control) if node is Control else null
	if held != null and held.dialog != null:
		return held.dialog
	var at: Node = node
	while at != null:
		if at is BwDialog:
			return at
		at = at.get_parent()
	return null


## [param node]'s dialog put away as its x does; the node hidden where it is
## in none.
func _close(node: Node) -> void:
	var dialog := _dialog_of(node) as BwDialog
	if dialog != null:
		dialog.close(BwDialog.Result.DISMISSED)
	elif node is CanvasItem:
		(node as CanvasItem).hide()


func _find_class(top: Node, named: String) -> Node:
	for node: Node in top.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == named:
			return node
	return null


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null:
		image.save_png(_out.path_join("%s_%s.png" % [name, _size]))


func _settle() -> void:
	await _frames(20)


func _wait(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + roundi(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
