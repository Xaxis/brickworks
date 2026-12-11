## Pattern's In a grid: a block of copies in one dialog (docs/APP_UX4.md,
## grid; LeoCAD's Array).
##
##   godot --path . --resolution 1400x900 --script src/dev/grid_probe.gd
##   PROBE_SIZE=1280x720 tools/probe.sh grid_probe     the same at 1280 x 720
##
## Pattern made a row, a ring or a path, so a grid of copies was two runs of
## it: a row, then the row selected and copied in a row. LeoCAD's Array makes
## one in one go. Everything here is done through the window, as a person does
## it, from one 2 x 2 brick on the floor:
##
## * a click selects it, Ctrl+Shift+D opens Pattern, a click chooses In a
##   grid, and 4 columns, 3 rows and 2 levels, every 3 studs, 3 studs and 9
##   plates (3 bricks) up, are typed with Tab between them; the dialog says
##   it before anything is put down, and Enter puts it down;
## * 24 bricks, each at its place to the LDU (60 LDU a column and a row, 72 a
##   level, square to the grid), none in another's room; one step to undo,
##   one Ctrl+Z takes all 23 copies back and redo puts them back;
## * a 1 x 4 brick standing where column 3, row 2, level 1 would go: the
##   dialog says that copy has no room and what is in the way, draws it red,
##   and nothing is put down.
## The dialog is inside the window, every field in sight, in English, German,
## French and Spanish.
##
## And the same over MCP, as the owner's own Claude does it, called the way the
## connector and the desktop's MCP port call it (CommandSocket.answer_rpc,
## tools/call): pattern_parts lays the same 4 x 3 x 2 in 1 call, 24 bricks
## each at its place to the LDU, one undo step (the session's undo takes the
## 23 back), the person's selection as it was; the 1 x 4 brick in the way
## refused with its column, row and level and its number, nothing changed;
## and with no spacing given the copies touch, a 2 x 2 brick's own 2 studs
## and 3 plates, answered with a picture. Pictures go to shots/grid/.
##
## And Pattern's other kinds, as APP_UX2 B6 measures them (handbuild_probe's
## until reds18 retired it; re-homed here in reds19), through the frame's tool
## bar and the keys:
## * a fence: the Clone tool, a click on a post holds a copy, a click two
##   studs over puts one down, "11x" reads as the row and Enter makes 12 posts
##   2 studs apart in at most 5 actions, none in another's room, one undo
##   step, redo all 11 back; "/4" puts three between, the gap cut in four; a
##   row through a brick said red, and Enter puts none of it down;
## * a ring: a brick on a turntable, a click and a Shift-click, Ctrl+Shift+D,
##   Round, 16 typed: 16 turntables 22.5° apart, each with its brick, in at
##   most 6 actions, one undo; Edit has Pattern… with its key;
## * along a hose: a tube laid between two Technic bricks, a 1 x 1 brick over
##   its start copied four times two studs apart along it and as far off it.
extends SceneTree

const BRICK := "3003"     ## Brick 2 x 2
const IN_WAY := "3010"    ## Brick 1 x 4
const RED := 4
const BLUE := 1
## The 2 x 2 brick's place: on the floor, on the stud grid.
const AT := Vector3(0, 24, 0)
## Columns, rows and levels; and how far apart, in LDU: 3 studs, 3 studs, 3
## bricks (9 plates).
const COLUMNS := 4
const ROWS := 3
const LEVELS := 2
const APART := Vector3(60, 72, 60)

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _camera: CadCamera
var _library: PartLibrary
var _verbs: EditVerbs
var _shell: Shell
var _socket: CommandSocket
var _next: int = 0
var _tag: String = ""
var _said: String = ""
## The same, as the status line has it: its keys too.
var _said_whole: String = ""
## What the status bar said when the grid was put down.
var _put_down: String = ""
var _autosave: PackedByteArray = PackedByteArray()
var _had_autosave: bool = false


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	ShellPrefs.kept_by_a_check = _own_data_folder()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_had_autosave = FileAccess.file_exists(ModelStore.autosave())
	if _had_autosave:
		_autosave = FileAccess.get_file_as_bytes(ModelStore.autosave())
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_camera = _main.get("_camera")
	_library = _main.get("_library")
	_verbs = _main.get("_verbs")
	_shell = _main.get("_shell")
	# The status line's words as they were said, keys and all: ModelBar.said
	# carries them without the keys (the undo's are the note's own Undo).
	var bar: ModelBar = _main.get("_bar")
	bar.said.connect(func(text: String) -> void:
		_said = text
		_said_whole = (bar.get("_status") as Label).text)
	var size: Vector2i = DisplayServer.window_get_size()
	_tag = "%dx%d" % [size.x, size.y]
	print("  Pattern's grid in a %s window" % _tag)

	if await _a_grid():
		await _one_undo()
		await _in_the_way()
	await _over_mcp()
	await _patterns()
	_put_back_autosave()
	print("")
	print("grid probe: a block of copies in one dialog and in one call, one undo, a copy with no room said where"
		if _failures == 0 else "grid probe: %d FAILED" % _failures)
	quit(1 if _failures else 0)


## One 2 x 2 brick, selected by a click, Pattern opened, In a grid chosen
## and its six numbers typed, put down with Enter. Whether a grid was made.
func _a_grid() -> bool:
	print("")
	print("  a 2 x 2 brick in %d columns, %d rows and %d levels, every 3 studs, 3 studs and 3 bricks up"
		% [COLUMNS, ROWS, LEVELS])
	await _fresh()
	var first: int = _put(BRICK, RED, AT)
	await _look()
	await _shot("before")
	var acts: int = 0
	await _click(_screen(AT + Vector3(0, -4, 0)))
	acts += 1
	_check("a click selects the brick (%s)" % str(_builder.selection.keys()),
		_builder.selection.size() == 1 and _builder.selection.has(first))
	await _key(KEY_D, true, true)
	acts += 1
	var dialog: PatternDialog = _shell.pattern_dialog
	_check("Ctrl+Shift+D opens Pattern", dialog.is_open())
	var controls: Dictionary = dialog.controls_by_name()
	var grid_button: Button = controls.get("pattern_grid")
	_check("Pattern has In a grid beside In a row (%s)" % _kinds(controls),
		grid_button != null and grid_button.is_visible_in_tree()
		and grid_button.text == "In a grid")
	if grid_button == null:
		print("    a person cannot make a grid in one dialog: only %s, so a 4 x 3 x 2 block is a row,"
			% _kinds(controls))
		print("    then that row copied in a row, then that layer copied up: three runs of Pattern")
		await _key(KEY_ESCAPE)
		return false
	# The dialog is drawn in the app's window: its controls' places are the window's.
	await _click(grid_button.get_global_rect().get_center())
	acts += 1
	_check("In a grid is chosen (%s)" % dialog.kind, dialog.kind == "grid")
	var fields: Array = ["pattern_columns", "pattern_columns_every", "pattern_rows",
		"pattern_rows_every", "pattern_levels", "pattern_levels_every"]
	var in_sight: bool = true
	for named: String in fields:
		var field: LineEdit = controls.get(named)
		in_sight = in_sight and field != null and field.is_visible_in_tree()
	_check("...its columns, rows and levels, each with how far apart, in sight", in_sight)
	var window := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var box: Rect2 = _face(dialog)
	_check("...the dialog inside the window (%s in %s)" % [box, window.size],
		box.has_area() and window.encloses(box))
	var columns_field: LineEdit = controls.get("pattern_columns")
	_check("...the columns' field has the keys, its number selected to type over",
		columns_field != null and columns_field.has_focus())
	# Each number typed over the field's, Tab to the next.
	var typed: Array = [str(COLUMNS), "3", str(ROWS), "3", str(LEVELS), "9"]
	for n: int in typed.size():
		if n > 0:
			await _key(KEY_TAB)
			acts += 1
		var field: LineEdit = controls.get(fields[n])
		if field != null and not field.has_focus():
			print("    Tab did not reach %s" % fields[n])
		await _type(str(typed[n]))
		acts += 1
	await _frames(4)
	var state: Dictionary = dialog.page_state()
	print("    said: %s" % state["said"])
	_check("%d in all, %d copies, shown first: %s" % [state["in_all"], state["copies"],
		state["said"]], int(state["in_all"]) == COLUMNS * ROWS * LEVELS
		and int(state["copies"]) == COLUMNS * ROWS * LEVELS - 1
		and str(state["said"]).contains("4 columns 3 studs apart")
		and str(state["said"]).contains("3 rows 3 studs apart")
		and str(state["said"]).contains("2 levels 3 bricks apart")
		and str(state["said"]).contains("each has room") and bool(state["can_put"]))
	await _shot("dialog")
	var depth: int = _builder.history_depth()
	await _key(KEY_ENTER)
	acts += 1
	await _frames(6)
	_check("Enter puts it down and closes Pattern", not dialog.is_open())
	var bricks: Array = _of(BRICK)
	var placed: bool = _at_places(bricks)
	_check("%d bricks, each at its place to the LDU, square to the grid" % bricks.size(),
		bricks.size() == COLUMNS * ROWS * LEVELS and placed)
	_check("...none in another's room", _none_overlap(bricks))
	_check("...in one dialog: %d actions (a click, Ctrl+Shift+D, In a grid, six numbers, five Tabs, Enter)"
		% acts, acts == 15)
	_check("...one step to undo (%d steps more)" % (_builder.history_depth() - depth),
		_builder.history_depth() == depth + 1)
	_check("...the copies selected (%d)" % _builder.selection.size(),
		_builder.selection.size() == COLUMNS * ROWS * LEVELS - 1)
	var status: String = _said_whole
	_put_down = _status()
	_check("the status bar says it and its undo: \"%s\"" % status,
		status.contains("23 copies") and status.contains("takes them all back"))
	_builder.clear_selection()
	await _frames(4)
	await _shot("after")
	return bricks.size() == COLUMNS * ROWS * LEVELS


## One Ctrl+Z takes the 23 copies back; redo puts them back where they were.
func _one_undo() -> void:
	print("")
	print("  one undo")
	await _key(KEY_Z, true)
	await _frames(4)
	_check("one Ctrl+Z takes all 23 copies back (%d bricks)" % _of(BRICK).size(),
		_of(BRICK).size() == 1 and _at(_of(BRICK)[0] as BrickWorld.Brick, Vector3i.ZERO))
	await _key(KEY_Z, true, true)
	await _frames(4)
	_check("...and redo puts them back, each at its place (%d bricks)" % _of(BRICK).size(),
		_of(BRICK).size() == COLUMNS * ROWS * LEVELS and _at_places(_of(BRICK)))


## A 1 x 4 brick where column 3, row 2, level 1 would go: refused, with
## where, and nothing put down.
func _in_the_way() -> void:
	print("")
	print("  a grid that would collide")
	await _fresh()
	var first: int = _put(BRICK, RED, AT)
	var where: Vector3 = AT + Vector3(2 * APART.x, 0, 1 * APART.z)
	_put(IN_WAY, BLUE, where)
	await _look()
	await _click(_screen(AT + Vector3(0, -4, 0)))
	_check("a click selects the 2 x 2 brick", _builder.selection.size() == 1
		and _builder.selection.has(first))
	await _key(KEY_D, true, true)
	var dialog: PatternDialog = _shell.pattern_dialog
	var controls: Dictionary = dialog.controls_by_name()
	_check("Pattern opens on In a grid, the kind last used (%s)" % dialog.kind,
		dialog.is_open() and dialog.kind == "grid")
	var typed: Array = [str(COLUMNS), "3", str(ROWS), "3", str(LEVELS), "9"]
	for n: int in typed.size():
		if n > 0:
			await _key(KEY_TAB)
		await _type(str(typed[n]))
	await _frames(4)
	var state: Dictionary = dialog.page_state()
	var name: String = _name(IN_WAY)
	print("    said: %s" % state["said"])
	_check("the copy in its way is said by its place and what is there: %s" % state["said"],
		str(state["said"]).contains("the copy in column 3, row 2, level 1 has no room")
		and str(state["said"]).contains("%s is in the way" % name))
	_check("...and it cannot be put down", not bool(state["can_put"])
		and (controls.get("pattern_ok") as Button).disabled)
	await _shot("in_the_way")
	var before: int = _world.bricks().size()
	await _key(KEY_ENTER)
	await _frames(4)
	_check("...Enter puts none of it down (%d parts, %d before)" % [_world.bricks().size(), before],
		_world.bricks().size() == before)
	await _words(dialog, [str(state["said"]), _put_down])
	await _key(KEY_ESCAPE)
	await _frames(4)
	_check("Escape closes Pattern, the copies' ghosts gone", not dialog.is_open())


## Pattern's other kinds, each from the keys and the tool bar: a fence of
## posts in a row, the gap cut in four, a row through a brick refused; a ring
## of turntables; copies along a hose.
func _patterns() -> void:
	print("")
	print("  patterns: a fence of posts, a ring on turntables, copies along a hose")
	const POST := "2453b"
	await _fresh()
	_put(POST, RED, Vector3(-210, 120, 10))
	await _frames(3)
	_camera.frame(AABB(Vector3(-240, 0, -80), Vector3(500, 140, 160)), 1.0)
	_camera.look_from(Vector3(0.0, 0.5, 1.0).normalized())
	await create_timer(1.5).timeout
	await _frames(10)
	await _shot("fence_before")
	var acts: int = await _clone_post()
	_check("the tool bar's Clone, then a click on the post, holds a copy (%s)" % _verbs.mode,
		_builder.is_carrying() and _verbs.mode == "clone")
	await _click(_screen(Vector3(-170, 0, 10)))
	acts += 1
	_check("a click two studs over puts it down (%d posts), another in hand" % _of(POST).size(),
		_of(POST).size() == 2 and _builder.is_carrying())
	var depth: int = _builder.history_depth()
	await _type("11x")
	acts += 1
	var meaning: Label = _verbs.typed.find_child("Meaning", true, false) if _verbs.typed != null else null
	_check("“11x” reads as the row: %s" % (meaning.text if meaning != null else "nothing"),
		meaning != null and _verbs.typed.is_open() and meaning.text.contains("11 in the row"))
	await _shot("fence_typed")
	await _key(KEY_ENTER)
	acts += 1
	await _frames(4)
	var posts: Array = _of(POST)
	var xs: Array = posts.map(func(b: BrickWorld.Brick) -> float: return b.transform.origin.x)
	xs.sort()
	var spaced: bool = xs.size() == 12
	for n: int in xs.size():
		spaced = spaced and absf(float(xs[n]) - (-210.0 + 40.0 * n)) < 0.01
	_check("a fence of 12 posts two studs apart (%s)" % str(xs), spaced)
	_check("...in %d actions (bar: 5)" % acts, acts <= 5)
	_check("...none in another's room", _none_overlap(posts))
	_check("...the whole row one step to undo (%d steps since the copy)" % (_builder.history_depth() - depth + 1),
		_builder.history_depth() == depth)
	await _shot("fence_after")
	await _key(KEY_Z, true)
	_check("one Ctrl+Z takes every copy back (%d posts)" % _of(POST).size(), _of(POST).size() == 1)
	await _key(KEY_Z, true, true)
	_check("...and redo puts all 11 back (%d posts)" % _of(POST).size(), _of(POST).size() == 12)
	await _key(KEY_ESCAPE)

	# "/4": the gap between the two cut in four.
	await _fresh()
	_put(POST, RED, Vector3(-210, 120, 10))
	await _frames(3)
	await _clone_post()
	await _click(_screen(Vector3(-90, 0, 10)))
	await _type("/4")
	await _key(KEY_ENTER)
	await _frames(4)
	var between: Array = _of(POST).map(func(b: BrickWorld.Brick) -> float: return b.transform.origin.x)
	between.sort()
	_check("“/4” puts three between, the gap cut in four (%s)" % str(between),
		between.size() == 5 and absf(float(between[1]) + 180.0) < 0.01 and absf(float(between[3]) + 120.0) < 0.01)
	await _key(KEY_ESCAPE)

	# A row through a brick: no room said red, and none of it put down.
	await _fresh()
	_put(POST, RED, Vector3(-210, 120, 10))
	_put("3005", BLUE, Vector3(110, 24, 10))
	await _frames(3)
	await _clone_post()
	await _click(_screen(Vector3(-170, 0, 10)))
	var count: int = _world.bricks().size()
	await _type("11x")
	meaning = _verbs.typed.find_child("Meaning", true, false) if _verbs.typed != null else null
	_check("a row through a brick is said red: %s" % (meaning.text if meaning != null else "nothing"),
		meaning != null and meaning.text.contains("no room"))
	await _key(KEY_ENTER)
	await _frames(4)
	_check("...and Enter puts none of it down (%d parts, %d before)" % [_world.bricks().size(), count],
		_world.bricks().size() == count and _verbs.typed.is_open())
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _ring()
	await _along_a_hose()


## The tool bar's Clone pressed, then a click on the post: what a person
## does to hold a copy of it. The actions it took.
func _clone_post() -> int:
	var frame: Node = _main.get("_frame")
	var clone: Control = (frame.call("controls_by_name") as Dictionary).get("tool_mode_clone") if frame != null else null
	if clone == null or not clone.is_visible_in_tree():
		_check("the tool bar has Clone", false)
		return 0
	await _click(clone.get_global_rect().get_center())
	await _click(_screen(Vector3(-210, 100, 10)))
	return 2


## A ring of 16: a 1 x 2 brick on a 2 x 2 turntable, on a 16 x 16 plate.
func _ring() -> void:
	await _fresh()
	var plate: int = await _drop("91405", 71, Vector3(0, 0, 0), 0)
	var turntable: int = await _drop("3680c02", 0, Vector3(140, 0, 0), 0)
	var wall: int = await _drop("3004", RED, Vector3(150, 0, 0), 1)
	_check("a plate, a turntable on it and a brick on that (%d, %d, %d)" % [plate, turntable, wall],
		plate != 0 and turntable != 0 and wall != 0)
	if plate == 0 or turntable == 0 or wall == 0:
		return
	_camera.frame(AABB(Vector3(-200, 0, -200), Vector3(400, 80, 400)), 1.0)
	_camera.look_from(Vector3(0.45, 0.55, 0.7).normalized())
	await create_timer(1.5).timeout
	await _frames(10)
	await _shot("ring_before")
	var acts: int = 0
	await _click(_screen(_world.get_brick(wall).transform.origin + Vector3(0, -6, 0)))
	acts += 1
	await _click(_screen(_world.get_brick(turntable).transform.origin + Vector3(-10, -4, 10)), true)
	acts += 1
	_check("a click and a Shift-click select the brick and its turntable (%s)" % str(_builder.selection.keys()),
		_builder.selection.has(wall) and _builder.selection.has(turntable) and _builder.selection.size() == 2)
	await _key(KEY_D, true, true)
	acts += 1
	var dialog: PatternDialog = _shell.pattern_dialog
	_check("Ctrl+Shift+D opens Pattern", dialog.is_open())
	var round_button: Button = dialog.controls_by_name().get("pattern_round")
	if round_button == null:
		_check("Pattern has Round", false)
		return
	await _click(round_button.get_global_rect().get_center())
	acts += 1
	_check("Round is chosen (%s): %s" % [dialog.kind, dialog.page_state()["said"]],
		dialog.kind == "round" and str(dialog.page_state()["said"]).contains("stands on"))
	await _type("16")
	acts += 1
	await _frames(4)
	_check("16 in all, shown first: %s" % dialog.page_state()["said"],
		int(dialog.page_state()["in_all"]) == 16 and bool(dialog.page_state()["can_put"]))
	await _shot("ring_dialog")
	var count: int = _world.bricks().size()
	var depth: int = _builder.history_depth()
	await _key(KEY_ENTER)
	acts += 1
	await _frames(4)
	var rings: Array = _of("3680c02")
	var round_ok: bool = rings.size() == 16
	var angles: Array = []
	for brick: BrickWorld.Brick in rings:
		var at: Vector3 = brick.transform.origin
		round_ok = round_ok and absf(Vector2(at.x, at.z).length() - 140.0) < 0.05
		angles.append(snappedf(fposmod(rad_to_deg(atan2(-at.z, at.x)), 360.0), 0.01))
	angles.sort()
	for n: int in angles.size():
		round_ok = round_ok and absf(float(angles[n]) - 22.5 * n) < 0.05
	_check("a ring of 16 turntables, each with its brick, 22.5° apart (%d parts, %s)"
		% [_world.bricks().size(), str(angles)], round_ok and _world.bricks().size() == count + 30)
	_check("...in %d actions (bar: 6)" % acts, acts <= 6)
	_check("...none in another's room", _none_overlap(_of("3680c02") + _of("3004")))
	_check("...one step to undo (%d)" % (_builder.history_depth() - depth), _builder.history_depth() == depth + 1)
	await _shot("ring_after")
	await _key(KEY_Z, true)
	_check("one Ctrl+Z takes the ring back (%d parts)" % _world.bricks().size(), _world.bricks().size() == count)
	# Pattern is building, beside Mirror, on Build since 12-07 (Commands.MENUS).
	var build: MenuButton = _shell.menu("Build")
	var row: int = build.get_popup().get_item_index(_shell.menu_id("pattern")) if build != null else -1
	_check("Build has Pattern… with its key (%s, %s)" % [build.get_popup().get_item_text(row) if row >= 0 else "no row",
		_shell.key_words("pattern")], row >= 0 and build.get_popup().get_item_accelerator(row) != 0
		and not _shell.key_words("pattern").is_empty())


## Along a hose: a tube laid between two Technic bricks, and a 1 x 1 brick
## over its start copied along it, two studs apart.
func _along_a_hose() -> void:
	await _fresh()
	_put("3700", 15, Vector3(-150, 24, 10))
	_put("3700", 15, Vector3(150, 24, 10))
	await _frames(3)
	var holes: Array = []
	for anchor: Flex.Anchor in Flex.anchors_in(_world, _library, "pneumatic_tube"):
		if not holes.any(func(a: Flex.Anchor) -> bool: return a.brick == anchor.brick):
			holes.append(anchor)
	var flex_tool: FlexTool = _main.get("_flex")
	var laid: Flex.Laid = await flex_tool.lay("pneumatic_tube", holes, [], 0) if holes.size() == 2 else null
	var items: Dictionary = Flex.items_in(_world)
	var line := PackedVector3Array()
	for path: String in items:
		var pieces: Array = (items[path]["bricks"] as Array).map(
			func(b: BrickWorld.Brick) -> Dictionary: return {"part": b.part_id, "at": b.transform})
		line = Flex.centreline(str(items[path]["kind"]), pieces, Vector3(-150, 24, 10))
	_check("a tube is laid between them (%d points along it)" % line.size(), laid != null and line.size() >= 2)
	if line.size() < 2:
		return
	var first: int = _put("3005", 14, line[0] + Vector3(0, 40, 0))
	await _frames(3)
	_camera.frame(AABB(Vector3(-200, 0, -120), Vector3(400, 120, 240)), 1.0)
	_camera.look_from(Vector3(0.45, 0.55, 0.7).normalized())
	await create_timer(1.5).timeout
	await _frames(10)
	await _click(_screen(line[0] + Vector3(0, 36, 0)))
	_check("a click selects the 1 x 1 brick over the tube's start (%s)" % str(_builder.selection.keys()),
		_builder.selection.size() == 1 and _builder.selection.has(first))
	await _key(KEY_D, true, true)
	var dialog: PatternDialog = _shell.pattern_dialog
	var hose_button: Button = dialog.controls_by_name().get("pattern_path")
	if hose_button == null or not dialog.is_open():
		_check("Pattern opens with Along a hose", false)
		return
	await _click(hose_button.get_global_rect().get_center())
	await _type("4")
	await _frames(4)
	_check("Along a hose: %s" % dialog.page_state()["said"], dialog.kind == "path"
		and bool(dialog.page_state()["can_put"]))
	await _shot("hose_dialog")
	await _key(KEY_ENTER)
	await _frames(4)
	var along: Array = []
	var off: Array = []
	for brick: BrickWorld.Brick in _of("3005"):
		var nearest: float = INF
		var at: float = 0.0
		var run: float = 0.0
		for n: int in line.size() - 1:
			var span: Vector3 = line[n + 1] - line[n]
			var t: float = clampf((brick.transform.origin - line[n]).dot(span)
				/ maxf(span.length_squared(), 1e-9), 0.0, 1.0)
			var gap: float = (line[n] + span * t).distance_to(brick.transform.origin)
			if gap < nearest:
				nearest = gap
				at = run + span.length() * t
			run += span.length()
		along.append(snappedf(at, 0.1))
		off.append(snappedf(nearest, 0.1))
	along.sort()
	var even: bool = along.size() == 4
	for n: int in range(1, along.size()):
		even = even and absf(float(along[n]) - float(along[n - 1]) - 40.0) < 2.0
	for gap: float in off:
		even = even and absf(gap - 40.0) < 2.0
	_check("...four bricks, two studs apart along the tube and as far off it (%s, %s)" % [str(along), str(off)], even)
	await _shot("hose_after")


## A part dropped from above at [param at] (x and z), turned [param turns]
## quarters, onto whatever is under it, as a click there puts it: its id, or 0.
func _drop(part: String, colour: int, at: Vector3, turns: int) -> int:
	_main.call("_on_part_chosen", part)
	for _n: int in 600:
		if _library.mesh_for(part) != null:
			break
		await process_frame
	_builder.held_color = colour
	_builder.held_rotation = turns
	_builder.update_preview(at + Vector3(0, 2000, 0), Vector3.DOWN)
	var made: int = _builder.place()
	_verbs.set_mode("select")
	_builder.hide_preview()
	await _frames(3)
	return made


## The face of Pattern's dialog in the window (its BwDialog's panel), or an
## empty rect while it is not up.
func _face(dialog: PatternDialog) -> Rect2:
	if dialog.dialog == null:
		return Rect2()
	return (dialog.dialog.get_node(^"%Panel") as Control).get_global_rect()


## Every word the dialog shows, and [param lines] (what it and the status bar
## said), in German, French and Spanish: each translated, none left in English
## but a part's name and a key; and the dialog inside the window in each.
func _words(dialog: PatternDialog, lines: Array) -> void:
	print("")
	print("  in German, French and Spanish")
	var english: Array[String] = []
	# Its dialog's title and answers too, which hold what it holds.
	var shown: Node = dialog.dialog if dialog.dialog != null else dialog
	for node: Node in shown.find_children("*", "", true, false):
		var text: String = str(node.get("text")) if (node is Label or node is Button) else ""
		if not text.is_empty() and text.to_lower() != text.to_upper() and not english.has(text) \
				and (node as CanvasItem).is_visible_in_tree():
			english.append(text)
	for line: Variant in lines:
		if not str(line).is_empty():
			english.append(str(line))
	var allowed: Array[String] = [_name(IN_WAY), "Ctrl-Z", "x", "z"]
	for code: String in ["de", "fr", "es"]:
		Language.apply(code)
		await _frames(6)
		var lacking := PackedStringArray()
		for text: String in english:
			var said: String = Language.says(text)
			var left: Array = Language.left_in_english(text).filter(func(kept: String) -> bool:
				return not allowed.has(kept.strip_edges()))
			if said.is_empty() or not left.is_empty():
				lacking.append("%s%s" % [text, (" (%s)" % ", ".join(left)) if not left.is_empty() else ""])
		_check("%s: every one of the %d translated%s" % [code, english.size(),
			"" if lacking.is_empty() else "; not: " + " | ".join(lacking)], lacking.is_empty())
		print("    %s" % Language.says(str(lines[0])))
		# Opened again as a person in this language opens it, laid out in its
		# words: the counts kept, the spacings the brick's own again.
		dialog.hide()
		await _frames(2)
		dialog.open(_builder.selection.keys())
		await _frames(6)
		var window := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		var box: Rect2 = _face(dialog)
		_check("%s: ...the dialog inside the window (%s)" % [code, box], box.has_area() and window.encloses(box))
		await _shot("in_the_way_" + code)
	Language.apply("en")
	await _frames(4)


## The same grid over MCP, in 1 call; its undo; the collision; the copies
## touching when no spacing is given.
func _over_mcp() -> void:
	print("")
	print("  over MCP, as the owner's Claude calls it")
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	await _frames(2)
	var listed: Dictionary = await _rpc("tools/list", {})
	var tool: Dictionary = {}
	for one: Dictionary in listed.get("tools", []):
		if str(one["name"]) == "pattern_parts":
			tool = one
	_check("tools/list offers pattern_parts, not read-only (%s)" % str(tool.get("annotations", {})),
		not tool.is_empty() and not bool((tool.get("annotations", {}) as Dictionary)
			.get("readOnlyHint", true)))
	if tool.is_empty():
		print("    a session cannot lay a grid in one call: it lays 23 copies a part at a time")
		return
	await _fresh()
	var first: int = _put(BRICK, RED, AT)
	await _look()
	var depth: int = _builder.history_depth()
	var calls: int = 0
	var said: String = _text(await _rpc("tools/call", {"name": "pattern_parts", "arguments": {
		"bricks": [first], "columns": COLUMNS, "rows": ROWS, "levels": LEVELS,
		"column_studs": 3, "row_studs": 3, "level_plates": 9, "picture": false}}))
	calls += 1
	print("    said: %s" % said)
	var bricks: Array = _of(BRICK)
	_check("in %d call: %d bricks, each at its place to the LDU, square to the grid"
		% [calls, bricks.size()], calls == 1 and bricks.size() == COLUMNS * ROWS * LEVELS
		and _at_places(bricks))
	_check("...none in another's room", _none_overlap(bricks))
	_check("...said: 24 in all, 4 columns, 3 rows and 2 levels as asked, one undo step",
		said.contains("24 in all") and said.contains("4 columns 3 studs apart")
		and said.contains("3 rows 3 studs apart")
		and said.contains("2 levels 9 plates (3 bricks) apart") and said.contains("One undo step"))
	_check("...one step to undo (%d more)" % (_builder.history_depth() - depth),
		_builder.history_depth() == depth + 1)
	_check("...the person's selection as it was (%d selected)" % _builder.selection.size(),
		_builder.selection.is_empty())
	await _frames(4)
	await _shot("mcp_after")
	var undone: String = _text(await _rpc("tools/call", {"name": "undo", "arguments": {}}))
	_check("the session's undo, once, takes all 23 copies back (%d bricks): %s"
		% [_of(BRICK).size(), undone.left(90)], _of(BRICK).size() == 1
		and _at(_of(BRICK)[0] as BrickWorld.Brick, Vector3i.ZERO))

	# The 1 x 4 brick where column 3, row 2, level 1 would go.
	var where: Vector3 = AT + Vector3(2 * APART.x, 0, 1 * APART.z)
	var in_way: int = _put(IN_WAY, BLUE, where)
	await _frames(2)
	var before: int = _world.bricks().size()
	depth = _builder.history_depth()
	said = _text(await _rpc("tools/call", {"name": "pattern_parts", "arguments": {
		"bricks": [first], "columns": COLUMNS, "rows": ROWS, "levels": LEVELS,
		"column_studs": 3, "row_studs": 3, "level_plates": 9}}))
	print("    said: %s" % said)
	_check("a grid that would collide is refused with where: %s" % said,
		said.contains("the copy in column 3, row 2, level 1 has no room")
		and said.contains("%s is in the way (#%d)" % [_name(IN_WAY), in_way])
		and said.contains("Nothing changed"))
	_check("...nothing put down (%d parts, %d before), no step to undo (%d more)"
		% [_world.bricks().size(), before, _builder.history_depth() - depth],
		_world.bricks().size() == before and _builder.history_depth() == depth)

	# No spacing given: the brick's own size, so the copies touch.
	await _fresh()
	first = _put(BRICK, RED, AT)
	await _frames(2)
	var answer: Dictionary = await _rpc("tools/call", {"name": "pattern_parts", "arguments": {
		"bricks": [first], "columns": 2, "levels": 2}})
	said = _text(answer)
	var pictured: bool = (answer.get("content", []) as Array).any(func(block: Dictionary) -> bool:
		return str(block.get("type", "")) == "image")
	var origins: Array = _of(BRICK).map(func(b: BrickWorld.Brick) -> Vector3:
		return b.transform.origin - AT)
	var touching: bool = origins.size() == 4
	for want: Vector3 in [Vector3(0, 0, 0), Vector3(40, 0, 0), Vector3(0, 24, 0),
			Vector3(40, 24, 0)]:
		touching = touching and origins.any(func(at: Vector3) -> bool:
			return at.distance_to(want) < 0.01)
	_check("with no spacing given, a 2 x 2 brick's own 2 studs and 3 plates: touching (%s)"
		% str(origins), touching and said.contains("2 columns 2 studs apart")
		and said.contains("2 levels 3 plates (1 brick) apart"))
	_check("...answered with the copies pictured (%s)" % ("a picture" if pictured else "words alone"),
		pictured or DisplayServer.get_name() == "headless")
	_socket.queue_free()


func _rpc(method: String, params: Dictionary) -> Dictionary:
	_next += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _next,
		"method": method, "params": params})
	return (answer as Dictionary).get("result", {}) as Dictionary


static func _text(result: Dictionary) -> String:
	var text: String = ""
	for block: Dictionary in result.get("content", []):
		text += str(block.get("text", ""))
	return text


# -- the model -----------------------------------------------------------------


## Whether [param bricks] are the grid: one at each place, each square.
func _at_places(bricks: Array) -> bool:
	var seen: Dictionary = {}
	for brick: BrickWorld.Brick in bricks:
		var place: Vector3 = (brick.transform.origin - AT) / APART
		var cell := Vector3i(roundi(place.x), roundi(place.y), roundi(place.z))
		if not _at(brick, cell) or seen.has(cell) or cell.x < 0 or cell.x >= COLUMNS \
				or cell.z < 0 or cell.z >= ROWS or cell.y < 0 or cell.y >= LEVELS:
			print("    %s at %s is at no place of the grid" % [brick.part_id, brick.transform.origin])
			return false
		seen[cell] = true
	return seen.size() == COLUMNS * ROWS * LEVELS


## Whether [param brick] is at column x, level y, row z exactly, unturned.
func _at(brick: BrickWorld.Brick, cell: Vector3i) -> bool:
	var want: Vector3 = AT + Vector3(cell) * APART
	return brick.transform.origin.distance_to(want) < 0.01 \
		and brick.transform.basis.is_equal_approx(Basis.IDENTITY)


## Whether every part has room where it stands, by the rule a part put
## down meets: each taken out of the lattice and asked again.
func _none_overlap(bricks: Array) -> bool:
	for brick: BrickWorld.Brick in bricks:
		_builder.lattice.release(brick.id)
		var fits: bool = _builder.room_for(brick.part_id, brick.transform, false)
		_builder.register(brick.id, brick.part_id, brick.transform)
		if not fits:
			print("    %s at %s has no room" % [brick.part_id, brick.transform.origin])
			return false
	return true


func _of(part: String) -> Array:
	return _world.bricks().filter(func(b: BrickWorld.Brick) -> bool: return b.part_id == part)


## A part's name as the app says it to a person (PartWords: "Brick 1×4").
func _name(part: String) -> String:
	return PartWords.english((_library.parts[part] as PartLibrary.PartInfo).name)


func _kinds(controls: Dictionary) -> String:
	var out := PackedStringArray()
	for named: String in controls:
		if controls[named] is Button and named != "pattern_ok":
			out.append((controls[named] as Button).text)
	return ", ".join(out)


## What the bar last said as news (ModelBar.said), its keys left out.
func _status() -> String:
	return _said


func _put(part: String, colour: int, at: Vector3) -> int:
	var where := Transform3D(Basis.IDENTITY, at)
	var id: int = _world.add_brick(part, colour, where)
	_builder.register(id, part, where)
	return id


## An empty model, the Select tool, nothing in hand, no history.
func _fresh() -> void:
	await _key(KEY_ESCAPE)
	_main.call("clear_model")
	await _frames(6)
	_builder.forget_history()
	_builder.clear_selection()
	if _verbs.mode != "select":
		_verbs.set_mode("select")
	await _frames(4)


func _look() -> void:
	_camera.frame(AABB(Vector3(-40, 0, -40), Vector3(280, 170, 220)), 1.0)
	_camera.look_from(Vector3(0.45, 0.55, 0.7).normalized())
	await create_timer(1.5).timeout
	await _frames(10)


# -- a person's hands ----------------------------------------------------------


func _screen(point: Vector3) -> Vector2:
	return _camera.unproject_position(point)


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _click(at: Vector2, shift: bool = false) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _as_event(at)
	motion.global_position = motion.position
	motion.shift_pressed = shift
	Input.parse_input_event(motion)
	await _frames(3)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.shift_pressed = shift
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(2 if down else 4)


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
	await _frames(3)


func _type(text: String) -> void:
	for n: int in text.length():
		var c: String = text[n]
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = OS.find_keycode_from_string(c.to_upper())
			event.unicode = c.unicode_at(0)
			event.pressed = down
			Input.parse_input_event(event)
			await process_frame
	await _frames(3)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(10)
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path("res://shots/grid/%s_%s.png" % [name, _tag])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


## Whether user:// is this run's own (probe.sh's XDG_DATA_HOME), never the
## person's.
func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _put_back_autosave() -> void:
	if _had_autosave:
		var file: FileAccess = FileAccess.open(ModelStore.autosave(), FileAccess.WRITE)
		if file != null:
			file.store_buffer(_autosave)
			file.close()
	elif FileAccess.file_exists(ModelStore.autosave()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ModelStore.autosave()))
