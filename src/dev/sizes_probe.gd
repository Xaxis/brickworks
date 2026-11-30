## Every studio screen at one size: does it fit and read on this phone or
## tablet, held this way round? (phonesizes, 2026-11-30)
##
##   godot --path . --resolution 390x844 --script src/dev/sizes_probe.gd
##   PROBE_SIZE=844x390 tools/probe.sh sizes_probe -- --shots=DIR --json=FILE
##
## The owner, 11-30, after the studio in Safari on their iPhone: "it is
## really clunky, please do a round of improvements or whatever it takes to
## get it working beautifully in all scenarios and devices". dialogs_430 and
## dialogs_768 hold More's dialogs to a fingertip at two sizes; nothing held
## the rest of the studio, Simple, a phone on its side, a tablet either way
## or an iPad's split view.
##
## Laid out as a browser of the window's size lays the studio out (Phone: a
## phone where the short side is under 600 points, a tablet to 1100; an
## iPad's 507-point split view is a phone), at a browser's scale, every
## screen, sheet, panel and dialog of Full and of Simple is opened as its
## row or button opens it, and each is read through the app's own phone
## audit (Main._phone_audit, which dialogs_flow reads in a browser) and a
## walk of what is drawn:
##   small   targets under 44 points across or down
##   off     targets or text off the screen
##   tiny    text under 12 points
##   cut     words wider than their room, or more lines than are shown
##   seen    how much of the screen the model has while it is up, in %
##   reach   the main actions of a screen out of a thumb's reach: on a phone
##           held upright the top quarter of the screen, on its side
##           further than 40% of the width from both edges
## A line per screen, the counts in --json=FILE, a picture of each in
## --shots=DIR. --only=a,b runs those screens. --bar exits non-zero when any
## screen has a small, off, tiny or cut count, or a phone's sheet leaves the
## model under a fifth of the screen with no way to see it.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
## Half a point under a fingertip, as dialogs_flow reads 44.
const LEAST := Phone.TARGET - 0.5
const LEAST_TEXT := Phone.LEAST_TEXT - 0.05

var _main: Node
var _phone: Control
var _shell: Shell
var _builder: Builder
var _world: BrickWorld
var _shots: String = "user://sizes"
var _json: String = ""
var _only: PackedStringArray = PackedStringArray()
var _bar: bool = false
var _rows: Array = []
var _size: Vector2i
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("sizes_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--json="):
			_json = arg.trim_prefix("--json=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
		elif arg == "--bar":
			_bar = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_size = DisplayServer.window_get_size()
	var short: float = float(mini(_size.x, _size.y))
	# As a browser this size lays it out (Phone._wanted, with a finger).
	Phone._on = 1
	Phone._wide = short >= Phone.NARROW
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	# The browser's scale from the start, as Main finds it there before it
	# builds: what is sized once from it (the parts bin's zoom) was sized at
	# the desktop's scale when this was set after (26-point tiles' buttons).
	# A build without Main.scaled_as_web (pre261) is measured as after a
	# turn: the bin made at one scale, shown at another.
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	print("sizes_probe: Main scaled as a browser from the start: %s" % str(main_script.get("scaled_as_web")))
	var across: float = Room.across()
	var down: float = Room.down()
	var factor: float = Phone.tablet_factor(across, down) * ShellPrefs.interface_size() \
		if Phone.wide() else main_script.sized_factor(across, down, true, ShellPrefs.interface_size(), true)
	root.content_scale_factor = factor
	await process_frame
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
	_phone = _main.get("_phone")
	if _phone != null:
		_phone.set("holds_scale", true)
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	root.content_scale_factor = factor
	await _frames(30)
	_shell = _main.get("_shell")
	_builder = _main.get("_builder")
	_world = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	store.keeps = false
	print("sizes_probe: a %d x %d window laid out as a %s, %.3f units to the point" % [_size.x, _size.y,
		"tablet" if Phone.wide() else "phone", Phone.per_point(root)])
	# The parts bin is drawn in points from the scale it was made at.
	var bin: PartsBin = _main.get("_bin")
	if bin != null:
		print("sizes_probe: the parts bin drawn %.3f units to its own, wanting %.3f" % [bin.zoom,
			Phone.per_point(root) * 1.12])
	if _phone == null:
		print("  FAIL  the phone's layout is made")
		quit(1)
		return
	# Something to build on, as a person has by now: a model of a few parts.
	if _world.brick_count() - store.scenery.size() < 3:
		_shell.run("new")
		await _frames(10)
	await _screens()
	_report()


## Each screen: opened as a person opens it, read, pictured, put away.
func _screens() -> void:
	await _screen("studio", func() -> void: pass, func() -> void: pass)
	await _screen("parts", func() -> void: _phone.call("_chose", "parts"), _put_away)
	if not Phone.wide():
		await _screen("parts_whole", func() -> void:
			_phone.call("_chose", "parts")
			await _frames(4)
			(_phone.get("_parts") as Control).call("open", "full"), _put_away)
	await _screen("colour", func() -> void: _phone.call("_chose", "colour"), _put_away)
	await _screen("more", func() -> void: _phone.call("_chose", "more"), _put_away)
	await _screen("more_file", func() -> void:
		_phone.call("_chose", "more")
		await _frames(4)
		var opened: Dictionary = _phone.get("_more_open")
		opened["File"] = true
		_phone.call("_fill_more"), _put_away)
	await _screen("part_menu", func() -> void:
		var brick: int = _a_part()
		if brick >= 0:
			_builder.select_brick(brick, false)
			await _frames(4)
		_phone.call("open_context", "2 x 4 brick"), _put_away)
	await _screen("selected", func() -> void:
		var brick: int = _a_part()
		if brick >= 0:
			_builder.select_brick(brick, false), func() -> void: _builder.clear_selection())
	await _screen("recent", func() -> void: _phone.call("_show_recent"), _put_away)
	await _screen("app_menu", func() -> void: _phone.call("_open_app_menu"), _put_away)
	# What More's rows open, as their rows run them (Shell.run).
	for name: String in ["palette", "save_as", "open", "versions", "share", "settings", "together",
			"export_3d", "instructions", "select_find", "panel_outliner", "panel_properties", "library",
			"render", "parts_list", "collection", "part_maker", "hidden_colours", "keys", "about",
			"clear", "floor_custom", "minifig", "account", "find_replace", "compare_sets", "mosaic",
			"brickify", "connector", "feedback", "timeline", "pose", "simulate", "measure", "cut",
			"stability", "comments", "printed_versions", "pattern", "step_to"]:
		if _shell.command(name) == null:
			continue
		await _screen(name, func() -> void:
			if name in ["printed_versions", "pattern"]:
				var brick: int = _a_part()
				if brick >= 0:
					_builder.select_brick(brick, false)
			_shell.run(name)
			# A picture or a 3D model to read is the browser's own picker on
			# the web (PickImage, MeshFilePicker): their FileDialog is the
			# desktop's, never shown on a phone, and not measured as one.
			if name in ["mosaic", "brickify"]:
				await _frames(4)
				for window: Window in root.get_embedded_subwindows():
					if window is FileDialog and window.visible:
						print("sizes_probe: %s's file dialog is the desktop's; the web opens the browser's picker" % name)
						window.hide(), _put_away.bind(name))
	# Simple, and what it opens.
	if _main.has_method("use_controls"):
		await _screen("simple", func() -> void: _main.call("use_controls", &"simple"), func() -> void: pass)
		var simple: Control = _main.get("_simple")
		if simple != null and simple.is_visible_in_tree():
			await _screen("simple_more_parts", func() -> void: simple.call("open_more", 0),
				func() -> void: simple.call("open_more", 0))
			await _screen("simple_more_colours", func() -> void:
				simple.call("open_more", SimpleMore.COLOUR_SHEET),
				func() -> void: simple.call("open_more", SimpleMore.COLOUR_SHEET))
			await _screen("simple_selected", func() -> void:
				var brick: int = _a_part()
				if brick >= 0:
					simple.call("_pick", [brick]), func() -> void: simple.call("_unchoose"))
			var share: Button = simple.call("button", "share")
			if share != null and share.is_visible_in_tree():
				await _screen("simple_share", func() -> void: share.pressed.emit(), _put_away)
			var menu: Button = _phone.get("_menu")
			if menu != null:
				await _screen("simple_menu", func() -> void: _phone.call("_open_app_menu"), _put_away)
		_main.call("use_controls", &"full")
		await _frames(10)


## A part of the model, not the baseplate, or -1.
func _a_part() -> int:
	var store: ModelStore = _main.get("_store")
	for brick: BrickWorld.Brick in _world.bricks():
		if not store.scenery.has(brick.id) and not brick.hidden:
			return brick.id
	return -1


## Everything a screen opened put away: the phone's sheets, the dialogs and
## menus over the window, and a panel its command shows run again.
func _put_away(name: String = "") -> void:
	for sheet: Node in (_phone.get("_sheets") as Array):
		if bool(sheet.call("is_open")):
			sheet.call("close", false)
	for window: Window in root.get_embedded_subwindows():
		if window.visible and not Tooltips.is_tooltip(window):
			window.hide()
	if not name.is_empty() and _shell.ticked(name) == 1:
		_shell.run(name)
	var column: Control = _main.get("_tool_column")
	if column != null and column.visible and name in ["pose", "simulate", "hidden_colours"]:
		_shell.run(name)
	for dock_name: String in ["_bin_dock", "_props_dock", "_chat_dock"]:
		var dock: SideDock = _main.get(dock_name)
		if dock != null and dock.is_open() and name in ["panel_outliner", "panel_properties"]:
			dock.set_open(false)
	# Compare's sheet, in no group of TouchSizing's before phonesizes: left
	# open, every screen after it was measured under it.
	var compare: Control = _shell.get("_compare")
	if compare != null and bool(compare.call("is_open")):
		compare.call("close", false)
	_builder.clear_selection()
	await _frames(6)


## Main's panels over the model shown now (TouchSizing's groups): a screen's
## own close leaves some open (Share, Settings, Compare sets), and each
## screen after it was measured under all of them.
func _panels_shown() -> Array:
	var out: Array = []
	for group: StringName in [TouchSizing.GROUP, TouchSizing.SIZED]:
		for node: Node in root.get_tree().get_nodes_in_group(group):
			var control := node as Control
			if control != null and control.is_visible_in_tree() and not out.has(control):
				out.append(control)
	return out


func _screen(name: String, open: Callable, close: Callable) -> void:
	if not _only.is_empty() and not _only.has(name):
		return
	var before: Array = _panels_shown()
	await open.call()
	await _frames(24)
	var row: Dictionary = _read(name)
	await RenderingServer.frame_post_draw
	var picture: String = ProjectSettings.globalize_path(_shots).path_join("%dx%d_%s.png" % [_size.x, _size.y, name])
	root.get_texture().get_image().save_png(picture)
	_rows.append(row)
	print("  %-20s small %3d  off %3d  tiny %3d  cut %3d  seen %3d%%  reach %d  %s" % [name, row["small"],
		row["off"], row["tiny"], row["cut"], row["seen"], row["reach"], str(row["dialogs"])])
	for kind: String in ["small_of", "off_of", "tiny_of", "cut_of", "reach_of"]:
		var some: Array = row[kind]
		if not some.is_empty():
			print("      %s: %s" % [kind.trim_suffix("_of"), "; ".join(some.slice(0, 8))
				+ (" and %d more" % (some.size() - 8) if some.size() > 8 else "")])
	await close.call()
	await _frames(4)
	# What the screen opened and its close left: hidden as its own close
	# button hides it, so the next screen is measured alone.
	for control: Control in _panels_shown():
		if before.has(control):
			continue
		if control.has_method("close") and control.get_method_argument_count("close") == 0:
			control.call("close")
		else:
			control.hide()
	await _frames(10)


## What one screen shows, counted.
func _read(name: String) -> Dictionary:
	var to_window: Transform2D = root.get_final_transform()
	var audit: Dictionary = _main.call("_phone_audit", to_window, 1.0)
	var small: Array = []
	var off: Array = []
	var tiny: Array = []
	for target: Dictionary in audit["targets"]:
		var box: Array = target["box"]
		if float(box[2]) < LEAST or float(box[3]) < LEAST:
			small.append("%s %sx%s" % [target["name"], box[2], box[3]])
		if bool(target["off"]):
			off.append("%s at %s" % [target["name"], str(box)])
	for text: Dictionary in audit["texts"]:
		if float(text["px"]) < LEAST_TEXT:
			tiny.append("\"%s\" %s" % [text["text"], text["px"]])
		if bool(text["off"]):
			off.append("\"%s\" at %s" % [text["text"], str(text["box"])])
	var cut: Array = []
	_find_cut(root, cut)
	var reach: Array = _out_of_reach(name)
	return {"screen": name, "small": small.size(), "off": off.size(), "tiny": tiny.size(),
		"cut": cut.size(), "seen": _model_seen(), "reach": reach.size(), "dialogs": audit["dialogs"],
		"small_of": small, "off_of": off, "tiny_of": tiny, "cut_of": cut, "reach_of": reach}


## Words drawn cut: a line wider than its room, or a wrapped label showing
## fewer lines than it has. In every window that shows.
func _find_cut(node: Node, out: Array) -> void:
	if node is Window and node != root and not (node as Window).visible:
		return
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	var control := node as Control
	if control != null and control.is_visible_in_tree() and control.size.x > 1.0:
		var said: String = _cut_of(control)
		if not said.is_empty():
			out.append(said)
	for child: Node in node.get_children(true):
		_find_cut(child, out)


func _cut_of(control: Control) -> String:
	var text: String = ""
	var font: Font = control.get_theme_font("font")
	var font_size: int = control.get_theme_font_size("font_size")
	var room: float = control.size.x
	var named: String = "%s %s" % [control.get_class(), control.name]
	if control is Label:
		var label: Label = control
		text = label.atr(label.text)
		if text.strip_edges().is_empty() or font == null:
			return ""
		room -= label.get_theme_stylebox("normal").get_minimum_size().x
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var need: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				font_size).x
			if need > room + 1.5:
				return "%s \"%s\" %.0f for %.0f" % [named, text.substr(0, 30), need, room]
		elif label.get_visible_line_count() < label.get_line_count():
			return "%s \"%s\" %d of %d lines" % [named, text.substr(0, 30), label.get_visible_line_count(),
				label.get_line_count()]
		return ""
	if control is Button and not control is OptionButton:
		var button: Button = control
		text = button.atr(button.text)
		if text.strip_edges().is_empty() or font == null or button.autowrap_mode != TextServer.AUTOWRAP_OFF:
			return ""
		room -= button.get_theme_stylebox("normal").get_minimum_size().x
		if button.icon != null and button.vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER \
				and button.icon_alignment != HORIZONTAL_ALIGNMENT_CENTER:
			var icon: float = float(button.icon.get_width())
			var most: int = button.get_theme_constant("icon_max_width")
			if most > 0:
				icon = minf(icon, float(most))
			room -= icon + float(button.get_theme_constant("h_separation"))
		var need: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if need > room + 1.5:
			return "%s \"%s\" %.0f for %.0f" % [named, text.substr(0, 30), need, room]
	return ""


## The share of the screen the model is drawn in, not under the interface:
## a grid of points, each in the model's view, under no control that takes
## a finger there and under no window.
func _model_seen() -> int:
	var view: Control = (_main.get("_marquee") as Node).get_parent() as Control
	var screen: Rect2 = root.get_visible_rect()
	var canvases: Array[Node] = []
	_main.call("_canvas_roots", root, canvases)
	canvases.sort_custom(func(a: Node, b: Node) -> bool:
		return (a as CanvasLayer).layer > (b as CanvasLayer).layer if a is CanvasLayer and b is CanvasLayer \
			else a is CanvasLayer)
	var windows: Array[Rect2] = []
	for window: Window in root.get_embedded_subwindows():
		if window.visible and not Tooltips.is_tooltip(window):
			var title: float = 0.0 if window.borderless else float(window.get_theme_constant("title_height"))
			windows.append(Rect2(Vector2(window.position) - Vector2(0, title),
				Vector2(window.size) + Vector2(0, title)))
	var across: int = 24
	var down: int = 40
	var seen: int = 0
	for i: int in across:
		for j: int in down:
			var at: Vector2 = screen.position + Vector2((i + 0.5) / across * screen.size.x,
				(j + 0.5) / down * screen.size.y)
			if not view.get_global_rect().has_point(at):
				continue
			var under: bool = false
			for rect: Rect2 in windows:
				if rect.has_point(at):
					under = true
					break
			if under or not str(_main.call("_covering", at, canvases)).is_empty():
				continue
			seen += 1
	return roundi(100.0 * seen / float(across * down))


## A screen's main actions out of a thumb's reach: the foot row's tools and
## the open sheet's Done on a phone, Simple's round buttons.
func _out_of_reach(_name: String) -> Array:
	var out: Array = []
	if Phone.wide():
		return out
	var screen: Rect2 = root.get_visible_rect()
	var upright: bool = screen.size.y > screen.size.x
	var named: Dictionary = _phone.call("controls_by_name")
	var simple: Control = _main.get("_simple")
	if simple != null and simple.is_visible_in_tree():
		named.merge(simple.call("controls_by_name"))
	for key: String in named:
		if not (key.begins_with("phone_") or key.begins_with("simple_")):
			continue
		var control: Control = named[key] as Control
		if control == null or not control.is_visible_in_tree() or not control is BaseButton:
			continue
		var at: Vector2 = control.get_global_rect().get_center()
		var far: bool = at.y < screen.size.y * 0.25 if upright \
			else minf(at.x, screen.size.x - at.x) > screen.size.x * 0.4
		# The header's own (the mark home, Menu, the name) are a page's, out
		# of reach on every site; the actions are what is counted.
		if far and not key in ["phone_home", "phone_app_menu", "phone_name", "phone_switch",
				"phone_assistant"] and not key.begins_with("phone_sheet") and not key.begins_with("phone_panel"):
			out.append(key)
	return out


func _report() -> void:
	var worst: Array = []
	for row: Dictionary in _rows:
		if int(row["small"]) + int(row["off"]) + int(row["tiny"]) + int(row["cut"]) > 0:
			worst.append(row["screen"])
	print("\nsizes_probe: %d screens at %d x %d, %d with a count: %s" % [_rows.size(), _size.x, _size.y,
		worst.size(), ", ".join(worst)])
	if not _json.is_empty():
		var file := FileAccess.open(_json, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify({"size": [_size.x, _size.y], "wide": Phone.wide(),
				"rows": _rows}, "\t"))
			file.close()
	if _bar and not worst.is_empty():
		_failures += worst.size()
	print("sizes_probe: %s" % ("all passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame
