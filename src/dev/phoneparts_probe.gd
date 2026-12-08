## phoneparts: a phone's Parts sheet holds the parts browser, and nothing
## floats over the model (phoneparts, 2026-12-07).
##
##   godot --path . --resolution 390x844 --script src/dev/phoneparts_probe.gd -- --pictures=DIR
##   tools/probe.sh phoneparts_probe -- --pictures=@out
##   PROBE_SIZE=844x390 tools/probe.sh phoneparts_probe   (360x780, 430x932 too)
##
## The desktop studio was rebuilt round the parts browser (PartsDock); a
## phone's Parts sheet still held the old bin, and what was just said ("Opened
## Car", "Saved", a part taken) was a toast over the model (fit_check: 844 x
## 390, a toast over 4844 px² of it). Here, in a phone's layout at a browser's
## scale, a finger's taps (touches parsed as a browser's), in the dark theme
## and then the light one:
##   sheet    Parts opens the browser (Main.parts_dock) in its sheet, half the
##            screen upright or a panel beside the model on its side, drawn by
##            the point (its search 44 points tall or more), the old bin in no
##            sheet and out of sight, Main.parts_finder() the browser;
##   full     the sheet the whole screen, its first row of tiles whole;
##   search   its search tapped is typed in; with the keyboard up (40% of the
##            screen) "2x4" finds 3001 first, its tile whole above the keyboard;
##   take     that tile tapped: 3001 in hand, the sheet gone (upright);
##   said     what is said ("Saved") stands in the top bar's line where the
##            name is, inside the bar; no toast is made, and nothing covers the
##            model (Main.model_cover, its panels), then the name is back;
##   colours  the browser's "All N colours" tapped: the Colour sheet, the part
##            in hand's own colours first.
## --pictures=DIR keeps each, <theme>_<what>_<w>x<h>.png.
extends SceneTree

var _failures: int = 0
var _main: Node
var _phone: PhoneShell
var _touch: TouchSizing
var _pictures: String = ""
var _at := Vector2.ZERO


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
	Phone._on = 1
	Phone._wide = false
	Input.emulate_touch_from_mouse = true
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
	# A phone draws at a browser's scale, as keyboard_field_probe holds it.
	_phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
		ShellPrefs.interface_size(), true)
	await _frames(30)
	_touch = _main.get("_touch")
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(30)
		await _walk("dark" if dark else "light")
	BwTheme.set_dark(self, true)
	_finish()


func _walk(theme: String) -> void:
	print("\n  %s, the window %s, %s units, %.2f units a point" % [theme, DisplayServer.window_get_size(),
		root.get_visible_rect().size, Phone.per_point(root)])
	var k: float = Phone.per_point(root)
	var screen: Vector2 = root.get_visible_rect().size
	var sideways: bool = screen.x > screen.y
	var bin: Control = _main.get("_bin")
	var parts: Control = _phone.get("_parts")
	var builder: Builder = DocumentManager.active_doc(_main).builder
	# Parts, by its button on the row: the browser made by then, if not before.
	var button: Control = _phone.controls_by_name().get("phone_parts")
	await _tap(button)
	await _frames(20)
	var browser: Control = _phone.browser
	var search: LineEdit = browser.get("_search") if browser != null else null
	var state: Dictionary = _phone.state()
	_check("%s: Parts opens the parts browser in its sheet (%s %s), the browser in it and shown"
		% [theme, state.get("sheet"), state.get("sheet_state")],
		str(state.get("sheet")) == "Parts" and str(state.get("sheet_state")) == ("side" if sideways else "half")
		and browser != null and parts.is_ancestor_of(browser) and browser.is_visible_in_tree())
	_check("%s: the old bin in no sheet and out of sight, the finder the browser" % theme,
		bin != null and not parts.is_ancestor_of(bin) and not bin.is_visible_in_tree()
		and _main.call("parts_finder") == browser)
	var field: Rect2 = search.get_global_rect() if search != null else Rect2()
	_check("%s: its search drawn by the point, %.0f points tall, %.0f across" % [theme, field.size.y / k,
		field.size.x / k], search != null and search.is_visible_in_tree() and field.size.y / k >= 43.5)
	await _picture(theme, "sideways" if sideways else "half")
	if not sideways:
		parts.call("open", "full")
		await _frames(12)
		var first: Control = (browser.call("grid") as Control).call("cell_at", 0)
		_check("%s: the sheet the whole screen (%s), its first tile whole in it" % [theme, parts.get("state")],
			str(parts.get("state")) == "full" and first != null
			and parts.get_global_rect().encloses(first.get_global_rect()))
		await _picture(theme, "full")
	# The search tapped, the keyboard up, "2x4".
	await _tap(search)
	_check("%s: the search tapped is typed in" % theme, search.has_focus() and _touch.typed_field() == search)
	var keys: float = roundf(screen.y / k * 0.4)
	_touch.keyboard_is(keys)
	await _frames(10)
	browser.call("search_for", "2x4")
	for _n: int in 120:
		if not (browser.call("first_found") as PackedStringArray).is_empty() \
				and str(browser.get("answered_for")) == "2x4":
			break
		await _frames(2)
	await _frames(10)
	var found: PackedStringArray = browser.call("first_found")
	var tile: Control = (browser.call("grid") as Control).call("cell_at", 0)
	var top: float = screen.y - keys * k
	# On its side 40% of 390 points under the keyboard leaves the panel its
	# search and strip: the search above it, as binshelf_phone asked upright
	# alone of the first part.
	var held_up: Control = search if sideways else tile
	_check("%s: \"2x4\" with the keyboard up finds %s first, its %s whole above the keyboard (its foot %.0f, the keyboard's top %.0f)"
		% [theme, found[0] if not found.is_empty() else "nothing", "search" if sideways else "tile",
			held_up.get_global_rect().end.y if held_up != null else -1.0, top],
		not found.is_empty() and found[0] == "3001" and held_up != null and held_up.get_global_rect().end.y <= top + 1.0
		and held_up.get_global_rect().position.y >= 0.0)
	await _picture(theme, "search_keyboard")
	search.release_focus()
	_touch.keyboard_is(0.0)
	await _frames(10)
	# Its tile tapped.
	tile = (browser.call("grid") as Control).call("cell_at", 0)
	await _tap(tile)
	await _frames(10)
	_check("%s: its tile tapped: %s in hand, %s" % [theme, builder.held_part,
		"the panel stays beside the model" if sideways else "the sheet gone"],
		builder.held_part == "3001" and (sideways or not parts.call("is_open")))
	await _picture(theme, "in_hand")
	# Said: on the status line over the dock (uxfixA), no toast, nothing over
	# the model, the model's name kept on the top bar.
	if sideways:
		parts.call("close")
		await _frames(6)
	var toasts_before: int = BwToast.shown().size()
	(_main.get("_bar") as ModelBar).say("saved")
	await _frames(6)
	var line: Control = _phone.controls_by_name().get("phone_status")
	var cover: Dictionary = _main.call("model_cover")
	_check("%s: what is said stands on the status line (\"%s\"), the name still on the bar" % [theme,
		_phone.state().get("status")], line != null and line.is_visible_in_tree()
		and str(_phone.state().get("said")).to_lower() == "saved"
		and str(_phone.state().get("status")).to_lower() == "saved"
		and (_phone.get("_name") as LineEdit).is_visible_in_tree()
		and (_phone.get("_name") as LineEdit).modulate.a == 1.0)
	_check("%s: no toast made (%d before, %d now), nothing over the model (%d points covered: %s)" % [theme,
		toasts_before, BwToast.shown().size(), (cover["covered"] as Array).size(),
		", ".join((cover["covered"] as Array).slice(0, 3).map(func(c: Dictionary) -> String: return str(c["by"])))],
		BwToast.shown().size() <= toasts_before and (cover["covered"] as Array).is_empty())
	await _picture(theme, "said_line")
	await _wait(4500)
	_check("%s: the line says what a finger does after it (\"%s\")" % [theme, _phone.state().get("status")],
		str(_phone.state().get("said")).is_empty() and str(_phone.state().get("status")).to_lower() != "saved")
	# The part's colours: the browser's All colours; on its side, where the
	# panel leaves its foot out, the rail's Colour.
	if sideways:
		await _tap(_phone.controls_by_name().get("phone_colour"))
	else:
		await _tap(button)
		await _frames(20)
		await _tap(browser.call("controls_by_name").get("parts_all_colours"))
	await _frames(20)
	var named: Dictionary = _phone.controls_by_name()
	var own: Array = named.keys().filter(func(key: String) -> bool: return key.begins_with("phone_part_colour_"))
	_check("%s: %s opens the Colour sheet (%s), 3001's own colours first (%d of them)" % [theme,
		"Colour" if sideways else "All colours", _phone.state().get("sheet"), own.size()],
		str(_phone.state().get("sheet")) == "Colour" and own.size() > 0)
	await _picture(theme, "part_colours")
	for sheet: Control in _phone.get("_sheets"):
		if bool(sheet.call("is_open")):
			sheet.call("close")
	(_main.get("_shell") as Shell).run("mode_select")
	await _frames(10)


## A finger's tap at the middle of [param control], as a browser's touch.
func _tap(control: Control) -> void:
	if control == null:
		_check("a control to tap", false)
		return
	var at: Vector2 = root.get_final_transform() * (control.get_screen_transform() * (control.size * 0.5))
	_touch_at(at, true)
	await _frames(3)
	_touch_at(at, false)
	await _frames(6)


func _touch_at(at: Vector2, pressed: bool) -> void:
	_at = at
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = at
	touch.pressed = pressed
	Input.parse_input_event(touch)


func _picture(theme: String, what: String) -> void:
	if _pictures.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null:
		return
	var path: String = _pictures.path_join("%s_%s_%dx%d.png" % [theme, what, image.get_width(), image.get_height()])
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
	print("\n%s" % ("phoneparts: the phone's Parts sheet is the parts browser, nothing over the model"
		if _failures == 0 else "phoneparts: %d FAILED" % _failures))
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
