## What the autosave writes when the model changes while it is being made:
## always the model as it is, never a half copy or an older one.
##
##   godot --headless --path . --script src/dev/autosave_bytes_probe.gd -- --bytes-in=DIR
##
## A big model's autosave is made over frames (ModelStore._autosave_paced),
## its copies of the model a slice at a time since savecopy. For each set,
## opened from its file: a part painted and the autosave left to write it;
## then, each while the autosave is being made, another part painted, an
## undo, a redo, a Save, and a write as the app quits or reloads
## (ModelStore.write_now); then a section broken out (its top 40 parts), and
## an edit, an undo and a quit while that is being made. Checked each time:
## the autosave written once the model settles is, byte for byte, what is
## written of the model in one go at that moment (Save's own write, without
## its steps); nothing else was written to it meanwhile; a Save's file is
## what Save writes then; a quit's autosave is the model at that moment, and
## the write going on writes nothing over it.
##
## Every file written goes to DIR (--bytes-in=), named by set and scene, so
## the same run on a checkout from before savecopy can be compared with it
## byte for byte.
extends SceneTree

const SETS := {
	"10176-1": "res://vendor/omr/files/10176-1.mpd",
	"10194-1": "res://vendor/omr/files/10194-1.mpd",
	"orthanc": "res://models/orthanc.ldr",
}

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _out: String = ""
var _scene_count: int = 0
## Each hash the autosave had while a scene went on -> true.
var _hashes: Dictionary = {}


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
		_watch()


func _watch() -> void:
	if FileAccess.file_exists(ModelStore.autosave()):
		_hashes[FileAccess.get_md5(ModelStore.autosave())] = true


func _run() -> void:
	await process_frame
	var names: Array = SETS.keys()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sets="):
			names = Array(arg.trim_prefix("--sets=").split(",", false))
		elif arg.begins_with("--bytes-in="):
			_out = arg.trim_prefix("--bytes-in=")
	if _out.is_empty():
		_check("--bytes-in=DIR given", false)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	# A probe keeps no working model unless it turns that on (Main).
	_store.keeps = true
	for name: String in names:
		if not SETS.has(name):
			_check("%s is a set this probe knows" % name, false)
			continue
		await _one_set(name, SETS[name])
	print("")
	print("autosave bytes probe: %s (%d files in %s)" % ["%d FAILED" % _failures
		if _failures > 0 else "every autosave the model as it was", _scene_count, _out])
	quit(1 if _failures > 0 else 0)


## Frames until the model is laid, nothing is on its way, and the working
## model is written as it stands; then a few more.
func _settled(within_ms: int = 240000) -> bool:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		_watch()
		if not _world.is_being_laid() and _store.awaited.is_empty() and _store.written():
			await _frames(30)
			return true
	return false


## Frames until the autosave is being made; how many, or -1.
func _into_making(within_ms: int = 30000) -> int:
	var began: int = Time.get_ticks_msec()
	var frames: int = 0
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		_watch()
		frames += 1
		if bool(_store.get("_autosaving")):
			return frames
	return -1


func _one_set(name: String, path: String) -> void:
	print("")
	print("%s:" % name)
	var placed: int = int(_main.call("_open", ProjectSettings.globalize_path(path)))
	_check("%s opens (%d parts)" % [name, placed], placed > 0)
	if placed <= 0:
		return
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_check("%s: opened and written within 240 s" % name, await _settled())
	var standing: Array = _world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(brick.id))
	standing.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool: return a.id < b.id)
	var at: Callable = func(share: float) -> BrickWorld.Brick:
		return standing[int(standing.size() * share)]
	await _scenes(name, "", at)
	var tops: Array = standing.duplicate()
	tops.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool:
		return a.transform.origin.y > b.transform.origin.y \
			or a.transform.origin.y == b.transform.origin.y and a.id < b.id)
	var ids := PackedInt64Array()
	for brick: BrickWorld.Brick in tops.slice(0, 40):
		ids.append(brick.id)
	var sections: Sections = (_main.get("_shell") as Node).get("sections").get("sections")
	var said: Dictionary = sections.break_out_parts(ids)
	_main.call("_on_model_edited")
	print("    broken out: %s" % str(said.get("words", "")))
	_check("%s: a section broken out" % name, not _world.broken_out.is_empty())
	await _scene(name, "out", func() -> void: pass, Callable())
	await _scenes(name, "out ", at)


## The scenes, on [param name] as it stands; [param at] a part by its share
## of the parts.
func _scenes(name: String, prefix: String, at: Callable) -> void:
	await _scene(name, prefix + "edit", _paint.bind(at.call(0.5)), Callable())
	await _scene(name, prefix + "edit, then an edit while it is made", _paint.bind(at.call(0.31)),
		_paint.bind(at.call(0.62)))
	await _scene(name, prefix + "edit, then undo while it is made", _paint.bind(at.call(0.27)),
		_undo)
	if prefix.is_empty():
		# Undone while it is made, then redone while that is made.
		await _scene(name, "edit, undo while it is made, redo while that is",
			_paint_then_undo.bind(at.call(0.71)), _redo)
		await _scene(name, "edit, then Save while it is made", _paint.bind(at.call(0.43)),
			_save.bind(name))
	await _scene(name, prefix + "edit, then a quit while it is made", _paint.bind(at.call(0.83)),
		_quit.bind(name, prefix))


func _paint(brick: BrickWorld.Brick) -> void:
	_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
	_main.call("_on_model_edited")


func _undo() -> void:
	_builder.undo()
	_main.call("_on_model_edited")


## [param brick] painted, and undone while its autosave is made; then frames
## until that autosave has let go, so the one made next is the undo's. Or
## until the undo's has begun in its place: one still making its text 2.5 s
## after the undo (pre261's on Orthanc) gives way to the undo's.
func _paint_then_undo(brick: BrickWorld.Brick) -> void:
	_paint(brick)
	_check("the paint's autosave began", await _into_making() >= 0)
	var paints: int = int(_store.get("_autosaves"))
	_undo()
	# From savecopy2 a make goes on through an edit and takes it in: the redo
	# comes while the make that writes the undo is made, the same one. Before,
	# the undo dropped the paint's make, and the redo waits for the undo's own.
	if _store.get("_made_in_ms") != null:
		return
	var began: int = Time.get_ticks_msec()
	while bool(_store.get("_autosaving")) and int(_store.get("_autosaves")) == paints \
			and Time.get_ticks_msec() - began < 60000:
		await process_frame
		_watch()


func _redo() -> void:
	_builder.redo()
	_main.call("_on_model_edited")


func _save(name: String) -> void:
	var file_name: String = "bytes %s" % name
	var ok: bool = _store.save_as(file_name, true)
	_check("%s: Save while the autosave is made" % name, ok)
	var path: String = ModelStore.saved_path(file_name)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	_check("%s: Save's file is what Save writes of the model then" % name,
		bytes == _store.saved_text().to_utf8_buffer())
	_keep(name, "saved file", bytes)


## As the app quits or reloads (Main._exit_tree): the model written as it is,
## and the write going on let go.
func _quit(name: String, prefix: String) -> void:
	var now: PackedByteArray = _one_go()
	_store.write_now()
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(ModelStore.autosave())
	_check("%s, %squit: the autosave is the model at that moment" % [name, prefix], bytes == now)
	_keep(name, prefix + "quit's autosave", bytes)
	_hashes[FileAccess.get_md5(ModelStore.autosave())] = true


## What is written of the model in one go now: Save's own write, without its
## steps, as the autosave writes it.
func _one_go() -> PackedByteArray:
	var text: String = _store.call("_with_bom", _store.call("_saving", _store.title, false, ""))
	# Its journal line first, where the build writes one (docbind: the file the
	# work is, in the work's own write).
	if _store.has_method("journal_line"):
		text = str(_store.call("journal_line", _store.title)) + text
	return text.to_utf8_buffer()


func _keep(name: String, what: String, bytes: PackedByteArray) -> void:
	_scene_count += 1
	var file := FileAccess.open(_out.path_join("%s__%02d_%s.ldr" % [name, _scene_count,
		what.replace(" ", "_").replace(",", "").replace("'", "")]), FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


## [param first] done; with a [param during], that done once the autosave of
## it is being made. Then frames until the autosave has written the model:
## that file kept and judged.
func _scene(name: String, what: String, first: Callable, during: Callable) -> void:
	_hashes.clear()
	var before: String = FileAccess.get_md5(ModelStore.autosave()) \
		if FileAccess.file_exists(ModelStore.autosave()) else ""
	await first.call()
	var waited: int = -2
	if during.is_valid():
		waited = await _into_making()
		_check("%s, %s: the autosave began" % [name, what], waited >= 0)
		await during.call()
	var calm: bool = await _settled()
	_check("%s, %s: written once it settles" % [name, what], calm)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(ModelStore.autosave())
	var final: String = FileAccess.get_md5(ModelStore.autosave())
	var now: PackedByteArray = _one_go()
	_check("%s, %s: the autosave is the model as it is (%d bytes, %s)" % [name, what, bytes.size(),
		final.left(8)], bytes == now)
	var others: Array = []
	for hash: String in _hashes:
		if hash != before and hash != final:
			others.append(hash.left(8))
	_check("%s, %s: nothing else written to it meanwhile %s" % [name, what, str(others)],
		others.is_empty())
	print("    %s: %d bytes%s" % [what, bytes.size(),
		"" if waited < 0 else ", the second act %d frames into the making" % waited])
	_keep(name, what, bytes)
