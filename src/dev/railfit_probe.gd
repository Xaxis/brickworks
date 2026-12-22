## The phone's rail on a short window, and Settings in More's head on every
## size (railfit, 2026-12-03).
##
##   godot --path . --resolution 940x940 --script src/dev/railfit_probe.gd -- --pictures=DIR
##
## A phone by default (--phone says so); --tablet, in a 1280 x 1024 window,
## is railfit_tablet_probe, which the suite runs.
##
## livereds373 brought More onto the screen at 130% and 150% on a phone on
## its side by shrinking the rail's buttons to fit: the lead saw Parts,
## Turn, Tip, Select and Delete drawn as specks and Colour's swatch over its
## word (844 x 390 at 150%). And on a 1024 x 768 tablet Settings was the
## last row of More's Tools, below the panel's foot. Laid out here as a
## browser of each size lays the studio out (sizes_probe's way: the window
## sized inside Xvfb's larger screen, the browser's scale set, Interface
## size and the language chosen as Settings chooses them):
##
##   --phone   844 x 390, 667 x 375 and 932 x 430 at 100, 115, 130 and 150%,
##             in English, German, French and Spanish: every rail button
##             wholly in the window and under the header, none over
##             another, each at least 44 points both ways; its picture as
##             tall as at 100% (24 points); Colour's swatch inside its
##             picture's place and clear of its word; the word shown whole
##             or, where the rail drops its words, none. Then More at 844 x
##             390 and 390 x 844 (100% and 150%).
##   --tablet  More at 1024 x 768, 768 x 1024 and 1280 x 800 (100% and 150%,
##             English and German), and the Colour and Open recent sheets
##             at 1024 x 768.
## More's checks: the sheet wholly on the screen; Settings in its head, on
## the screen, a fingertip tall, and pressed it opens Settings; Account
## beside it where the head has room. A picture of each in --pictures
## (not --shots or --out: the app's own arguments).
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")

const LEAST := Phone.TARGET - 0.5
const TOOLS: Array[String] = ["parts", "colour", "move", "turn", "delete", "more"]

var _main: Node
var _phone: PhoneShell
var _shell: Shell
var _pictures: String = "user://railfit"
var _tablet: bool = false
var _failures: int = 0
var _checks: int = 0
var _lang: String = "en"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("railfit_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg == "--tablet":
			_tablet = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var first: Vector2i = Vector2i(1024, 768) if _tablet else Vector2i(844, 390)
	root.size = first
	await _frames(4)
	# As a browser of this size lays it out with a finger (sizes_probe).
	Phone._on = 1
	Phone._wide = _tablet
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	root.content_scale_factor = _factor(first, 1.0)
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
	_phone = _main.get("_phone") as PhoneShell
	if _phone == null:
		_ok(false, "the phone's layout is made")
		_finish()
		return
	_phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	_shell = _main.get("_shell")
	(_main.get("_store") as ModelStore).keeps = false
	_shell.run("new")
	await _frames(20)
	if _tablet:
		await _tablets()
	else:
		await _phones()
	await _lay(first, 1.0, "en")
	_finish()


func _phones() -> void:
	for lang: String in ["en", "de", "fr", "es"]:
		for size: Vector2i in [Vector2i(844, 390), Vector2i(667, 375), Vector2i(932, 430)]:
			for scale: float in [1.0, 1.15, 1.3, 1.5]:
				await _lay(size, scale, lang)
				await _rail(size, scale, lang)
	for lang: String in ["en", "de"]:
		for size: Vector2i in [Vector2i(844, 390), Vector2i(390, 844)]:
			for scale: float in [1.0, 1.5]:
				await _lay(size, scale, lang)
				await _more(size, scale, lang)


func _tablets() -> void:
	for lang: String in ["en", "de"]:
		for size: Vector2i in [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(1280, 800)]:
			for scale: float in [1.0, 1.5]:
				await _lay(size, scale, lang)
				await _more(size, scale, lang)
	# The other sheets at 1024 x 768: how much of each is below its foot,
	# and which of its rows (the brief's ask: is the most used one there).
	await _lay(Vector2i(1024, 768), 1.0, "en")
	for what: Array in [["colour", "Colour"], ["recent", "Open recent"], ["part", "This part"]]:
		_close_sheets()
		await _frames(5)
		match str(what[0]):
			"colour":
				_phone.call("_chose", "colour")
			"recent":
				_phone.call("_show_recent")
			"part":
				_phone.open_context("Brick 2 x 4")
		await _frames(30)
		# A part's sheet is titled with the part's name.
		var sheet: Control = _sheet("Brick 2 x 4" if what[0] == "part" else str(what[1]))
		var scrolls: Array[Node] = []
		if sheet != null:
			scrolls = sheet.find_children("*", "ScrollContainer", true, false)
		if scrolls.is_empty():
			print("  --    %s at 1024 x 768: not open, or no list" % what[1])
			continue
		var scroll: ScrollContainer = scrolls[0] as ScrollContainer
		var list: Control = scroll.get_child(0) as Control
		var foot: float = scroll.get_global_rect().end.y
		var under: Array[String] = []
		for row: Node in list.find_children("row_*", "Button", true, false):
			if (row as Control).get_global_rect().end.y > foot + 0.5:
				under.append(str(row.get_meta("command", row.name)))
		print("  --    %s at 1024 x 768: its list %d tall in a room of %d, %d below the foot; rows below: %s"
			% [what[1], roundi(list.size.y), roundi(scroll.size.y), maxi(0, roundi(list.size.y - scroll.size.y)),
				", ".join(under) if not under.is_empty() else "none"])
		await _picture("1024x768_%s" % str(what[0]))
	_close_sheets()
	await _frames(10)


## The window at [param size], at Interface size [param scale], in
## [param lang], laid out as a browser of that size lays it out.
func _lay(size: Vector2i, scale: float, lang: String) -> void:
	if lang != _lang:
		Language.choose(lang)
		_lang = lang
		await _frames(10)
	ShellPrefs.put("interface_size", scale)
	root.size = size
	await _frames(2)
	root.content_scale_factor = _factor(size, scale)
	await _frames(40)


func _factor(size: Vector2i, scale: float) -> float:
	if _tablet:
		return Phone.tablet_factor(float(size.x), float(size.y)) * scale
	var main_script: GDScript = load("res://src/main.gd")
	return main_script.sized_factor(float(size.x), float(size.y), true, scale, true)


func _rail(size: Vector2i, scale: float, lang: String) -> void:
	var label: String = "%dx%d_%d_%s" % [size.x, size.y, roundi(scale * 100.0), lang]
	var k: float = Phone.per_point(root)
	var screen: Rect2 = root.get_visible_rect()
	var named: Dictionary = _phone.controls_by_name()
	var rects: Array[Rect2] = []
	var words: int = 0
	var sizes: Array[String] = []
	var bad: Array[String] = []
	_ok(_phone.side, "%s: laid out as a phone on its side" % label)
	for what: String in TOOLS:
		# Each draws its own picture and word (BwToolButton, lookrules2 12-07):
		# its Button text and icon stay empty, and read here they said every
		# picture was 0 points and no word was shown (railsave, 12-22).
		var button: BwToolButton = named.get("phone_" + what) as BwToolButton
		if button == null or not button.is_visible_in_tree():
			bad.append("%s not shown" % what)
			continue
		var at: Rect2 = button.get_global_rect()
		rects.append(at)
		if not screen.grow(0.5).encloses(at):
			bad.append("%s off the window %s" % [what, _r(at)])
		if at.position.y < _phone.top_height() - 0.5:
			bad.append("%s under the header" % what)
		if at.size.x / k < LEAST or at.size.y / k < LEAST:
			bad.append("%s %.0f x %.0f points" % [what, at.size.x / k, at.size.y / k])
		# 24 points as the app draws its pictures in this window, in whole
		# units (Icons.icon_for): at 932 x 430, 23.3 points. A shrunk
		# picture is under it; under 23 points fails whatever the rounding.
		var full: float = float(maxi(1, roundi(float(_phone.call("p", 24.0))))) / k
		var picture: Texture2D = button.picture
		var high: float = float(picture.get_height()) / k if picture != null else 0.0
		sizes.append("%.1f" % high)
		if high < maxf(full - 0.05, 23.0):
			bad.append("%s's picture %.1f points (%.1f at 100%%)" % [what, high, full])
		var face: StyleBox = button.get_theme_stylebox("normal")
		# Where the button draws its picture, in its own units.
		var art: Rect2 = button.picture_rect()
		if picture != null and not Rect2(Vector2.ZERO, button.size).grow(0.5).encloses(art):
			bad.append("%s's picture drawn off its button %s in %s" % [what, _r(art), _r(Rect2(Vector2.ZERO, button.size))])
		var beside: bool = button.lay == BwToolButton.Lay.BESIDE
		# The word as it draws it, in the language shown; "" where the rail
		# drops its words (_share_row).
		var said: String = button.atr(button.word) if not button.word.is_empty() else ""
		if not said.is_empty():
			words += 1
			var font: Font = button.get_theme_font("font")
			var font_size: int = button.get_theme_font_size("font_size")
			var wide: float = font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			# Beside its picture the word has what the picture leaves across;
			# over it, the face's width. Down, the picture, the gap and the
			# word's capitals as it lays them (BwToolButton.needs).
			var room_across: float = button.size.x - face.get_minimum_size().x \
				- (art.size.x + button.gap if beside else 0.0)
			var needs: Vector2 = button.needs()
			if needs.y > button.size.y + 0.5:
				bad.append("%s's picture and word need %.1f down, the button is %.1f" % [what, needs.y, button.size.y])
			if wide > room_across + 0.5:
				bad.append("%s's word \"%s\" %.0f wide in %.0f" % [what, said, wide, room_across])
			# Colour's swatch, drawn over the button (RowPicture) round the
			# picture's middle: clear of the word beside or under it.
			if what == "colour":
				var swatch: float = 9.5 * art.size.y / 24.0
				if beside:
					var word_left: float = art.end.x + button.gap
					var disc_right: float = art.get_center().x + swatch
					if disc_right > word_left + 0.5:
						bad.append("Colour's swatch reaches %.1f across, its word starts at %.1f" % [disc_right, word_left])
				else:
					var word_top: float = art.end.y + button.gap
					var disc_foot: float = art.get_center().y + swatch
					if disc_foot > word_top + 0.5:
						bad.append("Colour's swatch reaches %.1f, its word starts at %.1f" % [disc_foot, word_top])
	for i: int in rects.size():
		for j: int in range(i + 1, rects.size()):
			if rects[i].grow(-0.5).intersects(rects[j].grow(-0.5)):
				bad.append("%s over %s" % [TOOLS[i], TOOLS[j]])
	_ok(words == 0 or words == TOOLS.size(),
		"%s: the rail's words all shown or none (%d of %d)" % [label, words, TOOLS.size()])
	var rail: float = _phone.rail_width() / k
	var model: float = (screen.size.x - _phone.rail_width()) / k
	var columns: int = (_phone.get("_row").get_child(0) as GridContainer).columns
	_ok(bad.is_empty(), "%s: every rail button on the window, whole, a fingertip, its picture full size: "
		% label + ("yes" if bad.is_empty() else "; ".join(bad.slice(0, 6))))
	print("  --    %s: %d column%s, %s, pictures %s points, rail %.0f points, model %.0f of %.0f" % [label,
		columns, "" if columns == 1 else "s", str(_phone.get("_rail_mode")),
		"/".join(sizes), rail, model, screen.size.x / k])
	if lang == "en" or scale >= 1.5 or size == Vector2i(667, 375):
		await _picture("rail_" + label)


func _more(size: Vector2i, scale: float, lang: String) -> void:
	var label: String = "%dx%d_%d_%s" % [size.x, size.y, roundi(scale * 100.0), lang]
	var k: float = Phone.per_point(root)
	var screen: Rect2 = root.get_visible_rect()
	_close_sheets()
	await _frames(5)
	_phone.call("_chose", "more")
	await _frames(30)
	var named: Dictionary = _phone.controls_by_name()
	var sheet: Control = named.get("phone_panel_more") as Control
	var settings: Button = named.get("phone_sheet_more_settings") as Button
	var account: Button = named.get("phone_sheet_more_account") as Button
	_ok(sheet != null and screen.grow(0.5).encloses(sheet.get_global_rect()),
		"%s: More wholly on the screen %s" % [label, _r(sheet.get_global_rect()) if sheet != null else "(none)"])
	# Settings and Account tiles of More's grid (bd58e69a0, 12-09), its last
	# ones, brought into sight by a finger's drag where the grid is taller
	# than the sheet: by the list that scrolls them, however deep in it.
	for row: Button in [settings, account]:
		var list: Node = row.get_parent() if row != null else null
		while list != null and not list is ScrollContainer:
			list = list.get_parent()
		if list != null:
			(list as ScrollContainer).ensure_control_visible(row)
	await _frames(6)
	var shown: bool = settings != null and settings.is_visible_in_tree()
	var at: Rect2 = settings.get_global_rect() if shown else Rect2()
	_ok(shown and screen.grow(0.5).encloses(at) and sheet.get_global_rect().grow(0.5).encloses(at)
		and at.size.y / k >= LEAST and at.size.x / k >= LEAST,
		"%s: Settings a row of More, on the screen once scrolled to: %s \"%s\" %s" % [label,
			"yes" if shown else "no", _tile_words(settings) if shown else "", _r(at)])
	var account_shown: bool = account != null and account.is_visible_in_tree()
	if account_shown:
		var account_at: Rect2 = account.get_global_rect()
		_ok(screen.grow(0.5).encloses(account_at) and account_at.size.y / k >= LEAST
			and account_at.size.x / k >= LEAST and not _tile_words(account).is_empty(),
			"%s: Account the row under it, on the screen: \"%s\" %s" % [label, _tile_words(account),
				_r(account_at)])
	else:
		print("  --    %s: no Account row (signed out of a window without accounts)" % label)
	# More's title whole or not drawn: never a cut word ("Meh", "Mor").
	var title: Label = (_phone.get("_more") as Object).get("_title") as Label
	if title != null and title.is_visible_in_tree():
		# In the words it draws: the Label keeps English and translates as it draws.
		var title_words: String = title.atr(title.text)
		var title_font: Font = title.get_theme_font("font")
		var title_wide: float = title_font.get_string_size(title_words, HORIZONTAL_ALIGNMENT_LEFT, -1,
			title.get_theme_font_size("font_size")).x
		var drawn: bool = title.self_modulate.a > 0.0
		_ok(not drawn or title_wide <= title.size.x + 0.5,
			"%s: More's title \"%s\" whole (%.0f in %.0f) or not drawn: %s" % [label, title_words,
				title_wide, title.size.x, "drawn" if drawn else "not drawn"])
	# A tile's words whole: each word on one line of its Label, never broken
	# inside it ("Spe|ich", "Ope|n": More 77 points wide at 150%, railsave),
	# in the two lines it shows.
	for button: Button in [settings, account]:
		if button != null and button.is_visible_in_tree():
			var words: Label = button.find_child("Words", true, false) as Label
			var said: String = _tile_words(button)
			var widest: float = 0.0
			if words != null:
				var font: Font = words.get_theme_font("font")
				var font_size: int = words.get_theme_font_size("font_size")
				for word: String in said.split(" ", false):
					widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
			_ok(words != null and not said.is_empty() and widest <= words.size.x + 0.5
				and words.get_line_count() <= words.max_lines_visible,
				"%s: \"%s\" whole on its tile (widest word %.0f in %.0f, %d lines)" % [label, said, widest,
					words.size.x if words != null else 0.0, words.get_line_count() if words != null else 0])
	await _picture("more_" + label)
	if shown:
		settings.pressed.emit()
		await _frames(30)
		var dialog: Control = _main.get("_controls") as Control
		_ok(dialog != null and dialog.is_visible_in_tree() and not _phone.get("_more").call("is_open"),
			"%s: Settings pressed opens Settings, and More goes" % label)
		if dialog != null:
			dialog.hide()
		await _frames(10)
	_close_sheets()
	await _frames(5)


## The words a tile of More draws, in the language shown: its Label's
## (PhoneShell.Sheet.add_tile), the tile's own text being empty.
func _tile_words(tile: Button) -> String:
	var words: Label = tile.find_child("Words", true, false) as Label if tile != null else null
	return words.atr(words.text) if words != null else ""


func _sheet(title: String) -> Control:
	for sheet: Variant in _phone.get("_sheets"):
		if str((sheet as Object).get("title")) == title:
			return sheet as Control
	return null


func _close_sheets() -> void:
	for sheet: Variant in _phone.get("_sheets"):
		if bool((sheet as Object).call("is_open")):
			(sheet as Object).call("close", false)


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(_pictures).path_join(name + ".png"))


func _r(at: Rect2) -> String:
	return "(%d,%d %dx%d)" % [roundi(at.position.x), roundi(at.position.y), roundi(at.size.x), roundi(at.size.y)]


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if cond:
		print("  ok    ", what)
	else:
		_failures += 1
		print("  FAIL  ", what)


func _finish() -> void:
	print("\nrailfit probe: %d checks, %s" % [_checks, "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures > 0 else 0)
