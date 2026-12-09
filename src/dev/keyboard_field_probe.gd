## The field typed in on a phone ends above the on-screen keyboard (laidout2).
##
##   godot --path . --resolution 390x844 --script src/dev/keyboard_field_probe.gd -- --phone
##   tools/probe.sh keyboard_field_probe --phone
##
## The keyboard coming up lays the dialog out again in the room above it
## (TouchSizing._place), and the field being typed in was scrolled into view
## right then (_show_focus), before the layout had made what scrolls round
## it any shorter: measured against the room the keyboard had not yet taken,
## a field low in the dialog was left where it was, under the keyboard.
##
## Here, in a phone's layout at a browser's scale, Settings, AI with a model
## on a server of the person's own, its fields low in the page, Model and
## Max output: each in turn put low in the view, where the keyboard will
## come up over it, tapped as a finger taps it, and the keyboard brought up
## as a browser tells the app of it (the visual viewport 40% shorter, read
## in TouchSizing's frame: keyboard_is), then put away. 24 times, and each
## time the field must end in the page's view and above the keyboard, all
## measured where it is drawn: Settings is a sheet (BwPanel) on a layer
## drawn at the surfaces' scale, laid out above the keyboard by
## BwDialog._above_keyboard.
##
## And first a field that is in no dialog: the Parts sheet's search, in the
## sheet from the foot of the screen. The keyboard was read only for a
## dialog's field, so the sheet stayed where it was under it, and on an
## iPhone SE (375x667) the search itself was covered as it was typed in, on
## every phone the parts it found (devicewalk, 2026-12-01). Tapped six
## times, the keyboard up: the search and the sheet's foot end above it,
## the parts it finds in the room between; the keyboard gone, the sheet
## back at its own height on the screen's foot.
##
##   PROBE_SIZE=375x667 tools/probe.sh keyboard_field_probe --phone [--shots=DIR]
##
## With --shots=DIR the screen is kept as the first time the keyboard is up
## (parts_search_keyboard_WxH.png): the sheet's head, opaque, over Simple's chips.
extends SceneTree

const TRIES := 24

var _failures: int = 0
var _main: Node
var _touch: TouchSizing
var _controls: ControlsDialog
var _page: ScrollContainer
var _at := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no window — this probe needs one")
		quit(1)
		return
	Phone._on = 1
	Phone._wide = false
	# A touch screen's: the app hears its touches as a browser's.
	Input.emulate_touch_from_mouse = true
	ProviderSettings.set_who(ProviderSettings.WHO_KEY)
	ProviderSettings.choose("custom", "probe-model", "http://127.0.0.1:9/v1")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = false
	# A phone draws at a browser's scale, as field_drag_probe holds it.
	(_main.get("_phone") as Node).set("holds_scale", true)
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
		ShellPrefs.interface_size(), true)
	await _frames(20)
	_touch = _main.get("_touch")
	await _sheet_search()
	_controls = _main.get("_controls")
	_page = _controls.get("_ai_page")
	(_main.get("_shell") as Shell).run("settings")
	await _frames(10)
	_controls.open_ai()
	await _frames(30)
	var ai: AiSettings = _controls.ai
	var fields: Array[LineEdit] = [ai.model_filter, ai.max_out.get_line_edit()]
	var bar: ScrollBar = _page.get_v_scroll_bar()
	print("  the window %s, %s units; the page %d tall in a view of %d" % [
		DisplayServer.window_get_size(), root.get_visible_rect().size, bar.max_value, bar.page])
	if not _check("a phone's layout, Settings' AI page open over the model, scrolling, its fields shown",
			_touch != null and _page.is_visible_in_tree() and bar.max_value > bar.page
			and fields.all(func(field: LineEdit) -> bool: return field.is_visible_in_tree())):
		_finish()
		return

	# In points, as dialogs_flow's keyboard is: 40% of a phone's height. Its
	# top in the window's units, where everything below is measured: Settings
	# is a BwSheet on a phone (BwPanel), on a layer of its own drawn at the
	# surfaces' scale, so a field's global rect is in that layer's points,
	# 1.8 of the window's units each here. Compared as they were, a field
	# drawn under the keyboard read as 300 points above it (Main.drawn_rect).
	var screen: Vector2 = root.get_visible_rect().size
	var keys: float = roundf(screen.y / Phone.per_point(root) * 0.4)
	var top: float = screen.y - keys * Phone.per_point(root)
	var above: int = 0
	var tapped: int = 0
	var lows: int = 0
	for n: int in TRIES:
		var field: LineEdit = fields[n % fields.size()]
		# Low in the view, where the keyboard will come up over it: scrolled
		# in the page's own units, both rects on its layer.
		var low: float = [0.94, 0.8, 0.7, 0.86][n % 4]
		var down: float = field.get_global_rect().end.y - _page.get_global_rect().position.y \
			+ _page.scroll_vertical
		_page.scroll_vertical = roundi(down - _page.size.y * low)
		await _frames(4)
		var name: String = "Model" if field == ai.model_filter else "Max output"
		var under: bool = _drawn(field).end.y > top
		_touch_at(_window_at(field, field.size * 0.5), true)
		await _frames(3)
		_touch_at(_at, false)
		await _frames(8)
		if not _check("%d: %s tapped is typed in" % [n + 1, name], field.has_focus()
				and _touch.typing() == field):
			continue
		tapped += 1
		# The keyboard up, as TouchSizing hears it from the browser
		# (keyboard_is): the dialog typed in hears it (keyboard_moved).
		await process_frame
		_touch.keyboard_is(keys)
		await _frames(12)
		var rect: Rect2 = _drawn(field)
		var view: Rect2 = _drawn(_page)
		var ok: bool = view.grow(1.0).encloses(rect) and rect.position.y >= -1.0 \
			and rect.end.y <= top + 1.0
		above += 1 if ok else 0
		_check("%d: %s, %d%% down the view%s, ends above the keyboard (its top at %d, its foot at %d, the keyboard's top at %d, the view %d to %d)"
			% [n + 1, name, roundi(low * 100.0), ", where the keyboard comes up" if under else "",
				rect.position.y, rect.end.y, top, view.position.y, view.end.y], ok)
		lows += 1 if under else 0
		# Put away: the field let go, and the keyboard down with it.
		field.release_focus()
		await process_frame
		_touch.keyboard_is(0.0)
		await _frames(8)
	print("\n  the field typed in ended above the keyboard %d times in %d (%d tapped)" % [above, TRIES, tapped])
	_check("each field tapped was typed in, and %d of them sat where the keyboard came up" % lows,
		tapped == TRIES and lows >= TRIES / 2)
	_finish()


## The Parts sheet's search typed in, six times (the head of this file).
func _sheet_search() -> void:
	var phone: PhoneShell = _main.get("_phone") as PhoneShell
	# The parts browser's, which the sheet holds since phoneparts (12-07),
	# made the first time it is wanted.
	if phone != null:
		phone.call("_ensure_browser")
	var search: LineEdit = phone.browser.get("_search") if phone != null and phone.browser != null else null
	var sheet: Control = phone.get("_parts") if phone != null else null
	if not _check("a phone's layout, with the Parts sheet and its search", search != null and sheet != null):
		return
	phone.call("_chose", "parts")
	await _frames(30)
	var screen: Vector2 = root.get_visible_rect().size
	if not _check("the Parts sheet open from the foot (%d tall of %d), its search shown" % [sheet.size.y, screen.y],
			sheet.visible and search.is_visible_in_tree()):
		return
	var keys: float = roundf(screen.y / Phone.per_point(root) * 0.4)
	var top: float = screen.y - keys * Phone.per_point(root)
	var own: float = sheet.size.y
	for n: int in 6:
		_touch_at(_window_at(search, search.size * 0.5), true)
		await _frames(3)
		_touch_at(_at, false)
		await _frames(8)
		if not _check("sheet %d: the parts' search tapped is typed in" % (n + 1),
				search.has_focus() and _touch.typed_field() == search):
			continue
		# The keyboard up, as TouchSizing hears it from the browser.
		await process_frame
		_touch.keyboard_is(keys)
		await _frames(12)
		var field: Rect2 = search.get_global_rect()
		var held: Rect2 = sheet.get_global_rect()
		_check("sheet %d: the search in the sheet and above the keyboard (its foot at %d, the keyboard's top at %d); the sheet's foot there too (%d), %d tall for the parts it finds"
			% [n + 1, field.end.y, top, held.end.y, held.size.y],
			held.grow(1.0).encloses(field) and field.end.y <= top + 1.0
			and absf(held.end.y - top) <= 1.0 and held.size.y >= field.size.y * 4.0)
		if n == 0:
			_raised_head(phone, sheet)
			await _shot("parts_search_keyboard")
		search.release_focus()
		await process_frame
		_touch.keyboard_is(0.0)
		await _frames(8)
		# Standing on the row of tools again, as a phone's sheets do (phonelook2).
		var dock: float = screen.y - phone.foot_height()
		_check("sheet %d: the keyboard gone, the sheet back at its own height (%d, was %d) on the row of tools (%d, the row's top %d)"
			% [n + 1, sheet.size.y, own, sheet.get_global_rect().end.y, dock],
			absf(sheet.size.y - own) <= 1.0 and absf(sheet.get_global_rect().end.y - dock) <= 1.0)
	phone.call("_chose", "parts")
	await _frames(10)


## Raised over the keyboard, the sheet's head sits over Simple's chips on an
## SE: at 0.985 they read through behind Prints, List and Done, and List
## stood 5 points short of Done (devicewalk2). Every sheet's body opaque, and
## the head's buttons one height.
func _raised_head(phone: PhoneShell, sheet: Control) -> void:
	var sheets: Array = phone.get("_sheets")
	var see_through: Array[String] = []
	for each: Control in sheets:
		# Its face, the theme's Sheet role (phonelook), drawn by the point.
		var face := (each.get("face") as Control).get_theme_stylebox("panel") as StyleBoxFlat
		if face == null or face.bg_color.a < 1.0:
			see_through.append("%s %.3f" % [each.get("title"), face.bg_color.a if face != null else -1.0])
	_check("every sheet's body opaque (%d sheets; see-through: %s)" % [sheets.size(),
		", ".join(see_through) if not see_through.is_empty() else "none"],
		not sheets.is_empty() and see_through.is_empty())
	# The buttons stand on the head's title line (phonelook), under its grip.
	var head: Control = sheet.get("title_row")
	var tall: Array[String] = []
	var heights: Dictionary = {}
	for child: Node in head.get_children():
		if child is BaseButton and (child as Control).visible:
			var h: float = roundf((child as Control).size.y)
			heights[h] = true
			tall.append("%s %d" % [(child as Button).text, h])
	# Prints and List stand in the head only where the sheet is short (an SE);
	# on a Pro Max Done is there alone.
	_check("the raised sheet's head buttons one height (%s)" % ", ".join(tall),
		not tall.is_empty() and heights.size() == 1)


## The screen as it is, in --shots=DIR when given (the raised sheet's head
## looked at, devicewalk2); nothing else.
func _shot(name: String) -> void:
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			out = arg.trim_prefix("--shots=")
	if out.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(out)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = out.path_join("%s_%dx%d.png" % [name, image.get_width(), image.get_height()]) \
		if image != null else ""
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _finish() -> void:
	print("\n%s" % ("keyboard field: the field typed in ends above the keyboard, every time" if _failures == 0
		else "keyboard field: %d FAILED" % _failures))
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


## A finger down or up at [param at], in the window's input.
func _touch_at(at: Vector2, pressed: bool) -> void:
	_at = at
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = at
	touch.pressed = pressed
	Input.parse_input_event(touch)


## Where [param control] is drawn, in the window's units (Main.drawn_rect:
## its global rect through the transform of the dialog's layer).
func _drawn(control: Control) -> Rect2:
	return _main.call("drawn_rect", control) as Rect2


## [param local] in [param control] in the window's input.
func _window_at(control: Control, local: Vector2) -> Vector2:
	return root.get_final_transform() * (control.get_screen_transform() * local)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok
