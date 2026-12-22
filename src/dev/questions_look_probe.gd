## Every question the questions unit moved, pictured as a person meets it,
## for the lead's look beside the same question before the move.
##
##   tools/probe.sh questions_look_probe -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh questions_look_probe -- --pictures=DIR --light
##   godot --path . --resolution 1280x800 --script src/dev/questions_look_probe.gd -- --pictures=DIR
##
## It runs on the tree before the move (ngint: the engine's grey dialogs) and
## after it (BwDialog, a BwSheet under 600 units) alike: nothing of either is
## named by its type, each question is opened by the press's own function and
## reached by name. Each is opened, given time to settle, pictured whole as
## DIR/NN_name.png and put away as Cancel or Escape would; DIR/manifest.json
## says what came up for each. --light pictures them in the light theme.
## A question that cannot be opened on a tree is said and skipped: the run
## fails only when nothing came up at all.
##
## Nothing is sent: the photo questions are pictured before their answer,
## and every question is closed unanswered.
extends SceneTree

const SAVED := "Riverside Mill"

var _main: Node
var _shell: Node
var _bar: Node
var _pictures: String = ""
var _light: bool = false
## The tree after the move: the app's one name question is there.
var _after: bool = false
var _shown: Array = []
var _up_count: int = 0
var _n: int = 0
## --only=clear,check_updates,...: those questions alone, by their slugs.
var _only: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg == "--light":
			_light = true
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",", false)
	if _pictures.is_empty():
		_pictures = OS.get_user_data_dir().path_join("questions_look")
	DirAccess.make_dir_recursive_absolute(_pictures)
	for one: Dictionary in ProjectSettings.get_global_class_list():
		if str(one["class"]) == "NameQuestion":
			_after = true
	print("questions_look_probe: %s, %s theme, pictures in %s" % [
		"after the move" if _after else "before the move", "light" if _light else "dark", _pictures])
	# The platform's own Save dialog would open on the desktop beside Xvfb.
	SaveTo.native = false
	ShellPrefs.put("photo_told", false)

	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	var world: BrickWorld = null
	for _f: int in 900:
		await process_frame
		world = _main.get("_world")
		_shell = _main.get("_shell")
		_bar = _main.get("_bar")
		if world != null and world.brick_count() > 1 and _shell != null and _bar != null:
			break
	if world == null or world.brick_count() <= 1 or _shell == null:
		print("questions_look_probe: SKIPPED — no model came up on the baseplate")
		quit(3)
		return
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	if _light:
		BwTheme.set_dark(self, false)
	await _frames(40)
	await _close_all()
	# A saved model to be taken, renamed, deleted and opened over.
	var store: ModelStore = _main.get("_store")
	if store != null:
		store.save_as(SAVED)
	await _frames(10)

	await _sites()

	var manifest := FileAccess.open(_pictures.path_join("manifest.json"), FileAccess.WRITE)
	if manifest != null:
		manifest.store_string(JSON.stringify({"after": _after, "light": _light,
			"size": [root.size.x, root.size.y], "shown": _shown}, "  "))
		manifest.close()
	print("")
	print("questions_look_probe: %d pictured, %d with a question up" % [_shown.size(), _up_count])
	if _up_count == 0:
		print("questions_look_probe: 1 check(s) FAILED — no question came up at all")
	else:
		print("questions_look_probe: all checks passed")
	_main.queue_free()
	await process_frame
	quit(0 if _up_count > 0 else 1)


func _sites() -> void:
	var bin: Node = _main.get("_bin")
	await _site("clear", "Clear the baseplate", func() -> void: _bar.call("_ask_to_clear"))
	# Unsaved work, for New's and an open's questions.
	_put_one()
	await _site("new", "Start a new model (unsaved work)", func() -> void: _bar.call("ask_for_new"))
	await _site("save_changes", "Save changes before an open",
		func() -> void: _bar.call("ask_to_replace", "“%s”" % SAVED))
	await _site("save_name", "Save: what should this model be called?", func() -> void: _bar.call("ask_name"))
	await _site("save_name_taken_typed", "Save: a saved model's name typed (other case)",
		func() -> void: _bar.call("ask_name"), _type_taken)
	await _site("save_taken", "Save refused over another saved model: its own name, or Replace it",
		func() -> void: _bar.call("ask_name_taken", SAVED))
	await _site("save_as", "Save as (in the app)", _open_save_as)
	await _site("saved_models", "Rename or delete saved models", _open_saved)
	await _site("saved_rename", "Rename a saved model", _open_saved,
		func() -> void: _saved().call("_ask_rename", SAVED))
	await _site("saved_delete", "Delete a saved model", _open_saved,
		func() -> void: _saved().call("_ask_delete", SAVED))
	await _site("about", "About Brickworks", func() -> void: _shell.call("run", "about"))
	await _site("licence", "A licence, from About", func() -> void: _shell.call("run", "about"),
		func() -> void: _shell.call("_read_licence", "godot"))
	await _site("floor_size", "Baseplate, other size", func() -> void: _shell.call("run", "floor_custom"))
	await _site("plan_steps", "Plan steps", func() -> void: _shell.call("_ask_plan", 3, 12))
	var steps: Node = _main.get("_steps")
	if steps != null and not steps.is_visible_in_tree():
		_shell.call("run", "timeline")
		await _frames(20)
	await _site("step_to", "Move to step (the selection)", func() -> void:
		_shell.call("run", "select_all")
		_call(steps, "ask_step_to"))
	_shell.call("run", "select_none")
	await _site("step_name", "Name the step", func() -> void: _call(steps, "ask_step_name"))
	await _site("steps_go", "Go to a step", func() -> void: _call(steps, "open_go_to"))
	# The timeline's More and Find are a phone's and a tablet's: the desk's
	# bar has both in its row, and neither box is made there.
	if root.get_visible_rect().size.x < 600.0:
		await _site("steps_more", "Steps, More (a phone's)", func() -> void: _call(steps, "open_more"))
		await _site("steps_find", "Find a step (a phone's)", func() -> void: _call(steps, "open_find"))
	if steps != null and steps.is_visible_in_tree():
		_shell.call("run", "timeline")
		await _frames(10)
	# Chosen a frame before it is asked: the command is one only for a
	# selection the shell already knows (the tree before the move said only
	# "62 selected" when both went in one frame).
	await _site("submodel", "Make a sub-assembly: its name", func() -> void:
		_shell.call("run", "select_all"), func() -> void: _shell.call("run", "make_submodel"))
	await _site("pattern", "Edit, Pattern", func() -> void:
		_shell.call("run", "select_all")
		_shell.call("run", "pattern"))
	_shell.call("run", "select_none")
	await _site("bin_photo", "Find a part from a photo (the bin; Build it says the same)", func() -> void:
		ShellPrefs.put("photo_told", false)
		_call(bin, "_ask_photo"))
	var palette: String = PartShelf.make_palette("Wheels")
	await _site("palette_name", "Keep as a sub-assembly in the palette: its name", func() -> void:
		if _after:
			_call(bin, "_ask_name", ["Keep as a sub-assembly", "Keep", "Wing", Callable(), palette])
		else:
			_call(bin, "_ask_name", ["Keep as a sub-assembly", "Keep", "Wing", Callable()]))
	await _site("palette_delete", "Delete this palette", func() -> void:
		_call(bin, "_ask", ["Delete this palette?",
			"“Wheels” and the 2 sub-assemblies in it go. Models built with them keep their parts.",
			"Delete", Callable()]))
	await _site("preset_name", "Render, Save the preset: its name", _open_render, _ask_preset)
	await _site("collection_start_over", "My collection, Start over", _open_collection, func() -> void:
		var coll: Node = _shell.get("collection")
		if _after:
			_call(coll, "_ask_clear")
		elif coll != null and coll.get("_confirm_clear") is Window:
			(coll.get("_confirm_clear") as Window).popup_centered())
	await _site("collection_photo_part", "My collection, Find a part from a photo", _open_collection,
		func() -> void:
			ShellPrefs.put("photo_told", false)
			_call(_shell.get("collection"), "_ask_photo"))
	await _site("collection_photo_set", "My collection, Find a set from a photo", _open_collection,
		func() -> void:
			ShellPrefs.put("photo_told", false)
			_call(_shell.get("collection"), "ask_set_photo"))
	await _site("export_3d", "Export a 3D model", func() -> void: _shell.call("run", "export_3d"))
	await _site("wanted_list", "BrickLink wanted list (from the parts list)",
		func() -> void: _call(_main.get("_inventory"), "ask_bricklink"))
	await _site("section_report", "A section's report", _suggest_sections, _evaluate_section)
	await _site("feedback", "Send feedback", func() -> void: _shell.call("run", "feedback"))
	await _site("comments", "Comments", func() -> void: _shell.call("run", "comments"))
	await _site("together", "Build together", func() -> void: _shell.call("run", "together"))
	await _site("versions", "Versions", func() -> void: _shell.call("run", "versions"))
	await _site("page_setup", "Booklet, Page setup", func() -> void: _shell.call("run", "booklet_page_setup"))
	await _site("save_view", "Save this view: its name", func() -> void: _shell.call("run", "save_view"))
	await _site("check_updates", "Check for updates", func() -> void: _shell.call("run", "check_updates"))
	await _site("reload_offer", "Another tab saved this model: Reload", func() -> void:
		var offer: Node = _main.get("_reload_offer")
		_call(offer, "offer", [SAVED]))
	await _site("update_offer", "Brickworks has been updated: Reload", func() -> void:
		var offer: Node = _main.get("_update_offer")
		_call(offer, "offer", ["0123abc"]))
	await _site("toast", "What just happened (a toast after; the status line before)", func() -> void:
		_bar.call("say", "Saved “%s”" % SAVED))


## One question: [param open] made as the press would, [param then] after
## it is drawn (a second step: a field typed in, a question over a list),
## the window pictured, and everything put away.
func _site(slug: String, label: String, open: Callable, then: Callable = Callable()) -> void:
	_n += 1
	if not _only.is_empty() and not _only.has(slug):
		return
	await _close_all()
	var name: String = "%02d_%s" % [_n, slug]
	print("\n  %s — %s" % [name, label])
	open.call()
	await _frames(20)
	if then.is_valid():
		then.call()
		await _frames(20)
	await _frames(10)
	var up: String = _up_now()
	print("    up: %s" % (up if not up.is_empty() else "nothing"))
	if not up.is_empty():
		_up_count += 1
		print("  ok   %s came up and is pictured" % label)
	await RenderingServer.frame_post_draw
	var picture: Image = root.get_texture().get_image()
	var file: String = _pictures.path_join(name + ".png")
	picture.save_png(file)
	_shown.append({"n": _n, "slug": slug, "label": label, "file": name + ".png", "up": up})
	await _close_all()


## What is up over the app now, by its title: the app's own dialogs and
## the engine's windows; empty when nothing is.
func _up_now() -> String:
	var said := PackedStringArray()
	for dialog: BwDialog in BwDialog.open_now():
		said.append("BwDialog “%s”%s" % [dialog.title, " (sheet)" if dialog is BwSheet else ""])
	for window: Window in root.get_embedded_subwindows():
		if window.visible and not Tooltips.is_tooltip(window):
			said.append("%s “%s”" % [window.get_class(), window.title])
	for toast: BwToast in BwToast.shown():
		said.append("BwToast “%s”" % toast.words)
	for offer_name: String in ["_reload_offer", "_update_offer", "_seat_offer"]:
		var offer: Node = _main.get(offer_name)
		if not _after and offer is Control and (offer as Control).is_visible_in_tree():
			said.append("strip %s" % offer_name)
	if not _after and said.is_empty() and _bar.has_method("status_text"):
		var status: String = str(_bar.call("status_text"))
		if not status.is_empty():
			said.append("status line “%s”" % status)
	return ", ".join(said)


## Every question, window, menu and toast put away, as Cancel or Escape.
func _close_all() -> void:
	for _round: int in 4:
		var any: bool = false
		for dialog: BwDialog in BwDialog.open_now():
			dialog.close(BwDialog.Result.DISMISSED)
			any = true
		for window: Window in root.get_embedded_subwindows():
			if not window.visible or Tooltips.is_tooltip(window):
				continue
			any = true
			if window is ConfirmationDialog:
				(window as ConfirmationDialog).get_cancel_button().pressed.emit()
			else:
				window.hide()
		for toast: BwToast in BwToast.shown():
			toast.go()
		var reference: Node = _main.get("_reference")
		if reference != null and reference.has_method("close_settings"):
			reference.call("close_settings")
		# The panels a question was asked from (Render's preset, My
		# collection's): put away too, so the next question is alone.
		for panel: Variant in [_main.get("_render_made"), _shell.get("_collection")]:
			if panel is Control and (panel as Control).is_visible_in_tree():
				(panel as Control).call("close")
				any = true
		await _frames(12)
		if not any:
			return


func _type_taken() -> void:
	var taken: String = SAVED.to_lower()
	if _after:
		var asking: Object = _bar.get("_ask_name")
		var field: Object = asking.get("field") if asking != null else null
		var box: LineEdit = field.call("text_box") if field != null else null
		if box != null:
			box.text = taken
			box.text_changed.emit(taken)
	else:
		var box: LineEdit = _bar.get("_ask_name_field")
		if box != null:
			box.text = SAVED
			# The engine's question said so only once Save was pressed.
			_bar.call("_take_name")  # callcheck: dynamic, ngint's own (the before), not this tree's


func _open_save_as() -> void:
	if _after:
		_shell.call("_ask_save_as_named")
		return
	var field: LineEdit = _shell.get("_save_as_name")
	var dialog: Window = _shell.get("_save_as")
	if field == null or dialog == null:
		return
	field.text = str(_bar.call("model_name"))
	dialog.call("popup_centered")
	field.grab_focus()
	field.select_all()


func _suggest_sections() -> void:
	_shell.call("run", "suggest_sections")


## The first section Suggest sections offered, evaluated: its report.
func _evaluate_section() -> void:
	_call(_shell.get("sections"), "show_evaluation", ["", 1])


func _open_render() -> void:
	_call(_main.get("_render"), "open")


func _ask_preset() -> void:
	_call(_main.get("_render"), "_ask_preset_name")


func _open_saved() -> void:
	_call(_saved(), "open")


func _saved() -> Node:
	return _main.get("_saved_models")


func _open_collection() -> void:
	_call(_shell.get("collection"), "open")


## [param method] of [param on] with [param args], when it has it.
func _call(on: Object, method: String, args: Array = []) -> void:
	if on == null or not is_instance_valid(on) or not on.has_method(method):
		print("    (no %s here: skipped)" % method)
		return
	on.callv(method, args)


## A brick put on the plate: work not saved, for New's and an open's question.
func _put_one() -> void:
	var world: BrickWorld = _main.get("_world")
	var builder: Node = _main.get("_builder")
	if world == null or builder == null:
		return
	var where := Transform3D(Basis.IDENTITY, Vector3(200, 24, 200))
	var id: int = world.add_brick("3001", 4, where)
	builder.call("register", id, "3001", where)


func _frames(count: int) -> void:
	for _f: int in count:
		await process_frame
