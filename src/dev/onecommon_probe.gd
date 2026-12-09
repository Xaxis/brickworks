## One Common in every colour picker, Recent whole, the colour in use leading
## (sideways, 12-09). uxaudit6 item 8 put the app's Common twenty first in
## every picker; tabpaint's own Common under Recent stayed, and a local named
## like its switch read as on: every picker listed Common twice and Recent
## cut to four.
##
##   godot --path . --resolution 1440x900 --script src/dev/onecommon_probe.gd -- --pictures=DIR
##   tools/probe.sh onecommon_probe --pictures=@out
##
## At a desk, dark then light: eight colours taken before (Recent), one part
## of the car selected, the inspector's All colours: one "Common", first,
## the twenty in their order; Recent all eight under it. A colour out of the
## twenty (Medium Nougat) taken there paints the part; All colours again:
## Common leads with it, still one Common. Undo. --pictures=DIR keeps each.
extends SceneTree

## Taken before, newest last: none of them among the Common twenty.
const TAKEN: Array[int] = [26, 191, 226, 85, 323, 212, 30, 84]

var _failures: int = 0
var _main: Node
var _out: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = true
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
	var library: PartLibrary = _main.get("_library")
	for _n: int in 900:
		if library.search_ready():
			break
		await process_frame
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	print("onecommon: a %s window, %d parts" % [DisplayServer.window_get_size(), world.brick_count()])
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		var theme: String = "dark" if dark else "light"
		print("\n%s" % theme)
		await _desk(theme)
	BwTheme.set_dark(self, true)
	_finish()


func _desk(theme: String) -> void:
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var shell: Shell = _main.get("_shell")
	var library: PartLibrary = _main.get("_library")
	builder.empty_hand()
	shell.run("mode_select")
	SimpleTray.clear()
	for code: int in TAKEN:
		SimpleTray.used_colour(code)
	var shown: int = 0
	for code: int in TAKEN:
		var colour: PartLibrary.BrickColor = library.colors.get(code)
		if colour != null and PartsBin._in_any_group(colour):
			shown += 1
	# One part of the car, in a colour of the twenty.
	var part: BrickWorld.Brick = null
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		if brick is BrickWorld.Brick and PartsBin.COMMON.has((brick as BrickWorld.Brick).color_code) \
				and not builder.is_locked((brick as BrickWorld.Brick).id):
			part = brick
			break
	if not _check("a part of the car in a common colour (%s)" % [part.part_id if part != null else "none"], part != null):
		return
	var own: int = part.color_code
	builder.clear_selection()
	builder.select_brick(part.id, false)
	await _settle()
	var picker: ColourPicker = await _open_all(theme + "_1_all_colours")
	if picker == null:
		return
	var titles: Array[Node] = picker.find_children("CommonTitle", "", true, false)
	var common: Array[int] = _codes_after(titles[0] as Control) if not titles.is_empty() else []
	_check("one Common (%d), the first list, the twenty in their order (%s)" % [titles.size(), str(common.slice(0, 6))],
		titles.size() == 1 and (titles[0] as Control).get_index() == 0 and common == PartsBin.COMMON)
	var recent: Array[int] = _codes_after(_heading(picker, tr("Recent")))
	var newest: Array[int] = TAKEN.duplicate()
	newest.reverse()
	_check("Recent whole: the %d taken, newest first (%s)" % [shown, str(recent)],
		recent.size() == shown and shown > ColourPicker.RECENT_ROW and recent == newest.slice(0, shown))
	# Scrolled to Recent, as a person scrolls the list to it: its picture.
	var recent_title: Control = _heading(picker, tr("Recent"))
	var list: ScrollContainer = picker.get("_scroll") as ScrollContainer
	if recent_title != null and list != null:
		var holder: Node = recent_title.get_parent()
		if recent_title.get_index() + 1 < holder.get_child_count():
			list.ensure_control_visible(holder.get_child(recent_title.get_index() + 1) as Control)
		list.ensure_control_visible(recent_title)
		await _frames(4)
		await _shot(theme + "_1b_all_colours_recent")
		list.scroll_vertical = 0
		await _frames(4)
	# Medium Nougat, out of the twenty, taken there: it paints the part.
	var nougat: Control = picker.swatch(84)
	if nougat != null:
		var scroll: ScrollContainer = picker.get("_scroll") as ScrollContainer
		if scroll != null:
			scroll.ensure_control_visible(nougat)
		await _frames(4)
		await _click(nougat)
		await _settle()
	_check("Medium Nougat in it paints the part (%d, was %d)" % [part.color_code, own], part.color_code == 84)
	BwPopover.close_any()
	await _settle()
	builder.clear_selection()
	builder.select_brick(part.id, false)
	await _settle()
	picker = await _open_all(theme + "_2_all_colours_nougat")
	if picker != null:
		titles = picker.find_children("CommonTitle", "", true, false)
		common = _codes_after(titles[0] as Control) if not titles.is_empty() else []
		_check("All colours again: one Common (%d), led by the colour in use (%s)" % [titles.size(),
			str(common.slice(0, 4))], titles.size() == 1 and not common.is_empty() and common[0] == 84
			and common.slice(1) == PartsBin.COMMON)
		BwPopover.close_any()
		await _settle()
	builder.undo()
	await _settle()
	_check("Undo: its own colour back (%d)" % part.color_code, part.color_code == own)
	builder.clear_selection()
	await _settle()


## The inspector's All colours pressed by the pointer: the one picker.
func _open_all(shot: String) -> ColourPicker:
	var card: Control = _main.get("_selection_card")
	var all: Button = card.call("controls_by_name").get("inspect_all_colours") if card != null else null
	if not _check("the inspector's All colours in sight", all != null and all.is_visible_in_tree()):
		return null
	await _click(all)
	await _settle()
	var picker: ColourPicker = _main.get("_colour_picker")
	if not _check("it opens the one picker", picker != null and picker.is_visible_in_tree()):
		return null
	await _shot(shot)
	return picker


## The heading saying [param words] in the picker's lists, or null.
func _heading(picker: ColourPicker, words: String) -> Control:
	for label: Node in picker.find_children("*", "Label", true, false):
		if (label as Label).text == words and (label as Label).theme_type_variation == &"SectionHeader":
			return label as Control
	return null


## The colours of the list right after [param heading], in order.
func _codes_after(heading: Control) -> Array[int]:
	var out: Array[int] = []
	if heading == null:
		return out
	var holder: Node = heading.get_parent()
	if heading.get_index() + 1 >= holder.get_child_count():
		return out
	for tile: Node in holder.get_child(heading.get_index() + 1).get_children():
		var called: String = str(tile.name)
		if called.begins_with("swatch_"):
			out.append(int(called.trim_prefix("swatch_")))
	return out


func _click(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	Input.warp_mouse(at)
	await _frames(3)
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move)
	await _frames(2)
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = at
		press.global_position = at
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(press)
		await process_frame


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var size: Vector2i = DisplayServer.window_get_size()
	var path: String = ProjectSettings.globalize_path(_out.path_join("%dx%d_%s.png" % [size.x, size.y, name]))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _finish() -> void:
	print("")
	if _failures == 0:
		print("onecommon probe: one Common, Recent whole, the colour in use leading")
	else:
		print("onecommon probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
