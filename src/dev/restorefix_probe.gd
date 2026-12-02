## restorefix: a tab or window killed just after a Save, before the next
## autosave lands, never brings back older work as the saved model (gaterev
## G2, live too). The autosave held the work before the last edit, the file the
## Save; the restore took the file as found for what that work knew, and its
## first Save wrote the older work over the save, the last edit gone, unasked.
## Now the file the work was made against is said beside the autosave by its
## bytes (ModelStore OWN_FILE "known"), and a Save since by its own ("saved").
##
## Each case runs the app (src/main.tscn), edits, saves and "kills" it: the
## files left as they are, the model cleared, and ModelStore.restore run as a
## start runs it. Then what came back, and what its first Save writes:
##   crashsave  G2 on a small model: edit, autosave lands, edit, Save, kill
##   crashbig   the same on Orthanc (paced Save, paced autosave)
##   saveas     Save as a new name after the autosave, then the kill: the
##              new name's file comes back
##   elsewhere  another window saves the file after the autosave, then the
##              kill: the work comes back, and Save asks before going over it
##   legacy     autosave_file.json from before it carried the file's bytes:
##              the same placing lines bound, others asked about
##   version    a version opened over a file another window saved since: Save
##              asks (open_version took the file as found too)
##   settled    edit, autosave lands, Save, the next autosave lands, kill: the
##              work comes back bound, its first Save writes unasked
##
##   godot --headless --path . --script src/dev/restorefix_probe.gd
##   RESTOREFIX_CASES=crashsave,hidden (default: all)
##   RESTOREFIX_OUT=/abs/dir (each case's bytes, to compare trees)
## Runs unchanged on pre261 (it names nothing only this branch has), where
## crashsave, crashbig, hidden, saveas, elsewhere and version fail.
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 3600.0
const CASES := ["crashsave", "crashbig", "saveas", "elsewhere", "legacy", "version", "settled"]
const ORTHANC := "res://models/orthanc.ldr"
## The colour each edit paints a part: one no fixture here has.
const MARK := 22

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _socket: Variant
var _rpc_id: int = 0
var _out: String = ""
var _tag: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	_checks += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("restorefix probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_bar = _main.get("_bar")
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	_out = OS.get_environment("RESTOREFIX_OUT")
	print("TREE %s" % ["restorefix" if _store.has_method("md5_of") else "pre261"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	var cases: Array = Array(OS.get_environment("RESTOREFIX_CASES").split(",", false))
	if cases.is_empty():
		cases = CASES.duplicate()
	for name: String in cases:
		_tag = name
		print("\n== %s" % name)
		var before: int = _failures
		var started: int = Time.get_ticks_msec()
		if name in CASES:
			await call("_case_" + name)
		else:
			_check("no such case %s" % name, false)
		print("CASE %s: %s (%.1f s)" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before), (Time.get_ticks_msec() - started) / 1000.0])
	print("\nrestorefix probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	_store.keeps = false
	_main.call("clear_model")
	_clear_models()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- files and acts ------------------------------------------------------------------


static func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


static func _put(path: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


static func _md5(bytes: PackedByteArray) -> String:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_MD5)
	sum.update(bytes)
	return sum.finish().hex_encode()


func _keep(label: String, bytes: PackedByteArray) -> void:
	if _out.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_put(_out.path_join("%s_%s.ldr" % [_tag, label]), bytes)


func _clear_models() -> void:
	var dir: DirAccess = DirAccess.open(MODELS)
	if dir == null:
		return
	for file: String in dir.get_files():
		dir.remove(file)


static func _own_file() -> String:
	var path: String = TabSession.path(ModelStore.OWN_FILE)
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "(none)"


## A small model of [param title]: three 2x4 bricks in two steps.
static func _small(title: String) -> PackedByteArray:
	return "\n".join(PackedStringArray(["0 " + title, "0 Name: " + title + ".ldr",
		"0 Author: restorefix", "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 1 80 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP",
		"1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP", ""])).to_utf8_buffer()


## [param bytes] with the colour of the first part line changed by one digit:
## the same size, another file (another window's save of one colour).
static func _mutate(bytes: PackedByteArray) -> PackedByteArray:
	var out: PackedByteArray = bytes.duplicate()
	var n: int = 0
	while n < out.size() - 3:
		if (n == 0 or out[n - 1] == 10) and out[n] == 49 and out[n + 1] == 32:
			var at: int = n + 2
			while at < out.size() and out[at] == 32:
				at += 1
			var end: int = at
			while end < out.size() and out[end] >= 48 and out[end] <= 57:
				end += 1
			if end > at:
				out[end - 1] = 52 if out[end - 1] != 52 else 49
				return out
		n += 1
	return out


## Part lines of [param bytes] in the colour [constant MARK].
static func _marked(bytes: PackedByteArray) -> int:
	var count: int = 0
	for line: String in bytes.get_string_from_utf8().split("\n"):
		var fields: PackedStringArray = line.strip_edges().split(" ", false)
		if fields.size() >= 15 and fields[0] == "1" and fields[1] == str(MARK):
			count += 1
	return count


## Frames until [param done] says so or [param seconds] pass (a loaded box's
## frames are of any length). Whether it said so.
func _until(done: Callable, seconds: float) -> bool:
	var by: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not bool(done.call()):
		if Time.get_ticks_msec() > by:
			return false
		await process_frame
	return true


func _settled() -> void:
	await _until(func() -> bool: return not _store.laying and _store.awaited.is_empty(), 600.0)
	await _frames(8)


## [param bytes] put at the file their title names, every other model gone,
## and opened as open_model opens it. The file.
func _fresh(bytes: PackedByteArray, file: String) -> String:
	_store.keeps = false
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	_clear_models()
	var path: String = ModelStore.saved_path(ModelStore.title_in(bytes.get_string_from_utf8(), file))
	_put(path, bytes)
	_main.call("clear_model")
	await _frames(4)
	var said: String = await _say("open_model", {"name": path.get_file().get_basename()})
	await _settled()
	if not said.begins_with("Opened"):
		print("  open %s: %s" % [path.get_file(), said.get_slice("\n", 0).left(160)])
	return path


## The model bar's Save, as a press. Given [param kill], the run is killed
## the moment the file is written (the store's saved signal, before any
## frame its next autosave could begin in): nothing more is autosaved.
func _save(kill: bool = false) -> Array:
	var answer: Array = []
	var stop: Callable = func(_name: String) -> void: _store.keeps = false
	if kill:
		_store.saved.connect(stop, CONNECT_ONE_SHOT)
	_saved_into(answer)
	await _until(func() -> bool: return not answer.is_empty(), 900.0)
	if kill and _store.saved.is_connected(stop):
		_store.saved.disconnect(stop)
	await _frames(4)
	return [not answer.is_empty() and bool(answer[0]), (_bar.get("_status") as Label).text]


func _saved_into(answer: Array) -> void:
	answer.append(await _bar._on_save())


func _say(tool: String, arguments: Dictionary) -> String:
	_rpc_id += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _rpc_id,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text: String = ""
	if answer is Dictionary:
		if (answer as Dictionary).has("error"):
			text = "ERROR " + JSON.stringify(answer["error"])
		for block: Dictionary in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
			text += str(block.get("text", ""))
	var lines: PackedStringArray = text.split("\n")
	while lines.size() > 1 and (lines[0].begins_with("Tab ") or lines[0].begins_with("Careful")):
		lines.remove_at(0)
	return "\n".join(lines)


## The [param which]th part painted [constant MARK], as an edit.
func _paint(which: int) -> void:
	var bricks: Array = _world.bricks()
	if bricks.is_empty():
		print("  no brick to paint")
		return
	var brick: BrickWorld.Brick = bricks[which % bricks.size()]
	_builder.paint_brick(brick.id, MARK)
	_store.touch()


## The autosave written by the store's own tick, waited for.
func _autosave_lands() -> bool:
	_store.keeps = true
	await _until(func() -> bool: return _store.written(), 900.0)
	await _frames(10)
	return _store.written()


func _offer() -> ReloadOffer:
	return _main.get("_reload_offer")


func _offer_showing() -> bool:
	return _offer() != null and _offer().showing()


func _dismiss() -> void:
	if _offer() != null:
		_offer().dismiss()


## The once-a-second look for saves made elsewhere, now.
func _poll() -> void:
	_main.set("_tabs_looked", 0)
	_main.call("_watch_other_tabs")
	await _frames(2)


## The kill: nothing more written, the model cleared, then the start's
## restore over the files as they were left ([param autosave] put back as
## it was at the kill). How many parts came back.
func _kill_and_restore(autosave: PackedByteArray) -> int:
	_store.keeps = false
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	# Put back only if it differs: a kill leaves the files as they are, their
	# times too, and the restore reads the autosave's time (restorefix4).
	if _bytes(ModelStore.autosave()) != autosave:
		_put(ModelStore.autosave(), autosave)
	var back: int = _store.restore()
	await _settled()
	_bar._name.text = _store.title
	print("  restored %d as “%s”, its file %s; autosave_file.json %s" % [back, _store.title,
		str(_store.get("_known_path")).get_file(), _own_file().left(200)])
	return back


## What a model's file holds of this probe's edits, its whole bytes compared.
func _say_file(label: String, path: String) -> PackedByteArray:
	var bytes: PackedByteArray = _bytes(path)
	print("  %s: %d marked part lines, md5 %s" % [label, _marked(bytes), _md5(bytes)])
	return bytes


# -- cases ---------------------------------------------------------------------------


## G2: two edits, the autosave landing with the first, a Save with both,
## and the kill within the autosave's delay of the second.
func _case_crashsave() -> void:
	await _crash_after_save(_small("Crash"), "Crash.ldr")


func _case_crashbig() -> void:
	if not FileAccess.file_exists(ORTHANC):
		_check("Orthanc is here (%s)" % ORTHANC, false)
		return
	await _crash_after_save(FileAccess.get_file_as_bytes(ORTHANC), "orthanc.ldr")


func _crash_after_save(base: PackedByteArray, file: String) -> void:
	var path: String = await _fresh(base, file)
	print("  opened %s: %d parts, %d marked" % [path.get_file(), _world.brick_count(), _marked(base)])
	_paint(0)
	_check("the first edit's autosave lands", await _autosave_lands())
	var landed: PackedByteArray = _bytes(ModelStore.autosave())
	_paint(1)
	# Both edits on the baseplate as saved: what the person last saw.
	var seen: int = _world_marked()
	var saved: Array = await _save(true)
	var save_bytes: PackedByteArray = _say_file("the Save", path)
	print("  Save %s (%s); autosave_file.json %s" % [saved[0], saved[1], _own_file().left(200)])
	var auto_now: PackedByteArray = _say_file("the autosave", ModelStore.autosave())
	_check("the kill: the autosave holds the work before the last edit, the file both",
		bool(saved[0]) and auto_now == landed and _marked(save_bytes) > _marked(auto_now))
	var back: int = await _kill_and_restore(auto_now)
	print("  on the baseplate: %d marked parts (the Save had %d)" % [_world_marked(), seen])
	_check("what comes back holds the Save's last edit (the newest of the two)",
		back > 0 and _world_marked() == seen)
	var first: Array = await _save()
	var after: PackedByteArray = _say_file("after the first Save", path)
	_keep("after", after)
	_check("the first Save after the restore keeps the edit the Save before the kill held, or asks",
		_marked(after) == _marked(save_bytes) or (not bool(first[0]) and after == save_bytes))
	_dismiss()


## Parts of the model on the baseplate in [constant MARK].
func _world_marked() -> int:
	var count: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.color_code == MARK:
			count += 1
	return count


## Save as a new name after the autosave landed, the kill before the next.
func _case_saveas() -> void:
	var base: PackedByteArray = _small("Asfirst")
	var path: String = await _fresh(base, "Asfirst.ldr")
	_paint(0)
	_check("the edit's autosave lands", await _autosave_lands())
	var landed: PackedByteArray = _bytes(ModelStore.autosave())
	_paint(1)
	# Saved as the app saves, then the kill before the frame its autosave
	# follows in (no frame between).
	var ok: bool = _store.save_as("Assecond")
	_store.keeps = false
	var second: String = ModelStore.saved_path("Assecond")
	var save_bytes: PackedByteArray = _say_file("Save as Assecond", second)
	_say_file("Asfirst, as it was", path)
	_check("save as: written, the autosave still the first edit's",
		ok and _marked(save_bytes) == 2 and _bytes(ModelStore.autosave()) == landed)
	await _kill_and_restore(landed)
	_check("Assecond, with both edits, comes back", _store.title == "Assecond" and _world_marked() == 2
		and _store.is_own_file(second))
	var first: Array = await _save()
	var after: PackedByteArray = _say_file("Assecond after the first Save", second)
	_check("the first Save keeps both edits in Assecond", bool(first[0]) and _marked(after) == 2)
	_check("Asfirst is left as it was", _marked(_bytes(path)) == 0)
	_dismiss()


## Another window saves the model after this one's autosave landed (the same
## size, one colour digit), then this one is killed.
func _case_elsewhere() -> void:
	var base: PackedByteArray = _small("Elsewhere")
	var path: String = await _fresh(base, "Elsewhere.ldr")
	_paint(0)
	_check("the edit's autosave lands", await _autosave_lands())
	_store.keeps = false
	var landed: PackedByteArray = _bytes(ModelStore.autosave())
	var theirs: PackedByteArray = _mutate(base)
	_put(path, theirs)
	await _kill_and_restore(landed)
	_check("this window's work comes back", _world_marked() == 1)
	var first: Array = await _save()
	_check("its first Save does not go over the other window's save unasked",
		not bool(first[0]) and _bytes(path) == theirs)
	await _poll()
	print("  refused \"%s\"; offer showing %s" % [str(_store.refused).left(160), _offer_showing()])
	_check("...and the person is asked (reload it, or keep theirs)", _offer_showing())
	if _offer_showing():
		_offer().keep()
		var kept: Array = await _save()
		_check("Keep mine, then Save: written", bool(kept[0]) and _marked(_bytes(path)) == 1)
	_dismiss()


## autosave_file.json as it was written before it carried the file's bytes.
func _case_legacy() -> void:
	var base: PackedByteArray = _small("Legacy")
	var own: String = TabSession.path(ModelStore.OWN_FILE)
	for variant: String in ["same", "changed"]:
		var path: String = await _fresh(base, "Legacy.ldr")
		_paint(0)
		_check("%s: the edit's autosave lands" % variant, await _autosave_lands())
		_store.keeps = false
		var landed: PackedByteArray = _bytes(ModelStore.autosave())
		if variant == "same":
			_put(path, landed)
		else:
			_put(path, _mutate(base))
		var held: PackedByteArray = _bytes(path)
		_put(own, JSON.stringify({"title": "Legacy", "file": "Legacy.ldr"}).to_utf8_buffer())
		_store.set("_own_file_said", "")
		await _kill_and_restore(landed)
		_paint(2)
		var first: Array = await _save()
		var after: PackedByteArray = _bytes(path)
		if variant == "same":
			_check("same: the first Save writes, unasked", bool(first[0]) and after != held)
		else:
			_check("changed: the first Save does not go over the file unasked",
				not bool(first[0]) and after == held)
		_dismiss()


## A version opened over a file another window saved since this one knew it.
func _case_version() -> void:
	var base: PackedByteArray = _small("Version")
	var path: String = await _fresh(base, "Version.ldr")
	_paint(0)
	var saved: Array = await _save()
	var versions: Array = _store.versions()
	print("  saved %s; %d versions" % [saved[0], versions.size()])
	if not _check("a version is kept", bool(saved[0]) and not versions.is_empty()):
		return
	var theirs: PackedByteArray = _mutate(_bytes(path))
	var second: int = FileAccess.get_modified_time(path)
	_put(path, theirs)
	# A second on: the store's look goes by the file's time first.
	OS.execute("touch", ["-m", "-d", "@%d" % (second + 2), ProjectSettings.globalize_path(path)], [])
	var version: ModelVersions.Version = versions.back()
	var placed: int = await _store.open_version(version.path)
	await _settled()
	print("  opened the version: %d parts" % placed)
	var first: Array = await _save()
	_check("Save of the version does not go over the other window's save unasked",
		not bool(first[0]) and _bytes(path) == theirs)
	_dismiss()


## The ordinary case, unchanged: edit, autosave, Save, the next autosave
## lands, then the kill: back bound to its file, its first Save unasked.
func _case_settled() -> void:
	var base: PackedByteArray = _small("Settled")
	var path: String = await _fresh(base, "Settled.ldr")
	_paint(0)
	_check("the edit's autosave lands", await _autosave_lands())
	_paint(1)
	var saved: Array = await _save()
	_check("the Save writes both", bool(saved[0]) and _marked(_bytes(path)) == 2)
	print("  after the Save: autosave_file.json %s" % _own_file())
	_paint(2)
	_check("the next edit's autosave lands", await _autosave_lands())
	_store.keeps = false
	var landed: PackedByteArray = _bytes(ModelStore.autosave())
	print("  autosave_file.json %s" % _own_file())
	await _kill_and_restore(landed)
	_check("the newest work (three edits) comes back, bound to its file",
		_world_marked() == 3 and _store.is_own_file(path))
	var first: Array = await _save()
	_check("its first Save writes, unasked", bool(first[0]) and _marked(_bytes(path)) == 3)
	_dismiss()
