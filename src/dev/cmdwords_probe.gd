## Does every command say what it is, and what would let it run?
##
##   godot --headless --path . --script src/dev/cmdwords_probe.gd
##
## uxaudit4 item 8, on an empty model: "parts list" typed in Search commands
## and parts listed nine greyed rows before the one that could run; Parts
## list was two rows with two reasons (the step's box in the booklet and the
## model's list); History, greyed, said "Not now"; and a phone's More read
## "Tool: Select tool". Here the running registry, the made-up commands (the
## tools, the floors, the saved views) with the rest: no fault in it (two
## commands of one name, one that can be greyed and never says why), every
## command greyed on an empty model saying what would let it run, Search
## listing what can run before what cannot, and More's Tool rows each a
## tool's name. tests/test_commands.py holds what a file can say of it.
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	(_main.get("_store") as ModelStore).keeps = false
	_main.call("clear_model")
	for _n: int in 20:
		await process_frame
	_shell = _main.get("_shell")

	var faults: PackedStringArray = _shell.commands.faults()
	_check("the registry has no fault (%d): %s" % [faults.size(), "; ".join(faults.slice(0, 8))],
		faults.is_empty())

	# Every command greyed on an empty model says what would let it run.
	var greyed: int = 0
	var vague: Array[String] = []
	for named: String in _shell.commands.names():
		if _shell.can(named):
			continue
		greyed += 1
		var why: String = _shell.why_not(named)
		if why.is_empty() or why == "Not now" or why == "Not in this window":
			vague.append("%s \"%s\"" % [named, why])
	_check("on an empty model %d commands are greyed, each saying what would let it run%s" % [greyed,
		"" if vague.is_empty() else ": not " + ", ".join(vague)], greyed > 20 and vague.is_empty())
	_check("History greyed says \"%s\"" % _shell.why_not("history"),
		_shell.why_not("history") == "Nothing to undo or redo yet")
	_check("Render each saved view says \"%s\"" % _shell.why_not("render_views"),
		_shell.why_not("render_views") == "Save a view first with Save this view…")

	# One name a command: the model's Parts list and the step's.
	var model_list: String = _shell.command("parts_list").label()
	var step_list: String = _shell.command("booklet_parts").label()
	_check("Parts list is one command (\"%s\", the step's \"%s\")" % [model_list, step_list],
		model_list == "Parts list" and step_list == "Step parts list")

	# Search commands and parts: of the commands as well named by what was
	# typed (CommandPalette.names_it), what can run first, then the greyed;
	# a command named by it before one found only by its tooltip.
	var palette: CommandPalette = _shell.palette as CommandPalette
	for typed: String in ["parts list", "history", "lock", "save"]:
		var rows: Array[String] = palette.matches(typed)
		var words: PackedStringArray = CommandPalette.words_of(typed)
		var first_greyed: int = rows.size()
		var late: Array[String] = []
		var named_before: bool = true
		for at: int in rows.size():
			var named: bool = CommandPalette.names_it(words, int(palette.call("_score", words, rows[at])))
			if named and not named_before:
				late.append(rows[at] + " (named, after one that is not)")
			if named != named_before:
				# A group of its own begins: greyed ones above it are another's.
				first_greyed = rows.size()
			named_before = named
			if not _shell.can(rows[at]):
				first_greyed = mini(first_greyed, at)
			elif at > first_greyed:
				late.append(rows[at])
		_check("\"%s\": %d that can run, then %d greyed (%s)%s" % [typed, first_greyed,
			rows.size() - first_greyed, ", ".join(rows.slice(0, 5)),
			"" if late.is_empty() else "; after a greyed one: " + ", ".join(late)],
			not rows.is_empty() and late.is_empty())
	var parts: Array[String] = palette.matches("parts list")
	_check("\"parts list\" finds both lists, the model's before the step's (%s)" % ", ".join(parts),
		parts.has("parts_list") and parts.has("booklet_parts")
		and parts.find("parts_list") < parts.find("booklet_parts"))

	# A phone's More: Tools' rows under Tool are each a tool's name.
	var phone: PhoneShell = PhoneShell.new()
	phone.shell = _shell
	var tools: Array = []
	for menu: Array in Commands.touch_menus():
		if str(menu[0]) == "Tools":
			tools = phone.call("_menu_rows", menu[1] as Array, "")
	phone.free()
	var named: Dictionary = {}
	var prefixed: Array[String] = []
	for row: Array in tools:
		named[str(row[1])] = [str(row[0]), str(row[2])]
		if str(row[0]).contains(": "):
			prefixed.append(str(row[0]))
	_check("More's Tools: Select, Move and Zoom under Tool (%s, %s, %s), no row \"menu: words\"%s" % [
		named.get("mode_select", "?"), named.get("mode_move", "?"), named.get("mode_zoom", "?"),
		"" if prefixed.is_empty() else ": " + ", ".join(prefixed)],
		named.get("mode_select", []) == ["Select", "Tool"] and named.get("mode_move", []) == ["Move", "Tool"]
		and named.get("mode_zoom", []) == ["Zoom", "Tool"] and named.get("measure", []) == ["Measure", ""]
		and prefixed.is_empty())

	print("\n%s" % ("cmdwords: all passed" if _failures == 0 else "cmdwords: %d FAILED" % _failures))
	quit(1 if _failures else 0)


func _check(what: String, ok: bool) -> void:
	if ok:
		print("  ok    %s" % what)
		return
	_failures += 1
	print("  FAIL  %s" % what)
