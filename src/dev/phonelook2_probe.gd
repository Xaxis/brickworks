## phonelook2: the phone brought to its drawn target (phone.png, menu.png;
## phonelook2, 2026-12-07).
##
##   godot --path . --resolution 390x844 --script src/dev/phonelook2_probe.gd -- --pictures=DIR
##   tools/probe.sh phonelook2_probe -- --pictures=@out
##   PROBE_SIZE=360x780 tools/probe.sh phonelook2_probe   (430x932, 1024x1366 too)
##
## In a phone's (or a tablet's) layout at a browser's scale, by touches, dark
## and then light:
##   parts    the Parts sheet stands on the status line over the dock (on the
##            dock where no line is shown), every dock button in sight
##            and pressable while it is up; its head the tabs Parts, Model and
##            Steps (PanelTab, Parts lit) and the ×; its half stop two whole
##            rows of tiles and the colours' line under them, inside the
##            sheet; the strip's chips whole and More… straight after the last
##            of them; More… then Techniques, one tap each, Techniques' chip
##            on the screen; Model shows the model tree in the sheet and Parts
##            gives it back to its drawer, as the sheet's going does; Steps
##            lists the model's steps;
##   more     More's rows as a menu's: Save, Open recent, Search, Fit, Simple
##            mode first, then File to Help, then Settings and Account, each a
##            ListRow a fingertip tall with its picture, Open recent and the
##            menus a chevron; no Share; nothing on the title's line but the
##            title and the ×; File opens its rows under it;
##   close    every sheet's head closes with the × (IconButton, the theme's
##            close), named and tipped Done, as a question's sheet has it;
##   150%     at Interface size 150%, Settings (its list and each section),
##            More and Parts each inside the window's width, nothing of them
##            past an edge.
## --pictures=DIR keeps each, <theme>_<what>_<w>x<h>.png.
extends SceneTree

var _failures: int = 0
var _main: Node
var _phone: PhoneShell
var _touch: TouchSizing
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
	# Drawn at a browser's scale, as phonelook_probe holds it.
	_phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	await _scale_to(1.0)
	_touch = _main.get("_touch")
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(30)
		await _walk("dark" if dark else "light")
	BwTheme.set_dark(self, true)
	await _frames(30)
	await _wide_at(1.5)
	await _scale_to(1.0)
	_finish()


## The window drawn at Interface size [param size], as Settings sets it.
func _scale_to(size: float) -> void:
	ShellPrefs.put("interface_size", size)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, size, true)
	if Phone.wide():
		root.content_scale_factor = Phone.tablet_factor(Room.across(), Room.down()) * size
	await _frames(40)


func _upright() -> bool:
	return not _phone.wide and not _phone.side


func _walk(theme: String) -> void:
	_k = Phone.per_point(root)
	var screen: Vector2 = root.get_visible_rect().size
	print("\n  %s, %s units, %.2f units a point, %s" % [theme, screen, _k,
		"a tablet" if _phone.wide else ("on its side" if _phone.side else "upright")])
	var named: Dictionary = _phone.controls_by_name()
	# Parts (a tablet may have it open beside the model already).
	var parts: Control = _phone.get("_parts")
	if not bool(parts.call("is_open")):
		await _tap(named.get("phone_parts"))
		await _frames(30)
	await _wait(600)
	_check("%s: the Parts sheet open (%s)" % [theme, parts.get("state")], bool(parts.call("is_open")))
	await _close_x(theme, parts)
	await _tabs(theme, parts)
	var browser: Control = _phone.browser
	if _upright():
		await _on_the_dock(theme, parts)
		_two_rows(theme, parts, browser)
	_packed(theme, browser)
	await _picture(theme, "parts_side" if not _upright() else "parts_half")
	await _techniques(theme, parts, browser)
	await _model_and_steps(theme, parts)
	if _upright():
		parts.call("open", "full")
		await _frames(20)
		await _on_the_dock(theme, parts)
		await _picture(theme, "parts_full")
		parts.call("open", "half")
		await _frames(20)
	parts.call("close")
	await _frames(10)
	var tree: Control = (_main.get("_shell") as Shell).outliner
	_check("%s: the Parts sheet gone, the model tree is home in its drawer (%s)" % [theme,
		tree.get_parent().get_class() if tree.get_parent() != null else "nowhere"],
		tree.get_parent() is PanelStack and (tree.get_parent() as PanelStack).sections().has(tree))
	(_main.get("_shell") as Shell).run("mode_select")
	await _frames(6)
	# Colour.
	await _tap(_phone.controls_by_name().get("phone_colour"))
	await _frames(20)
	var colours: Control = _phone.get("_colours")
	await _close_x(theme, colours)
	if _upright():
		await _on_the_dock(theme, colours)
	await _picture(theme, "colour")
	colours.call("close")
	await _frames(6)
	# More.
	await _tap(_phone.controls_by_name().get("phone_more"))
	await _frames(20)
	var more: Control = _phone.get("_more")
	await _close_x(theme, more)
	await _more_rows(theme, more)
	await _picture(theme, "more")
	more.call("close")
	await _frames(6)
	# This part.
	_phone.open_context("Brick 2 x 4")
	await _frames(20)
	await _close_x(theme, _phone.get("_context"))
	await _picture(theme, "this_part")
	(_phone.get("_context") as Control).call("close")
	await _frames(6)
	# A question beside them, its × the one the sheets have.
	var asked: BwDialog = BwDialog.create(_main, "Delete “Car”?",
		"“Car” is deleted on this device. Undo, here, puts it back.", "Delete", "Cancel")
	asked.danger = true
	asked.ask()
	await _frames(30)
	var cross: Button = asked.close_button()
	_check("%s: a question's × is the theme's close, as the sheets' is (%s)" % [theme,
		cross.theme_type_variation], cross.theme_type_variation == &"IconButton")
	await _picture(theme, "question")
	asked.close(BwDialog.Result.DISMISSED)
	await _frames(20)


## [param sheet]'s head closes with the ×, named and tipped Done, and nothing
## else on its title's line but the title (or its tabs).
func _close_x(theme: String, sheet: Control) -> void:
	if not _check("%s: %s open" % [theme, sheet.get("title")], bool(sheet.call("is_open"))):
		return
	var title: String = str(sheet.get("title"))
	var done: Button = sheet.get("done") as Button
	var row: Control = sheet.get("title_row") as Control
	var close_icon: Texture2D = (sheet.get("face") as Control).get_theme_icon(&"close", &"BwIcons")
	var others: Array = row.get_children().filter(func(node: Node) -> bool:
		return node != done and node.name != &"Tabs" and not (node is Label) and (node as Control).visible)
	var beside: String = "" if others.is_empty() else ": " + ", ".join(others.map(
		func(n: Node) -> String: return str(n.name)))
	var across: Vector2 = done.get_global_rect().size
	_check("%s: %s's head closes with the × (%s, \"%s\" / \"%s\", %s), nothing else beside it%s" % [theme, title,
		done.theme_type_variation, done.tooltip_text, done.accessibility_name, _pts(across), beside],
		done.theme_type_variation == &"IconButton" and done.icon == close_icon and done.text.is_empty()
		and done.tooltip_text == "Done" and done.accessibility_name == "Done" and done.get_parent() == row
		and across.x / _k >= 43.5 and across.y / _k >= 43.5 and others.is_empty()
		and sheet.get_global_rect().grow(0.5).encloses(done.get_global_rect()))
	var key: String = "phone_sheet_" + title.to_lower().replace(" ", "_") + "_done"
	_check("%s: %s's × keeps its name for the flows (%s)" % [theme, title, key],
		_phone.controls_by_name().get(key) == done)


## The Parts sheet's head: Parts, Model and Steps as tabs, Parts lit.
func _tabs(theme: String, parts: Control) -> void:
	var tabs: Dictionary = parts.get("tabs")
	var words: Array = []
	var lit: Array = []
	var dressed: bool = true
	for page: String in tabs:
		var tab: Button = tabs[page]
		words.append(tab.text)
		if tab.button_pressed:
			lit.append(page)
		dressed = dressed and tab.theme_type_variation == &"PanelTab" and tab.is_visible_in_tree() \
			and parts.get_global_rect().grow(0.5).encloses(tab.get_global_rect())
	_check("%s: the Parts sheet's head has the tabs %s, %s lit, as the studio's left panel" % [theme, words, lit],
		words == ["Parts", "Model", "Steps"] and lit == ["Parts"] and dressed)


## The open [param sheet] stands on the status line over the dock, as
## docs/STUDIO_LAYOUT.md draws the phone (the status line, 28, over the dock;
## the sheets "standing on the status line"): its foot at the line's top, the
## line's foot at the dock's top, and every dock button on the screen and not
## under it. Where no status line is shown, on the dock itself. It asked for
## the dock's top while the line stood between them by design, and failed on
## every sheet (polish4, 12-08).
func _on_the_dock(theme: String, sheet: Control) -> void:
	await _frames(4)
	var dock: Control = _phone.get("_row") as Control
	var line: Control = _phone.get("_strip") as Control
	var at: Rect2 = sheet.get_global_rect()
	var foot: Rect2 = dock.get_global_rect()
	var stands_on: Rect2 = foot
	var line_on_dock: bool = true
	if line != null and line.is_visible_in_tree():
		stands_on = line.get_global_rect()
		line_on_dock = absf(stands_on.end.y - foot.position.y) <= 1.0
	var named: Dictionary = _phone.controls_by_name()
	var covered: Array = []
	for what: String in ["parts", "colour", "move", "turn", "delete", "more"]:
		var button: Control = named.get("phone_" + what) as Control
		if button == null or not button.is_visible_in_tree() or at.intersects(button.get_global_rect()):
			covered.append(what)
	_check("%s: %s stands on the %s (its foot %.0f, the %s's top %.0f; the dock's top %.0f), the dock's tools all in reach%s" % [
		theme, sheet.get("title"), "dock" if stands_on == foot else "status line over the dock", at.end.y,
		"dock" if stands_on == foot else "line", stands_on.position.y, foot.position.y,
		"" if covered.is_empty() else ", under it: %s" % [covered]],
		dock.is_visible_in_tree() and absf(at.end.y - stands_on.position.y) <= 1.0 and line_on_dock
		and covered.is_empty())


## Whole rows of tiles at the half stop, two where they leave the model its
## share of the screen above the sheet and else one (PhoneShell
## HALF_MODEL_LEAST), the colours' line under them, all inside the sheet; and
## the view framing the model in the room above it, not behind it (captions,
## 12-08: the car sat behind the sheet under 113 points of grey).
func _two_rows(theme: String, parts: Control, browser: Control) -> void:
	var grid: Control = browser.get("_grid") as Control
	var columns: int = int(grid.get("columns"))
	var cells: Array = grid.get_children().filter(func(node: Node) -> bool:
		return (not (node is ScrollBar) and (node as Control).visible and node.get("index") != null
			and int(node.get("index")) >= 0))
	cells.sort_custom(func(a: Node, b: Node) -> bool: return int(a.get("index")) < int(b.get("index")))
	var shown: Rect2 = grid.get_global_rect().intersection(parts.get_global_rect())
	var whole: int = 0
	for cell: Control in cells:
		if shown.grow(0.5).encloses(cell.get_global_rect()):
			whole += 1
	var foot: Control = browser.find_child("Palette", true, false) as Control
	var foot_in: bool = foot != null and foot.is_visible_in_tree() \
		and parts.get_global_rect().grow(0.5).encloses(foot.get_global_rect())
	var screen: Rect2 = root.get_visible_rect()
	var above: float = parts.get_global_rect().position.y - _phone.p(PhoneShell.TOP)
	var rows: int = whole / maxi(columns, 1)
	var room_ok: bool = above >= screen.size.y * PhoneShell.HALF_MODEL_LEAST - 0.5
	_check("%s: the half stop (%.0f points) shows %d whole tiles, %d rows of %d, and the colours' line under them; %.0f points of the model above it (%s)" % [
		theme, parts.size.y / _k, whole, rows, columns, above / _k,
		"two rows" if rows >= PhoneShell.HALF_ROWS else "one row, two would leave less"],
		parts.get("state") == "half" and rows >= 1 and foot_in and (room_ok or rows >= PhoneShell.HALF_ROWS))
	# The view's middle is the room's above the sheet: the model is framed there.
	var camera: Camera3D = root.get_camera_3d()
	var seen: Rect2 = camera.call("seen_rect") if camera != null and camera.has_method("seen_rect") else Rect2()
	_check("%s: the view frames the model above the sheet (its room %s, the sheet's top %.0f)" % [
		theme, _r(seen), parts.get_global_rect().position.y],
		seen.has_area() and seen.end.y <= parts.get_global_rect().position.y + 0.5)


## The strip's chips whole and More… straight after the last one shown.
func _packed(theme: String, browser: Control) -> void:
	var strip: Control = browser.get("_kinds_scroll") as Control
	var row: Control = browser.get("_kinds_row") as Control
	var more: Control = browser.get("_more_kinds") as Control
	var shown: Array = row.get_children().filter(func(node: Node) -> bool:
		return (node as Control).visible and node != more)
	var cut: Array = shown.filter(func(chip: Control) -> bool:
		return not strip.get_global_rect().grow(0.5).encloses(chip.get_global_rect()))
	var last_end: float = 0.0
	for chip: Control in shown:
		last_end = maxf(last_end, chip.get_global_rect().end.x)
	var gap: float = more.get_global_rect().position.x - last_end
	var row_gap: float = float(row.get_theme_constant("separation")) * row.get_global_transform().get_scale().x
	_check("%s: %d chips whole, packed left, More… whole %.1f units after the last (the strip's gap %.1f)" % [
		theme, shown.size(), gap, row_gap], shown.size() >= 2 and cut.is_empty() and more.is_visible_in_tree()
		and strip.get_global_rect().grow(0.5).encloses(more.get_global_rect()) and gap >= 0.0 and gap <= row_gap + 1.0)


## Techniques one tap from the sheet: More… shows its chip, on the screen.
func _techniques(theme: String, parts: Control, browser: Control) -> void:
	var named: Dictionary = browser.call("controls_by_name")
	await _tap(named.get("parts_more_kinds"))
	await _frames(20)
	var chip: Control = browser.call("controls_by_name").get("techniques") as Control
	var screen: Rect2 = root.get_visible_rect()
	var seen: bool = chip != null and chip.is_visible_in_tree() and screen.grow(0.5).encloses(chip.get_global_rect()) \
		and parts.get_global_rect().grow(0.5).encloses(chip.get_global_rect())
	_check("%s: More… then Techniques: its chip on the screen in the sheet %s" % [theme,
		_r(chip.get_global_rect()) if chip != null else "(none)"], seen)
	await _picture(theme, "parts_more")
	if seen:
		await _tap(chip)
		await _wait(1500)
		var tiles: Array = browser.call("controls_by_name").keys().filter(func(key: String) -> bool:
			return key.begins_with("technique "))
		_check("%s: Techniques lists its constructions (%s)" % [theme, ", ".join(tiles.slice(0, 3))], not tiles.is_empty())
		await _picture(theme, "parts_techniques")
		browser.call("show_place", "All")
		await _frames(10)
	var more: Button = browser.get("_more_kinds") as Button
	if more.button_pressed:
		more.button_pressed = false
		await _frames(6)


## Model shows the model tree in the sheet; Steps the model's steps; Parts
## the browser again, the tree back in its drawer.
func _model_and_steps(theme: String, parts: Control) -> void:
	var tree: Control = (_main.get("_shell") as Shell).outliner
	var tabs: Dictionary = parts.get("tabs")
	var tall: float = parts.size.y
	await _tap(tabs.get("Model"))
	await _frames(20)
	var body: Control = parts.get("body") as Control
	_check("%s: Model shows the model tree in the sheet, as tall as it was (%.0f, then %.0f)" % [theme, tall,
		parts.size.y], body.is_ancestor_of(tree) and tree.is_visible_in_tree()
		and absf(parts.size.y - tall) <= 1.0 and (tabs.get("Model") as Button).button_pressed)
	await _picture(theme, "parts_model")
	await _tap(tabs.get("Steps"))
	await _frames(20)
	var rows: Array = _phone.find_children("step_row_*", "Button", true, false).filter(func(node: Node) -> bool:
		return (node as Control).is_visible_in_tree())
	_check("%s: Steps lists the model's steps, a row each (%d)" % [theme, rows.size()],
		rows.size() > 0 and not body.is_ancestor_of(tree))
	await _picture(theme, "parts_steps")
	await _tap(tabs.get("Parts"))
	await _frames(20)
	_check("%s: Parts shows the browser again, the tree home" % theme, _phone.browser.is_visible_in_tree()
		and tree.get_parent() is PanelStack and (tree.get_parent() as PanelStack).sections().has(tree))


## More as a menu: its first rows, the menus, Settings and Account.
func _more_rows(theme: String, more: Control) -> void:
	var list: Control = null
	for node: Node in more.find_children("*", "VBoxContainer", true, false):
		if node.get_parent() is ScrollContainer:
			list = node
			break
	var order: Array = []
	var bad: Array = []
	for child: Node in list.get_children():
		if child is HSeparator:
			order.append("|")
			continue
		var row := child as Button
		if row == null:
			continue
		order.append(str(row.get_meta("command", row.get_meta("section", row.name))))
		if row.theme_type_variation != &"ListRow" or row.icon == null or row.get_global_rect().size.y / _k < 43.5:
			bad.append(row.name)
	var first: Array = ["save", "recent", "palette"]
	if _upright():
		first.append("fit")
	first.append("simple_mode")
	var menus: Array = ["File", "Edit", "View", "Build", "Tools", "Help"]
	var wanted: Array = first + ["|"] + menus + ["|", "settings", "account"]
	_check("%s: More's rows, as a menu's: %s" % [theme, order], order == wanted
		or order == first + ["|"] + menus + ["|", "settings"])
	_check("%s: each a ListRow a fingertip tall with its picture%s" % [theme, "" if bad.is_empty() else ": not %s" % [bad]],
		bad.is_empty())
	var chevrons: Array = list.find_children("Chevron", "TextureRect", true, false).map(
		func(node: Node) -> String: return str(node.get_parent().name))
	_check("%s: a chevron on Open recent and the menus only (%s)" % [theme, chevrons],
		chevrons.has("quick_recent") and chevrons.size() == menus.size() + 1)
	var named: Dictionary = _phone.controls_by_name()
	_check("%s: no Share in More (the top bar has it), Settings by its old name" % theme,
		not named.has("phone_quick_share") and named.get("phone_sheet_more_settings") is Button)
	# File opens its rows under it.
	await _tap(named.get("phone_section_file"))
	await _frames(20)
	var opened: Dictionary = _phone.controls_by_name()
	_check("%s: File opens its rows under it (Save as… %s)" % [theme, "listed" if opened.has("phone_row_save_as") else "missing"],
		opened.has("phone_row_save_as"))
	await _picture(theme, "more_file")
	await _tap(opened.get("phone_section_file"))
	await _frames(20)


## At Interface size [param size], Settings (its list and each section),
## More and Parts each inside the window's width.
func _wide_at(size: float) -> void:
	await _scale_to(size)
	_k = Phone.per_point(root)
	var screen: Rect2 = root.get_visible_rect()
	var label: String = "%d%%" % roundi(size * 100.0)
	print("\n  at %s, %s units, %.2f units a point" % [label, screen.size, _k])
	var shell: Shell = _main.get("_shell") as Shell
	shell.run("settings")
	await _frames(40)
	var controls: Control = _main.get("_controls_made") as Control
	var held: BwPanel = BwPanel.of(controls) if controls != null else null
	var dialog: BwDialog = held.dialog if held != null else null
	if _check("%s: Settings open (%s)" % [label, "a sheet" if dialog is BwSheet else "a dialog"],
			dialog != null and dialog.is_shown()):
		_inside(label, "Settings' list", dialog)
		await _picture("dark", "settings_%d" % roundi(size * 100.0))
		for section: Array in ControlsDialog.SECTIONS:
			controls.call("_show_section", str(section[0]))
			await _frames(20)
			_inside(label, "Settings, %s" % section[1], dialog)
			if section[0] == "look":
				await _picture("dark", "settings_look_%d" % roundi(size * 100.0))
		controls.call("_show_section", "" if bool(controls.call("_on_phone")) else "general")
		await _frames(6)
		dialog.close(BwDialog.Result.DISMISSED)
		await _frames(20)
	await _tap(_phone.controls_by_name().get("phone_more"))
	await _frames(20)
	var more: Control = _phone.get("_more")
	_inside_sheet(label, more)
	await _picture("dark", "more_%d" % roundi(size * 100.0))
	more.call("close")
	await _frames(6)
	await _tap(_phone.controls_by_name().get("phone_parts"))
	await _frames(30)
	var parts: Control = _phone.get("_parts")
	_inside_sheet(label, parts)
	await _picture("dark", "parts_%d" % roundi(size * 100.0))
	if not _phone.wide:
		parts.call("close")
		await _frames(6)


## Every control shown in [param dialog] inside the window's width.
func _inside(label: String, what: String, dialog: BwDialog) -> void:
	var across: float = root.get_visible_rect().size.x
	var past: Array = []
	var seen: int = 0
	for node: Node in dialog.find_children("*", "Control", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree() or control.size.x <= 0.0 \
				or control.get_parent() is CanvasLayer:
			continue
		var at: Rect2 = control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
		# The dim and the frame behind it are the window's own size.
		if control.name in [&"Root", &"Scrim", &"Frame"]:
			continue
		seen += 1
		if at.position.x < -0.5 or at.end.x > across + 0.5:
			# The innermost first: what holds the sheet wide, not its frame.
			var inner: bool = true
			for child: Node in control.get_children():
				if child is Control and (child as Control).is_visible_in_tree():
					inner = false
			var said: String = "%s(%s) %.0f..%.0f" % [control.name, control.get_class(), at.position.x, at.end.x]
			if inner:
				past.push_front(said)
			else:
				past.append(said)
	_check("%s: %s, %d controls, none past the window's %.0f across%s" % [label, what, seen, across,
		"" if past.is_empty() else ": " + ", ".join(past.slice(0, 5))], seen > 3 and past.is_empty())


func _inside_sheet(label: String, sheet: Control) -> void:
	var across: float = root.get_visible_rect().size.x
	var past: Array = []
	for node: Node in sheet.find_children("*", "Control", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree() or control.size.x <= 0.0:
			continue
		var at: Rect2 = control.get_global_rect()
		# What a list that scrolls clips is not past the window; what a holder
		# clips because it was laid out wider than the holder is.
		var clipped: bool = false
		var up: Node = control.get_parent()
		while up != null and up != sheet:
			if up is ScrollContainer and not (up as Control).get_global_rect().grow(0.5).encloses(at):
				clipped = true
				break
			up = up.get_parent()
		if clipped:
			continue
		if at.position.x < -0.5 or at.end.x > across + 0.5:
			past.append("%s %.0f..%.0f" % [control.name, at.position.x, at.end.x])
	_check("%s: %s inside the window's %.0f across%s" % [label, sheet.get("title"), across,
		"" if past.is_empty() else ": " + ", ".join(past.slice(0, 5))],
		bool(sheet.call("is_open")) and past.is_empty())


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


func _pts(size: Vector2) -> String:
	return "%.0f x %.0f points" % [size.x / _k, size.y / _k]


func _r(rect: Rect2) -> String:
	return "(%.0f, %.0f, %.0f x %.0f)" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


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
	print("\n%s" % ("phonelook2: the phone is its drawn target" if _failures == 0
		else "phonelook2: %d FAILED" % _failures))
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
