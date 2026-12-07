## bindrev: an independent review's attacks on docbind (documents step 2: a
## FileBinding known by its bytes, one WriteGate), run the same on docbind
## merged with nextgen and on nextgen itself. It names nothing only docbind
## has (FileBinding and WriteGate are reached by load(), when there), so
## each FAIL says whether nextgen does the same. "Another program" or
## "another window" is bytes written into the file as any of those writes
## them, its time set back to the second this window knew where that matters.
##   godot --headless --path . --script src/dev/bindrev_probe.gd
##   BINDREV_CASES=diskundo,savefirst,symlink,casefold,saveas,renamemid
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 3600.0
const CASES := ["diskundo", "savefirst", "symlink", "casefold", "saveas", "renamemid", "namekeep",
	"crashmid"]

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _socket: Variant
var _rpc_id: int = 0
var _branch: bool = false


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
		print("bindrev probe: FAILED, not finished in %d s" % int(WATCHDOG))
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
	_branch = "binding" in _store
	print("TREE %s" % ["docbind" if _branch else "nextgen"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	var cases: Array = Array(OS.get_environment("BINDREV_CASES").split(",", false))
	if cases.is_empty():
		cases = CASES.duplicate()
	for name: String in cases:
		print("\n== %s" % name)
		var before: int = _failures
		var started: int = Time.get_ticks_msec()
		if name in CASES:
			await call("_case_" + name)
		else:
			_check("no such case %s" % name, false)
		print("CASE %s: %s (%.1f s)" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before), (Time.get_ticks_msec() - started) / 1000.0])
	print("\nbindrev probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- files and acts ------------------------------------------------------------------


static func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


static func _put(path: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


static func _sha(bytes: PackedByteArray) -> String:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		sum.update(bytes)
	return sum.finish().hex_encode().left(12)


## [param path]'s time set to [param second], as a save in that second leaves it.
static func _time_to(path: String, second: int) -> void:
	var out: Array = []
	OS.execute("touch", ["-m", "-d", "@%d" % second, ProjectSettings.globalize_path(path)], out)


## Another save of [param path] in the second this window knew it.
static func _land(path: String, theirs: PackedByteArray) -> void:
	var second: int = FileAccess.get_modified_time(path)
	_put(path, theirs)
	_time_to(path, second)


static func _with_line(bytes: PackedByteArray, line: String) -> PackedByteArray:
	var out: PackedByteArray = bytes.duplicate()
	out.append_array(line.to_utf8_buffer())
	return out


## A small model of [param title]: three 2x4 bricks in two steps.
static func _small(title: String, colour: int = 4) -> PackedByteArray:
	var lines := PackedStringArray(["0 " + title, "0 Name: " + title + ".ldr", "0 Author: bindrev",
		"1 %d 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat" % colour, "1 1 80 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"0 STEP", "1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP", ""])
	return "\n".join(lines).to_utf8_buffer()


## [param bytes] with the colour of the [param nth] part line changed by one
## digit: the same size, another file.
static func _mutate(bytes: PackedByteArray, nth: int = 0) -> PackedByteArray:
	var out: PackedByteArray = bytes.duplicate()
	var seen: int = 0
	var n: int = 0
	while n < out.size() - 3:
		var line_start: bool = n == 0 or out[n - 1] == 10
		if line_start and out[n] == 49 and out[n + 1] == 32:
			var at: int = n + 2
			while at < out.size() and out[at] == 32:
				at += 1
			var end: int = at
			while end < out.size() and out[end] >= 48 and out[end] <= 57:
				end += 1
			if end > at:
				if seen == nth:
					out[end - 1] = 52 if out[end - 1] != 52 else 49
					return out
				seen += 1
		n += 1
	return out


func _clear_models() -> void:
	var dir: DirAccess = DirAccess.open(MODELS)
	if dir == null:
		return
	for file: String in dir.get_files():
		dir.remove(file)


func _settled() -> void:
	for _n: int in 1800:
		if not _store.laying and _store.awaited.is_empty():
			break
		await process_frame
	await _frames(8)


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


## The saved model at [param path] opened as open_model opens it.
func _open(path: String) -> String:
	_main.call("clear_model")
	await _frames(4)
	var said: String = await _say("open_model", {"name": path.get_file().get_basename()})
	await _settled()
	if not said.begins_with("Opened"):
		print("  open %s: %s" % [path.get_file(), said.get_slice("\n", 0).left(160)])
	return said


## [param bytes] put at [param path], every other model gone, and opened.
func _fresh(bytes: PackedByteArray, path: String) -> String:
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	_clear_models()
	_put(path, bytes)
	await _open(path)
	return path


func _save() -> Array:
	var answer: Array = []
	_saved_into(answer)
	for _n: int in 3000:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	var said: String = (_bar.get("_status") as Label).text
	return [not answer.is_empty() and bool(answer[0]), said]


func _saved_into(answer: Array) -> void:
	answer.append(await _bar._on_save())


func _paint(which: int = 0) -> void:
	var bricks: Array = _world.bricks()
	if bricks.is_empty():
		print("  no brick to paint")
		return
	var brick: BrickWorld.Brick = bricks[which % bricks.size()]
	_builder.paint_brick(brick.id, 2 if brick.color_code != 2 else 25)
	_store.touch()


func _name_as(name: String) -> void:
	(_bar.get("_name") as LineEdit).text = name
	(_bar.get("_name") as LineEdit).text_changed.emit(name)


func _dismiss() -> void:
	var offer: Variant = _main.get("_reload_offer")
	if offer != null:
		offer.call("dismiss")


func _own() -> String:
	return str(_store.get("_known_path"))


# -- cases ---------------------------------------------------------------------------


## The file on the person's computer a model was saved to (File › Save as on
## the desktop), which every later Save writes again: another program's change
## to it between two Saves (gaterev G3), plainly, and after a Clear that one
## undo put back (the clear a session's clear_model makes, "undo puts it back").
func _case_diskundo() -> void:
	var path: String = await _fresh(_small("Castle"), MODELS + "Castle.ldr")
	print("  opened “%s”: %d parts, own file %s" % [_store.title, _world.brick_count(), _own().get_file()])
	var folder: String = ProjectSettings.globalize_path("user://computer/a")
	DirAccess.make_dir_recursive_absolute(folder)
	var disk: String = folder.path_join("Castle.ldr")
	_paint()
	var wrote: bool = await _bar.save_to_file(disk)
	await _frames(4)
	print("  Save as to the computer: %s, %s (%s)" % [wrote, _sha(_bytes(disk)),
		(_bar.get("_status") as Label).text.left(120)])
	if not _check("Save as wrote the file on the computer", wrote and FileAccess.file_exists(disk)):
		return
	# 1. Another program changes it; the person edits and saves.
	var theirs: PackedByteArray = _with_line(_bytes(disk), "0 // changed in another program\n")
	_put(disk, theirs)
	_paint(1)
	var said: Array = await _save()
	print("  Save after another program's change: %s \"%s\"" % [said[0], str(said[1]).left(150)])
	_check("Save: another program's change to the file on the computer not written over (G3)",
		_bytes(disk) == theirs)
	# 2. Chosen again in the dialog (written whatever it holds), then a Clear
	# that one undo puts back, then another program's change, then Save.
	_dismiss()
	wrote = await _bar.save_to_file(disk)
	await _frames(4)
	var ours: PackedByteArray = _bytes(disk)
	print("  chosen again: %s, %s" % [wrote, _sha(ours)])
	var doc_before: String = str(_store.get("doc_id"))
	_main.call("clear_model", true, "bindrev clear")
	await _frames(4)
	var undone: bool = _builder.undo()
	await _settled()
	print("  cleared and undone (%s): “%s”, %d parts, own %s, on_disk %s, doc %s -> %s" % [undone,
		_store.title, _world.brick_count(), _own().get_file(), str(_bar.on_disk).get_file(),
		doc_before.left(8), str(_store.get("doc_id")).left(8)])
	if not _check("the undo put the model and its file on the computer back",
			undone and str(_bar.on_disk) == disk and _store.title == "Castle"):
		return
	var theirs2: PackedByteArray = _with_line(ours, "0 // changed in another program again\n")
	_put(disk, theirs2)
	_paint(2)
	said = await _save()
	print("  Save after Clear, Undo and another program's change: %s \"%s\"" % [said[0],
		str(said[1]).left(150)])
	_check("Save after a Clear undone: another program's change to the file on the computer not written over",
		_bytes(disk) == theirs2)
	_check("…and the model's own file in the person's models was saved", _bytes(path) != _small("Castle"))
	# 3. A second file of the same name in another folder: chosen there, the
	# first folder's is left as it is.
	var folder_b: String = ProjectSettings.globalize_path("user://computer/b")
	DirAccess.make_dir_recursive_absolute(folder_b)
	var disk_b: String = folder_b.path_join("Castle.ldr")
	_put(disk_b, _small("Castle", 14))
	var a_now: PackedByteArray = _bytes(disk)
	_dismiss()
	wrote = await _bar.save_to_file(disk_b)
	await _frames(4)
	_paint(0)
	said = await _save()
	print("  Save as to b/Castle.ldr: %s; Save: %s \"%s\"" % [wrote, said[0], str(said[1]).left(120)])
	_check("Castle.ldr in the other folder (a) is not written by saves to b", _bytes(disk) == a_now)
	_check("b/Castle.ldr holds this window's last save", _bytes(disk_b) != _small("Castle", 14))
	_dismiss()


## open_model save_first= over MCP: the model's own file saved elsewhere since,
## and the file its title names being another model's.
func _case_savefirst() -> void:
	var stall: String = MODELS + "stall.ldr"
	var base: PackedByteArray = _small("Market Stall")
	await _fresh(base, stall)
	_put(MODELS + "Other.ldr", _small("Other", 14))
	print("  opened “%s”, own %s" % [_store.title, _own().get_file()])
	_paint()
	var theirs: PackedByteArray = _mutate(base, 1)
	_land(stall, theirs)
	var said: String = await _say("open_model", {"name": "Other", "save_first": "stall.ldr"})
	await _settled()
	print("  open_model Other, save_first=stall.ldr (saved elsewhere since): %s" % said.get_slice("\n", 0).left(170))
	_check("save_first over the model's own file saved elsewhere since: not written over",
		_bytes(stall) == theirs)
	_check("…and the work on the baseplate is not opened over unsaved (title “%s”)" % _store.title,
		_store.title == "Market Stall")
	_dismiss()
	# The model's own file, nobody else's save: written, then opened.
	await _fresh(base, stall)
	_put(MODELS + "Other.ldr", _small("Other", 14))
	_paint()
	said = await _say("open_model", {"name": "Other", "save_first": "stall.ldr"})
	await _settled()
	print("  open_model Other, save_first=stall.ldr: %s" % said.get_slice("\n", 0).left(170))
	_check("save_first over the model's own file: written (%s)" % _sha(_bytes(stall)),
		_bytes(stall) != base and said.begins_with("Saved"))
	# save_first= the title's file name, a file that is not there: a new file;
	# stall.ldr left as it is.
	await _fresh(base, stall)
	_paint()
	said = await _say("open_model", {"name": "Other", "save_first": "Market Stall.ldr"})
	await _settled()
	print("  open_model Other, save_first=Market Stall.ldr: %s" % said.get_slice("\n", 0).left(170))
	_check("save_first to a new name leaves stall.ldr as it was", _bytes(stall) == base)
	_dismiss()


## A model whose file in the person's models is a link to a file elsewhere.
func _case_symlink() -> void:
	_main.call("clear_model")
	await _frames(4)
	_clear_models()
	var real_dir: String = ProjectSettings.globalize_path("user://synced")
	DirAccess.make_dir_recursive_absolute(real_dir)
	var real: String = real_dir.path_join("Linked.ldr")
	var base: PackedByteArray = _small("Linked")
	_put(real, base)
	var link: String = MODELS + "Linked.ldr"
	var out: Array = []
	OS.execute("ln", ["-sfn", real, ProjectSettings.globalize_path(link)], out)
	await _open(link)
	print("  opened “%s” through a link, own %s" % [_store.title, _own().get_file()])
	_paint()
	var said: Array = await _save()
	var dir: DirAccess = DirAccess.open(MODELS)
	print("  Save: %s \"%s\"; still a link: %s" % [said[0], str(said[1]).left(120), dir.is_link("Linked.ldr")])
	_check("Save through a link writes the file it links to, and the link stays",
		bool(said[0]) and dir.is_link("Linked.ldr") and _bytes(real) != base)
	var theirs: PackedByteArray = _mutate(_bytes(real), 0)
	_land(real, theirs)
	_paint(1)
	said = await _save()
	print("  Save after another program saved the linked file: %s \"%s\"" % [said[0], str(said[1]).left(150)])
	_check("the linked file saved elsewhere since: not written over", _bytes(real) == theirs)
	_dismiss()
	# Another name for the same file: models/Alias.ldr links to Linked.ldr.
	OS.execute("ln", ["-sfn", ProjectSettings.globalize_path(link), ProjectSettings.globalize_path(MODELS + "Alias.ldr")], out)
	var before: PackedByteArray = _bytes(real)
	var kept: bool = _store.save_as("Alias")
	print("  save_as(\"Alias\") (a second name of this file): %s \"%s\"" % [kept, _store.refused.left(120)])
	_check("Save as under another model's name (a link to this file) is asked first", not kept and _bytes(real) == before)
	_dismiss()


## Names that differ only in case: two models on a disk that keeps case, and
## the gate's own rule for a disk that folds it.
func _case_casefold() -> void:
	var castle: PackedByteArray = _small("Castle")
	var lower: PackedByteArray = _small("castle", 14)
	await _fresh(castle, MODELS + "Castle.ldr")
	_put(MODELS + "castle.ldr", lower)
	_paint()
	var kept: bool = _store.save_as("castle")
	print("  save_as(\"castle\") with castle.ldr another model: %s \"%s\"" % [kept, _store.refused.left(120)])
	_check("Save as \"castle\" over the other model castle.ldr: asked first", not kept and _bytes(MODELS + "castle.ldr") == lower)
	var said: String = _store.rename_saved("Castle", "CASTLE")
	await _frames(4)
	print("  rename Castle -> CASTLE: \"%s\"; title “%s”, own %s; files %s" % [said, _store.title,
		_own().get_file(), DirAccess.get_files_at(MODELS)])
	var saved: Array = await _save()
	print("  Save: %s \"%s\"" % [saved[0], str(saved[1]).left(120)])
	_check("after the case-only rename, Save writes CASTLE.ldr and never castle.ldr",
		bool(saved[0]) and _bytes(MODELS + "castle.ldr") == lower and FileAccess.file_exists(MODELS + "CASTLE.ldr"))
	said = _store.rename_saved("CASTLE", "castle")
	print("  rename CASTLE -> castle (castle.ldr another model): \"%s\"" % said)
	_check("a case-only rename onto another model's file is refused", not said.is_empty()
		and _bytes(MODELS + "castle.ldr") == lower)
	_dismiss()
	if not ResourceLoader.exists("res://src/parts/file_binding.gd"):
		print("  (no FileBinding in this tree: the folding rule is docbind's own)")
		return
	var binding: Script = load("res://src/parts/file_binding.gd")
	var rows: Array = [
		[true, true, PackedStringArray(["Castle.ldr"]), "Castle.ldr", "castle.ldr", true],
		[true, true, PackedStringArray(["Castle.ldr", "castle.ldr"]), "Castle.ldr", "castle.ldr", false],
		[true, false, PackedStringArray(["Castle.ldr"]), "Castle.ldr", "castle.ldr", false],
		[false, true, PackedStringArray(["castle.ldr"]), "Castle.ldr", "castle.ldr", false]]
	for row: Array in rows:
		var got: bool = bool(binding.call("folds", row[0], row[1], row[2], row[3], row[4]))
		_check("folds(%s, %s, %s): %s" % [row[0], row[1], row[2], row[5]], got == bool(row[5]))


## Save as to a name another of the person's models has, and the same after
## a session's save_model wrote that file from this model.
func _case_saveas() -> void:
	var fort: PackedByteArray = _small("Fort", 14)
	await _fresh(_small("Castle"), MODELS + "Castle.ldr")
	_put(MODELS + "Fort.ldr", fort)
	_paint()
	var kept: bool = _store.save_as("Fort")
	print("  save_as(\"Fort\"), Fort another model: %s \"%s\" taken \"%s\"" % [kept, _store.refused.left(120),
		_store.taken])
	_check("Save as onto another model's name: asked first, Fort.ldr as it was",
		not kept and _bytes(MODELS + "Fort.ldr") == fort and _store.taken == "Fort")
	kept = _store.save_as("Fort", true)
	print("  save_as(\"Fort\", replace): %s, own %s" % [kept, _own().get_file()])
	_check("Replace chosen: written, and the model is Fort.ldr's now", kept and _bytes(MODELS + "Fort.ldr") != fort
		and _own() == MODELS + "Fort.ldr")
	_check("…Castle.ldr left as it was", _bytes(MODELS + "Castle.ldr") == _small("Castle"))
	# A session saved this model as "Keep.ldr"; another window saves Keep since;
	# the person chooses Replace in Save as "Keep".
	await _fresh(_small("Castle"), MODELS + "Castle.ldr")
	_paint()
	var said: String = await _say("save_model", {"name": "Keep.ldr"})
	print("  session save_model Keep.ldr: %s" % said.get_slice("\n", 0).left(120))
	var theirs: PackedByteArray = _small("Keep", 1)
	_put(MODELS + "Keep.ldr", theirs)
	_paint(1)
	kept = _store.save_as("Keep", true)
	print("  person's Save as \"Keep\" with Replace, Keep saved elsewhere since: %s \"%s\"" % [kept,
		_store.refused.left(140)])
	print("  (informative: Replace is the person's choice over the model of that name)")
	_dismiss()


## A rename of the model's own file while its Save is being made (Orthanc's
## text takes frames): no edit lost, no other model's file written.
func _case_renamemid() -> void:
	var base: PackedByteArray = FileAccess.get_file_as_bytes("res://models/orthanc.ldr")
	var path: String = await _fresh(base, MODELS + "orthanc.ldr")
	var bystander: PackedByteArray = _small("Bystander")
	_put(MODELS + "Bystander.ldr", bystander)
	print("  opened “%s”: %d parts, own %s" % [_store.title, _world.brick_count(), _own().get_file()])
	_paint()
	var answer: Array = []
	_saved_into(answer)
	await _frames(3)
	var early: bool = not answer.is_empty()
	# Renamed in Open's list, by the file's name (orthanc), as the person
	# renames it there; Main takes the new name for the model on the baseplate.
	var said: String = _store.rename_saved(path.get_file().get_basename(), "Renamed")
	await _frames(2)
	print("  renamed mid-save (done before: %s): \"%s\"; title “%s”, own %s" % [early, said, _store.title,
		_own().get_file()])
	for _n: int in 6000:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	var files: PackedStringArray = DirAccess.get_files_at(MODELS)
	print("  Save: %s \"%s\"; title “%s”, own %s; files %s" % [answer,
		(_bar.get("_status") as Label).text.left(120), _store.title, _own().get_file(), files])
	# The model's own file holds the work after one more Save.
	_paint(1)
	var again: Array = await _save()
	var own: String = _own()
	var edited: bool = not own.is_empty() and _bytes(own) != base
	print("  Save again: %s \"%s\"; own %s (%s)" % [again[0], str(again[1]).left(120), own.get_file(),
		_sha(_bytes(own))])
	_check("after a rename mid-Save the work is saved in the model's own file", bool(again[0]) and edited)
	_check("…and the bystander model's file is untouched", _bytes(MODELS + "Bystander.ldr") == bystander)
	_dismiss()


## A name typed in the field (a Save as at the next Save, docbind's own rule),
## then the reload offer for a save made elsewhere, and Keep mine pressed: the
## Save named as typed.
func _case_namekeep() -> void:
	var castle: PackedByteArray = _small("Castle")
	var path: String = await _fresh(castle, MODELS + "Castle.ldr")
	_paint()
	_name_as("Barn")
	await _frames(2)
	var theirs: PackedByteArray = _mutate(castle, 1)
	_land(path, theirs)
	_main.set("_tabs_looked", 0)
	_main.call("_watch_other_tabs")
	await _frames(2)
	var offer: Variant = _main.get("_reload_offer")
	var showing: bool = offer != null and bool(offer.call("showing"))
	print("  typed “Barn”; Castle.ldr saved elsewhere; offer showing: %s \"%s\"" % [showing,
		(offer.get("_words") as Label).text.left(150) if showing else ""])
	if showing:
		offer.call("keep")
		await _frames(2)
		print("  Keep mine: \"%s\"" % (_bar.get("_status") as Label).text.left(150))
	var said: Array = await _save()
	print("  Save named “Barn”: %s \"%s\"; own %s; files %s" % [said[0], str(said[1]).left(120),
		_own().get_file(), DirAccess.get_files_at(MODELS)])
	_check("a name typed since is a Save as: Barn.ldr made", FileAccess.file_exists(MODELS + "Barn.ldr"))
	_check("…and Castle.ldr, another window's save the person was never told is replaced, is as that save left it",
		_bytes(path) == theirs)
	_dismiss()
	# The same typed name, autosaved, and the window started again (a quit
	# keeps the work, every start brings it back): the first Save named Barn.
	path = await _fresh(castle, MODELS + "Castle.ldr")
	_paint()
	_name_as("Barn")
	await _frames(2)
	_store.keeps = true
	var kept: String = _store.write_now()
	await _frames(10)
	_store.keeps = false
	var own_file: String = TabSession.path(ModelStore.OWN_FILE)
	print("  typed “Barn”, autosaved (%s): record %s" % [kept.get_file(),
		FileAccess.get_file_as_string(own_file).left(160)])
	var back: int = _store.restore()
	await _settled()
	(_bar.get("_name") as LineEdit).text = _store.title
	print("  restored %d as “%s”, own %s" % [back, _store.title, _own().get_file()])
	_paint(1)
	said = await _save()
	print("  first Save named “Barn”: %s \"%s\"; own %s; files %s" % [said[0], str(said[1]).left(120),
		_own().get_file(), DirAccess.get_files_at(MODELS)])
	_check("after a start, a name typed before it is still a Save as: Barn.ldr made",
		FileAccess.file_exists(MODELS + "Barn.ldr"))
	_check("…and Castle.ldr is as it was", _bytes(path) == castle)
	if FileAccess.file_exists(own_file):
		DirAccess.remove_absolute(own_file)
	_dismiss()


## A kill between the gate's check and the end of its write: the in-place write
## leaves the file cut short (atomicsave, parked), the autosave beside it as it
## was. The window started again: the first Save asks, never writes over a file
## nobody knows; Keep mine then writes the work whole.
func _case_crashmid() -> void:
	var castle: PackedByteArray = _small("Castle")
	var path: String = await _fresh(castle, MODELS + "Castle.ldr")
	_paint()
	_store.keeps = true
	_store.write_now()
	await _frames(10)
	_store.keeps = false
	var cut: PackedByteArray = castle.slice(0, castle.size() / 2)
	_put(path, cut)
	var back: int = _store.restore()
	await _settled()
	(_bar.get("_name") as LineEdit).text = _store.title
	print("  file cut to %d bytes; restored %d as “%s”, own %s" % [cut.size(), back, _store.title,
		_own().get_file()])
	_paint(1)
	var said: Array = await _save()
	print("  first Save: %s \"%s\"" % [said[0], str(said[1]).left(150)])
	_check("after a kill mid-write, the first Save asks (the file is not the one the work knew)",
		not bool(said[0]) and _bytes(path) == cut)
	var offer: Variant = _main.get("_reload_offer")
	if offer != null and bool(offer.call("showing")):
		offer.call("keep")
		await _frames(2)
		said = await _save()
		print("  Keep mine, Save: %s \"%s\" (%d bytes)" % [said[0], str(said[1]).left(100), _bytes(path).size()])
		_check("Keep mine, then Save: the work written whole", bool(said[0]) and _bytes(path).size() > castle.size() / 2
			and _bytes(path).get_string_from_utf8().count("3001.dat") == 3)
	var own_file: String = TabSession.path(ModelStore.OWN_FILE)
	if FileAccess.file_exists(own_file):
		DirAccess.remove_absolute(own_file)
	_dismiss()
