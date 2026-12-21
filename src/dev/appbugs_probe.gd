## Three studio faults stale3 found on brickworks.diy (12-21), in the app's
## window as a person meets them.
##
##   godot --path . --resolution 1280x1024 --script src/dev/appbugs_probe.gd -- --pictures=DIR
##   tools/probe.sh appbugs_probe --pictures=DIR
##
## 1. With the assistant off (Settings, Assistant), not a word the window
##    shows, nor a row of a menu or of the menu on a part (Main.words_shown,
##    what noai_flow searches), names the assistant, Claude or AI: View ›
##    Panels › Right panel's tooltip said "The inspector or the assistant
##    beside the model". On again, it says the assistant.
## 2. A set from the LDraw library (its credit line, as the library writes
##    it), opened as File › Open opens it: with nothing selected the studio
##    frame's Inspector says "LDraw model by Marc Giraudet, CCAL 2.0" under
##    the model's facts, with "Its LDraw page", told as prop_credit_page and
##    opening the set's page when clicked. A part selected, no credit; the
##    model cleared, none. Pictures dark and light. The licence asks for the
##    credit; under the frame it was said nowhere but the status line at open.
## 3. File › Render… at 1280 across: the picture beside the choices. The
##    window then made 768 x 1024 (a tablet held upright) with Render up, and
##    Render opened again there: the dialog, its kinds, its foot and every
##    button in it inside the window across, the picture over the choices. It
##    stood 1,016 wide there, cut on both sides (dialogs_768).
##
## --pictures=DIR (not --out, the app's export).
extends SceneTree

const FIXTURE := "res://tests/fixtures/omr_credit/346-2.published.ldr"
const CREDIT := "LDraw model by Marc Giraudet, CCAL 2.0"
const PAGE := "https://library.ldraw.org/omr/sets/1024"

var _failures: int = 0
var _main: Node
var _out: String = "user://appbugs"
var _last_at := Vector2.ZERO


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	Account._clear()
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
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _settle()
	_check("the studio's frame is up", _main.get("_frame") != null)
	if _main.get("_frame") == null:
		_finish()
		return
	await _assistant_words()
	await _credit()
	await _render()
	_finish()


## 1. The assistant off: no word of it anywhere the window says; on: back.
func _assistant_words() -> void:
	print("\n1. the assistant off")
	var shell: Shell = _main.get("_shell")
	_main.call("set_assistant", false)
	await _settle()
	var naming := RegEx.create_from_string("(?i)\\b(assistant|claude|anthropic|ai)\\b")
	var words: PackedStringArray = _main.call("words_shown")
	var found: PackedStringArray = []
	for said: String in words:
		if naming.search(said) != null:
			found.append(said.left(90))
	_check("not a word of AI in %d the window shows, menus and the menu on a part with them%s" % [
		words.size(), (": " + " | ".join(found)) if not found.is_empty() else ""], found.is_empty())
	var tip: String = (shell.command("panel_right") as Shell.Command).tip
	_check("View › Panels › Right panel's tooltip: \"%s\"" % tip,
		tip == "The inspector beside the model, or folded to a rail at the window's edge")
	var tips: bool = false
	for said: String in words:
		tips = tips or said.begins_with("The inspector beside the model")
	_check("...as the View menu's rows say it", tips)
	_main.call("set_assistant", true)
	await _settle()
	tip = (shell.command("panel_right") as Shell.Command).tip
	_check("on again, it names the assistant: \"%s\"" % tip, tip.contains("or the assistant"))
	_main.call("set_assistant", false)
	await _settle()


## 2. A library set's credit in the frame's Inspector, nothing selected.
func _credit() -> void:
	print("\n2. a library set's credit in the Inspector")
	var path: String = "user://appbugs_346-2.ldr"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string(FIXTURE))
	file.close()
	var bar: ModelBar = _main.get("_bar")
	var landed: Variant = await bar.open_with_progress(path)
	var placed: int = landed if landed is int else -1
	if placed >= 0:
		bar.opened.emit(placed)
	await _settle()
	var store: ModelStore = _main.get("_store")
	_check("346-2 opened, %d parts, its credit read: %s" % [placed, ModelBar.credit_words(store.credit)],
		placed > 0 and ModelBar.credit_words(store.credit) == CREDIT)
	(_main.get("_builder") as Builder).clear_selection()
	# At 1280 the columns take turns: the inspector brought out as its rail
	# brings it.
	_main.call("_rail_chosen", "inspector", "right")
	await _settle()
	var inspector: Control = (_main.get("_frame") as Node).get("inspector")
	var words: Label = inspector.get("_credit_words")
	var link: LinkButton = inspector.get("_credit_link")
	_check("the Inspector is out, nothing selected", inspector.is_visible_in_tree()
		and (_main.get("_builder") as Builder).selection.is_empty())
	_check("...its credit under the facts: \"%s\"" % words.text,
		words.is_visible_in_tree() and words.text == CREDIT)
	_check("...\"%s\", to %s" % [link.text, link.tooltip_text],
		link.is_visible_in_tree() and link.text == "Its LDraw page" and link.tooltip_text == PAGE)
	var label: Control = inspector.get("_facts").get_child(inspector.get("_credit").get_index() - 1)
	_check("...on a row of the facts named \"%s\"" % (label as Label).text,
		label.is_visible_in_tree() and (label as Label).text == "Credit")
	var told: Dictionary = _main.call("_page_controls")
	_check("...told to a check as prop_credit_page", told.get("prop_credit_page") == link)
	var room: Rect2 = root.get_visible_rect()
	var at: Rect2 = _rect(link)
	_check("...wholly in the window (%s)" % at, room.encloses(at))
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		await _shot("credit_1280_%s" % ("dark" if dark else "light"))
	BwTheme.set_dark(self, true)
	await _settle()
	Outside.opened.clear()
	await _click(link)
	_check("clicked, it opens the set's page: %s" % str(Outside.opened), Outside.opened.size() == 1 and Outside.opened[0] == PAGE)
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var some: int = -1
	for brick: BrickWorld.Brick in world.bricks():
		some = brick.id
		break
	builder.select_brick(some, false)
	await _settle()
	_check("a part selected: no credit (%s)" % ("shown" if words.is_visible_in_tree() else "none"),
		not words.is_visible_in_tree() and not told_now().has("prop_credit_page"))
	builder.clear_selection()
	await _settle()
	_check("nothing selected again: the credit back", words.is_visible_in_tree() and words.text == CREDIT)
	await _main.call("clear_model")
	await _settle()
	_check("the model cleared, no credit (%s)" % str((_main.get("_store") as ModelStore).credit),
		not words.is_visible_in_tree())


func told_now() -> Dictionary:
	return _main.call("_page_controls")


## 3. Render at 1280, then at 768 x 1024, its every button in the window.
func _render() -> void:
	print("\n3. Render at 1280 and at 768 x 1024")
	var path: String = "user://appbugs_render.ldr"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string(FIXTURE))
	file.close()
	var bar: ModelBar = _main.get("_bar")
	var landed: Variant = await bar.open_with_progress(path)
	if landed is int and int(landed) >= 0:
		bar.opened.emit(int(landed))
	await _settle()
	var shell: Shell = _main.get("_shell")
	shell.run("render")
	await _settle()
	var render: Control = _main.get("_render")
	await _judge(render, "1280", false)
	await _shot("render_1280")
	await _size(Vector2i(768, 1024))
	await _judge(render, "768 x 1024, resized with it up", true)
	(render as RenderDialog).close()
	await _settle()
	shell.run("render")
	await _settle()
	await _judge(render, "768 x 1024, opened there", true)
	await _shot("render_768x1024")
	(render as RenderDialog).close()
	await _settle()


## Render's dialog in the window: its face, its kinds and foot inside it,
## every button of it inside it across, and the picture over the choices
## or beside them as [param over] says.
func _judge(render: Control, label: String, over: bool) -> void:
	var room: Rect2 = root.get_visible_rect()
	var panel: BwPanel = BwPanel.of(render)
	_check("%s: Render is up" % label, panel != null and panel.is_open() and render.is_visible_in_tree())
	if panel == null or not render.is_visible_in_tree():
		return
	var face: Control = panel.dialog.get("_panel")
	var face_at: Rect2 = _rect(face)
	_check("%s: the dialog's face %s inside the window %s" % [label, face_at, room.size],
		face_at.position.x >= 0.0 and face_at.end.x <= room.size.x + 0.5)
	var out: PackedStringArray = []
	var buttons: int = 0
	for found: Node in render.find_children("*", "BaseButton", true, false):
		var button: Control = found as Control
		if not button.is_visible_in_tree():
			continue
		buttons += 1
		var at: Rect2 = _rect(button)
		if at.position.x < -0.5 or at.end.x > room.size.x + 0.5:
			var words: Variant = button.get("text")
			out.append("%s %s" % [str(words) if words != null else button.name, at])
	_check("%s: %d of its buttons, %d off the window across%s" % [label, buttons, out.size(),
		(": " + " | ".join(out.slice(0, 4))) if not out.is_empty() else ""], buttons > 5 and out.is_empty())
	var body: BoxContainer = render.get("_body")
	var preview: Control = render.get("_preview")
	var choices: Control = render.get("_choices")
	var picture: Rect2 = _rect(preview)
	var them: Rect2 = _rect(choices)
	_check("%s: the picture %s %s the choices %s" % [label, picture, "over" if over else "beside", them],
		body.vertical == over and (picture.end.y <= them.position.y + 0.5 if over
			else picture.end.x <= them.position.x + 0.5))


## [param control]'s rectangle in the root's units, through any layer.
func _rect(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)


## The window made [param pixels] as a person drags it: through the root
## window, which lays the viewport out again (narrowfit_probe).
func _size(pixels: Vector2i) -> void:
	root.size = pixels
	await _frames(3)
	if root.size != pixels:
		root.size = pixels
		await _frames(3)
	root.size_changed.emit()
	await _settle()
	_check("the window is %dx%d (%s)" % [pixels.x, pixels.y, root.get_visible_rect().size],
		DisplayServer.window_get_size() == pixels)


func _click(control: Control) -> void:
	await _frames(2)
	if control == null or not control.is_visible_in_tree():
		_check("the control to press shows (%s)" % (control.name if control != null else "none"), false)
		return
	var at: Vector2 = _rect(control).get_center()
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	move.relative = _as_event(at) - _as_event(_last_at)
	Input.warp_mouse(move.position)
	Input.parse_input_event(move)
	_last_at = at
	await _frames(3)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = _as_event(at)
		event.global_position = event.position
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(3)


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	if window.x <= 0.0 or rect.x <= 0.0:
		return at
	return at * (window / rect)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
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


func _finish() -> void:
	print("")
	if _failures == 0:
		print("appbugs probe: no word of AI with it off, a library set credited in the Inspector, Render inside a 768 window")
	else:
		print("appbugs probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
