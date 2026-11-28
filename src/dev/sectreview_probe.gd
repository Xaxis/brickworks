extends SceneTree
## sectreview: an independent review's attacks on eae6eea92 (a Save with a
## section broken out writes the file a Save with it put back writes;
## BrickWorld._copy_head gives the copy its own section_files, section_lines
## and section_frames).
##
##   godot --headless --path . --script src/dev/sectreview_probe.gd
##   ... -- --phase=shared,writes,edits,clip,cost  (all by default)  --keep=DIR
##
## shared: the copy's tables are its own, and equal the world's; a history
##   step and a clear of the world after the copy leave the copy's as taken.
## writes: every writer while a section is out against the same writer with it
##   put back (to_text, to_text with steps, the paced autosave text, the file
##   text Export/Publish/.io take, the paced plan Save As/Export take on a big
##   stepless model, Export to a file, Save As into the models, the autosave
##   file; sectout: the model bar's paced Save As and File > Export paced, the
##   one-frame plan a step edit, the booklet and a session's steps take, the
##   numbers a first step edit keeps, the model's size, a 3D file), and the
##   autosave written while out reopened (recovery) holds every part where it
##   stood.
## edits: a sub-model renamed, made or deleted while a section is out.
## clip: Copy of everything while a section is out, as another tab pastes it,
##   and the LDraw it puts on the system clipboard (Carry.as_file) and the
##   frames it carries: the same as Copy with it put back (sectout F2).
## cost: copy_at_home and its three tables' duplicates on Orthanc and 10179-1.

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
	_out = _arg("keep", OS.get_user_data_dir().path_join("sectreview_probe"))
	DirAccess.make_dir_recursive_absolute(_out)
	(_main.get("_exports") as Exports).folder = _out
	var phases: PackedStringArray = _arg("phase", "shared,writes,edits,clip,cost").split(",", false)
	if phases.has("shared"):
		await _shared("nested_own", _read("res://tests/fixtures/steps/nested_own.ldr"), false)
		await _shared("10179-1", _read("res://vendor/omr/files/10179-1.mpd"), true)
	if phases.has("writes"):
		await _writes("nested_own", _read("res://tests/fixtures/steps/nested_own.ldr"), false, true)
		await _writes("cf3_cars", _read("res://src/dev/fixtures/cf3_cars.mpd"), false, true)
		await _writes("10179-1", _read("res://vendor/omr/files/10179-1.mpd"), true, false)
		await _writes("21016-1", _read("res://vendor/omr/files/21016-1.mpd"), true, false)
		await _writes("10159-1", _read("res://vendor/omr/files/10159-1.mpd"), true, false)
		# A big model with no steps: Save As, Export, Publish and .io write
		# the plan worked out a slice at a time (ModelStore.to_text_paced).
		await _writes("42093-1_nosteps", _stepless(_read("res://vendor/omr/files/42093-1.mpd")),
			true, false)
	if phases.has("edits"):
		for edit: String in ["rename", "make", "delete"]:
			await _edits("10179-1", _read("res://vendor/omr/files/10179-1.mpd"), true, edit)
			await _edits("nested_own", _read("res://tests/fixtures/steps/nested_own.ldr"), false, edit)
	if phases.has("clip"):
		await _clip("10179-1", _read("res://vendor/omr/files/10179-1.mpd"), true)
	if phases.has("cost"):
		await _cost("orthanc", _read("res://models/orthanc.ldr"))
		await _cost("10179-1", _read("res://vendor/omr/files/10179-1.mpd"))
	print("")
	for note: String in _notes:
		print("note: %s" % note)
	print("sectreview: %s" % ("0 FAILED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


static func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## [param text] with every STEP and ROTSTEP line taken out.
static func _stepless(text: String) -> String:
	var kept := PackedStringArray()
	for line: String in text.split("\n"):
		var bare: String = line.strip_edges()
		if bare == "0 STEP" or bare.begins_with("0 ROTSTEP") or bare.begins_with("0 !BRICKWORKS AUTHORED_STEPS"):
			continue
		kept.append(line)
	return "\n".join(kept)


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


## A section to break out: a copy whose own lines stand in a frame
## (BrickWorld.section_frames) when [param framed] and there is one, else
## the last accepted section, else the first path that breaks out.
func _pick(framed: bool) -> String:
	var paths: Array = []
	if framed:
		for path: String in _world.section_frames:
			paths.append(path)
	var tops: Array = _sections.sections()
	if not tops.is_empty():
		paths.append(str((tops.back() as Dictionary)["path"]))
	for path: String in _shell.assemblies.paths():
		if not path.contains("/"):
			paths.append(path)
	for path: String in paths:
		var said: Dictionary = _sections.break_out(path)
		if bool(said.get("ok", false)):
			return path
	return ""


## Every part where it stands in the model as built: part|colour -> [Transform3D].
func _placed() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var key: String = "%s|%d" % [brick.part_id, brick.color_code]
		if not out.has(key):
			out[key] = []
		(out[key] as Array).append(_world.home_of(brick))
	return out


## How many of [param was] (_placed's) have no part of their kind and colour
## in [param now] within 0.05 LDU and the same turn to 0.001: matched one to
## one. Bucketed to two places by %.2f, a part a file wrote 0.005 off read
## back across a bucket's edge (sectreview N4: 32 of 10179-1's 5,266).
static func _unmatched(was: Dictionary, now: Dictionary) -> int:
	var lost: int = 0
	for key: String in was:
		var left: Array = (now.get(key, []) as Array).duplicate()
		for at: Transform3D in was[key]:
			var found: int = -1
			for n: int in left.size():
				var other: Transform3D = left[n]
				if other.origin.distance_to(at.origin) < 0.05 \
						and (other.basis.x - at.basis.x).length() < 0.001 \
						and (other.basis.y - at.basis.y).length() < 0.001 \
						and (other.basis.z - at.basis.z).length() < 0.001:
					found = n
					break
			if found < 0:
				lost += 1
			else:
				left.remove_at(found)
	return lost


## Every part, where it stands in the model as built, and its colour: sorted.
func _places() -> PackedStringArray:
	var out := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var at: Transform3D = _world.home_of(brick)
		var cells: Array = []
		for v: Vector3 in [at.basis.x, at.basis.y, at.basis.z, at.origin]:
			cells.append("%.2f,%.2f,%.2f" % [v.x, v.y, v.z])
		out.append("%s|%d|%s" % [brick.part_id, brick.color_code, "|".join(cells)])
	out.sort()
	return out


## What each writer writes for the model now.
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
	# What to_text_paced writes when the model paces (a big stepless one):
	# the order planned a slice at a time, from the world.
	var job: Working.Job = Working.begin("probe planning", 0, true)
	var steps: Array[Instructions.Step] = await Instructions.plan_paced(_world, _world.library,
		_store.scenery, {}, job)
	job.end()
	out["plan_paced"] = _store.to_text(title, true, AuthorSteps.numbers_of(_world, steps,
		_store.scenery, AuthorSteps.in_place_plan(_world, steps)))
	var to: String = _out.path_join(tag + ".mpd")
	if FileAccess.file_exists(to):
		DirAccess.remove_absolute(to)
	out["export_file"] = _read(to) if bool(_main.call("save_model", to)) else ""
	var saved: String = ModelStore.SAVE_DIR + title + ".ldr"
	out["save_as"] = _read(saved) if _store.save_as(title, true) else "(refused: %s)" % _store.refused
	out["autosave"] = _read(ModelStore.autosave()) if _store._write(ModelStore.autosave(), title) else ""
	# The model bar's Save (save_as_paced) and File > Export (export_paced),
	# each its build order worked out a slice at a time on a big model.
	var paced_to: String = _out.path_join(tag + "_paced.mpd")
	if FileAccess.file_exists(paced_to):
		DirAccess.remove_absolute(paced_to)
	out["export_paced"] = _read(paced_to) if await _store.export_paced(paced_to, title) else ""
	var saving: Working.Job = Working.begin("probe saving", 0, true)
	var paced_saved: bool = await _store.save_as_paced(title + " paced", saving, true)
	saving.end()
	out["save_as_paced"] = _read(ModelStore.SAVE_DIR + title + " paced.ldr") if paced_saved \
		else "(refused: %s)" % _store.refused
	# Saved, the model is called by the name it was saved as: the same name
	# for the next writers, out and put back alike.
	_store.title = title
	# The plan in one frame (a step edit, the booklet, a session's steps), and
	# the numbers a first step edit keeps (AuthorSteps.numbers_from_plan).
	var lines := PackedStringArray()
	for step: Instructions.Step in Instructions.plan(_world, _world.library, _store.scenery, {}, true):
		lines.append(",".join(Array(step.brick_ids).map(func(n: int) -> String: return str(n))))
	out["plan_one_frame"] = "\n".join(lines)
	var numbers: Dictionary = AuthorSteps.numbers_from_plan(_world, _world.library, _store.scenery)
	out["numbers_from_plan"] = var_to_str(numbers["bricks"]) + "\n" + var_to_str(numbers["units"])
	out["model_size"] = ModelSize.of_model(_world, _world.library, _store.scenery).words()
	# The build video's parts, each where it lands (Render's Build).
	var filming: Working.Job = Working.begin("probe planning the build", 0, true)
	var built: BuildRender = await BuildRender.planned(_world, _world.library, _store.scenery, filming)
	filming.end()
	out["build_render"] = var_to_str(built.order) + "\n" + var_to_str(built._homes) \
		+ "\n" + var_to_str(BuildRender.height_of(_world, _world.library, built.order)) \
		if built != null else ""
	# A 3D file (File > Export > 3D model) and the booklet laid out (each
	# step's picture framed on its parts), on the small ones.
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
		var maker := MeshExport.new()
		maker.world = _world
		maker.library = _world.library
		maker.scenery = _store.scenery
		var meshed: MeshExport.Made = await maker.write("obj", title, "probe_mesh")
		out["mesh_obj"] = (meshed.files[0][1] as PackedByteArray).get_string_from_utf8() \
			if not meshed.files.is_empty() else ""
	for key: String in out:
		var file := FileAccess.open(_out.path_join("%s.%s.ldr" % [tag, key]), FileAccess.WRITE)
		file.store_string(str(out[key]))
		file.close()
	print("    (%s: paces %s, %d parts)" % [tag, _store.paces(), _world.brick_count() - _store.scenery.size()])
	return out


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


# -- shared state ----------------------------------------------------------------


func _shared(name: String, text: String, accept: bool) -> void:
	print("\nshared: %s" % name)
	await _open(text, name, accept)
	var path: String = _pick(true)
	_check("%s: a section broke out (%s)" % [name, path], not path.is_empty())
	if path.is_empty():
		return
	await _edited()
	var copy: BrickWorld = _world.copy_at_home()
	for table: String in ["section_files", "section_lines", "section_frames"]:
		var theirs: Dictionary = _world.get(table)
		var mine: Dictionary = copy.get(table)
		print("    %s: %d entries" % [table, theirs.size()])
		_check("%s: the copy's %s are the world's" % [name, table], mine == theirs)
		_check("%s: the copy's %s are a table of its own" % [name, table], not is_same(mine, theirs))
		var entry: Variant = "probe.ldr"
		if table == "section_frames":
			entry = Transform3D.IDENTITY
		mine["probe#1"] = entry
		_check("%s: an entry put in the copy's %s is not in the world's" % [name, table],
			not theirs.has("probe#1"))
		mine.erase("probe#1")
		theirs["probe#2"] = entry
		_check("%s: an entry put in the world's %s is not in the copy's" % [name, table],
			not mine.has("probe#2"))
		theirs.erase("probe#2")
		for key: Variant in theirs:
			var value: Variant = theirs[key]
			print("    %s values: %s" % [table, type_string(typeof(value))])
			if value is Array:
				(mine[key] as Array).append("0 // probe")
				_check("%s: a line put in the copy's %s[%s] is not in the world's" % [name, table, key],
					not (theirs[key] as Array).has("0 // probe"))
				(mine[key] as Array).erase("0 // probe")
			break
	_check("%s: kept_lines is the world's own table, shared (read only)" % name,
		is_same(copy.kept_lines, _world.kept_lines))
	# A history step while it is out: the copy keeps what it was taken with.
	var files: Dictionary = copy.section_files.duplicate(true)
	var lines: Dictionary = copy.section_lines.duplicate(true)
	var frames: Dictionary = copy.section_frames.duplicate(true)
	var renamed: String = _rename_one(path)
	await _edited()
	print("    renamed: %s" % renamed)
	_check("%s: the copy's tables as taken after a rename in the world" % name,
		copy.section_files == files and copy.section_lines == lines and copy.section_frames == frames)
	# The world cleared (an open, New): the copy's still as taken.
	_main.call("clear_model")
	await process_frame
	_check("%s: the copy's tables as taken after the world was cleared (%d files)" % [name, files.size()],
		copy.section_files == files and copy.section_lines == lines and copy.section_frames == frames
		and _world.section_files.is_empty())
	copy.free()


## Rename a definition in or round [param path]: one inside it when it has
## one, else its own. The new name, or "".
func _rename_one(path: String) -> String:
	var inside: String = ""
	for other: String in _shell.assemblies.paths():
		if other.begins_with(path + "/"):
			inside = other
			break
	var target: String = inside if not inside.is_empty() else path
	return _shell.assemblies.rename(target, "Probe Renamed")


# -- every write while it is out ----------------------------------------------------


func _writes(name: String, text: String, accept: bool, framed: bool) -> void:
	print("\nwrites: %s" % name)
	await _open(text, name, accept)
	var home: PackedStringArray = _places()
	var home_placed: Dictionary = _placed()
	var path: String = _pick(framed)
	_check("%s: a section broke out (%s)" % [name, path], not path.is_empty())
	if path.is_empty():
		return
	print("    out: %s (framed %s)" % [path, _world.section_frames.has(path)])
	await _edited()
	var out: Dictionary = await _collect("%s_out" % name)
	_sections.put_back(path)
	await _edited()
	var back: Dictionary = await _collect("%s_back" % name)
	for key: String in out:
		_same("%s: %s while out is the same with it put back" % [name, key], back[key], out[key])
	# Recovery after a kill: the autosave written while out, opened again.
	await _open(str(out["autosave"]), name, false)
	var again: PackedStringArray = _places()
	var lost: int = _unmatched(home_placed, _placed())
	_check("%s: the autosave written while out, opened again, has every part where it stood (%d of %d not)"
		% [name, lost, home.size()], lost == 0 and again.size() == home.size())


# -- a sub-model renamed, made or deleted while it is out ----------------------------------


func _edits(name: String, text: String, accept: bool, edit: String) -> void:
	print("\nedits: %s, %s while out" % [name, edit])
	await _open(text, name, accept)
	var path: String = _pick(false)
	_check("%s: a section broke out (%s)" % [name, path], not path.is_empty())
	if path.is_empty():
		return
	await _edited()
	var done: String = ""
	match edit:
		"rename":
			done = _rename_one(path)
		"make":
			_builder.clear_selection()
			for brick: BrickWorld.Brick in _world.bricks():
				if Assemblies.path_of(brick).is_empty() and not _store.scenery.has(brick.id):
					_builder.select_brick(brick.id, true)
					if _builder.selection.size() >= 3:
						break
			# 10179-1 has no loose part: wrap a whole other sub-assembly.
			if _builder.selection.is_empty():
				for other: String in _shell.assemblies.paths():
					if not other.contains("/") and other != path and not Assemblies.within(path, other):
						for brick_id: int in _shell.assemblies.ids_under(other):
							_builder.select_brick(brick_id, true)
						break
			done = _shell.assemblies.make("Probe Made")
		"delete":
			var gone: String = ""
			for other: String in _shell.assemblies.paths():
				if not other.contains("/") and other != path and not Assemblies.within(path, other):
					gone = other
					break
			_builder.clear_selection()
			for brick_id: int in _shell.assemblies.ids_under(gone):
				_builder.select_brick(brick_id, true)
			done = "%s (%d parts)" % [gone, _builder.remove_selection()] if not gone.is_empty() else ""
	print("    %s: %s" % [edit, done])
	_check("%s: %s made" % [name, edit], not done.is_empty())
	await _edited()
	var out: String = _store.to_text(_store.title, true)
	var out_auto: String = _store.to_text(_store.title)
	var said: Dictionary = _sections.put_back(path)
	if not bool(said.get("ok", false)):
		# The section's key followed a rename.
		for kept: String in _world.broken_out.keys():
			said = _sections.put_back(kept)
	_check("%s: put back after the %s (%s)" % [name, edit, said.get("words", "")], _world.broken_out.is_empty())
	await _edited()
	_same("%s: after a %s while out, the Save is the same with it put back" % [name, edit],
		_store.to_text(_store.title, true), out)
	_same("%s: after a %s while out, the autosave is the same with it put back" % [name, edit],
		_store.to_text(_store.title), out_auto)


# -- Copy while it is out, as another tab pastes it ---------------------------------------


func _clip(name: String, text: String, accept: bool) -> void:
	print("\nclip: %s" % name)
	await _open(text, name, accept)
	var path: String = _pick(false)
	_check("%s: a section broke out (%s)" % [name, path], not path.is_empty())
	if path.is_empty():
		return
	await _edited()
	_builder.clear_selection()
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			_builder.select_brick(brick.id, true)
	var copied: int = _builder.copy_selection()
	# Each part's place in the copy against the first part outside the
	# section, beside the same as built.
	var home_by: Dictionary = {}
	var in_section: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if not brick.origin.is_empty():
			home_by[brick.origin] = _world.home_of(brick).origin
			if Assemblies.within(Assemblies.path_of(brick), path):
				in_section[brick.origin] = true
	var ref: String = ""
	var at_by: Dictionary = {}
	for item: Dictionary in Carry.clipboard:
		var origin: String = str(item.get("origin", ""))
		if origin.is_empty() or not home_by.has(origin):
			continue
		at_by[origin] = (item["at"] as Transform3D).origin
		if ref.is_empty() and not in_section.has(origin):
			ref = origin
	var moved: int = 0
	for origin: String in at_by:
		var copied_rel: Vector3 = (at_by[origin] as Vector3) - (at_by[ref] as Vector3)
		var home_rel: Vector3 = (home_by[origin] as Vector3) - (home_by[ref] as Vector3)
		if copied_rel.distance_to(home_rel) > 0.01:
			moved += 1
	print("    copied %d parts, %d in the section" % [copied, in_section.size()])
	_check("%s: Copy of everything while out holds each part where it stands as built (%d of %d not)"
		% [name, moved, at_by.size()], moved == 0)
	# What another program pastes (the system clipboard's LDraw) and what a
	# paste brings of the copies' frames: those of Copy with it put back.
	var file_out: String = Carry.as_file(Carry.clipboard, _world.library)
	var frames_out: Dictionary = Carry.clipboard_frames.duplicate()
	var whole_out: String = Carry.whole_text("probe", "stamp", _world.library)
	_sections.put_back(path)
	await _edited()
	_builder.clear_selection()
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			_builder.select_brick(brick.id, true)
	_builder.copy_selection()
	_same("%s: the LDraw Copy puts on the system clipboard while out (Carry.as_file) is the same with it put back"
		% name, Carry.as_file(Carry.clipboard, _world.library), file_out)
	_same("%s: another tab's copy while out (Carry.whole_text) is the same with it put back" % name,
		Carry.whole_text("probe", "stamp", _world.library), whole_out)
	_check("%s: the frames Copy carries while out are those with it put back (%d)" % [name,
		frames_out.size()], var_to_str(frames_out) == var_to_str(Carry.clipboard_frames))
	_builder.clear_selection()


# -- the cost ----------------------------------------------------------------------------


func _cost(name: String, text: String) -> void:
	print("\ncost: %s" % name)
	await _open(text, name, false)
	var path: String = _pick(false)
	_check("%s: a section broke out (%s)" % [name, path], not path.is_empty())
	await _edited()
	var whole: Array = []
	var tables: Array = []
	for _n: int in 9:
		var at: int = Time.get_ticks_usec()
		var copy: BrickWorld = _world.copy_at_home()
		whole.append((Time.get_ticks_usec() - at) / 1000.0)
		copy.free()
		at = Time.get_ticks_usec()
		var a: Dictionary = _world.section_files.duplicate()
		var b: Dictionary = _world.section_lines.duplicate()
		var c: Dictionary = _world.section_frames.duplicate()
		tables.append((Time.get_ticks_usec() - at) / 1000.0)
		a.clear()
		b.clear()
		c.clear()
	whole.sort()
	tables.sort()
	print("    %d parts; tables %d files, %d lines, %d frames" % [_world.brick_count(),
		_world.section_files.size(), _world.section_lines.size(), _world.section_frames.size()])
	print("    copy_at_home ms: min %.2f median %.2f max %.2f" % [whole[0], whole[4], whole[8]])
	print("    the three tables' duplicates ms: min %.3f median %.3f max %.3f" % [tables[0], tables[4], tables[8]])
	# Against the copy they are part of, timed at the same moment: at load 45
	# a flat 1 ms failed on 1.2 and 2.0 ms beside a copy of 56 to 115 ms
	# (sectreview N3), a run's noise larger than the tables.
	_check("%s: the three tables cost under a tenth of the copy (median %.3f of %.2f ms)" % [name,
		tables[4], whole[4]], float(tables[4]) < 0.1 * float(whole[4]))
	_notes.append("%s copy_at_home median %.2f ms" % [name, whole[4]])
	var at2: int = Time.get_ticks_usec()
	var saved: String = _store.to_text(_store.title, true)
	_notes.append("%s a Save's text while out %.0f ms (%d lines)" % [name,
		(Time.get_ticks_usec() - at2) / 1000.0, saved.count("\n")])
