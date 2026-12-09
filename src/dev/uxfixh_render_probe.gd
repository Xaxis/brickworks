## One Render workspace (uxfixH, 12-09; uxaudit5 item 2), at a desk:
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixh_render_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixh_render_probe --pictures=DIR
##   PROBE_SIZE=1180x820 tools/probe.sh uxfixh_render_probe --pictures=DIR --light
##
## uxaudit5 found Render three surfaces: the kinds as tabs in the dialog's foot
## beside Render picture, under a column of every kind's choices (Line art kept
## Quality and Plastic live, changing nothing); the queue a card over the
## model; Render each saved view saying "Save a view first" with nothing saying
## where; the picture downloaded the moment it was done; Quality promising "the
## desktop app, coming soon". Here, the house open and Tools › Render… pressed:
## the kinds are tabs at the workspace's head, above the picture, none of them
## in the foot; each kind shows its own choices only (Turntable's frames,
## Animation's motion, Building's length, Kept as for the moving three); Line
## art and Comic hide Quality, Plastic, Depth of field and Best's frames;
## Plastic is the Product look's; Depth of field and Best's frames are Best's.
## The head's Queue tab shows the queue's list and acts and the saved views
## (with where a view is saved when there is none) inside Render, in the
## choices' place, and Tools › Render queue… opens it there. A picture drawn is
## held: nothing written, Save the one primary, until Save is pressed; then the
## file is there and the line says "Wrote …". No word promises the desktop app.
## --pictures=DIR (not --out, the app's export) takes a picture of each kind,
## Line art, the queue, and the picture held for Save.
extends SceneTree

var _main: Node
var _render: RenderDialog
var _failures: int = 0
var _out: String = ""
var _theme: String = "dark"
var _size: String = ""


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


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("render_%s_%s_%s.png" % [_size, _theme, name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if OS.get_cmdline_user_args().has("--light"):
		_theme = "light"
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	var window: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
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
	if _theme == "light":
		ThemeChoice.choose("light")
	(_main.get("_store") as ModelStore).keeps = false
	_main.call("_open", "res://models/house.ldr")
	for _n: int in 600:
		await process_frame
		if (_main.get("_world") as BrickWorld).brick_count() > 20:
			break
	await create_timer(1.0).timeout
	print("uxfixh_render: a %s window, %s" % [_size, _theme])
	_main.call("open_render")
	_render = _main.get("_render") as RenderDialog
	await _drafted()
	await _head()
	await _kinds()
	await _looks()
	await _queue()
	await _held_for_save()
	_render.close()
	await _frames(4)
	print("\nuxfixh_render: %d failures" % _failures)
	print("uxfixh_render: %s" % ("passed" if _failures == 0 else "FAILED"))
	quit(0 if _failures == 0 else 1)


func _drafted() -> void:
	for _n: int in 900:
		await process_frame
		if _render.renderer != null and not _render.renderer.is_busy() and _n > 60:
			break
	await _frames(10)


func _named() -> Dictionary:
	return _render.controls_by_name()


## [param button] pressed as a click presses it: a segment marked chosen, then
## its pressed (an emit alone left the old segment drawn as chosen).
func _press(button: Button) -> void:
	if button.toggle_mode:
		BwSegmented.press_only(button)
	button.pressed.emit()


func _shown(key: String) -> bool:
	var section: Control = (_render.get("_sections") as Dictionary).get(key) as Control
	return section != null and section.is_visible_in_tree()


## The kinds at the head, above the picture, none in the foot.
func _head() -> void:
	print("\n  The kinds at the head")
	var named: Dictionary = _named()
	var foot: Control = _render.dialog_foot()
	var preview: Control = _render.get("_preview") as Control
	var tabs: Array = ["render_kind_picture", "render_kind_turntable", "render_kind_animation",
		"render_kind_building", "render_queue_tab"]
	var in_foot: Array = []
	var above: bool = true
	for name: String in tabs:
		var tab: Control = named.get(name) as Control
		if tab == null:
			in_foot.append(name + " missing")
			continue
		if foot != null and foot.is_ancestor_of(tab):
			in_foot.append(name)
		above = above and tab.get_global_rect().end.y <= preview.get_global_rect().position.y + 1.0
	_check("Picture, Turntable, Animation, Building and Queue are tabs above the picture, none in the foot%s"
		% ("" if in_foot.is_empty() else ": " + ", ".join(in_foot)), in_foot.is_empty() and above)
	var go: Button = named["render_go"] as Button
	_check("the foot holds Render (\"%s\"), the one primary" % go.text,
		foot != null and foot.is_ancestor_of(go) and go.theme_type_variation == &"PrimaryButton")
	var note: Label = _render.get("_quality_note") as Label
	_check("no word promises the desktop app (\"%s\")" % note.text, not note.text.contains("desktop app"))


## Each kind's own choices only.
func _kinds() -> void:
	print("\n  Each kind's own choices")
	var own: Dictionary = {"picture": [], "turntable": ["turntable", "kept"],
		"animation": ["animation", "kept"], "building": ["building", "kept"]}
	var moving: Array = ["turntable", "animation", "building", "kept"]
	for kind: String in own:
		_press(_named()["render_kind_" + kind] as Button)
		await _frames(4)
		var wrong: Array = []
		for key: String in moving:
			if _shown(key) != (key in own[kind]):
				wrong.append("%s %s" % [key, "shown" if _shown(key) else "hidden"])
		var common: bool = _shown("size") and _shown("background") and _shown("lighting") \
			and _shown("camera") and _shown("look")
		_check("%s: its own choices (%s), size, background, light, camera and look"
			% [kind.capitalize(), ", ".join(own[kind]) if not own[kind].is_empty() else "none of the moving kinds'"]
			+ ("" if wrong.is_empty() else "; wrong: " + ", ".join(wrong)), wrong.is_empty() and common)
		await _shot("kind_" + kind)
	_press(_named()["render_kind_picture"] as Button)
	await _frames(4)


## The looks: the line looks hide what they never use; Plastic is Product's;
## Best's own only at Best.
func _looks() -> void:
	print("\n  What each look and grade uses")
	_press(_named()["render_good"] as Button)
	_press(_named()["render_look_lineart"] as Button)
	await _frames(4)
	_check("Line art: Quality, Plastic, Depth of field and Best's frames hidden",
		not _shown("quality") and not _shown("plastic") and not _shown("lens") and not _shown("samples"))
	await _shot("lineart")
	_press(_named()["render_look_comic"] as Button)
	await _frames(4)
	_check("Comic: the same", not _shown("quality") and not _shown("plastic"))
	_press(_named()["render_look_product"] as Button)
	await _frames(4)
	_check("Product at Good: Quality and Plastic shown, Best's own hidden",
		_shown("quality") and _shown("plastic") and not _shown("lens") and not _shown("samples"))
	_press(_named()["render_best"] as Button)
	await _frames(4)
	_check("Product at Best: Depth of field and Best's frames shown too", _shown("lens") and _shown("samples"))
	await _shot("product_best")
	_press(_named()["render_look_window"] as Button)
	await _frames(4)
	_check("As in the window: Plastic hidden", not _shown("plastic"))
	_press(_named()["render_quick"] as Button)
	await _frames(4)


## The Queue tab: the queue's list and the saved views inside Render.
func _queue() -> void:
	print("\n  The queue and the saved views, inside Render")
	_press(_named()["render_queue_tab"] as Button)
	await _frames(6)
	var queue: RenderQueue = RenderQueue.of(_main)
	var box: Control = _render.get("_queue_box") as Control
	var choices: Control = _render.get("_choices") as Control
	_check("the queue's list and acts are in Render, in the choices' place, no card over the model",
		queue != null and box.is_visible_in_tree() and box.is_ancestor_of(queue.panel_column())
		and not choices.is_visible_in_tree() and not queue.visible)
	var add: Button = queue.controls_by_name().get("queue_add") as Button
	var go: Button = _named()["render_go"] as Button
	var foot: Control = _render.dialog_foot()
	_check("the foot's primary follows the view: Add this view (\"%s\"), Render hidden"
		% (add.text if add != null else "none"), add != null and add.is_visible_in_tree()
		and foot.is_ancestor_of(add) and add.theme_type_variation == &"PrimaryButton" and not go.visible)
	var tab: Button = _named()["render_queue_tab"] as Button
	var kinds: Control = _render.get("_kinds") as Control
	_check("Queue is its own control beside the kinds, not one of them, and the only one marked",
		not kinds.is_ancestor_of(tab) and tab.button_pressed
		and not (_named()["render_kind_picture"] as Button).button_pressed)
	# Its count: one added while the queue is held, then taken out.
	queue.pause(true)
	add.pressed.emit()
	await _frames(4)
	_check("one added, its count on the head: \"%s\"" % tab.text, tab.text == "Queue · 1")
	if not queue.items.is_empty():
		queue.cancel(queue.items.back().number)
	queue.clear_finished()
	queue.pause(false)
	await _frames(4)
	_check("taken out, the count goes: \"%s\"" % tab.text, tab.text == "Queue")
	var note: Label = _render.get("_views_note") as Label
	var views: Array = (_main.get("_world") as BrickWorld).saved_views
	_check("the saved views: %d, and \"%s\"" % [views.size(), note.text if note != null else "none"],
		note != null and note.is_visible_in_tree()
		and (not views.is_empty() or note.text.contains("Save this view")))
	await _shot("queue")
	_render.close()
	await _frames(6)
	_main.call("open_render_queue")
	await _frames(10)
	_check("Tools › Render queue… opens Render on its Queue tab",
		_render.visible and bool(_render.get("_queue_shown")) and queue.panel_column().is_visible_in_tree())
	_press(_named()["render_kind_picture"] as Button)
	await _frames(4)
	_check("Picture again: the choices back in place, Render the primary again",
		choices.is_visible_in_tree() and not box.visible and go.visible and not add.visible)


## A picture drawn is looked at before Save keeps it.
func _held_for_save() -> void:
	print("\n  Looked at, then kept by Save")
	var folder: String = OS.get_user_data_dir().path_join("uxfixh_render")
	DirAccess.make_dir_recursive_absolute(folder)
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	_render.folder = folder
	_press(_named()["render_size_custom"] as Button)
	(_render.get("_width") as SpinBox).value = 320
	(_render.get("_height") as SpinBox).value = 240
	_press(_named()["render_go"] as Button)
	await _frames(3)
	for _n: int in 3000:
		if not _render.is_rendering():
			break
		await process_frame
	await _frames(6)
	var save: Button = _named()["render_save"] as Button
	var go: Button = _named()["render_go"] as Button
	var written: int = DirAccess.get_files_at(folder).size()
	_check("drawn and held: nothing written (%d files), Save the one primary, Render not (\"%s\")"
		% [written, (_render.get("_status") as Label).text], written == 0 and save.is_visible_in_tree()
		and save.theme_type_variation == &"PrimaryButton" and go.theme_type_variation != &"PrimaryButton")
	await _shot("held_for_save")
	save.pressed.emit()
	await _frames(6)
	var files: PackedStringArray = DirAccess.get_files_at(folder)
	var said: String = (_render.get("_status") as Label).text
	_check("Save writes it (%s) and says so (\"%s\")" % [", ".join(files), said],
		files.size() == 1 and files[0].ends_with(".png") and said.begins_with("Wrote ")
		and not save.visible and go.theme_type_variation == &"PrimaryButton")
	await _shot("saved")
