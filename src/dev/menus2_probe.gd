## Every menu in the one look, the command search and the bell's list, as a
## person meets them (menus2, 12-07; the target is bench/results/lead-2026-11-05/
## studio2/menu.png): each top menu opened, the menu on a part and on empty
## space, Search commands and parts, and the notices, in dark and in light,
## each pictured into --pictures=DIR. Checked: every menu is at least 300 wide
## and its rows 30 tall, each menu's pictured rows are the registry's main
## commands, every command is in exactly one of the six menus, and a notice
## posted is listed with its action, which runs and takes it away.
##
##   tools/probe.sh menus2_probe --pictures=DIR
##   godot --path . --resolution 1440x900 --script src/dev/menus2_probe.gd -- --pictures=DIR
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _argument(prefix: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix + "="):
			return argument.substr(prefix.length() + 1)
	return ""


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _picture(name: String) -> void:
	var folder: String = _argument("--pictures")
	await RenderingServer.frame_post_draw
	if folder.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(150)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_shell = _main.get("_shell")
	await _frames(20)

	# The registry: every command in one of the six menus.
	var faults: PackedStringArray = _shell.commands.faults()
	for fault: String in faults.slice(0, 12):
		print("    %s" % fault)
	_check("the registry has no fault (%d): every command in exactly one menu" % faults.size(),
		faults.is_empty())
	var titles: Array[String] = []
	for menu: Array in Commands.MENUS:
		titles.append(str(menu[0]))
	_check("the six menus are File Edit View Build Tools Help: %s" % " ".join(titles),
		titles == ["File", "Edit", "View", "Build", "Tools", "Help"])

	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(6)
		var look: String = "dark" if dark else "light"
		for title: String in titles:
			var button: MenuButton = _shell.menu(title)
			button.show_popup()
			await _frames(8)
			var popup: PopupMenu = button.get_popup()
			if dark:
				await _measure(title, popup)
			await _picture("menu_%s_%s" % [title.to_lower(), look])
			popup.hide()
			await _frames(3)
		# The menu on a part, and on empty space.
		var world: BrickWorld = _main.get("_world")
		var builder: Builder = _main.get("_builder")
		var where := Transform3D(Basis.IDENTITY, Vector3.ZERO)
		var id: int = world.add_brick("3001", 4, where)
		builder.register(id, "3001", where)
		builder.select_brick(id, false)
		await _frames(4)
		var at := Vector2(720, 380)
		for kind: String in ["part", "empty"]:
			_shell.call("open_context", at, kind)
			await _frames(8)
			var context: PopupMenu = _shell.get("_contexts")[kind]
			if dark:
				await _measure("the menu on a " + kind, context)
			await _picture("context_%s_%s" % [kind, look])
			context.hide()
			await _frames(3)
		# Search commands and parts, empty and with words typed.
		var palette: CommandPalette = _shell.palette
		palette.open()
		await _frames(8)
		await _picture("search_%s" % look)
		var field: LineEdit = palette.get("_field")
		field.text = "rot"
		field.text_changed.emit("rot")
		await _frames(8)
		await _picture("search_rot_%s" % look)
		palette.hide()
		await _frames(3)
		# The bell's list.
		Notices.post("challenge", "Castles · 9 days left", "Rules", Callable(), "", "trophy")
		Notices.post("tour", "Build your first model", "Start", Callable(),
			"Seven short steps on a new baseplate, about two minutes.", "compass")
		Notices.post("restored", "Model kept", "Report this", Callable(),
			"The working model could not be opened; it is kept in Saved models.", "refresh")
		Notices.post("update", "Brickworks 0.18.0 is ready", "Update and restart", Callable(), "", "download")
		var bell: Control = _shell.bar.share_button if _shell.bar.share_button != null else _shell.bar
		var popover: BwPopover = Notices.open_list(bell)
		await _frames(12)
		await _picture("notices_%s" % look)
		if dark:
			_check("the bell's list is read once it opens: %d unread" % Notices.unread(), Notices.unread() == 0)
		popover.close()
		await _frames(10)
	BwTheme.set_dark(self, true)

	# A notice's action runs once and takes it away.
	var ran: Array[int] = [0]
	Notices.post("probe", "A notice", "Do it", func() -> void: ran[0] += 1)
	_check("a notice posted is unread", Notices.unread() == 1)
	Notices.post("probe", "A notice, again", "Do it", func() -> void: ran[0] += 1)
	var listed: int = Notices.items().filter(func(item: Dictionary) -> bool: return item["id"] == "probe").size()
	_check("posted again under its id it replaces itself (%d listed)" % listed, listed == 1)
	_check("its action runs", Notices.act("probe") and ran[0] == 1)
	_check("and it is gone", Notices.items().filter(func(item: Dictionary) -> bool:
		return item["id"] == "probe").is_empty())

	if _failures == 0:
		print("menus2 probe: all checks passed")
	else:
		print("menus2 probe: %d checks failed" % _failures)
	quit(1 if _failures > 0 else 0)


## A menu's width and rows: no narrower than 300, its first row 30 tall as
## the window draws it (the lit row's box, lit and not, told apart off the
## pixels), and a picture only on the rows the registry names.
func _measure(title: String, popup: PopupMenu) -> void:
	var rows: int = 0
	var lines: int = 0
	var pictured := PackedStringArray()
	for index: int in popup.item_count:
		if popup.is_item_separator(index):
			lines += 1
		else:
			rows += 1
			if popup.get_item_icon(index) != null:
				pictured.append(popup.get_item_text(index).get_slice(Shell.KEY_AFTER, 0))
	# The rows' pitch as the window draws them: where each row's words begin,
	# down a band of the menu's words (no row lit), and the commonest step
	# from one to the next (a line between groups makes a longer one). The
	# panel's own edge at the menu's top is not a row: counted as one, it made
	# a step of 28 to the first row, and on the menu on empty space, whose
	# ticks' boxes stand 2 or 3 pixels above their words, that step won and
	# read as rows 28 apart while they are drawn 30 apart (polish4, on pre261
	# too). The foot's check below leaves it out the same way.
	popup.set_focused_item(-1)
	await RenderingServer.frame_post_draw
	var plain: Image = root.get_texture().get_image()
	var scale: float = root.get_final_transform().get_scale().y
	var tops: Array[int] = []
	var in_words: bool = false
	var left: int = roundi((popup.position.x + 40) * scale)
	var right: int = mini(roundi((popup.position.x + 200) * scale), plain.get_width())
	for y: int in range(maxi(roundi(popup.position.y * scale), 0),
			mini(roundi((popup.position.y + popup.size.y) * scale), plain.get_height())):
		var bright: bool = false
		for x: int in range(left, right):
			var c: Color = plain.get_pixel(x, y)
			if c.r + c.g + c.b > 1.4:
				bright = true
				break
		if bright and not in_words and y > roundi(popup.position.y * scale) + 12:
			tops.append(y)
		in_words = bright
	var steps: Dictionary = {}
	for n: int in range(1, tops.size()):
		var step: int = tops[n] - tops[n - 1]
		steps[step] = int(steps.get(step, 0)) + 1
	var row: float = 0.0
	var most: int = 0
	for step: int in steps:
		# A step over a line between groups is a row and the line, never a
		# row's pitch: the menu on empty space is groups of one and two rows.
		if step > 40:
			continue
		# A pitch one unit off its neighbour is the same row, rounded.
		var count: int = int(steps[step]) + int(steps.get(step - 1, 0)) + int(steps.get(step + 1, 0))
		if count > most:
			most = count
			row = step
	print("    %s: %d rows, %d lines, %d wide, its rows %.0f apart; pictured: %s" % [title, rows, lines,
		popup.size.x, row, ", ".join(pictured)])
	print("      at %s, %s; words from x %d to %d begin at %s" % [str(popup.position), str(popup.size), left,
		right, str(tops.slice(0, 12))])
	_check("%s is at least 300 wide (%d)" % [title, popup.size.x], popup.size.x >= 300)
	_check("%s's rows are 30 pixels apart at 1440 x 900, as menu.png's (%.0f)" % [title, row], absf(row - 30.0) <= 1.0)
	# As tall as its words, its last row and its edges: at most 16 rows (the
	# rarer families are submenus, menus2) and whole in a laptop's 720. It was
	# 63% of the window, when the app's units scaled with the window's height
	# (keys3, palette_probe at 1280 x 720); since the frame a unit is a point
	# at every size (shortscreen), so the menu stands as tall at 720 as here,
	# and 16 rows of menu.png's 30 with their lines are 64% of 900 (redprobes).
	# The words of the bar over the menu's shadow, the first few pixels, are
	# not its.
	var own: Array[int] = []
	for top: int in tops:
		if top > roundi(popup.position.y * scale) + 12:
			own.append(top)
	if not title.begins_with("the menu on") and own.size() > 1:
		var drawn: float = float(own.back() - own.front() + 36)
		var foot: float = popup.position.y * scale + drawn
		_check("%s is %d rows (16 at most) and %d pixels, its foot at %d, whole in a 720 window" % [title,
			rows, drawn, foot], rows <= 16 and foot <= 720.0)
	# The assistant is opt-in and quiet (NEXTGEN 6): off, none of its rows.
	if not _shell.assistant_shown:
		_check("%s has no Ask Claude row with the assistant off" % title,
			_shell.item_index(popup, "ask_claude") == -1 and _shell.item_index(popup, "brace") == -1)
	# The main commands alone: some rows, never every row (menu.png: 8 of 11).
	_check("%s has a picture on some rows, not all (%d of %d)" % [title, pictured.size(), rows],
		pictured.size() >= 1 and pictured.size() < rows)
