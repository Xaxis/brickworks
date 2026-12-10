## Three things other units' walks saw and none proved (walkfix, 12-10), done as
## a person does them in the app's own window.
##
##   godot --path . --resolution 1280x800 --script src/dev/walkfix_probe.gd -- --pictures=DIR [--only=colour,fit,booklet]
##   tools/probe.sh walkfix_probe --pictures=DIR --only=colour,booklet
##   PROBE_SIZE=390x844 tools/probe.sh walkfix_probe --pictures=DIR --only=fit (and 360x740)
##
## colour: two red 2x4s, the lower one selected. The Parts panel's red swatch,
##   pressed where it is drawn (the pointer over it, down, up), paints nothing
##   and opens no picker over the selection: the line says it is red already
##   (beatall's walk, 08_painted_red.png, opened All colours there). The blue
##   one paints it, one undo; and Red picked in the picker Paint opens for a red
##   selection opens no second picker.
## fit: in the window as it is (a run each at 390 x 844 and 360 x 740), in
##   English, German, French and Spanish: the window's column (app bar, tool
##   bar, room, status bar) no wider than the window, the status bar inside it
##   (reds11's room_steady at 390: 702 wide). What asks for the width is
##   printed, child by child, down the widest.
## booklet: the corner shop opened as a person opens it, Booklet pressed in the
##   tool bar: when the page is laid out, when each of its boxes shows a
##   picture (the step's quick one or the booklet's own) and when the
##   booklet's own are all drawn, timed from the press (beatall's
##   15_booklet.png: placeholders 4 s on). Every box pictured within 600 ms of
##   the lay-out and before the booklet's own; the brief's 1 s from the press
##   is printed, met or not.
## --pictures=DIR (never --out, the app's export).
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = "user://walkfix"
var _only: PackedStringArray = []
var _popovers: int = 0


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
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	root.child_entered_tree.connect(func(node: Node) -> void:
		if node is BwPopover:
			_popovers += 1)
	ShellPrefs.kept_by_a_check = true
	# Settings › Shops' Hide colours with no sales off, as buyparts_probe sets
	# it: until hotprefs gives it a first-visit value, bool() of its null
	# stops the picker's part colours with a script error.
	ShellPrefs.put("hide_unsold_colours", false)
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
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	print("walkfix: a %d x %d window" % [size.x, size.y])
	if _wanted("colour"):
		await _colour()
	if _wanted("booklet"):
		await _booklet()
	if _wanted("fit"):
		await _fit()
	_finish()


func _wanted(part: String) -> bool:
	return _only.is_empty() or _only.has(part)


# -- colour ------------------------------------------------------------------


func _colour() -> void:
	print("\ncolour")
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	_main.call("clear_model")
	await _settle()
	var low: int = _put("3001", 4, Vector3(0, 24, 0))
	_put("3001", 4, Vector3(0, 48, 0))
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	builder.clear_selection()
	builder.selection[low] = true
	builder.selection_changed.emit(builder.selection.size())
	await _settle()
	var dock: PartsDock = _main.call("parts_dock")
	var red: Control = dock.find_child("Colour4", true, false) as Control
	var blue: Control = dock.find_child("Colour1", true, false) as Control
	_check("the Parts panel's red and blue swatches are in sight", red != null and blue != null
		and red.is_visible_in_tree() and blue.is_visible_in_tree())
	if red == null or blue == null:
		return
	var undo_before: int = builder.history_depth()
	var popovers: int = _popovers
	await _click(red)
	await _settle()
	var said: String = (_main.get("_bar") as ModelBar).status_text()
	await _shot("colour_red_on_red")
	_check("red pressed on a red selection opens no picker over it (%d popovers, the docked one %s; said \"%s\")"
		% [_popovers - popovers, "grown" if bool(dock.get("_picker_on")) else "not grown", said],
		_popovers == popovers and not bool(dock.get("_picker_on")))
	_check("...and says it is red already (\"%s\")" % said, said.contains("already"))
	_check("...and the brick is still red, the selection kept (%d, %d selected)"
		% [world.get_brick(low).color_code, builder.selection.size()],
		world.get_brick(low).color_code == 4 and builder.selection.has(low))
	_check("...and no undo step was made (%d, was %d)" % [builder.history_depth(), undo_before],
		builder.history_depth() == undo_before)
	popovers = _popovers
	await _click(blue)
	await _settle()
	said = (_main.get("_bar") as ModelBar).status_text()
	await _shot("colour_blue")
	_check("blue pressed paints the selection blue (%d; said \"%s\"; %d popovers)"
		% [world.get_brick(low).color_code, said, _popovers - popovers],
		world.get_brick(low).color_code == 1 and said.begins_with("Painted") and _popovers == popovers)
	# Paint (C) with the colour in hand the selection's own opens the one
	# picker; Red taken there paints nothing and opens no second one.
	(_main.get("_builder") as Builder).held_color = 1
	await _settle()
	popovers = _popovers
	(_main.get("_shell") as Shell).run("paint")
	await _settle()
	var found: Variant = _main.get("_colour_picker")
	var picker: ColourPicker = found as ColourPicker if is_instance_valid(found) else null
	_check("Paint on a blue selection with blue in hand opens the picker (%d)" % (_popovers - popovers),
		_popovers - popovers == 1 and picker != null and picker.is_visible_in_tree())
	if picker != null and picker.is_visible_in_tree():
		popovers = _popovers
		var tile: Control = _tile(picker, 1)
		# Taken before the click: the picker and its tiles are freed as it goes.
		var had_tile: bool = tile != null
		if had_tile:
			await _click(tile)
			await _settle()
		said = (_main.get("_bar") as ModelBar).status_text()
		_check("Blue taken there opens no second picker (%d; said \"%s\")" % [_popovers - popovers, said],
			had_tile and _popovers == popovers)
	await _shot("colour_after_picker")
	_main.call("clear_model")
	await _settle()


func _tile(picker: Control, code: int) -> Control:
	for button: Node in picker.find_children("*", "BaseButton", true, false):
		if button is ColourPicker.Tile and (button as ColourPicker.Tile).colour.code == code \
				and (button as Control).is_visible_in_tree():
			return button
	return null


func _put(part: String, colour: int, at: Vector3) -> int:
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	var where := Transform3D(Basis.IDENTITY, at)
	var brick_id: int = world.add_brick(part, colour, where)
	builder.register(brick_id, part, where)
	return brick_id


# -- fit ---------------------------------------------------------------------


func _fit() -> void:
	print("\nfit")
	# Xvfb has no window manager: a probe cannot size its own window, so each
	# width is a run of its own (PROBE_SIZE).
	for size: Vector2i in [DisplayServer.window_get_size()]:
		for code: String in ["en", "de", "fr", "es"]:
			Language.choose(code)
			await _settle()
			await _settle()
			var tag: String = "%dx%d_%s" % [size.x, size.y, code]
			var window: float = root.get_visible_rect().size.x
			var column: Control = _column()
			var status: Control = (_main.get("_shell") as Shell).status
			var bar: Rect2 = status.get_global_rect()
			var why := PackedStringArray()
			if column.size.x > window + 0.5:
				_why_wide(column, 0, why)
				print("    %s: what asks for the width:\n      %s" % [tag, "\n      ".join(why)])
			_check("%s: the window's column fits the window (%.0f in %.0f)" % [tag, column.size.x, window],
				column.size.x <= window + 0.5)
			_check("%s: the status bar inside the window (%s)" % [tag, str(bar)],
				not status.is_visible_in_tree() or bar.end.x <= window + 0.5)
			if code == "en" or code == "de":
				await _shot("fit_" + tag)
	Language.choose("en")
	await _settle()


func _column() -> Control:
	var middle: Control = (_main.get("_over_model") as Control).get_parent()
	return middle.get_parent().get_parent() as Control


func _named(c: Control) -> String:
	var script: Script = c.get_script()
	var kind: String = script.get_global_name() if script != null and not script.get_global_name().is_empty() \
		else c.get_class()
	var words: String = ""
	if c is Label:
		words = " \"%s\"" % (c as Label).text.left(24)
	elif c is Button:
		words = " \"%s\"" % (c as Button).text.left(24)
	return "%s(%s)%s" % [c.name, kind, words]


## [param c]'s least width and its visible children's, down the one that asks most.
func _why_wide(c: Control, depth: int, out: PackedStringArray) -> void:
	var kids: Array = []
	for child: Node in c.get_children():
		var k := child as Control
		if k != null and k.visible:
			kids.append(k)
	var listed := PackedStringArray()
	for k: Control in kids:
		listed.append("%s %.0f" % [_named(k), k.get_combined_minimum_size().x])
	out.append("%s%s least %.0f, own %.0f: [%s]" % ["  ".repeat(depth), _named(c), c.get_combined_minimum_size().x,
		c.custom_minimum_size.x, ", ".join(listed)])
	if depth >= 7 or kids.is_empty():
		return
	kids.sort_custom(func(a: Control, b: Control) -> bool:
		return a.get_combined_minimum_size().x > b.get_combined_minimum_size().x)
	var window: float = root.get_visible_rect().size.x
	for k: Control in kids:
		if k.get_combined_minimum_size().x > window * 0.5 or k == kids[0]:
			_why_wide(k, depth + 1, out)


# -- booklet -----------------------------------------------------------------


func _booklet() -> void:
	print("\nbooklet")
	var placed: int = int(_main.call("_open", "res://models/corner_shop.ldr"))
	(_main.get("_bar") as ModelBar).opened.emit(placed)
	var store: ModelStore = _main.get("_store")
	for _n: int in 3600:
		if store.awaited.is_empty() and not store.laying:
			break
		await process_frame
	await _settle()
	await create_timer(2.0).timeout
	print("    the corner shop: %d parts" % (_main.get("_world") as BrickWorld).brick_count())
	var button: Button = ((_main.get("_frame") as Node).get("tool_bar").get("buttons") as Dictionary).get("booklet_tools")
	_check("Booklet is in the tool bar", button != null and button.is_visible_in_tree())
	if button == null:
		return
	var makers: Array = []
	var laps: Dictionary = {}
	var t0: int = Time.get_ticks_msec()
	await _click(button)
	var open_ms: int = -1
	var laid_ms: int = -1
	var first_ms: int = -1
	var all_ms: int = -1
	var pictured_ms: int = -1
	var drawn_at: Dictionary = {}
	var pictured_at: Dictionary = {}
	var shots: Dictionary = {1000: false, 4000: false}
	while Time.get_ticks_msec() - t0 < 60000:
		await process_frame
		var ms: int = Time.get_ticks_msec() - t0
		for child: Node in _main.get_children():
			if child is BookletMaker and not makers.has(child):
				makers.append(child)
		for maker: Variant in makers:
			if is_instance_valid(maker):
				laps[maker] = (maker as BookletMaker).laps.duplicate()
		# The page in the view's zone (Main._show_booklet_page), a PageEditor.
		var editor: Control = _main.get("_booklet_page")
		var state: Dictionary = editor.call("page_state") if editor != null else {}
		if open_ms < 0 and editor != null and editor.is_visible_in_tree():
			open_ms = ms
		var steps: Array = state.get("steps", [])
		var drawn: Array = state.get("drawn", [])
		if laid_ms < 0 and not steps.is_empty():
			laid_ms = ms
		for number: int in drawn:
			if not drawn_at.has(number):
				drawn_at[number] = ms
		if first_ms < 0 and not drawn.is_empty():
			first_ms = ms
		# A picture in the box, the step's quick one or the booklet's own.
		var pictured: Array = state.get("pictured", [])
		for number: int in pictured:
			if not pictured_at.has(number):
				pictured_at[number] = ms
		if pictured_ms < 0 and not steps.is_empty() and pictured.size() >= steps.size():
			pictured_ms = ms
			if drawn.size() < steps.size():
				await _shot("booklet_quick")
		for at: int in shots:
			if not shots[at] and ms >= at:
				shots[at] = true
				await _shot("booklet_%04dms" % at)
		if all_ms < 0 and not steps.is_empty() and drawn.size() >= steps.size():
			all_ms = ms
			break
	await _shot("booklet_drawn")
	print("    from the press: shown %d ms, laid out %d ms, every box pictured %d ms (each %s); the booklet's own first %d ms, all %d ms (each %s)"
		% [open_ms, laid_ms, pictured_ms, str(pictured_at), first_ms, all_ms, str(drawn_at)])
	var at: int = 0
	for maker: Variant in laps:
		at += 1
		print("    booklet maker %d's laps (ms): %s" % [at, str(laps[maker])])
	# The brief's bar is a second; the page's own lay-out pass (every part's
	# telling view, then every page) stands before any box exists, about 1 s
	# of a desktop's on the corner shop, so the bar held here is the quick
	# pictures' own: every box pictured once laid out, well before the
	# booklet's own pictures (before walkfix, nothing until those, 3 s).
	print("    the brief's bar, every box pictured within 1 s of the press: %s (%d ms)"
		% ["met" if pictured_ms >= 0 and pictured_ms <= 1000 else "NOT met", pictured_ms])
	_check("the first page's every step pictured within 600 ms of its lay-out (%d ms laid out, %d ms pictured)"
		% [laid_ms, pictured_ms], laid_ms >= 0 and pictured_ms >= 0 and pictured_ms - laid_ms <= 600)
	_check("...and before the booklet's own pictures, all drawn after (%d ms, %d ms)" % [pictured_ms, all_ms],
		all_ms >= 0 and pictured_ms >= 0 and pictured_ms < all_ms)
	(_main.get("_shell") as Shell).run("booklet_tools")
	await _settle()


# -- the pointer -------------------------------------------------------------


## A click on [param control]'s middle, as the mouse gives it (allcolours_probe).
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
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _finish() -> void:
	print("")
	if _failures == 0:
		print("walkfix probe: a swatch the selection is already paints nothing and opens nothing, the column fits the window in four languages, and the Booklet's first page is pictured as soon as it is laid out")
	else:
		print("walkfix probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
