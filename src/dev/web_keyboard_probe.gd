## Does the studio's end of a phone's keyboard in a browser (WebKeyboard) hand
## a field's words both ways, as a person types on a phone?
##
##   godot --headless --path . --script src/dev/web_keyboard_probe.gd
##   tools/probe.sh web_keyboard_probe
##
## phonefeel (2026-11-30): on a phone a tap in one of the studio's fields
## brought no keyboard up, since the studio is one canvas and a browser
## brings its keyboard up only for an element it types in. The page now
## holds that element (brickworksKeyboard, src/boot/shell.html) and
## WebKeyboard tells it where the fields are and what the one typed in
## holds. The page is a browser's, so here a stand-in records what it is
## told, and what it would say is said to WebKeyboard as the page says it:
##   a field given the focus is shown to the page with its words and caret,
##     and nothing is shown for one that cannot be edited;
##   words typed reach the field as typing does (text_changed, once each),
##     with the caret and a selection where the page has them;
##   words past a field's max_length are refused as the field refuses them,
##     and the page told what the field kept;
##   words the studio puts in the field are handed to the page;
##   focus moving from field to field is shown, never hidden between (a
##     keyboard put away and brought back outside a tap stays away on an
##     iPhone);
##   a field of lines (TextEdit) is shown as one, its caret on its line;
##   the keyboard put away ends the field's editing, and a tap on it again
##     shows it again;
##   the field freed while typed in puts the keyboard away;
##   where a tap brings the keyboard up: the fields shown, in the page's
##     CSS pixels where Main tells the page its controls (under the root's
##     stretch), cut to a list that scrolls them, a Window's over the
##     studio's in a layer of their own, and none hidden or read-only; a
##     menu shown (it takes every tap) covering the whole window.
extends SceneTree

var _failures: int = 0
var _checks: int = 0


class FakePage:
	extends RefCounted
	var said: Array = []
	var ratio_is: float = 2.0
	var where: Dictionary = {}

	func show(spec: Dictionary) -> void:
		said.append(["show", spec.duplicate()])

	func sync(spec: Dictionary) -> void:
		said.append(["sync", spec.duplicate()])

	func hide() -> void:
		said.append(["hide"])

	func fields(now: String) -> void:
		where = JSON.parse_string(now)

	func ratio() -> float:
		return ratio_is

	func last(kind: String) -> Array:
		for n: int in range(said.size() - 1, -1, -1):
			if said[n][0] == kind:
				return said[n]
		return []

	func count(kind: String) -> int:
		return said.filter(func(s: Array) -> bool: return s[0] == kind).size()


## What the page says between two of the studio's frames: run after every
## node's _process of one frame (WebKeyboard's, at 1000, among them), so the
## next thing the studio does is the next frame's input, as in a browser,
## where the page's events come between the engine's frames.
class Between:
	extends Node
	var due: Array[Callable] = []

	func _init() -> void:
		process_priority = 100000

	func _process(_delta: float) -> void:
		var now: Array[Callable] = due.duplicate()
		due.clear()
		for said: Callable in now:
			said.call()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if ok:
		print("  ok    ", what)
	else:
		_failures += 1
		print("  FAIL  ", what)


## A key the page hands to the canvas, as brickworksKeyboard's keyDown does:
## said to WebKeyboard as "key" first, then heard by the engine as a key,
## which it takes at the start of the next frame.
func _hand_key(keys: WebKeyboard, code: Key) -> void:
	keys._on_page(["key"])
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		Input.parse_input_event(key)


func _frames(n: int = 2) -> void:
	for i: int in n:
		await process_frame


## [param rect] (in the window [param window_at] places it, or the studio's
## own) where the page has it, worked out as Main tells the page its
## controls (Main._tell_page, _page_places: the root's final transform, the
## window's place added, over the device's pixel ratio), and [x, y, w, h,
## layer] as WebKeyboard tells it. The root's stretch (canvas_items from
## 1600x900) scales the studio's controls, so the two must agree under it.
func _as_main_tells(rect: Rect2, layer: int, window_at: Vector2 = Vector2.ZERO) -> Array:
	var shown: Rect2 = root.get_final_transform() * Rect2(rect.position + window_at, rect.size)
	var css := func(v: float) -> float: return roundf(v / 2.0 * 10.0) / 10.0
	return [css.call(shown.position.x), css.call(shown.position.y), css.call(shown.size.x),
		css.call(shown.size.y), float(layer)]


func _run() -> void:
	root.size = Vector2i(800, 600)
	var ui := Control.new()
	ui.size = Vector2(800, 600)
	root.add_child(ui)
	var search := LineEdit.new()
	search.position = Vector2(100, 50)
	search.size = Vector2(200, 40)
	search.text = "brick"
	ui.add_child(search)
	var named := LineEdit.new()
	named.position = Vector2(100, 120)
	named.size = Vector2(200, 40)
	named.max_length = 5
	named.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	ui.add_child(named)
	var notes := TextEdit.new()
	notes.position = Vector2(100, 200)
	notes.size = Vector2(300, 120)
	ui.add_child(notes)
	var shut := LineEdit.new()
	shut.position = Vector2(400, 50)
	shut.size = Vector2(100, 40)
	shut.editable = false
	ui.add_child(shut)
	var away := LineEdit.new()
	away.position = Vector2(400, 120)
	away.size = Vector2(100, 40)
	away.visible = false
	ui.add_child(away)

	var page := FakePage.new()
	var keys := WebKeyboard.new()
	keys.page = page
	# Every frame here, so a check two frames on reads what is told now; the
	# app's own cadence is checked last.
	keys.every_ms = 0
	root.add_child(keys)
	var changes: Array = []
	search.text_changed.connect(func(t: String) -> void: changes.append(t))
	await _frames()

	# Where a tap brings the keyboard up.
	var fields: Array = page.where.get("fields", [])
	_check(fields.size() == 3, "the three fields that can be typed in are told, not the read-only or hidden ones (%d told)" % fields.size())
	var want_search: Array = _as_main_tells(Rect2(100, 50, 200, 40), 0)
	_check(fields.size() > 0 and Array(fields[0]) == want_search,
		"the search is told in the page's CSS pixels at a ratio of 2, where Main tells its controls: %s, %s" \
		% [fields[0] if fields.size() > 0 else "none", want_search])
	_check(page.count("show") == 0, "nothing is shown before a field has the focus")

	# A field given the focus is shown.
	search.grab_focus()
	await _frames()
	var shown: Array = page.last("show")
	_check(not shown.is_empty() and shown[1].text == "brick" and not shown[1].lines,
		"the search given the focus is shown with its words: %s" % [shown])
	shut.grab_focus()
	await _frames()
	_check(page.count("hide") == 1 and page.count("show") == 1,
		"a read-only field given the focus puts the keyboard away and shows nothing (shows %d, hides %d)" % [page.count("show"), page.count("hide")])
	search.grab_focus()
	await _frames()

	# Words typed reach the field.
	changes.clear()
	keys._on_page(["text", "2x4", 3, 3])
	await _frames()
	_check(search.text == "2x4" and search.caret_column == 3, "words typed are the search's, its caret after them (\"%s\", %d)" % [search.text, search.caret_column])
	_check(changes == ["2x4"], "the search hears text_changed once, as typing tells it: %s" % [changes])
	var syncs: int = page.count("sync")
	await _frames()
	_check(page.count("sync") == syncs, "what the page typed is not handed back to it")
	keys._on_page(["text", "2x4 plate", 4, 9])
	await _frames()
	_check(search.has_selection() and search.get_selection_from_column() == 4 and search.get_selection_to_column() == 9,
		"a selection made on the page is the field's (4 to 9)")

	# The studio's own words handed to the page.
	search.text = "tile"
	search.caret_column = 4
	await _frames()
	var synced: Array = page.last("sync")
	_check(not synced.is_empty() and synced[1].text == "tile" and synced[1].from == 4,
		"words the studio puts in the field are handed to the page: %s" % [synced])

	# From field to field: shown, never hidden between.
	var hides: int = page.count("hide")
	named.grab_focus()
	await _frames()
	shown = page.last("show")
	_check(page.count("hide") == hides and not shown.is_empty() and shown[1].kind == "email",
		"focus moving to the next field shows it, an address's keyboard for an address, with no hide between: %s" % [shown])
	keys._on_page(["text", "abcdefgh", 8, 8])
	await _frames()
	synced = page.last("sync")
	_check(named.text == "abcde" and not synced.is_empty() and synced[1].text == "abcde",
		"words past max_length are refused as the field refuses them and the page told \"%s\"" % named.text)

	# A name typed and Enter pressed at once (lastletter, 2026-12-24): the
	# page tells the last letter and then hands Enter to the canvas, both
	# before the studio's next frame. The engine hears the key at the start
	# of that frame, before WebKeyboard's _process took the letter, so the
	# field said "Walk s" to its Enter and the model was saved as that.
	var quick := LineEdit.new()
	quick.position = Vector2(100, 400)
	quick.size = Vector2(200, 40)
	ui.add_child(quick)
	var submitted: Array = []
	quick.text_submitted.connect(func(t: String) -> void: submitted.append(t))
	quick.grab_focus()
	await _frames()
	keys._on_page(["text", "Walk s", 6, 6])
	await _frames()
	var between := Between.new()
	root.add_child(between)
	between.due.append(func() -> void:
		keys._on_page(["text", "Walk se", 7, 7])
		_hand_key(keys, KEY_ENTER))
	await _frames(3)
	_check(submitted == ["Walk se"], "Enter handed at once after the last letter submits every letter: %s" % [submitted])
	# A letter typed after Enter, before the frame: never in what Enter said.
	submitted.clear()
	quick.text = ""
	quick.edit()
	await _frames()
	between.due.append(func() -> void:
		keys._on_page(["text", "ab", 2, 2])
		_hand_key(keys, KEY_ENTER)
		keys._on_page(["text", "abc", 3, 3]))
	await _frames(3)
	_check(submitted == ["ab"], "a letter typed after Enter in the same frame is not in what Enter submitted: %s" % [submitted])
	(between as Node).queue_free()
	quick.queue_free()
	await _frames()

	# A field of lines.
	notes.grab_focus()
	await _frames()
	shown = page.last("show")
	_check(not shown.is_empty() and shown[1].lines, "a field of lines is shown as one")
	keys._on_page(["text", "a\nbc", 4, 4])
	await _frames()
	_check(notes.text == "a\nbc" and notes.get_caret_line() == 1 and notes.get_caret_column() == 2,
		"lines typed are the field's, its caret on the second line (%d, %d)" % [notes.get_caret_line(), notes.get_caret_column()])

	# The keyboard put away by the person, and a tap on the field again.
	search.grab_focus()
	await _frames()
	var shows: int = page.count("show")
	keys._on_page(["gone"])
	await _frames()
	_check(not search.is_editing() and keys.typing_in() == null, "the keyboard put away ends the search's editing")
	search.edit()
	await _frames()
	_check(page.count("show") == shows + 1, "the search tapped again is shown again")
	keys._on_page(["primed"])
	await _frames()
	_check(page.count("show") == shows + 2, "a tap that brought the keyboard up first shows the field typed in again")

	# The field freed while typed in.
	hides = page.count("hide")
	search.queue_free()
	await _frames(3)
	_check(page.count("hide") == hides + 1, "the field freed while typed in puts the keyboard away")

	# A Window over the studio: its field in a layer of its own.
	var dialog := Window.new()
	dialog.position = Vector2i(200, 300)
	dialog.size = Vector2i(300, 200)
	var in_dialog := LineEdit.new()
	in_dialog.position = Vector2(10, 10)
	in_dialog.size = Vector2(200, 40)
	dialog.add_child(in_dialog)
	root.add_child(dialog)
	dialog.show()
	await _frames(3)
	var layered: Array = (page.where.get("fields", []) as Array).filter(func(f: Array) -> bool: return int(f[4]) == 1)
	var windows: Array = page.where.get("windows", [])
	var want_field: Array = _as_main_tells(Rect2(10, 10, 200, 40), 1, Vector2(200, 300))
	var want_dialog: Array = _as_main_tells(Rect2(0, 0, 300, 200), 1, Vector2(200, 300))
	_check(layered.size() == 1 and Array(layered[0]) == want_field,
		"a dialog's field is told in the dialog's layer, where it is drawn: %s, %s" % [layered, want_field])
	_check(windows.size() == 1 and Array(windows[0]) == want_dialog,
		"the dialog is told as covering what is under it: %s, %s" % [windows, want_dialog])
	# A list scrolled: a field half under its clip is told by the half that shows.
	var clip := ScrollContainer.new()
	clip.position = Vector2(500, 300)
	clip.size = Vector2(200, 60)
	ui.add_child(clip)
	var inside := VBoxContainer.new()
	clip.add_child(inside)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(180, 40)
	inside.add_child(gap)
	var cut := LineEdit.new()
	cut.custom_minimum_size = Vector2(180, 40)
	inside.add_child(cut)
	await _frames(3)
	var cut_box: Rect2 = cut.get_global_rect().intersection(clip.get_global_rect())
	var want_cut: Array = _as_main_tells(cut_box, 0)
	var told_cut: Array = []
	for f: Array in page.where.get("fields", []):
		if int(f[4]) == 0 and is_equal_approx(float(f[0]), float(want_cut[0])) \
				and is_equal_approx(float(f[1]), float(want_cut[1])):
			told_cut.append(f)
	_check(told_cut.size() == 1 and Array(told_cut[0]) == want_cut,
		"a field half scrolled out of its list is told by the part that shows: %s, %s" % [told_cut, want_cut])
	# A menu over the studio takes every tap: it covers the whole window.
	var menu := PopupMenu.new()
	menu.add_item("One")
	root.add_child(menu)
	menu.popup(Rect2i(10, 10, 100, 40))
	await _frames(3)
	var covers: Array = []
	for w: Array in page.where.get("windows", []):
		if is_equal_approx(float(w[2]), float(root.size.x) / 2.0):
			covers.append(w)
	_check(covers.size() == 1, "a menu shown covers the whole window for a tap: %s" % [page.where.get("windows", [])])
	menu.hide()
	await _frames(2)

	# The app's cadence: where the fields are is worked out again at most
	# every 100 ms while nothing says it changed (a field moved by its
	# panel), and at once for a Window shown.
	keys.every_ms = 100
	await create_timer(0.15).timeout
	await _frames(1)
	var told_before: Array = (page.where.get("fields", []) as Array).duplicate(true)
	named.position.x += 40.0
	await _frames(1)
	var stale: bool = page.where.get("fields", []) == told_before
	await create_timer(0.15).timeout
	await _frames(1)
	var moved: bool = page.where.get("fields", []) != told_before
	_check(stale and moved, "a field moved is told within 100 ms, not walked for every frame (stale a frame on: %s, told after 150 ms: %s)" % [stale, moved])
	var second := Window.new()
	second.size = Vector2i(100, 100)
	second.visible = false
	root.add_child(second)
	await create_timer(0.15).timeout
	await _frames(1)
	var windows_before: int = (page.where.get("windows", []) as Array).size()
	second.show()
	await _frames(1)
	_check((page.where.get("windows", []) as Array).size() == windows_before + 1,
		"a Window shown is told the next frame (%d windows, %d before)" % [(page.where.get("windows", []) as Array).size(), windows_before])

	print("web_keyboard_probe: %d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
