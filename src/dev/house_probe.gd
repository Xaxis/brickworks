## The Wall and Roof tools (wallroof, 12-10: HouseTool, HouseKit), by the
## mouse as a person uses them: a 16 x 12 two-storey house with a door, four
## windows and a roof, in nine actions.
##
##   godot --path . --resolution 1280x800 --script src/dev/house_probe.gd [-- --house-file=FILE] [--pictures=DIR] [--light]
##   godot --headless --path . --script src/dev/house_probe.gd -- --by-tool
##
## In a window the mouse's events go through the window as a person's do;
## headless (--by-tool, the suite's), where no press reaches the studio
## (godot-probe-traps), each goes to the tool's input as Main hands it on.
##
## It asks:
## - the Wall tool is a command of the registry, on the tool bar and its key
##   (Shift-W), and its panel shows in the tools' column;
## - a Shift-drag across the plate lays a room 16 x 12 studs, two storeys
##   (11 bricks) high, in a running bond: no two courses' joints line up over
##   more than a few places, its corners woven (each corner cell taken by one
##   wall on a course and the other on the next), on a stone plinth, in a
##   timber frame; one step to undo;
## - a click low on the front wall sets a door in that bay, and a click higher
##   a window, two on each storey: each one step to undo, each with its lintel;
##   a click higher up on the door puts a window over it in its bay, the door
##   kept (uxaudit10 #5);
## - the Roof tool's click on the wall lays a pantile roof over it, an
##   overhang a stud past the walls on every side, a ridge, gables: one step;
## - Undo takes the roof off whole, Redo puts it back; a steeper pitch chosen
##   in the panel lays it again;
## - a drag through the house is refused, saying what is in the way;
## - on a cleared model, a first 8 x 6 room is one storey (7 bricks), not 11,
##   the line after it says windows and a door, and its door fits (uxaudit9 #5);
##   a click higher up on that door keeps it, saying why no window goes over
##   it (the wall needs 11 bricks) and how to take it out, and a click low on
##   it takes it out, said so (uxaudit10 #5: the window click took the door out);
## - the house Tested passes (stands at every step, real colours, every part
##   held, none in another): the share's own check;
## - --house-file= saves it, for roof_audit --gate; --pictures= keeps the
##   window after each action (a windowed run).
extends SceneTree

const CHAT := "probe-house"
const WATCHDOG := 1500.0
var _main: Node
var _socket: CommandSocket
var _world: BrickWorld
var _builder: Builder
var _house: HouseTool
var _camera: CadCamera
var _shell: Shell
var _next: int = 0
var _fails: int = 0
var _actions: int = 0
var _pictures: String = ""
var _shot: int = 0
var _began: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("house_probe: not finished in %d s" % int(WATCHDOG))
		quit(1))
	var light: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
			DirAccess.make_dir_recursive_absolute(_pictures)
		elif arg == "--light":
			light = true
	SaveTo.native = false
	Account.where = "user://probe_house_session.json"
	Account._clear()
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")) and _main.get("_shell") != null and _main.get("_bar") != null:
			break
	for _n: int in 30:
		await process_frame
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	if light:
		BwTheme.set_dark(self, false)
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_house = _main.get("_house")
	_camera = _main.get("_camera")
	_shell = _main.get("_shell")
	(_main.get("_store") as ModelStore).keeps = false
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	var account: Account = _main.get("_account")
	while account.state == Account.State.CHECKING:
		await account.changed
	await process_frame
	await _say("clear_model", {})
	await _frames(10)
	_ok(_house != null, "the app has the Wall and Roof tools", "")
	if _house == null:
		_end()
		return

	print("\n1. the Wall tool: a command, on the tool bar, its key")
	var wall: Variant = _shell.command("mode_wall")
	var roof: Variant = _shell.command("mode_roof")
	_ok(wall != null and roof != null, "mode_wall and mode_roof are commands of the registry", "")
	_ok(Keymap.key_of("mode_wall") == KEY_MASK_SHIFT | KEY_W, "Wall's key is Shift-W (%s)"
		% Keymap.listed("mode_wall"), "")
	var button: Control = _main.find_child("tool_mode_wall", true, false) as Control
	_ok(button != null and button.is_visible_in_tree(), "the tool bar has Wall", "")
	_began = Time.get_ticks_msec()
	await _press_tool("mode_wall")
	var verbs: EditVerbs = _main.get("_verbs")
	_ok(verbs.mode == "wall" and _house.active(), "Wall is on (mode %s)" % verbs.mode, "")
	# In sight, not only made visible: the panel stood visible inside a column
	# never shown at a desk, and this check passed (uxaudit8 #2).
	await _frames(10)
	_ok(_house.panel.is_visible_in_tree() and _named_in_sight(["wall_look_brick", "wall_height", "house_told"]),
		"its panel is in sight: the looks, the height and how to draw (%s)" % _named_shown(), "")
	_ok(verbs.hint_phrase().begins_with("Wall: "), "the status line says what Wall does (\"%s\")"
		% verbs.hint_phrase(), "")
	await _picture("1_wall_tool")

	print("\n2. a Shift-drag lays a room 16 x 12, two storeys")
	var depth: int = _builder.history_depth()
	var count: int = _world.brick_count()
	await _drag(Vector2i(-8, -6), Vector2i(7, 5), true)
	await _settle()
	var record: Dictionary = _newest("wall")
	_ok(not record.is_empty() and HouseKit.closed(record["path"]),
		"a room was laid: %s (%s)" % [str(record.get("path", [])), _house.refused], _house.refused)
	if record.is_empty():
		_end()
		return
	var box: Array = HouseTool._bounds(record["path"])
	var size: Vector2i = (box[1] as Vector2i) - (box[0] as Vector2i) + Vector2i.ONE
	_ok(size == Vector2i(16, 12), "16 x 12 studs (%d x %d)" % [size.x, size.y], "")
	_ok(int(record["courses"]) == HouseKit.TWO_STOREYS, "11 bricks high", "")
	_ok(_builder.history_depth() == depth + 1, "one step to undo (%d to %d)" % [depth,
		_builder.history_depth()], "")
	var laid_walls: int = _world.brick_count() - count
	print("     %d parts" % laid_walls)
	# Brick by default, in the colour in hand (the lead, 12-10).
	var held: int = _builder.held_color
	var in_hand: int = 0
	for id: int in record["ids"]:
		var b: BrickWorld.Brick = _world.get_brick(id)
		if b != null and b.color_code == held and b.part_id in HouseKit.BRICKS.values():
			in_hand += 1
	_ok(str(record["look"]) == "brick" and in_hand >= 50,
		"brick by default, in the colour in hand (%d bricks in %d, style %s)" % [in_hand, held, record["look"]], "")
	_check_bond(record)
	await _picture("2_room")

	print("\n3. a door and four windows, by clicks on the front wall")
	var front: int = _front_leg(record)
	var bays: Array = HouseKit.posts(int((HouseKit.legs_of(record["path"])[front] as Array)[3]))
	print("     front leg %d, posts at %s" % [front, str(bays)])
	var middles: Array = []
	for i: int in bays.size() - 1:
		middles.append((int(bays[i]) + int(bays[i + 1])) / 2)
	var asks: Array = [[middles[1], 1, "door"], [middles[0], 4, "window"], [middles[2], 4, "window"],
		[middles[0], 8, "window"], [middles[2], 8, "window"]]
	for ask: Array in asks:
		depth = _builder.history_depth()
		var before: int = (_newest("wall").get("openings", []) as Array).size()
		await _click_wall(_newest("wall"), front, int(ask[0]), int(ask[1]))
		await _settle()
		var now: Dictionary = _newest("wall")
		var openings: Array = now.get("openings", [])
		_ok(openings.size() == before + 1 and str((openings[openings.size() - 1] as Dictionary)["kind"]) == ask[2],
			"a %s at stud %d, course %d (%d openings; %s)" % [ask[2], ask[0], ask[1], openings.size(), _house.refused],
			_house.refused)
		_ok(_builder.history_depth() == depth + 1, "  one step to undo", "")
		await _picture("3_%s_%d_%d" % [ask[2], ask[0], ask[1]])
	# A window asked for on the door (a click on it higher up, as the panel
	# says for a window): one over it in its bay, the door kept, not the door
	# out (uxaudit10 #5). Undone after, and not counted among the house's acts.
	var acts: int = _actions
	var had: Array = (_newest("wall").get("openings", []) as Array).duplicate(true)
	await _click_wall(_newest("wall"), front, int(middles[1]), 4)
	await _settle()
	var with_over: Array = _newest("wall").get("openings", [])
	var doors: Array = with_over.filter(func(o: Dictionary) -> bool: return str(o["kind"]) == "door")
	var over_door: Array = []
	for o: Dictionary in with_over:
		if str(o["kind"]) == "window" and not doors.is_empty() and int(o["leg"]) == int(doors[0]["leg"]) \
				and int(o["at"]) == int(doors[0]["at"]) and int(o["base"]) > int(doors[0]["base"]) + HouseKit.DOOR_TALL:
			over_door.append(o)
	_ok(doors.size() == 1 and over_door.size() == 1 and with_over.size() == had.size() + 1,
		"a click on the door higher up: a window over it in its bay, the door kept (%d openings, %d doors; %s)"
		% [with_over.size(), doors.size(), _house.refused], _house.refused)
	await _picture("3_window_over_door")
	if with_over.size() != had.size():
		await _shell_run("undo")
		await _settle()
	_actions = acts
	var walls: Dictionary = _newest("wall")
	var lintels: int = 0
	var frames: int = 0
	for id: int in walls["ids"]:
		var b: BrickWorld.Brick = _world.get_brick(id)
		if b != null and b.part_id in ["60594", "60596"]:
			frames += 1
		# A brick wall's lintels are white over it (a white wall's dark tan).
		if b != null and b.part_id in ["3009", "3010"] and b.color_code == HouseKit.WHITE:
			lintels += 1
	_ok(frames == 5, "five frames stand in the wall (%d)" % frames, "")
	_ok(lintels >= 5, "a lintel over each (%d white 1 x 6s and 1 x 4s)" % lintels, "")

	print("\n4. the Roof tool's click on the wall lays a roof")
	await _press_tool("mode_roof")
	_ok(verbs.mode == "roof", "Roof is on", "")
	await _frames(10)
	_ok(_house.panel.is_visible_in_tree() and _named_in_sight(["roof_look_pantile", "roof_pitch_2"])
		and not _named_in_sight(["wall_height"]),
		"its panel is in sight: the tiles and the pitch (%s)" % _named_shown(), "")
	_ok(verbs.hint_phrase().begins_with("Roof: "), "the status line says what Roof does (\"%s\")"
		% verbs.hint_phrase(), "")
	depth = _builder.history_depth()
	count = _world.brick_count()
	await _click_wall(_newest("wall"), front, int(middles[1]), 10)
	await _settle()
	var roofed: Dictionary = _newest("roof")
	_ok(not roofed.is_empty(), "a roof was laid (%s)" % _house.refused, _house.refused)
	_ok(_builder.history_depth() == depth + 1, "one step to undo", "")
	var roof_parts: int = _world.brick_count() - count
	print("     %d parts" % roof_parts)
	_check_roof(roofed, walls)
	await _picture("4_roof")
	var elapsed: float = (Time.get_ticks_msec() - _began) / 1000.0
	print("     the house in %d actions, %.1f s" % [_actions, elapsed])
	_ok(_actions <= 10, "a 16 x 12 two-storey house with a door, 4 windows and a roof in %d actions" % _actions, "")

	print("\n5. Undo and Redo, and the roof laid again steeper")
	var with_roof: int = _world.brick_count()
	await _shell_run("undo")
	_ok(_world.brick_count() == with_roof - roof_parts and _newest("roof").is_empty(),
		"Undo takes the roof off whole (%d to %d)" % [with_roof, _world.brick_count()], "")
	await _shell_run("redo")
	_ok(_world.brick_count() == with_roof and not _newest("roof").is_empty(),
		"Redo puts it back (%d)" % _world.brick_count(), "")
	var top_before: float = _top_of(_newest("roof")["ids"])
	depth = _builder.history_depth()
	await _house.choose_rise(3)
	await _settle()
	_ok(_builder.history_depth() == depth + 1 and int(_newest("roof")["rise"]) == 3,
		"Steep lays the roof again: one step", "")
	var top_after: float = _top_of(_newest("roof")["ids"])
	_ok(top_after > top_before + 20.0, "its ridge rises (%.0f to %.0f LDU)" % [top_before, top_after], "")
	await _picture("5_steep")
	await _house.choose_rise(2)
	await _settle()
	await _tested("the brick house under its pantiles")
	_save("--pantile-file=")

	print("\n5b. the hinged slate and thatch, laid again from the panel")
	for named: String in ["slate", "thatch"]:
		depth = _builder.history_depth()
		await _house.choose_roof(named)
		await _settle()
		var hinged: Dictionary = _newest("roof")
		_ok(not hinged.is_empty() and str(hinged["look"]) == named and _builder.history_depth() == depth + 1,
			"%s lays the roof again: one step (%s)" % [named, _house.refused], _house.refused)
		if not hinged.is_empty():
			_check_hinged(hinged, walls)
		await _picture("5_%s" % named)
		if named == "slate":
			_save("--slate-file=")
	# The brick house under slate again, for the pictures and the docs.
	await _house.choose_roof("slate")
	await _settle()

	print("\n5c. a timber-framed room beside it, roofed in slate, then thatch")
	await _press_tool("mode_wall")
	_house.choose_look("timber")
	_ok(ShellPrefs.value(HouseTool.KEPT_STYLE) == "timber", "the style chosen is kept for the next wall", "")
	# In front of the house, nearer the eye, so the plate there is in sight;
	# four studs clear of it, room for both roofs' eaves. An L, then a drag
	# from its end (on the wall standing there) carries it round and closes it.
	await _drag_through([Vector2i(-6, 10), Vector2i(1, 10), Vector2i(1, 17)], false)
	await _settle()
	var ell: Dictionary = _newest("wall")
	_ok(not ell.is_empty() and not HouseKit.closed(ell["path"]) and (ell["path"] as Array).size() == 3,
		"an L by one drag round a corner (%s)" % _house.refused, _house.refused)
	await _drag_through([Vector2i(1, 17), Vector2i(-6, 17), Vector2i(-6, 10)], false)
	await _settle()
	var timbered: Dictionary = _newest("wall")
	_ok(str(timbered.get("look", "")) == "timber" and HouseKit.closed(timbered.get("path", [])),
		"a drag from the L's end carries it round: a timber-framed room 8 x 8 (%s)" % _house.refused,
		_house.refused)
	if not timbered.is_empty():
		_check_bond(timbered)
		await _press_tool("mode_roof")
		await _click_wall(timbered, _front_leg(timbered), 3, 10)
		await _settle()
		var over: Dictionary = _newest("roof")
		_ok(not over.is_empty() and over["low"] == HouseTool._bounds(timbered["path"])[0],
			"a %s roof over it (%s)" % [str(over.get("look", "")), _house.refused], _house.refused)
		await _house.choose_roof("thatch")
		await _settle()
		over = _newest("roof")
		_ok(not over.is_empty() and str(over["look"]) == "thatch"
			and over["low"] == HouseTool._bounds(timbered["path"])[0],
			"Thatch lays the roof just laid again, not the other house's", "")
		if not over.is_empty():
			_check_hinged(over, timbered)
	await _picture("5_timber_room")

	print("\n5d. a roof that would run into its neighbour's is refused")
	await _press_tool("mode_wall")
	var before: int = _world.brick_count()
	# Two studs right of the timber room: its gable overhang and this one's
	# would both fill the column between. Laid as the docs' pictures lay one
	# (the timber room hides those cells from the eye).
	await _house.draw_room(3, 10, 8, 15)
	await _settle()
	var beside: Dictionary = _newest("wall")
	_ok(not beside.is_empty() and HouseTool._bounds(beside["path"])[0] == Vector2i(3, 10),
		"a room beside it (%s)" % _house.refused, _house.refused)
	if not beside.is_empty() and HouseTool._bounds(beside["path"])[0] == Vector2i(3, 10):
		await _press_tool("mode_roof")
		var walled: int = _world.brick_count()
		await _house.roof_room()
		await _settle()
		_ok(_world.brick_count() == walled and _house.refused.contains("in the way"),
			"its roof refused: %s" % _house.refused, "")
		await _shell_run("undo")
		await _settle()
		_ok(_world.brick_count() == before, "Undo takes the room away again", "")

	print("\n6. a wall through the house is refused")
	await _press_tool("mode_wall")
	count = _world.brick_count()
	await _drag(Vector2i(-12, 0), Vector2i(10, 0), false)
	await _settle()
	_ok(_world.brick_count() == count and _house.refused.contains("in the way"),
		"refused: %s" % _house.refused, "")

	print("\n7. Tested: the share's own check")
	await _tested("both houses, thatched")
	_save("--house-file=")
	await _shell_run("fit_model")
	await _frames(30)
	await _picture("6_fit")
	await _shell_run("theme_light")
	await _frames(20)
	await _picture("7_light")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--render=") and _real():
			await _product(arg.trim_prefix("--render="))
	await _first_room()
	_end()


## A stranger's first room on a cleared model (uxaudit9 #5: every first room
## came up 11 bricks high, an 8 x 6 a tower in a hat): as high as its
## footprint has it, a storey for 8 x 6 and two for 16 x 12, holding the door
## and the window the line after it offers, which it says.
func _first_room() -> void:
	print("\n8. a first room on a cleared model is as high as its footprint has it")
	_ok(HouseKit.courses_for(Vector2i(0, 0), Vector2i(7, 5)) == HouseKit.ONE_STOREY
		and HouseKit.courses_for(Vector2i(-8, -6), Vector2i(7, 5)) == HouseKit.TWO_STOREYS,
		"8 x 6 is %d bricks, 16 x 12 is %d" % [HouseKit.courses_for(Vector2i(0, 0), Vector2i(7, 5)),
			HouseKit.courses_for(Vector2i(-8, -6), Vector2i(7, 5))], "")
	_main.call("clear_model")
	await _settle()
	await _press_tool("mode_wall")
	await _house.draw_room(-4, -3, 3, 2)
	await _settle()
	var room: Dictionary = _newest("wall")
	var high: int = int(room.get("courses", 0))
	_ok(not room.is_empty() and high == HouseKit.ONE_STOREY and high <= 6 + 1,
		"an 8 x 6 room is %d bricks high, one storey (%s)" % [high, _house.refused], _house.refused)
	var state: Dictionary = _house.page_state()
	_ok(str(state.get("said", "")).contains("window") and str(state.get("said", "")).contains("door")
		and str(state.get("told", "")).contains("window"),
		"the line after it says the next act: \"%s\"" % state.get("said", ""), str(state))
	_ok(_house.courses == high, "the panel's height is the room's now (%d)" % _house.courses, "")
	await _picture("8_first_room")
	if room.is_empty():
		return
	# The next act it offers, done: a door low on its front, the tallest it
	# offers; and a window on the storey fits its height as well.
	var openings: int = (room["openings"] as Array).size()
	await _house.open_at(0, 1)
	await _settle()
	var after: Dictionary = _newest("wall")
	_ok((after.get("openings", []) as Array).size() == openings + 1,
		"its door fits it (%d openings; %s)" % [(after.get("openings", []) as Array).size(), _house.refused],
		_house.refused)
	var why: Array = []
	_ok(not HouseKit.opening_near(room["path"], "brick", high, 0, 3, 4, "window", why).is_empty(),
		"a window on its storey fits it (%s)" % str(why), str(why))
	# The window the line offers, asked for by a click higher up on the door
	# that fills the bay (uxaudit10 #5: it took the door out, said "Took out a
	# door"): the door kept, and why no window, with the way to take it out.
	var doors: Array = (after.get("openings", []) as Array).filter(func(o: Dictionary) -> bool:
		return str(o["kind"]) == "door")
	if doors.is_empty():
		return
	var door: Dictionary = doors[0]
	var count: int = (after.get("openings", []) as Array).size()
	await _click_wall(after, int(door["leg"]), int(door["at"]) + 1, 4)
	await _settle()
	var kept: Array = _newest("wall").get("openings", [])
	_ok(kept.size() == count and kept.any(func(o: Dictionary) -> bool: return str(o["kind"]) == "door")
		and _house.refused.contains("over the door") and _house.refused.contains("11"),
		"a click higher up on its door keeps the door, saying why no window (\"%s\"; %d openings)"
		% [_house.refused, kept.size()], _house.refused)
	await _picture("8_window_on_door")
	await _click_wall(_newest("wall"), int(door["leg"]), int(door["at"]) + 1, 1)
	await _settle()
	var said: String = str(_house.page_state().get("said", ""))
	_ok((_newest("wall").get("openings", []) as Array).size() == count - 1 and said.begins_with("Took out a door"),
		"a click low on it takes it out, said so (\"%s\")" % said, _house.refused)


## Tested, the share's own check, on all the model: stands at every step,
## every step reached, real colours, every part held.
func _tested(what: String) -> void:
	var store: ModelStore = _main.get("_store")
	var library: PartLibrary = _main.get("_library")
	var steps: Array[Instructions.Step] = Instructions.plan(_world, library, store.scenery.duplicate(), {}, true)
	var found: Dictionary = await Tested.check(_world, _builder.lattice, library, steps, store.scenery,
		Working.Job.new())
	print("     " + Tested.words(found))
	_ok(Tested.passed(found), "Tested passes, %s (%s failed)" % [what, ", ".join(Tested.failed(found))],
		JSON.stringify(found.get("tests", {})))


## The model saved where the argument starting [param flag] says, if given.
func _save(flag: String) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(flag):
			var path: String = arg.trim_prefix(flag)
			_ok(bool(_main.call("save_model", path)), "saved to %s" % path, "")


## A hinged roof (lib2.hinged_roof): its halves tipped on tilting hinges, a
## pair a hinge, over the walls with a stud of overhang past the gables, its
## ridge above the walls, the gables framed under it.
func _check_hinged(roofed: Dictionary, walls: Dictionary) -> void:
	var bases: int = 0
	var tops: int = 0
	var tipped: int = 0
	var rafters: int = 0
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var along_x: bool = true
	for id: int in roofed["ids"]:
		var b: BrickWorld.Brick = _world.get_brick(id)
		if b == null:
			continue
		if b.part_id == "3937":
			bases += 1
		elif b.part_id == "3938":
			tops += 1
		if not BrickLattice.is_square_to_grid(b.transform.basis):
			tipped += 1
			var box: AABB = _box(b)
			lo = lo.min(box.position)
			hi = hi.max(box.end)
		if b.part_id == "3024" and b.color_code == HouseKit.DARK_BROWN:
			rafters += 1
	_ok(bases >= 4 and bases == tops, "%s: its halves on tilting hinges (%d bases, %d tops)"
		% [roofed["look"], bases, tops], "")
	_ok(tipped > 100, "  its panels tipped to the pitch (%d parts)" % tipped, "")
	var wall_box: Array = HouseTool._bounds(walls["path"])
	var wlo: Vector2i = wall_box[0]
	var whi: Vector2i = wall_box[1]
	var w: int = whi.x - wlo.x + 1
	var d: int = whi.y - wlo.y + 1
	if w >= d:
		_ok(lo.x <= (wlo.x - 1) * 20.0 + 0.5 and hi.x >= (whi.x + 2) * 20.0 - 0.5,
			"  a stud past each gable (x %.0f..%.0f)" % [lo.x, hi.x], "")
	else:
		_ok(lo.z <= (wlo.y - 1) * 20.0 + 0.5 and hi.z >= (whi.y + 2) * 20.0 - 0.5,
			"  a stud past each gable (z %.0f..%.0f)" % [lo.z, hi.z], "")
	var top: float = (int(walls["base"]) + HouseKit.COURSE * int(walls["courses"])) * HouseKit.PLATE
	_ok(hi.y > top + 60.0, "  its ridge %.0f LDU over the walls" % (hi.y - top), "")
	_ok(rafters >= 6, "  the gables framed: a dark rafter up each (%d)" % rafters, "")


## The house in Render's Product look, the hero view on the gradient, at
## 1600 x 1000 (product_render_probe's StudioRender), saved to [param path].
func _product(path: String) -> void:
	var render := StudioRender.new()
	render.library = _main.get("_library")
	render.scenery = (_main.get("_store") as ModelStore).scenery
	render.eye = _camera
	render.look = (_main.get_node("WorldEnvironment") as WorldEnvironment).environment
	for light_name: String in ["Sun", "Fill", "Rim"]:
		render.rig_lights.append(_main.get_node(light_name) as DirectionalLight3D)
	root.add_child(render)
	var settings := RenderSettings.new()
	settings.quality = RenderSettings.Quality.BEST
	settings.samples = RenderSettings.best_samples()
	settings.size = Vector2i(1600, 1000)
	settings.view = "hero"
	settings.look = "product"
	settings.use_backdrop("gradient")
	var image: Image = await render.render(_world, settings)
	_ok(image != null and not image.is_empty() and image.save_png(path) == OK,
		"the Product render saved to %s" % path, "")
	render.queue_free()


func _end() -> void:
	print("\n%s: %d failure%s" % ["PASS" if _fails == 0 else "FAIL", _fails, "" if _fails == 1 else "s"])
	quit(0 if _fails == 0 else 1)


# -- what it checks -------------------------------------------------------------------


## The wall's courses: joints off the course below's, corners woven.
func _check_bond(record: Dictionary) -> void:
	var cells: Dictionary = {}        ## Vector3i(x, course, z) -> brick id
	var base: int = record["base"]
	var plinth: int = 0
	var timber: int = 0
	for id: int in record["ids"]:
		var b: BrickWorld.Brick = _world.get_brick(id)
		if b == null:
			continue
		if b.part_id in ["98283", "15533"]:
			plinth += 1
		if b.color_code == HouseKit.DARK_BROWN:
			timber += 1
		var box: AABB = _box(b)
		var course: int = floori((box.position.y / HouseKit.PLATE - base) / HouseKit.COURSE + 0.01)
		for x: int in range(roundi(box.position.x / 20.0), roundi(box.end.x / 20.0)):
			for z: int in range(roundi(box.position.z / 20.0), roundi(box.end.z / 20.0)):
				cells[Vector3i(x, course, z)] = id
	_ok(plinth >= 10, "a plinth of embossed stone (%d)" % plinth, "")
	if str(record["look"]) == "timber":
		# posts at the corners and between bays, sill, rail and head beams: more
		# dark parts than the room has studs of wall
		var span: Array = HouseTool._bounds(record["path"])
		var round_studs: int = 2 * ((span[1] - span[0]).x + (span[1] - span[0]).y)
		_ok(timber >= round_studs, "a timber frame: posts and beams (%d dark brown, %d studs round)"
			% [timber, round_studs], "")
	# Corners: each corner cell's brick runs one way on a course and the other
	# way on the next.
	var box: Array = HouseTool._bounds(record["path"])
	var lo: Vector2i = box[0]
	var hi: Vector2i = box[1]
	var woven: int = 0
	var looked: int = 0
	# The plinth's two courses and the sill beam over it: above, a timber
	# frame's corner is its post, tied by the beams.
	for corner: Vector2i in [lo, Vector2i(hi.x, lo.y), hi, Vector2i(lo.x, hi.y)]:
		for k: int in [0, 1]:
			var a: BrickWorld.Brick = _world.get_brick(int(cells.get(Vector3i(corner.x, k, corner.y), 0)))
			var b: BrickWorld.Brick = _world.get_brick(int(cells.get(Vector3i(corner.x, k + 1, corner.y), 0)))
			if a == null or b == null:
				continue
			looked += 1
			var ra: AABB = _box(a)
			var rb: AABB = _box(b)
			if (ra.size.x > 20.5 and rb.size.z > 20.5) or (ra.size.z > 20.5 and rb.size.x > 20.5):
				woven += 1
	_ok(looked > 0 and woven >= looked - 2, "the corners are woven: %d of %d course pairs" % [woven, looked], "")
	# Joints: per course pair, the joints of a course over the one below's;
	# a post's (a 1 x 1 up the frame) and an opening's sides are theirs.
	var straight: int = 0
	var joints: int = 0
	for key: Vector3i in cells:
		var up := Vector3i(key.x, key.y + 1, key.z)
		var right := Vector3i(key.x + 1, key.y, key.z)
		var up_right := Vector3i(key.x + 1, key.y + 1, key.z)
		if not (cells.has(right) and cells.has(up) and cells.has(up_right)):
			continue
		var odd: bool = false
		for at: Vector3i in [key, right, up, up_right]:
			var one: BrickWorld.Brick = _world.get_brick(int(cells[at]))
			if one == null or one.part_id in ["3005", "60594", "60596", "60607", "60623"]:
				odd = true
		if not odd and cells[right] != cells[key]:
			joints += 1
			if cells[up_right] != cells[up]:
				straight += 1
	print("     joints along x %d, %d of them over a joint below" % [joints, straight])
	_ok(joints > 0 and straight * 4 < joints, "a running bond: under a quarter of joints over another", "")


func _check_roof(roofed: Dictionary, walls: Dictionary) -> void:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var ridge: int = 0
	var tiles: int = 0
	var rafters: int = 0
	var gable: int = 0
	for id: int in roofed["ids"]:
		var b: BrickWorld.Brick = _world.get_brick(id)
		if b == null:
			continue
		var box: AABB = _box(b)
		lo = lo.min(box.position)
		hi = hi.max(box.end)
		if b.part_id == "3044b":
			ridge += 1
		if b.part_id == "98138":
			tiles += 1
		if b.part_id == "3024" and b.color_code == HouseKit.DARK_BROWN:
			rafters += 1
		if b.part_id in ["3005", "3024"] and b.color_code == int(roofed.get("gable", -1)):
			gable += 1
	_ok(rafters >= 10, "its gables' steps framed: a dark rafter plate on each (%d)" % rafters, "")
	_ok(gable >= 10, "its gables in the walls' own colour (%d)" % gable, "")
	var wall_box: Array = HouseTool._bounds(walls["path"])
	var wlo: Vector2i = wall_box[0]
	var whi: Vector2i = wall_box[1]
	_ok(is_equal_approx(lo.x, (wlo.x - 1) * 20.0) and is_equal_approx(hi.x, (whi.x + 2) * 20.0)
		and is_equal_approx(lo.z, (wlo.y - 1) * 20.0) and is_equal_approx(hi.z, (whi.y + 2) * 20.0),
		"it overhangs the walls a stud on every side (x %.0f..%.0f, z %.0f..%.0f)" % [lo.x, hi.x, lo.z, hi.z], "")
	_ok(ridge >= 16, "a ridge of double slopes along it (%d)" % ridge, "")
	_ok(tiles >= 40, "pantiles: round tiles over every other stud (%d)" % tiles, "")
	var top: float = (int(walls["base"]) + HouseKit.COURSE * int(walls["courses"])) * HouseKit.PLATE
	_ok(is_equal_approx(lo.y, top), "it stands on the walls' top (%.0f, %.0f)" % [lo.y, top], "")


func _box(b: BrickWorld.Brick) -> AABB:
	var library: PartLibrary = _main.get("_library")
	var corners: Array = HouseKit.box_of(library, b.part_id, b.transform.basis, b.transform.origin)
	return AABB(corners[0], (corners[1] as Vector3) - (corners[0] as Vector3))


func _top_of(ids: PackedInt64Array) -> float:
	var top: float = -INF
	for id: int in ids:
		var b: BrickWorld.Brick = _world.get_brick(id)
		if b != null:
			top = maxf(top, _box(b).end.y)
	return top


func _newest(kind: String) -> Dictionary:
	for i: int in range(_house.laid.size() - 1, -1, -1):
		var one: Dictionary = _house.laid[i]
		if str(one["kind"]) == kind and _house._standing(one):
			return one
	return {}


## The leg of the room most facing the camera: its windows are in sight.
func _front_leg(record: Dictionary) -> int:
	var eye: Vector3 = _camera.ray_origin(_main.get_viewport().get_visible_rect().size * 0.5)
	var outs: Array = HouseKit.outsides(record["path"], Vector2.ZERO)
	var legs: Array = HouseKit.legs_of(record["path"])
	var best: int = 0
	var best_dot: float = -INF
	for i: int in legs.size():
		var a: Vector2i = legs[i][0]
		var out: Vector2i = outs[i]
		var to_eye := Vector2(eye.x / 20.0 - a.x, eye.z / 20.0 - a.y).normalized()
		var dot: float = to_eye.dot(Vector2(out))
		if dot > best_dot and int(legs[i][3]) >= 12:
			best_dot = dot
			best = i
	return best


# -- the mouse ----------------------------------------------------------------------


## The tool bar's button pressed: in a window by the mouse; headless, where
## no Button takes a pushed press (godot-probe-traps), its command run as
## the button runs it.
func _press_tool(command: String) -> void:
	var button: Control = _main.find_child("tool_" + command, true, false) as Control
	if _real() and button != null and button.is_visible_in_tree():
		Input.warp_mouse(_as_event(button.get_global_rect().get_center()))
		await _click(button.get_global_rect().get_center(), false)
	else:
		_shell.run(command)
		_actions += 1
	await _frames(5)


## Whether this is a window, where the mouse's events go through the window
## as a person's do. Headless, a press never reaches the studio's input
## (godot-probe-traps), so each goes to the tool's own input as Main hands
## it on (Main._unhandled_input: HouseTool.takes first).
static func _real() -> bool:
	return DisplayServer.get_name() != "headless"


func _shell_run(command: String) -> void:
	_shell.run(command)
	await _frames(10)


## The screen point over cell [param cell]'s middle on the plate.
func _on_plate(cell: Vector2i) -> Vector2:
	return _camera.screen_of(Vector3((cell.x + 0.5) * 20.0, 0.0, (cell.y + 0.5) * 20.0))


func _drag(from: Vector2i, to: Vector2i, shift: bool) -> void:
	await _drag_through([from, to], shift)


## One drag through [param cells] on the plate, the button held all the way.
func _drag_through(cells: Array, shift: bool) -> void:
	var a: Vector2 = _on_plate(cells[0])
	await _move(a, shift, false)
	_button(a, true, shift)
	await _frames(2)
	var b: Vector2 = a
	for i: int in range(1, cells.size()):
		a = _on_plate(cells[i - 1])
		b = _on_plate(cells[i])
		for n: int in range(1, 13):
			await _move(a.lerp(b, n / 12.0), shift, true)
	_button(b, false, shift)
	_actions += 1
	await _frames(3)


## A click on leg [param leg]'s face at stud [param along], course [param course].
func _click_wall(record: Dictionary, leg: int, along: int, course: int) -> void:
	var legs: Array = HouseKit.legs_of(record["path"])
	var outs: Array = HouseKit.outsides(record["path"], Vector2.ZERO)
	var a: Vector2i = legs[leg][0]
	var step: Vector2i = legs[leg][2]
	var cell: Vector2i = a + step * along
	var out: Vector2i = outs[leg]
	var y: float = (int(record["base"]) + HouseKit.COURSE * course + 1.5) * HouseKit.PLATE
	var point := Vector3((cell.x + 0.5 + out.x * 0.5) * 20.0, y, (cell.y + 0.5 + out.y * 0.5) * 20.0)
	await _click(_camera.screen_of(point), true)


func _click(at: Vector2, counted: bool) -> void:
	await _move(at, false, false)
	_button(at, true, false)
	await _frames(2)
	_button(at, false, false)
	_actions += 1
	await _frames(3)


func _as_event(at: Vector2) -> Vector2:
	if not _real():
		return at
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _move(at: Vector2, shift: bool, held: bool) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	event.shift_pressed = shift
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	_send(event)
	await _frames(2)


func _button(at: Vector2, down: bool, shift: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.shift_pressed = shift
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.position = _as_event(at)
	event.global_position = event.position
	_send(event)


func _send(event: InputEvent) -> void:
	if _real():
		Input.parse_input_event(event)
	elif not _house.takes(event) and event is InputEventMouseButton:
		print("     (the tool did not take %s)" % event.as_text())


func _settle() -> void:
	await _frames(4)
	var waited: int = 0
	while bool(_house.get("_busy")) and waited < 3000:
		await process_frame
		waited += 1
	await _frames(6)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _picture(named: String) -> void:
	if _pictures.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(8)
	await RenderingServer.frame_post_draw
	_shot += 1
	var image: Image = root.get_texture().get_image()
	image.save_png(_pictures.path_join("%02d_%s.png" % [_shot, named]))


## Whether each of [param names], a control of the house panel the page is
## told of (HouseTool.controls_by_name), is drawn in the window: in the tree,
## shown, and inside the window's room.
func _named_in_sight(names: Array) -> bool:
	var named: Dictionary = _house.controls_by_name()
	var room: Rect2 = root.get_visible_rect()
	for one: String in names:
		var control: Control = named.get(one) as Control
		if control == null or not control.is_visible_in_tree() \
				or not room.intersects(control.get_global_rect()):
			return false
	return true


func _named_shown() -> String:
	var shown := PackedStringArray()
	var named: Dictionary = _house.controls_by_name()
	for one: String in named:
		if (named[one] as Control).is_visible_in_tree():
			shown.append(one)
	return " ".join(shown) if not shown.is_empty() else "none shown"


func _ok(ok: bool, what: String, detail: String) -> void:
	print("  %s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
		if not detail.is_empty():
			print("     " + detail.strip_edges().left(1200).replace("\n", "\n     "))


func _say(tool: String, arguments: Dictionary) -> String:
	var said: String = await _one(tool, arguments)
	var job := RegEx.create_from_string("^Started job (\\d+)")
	var found: RegExMatch = job.search(said)
	var polls: int = 0
	while found != null and polls < 240:
		said = await _one("job", {"id": int(found.get_string(1))})
		polls += 1
		if not said.contains("is still going"):
			break
	return said


func _one(tool: String, arguments: Dictionary) -> String:
	_next += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _next,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments,
			"_meta": {CommandSocket.CHAT_KEY: {"chat": CHAT}}}})
	var text := PackedStringArray()
	for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		if str((block as Dictionary).get("type", "")) == "text":
			text.append(str((block as Dictionary).get("text", "")))
	return "\n".join(text)
