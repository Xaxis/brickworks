## The studio's frame in Full, as a person meets it (studioshell, 12-06):
## pictures of it with nothing selected and with a part selected, and the
## checks that the new frame keeps its promises.
##
##   godot --path . --resolution 1280x800 --script src/dev/studioshell_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1920x1080 tools/probe.sh studioshell_probe --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh studioshell_probe --pictures=DIR --phone
##
## The first visit's car on its baseplate, the first screen put away, Full
## chosen; then one of the car's parts selected. --pictures=DIR (not --out,
## the app's own export) takes a picture of each. --phone lays it out for a
## finger.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = "user://studioshell"
var _phone: bool = false
var _tag: String = ""
var _big: String = ""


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
		elif arg.begins_with("--tag="):
			_tag = arg.trim_prefix("--tag=")
		elif arg.begins_with("--big="):
			_big = arg.trim_prefix("--big=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	_phone = OS.get_cmdline_user_args().has("--phone")
	if _phone:
		Phone._on = 1
		Phone._wide = false
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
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
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	var tag: String = _tag if not _tag.is_empty() else "%dx%d" % [size.x, size.y]
	print("studioshell: a %d x %d window%s" % [size.x, size.y, ", laid out for a finger" if _phone else ""])
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	_check("the model is on the screen (%d parts)" % world.brick_count(), world.brick_count() > 0)
	var frame: Node = _main.get("_frame")
	var shell: Shell = _main.get("_shell")
	if not _phone:
		_check("the studio's frame is mounted", frame != null)
	if frame != null:
		var rail: Control = frame.get("rail")
		_check("the tool rail is in sight", rail != null and rail.is_visible_in_tree())
		var making: Control = frame.get("make_tools")
		var room: float = (_main.get("_over_model") as Control).size.y
		var tall_window: bool = get_root().size.y >= 720
		_check("...its tools named under their pictures in a window 720 or more tall (%s; %.0f with words in %.0f, window %d)"
			% ["named" if not bool(rail.get("_compact")) else "pictures alone",
				float(rail.get("labelled_tall")), room, get_root().size.y],
			bool(rail.get("_compact")) != tall_window)
		_check("...and the rail inside the model's room (%s in %.0f)" % [str(rail.get_global_rect()), room],
			rail.size.y + 12.0 <= room)
		# The least used folded under More: its flyout lists them, each a
		# command with its key; one chosen there runs as the rail's own do.
		var named_tools: Dictionary = rail.call("controls_by_name")
		var more: Button = named_tools.get("tool_more")
		var labelled: int = 0
		for name: String in named_tools:
			if name != "tool_more":
				labelled += 1
		_check("...%d tools on it and More for the rest" % labelled,
			labelled >= 8 and labelled <= 10 and more != null and more.is_visible_in_tree())
		if more != null:
			more.pressed.emit()
			await _settle()
			named_tools = rail.call("controls_by_name")
			var measure: Button = named_tools.get("tool_measure")
			_check("...More's flyout holds Measure, Mirror and Make submodel",
				measure != null and measure.is_visible_in_tree() and named_tools.has("tool_mirror")
				and named_tools.has("tool_make_submodel"))
			await _shot(tag + "_0_more_tools")
			BwPopover.close_any()
			await _settle()
		var viewing: Control = frame.get("view_tools")
		_check("...clear of the making tools at the model's foot (%s, %s)" % [rail.get_global_rect(),
			making.get_global_rect()], not rail.get_global_rect().intersects(making.get_global_rect()))
		_check("the making tools clear of the view's (%s, %s)" % [making.get_global_rect(),
			viewing.get_global_rect()], not making.get_global_rect().intersects(viewing.get_global_rect()))
		_check("the old bar of pictures is not", shell.toolbar == null or not shell.toolbar.is_visible_in_tree())
		var bin: Node = _main.get("_bin")
		var side: Node = _main.get("_side")
		var colours: Control = bin.get("colours")
		_check("the colours are down the right, not under the parts",
			colours != null and side != null and side.is_ancestor_of(colours))
		_check("no compact properties under the parts", _main.get("_bin_props") == null)
		var browser: Control = _main.call("parts_dock")
		var slot: Control = _main.get("_parts_slot")
		_check("the parts browser (partsdock) fills the left column, the old bin out of sight",
			browser != null and browser.is_visible_in_tree() and slot != null and slot.is_ancestor_of(browser)
			and not (bin as Control).is_visible_in_tree())
		var props_dock: SideDock = _main.get("_props_dock")
		_check("with nothing selected, the properties' column is folded and the model has the room",
			props_dock != null and not props_dock.is_open())
		var bar: ModelBar = _main.get("_bar")
		_check("the model is a tab in the top bar", bar.tabs != null and bar.tabs.is_visible_in_tree())
		_check("the top bar is slim: %d units tall" % roundi(bar.size.y), bar.size.y <= 64.0)
	await _shot(tag + "_1_nothing_selected")
	var bricks: Array = world.bricks()
	if not bricks.is_empty():
		# The highest part, in sight from the view a model opens with (the
		# car's roof), not one inside it.
		var chosen: Variant = bricks[0]
		for brick: Variant in bricks:
			if brick.transform.origin.y > chosen.transform.origin.y:
				chosen = brick
		var began: int = Time.get_ticks_usec()
		builder.select_brick(chosen.id, false)
		await process_frame
		var took: float = (Time.get_ticks_usec() - began) / 1000.0
		print("  measure select_to_frame_ms %.2f" % took)
		await _settle()
		_check("one part selected", builder.selection.size() == 1)
		if frame != null:
			var bar: Control = frame.get("selection_bar")
			_check("the selection's bar is in sight beside it", bar != null and bar.is_visible_in_tree())
			if bar != null and bar.is_visible_in_tree():
				var seen: Variant = bar.call("_on_screen", _main.call("_selection_bounds"))
				var covers: bool = seen != null and bar.get_global_rect().intersects(seen as Rect2)
				_check("...and not over the selection (%s, bar %s)" % [str(seen), str(bar.get_global_rect())],
					seen != null and not covers)
			var props: SideDock = _main.get("_props_dock")
			_check("what is selected is in sight down the right", props != null and props.is_open())
			var card: Control = _main.get("_selection_card")
			var named: Dictionary = card.call("controls_by_name") if card != null else {}
			_check("...as the selection card: its name, colour swatches and place fields, the old panel out of sight",
				card != null and card.is_visible_in_tree() and named.has("prop_x")
				and not shell.inspector.is_visible_in_tree())
			# No prose down the right: the tree's line of how and the colour
			# grid's note out of sight, the grid itself until All asks.
			var tree_hint: Control = shell.outliner.get("_hint")
			var colour_note: Control = _main.get("_bin").get("_colour_note")
			var grid: Control = _main.get("_bin").get("colours")
			_check("...and no prose: the tree's hint, the colours' note and the full grid out of sight",
				(tree_hint == null or not tree_hint.is_visible_in_tree())
				and (colour_note == null or not colour_note.is_visible_in_tree())
				and not grid.is_visible_in_tree())
			var toast: Control = frame.get("toast")
			var toast_words: Label = frame.get("_toast_words")
			_check("...and no note of keys over the model on a click (the status says \"%s\")"
				% (_main.get("_bar") as ModelBar).status_text(),
				toast == null or not toast.visible or not toast_words.text.contains("selected"))
			if named.has("inspect_all_colours"):
				var palette: Control = _main.get("_bin").get("_palette_scroll")
				var search: Control = _main.get("_bin").get("_colour_find")
				(named["inspect_all_colours"] as Button).pressed.emit()
				await _settle()
				var popover: Node = palette.get_parent()
				while popover != null and not popover is BwPopover:
					popover = popover.get_parent()
				_check("All in the card's colour opens every colour and its search in a popover (%.0f tall)"
					% palette.size.y, popover != null and palette.is_visible_in_tree() and palette.size.y > 100.0
					and search.is_visible_in_tree() and not grid.is_visible_in_tree())
				await _shot(tag + "_3_all_colours")
				(named["inspect_all_colours"] as Button).pressed.emit()
				await _settle()
				_check("...and pressed again puts it away, the grid back in the bin's section",
					not palette.is_visible_in_tree() and grid.is_ancestor_of(palette))
		await _shot(tag + "_2_part_selected")
		# A phone: what is selected in a sheet from its bar beside the part.
		if _phone:
			var phone_bar: Control = _main.get("_phone_selection_bar")
			_check("a phone has the bar beside the selection, with Properties",
				phone_bar != null and phone_bar.is_visible_in_tree()
				and phone_bar.find_child("selection_inspect", true, false) != null)
			_main.call("_inspect_on_phone")
			await _settle()
			var sheets: Array = BwDialog.open_now()
			var card: Control = sheets[-1].find_child("SelectionCard", true, false) if not sheets.is_empty() else null
			_check("...which opens the selection card in a sheet (%d up)" % sheets.size(),
				card != null and card.is_visible_in_tree())
			await _shot(tag + "_3_selection_sheet")
			if not sheets.is_empty():
				sheets[-1].close(BwDialog.Result.DISMISSED)
				await _settle()
	if not _big.is_empty() and frame != null:
		await _timing(frame)
	await _finish()


## The frame's cost on a big set (--big=PATH, the 2,000-part Pet Shop
## 10218-1), opened as File, Open opens it, a part selected. A frame of the
## big set is the app's drawing and work, tens of ms on a shared GPU, the
## same with or without the frame, so the frame's own share is timed
## directly: its work in each frame of an orbit (the selection's bar placed
## again), on a selection (the bar measured and placed, the rail lit), and on
## each edit (the tab's dot, Undo and Redo); then the properties' column
## opened, the call and its first frame beside an idle frame's, and another
## part selected, the whole of the app's answer as it is.
func _timing(frame: Node) -> void:
	var bar: ModelBar = _main.get("_bar")
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var placed: int = await bar.open_with_progress(_big)
	if placed >= 0:
		bar.opened.emit(placed)
	for _n: int in 3000:
		if not Working.is_busy():
			break
		await process_frame
	await _settle()
	await _frames(60)
	_check("the big set is open (%d parts)" % world.brick_count(), world.brick_count() > 1000)
	var bricks: Array = world.bricks()
	builder.select_brick(bricks[bricks.size() / 2].id, false)
	await _settle()
	var selection_bar: Node = frame.get("selection_bar")
	var rail: Node = frame.get("rail")
	var orbit_us: float = _each_us(func() -> void: selection_bar.call("follow", false), 200)
	var select_us: float = _each_us(func() -> void:
		selection_bar.call("follow", true)
		rail.call("show_state"), 50)
	var edit_us: float = _each_us(func() -> void: bar.show_unsaved(), 50)
	print("  measure frame_orbit_us %.0f  frame_select_us %.0f  frame_edit_us %.0f" % [orbit_us, select_us,
		edit_us])
	_check("the frame's own work in an orbit's frame under 1 ms (%.0f µs)" % orbit_us, orbit_us < 1000.0)
	# A selection asks whether each of the bar's and the rail's commands can
	# be used now, some of which read the model (2.4 ms on the Pet Shop,
	# 12-06): held to half a frame.
	_check("...on a selection under half a frame (%.0f µs)" % select_us, select_us < 8000.0)
	_check("...on an edit under 2 ms (%.0f µs)" % edit_us, edit_us < 2000.0)
	var idle: float = await _idle_frame_ms(30)
	var props: SideDock = _main.get("_props_dock")
	props.set_open(false, false)
	await _frames(20)
	var began: int = Time.get_ticks_usec()
	props.set_open(true)
	var call_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	await process_frame
	var first: float = (Time.get_ticks_usec() - began) / 1000.0
	await _frames(20)
	print("  measure dock_open_call_ms %.2f  dock_open_first_frame_ms %.2f  idle_frame_ms %.2f" % [call_ms,
		first, idle])
	_check("the properties' column opens within 50 ms: the call %.2f ms, its first frame %.2f ms over an idle frame"
		% [call_ms, first - idle], call_ms < 50.0 and first - idle < 50.0)
	began = Time.get_ticks_usec()
	builder.select_brick(bricks[bricks.size() / 3].id, false)
	var answer_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	await process_frame
	print("  measure reselect_call_ms %.2f  (the app's answer to a selection: the properties, the outline, the bar)"
		% answer_ms)
	_check("another part selected: the properties and the bar answer within 50 ms (%.2f ms)" % answer_ms,
		answer_ms < 50.0)


## Microseconds [param work] takes, the mean of [param times] calls.
func _each_us(work: Callable, times: int) -> float:
	var began: int = Time.get_ticks_usec()
	for _n: int in times:
		work.call()
	return float(Time.get_ticks_usec() - began) / times


## The median wall time of [param frames] frames with nothing done.
func _idle_frame_ms(frames: int) -> float:
	var times: Array[float] = []
	for _n: int in frames:
		var began: int = Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - began) / 1000.0)
	times.sort()
	return times[times.size() / 2]


func _settle() -> void:
	await _frames(20)
	await create_timer(SideDock.SLIDE_SECONDS + 0.2).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	# No frame is drawn without a window, and frame_post_draw never comes.
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("studioshell probe: the studio's frame as laid out")
	else:
		print("studioshell probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
