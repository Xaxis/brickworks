## What the old parts bin offered, in the parts browser (PartsDock, dockfill
## 12-06), as a builder meets it in Full on a desk, and on a phone's width.
##
##   godot --path . --resolution 1280x860 --script src/dev/dockfill_probe.gd -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh dockfill_probe --pictures=DIR --phone
##
## The app's main scene (the first visit's car), Full, the browser where the
## studio's frame mounts it (on a phone's width, over the foot of the window
## as its Parts sheet would be), and:
## - More… opens Techniques and New above every kind of part; Techniques
##   lists the constructions as tiles, "window in a wall" among them, named
##   by the bin's names ("techniques", "technique window in a wall");
## - typed, they narrow to the window, its tile first; chosen, it is held
##   whole, 17 parts, and let go again;
## - the camera in the search field: first it says where a photo goes
##   ("photo choose"); a photo's answer (Brickognize's, stood in for) lists
##   3039 first and takes the photo's blue for new parts;
## - 3001 taken: the foot shows it with every colour it comes in, the most
##   used first, Red's swatch saying in how many sets, as the part's colours
##   file counts them; a swatch pressed makes it the colour;
## - an element number (300121) draws and takes its part in its colour;
## - New lists the newest parts;
## - the colour popover by the swatch speaks of 3001, the part in hand.
## --pictures=DIR (not --out, the app's export): each, dark, and the foot and
## Techniques light.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = "user://dockfill"
var _phone: bool = false
var _tag: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--tag="):
			_tag = arg.trim_prefix("--tag=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	await _window()
	print("")
	if _failures == 0:
		print("dockfill probe: Techniques, the camera, the part's colours and sets, and New are in the parts browser")
	else:
		print("dockfill probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _window() -> void:
	ShellPrefs.kept_by_a_check = _own_data_folder()
	_phone = OS.get_cmdline_user_args().has("--phone")
	if _phone:
		Phone._on = 1
		Phone._wide = false
	Account.where = "user://probe_session.json"
	Account._clear()
	PartShelf.clear()
	ShellPrefs.put("photo_told", false)
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	var tag: String = _tag if not _tag.is_empty() else "%dx%d" % [size.x, size.y]
	print("dockfill: a %d x %d window%s" % [size.x, size.y, ", laid out for a finger" if _phone else ""])
	var library: PartLibrary = _main.get("_library")
	for _n: int in 900:
		if library.search_ready():
			break
		await process_frame
	var builder: Builder = _main.get("_builder")
	var dock: PartsDock = _main.call("parts_dock")
	_mount(dock)
	await _settle()
	_check("the browser is the parts a person sees%s" % (" (mounted as the Parts sheet)" if _phone else ""),
		_phone or _main.call("parts_finder") == dock)

	# 1. Techniques, under More….
	var named: Dictionary = dock.controls_by_name()
	(named["parts_more_kinds"] as Button).button_pressed = true
	await _settle()
	var techniques: Button = dock.controls_by_name().get("techniques")
	_check("More… shows Techniques and New above the kinds", techniques != null
		and techniques.is_visible_in_tree())
	await _shot(tag + "_1_more")
	if techniques != null:
		techniques.pressed.emit()
	await _until_answered(dock, "")
	await _wait_pictures(dock)
	var names: PackedStringArray = dock.tile_names(40)
	_check("Techniques lists the constructions as tiles (%d: %s)" % [dock.listed_count(),
		", ".join(names.slice(0, 3))], dock.listed_count() >= 60)
	await _shot(tag + "_2_techniques")
	dock.search_for("window in a wall")
	await _until_answered(dock, "window in a wall")
	await _wait_pictures(dock)
	names = dock.tile_names(4)
	var tile: Control = dock.controls_by_name().get("technique window in a wall")
	_check("typed, they narrow to the window, its tile first and named for a check (%s)" % ", ".join(names),
		not names.is_empty() and names[0] == "Window in a wall" and tile != null)
	await _shot(tag + "_3_window_found")
	var bricks_before: int = (_main.get("_world") as BrickWorld).brick_count()
	if tile != null:
		await _click(tile)
	for _n: int in 600:
		if builder.is_carrying():
			break
		await process_frame
	var held: int = builder.carrying.count() if builder.is_carrying() else 0
	_check("clicked, it is held whole (%d parts, 17 meant)" % held, held == 17)
	await _settle()
	await _shot(tag + "_4_window_held")
	builder.empty_hand()
	await _settle()
	_check("let go, nothing was put down (%d parts)" % (_main.get("_world") as BrickWorld).brick_count(),
		(_main.get("_world") as BrickWorld).brick_count() == bricks_before)

	# 2. The camera in the search field.
	dock.show_place(PartsDock.ALL)
	var camera: Button = dock.controls_by_name().get("photo search")
	_check("the camera is in the search field", camera != null and camera.is_visible_in_tree()
		and (dock.controls_by_name()["part search"] as Control).get_global_rect().encloses(camera.get_global_rect()))
	if camera != null:
		camera.pressed.emit()
	await _settle()
	var choose: Variant = dock.controls_by_name().get("photo choose")
	_check("pressed the first time, it says where a photo goes and asks for one", choose != null)
	await _shot(tag + "_5_photo_told")
	var told: BwDialog = dock.get("_telling")
	if told != null:
		told.close(BwDialog.Result.SECONDARY)
	await _settle()
	_check("Cancel puts it away, and no photo is asked for", dock.get("_telling") == null)
	var colour_before: int = builder.held_color
	dock.call("_ready_photo")
	var brickognize: Brickognize = dock.get("_brickognize")
	brickognize.colour = {"bricklink": 7, "name": "Blue", "score": 0.8}
	dock.show_guesses([{"bricklink": "3039", "name": "Slope 45 2 x 2", "score": 0.91},
		{"bricklink": "3040", "name": "Slope 45 2 x 1", "score": 0.05}])
	await _frames(5)
	await _wait_pictures(dock)
	var found: PackedStringArray = dock.first_found(3)
	_check("a photo's answer lists 3039 first (%s), in the photo's blue, not the %d in hand (%d)"
		% [", ".join(found), colour_before, builder.held_color],
		not found.is_empty() and found[0] == "3039" and builder.held_color == 1 and colour_before != 1)
	await _shot(tag + "_6_photo_found")

	# 3. The part in hand, its colours and the sets each comes in.
	builder.held_color = 4
	dock.search_for("3001")
	await _until_answered(dock, "3001")
	dock.take_first()
	for _n: int in 120:
		await process_frame
		if library.colour_sets_of("3001") != null and dock.controls_by_name().has("parts_hand_colour4"):
			break
	await _frames(5)
	var hand: Dictionary = dock.controls_by_name()
	var red: Control = hand.get("parts_hand_colour4")
	var sets: int = library.sets_in_colour("3001", 4)
	var swatches: int = hand.keys().filter(func(key: String) -> bool:
		return key.begins_with("parts_hand_colour")).size()
	var said: String = red.tooltip_text if red != null else ""
	_check("3001 in hand: the foot shows %d of its colours; Red's says \"%s\" (%d sets in its file)"
		% [swatches, said.replace("\n", " / "), sets], red != null and red.is_visible_in_tree()
		and swatches >= 8 and sets > 3 and said.contains("3001 comes in it, in %s sets" % Working.comma(sets)))
	var rare_ok: bool = true
	for key: String in hand:
		if key.begins_with("parts_hand_colour"):
			var words: String = (hand[key] as Control).tooltip_text
			if words.contains("rare in this colour"):
				var count: RegExMatch = RegEx.create_from_string("in (\\d+) sets?").search(words)
				rare_ok = rare_ok and count != null and int(count.get_string(1)) <= 3
	_check("each swatch said rare names three sets or fewer", rare_ok)
	await _wait_pictures(dock)
	await _shot(tag + "_7_in_hand")
	var blue: Button = hand.get("parts_hand_colour1")
	if blue != null:
		blue.pressed.emit()
	await _frames(3)
	_check("a swatch pressed there makes it the colour (%d)" % builder.held_color,
		blue == null or builder.held_color == 1)
	BwTheme.set_dark(self, false)
	dock.dark = false
	await _settle()
	await _shot(tag + "_8_in_hand_light")
	dock.show_place(PartsDock.TECHNIQUES)
	await _until_answered(dock, "")
	await _wait_pictures(dock)
	await _shot(tag + "_9_techniques_light")
	BwTheme.set_dark(self, true)
	dock.dark = true
	dock.show_place(PartsDock.ALL)
	builder.held_color = 4

	# 4. An element number, New, and the colour popover about the part in hand.
	dock.search_for("300121")
	await _until_answered(dock, "300121")
	found = dock.first_found(3)
	_check("an element number (300121) lists its part (%s) drawn in its colour (%d)"
		% [", ".join(found), dock.shown_colour()], not found.is_empty() and found[0] == "3001"
		and dock.shown_colour() == 4)
	dock.search_for("")
	dock.show_place(PartsDock.NEW)
	await _until_answered(dock, "")
	_check("New lists the newest parts (%d)" % dock.listed_count(), dock.listed_count() > 0
		or int(dock.get("_new_latest")) == 0)
	dock.show_place(PartsDock.ALL)
	if not _phone:
		dock.search_for("3001")
		await _until_answered(dock, "3001")
		dock.take_first()
		await _frames(3)
		builder.selection.clear()
		builder.selection_changed.emit(0)
		await _frames(3)
		_main.call("_colours_for_parts")
		await _settle()
		var bin: PartsBin = _main.get("_bin")
		_check("the colour popover by the swatch speaks of 3001, the part in hand (%s)"
			% bin.get("_selected_part"), str(bin.get("_selected_part")) == "3001")
		await _shot(tag + "_10_colours_popover")
		BwPopover.close_any()
		await _settle()


## On a phone's width, as its Parts sheet would be: over the foot of the
## window (the frame mounts it in the parts column on a desk).
func _mount(dock: PartsDock) -> void:
	if not _phone:
		return
	var room: Rect2 = root.get_visible_rect()
	if dock.get_parent() != null:
		dock.get_parent().remove_child(dock)
	var layer := CanvasLayer.new()
	layer.layer = 20
	root.add_child(layer)
	layer.add_child(dock)
	dock.position = Vector2(0.0, room.size.y * 0.42)
	dock.size = Vector2(room.size.x, room.size.y * 0.58)


## A click on [param control]'s middle, as the mouse gives it.
func _click(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = at
		press.global_position = at
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(press)
		await process_frame


func _until_answered(dock: PartsDock, query: String) -> void:
	for _n: int in 600:
		if dock.answered_for == query and not dock.searching():
			return
		await process_frame


## Until the tiles in sight have their pictures, or ten seconds.
func _wait_pictures(dock: PartsDock) -> void:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 10000:
		await process_frame
		var waiting: int = 0
		for cell: PartsDock.Cell in dock.grid().visible_cells():
			if cell.tile.in_sight and cell.tile.state == ThumbTile.State.LOADING:
				waiting += 1
		if waiting == 0:
			break
	await _frames(12)


func _settle() -> void:
	await _frames(20)
	await create_timer(SideDock.SLIDE_SECONDS + 0.2).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()
