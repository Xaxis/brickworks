## Return does each dialog's job, Render's among them (uxfixH, 12-09), 1440 x 900:
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixh_return_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixh_return_probe
##
## Render's Return was heard in an unhandled-key handler, which the BwDialog
## holding the panel never let a key reach (it takes every key in its own
## shortcut pass): Render, Building, Return drew nothing (buildvideo_probe).
## Render hears Return in its own shortcut pass now, before its dialog and
## after its controls. This presses Return, as a key to the window, in:
## - Save this view… (a NameQuestion): the name typed is kept as a view;
## - Render's preset Save… (a NameQuestion over Render): the preset is kept,
##   and Render does not start a render under it;
## - Render itself: Return renders the kind chosen, and once drawn and held,
##   Return again saves it (the primary then);
## - Clear the baseplate? (a danger question, its Cancel focused): Return
##   answers Cancel, and the model is kept.
extends SceneTree

var _main: Node
var _render: RenderDialog
var _world: BrickWorld
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


## Return, as a key to the window.
func _return() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(6)


## The newest dialog's name field, [param words] typed into it.
func _type_name(words: String) -> bool:
	var dialog: BwDialog = BwDialog.newest()
	if dialog == null:
		return false
	var fields: Array[Node] = dialog.find_children("*", "LineEdit", true, false)
	if fields.is_empty():
		return false
	var line: LineEdit = fields[0] as LineEdit
	line.grab_focus()
	line.text = words
	line.text_changed.emit(words)
	line.caret_column = words.length()
	await _frames(4)
	return true


func _run() -> void:
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	(_main.get("_store") as ModelStore).keeps = false
	_main.call("_open", "res://models/house.ldr")
	_world = _main.get("_world") as BrickWorld
	for _n: int in 600:
		await process_frame
		if _world.brick_count() > 20:
			break
	await create_timer(1.0).timeout
	var shell: Shell = _main.get("_shell") as Shell
	await _save_view(shell)
	await _render_preset()
	await _render_return()
	await _clear(shell)
	print("\nuxfixh_return: %d failures" % _failures)
	print("uxfixh_return: %s" % ("passed" if _failures == 0 else "FAILED"))
	quit(0 if _failures == 0 else 1)


func _save_view(shell: Shell) -> void:
	print("\n  Save this view…")
	var before: int = _world.saved_views.size()
	shell.run("save_view")
	await _frames(20)
	_check("it asks for a name", await _type_name("Porch"))
	await _return()
	await _frames(10)
	var names: Array = SavedViews.names(_world.saved_views)
	_check("Return keeps it: %s (%d before)" % [names, before], names.has("Porch")
		and BwDialog.newest() == null)


func _render_preset() -> void:
	print("\n  Render's preset Save…, over Render")
	_main.call("open_render")
	_render = _main.get("_render") as RenderDialog
	for _n: int in 600:
		await process_frame
		if _render.renderer != null and not _render.renderer.is_busy() and _n > 60:
			break
	var named: Dictionary = _render.controls_by_name()
	(named["render_quick"] as Button).pressed.emit()
	(named["render_size_custom"] as Button).pressed.emit()
	(_render.get("_width") as SpinBox).value = 320
	(_render.get("_height") as SpinBox).value = 240
	await _frames(6)
	(named["render_preset_save"] as Button).pressed.emit()
	await _frames(20)
	_check("it asks for the preset's name", await _type_name("Small quick"))
	await _return()
	await _frames(10)
	var status: String = (_render.get("_status") as Label).text
	_check("Return keeps the preset (\"%s\") and starts no render under it (%s)"
		% [status, _render.get("_working")], status.contains("Small quick")
		and str(_render.get("_working")) in ["", "draft"] and not _render.is_rendering())


func _render_return() -> void:
	print("\n  Render itself")
	var folder: String = OS.get_user_data_dir().path_join("uxfixh_return")
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	_render.folder = folder
	while _render.renderer != null and _render.renderer.is_busy():
		await process_frame
	await _frames(10)
	await _return()
	var began: bool = false
	for _n: int in 300:
		if _render.is_rendering():
			began = true
			break
		await process_frame
	_check("Return renders the picture (%s)" % _render.get("_working"), began)
	for _n: int in 3000:
		if not _render.is_rendering():
			break
		await process_frame
	await _frames(10)
	var held: bool = _render.get("_output_held") != null
	_check("drawn, it is held with nothing written (%d files)" % DirAccess.get_files_at(folder).size(),
		held and DirAccess.get_files_at(folder).is_empty())
	await _return()
	var files: PackedStringArray = DirAccess.get_files_at(folder)
	_check("Return again saves it, the primary then (%s): \"%s\"" % [", ".join(files),
		(_render.get("_status") as Label).text], files.size() == 1
		and (_render.get("_status") as Label).text.begins_with("Wrote "))
	_render.close()
	await _frames(10)


func _clear(shell: Shell) -> void:
	print("\n  Clear the baseplate?, a danger question")
	var before: int = _world.brick_count()
	shell.run("clear")
	await _frames(20)
	var asked: BwDialog = BwDialog.newest()
	_check("it asks (\"%s\")" % (asked.title if asked != null else "nothing"), asked != null)
	await _return()
	await _frames(10)
	_check("Return answers its focused Cancel: the question gone, the model kept (%d of %d)"
		% [_world.brick_count(), before], BwDialog.newest() == null and _world.brick_count() == before)
