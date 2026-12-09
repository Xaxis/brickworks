## One grammar for what a screen reader says (uxfixM; uxaudit6 item 9):
##
##   godot --headless --path . --script src/dev/uxfixm_names_probe.gd
##   tools/probe.sh uxfixm_names_probe
##
## The studio as a person meets it (the car, a part selected, the parts
## browser searched for "2x4", two document tabs), then the Keys and
## controls list, Compare two sets, the Cable, hose or chain panel, Pattern
## and the left panel folded to its rail. Every control a person can operate
## is read as a screen reader hears it (a11y_names_probe's spoken), and a
## name fails that:
##   - is or ends in a glyph ("×", "+", "›", "Close Car: ×", "New tab: +");
##   - is a bare count ("+25": a tile's badge is part of the tile's name);
##   - says a key any way but "Name, Ctrl+Z" ("Undo   Ctrl+Z", "Hide the left
##     panel (Ctrl+[)", "Undo: Ctrl-Z", "turn the other way: shift-R");
##   - says itself twice ("Search commands and parts   Ctrl+K: Search
##     commands and parts");
##   - folds by any verb but Hide and Show ("Collapse Colours", "Unfold");
##   - is a Keys and controls row that starts lowercase;
##   - has no German (a name a screen reader alone hears, not a part's,
##     a colour's or a model's).
## Each name heard is printed once (SAID, tab-separated) for the sheet.
extends SceneTree

const NAMES := preload("res://src/dev/a11y_names_probe.gd")

var _failures: int = 0
var _main: Node
var _shell: Shell
var _de: Translation
var _colours: Dictionary = {}
var _said: Dictionary = {}
## kind -> lines, each fault found once.
var _faults: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _n: int in n:
		await process_frame


func _settle() -> void:
	await _frames(12)
	await create_timer(0.2).timeout
	await _frames(6)


func _run() -> void:
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://uxfixm_names_session.json"
	Account._clear()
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
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
	_shell = _main.get("_shell")
	var words: Language.Words = Language.Words.new(load("res://locale/de.po") as Translation)
	words.locale = "de"
	words.capitals = "de" in Language.CAPITALISED
	words.thousands = str(Language.THOUSANDS["de"])
	_de = words
	var library: PartLibrary = _main.get("_library")
	for code: int in library.colors:
		_colours[(library.colors[code] as PartLibrary.BrickColor).name] = true
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()

	# A part selected: the inspector's place and turn fields.
	var builder: Builder = _main.get("_builder")
	var bricks: Array = (world.get("_bricks") as Dictionary).values()
	_check("the car is open (%d parts)" % bricks.size(), not bricks.is_empty())
	if not bricks.is_empty():
		builder.select_brick((bricks[bricks.size() / 2] as BrickWorld.Brick).id, false)
	# The parts browser searched: tiles with their badges.
	var dock: Control = _main.get("_parts_dock")
	if dock != null and dock.has_method("search_for"):
		dock.call("search_for", "2x4")
	await _settle()
	_walk(root, "studio")

	for way: String in ["keys", "compare_sets", "flex", "pattern"]:
		await _open_and_walk(way)

	# The left panel and the inspector folded to their rails: the rails'
	# chevrons said.
	_shell.run("panel_left")
	await _settle()
	_walk(root, "left panel folded")
	_shell.run("panel_left")
	await _settle()

	print("")
	var kinds: Array = ["glyph", "count", "key", "twice", "fold", "keys row", "german"]
	var heard: int = _said.size()
	for kind: String in kinds:
		var lines: Array = _faults.get(kind, [])
		for line: String in lines:
			print("    %s: %s" % [kind, line])
		_check("%s: %d of %d names" % [{"glyph": "no name is or ends in a glyph",
			"count": "no bare count is a name of its own",
			"key": "every key is said \"Name, Ctrl+Z\"",
			"twice": "no name says itself twice",
			"fold": "folding is Hide and Show",
			"keys row": "every Keys and controls row starts with a capital",
			"german": "every name has German"}[kind], lines.size(), heard], lines.is_empty())
	_check("names heard: %d" % heard, heard > 200)
	print("uxfixm names probe: %s" % ("passed" if _failures == 0 else "%d checks failed" % _failures))
	quit(1 if _failures > 0 else 0)


func _open_and_walk(way: String) -> void:
	var before: int = _windows_up()
	if not _shell.run(way):
		print("  (%s cannot be run now)" % way)
		return
	await _settle()
	await _settle()
	_walk(root, way)
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(2)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await _settle()
	if _windows_up() > before:
		for window: Window in root.find_children("*", "Window", true, false):
			if window.visible and window is AcceptDialog:
				(window as Window).close_requested.emit()


func _windows_up() -> int:
	var count: int = 0
	for window: Window in root.find_children("*", "Window", true, false):
		if window.visible:
			count += 1
	return count


func _walk(node: Node, when: String) -> void:
	if node is Window and node != root and not (node as Window).visible:
		return
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Control:
		var control: Control = node
		if NAMES._operable(control) and control.size.x >= 1.0 and control.size.y >= 1.0:
			_judge(control, when)
	for child: Node in node.get_children(true):
		_walk(child, when)


static var _glyph_end := RegEx.create_from_string("(^|[\\s:])[×+›‹✕−]$")
static var _count := RegEx.create_from_string("^\\+?[0-9][0-9,.]*$")
static var _key_like := "(Ctrl|Shift|Alt|Cmd|ctrl|shift|alt|cmd|F[0-9]{1,2}|Esc|Tab|Space|Delete|Enter)"
static var _keys_wrong := RegEx.create_from_string(
	"\\S {3,}\\S|\\((Ctrl|Shift|Alt|Cmd)\\+|\\b(ctrl|shift|alt|Ctrl|Shift|Alt)-\\S|: (Ctrl|Shift|Alt|Cmd)\\+\\S")
static var _fold_wrong := RegEx.create_from_string("^(Collapse|Expand|Fold|Unfold) |to the left rail")


func _judge(control: Control, when: String) -> void:
	var name: String = NAMES.spoken(control).strip_edges()
	if name.is_empty():
		return
	var where: String = "%s %s" % [control.get_class(), _where(control)]
	if not _said.has(name):
		_said[name] = true
		print("SAID\t%s\t%s\t%s" % [when, where, name.replace("\n", " / ").left(160)])
	var line: String = "“%s”  [%s, %s]" % [name.left(90), when, where]
	if _glyph_end.search(name) != null:
		_fault("glyph", line)
	if _count.search(name) != null:
		_fault("count", line)
	if _keys_wrong.search(name) != null:
		_fault("key", line)
	var halves: PackedStringArray = name.split(": ", true, 1)
	if halves.size() == 2:
		var first: String = halves[0].get_slice(", ", 0).strip_edges()
		var second: String = halves[1].strip_edges()
		if not first.is_empty() and (first == second or second.begins_with(first)):
			_fault("twice", line)
	if _fold_wrong.search(name) != null:
		_fault("fold", line)
	if _in(control, "ControlsDialog") and control is PanelContainer:
		var first_letter: String = name.left(1)
		if first_letter != first_letter.to_upper():
			_fault("keys row", line)
	var given: String = NAMES._given(control)
	if NAMES._has_words(given) and not _a_name(given) and not NAMES._drawn_on(control, given):
		if String(_de.call(&"find", given)).is_empty():
			_fault("german", line)


## One line a name and kind, however many walks met it: [param line]
## starts with the name, quoted.
func _fault(kind: String, line: String) -> void:
	var lines: Array = _faults.get(kind, [])
	var said: String = line.get_slice("”", 0)
	for kept: String in lines:
		if kept.get_slice("”", 0) == said:
			return
	lines.append(line)
	_faults[kind] = lines


func _a_name(text: String) -> bool:
	return _colours.has(text) or Language._is_kept_name(text) or text.begins_with("“") \
		or text.contains("@") or text.contains("://") \
		or RegEx.create_from_string(r", [0-9]+[a-z0-9]*$|\.[a-z0-9]{2,4}$|^[\w.-]+\.[a-z]{2,}/").search(text) != null


static func _in(node: Node, class_named: String) -> bool:
	var up: Node = node
	while up != null:
		var script: Script = up.get_script()
		if script != null and script.get_global_name() == class_named:
			return true
		up = up.get_parent()
	return false


func _where(control: Node) -> String:
	var owner_name: String = ""
	var up: Node = control
	while up != null and owner_name.is_empty():
		var script: Script = up.get_script()
		if script != null and not script.get_global_name().is_empty():
			owner_name = script.get_global_name()
		up = up.get_parent()
	return "%s %s/%s" % [owner_name, control.get_parent().name if control.get_parent() != null else "",
		control.name]
