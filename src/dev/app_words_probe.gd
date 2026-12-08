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
## LDraw's size written apart, " x " between two numbers, with its padding
## or without ("Brick  2 x  4", "Brick 2 x 4"): the one name writes it 2×4
## (PartWords.english).
var _apart := RegEx.create_from_string("\\d +x +\\d")
## LDraw's mark of its own kind of file left on a name: an alias's "=", a
## part not used alone's "~" ("=Tile 1 x 2", "~Spring").
var _marked := RegEx.create_from_string("(^|[ (\"'])[=~][A-Z][a-z]")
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
			# LDraw's as it pads it, tidied of its padding as the old tidy
			# did, and the one name with its size spaced out.
			for other: String in [info.name.strip_edges(), _squeezed(info.name),
					named.replace("×", " × ")]:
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

	# Beyond the main screens (words2, 12-08): the tools a session reads and
	# tells the person from, the reports and panels the tools menu opens.
	await _read_further(shell, first, seconds)
	builder.clear_selection()

	# The parts browser: its search and the line under it count the same.
	var dock: Control = _main.call("parts_dock")
	var search: LineEdit = dock.get("_search")
	var status: String = _said_under(dock)
	var whole: int = int(search.placeholder_text.trim_prefix("Search ").trim_suffix(" parts").replace(",", ""))
	var numbers: Array[int] = []
	for found: RegExMatch in RegEx.create_from_string("[0-9][0-9,]*").search_all(status):
		numbers.append(int(found.get_string().replace(",", "")))
	_check("the search names the whole catalogue (%d, the one count %d), and the line's two numbers add up to it: \"%s\""
		% [whole, int(dock.call("catalogue_count")), status],
		whole == int(dock.call("catalogue_count")) and whole > 20000 and numbers.size() >= 2
		and numbers[0] + numbers[1] == whole)
	_check("...and say what is folded as people say it: \"%s\"" % status,
		not status.contains("variants folded"))

	_check("%d words read, %d faults, in %d places" % [_read, _faults.size(), _places.size()], _faults.is_empty())
	# Each place once, by where it is and what is wrong, with how often and
	# one example: the list to mend.
	for place: String in _places:
		print("    %dx %s" % [int(_places[place][0]), place])
		print("        e.g. %s" % str(_places[place][1]))
	_finish()


## Whether [param text] writes a size apart ("2 x 4", "2 × 4", "2 x  4").
func _apart_size(text: String) -> bool:
	return RegEx.create_from_string("\\d +[x×] +\\d").search(text) != null


## LDraw's name with its padding squeezed out and its marks taken off, as
## the old tidy (Inventory._tidy, gone since words2) left it: "Brick 2 x 4".
func _squeezed(raw: String) -> String:
	var name: String = raw.strip_edges().lstrip("=~_|").strip_edges()
	while name.contains("  "):
		name = name.replace("  ", " ")
	return name


## The words a session reads and passes on (the MCP tools' answers, which
## the assistant's tools are), and the reports and panels the Tools menu
## opens, each read whole. A colour beside its number ("Red (4)") is a
## tool's argument there, as a part's number is, so only a part's second
## spelling and LEGO's name for a colour count in an answer.
func _read_further(shell: Shell, brick: int, seconds: Dictionary) -> void:
	var answers: Dictionary = {}
	for other: String in seconds:
		if not other.ends_with(")"):
			answers[other] = seconds[other]
	var tools := AppTools.new()
	tools.app = _main
	tools.assistant = _main.get("_assistant")
	var builder: Builder = _main.get("_builder")
	builder.select_bricks([brick], false)
	await _frames(4)
	for asked: Array in [["parts_list", {}], ["selection", {}], ["search_parts", {"query": "brick 2x4"}],
			["search_parts", {"like": "3001"}], ["find_parts_like", {"query": "a wheel"}],
			["weakest_joints", {"count": 6}], ["list_motions", {}], ["in_view", {}],
			["booklet_page", {"page": 2}], ["look_at_model", {}],
			["where_to_attach", {"part": "3001", "limit": 4}]]:
		# The window's tools (AppTools), else the designer's (the assistant's,
		# as a session's call reaches them through CommandSocket).
		var answer: Variant = null
		if tools.has(str(asked[0])):
			answer = await tools.run(str(asked[0]), asked[1])
		else:
			answer = await (_main.get("_assistant") as Assistant).use_tool(str(asked[0]), asked[1])
		var text: String = _text_of(answer)
		_check("%s answered (%d characters): \"%s\"" % [asked[0], text.length(),
			text.left(70).replace("\n", " / ")], not text.is_empty() and not text.begins_with("No tool called"))
		for line: String in text.split("\n", false):
			_judge(line, "the MCP tools", "tool %s" % asked[0], answers)
	builder.clear_selection()
	await _frames(4)
	# The reports a person opens from the Tools menu, read with the model.
	for name: String in ["stress", "weak_joints", "stability", "collection"]:
		if shell.command(name) == null:
			continue
		shell.run(name)
		await _frames(30)
		_read_all("the %s report" % name, seconds)
		shell.run(name)
		await _frames(10)


## An answer's words: a tool's text, or the text blocks beside its pictures.
func _text_of(answer: Variant) -> String:
	if answer is String:
		return answer
	if answer is Dictionary:
		return str((answer as Dictionary).get("text", JSON.stringify(answer)))
	if answer is Array:
		var out := PackedStringArray()
		for block: Variant in answer:
			if block is Dictionary and (block as Dictionary).has("text"):
				out.append(str(block["text"]))
			elif block is String:
				out.append(block)
		return "\n".join(out)
	return str(answer)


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
		_fault(state, where, "an unfilled %s" % found.get_string(), said)
	var apart: RegExMatch = _apart.search(said)
	if apart != null:
		# Each name once: what stands before the size ("Brick 2 x 4").
		var from: int = maxi(0, said.rfind(" ", maxi(0, apart.get_start() - 2)))
		from = maxi(0, said.rfind(" ", maxi(0, from - 1)))
		_fault(state, where, "a size written apart (\"%s\")"
			% said.substr(from, apart.get_end() - from).strip_edges(), said)
	var marked: RegExMatch = _marked.search(said)
	if marked != null:
		_fault(state, where, "LDraw's mark on a name (\"%s\")" % said.substr(marked.get_start(), 12).strip_edges(),
			said)
	if _counted.search(said.strip_edges()) != null or said.contains("variants folded"):
		_fault(state, where, "a count on the colours' act", said)
	for other: String in seconds:
		if said.contains(other):
			_fault(state, where, "a second spelling (\"%s\" for \"%s\")" % [other, seconds[other]], said)


## A fault kept, and its place counted: where it is (its node's path without
## the engine's numbers) and what is wrong.
func _fault(state: String, where: String, what: String, said: String) -> void:
	var key: String = "%s: %s: %s" % [state, where, what]
	_faults[key] = true
	var place: String = "%s: %s" % [_unnumbered.sub(where, "", true), what.get_slice(" (", 0)]
	if not _places.has(place):
		_places[place] = [0, "%s (\"%s\")" % [what, said.left(90).replace("\n", " / ")]]
	_places[place][0] = int(_places[place][0]) + 1


## Each place a fault is, once: [count, an example].
var _places: Dictionary = {}
var _unnumbered := RegEx.create_from_string("@[A-Za-z]+@\\d+")


## Where [param node] is, as its maker is found: the nearest script of the
## app's above it (or its own) and the node's own kind and name.
func _path(node: Node) -> String:
	var up: Node = node
	while up != null and up != root:
		var script: Script = up.get_script() as Script
		if script != null and script.resource_path.begins_with("res://src/") or \
				script != null and script.resource_path.begins_with("res://ui/"):
			break
		up = up.get_parent()
	var maker: String = up.get_script().resource_path.get_file() if up != null and up != root \
		and up.get_script() != null else "?"
	var own: String = str(node.name) if not str(node.name).begins_with("@") else node.get_class()
	return "%s › %s" % [maker, own]


func _finish() -> void:
	print("")
	print("  %s  app_words: %d failed" % ["ok  " if _failures == 0 else "FAIL", _failures])
	if _main != null:
		_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
