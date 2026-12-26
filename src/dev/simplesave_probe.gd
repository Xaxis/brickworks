## simplesave: an independent review's attacks on appwalk2 (Simple's own Save
## and Share, Simple over the untouched example car begins its own plate,
## Start in Simple on a touch screen's first screen). Headless (a CPU slot):
## the layer's own calls stand for a finger, as simplereview3-5 do.
##
##   godot --headless --path . --script src/dev/simplesave_probe.gd -- --headless-ok
##   tools/probe.sh simplesave_probe -- --headless-ok [--desktop] [--case=bytes,dialog,share,car,welcome]
##   tools/probe.sh simplesave_probe -- --headless-ok --boot=full --case=restart
##
## --case= (all when not said):
##   bytes   five models (a save of the person's, an OMR file with bracket
##           metas, a file opened from outside the saves, a set opened as the
##           library opens it, a model copied from the site): Save pressed in
##           Simple writes the same files with the same bytes as Ctrl+S in
##           Full, and an unedited save of the person's own file is byte for
##           byte; nothing written over another file.
##   dialog  a new model in Simple, Save: an empty name, the name of an
##           existing save, Cancel, a second press while it asks, Enter twice.
##   share   Share in Simple: the panel opens on the model on the screen, also
##           after a Save as in Full.
##   car     the example car as a first visit opens it, then one touch each
##           (none, painted, moved, painted then undone, put then undone, a
##           view kept, renamed, a model opened over it the bar's way), then
##           Simple: kept or Simple's own plate, asked or not, Undo after, and
##           the unsaved state after.
##   welcome Simple chosen over a saved model of the person's, and over one
##           with unsaved work, as a person chooses it now (More's Simple mode
##           on a phone, the bar's switch on a desktop, which is the welcome's
##           own Simple | Full): the model and its changes stay, nothing asked.
## Save in Simple is pressed where a person finds it: the unsaved dot, else
## More's Save on a phone, Ctrl+S on a desktop.
##   restart (--boot=full: the app started in Full, as a first visit's car)
##           the car left untouched, autosave on: is it written; started
##           again (a probe skips the start's restore, so it is run as the
##           start runs it: ModelStore.restore_fetched, the car's flag at its
##           default) and Simple: the car or Simple's plate. Then built in
##           Simple and left unsaved (a kill: nothing but the autosave), the
##           start's restore again: the bricks back, in Simple; saved twice
##           from Simple: Versions.
## Exits non-zero when a check fails: a FAIL is a finding.
extends "res://src/dev/simplereview5_probe.gd"

const CAR := "res://models/car.ldr"
const SS_HOUSE := "res://tests/fixtures/docs/simple_house.ldr"
const OMR := "res://vendor/omr/files/6054-1.mpd"

func _run() -> void:
	if OS.get_cmdline_user_args().has("--boot=full"):
		await _boot("full")
		_cases = ["restart"]
		print("\n== restart")
		await _case_restart()
		print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
		quit(1 if _failures else 0)
		return
	if not await _start("bytes,dialog,share,car,welcome"):
		return
	for one: String in ["bytes", "dialog", "share", "car", "welcome"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"bytes":
				await _case_bytes()
			"dialog":
				await _case_dialog()
			"share":
				await _case_share()
			"car":
				await _case_car()
			"welcome":
				await _case_welcome()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _probe_name() -> String:
	return "simplesave_probe"


func _bar() -> ModelBar:
	return _main.get("_bar")


## New's question, if it is up, put away unanswered (as Escape would).
func _put_new_away() -> void:
	var ask: BwDialog = _bar().get("_confirm_new")
	if ask != null:
		ask.close(BwDialog.Result.DISMISSED)


# -- the saves folder ------------------------------------------------------------------


## Every file under the saves folder (and the one outside it, [param outside]),
## its md5: what a save wrote.
func _saves_now(outside: String = "") -> Dictionary:
	var out: Dictionary = {}
	_walk_saves(ProjectSettings.globalize_path(ModelStore.SAVE_DIR), "", out)
	if not outside.is_empty() and FileAccess.file_exists(outside):
		out["<outside>"] = FileAccess.get_md5(outside)
	return out


func _walk_saves(dir: String, rel: String, out: Dictionary) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for file: String in DirAccess.get_files_at(dir):
		out[rel + file] = FileAccess.get_md5(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		# A version's file is named by its time: counted, not compared.
		if sub.to_lower().contains("version"):
			out[rel + sub + "/"] = "%d files" % DirAccess.get_files_at(dir.path_join(sub)).size()
			continue
		_walk_saves(dir.path_join(sub), rel + sub + "/", out)


func _empty_saves() -> void:
	var root_dir: String = ProjectSettings.globalize_path(ModelStore.SAVE_DIR)
	_remove_under(root_dir)
	DirAccess.make_dir_recursive_absolute(root_dir)


func _remove_under(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for file: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		_remove_under(dir.path_join(sub))
		DirAccess.remove_absolute(dir.path_join(sub))


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(text)
	out.close()


## Whatever question a save puts up answered: a new model's name [param name],
## a taken name's question with the next free one offered. Waits for the save.
func _answer_saves(name: String) -> Array:
	var said: Array = []
	var bar: ModelBar = _bar()
	for _n: int in 240:
		await process_frame
		var ask: NameQuestion = bar.get("_ask_name")
		if ask != null and ask.dialog != null:
			var field: LineEdit = ask.field.text_box()
			# Save's own question (no Replace) takes the name; a taken name's
			# keeps the free one it offers.
			if ask.replace_words.is_empty():
				field.text = name
				field.text_changed.emit(name)
			said.append(ask.dialog.message)
			var dialog: BwDialog = ask.dialog
			if not dialog.primary_button().disabled:
				dialog.primary_button().pressed.emit()
			await _frames(4)
			var still: NameQuestion = bar.get("_ask_name")
			if still != null and still.dialog != null:
				said.append("still asking: " + still.field.error)
				still.dialog.close(BwDialog.Result.DISMISSED)
				break
		if (ask == null or ask.dialog == null) and Working.asking == 0 and _n > 30:
			break
	await _frames(20)
	return said


# -- bytes -----------------------------------------------------------------------------


func _case_bytes() -> void:
	var house: String = FileAccess.get_file_as_string(SS_HOUSE)
	var omr: String = FileAccess.get_file_as_string(OMR)
	var outside: String = OS.get_user_data_dir().path_join("elsewhere/ss_outside.ldr")
	for kind: String in ["own", "omr", "outside", "set", "site"]:
		var arms: Dictionary = {}
		for arm: String in ["full", "simple"]:
			await _to_full()
			_empty_saves()
			_write(ModelStore.SAVE_DIR + "Kept already.ldr", house)
			var original: String = ""
			match kind:
				"own":
					original = ModelStore.SAVE_DIR + "ss_own.ldr"
					_write(original, house)
					await _open(original)
				"omr":
					original = ModelStore.SAVE_DIR + "ss_omr.mpd"
					_write(original, omr)
					await _open(original)
				"outside":
					original = outside
					_write(original, house)
					await _open(ProjectSettings.globalize_path(original))
				"set":
					_main.call("clear_model")
					await _frames(3)
					var got: Dictionary = await _bar().open_text_with_progress(omr, "6054-1 Fort Legoredo")
					_bar().opened.emit(int(got["placed"]))
					await _frames(30)
				"site":
					_main.call("clear_model")
					await _frames(3)
					var copy: Dictionary = await _store.open_text_fetched(Builder.carry(),house, "Kept already")
					_store.remixed_from = "abc123"
					_bar().opened.emit(int(copy["placed"]))
					await _frames(30)
			_builder.forget_history()
			var before: Dictionary = _saves_now(outside)
			var text_before: String = FileAccess.get_file_as_string(original) if not original.is_empty() else ""
			var said: Array = []
			if arm == "simple":
				await _to_simple()
				var how: String = await _press_save()
				if how.begins_with("no "):
					said.append(how)
			else:
				_shell().run("save")
			said.append_array(await _answer_saves("Answered"))
			var after: Dictionary = _saves_now(outside)
			var changed: Dictionary = {}
			for file: String in after:
				if before.get(file) != after[file]:
					changed[file] = after[file]
			for file: String in before:
				if not after.has(file):
					changed[file] = "removed"
			arms[arm] = {"changed": changed, "said": said, "title": _store.title,
				"unsaved": _store.has_unsaved_work(),
				"same": not original.is_empty() and FileAccess.get_file_as_string(original) == text_before}
			_note2("%s, %s: changed %s, title \"%s\", unsaved %s, asked %s, the file it came from byte for byte %s"
				% [kind, arm, str(changed), _store.title, str(_store.has_unsaved_work()), str(said),
				str(arms[arm]["same"])])
		var full: Dictionary = arms["full"]
		var simple: Dictionary = arms["simple"]
		_check("%s: Simple's Save wrote what Full's Save wrote (%s / %s), same title (%s / %s), same unsaved (%s / %s)"
			% [kind, str(full["changed"]), str(simple["changed"]), full["title"], simple["title"],
			str(full["unsaved"]), str(simple["unsaved"])],
			str(full["changed"]) == str(simple["changed"]) and full["title"] == simple["title"]
			and full["unsaved"] == simple["unsaved"])
		_check("%s: \"Kept already.ldr\" (another save of the same name for site) never written over in Simple"
			% kind, not (simple["changed"] as Dictionary).has("Kept already.ldr"))
		# Someone else's file, and one outside the saved models: left byte for
		# byte. Not the app's own model (ss_own.ldr, "0 Author: Brickworks"),
		# which every Save writes whole, its plan's steps and floor with it, in
		# Full as in Simple (the check above): passed only while Simple found no
		# Save to press (More's rows became tiles, bd58e69a0).
		if kind in ["omr", "outside"]:
			_check("%s: unedited, Simple's Save left the file it came from byte for byte" % kind,
				bool(simple["same"]))
	await _to_full()
	_empty_saves()


## Save pressed in Simple where a person finds it now: the unsaved dot, which
## is Save in both modes while the model has changes (studio3: the phone's top
## bar's, the desktop tab's); with none, a phone's More, whose first rows hold
## Save, and a desktop's Ctrl+S. Simple's own Save button, which floated over
## the model, went (uxaudit3, item 9), and with nothing changed the dot is not
## there: the five unedited models found no Save to press. What it pressed;
## "no ..." where it found none.
func _press_save() -> String:
	if await _press_button("save"):
		return "the dot"
	if _phone == null:
		_shell().run("save")
		await _frames(4)
		return "Ctrl+S"
	_phone.call("_chose", "more")
	await _frames(10)
	# More is a grid of tiles since bd58e69a0 (12-09): Save is the tile the
	# phone names "phone_quick_save" (its node "tile_save", no "quick_save").
	var row: Button = _phone.call("controls_by_name").get("phone_quick_save") as Button
	if row == null or not row.is_visible_in_tree() or row.disabled:
		var why: String = "no Save in Simple: no dot, and More %s" % ("without Save" if row == null
			else "with Save %s" % ("greyed" if row.disabled else "out of sight"))
		_phone.call("_chose", "more")
		await _frames(4)
		return why
	if DisplayServer.get_name() == "headless":
		row.pressed.emit()
	else:
		await _tap_at(row.get_global_rect().get_center())
	await _frames(4)
	return "More's Save"


# -- dialog ----------------------------------------------------------------------------


func _new_in_simple(bricks: int) -> void:
	await _to_full()
	_main.call("clear_model")
	await _frames(3)
	_bar().call("_start_new")
	await _frames(4)
	await _to_simple()
	var room: Rect2 = _simple.call("model_room", root.get_visible_rect()) as Rect2
	var middle: Vector2 = room.get_center()
	for k: int in bricks:
		await _put("3001", 4, middle + Vector2(0.0, room.size.y * 0.08 * k))
		_simple.call("_put_hand_away")
		await _frames(4)


func _case_dialog() -> void:
	_empty_saves()
	var house: String = FileAccess.get_file_as_string(SS_HOUSE)
	_write(ModelStore.SAVE_DIR + "Taken.ldr", house)
	var taken_md5: String = FileAccess.get_md5(ModelStore.SAVE_DIR + "Taken.ldr")
	await _new_in_simple(2)
	var built: int = _plain_ids().size()
	var bar: ModelBar = _bar()
	_check("two bricks put down in Simple (%d)" % built, built >= 1)
	var before: Dictionary = _saves_now()
	await _press_button("save")
	await _frames(6)
	# Save's name question (NameQuestion, a BwDialog): it holds the window, so
	# a touch on Simple behind it reaches nothing.
	var ask: NameQuestion = bar.get("_ask_name")
	var asking: Callable = func() -> bool:
		var now: NameQuestion = bar.get("_ask_name")
		return now != null and now.dialog != null
	_check("Save asks the name (a BwDialog over the window: %s)"
		% str(ask != null and BwDialog.newest() == ask.dialog), asking.call())
	if not asking.call():
		return
	var field: LineEdit = ask.field.text_box()
	var save: Button = ask.dialog.primary_button()
	# An empty name.
	field.text = "   "
	field.text_changed.emit(field.text)
	await _frames(4)
	_check("an empty name: still asking, Save off, nothing written",
		asking.call() and save.disabled and _saves_now() == before)
	# A saved model's name.
	field.text = "Taken"
	field.text_changed.emit(field.text)
	await _frames(4)
	_check("an existing save's name: said under the field before any press (\"%s\"), Save off, Taken.ldr as it was"
		% ask.field.error, asking.call() and save.disabled and ask.field.error.contains("is a saved model already")
		and FileAccess.get_md5(ModelStore.SAVE_DIR + "Taken.ldr") == taken_md5
		and _saves_now() == before)
	# A second press of Simple's Save while it asks.
	var said_before: String = str(bar.get("_said")) if "_said" in bar else ""
	await _press_button("save")
	await _frames(6)
	_note2("second press while asking: dialog %s, the bar says \"%s\" (was \"%s\")"
		% ["up" if asking.call() else "gone", str(bar.get("_said")) if "_said" in bar else "?", said_before])
	_check("a second press while it asks: still asking, nothing written", asking.call() and _saves_now() == before)
	# Cancel.
	ask.dialog.secondary_button().pressed.emit()
	await _frames(6)
	_check("Cancel: gone, nothing written, still Untitled with unsaved work (%s), still in Simple"
		% str(_store.has_unsaved_work()), not asking.call() and _saves_now() == before
		and _store.title == ModelStore.UNTITLED and _store.has_unsaved_work()
		and StringName(_main.call("controls_layer")) == &"simple")
	# Enter twice, in one frame and in the next.
	await _press_button("save")
	await _frames(6)
	ask = bar.get("_ask_name")
	_check("Save asks again", asking.call())
	if not asking.call():
		return
	field = ask.field.text_box()
	field.text = "Twice"
	field.text_changed.emit("Twice")
	field.text_submitted.emit("Twice")
	field.text_submitted.emit("Twice")
	await process_frame
	# The question is gone once answered and its field with it (a BwDialog
	# frees itself as it closes): an Enter in the next frame has no field
	# to land in, where the stock dialog's hidden field still took it.
	if is_instance_valid(field):
		field.text_submitted.emit("Twice")
	await _frames(30)
	var now: Dictionary = _saves_now()
	var made: Array = []
	for file: String in now:
		if not before.has(file):
			made.append(file)
	_check("Enter three times: one save \"Twice.ldr\" (%s), named Twice (\"%s\"), no unsaved work (%s), dialog gone"
		% [str(made), _store.title, str(_store.has_unsaved_work())],
		made == ["Twice.ldr"] and _store.title == "Twice" and not _store.has_unsaved_work() and not asking.call())
	# Then Save again with nothing new: no question, the same bytes.
	var md5: String = FileAccess.get_md5(ModelStore.SAVE_DIR + "Twice.ldr")
	await _press_button("save")
	await _frames(20)
	_check("Save again, nothing changed: not asked, Twice.ldr byte for byte",
		not asking.call() and FileAccess.get_md5(ModelStore.SAVE_DIR + "Twice.ldr") == md5)
	# Reopened: every part as the world had it.
	var parts: Array = _parts_now()
	await _open(ModelStore.SAVE_DIR + "Twice.ldr")
	_check("reopened Twice.ldr: every part as Simple had it (%d)" % parts.size(), _parts_now() == parts)
	_empty_saves()


# -- share -----------------------------------------------------------------------------


func _case_share() -> void:
	_empty_saves()
	await _new_in_simple(2)
	await _press_button("save")
	await _answer_saves("Shared one")
	var panel: Control = null
	await _press_button("share")
	for _n: int in 120:
		await process_frame
		panel = _main.get("_share_panel_made") as Control
		if panel != null and panel.visible:
			break
	var name_field: LineEdit = panel.get("_name") if panel != null else null
	_check("Share in Simple: the panel open on \"%s\" (shown for model %s, now %s)"
		% [name_field.text if name_field != null else "?", str(panel.get("_shown_for")) if panel != null else "?",
		str(_store.model_now())], panel != null and panel.visible and name_field != null
		and name_field.text == "Shared one" and int(panel.get("_shown_for")) == _store.model_now())
	# A second press is Share's toggle: shut.
	await _press_button("share")
	await _frames(6)
	_note2("Share pressed again: panel %s" % ("open" if panel.visible else "shut"))
	panel.visible = false
	# Save as in Full, back to Simple, Share.
	await _to_full()
	var shell: Shell = _shell()
	shell.call("_save_named", "Copy of shared")
	await _frames(30)
	await _to_simple()
	await _press_button("share")
	await _frames(20)
	_check("after Save as in Full: Share in Simple on \"%s\" (title \"%s\")"
		% [name_field.text, _store.title], panel.visible and name_field.text == _store.title
		and _store.title == "Copy of shared" and int(panel.get("_shown_for")) == _store.model_now())
	panel.visible = false
	_empty_saves()


# -- car -------------------------------------------------------------------------------


## The car as _maybe_start opens it, flag and all, in Full.
func _car_fresh() -> void:
	await _to_full()
	_put_new_away()
	_main.call("clear_model")
	await _frames(3)
	# By its res:// path, as Main.SAMPLE_MODEL: the store calls it an example
	# (ModelStore.example) only so.
	_main.set("_sample_untouched", int(_main.call("_open", CAR)) > 0)
	for _n: int in 600:
		await process_frame
		if not _store.laying and _store.awaited.is_empty():
			break
	await _frames(20)
	_builder.clear_selection()


func _case_car() -> void:
	var touches: Array = ["none", "camera", "painted", "moved", "painted, undone", "put, undone",
		"a view kept", "renamed", "opened over it", "opened, not yet said"]
	for touch: String in touches:
		await _car_fresh()
		var car: Array = _parts_now()
		var car_n: int = car.size()
		var ids: Array = _plain_ids()
		match touch:
			"camera":
				(_camera as CadCamera).turn_by_drag(Vector2(120.0, 40.0))
				await _frames(4)
			"painted":
				_builder.paint_brick(int(ids[3]), 14)
			"moved":
				# The first part that will go 400 LDU up, into the air over the car.
				# The world's y is up (a tyre's middle stands at 18): -400 went
				# through the floor, refused for every part, so "moved" never
				# moved anything (simplestart2).
				for id: Variant in ids:
					_builder.clear_selection()
					_builder.select_brick(int(id), false)
					if _builder.move_selection_by(Vector3(0.0, 400.0, 0.0)) > 0:
						break
				_builder.clear_selection()
			"painted, undone":
				_builder.paint_brick(int(ids[3]), 14)
				await _frames(2)
				_undo_full()
			"put, undone":
				var at := Transform3D(Basis.IDENTITY, Vector3(400.0, 0.0, 400.0))
				_builder.put_part("3001", 4, at)
				await _frames(2)
				_undo_full()
			"a view kept":
				_shell().saved_views().save_now("From the front")
			"renamed":
				var name_edit: LineEdit = _bar().get("_name")
				name_edit.text = "My red car"
				name_edit.text_changed.emit("My red car")
			"opened over it", "opened, not yet said":
				# As every open but Main._open: the bar's open, then opened
				# (ModelBar._import, the library, a session's open_model).
				# Together's join (together.gd 645..671) says opened only once
				# the parts on their way are down, up to 90 s later.
				var got: Dictionary = await _bar().open_text_with_progress(
					FileAccess.get_file_as_string(SS_HOUSE), "A house opened")
				if touch == "opened over it":
					_bar().opened.emit(int(got["placed"]))
				_note2("%s: placed %d, flag %s" % [touch, int(got["placed"]),
					str(_main.get("_sample_untouched"))])
		await _frames(6)
		var had: Array = _parts_now()
		var title: String = _store.title
		var flag: bool = bool(_main.get("_sample_untouched"))
		var depth: int = _builder.history_depth()
		var redo: int = (_builder.get("_redo") as Array).size()
		var unsaved_before: bool = _store.has_unsaved_work()
		_main.call("use_controls", &"simple")
		await _frames(10)
		var ask: BwDialog = _bar().get("_confirm_new")
		var asked: bool = ask != null
		var now: Array = _parts_now()
		var outcome: String = "kept" if now == had else ("plate" if now.is_empty() else "changed (%d)" % now.size())
		var unsaved_after: bool = _store.has_unsaved_work()
		var title_after: String = _store.title
		var can_undo: bool = _shell().can("undo")
		var can_redo: bool = _shell().can("redo")
		if not asked:
			_shell().run("undo")
			await _frames(6)
		var after_undo: Array = _parts_now()
		_note2("%s: car %d parts, had %d \"%s\" (flag %s, undo %d, redo %d, unsaved %s) -> %s \"%s\", asked %s%s, unsaved %s, undo %s redo %s; after Undo %d parts"
			% [touch, car_n, had.size(), title, str(flag), depth, redo, str(unsaved_before), outcome, title_after,
			str(asked), (" (\"" + ask.message + "\")") if asked else "", str(unsaved_after), str(can_undo),
			str(can_redo), after_undo.size()])
		var undo_ok: bool = asked or after_undo == now
		match touch:
			"none", "camera":
				_check("car, %s: Simple's own plate, nothing asked, Undo leaves it, no unsaved work" % touch,
					outcome == "plate" and not asked and undo_ok and not unsaved_after
					and title_after == ModelStore.UNTITLED)
			"painted", "moved", "put, undone", "opened over it", "opened, not yet said":
				_check("car, %s: kept as it was, nothing asked (%s, asked %s)" % [touch, outcome, str(asked)],
					outcome == "kept" and not asked and title_after == title)
			"painted, undone":
				_check("car, %s: its Redo not thrown away unasked (%s, redo %d before)" % [touch, outcome, redo],
					outcome == "kept" or redo == 0)
			"a view kept":
				_check("car, %s: kept, nothing asked (%s, asked %s)" % [touch, outcome, str(asked)],
					outcome == "kept" and not asked)
			"renamed":
				_check("car, %s: the name typed kept (\"%s\" -> \"%s\", %s)" % [touch, title, title_after, outcome],
					title_after == title)
		_put_new_away()
		await _frames(4)
	await _to_full()


# -- welcome ---------------------------------------------------------------------------


## Simple chosen over a model of the person's, the way a person chooses it now.
## StudioStart's Start in Simple (begin_simple), a new start that asked over
## unsaved work, went with its first-visit card (6ec7c2b50): the welcome a
## first visit meets offers Simple or Full at its foot, which is the app bar's
## switch (Main.use_controls), and over a model of the person's the switch is
## the way in: More's Simple mode on a phone, the bar's Simple | Full on a
## desktop. A switch of controls starts nothing new, so over a saved model and
## over unsaved work alike the model stays, its changes kept, nothing asked
## (simplesave F5: a saved model was put away for a plate unasked).
func _case_welcome() -> void:
	_empty_saves()
	for unsaved: bool in [false, true]:
		await _to_full()
		_put_new_away()
		var path: String = ModelStore.SAVE_DIR + "Mine.ldr"
		_write(path, FileAccess.get_file_as_string(SS_HOUSE))
		await _open(path)
		_builder.forget_history()
		if unsaved:
			_builder.paint_brick(int(_plain_ids()[0]), 14)
		await _frames(4)
		var had: Array = _parts_now()
		var how: String = await _choose_simple()
		await _frames(10)
		var asked: bool = _bar().get("_confirm_new") != null
		var now: Array = _parts_now()
		var layer: String = str(_main.call("controls_layer"))
		_note2("Simple by %s over Mine (%s): %s, \"%s\", asked %s, unsaved %s, layer %s" % [how,
			"unsaved" if unsaved else "saved", "kept" if now == had else ("a new plate" if now.is_empty()
			else "changed"), _store.title, str(asked), str(_store.has_unsaved_work()), layer])
		if unsaved:
			_check("Simple chosen over a model with unsaved work (%s): in Simple, the model and its change kept, nothing asked"
				% how, layer == "simple" and now == had and _store.has_unsaved_work() and not asked)
		else:
			_check("Simple chosen over the person's saved model (%s): in Simple, the model stays on the screen (%s), nothing asked"
				% [how, "kept" if now == had else "put away for a new plate, unasked"],
				layer == "simple" and now == had and not asked)
		_put_new_away()
		await _frames(4)
	await _to_full()
	_empty_saves()


## Simple chosen from Full as a person chooses it: More's Simple mode on a
## phone (its first rows), the bar's switch on a desktop. What it pressed.
func _choose_simple() -> String:
	if _phone != null:
		_phone.call("_chose", "more")
		await _frames(10)
		# Simple is More's tile "phone_quick_simple_mode" since bd58e69a0.
		var row: Button = _phone.call("controls_by_name").get("phone_quick_simple_mode") as Button
		if row != null and row.is_visible_in_tree() and not row.disabled:
			if DisplayServer.get_name() == "headless":
				row.pressed.emit()
			else:
				await _tap_at(row.get_global_rect().get_center())
			await _frames(6)
			await _settle()
			return "More's Simple mode"
		_phone.call("_chose", "more")
		await _frames(4)
		return "nothing: no Simple mode in More"
	var named: Dictionary = _bar().controls_by_name()
	var simple: Button = named.get("controls_simple") as Button
	if simple != null and simple.is_visible_in_tree():
		if DisplayServer.get_name() == "headless":
			simple.pressed.emit()
		else:
			await _tap_at(simple.get_global_rect().get_center())
		await _frames(6)
		await _settle()
		return "the bar's Simple"
	return "nothing: no Simple on the bar"



# -- restart ---------------------------------------------------------------------------


## The app as simplereview3's _start makes it, with [param controls] the
## device's: "full" for a first visit's car in Full.
func _boot(controls: String) -> bool:
	_args()
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Phone._on = 0 if _desktop else 1
	Phone._wide = _tablet
	ShellPrefs.put("controls", controls)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_phone = _main.get("_phone")
	_camera = _main.get("_camera")
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_verbs = _main.get("_verbs")
	_store = _main.get("_store")
	_library = _main.get("_library")
	for _n: int in 600:
		await process_frame
		if not _store.laying and _store.awaited.is_empty():
			break
	await _frames(20)
	var window: Vector2 = root.get_visible_rect().size
	_size = "%dx%d" % [window.x, window.y]
	print("%s: headless, booted in %s, the root's room %s, %s" % [_probe_name(), controls, _size,
		"desktop" if _desktop else "phone"])
	return true


func _autosave_says() -> String:
	var path: String = ModelStore.autosave()
	if not FileAccess.file_exists(path):
		return "no autosave"
	var text: String = FileAccess.get_file_as_string(path)
	return "autosave of %d bytes (\"%s\")" % [text.length(), text.get_slice("\n", 0).left(50)]


## Waited for the autosave as the app waits (ModelStore.AUTOSAVE_DELAY_MS).
func _autosave_wait() -> void:
	for _n: int in 45:
		await create_timer(0.1).timeout


## The start's own restore (Main._ready: restore_fetched, the car's flag
## at its default), the autosave kept from being written meanwhile.
func _start_again() -> int:
	_store.keeps = false
	_main.call("clear_model")
	await _frames(3)
	_main.set("_sample_untouched", false)
	var placed: int = await _store.restore_fetched()
	for _n: int in 600:
		await process_frame
		if not _store.laying and _store.awaited.is_empty():
			break
	_bar().opened.emit(placed)
	_store.listen()
	await _frames(20)
	_store.keeps = true
	return placed


func _case_restart() -> void:
	var flag: bool = bool(_main.get("_sample_untouched"))
	var car: Array = _parts_now()
	_note2("first visit in Full: %d parts, \"%s\", car flag %s, layer %s, %s" % [car.size(), _store.title,
		str(flag), str(_main.call("controls_layer")), _autosave_says()])
	# The car as _ready opened it (before the store listened), the autosave on.
	_store.keeps = true
	await _autosave_wait()
	var after_ready: String = _autosave_says()
	# And as _maybe_start opens it for a signed-in account with none.
	await _car_fresh()
	_store.keeps = true
	await _autosave_wait()
	var after_start: String = _autosave_says()
	_note2("untouched car, autosave on: as _ready opens it %s; as _maybe_start opens it %s"
		% [after_ready, after_start])
	if FileAccess.file_exists(ModelStore.autosave()):
		var placed: int = await _start_again()
		var had: Array = _parts_now()
		_note2("started again: %d placed, %d parts, \"%s\", example %s, car flag %s, unsaved %s" % [placed,
			had.size(), _store.title, str(_store.get("example")), str(_main.get("_sample_untouched")),
			str(_store.has_unsaved_work())])
		_main.call("use_controls", &"simple")
		await _frames(10)
		var now: Array = _parts_now()
		var asked: bool = _bar().get("_confirm_new") != null
		_check("the untouched car back from the autosave, then Simple: Simple's own plate, as on the first visit (%s, asked %s, \"%s\")"
			% ["the car kept on its own plate" if now == had and not had.is_empty()
			else ("plate" if now.is_empty() else "changed"), str(asked), _store.title],
			now.is_empty() and not asked)
		_put_new_away()
	else:
		_check("the untouched car is never written to the autosave (so it never comes back as the person's)", true)
	# Built in Simple, unsaved, then the start's restore: the bricks back.
	await _to_full()
	_store.keeps = true
	_main.call("clear_model")
	await _frames(3)
	await _to_simple()
	# Made on the first switch (Main.use_controls): booted in Full, none yet.
	_simple = _main.get("_simple")
	var room: Rect2 = _simple.call("model_room", root.get_visible_rect()) as Rect2
	for k: int in 2:
		await _put("3001", 4, room.get_center() + Vector2(0.0, room.size.y * 0.08 * k))
		_simple.call("_put_hand_away")
		await _frames(4)
	var built: Array = _parts_now()
	await _autosave_wait()
	_note2("built %d in Simple, unsaved %s, %s" % [built.size(), str(_store.has_unsaved_work()), _autosave_says()])
	await _start_again()
	var back: Array = _parts_now()
	_check("after a kill: the bricks built in Simple back (%d of %d), in Simple (%s), unsaved %s"
		% [back.size(), built.size(), str(_main.call("controls_layer")), str(_store.has_unsaved_work())],
		back == built and not built.is_empty() and StringName(_main.call("controls_layer")) == &"simple"
		and _store.has_unsaved_work())
	# Saved twice from Simple: Versions.
	_empty_saves()
	await _press_button("save")
	await _answer_saves("Kept twice")
	await _put("3003", 1, room.get_center() + Vector2(room.size.x * 0.15, 0.0))
	_simple.call("_put_hand_away")
	await _frames(4)
	await _press_button("save")
	await _frames(30)
	var versions: Array = _store.versions()
	_check("saved twice from Simple: \"%s\", no unsaved work (%s), %d version(s) kept"
		% [_store.title, str(_store.has_unsaved_work()), versions.size()],
		_store.title == "Kept twice" and not _store.has_unsaved_work() and versions.size() >= 1)
	_empty_saves()
