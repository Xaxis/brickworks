## A laptop's parts bin and what a selected part needs, its place, turn and
## colour, in sight at once (docs/APP_UX2.md gap 5).
##
##   godot --path . --resolution 1280x720 --script src/dev/laptop_probe.gd
##
## At 1280 x 720 and 1400 x 900 the columns take turns so the model keeps
## 60% of the width (columns_probe): opening Properties folded the bin and
## the bin folded Properties, so a part put down and typed to its place, and
## the next part, cost a rail click each way (appux2's walk, 2026-10-30).
## Studio keeps its parts down the left and what is selected down the right
## at once.
##
## From a new model, five parts laid one after another from tiles in sight
## in the bin, as a person lays them: the tile clicked, the floor clicked,
## Esc, the part clicked, its X and Z typed (a click in the box, Ctrl+A, the
## number, Enter). The first is also turned by typing its Turn and painted
## by a colour clicked in the bin's colours. Each is read back from where the
## part stands and from the boxes, found as the page finds them
## (Main._page_controls). Where the boxes are not in sight with the bin open,
## the Properties rail is clicked to reach them and the Parts rail for the
## next tile, as a person must, and each is counted: none may be. The bin
## keeps 12 parts wholly in sight and the model 60% of the width throughout.
##
## Under the studio's frame (studio2, docs/STUDIO_LAYOUT.md) there are no
## rails: from 1350 points across the left panel and the inspector stand
## beside the model together, and each part's boxes are in sight with the
## parts, no press at all. Under 1350 (a laptop's 1280 x 720) they take turns
## so the model keeps 60%: the left panel shows, View, Properties opens the
## inspector in its place, and closing it brings the left panel back by
## itself. There each part costs that one press each way and no other: the
## parts in sight as it is laid, its boxes in sight once the inspector is
## open, the left panel back with its parts once it closes. The boxes read
## in studs across and plates up (SelectionCard), the turn in degrees.
##
## PROBE_SIZE=1400x900 runs it at that size. Pictures in
## shots/laptop/<width>x<height>/.
extends SceneTree

const SHOTS := "res://shots/laptop/"
## Parts wholly in sight in the bin while a part's boxes are.
const LEAST_TILES := 12
## Under the studio's frame the parts browser's tiles are big pictures
## (PartsDock.TILE_LEAST 92 units, two across in a laptop's column): six of
## them in sight is the bin's twelve small ones.
const LEAST_TILES_FRAMED := 6


## The parts the column keeps in sight at the least: the frame's browser's
## big tiles, or the bin's.
func _least_tiles() -> int:
	return LEAST_TILES_FRAMED if _main != null and _main.get("_frame") != null else LEAST_TILES
const PARTS := 5
## Where each part is typed to: a row along X, a stud apart from where it
## was put down, and back along Z.
const STEP_X := 100.0
const FIRST_X := -200.0
const TYPED_Z := -60.0

var _failures: int = 0
var _main: Node
var _bin: PartsBin
var _builder: Builder
var _world: BrickWorld
var _camera: CadCamera
var _library: PartLibrary
var _out: String = ""
var _rail_clicks: int = 0
## Under the frame where the columns take turns: View, Properties pressed to
## open the inspector and to close it, and how often the left panel came back
## by itself as it closed.
var _view_presses: int = 0
var _came_back: int = 0
var _bin_folds: int = 0
var _fewest_tiles: int = 1 << 30
var _least_share: float = 1.0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var size: Vector2i = DisplayServer.window_get_size()
	_out = "%s%dx%d/" % [SHOTS, size.x, size.y]
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_bin = _main.get("_bin")
	_builder = _main.get("_builder")
	_world = _main.get("_world")
	_camera = _main.get("_camera")
	_library = _main.get("_library")
	for _n: int in 600:
		if _library.search_ready() and _world.brick_count() > 0:
			break
		await process_frame
	var units: Vector2 = root.get_visible_rect().size
	print("  window %dx%d, %d x %d units, columns \"%s\"" % [size.x, size.y, units.x, units.y,
		_main.get("_columns")])
	var bin_dock: SideDock = _main.get("_bin_dock")
	bin_dock.toggled.connect(func(open: bool) -> void:
		if not open:
			_bin_folds += 1)

	# A new model, seen from above its middle.
	_main.call("clear_model")
	_camera.frame(AABB(Vector3(-260, 0, -160), Vector3(520, 60, 320)))
	await _frames(40)
	# Under the studio's frame (studio2) both columns stand beside the model
	# from SIDES_BOTH_FROM points across, and under it they take turns, as
	# the columns did before it.
	var framed: bool = _main.get("_frame") != null
	var turns_wanted: bool = not framed or Room.across() < _both_from()
	_check("a laptop's columns are %s (\"%s\" at %d points across) and the parts are open, %d in sight"
		% ["taking turns" if turns_wanted else "both shown", _main.get("_columns"), roundi(Room.across()),
		_tiles_in_sight()], _main.get("_columns") == ("turns" if turns_wanted else "wide")
		and bin_dock.is_open() and _tiles_in_sight() >= (_least_tiles() if framed else 24))
	_keeps_share()

	var laid: int = 0
	var tried: int = 0
	var tile_at: int = 0
	while laid < PARTS and tried < PARTS * 3:
		tried += 1
		var tiles: Array = _tiles_list()
		if tile_at >= tiles.size():
			break
		var tile: Control = tiles[tile_at]
		tile_at += 1
		if await _lay_and_type(laid, tile):
			laid += 1
	_check("%d parts laid from the bin one after another, each typed to its place" % laid,
		laid == PARTS)
	_check("rail clicks to reach the boxes and the bin again: %d" % _rail_clicks,
		_rail_clicks == 0)
	var turns: bool = framed and _main.get("_columns") == "turns"
	if turns:
		# The layout's turns: one press of View, Properties to open the
		# inspector in the left panel's place and one to close it, the left
		# panel back by itself each time, the parts in sight whenever it shows.
		_check("View, Properties pressed %d times for %d parts, once to open the inspector and once to close it, "
			% [_view_presses, laid] + "the left panel back by itself %d times, folded only for it (%d folds), %d parts or more in sight"
			% [_came_back, _bin_folds, _fewest_tiles], _view_presses == 2 * laid and _came_back == laid
			and _bin_folds == laid and _fewest_tiles >= _least_tiles())
	else:
		_check("the bin never folded (%d folds), no View press (%d), and showed %d parts or more in sight throughout"
			% [_bin_folds, _view_presses, _fewest_tiles], _bin_folds == 0 and _view_presses == 0
			and _fewest_tiles >= _least_tiles())
	# Beside both columns the model keeps half (BOTH_SHARE), and 60% where
	# they take turns (MODEL_SHARE), under the frame as before it.
	var least: float = 0.5 if framed and not turns else 0.6
	_check("the model kept %d%% of the width or more throughout (want %d%%)" % [floori(_least_share * 100.0),
		roundi(least * 100.0)], _least_share >= least)
	await _shot("3_five_typed")
	print("")
	if _failures == 0:
		print("laptop: %s" % ("the parts, then the selected part's place, turn and colour, by one View press each way"
			if turns else "the bin and the selected part's place, turn and colour in sight at once"))
	else:
		print("laptop: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## One part from [param tile]: put down on the floor, selected by a click,
## read and typed to its place. False when it could not be put down there,
## and nothing was typed.
func _lay_and_type(n: int, tile: Control) -> bool:
	var part_id: String = str(tile.get_meta("part"))
	var info: PartLibrary.PartInfo = _library.parts.get(part_id)
	var name: String = info.name if info != null else part_id
	var had: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		had[brick.id] = true
	await _click(tile.get_global_rect().get_center())
	for _n: int in 600:
		if _library.mesh_for(part_id) != null:
			break
		await process_frame
	await _frames(10)
	var spot: Vector2 = _camera.unproject_position(Vector3(FIRST_X + STEP_X * n, 0, 80))
	await _move(spot + Vector2(3, 0))
	await _move(spot)
	await _click(spot)
	var put: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if not had.has(brick.id):
			put = brick
	await _key(KEY_ESCAPE)
	if put == null:
		print("    %s (%s) from its tile: not put down there, the next tile tried" % [name, part_id])
		return false
	# Selected by a click on it, as a person picks it out.
	var mesh: Lbm.PartMesh = _library.mesh_for(part_id)
	var box: AABB = (put.transform * mesh.bounds).abs()
	for at: Vector3 in [box.get_center(), box.get_center() + Vector3(0, box.size.y * 0.4, 0)]:
		await _click(_camera.unproject_position(at))
		if _builder.selection.size() == 1 and _builder.selection.has(put.id):
			break
	var selected: bool = _builder.selection.size() == 1 and _builder.selection.has(put.id)
	if n == 0:
		await _shot("1_selected")
	# Where the frame's columns take turns the parts are in sight as the part
	# is laid and selected, and its boxes once View, Properties has put the
	# inspector in their place: each read where it shows.
	var turns: bool = _main.get("_frame") != null and _main.get("_columns") == "turns"
	var tiles_laid: int = _tiles_in_sight()
	var fields: Dictionary = await _boxes()
	var tiles: int = tiles_laid if turns else _tiles_in_sight()
	_fewest_tiles = mini(_fewest_tiles, tiles)
	var stands: Vector3 = put.transform.origin
	_check("%d. %s laid from its tile and selected by a click: X, Y, Z and Turn in sight and "
		% [n + 1, name] + "reading where it stands (%s), the %s with %d parts in sight"
		% [_numbers(stands), "parts open as it was laid" if turns else "bin open", tiles],
		selected and _reads(fields, stands, put)
		and (turns or (_main.get("_bin_dock") as SideDock).is_open()) and tiles >= _least_tiles())
	_keeps_share()
	if fields.is_empty():
		await _bin_back()
		return true
	var want := Vector3(FIRST_X + STEP_X * n + 20.0, stands.y, TYPED_Z)
	await _type_in(fields["prop_x"], String.num(want.x / _unit("prop_x"), 3))
	await _type_in(fields["prop_z"], String.num(want.z / _unit("prop_z"), 3))
	fields = await _boxes()
	stands = put.transform.origin
	_check("   ...typed to X %s, Z %s: it stands at %s, and the boxes say so"
		% [String.num(want.x, 2), String.num(want.z, 2), _numbers(stands)],
		stands.distance_to(want) < 0.05 and _reads(fields, stands, put))
	if n == 0:
		await _turn_and_paint(put)
	# Where they take turns the parts are counted once the left panel is back.
	if not turns:
		_fewest_tiles = mini(_fewest_tiles, _tiles_in_sight())
	_keeps_share()
	await _bin_back()
	if turns:
		_fewest_tiles = mini(_fewest_tiles, _tiles_in_sight())
	return true


## The first part turned by its Turn box, and painted by a colour clicked in
## the bin's colours: each read back from the part and from the boxes.
func _turn_and_paint(put: BrickWorld.Brick) -> void:
	var fields: Dictionary = await _boxes()
	if not fields.has("prop_turn"):
		_check("   ...its Turn in sight", false)
		return
	await _type_in(fields["prop_turn"], "90")
	fields = await _boxes()
	var yaw: float = Inspector._yaw_of(put.transform.basis)
	_check("   ...typed a Turn of 90: it faces %s°, and the box says %s" % [String.num(yaw, 1),
		String.num((fields.get("prop_turn", SpinBox.new()) as SpinBox).value, 1)],
		absf(yaw - 90.0) < 0.05 and fields.has("prop_turn")
		and absf((fields["prop_turn"] as SpinBox).value - 90.0) < 0.05)
	# A colour in sight in the bin's palette, not the part's; under the
	# studio's frame, a swatch of the selection card's (the colours the part
	# was made in), which paints it as the palette's did.
	var was: int = put.color_code
	var palette: Rect2 = (_bin.get("_palette_scroll") as Control).get_global_rect()
	var swatches: Dictionary = _bin.get("_swatches")
	var card: Control = _main.get("_selection_card")
	if card != null:
		palette = card.get_global_rect()
		swatches = card.call("swatches_by_colour")
	var chosen: int = -1
	for code: int in swatches:
		var swatch: Control = swatches[code]
		if code != was and code != 16 and swatch.is_visible_in_tree() \
				and palette.encloses(swatch.get_global_rect()):
			chosen = code
			break
	if chosen < 0:
		_check("   ...a colour in sight in the bin's colours", false)
		return
	await _click((swatches[chosen] as Control).get_global_rect().get_center())
	await _frames(10)
	fields = await _boxes()
	var colour: String = _library.color(chosen).name.replace("_", " ")
	var says: String = (fields["prop_colour"] as Label).text if fields.has("prop_colour") else ""
	# Its LDraw code before its name, "15 White" (lduinspector).
	_check("   ...%s clicked in the bin's colours: it is painted %s (%d), and its colour says \"%s\""
		% [colour, colour, put.color_code, says.get_slice("\n", 0)],
		put.color_code == chosen and says.begins_with("%d %s" % [chosen, colour]))
	await _shot("2_turned_and_painted")


## The boxes of the selection's properties, as the page finds them: the ones
## in sight and wholly in the window. Where they are not with the bin open,
## the Properties rail is clicked for them, as a person must, and counted.
func _boxes() -> Dictionary:
	await _frames(10)
	var found: Dictionary = _in_sight()
	if found.has("prop_x"):
		return found
	# The frame has no rail: the inspector is View, Properties, which takes
	# the left panel's place where the columns take turns.
	if _main.get("_frame") != null:
		_view_presses += 1
		(_main.get("_shell") as Shell).run("panel_properties")
		await _frames(20)
		found = _in_sight()
		if _view_presses == 1:
			await _shot("1b_view_properties")
		return found
	var rail: Control = (_main.get("_props_dock") as SideDock).rail()
	_rail_clicks += 1
	print("    the boxes are not in sight with the bin open: the Properties rail clicked")
	await _click(rail.get_global_rect().get_center())
	await create_timer(SideDock.SLIDE_SECONDS + 0.2).timeout
	await _frames(20)
	found = _in_sight()
	if _rail_clicks == 1:
		await _shot("1b_properties_rail")
	return found


func _in_sight() -> Dictionary:
	var window := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var named: Dictionary = _main.call("_page_controls")
	var out: Dictionary = {}
	for name: String in ["prop_x", "prop_y", "prop_z", "prop_turn", "prop_colour"]:
		var control := named.get(name) as Control
		if control != null and control.is_visible_in_tree() \
				and window.encloses(control.get_global_rect()):
			out[name] = control
	return out


## The bin out again for the next tile: its rail clicked where Properties
## folded it, and counted.
func _bin_back() -> void:
	var dock: SideDock = _main.get("_bin_dock")
	if dock.is_open():
		return
	# Under the frame: the inspector closed as it was opened, View,
	# Properties, and the left panel comes back by itself (the layout's
	# turns); only where it does not is View, Parts pressed, a rail's worth.
	var props: SideDock = _main.get("_props_dock")
	if _main.get("_frame") != null:
		if props != null and props.is_open():
			_view_presses += 1
			(_main.get("_shell") as Shell).run("panel_properties")
			await _frames(20)
			if dock.is_open():
				_came_back += 1
				return
		_rail_clicks += 1
		(_main.get("_shell") as Shell).run("panel_parts")
		await _frames(20)
		return
	_rail_clicks += 1
	await _click(dock.rail().get_global_rect().get_center())
	await create_timer(SideDock.SLIDE_SECONDS + 0.2).timeout
	await _frames(20)


## Whether the boxes read where the part stands, to the hundredth, and which
## way it faces, to the tenth.
func _reads(fields: Dictionary, stands: Vector3, brick: BrickWorld.Brick) -> bool:
	for n: int in 3:
		var name: String = ["prop_x", "prop_y", "prop_z"][n]
		# The frame's boxes to a thousandth of a stud or plate, 0.02 LDU.
		var near: float = 0.011 if is_equal_approx(_unit(name), 1.0) else 0.021
		if not fields.has(name) or absf((fields[name] as SpinBox).value * _unit(name) - stands[n]) > near:
			return false
	return fields.has("prop_turn") and absf((fields["prop_turn"] as SpinBox).value
		- snappedf(Inspector._yaw_of(brick.transform.basis), 0.1)) < 0.051


## LDU in one of a box's units: under the frame Position is in studs across
## and plates up (SelectionCard.STUD, PLATE); the properties' were in LDU.
func _unit(name: String) -> float:
	if _main.get("_frame") == null:
		return 1.0
	return 8.0 if name == "prop_y" else 20.0


## From how many points across the frame shows both columns (Main).
func _both_from() -> float:
	return float(_main.get_script().get_script_constant_map().get("SIDES_BOTH_FROM", 1350.0))


## Click into a box, select what is in it, type, Enter.
func _type_in(spin: SpinBox, text: String) -> void:
	var field: LineEdit = spin.get_line_edit()
	await _click(field.get_global_rect().get_center())
	if not field.has_focus():
		print("    %s did not take the keys (at %s)" % [spin.accessibility_name,
			field.get_global_rect()])
		return
	await _key(KEY_A, true)
	await _type(text)
	await _key(KEY_ENTER)
	await _frames(6)


## The tiles in the bin wholly in sight, top to bottom.
func _tiles_list() -> Array:
	var out: Array = []
	# Under the studio's frame the left column holds the parts browser
	# (partsdock), its tiles the grid's cells in sight.
	if _main.get("_frame") != null:
		var dock: Control = _main.call("parts_dock")
		if not dock.is_visible_in_tree():
			return out
		var grid: Control = dock.call("grid")
		var seen: Rect2 = grid.get_global_rect().intersection(dock.get_global_rect())
		for cell: Variant in grid.call("visible_cells"):
			var tile := cell as Control
			if tile != null and tile.visible and cell.info != null and seen.encloses(tile.get_global_rect()):
				tile.set_meta("part", cell.info.id)
				out.append(tile)
		return out
	var scroll: ScrollContainer = _bin._scroll
	if not scroll.is_visible_in_tree():
		return out
	var window: Rect2 = scroll.get_global_rect()
	for cell: Node in _bin._grid.get_children():
		var tile := cell as Control
		if tile != null and tile.visible and tile.has_meta("part") \
				and window.encloses(tile.get_global_rect()):
			out.append(tile)
	return out


func _tiles_in_sight() -> int:
	return _tiles_list().size()


func _keeps_share() -> void:
	var model: Rect2 = _main.call("_model_rect")
	_least_share = minf(_least_share, model.size.x / root.get_visible_rect().size.x)


static func _numbers(at: Vector3) -> String:
	return "%s, %s, %s" % [String.num(at.x, 2), String.num(at.y, 2), String.num(at.z, 2)]


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	Input.parse_input_event(event)
	await _frames(3)


func _click(at: Vector2) -> void:
	await _move(at)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(4)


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


func _key(code: Key, command: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		Input.parse_input_event(event)
		await process_frame
	await _frames(3)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out + name + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)
	print("    picture: %s%s.png" % [_out.trim_prefix("res://"), name])
