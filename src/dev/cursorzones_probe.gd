## Is a tool's pointer the model's alone?
##
##   xvfb-run -a --server-args="-screen 0 1400x900x24" \
##     godot --path . --resolution 1400x900 --script src/dev/cursorzones_probe.gd -- --pictures=DIR
##
## The owner, 12-07: "the cursor feature doesn't appropriately change based on
## the area it's over. Just ONE example: if the colour fill icon is selected and
## the user goes to the main menu 'File', that cursor is still being drawn."
##
## For every tool (and the view tools, and Measure): over the model the tool's
## own pointer; over every zone of the interface (the app bar and File, File's
## menu open, the tool bar, the parts panel and its search, the inspector and
## its field, the status line, the timeline, the view cube, a dialog and the
## dim beside it) the platform's own shape with no picture of the app's hung on
## it. Read three ways: the shape the window was given
## (DisplayServer.cursor_get_shape), the picture Cursors has hung on that shape,
## and the pixels the X server is drawing (tools/x_cursor.py, XFixes), matched
## against the app's pictures. A drag that starts on the model and crosses the
## interface keeps its pointer until it is let go.
##
## Needs Xvfb, as cursor_probe does: a headless display server has no cursor,
## and the probe moves the system's pointer.
##
## Leaves in --pictures=DIR (default shots/cursorzones) a picture of the window
## round the pointer, the X server's pointer drawn in, for Paint over the model,
## File, File's menu, the parts panel and the inspector, and table.txt: every
## tool by every zone.
extends SceneTree

const X_CURSOR := "res://tools/x_cursor.py"
## Nearer than this to one of the app's pictures (mean difference per pixel),
## the X server is drawing that picture.
const SAME_PICTURE := 0.05

var _failures: int = 0
var _finished: bool = false
var _main: Node
var _world: BrickWorld
var _camera: CadCamera
var _builder: Builder
var _cursors: Cursors
var _verbs: EditVerbs
var _shell: Shell
var _out: String = ""
var _pictures_dir: String = ""
var _pointer: Vector2 = Vector2.ZERO
var _virtual: bool = OS.get_environment("XAUTHORITY").contains("xvfb-run")
## A part's point on the model, and one over nothing in the model's room.
var _part_at: Vector2
var _ids: Array[int] = []
var _table: PackedStringArray = []


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_out = "res://shots/cursorzones"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	_out = ProjectSettings.globalize_path(_out)
	_pictures_dir = _out.path_join("pictures")
	DirAccess.make_dir_recursive_absolute(_pictures_dir)
	if DisplayServer.get_name() == "headless":
		_check("there is a window to read the pointer back from (run it on Xvfb)", false)
		_finish()
		return
	if not _virtual:
		print("  not on Xvfb: the pointer is left alone and the checks will fail")

	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	_world = _main.get("_world")
	_camera = _main.get("_camera")
	_builder = _main.get("_builder")
	_cursors = _main.get("_cursors")
	_verbs = _main.get("_verbs")
	_shell = _main.get("_shell")
	if _cursors == null or _verbs == null or _shell == null:
		_check("the app has its pointer, its tools and its menus", false)
		_finish()
		return
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	# The app's pictures as it hangs them, for telling the X server's pointer apart.
	for state: String in Cursors.HOTSPOTS:
		var picture: Image = _cursors.picture_of(state)
		if picture != null:
			picture.save_png(_pictures_dir.path_join(state + ".png"))

	var store: ModelStore = _main.get("_store")
	_world.clear()
	_builder.lattice.clear()
	store.scenery.clear()
	for n: int in 6:
		var at := Transform3D(Basis.IDENTITY, Vector3(n * 40.0, 24.0, 0.0))
		var brick_id: int = _world.add_brick("3001", 4, at)
		_builder.register(brick_id, "3001", at)
		_ids.append(brick_id)
	var library: PartLibrary = _main.get("_library")
	for _n: int in 2400:
		if library.mesh_for("3001") != null and library.mesh_for("3005") != null:
			break
		await process_frame
	await _frame_the_model()

	var zones: Array = await _zones()
	print("")
	print("  every tool, over the model and over the interface")
	for tool: Array in _tools():
		await _tool_by_zone(tool, zones)
	print("")
	print("  Paint, swept over every zone of the frame")
	await _sweep()
	print("")
	print("  a drag from the model across the interface")
	await _drags()
	var table_path: String = _out.path_join("table.txt")
	var file := FileAccess.open(table_path, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(_table) + "\n")
		file.close()
		print("  wrote %s" % table_path)
	_finish()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("a tool's pointer is the model's alone; the interface shows the platform's own")
	else:
		print("%d FAILURE(S)" % _failures)
	_finished = true
	quit(1 if _failures else 0)


func _finalize() -> void:
	if not _finished:
		print("  FAIL the app quit before the probe finished")


# -- the tools -------------------------------------------------------------------


## Each tool: its name, how it is put on, and the pointer it shows over a part
## ("" where the probe takes whatever Cursors chose, which it still checks is
## the one shown).
func _tools() -> Array:
	return [
		["Select", func() -> void: _verbs.set_mode("select"), "select"],
		["Place", func() -> void:
			_builder.held_part = "3005"
			_verbs.set_mode("place"), ""],
		["Move", func() -> void: _verbs.set_mode("move"), "move"],
		["Rotate", func() -> void: _verbs.set_mode("rotate"), "rotate"],
		["Hinge", func() -> void: _verbs.set_mode("hinge"), "hinge"],
		["Connect", func() -> void: _verbs.set_mode("connect"), ""],
		["Paint", func() -> void: _verbs.set_mode("paint"), "paint"],
		["Clone", func() -> void: _verbs.set_mode("clone"), "copy"],
		["Hide", func() -> void: _verbs.set_mode("hide"), "hide"],
		["Delete", func() -> void: _verbs.set_mode("delete"), "delete"],
		["Measure", func() -> void: _shell.run("measure"), ""],
		["Orbit (O)", func() -> void: _verbs.set_mode("orbit"), "orbit"],
		["Pan (H)", func() -> void: _verbs.set_mode("pan"), "hand"],
		["Zoom (Z)", func() -> void: _verbs.set_mode("zoom"), "zoom_in"],
	]


func _tool_off(name: String) -> void:
	if name == "Measure":
		_shell.run("measure")
	_verbs.set_mode("select")
	await _frames(4)


func _tool_by_zone(tool: Array, zones: Array) -> void:
	var name: String = tool[0]
	(tool[1] as Callable).call()
	await _frames(4)
	await _move_to(_part_at)
	var wanted: String = tool[2]
	var state: String = await _settled_state(wanted)
	var shape: int = DisplayServer.cursor_get_shape()
	var hung: String = _hung_on(shape)
	var seen: Dictionary = await _x_says("tool_%s_model" % _slug(name), name == "Paint")
	var row: PackedStringArray = ["%-10s model: %s" % [name, _said(state, shape, seen)]]
	if wanted.is_empty():
		_check("%s over the model: %s, shown as shape %d" % [name, state, shape],
			shape == _cursors.shape_of(state))
	else:
		_check("%s over the model: %s (got %s, shape %d)" % [name, wanted, state, shape],
			state == wanted and shape == _cursors.shape_of(wanted))
	# A picture state: that picture hung on the shape, and the X server drawing it.
	if Cursors.HOTSPOTS.has(state):
		_check("...the X server draws the %s picture (%s %.3f)" % [state, seen.get("nearest", "?"),
			float(seen.get("score", 1.0))], hung == state and _is_picture(seen, state))
	else:
		_check("...the X server draws no picture of the app's (%s)" % _x_word(seen),
			hung.is_empty() and not _is_any_picture(seen))
	for zone: Dictionary in zones:
		var opened: Variant = null
		if zone.has("open"):
			opened = await (zone["open"] as Callable).call()
		var at: Vector2 = zone["at"] if not zone.has("at_fn") else (zone["at_fn"] as Callable).call(opened)
		await _move_to(at)
		await _frames(6)
		var over_shape: int = DisplayServer.cursor_get_shape()
		var over_hung: String = _hung_on(over_shape)
		var shot: bool = name == "Paint" and bool(zone.get("shoot", false))
		var x_seen: Dictionary = await _x_says("tool_%s_%s" % [_slug(name), _slug(zone["name"])], shot)
		var ok: bool = over_hung.is_empty() and not _is_any_picture(x_seen) \
			and _platform_shape(over_shape) and _cursors.shown() == "interface"
		_check("%s over %s: the app says %s, the platform's shape %d, no picture hung (%s), the X server draws %s"
			% [name, zone["name"], _cursors.shown(), over_shape,
			over_hung if not over_hung.is_empty() else "none", _x_word(x_seen)], ok)
		row.append("%s: %s" % [zone["name"], _said("", over_shape, x_seen)])
		if zone.has("close"):
			await (zone["close"] as Callable).call(opened)
	_table.append("  ".join(row))
	# And back over the model: the tool's pointer again.
	await _move_to(_part_at)
	var back: String = await _settled_state(wanted)
	if not wanted.is_empty():
		_check("%s back over the model: %s (got %s)" % [name, wanted, back], back == wanted
			and DisplayServer.cursor_get_shape() == _cursors.shape_of(wanted))
	await _tool_off(name)


# -- the zones -------------------------------------------------------------------


## The interface's zones as points to stand the pointer on, each found where
## nothing but that zone is under it.
func _zones() -> Array:
	var zones: Array = []
	var frame: Node = _main.get("_frame")
	var file_menu: MenuButton = _shell.menu("File")
	_check("there is a File menu", file_menu != null and file_menu.is_visible_in_tree())
	if file_menu != null:
		zones.append({"name": "File", "at": _centre(file_menu), "shoot": true})
		zones.append({"name": "File's menu, open", "shoot": true,
			"open": func() -> PopupMenu:
				file_menu.show_popup()
				await _frames(6)
				return file_menu.get_popup(),
			# Its second row, below File: the menu opens at File's foot.
			"at_fn": func(_popup: PopupMenu) -> Vector2:
				var under: Rect2 = file_menu.get_global_rect()
				return Vector2(under.position.x + 60.0, under.end.y + 46.0),
			"close": func(_popup: PopupMenu) -> void:
				await _close_menus()})
	var bar: Control = _main.get("_bar")
	var bar_spot: Vector2 = await _background_of(bar)
	if bar_spot.x < INF:
		zones.append({"name": "the app bar", "at": bar_spot})
	if frame != null:
		for part: Array in [["tool_bar", "the tool bar"], ["left", "the parts panel"],
				["inspector", "the inspector"]]:
			var zone: Control = frame.get(part[0])
			if zone == null or not zone.is_visible_in_tree():
				_check("%s is shown" % part[1], false)
				continue
			var spot: Vector2 = await _background_of(zone)
			_check("%s has a spot of its own background" % part[1], spot.x < INF)
			if spot.x < INF:
				zones.append({"name": part[1], "at": spot, "shoot": part[0] == "left"})
		var left: Control = frame.get("left")
		var search: Control = _first_kind(left, ["LineEdit"]) if left != null else null
		_check("the parts panel has a search to type in", search != null)
		if search != null:
			zones.append({"name": "the parts search", "at": _centre(search)})
	# A part selected, so the inspector has its fields.
	_builder.select_brick(_ids[0], false)
	await _frames(10)
	var inspector: Control = frame.get("inspector") if frame != null else null
	var field: Control = _first_kind(inspector, ["LineEdit", "SpinBox", "Range"]) \
		if inspector != null else null
	_check("the inspector has a field for the part selected", field != null)
	if field != null:
		zones.append({"name": "the inspector's field (%s)" % field.get_class(), "at": _centre(field),
			"shoot": true})
	var status: Control = _shell.get("status")
	if status != null and status.is_visible_in_tree():
		zones.append({"name": "the status line", "at": _centre(status)})
	var steps: Control = _main.get("_steps")
	if steps != null and steps.is_visible_in_tree():
		var spot: Vector2 = await _background_of(steps)
		if spot.x < INF:
			zones.append({"name": "the timeline", "at": spot})
	var cube: Control = _main.get("_gizmo")
	if cube != null and cube.is_visible_in_tree():
		zones.append({"name": "the view cube", "at": _centre(cube)})
	zones.append({"name": "a dialog", "shoot": true,
		"open": func() -> BwDialog:
			var dialog: BwDialog = BwDialog.create(_main, "A question",
				"Words in a dialog over the model.", "OK", "Cancel")
			dialog.ask()
			await _frames(30)
			return dialog,
		"at_fn": func(dialog: BwDialog) -> Vector2:
			var words: Control = _first_kind(dialog.body(), ["Label", "RichTextLabel"])
			return _centre(words) if words != null else _centre(dialog.body()),
		"close": func(dialog: BwDialog) -> void:
			dialog.close(BwDialog.Result.DISMISSED)
			await _frames(30)})
	zones.append({"name": "the dim beside a dialog",
		"open": func() -> BwDialog:
			var dialog: BwDialog = BwDialog.create(_main, "A question",
				"Words in a dialog over the model.", "OK", "Cancel")
			dialog.ask()
			await _frames(30)
			return dialog,
		"at_fn": func(_dialog: BwDialog) -> Vector2: return _part_at,
		"close": func(dialog: BwDialog) -> void:
			dialog.close(BwDialog.Result.DISMISSED)
			await _frames(30)})
	_builder.clear_selection()
	await _frames(4)
	var names: PackedStringArray = []
	for zone: Dictionary in zones:
		names.append(zone["name"])
	print("  zones: %s" % ", ".join(names))
	return zones


## A point over [param zone] where the window finds the zone itself or a
## plain container in it under the pointer: not a button, a field or a list.
func _background_of(zone: Control) -> Vector2:
	if zone == null or not zone.is_visible_in_tree():
		return Vector2.INF
	var rect: Rect2 = zone.get_global_rect()
	for fy: float in [0.5, 0.25, 0.75, 0.9, 0.1]:
		for i: int in 24:
			var fx: float = 0.98 - i * 0.04
			var at: Vector2 = rect.position + rect.size * Vector2(fx, fy)
			await _move_to(at)
			var over: Control = root.gui_get_hovered_control()
			if over != null and (over == zone or zone.is_ancestor_of(over)) \
					and _plain(over):
				return at
	return Vector2.INF


func _plain(control: Control) -> bool:
	for kind: String in ["BaseButton", "LineEdit", "TextEdit", "Range", "ItemList", "Tree",
			"TabBar", "RichTextLabel", "SplitContainer"]:
		if control.is_class(kind):
			return false
	return control.mouse_default_cursor_shape == Control.CURSOR_ARROW


func _first_kind(from: Node, kinds: Array) -> Control:
	if from == null:
		return null
	for kind: String in kinds:
		var found: Control = _find_kind(from, kind)
		if found != null:
			return found
	return null


func _find_kind(from: Node, kind: String) -> Control:
	if from is Control and from.is_class(kind) and (from as Control).is_visible_in_tree() \
			and (from as Control).get_global_rect().size.x > 8.0:
		return from
	for child: Node in from.get_children():
		var found: Control = _find_kind(child, kind)
		if found != null:
			return found
	return null


# -- the sweep -------------------------------------------------------------------


## Paint on, the pointer stood on every part of the window but the model, not
## only where a control catches it: a spot no control covers (a margin between
## zones, a menu's padding) shows the window's default, which over the model is
## the tool's. A grid over the whole window, the borders between the zones a
## pixel at a time, and File's menu open, its padding a pixel at a time.
func _sweep() -> void:
	var model: Rect2 = _viewport_zone()
	var room: Rect2 = root.get_visible_rect()
	_verbs.set_mode("paint")
	await _frames(4)
	await _move_to(_part_at)
	await _settled_state("paint")
	var grid: Array[Vector2] = []
	var y: float = 6.0
	while y < room.size.y:
		var x: float = 6.0
		while x < room.size.x:
			grid.append(Vector2(x, y))
			x += 16.0
		y += 16.0
	await _sweep_spots("the window but the model, every 16 units", grid, model, null)
	# Across each edge of the model's room, a pixel at a time, at ten places
	# along it: the borders and gaps between the zones.
	var edges: Array[Vector2] = []
	for n: int in 10:
		var f: float = (n + 0.5) / 10.0
		for d: int in range(-10, 11):
			edges.append(Vector2(model.position.x + d, model.position.y + model.size.y * f))
			edges.append(Vector2(model.end.x + d, model.position.y + model.size.y * f))
			edges.append(Vector2(model.position.x + model.size.x * f, model.position.y + d))
			edges.append(Vector2(model.position.x + model.size.x * f, model.end.y + d))
	await _sweep_spots("the zones' borders round the model, a unit at a time", edges, model, null)
	# File's menu open: from File's foot down and across the menu's size and a
	# little past it, its edges a unit at a time. Not over the bar, where with a
	# menu open the pointer opens the next menu instead.
	var file_menu: MenuButton = _shell.menu("File")
	if file_menu != null:
		await _move_to(_centre(file_menu))
		file_menu.show_popup()
		await _frames(6)
		var popup: PopupMenu = file_menu.get_popup()
		var under: Rect2 = file_menu.get_global_rect()
		# The owner's own case, pictured at one spot before and after: File's
		# menu open, the pointer where it meets File's foot, at the menu's
		# top edge (on pre261 the bucket, 2547 of the 4487 spots below).
		await _move_to(Vector2(under.position.x + 4.5, under.end.y + 1.5))
		await _frames(6)
		var at_file: Dictionary = await _x_says("paint_file_menu_open_at_file", true)
		_check("Paint, File's menu open, the pointer at File's foot: the X server draws %s" % _x_word(at_file),
			not _is_any_picture(at_file))
		var rect := Rect2(Vector2(under.position.x - 8.0, under.end.y + 1.0),
			Vector2(popup.size) / root.get_final_transform().get_scale() + Vector2(16.0, 8.0))
		var inside: Array[Vector2] = []
		var py: float = rect.position.y
		while py < rect.end.y:
			var px: float = rect.position.x
			var band: bool = py - rect.position.y < 16.0 or rect.end.y - py < 16.0
			while px < rect.end.x:
				var edge: bool = band or px - rect.position.x < 16.0 or rect.end.x - px < 16.0
				inside.append(Vector2(px + 0.5, py + 0.5))
				px += 2.0 if edge else 16.0
			py += 2.0 if band else 8.0
		await _sweep_spots("File's menu open, its edges a unit at a time", inside, Rect2(), popup)
		await _close_menus()
	_verbs.set_mode("select")
	await _frames(4)


## Every menu or popup still open put away: a pointer over the bar with one
## open opens the next.
func _close_menus() -> void:
	for window: Window in root.get_embedded_subwindows():
		if window.visible and window is Popup:
			window.hide()
	await _frames(6)


## The model's zone of the frame (docs/STUDIO_LAYOUT.md): below the tool bar,
## above the status line, between the left panel and the inspector.
func _viewport_zone() -> Rect2:
	var frame: Node = _main.get("_frame")
	var room: Rect2 = root.get_visible_rect()
	var left: float = 0.0
	var right: float = room.size.x
	var top: float = 0.0
	var foot: float = room.size.y
	if frame != null:
		var tools: Control = frame.get("tool_bar")
		var panel: Control = frame.get("left")
		var inspector: Control = frame.get("inspector")
		if tools != null and tools.is_visible_in_tree():
			top = tools.get_global_rect().end.y
		if panel != null and panel.is_visible_in_tree():
			left = panel.get_global_rect().end.x
		if inspector != null and inspector.is_visible_in_tree():
			right = inspector.get_global_rect().position.x
	var status: Control = _shell.get("status")
	if status != null and status.is_visible_in_tree():
		foot = status.get_global_rect().position.y
	return Rect2(left, top, right - left, foot - top)


## Stand the pointer on each spot outside [param model] and count where the
## window shows a picture of the app's, and where the app does not say
## "interface"; each such spot named with what the window found there.
func _sweep_spots(what: String, spots: Array[Vector2], model: Rect2, popup: Window) -> void:
	var pictured: Array = []
	var unsaid: int = 0
	var stood: int = 0
	for at: Vector2 in spots:
		# The zone's own edge rows count as the model: the status line's face
		# starts a unit or two below its box, and the view shows through there
		# (870 and 871 at 1400 x 900).
		if model.has_area() and model.grow(2.0).has_point(at):
			continue
		await _move_to(at)
		stood += 1
		var hung: String = _hung_on(DisplayServer.cursor_get_shape())
		var viewport: Viewport = popup if popup != null else root
		var over: Control = viewport.gui_get_hovered_control()
		if not hung.is_empty():
			pictured.append("%s %s over %s" % [at.round(), hung, over.get_class() if over != null else "nothing"])
			if pictured.size() == 1:
				await _x_says("sweep_%s" % _slug(what.get_slice(",", 0)), true)
		if _cursors.shown() != "interface":
			unsaid += 1
	_check("Paint over %s, %d spots: a picture of the app's at %d%s; the app not saying interface at %d"
		% [what, stood, pictured.size(), "" if pictured.is_empty() else " (%s)"
		% ", ".join(pictured.slice(0, 8)), unsaid], pictured.is_empty() and unsaid == 0 and stood > 0)


# -- drags -----------------------------------------------------------------------


## A turn of the view begun on the model and carried over the parts panel and
## File: the grabbing hand all the way, until it is let go; then the panel's own.
func _drags() -> void:
	var frame: Node = _main.get("_frame")
	var left: Control = frame.get("left") if frame != null else null
	var file_menu: MenuButton = _shell.menu("File")
	if left == null or file_menu == null:
		_check("there are a panel and a menu to drag across", false)
		return
	_verbs.set_mode("paint")
	await _frames(4)
	await _move_to(_part_at)
	_press(MOUSE_BUTTON_RIGHT, _part_at, true)
	await _frames(2)
	for n: int in range(1, 5):
		await _move_to(_part_at + Vector2(n * 12.0, 0.0), MOUSE_BUTTON_MASK_RIGHT)
	var panel_at: Vector2 = await _background_of_held(left)
	for spot: Array in [["the parts panel", panel_at], ["File", _centre(file_menu)]]:
		await _move_to(spot[1], MOUSE_BUTTON_MASK_RIGHT)
		await _frames(6)
		var shape: int = DisplayServer.cursor_get_shape()
		var seen: Dictionary = await _x_says("drag_over_%s" % _slug(spot[0]), true)
		_check("a turn carried over %s keeps the grabbing hand: %s, shape %d, the X server draws %s"
			% [spot[0], _cursors.shown(), shape, _x_word(seen)],
			_cursors.shown() == "grabbing" and shape == _cursors.shape_of("grabbing")
			and _is_picture(seen, "grabbing"))
	_press(MOUSE_BUTTON_RIGHT, _centre(file_menu), false)
	await _frames(8)
	var after: int = DisplayServer.cursor_get_shape()
	var after_seen: Dictionary = await _x_says("drag_let_go_over_file", true)
	_check("...let go over File: the platform's shape %d (no picture: %s)" % [after, _x_word(after_seen)],
		_platform_shape(after) and _hung_on(after).is_empty() and not _is_any_picture(after_seen))
	await _move_to(_part_at)
	var back: String = await _settled_state("paint")
	_check("...and back over the model, Paint's bucket (got %s)" % back, back == "paint")
	_verbs.set_mode("select")
	await _frames(4)


## The panel's spot found with the button held: the pointer moved only by events
## would end the drag otherwise. Its rect's middle at the right edge.
func _background_of_held(zone: Control) -> Vector2:
	var rect: Rect2 = zone.get_global_rect()
	return rect.position + rect.size * Vector2(0.5, 0.97)


# -- reading the pointer ---------------------------------------------------------


## Wait for the app's state to settle (on [param wanted] if given) and say it.
func _settled_state(wanted: String) -> String:
	var until: int = Time.get_ticks_msec() + 3000
	var last: String = _cursors.shown()
	var same: int = 0
	while Time.get_ticks_msec() < until:
		await process_frame
		var now: String = _cursors.shown()
		if not wanted.is_empty() and now == wanted \
				and DisplayServer.cursor_get_shape() == _cursors.shape_of(wanted):
			return now
		same = same + 1 if now == last else 0
		last = now
		if wanted.is_empty() and same > 10:
			return now
	return _cursors.shown()


## The state whose picture the app has hung on [param shape] now, "" for none.
func _hung_on(shape: int) -> String:
	var hung: Dictionary = _cursors.get("_hung")
	return str(hung.get(shape, ""))


## A shape a platform draws: anything but the shapes the app hangs pictures on.
func _platform_shape(shape: int) -> bool:
	return not Cursors.SLOTS.has(shape) or _hung_on(shape).is_empty()


## What the X server is drawing, and, with [param shoot], the window round it.
func _x_says(name: String, shoot: bool = false) -> Dictionary:
	if not _virtual:
		return {}
	var json: String = _out.path_join("x_%s.json" % name)
	var args: PackedStringArray = [ProjectSettings.globalize_path(X_CURSOR), json,
		"--pictures=" + _pictures_dir]
	if shoot:
		var shot: String = _out.path_join("window.png")
		for _n: int in 3:
			await process_frame
			RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(shot)
		var at: Vector2i = DisplayServer.window_get_position()
		args.append("--shot=" + shot)
		args.append("--window=%d,%d" % [at.x, at.y])
		args.append("--crop=" + _out.path_join("%s.png" % name))
	OS.execute("python3", args)
	var text: String = FileAccess.get_file_as_string(json)
	var parsed: Variant = JSON.parse_string(text)
	if shoot:
		print("  wrote %s" % _out.path_join("%s.png" % name))
	return parsed if parsed is Dictionary else {}


func _is_picture(seen: Dictionary, state: String) -> bool:
	if seen.is_empty():
		return not _virtual
	return str(seen.get("nearest", "")) == state and float(seen.get("score", 1.0)) < SAME_PICTURE


func _is_any_picture(seen: Dictionary) -> bool:
	return not seen.is_empty() and float(seen.get("score", 1.0)) < SAME_PICTURE


func _x_word(seen: Dictionary) -> String:
	if seen.is_empty():
		return "(not read)"
	if _is_any_picture(seen):
		return "the app's %s picture" % seen.get("nearest", "?")
	var called: String = str(seen.get("name", ""))
	return "the platform's %s (%dx%d)" % [called if not called.is_empty() else "pointer",
		int(seen.get("width", 0)), int(seen.get("height", 0))]


func _said(state: String, shape: int, seen: Dictionary) -> String:
	var hung: String = _hung_on(shape)
	return "%s%d%s/%s" % ["" if state.is_empty() else state + " ", shape,
		"" if hung.is_empty() else "[" + hung + "]", _x_word(seen)]


func _slug(words: String) -> String:
	var out: String = ""
	for c: String in words.to_lower():
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	return out.trim_suffix("_").trim_prefix("_")


# -- moving ----------------------------------------------------------------------


func _frame_the_model() -> void:
	_camera.frame(_world.model_bounds())
	for _n: int in 60:
		_camera._apply(0.5)
		await process_frame
	var middle: Vector2 = ((_main.call("model_cover") as Dictionary)["view"] as Rect2).get_center()
	_part_at = middle
	await _move_to(middle)
	# A part under it, as Select says: its pointing hand over a part.
	_verbs.set_mode("select")
	_check("a part is under the middle of the view", await _settled_state("select") == "select")


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(how_many: int) -> void:
	for _n: int in how_many:
		await process_frame


func _press(which: int, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = down
	event.position = _as_event(at)
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT if down and which == MOUSE_BUTTON_RIGHT else 0
	_pointer = event.position
	Input.parse_input_event(event)


## The pointer moved, as an event and for real (see cursor_probe._move_to).
func _move_to(at: Vector2, mask: int = 0) -> void:
	if _virtual:
		Input.warp_mouse(_as_event(at))
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	event.relative = event.position - _pointer
	event.velocity = event.relative * 60.0
	_pointer = event.position
	event.button_mask = mask
	Input.parse_input_event(event)
	await _frames(2)


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	if rect.x <= 0.0 or rect.y <= 0.0:
		return at
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _centre(control: Control) -> Vector2:
	return control.get_global_rect().get_center()
