## The 797-part corner shop at a desk and on a phone (uxaudit5 item 8,
## uxfixI8, 2026-12-09): framed whole in the frame the status line says
## "Opened", where the parts still on their way go framed with it; turned by
## a drag beside the car, each frame's time and its split (the scripts and
## input before drawing, the drawing); the Model tab's counts whole, the name
## giving way; the Steps tab's pictures drawn for the rows in sight, a
## brick's shape where one is still to come; dark and light.
##
##   godot --path . --resolution 1440x900 --script src/dev/bigshop_probe.gd -- --pictures=DIR
##   tools/probe.sh bigshop_probe -- --pictures=@out
##   PROBE_SIZE=390x844 tools/probe.sh bigshop_probe -- --phone --pictures=@out   (844x390 too)
##   ... -- --turns-only       the car's and the shop's turns alone, timed
##
## Frame times are this window's own, the car's and the shop's in the same
## run a minute apart: read them against each other, never a wall clock.
extends SceneTree

const SHOP := "res://models/corner_shop.ldr"
const CAR := "res://models/car.ldr"
## A turn: this many frames of a right-drag across the model, a step a frame.
const TURN_FRAMES := 60
## The shop's turn may take this many times the car's frame, at the 95th.
const TURN_RATIO := 2.0

var _main: Node
var _bar: ModelBar
var _pictures: String = ""
var _phone_wanted: bool = false
var _turns_only: bool = false
var _failed: int = 0
var _passed: int = 0
var _said: Array[String] = []
var _said_frame: Array[int] = []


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
		elif arg == "--phone":
			_phone_wanted = true
		elif arg == "--turns-only":
			_turns_only = true
	if _phone_wanted:
		var window: Vector2i = DisplayServer.window_get_size()
		Phone._on = 1
		Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
		Input.emulate_touch_from_mouse = true
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = false
	_bar = _main.get("_bar") as ModelBar
	_bar.said.connect(func(words: String) -> void:
		_said.append(words)
		_said_frame.append(Engine.get_frames_drawn()))
	if _phone_wanted:
		await _phone_walk()
		_finish()
		return
	await _open(CAR)
	var car: Dictionary = await _turn("the car")
	if _turns_only:
		var shop_only: Dictionary = await _open_and_turn()
		_compare(car, shop_only)
		_finish()
		return
	var shop: Dictionary = await _open_and_turn()
	_compare(car, shop)
	_coming_framed()
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _frames(20)
		var theme: String = "dark" if dark else "light"
		await _picture(theme, "shop_opened")
		await _model_tab(theme)
		await _steps_tab(theme)
	_finish()


# -- opening and framing ----------------------------------------------------------------


## [param path] opened as File, Open opens a model a person picks
## (ModelBar._on_pick), and the frame the line said "Opened" in.
func _open(path: String) -> int:
	_said.clear()
	_said_frame.clear()
	var placed: Variant = await _bar.open_with_progress(path)
	if placed is int and int(placed) >= 0:
		_bar.opened.emit(int(placed))
	for n: int in _said.size():
		if _said[n].begins_with("Opened"):
			return _said_frame[n]
	return -1


func _open_and_turn() -> Dictionary:
	var said_in: int = await _open(SHOP)
	# The frame "Opened" was said in drawn: the view on the model then.
	await RenderingServer.frame_post_draw
	var framed: Dictionary = _framing()
	_check("the shop said \"Opened …\" (frame %d)" % said_in, said_in >= 0)
	_check("the frame after it was said shows the shop whole: every corner of it in the view (%s)"
		% str(framed), bool(framed["whole"]))
	_check("and fills the view, not a speck (%.0f%% of its smaller side)" % (100.0 * float(framed["fills"])),
		float(framed["fills"]) >= 0.35)
	await _picture("dark", "shop_said_opened")
	return await _turn("the corner shop")


## Whether the model's box stands whole in the view and how much of it it
## takes: its eight corners on the screen.
func _framing() -> Dictionary:
	var camera: Camera3D = _main.get("_camera")
	var box: AABB = _main.call("_model_bounds")
	var seen: Rect2 = camera.call("seen_rect")
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for n: int in 8:
		var at: Vector2 = camera.unproject_position(box.get_endpoint(n))
		low = low.min(at)
		high = high.max(at)
	var drawn := Rect2(low, high - low)
	var whole: bool = seen.grow(2.0).encloses(drawn)
	var fills: float = maxf(drawn.size.x / seen.size.x, drawn.size.y / seen.size.y)
	return {"whole": whole, "fills": fills, "drawn": drawn, "seen": seen}


## A model whose parts are still on their way (a browser fetches them as it
## opens) is framed where they go too: one put far from the model, waiting.
func _coming_framed() -> void:
	var store: ModelStore = _main.get("_store")
	var built: AABB = _main.call("_model_bounds")
	var far := LdrModel.Placement.new("3001", 4, Transform3D(Basis.IDENTITY,
		built.end + Vector3(400.0, 0.0, 400.0)), 0)
	var awaited_in: int = int(store.get("_awaited_in"))
	store.set("_awaited_in", (_main.get("_world") as BrickWorld).generation())
	store.awaited.append(far)
	var framing: AABB = _main.call("_built_bounds")
	_check("a part still on its way is framed with the model (%s holds %s)" % [framing, far.transform.origin],
		framing.grow(1.0).has_point(far.transform.origin) and framing.encloses(built))
	store.awaited.erase(far)
	store.set("_awaited_in", awaited_in)
	_check("and with none on their way the frame is the parts' own",
		(_main.call("_built_bounds") as AABB).is_equal_approx(built))


# -- turning ------------------------------------------------------------------------------


## A right-drag across the middle of the view, a step a frame, each frame
## timed and split: the scripts and input before drawing, and the drawing.
func _turn(what: String) -> Dictionary:
	var camera: Camera3D = _main.get("_camera")
	var seen: Rect2 = camera.call("seen_rect")
	var middle: Vector2 = seen.get_center() - Vector2(TURN_FRAMES * 3.0, 0.0)
	await _frames(30)
	var stamps: Array = []
	var pre := func() -> void: stamps.append(["pre", Time.get_ticks_usec()])
	var post := func() -> void: stamps.append(["post", Time.get_ticks_usec()])
	RenderingServer.frame_pre_draw.connect(pre)
	RenderingServer.frame_post_draw.connect(post)
	_mouse(middle, Vector2.ZERO, 0)
	_press(MOUSE_BUTTON_RIGHT, middle, true)
	var frames: Array[float] = []
	var before_draw: Array[float] = []
	var drawing: Array[float] = []
	var last: int = Time.get_ticks_usec()
	for n: int in TURN_FRAMES:
		stamps.clear()
		_mouse(middle + Vector2(6.0 * n, 0.0), Vector2(6.0, 0.0), MOUSE_BUTTON_MASK_RIGHT)
		var began: int = Time.get_ticks_usec()
		await process_frame
		var processed: int = Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		var pre_at: int = processed
		for stamp: Array in stamps:
			if stamp[0] == "pre":
				pre_at = int(stamp[1])
		before_draw.append((pre_at - began) / 1000.0)
		drawing.append((now - pre_at) / 1000.0)
	_press(MOUSE_BUTTON_RIGHT, middle + Vector2(6.0 * TURN_FRAMES, 0.0), false)
	RenderingServer.frame_pre_draw.disconnect(pre)
	RenderingServer.frame_post_draw.disconnect(post)
	# The first few frames compile what the turn first draws.
	var timed: Array[float] = frames.slice(5)
	var out: Dictionary = {"what": what, "p50": _nth(timed, 0.5), "p95": _nth(timed, 0.95),
		"max": _nth(timed, 1.0), "before_draw_p50": _nth(before_draw.slice(5), 0.5),
		"before_draw_p95": _nth(before_draw.slice(5), 0.95), "drawing_p50": _nth(drawing.slice(5), 0.5),
		"drawing_p95": _nth(drawing.slice(5), 0.95), "worst": []}
	var order: Array = range(frames.size())
	order.sort_custom(func(a: int, b: int) -> bool: return frames[a] > frames[b])
	for n: int in mini(5, order.size()):
		var at: int = order[n]
		(out["worst"] as Array).append("#%d %.1f ms (scripts %.1f, drawing %.1f)" % [at, frames[at],
			before_draw[at], drawing[at]])
	print("  TURN %s: %d frames, p50 %.1f ms, p95 %.1f ms, max %.1f ms; scripts p50 %.1f p95 %.1f; drawing p50 %.1f p95 %.1f"
		% [what, timed.size(), out["p50"], out["p95"], out["max"], out["before_draw_p50"],
		out["before_draw_p95"], out["drawing_p50"], out["drawing_p95"]])
	print("    longest: %s" % ", ".join(out["worst"]))
	await _frames(20)
	return out


func _compare(car: Dictionary, shop: Dictionary) -> void:
	_check("the shop's turn p95 %.1f ms is within %.0fx the car's %.1f ms (p50 %.1f against %.1f)" % [
		shop["p95"], TURN_RATIO, car["p95"], shop["p50"], car["p50"]],
		float(shop["p95"]) <= TURN_RATIO * maxf(float(car["p95"]), 8.0))


func _nth(values: Array, at: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array = values.duplicate()
	sorted.sort()
	return float(sorted[clampi(roundi(at * (sorted.size() - 1)), 0, sorted.size() - 1)])


# -- the Model and Steps tabs ---------------------------------------------------------


func _left() -> Control:
	var frame: Node = _main.get("_frame")
	return frame.get("left") as Control if frame != null else null


func _model_tab(theme: String) -> void:
	_left().call("choose", "Model")
	await _frames(30)
	var shell: Shell = _main.get("_shell")
	var outliner: Outliner = shell.outliner
	var tree: Tree = outliner.get("_tree")
	var font: Font = tree.get_theme_font(&"font")
	var size: int = tree.get_theme_font_size(&"font_size")
	var counted: int = 0
	var cut: Array[String] = []
	var rows: Array[TreeItem] = [tree.get_root()]
	var column: float = tree.get_column_width(Outliner.COUNT)
	while not rows.is_empty():
		var row: TreeItem = rows.pop_back()
		if row == null:
			continue
		rows.append_array(row.get_children())
		var count: String = row.get_text(Outliner.COUNT)
		if count.is_empty():
			continue
		counted += 1
		var wide: float = font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > column:
			cut.append("%s %s (%.0f in %.0f)" % [row.get_text(Outliner.NAME), count, wide, column])
		# "Door 1×4×6" is a name; " ×12" at its end was the count.
		if RegEx.create_from_string("\\s×\\d+$").search(row.get_text(Outliner.NAME)) != null:
			cut.append("%s: its count in its name" % row.get_text(Outliner.NAME))
	_check("%s: the Model tab's %d counts each stand whole in their own column (%s)" % [theme, counted,
		", ".join(cut.slice(0, 4))], counted > 20 and cut.is_empty())
	# The names (the lead, 12-09: "Brick 1×1 ...", "Glass for ..."): with no
	# eye or lock at rest a part's name has its row's room, and one still too
	# long keeps what tells it apart (PartWords.cut), never cut at its end.
	await _frames(5)
	var buttons_at_rest: int = 0
	var fitted: Array[String] = []
	var names_cut: Array[String] = []
	var named: int = 0
	rows = [tree.get_root()]
	while not rows.is_empty():
		var row: TreeItem = rows.pop_back()
		rows.append_array(row.get_children())
		if not row.has_meta(&"full"):
			continue
		named += 1
		buttons_at_rest += row.get_button_count(Outliner.TOGGLES)
		var text: String = row.get_text(Outliner.NAME)
		var full: String = str(row.get_meta(&"full"))
		var room: float = float(outliner.call("_name_room", row))
		var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if text != full:
			fitted.append("%s -> %s" % [full, text])
		# A print is told apart by what it pictures, said first: its end may go.
		var print_cut: bool = full.ends_with(" Pattern") and text.ends_with(" …")
		if wide > room + 4.0 or ((text.ends_with("…") or text.ends_with("...")) and not print_cut):
			names_cut.append("%s (%.0f in %.0f)" % [text, wide, room])
	print("  fitted names: ", "; ".join(fitted.slice(0, 12)))
	_check("%s: no eye or lock at rest on %d part rows (%d), each name whole or fitted keeping its end (%d fitted; cut: %s)" % [
		theme, named, buttons_at_rest, fitted.size(), ", ".join(names_cut.slice(0, 4))],
		named > 20 and buttons_at_rest == 0 and names_cut.is_empty())
	var first_kind: TreeItem = null
	for row: TreeItem in tree.get_root().get_children():
		if str(row.get_metadata(0)).begins_with(Outliner.KIND):
			first_kind = row
			break
	# Under the pointer, the row's eye and lock beside its count, its name
	# giving way to them.
	var hovered: TreeItem = first_kind
	for row: TreeItem in tree.get_root().get_children():
		if row.has_meta(&"full") and row.get_text(Outliner.NAME) != str(row.get_meta(&"full")):
			hovered = row
			break
	outliner.hover(hovered)
	await _frames(3)
	var hovered_text: String = hovered.get_text(Outliner.NAME) if hovered != null else ""
	_check("%s: the row under the pointer has its eye and its lock beside its count (\"%s\")" % [theme,
		hovered_text], hovered != null and hovered.get_button_count(Outliner.TOGGLES) == 2
		and not hovered_text.ends_with("…") and not hovered_text.ends_with("..."))
	await _picture(theme, "shop_model_tab")
	outliner.hover(null)


func _steps_tab(theme: String) -> void:
	var opened_at: int = Time.get_ticks_msec()
	_left().call("choose", "Steps")
	var list: ScrollContainer = _main.find_child("StepsList", true, false) as ScrollContainer
	if not _check("%s: the Steps tab shows its list" % theme, list != null):
		return
	await _wait_rows(list)
	await _frames(10)
	var shapes: Dictionary = _in_sight(list)
	await _picture(theme, "shop_steps_tab_early")
	while Time.get_ticks_msec() - opened_at < 5000:
		await _frames(5)
	var later: Dictionary = _in_sight(list)
	print("    %s: %d rows in sight, %d drawn early, %d drawn 5 s on (%d pictures made)" % [theme,
		later["in_sight"], shapes["drawn"], later["drawn"], later["made"]])
	_check("%s: 5 s after the Steps tab opened, every row in sight has its picture (%d of %d)" % [theme,
		later["drawn"], later["in_sight"]], int(later["in_sight"]) > 0
		and int(later["drawn"]) == int(later["in_sight"]))
	await _picture(theme, "shop_steps_tab")
	# Scrolled down a screen: the rows come into sight and their pictures with them.
	list.scroll_vertical += int(list.size.y)
	var scrolled_at: int = Time.get_ticks_msec()
	await _frames(3)
	while Time.get_ticks_msec() - scrolled_at < 5000:
		await _frames(5)
		if int(_in_sight(list)["drawn"]) == int(_in_sight(list)["in_sight"]):
			break
	var down: Dictionary = _in_sight(list)
	_check("%s: scrolled a screen down, the rows that came into sight drew theirs (%d of %d in %d ms)" % [
		theme, down["drawn"], down["in_sight"], Time.get_ticks_msec() - scrolled_at],
		int(down["in_sight"]) > 0 and int(down["drawn"]) == int(down["in_sight"]))
	list.scroll_vertical = 0
	await _frames(5)


func _wait_rows(list: Node) -> void:
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 20000:
		var state: Dictionary = list.call("state")
		if int(state["rows"]) > 0 and bool(state["current"]):
			return
		await _frames(5)


## The rows wholly in sight in [param list] and how many have their picture.
func _in_sight(list: ScrollContainer) -> Dictionary:
	var pictures: Node = list.find_child("StepPictures", true, false)
	var top: float = list.scroll_vertical
	var bottom: float = top + list.size.y
	var in_sight: int = 0
	var drawn: int = 0
	for node: Node in list.find_children("step_row_*", "Button", true, false):
		var row: Control = node
		var y: float = row.get_global_rect().position.y - list.get_global_rect().position.y + top
		if y < top or y + row.size.y > bottom:
			continue
		in_sight += 1
		if pictures != null and pictures.call("picture", int(row.get("index"))) != null:
			drawn += 1
	return {"in_sight": in_sight, "drawn": drawn, "made": pictures.get("made") if pictures != null else 0}


# -- a phone ---------------------------------------------------------------------------------


## The phone's Steps page: the car's, then the shop's, pictures in sight 5 s on.
func _phone_walk() -> void:
	var phone: PhoneShell = _main.get("_phone") as PhoneShell
	if not _check("a phone's layout (PhoneShell)", phone != null):
		return
	var shape: String = "%dx%d" % [root.get_visible_rect().size.x, root.get_visible_rect().size.y]
	for model: String in [CAR, SHOP]:
		await _open(model)
		await _frames(30)
		var parts: Control = phone.get("_parts")
		parts.call("open", "full")
		await _frames(20)
		var tabs: Dictionary = parts.get("tabs")
		(tabs.get("Steps") as Button).pressed.emit()
		var opened_at: int = Time.get_ticks_msec()
		var list: ScrollContainer = phone.find_child("StepsPage", true, false) as ScrollContainer
		if not _check("%s: the phone's Steps page" % model.get_file(), list != null):
			continue
		await _wait_rows(list)
		await _picture("dark", "phone_%s_steps_early" % model.get_file().get_basename())
		while Time.get_ticks_msec() - opened_at < 5000:
			await _frames(5)
		var later: Dictionary = _in_sight(list)
		_check("%s on a phone (%s): 5 s after Steps opened, every row in sight has its picture (%d of %d)" % [
			model.get_file(), shape, later["drawn"], later["in_sight"]],
			int(later["in_sight"]) > 0 and int(later["drawn"]) == int(later["in_sight"]))
		await _picture("dark", "phone_%s_steps" % model.get_file().get_basename())
		BwTheme.set_dark(self, false)
		await _frames(20)
		await _picture("light", "phone_%s_steps" % model.get_file().get_basename())
		BwTheme.set_dark(self, true)
		await _frames(20)
		# Light or dark makes the phone's bars and sheets again (PhoneShell
		# .retheme): its tabs are new ones.
		phone = _main.get("_phone") as PhoneShell
		parts = phone.get("_parts")
		tabs = parts.get("tabs")
		var back: Variant = tabs.get("Parts")
		if is_instance_valid(back):
			(back as Button).pressed.emit()
		parts.call("close")
		await _frames(20)


# -- input, pictures, checks ---------------------------------------------------------------


func _mouse(at: Vector2, by: Vector2, mask: int) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	move.relative = by
	move.button_mask = mask
	root.push_input(move)


func _press(button: MouseButton, at: Vector2, down: bool) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = button
	press.position = at
	press.global_position = at
	press.pressed = down
	press.button_mask = MOUSE_BUTTON_MASK_RIGHT if down and button == MOUSE_BUTTON_RIGHT else 0
	root.push_input(press)


func _picture(theme: String, what: String) -> void:
	if _pictures.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	await _frames(2)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null:
		return
	var path: String = _pictures.path_join("%s_%s_%dx%d.png" % [theme, what, image.get_width(), image.get_height()])
	if image.save_png(path) == OK:
		print("    picture: %s" % path)


func _frames(count: int) -> void:
	for n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	if ok:
		_passed += 1
		print("  PASS %s" % what)
	else:
		_failed += 1
		print("  FAIL %s" % what)
	return ok


func _finish() -> void:
	print("\nbigshop_probe: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
