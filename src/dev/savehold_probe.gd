## savehold: a held autosave belongs to the model and file it was made as
## (savereview9 F1), and what a making leaves beside the autosave is swept
## once the autosave is read at start (savereview9 F2).
##
##   godot --headless --path . --script src/dev/savehold_probe.gd -- \
##     [--sh-cases=land,new,begin,rename,open,sweep]
##
## Each held case lays a grid of 45 x 45 bricks of the app's own (paced: over
## 300 parts), saves it as "sh_<case>", paints a part, and paints another while
## that autosave's text is made on the worker, so the file made is held
## (ModelStore._held). Then, with no edit for 0.75 s:
##   land    a part painted: the held file lands, under sh_land and its file
##   new     File, New (Main.clear_model)
##   begin   a design begun over it (ModelStore.begin)
##   rename  its saved file renamed (ModelStore.rename_saved, Main._called_now)
##   open    another model opened (10194-1)
## After each act but land: no held file at once; no write of the autosave
## after the act is the model before's; once settled the autosave and
## autosave_file.json are the model now on the baseplate's, its own file named.
##   sweep   beside the autosave, the files a killed making leaves (its .held
##           and its worker's .<usec>.part) and names like them that are not;
##           and the same names among the person's models. Then
##           ModelStore.restore_fetched, as the app's start runs it: the model
##           brought back is the autosave's, its leftovers gone, every other
##           file kept.
extends SceneTree

const OTHER := "res://vendor/omr/files/10194-1.mpd"
const SIDE := 45
## The names a making leaves on disk, as ModelStore writes them (its
## HELD_SUFFIX and PART_SUFFIX): spelt out, so the probe runs on savecopy3
## before savehold too, where its held cases fail.
const HELD := ".held"
const PART := ".part"

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _standing: Array = []
var _cases: PackedStringArray = PackedStringArray(["land", "new", "begin", "rename", "open", "sweep"])
var _frame: int = 0
var _seen: String = ""
var _seen_own: String = ""
## Each write of the autosave seen: [frame, md5, its model's title, what
## autosave_file.json says with it].
var _writes: Array = []
## Frames at which the autosave on disk and autosave_file.json beside it
## named different models (what a kill then brings back bound to no file,
## savereview9 F1): [frame, the autosave's title, the json].
var _apart: Array = []


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _watch() -> void:
	_frame += 1
	if not FileAccess.file_exists(ModelStore.autosave()):
		return
	var now: String = FileAccess.get_md5(ModelStore.autosave())
	var own: String = _own_file()
	if now == _seen and own == _seen_own:
		return
	var title: String = _title_in(ModelStore.autosave())
	if now != _seen:
		_writes.append([_frame, now, title, own])
	_seen = now
	_seen_own = own
	# Either moved: what a restore would read now names its model as the json
	# beside it does, or the model comes back bound to no file.
	if own.get_slice(" / ", 0) != title:
		_apart.append([_frame, title, own])


## The model's name as a restore reads it from its file (ModelStore.title_in,
## as _autosaved does): an .mpd's first line is its first sub-model's FILE.
static func _title_in(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return ModelStore.title_in(FileAccess.get_file_as_string(path), "")


## autosave_file.json as "title / file".
static func _own_file() -> String:
	var path: String = TabSession.path("autosave_file.json")
	if not FileAccess.file_exists(path):
		return "(none)"
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return str((data as Dictionary).get("title", "?")) + " / " + str((data as Dictionary).get("file", "?")) \
		if data is Dictionary else "?"


## What autosave_file.json should say of the model on the baseplate now.
func _own_now() -> String:
	var known: String = str(_store.get("_known_path"))
	return "%s / %s" % [_store.title, known.trim_prefix(ModelStore.SAVE_DIR)
		if known.begins_with(ModelStore.SAVE_DIR) else ""]


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
		_watch()


func _held() -> Dictionary:
	return _store.get("_held")


func _held_file() -> String:
	return ModelStore.autosave() + HELD


func _run() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sh-cases="):
			_cases = arg.trim_prefix("--sh-cases=").split(",", false)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = true
	Engine.max_fps = 60
	for case: String in _cases:
		print("")
		print("%s:" % case)
		if case == "sweep":
			await _sweep()
		elif ["land", "new", "begin", "rename", "open"].has(case):
			await _held_case(case)
		else:
			_check("%s is a case this probe knows" % case, false)
	print("")
	print("savehold probe: %s" % ("%d FAILED" % _failures if _failures > 0 else "0 FAIL"))
	quit(1 if _failures > 0 else 0)


func _settled(within_ms: int = 300000) -> bool:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		_watch()
		if not _world.is_being_laid() and _store.awaited.is_empty() and _store.written() \
				and _held().is_empty():
			await _frames(10)
			return true
	return false


func _into_making(within_ms: int = 60000) -> int:
	var began: int = Time.get_ticks_msec()
	var frames: int = 0
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		_watch()
		frames += 1
		if bool(_store.get("_autosaving")):
			return frames
	return -1


## Frames until the making's snapshot is whole and its text is made on the
## worker (BrickWorld.snapshot_said is a new one at its last slice), -1 when
## the making ended first.
func _into_worker(before: Variant, within_ms: int = 60000) -> int:
	var began: int = Time.get_ticks_msec()
	var frames: int = 0
	while Time.get_ticks_msec() - began < within_ms:
		if not bool(_store.get("_autosaving")):
			return -1
		if not is_same(_world.get("snapshot_said"), before):
			return frames
		await _frames(1)
		frames += 1
	return -1


## A grid of the app's own, saved as [param name].
func _lay(name: String) -> bool:
	_main.call("clear_model")
	await _frames(4)
	var laid: int = 0
	for x: int in SIDE:
		for z: int in SIDE:
			var at := Transform3D(Basis.IDENTITY, Vector3(x * 80, 24, z * 80))
			var brick_id: int = _world.add_brick("3001", [4, 14, 1, 2][(x + z) % 4], at)
			if brick_id != 0:
				_builder.register(brick_id, "3001", at)
				laid += 1
	_main.call("_on_model_edited")
	if not await _settled():
		return false
	_standing = _world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(brick.id))
	_standing.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool: return a.id < b.id)
	DirAccess.remove_absolute(ModelStore.saved_path(name))
	if not _store.save_as(name):
		return false
	await _frames(2)
	return laid == SIDE * SIDE and await _settled()


func _part(share: float) -> BrickWorld.Brick:
	var n: int = int(_standing.size() * fposmod(share, 1.0))
	for step: int in _standing.size():
		var brick: BrickWorld.Brick = _standing[(n + step) % _standing.size()]
		if _world.get_brick(brick.id) == brick and not _world.in_hand(brick.id):
			return brick
	return _standing[n]


func _paint(brick: BrickWorld.Brick) -> void:
	_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
	_main.call("_on_model_edited")


## A part painted, and another while its autosave's text is made on the
## worker: the file made is held. Whether it is.
func _make_held() -> bool:
	for attempt: int in 6:
		await _settled()
		_paint(_part(0.31 + 0.07 * attempt))
		if await _into_making() < 0:
			continue
		if await _into_worker(_world.get("snapshot_said")) < 0:
			continue
		_paint(_part(0.57 + 0.07 * attempt))
		var began: int = Time.get_ticks_msec()
		while bool(_store.get("_autosaving")) and Time.get_ticks_msec() - began < 60000:
			await _frames(1)
		if not _held().is_empty():
			return true
	return false


func _held_case(case: String) -> void:
	var a_title: String = "sh_" + case
	if not await _lay(a_title):
		_check("%s: the grid is laid and saved as %s" % [case, a_title], false)
		return
	var a_own: String = _own_now()
	_check("%s: saved as %s, bound to its file (%s)" % [case, a_title, a_own],
		a_own == "%s / %s.ldr" % [a_title, a_title])
	# Held, and still held 45 frames on with no edit: on a loaded box the
	# next autosave may be begun meanwhile (its oldest change 8 s old) and
	# land over it, so it is made again.
	var held: bool = false
	var held_md5: String = ""
	var held_title: String = ""
	for attempt: int in 3:
		if not await _make_held():
			continue
		held_md5 = FileAccess.get_md5(_held_file())
		held_title = _title_in(_held_file())
		await _frames(45)
		held = not _held().is_empty() and FileAccess.get_md5(_held_file()) == held_md5
		if held:
			break
	_check("%s: the file made while a part was painted is held, 45 frames on" % case, held)
	if not held:
		return
	print("    held: %s (%s), the autosave says \"%s\" with %s" % [_held_file().get_file(),
		held_md5.left(8), _title_in(ModelStore.autosave()), _own_file()])
	_writes.clear()
	_apart.clear()
	var acted_at: int = _frame
	match case:
		"land":
			_paint(_part(0.83))
		"new":
			_main.call("clear_model")
		"begin":
			_store.begin("sh_begun")
		"rename":
			DirAccess.remove_absolute(ModelStore.saved_path("sh_renamed"))
			var said: String = _store.rename_saved(a_title, "sh_renamed")
			_check("rename: %s renamed (%s)" % [a_title, said if not said.is_empty() else "ok"],
				said.is_empty())
		"open":
			var placed: int = int(_main.call("_open", ProjectSettings.globalize_path(OTHER)))
			var playback: BuildPlayback = _main.get("_playback")
			if playback != null:
				playback.stop()
			print("    10194-1 opened, %d parts placed" % placed)
	var b_title: String = _store.title
	print("    after %s: \"%s\" on the baseplate; held %s; the held file there: %s" % [case, b_title,
		str(not _held().is_empty()), str(FileAccess.file_exists(_held_file()))])
	if case == "land":
		_check("land: the held file is written at the next edit", FileAccess.get_md5(ModelStore.autosave())
			== held_md5)
		_check("land: autosave_file.json names %s with its file (%s)" % [a_title, _own_file()],
			_own_file() == "%s / %s.ldr" % [a_title, a_title])
		_check("land: the held file is %s's (\"%s\")" % [a_title, held_title], held_title == a_title)
		var settled_land: bool = await _settled()
		_check("land: settles", settled_land)
		_check("land: once settled the autosave is %s's with its file (%s, %s)" % [a_title,
			_title_in(ModelStore.autosave()), _own_file()], _title_in(ModelStore.autosave()) == a_title
			and _own_file() == "%s / %s.ldr" % [a_title, a_title])
		return
	_check("%s: nothing held of %s once %s is on the baseplate" % [case, a_title, b_title],
		_held().is_empty() and not FileAccess.file_exists(_held_file()))
	if case == "begin":
		# A design laid on what was there: its edit.
		_paint(_part(0.83))
	var settled: bool = await _settled()
	_check("%s: settles" % case, settled)
	var of_a: int = 0
	for entry: Array in _writes:
		print("      write at frame %d (%d after): \"%s\" with %s" % [int(entry[0]), int(entry[0]) - acted_at,
			str(entry[2]), str(entry[3])])
		if str(entry[1]) == held_md5 or (str(entry[2]) == a_title and b_title != a_title):
			of_a += 1
	_check("%s: no write of %s's autosave after %s (%d)" % [case, a_title, case, of_a], of_a == 0)
	for entry: Array in _apart.slice(0, 3):
		print("      apart at frame %d (%d after): the autosave \"%s\", autosave_file.json %s" % [int(entry[0]),
			int(entry[0]) - acted_at, str(entry[1]), str(entry[2])])
	_check("%s: at every frame after %s the autosave and autosave_file.json name one model (%d apart)"
		% [case, case, _apart.size()], _apart.is_empty())
	_check("%s: the autosave once settled is %s's (\"%s\")" % [case, b_title,
		_title_in(ModelStore.autosave())], _title_in(ModelStore.autosave()) == b_title)
	_check("%s: autosave_file.json once settled names %s with its own file (%s; %s)" % [case, b_title,
		_own_file(), _own_now()], _own_file() == _own_now())


# --- sweep -------------------------------------------------------------------

func _sweep() -> void:
	if not await _lay("sh_sweep"):
		_check("sweep: the grid is laid and saved", false)
		return
	_paint(_part(0.4))
	await _settled()
	var autosave: String = ModelStore.autosave()
	var own: String = autosave.get_file()
	var folder: String = autosave.get_base_dir()
	var good: String = FileAccess.get_md5(autosave)
	var good_title: String = _title_in(autosave)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(autosave)
	# What a killed making leaves, named as the store names them.
	var leftovers: Array = [own + HELD, "%s.%d%s" % [own, Time.get_ticks_usec(), PART],
		"%s.%d%s" % [own, 1, PART]]
	# Names like them that no making writes.
	var alike: Array = [own + ".x1.part", own + "..part", own + ".12.part.txt", "x" + own + ".held",
		own + ".held.1", "other.ldr.123.part", own + "-12.part", own + ".-5.part", own + ".+5.part",
		own + ".1 2.part"]
	for name: String in leftovers + alike:
		var file := FileAccess.open(folder.path_join(name), FileAccess.WRITE)
		file.store_buffer(bytes)
		file.close()
	# The same names among the person's models: never the autosave's.
	var person: Array = [own + HELD, "%s.%d%s" % [own, 7, PART]]
	for name: String in person:
		var file := FileAccess.open(ModelStore.SAVE_DIR + name, FileAccess.WRITE)
		file.store_string("0 a person's file\n")
		file.close()
	var placed: int = await _store.restore_fetched()
	await _frames(10)
	print("    restored: \"%s\", %d placed" % [_store.title, placed])
	_check("sweep: the model brought back is the autosave's (\"%s\", %d parts)" % [good_title, placed],
		_store.title == good_title and placed == SIDE * SIDE)
	_check("sweep: the autosave itself is kept, byte for byte", FileAccess.get_md5(autosave) == good)
	for name: String in leftovers:
		_check("sweep: %s, left by a making, is removed" % name, not FileAccess.file_exists(folder.path_join(name)))
	for name: String in alike:
		_check("sweep: %s, no making's, is kept" % name, FileAccess.file_exists(folder.path_join(name)))
		DirAccess.remove_absolute(folder.path_join(name))
	for name: String in person:
		_check("sweep: the person's %s is kept" % name, FileAccess.file_exists(ModelStore.SAVE_DIR + name))
		DirAccess.remove_absolute(ModelStore.SAVE_DIR + name)
	_check("sweep: autosave_file.json is kept (%s)" % _own_file(), _own_file() != "(none)")
