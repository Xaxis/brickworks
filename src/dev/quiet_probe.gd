## APP_UX4 unit 9, quiet: what stood in a person's way goes, as a person
## meets it, every act a click or a key sent to the window.
##
##   godot --path . --resolution 1280x720 --script src/dev/quiet_probe.gd
##   PROBE_SIZE=1400x900 tools/probe.sh quiet_probe
##
## The bar (docs/APP_UX4.md, the units, row 9):
## 1. (The first build's offer that went by itself is gone: a first visit is
##    welcomed by one dialog, FirstWelcome, which first_build_probe checks;
##    firstbuild4.)
## 2. The render queue is Render's Queue tab (uxaudit5 #2): File › Render
##    queue… opens Render on it, its list and acts inside Render and nothing
##    of it laid over the model, and Escape puts Render away with it. Up to
##    uxfixH it was a card over the model's corner that every panel and
##    dialog opened after it had to be drawn over (APP_UX4, quiet).
## 3. At 1280 x 720 with the assistant open (and, as the walk had it, a
##    tool's panel beside the model: Stress), View › Split is offered and
##    shows two views of 320 points or more; the assistant folds to its tab
##    while the split is on, as the menu's tooltip says, and opens again
##    when it is off.
##
## The data folder is the run's own (probe.sh gives one): a first visit is
## one with nothing kept. Pictures go to shots/quiet/<width>x<height>/.
extends SceneTree

const SHOTS := "res://shots/quiet/"
## The views Split shows, each at least, in points (the bar's).
const LEAST_POINTS := 320.0

var _failures: int = 0
var _main: Node
var _shell: Shell
var _world: BrickWorld
var _builder: Builder
var _camera: CadCamera
var _store: ModelStore
var _bin: PartsBin
var _first: FirstBuild
var _out: String = ""
## Where the pointer is, in the window's pixels, for each move's relative.
var _pointer: Vector2 = Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	var first_empty: bool = false
	var own_folder: bool = _own_data_folder()
	ShellPrefs.kept_by_a_check = own_folder
	if DisplayServer.get_name() == "headless":
		print("  quiet probe: needs a window")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var size: Vector2i = DisplayServer.window_get_size()
	_out = "%s%dx%d/" % [SHOTS, size.x, size.y]
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 600:
		await process_frame
		_world = _main.get("_world")
		if _world != null and _main.get("_shell") != null \
				and (first_empty or _world.brick_count() > 1):
			break
	if _world == null or _main.get("_shell") == null:
		print("  quiet probe: SKIPPED — the window did not come up")
		quit(3)
		return
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_shell = _main.get("_shell")
	_builder = _main.get("_builder")
	_camera = _main.get("_camera")
	_store = _main.get("_store")
	_bin = _main.get("_bin")
	_first = _shell.first_build
	var library: PartLibrary = _main.get("_library")
	for _n: int in 600:
		if library.search_ready():
			break
		await process_frame
	if true:
		print("  a %d x %d window, %s units across" % [size.x, size.y,
			root.get_visible_rect().size.x])
		if not own_folder:
			_check("a data folder of this run's own, for a first visit (run by tools/probe.sh)", false)
		await _split_with_the_assistant()
		await _queue_escape()
	print("")
	if _failures == 0:
		print("quiet probe: all checks passed")
	else:
		print("quiet probe: %d check(s) FAILED" % _failures)
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


# -- 2. the render queue is Render's Queue tab ---------------------------------------

## The queue (RenderQueue), found by its group: it keeps the queue and draws
## on, and its list is Render's Queue tab (uxaudit5 #2). It was a card over
## the model's corner, which every panel and dialog had to be drawn over.
func _queue() -> RenderQueue:
	return root.get_tree().get_first_node_in_group("render_queue") as RenderQueue


## Its list in sight: Render up on its Queue tab.
func _queue_open() -> bool:
	var queue: RenderQueue = _queue()
	return queue != null and queue.panel_column().is_visible_in_tree()


## Opened from File as a person opens it: the menu, then its row.
func _open_queue() -> void:
	if not _queue_open():
		await _from_menu("Tools", "render_queue")
		await _frames(20)


func _queue_escape() -> void:
	print("\n  2. the render queue, in Render")
	await _open_listed("car")
	await _settle()
	await _open_queue()
	var render: Control = _main.get("_render_made")
	var queue: RenderQueue = _queue()
	_check("Tools, Render queue… opens Render on its Queue tab",
		render != null and render.is_visible_in_tree() and bool(render.get("_queue_shown")))
	_check("...its list and acts inside Render, nothing of it laid over the model",
		queue != null and render != null and render.is_ancestor_of(queue.panel_column())
		and queue.panel_column().is_visible_in_tree() and not queue.visible)
	await _shot("2_queue")
	await _key(KEY_ESCAPE)
	_check("Escape puts Render away, its queue with it", not _queue_open()
		and (render == null or not render.is_visible_in_tree()))


# -- 3. Split at a laptop's size with the assistant open -----------------------------

func _split_with_the_assistant() -> void:
	print("\n  3. View, Split with the assistant open")
	# The car: Stress shows nothing on an empty baseplate.
	await _open_listed("car")
	await _settle()
	var split: SplitView = _main.get("_split")
	var chat: SideDock = _main.get("_chat_dock")
	# Settings' switch, and its column open as its tab opens it.
	_main.call("set_assistant", true)
	await _settle()
	if not chat.is_open():
		await _click(chat.rail().get_global_rect().get_center())
		await _settle()
	_check("the assistant is open down the right (%.0f units)" % chat.size.x, chat.is_open())
	# As the walk had it: a tool's panel beside the model too.
	await _stress(true)
	await _split_on_and_off(split, chat, "with Stress's panel beside the model")
	await _stress(false)
	await _split_on_and_off(split, chat, "alone")
	var popup: PopupMenu = _shell.menu("View").get_popup()
	var tip: String = popup.get_item_tooltip(popup.get_item_index(_shell.menu_id("split_view")))
	_check("View › Split's tooltip says the one choice: \"%s\"" % tip,
		tip.contains("the right-hand column folds to its tab"))


## View, Stress on or off, its panel with it.
func _stress(on: bool) -> void:
	if _shell.stress.panel.is_visible_in_tree() != on:
		_shell.run("stress")
		await _settle()
	var column: Control = _main.get("_tool_column")
	_check("Stress %s, the tools' column %s" % ["on" if on else "off",
		"shown" if column.visible else "away"], _shell.stress.panel.is_visible_in_tree() == on
		and column.visible == on)


func _split_on_and_off(split: SplitView, chat: SideDock, how: String) -> void:
	var across: float = root.get_visible_rect().size.x
	var points: float = Room.across() / maxf(across, 1.0)
	print("    %s: the model's column %.0f units, two views need %.0f" % [how, split.room(),
		split.least()])
	_check("View › Split offered %s (%s)" % [how, _shell.why_not("split_view")],
		_shell.can("split_view"))
	await _key(KEY_F8)
	await _settle()
	var main_view: float = split.beside_of.size.x * points
	var second: float = split.size.x * points
	_check("F8 shows two views of %.0f and %.0f points, each %.0f or more" % [main_view, second,
		LEAST_POINTS], split.is_showing() and main_view >= LEAST_POINTS
		and second >= LEAST_POINTS)
	await _shot("3_split_%s" % how.split(" ")[0].replace("'", ""))
	var folded: bool = not chat.is_open()
	print("    the assistant %s while it is on" % ("folded to its tab" if folded else "stays open"))
	_check("...the assistant's tab still there to open it (%s)" % chat.rail().is_visible_in_tree(),
		chat.visible and chat.rail().is_visible_in_tree())
	await _key(KEY_F8)
	await _settle()
	_check("F8 again: one view, the assistant open again as it was",
		not split.is_showing() and chat.is_open())


# -- the model, the menus, and acts -----------------------------------------------------

func _parts() -> int:
	return _model_bricks().size()


## The middle of the top of the model's highest part.
func _top_of_model() -> Vector3:
	var library: PartLibrary = _main.get("_library")
	var best: AABB = AABB()
	var high: float = -INF
	for brick: BrickWorld.Brick in _model_bricks():
		var mesh: Lbm.PartMesh = library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		var box: AABB = brick.transform * mesh.bounds
		if box.end.y > high:
			high = box.end.y
			best = box
	return Vector3(best.get_center().x, best.end.y, best.get_center().z)


func _model_bricks() -> Array:
	return _world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(brick.id))


## File, Open… and the row naming [param named]: a model saved here, or an
## example by its file's name.
func _open_listed(named: String) -> void:
	await _from_menu("File", "open")
	var saves: PopupMenu = (_main.get("_bar") as ModelBar).get("_saves")
	var entries: Array = (_main.get("_bar") as ModelBar).get("_entries")
	var id: int = -1
	for n: int in entries.size():
		var entry: ModelStore.Entry = entries[n]
		if entry.name == named or entry.path.get_file().get_basename() == named:
			id = n
			break
	_check("File, Open lists %s" % named, saves.visible and id >= 0)
	if id < 0:
		saves.hide()
		return
	saves.id_pressed.emit(id)
	saves.hide()
	for _n: int in 600:
		await process_frame
		if not _store.laying and _parts() > 0:
			break
	await _settle()


## A tile of the bin's in sight: a 2 x 4 brick if there is one.
func _any_tile() -> Vector2:
	var scroll: Control = _bin.controls_by_name()["parts list"]
	var first: Button = null
	for tile: Node in _bin.find_children("*", "Button", true, false):
		var button := tile as Button
		if str(button.get_meta("part", "")).is_empty() or not button.is_visible_in_tree() \
				or not scroll.get_global_rect().encloses(button.get_global_rect()):
			continue
		if str(button.get_meta("part")) == "3001":
			return button.get_global_rect().get_center()
		if first == null:
			first = button
	_check("the bin shows a part", first != null)
	return first.get_global_rect().get_center() if first != null else Vector2.ZERO


func _as_event(at: Vector2) -> Vector2:
	return at * (Vector2(DisplayServer.window_get_size()) / root.get_visible_rect().size)


func _move(at: Vector2, mask: int = 0) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _as_event(at)
	motion.global_position = motion.position
	motion.relative = motion.position - _pointer
	_pointer = motion.position
	motion.button_mask = mask
	Input.parse_input_event(motion)
	await _frames(3)


func _press(button: MouseButton, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = _as_event(at)
	event.global_position = event.position
	Input.parse_input_event(event)


func _click(at: Vector2) -> void:
	await _move(at)
	_press(MOUSE_BUTTON_LEFT, at, true)
	await _frames(2)
	_press(MOUSE_BUTTON_LEFT, at, false)
	await _frames(8)


func _key(code: Key) -> void:
	var down: InputEventKey = Keymap.press_of(code)
	Input.parse_input_event(down)
	await process_frame
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(10)


## A command from a menu on the bar, opened with a click and its row chosen.
func _from_menu(title: String, command: String) -> void:
	var menu: MenuButton = _shell.menu(title)
	await _click(menu.get_global_rect().get_center())
	var popup: PopupMenu = menu.get_popup()
	var at: int = _shell.menu_id(command)
	if not (popup.visible and popup.get_item_index(at) >= 0):
		_check("%s opens, with %s in it" % [title, command], false)
	popup.id_pressed.emit(at)
	popup.hide()
	await _frames(10)


func _settle() -> void:
	await create_timer(0.6).timeout
	await _frames(6)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out + name + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)
	print("    picture: %s%s.png" % [_out.trim_prefix("res://"), name])
