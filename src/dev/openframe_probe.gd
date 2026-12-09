## openframe: every open frames its model as Fit does (uxfixK, the lead 12-09):
## the go-kart opened after the orrery kept the orrery's zoom and stood tiny
## in a corner of the view.
##
##   PROBE_SIZE=1440x900 tools/probe.sh openframe_probe --pictures=DIR
##   godot --path . --resolution 1440x900 --script src/dev/openframe_probe.gd -- --pictures=DIR
##
## In dark and light the house, the go-kart and the orrery are opened one
## after another by the person's open (ModelBar.open_with_progress, what File,
## Open; Recent and the library call), each pictured as it settles. Each must
## stand whole in the model's room, framed as Fit the model frames it (Shift+F
## pressed after: the model's box on the screen within 6% of the open's), so
## no open keeps the zoom of the model before it. A file with a saved view of
## its own opens on that view instead (SavedViews), and is not asked here.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = ""
var _step: int = 0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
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
	for _n: int in 3:
		if BwDialog.open_now().is_empty():
			break
		await _key(KEY_ESCAPE)
		await _frames(30)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _settle()
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		var theme_name: String = "dark" if dark else "light"
		print("\n%s: three opens in a row" % theme_name)
		for model: String in ["house", "kart", "orrery"]:
			await _open_and_judge(theme_name, model)
	BwTheme.set_dark(self, true)
	_finish()


func _open_and_judge(theme_name: String, model: String) -> void:
	# File › Open… and the model's card, as a person opens one: the dialog
	# of cards (Main._open_models), its card chosen (Main._open_chose, what a
	# card's press calls), ModelBar._on_pick's open and its opened.
	var bar: Node = _main.get("_bar")
	bar.call("_on_open")
	await _settle()
	var entries: Array = bar.get("_entries")
	var card: int = -1
	for n: int in entries.size():
		if str((entries[n] as Object).get("path")).ends_with("/%s.ldr" % model):
			card = n
	if not _check("%s %s: its card in File › Open" % [theme_name, model], card >= 0):
		return
	_main.call("_open_chose", card)
	var store: ModelStore = _main.get("_store")
	for _n: int in 600:
		await process_frame
		if store.title.to_lower().contains(model.substr(0, 4)) or str(store.get("path")).ends_with(model + ".ldr"):
			break
	await _settle()
	await _settle()
	for _n: int in 3:
		if BwDialog.open_now().is_empty():
			break
		await _key(KEY_ESCAPE)
		await _frames(20)
	await _settle()
	var room: Rect2 = _main.call("_model_rect")
	var opened: Rect2 = _model_box()
	await _shot("%s_open_%s" % [theme_name, model])
	var shell: Shell = _main.get("_shell")
	shell.run("fit_model")
	await _settle()
	var fitted: Rect2 = _model_box()
	var off: float = maxf(absf(opened.size.x - fitted.size.x) / maxf(fitted.size.x, 1.0),
		absf(opened.size.y - fitted.size.y) / maxf(fitted.size.y, 1.0))
	var moved: float = opened.get_center().distance_to(fitted.get_center()) / maxf(room.size.x, 1.0)
	_check("%s %s: whole in the room (%s in %s)" % [theme_name, model, _words(opened), _words(room)],
		room.grow(2.0).encloses(opened))
	_check("%s %s: framed as Fit frames it (%s, Fit %s: %.0f%% in size, %.0f%% of the room off centre)" % [
		theme_name, model, _words(opened), _words(fitted), off * 100.0, moved * 100.0],
		off <= 0.06 and moved <= 0.03)


## Round every part of the model on the screen (not the floor under it).
func _model_box() -> Rect2:
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var camera: Camera3D = _main.get("_camera") as Camera3D
	var box := Rect2()
	var first: bool = true
	for brick: BrickWorld.Brick in world.bricks():
		if store.scenery.has(brick.id):
			continue
		var mesh: Variant = world.library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		var bounds: AABB = (brick.transform * (mesh as Object).get("bounds")).abs()
		for n: int in 8:
			var at: Vector2 = camera.unproject_position(bounds.get_endpoint(n))
			box = Rect2(at, Vector2.ZERO) if first else box.expand(at)
			first = false
	return box


func _words(box: Rect2) -> String:
	return "%d,%d %dx%d" % [box.position.x, box.position.y, box.size.x, box.size.y]


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _frames(3)


func _shot(name: String) -> void:
	if _out.is_empty():
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	_step += 1
	var path: String = _out.path_join("%02d_%s.png" % [_step, name])
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("openframe probe: all passed")
	else:
		print("openframe probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
