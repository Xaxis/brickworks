## Can every command in File › Open be reached with forty models saved?
##
##   godot --path . --resolution 390x844 --script src/dev/open_menu_reach_probe.gd -- --phone
##   PROBE_SIZE=768x1024 tools/probe.sh open_menu_reach_probe --tablet
##   PROBE_SIZE=1280x800 tools/probe.sh open_menu_reach_probe      the desktop's
##   ... -- --pictures=DIR    a picture of the dialog as it opens, into DIR
##
## fling272b (2026-10-26): with more than a dozen saves, Open's menu grew
## its list until "Rename or delete saved models…", after the saves, was
## below the window's foot as the menu opened: out of sight until the menu
## was scrolled, and on a phone no tap found it, so a person with many
## saves could rename or delete none of them.
##
## Since uxaudit3 #5 (2026-12-08) Open is a dialog of model cards
## (OpenDialog), not a menu beside the pointer: here forty models are saved
## and Open is opened with the pointer high, in the middle and low in the
## window. The dialog is in the same place each time, inside the window; its
## three commands are in the window as it opens; it has a card for each save
## and each example, the last one reached by scrolling it; Rename or delete
## opens Saved models; a card opens its model; and one Escape puts it away.
## --tablet and --phone lay the window out for a finger, as a touch screen
## in a browser does, a phone's at a browser's scale.
extends SceneTree

const SAVES := 40

var _failures: int = 0
var _main: Node
var _pictures: String = ""
## Where the dialog was the first time it opened, to hold the others to.
var _first_place: Rect2 = Rect2()


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--phone") or args.has("--tablet"):
		Phone._on = 1
		Phone._wide = args.has("--tablet")
	for arg: String in args:
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
			DirAccess.make_dir_recursive_absolute(_pictures)
	_save_many()
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	# A phone draws at a browser's scale (Main.screen_factor, web), where
	# a desktop's window draws its layout half as big, which no phone does:
	# held there by the phone's layout (PhoneShell.holds_scale). Stopping that
	# layout's _process held it only until the next wake: since idlesleep a
	# line said sets it going again, and its look put the desktop's scale
	# back mid-run (phonedrag, twist_probe's points then on the foot row).
	if Phone.on() and not Phone.wide() and not OS.has_feature("web"):
		(_main.get("_phone") as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
	await _frames(20)
	var room: Rect2 = root.get_visible_rect()
	print("\n  the window: %d x %d (%s)" % [roundi(room.size.x), roundi(room.size.y),
		"a tablet's layout" if Phone.wide() else "a phone's layout" if Phone.on() else "the desktop's"])
	var shell: Shell = _main.get("_shell")
	var at: int = 0
	for high: float in [0.08, 0.5, 0.92]:
		await _open_dialog(shell, Vector2(room.size.x * 0.3, room.size.y * high), at)
		at += 1
	await _open_a_card(shell)
	print("")
	if _failures == 0:
		print("every command in File › Open is reached with %d models saved" % SAVES)
	else:
		print("%d FAILURE(S)" % _failures)
	quit(1 if _failures else 0)


## Forty saves, in this run's own data folder.
## Forty saves of the house, each as the app writes a save: its name in its
## first line (ModelStore.retitled, as Save, Save as and Rename write it). A
## copy still saying "0 House" under another file name is a file renamed
## outside the app, which opens under the name in it ("House"), not its card's.
func _save_many() -> void:
	DirAccess.make_dir_recursive_absolute(ModelStore.SAVE_DIR)
	var text: String = FileAccess.get_file_as_string("res://models/house.ldr")
	for n: int in SAVES:
		var name: String = "Saved model %02d" % (n + 1)
		var file := FileAccess.open(ModelStore.saved_path(name), FileAccess.WRITE)
		file.store_string(ModelStore.retitled(text, name))
		file.close()


func _open_dialog(shell: Shell, pointer: Vector2, at: int) -> void:
	root.warp_mouse(pointer)
	await _frames(3)
	shell.run("open")
	await _frames(12)
	var dialog: Control = _main.get("_open_dialog")
	print("\n  File › Open, the pointer at %d, %d" % [roundi(pointer.x), roundi(pointer.y)])
	if not _check("the dialog of cards is open", dialog != null and dialog.is_visible_in_tree()):
		return
	var held: BwPanel = BwPanel.of(dialog)
	var face: Control = held.dialog.get("_panel")
	var whole: Rect2 = face.get_global_rect()
	var room: Rect2 = root.get_visible_rect().grow(1.0)
	_check("the dialog is inside the window (%s in %s)" % [_say(whole), _say(root.get_visible_rect())],
		room.encloses(whole))
	if at == 0:
		_first_place = whole
		if not _pictures.is_empty():
			await _frames(30)
			root.get_texture().get_image().save_png(_pictures.path_join("open_dialog.png"))
	else:
		_check("...in the same place as the first time, wherever the pointer is (%s, %s)" % [
			_say(whole), _say(_first_place)], whole.is_equal_approx(_first_place))
	var named: Dictionary = dialog.call("controls_by_name")
	for key: String in ["open_from_file", "open_from_library", "open_manage", "open_done"]:
		var control: Control = named.get(key)
		var shown: Rect2 = control.get_global_rect() if control != null else Rect2()
		_check("\"%s\" is in the window as it opens (%s)" % [key, _say(shown)],
			control != null and shown.size.y > 0.0 and room.encloses(shown))
	var state: Dictionary = dialog.call("page_state")
	var examples: int = (_main.get("_store") as ModelStore).list_examples().size()
	_check("a card for each of the %d saves and %d examples (%d)" % [SAVES, examples, int(state["cards"])],
		int(state["cards"]) == SAVES + examples)
	# The last card reached by scrolling, inside the window once it is.
	var last: Control = named.get("open_example_%d" % (examples - 1))
	var scroll: ScrollContainer = dialog.find_child("open_scroll", true, false)
	if last != null and scroll != null:
		scroll.ensure_control_visible(last)
		await _frames(4)
		var seen: Rect2 = last.get_global_rect().intersection(scroll.get_global_rect())
		_check("the last card is reached by scrolling, in the window (%s)" % _say(seen),
			seen.size.y >= last.size.y - 1.0 and room.encloses(seen))
	if at == 1:
		# Rename or delete: Saved models.
		(named["open_manage"] as Button).pressed.emit()
		await _frames(10)
		var saved: Node = _main.get("_saved_models_made")
		var up: bool = saved != null and bool(saved.call("is_open"))
		_check("Rename or delete opens Saved models, and Open goes first", up
			and not dialog.is_visible_in_tree())
		if up and BwDialog.newest() != null:
			BwDialog.newest().close(BwDialog.Result.DISMISSED)
			await _frames(10)
		return
	# One Escape puts it away.
	await _key(KEY_ESCAPE)
	await _frames(4)
	_check("one Escape puts it away", not dialog.is_visible_in_tree())
	await _frames(5)


## A card pressed opens its model.
func _open_a_card(shell: Shell) -> void:
	shell.run("open")
	await _frames(12)
	var dialog: Control = _main.get("_open_dialog")
	var named: Dictionary = dialog.call("controls_by_name")
	var card: Button = named.get("open_saved_0")
	if not _check("\n  the first saved model's card is there", card != null):
		return
	# Every saved model's picture drawn before the run ends: a drawing on a
	# worker cut off by the quit takes the engine down with it.
	for _n: int in 1800:
		var state: Dictionary = dialog.call("page_state")
		if int(state["pictured"]) >= int(state["cards"]):
			break
		await process_frame
	var state: Dictionary = dialog.call("page_state")
	_check("every card has its picture (%d of %d)" % [int(state["pictured"]), int(state["cards"])],
		int(state["pictured"]) == int(state["cards"]))
	var store: ModelStore = _main.get("_store")
	var world: BrickWorld = _main.get("_world")
	card.pressed.emit()
	for _n: int in 600:
		await process_frame
		if world.brick_count() > 0 and not dialog.is_visible_in_tree():
			break
	# Its card's model, under the card's name, bound to the card's file (Save
	# writes it there), and the dialog gone.
	var bound: String = store.binding.path.get_file() if store.binding != null else "no file"
	_check("pressed, it opens its model (\"%s\", %d parts, %s) under its card's name (%s) and the dialog goes (%s)" % [
		store.title, world.brick_count(), bound, card.tooltip_text,
		"shown" if dialog.is_visible_in_tree() else "gone"],
		world.brick_count() > 0 and card.tooltip_text == tr("Open “%s”") % store.title
		and bound == store.title + ".ldr" and not dialog.is_visible_in_tree())


func _say(rect: Rect2) -> String:
	return "%d,%d %dx%d" % [roundi(rect.position.x), roundi(rect.position.y),
		roundi(rect.size.x), roundi(rect.size.y)]


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await _frames(2)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
