## simplemore2: Simple's round 2 (docs/SIMPLE_MORE.md, rungs 3 and 4, and the
## header in every language), as a person uses it: the controls fit in de,
## fr and es at 100% and 150%, chosen at the start and mid-session; a hold
## on a placed part opens more like it, its family beside it, and a tap
## swaps it in place or says why not; the same hold then a drag lifts the
## part with what stands on it, Copy copies that stack, one Undo each; a
## part held by two under it stays; a part on its side from Full is left as
## it is; and what Simple saved opens in Full as Full writes it.
##
##   PROBE_SIZE=390x844 tools/probe.sh simplemore2_probe -- --lang=de --pictures=DIR
##   PROBE_SIZE=1280x800 tools/probe.sh simplemore2_probe -- --desktop --lang=es --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/simplemore2_probe.gd
##   godot --headless --path . --script src/dev/simplemore2_probe.gd -- --headless-ok
## (tools/probe.sh simplemore2_probe -- --headless-ok runs it headless.)
##
## --case= words, like, refuse, rider, slope, stack, two, side, save (all when
## not said); --lang=CODE the language the app starts in (words checks it
## first, then switches through the others).
##   words   Save, Share and Fit, the tabs, the row and its More, the colours
##           and Turn, Copy and Delete: inside the window, none over another,
##           no word cut, in each language (and at 150% in a window)
##   like    a 1 x 4 on two posts: a hold opens more like it (it lit first,
##           its family next); a 1 x 2 is refused (it would stand on
##           nothing), a 1 x 6 swapped in on the posts, one Undo
##   refuse  a 1 x 4 between two bricks: a 1 x 6 refused (no room, what is
##           in the way lit), a 1 x 2 swapped in, one Undo
##   rider   a 1 x 4 with a 1 x 1 on its end: a 1 x 2 refused (the 1 x 1
##           would be left in the air), a 1 x 6 swapped in under it
##   slope   a 45 degree slope swapped for a 33, one Undo
##   stack   three bricks high, held by the bottom one: all three lit and
##           lifted; dragged, laid on studs together, one Undo; Copy copies
##           the three, one Undo
##   two     a brick across two others: a hold on one lifts it alone
##   side    a brick with a part on its side from Full on it: the hold's
##           lift refused with why, nothing moved
##   save    a swap and a stack moved, saved in Simple, opened in Full: the
##           same parts, and Full's own save of it byte for byte
## Exits non-zero when a check fails.
extends "res://src/dev/simplemore_probe.gd"

var _start_lang: String = ""
## The first part's place, a 1 x 4 (or 2 x 4) put by the tray on the plate,
## and its long way: the scenes are laid from it, on its studs.
var _t0 := Transform3D()
var _long := Vector3.RIGHT
## The sheet's tiles after its own, shown before every part's order was made.
var _shown_early: Array = []
## Where a part on the plate has its foot (the plate's top, under its studs).
var _plate_top: float = 0.0


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			_start_lang = arg.get_slice("=", 1)
	# Chosen before the app starts: Simple is made in it from the first.
	if not _start_lang.is_empty():
		Language.choose(_start_lang)
	if not await _start("words,like,refuse,rider,slope,stack,two,side,save"):
		return
	for one: String in ["words", "like", "refuse", "rider", "slope", "stack", "two", "side", "save"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"words":
				await _case_words()
			"like":
				await _case_like()
			"refuse":
				await _case_refuse2()
			"rider":
				await _case_rider()
			"slope":
				await _case_slope()
			"stack":
				await _case_stack()
			"two":
				await _case_two()
			"side":
				await _case_side()
			"save":
				await _case_save2()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _probe_name() -> String:
	return "simplemore2_probe"


func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


# -- words ---------------------------------------------------------------------------


func _case_words() -> void:
	await _fresh()
	var a: int = await _put("3001", 4, _base_point(0.0, 0.0))
	await _seat_done()
	if not _check("a 2 x 4 down", a != 0):
		return
	_builder.clear_selection()
	await _tap_part(_top_point(a))
	_check("it is chosen, so Turn, Copy and Delete show", _builder.selection.has(a)
		and _simple.call("button", "copy").is_visible_in_tree())
	if not _start_lang.is_empty():
		await _words_fit("%s from the start" % _start_lang, _start_lang)
		await _shot("words_%s_start" % _start_lang)
	var sizes: Array = [1.0] if _headless() else [1.0, 1.5]
	for size: float in sizes:
		for lang: String in ["de", "fr", "es", "en"]:
			Language.choose(lang)
			if not _headless():
				ShellPrefs.put("interface_size", size)
				_main.call("_match_screen_density")
			await _frames(12)
			if not _builder.selection.has(a):
				_builder.select_brick(a, false)
				await _frames(3)
			var tag: String = "%s %d%% mid-session" % [lang, roundi(size * 100.0)]
			await _words_fit(tag, lang, size < 1.25)
			if lang != "en":
				await _shot("words_%s_%d" % [lang, roundi(size * 100.0)])
	Language.choose("en")
	if not _headless():
		ShellPrefs.put("interface_size", 1.0)
		_main.call("_match_screen_density")
	await _frames(12)


## Every control Simple draws over the model, in the language and size
## shown: inside the window, no word cut, none over another.
func _words_fit(tag: String, lang: String, roomy: bool = true) -> void:
	await _frames(2)
	var window: Rect2 = root.get_visible_rect()
	var named: Dictionary = _simple.call("controls_by_name")
	_check("%s: Simple's controls made in it (%s)" % [tag, str(_simple.get("_built_in"))],
		str(_simple.get("_built_in")) == TranslationServer.get_locale())
	var outside: PackedStringArray = []
	var cut: PackedStringArray = []
	for key: Variant in named:
		var c: Control = named[key]
		if c == null or not c.is_visible_in_tree() or str(key).begins_with("simple_more_part_") \
				or str(key) == "simple_more_search":
			continue
		var rect: Rect2 = c.get_global_rect()
		if rect.position.x < window.position.x - 0.5 or rect.end.x > window.end.x + 0.5 \
				or rect.position.y < window.position.y - 0.5 or rect.end.y > window.end.y + 0.5:
			outside.append("%s x%.0f-%.0f" % [key, rect.position.x, rect.end.x])
		var why: String = _cut_words(c)
		if not why.is_empty():
			cut.append("%s %s" % [key, why])
	_check("%s: every control inside the %.0f x %.0f window%s" % [tag, window.size.x, window.size.y,
		"" if outside.is_empty() else " — past it: " + ", ".join(outside)], outside.is_empty())
	_check("%s: no word cut%s" % [tag, "" if cut.is_empty() else " — " + "; ".join(cut)], cut.is_empty())
	var buttons: Array = []
	for what: String in ["save", "share", "fit", "undo", "redo", "turn", "copy", "delete"]:
		var b: Button = _simple.call("button", what)
		if b != null and b.is_visible_in_tree():
			buttons.append([what, b.get_global_rect()])
	var over: PackedStringArray = []
	for i: int in buttons.size():
		for j: int in range(i + 1, buttons.size()):
			var r: Rect2 = (buttons[i][1] as Rect2).grow(-0.5).intersection((buttons[j][1] as Rect2).grow(-0.5))
			if r.size.x > 0.0 and r.size.y > 0.0:
				over.append("%s over %s" % [buttons[i][0], buttons[j][0]])
	_check("%s: no button over another (%d shown)%s" % [tag, buttons.size(),
		"" if over.is_empty() else " — " + ", ".join(over)], over.is_empty())
	# Simple's line (here a chosen part's "drag it to move it") over none of
	# them: at 150% on a 390 phone German's three lines hid Save and Share.
	var line: Control = _simple.get("_pill")
	var line_words: Label = _simple.get("_pill_words")
	var under: PackedStringArray = []
	if line != null and line.visible:
		for b: Array in buttons:
			if (b[1] as Rect2).grow(-0.5).intersects(line.get_global_rect().grow(-0.5)):
				under.append(b[0])
	_check("%s: the line (%s) over no button%s" % [tag, "\"%s\" at %s" % [line_words.text,
		str(line.get_global_rect())] if line != null and line.visible else "stepped aside",
		"" if under.is_empty() else " — over " + ", ".join(under)], under.is_empty())
	# With room (100%) the line is there and says all it says: made again in
	# a new language, it measured a word to a row and stepped aside. What it
	# says is its line(): a gesture's hint only its first two times on a
	# device (ShellPrefs.first_use), then nothing, the line put away.
	# A hint of two parts taller than the band says its first part whole, as
	# the band is laid out (SimpleLayer._lay_pill: "words taller than it say
	# their first part"): German's and French's "drag it · tap a colour" do
	# at 100%, which ngint never showed here (the bar's "1 selected" stood
	# in the line then; now a fact is no news, and the hint shows).
	# On a phone, outside the frame, the phone's one status line says Simple's
	# words and the line over the model is held out of sight (4f1f2b692,
	# 12-08): there it is the status line that says them, cut at its last
	# " · " parts first where they are longer than it.
	var phone: Node = _main.get("_phone")
	var strip: Label = phone.get("_strip_words") if phone != null and not bool(_simple.call("framed")) else null
	if roomy and strip != null:
		var says: String = TranslationServer.translate(str(_simple.call("status_words")))
		var lead: String = says.get_slice(" · ", 0) if says.contains(" · ") else says
		_check("%s: ...the phone's status line says it whole with room (\"%s\" of \"%s\")" % [tag, strip.text,
			says], not says.is_empty() and strip.is_visible_in_tree() and (strip.text == says or strip.text == lead))
	elif roomy:
		var said: String = str(_simple.call("line"))
		var first: String = said.get_slice(" · ", 0) if said.contains(" · ") else said
		_check("%s: ...shown whole with room (\"%s\" of \"%s\")" % [tag, line_words.text if line != null else "",
			said], said.is_empty() and line != null and not line.visible
			or line != null and line.visible and (line_words.text == said or line_words.text == first))
	var save: Button = _simple.call("button", "save")
	var share: Button = _simple.call("button", "share")
	_note2("%s: Save shows \"%s\", Share \"%s\" (a word left off is its pointer's: \"%s\", \"%s\"); tabs %s" % [
		tag, save.atr(save.text), share.atr(share.text), save.atr(save.tooltip_text),
		share.atr(share.tooltip_text), _tab_words()])
	_check("%s: Save and Share each say their word, shown or to the pointer" % tag,
		not save.atr(save.text + save.tooltip_text).is_empty() and not share.atr(share.text + share.tooltip_text).is_empty())
	# Its word is a tool button's own, drawn under its picture (BwToolButton,
	# 13402261a, 12-07), not the button's text.
	var more: Button = _simple.get("_more_parts")
	var said: String = ""
	if more != null:
		said = more.atr(str(more.get("word"))) if "word" in more else more.atr(more.text)
	var wanted: String = TranslationServer.translate("More")
	_check("%s: the row's More says \"%s\" (\"%s\")" % [tag, wanted, said], said == wanted)
	if lang != "en":
		_check("%s: ...in the language chosen, not English" % tag, said != "More" or Language.says("More").is_empty())


func _tab_words() -> String:
	var out: PackedStringArray = []
	for key: Variant in _simple.call("controls_by_name"):
		if str(key).begins_with("simple_group_"):
			var tab: Button = (_simple.call("controls_by_name") as Dictionary)[key]
			out.append("%s %.0f" % [tab.atr(tab.text), tab.size.x])
	return ", ".join(out)


## Why [param c]'s words are cut, or "": a button or label whose words are
## wider than the room it draws them in.
func _cut_words(c: Control) -> String:
	var text: String = ""
	var room: float = 0.0
	var font: Font
	var size: int
	if c is Button:
		var b: Button = c as Button
		if b.text.is_empty():
			return ""
		text = b.atr(b.text)
		room = b.size.x - b.get_theme_stylebox("normal").get_minimum_size().x
		if b.icon != null and not b.expand_icon and b.vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER \
				and b.icon_alignment != HORIZONTAL_ALIGNMENT_CENTER:
			room -= b.icon.get_width() + b.get_theme_constant("h_separation")
		font = b.get_theme_font("font")
		size = b.get_theme_font_size("font_size")
	elif c is Label:
		var l: Label = c as Label
		if l.text.is_empty() or l.autowrap_mode != TextServer.AUTOWRAP_OFF:
			return ""
		text = l.atr(l.text)
		room = l.size.x
		font = l.get_theme_font("font")
		size = l.get_theme_font_size("font_size")
	else:
		return ""
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return "" if wide <= room + 1.0 else "\"%s\" %.0f in %.0f" % [text, wide, room]


# -- laying a scene ------------------------------------------------------------------


## A fresh sketch with a 1 x 4 put by the tray in the plate's middle, then
## taken off: its place and long way are what the scenes are laid from.
func _base(part: String = "3010") -> bool:
	await _fresh()
	# By the tray's own drop: what this lays is the scene, not what is
	# checked, and the parts a swap took push others out of the row.
	var at: Vector2 = _base_point(0.0, 0.1)
	_simple.call("_take", part)
	_simple.call("_drop_from_tray", at, at)
	await _frames(3)
	var put: Array = (_simple.get("last_drop") as Dictionary).get("put", [])
	var a: int = int(put[0]) if not put.is_empty() else 0
	await _seat_done()
	if a == 0:
		_check("a %s put on the plate to lay the scene from" % part, false)
		return false
	_t0 = _world.get_brick(a).transform
	var box: AABB = _box_of(a)
	_plate_top = box.position.y
	_long = Vector3.RIGHT if box.size.x > box.size.z else Vector3.BACK
	_builder.clear_selection()
	_builder.select_brick(a, false)
	_builder.remove_selection()
	await _frames(2)
	return true


## [param part] laid with the first part's turn, [param along] LDU along its
## long way and [param up] bricks over the plate.
func _lay(part: String, colour: int, along: float, up: float, across: float = 0.0) -> int:
	var side: Vector3 = Vector3.BACK if _long == Vector3.RIGHT else Vector3.RIGHT
	return _builder.put_part(part, colour, Transform3D(_t0.basis,
		_t0.origin + _long * along + side * across + Vector3.UP * 24.0 * up))


## The scene laid: what was laid is no step to undo, nothing chosen.
func _laid() -> void:
	_builder.forget_history()
	_builder.clear_selection()
	await _frames(3)
	_say_nothing()


## A point on the screen where a finger lands on [param id] itself.
func _point_on_part(id: int) -> Vector2:
	var room: Rect2 = (_simple.call("model_room", root.get_visible_rect()) as Rect2).grow(-Phone.px(root, 20.0))
	var box: AABB = _box_of(id)
	var c: Vector3 = box.get_center()
	var spots: Array = [Vector3(c.x, box.end.y, c.z), c]
	for f: float in [0.5, 0.3, 0.7]:
		for h: float in [0.5, 0.3, 0.7]:
			var y: float = box.position.y + box.size.y * h
			spots.append(Vector3(box.position.x + box.size.x * f, y, box.end.z))
			spots.append(Vector3(box.end.x, y, box.position.z + box.size.z * f))
			spots.append(Vector3(box.position.x, y, box.position.z + box.size.z * f))
			spots.append(Vector3(box.position.x + box.size.x * f, y, box.position.z))
	for spot: Vector3 in spots:
		var at: Vector2 = _camera.unproject_position(spot)
		if room.has_point(at) and _verbs.brick_at(at) == id:
			return at
	return Vector2.INF


# -- a hold ----------------------------------------------------------------------------


## A finger (or the mouse) down on [param id] and held still until Simple
## has hold of it; let go there unless [param keep]. Where it was held, or
## Vector2.INF when no point is on the part.
func _hold_on(id: int, keep: bool = false) -> Vector2:
	var at: Vector2 = _point_on_part(id)
	if at.x == INF:
		_note2("no point on part %d to hold" % id)
		return at
	var counts: Dictionary = _simple.get("counts")
	var was: int = int(counts["held"])
	_down(at)
	var from: int = Time.get_ticks_msec()
	while int((_simple.get("counts") as Dictionary)["held"]) == was and Time.get_ticks_msec() - from < 3000:
		await process_frame
	_note2("held after %d ms (Simple's hold is %d ms)" % [Time.get_ticks_msec() - from, SimpleLayer.HOLD_MS])
	await _frames(3)
	if not keep:
		await _up(at)
	return at


func _down(at: Vector2) -> void:
	if _headless():
		_simple.call("_press", at, 0)
	elif _desktop:
		_mouse(at, true)
	else:
		_touch(0, at, true)


func _up(at: Vector2) -> void:
	if _headless():
		_simple.call("_release", at)
	elif _desktop:
		_mouse(at, false)
	else:
		_touch(0, at, false)
	await _frames(4)


## The finger held down moved to [param to] and let go there; a picture
## [param shot] halfway.
func _drag_finger(from: Vector2, to: Vector2, shot: String = "") -> void:
	var steps: int = 16
	var was: Vector2 = from
	for n: int in steps:
		var now: Vector2 = from.lerp(to, smoothstep(0.0, 1.0, float(n + 1) / steps))
		if _headless():
			_simple.call("_drag", now)
		elif _desktop:
			_mouse_drag(now, now - was)
		else:
			_drag(0, now, now - was)
		was = now
		await process_frame
		if n == steps / 2 and not shot.is_empty():
			await _shot(shot)
	await _frames(2)
	await _up(to)


## The sheet of more like the part held, opened and its order made.
func _like_open(part: String) -> bool:
	var sheet: SimpleMore = _sheet()
	var open: bool = sheet.is_open() and sheet.like == part
	_check("let go there: the sheet of more like it (\"%s\", like %s)" % [sheet.get("_title").text if sheet.is_open()
		else "shut", sheet.like], open)
	if not open:
		return false
	# The tiles shown while every part's order was still being made: they stay
	# where they are when it comes (SimpleMore._relist), the family after them.
	_shown_early = [] if SimpleMore.ordered() else sheet.listed.slice(1, sheet.made)
	await _await_order()
	await _frames(4)
	return true


## [param part] tapped in the open sheet: the placed part swapped for it,
## or refused. What Simple said.
func _tap_in_sheet(part: String) -> String:
	var cell: Control = _control("simple_more_part_" + part)
	if cell == null:
		_note2("no cell for %s in the sheet (listed first: %s)" % [part, str(_sheet().listed.slice(0, 12))])
		return "(no cell)"
	await _hit_control(cell)
	await _frames(4)
	return _sheet().refused_why


# -- like: a 1 x 4 on two posts ---------------------------------------------------------


func _case_like() -> void:
	if not await _base():
		return
	var left: int = _lay("3005", 1, -30.0, 0.0)
	var right: int = _lay("3005", 1, 30.0, 0.0)
	var beam: int = _lay("3010", 4, 0.0, 1.0)
	await _laid()
	_check("a 1 x 4 on two 1 x 1 posts (%d %d %d), each plain" % [left, right, beam],
		beam != 0 and str(_simple.call("left_alone", beam)).is_empty())
	var text: String = _text()
	var depth: int = _builder.history_depth()
	var held_at: Vector2 = await _hold_on(beam, true)
	var counts: Dictionary = _simple.get("counts")
	_check("held still: Simple has hold of the 1 x 4 (held %d)" % int(counts["held"]),
		int(_simple.get("_hold")) == beam)
	_check("...it alone lit (%s)" % str(_builder.selection.keys()), _builder.selection.keys() == [beam])
	_check("...the line says what a let-go and a drag do (\"%s\")" % str(_simple.call("hint")),
		str(_simple.call("hint")).contains("more like it"))
	await _shot("like_held")
	await _up(held_at)
	if not await _like_open("3010"):
		return
	var sheet: SimpleMore = _sheet()
	var family: Array = sheet.family_of("3010")
	var names: PackedStringArray = []
	for part: Variant in sheet.listed.slice(0, 8):
		names.append(_name_of(str(part)))
	_note2("listed first: %s" % ", ".join(names))
	_check("the 1 x 4 first, lit", not sheet.listed.is_empty() and sheet.listed[0] == "3010")
	# Next: the tiles shown before the order came (none when it was made
	# already), where they were, then the rest of the family.
	var next: Array = _shown_early.duplicate()
	for part: Variant in family:
		if not next.has(part):
			next.append(part)
	_check("its family next (%d: 1 x 2, 1 x 3, 1 x 6, 1 x 8 among them; %d shown before the order came)" % [
		family.size(), _shown_early.size()],
		family.has("3004") and family.has("3622") and family.has("3009") and family.has("3008")
		and sheet.listed.slice(1, next.size() + 1) == next)
	var first: Vector3 = SimpleMore._size_of((_library.parts.get(family[0]) as PartLibrary.PartInfo).name) \
		if not family.is_empty() else Vector3.ZERO
	_check("...the same width before another (first of the family: %s)" % (_name_of(family[0]) if not family.is_empty()
		else "none"), first.x == 1.0)
	await _shot("like_sheet")
	var why: String = await _tap_in_sheet("3004")
	_check("a 1 x 2 refused, with why (\"%s\")" % why, why.contains("nothing"))
	_check("...nothing changed, the sheet still open", _text() == text and sheet.is_open())
	await _shot("like_refused")
	why = await _tap_in_sheet("3009")
	await _seat_done()
	var put: Array = (_simple.get("last_drop") as Dictionary).get("put", [])
	var swapped: int = int(put[0]) if put.size() == 1 else 0
	var brick: BrickWorld.Brick = _world.get_brick(swapped) if swapped != 0 else null
	_check("a 1 x 6 swapped in (\"%s\")" % why, why.is_empty() and brick != null and brick.part_id == "3009")
	if brick == null:
		return
	var old_box: AABB = _box_of_part("3010", Transform3D(_t0.basis, _t0.origin + Vector3.UP * 24.0))
	var new_box: AABB = _box_of(swapped)
	_check("...in its colour, its middle where the 1 x 4's was, on the posts (bottom %.1f, was %.1f)" % [
		new_box.position.y, old_box.position.y], brick.color_code == 4
		and Vector2(new_box.get_center().x, new_box.get_center().z).distance_to(
			Vector2(old_box.get_center().x, old_box.get_center().z)) < 0.5
		and absf(new_box.position.y - old_box.position.y) < 0.5)
	_check("...the sheet shut, it chosen, one step to undo", not sheet.is_open()
		and _builder.selection.keys() == [swapped] and _builder.history_depth() == depth + 1)
	await _shot("like_swapped")
	await _press_button("undo")
	_check("Undo: the 1 x 4 back, byte for byte", _text() == text)


func _box_of_part(part: String, at: Transform3D) -> AABB:
	var mesh: Lbm.PartMesh = _library.mesh_for(part)
	return at * mesh.bounds if mesh != null else AABB()


# -- refuse: a 1 x 4 between two bricks -------------------------------------------------


func _case_refuse2() -> void:
	if not await _base():
		return
	var left: int = _lay("3005", 1, -50.0, 0.0)
	var right: int = _lay("3005", 1, 50.0, 0.0)
	var beam: int = _lay("3010", 4, 0.0, 0.0)
	await _laid()
	var text: String = _text()
	await _hold_on(beam)
	if not await _like_open("3010"):
		return
	var why: String = await _tap_in_sheet("3009")
	var flashed: PackedInt64Array = _verbs.get("flashed")
	_check("a 1 x 6 refused, with why (\"%s\")" % why, why.begins_with("No room"))
	_check("...what is in the way lit (%s)" % str(flashed), flashed.has(left) and flashed.has(right))
	_check("...nothing changed", _text() == text)
	why = await _tap_in_sheet("3004")
	await _seat_done()
	var put: Array = (_simple.get("last_drop") as Dictionary).get("put", [])
	var brick: BrickWorld.Brick = _world.get_brick(int(put[0])) if put.size() == 1 else null
	_check("a 1 x 2 swapped in between them (\"%s\")" % why, why.is_empty() and brick != null
		and brick.part_id == "3004")
	await _press_button("undo")
	_check("Undo: the 1 x 4 back, byte for byte", _text() == text)
	await _refuse_one_end()


## A swap asks the room test a part put down has (main, 11-29: never a bare
## swap_bricks): a 1 x 6 for a 1 x 4 with one neighbour at one end, which
## the 1 x 6's middle on the 1 x 4's runs into, is refused, said why, the
## neighbour lit, and nothing changed: no part, no step.
func _refuse_one_end() -> void:
	print("\n-- one neighbour at one end")
	if not await _base():
		return
	var beam: int = _lay("3010", 4, 0.0, 0.0)
	var neighbour: int = _lay("3005", 1, 50.0, 0.0)
	await _laid()
	_check("a 1 x 4 with a 1 x 1 at its end (%d %d)" % [beam, neighbour], beam != 0 and neighbour != 0)
	var text: String = _text()
	var depth: int = _builder.history_depth()
	var count: int = _world.brick_count()
	await _hold_on(beam)
	if not await _like_open("3010"):
		return
	var why: String = await _tap_in_sheet("3009")
	await _seat_done()
	var flashed: PackedInt64Array = _verbs.get("flashed")
	var named: String = str(_main.call("_part_said", "3009"))
	_check("a 1 x 6 refused, with why (\"%s\")" % why, why == str(_simple.call("atr", "No room for %s there")) % named)
	_check("...the line says it (\"%s\")" % str(_simple.call("hint")), str(_simple.call("hint")) == why
		or _sheet().refused_why == why)
	_check("...the neighbour lit (%s)" % str(flashed), flashed.has(neighbour) and not flashed.has(beam))
	_check("...nothing changed: the 1 x 4 there, no step", _text() == text and _builder.history_depth() == depth
		and _world.get_brick(beam) != null and _world.brick_count() == count)
	_check("...the sheet still open to pick another", _sheet().is_open())
	await _shot("refuse_one_end")


# -- rider: a 1 x 1 on the 1 x 4's end ----------------------------------------------------


func _case_rider() -> void:
	if not await _base():
		return
	var beam: int = _lay("3010", 4, 0.0, 0.0)
	var top: int = _lay("3005", 14, 30.0, 1.0)
	await _laid()
	var text: String = _text()
	var was_top: Transform3D = _world.get_brick(top).transform
	var held_at: Vector2 = await _hold_on(beam, true)
	_check("held: the 1 x 4 and the 1 x 1 on it lit (%s)" % str(_simple.call("hold_stack")),
		(_simple.call("hold_stack") as Array).size() == 2)
	_check("...the line says a drag lifts the stack (\"%s\")" % str(_simple.call("hint")),
		str(_simple.call("hint")).contains("stack"))
	await _up(held_at)
	if not await _like_open("3010"):
		return
	var why: String = await _tap_in_sheet("3004")
	var flashed: PackedInt64Array = _verbs.get("flashed")
	_check("a 1 x 2 refused, with why (\"%s\")" % why, why.contains("in the air"))
	_check("...the 1 x 1 lit (%s)" % str(flashed), flashed.has(top))
	_check("...nothing changed", _text() == text)
	why = await _tap_in_sheet("3009")
	await _seat_done()
	var put: Array = (_simple.get("last_drop") as Dictionary).get("put", [])
	var brick: BrickWorld.Brick = _world.get_brick(int(put[0])) if put.size() == 1 else null
	_check("a 1 x 6 swapped in under it (\"%s\")" % why, why.is_empty() and brick != null and brick.part_id == "3009")
	_check("...the 1 x 1 where it was", _world.get_brick(top) != null
		and _world.get_brick(top).transform.is_equal_approx(was_top))
	await _press_button("undo")
	_check("Undo: byte for byte", _text() == text)


# -- slope: another angle --------------------------------------------------------------------


func _case_slope() -> void:
	if not await _base():
		return
	var slope: int = _lay("3039", 2, 0.0, 0.0, 10.0)
	await _laid()
	if not _check("a 45 degree 2 x 2 slope down", slope != 0):
		return
	var text: String = _text()
	await _hold_on(slope)
	if not await _like_open("3039"):
		return
	var family: Array = _sheet().family_of("3039")
	var names: PackedStringArray = []
	for part: Variant in family.slice(0, 6):
		names.append(_name_of(str(part)))
	_check("its family is slopes at other angles (%s)" % ", ".join(names), family.has("3298")
		and family.filter(func(p: Variant) -> bool:
			return (_library.parts.get(str(p)) as PartLibrary.PartInfo).category == "Slope").size() == family.size())
	var why: String = await _tap_in_sheet("3298")
	await _seat_done()
	var put: Array = (_simple.get("last_drop") as Dictionary).get("put", [])
	var brick: BrickWorld.Brick = _world.get_brick(int(put[0])) if put.size() == 1 else null
	_check("the 33 degree 3 x 2 swapped in (\"%s\")" % why, why.is_empty() and brick != null
		and brick.part_id == "3298" and brick.color_code == 2)
	if brick != null:
		var box: AABB = _box_of(brick.id)
		_check("...standing on the plate (its foot %.1f, the plate %.1f), facing as the 45 did" % [box.position.y,
			_plate_top], absf(box.position.y - _plate_top) < 0.5
			and brick.transform.basis.is_equal_approx(_t0.basis))
	await _press_button("undo")
	_check("Undo: the 45 back, byte for byte", _text() == text)


# -- stack: three high, lifted by the bottom ----------------------------------------------


func _case_stack() -> void:
	if not await _base("3001"):
		return
	var bottom: int = _lay("3001", 4, 0.0, 0.0)
	var middle: int = _lay("3001", 1, 0.0, 1.0)
	var top: int = _lay("3001", 14, 0.0, 2.0)
	await _laid()
	var ids: Array = [bottom, middle, top]
	var was: Dictionary = {}
	for id: int in ids:
		was[id] = _world.get_brick(id).transform
	var text: String = _text()
	var depth: int = _builder.history_depth()
	var at: Vector2 = await _hold_on(bottom, true)
	if not _check("held by the bottom brick", at.x < INF and int(_simple.get("_hold")) == bottom):
		return
	var stack: Array = _simple.call("hold_stack")
	stack.sort()
	var want: Array = ids.duplicate()
	want.sort()
	_check("...all three lit and drawn picked up (%s, drawn %d)" % [str(stack), _world.drawn_ids().size()],
		stack == want and _builder.selection.size() == 3 and _world.drawn_ids().size() == 3)
	_check("...the line says a drag lifts the stack (\"%s\")" % str(_simple.call("hint")),
		str(_simple.call("hint")).contains("stack"))
	await _shot("stack_held")
	var to: Vector2 = _base_point(-0.4, 0.45) + Vector2(0, Phone.px(root, float(_simple.get("lift_points"))))
	await _drag_finger(at, to, "stack_lifting")
	await _seat_done()
	var deltas: Array = []
	for id: int in ids:
		var now: BrickWorld.Brick = _world.get_brick(id)
		deltas.append(now.transform.origin - (was[id] as Transform3D).origin if now != null else Vector3.INF)
	var moved: Vector3 = deltas[0]
	var together: bool = deltas.all(func(d: Variant) -> bool: return (d as Vector3).is_equal_approx(moved))
	_check("laid: all three moved together (%s)" % str(moved), moved.length() > 1.0 and together)
	_check("...on studs (by %s, whole studs) on the plate (foot %.1f, plate %.1f)" % [str(moved),
		_box_of(bottom).position.y, _plate_top], _on_studs(moved)
		and absf(_box_of(bottom).position.y - _plate_top) < 0.5)
	var picked: Array = _builder.selection.keys()
	picked.sort()
	_check("...all three chosen after (%s), one step to undo (%d)" % [str(picked), _builder.history_depth() - depth],
		picked == want and _builder.history_depth() == depth + 1)
	await _shot("stack_laid")
	var moved_text: String = _text()
	var parts: int = _plain_ids().size()
	if await _press_button("copy"):
		await _seat_done()
		_check("Copy: the three copied (%d parts, %d before)" % [_plain_ids().size(), parts],
			_plain_ids().size() == parts + 3 and _builder.history_depth() == depth + 2)
		await _shot("stack_copied")
		await _press_button("undo")
		_check("...Undo: as before Copy, byte for byte", _text() == moved_text)
	else:
		_check("Copy shown and pressed", false)
	await _press_button("undo")
	_check("Undo: the stack back where it stood, byte for byte", _text() == text)


func _on_studs(by: Vector3) -> bool:
	for v: float in [by.x, by.z]:
		var off: float = fposmod(v, 20.0)
		if off > 0.01 and off < 19.99:
			return false
	return true


# -- two: a brick across two others ------------------------------------------------------


func _case_two() -> void:
	if not await _base("3001"):
		return
	var a: int = _lay("3001", 4, -40.0, 0.0)
	var b: int = _lay("3001", 1, 40.0, 0.0)
	var across: int = _lay("3001", 14, 0.0, 1.0)
	await _laid()
	var text: String = _text()
	var was_b: Transform3D = _world.get_brick(b).transform
	var was_across: Transform3D = _world.get_brick(across).transform
	var at: Vector2 = await _hold_on(a, true)
	_check("held: only the brick held (%s); the one across stands on the other too" % str(_simple.call("hold_stack")),
		_simple.call("hold_stack") == [a])
	_check("...the line says a drag moves it (\"%s\")" % str(_simple.call("hint")),
		not str(_simple.call("hint")).contains("stack"))
	var to: Vector2 = _base_point(-0.45, 0.45) + Vector2(0, Phone.px(root, float(_simple.get("lift_points"))))
	await _drag_finger(at, to)
	await _seat_done()
	_check("dragged: it moved", not _world.get_brick(a).transform.is_equal_approx(
		Transform3D(_t0.basis, _t0.origin + _long * -40.0)))
	_check("...the one across and the other where they were", _world.get_brick(across).transform.is_equal_approx(
		was_across) and _world.get_brick(b).transform.is_equal_approx(was_b))
	await _press_button("undo")
	_check("Undo: byte for byte", _text() == text)


# -- side: a part on its side from Full ---------------------------------------------------


func _case_side() -> void:
	await _fresh()
	# A 2 x 4, a 1 x 1 with a stud on its side on it, and a 1 x 1 plate on
	# that stud, on its side, laid where the assistant's own grid lays them
	# (snot_probe's "a plate on the side stud of an 87087").
	var assistant: Node = _main.get("_assistant")
	var ids: Array = []
	for raw: Dictionary in [{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
			{"part": "87087", "color": 1, "x": 0, "y": 3, "z": 0, "rot": 0},
			{"part": "3024", "color": 15, "x": 0, "y": 3.5, "z": 1, "face": "+z", "rot": 0}]:
		var mesh: Lbm.PartMesh = _library.mesh_for(str(raw["part"]))
		var at: Transform3D = assistant.call("_transform", Assistant.Placement.from_dict(raw), mesh)
		ids.append(_builder.put_part(str(raw["part"]), int(raw["color"]), at))
	await _laid()
	var a: int = int(ids[0])
	var post: int = int(ids[1])
	var side: int = int(ids[2])
	_check("a 1 x 1 plate on its side on an 87087 on a 2 x 4 (%s), which Simple leaves as it is (\"%s\")" % [
		str(ids), str(_simple.call("left_alone", side))], not ids.has(0)
		and not str(_simple.call("left_alone", side)).is_empty() and str(_simple.call("left_alone", post)).is_empty())
	var riders: Dictionary = Carry.riders(_world, _builder.lattice, [a], _store.scenery, _builder.takes,
		_builder.locked)
	_check("...Full's lift of the 2 x 4 carries both (%s)" % str(riders["riders"]),
		(riders["riders"] as Array).has(post) and (riders["riders"] as Array).has(side))
	var text: String = _text()
	# Held itself: no hold of it, and let go, why; nothing changed.
	var side_at: Vector2 = _point_on_part(side)
	if _check("a point on the part on its side", side_at.x < INF):
		var held_before: int = int((_simple.get("counts") as Dictionary)["held"])
		_down(side_at)
		var from: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - from < SimpleLayer.HOLD_MS * 2:
			await process_frame
		_check("held on the part on its side itself: Simple takes no hold of it",
			int((_simple.get("counts") as Dictionary)["held"]) == held_before and int(_simple.get("_hold")) == 0
			and not _builder.selection.has(side))
		await _up(side_at)
		_check("...let go: it says Full changes it (\"%s\"), nothing changed" % _said(),
			_said().contains("Full") and _text() == text and not _sheet().is_open())
		_say_nothing()
	var held_at: Vector2 = await _hold_on(a, true)
	if not _check("held by the 2 x 4", held_at.x < INF and int(_simple.get("_hold")) == a):
		return
	_check("held: the 2 x 4 and the 87087 lit, the plate on its side not (%s)" % str(_simple.call("hold_stack")),
		_simple.call("hold_stack") == [a, post] and not _builder.selection.has(side))
	_check("...the line offers no drag (\"%s\")" % str(_simple.call("hint")),
		str(_simple.call("hint")).contains("more like it") and not str(_simple.call("hint")).contains("drag"))
	await _shot("side_held")
	var to: Vector2 = _base_point(-0.45, 0.45)
	await _drag_finger(held_at, to)
	await _seat_done()
	var drop: Dictionary = _simple.get("last_drop")
	_check("dragged: the lift refused, with why (\"%s\", %s)" % [_said(), str(drop.get("why", ""))],
		str(drop.get("why", "")).contains("leaves as it is") and _said().contains("Full"))
	_check("...nothing moved, the part on its side as it was, byte for byte", _text() == text)
	await _shot("side_refused")


# -- save ----------------------------------------------------------------------------------


func _case_save2() -> void:
	if not await _base("3001"):
		return
	var bottom: int = _lay("3001", 4, 0.0, 0.0)
	_lay("3001", 1, 0.0, 1.0)
	_lay("3001", 14, 0.0, 2.0)
	var beam: int = _lay("3010", 2, 0.0, 0.0, 70.0)
	await _laid()
	# The 1 x 4 swapped for a 1 x 6.
	await _hold_on(beam)
	if await _like_open("3010"):
		var why: String = await _tap_in_sheet("3009")
		_check("a 1 x 6 swapped in (\"%s\")" % why, why.is_empty())
		await _seat_done()
	# The stack lifted by its bottom and laid elsewhere.
	var at: Vector2 = await _hold_on(bottom, true)
	if at.x < INF:
		await _drag_finger(at, _base_point(-0.45, 0.45) + Vector2(0, Phone.px(root, float(_simple.get("lift_points")))))
		await _seat_done()
	_builder.clear_selection()
	var in_simple: Array = _said_parts()
	var simple_file: String = ProjectSettings.globalize_path("user://simplemore2_simple.ldr")
	_check("saved in Simple (%d parts)" % in_simple.size(), bool(_main.call("save_model", simple_file)))
	var simple_text: String = FileAccess.get_file_as_string(simple_file)
	_check("its lines name the 1 x 6", _has_line(simple_text, 2, "3009") and not _has_line(simple_text, 2, "3010"))
	_main.call("use_controls", &"full")
	await _frames(6)
	await _open(simple_file)
	var in_full: Array = _said_parts()
	if not _check("opened in Full: the same parts, colours and places (%d, %d in Simple)" % [in_full.size(),
			in_simple.size()], in_full == in_simple):
		_note2("in Simple: %s" % str(in_simple))
		_note2("in Full:   %s" % str(in_full))
	var full_file: String = ProjectSettings.globalize_path("user://simplemore2_full.ldr")
	_check("saved again in Full", bool(_main.call("save_model", full_file)))
	var full_text: String = FileAccess.get_file_as_string(full_file)
	_check("Full's save of it byte for byte Simple's (%d and %d bytes)" % [full_text.length(), simple_text.length()],
		full_text == simple_text)
	_main.call("use_controls", &"simple")
	await _frames(6)
