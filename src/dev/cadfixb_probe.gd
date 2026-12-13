## A skilled builder's studio after uxaudit14's fix unit B (cadfixB, 12-13),
## as a builder meets it, the app opened as a person opens it:
## - #6: the kart opened, B shows its first step; a part taken off with the
##   timeline put away, B shows its last step, "Step N of N", the model as the
##   builder left it, where it showed "Step 1 of 117"; Shift+N with nothing
##   selected says to select the parts for the new step, where it said nothing,
##   and with one part selected makes the step;
## - #9: the bin's searches "slope 45", "hinge", "tile 2x2" and "plate 1 x 2":
##   every tile's name in sight starts with its kind's first word, where a
##   tile read "Holes and Flat … Pin", "with Round …"; and PartWords' rules on
##   the walk's names at a tile's room;
## - #10: the model called "Kingfisher Lock, my version", File › Export's
##   BrickLink Studio model and LDraw model are "Kingfisher Lock, my
##   version.io" and ".ldr", as Save as names it, where they were
##   "kingfisher_lock,_my_version.io".
## (#5, the booklet's tab, is tools/web/booklet_flow.mjs's.)
##
##   godot --path . --resolution 1440x900 --script src/dev/cadfixb_probe.gd -- --pictures=DIR
##   godot --headless --path . --script src/dev/cadfixb_probe.gd -- --checks
## The window for its pictures; the suite runs its checks headless (--checks).
extends SceneTree


## Every error the engine logs from here on, a script's with where it was.
class _Errors extends Logger:
	var lines: PackedStringArray = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, _code: String,
			rationale: String, _editor_notify: bool, _error_type: int,
			script_backtraces: Array[ScriptBacktrace]) -> void:
		var said: String = "%s (%s:%d, %s)" % [rationale, file, line, function]
		for trace: ScriptBacktrace in script_backtraces:
			if trace != null and not trace.is_empty():
				said += "\n" + trace.format(6)
		_lock.lock()
		lines.append(said)
		_lock.unlock()

	func since(from: int) -> PackedStringArray:
		_lock.lock()
		var said: PackedStringArray = lines.slice(from)
		_lock.unlock()
		return said


var _errors := _Errors.new()
var _main: Node
var _bar: ModelBar
var _shell: Shell
var _failures: int = 0
var _out: String = ""


func _initialize() -> void:
	OS.add_logger(_errors)
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _quiet() -> void:
	var calm: int = 0
	for _n: int in 900:
		var t0: int = Time.get_ticks_usec()
		await process_frame
		if Working.is_busy() or Time.get_ticks_usec() - t0 > 50000:
			calm = 0
		else:
			calm += 1
		if calm >= 5:
			return


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null and image.save_png(_out.path_join(name + ".png")) == OK:
		print("    picture: %s" % _out.path_join(name + ".png"))


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
			DirAccess.make_dir_recursive_absolute(_out)
	await process_frame
	Engine.max_fps = 0
	# Headless, a desk's window, as uxaudit14 walked it: the bin's tiles as
	# narrow as a person's.
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1440, 900)
	_main = load("res://src/main.tscn").instantiate()
	# No first visit's welcome over what is built here (godot-probe-traps).
	_main.set("_start_decided", true)
	root.add_child(_main)
	await _frames(150)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_bar = _main.get("_bar")
	_shell = _main.get("_shell")

	print("the kart, opened as File › Open opens it")
	var placed: int = await _bar.open_with_progress("res://models/kart.ldr")
	_bar.opened.emit(placed)
	await _quiet()
	_check("the kart is open: %d parts" % (_main.get("_world") as BrickWorld).brick_count(),
		(_main.get("_world") as BrickWorld).brick_count() > 40)

	await _exports()
	await _steps()
	await _names()
	await _bin()
	await _io_again()

	print("")
	OS.remove_logger(_errors)
	print("cadfixb: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	_main.queue_free()
	await _frames(10)
	quit(1 if _failures > 0 else 0)


## #10: the model's own files named as Save as names it.
func _exports() -> void:
	print("\nFile › Export's names (#10)")
	var store: ModelStore = _main.get("_store")
	_bar.call("_call_model", store, "Kingfisher Lock, my version")
	await _frames(4)
	_check("the model is called \"%s\"" % _bar.model_name(), _bar.model_name() == "Kingfisher Lock, my version")
	var folder: String = ProjectSettings.globalize_path("user://cadfixb_exports")
	DirAccess.make_dir_recursive_absolute(folder)
	var exports: Exports = _main.get("_exports")
	if not _check("File › Export is there", exports != null):
		return
	exports.folder = folder
	var said: String = await exports.studio_io()
	var io: String = folder.path_join("Kingfisher Lock, my version.io")
	_check("BrickLink Studio model: %s (\"%s\")" % [io.get_file(), said.left(120)], FileAccess.file_exists(io)
		and FileAccess.get_file_as_bytes(io).size() > 100)
	said = await _bar.export_now(folder)
	var ldraw: String = folder.path_join("Kingfisher Lock, my version" + _bar.ldraw_extension())
	_check("LDraw model: %s (\"%s\")" % [ldraw.get_file(), said.left(120)], FileAccess.file_exists(ldraw)
		and FileAccess.get_file_as_string(ldraw).count("\n1 ") > 10)
	_bar.call("_say", said)
	await _shot("10_exported")
	var snake: PackedStringArray = DirAccess.get_files_at(folder)
	_check("no file named the machine's way (%s)" % ", ".join(snake),
		not Array(snake).any(func(f: String) -> bool: return f.begins_with("kingfisher_lock")))


## #6: B after an edit, and Shift+N with nothing selected.
func _steps() -> void:
	print("\nThe timeline (#6)")
	var steps: StepsBar = _main.get("_steps")
	var builder: Builder = _main.get("_builder")
	var verbs: EditVerbs = _main.get("_verbs")
	await _main.call("_toggle_steps")
	await _quiet()
	_check("opened, unedited: B shows its first step (%s)" % _step_words(steps),
		steps.is_playing_back() and steps.short_of_end())
	await _main.call("_toggle_steps")
	await _quiet()
	_check("...and B again puts it away", not steps.is_playing_back())
	# A part taken off with the timeline put away: a hand's edit.
	var world: BrickWorld = _main.get("_world")
	var last: int = -1
	for brick: BrickWorld.Brick in world.bricks():
		last = brick.id
	verbs.select_found([last])
	await _frames(2)
	var taken: int = builder.remove_selection()
	await _quiet()
	_check("a part taken off by hand (%d)" % taken, taken == 1)
	await _main.call("_toggle_steps")
	await _quiet()
	_check("then B shows the last step, the model as it was left (%s)" % _step_words(steps),
		steps.is_playing_back() and not steps.short_of_end())
	await _shot("6_timeline_after_edit")
	# Shift+N with nothing selected: said why, where it said nothing.
	verbs.select_by("none")
	await _frames(2)
	_bar.call("_say", "")
	_key(KEY_N, true)
	await _frames(4)
	var said: String = _bar.status_text()
	_check("Shift+N with nothing selected says why: \"%s\"" % said,
		said.begins_with("Select the parts for the new step first"))
	await _shot("6_new_step_nothing_selected")
	# With a part selected it makes the step.
	# At the last step every part shows: the first is as good as any.
	verbs.select_found([world.bricks()[0].id])
	await _frames(2)
	_key(KEY_N, true)
	await _quiet()
	said = _bar.status_text()
	_check("...and with a part selected makes its step: \"%s\"" % said, said.begins_with("Made a new step"))
	await _main.call("_toggle_steps")
	await _quiet()


func _step_words(steps: StepsBar) -> String:
	return "shown %d of %d" % [int(steps.get("_shown")), int(steps.call("_length"))]


func _key(code: Key, shift: bool) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.shift_pressed = shift
		key.pressed = down
		key.unicode = (0x4E if shift else 0x6E) if down else 0
		Input.parse_input_event(key)
		Input.flush_buffered_events()


## PartWords' rules on the walk's names, at a tile's room (about 26
## letters in two lines): the kind and size first.
func _names() -> void:
	print("\nA name in a tile's room (#9)")
	var room: Callable = func(words: String) -> bool: return words.length() <= 26
	for pair: Array in [
			["Slope 45 2×2 Inverted with Holes and Flat Pin", "Slope 45 2×2 Inverted with Round Pin"],
			["Hinge Plate 1×2 Locking with 1 Finger on Side", "Hinge Plate 1×2 Locking with 2 Fingers on Side"],
			["Tile 2×2 with Groove and Round Hole", "Tile 2×2 with Groove and Round Pin"],
			["Wing 2×4 Left without Chamfer", "Wing 2×4 Right without Chamfer"]]:
		# The bin's rule (PartsDock.fit_name): kind first.
		var cut: String = PartWords.cut(str(pair[0]), room, true)
		var apart: String = PartWords.apart(str(pair[0]), str(pair[1]), room)
		var kind: String = str(pair[0]).get_slice(" ", 0)
		_check("\"%s\" reads \"%s\", beside its twin \"%s\"" % [pair[0], cut, apart],
			cut.begins_with(kind) and (apart.is_empty() or apart.begins_with(kind))
			and apart != PartWords.apart(str(pair[1]), str(pair[0]), room))


## The bin's searches at the window's width: every tile's name keeps its kind.
func _bin() -> void:
	print("\nThe bin's names (#9)")
	_main.call("_rail_chosen", "parts", "left")
	await _quiet()
	var dock: Control = _main.call("parts_dock")
	if not _check("the bin is out", dock != null and dock.is_visible_in_tree()):
		return
	# The search's index is made on a worker from the dock's first fill: a
	# search typed before it is done waits for it.
	var library: PartLibrary = _main.get("_library")
	library.prepare_search(true)
	for _n: int in 1200:
		if library.search_ready():
			break
		await process_frame
	_check("the parts' search is ready", library.search_ready())
	var grid: Control = dock.get("_grid")
	for pair: Array in [["slope 45", "Slope"], ["hinge", "Hinge"], ["tile 2x2", "Tile"], ["plate 1 x 2", "Plate"]]:
		var asked: String = pair[0]
		dock.call("search_for", asked)
		# Its first results on the frame, the whole catalogue's ranking a
		# moment after, from a worker: until the first tile is one asked for.
		var first: String = ""
		for _n: int in 1200:
			await process_frame
			first = _first_tile(grid)
			if first.begins_with(str(pair[1])) and _n > 30:
				break
		await _quiet()
		await _frames(6)
		_check("\"%s\": its first tile is a %s (%s)" % [asked, pair[1], _first_tile(grid)],
			_first_tile(grid).begins_with(str(pair[1])))
		var lost: Array[String] = []
		var seen: int = 0
		var kinds: Dictionary = {}
		for cell: Variant in grid.get("_pool"):
			var tile: Control = cell
			if not tile.visible or tile.get("info") == null or int(tile.get("index")) < 0:
				continue
			var shown: String = (tile.get("name_label") as Label).text
			var whole: String = PartsBin.said_name(tile.get("info"))
			var kind: String = whole.get_slice(" ", 0)
			seen += 1
			kinds[kind] = int(kinds.get(kind, 0)) + 1
			if not shown.begins_with(kind):
				lost.append("\"%s\" for \"%s\"" % [shown, whole])
		_check("\"%s\": %d tiles in sight %.0f units wide (%s), every name its kind first%s" % [asked, seen,
			(grid.get("cell") as Vector2).x,
			", ".join(kinds.keys().map(func(k: String) -> String: return "%d %s" % [kinds[k], k])),
			"" if lost.is_empty() else ": not " + "; ".join(lost.slice(0, 6))],
			seen >= 6 and lost.is_empty())
		await _shot("9_bin_" + asked.replace(" ", "_"))


## The whole name of the first tile in sight, "" for none.
func _first_tile(grid: Control) -> String:
	var best: int = 1 << 30
	var name: String = ""
	for cell: Variant in grid.get("_pool"):
		var tile: Control = cell
		if tile.visible and tile.get("info") != null and int(tile.get("index")) >= 0 \
				and int(tile.get("index")) < best:
			best = int(tile.get("index"))
			name = PartsBin.said_name(tile.get("info"))
	return name


## uxaudit14's walk saw "String formatting error: a number is required" once,
## two seconds after a model's exported .io was opened again in a second tab
## at 1024. Here the same at 1024 x 768: the orrery, a model of sub-models and
## its author's steps, called "Kingfisher Lock, my version", exported as
## BrickLink Studio's .io and opened again as From a file opens it (a tab of
## its own, "… 2"), the timeline and the booklet's panel opened on it, then
## ten seconds of the studio as it is: no script error at all.
func _io_again() -> void:
	print("\nAn exported .io opened again in a second tab, at 1024 (uxaudit14, below the ten)")
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1024, 768)
	var from: int = _errors.lines.size()
	var file: String = ProjectSettings.globalize_path("res://models/orrery.ldr")
	var placed: int = await _open_beside(FileAccess.get_file_as_bytes(file), file.get_file())
	_check("the orrery open in a tab of its own: %d parts" % placed, placed > 400)
	var store: ModelStore = _main.get("_store")
	_bar.call("_call_model", store, "Kingfisher Lock, my version")
	await _quiet()
	var folder: String = ProjectSettings.globalize_path("user://cadfixb_io_again")
	DirAccess.make_dir_recursive_absolute(folder)
	var exports: Exports = _main.get("_exports")
	exports.folder = folder
	var said: String = await exports.studio_io()
	var io: String = folder.path_join("Kingfisher Lock, my version.io")
	if not _check("exported: %s" % said.left(140), FileAccess.file_exists(io)):
		return
	var again: int = await _open_beside(FileAccess.get_file_as_bytes(io), io.get_file())
	var docs: Object = _main.get("_docs")
	var titles: Array = (docs.get("views") as Array).map(func(view: Variant) -> String:
		return str(_main.call("_title_of", view)))
	_check("...opened again from its file in a tab of its own: %d of %d parts, the tabs %s" % [again, placed,
		titles], again == placed and titles.has("Kingfisher Lock, my version 2"))
	await _main.call("_toggle_steps")
	await _quiet()
	_main.call("toggle_booklet")
	await _quiet()
	for _n: int in 600:
		await process_frame
	await _shot("io_again_1024")
	var errors: PackedStringArray = _errors.since(from)
	_check("no script error from the open to ten seconds after (%d)%s" % [errors.size(),
		"" if errors.is_empty() else ":\n      " + "\n      ".join(errors.slice(0, 4))], errors.is_empty())


## [param bytes], a file called [param file_name], opened as File › Open ›
## From a file opens one (ModelBar._import's picker): read as the picker reads
## it, in a tab of its own, said. The parts placed, 0 when it did not open.
func _open_beside(bytes: PackedByteArray, file_name: String) -> int:
	var made: Dictionary = ModelFilePicker.read(bytes, file_name, _main.get("_library"))
	if not str(made["error"]).is_empty():
		_check("%s read: %s" % [file_name, made["error"]], false)
		return 0
	var by: Builder.Intent = Builder.carry()
	if not await _bar.ask_to_replace("“%s”" % file_name, by):
		_check("%s: the open was asked and refused" % file_name, false)
		return 0
	var s: ModelStore = _bar.store
	var result: Dictionary = await s.open_text_fetched(by, str(made["text"]), file_name.get_basename())
	if not str(result["error"]).is_empty():
		_check("%s opened: %s" % [file_name, result["error"]], false)
		return 0
	_bar.opened.emit(int(result["placed"]))
	_bar.call("_say", "Opened %d parts" % int(result["placed"]) + ModelBar.left_out_words(result)
		+ ModelBar.looks_words(s))
	await _quiet()
	return int(result["placed"])
