## The window's columns at a laptop's size: the parts bin down the left with
## room for its parts, the model tree and the properties down the right, and
## the assistant beside them (docs/APP_UX.md A10).
##
##   godot --path . --resolution 1280x720 --script src/dev/columns_probe.gd
##
## The bin and its colours had the left column to share with the model tree
## and the properties: at 1280 x 720 the bin showed 8 parts, and with a part
## selected the properties showed X and Y, the rest behind a scroller
## (appux371's walk, 2026-10-30). Studio keeps its parts down the left and
## what is selected on the right; Figma, Blender and Onshape all put the
## inspector on the right.
##
## And the model keeps 60% of the window's width throughout, which
## tools/web/fit_check.mjs asks of a laptop's window: at 1100 x 700 the
## panels once left no room to build, and with both columns open at 1400 x
## 900 the model had 41%. So a laptop's columns take turns, one beside the
## model at a time, and the bin is as wide as the model's share leaves it.
## From about 1350 points across both show, the model keeping half the window
## (Main.BOTH_SHARE): roomfit_probe checks those sizes.
##
## On a first visit, nothing selected: the bin open with at least 24 parts
## wholly in sight, and the model tree and the properties folded to their
## rail down the right. A part clicked in the model, the Properties rail:
## every one of its properties in sight, nothing behind a scroller, the bin
## folded where the columns take turns. The assistant turned on: it opens
## down the right, beside the bin where both fit. Its rail's
## Properties brings them back, and the Parts rail the bin: where they take
## turns, with the part still selected, its place, turn and colour under the
## bin (Inspector.compact) and 12 parts or more in sight (laptop_probe).
## columns_saved_probe starts it from a layout kept before the right column
## was made (ShellPrefs): the bin folded, the assistant open, the model tree
## dragged to 300 and folded; the bin stays folded, the assistant shows, the
## tree comes out of its fold once and keeps its height.
##
## Under the studio's frame (studio2, docs/STUDIO_LAYOUT.md) the columns are
## fixed zones with no rail: the left panel (Parts, the browser's tiles, with
## Model and Steps as its tabs) and the inspector (SelectionCard: colour,
## position, rotation, and the selection's actions), shown and hidden from
## View. Under 1350 points across they take turns: on a first visit the left
## panel shows with six of the browser's tiles or more wholly in sight and the
## inspector is put away; View, Properties opens it in the left panel's place
## with every box of the selected part in sight (a short window's panel may
## scroll the model's facts under them), the assistant opens in the same
## place, and closing what took the left panel's place brings it back by
## itself. Take the tour's offer is a line of the bell's list (nothing over
## the model): its Start brings the parts back for the first step, and the
## tour lays nothing over the model.
##
## PROBE_SIZE=1400x900 and 1920x1080 run it at those sizes. Pictures go to
## shots/columns/<width>x<height>/.
extends SceneTree

const SHOTS := "res://shots/columns/"
## The parts browser's tiles wholly in sight in the left panel at the least:
## big pictures, three across (laptop_probe's LEAST_TILES_FRAMED).
const LEAST_TILES := 6

var _failures: int = 0
var _main: Node
var _bin: PartsBin
var _builder: Builder
var _shell: Shell
## Started from a layout kept before the right column (columns_saved_probe).
var _saved: bool = false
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
	var size: Vector2i = DisplayServer.window_get_size()
	_out = "%s%dx%d/" % [SHOTS, size.x, size.y]
	if _saved:
		# A layout kept before the right column: what a person who had used
		# the app would load. A probe keeps nothing on disk (ShellPrefs), so
		# it is put in memory before the window reads it.
		ShellPrefs.put("assistant", "on")
		ShellPrefs.put("assistant_offered", true)
		ShellPrefs.put("parts_open", false)
		ShellPrefs.put("assistant_open", true)
		ShellPrefs.put("narrow_side", "assistant")
		ShellPrefs.put("tree_height", 300.0)
		ShellPrefs.put("outliner_open", false)
		ShellPrefs.put("inspector_open", true)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_bin = _main.get("_bin")
	_builder = _main.get("_builder")
	_shell = _main.get("_shell")
	var library: PartLibrary = _main.get("_library")
	for _n: int in 600:
		if library.search_ready() and (_main.get("_world") as BrickWorld).brick_count() > 0:
			break
		await process_frame
	await _frames(30)
	var units: Vector2 = root.get_visible_rect().size
	print("  window %dx%d, %d x %d units, columns \"%s\"" % [size.x, size.y, units.x, units.y,
		_main.get("_columns")])
	_say_geometry()
	if _saved:
		await _saved_layout()
	else:
		await _first_visit()
	print("")
	if _failures == 0:
		print("columns: %s" % ("a layout kept before the right column loads as it was left"
			if _saved else "the bin's parts and every property in sight, the model keeping its share"))
	else:
		print("columns: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _first_visit() -> void:
	var bin_dock: SideDock = _main.get("_bin_dock")
	var props_dock: SideDock = _main.get("_props_dock")
	var chat_dock: SideDock = _main.get("_chat_dock")
	var wide: bool = _main.get("_columns") == "wide"
	var left: Control = (_main.get("_frame") as Node).get("left")
	var tiles: int = _tiles_in_sight()
	# The left panel: the parts browser's tiles, the model tree its Model tab.
	_check("the left panel shows its Parts, %d of the browser's tiles wholly in sight (%d or more), the model tree its Model tab"
		% [tiles, LEAST_TILES], bin_dock.is_open() and left.is_visible_in_tree()
		and str(left.call("chosen")) == "Parts" and (left.get("tabs") as Dictionary).has("Model")
		and tiles >= LEAST_TILES)
	# The inspector: beside the model where both fit, put away where they
	# take turns, and no rail down either side.
	_check("the inspector is %s, and no rail stands down either side (%s)" % [
		"beside the model" if wide else "put away where the columns take turns", _main.get("_columns")],
		props_dock != null and props_dock.is_open() == wide and not _rail_shown())
	_model_keeps_its_share("the model")
	await _shot("1_first_visit")

	# A part clicked in the model, as a person picks one out; where one
	# column shows at a time, View, Properties brings the inspector out.
	var picked: bool = await _click_a_part()
	_check("a part clicked in the model is selected", picked)
	await _frames(20)
	if props_dock != null and not props_dock.is_open():
		_shell.run("panel_properties")
		await _frames(30)
		_check("View, Properties opens the inspector, %s" % ("beside the parts" if wide
			else "in the left panel's place"), props_dock.is_open() and bin_dock.is_open() == wide)
	var hidden: Array = _fields_out_of_sight()
	_check("with it selected every box of the inspector's is in sight, none behind a scroller%s"
		% ("" if hidden.is_empty() else " (out of sight: %s)" % ", ".join(hidden)),
		_inspector_shown() and hidden.is_empty())
	_model_keeps_its_share("...and the model")
	_say_geometry()
	await _shot("2_part_selected")

	# The assistant turned on, as Settings or the first visit's offer does.
	_main.call("set_assistant", true)
	await _frames(40)
	tiles = _tiles_in_sight()
	_check("the assistant turned on opens down the right (%s)" % _main.get("_columns"),
		chat_dock.is_open() and (_main.get("_chat") as Control).is_visible_in_tree())
	if wide:
		_check("and the parts stay beside it, %d of their tiles in sight" % tiles,
			bin_dock.is_open() and tiles >= LEAST_TILES)
	else:
		_check("and the left panel is put away for it, the inspector too (no rail)", not bin_dock.is_open()
			and not props_dock.is_open() and not _rail_shown())
	_model_keeps_its_share("the model")
	await _shot("3_assistant")

	# View, Properties, as a person picks it from the View menu: the
	# inspector back in the assistant's place.
	_shell.run("panel_properties")
	await _frames(30)
	_check("View, Properties brings the inspector back, the assistant put away, every box in sight",
		props_dock != null and props_dock.is_open() and not chat_dock.is_open()
		and _inspector_shown() and _fields_out_of_sight().is_empty())
	await _shot("4_properties_again")
	# Where they take turns, the inspector closed as it was opened, View,
	# Properties, and the left panel comes back by itself with its parts, the
	# part still selected (the layout's turns: the compact properties that
	# stood under the bin are gone with the bin, the inspector their one place).
	if not wide:
		_shell.run("panel_properties")
		await _frames(30)
	tiles = _tiles_in_sight()
	_check("%s, %d of the parts' tiles in sight, the part still selected" % [
		"the parts beside the inspector" if wide else
		"View, Properties again puts the inspector away and the left panel comes back by itself",
		tiles], bin_dock.is_open() and tiles >= LEAST_TILES and not _builder.selection.is_empty()
		and (wide or not (props_dock.is_open() or chat_dock.is_open())))
	_model_keeps_its_share("...and the model")
	await _shot("4a_bin_and_properties")

	# View, Assistant: a command shows it again, in the inspector's column.
	_shell.run("panel_assistant")
	await _frames(30)
	_check("View, Assistant shows the assistant in the right column",
		chat_dock.is_open() and props_dock != null and not props_dock.is_open())
	# View, Properties: back to them, with them in sight.
	_shell.run("panel_properties")
	await _frames(30)
	_check("View, Properties shows the inspector again, ticked",
		props_dock != null and props_dock.is_open() and _inspector_shown()
		and _shell.ticked("panel_properties") == 1)
	_shell.run("panel_properties")
	await _frames(30)
	_check("and again puts it away, unticked",
		not props_dock.is_open() and not _inspector_shown() and not _shell.ticked("panel_properties") == 1)
	_shell.run("panel_properties")
	await _frames(30)

	# Build your first model, from Help, Take the tour, begun with the
	# assistant in the left panel's place (firstbuild4's tour, merged with
	# redprobes' frame columns): its first step rings its part's tile in the
	# left panel's Parts, which comes back from behind the assistant, its line
	# is the status line's, nothing over the model, and the model keeps its
	# share.
	_shell.run("panel_assistant")
	await _frames(30)
	_shell.run("tour")
	await _frames(5)
	var first: FirstBuild = _shell.first_build
	if not first.is_running():
		var asked: BwDialog = BwDialog.newest()
		if asked != null:
			asked.close(BwDialog.Result.EXTRA if asked.extra_button().visible else BwDialog.Result.PRIMARY)
	await create_timer(SideDock.SLIDE_SECONDS + 0.2).timeout
	await _frames(20)
	# Its first step rings Brick 2 x 4's tile in Parts, in the left column
	# (firstbuild4), and its line is the status line's: not over the model.
	var lit: Control = first.get("lit")
	var below: Rect2 = (_main.get("_over_model") as Control).get_global_rect()
	_check("Build your first model's first step rings its part's tile, beside the model (%s: %s, model %s)"
		% [first.step_name(), lit.get_global_rect() if lit != null else Rect2(), below],
		first.step_name() == "pick" and lit != null and lit.is_visible_in_tree()
		and not below.grow(-2.0).intersects(lit.get_global_rect()))
	_check("...the left panel's Parts back in the assistant's place (%s, the assistant %s)"
		% [left.call("chosen") if bin_dock.is_open() else "put away", "open" if chat_dock.is_open() else "put away"],
		bin_dock.is_open() and not chat_dock.is_open() and str(left.call("chosen")) == "Parts")
	# Its step said on a card beside the glow, in the model's room: clear of
	# the columns that came out for Parts (uxaudit5 item 3).
	var card: Rect2 = first.said().get("card", Rect2())
	var room: Rect2 = _main.call("_model_rect")
	_check("...its card beside the glow, in the model's room, clear of the columns (%s, room %s)"
		% [card, room], card.has_area() and room.grow(1.0).encloses(card))
	_model_keeps_its_share("...and the model")
	await _shot("4b_first_build")
	first.stop()
	await _frames(5)


func _saved_layout() -> void:
	var bin_dock: SideDock = _main.get("_bin_dock")
	var chat_dock: SideDock = _main.get("_chat_dock")
	var props_dock: SideDock = _main.get("_props_dock")
	_check("the parts bin stays folded, as it was left", not bin_dock.is_open())
	_check("the assistant shows, as it was left", chat_dock.is_open())
	await _shot("5_saved_layout")
	_shell.run("panel_properties")
	await _frames(30)
	_check("View, Properties opens the right column on them",
		props_dock != null and props_dock.is_open() and _shell.inspector.is_visible_in_tree())
	_check("the model tree comes out of its fold in its new column",
		_shell.outliner.is_open() and _shell.outliner.is_visible_in_tree())
	# With nothing selected the tree has the column; with a part, its own
	# height, the properties the rest.
	var picked: bool = await _click_a_part()
	await _frames(20)
	var tall: float = _shell.outliner.size.y
	_check("a part selected, the tree keeps the height it was dragged to (%d)" % tall,
		picked and absf(tall - 300.0) <= 1.0)
	var hidden: Array = _fields_out_of_sight()
	_check("and every property is in sight under it%s" % ("" if hidden.is_empty()
		else " (out of sight: %s)" % ", ".join(hidden)), hidden.is_empty())
	_check("the height is kept still", is_equal_approx(float(ShellPrefs.value("tree_height")),
		300.0))
	await _shot("6_saved_properties")


## Each part's tile wholly inside the bin's scroller: what a person sees
## without scrolling. Under the frame, the parts browser's tiles in the left
## panel (PartsDock), as laptop_probe counts them.
func _tiles_in_sight() -> int:
	if _main.get("_frame") != null:
		var dock: Control = _main.call("parts_dock")
		if not dock.is_visible_in_tree():
			return 0
		var grid: Control = dock.call("grid")
		var seen: Rect2 = grid.get_global_rect().intersection(dock.get_global_rect())
		var shown: int = 0
		for cell: Variant in grid.call("visible_cells"):
			var tile := cell as Control
			if tile != null and tile.visible and cell.info != null and seen.encloses(tile.get_global_rect()):
				shown += 1
		return shown
	var scroll: ScrollContainer = _bin._scroll
	if not scroll.is_visible_in_tree():
		return 0
	var window: Rect2 = scroll.get_global_rect()
	var count: int = 0
	for cell: Node in _bin._grid.get_children():
		var tile := cell as Control
		if tile != null and tile.visible and window.encloses(tile.get_global_rect()):
			count += 1
	return count


## The properties' fields a person cannot see without scrolling: each one
## shown and not wholly inside the panel's scroller, or the scroller holding
## more than it shows.
func _fields_out_of_sight() -> Array:
	var out: Array = []
	if _main.get("_frame") != null:
		return _frame_fields_out_of_sight()
	var inspector: Inspector = _shell.inspector
	var scroll: ScrollContainer = inspector._scroll
	if not scroll.is_visible_in_tree():
		return ["the whole panel"]
	var window: Rect2 = scroll.get_global_rect().intersection(Rect2(Vector2.ZERO,
		root.get_visible_rect().size))
	for node: Node in inspector._body.find_children("*", "Control", true, false):
		var field := node as Control
		if not (field is SpinBox or field is Button) or not field.is_visible_in_tree():
			continue
		if not window.grow(0.5).encloses(field.get_global_rect()):
			out.append(_name_of(field))
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	if bar.max_value - bar.page > 1.0:
		out.append("%d units behind the scroller" % (bar.max_value - bar.page))
	return out


func _name_of(field: Control) -> String:
	# A picture alone (an icon button) by its node's name: "" named nothing.
	if field is Button:
		return "\"%s\"" % (field as Button).text if not (field as Button).text.is_empty() else str(field.name)
	var at: int = field.get_index()
	var label := field.get_parent().get_child(at - 1) as Label if at > 0 else null
	return label.text if label != null else field.name


## Under the frame, the inspector's boxes and buttons for the selection a
## person cannot see without scrolling: the card's colour, position and
## rotation, its step, and the actions, each wholly inside the panel's
## scroller and the window. The model's facts under them may scroll on a
## short window (docs/STUDIO_LAYOUT.md: a long panel scrolls). The head's
## own controls stand above the scroller and never scroll (its fold, since
## panelfold on 12-07): each is judged wholly inside the panel and the window.
func _frame_fields_out_of_sight() -> Array:
	var panel: Control = (_main.get("_frame") as Node).get("inspector")
	if panel == null or not panel.is_visible_in_tree():
		return ["the whole panel"]
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var scroll: ScrollContainer = panel.find_child("Scroll", true, false) as ScrollContainer
	var window: Rect2 = scroll.get_global_rect().intersection(screen)
	var whole: Rect2 = panel.get_global_rect().intersection(screen)
	var out: Array = []
	var named: Dictionary = (_main.get("_selection_card") as Control).call("controls_by_name")
	for name: String in ["prop_x", "prop_y", "prop_z", "prop_turn", "prop_tilt", "prop_roll", "prop_colour"]:
		var control := named.get(name) as Control
		if control == null or not control.is_visible_in_tree() or not window.grow(0.5).encloses(control.get_global_rect()):
			out.append(name.trim_prefix("prop_"))
	for node: Node in panel.find_children("*", "Control", true, false):
		var field := node as Control
		if not (field is SpinBox or field is Button) or not field.is_visible_in_tree():
			continue
		var room: Rect2 = window if scroll.is_ancestor_of(field) else whole
		if not room.grow(0.5).encloses(field.get_global_rect()):
			out.append(_name_of(field))
	return out


## Whether the inspector is in sight: the frame's (InspectorPanel), or the
## properties' before it.
func _inspector_shown() -> bool:
	if _main.get("_frame") != null:
		var panel: Control = (_main.get("_frame") as Node).get("inspector")
		return panel != null and panel.is_visible_in_tree()
	return _shell.inspector.is_visible_in_tree()


## Whether a side column's rail stands anywhere: the frame has none.
func _rail_shown() -> bool:
	for name: String in ["_bin_dock", "_props_dock", "_chat_dock"]:
		var dock: SideDock = _main.get(name)
		if dock != null and dock.rail() != null and dock.rail().is_visible_in_tree():
			return true
	return false


## The model's column, where a click lands on the model.
func _model_rect() -> Rect2:
	return _main.call("_model_rect")


## The model's share of the window's width, at least what fit_check.mjs asks
## of a laptop's window (Main.MODEL_SHARE), or half where both columns show
## (Main.BOTH_SHARE).
func _model_keeps_its_share(what: String) -> void:
	var share: float = _model_rect().size.x / root.get_visible_rect().size.x
	_check("%s keeps %d%% of the width, %d units (%s)" % [what, floori(share * 100.0),
		_model_rect().size.x, _main.get("_columns")],
		share >= (0.5 if _main.get("_columns") == "wide" else 0.6))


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
	var stack: Control = _main.get("_stack")
	var parts: Array = []
	for section: Control in (stack as PanelStack).sections():
		parts.append("%s %d" % [section.name if section.name != "" else section.get_class(),
			section.size.y])
	print("    left column %d x %d: %s" % [stack.size.x, stack.size.y, ", ".join(parts)])
	print("    bin grid %d x %d, %d across" % [_bin._scroll.size.x, _bin._scroll.size.y,
		_bin._grid.columns])
	var side: Variant = _main.get("_side")
	if side is PanelStack:
		parts = []
		for section: Control in (side as PanelStack).sections():
			parts.append("%s %d" % [section.get_class(), section.size.y])
		print("    right column %d x %d: %s" % [(side as Control).size.x,
			(side as Control).size.y, ", ".join(parts)])
	var scroll: ScrollContainer = _shell.inspector._scroll
	print("    properties scroller %d tall, holding %d" % [scroll.size.y,
		scroll.get_v_scroll_bar().max_value])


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
