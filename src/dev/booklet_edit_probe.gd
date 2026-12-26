## The booklet edited by hand, as a designer edits one in Studio's
## Instruction Maker: steps merged, split, reordered and a part moved; a
## step's picture turned and zoomed; page breaks, a step alone, its size,
## its parts list and a callout. Each through the window's own commands
## (Shell.change_steps, Shell.change_look: the timeline's buttons, the
## Booklet page menu and edit_booklet over MCP all come here).
##
##   ~/.claude/claude-core/bin/gpu env XDG_DATA_HOME=$PWD/.scratch-data MESA_VK_WSI_DEBUG=sw \
##     xvfb-run -a --server-args="-screen 0 1400x900x24" godot --path . --resolution 1280x800 \
##     --script src/dev/booklet_edit_probe.gd -- [--into=DIR] [--no-booklet] [--only=SET]
##
## Windowed, on the GPU, under Xvfb: on a display with no monitor the
## booklet's pictures were never drawn (each given up after 20 s).
## --no-booklet judges the file and the edits alone, headless:
##
##   godot --headless --path . --script src/dev/booklet_edit_probe.gd -- --no-booklet
##
## which tools/probe.sh runs given --no-booklet, and the release train as
## tools/suite/headless.txt lists it (mergekeep: the train runs headless
## probes alone, and four releases shipped a merge that lost its step's
## settings at the next open past the windowed whole).
##
## On two real sets with their designers' steps, 30050-1 (sub-models, and
## seven ROTSTEPs, ABS) and 106-1 (a car, a figure and its wheels as
## sub-models), and one without any, 10016-1. For each edit: one undo step;
## the file saved after it differs from the file as opened only where the
## edit says (a merge is one STEP line fewer, a split one more, a reorder
## and a move only lines moved, a turn the step's last line a ROTSTEP, the
## rest one line of the app's each), every other line byte for byte; and
## the undo gives back the file exactly. A file opened and saved with
## nothing changed is the file. Then every look at once, saved, opened
## again (the looks and the timeline the same) and saved again (the same
## text); and the booklet made from them: the new page's step heads its
## page, the step alone is alone, no page has more than the steps a page
## asked, the parts list left off is off, the callout turned off has pages
## of its own, the turned step is drawn from its turn, the zoomed one
## larger. Its pages laid out without pictures (booklet_layout) are the
## made booklet's. A model with no steps given a look takes the worked-out
## steps in the same undo, and one undo takes both back.
##
## --only=objects: Lay out the page's objects, as a person uses them. A
## picture turned 30° by its knob and words faded to 50% by Opacity, each
## in three actions or fewer; an arrow bent through two points; a guide
## dragged from each ruler and words dropped near where they cross landing
## on both to the pixel. Each one undo step, said in the file, and printed:
## the HTML page, the PDF (its cm and graphics state) and the 300 dpi PNG
## (its ink) show each.
##
## --into=DIR writes each set's booklet before and after (SET_before.html,
## SET_after.html) and a JSON of its pages; print them with
## tools/web/booklet_print.mjs, which checks the PDF has the booklet's
## pages. Never writes to Downloads (Download.folder is DIR).
extends SceneTree

const SETS: Array = [
	["res://vendor/omr/files/30050-1.mpd", "30050-1"],
	["res://vendor/omr/files/106-1.mpd", "106-1"],
	["res://vendor/omr/files/10016-1.mpd", "10016-1"],
]

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _steps: StepsBar
var _library: PartLibrary
var _out: String = ""
var _booklets: bool = true
var _name: String = ""
## --only=SET: that set alone.
var _only: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


## A click where a person clicks, in the window's own pixels.
func _click(at: Vector2) -> void:
	var scale: Vector2 = Vector2(DisplayServer.window_get_size()) / root.get_visible_rect().size
	var moved := InputEventMouseMotion.new()
	moved.position = at * scale
	moved.global_position = moved.position
	Input.parse_input_event(moved)
	await _frames(3)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at * scale
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(3)
	await _frames(3)


## A press at [param from], the pointer moved to [param to] in steps, and a
## release there: a drag as a person drags, in the window's own pixels.
func _drag_mouse(from: Vector2, to: Vector2) -> void:
	var scale: Vector2 = Vector2(DisplayServer.window_get_size()) / root.get_visible_rect().size
	var moved := InputEventMouseMotion.new()
	moved.position = from * scale
	moved.global_position = moved.position
	Input.parse_input_event(moved)
	await _frames(3)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = from * scale
	down.global_position = down.position
	Input.parse_input_event(down)
	await _frames(3)
	for n: int in range(1, 9):
		var step := InputEventMouseMotion.new()
		step.position = from.lerp(to, n / 8.0) * scale
		step.global_position = step.position
		step.button_mask = MOUSE_BUTTON_MASK_LEFT
		step.relative = (to - from) / 8.0 * scale
		Input.parse_input_event(step)
		await _frames(2)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = to * scale
	up.global_position = up.position
	Input.parse_input_event(up)
	await _frames(4)


func _key(code: Key, command: bool = false, shift: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		event.shift_pressed = shift
		Input.parse_input_event(event)
		await process_frame
	await _frames(4)


func _run() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--into="):
			_out = arg.substr(7)
		if arg == "--no-booklet":
			_booklets = false
		if arg.begins_with("--only="):
			_only = arg.substr(7)
	if _out.is_empty():
		_out = OS.get_user_data_dir().path_join("sessions/probe/booklet_edit")
	DirAccess.make_dir_recursive_absolute(_out)
	Download.folder = _out
	BookletMaker.open_when_written = false
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_shell = _main.get("_shell")
	_steps = _main.get("_steps")
	_library = _main.get("_library")
	# With the assistant switched off, as a person may have it: every one of
	# these is the window's own.
	_shell.set_assistant(false)
	# Its submenu's too (Step's view, menurows).
	var menu: Array = ControlsDialog._commands_in(Shell.SUBMENUS.get("booklet", []))
	var missing: Array = menu.filter(func(id: String) -> bool: return not _shell._commands.has(id))
	_check("the assistant off, Build, Booklet page has its %d commands" % menu.size(),
		menu.size() > 20 and missing.is_empty() and not _shell.assistant_shown)
	if _only.is_empty() or _only == "lines":
		await _lines_in_place()
	if not FileAccess.file_exists(str(SETS[0][0])):
		print("booklet edit: vendor/omr is not in this checkout; nothing judged")
		quit(0)
		return
	if _only.is_empty() or _only == "gatehouse":
		await _gatehouse()
	if _only.is_empty() or _only == "stay":
		await _settings_stay(false)
		await _settings_stay(true)
	if _only.is_empty() or _only == "objects":
		await _page_objects()
	for set: Array in SETS:
		if _only.is_empty() or str(set[1]) == _only:
			await _one_set(str(set[0]), str(set[1]))
	print("")
	print("booklet edit: %s" % ("every check passed" if _failures == 0
		else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


# -- steps_flow's own case ----------------------------------------------------------


## What steps_flow.mjs does in a browser, here: gatehouse.mpd's yellow brick
## (step 2 of the model's own, the timeline's step 3) moved by Shift-] into
## the blue brick's step, Ctrl-Z, Shift-] again, and the file exported.
## The blue brick's step ends in a ROTSTEP that turns the windows' step
## after it; the yellow brick's step, emptied, goes. The export must have
## four steps of the model's own, the yellow with the blue in the second,
## the windows and the white brick in the third with the ROTSTEP before
## them still, the green plate in the fourth. m65 lost the ROTSTEP line, so
## the third step ran into the second (three steps).
func _gatehouse() -> void:
	_name = "gatehouse"
	print("")
	print("gatehouse.mpd, as steps_flow.mjs moves its yellow brick")
	await _open("res://tests/fixtures/steps/gatehouse.mpd")
	await _timeline()
	_steps.set_mode(StepsBar.AUTHORS)
	await _frames(2)
	var yellow: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == "3003":
			yellow = brick.id
	var third: Instructions.Step = _go(3)
	var said: String = _shell.change_steps("next", [yellow], third)
	_check("Shift-] on step 3's yellow brick: \"%s\"" % said, said.contains("Moved 1 part"))
	_builder.undo()
	await _frames(2)
	_steps.refresh(3)
	said = _shell.change_steps("next", [yellow], _go(3))
	_check("...Ctrl-Z, and Shift-] again: \"%s\"" % said, said.contains("Moved 1 part"))
	var text: String = _save()
	var kept: FileAccess = FileAccess.open(_out.path_join("gatehouse_moved.mpd"), FileAccess.WRITE)
	kept.store_string(text)
	kept.close()
	var main: Array = _main_steps(text)
	_check("exported: four steps of the model's own, the yellow brick with the blue (%s)"
		% JSON.stringify(main), main.size() == 4 and str(main[0]) == "base.ldr/16"
		and str(main[1]) == "3003.dat/14 3005.dat/1"
		and str(main[2]) == "3004.dat/15 window.ldr/16 window.ldr/16"
		and str(main[3]) == "3022.dat/2")
	_check("...the blue brick's step still ends in its ROTSTEP, which turns the windows' step",
		text.contains("3005.dat\n0 ROTSTEP 0 45 0 ABS\n") or text.contains("3005.dat\r\n0 ROTSTEP 0 45 0 ABS"))


## A file's model's own steps as steps_flow.mjs reads them: each step's
## parts, "file/colour", sorted, the model's section only.
static func _main_steps(text: String) -> Array:
	var main: String = text.split("0 NOFILE")[0]
	var steps: Array = []
	var now: Array = []
	for raw: String in main.split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("0 STEP") or line.begins_with("0 ROTSTEP"):
			now.sort()
			steps.append(" ".join(now))
			now = []
		elif line.begins_with("1 "):
			var words: PackedStringArray = line.split(" ", false)
			now.append(words[words.size() - 1].to_lower() + "/" + words[1])
	if not now.is_empty():
		now.sort()
		steps.append(" ".join(now))
	return steps


# -- what is set on a step stays on it ------------------------------------------------


const YELLOW := 14
const BLACK := 0
const GREEN := 2
const BLUE := 1
const WHITE := 15
## The pair's second part, whose step in the pair is given a setting of its own.
const PAIR_SECOND := 72
## The settings the yellow, black and pair steps were given, as kept (_plain).
var _want: Dictionary = {}


## Whatever a designer sets on a step stays with that step, however the steps
## move. A session over MCP (mcpwalk t2, 2026-10-17) gave one step a page alone
## and a zoom and the next a new page and an arrow, took the first step's parts
## off and put them back, and merged and moved steps: both steps' settings came
## out on the step after their own. Here, on row.mpd (seven steps of two bricks
## of a colour, none on another, and a pair of 1 x 1s built in two steps of its
## own), the yellow step is given every kind of setting a step has, by the
## Booklet row's commands, the page editor's and edit_booklet; the black step
## and the pair's second step a few of their own; and the booklet and the
## pair's callout theirs. Then the yellow step is moved every way, on the
## timeline and over MCP: earlier, later, merged with the next and the one
## before merged into it, split, a part moved out of it and one into it, the
## step before it taken out, that step's parts taken off the model and a part
## put on (t2), the black step and the pair's step moved; each undone and
## redone. After each, the step the yellow brick is in has exactly the yellow
## settings and is seen from its turn, the black step its own, the pair's its
## own, and no other step has any; undone, the file is as it was. Then saved
## and opened again, with the step before taken off first. [param whole] does
## it all on a copy of row.mpd made here (Author: Brickworks), which a save
## writes whole (LdrModel.write_tree) rather than back over the file
## (SourceFile).
func _settings_stay(whole: bool) -> void:
	_name = "row_whole" if whole else "row"
	print("")
	print("row.mpd%s: what is set on a step stays with it, however the steps move"
		% (", written whole" if whole else ""))
	var path: String = "res://tests/fixtures/steps/row.mpd"
	if whole:
		var text: String = FileAccess.get_file_as_string(path).replace(
			"0 Author: A. Builder", "0 Author: Brickworks")
		var cut: int = text.find("\n", text.find("0 Author: Brickworks")) + 1
		text = text.substr(0, cut) + LdrModel.AUTHORED_META + "\n" + text.substr(cut)
		path = _out.path_join("row_whole.mpd")
		var copy: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		copy.store_string(text)
		copy.close()
	await _open(path)
	await _timeline()
	_steps.set_mode(StepsBar.AUTHORS)
	await _frames(2)
	var tools := AppTools.new()
	tools.app = _main
	tools.assistant = _main.get("_assistant")
	await _set_everything(tools)
	_stayed("as set")
	if _booklets and not whole:
		await _pictures_follow()
		# The booklet before and after the yellow step goes earlier, to print
		# and look at: row_before_move.html, row_after_earlier.html.
		await _booklet("before_move")
		_shell.change_steps("earlier", [], _step_of(YELLOW))
		await _booklet("after_earlier")
		_builder.undo()
		await _frames(2)
		_steps.refresh()
	var base: String = _save()
	# The timeline's commands (Shell.change_steps, as its buttons and keys
	# call it) and edit_steps over MCP, each on the step as the timeline shows
	# it now.
	await _moved("Earlier on the yellow step", base, func() -> String:
		return _shell.change_steps("earlier", [], _step_of(YELLOW)))
	await _moved("edit_steps later on the yellow step", base, func() -> String:
		return str(await tools.run("edit_steps", {"op": "later",
			"step": _step_of(YELLOW).number})))
	await _moved("Merge with next on the yellow step", base, func() -> String:
		return _shell.change_steps("merge", [], _step_of(YELLOW)))
	await _moved("edit_steps merge on the step before the yellow", base, func() -> String:
		return str(await tools.run("edit_steps", {"op": "merge",
			"step": _step_of(BLUE).number})))
	await _moved("New step from the yellow step's second brick (a split)", base, func() -> String:
		return _shell.change_steps("new", [_part(YELLOW, true).id], _step_of(YELLOW)))
	await _moved("edit_steps new of the yellow step's second brick", base, func() -> String:
		return str(await tools.run("edit_steps", {"op": "new",
			"bricks": [_part(YELLOW, true).id]})))
	await _moved("Shift-] on the yellow step's second brick (a part moved out)", base,
		func() -> String:
			return _shell.change_steps("next", [_part(YELLOW, true).id], _step_of(YELLOW)))
	await _moved("edit_steps prev on a green brick (a part moved into the yellow step)", base,
		func() -> String:
			return str(await tools.run("edit_steps", {"op": "prev",
				"bricks": [_part(GREEN).id]})))
	await _moved("Delete step on the blue step before it", base, func() -> String:
		return _shell.change_steps("delete", [], _step_of(BLUE)))
	await _moved("edit_steps later on the black step", base, func() -> String:
		return str(await tools.run("edit_steps", {"op": "later",
			"step": _step_of(BLACK).number})))
	await _moved("Earlier on the pair's second step", base, func() -> String:
		return _shell.change_steps("earlier", [], _step_of(PAIR_SECOND)))
	await _reopened("saved and opened again with nothing moved")
	var every: String = _kept("every")
	# t2: a step's parts taken off the model, saved and opened again; then
	# another's, a part put on and any step edit, which gives the new part a
	# step and numbers the steps again.
	var assistant: Node = _main.get("_assistant")
	var said: String = str(await assistant._run_tool({"name": "edit_model",
		"input": {"remove": [_part(BLUE).id, _part(BLUE, true).id]}}))
	await _frames(2)
	_stayed("edit_model took the blue step's parts off (\"%s\")" % said.get_slice("\n", 0).left(40))
	await _reopened("...saved and opened again")
	said = str(await assistant._run_tool({"name": "edit_model", "input": {"remove": [
		_part(4).id, _part(4, true).id]}}))
	await _frames(2)
	_stayed("...edit_model took the red step's parts off too (\"%s\")"
		% said.get_slice("\n", 0).left(40))
	said = str(await assistant._run_tool({"name": "edit_model", "input": {"add": [
		{"part": "3003", "color": 25, "x": 0, "y": 0, "z": 8}]}}))
	await _frames(2)
	_stayed("...edit_model put an orange brick on (\"%s\")" % said.get_slice("\n", 0).left(40))
	var white: int = _number_of(WHITE)
	var black: int = _number_of(BLACK)
	said = str(await tools.run("edit_steps", {"op": "later", "step": white}))
	_stayed("...then edit_steps later on the white step (\"%s\")" % said)
	_check("...the white step went later (%d, now %d) and the black earlier (%d, now %d)"
		% [white, _number_of(WHITE), black, _number_of(BLACK)],
		_number_of(WHITE) == white + 1 and _number_of(BLACK) == black - 1)
	said = _shell.change_steps("merge", [], _step_of(YELLOW))
	_stayed("...then Merge with next on the yellow step (\"%s\")" % said)
	await _reopened("...saved and opened again")
	await _siblings(every, tools)


## The model as it is now, saved into a file of the run's own, named
## [param what]: its path.
func _kept(what: String) -> String:
	var path: String = _out.path_join("%s_%s.mpd" % [_name, what])
	var writing: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	writing.store_string(_save())
	writing.close()
	return path


## Each step edit of the kind of the merge that lost the yellow step's
## settings once saved (mergekeep, 2026-11-18: opened again, they were on a
## step of no parts before it, and a second save moved the booklet's lines),
## on a step with settings: saved, opened again and saved again, every
## setting on its own step still, the second save the first byte for byte.
## Each from [param every], row.mpd with every setting on; the "first" ones
## with the red and blue steps' parts taken off first, so the yellow step,
## turned, is the model's first once the edit numbers the steps again, the
## booklet's own lines above its parts: there its turn is written above the
## first part. Each case's saves are kept in the run's folder, named after it.
func _siblings(every: String, tools: AppTools) -> void:
	print("")
	print("%s: each step edit saved, opened again and saved again" % _name)
	var add := func() -> String:
		return str(await _main.get("_assistant")._run_tool({"name": "edit_model",
			"input": {"add": [{"part": "3003", "color": 25, "x": 0, "y": 0, "z": 8}]}}))
	var cases: Array = [
		["split: New step from the yellow step's second brick", func() -> String:
			return _shell.change_steps("new", [_part(YELLOW, true).id], _step_of(YELLOW))],
		["remove: Delete step on the blue step before the yellow", func() -> String:
			return _shell.change_steps("delete", [], _step_of(BLUE))],
		["reorder: Earlier on the yellow step", func() -> String:
			return _shell.change_steps("earlier", [], _step_of(YELLOW))],
		["reorder: edit_steps later on the yellow step", func() -> String:
			return str(await tools.run("edit_steps", {"op": "later",
				"step": _step_of(YELLOW).number}))],
		["merge: Merge with next on the yellow step", func() -> String:
			return _shell.change_steps("merge", [], _step_of(YELLOW))],
		["merge: the blue step merged into the yellow", func() -> String:
			return _shell.change_steps("merge", [], _step_of(BLUE))],
		["merge of the last two: Merge with next on the black step", func() -> String:
			return _shell.change_steps("merge", [], _step_of(BLACK))],
		["reorder: Earlier on the pair's second step (its callout off)", func() -> String:
			return _shell.change_steps("earlier", [], _step_of(PAIR_SECOND))],
		["add at end: edit_model put a brick on, after the last step", add],
		["first: Merge with next on the yellow step", func() -> String:
			return _shell.change_steps("merge", [], _step_of(YELLOW))],
		["first: split, New step from the yellow step's second brick", func() -> String:
			return _shell.change_steps("new", [_part(YELLOW, true).id], _step_of(YELLOW))],
		["first: reorder, Later on the yellow step", func() -> String:
			return _shell.change_steps("later", [], _step_of(YELLOW))],
		["first: reorder, Earlier on the green step", func() -> String:
			return _shell.change_steps("earlier", [], _step_of(GREEN))],
		["first: remove, Delete step on the green step after it", func() -> String:
			return _shell.change_steps("delete", [], _step_of(GREEN))],
		["first: merge of the last two, on the black step", func() -> String:
			return _shell.change_steps("merge", [], _step_of(BLACK))],
		["first: add at end, edit_model put a brick on, then Later on the white step",
			func() -> String:
				await add.call()
				return _shell.change_steps("later", [], _step_of(WHITE))],
		# The first step turned, the file's line above the first part, which
		# the open counts as an empty step before it; written as live's write
		# writes someone else's file when no patch is (mkreview M2: each
		# step's settings went on the step after it, the first's turn gone).
		["first, written whole: reorder, Later on the yellow step", func() -> String:
			return _shell.change_steps("later", [], _step_of(YELLOW))],
		["first, written whole: reorder, Earlier on the green step", func() -> String:
			return _shell.change_steps("earlier", [], _step_of(GREEN))]]
	var n: int = 0
	for entry: Array in cases:
		n += 1
		await _open(every)
		await _timeline()
		_steps.set_mode(StepsBar.AUTHORS)
		await _frames(2)
		ModelStore.patch_files = not str(entry[0]).contains("written whole")
		if str(entry[0]).begins_with("first"):
			await _main.get("_assistant")._run_tool({"name": "edit_model", "input": {"remove": [
				_part(4).id, _part(4, true).id, _part(BLUE).id, _part(BLUE, true).id]}})
			await _frames(2)
		var history: int = _history()
		var bricks: int = _world.bricks().size()
		var said: String = str(await (entry[1] as Callable).call())
		await _frames(2)
		# Done: a step in the history, or for edit_model's add alone (whose
		# step the assistant's turn records) one brick more.
		_check("%s: \"%s\"" % [entry[0], said.get_slice("\n", 0).left(60)],
			_history() > history or _world.bricks().size() > bricks)
		_stayed("...")
		await _reopened("...saved and opened again", "sibling%02d" % n)
		ModelStore.patch_files = true
	# The file a turned first step was saved as, opened again (its ROTSTEP
	# above the first part an empty step before it), each reorder written as
	# a patch and as live's write writes it whole: the same file (mkreview M2).
	var first: String = _out.path_join("%s_sibling10_saved.mpd" % _name)
	for edit: Array in [["Later on the yellow step", "later", YELLOW],
			["Earlier on the black step", "earlier", BLACK]]:
		var saves: Array = []
		for whole: bool in [false, true]:
			ModelStore.patch_files = not whole
			await _open(first)
			await _timeline()
			_steps.set_mode(StepsBar.AUTHORS)
			await _frames(2)
			var said: String = _shell.change_steps(str(edit[1]), [], _step_of(int(edit[2])))
			await _frames(2)
			_stayed("the first step turned, opened again: %s%s (\"%s\")" % [edit[0],
				", written whole" if whole else "", said.left(40)])
			saves.append(_save())
			await _reopened("...saved and opened again")
		ModelStore.patch_files = true
		var diff: Array = _diff(str(saves[0]), str(saves[1]))
		_check("...%s written whole is the patch's file (out %s, in %s)" % [edit[0], _few(diff[0]),
			_few(diff[1])], saves[0] == saves[1])


## The yellow step given every setting a step can have, the black step and the
## pair's second step a few of their own, the booklet and the pair's callout
## theirs: by the Booklet row's commands (Shell.change_look), edit_booklet over
## MCP, and the page editor's ops with the step's room on its page.
func _set_everything(tools: AppTools) -> void:
	# A turn of the yellow step's own: Turn right on it, Usual view on the step
	# after it, so no other step is seen turned.
	for op: String in ["turn_right", "zoom_in", "bigger", "alone", "parts", "sign"]:
		var said: String = _shell.change_look(op, _step_of(YELLOW))
		_check("%s on the yellow step: \"%s\"" % [op.capitalize(), said], _history() > 0)
	_shell.change_look("usual_view", _step_of(GREEN))
	for input: Dictionary in [
			{"place": {"item": "picture", "x": 40, "y": 30, "w": 120, "h": 90}},
			{"place": {"item": "parts", "x": 10, "y": 12, "w": 60}},
			{"place": {"item": "number", "x": 12, "y": 150}},
			{"text": {"words": "Yellow, on its own", "x": 20, "y": 170, "w": 70, "h": 10, "size": 4.5}},
			{"arrow": {"x1": 150, "y1": 40, "x2": 120, "y2": 80, "colour": "red", "width": 0.9}}]:
		var given: Dictionary = input.duplicate()
		given["step"] = _step_of(YELLOW).number
		var said: String = str(await tools.run("edit_booklet", given))
		_check("edit_booklet %s on the yellow step: \"%s\"" % [JSON.stringify(input).left(50),
			said.left(70)], not said.begins_with("There is no") and not said.contains("needs"))
	var image := Image.create(4, 4, false, Image.FORMAT_RGB8)
	image.fill(Color(0.9, 0.7, 0.1))
	var said: String = _shell.change_look("image", _step_of(YELLOW), {
		"data": Marshalls.raw_to_base64(image.save_png_to_buffer()), "kind": "png",
		"at": [200.0, 160.0, 30.0, 20.0]})
	_check("a picture put on the yellow step's page: \"%s\"" % said, said.contains("picture put"))
	said = str(await tools.run("edit_booklet", {"step": _step_of(BLACK).number, "page": "new",
		"zoom": 0.8}))
	_check("edit_booklet on the black step: \"%s\"" % said.left(80), said.contains("new page"))
	said = str(await tools.run("edit_booklet", {"step": _step_of(BLACK).number,
		"arrow": {"x1": 30, "y1": 30, "x2": 60, "y2": 60, "colour": "black", "width": 1.4}}))
	_check("edit_booklet arrow on the black step: \"%s\"" % said.left(80), said.contains("arrow"))
	said = _shell.change_look("zoom_in", _step_of(PAIR_SECOND))
	said = _shell.change_look("zoom_in", _step_of(PAIR_SECOND))
	_check("Zoom in twice on the pair's second step: \"%s\"" % said, said.contains("1.5x"))
	var attach: Instructions.Step = null
	for one: Instructions.Step in _steps.steps():
		if one.attaches() and one.callout_step == 0 \
				and not BookletLooks.attached(_world, one, one.authored_in).is_empty():
			attach = one
	said = _shell.change_look("callout", attach) if attach != null else "no step puts the pair on"
	_check("Callout on the step that puts the pair on: \"%s\"" % said,
		said.contains("pages of its own"))
	said = str(await tools.run("edit_booklet", {"step": 1, "per_page": 2, "highlight": false}))
	_want = {"yellow": _plain(_look_of(YELLOW)), "black": _plain(_look_of(BLACK)),
		"pair": _plain(_look_of(PAIR_SECOND)), "booklet": _plain(BookletLooks.booklet(_world)),
		"callout": BookletLooks.callout_on(_world, Assemblies.path_of(_part(PAIR_SECOND)))}
	var yellow: Dictionary = _want["yellow"]
	_check("the yellow step has every setting a step has: %s" % ", ".join(PackedStringArray(
		yellow.keys())), yellow.has_all(["zoom", "size", "page", "parts", "sign", "place", "notes",
			"arrows", "panel"]) and (yellow["place"] as Dictionary).size() == 3
		and (yellow["notes"] as Array).size() == 2 and not _turn_of(YELLOW).is_empty())
	_check("...the black step %s, the pair's second %s, the booklet %s, the pair's callout off"
		% [JSON.stringify(_want["black"]).left(60), JSON.stringify(_want["pair"]),
			JSON.stringify(_want["booklet"])], (_want["black"] as Dictionary).has_all(["page",
			"zoom", "arrows"]) and (_want["pair"] as Dictionary).has("zoom")
		and (_want["booklet"] as Dictionary).has_all(["per_page", "highlight"])
		and not bool(_want["callout"]))


## Lay out page… up on a page of two steps, its pictures drawn, and the
## second step put earlier: the page laid out again shows no step with a
## picture drawn of another (the pictures are kept by page and number, and
## the number is another step's now). Undone after.
func _pictures_follow() -> void:
	var editor: PageEditor = _main.get("_page_editor")
	var pick: Booklet.Entry = null
	for page: Booklet.Page in await _laid():
		if page.kind == "steps" and page.entries.size() >= 2:
			pick = page.entries[1]
			break
	if pick == null:
		_check("a page of two steps to move one of", false)
		return
	_go(pick.number)
	await editor.open()
	await _until_laid(editor)
	for _n: int in 1200:
		var state: Dictionary = editor.page_state()
		if (state.get("drawn", []) as Array).size() == (state.get("steps", []) as Array).size():
			break
		await process_frame
	var history: int = _history()
	var said: String = _shell.change_steps("earlier", [], _go(pick.number))
	await _frames(4)
	await _until_laid(editor)
	var page: Booklet.Page = editor._pages[editor._at]
	var stale := PackedStringArray()
	for entry: Booklet.Entry in page.entries:
		var key: String = PageEditor._shot_key(page.number, entry.number)
		if editor._shots.has(key) and str((editor._shots[key] as Dictionary).get("of", "")) \
				!= PageEditor._step_said(entry, editor._plan):
			stale.append(str(entry.number))
	_check("Earlier on step %d with its page up (\"%s\"): no step on page %d shows another's picture (%s)"
		% [pick.number, said, page.number, ", ".join(stale) if not stale.is_empty() else "none"],
		_history() == history + 1 and stale.is_empty())
	editor.close()
	while _history() > history:
		_builder.undo()
	await _frames(2)
	_steps.refresh()


## [param what] done by [param edit], then checked (_stayed); undone and
## checked, the file as [param base]; redone and checked; and undone again.
func _moved(what: String, base: String, edit: Callable) -> void:
	var history: int = _history()
	var said: String = str(await edit.call())
	_check("%s: \"%s\", one undo step" % [what, said.left(70)], _history() == history + 1)
	_stayed("...")
	_builder.undo()
	await _frames(2)
	_steps.refresh()
	_stayed("...undone")
	_check("...undone, the file as it was", _save() == base)
	_builder.redo()
	await _frames(2)
	_steps.refresh()
	_stayed("...redone")
	_builder.undo()
	await _frames(2)
	_steps.refresh()


## Saved, opened again from the file it saved, and checked; saved again, the
## same text. With [param named], the two saves kept as NAME_saved.mpd and
## NAME_again.mpd in the run's folder.
func _reopened(what: String, named: String = "") -> void:
	var text: String = _save()
	var file: String = _out.path_join("%s_%s.mpd" % [_name, "saved" if named.is_empty()
		else named + "_saved"])
	var writing: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	writing.store_string(text)
	writing.close()
	await _open(file)
	await _timeline()
	_stayed(what)
	var again: String = _save()
	if not named.is_empty():
		writing = FileAccess.open(_out.path_join("%s_%s_again.mpd" % [_name, named]),
			FileAccess.WRITE)
		writing.store_string(again)
		writing.close()
	var diff: Array = _diff(text, again)
	_check("...and saved again, the same text (out %s, in %s)" % [_few(diff[0]), _few(diff[1])],
		again == text)


## Each setting on the step it was set on and no other (_settings_stay).
func _stayed(when: String) -> void:
	_steps.refresh()
	var keys: Dictionary = {}
	var wrong := PackedStringArray()
	for colour: int in [YELLOW, BLACK, PAIR_SECOND]:
		var brick: BrickWorld.Brick = _part(colour)
		var name: String = {YELLOW: "yellow", BLACK: "black", PAIR_SECOND: "pair"}[colour]
		if brick == null:
			wrong.append("no %s part" % name)
			continue
		keys[BookletLooks.key(BookletLooks.definition_of(Assemblies.path_of(brick)), brick.step)] = name
		var now: Dictionary = _plain(_look_of(colour))
		if JSON.stringify(now) != JSON.stringify(_want[name]):
			wrong.append("the %s step's are %s" % [name, JSON.stringify(now).left(160)])
	var seen: Dictionary = _turn_of(YELLOW)
	if seen.is_empty() or not is_equal_approx(float((seen["turn"] as Array)[1]), 45.0):
		wrong.append("the yellow step is seen from %s" % JSON.stringify(seen))
	for colour: int in [4, BLUE, GREEN, WHITE, BLACK, 25, 71]:
		var brick: BrickWorld.Brick = _part(colour)
		if brick != null and not _turn_of(colour).is_empty() \
				and brick.step != _part(YELLOW).step:
			wrong.append("a %d part is seen from %s" % [colour, JSON.stringify(_turn_of(colour))])
	for name: String in _world.step_looks:
		var tail: String = name.get_slice("|", 1)
		if not tail.is_valid_int() or keys.has(name):
			continue
		if not _plain(_world.step_looks[name]).is_empty():
			wrong.append("%s has %s" % [name, JSON.stringify(_plain(_world.step_looks[name])).left(100)])
	if JSON.stringify(_plain(BookletLooks.booklet(_world))) != JSON.stringify(_want["booklet"]):
		wrong.append("the booklet's are %s" % JSON.stringify(BookletLooks.booklet(_world)))
	if _part(PAIR_SECOND) != null \
			and BookletLooks.callout_on(_world, Assemblies.path_of(_part(PAIR_SECOND))) \
				!= bool(_want["callout"]):
		wrong.append("the pair's callout is on")
	_check("%s: each setting on its own step (yellow step %d, black %d)%s" % [when,
		_number_of(YELLOW), _number_of(BLACK), "" if wrong.is_empty() else ": " + "; ".join(wrong)],
		wrong.is_empty())


## The first part of [param colour] (the one nearer the front, z 0), or with
## [param second] the other.
func _part(colour: int, second: bool = false) -> BrickWorld.Brick:
	var found: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.color_code == colour and not _store.scenery.has(brick.id):
			found.append(brick)
	if found.is_empty():
		return null
	found.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool:
		return a.transform.origin.z < b.transform.origin.z)
	return found[mini(1 if second else 0, found.size() - 1)]


## The look kept for the step the first part of [param colour] is in.
func _look_of(colour: int) -> Dictionary:
	var brick: BrickWorld.Brick = _part(colour)
	if brick == null:
		return {}
	return BookletLooks.of(_world, Assemblies.path_of(brick), brick.step)


func _turn_of(colour: int) -> Dictionary:
	var brick: BrickWorld.Brick = _part(colour)
	if brick == null:
		return {}
	return BookletLooks.turn_at(_world, Assemblies.path_of(brick), brick.step)


## The timeline's step that the first part of [param colour] is in.
func _step_of(colour: int) -> Instructions.Step:
	_steps.refresh()
	var brick: BrickWorld.Brick = _part(colour)
	for step: Instructions.Step in _steps.steps():
		if brick != null and step.brick_ids.has(brick.id):
			return step
	return null


func _number_of(colour: int) -> int:
	var step: Instructions.Step = _step_of(colour)
	return step.number if step != null else -1


## A look as it is compared: its turn left to turn_at, every number to a
## tenth.
static func _plain(look: Variant) -> Variant:
	if look is Dictionary:
		var out: Dictionary = {}
		var names: Array = (look as Dictionary).keys()
		names.sort()
		for name: Variant in names:
			if str(name) in ["turn", "how", "line"]:
				continue
			out[name] = _plain(look[name])
		return out
	if look is Array:
		return (look as Array).map(func(value: Variant) -> Variant: return _plain(value))
	if look is float or look is int:
		return snappedf(float(look), 0.1)
	return look


# -- Studio's page objects ----------------------------------------------------------


## Studio's page objects (docs/APP_UX2.md, pages2), each by the mouse and
## the keys as a person does it, on a page of 106-1: a picture of the
## designer's turned 30° by its knob, and words faded to 50% by Opacity,
## each in three actions or fewer; an arrow bent through two points, each
## pulled out of the middle of a stretch of it; a guide dragged from each
## ruler, and a box dropped near them landing on them, to a pixel. Each one
## undo and its line in the file, read back when the file is opened again.
## Then the page as the booklet prints it, its PDF and its PNG, each
## showing all four: the picture's corner turned off where it was, the
## words half as dark, red ink through both bends, the words where the
## guides are.
func _page_objects() -> void:
	_name = "objects"
	print("")
	print("Studio's page objects, on 106-1")
	if DisplayServer.get_name() == "headless":
		print("  (headless: the page objects are done by the mouse; nothing judged here)")
		return
	await _open(str(SETS[1][0]))
	await _timeline()
	var base: String = _save()
	var start: int = _history()
	var editor: PageEditor = _main.get("_page_editor")
	var own: Array[Instructions.Step] = _own_steps(2)
	var pick: Instructions.Step = own[mini(1, own.size() - 1)]
	_go(pick.number)
	await editor.open()
	await _until_laid(editor)
	var k: float = editor._scale() * editor._canvas.get_global_transform().get_scale().x
	var origin: Vector2 = editor._canvas.get_global_rect().position
	var page: int = int(editor.page_state().get("page", 0))
	var shot: Image = root.get_texture().get_image()
	if shot != null:
		shot.save_png(_out.path_join("objects_page_editor_open.png"))
	var free: Array = _free_boxes(editor, [Vector2(46, 38), Vector2(80, 22), Vector2(64, 40)])
	_check("page %d of step %d open, with room for three things (%s)" % [page, pick.number,
		", ".join(PackedStringArray(free.map(func(box: Rect2) -> String: return _mm(box))))],
		free.size() == 3 and editor.controls_by_name().has("page_ruler_top"))
	if free.size() < 3:
		editor.close()
		return

	# A picture of the designer's, put in the first free box, then turned 30°.
	var picture := Image.create(64, 48, false, Image.FORMAT_RGB8)
	picture.fill(Color(0.85, 0.2, 0.15))
	picture.fill_rect(Rect2i(8, 8, 24, 24), Color(1, 1, 1))
	await editor.add_image(picture)
	await _until_laid(editor)
	var image_name: String = _named_like(editor, "page_image_")
	var at: int = editor.item_named(image_name)
	await editor.place(at, Rect2((free[0] as Rect2).position + Vector2(3, 3), Vector2(40, 30)))
	await _until_laid(editor)
	editor._select(-1)
	await _frames(3)
	var history: int = _history()
	var actions: int = 0
	var control: Control = editor._items[editor.item_named(image_name)]["control"]
	await _click(control.get_global_rect().get_center())
	actions += 1
	var knob: Control = editor.controls_by_name().get("page_turn_knob")
	var centre: Vector2 = control.get_global_rect().get_center()
	if knob != null:
		var from: Vector2 = knob.get_global_rect().get_center()
		await _drag_mouse(from, centre + (from - centre).rotated(deg_to_rad(30.0)))
		actions += 1
	await _until_laid(editor)
	var turned: Dictionary = (editor.page_state().get("notes", {}) as Dictionary).get(image_name, {})
	_edited("the picture clicked and its knob dragged round, %d actions: turned %s°"
		% [actions, str(turned.get("turn", "?"))], base, history)
	_check("...turned 30° in 3 actions or fewer (%d), and the file says it: %s" % [actions,
		_line_with(_save(), "!BRICKWORKS NOTE TURN").strip_edges()],
		knob != null and is_equal_approx(float(turned.get("turn", 0.0)), 30.0) and actions <= 3
		and _line_with(_save(), "!BRICKWORKS NOTE TURN").strip_edges() == "0 !BRICKWORKS NOTE TURN 30")

	# Words, put in the second free box, then faded to 50% by Opacity.
	await editor.add_text("Half seen", Rect2((free[1] as Rect2).position + Vector2(2, 2),
		Vector2(70, 12)), 5.0)
	await _until_laid(editor)
	editor._words.release_focus()
	await _frames(2)
	var text_name: String = _named_like(editor, "page_text_")
	editor._select(-1)
	await _frames(3)
	history = _history()
	actions = 0
	control = editor._items[editor.item_named(text_name)]["control"]
	await _click(control.get_global_rect().get_center())
	actions += 1
	var opacity: SpinBox = editor.controls_by_name().get("page_opacity")
	if opacity != null:
		await _click(opacity.get_line_edit().get_global_rect().get_center())
		actions += 1
		await _type("50")
		await _key(KEY_ENTER)
		actions += 1
	await _until_laid(editor)
	var faded: Dictionary = (editor.page_state().get("notes", {}) as Dictionary).get(text_name, {})
	_edited("the words clicked, Opacity clicked and 50 typed with Enter, %d actions: %s opaque"
		% [actions, str(faded.get("opacity", "?"))], base, history)
	_check("...at 50%% in 3 actions or fewer (%d), and the file says it: %s" % [actions,
		_line_with(_save(), "!BRICKWORKS NOTE OPACITY").strip_edges()],
		opacity != null and is_equal_approx(float(faded.get("opacity", 1.0)), 0.5) and actions <= 3
		and _line_with(_save(), "!BRICKWORKS NOTE OPACITY").strip_edges() == "0 !BRICKWORKS NOTE OPACITY 50")

	# An arrow drawn across the third free box, then bent through two points.
	var box: Rect2 = free[2]
	await _click((editor.controls_by_name()["page_add_arrow"] as Control).get_global_rect().get_center())
	await _drag_mouse(origin + (box.position + Vector2(4, 36)) * k, origin + (box.position + Vector2(60, 4)) * k)
	await _until_laid(editor)
	var arrows: Dictionary = editor.page_state().get("arrows", {})
	var arrow_name: String = arrows.keys()[0] if arrows.size() == 1 else ""
	var bends: Array = [box.position + Vector2(18, 8), box.position + Vector2(44, 34)]
	history = _history()
	for index: int in 2:
		var handle: Control = editor.controls_by_name().get("page_arrow_add_%d" % (index + 1))
		if handle == null:
			break
		await _drag_mouse(handle.get_global_rect().get_center(), origin + (bends[index] as Vector2) * k)
		await _until_laid(editor)
	var bent: Array = ((editor.page_state().get("arrows", {}) as Dictionary).get(arrow_name, {})
		as Dictionary).get("at", [])
	var points: Array = BookletLooks.arrow_points({"at": bent})
	var through: Array = points[2] if not points.is_empty() else []
	var line: Dictionary = BookletLooks.arrow_line(points, 0.9 * 2.9 * 2.3) if not points.is_empty() else {}
	var off: Array = bends.map(func(bend: Vector2) -> float:
		return _off_line(line.get("line", PackedVector2Array()), bend))
	var said: String = _line_with(_save(), "!BRICKWORKS ARROW").strip_edges()
	_check("an arrow drawn, and the middles of its stretches pulled to %s and %s: bent through %s, its line %s mm from each, %d undo steps; the file: %s"
		% [str(bends[0]), str(bends[1]), str(through),
			", ".join(PackedStringArray(off.map(func(d: float) -> String: return "%.2f" % d))),
			_history() - history, said],
		through.size() == 2 and (through[0] as Vector2).distance_to(bends[0]) < 1.0
		and (through[1] as Vector2).distance_to(bends[1]) < 1.0 and off.all(func(d: float) -> bool: return d < 0.3)
		and _history() == history + 2 and said.split(" ").size() == 13)

	# A guide from each ruler, then the words dropped near where they cross.
	var words_at: Vector2 = (editor._items[editor.item_named(text_name)]["rect"] as Rect2).position
	var cross: Vector2 = words_at + Vector2(5, 6)
	history = _history()
	var top: Rect2 = (editor.controls_by_name()["page_ruler_top"] as Control).get_global_rect()
	var left: Rect2 = (editor.controls_by_name()["page_ruler_left"] as Control).get_global_rect()
	await _drag_mouse(Vector2(origin.x + 30.0 * k, top.get_center().y), origin + Vector2(30.0, cross.y) * k)
	await _until_laid(editor)
	await _drag_mouse(Vector2(left.get_center().x, origin.y + 30.0 * k), origin + Vector2(cross.x, 30.0) * k)
	await _until_laid(editor)
	var guides: Dictionary = editor.page_state().get("ruler_guides", {})
	var gx: float = float((guides.get("x", []) as Array)[0]) if (guides.get("x", []) as Array).size() == 1 else -1.0
	var gy: float = float((guides.get("y", []) as Array)[0]) if (guides.get("y", []) as Array).size() == 1 else -1.0
	var saved: String = _save()
	_check("a guide dragged from each ruler: upright at %s mm, across at %s mm (want %s, %s), %d undo steps; the file: %s, %s"
		% [gx, gy, snappedf(cross.x, 0.1), snappedf(cross.y, 0.1), _history() - history,
			_line_with(saved, "!BRICKWORKS GUIDE X").strip_edges(), _line_with(saved, "!BRICKWORKS GUIDE Y").strip_edges()],
		absf(gx - cross.x) < 0.5 and absf(gy - cross.y) < 0.5 and _history() == history + 2
		and _line_with(saved, "!BRICKWORKS GUIDE X").strip_edges() == "0 !BRICKWORKS GUIDE X " + BookletLooks._number(gx)
		and _line_with(saved, "!BRICKWORKS GUIDE Y").strip_edges() == "0 !BRICKWORKS GUIDE Y " + BookletLooks._number(gy))
	history = _history()
	var drop: Vector2 = Vector2(gx, gy) + Vector2(1.5, 1.4)
	control = editor._items[editor.item_named(text_name)]["control"]
	var grip: Vector2 = control.get_global_rect().get_center()
	await _drag_mouse(grip, grip + (drop - words_at) * k)
	await _until_laid(editor)
	var landed: Array = (editor.page_state().get("items", {}) as Dictionary).get(text_name, [])
	var by_px: Vector2 = (Vector2(float(landed[0]), float(landed[1])) - Vector2(gx, gy)).abs() * k \
		if landed.size() >= 2 else Vector2(INF, INF)
	_check("the words dropped 1.5 mm right of and 1.4 mm below where the guides cross: at %s, %s mm, %.2f x %.2f px off them, one undo step (%d)"
		% [str(landed[0]) if landed.size() >= 2 else "?", str(landed[1]) if landed.size() >= 2 else "?",
			by_px.x, by_px.y, _history() - history],
		by_px.x <= 1.0 and by_px.y <= 1.0 and _history() == history + 1)
	# The across guide dragged back into its ruler is gone; an undo puts it back.
	history = _history()
	await _drag_mouse(origin + Vector2(3.0, gy) * k, Vector2(origin.x + 3.0 * k, top.get_center().y))
	await _until_laid(editor)
	var gone: Dictionary = editor.page_state().get("ruler_guides", {})
	var without: String = _save()
	var removed: int = _history() - history
	_builder.undo()
	await _frames(4)
	await _until_laid(editor)
	var back: Dictionary = editor.page_state().get("ruler_guides", {})
	_check("the across guide dragged back into its ruler: guides %s, the file %s GUIDE Y, one undo step (%d); undone, guides %s"
		% [str(gone), "without" if _line_with(without, "!BRICKWORKS GUIDE Y").is_empty() else "still with",
			removed, str(back)],
		(gone.get("y", [0]) as Array).is_empty() and (gone.get("x", []) as Array).size() == 1
		and _line_with(without, "!BRICKWORKS GUIDE Y").is_empty() and removed == 1 and _history() == history
		and (back.get("y", []) as Array).size() == 1 and is_equal_approx(float(back["y"][0]), gy))
	editor._select(editor.item_named(image_name))
	await _frames(6)
	shot = root.get_texture().get_image()
	if shot != null:
		shot.save_png(_out.path_join("objects_page_editor_%dx%d.png" % [shot.get_width(), shot.get_height()]))
	var steps: Array = editor.page_state().get("steps", [])
	editor.close()
	await _printed(page, steps, Vector2(gx, gy), through, text_name)

	# Opened again from the file it saved: each as it was.
	var text: String = _save()
	while _history() > start:
		_builder.undo()
	await _frames(2)
	_steps.refresh()
	_check("every one of them undone, the file as it was", _save() == base)
	var file: String = _out.path_join("objects_saved.mpd")
	var writing: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	writing.store_string(text)
	writing.close()
	await _open(file)
	await _timeline()
	var notes: Array = []
	var drawn: Array = []
	for name: String in _world.step_looks:
		var look: Variant = _world.step_looks[name]
		if look is Dictionary:
			notes.append_array((look as Dictionary).get("notes", []))
			drawn.append_array((look as Dictionary).get("arrows", []))
	var turns: Array = notes.map(func(note: Dictionary) -> float: return BookletLooks.turn_of(note))
	var fades: Array = notes.map(func(note: Dictionary) -> float: return BookletLooks.opacity_of(note))
	var kept: Dictionary = BookletLooks.guides(_world)
	_check("opened again from the file: turns %s, opacities %s, an arrow through %d points, guides %s; saved again, the same text"
		% [str(turns), str(fades), (drawn[0]["at"] as Array).size() / 2 - 2 if not drawn.is_empty() else -1,
			str(kept)], 30.0 in turns and 0.5 in fades and drawn.size() == 1
		and (drawn[0]["at"] as Array).size() == 8 and (kept["x"] as Array).size() == 1
		and is_equal_approx(float(kept["x"][0]), gx) and (kept["y"] as Array).size() == 1
		and is_equal_approx(float(kept["y"][0]), gy)
		and _save() == text)


## The page [param page] with steps [param steps] as the booklet prints it,
## then its PDF and its PNG (BookletPdf, BookletPng, from the page itself as
## the booklet's Save as PDF and Save pages as PNG make them), each judged
## for the turned picture, the faded words named [param text_name], the
## arrow through [param through] and the words on the guides at [param
## guides].
func _printed(page: int, steps: Array, guides: Vector2, through: Array, text_name: String) -> void:
	var maker := BookletMaker.new()
	maker.library = _library
	var numbers: Dictionary = {}
	for number: Variant in steps:
		numbers[int(number)] = true
	maker.only = numbers
	_main.add_child(maker)
	await maker.make(_world, _store.scenery, "Page objects")
	var document: Booklet.Document = maker.document
	maker.queue_free()
	var printed: Booklet.Page = null
	for one: Booklet.Page in document.pages if document != null else []:
		if one.number == page:
			printed = one
	if printed == null:
		_check("the booklet has page %d" % page, false)
		return
	var html: String = _out.path_join("objects_page.html")
	var writing: FileAccess = FileAccess.open(html, FileAccess.WRITE)
	writing.store_string("\n".join([Booklet.head(document), Booklet.page_html(printed, document), Booklet.TAIL]))
	writing.close()
	var written: String = FileAccess.get_file_as_string(html)
	_check("the booklet's page %d: the picture turned 30° (%s), the words at 50%% (%s), the arrow a curve through its bends (%s)"
		% [page, written.contains("transform:rotate(30deg)"), written.contains("opacity:0.5"),
			written.contains("class=\"drawn-arrow\" d=\"M")],
		written.contains("transform:rotate(30deg)") and written.contains("opacity:0.5")
		and written.contains("class=\"drawn-arrow\" d=\"M") and written.contains(" L"))
	# What the PDF and the PNG are made from: the page read back.
	var read := BookletRead.new()
	var read_pages: Array = []
	await read.read_all(html, func(one: BookletRead.Page) -> void: read_pages.append(one))
	var picture_op: Dictionary = {}
	var words_op: Dictionary = {}
	for op: Dictionary in (read_pages[0] as BookletRead.Page).ops if not read_pages.is_empty() else []:
		if op["k"] == "image" and op.has("turn"):
			picture_op = op
		if op["k"] == "text" and str(op.get("text", "")).begins_with("Half"):
			words_op = op
	# The PDF.
	var pdf: String = _out.path_join("objects_page.pdf")
	var writer := BookletPdf.new()
	var again := BookletRead.new()
	writer.begin(pdf, again)
	await again.read_all(html, writer.page)
	writer.finish("Page objects")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(pdf)
	var content: String = _pdf_content(bytes)
	var dictionary: bool = _bytes_find(bytes, "/A50 << /ca 0.5 /CA 0.5 >>") >= 0
	var turn_at: int = content.find("0.866 0.5 -0.5 0.866 ")
	var fade_at: int = content.find("/A50 gs")
	var red: PackedVector2Array = _pdf_red_line(content)
	# Where a reader finds the words: poppler's box for them. The PDF draws
	# glyph numbers in its own embedded type (pdfcid), not the letters.
	var boxes: Array = []
	OS.execute("pdftotext", ["-bbox", ProjectSettings.globalize_path(pdf), "-"], boxes)
	var found: RegExMatch = RegEx.create_from_string("<word xMin=\"([0-9.]+)\"[^>]*>Half[^<]*<").search("".join(boxes))
	var words_x: float = found.get_string(1).to_float() / BookletPdf.PT if found != null else -1.0
	var off: Array = through.map(func(bend: Vector2) -> float: return _off_line(red, bend))
	_check("the PDF: the picture drawn turned 30° (cm at %d, then Do: %s), the words under a 50%% graphics state (%s, /ca 0.5: %s), red ink %s mm from each bend, the words at x %s mm (the guide %s)"
		% [turn_at, content.find(" Do", turn_at) > turn_at and content.find(" Do", turn_at) - turn_at < 120,
			fade_at >= 0 and content.find("BT", fade_at) > fade_at, dictionary,
			", ".join(PackedStringArray(off.map(func(d: float) -> String: return "%.2f" % d))),
			"%.2f" % words_x if found != null else "?", guides.x],
		turn_at >= 0 and content.find(" Do", turn_at) - turn_at < 120 and fade_at >= 0
		and dictionary and off.size() == 2
		and off.all(func(d: float) -> bool: return d < 0.3) and found != null
		and absf(words_x - guides.x) < 0.05)
	# The PNG, at 300 dots an inch.
	var zip: String = _out.path_join("objects_pages.zip")
	var drawer := BookletPng.new()
	root.add_child(drawer)
	await drawer.write(html, zip, "objects")
	var px: float = drawer.px_per_mm
	drawer.queue_free()
	var reader := ZIPReader.new()
	var image := Image.new()
	if reader.open(zip) == OK:
		image.load_png_from_buffer(reader.read_file("objects-%03d.png" % page))
		reader.close()
	if image.is_empty() or picture_op.is_empty():
		_check("the PNG of page %d, and the picture on it" % page, false)
		return
	image.save_png(_out.path_join("objects_page_%d.png" % page))
	var at: Rect2 = picture_op["at"]
	var pivot: Vector2 = picture_op["pivot"]
	var on := func(u: float, v: float, turn: bool) -> Color:
		var mm: Vector2 = at.position + at.size * Vector2(u, v)
		if turn:
			mm = pivot + (mm - pivot).rotated(deg_to_rad(30.0))
		return image.get_pixelv(Vector2i((mm * px).round()))
	var red_in: Color = on.call(0.78, 0.5, true)
	var white_in: Color = on.call(0.31, 0.42, true)
	var corner: Color = on.call(0.03, 0.04, false)
	var picture_red := Color(0.85, 0.2, 0.15)
	var turned_ok: bool = _like(red_in, picture_red) and _like(white_in, Color.WHITE) \
		and not _like(corner, picture_red)
	# The words: their darkest pixel half way from the ink to the page.
	var words_box := Rect2((words_op["at"] as Vector2) - Vector2(0.0, 5.0), Vector2(30, 6.5)) \
		if not words_op.is_empty() else Rect2()
	var darkest: float = 1.0
	var first_ink: float = INF
	for y: int in range(int(words_box.position.y * px), int(words_box.end.y * px)):
		for x: int in range(int(words_box.position.x * px), int(words_box.end.x * px)):
			var luminance: float = image.get_pixel(x, y).get_luminance()
			darkest = minf(darkest, luminance)
			if luminance < 0.75:
				first_ink = minf(first_ink, x / px)
	var reds: Array = through.map(func(bend: Vector2) -> bool: return _red_near(image, bend * px, 0.5 * px))
	_check("the PNG at %.0f dpi: the picture turned (red %s and white %s where it is turned to, %s at its corner unturned), the words' darkest %.2f (ink 0.10, the page 0.91), red ink at both bends %s, the words' first ink %.2f mm right of the guide"
		% [px * 25.4, red_in.to_html(false), white_in.to_html(false), corner.to_html(false), darkest,
			str(reds), first_ink - guides.x],
		turned_ok and darkest > 0.35 and darkest < 0.65 and reds.all(func(one: bool) -> bool: return one)
		and first_ink - guides.x >= -0.05 and first_ink - guides.x < 1.0)


## Where, on the page editor's page, boxes of [param sizes] (mm) go clear of
## everything on it and of each other, within its margins: a Rect2 each,
## as many as there was room for.
func _free_boxes(editor: PageEditor, sizes: Array) -> Array:
	var taken: Array = []
	for item: Dictionary in editor._items:
		taken.append((Booklet.ink_of(item["entry"]) if item["kind"] == "picture"
			else PageEditor._box_of(item)).grow(3.0))
	var out: Array = []
	var area: Rect2 = Booklet.content()
	for size: Vector2 in sizes:
		var found: bool = false
		var y: float = area.position.y
		while not found and y + size.y <= area.end.y:
			var x: float = area.position.x
			while not found and x + size.x <= area.end.x:
				var spot := Rect2(Vector2(x, y), size)
				if taken.all(func(rect: Rect2) -> bool: return not rect.intersects(spot)):
					out.append(spot)
					taken.append(spot.grow(3.0))
					found = true
				x += 2.0
			y += 2.0
	return out


## The name of the page editor's item that begins [param prefix], the last.
func _named_like(editor: PageEditor, prefix: String) -> String:
	var found: String = ""
	for name: String in editor.controls_by_name():
		if name.begins_with(prefix):
			found = name
	return found


## [param text] typed a key at a time.
func _type(text: String) -> void:
	for index: int in text.length():
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = OS.find_keycode_from_string(text[index])
			event.unicode = text.unicode_at(index) if down else 0
			event.pressed = down
			Input.parse_input_event(event)
			await process_frame
	await _frames(3)


## How far [param point] is from the line through [param line]'s points.
static func _off_line(line: PackedVector2Array, point: Vector2) -> float:
	var best: float = INF
	for index: int in line.size() - 1:
		best = minf(best, point.distance_to(Geometry2D.get_closest_point_to_segment(point,
			line[index], line[index + 1])))
	return best


## Where [param text] is in [param bytes] from [param from], or -1: a PDF
## has its fonts and pictures in it, whose bytes no string holds.
static func _bytes_find(bytes: PackedByteArray, text: String, from: int = 0) -> int:
	var hex: String = bytes.hex_encode() if from == 0 else bytes.slice(from).hex_encode()
	var key: String = text.to_ascii_buffer().hex_encode()
	var at: int = hex.find(key)
	while at >= 0 and at % 2 == 1:
		at = hex.find(key, at + 1)
	return -1 if at < 0 else from + at / 2


## A PDF's page contents, each stream inflated, one after another.
static func _pdf_content(bytes: PackedByteArray) -> String:
	var out := PackedStringArray()
	var hex: String = bytes.hex_encode()
	var key: String = "/FlateDecode /Length ".to_ascii_buffer().hex_encode()
	var at: int = 0
	while true:
		var found: int = hex.find(key, at)
		if found < 0:
			break
		if found % 2 == 1:
			at = found + 1
			continue
		var head: int = found / 2 + 21
		var length: int = 0
		while head < bytes.size() and bytes[head] >= 48 and bytes[head] <= 57:
			length = length * 10 + bytes[head] - 48
			head += 1
		var start: int = _bytes_find(bytes.slice(head, head + 40), "stream\n")
		if start < 0:
			break
		start += head + 7
		var raw: PackedByteArray = bytes.slice(start, start + length)
		var inflated: PackedByteArray = raw.decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
		var said: String = inflated.get_string_from_ascii()
		if said.contains(" cm 1 J 1 j"):
			out.append(said)
		at = (start + length) * 2
	return "\n".join(out)


## The points of the red lines a PDF's page draws (the booklet's red, a
## stroke), one after another.
static func _pdf_red_line(content: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for line: String in content.split("\n"):
		if not line.begins_with("0.816 0.063 0.071 RG"):
			continue
		var words: PackedStringArray = line.split(" ")
		for index: int in range(2, words.size()):
			if words[index] in ["m", "l"] and index >= 2:
				out.append(Vector2(words[index - 2].to_float(), words[index - 1].to_float()))
	return out


static func _like(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.12 and absf(a.g - b.g) < 0.12 and absf(a.b - b.b) < 0.12


## Whether [param image] has the booklet's red within [param radius] px of
## [param at].
static func _red_near(image: Image, at: Vector2, radius: float) -> bool:
	for y: int in range(int(at.y - radius), int(at.y + radius) + 1):
		for x: int in range(int(at.x - radius), int(at.x + radius) + 1):
			if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
				continue
			if Vector2(x, y).distance_to(at) <= radius and _like(image.get_pixel(x, y), Color("#d01012")):
				return true
	return false


# -- one set -----------------------------------------------------------------------


func _one_set(path: String, name: String) -> void:
	_name = name
	print("")
	print("%s" % name)
	var original: String = FileAccess.get_file_as_string(path)
	await _open(path)
	var stepped: bool = AuthorSteps.any(_world, _store.scenery)
	var base: String = _save()
	var diff: Array = _diff(original, base)
	_check("opened and saved with nothing changed, the file is the file (%d lines out, %d in: %s)"
		% [(diff[0] as Array).size(), (diff[1] as Array).size(), _few(diff[1])],
		(diff[0] as Array).is_empty() and _only_app_lines(diff[1]))
	await _timeline()
	var before: Dictionary = {}
	if _booklets:
		before = await _booklet("before")
	if stepped:
		await _merge(base)
		await _split(base)
		await _reorder(base)
		await _move(base)
		await _looks_one_by_one(base, name)
		await _over_mcp(base)
		await _page_by_hand(base)
		await _page_over_mcp(base)
		await _follows(base)
		await _overlap_said(base)
		await _arrows(base)
		await _signs(base)
		await _callout_by_hand(base)
		# 30050-1 turns its sub-models with ROTSTEPs of its own.
		_step_player("as opened", name == "30050-1")
	else:
		await _first_look_adopts(base)
	await _all_looks(name, before)


func _open(path: String) -> void:
	_steps.stop()
	_main.call("clear_model")
	await _frames(4)
	_main.call("_open", ProjectSettings.globalize_path(path))
	for _n: int in 600:
		if _store.awaited.is_empty():
			break
		await process_frame
	await _frames(10)
	_check("opened %s: %d parts, %s" % [path.get_file(), _world.brick_count(),
		"the author's steps" if AuthorSteps.any(_world, _store.scenery) else "no steps of its own"],
		_world.brick_count() > 10 and _store.awaited.is_empty())


## A step's look lines where the file has them: someone else's file saved
## with nothing changed is the file, its ZOOM above its STEP_NAME still;
## the zoom changed, on the line the file had it on (metalines: every look
## line was written again at the step's end, hscheck).
func _lines_in_place() -> void:
	var text: String = FileAccess.get_file_as_string("res://src/dev/fixtures/metalines/F_theirs_lf.ldr")
	_main.call("clear_model")
	await _frames(4)
	_store.open_text(text, "F_theirs_lf")
	await _frames(20)
	var path: String = _out.path_join("lines_in_place.ldr")
	_store.call("_write", path, _store.title, true)
	var saved: String = FileAccess.get_file_as_string(path)
	_check("someone else's file saved unedited: the file, byte for byte, its ZOOM above its "
		+ "STEP_NAME (%d bytes of %d)" % [saved.length(), text.length()], saved == text)
	BookletLooks.change(_world, BookletLooks.key("", 1), {"zoom": 2.0})
	_store.call("_write", path, _store.title, true)
	saved = FileAccess.get_file_as_string(path)
	var lines: PackedStringArray = saved.split("\n")
	var at: int = lines.find("0 !BRICKWORKS ZOOM 2")
	_check("...its zoom changed, on the line the file had it on (%d, was %d)" % [at,
		text.split("\n").find("0 !BRICKWORKS ZOOM 1.5")], at >= 0
		and at == text.split("\n").find("0 !BRICKWORKS ZOOM 1.5") and saved.count("ZOOM") == 1)
	await _page_in_place()


## A step's page of its own ("PAGE NEW", "PAGE ALONE") is the booklet's, not
## the steps a shared link carries ("PAGE {...}", SharedPages): someone
## else's file with a step's PAGE NEW above its parts, its zoom changed and
## saved, keeps the line where it was, and a share keeps it and takes the
## carried ones off. Up to mergekeep (2026-11-18) every save took a step's
## PAGE line out and the looks put it back by its neighbours, at the step's
## end here, and a share lost it.
func _page_in_place() -> void:
	var text: String = "\n".join(["0 FILE paged.ldr", "0 Paged", "0 Name: paged.ldr",
		"0 Author: Someone Else", "", "1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP",
		"0 !BRICKWORKS PAGE NEW", "1 1 0 -48 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 1 40 -48 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 !BRICKWORKS ZOOM 1.5", "0 STEP",
		"1 2 0 -72 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 !BRICKWORKS PAGE ALONE", "0 STEP",
		"0 NOFILE", ""])
	_main.call("clear_model")
	await _frames(4)
	_store.open_text(text, "paged")
	await _frames(20)
	var path: String = _out.path_join("page_in_place.ldr")
	BookletLooks.change(_world, BookletLooks.key("", 1), {"zoom": 2.0})
	_store.call("_write", path, _store.title, true)
	var saved: String = FileAccess.get_file_as_string(path)
	var was: PackedStringArray = text.split("\n")
	var now: PackedStringArray = saved.split("\n")
	_check("someone else's file, a step's zoom changed: its PAGE NEW where it was, above the "
		+ "step's parts (line %d, was %d), PAGE ALONE too (%d, was %d), the zoom on its line (%d)"
		% [now.find("0 !BRICKWORKS PAGE NEW"), was.find("0 !BRICKWORKS PAGE NEW"),
			now.find("0 !BRICKWORKS PAGE ALONE"), was.find("0 !BRICKWORKS PAGE ALONE"),
			now.find("0 !BRICKWORKS ZOOM 2")],
		now.find("0 !BRICKWORKS PAGE NEW") == was.find("0 !BRICKWORKS PAGE NEW")
		and now.find("0 !BRICKWORKS PAGE ALONE") == was.find("0 !BRICKWORKS PAGE ALONE")
		and now.find("0 !BRICKWORKS ZOOM 2") == was.find("0 !BRICKWORKS ZOOM 1.5"))
	# Merged with the next: the PAGE NEW's step goes on, its line where it was.
	await _timeline()
	_steps.set_mode(StepsBar.AUTHORS)
	await _frames(2)
	var said: String = _shell.change_steps("merge", [], _step_of(1))
	await _frames(2)
	_store.call("_write", path, _store.title, true)
	saved = FileAccess.get_file_as_string(path)
	now = saved.split("\n")
	_check("...then its step merged with the next (\"%s\"): PAGE NEW still on its line (%d, was %d), "
		% [said.left(40), now.find("0 !BRICKWORKS PAGE NEW"), was.find("0 !BRICKWORKS PAGE NEW")]
		+ "one STEP fewer (%d, was %d)" % [saved.count("0 STEP"), text.count("0 STEP")],
		now.find("0 !BRICKWORKS PAGE NEW") == was.find("0 !BRICKWORKS PAGE NEW")
		and saved.count("PAGE NEW") == 1 and saved.count("0 STEP") == text.count("0 STEP") - 1)
	var carried: String = text + SharedPages.HEAD + "{\"v\":1}\n" + SharedPages.PAGE \
		+ "{\"n\":1,\"b\":[0]}\n"
	_check("...and a share's strip keeps the steps' PAGE lines, the carried ones gone",
		SharedPages.strip(carried) == text)


func _timeline() -> void:
	if not _steps.visible:
		await _steps.start(_world, _library, _store.scenery)
	await _frames(4)


func _save() -> String:
	return _store.to_text(_name, true)


## The step of the model numbered [param number] showing on the timeline.
func _go(number: int) -> Instructions.Step:
	_steps.refresh(number)
	return _steps.current_step()


## The model's own steps (not inside a callout) with at least [param parts]
## parts of their own, and the step [param plus] after each in the same
## section.
func _own_steps(parts: int = 1) -> Array[Instructions.Step]:
	var out: Array[Instructions.Step] = []
	for step: Instructions.Step in _steps.steps():
		if step.callout_step == 0 and step.authored_step >= 0 and step.brick_ids.size() >= parts \
				and not step.attaches():
			out.append(step)
	return out


func _history() -> int:
	return _builder._history.size()


## After an edit said by [param words]: one undo step more than [param
## history], and the file's lines taken out and put in against [param base].
func _edited(words: String, base: String, history: int) -> Array:
	_check("%s: one undo step (%d)" % [words, _history() - history], _history() == history + 1)
	return _diff(base, _save())


## [param diff] as the edit should have left the file, said; then one undo
## gives the file back exactly.
func _judge(diff: Array, right: bool, base: String) -> void:
	_check("...the file changed only so: out %s, in %s" % [_few(diff[0]), _few(diff[1])], right)
	_builder.undo()
	await _frames(2)
	_steps.refresh()
	var back: String = _save()
	var after: Array = _diff(base, back)
	_check("...and one undo gives the file back, byte for byte (%d out, %d in)"
		% [(after[0] as Array).size(), (after[1] as Array).size()], back == base)


func _merge(base: String) -> void:
	var own: Array[Instructions.Step] = _own_steps()
	var pick: Instructions.Step = null
	for at: int in own.size() - 1:
		if own[at + 1].authored_in == own[at].authored_in \
				and _seen_as(own[at]) == _seen_as(own[at + 1]):
			pick = own[at]
			break
	if pick == null:
		_check("a step to merge with the next", false)
		return
	await _step_edit("merge", pick, [], base, -1)


func _split(base: String) -> void:
	var pick: Instructions.Step = null
	for step: Instructions.Step in _own_steps(3):
		pick = step
		break
	if pick == null:
		_check("a step of three parts to split", false)
		return
	await _step_edit("new", pick, Array(pick.brick_ids).slice(pick.brick_ids.size() / 2),
		base, 1)


func _reorder(base: String) -> void:
	var own: Array[Instructions.Step] = _own_steps()
	var can: Instructions.Step = null
	var cannot: Instructions.Step = null
	for at: int in range(1, own.size()):
		var step: Instructions.Step = own[at]
		if own[at - 1].authored_in != step.authored_in:
			continue
		var blocked: String = AuthorSteps.blocked_swap(_world, step.authored_in,
			step.authored_step, -1, _store.scenery)
		if blocked.is_empty() and can == null and _seen_as(own[at - 1]) == _seen_as(step):
			can = step
		elif not blocked.is_empty() and cannot == null:
			cannot = step
	if cannot != null:
		var history: int = _history()
		var said: String = _shell.change_steps("earlier", [], _go(cannot.number))
		_check("step %d stands on the one before: Earlier refuses (\"%s\"), no undo step"
			% [cannot.number, said], said.contains("cannot go") and _history() == history
			and _save() == base)
	else:
		_check("a step standing on the one before, to refuse", false)
	if can == null:
		_check("a step free to go earlier", false)
		return
	await _step_edit("earlier", can, [], base, 0)


func _move(base: String) -> void:
	var pick: Instructions.Step = null
	for step: Instructions.Step in _own_steps(2):
		pick = step
		break
	if pick == null:
		_check("a step of two parts to move one from", false)
		return
	await _step_edit("next", pick, [pick.brick_ids[0]], base, 99)


## A step edit by the timeline's own command on [param at]: one undo step;
## the file's parts' lines only moved, never rewritten; the steps one fewer
## ([param more] -1), one more (1) or as many (0; 99 either); every part
## seen from the same side as before; and one undo gives the file back.
## Where the sub-model has no step of only a ROTSTEP, a merge is exactly
## its STEP line out and a split one STEP line in.
func _step_edit(op: String, at: Instructions.Step, ids: Array, base: String, more: int) -> void:
	var history: int = _history()
	var views: Dictionary = _views()
	var count: int = _steps_of(at.authored_in)
	var empty: bool = _has_empty_steps(at.authored_in)
	var said: String = _shell.change_steps(op, ids, _go(at.number))
	var diff: Array = _edited("%s on step %d (\"%s\")" % [op, at.number, said], base, history)
	var out: Array = diff[0]
	var put: Array = diff[1]
	var now: int = _steps_of(at.authored_in)
	_check("...%d steps in its sub-model, now %d" % [count, now],
		now - count == more or more == 99 and absi(now - count) <= 1)
	_check("...every part seen from the side it was", _views() == views)
	var exact: bool = true
	if not empty and op == "merge":
		exact = out.size() == 1 and _is_step_line(str(out[0])) and put.is_empty()
	elif not empty and op == "new":
		exact = out.size() == put.size() - 1 and put.has("0 STEP")
	await _judge(diff, _parts_moved_only(out, put) and exact, base)


## The turn the steps are seen from, by part: what an edit of the steps
## must not change.
func _views() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.step < 0:
			continue
		out[brick.id] = JSON.stringify(BookletLooks.turn_at(_world, Assemblies.path_of(brick),
			brick.step))
	return out


func _seen_as(step: Instructions.Step) -> String:
	return JSON.stringify(BookletLooks.turn_at(_world, step.authored_in, step.authored_step))


func _steps_of(section: String) -> int:
	return AuthorSteps.steps_in(_world, section, _store.scenery).size()


## Whether the file's sub-model has a step with no part in it (a ROTSTEP
## alone, which an edit of its steps takes out).
func _has_empty_steps(section: String) -> bool:
	var steps: Array = AuthorSteps.steps_in(_world, section, _store.scenery)
	return not steps.is_empty() and int(steps[-1]) + 1 != steps.size()


## Each look alone, by the Booklet row's own commands: the file gains the
## line that says it, one undo, and the undo gives the file back.
func _looks_one_by_one(base: String, name: String) -> void:
	var own: Array[Instructions.Step] = _own_steps(2)
	var pick: Instructions.Step = own[mini(2, own.size() - 1)]
	var section: String = pick.authored_in
	var step: int = pick.authored_step
	var turned: Dictionary = BookletLooks.turn_at(_world, section, step)
	for look: Array in [
			["turn_right", "the step's last line a ROTSTEP"],
			["zoom_in", "0 !BRICKWORKS ZOOM 1.25"],
			["bigger", "0 !BRICKWORKS SIZE 1.25"],
			["new_page", "0 !BRICKWORKS PAGE NEW"],
			["alone", "0 !BRICKWORKS PAGE ALONE"],
			["parts", "0 !BRICKWORKS PARTS OFF"],
			["per_page", "0 !BRICKWORKS PER_PAGE 1"]]:
		var op: String = look[0]
		var history: int = _history()
		var said: String = _shell.change_look(op, _go(pick.number))
		if op == "turn_right":
			var now: Dictionary = BookletLooks.turn_at(_world, section, step)
			var by: float = BookletLooks._vector(now.get("turn", [0, 0, 0])).y
			var was: float = BookletLooks._vector(turned.get("turn", [0, 0, 0])).y
			_check("Turn right: step %d's view 45 degrees on (%s to %s, %s)" % [pick.number,
				was, by, str(now.get("how", ""))], is_equal_approx(fposmod(by - was, 360.0), 45.0))
			var diff: Array = _edited("Turn right on step %d (\"%s\")" % [pick.number, said], base, history)
			var out: Array = diff[0]
			var put: Array = diff[1]
			await _judge(diff, out.size() == 1 and _is_step_line(str(out[0])) and put.size() == 1 and str(put[0]).strip_edges().begins_with("0 ROTSTEP "), base)
			continue
		var line: String = look[1]
		var diff: Array = _edited("%s on step %d (\"%s\")" % [op.capitalize(), pick.number, said], base, history)
		var out: Array = diff[0]
		var put: Array = diff[1]
		await _judge(diff, out.is_empty() and put.size() == 1 and str(put[0]).strip_edges() == line, base)
	# A sub-assembly's callout: on the step that puts one on.
	var attach: Instructions.Step = null
	for one: Instructions.Step in _steps.steps():
		if one.attaches() and one.callout_step == 0 \
				and not BookletLooks.attached(_world, one, one.authored_in).is_empty():
			attach = one
			break
	if attach == null:
		print("  (no step puts a callout on in %s)" % name)
		return
	var history: int = _history()
	var said: String = _shell.change_look("callout", _go(attach.number))
	var diff: Array = _edited("Callout off on step %d (\"%s\")" % [attach.number, said], base, history)
	var out: Array = diff[0]
	var put: Array = diff[1]
	await _judge(diff, out.is_empty() and put.size() == 1 and str(put[0]).strip_edges() == "0 !BRICKWORKS CALLOUT OFF", base)


## The same over MCP, as a session does it: booklet_layout changes nothing
## and says what the pages are; edit_booklet is one undo and says it in the
## file, and the layout read again says it too.
func _over_mcp(base: String) -> void:
	var tools := AppTools.new()
	tools.app = _main
	tools.assistant = _main.get("_assistant")
	var history: int = _history()
	var layout: String = str(await tools.run("booklet_layout", {}))
	_check("booklet_layout: %s" % layout.get_slice("\n", 0).left(110),
		layout.contains("  page 2:") and _history() == history and _save() == base)
	var own: Array[Instructions.Step] = _own_steps(2)
	var pick: Instructions.Step = own[mini(3, own.size() - 1)]
	var said: String = str(await tools.run("edit_booklet", {"step": pick.number, "zoom": 1.5,
		"page": "new", "parts": false}))
	var diff: Array = _edited("edit_booklet step %d zoom 1.5, a new page, no parts list (\"%s\")"
		% [pick.number, said.left(90)], base, history)
	var put: Array = (diff[1] as Array).map(func(line: Variant) -> String: return str(line).strip_edges())
	var again: String = str(await tools.run("booklet_layout", {}))
	_check("...booklet_layout says it: %s" % _line_with(again, "%d (" % pick.number),
		_line_with(again, "%d (" % pick.number, 4000).contains("zoom 1.5x, new page, no parts list"))
	await _judge(diff, (diff[0] as Array).is_empty() and put.size() == 3
		and put.has("0 !BRICKWORKS ZOOM 1.5") and put.has("0 !BRICKWORKS PAGE NEW")
		and put.has("0 !BRICKWORKS PARTS OFF"), base)
	history = _history()
	said = str(await tools.run("edit_booklet", {"step": pick.number, "turn": 90, "tilt": 15}))
	diff = _edited("edit_booklet step %d turn 90, tilt 15 (\"%s\")" % [pick.number, said.left(90)],
		base, history)
	await _judge(diff, (diff[1] as Array).size() == 1
		and str(diff[1][0]).strip_edges().begins_with("0 ROTSTEP 15 90 0 REL"), base)
	history = _history()
	said = str(await tools.run("edit_booklet", {"step": 999}))
	_check("edit_booklet on a step there is not refuses, no undo step (\"%s\")" % said.left(70),
		said.begins_with("There is no step") and _history() == history)


static func _line_with(text: String, part: String, most: int = 150) -> String:
	for line: String in text.split("\n"):
		if line.contains(part):
			return line.strip_edges().left(most)
	return ""


## The page by hand, in Lay out the page (PageEditor): the page's first
## step's picture dragged by the mouse and let go a millimetre and a half
## off the page's top margin, which it snaps onto; its parts list widened by
## its corner; its number moved; words and a picture added; the new parts'
## outline turned off. Each one undo step, the file gaining exactly the
## line that says it (the picture its !DATA too), and one undo giving the
## file back byte for byte.
func _page_by_hand(base: String) -> void:
	var editor: PageEditor = _main.get("_page_editor")
	var own: Array[Instructions.Step] = _own_steps(2)
	var pick: Instructions.Step = own[mini(1, own.size() - 1)]
	_go(pick.number)
	await editor.open()
	await _frames(4)
	var state: Dictionary = editor.page_state()
	var first: int = int((state.get("steps", [0]) as Array)[0])
	var items: Dictionary = state.get("items", {})
	_check("Lay out the page on step %d: page %d, steps %s, %d items (%s)" % [pick.number,
		int(state.get("page", 0)), str(state.get("steps", [])), items.size(),
		", ".join(PackedStringArray(items.keys())).left(120)],
		items.has("page_picture_%d" % first) and _history() >= 0)
	var mouse: bool = DisplayServer.get_name() != "headless"
	if mouse:
		# The page's own pictures, drawn as Instructions draws them.
		var began: int = Time.get_ticks_msec()
		for _n: int in 3000:
			if (editor.page_state().get("drawn", []) as Array).size() == (state.get("steps", []) as Array).size():
				break
			await process_frame
		_check("...its %d steps' pictures drawn on it, in %.1f s" % [
			(editor.page_state().get("drawn", []) as Array).size(),
			(Time.get_ticks_msec() - began) / 1000.0],
			(editor.page_state().get("drawn", []) as Array).size() == (state.get("steps", []) as Array).size())
		await _frames(4)
		var drawn: Image = root.get_texture().get_image()
		if drawn != null:
			drawn.save_png(_out.path_join("%s_page_editor_open.png" % _name))
	# The picture, dragged.
	var history: int = _history()
	var name: String = "page_picture_%d" % first
	var at: int = editor.item_named(name)
	var was: Rect2 = editor._items[at]["rect"]
	var by := Vector2(30.0, Booklet.MARGIN + 1.5 - was.position.y)
	var others: Array = []
	for n: int in editor._items.size():
		if n != at:
			others.append(editor._items[n]["rect"])
	var want: Rect2 = Booklet.snapped_to(Rect2(was.position + by, was.size), others)["rect"]
	if mouse:
		var control: Control = editor._items[at]["control"]
		var from: Vector2 = control.get_global_rect().get_center()
		var k: float = editor._scale() * editor._canvas.get_global_transform().get_scale().x
		await _drag_mouse(from, from + by * k)
	else:
		await editor.place(at, want)
	await _until_laid(editor)
	var placed: Array = editor.page_state().get("items", {}).get(name, [])
	var diff: Array = _edited("%s %s from %s by %s to %s" % ["dragged by the mouse" if mouse
		else "placed", name, _mm(was), by, str(placed)], base, history)
	_check("...snapped onto the top margin (y %s, want %s), where the snapping rule puts it (%s)"
		% [str(placed[1]) if not placed.is_empty() else "?", Booklet.MARGIN, _mm(want)],
		not placed.is_empty() and is_equal_approx(float(placed[1]), Booklet.MARGIN)
		and absf(float(placed[0]) - want.position.x) < 0.6)
	await _judge(diff, _put_one(diff, "0 !BRICKWORKS PLACE PICTURE "), base)
	await _until_laid(editor)
	# The parts list, widened by its corner.
	name = "page_parts_%d" % first
	at = editor.item_named(name)
	if at >= 0:
		history = _history()
		was = editor._items[at]["rect"]
		if mouse:
			await _click((editor._items[at]["control"] as Control).get_global_rect().get_center())
			await _frames(3)
			var corner: Vector2 = editor._handle.get_global_rect().get_center()
			var k: float = editor._scale() * editor._canvas.get_global_transform().get_scale().x
			await _drag_mouse(corner, corner + Vector2(24.0, 0.0) * k)
		else:
			await editor.place(at, Rect2(was.position, was.size + Vector2(24.0, 0.0)))
		await _until_laid(editor)
		var wide: Array = editor.page_state().get("items", {}).get(name, [])
		diff = _edited("%s the parts list's corner by 24 mm: %s to %s" % ["dragged" if mouse else "moved",
			_mm(was), str(wide)], base, history)
		await _judge(diff, _put_one(diff, "0 !BRICKWORKS PLACE PARTS "), base)
		await _until_laid(editor)
	else:
		print("  (step %d has no parts list on its page)" % first)
	# The number, moved.
	name = "page_number_%d" % first
	at = editor.item_named(name)
	history = _history()
	was = editor._items[at]["rect"]
	await editor.place(at, Rect2(was.position + Vector2(0.0, 40.0), was.size))
	diff = _edited("step %d's number moved 40 mm down" % first, base, history)
	await _judge(diff, _put_one(diff, "0 !BRICKWORKS PLACE NUMBER "), base)
	await _until_laid(editor)
	# Words, added by the page's own button and typed over.
	history = _history()
	var said: String = await editor.add_text("Build two of these", Rect2(150, 160, 90, 14), 5.0)
	diff = _edited("Add words (\"%s\")" % said, base, history)
	_check("...shown on the page: %s" % str(editor.page_state().get("items", {}).keys().filter(
		func(item: String) -> bool: return item.begins_with("page_text"))),
		editor.page_state().get("items", {}).has("page_text_%d_0" % first))
	await _judge(diff, _put_one(diff, "0 !BRICKWORKS TEXT 150 160 90 14 5 Build two of these", true),
		base)
	await _until_laid(editor)
	# A picture of the designer's.
	history = _history()
	var picture := Image.create(64, 48, false, Image.FORMAT_RGB8)
	picture.fill(Color(0.85, 0.2, 0.15))
	picture.fill_rect(Rect2i(8, 8, 24, 24), Color(1, 1, 1))
	said = await editor.add_image(picture)
	diff = _edited("Add a picture (\"%s\")" % said, base, history)
	var put: Array = diff[1]
	var image_line: bool = put.any(func(line: Variant) -> bool:
		return str(line).strip_edges().begins_with("0 !BRICKWORKS IMAGE ") \
			and str(line).strip_edges().ends_with(BookletLooks.IMAGE_PREFIX + "1.jpg"))
	var data_line: bool = put.any(func(line: Variant) -> bool:
		return str(line).strip_edges() == "0 !DATA " + BookletLooks.IMAGE_PREFIX + "1.jpg")
	var rest: Array = put.filter(func(line: Variant) -> bool:
		return not str(line).begins_with("0 !: ") and not str(line).strip_edges().is_empty())
	await _judge(diff, (diff[0] as Array).is_empty() and image_line and data_line and rest.size() == 3
		and _put_one([[], rest.filter(func(line: Variant) -> bool:
			return not str(line).begins_with("0 !DATA"))], "0 !BRICKWORKS IMAGE "), base)
	await _until_laid(editor)
	# The new parts' outline, off for the booklet.
	history = _history()
	said = _shell.change_look("highlight", _go(pick.number))
	diff = _edited("Outline new parts off (\"%s\")" % said, base, history)
	await _judge(diff, (diff[0] as Array).is_empty() and (diff[1] as Array).size() == 1
		and str(diff[1][0]).strip_edges() == "0 !BRICKWORKS HIGHLIGHT OFF", base)
	await _until_laid(editor)
	if mouse:
		var picture_path: String = _out.path_join("%s_page_editor.png" % _name)
		var shot: Image = root.get_texture().get_image()
		if shot != null:
			shot.save_png(picture_path)
	editor.close()


## The same over MCP: edit_booklet's place= and text=, one undo each and
## the line that says it; booklet_layout says where each is.
func _page_over_mcp(base: String) -> void:
	var tools := AppTools.new()
	tools.app = _main
	tools.assistant = _main.get("_assistant")
	var own: Array[Instructions.Step] = _own_steps(2)
	var pick: Instructions.Step = own[mini(1, own.size() - 1)]
	var history: int = _history()
	var said: String = str(await tools.run("edit_booklet", {"step": pick.number,
		"place": {"item": "picture", "x": 60, "y": 30, "w": 150, "h": 110}}))
	var diff: Array = _edited("edit_booklet place picture at 60, 30, 150 x 110 (\"%s\")" % said.left(80),
		base, history)
	var layout: String = str(await tools.run("booklet_layout", {}))
	_check("...booklet_layout says it: %s" % _line_with(layout, "%d (" % pick.number),
		_line_with(layout, "%d (" % pick.number, 4000).contains("picture at 60, 30 mm (150 wide, 110 high)"))
	await _judge(diff, _put_one(diff, "0 !BRICKWORKS PLACE PICTURE 60 30 150 110", true), base)
	history = _history()
	said = str(await tools.run("edit_booklet", {"step": pick.number,
		"text": {"words": "Turn the model round", "x": 20, "y": 170, "w": 70, "h": 10, "size": 4.5}}))
	diff = _edited("edit_booklet text \"Turn the model round\" (\"%s\")" % said.left(80), base, history)
	layout = str(await tools.run("booklet_layout", {}))
	_check("...booklet_layout says it: %s" % _line_with(layout, "%d (" % pick.number),
		_line_with(layout, "%d (" % pick.number, 4000).contains("text \"Turn the model round\" at 20, 170 mm"))
	await _judge(diff, _put_one(diff, "0 !BRICKWORKS TEXT 20 170 70 10 4.5 Turn the model round", true),
		base)
	history = _history()
	said = str(await tools.run("edit_booklet", {"step": pick.number, "highlight": false}))
	diff = _edited("edit_booklet highlight false (\"%s\")" % said.left(80), base, history)
	await _judge(diff, (diff[0] as Array).is_empty() and (diff[1] as Array).size() == 1
		and str(diff[1][0]).strip_edges() == "0 !BRICKWORKS HIGHLIGHT OFF", base)
	history = _history()
	said = str(await tools.run("edit_booklet", {"step": pick.number, "place": {"item": "picture",
		"x": 60}}))
	_check("edit_booklet place without y refuses, no undo step (\"%s\")" % said.left(70),
		said.contains("needs x and y") and _history() == history)


## What is placed goes with its step. A step's picture placed by hand in its
## room on the page, words put on its page; then two steps before it merged,
## so the pages flow again and the step lands in another room: its picture
## and words are in that room, where they were in the old one, and nothing on
## any page lies on anything else. Every undo back gives the file back.
func _follows(base: String) -> void:
	var editor: PageEditor = _main.get("_page_editor")
	var laid: Array[Booklet.Page] = await _laid()
	var target: Booklet.Entry = null
	for page: Booklet.Page in laid:
		if page.kind == "steps" and page.number > 2 and page.entries.size() >= 2:
			target = page.entries[page.entries.size() - 1]
			break
	if target == null:
		_check("a page of two steps or more to lay out by hand", false)
		return
	var history: int = _history()
	var room: Rect2 = target.panel
	var want := Rect2(room.position + room.size * Vector2(0.38, 0.12), room.size * 0.6)
	_go(target.number)
	await editor.open()
	await _until_laid(editor)
	var at: int = editor.item_named("page_picture_%d" % target.number)
	if at < 0:
		_check("step %d's picture on Lay out the page" % target.number, false)
		editor.close()
		return
	await editor.place(at, want)
	await _until_laid(editor)
	var words: String = _shell.change_look("text", _go(target.number), {"text": "Mind the hinge",
		"at": [room.position.x + 2.0, room.end.y - 10.0, 46.0, 8.0], "size": 4.0,
		"room": BookletLooks.said_rect(room)})
	editor.close()
	var saved: String = _save()
	_check("step %d's picture placed in its room %s at %s, and words (\"%s\"): the file says the room"
		% [target.number, _mm(room), _mm(want), words],
		saved.contains("0 !BRICKWORKS PANEL %s" % BookletLooks._numbers_said(BookletLooks.said_rect(room)))
		and _history() == history + 2)
	# The two steps before its page merged, and the next pair, until the step
	# lands in another room.
	var own: Array[Instructions.Step] = _own_steps()
	var moved: Booklet.Entry = null
	var merged: String = ""
	for n: int in own.size() - 1:
		if own[n + 1].number >= target.number - 1:
			break
		if own[n + 1].authored_in != own[n].authored_in or _seen_as(own[n]) != _seen_as(own[n + 1]):
			continue
		var before: int = _history()
		merged = _shell.change_steps("merge", [], _go(own[n].number))
		if _history() == before:
			continue
		for page: Booklet.Page in await _laid():
			for entry: Booklet.Entry in page.entries:
				if page.kind == "steps" and entry.place.has("picture"):
					moved = entry
		if moved != null and not BookletLooks.same_room(moved.panel, room):
			merged = "step %d merged with the next (\"%s\")" % [own[n].number, merged]
			break
		moved = null
		_builder.undo()
		await _frames(2)
		_steps.refresh()
	if moved == null:
		# No merge before it moves it (a short booklet): the step given a page
		# alone, which gives it the whole page.
		merged = _shell.change_look("alone", _go(target.number))
		for page: Booklet.Page in await _laid():
			for entry: Booklet.Entry in page.entries:
				if page.kind == "steps" and entry.place.has("picture"):
					moved = entry
		if moved != null and BookletLooks.same_room(moved.panel, room):
			moved = null
	if moved == null:
		_check("a merge before step %d that moves it to another room" % target.number, false)
	else:
		var went: Rect2 = BookletLooks._moved(want, room, moved.panel)
		var note: Rect2 = BookletLooks.rect_of((moved.notes[0] as Dictionary).get("at", [])) \
			if not moved.notes.is_empty() else Rect2()
		_check("%s: step %d (now %d) went from room %s to %s, its picture with it (%s, want %s), its words in its room (%s)"
			% [merged, target.number, moved.number, _mm(room), _mm(moved.panel), _mm(moved.rect),
				_mm(went), _mm(note)],
			moved.rect.position.distance_to(went.position) < 0.3
			and moved.rect.size.distance_to(went.size) < 0.3
			and moved.panel.grow(1.0).encloses(Booklet.ink_of(moved))
			and moved.panel.grow(1.0).encloses(note))
		var on_top: String = _on_top(await _laid())
		_check("...and nothing on any page lies on anything else: %s" % on_top, on_top == "none")
	while _history() > history:
		_builder.undo()
	await _frames(2)
	_steps.refresh()
	_check("...undone, the file as it was", _save() == base and _history() == history)


## Two items dropped on each other: on a page of two steps, the second
## step's picture dragged onto the first's model. The page says so, outlines
## it in red, and lays out nothing on anything else; the file keeps the
## picture where it was dropped.
func _overlap_said(base: String) -> void:
	var editor: PageEditor = _main.get("_page_editor")
	var laid: Array[Booklet.Page] = await _laid()
	var page: Booklet.Page = null
	for one: Booklet.Page in laid:
		if one.kind == "steps" and one.entries.size() >= 2:
			page = one
			break
	if page == null:
		_check("a page of two steps to drop one on the other", false)
		return
	var first: Booklet.Entry = page.entries[0]
	var second: Booklet.Entry = page.entries[1]
	var history: int = _history()
	_go(second.number)
	await editor.open()
	await _until_laid(editor)
	var at: int = editor.item_named("page_picture_%d" % second.number)
	var ink: Rect2 = Booklet.ink_of(first)
	if DisplayServer.get_name() != "headless":
		# Dragged by the mouse over step 1's model and held: the page says so
		# before it is let go.
		var control: Control = editor._items[at]["control"]
		var k: float = editor._scale() * editor._canvas.get_global_transform().get_scale().x
		var scale: Vector2 = Vector2(DisplayServer.window_get_size()) / root.get_visible_rect().size
		var from: Vector2 = control.get_global_rect().get_center()
		var to: Vector2 = from + (ink.get_center() - second.rect.get_center()) * k
		var down := InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.pressed = true
		down.position = from * scale
		down.global_position = down.position
		Input.parse_input_event(down)
		await _frames(3)
		for n: int in range(1, 9):
			var step := InputEventMouseMotion.new()
			step.position = from.lerp(to, n / 8.0) * scale
			step.global_position = step.position
			step.button_mask = MOUSE_BUTTON_MASK_LEFT
			Input.parse_input_event(step)
			await _frames(2)
		var held: String = str(editor.page_state().get("said", ""))
		_check("step %d's picture held over step %d's model: \"%s\"" % [second.number, first.number,
			held.left(90)], held.begins_with("Over "))
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.pressed = false
		up.position = to * scale
		up.global_position = up.position
		Input.parse_input_event(up)
		await _frames(4)
		await _until_laid(editor)
	else:
		await editor.place(at, Rect2(ink.get_center() - second.rect.size * 0.25, second.rect.size * 0.5))
	await _until_laid(editor)
	var state: Dictionary = editor.page_state()
	var after: Array[Booklet.Page] = await _laid()
	var now: Booklet.Page = null
	for one: Booklet.Page in after:
		if one.number == page.number:
			now = one
	_check("step %d's picture dropped on step %d's: the page says \"%s\", %s outlined" % [
		second.number, first.number, str(state.get("said", "")).left(110),
		str((state.get("overlaps", {}) as Dictionary).keys())],
		str(state.get("said", "")).begins_with("Overlapping:")
		and not (state.get("overlaps", {}) as Dictionary).is_empty())
	_check("...laid out with nothing on anything else (%s), step %d's picture where it was dropped"
		% [_on_top(after), second.number], now != null and _on_top(after) == "none"
		and (now.entries[1] as Booklet.Entry).place.has("picture"))
	if DisplayServer.get_name() != "headless":
		for _n: int in 3000:
			if (editor.page_state().get("drawn", []) as Array).size() == now.entries.size():
				break
			await process_frame
		await _frames(4)
		var shot: Image = root.get_texture().get_image()
		if shot != null:
			shot.save_png(_out.path_join("%s_page_editor_overlap.png" % _name))
	editor.close()
	_builder.undo()
	await _frames(2)
	_steps.refresh()
	_check("...undone, the file as it was", _save() == base and _history() == history)


## The designer's own arrows, on Lay out the page: Draw an arrow pressed and
## a drag on the page from where it starts to where it points, its middle
## dragged to bend it, Arrow colour and Arrow width, Ctrl-Z; then one over
## MCP, which booklet_layout lists. Each one undo and the file's one line
## (with the step's room the first time), and the file back at the end.
func _arrows(base: String) -> void:
	var editor: PageEditor = _main.get("_page_editor")
	var own: Array[Instructions.Step] = _own_steps(2)
	var pick: Instructions.Step = own[mini(1, own.size() - 1)]
	var history: int = _history()
	var start: int = history
	_go(pick.number)
	await editor.open()
	await _until_laid(editor)
	var mouse: bool = DisplayServer.get_name() != "headless"
	var from := Vector2(40.0, 60.0)
	var to := Vector2(90.0, 95.0)
	var k: float = editor._scale() * editor._canvas.get_global_transform().get_scale().x
	var origin: Vector2 = editor._canvas.get_global_rect().position
	if mouse:
		await _click((editor.controls_by_name()["page_add_arrow"] as Control).get_global_rect().get_center())
		_check("Draw an arrow pressed: the page is ready to draw on", bool(editor.page_state().get("arrow_mode", false)))
		await _drag_mouse(origin + from * k, origin + to * k)
	else:
		await editor.add_arrow(from, to)
	await _until_laid(editor)
	var arrows: Dictionary = editor.page_state().get("arrows", {})
	var diff: Array = _edited("an arrow %s from %s to %s mm on page %d: %s" % [
		"dragged by the mouse" if mouse else "drawn", from, to, int(editor.page_state().get("page", 0)),
		JSON.stringify(arrows)], base, history)
	var line: Array = (diff[1] as Array).filter(func(one: Variant) -> bool:
		return str(one).begins_with("0 !BRICKWORKS ARROW "))
	var words: PackedStringArray = str(line[0]).strip_edges().split(" ") if not line.is_empty() \
		else PackedStringArray()
	_check("...the file says it: %s" % (str(line[0]).strip_edges() if not line.is_empty() else "no ARROW line"),
		_put_one(diff, "0 !BRICKWORKS ARROW RED 0.9 ") and words.size() == 9
		and Vector2(words[5].to_float(), words[6].to_float()).distance_to(from) < Booklet.SNAP + 0.2
		and Vector2(words[7].to_float(), words[8].to_float()).distance_to(to) < Booklet.SNAP + 0.2
		and arrows.size() == 1)
	var name: String = arrows.keys()[0] if not arrows.is_empty() else ""
	var at: int = editor.item_named(name)
	if at < 0:
		editor.close()
		while _history() > start:
			_builder.undo()
		return
	editor._select(at)
	await _frames(3)
	# Its middle dragged 15 mm aside: bent.
	history = _history()
	var shown: Array = (editor.page_state().get("arrows", {})[name] as Dictionary)["at"]
	var middle := Vector2((float(shown[0]) + float(shown[2])) * 0.5, (float(shown[1]) + float(shown[3])) * 0.5)
	var aside: Vector2 = Vector2(float(shown[3]) - float(shown[1]), float(shown[0]) - float(shown[2])).normalized() * 15.0
	if mouse:
		var handle: Control = editor.controls_by_name().get("page_arrow_add_1")
		await _drag_mouse(handle.get_global_rect().get_center(), handle.get_global_rect().get_center() + aside * k)
	else:
		editor._shell.change_look("arrow_edit", editor._items[at]["step"], {"index": 0,
			"at": shown.slice(0, 4) + [middle.x + aside.x, middle.y + aside.y],
			"room": BookletLooks.said_rect((editor._items[at]["entry"] as Booklet.Entry).panel)})
		await editor._lay_out(pick.number)
	await _until_laid(editor)
	var bent: Array = ((editor.page_state().get("arrows", {}) as Dictionary).get(name, {}) as Dictionary).get("at", [])
	_check("...its middle dragged %.0f mm aside: bent through %s, want near %s, one undo step (%d)"
		% [aside.length(), str(bent.slice(4)), middle + aside, _history() - history],
		bent.size() == 6 and Vector2(float(bent[4]), float(bent[5])).distance_to(middle + aside) < 1.0
		and _history() == history + 1 and _line_with(_save(), "!BRICKWORKS ARROW").strip_edges()
			.split(" ").size() == 11)
	# Colour and width by the page's buttons.
	history = _history()
	at = editor.item_named(name)
	editor._select(at)
	if mouse:
		await _click((editor.controls_by_name()["page_arrow_colour"] as Control).get_global_rect().get_center())
	else:
		await editor._pressed("page_arrow_colour")
	await _until_laid(editor)
	at = editor.item_named(name)
	editor._select(at)
	if mouse:
		await _click((editor.controls_by_name()["page_arrow_width"] as Control).get_global_rect().get_center())
	else:
		await editor._pressed("page_arrow_width")
	await _until_laid(editor)
	var styled: Dictionary = (editor.page_state().get("arrows", {}) as Dictionary).get(name, {})
	var saved: String = _save()
	_check("Arrow colour and Arrow width: %s, %s mm, two undo steps (%d); the file: %s" % [
		styled.get("colour", "?"), styled.get("width", "?"), _history() - history,
		_line_with(saved, "!BRICKWORKS ARROW").strip_edges()],
		str(styled.get("colour", "")) == "black" and is_equal_approx(float(styled.get("width", 0.0)), 1.4)
		and _history() == history + 2 and _line_with(saved, "!BRICKWORKS ARROW").strip_edges().begins_with("0 !BRICKWORKS ARROW BLACK 1.4 "))
	# Undone, the page laid out again by the editor itself, as a person sees it.
	if mouse:
		await _key(KEY_Z, true)
	else:
		_builder.undo()
	await _until_laid(editor)
	styled = (editor.page_state().get("arrows", {}) as Dictionary).get(name, {})
	_check("...Ctrl-Z: the width back, the colour kept (%s, %s mm)" % [styled.get("colour", "?"),
		styled.get("width", "?")], str(styled.get("colour", "")) == "black"
		and is_equal_approx(float(styled.get("width", 0.0)), 0.9))
	if mouse:
		var shot: Image = root.get_texture().get_image()
		if shot != null:
			shot.save_png(_out.path_join("%s_page_editor_arrow.png" % _name))
	editor.close()
	while _history() > start:
		_builder.undo()
	await _frames(2)
	_steps.refresh()
	_check("...undone, the file as it was", _save() == base)
	# Over MCP.
	var tools := AppTools.new()
	tools.app = _main
	tools.assistant = _main.get("_assistant")
	history = _history()
	var said: String = str(await tools.run("edit_booklet", {"step": pick.number,
		"arrow": {"x1": 30, "y1": 40, "x2": 70, "y2": 80, "bx": 60, "by": 45, "colour": "black"}}))
	diff = _edited("edit_booklet arrow from 30, 40 to 70, 80 through 60, 45, black (\"%s\")" % said.left(90),
		base, history)
	var layout: String = str(await tools.run("booklet_layout", {}))
	var listed: String = _line_with(layout, "%d (" % pick.number, 4000)
	_check("...booklet_layout lists it: %s" % listed.substr(maxi(0, listed.find("arrow") - 10), 120),
		listed.contains("a black arrow from 30, 40 to 70, 80 mm, bent through 60, 45, 0.9 mm wide"))
	await _judge(diff, _put_one(diff, "0 !BRICKWORKS ARROW BLACK 0.9 30 40 70 80 60 45", true), base)
	said = str(await tools.run("edit_booklet", {"step": pick.number, "arrow": {"x1": 30}}))
	_check("edit_booklet arrow without its points refuses, no undo step (\"%s\")" % said.left(70),
		said.contains("where it starts") and _history() == history)


## The turn sign. A step tilted 30 degrees lower than the one before has
## none (under the 45 a turn over needs); 60 lower has one, under its
## number. Taken off (TURN_SIGN OFF, one line, one undo), it is off; on Lay
## out the page it is a faint sign that Put back puts back and Delete takes
## off again; over MCP sign=false takes it off and booklet_layout says so.
func _signs(base: String) -> void:
	var own: Array[Instructions.Step] = _own_steps(1)
	var pick: Instructions.Step = null
	for n: int in range(2, own.size() - 1):
		if own[n].authored_in == own[n - 1].authored_in and _seen_as(own[n]) == _seen_as(own[n - 1]):
			pick = own[n]
			break
	if pick == null:
		_check("a step seen as the one before it, to tilt", false)
		return
	var start: int = _history()
	var number: int = pick.number
	_shell.change_look("tilt_down", _go(number))
	_shell.change_look("tilt_down", _go(number))
	var entry: Booklet.Entry = _entry_in(await _laid(), number)
	_check("step %d tilted 30° lower than step %d: no turn sign (%s)" % [number, number - 1,
		BookletLooks.said(_world, pick.authored_in, pick.authored_step)],
		entry != null and not entry.turned)
	_shell.change_look("tilt_down", _go(number))
	_shell.change_look("tilt_down", _go(number))
	entry = _entry_in(await _laid(), number)
	_check("...60° lower: the turn sign, under its number (%s)" % [_mm(Booklet.sign_rect(entry))
		if entry != null else "?"], entry != null and entry.turned
		and Booklet.sign_rect(entry).position.y >= entry.number_at.y + entry.number_size
		and absf(Booklet.sign_rect(entry).position.x - entry.number_at.x) < 0.01)
	var before: String = _save()
	var history: int = _history()
	var said: String = _shell.change_look("sign", _go(number))
	var diff: Array = _edited("its sign taken off (\"%s\")" % said, before, history)
	entry = _entry_in(await _laid(), number)
	_check("...the file: %s; laid out without it" % str(diff[1]), (diff[0] as Array).is_empty()
		and (diff[1] as Array).size() == 1
		and str(diff[1][0]).strip_edges() == "0 !BRICKWORKS TURN_SIGN OFF"
		and entry != null and not entry.turned and entry.sign_off)
	# On Lay out the page: put back, and taken off again.
	var editor: PageEditor = _main.get("_page_editor")
	_go(number)
	await editor.open()
	await _until_laid(editor)
	var name: String = "page_sign_%d" % number
	var at: int = editor.item_named(name)
	var mouse: bool = DisplayServer.get_name() != "headless"
	if at >= 0:
		editor._select(at)
		if mouse:
			await _click((editor.controls_by_name()["page_put_back"] as Control).get_global_rect().get_center())
		else:
			await editor._pressed("page_put_back")
		await _until_laid(editor)
		var back: bool = not _save().contains("TURN_SIGN OFF")
		at = editor.item_named(name)
		if at >= 0:
			editor._select(at)
			if mouse:
				await _click((editor._items[at]["control"] as Control).get_global_rect().get_center())
				await _key(KEY_DELETE)
			else:
				await editor._pressed("page_put_back")
			await _until_laid(editor)
		_check("Lay out the page: the faint sign put back (%s), and Delete takes it off again (%s)"
			% [back, _save().contains("TURN_SIGN OFF")], back and _save().contains("TURN_SIGN OFF")
			and _history() == history + 3)
		if mouse:
			var shot: Image = root.get_texture().get_image()
			if shot != null:
				shot.save_png(_out.path_join("%s_page_editor_sign.png" % _name))
	else:
		_check("Lay out the page shows step %d's sign, off" % number, false)
	editor.close()
	# Over MCP.
	var tools := AppTools.new()
	tools.app = _main
	tools.assistant = _main.get("_assistant")
	said = str(await tools.run("edit_booklet", {"step": number, "sign": true}))
	var on: bool = not _save().contains("TURN_SIGN OFF")
	said = str(await tools.run("edit_booklet", {"step": number, "sign": false}))
	var layout: String = str(await tools.run("booklet_layout", {}))
	_check("edit_booklet sign=true puts it back (%s), sign=false takes it off: \"%s\"" % [on,
		said.left(90)], on and _save().contains("TURN_SIGN OFF")
		and _line_with(layout, "%d (" % number, 4000).contains("no turn sign"))
	while _history() > start:
		_builder.undo()
	await _frames(2)
	_steps.refresh()
	_check("...undone, the file as it was", _save() == base)


## A callout's own page laid out by hand: a sub-assembly built on pages of
## its own (its callout turned off), Lay out the page shown on that page
## (Next page), its first step's picture dragged, and an arrow drawn; each
## one undo, its line in the sub-model's part of the file; laid out again,
## the picture where it was put. Undone, the file as it was.
func _callout_by_hand(base: String) -> void:
	var unit: String = ""
	var attach: Instructions.Step = null
	for one: Instructions.Step in _steps.steps():
		if one.attaches() and one.callout_step == 0 \
				and not BookletLooks.attached(_world, one, one.authored_in).is_empty():
			attach = one
			unit = BookletLooks.definition_of(BookletLooks.attached(_world, one, one.authored_in))
			break
	if attach == null:
		print("  (no sub-assembly to build on pages of its own)")
		return
	var start: int = _history()
	_shell.change_look("callout", _go(attach.number))
	var editor: PageEditor = _main.get("_page_editor")
	_go(attach.number)
	await editor.open()
	await _until_laid(editor)
	# Its own pages come before the page of the step that puts it on:
	# Previous page or Next page to the first of them.
	var target: int = -1
	for one: Booklet.Page in editor._pages:
		if one.kind == "callout" and target < 0:
			target = one.number
	var page: int = -1
	for n: int in 30:
		var now: int = int(editor.page_state().get("page", -1))
		# The first of its pages, not the first met: from the attach step,
		# Previous page meets its last page first once it takes two.
		if str(editor.page_state().get("kind", "")) == "callout" and now == target:
			page = now
			break
		if target < 0:
			break
		var button: String = "page_prev" if now > target else "page_next"
		if DisplayServer.get_name() != "headless":
			await _click((editor.controls_by_name()[button] as Control).get_global_rect().get_center())
		else:
			editor._pressed(button)
		await _frames(2)
		if int(editor.page_state().get("page", -1)) == now:
			break
	var state: Dictionary = editor.page_state()
	_check("Lay out the page, Previous or Next page to the %s's own page: page %d, \"%s\", %d items" % [unit, page,
		editor._title.text, (state.get("items", {}) as Dictionary).size()],
		page > 0 and (state.get("items", {}) as Dictionary).has("page_picture_1"))
	if page <= 0:
		editor.close()
		while _history() > start:
			_builder.undo()
		return
	var history: int = _history()
	var at: int = editor.item_named("page_picture_1")
	var was: Rect2 = editor._items[at]["rect"]
	var frame: Rect2 = editor._pages[editor._at].frame
	var want := Rect2(frame.position + Vector2(60.0, 30.0), Vector2(90.0, 70.0))
	if DisplayServer.get_name() != "headless":
		var control: Control = editor._items[at]["control"]
		var k: float = editor._scale() * editor._canvas.get_global_transform().get_scale().x
		var from: Vector2 = control.get_global_rect().get_center()
		await _drag_mouse(from, from + (want.position - was.position) * k)
		await _until_laid(editor)
		at = editor.item_named("page_picture_1")
		if at >= 0:
			await editor.place(at, Rect2(editor._items[at]["rect"].position, want.size))
	else:
		await editor.place(at, want)
	await _until_laid(editor)
	var placed: Array = (editor.page_state().get("items", {}) as Dictionary).get("page_picture_1", [])
	var keyed: String = ""
	for name: String in _world.step_looks:
		if name.begins_with(unit + "|") and (_world.step_looks[name] as Dictionary).has("place"):
			keyed = name
	_check("...its first step's picture dragged and sized: at %s, page %d still shown; kept on the %s's step (%s) and in the file: %s" % [
		str(placed), int(editor.page_state().get("page", -1)), unit, keyed,
		_line_with(_save(), "!BRICKWORKS PLACE PICTURE")],
		not placed.is_empty() and int(editor.page_state().get("page", -1)) == page
		and not keyed.is_empty() and _save().contains("0 !BRICKWORKS PLACE PICTURE")
		and _history() >= history + 1)
	var drawn: String = await editor.add_arrow(want.position + Vector2(-30.0, 40.0), want.get_center())
	_check("...an arrow drawn on it (\"%s\"): %s" % [drawn.left(70), _line_with(_save(), "!BRICKWORKS ARROW")],
		(editor.page_state().get("arrows", {}) as Dictionary).size() == 1
		and int(editor.page_state().get("page", -1)) == page)
	var laid: Array[Booklet.Page] = await _laid()
	var entry: Booklet.Entry = null
	for one: Booklet.Page in laid:
		if one.number == page and one.kind == "callout":
			entry = one.entries[0]
	_check("...laid out again: the %s's step 1 at %s, %d arrow" % [unit,
		_mm(entry.rect) if entry != null else "?", entry.drawn_arrows.size() if entry != null else 0],
		entry != null and entry.place.has("picture") and entry.drawn_arrows.size() == 1
		and entry.rect.position.distance_to(Vector2(float(placed[0]), float(placed[1]))) < 0.2)
	if DisplayServer.get_name() != "headless":
		for _n: int in 3000:
			if not (editor.page_state().get("drawn", []) as Array).is_empty():
				break
			await process_frame
		await _frames(4)
		var shot: Image = root.get_texture().get_image()
		if shot != null:
			shot.save_png(_out.path_join("%s_page_editor_callout.png" % _name))
	editor.close()
	while _history() > start:
		_builder.undo()
	await _frames(2)
	_steps.refresh()
	_check("...undone, the file as it was", _save() == base)


## Step [param number]'s entry on [param pages] of steps, or null.
static func _entry_in(pages: Array, number: int) -> Booklet.Entry:
	for page: Booklet.Page in pages:
		if page.kind != "steps":
			continue
		for entry: Booklet.Entry in page.entries:
			if entry.number == number:
				return entry
	return null


## The booklet's pages laid out now, without pictures.
func _laid() -> Array[Booklet.Page]:
	var maker := BookletMaker.new()
	maker.library = _library
	_main.add_child(maker)
	var pages: Array[Booklet.Page] = await maker.lay_out_only(_world, _store.scenery, _name)
	maker.queue_free()
	return pages


## What lies on what on [param pages] of steps (Booklet.things_on): "none",
## or the first few.
static func _on_top(pages: Array) -> String:
	var found := PackedStringArray()
	for page: Booklet.Page in pages:
		if page.kind != "steps":
			continue
		var things: Array = Booklet.things_on(page)
		for a: int in things.size():
			for b: int in range(a + 1, things.size()):
				var shared: Rect2 = (things[a]["rect"] as Rect2).intersection(things[b]["rect"])
				if shared.size.x > Booklet.OVERLAP and shared.size.y > Booklet.OVERLAP:
					found.append("page %d: step %d's %s on step %d's %s" % [page.number,
						(things[b]["entry"] as Booklet.Entry).number, things[b]["kind"],
						(things[a]["entry"] as Booklet.Entry).number, things[a]["kind"]])
	return "none" if found.is_empty() else ", ".join(found.slice(0, 3))


## Whether [param diff] (lines out, lines in) is one line put in that says
## [param line] (begins with it, or is it when [param exact]), with the
## PANEL line the step's first thing placed on its page brings: the room
## the step has on its page, which what is placed goes with.
static func _put_one(diff: Array, line: String, exact: bool = false) -> bool:
	var put: Array = (diff[1] as Array).map(func(one: Variant) -> String: return str(one).strip_edges())
	var rooms: Array = put.filter(func(one: String) -> bool: return one.begins_with("0 !BRICKWORKS PANEL "))
	var rest: Array = put.filter(func(one: String) -> bool: return not one.begins_with("0 !BRICKWORKS PANEL "))
	return (diff[0] as Array).is_empty() and rooms.size() == 1 and rest.size() == 1 \
		and (str(rest[0]) == line if exact else str(rest[0]).begins_with(line))


## The step player (Build it, a shared link) sees each step from where its
## designer turned it, as the booklet draws it (BuildSteps.view).
func _step_player(when: String, need: bool = true) -> void:
	var made: Array[Instructions.Step] = _steps.steps()
	var pages: BuildSteps = BuildSteps.of(_world, _library, made, _store.scenery)
	var turned: int = 0
	var wrong: Array = []
	for page: int in range(1, pages.last() + 1):
		var step: Instructions.Step = pages.step_of(page)
		if step == null or step.authored_step < 0:
			continue
		var turn: Dictionary = BookletLooks.turn_at(_world, step.authored_in, step.authored_step)
		if turn.is_empty():
			continue
		turned += 1
		var from: Vector3 = pages.view(page)["from"]
		if (from - BookletLooks.direction(turn)).length() > 0.001:
			wrong.append(page)
	_check("the step player, %s: %d of %d pages turned as the designer turned them%s" % [when,
		turned - wrong.size(), turned, (", not %s" % str(wrong.slice(0, 5))) if not wrong.is_empty()
		else ""], (turned > 0 or not need) and wrong.is_empty())


## Until the page is laid out of the model as it is now: no lay-out under way
## and the history it read the history now, three frames running. A lay-out
## a change stopped (the store's touch a frame after an undo) is laid again
## by the editor's next frame, and between the two nothing is laying: read
## there, the page was the one before the change.
func _until_laid(editor: PageEditor) -> void:
	var current: int = 0
	for _n: int in 600:
		if not editor.visible:
			break
		var builder: Builder = DocumentManager.active_doc(_main).builder
		var now: bool = not bool(editor.page_state().get("laying", false)) \
			and editor.get("_seen_history") == PageEditor._state_now(builder)
		current = current + 1 if now else 0
		if current >= 3:
			break
		await process_frame
	await _frames(3)


## The pixels of the outline's orange (booklet_ink's new_colour) in the
## first eight steps' pictures of [param entries] (number -> [entry, page]).
static func _orange(entries: Dictionary) -> int:
	var count: int = 0
	var numbers: Array = entries.keys()
	numbers.sort()
	for number: Variant in numbers.slice(0, 8):
		var entry: Booklet.Entry = entries[number][0]
		var uri: String = entry.image
		var image := Image.new()
		# A page laid out by hand has its pictures clear behind the model, in WebP.
		var read: int = image.load_jpg_from_buffer(Marshalls.base64_to_raw(uri.get_slice(",", 1))) \
			if uri.begins_with("data:image/jpeg;base64,") else (
				image.load_webp_from_buffer(Marshalls.base64_to_raw(uri.get_slice(",", 1)))
				if uri.begins_with("data:image/webp;base64,") else ERR_FILE_UNRECOGNIZED)
		if read != OK:
			continue
		var data: PackedByteArray = image.get_data()
		var channels: int = 4 if image.get_format() == Image.FORMAT_RGBA8 else 3
		for at: int in range(0, data.size() - channels, channels * 2):
			if data[at] > 225 and data[at + 1] > 100 and data[at + 1] < 165 and data[at + 2] < 70:
				count += 1
	return count


static func _mm(rect: Rect2) -> String:
	return "[%.1f, %.1f, %.1f, %.1f]" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


## A model with no steps of its own given a look: the worked-out steps
## taken in the same undo, and that undo takes both back.
func _first_look_adopts(base: String) -> void:
	var history: int = _history()
	var at: Instructions.Step = _go(3)
	var said: String = _shell.change_look("zoom_in", at)
	var saved: String = _save()
	_check("a model with no steps of its own, Zoom in on step 3 (\"%s\"): one undo step, the "
		% said + "worked-out steps its own", _history() == history + 1
		and AuthorSteps.any(_world, _store.scenery))
	# Someone else's file takes the steps in place (keeptext): its own Author
	# line says they are the author's, so the app's mark is needed only on a
	# file the app wrote. Read back, they must be the author's either way.
	var reread: LdrModel = LdrModel.parse(saved, "saved.ldr")
	_check("...saved with its steps, read back as the author's, and the zoom",
		saved.contains("\n0 STEP") and reread != null and reread.steps_are_authored()
		and saved.contains("0 !BRICKWORKS ZOOM 1.25"))
	_builder.undo()
	await _frames(2)
	_steps.set_mode(0)
	_steps.refresh()
	_check("...and one undo: no steps of its own again, no looks, the file as it was",
		not AuthorSteps.any(_world, _store.scenery) and _world.step_looks.is_empty()
		and _save() == base)


# -- every look at once, the file and the booklet --------------------------------


func _all_looks(name: String, before: Dictionary) -> void:
	var adopted: bool = not AuthorSteps.any(_world, _store.scenery)
	var own: Array[Instructions.Step] = _own_steps(1)
	if own.size() < 6:
		own = []
		for step: Instructions.Step in _steps.steps():
			if step.callout_step == 0 and not step.attaches():
				own.append(step)
	if own.size() < 7:
		_check("seven steps of the model's own to set (%d)" % own.size(), false)
		return
	var history: int = _history()
	var picks: Dictionary = {
		"turn": own[1].number, "zoom": own[2].number, "new": own[3].number,
		"alone": own[4].number, "parts": own[5].number, "size": own[6].number}
	_shell.change_look("turn_right", _go(int(picks["turn"])))
	_shell.change_look("turn_right", _go(int(picks["turn"])))
	_shell.change_look("tilt_up", _go(int(picks["turn"])))
	# Zoom by the row's own button, clicked, twice; and Ctrl-Z, Ctrl-Shift-Z.
	_go(int(picks["zoom"]))
	await _frames(6)
	var zoom: Button = _steps.controls_by_name().get("booklet_zoom_in")
	# Headless there are no clicks to give: the commands themselves, there.
	if DisplayServer.get_name() == "headless":
		_shell.change_look("zoom_in", _go(int(picks["zoom"])))
		_shell.change_look("zoom_in", _go(int(picks["zoom"])))
	elif zoom != null and zoom.is_visible_in_tree():
		await _click(zoom.get_global_rect().get_center())
		await _click(zoom.get_global_rect().get_center())
		var said: String = str(_steps.page_state().get("look", ""))
		_check("Zoom in on the Booklet row, clicked twice: \"%s\"" % said,
			said.contains("zoom 1.5x"))
		await _key(KEY_Z, true)
		var undone: String = str(_steps.page_state().get("look", ""))
		await _key(KEY_Z, true, true)
		var redone: String = str(_steps.page_state().get("look", ""))
		_check("...Ctrl-Z one zoom back (\"%s\"), Ctrl-Shift-Z again (\"%s\")" % [undone, redone],
			undone.contains("zoom 1.25x") and redone.contains("zoom 1.5x"))
		var picture: Image = root.get_texture().get_image()
		if picture != null:
			picture.save_png(_out.path_join("%s_window.png" % name))
	else:
		_check("the Booklet row's Zoom in is on screen", false)
		_shell.change_look("zoom_in", _go(int(picks["zoom"])))
		_shell.change_look("zoom_in", _go(int(picks["zoom"])))
	_shell.change_look("new_page", _go(int(picks["new"])))
	_shell.change_look("alone", _go(int(picks["alone"])))
	_shell.change_look("parts", _go(int(picks["parts"])))
	_shell.change_look("bigger", _go(int(picks["size"])))
	_shell.change_look("per_page", _go(1))
	_shell.change_look("per_page", _go(1))
	var off: String = ""
	for one: Instructions.Step in _steps.steps():
		if one.attaches() and one.callout_step == 0 \
				and not BookletLooks.attached(_world, one, one.authored_in).is_empty():
			_shell.change_look("callout", _go(one.number))
			off = BookletLooks.definition_of(BookletLooks.attached(_world, one, one.authored_in))
			break
	_check("every look set, each its own undo step (%d)" % (_history() - history),
		_history() - history == 11 + (0 if off.is_empty() else 1))
	# And the page by hand, on the page step "new" heads: its picture, parts
	# list and number placed, words and a picture of the designer's on it;
	# 30050-1's booklet with the new parts not outlined.
	history = _history()
	var heads: Instructions.Step = _go(int(picks["new"]))
	var placed: Dictionary = {"picture": [120, 40, 130, 120], "parts": [12, 30, 70],
		"number": [12, 14]}
	for item: String in placed:
		_shell.change_look("place", heads, {"item": item, "at": placed[item]})
	_shell.change_look("text", heads, {"text": "Build the wheels first,\nthen the frame",
		"at": [12, 150, 90, 20], "size": 5.0})
	var picture := Image.create(96, 64, false, Image.FORMAT_RGBA8)
	picture.fill(Color(0.1, 0.45, 0.85, 1.0))
	picture.fill_rect(Rect2i(10, 10, 40, 40), Color(1.0, 0.85, 0.1, 0.0))
	_shell.change_look("image", heads, {"data": Marshalls.raw_to_base64(picture.save_png_to_buffer()),
		"kind": "png", "at": [200, 150, 48, 32]})
	# And an arrow of the designer's, bent, pointing into the picture.
	_shell.change_look("arrow", heads, {"at": [40, 120, 125, 95, 80, 125], "colour": "red",
		"width": 0.9})
	var outlined: bool = name != "30050-1"
	if not outlined:
		_shell.change_look("highlight", heads)
	_check("...and the page by hand, each its own undo step (%d)" % (_history() - history),
		_history() - history == 6 + (0 if outlined else 1))
	# And the callout built on pages of its own: its first step's picture placed.
	var callout_step: Instructions.Step = null
	for one: Instructions.Step in _steps.steps():
		if one.callout_step > 0 and one.authored_step >= 0 and not off.is_empty() \
				and BookletLooks.definition_of(one.authored_in) == off:
			callout_step = one
			break
	if callout_step != null:
		_shell.change_look("place", callout_step, {"item": "picture", "at": [80, 40, 110, 90]})
	var looks: Dictionary = _world.step_looks.duplicate(true)
	var saved: String = _save()
	var timeline: Array = _captions()
	# Opened again from what was saved: the same looks and steps.
	var file: String = _out.path_join("%s_edited.ldr" % name)
	var writing: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	writing.store_string(saved)
	writing.close()
	await _open(file)
	await _timeline()
	_check("saved and opened again: every look as it was set (%d)" % looks.size(),
		_without_lines(_world.step_looks) == _without_lines(looks))
	var now: Array = _captions()
	var differ: String = ""
	for at: int in mini(now.size(), timeline.size()):
		if now[at] != timeline[at]:
			differ = ": first apart at %s, was %s" % [now[at], timeline[at]]
			break
	# A model given the worked-out steps steps every copy of a sub-model as
	# its first, the copy a file writes: reopened, 10016-1's second wheels
	# build as they did before (AuthorSteps._copies_alike).
	_check("...the timeline's steps the same%s (%d, now %d%s)" % [
		", the worked-out steps taken" if adopted else "", timeline.size(), now.size(),
		differ], now == timeline)
	var again: String = _save()
	var drift: Array = _diff(saved, again)
	_check("...and saved again, the same file (%d out, %d in)" % [(drift[0] as Array).size(),
		(drift[1] as Array).size()], again == saved)
	_check("...the file says the page by hand: PLACE, TEXT, IMAGE and its !DATA%s"
		% ("" if outlined else ", HIGHLIGHT OFF"),
		saved.contains("0 !BRICKWORKS PLACE PICTURE 120 40 130 120")
		and saved.contains("0 !BRICKWORKS PLACE PARTS 12 30 70")
		and saved.contains("0 !BRICKWORKS PLACE NUMBER 12 14")
		and saved.contains("0 !BRICKWORKS TEXT 12 150 90 20 5 Build the wheels first,\\nthen the frame")
		and saved.contains("0 !BRICKWORKS IMAGE 200 150 48 32 " + BookletLooks.IMAGE_PREFIX + "1.png")
		and saved.contains("0 !DATA " + BookletLooks.IMAGE_PREFIX + "1.png")
		and saved.contains("0 !BRICKWORKS ARROW RED 0.9 40 120 125 95 80 125")
		and (outlined or saved.contains("0 !BRICKWORKS HIGHLIGHT OFF")))
	_step_player("after the turn, saved and opened again")
	# Laid out without pictures: the page by hand where it was put, and the
	# step alone filling its page.
	var laying := BookletMaker.new()
	laying.library = _library
	_main.add_child(laying)
	var laid: Array[Booklet.Page] = await laying.lay_out_only(_world, _store.scenery, name)
	laying.queue_free()
	var by_number: Dictionary = {}
	for page: Booklet.Page in laid:
		for entry: Booklet.Entry in page.entries:
			if page.kind == "steps":
				by_number[entry.number] = [entry, page]
	var head: Array = by_number.get(int(picks["new"]), [])
	var head_entry: Booklet.Entry = head[0] if not head.is_empty() else null
	_check("...laid out: step %d's picture at %s, parts list at %s, number at %s, %d notes" % [
		int(picks["new"]), _mm(head_entry.rect) if head_entry != null else "?",
		str(head_entry.parts_rect.position) if head_entry != null else "?",
		str(head_entry.number_at) if head_entry != null else "?",
		head_entry.notes.size() if head_entry != null else 0],
		head_entry != null and head_entry.rect.is_equal_approx(Rect2(120, 40, 130, 120))
		and (head_entry.lots.is_empty() or head_entry.parts_rect.position.is_equal_approx(Vector2(12, 30))
			and is_equal_approx(head_entry.parts_width, 70.0))
		and head_entry.number_at.is_equal_approx(Vector2(12, 14)) and head_entry.notes.size() == 2)
	var alone: Array = by_number.get(int(picks["alone"]), [])
	if not alone.is_empty():
		var entry: Booklet.Entry = alone[0]
		var area: Rect2 = Booklet.content()
		var fill: float = maxf(entry.subject.size.x * entry.scale / area.size.x,
			entry.subject.size.y * entry.scale / area.size.y)
		var most: float = Booklet.MOST_SCALE * Booklet.ALONE_MOST * Booklet._grown(entry)
		_check("...step %d alone fills its page: %.0f%% of it across, at %.2f mm an LDU (%.2f the most for a step not alone)"
			% [entry.number, fill * 100.0, entry.scale, Booklet.MOST_SCALE],
			fill > 0.75 or is_equal_approx(entry.scale, most))
	if not _booklets:
		return
	var made: Dictionary = await _booklet("after")
	var pages: Array = made["pages"]
	var document: Booklet.Document = made["document"]
	# The page by hand, as printed: the picture where it was put, the words
	# and the picture on the page, and the new parts outlined or not.
	var drawn_head: Array = (made["entries"] as Dictionary).get(int(picks["new"]), [])
	var html: String = FileAccess.get_file_as_string(_out.path_join("%s_after.html" % name))
	var section: String = ""
	if not drawn_head.is_empty():
		var page_number: int = (drawn_head[1] as Booklet.Page).number
		var from: int = html.find("id=\"page-%d\"" % page_number)
		section = html.substr(from, html.find("</section>", from) - from) if from >= 0 else ""
	# The added picture where it was put, or, where that lies on the model
	# in the step's picture, moved off it and said so.
	var image_moved: bool = not drawn_head.is_empty() and (drawn_head[1] as Booklet.Page).overlaps.any(
		func(one: Dictionary) -> bool: return str(one["item"]) == "image" and bool(one["moved"]))
	_check("the booklet's page %s: step %d's picture at %s, the words and the picture on it%s" % [
		str((drawn_head[1] as Booklet.Page).number) if not drawn_head.is_empty() else "?",
		int(picks["new"]), _mm((drawn_head[0] as Booklet.Entry).rect) if not drawn_head.is_empty() else "?",
		" (moved off the model)" if image_moved else ""],
		not drawn_head.is_empty()
		and (drawn_head[0] as Booklet.Entry).rect.is_equal_approx(Rect2(120, 40, 130, 120))
		and section.contains("--x:120.0;--y:40.0;--w:130.0;--h:120.0")
		and section.contains("Build the wheels first,<br>then the frame")
		and (image_moved or section.contains("--x:200.0;--y:150.0;--w:48.0;--h:32.0"))
		and section.contains("data:image/png;base64,"))
	# The arrow printed on that page, over all, and none in the booklet before
	# any was drawn: a file without arrows prints as it did.
	var before_html: String = FileAccess.get_file_as_string(_out.path_join("%s_before.html" % name))
	_check("...the arrow printed on it (%d drawn on the page), none in the booklet before (%d)" % [
		section.count("class=\"drawn-arrow\""), before_html.count("drawn-arrow")],
		section.count("class=\"drawn-arrow\"") == 1
		and section.contains("d=\"M40.0 120.0 Q77.5 142.5") and before_html.count("drawn-arrow") == 0)
	# The picture placed over the right of the page: the step beside it on
	# its page moved off it, and nothing printed on anything else.
	var said_over := PackedStringArray()
	for page: Booklet.Page in pages:
		if not page.overlaps.is_empty():
			said_over.append("page %d: %s" % [page.number, Booklet.overlaps_said(page)])
	_check("...printed with nothing on anything else (%s); moved off: %s" % [_on_top(pages),
		"; ".join(said_over).left(160) if not said_over.is_empty() else "nothing"],
		_on_top(pages) == "none")
	# A turn sign under the number of every step turned from the one before
	# it, and of no other; the step turned 90° has one.
	var signed: int = 0
	for page: Booklet.Page in document.pages:
		for entry: Booklet.Entry in page.entries:
			signed += int(entry.turned)
	var turn_entry: Array = (made["entries"] as Dictionary).get(int(picks["turn"]), [])
	_check("...a turn sign on each of the %d steps turned from the one before (%d printed), step %d's among them"
		% [signed, html.count("class=\"turn-sign\""), int(picks["turn"])],
		signed == html.count("class=\"turn-sign\"") and not turn_entry.is_empty()
		and (turn_entry[0] as Booklet.Entry).turned)
	var orange_before: int = _orange(before.get("entries", {}))
	var orange_after: int = _orange(made["entries"])
	if outlined:
		_check("...the new parts outlined in orange, before and after (%d and %d pixels)"
			% [orange_before, orange_after], orange_before > 200 and orange_after > 200)
	else:
		_check("...the new parts outlined by default (%d pixels) and not once turned off (%d)"
			% [orange_before, orange_after], orange_before > 200 and orange_after * 5 < orange_before)
	var entries: Dictionary = {}
	for page: Booklet.Page in pages:
		for entry: Booklet.Entry in page.entries:
			if page.kind == "steps":
				entries[entry.number] = [entry, page]
	var new_at: Array = entries.get(int(picks["new"]), [])
	_check("the booklet: step %d heads a new page" % int(picks["new"]),
		not new_at.is_empty() and (new_at[1] as Booklet.Page).entries[0] == new_at[0])
	var alone_at: Array = entries.get(int(picks["alone"]), [])
	var next_at: Array = entries.get(int(picks["alone"]) + 1, [])
	_check("...step %d alone on its page" % int(picks["alone"]),
		not alone_at.is_empty() and (alone_at[1] as Booklet.Page).entries.size() == 1
		and (next_at.is_empty() or next_at[1] != alone_at[1]))
	var most: int = 0
	for page: Booklet.Page in pages:
		if page.kind == "steps":
			most = maxi(most, page.entries.size())
	_check("...no page of more than 2 steps (the most is %d)" % most, most <= 2)
	var parts_at: Array = entries.get(int(picks["parts"]), [])
	_check("...step %d with no parts box" % int(picks["parts"]),
		not parts_at.is_empty() and (parts_at[0] as Booklet.Entry).lots.is_empty()
		and not document.lots.is_empty())
	var turn_at: Array = entries.get(int(picks["turn"]), [])
	var want: Vector3 = Vector3.ZERO
	var turn_step: Instructions.Step = _go(int(picks["turn"]))
	var turned: Dictionary = BookletLooks.turn_at(_world, turn_step.authored_in,
		turn_step.authored_step)
	if not turned.is_empty():
		want = BookletLooks.direction(turned)
	_check("...step %d drawn from its turn (%s, want %s)" % [int(picks["turn"]),
		(turn_at[0] as Booklet.Entry).from if not turn_at.is_empty() else "none", want],
		not turn_at.is_empty() and (turn_at[0] as Booklet.Entry).fixed
		and ((turn_at[0] as Booklet.Entry).from - want).length() < 0.001)
	var zoom_at: Array = entries.get(int(picks["zoom"]), [])
	var zoom_before: Array = (before.get("entries", {}) as Dictionary).get(int(picks["zoom"]), [])
	_check("...step %d drawn larger, zoomed (%.3f to %.3f mm an LDU)" % [int(picks["zoom"]),
		(zoom_before[0] as Booklet.Entry).scale if not zoom_before.is_empty() else 0.0,
		(zoom_at[0] as Booklet.Entry).scale if not zoom_at.is_empty() else 0.0],
		not zoom_at.is_empty() and not zoom_before.is_empty()
		and (zoom_at[0] as Booklet.Entry).scale > (zoom_before[0] as Booklet.Entry).scale * 1.2)
	if not off.is_empty():
		var framed: bool = false
		for page: Booklet.Page in pages:
			if page.kind == "callout" and page.name == off:
				framed = true
		_check("...the %s built on pages of its own" % off, framed)
		if callout_step != null:
			var own_page: String = ""
			for page: Booklet.Page in pages:
				if page.kind == "callout" and page.name == off and own_page.is_empty():
					var from: int = html.find("id=\"page-%d\"" % page.number)
					own_page = html.substr(from, html.find("</section>", from) - from) if from >= 0 else ""
			_check("...its first step's picture printed where it was placed on its own page (%s)"
				% ("at 80, 40" if own_page.contains("--x:80.0;--y:40.0;--w:110.0;--h:90.0") else "not there"),
				own_page.contains("--x:80.0;--y:40.0;--w:110.0;--h:90.0"))
	# Laid out without pictures, as booklet_layout reads it: the same pages.
	var maker := BookletMaker.new()
	maker.library = _library
	_main.add_child(maker)
	var dry: Array[Booklet.Page] = await maker.lay_out_only(_world, _store.scenery, name)
	maker.queue_free()
	_check("...laid out without pictures, the same pages (%s / %s)" % [_pages_of(dry).left(80),
		_pages_of(pages).left(80)], _pages_of(dry) == _pages_of(pages))


## The booklet made as Instructions makes it, written to the out folder
## with its pages as JSON. {pages, document, entries: number -> [entry, page]}.
func _booklet(when: String) -> Dictionary:
	var maker := BookletMaker.new()
	maker.library = _library
	_main.add_child(maker)
	var html: String = await maker.make(_world, _store.scenery, _name)
	var document: Booklet.Document = maker.document
	maker.queue_free()
	var file: String = _out.path_join("%s_%s.html" % [_name, when])
	var writing: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	writing.store_string(html)
	writing.close()
	var pages: Array = []
	var layout: Array = []
	var entries: Dictionary = {}
	for page: Booklet.Page in document.pages:
		if page.kind == "steps" or page.kind == "callout":
			pages.append(page)
		var numbers: Array = []
		for entry: Booklet.Entry in page.entries:
			numbers.append(entry.number)
			if page.kind == "steps":
				entries[entry.number] = [entry, page]
		layout.append({"page": page.number, "kind": page.kind, "steps": numbers})
	var json: FileAccess = FileAccess.open(_out.path_join("%s_%s.json" % [_name, when]),
		FileAccess.WRITE)
	json.store_string(JSON.stringify({"pages": document.pages.size(), "layout": layout}, " "))
	json.close()
	_check("the booklet %s: %d pages, %d steps, written to %s" % [when, document.pages.size(),
		document.steps, file.get_file()], not html.is_empty() and document.pages.size() > 3)
	return {"pages": pages, "document": document, "entries": entries}


# -- reading the file -----------------------------------------------------------


func _captions() -> Array:
	var out: Array = []
	for step: Instructions.Step in _steps.steps():
		out.append("%d %s/%d %d" % [step.number, step.authored_in, step.authored_step,
			step.brick_ids.size()])
	return out


static func _pages_of(pages: Array) -> String:
	var out := PackedStringArray()
	for page: Booklet.Page in pages:
		if page.kind != "steps" and page.kind != "callout":
			continue
		var numbers := PackedStringArray()
		for entry: Booklet.Entry in page.entries:
			numbers.append(str(entry.number))
		out.append("%s:%s" % [page.kind.left(1), ",".join(numbers)])
	return " ".join(out)


static func _without_lines(looks: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for name: String in looks:
		var look: Dictionary = (looks[name] as Dictionary).duplicate()
		look.erase("line")
		out[name] = look
	return out


static func _is_step_line(line: String) -> bool:
	var words: PackedStringArray = line.strip_edges().split(" ", false)
	return words.size() >= 2 and words[0] == "0" \
		and (words[1].to_upper() == "STEP" or words[1].to_upper() == "ROTSTEP")


## The lines of the app's own that any save writes (what it stands on, the
## set it is, its steps said to be the author's): not a change to the file.
static func _only_app_lines(lines: Array) -> bool:
	for line: Variant in lines:
		if not str(line).begins_with("0 !BRICKWORKS "):
			return false
	return true


## Only the parts' lines moved, none rewritten: what went out came back in,
## the same text; the lines that end steps aside.
static func _parts_moved_only(out: Array, put: Array) -> bool:
	var counts: Dictionary = {}
	for line: Variant in out:
		if not _is_step_line(str(line)):
			counts[str(line)] = int(counts.get(str(line), 0)) + 1
	for line: Variant in put:
		if not _is_step_line(str(line)):
			counts[str(line)] = int(counts.get(str(line), 0)) - 1
	for line: String in counts:
		if int(counts[line]) != 0:
			return false
	return true


## Only lines moved: what went out came back in, the same text, with
## [param extra] put in besides; the app's own lines aside.
static func _moved_only(out: Array, put: Array, extra: Array) -> bool:
	var counts: Dictionary = {}
	for line: Variant in out:
		counts[str(line)] = int(counts.get(str(line), 0)) + 1
	for line: Variant in put:
		counts[str(line)] = int(counts.get(str(line), 0)) - 1
	for line: Variant in extra:
		counts[str(line)] = int(counts.get(str(line), 0)) + 1
	for line: String in counts:
		if int(counts[line]) != 0:
			return false
	return true


static func _few(lines: Variant) -> String:
	var shown := PackedStringArray()
	for line: Variant in (lines as Array).slice(0, 3):
		shown.append("\"%s\"" % str(line).strip_edges().left(48))
	if (lines as Array).size() > 3:
		shown.append("and %d more" % ((lines as Array).size() - 3))
	return "[%s]" % ", ".join(shown)


## The lines of [param a] not in [param b] and of [param b] not in [param a],
## by the longest run they share, in order: [taken out, put in].
static func _diff(a: String, b: String) -> Array:
	var x: PackedStringArray = a.replace("\r", "").split("\n")
	var y: PackedStringArray = b.replace("\r", "").split("\n")
	# What both begin and end with is shared: the table is for the middle.
	var head: int = 0
	while head < x.size() and head < y.size() and x[head] == y[head]:
		head += 1
	var tail: int = 0
	while tail < x.size() - head and tail < y.size() - head \
			and x[x.size() - 1 - tail] == y[y.size() - 1 - tail]:
		tail += 1
	var xs: PackedStringArray = x.slice(head, x.size() - tail)
	var ys: PackedStringArray = y.slice(head, y.size() - tail)
	var n: int = xs.size()
	var m: int = ys.size()
	if n * m > 4000000:
		return [Array(xs), Array(ys)]
	var table := PackedInt32Array()
	table.resize((n + 1) * (m + 1))
	for i: int in range(n - 1, -1, -1):
		for j: int in range(m - 1, -1, -1):
			table[i * (m + 1) + j] = table[(i + 1) * (m + 1) + j + 1] + 1 if xs[i] == ys[j] \
				else maxi(table[(i + 1) * (m + 1) + j], table[i * (m + 1) + j + 1])
	var out: Array = []
	var put: Array = []
	var i: int = 0
	var j: int = 0
	while i < n and j < m:
		if xs[i] == ys[j]:
			i += 1
			j += 1
		elif table[(i + 1) * (m + 1) + j] >= table[i * (m + 1) + j + 1]:
			out.append(xs[i])
			i += 1
		else:
			put.append(ys[j])
			j += 1
	while i < n:
		out.append(xs[i])
		i += 1
	while j < m:
		put.append(ys[j])
		j += 1
	return [out, put]
