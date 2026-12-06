extends SceneTree
## sectrev2: an independent review's attacks on sectout (ce3eb1c15): with a
## section broken out, the writers and Copy read the model as built.
##
##   godot --headless --path . --script src/dev/sectrev2_probe.gd
##   ... -- --phase=two,nested,edits,clip,cost  (all by default)  --keep=DIR
##
## two: two sections out at once, every writer against both put back.
## nested: a section out inside a sub-model, every writer against it put back.
## edits: while one is out, a part of it moved, a part added to it, a part of
##   it deleted and undone, a part of it duplicated beside (as shown), and a
##   part put where one of it goes: the home each edit implies is the one
##   written, Put back lands every part there, and the writes match.
## clip: Copy of the section's parts alone and of a selection across it while
##   out, against the same Copy with it put back (the LDraw for LDCad, another
##   tab's copy, the frames carried).
## cost: Orthanc: ModelSize.of_model after an edit (the status bar's, every
##   change) and copy_paced's longest frame, none out against one out. Runs
##   on pre261 too (no new method called by name).

var _failures: int = 0
var _notes: Array = []
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _ui: SectionsUi
var _sections: Sections
var _out: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _arg(name: String, fallback: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name):
			return arg.get_slice("=", 1)
	return fallback


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_shell = _main.get("_shell")
	_ui = _shell.sections
	_sections = _ui.sections
	_out = _arg("keep", OS.get_user_data_dir().path_join("sectrev2_probe"))
	DirAccess.make_dir_recursive_absolute(_out)
	(_main.get("_exports") as Exports).folder = _out
	var phases: PackedStringArray = _arg("phase", "two,nested,edits,clip,cost").split(",", false)
	var cars: String = _read("res://src/dev/fixtures/cf3_cars.mpd")
	var nested_own: String = _read("res://tests/fixtures/steps/nested_own.ldr")
	var m21016: String = _read("res://vendor/omr/files/21016-1.mpd")
	var m10179: String = _read("res://vendor/omr/files/10179-1.mpd")
	if phases.has("two"):
		await _many("cf3_cars", cars, false, 2, false)
		await _many("21016-1", m21016, true, 2, false)
		await _many("10179-1", m10179, true, 2, false)
	if phases.has("nested"):
		# 21016-1's sections, accepted, are none inside another: it has no
		# nested one to break out (it failed "1 section broke out ()" on
		# every tree). nested_own's Outer holds its own.
		await _many("nested_own", nested_own, false, 1, true)
		await _many("10179-1", m10179, true, 1, true)
	if phases.has("edits"):
		for edit: String in _arg("edits", "move_one,move_whole,add,delete_undo,duplicate,fill").split(",", false):
			await _edit("nested_own", nested_own, false, edit)
			await _edit("21016-1", m21016, true, edit)
	if phases.has("clip"):
		await _clip("nested_own", nested_own, false)
		await _clip("21016-1", m21016, true)
		await _clip("10179-1", m10179, true)
	if phases.has("cars"):
		# Which of two copies of one definition out writes the lights moved:
		# each alone, then both.
		for chosen: Array in [["Car#1"], ["Car#2"], ["Car#1", "Car#2"], ["Car#2", "Car#1"]]:
			await _these("cf3_cars", cars, false, chosen, false)
	if phases.has("order"):
		# Two sections out, put back in the order they came out, and in the
		# other order.
		await _these("21016-1", m21016, true, ["Base#1", "Middle#1"], false)
		await _these("21016-1", m21016, true, ["Base#1", "Middle#1"], true)
	if phases.has("cost"):
		await _cost("orthanc", _read("res://models/orthanc.ldr"))
	print("")
	for note: String in _notes:
		print("note: %s" % note)
	print("sectrev2: %s" % ("0 FAILED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


static func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _open(text: String, name: String, accept: bool) -> void:
	_main.call("clear_model")
	await process_frame
	_store.open_text(text, name)
	for _n: int in 10:
		await process_frame
	if accept:
		_shell.assemblies.changed.emit()
		await _ui.suggest()
		_ui.accept()
		_main.call("_on_model_edited")
		for _n: int in 5:
			await process_frame
	_store.title = name


func _edited() -> void:
	_main.call("_on_model_edited")
	for _n: int in 3:
		await process_frame


## Break out [param count] sections that do not hold each other: top-level
## ones (accepted sections first), or with [param nested] ones inside a
## sub-model ("A/B"). The paths broken out.
func _break(count: int, nested: bool) -> Array:
	var paths: Array = []
	if nested:
		for path: String in _shell.assemblies.paths():
			if path.contains("/"):
				paths.append(path)
	else:
		for one: Dictionary in _sections.sections():
			paths.append(str(one["path"]))
		for path: String in _shell.assemblies.paths():
			if not path.contains("/") and not paths.has(path):
				paths.append(path)
	var out: Array = []
	for path: String in paths:
		if out.size() >= count:
			break
		var clash: bool = false
		for other: String in out:
			if Assemblies.within(path, other) or Assemblies.within(other, path):
				clash = true
		if clash:
			continue
		var said: Dictionary = _sections.break_out(path)
		if bool(said.get("ok", false)):
			out.append(path)
	return out


## Put back every section out. The words of any refused.
func _put_all_back() -> String:
	var refused: String = ""
	for kept: String in _world.broken_out.keys():
		var said: Dictionary = _sections.put_back(kept)
		if not bool(said.get("ok", false)):
			refused += str(said.get("words", "")) + "; "
	return refused


## Each part's place in the model as built: id -> Transform3D.
func _homes() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		out[brick.id] = _world.home_of(brick)
	return out


static func _near(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_to(b.origin) < 0.01 and a.basis.is_equal_approx(b.basis)


## How many parts of [param homes] (_homes') do not stand there now.
func _off_home(homes: Dictionary) -> int:
	var off: int = 0
	for brick_id: int in homes:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		if brick != null and not _near(brick.transform, homes[brick_id]):
			off += 1
	return off


func _same(what: String, a: String, b: String) -> void:
	_check(what, a == b and not a.is_empty())
	if a == b:
		return
	var one: PackedStringArray = a.split("\n")
	var other: PackedStringArray = b.split("\n")
	var differ: int = 0
	var first: int = -1
	for i: int in mini(one.size(), other.size()):
		if one[i] != other[i]:
			differ += 1
			if first < 0:
				first = i
	if first >= 0:
		print("    (%d of %d lines differ; the first, line %d: %s | %s)" % [differ, one.size(), first,
			one[first].left(100), other[first].left(100)])
	else:
		print("    (%d lines against %d)" % [one.size(), other.size()])


## What each writer writes for the model now (as sectreview_probe's, with
## every 3D format).
func _collect(tag: String) -> Dictionary:
	var title: String = _store.title
	var out: Dictionary = {}
	out["to_text"] = _store.to_text(title)
	out["to_text_steps"] = _store.to_text(title, true)
	# The paced writer's text, from a snapshot as the autosave takes it
	# (ModelStore._snapshot_text; bigmodel_probe's form).
	var got: Dictionary = await _store._snapshot_text(title, false, Callable(), FramePace.new(),
		func() -> bool: return true)
	out["paced_text"] = str(got["text"]) if got.has("text") else ""
	out["text_for_file"] = await _store.text_for_file(title, "probe writing")
	var to: String = _out.path_join(tag + ".mpd")
	if FileAccess.file_exists(to):
		DirAccess.remove_absolute(to)
	out["export_file"] = _read(to) if bool(_main.call("save_model", to)) else ""
	var saved: String = ModelStore.SAVE_DIR + title + ".ldr"
	out["save_as"] = _read(saved) if _store.save_as(title, true) else "(refused: %s)" % _store.refused
	out["autosave"] = _read(ModelStore.autosave()) if _store._write(ModelStore.autosave(), title) else ""
	var paced_to: String = _out.path_join(tag + "_paced.mpd")
	if FileAccess.file_exists(paced_to):
		DirAccess.remove_absolute(paced_to)
	out["export_paced"] = _read(paced_to) if await _store.export_paced(paced_to, title) else ""
	var saving: Working.Job = Working.begin("probe saving", 0, true)
	var paced_saved: bool = await _store.save_as_paced(title + " paced", saving, true)
	saving.end()
	out["save_as_paced"] = _read(ModelStore.SAVE_DIR + title + " paced.ldr") if paced_saved \
		else "(refused: %s)" % _store.refused
	_store.title = title
	var lines := PackedStringArray()
	for step: Instructions.Step in Instructions.plan(_world, _world.library, _store.scenery, {}, true):
		lines.append(",".join(Array(step.brick_ids).map(func(n: int) -> String: return str(n))))
	out["plan_one_frame"] = "\n".join(lines)
	var numbers: Dictionary = AuthorSteps.numbers_from_plan(_world, _world.library, _store.scenery)
	out["numbers_from_plan"] = var_to_str(numbers["bricks"]) + "\n" + var_to_str(numbers["units"])
	out["model_size"] = ModelSize.of_model(_world, _world.library, _store.scenery).words()
	var filming: Working.Job = Working.begin("probe planning the build", 0, true)
	var built: BuildRender = await BuildRender.planned(_world, _world.library, _store.scenery, filming)
	filming.end()
	out["build_render"] = var_to_str(built.order) + "\n" + var_to_str(built._homes) \
		+ "\n" + var_to_str(BuildRender.height_of(_world, _world.library, built.order)) \
		if built != null else ""
	if _world.brick_count() < 1200:
		var maker_b := BookletMaker.new()
		maker_b.library = _world.library
		_main.add_child(maker_b)
		var pages: Array[Booklet.Page] = await maker_b.lay_out_only(_world, _store.scenery, title)
		maker_b.queue_free()
		var laid := PackedStringArray()
		for page: Booklet.Page in pages:
			for entry: Booklet.Entry in page.entries:
				laid.append("%d %s %s" % [entry.number, entry.subject, entry.lots.size()])
		out["booklet_layout"] = "\n".join(laid)
		for format: String in ["obj", "glb", "stl", "3mf"]:
			var maker := MeshExport.new()
			maker.world = _world
			maker.library = _world.library
			maker.scenery = _store.scenery
			var meshed: MeshExport.Made = await maker.write(format, title, "probe_mesh")
			var mesh_bytes: PackedByteArray = meshed.files[0][1] if not meshed.files.is_empty() \
				else PackedByteArray()
			# A 3MF is a zip, each entry stamped with the second it was
			# written in: compared by its entries, not the stamps (21016-1's
			# two writes fell either side of one, sectrev2 and sectfix).
			out["mesh_" + format] = _zip_entries(mesh_bytes, tag) \
				if format == "3mf" and not mesh_bytes.is_empty() else Marshalls.raw_to_base64(mesh_bytes)
	for key: String in out:
		var file := FileAccess.open(_out.path_join("%s.%s.txt" % [tag, key]), FileAccess.WRITE)
		file.store_string(str(out[key]))
		file.close()
	print("    (%s: paces %s, %d parts)" % [tag, _store.paces(), _world.brick_count() - _store.scenery.size()])
	return out


## [param zipped]'s entries, a line each: its name and its bytes.
func _zip_entries(zipped: PackedByteArray, tag: String) -> String:
	var path: String = _out.path_join("%s.zipped.3mf" % tag)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(zipped)
	file.close()
	var reader := ZIPReader.new()
	if reader.open(path) != OK:
		return "not a zip: " + Marshalls.raw_to_base64(zipped)
	var lines := PackedStringArray()
	for name: String in reader.get_files():
		lines.append("%s %s" % [name, Marshalls.raw_to_base64(reader.read_file(name))])
	reader.close()
	return "\n".join(lines)


# -- two out at once, or one out inside a sub-model ----------------------------------


func _many(name: String, text: String, accept: bool, count: int, nested: bool) -> void:
	var tag: String = "%s_%s" % [name, "nested" if nested else "two"]
	print("\n%s: %s" % ["nested" if nested else "two", name])
	await _open(text, name, accept)
	var paths: Array = _break(count, nested)
	_check("%s: %d section%s broke out (%s)" % [tag, count, "" if count == 1 else "s", ", ".join(paths)],
		paths.size() == count)
	if paths.is_empty():
		return
	await _edited()
	var homes: Dictionary = _homes()
	var out: Dictionary = await _collect(tag + "_out")
	var refused: String = _put_all_back()
	_check("%s: every section put back (%s)" % [tag, refused], refused.is_empty() and _world.broken_out.is_empty())
	await _edited()
	var off: int = _off_home(homes)
	_check("%s: put back, every part stands where home_of had it while out (%d of %d not)" % [tag, off,
		homes.size()], off == 0)
	var back: Dictionary = await _collect(tag + "_back")
	for key: String in out:
		_same("%s: %s while out is the same with it put back" % [tag, key], back[key], out[key])


## [param paths] broken out in that order; the Save and the autosave while
## out against them put back, last out first with [param reverse].
func _these(name: String, text: String, accept: bool, paths: Array, reverse: bool) -> void:
	var tag: String = "%s_%s%s" % [name, "+".join(paths), "_reversed" if reverse else ""]
	print("\nthese: %s" % tag)
	await _open(text, name, accept)
	for path: String in paths:
		var said: Dictionary = _sections.break_out(path)
		_check("%s: %s broke out (%s)" % [tag, path, said.get("words", "")], bool(said.get("ok", false)))
	await _edited()
	for path: String in _world.broken_out:
		print("    %s out by %s" % [path, (_world.broken_out[path] as Dictionary).get("offset")])
	var homes: Dictionary = _homes()
	var out_steps: String = _store.to_text(_store.title, true)
	var out_auto: String = _store.to_text(_store.title)
	var keys: Array = _world.broken_out.keys()
	if reverse:
		keys.reverse()
	var refused: String = ""
	for kept: String in keys:
		var said: Dictionary = _sections.put_back(kept)
		if not bool(said.get("ok", false)):
			refused += "%s: %s; " % [kept, said.get("words", "")]
	_check("%s: every section put back (%s)" % [tag, refused], refused.is_empty())
	await _edited()
	_check("%s: put back, every part where it was written (%d not)" % [tag, _off_home(homes)],
		_off_home(homes) == 0)
	_same("%s: the Save while out is the Save put back" % tag, _store.to_text(_store.title, true), out_steps)
	_same("%s: the autosave while out is the autosave put back" % tag, _store.to_text(_store.title), out_auto)
	var original: String = _store.to_text(_store.title, true)
	_check("%s: (the Save put back keeps the file's lines: %s)" % [tag, original.contains(
		"\"at\":[0,-60,0]") or not name.begins_with("cf3")], original.contains("\"at\":[0,-60,0]")
		or not name.begins_with("cf3"))


# -- an edit while it is out ---------------------------------------------------------


func _edit(name: String, text: String, accept: bool, edit: String) -> void:
	var tag: String = "%s_%s" % [name, edit]
	print("\nedits: %s, %s while out" % [name, edit])
	await _open(text, name, accept)
	var paths: Array = _break(1, false)
	_check("%s: a section broke out (%s)" % [tag, ", ".join(paths)], paths.size() == 1)
	if paths.is_empty():
		return
	var path: String = paths[0]
	await _edited()
	var offset: Vector3 = (_world.broken_out[path] as Dictionary).get("offset", Vector3.ZERO)
	var mine: PackedInt64Array = _shell.assemblies.ids_under(path)
	# A part of the section's own (not of a sub-model in it) when it has one,
	# so a click inside the section entered takes that part alone.
	var part_id: int = -1
	for brick_id: int in mine:
		var each: BrickWorld.Brick = _world.get_brick(brick_id)
		if _world.library.mesh_for(each.part_id) != null and (part_id < 0
				or Assemblies.path_of(each) == path):
			part_id = brick_id
			if Assemblies.path_of(each) == path:
				break
	# Inside the section, as a person edits one of its parts: entered.
	var one: bool = edit in ["move_one", "delete_undo", "duplicate"]
	if one:
		_shell.assemblies.enter(path)
	_check("%s: a part of %s to edit (%d)" % [tag, path, part_id], part_id >= 0)
	if part_id < 0:
		return
	var part: BrickWorld.Brick = _world.get_brick(part_id)
	var home0: Transform3D = _world.home_of(part)
	var before: String = _store.to_text(_store.title, true)
	var expect: Dictionary = {}
	var done: String = ""
	var fill: bool = false
	match edit:
		"move_one", "move_whole":
			# One part inside the section (entered), or the whole section
			# moved on from where it was pulled out to, as a person moves it
			# to work on it: the home each implies is reported, and a whole
			# move is expected to leave the section's home where it was.
			_builder.clear_selection()
			_builder.select_brick(part_id, false)
			var picked: Array = _builder.selection.keys()
			var homes_before: Dictionary = {}
			for brick_id: int in picked:
				homes_before[brick_id] = _world.home_of(_world.get_brick(brick_id))
			for way: Vector3 in [Vector3(0, 24, 0), Vector3(20, 0, 0), Vector3(-20, 0, 0),
					Vector3(0, 0, 20), Vector3(0, 0, -20), Vector3(0, 48, 0), Vector3(0, -24, 0)]:
				if _builder.move_selection_by(way) > 0:
					done = "moved %d (%s) by %s" % [picked.size(), part.part_id, way]
					for brick_id: int in picked:
						expect[brick_id] = (homes_before[brick_id] as Transform3D).translated(way) \
							if edit == "move_one" else homes_before[brick_id]
					break
			_builder.clear_selection()
		"add":
			# A part put down while the section is entered goes into it
			# (Builder.place: set_path to place_group): far above the model,
			# where nothing is in its way out or home.
			var at: Transform3D = part.transform.translated(Vector3(0, 4000, 0))
			var added: int = _builder.put_part(part.part_id, part.color_code, at)
			if added != 0:
				# On the instance: Builder.set_path names the script's own
				# Resource.set_path.
				_builder.set_path(_world.get_brick(added), path)
				done = "added %s into %s at %s" % [part.part_id, path, at.origin]
				expect[added] = at.translated(-offset)
		"delete_undo":
			_builder.clear_selection()
			_builder.select_brick(part_id, false)
			var gone: int = _builder.remove_selection()
			var undone: bool = _builder.undo()
			done = "deleted %d, undone %s" % [gone, undone]
			await _edited()
			_same("%s: the Save after the delete undone is the Save before it" % tag,
				_store.to_text(_store.title, true), before)
		"duplicate":
			# Edit > Duplicate (EditVerbs.duplicate_beside): a copy put down
			# beside, gathered as shown.
			var parts: Array = Carry.gather(_world, _world.library, [part_id])
			_builder.clear_selection()
			var put: int = _builder.put_copy_beside(parts, Vector3(1, 0, 0),
				Assemblies.lines_held(_world, parts), Assemblies.frames_held(_world, parts), [])
			for brick_id: int in _builder.selection.keys():
				var copy: BrickWorld.Brick = _world.get_brick(brick_id)
				done = "duplicated %d: %s in %s, put at %s, written at %s" % [put, copy.part_id,
					Assemblies.path_of(copy), copy.transform.origin, _world.home_of(copy).origin]
				_notes.append("%s: %s" % [tag, done])
				# Where it was put, unless it went into the section out.
				expect[brick_id] = copy.transform.translated(-offset) \
					if Assemblies.within(Assemblies.path_of(copy), path) else copy.transform
			_builder.clear_selection()
		"fill":
			# A part put where a part of the section goes, in the model, not
			# in the section. Its place is kept while it is out, as a part's
			# is (BrickLattice.kept_from, sectgap): the ghost there is red,
			# and the put is refused, no part made. Until sectgap it went
			# down, the file written while out held two parts in one place,
			# and Put back was refused.
			var count: int = _world.brick_count()
			_main.call("_on_part_chosen", part.part_id)
			var red: bool = _builder.hold_still(home0) and not _builder.can_place()
			_builder.follow_by(null)
			_builder.hide_preview()
			(_main.get("_verbs") as EditVerbs).set_mode("select")
			var filled: int = _builder.put_part(part.part_id, part.color_code, home0)
			done = "put %s at %s's home %s: the ghost %s, put %d" % [part.part_id, path, home0.origin,
				"red" if red else "NOT red", filled]
			_check("%s: the ghost where a part of %s goes is red" % [tag, path], red)
			_check("%s: ...and a part put there is refused, none made (%d, %d parts, were %d)" % [tag,
				filled, _world.brick_count(), count], filled == 0 and _world.brick_count() == count)
			fill = true
	print("    %s: %s" % [edit, done])
	if one:
		_shell.assemblies.enter("")
	_check("%s: %s made" % [tag, edit], not done.is_empty())
	await _edited()
	var homes: Dictionary = _homes()
	for brick_id: int in expect:
		var now: Transform3D = homes.get(brick_id, Transform3D())
		_check("%s: the home the edit implies is the one written (%s, expected %s)" % [tag, now.origin,
			(expect[brick_id] as Transform3D).origin], _near(now, expect[brick_id]))
	var out_steps: String = _store.to_text(_store.title, true)
	var out_auto: String = _store.to_text(_store.title)
	var out_file: String = await _store.text_for_file(_store.title, "probe writing")
	if fill:
		var twice: int = _twice(homes)
		_notes.append("%s: the file written while out places %d parts where another already is" % [tag, twice])
		_check("%s: the file written while out puts no two parts in one place (%d do)" % [tag, twice], twice == 0)
	var refused: String = _put_all_back()
	_check("%s: put back after the %s (%s)" % [tag, edit, refused], refused.is_empty() and _world.broken_out.is_empty())
	if not refused.is_empty():
		_notes.append("%s: put back refused: %s" % [tag, refused])
		return
	await _edited()
	var off: int = _off_home(homes)
	_check("%s: Put back lands every part where it was written (%d of %d not)" % [tag, off, homes.size()],
		off == 0)
	_same("%s: the Save while out is the Save with it put back" % tag, _store.to_text(_store.title, true),
		out_steps)
	_same("%s: the autosave while out is the autosave with it put back" % tag, _store.to_text(_store.title),
		out_auto)
	_same("%s: Export/Publish/.io's text while out is the same with it put back" % tag,
		await _store.text_for_file(_store.title, "probe writing"), out_file)


## How many parts of [param homes] stand where another of the same part
## stands.
func _twice(homes: Dictionary) -> int:
	var seen: Dictionary = {}
	var twice: int = 0
	for brick_id: int in homes:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		var at: Transform3D = homes[brick_id]
		var key: String = "%s|%.1f,%.1f,%.1f" % [brick.part_id, at.origin.x, at.origin.y, at.origin.z]
		if seen.has(key):
			twice += 1
		seen[key] = true
	return twice


# -- Copy while it is out ------------------------------------------------------------------


func _copied(ids: Array) -> Dictionary:
	_builder.clear_selection()
	for brick_id: int in ids:
		_builder.select_brick(brick_id, true)
	var count: int = _builder.copy_selection()
	return {"count": count, "file": Carry.as_file(Carry.clipboard, _world.library),
		"whole": Carry.whole_text("probe", "stamp", _world.library),
		"frames": var_to_str(Carry.clipboard_frames), "lines": var_to_str(Carry.clipboard_lines)}


func _clip(name: String, text: String, accept: bool) -> void:
	print("\nclip: %s" % name)
	await _open(text, name, accept)
	var paths: Array = _break(1, false)
	_check("%s: a section broke out (%s)" % [name, ", ".join(paths)], paths.size() == 1)
	if paths.is_empty():
		return
	await _edited()
	var inside: Array = Array(_shell.assemblies.ids_under(paths[0]))
	var across: Array = inside.duplicate()
	for brick: BrickWorld.Brick in _world.bricks():
		if across.size() >= inside.size() + 20:
			break
		if not inside.has(brick.id) and not _store.scenery.has(brick.id):
			across.append(brick.id)
	var out_inside: Dictionary = _copied(inside)
	var out_across: Dictionary = _copied(across)
	var refused: String = _put_all_back()
	_check("%s: put back (%s)" % [name, refused], refused.is_empty())
	await _edited()
	var back_inside: Dictionary = _copied(inside)
	var back_across: Dictionary = _copied(across)
	print("    copied %d of the section, %d across it" % [int(out_inside["count"]), int(out_across["count"])])
	for key: String in ["file", "whole", "frames", "lines"]:
		_same("%s: Copy of the section's parts while out: %s the same put back" % [name, key],
			str(back_inside[key]), str(out_inside[key]))
		_same("%s: Copy across the section while out: %s the same put back" % [name, key],
			str(back_across[key]), str(out_across[key]))
	_builder.clear_selection()


# -- the cost --------------------------------------------------------------------------------


func _cost(name: String, text: String) -> void:
	print("\ncost: %s" % name)
	await _open(text, name, false)
	await _edited()
	var none_size: Array = _sizes()
	var none_paced: Array = await _paced_best()
	var none_aim: Array = _aims()
	var paths: Array = _break(1, false)
	_check("%s: a section broke out (%s)" % [name, ", ".join(paths)], paths.size() == 1)
	await _edited()
	var out_size: Array = _sizes()
	var out_paced: Array = await _paced_best()
	# A part in hand aimed over the model: every room it asks asks the
	# homes kept for the section out as well (sectgap, BrickLattice.kept_from).
	# Each aim in the order made, the first the first aim after the break
	# out; then put back and out again twice, so three first aims are seen.
	var rounds: Array = [_aims()]
	for _again: int in 2:
		_put_all_back()
		await _edited()
		_break(1, false)
		await _edited()
		rounds.append(_aims())
	for n: int in rounds.size():
		print("    aims after break-out %d, in order, ms: %s" % [n + 1,
			", ".join((rounds[n] as Array).map(func(ms: float) -> String: return "%.2f" % ms))])
	var out_aim: Array = (rounds[0] as Array).duplicate()
	out_aim.sort()
	none_aim.sort()
	print("    a brick aimed over the model ms, none out: median %.2f max %.2f; one out: median %.2f max %.2f"
		% [none_aim[4], none_aim[8], out_aim[4], out_aim[8]])
	_notes.append("%s aim median none %.2f / out %.2f ms" % [name, none_aim[4], out_aim[4]])
	_check("%s: a brick aimed over the model with a section out is within 1.2x of none out, or under 16 ms (median %.2f, none %.2f)"
		% [name, out_aim[4], none_aim[4]], float(out_aim[4]) < 16.0
		or float(out_aim[4]) <= 1.2 * float(none_aim[4]))
	print("    %d parts" % _world.brick_count())
	print("    ModelSize.of_model after an edit ms, none out: min %.2f median %.2f max %.2f" % [
		none_size[0], none_size[4], none_size[8]])
	print("    ModelSize.of_model after an edit ms, one out:  min %.2f median %.2f max %.2f" % [
		out_size[0], out_size[4], out_size[8]])
	print("    copy_paced, none out: %.1f ms over %d frames, longest frame %.2f ms" % [
		none_paced[0], none_paced[2], none_paced[1]])
	print("    copy_paced, one out:  %.1f ms over %d frames, longest frame %.2f ms" % [
		out_paced[0], out_paced[2], out_paced[1]])
	_notes.append("%s of_model median none %.2f / out %.2f ms; copy_paced longest frame none %.2f / out %.2f ms"
		% [name, none_size[4], out_size[4], none_paced[1], out_paced[1]])
	# Against the same model with none out, in the same run (sectfix's bar):
	# the whole model's measure is 23 ms of Orthanc's every edit with none
	# out on this box, so "under 16 ms" failed with none out too.
	_check("%s: of_model after an edit with a section out is within 1.2x of none out (median %.2f, none %.2f)"
		% [name, out_size[4], none_size[4]], float(out_size[4]) <= 1.2 * float(none_size[4]))
	_check("%s: copy_paced's longest frame with a section out is within 1.2x of none out, or under 16 ms (%.2f, none %.2f)"
		% [name, out_paced[1], none_paced[1]], float(out_paced[1]) < 16.0
		or float(out_paced[1]) <= 1.2 * float(none_paced[1]))


## [method _paced] three times, the run whose longest frame was least: one
## run's longest frame on this box under load is the load's (sectfix: 64.5
## ms one out against 53.3 none, each a single run, at load 75).
func _paced_best() -> Array:
	var best: Array = []
	for _n: int in 3:
		var run: Array = await _paced()
		if best.is_empty() or float(run[1]) < float(best[1]):
			best = run
	return best


## A 2 x 4 brick in hand aimed down at 9 places across the model's middle
## from above and in front: each aim's ms, in the order made.
func _aims() -> Array:
	var box: AABB = AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in _world.bricks():
		box = AABB(brick.transform.origin, Vector3.ZERO) if first else box.expand(brick.transform.origin)
		first = false
	_main.call("_on_part_chosen", "3001")
	var runs: Array = []
	for n: int in 9:
		var at: Vector3 = box.get_center() + Vector3((n % 3 - 1) * box.size.x * 0.25, 0.0,
			(n / 3 - 1) * box.size.z * 0.25)
		var origin: Vector3 = at + Vector3(0.0, box.size.y + 400.0, 600.0)
		var started: int = Time.get_ticks_usec()
		_builder.update_preview(origin, (at - origin).normalized())
		runs.append((Time.get_ticks_usec() - started) / 1000.0)
	_builder.follow_by(null)
	_builder.hide_preview()
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	return runs


## ModelSize.of_model's time after a change of the model, 9 times: sorted ms.
func _sizes() -> Array:
	var runs: Array = []
	for _n: int in 9:
		# Its own key since liftframe (shape_revision since liftframe2): moved
		# too, or each run reads the kept.
		_world.revision += 1
		_world.model_revision += 1
		_world.shape_revision += 1
		var at: int = Time.get_ticks_usec()
		ModelSize.of_model(_world, _world.library, _store.scenery)
		runs.append((Time.get_ticks_usec() - at) / 1000.0)
	runs.sort()
	return runs


## copy_paced over frames: [total ms, longest frame ms, frames].
func _paced() -> Array:
	var last: Array = [Time.get_ticks_usec()]
	var longest: Array = [0.0]
	var frames: Array = [0]
	var tick: Callable = func() -> void:
		var now: int = Time.get_ticks_usec()
		longest[0] = maxf(float(longest[0]), (now - int(last[0])) / 1000.0)
		last[0] = now
		frames[0] = int(frames[0]) + 1
	await process_frame
	last[0] = Time.get_ticks_usec()
	process_frame.connect(tick)
	var job: Working.Job = Working.begin("probe copying", 0, true)
	var at: int = Time.get_ticks_usec()
	var copy: BrickWorld = await _world.copy_paced(job)
	var total: float = (Time.get_ticks_usec() - at) / 1000.0
	# The frame the copy ended in, to its end.
	var tail: int = Time.get_ticks_usec()
	longest[0] = maxf(float(longest[0]), (tail - int(last[0])) / 1000.0)
	process_frame.disconnect(tick)
	job.end()
	if copy != null:
		copy.free()
	return [total, float(longest[0]), int(frames[0])]
