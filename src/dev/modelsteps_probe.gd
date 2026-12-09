## The Model and Steps tabs a builder works from (uxfixG, uxaudit4 #6), in a
## window, dark then light, at a desk (1440 x 900) and on a phone (--phone,
## 390 x 844 at a browser's scale, by touches):
##
##   godot --path . --resolution 1440x900 --script src/dev/modelsteps_probe.gd -- --pictures=DIR
##   tools/probe.sh modelsteps_probe -- --pictures=@out
##   PROBE_SIZE=390x844 tools/probe.sh modelsteps_probe -- --phone --pictures=@out
##
## Model: an empty model says what to do in one line (no "Model 0"); the car's
## tree lists its loose parts a row a kind, each with its picture, how many and
## its eye and lock; a kind's row selects its parts, and the selection made in
## the view lights the rows of the kinds it holds (all of them, some of them);
## a kind's eye hides its parts and shows them again; a sub-assembly's row
## menu says Rename. Steps: a row a step with the booklet's picture of it and
## its parts' pictures, pressed it shows the timeline on that step and the row
## is lit, and the timeline stepped on lights the next. A 1,073-part train
## (10194-1, 86 steps) worked out ahead as it opens: its Steps tab opens with
## every row in under 100 ms. On a phone, the same rows in the Parts sheet's
## Steps tab, finger-sized (44 points at least), and the tree's kinds in Model.
## Pictures go to DIR; look at them.
extends SceneTree

const CAR := "res://models/car.ldr"
const TRAIN := "res://vendor/omr/files/10194-1.mpd"

var _failures: int = 0
var _main: Node
var _shell: Shell
var _pictures: String = ""
var _phone: bool = false
var _only_pictures: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no window: this probe needs one")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		if arg == "--phone":
			_phone = true
		# pre261's panel, for pictures beside these: nothing of it is checked.
		if arg == "--before":
			_only_pictures = true
	if _phone:
		Phone._on = 1
		Phone._wide = false
		Input.emulate_touch_from_mouse = true
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(60)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = false
	_shell = _main.get("_shell")
	var library: PartLibrary = _main.get("_library")
	for _n: int in 600:
		if library.search_ready():
			break
		await process_frame
	if _phone:
		await _phone_walk()
	else:
		await _desk_walk()
	_finish()


func _finish() -> void:
	print("")
	print("modelsteps: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 and not _only_pictures else 0)


# -- at a desk ---------------------------------------------------------------------


func _desk_walk() -> void:
	var frame: Node = _main.get("_frame")
	var left: Control = frame.get("left") if frame != null else null
	if not _check("the studio's left panel is up", left != null):
		return
	# Empty.
	_main.call("clear_model")
	await _frames(20)
	left.call("choose", "Model")
	await _frames(20)
	var tree: Outliner = _shell.outliner
	var empty: Label = tree.find_child("ModelEmpty", true, false) as Label
	if not _only_pictures:
		_check("an empty model says what to do in one line (%s), no tree" % (empty.text if empty != null else "none"),
			empty != null and empty.is_visible_in_tree() and not empty.text.is_empty()
			and not (tree.get("_tree") as Tree).is_visible_in_tree())
	await _said_once(left, empty)
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(20)
		await _picture("model_empty", dark)
	BwTheme.set_dark(self, true)
	# The car.
	await _open(CAR)
	left.call("choose", "Model")
	await _frames(30)
	await _kinds(tree)
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(40)
		await _picture("model_car", dark)
	BwTheme.set_dark(self, true)
	await _frames(20)
	(_main.get("_builder") as Builder).clear_selection()
	left.call("choose", "Steps")
	var list: Control = left.get("steps_list") as Control
	await _steps(list, "car")
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(40)
		await _picture("steps_car", dark)
	BwTheme.set_dark(self, true)
	await _press_row(list)
	await _picture("steps_car_pressed", true)
	# The train: worked out ahead as it opens, its tab opening with its rows.
	var bar: Node = _main.get("_steps")
	if bar != null and bar.visible:
		await _main.call("_toggle_steps")
	left.call("choose", "Parts")
	await _open(TRAIN)
	if list != null:
		for _n: int in 1800:
			await process_frame
			if bool((list.call("state") as Dictionary).get("current")):
				break
	var began: int = Time.get_ticks_usec()
	left.call("choose", "Steps")
	var took: float = (Time.get_ticks_usec() - began) / 1000.0
	if not _only_pictures and list != null:
		var state: Dictionary = list.call("state")
		_check("10194-1 (%d parts): its Steps tab opens with every row (%d) in %.1f ms, under 100" % [
			(_main.get("_world") as BrickWorld).brick_count(), int(state["rows"]), took],
			int(state["rows"]) >= 50 and bool(state["current"]) and took < 100.0)
	await _steps_pictures(list)
	await _picture("steps_train", true)


## An empty model says what to do once, where the eye is: the Model tab while
## it shows (the status line's facts silent), else the status line (the tab
## not shown); the inspector's Parts plain, its other facts hidden.
func _said_once(left: Control, empty: Label) -> void:
	if _only_pictures or empty == null:
		return
	var counts: Label = _main.get("_counts") as Label
	var inspector: Control = (_main.get("_frame") as Node).get("inspector") as Control
	var parts: Label = inspector.find_child("fact_parts", true, false) as Label
	var weight: Label = inspector.find_child("fact_weight", true, false) as Label
	await create_timer(0.6).timeout
	await _frames(10)
	_check("on the Model tab the line is said once, there (status facts \"%s\", inspector Parts \"%s\", Weight %s)" % [
		counts.text, parts.text, "shown" if weight.is_visible_in_tree() else "hidden"],
		empty.is_visible_in_tree() and counts.text.is_empty() and parts.text == "0 bricks"
		and not weight.is_visible_in_tree())
	left.call("choose", "Parts")
	await create_timer(0.6).timeout
	await _frames(10)
	_check("on the Parts tab the status line says it (\"%s\"), in the tab's words, and not the inspector" % counts.text,
		counts.text == empty.text and parts.text == "0 bricks")
	left.call("choose", "Model")
	await create_timer(0.6).timeout
	await _frames(10)


func _kinds(tree: Outliner) -> void:
	var rows: Dictionary = tree.get("_kinds")
	if _only_pictures:
		return
	_check("the car's tree lists its loose parts a row a kind (%d kinds)" % rows.size(), rows.size() >= 5)
	if rows.is_empty():
		return
	var gui: Tree = tree.get("_tree")
	var metas: Array = rows.keys()
	var first: String = metas[0]
	var row: TreeItem = tree.call("_find", gui.get_root(), first)
	var ids: PackedInt64Array = (rows[first] as Dictionary)["ids"]
	# The count in a column of its own (uxaudit5 item 8): after the name in its
	# cell, the name's ellipsis cut it ("Plate 1×1 Round ×…").
	_check("a kind's row says its name, and how many in a column of its own (%s | %s)" % [
		row.get_text(Outliner.NAME), row.get_text(Outliner.COUNT)],
		row.get_text(Outliner.COUNT) == "×%d" % ids.size() and row.get_text(Outliner.NAME).length() > 2)
	# The eye and the lock on the row under the pointer, or where it is hidden
	# or locked (the lead, 12-09): none at rest, so the name has the room.
	var at_rest: int = row.get_button_count(Outliner.TOGGLES)
	tree.hover(row)
	var under: int = row.get_button_count(Outliner.TOGGLES)
	tree.hover(null)
	_check("a kind's row has no eye or lock at rest (%d), and both under the pointer (%d)" % [at_rest, under],
		at_rest == 0 and under == 2)
	await _frames(90)
	var pictured: int = 0
	for meta: String in rows:
		var one: TreeItem = tree.call("_find", gui.get_root(), meta)
		if one != null and one.get_icon(0) != null:
			pictured += 1
	_check("the kinds' rows draw the parts browser's pictures (%d of %d)" % [pictured, rows.size()],
		pictured >= rows.size() - 1)
	# A kind's row selects its parts.
	row.select(0)
	await _frames(10)
	var builder: Builder = _main.get("_builder")
	_check("a kind's row selects its %d parts (%d selected)" % [ids.size(), builder.selection.size()],
		builder.selection.size() == ids.size() and Array(ids).all(func(id: int) -> bool:
			return builder.selection.has(id)))
	await _frames(10)
	row = tree.call("_find", gui.get_root(), first)
	_check("its row is lit with them", row != null and (row.is_selected(0) or _tint(row) > 0.0))
	# The view's selection: one part of the kind lights its row fainter.
	builder.selection.clear()
	builder.selection[int(ids[0])] = true
	builder.selection_changed.emit(1)
	await _frames(20)
	row = tree.call("_find", gui.get_root(), first)
	var faint: float = _tint(row)
	var other: TreeItem = tree.call("_find", gui.get_root(), metas[1])
	_check("one of its parts selected in the view lights its row (alpha %.2f) and not another's (%.2f)" % [
		faint, _tint(other)], faint > 0.0 and other != null and _tint(other) == 0.0)
	await _picture("model_car_selected", true)
	builder.clear_selection()
	await _frames(10)
	# Its eye hides them, and shows them again.
	row = tree.call("_find", gui.get_root(), first)
	tree.call("_on_button", row, 1, Outliner.EYE, MOUSE_BUTTON_LEFT)
	await _frames(10)
	_check("a kind's eye hides its parts", Array(ids).all(func(id: int) -> bool:
		return builder.lattice.unseen.has(id)))
	row = tree.call("_find", gui.get_root(), first)
	tree.hover(null)
	_check("a hidden kind's row keeps its eye at rest, and only its eye (%d)" % row.get_button_count(
		Outliner.TOGGLES), row.get_button_count(Outliner.TOGGLES) == 1
		and row.get_button_id(Outliner.TOGGLES, 0) == Outliner.EYE)
	tree.call("_on_button", row, 1, Outliner.EYE, MOUSE_BUTTON_LEFT)
	await _frames(10)
	_check("and shows them again", not Array(ids).any(func(id: int) -> bool:
		return builder.lattice.unseen.has(id)))
	# The model's row hides and locks too, its eye and lock under the pointer.
	var top: TreeItem = gui.get_root()
	tree.hover(top)
	_check("the model's own row has its eye and lock under the pointer (%d)" % top.get_button_count(
		Outliner.TOGGLES), top.get_button_count(Outliner.TOGGLES) == 2)
	tree.hover(null)


## How strongly a row is tinted: 0 with none set (a TreeItem says opaque
## black for a colour never set).
func _tint(row: TreeItem) -> float:
	if row == null:
		return 0.0
	var tint: Color = row.get_custom_bg_color(0)
	return 0.0 if tint == Color(0, 0, 0, 1) else tint.a


func _steps(list: Control, what: String) -> void:
	if list == null:
		await _frames(30)
		return
	await _frames(10)
	var state: Dictionary = list.call("state")
	if not _only_pictures:
		_check("%s: a row a step (%d rows, %s), opened in %.1f ms" % [what, int(state["rows"]), state["note"],
			float(list.get("opened_ms"))], int(state["rows"]) >= 5)
	await _steps_pictures(list)


func _steps_pictures(list: Control) -> void:
	if list == null:
		return
	for _n: int in 600:
		await process_frame
		if int((list.call("state") as Dictionary)["pictures"]) >= 4:
			break
	await _frames(30)
	var state: Dictionary = list.call("state")
	if not _only_pictures:
		_check("the rows in sight draw their step's picture as the booklet does (%d drawn)" % int(state["pictures"]),
			int(state["pictures"]) >= 4)


func _press_row(list: Control) -> void:
	if list == null or _only_pictures:
		return
	var rows: Dictionary = list.call("rows_by_name")
	var row: Button = rows.get("step_row_5")
	if not _check("a row for step 5", row != null):
		return
	row.pressed.emit()
	for _n: int in 300:
		await process_frame
		var bar: Node = _main.get("_steps")
		if bar != null and bar.visible and bar.call("current_step") != null:
			break
	await _frames(30)
	var steps_bar: Node = _main.get("_steps")
	var shown: Variant = steps_bar.call("current_step") if steps_bar != null else null
	_check("pressed, the timeline shows step 5 (%s)" % (str(shown.get("number")) if shown != null else "none"),
		shown != null and int(shown.get("number")) == 5)
	_check("and step 5's row is lit (%d)" % int((list.call("state") as Dictionary)["lit"]),
		int((list.call("state") as Dictionary)["lit"]) == 5 and row.button_pressed)
	steps_bar.call("step_forward")
	await _frames(30)
	_check("the timeline stepped on lights step 6's row (%d)" % int((list.call("state") as Dictionary)["lit"]),
		int((list.call("state") as Dictionary)["lit"]) == 6)


# -- on a phone --------------------------------------------------------------------


func _phone_walk() -> void:
	var phone: PhoneShell = _main.get("_phone") as PhoneShell
	if not _check("a phone's layout (PhoneShell)", phone != null):
		return
	phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	ShellPrefs.put("interface_size", 1.0)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, 1.0, true)
	await _frames(40)
	await _open(CAR)
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(30)
		# A turn of theme makes the sheets again: their tabs read afresh.
		var parts: Control = phone.get("_parts")
		if not bool(parts.call("is_open")):
			await _tap(phone.controls_by_name().get("phone_parts"))
			await _frames(40)
		parts.call("open", "full")
		await _frames(30)
		var tabs: Dictionary = parts.get("tabs")
		await _tap(tabs.get("Model"))
		await _frames(60)
		if dark and not _only_pictures:
			_finger_rows()
		await _picture("phone_model", dark)
		await _tap(tabs.get("Steps"))
		await _frames(30)
		var list: Control = phone.get("_steps_page") as Control
		if list != null and list.has_method("state"):
			await _steps_pictures(list)
			if not _only_pictures and dark:
				var rows: Dictionary = list.call("rows_by_name")
				var k: float = Phone.per_point(root)
				var row: Control = rows.get("step_row_1")
				_check("a phone's step row is finger-sized (%.0f points tall, 44 at least)" % (
					row.size.y / k if row != null else 0.0), row != null and row.size.y / k >= 44.0)
		await _frames(20)
		await _picture("phone_steps", dark)
		await _tap(tabs.get("Parts"))
		await _frames(20)
	BwTheme.set_dark(self, true)


## A phone's kind rows as its step rows: the part's picture about 40 points,
## its name and "×N", the eye and the lock 44-point targets, the row 56.
func _finger_rows() -> void:
	var tree: Outliner = _shell.outliner
	var gui: Tree = tree.get("_tree")
	var kinds: Dictionary = tree.get("_kinds")
	if not _check("the phone's Model tab lists the car's kinds (%d)" % kinds.size(), not kinds.is_empty()):
		return
	var row: TreeItem = tree.call("_find", gui.get_root(), kinds.keys()[0])
	var k: float = Phone.per_point(root)
	var scale: float = gui.get_global_transform().get_scale().y
	var tall: float = gui.get_item_area_rect(row).size.y * scale / k
	var eye: Texture2D = row.get_button(Outliner.TOGGLES, 0)
	# A button's pressable square: its picture and the pressed box's margins.
	var box: StyleBox = gui.get_theme_stylebox(&"button_pressed")
	var padding: float = box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM) if box != null else 0.0
	var target: float = (eye.get_size().y + padding) * scale / k if eye != null else 0.0
	var picture: float = float(row.get_icon_max_width(0)) * scale / k
	_check("a phone's kind row: %.0f points tall (56), its eye a %.0f-point target (44), its picture %.0f (40), \"%s\"" % [
		tall, target, picture, row.get_text(0)], absf(tall - 56.0) <= 6.0 and target >= 43.0
		and picture >= 36.0 and row.get_text(0).contains("×"))


func _tap(control: Control) -> void:
	if control == null:
		_check("a control to tap", false)
		return
	var at: Vector2 = root.get_final_transform() * (control.get_screen_transform() * (control.size * 0.5))
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = at
		touch.pressed = pressed
		Input.parse_input_event(touch)
		await _frames(4)


# -- shared ------------------------------------------------------------------------


func _open(path: String) -> void:
	var placed: int = int(_main.call("_open", ProjectSettings.globalize_path(path)))
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	var world: BrickWorld = _main.get("_world")
	for _n: int in 2400:
		await process_frame
		if not world.is_being_laid():
			break
	await _frames(30)
	print("  opened %s: %d parts" % [path.get_file(), placed])


func _picture(what: String, dark: bool) -> void:
	if _pictures.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _pictures.path_join("%s_%s_%dx%d.png" % [what, "dark" if dark else "light",
		image.get_width(), image.get_height()])
	image.save_png(path)
	print("    picture: %s" % path)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
