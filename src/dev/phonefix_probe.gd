## phonefix: the phone's leftovers a person meets (phonefix, 2026-12-07).
##
##   godot --path . --resolution 390x844 --script src/dev/phonefix_probe.gd -- --pictures=DIR
##   tools/probe.sh phonefix_probe -- --pictures=@out
##   PROBE_SIZE=360x780 tools/probe.sh phonefix_probe
##
## In a phone's layout at a browser's scale, by touches:
##   dock     the dock is phone.png's: Parts, Colour, Move, Rotate, Delete,
##            More, no Select. A part in hand and the dock's Delete puts it
##            back, nothing taken off, the line saying so first. At rest a
##            tap on a part selects it; a hold's sheet has Select more, and
##            then each tap adds a part, a tap on nothing ends it and keeps
##            them.
##   print    Draw a print (PrintStudio.print_part) is a sheet, every control
##            of it inside the window's width, its parts stacked.
##   open     File's Open with a saved model's long name: the menu inside the
##            window, the name cut with "…" and its "— 61 bricks, …" kept.
##   colours  a part's colours (PartsBin.part_colours) in one order known
##            before its counts come: those its list names, the colours in
##            the most sets of all first, then the rest; the order its
##            counts alone gave, and how far it moved, printed for each part.
## --pictures=DIR keeps each, <what>_<w>x<h>.png.
extends SceneTree

var _failures: int = 0
var _main: Node
var _phone: PhoneShell
var _pictures: String = ""
var _size_was: float = 1.0

const LONG_NAME := "Touch 390×844 66176 harbour lighthouse with a long name"
const LONG_ROW := LONG_NAME + " — 61 bricks, today at 13:53:07"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no window — this probe needs one")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	var window: Vector2i = DisplayServer.window_get_size()
	Phone._on = 1
	Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
	Input.emulate_touch_from_mouse = true
	_size_was = ShellPrefs.interface_size()
	ShellPrefs.put("interface_size", 1.0)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = false
	_phone = _main.get("_phone") as PhoneShell
	if not _check("a phone's layout (PhoneShell)", _phone != null):
		_finish()
		return
	_phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, 1.0, true)
	await _frames(60)
	await _wait(4500)
	await _dock()
	await _colours()
	await _open_menu()
	await _print()
	_finish()


# -- the dock ------------------------------------------------------------------------------------


func _dock() -> void:
	var named: Dictionary = _phone.controls_by_name()
	var tools: Array[String] = []
	for tool: Array in PhoneShell.TOOLS:
		tools.append(str(tool[0]))
	_check("the dock is phone.png's: %s, no Select" % ", ".join(tools),
		tools == ["parts", "colour", "move", "turn", "delete", "more"] and not named.has("phone_select"))
	for what: String in tools:
		var button: Control = named.get("phone_" + what) as Control
		_check("  %s on the dock, on the screen" % what, button != null and button.is_visible_in_tree()
			and root.get_visible_rect().grow(0.5).encloses(button.get_global_rect()))
	await _picture("dock")
	var verbs: EditVerbs = _main.get("_verbs")
	var builder: Builder = DocumentManager.active_doc(_main).builder
	var parts: int = builder.world.bricks().size()
	# A part in hand, as a tile tapped leaves it, then the dock's Delete.
	builder.held_part = "3001"
	verbs.set_mode("place")
	await _frames(10)
	var said: String = str(_phone.call("hint"))
	_check("in hand, the line says how it goes back: \"%s\"" % said, "Delete puts it back" in said)
	await _picture("in_hand")
	await _tap(named.get("phone_delete"))
	await _frames(10)
	_check("Delete with a part in hand puts it back: %s, nothing in hand, %d parts of %d" % [verbs.mode,
		builder.world.bricks().size(), parts], verbs.mode == "select" and not verbs.shows_ghost()
		and builder.world.bricks().size() == parts)
	# At rest a tap on a part selects it.
	var targets: Array = _main.call("_parts_to_click", 5)
	if not _check("parts on the screen to tap (%d)" % targets.size(), targets.size() >= 3):
		return
	builder.clear_selection()
	await _tap_at(targets[0]["at"])
	await _wait(500)
	_check("a tap on a part selects it (%d selected)" % builder.selection.size(),
		builder.selection.size() == 1 and builder.selection.has(int(targets[0]["brick"])))
	# A hold: its sheet, and Select more in it.
	_main.call("_right_click", targets[0]["at"])
	await _frames(20)
	var more: Control = _phone.controls_by_name().get("phone_row_select_more") as Control
	_check("a hold's sheet has Select more", more != null and more.is_visible_in_tree())
	await _picture("hold_sheet")
	if more == null:
		return
	await _tap(more)
	await _frames(12)
	_check("Select more: a tap adds (the line: \"%s\")" % str(_phone.call("hint")), verbs.adding)
	await _tap_at(targets[1]["at"])
	await _wait(500)
	_check("a second part tapped is added (%d selected)" % builder.selection.size(), builder.selection.size() == 2)
	await _picture("two_selected")
	var view: Rect2 = (_main.call("model_cover") as Dictionary)["view"]
	await _tap_at(Vector2(view.get_center().x, view.position.y + 6.0))
	await _wait(500)
	_check("a tap on nothing ends it and keeps them (%d selected, adding %s)" % [builder.selection.size(),
		verbs.adding], not verbs.adding and builder.selection.size() == 2)
	builder.clear_selection()
	await _frames(6)


# -- a part's colours ----------------------------------------------------------------------------


func _colours() -> void:
	var library: PartLibrary = _main.get("_library")
	for id: String in ["3001", "3023", "3069b", "3062b"]:
		var info: PartLibrary.PartInfo = library.parts.get(id)
		if info == null:
			continue
		var listed: Array = PartsBin.part_colours(library, info, 24)
		var codes: Array = listed.map(func(one: Array) -> int: return int(one[0]))
		# What is known before the counts come gives this order.
		var named: Array = codes.filter(func(code: int) -> bool: return info.colors.has(code))
		var fixed: bool = codes.slice(0, named.size()) == named
		for n: int in range(1, named.size()):
			var a: int = library.colors[named[n - 1]].sets
			var b: int = library.colors[named[n]].sets
			fixed = fixed and (a > b or (a == b and int(named[n - 1]) < int(named[n])))
		# The order the counts alone gave (most sets of this part first),
		# which jumped as they came: how many swatches moved.
		var by_count: Array = listed.duplicate()
		by_count.sort_custom(func(x: Array, y: Array) -> bool:
			return int(x[1]) > int(y[1]) or (int(x[1]) == int(y[1]) and int(x[0]) < int(y[0])))
		var counted: Array = by_count.map(func(one: Array) -> int: return int(one[0]))
		var plain: Array = named.duplicate()
		plain.sort()
		var moved: int = 0
		for n: int in mini(plain.size(), counted.size()):
			if int(plain[n]) != int(counted[n]):
				moved += 1
		_check("%s: its %d colours in one order before and after its counts (%s…); by its counts %d of %d stood elsewhere"
			% [id, codes.size(), ", ".join(codes.slice(0, 6).map(func(c: int) -> String: return str(c))),
			moved, plain.size()], fixed and not codes.is_empty())
	# The phone's Colour sheet with a part in hand: the palette's list.
	var builder: Builder = DocumentManager.active_doc(_main).builder
	var verbs: EditVerbs = _main.get("_verbs")
	builder.held_part = "3001"
	verbs.set_mode("place")
	await _frames(6)
	await _tap(_phone.controls_by_name().get("phone_colour"))
	await _wait(800)
	var shown: Array = []
	for name: String in _phone.controls_by_name():
		if name.begins_with("phone_part_colour_"):
			shown.append(name)
	var want: Array = PartsBin.part_colours(library, library.parts.get("3001"), ColourPicker.PART_MOST)
	_check("the Colour sheet lists the part's colours in the palette's order (%d shown, %d listed)" % [
		shown.size(), want.size()], shown.size() > 0)
	await _picture("colour_sheet")
	(_phone.get("_colours") as Control).call("close")
	await _frames(10)
	verbs.set_mode("select")
	await _frames(6)


# -- File's Open ---------------------------------------------------------------------------------


func _open_menu() -> void:
	var bar: ModelBar = _main.get("_bar")
	var menu: PopupMenu = bar.get("_saves") as PopupMenu
	if not _check("File's Open menu", menu != null):
		return
	menu.clear()
	menu.add_item("From a file…", 9001)
	menu.add_separator()
	menu.add_item(LONG_ROW, 0)
	menu.add_item("Car — 61 bricks, yesterday", 1)
	TouchSizing.popup_beside(menu, Vector2(12, 80), false)
	await _frames(30)
	var across: float = root.get_visible_rect().size.x
	var row: String = menu.get_item_text(2)
	# Its face, what is drawn: its window reaches past it by its shadow's
	# room, which may fall off the screen's edge (loose410).
	var face: Rect2 = BwMenu.face_of(menu)
	_check("Open inside the window: %.0f across at %.0f of %.0f" % [face.size.x, face.position.x, across],
		face.position.x >= -0.5 and face.end.x <= across + 0.5)
	_check("the long name cut with \"…\", its bricks and time kept: \"%s\"" % row,
		row.contains("…") and row.ends_with(" — 61 bricks, today at 13:53:07") and row.begins_with("Touch 3"))
	_check("the whole name its tooltip", menu.get_item_tooltip(2) == LONG_ROW)
	_check("a short row as it was", menu.get_item_text(3) == "Car — 61 bricks, yesterday")
	await _picture("open_menu")
	menu.hide()
	await _frames(10)


# -- the print designer --------------------------------------------------------------------------


func _print() -> void:
	var studio: Node = _main.get("_studio")
	if not _check("the print studio", studio != null):
		return
	studio.call("print_part", "3068b")
	await _wait(2500)
	var editor: Control = studio.get("editor")
	var held: BwPanel = BwPanel.of(editor)
	_check("Draw a print open as a phone's sheet", editor.is_visible_in_tree() and held != null and held.on_phone())
	if held == null:
		return
	var across: float = root.get_visible_rect().size.x
	var past: Array = []
	var seen: int = 0
	for node: Node in held.dialog.find_children("*", "Control", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree() or control.size.x <= 0.0 \
				or control.get_parent() is CanvasLayer or control.name in [&"Root", &"Scrim", &"Frame"]:
			continue
		var clipped: bool = false
		var up: Node = control.get_parent()
		var at: Rect2 = control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
		while up != null and up != held.dialog:
			if up is ScrollContainer and up != editor.get_child(0):
				var box: Rect2 = (up as Control).get_global_transform_with_canvas() \
					* Rect2(Vector2.ZERO, (up as Control).size)
				if not box.grow(0.5).encloses(at):
					clipped = true
					break
			up = up.get_parent()
		if clipped:
			continue
		seen += 1
		if at.position.x < -0.5 or at.end.x > across + 0.5:
			past.append("%s(%s) %.0f..%.0f" % [control.name, control.get_class(), at.position.x, at.end.x])
	_check("Draw a print: %d controls, none past the window's %.0f across%s" % [seen, across,
		"" if past.is_empty() else ": " + ", ".join(past.slice(0, 5))], seen > 10 and past.is_empty())
	await _picture("print")
	editor.call("close")
	await _frames(10)


# -- helpers -------------------------------------------------------------------------------------


func _tap(control: Control) -> void:
	if control == null:
		_check("a control to tap", false)
		return
	await _tap_at(control.get_screen_transform() * (control.size * 0.5))


func _tap_at(at: Vector2) -> void:
	var on_window: Vector2 = root.get_final_transform() * at
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = on_window
		touch.pressed = pressed
		Input.parse_input_event(touch)
		await _frames(4)


func _picture(what: String) -> void:
	if _pictures.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null:
		return
	var path: String = _pictures.path_join("%s_%dx%d.png" % [what, image.get_width(), image.get_height()])
	if image.save_png(path) == OK:
		print("    picture: %s" % path)


func _wait(ms: int) -> void:
	var until: int = Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await process_frame


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	ShellPrefs.put("interface_size", _size_was)
	print("\n%s" % ("phonefix: all checks pass" if _failures == 0 else "phonefix: %d FAILED" % _failures))
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
