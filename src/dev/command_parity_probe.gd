## Every place a command shows, read off the running app: each menu's rows
## (the menu bar, its submenus, the app's own menu), each toolbar button,
## each right-click menu's rows, every Find a command entry, every key, and
## the phone's bar and More's first tiles. Written as JSON for
## tools/command_parity.py, which holds a tree's places to another's: no
## command lost, none shown under two names, every key where it was
## (cmdregistry, 2026-12-06). And how long each menu, the toolbar and Find a
## command take to open, the frame they open in included.
##
##   godot --path . --resolution 1280x800 --script src/dev/command_parity_probe.gd -- --places=FILE
##
## It reads the app the same way before the command registry and after it
## (src/core/commands.gd, read by its path where it is), so one copy of it
## runs in both trees: the parity is of what a person meets, not of tables.
extends SceneTree

const BUDGET_MS := 50.0

var _failures: int = 0
var _main: Node
var _shell: Shell
var _out: Dictionary = {}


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


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	ShellPrefs.put("assistant", "on")
	ShellPrefs.put("assistant_offered", true)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = false
	_main.call("clear_model")
	_shell = _main.get("_shell")
	await _frames(20)
	var timing: Dictionary = {}
	_out["timing_ms"] = timing

	# The menu bar: every menu's rows and its submenus', as they open.
	var menus: Array = []
	for menu: Array in Shell.MENUS:
		var button: MenuButton = _shell.menu(str(menu[0]))
		var popup: PopupMenu = button.get_popup()
		var took: float = await _open_time(popup, button)
		timing["menu " + str(menu[0])] = took
		_rows(popup, str(menu[0]), menus)
		if str(menu[0]) in ["Edit", "Tools"]:
			await _picture("menu_" + str(menu[0]).to_lower())
		popup.hide()
		await _frames(2)
	var bar: ModelBar = _main.get("_bar")
	var app_menu: PopupMenu = bar.mark.get_popup()
	_rows(app_menu, ModelBar.NAME, menus)
	_out["menus"] = menus

	# The toolbar: each button, by the command it runs, and what it says.
	var toolbar: Toolbar = _shell.toolbar
	var buttons: Array = []
	var held: Dictionary = toolbar.get("_buttons")
	for name: String in held:
		var control: Control = held[name]
		buttons.append({"id": name, "name": _first_words(control.tooltip_text),
			"group": str(control.get_meta("group", ""))})
	_out["toolbar"] = buttons
	await _picture("window")
	# Made again from nothing, as the window first makes it. Since studio2
	# (12-07) that is the studio frame's tool bar: the registry's Toolbar above
	# is made only when something asks for its words, out of sight (buildlazy),
	# so timing it timed a bar no person waits for (reds9). A tree without the
	# frame makes the Toolbar, as it did.
	var frame: Node = _main.get("_frame") if "_frame" in _main else null
	var frame_bar: Node = frame.get("tool_bar") if frame != null and "tool_bar" in frame else null
	var started: int = Time.get_ticks_usec()
	var fresh: Control
	if frame_bar != null:
		fresh = (frame_bar.get_script() as GDScript).new()
		fresh.set("commands", frame_bar.get("commands"))
		fresh.set("shell", _shell)
	else:
		fresh = Toolbar.new()
		fresh.set("shell", _shell)
	fresh.visible = true
	_main.add_child(fresh)
	await RenderingServer.frame_post_draw
	timing["toolbar made"] = (Time.get_ticks_usec() - started) / 1000.0
	fresh.queue_free()
	await _frames(2)

	# The right-click menus: on a part, and where the app has them, on a
	# sub-assembly, a step and empty space.
	var contexts: Dictionary = {}
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	var where := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var id: int = world.add_brick("3001", 4, where)
	builder.register(id, "3001", where)
	builder.select_brick(id, false)
	await _frames(4)
	var kinds: Array = ["part"]
	var registry: GDScript = load("res://src/core/commands.gd") \
		if ResourceLoader.exists("res://src/core/commands.gd") else null
	if registry != null:
		kinds = (registry.get("CONTEXT") as Dictionary).keys()
		# Made ahead once the start settles (Shell._warm_contexts), as a
		# person's first right click finds them.
		for _wait: int in 600:
			if bool(_shell.get("contexts_made")):
				break
			await process_frame
		_check("the right-click menus are made ahead of the first right click",
			bool(_shell.get("contexts_made")))
		# One a frame, none taking a frame's 16 ms (self_attack, Time).
		var making: float = float(_shell.get("contexts_made_ms"))
		_check("...the longest made in %.1f ms of its frame (at most 16)" % making, making <= 16.0)
	for kind: String in kinds:
		started = Time.get_ticks_usec()
		if registry != null:
			_shell.call("open_context", Vector2(400, 300), kind)
		else:
			_shell.call("open_context", Vector2(400, 300))
		var popup: PopupMenu = _shell.get("_contexts")[kind] if registry != null else _shell.context
		await RenderingServer.frame_post_draw
		timing["menu on a " + kind] = (Time.get_ticks_usec() - started) / 1000.0
		var rows: Array = []
		_rows(popup, kind, rows)
		contexts[kind] = rows
		await _picture("menu_on_a_" + kind)
		popup.hide()
		await _frames(2)
	_out["context"] = contexts

	# Find a command: every entry, its words and where it says it lives.
	# Its first open makes it (a class loaded the first time it is asked for,
	# Later); then as a person opens it again.
	started = Time.get_ticks_usec()
	var palette: Window = _shell.palette
	palette.call("open")
	await RenderingServer.frame_post_draw
	timing["find a command, made"] = (Time.get_ticks_usec() - started) / 1000.0
	palette.hide()
	await _frames(4)
	started = Time.get_ticks_usec()
	palette.call("open")
	await RenderingServer.frame_post_draw
	timing["find a command"] = (Time.get_ticks_usec() - started) / 1000.0
	# Where an open's time goes: the order (every command's can), the rows,
	# and each command's own test, the slowest named.
	started = Time.get_ticks_usec()
	palette.call("matches", "")
	var ordering: float = (Time.get_ticks_usec() - started) / 1000.0
	started = Time.get_ticks_usec()
	palette.call("_fill")
	var filling: float = (Time.get_ticks_usec() - started) / 1000.0
	var slow: Array = []
	for named: String in palette.get("_order"):
		started = Time.get_ticks_usec()
		_shell.can(named)
		slow.append([(Time.get_ticks_usec() - started) / 1000.0, named])
	slow.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var total: float = 0.0
	for one: Array in slow:
		total += float(one[0])
	print("  Find a command's open: the order %.1f ms, the fill %.1f ms; every can %.1f ms, the slowest %s"
		% [ordering, filling, total, ", ".join(slow.slice(0, 5).map(func(o: Array) -> String:
			return "%s %.2f" % [o[1], o[0]]))])
	var entries: Array = []
	for named: String in palette.get("_order"):
		entries.append({"id": named, "name": palette.call("_words", named),
			"where": palette.call("where", named)})
	_out["palette"] = entries
	await _picture("find_a_command")
	# A synonym and a key, typed: "remove" finds Delete, "ctrl z" Undo.
	var field: LineEdit = palette.get("_field")
	for asked: Array in [["remove", "delete"], ["ctrl z", "undo"], ["bom", "parts_list"]]:
		field.text = str(asked[0])
		field.text_changed.emit(field.text)
		await _frames(2)
		var found: Array = palette.call("matches", str(asked[0]))
		_check("Find a command, \"%s\": %s first (%s)" % [asked[0], asked[1], ", ".join(found.slice(0, 3))],
			not found.is_empty() and found[0] == asked[1] or registry == null)
	await _picture("find_a_command_typed")
	palette.hide()
	await _frames(2)

	# Every key: its action, its words and the key it is now.
	var keys: Array = []
	for action: String in Keymap.actions():
		keys.append({"id": action, "words": Keymap.words(action), "key": Keymap.key_of(action)})
	_out["keys"] = keys

	# The phone's bar and More's first tiles, as the phone makes them.
	var phone_bar: Array = []
	for tool: Array in PhoneShell.TOOLS:
		phone_bar.append({"id": str(tool[0]), "name": str(tool[1])})
	_out["phone_bar"] = phone_bar
	# The tiles of one command each: PhoneShell.QUICK until uxfixI (12-09)
	# made More a grid of features and the list Commands.MORE_TILES, which
	# QUICK had only named. Read by name where the tree has it, so this one
	# copy still parses in both: a constant named in the code that a tree
	# lacks is a parse error, and the probe then checked nothing (reds9).
	var quick: Array = []
	var phone_made: Dictionary = (load("res://src/ui/phone_shell.gd") as GDScript).get_script_constant_map()
	if phone_made.has("QUICK"):
		quick = phone_made["QUICK"]
	elif registry != null:
		quick = registry.get_script_constant_map().get("MORE_TILES", [])
	_check("More's tiles of one command read off the tree (%d)" % quick.size(), not quick.is_empty())
	var tiles: Array = []
	for item: String in quick:
		var command: Variant = _shell.command(item)
		tiles.append({"id": item, "name": command.words if command != null else item})
	_out["more_tiles"] = tiles

	# Every command's record, where the tree has a registry.
	var commands: Array = []
	var by_name: Dictionary = _shell.get("_commands")
	for named: String in by_name:
		var command: Object = by_name[named]
		var record: Dictionary = {"id": named, "words": command.get("words")}
		for kept: String in ["short", "icon", "menu", "bar", "on", "phone", "modes", "group"]:
			if kept in command:
				record[kept] = command.get(kept)
		commands.append(record)
	_out["commands"] = commands
	if registry != null:
		var faults: PackedStringArray = _shell.get("commands").call("faults")
		_out["faults"] = faults
		_check("the registry's layout has no faults: %s" % "; ".join(faults), faults.is_empty())

	print("  %d commands, %d menu rows, %d toolbar buttons, %d right-click menus, %d Find a command entries, %d keys"
		% [commands.size(), menus.size(), buttons.size(), contexts.size(), entries.size(), keys.size()])
	for what: String in timing:
		_check("%s opens in %.1f ms (at most %.0f)" % [what, timing[what], BUDGET_MS],
			float(timing[what]) <= BUDGET_MS or what.ends_with(", made"))
	var path: String = _argument("--places")
	if not path.is_empty():
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(_out, " ", false))
		file.close()
		print("  places written to %s" % path)
	_finish()


## A popup opened as its button opens it, timed to the end of the frame it is
## first drawn in.
func _open_time(popup: PopupMenu, button: MenuButton) -> float:
	var started: int = Time.get_ticks_usec()
	button.show_popup()
	await RenderingServer.frame_post_draw
	var took: float = (Time.get_ticks_usec() - started) / 1000.0
	return took if popup.visible else -1.0


## Each row of [param popup] and of its submenus: its command (by the shell's
## ids), its words without the key written after them, and its menu's path.
func _rows(popup: PopupMenu, path: String, out: Array) -> void:
	if popup == null:
		return
	var ids: Array = _shell.get("_ids")
	for index: int in popup.item_count:
		if popup.is_item_separator(index):
			continue
		var sub: PopupMenu = popup.get_item_submenu_node(index)
		var text: String = popup.get_item_text(index).get_slice(Shell.KEY_AFTER, 0)
		if sub != null:
			# Open recent's saves and History's changes are no commands.
			if not str(sub.name) in ["recent", "history"]:
				_rows(sub, path + Keymap.INTO + text, out)
			continue
		var id: int = popup.get_item_id(index)
		if id < 0 or id >= ids.size():
			continue
		out.append({"id": ids[id], "name": text, "path": path})


## The window as drawn, popups and all, into --pictures=DIR as NAME.png.
func _picture(name: String) -> void:
	var folder: String = _argument("--pictures")
	if folder.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(folder)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))


## A tooltip's first words: the name before its key and its help.
static func _first_words(tip: String) -> String:
	return tip.get_slice("\n", 0).get_slice("   ", 0).strip_edges()


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _finish() -> void:
	if _failures == 0:
		print("command parity probe: all checks passed")
	else:
		print("command parity probe: %d checks failed" % _failures)
	quit(1 if _failures > 0 else 0)
