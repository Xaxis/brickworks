## A panel's stacked regions split by one handle (splitpanel, 12-09; BwSplit;
## docs/APP_DESIGN_SYSTEM.md "Splits"). The owner: the colours under Parts
## could not be made taller, and All colours was a second picker apart.
## Drives, by the pointer and the keys as a person does:
##   - the Parts panel's colours: out of the box two rows of ten; dragged
##     down to one row (the colour in use first, then those last used);
##     further, folded to their header; a double-click back to two rows;
##     dragged up, more rows, then the whole ColourPicker in place with its
##     search and groups; a colour taken there stays lit, the picker kept;
##     All colours grows them to the panel's height and back;
##   - the handle by the keys: Tab-focusable, Up/Down 16, Enter folds;
##   - each region kept at its least; a height swept across the picker's
##     threshold settles at once (no layout loop: the split lays out once);
##   - the inspector's selection over the model's facts: dragged, folded by
##     the chevron, the facts alone and whole with nothing selected;
##   - remembered: shell.cfg holds each split, and a split made again (as at
##     the next start) lays out from it.
##
##   godot --path . --resolution 1440x900 --script src/dev/splitpanel_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh splitpanel_probe --pictures=DIR
##   PROBE_SIZE=1180x820 tools/probe.sh splitpanel_probe --pictures=DIR
##
## --pictures=DIR (not --out, the app's export): WxH_dark_parts_default,
## _parts_one_row, _parts_picker, _inspector, and the same _light.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = "user://splitpanel"
var _tag: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	_tag = "%dx%d" % [size.x, size.y]
	print("splitpanel: a %s window" % _tag)
	var dock: PartsDock = _main.call("parts_dock")
	var split: BwSplit = dock.colours_split() if dock != null else null
	_check("the Parts panel's colours are a split's second region", split != null and split.is_visible_in_tree())
	if split == null or not split.is_visible_in_tree():
		_finish()
		return
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		var tag: String = "dark" if dark else "light"
		print("\n%s" % tag)
		if dark:
			await _parts(dock, split, tag)
			await _inspector(tag)
		else:
			await _pictures_again(dock, split, tag)
	BwTheme.set_dark(self, true)
	await _kept(dock, split)
	_finish()


## The Parts panel's colours, every way a person sizes them.
func _parts(dock: PartsDock, split: BwSplit, tag: String) -> void:
	var handle: Control = split.handle()
	var builder: Builder = _main.get("_builder")
	builder.clear_selection()
	split.reset(false)
	await _settle()
	var grid: GridContainer = dock.find_child("PaletteColours", true, false) as GridContainer
	_check("out of the box: two rows of ten (%d swatches, %.0f tall)" % [grid.get_child_count(), split.second_tall()],
		grid.visible and grid.get_child_count() == 20 and grid.columns == 10
		and absf(split.second_tall() - split.default_tall) < 1.0)
	var line: Rect2 = handle.get_global_rect()
	_check("the handle is the one line over the colours, the panel's width (%s)" % [line],
		absf(line.size.y - BwSplit.LINE) < 0.1 and line.size.x >= dock.size.x - 1.0)
	_check("...a resize cursor over it", handle.mouse_default_cursor_shape == Control.CURSOR_VSIZE)
	var rest: Color = handle.get_theme_color(&"line", &"SplitHandle")
	var lit: Color = handle.get_theme_color(&"line_hover", &"SplitHandle")
	_check("...in the line role, a little stronger lit (%s, %s)" % [rest, lit],
		rest == BwTokens.colour("line", BwTheme.dark) and lit == BwTokens.colour("line_strong", BwTheme.dark))
	var grip: Rect2 = handle.call("grip_rect")
	var grip_box: StyleBox = handle.get_theme_stylebox(&"grip", &"SplitHandle")
	_check("...its grip a short bar in its middle, always there (%s; %s)" % [grip, grip_box],
		grip_box is StyleBoxFlat and absf(grip.size.x - 24.0) < 0.5 and absf(grip.size.y - 3.0) < 0.5
		and absf(grip.get_center().x - handle.size.x * 0.5) <= 1.0
		and (grip_box as StyleBoxFlat).bg_color == BwTokens.colour("line_strong", BwTheme.dark))
	await _hover(line.get_center() + Vector2(0, 3))
	_check("...lit under the pointer 3 units below it (its reach)", bool(handle.call("lit")))
	await _shot(tag + "_parts_default")
	# Down to one row: the app's one row (PartsBin.common_row), the colour
	# in use first where it is not among the Common ten (uxaudit6 item 8).
	SimpleTray.used_colour(1)
	SimpleTray.used_colour(14)
	builder.held_color = 28
	await _drag(handle, split.second_tall() - split.least_second)
	await _settle()
	var first: Control = grid.get_child(0) as Control if grid.get_child_count() > 0 else null
	_check("dragged down to its least: one row of ten (%d), %.0f tall of least %.0f" % [grid.get_child_count(),
		split.second_tall(), split.least_second], grid.get_child_count() == 10
		and absf(split.second_tall() - split.least_second) < 1.5)
	var order: Array[String] = []
	for swatch: Node in grid.get_children().slice(0, 3):
		order.append(str(swatch.name))
	_check("...the colour in use first, then the Common colours in their order (%s)" % ", ".join(order),
		order == ["Colour28", "Colour0", "Colour15"])
	await _shot(tag + "_parts_one_row")
	# Further down: folded to its header; the parts above have the room.
	var parts_tall: float = split.first().size.y
	await _drag(handle, split.least_second)
	_check("...further: folded to its header (%.0f tall, %s), no swatches" % [split.second_tall(),
		split.is_folded()], split.is_folded() and not grid.visible
		and absf(split.second_tall() - split.fold_tall) < 1.5)
	_check("...the parts above taller by as much (%.0f to %.0f)" % [parts_tall, split.first().size.y],
		split.first().size.y > parts_tall + 10.0)
	# A double-click: back to two rows.
	await _double_click(handle.get_global_rect().get_center())
	await _settle()
	_check("a double-click puts it back: two rows, opened (%.0f)" % split.second_tall(),
		not split.is_folded() and grid.get_child_count() == 20)
	# Up: more rows, then the picker in place.
	await _drag(handle, -(PartsDock.PICKER_FROM - split.second_tall() - 60.0))
	await _settle()
	_check("dragged up a little: more rows (%d swatches at %.0f)" % [grid.get_child_count(), split.second_tall()],
		grid.visible and grid.get_child_count() > 20)
	await _drag(handle, -(split.most_second() - split.second_tall()))
	await _settle()
	var picker: ColourPicker = dock.docked_picker()
	_check("dragged up to the panel's top: the whole picker in the colours' place (%.0f tall of %.0f)" % [
		split.second_tall(), split.most_second()], picker != null and picker.is_visible_in_tree()
		and not grid.visible and absf(split.second_tall() - split.most_second()) < 1.5)
	if picker != null:
		var search: LineEdit = picker.search_field()
		_check("...its search, and its kinds (%s)" % [_headings(picker)], search != null
			and search.is_visible_in_tree() and _headings(picker).has(tr("Solid")))
		_check("...the one ColourPicker the inspector's All colours shows", picker is ColourPicker
			and _main.get("_colour_picker") == picker)
		_check("...wholly inside the panel", split.get_global_rect().grow(1.0).encloses(picker.get_global_rect()))
		# Never a colour's name cut (the lead, 12-09: "Light Bluish ...").
		var cut: Array[String] = []
		var tiles: int = 0
		for one: Node in picker.find_children("*", "Button", true, false):
			if one is ColourPicker.Tile and (one as Control).is_visible_in_tree():
				tiles += 1
				if not (one as ColourPicker.Tile).name_whole():
					cut.append((one as Control).accessibility_name)
		_check("...every colour's name whole under its swatch (%d swatches; cut: %s)" % [tiles, ", ".join(cut)],
			tiles > 20 and cut.is_empty())
		_check("...the parts keep their least above (%.0f of %.0f)" % [split.first().size.y, split.least_first],
			split.first().size.y >= split.least_first - 1.0)
		await _shot(tag + "_parts_picker")
		# A colour taken there: in hand, lit, the picker kept. Its tile in
		# sight (the part's own row first; swatch() gives the kinds' one,
		# lower down).
		var yellow: Control = picker.find_child("part_colour_14", true, false) as Control
		if yellow == null or not yellow.is_visible_in_tree():
			yellow = picker.swatch(14)
		var scroll: ScrollContainer = picker.find_child("colour_scroll", true, false) as ScrollContainer
		if yellow != null and scroll != null:
			scroll.ensure_control_visible(yellow)
			await _frames(4)
		if yellow != null:
			await _click_at(yellow.get_global_rect().get_center())
			await _settle()
		_check("a colour clicked in it is in hand (%d), the picker kept" % builder.held_color,
			builder.held_color == 14 and dock.docked_picker() == picker and picker.is_visible_in_tree())
	# All colours: back as before, and to the full again.
	split.reset()
	await _settle()
	var all: Button = dock.controls_by_name().get("parts_all_colours")
	await _click_at(all.get_global_rect().get_center())
	await _settle()
	_check("All colours grows them in place to the panel's height, the picker there, no popover",
		dock.docked_picker() != null and absf(split.second_tall() - split.most_second()) < 1.5
		and BwPopover.current() == null and all.button_pressed)
	var keys_in: Control = root.gui_get_focus_owner()
	_check("...the keys in its search (%s)" % [keys_in.name if keys_in != null else "none"],
		keys_in != null and keys_in == dock.docked_picker().search_field())
	await _click_at(all.get_global_rect().get_center())
	await _settle()
	_check("All colours again: back to two rows (%.0f)" % split.second_tall(), dock.docked_picker() == null
		and grid.get_child_count() == 20 and not all.button_pressed)
	# The colours' command (Shift+C's) with nothing selected: in place too.
	_main.call("_colours_for_parts")
	await _settle()
	_check("the colours' command grows them in place too", dock.docked_picker() != null and BwPopover.current() == null)
	split.reset()
	await _settle()
	# The keys.
	handle.grab_focus()
	var was: float = split.second_tall()
	await _key(KEY_UP)
	_check("Up on the focused handle: 16 taller (%.0f to %.0f)" % [was, split.second_tall()],
		absf(split.second_tall() - was - BwSplit.STEP) < 0.5)
	await _key(KEY_DOWN)
	_check("Down: 16 shorter (%.0f)" % split.second_tall(), absf(split.second_tall() - was) < 0.5)
	await _key(KEY_ENTER)
	_check("Return folds it", split.is_folded())
	await _key(KEY_ENTER)
	_check("Return again opens it at its height (%.0f)" % split.second_tall(), not split.is_folded()
		and absf(split.second_tall() - was) < 0.5)
	_check("Tab reaches the handle (focus_mode all), a splitter named \"%s\"" % handle.accessibility_name,
		handle.focus_mode == Control.FOCUS_ALL and not handle.accessibility_name.is_empty())
	# The fold's chevron.
	var fold: Button = dock.controls_by_name().get("fold_parts_colours")
	await _click_at(fold.get_global_rect().get_center())
	await _settle()
	_check("the colours' chevron folds them", split.is_folded())
	await _click_at(fold.get_global_rect().get_center())
	await _settle()
	_check("...and opens them", not split.is_folded())
	# A sweep across the picker's threshold: each height lays out once.
	# Counted: the split laying out again, and the panel or the colours
	# resized, with nothing asked (a fit that undoes itself, gdscript-traps).
	var laid: Array[int] = [0]
	var count := func(_tall: float) -> void: laid[0] += 1
	var bump := func() -> void: laid[0] += 1
	split.laid.connect(count)
	dock.resized.connect(bump)
	split.second().resized.connect(bump)
	split.second().minimum_size_changed.connect(bump)
	var loops: Array[String] = []
	var tall: float = split.least_second
	while tall <= split.most_second():
		split.set_second_tall(tall, false)
		await _frames(3)
		laid[0] = 0
		await _frames(6)
		if laid[0] > 0:
			loops.append("%.0f: %d" % [tall, laid[0]])
		tall += 12.0
	split.laid.disconnect(count)
	dock.resized.disconnect(bump)
	split.second().resized.disconnect(bump)
	split.second().minimum_size_changed.disconnect(bump)
	_check("a sweep of heights, the picker's threshold among them, each settles at once (%s)" % ", ".join(loops),
		loops.is_empty())
	split.reset()
	await _settle()


## The inspector: the selection over the model's facts.
func _inspector(tag: String) -> void:
	var frame: Node = _main.get("_frame")
	var inspector: Control = frame.get("inspector") if frame != null else null
	# Under 1350 the sides take turns: the inspector opened as a person opens
	# it from its rail (Ctrl+], View › Panels › Right panel).
	if inspector == null or not inspector.is_visible_in_tree():
		_shell().run("panel_right")
		await _settle()
		inspector = frame.get("inspector") if frame != null else null
	_check("the inspector in sight", inspector != null and inspector.is_visible_in_tree())
	var split: BwSplit = inspector.call("model_split") if inspector != null else null
	_check("the inspector's selection and the model's facts are a split", split != null)
	if split == null:
		return
	var builder: Builder = _main.get("_builder")
	builder.clear_selection()
	await _settle()
	var facts: Control = inspector.find_child("Facts", true, false) as Control
	_check("nothing selected: the facts alone and whole, no handle", not split.handle().visible
		and facts.is_visible_in_tree() and not split.first().visible)
	var world: BrickWorld = _main.get("_world")
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		if brick is BrickWorld.Brick:
			builder.select_brick((brick as BrickWorld.Brick).id, false)
			break
	await _settle()
	split.reset(false)
	await _settle()
	var handle: Control = split.handle()
	_check("a part selected: its card over the facts, the handle between (%.0f tall)" % split.second_tall(),
		handle.is_visible_in_tree() and split.first().visible and facts.is_visible_in_tree()
		and absf(split.second_tall() - split.default_tall) < 1.0)
	# The selection comes whole first (reds4, 12-09: at 1280 x 720 the facts'
	# whole height put Clone, Hide and Delete behind the card's scroller): the
	# facts whole where the card leaves them the room, else the room it
	# leaves, its every box in sight above them and the rest of the facts in
	# their own scroll.
	var card: ScrollContainer = split.first() as ScrollContainer
	var card_whole: bool = card.get_v_scroll_bar().max_value - card.get_v_scroll_bar().page <= 1.0
	var facts_whole: bool = split.second().get_global_rect().grow(0.5).encloses(facts.get_global_rect())
	_check("...out of the box the selection's card whole (%s) and the facts %s (%s in %s)" % [
		card_whole, "wholly in their region" if facts_whole else "in the room it leaves, scrolling",
		facts.get_global_rect(), split.second().get_global_rect()],
		card_whole and (facts_whole or absf(split.first().size.y
			- (card.get_child(0) as Control).get_combined_minimum_size().y) <= 1.0))
	var was: float = split.second_tall()
	await _drag(handle, -60.0)
	_check("dragged up 60: the facts 60 taller (%.0f to %.0f)" % [was, split.second_tall()],
		absf(split.second_tall() - was - 60.0) < 2.0)
	var fold: Button = inspector.call("controls_by_name").get("fold_inspector_model")
	_check("...the facts' chevron in sight with the part still selected", fold != null)
	if fold == null:
		return
	await _click_at(fold.get_global_rect().get_center())
	await _settle()
	_check("its chevron folds the facts to their title (%.0f)" % split.second_tall(), split.is_folded()
		and not facts.visible and absf(split.second_tall() - split.fold_tall) < 1.5)
	await _shot(tag + "_inspector_folded")
	await _click_at(fold.get_global_rect().get_center())
	await _settle()
	split.reset()
	await _settle()
	await _shot(tag + "_inspector")
	builder.clear_selection()
	await _settle()
	# Where the sides take turns the inspector folded the left panel: the
	# Parts panel back, as a person brings it back, for the pictures after.
	var left: Control = frame.get("left") if frame != null else null
	if left != null and not left.is_visible_in_tree():
		_shell().run("panel_left")
		await _settle()


## The light theme's pictures of the same states.
func _pictures_again(dock: PartsDock, split: BwSplit, tag: String) -> void:
	_main.get("_builder").clear_selection()
	split.reset(false)
	await _settle()
	await _shot(tag + "_parts_default")
	split.set_second_tall(split.least_second, false)
	await _settle()
	await _shot(tag + "_parts_one_row")
	split.grow_full(false)
	await _settle()
	_check("light: the picker in place", dock.docked_picker() != null)
	await _shot(tag + "_parts_picker")
	split.reset(false)
	await _settle()
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		if brick is BrickWorld.Brick:
			builder.select_brick((brick as BrickWorld.Brick).id, false)
			break
	await _settle()
	await _shot(tag + "_inspector")
	builder.clear_selection()
	await _settle()


## Kept: shell.cfg holds each split, and one made again lays out from it.
func _kept(dock: PartsDock, split: BwSplit) -> void:
	split.set_second_tall(150.0)
	split.fold(true)
	await _settle()
	if not ShellPrefs.keeps():
		print("  (no data folder of its own: what is kept is not read back)")
		return
	var file := ConfigFile.new()
	var read: bool = file.load(ShellPrefs.WHERE) == OK
	var kept: Variant = (file.get_value("shell", "splits", {}) as Dictionary).get("parts_colours") if read else null
	_check("kept in shell.cfg: the colours 150 tall, folded (%s)" % [kept], kept is Array
		and absf(float(kept[0]) - 150.0) < 0.5 and bool(kept[1]))
	# The next start: the settings read again, a split of the same id made.
	ShellPrefs._loaded = false
	var again: BwSplit = BwSplit.make("parts_colours", Control.new(), Control.new(), 96.0, "Colours")
	again.size = Vector2(280.0, 600.0)
	root.add_child(again)
	await _frames(3)
	_check("...a split made again (the next start) is folded at 150 (%.0f, %s)" % [again.asked_tall(),
		again.is_folded()], absf(again.asked_tall() - 150.0) < 0.5 and again.is_folded())
	again.queue_free()
	split.reset()
	await _settle()


func _shell() -> Shell:
	return _main.get("_shell")


func _headings(picker: ColourPicker) -> PackedStringArray:
	var out: PackedStringArray = []
	for label: Node in picker.find_children("*", "Label", true, false):
		if (label as Label).theme_type_variation == &"SectionHeader":
			out.append((label as Label).text)
	return out


## The handle pressed, moved [param by] down (up when negative) in steps, and
## let go, as a hand drags it.
func _drag(handle: Control, by: float) -> void:
	var from: Vector2 = handle.get_global_rect().get_center()
	await _hover(from)
	_button(from, true)
	await _frames(2)
	for step: int in range(1, 9):
		var at: Vector2 = from + Vector2(0.0, by * step / 8.0)
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(move)
		await _frames(2)
	_button(from + Vector2(0.0, by), false)
	await _settle()


func _hover(at: Vector2) -> void:
	Input.warp_mouse(at)
	await _frames(3)
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move)
	await _frames(3)


func _button(at: Vector2, down: bool, twice: bool = false) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = down
	press.double_click = twice
	press.position = at
	press.global_position = at
	press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(press)


func _click_at(at: Vector2) -> void:
	await _hover(at)
	_button(at, true)
	await process_frame
	_button(at, false)
	await process_frame


func _double_click(at: Vector2) -> void:
	await _click_at(at)
	_button(at, true, true)
	await process_frame
	_button(at, false)
	await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		root.push_input(key)
		await process_frame
	await _frames(3)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join("%s_%s.png" % [_tag, name]))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("splitpanel probe: every stacked region splits by one handle, the colours grow into the picker")
	else:
		print("splitpanel probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
