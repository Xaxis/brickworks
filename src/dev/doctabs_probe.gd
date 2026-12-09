## doctabs: documents step 5 (docmodel.md 3.4 and section 4, step 5): the tab
## strip, the close question, Reopen closed tab, and every tab back at the next
## start (tabs.json), with document tabs on as they are by default now.
##
##   godot --headless --path . --script src/dev/doctabs_probe.gd -- [--doctabs-cases=strip,move,close,keys,restore]
##
## In a window (by hand, under xvfb-run as tools/probe.sh runs one), with
## --pictures=DIR: the strip with 1, 3 and 12 tabs, dark and light, saved as
## DIR/strip_<tabs>_<dark|light>_WxH.png, and the phone's sheet where the
## window is a phone's (390 x 844): DIR/sheet_WxH.png.
##
##   strip    the car and A, B opened: three tabs, the one shown holding the
##            name field and its dot; another tab's dot while its model has
##            changes not saved; nine more opened: twelve, those the bar has no
##            room for in ⌄ with how many, the one shown on the strip, the
##            bar one line high and its controls in the window; the names a
##            check presses (doc_tab, doc_tab_N, doc_close_N, doc_more, doc_new)
##            and what a screen reader hears of each.
##   plus     + and × pressed and let go with the mouse (push_input): + twice, a
##            tab each beside the one shown, shown, Untitled then Untitled 2;
##            × on the shown tab, then on another; + again, Untitled (the
##            lowest number not open); the middle button lifted on the shown
##            name closes it; every tab's words on the shown name's line the
##            frame after each + and after a tab is pressed (tabfix). In a
##            window only (tabplus_probe): headless, a Button takes no press.
##   move     a tab dragged onto another's far half moves after it, the one
##            shown stays shown, and the window's order is the strip's.
##   close    B changed, then closed three ways, each answer proven by B's
##            file's bytes: × and Cancel (open, its file as it was), the
##            middle button and Don't save (closed, its file as it was), then
##            Reopen closed tab (B back with its change, unsaved) and File ›
##            Close tab and Save (closed, its file now holds the change, and
##            opened again it is B as it stood). The car's tab (the window's
##            first document) closed: its model emptied, kept off the strip,
##            and taken by the next New.
##   keys     Next tab and Previous tab round the ends; Ctrl+Tab through the
##            window's input; the tabs' commands in File › Tabs.
##   restore  three tabs, the second shown, each looked at from its own
##            place: a second run of the app on the same session (this probe
##            again, --doctabs-phase=back) finds the same tabs in the same
##            order, the same one shown, each camera where it was, and each
##            model as it was (by hash), a tab not shown read only when shown.
extends SceneTree

const MODELS := "user://models/"
const A_TEXT := """0 Tabs A
0 Name: tabs_a.ldr
0 Author: doctabs_probe
1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 1 80 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 14 -80 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 2 0 -48 0 1 0 0 0 1 0 0 0 1 3003.dat
"""
const B_TEXT := """0 Tabs B
0 Name: tabs_b.ldr
0 Author: doctabs_probe
1 25 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
1 25 0 -48 0 1 0 0 0 1 0 0 0 1 3001.dat
1 72 160 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
"""
## The session both runs of the restore case share (TabSession).
const SESSION := "dtabsprobe"

var _failures: int = 0
var _main: Node
var _bar: ModelBar
var _docs: DocumentManager
var _cases: PackedStringArray = PackedStringArray(["strip", "move", "drag", "close", "keys", "restore"])
var _pictures: String = ""
var _phase: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


static func _sha(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		hashing.update(bytes)
	return hashing.finish().hex_encode()


## Every part of [param doc]'s model but its floor's, by part, colour and place, hashed.
static func _sig(doc: ModelDocument) -> String:
	# Heights from the model's lowest part, as docs_probe's: an open sets a
	# model on its floor, so one restored may stand higher or lower as a whole.
	var lowest: float = INF
	for brick: BrickWorld.Brick in doc.world.bricks():
		if not doc.store.scenery.has(brick.id):
			lowest = minf(lowest, brick.transform.origin.y)
	var lines := PackedStringArray()
	for brick: BrickWorld.Brick in doc.world.bricks():
		if doc.store.scenery.has(brick.id):
			continue
		lines.append("%s|%d|%s" % [brick.part_id, brick.color_code,
			(brick.transform.origin - Vector3(0.0, lowest, 0.0)).snapped(Vector3.ONE * 0.01)])
	lines.sort()
	return _sha("\n".join(lines).to_utf8_buffer()).left(16)


func _run() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--doctabs-cases="):
			_cases = arg.trim_prefix("--doctabs-cases=").split(",", false)
		elif arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--doctabs-phase="):
			_phase = arg.trim_prefix("--doctabs-phase=")
	TabSession._id = SESSION
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = true
	_bar = _main.get("_bar")
	_docs = _main.get("_docs")
	if _phase == "back":
		await _case_back()
		print("doctabs back: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
		quit(1 if _failures > 0 else 0)
		return
	# The start's own: tabs.json written from here on (Main.restore_tabs).
	_main.call("restore_tabs")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	_write(MODELS + "tabs_a.ldr", A_TEXT)
	_write(MODELS + "tabs_b.ldr", B_TEXT)
	for n: int in 10:
		_write(MODELS + "tabs_more_%d.ldr" % n, A_TEXT.replace("Tabs A", "More model %d" % n)
			.replace("tabs_a.ldr", "tabs_more_%d.ldr" % n))
	_check("document tabs are on, nothing given",
		DocumentManager.tabs_on() and not DocumentManager.off)
	for case: String in _cases:
		print("\n== %s" % case)
		match case:
			"strip":
				await _case_strip()
			"move":
				await _case_move()
			"drag":
				await _case_drag()
			"plus":
				await _case_plus()
			"close":
				await _case_close()
			"keys":
				await _case_keys()
			"restore":
				await _case_restore()
			"sheet":
				await _case_sheet()
			_:
				# A probe extending this one brings its own (tabfit_probe's fit).
				if has_method("_case_" + case):
					await call("_case_" + case)
				else:
					_check("a case called %s" % case, false)
	print("")
	_check("no write landed in the wrong document (%d) and none outside an edit (%d)"
		% [ModelDocument.wrong_document, ModelDocument.tripped],
		ModelDocument.wrong_document == 0 and ModelDocument.tripped == 0)
	print("doctabs: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _settled() -> void:
	for _n: int in 3000:
		var store: ModelStore = _main.get("_store")
		if not store.laying and store.awaited.is_empty() and not _docs.active().doc.restoring:
			break
		await process_frame
	await _frames(6)


## [param path] opened as File › Open opens a model: in a tab of its own.
func _open(path: String) -> ModelDocument:
	var by: Builder.Intent = Builder.carry()
	if not await _bar.ask_to_replace("“%s”" % path.get_file(), by):
		return null
	var landed: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(path))
	var placed: int = landed if landed is int else -1
	if placed >= 0:
		_bar.opened.emit(placed)
	await _settled()
	return _docs.active().doc


## The model there first made somebody's work, as a person's part makes it.
func _touch_first() -> void:
	var first: Builder = _main.get("_builder")
	Builder.by(Builder.carry(), func() -> int:
		return first.put_part("3001", 4, Transform3D(Basis.IDENTITY, Vector3(-600.0, -24.0, -600.0))))
	(_main.get("_store") as ModelStore).touch()
	_bar.show_unsaved()
	await _frames(3)


func _titles() -> PackedStringArray:
	var out := PackedStringArray()
	for view: DocView in _docs.views:
		out.append(str(_main.call("_title_of", view)))
	return out


func _view_titled(title: String) -> DocView:
	for view: DocView in _docs.views:
		if str(_main.call("_title_of", view)) == title:
			return view
	return null


## The window as it stands, saved as DIR/[param called]_WxH.png, in a window
## with --pictures=DIR.
func _picture(called: String) -> void:
	if _pictures.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(30)
	await RenderingServer.frame_post_draw
	var size: Vector2i = root.size
	var shot: String = _pictures.path_join("%s_%dx%d.png" % [called, size.x, size.y])
	DirAccess.make_dir_recursive_absolute(_pictures)
	root.get_texture().get_image().save_png(shot)
	print("  picture: %s" % shot)


## Pictures of the strip as it stands, dark and light.
func _pictures_both(called: String) -> void:
	if _pictures.is_empty() or DisplayServer.get_name() == "headless":
		return
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(20)
		await _picture("%s_%s" % [called, "dark" if dark else "light"])
	BwTheme.set_dark(self, true)
	await _frames(10)


func _ensure_three() -> void:
	if _docs.views.size() >= 3:
		return
	await _touch_first()
	await _open(MODELS + "tabs_a.ldr")
	await _open(MODELS + "tabs_b.ldr")


# -- cases -------------------------------------------------------------------


func _case_strip() -> void:
	var tabs: Dictionary = _bar.tabs.controls_by_name()
	_check("one tab at the start: the model's, its × and + (%s)" % ", ".join(PackedStringArray(tabs.keys())),
		tabs.has("doc_tab") and tabs.has("doc_close") and tabs.has("doc_new") and not tabs.has("doc_more"))
	await _pictures_both("strip_1")
	var bar_high: float = _bar.size.y
	await _ensure_three()
	tabs = _bar.tabs.controls_by_name()
	_check("three tabs, in the order opened (%s)" % ", ".join(_titles()),
		_docs.views.size() == 3 and _titles()[1] == "Tabs A" and _titles()[2] == "Tabs B")
	_check("the one shown is B's, holding the name field: doc_tab, doc_tab_0, doc_tab_1, each a ×",
		tabs.has("doc_tab") and tabs.has("doc_tab_0") and tabs.has("doc_tab_1") and tabs.has("doc_close_0")
		and tabs.has("doc_close_1") and (tabs["doc_tab"] as Control).is_ancestor_of(_bar.get("_name")))
	var first_tab: Control = (_bar.tabs.get("_tabs") as Array)[0]
	var first_close: Control = first_tab.get("close")
	_check("another tab says its model to a screen reader, and its × which (%s; %s)"
		% [first_tab.accessibility_name, first_close.accessibility_name],
		not first_tab.accessibility_name.is_empty() and first_close.accessibility_name.begins_with("Close "))
	# A's model changed while B is shown: its dot on its tab.
	var a: DocView = _view_titled("Tabs A")
	_bar.tabs.pick(_docs.views.find(a))
	await _frames(4)
	var builder: Builder = _main.get("_builder")
	builder.select_bricks([builder.world.bricks()[0].id])
	builder.paint_selection(10)
	await _frames(4)
	_bar.show_unsaved()
	_bar.tabs.pick(_docs.views.find(_view_titled("Tabs B")))
	await _frames(6)
	var a_tab: Control = _bar.tabs.controls_by_name()["doc_tab_%d" % _docs.views.find(a)]
	_check("A changed, B shown: A's tab has its dot (%s)" % a_tab.accessibility_name,
		bool(a_tab.get("dirty")) and (a_tab.get("dot") as Control).visible)
	_check("the bar is one line high with three tabs (%d, was %d)" % [_bar.size.y, bar_high],
		is_equal_approx(_bar.size.y, bar_high))
	await _pictures_both("strip_3")
	# Nine more: twelve.
	for n: int in 9:
		await _open(MODELS + "tabs_more_%d.ldr" % n)
	await _frames(10)
	tabs = _bar.tabs.controls_by_name()
	var on: Vector2i = _bar.tabs.on_strip()
	var shown_at: int = _docs.views.find(_docs.active())
	var left_off: int = _docs.views.size() - (on.y - on.x + 1)
	_check("twelve tabs (%d): %d on the strip, %d in ⌄, which says so (%s)" % [_docs.views.size(),
		on.y - on.x + 1, left_off, (tabs.get("doc_more", Button.new()) as Button).text],
		_docs.views.size() == 12 and (left_off == 0 or (tabs.has("doc_more")
		and (tabs["doc_more"] as Button).text.ends_with(str(left_off)))))
	_check("the tab shown is on the strip (%d in %d..%d)" % [shown_at, on.x, on.y], shown_at >= on.x and shown_at <= on.y)
	_check("the bar is one line high with twelve (%d)" % _bar.size.y, is_equal_approx(_bar.size.y, bar_high))
	var room: Rect2 = root.get_visible_rect()
	var out := PackedStringArray()
	for name: String in ["studio_finder", "studio_undo", "studio_redo", "studio_share", "account"]:
		var control: Control = _bar.controls_by_name().get(name)
		if control != null and control.is_visible_in_tree() and not room.encloses(control.get_global_rect()):
			out.append(name)
	_check("the bar's controls all in the window (%s)" % ", ".join(out), out.is_empty())
	var more: MenuButton = tabs.get("doc_more")
	if more != null:
		more.about_to_popup.emit()
		_check("⌄ lists every open model (%d rows)" % more.get_popup().item_count,
			more.get_popup().item_count == 12)
	await _pictures_both("strip_12")
	# Back to three: the nine closed, none with changes, no question. Each a
	# tab not shown: shown, then the one beside it, then taken off, in one
	# frame. The name field moved into each and back, three times into the
	# tree in that frame (the settle guard's LAYOUT LOOP), and the tab shown
	# came out "doc_tab2", which no check pressing "doc_tab" found
	# (redprobes2): once a frame at most now, and "doc_tab" after each close.
	var field: LineEdit = _bar.get("_name")
	var entered: Dictionary = {}
	var count_entered := func() -> void:
		var frame: int = Engine.get_process_frames()
		entered[frame] = int(entered.get(frame, 0)) + 1
	field.tree_entered.connect(count_entered)
	var unnamed: PackedStringArray = PackedStringArray()
	for n: int in 9:
		var view: DocView = _view_titled("More model %d" % n)
		if view != null:
			await _main.call("close_view", view)
			await _frames(3)
			var named: Dictionary = _bar.tabs.controls_by_name()
			if not named.has("doc_tab") or not (named["doc_tab"] as Control).is_ancestor_of(field):
				unnamed.append(", ".join(PackedStringArray(named.keys())))
	field.tree_entered.disconnect(count_entered)
	_check("back to three tabs (%s)" % ", ".join(_titles()), _docs.views.size() == 3)
	var most: int = 0
	for frame: int in entered:
		most = maxi(most, int(entered[frame]))
	_check("nine tabs closed: the name field into the tree once a frame at most (%d), the tab shown doc_tab and "
		% most + "holding it after each close (%s)" % " | ".join(unnamed), most <= 1 and unnamed.is_empty())


func _case_move() -> void:
	await _ensure_three()
	var was: PackedStringArray = _titles()
	var shown: DocView = _docs.active()
	var tabs: Array = _bar.tabs.get("_tabs")
	# Tab 0 dragged and let go on the far half of tab 2.
	(tabs[2] as Control).emit_signal("dropped_on", 0, false)
	await _frames(4)
	var now: PackedStringArray = _titles()
	_check("the first tab dragged past the third stands last (%s -> %s)" % [", ".join(was), ", ".join(now)],
		now.size() == 3 and now[2] == was[0] and now[0] == was[1] and now[1] == was[2])
	_check("the one shown stays shown", _docs.active() == shown)
	var strip: Array = _bar.tabs.get("_titles")
	_check("the strip's order is the window's", PackedStringArray(strip) == now)
	# And back, the strip's way: the last let go on the first's near half.
	(tabs[0] as Control).emit_signal("dropped_on", 2, true)
	await _frames(4)
	_check("and back to first (%s)" % ", ".join(_titles()), _titles() == was)


## The shown tab dragged by its name with the mouse, its press, moves and
## lift as the window hears them (push_input), let go on a near half of
## another tab: it moves there (doctabs_flow's drag; phonefix). Godot gives
## the name field the keys before it hears the press, and a guard that read
## that as renaming let the field select its words instead, every time.
func _case_drag() -> void:
	await _ensure_three()
	var was: PackedStringArray = _titles()
	var shown: int = _docs.views.find(_docs.active())
	var tabs: Array = _bar.tabs.get("_tabs")
	var field: LineEdit = _bar.get("_name")
	var other: int = 0 if shown != 0 else tabs.size() - 1
	var ready: bool = shown >= 0 and other != shown and (tabs[other] as Control).is_visible_in_tree() \
		and field != null and field.is_visible_in_tree()
	_check("a tab shown (%d) and another drawn (%d) of %d" % [shown, other, tabs.size()], ready)
	if not ready:
		return
	var to_window: Transform2D = root.get_final_transform()
	var from: Vector2 = to_window * field.get_global_rect().get_center()
	var onto: Rect2 = (tabs[other] as Control).get_global_rect()
	# Before it where it stands before the one shown, after it where after.
	var at_x: float = onto.position.x + onto.size.x * (0.25 if other < shown else 0.75)
	var to: Vector2 = to_window * Vector2(at_x, onto.get_center().y)
	_mouse(from, true)
	for k: int in range(1, 13):
		var motion := InputEventMouseMotion.new()
		motion.position = from.lerp(to, k / 12.0)
		motion.global_position = motion.position
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(motion)
		await _frames(1)
	_mouse(to, false)
	await _frames(6)
	var now: PackedStringArray = _titles()
	var moved: String = was[shown]
	var past: String = was[other]
	_check("the shown tab dragged by its name onto %s's %s half moves there (%s -> %s)" % [past,
		"near" if other < shown else "far", ", ".join(was), ", ".join(now)],
		now.size() == was.size() and (now.find(moved) < now.find(past) if other < shown
			else now.find(moved) > now.find(past)))
	_check("the one dragged is still shown", _titles()[_docs.views.find(_docs.active())] == moved)
	_check("its name is not left being typed in", not field.has_focus())
	await _pictures_both("dragged")
	# A click on the name, not a drag, still names it: the field takes the keys.
	var name_at: Vector2 = to_window * field.get_global_rect().get_center()
	_mouse(name_at, true)
	await _frames(2)
	_mouse(name_at, false)
	await _frames(4)
	_check("a click on the shown tab's name takes the keys to rename it", field.has_focus())
	field.release_focus()
	# Back in the order it had, for the cases after (close picks tabs by it).
	_main.call("move_tab", _titles().find(moved), shown)
	await _frames(4)
	_check("put back in its order (%s)" % ", ".join(_titles()), _titles() == was)


func _mouse(at: Vector2, down: bool) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = down
	press.position = at
	press.global_position = at
	press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(press)
	await _frames(2)


## The strip's + and × pressed as a person presses them (tabfix), each a press
## and a lift the window hears (push_input) at the control's middle: + opens an
## Untitled tab beside the one shown whatever that one holds, numbered as an
## editor numbers them (Untitled, Untitled 2, the lowest number not open, the
## model's own name still Untitled); × closes the shown tab, and another's;
## the middle button lifted on the shown tab's name closes it (the press gives
## the field the keys first: phonefix's trap, for the middle button). On the
## frame right after each +, and after a tab is pressed, every tab's words
## stand on one line with the shown name's (the tab that gave the name up
## drew its words 3 px low).
func _case_plus() -> void:
	await _ensure_three()
	var was: PackedStringArray = _titles()
	var shown: int = _docs.views.find(_docs.active())
	var first: String = was[shown]
	var parts: int = _docs.active().doc.world.brick_count()
	for k: int in [1, 2]:
		await _press_named("doc_new")
		var came: bool = await _until(func() -> bool: return _titles().size() == was.size() + k)
		await _frames(1)
		_check_level("the frame right after + (%d)" % k)
		var now: PackedStringArray = _titles()
		var at: int = _docs.views.find(_docs.active())
		# Its parts: the world's less what it stands on (the baseplate is scenery).
		var doc: ModelDocument = _docs.active().doc
		var parts_in: int = doc.world.brick_count() - doc.store.scenery.size()
		_check("+ (%d), pressed: a tab of its own beside the one shown, shown, empty (%s; shown %d, %d parts)" % [k,
			", ".join(now), at, parts_in], came and at == shown + k and parts_in == 0)
		_check("...called %s, the model's own name Untitled" % ("Untitled" if k == 1 else "Untitled 2"),
			came and now[at] == ("Untitled" if k == 1 else "Untitled 2")
			and _docs.active().doc.store.title == ModelStore.UNTITLED)
	_check("the model + was pressed over is as it was (%s, %d parts)" % [first, parts],
		_titles()[shown] == first and _docs.views[shown].doc.world.brick_count() == parts)
	# × on the tab shown (Untitled 2), then on another (Untitled), not shown.
	await _press_named("doc_close")
	await _until(func() -> bool: return _titles().size() == was.size() + 1)
	_check("×, pressed, closes the tab shown (%s)" % ", ".join(_titles()),
		_titles().size() == was.size() + 1 and not _titles().has("Untitled 2"))
	await _press_named("doc_tab_%d" % shown)
	await _until(func() -> bool: return _docs.views.find(_docs.active()) == shown)
	await _frames(1)
	_check_level("the frame right after a tab is pressed")
	var other: int = _titles().find("Untitled")
	await _press_named("doc_close_%d" % other)
	await _until(func() -> bool: return _titles().size() == was.size())
	_check("another tab's ×, pressed, closes that one, %s still shown (%s)" % [first, ", ".join(_titles())],
		_titles() == was and _titles()[_docs.views.find(_docs.active())] == first)
	# The lowest number not open: Untitled again; then the middle button on its name.
	await _press_named("doc_new")
	await _until(func() -> bool: return _titles().size() == was.size() + 1)
	_check("+ again: Untitled, the lowest number no open tab has (%s)" % ", ".join(_titles()),
		_titles().has("Untitled") and not _titles().has("Untitled 2"))
	var field: LineEdit = _bar.get("_name")
	# Only over the Untitled + made: a middle press anywhere else closes B,
	# and the cases after pick their tabs by name.
	if _titles()[_docs.views.find(_docs.active())] != "Untitled":
		_check("the Untitled + made is shown for the middle button (%s)" % ", ".join(_titles()), false)
		return
	await _click(field.get_global_rect().get_center(), MOUSE_BUTTON_MIDDLE)
	await _until(func() -> bool: return _titles().size() == was.size())
	_check("the middle button lifted on the shown tab's name closes it (%s)" % ", ".join(_titles()),
		_titles() == was)
	_check("...and its name is not left being typed in", not field.has_focus())
	await _pictures_both("plus")


## Every tab's words on one line with the shown name's, read where they are
## drawn: each tab's line box (DocTab.line_box, its words' middle) and the
## name field's middle in the tab shown, within a unit.
func _check_level(when: String) -> void:
	var tabs: Array = _bar.tabs.get("_tabs")
	var field: LineEdit = _bar.get("_name")
	var name_at: float = field.get_global_rect().get_center().y
	var off: PackedStringArray = PackedStringArray()
	var worst: float = 0.0
	for tab: Control in tabs:
		if not tab.is_visible_in_tree() or tab.is_ancestor_of(field):
			continue
		var line: Rect2 = tab.call("line_box")
		var middle: float = tab.global_position.y + line.get_center().y
		var row: Control = tab.get("row")
		var words: Control = row.get_node_or_null("words")
		print("  --    %s: tab y %.1f h %.1f; line box %s; row %s; words %s; baseline %.1f" % [str(tab.get("title")),
			tab.global_position.y, tab.size.y, str(line), str(Rect2(row.position, row.size)),
			str(Rect2(words.position, words.size)) if words != null else "-", float(tab.call("words_baseline"))])
		worst = maxf(worst, absf(middle - name_at))
		if absf(middle - name_at) > 1.0:
			off.append("%s %.1f" % [str(tab.get("title")), middle - name_at])
	_check("%s: every tab's words on the shown name's line (worst %.1f units off%s)" % [when, worst,
		"; " + ", ".join(off) if not off.is_empty() else ""], off.is_empty())


## The control the strip names [param name] pressed and let go at its middle.
func _press_named(name: String) -> void:
	var control: Control = _bar.tabs.controls_by_name().get(name)
	_check("%s is drawn to be pressed" % name, control != null and control.is_visible_in_tree())
	if control != null:
		var heard: Array = []
		var listen := func(event: InputEvent) -> void: heard.append(event.get_class())
		var down := func() -> void: heard.append("button_down")
		control.gui_input.connect(listen)
		if control is BaseButton:
			(control as BaseButton).button_down.connect(down)
		await _click(control.get_global_rect().get_center(), MOUSE_BUTTON_LEFT, control)
		# A × pressed takes its tab, and itself, away.
		if is_instance_valid(control):
			control.gui_input.disconnect(listen)
			if control is BaseButton:
				(control as BaseButton).button_down.disconnect(down)
		print("  --    %s heard %s" % [name, ", ".join(heard)])


## A press and a lift of [param button] at [param at] (the window's units),
## as the window hears a person's: the window finds what is under them.
##
## The pointer comes over it first: the window's own pointer warped there and
## a motion pushed in, as allcolours_probe presses a Button. A Button counts a
## press only while hovered (BaseButton), and only a window's pointer makes it
## so: headless, + and × heard every press (button_down) and never pressed, so
## the plus case runs in a window (tabplus_probe).
func _click(at: Vector2, button: MouseButton, _over: Control = null) -> void:
	var to_window: Transform2D = root.get_final_transform()
	var where: Vector2 = to_window * at
	if DisplayServer.get_name() != "headless":
		Input.warp_mouse(where)
		await _frames(3)
	var motion := InputEventMouseMotion.new()
	motion.position = where
	motion.global_position = where
	root.push_input(motion)
	await _frames(2)
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = button
		press.pressed = down
		press.position = where
		press.global_position = where
		press.button_mask = (MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT
			else MOUSE_BUTTON_MASK_MIDDLE) if down else 0
		root.push_input(press)
		await _frames(2)


func _until(test: Callable, frames: int = 120) -> bool:
	for _n: int in frames:
		if test.call():
			return true
		await process_frame
	return bool(test.call())


## The close question up, answered [param answer] once it is.
func _answer(answer: BwDialog.Result) -> bool:
	for _n: int in 60:
		var asking: BwDialog = _bar.close_question()
		if asking != null and asking.is_shown():
			print("  --    asked: %s" % asking.title)
			asking.close(answer)
			return true
		await process_frame
	return false


func _case_close() -> void:
	await _ensure_three()
	var b: DocView = _view_titled("Tabs B")
	var path: String = MODELS + "tabs_b.ldr"
	var before: String = _sha(FileAccess.get_file_as_bytes(path))
	_bar.tabs.pick(_docs.views.find(b))
	await _frames(4)
	var builder: Builder = _main.get("_builder")
	builder.select_bricks([builder.world.bricks()[0].id])
	builder.paint_selection(4)
	await _frames(4)
	_bar.show_unsaved()
	var changed: String = _sig(b.doc)
	_check("B changed, not saved", (_main.get("_store") as ModelStore).has_unsaved_work())
	# 1. Its × pressed, Cancel.
	var close: Button = _bar.tabs.controls_by_name()["doc_close"]
	close.pressed.emit()
	_check("× asks", await _answer(BwDialog.Result.SECONDARY))
	await _frames(6)
	_check("Cancel: B still open and shown, its change there, its file's bytes as they were",
		_docs.views.has(b) and _docs.active() == b and _sig(b.doc) == changed
		and _sha(FileAccess.get_file_as_bytes(path)) == before)
	# 2. The middle button on its tab, Don't save: B shown is the one asked.
	_bar.tabs.pick(0)
	await _frames(4)
	var tab: Control = _bar.tabs.controls_by_name()["doc_tab_%d" % _docs.views.find(b)]
	var middle := InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	middle.pressed = false
	tab.call("_gui_input", middle)
	_check("the middle button asks, B shown", await _answer(BwDialog.Result.EXTRA) and true)
	await _frames(10)
	_check("Don't save: B closed (%s), its file's bytes as they were" % ", ".join(_titles()),
		not _docs.views.has(b) and _sha(FileAccess.get_file_as_bytes(path)) == before)
	_check("B listed for Reopen closed tab", (_main.get("_closed") as Array).size() >= 1)
	# 3. Reopen closed tab: B back with its change, not saved.
	await _main.call("reopen_closed")
	await _settled()
	var back: DocView = _view_titled("Tabs B")
	_check("Reopen closed tab: B back, shown, its change there (%s, was %s)" % [_sig(back.doc) if back != null else "-",
		changed], back != null and _docs.active() == back and _sig(back.doc) == changed)
	_check("and still not saved, bound to its file (%s)" % (back.doc.store.binding.path
		if back != null and back.doc.store.binding != null else "none"),
		back != null and back.doc.store.has_unsaved_work() and back.doc.store.binding != null
		and back.doc.store.binding.path.ends_with("tabs_b.ldr"))
	# 4. File › Close tab (Ctrl+W's command), Save.
	(_main.get("_shell") as Shell).run("close_tab")
	_check("Close tab asks", await _answer(BwDialog.Result.PRIMARY))
	for _n: int in 120:
		if not _docs.views.has(back):
			break
		await process_frame
	await _frames(6)
	var after: PackedByteArray = FileAccess.get_file_as_bytes(path)
	_check("Save: B closed (%s), its file's bytes changed (%s -> %s)" % [", ".join(_titles()), before.left(12),
		_sha(after).left(12)], not _docs.views.has(back) and _sha(after) != before)
	var again: ModelDocument = await _open(path)
	_check("B's file opened again is B as it stood when closed (%s, %s)" % [_sig(again), changed],
		again != null and _sig(again) == changed)
	# The window's first tab (the car's, Main's own) closed: emptied, off the strip.
	var home: ModelDocument = _docs.docs[0]
	var home_view: DocView = _docs.view_of(home)
	if home_view != null:
		# Not waited on: it waits on the question, answered here.
		_main.call("close_view", home_view)
		await _answer(BwDialog.Result.EXTRA)
		for _n: int in 120:
			if _docs.view_of(home) == null:
				break
			await process_frame
		await _frames(10)
		_check("the first tab closed: off the strip (%s), its model emptied" % ", ".join(_titles()),
			_docs.view_of(home) == null and home.world.brick_count() - home.store.scenery.size() == 0)
		_bar.ask_for_new()
		await _frames(10)
		_check("New takes it: a new Untitled tab (%s)" % ", ".join(_titles()),
			_docs.active().doc == home and home.store.title == ModelStore.UNTITLED)


func _case_keys() -> void:
	await _ensure_three()
	var shell: Shell = _main.get("_shell")
	var first: DocView = _docs.active()
	var at: int = _docs.views.find(first)
	shell.run("next_tab")
	await _frames(4)
	_check("Next tab: the one to the right, round the end",
		_docs.active() == _docs.views[(at + 1) % _docs.views.size()])
	shell.run("previous_tab")
	await _frames(4)
	_check("Previous tab: back", _docs.active() == first)
	var key := InputEventKey.new()
	key.keycode = KEY_TAB
	key.ctrl_pressed = true
	key.pressed = true
	_main.call("_input", key)
	await _frames(4)
	_check("Ctrl+Tab through the window's input: the next", _docs.active() == _docs.views[(at + 1) % _docs.views.size()])
	key.shift_pressed = true
	_main.call("_input", key)
	await _frames(4)
	_check("Ctrl+Shift+Tab: back", _docs.active() == first)
	for name: String in ["close_tab", "next_tab", "previous_tab", "reopen_tab"]:
		var command: Variant = shell.command(name)
		var accel: int = int(command.get("accel")) if command != null else 0
		_check("%s is a command, its key %s" % [name, Keymap.listed_key(accel)], command != null and accel != 0)
	_check("File › Tabs holds them", Commands.SUBMENUS.has("tabs") and Commands.SUBMENUS["tabs"].has("reopen_tab"))
	# The keys as a person presses them, through the window's input and the
	# keymap: Ctrl+W closes the tab shown (nothing changed in it, nothing
	# asked), Ctrl+Shift+T brings it back.
	await _open(MODELS + "tabs_more_9.ldr")
	var count: int = _docs.views.size()
	await _press(KEY_W, true, false)
	_check("Ctrl+W pressed: the tab shown closed (%d -> %d)" % [count, _docs.views.size()],
		_docs.views.size() == count - 1 and _view_titled("More model 9") == null)
	await _press(KEY_T, true, true)
	await _settled()
	_check("Ctrl+Shift+T pressed: it is back and shown (%s)" % ", ".join(_titles()),
		_view_titled("More model 9") != null and _docs.active() == _view_titled("More model 9"))
	# New by its key, over a model that is somebody's: a tab of its own,
	# begun there, nothing refused for the tab it was pressed over.
	var wrong: int = ModelDocument.wrong_document
	count = _docs.views.size()
	await _press(KEY_N, true, false)
	await _settled()
	_check("Ctrl+N pressed: a new Untitled tab, shown (%s), nothing refused (%d)" % [", ".join(_titles()),
		ModelDocument.wrong_document - wrong], _docs.views.size() == count + 1
		and str(_main.call("_title_of", _docs.active())) == ModelStore.UNTITLED
		and ModelDocument.wrong_document == wrong)


## [param code] pressed and let go as a keyboard does, with Ctrl and Shift as given.
func _press(code: Key, ctrl: bool, shift: bool) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.ctrl_pressed = ctrl
		key.shift_pressed = shift
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await _frames(3)
	await _frames(20)


func _case_restore() -> void:
	await _ensure_three()
	var camera: CadCamera = _main.get("_camera")
	var looks: Array = []
	# Each looked at from its own place, the second left shown.
	for n: int in _docs.views.size():
		_bar.tabs.pick(n)
		await _frames(4)
		var view: Dictionary = camera.state()
		view["yaw"] = 0.3 + 0.4 * n
		view["distance"] = 600.0 + 150.0 * n
		camera.put_state(view)
		await _frames(90)
		looks.append(camera.state())
	_bar.tabs.pick(1)
	await _frames(60)
	var want: Array = []
	for view: DocView in _docs.views:
		want.append({"title": str(_main.call("_title_of", view)),
			"sig": _sig(view.doc), "camera": view.camera if view != _docs.active() else camera.state()})
	for doc: ModelDocument in _docs.docs:
		doc.store.write_now()
	_main.set("_tabs_said", "")
	_main.call("_keep_tabs")
	_write("user://doctabs_want.json", JSON.stringify({"want": want, "shown": 1}))
	_check("tabs.json written (%d bytes)" % FileAccess.get_file_as_bytes(TabSession.path("tabs.json")).size(),
		FileAccess.file_exists(TabSession.path("tabs.json")))
	# The app again, on the same session and data: what a restart finds.
	var said: Array = []
	var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://src/dev/doctabs_probe.gd", "--",
		"--doctabs-phase=back"], said, true)
	var lines: PackedStringArray = str("".join(said)).split("\n")
	var shown := PackedStringArray()
	for line: String in lines:
		if line.begins_with("  ok") or line.begins_with("  FAIL") or line.begins_with("doctabs back"):
			shown.append(line)
	print("  --    the second run said:\n" + "\n".join(shown))
	_check("a second run on the same session brought every tab back (exit %d, %d FAIL lines)"
		% [code, Array(shown).filter(func(l: String) -> bool: return l.begins_with("  FAIL")).size()],
		code == 0 and shown.size() > 3 and not "\n".join(shown).contains("FAIL"))


## A phone's sheet of the open models (Main.open_tab_sheet): each with its ×
## and New, a tap on one shows it. Pictured in a phone's window.
func _case_sheet() -> void:
	await _ensure_three()
	_main.call("open_tab_sheet")
	await _frames(30)
	var named: Dictionary = (_main.get("_tab_sheet") as Object).call("controls_by_name") \
		if _main.get("_tab_sheet") != null else {}
	_check("the sheet lists the three, each with its ×, and New (%s)" % ", ".join(PackedStringArray(named.keys())),
		named.has("tab_sheet_0") and named.has("tab_sheet_2") and named.has("tab_sheet_close_1")
		and named.has("tab_sheet_new"))
	await _picture("sheet")
	if named.has("tab_sheet_0"):
		(named["tab_sheet_0"] as Button).pressed.emit()
		await _frames(30)
		_check("a tap on the first shows it, and the sheet goes", _docs.views.find(_docs.active()) == 0
			and _main.get("_tab_sheet") == null)


## The second run: what the first left, found.
func _case_back() -> void:
	var store: ModelStore = _main.get("_store")
	# The start's own restore of the tab's model, then its tabs (Main's start
	# does both; a probe's start does neither, and opens the example car,
	# which a start that brings back an empty tab never does: taken off first).
	await _bar._start_new()
	await store.restore_fetched()
	store.listen()
	await _frames(10)
	_main.call("restore_tabs")
	await _settled()
	await _frames(120)
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://doctabs_want.json"))
	var want: Array = told["want"]
	var titles: PackedStringArray = _titles()
	var wanted := PackedStringArray()
	for entry: Dictionary in want:
		wanted.append(str(entry["title"]))
	_check("the same tabs in the same order (%s; was %s)" % [", ".join(titles), ", ".join(wanted)], titles == wanted)
	_check("the same one shown (%d)" % _docs.views.find(_docs.active()),
		_docs.views.find(_docs.active()) == int(told["shown"]))
	var camera: CadCamera = _main.get("_camera")
	var first_shown: DocView = _docs.active()
	for n: int in mini(want.size(), _docs.views.size()):
		var view: DocView = _docs.views[n]
		if view != first_shown:
			_check("tab %d (%s) not read until shown" % [n, titles[n]],
				not view.pending.is_empty() or view.doc.store.journal.is_empty())
		_bar.tabs.pick(n)
		await _settled()
		await _frames(90)
		var was: Dictionary = want[n]["camera"]
		var now: Dictionary = camera.state()
		_check("tab %d (%s): its model as it was (%s, %s), its camera where it was (yaw %.2f / %.2f, distance %.0f / %.0f)"
			% [n, titles[n], _sig(view.doc), want[n]["sig"], float(now.get("yaw", 0)), float(was.get("yaw", 0)),
			float(now.get("distance", 0)), float(was.get("distance", 0))],
			_sig(view.doc) == str(want[n]["sig"]) and absf(float(now.get("yaw", 0)) - float(was.get("yaw", 0))) < 0.02
			and absf(float(now.get("distance", 0)) - float(was.get("distance", 0))) < 2.0)
