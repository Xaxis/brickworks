## Do the app's questions (unit questions: every question on BwDialog, one
## name question for every name) write exactly what the engine's grey
## dialogs wrote, and does the name question say a taken name before the
## press?
##
##   tools/probe.sh questions_probe -- --case=bytes --bytes-out=DIR
##   tools/probe.sh questions_probe -- --case=asks
##   godot --headless --path . --script src/dev/questions_probe.gd -- --case=bytes --bytes-out=DIR
##
## --case=bytes: 20 saves made through the real questions, the same on a
## tree from before the move (ngint) and after it: five new models saved by
## Save's name question ("Tom's House", "Café Tower", "Rocket 2", "A  B", a
## name past 60 letters), six Saves again after an edit (no question), three
## Save as, three Saves refused over another saved model answered Replace
## it, one answered with the free name offered, and two Renames through
## Saved models. After each, every saved model's file (user://models/*.ldr)
## is written to DIR/manifest.txt as its name and sha256: the two trees'
## manifests must be one. Then a 21st, not counted: a name that differs from
## a saved model's in its letters' case alone, which the tree before saved
## as a second model beside it (Linux, a browser) and the name question
## refuses as it is typed (NameKey): the one intended difference.
##
## --case=asks (only where the name question is, NameQuestion): Save asks
## with its field ready; a saved model's name in other letters' case or in
## the other Unicode form of "Café" is said taken under the field as it is
## typed, Save off, before any press, the next free name offered and taken
## by its button; Return answers only when the name will do; Escape saves
## nothing; Save as offers the model's name all chosen; Rename a saved
## model, a sub-assembly's name, a palette entry's and a render preset's
## say a taken name the same way, and a step's name refuses one that draws
## nothing; every question has one primary at most; Clear's and Delete's
## primary and the open's "Don't save" (at the row's left) are in the
## DangerButton role.
##
## It parses on both trees: the name question and the dialogs' content are
## reached through get(), call() and controls_by_name(), never by their
## classes. Saves only in its own data folder (tools/probe.sh).
extends SceneTree

const LONG := "The Very Long Name Of A Castle With Many Towers And A Moat Around It All"

var _failures: int = 0
var _main: Node
var _store: ModelStore
var _bar: ModelBar
var _shell: Node
var _world: BrickWorld
var _builder: Builder
var _case: String = "bytes"
var _out: String = ""
var _manifest: PackedStringArray = PackedStringArray()
var _saves: int = 0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			_case = arg.trim_prefix("--case=")
		elif arg.begins_with("--bytes-out="):
			_out = arg.trim_prefix("--bytes-out=")
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_store = _main.get("_store")
	_bar = _main.get("_bar")
	_shell = _main.get("_shell")
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	if _store == null or _bar == null or _shell == null:
		print("  FAIL  no store, bar or shell")
		quit(1)
		return
	if _case == "bytes":
		await _bytes()
	elif _case == "asks":
		if not _has_class(&"NameQuestion"):
			print("  skipped: no NameQuestion here")
			quit(3)
			return
		await _asks()
	else:
		print("  FAIL  no case %s" % _case)
		_failures += 1
	print("")
	print("%d failed" % _failures if _failures
		else ("20 saves through the questions, recorded" if _case == "bytes"
			else "every name question says a taken name before the press"))
	quit(1 if _failures else 0)


# -- bytes ---------------------------------------------------------------------


func _bytes() -> void:
	var models: Array = [["Tom's House", "3001", 1], ["Café Tower", "3003", 4], ["Rocket 2", "3004", 14],
		["A  B", "3020", 2], [LONG, "3010", 15]]
	print("\n  five new models, each saved by Save's question, then saved again after an edit")
	for one: Array in models:
		await _bar._start_new()
		_put(str(one[1]), int(one[2]), 0)
		_put(str(one[1]), int(one[2]), 48)
		await _save_asked(str(one[0]))
		_record("save asked \"%s\"" % str(one[0]))
		_put("3005", int(one[2]), 96)
		await _save_quiet()
		_record("save again \"%s\"" % _bar.model_name())
	_put("3062b", 1, 144)
	await _save_quiet()
	_record("save again \"%s\"" % _bar.model_name())

	print("\n  three Save as")
	var at: int = 192
	for called: String in ["Copy One", "Copy Two", "Copy Three"]:
		_put("3001", 0, at)
		at += 48
		await _save_as(called)
		_record("save as \"%s\"" % called)

	print("\n  three Saves over another saved model, answered Replace it")
	var colour: int = 25
	for target: String in ["Tom's House", "Café Tower", "Rocket 2"]:
		await _bar._start_new()
		_put("3002", colour, 0)
		colour += 1
		_name(target)
		await _save_replacing()
		_record("replace \"%s\"" % target)

	print("\n  one answered with the free name offered")
	await _bar._start_new()
	_put("3002", 70, 0)
	_name("A  B")
	await _save_offered()
	_record("free name for \"A  B\" (\"%s\")" % _bar.model_name())

	print("\n  two Renames through Saved models")
	await _rename_saved("Rocket 2", "Rocket Three")
	_record("rename \"Rocket 2\" to \"Rocket Three\"")
	await _rename_saved("Copy One", "Copy Uno")
	_record("rename \"Copy One\" to \"Copy Uno\"")
	_check("20 saves made and recorded (%d)" % _saves, _saves == 20)

	print("\n  not counted: a saved model's name in other letters' case")
	await _bar._start_new()
	_put("3001", 4, 0)
	_manifest.append("## intended difference: \"tom's house\" beside \"Tom's House\"")
	var answer: Array = []
	_save_into(answer)
	if not await _until(func() -> bool: return _control(_bar, "save_name") != null):
		_check("Save asks a name", false)
	else:
		_type(_control(_bar, "save_name") as LineEdit, "tom's house")
		await _frames(2)
		var ok: Button = _control(_bar, "save_name_ok")
		if ok.disabled:
			_manifest.append("refused as typed (Save off): %s" % _under_bar())
			(_control(_bar, "save_name_cancel") as Button).pressed.emit()
		else:
			ok.pressed.emit()
			await _until(func() -> bool: return not answer.is_empty())
			_manifest.append("saved as a model of its own")
		await _frames(5)
	_list_into(_manifest)
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
		var file: FileAccess = FileAccess.open(_out.path_join("manifest.txt"), FileAccess.WRITE)
		file.store_string("\n".join(_manifest) + "\n")
		file.close()
		print("  manifest: %s" % _out.path_join("manifest.txt"))


## A new model saved by Save, its question answered [param called].
func _save_asked(called: String) -> void:
	var answer: Array = []
	_save_into(answer)
	if not _check("Save asks what to call it", await _until(func() -> bool:
			return _control(_bar, "save_name") != null)):
		return
	_type(_control(_bar, "save_name") as LineEdit, called)
	await _frames(2)
	(_control(_bar, "save_name_ok") as Button).pressed.emit()
	await _until(func() -> bool: return not answer.is_empty())
	_check("...saved as \"%s\": %s" % [called, str(answer)], answer == [true])


func _save_quiet() -> void:
	var answer: Array = []
	_save_into(answer)
	await _until(func() -> bool: return not answer.is_empty() or _control(_bar, "save_name") != null)
	_check("Save again asks nothing and saves \"%s\": %s" % [_bar.model_name(), str(answer)], answer == [true])


## File › Save as, answered [param called]: the web's question, in the app
## (the desktop's is the platform's Save dialog).
func _save_as(called: String) -> void:
	if _shell.has_method("_ask_save_as_named"):
		_shell.call("_ask_save_as_named")
	else:
		# The tree before: its question, popped up as the web's Save as does.
		(_shell.get("_save_as_name") as LineEdit).text = _bar.model_name()
		_shell.get("_save_as").call("popup_centered")
	if not _check("Save as asks", await _until(func() -> bool: return _control(_shell, "save_as_name") != null)):
		return
	_type(_control(_shell, "save_as_name") as LineEdit, called)
	await _frames(2)
	(_control(_shell, "save_as_ok") as Button).pressed.emit()
	var path: String = ModelStore.saved_path(called)
	var done: Callable = func() -> bool:
		return FileAccess.file_exists(path) and not _store.says_writing() and _bar.model_name() == called
	await _until(done)
	await _frames(5)
	_check("...saved as \"%s\"" % called, FileAccess.file_exists(path) and _bar.model_name() == called)


func _save_replacing() -> void:
	var target: String = _bar.model_name()
	var before: String = FileAccess.get_sha256(ModelStore.saved_path(target))
	var answer: Array = []
	_save_into(answer)
	if not _check("Save over \"%s\" asks, Replace it offered" % target, await _until(func() -> bool:
			return _control(_bar, "save_name_replace") != null)):
		return
	(_control(_bar, "save_name_replace") as Button).pressed.emit()
	await _until(func() -> bool: return not answer.is_empty())
	_check("...Replace it writes over \"%s\": %s" % [target, str(answer)], answer == [true]
		and FileAccess.get_sha256(ModelStore.saved_path(target)) != before)


func _save_offered() -> void:
	var answer: Array = []
	_save_into(answer)
	if not _check("Save over \"%s\" asks" % _bar.model_name(), await _until(func() -> bool:
			return _control(_bar, "save_name") != null)):
		return
	var offered: String = (_control(_bar, "save_name") as LineEdit).text
	(_control(_bar, "save_name_ok") as Button).pressed.emit()
	await _until(func() -> bool: return not answer.is_empty())
	_check("...the free name offered, \"%s\", saves it: %s" % [offered, str(answer)], answer == [true]
		and _bar.model_name() == offered and FileAccess.file_exists(ModelStore.saved_path(offered)))


func _rename_saved(from: String, to: String) -> void:
	var saved: Node = _main.get("_saved_models")
	saved.call("_ask_rename", from)
	if not _check("Rename \"%s\" asks" % from, await _until(func() -> bool:
			return _control(saved, "saved_rename_name") != null)):
		return
	_type(_control(saved, "saved_rename_name") as LineEdit, to)
	await _frames(2)
	(_control(saved, "saved_rename_ok") as Button).pressed.emit()
	await _until(func() -> bool: return FileAccess.file_exists(ModelStore.saved_path(to)))
	await _frames(10)
	_check("...renamed to \"%s\"" % to, FileAccess.file_exists(ModelStore.saved_path(to))
		and not FileAccess.file_exists(ModelStore.saved_path(from)))


## Every saved model's file now, as "name<TAB>sha256", after the save
## [param what].
func _record(what: String) -> void:
	_saves += 1
	_manifest.append("## %d %s" % [_saves, what])
	_list_into(_manifest)


func _list_into(into: PackedStringArray) -> void:
	var files: PackedStringArray = DirAccess.get_files_at(ModelStore.SAVE_DIR)
	var sorted: Array = Array(files)
	sorted.sort()
	for file: String in sorted:
		if file.get_extension() == "ldr":
			var line: String = "%s\t%s" % [file, FileAccess.get_sha256(ModelStore.SAVE_DIR + file)]
			into.append(line)
			print("    %s" % line)


# -- asks ----------------------------------------------------------------------


func _asks() -> void:
	# Two saved models to be taken: one plain, one with an é.
	for called: String in ["Asks Saved", "Café Tower"]:
		await _bar._start_new()
		_put("3001", 1, 0)
		_name(called)
		_check("a model saved as \"%s\"" % called, await _bar._on_save())
	var saved_sha: String = FileAccess.get_sha256(ModelStore.saved_path("Asks Saved"))

	print("\n  Save's question on a new model")
	await _bar._start_new()
	_put("3001", 4, 0)
	var answer: Array = []
	_save_into(answer)
	await _until(func() -> bool: return _question(_bar, "_ask_name") != null)
	var asking: Object = _question(_bar, "_ask_name")
	if not _check("Save asks what to call it", asking != null):
		return
	await _frames(4)
	var box: LineEdit = _box(asking)
	var dialog: Object = asking.get("dialog")
	_check("...the field ready to type in (focus %s), Save off while it is empty" % str(box.has_focus()),
		box.has_focus() and box.text.is_empty() and _primary(dialog).disabled)
	_one_primary(dialog, "Save's question")
	_type(box, "asks saved")
	_check("a saved model's name in other letters' case is refused under the field as typed, Save off: \"%s\""
		% _error(asking), _error(asking).contains("saved model already") and _primary(dialog).disabled)
	var offer: Button = asking.get("offer")
	_check("...the next free one offered: \"%s\"" % offer.text, offer.visible and offer.text.contains("asks saved 2"))
	_check("...and nothing written", answer.is_empty() and FileAccess.get_sha256(
		ModelStore.saved_path("Asks Saved")) == saved_sha)
	offer.pressed.emit()
	await _frames(1)
	_check("its button takes it: \"%s\", nothing said under the field, Save on" % box.text,
		box.text == "asks saved 2" and _error(asking).is_empty() and not _primary(dialog).disabled)
	_type(box, "Café Tower")
	_check("\"Café\" typed with a combining accent is refused too: \"%s\"" % _error(asking),
		_error(asking).contains("saved model already") and _primary(dialog).disabled)
	_type(box, "ASKS SAVED")
	box.text_submitted.emit(box.text)
	await _frames(3)
	_check("Return does nothing while the name will not do", _question(_bar, "_ask_name") == asking
		and answer.is_empty())
	_type(box, "Asks Fresh")
	box.text_submitted.emit(box.text)
	await _until(func() -> bool: return not answer.is_empty())
	_check("Return on a name of its own saves it: %s, \"%s\"" % [str(answer), _store.title],
		answer == [true] and FileAccess.file_exists(ModelStore.saved_path("Asks Fresh")))

	print("\n  Save as")
	_shell.call("_ask_save_as_named")
	await _until(func() -> bool: return _question(_shell, "_save_as") != null)
	asking = _question(_shell, "_save_as")
	if _check("Save as asks", asking != null):
		await _frames(4)
		box = _box(asking)
		dialog = asking.get("dialog")
		_check("...the model's name all chosen: \"%s\"" % box.get_selected_text(),
			box.text == "Asks Fresh" and box.get_selected_text() == "Asks Fresh")
		_check("...its own name is not taken from it, Save on", _error(asking).is_empty()
			and not _primary(dialog).disabled)
		_one_primary(dialog, "Save as")
		_type(box, "asks SAVED")
		_check("...another saved model's name refused as typed: \"%s\"" % _error(asking),
			_error(asking).contains("saved model already") and _primary(dialog).disabled)
		await _escape()
		_check("Escape puts it away", _question(_shell, "_save_as") == null)

	print("\n  Escape on Save's question")
	await _bar._start_new()
	_put("3001", 4, 0)
	answer.clear()
	_save_into(answer)
	await _until(func() -> bool: return _question(_bar, "_ask_name") != null)
	await _frames(3)
	await _escape()
	await _until(func() -> bool: return not answer.is_empty())
	_check("Escape puts the question away and saves nothing: %s" % str(answer), answer == [false]
		and _question(_bar, "_ask_name") == null
		and not FileAccess.file_exists(ModelStore.saved_path(ModelStore.UNTITLED)))

	print("\n  Rename a saved model")
	var saved: Node = _main.get("_saved_models")
	saved.call("_ask_rename", "Asks Saved")
	await _until(func() -> bool: return _question(saved, "_rename") != null)
	asking = _question(saved, "_rename")
	if _check("Rename asks", asking != null):
		await _frames(4)
		box = _box(asking)
		dialog = asking.get("dialog")
		_check("...its name all chosen: \"%s\"" % box.get_selected_text(), box.get_selected_text() == "Asks Saved")
		_type(box, "CAFÉ TOWER")
		_check("...another saved model's name refused as typed: \"%s\"" % _error(asking),
			_error(asking).contains("saved model already") and _primary(dialog).disabled)
		_one_primary(dialog, "Rename")
		await _escape()
		await _frames(3)
		_check("Escape renames nothing", _question(saved, "_rename") == null
			and FileAccess.get_sha256(ModelStore.saved_path("Asks Saved")) == saved_sha)

	print("\n  a sub-assembly's name")
	await _bar._start_new()
	var ids: Array = []
	for x: int in [0, 48, 96, 144]:
		ids.append(_put("3001", 1, x))
	await _frames(3)
	var verbs: Node = _main.get("_verbs")
	_select([ids[0], ids[1]])
	verbs.call("make_submodel")
	await _until(func() -> bool: return _question(verbs, "_asking_name") != null)
	asking = _question(verbs, "_asking_name")
	if _check("Make a sub-assembly asks its name", asking != null):
		await _frames(3)
		_type(_box(asking), "Wing")
		_primary(asking.get("dialog")).pressed.emit()
		await _frames(5)
		_select([ids[2], ids[3]])
		verbs.call("make_submodel")
		await _until(func() -> bool: return _question(verbs, "_asking_name") != null)
		asking = _question(verbs, "_asking_name")
		if _check("...and again", asking != null):
			await _frames(3)
			_type(_box(asking), "wing")
			_check("...another sub-assembly's name refused as typed: \"%s\"" % _error(asking),
				not _error(asking).is_empty() and _primary(asking.get("dialog")).disabled)
			_one_primary(asking.get("dialog"), "the sub-assembly's name")
			asking.get("dialog").call("close", 0)
			await _frames(5)

	print("\n  a palette entry's name")
	var bin: Node = _main.get("_bin")
	var palette: String = PartShelf.make_palette("Asks Palette")
	PartShelf.keep_assembly(palette, "Wing", "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n", 1)
	bin.call("_ask_name", "Keep as a sub-assembly", "Keep it", "Sub-assembly",
		func(_named: String) -> void: pass, palette)
	await _until(func() -> bool: return _question(bin, "_name_asker") != null)
	asking = _question(bin, "_name_asker")
	if _check("the palette asks a sub-assembly's name", asking != null):
		await _frames(3)
		_type(_box(asking), "WING")
		_check("...another entry's name refused as typed: \"%s\"" % _error(asking),
			not _error(asking).is_empty() and _primary(asking.get("dialog")).disabled)
		_one_primary(asking.get("dialog"), "the palette's name")
		asking.get("dialog").call("close", 0)
		await _frames(5)

	print("\n  a render preset's name")
	var render: Node = _main.get("_render")
	if _check("Render is there", render != null):
		# Two presets, the second chosen: its own name is its to keep, the
		# first's is taken.
		render.call("save_preset", "Asks Look")
		render.call("save_preset", "Asks Other")
		render.call("_ask_preset_name")
		await _until(func() -> bool: return _question(render, "_preset_ask") != null)
		asking = _question(render, "_preset_ask")
		if _check("Save the preset asks its name", asking != null):
			await _frames(3)
			_type(_box(asking), "asks look")
			_check("...another preset's name refused as typed: \"%s\"" % _error(asking),
				not _error(asking).is_empty() and _primary(asking.get("dialog")).disabled)
			_one_primary(asking.get("dialog"), "the preset's name")
			asking.get("dialog").call("close", 0)
			await _frames(5)

	print("\n  a step's name")
	var steps: Node = _main.get("_steps")
	if steps != null and steps.has_method("ask_step_name"):
		if _main.has_method("_toggle_steps"):
			await _main.call("_toggle_steps")
			await _frames(10)
		steps.call("ask_step_name")
		await _until(func() -> bool: return _question(steps, "_naming_question") != null, 60)
		asking = _question(steps, "_naming_question")
		if asking == null:
			print("  (not reached: no step to name in this model; steps have no taken names)")
		else:
			await _frames(3)
			_type(_box(asking), "​")
			_check("...one that draws nothing refused as typed: \"%s\"" % _error(asking),
				not _error(asking).is_empty() and _primary(asking.get("dialog")).disabled)
			_one_primary(asking.get("dialog"), "the step's name")
			asking.get("dialog").call("close", 0)
			await _frames(5)

	print("\n  what cannot be taken back")
	_bar.call("_ask_to_clear")
	await _until(func() -> bool: return _bar.get("_confirm") != null)
	var clear: Object = _bar.get("_confirm")
	if _check("Clear asks", clear != null):
		_check("...Clear it in the DangerButton role", _primary(clear).theme_type_variation == &"DangerButton")
		_one_primary(clear, "Clear")
		clear.call("close", 0)
		await _frames(5)
	saved.call("_ask_delete", "Asks Saved")
	await _until(func() -> bool: return saved.get("_confirm_delete") != null)
	var delete: Object = saved.get("_confirm_delete")
	if _check("Delete asks", delete != null):
		_check("...Delete in the DangerButton role", _primary(delete).theme_type_variation == &"DangerButton")
		delete.call("close", 0)
		await _frames(5)
	_check("...and nothing was deleted", FileAccess.file_exists(ModelStore.saved_path("Asks Saved")))
	_name("Asks Open")
	await _bar._on_save()
	_put("3003", 2, 300)
	var opened: Array = []
	_replace_into(opened)
	await _until(func() -> bool: return _bar.get("_confirm_open") != null)
	var open: Object = _bar.get("_confirm_open")
	if _check("an open over changes not saved asks", open != null):
		await _frames(2)
		var dont: Button = open.call("extra_button")
		_check("...\"%s\" in the DangerButton role, at the row's left" % dont.text,
			dont.visible and dont.theme_type_variation == &"DangerButton" and dont.get_index() == 0)
		_one_primary(open, "Save changes")
		open.call("close", 0)
		await _until(func() -> bool: return not opened.is_empty())


# -- helpers -------------------------------------------------------------------


func _has_class(called: StringName) -> bool:
	for one: Dictionary in ProjectSettings.get_global_class_list():
		if StringName(one.get("class", "")) == called:
			return true
	return false


## A name question held in [param holder]'s [param member] while it is up.
func _question(holder: Object, member: String) -> Object:
	var asking: Variant = holder.get(member)
	if asking == null or not (asking is Object) or not is_instance_valid(asking):
		return null
	return asking if (asking as Object).get("dialog") != null else null


func _box(asking: Object) -> LineEdit:
	return (asking.get("field") as Object).call("text_box")


func _error(asking: Object) -> String:
	var field: Variant = asking.get("field")
	return str((field as Object).get("error")) if field != null else ""


func _primary(dialog: Object) -> Button:
	return dialog.call("primary_button")


## One PrimaryButton at most, among the buttons shown.
func _one_primary(dialog: Object, what: String) -> void:
	var count: int = 0
	var walk: Array[Node] = [dialog as Node]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		walk.append_array(node.get_children())
		if node is Button and (node as Button).is_visible_in_tree() \
				and (node as Button).theme_type_variation == &"PrimaryButton":
			count += 1
	_check("%s has one primary at most (%d)" % [what, count], count <= 1)


func _escape() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	root.push_input(key)
	await _frames(1)
	var up := InputEventKey.new()
	up.keycode = KEY_ESCAPE
	up.physical_keycode = KEY_ESCAPE
	root.push_input(up)
	await _frames(3)


func _under_bar() -> String:
	var asking: Object = _question(_bar, "_ask_name")
	return _error(asking) if asking != null else ""


## The control a holder names [param key] now (controls_by_name), or null.
func _control(holder: Object, key: String) -> Control:
	if holder == null or not is_instance_valid(holder):
		return null
	var named: Dictionary = holder.call("controls_by_name")
	var found: Variant = named.get(key)
	if found is Control and is_instance_valid(found):
		return found
	return null


func _type(box: LineEdit, text: String) -> void:
	box.text = text
	box.text_changed.emit(text)


func _save_into(answer: Array) -> void:
	answer.append(await _bar._on_save())


func _replace_into(answer: Array) -> void:
	# In place, as a save put back from Versions… goes (beside false): with
	# document tabs on, an open beside asks nothing, its model in a tab of its
	# own (docedit8 runs this with tabs on and off).
	answer.append(await _bar.ask_to_replace("another model", null, false))


## Up to [param most] frames until [param done] holds; whether it did.
func _until(done: Callable, most: int = 240) -> bool:
	for _n: int in most:
		if done.call():
			return true
		await process_frame
	return bool(done.call())


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


## Typed into the bar, as a person names a model.
func _name(text: String) -> void:
	_bar._name.text = text
	_bar._name.text_changed.emit(text)


func _put(part: String, colour: int, x: int) -> int:
	var at := Transform3D(Basis.IDENTITY, Vector3(x, 24, 0))
	var brick_id: int = _world.add_brick(part, colour, at)
	_builder.register(brick_id, part, at)
	return brick_id


func _select(ids: Array) -> void:
	_builder.clear_selection()
	for brick_id: Variant in ids:
		_builder.selection[int(brick_id)] = true
	_builder.selection_changed.emit(_builder.selection.size())
