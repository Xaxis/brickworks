## Fix it in the window (fixit): the ghost and its reason, one press, one
## undo, as a person meets them.
##
##   godot --path . --resolution 1280x800 --script src/dev/fixit_look_probe.gd -- --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/fixit_look_probe.gd -- --touch --pictures=DIR
##   tools/probe.sh fixit_look_probe -- --pictures=@out   (a window: the ghost needs one)
##
## A deck on one stud of a column, loaded, stopping short of a second column
## (fixit_probe's "deck short of a column"), dark then light:
## - in Full, Tools › Check stability says what is weak and offers its fix in
##   one line, never a dialog: the reason first ("Ties the Plate 1 x 6 to the
##   Brick 2 x 2: then it holds 4x the load"), Fix it, and × for not now;
##   the fix drawn as a ghost where it would go;
## - Fix it puts the parts shown down, and the model then stands (the status
##   bar's own weighing); the line goes; one undo gives the model back to the
##   byte;
## - Check stability again on it, standing: the verdict in the line's place
##   ("Stands: its weakest joint holds 4x the load · green on the
##   floor is what it stands on..."), Done in Fix it's place, the status bar
##   not saying it again; Done puts the line and the floor's marks away
##   (uxaudit8 #7);
## - in Simple, nothing asked for, the same line comes by itself once the
##   model is weighed, quiet; Fix it there makes it stand too.
## Under a finger (--touch) on a 390 x 844 phone, Simple's the same. Each step
## pictured with --pictures=DIR (before: the ghost and its reason; after:
## standing).
extends SceneTree

const MODEL := "deck_short_of_a_column"

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _store: ModelStore
var _camera: CadCamera
var _out: String = ""
var _touch: bool = false
var _text: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--touch":
			_touch = true
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	Account._clear()
	SimpleTray.clear()
	if _touch:
		var window: Vector2i = DisplayServer.window_get_size()
		Phone._on = 1
		Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
		Input.emulate_touch_from_mouse = true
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
	_world = _main.get("_world")
	_store = _main.get("_store")
	_camera = _main.get("_camera")
	_store.keeps = false
	if _touch:
		var phone: PhoneShell = _main.get("_phone") as PhoneShell
		if phone != null:
			phone.holds_scale = true
			for link: Dictionary in root.size_changed.get_connections():
				var call: Callable = link["callable"]
				if call.get_method() == &"_match_screen_density":
					root.size_changed.disconnect(call)
			var main_script: GDScript = _main.get_script()
			root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, 1.0, true)
	var models: Dictionary = load("res://src/dev/fixit_probe.gd").call(&"_models")
	_text = models[MODEL]
	print("fixit_look: a %s window, %s" % [DisplayServer.window_get_size(), "touch" if _touch else "desk"])
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		var theme: String = "dark" if dark else "light"
		print("\n%s" % theme)
		if not _touch:
			await _full(theme)
		await _simple(theme)
	_finish()


## Full: Check stability offers the fix; Fix it; one undo.
func _full(theme: String) -> void:
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _open()
	var before: String = _store.to_text(MODEL, true)
	_check("the model is weak as built: \"%s\"" % str(_main.get("_stability_text")),
		not str(_main.get("_stability_text")).begins_with("stands up"))
	var shell: Node = _main.get("_shell")
	await shell.call("_check_stability")
	var line: Control = await _offered()
	if not _check("Check stability offers Fix it in one line, never a dialog: \"%s\"" % _words(line),
			line != null and line.is_visible_in_tree() and BwDialog.newest() == null
			and _words(line).contains(": then ")):
		return
	await _ghost_seen(line, "Full, %s" % theme)
	await _shot("full_%s_before" % theme)
	await _press(line, before, "Full, %s" % theme)
	await _shot("full_%s_after" % theme)
	await _verdict(line, theme)
	_main.get("_shell").call("run", "undo")
	await _weighed()
	_check("one undo gives the model back to the byte", _store.to_text(MODEL, true) == before)


## Check stability again on the model now standing: the verdict in the line's
## place, with its margin and what the colours drawn mean, never only
## "Stands." in the status bar's foot beside a green floor nobody explained
## (uxaudit8 #7); Done puts the line and the marks away, changing nothing.
func _verdict(line: Control, theme: String) -> void:
	var shell: Node = _main.get("_shell")
	var after: String = _store.to_text(MODEL, true)
	await shell.call("_check_stability")
	for _n: int in 600:
		if bool(line.get("verdict_shown")):
			break
		await process_frame
	await _settle()
	var words: String = _words(line)
	_check("Check stability on a standing model says so where Fix it was, with its margin: \"%s\"" % words,
		bool(line.get("verdict_shown")) and line.is_visible_in_tree() and BwDialog.newest() == null
		and words.begins_with("Stands") and (words.contains("x the load")
			or words.contains("no part hangs out")))
	_check("  and names the colour drawn on the floor and what it is",
		words.contains("green on the floor is what it stands on"))
	# What is drawn, not what is held: a wrapping label one button high drew
	# none of its two lines while its text and line count were all there.
	var said: Label = line.get("_words") as Label
	var lines: int = said.get_line_count() if said != null else 0
	var drawn: int = said.get_visible_line_count() if said != null else 0
	_check("  drawn whole, never cut: %d of its %d line%s drawn (at most 2), %d x %d px" % [drawn, lines,
		"" if lines == 1 else "s", roundi(said.size.x) if said != null else 0,
		roundi(said.size.y) if said != null else 0],
		said != null and said.is_visible_in_tree() and lines >= 1 and lines <= 2 and drawn >= lines
		and said.size.y >= lines * said.get_line_height() - 0.5
		and (lines > 1 or said.get_theme_font(&"font").get_string_size(said.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, said.get_theme_font_size(&"font_size")).x <= said.size.x + 1.0))
	var named: Dictionary = line.call("controls_by_name")
	var done: Button = named.get("stability_done") as Button
	_check("  with Done, and no Fix it or Not now", done != null and done.is_visible_in_tree()
		and not named.has("fix_it") and line.call("ghost") == null)
	_check("  the status bar keeps no second readout of it once its message goes (\"%s\")"
		% str(shell.call("balance_line")), str(shell.call("balance_line")).is_empty())
	var mark: BalanceMark = shell.get("_balance_mark") as BalanceMark
	_check("  the floor's marks it explains are drawn", mark != null and mark.visible and mark.report != null)
	await _shot("full_%s_verdict" % theme)
	if done == null:
		return
	await _click(done)
	await _settle()
	_check("Done puts the line and the marks away, the model as it was",
		not line.visible and (mark == null or not mark.visible) and _world.tinted_ids().is_empty()
		and _store.to_text(MODEL, true) == after)


## Simple: the line comes by itself once the model is weighed.
func _simple(theme: String) -> void:
	_main.call("use_controls", &"simple")
	await _settle()
	await _open()
	var before: String = _store.to_text(MODEL, true)
	var line: Control = await _offered()
	if not _check("in Simple the line comes by itself, quiet, never a dialog (%s): \"%s\"" % [theme,
			_words(line)], line != null and line.visible and BwDialog.newest() == null
			and _words(line).contains(": then ")):
		return
	var simple: Control = _main.get("_simple")
	# On a phone Simple folds the strip to its line's title; pressed, it opens.
	var folded: Control = simple.get("_notice_line") if simple != null else null
	if folded != null and folded.is_visible_in_tree() and not line.is_visible_in_tree():
		# Its title is drawn by Simple's line itself (SimpleLayer.NOTICE_TITLE),
		# beside a Show button: the line's own title is what it says.
		_check("on a phone it is folded to one line titled \"%s\" (%s)" % [str(line.get_meta(&"notice_title",
			"")), _words(folded)], str(line.get_meta(&"notice_title", "")) == "Fix it")
		await _shot("simple_%s_folded" % theme)
		await _click(folded)
		await _settle()
	_check("...in sight (%s)" % theme, line.is_visible_in_tree())
	await _ghost_seen(line, "Simple, %s" % theme)
	await _shot("simple_%s_before" % theme)
	await _press(line, before, "Simple, %s" % theme)
	await _shot("simple_%s_after" % theme)
	_main.get("_shell").call("run", "undo")
	await _weighed()
	_main.call("use_controls", &"full")
	await _settle()


func _open() -> void:
	_main.call("clear_model")
	await _frames(10)
	var result: Dictionary = _store.open_text(_text, MODEL)
	(_main.get("_bar") as ModelBar).opened.emit(int(result["placed"]))
	await _frames(20)
	_camera.frame(_model_box(), 1.6)
	await _weighed()


## The ghost drawn where the fix goes, in sight.
func _ghost_seen(line: Control, where: String) -> void:
	var ghost: MeshInstance3D = line.call("ghost")
	var fix: RefCounted = line.get("fix")
	_check("%s: the fix drawn as a ghost where it goes (%d part%s, a %s)" % [where,
		(fix.get("parts") as Array).size() if fix != null else 0,
		"" if fix != null and (fix.get("parts") as Array).size() == 1 else "s",
		str(fix.get("kind")) if fix != null else "?"],
		ghost != null and ghost.is_visible_in_tree() and ghost.get_aabb().size.length() > 1.0)
	if ghost != null and fix != null:
		# Framed on the ghost and the part it holds, close enough to read.
		var box: AABB = ghost.global_transform * ghost.get_aabb()
		var weak: BrickWorld.Brick = _world.get_brick(int(fix.get("weak")))
		var library: PartLibrary = _main.get("_library")
		if weak != null and library.mesh_for(weak.part_id) != null:
			box = box.merge(weak.transform * library.mesh_for(weak.part_id).bounds)
		_camera.frame(box, 2.4)
		await _settle()


## Fix it pressed as a hand presses it: the parts down, standing, the line gone.
func _press(line: Control, before: String, where: String) -> void:
	var count: int = _world.brick_count()
	var parts: int = (line.get("fix").get("parts") as Array).size()
	var button: Variant = (line.call("controls_by_name") as Dictionary).get("fix_it")
	await _click(button)
	await _weighed()
	await _settle()
	var said: String = str(_main.get("_stability_text"))
	_check("%s: Fix it puts %d part%s down (%d added), the line goes, and it stands: \"%s\"" % [where,
		parts, "" if parts == 1 else "s", _world.brick_count() - count, said],
		_world.brick_count() == count + parts and not line.visible and said == "stands up"
		and _store.to_text(MODEL, true) != before)


## Until Fix it's line has looked: the line, or null.
func _offered() -> Control:
	for _n: int in 1200:
		await process_frame
		var line: Control = _main.get("_fix_offer") as Control
		if line != null and line.visible and not bool(line.get("looking")):
			await _settle()
			return line
	return _main.get("_fix_offer") as Control


func _words(node: Control) -> String:
	if node == null:
		return ""
	var out := PackedStringArray()
	for found: Node in node.find_children("*", "", true, false):
		if found is Label and (found as Label).visible:
			out.append((found as Label).text)
		elif found is Button and (found as Button).visible and not (found as Button).text.is_empty():
			out.append("[%s]" % (found as Button).text)
	return " ".join(out)


func _model_box() -> AABB:
	var box := AABB()
	var first: bool = true
	var library: PartLibrary = _main.get("_library")
	for item: Variant in _world.bricks():
		var brick: BrickWorld.Brick = item
		var mesh: Lbm.PartMesh = library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		var one: AABB = brick.transform * mesh.bounds
		box = one if first else box.merge(one)
		first = false
	return box


## Until the model as it stands is weighed (Main._weigh).
func _weighed() -> void:
	await _frames(4)
	for _n: int in 3000:
		await process_frame
		if int(_main.get("_stability_revision")) == _world.revision and not bool(_main.get("_weighing")) \
				and not Working.is_busy():
			break
	await _frames(10)


func _click(control: Variant) -> void:
	if not control is Control or not (control as Control).is_visible_in_tree():
		print("    no such control to click")
		return
	var at: Vector2 = (control as Control).get_global_rect().get_center()
	var scale: float = root.get_final_transform().get_scale().x
	Input.warp_mouse(at * scale)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at * scale
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(10)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var size: Vector2i = DisplayServer.window_get_size()
	var path: String = ProjectSettings.globalize_path(_out.path_join("%dx%d_%s.png" % [size.x, size.y, name]))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _finish() -> void:
	print("")
	print("fixit_look: passed" if _failures == 0 else "fixit_look: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
