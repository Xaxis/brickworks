## The top bar at a phone's and a narrow window's width, with a model's name
## of any length (phonebar, 12-06): does every control fit, and is the name
## the one to give way?
##
##   PROBE_SIZE=390x844 tools/probe.sh topbar_probe -- --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/topbar_probe.gd -- --pictures=DIR
##
## The questions unit's dialogs_flow at 390 found Menu past the screen's edge
## with a 25-letter name: the tab made its name field grow to its words, so
## the bar was as wide as the name. Laid out as a browser of the window's
## size lays the app out (a phone where the short side is under 600 points,
## PhoneShell's bar; the studio's menu bar, its menus folded into Menu,
## at 600 and 768 with a mouse), in dark and in light, the model is named
## "Untitled", then a 60-letter name, then one of 182 letters, and each time:
##   fit     every control of the bar shown inside the window; the studio's
##           bar on one line, its own height
##   target  on a phone each a finger's 44 points (a mouse's bar is the
##           desk's 32, studioshell)
##   kept    the mark, the name, Undo and Menu always; on the studio's bar
##           Redo, Share and Account too; on a phone Redo where the name
##           keeps PhoneShell.NAME_LEAST, More's Edit having it where not
##   cut     a name wider than its room drawn cut with "…" and whole in the
##           field's tooltip; a name that fits drawn whole
## and the bar is pictured, cropped to it, as DIR/topbar_<W>_<dark|light>.png
## (the long name). On a phone, then, signed out (Sign in on the bar) and in,
## in en, de, fr and es, with changes not saved, and with Share grown in
## place, the window unchanged: every control inside it (reds21). By hand at
## PROBE_SIZE=360x780 too. Exits 1 on any FAIL.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
## The bar's names, 60 letters and many more.
const LONG := "The Harbour Lighthouse, the Keeper's Cottage and a Long Pier"
const NAMES: Array[String] = ["Untitled", LONG]

var _main: Node
var _bar: ModelBar
var _phone: Control
var _pictures: String = ""
var _failed: int = 0
var _size: Vector2i
var _is_phone: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("topbar_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	if not _pictures.is_empty():
		DirAccess.make_dir_recursive_absolute(_pictures)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_size = DisplayServer.window_get_size()
	# As a browser this size lays it out (Phone._wanted): a phone where the
	# short side is under 600 points and the long one under 1000; the
	# studio's own bar with a mouse above that.
	_is_phone = mini(_size.x, _size.y) < int(Phone.NARROW) and maxi(_size.x, _size.y) < int(Phone.PHONE_LONG)
	Phone._on = 1 if _is_phone else 0
	Phone._wide = false
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = _is_phone
	Account.where = "user://probe_session.json"
	Account._clear()
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	var across: float = Room.across()
	var down: float = Room.down()
	var factor: float = main_script.sized_factor(across, down, true, ShellPrefs.interface_size(), _is_phone)
	root.content_scale_factor = factor
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_phone = _main.get("_phone")
	if _phone != null:
		_phone.set("holds_scale", true)
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	root.content_scale_factor = factor
	await _frames(30)
	_bar = _main.get("_bar")
	var store: ModelStore = _main.get("_store")
	store.keeps = false
	print("topbar_probe: %d x %d as a %s, %.3f units to the point, %d letters in the long name" % [_size.x,
		_size.y, "phone" if _is_phone else "browser with a mouse", 1.0 / _points(1.0), LONG.length()])
	if _is_phone and _phone == null:
		_check("the phone's layout is made", false)
		quit(1)
		return
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(10)
		for name: String in NAMES + [LONG + " " + LONG + " " + LONG]:
			await _named(name)
			_read(name, dark)
			if name == LONG:
				await _picture(dark)
	if _is_phone:
		await _accounts()
	print("")
	print("topbar_probe: %d FAIL" % _failed)
	quit(1 if _failed > 0 else 0)


## Signed out (Sign in on the bar, as a guest on a deployment with accounts has
## it) and signed in, in each language, with changes not saved (the dot):
## every control inside the window, with the long name; then Share grown in
## place, the window as it was (reds21: uxfixY's Welcome back found Share 3
## points past a 390 screen's edge, the bar shared only when the window or a
## fold changed).
func _accounts() -> void:
	var account: Account = _main.get("_account")
	_main.set("_start_decided", true)
	BwTheme.set_dark(self, true)
	await _frames(10)
	for lang: String in ["en", "de", "fr", "es"]:
		Language.choose(lang)
		await _frames(10)
		for signed: bool in [false, true]:
			if signed:
				account.email = "topbar-probe@example.com"
				account._access = "probe.signed.in"
				account._expires_at = Time.get_unix_time_from_system() + 3600.0
				account.state = Account.State.SIGNED_IN
			else:
				account.email = ""
				account._access = ""
				account.state = Account.State.SIGNED_OUT
			account.changed.emit()
			await _frames(5)
			# Main shows Sign in to a guest of a deployment with accounts; the
			# checks' port 9 is none, so it is shown as it would be there.
			_phone.call("show_sign_in", not signed)
			# Changes not saved: the name's dot on the bar too.
			_main.call("_on_model_edited")
			await _named(LONG)
			await _frames(10)
			_read(LONG, true, ", %s, signed %s, not saved" % [lang, "in" if signed else "out"])
	Language.choose("en")
	account.email = ""
	account._access = ""
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	_phone.call("show_tabs", 1)
	await _frames(5)
	# A control of the bar grown in place, the window unchanged (words measured
	# only once drawn, a face come later): the bar shared again for it, as the
	# switch's words always were. Share wider by its words' size, then back.
	var share: Button = (_phone.call("controls_by_name") as Dictionary).get("phone_share") as Button
	if share != null:
		var was: int = share.get_theme_font_size(&"font_size")
		share.add_theme_font_size_override(&"font_size", roundi(was * 1.4))
		await _frames(10)
		_read(LONG, true, ", Share's words grown in place")
		share.add_theme_font_size_override(&"font_size", was)
		await _frames(10)
		_read(LONG, true, ", Share's words back")


## Units to the point now (the browser's scale, as the bars are laid out).
func _points(units: float) -> float:
	return units / Phone.per_point(root) if _is_phone else units / AppHeader.points(_bar)


## The model named as a person names it: typed into its field.
func _named(name: String) -> void:
	var field: LineEdit = _bar.get("_name")
	field.text = name
	field.text_changed.emit(name)
	await _frames(20)


## The bar: the phone's top row, or the studio's.
func _row() -> Container:
	if _is_phone:
		var top: Control = _phone.call("controls_by_name")["app_header"]
		return top.get_child(0) as Container
	return _bar.brand.get_parent() as Container


func _read(name: String, dark: bool, case: String = "") -> void:
	var said: String = "%d %s, %d letters%s" % [_size.x, "dark" if dark else "light", name.length(), case]
	var room: Rect2 = root.get_visible_rect()
	var row: Container = _row()
	var least: float = Phone.TARGET - 0.5
	var out: PackedStringArray = []
	var small: PackedStringArray = []
	var laid: PackedStringArray = []
	for child: Node in row.get_children():
		var control: Control = child as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var at: Rect2 = control.get_global_rect()
		var called: String = str(control.name)
		laid.append("%s %.0f+%.0f" % [called, _points(at.position.x), _points(at.size.x)])
		if at.position.x < room.position.x - 0.5 or at.end.x > room.end.x + 0.5:
			out.append("%s %d..%d of %d" % [called, roundi(at.position.x), roundi(at.end.x), roundi(room.end.x)])
		# A finger's target on a phone: what is pressed (a button, the name's
		# field, Simple | Full's buttons).
		if _is_phone and (control is BaseButton or control is LineEdit or control.name == &"controls_switch"):
			var tall: float = _points(at.size.y)
			var wide: float = _points(at.size.x)
			if control.name == &"controls_switch":
				tall = _points(control.get_child(0).get_child(0).get_global_rect().size.y)
			if tall < least or wide < least:
				small.append("%s %.0fx%.0f" % [called, wide, tall])
	print("  --    %s: %s (points)" % [said, ", ".join(laid)])
	_check("%s: every control inside the window (%s)" % [said, ", ".join(out)], out.is_empty())
	if _is_phone:
		_check("%s: each a 44-point target (%s)" % [said, ", ".join(small)], small.is_empty())
	else:
		# One line: the header its own height, nothing wrapped under it.
		_check("%s: the bar on one line (%.0f units, its own %.0f)" % [said, _bar.size.y,
			_bar.custom_minimum_size.y], _bar.size.y <= _bar.custom_minimum_size.y + 1.0)
	# What is kept, whatever the name.
	var named: Dictionary = _phone.call("controls_by_name") if _is_phone else _bar.controls_by_name()
	var kept: Dictionary = {"the name": _bar.get("_name")}
	if _is_phone:
		# A touch screen's one menu button (uxfixI) is its mark's place.
		kept.merge({"Undo": named.get("phone_undo"), "Menu": named.get("app_menu")})
	else:
		kept.merge({"the mark": named.get("app_home"), "Menu": _bar.more, "Undo": _bar.undo_button, "Redo": _bar.redo_button,
			"Share": _bar.share_button, "Account": named.get("account")})
	var missing: PackedStringArray = []
	for key: String in kept:
		var control: Control = kept[key] as Control
		if control == null or not control.is_visible_in_tree():
			missing.append(key)
	_check("%s: %s shown" % [said, ", ".join(kept.keys())] + ("" if missing.is_empty() else " (not: %s)" % ", ".join(missing)),
		missing.is_empty())
	if _is_phone:
		var redo: Control = named.get("phone_redo") as Control
		var field: Control = named.get("phone_name") as Control
		var redo_shown: bool = redo != null and redo.is_visible_in_tree()
		_check("%s: Redo on the bar, or in More where the name would be under %d points (name %.0f, Redo %s)" % [said,
			int(PhoneShell.NAME_LEAST), _points(field.size.x), "on the bar" if redo_shown else "in More"],
			redo_shown or bool(_phone.call("more_holds", "redo")))
	# The name: cut with "…" past its room, whole in the tooltip; whole where it fits.
	var name_field: LineEdit = _bar.get("_name")
	var shown: Label = name_field.get_node_or_null(^"shown_name") as Label
	if not _check("%s: the name drawn over its field" % said, shown != null and shown.visible):
		return
	var font: Font = shown.get_theme_font("font")
	var font_size: int = shown.get_theme_font_size("font_size")
	var space: float = name_field.size.x - shown.offset_left + shown.offset_right
	var words: float = font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var drawn: float = font.get_string_size(shown.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if words <= space + 0.5:
		_check("%s: the name fits and is drawn whole (%.0f of %.0f units)" % [said, words, space], shown.text == name)
		return
	var head: String = shown.text.trim_suffix("…")
	# Cut with the one "…" right after a letter, in its room, and filling it:
	# the next longer cut (a space or comma passed over) would not fit.
	var letters: int = head.length() + 1
	while letters < name.length() and name.left(letters).rstrip(" ,;:-–—·") == head:
		letters += 1
	var more: String = name.left(letters).rstrip(" ,;:-–—·") + "…"
	var fuller: float = font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_check("%s: the name is cut \"%s\" (%.0f of %.0f units; a letter more %.0f) and whole in the tooltip" % [said,
		shown.text, drawn, space, fuller], shown.text.ends_with("…") and not shown.text.ends_with(" …")
		and not shown.text.contains("...") and name.begins_with(head) and drawn <= space + 0.5
		and (fuller > space or letters >= name.length()) and name_field.tooltip_text == name)


## The bar's own height in units: the header's, as laid out.
func _bar_tall() -> float:
	if _is_phone:
		return (_phone.call("controls_by_name")["app_header"] as Control).size.y
	return _bar.size.y


## The bar cropped from the window: DIR/topbar_<W>_<dark|light>.png.
func _picture(dark: bool) -> void:
	if _pictures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var scale: float = float(image.get_width()) / root.get_visible_rect().size.x
	var tall: int = mini(image.get_height(), ceili((_bar_tall() + 2.0) * scale))
	var strip: Image = image.get_region(Rect2i(0, 0, image.get_width(), tall))
	var file: String = _pictures.path_join("topbar_%d_%s.png" % [_size.x, "dark" if dark else "light"])
	strip.save_png(file)
	print("  --    pictured %s (%dx%d)" % [file, strip.get_width(), strip.get_height()])
