## The parts and what is selected get room, at a laptop's sizes and wider
## (docs/APP_UX.md A10, its Bar; the studio's frame, docs/STUDIO_LAYOUT.md):
##
##   godot --path . --resolution 1920x1080 --script src/dev/roomfit_probe.gd
##
## Studio keeps its parts palette down the whole left side and what is
## selected on the right, both in sight at once. Here, at 1400 x 900 the bin
## showed 30 parts, and below the width where both columns fit round the
## model's 60% they took turns: the assistant, turned on, folded the bin to
## its rail at every size up to 1920 x 1080 (roomfit, 2026-11-05).
##
## Since the studio started over (studio2, 12-07) the columns are the frame's
## fixed zones: the left panel (its Parts page the parts browser, PartsDock,
## three large tiles across) and the inspector (InspectorPanel, the selection
## card's Position, Rotation and Colour), with no rails: View shows and hides
## each. From 1350 points across both stand beside the model; narrower they
## take turns, the left panel first, the inspector or the assistant opened in
## its place from View, and the left panel back as that closes. The assistant
## shares the inspector's column. (redprobes, 12-07: the bin's 24 and 40
## small tiles, the compact properties under the bin and the rails were the
## frame before; the checks follow what the frame does.)
##
## The window is made each size in turn, 1280 x 720, 1400 x 900, 1600 x 900
## and 1920 x 1080, as a person's window is dragged, inside Xvfb's screen of
## the header's size. Through the root window: DisplayServer.window_set_size
## alone, on Xvfb with no window manager, says the window is the new size
## and never tells the viewport, which stayed 1920 x 1080. At each:
## - nothing selected, the assistant off, as a first visit opens: the left
##   panel on Parts, its tiles wholly in sight inside it, at least two rows of
##   three in a 720 window and three rows (desk.png's) in one 900 or taller;
## - a part clicked in the model: from 1400 px its place, turn and colour in
##   sight in the inspector down the right with no other press, and the parts
##   as they were (a click never slides the model); at 1280 the left panel
##   stays, and View, Properties opens the inspector in its place with them,
##   and closed, the left panel comes back; nothing of the left panel wider
##   than it (a grid cut off at its edge);
## - the assistant turned on: at 1400 px and wider it opens down the right
##   in the inspector's column, beside the parts, the part still selected;
##   below, it takes the left panel's place. View, Properties swaps the
##   inspector back, every field in sight, and at 1280 View, Parts bin brings
##   the left panel back;
## - nothing but the view cube over the model, and the model keeps half the
##   width or more beside both columns, 60% where they take turns.
## Pictures go to shots/roomfit/<width>x<height>/.
extends SceneTree

const SHOTS := "res://shots/roomfit/"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1400, 900), Vector2i(1600, 900),
	Vector2i(1920, 1080)]
## The Bar's: the window that gets both columns.
const BOTH_FROM := 1400
## Parts wholly in sight in the left panel: its grid three across (the
## layout's), two rows of it in a 720 window (laptop_probe's six) and three in
## a 900 one (desk.png's), the room under the search, the kinds and the
## colours at its foot.
const LEAST_TILES_LAPTOP := 6
const LEAST_TILES := 9
## The selected part's boxes, by the names a check presses them by.
const BOXES: Array[String] = ["prop_x", "prop_y", "prop_z", "prop_turn", "prop_tilt", "prop_roll",
	"prop_colour"]

var _failures: int = 0
var _main: Node
var _frame: Node
var _dock: PartsDock
var _builder: Builder
var _shell: Shell
var _out: String = ""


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
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_builder = _main.get("_builder")
	_shell = _main.get("_shell")
	_frame = _main.get("_frame")
	_dock = _main.call("parts_finder") as PartsDock
	var library: PartLibrary = _main.get("_library")
	for _n: int in 600:
		if library.search_ready() and (_main.get("_world") as BrickWorld).brick_count() > 0:
			break
		await process_frame
	await _frames(30)
	_check("the studio's frame is up, the parts browser its left panel's Parts page",
		_frame != null and _dock != null and (_frame.get("left") as Control).is_ancestor_of(_dock))
	if _frame == null or _dock == null:
		print("roomfit: %d FAILED" % _failures)
		quit(1)
		return
	var table: Array[String] = []
	for size: Vector2i in SIZES:
		table.append(await _at(size))
	print("")
	print("  size        parts  parts with a part  boxes hidden  assistant: parts, in sight  model")
	for line: String in table:
		print("  " + line)
	print("")
	if _failures == 0:
		print("roomfit: at each size the parts, every property and the assistant in sight")
	else:
		print("roomfit: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## One window size, from a first visit's start to the assistant beside the
## parts; a line for the table at the end.
func _at(size: Vector2i) -> String:
	root.size = size
	await _frames(40)
	await create_timer(SideDock.SLIDE_SECONDS + 0.1).timeout
	await _frames(10)
	var got: Vector2i = root.size
	var units: Vector2 = root.get_visible_rect().size
	_out = "%s%dx%d/" % [SHOTS, size.x, size.y]
	print("")
	print("%d x %d (%d x %d units, columns \"%s\")" % [got.x, got.y, units.x, units.y,
		_main.get("_columns")])
	if got != size or DisplayServer.window_get_size() != size:
		_check("the window is %s, as asked (got %s)" % [size, got], false)
		return "%dx%d not made" % [size.x, size.y]
	var bin_dock: SideDock = _main.get("_bin_dock")
	var chat_dock: SideDock = _main.get("_chat_dock")
	var props_dock: SideDock = _main.get("_props_dock")
	var left: Control = _frame.get("left")
	var both: bool = size.x >= BOTH_FROM
	var least: int = LEAST_TILES if size.y >= 900 else LEAST_TILES_LAPTOP

	# A first visit's: nothing selected, the assistant off, the left panel on
	# its Parts page, and from 1400 px the inspector in its zone beside it
	# (the size before may have left either folded: View brings each back).
	_builder.clear_selection()
	if chat_dock.visible:
		_main.call("set_assistant", false)
	await _settle()
	if not bin_dock.is_open():
		_shell.run("panel_parts")
	if both and props_dock != null and not props_dock.is_open():
		_shell.run("panel_properties")
	if left.call("chosen") != "Parts":
		left.call("choose", "Parts")
	await _settle()
	_say_geometry()
	var first: int = _tiles_in_sight()
	_check("nothing selected, the left panel open on Parts with %d parts wholly in sight (%d across), %d or more"
		% [first, _grid().columns, least], bin_dock.is_open() and left.call("chosen") == "Parts"
		and first >= least)
	var share: float = _model_share()
	_nothing_over_the_model("the parts")
	await _shot("1_first")

	# A part picked out of the model: from 1400 px every one of its boxes in
	# sight in the inspector, which stands there with a selection or none; at
	# 1280 the left panel stays, and the inspector opens in its place from
	# View.
	var picked: bool = await _click_a_part()
	_check("a part clicked in the model is selected", picked)
	await _settle()
	_say_geometry()
	var hidden: Array = _boxes_out_of_sight()
	var hidden_first: int = hidden.size()
	var with_part: int = _tiles_in_sight()
	if both:
		_check("with it selected its place, turn and colour are in sight in the inspector down the right, no other press (%s)"
			% ("all of them" if hidden.is_empty() else "out of sight: %s" % ", ".join(hidden)),
			hidden.is_empty())
		_check("...and the parts stay open as they were, %d in sight, %d or more" % [with_part, least],
			bin_dock.is_open() and with_part >= least)
	else:
		_check("with it selected the left panel stays open, %d parts in sight, %d or more, the inspector taking turns with it"
			% [with_part, least], bin_dock.is_open() and with_part >= least
			and not (props_dock != null and props_dock.is_open()))
	_check("...nothing in the left panel cut off at its edge (%s)" % _cut_off(), _cut_off().is_empty())
	share = minf(share, _model_share())
	_nothing_over_the_model("the parts and the inspector" if both else "the parts")
	await _shot("2_part_selected")
	if not both:
		_shell.run("panel_properties")
		await _settle()
		_say_geometry()
		hidden = _boxes_out_of_sight()
		_check("...View, Properties opens the inspector in the left panel's place, the part's place, turn and colour in sight (%s)"
			% ("all of them" if hidden.is_empty() else "out of sight: %s" % ", ".join(hidden)),
			hidden.is_empty() and props_dock.is_open() and not bin_dock.is_open())
		share = minf(share, _model_share())
		_nothing_over_the_model("the inspector")
		await _shot("2b_properties")
		_shell.run("panel_properties")
		await _settle()
		var back: int = _tiles_in_sight()
		_check("...and closed again, the left panel comes back, %d parts in sight" % back,
			bin_dock.is_open() and not props_dock.is_open() and back >= least)

	# The assistant turned on, as Settings or the first visit's offer does,
	# the part still selected.
	_main.call("set_assistant", true)
	await _settle()
	_say_geometry()
	var chat: Control = _main.get("_chat")
	var beside: int = _tiles_in_sight()
	var kept: bool = bin_dock.is_open()
	_check("the assistant turned on opens down the right",
		chat_dock.is_open() and chat != null and chat.is_visible_in_tree())
	if both:
		_check("...beside the parts, which stay open with %d in sight, %d or more" % [beside, least],
			bin_dock.is_open() and beside >= least)
		_check("...in the inspector's column, the part still selected (its boxes are View, Properties away)",
			not props_dock.is_open() and not _builder.selection.is_empty())
		_check("...nothing in the left panel cut off at its edge (%s)" % _cut_off(), _cut_off().is_empty())
	else:
		_check("...and where one column shows, it takes the left panel's place (%d parts in sight)" % beside,
			not bin_dock.is_open() and bool(_main.get("_frame_folded_left")))
	share = minf(share, _model_share())
	_nothing_over_the_model("the parts and the assistant" if both else "the assistant")
	await _shot("3_assistant")
	# The inspector again, in the same column, from View.
	if props_dock != null:
		_shell.run("panel_properties")
		await _settle()
		var out: Array = _fields_out_of_sight()
		_check("View, Properties swaps the inspector back in the right column, every field in sight (%s), the parts as they were"
			% ("all" if out.is_empty() else "out of sight: %s" % ", ".join(out)),
			props_dock.is_open() and not chat_dock.is_open() and out.is_empty()
			and bin_dock.is_open() == both)
		share = minf(share, _model_share())
	if not bin_dock.is_open():
		_shell.run("panel_parts")
		await _settle()
		_check("View, Parts bin brings the left panel back, %d parts in sight" % _tiles_in_sight(),
			bin_dock.is_open() and _tiles_in_sight() >= least)
	_check("the model keeps %d%% of the width or more throughout (%d%%)"
		% [roundi(_least_share(both) * 100.0), roundi(share * 100.0)], share >= _least_share(both))
	_main.call("set_assistant", false)
	_builder.clear_selection()
	await _settle()
	return "%-11s %5d  %17d  %12s  %15s, %8d  %4d%%" % ["%dx%d" % [size.x, size.y], first,
		with_part, "none" if hidden_first == 0 else str(hidden_first),
		"beside" if kept else "in its place", beside, roundi(share * 100.0)]


func _settle() -> void:
	await _frames(20)
	await create_timer(SideDock.SLIDE_SECONDS + 0.1).timeout
	await _frames(10)


func _grid() -> PartsDock.Grid:
	return _dock.get("_grid")


## Each part's tile wholly inside the browser's grid and the left panel:
## what a person sees without scrolling.
func _tiles_in_sight() -> int:
	var grid: PartsDock.Grid = _grid()
	var left: Control = _frame.get("left")
	if not grid.is_visible_in_tree() or not (_main.get("_bin_dock") as SideDock).is_open():
		return 0
	var window: Rect2 = grid.get_global_rect().intersection(left.get_global_rect()) \
		.intersection(Rect2(Vector2.ZERO, root.get_visible_rect().size)).grow(0.5)
	var count: int = 0
	for tile: Control in grid.visible_cells():
		if tile.is_visible_in_tree() and window.encloses(tile.get_global_rect()):
			count += 1
	return count


## The model's least share of the width: half beside both columns, 60%
## where they take turns (Main.BOTH_SHARE, MODEL_SHARE).
func _least_share(both: bool) -> float:
	return 0.5 if both else 0.6


## The selected part's boxes a person cannot see: its place, turn and colour
## in the inspector's selection card, each wholly inside the inspector's
## scroller and the window.
func _boxes_out_of_sight() -> Array:
	var props_dock: SideDock = _main.get("_props_dock")
	var panel: Control = _frame.get("inspector")
	if props_dock == null or not props_dock.is_open() or panel == null or not panel.is_visible_in_tree():
		return ["the inspector, folded"]
	var window: Rect2 = _inspector_window(panel)
	var named: Dictionary = (_main.get("_selection_card") as Control).call("controls_by_name")
	var out: Array = []
	for name: String in BOXES:
		var control := named.get(name) as Control
		if control == null or not control.is_visible_in_tree() \
				or not window.encloses(control.get_global_rect()):
			out.append(name.trim_prefix("prop_"))
	return out


## What of the inspector a person sees: its scroller's room in the window.
func _inspector_window(panel: Control) -> Rect2:
	var scroll := panel.find_child("Scroll", true, false) as ScrollContainer
	var room: Rect2 = scroll.get_global_rect() if scroll != null else panel.get_global_rect()
	return room.intersection(panel.get_global_rect()).intersection(Rect2(Vector2.ZERO,
		root.get_visible_rect().size)).grow(0.5)


## What of the left panel is wider than the panel: its pages' least widths,
## or a tile of the grid past its edge, which the panel cuts off.
func _cut_off() -> String:
	var left: Control = _frame.get("left")
	var out: Array = []
	if left.get_combined_minimum_size().x > left.size.x + 0.5:
		out.append("the panel %d of %d" % [left.get_combined_minimum_size().x, left.size.x])
	var edge: float = left.get_global_rect().end.x + 0.5
	for tile: Control in _grid().visible_cells():
		if tile.is_visible_in_tree() and tile.get_global_rect().end.x > edge:
			out.append("a tile to x %d past %d" % [tile.get_global_rect().end.x, edge])
			break
	return ", ".join(out)


## The inspector's fields a person cannot see without scrolling: each box
## and button of the selection card and its actions shown and not wholly
## inside the inspector's scroller. A long panel may scroll in a short
## window (the layout); what it holds past its foot is said, not failed.
func _fields_out_of_sight() -> Array:
	var out: Array = []
	var panel: Control = _frame.get("inspector")
	if panel == null or not panel.is_visible_in_tree():
		return ["the whole inspector"]
	var window: Rect2 = _inspector_window(panel)
	var body: Node = panel.find_child("Body", true, false)
	for node: Node in body.find_children("*", "Control", true, false):
		var field := node as Control
		if not (field is SpinBox or field is Button) or not field.is_visible_in_tree():
			continue
		# A box's own arrows and a button inside another field are that
		# field's, measured with it.
		if field.get_parent() is SpinBox:
			continue
		if not window.encloses(field.get_global_rect()):
			out.append(_name_of(field))
	var scroll := panel.find_child("Scroll", true, false) as ScrollContainer
	var bar: VScrollBar = scroll.get_v_scroll_bar() if scroll != null else null
	if bar != null and bar.max_value - bar.page > 1.0:
		print("    the inspector holds %d units past its foot (the model's facts), scrolled to"
			% (bar.max_value - bar.page))
	return out


func _name_of(field: Control) -> String:
	if field is Button and not (field as Button).text.is_empty():
		return "\"%s\"" % (field as Button).text
	return str(field.name)


func _model_rect() -> Rect2:
	return _main.call("_model_rect")


func _model_share() -> float:
	return _model_rect().size.x / root.get_visible_rect().size.x


## The model's column clear of panels: nothing but the view cube over it
## (Main.model_cover, which fit_check.mjs asks of a browser's window).
func _nothing_over_the_model(beside: String) -> void:
	var cover: Dictionary = _main.call("model_cover")
	_check("with %s, nothing but the view cube over the model (%d of %d points covered), %d%% of the width"
		% [beside, (cover["covered"] as Array).size(), int(cover["samples"]),
		roundi(_model_share() * 100.0)], (cover["covered"] as Array).is_empty())


## A part of the model clicked: the one nearest the middle of its column
## that the click finds.
func _click_a_part() -> bool:
	var camera: CadCamera = _main.get("_camera")
	var world: BrickWorld = _main.get("_world")
	var scenery: Dictionary = (_main.get("_store") as ModelStore).scenery
	var room: Rect2 = _model_rect()
	var best: Vector2 = Vector2.INF
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		var at: Vector3 = brick.transform.origin
		if camera.is_position_behind(at):
			continue
		var spot: Vector2 = camera.unproject_position(at)
		if room.grow(-40.0).has_point(spot) and spot.distance_to(room.get_center()) \
				< best.distance_to(room.get_center()):
			best = spot
	if best == Vector2.INF:
		return false
	await _click(best)
	return not _builder.selection.is_empty()


func _say_geometry() -> void:
	var left: Control = _frame.get("left")
	var grid: PartsDock.Grid = _grid()
	print("    left panel %d x %d (%s, page %s); its grid %d x %d, %d across" % [left.size.x, left.size.y,
		"open" if (_main.get("_bin_dock") as SideDock).is_open() else "folded", left.call("chosen"),
		grid.size.x, grid.size.y, grid.columns])
	var panel: Control = _frame.get("inspector")
	var chat: Control = _main.get("_chat")
	print("    inspector %s; assistant %s" % [
		"%d x %d" % [panel.size.x, panel.size.y] if panel != null and panel.is_visible_in_tree() else "folded",
		"%d x %d" % [chat.size.x, chat.size.y] if chat != null and chat.is_visible_in_tree() else "folded"])
	print("    model %d units of %d, columns \"%s\"" % [_model_rect().size.x,
		root.get_visible_rect().size.x, _main.get("_columns")])


func _click(at: Vector2) -> void:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	var spot: Vector2 = at * (window / rect)
	var motion := InputEventMouseMotion.new()
	motion.position = spot
	motion.global_position = spot
	Input.parse_input_event(motion)
	await _frames(3)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = spot
		event.global_position = spot
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(4)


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
