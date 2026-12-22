## Every surface a person can reach, pictured for one contact sheet (uxaudit,
## 12-07; the owner: "a masterful consistent clean elegant intuitive ui/ux").
## The frame with nothing, one part and many chosen; the left panel's Parts,
## Model and Steps; every top menu, the app's own and the right-click menus;
## the command search and the bell's list; every command that opens a dialog,
## a panel or a sheet (each the registry's, by its press's own function);
## each page of Settings; Simple's panels; a phone's and a tablet's sheets,
## the dock's by a tap on its button, so each is filled as a finger finds it
## (a sheet open with nothing in it, or a tap that opens none, FAILs the walk).
## Each is pictured whole, read (its face's corners, edge and fill, its type
## sizes, its buttons' roles) into DIR/rows.json, and put away as Escape or
## its close would. Nothing is answered, sent or saved.
##
##   PROBE_SIZE=1440x900 tools/probe.sh uxaudit_probe -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh uxaudit_probe -- --pictures=DIR --phone
##   PROBE_SIZE=1024x1366 tools/probe.sh uxaudit_probe -- --pictures=DIR --tablet
##   godot --path . --resolution 1440x900 --script src/dev/uxaudit_probe.gd -- --pictures=DIR
##
## --themes=dark,light (the default both), --only=a,b runs those commands
## alone, --parts=frame,menus,popovers,dialogs,settings,simple,sheets.
## tools/uxaudit_sheet.py lays the pictures of several runs out by kind.
extends SceneTree

var _main: Node
var _shell: Shell
var _bar: Node
var _out: String = ""
var _phone: bool = false
var _tablet: bool = false
var _themes: PackedStringArray = PackedStringArray(["dark", "light"])
var _parts: PackedStringArray = PackedStringArray(["frame", "menus", "popovers", "dialogs", "settings",
	"simple", "sheets", "start"])
var _only: PackedStringArray = PackedStringArray()
var _theme: String = "dark"
var _rows: Array = []
var _opened: int = 0
var _tried: int = 0
## Sheets a tap opened empty, or did not open: the walk's one verdict.
var _sheet_faults: int = 0
var _bricks_at_start: int = 0

## Commands that open something but whose words do not end in "…".
const EXTRA: Array[String] = ["keys", "about", "whats_this", "tour", "stability", "measure", "stress",
	"timeline", "parts_list", "collection_need", "pose", "stud_map", "panel_assistant", "history",
	"search_parts", "find_colour", "sound_settings"]
## Never pressed: they leave the app, open a link, end the tab or the window,
## or wipe the model before anything else is pictured (New is asked last).
const NEVER: Array[String] = ["quit", "restart", "close_tab", "website", "docs", "back_to_site",
	"beta_hub", "new_window", "full_screen", "import_io", "import_lxf", "import_mesh", "import_into",
	"new", "tour"]
## Toggles run again to put them back.
const TOGGLES: Array[String] = ["timeline", "stud_map", "stress", "measure", "panel_assistant",
	"split_view", "show_properties"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  uxaudit: needs a window (its pictures are the point)")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--phone":
			_phone = true
		elif arg == "--tablet":
			_tablet = true
		elif arg.begins_with("--themes="):
			_themes = arg.trim_prefix("--themes=").split(",")
		elif arg.begins_with("--parts="):
			_parts = arg.trim_prefix("--parts=").split(",")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
	if _out.is_empty():
		_out = OS.get_user_data_dir().path_join("uxaudit")
	DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	Account._clear()
	SaveTo.native = false
	ShellPrefs.put("photo_told", false)
	if _phone or _tablet:
		Phone._on = 1
		Phone._wide = _tablet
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
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	# Since the guided first build (12-07) a first visit is a bare baseplate
	# under the welcome: put away as its ✕ does, and the car opened, so every
	# surface is pictured over the model the sheet's before has (uxaudit2).
	await _frames(10)
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
		await _frames(6)
	if world.brick_count() <= 20:
		_main.call("_open", ProjectSettings.globalize_path("res://models/car.ldr"))
		for _n: int in 600:
			await process_frame
			if world.brick_count() > 20:
				break
	await _settle()
	_bricks_at_start = world.brick_count()
	if _bricks_at_start == 0:
		print("  uxaudit: SKIPPED, no model came up")
		quit(3)
		return
	var size: Vector2i = DisplayServer.window_get_size()
	print("uxaudit: a %d x %d window%s, %d parts, pictures in %s" % [size.x, size.y,
		", a phone" if _phone else ", a tablet" if _tablet else "", _bricks_at_start, _out])
	# Something in the bell, as a person would have after a while.
	Notices.post("uxaudit_opened", "Opened Car", "", Callable(), "61 parts")
	Notices.post("uxaudit_saved", "Saved on this device", "", Callable(), "")
	# The model as it opened, to open again before each theme's pass: Simple
	# and the timeline's commands can leave another model up.
	var start_file: String = ProjectSettings.globalize_path("user://uxaudit_start.mpd")
	_main.call("save_model", start_file)
	for theme: String in _themes:
		_theme = theme
		if world.brick_count() != _bricks_at_start:
			_main.call("_open", start_file)
			for _n: int in 300:
				await process_frame
				if world.brick_count() == _bricks_at_start:
					break
			(_main.get("_builder") as Builder).clear_selection()
		BwTheme.set_dark(self, theme == "dark")
		await _settle()
		if _only.is_empty():
			if "frame" in _parts:
				await _frame_states()
			if "menus" in _parts:
				await _menus()
			if "popovers" in _parts:
				await _popovers()
			if "settings" in _parts:
				await _settings()
		if "dialogs" in _parts:
			await _dialogs()
		if _only.is_empty():
			if "sheets" in _parts and (_phone or _tablet):
				await _sheets()
			if "simple" in _parts:
				await _simple()
			if "start" in _parts:
				await _welcome_back()
	var file := FileAccess.open(_out.path_join("rows.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(_rows, " "))
	file.close()
	print("")
	print("  ok   uxaudit: %d of %d surfaces opened and pictured (%s)" % [_opened, _tried, _out])
	if _sheet_faults > 0:
		print("  FAIL uxaudit: %d sheet(s) a person would meet broken (above)" % _sheet_faults)
	_main.queue_free()
	await process_frame
	quit(0 if _opened > 0 and _sheet_faults == 0 else 1)


# -- the frame ------------------------------------------------------------------


func _frame_states() -> void:
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	builder.clear_selection()
	await _settle()
	await _picture("frame", "nothing_selected", "The studio, nothing selected", null)
	var one: int = _some_id()
	if one >= 0:
		builder.select_bricks([one], false)
		_shell.run("mode_rotate")
		await _settle()
		await _picture("frame", "one_selected", "One part selected, Rotate on", null)
		_shell.run("mode_select")
		var ids: Array = []
		for brick: Variant in world.call("bricks"):
			ids.append(int(brick.get("id")))
			if ids.size() >= 6:
				break
		builder.select_bricks(ids, false)
		await _settle()
		await _picture("frame", "many_selected", "Six parts selected", null)
		builder.clear_selection()
		await _settle()
	var frame: Node = _main.get("_frame")
	var left: Node = frame.get("left") if frame != null else null
	if left != null and not _phone:
		for page: String in ["Model", "Steps"]:
			left.call("choose", page)
			await _settle()
			await _picture("frame", "left_" + page.to_lower(), "The left panel's " + page, null)
		left.call("choose", "Parts")
		await _settle()


# -- menus ----------------------------------------------------------------------


func _menus() -> void:
	var menus: Array = _shell.get("_menus")
	var index: int = 0
	for button: Variant in menus:
		var menu := button as MenuButton
		if menu == null:
			continue
		var popup: PopupMenu = menu.get_popup()
		if _phone or not menu.is_visible_in_tree():
			popup.popup(Rect2i(Vector2i(40, 80), Vector2i.ZERO))
		else:
			menu.show_popup()
		await _frames(10)
		await _picture("menu", "%02d_%s" % [index, menu.text.to_lower().replace(" ", "_")],
			"Menu " + menu.text, popup)
		popup.hide()
		await _frames(4)
		index += 1
	var mark: MenuButton = _bar.get("mark") if _bar != null else null
	if mark != null and mark.is_visible_in_tree():
		mark.show_popup()
		await _frames(10)
		await _picture("menu", "app", "The app's own menu (the mark)", mark.get_popup())
		mark.get_popup().hide()
		await _frames(4)
	var builder: Builder = _main.get("_builder")
	var room: Vector2 = root.get_visible_rect().size
	for kind: String in ["part", "empty"]:
		if kind == "part":
			var one: int = _some_id()
			if one >= 0:
				builder.select_bricks([one], false)
		else:
			builder.clear_selection()
		await _frames(4)
		_shell.open_context(room * 0.5, kind)
		await _frames(10)
		var shown: PopupMenu = _shell.call("_context_of", kind)
		if shown != null and shown.visible:
			await _picture("menu", "right_click_" + kind, "Right-click, " + kind, shown)
			shown.hide()
		await _frames(4)
	builder.clear_selection()


# -- popovers -------------------------------------------------------------------


func _popovers() -> void:
	await _open("popover", "palette", "Search commands and parts (Ctrl K)",
		func() -> void: _shell.run("palette"))
	var bell: Control = _bar.get("bell") if _bar != null else null
	if bell != null and bell.is_visible_in_tree():
		await _open("popover", "bell", "The bell's list", func() -> void: Notices.open_list(bell))


# -- every command that opens something -------------------------------------------


func _dialog_names() -> Array[String]:
	var names: Array[String] = []
	var commands: Dictionary = _shell.get("_commands")
	for name: String in commands:
		var words: String = str(commands[name].get("words"))
		if (words.ends_with("…") or name in EXTRA) and not name in NEVER:
			names.append(name)
	names.sort()
	if not _only.is_empty():
		names = []
		for name: String in _only:
			names.append(name)
	return names


func _dialogs() -> void:
	var builder: Builder = _main.get("_builder")
	for name: String in _dialog_names():
		if not _shell.can(name):
			var one: int = _some_id()
			if one >= 0:
				builder.select_bricks([one], false)
				await _frames(3)
		if not _shell.can(name):
			_rows.append({"kind": "dialog", "name": name, "theme": _theme, "result": "cannot run now"})
			print("  --   %s: cannot run now" % name)
			builder.clear_selection()
			continue
		var words: String = str((_shell.get("_commands") as Dictionary)[name].get("words"))
		await _open("dialog", name, words, func() -> void: _shell.run(name))
		if name in TOGGLES and _shell.can(name):
			_shell.run(name)
			await _frames(8)
		builder.clear_selection()
		await _back_to_the_model()


## The model as it was: a command that changed it (a mode left on, a part
## made) is taken back, so the next picture shows the same studio.
func _back_to_the_model() -> void:
	var world: BrickWorld = _main.get("_world")
	# Out of the timeline's steps, which a command may leave on.
	if _shell.can("step_close"):
		_shell.run("step_close")
		await _frames(6)
	for _n: int in 3:
		if world.brick_count() == _bricks_at_start:
			break
		_shell.run("undo")
		await _frames(6)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
		await _settle()
	_shell.run("mode_select")
	await _frames(4)


# -- Settings, each page ------------------------------------------------------------


func _settings() -> void:
	_shell.run("settings")
	await _settle()
	var controls: Node = _main.get("_controls")
	if controls == null:
		return
	var sections: Array = (controls.get_script() as Script).get_script_constant_map().get("SECTIONS", [])
	for section: Array in sections:
		controls.call("_show_section", str(section[0]))
		await _settle()
		await _picture("settings", str(section[0]), "Settings, " + str(section[1]), null)
	_shell.run("keys")
	await _settle()
	await _picture("settings", "keys", "Keys and controls", null)
	await _put_away_all()


# -- Welcome back ----------------------------------------------------------------------


## Welcome back (StudioStart), as a returning builder's start shows it with
## nothing saved here and Brickworks not answering (port 9, never the hosted
## API): Continue's empty row, and the quick build's and what came back's
## rows saying so with Retry. No walk reached it, and in light its Retry
## stood black and its words pale for a release (reds21).
func _welcome_back() -> void:
	var api: String = OS.get_environment("BRICKWORKS_API")
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_tried += 1
	var none: Array[ModelStore.Entry] = []
	_main.call("_welcome_back", none, false)
	var start: Control = _main.get("_studio_start") as Control
	# Its rows come once the asks have failed: a few frames on port 9.
	for _n: int in 300:
		await process_frame
		if start != null and start.find_children("StateError", "", true, false).size() >= 2:
			break
	await _settle()
	if start != null and start.is_visible_in_tree():
		_opened += 1
		await _picture("start", "welcome_back", "Welcome back, nothing saved, Brickworks not answering", start)
		start.call("close")
		await _frames(8)
	else:
		print("  --   welcome_back: not shown")
	if api.is_empty():
		OS.unset_environment("BRICKWORKS_API")
	else:
		OS.set_environment("BRICKWORKS_API", api)
	await _put_away_all()


# -- Simple --------------------------------------------------------------------------


func _simple() -> void:
	_main.call("use_controls", &"simple")
	await _settle()
	await _settle()
	await _picture("simple", "frame", "Simple, the frame", null)
	var simple: Node = _main.get("_simple")
	if simple != null:
		for what: int in [0, 5]:
			if simple.has_method("open_more"):
				await _open("simple", "more_%d" % what, "Simple, more of a row (%d)" % what,
					func() -> void: simple.call("open_more", what))
	_main.call("use_controls", &"full")
	await _settle()


# -- a phone's and a tablet's sheets ----------------------------------------------------


func _sheets() -> void:
	var phone: Node = _main.get("_phone")
	if phone == null:
		print("  --   no phone shell")
		return
	await _picture("sheet", "frame", "The phone's frame: top bar and dock", null)
	# The dock's sheets opened as a finger opens them, by a tap on the dock's
	# own button: its press fills the sheet first (PhoneShell._chose). Opened
	# bare (Sheet.open), Colour and More were pictured blank (polish1's light
	# walk, 12-08), a sheet no person meets.
	var dock: Dictionary = {"_parts": "parts", "_colours": "colour", "_more": "more"}
	for which: String in ["_parts", "_colours", "_more", "_context", "_recent"]:
		var sheet: Object = phone.get(which)
		if sheet == null:
			continue
		_tried += 1
		if which == "_context":
			var one: int = _some_id()
			if one >= 0:
				(_main.get("_builder") as Builder).select_bricks([one], false)
			phone.call("open_context", "")
		elif dock.has(which):
			# A tablet's Parts may stand open already: a tap would put it away.
			if not bool(sheet.call("is_open")):
				await _tap((phone.get("_tool_buttons") as Dictionary).get(dock[which]))
			await _settle()
			if not bool(sheet.call("is_open")):
				_sheet_faults += 1
				print("  FAIL the dock's %s, tapped, opened nothing" % dock[which])
				continue
		else:
			# Open recent as More's tile opens it, filled first.
			phone.call("_show_recent")
		await _settle()
		_opened += 1
		# A sheet with nothing in it is a fault a person would meet.
		var rows: int = (sheet.get("_list") as Node).get_child_count() if sheet.get("_list") != null else -1
		if rows == 0:
			_sheet_faults += 1
			print("  FAIL sheet %s: open with nothing in it" % which.trim_prefix("_"))
		await _picture("sheet", which.trim_prefix("_"), "Phone sheet " + which.trim_prefix("_"), sheet)
		if bool(sheet.call("is_open")):
			sheet.call("close", false)
		await _settle()
	(_main.get("_builder") as Builder).clear_selection()


# -- opening, picturing, putting away -------------------------------------------------


func _open(kind: String, name: String, words: String, opener: Callable) -> void:
	_tried += 1
	var before: Dictionary = _visible()
	opener.call()
	var shown: Array = []
	for _i: int in 90:
		await process_frame
		shown = _new_roots(before)
		if not shown.is_empty():
			break
	if shown.is_empty():
		await _settle()
		await _picture(kind, name, words + " (nothing new on screen)", null)
		print("  --   %s: nothing new on screen" % name)
		await _put_away_all()
		return
	await _settle()
	_opened += 1
	var top: Node = _biggest(shown)
	await _picture(kind, name, words, top)
	_key(KEY_ESCAPE)
	await _frames(10)
	if _is_up(top):
		await _close(top)
	await _put_away_all()


## Whatever is still up over the studio put away: a dialog, a popover, a sheet.
func _put_away_all() -> void:
	for _n: int in 4:
		var dialog: Variant = BwDialog.newest()
		if dialog != null and is_instance_valid(dialog):
			_key(KEY_ESCAPE)
			await _frames(8)
		else:
			break
	var controls: Node = _main.get("_controls")
	if controls is CanvasItem and (controls as CanvasItem).is_visible_in_tree() and controls.has_method("close"):
		controls.call("close")
	await _frames(6)


func _close(top: Variant) -> void:
	if not is_instance_valid(top):
		return
	# A side column a command brought out (Search the parts' left panel, the
	# inspector, the assistant), still out after Escape as it is for a person,
	# is folded as its chevron folds it. Hidden outright it stood open and
	# unseen with its rail gone too, no way back a person has: after Search
	# the parts english_left's later desk pictures had no left column at all
	# (polish7).
	var dock: SideDock = SideDock.of(top as Node) if top is Node else null
	if dock != null and _main.has_method("fold_side"):
		_main.call("fold_side", "left" if dock == _main.get("_bin_dock") else "right")
	elif top is Window:
		(top as Window).hide()
	elif top.has_method("close"):
		top.call("close")
	elif top is CanvasItem:
		(top as CanvasItem).visible = false
	await _frames(8)


func _picture(kind: String, name: String, words: String, top: Variant) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var tag: String = "%s_%s_%s" % [_size_tag(), _theme, kind]
	var file: String = "%s_%s.png" % [tag, name]
	var image: Image = root.get_texture().get_image()
	if image != null:
		image.save_png(_out.path_join(file))
	var row: Dictionary = {"kind": kind, "name": name, "words": words, "theme": _theme, "size": _size_tag(),
		"shot": file}
	if top != null and is_instance_valid(top):
		row.merge(_describe(top as Node))
	_rows.append(row)
	print("  ok   %s %s: %s" % [kind, name, file])


func _size_tag() -> String:
	var size: Vector2i = DisplayServer.window_get_size()
	return "%dx%d" % [size.x, size.y]


# -- reading what is up --------------------------------------------------------------


func _visible() -> Dictionary:
	var seen: Dictionary = {}
	var walk: Array[Node] = [root]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		for n: int in node.get_child_count(true):
			walk.append(node.get_child(n, true))
		if node == root:
			continue
		if node is Window:
			var window := node as Window
			if window.visible and not Tooltips.is_tooltip(window):
				seen[node.get_instance_id()] = node
		elif node is Control:
			var control := node as Control
			if control.is_visible_in_tree() and control.size.x >= 120 and control.size.y >= 40 \
					and (control is PanelContainer or control.get_script() != null):
				seen[node.get_instance_id()] = node
	return seen


func _new_roots(before: Dictionary) -> Array:
	var now: Dictionary = _visible()
	var fresh: Dictionary = {}
	for id: int in now:
		if not before.has(id):
			fresh[id] = now[id]
	var roots: Array = []
	for id: int in fresh:
		var node: Node = fresh[id]
		var up: Node = node.get_parent()
		var inside: bool = false
		while up != null:
			if fresh.has(up.get_instance_id()):
				inside = true
				break
			up = up.get_parent()
		if not inside:
			roots.append(node)
	return roots


func _biggest(nodes: Array) -> Node:
	var best: Node = nodes[0]
	var area: float = -1.0
	for node: Node in nodes:
		var r: Rect2 = _rect_of(node)
		var a: float = r.size.x * r.size.y + (1e9 if node is Window else 0.0)
		if a > area:
			area = a
			best = node
	return best


func _rect_of(node: Variant) -> Rect2:
	if not is_instance_valid(node):
		return Rect2()
	if node is Window:
		var w := node as Window
		return Rect2(Vector2(w.position), Vector2(w.size))
	if node is Control:
		return (node as Control).get_global_rect()
	return Rect2()


func _is_up(node: Variant) -> bool:
	if not is_instance_valid(node):
		return false
	if node is Window:
		return (node as Window).visible
	return (node as CanvasItem).is_visible_in_tree()


## A surface's look as its nodes say it: the face's box, the type sizes in
## it, its buttons and their roles, and its controls with a look of their own.
func _describe(top: Node) -> Dictionary:
	var d: Dictionary = {}
	d["class"] = top.get_class()
	var script: Script = top.get_script()
	d["script"] = script.resource_path.get_file() if script != null else ""
	var r: Rect2 = _rect_of(top)
	d["rect"] = [roundi(r.position.x), roundi(r.position.y), roundi(r.size.x), roundi(r.size.y)]
	if top is Window:
		d["panel"] = _box((top as Window).get_theme_stylebox("panel"))
	elif top is Control:
		var c := top as Control
		d["variation"] = str(c.theme_type_variation)
		d["panel"] = _box(c.get_theme_stylebox("panel") if c is PanelContainer
			else c.get_theme_stylebox("panel", "PanelContainer"))
	var sizes: Dictionary = {}
	var buttons: Array = []
	var frames: Array = []
	var walk: Array[Node] = [top]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		for n: int in node.get_child_count(true):
			walk.append(node.get_child(n, true))
		if not (node is Control) or not (node as Control).is_visible_in_tree():
			continue
		var control := node as Control
		var size: int = 0
		if node is Label:
			size = control.get_theme_font_size("font_size")
		elif node is RichTextLabel:
			size = control.get_theme_font_size("normal_font_size")
		elif node is Button or node is LineEdit:
			size = control.get_theme_font_size("font_size")
		if size > 0:
			sizes[str(size)] = int(sizes.get(str(size), 0)) + 1
		if node != top and node is PanelContainer:
			var box: StyleBox = control.get_theme_stylebox("panel")
			if box is StyleBoxFlat and ((box as StyleBoxFlat).border_width_top > 0
					or (box as StyleBoxFlat).bg_color.a > 0.0):
				frames.append({"at": str(top.get_path_to(node)).right(60),
					"variation": str(control.theme_type_variation), "box": _box(box)})
		if node is Button and not (node is OptionButton):
			var b := node as Button
			var words: String = b.text if not b.text.is_empty() else ("[" + b.tooltip_text.left(24) + "]")
			if words == "[]":
				continue
			var gr: Rect2 = b.get_global_rect()
			buttons.append({"t": words.left(40), "variation": str(b.theme_type_variation), "flat": b.flat,
				"w": roundi(gr.size.x), "h": roundi(gr.size.y), "font": b.get_theme_font_size("font_size"),
				"box": _box(b.get_theme_stylebox("normal"))})
	d["font_sizes"] = sizes
	d["buttons"] = buttons.slice(0, 40)
	d["frames"] = frames.slice(0, 20)
	return d


func _box(box: StyleBox) -> Dictionary:
	if box == null:
		return {}
	var d: Dictionary = {"class": box.get_class()}
	if box is StyleBoxFlat:
		var f := box as StyleBoxFlat
		d["bg"] = f.bg_color.to_html(true)
		d["radius"] = [f.corner_radius_top_left, f.corner_radius_top_right,
			f.corner_radius_bottom_right, f.corner_radius_bottom_left]
		d["border"] = f.border_width_top
		d["border_colour"] = f.border_color.to_html(true)
	return d


# -- helpers -----------------------------------------------------------------------


func _some_id() -> int:
	var world: Node = _main.get("_world")
	var all: Array = world.call("bricks")
	if all.is_empty():
		return -1
	return int(all[all.size() / 2].get("id"))


func _key(code: int) -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = pressed
		Input.parse_input_event(key)
	Input.flush_buffered_events()


## A finger's tap on [param control]'s middle, down and up, as phonelook2
## taps the dock.
func _tap(control: Control) -> void:
	if control == null or not control.is_visible_in_tree():
		return
	var at: Vector2 = root.get_final_transform() * (control.get_screen_transform() * (control.size * 0.5))
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = at
		touch.pressed = down
		Input.parse_input_event(touch)
		await _frames(4)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _i: int in count:
		await process_frame
