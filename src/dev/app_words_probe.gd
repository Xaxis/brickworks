## The app's words, said one way (uxfixC, 12-08; uxaudit3 item 6): no
## unfilled {placeholder} anywhere, and no second spelling of a part, a
## colour or a count. The walk found the Turn picker's tooltip reading "How
## far {rotate_held} and the Rotate tool turn a selection", a part spelled
## "Brick 2×4", "Brick 2 x 4" and "Brick 2 × 4", a colour "Red", "LEGO® Bright
## Red" and "Dark Grey (8)", and one act "All 90 colours", "All 320" and "All
## colours".
##
## The app opened on its model, then a part in hand, a part chosen, the
## timeline, the Parts list and the All colours picker, each read whole:
## every control's text, tooltip, placeholder and name read aloud, every
## menu's rows and their tooltips, and every command's words and help.
##
##   godot --headless --path . --script src/dev/app_words_probe.gd
extends SceneTree

var _main: Node
var _failures: int = 0
var _read: int = 0
## Each fault once: where, and what it said.
var _faults: Dictionary = {}

## An unfilled token of Keymap's ({rotate_held}, {fit|…}).
var _token := RegEx.create_from_string("\\{[a-z0-9_]+(\\|[^}]*)?\\}")
## LDraw's size written apart, " x " between two numbers: the one name
## writes it 2×4 (PartWords.english).
var _apart := RegEx.create_from_string("\\d x \\d")
## A count on the colours' act ("All 90 colours", "All 320").
var _counted := RegEx.create_from_string("^All [0-9,]+( colours)?$")


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _run() -> void:
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	Account._clear()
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
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	var shell: Shell = _main.get("_shell")
	var library: PartLibrary = _main.get("_library")
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
	if world.brick_count() <= 20:
		_main.call("_open", ProjectSettings.globalize_path("res://models/car.ldr"))
		for _n: int in 600:
			await process_frame
			if world.brick_count() > 20:
				break
	await _frames(20)
	if not _check("the model is up (%d parts)" % world.brick_count(), world.brick_count() > 0):
		_finish()
		return

	# The one name of a part and a colour: what a second spelling of each
	# part and colour in the model would read.
	var seconds: Dictionary = {}  ## a second spelling -> the one name
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		var one: BrickWorld.Brick = brick as BrickWorld.Brick
		if one == null:
			continue
		var info: PartLibrary.PartInfo = library.parts.get(one.part_id)
		if info != null:
			var named: String = PartWords.shown(info.name, info.id)
			for other: String in [Inventory._tidy(info.name), named.replace("×", " × ")]:
				if other != named and _apart_size(other):
					seconds[other] = named
		var colour: PartLibrary.BrickColor = library.color(one.color_code)
		if colour != null:
			var said: String = PartsDock.colour_said(colour)
			seconds["%s (%d)" % [said, colour.code]] = said
			if not colour.lego_name.is_empty() and colour.lego_name != said:
				seconds["LEGO® %s" % colour.lego_name] = said
	_check("%d second spellings to look for, of the model's parts and colours" % seconds.size(),
		seconds.size() > 4)
	print("    e.g. %s" % ", ".join(seconds.keys().slice(0, 4)))

	_read_all("the studio with the model", seconds)
	_read_commands(shell)

	# A part in hand: the status line names it ("Placing Brick 2×4").
	builder.held_part = "3001"
	(_main.get("_verbs") as EditVerbs).set_mode("place")
	await _frames(6)
	var placing: String = (_main.get("_verbs") as EditVerbs).hint()
	_check("the status line names the part in hand as its tile does: \"%s\"" % placing.left(60),
		placing.contains("Brick 2×4"))
	_read_all("a part in hand", seconds)
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	builder.held_part = ""

	# A part chosen: the inspector's name and colour.
	var first: int = -1
	for id: Variant in (world.get("_bricks") as Dictionary).keys():
		first = int(id)
		break
	builder.select_bricks([first], false)
	await _frames(10)
	_read_all("a part chosen", seconds)

	# The timeline, its step's parts said.
	shell.run("timeline")
	await _frames(20)
	_read_all("the timeline", seconds)
	shell.run("timeline")
	await _frames(6)

	# The Parts list, its rows.
	shell.run("parts_list")
	await _frames(40)
	_read_all("the Parts list", seconds)
	var list: Control = _main.get("_inventory_made")
	if list != null:
		list.visible = false
	await _frames(6)
	builder.clear_selection()

	# The parts browser: its search and the line under it count the same.
	var dock: Control = _main.call("parts_dock")
	var search: LineEdit = dock.get("_search")
	var status: String = _said_under(dock)
	var counted: String = search.placeholder_text.trim_prefix("Search ").trim_suffix(" parts")
	_check("the search and the list under it count the parts once: \"%s\" over \"%s\"" % [
		search.placeholder_text, status], status.begins_with(counted + " parts"))
	_check("...and say what is folded as people say it: \"%s\"" % status,
		not status.contains("variants folded"))

	_check("%d words read, %d faults" % [_read, _faults.size()], _faults.is_empty())
	for fault: String in _faults.keys().slice(0, 40):
		print("    %s" % fault)
	_finish()


## Whether [param text] writes a size apart ("2 x 4", "2 × 4").
func _apart_size(text: String) -> bool:
	return RegEx.create_from_string("\\d [x×] \\d").search(text) != null


## The parts browser's line under its search.
func _said_under(dock: Node) -> String:
	for name: String in ["_status", "_said", "_line"]:
		var label: Variant = dock.get(name)
		if label is Label:
			return (label as Label).text
	return ""


## Every word under the window read, the faults kept by [param state].
func _read_all(state: String, seconds: Dictionary) -> void:
	_read_node(root, state, seconds)


func _read_node(node: Node, state: String, seconds: Dictionary) -> void:
	if node is Control:
		var control := node as Control
		var words: Array[String] = [control.tooltip_text, str(control.accessibility_name)]
		if control is Label:
			words.append((control as Label).text)
		elif control is Button:
			words.append((control as Button).text)
		elif control is LineEdit:
			words.append((control as LineEdit).placeholder_text)
		elif control is RichTextLabel:
			words.append((control as RichTextLabel).get_parsed_text())
		# A label hidden is read too: what it says is shown as it shows.
		for said: String in words:
			_judge(said, state, _path(control), seconds)
	elif node is PopupMenu:
		var menu := node as PopupMenu
		for at: int in menu.item_count:
			_judge(menu.get_item_text(at), state, _path(menu), seconds)
			_judge(menu.get_item_tooltip(at), state, _path(menu), seconds)
	for child: Node in node.get_children():
		_read_node(child, state, seconds)


func _read_commands(shell: Shell) -> void:
	for name: String in shell.commands.names():
		var command: Commands.Command = shell.command(name)
		if command == null:
			continue
		_judge(command.words, "the commands", "command " + name, {})
		_judge(command.tip, "the commands", "command " + name, {})
	for item: String in Commands.BAR_ITEMS:
		_judge(Keymap.filled(str(Commands.BAR_ITEMS[item][1]), true), "the commands", "bar " + item, {})


func _judge(said: String, state: String, where: String, seconds: Dictionary) -> void:
	if said.is_empty():
		return
	_read += 1
	var found: RegExMatch = _token.search(said)
	if found != null:
		_faults["%s: %s says %s (\"%s\")" % [state, where, found.get_string(), said.left(80)]] = true
	if _apart.search(said) != null:
		_faults["%s: %s writes a size apart (\"%s\")" % [state, where, said.left(80)]] = true
	if _counted.search(said.strip_edges()) != null or said.contains("variants folded"):
		_faults["%s: %s counts the colours' act (\"%s\")" % [state, where, said.left(80)]] = true
	for other: String in seconds:
		if said.contains(other):
			_faults["%s: %s says \"%s\", the app's name being \"%s\"" % [state, where, other,
				seconds[other]]] = true


func _path(node: Node) -> String:
	var out: String = str(node.name)
	var up: Node = node.get_parent()
	for _n: int in 3:
		if up == null or up == root:
			break
		out = str(up.name) + "/" + out
		up = up.get_parent()
	return out


func _finish() -> void:
	print("")
	print("  %s  app_words: %d failed" % ["ok  " if _failures == 0 else "FAIL", _failures])
	if _main != null:
		_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
